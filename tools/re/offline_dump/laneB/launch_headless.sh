#!/usr/bin/env bash
# Lane B: unattended headless launch probe for Thick As Thieves (app 3341000).
# Direct Proton run of the COPIED install against a COPIED prefix (A path,
# docs/reports/p0b-live-capture.md Step 6A, proven 2026-11-27). Never touches
# the Steam install or its live compatdata. Zero human input: scripted UE
# console args only, self-terminating under timeout(1).
#
# Usage:
#   launch_headless.sh [--seconds N] [--args "UE console args"] [--probe]
#     --seconds N   outer timeout in seconds (default 150, hard cap 180)
#     --args ARGS   extra game command-line args (default: -NullRHI -RenderOffScreen)
#     --probe       while running, dump ps/maps + TAT.log tail, and (if
#                   st_dumper.py is found) run a 5s GUObjectArray enumerate
# Env overrides:
#   REF_BUILD   copied install dir (default $HOME/tat2-ref-build)
#   REF_PREFIX  copied prefix dir  (default /tmp/opencode/tat2-laneb-prefix)
#   PROTON_BIN  proton binary      (default Proton - Experimental)
#   OUTDIR      evidence dir       (default /tmp/opencode/tat2-laneb-out)
# Exit: 0 if the game process stayed up for the full window (timeout kill),
#       124 if timeout killed it (same thing), other = proton/exe exit code.
set -u

SECONDS_RUN=150
GAME_ARGS="-NullRHI -RenderOffScreen -nosound"
PROBE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
  --seconds)
    SECONDS_RUN="$2"
    shift 2
    ;;
  --args)
    GAME_ARGS="$2"
    shift 2
    ;;
  --probe)
    PROBE=1
    shift
    ;;
  *)
    echo "unknown arg: $1" >&2
    exit 2
    ;;
  esac
done
[[ "$SECONDS_RUN" -gt 180 ]] && SECONDS_RUN=180

REF_BUILD="${REF_BUILD:-$HOME/tat2-ref-build}"
REF_PREFIX="${REF_PREFIX:-/tmp/opencode/tat2-laneb-prefix}"
PROTON_BIN="${PROTON_BIN:-$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton}"
OUTDIR="${OUTDIR:-/tmp/opencode/tat2-laneb-out}"
EXE="$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
ORIG_PREFIX="$HOME/.steam/steam/steamapps/compatdata/3341000"
ST_DUMPER="$(dirname "$0")/../../st_dumper.py"

mkdir -p "$OUTDIR"
TS="$(date +%Y%m%dT%H%M%S)"
LOG="$OUTDIR/laneb_${TS}.log"
PROBE_LOG="$OUTDIR/laneb_probe_${TS}.log"

echo "== LaneB headless launch ==" | tee "$LOG"
echo "date:      $(date -Is)" | tee -a "$LOG"
echo "ref_build: $REF_BUILD" | tee -a "$LOG"
echo "prefix:    $REF_PREFIX" | tee -a "$LOG"
echo "proton:    $PROTON_BIN ($(cat "$(dirname "$PROTON_BIN")/version" 2>/dev/null))" | tee -a "$LOG"
echo "game_args: $GAME_ARGS" | tee -a "$LOG"
echo "seconds:   $SECONDS_RUN" | tee -a "$LOG"
printf '3341000' >"$REF_BUILD/TAT/Binaries/Win64/steam_appid.txt" 2>/dev/null || true

# Prefix isolation proof snapshot: original must not move.
stat -c '%y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" \
  >"$OUTDIR/orig_prefix_mtime_before.txt" 2>&1 || true

# Never run against the live Steam install.
case "$REF_BUILD" in *".steam/steamapps/common"*)
  echo "REFUSING live install" >&2
  exit 2
  ;;
esac

# Fresh prefix copy unless caller pre-staged one (idempotent re-runs reuse it).
if [[ ! -d "$REF_PREFIX/pfx" ]]; then
  echo "copying prefix $ORIG_PREFIX -> $REF_PREFIX ..." | tee -a "$LOG"
  rm -rf "$REF_PREFIX"
  mkdir -p "$REF_PREFIX"
  cp -a "$ORIG_PREFIX/." "$REF_PREFIX/"
fi

cd "$REF_BUILD/TAT/Binaries/Win64" || exit 2

# Steam must already be running+logged-in for SteamAPI init (A path). Check only.
if pgrep -f "steamrt64/steam" >/dev/null 2>&1; then
  echo "steam_client: RUNNING (pid check ok)" | tee -a "$LOG"
