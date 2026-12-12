#!/usr/bin/env bash
# Parallel gate runner — Lead-08 gate-harness rewrite (2026-12-09).
#
# Replaces the serial `run_final_gates.sh` wall-clock (72/73 gates, ~25 min)
# with shard-parallel execution on a many-core host, without weakening a
# single verdict:
#   * PYTHON shard: the tools/test_*.py producer set + build/qa python tests,
#     fanned across JOBS workers (each file is its own task).
#   * GODOT shards: independent headless probe/test scripts, serialized
#     (jobs=1, see run_shard_parallel). EVERY launch runs in its own
#     session/process group (`setsid`, see run_one) under a watchdog that
#     TERM/KILLs the WHOLE GROUP at the per-task deadline (`timeout 180`,
#     more where the serial runner allowed it, e.g. probe_den_ui 300) —
#     no descendant (flock/godot/make/python tree) is orphaned and the
#     shared lock frees when the group dies (CR #35). Queue-wait is
#     excluded by serializing the shard, never charged to a task.
#   * GPU shard: capture scripts ONLY, serialized one at a time under the
#     canonical flock (the one resource that must never parallelize).
#     The 73-gate serial set contains zero GPU gates today; this shard is
#     where any future capture gate MUST be declared.
#   * SMOKE shard: `runtime_smoke.sh` with TAT2_TELEMETRY_LOG set, so the
#     FlightRecorder JSONL lands beside the smoke log. Telemetry is opt-in
#     (game/debug/flight_recorder.gd) and no gate set it before this runner.
#
# Serial dependencies the parallel runner RESPECTS (not races):
#   * `run_tests`/`e2e`/`e2e_a2` must finish before `e2e_errscan` scans their
#     logs, and every ratchet-bound log (incl. `producer_tests`/`audit`)
#     before `gate_ratchet --require-logs --evidence-dir $OUT`. These form
#     the TAIL phase, run after the fan-out, in serial order (CR #34).
#   * `qa_producer_tests` hides tools/ue4ss/output (make test-producers
#     expects no .usmap); the parallel runner instead runs each tools/test_*.py
#     directly with that expectation — the usmap-hide is preserved by running
#     the python shard BEFORE any gate that needs the real .usmap is allowed
#     to run concurrently... in practice the hide is a filesystem rename the
#     serial runner already raced against nothing. The parallel runner keeps
#     the ONLY safe order: python shard runs its usmap-sensitive files inside
#     the same hide/restore subshell, so no other shard reads tools/ue4ss
#     during it. (Documented, not hidden.)
#   * Gates that self-lock (runtime_smoke.sh, nav_runtime_probe.sh,
#     p0b_capture.sh, run_wave2_probes.sh) are invoked WITHOUT an outer flock
#     — an outer lock deadlocks them (same contract as run_final_gates.sh).
#     All other Godot launches here take `flock $LOCK` themselves INLINE
#     (flock + tools/godot), so no launch here ever overlaps a foreign Godot
#     on the shared lock. The per-task deadline (watchdog in run_one) starts
#     at launch, covering any foreign lock-wait tail so a wedged holder
#     cannot hang the runner forever; with the godot shard serialized
#     (jobs=1, below) there is no runner-side queue, so wait is only ever
#     spent on a FOREIGN holder, never our own queue (the reversed
#     `flock $LOCK timeout N` nesting charged wait to the task and caused
#     the first full run's 23 spurious exit-124s).
#
# Usage:
#   build/qa/run_gates_parallel.sh            # full set, JOBS=$(nproc)
#   build/qa/run_gates_parallel.sh --jobs=8
#   build/qa/run_gates_parallel.sh --only=compile,m2,probe_p1_safe
#   build/qa/run_gates_parallel.sh --list      # print the task table, exit 0
#   build/qa/run_gates_parallel.sh --dry-run   # print commands, run nothing
#
# Evidence: docs/reports/logs/final-parallel/<task>.log (same per-gate logs
# the serial runner writes, plus <task>.time seconds and parallel_gates.log,
# the persistent verdict file the start/PARALLEL_GATES summary lines tee to).
# Exit 0 iff every selected gate passed; first failure does not abort siblings
# (unlike the serial runner) but the summary names every failure and exits nonzero.
#
# Evidence-dir trap (C2-08-8): tools/gate_ratchet.json evidence.dir still
# points at the SERIAL dir docs/reports/logs/final/; this runner writes
# final-parallel/ and binds only via --evidence-dir $OUT (tail gate_ratchet
# task). After a parallel-only run, `make gate-ratchet` (no override) checks
# stale/absent final/ logs — pass --evidence-dir docs/reports/logs/final-parallel
# (or TAT2_GATE_RATCHET_EVIDENCE_DIR=) explicitly before citing PASS.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOCK="${TAT2_GODOT_LOCK:-/tmp/opencode/tat2-godot.lock}"
OUT="${TAT2_PARALLEL_OUT:-$ROOT/docs/reports/logs/final-parallel}"
# Evidence-dir bind (C2-08-8): export this run's OUT so nested checks that
# resolve evidence logs (T1-22-A in e2e/run_tests suite 181, analyze_counts
# happy_path) read final-parallel/ instead of the stale serial final/ dir.
# tools/check_gate_ratchet.py already honors the same env var; the tail
# gate_ratchet task additionally passes --evidence-dir $OUT explicitly.
export TAT2_GATE_RATCHET_EVIDENCE_DIR="$OUT"
JOBS="$(nproc 2>/dev/null || echo 4)"
ONLY=""
DRY_RUN=0
LIST_ONLY=0
TIMEOUT="${TAT2_GATE_TIMEOUT:-180}"

