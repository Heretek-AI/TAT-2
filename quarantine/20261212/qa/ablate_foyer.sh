#!/usr/bin/env bash
# #284 foyer one-lever ablation: capture the same foyer pose under four runtime
# levers so the +22 % brightness delta is attributed to a named switch.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
OUT="$ROOT/build/qa/e2e_parity"
XVFBLOG="$OUT/xvfb_ablation.log"
mkdir -p "$OUT"

pkill -f "Xvfb :97" 2>/dev/null || true
sleep 1
rm -f /tmp/.X97-lock
Xvfb :97 -screen 0 1280x720x24 -nolisten tcp -ac >"$XVFBLOG" 2>&1 &
XPID=$!
sleep 1
cleanup() {
  set +e
  kill -TERM "$XPID" 2>/dev/null
  wait "$XPID" 2>/dev/null
  rm -f /tmp/.X97-lock
}
trap cleanup EXIT

FAILURES=0
run_case() {
  local tag="$1"
  shift
  echo "ABLATE_RUN tag=$tag env=$*"
  # CR T12/T13: clear inherited renderer overrides so the baseline measures
  # the fixed-exposure default; explicit case overrides re-apply via "$@".
  # Drop the previous PNG so a failed capture cannot be mistaken for fresh
  # evidence, and propagate the capture exit status to the wrapper.
  rm -f "$OUT/ablation_$tag.png"
  env -u WAYLAND_DISPLAY -u XAUTHORITY -u TAT2_GI -u TAT2_AO -u TAT2_IBL -u TAT2_AEM DISPLAY=:97 "$@" \
    /usr/bin/timeout -s TERM 900s \
    "$ROOT/tools/godot" --path "$ROOT/game" --rendering-driver vulkan \
    --script ../build/qa/capture_foyer_ablation.gd -- "--tag=$tag" \
    >"$OUT/ablation_$tag.log" 2>&1
  local st=$?
  grep -E "ABLATE |SHADER ERROR|SCRIPT ERROR" "$OUT/ablation_$tag.log" | tail -3
  echo "ABLATE_EXIT tag=$tag exit=$st"
  if [ "$st" -ne 0 ]; then
    FAILURES=$((FAILURES + 1))
  fi
}

run_case baseline
run_case gi_off TAT2_GI=off
run_case ao_off TAT2_AO=off
run_case ibl_ambient TAT2_IBL=ambient
run_case aem_model TAT2_AEM=model
run_case aem_meter TAT2_AEM=meter

if [ "$FAILURES" -ne 0 ]; then
  echo "ABLATE_FAIL cases_failed=$FAILURES"
  exit 1
fi
