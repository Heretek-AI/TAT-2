# shellcheck shell=bash
# Shared E2E 310 marker-gated-acceptance predicate (round-3 policy, PR #349 Ni/Nl).
#
# ONE helper enforces the rule at BOTH the `e2e_errscan.sh` scanner level and
# the `run_final_gates.sh` e2e gate-marker level: a
# `SUMMARY: fails=0 passed=310 total=311` summary is accepted at the gate ONLY with
# the `SKIP: [T1-22-E]` marker line (printed by the documented T1-22-E skip
# branch in game/tests/e2e/e2e_tier1_features.gd) in the same log. An unmarked
# 310 is rejected at every level; truncation (missing SUMMARY / FINISHED /
# EXIT) is still rejected by each caller's own footer checks.
#
# The ratchet checker (`tools/check_gate_ratchet.py`, e2e spec
# `skip_marker_exception`) enforces the same rule a third time, and the
# ratchet floor stays 311 (owner-machine logs are 311/311).
#
# Sourced, never executed:
#   . "$ROOT/build/qa/e2e_310_marker.sh"
# or, inside build/qa:
#   . "$(cd "$(dirname "$0")" && pwd)/e2e_310_marker.sh"
# Pure bash, no dependencies, `set -u` safe. Re-sourcing is a no-op.

if [ -z "${_E2E_310_MARKER_SH_LOADED:-}" ]; then
  _E2E_310_MARKER_SH_LOADED=1

  # The documented skip's marker line. A 310 from any other (unmarked) skip is
  # rejected (not marker-gated).
  E2E_SKIP_MARKER='SKIP: [T1-22-E]'

  # e2e_310_summary_re: the ERE matching the one documented 310/311 summary.
  E2E_310_SUMMARY_RE='SUMMARY: fails=0 passed=310 total=311'

  # e2e_310_unproven <log>: exit 0 (true) iff <log> claims the documented
  # 310/311 summary WITHOUT the SKIP marker line in the same file — i.e. the
  # violation. Exit 1 otherwise (no 310 claim, or the marker gates its acceptance).
  # Unreadable/missing logs are NOT a violation here (exit 2): each caller
  # already fails those closed on its own path before reaching this predicate.
  e2e_310_unproven() {
    local path="${1:?e2e_310_unproven needs a log path}"
    if [ ! -f "$path" ]; then
      return 2
    fi
    if ! grep -Eq -- "$E2E_310_SUMMARY_RE" "$path" 2>/dev/null; then
      return 1
    fi
    if grep -Fq -- "$E2E_SKIP_MARKER" "$path" 2>/dev/null; then
      return 1
    fi
    return 0
  }

fi
