#!/usr/bin/env bash
# Lane B cycle-3: hardened unattended launch coverage run (ONE run per call).
# Isolation: copied install ($HOME/tat2-ref-build) + copied prefix
# (/tmp/opencode/tat2-laneb-prefix). Own session/group (setsid) for the Proton
# tree; wineserver -k scoped to OUR prefix only; confirm-loop cleanup scoped
# by /proc/<pid>/maps containing $EXE. Pre-flight: if ANOTHER lane's prefix
# (tat2-lanec-prefix / tat2-laneA-prefix) is active, wait-poll up to WAIT_S
# (default 600) and REFUSE rather than ever disturb it.
#
# Env:
#   LABEL       run label (default R1) -> evidence tag + OUTDIR subdir
#   SECONDS     outer timeout, hard cap 300 (default 240)
#   GAME_ARGS   extra exe args, word-split intentionally (default baseline)
#   INPUT_MODE  none|clicks (default none; clicks = scripted xdotool)
#   WAIT_S      other-lane wait-poll budget seconds (default 600)
# Exit: 0 settled+census; 3 steam missing; 4 refused (other lane/leftovers);
#       5 infra blocker (display etc.); 1 other failure. Cleanup always runs.
set -u

LABEL="${LABEL:-R1}"
SECONDS_RUN="${SECONDS:-240}"
GAME_ARGS="${GAME_ARGS:--NullRHI -RenderOffScreen -nosound}"
INPUT_MODE="${INPUT_MODE:-none}"
WAIT_S="${WAIT_S:-600}"
[[ "$SECONDS_RUN" -le 300 ]] || {
  echo "BLOCKED: SECONDS=$SECONDS_RUN > 300 cap"
  exit 2
}

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
REF_BUILD="${TAT_REF_BUILD:-$HOME/tat2-ref-build}"
PREFIX="${TAT_PREFIX:-/tmp/opencode/tat2-laneb-prefix}"
OUT="${TAT_OUT:-/tmp/opencode/tat2-laneb-out}/cycle3/$LABEL"
EXE="$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
PROTON="$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton"
ORIG_PREFIX="$HOME/.steam/steam/steamapps/compatdata/3341000"
APPACF="$HOME/.steam/steam/steamapps/appmanifest_3341000.acf"
DNUM=97
mkdir -p "$OUT"
LOG="$OUT/run_$LABEL.log"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }

# --- pre-flight: another lane active? wait-poll, never kill theirs ---------
other_lane_active() {
  # ANY other lane: prefix dir tat2-lane<prefix>/ or any ref-build exe whose
  # launcher env does not name OUR prefix. (R3 lesson 2026-12-10: Lane E's
  # tat2-lanee-prefix Guildhall run was missed by laneA/lanec-only patterns.)
  local out=""
  for p in $(pgrep -f "tat2-lane" 2>/dev/null); do
    [[ "$p" = "$$" ]] && continue
    local envp="/proc/$p/environ"
    [[ -r "$envp" ]] && tr '\0' '\n' <"$envp" 2>/dev/null | grep -q "STEAM_COMPAT_DATA_PATH=$PREFIX" && continue
    [[ -r "$envp" ]] && tr '\0' '\n' <"$envp" 2>/dev/null | grep -q "tat2-lane" && out="$out $p"
  done
  for p in $(pgrep -f "TAT-Win64-Shipping.exe" 2>/dev/null); do
    if [[ -r "/proc/$p/maps" ]] && grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null; then
      local cmd
      cmd=$(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null)
      [[ "$cmd" == *"$PREFIX"* ]] && continue
      # also treat a live ref-build exe on a foreign prefix as other-lane
      local pstat
      pstat=$(ps -o stat= -p "$p" 2>/dev/null | grep -v Z || true)
      [[ -n "$pstat" ]] && out="$out $p"
    fi
  done
  [[ -n "$out" ]] && echo "other-lane pids:$out"
}
waited=0
while [[ -n "$(other_lane_active)" ]]; do
  if [[ waited -ge WAIT_S ]]; then
    say "REFUSED: another lane prefix still active after ${WAIT_S}s wait:"
    other_lane_active | tee -a "$LOG"
    exit 4
  fi
  say "other lane active, wait-poll ${waited}/${WAIT_S}s ..."
  sleep 15
  waited=$((waited + 15))
done
say "preflight: no other-lane prefix active (waited ${waited}s)"

# own leftovers -> clean own prefix only, then verify zero
own_survivors() {
  for p in $(pgrep -f "TAT-Win64-Shipping.exe" 2>/dev/null); do
    if [[ -r "/proc/$p/maps" ]] && grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null; then
      echo "$p"
    fi
  done
}
if [[ -n "$(own_survivors)" ]]; then
  say "own-prefix leftovers found, scoped wineserver -k + kill:"
  WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
  for p in $(own_survivors); do kill -KILL "$p" 2>/dev/null || true; done
  sleep 3
fi
[[ -z "$(own_survivors)" ]] || {
  say "REFUSED: own leftovers remain: $(own_survivors)"
  exit 4
}
say "preflight: own-prefix survivors 0"

