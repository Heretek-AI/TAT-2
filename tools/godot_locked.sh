#!/usr/bin/env bash
# Serialized flock wrapper around tools/godot for parallel worktree workers.
#
# Uses the same canonical lockfile (/tmp/opencode/tat2-godot.lock) as
# build/qa/run_final_gates.sh, build/qa/runtime_smoke.sh, and
# build/qa/nav_runtime_probe.sh so parallel workers never overlap Godot/Vulkan
# processes.
#
# Do NOT wrap run_final_gates.sh, runtime_smoke.sh, or nav_runtime_probe.sh
# with this script (they manage their own lock; outer locking can deadlock).
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "Usage: tools/godot_locked.sh <godot-args...>" >&2
  exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GODOT_BIN="$SCRIPT_DIR/godot"
LOCK="${TAT2_GODOT_LOCK:-/tmp/opencode/tat2-godot.lock}"
WAIT_SECS="${TAT2_GODOT_LOCK_WAIT:-300}"

if ! [[ "$WAIT_SECS" =~ ^[0-9]+$ ]]; then
  echo "ERROR: TAT2_GODOT_LOCK_WAIT must be a non-negative integer" >&2
  exit 2
fi

if [ ! -x "$GODOT_BIN" ]; then
  echo "ERROR: Godot launcher not executable: $GODOT_BIN" >&2
  exit 2
fi

mkdir -p "$(dirname "$LOCK")"
if [ -L "$LOCK" ] || { [ -e "$LOCK" ] && [ ! -f "$LOCK" ]; }; then
  echo "ERROR: unsafe lock path (symlink or non-regular file): $LOCK" >&2
  exit 2
fi

exec flock -w "$WAIT_SECS" "$LOCK" "$GODOT_BIN" "$@"