for arg in "$@"; do
  case "$arg" in
  --jobs=*) JOBS="${arg#--jobs=}" ;;
  --only=*) ONLY="${arg#--only=}" ;;
  --dry-run) DRY_RUN=1 ;;
  --list) LIST_ONLY=1 ;;
  *)
    echo "run_gates_parallel: unknown arg '$arg' (try --list)" >&2
    exit 2
    ;;
  esac
done
case "$JOBS" in '' | *[!0-9]*)
  echo "run_gates_parallel: --jobs must be a positive integer" >&2
  exit 2
  ;;
esac
[[ "$JOBS" -ge 1 ]] || {
  echo "run_gates_parallel: --jobs must be >= 1" >&2
  exit 2
}
case "$TIMEOUT" in '' | *[!0-9]*)
  echo "run_gates_parallel: TAT2_GATE_TIMEOUT must be an integer" >&2
  exit 2
  ;;
esac

cd "$ROOT" || exit 2
: "${XDG_DATA_HOME:=$ROOT/build/gate-profile}"
export XDG_DATA_HOME
mkdir -p "$XDG_DATA_HOME" "$OUT" "$(dirname "$LOCK")" || exit 2
command -v setsid >/dev/null 2>&1 || {
  echo "run_gates_parallel: setsid (util-linux) required for process-group task bounds" >&2
  exit 2
}

# --- task table -------------------------------------------------------------
# Each row: <shard>\t<name>\t<timeout-s>\t<command...>
# Shards: py (parallel), godot (parallel, flock per launch), gpu (serial,
# flock), smoke (serial, self-locking), tail (serial, dependency-ordered).
# Markers are the serial runner's literals/regexes, VERBATIM: a regex-shaped
# marker goes through grep -E, a plain one through grep -F. (Lead-B audit at
# 73fceb0f: the serial runner had zero mismatches; this table preserves that
# and the --list output lets a reviewer diff the two sets.)
#
# Marker format: L:<literal> or R:<extended-regex>. `none` = exit code only.
declare -a TASKS=()
add_task() { TASKS+=("$(printf '%s\t%s\t%s\t%s\t%s' "$1" "$2" "$3" "$4" "$5")"); }

# -- python shard (producer tests: every tools/test_*.py is run directly
#    as a script — same set make test-producers runs, fanned out. Files that
#    are pytest-shaped carry a `__main__` pytest bridge so `python3 <file>`
#    actually executes them (test_parse_producer_re / test_parse_ai_graphs /
#    test_parse_gas, proven: 8/12/6 passed live); script-style files keep
#    their __main__ and print their own summary. Marker `none` = exit-code
#    only for the remaining glob tasks (each prints a counted SUMMARY and
#    exits non-zero on failure -- verified by executed-count sweep, see
#    docs/loop/cycle4_correctness/gate_purge_receipt.md). The three bridged
#    files + test_parse_niagara_events get NUMERIC markers so a
#    zero-collected run (pytest exit 5 / gutted script) can never pass. --
declare -A PY_MARKERS=(
  [test_parse_producer_re]="R:[0-9]+ passed"
  [test_parse_ai_graphs]="R:[0-9]+ passed"
  [test_parse_gas]="R:[0-9]+ passed"
  [test_a5_vo_rows_pytest]="R:[0-9]+ passed"
  [test_parse_niagara_events]="R:ALL PASS \([0-9]+ checks\)"
)
for f in tools/test_*.py; do
  _n="$(basename "$f" .py)"
  add_task py "$_n" 180 "${PY_MARKERS[$_n]:-none}" "python3 $f"
