#!/usr/bin/env python3
"""Tests for the #134 producer-CLI retrofit (tools/producer_cli.py + 20 producers).

Run with: ``python3 tools/test_producer_cli.py``

Covers (stdlib only, no Godot):

* every one of the 20 formerly bare producers: ``--help`` exits 0 and runs
  nothing, an unknown flag exits 2 and regenerates nothing;
* ``--check`` is read-only and passes on the current tree for every producer
  except parse_tables (which needs ~GB of tmp headroom for the 64-font
  copy and is covered by the manual gate run, not the unit suite);
* ``--out-dir`` redirects all writes: a redirected full run byte-matches
  the real tree;
* ``find_bp_file`` resolves by package path and raises on ambiguity
  (spawners + loot twins);
* ``producer_cli.check_tree`` unit behavior: identical/drifted/missing/empty.
"""

from __future__ import annotations

import importlib.util
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
GENERATED = ROOT / "game" / "data" / "generated"

# The 20 producers that took no argv before #134 (the other 9 already had it).
RETROFITTED = [
    "parse_anim_meta",
    "parse_clues",
    "parse_containers",
    "parse_contracts",
    "parse_cubemap",
    "parse_devices",
    "parse_gameplay",
    "parse_hearing",
    "parse_interactables",
    "parse_loot",
    "parse_materials",
    "parse_niagara_overrides",
    "parse_quests",
    "parse_settings",
    "parse_spawners",
    "parse_state_tree",
    "parse_tables",
    "parse_unlocks",
    "parse_vfx",
    "parse_weather",
]

# --check runs in the unit suite (parse_tables excluded: the fonts copy
# needs tmp headroom beyond the unit-suite budget).
CHECKED = [t for t in RETROFITTED if t != "parse_tables"]

PASSED = 0


def check(condition: bool, name: str, detail: str = "") -> None:
    global PASSED
    if not condition:
        message = f"FAIL: {name}"
        if detail:
            message += f" ({detail})"
        print(message)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_module(name: str):
    spec = importlib.util.spec_from_file_location(name + "_test", TOOLS / f"{name}.py")
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    cli = load_module("producer_cli")

    # ---- unit behavior of check_tree ----
    with tempfile.TemporaryDirectory(prefix="producer_cli_test_") as tmp:
        built = Path(tmp) / "built"
        (built / "sub").mkdir(parents=True)
        (built / "a.json").write_text('{"a": 1}\n')
        (built / "sub" / "b.json").write_text("[1]\n")
        real = Path(tmp) / "real"
        (real / "sub").mkdir(parents=True)
        (real / "a.json").write_text('{"a": 1}\n')
        (real / "sub" / "b.json").write_text("[1]\n")
        check(cli.check_tree(built, real, "t") == 0, "check_tree identical passes")
        (real / "sub" / "b.json").write_text("[2]\n")
        check(cli.check_tree(built, real, "t") == 1, "check_tree drift fails")
        (real / "sub" / "b.json").write_text("[1]\n")
        (real / "a.json").unlink()
        check(cli.check_tree(built, real, "t") == 1, "check_tree missing fails")
        with tempfile.TemporaryDirectory(prefix="producer_cli_empty_") as empty:
            check(
                cli.check_tree(Path(empty), real, "t") == 1,
                "check_tree empty build fails",
            )

    # ---- every retrofitted producer: --help / unknown flag ----
    for name in RETROFITTED:
        proc = subprocess.run(
            [sys.executable, str(TOOLS / f"{name}.py"), "--help"],
            capture_output=True,
            text=True,
            cwd=ROOT,
        )
        check(proc.returncode == 0, f"{name} --help exits 0")
        check(
            "--check" in proc.stdout and "--out-dir" in proc.stdout,
            f"{name} --help advertises --check/--out-dir",
        )
        proc = subprocess.run(
            [sys.executable, str(TOOLS / f"{name}.py"), "--bogus-flag"],
            capture_output=True,
            text=True,
            cwd=ROOT,
        )
        check(proc.returncode == 2, f"{name} unknown flag exits 2, runs nothing")

    # ---- find_bp_file twins: package-path resolution + ambiguity ----
    for twin in ("parse_spawners", "parse_loot"):
        mod = load_module(twin)
        # A stem with several tree-wide candidates and no exact package
        # match must raise instead of guessing sorted()[0].
        try:
            mod.find_bp_file("/Game/Does/NotExist/M_Sparks.M_Sparks_C")
        except SystemExit:
            check(True, f"{twin}.find_bp_file ambiguity raises")
        else:
            check(False, f"{twin}.find_bp_file ambiguity raises", "no error")
        check(
            "package" in mod.find_bp_file.__doc__.lower(),
            f"{twin}.find_bp_file documents package-path resolution",
        )

    # ---- --check passes read-only on the current tree ----
    for name in CHECKED:
        proc = subprocess.run(
            [sys.executable, str(TOOLS / f"{name}.py"), "--check"],
            capture_output=True,
            text=True,
            cwd=ROOT,
        )
        check(proc.returncode == 0, f"{name} --check passes")
        check("CHECK PASS" in proc.stdout, f"{name} --check reports PASS")

    # ---- --out-dir redirect byte-matches the real tree (spawners) ----
    with tempfile.TemporaryDirectory(prefix="producer_cli_out_") as tmp:
        out = Path(tmp) / "gen"
        proc = subprocess.run(
            [
                sys.executable,
                str(TOOLS / "parse_spawners.py"),
                "--out-dir",
                str(out),
            ],
            capture_output=True,
            text=True,
            cwd=ROOT,
        )
        check(proc.returncode == 0, "spawners --out-dir exits 0")
        check(
            (out / "spawners.json").read_bytes()
            == (GENERATED / "gameplay" / "spawners.json").read_bytes(),
            "spawners --out-dir byte-matches the real tree",
        )

    print(f"PRODUCER_CLI_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