else
  echo "steam_client: NOT RUNNING — blocker (A path needs online auth; not improvising login)" | tee -a "$LOG"
  exit 3
fi

# Unattended launch under a private Xvfb (systemd-run not needed; xvfb-run
# gives the game a DISPLAY without touching the user's session).
xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac" \
  timeout -k 10s "${SECONDS_RUN}s" \
  env STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
  STEAM_COMPAT_DATA_PATH="$REF_PREFIX" \
  STEAM_COMPAT_INSTALL_PATH="$REF_BUILD" \
  SteamAppId=3341000 SteamGameId=3341000
# shellcheck disable=SC2086 # intentional word-splitting: $GAME_ARGS is a flag list
"$PROTON_BIN" run "$EXE" $GAME_ARGS \
  >>"$LOG" 2>&1 &
LAUNCH_PID=$!

if [[ "$PROBE" = 1 ]]; then
  # Detached prober: find the REAL exe pid via /proc maps (the proton python
  # wrapper also matches the exe name in its cmdline), let GUObjectArray
  # settle, then snapshot process state + game log + a short st_dumper poll.
  # Detached so the launcher's `wait` is not blocked on the probe.
  (
    GPID=""
    for _ in $(seq 1 90); do
      for p in $(pgrep -f "TAT-Win64-Shipping" 2>/dev/null); do
        if [[ -r "/proc/$p/maps" ]] && grep -q "$REF_BUILD" "/proc/$p/maps" 2>/dev/null; then
          GPID="$p"
          break
        fi
      done
      [[ -n "$GPID" ]] && break
      sleep 2
    done
    sleep 25
    {
      echo "probe_time: $(date -Is)"
      echo "game_pid: ${GPID:-none}"
      [[ -n "$GPID" ]] && {
        ps -o pid,ppid,etime,%cpu,%mem,stat,cmd -p "$GPID"
        grep -m2 "TAT-Win64-Shipping" "/proc/$GPID/maps" 2>/dev/null | head -2
      }
      echo "--- Saved tree (prefix copy) ---"
      find "$REF_PREFIX/pfx/drive_c/users/steamuser/AppData/Local/TAT/Saved" -maxdepth 3 -type f 2>/dev/null | head -n 20
      echo "--- TAT.log tail ---"
      tail -n 40 "$REF_PREFIX/pfx/drive_c/users/steamuser/AppData/Local/TAT/Saved/Logs/TAT.log" 2>/dev/null ||
        tail -n 40 "$REF_BUILD/TAT/Saved/Logs/TAT.log" 2>/dev/null || echo "(no TAT.log found)"
      echo "--- st_dumper enumerate ---"
      if [[ -n "$GPID" ]] && [[ -f "$ST_DUMPER" ]]; then
        timeout 40 python3 "$ST_DUMPER" "$GPID" --enumerate-only 2>&1 | tail -n 30
      else
        echo "(skip: no pid or no dumper)"
      fi
    } >"$PROBE_LOG" 2>&1
    echo "probe written: $PROBE_LOG" >>"$LOG"
  ) &
fi

wait $LAUNCH_PID
RC=$?
echo "exit_code: $RC  (124 = timeout kill = process stayed up the full window)" | tee -a "$LOG"
tail -n 60 "$LOG" | tee "$OUTDIR/laneb_tail_${TS}.log" >/dev/null

# Kill leftovers of the game binary only; confirm none remain.
pkill -f "TAT-Win64-Shipping.exe" 2>/dev/null || true
sleep 2
pkill -9 -f "TAT-Win64-Shipping.exe" 2>/dev/null || true
REMAIN=$(pgrep -f "TAT-Win64-Shipping.exe" | wc -l)
echo "leftover_game_procs: $REMAIN" | tee -a "$LOG"

stat -c '%y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" |
  tee "$OUTDIR/orig_prefix_mtime_after.txt"
if diff -q "$OUTDIR/orig_prefix_mtime_before.txt" "$OUTDIR/orig_prefix_mtime_after.txt" \
  >/dev/null 2>&1; then
  echo "original_prefix: UNCHANGED" | tee -a "$LOG"
else
  echo "original_prefix: CHANGED (unexpected!)" | tee -a "$LOG"
fi

echo "evidence: $OUTDIR/laneb_${TS}.log / laneb_probe_${TS}.log / laneb_tail_${TS}.log"
exit "$RC"
