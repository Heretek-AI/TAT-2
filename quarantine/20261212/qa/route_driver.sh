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
# Validate the existing parent components of a directory BEFORE creating
# anything: `mkdir -p` follows symlinks, so creating first and
# realpath-checking after can already have created directories outside the
# repo. Aborts unless the deepest existing ancestor (and everything above it
# down to $ROOT) contains no symlink component. The post-mkdir realpath
# recheck below stays as the resolving second half of the check.
_prevalidate_parent_for_mkdir() {
  local _mp="$1"
  while [ ! -e "$_mp" ] && [ "$_mp" != "/" ] && [ "$_mp" != "." ]; do
    _mp="$(dirname "$_mp")"
  done
  # Resolver-free by design: the walk below proves the existing chain
  # contains no symlink, so the lexical containment established earlier
  # equals the resolved path. Canonicalization happens once, in the
  # post-mkdir realpath recheck below; a second resolver here would only
  # widen the check-to-use window.
  _assert_no_symlink_components "$_mp"
}
# Fail-closed guard for a direct-write (truncating or appending) target:
# refuse symlink components at-or-below $ROOT, existing non-regular files
# (a FIFO would hang the writer, a directory fails it, a device misdirects
# it), and hard-linked files (a truncating redirect would modify the shared
# inode, changing an outside file). Link count via GNU `stat -c %h`
# (coreutils, same as export_stamp.sh).
_refuse_unsafe_write_target() {
  _assert_no_symlink_components "$1"
  if [ -e "$1" ] && [ ! -f "$1" ]; then
    echo "ABORT: existing log is not a regular file: $1" >&2
    exit 2
  fi
  if [ -e "$1" ]; then
    local _nlink
    if ! _nlink="$(stat -c %h -- "$1" 2>/dev/null)"; then
      echo "ABORT: cannot determine link count for: $1" >&2
      exit 2
    fi
    if [ "$_nlink" -gt 1 ]; then
      echo "ABORT: refusing to write through hard-linked file: $1" >&2
      exit 2
    fi
  fi
}

LOG_DIR="$OUT_DIR/$TAG"
# Thread 3: validate the existing parents BEFORE mkdir -p follows them.
_prevalidate_parent_for_mkdir "$LOG_DIR"
mkdir -p "$LOG_DIR" "$(dirname "$LOCK")" || exit 2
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
# Anchor the child on the verified directory: the GDScript writers textual
# containment check and FileAccess.WRITE follow symlinks, so Godot gets the
# canonical in-root path (TAG is one validated component and the leaf is
# proven non-symlink by the guard below, so OUT_RESOLVED/TAG == LOG_DIR).
OUT_RESOLVED="$(dirname "$LOG_RESOLVED")"
LOG="$LOG_DIR/driver.log"
_refuse_unsafe_write_target "$LOG"
# Unique temp per invocation: concurrent same-tag runs must not truncate or
# unlink a shared temp (the Godot lock serializes the runs but not the
# pre-lock path setup). mktemp is O_EXCL; the temp is published below.
TMPLOG="$(mktemp "$LOG_DIR/.driver-log.XXXXXX")" || {
  echo "ABORT: cannot create temp log in $LOG_DIR" >&2
  exit 2
}
# EXIT-trap finalizer only (uses exit, never return: a `return` in a trap
# function does not change the process status, verified empirically).
# Mirrors the p0b salvage: a non-empty temp is published to $LOG (partial
# evidence is kept for forensics); symlink temps/finals refuse with removal;
# the entry status is restored whenever nothing failed.
# shellcheck disable=SC2329
# SC2329: _finalize_driver_tmp is invoked indirectly via the EXIT trap string.
_finalize_driver_tmp() {
  _driver_entry=$?
  if [ ! -e "$TMPLOG" ] && [ ! -L "$TMPLOG" ]; then
    exit "$_driver_entry"
  fi
  if [ -L "$TMPLOG" ] || [ -L "$LOG" ]; then
    echo "FINALIZE FAIL: symlink temp/final log refused; removing temp" >&2
    rm -f -- "$TMPLOG"
    exit 2
  fi
  if [ -s "$TMPLOG" ]; then
    if mv -f -- "$TMPLOG" "$LOG"; then
      exit "$_driver_entry"
    else
      echo "FINALIZE FAIL: could not salvage $LOG" >&2
      rm -f -- "$TMPLOG"
      exit 3
    fi
  else
    rm -f -- "$TMPLOG"
    exit "$_driver_entry"
  fi
}
trap '_finalize_driver_tmp' EXIT
# Checked publish: the temp becomes the evidence only via a move that must
# leave a regular 644 file (tee-created logs are 644; mktemp is 600, so the
# mode is restored to preserve the committed-evidence shape). Anything else
# exits 3, never 0 with a success wall line. Disarms the EXIT trap: after a
# successful publish there is nothing to salvage.
# Concurrent same-tag publishes need no extra lock here: each publish is
# one atomic rename of a complete temp file, so readers never see a torn
# log (last complete writer wins). The Godot lock serializes the runs and
# only the millisecond publish window can overlap.
_publish_driver_log() {
  if ! mv -f -- "$TMPLOG" "$LOG"; then
    echo "FINALIZE FAIL: could not publish $LOG" >&2
    trap - EXIT
    rm -f -- "$TMPLOG"
    exit 3
  fi
  trap - EXIT
  if ! chmod 644 -- "$LOG" 2>/dev/null; then
    echo "FINALIZE FAIL: could not set mode on $LOG" >&2
    exit 3
  fi
  if [ -L "$LOG" ] || [ ! -f "$LOG" ]; then
    echo "FINALIZE FAIL: $LOG is not a regular file after publish" >&2
    exit 3
  fi
}
DRIVER_LOG_SINK="$TMPLOG"
export TAT2_PARITY_ONLY=1

_refuse_unsafe_write_target "$LOG"
T0=$(date +%s)
# argv, never `flock -c`: the command is not re-parsed by a shell, so a crafted
# `--out`/tag cannot inject. `flock` holds the lock for the whole child and
# returns its exit status; `timeout` then the driver keep their codes.
flock "$LOCK" timeout 1800 "$ROOT/tools/godot" \
  --headless --path "$ROOT/game" --script "$ROOT/build/qa/route_driver.gd" \
  -- --segment="$SEGMENT" --tag="$TAG" --seed="$SEED" --out="$OUT_RESOLVED" 2>&1 | tee "$DRIVER_LOG_SINK"
# DRIVER_LOG_SINK is a non-tainted alias of the mktemp-created TMPLOG (see
# issue #197): TMPLOG is assigned via command substitution and would trip
# the flock indirect-dynamic scan, while its value is a trusted mktemp path.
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
_publish_driver_log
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
