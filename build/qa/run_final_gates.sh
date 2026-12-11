#!/usr/bin/env bash
# shellcheck disable=SC2329,SC2016
# SC2329: qa_* helpers are invoked indirectly via gate/gate_marker,
# SC2016: single-quoted '$(id)'/backtick fixtures are intentional injection tests.
# FINAL evidence runner — the P2/P3/P5 + data wave gate set at the merged HEAD
# (`5135f53`), replacing `build/qa/run_p0b_gates.sh` as the current full set.
#
# Evidence-dir contract (C2-08-8): this runner writes docs/reports/logs/final/,
# which is also tools/gate_ratchet.json evidence.dir — `make gate-ratchet`
# reads it directly. The PARALLEL runner writes final-parallel/ instead and
# binds via --evidence-dir/TAT2_GATE_RATCHET_EVIDENCE_DIR; after a
# parallel-only run, `make gate-ratchet` validates this dir's stale logs
# (or fails absent). Align by running the serial runner, or pass the
# evidence-dir override explicitly; never cite final/ logs as parallel-run
# evidence (or vice versa). Completion pins at all three sites (this runner,
# e2e_errscan.sh, run_gates_parallel.sh) stay identical: e2e (310|311)/311
# marker-gated, e2e_a2 22/22 (C2-08-3/C2-09-55).
#
# History
# -------
# `run_p0a_gates.sh` (28 gates) and `run_p0b_gates.sh` (35 P0b gates + 5 P1
# route probes) stay committed as prior-wave measurements under
# `docs/reports/logs/p0a/`, `docs/reports/logs/p0b/` and
# `docs/reports/logs/p1/`. This runner is the W10 FINAL set: every P1 gate body
# is unchanged, the W10-P2/P3/P5 suites and probes are spliced in (cream suite
# 119 is now a normal green gate, not the old RED proof), and the evidence is
# written to `docs/reports/logs/final/`.
#
# Phase 0a (2026-11-27) adds one gate — `p0b_route_self_test`: `bash -n` on the
# route and live-capture wrappers, then the staged-route runner's 62-check
# headless self-test — for 45 gates. No other gate body changes.
#
# Phase 1/2 integration (2026-11-27) adds four gates — `probe_landscape_mask`
# (7), `nav_runtime_probe` (70), `producer_tests` (test-producers + parse_nav)
# and `test_capture_p5_filter` (5) — for 49 gates. Existing markers are raised
# to the merged measurements (beams 9, audio 123, P5 54, self-test 23, KF27
# 9/9); no floor is lowered.
#
# Phase 3 §3B.2 (2026-11-27) keeps the gate count: `nav_runtime_probe` grows
# from 70 to 94/97 checks (per-actor door audit, route-critical linked set,
# prison baked-link binding, census_version 2) and its literal marker becomes
# the `checks=[0-9]+ fails=0` regex; the ratchet's checks=70 stays a floor. The
# wrapper also recomputes the link census from the emitted raw pair set once the
# asset is census_version 2 (PENDING on a legacy v1 asset).
#
# Phase 3 §2.5.1 (2026-11-27) restores the three ratchet-pinned suites that no
# earlier runner invoked — `test_vo_director` (53), `probe_auto_exposure` (77)
# and `probe_cubemap` (37, now 51) — for 52 gates. Their pinned logs predated the
# 17:06 run; these gates now produce them in-run. No other gate body changes.
#
# Phase 3 §3A.4 (2026-11-27) grows `probe_cubemap` from 37 to 51 checks: HDR
# face assertions, the measured-energy-vs-8-bit-quantisation falsifier and the
# IBL units expression (`lum * sky.intensity * IBL_AMBIENT_PORT_SCALE`). The
# ratchet's `probe_cubemap.passed = 37` stays a floor; only the literal marker
# moves (it is exact by design).
#
# Phase 3 test-manifest/errscan lane (2026-11-27) adds six gates — the
# `gate_manifest` orphan check, the `e2e_errscan` engine-error ceiling scan,
# and the four restored orphans `test_roof_collision` (authored + aabb modes),
# `probe_den_window`, `probe_mirror_split` and `probe_statetree_shadow` — for
# 58 gates. Every `game/tests/**/*.gd` is now a gate or an explicit retired
# entry in `build/qa/retired_tests.txt`.
#
# Phase 3C (2026-11-28) adds `probe_route_npcs` (C4-08/L4-08 route population
# re-measure, checks=8: four beat anchors plus the Lounge-reachable and
# portico/terrace selection-gap records) and raises `probe_den_window` from 34
# to 44 checks for the real-key [F] PONDER/[F] EXIT block — for **59 gates**.
#
# Phase 3C cleanup (2026-11-28) keeps 59 gates: `p0b_route_self_test` adds the
# malicious `--tag` negative cases (exit 2 before any flock/Godot) and
# `gate_ratchet` regenerates the poststamp artifact through the canary-gated
# wrapper (SEC-01/02/03/07).
#
# Rules encoded here (same contract as P0a/P0b/P1)
# ------------------------------------------------
#   * Never hold the Godot lock across the runner. Each Godot invocation takes
#     the lock itself (`flock <lock> tools/godot ...`).
#   * `runtime_smoke.sh` and `p0b_capture.sh` take the lock internally, so they
#     are invoked WITHOUT an outer flock (an outer lock deadlocks them).
#   * Start refuses to run if another process already holds the lock.
#   * Every gate's full output goes to `docs/reports/logs/final/<gate>.log`
#     with the exact command line, start time, exit code and finish time.
#   * Any unexpected non-zero stops the run. There is no expected failure any
#     more: suite 119 prints `CREAM_PROOF: GREEN` and exits 0.
#   * Generated data and the extract are read-only for this lane: the runner
#     never calls `make normalize`, `make extract` or a producer.
#   * The headless capture dry-run/self-test record under this wave's directory
#     via `P0B_EVIDENCE_DIR`, so a FINAL run does not rewrite the committed P0b
#     or P1 evidence.
#
# Usage:
#   build/qa/run_final_gates.sh
#
# Exit: 0 only when every gate passed; the failing gate's exit code otherwise.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/reports/logs/final"
MASTER="$OUT/final-run.log"
SUMMARY="$OUT/final-summary.txt"
LOCK="/tmp/opencode/tat2-godot.lock"
# #443: isolate the Godot user directory for the whole run so no gate reads or
# writes the developer's real save. Repo-local (gitignored via build/*) to avoid
# /tmp quota, and overridable when the caller already set XDG_DATA_HOME.
: "${XDG_DATA_HOME:=$ROOT/build/gate-profile}"
export XDG_DATA_HOME
mkdir -p "$XDG_DATA_HOME" || exit 2

# Refuse an unsafe output root before any truncation: a symlinked or
# non-directory $OUT would redirect MASTER, SUMMARY and every gate log.
if [ -L "$OUT" ] || { [ -e "$OUT" ] && [ ! -d "$OUT" ]; }; then
  printf 'FINAL_GATES FAIL output root %s is unsafe (symlink or non-directory); refusing\n' "$OUT" >&2
  exit 5
fi
mkdir -p "$OUT" "$(dirname "$LOCK")" || exit 2
if [ -L "$OUT" ] || [ ! -d "$OUT" ]; then
  printf 'FINAL_GATES FAIL output root %s is not a real directory; refusing\n' "$OUT" >&2
  exit 5
fi
# Acquire a non-blocking exclusive runner-level lock on ${LOCK}.runner (NOT
# $LOCK, which inner runtime_smoke.sh/p0b_capture.sh/probe invocations take)
# before opening or truncating any output log.
RUNNER_LOCK="${LOCK}.runner"
if [ -L "$RUNNER_LOCK" ] || { [ -e "$RUNNER_LOCK" ] && [ ! -f "$RUNNER_LOCK" ]; }; then
  printf 'FINAL_GATES FAIL runner lock %s is unsafe (symlink/non-regular); refusing\n' "$RUNNER_LOCK" >&2
  exit 5
fi
exec 9>"$RUNNER_LOCK" || exit 2
if ! flock -n 9; then
  printf 'FINAL_GATES BLOCKED: another run_final_gates.sh holds %s.\n' "$RUNNER_LOCK" >&2
  exit 2
