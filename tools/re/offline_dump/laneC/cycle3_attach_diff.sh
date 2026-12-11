#!/usr/bin/env bash
# Lane C cycle3 — plateau-gated attach snapshot + live-vs-static diff pipeline.
#
# Reuses laneC_snapshot.sh lessons, hardened:
#  - pre-flight: if ANY other lane's tat2-*-prefix has a live TAT exe, WAIT
#    (poll every 10s, max 600s) — never kill another lane's tree.
#  - setsid process-group launch, prefix-scoped wineserver -k, pgrep-confirm.
#  - plateau gate: poll st_dumper --enumerate-only until numobj stops
#    growing (<1% over 3 consecutive 5s reads AND >=9 components) — NOT first-ready.
#  - then: st_dumper poll + census walk (gu_census.py) + GDB descriptor walk.
#  - auto-kill own tree only; confirm zero own-launch leftovers.
# Outputs: /tmp/opencode/laneC-cycle3/ (gitignored). No game/ writes.
set -u
REF_BUILD="${TAT_REF_BUILD:-$HOME/tat2-ref-build}"
PREFIX="${TAT_PREFIX:-/tmp/opencode/tat2-lanec-prefix}"
OUT="${TAT_OUT:-/tmp/opencode/laneC-cycle3}"
SECONDS_BUDGET="${TAT_SECONDS:-300}"
GAME_ARGS="${TAT_GAME_ARGS:--NullRHI -RenderOffScreen -nosound}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
EXE="$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
PROTON="$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton"
ORIG_PREFIX="$HOME/.steam/steam/steamapps/compatdata/3341000"
APPACF="$HOME/.steam/steam/steamapps/appmanifest_3341000.acf"
mkdir -p "$OUT"
TS="$(date +%Y%m%dT%H%M%S)"
LOG="$OUT/cycle3_$TS.log"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }

# exe_path_of <pid> -> prints mapped EXE path or empty (own-lane scoping)
exe_path_of() {
  local p="$1"
  [[ -r "/proc/$p/maps" ]] && grep -aoF "$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe" "/proc/$p/maps" 2>/dev/null | head -1
}

say "== Lane C cycle3 attach-diff =="
say "date: $(date -Is) ref_build=$REF_BUILD prefix=$PREFIX out=$OUT seconds=$SECONDS_BUDGET args=$GAME_ARGS"

# --- pre-flight other-lane guard: WAIT, never kill foreign trees ----------
# Another lane's exe = TAT exe mapped from a DIFFERENT prefix tree
# (tat2-laneA-prefix / tat2-laneb-prefix) or any TAT exe not under our prefix.
waited=0
while :; do
  foreign=""
  for p in $(pgrep -f 'TAT-Win64-Shipping\.exe' 2>/dev/null); do
    ep="$(exe_path_of "$p")"
    # foreign if exe lives under a tat2-ref-build copy but its WINEPREFIX
    # (environ STEAM_COMPAT_DATA_PATH) is not ours, OR exe path unknown.
    if [[ -n "$ep" ]]; then
      cdp="$(tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep '^STEAM_COMPAT_DATA_PATH=' | cut -d= -f2-)"
      if [[ -n "$cdp" && "$cdp" != "$PREFIX" ]]; then foreign="$foreign $p(cdp=$cdp)"; fi
    else
      foreign="$foreign $p(unknown-exe)"
    fi
  done
  if [[ -z "$foreign" ]]; then
    say "pre-flight: no foreign TAT exe (waited ${waited}s)"
    break
  fi
  if [[ "$waited" -ge 600 ]]; then
    say "FAIL: foreign TAT exe(s) still alive after 600s wait:$foreign — refusing to launch/kill another lane"
    exit 3
  fi
  say "pre-flight: foreign TAT exe(s) alive:$foreign — waiting 10s (never killing another lane)"
  sleep 10
  waited=$((waited + 10))
done