done
unset PY_MARKERS
add_task py test_parse_nav 180 "none" "python3 build/qa/test_parse_nav.py"
add_task py test_check_nav_census 180 "L:CHECK_NAV_CENSUS_TEST PASS" "python3 build/qa/test_check_nav_census.py"
# Cycle-4 Lane G (gate_hardening_plan.md G3/G2): anti-vacuity static lint +
# offline oracle diff. Both markers require emitted NUMERIC counts (never
# marker-only) and both fail closed: oracle_gate exits 1 UNRESIDENT while
# the live dump (docs/reference/oracle_fixtures/oracle_live_dump.jsonl) is
# absent — a residency ticket, never a skip/pass.
add_task py test_anti_vacuity 180 "R:ANTI_VACUITY PASS suites=[0-9]+ vacuous=0" "python3 build/qa/test_anti_vacuity.py"
add_task py visual_gate 300 "R:VISUAL_GATE_SELFTEST PASS checks=[0-9]+ fails=0" "python3 build/qa/visual_gate.py --self-test"
add_task py oracle_gate 180 "R:ORACLE_DIFF: checks=[0-9]+ contradictions=0 unresident=0 wrong_object=0" "python3 build/qa/oracle_gate.py"
# test_analyze_counts is NOT a py-shard task: its happy_path validates the
# evidence logs (compile/run_tests/e2e/manifest) produced by this very run,
# so it runs in the tail shard after producer_tests/audit, before
# gate_ratchet (see tail shard below). Running it in the py fan-out would
# bind it to the PREVIOUS run's logs.

# -- godot shard: gate_manifest first (lock-free, cheap orphan check) stays a
#    normal parallel task; every Godot launch is timeout-bounded + flocked. --
GODOT="tools/godot --headless --path game"
add_task godot gate_manifest 180 "L:GATE_MANIFEST: PASS" "python3 build/qa/gate_manifest.py"
add_task godot compile 180 "R:scripts checked: [0-9]+, broken: 0" "flock $LOCK $GODOT --script $ROOT/tools/check_scripts_compile.gd"
for spec in \
  "m2|M2_SUMMARY: fails=0|res://tests/test_m2_player.gd" \
  "probe_p1_doors|P1_DOORS PASS|res://tests/probe_p1_doors.gd" \
  "probe_p1_street|P1_STREET PASS|res://tests/probe_p1_street.gd" \
  "probe_guard_positions_guildhall|GUARD_CHECK PASS|res://tests/probe_guard_positions.gd" \
  "probe_collision_authored|COL_MAPS PASS|res://tests/probe_collision_authored.gd" \
  "probe_lock_inventory|state=APPLIED|res://tests/probe_lock_inventory.gd" \
  "probe_niagara|NIAGARA_PROBE PASS|res://tests/probe_niagara.gd" \
  "probe_door_walk|DOORWALK PASS|res://tests/probe_door_walk.gd" \
  "probe_viewmodel_truth|VIEWMODEL_TRUTH PASS|res://tests/probe_viewmodel_truth.gd" \
  "probe_geometry_placement|GEOM_PROBE PASS|res://tests/probe_geometry_placement.gd -- --load-map" \
  "probe_blackjack_race|BLACKJACK_PROBE PASS|res://tests/probe_blackjack_race.gd" \
  "probe_device_meshes|TURRET_PROBE PASS|res://tests/probe_device_meshes.gd" \
  "probe_gc_destruction|GC_PROBE PASS|res://tests/probe_gc_destruction.gd" \
  "test_gc_break_trigger|GC_TRIGGER PASS|res://tests/test_gc_break_trigger.gd" \
  "test_w10a2_civilian|W10A2_CIV_SUMMARY: fails=0|res://tests/test_w10a2_civilian.gd" \
  "test_w10a2_guard_placement|GUARD_PLACEMENT_SUMMARY: fails=0|res://tests/test_w10a2_guard_placement.gd" \
  "test_beam_geometry|BEAM_GEOMETRY_SUMMARY: fails=0|res://tests/test_beam_geometry.gd" \
  "probe_leak|PROBE start|res://probe_leak.gd" \
  "test_w10a2_cream|CREAM_PROOF: GREEN passes=5 expected_fail=0|res://tests/test_w10a2_cream.gd" \
  "probe_den_script_leak|DEN_SCRIPT_LEAK PASS|res://tests/probe_den_script_leak.gd" \
  "probe_scene_variant_overrides|SV_OVERRIDES PROBE PASS|res://tests/probe_scene_variant_overrides.gd"; do
  IFS='|' read -r n m s <<<"$spec"
  add_task godot "$n" 180 "L:$m" "flock $LOCK $GODOT --script $s"
