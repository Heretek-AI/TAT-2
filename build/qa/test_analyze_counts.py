#!/usr/bin/env python3
"""Fail-closed tests for audit/delta-fidelity/analyze_counts.py (no Godot).

Uses temporary copies via --ratchet, --template, and --logdir; never mutates
AGENTS.md or any tracked file.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SCRIPT = ROOT / "audit" / "delta-fidelity" / "analyze_counts.py"
RATCHET = ROOT / "tools" / "gate_ratchet.json"
TEMPLATE = (
    ROOT / "docs" / "reference" / "clip_1795033698901" / "COMPARISON_TEMPLATE.md"
)

fails = 0
checks = 0


def ok(label: str) -> None:
    global checks
    checks += 1
    print(f"PASS {label}")


def fail(msg: str) -> None:
    global checks, fails
    checks += 1
    fails += 1
    print(f"FAIL: {msg}", file=sys.stderr)


def run(*extra_args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [sys.executable, str(SCRIPT), *extra_args],
        capture_output=True,
        text=True,
        cwd=ROOT,
    )


def write_valid_logs(logdir: Path, ratchet: dict) -> None:
    g = ratchet["gates"]
    compile_checked = int(g["compile"]["checked"])
    gm = g["gate_manifest"]
    rt_passes = int(g["run_tests"]["passes"])
    e2e_passed = int(g["e2e"]["passed"])

    logdir.mkdir(parents=True, exist_ok=True)
    (logdir / "compile.log").write_text(
        f"scripts checked: {compile_checked}, broken: 0\n",
        encoding="utf-8",
    )
    (logdir / "gate_manifest.log").write_text(
        f"GATE_MANIFEST: tracked={gm['tracked']} reachable={gm['reachable']} "
        f"retired={gm['retired']} orphans=0\n",
        encoding="utf-8",
    )
    rt_lines = [f"PASS: suite_{i}" for i in range(rt_passes)]
    rt_lines.append("SUMMARY: fails=0")
    (logdir / "run_tests.log").write_text("\n".join(rt_lines) + "\n", encoding="utf-8")

    # Populate tier lines summing cleanly to e2e_passed.
    tier_counts = {"T1": 117, "T2": 111, "T3": 25, "T4": 14, "S2": 22, "A2": 22}
    base_sum = sum(tier_counts.values())
    if e2e_passed > base_sum:
        tier_counts["T1"] += e2e_passed - base_sum
    e2e_lines = []
    for tier, count in tier_counts.items():
        for i in range(1, count + 1):
            e2e_lines.append(f"PASS: [{tier}-{i:02d}] synthetic")
    e2e_lines.append(f"SUMMARY: fails=0 passed={e2e_passed} total={e2e_passed}")
    (logdir / "e2e.log").write_text("\n".join(e2e_lines) + "\n", encoding="utf-8")


def main() -> int:
    ratchet_data = json.loads(RATCHET.read_text(encoding="utf-8"))
    template_text = TEMPLATE.read_text(encoding="utf-8")

    # 1. Happy path on live repo.
    r = run()
    if r.returncode == 0:
        ok("happy_path")
    else:
        fail(f"happy_path non-zero: {r.stdout + r.stderr}")

    with tempfile.TemporaryDirectory(prefix="tat2-analyze-counts-") as tmp_str:
        tmp = Path(tmp_str)
        empty_logdir = tmp / "empty_logs"
        empty_logdir.mkdir()
        absent_logdir = tmp / "absent_logs"

        # 2. Absent and empty --logdir pass cleanly.
        r_empty = run("--logdir", str(empty_logdir))
        if r_empty.returncode == 0:
            ok("empty_logdir_passes")
        else:
            fail(f"empty_logdir failed: {r_empty.stdout + r_empty.stderr}")

        r_absent = run("--logdir", str(absent_logdir))
        if r_absent.returncode == 0:
            ok("absent_logdir_passes")
        else:
            fail(f"absent_logdir failed: {r_absent.stdout + r_absent.stderr}")

        # 3. Below-floor ratchet rejected.
        bad_ratchet = json.loads(json.dumps(ratchet_data))
        bad_ratchet["gates"]["compile"]["checked"] = 200
        bad_ratchet_path = tmp / "bad_ratchet.json"
        bad_ratchet_path.write_text(json.dumps(bad_ratchet), encoding="utf-8")
        r_rat = run("--ratchet", str(bad_ratchet_path), "--logdir", str(absent_logdir))
        if r_rat.returncode != 0:
            ok("below_floor_ratchet_rejected")
        else:
            fail(f"below_floor_ratchet accepted: {r_rat.stdout + r_rat.stderr}")

        # 4. V6-03 mutation rejected.
        v6_old = "one crisp horizontal white volumetric beam"
        if v6_old not in template_text:
            fail("V6-03 target text not found in COMPARISON_TEMPLATE.md")
        else:
            bad_v6 = tmp / "template_v6.md"
            bad_v6.write_text(
                template_text.replace(v6_old, "two crisp horizontal white volumetric beams", 1),
                encoding="utf-8",
            )
            r_v6 = run("--template", str(bad_v6), "--logdir", str(absent_logdir))
            if r_v6.returncode != 0:
                ok("v6_03_mutation_rejected")
            else:
                fail(f"V6-03 mutation accepted: {r_v6.stdout + r_v6.stderr}")

        # 5. AU6-01 mutation rejected.
        if "main_quest_intro" not in template_text:
            fail("AU6-01 target text not found in COMPARISON_TEMPLATE.md")
        else:
            bad_au = tmp / "template_au.md"
            bad_au.write_text(
                template_text.replace("main_quest_intro", "removed_cue", 1),
                encoding="utf-8",
            )
            r_au = run("--template", str(bad_au), "--logdir", str(absent_logdir))
            if r_au.returncode != 0:
                ok("au6_01_mutation_rejected")
            else:
                fail(f"AU6-01 mutation accepted: {r_au.stdout + r_au.stderr}")

        # 6. Valid populated temp --logdir passes.
        valid_logdir = tmp / "valid_logs"
        write_valid_logs(valid_logdir, ratchet_data)
        r_valid_logs = run("--logdir", str(valid_logdir))
        if r_valid_logs.returncode == 0:
            ok("valid_temp_logdir_passes")
        else:
            fail(f"valid_temp_logdir failed: {r_valid_logs.stdout + r_valid_logs.stderr}")

        # 7. Below-floor log in temp --logdir (with valid siblings) rejected.
        below_logdir = tmp / "below_logs"
        write_valid_logs(below_logdir, ratchet_data)
        (below_logdir / "compile.log").write_text(
            "scripts checked: 10, broken: 0\n",
            encoding="utf-8",
        )
        r_below = run("--logdir", str(below_logdir))
        if r_below.returncode != 0 and "compile.log checked=10 below floor" in (
            r_below.stdout + r_below.stderr
        ):
            ok("below_floor_log_rejected")
        else:
            fail(f"below_floor_log not isolated/rejected: {r_below.stdout + r_below.stderr}")

    print(
        "ANALYZE_COUNTS_TEST %s checks=%d fails=%d"
        % ("PASS" if fails == 0 else "FAIL", checks, fails)
    )
    return 0 if fails == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