fi
cd "$ROOT" || exit 2
# Round-3 shared marker-gated-acceptance predicate (same rule as the
# e2e_errscan.sh scanner): a 310/311 e2e summary is accepted at the gate only
# with the `SKIP: [T1-22-E]` marker line in the same log.
# shellcheck source=e2e_310_marker.sh disable=SC1091 # shared helper lives beside the caller; hook runs without -x
. "$ROOT/build/qa/e2e_310_marker.sh"
# Headless capture dry-run/self-test evidence goes to this wave's directory.
export P0B_EVIDENCE_DIR="$OUT"

# An output file must be absent or a single-link regular file: refuse a
# symlink, hardlink, FIFO, socket or device before truncating/appending.
_safe_output_file() { # <path>
  local p="$1" links
  [ -L "$p" ] && return 1
  [ -e "$p" ] || return 0
  [ -f "$p" ] || return 1
  links="$(stat -c %h -- "$p" 2>/dev/null || echo 1)"
  [ "$links" = "1" ] || return 1
  return 0
}

for unsafe in "$MASTER" "$SUMMARY"; do
  if ! _safe_output_file "$unsafe"; then
    printf 'FINAL_GATES FAIL output file %s is unsafe (symlink/hardlink/non-regular); refusing\n' "$unsafe" >&2
    exit 5
  fi
done

say() {
  printf '%s\n' "$*"
  printf '%s\n' "$*" >>"$MASTER"
}

# --- provenance -------------------------------------------------------------
HEAD_SHA="$(git rev-parse HEAD)"
BRANCH="$(git symbolic-ref --short -q HEAD || echo detached)"
GODOT_VERSION="$(tools/godot --version 2>&1)"
DIRTY="$(git status --porcelain | wc -l)"

{
  printf 'FINAL_GATE_RUN\n'
  printf 'started: %s\n' "$(date -Is)"
  printf 'root: .\n'
  printf 'head: %s\n' "$HEAD_SHA"
  printf 'branch: %s\n' "$BRANCH"
  printf 'godot: %s\n' "$GODOT_VERSION"
  printf 'godot_bin: %s\n' "tools/godot"
  printf 'lock: %s\n' "$LOCK"
  printf 'uncommitted_entries_at_start: %s\n' "$DIRTY"
  printf 'host: %s\n' "$(uname -srm)"
  printf 'nproc: %s\n' "$(nproc 2>/dev/null || echo '?')"
  printf 'runner: %s\n' "build/qa/run_final_gates.sh"
  printf '\n'
} >"$MASTER"
: >"$SUMMARY"

# Refuse to start inside an outer Godot lock: that is the W10-A2 deadlock.
if ! flock -n "$LOCK" true; then
  say "FINAL_GATES BLOCKED: another process holds $LOCK."
  say "Do NOT wrap this runner in flock; runtime_smoke.sh/p0b_capture.sh take it themselves."
  exit 2
fi

say "FINAL_GATES start head=$HEAD_SHA branch=$BRANCH godot=$GODOT_VERSION"

GATE_COUNT=0
# The committed runner/binding self-check in tools/check_gate_ratchet.py pins
# the same number. A gate moved into an uncalled function still parses there,
# but this executed-count assertion catches it before the PASS line.
# 73: `main` already declared 70 (the W2-A marker gates
# `test_check_nav_census`, `test_analyze_counts`, `test_e2e_errscan_min_tamper`
# landed without moving this constant off 67), that branch added
# `wave2_probes` + `probe_den_ui` for 72, and Sprint Wave-3 W4 re-registers
# `probe_render_t07` for 73. `tools/check_gate_ratchet.py` pins the
# same 73 (`EXPECTED_RUNNER_GATE_COUNT`), so the textual gate set and the
# executed count agree.
# 74: Cycle-4 lane 08 re-registers the gdUnit4 pilot (`gdunit_pilot`, directory
#     suite `res://tests/gdunit`) for 74. `tools/check_gate_ratchet.py` pins the
#     same 74 (`EXPECTED_RUNNER_GATE_COUNT`).
EXPECTED_GATES=74

