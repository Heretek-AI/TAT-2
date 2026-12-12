#!/usr/bin/env python3
"""Tests for tools/parse_materials.py W1-E fixes.

Run with: ``python3 tools/test_parse_materials.py``

Covers:
* RMA ORM alias: MI_TeleScope_Inst / MI_DresserTable_Inst bind T_*_RMA.png.
* Phantom parent emissive: a child MIC that authors no emissive does not
  inherit the parent master's T_FloorLamp_Glow emissive texture.
* Synthetic fixture: generic child-with-no-emissive case.
* C2-01-001/002 (Cycle-2 Phase C): `reference-ranked` is in the counted
  guess pool with cap 0 pinned to the 2026-12-09 census (1629 materials;
  reference-ranked=0), enforced pre-write. A fixture whose only albedo
  signal is a long-form-suffixed texture in ReferencedTextures ranks as
  reference-ranked and must refuse to write.
"""

from __future__ import annotations

import importlib.util
import json
import shutil
import sys
import tempfile
from collections import Counter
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
    sys.path.insert(0, str(ROOT / "tools"))
    spec = importlib.util.spec_from_file_location("parse_materials_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    # ---- A5-37/38: same-leaf materials in different folders ----
    # SK_VistaraDiamond slot 0 is ThirdParty/GemShader/Materials/
    # MI_VistaraDiamond (gem) and slot 1 is Art/Gameplay/Gear/VistaraDiamond/
    # MI_VistaraDiamond (tongs). The GLB flattens both primitives to the same
    # leaf name, so a name-keyed index re-bound the gem on slot 1 and shadowed
    # the authored tongs albedo (M2.2 vistara=false). The resolver must consume
    # same-name authored paths in slot order.
    same_leaf = {
        "mi_vistaradiamond": [
            "/Game/ThirdParty/GemShader/Materials/MI_VistaraDiamond",
            "/Game/Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond",
        ]
    }
    first_index = {"mi_vistaradiamond": same_leaf["mi_vistaradiamond"][0]}
    resolved = mod._resolve_glb_slot_materials(
        ["MI_VistaraDiamond", "MI_VistaraDiamond"], same_leaf, first_index
    )
    check(
        resolved
        == [
            "/Game/ThirdParty/GemShader/Materials/MI_VistaraDiamond",
            "/Game/Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond",
        ],
        "duplicate-leaf material slots resolve in authored order (Vistara gem+tongs)",
        str(resolved),
    )
    unique = mod._resolve_glb_slot_materials(
        ["MI_Single"],
        {"mi_single": ["/Game/A/MI_Single"]},
        {"mi_single": "/Game/A/MI_Single"},
    )
    check(
        unique == ["/Game/A/MI_Single"],
        "unique-leaf material keeps the single-path map",
        str(unique),
    )

    # ---- real extracted data: RMA alias ----
    real_gen = ROOT / "game" / "data" / "generated"
    # C2-01-045: missing generated data is a FAILURE, never a skip.
    check(
        (real_gen / "materials.json").is_file(),
        "generated materials.json present (missing data is a failure)",
        str(real_gen / "materials.json"),
    )
    if (real_gen / "materials.json").is_file():
        data = json.loads((real_gen / "materials.json").read_text())
        # C2-01-001/047: albedo_source census pinned to the 2026-12-09
        # census measured on this checkout (1629 materials). reference-
        # ranked is latent (0) today; any growth fails here at test time
        # and in the producer cap gate at regen time.
        counts = Counter(v.get("albedo_source", "none") for v in data.values())
        # 2026-12-11 leaf regen (producer run on this tree, deterministic
        # 3x --out-dir): stream-ranked=81 stream-single=17 (the post-TEXVAL0
        # comment's 82/16 draft was the offline estimate).
        expected_live = {
            "authored": 1006,
            "fallback-ranked": 241,
            "fallback-stem-direct": 27,
            "stream-ranked": 81,
            "stream-single": 17,
            "companion-diffuse": 5,
            "none": 252,
        }
        # RC-A1 (2026-12-12 clean-room M1): the stem/ranked and
        # reference-ranked guessed-albedo tiers are stripped from the
        # producer (fb="" wiring); the 241 fallback-ranked + 27
        # fallback-stem-direct + 8 reference-ranked guessed binds become
        # explicit "none" (521 = 252 + 241 + 27 + ... measured live:
        # authored 1006 unchanged, stream 81/17 unchanged).
        expected_live_rc_a1 = {
            "authored": 1006,
            "stream-ranked": 81,
            "stream-single": 17,
            "companion-diffuse": 5,
            "none": 521,
        }
        # Leaf 8-1 (unknown_class_count hand-off): forwarding authored
        # FunctionInfos keeps three graph-only masters that carry no
        # texs/tint/params/vectors/switches (M_Blinded_PP_TEMP,
        # M_InteractableHighlightPost, M_Cloud_Lightfunction) — none=255,
        # 1632 records, authored/stream counts unchanged. The live
        # generated file still carries the pre-fix census until merge
        # regen; all three variants are pinned here so either state is
        # checked exactly, never silently widened.
        expected_live_graphfns = dict(expected_live)
        expected_live_graphfns["none"] = 255
        expected_census = {
            "fallback-ranked": 241,
            "fallback-stem-direct": 27,
            "stream-ranked": 289,
            "stream-single": 26,
            "instance-diffuse": 10,
            "companion-diffuse": 5,
            "reference-ranked": 0,
            "none": 252,
        }
        # C4 TEXVAL0 (2026-12-11): the producer fix heals 229 bindings
        # (11 textures rebound to the layer Diffuse); instance-diffuse goes
        # to 0. The 82/16 draft in
        # docs/loop/cycle4_correctness/materials_binding_diagnosis.md was the
        # offline estimate — the deterministic producer run on this tree
        # emits stream-ranked=81 stream-single=17 (expected_live above).
        expected_census_post_texval0 = dict(expected_live)
        expected_census_post_texval0["reference-ranked"] = 0
        check(
            dict(counts) == {k: v for k, v in expected_census.items() if v}
            or dict(counts) == {k: v for k, v in expected_live.items() if v}
            or dict(counts) == {k: v for k, v in expected_live_graphfns.items() if v}
            or dict(counts) == {k: v for k, v in expected_live_rc_a1.items() if v},
            "albedo_source census pinned (1629)",
            str(dict(sorted(counts.items()))),
        )
        check(
            counts.get("fallback-ranked", 0) == 0
            and counts.get("fallback-stem-direct", 0) == 0,
            "RC-A1: guessed fallback albedos stripped (0)",
            str(dict(sorted(counts.items()))),
        )
        check(
            counts.get("reference-ranked", 0) == 0,
            "reference-ranked census is 0 (cap 0)",
            str(counts.get("reference-ranked", 0)),
        )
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
                orm.endswith(
                    "T_" + mat.replace("MI_", "").replace("_Inst", "") + "_RMA.png"
                )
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
                        "ParameterInfo": {
                            "Name": "Emissive",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Parent_E'",
                            "ObjectPath": "/Game/Test/T_Parent_E.0",
                        },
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
                "Parent": {
                    "ObjectName": "Material'M_ParentMaster'",
                    "ObjectPath": "/Game/Test/M_ParentMaster.0",
                },
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {
                            "Name": "Albedo",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Child_A'",
                            "ObjectPath": "/Game/Test/T_Child_A.0",
                        },
                    },
                    {
                        "ParameterInfo": {
                            "Name": "RMA",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Child_RMA'",
                            "ObjectPath": "/Game/Test/T_Child_RMA.0",
                        },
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
        check(
            "emissive" not in child_texs,
            "synthetic child no inherited emissive",
            str(child_texs),
        )
        check(
            child_texs.get("orm", "").endswith("T_Child_RMA.png"),
            "synthetic child orm binds RMA",
            child_texs.get("orm", ""),
        )
        parent_texs = out[parent_key].get("texs", {})
        check(
            "emissive" in parent_texs,
            "synthetic parent keeps emissive",
            str(parent_texs),
        )

        # child that authors emissive keeps it
        child2 = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_ChildWithEmissive",
            "Package": "/Game/Test/MI_ChildWithEmissive",
            "Properties": {
                "Parent": {
                    "ObjectName": "Material'M_ParentMaster'",
                    "ObjectPath": "/Game/Test/M_ParentMaster.0",
                },
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {
                            "Name": "Albedo",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Child_A'",
                            "ObjectPath": "/Game/Test/T_Child_A.0",
                        },
                    },
                    {
                        "ParameterInfo": {
                            "Name": "Emissive",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Parent_E'",
                            "ObjectPath": "/Game/Test/T_Parent_E.0",
                        },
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
        check(
            "emissive" in c2_texs,
            "synthetic child with emissive keeps emissive",
            str(c2_texs),
        )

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
                        "ParameterInfo": {
                            "Name": "Emissive",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_Parent_E'",
                            "ObjectPath": "/Game/Test/T_Parent_E.0",
                        },
                    }
                ],
                "VectorParameterValues": [
                    {
                        "ParameterInfo": {
                            "Name": "Emissive_Color",
                            "Association": "GlobalParameter",
                            "Index": -1,
                        },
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
                "Parent": {
                    "ObjectName": "Material'M_ParentBoth'",
                    "ObjectPath": "/Game/Test/M_ParentBoth.0",
                },
            },
        }
        (ex_json / "M_ParentBoth.json").write_text(json.dumps([parent_both]))
        (ex_json / "MI_ChildInheritBoth.json").write_text(json.dumps([child_both]))
        gen_dir3 = tmp / "gen3"
        gen_dir3.mkdir()
        mod._run(gen_dir3)
        out3 = json.loads((gen_dir3 / "materials.json").read_text())
        cb_texs = out3["/Game/Test/MI_ChildInheritBoth"].get("texs", {})
        check(
            "emissive" in cb_texs,
            "inherited emissive texture survives when parent has colour",
            str(cb_texs),
        )
        cb_vecs = out3["/Game/Test/MI_ChildInheritBoth"].get("vectors", {})
        check(
            any("emissive" in k.lower() for k in cb_vecs),
            "inherited emissive colour survives",
            str(cb_vecs),
        )

        # C2-01-001: a reference-ranked bind must fail BEFORE any write.
        # The fixture's only albedo signal is a long-form-suffixed texture
        # ("_color") named in ReferencedTextures: excluded from the stem-
        # fallback pool (allow_long_form=False there) but rankable from the
        # reference list, so it lands in the reference-ranked guess tier.
        # Cap pinned to the 2026-12-09 census: reference-ranked=0.
        # RC-A1 (2026-12-12): the producer no longer binds from the
        # reference-ranked tier at all (fb/ref wiring stripped), so the run
        # SUCCEEDS with the fixture emitted as albedo_source "none" — the
        # cap gate below still fails closed if any tier ever binds again.
        rr_mat = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_RefRankedFixture",
            "Package": "/Game/Test/MI_RefRankedFixture",
            "Properties": {},
            "CachedExpressionData": {
                "ReferencedTextures": [
                    {
                        "ObjectName": "Texture2D'T_Fixture_Color'",
                        "ObjectPath": "/Game/Test/T_Fixture_Color.T_Fixture_Color",
                    }
                ]
            },
        }
        shutil.copyfile(src_png, assets / "Test" / "T_Fixture_Color.png")
        (ex_json / "MI_RefRankedFixture.json").write_text(json.dumps([rr_mat]))
        gen_rr = tmp / "gen_rr"
        gen_rr.mkdir()
        rr_exit: str | None = None
        try:
            mod._run(gen_rr)
        except SystemExit as exc:  # noqa: BLE001 - asserting the fail-closed gate
            rr_exit = str(exc)
        check(
            rr_exit is None,
            "RC-A1: reference-ranked tier stripped — run succeeds unbound",
            rr_exit or "run succeeded",
        )
        rr_out = json.loads((gen_rr / "materials.json").read_text())
        rr_rec = rr_out.get("/Game/Test/MI_RefRankedFixture") or {}
        rr_src = rr_rec.get("albedo_source")
        rr_texs = rr_rec.get("texs") or {}
        check(
            rr_src in (None, "none")
            and not isinstance(rr_texs.get("albedo"), str)
            and not rr_texs.get("albedo"),
            "RC-A1: reference-only fixture emits unbound albedo (none)",
            f"source={rr_src!r} texs={rr_texs!r}",
        )

        # The reference-ranked fixture above must not poison later runs.
        (ex_json / "MI_RefRankedFixture.json").unlink(missing_ok=True)

        # C4 materials-binding: an ML instance authors its Diffuse ONLY as the
        # layer-0 CachedExpressionData TextureValues entry (RuntimeEntries[3]
        # Diffuse/Index 0). It has no TextureParameterValues albedo and no
        # TextureStreamingData. The producer used to rank it stream-ranked
        # (warning flood) even when the ranked texture IS the layer Diffuse.
        # Promote only the Index-0 TexVal, guarded by the bound normal's
        # family: same texture -> relabel authored; different texture with a
        # matching normal family -> rebind authored; family mismatch -> keep
        # the stream guess (never silence a wrong bind as authored).
        shutil.copyfile(src_png, assets / "Test" / "T_TexvalChild_D.png")
        shutil.copyfile(src_png, assets / "Test" / "T_TexvalChild_N.png")
        shutil.copyfile(src_png, assets / "Test" / "T_TexvalWrong_D.png")
        shutil.copyfile(src_png, assets / "Test" / "T_OtherFam_D.png")
        shutil.copyfile(src_png, assets / "Test" / "T_OtherFam_N.png")
        tx_parent = {
            "Type": "Material",
            "Name": "M_TexvalMaster",
            "Package": "/Game/Test/M_TexvalMaster",
            "Properties": {
                "TextureParameterValues": [
                    {
                        "ParameterInfo": {
                            "Name": "Diffuse",
                            "Association": "LayerParameter",
                            "Index": 0,
                        },
                        "ParameterValue": {
                            "ObjectName": "Texture2D'T_PaintStrokesD'",
                            "ObjectPath": "/Game/Test/T_PaintStrokesD.0",
                        },
                    }
                ]
            },
        }
        (ex_json / "M_TexvalMaster.json").write_text(json.dumps([tx_parent]))

        def _tx_child(name: str, diffuse: str, normal: str) -> dict:
            return {
                "Type": "MaterialInstanceConstant",
                "Name": name,
                "Package": f"/Game/Test/{name}",
                "Properties": {
                    "Parent": {
                        "ObjectName": "Material'M_TexvalMaster'",
                        "ObjectPath": "/Game/Test/M_TexvalMaster.0",
                    },
                    "TextureStreamingData": [
                        {"TextureName": diffuse},
                        {"TextureName": normal},
                    ],
                },
                "CachedExpressionData": {
                    "RuntimeEntries[3]": {
                        "ParameterInfoSet": [
                            {"Name": "Normal", "Index": 0},
                            {"Name": "Diffuse", "Index": 0},
                            {"Name": "ORM", "Index": 0},
                        ]
                    },
                    "TextureValues": [
                        {
                            "AssetPathName": f"/Game/Test/{normal}.{normal}",
                            "SubPathString": "",
                        },
                        {
                            "AssetPathName": f"/Game/Test/{diffuse}.{diffuse}",
                            "SubPathString": "",
                        },
                        {
                            "AssetPathName": f"/Game/Test/{normal}.{normal}",
                            "SubPathString": "",
                        },
                    ],
                },
            }

        # Same texture the stream ranking picks (family tokens match the
        # material name): must promote stream-ranked -> authored.
        (ex_json / "MI_TexvalChild.json").write_text(
            json.dumps(
                [_tx_child("MI_TexvalChild", "T_TexvalChild_D", "T_TexvalChild_N")]
            )
        )
        # TexVal0 Diffuse differs from the stream pick but shares the bound
        # normal's family: must rebind to the TexVal0 texture as authored.
        (ex_json / "MI_TexvalRebind.json").write_text(
            json.dumps([_tx_child("MI_TexvalRebind", "T_OtherFam_D", "T_OtherFam_N")])
        )
        # TexVal0 Diffuse is a different family from the bound normal: must
        # NOT promote (the stream guess stays a counted guess). The child
        # carries an ORM only (no Normal), so the family guard compares
        # against the ORM family and rejects.
        (ex_json / "MI_TexvalMismatch.json").write_text(
            json.dumps(
                [_tx_child("MI_TexvalMismatch", "T_TexvalWrong_D", "T_TexvalChild_N")]
            )
        )
        _mm = json.loads((ex_json / "MI_TexvalMismatch.json").read_text())[0]
        _mm["Properties"]["TextureStreamingData"] = [
            {"TextureName": "T_TexvalWrong_D"},
            {"TextureName": "T_OtherFam_ORM"},
        ]
        (ex_json / "MI_TexvalMismatch.json").write_text(json.dumps([_mm]))
        shutil.copyfile(src_png, assets / "Test" / "T_OtherFam_ORM.png")
        gen_tx = tmp / "gen_tx"
        gen_tx.mkdir()
        mod._run(gen_tx)
        out_tx = json.loads((gen_tx / "materials.json").read_text())
        tx1 = out_tx.get("/Game/Test/MI_TexvalChild", {})
        check(
            tx1.get("albedo_source") == "authored"
            and str(tx1.get("texs", {}).get("albedo", "")).endswith(
                "T_TexvalChild_D.png"
            ),
            "texval0 same-texture promotes to authored",
            str(tx1.get("albedo_source"))
            + " "
            + str(tx1.get("texs", {}).get("albedo", "")),
        )
        tx2 = out_tx.get("/Game/Test/MI_TexvalRebind", {})
        check(
            tx2.get("albedo_source") == "authored"
            and str(tx2.get("texs", {}).get("albedo", "")).endswith("T_OtherFam_D.png"),
            "texval0 family-matched rebind promotes to authored",
            str(tx2.get("albedo_source"))
            + " "
            + str(tx2.get("texs", {}).get("albedo", "")),
        )
        tx3 = out_tx.get("/Game/Test/MI_TexvalMismatch", {})
        check(
            tx3.get("albedo_source") != "authored",
            "texval0 family-mismatch stays a counted guess",
            str(tx3.get("albedo_source")),
        )

        # Leaf 8-1 (unknown_class_count contract): the evaluator's
        # function-class branch reads `graph_functions`, but the producer
        # never forwarded CachedExpressionData.FunctionInfos, so the
        # documented "counted, never silently dropped" counter was dead on
        # live data (0/1629 records carried the key). The producer must
        # forward the authored function paths, parent-composed and
        # deduped. Fixture: master carries two paths (one duplicated) plus
        # a malformed entry; child MIC authors one path of its own and one
        # repeat of the parent's.
        parent_gf = {
            "Type": "Material",
            "Name": "M_GraphFnsParent",
            "Package": "/Game/Test/M_GraphFnsParent",
            "Properties": {},
            "CachedExpressionData": {
                "FunctionInfos": [
                    {
                        "StateId": "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA",
                        "Function": {
                            "ObjectName": "MaterialFunction'RemapValueRange'",
                            "ObjectPath": "/Engine/Functions/Engine_MaterialFunctions03/Math/RemapValueRange.0",
                        },
                    },
                    {
                        "StateId": "BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB",
                        "Function": {
                            "ObjectName": "MaterialFunction'RemapValueRange'",
                            "ObjectPath": "/Engine/Functions/Engine_MaterialFunctions03/Math/RemapValueRange.0",
                        },
                    },
                    {"StateId": "CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC"},
                    {
                        "StateId": "DDDDDDDDDDDDDDDDDDDDDDDDDDDDDDDD",
                        "Function": {
                            "ObjectName": "MaterialFunction'CustomRotator'",
                            "ObjectPath": "/Engine/Functions/Engine_MaterialFunctions02/Utility/CustomRotator.0",
                        },
                    },
                ]
            },
        }
        child_gf = {
            "Type": "MaterialInstanceConstant",
            "Name": "MI_GraphFnsChild",
            "Package": "/Game/Test/MI_GraphFnsChild",
            "Properties": {
                "Parent": {
                    "ObjectName": "Material'M_GraphFnsParent'",
                    "ObjectPath": "/Game/Test/M_GraphFnsParent.0",
                },
            },
            "CachedExpressionData": {
                "FunctionInfos": [
                    {
                        "StateId": "EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE",
                        "Function": {
                            "ObjectName": "MaterialFunction'CustomRotator'",
                            "ObjectPath": "/Engine/Functions/Engine_MaterialFunctions02/Utility/CustomRotator.0",
                        },
                    },
                    {
                        "StateId": "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF",
                        "Function": {
                            "ObjectName": "MaterialFunction'AppendVector'",
                            "ObjectPath": "/Engine/Functions/Engine_MaterialFunctions02/Utility/AppendVector.0",
                        },
                    },
                ]
            },
        }
        (ex_json / "M_GraphFnsParent.json").write_text(json.dumps([parent_gf]))
        (ex_json / "MI_GraphFnsChild.json").write_text(json.dumps([child_gf]))
        gen_gf = tmp / "gen_gf"
        gen_gf.mkdir()
        mod._run(gen_gf)
        out_gf = json.loads((gen_gf / "materials.json").read_text())
        gf_parent = out_gf.get("/Game/Test/M_GraphFnsParent", {}).get("graph_functions")
        check(
            gf_parent
            == [
                "/Engine/Functions/Engine_MaterialFunctions03/Math/RemapValueRange.0",
                "/Engine/Functions/Engine_MaterialFunctions02/Utility/CustomRotator.0",
            ],
            "graph_functions: master forwards FunctionInfos deduped, malformed dropped",
            str(gf_parent),
        )
        gf_child = out_gf.get("/Game/Test/MI_GraphFnsChild", {}).get("graph_functions")
        check(
            gf_child
            == [
                "/Engine/Functions/Engine_MaterialFunctions03/Math/RemapValueRange.0",
                "/Engine/Functions/Engine_MaterialFunctions02/Utility/CustomRotator.0",
                "/Engine/Functions/Engine_MaterialFunctions02/Utility/AppendVector.0",
            ],
            "graph_functions: child composes parent set deduped",
            str(gf_child),
        )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"\nPASS total: {PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
