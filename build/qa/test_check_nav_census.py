#!/usr/bin/env python3
"""Fail-closed tests for build/qa/check_nav_census.py (no Godot)."""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import argparse
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SCRIPT = ROOT / "build" / "qa" / "check_nav_census.py"
REAL_NAV = ROOT / "game" / "data" / "generated" / "nav"
REAL_BASELINE = ROOT / "build" / "qa" / "nav_census_baseline.json"

fails = 0
checks = 0
real_checks = 0

_parser = argparse.ArgumentParser()
_parser.add_argument("--allow-missing", action="store_true")
_args = _parser.parse_args()


def ok():
    global checks
    checks += 1


def fail(msg):
    global fails
    fails += 1
    print("FAIL:", msg, file=sys.stderr)


def run(*args):
    return subprocess.run(
        [sys.executable, str(SCRIPT), *args],
        capture_output=True, text=True,
    )


# 1. Happy path on the real generated tree (if present).
if REAL_NAV.is_dir() and (REAL_NAV / "manifest.json").is_file():
    r = run("--nav-dir", str(REAL_NAV), "--baseline", str(REAL_BASELINE))
    if r.returncode == 0:
        ok()
        real_checks += 1
        print("PASS happy_path")
    else:
        fail("happy path non-zero: %s" % (r.stdout + r.stderr))
else:
    print("SKIP happy_path (no generated nav)")

# 2. Baseline drift: mutate a baseline copy -> must fail.
if REAL_NAV.is_dir() and REAL_BASELINE.is_file():
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        nav = td / "nav"
        shutil.copytree(REAL_NAV, nav)
        base = td / "baseline.json"
        data = json.loads(REAL_BASELINE.read_text())
        # mutate bidirectional for guildhall
        data["maps"]["guildhall"]["bidirectional"] = 77
        base.write_text(json.dumps(data))
        r = run("--nav-dir", str(nav), "--baseline", str(base))
        if r.returncode != 0:
            ok()
            real_checks += 1
            print("PASS baseline_drift")
        else:
            fail("baseline drift did not fail: %s" % (r.stdout + r.stderr))

# 3. Producer drift: mutate manifest copy -> must fail.
if REAL_NAV.is_dir():
    with tempfile.TemporaryDirectory() as td:
        td = Path(td)
        nav = td / "nav"
        shutil.copytree(REAL_NAV, nav)
        manifest = nav / "manifest.json"
        data = json.loads(manifest.read_text())
        # bump raw_offmesh for guildhall entry
        m = data["maps"]["guildhall"]
        m["raw_offmesh"] = m["raw_offmesh"] + 1
        manifest.write_text(json.dumps(data))
        r = run("--nav-dir", str(nav), "--baseline", str(REAL_BASELINE))
        if r.returncode != 0:
            ok()
            real_checks += 1
            print("PASS producer_drift")
        else:
            fail("producer drift did not fail: %s" % (r.stdout + r.stderr))

# 4. Missing baseline -> fail closed.
with tempfile.TemporaryDirectory() as td:
    td = Path(td)
    missing = td / "nope.json"
    # need a nav dir with manifest; use real if available else skip
    if REAL_NAV.is_dir():
        nav = td / "nav"
        shutil.copytree(REAL_NAV, nav)
        r = run("--nav-dir", str(nav), "--baseline", str(missing))
        if r.returncode != 0:
            ok()
            real_checks += 1
            print("PASS missing_baseline")
        else:
            fail("missing baseline did not fail")

# 5. Baseline type coercion: float/bool/null must fail closed.
if REAL_NAV.is_dir() and REAL_BASELINE.is_file():
    for bad_val, label in ((1.5, "float"), (True, "bool"), (None, "null")):
        with tempfile.TemporaryDirectory() as td:
            td = Path(td)
            nav = td / "nav"
            shutil.copytree(REAL_NAV, nav)
            base = td / "baseline.json"
            data = json.loads(REAL_BASELINE.read_text())
            data["maps"]["guildhall"]["links"] = bad_val
            base.write_text(json.dumps(data))
            r = run("--nav-dir", str(nav), "--baseline", str(base))
            if r.returncode != 0:
                ok()
                print("PASS baseline_type_" + label)
                real_checks += 1
            else:
                fail("baseline type %s did not fail" % label)

if real_checks == 0 and not _args.allow_missing:
    fail("no real-tree checks ran (pass --allow-missing for extract-less checkouts)")
if fails == 0 and real_checks == 0 and not _args.allow_missing:
    fails += 1

print("CHECK_NAV_CENSUS_TEST %s checks=%d fails=%d" % (
    "PASS" if fails == 0 else "FAIL", checks, fails))
sys.exit(0 if fails == 0 else 1)