_open_log() { # <name> <log> <command...>
  local name="${1:?gate name}"
  local log="${2:?gate log path}"
  shift 2
  # Refuse a symlink, hardlink, FIFO or any other non-regular target before
  # truncating: a planted link would rewrite a tracked file or hang the run.
  if ! _safe_output_file "$log"; then
    say "FINAL_GATES FAIL gate=$name log=$log is unsafe (symlink/hardlink/non-regular); refusing to open it"
    exit 5
  fi
  local rendered="" arg
  for arg in "$@"; do
    case "$arg" in
    "$ROOT"/*) arg="./${arg#"$ROOT"/}" ;;
    esac
    rendered+="$(printf ' %q' "$arg")"
  done
  {
    printf '== FINAL_GATE %s\n' "$name"
    printf 'COMMAND:%s\n' "$rendered"
    printf 'CWD: .\nSTARTED: %s\n\n' "$(date -Is)"
  } >"$log"
}

_finish_log() { # <log> <code>
  {
    printf '\nEXIT: %d\nFINISHED: %s\n' "${2:?code}" "$(date -Is)"
  } >>"${1:?log}"
}

_gate_body() { # <name> <log> <command...> — sets GATE_CODE
  local name="${1:?gate name}"
  local log="${2:?gate log path}"
  shift 2
  local log_rel
  if ! _safe_output_file "$log"; then
    say "FINAL_GATES FAIL gate=$name log=$log is unsafe (symlink/hardlink/non-regular); refusing to open it"
    exit 5
  fi
  rm -f -- "$log"
  local stage_log="${log}.running.$$"
  rm -f -- "$stage_log"
  _open_log "$name" "$stage_log" "$@"
  export TAT2_STAGE_LOG="$stage_log"
  "$@" >>"$stage_log" 2>&1
  GATE_CODE=$?
  unset TAT2_STAGE_LOG
  _finish_log "$stage_log" "$GATE_CODE"
  if ! _safe_output_file "$log"; then
    say "FINAL_GATES FAIL gate=$name log=$log is unsafe (symlink/hardlink/non-regular); refusing to open it"
    rm -f -- "$stage_log"
    exit 5
  fi
  if ! mv -f -- "$stage_log" "$log"; then
    say "FINAL_GATES FAIL gate=$name could not publish log=$log"
    rm -f -- "$stage_log"
    exit 5
  fi
  log_rel="${log#"$ROOT"/}"
  GATE_COUNT=$((GATE_COUNT + 1))
  printf '%s\texit=%d\t%s\n' "$name" "$GATE_CODE" "$log_rel" >>"$SUMMARY"
  say "FINAL_GATE name=$name exit=$GATE_CODE log=$log_rel"
}

_fail_gate() { # <name> <log> <reason>
  local log_rel
  log_rel="${2#"$ROOT"/}"
  say "FINAL_GATES FAIL gate=$1 $3 log=$log_rel"
  say "--- last 25 lines of $log_rel ---"
  tail -25 "${2:?log}" | tee -a "$MASTER"
  say "--- end $log_rel ---"
  exit "${4:-1}"
}

gate() { # gate <name> <log> <command...> — exit 0 required
  _gate_body "$@"
  if [ "$GATE_CODE" -ne 0 ]; then
    _fail_gate "$1" "$2" "exit=$GATE_CODE" "$GATE_CODE"
  fi
}

gate_no_leaks() { # gate_no_leaks <name> <log>
  # B5-04: a leaked-objects line at exit fails the gate even when the suite's
  # own summary is green. Marker-only gates (probe_leak, test_vo_director,
  # probe_p1_safe/ward, turret probes) previously passed while leaking
  # 4-20 ObjectDB instances and 1-10 resources (audit2_perf B5-04 table).
  local name="${1:?gate name}" log="${2:?gate log path}"
  if grep -Eq "[0-9]+ ObjectDB instances were leaked|[0-9]+ resources still in use" "$log"; then
    _fail_gate "$name" "$log" "leak line present: $(grep -E 'ObjectDB instances were leaked|resources still in use' "$log" | head -2 | tr '\n' ' ')" 5
  fi
  say "FINAL_NO_LEAK name=$name"
}

gate_marker() { # gate_marker <name> <log> <literal marker> <command...>
  local name="${1:?gate name}"
  local log="${2:?gate log path}"
  local marker="${3:?marker}"
  shift 3
  _gate_body "$name" "$log" "$@"
  if [ "$GATE_CODE" -ne 0 ]; then
    _fail_gate "$name" "$log" "exit=$GATE_CODE" "$GATE_CODE"
  fi
  if ! grep -Fq -- "$marker" "$log"; then
    _fail_gate "$name" "$log" "missing marker: $marker" 4
  fi
  say "FINAL_MARKER name=$name marker=$marker"
}

gate_marker_re() { # gate_marker_re <name> <log> <extended-regex marker> <command...>
  local name="${1:?gate name}"
  local log="${2:?gate log path}"
  local marker="${3:?marker regex}"
  shift 3
  _gate_body "$name" "$log" "$@"
  if [ "$GATE_CODE" -ne 0 ]; then
    _fail_gate "$name" "$log" "exit=$GATE_CODE" "$GATE_CODE"
  fi
  if ! grep -Eq -- "$marker" "$log"; then
    _fail_gate "$name" "$log" "missing marker regex: $marker" 4
  fi
  say "FINAL_MARKER name=$name marker=$marker"
}

# 0. Static test manifest: every game/tests/**/*.gd is reachable from
#    run_tests.gd, an E2E tier or this runner (or is an explicit retired entry
#    in build/qa/retired_tests.txt). Cheap and lock-free; run it first so an
#    orphan test fails before any Godot work.
gate_marker gate_manifest "$OUT/gate_manifest.log" "GATE_MANIFEST: PASS" \
  python3 build/qa/gate_manifest.py

# 1. Script compile + the two suite runners.
#    The compile marker is a regex because the checked count grows with every
#    wave; the ratchet (`tools/gate_ratchet.json`) pins the floor, this gate
#    only fails on a broken script or a malformed summary.
gate_marker_re compile "$OUT/compile.log" "scripts checked: [0-9]+, broken: 0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script "$ROOT/tools/check_scripts_compile.gd"

gate_marker run_tests "$OUT/run_tests.log" "SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/run_tests.gd

gate_marker m2 "$OUT/m2.log" "M2_SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_m2_player.gd

# Cycle-4 lane 08: gdUnit4 pilot (docs/loop/cycle4_correctness/gdunit_pilot.md).
# Headless cmdline tool, no editor plugin; prerequisite is one `--import`
# after a fresh install (the `compile` gate above already imports via
# check_scripts_compile.gd). The pilot's Statistics: line is the marker
# (`N test cases | 0 errors | 0 failures`); ANSI colour codes sit between
# `Statistics:` and the counts in the emitted line, hence the `.*` bridge.
# The directory suite picks up future gdUnit suites automatically. GdUnit
# writes reports under game/reports/ (gitignored) on every run.
gate_marker_re gdunit_pilot "$OUT/gdunit_pilot.log" \
  "Statistics:.*[0-9]+ test cases \| 0 errors \| 0 failures" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
  -a res://tests/gdunit
# NOTE: no --fixed-fps pin (issue #81 / H-C06 / #341 item 5). M2.3 used to
# sample the pre-blend idle pose on a fast host (idle z≈-0.037, bound -0.05;
# fixed 10 fps measured z≈-0.094), so the runner pinned 10 fps. The test now
# gates its settle exit on >= 0.2 s of wall time (the FP_ANIM_BLEND window)
# with a wall-clock cap, so it is deterministic at any frame rate. The pin was
# removed after 10/10 unpinned green runs; see the Wave 1 report.

# 1b. P1 route-content probes (S12, S21, S24, S25-S26, S13-S20/KF15-16-23).
#     Unchanged from the P1 runner: a FINAL run proves the route content still
#     holds. The measured check counts are pinned on purpose (same convention
#     as E2E/p2): a probe that silently loses checks must be re-measured.
gate_marker_re probe_p1_safe "$OUT/probe_p1_safe.log" \
  "P1_SAFE PASS checks=[0-9]+ fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p1_safe.gd

gate_marker probe_p1_doors "$OUT/probe_p1_doors.log" "P1_DOORS PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p1_doors.gd

gate_marker_re probe_p1_beams "$OUT/probe_p1_beams.log" \
  "P1_BEAMS PASS checks=[0-9]+ fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p1_beams.gd

# P4.4 landscape mask A/B: the authored `vis > 0.5` discard plus the diagnostic
# `TAT2_LANDSCAPE_MASK=discard|raw|off` switch and the safe-room gap. Headless;
# no pixel claim (the GPU A/B remains the integrator's separate step).
gate_marker_re probe_landscape_mask "$OUT/probe_landscape_mask.log" \
  "LANDSCAPE_MASK_SUMMARY: PASS fails=0 checks=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_landscape_mask.gd

gate_marker_re probe_p1_ward "$OUT/probe_p1_ward.log" "P1_WARD PASS checks=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p1_ward.gd

gate_marker probe_p1_street "$OUT/probe_p1_street.log" "P1_STREET PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p1_street.gd

# 2. Guard selection (PARITY_APPROX bucket/layer rule): Guildhall Contract 2
#    must select the authored Lounge C_20 (StandardGuards_Bouncers), never the
#    Hauntstable C_16; Old Manor day-1 is the same Novice-labelled rule.
gate_marker probe_guard_positions_guildhall "$OUT/probe_guard_positions_guildhall.log" \
  "GUARD_CHECK PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_guard_positions.gd

gate_marker probe_guard_positions_old_manor "$OUT/probe_guard_positions_old_manor.log" \
  "GUARD_CHECK PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_guard_positions.gd -- --map=old_manor --order=3

# 3. Authored-collision / lock / VFX / traversal / geometry / device probes.
#    The collision truth is the W10-P2 element coverage (0.869-0.912, no
#    invented render-trimesh fallback); the probe's own assertions are the gate
#    and the ratchet pins coverage_ppm=868852.
gate_marker probe_collision_authored "$OUT/probe_collision_authored.log" \
  "COL_MAPS PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_collision_authored.gd

# N-P2 loader-mode control (issue #71 R4): the same probe under
# TAT2_COLLISION=aabb must report zero authored elements and COL_MAPS SKIP.
# Distinct log so the authored PASS above is never confused with the SKIP.
gate_marker probe_collision_authored_aabb "$OUT/probe_collision_authored_aabb.log" \
  "COL_MAPS SKIP" \
  env TAT2_COLLISION=aabb flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_collision_authored.gd

gate_marker probe_lock_inventory "$OUT/probe_lock_inventory.log" \
  "state=APPLIED" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_lock_inventory.gd

# Orphan probes registered (issue #198): previously tracked but unreachable.
gate_marker_re probe_safe_dressing "$OUT/probe_safe_dressing.log" \
  "SAFE_DRESSING PASS checks=[0-9]+ fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_safe_dressing.gd

gate_marker_re probe_turret_120_122 "$OUT/probe_turret_120_122.log" \
  "TURRET_120_122_SUMMARY: fails=0 passed=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_turret_120_122.gd

gate_marker_re probe_turret_tracking "$OUT/probe_turret_tracking.log" \
  "TURRET_TRACKING_SUMMARY: fails=0 passed=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_turret_tracking.gd

# Sprint Wave-3 W4 (audit 08 P2): probe_render_t07 was mis-retired as a
# "visual contract" while its pins are headless data/policy assertions
# (records, light budget, coverage, true_dark==0). Re-registered as a gate.
gate_marker_re probe_render_t07 "$OUT/probe_render_t07.log" \
  "T07_SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_render_t07.gd

# Wave 1/2 + playtest probe group: every probe added by the remediation waves
# (turret stack/smoke, zipwire release, mission entry, safe-house marker, door
# leaves, void sample, geometry slot map, Den UI). One group gate keeps the
# gate-manifest honest (no orphans) while each probe runs with its own hard
# timeout under the lock. The wrapper takes the lock per probe itself.
# Pass the runner's lock explicitly: the wrapper defaults to the canonical
# path but an operator-supplied $TAT2_GODOT_LOCK must not silently make the
# group take a *second* lock while this runner holds the first.
gate_marker wave2_probes "$OUT/wave2_probes.log" \
  "WAVE2_PROBES PASS" \
  env TAT2_GODOT_LOCK="$LOCK" bash build/qa/run_wave2_probes.sh "$OUT"

# Den UI probe (#255): boots the Den mission to exercise the interactable
# prompt, the gramophone cue and the telescope spin, then a Guildhall boot for
# the candle emissive census (~35 s). Own gate, so it runs exactly once.
# It used to idle forever: the ScriptTree probe defined `_run()` but had no
# `_initialize()`, so the wrapper's 600 s timeout was the only thing that
# ended it (fixed 2026-12-02; Wave 5 `16caf838` added the 11th check — `DEN_UI PASS checks=11`).
gate_marker_re probe_den_ui "$OUT/probe_den_ui.log" \
  "DEN_UI PASS checks=[0-9]+" \
  timeout 300 flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_den_ui.gd

# N-P1/N-P2 authored navmesh runtime: one NavigationRegion3D per map, the 80
# baked links, the door link state rule and the negative controls. The wrapper
# takes the Godot lock itself (like runtime_smoke), so no outer flock.
# Phase 3 §3B.2 raised the probe from 70 to 94/97 checks (per-actor door
# audit, route-critical set, prison baked-link binding, census v2), so the
# marker is a regex and the ratchet floor (checks=70) stays a floor.
gate_marker_re nav_runtime_probe "$OUT/nav_runtime_probe.log" \
  "NAV_RUNTIME_PROBE checks=[0-9]+ fails=0" \
  "$ROOT/build/qa/nav_runtime_probe.sh"

gate_marker probe_niagara "$OUT/probe_niagara.log" "NIAGARA_PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_niagara.gd

# W9-P4 S1 shadow trace: the StateTree interpreter must run (shadow mode) and
# the probe must pass. `TAT2_STATETREE` stays `off` for the game; this single
# gate sets it explicitly to prove the shadow path still executes.
gate_marker_re probe_statetree_shadow "$OUT/probe_statetree_shadow.log" \
  '^PROBE PASS fails=0$' \
  env TAT2_STATETREE=shadow flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_statetree_shadow.gd

gate_marker probe_door_walk "$OUT/probe_door_walk.log" "DOORWALK PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_door_walk.gd

gate_marker probe_viewmodel_truth "$OUT/probe_viewmodel_truth.log" "VIEWMODEL_TRUTH PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_viewmodel_truth.gd

gate_marker probe_geometry_placement "$OUT/probe_geometry_placement.log" "GEOM_PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_geometry_placement.gd -- --load-map

# P4.2 mirror-split data test (default fast Guildhall_Geometry gate; `--full`
# is the integrator's perf-census run). It proves the bake math, the cull-front
# fast path, the authored negative partition and the exact source-count
# apportionment against the real generated payload.
gate_marker_re probe_mirror_split "$OUT/probe_mirror_split.log" \
  '^MIRROR_DATA_SUMMARY: fails=0 checks=[0-9]+ mode=geometry$' \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_mirror_split.gd

gate_marker probe_blackjack_race "$OUT/probe_blackjack_race.log" "BLACKJACK_PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_blackjack_race.gd

gate_marker probe_device_meshes "$OUT/probe_device_meshes.log" "TURRET_PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_device_meshes.gd

gate_marker probe_gc_destruction "$OUT/probe_gc_destruction.log" "GC_PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_gc_destruction.gd

# 4. Standalone W10-A2 tests.
gate_marker test_gc_break_trigger "$OUT/test_gc_break_trigger.log" "GC_TRIGGER PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_gc_break_trigger.gd

gate_marker test_w10a2_civilian "$OUT/test_w10a2_civilian.log" "W10A2_CIV_SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_w10a2_civilian.gd

gate_marker test_w10a2_guard_placement "$OUT/test_w10a2_guard_placement.log" \
  "GUARD_PLACEMENT_SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_w10a2_guard_placement.gd

gate_marker test_beam_geometry "$OUT/test_beam_geometry.log" "BEAM_GEOMETRY_SUMMARY: fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_beam_geometry.gd

# W5B/W6L roof collision policy. The probe is mode-independent BY CONSTRUCTION
# (it asserts the authored per-element hull union through AuthoredCollision, so
# the assertions are identical in both modes): this both-mode run is a policy
# replay, NOT loader-mode integration coverage. The mode integration control is
# probe_collision_authored in BOTH modes (authored: COL_MAPS PASS element
# coverage >= 0.869 / aabb: zero authored elements + COL_MAPS SKIP). Each mode
# must print its own `fails=0` summary; the marker is printed only after both
# modes pass.
qa_test_roof_collision() {
  local tmp
  tmp="$(mktemp /tmp/opencode/tat2-roof.XXXXXX)" || return 1
  printf '== mode TAT2_COLLISION=authored ==\n'
  if ! env TAT2_COLLISION=authored flock "$LOCK" tools/godot --headless --path game \
    --script res://tests/test_roof_collision.gd >"$tmp" 2>&1; then
    cat "$tmp"
    rm -f "$tmp"
    return 1
  fi
  cat "$tmp"
  if ! grep -q 'ROOF_COLLISION_SUMMARY: fails=0' "$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  printf '== mode TAT2_COLLISION=aabb ==\n'
  if ! env TAT2_COLLISION=aabb flock "$LOCK" tools/godot --headless --path game \
    --script res://tests/test_roof_collision.gd >"$tmp" 2>&1; then
    cat "$tmp"
    rm -f "$tmp"
    return 1
  fi
  cat "$tmp"
  if ! grep -q 'ROOF_COLLISION_SUMMARY: fails=0' "$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  rm -f "$tmp"
  printf 'ROOF_COLLISION_MODES PASS authored=0 aabb=0\n'
}
gate_marker test_roof_collision "$OUT/test_roof_collision.log" \
  "ROOF_COLLISION_MODES PASS authored=0 aabb=0" \
  qa_test_roof_collision

# 5. Leak probe. The correct path is res://probe_leak.gd (not tests/), and the
#    7 teardown texture-RID warnings are silenced by TAT2_NO_DEN_PROBE=1.
gate_marker probe_leak "$OUT/probe_leak.log" "PROBE start" \
  env TAT2_NO_DEN_PROBE=1 flock "$LOCK" tools/godot --headless --path game \
  --script res://probe_leak.gd
gate_no_leaks probe_leak "$OUT/probe_leak.log"

# 6. Full E2E (all tiers, a2 included) and the standalone a2 tier.
# e2e 311/311: +1 vs the Wave-1 310 is the new T2-04-C-suffix negative
# (audit-path beam-predicate assert, issue #70 R1). A raised count from new
# coverage, never a lowered floor. The regex also accepts passed=310
# total=311 for the one documented T1-22-E skip (#349 T9); gate_ratchet.json's
# floor stays 311. Marker-gated acceptance (round-2 policy, round-3 shared helper with
# the scanner): a 310 summary passes this gate only with the
# `SKIP: [T1-22-E]` marker line in the same log — see the check after the
# gate. The ratchet checker enforces the same rule (e2e
# `skip_marker_exception`), so the committed evidence floor is unchanged
# (owner-machine logs are 311/311).
gate_marker_re e2e "$OUT/e2e.log" "SUMMARY: fails=0 passed=(310|311) total=311" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/e2e/run_e2e_tests.gd
if e2e_310_unproven "$OUT/e2e.log"; then
  _fail_gate e2e "$OUT/e2e.log" "passed=310 total=311 without the $E2E_SKIP_MARKER marker; an unmarked skip cannot prove the gate" 4
fi

gate_marker_re e2e_a2 "$OUT/e2e_a2.log" "SUMMARY: fails=0 passed=22 total=22" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/e2e/run_e2e_tests.gd -- --tier=a2

#    p2 is authored-data parity: the W10-P2 data wave promoted the two pants
#    expectations to hard checks, so there is no recorded expected failure and
#    no recorded delta. The gate is `unexpected_fail=0` on all 14 checks.
gate_marker e2e_p2 "$OUT/e2e_p2.log" \
  "P2_SUMMARY: expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/e2e/run_e2e_tests.gd -- --tier=p2

# Engine-error scan over the three big Godot logs. `build/qa/e2e_errscan.sh`
# pins an explicit allowlist with per-message maxima and per-log ceilings
# (e2e 26 / e2e_a2 2 / run_tests 14; minima 24 / 0 / 5 — 2026-12-11
# Cycle-4 Phase D: run_tests_min 11->5, teardown classes fixed in
# Cycle-3 Wave-1; see tools/gate_ratchet.json note). Any new `ERROR:`
# message fails, and a count above a ceiling fails; a lower count (down to the
# tamper minimum) is fine.
gate_marker e2e_errscan "$OUT/e2e_errscan.log" "E2E_ERRSCAN PASS" \
  bash build/qa/e2e_errscan.sh --logdir "$OUT"

gate_marker_re parity_only "$OUT/parity_only.log" \
  "PARITY_ONLY_SUMMARY: fails=0 passed=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_parity_only.gd

# 7. W10-P2/P3/P5 suites and probes.
#    Suite 119 is GREEN now (the old RED proof is retired): no invented white
#    emission, the census increments, and an authored EmissiveColor still emits.
gate_marker test_w10a2_cream "$OUT/test_w10a2_cream.log" \
  "CREAM_PROOF: GREEN passes=5 expected_fail=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_w10a2_cream.gd

gate_marker_re test_audio_control "$OUT/test_audio_control.log" \
  "AUDIO_CONTROL_SUMMARY: fails=0 checks=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_audio_control.gd

# Phase 3 §2.5.1: suites 122-124 were ratchet-pinned but invoked by no runner
# gate before Phase 3 (their logs predated the 17:06 run). Restore them here so
# every pinned value is reproduced by this runner. gate_marker greps the exact
# literal summary, so these counts are exact markers, not floors: a suite that
# adds a check must update this line (the ratchet independently treats the same
# numbers as `>=` floors).
gate_marker_re test_vo_director "$OUT/test_vo_director.log" \
  "VO_DIRECTOR_SUMMARY: fails=0 checks=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/test_vo_director.gd
gate_no_leaks test_vo_director "$OUT/test_vo_director.log"

gate_marker_re probe_auto_exposure "$OUT/probe_auto_exposure.log" \
  "AEM_PROBE: fails=0 passed=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_auto_exposure.gd

gate_marker_re probe_cubemap "$OUT/probe_cubemap.log" \
  "CUBEMAP_PROBE: fails=0 passed=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_cubemap.gd

gate_marker_re probe_p5_ui "$OUT/probe_p5_ui.log" "P5_UI PASS checks=[0-9]+" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_p5_ui.gd

# U-2: the P5 capture filter is fail-closed (unknown shot exits 2 before the
# mission load); headless only, no render. The script starts Godot itself, so
# the outer lock is held for its duration.
gate_marker_re test_capture_p5_filter "$OUT/test_capture_p5_filter.log" \
  "CAPTURE_P5_FILTER_TEST PASS checks=[0-9]+" \
  flock "$LOCK" "$ROOT/build/qa/test_capture_p5_ui_filter.sh"

gate_marker_re probe_den_spawn "$OUT/probe_den_spawn.log" "DEN_SPAWN PASS checks=[0-9]+ fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_den_spawn.gd

# W9-P2 B3 / Phase 3C: Den telescope ponder is camera-only (never writes the
# player), the scope gates gameplay input, and the west-window escape is
# contained, with the blocker as defense in depth. Phase 3C added the real-key
# [F] PONDER/[F] EXIT block, so the probe count grew 34 -> 44.
gate_marker_re probe_den_window "$OUT/probe_den_window.log" \
  '^DEN_WINDOW PASS checks=[0-9]+$' \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_den_window.gd

# Phase 3C C4-08/L4-08: route NPC population re-measure. The probe moves
# nothing; it records the live 4 guards + 3 civilians, the spawn distance as a
# diagnostic, and each NPC beat against its authored anchor (Lounge C_20,
# portico C_80, terrace C_90). That is what makes S22/S23 reachable and
# records the S19/S20 selection gap in the driver and the 120-row scorer.
gate_marker_re probe_route_npcs "$OUT/probe_route_npcs.log" \
  "ROUTE_NPC PASS checks=[0-9]+ fails=0" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_route_npcs.gd

# W12: Den/guard runtime-script leak (#4) and scene-variant override mapping (#11).
gate_marker probe_den_script_leak "$OUT/probe_den_script_leak.log" \
  "DEN_SCRIPT_LEAK PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_den_script_leak.gd

gate_marker probe_scene_variant_overrides "$OUT/probe_scene_variant_overrides.log" \
  "SV_OVERRIDES PROBE PASS" \
  flock "$LOCK" tools/godot --headless --path game \
  --script res://tests/probe_scene_variant_overrides.gd

# 8. Port capture harness (headless, no GPU): the wrapper takes the lock itself
#    and writes its dry-run/self-test evidence under $OUT via P0B_EVIDENCE_DIR.
gate_marker p0b_capture_dry_run "$OUT/p0b_capture_dry_run.log" \
  "P0B_DRY_RUN" \
  "$ROOT/build/qa/p0b_capture.sh" --dry-run

gate_marker_re p0b_capture_self_test "$OUT/p0b_capture_self_test.log" \
  "P0B_SELFTEST PASS checks=[0-9]+ fails=0" \
  "$ROOT/build/qa/p0b_capture.sh" --self-test

gate_marker p0b_manifest_validate "$OUT/p0b_manifest_validate.log" \
  "P0B_MANIFEST_OK" \
  python3 build/qa/p0b_roi_stats.py --validate-manifest \
  "$OUT/dry-run/manifest.json"

#    Reference-only KF27 calibration: proves the tracked reference frame still
#    meets the same criteria the ROI scorer applies. No port image involved.
gate_marker p0b_kf27_reference "$OUT/p0b_kf27_reference.log" \
  "P0B_KF27_REF pose=upper_foyer met=9/9" \
  python3 build/qa/p0b_roi_stats.py \
  --port docs/reference/clip_1795033698901/clean/KF27_03m27s_foyer_security_beam.jpg \
  --pose upper_foyer --reference-only

#    Route-runner self-test (Phase 0a, headless, no GPU): both QA wrappers must
#    parse, then the staged-route table/schema/audio self-test must pass 62/62.
#    The wrapper writes its evidence under $OUT, so a FINAL run does not rewrite
#    the committed Phase 0a log under docs/reports/logs/p0b-route/.
qa_route_self_test() {
  printf 'bash -n build/qa/route_driver.sh\n'
  bash -n "$ROOT/build/qa/route_driver.sh" || return $?
  printf 'bash -n build/qa/p0b_route.sh\n'
  bash -n "$ROOT/build/qa/p0b_route.sh" || return $?
  printf 'bash -n build/qa/p0b_live_capture.sh\n'
  bash -n "$ROOT/build/qa/p0b_live_capture.sh" || return $?
  # #135 wrapper misc: the remaining QA wrappers must also parse. The three
  # below take no Godot/process action in the exercised paths (session_stop
  # is operator-only with no in-tree callers, so it is parse- plus
  # pattern-checked here and never executed by this self-test).
  printf 'bash -n build/qa/session_stop.sh\n'
  bash -n "$ROOT/build/qa/session_stop.sh" || return $?
  printf 'bash -n build/qa/mirror_probe.sh\n'
  bash -n "$ROOT/build/qa/mirror_probe.sh" || return $?
  printf 'bash -n build/qa/nav_runtime_probe.sh\n'
  bash -n "$ROOT/build/qa/nav_runtime_probe.sh" || return $?
  # #135 mirror TAG: the wrapper adopts the fleet `_safe_component` case, so
  # the all-dot, leading-dash and multi-line forms exit 2 BEFORE mkdir or
  # Godot (validation precedes both in mirror_probe.sh).
  printf 'mirror_probe.sh refuses a ".." --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/mirror_probe.sh" --selftest --tag=.. >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: mirror '..' --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'mirror_probe.sh refuses an all-dot --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/mirror_probe.sh" --selftest --tag=... >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: mirror all-dot --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'mirror_probe.sh refuses a leading-dash --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/mirror_probe.sh" --selftest --tag=-capture >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: mirror leading-dash --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'mirror_probe.sh refuses a multi-line --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/mirror_probe.sh" --selftest --tag=$'safe\ntrue' >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: mirror multi-line --tag was not refused with exit 2" >&2
    return 1
  }
  # #135 Steam fetch pin: the UpToDateCheck curl that drives the
  # ok/blocker verdict must stay https-only (fleet: fetch_vgmstream.sh).
  printf 'p0b_live_capture.sh pins the Steam fetch to https\n'
  grep -q -- "--proto '=https'" "$ROOT/build/qa/p0b_live_capture.sh" ||
    {
      echo "FAIL: Steam UpToDateCheck curl lost --proto '=https'" >&2
      return 1
    }
  # #135 session_stop: PID signals only, never a process-group kill; the
  # bracket pgrep form keeps the pgrep itself out of the match set.
  printf 'session_stop.sh signals PIDs, never a process group\n'
  ! grep -q -- 'kill -\(TERM\|KILL\) -"' "$ROOT/build/qa/session_stop.sh" ||
    {
      echo "FAIL: session_stop.sh still contains a killpg form" >&2
      return 1
    }
  grep -q -- "pgrep -f '\[g\]odot-bin --path game'" "$ROOT/build/qa/session_stop.sh" ||
    {
      echo "FAIL: session_stop.sh lost the bracket pgrep form" >&2
      return 1
    }
  # #135 nav env: the missing-assets control derives its directory from the
  # nav tree under test and restores the caller value, never mutating the
  # operator environment to a fixed path.
  printf 'nav_runtime_probe.gd scopes the missing-assets dir to the test\n'
  ! grep -q -- 'nav-runtime-probe-empty' "$ROOT/build/qa/nav_runtime_probe.gd" ||
    {
      echo "FAIL: nav probe still sets a fixed operator path" >&2
      return 1
    }
  grep -q -- '__tat2_probe_missing__' "$ROOT/build/qa/nav_runtime_probe.gd" ||
    {
      echo "FAIL: nav probe lost the test-owned missing dir" >&2
      return 1
    }
  # SEC-01/02/03: a malicious `--tag` must be refused with exit 2 BEFORE the
  # wrapper touches flock or Godot. The old line-anchored grep accepted the
  # first line of "safe\ntrue" and the "."/".." traversal forms. Both fail
  # closed in the wrapper's `case`, so no Godot process is launched.
  printf 'route_driver.sh refuses a multi-line --tag (exit 2, no flock)\n'
  "$ROOT/build/qa/route_driver.sh" --tag=$'safe\ntrue' >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: multi-line --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'route_driver.sh refuses a ".." --tag (exit 2, no flock)\n'
  "$ROOT/build/qa/route_driver.sh" --tag=.. >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: '..' --tag was not refused with exit 2" >&2
    return 1
  }
  # SEC-02 (round 2): the staged-route wrapper must refuse the same tag values
  # and an injected --seed before mkdir/flock/Godot.
  printf 'p0b_route.sh refuses a multi-line --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/p0b_route.sh" --dry-run --tag=$'safe\ntrue' >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: p0b multi-line --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'p0b_route.sh refuses a ".." --tag (exit 2, no Godot)\n'
  "$ROOT/build/qa/p0b_route.sh" --dry-run --tag=.. >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: p0b '..' --tag was not refused with exit 2" >&2
    return 1
  }
  printf 'p0b_route.sh refuses an injected --seed (exit 2, no Godot)\n'
  "$ROOT/build/qa/p0b_route.sh" --dry-run --seed='1; echo X' >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: injected --seed was not refused with exit 2" >&2
    return 1
  }
  # SEC round 5 (#43): the navmesh wrapper must reject an escaping or
  # shell-metacharacter caller path before any extractor/flock/Godot.
  printf 'navmesh_spike.sh refuses an escaping TAT2_NAV_JSON (exit 2)\n'
  TAT2_NAV_JSON="$ROOT/../escape/nav.json" "$ROOT/build/qa/navmesh_spike.sh" >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: escaping TAT2_NAV_JSON was not refused with exit 2" >&2
    return 1
  }
  printf 'navmesh_spike.sh refuses a shell-metacharacter TAT2_NAV_JSON (exit 2)\n'
  TAT2_NAV_JSON="/tmp/opencode/x'; echo PWNED; #" "$ROOT/build/qa/navmesh_spike.sh" >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: metacharacter TAT2_NAV_JSON was not refused with exit 2" >&2
    return 1
  }
  # SEC round 4 (#29 Low: P0B_ROUTE_EVIDENCE_DIR was an unvalidated write
  # root): an escaping override must exit 2 before any mkdir/flock/Godot.
  printf 'p0b_route.sh refuses an escaping P0B_ROUTE_EVIDENCE_DIR (exit 2, no Godot)\n'
  P0B_ROUTE_EVIDENCE_DIR="$ROOT/../escape" "$ROOT/build/qa/p0b_route.sh" --dry-run --tag=negctl >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: escaping P0B_ROUTE_EVIDENCE_DIR was not refused with exit 2" >&2
    return 1
  }
  # SEC round 4 (#29 Low: p0b_route.sh had no positive control, only the
  # route_driver.sh one below): a normal --dry-run --tag must pass validation
  # and reach the flock/Godot stage. A `flock` stub on PATH stands in for the
  # launch so the check stays cheap; the stub marks that it ran. The run
  # writes to a temp evidence root under $ROOT (never the tracked dry-run
  # log), and the tracked log hash is asserted unchanged before/after.
  printf 'p0b_route.sh accepts a normal --tag (reaches the flock stage)\n'
  P0B_STUB="$(mktemp -d "${TMPDIR:-/tmp}/tat2-p0b-stub.XXXXXX")" || return 1
  P0B_EVROOT="$(mktemp -d "$ROOT/build/qa/p0b_route_selftest.XXXXXX")" || {
    rm -rf "$P0B_STUB"
    return 1
  }
  {
    printf '#!/usr/bin/env bash\n'
    printf ': >%q\n' "$P0B_STUB/reached"
    printf 'exit 0\n'
  } >"$P0B_STUB/flock"
  chmod +x "$P0B_STUB/flock"
  P0B_TRACKED_LOG="$ROOT/docs/reports/logs/p0b-route/dry-run/dry-run.log"
  p0b_tracked_before="$(sha256sum "$P0B_TRACKED_LOG" | awk '{print $1}')" || {
    rm -rf "$P0B_STUB" "$P0B_EVROOT"
    echo "FAIL: tracked p0b-route dry-run.log missing before the control" >&2
    return 1
  }
  PATH="$P0B_STUB:$PATH" P0B_ROUTE_EVIDENCE_DIR="$P0B_EVROOT" \
    "$ROOT/build/qa/p0b_route.sh" --dry-run --tag=posctl >/dev/null 2>&1
  p0b_pos_rc=$?
  p0b_tracked_after="$(sha256sum "$P0B_TRACKED_LOG" | awk '{print $1}')"
  if [ "$p0b_pos_rc" -ne 0 ] || [ ! -f "$P0B_STUB/reached" ]; then
    rm -rf "$P0B_STUB" "$P0B_EVROOT"
    echo "FAIL: p0b normal --tag did not reach the flock stage (exit $p0b_pos_rc)" >&2
    return 1
  fi
  if [ "$p0b_tracked_before" != "$p0b_tracked_after" ]; then
    rm -rf "$P0B_STUB" "$P0B_EVROOT"
    echo "FAIL: positive control changed the tracked dry-run.log ($p0b_tracked_before -> $p0b_tracked_after)" >&2
    return 1
  fi
  printf 'tracked p0b-route dry-run.log sha256 unchanged (%s)\n' "$p0b_tracked_after"
  rm -rf "$P0B_STUB" "$P0B_EVROOT"
  # SEC round 3: `--out` used to be interpolated into a `flock -c` shell
  # string, so a quote / `$()` / backtick / newline injected a command. The
  # wrapper now validates the realpath against a path-character allowlist and
  # invokes flock by argv. Every injection form must exit 2 before flock/Godot
  # and must not create the PWNED marker the payload would echo.
  printf 'route_driver.sh refuses injected --out forms (exit 2, no PWNED)\n'
  OUT_STUB="$(mktemp -d "${TMPDIR:-/tmp}/tat2-route-outstub.XXXXXX")" || return 1
  {
    printf '#!/usr/bin/env bash\n'
    printf ': >%q\n' "$OUT_STUB/reached"
    printf 'exit 0\n'
  } >"$OUT_STUB/flock"
  chmod +x "$OUT_STUB/flock"
  for out_bad in \
    'build/qa/x"; echo PWNED; "' \
    'build/qa/$(id)' \
    'build/qa/`id`' \
    $'build/qa/x\necho PWNED'; do
    rm -f "$OUT_STUB/reached" "$ROOT/PWNED"
    PATH="$OUT_STUB:$PATH" "$ROOT/build/qa/route_driver.sh" --tag=out_neg --out="$out_bad" >/dev/null 2>&1
    out_rc=$?
    if [ "$out_rc" -ne 2 ] || [ -e "$OUT_STUB/reached" ] || [ -e "$ROOT/PWNED" ]; then
      rm -rf "$OUT_STUB"
      echo "FAIL: injected --out was not refused cleanly (rc=$out_rc value=$out_bad)" >&2
      return 1
    fi
  done
  rm -rf "$OUT_STUB"
  # GAMMA-SEC-09: CAPDIR reaches the generated capture-cmd text (`OUT=...`)
  # that the owner evaluates, so an injection must exit 2 and leave no marker.
  # Both the $P0B_CAPDIR env path (capture-cmd) and the --capdir flag path
  # (verify) are exercised.
  printf 'p0b_live_capture.sh refuses an injected CAPDIR (exit 2, no PWNED)\n'
  rm -f "$ROOT/PWNED" /tmp/opencode/gamma75-capdir-PWNED
  P0B_CAPDIR='/tmp/opencode/x"; echo PWNED; "' "$ROOT/build/qa/p0b_live_capture.sh" capture-cmd >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: injected P0B_CAPDIR was not refused with exit 2" >&2
    return 1
  }
  [ ! -e "$ROOT/PWNED" ] || {
    echo "FAIL: injected P0B_CAPDIR created $ROOT/PWNED" >&2
    return 1
  }
  "$ROOT/build/qa/p0b_live_capture.sh" verify --capdir '";touch /tmp/opencode/gamma75-capdir-PWNED;#' >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: injected --capdir was not refused with exit 2" >&2
    return 1
  }
  [ ! -e /tmp/opencode/gamma75-capdir-PWNED ] || {
    echo "FAIL: injected --capdir created a marker" >&2
    rm -f /tmp/opencode/gamma75-capdir-PWNED
    return 1
  }
  printf 'p0b_live_capture.sh accepts a normal CAPDIR (exact OUT round-trip)\n'
  _cap_out="$(P0B_CAPDIR=/tmp/opencode/cap-selftest "$ROOT/build/qa/p0b_live_capture.sh" capture-cmd 2>/dev/null | grep -E '^OUT=')"
  [ "$_cap_out" = "OUT=/tmp/opencode/cap-selftest" ] || {
    echo "FAIL: normal CAPDIR did not round-trip (got: $_cap_out)" >&2
    return 1
  }
  printf '%s\n' "$_cap_out" | bash -n || {
    echo "FAIL: OUT line failed bash -n" >&2
    return 1
  }
  # GAMMA-SEC-08: P0B_PREFIX reaches `rm -rf` in copy. A lexical
  # `/tmp/opencode/../victim` traversal must exit 2 with the canary intact
  # and no outside pfx; empty, dot and empty-component forms must also exit 2.
  # A normal prefix passes validation (copy then fails at the missing Steam
  # prefix with exit 1, not 2), proving the positive is not over-blocked.
  printf 'p0b_live_capture.sh refuses a traversing P0B_PREFIX (exit 2, canary preserved)\n'
  _canary_dir="$(mktemp -d /tmp/gamma75-prefix-canary.XXXXXX)" || return 1
  printf 'ORIGINAL\n' >"$_canary_dir/CANARY"
  _canary_base="$(basename "$_canary_dir")"
  P0B_PREFIX="/tmp/opencode/../$_canary_base" "$ROOT/build/qa/p0b_live_capture.sh" copy --force >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: traversing P0B_PREFIX was not refused with exit 2" >&2
    rm -rf "$_canary_dir"
    return 1
  }
  [ "$(cat "$_canary_dir/CANARY")" = "ORIGINAL" ] || {
    echo "FAIL: traversing P0B_PREFIX damaged the canary" >&2
    rm -rf "$_canary_dir"
    return 1
  }
  [ ! -e "/tmp/$_canary_base/pfx" ] && [ ! -e "$_canary_dir/pfx" ] || {
    echo "FAIL: traversing P0B_PREFIX created an outside pfx" >&2
    rm -rf "$_canary_dir" "/tmp/$_canary_base/pfx"
    return 1
  }
  rm -rf "$_canary_dir"
  P0B_PREFIX='' "$ROOT/build/qa/p0b_live_capture.sh" copy --force >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: empty P0B_PREFIX was not refused with exit 2" >&2
    return 1
  }
  P0B_PREFIX='/tmp/opencode/a//b' "$ROOT/build/qa/p0b_live_capture.sh" copy --force >/dev/null 2>&1
  [ $? -eq 2 ] || {
    echo "FAIL: empty-component P0B_PREFIX was not refused with exit 2" >&2
    return 1
  }
  printf 'p0b_live_capture.sh accepts a normal P0B_PREFIX (validation passes)\n'
  rm -rf /tmp/opencode/ok-prefix
  _ok_base="$(mktemp -d /tmp/opencode/ok-prefix.XXXXXX)" || return 1
  P0B_PREFIX="$_ok_base/ok-prefix" "$ROOT/build/qa/p0b_live_capture.sh" copy >/dev/null 2>&1
  _ok_rc=$?
  rm -rf "$_ok_base" /tmp/opencode/ok-prefix
  [ "$_ok_rc" -ne 2 ] || {
    echo "FAIL: normal P0B_PREFIX was refused with exit 2" >&2
    return 1
  }
  # Positive control: a normal tag must pass validation and reach the Godot
  # stage. A `flock` stub on PATH stands in for the Godot launch so the
  # self-test stays cheap; the stub marks that it ran. A tag-validation abort
  # would exit 2 before the stub. The control writes to an ignored
  # `build/qa/route_selftest.*` evidence root via `--out`, never to the tracked
  # den_telescope evidence, and asserts that tracked driver.log hash is
  # unchanged before/after (the round-2 falsifier found the old control
  # truncated it with the driver's `tee`).
  printf 'route_driver.sh accepts a normal --tag (reaches the Godot stage)\n'
  STUB_DIR="$(mktemp -d "${TMPDIR:-/tmp}/tat2-route-selftest.XXXXXX")" || return 1
  SELFTEST_ROOT="$(mktemp -d "$ROOT/build/qa/route_selftest.XXXXXX")" || {
    rm -rf "$STUB_DIR"
    return 1
  }
  STUB_REACHED="$STUB_DIR/reached"
  TRACKED_DRIVER_LOG="$ROOT/docs/reports/logs/p0b-route-driver/den_telescope/driver.log"
  tracked_before="$(sha256sum "$TRACKED_DRIVER_LOG" | awk '{print $1}')" || {
    rm -rf "$STUB_DIR" "$SELFTEST_ROOT"
    echo "FAIL: tracked den_telescope/driver.log missing before the control" >&2
    return 1
  }
  {
    printf '#!/usr/bin/env bash\n'
    printf ': >%q\n' "$STUB_REACHED"
    printf 'exit 0\n'
  } >"$STUB_DIR/flock"
  chmod +x "$STUB_DIR/flock"
  PATH="$STUB_DIR:$PATH" "$ROOT/build/qa/route_driver.sh" --tag=den_telescope \
    --out="$SELFTEST_ROOT/evidence" >/dev/null 2>&1
  positive_rc=$?
  tracked_after="$(sha256sum "$TRACKED_DRIVER_LOG" | awk '{print $1}')"
  if [ "$positive_rc" -ne 0 ] || [ ! -f "$STUB_REACHED" ]; then
    rm -rf "$STUB_DIR" "$SELFTEST_ROOT"
    echo "FAIL: normal --tag did not reach the Godot stage (exit $positive_rc)" >&2
    return 1
  fi
  if [ ! -f "$SELFTEST_ROOT/evidence/den_telescope/driver.log" ]; then
    rm -rf "$STUB_DIR" "$SELFTEST_ROOT"
    echo "FAIL: --out control wrote no den_telescope/driver.log under $SELFTEST_ROOT" >&2
    return 1
  fi
  if [ "$tracked_before" != "$tracked_after" ]; then
    rm -rf "$STUB_DIR" "$SELFTEST_ROOT"
    echo "FAIL: positive control changed the tracked den_telescope/driver.log ($tracked_before -> $tracked_after)" >&2
    return 1
  fi
  printf 'tracked den_telescope/driver.log sha256 unchanged (%s)\n' "$tracked_after"
  rm -rf "$STUB_DIR" "$SELFTEST_ROOT"
  P0B_ROUTE_EVIDENCE_DIR="$OUT" "$ROOT/build/qa/p0b_route.sh" --self-test
}
gate_marker_re p0b_route_self_test "$OUT/p0b_route_self_test.log" \
  "P0B_ROUTE_SELFTEST PASS checks=[0-9]+ fails=0" \
  qa_route_self_test