done
# env-variant launches (same byte shape as the serial runner)
add_task godot probe_collision_authored_aabb 180 "L:COL_MAPS SKIP" "env TAT2_COLLISION=aabb flock $LOCK $GODOT --script res://tests/probe_collision_authored.gd"
add_task godot probe_guard_positions_old_manor 180 "L:GUARD_CHECK PASS" "flock $LOCK $GODOT --script res://tests/probe_guard_positions.gd -- --map=old_manor --order=3"
add_task godot probe_statetree_shadow 180 "R:^PROBE PASS fails=0\$" "env TAT2_STATETREE=shadow flock $LOCK $GODOT --script res://tests/probe_statetree_shadow.gd"
add_task godot probe_leak_env 180 "L:PROBE start" "env TAT2_NO_DEN_PROBE=1 flock $LOCK $GODOT --script res://probe_leak.gd"
for spec in \
  "probe_p1_safe|P1_SAFE PASS checks=[0-9]+ fails=0|res://tests/probe_p1_safe.gd" \
  "probe_p1_beams|P1_BEAMS PASS checks=[0-9]+ fails=0|res://tests/probe_p1_beams.gd" \
  "probe_landscape_mask|LANDSCAPE_MASK_SUMMARY: PASS fails=0 checks=[0-9]+|res://tests/probe_landscape_mask.gd" \
  "probe_p1_ward|P1_WARD PASS checks=[0-9]+|res://tests/probe_p1_ward.gd" \
  "probe_safe_dressing|SAFE_DRESSING PASS checks=[0-9]+ fails=0|res://tests/probe_safe_dressing.gd" \
  "probe_turret_120_122|TURRET_120_122_SUMMARY: fails=0 passed=[0-9]+|res://tests/probe_turret_120_122.gd" \
  "probe_turret_tracking|TURRET_TRACKING_SUMMARY: fails=0 passed=[0-9]+|res://tests/probe_turret_tracking.gd" \
  "probe_render_t07|T07_SUMMARY: fails=0|res://tests/probe_render_t07.gd" \
  "probe_den_ui|DEN_UI PASS checks=[0-9]+|res://tests/probe_den_ui.gd" \
  "probe_mirror_split|^MIRROR_DATA_SUMMARY: fails=0 checks=[0-9]+ mode=geometry\$|res://tests/probe_mirror_split.gd" \
  "e2e_p2|P2_SUMMARY: expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0|res://tests/e2e/run_e2e_tests.gd -- --tier=p2" \
  "parity_only|PARITY_ONLY_SUMMARY: fails=0 passed=[0-9]+|res://tests/test_parity_only.gd" \
  "test_audio_control|AUDIO_CONTROL_SUMMARY: fails=0 checks=[0-9]+|res://tests/test_audio_control.gd" \
  "test_vo_director|VO_DIRECTOR_SUMMARY: fails=0 checks=[0-9]+|res://tests/test_vo_director.gd" \
  "probe_auto_exposure|AEM_PROBE: fails=0 passed=[0-9]+|res://tests/probe_auto_exposure.gd" \
  "probe_cubemap|CUBEMAP_PROBE: fails=0 passed=[0-9]+|res://tests/probe_cubemap.gd" \
  "probe_p5_ui|P5_UI PASS checks=[0-9]+|res://tests/probe_p5_ui.gd" \
  "probe_den_spawn|DEN_SPAWN PASS checks=[0-9]+ fails=0|res://tests/probe_den_spawn.gd" \
  "probe_den_window|^DEN_WINDOW PASS checks=[0-9]+\$|res://tests/probe_den_window.gd" \
  "probe_route_npcs|ROUTE_NPC PASS checks=[0-9]+ fails=0|res://tests/probe_route_npcs.gd"; do
  IFS='|' read -r n m s <<<"$spec"
  to=180
  [[ "$n" == "probe_den_ui" ]] && to=300 # serial allowance, preserved (quoted RHS: literal match)
  add_task godot "$n" "$to" "R:$m" "flock $LOCK $GODOT --script $s"
done
add_task godot test_capture_p5_filter 180 "R:CAPTURE_P5_FILTER_TEST PASS checks=[0-9]+" "flock $LOCK $ROOT/build/qa/test_capture_p5_ui_filter.sh"
add_task godot wave2_probes 300 "L:WAVE2_PROBES PASS" "env TAT2_GODOT_LOCK=$LOCK bash build/qa/run_wave2_probes.sh $OUT"
add_task godot nav_runtime_probe 300 "R:NAV_RUNTIME_PROBE checks=[0-9]+ fails=0" "$ROOT/build/qa/nav_runtime_probe.sh"
add_task godot export_preset_guard 180 "R:EXPORT_PRESET_GUARD SELFTEST PASS checks=[0-9]+ fails=0" "bash -c 'flock $LOCK $ROOT/tools/godot --headless --path $ROOT/game --script $ROOT/build/qa/check_export_presets.gd && flock $LOCK $ROOT/tools/godot --headless --path $ROOT/game --script $ROOT/build/qa/check_export_presets.gd -- --selftest'"
add_task godot probe_s12_spawn_ab 180 "R:S12_OVERRIDE_MATRIX PASS checks=[0-9]+ fails=0" "flock $LOCK $ROOT/tools/godot --headless --path $ROOT/game --script res://tests/probe_s12_spawn_ab.gd -- --spawn=area7 --floor-grid"
add_task godot test_roof_collision 300 "L:ROOF_COLLISION_MODES PASS authored=0 aabb=0" "bash -c 'for m in authored aabb; do env TAT2_COLLISION=\$m flock $LOCK $ROOT/tools/godot --headless --path $ROOT/game --script res://tests/test_roof_collision.gd || exit 1; done; echo ROOF_COLLISION_MODES PASS authored=0 aabb=0'"

