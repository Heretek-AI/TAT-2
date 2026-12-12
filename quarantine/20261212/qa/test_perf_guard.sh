#!/usr/bin/env bash
# shellcheck disable=SC2015  # pass()/fail() always return 0 (printf), so `A && pass || fail` is an if/else here.
# shellcheck disable=SC2016  # expect_grep patterns are literal grep -F fixtures; expansion is deliberately off.
# shellcheck disable=SC2329  # cleanup_tmp is invoked indirectly via `trap cleanup_tmp EXIT` below.
# Static/decision test for the perf-matrix thermal guard (W4P).
#
# Starts no game and touches no GPU: `--guard-check=<C>` runs the exact
# `thermal_decision()` the wrapper uses before a sustained run, on a synthetic
# reading, and exits 0 (would run) / 8 (would refuse). Argument validation is
# exercised the same way (exit 2). Static greps then assert the guard machinery
# (1 s sampler, VmHWM, memory scope, pre-warm coverage) is present in the
# wrapper, so deleting it fails this test even on a host with no sensors.
#
# Usage: build/qa/test_perf_guard.sh
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
WRAPPER="$HERE/run_perf_matrix.sh"
CHECKS=0
FAILS=0

pass() {
  CHECKS=$((CHECKS + 1))
  printf 'ok   %s\n' "$1"
}
fail() {
  CHECKS=$((CHECKS + 1))
  FAILS=$((FAILS + 1))
  printf 'FAIL %s\n' "$1"
}

expect_code() { # want desc args...
  local want="$1" desc="$2" out got
  shift 2
  out="$("$WRAPPER" "$@" 2>&1)"
  got=$?
  if [ "$got" = "$want" ]; then
    pass "$desc (exit $got)"
  else
    fail "$desc (want $want, got $got): $(printf '%s' "$out" | tail -3)"
  fi
}

expect_contains() { # file/text desc pattern
  local text="$1" desc="$2" pat="$3"
  if printf '%s' "$text" | grep -q -- "$pat"; then
    pass "$desc"
  else
    fail "$desc (missing: $pat)"
  fi
}

expect_grep() { # desc pattern
  if grep -qF -- "$2" "$WRAPPER"; then pass "$1"; else fail "$1 (missing: $2)"; fi
}

echo "== bash -n =="
if bash -n "$WRAPPER"; then pass "run_perf_matrix.sh parses"; else fail "run_perf_matrix.sh does not parse"; fi
if bash -n "$HERE/test_perf_guard.sh"; then pass "test_perf_guard.sh parses"; else fail "test_perf_guard.sh does not parse"; fi
if bash -n "$HERE/export_stamp.sh"; then pass "export_stamp.sh parses"; else fail "export_stamp.sh does not parse"; fi

echo "== temperature decision (defaults start=78 max=95) =="
OUT="$("$WRAPPER" --guard-check=77 2>&1)"
CODE=$?
[ "$CODE" = 0 ] && pass "77 C starts" || fail "77 C should start (got $CODE)"
expect_contains "$OUT" "guard-check reports the defaults" "start_max=78 max=95"
expect_contains "$OUT" "guard-check reports ok" "decision=ok"
expect_code 0 "78 C == --start-temp starts" --guard-check=78
# The guard-check argument is mandatory: without it the wrapper runs the full
# pre-check (and on a cool host would launch a game). This was a latent defect
# in the W4P test that only passed because the host was hot enough to exit 8.
expect_code 8 "79 C > --start-temp is refused" --guard-check=79
expect_code 8 "94 C (hot idle, below max) is refused" --guard-check=94
expect_code 8 "95 C == --max-temp is refused" --guard-check=95
expect_code 8 "unknown temperature is refused (fail closed)" '--guard-check=?'
expect_code 8 "non-numeric temperature is refused" --guard-check=abc

echo "== explicit start/max headroom =="
expect_code 0 "start 90 / max 95, 90 C starts" --start-temp=90 --max-temp=95 --guard-check=90
expect_code 8 "start 90 / max 95, 91 C is refused" --start-temp=90 --max-temp=95 --guard-check=91
expect_code 8 "start 90 / max 95, 95 C is refused" --start-temp=90 --max-temp=95 --guard-check=95