# 9. Runtime smoke: NO outer flock — the script takes the lock itself and
#    expects the inner `timeout` kill (exit 124), then scans the log.
gate runtime_smoke "$OUT/runtime_smoke.log" \
  "$ROOT/build/qa/runtime_smoke.sh" 90

SMOKE_GODOT_LOG="$(awk '/^log: /{p=$2} END{print p}' "$OUT/runtime_smoke.log")"
if [ -z "$SMOKE_GODOT_LOG" ] || [ ! -f "$SMOKE_GODOT_LOG" ]; then
  say "FINAL_GATES FAIL gate=runtime_smoke no Godot log path in runtime_smoke.log"
  exit 3
fi
cp -- "$SMOKE_GODOT_LOG" "$OUT/runtime_smoke_godot.log"
if ! grep -q 'RUNTIME_SMOKE_SCAN PASS exit=124 ' "$OUT/runtime_smoke.log"; then
  say "FINAL_GATES FAIL gate=runtime_smoke scan did not report PASS exit=124"
  tail -5 "$OUT/runtime_smoke.log" | tee -a "$MASTER"
  exit 3
fi
say "FINAL_SMOKE_GODOT_LOG $OUT/runtime_smoke_godot.log (from $SMOKE_GODOT_LOG)"

gate_marker runtime_smoke_scan "$OUT/runtime_smoke_scan.log" \
  "RUNTIME_SMOKE_SCAN_TEST PASS" \
  "$ROOT/build/qa/test_runtime_smoke_scan.sh"

