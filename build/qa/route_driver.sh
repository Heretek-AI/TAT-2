#!/usr/bin/env bash
# Played-route input driver wrapper (Phase 3C instrument + Phase 3 played-route).
#
#   build/qa/route_driver.sh --tag=den_telescope
#   build/qa/route_driver.sh --segment=cleanout_route --tag=cleanout_route
#   build/qa/route_driver.sh --tag=den_telescope --seed=1025051536
#   build/qa/route_driver.sh --tag=selftest --out=build/qa/route_selftest_out
#
# Headless only: no Xvfb, no Vulkan, no screenshot. The driver executes an
# input-driven segment and writes
# <out>/<tag>/manifest.json plus driver.log, where `<out>` defaults to
# docs/reports/logs/p0b-route-driver and may be overridden with `--out` (it
# must stay under the repo root). `--out` exists so a self-test control can
# exercise the wrapper without touching a tracked evidence log.
# `den_telescope` is the short Phase 3C segment; `cleanout_route` is the
# continuous route front (menu -> Den -> first-class Cleanout -> safe room).
# Neither is the full 27-beat played route: route_claim stays "none".
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LOCK="/tmp/opencode/tat2-godot.lock"
TAG="den_telescope"
SEGMENT="den_telescope"
SEED="1025051536"
OUT_DIR="$ROOT/docs/reports/logs/p0b-route-driver"

usage() {
  awk 'NR > 1 { if ($0 !~ /^#/) exit; sub(/^# ?/, ""); print }' "$0"
}

while [ $# -gt 0 ]; do
  case "$1" in
  --tag=*) TAG="${1#*=}" ;;
  --tag)
    shift
    TAG="${1:-den_telescope}"
    ;;
  --segment=*) SEGMENT="${1#*=}" ;;
  --segment)
    shift
    SEGMENT="${1:-den_telescope}"
    ;;
  --seed=*) SEED="${1#*=}" ;;
  --seed)
    shift
    SEED="${1:-1025051536}"
    ;;
  --out=*) OUT_DIR="${1#*=}" ;;
  --out)
    shift
    OUT_DIR="${1:-$OUT_DIR}"
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    echo "unknown argument: $1" >&2
    usage >&2
    exit 2
    ;;
  esac
  shift
done

# SEC-01/02/03 + #48: `--tag` names one directory under the driver's evidence
# root. It was historically interpolated into a `flock ... -c` shell string, so
# it must stay a single safe path component; the invocation below is argv now
# (never re-parsed by a shell), and the `case` still rejects empty, any
# character outside [A-Za-z0-9._-], a leading '-' (so the value can never be
# read as an option by a later command) and an all-dot value outright, before
# any flock or Godot invocation. (A line-anchored `grep -Eq
# '^[A-Za-z0-9._-]+$'` accepted a multi-line value and `.`/`..`; kept here as
# the reason the `case` form is required.)
case "$TAG" in
'' | . | .. | -* | *[!A-Za-z0-9._-]*)
  echo "ABORT: --tag must be one [A-Za-z0-9._-]+ component (not empty, '.', '..', all dots, leading '-', or multi-line)" >&2
  exit 2
  ;;
esac
# #48: an all-dot tag ('.', '..', '...') is not a directory name; the exact
# '.'/'..' patterns above already abort, this catches every longer dot run.
case "$TAG" in
*[!.]*) ;;
*)
  echo "ABORT: --tag must contain at least one non-dot character" >&2
  exit 2
  ;;
esac
case "$SEGMENT" in
den_telescope | cleanout_route) ;;
*)
  echo "ABORT: --segment must be den_telescope|cleanout_route" >&2
  exit 2
  ;;
esac
case "$SEED" in
'' | *[!0-9]*)
  echo "ABORT: --seed must be an integer" >&2
  exit 2
  ;;
esac

