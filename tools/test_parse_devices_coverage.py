#!/usr/bin/env python3
"""Producer coverage test for tools/parse_devices.py (#287)."""

from __future__ import annotations

import importlib.util
import json
import shutil
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_devices.py"
REAL_EXTRACTED = ROOT / "extracted"

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        msg = f"FAIL: {name}"
        if detail:
            msg += f" ({detail})"
        print(msg)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_devices_cov_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    tmp = Path(tempfile.mkdtemp(prefix="parse_devices_cov_"))
    try:
        # Build a minimal extracted tree from one real goo-pipe actor.
        srcmap = REAL_EXTRACTED / "json" / "Maps" / "Guildhall" / "Guildhall_Gameplay.json"
        data = json.loads(srcmap.read_text())
        actor = None
        for e in data:
            if isinstance(e, dict) and e.get("Name") == "BP_GooPipe_C_1":
                actor = json.loads(json.dumps(e))
                break
        assert actor is not None, "need a real goo-pipe actor"
        actor["Properties"]["ZZ_Unknown_Param"] = 5.0

        ex = tmp / "extracted"
        (ex / "json" / "Maps" / "Guildhall").mkdir(parents=True)
        (ex / "json" / "Maps" / "Guildhall" / "Guildhall_Gameplay.json").write_text(
            json.dumps([actor])
        )
        bp_src = REAL_EXTRACTED / "json" / "Gameplay" / "Interactables" / "GooPipe" / "BP_GooPipe.json"
        bp_dir = ex / "json" / "Gameplay" / "Interactables" / "GooPipe"
        bp_dir.mkdir(parents=True)
        shutil.copy(bp_src, bp_dir / "BP_GooPipe.json")

        # Monkeypatch module globals.
        mod.EX = ex
        mod.JSON_ROOT = ex / "json"
        mod.MAPS_DIR = mod.JSON_ROOT / "Maps"
        mod.GAMEPLAY_DIR = mod.JSON_ROOT / "Gameplay"
        mod.LEVELS_DIR = ROOT / "game" / "data" / "generated" / "levels"
        mod.OUT_PATH = tmp / "game" / "data" / "generated" / "gameplay" / "devices_runtime.json"
        mod.MISSION_CONTROLLER = ROOT / "game" / "src" / "missions" / "mission_controller.gd"
        mod.CONTRACTS_JSON = tmp / "no_contracts.json"
        mod.HEARING_STIM_JSON = tmp / "no_hearing.json"
        mod._BP_INDEX = None
        mod.parse_map_sublevels = lambda: {"guildhall": ["Guildhall/Guildhall_Gameplay"]}
        mod.family_defaults = lambda bp, table: {"turret": {"variants": {}}}
        mod.turret_fire_and_light = lambda bp: {}
        mod.print_census = lambda payload, out_path: None

        gen_dir = tmp / "gen"
        gen_dir.mkdir()
        out_path = gen_dir / "devices_runtime.json"
        rc = mod._run(out_path)
        check(rc == 0, "producer run ok", str(rc))

        report_path = out_path.parent.parent / "parser_coverage" / "parse_devices.json"
        check(report_path.is_file(), "coverage report written")
        report = json.loads(report_path.read_text())
        params = [e["param"] for e in report]
        check("ZZ_Unknown_Param" in params, "unknown param recorded", str(params))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"DEVICES_COVERAGE_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
