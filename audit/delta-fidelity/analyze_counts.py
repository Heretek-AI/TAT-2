#!/usr/bin/env python3
"""Fail-closed delta-fidelity count reconciliation (issue #76, DF-01/02/03/07).

Compares the headline numbers quoted in AGENTS.md / docs/HANDOFF_NEXT_AGENT.md /
docs/FIDELITY_GAPS.md against the committed gate evidence
(docs/reports/logs/final/{final-run,compile,gate_manifest}.log and
tools/gate_ratchet.json) and checks the COMPARISON_TEMPLATE.md official
observation cells for V6-03 (DF-03) and AU6-01 (DF-07) carry the corrected
contracts.

Exit 0 only when every check passes. Any mismatch prints a `*_diffs=[...]`
list and exits non-zero. The gate-relevant assertion is
`official_observation_diffs==[]` after the V6-03 template correction.

Stdlib only, no Godot, read-only (never touches generated JSON or logs).
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
FINAL = ROOT / "docs" / "reports" / "logs" / "final"
RATCHET = ROOT / "tools" / "gate_ratchet.json"
TEMPLATE = ROOT / "docs" / "reference" / "clip_1795033698901" / "COMPARISON_TEMPLATE.md"

headline_diffs: list[str] = []
official_observation_diffs: list[str] = []


def check(cond: bool, bucket: list[str], msg: str) -> None:
    if not cond:
        bucket.append(msg)


def read(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError as exc:
        headline_diffs.append(f"{path}: unreadable ({exc})")
        return ""


def count_pass_lines(text: str) -> int:
    return sum(1 for ln in text.splitlines() if ln.startswith("PASS:"))


def parse_int(pattern: str, text: str, default=None):
    m = re.search(pattern, text)
    if not m:
        return default
    try:
        return int(m.group(1))
    except (ValueError, IndexError):
        return default


def main() -> int:
    try:
        ratchet = json.loads(RATCHET.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"ANALYZE_COUNTS FAIL: cannot parse gate_ratchet.json ({exc})")
        return 1
    gates = ratchet.get("gates", {})

    compile_log = read(FINAL / "compile.log")
    manifest_log = read(FINAL / "gate_manifest.log")
    final_run_log = read(FINAL / "final-run.log")
    run_tests_log = read(FINAL / "run_tests.log")
    e2e_log_local = read(FINAL / "e2e.log")
    agents = read(ROOT / "AGENTS.md")
    handoff = read(ROOT / "docs" / "HANDOFF_NEXT_AGENT.md")
    fidelity = read(ROOT / "docs" / "FIDELITY_GAPS.md")
    template = read(TEMPLATE)

    # --- DF-02: floors must pin the measured evidence (raise, never lower).
    m = re.search(r"scripts checked: (\d+), broken: (\d+)", compile_log)
    check(m is not None, headline_diffs, "compile.log: marker missing")
    if m:
        check(
            int(m.group(1)) >= int(gates["compile"]["checked"]),
            headline_diffs,
            f"compile.log checked={m.group(1)} below floor "
            f"{gates['compile']['checked']}",
        )
        check(m.group(2) == "0", headline_diffs, "compile.log broken!=0")
    check(
        gates["compile"]["checked"] >= 244,
        headline_diffs,
        f"ratchet compile.checked={gates['compile'].get('checked')} below floor 244",
    )

    m = re.search(
        r"GATE_MANIFEST: tracked=(\d+) reachable=(\d+) retired=(\d+) orphans=(\d+)",
        manifest_log,
    )
    check(m is not None, headline_diffs, "gate_manifest.log: marker missing")
    if m:
        gm = gates["gate_manifest"]
        for i, key in enumerate(("tracked", "reachable", "retired"), start=1):
            check(
                int(m.group(i)) >= int(gm[key]),
                headline_diffs,
                f"manifest {key}={m.group(i)} below floor {gm[key]}",
            )
        check(m.group(4) == "0", headline_diffs, "manifest orphans!=0")
    check(
        gates["gate_manifest"]["tracked"] >= 115,
        headline_diffs,
        f"ratchet gate_manifest.tracked={gates['gate_manifest'].get('tracked')} "
        "below floor 115 (#76 floor raise)",
    )
    check(
        gates["gate_manifest"].get("reachable") >= 76,
        headline_diffs,
        "ratchet gate_manifest.reachable below floor 76 (explicit minimum, #76)",
    )
    check(
        gates["p0b_capture"]["poses"] >= 9,
        headline_diffs,
        f"ratchet p0b_capture.poses={gates['p0b_capture'].get('poses')} "
        "below floor 9 (#144 floor raise)",
    )

    # The master log is truncated by the runner; this gate executes before the
    # closing FINAL_GATES PASS, so an in-progress log is not a missing marker.
    # Pin the runner's own count in that case, and the PASS count once present.
    m = re.search(r"FINAL_GATES PASS .*gates=(\d+)", final_run_log)
    if m:
        check(
            m.group(1) == "72",
            headline_diffs,
            f"final-run gates={m.group(1)} != 72",
        )
    else:
        runner_text = read(ROOT / "build/qa/run_final_gates.sh")
        exp = parse_int(r"EXPECTED_GATES=(\d+)", runner_text)
        check(
            exp == 72,
            headline_diffs,
            "final-run.log has no PASS line yet (runner in flight) and "
            f"runner EXPECTED_GATES={exp} != 72",
        )

    # --- DF-01: headlines must quote the measured values, not older waves.
    for path, text, label in (
        (ROOT / "AGENTS.md", agents, "AGENTS.md"),
        (ROOT / "docs/HANDOFF_NEXT_AGENT.md", handoff, "HANDOFF_NEXT_AGENT.md"),
        (ROOT / "docs/FIDELITY_GAPS.md", fidelity, "FIDELITY_GAPS.md"),
    ):
        _ = path
        check(
            "contract_table_ui.gd:362" not in text,
            headline_diffs,
            f"{label}: stale :362 port-copy citation (#85)",
        )
    # port-copy citation: a cited line number must point at a real line in
    # the source file (no hardcoded :381 literal).
    mct = re.search(r"contract_table_ui\.gd:(\d+)", agents)
    ct_line = int(mct.group(1)) if mct else None
    ct_path = ROOT / "game" / "src" / "ui" / "contract_table_ui.gd"
    ct_ok = False
    if ct_line is not None and ct_path.is_file():
        lines = ct_path.read_text(encoding="utf-8").splitlines()
        if 1 <= ct_line <= len(lines):
            cited = lines[ct_line - 1]
            if ("_display_name_for" in cited) or (
                "Thieves" in cited and "Den" in cited
            ):
                ct_ok = True
    check(
        ct_ok,
        headline_diffs,
        f"AGENTS.md: contract_table_ui.gd citation line {ct_line} "
        f"does not identify the documented port copy",
    )
    # stale :362 must not appear
    check(
        "contract_table_ui.gd:362" not in agents,
        headline_diffs,
        "AGENTS.md: stale :362 port-copy citation (#85)",
    )
    check(
        "59-gate set measured_on `900f8eb`" not in agents,
        headline_diffs,
        "AGENTS.md: stale 59-gate/900f8eb gate table header",
    )
    # compile row: doc number must equal the log-derived number (no literal pin).
    compile_log_checked = parse_int(r"scripts checked: (\d+)", compile_log)
    doc_compile = parse_int(r"\|\s*compile\s*\|\s*(\d+)\s*checked", agents)
    check(
        compile_log_checked is not None
        and doc_compile is not None
        and doc_compile == compile_log_checked,
        headline_diffs,
        f"AGENTS.md: gate table compile row {doc_compile} != log {compile_log_checked}",
    )
    # run_tests headline: doc number must equal the log-derived PASS count.
    runtests_log_pass = count_pass_lines(run_tests_log)
    doc_runtests = parse_int(r"(\d+)\s+PASS", agents)
    check(
        doc_runtests is not None and doc_runtests == runtests_log_pass,
        headline_diffs,
        f"AGENTS.md: run_tests headline {doc_runtests} != log {runtests_log_pass}",
    )
    # E2E headline: doc numbers must equal log-derived passed/total.
    me2 = re.search(r"SUMMARY: fails=0 passed=(\d+) total=(\d+)", e2e_log_local)
    log_e2e_passed = int(me2.group(1)) if me2 else None
    log_e2e_total = int(me2.group(2)) if me2 else None
    doc_e2e = re.search(r"passed=(\d+)\s+total=(\d+)", agents)
    doc_e2e_passed = int(doc_e2e.group(1)) if doc_e2e else None
    doc_e2e_total = int(doc_e2e.group(2)) if doc_e2e else None
    # fallback to X/Y form if no passed= form
    if doc_e2e is None:
        mxy = re.search(r"E2E\s*\**\s*(\d+)/(\d+)", agents)
        if mxy:
            doc_e2e_passed = int(mxy.group(1))
            doc_e2e_total = int(mxy.group(2))
    check(
        log_e2e_passed is not None
        and doc_e2e_passed == log_e2e_passed
        and doc_e2e_total == log_e2e_total,
        headline_diffs,
        f"AGENTS.md: E2E headline {doc_e2e_passed}/{doc_e2e_total} "
        f"!= log {log_e2e_passed}/{log_e2e_total}",
    )
    check(
        "T2=111" in agents,
        headline_diffs,
        "AGENTS.md: E2E tier breakdown must read T2=111 (log has 111 T2 checks "
        "incl. T2-04-C-suffix; 117+111+25+14+22+22=311)",
    )
    check(
        "T2=111" in handoff,
        headline_diffs,
        "HANDOFF: E2E tier breakdown must read T2=111",
    )
    # Thread-1 class: the tier breakdown must sum to the reported total.
    # S2's 22 already include the S2C Cleanout checks (S2-13…S2-22, emitted
    # by e2e_s2_cleanout.gd); a new tier/check must update this probe.
    e2e_log = read(FINAL / "e2e.log")
    tier_counts: dict[str, int] = {}
    for line in e2e_log.splitlines():
        mt = re.match(r"^PASS: \[([A-Za-z0-9]+)-", line)
        if mt:
            tier = mt.group(1)
            tier_counts[tier] = tier_counts.get(tier, 0) + 1
    expected_tiers = {"T1": 117, "T2": 111, "T3": 25, "T4": 14, "S2": 22, "A2": 22}
    check(
        tier_counts == expected_tiers,
        headline_diffs,
        f"e2e.log tier counts {tier_counts} != {expected_tiers}",
    )
    me = re.search(r"SUMMARY: fails=0 passed=(\d+) total=(\d+)", e2e_log)
    check(me is not None, headline_diffs, "e2e.log: SUMMARY marker missing")
    if me:
        check(
            sum(tier_counts.values()) == int(me.group(1)) == int(me.group(2)) == 311,
            headline_diffs,
            f"e2e tier sum {sum(tier_counts.values())} != "
            f"SUMMARY passed={me.group(1)} total={me.group(2)} (want 311)",
        )
    check(
        "135 tracked / 96 reachable / 39 retired" in agents,
        headline_diffs,
        "AGENTS.md: manifest headline != 135/96/39",
    )
    check(
        "bb1fc88` (`main`, PR #84 merge)" not in handoff,
        headline_diffs,
        "HANDOFF: stale tip bb1fc88/PR #84",
    )
    # Review thread: HANDOFF + FIDELITY numbers must be validated too, not
    # just their stale citations. Only current headline lines are pinned;
    # dated historical wave records are exempt.
    for token in (
        "**264 checked, 0 broken**",
        "**357 PASS**",
        "passed=311 total=311",
        "`135 tracked / 96 reachable / 39 retired / 0 orphans`",
        "**12664/12703**",
        "T2=111",
    ):
        check(
            token in handoff,
            headline_diffs,
            f"HANDOFF: current headline {token!r} missing",
        )
    check(
        re.search(r"\*\*Current tip:\*\* `[0-9a-f]{7,40}`", handoff) is not None,
        headline_diffs,
        "HANDOFF: Current tip is missing or not a commit SHA",
    )
    check(
        "two stale under-pins" not in handoff,
        headline_diffs,
        "HANDOFF: stale under-pin note still present",
    )
    for token in (
        "72/72 gates exit 0",
        "compile **264/0**",
        "run_tests **357**",
        "E2E **311/311**",
        "**135**/96/39/0",
        "**12664/12703**",
    ):
        check(
            token in fidelity,
            headline_diffs,
            f"FIDELITY: current headline {token!r} missing",
        )
    for token, label in (
        ("Floors unchanged", "FIDELITY"),
        ("gamma + docs lanes left unmerged", "FIDELITY/HANDOFF"),
    ):
        check(
            token not in fidelity and token not in handoff,
            headline_diffs,
            f"{label}: stale note {token!r} still present",
        )

    # --- DF-03: V6-03 official cell carries the corrected one-beam contract.
    v6 = next((ln for ln in template.splitlines() if ln.startswith("| V6-03 ")), "")
    check(v6 != "", official_observation_diffs, "V6-03 row missing")
    if v6:
        official = v6.split("|")[4] if v6.count("|") >= 5 else ""
        # Review thread: validate the CURRENT observation separately from the
        # historical erratum, or flipping "one" to "two" still passes.
        current, _, erratum = official.partition("The earlier")
        check(
            "one crisp horizontal white volumetric beam" in current,
            official_observation_diffs,
            "V6-03 current observation lacks the singular one-beam contract",
        )
        check(
            "17.8" in current and "40.0" in current,
            official_observation_diffs,
            "V6-03 current observation lacks the corrected 17.8%/40.0% contract",
        )
        check(
            "40.0–40.5" in current or "40.0-40.5" in current,
            official_observation_diffs,
            "V6-03 current observation lacks the 40.0–40.5% band",
        )
        check(
            re.search(r"(?i)\btwo\b", current) is None,
            official_observation_diffs,
            "V6-03 current observation mentions two beams (want exactly one)",
        )
        check(
            "y~56%" not in current,
            official_observation_diffs,
            "V6-03 current observation asserts the retracted y~56% contract",
        )
        # Built-in negative control (review #151): the one→two mutation of
        # the live cell must be rejected by the predicates above. Runs only
        # when the live cell passes, so it proves strictness, not content.
        if not [d for d in official_observation_diffs if d.startswith("V6-03")]:
            mutated = current.replace(
                "one crisp horizontal white volumetric beam",
                "two crisp horizontal white volumetric beams",
                1,
            )
            rejected = (
                "one crisp horizontal white volumetric beam" not in mutated
                or re.search(r"(?i)\btwo\b", mutated) is not None
            )
            check(
                rejected,
                official_observation_diffs,
                "V6-03 self-test: one→two mutation not rejected (checks too weak)",
            )
        check(
            "Corrected 2026-11-27" in official,
            official_observation_diffs,
            "V6-03 cell lacks the 2026-11-27 erratum date",
        )

    # --- DF-07: AU6-01 names the exact missing spawn event/trigger.
    au = next((ln for ln in template.splitlines() if ln.startswith("| AU6-01 ")), "")
    check(au != "", official_observation_diffs, "AU6-01 row missing")
    if au:
        rationale = au.split("|")[-2] if au.count("|") >= 5 else ""
        for token in ("main_quest_intro", "caller: none", "vo_director.gd", "288"):
            check(
                token in rationale,
                official_observation_diffs,
                f"AU6-01 rationale lacks {token!r} (DF-07)",
            )

    print(f"official_observation_diffs={official_observation_diffs}")
    print(f"headline_diffs={headline_diffs}")
    if headline_diffs or official_observation_diffs:
        print(
            f"ANALYZE_COUNTS FAIL: "
            f"{len(headline_diffs)} headline + "
            f"{len(official_observation_diffs)} official-observation diffs"
        )
        return 1
    print(
        "ANALYZE_COUNTS PASS: headlines match committed evidence, "
        "V6-03/AU6-01 contracts current"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
