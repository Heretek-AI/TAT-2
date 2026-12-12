#!/usr/bin/env bash
# dump2 (2026-12-11) — clone of Lane F drive_mission_f.sh (proven unattended
# PLAY -> Den -> CityMap -> MissionLobby -> briefing -> ticking Elway Manor)
# with dump2 identity: own prefix /tmp/opencode/tat2-dump2-prefix, Xvfb :99,
# out /tmp/opencode/dump2/<LABEL>, plus ACTOR_SNAP_TIMES hook running
# live_actors.py (named per-actor census + player-pos probe) at extra stops.
# Proven INERT in Shipping (do not retry): console grave/open, -ExecCmds,
# positional map args, UE4SS auto-exec. Menu flow is the only entry path.
# Lane F ladder (one-command, ~300s; verbatim in docs/loop/dump2/REPORT.md).
# SERIALISATION (hard): BLOCKED-BY-OWNER-PLAYING (exit 5) if a real-Steam
# tree is alive; wait-polls other tat2-lane*/dump2 prefixes <=600s (exit 4);
# own prefix only; copied install ~/tat2-ref-build only.
#
# Env:
#   LABEL       run label (default E1) -> OUT subdir + evidence tag
#   MAP_LABEL   human map name for reports (default: none = menu boot)
#   GAME_ARGS   full exe args, word-split intentionally
#               (default: -nosound -log ; add "-NullRHI -RenderOffScreen"
#                for headless-only, or a bare map arg first for travel)
#   SECONDS     outer timeout, hard cap 300 (default 270)
#   WAIT_S      other-lane wait-poll budget (default 600)
#   SNAP_TIMES  comma secs after pid-discovery for census snapshots
#               (default "120,200")
#   KEY_EVENTS  comma list AT:KEY  e.g. "80:Return,95:grave,97:Return"
#               (xdotool key names; fired on the private Xvfb display)
#   TYPE_EVENTS pipe list AT::TEXT e.g. "72::open /Game/Maps/X?listen"
#               (xdotool type; TEXT may contain spaces, not '|')
#   CLICK_EVENTS pipe list AT::X,Y  e.g. "75::640,360|95::640,500" (focus + click 1)
# Exit: 0 snapshots done; 3 steam/infra missing; 4 refused (other lane);
#       1 other failure. Cleanup always runs; prints leftover_game_procs: N.
set -u

LABEL="${LABEL:-D2F9}"
MAP_LABEL="${MAP_LABEL:-menu-boot}"
GAME_ARGS="${GAME_ARGS:--nosound -log}"
SECONDS_RUN="${SECONDS:-270}"
WAIT_S="${WAIT_S:-600}"
SNAP_TIMES="${SNAP_TIMES:-120,200}"
SHOT_TIMES="${SHOT_TIMES:-}"
KEY_EVENTS="${KEY_EVENTS:-}"
TYPE_EVENTS="${TYPE_EVENTS:-}"
CLICK_EVENTS="${CLICK_EVENTS:-}"
HOLD_EVENTS="${HOLD_EVENTS:-}"
LOOK_EVENTS="${LOOK_EVENTS:-}"
FIND_NAMES="${FIND_NAMES:-DT_HearingStimProperties}"
ACTOR_SNAP_TIMES="${ACTOR_SNAP_TIMES:-}"
ACTOR_ONLY_CLASSES="${ACTOR_ONLY_CLASSES:-}"
TELEPORT_EVENTS="${TELEPORT_EVENTS:-}"
TELEPORT_NEAREST_EVENTS="${TELEPORT_NEAREST_EVENTS:-}"
FTUE_POKE_AT="${FTUE_POKE_AT:-}"
FTUE_POKE_STATE="${FTUE_POKE_STATE:-1}"
GOTO_EVENTS="${GOTO_EVENTS:-}"
GOTO_CITYMAP_AT="${GOTO_CITYMAP_AT:-}"
SERVO_EVENTS="${SERVO_EVENTS:-}"
SERVO_STOP_CM="${SERVO_STOP_CM:-200}"
AIM_EVENTS="${AIM_EVENTS:-}"
AIM_ZOFF="${AIM_ZOFF:-0}"
NAV_FILE="${NAV_FILE:-}"
NAV_EDGES="${NAV_EDGES:-}"
NAV_WAIT_MISSION="${NAV_WAIT_MISSION:-0}"
CONTRACTS_AT="${CONTRACTS_AT:-}"
UFUNCTION_AT="${UFUNCTION_AT:-}"
UFUNCTION_NAME="${UFUNCTION_NAME:-}"
GDB_CALL_AT="${GDB_CALL_AT:-}"
GDB_TRAVEL_AT="${GDB_TRAVEL_AT:-}"
GDB_TRAVEL_MAP="${GDB_TRAVEL_MAP:-/Game/Maps/FTUE/FTUE_P}"
GDB_TRAVEL_TYPE="${GDB_TRAVEL_TYPE:-0}"
GDB_CTRAVEL_AT="${GDB_CTRAVEL_AT:-}"
GDB_CTRAVEL_URL="${GDB_CTRAVEL_URL:-/Game/Maps/FTUE/FTUE_P}"
GDB_TRAVEL_WORLD_AT="${GDB_TRAVEL_WORLD_AT:-}"
GDB_TW_PKG="${GDB_TW_PKG:-/Game/Maps/FTUE/FTUE_P}"
GDB_TW_ASSET="${GDB_TW_ASSET:-FTUE_P}"
GDB_FNAME_TRAVEL_AT="${GDB_FNAME_TRAVEL_AT:-}"
READ_FNAME_OBJ_AT="${READ_FNAME_OBJ_AT:-}"
GDB_UFN_NAME="${GDB_UFN_NAME:-GetFtueState}"
LIST_UFN_AT="${LIST_UFN_AT:-}"
LIST_UFN_SUBSTR="${LIST_UFN_SUBSTR:-}"
FNAME_AT="${FNAME_AT:-}"
FNAME_STRING="${FNAME_STRING:-}"
MAPNODE_AT="${MAPNODE_AT:-}"
FNAME_BYTES_AT="${FNAME_BYTES_AT:-}"
FNAME_BYTES_STRING="${FNAME_BYTES_STRING:-}"
GDB_TRAVEL_COPY_AT="${GDB_TRAVEL_COPY_AT:-}"
CONTRACT_POKE_AT="${CONTRACT_POKE_AT:-}"
CONTRACT_POKE_TAG="${CONTRACT_POKE_TAG:-}"
CONTRACT_POKE_STATE="${CONTRACT_POKE_STATE:-}"
CONTRACT_SET_ACTIVE="${CONTRACT_SET_ACTIVE:-0}"
NAV_SERVO_EVENTS="${NAV_SERVO_EVENTS:-}"
DEADLINE_PAD="${DEADLINE_PAD:-55}"
[[ "$SECONDS_RUN" -le 300 ]] || {
  echo "BLOCKED: SECONDS=$SECONDS_RUN > 300 cap"
  exit 2
}

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
REF_BUILD="${TAT_REF_BUILD:-$HOME/tat2-ref-build}"
PREFIX="${TAT_PREFIX:-/tmp/opencode/tat2-dump2-prefix}"
OUT="${TAT_OUT:-/tmp/opencode/dump2}/$LABEL"
EXE="$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
PROTON="$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton"
ORIG_PREFIX="$HOME/.steam/steam/steamapps/compatdata/3341000"
APPACF="$HOME/.steam/steam/steamapps/appmanifest_3341000.acf"
OWNER_EXE="$HOME/.steam/steam/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
DNUM=99
mkdir -p "$OUT"
LOG="$OUT/run_$LABEL.log"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }

# --- pre-flight: another lane active? wait-poll, never kill theirs ---------
other_lane_active() {
  pgrep -a -f "tat2-lanec-prefix|tat2-laneb-prefix|tat2-laneA-prefix|tat2-lanee-prefix|tat2-lanef-prefix" 2>/dev/null |
    grep -v "drive_mission" | grep -v "drive.sh" | grep -v "$$" || true
}
# Lane F hard stop: a NON-LANE tree mapped from the REAL Steam install
# means the owner is playing -> record BLOCKED-BY-OWNER-PLAYING, never launch.
owner_playing() {
  local p
  for p in $(pgrep -f "TAT-Win64-Shipping.exe" 2>/dev/null); do
    [[ -r "/proc/$p/maps" ]] || continue
    tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null | grep -q "bash -c" && continue
    if grep -aqF "Thick As Thieves/TAT/Binaries" "/proc/$p/maps" 2>/dev/null &&
      ! grep -aqF "tat2-ref-build" "/proc/$p/maps" 2>/dev/null; then
      echo "owner-playing pid=$p"
      grep -aF "TAT-Win64-Shipping.exe" "/proc/$p/maps" 2>/dev/null | head -2
      return 0
    fi
  done
  return 1
}
OP_OUT="$(owner_playing || true)"
if [[ -n "$OP_OUT" ]]; then
  printf '%s\n' "$OP_OUT" | tee -a "$LOG"
  say "BLOCKED-BY-OWNER-PLAYING: real Steam install tree alive; refusing launch"
  exit 5
fi
say "preflight(owner): no real-Steam-install TAT tree (owner not playing) $(date -Is)"
waited=0
while [[ -n "$(other_lane_active)" ]]; do
  if [[ waited -ge WAIT_S ]]; then
    say "BLOCKED-BY-LANE: another lane prefix still active after ${WAIT_S}s wait:"
    other_lane_active | tee -a "$LOG"
    exit 4
  fi
  say "other lane active, wait-poll ${waited}/${WAIT_S}s ..."
  sleep 15
  waited=$((waited + 15))
done
say "preflight: no other-lane prefix active (waited ${waited}s) $(date -Is)"

# E2 root-cause (fixed): bare maps-match counted OTHER lanes' exes (all
# lanes share ~/tat2-ref-build). Survivor 1840816 was Lane B's exe; E2's own
# exe had already died. Scope to OUR recorded EXE_PID / own PGID tree only.
own_survivors() {
  local cand pgid
  cand=""
  [[ -n "${EXE_PID:-}" ]] && cand="$cand $EXE_PID"
  if [[ -n "${PGID:-}" ]]; then
    for p in $(pgrep -g "$PGID" 2>/dev/null); do cand="$cand $p"; done
  fi
  for p in $cand; do
    [[ -r "/proc/$p/cmdline" ]] || continue
    tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null | grep -q "TAT-Win64-Shipping" || continue
    pgid=$(ps -o pgid= -p "$p" 2>/dev/null | tr -d ' ')
    if [[ "$p" = "${EXE_PID:-}" || "$pgid" = "${PGID:-}" ]]; then echo "$p"; fi
  done
}
# Informational only: other lanes' trees (never killed by this driver).
# shellcheck disable=SC2329 # invoked from cleanup() below
other_lane_procs() {
  pgrep -af "TAT-Win64-Shipping.exe" 2>/dev/null | grep -v "bash -c" || true
}
if [[ -n "$(own_survivors)" ]]; then
  say "own-prefix leftovers found, scoped wineserver -k + kill: $(own_survivors)"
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
    exit 3
  }
fi
sha256sum "$OWNER_EXE" >"$OUT/owner_before.txt" 2>&1
grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk|LastPlayed)"' "$APPACF" >>"$OUT/owner_before.txt" 2>&1
stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/owner_before.txt" 2>&1

# --- private Xvfb on :$DNUM -------------------------------------------------
if [[ -e "/tmp/.X${DNUM}-lock" ]]; then
  # dump2: a previous run can leave a stale lock after its Xvfb died with the
  # game (D2E8 XIO postmortem). Stale = lock file exists but no Xvfb owns it.
  # -x Xvfb avoids self-matching this script's own command line
  if pgrep -a -x Xvfb 2>/dev/null | grep -q ":${DNUM} "; then
    say "BLOCKER: display :$DNUM in use by a live Xvfb"
    exit 3
  fi
  say "WARN: removing stale /tmp/.X${DNUM}-lock (no Xvfb :$DNUM alive)"
  rm -f "/tmp/.X${DNUM}-lock" "/tmp/.X11-unix/X${DNUM}"
fi
Xvfb ":$DNUM" -screen 0 1280x720x24 -nolisten tcp -ac >"$OUT/xvfb.log" 2>&1 &
XVFB_PID=$!
sleep 2
kill -0 "$XVFB_PID" 2>/dev/null || {
  say "BLOCKER: Xvfb :$DNUM died (see xvfb.log)"
  exit 3
}
export DISPLAY=":$DNUM"