pgrep -f "steamwebhelper" >/dev/null 2>&1 || {
  say "BLOCKER: Steam client not running (A path needs online auth; no login improvised)"
  exit 3
}
[[ -x "$EXE" && -x "$PROTON" ]] || {
  say "BLOCKER: exe/proton missing"
  exit 3
}
printf '3341000' >"$REF_BUILD/TAT/Binaries/Win64/steam_appid.txt" 2>/dev/null || true
if [[ ! -d "$PREFIX/pfx" ]]; then
  say "copying prefix $ORIG_PREFIX -> $PREFIX ..."
  rm -rf "$PREFIX"
  mkdir -p "$PREFIX"
  cp -a "$ORIG_PREFIX/." "$PREFIX/" || {
    say "BLOCKER: prefix copy failed"
    exit 5
  }
fi

# owner-state snapshots (identity fields; appmanifest LastPlayed drift whitelisted per Lane C)
sha256sum "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
  >"$OUT/owner_before.txt" 2>&1
grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk|LastPlayed)"' "$APPACF" >>"$OUT/owner_before.txt" 2>&1
stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/owner_before.txt" 2>&1

# --- private Xvfb on :97 ----------------------------------------------------
if [[ -e "/tmp/.X${DNUM}-lock" ]]; then
  say "BLOCKER: display :$DNUM already in use (/tmp/.X${DNUM}-lock exists)"
  exit 5
fi
Xvfb ":$DNUM" -screen 0 1280x720x24 -nolisten tcp -ac >"$OUT/xvfb.log" 2>&1 &
XVFB_PID=$!
sleep 2
kill -0 "$XVFB_PID" 2>/dev/null || {
  say "BLOCKER: Xvfb :$DNUM died (see xvfb.log)"
  exit 5
}
export DISPLAY=":$DNUM"

PGID=""
EXE_PID=""
BPID=""
# shellcheck disable=SC2329 # cleanup is invoked indirectly via the EXIT trap below
cleanup() {
  say "== cleanup =="
  [[ -n "${PGID:-}" ]] && kill -TERM -- "-$PGID" 2>/dev/null
  WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
  for i in 1 2 3 4 5 6; do
    sleep 2
    [[ -n "${PGID:-}" ]] && kill -KILL -- "-$PGID" 2>/dev/null
    WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
    [[ -z "$(own_survivors)" ]] && break
    say "cleanup[$i]: own survivors remain: $(own_survivors)"
  done
  N=$(own_survivors | grep -c . || true)
  say "leftover_game_procs: ${N:-0}  (method: pgrep TAT-Win64-Shipping.exe + /proc/maps contains $EXE, confirm-loop x6)"
  pgrep -af "TAT-Win64-Shipping.exe" 2>/dev/null | tee -a "$LOG" || say "pgrep TAT-Win64-Shipping.exe: (none)"
  [[ -n "${XVFB_PID:-}" ]] && kill "$XVFB_PID" 2>/dev/null
  sha256sum "$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" \
    >"$OUT/owner_after.txt" 2>&1
  grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk|LastPlayed)"' "$APPACF" >>"$OUT/owner_after.txt" 2>&1
  stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/owner_after.txt" 2>&1
  if cmp -s <(grep -v LastPlayed "$OUT/owner_before.txt") <(grep -v LastPlayed "$OUT/owner_after.txt"); then
    say "owner state unchanged (excl. Steam LastPlayed drift, known-benign per Lane C)"
  else
    say "WARN: owner state differs (see owner_before/after.txt):"
    diff "$OUT/owner_before.txt" "$OUT/owner_after.txt" | tee -a "$LOG" || true
  fi
}
trap cleanup EXIT INT TERM

say "== LaneB coverage $LABEL $(date -Is) budget=${SECONDS_RUN}s args: $GAME_ARGS input=$INPUT_MODE =="
# --- launch in own session/group -------------------------------------------
# shellcheck disable=SC2016 # $6 must expand inside the child bash -c; positional args are passed explicitly after _
setsid bash -c '
  exec timeout -k 10s "$1" env DISPLAY=:97 \
    STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
    STEAM_COMPAT_DATA_PATH="$2" STEAM_COMPAT_INSTALL_PATH="$3" \
    SteamAppId=3341000 SteamGameId=3341000 \
    "$4" run "$5" $6
' _ "${SECONDS_RUN}s" "$PREFIX" "$REF_BUILD" "$PROTON" "$EXE" "$GAME_ARGS" \
  >"$OUT/proton.log" 2>&1 &
BPID=$!
PGID=$(ps -o pgid= -p "$BPID" 2>/dev/null | tr -d ' ')
say "launcher bgpid=$BPID pgid=${PGID:-unresolved}"

