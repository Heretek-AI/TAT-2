#!/usr/bin/env python3
"""G3 anti-vacuity static lint (Cycle-4 lane G; gate_hardening_plan.md §3).

The 122-task runner proves self-consistency (logs <-> floors). This lint adds
the missing "can this test fail?" layer over game/tests/**/*.gd, static and
offline (no Godot, no extracted data):

  1a assertion density -- for every ratchet gate carrying a `checks` floor,
     compare the floor against the suite's estimated executed assertions
     (assertion sites x statically-known literal loop multiplicity). Flag
     floor > 2x estimate (plan §3.1a placeholder-inflation signature).
     Reported as a review list: loop multiplicity is an estimate, so a
     density flag alone does not prove vacuity.
  1b substring-pin ratio -- an assertion site whose condition span contains
     .find( / .contains( / begins_with( / ends_with( pins source TEXT, not
     behaviour (F06-37 pattern, test_wave2_ai_p1.gd). Flag suites where
     >50% of assertion sites are substring pins AND no behavioural
     assertion site exists. A suite whose EVERY assertion is a substring
     pin can never observe a behaviour regression -> vacuous.
  1c mock-path usage -- suites defining/instantiating Mock*/Fake*/Stub*
     classes whose stripped name matches a production subject the same
     suite loads (plan §3.1c name-match heuristic). Review list only.
  zero-assertion leg -- a reachable suite with no assertion site at all
     (assert / local check-helper calls / require calls / passed|fails
     tallies / FAIL-print-then-quit(1) exits) cannot fail by construction
     -> vacuous.

Floor contract (plan §3): `ANTI_VACUITY PASS suites=N vacuous=0` on stdout
iff vacuous == 0; otherwise `ANTI_VACUITY FAIL suites=N vacuous=M` plus one
violation line per flagged suite, exit 1. `vacuous` counts the zero-assertion
and substring-only legs. Layer 3 (discriminating-input / F06-90 signature)
and layer 2 (mutation spot-checks) are deliberately NOT implemented here;
see plan §3.2/§3.3.

Suite universe: every game/tests/**/*.gd except (i) retired tests named in
build/qa/retired_tests.txt, (ii) the two dispatcher entry points
(run_tests.gd, e2e/run_e2e_tests.gd -- they assert through child suites),
and (iii) shared helpers (a file whose assertion helper is called from a
file that does not define it, e.g. e2e/e2e_helpers.gd's `require`).
Run: python3 build/qa/test_anti_vacuity.py  (exit 0 iff vacuous == 0)
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TESTS_DIR = ROOT / "game" / "tests"
RETIRED_LIST = ROOT / "build" / "qa" / "retired_tests.txt"
RATCHET = ROOT / "tools" / "gate_ratchet.json"

ENTRY_POINTS = {"game/tests/run_tests.gd", "game/tests/e2e/run_e2e_tests.gd"}

HELPER_NAME_RE = re.compile(r"(?i)(check|assert|expect|require|verify)")
SUBSTRING_RE = re.compile(r"\.(find|findn|contains|begins_with|ends_with)\s*\(")
DEF_RE = re.compile(r"^\s*(?:static\s+)?func\s+(_?\w+)\s*\(", re.MULTILINE)
TALLY_RE = re.compile(r"\b(?:passed|fails|checks)\s*\+=")
FAIL_PRINT_RE = re.compile(r"(?:print|printerr)\s*\(")
FAIL_TOKEN_RE = re.compile(r"\bFAIL\b")
QUIT1_RE = re.compile(r"\bquit\s*\(\s*1\s*\)")
TERNARY_QUIT_RE = re.compile(r"quit\s*\(\s*0\s+if\b[^\n]*else\s+1\s*\)")
# gdUnit4 framework assertions (assert_str/assert_float/assert_bool/
# assert_that/assert_int/assert_vector/...). These are first-class failing
# assertion sites in gdunit/ suites, not helper defs: every call counts,
# and a gdUnit suite with zero of them cannot fail by construction.
GDUNIT_ASSERT_RE = re.compile(
    r"\bassert_(?:str|float|int|bool|vector\d*|rect\d*|array|dict|error|"
    r"signal|that|object|callable|exception|file_exists|is_equal|"
    r"begins_with|contains|not_equal|greater|less)\w*\s*\("
)
MOCK_CLASS_RE = re.compile(
    r"^\s*class\s+(\w*(?:Mock|Fake|Stub)\w*)\s*(?:extends|:)\s*$", re.MULTILINE
)
MOCK_NEW_RE = re.compile(r"\b(\w*(?:Mock|Fake|Stub)\w*)\s*\.\s*new\s*\(")
SRC_REF_RE = re.compile(r'["\']res://src/[^"\']+\.(?:gd|tscn)["\']')
LOOP_RE = re.compile(
    r"^(\s*)for\s+\w+(?:\s*,\s*\w+)?\s+in\s+(?:range\(\s*(-?\d+)\s*(?:,\s*(-?\d+)\s*)?\)|\[([^\]]*)\])"
)


def strip_gdscript_comments(text: str) -> str:
    """Drop `# ...` comments, keeping `#` inside string literals (per line)."""
    out: list[str] = []
    for line in text.splitlines():
        buf: list[str] = []
        quote = ""
        i = 0
        while i < len(line):
            ch = line[i]
            if quote:
                buf.append(ch)
                if ch == "\\" and i + 1 < len(line):
                    buf.append(line[i + 1])
                    i += 2
                    continue
                if ch == quote:
                    quote = ""
            elif ch in "\"'":
                quote = ch
                buf.append(ch)
            elif ch == "#":
                break
            else:
                buf.append(ch)
            i += 1
        out.append("".join(buf))
    return "\n".join(out)


def call_spans(text: str, names: list[str]) -> list[tuple[int, int]]:
    """Balanced-paren spans (start, end) of calls to any name in `names`."""
    spans: list[tuple[int, int]] = []
    if not names:
        return spans
    pat = re.compile(r"\b(?:" + "|".join(re.escape(n) for n in names) + r")\s*\(")
    for m in pat.finditer(text):
        start = m.start()
        # skip the definition itself (`func name(`)
        line_start = text.rfind("\n", 0, start) + 1
        if re.match(r"\s*func\s+", text[line_start:start]):
            continue
        depth = 0
        quote = ""
        i = m.end() - 1
        while i < len(text):
            ch = text[i]
            if quote:
                if ch == "\\":
                    i += 1
                elif ch == quote:
                    quote = ""
            elif ch in "\"'":
                quote = ch
            elif ch == "(":
                depth += 1
            elif ch == ")":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        spans.append((start, max(i, start)))
    return spans


def loop_multipliers(lines: list[str]) -> list[int]:
    """Per-line literal loop multiplicity (product of enclosing for-loops).

    Only statically-known bounds count: range(N), range(A, B), single-line
    list literals. while loops and unknown iterables contribute x1 (the
    estimate stays a lower bound, never an over-claim).
    """
    mults: list[int] = []
    stack: list[tuple[int, int]] = []  # (indent, multiplier)
    for line in lines:
        stripped = line.lstrip()
        indent = len(line) - len(stripped)
        while stack and indent <= stack[-1][0] and stripped:
            stack.pop()
        m = LOOP_RE.match(line)
        prod = 1
        for _, v in stack:
            prod *= v
        mults.append(min(prod, 512))
        if m:
            if m.group(2) is not None:
                lo = int(m.group(2))
                bound = int(m.group(3)) - lo if m.group(3) is not None else lo
                count = max(bound, 1)
            else:
                body = (m.group(4) or "").strip()
                count = (body.count(",") + 1) if body else 0
                count = max(count, 1)
            stack.append((indent, min(count, 512)))
    return mults


def analyse(text: str, extra_names: list[str] | None = None) -> dict:
    """Assertion-site census for one suite source (comments stripped).

    `extra_names` are sole-owner helper names defined in ONE other file but
    called here (e2e tier suites calling e2e_helpers.require via injection);
    those call sites are assertions in this suite.
    """
    helpers = [n for n in DEF_RE.findall(text) if HELPER_NAME_RE.search(n)]
    spans = call_spans(text, helpers + list(extra_names or []))
    spans += call_spans(text, ["assert"])
    seen: set[int] = set()
    uniq: list[tuple[int, int]] = []
    for s, e in spans:
        if s not in seen:
            seen.add(s)
            uniq.append((s, e))
    lines = text.splitlines()
    lines_starts = []
    off = 0
    for ln in lines:
        lines_starts.append(off)
        off += len(ln) + 1

    def line_of(pos: int) -> int:
        lo, hi = 0, len(lines_starts)
        while lo + 1 < hi:
            mid = (lo + hi) // 2
            if lines_starts[mid] <= pos:
                lo = mid
            else:
                hi = mid
        return lo

    mults = loop_multipliers(lines)
    substring = 0
    estimated = 0
    for s, e in uniq:
        if SUBSTRING_RE.search(text[s : e + 1]):
            substring += 1
        estimated += mults[line_of(s)]
    tally = len(TALLY_RE.findall(text))
    # gdUnit4 framework assertions are real failing sites (gdunit/ dir).
    gdunit_sites = len(GDUNIT_ASSERT_RE.findall(text))
    # FAIL-print-then-quit(1) exits and ternary PASS/FAIL quits are assertion
    # sites too (probe_guard_positions / probe_door_walk idiom). The FAIL
    # token may sit on a continuation line of a multi-line printerr( call
    # (probe_npr / probe_viewmodel_truth idiom), so match the print/printerr
    # opener and require the FAIL token anywhere within its argument span
    # (25 lines back from the quit covers the longest shipped form) --
    # widening the line window, never the token: a bare "FAIL" in a comment
    # or string name without a preceding print stays uncounted.
    fail_exits = 0
    for i, ln in enumerate(lines):
        if QUIT1_RE.search(ln):
            window = "\n".join(lines[max(0, i - 25) : i])
            if FAIL_PRINT_RE.search(window) and FAIL_TOKEN_RE.search(window):
                fail_exits += 1
        elif TERNARY_QUIT_RE.search(ln):
            fail_exits += 1
    sites = len(uniq)
    return {
        "helpers": helpers,
        "sites": sites + gdunit_sites,
        "substring": substring,
        "estimated": estimated + tally + fail_exits + gdunit_sites,
        "tally": tally,
        "fail_exits": fail_exits,
        "gdunit_sites": gdunit_sites,
    }


def retired_set() -> set[str]:
    out: set[str] = set()
    if RETIRED_LIST.is_file():
        for raw in RETIRED_LIST.read_text().splitlines():
            line = raw.strip()
            if line and not line.startswith("#"):
                out.add(line.split("\t")[0].strip())
    return out


def mock_subjects(text: str) -> tuple[list[str], list[str]]:
    mocks = sorted(set(MOCK_CLASS_RE.findall(text)) | set(MOCK_NEW_RE.findall(text)))
    subjects: list[str] = []
    for ref in SRC_REF_RE.findall(text):
        name = Path(ref.strip("\"'")).stem.lower()
        subjects.append(name)
    return mocks, subjects


def normalise_mock(name: str) -> str:
    n = name.lower()
    for affix in ("mock", "fake", "stub"):
        if n.startswith(affix):
            n = n[len(affix) :]
        if n.endswith(affix):
            n = n[: -len(affix)]
    return n.strip("_")


def main() -> int:
    files = sorted(TESTS_DIR.rglob("*.gd"))
    rel = {p: str(p.relative_to(ROOT)) for p in files}
    retired = retired_set()
    texts: dict[str, str] = {}
    for p in files:
        texts[rel[p]] = strip_gdscript_comments(p.read_text(errors="replace"))
    # Shared helpers: SOLE definers of an assertion helper that other suites
    # call without defining it themselves (e2e_helpers.require <- tier
    # suites). A name defined per-suite (`_check` in ~180 suites) is not a
    # shared helper -- sole ownership is what makes a file a helper.
    definers: dict[str, set[str]] = {}
    local = {r: analyse(t) for r, t in texts.items()}
    for r, c in local.items():
        for name in c["helpers"]:
            definers.setdefault(name, set()).add(r)
    helper_files: set[str] = set()
    foreign: dict[str, list[str]] = {r: [] for r in texts}
    for name, owners in definers.items():
        if len(owners) != 1:
            continue
        owner = next(iter(owners))
        callers = [
            r
            for r, t in texts.items()
            if r != owner and re.search(r"\b" + re.escape(name) + r"\s*\(", t)
        ]
        if callers:
            helper_files.add(owner)
            for r in callers:
                foreign[r].append(name)
    census = {r: analyse(t, foreign[r]) for r, t in texts.items()}

    # Fixture providers: files only preload()-ed as support objects by a
    # suite (e.g. test_wave2_fix_b_smoke.gd) never run as suites themselves.
    provider_files: set[str] = set()
    for r, t in texts.items():
        for ref in re.findall(
            r"(?:load|preload)\s*\(\s*[\"'](res://tests/[^\"']+\.gd)[\"']", t
        ):
            provider = "game/" + ref[len("res://") :]
            if provider in texts and provider != r:
                provider_files.add(provider)
    helper_files |= provider_files

    suites: list[str] = []
    for p in files:
        r = rel[p]
        if r in retired or r in ENTRY_POINTS or r in helper_files:
            continue
        suites.append(r)

    vacuous: list[str] = []
    heavy: list[str] = []
    mocks: list[str] = []
    for r in suites:
        c = census[r]
        if c["estimated"] == 0:
            vacuous.append(f"ANTI_VACUITY_VACUOUS {r} reason=zero_assertions sites=0")
            continue
        if c["sites"] > 0 and c["substring"] == c["sites"]:
            vacuous.append(
                f"ANTI_VACUITY_VACUOUS {r} reason=substring_only "
                f"ratio=1.00 sites={c['sites']} substring={c['substring']}"
            )
        elif c["sites"] > 0 and c["substring"] * 2 > c["sites"]:
            heavy.append(
                f"ANTI_VACUITY_HEAVY {r} ratio={c['substring'] / c['sites']:.2f} "
                f"sites={c['sites']} substring={c['substring']}"
            )
        mlist, subjects = mock_subjects(texts[r])
        for mk in mlist:
            base = normalise_mock(mk)
            if len(base) < 3:
                continue
            for subj in subjects:
                if (
                    base in subj.replace("_", "")
                    or subj.replace("_", "") in base
                    or base == subj
                ):
                    mocks.append(
                        f"ANTI_VACUITY_MOCK_REVIEW {r} mock={mk} subject={subj}"
                    )
                    break

    # 1a density vs ratchet checks floors (exact stem match only).
    density: list[str] = []
    try:
        gates = json.loads(RATCHET.read_text()).get("gates") or {}
    except (OSError, json.JSONDecodeError):
        gates = {}
    by_stem: dict[str, list[str]] = {}
    for r in suites:
        by_stem.setdefault(Path(r).stem, []).append(r)
    for gate in sorted(gates):
        floor = (gates.get(gate) or {}).get("checks")
        if not isinstance(floor, int) or isinstance(floor, bool):
            continue
        targets = by_stem.get(gate)
        if not targets:
            continue
        est = sum(census[t]["estimated"] for t in targets)
        if est > 0 and floor > 2 * est:
            density.append(
                f"ANTI_VACUITY_DENSITY {gate} floor_checks={floor} estimated={est} "
                f"suites={','.join(targets)}"
            )

    print(
        f"ANTI_VACUITY_SCAN files={len(files)} suites={len(suites)} "
        f"helpers={len(helper_files)} retired={len(retired & set(rel.values()))} "
        f"entries={len(ENTRY_POINTS)}"
    )
    for line in vacuous + heavy + density + sorted(set(mocks)):
        print(line)
    if vacuous:
        print(f"ANTI_VACUITY FAIL suites={len(suites)} vacuous={len(vacuous)}")
        return 1
    print(f"ANTI_VACUITY PASS suites={len(suites)} vacuous=0")
    return 0


if __name__ == "__main__":
    sys.exit(main())
