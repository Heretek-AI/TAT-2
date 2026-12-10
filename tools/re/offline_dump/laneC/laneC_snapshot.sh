#!/usr/bin/env bash
# Lane C — fully unattended runtime-dump pipeline (zero human input).
#
#   auto-launch (Proton + Xvfb, CLI args) -> wait for GUObjectArray settle
#   -> st_dumper.py snapshot (process_vm_readv) -> GDB descriptor-walk
#   -> auto-kill by exact pid + confirm clean.
#
# Evidence: 2026-12-10 Lane C session (see docs/loop/offline_dump/
# laneC_attach_automation.md). The game is launched from the DISPOSABLE
# copied install ($TAT_REF_BUILD, default ~/tat2-ref-build) with the
# DISPOSABLE copied prefix ($TAT_PREFIX, default
# /tmp/opencode/tat2-lanec-prefix). The owner's Steam install, appmanifest
# and compatdata prefix are never launched against; their hashes/mtimes
# are snapshotted before/after and asserted unchanged.
#
# Env overrides:
#   TAT_REF_BUILD   copied install dir        (default: $HOME/tat2-ref-build)
#   TAT_PREFIX      copied Proton prefix dir  (default: /tmp/opencode/tat2-lanec-prefix)
#   TAT_OUT         output dir                (default: /tmp/opencode/laneC-out)
#   TAT_SECONDS     launch budget seconds     (default: 150; hard cap 300)
#   TAT_GAME_ARGS   extra exe args            (default: -NullRHI -RenderOffScreen -nosound)
#   TAT_POLL_S      st_dumper poll duration   (default: 12)
#   TAT_KEEP_ALIVE=1  skip the auto-kill (debug only; default kills)
set -u

REF_BUILD="${TAT_REF_BUILD:-$HOME/tat2-ref-build}"
PREFIX="${TAT_PREFIX:-/tmp/opencode/tat2-lanec-prefix}"
OUT="${TAT_OUT:-/tmp/opencode/laneC-out}"
SECONDS_BUDGET="${TAT_SECONDS:-150}"
GAME_ARGS="${TAT_GAME_ARGS:--NullRHI -RenderOffScreen -nosound}"
POLL_S="${TAT_POLL_S:-12}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
EXE="$REF_BUILD/TAT/Binaries/Win64/TAT-Win64-Shipping.exe"
PROTON="$HOME/.steam/steam/steamapps/common/Proton - Experimental/proton"
ORIG_PREFIX="$HOME/.steam/steam/steamapps/compatdata/3341000"
APPACF="$HOME/.steam/steam/steamapps/appmanifest_3341000.acf"

[[ "$SECONDS_BUDGET" -le 300 ]] || {
  echo "FAIL: TAT_SECONDS=$SECONDS_BUDGET > 300 cap"
  exit 2
}
mkdir -p "$OUT"
TS="$(date +%Y%m%dT%H%M%S)"
LOG="$OUT/lanec_$TS.log"
say() { printf '%s\n' "$*" | tee -a "$LOG"; }

say "== Lane C unattended snapshot =="
say "date:      $(date -Is)"
say "ref_build: $REF_BUILD"
say "prefix:    $PREFIX"
say "seconds:   $SECONDS_BUDGET (poll ${POLL_S}s)"
say "game_args: $GAME_ARGS"

# --- preconditions (fail closed, no partial run) ---------------------------
fail=0
[[ -x "$EXE" ]] || {
  say "FAIL: exe missing: $EXE"
  fail=1
}
[[ -x "$PROTON" ]] || {
  say "FAIL: proton missing: $PROTON"
  fail=1
}
printf '3341000' >"$REF_BUILD/TAT/Binaries/Win64/steam_appid.txt" 2>/dev/null || true
if [[ ! -d "$PREFIX/pfx" ]]; then
  say "copying prefix $ORIG_PREFIX -> $PREFIX ..."
  cp -a "$ORIG_PREFIX" "$PREFIX" || {
    say "FAIL: prefix copy failed"
    fail=1
  }
fi
grep -q '"buildid"[[:space:]]*"25076818"' "$APPACF" || say "WARN: appmanifest buildid != 25076818 (reference build changed?)"
pgrep -f 'TAT-Win64-Shipping\.exe' >/dev/null && say "WARN: a TAT exe is already running; refusing double-launch" && fail=1
[[ "$fail" = 0 ]] || {
  say "PRECONDITION FAIL — aborting"
  exit 1
}
say "steam_client: $(pgrep -f steamwebhelper >/dev/null && echo RUNNING || echo 'NOT RUNNING (launcher may refuse login)')"

