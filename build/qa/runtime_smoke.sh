#!/usr/bin/env bash
# Runtime smoke gate.
#
# Boot a real free-play mission headless for N seconds and fail on any runtime
# error. This catches the class the unit suites and E2E cannot: an error that
# only fires in gameplay. The 2026-11-25 footstep occlusion bug threw
# "Array[PhysicsBody3D] -> Array[RID]" on every step and silently disabled
# occlusion, while E2E still reported 278/278.
#
# W10-A D9: the decision lives in `runtime_smoke_scan.sh` (self-tested by
# `test_runtime_smoke_scan.sh`). It checks, in this order:
#   * exit code — 124 (the `timeout` kill) is the only accepted termination; a
#     clean exit 0 means the mission ended early, so it fails;
#   * `TAT-2 mission_ready` seen at least once;
#   * `SCRIPT ERROR` / `SHADER ERROR` / `ERROR:` lines (which include Godot 4's
#     `USER ERROR:` rendering of `push_error`), minus the documented teardown
#     entries (embedded in the scanner; `runtime_smoke_allowlist.txt` is the
#     record plus an optional local extension — `.gitignore` cannot carry it).
# The log is never deleted: every run prints `log: <path>` on stdout and stderr
# so a wave can commit it as evidence.
#
# Usage: build/qa/runtime_smoke.sh [seconds]     (default 90)
# Exit 0 only when the mission stayed up for the whole window and the log is
# clean; the RUNTIME_SMOKE_SCAN line carries the numbers.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SECS="${1:-90}"
LOG="$(mktemp -t tat2-smoke-XXXXXX.log)"
LOCK="/tmp/opencode/tat2-godot.lock"
SCAN="$ROOT/build/qa/runtime_smoke_scan.sh"

# SEC (#43): `$SECS` is caller text that used to be interpolated into a
# `flock ... -c` shell string. Allowlist it to a bounded integer BEFORE the
# lock, then hand the whole command to flock as argv (no shell re-parse).
case "$SECS" in
'' | *[!0-9]*)
	echo "ABORT: seconds must be an integer in 1..99999 (got: '$SECS')" >&2
	exit 2
	;;
esac
if [ "${#SECS}" -gt 5 ]; then
	echo "ABORT: seconds must be an integer in 1..99999 (got: '$SECS')" >&2
	exit 2
fi
SECS=$((10#$SECS))
if [ "$SECS" -lt 1 ]; then
	echo "ABORT: seconds must be an integer in 1..99999 (got: '$SECS')" >&2
	exit 2
fi

mkdir -p "$(dirname "$LOCK")" 2>/dev/null || true
cd "$ROOT" || exit 2

# Exit 124 is the expected timeout kill: the game runs until stopped.
# argv form: no `-c`, so no caller text is ever re-parsed by a shell.
flock "$LOCK" timeout "$SECS" tools/godot --headless --path game -- --qa-free-play >"$LOG" 2>&1
CODE=$?

echo "log: $LOG"
"$SCAN" "$LOG" "$CODE"
RESULT=$?
if [ "$RESULT" -eq 0 ]; then
	echo "RUNTIME_SMOKE PASS"
else
	echo "RUNTIME_SMOKE FAIL: see the RUNTIME_SMOKE_SCAN line and the log" >&2
	echo "log: $LOG" >&2
fi
exit "$RESULT"