[[ -x "$EXE" ]] || {
  say "FAIL: exe missing $EXE"
  exit 1
}
[[ -x "$PROTON" ]] || {
  say "FAIL: proton missing"
  exit 1
}
printf '3341000' >"$REF_BUILD/TAT/Binaries/Win64/steam_appid.txt" 2>/dev/null || true
if [[ ! -d "$PREFIX/pfx" ]]; then
  say "copying prefix $ORIG_PREFIX -> $PREFIX ..."
  cp -a "$ORIG_PREFIX" "$PREFIX" || {
    say "FAIL: prefix copy"
    exit 1
  }
fi
grep -q '"buildid"[[:space:]]*"25076818"' "$APPACF" || say "WARN: appmanifest buildid != 25076818"
say "steam_client: $(pgrep -f steamwebhelper >/dev/null && echo RUNNING || echo NOT-RUNNING)"
sha256sum "$APPACF" "$EXE" >"$OUT/hashes_before_$TS.txt"
grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk)"' "$APPACF" >"$OUT/hashes_before_$TS.txt.id" || true
stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/hashes_before_$TS.txt" 2>/dev/null || true

EXE_PID=""
CLEANED=0
cleanup() {
  local rc=$?
  [[ "$CLEANED" = 1 ]] && exit "$rc"
  CLEANED=1
  say "== cleanup =="
  # Kill OUR launcher process group only (setsid leader), then wineserver -k on OUR prefix.
  if [[ -n "${LAUNCHER_PID:-}" ]]; then
    kill -TERM -- "-$LAUNCHER_PID" 2>/dev/null || true
    sleep 2
    kill -KILL -- "-$LAUNCHER_PID" 2>/dev/null || true
  fi
  if [[ -n "$EXE_PID" ]] && kill -0 "$EXE_PID" 2>/dev/null; then
    local pg
    pg="$(ps -o pgid= -p "$EXE_PID" 2>/dev/null | tr -d ' ')"
    [[ -n "$pg" ]] && kill -TERM -- "-$pg" 2>/dev/null || true
    kill -TERM "$EXE_PID" 2>/dev/null || true
    sleep 3
    [[ -n "$pg" ]] && kill -KILL -- "-$pg" 2>/dev/null || true
    kill -KILL "$EXE_PID" 2>/dev/null || true
    say "killed own game pid $EXE_PID (pgid ${pg:-?})"
  fi
  WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
  # Confirm loop scoped to OUR exe (maps contain our EXE path) — foreign lanes untouched.
  local mine=""
  for _try in 1 2 3 4 5 6; do
    mine=""
    for p in $(pgrep -f 'TAT-Win64-Shipping\.exe' 2>/dev/null); do
      [[ -r "/proc/$p/maps" ]] && grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null && mine="$mine $p"
    done
    [[ -z "$mine" ]] && break
    sleep 2
    WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null || true
  done
  if [[ -n "$mine" ]]; then say "FAIL: own-launch exe(s) still alive after kill:$mine"; else say "clean: no own-launch TAT-Win64-Shipping.exe process"; fi
  sha256sum "$APPACF" "$EXE" >"$OUT/hashes_after_$TS.txt" 2>/dev/null || true
  stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/hashes_after_$TS.txt" 2>/dev/null || true
  local id_b id_a
  id_b="$(cat "$OUT/hashes_before_$TS.txt.id" 2>/dev/null)"
  id_a="$(grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk)"' "$APPACF" 2>/dev/null)"
  if [[ -n "$id_b" && "$id_b" = "$id_a" ]]; then
    say "owner identity fields unchanged"
  else
    say "FAIL: owner identity fields changed (see hashes)"
  fi
  if cmp -s <(grep -E 'TAT-Win64-Shipping\.exe' "$OUT/hashes_before_$TS.txt") <(grep -E 'TAT-Win64-Shipping\.exe' "$OUT/hashes_after_$TS.txt") && cmp -s <(grep compatdata "$OUT/hashes_before_$TS.txt") <(grep compatdata "$OUT/hashes_after_$TS.txt"); then
    say "owner state unchanged (exe hash + orig prefix mtimes); appmanifest LastPlayed drift whitelisted"
  else say "FAIL: owner exe/prefix changed"; fi
  # Foreign-lane safety: report any TAT exe we did NOT own (must be none-killed by us).
  local foreign_now=""
  for p in $(pgrep -f 'TAT-Win64-Shipping\.exe' 2>/dev/null); do
    [[ "$p" != "${EXE_PID:-}" ]] && foreign_now="$foreign_now $p"
  done
  if [[ -n "$foreign_now" ]]; then
    say "NOTE: foreign/other TAT exe(s) still running (not touched):$foreign_now"
  else
    say "no foreign TAT exe remains either"
  fi
  exit "$rc"
}
trap cleanup EXIT INT TERM