# --- owner-state snapshots (must be unchanged afterwards) ------------------
sha256sum "$APPACF" "$EXE" >"$OUT/hashes_before_$TS.txt"
grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk)"' "$APPACF" >"$OUT/hashes_before_$TS.txt.id"
stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/hashes_before_$TS.txt"

EXE_PID=""
# Root-cause (2026-12-10 first run): single-pid TERM/KILL left the Proton
# wrapper tree orphaned (timeout/python3/steam.exe reparented to init, exe
# became zombie Z<sl) and a concurrent Lane A launch made the bare-pgrep
# check match ANOTHER lane's exe. Fix: kill the launcher process GROUP,
# wineserver -k with the explicit prefix, and confirm by re-polling.
# (Depth-0 had to kill survivors by hand; this is the automated version.)
cleanup() {
  local rc=$?
  say "== cleanup =="
  [[ -n "${LAUNCHER_PID:-}" ]] && kill -TERM -- "-$LAUNCHER_PID" 2>/dev/null
  if [[ -n "$EXE_PID" ]] && kill -0 "$EXE_PID" 2>/dev/null; then
    local exe_pgid
    exe_pgid="$(ps -o pgid= -p "$EXE_PID" 2>/dev/null | tr -d ' ')"
    [[ -n "$exe_pgid" ]] && kill -TERM -- "-$exe_pgid" 2>/dev/null
    kill -TERM "$EXE_PID" 2>/dev/null
    sleep 3
    [[ -n "$exe_pgid" ]] && kill -KILL -- "-$exe_pgid" 2>/dev/null
    kill -KILL "$EXE_PID" 2>/dev/null
    say "killed game pid $EXE_PID (group ${exe_pgid:-?})"
  fi
  # Wipe this prefix's wineserver (kills winedevice.exe/steam.exe children).
  WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null
  for p in $WRAPPER_PIDS; do kill -KILL "$p" 2>/dev/null; done
  # Confirm-loop: zombie pids linger until init reaps; poll, don't assert once.
  local try
  for try in 1 2 3 4 5; do
    : "$try"
    pgrep -f 'TAT-Win64-Shipping\.exe' >/dev/null || break
    sleep 2
    WINEPREFIX="$PREFIX/pfx" wineserver -k 2>/dev/null
  done
  # Scope the verdict to OUR exe (exe path in /proc/<pid>/maps), not any
  # concurrent lane's process.
  local mine=""
  for p in $(pgrep -f 'TAT-Win64-Shipping\.exe' 2>/dev/null); do
    [[ -r "/proc/$p/maps" ]] && grep -aqF "$EXE" "/proc/$p/maps" 2>/dev/null && mine="$mine $p"
  done
  if [[ -n "$mine" ]]; then
    say "FAIL: own-launch exe(s) still alive after kill:$mine"
  else
    say "clean: no own-launch TAT-Win64-Shipping.exe process"
  fi
  # Owner-state verdict: exe hash + orig-prefix mtimes must be identical.
  # The appmanifest as a whole CANNOT be byte-compared: the running Steam
  # client rewrites LastPlayed on launch/kill transitions even for a
  # copied-install direct-Proton launch (measured 2026-12-10 14:18:07,
  # buildid/StateFlags/TargetBuildID/SizeOnDisk unchanged). Compare only
  # the identity fields; record the full hashes for audit.
  sha256sum "$APPACF" "$EXE" >"$OUT/hashes_after_$TS.txt"
  stat -c '%Y %n' "$ORIG_PREFIX/pfx/system.reg" "$ORIG_PREFIX/pfx/user.reg" >>"$OUT/hashes_after_$TS.txt"
  local id_b id_a
  id_b="$(grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk)"' "$OUT/hashes_before_$TS.txt.id" 2>/dev/null)"
  id_a="$(grep -E '"(buildid|StateFlags|TargetBuildID|SizeOnDisk)"' "$APPACF")"
  if [[ -n "$id_b" ]] && [[ "$id_b" = "$id_a" ]]; then
    say "owner identity fields unchanged (buildid/StateFlags/TargetBuildID/SizeOnDisk)"
  else
    say "FAIL: owner identity fields CHANGED — see hashes_before/after (+ $OUT/hashes_before_$TS.txt.id)"
  fi
  if cmp -s <(grep -E 'TAT-Win64-Shipping\.exe' "$OUT/hashes_before_$TS.txt") <(grep -E 'TAT-Win64-Shipping\.exe' "$OUT/hashes_after_$TS.txt") &&
    cmp -s <(grep 'compatdata' "$OUT/hashes_before_$TS.txt") <(grep 'compatdata' "$OUT/hashes_after_$TS.txt"); then
    say "owner state unchanged (exe hash + orig prefix mtimes); appmanifest LastPlayed drift is Steam's own (see laneC report)"
  else
    say "FAIL: owner exe/prefix CHANGED — see hashes_before/after"
  fi
  exit "$rc"
}
WRAPPER_PIDS=""
trap cleanup EXIT INT TERM

