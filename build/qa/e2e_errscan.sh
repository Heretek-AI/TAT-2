#!/usr/bin/env bash
# Engine-error ceiling scan for the three large Godot logs.
#
# The TAT-2 suites are green but Godot emits known engine noise (freed lambdas,
# teardown resource warnings, the audited save-system "unusable" cases). A new
# `ERROR:` message is a regression that a `fails=0` summary cannot see, so this
# gate pins an explicit allowlist and a hard ceiling per log:
#
#       e2e        26
#       e2e_a2      2
#       run_tests  14
#
# The 2026-11-28 raise from 482 to 495 covered the nav suite 126's known
# `Parameter "fd" is null` (+12) and `_get_font_data` (+1) noise; new=0.
# The 2026-11-29 W12 run measured 556 known lines (new=0), including fd=480
# and font=8. The reviewed raise fd 420->500, font 7->10 and the total ceiling
# 495->578 adds bounded headroom; every new ERROR class still fails.
# The 2026-12-02 72-gate run at 1228f6e measured fd=552/font=10 (572 total,
# new=0) after the import-cache repair, so fd's pinned maximum is 560 and the
# run_tests ceiling is 638 (560 + 58 + 10 + 3 + 5 + 1 + 1); no other maximum
# moved.
# Wave 4 (2026-12-05): the w4-ui lane fixed the hud
# `_hide_loot_label_if_grouped` deferred-call class at its root cause
# (WeakRef instead of a bare node through call_deferred); the integration
# gate measured 0 occurrences, so the allowlist line is deleted and the
# run_tests ceiling falls 638->580 (560 + 10 + 3 + 5 + 1 + 1). No regex was
# widened; no ceiling was raised.
# Batch D (2026-12-06, `run_final_gates.sh` on `d05103b1+`): Wave 0 `INF-C01`
# (`ce6c7d50`) eliminated all 570 font errors (`Parameter "fd" is null.` max
# 560 + `Parameter "_get_font_data(p_fonts[i])" is null.` max 10) — live
# complete `run_tests.log` measured 0 occurrences of both classes (10 total:
# 3 + 5 + 1 + 1). Both allowlist lines are deleted, `run_tests` ceiling falls
# 580->10, and `MIN_FLOOR_RUN_TESTS` falls 482->5 (the 5 intentional
# `[save_system]` corrupt-save negative-test errors in `run_tests.gd`, so a
# gutted 0-error log still fails closed while allowing `#385` to fix the
# remaining 5 real engine errors later).
# M09 bughunt (2026-12-07, #384/#385): post-fix complete run_tests.log
# measured 0 occurrences of both the RPC-on-yourself and !is_inside_tree()
# classes (was 1 + 1); both allowlist lines are deleted, run_tests ceiling
# falls 10->8 (3 + 5). No regex was widened; no ceiling was raised.
# Cycle-2 Phase C (2026-12-10, C2-08-2/C2-09-54): REVERT run_tests ceiling
# 16->8. The Cycle-1 8->16 raise (41433ed1) allowlisted 7 teardown/RID leak
# classes instead of fixing them at root; their rows are deleted from the
# allowlist (per-class attribution still owed — see allowlist header). Do not
# re-raise without a root-cause fix + comment here + ratchet note entry.
# Cycle-2 Phase D adjudication (2026-12-10, at 55f9c8ce; run795f blocker B):
# attribution done, ceiling 8->14 RESTORED ONLY for the 6 classes measured in
# the latest green final-parallel log (11 ERROR lines = 5 save_system + 6
# teardown: resources-in-use x1 line, Pages/VariantPools x1, P11JoltShape3D
# x1, DummyMaterial13 x1, DummyShader11 x1, DummyMesh x1 line). --verbose
# rerun: 7 leaked ObjectDB instances (1 orphan Node path='', 2 ArrayMesh,
# 1 StandardMaterial3D, 1 BoxShape3D, 1 GDScript, 1 GDScriptNativeClass)
# spanning physics/render/variant classes; standalone probes (suite 181
# clean, spider-only clean, suite 248 SceneCull-only, suites 177/182 +
# collision probe clean) show no single owner -> diffuse in-process-body
# teardown noise. Per-class maxima are the measured 1 line each
# (3 + 5 + 6 = 14). SceneCull is NOT pinned (0 lines in the current parent
# log). Per-class root-fix remains filed debt; any class reaching 0 for a
# full run should be deleted again. Ratchet note carries the census.
# M12 bughunt final (2026-12-07): the merged-HEAD final-gates e2e log
# measured 0 material-null occurrences (was 7; #385 guards in thief/
# loader/swinging-door landed via M09), so the e2e material allowlist line
# is deleted, e2e ceiling falls 33->26 (13 + 10 + 1 + 2), and the e2e
# tamper minimum falls 31->24 across script floor, minima JSON, and the
# gate ratchet. No regex was widened; no ceiling was raised.
#
# The 2026-11-27 raise from 31/1 is a reviewed change for a nondeterministic
# Godot teardown warning (`N resources still in use at exit`). It is at most one
# summary line per process and was observed 0-1 across the standalone and
# full-run samples, so the ceiling of 2 is one-slot headroom, not a measured
# maximum. It is not a lowered quality floor: a new/unmatched ERROR class still
# fails, each class keeps its own pinned maximum, and the per-log minimum totals
# below still reject a log whose known errors were deleted wholesale.
#
# Rules:
#   * Every ERROR: line must match an allowlist regex for its log; an
#     unmatched line fails as a NEW error.
#   * A log is complete only when it is non-empty AND carries its tier's own
#     completion marker (`SUMMARY: fails=0 passed=… total=…`) AND the runner
#     footer (`FINISHED:` and `EXIT: 0` in the last lines). A missing marker,
#     missing footer, or an empty file fails as truncated. Zero ERROR: lines in
#     a complete log pass only where the per-log minimum total is 0.
#   * A log may not fall below its tamper minimum (e2e 24, e2e_a2 0,
#     run_tests 5) or exceed its ceiling. A legitimate class disappearance is
#     a reviewed change to the minimum, never a silent pass.
#   * A pattern may not exceed its pinned maximum and a log may not exceed its
#     pinned ceiling. A lower count is fine (noise may disappear).
#   * The per-log sum of the allowlist maxima must equal the ceiling and every
#     individual maximum must be <= the ceiling. Adding or widening an entry
#     therefore forces a visible ceiling change instead of silently hiding a
#     new message.
#   * A maximum is parsed as base-10 and bounded (<= ceiling), so a huge value
#     cannot overflow bash arithmetic; an empty or non-alphanumeric (wildcard)
#     pattern is rejected.
#   * A symlinked --logdir or a symlinked/non-regular log is refused. A grep
#     that fails for a reason other than "no match" fails the gate; it is not
#     treated as zero errors.
#   * Lowering a ceiling (or raising a maximum) needs a comment here plus a
#     note in the wave report; never edit them silently.
#
# Usage:
#   build/qa/e2e_errscan.sh [--logdir DIR] [--allowlist FILE]
#
# Exit 0 only when every ERROR line is allowlisted, every count is within its
# pinned maximum/ceiling and tamper minimum, every log carries its completion
# marker and runner footer, and every log was actually read.
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
LOGDIR="$ROOT/docs/reports/logs/final"
ALLOWLIST="$ROOT/build/qa/e2e_errscan_allowlist.txt"
MINIMA=""
LOGS=(e2e e2e_a2 run_tests)