PGID=""
EXE_PID=""
# shellcheck disable=SC2329 # cleanup is invoked indirectly via the EXIT trap below
cleanup() {
  say "== cleanup =="
  local EP="${EXE_PID:-}" PG="${PGID:-}"
  # Kill our launcher group AND the exe's own group (exe reparents to init
  # when the launcher dies; group-only kill misses it — Lane C root-cause).
  [[ -n "$PG" ]] && kill -TERM -- "-$PG" 2>/dev/null
  if [[ -n "$EP" ]] && kill -0 "$EP" 2>/dev/null; then
    local epgid
    epgid=$(ps -o pgid= -p "$EP" 2>/dev/null | tr -d ' ')
    [[ -n "$epgid" && "$epgid" != "$PG" ]] && kill -TERM -- "-$epgid" 2>/dev/null
    kill -TERM "$EP" 2>/dev/null
  fi
  WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
  for i in $(seq 1 10); do
    sleep 2
    EXE_PID="$EP" PGID="$PG"
    [[ -n "$PG" ]] && kill -KILL -- "-$PG" 2>/dev/null
    if [[ -n "$EP" ]] && kill -0 "$EP" 2>/dev/null; then
      local e2
      e2=$(ps -o pgid= -p "$EP" 2>/dev/null | tr -d ' ')
      [[ -n "$e2" ]] && kill -KILL -- "-$e2" 2>/dev/null
      kill -KILL "$EP" 2>/dev/null
    fi
    WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
    # zombie-aware: Z-state pids are dead (init reaps); do not loop forever
    local alive=""
    for p in $(own_survivors); do
      [[ "$(ps -o stat= -p "$p" 2>/dev/null | cut -c1)" != "Z" ]] && alive="$alive $p"
    done
    [[ -z "$alive" ]] && break
    say "cleanup[$i] (10x2s confirm): own survivors remain:$alive"
  done
  EXE_PID="$EP" PGID="$PG"
  local N=0
  for p in $(own_survivors); do
    [[ "$(ps -o stat= -p "$p" 2>/dev/null | cut -c1)" != "Z" ]] && N=$((N + 1))
  done
  say "leftover_game_procs: $N  (own prefix $PREFIX only; EXE_PID=${EP:-none} PGID=${PG:-none})"
  say "other-lane TAT procs (untouched, informational):"
  other_lane_procs | tee -a "$LOG" || say "pgrep TAT-Win64-Shipping.exe: (none)"
  [[ -n "${XVFB_PID:-}" ]] && kill "$XVFB_PID" 2>/dev/null
  sha256sum "$OWNER_EXE" >"$OUT/owner_after.txt" 2>&1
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

say "== dump2 drive $LABEL map=$MAP_LABEL $(date -Is) budget=${SECONDS_RUN}s args: $GAME_ARGS =="
say "events: snaps=[$SNAP_TIMES] keys=[$KEY_EVENTS] types=[$TYPE_EVENTS] clicks=[$CLICK_EVENTS]"
# shellcheck disable=SC2016 # $6 must expand inside the child bash -c; positional args are passed explicitly after _
setsid bash -c '
  exec timeout -k 10s "$1" env DISPLAY=":$7" \
    STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
    STEAM_COMPAT_DATA_PATH="$2" STEAM_COMPAT_INSTALL_PATH="$3" \
    SteamAppId=3341000 SteamGameId=3341000 \
    "$4" run "$5" $6
' _ "${SECONDS_RUN}s" "$PREFIX" "$REF_BUILD" "$PROTON" "$EXE" "$GAME_ARGS" "$DNUM" \
  >"$OUT/proton.log" 2>&1 &
BPID=$!
PGID=$(ps -o pgid= -p "$BPID" 2>/dev/null | tr -d ' ')
say "launcher bgpid=$BPID pgid=${PGID:-unresolved}"

for _ in $(seq 1 90); do
  for p in $(pgrep -f "TAT-Win64-Shipping.exe" 2>/dev/null); do
    # dump2 fix (D2E1 root cause): the Proton steam.exe WRAPPER also matches
    # pgrep (exe path in argv) and its maps contain $EXE — Lane B shipped fix:
    # require cmdline[0] to BE the game exe, skip steam.exe wrappers + zombies.
    [[ -r "/proc/$p/cmdline" && -r "/proc/$p/maps" ]] || continue
    cmd0=$(tr '\0' ' ' <"/proc/$p/cmdline" 2>/dev/null | awk '{print $1}')
    [[ "$cmd0" == *steam.exe* ]] && continue
    [[ "$cmd0" == *TAT-Win64-Shipping.exe* ]] || continue
    [[ "$(ps -o stat= -p "$p" 2>/dev/null | cut -c1)" != "Z" ]] || continue
    if grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null; then
      EXE_PID="$p"
      break 2
    fi
  done
  kill -0 "$BPID" 2>/dev/null || break
  sleep 1
done
[[ -n "$EXE_PID" ]] || {
  say "FAIL: game pid not discovered in 90s (see proton.log)"
  tail -20 "$OUT/proton.log" | tee -a "$LOG"
  exit 1
}
say "game pid: $EXE_PID"
ps -o pid=,etime=,pcpu=,stat=,cmd= -p "$EXE_PID" | tee -a "$LOG"
T_DISC=$(date +%s)

shot() { timeout 20 ffmpeg -y -f x11grab -video_size 1280x720 -i ":$DNUM" -frames:v 1 "$OUT/shot_$1.png" >/dev/null 2>&1 || say "screenshot $1 FAILED"; }
winlist() { xdotool search --onlyvisible --name '.*' getwindowname %@ 2>/dev/null | head -10 | tee -a "$LOG" || true; }

# --- settle: plateau-gated enumerate poll (Lane B method) --------------------
SETTLED=0
prev=""
plateau=0
for i in $(seq 1 12); do
  timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only \
    >"$OUT/enumerate_settle_$i.txt" 2>&1
  rc=$?
  numobj=$(grep -o "'numobj': [0-9]*" "$OUT/enumerate_settle_$i.txt" | grep -o "[0-9]*" | head -1)
  ncomp=$(grep -o "StateTreeComponents found: [0-9]*" "$OUT/enumerate_settle_$i.txt" | grep -o "[0-9]*" | tail -1)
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
cp "$OUT/enumerate_settle_$i.txt" "$OUT/enumerate_settled.txt" 2>/dev/null || true
tail -15 "$OUT/enumerate_settled.txt" 2>/dev/null | tee -a "$LOG"
shot "settle"
winlist
[[ "$SETTLED" = 1 ]] || say "WARN: settle plateau not confirmed in poll window (snapshots still attempted)"

# --- snapshot helper ---------------------------------------------------------
snapshot() {
  local tag="$1"
  say "snapshot $tag at +$(($(date +%s) - T_DISC))s"
  timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only \
    >"$OUT/enum_$tag.txt" 2>&1
  say "enum_$tag rc=$?"
  timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/laneB/live_census.py" "$EXE_PID" \
    "$OUT/census_$tag.json" >"$OUT/census_$tag.log" 2>&1
  say "census_$tag rc=$? $(head -c 300 "$OUT/census_$tag.log" 2>/dev/null | tr '\n' ' ')"
  timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/laneC/gu_census.py" "$EXE_PID" \
    --out "$OUT/gucensus_$tag.json" >"$OUT/gucensus_$tag.log" 2>&1
  say "gucensus_$tag rc=$?"
  timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" \
    --duration-s 12 --interval-ms 250 --out "$OUT/series_$tag.jsonl" \
    >"$OUT/poll_$tag.log" 2>&1
  say "poll_$tag rc=$? rows=$(wc -l <"$OUT/series_$tag.jsonl" 2>/dev/null || echo 0)"
  # Lane F: FNamePool validation (static pool VA 0x1493bf640 + *2 offset)
  # shellcheck disable=SC2086 # FIND_NAMES is a deliberately word-split name list
  timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/laneF/fname_resolver.py" "$EXE_PID" \
    --validate --census --find $FIND_NAMES \
    --headers-dir "$REPO_ROOT/tools/ue4ss/output/CXXHeaderDump" \
    --out "$OUT/fname_$tag.json" >"$OUT/fname_$tag.log" 2>&1
  say "fname_$tag rc=$? $(head -c 400 "$OUT/fname_$tag.log" 2>/dev/null | tr '\n' ' ')"
  # dump2: named per-actor census + player position (read-only). Failure here
  # never fails the run; recorded verbatim for REPORT adjudication.
  timeout 240 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
    "$EXE_PID" --out "$OUT/actors_$tag.json" \
    ${ACTOR_ONLY_CLASSES:+--only-classes "$ACTOR_ONLY_CLASSES"} \
    >"$OUT/actors_$tag.log" 2>&1
  say "actors_$tag rc=$? $(tail -2 "$OUT/actors_$tag.log" 2>/dev/null | tr '\n' ' ')"
  timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
    "$EXE_PID" --player-pos >"$OUT/playerpos_$tag.json" 2>"$OUT/playerpos_$tag.log"
  say "playerpos_$tag rc=$? $(head -c 300 "$OUT/playerpos_$tag.json" 2>/dev/null | tr '\n' ' ')"
  shot "$tag"
  winlist
  ps -o pid=,etime=,pcpu=,stat= -p "$EXE_PID" 2>/dev/null | tee -a "$LOG" || say "game pid gone at $tag"
}

# --- event timeline ----------------------------------------------------------
# fire due KEY/TYPE/CLICK/SNAP events until all snaps done or budget -50s
declare -A fired_key=() fired_type=() fired_click=() fired_snap=() fired_shot=() fired_hold=() fired_look=() fired_tele=() fired_goto=() fired_servo=() fired_aim=() fired_nav=()
snaps_done=0
nsnap=0
IFS=',' read -ra _snaps <<<"$SNAP_TIMES"
nsnap=${#_snaps[@]}
deadline=$((SECONDS_RUN - DEADLINE_PAD))
while :; do
  now=$(($(date +%s) - T_DISC))
  [[ $now -ge $deadline ]] && {
    say "timeline budget reached at +${now}s"
    break
  }
  kill -0 "$EXE_PID" 2>/dev/null || {
    say "FAIL: game died at +${now}s"
    break
  }
  if [[ -n "$KEY_EVENTS" ]]; then
    for ev in ${KEY_EVENTS//,/ }; do
      at="${ev%%:*}"
      key="${ev#*:}"
      [[ "$at" =~ ^[0-9]+$ && -n "$key" ]] || {
        say "WARN: malformed KEY_EVENT skipped (want AT:KEY): $ev"
        continue
      }
      [[ -z "${fired_key[$ev]:-}" && $now -ge $at ]] && {
        fired_key[$ev]=1
        say "t=+$now xdotool key $key"
        xdotool key --delay 80 "$key" 2>>"$LOG" || say "key $key FAILED"
        sleep 2
        shot "key_$key"
      }
    done
  fi
  if [[ -n "$CLICK_EVENTS" ]]; then
    # CLICK_EVENTS format: pipe-separated AT::X,Y entries, e.g. "75::640,360|95::640,500"
    IFS='|' read -ra _cev <<<"$CLICK_EVENTS"
    for ev in "${_cev[@]}"; do
      [[ "$ev" == *::* ]] || {
        say "WARN: malformed CLICK_EVENT skipped (want AT::X,Y): $ev"
        continue
      }
      at="${ev%%::*}"
      xy="${ev#*::}"
      x="${xy%%,*}"
      y="${xy##*,}"
      [[ "$at" =~ ^[0-9]+$ && "$x" =~ ^[0-9]+$ && "$y" =~ ^[0-9]+$ ]] || {
        say "WARN: malformed CLICK_EVENT skipped: $ev"
        continue
      }
      [[ -z "${fired_click[$ev]:-}" && $now -ge $at ]] && {
        fired_click[$ev]=1
        say "t=+$now xdotool mousemove $x $y click 1"
        xdotool mousemove "$x" "$y" click 1 2>>"$LOG" || say "click FAILED"
        sleep 2
        shot "click_${at}"
      }
    done
  fi
  if [[ -n "$TYPE_EVENTS" ]]; then
    IFS='|' read -ra _tev <<<"$TYPE_EVENTS"
    for ev in "${_tev[@]}"; do
      # E4 root-cause (fixed): TYPE_EVENTS carried "92:grave" style entries
      # (no ::), so ${ev%%::*} yielded the whole "92:grave" and
      # [[ $now -ge $at ]] hit arithmetic syntax error. Validate: skip
      # malformed entries with a loud log line instead of breaking.
      [[ "$ev" == *::* ]] || {
        say "WARN: malformed TYPE_EVENT skipped (want AT::TEXT): $ev"
        continue
      }
      at="${ev%%::*}"
      txt="${ev#*::}"
      [[ "$at" =~ ^[0-9]+$ ]] || {
        say "WARN: non-numeric TYPE_EVENT time skipped: $ev"
        continue
      }
      [[ -z "${fired_type[$ev]:-}" && $now -ge $at ]] && {
        fired_type[$ev]=1
        say "t=+$now xdotool type: $txt"
        xdotool type --delay 60 -- "$txt" 2>>"$LOG" || say "type FAILED"
        sleep 2
        shot "type_${at}"
      }
    done
  fi
  # Lane F F2: HOLD_EVENTS pipe list AT::KEY:DURSEC; LOOK_EVENTS pipe
  # list AT::DX,DY (relative motion via xdotool mousemove_relative, twice
  # in 0.4s steps to spread raw-input deltas across frames).
  if [[ -n "$LOOK_EVENTS" ]]; then
    IFS='|' read -ra _lev <<<"$LOOK_EVENTS"
    for ev in "${_lev[@]}"; do
      [[ "$ev" == *::* ]] || {
        say "WARN: malformed LOOK_EVENT skipped: $ev"
        continue
      }
      at="${ev%%::*}"
      dxy="${ev#*::}"
      dx="${dxy%%,*}"
      dy="${dxy##*,}"
      [[ "$at" =~ ^[0-9]+$ && "$dx" =~ ^-?[0-9]+$ && "$dy" =~ ^-?[0-9]+$ ]] || {
        say "WARN: malformed LOOK_EVENT skipped: $ev"
        continue
      }
      [[ -z "${fired_look[$ev]:-}" && $now -ge $at ]] && {
        fired_look[$ev]=1
        say "t=+$now look dx=$dx dy=$dy"
        halfx=$((dx / 2))
        halfy=$((dy / 2))
        # '--' separator: negative deltas are parsed as options otherwise.
        xdotool mousemove_relative --sync -- "$halfx" "$halfy" 2>>"$LOG" || say "look FAILED"
        sleep 1
        xdotool mousemove_relative --sync -- "$halfx" "$halfy" 2>>"$LOG" || say "look2 FAILED"
        sleep 2
        shot "look_$at"
      }
    done
  fi
  if [[ -n "$HOLD_EVENTS" ]]; then
    IFS='|' read -ra _hev <<<"$HOLD_EVENTS"
    for ev in "${_hev[@]}"; do
      [[ "$ev" == *::* ]] || {
        say "WARN: malformed HOLD_EVENT skipped: $ev"
        continue
      }
      at="${ev%%::*}"
      kd="${ev#*::}"
      k="${kd%%:*}"
      dur="${kd##*:}"
      [[ "$at" =~ ^[0-9]+$ && -n "$k" && "$dur" =~ ^[0-9]+$ ]] || {
        say "WARN: malformed HOLD_EVENT skipped: $ev"
        continue
      }
      [[ -z "${fired_hold[$ev]:-}" && $now -ge $at ]] && {
        fired_hold[$ev]=1
        say "t=+$now keydown $k for ${dur}s"
        xdotool keydown "$k" 2>>"$LOG" || say "keydown $k FAILED"
        sleep "$dur"
        xdotool keyup "$k" 2>>"$LOG" || say "keyup $k FAILED"
        sleep 2
        shot "hold_$k"
      }
    done
  fi
  # dump2 TELEPORT_EVENTS: pipe list AT::X,Y,Z (UE cm). EXPERIMENTAL raw write
  # (live_actors.py --teleport-write): no engine sweep; before/after playerpos
  # probes recorded verbatim. Snap-back = honest negative result.
  if [[ -n "$TELEPORT_EVENTS" ]]; then
    IFS='|' read -ra _tev2 <<<"$TELEPORT_EVENTS"
    for ev in "${_tev2[@]}"; do
      [[ "$ev" == *::* ]] || {
        say "WARN: malformed TELEPORT_EVENT skipped: $ev"
        continue
      }
      at="${ev%%::*}"
      xyz="${ev#*::}"
      [[ "$at" =~ ^[0-9]+$ ]] || {
        say "WARN: malformed TELEPORT_EVENT skipped: $ev"
        continue
      }
      [[ -z "${fired_tele[$ev]:-}" && $now -ge $at ]] && {
        fired_tele[$ev]=1
        say "t=+$now TELEPORT-WRITE -> $xyz (EXPERIMENTAL-RAW)"
        timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --teleport-write "$xyz" --yes-i-mean-it \
          >"$OUT/teleport_${at}.json" 2>"$OUT/teleport_${at}.log"
        say "teleport_${at} rc=$? $(head -c 500 "$OUT/teleport_${at}.json" 2>/dev/null | tr '\n' ' ')"
        sleep 3
        timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --player-pos >"$OUT/teleport_${at}_after.json" 2>"$OUT/teleport_${at}_after.log"
        say "teleport_${at}_after rc=$? $(grep -o '"loc": \[[^]]*\]' "$OUT/teleport_${at}_after.json" 2>/dev/null | head -3 | tr '\n' ' ')"
        sleep 2
        shot "teleport_${at}"
      }
    done
  fi
  # dump2 NAV_SERVO_EVENTS: pipe list AT::SUBSTR — A* over NAV_FILE then walk.
  if [[ -n "$NAV_SERVO_EVENTS" ]]; then
    IFS='|' read -ra _nsev <<<"$NAV_SERVO_EVENTS"
    for ev in "${_nsev[@]}"; do
      [[ "$ev" == *::* ]] || { say "WARN: malformed NAV_SERVO_EVENT skipped: $ev"; continue; }
      at="${ev%%::*}"; sub="${ev#*::}"
      [[ "$at" =~ ^[0-9]+$ && -n "$sub" && -n "$NAV_FILE" ]] || {
        say "WARN: NAV_SERVO_EVENT needs AT::SUBSTR and NAV_FILE: $ev"; continue; }
      [[ -z "${fired_nav[$ev]:-}" && $now -ge $at ]] && {
        fired_nav[$ev]=1
        # Mission-load gate (D2E56/57): the walker must not start in the lobby /
        # while GU is still the hub ceiling. Poll st_dumper until numobj >= 100000.
        if [[ "$NAV_WAIT_MISSION" = 1 ]]; then
          for try in $(seq 1 18); do
            timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only \
              >"$OUT/navwait_$try.txt" 2>&1
            n=$(grep -o "'numobj': [0-9]*" "$OUT/navwait_$try.txt" | grep -o "[0-9]*" | head -1)
            say "nav-wait[$try] numobj=${n:-?}"
            if [[ -n "$n" && "$n" -ge 100000 ]]; then break; fi
            kill -0 "$EXE_PID" 2>/dev/null || { say "nav-wait: game died"; break; }
            sleep 5
          done
        fi
        say "t=+$now NAV-SERVO substr=$sub nav=$(basename "$NAV_FILE")"
        timeout 240 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --servo-nav "$sub" --nav-file "$NAV_FILE" ${NAV_EDGES:+--nav-edges "$NAV_EDGES"} \
          --servo-stop "$SERVO_STOP_CM" \
          >"$OUT/navservo_${at}.json" 2>"$OUT/navservo_${at}.log"
        say "navservo rc=$? $(python3 -c "
import json,sys
try: d=json.load(open('$OUT/navservo_${at}.json'))
except Exception as e: print('error',e); raise SystemExit
print('path_polys=%s waypoint_hits=%s final_in_range=%s final_dist=%s' % (
 d.get('path_polys'), d.get('waypoint_hits'), d.get('final_in_range'), d.get('final_dist_cm')))" 2>/dev/null)"
        shot "navservo_${at}"
      }
    done
  fi
  # dump2 AIM_EVENTS: pipe list AT::SUBSTR — write ControlRotation only,
  # immediately before an f press where the prompt needs the crosshair on it.
  if [[ -n "$AIM_EVENTS" ]]; then
    IFS='|' read -ra _aev <<<"$AIM_EVENTS"
    for ev in "${_aev[@]}"; do
      [[ "$ev" == *::* ]] || { say "WARN: malformed AIM_EVENT skipped: $ev"; continue; }
      at="${ev%%::*}"; sub="${ev#*::}"
      [[ "$at" =~ ^[0-9]+$ && -n "$sub" ]] || { say "WARN: malformed AIM_EVENT skipped: $ev"; continue; }
      [[ -z "${fired_aim[$ev]:-}" && $now -ge $at ]] && {
        fired_aim[$ev]=1
        timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --aim-at "$sub" --aim-zoff "${AIM_ZOFF:-0}" --cache "$OUT/pawn_cache.json" >"$OUT/aim_${at}.json" 2>"$OUT/aim_${at}.log"
        say "aim_${at} rc=$? $(grep -o '"dist_cm": [0-9.]*' "$OUT/aim_${at}.json" 2>/dev/null | head -1) $(grep -o '"bearing_deg": [-0-9.]*' "$OUT/aim_${at}.json" 2>/dev/null | head -1)"
      }
    done
  fi
  # dump2 FNAME_BYTES_AT / GDB_TRAVEL_COPY_AT: byte-search FNames and call
  # travel with a TSoftObjectPtr copied verbatim from a live BP_MapNode.
  if [[ -n "$FNAME_BYTES_AT" && -n "$FNAME_BYTES_STRING" && -z "${fired_fnb:-}" && $now -ge $FNAME_BYTES_AT ]]; then
    fired_fnb=1
    timeout 180 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --fname-bytes "$FNAME_BYTES_STRING" >"$OUT/fnb_${FNAME_BYTES_AT}.json" 2>"$OUT/fnb_${FNAME_BYTES_AT}.log"
    say "fname-bytes rc=$? $(head -c 200 "$OUT/fnb_${FNAME_BYTES_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  if [[ -n "$GDB_TRAVEL_COPY_AT" && -z "${fired_tc:-}" && $now -ge $GDB_TRAVEL_COPY_AT ]]; then
    fired_tc=1
    python3 - "$OUT/mapnode_${MAPNODE_AT:-0}.json" <<'PYX' >"$OUT/tc_src.env" 2>/dev/null || true
import json,sys
try: d=json.load(open(sys.argv[1]))
except Exception: raise SystemExit
for r in d.get("rows") or []:
    m=r.get("map") or {}
    if m.get("offset"):
        print(f"SRC={r['obj']}"); print(f"SOFF={m['offset']}"); break
PYX
    # locate the travel mgr + UFunction in THIS run (not a previous one)
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-object TATTravelMgr >"$OUT/tw_mgr.json" 2>"$OUT/tw_mgr.log" || true
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction ServerInitiateTravelToWorld >"$OUT/tw_ufn_ServerInitiateTravelToWorld.json" 2>"$OUT/tw_ufn.log" || true
    SRC=$(grep -m1 '^SRC=' "$OUT/tc_src.env" 2>/dev/null | cut -d= -f2-)
    SOFF=$(grep -m1 '^SOFF=' "$OUT/tc_src.env" 2>/dev/null | cut -d= -f2-)
    export SRC SOFF
    mgr=$(python3 -c "
import json
try: d=json.load(open('$OUT/tw_mgr.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    tu=$(python3 -c "
import json
try: d=json.load(open('$OUT/tw_ufn_ServerInitiateTravelToWorld.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    if [[ -n "${SRC:-}" && -n "${SOFF:-}" && -n "$mgr" && -n "$tu" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_travel_copy.sh" \
        "$EXE_PID" "$mgr" "$tu" "$SRC" "$SOFF" 0 >"$OUT/gdbtravelcopy.log" 2>&1 || true
      say "gdb-travel-copy rc=$? $(grep -E 'softpath|travel_copy_done|error' "$OUT/gdbtravelcopy.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 MAPNODE_AT: locate the soft map path inside live BP_MapNode objects.
  if [[ -n "$MAPNODE_AT" && -z "${fired_mapnode:-}" && $now -ge $MAPNODE_AT ]]; then
    fired_mapnode=1
    timeout 180 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --mapnode-map >"$OUT/mapnode_${MAPNODE_AT}.json" 2>"$OUT/mapnode_${MAPNODE_AT}.log"
    say "mapnode rc=$? $(head -c 300 "$OUT/mapnode_${MAPNODE_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  # dump2 FNAME_AT: resolve a string to an FName pool index (for soft paths).
  if [[ -n "$FNAME_AT" && -n "$FNAME_STRING" && -z "${fired_fname:-}" && $now -ge $FNAME_AT ]]; then
    fired_fname=1
    timeout 180 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-fname "$FNAME_STRING" >"$OUT/fnameidx_${FNAME_AT}.json" 2>"$OUT/fnameidx_${FNAME_AT}.log"
    say "fname rc=$? $(head -c 240 "$OUT/fnameidx_${FNAME_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  # dump2 LIST_UFN_AT: enumerate live UFunction names containing SUBSTR.
  if [[ -n "$LIST_UFN_AT" && -n "$LIST_UFN_SUBSTR" && -z "${fired_listufn:-}" && $now -ge $LIST_UFN_AT ]]; then
    fired_listufn=1
    timeout 180 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --list-ufunctions "$LIST_UFN_SUBSTR" \
      >"$OUT/ufnlist_${LIST_UFN_AT}.json" 2>"$OUT/ufnlist_${LIST_UFN_AT}.log"
    say "ufnlist rc=$? count=$(grep -c '"name":' "$OUT/ufnlist_${LIST_UFN_AT}.json" 2>/dev/null)"
  fi
  # dump2 GDB_TRAVEL_WORLD_AT: Conv_StringToName + ServerInitiateTravelToWorld.
  if [[ -n "$GDB_TRAVEL_WORLD_AT" && -z "${fired_tw:-}" && $now -ge $GDB_TRAVEL_WORLD_AT ]]; then
    fired_tw=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-object TATTravelMgr >"$OUT/tw_mgr.json" 2>"$OUT/tw_mgr.log" || true
    mgr=$(python3 -c "
import json
try: d=json.load(open('$OUT/tw_mgr.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    for fn in ServerInitiateTravelToWorld Conv_StringToName; do
      timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
        "$EXE_PID" --find-ufunction "$fn" >"$OUT/tw_ufn_$fn.json" 2>"$OUT/tw_ufn_$fn.log" || true
    done
    tu=$(python3 -c "
import json
try: d=json.load(open('$OUT/tw_ufn_ServerInitiateTravelToWorld.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    cu=$(python3 -c "
import json
try: d=json.load(open('$OUT/tw_ufn_Conv_StringToName.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    say "gdb-travel-world mgr=${mgr:-?} tufn=${tu:-?} cufn=${cu:-?} pkg=$GDB_TW_PKG"
    if [[ -n "$mgr" && -n "$tu" && -n "$cu" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_travel_world.sh" \
        "$EXE_PID" "$mgr" "$tu" "$cu" "$GDB_TW_PKG" "$GDB_TW_ASSET" 0 \
        >"$OUT/gdbtravelworld.log" 2>&1 || true
      say "gdb-travel-world rc=$? $(grep -E 'fnames|parms built|travel_world_done|error' "$OUT/gdbtravelworld.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 READ_FNAME_OBJ_AT: dump a live object's first 64 bytes (layout study).
  if [[ -n "$READ_FNAME_OBJ_AT" && -z "${fired_rfo:-}" && $now -ge $READ_FNAME_OBJ_AT ]]; then
    fired_rfo=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "GetFtueState" >"$OUT/rfo_ufn.json" 2>"$OUT/rfo_ufn.log" || true
    ufn=$(python3 -c "
import json
try: d=json.load(open('$OUT/rfo_ufn.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    if [[ -n "$ufn" ]]; then
      timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
        "$EXE_PID" --read-fname-obj "$ufn" >"$OUT/rfo_dump.json" 2>"$OUT/rfo_dump.log" || true
      say "rfo rc=$? ufn=$ufn"
    fi
  fi
  # dump2 GDB_FNAME_TRAVEL_AT: construct FNames via FUN_141137140, then travel.
  if [[ -n "$GDB_FNAME_TRAVEL_AT" && -z "${fired_ft:-}" && $now -ge $GDB_FNAME_TRAVEL_AT ]]; then
    fired_ft=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-object TATTravelMgr >"$OUT/ft_mgr.json" 2>"$OUT/ft_mgr.log" || true
    mgr=$(python3 -c "
import json
try: d=json.load(open('$OUT/ft_mgr.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "ServerInitiateTravelToWorld" >"$OUT/ft_ufn.json" 2>"$OUT/ft_ufn.log" || true
    tu=$(python3 -c "
import json
try: d=json.load(open('$OUT/ft_ufn.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    say "gdb-fname-travel mgr=${mgr:-?} ufn=${tu:-?} pkg=$GDB_TW_PKG asset=$GDB_TW_ASSET"
    if [[ -n "$mgr" && -n "$tu" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_fname_travel.sh" \
        "$EXE_PID" "$mgr" "$tu" 0x141137140 "$GDB_TW_PKG" "$GDB_TW_ASSET" 0 \
        >"$OUT/gdbfnametravel.log" 2>&1 || true
      say "gdb-fname-travel rc=$? $(grep -E 'fnames|travel_world_done|error|signaled' "$OUT/gdbfnametravel.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 GDB_CTRAVEL_AT: ProcessEvent APlayerController::ClientTravel.
  if [[ -n "$GDB_CTRAVEL_AT" && -z "${fired_gdbctravel:-}" && $now -ge $GDB_CTRAVEL_AT ]]; then
    fired_gdbctravel=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-object BP_TATThievesDenPlayerController_C \
      >"$OUT/gdbctravel_pc.json" 2>"$OUT/gdbctravel_pc.log" || true
    pc=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbctravel_pc.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "ClientTravel" >"$OUT/gdbctravel_ufn.json" 2>"$OUT/gdbctravel_ufn.log" || true
    ufn=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbctravel_ufn.json'))
except Exception: raise SystemExit
r=[x for x in (d.get('rows') or []) if x.get('class')=='Function']
print(r[0]['addr'] if r else '')" 2>/dev/null)
    say "gdb-ctravel pc=${pc:-?} ufn=${ufn:-?} url=$GDB_CTRAVEL_URL"
    if [[ -n "$pc" && -n "$ufn" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_clienttravel.sh" \
        "$EXE_PID" "$pc" "$ufn" "$GDB_CTRAVEL_URL" 0 >"$OUT/gdbctravel.log" 2>&1 || true
      say "gdb-ctravel rc=$? $(grep -E 'parms_ok|clienttravel_done|error' "$OUT/gdbctravel.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 GDB_TRAVEL_AT: ProcessEvent UTATTravelMgr::ServerInitiateTravel.
  if [[ -n "$GDB_TRAVEL_AT" && -z "${fired_gdbtravel:-}" && $now -ge $GDB_TRAVEL_AT ]]; then
    fired_gdbtravel=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-object TATTravelMgr >"$OUT/gdbtravel_mgr.json" 2>"$OUT/gdbtravel_mgr.log" || true
    mgr=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbtravel_mgr.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "ServerInitiateTravel" >"$OUT/gdbtravel_ufn.json" 2>"$OUT/gdbtravel_ufn.log" || true
    ufn=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbtravel_ufn.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    say "gdb-travel mgr=${mgr:-?} ufn=${ufn:-?} map=$GDB_TRAVEL_MAP type=$GDB_TRAVEL_TYPE"
    if [[ -n "$mgr" && -n "$ufn" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_travel.sh" \
        "$EXE_PID" "$mgr" "$ufn" "$GDB_TRAVEL_MAP" "$GDB_TRAVEL_TYPE" \
        >"$OUT/gdbtravel.log" 2>&1 || true
      say "gdb-travel rc=$? $(grep -E 'parms_ok|travel_call_done|error' "$OUT/gdbtravel.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 GDB_CALL_AT: locate the live save + UFunction, then ProcessEvent-call
  # it in-process through gdb (experimental; may crash the game).
  if [[ -n "$GDB_CALL_AT" && -z "${fired_gdbcall:-}" && $now -ge $GDB_CALL_AT ]]; then
    fired_gdbcall=1
    timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-save >"$OUT/gdbsave.json" 2>"$OUT/gdbsave.log" || true
    save=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbsave.json'))
except Exception: raise SystemExit
print(max((c['addr'] for c in d.get('save_candidates') or []), key=lambda a:int(a,16)))" 2>/dev/null)
    timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "$GDB_UFN_NAME" >"$OUT/gdbufn.json" 2>"$OUT/gdbufn.log" || true
    ufn=$(python3 -c "
import json
try: d=json.load(open('$OUT/gdbufn.json'))
except Exception: raise SystemExit
r=d.get('rows') or []
print(r[0]['addr'] if r else '')" 2>/dev/null)
    say "gdb-call save=${save:-?} ufn=${ufn:-?}"
    if [[ -n "$save" && -n "$ufn" ]]; then
      bash "$REPO_ROOT/tools/re/offline_dump/dump2/gdb_call_ufunction.sh" \
        "$EXE_PID" "$save" "$ufn" 32 >"$OUT/gdbcall.log" 2>&1 || true
      say "gdb-call rc=$? $(grep -E 'buf=|ret_byte=' "$OUT/gdbcall.log" | tr '\n' ' ')"
    fi
  fi
  # dump2 UFUNCTION_AT: locate a live UFunction object for ProcessEvent calls.
  if [[ -n "$UFUNCTION_AT" && -n "$UFUNCTION_NAME" && -z "${fired_ufn:-}" && $now -ge $UFUNCTION_AT ]]; then
    fired_ufn=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-ufunction "$UFUNCTION_NAME" \
      >"$OUT/ufn_${UFUNCTION_AT}.json" 2>"$OUT/ufn_${UFUNCTION_AT}.log"
    say "ufn rc=$? $(head -c 400 "$OUT/ufn_${UFUNCTION_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  # dump2 CONTRACTS_AT / CONTRACT_POKE_AT: read or write saved contract state.
  if [[ -n "$CONTRACTS_AT" && -z "${fired_contracts:-}" && $now -ge $CONTRACTS_AT ]]; then
    fired_contracts=1
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-contracts --out "$OUT/contracts_${CONTRACTS_AT}.json" \
      >"$OUT/contracts_${CONTRACTS_AT}.stdout" 2>"$OUT/contracts_${CONTRACTS_AT}.log"
    say "contracts rc=$? $(head -c 300 "$OUT/contracts_${CONTRACTS_AT}.stdout" 2>/dev/null | tr '\n' ' ')"
  fi
  if [[ -n "$CONTRACT_POKE_AT" && -z "${fired_contract_poke:-}" && $now -ge $CONTRACT_POKE_AT ]]; then
    fired_contract_poke=1
    say "t=+$now CONTRACT-POKE tag=$CONTRACT_POKE_TAG state=$CONTRACT_POKE_STATE active=$CONTRACT_SET_ACTIVE"
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --contract-poke "$CONTRACT_POKE_TAG" --contract-state "$CONTRACT_POKE_STATE" \
      ${CONTRACT_SET_ACTIVE:+--set-active} \
      >"$OUT/contractpoke_${CONTRACT_POKE_AT}.json" 2>"$OUT/contractpoke_${CONTRACT_POKE_AT}.log" || true
    say "contract-poke rc=$? $(head -c 400 "$OUT/contractpoke_${CONTRACT_POKE_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  # dump2 SERVO_EVENTS: pipe list AT::SUBSTR:ITERATIONS[:HOLD_SEC] — closed
  # loop: aim via ControlRotation, walk with a real W hold, re-probe distance.
  # Stops early when distance <= SERVO_STOP_CM (default 200 cm).
  if [[ -n "$SERVO_EVENTS" ]]; then
    IFS='|' read -ra _sev <<<"$SERVO_EVENTS"
    for ev in "${_sev[@]}"; do
      [[ "$ev" == *::* ]] || { say "WARN: malformed SERVO_EVENT skipped: $ev"; continue; }
      at="${ev%%::*}"; spec="${ev#*::}"
      sub="${spec%%:*}"; rest="${spec#*:}"
      iters="${rest%%:*}"; hold="${rest#*:}"
      [[ "$hold" == "$rest" ]] && hold="1"
      [[ "$iters" == "$sub" ]] && iters="8"
      [[ "$at" =~ ^[0-9]+$ && -n "$sub" && "$iters" =~ ^[0-9]+$ ]] || {
        say "WARN: malformed SERVO_EVENT skipped: $ev"; continue; }
      [[ -z "${fired_servo[$ev]:-}" && $now -ge $at ]] && {
        fired_servo[$ev]=1
        say "t=+$now SERVO start substr=$sub iters=$iters hold=${hold}s stop<=${SERVO_STOP_CM}cm"
        timeout 240 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --servo "$sub" --servo-iters "$iters" --servo-hold "$hold" \
          --servo-stop "$SERVO_STOP_CM" --servo-strafe \
          >"$OUT/servo_${at}.json" 2>"$OUT/servo_${at}.log"
        rc=$?
        say "servo rc=$rc $(python3 - "$OUT/servo_${at}.json" <<'PYEOF'
import json,sys
try:
    d=json.load(open(sys.argv[1]))
except Exception as e:
    print("error:",e); raise SystemExit
its=d.get("iterations") or []
last=its[-1] if its else {}
print("in_range=%s iters=%d last=%scm last_action=%s" % (
    d.get("in_range"), len(its), last.get("dist_cm"), last.get("action")))
for r in its[:12]:
    print("  [%d] %scm bearing=%s %s" % (r.get("i"), r.get("dist_cm"), r.get("bearing"), r.get("action")))
PYEOF
)"
        shot "servo_${at}"
        say "servo done: last_dist=${dist:-?}"
      }
    done
  fi
  # dump2 GOTO_CITYMAP_AT: stand at the live BP_CityMap tabletop and aim at it
  if [[ -n "$GOTO_CITYMAP_AT" && -z "${fired_citymap:-}" && $now -ge $GOTO_CITYMAP_AT ]]; then
    fired_citymap=1
    say "t=+$now GOTO-CITYMAP (tabletop-derived stand)"
    timeout 150 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --goto-citymap --yes-i-mean-it >"$OUT/goto_citymap.json" 2>"$OUT/goto_citymap.log"
    say "goto_citymap rc=$? $(head -c 500 "$OUT/goto_citymap.json" 2>/dev/null | tr '\n' ' ')"
    sleep 1
    shot "citymap"
  fi
  # dump2 GOTO_EVENTS: pipe list AT::CLASS_SUBSTR[:DIST[:PITCH]] — writes
  # RelativeLocation AND RelativeRotation so the camera faces the target.
  if [[ -n "$GOTO_EVENTS" ]]; then
    IFS='|' read -ra _gev <<<"$GOTO_EVENTS"
    for ev in "${_gev[@]}"; do
      [[ "$ev" == *::* ]] || { say "WARN: malformed GOTO_EVENT skipped: $ev"; continue; }
      at="${ev%%::*}"; spec="${ev#*::}"
      sub="${spec%%:*}"; rest="${spec#*:}"; dist="${rest%%:*}"; pitch="${rest#*:}"
      [[ "$pitch" == "$rest" ]] && pitch=""
      [[ "$dist" == "$spec" ]] && dist=""
      [[ "$at" =~ ^[0-9]+$ && -n "$sub" ]] || { say "WARN: malformed GOTO_EVENT skipped: $ev"; continue; }
      [[ -z "${fired_goto[$ev]:-}" && $now -ge $at ]] && {
        fired_goto[$ev]=1
        say "t=+$now GOTO-ACTOR substr=$sub dist=${dist:-120} pitch=${pitch:--35}"
        timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --goto-actor "$sub" ${dist:+--goto-dist "$dist"} ${pitch:+--goto-pitch "$pitch"} ${GOTO_KEEPZ:+--goto-keepz} \
          --yes-i-mean-it >"$OUT/goto_${at}.json" 2>"$OUT/goto_${at}.log"
        say "goto_${at} rc=$? $(head -c 380 "$OUT/goto_${at}.json" 2>/dev/null | tr '\n' ' ')"
        sleep 1
        shot "goto_${at}"
      }
    done
  fi
  # dump2 FTUE_POKE_AT: at AT sec, write ETATSavedFtueState into the live
  # TATSaveGame (copied prefix only). Purpose: prove the decoded FTUE gate
  # (BP_ThievesDenFTUELoader: GetFtueState()==1 -> stream ThievesDenTest_FTUE).
  if [[ -n "$FTUE_POKE_AT" && -z "${fired_ftue:-}" && $now -ge $FTUE_POKE_AT ]]; then
    fired_ftue=1
    say "t=+$now FTUE-POKE state=$FTUE_POKE_STATE"
    timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-save --ftue-poke "$FTUE_POKE_STATE" --yes-i-mean-it \
      >"$OUT/ftuepoke_${FTUE_POKE_AT}.json" 2>"$OUT/ftuepoke_${FTUE_POKE_AT}.log"
    say "ftuepoke rc=$? $(head -c 400 "$OUT/ftuepoke_${FTUE_POKE_AT}.json" 2>/dev/null | tr '\n' ' ')"
    sleep 2
    timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
      "$EXE_PID" --find-save >"$OUT/ftuesave_${FTUE_POKE_AT}.json" 2>&1
    say "ftuesave rc=$? $(head -c 220 "$OUT/ftuesave_${FTUE_POKE_AT}.json" 2>/dev/null | tr '\n' ' ')"
  fi
  # dump2 TELEPORT_NEAREST_EVENTS: pipe list AT::CLASS_SUBSTR[:ZOFF]
  if [[ -n "$TELEPORT_NEAREST_EVENTS" ]]; then
    IFS='|' read -ra _tnev <<<"$TELEPORT_NEAREST_EVENTS"
    for ev in "${_tnev[@]}"; do
      [[ "$ev" == *::* ]] || { say "WARN: malformed TELEPORT_NEAREST_EVENT skipped: $ev"; continue; }
      at="${ev%%::*}"; spec="${ev#*::}"
      sub="${spec%%:*}"; zoff="${spec#*:}"
      [[ "$zoff" == "$spec" ]] && zoff=""
      [[ "$at" =~ ^[0-9]+$ && -n "$sub" ]] || { say "WARN: malformed TELEPORT_NEAREST_EVENT skipped: $ev"; continue; }
      [[ -z "${fired_tele[$ev]:-}" && $now -ge $at ]] && {
        fired_tele[$ev]=1
        say "t=+$now TELEPORT-NEAREST substr=$sub zoff=${zoff:-90} (EXPERIMENTAL-RAW)"
        timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --teleport-nearest "$sub" ${zoff:+--teleport-zoff "$zoff"} --yes-i-mean-it \
          >"$OUT/teleportn_${at}.json" 2>"$OUT/teleportn_${at}.log"
        say "teleportn_${at} rc=$? $(head -c 400 "$OUT/teleportn_${at}.json" 2>/dev/null | tr '\n' ' ')"
        sleep 2
        timeout 90 python3 "$REPO_ROOT/tools/re/offline_dump/dump2/live_actors.py" \
          "$EXE_PID" --player-pos >"$OUT/teleportn_${at}_after.json" 2>"$OUT/teleportn_${at}_after.log"
        say "teleportn_${at}_after rc=$? $(grep -o '"loc": \[[^]]*\]' "$OUT/teleportn_${at}_after.json" 2>/dev/null | head -2 | tr '\n' ' ')"
        sleep 1
        shot "teleportn_${at}"
      }
    done
  fi
  for at in "${_snaps[@]}"; do
    [[ -z "${fired_snap[$at]:-}" && $now -ge $at ]] && {
      fired_snap[$at]=1
      snapshot "s${at}"
      snaps_done=$((snaps_done + 1))
    }
  done
  # Lane F: periodic screenshot-only stops (menu-flow mapping, hash-diffable)
  if [[ -n "$SHOT_TIMES" ]]; then
    IFS=',' read -ra _shots <<<"$SHOT_TIMES"
    for at in "${_shots[@]}"; do
      [[ -z "${fired_shot[$at]:-}" && $now -ge $at ]] && {
        fired_shot[$at]=1
        say "t=+$now shot-only stop s$at"
        shot "s$at"
        winlist
      }
    done
  fi
  [[ $snaps_done -ge $nsnap ]] && {
    say "all $nsnap snapshots done"
    break
  }
  sleep "${TIMELINE_SLEEP:-5}"
done

# --- UE log evidence ---------------------------------------------------------
{
  find "$PREFIX" "$REF_BUILD" -name "TAT*.log" -mmin -15 2>/dev/null | head -5
  for f in $(find "$PREFIX" "$REF_BUILD" -name "TAT*.log" -mmin -15 2>/dev/null | head -3); do
    echo "== $f ($(wc -l <"$f") lines)"
    grep -iE "LoadMap|Bringing World|LogInit|Travel|open |Console|Teleport|appError|Fatal" "$f" | tail -30
  done
} | tee "$OUT/uelog.txt" | tee -a "$LOG"
say "done: LABEL=$LABEL map=$MAP_LABEL settled=$SETTLED plateau=$plateau snaps=$snaps_done/$nsnap out=$OUT"
exit 0