echo "== argument validation =="
expect_code 2 "--start-temp below 60" --start-temp=59
expect_code 2 "--start-temp above 105" --start-temp=106
expect_code 2 "--max-temp above 105" --max-temp=106
expect_code 2 "--max-temp below 60" --max-temp=59
expect_code 2 "zero headroom (start == max)" --start-temp=95 --max-temp=95
expect_code 2 "inverted headroom (start > max)" --start-temp=96 --max-temp=95
expect_code 2 "non-numeric --max-rss-mb" --max-rss-mb=abc
expect_code 2 "--max-rss-mb below 1024" --max-rss-mb=64
expect_code 2 "--max-rss-mb above 262144" --max-rss-mb=262145
OUT="$(PERF_SCOPE_MEMORY_MAX=12X "$WRAPPER" --guard-check=70 2>&1)"
CODE=$?
[ "$CODE" = 2 ] && pass "invalid PERF_SCOPE_MEMORY_MAX is refused (exit 2)" || fail "invalid PERF_SCOPE_MEMORY_MAX should exit 2 (got $CODE)"
expect_code 2 "--sample-sec 0" --sample-sec=0
expect_code 2 "--sample-sec above 60" --sample-sec=61

echo "== RSS decision (synthetic) =="
expect_code 0 "1024 MB fits a 8192 MB ceiling" --rss-check=1024
expect_code 0 "8192 MB == ceiling is allowed" --rss-check=8192
expect_code 9 "8193 MB > ceiling is refused" --rss-check=8193
expect_code 9 "unknown RSS is refused (fail closed)" '--rss-check=?'
expect_code 9 "non-numeric RSS is refused" --rss-check=abc
expect_code 0 "explicit scope override accepts a fitting cap" --max-rss-mb=1024 --guard-check=70
OUT="$(PERF_SCOPE_MEMORY_MAX=1G "$WRAPPER" --max-rss-mb=2048 --guard-check=70 2>&1)"
CODE=$?
[ "$CODE" = 2 ] && pass "cap above an explicit 1G scope is refused (exit 2)" || fail "cap above the 1G scope should exit 2 (got $CODE)"

echo "== frame-time budget (B5-06 synthetic) =="
# Fixtures mirror the shape perf_matrix_runner.gd emits. slow = 200 ms p50,
# which the old marker-only wrapper would have passed; good = the canonical
# host baseline2 numbers (p50 18.050, p95 23.155, p99 26.249, 1% low 35.31).
FIXD="$(mktemp -d "${TMPDIR:-/tmp}/tat2-perfbudget.XXXXXX")"
printf '%s
' 'PERF_CONFIG {"quality":"high"}' 'PERF_SUMMARY {"event":"summary","poses":1,"samples":120,"frame_ms":{"p50":200.0,"p95":240.0,"p99":260.0,"min":180.0,"max":300.0,"mean":205.0},"fps":{"mean":5.0,"p50":5.0,"p95":4.2,"p99":3.8,"one_percent_low":3.0}}' 'PERF_DONE ok' >"$FIXD/slow.log"
printf '%s
' 'PERF_CONFIG {"quality":"high"}' 'PERF_SUMMARY {"event":"summary","poses":1,"samples":2345,"frame_ms":{"p50":18.050,"p95":23.155,"p99":26.249,"min":5.943,"max":31.362,"mean":17.882},"fps":{"mean":55.92,"p50":55.4,"p95":43.19,"p99":38.1,"one_percent_low":35.31}}' 'PERF_DONE ok' >"$FIXD/good.log"
printf '%s
' 'PERF_SUMMARY not-json' >"$FIXD/broken.log"
expect_code 10 "200 ms fixture fails the frame-time budget" "--perf-budget-check=$FIXD/slow.log"
expect_code 0 "canonical baseline fixture passes the budget" "--perf-budget-check=$FIXD/good.log"
expect_code 10 "unparseable PERF_SUMMARY fails closed" "--perf-budget-check=$FIXD/broken.log"
expect_code 10 "missing log fails closed" "--perf-budget-check=$FIXD/nope.log"
expect_code 2 "non-numeric budget is refused" "--perf-budget-p50-ms=abc" "--perf-budget-check=$FIXD/good.log"
expect_code 0 "looser explicit budget passes the slow fixture" "--perf-budget-p50-ms=250" "--perf-budget-p95-ms=250" "--perf-budget-p99-ms=300" "--perf-budget-1pct-fps=2" "--perf-budget-check=$FIXD/slow.log"
OUT="$("$WRAPPER" "--perf-budget-check=$FIXD/slow.log" 2>&1)"
CODE=$?
if printf '%s' "$OUT" | grep -q "result=fail"; then pass "budget failure is reported in the check line"; else fail "budget failure line missing (got $CODE): $OUT"; fi
rm -rf "$FIXD"
expect_grep "frame-time budget is enforced on the full-run path" 'PERF_BUDGET display='
expect_grep "budget ceiling defaults are pinned" 'PERF_BUDGET_P50_MS="${PERF_BUDGET_P50_MS:-22}"'

