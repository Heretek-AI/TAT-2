#!/usr/bin/env bash
# W2-A regression: the errscan tamper minimum must not be a one-line 0.
# A gutted log (zero ERROR: lines) must still fail because the minimum is
# derived from a tracked baseline and floored at the measured value.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
SCAN="$HERE/e2e_errscan.sh"
TMP="$(mktemp -d -t tat2-errscan-min-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
FAILS=0
CHECKS=0
ok() { CHECKS=$((CHECKS + 1)); }
fail() {
  CHECKS=$((CHECKS + 1))
  FAILS=$((FAILS + 1))
  echo "FAIL: $*" >&2
}

# Build a gutted-but-complete log set (zero ERROR: lines).
mkdir -p "$TMP/logs"
printf 'SUMMARY: fails=0\nFINISHED: x\nEXIT: 0\n' >"$TMP/logs/run_tests.log"
printf 'SUMMARY: fails=0 passed=311 total=311\nFINISHED: x\nEXIT: 0\n' >"$TMP/logs/e2e.log"
printf 'SUMMARY: fails=0 passed=22 total=22\nFINISHED: x\nEXIT: 0\n' >"$TMP/logs/e2e_a2.log"

# Tampered baseline with minima forced to 0 (the exact sabotage).
echo '{"run_tests":0,"e2e":0,"e2e_a2":0}' >"$TMP/min0.json"

# The sabotage must FAIL (floor prevents accepting a gutted log).
if "$SCAN" --logdir "$TMP/logs" --minima "$TMP/min0.json" >/dev/null 2>&1; then
  fail "min->0 sabotage was accepted"
else
  ok
  echo "PASS sabotage_min_zero_rejected"
fi

# A baseline that merely omits the file (fallback) still floors correctly: run
# with no minima arg but ratchet present uses 5 floor; here ratchet absent so
# errscan_minima.json floors apply. Force fallback by pointing MINIMA at a
# missing path -> fail closed.
if "$SCAN" --logdir "$TMP/logs" --minima "$TMP/does-not-exist.json" >/dev/null 2>&1; then
  fail "missing minima accepted"
else
  ok
  echo "PASS missing_minima_fail_closed"
fi

# Normal run on local logs when all 3 exist; otherwise validate synthetic valid logs (CI/logless mode).
if [ -f "$ROOT/docs/reports/logs/final/run_tests.log" ] &&
  [ -f "$ROOT/docs/reports/logs/final/e2e.log" ] &&
  [ -f "$ROOT/docs/reports/logs/final/e2e_a2.log" ]; then
  if "$SCAN" --logdir "$ROOT/docs/reports/logs/final" >/dev/null 2>&1; then
    ok
    echo "PASS normal_run"
  else
    fail "normal run failed"
  fi
else
  mkdir -p "$TMP/valid_logs"
  {
    for _ in $(seq 1 5); do
      printf 'ERROR: [save_system] save at user://corrupt.json is unusable (bad); preserved as user://corrupt.json.corrupt-1. Defaults are live for this boot and will not be written.\n'
    done
    printf 'SUMMARY: fails=0\nFINISHED: x\nEXIT: 0\n'
  } >"$TMP/valid_logs/run_tests.log"
  # M12 (2026-12-07): material-null class measured 0 after the #385 guards;
  # valid synthetic e2e log is 24 errors (13 lambda + 10 inside-tree + 1 RID).
  {
    for _ in $(seq 1 13); do
      printf 'ERROR: Lambda capture at index 0 was freed. Passed "null" instead.\n'
    done
    for _ in $(seq 1 10); do
      printf 'ERROR: Condition "!is_inside_tree()" is true. Returning: Transform3D()\n'
    done
    printf "ERROR: 1 RID allocations of type 'N17RendererSceneCull8InstanceE' were leaked at exit.\n"
    printf 'SUMMARY: fails=0 passed=311 total=311\nFINISHED: x\nEXIT: 0\n'
  } >"$TMP/valid_logs/e2e.log"
  printf 'SUMMARY: fails=0 passed=22 total=22\nFINISHED: x\nEXIT: 0\n' >"$TMP/valid_logs/e2e_a2.log"
  if "$SCAN" --logdir "$TMP/valid_logs" >/dev/null 2>&1; then
    ok
    echo "PASS normal_run_synthetic"
  else
    fail "synthetic normal run failed"
  fi