# Pinned ceilings and tamper minima. e2e 26 / e2e_a2 2 / run_tests 14: the
# 2026-11-27 raise from 31/1 covers the nondeterministic `N resources still in
# use at exit` teardown class (observed 0-1; 2 is one-slot headroom); the
# 2026-11-28 raise 482->495 covers the nav suite 126's known noise (new=0);
# the 2026-11-29 W12 raise 495->578 covers fd=480/font=8 with 500/10 per-class
# maxima (new=0); the 2026-12-02 raise 578->638 moves only fd's maximum to 560
# (measured 552, 8 headroom) after the import-cache repair (572 total, new=0);
# the Wave 4 lowering 638->580 deletes only the 58-count hud
# deferred-call line after the root-cause fix measured 0 occurrences;
# Batch D (2026-12-06, `d05103b1+`) lowers ceiling 580->10 and minimum 482->5
# after Wave 0 `INF-C01` (`ce6c7d50`) measured 0 occurrences of both font
# classes (560 + 10). Cycle-2 Phase C (2026-12-10): ceiling 16->8 reverts
# the unrooted Cycle-1 teardown/RID allowlist (+8); e2e/e2e_a2 stay 26/2.
# Cycle-2 Phase D adjudication (2026-12-10): ceiling 8->14 with per-class
# measured maxima for the 6 teardown classes in the latest green log
# (3 + 5 + 1 + 1 + 1 + 1 + 1 + 1); attribution + debt in the header above.
# The minima keep a log from passing after its stable known errors were deleted.
# Lowering a ceiling or a minimum is a deliberate, reviewed change: add a
# comment here and a note in the wave report.
declare -A CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=14)