# --- launch (backgrounded under xvfb-run + timeout) ------------------------
say "launching: xvfb-run -a timeout -k 10s ${SECONDS_BUDGET}s proton run $EXE $GAME_ARGS"
xvfb-run -a -s "-screen 0 1280x720x24 -nolisten tcp -ac" \
  timeout -k 10s "${SECONDS_BUDGET}s" \
  env STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" \
  STEAM_COMPAT_DATA_PATH="$PREFIX" \
  STEAM_COMPAT_INSTALL_PATH="$REF_BUILD" \
  SteamAppId=3341000 SteamGameId=3341000
# shellcheck disable=SC2086 # intentional word-splitting: $GAME_ARGS is a flag list
"$PROTON" run "$EXE" $GAME_ARGS \
  >"$OUT/proton_$TS.log" 2>&1 &
LAUNCHER_PID=$!
say "launcher pid: $LAUNCHER_PID"

# --- discover the game pid (exact exe cmdline match) -----------------------
for _ in $(seq 1 90); do
  # wine64-preloader children carry the exe path in cmdline; the newest
  # matching pid whose /proc/<pid>/exe resolves under the ref build wins.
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
  say "FAIL: game pid not discovered within 90s (see proton_$TS.log)"
  exit 1
}
WRAPPER_PIDS="$(pgrep -P "$(pgrep -P "$LAUNCHER_PID" 2>/dev/null)" 2>/dev/null) $LAUNCHER_PID"
say "game pid: $EXE_PID"
ps -o pid=,etime=,pcpu=,stat= -p "$EXE_PID" | tee -a "$LOG"

# --- wait for GUObjectArray settle (st_dumper fails closed until sane) -----
SETTLED=0
for i in $(seq 1 12); do
  if timeout 20 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" --enumerate-only \
    >"$OUT/enumerate_try$i.txt" 2>&1; then
    SETTLED=1
    say "GUObjectArray settled on try $i"
    break
  fi
  say "try $i: not settled yet"
  sleep 5
done
[[ "$SETTLED" = 1 ]] || {
  say "FAIL: st_dumper never validated GUObjectArray"
  exit 1
}
cp "$OUT/enumerate_try$i.txt" "$OUT/enumerate_settled.txt"
tail -12 "$OUT/enumerate_settled.txt" | tee -a "$LOG"

# --- snapshot 1: st_dumper poll (JSONL series) -----------------------------
say "st_dumper poll ${POLL_S}s ..."
timeout 60 python3 "$REPO_ROOT/tools/re/st_dumper.py" "$EXE_PID" \
  --duration-s "$POLL_S" --interval-ms 250 \
  --out "$OUT/series_$TS.jsonl" 2>"$OUT/st_poll_$TS.err"
say "poll exit=$? rows=$(wc -l <"$OUT/series_$TS.jsonl")"
head -2 "$OUT/series_$TS.jsonl" | tee -a "$LOG"

# --- snapshot 2: GDB read-only descriptor walk -----------------------------
say "GDB descriptor walk (attach, x/* reads, detach; no breakpoints) ..."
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
detach
quit
EOF
timeout 60 gdb -q -batch -x "$OUT/gdb_desc_$TS.gdb" >"$OUT/gdb_desc_$TS.txt" 2>&1
say "gdb exit=$? (game still alive: $(kill -0 "$EXE_PID" 2>/dev/null && echo yes || echo NO))"

say "== done: outputs in $OUT =="
say "  series_$TS.jsonl  (st_dumper JSONL; jq/python to read)"
say "  gdb_desc_$TS.txt  (GDB text walk)"
say "  enumerate_settled.txt, hashes_before/after_$TS.txt, proton_$TS.log"
[[ "${TAT_KEEP_ALIVE:-0}" = 1 ]] && trap - EXIT && say "TAT_KEEP_ALIVE=1: leaving game pid $EXE_PID running" || true
