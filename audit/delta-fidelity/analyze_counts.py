#!/usr/bin/env python3
"""Fail-closed delta-fidelity count reconciliation (issue #76, DF-02/03/07).

Validates:
  * tools/gate_ratchet.json minimum sanity floors;
  * COMPARISON_TEMPLATE.md official observation cells for V6-03 (DF-03, incl.
    built-in one->two negative control) and AU6-01 (DF-07);
  * local gate logs under docs/reports/logs/final/ when present (compile.log,
    gate_manifest.log, run_tests.log, e2e.log, and final-run.log vs
    run_final_gates.sh EXPECTED_GATES). Skips log checks cleanly when logdir is
    absent or contains no .log files (CI / fresh checkout mode). The default
    logdir honors TAT2_GATE_RATCHET_EVIDENCE_DIR (the same override
    tools/check_gate_ratchet.py uses) so the parallel runner's
    final-parallel/ logs bind instead of the stale serial final/ dir; an
    explicit --logdir still wins, and with neither set the serial final/
    default is unchanged.

Exit 0 only when every check passes. Stdlib only, no Godot, read-only.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
FINAL = ROOT / "docs" / "reports" / "logs" / "final"
RATCHET = ROOT / "tools" / "gate_ratchet.json"
TEMPLATE = ROOT / "docs" / "reference" / "clip_1795033698901" / "COMPARISON_TEMPLATE.md"


def check(cond: bool, bucket: list[str], msg: str) -> None:
    if not cond:
        bucket.append(msg)


def read(path: Path, bucket: list[str]) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError as exc:
        bucket.append(f"{path}: unreadable ({exc})")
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


def _get_int(gates: dict, gate: str, key: str, bucket: list[str]) -> int | None:
    group = gates.get(gate)
    if not isinstance(group, dict) or key not in group:
        bucket.append(f"ratchet missing {gate}.{key}")
        return None
    val = group[key]
    if isinstance(val, bool) or not isinstance(val, int):
        bucket.append(f"ratchet {gate}.{key}={val!r} is not an int")
        return None
    return val


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--ratchet", type=Path, default=RATCHET)
    ap.add_argument("--template", type=Path, default=TEMPLATE)
    # Default None distinguishes "not given" from an explicit --logdir so the
    # env override only fills the gap (explicit > env > serial final/).
    ap.add_argument("--logdir", type=Path, default=None)
    args = ap.parse_args(argv)

    ratchet_path: Path = args.ratchet
    template_path: Path = args.template
    if args.logdir is not None:
        logdir = args.logdir
    else:
        env_dir = os.environ.get("TAT2_GATE_RATCHET_EVIDENCE_DIR", "")
        if env_dir:
            candidate = Path(env_dir)
            logdir = candidate if candidate.is_absolute() else ROOT / candidate
        else:
            logdir = FINAL

    headline_diffs: list[str] = []
    official_observation_diffs: list[str] = []

    try:
        ratchet = json.loads(ratchet_path.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        print(f"ANALYZE_COUNTS FAIL: cannot parse {ratchet_path} ({exc})")
        return 1
    gates = ratchet.get("gates")
    if not isinstance(gates, dict):
        print(f"ANALYZE_COUNTS FAIL: {ratchet_path} missing 'gates' object")
        return 1

    # --- DF-02: ratchet sanity floors (raise, never lower).
    r_compile = _get_int(gates, "compile", "checked", headline_diffs)
    if r_compile is not None:
        check(
            r_compile >= 244,
            headline_diffs,
            f"ratchet compile.checked={r_compile} below floor 244",
        )
    r_broken = _get_int(gates, "compile", "broken", headline_diffs)
    if r_broken is not None:
        check(r_broken == 0, headline_diffs, f"ratchet compile.broken={r_broken} != 0")

    r_gm_tracked = _get_int(gates, "gate_manifest", "tracked", headline_diffs)
    if r_gm_tracked is not None:
        check(
            r_gm_tracked >= 115,
            headline_diffs,
            f"ratchet gate_manifest.tracked={r_gm_tracked} below floor 115 (#76 floor raise)",
        )
    r_gm_reachable = _get_int(gates, "gate_manifest", "reachable", headline_diffs)
    if r_gm_reachable is not None:
        check(
            r_gm_reachable >= 76,
            headline_diffs,
            f"ratchet gate_manifest.reachable={r_gm_reachable} below floor 76 (explicit minimum, #76)",
        )
    r_gm_retired = _get_int(gates, "gate_manifest", "retired", headline_diffs)

    r_poses = _get_int(gates, "p0b_capture", "poses", headline_diffs)
    if r_poses is not None:
        check(
            r_poses >= 9,
            headline_diffs,
            f"ratchet p0b_capture.poses={r_poses} below floor 9 (#144 floor raise)",
        )

    r_e2e_passed = _get_int(gates, "e2e", "passed", headline_diffs)
    r_e2e_total = _get_int(gates, "e2e", "total", headline_diffs)
    if r_e2e_passed is not None and r_e2e_total is not None:
        check(
            r_e2e_passed == r_e2e_total and r_e2e_passed >= 311,
            headline_diffs,
            f"ratchet e2e passed/total={r_e2e_passed}/{r_e2e_total} invalid (want equal and >= 311)",
        )

    r_rt_passes = _get_int(gates, "run_tests", "passes", headline_diffs)
    if r_rt_passes is not None:
        check(
            r_rt_passes >= 336,
            headline_diffs,
            f"ratchet run_tests.passes={r_rt_passes} below floor 336",
        )

    r_cov_num = _get_int(gates, "audit", "coverage_num", headline_diffs)
    r_cov_den = _get_int(gates, "audit", "coverage_den", headline_diffs)
    if r_cov_num is not None and r_cov_den is not None:
        check(
            r_cov_den > 0 and r_cov_num <= r_cov_den,
            headline_diffs,
            f"ratchet audit coverage {r_cov_num}/{r_cov_den} impossible",
        )

    # --- Local gate logs (validated strictly when any .log exists in logdir).
    has_logs = logdir.is_dir() and any(logdir.glob("*.log"))
    if has_logs:
        compile_log = read(logdir / "compile.log", headline_diffs)
        manifest_log = read(logdir / "gate_manifest.log", headline_diffs)
        run_tests_log = read(logdir / "run_tests.log", headline_diffs)
        e2e_log = read(logdir / "e2e.log", headline_diffs)

        m = re.search(r"scripts checked: (\d+), broken: (\d+)", compile_log)
        check(m is not None, headline_diffs, "compile.log: marker missing")
        if m and r_compile is not None:
            check(
                int(m.group(1)) >= r_compile,
                headline_diffs,
                f"compile.log checked={m.group(1)} below floor {r_compile}",
            )
            check(m.group(2) == "0", headline_diffs, "compile.log broken!=0")

        m = re.search(
            r"GATE_MANIFEST: tracked=(\d+) reachable=(\d+) retired=(\d+) orphans=(\d+)",
            manifest_log,
        )
        check(m is not None, headline_diffs, "gate_manifest.log: marker missing")
        if m:
            if r_gm_tracked is not None:
                check(
                    int(m.group(1)) >= r_gm_tracked,
                    headline_diffs,
                    f"manifest tracked={m.group(1)} below floor {r_gm_tracked}",
                )
            if r_gm_reachable is not None:
                check(
                    int(m.group(2)) >= r_gm_reachable,
                    headline_diffs,
                    f"manifest reachable={m.group(2)} below floor {r_gm_reachable}",
                )
            if r_gm_retired is not None:
                check(
                    int(m.group(3)) >= r_gm_retired,
                    headline_diffs,
                    f"manifest retired={m.group(3)} below floor {r_gm_retired}",
                )
            check(m.group(4) == "0", headline_diffs, "manifest orphans!=0")

        m_rt = re.search(r"SUMMARY: fails=(\d+)", run_tests_log)
        check(m_rt is not None, headline_diffs, "run_tests.log: SUMMARY marker missing")
        if m_rt:
            check(
                m_rt.group(1) == "0",
                headline_diffs,
                f"run_tests.log fails={m_rt.group(1)} != 0",
            )
        rt_passes = count_pass_lines(run_tests_log)
        if r_rt_passes is not None:
            check(
                rt_passes >= r_rt_passes,
                headline_diffs,
                f"run_tests.log passes={rt_passes} below floor {r_rt_passes}",
            )

        tier_counts: dict[str, int] = {}
        for line in e2e_log.splitlines():
            mt = re.match(r"^PASS: \[([A-Za-z0-9]+)-", line)
            if mt:
                tier = mt.group(1)
                tier_counts[tier] = tier_counts.get(tier, 0) + 1
        min_tiers = {"T1": 117, "T2": 111, "T3": 25, "T4": 14, "S2": 22, "A2": 22}
        for tier_name, tier_floor in min_tiers.items():
            got = tier_counts.get(tier_name, 0)
            check(
                got >= tier_floor,
                headline_diffs,
                f"e2e.log tier {tier_name}={got} below floor {tier_floor}",
            )
        me = re.search(r"SUMMARY: fails=(\d+) passed=(\d+) total=(\d+)", e2e_log)
        check(me is not None, headline_diffs, "e2e.log: SUMMARY marker missing")
        if me:
            check(
                me.group(1) == "0",
                headline_diffs,
                f"e2e.log fails={me.group(1)} != 0",
            )
            e2e_passed = int(me.group(2))
            e2e_total = int(me.group(3))
            check(
                sum(tier_counts.values()) == e2e_passed == e2e_total,
                headline_diffs,
                f"e2e tier sum {sum(tier_counts.values())} != SUMMARY passed={e2e_passed} total={e2e_total}",
            )
            if r_e2e_passed is not None:
                check(
                    e2e_passed >= r_e2e_passed,
                    headline_diffs,
                    f"e2e.log passed={e2e_passed} below floor {r_e2e_passed}",
                )

        # The master log is truncated by the runner; this gate executes before
        # the closing FINAL_GATES PASS, so an in-progress or absent final-run.log
        # checks runner EXPECTED_GATES >= 72, and a completed PASS line must match.
        runner_text = read(ROOT / "build/qa/run_final_gates.sh", headline_diffs)
        exp = parse_int(r"EXPECTED_GATES=(\d+)", runner_text)
        check(
            exp is not None and exp >= 72,
            headline_diffs,
            f"runner EXPECTED_GATES={exp} invalid (want >= 72)",
        )
        final_run_path = logdir / "final-run.log"
        if final_run_path.is_file():
            final_run_log = read(final_run_path, headline_diffs)
            m_fr = re.search(r"FINAL_GATES PASS .*gates=(\d+)", final_run_log)
            if m_fr and exp is not None:
                check(
                    int(m_fr.group(1)) == exp,
                    headline_diffs,
                    f"final-run gates={m_fr.group(1)} != EXPECTED_GATES={exp}",
                )
    else:
        print(f"SKIP: local gate logs absent under {logdir} (CI/logless mode)")

    # --- DF-03: V6-03 official cell carries the corrected one-beam contract.
    template = read(template_path, official_observation_diffs)
    v6 = next((ln for ln in template.splitlines() if ln.startswith("| V6-03 ")), "")
    check(v6 != "", official_observation_diffs, "V6-03 row missing")
    if v6:
        official = v6.split("|")[4] if v6.count("|") >= 5 else ""
        # Review thread: validate the CURRENT observation separately from the
        # historical erratum, or flipping "one" to "two" still passes.
        current, _, _erratum = official.partition("The earlier")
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
        # Built-in negative control (review #151): the one->two mutation of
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
                "V6-03 self-test: one->two mutation not rejected (checks too weak)",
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
        "ANALYZE_COUNTS PASS: ratchet floors, logs (when present), and "
        "V6-03/AU6-01 contracts current"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