# A complete log must carry its tier's own summary. This is the truncation
# check: absence of `ERROR:` lines is not truncation, a missing completion
# marker is.
declare -A COMPLETION=(
  # ERE (matched with grep -E below): pinned 311/311 full pass, or the
  # marker-gated 310/311 arm (T1-22-E, enforced by e2e_310_unproven below).
  # Exact-count owner stays the gate ratchet floor (tools/gate_ratchet.json
  # e2e 311/311, a18907f3); the truncation check must not accept an arbitrary
  # fails=0 pair (C2-08-3/C2-09-55). Serial + parallel runners pin identically.
  [e2e]='SUMMARY: fails=0 passed=(310|311) total=311'
  [e2e_a2]='SUMMARY: fails=0 passed=22 total=22'
  [run_tests]='SUMMARY: fails=0'
)

# Marker-gated acceptance for the documented T1-22-E skip (round-2 policy,
# factored to the round-3 shared helper): a 310-pass summary is accepted ONLY
# when the same log carries the `SKIP: [T1-22-E]` marker line the skip branch prints.
# A 310 from any other (unmarked) skip is rejected as truncation (not marker-gated).
# The ratchet checker (`tools/check_gate_ratchet.py` e2e
# `skip_marker_exception`) enforces the same rule; `tools/gate_ratchet.json`
# deliberately still requires 311/311: the scanner accepts marker-gated 310
# runs, the evidence floor stays 311 (owner-machine logs are 311/311).
# shellcheck source=e2e_310_marker.sh disable=SC1091 # shared helper lives beside the caller; hook runs without -x
. "$ROOT/build/qa/e2e_310_marker.sh"

usage() {
  printf 'usage: %s [--logdir DIR] [--allowlist FILE]\n' "$0" >&2
}

while [ $# -gt 0 ]; do
  case "$1" in
  --logdir)
    LOGDIR="${2:?--logdir needs a value}"
    shift 2
    ;;
  --allowlist)
    ALLOWLIST="${2:?--allowlist needs a value}"
    shift 2
    ;;
  --minima)
    MINIMA="${2:?--minima needs a value}"
    shift 2
    ;;
  -h | --help)
    usage
    exit 0
    ;;
  *)
    usage
    exit 2
    ;;
  esac
done

# Resolve the minima baseline: explicit --minima, else ratchet (preferred), else
# build/qa/errscan_minima.json. Fail closed when none is available.
if [ -z "$MINIMA" ]; then
  if [ -f "$ROOT/tools/gate_ratchet.json" ]; then
    MINIMA="$ROOT/tools/gate_ratchet.json"
  elif [ -f "$ROOT/build/qa/errscan_minima.json" ]; then
    MINIMA="$ROOT/build/qa/errscan_minima.json"
  else
    printf 'E2E_ERRSCAN FAIL reason=missing_minima_baseline\n'
    exit 1
  fi
else
  :
fi

if [ -L "$MINIMA" ] || [ ! -f "$MINIMA" ]; then
  printf 'E2E_ERRSCAN FAIL reason=missing_or_symlinked_minima path=%s\n' "$MINIMA"
  exit 1
fi

MIN_FLOOR_E2E=24
MIN_FLOOR_E2E_A2=0
MIN_FLOOR_RUN_TESTS=5
SAVE_CORRUPT_MIN=5