# 10. Producer/unit tests (stdlib + one headless-free parser fixture). This
#     was outside the runner before Phase 1/2; `test-producers` covers every
#     tools/test_*.py (stealthball array 22, ui pixel stats 15) and the separate
#     build/qa/test_parse_nav.py is the 7-case nav merge/area fixture.
#     W2-A adds build/qa/test_e2e_errscan_min_tamper.sh,
#     build/qa/test_check_nav_census.py and build/qa/test_analyze_counts.py.
qa_producer_tests() {
  # The manifest-audit negative-control fixture expects NO .usmap in the
  # checkout; make audit (a later gate) requires the real one. Hide and restore
  # the ignored path inside a subshell trap so the same checkout can do both.
  (
    local usmap="$ROOT/tools/ue4ss/output"
    local hidden=""
    if [ -e "$usmap" ] || [ -L "$usmap" ]; then
      hidden="${usmap}.producer-hidden.$$"
      mv -- "$usmap" "$hidden" || exit 2
      trap 'mv -- "$hidden" "$usmap"' EXIT
    fi
    make test-producers
  ) || return $?
  python3 "$ROOT/build/qa/test_parse_nav.py" || return $?
  "$ROOT/build/qa/test_fetch_vgmstream.sh" || return $?
  printf 'PRODUCER_TESTS PASS\n'
}
gate_marker producer_tests "$OUT/producer_tests.log" "PRODUCER_TESTS PASS" \
  qa_producer_tests