fi

# #349 T9 + round-2 marker-gated acceptance: a 310-passed/311-total summary (one
# documented T1-22-E skip) passes only with the `SKIP: [T1-22-E]` marker line
# in the same log; the same summary without the marker is rejected, while
# truncated logs (missing SUMMARY or missing FINISHED/EXIT footer) still fail.
SRC_LOGS=""
if [ -d "$TMP/valid_logs" ]; then
  SRC_LOGS="$TMP/valid_logs"
elif [ -f "$ROOT/docs/reports/logs/final/e2e.log" ]; then
  SRC_LOGS="$ROOT/docs/reports/logs/final"
fi
if [ -n "$SRC_LOGS" ]; then
  mkdir -p "$TMP/nomarker_logs"
  cp "$SRC_LOGS/e2e.log" "$SRC_LOGS/e2e_a2.log" "$SRC_LOGS/run_tests.log" "$TMP/nomarker_logs/"
  sed 's/passed=311 total=311/passed=310 total=311/' "$TMP/nomarker_logs/e2e.log" | grep -v 'SKIP: \[T1-22-E\]' >"$TMP/nomarker_logs/e2e.tmp" || true
  mv "$TMP/nomarker_logs/e2e.tmp" "$TMP/nomarker_logs/e2e.log"
  if "$SCAN" --logdir "$TMP/nomarker_logs" >/dev/null 2>&1; then
    fail "unmarked 310-skip summary was accepted"
  else
    ok
    echo "PASS skip_310_unmarked_rejected"
  fi

  mkdir -p "$TMP/marker_logs"
  cp "$TMP/nomarker_logs/e2e.log" "$SRC_LOGS/e2e_a2.log" "$SRC_LOGS/run_tests.log" "$TMP/marker_logs/"
  printf '%s\n' "SKIP: [T1-22-E] Steam screenshot refs absent/unresolved at /tmp/opencode/no-steam-refs (refs=0, want >=56); TAT2_STEAM_SCREENSHOTS override respected; tracked harness present=True" >>"$TMP/marker_logs/e2e.log"
  if "$SCAN" --logdir "$TMP/marker_logs" >/dev/null 2>&1; then
    ok
    echo "PASS skip_310_marked_accepted"
  else
    fail "marker-proven 310-skip summary was rejected"
  fi

  mkdir -p "$TMP/trunc_footer_logs"
  cp "$TMP/marker_logs/e2e.log" "$SRC_LOGS/e2e_a2.log" "$SRC_LOGS/run_tests.log" "$TMP/trunc_footer_logs/"
  grep -v -e '^FINISHED:' -e '^EXIT:' "$TMP/marker_logs/e2e.log" >"$TMP/trunc_footer_logs/e2e.log"
  if "$SCAN" --logdir "$TMP/trunc_footer_logs" >/dev/null 2>&1; then
    fail "footer-truncated log was accepted"
  else
    ok
    echo "PASS truncated_footer_rejected"
  fi

  mkdir -p "$TMP/trunc_marker_logs"
  cp "$TMP/marker_logs/e2e.log" "$SRC_LOGS/e2e_a2.log" "$SRC_LOGS/run_tests.log" "$TMP/trunc_marker_logs/"
  grep -v '^SUMMARY:' "$TMP/marker_logs/e2e.log" >"$TMP/trunc_marker_logs/e2e.log"
  if "$SCAN" --logdir "$TMP/trunc_marker_logs" >/dev/null 2>&1; then
    fail "marker-truncated log was accepted"
  else
    ok
    echo "PASS truncated_marker_rejected"
  fi
