#!/usr/bin/env bash
# P0b route runner v1 wrapper: one Godot at a time, Xvfb for the real Vulkan
# staging, the shared flock for every invocation, GPU samples around the run.
#
#   build/qa/p0b_route.sh --dry-run     # headless, no GPU render, tracked manifest
#   build/qa/p0b_route.sh --self-test   # headless table/schema checks
#   build/qa/p0b_route.sh               # real staged capture (owner GPU run)
#   build/qa/p0b_route.sh --tag=run2 --seed=1025051536
#
# Outputs
#   build/qa/p0b_route/<run>/<beat>_<frame>.png    (gitignored media)
#   docs/reports/logs/p0b-route/<run>/manifest.json (tracked provenance)
#   docs/reports/logs/p0b-route/<run>/capture.log   (tracked evidence)
#   docs/reports/logs/p0b-route/dry-run/manifest.json + dry-run.log   (tracked)
#   docs/reports/logs/p0b-route/self-test/self-test.log               (tracked)
#
# P0B_ROUTE_EVIDENCE_DIR overrides the evidence root for a later wave's own
# logs; the default stays docs/reports/logs/p0b-route and a real capture always
# writes there.
#
# Every mode exports TAT2_PARITY_ONLY=1 (expansion content excluded).
# The wrapper refuses to start a GPU run while another Godot/game process is
# live or the lock is held. It never holds the lock across the run itself: the
# `flock ... -c` invocation owns it for exactly the Godot process. This is a
# STAGED capture (route_claim=none), not a played route.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="$ROOT/build/qa/p0b_route.gd"
LOCK="/tmp/opencode/tat2-godot.lock"
EVIDENCE_DIR="${P0B_ROUTE_EVIDENCE_DIR:-$ROOT/docs/reports/logs/p0b-route}"
SEED="derived"
TAG=""
MODE="capture"

usage() {
	awk 'NR > 1 { if ($0 !~ /^#/) exit; sub(/^# ?/, ""); print }' "$0"
}

while [ $# -gt 0 ]; do
	case "$1" in
	--dry-run) MODE="dry-run" ;;
	--self-test) MODE="self-test" ;;
	--seed=*) SEED="${1#*=}" ;;
	--seed)
		shift
		SEED="${1:-derived}"
		;;
	--tag=*) TAG="${1#*=}" ;;
	--tag)
		shift
		TAG="${1:-}"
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

# SEC-02 + #48: `--tag` becomes part of the run/output/evidence path and is
# passed to Godot; a bash `case` rejects empty, out-of-class characters,
# `.`/`..`, an all-dot value and a leading '-' (so the value can never be read
# as an option) before any scratch dir or Godot process is created.
# An empty tag is still allowed (it means "derive the staged run id").
if [ -n "$TAG" ]; then
	case "$TAG" in
	'' | . | .. | -* | *[!A-Za-z0-9._-]*)
		echo "ABORT: --tag must be one [A-Za-z0-9._-]+ component (not empty, '.', '..', all dots, leading '-', or multi-line)" >&2
		exit 2
		;;
	esac
	case "$TAG" in
	*[!.]*) ;;
	*)
		echo "ABORT: --tag must contain at least one non-dot character" >&2
		exit 2
		;;
	esac
fi

# SEC-01 (round 2): --seed is interpolated into the `flock ... -c` command line
# (`ARGS` below). Accept only `derived` or digits so caller text can never reach
# the shell; mirror build/qa/route_driver.sh's integer check. An invalid seed
# exits 2 before mkdir/flock/Godot.
case "$SEED" in
derived) ;;
'' | *[!0-9]*)
	echo "ABORT: --seed must be 'derived' or an integer" >&2
	exit 2
	;;
esac