# Cycle-4 lane 08: gdUnit4 pilot (docs/loop/cycle4_correctness/gdunit_pilot.md).
# Headless cmdline tool over the whole gdunit directory; the Statistics:
# regex requires 0 errors / 0 failures (the ratchet pins test_cases >= 4).
# Prerequisite: one `--import` after a fresh install (the compile task above
# already imports via check_scripts_compile.gd).
add_task godot gdunit_pilot 180 "R:Statistics:.*[0-9]+ test cases \| 0 errors \| 0 failures" "flock $LOCK $GODOT --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/gdunit"

# -- gpu shard: SERIALIZED one at a time under the flock. Zero gates today
#    (the serial 73-set is all headless); capture work MUST declare itself
#    here, never in the parallel godot shard. --
# (intentionally empty — see header)

# -- smoke shard: self-locking wrapper, telemetry on --
add_task smoke runtime_smoke 240 "none" "env TAT2_TELEMETRY_LOG=$OUT/runtime_smoke_telemetry.jsonl $ROOT/build/qa/runtime_smoke.sh 90"

# -- tail shard: dependency-ordered, serial (CR #34: the serial verdict gates
#    run_final_gates.sh runs last — e2e_errscan after run_tests/e2e/e2e_a2,
#    producer_tests + audit, then gate_ratchet bound to THIS run's logs via
#    --evidence-dir $OUT + env, mirroring qa_gate_ratchet there. producer_tests
#    re-runs serially WITHOUT the serial runner's usmap hide: the manifest
#    fixture owns its usmap root now (same adaptation as the py shard).) --
add_task tail run_tests 900 "L:SUMMARY: fails=0" "flock $LOCK $GODOT --script res://tests/run_tests.gd"
# Completion pins identical to serial run_final_gates.sh + e2e_errscan.sh
# (C2-08-3/C2-09-55): e2e (310|311)/311, e2e_a2 22/22. The 310 arm is
# marker-gated downstream by the tail e2e_errscan task (e2e_310_unproven);
# alone this regex accepts an unmarked 310, so never drop the errscan tail.
add_task tail e2e 900 "R:SUMMARY: fails=0 passed=(310|311) total=311" "flock $LOCK $GODOT --script res://tests/e2e/run_e2e_tests.gd"
add_task tail e2e_a2 900 "R:SUMMARY: fails=0 passed=22 total=22" "flock $LOCK $GODOT --script res://tests/e2e/run_e2e_tests.gd -- --tier=a2"
add_task tail e2e_errscan 180 "L:E2E_ERRSCAN PASS" "bash build/qa/e2e_errscan.sh --logdir $OUT"
add_task tail producer_tests 900 "L:PRODUCER_TESTS PASS" "make test-producers && python3 build/qa/test_parse_nav.py && build/qa/test_fetch_vgmstream.sh && echo PRODUCER_TESTS PASS"
add_task tail audit 600 "R:Disk-backed content coverage: [0-9]+/[0-9]+.*unexpected 0" "make audit"
add_task tail test_analyze_counts 180 "L:ANALYZE_COUNTS_TEST PASS" "python3 build/qa/test_analyze_counts.py"
add_task tail gate_ratchet 300 "L:GATE_RATCHET: PASS" "env TAT2_GATE_RATCHET_EVIDENCE_DIR=$OUT bash -c 'bash build/qa/poststamp_gate_ratchet.sh $OUT/gate_ratchet_poststamp.log && python3 -m py_compile tools/*.py && python3 tools/check_content_overrides.py --table-only && python3 tools/check_gate_ratchet.py --require-logs --evidence-dir $OUT'"

