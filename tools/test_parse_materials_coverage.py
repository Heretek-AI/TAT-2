#!/usr/bin/env python3
"""Producer coverage test for tools/parse_materials.py (#287)."""

from __future__ import annotations

import importlib.util
import json
import shutil
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_materials.py"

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
    spec = importlib.util.spec_from_file_location("parse_materials_cov_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    tmp = Path(tempfile.mkdtemp(prefix="parse_materials_cov_"))
    try:
        assets = tmp / "extracted" / "assets"
        (assets / "Test").mkdir(parents=True)
        src_png = None
        for cand in (ROOT / "extracted" / "assets").rglob("*.png"):
            src_png = cand
            break
        assert src_png is not None
        shutil.copyfile(src_png, assets / "Test" / "T_X.png")

        ex_json = tmp / "extracted" / "json"
        ex_json.mkdir(parents=True)
        mat = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_Cov",
            "Package": "/Game/Test/MI_Cov",
            "Properties": {
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {"Name": "ZZ_Unknown_Param", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_X'", "ObjectPath": "/Game/Test/T_X.0"},
                    }
                ],
            },
        }
        (ex_json / "MI_Cov.json").write_text(json.dumps([mat]))

        mod.EX_JSON = ex_json
        mod.EX_ASSETS = assets
        gen_dir = tmp / "gen"
        gen_dir.mkdir()
        mod._run(gen_dir)

        report_path = gen_dir / "parser_coverage" / "parse_materials.json"
        check(report_path.is_file(), "coverage report written")
        report = json.loads(report_path.read_text())
        params = [e["param"] for e in report]
        check("ZZ_Unknown_Param" in params, "unknown param recorded", str(params[:5]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"MATERIALS_COVERAGE_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