# --- launch under setsid (own process group) -------------------------------
say "launching (setsid): xvfb-run + timeout ${SECONDS_BUDGET}s proton run $EXE $GAME_ARGS"
setsid xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac" \
  timeout -k 10s "${SECONDS_BUDGET}s" \
  env STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
  STEAM_COMPAT_DATA_PATH="$PREFIX" \
  STEAM_COMPAT_INSTALL_PATH="$REF_BUILD" \
  SteamAppId=3341000 SteamGameId=3341000
# shellcheck disable=SC2086 # GAME_ARGS is a deliberately word-split argument list
"$PROTON" run "$EXE" $GAME_ARGS >"$OUT/proton_$TS.log" 2>&1 &
LAUNCHER_PID=$!
say "launcher pid (setsid leader): $LAUNCHER_PID"

for _ in $(seq 1 90); do
  for p in $(pgrep -f 'TAT-Win64-Shipping\.exe' 2>/dev/null); do
    if [[ -r "/proc/$p/maps" ]] && grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null; then
      EXE_PID="$p"
      break 2
    fi
  done
  kill -0 "$LAUNCHER_PID" 2>/dev/null || break
  sleep 1
done
[[ -n "$EXE_PID" ]] || {
  say "FAIL: game pid not discovered in 90s (see proton_$TS.log)"
  exit 1
}
say "game pid: $EXE_PID"
ps -o pid=,etime=,pcpu=,stat= -p "$EXE_PID" | tee -a "$LOG"

# --- plateau gate (Lane C lesson): numobj plateau + >=8 components --------
# Measured ceiling (2026-12-10 cycle3 run 1 + Lane C 2026-12-10): numobj
# plateaus at exactly 64017 and components at exactly 8 (2 StateTree +
# 3 StateTreeAI + hearing + sight + turret CDOs). A >=9 gate can never pass.
say "plateau gate: polling enumerate until numobj plateaus (<1% x3 @5s) AND components>=8 ..."
prev_num=-1
stable=0
plateau_ok=0
printf 't,numobj,components,score\n' >"$OUT/plateau_$TS.csv"
for i in $(seq 1 60); do
  out="$OUT/enumerate_try$i.txt"
  if timeout 25 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only >"$out" 2>&1; then
    numobj="$(grep -oE "'numobj': [0-9]+" "$out" | head -1 | grep -oE '[0-9]+')"
    comps="$(grep -oE 'StateTreeComponents found: [0-9]+' "$out" | grep -oE '[0-9]+')"
    score="$(grep -oE 'score=[0-9]+' "$out" | head -1 | grep -oE '[0-9]+')"
    [[ -z "$numobj" ]] && numobj=-1
    [[ -z "$comps" ]] && comps=0
    printf '%s,%s,%s,%s\n' "$i" "$numobj" "$comps" "${score:-?}" >>"$OUT/plateau_$TS.csv"
    say "try $i: numobj=$numobj components=$comps score=${score:-?}"
    if [[ "$numobj" -gt 0 ]]; then
      if [[ "$prev_num" -gt 0 ]]; then
        delta=$((numobj - prev_num))
        pct=$((prev_num > 0 ? (delta * 100) / prev_num : 999))
        if [[ $((delta < 0 ? -delta : delta)) -lt $((prev_num / 100 + 1)) && "$comps" -ge 8 ]]; then
          stable=$((stable + 1))
          say "  stable_read $stable/3 (delta=${delta} ~${pct}%)"
          [[ "$stable" -ge 3 ]] && {
            plateau_ok=1
            cp "$out" "$OUT/enumerate_settled.txt"
            break
          }
        else stable=0; fi
      fi
    fi
    prev_num="$numobj"
  else
    say "try $i: enumerate failed (not settled)"
    stable=0
  fi
  kill -0 "$EXE_PID" 2>/dev/null || {
    say "FAIL: game died during plateau gate"
    exit 1
  }
  sleep 5
