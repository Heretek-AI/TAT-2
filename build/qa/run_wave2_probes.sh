#!/usr/bin/env bash
# Wave 1/2/playtest probe group.
#
# These probes were added by the Wave 1 remediation, the playtest fixes and the
# audit waves. Each is a standalone SceneTree script; this wrapper is their
# registration point for `build/qa/run_final_gates.sh` and the gate manifest,
# so no probe is an orphan and each runs with a hard timeout under the single
# Godot lock.
#
# Marker per probe is the exact PASS string it prints on success. A probe that
# times out, crashes or prints FAIL fails the group.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCK="${TAT2_GODOT_LOCK:-/tmp/opencode/tat2-godot.lock}"
OUT="${1:-$ROOT/docs/reports/logs/final}"
OUT="${OUT%/}"
if [ -L "$OUT" ] || { [ -e "$OUT" ] && [ ! -d "$OUT" ]; }; then
  echo "WAVE2_PROBES FAIL output root $OUT is unsafe (symlink or non-directory)" >&2
  exit 5
fi
mkdir -p "$OUT"
# flock cannot create the lock file if its parent is missing (fresh host).
mkdir -p "$(dirname "$LOCK")"
LOG="$OUT/wave2_probes.log"
if [ -n "${TAT2_STAGE_LOG:-}" ]; then
  rel_stage="${TAT2_STAGE_LOG#"$OUT"/}"
  if [ "$TAT2_STAGE_LOG" != "$OUT/$rel_stage" ] || [ -z "$rel_stage" ] || [ "$rel_stage" = "." ] || [ "$rel_stage" = ".." ]; then
    echo "WAVE2_PROBES FAIL unsafe TAT2_STAGE_LOG=$TAT2_STAGE_LOG" >&2
    exit 5
  fi
  case "$rel_stage" in
  */*)
    echo "WAVE2_PROBES FAIL nested TAT2_STAGE_LOG=$TAT2_STAGE_LOG" >&2
    exit 5
    ;;
  esac
  LOG="$TAT2_STAGE_LOG"
fi
if [ -L "$LOG" ] || { [ -e "$LOG" ] && [ ! -f "$LOG" ]; }; then
  echo "WAVE2_PROBES FAIL log $LOG is unsafe (symlink/non-regular)" >&2
  exit 5
fi
# Append, never truncate: the final runner writes its FINAL_GATE/COMMAND/CWD/
# STARTED header to this same file before invoking us, and `: >"$LOG"` wiped
# that provenance while the gate still passed.
printf '\n== wave2_probes run %s\n' "$(date -u +%FT%TZ)" >>"$LOG"

# script|marker|timeout_s
PROBES=(
  "game/tests/probe_pt_turrets.gd|PT_TURRETS_SUMMARY: fails=0|240"
  "game/tests/test_w1b_turret_track.gd|W1B_TURRET_TRACK_SUMMARY: fails=0|180"
  "game/tests/probe_zip_release.gd|ZIP_RELEASE_PROBE fails=0|180"
  "game/tests/probe_collision_ceiling.gd|STAIR_COLLISION_PROBE fails=0|180"
  "game/tests/test_pt_mission_entry.gd|PT_MISSION_ENTRY_SUMMARY: fails=0|240"
  "game/tests/probe_safehouse_marker.gd|SAFEHOUSE_MARKER PASS|180"
  "game/tests/probe_door_leaves.gd|orphan_doors=0|240"
  "game/tests/probe_w1c_void.gd|W1C_VOID_SAMPLE|180"
  "game/tests/probe_geomat_slotmap.gd|GEOMAT_SLOTMAP PASS|180"
)

fails=0
ran=0
for row in "${PROBES[@]}"; do
  IFS='|' read -r script marker tmo <<<"$row"
  name="$(basename "$script" .gd)"
  ran=$((ran + 1))
  printf '== %s (timeout %ss)\n' "$name" "$tmo" >>"$LOG"
  # Match the marker against THIS probe's output only. Grepping the cumulative
  # $LOG let a short marker that an earlier probe already printed (e.g.
  # `orphan_doors=0`) satisfy a later probe that never emitted its own, so a
  # silent skip could read as a pass.
  # Unique per invocation: two concurrent runs sharing $OUT must not truncate,
  # read or remove each other's probe log.
  probe_log="$(mktemp "$OUT/.wave2_${name}.XXXXXX")"
  timeout "$tmo" flock "$LOCK" "$ROOT/tools/godot" --headless --path "$ROOT/game" \
    --script "res://${script#game/}" >"$probe_log" 2>&1
  code=$?
  cat "$probe_log" >>"$LOG"
  if [ "$code" -ne 0 ] || ! grep -q -- "$marker" "$probe_log"; then
    printf 'WAVE2_PROBE FAIL %s exit=%s want=%s\n' "$name" "$code" "$marker" >>"$LOG"
    fails=$((fails + 1))
  else
    printf 'WAVE2_PROBE PASS %s\n' "$name" >>"$LOG"
  fi
  rm -f -- "$probe_log"
done

if [ "$fails" -eq 0 ]; then
  echo "WAVE2_PROBES PASS ran=$ran fails=0"
  exit 0
fi
echo "WAVE2_PROBES FAIL ran=$ran fails=$fails"
exit 1