# W2-A gate-honesty regression tests (CPU-only): errscan tamper minimum,
# nav census baseline drift, delta-fidelity headline parsing.
gate_marker test_e2e_errscan_min_tamper "$OUT/test_e2e_errscan_min_tamper.log" \
  "E2E_ERRSCAN_MIN_TAMPER_TEST PASS" \
  "$ROOT/build/qa/test_e2e_errscan_min_tamper.sh"

gate_marker test_check_nav_census "$OUT/test_check_nav_census.log" \
  "CHECK_NAV_CENSUS_TEST PASS" \
  python3 "$ROOT/build/qa/test_check_nav_census.py"

gate_marker test_analyze_counts "$OUT/test_analyze_counts.log" \
  "ANALYZE_COUNTS_TEST PASS" \
  python3 "$ROOT/build/qa/test_analyze_counts.py"

# 11. Static audit family. `make audit` includes texture-cap-check, string-audit
#     and check-greps; the separate runs below own their ratchet evidence logs.
gate string_audit "$OUT/string_audit.log" make string-audit
qa_export_preset_guard() {
  flock "$LOCK" "$ROOT/tools/godot" --headless --path "$ROOT/game" \
    --script "$ROOT/build/qa/check_export_presets.gd" || return $?
  flock "$LOCK" "$ROOT/tools/godot" --headless --path "$ROOT/game" \
    --script "$ROOT/build/qa/check_export_presets.gd" -- --selftest
}