else
  fail "no valid log source for 310-skip/truncation cases"
fi

# Round-3 (PR #349 Ni/Nl): the marker-gated-acceptance rule lives in ONE shared helper
# used at BOTH the scanner and the gate-marker level. Wire it first: both
# call sites must source the helper and carry no private copy of the rule.
HELPER="$HERE/e2e_310_marker.sh"
if [ -f "$HELPER" ]; then
  ok
  echo "PASS shared_helper_present"
else
  fail "shared helper $HELPER missing"
fi
for caller in "$HERE/e2e_errscan.sh" "$HERE/run_final_gates.sh"; do
  if grep -Fq -- "e2e_310_marker.sh" "$caller" && grep -Fq -- "e2e_310_unproven" "$caller"; then
    ok
    echo "PASS shared_helper_wired_$(basename "$caller" .sh)"
  else
    fail "$(basename "$caller") does not source/use the shared helper"
  fi
  if grep -Eq -- "^SKIP_MARKER=" "$caller"; then
    fail "$(basename "$caller") carries a private SKIP_MARKER copy (rule must live in the helper only)"
  else
    ok
    echo "PASS no_private_marker_$(basename "$caller" .sh)"
  fi
done
# The only private-marker definition allowed anywhere in build/qa is the
# helper's own E2E_SKIP_MARKER.
if [ "$(grep -rl -- "^SKIP_MARKER=" "$HERE"/*.sh | wc -l)" -eq 0 ] && grep -Eq -- "^[[:space:]]*E2E_SKIP_MARKER='SKIP: \[T1-22-E\]'$" "$HELPER"; then
  ok
  echo "PASS marker_defined_once_in_helper"
else
  fail "SKIP_MARKER defined outside the helper or helper constant wrong"
fi

# Gate-marker level, live: exercise the SAME predicate the run_final_gates.sh
# e2e gate calls (sourced from the shared helper, not re-implemented).
# shellcheck source=e2e_310_marker.sh disable=SC1091 # shared helper lives beside the caller; hook runs without -x
. "$HELPER"
mkdir -p "$TMP/helper_logs"
printf 'SUMMARY: fails=0 passed=310 total=311\nFINISHED: x\nEXIT: 0\n' >"$TMP/helper_logs/unmarked.log"
{
  printf 'SUMMARY: fails=0 passed=310 total=311\nFINISHED: x\nEXIT: 0\n'
  printf 'SKIP: [T1-22-E] Steam screenshot refs absent/unresolved at /tmp/opencode/no-steam-refs (refs=0, want >=56); TAT2_STEAM_SCREENSHOTS override respected; tracked harness present=True\n'
} >"$TMP/helper_logs/marked.log"
{
  printf 'SUMMARY: fails=0 passed=310 total=311\nFINISHED: x\nEXIT: 0\n'
  printf 'SKIP: [OTHER-9-Z] some unrelated skip\n'
} >"$TMP/helper_logs/wrongmarker.log"
printf 'SUMMARY: fails=0 passed=311 total=311\nFINISHED: x\nEXIT: 0\n' >"$TMP/helper_logs/plain311.log"
if e2e_310_unproven "$TMP/helper_logs/unmarked.log"; then
  ok
  echo "PASS gate_marker_unmarked_310_rejected"
else
  fail "shared predicate missed an unmarked 310 (gate-marker level)"
fi
if e2e_310_unproven "$TMP/helper_logs/marked.log"; then
  fail "shared predicate flagged a marker-proven 310 (gate-marker level)"
else
  ok
  echo "PASS gate_marker_marked_310_accepted"
fi
if e2e_310_unproven "$TMP/helper_logs/wrongmarker.log"; then
  ok
  echo "PASS gate_marker_wrong_marker_rejected"
