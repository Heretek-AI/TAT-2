#!/usr/bin/env bash
# Lane A Track-2 prototype: fully automatic Proton launch snapshot.
# NEVER modifies the Steam install; prefix in /tmp only. Time-boxed.
# Usage: launch_snapshot.sh [timeoutSeconds] [extraUEargs...]
# Env overrides: LANE_PREFIX (default /tmp/opencode/tat2-laneA-prefix),
#   LANE_LOGD (default /tmp/opencode/laneA_launch), ALLOW_SHARED_HOST=1 to
#   bypass the shared-host pre-flight refusal (not recommended on this host).
#
# Cleanup hardening (2026-12-10 incident, pid 661322 survivor):
#  - launch in its OWN session/process-group (setsid) so one group-kill
#    reaps timeout+proton+wineserver+game exe tree;
#  - wineserver -k scoped to this prefix (WINEPREFIX=), never a global kill;
#  - pgrep-confirm LOOP (exe name + prefix cmdline) until zero or FAIL loud;
#  - pre-flight REFUSAL if any other tat2-*-prefix game is active.
set -uo pipefail
SECS="${1:-180}"
shift || true
STEAM_GAME="$HOME/.steam/steam/steamapps/common/Thick As Thieves"
EXE="$STEAM_GAME/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
PROTON="$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton"
PFX="${LANE_PREFIX:-/tmp/opencode/tat2-laneA-prefix}"
LOGD="${LANE_LOGD:-/tmp/opencode/laneA_launch}"
INSTALL_COMPAT="$(dirname "$(dirname "$(dirname "$EXE")")")" # .../Thick As Thieves
mkdir -p "$PFX" "$LOGD"
TS=$(date +%Y%m%dT%H%M%S)
LOG="$LOGD/TAT_$TS.log"

survivors() { # echo our-prefix survivors (exclude this script / grep noise)
  pgrep -a -f "TAT-Win64-Shipping" 2>/dev/null | grep -F "$PFX" | grep -v "launch_snapshot" || true
  pgrep -a -f "proton run" 2>/dev/null | grep -F "$PFX" | grep -v "launch_snapshot" || true
}
other_lane_active() { # any tat2-*-prefix game NOT ours (shared-host hygiene)
  pgrep -a -f "TAT-Win64-Shipping" 2>/dev/null | grep -F "tat2-" | grep -vF "$PFX" |
    grep -v "launch_snapshot" || true
}
cleanup() { # group kill -> wineserver -k (our prefix only) -> confirm loop
  [[ -n "${PGID:-}" ]] && kill -TERM -- "-$PGID" 2>/dev/null
  WINEPREFIX="$PFX/pfx" WINELOADERNOEXEC=1 wineserver -k 2>/dev/null || true
  pkill -TERM -f "$PFX" 2>/dev/null || true
  for i in 1 2 3 4 5 6 7 8 9 10; do
    sleep 2
    [[ -n "${PGID:-}" ]] && kill -KILL -- "-$PGID" 2>/dev/null
    W="$PFX/pfx"
    [[ -d "$W" ]] && WINEPREFIX="$W" wineserver -k 2>/dev/null || true
    S="$(survivors)"
    [[ -z "$S" ]] && {
      echo "CONFIRMED: no LaneA-prefix survivors after ${i} check(s)"
      return 0
    }
    echo "cleanup[$i]: still alive: $S"
  done
  echo "FAIL: survivors remain after cleanup loop:"
  survivors
  return 1
}

# --- pre-flight: Steam client must be up; refuse on shared host ----------
pgrep -f "steam" >/dev/null 2>&1 || {
  echo "BLOCKER: Steam client not running (no interactive login permitted)"
  exit 3
}
[[ -x "$EXE" ]] && [[ -x "$PROTON" ]] || {
  echo "BLOCKER: exe/proton missing: $EXE | $PROTON"
  exit 3
}
OTHER="$(other_lane_active)"
if [[ -n "$OTHER" ]] && [[ "${ALLOW_SHARED_HOST:-0}" != "1" ]]; then
  echo "REFUSED (shared-host hygiene): another lane prefix is active, wait or set ALLOW_SHARED_HOST=1:"
  echo "$OTHER"
  exit 4
fi
echo "== launch $(date -Is) timeout=${SECS}s exe=$EXE prefix=$PFX"

# Clean ONLY our own leftovers first, then verify zero before launch.
PGID=""
cleanup || true
[[ -n "$(survivors)" ]] && {
  echo "REFUSED: own-prefix survivors before launch:"
  survivors
  exit 4
}

# --- launch in own session/group; timeout inside the group ----------------
# No xvfb-run wrapper: Proton picks DISPLAY=:0 on this host; an xvfb-run
# parent was the XIO-timeout/stale-display failure mode in run #1.
# shellcheck disable=SC2016 # $HOME/$1..$3 expand in the setsid child, single quotes intended
setsid bash -c '
  exec timeout -k 10s "$1" env \
    STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
    STEAM_COMPAT_DATA_PATH="$2" STEAM_COMPAT_INSTALL_PATH="$3" \
    SteamAppId=3341000 SteamGameId=3341000 \
    "$4" run "$5" -NullRHI -RenderOffScreen -nosound "${@:6}"
' _ "${SECS}s" "$PFX" "$INSTALL_COMPAT" "$PROTON" "$EXE" "$@" >"$LOG" 2>&1 &
BGPID=$!
PGID=$(ps -o pgid= -p "$BGPID" 2>/dev/null | tr -d ' ')
echo "bgpid=$BGPID pgid=${PGID:-unresolved} log=$LOG"
wait "$BGPID"
RC=$?
echo "proton-exit:$RC log=$LOG"
sleep 2
cleanup || echo "WARN: cleanup incomplete — see survivors above"
echo "--- UE log evidence (prefix Saved/Logs) ---"
find "$PFX" -name "TAT*.log" 2>/dev/null | head -3 | while read -r f; do
  echo "== $f ($(wc -l <"$f") lines)"
  grep -iE "LogInit|Display:|LoadMap|Bringing World|Total time|appError|Fatal" "$f" | tail -10
done
grep -iE "LogInit|Display:|Error|Fatal|LoadMap|Bringing World|Total time|appError" "$LOG" 2>/dev/null | tail -15 || true