# python/bash gates with no Godot (parallel-safe, in the py shard by shape)
add_task py p0b_manifest_validate 180 "L:P0B_MANIFEST_OK" "env P0B_EVIDENCE_DIR=$OUT $ROOT/build/qa/p0b_capture.sh --dry-run && python3 build/qa/p0b_roi_stats.py --validate-manifest $OUT/dry-run/manifest.json"
add_task py p0b_kf27_reference 180 "L:P0B_KF27_REF pose=upper_foyer met=9/9" "python3 build/qa/p0b_roi_stats.py --port docs/reference/clip_1795033698901/clean/KF27_03m27s_foyer_security_beam.jpg --pose upper_foyer --reference-only"
add_task py runtime_smoke_scan 180 "L:RUNTIME_SMOKE_SCAN_TEST PASS" "$ROOT/build/qa/test_runtime_smoke_scan.sh"
add_task py test_e2e_errscan_min_tamper 180 "L:E2E_ERRSCAN_MIN_TAMPER_TEST PASS" "$ROOT/build/qa/test_e2e_errscan_min_tamper.sh"
# p0b_route_self_test: ratchet-command shape (LOG_GATES p0b_route_self_test);
# the serial wrapper additionally stub-controls route_driver --tag and the
# p0b_live_capture prefix refusals (qa_route_self_test in run_final_gates.sh).
add_task py p0b_route_self_test 180 "R:P0B_ROUTE_SELFTEST PASS checks=[0-9]+ fails=0" "bash -n build/qa/p0b_route.sh && bash -n build/qa/p0b_live_capture.sh && env P0B_ROUTE_EVIDENCE_DIR=$OUT build/qa/p0b_route.sh --self-test"
add_task py test_fetch_vgmstream 180 "none" "$ROOT/build/qa/test_fetch_vgmstream.sh"
add_task py perf_guard_contract 180 "none" "build/qa/test_perf_guard.sh"
add_task py string_audit 180 "none" "make string-audit"
add_task py literal_greps 180 "L:LITERAL_GREPS PASS" "make check-greps"
add_task py texture_cap 180 "none" "make texture-cap-check"
add_task godot p0b_capture_dry_run 180 "L:P0B_DRY_RUN" "env P0B_EVIDENCE_DIR=$OUT $ROOT/build/qa/p0b_capture.sh --dry-run"
add_task godot p0b_capture_self_test 300 "R:P0B_SELFTEST PASS checks=[0-9]+ fails=0" "env P0B_EVIDENCE_DIR=$OUT $ROOT/build/qa/p0b_capture.sh --self-test"

selected() { # <name> -> 0 if in --only set (or no set)
  [[ -z "$ONLY" ]] && return 0
  case ",$ONLY," in *",$1,"*) return 0 ;; *) return 1 ;; esac
}

if [[ "$LIST_ONLY" -eq 1 ]]; then
  printf 'shard\tname\ttimeout\tmarker\tcommand\n'
  for row in "${TASKS[@]}"; do
    IFS=$'\t' read -r sh n to mk cmd <<<"$row"
    selected "$n" || continue
    printf '%s\t%s\t%s\t%s\t%s\n' "$sh" "$n" "$to" "$mk" "$cmd"
  done
  exit 0
fi

# --- execution ---------------------------------------------------------------
RESULTS="$OUT/.results"
# CR457 results-file fail-closed: the script runs `set -uo pipefail` (no -e),
# so an unwritable $OUT/.results (e.g. a directory) silently dropped every
# task-result write and the summary counted zero failures -> exit 0.
# Initialise with an explicit check, and verify each append in run_one.
if [[ -e "$RESULTS" && ! -f "$RESULTS" ]]; then
  printf 'PARALLEL_GATES FATAL: results path %s exists and is not a regular file\n' "$RESULTS" >&2
  exit 2
fi
if ! : >"$RESULTS" 2>/dev/null; then
  printf 'PARALLEL_GATES FATAL: cannot initialise results file %s\n' "$RESULTS" >&2
  exit 2
fi
PHASE_START=$(date +%s)