qa_s12_spawn_ab() {
  flock "$LOCK" "$ROOT/tools/godot" --headless --path "$ROOT/game" \
    --script res://tests/probe_s12_spawn_ab.gd -- --spawn=area7 --floor-grid
}

gate_marker_re export_preset_guard "$OUT/export_preset_guard.log" \
  "EXPORT_PRESET_GUARD SELFTEST PASS checks=[0-9]+ fails=0" \
  qa_export_preset_guard

gate_marker_re probe_s12_spawn_ab "$OUT/probe_s12_spawn_ab.log" \
  "S12_OVERRIDE_MATRIX PASS checks=[0-9]+ fails=0" \
  qa_s12_spawn_ab

gate_marker literal_greps "$OUT/literal_greps.log" "LITERAL_GREPS PASS" make check-greps
gate audit "$OUT/audit.log" make audit
gate texture_cap "$OUT/texture_cap.log" make texture-cap-check
gate perf_guard_contract "$OUT/perf_guard_contract.log" build/qa/test_perf_guard.sh
# SEC-07: `make gate-ratchet` writes the in-run log; the canary-gated poststamp
# wrapper then regenerates the static `gate_ratchet_poststamp.log` under $OUT so
# the artifact is bound to THIS run rather than hand-placed. This stays inside
# the one `gate_ratchet` gate, so the gate count remains 59.
qa_gate_ratchet() {
  bash "$ROOT/build/qa/poststamp_gate_ratchet.sh" "$OUT/gate_ratchet_poststamp.log" || return $?
  python3 -m py_compile "$ROOT"/tools/*.py || return $?
  python3 "$ROOT/tools/check_content_overrides.py" --table-only || return $?
  python3 "$ROOT/tools/check_gate_ratchet.py" --require-logs || return $?
}
gate gate_ratchet "$OUT/gate_ratchet.log" qa_gate_ratchet

if [ "$GATE_COUNT" -ne "$EXPECTED_GATES" ]; then
  say "FINAL_GATES FAIL gate_count=$GATE_COUNT expected=$EXPECTED_GATES (a gate was skipped, duplicated or not executed)"
  exit 6
fi

say "FINAL_GATES PASS head=$HEAD_SHA gates=$GATE_COUNT"
say "FINAL_GATES evidence=$OUT summary=$SUMMARY"
exit 0