load_minima() {
  python3 - "$1" <<'PY'
import json, sys
path = sys.argv[1]
try:
    raw = json.loads(open(path).read())
except Exception as exc:
    print("ERR %s" % exc, file=sys.stderr)
    sys.exit(1)
vals = {}
if isinstance(raw, dict):
    if "gates" in raw and isinstance(raw["gates"], dict):
        g = raw["gates"].get("e2e_errscan", {})
        if not isinstance(g, dict):
            print("ERR gates.e2e_errscan is not an object", file=sys.stderr)
            sys.exit(1)
        # Ratchet format carries *_min; a missing min key is incomplete.
        for key, minkey in (("e2e", "e2e_min"), ("e2e_a2", "e2e_a2_min"),
                            ("run_tests", "run_tests_min")):
            if minkey not in g:
                print("ERR missing %s in ratchet minima" % minkey, file=sys.stderr)
                sys.exit(1)
            vals[key] = g[minkey]
    if vals.get("e2e") is None:
        for key in ("e2e", "e2e_a2", "run_tests"):
            if key in raw:
                vals[key] = raw[key]
            elif "minima" in raw and isinstance(raw["minima"], dict) and key in raw["minima"]:
                vals[key] = raw["minima"][key]
            elif "mins" in raw and isinstance(raw["mins"], dict) and key in raw["mins"]:
                vals[key] = raw["mins"][key]
for key in ("e2e", "e2e_a2", "run_tests"):
    v = vals.get(key)
    if isinstance(v, bool) or not isinstance(v, int):
        print("ERR missing/invalid minima for %s" % key, file=sys.stderr)
        sys.exit(1)
    if v < 0:
        print("ERR negative minima for %s" % key, file=sys.stderr)
        sys.exit(1)
print("%d %d %d" % (vals["e2e"], vals["e2e_a2"], vals["run_tests"]))
PY
}

loaded="$(load_minima "$MINIMA")" || {
  printf 'E2E_ERRSCAN FAIL reason=invalid_minima_baseline path=%s\n' "$MINIMA"
  exit 1
}
read -r MIN_LOADED_E2E MIN_LOADED_E2E_A2 MIN_LOADED_RUN_TESTS <<<"$loaded"

MIN_TOTAL_E2E=$((MIN_LOADED_E2E > MIN_FLOOR_E2E ? MIN_LOADED_E2E : MIN_FLOOR_E2E))
MIN_TOTAL_E2E_A2=$((MIN_LOADED_E2E_A2 > MIN_FLOOR_E2E_A2 ? MIN_LOADED_E2E_A2 : MIN_FLOOR_E2E_A2))
MIN_TOTAL_RUN_TESTS=$((MIN_LOADED_RUN_TESTS > MIN_FLOOR_RUN_TESTS ? MIN_LOADED_RUN_TESTS : MIN_FLOOR_RUN_TESTS))

# Fail closed if a minimum exceeds its ceiling.
if [ "$MIN_TOTAL_E2E" -gt "${CEILING[e2e]}" ]; then
  printf 'E2E_ERRSCAN FAIL reason=min_exceeds_ceiling log=e2e key=e2e_min\n'
  exit 1
fi
if [ "$MIN_TOTAL_E2E_A2" -gt "${CEILING[e2e_a2]}" ]; then
  printf 'E2E_ERRSCAN FAIL reason=min_exceeds_ceiling log=e2e_a2 key=e2e_a2_min\n'
  exit 1
fi
if [ "$MIN_TOTAL_RUN_TESTS" -gt "${CEILING[run_tests]}" ]; then
  printf 'E2E_ERRSCAN FAIL reason=min_exceeds_ceiling log=run_tests key=run_tests_min\n'
  exit 1
fi

declare -A MIN_TOTAL=([e2e]=$MIN_TOTAL_E2E [e2e_a2]=$MIN_TOTAL_E2E_A2 [run_tests]=$MIN_TOTAL_RUN_TESTS)

fails=0
note_fail() {
  printf 'ERRSCAN FAIL: %s\n' "$*"
  fails=$((fails + 1))
}

# A symlinked logdir would let --logdir redirect the scan to an attacker-chosen
# tree; require a real directory.
if [ -L "$LOGDIR" ] || [ ! -d "$LOGDIR" ]; then
  printf 'E2E_ERRSCAN FAIL reason=unsafe_logdir path=%s\n' "$LOGDIR"
  exit 1
fi
if [ -L "$ALLOWLIST" ] || [ ! -f "$ALLOWLIST" ]; then
  printf 'E2E_ERRSCAN FAIL reason=missing_or_symlinked_allowlist path=%s\n' "$ALLOWLIST"
  exit 1
fi

# Count ERROR: lines. Return 2 when grep could not read the file, so an
# unreadable log is a failure rather than a silent zero.
count_errors() {
  local p="$1" out rc
  out="$(grep -c -- 'ERROR:' "$p" 2>/dev/null)"
  rc=$?
  if [ "$rc" -gt 1 ]; then
    return 2
  fi
  if [ "$rc" -eq 1 ]; then
    out=0
  fi
  printf '%s\n' "$out"
  return 0
}

