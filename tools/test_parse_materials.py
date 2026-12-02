#!/usr/bin/env python3
"""Tests for tools/parse_materials.py W1-E fixes.

Run with: ``python3 tools/test_parse_materials.py``

Covers:
* RMA ORM alias: MI_TeleScope_Inst / MI_DresserTable_Inst bind T_*_RMA.png.
* Phantom parent emissive: a child MIC that authors no emissive does not
  inherit the parent master's T_FloorLamp_Glow emissive texture.
* Synthetic fixture: generic child-with-no-emissive case.
"""

from __future__ import annotations

import importlib.util
import json
import shutil
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_materials.py"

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


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_materials_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    # ---- real extracted data: RMA alias ----
    real_gen = ROOT / "game" / "data" / "generated"
    if (real_gen / "materials.json").is_file():
        data = json.loads((real_gen / "materials.json").read_text())
        for mat in ("MI_TeleScope_Inst", "MI_DresserTable_Inst"):
            key = None
            for k in data:
                if k.endswith("/" + mat) or k == mat:
                    key = k
                    break
            check(key is not None, f"{mat} present in materials.json")
            texs = data[key].get("texs", {})
            orm = texs.get("orm", "")
            check(
                orm.endswith("T_" + mat.replace("MI_", "").replace("_Inst", "") + "_RMA.png")
                or orm.endswith("_RMA.png"),
                f"{mat} orm binds RMA",
                orm,
            )
            check(
                "emissive" not in texs
                or "T_FloorLamp_Glow" not in texs.get("emissive", ""),
                f"{mat} no phantom FloorLamp emissive",
                texs.get("emissive", ""),
            )

    # ---- synthetic fixture: child with no emissive ----
    tmp = Path(tempfile.mkdtemp(prefix="parse_materials_test_"))
    try:
        # assets
        assets = tmp / "extracted" / "assets"
        (assets / "Test").mkdir(parents=True)
        # copy a real png to serve as textures (any png works)
        src_png = None
        for cand in (ROOT / "extracted" / "assets").rglob("*.png"):
            src_png = cand
            break
        assert src_png is not None, "need at least one extracted png"
        for nm in ("T_Parent_E.png", "T_Child_A.png", "T_Child_RMA.png"):
            shutil.copyfile(src_png, assets / "Test" / nm)

        ex_json = tmp / "extracted" / "json"
        ex_json.mkdir(parents=True)
        # parent master
        parent = {
            "Type": "Material",
            "Name": "M_ParentMaster",
            "Package": "/Game/Test/M_ParentMaster",
            "Properties": {
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {"Name": "Emissive", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Parent_E'", "ObjectPath": "/Game/Test/T_Parent_E.0"},
                    }
                ]
            },
        }
        # child MIC with no emissive
        child = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_ChildNoEmissive",
            "Package": "/Game/Test/MI_ChildNoEmissive",
            "Properties": {
                "Parent": {"ObjectName": "Material'M_ParentMaster'", "ObjectPath": "/Game/Test/M_ParentMaster.0"},
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {"Name": "Albedo", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Child_A'", "ObjectPath": "/Game/Test/T_Child_A.0"},
                    },
                    {
                        "ParameterInfo": {"Name": "RMA", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Child_RMA'", "ObjectPath": "/Game/Test/T_Child_RMA.0"},
                    },
                ],
            },
        }
        (ex_json / "M_ParentMaster.json").write_text(json.dumps([parent]))
        (ex_json / "MI_ChildNoEmissive.json").write_text(json.dumps([child]))

        # monkeypatch module globals
        mod.EX_JSON = ex_json
        mod.EX_ASSETS = assets
        gen_dir = tmp / "gen"
        gen_dir.mkdir()
        mod._run(gen_dir)
        out = json.loads((gen_dir / "materials.json").read_text())
        child_key = "/Game/Test/MI_ChildNoEmissive"
        parent_key = "/Game/Test/M_ParentMaster"
        check(child_key in out, "synthetic child present")
        check(parent_key in out, "synthetic parent present")
        child_texs = out[child_key].get("texs", {})
        check("emissive" not in child_texs, "synthetic child no inherited emissive", str(child_texs))
        check(child_texs.get("orm", "").endswith("T_Child_RMA.png"), "synthetic child orm binds RMA", child_texs.get("orm", ""))
        parent_texs = out[parent_key].get("texs", {})
        check("emissive" in parent_texs, "synthetic parent keeps emissive", str(parent_texs))

        # child that authors emissive keeps it
        child2 = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_ChildWithEmissive",
            "Package": "/Game/Test/MI_ChildWithEmissive",
            "Properties": {
                "Parent": {"ObjectName": "Material'M_ParentMaster'", "ObjectPath": "/Game/Test/M_ParentMaster.0"},
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {"Name": "Albedo", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Child_A'", "ObjectPath": "/Game/Test/T_Child_A.0"},
                    },
                    {
                        "ParameterInfo": {"Name": "Emissive", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Parent_E'", "ObjectPath": "/Game/Test/T_Parent_E.0"},
                    },
                ],
            },
        }
        (ex_json / "MI_ChildWithEmissive.json").write_text(json.dumps([child2]))
        gen_dir2 = tmp / "gen2"
        gen_dir2.mkdir()
        mod._run(gen_dir2)
        out2 = json.loads((gen_dir2 / "materials.json").read_text())
        c2_texs = out2["/Game/Test/MI_ChildWithEmissive"].get("texs", {})
        check("emissive" in c2_texs, "synthetic child with emissive keeps emissive", str(c2_texs))

        # Reviewer case: parent authors BOTH an emissive texture and a non-zero
        # emissive colour vector; child overrides neither. The inherited
        # emissive texture (and colour) must survive to avoid an inconsistent
        # emissive state (colour present, texture dropped).
        parent_both = {
            "Type": "Material",
            "Name": "M_ParentBoth",
            "Package": "/Game/Test/M_ParentBoth",
            "Properties": {
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {"Name": "Emissive", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"ObjectName": "Texture2D'T_Parent_E'", "ObjectPath": "/Game/Test/T_Parent_E.0"},
                    }
                ],
                "VectorParameterValues": [
                    {
                        "ParameterInfo": {"Name": "Emissive_Color", "Association": "GlobalParameter", "Index": -1},
                        "ParameterValue": {"R": 1.0, "G": 0.5, "B": 0.2, "A": 1.0},
                    }
                ],
            },
        }
        child_both = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_ChildInheritBoth",
            "Package": "/Game/Test/MI_ChildInheritBoth",
            "Properties": {
                "Parent": {"ObjectName": "Material'M_ParentBoth'", "ObjectPath": "/Game/Test/M_ParentBoth.0"},
            },
        }
        (ex_json / "M_ParentBoth.json").write_text(json.dumps([parent_both]))
        (ex_json / "MI_ChildInheritBoth.json").write_text(json.dumps([child_both]))
        gen_dir3 = tmp / "gen3"
        gen_dir3.mkdir()
        mod._run(gen_dir3)
        out3 = json.loads((gen_dir3 / "materials.json").read_text())
        cb_texs = out3["/Game/Test/MI_ChildInheritBoth"].get("texs", {})
        check("emissive" in cb_texs, "inherited emissive texture survives when parent has colour", str(cb_texs))
        cb_vecs = out3["/Game/Test/MI_ChildInheritBoth"].get("vectors", {})
        check(
            any("emissive" in k.lower() for k in cb_vecs),
            "inherited emissive colour survives",
            str(cb_vecs),
        )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"\nPASS total: {PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