done
[[ "$plateau_ok" = 1 ]] || {
  say "FAIL: plateau gate never satisfied in 60 tries (see plateau_$TS.csv)"
  exit 1
}
say "plateau reached: numobj=$prev_num stable x3, components>=8"
tail -12 "$OUT/enumerate_settled.txt" | tee -a "$LOG"
echo "EXE_PID=$EXE_PID TS=$TS OUT=$OUT" >"$OUT/run_meta.txt"

# --- snapshot 1: st_dumper poll (12s) ----------------------------------------
say "st_dumper poll 12s ..."
timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --duration-s 12 --interval-ms 250 --out "$OUT/series_$TS.jsonl" 2>"$OUT/st_poll_$TS.err" || true
say "poll rows=$(wc -l <"$OUT/series_$TS.jsonl" 2>/dev/null || echo 0)"
head -2 "$OUT/series_$TS.jsonl" 2>/dev/null | tee -a "$LOG" || true

# --- snapshot 2: census walk (class census vs CXXHeaderDump) ----------------
say "GUObjectArray census walk ..."
timeout 120 python3 "$REPO_ROOT/tools/re/offline_dump/laneC/gu_census.py" "$EXE_PID" --out "$OUT/census_$TS.json" 2>"$OUT/census_$TS.err" || say "census walk rc=$? (see census_$TS.err)"
say "census: $(head -c 400 "$OUT/census_$TS.json" 2>/dev/null)"

# --- snapshot 3: GDB descriptor walk (hearing/loot/player/guard) ------------
say "GDB descriptor walk ..."
cat >"$OUT/gdb_desc_$TS.gdb" <<EOF
set pagination off
set debuginfod enabled off
attach $EXE_PID
printf "=== GUObjectArray hdr @0x1494a2da0 ===\\n"
x/5gx 0x1494a2da0
printf "=== class slots ===\\n"
x/gx 0x149673058
x/gx 0x149672fb0
x/gx 0x14967df68
x/gx 0x14967eb48
x/gx 0x14967e760
printf "=== hearing constants ===\\n"
x/wx 0x146fef0a0
x/wx 0x146fdc440
printf "=== hearing registrar descriptor @0x1480ccb40 ===\\n"
x/2gx 0x1480ccb40
x/s 0x1480b0028
printf "=== GNatives @0x1494a20a0 (UE4SS) ===\\n"
x/2gx 0x1494a20a0
detach
quit
EOF
timeout 60 gdb -q -batch -x "$OUT/gdb_desc_$TS.gdb" >"$OUT/gdb_desc_$TS.txt" 2>&1 || true
say "gdb done (game alive: $(kill -0 "$EXE_PID" 2>/dev/null && echo yes || echo NO))"

say "== done: outputs in $OUT =="
say "  plateau_$TS.csv  enumerate_settled.txt  series_$TS.jsonl  census_$TS.json  gdb_desc_$TS.txt"