echo "== guard machinery in the wrapper =="
expect_grep "start-temp default is 78" 'START_TEMP="${PERF_START_TEMP:-78}"'
expect_grep "max-temp default is 95" 'MAX_TEMP="${PERF_MAX_TEMP:-95}"'
expect_grep "RSS cap default is 8192 MB" 'MAX_RSS_MB="${PERF_MAX_RSS_MB:-8192}"'
expect_grep "sampler cadence default is 1 s" 'SAMPLE_SEC="${PERF_THERMAL_SAMPLE_SEC:-1}"'
expect_grep "MemoryMax is derived from RAM" 'ram_total_mb()'
expect_grep "memory scope honours an explicit override" 'MEM_MAX_OVERRIDE="${PERF_SCOPE_MEMORY_MAX:-}"'
expect_grep "sampler logs PERF_THERMAL_SAMPLE" 'PERF_THERMAL_SAMPLE phase='
expect_grep "pre-warm peak is recorded" 'PERF_THERMAL_PREWARM_PEAK'
expect_grep "pre-warm is sampled" 'start_thermal_sampler "$GAME_PID" prewarm'
expect_grep "measured run is sampled" 'start_thermal_sampler "$GAME_PID" run'
expect_grep "VmHWM is read from /proc" 'VmHWM:'
expect_grep "VmRSS samples are kept" 'VmRSS:'
expect_grep "memory scope uses MemoryMax" 'MemoryMax=$MEM_MAX'
expect_grep "memory scope probe disables swap" '--property=MemorySwapMax=0'
expect_grep "memory scope logs the RAM total" 'ram_total_mb=${RAM_TOTAL_MB:-unknown}'
expect_grep "memory scope disables swap" 'MemorySwapMax=0'
expect_grep "scope fallback is logged" 'systemd-run --user --scope failed'
expect_grep "unknown temperature aborts the pre-check" 'reason=unknown_temp phase=precheck'
expect_grep "missing sampler aborts the launch" 'reason=sampler_missing'
expect_grep "RSS overrun fails the run" 'PERF_RSS_FAIL'
expect_grep "thermal abort fails the run" 'FAIL: thermal guard'
expect_grep "pre-check logs start/start_max/max" 'PERF_THERMAL start=${TEMP_START} start_max=${START_TEMP} max=${MAX_TEMP}'
expect_grep "export stamp is verified" 'export_stamp.sh" verify'
expect_grep "provenance is logged" 'PERF_PROVENANCE mode=export'
expect_grep "PCK path/SHA/size is logged" 'PERF_PCK path='
expect_grep "stale stamp aborts the run" 'export stamp is stale'
expect_grep "artifact mismatch aborts the run" 'export artifact does not match its stamp'
expect_grep "publishable-only is enforced" 'publishable-only but this run is not publishable'

echo "== export preset excludes review scenes =="
if grep -qF 'exclude_filter="scenes/review/**"' "$ROOT/game/export_presets.cfg"; then
  pass "QA export excludes scenes/review/**"
else
  fail "QA export does not exclude scenes/review/**"
fi

echo "== export provenance (stamp writer/verifier) =="
# PR #153 thread 3 (FAKE_BIN vs real export): this lane runs no Godot export.
# The harness below exercises the full provenance loop end to end -- write,
# wrapper --provenance-check (PERF_PCK evidence), and verify -- with a fake
# binary+PCK plus every negative control (stale=3, mismatch=4, missing=5).
# A real `make linux-build` changes only the artifact bytes the stamp hashes;
# the writer/verifier control flow is identical, and real-export validation
# (EXPORT_STAMP/PERF_PCK from an actual build) belongs to
# `make linux-build` + `make linux-stamp-verify` in the integration lane.
STAMP_TOOL="$HERE/export_stamp.sh"
TMPD="$(mktemp -d "${TMPDIR:-/tmp}/tat2-stamp.XXXXXX")"
cleanup_tmp() { rm -rf "$TMPD"; }
trap cleanup_tmp EXIT
FAKE_BIN="$TMPD/tat2-linux-x86_64"
printf '#!/bin/sh\nexit 0\n' >"$FAKE_BIN"
chmod +x "$FAKE_BIN"
printf 'fake-pck' >"$FAKE_BIN.pck"
HEAD_SHORT="$(git -C "$ROOT" rev-parse --short=12 HEAD 2>/dev/null || echo unknown)"
write_stamp() { "$STAMP_TOOL" write --root "$ROOT" --binary "$FAKE_BIN" --preset Linux >/dev/null 2>&1; }