else
  fail "shared predicate accepted a 310 with another check's marker (Ni: any-skip)"
fi
if e2e_310_unproven "$TMP/helper_logs/plain311.log"; then
  fail "shared predicate flagged a plain 311"
else
  ok
  echo "PASS gate_marker_plain_311_accepted"
fi

# Checker level, live: the ratchet checker's e2e skip_marker_exception must
# accept marked-310, reject unmarked-310 (and wrong-marker-310), require
# plain-311, and exist on the e2e spec ONLY with the 311 floor intact.
if python3 - "$ROOT" <<'PYEOF'
import json, re, sys
sys.path.insert(0, sys.argv[1] + "/tools")
import check_gate_ratchet as c
fails = []
def check(name, cond):
    print(("PASS checker_" + name) if cond else ("FAIL checker_" + name))
    if not cond:
        fails.append(name)
e2e = c.LOG_GATES["e2e"]
marked = "SUMMARY: fails=0 passed=310 total=311\nSKIP: [T1-22-E] Steam refs absent (refs=0, want >=56)\n"
unmarked = "SUMMARY: fails=0 passed=310 total=311\n"
wrong = "SUMMARY: fails=0 passed=310 total=311\nSKIP: [OTHER-9-Z] unrelated\n"
plain = "SUMMARY: fails=0 passed=311 total=311\n"
offpair = "SUMMARY: fails=0 passed=310 total=312\nSKIP: [T1-22-E] Steam refs absent (refs=0, want >=56)\n"
check("marked_310_proven", c.skip_marker_verdict(e2e, 310, 311, marked) == "proven")
check("unmarked_310_rejected", c.skip_marker_verdict(e2e, 310, 311, unmarked) == "unmarked")
check("wrong_marker_310_rejected", c.skip_marker_verdict(e2e, 310, 311, wrong) == "unmarked")
check("plain_311_normal", c.skip_marker_verdict(e2e, 311, 311, plain) is None)
check("offpair_310_312_normal", c.skip_marker_verdict(e2e, 310, 312, offpair) is None)
check("exception_e2e_only", "skip_marker_exception" in e2e
      and all("skip_marker_exception" not in s for k, s in c.LOG_GATES.items() if k != "e2e"))
check("exception_pair_exact", e2e["skip_marker_exception"]["passed"] == 310
      and e2e["skip_marker_exception"]["total"] == 311
      and e2e["skip_marker_exception"]["marker"] == "SKIP: [T1-22-E]")
ratchet = json.load(open(sys.argv[1] + "/tools/gate_ratchet.json"))
check("floor_stays_311", ratchet["gates"]["e2e"]["passed"] == 311 and ratchet["gates"]["e2e"]["total"] == 311)
# Loop integration, live: drive the checker's real per-gate function (the
# exact code path main() uses) with synthetic log text.
gates = {"e2e": {"passed": 311, "total": 311}}
def get(gate, key):
    return gates[gate][key]
def run_loop(text):
    m = re.search(e2e["pattern"](gates["e2e"]), text)
    assert m is not None, "synthetic log must match the e2e pattern"
    before = len(c.fails)
    c.verify_gate_summary("e2e", e2e, get, gates, m, text, "e2e.log", e2e["command"])
    return len(c.fails) - before
check("loop_marked_310_accepted", run_loop(marked) == 0)
check("loop_unmarked_310_rejected", run_loop(unmarked) == 1)
check("loop_plain_311_accepted", run_loop(plain) == 0)
sys.exit(1 if fails else 0)
PYEOF
then
  ok
  echo "PASS checker_marker_exception_suite"
else
  fail "ratchet checker marker-exception suite failed (see checker_* lines above)"
fi

echo "E2E_ERRSCAN_MIN_TAMPER_TEST $([ "$FAILS" -eq 0 ] && echo PASS || echo FAIL) checks=${CHECKS} fails=${FAILS}"
[ "$FAILS" -eq 0 ]