# SEC-04 (#29 Low): P0B_ROUTE_EVIDENCE_DIR is a write root (mkdir -p + mv), so
# contain it exactly like route_driver.sh contains --out: absolutize, resolve
# lexically, require it under the repo root, and restrict to plain path
# characters. This runs before any mkdir/mv/flock/Godot.
case "$EVIDENCE_DIR" in
/*) ;;
*) EVIDENCE_DIR="$ROOT/$EVIDENCE_DIR" ;;
esac
EVIDENCE_DIR="$(realpath -m -- "$EVIDENCE_DIR")"
case "$EVIDENCE_DIR" in
"$ROOT"/*) ;;
 *)
	echo "ABORT: P0B_ROUTE_EVIDENCE_DIR must stay under the repo root ($ROOT)" >&2
	exit 2
	;;
esac
case "$EVIDENCE_DIR" in
*[!A-Za-z0-9._/+@:=,-]*)
	echo "ABORT: P0B_ROUTE_EVIDENCE_DIR contains a character outside [A-Za-z0-9._/+@:=,-]" >&2
	exit 2
	;;
esac

mkdir -p "$(dirname "$LOCK")" || exit 2

if [ "$MODE" = "dry-run" ]; then
	OUT="$ROOT/build/qa/p0b_route/dry-run"
	MANIFEST="$EVIDENCE_DIR/dry-run/manifest.json"
	LOG="$EVIDENCE_DIR/dry-run/dry-run.log"
elif [ "$MODE" = "self-test" ]; then
	OUT="$ROOT/build/qa/p0b_route/selftest"
	MANIFEST="$ROOT/build/qa/p0b_route/selftest/manifest.json"
	LOG="$EVIDENCE_DIR/self-test/self-test.log"
else
	SHORT="$(git -C "$ROOT" rev-parse --short=12 HEAD 2>/dev/null || echo nogit)"
	RUN="${TAG:-$(date -u +%Y%m%dT%H%M%SZ)_${SHORT}_staged}"
	OUT="$ROOT/build/qa/p0b_route/$RUN"
	MANIFEST="$EVIDENCE_DIR/$RUN/manifest.json"
	LOG="$EVIDENCE_DIR/$RUN/capture.log"
fi
# Fail-closed evidence containment (SEC-01): abort (exit 2) if the target file
# or any path component at-or-below $ROOT is a symlink. `>`, `mv` and `>>` all
# follow links, so a planted TMPLOG/LOG symlink would truncate or publish an
# outside file; the shell has no O_NOFOLLOW redirect, so the path is
# re-verified with lstat here and again right before the write (no second
# realpath: the check and the write stay in this process).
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
# inode, changing an outside file). Link count via GNU `stat -c %h`.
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

# Thread 3: validate the existing parents BEFORE mkdir -p follows them.
_prevalidate_parent_for_mkdir "$(dirname "$LOG")"
_prevalidate_parent_for_mkdir "$(dirname "$MANIFEST")"
mkdir -p "$(dirname "$LOG")" "$(dirname "$MANIFEST")" || exit 2
# SEC-04b (#29 Low: lexical containment does not resolve symlinks): re-resolve
# the evidence dir after mkdir and require it to still sit under the repo root,
# so a planted symlink component cannot redirect the evidence write outside.
# (The in-process GDScript backstop `_contained_path` stays textual by design:
# direct `--script` invocation is operator-only, same privilege as the shell.)
LOG_RESOLVED="$(realpath -- "$(dirname "$LOG")")"
case "$LOG_RESOLVED" in
"$ROOT"/*) ;;
*)
	echo "ABORT: evidence dir resolves outside the repo root ($LOG_RESOLVED)" >&2
	exit 2
	;;
esac
# Bind the verified directories for the log and the manifest: the wrapper
# writes the log and the Godot child writes the manifest (via env), so both
# are rebound under re-resolved directories. Temps are unique per invocation
# (concurrent same-path runs must not share one), so a stale `$LOG.tmp`
# from the previous scheme is never reused: its presence aborts with
# removal instructions instead of publishing it.
MANIFEST_RESOLVED_DIR="$(realpath -- "$(dirname "$MANIFEST")")" || {
	echo "ABORT: cannot resolve manifest dir: $(dirname "$MANIFEST")" >&2
	exit 2
}
case "$MANIFEST_RESOLVED_DIR" in
"$ROOT" | "$ROOT"/*) ;;
*)
	echo "ABORT: manifest dir resolves outside the repo root ($MANIFEST_RESOLVED_DIR)" >&2
	exit 2
	;;
esac
_assert_no_symlink_components "$(dirname "$MANIFEST")"
LOG="$LOG_RESOLVED/$(basename "$LOG")"
MANIFEST="$MANIFEST_RESOLVED_DIR/$(basename "$MANIFEST")"
# The manifest leaf itself is a child-written evidence target: guard it
# like the log (a planted symlink/hardlink/non-regular manifest would
# otherwise be written through via P0B_*_MANIFEST).
_refuse_unsafe_write_target "$MANIFEST"
_refuse_unsafe_write_target "$LOG"
LEGACY_TMPLOG="$LOG.tmp"
if [ -e "$LEGACY_TMPLOG" ] || [ -L "$LEGACY_TMPLOG" ]; then
	echo "ABORT: stale shared temp $LEGACY_TMPLOG exists (temps are unique per run now); remove it manually" >&2
	exit 2
fi
TMPLOG="$(mktemp "$(dirname "$LOG")/.p0b-log.XXXXXX")" || {
	echo "ABORT: cannot create temp log next to $LOG" >&2
	exit 2
}
for _s in "$LOG.gpu_before" "$LOG.gpu_after"; do
	_refuse_unsafe_write_target "$_s"
done
# SEC-07: fail-closed finalization. This function runs ONLY from the EXIT
# trap string below, so it uses exit (never return: a `return` in a trap
# function does not change the process status, verified empirically). The
# entry status is saved first and restored on success; any salvage failure
# forces a non-zero exit.
# shellcheck disable=SC2329
# SC2329: _finalize_tmp_log is invoked indirectly via the EXIT trap string.
_finalize_tmp_log() {
	_finalize_entry=$?
	if [ ! -e "$TMPLOG" ] && [ ! -L "$TMPLOG" ]; then
		exit "$_finalize_entry"
	fi
	if [ -L "$TMPLOG" ] || [ -L "$LOG" ]; then
		echo "FINALIZE FAIL: symlink temp/final log refused; removing temp" >&2
		rm -f -- "$TMPLOG"
		exit 2
	fi
	if [ -s "$TMPLOG" ]; then
		if mv -f -- "$TMPLOG" "$LOG"; then
			exit "$_finalize_entry"
		else
			echo "FINALIZE FAIL: could not publish $LOG" >&2
			rm -f -- "$TMPLOG"
			exit 3
		fi
	else
		rm -f -- "$TMPLOG"
		exit "$_finalize_entry"
	fi
}
trap '_finalize_tmp_log' EXIT

if [ "$MODE" = "capture" ]; then
	if ! command -v xvfb-run >/dev/null 2>&1; then
		echo "ABORT: xvfb-run is required for the Vulkan capture" >&2
		exit 2
	fi
	if pgrep -f "[t]at2-linux-x86_64" >/dev/null || pgrep -f "[G]odot_v4" >/dev/null || pgrep -f "[f]latpak run org.godotengine" >/dev/null; then
		echo "ABORT: concurrent Godot/game process detected" >&2
		exit 2
	fi
	if ! flock -n "$LOCK" true; then
		echo "ABORT: $LOCK is held (another lane is running Godot)" >&2
		exit 2
	fi
fi

ARGS=(--mode="$MODE" --seed="$SEED")
# SEC-02 hardening (G-06): derive the run id with a pure expansion, not
# `$(basename ...)`, so ARGS never carries command-substitution taint into the
# `flock ... "${ARGS[@]}"` argv below (OUT has no trailing slash here).
[ "$MODE" = "capture" ] && ARGS+=(--run-id="${OUT##*/}")
export P0B_ROUTE_OUT="$OUT"
export P0B_ROUTE_MANIFEST="$MANIFEST"
# P0b governance: every mode runs parity-only so expansion content (prep
# skyline, TAT-2 overrides) cannot leak into a parity capture. The manifest
# env block records TAT2_PARITY_ONLY=1.
export TAT2_PARITY_ONLY=1