OUT="$("$STAMP_TOOL" write --root "$ROOT" --binary "$FAKE_BIN" --preset Linux 2>&1)"
CODE=$?
[ "$CODE" = 0 ] && pass "stamp write exits 0" || fail "stamp write failed: $OUT"
expect_contains "$OUT" "stamp records HEAD" "git=$HEAD_SHORT"
expect_contains "$OUT" "stamp records the PCK size" "pck_bytes=$(stat -c '%s' "$FAKE_BIN.pck")"
[ -f "$FAKE_BIN.stamp.json" ] && pass "stamp file is written" || fail "stamp file is missing"
expect_contains "$(cat "$FAKE_BIN.stamp.json" 2>/dev/null)" "stamp excludes review scenes" '"exclude": "scenes/review'
expect_contains "$(cat "$FAKE_BIN.stamp.json" 2>/dev/null)" "stamp stores the PCK SHA-256" '"pck_sha256"'

OUT="$("$WRAPPER" --provenance-check="$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 0 ] && pass "wrapper accepts a current stamp (exit 0)" || fail "wrapper rejected a current stamp (exit $CODE): $OUT"
expect_contains "$OUT" "provenance check logs the PCK" "PERF_PCK path="

python3 - "$FAKE_BIN.stamp.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d["git_sha"] = "deadbeef0000"
json.dump(d, open(p, "w"))
PY
OUT="$("$WRAPPER" --provenance-check="$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 3 ] && pass "stale stamp is refused (exit 3)" || fail "stale stamp should exit 3 (got $CODE)"
expect_contains "$OUT" "stale failure names the reason" "reason=stale_stamp"

write_stamp
printf 'tampered' >>"$FAKE_BIN.pck"
OUT="$("$WRAPPER" --provenance-check="$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 4 ] && pass "PCK hash mismatch is refused (exit 4)" || fail "PCK mismatch should exit 4 (got $CODE)"

write_stamp
rm -f "$FAKE_BIN.pck"
OUT="$("$WRAPPER" --provenance-check="$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 5 ] && pass "missing PCK is refused (exit 5)" || fail "missing PCK should exit 5 (got $CODE)"

write_stamp
rm -f "$FAKE_BIN.stamp.json"
OUT="$("$WRAPPER" --provenance-check="$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 5 ] && pass "missing stamp is refused (exit 5)" || fail "missing stamp should exit 5 (got $CODE)"

printf '#!/bin/sh\nexit 0\n' >"$FAKE_BIN"
printf 'fake-pck' >"$FAKE_BIN.pck"
write_stamp
OUT="$("$STAMP_TOOL" verify --root "$ROOT" --binary "$FAKE_BIN" 2>&1)"
CODE=$?
[ "$CODE" = 0 ] && pass "verify reports a clean stamp (exit 0)" || fail "verify failed on a clean stamp (exit $CODE): $OUT"
expect_contains "$OUT" "verify prints the artifact digests" "binary_sha="