# Discovery: maps-contains-exe matches the real game; skip the wine steam.exe
# wrapper (cmdline[0] ends with steam.exe) which also matches briefly.
for _ in $(seq 1 45); do
  best=""
  for p in $(pgrep -f "TAT-Win64-Shipping.exe" 2>/dev/null); do
    [[ -r "/proc/$p/maps" ]] || continue
    cid0=$(tr '\0' '\n' <"/proc/$p/cmdline" 2>/dev/null | head -1)
    [[ "$cid0" == *"steam.exe" ]] && continue
    st=$(ps -o stat= -p "$p" 2>/dev/null | tr -d ' ')
    [[ "$st" == Z* ]] && continue
    grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null || continue
    best="$p"
    break
  done
  [[ -n "$best" ]] && {
    EXE_PID="$best"
    break
  }
  kill -0 "$BPID" 2>/dev/null || break
  sleep 2
done
[[ -n "$EXE_PID" ]] || {
  say "FAIL: game pid not discovered in 90s (see proton.log)"
  tail -20 "$OUT/proton.log" | tee -a "$LOG"
  exit 1
}
say "game pid: $EXE_PID"
ps -o pid=,etime=,pcpu=,stat=,cmd= -p "$EXE_PID" | tee -a "$LOG"

shot() { timeout 20 ffmpeg -y -f x11grab -video_size 1280x720 -i ":$DNUM" -frames:v 1 "$OUT/shot_$1.png" >/dev/null 2>&1 || say "screenshot $1 FAILED"; }
xdotool search --name "Thick" getwindowname %@ 2>/dev/null | head -5 | tee -a "$LOG" || true

# --- settle: enumerate-only poll until numobj plateau -----------------------
SETTLED=0
prev=""
plateau=0
for i in $(seq 1 15); do
  timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only \
    >"$OUT/enumerate_$i.txt" 2>&1
  rc=$?
  numobj=$(grep -o "'numobj': [0-9]*" "$OUT/enumerate_$i.txt" | grep -o "[0-9]*" | head -1)
  ncomp=$(grep -o "StateTreeComponents found: [0-9]*" "$OUT/enumerate_$i.txt" | grep -o "[0-9]*" | tail -1)
  say "settle try $i rc=$rc numobj=${numobj:-?} components=${ncomp:-?}"
  if [[ $rc = 0 && -n "$numobj" ]]; then
    if [[ -n "$prev" && "$numobj" -gt 0 ]]; then
      delta=$((numobj > prev ? numobj - prev : prev - numobj))
      [[ $delta -lt $((numobj / 100 + 1)) ]] && plateau=$((plateau + 1)) || plateau=0
    fi
    prev="$numobj"
    if [[ $plateau -ge 2 && "${ncomp:-0}" -ge 8 ]]; then
      SETTLED=1
      break
    fi
  fi
  kill -0 "$EXE_PID" 2>/dev/null || {
    say "FAIL: game died during settle"
    break
  }
  sleep 10
done
cp "$OUT/enumerate_$i.txt" "$OUT/enumerate_settled.txt" 2>/dev/null || true
tail -15 "$OUT/enumerate_settled.txt" 2>/dev/null | tee -a "$LOG"
shot "settle"
xdotool search --name "" getwindowname %@ 2>/dev/null | head -10 | tee -a "$LOG" || true
[[ "$SETTLED" = 1 ]] || say "WARN: settle plateau not confirmed within poll window (census still attempted)"

# --- optional scripted input synthesis --------------------------------------
if [[ "$INPUT_MODE" = clicks ]]; then
  say "input synthesis: xdotool scripted clicks/keys (fully automatic)"
  sleep 5
  xdotool mousemove 640 360 click 1 2>/dev/null || true
  sleep 10
  shot "click1"
  xdotool key Return 2>/dev/null || true
  sleep 15
  shot "click2"
  xdotool mousemove 640 500 click 1 2>/dev/null || true
  sleep 20
  shot "click3"
fi

# --- census + poll -----------------------------------------------------------
timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/laneB/live_census.py" "$EXE_PID" \
  "$OUT/census_$LABEL.json" >"$OUT/census_$LABEL.log" 2>&1
say "census exit=$? -> $OUT/census_$LABEL.json"
timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" \
  --duration-s 15 --interval-ms 250 --out "$OUT/series_$LABEL.jsonl" \
  >"$OUT/poll_$LABEL.log" 2>&1
say "poll done rows=$(wc -l <"$OUT/series_${LABEL}.jsonl" 2>/dev/null || echo 0)"
shot "end"

# --- UE log evidence ---------------------------------------------------------
{
  find "$PREFIX" "$REF_BUILD" -name "TAT*.log" -mmin -10 2>/dev/null | head -5
  for f in $(find "$PREFIX" "$REF_BUILD" -name "TAT*.log" -mmin -10 2>/dev/null | head -3); do
    echo "== $f ($(wc -l <"$f") lines)"
    grep -iE "LoadMap|Bringing World|LogInit|Display:|Total time|appError|Fatal|open |Travel" "$f" | tail -25
  done
} | tee "$OUT/uelog_$LABEL.txt" | tee -a "$LOG"
say "done: GAME_ARGS=[$GAME_ARGS] settled=$SETTLED plateau=$plateau out=$OUT"
exit 0