# Late re-verification immediately before the run writes below.
_assert_no_symlink_components "$LOG"
_assert_no_symlink_components "$TMPLOG"
# SEC-07: the temp log becomes the evidence only via a checked move that
# must leave a regular final file; anything else exits 3 (never 0 with a
# success wall line). The EXIT trap stays armed until the publish succeeds,
# so a kill between the run and the publish still salvages through the trap.
_publish_tmp_log() {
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
		rm -f -- "$TMPLOG"
		exit 3
	fi
}
GPU_Q="name,driver_version,temperature.gpu,memory.used,utilization.gpu,clocks.current.graphics"
if [ "$MODE" = "capture" ]; then
	_refuse_unsafe_write_target "$LOG.gpu_before"
	nvidia-smi --query-gpu="$GPU_Q" --format=csv,noheader >"$LOG.gpu_before" 2>&1 || exit 3
	START="$(date +%s)"
	cd "$ROOT" || exit 2
	flock "$LOCK" timeout 1800 xvfb-run -a -s '-screen 0 1920x1080x24' \
		tools/godot --path game --rendering-driver vulkan \
		--script "$SCRIPT" -- "${ARGS[@]}" \
		>"$TMPLOG" 2>&1
	ST=$?
	_publish_tmp_log
	END="$(date +%s)"
	WALL=$((END - START))
	_refuse_unsafe_write_target "$LOG.gpu_after"
	nvidia-smi --query-gpu="$GPU_Q" --format=csv,noheader >"$LOG.gpu_after" 2>&1 || exit 3
	# The captured log is the evidence file; write the wrapper's own exit into it
	# as well as stdout, so a deferred/failed run is visible without the shell.
	_refuse_unsafe_write_target "$LOG"
	printf 'P0B_ROUTE_WALL mode=%s run=%s exit=%d wall=%ds\n' "$MODE" "$(basename "$OUT")" "$ST" "$WALL" >>"$LOG" || exit 3
	echo "P0B_ROUTE_WALL mode=$MODE run=$(basename "$OUT") exit=$ST wall=${WALL}s"
	echo "GPU before: $(cat "$LOG.gpu_before" 2>/dev/null)"
	echo "GPU after:  $(cat "$LOG.gpu_after" 2>/dev/null)"
else
	START="$(date +%s)"
	cd "$ROOT" || exit 2
	flock "$LOCK" timeout 600 tools/godot --headless --path game \
		--script "$SCRIPT" -- "${ARGS[@]}" \
		>"$TMPLOG" 2>&1
	ST=$?
	_publish_tmp_log
	END="$(date +%s)"
	WALL=$((END - START))
	_refuse_unsafe_write_target "$LOG"
	printf 'P0B_ROUTE_WALL mode=%s exit=%d wall=%ds (headless, no GPU render)\n' "$MODE" "$ST" "$WALL" >>"$LOG" || exit 3
	echo "P0B_ROUTE_WALL mode=$MODE exit=$ST wall=${WALL}s (headless, no GPU render)"
fi

echo "manifest: $MANIFEST"
echo "log:      $LOG"
grep -E "P0B_ROUTE_(DRY_RUN|SELFTEST|CAPTURE_DONE)|SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR:" "$LOG" 2>/dev/null | tail -40
exit "$ST"