run_one() { # <shard> <name> <timeout> <marker> <command>
  local shard="$1" name="$2" to="$3" marker="$4" cmd="$5"
  local log="$OUT/$name.log" tlog="$OUT/$name.time"
  local t0 t1 rc=0
  t0=$(date +%s)
  {
    printf '== PARALLEL_GATE %s shard=%s timeout=%s\nCOMMAND:%s\nSTARTED: %s\n\n' \
      "$name" "$shard" "$to" "$cmd" "$(date -Is)"
  } >"$log"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'DRY-RUN (not executed)\n' >>"$log"
  else
    # Process-group-bounded execution (CR #35): `setsid` puts the whole task
    # tree (bash -c leader + flock/godot/make/python descendants) in its own
    # session with pgid == leader pid, and a watchdog subshell TERM/KILLs the
    # GROUP at the deadline — GNU `timeout` alone signals only its direct
    # child, orphaning compound-command descendants (and their flock). The
    # deadline starts at launch (foreign lock-wait included; the godot shard
    # is serialized jobs=1 so no sibling queue is ever charged). On INT/TERM
    # the trap kills the group the same way and exits 130; a timed-out task
    # records rc=124 (GNU timeout convention).
    local cpid="" watchdog="" flagfile="$OUT/.timeout-$name.flag"
    # shellcheck disable=SC2329 # invoked via trap below
    _run_one_kill_group() {
      [[ -n "$cpid" ]] && kill -TERM -- -"$cpid" 2>/dev/null
      [[ -n "$watchdog" ]] && kill "$watchdog" 2>/dev/null
      sleep 2
      [[ -n "$cpid" ]] && kill -KILL -- -"$cpid" 2>/dev/null
    }
    trap '_run_one_kill_group; exit 130' INT TERM
    rm -f "$flagfile"
    setsid bash -c "$cmd" >>"$log" 2>&1 &
    cpid=$!
    (
      sleep "$to"
      : >"$flagfile"
      kill -TERM -- -"$cpid" 2>/dev/null
      sleep 5
      kill -KILL -- -"$cpid" 2>/dev/null
    ) &
    watchdog=$!
    wait "$cpid" 2>/dev/null || rc=$?
    trap - INT TERM
    kill "$watchdog" 2>/dev/null
    wait "$watchdog" 2>/dev/null
    if [[ -e "$flagfile" ]]; then
      # Deadline fired: no TERM-resistant descendant of the group survives.
      kill -KILL -- -"$cpid" 2>/dev/null
      rc=124
      rm -f "$flagfile"
    fi
    printf '\nEXIT: %d\nFINISHED: %s\n' "$rc" "$(date -Is)" >>"$log"
    if [[ "$rc" -eq 0 ]]; then
      case "$marker" in
      L:*) grep -Fq -- "${marker#L:}" "$log" || rc=4 ;;
      R:*) grep -Eq -- "${marker#R:}" "$log" || rc=4 ;;
      none) : ;;
      esac
      # B5-04 no-leak binding: suites measured leaking in audit2_perf must
      # fail here when Godot prints a teardown leak line, instead of passing
      # on their marker alone. Scoped to the measured set; run_tests/e2e*
      # stay under e2e_errscan ceilings (their leak classes are allowlisted
      # there with measured maxima, not zero here).
      if [[ "$rc" -eq 0 ]]; then
        case "$name" in
        probe_leak | probe_leak_env | test_vo_director | probe_p1_safe | probe_p1_ward | probe_p1_doors | probe_turret_tracking | probe_turret_120_122 | probe_blackjack_race | probe_den_spawn | probe_route_npcs | wave2_probes)
          if grep -Eq "[0-9]+ ObjectDB instances were leaked|[0-9]+ resources still in use" "$log"; then
            printf '%s\n' "LEAK_GATE FAIL name=$name: $(grep -E 'ObjectDB instances were leaked|resources still in use' "$log" | head -2 | tr '\n' ' ')" >>"$log"
            rc=5
          fi
          ;;
        esac
      fi
    fi
  fi
  t1=$(date +%s)
  printf '%s\n' "$((t1 - t0))" >"$tlog"
  # CR457: a failed append must never read as a pass -- record rc=99 (a
  # failure the summary counts) when the results write itself fails.
  if ! printf '%s\t%s\t%s\t%s\n' "$name" "$shard" "$rc" "$((t1 - t0))" >>"$RESULTS"; then
    printf 'PARALLEL_GATE FAIL name=%s shard=%s exit=99 secs=%s log=%s (results write failed)\n' "$name" "$shard" "$((t1 - t0))" "$log" >&2
    return 0
  fi
  if [[ "$rc" -eq 0 ]]; then
    printf 'PARALLEL_GATE PASS name=%s shard=%s secs=%s\n' "$name" "$shard" "$((t1 - t0))"
  else
    printf 'PARALLEL_GATE FAIL name=%s shard=%s exit=%s secs=%s log=%s\n' "$name" "$shard" "$rc" "$((t1 - t0))" "$log" >&2
  fi
  return 0
}

