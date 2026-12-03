#!/usr/bin/env python3
"""Fail-closed tests for audit/delta-fidelity/analyze_counts.py (no Godot)."""

from __future__ import annotations

import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SCRIPT = ROOT / "audit" / "delta-fidelity" / "analyze_counts.py"
AGENTS = ROOT / "AGENTS.md"

fails = 0
checks = 0


def ok():
    global checks
    checks += 1


def fail(msg):
    global fails
    fails += 1
    print("FAIL:", msg, file=sys.stderr)


def run():
    return subprocess.run(
        [sys.executable, str(SCRIPT)],
        capture_output=True,
        text=True,
        cwd=ROOT,
    )


# 1. Happy path.
r = run()
if r.returncode == 0:
    ok()
    print("PASS happy_path")
else:
    fail("happy path non-zero: %s" % (r.stdout + r.stderr))


def mutate_and_expect(old, new, label):
    global fails
    backup = AGENTS.read_text(encoding="utf-8")
    if old not in backup:
        fail("mutation target not found for %s" % label)
        return
    try:
        AGENTS.write_text(backup.replace(old, new, 1), encoding="utf-8")
        r = run()
        if r.returncode != 0:
            ok()
            print("PASS mutated_" + label)
        else:
            fail("mutated %s did not fail: %s" % (label, r.stdout + r.stderr))
    finally:
        AGENTS.write_text(backup, encoding="utf-8")


mutate_and_expect("366 PASS", "999 PASS", "366_pass")
mutate_and_expect("passed=311 total=311", "passed=999 total=999", "311_total")
mutate_and_expect(
    "| compile | 273 checked, 0 broken |",
    "| compile | 999 checked, 0 broken |",
    "compile_273",
)
mutate_and_expect("contract_table_ui.gd:384", "contract_table_ui.gd:9999", "ct_384")

# Tier row preceding the headline must not hijack the E2E doc number.
backup = AGENTS.read_text(encoding="utf-8")
tier_line = "E2E tier p2 (17/17)\n"
needle = "passed=311 total=311"
if needle in backup:
    try:
        AGENTS.write_text(
            backup.replace(needle, tier_line + needle, 1), encoding="utf-8"
        )
        r = run()
        if r.returncode == 0:
            ok()
            print("PASS tier_row_not_latched")
        else:
            fail("tier row latched: %s" % (r.stdout + r.stderr))
    finally:
        AGENTS.write_text(backup, encoding="utf-8")
else:
    fail("headline needle missing for tier-row test")

print(
    "ANALYZE_COUNTS_TEST %s checks=%d fails=%d"
    % ("PASS" if fails == 0 else "FAIL", checks, fails)
)
sys.exit(0 if fails == 0 else 1)