# Parse the TSV allowlist: <log><TAB><max><TAB><extended-regex>. The maximum
# must be a bounded base-10 integer (no leading zeros), <= that log's ceiling;
# the pattern must contain at least one literal alphanumeric character so a
# bare `.*` cannot whitelist arbitrary lines.
pat_log=()
pat_max=()
pat_re=()
save_corrupt_idx=-1
declare -A SUM=([e2e]=0 [e2e_a2]=0 [run_tests]=0)
MAX_RE='^(0|[1-9][0-9]{0,7})$'
lineno=0
while IFS=$'\t' read -r log max re; do
  lineno=$((lineno + 1))
  case "$log" in
  '' | \#*) continue ;;
  esac
  if [ -z "${CEILING[$log]+x}" ]; then
    note_fail "allowlist line $lineno: unknown log '$log'"
    continue
  fi
  if ! [[ "$max" =~ $MAX_RE ]]; then
    note_fail "allowlist line $lineno: max '$max' is not a bounded non-negative integer"
    continue
  fi
  max_i=$((10#$max))
  if [ "$max_i" -gt "${CEILING[$log]}" ]; then
    note_fail \
      "allowlist line $lineno: max $max_i exceeds the $log ceiling ${CEILING[$log]}"
    continue
  fi
  if [ -z "$re" ]; then
    note_fail "allowlist line $lineno: empty regex"
    continue
  fi
  if [ "${#re}" -gt 400 ]; then
    note_fail "allowlist line $lineno: regex is longer than 400 chars"
    continue
  fi
  if ! [[ "$re" =~ [A-Za-z0-9] ]]; then
    note_fail \
      "allowlist line $lineno: regex has no literal alphanumeric character (wildcard pattern)"
    continue
  fi
  if [ "$log" = "run_tests" ] && [[ "$re" == *"save_system"* ]] && [[ "$re" == *"is unusable"* ]]; then
    save_corrupt_idx=${#pat_log[@]}
  fi
  pat_log+=("$log")
  pat_max+=("$max_i")
  pat_re+=("$re")
  SUM[$log]=$((${SUM[$log]} + max_i))
done <"$ALLOWLIST"

if [ "$save_corrupt_idx" -lt 0 ]; then
  note_fail "allowlist missing run_tests save_system corrupt-save class"
fi

for log in "${LOGS[@]}"; do
  if [ "${SUM[$log]}" -ne "${CEILING[$log]}" ]; then
    note_fail \
      "allowlist maxima for $log sum to ${SUM[$log]}, but the pinned ceiling is ${CEILING[$log]}"
  fi
done

new_errors=0
declare -A new_error_lines=()
for log in "${LOGS[@]}"; do
  path="$LOGDIR/$log.log"
  if [ ! -e "$path" ]; then
    note_fail "missing log $path"
    continue
  fi
  if [ -L "$path" ] || [ ! -f "$path" ]; then
    note_fail "log $path is a symlink or non-regular file; refusing to scan it"
    continue
  fi
  if [ ! -s "$path" ]; then
    note_fail "log $path is empty; a truncated log cannot prove the gate"
    continue
  fi
  # Truncation is a missing completion marker, not a zero ERROR count: a
  # complete log with no teardown noise is a clean run.
  if grep -Eq -- "${COMPLETION[$log]}" "$path" 2>/dev/null; then
    :
  else
    rc=$?
    if [ "$rc" -eq 2 ]; then
      note_fail "cannot read log $path (grep failed)"
    else
      note_fail \
        "log $path is missing its completion marker '${COMPLETION[$log]}'; truncated log cannot prove the gate"
    fi
    continue
  fi
  # Marker-gated acceptance via the shared round-3 helper (same rule as the
  # run_final_gates.sh e2e gate): a 310-passed e2e summary is accepted at the gate
  # only with the T1-22-E SKIP marker in the same log.
  if [ "$log" = "e2e" ] && e2e_310_unproven "$path"; then
    note_fail \
      "log $path claims passed=310 total=311 without the '$E2E_SKIP_MARKER' marker; an unmarked skip cannot prove the gate"
    continue
  fi
  # The runner footer proves the gate wrapper closed the log. A file truncated
  # right after `SUMMARY:` still has the marker but loses the footer.
  if ! tail -n 6 -- "$path" | grep -Fq -- 'FINISHED:'; then
    note_fail \
      "log $path is missing the FINISHED footer; truncated log cannot prove the gate"
    continue
  fi
  if ! tail -n 6 -- "$path" | grep -Fq -- 'EXIT: 0'; then
    note_fail \
      "log $path is missing the 'EXIT: 0' footer; truncated log cannot prove the gate"
    continue
  fi
  actual="$(count_errors "$path")"
  rc=$?
  if [ "$rc" -eq 2 ]; then
    note_fail "cannot read log $path (grep failed)"
    continue
  fi
  if [ "$actual" -gt "${CEILING[$log]}" ]; then
    note_fail "log $log has $actual ERROR: line(s), above the pinned ceiling ${CEILING[$log]}"
  fi
  if [ "$actual" -lt "${MIN_TOTAL[$log]}" ]; then
    note_fail \
      "log $log has $actual ERROR: line(s), below the minimum total ${MIN_TOTAL[$log]} (a legitimate class disappearance is a reviewed change)"
  fi

  # Per-pattern counts start at zero for this log.
  counts=()
  for i in "${!pat_log[@]}"; do
    if [ "${pat_log[$i]}" = "$log" ]; then
      counts[i]=0
    fi
  done

  # Materialise the grep output so a read failure is distinguishable from an
  # empty match set (process substitution would hide grep's exit code).
  tmp="$(mktemp "${TMPDIR:-/tmp}/tat2-errscan.XXXXXX")" || {
    note_fail "cannot create a temp file for $log"
    continue
  }
  # grep exits 1 when there is no match: a complete log with zero ERROR: lines
  # is valid (only exit > 1 is a read failure).
  grep -n -- 'ERROR:' "$path" >"$tmp" 2>/dev/null
  rc=$?
  if [ "$rc" -gt 1 ]; then
    note_fail "cannot read ERROR: lines from $path (grep exit $rc)"
    rm -f "$tmp"
    continue
  fi
  while IFS= read -r raw; do
    [ -n "$raw" ] || continue
    msg="${raw#*ERROR:}"
    msg="${msg#"${msg%%[![:space:]]*}"}"
    matched=-1
    for i in "${!pat_log[@]}"; do
      if [ "${pat_log[$i]}" != "$log" ]; then
        continue
      fi
      if [[ "$msg" =~ ${pat_re[$i]} ]]; then
        matched=$i
        break
      fi
    done
    if [ "$matched" -lt 0 ]; then
      new_errors=$((new_errors + 1))
      new_error_lines[$log]+="  $msg"$'\n'
    else
      counts[matched]=$((counts[matched] + 1))
    fi
  done <"$tmp"
  rm -f "$tmp"

  for i in "${!pat_log[@]}"; do
    if [ "${pat_log[$i]}" != "$log" ]; then
      continue
    fi
    if [ "${counts[$i]}" -gt "${pat_max[$i]}" ]; then
      note_fail \
        "log $log pattern ${i} matched ${counts[$i]} times, above its pinned maximum ${pat_max[$i]}: ${pat_re[$i]}"
    fi
  done
  if [ "$log" = "run_tests" ] && [ "$save_corrupt_idx" -ge 0 ]; then
    if [ "${counts[$save_corrupt_idx]}" -lt "$SAVE_CORRUPT_MIN" ]; then
      note_fail \
        "log run_tests matched save_system corrupt-save class ${counts[$save_corrupt_idx]} times, below minimum $SAVE_CORRUPT_MIN"
    fi
  fi
done

if [ "$new_errors" -gt 0 ]; then
  for log in "${LOGS[@]}"; do
    if [ -n "${new_error_lines[$log]:-}" ]; then
      printf 'ERRSCAN NEW %s:\n%s' "$log" "${new_error_lines[$log]}"
    fi
  done
fi

if [ "$fails" -ne 0 ] || [ "$new_errors" -ne 0 ]; then
  printf 'E2E_ERRSCAN FAIL fails=%d new=%d\n' "$fails" "$new_errors"
  exit 1
fi

# Report actual counts (not ceilings) so a shrinking noise floor is visible.
parts=()
for log in "${LOGS[@]}"; do
  actual="$(count_errors "$LOGDIR/$log.log")"
  rc=$?
  if [ "$rc" -eq 2 ]; then
    printf 'E2E_ERRSCAN FAIL fails=1 new=0 (cannot re-read %s)\n' "$log"
    exit 1
  fi
  parts+=("$log=$actual/${CEILING[$log]}")
done
printf 'E2E_ERRSCAN PASS %s new=0\n' "${parts[*]}"
exit 0