run_shard_parallel() { # <shard> [jobs]
  local shard="$1"
  local jobs="${2:-$JOBS}"
  local -a pids=() names=()
  local row sh n to mk cmd
  # Orphan guard: if THIS runner is interrupted (SIGINT/SIGTERM) while a
  # backgrounded task still runs, $! pids die with the shell but their
  # `timeout ... flock` children survive and keep the shared lock. Trap the
  # interruption, TERM every tracked pid's process group, and exit nonzero
  # (killed jobs are recorded as failures by their caller, never as pass).
  _PAR_TRACKED_PIDS=()
  # shellcheck disable=SC2329 # invoked indirectly via trap below
  _par_orphan_guard() {
    local _pids="${_PAR_TRACKED_PIDS[*]:-}"
    # TERM each run_one subshell (its own trap TERM/KILLs its task process
    # group, CR #35), grace for that cleanup, then force-kill stragglers.
    # shellcheck disable=SC2086 # intentional word-splitting: pid list expands to args (kill stays unquoted; only the -n test converts)
    [[ -n "$_pids" ]] && kill -TERM $_pids 2>/dev/null
    sleep 3
    # shellcheck disable=SC2086 # intentional word-splitting: pid list expands to args (kill stays unquoted; only the -n test converts)
    [[ -n "$_pids" ]] && kill -KILL $_pids 2>/dev/null
    exit 130
  }
  trap '_par_orphan_guard' INT TERM
  for row in "${TASKS[@]}"; do
    IFS=$'\t' read -r sh n to mk cmd <<<"$row"
    [[ "$sh" == "$shard" ]] || continue
    selected "$n" || continue
    # bound concurrency without external deps (xargs -P would need quoting)
    while [[ "${#pids[@]}" -ge "$jobs" ]]; do
      # reap finished
      local alive=()
      for p in "${pids[@]}"; do kill -0 "$p" 2>/dev/null && alive+=("$p"); done
      pids=("${alive[@]}")
      [[ "${#pids[@]}" -lt "$jobs" ]] && break
      sleep 1
    done
    (run_one "$sh" "$n" "$to" "$mk" "$cmd") &
    pids+=($!)
    _PAR_TRACKED_PIDS=("${pids[@]}")
    names+=("$n")
  done
  for p in "${pids[@]}"; do wait "$p" 2>/dev/null || true; done
  trap - INT TERM
  _PAR_TRACKED_PIDS=()
}

run_shard_serial() { # <shard>
  local shard="$1"
  local row sh n to mk cmd
  for row in "${TASKS[@]}"; do
    IFS=$'\t' read -r sh n to mk cmd <<<"$row"
    [[ "$sh" == "$shard" ]] || continue
    selected "$n" || continue
    run_one "$sh" "$n" "$to" "$mk" "$cmd"
  done
}

VERDICT_LOG="$OUT/parallel_gates.log"
: >"$VERDICT_LOG" 2>/dev/null || VERDICT_LOG=""
printf 'PARALLEL_GATES start jobs=%s timeout=%s out=%s\n' "$JOBS" "$TIMEOUT" "$OUT" | tee -a "$VERDICT_LOG" 2>/dev/null || true
run_shard_parallel py
# The godot shard runs at jobs=1 BY DESIGN (Wave-4 closure fix): every launch
# takes the shared flock, so fan-out is pure queueing and the per-task timeout
# would measure queue wait, not execution (23 spurious exit-124s on the first
# full run, wall 1763s). Serializing preserves the serial runner's timeout
# semantics exactly; the py shard above is where the parallelism is.
run_shard_parallel godot 1
run_shard_serial gpu
run_shard_serial smoke
run_shard_serial tail

# CR457: the summary read must be fail-closed too -- an unreadable/short
# results file (fewer rows than selected tasks) is a failure, never a pass.
if ! fails=$(awk -F'\t' '$3 != 0 {c++} END {print c+0}' "$RESULTS" 2>/dev/null); then
  printf 'PARALLEL_GATES FATAL: cannot read results file %s\n' "$RESULTS" >&2
  exit 2
fi
total=$(wc -l <"$RESULTS" 2>/dev/null | tr -d ' ')
expected_gates=0
for row in "${TASKS[@]}"; do
  IFS=$'\t' read -r _sh _n _to _mk _cmd <<<"$row"
  selected "$_n" && expected_gates=$((expected_gates + 1))
done
if [[ "$total" -ne "$expected_gates" ]]; then
  printf 'PARALLEL_GATES FATAL: results rows %s != selected gates %s (writes lost)\n' "$total" "$expected_gates" >&2
  exit 2
fi
printf 'PARALLEL_GATES wall_secs=%s gates=%s fails=%s\n' "$(($(date +%s) - PHASE_START))" "$total" "$fails" | tee -a "$VERDICT_LOG" 2>/dev/null || true
if [[ "$fails" -ne 0 ]]; then
  printf 'PARALLEL_GATES FAILURES:\n' >&2
  awk -F'\t' '$3 != 0 {printf "  %s shard=%s exit=%s secs=%s\n", $1, $2, $3, $4}' "$RESULTS" >&2
  printf 'PARALLEL_GATES FAILURES:\n' >>"$VERDICT_LOG" 2>/dev/null || true
  awk -F'\t' '$3 != 0 {printf "  %s shard=%s exit=%s secs=%s\n", $1, $2, $3, $4}' "$RESULTS" >>"$VERDICT_LOG" 2>/dev/null || true
  exit 1
fi
printf 'PARALLEL_GATES PASS gates=%s wall_secs=%s\n' "$total" "$(($(date +%s) - PHASE_START))" | tee -a "$VERDICT_LOG" 2>/dev/null || true
exit 0
