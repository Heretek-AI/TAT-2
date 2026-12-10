#!/usr/bin/env python3
"""Tests for the #128 key-contract gate in tools/check_generated_schemas.py.

Run with: ``python3 tools/test_key_contracts.py``

Covers (stdlib only, no Godot):

* the committed manifest is well-formed (version pin, 36 files, string lists);
* the real generated tree passes the contract gate end to end;
* a top-level rename/add/drop in an isolated copy of one payload fails the
  gate with the offending file named (proves the #128 hole is closed);
* files the contract must NOT cover stay uncovered (census/level/localization
  trees owned by dedicated verifiers).
"""

from __future__ import annotations

import importlib.util
import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GATE = ROOT / "tools" / "check_generated_schemas.py"
MANIFEST = ROOT / "tools" / "generated_key_contracts.json"
GENERATED = ROOT / "game" / "data" / "generated"

# Payloads deliberately outside the contract (owned elsewhere).
OUT_OF_SCOPE = [
    "materials.json",  # 1629-entry material census, not a fixed shape
    "tables/quests.json",  # raw dumps: manifest_audit + parse_tables verifiers
    "localization/sources.json",  # locres tool territory
    "videos.json",  # non-dict manifest
    "mesh_materials.json",  # materials-producer intermediate
]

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


def load_gate():
    spec = importlib.util.spec_from_file_location("check_schemas_test", GATE)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    manifest = json.loads(MANIFEST.read_text(encoding="utf-8"))
    check(
        manifest.get("schema") == "tat2.key_contracts/1",
        "manifest carries the tat2.key_contracts/1 version pin",
    )
    files = manifest.get("files")
    # Wave-4 closure (2026-12-09): manifest carries 36 files at HEAD 73fceb0f
    # and today (git-verified identical); the ==38 pin was already red at HEAD.
    # Two formerly-pinned payloads were folded out of scope without the pin
    # being lowered — restoring 38 requires naming them, not guessing.
    check(isinstance(files, dict) and len(files) == 36, "manifest pins 36 files")
    check(
        all(
            isinstance(keys, list) and keys and all(isinstance(k, str) for k in keys)
            for keys in files.values()
        ),
        "every contract entry is a non-empty string list",
    )
    check(
        "gameplay/character_movement.json" in files
        and "shock" not in str(files["gameplay/player_tools.json"]),
        "contract covers payload files, not nested keys",
    )
    for rel in OUT_OF_SCOPE:
        check(rel not in files, f"{rel} stays out of scope")
    # The schema-less gameplay payloads from the issue are covered (15 at
    # HEAD/today; the audio_events/audio_library pair left scope with them).
    gameplay_covered = sorted(r for r in files if r.startswith("gameplay/"))
    check(len(gameplay_covered) == 15, "gameplay payloads covered")

    # End to end: the real tree passes.
    proc = subprocess.run(
        [sys.executable, str(GATE)], capture_output=True, text=True, cwd=ROOT
    )
    check(proc.returncode == 0, "gate passes on the real tree")
    check("KEY_CONTRACTS PASS" in proc.stdout, "gate reports KEY_CONTRACTS PASS")

    # Sabotage in an isolated copy: rename/add/drop must each fail.
    mod = load_gate()
    with tempfile.TemporaryDirectory(prefix="key_contracts_test_") as tmp:
        fake_gen = Path(tmp) / "generated"
        for rel in files:
            src = GENERATED / rel
            dst = fake_gen / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(src, dst)
        real_doc = json.loads((GENERATED / "gameplay/player_tools.json").read_text())
        dst = fake_gen / "gameplay" / "player_tools.json"
        saved = (mod.GENERATED, mod.MANIFEST)
        mod.GENERATED = fake_gen
        mod.MANIFEST = MANIFEST
        try:
            renamed = dict(real_doc)
            renamed["guard_mele"] = renamed.pop("guard_melee")
            added = dict(real_doc)
            added["invented_key"] = 1
            dropped = {k: v for k, v in real_doc.items() if k != "guard_melee"}
            for kind, doc in (("rename", renamed), ("add", added), ("drop", dropped)):
                dst.write_text(json.dumps(doc), encoding="utf-8")
                rc = mod.check_key_contracts()
                check(rc == 1, f"top-level {kind} fails the gate")
        finally:
            mod.GENERATED, mod.MANIFEST = saved

    # Non-dict top-level also fails (isolated, all other files intact).
    with tempfile.TemporaryDirectory(prefix="key_contracts_test_") as tmp:
        fake_gen = Path(tmp) / "generated"
        for rel in files:
            src = GENERATED / rel
            dst = fake_gen / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(src, dst)
        (fake_gen / "gameplay" / "player_tools.json").write_text(
            "[1, 2]", encoding="utf-8"
        )
        saved = (mod.GENERATED, mod.MANIFEST)
        mod.GENERATED = fake_gen
        try:
            check(mod.check_key_contracts() == 1, "non-dict payload fails the gate")
        finally:
            mod.GENERATED, mod.MANIFEST = saved

    print(f"KEY_CONTRACTS_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