# SEC-03: an explicit evidence root must resolve under the repo root. This runs
# before any mkdir/tee so a `--out=../../` cannot write outside the checkout.
case "$OUT_DIR" in
/*) ;;
*) OUT_DIR="$ROOT/$OUT_DIR" ;;
esac
OUT_DIR="$(realpath -m -- "$OUT_DIR")"
case "$OUT_DIR" in
"$ROOT"/*) ;;
*)
  echo "ABORT: --out must stay under the repo root ($ROOT)" >&2
  exit 2
  ;;
esac
# SEC-01/03 (round 3): the evidence root is also passed to the child argv and
# used in the log path, so after realpath it must be plain path characters.
# This rejects quotes, `$`, backticks, newlines, `;`, `|`, `&`, `<`, `>` and
# whitespace before any mkdir/flock/Godot; the flock invocation below is argv,
# not `-c`, so shell metacharacters can never be re-parsed anyway.
case "$OUT_DIR" in
*[!A-Za-z0-9._/+@:=,-]*)
  echo "ABORT: --out contains a character outside [A-Za-z0-9._/+@:=,-]" >&2
  exit 2
  ;;
esac

LOG_DIR="$OUT_DIR/$TAG"
mkdir -p "$LOG_DIR" "$(dirname "$LOCK")" || exit 2
# Fail-closed evidence containment (SEC-01): abort (exit 2) if the target file
# or any path component at-or-below $ROOT is a symlink. `tee` follows links,
# so a planted driver.log symlink — or a directory swap after the realpath
# recheck below that turns LOG_DIR itself into a link — would otherwise
# rewrite an outside file. The shell has no O_NOFOLLOW redirect, so the path
# is re-verified with lstat right before the write (no second realpath: the
# check and the write stay in this process). A racing swap is still best
# effort in shell; the single-swap harness model is closed by this check.
_assert_no_symlink_components() {
  local _p="$1"
  while :; do
    if [ -L "$_p" ]; then
      echo "ABORT: refusing to write through symlink component: $_p" >&2
      exit 2
    fi
    case "$_p" in
    "$ROOT" | "$ROOT"/*) ;;
    *) break ;;
    esac
    [ "$_p" = "$ROOT" ] && break
    _p="$(dirname "$_p")"
  done
}
# SEC-03b (#29 Low: lexical `realpath -m` containment does not resolve
# symlinks): re-resolve after mkdir and require the log dir to still sit under
# the repo root, so a planted symlink component cannot redirect the write.
# (The in-process GDScript backstop `_contain_out` stays textual by design:
# direct `--script` invocation is operator-only, same privilege as the shell.)
LOG_RESOLVED="$(realpath -- "$LOG_DIR")"
case "$LOG_RESOLVED" in
"$ROOT"/*) ;;
*)
  echo "ABORT: evidence dir resolves outside the repo root ($LOG_RESOLVED)" >&2
  exit 2
  ;;
esac
# Bind the verified directory from here on: the resolved string no longer
# carries a symlinked component as text, and the component walk above is
# re-run on it before the write.
LOG_DIR="$LOG_RESOLVED"
LOG="$LOG_DIR/driver.log"
_assert_no_symlink_components "$LOG"
export TAT2_PARITY_ONLY=1

_assert_no_symlink_components "$LOG"
T0=$(date +%s)
# argv, never `flock -c`: the command is not re-parsed by a shell, so a crafted
# `--out`/tag cannot inject. `flock` holds the lock for the whole child and
# returns its exit status; `timeout` then the driver keep their codes.
flock "$LOCK" timeout 1800 "$ROOT/tools/godot" \
  --headless --path "$ROOT/game" --script "$ROOT/build/qa/route_driver.gd" \
  -- --segment="$SEGMENT" --tag="$TAG" --seed="$SEED" --out="$OUT_DIR" 2>&1 | tee "$LOG"
# SEC-07: fail closed on finalization. PIPESTATUS must be captured before any
# other command (even `date`) clobbers it; a dead `tee` or a missing/symlinked
# final log must not exit 0 behind a success wall line.
PIPESTAT=("${PIPESTATUS[@]}")
CODE=${PIPESTAT[0]:-1}
TEE_CODE=${PIPESTAT[1]:-1}
T1=$(date +%s)
if [ "$TEE_CODE" -ne 0 ]; then
  echo "ROUTE_DRIVER_WALL tag=$TAG segment=$SEGMENT seed=$SEED exit=$CODE tee_exit=$TEE_CODE wall=$((T1 - T0))s (TEE FAILED) log=$LOG" >&2
  exit 3
fi
if [ -L "$LOG" ] || [ ! -f "$LOG" ]; then
  echo "ROUTE_DRIVER_WALL tag=$TAG segment=$SEGMENT seed=$SEED exit=$CODE wall=$((T1 - T0))s (FINAL LOG MISSING/NON-REGULAR) log=$LOG" >&2
  exit 3
fi
echo "ROUTE_DRIVER_WALL tag=$TAG segment=$SEGMENT seed=$SEED exit=$CODE wall=$((T1 - T0))s (headless, no GPU render) log=$LOG"

# The Cleanout acceptance requires the engine's own run-clock line to name the
# mission row (3300 s, not the 7200 s map row). Fail closed if it is absent.
if [ "$SEGMENT" = "cleanout_route" ]; then
  if grep -Eq 'TAT-2 run clock: map=guildhall mission=Mission\.Guildhall\.LootTheRoom main_s=3300(\.0+)? main_source=mission_row' "$LOG"; then
    echo "ROUTE_DRIVER_CLOCK PASS main_source=mission_row main_s=3300"
  else
    echo "ROUTE_DRIVER_CLOCK FAIL: no 'TAT-2 run clock: map=guildhall ... main_source=mission_row' line in $LOG" >&2
    echo "  measured lines:" >&2
    grep -E 'TAT-2 run clock:' "$LOG" >&2 || true
    exit 3
  fi
fi
exit "$CODE"
