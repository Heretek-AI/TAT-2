#!/usr/bin/env bash
# W9-P0 capture wrapper: one Godot at a time, Xvfb, the shared flock, and
# nvidia-smi + wall time recorded around the run.
#
#   build/qa/w9_capture.sh <prep|prep_nosky|prep_noui|prep_noperiph|prep_ledge|prep_report|upper_foyer|foyer|saferoom|foyer_sweep> [tag] [WxH]
#
# TAT2_AO=on|off is passed through to the game (see weather_profile.gd:341).
# PNG output goes to build/qa/w9/captures (gitignored); the log and the two
# GPU samples go to build/qa/w9/logs. This script never writes outside the
# worktree it lives in.
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MODE="${1:-}"
TAG="${2:-$MODE}"
SIZE="${3:-1920x1080}"
AO="${TAT2_AO:-on}"
LOCK="/tmp/opencode/tat2-godot.lock"

# SEC (#43): MODE/TAG/SIZE/AO are caller text that used to be interpolated into
# a `flock ... -c` shell string. Allowlist each one BEFORE any mkdir/pgrep/lock;
# invalid values exit 2, and the run below reaches flock as argv only.
case "$MODE" in
prep | prep_nosky | prep_noui | prep_noperiph | prep_ledge | prep_report | upper_foyer | foyer | saferoom | foyer_sweep) ;;
*)
  echo "usage: w9_capture.sh <prep|prep_nosky|prep_noui|prep_noperiph|prep_ledge|prep_report|upper_foyer|foyer|saferoom|foyer_sweep> [tag] [WxH]" >&2
  printf 'ABORT: unknown mode (got: %q)\n' "$MODE" >&2
  exit 2
  ;;
esac
case "$TAG" in
'' | . | .. | -* | *[!A-Za-z0-9._-]*)
  printf 'ABORT: tag must be one [A-Za-z0-9._-]+ component, not . or .. or all dots, no leading dash (got: %q)\n' "$TAG" >&2
  exit 2
  ;;
esac
case "$TAG" in
*[!.]*) ;;
*)
  printf 'ABORT: tag must be one [A-Za-z0-9._-]+ component, not . or .. or all dots, no leading dash (got: %q)\n' "$TAG" >&2
  exit 2
  ;;
esac
if [[ ! "$SIZE" =~ ^[0-9]{1,5}x[0-9]{1,5}$ ]]; then
  printf 'ABORT: size must be <width>x<height> in digits (got: %q)\n' "$SIZE" >&2
  exit 2
fi
case "$AO" in
on | off) ;;
*)
  printf 'ABORT: TAT2_AO must be on|off (got: %q)\n' "$AO" >&2
  exit 2
  ;;
esac

OUT="$ROOT/build/qa/w9/captures"
LOGS="$ROOT/build/qa/w9/logs"
mkdir -p "$OUT" "$LOGS"
mkdir -p "$(dirname "$LOCK")" 2>/dev/null || true
LOG="$LOGS/cap_${TAG}.log"
GPU_Q="name,temperature.gpu,memory.used,utilization.gpu,clocks.current.graphics"

# Fail closed on a concurrent game: the lock serialises the Godot calls, but a
# process already running outside the lock means the GPU is busy.
if pgrep -f "[t]at2-linux-x86_64" >/dev/null || pgrep -f "[G]odot_v4" >/dev/null || pgrep -f "[f]latpak run org.godotengine" >/dev/null; then
  echo "ABORT: concurrent Godot/game process detected" >&2
  exit 2
fi

nvidia-smi --query-gpu="$GPU_Q" --format=csv,noheader >"$LOG.gpu_before" 2>&1
START="$(date +%s)"
export TAT2_AO="$AO"
export W9_QA_OUT="$OUT"

# argv form (#43): no `-c`, so MODE/TAG/SIZE are never re-parsed by a shell.
cd "$ROOT" || exit 2
flock "$LOCK" timeout 1800 xvfb-run -a -s '-screen 0 1920x1080x24' \
  tools/godot --path game --rendering-driver vulkan \
  --script "$ROOT/build/qa/w9_capture.gd" -- "--mode=$MODE" "--tag=$TAG" "--size=$SIZE" \
  >"$LOG" 2>&1
ST=$?
END="$(date +%s)"
nvidia-smi --query-gpu="$GPU_Q" --format=csv,noheader >"$LOG.gpu_after" 2>&1

echo "W9_CAPTURE_WALL mode=$MODE tag=$TAG ao=$AO exit=$ST wall=$((END - START))s"
echo "GPU before: $(cat "$LOG.gpu_before")"
echo "GPU after:  $(cat "$LOG.gpu_after")"
grep -E "W9_CAPTURE|W9_STAGE|W9_ENV|SCRIPT ERROR|SHADER ERROR|Vulkan|Godot Engine" "$LOG" | tail -20
exit "$ST"