echo "== stamp preset is JSON-escaped (issue #131) =="
# A caller-controlled --preset once flowed through an unquoted heredoc, so a
# hostile value forged keys or broke the document. Every hostile value below
# must round-trip exactly with no forged keys and no schema drift.
run_hostile() {
  STAMP_TOOL="$STAMP_TOOL" STAMP_ROOT="$ROOT" STAMP_BIN="$FAKE_BIN" STAMP_DIR="$TMPD" PYTHONOPTIMIZE="$1" python3 - <<'PY'
import json
import os
import subprocess
import sys


def fail(msg):
    # Explicit exit-nonzero check: `assert` is stripped under
    # PYTHONOPTIMIZE/-O, so test outcomes must never rely on it (PR #153).
    sys.stdout.write("HOSTILE_FAIL %s\n" % msg)
    sys.stdout.flush()
    sys.exit(1)


tool = os.environ["STAMP_TOOL"]
root = os.environ["STAMP_ROOT"]
binary = os.environ["STAMP_BIN"]
tmpd = os.environ["STAMP_DIR"]
hostile = [
    '","git_sha":"forged',
    '","evil":true,"x":"',
    'a"b\\c',
    '$(HOME)`id`${PATH}',
    'tab\there',
    'line1\nline2',
    'quote"back\\slash$dollar`tick`',
    'unicode-\u00e9\u4e2d',
]
want_keys = {"schema", "preset", "git_sha", "git_sha_full", "git_dirty",
             "built_at", "godot", "binary", "binary_sha256", "binary_bytes",
             "pck", "pck_sha256", "pck_bytes", "pck_embedded", "exclude"}
for i, preset in enumerate(hostile):
    stamp = os.path.join(tmpd, "evil-%d.stamp.json" % i)
    run = subprocess.run([tool, "write", "--root", root, "--binary", binary,
                          "--preset", preset, "--stamp", stamp],
                         capture_output=True, text=True)
    if run.returncode != 0:
        fail("write failed for %r (exit %d): %s" % (preset, run.returncode, run.stderr))
    try:
        with open(stamp) as handle:
            doc = json.load(handle)
    except Exception as exc:
        fail("unreadable stamp %s for %r: %s" % (stamp, preset, exc))
    if doc.get("preset") != preset:
        fail("preset mangled: %r != %r" % (doc.get("preset"), preset))
    if "evil" in doc:
        fail("forged key survived in %s" % stamp)
    if set(doc) != want_keys:
        fail("schema drift: %s" % sorted(set(doc)))
print("stamp preset round-trips %d hostile values with no forged keys" % len(hostile))
PY
}
if run_hostile ""; then pass "hostile presets round-trip exactly with no forged keys or schema drift"; else fail "hostile preset round-trip failed"; fi
# Same hostile matrix under PYTHONOPTIMIZE=1: with assert-based checks this
# run would print success even for a corrupting writer; explicit checks fail.
if run_hostile "1"; then pass "hostile presets still round-trip under PYTHONOPTIMIZE=1"; else fail "hostile preset round-trip failed under PYTHONOPTIMIZE=1"; fi

echo "== stamp writer fails closed (PR #153 threads 1-2/5) =="
# Missing/broken python3 must fail the write with no EXPORT_STAMP success line.
SHADOW="$TMPD/nopython3"
mkdir -p "$SHADOW"
printf '#!/bin/sh\nexit 127\n' >"$SHADOW/python3"
chmod +x "$SHADOW/python3"
SENTINEL="$TMPD/sentinel.stamp.json"
printf '{"sentinel":true}\n' >"$SENTINEL"
OUT="$(PATH="$SHADOW:$PATH" "$STAMP_TOOL" write --root "$ROOT" --binary "$FAKE_BIN" --preset Linux --stamp "$SENTINEL" 2>&1)"
CODE=$?
if [ "$CODE" -ne 0 ]; then pass "write without python3 exits nonzero (exit $CODE)"; else fail "write without python3 should fail (got exit $CODE)"; fi
if printf '%s' "$OUT" | grep -q "EXPORT_STAMP path="; then fail "write without python3 printed success"; else pass "write without python3 prints no success line"; fi
if [ "$(cat "$SENTINEL" 2>/dev/null)" = '{"sentinel":true}' ]; then pass "failed write leaves the prior stamp untouched"; else fail "failed write clobbered the prior stamp"; fi
if ls "$SENTINEL".tmp.* >/dev/null 2>&1; then fail "failed write left a temp file behind"; else pass "failed write leaves no temp file"; fi
# A later check needs one successful write to a distinct stamp path.
"$STAMP_TOOL" write --root "$ROOT" --binary "$FAKE_BIN" --preset Linux --stamp "$TMPD/ok.stamp.json" >/dev/null 2>&1

# A truncated stamp (mid-write kill) must be refused, never accepted.
printf '{"schema":"tat2.export_stamp/1","git_sha":' >"$TMPD/trunc.stamp.json"
OUT="$("$STAMP_TOOL" verify --root "$ROOT" --binary "$FAKE_BIN" --stamp "$TMPD/trunc.stamp.json" 2>&1)"
CODE=$?
if [ "$CODE" = 5 ]; then pass "truncated stamp is refused (exit 5)"; else fail "truncated stamp should exit 5 (got $CODE)"; fi
expect_contains "$OUT" "truncated stamp names the reason" "unreadable_stamp"

# Successful writes leave no temp file behind (atomic rename consumed it).
if ls "$FAKE_BIN".stamp.json.tmp.* >/dev/null 2>&1 || ls "$TMPD"/evil-*.stamp.json.tmp.* >/dev/null 2>&1 || ls "$TMPD/ok.stamp.json".tmp.* >/dev/null 2>&1; then
  fail "successful write left a temp file behind"
else
  pass "successful writes leave no temp files"
fi

echo
if [ "$FAILS" -ne 0 ]; then
  echo "PERF_GUARD_TEST FAIL checks=$CHECKS fails=$FAILS"
  exit 1
fi
echo "PERF_GUARD_TEST PASS checks=$CHECKS fails=0"
exit 0
