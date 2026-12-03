#!/usr/bin/env python3
"""Producer test for TATSceneVariantConfig traits/flags (#287).

write_scene_variants() used to drop the authored ``_sceneTraits`` and
``_simpleFlags`` fields (37 + 39 of the 222 extracted SV_* records), so
quest-gating (QuestOnly), difficulty-gating (Difficulty.MasterThief) and the
forced-presence element flags (Lights/Civilian/Vault/NoMajorLoot/...) never
reached scene_variants.json. This test builds a minimal extracted tree from
real-shaped fixtures and asserts the emitted records carry ``traits`` and
``flags`` verbatim alongside the existing overrides/space_privacy.
"""

from __future__ import annotations

import importlib.util
import json
import shutil
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_tables.py"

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
    spec = importlib.util.spec_from_file_location("parse_tables_sv_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def sv_doc(name, package, props):
    return [
        {
            "Type": "TATSceneVariantConfig",
            "Name": name,
            "Class": "UScriptClass'TATSceneVariantConfig'",
            "Package": package,
            "Properties": props,
        }
    ]


def main() -> int:
    mod = load_producer()

    tmp = Path(tempfile.mkdtemp(prefix="parse_scene_variants_"))
    try:
        ex = tmp / "extracted"
        # QuestOnly + flags + overrides (Guildhall quest shape).
        qdir = ex / "json" / "Maps" / "Guildhall" / "Scenes"
        qdir.mkdir(parents=True)
        (qdir / "SV_Quest_Tower_On.json").write_text(
            json.dumps(
                sv_doc(
                    "SV_Quest_Tower_On",
                    "/Game/Maps/Guildhall/Scenes/SV_Quest_Tower_On",
                    {
                        "_sceneTraits": ["MapVariation.SceneTrait.QuestOnly"],
                        "_simpleFlags": ["MapVariation.SceneElement.Vault"],
                        "_spacePrivacy": "ETATPrivateSpaceType::OffLimits",
                    },
                )
            )
        )
        # Difficulty gate, no flags, no overrides (security shape).
        sdir = ex / "json" / "Maps" / "Guildhall" / "Scenes2"
        sdir.mkdir(parents=True)
        (sdir / "SV_Security_BasementC.json").write_text(
            json.dumps(
                sv_doc(
                    "SV_Security_BasementC",
                    "/Game/Maps/Guildhall/Scenes2/SV_Security_BasementC",
                    {"_sceneTraits": ["Difficulty.MasterThief"]},
                )
            )
        )
        # Open-state shape: traits + flags + chance overrides.
        bdir = ex / "json" / "Maps" / "Buildings" / "Probe"
        bdir.mkdir(parents=True)
        (bdir / "SV_Probe_Open.json").write_text(
            json.dumps(
                sv_doc(
                    "SV_Probe_Open",
                    "/Game/Maps/Buildings/Probe/SV_Probe_Open",
                    {
                        "_sceneTraits": ["MapVariation.SceneTrait.Open"],
                        "_spawnerOverrides": [
                            {
                                "Key": {
                                    "TagName": "MapVariation.SceneElement.Locks.Doors"
                                },
                                "Value": {
                                    "Type": "ETATSceneSpawnerOverrideType::OverrideChance",
                                    "SpawnChancePercent": 25.0,
                                },
                            }
                        ],
                        "_simpleFlags": [
                            "MapVariation.SceneElement.Lights",
                            "MapVariation.SceneElement.NoMajorLoot",
                        ],
                        "_spacePrivacy": "ETATPrivateSpaceType::OffLimits",
                    },
                )
            )
        )

        gen = tmp / "gen"
        gen.mkdir()
        mod.EX = ex
        mod.OUT_DATA = gen
        mod.write_scene_variants()

        out = gen / "scene_variants.json"
        check(out.is_file(), "scene_variants.json written")
        payload = json.loads(out.read_text())
        check(payload.get("count") == 3, "count == 3", str(payload.get("count")))
        by_id = {v["id"]: v for v in payload["variants"]}

        quest = by_id.get("SV_Quest_Tower_On", {})
        check(
            quest.get("traits") == ["MapVariation.SceneTrait.QuestOnly"],
            "quest traits verbatim",
            str(quest.get("traits")),
        )
        check(
            quest.get("flags") == ["MapVariation.SceneElement.Vault"],
            "quest flags verbatim",
            str(quest.get("flags")),
        )
        check(
            quest.get("space_privacy") == "ETATPrivateSpaceType::OffLimits",
            "space_privacy kept",
            str(quest.get("space_privacy")),
        )

        sec = by_id.get("SV_Security_BasementC", {})
        check(
            sec.get("traits") == ["Difficulty.MasterThief"],
            "difficulty trait verbatim",
            str(sec.get("traits")),
        )
        check(sec.get("flags") == [], "missing flags -> []", str(sec.get("flags")))
        check(
            sec.get("space_privacy") == "",
            "missing privacy -> ''",
            str(sec.get("space_privacy")),
        )

        probe = by_id.get("SV_Probe_Open", {})
        check(
            probe.get("traits") == ["MapVariation.SceneTrait.Open"],
            "open trait verbatim",
            str(probe.get("traits")),
        )
        check(
            probe.get("flags")
            == [
                "MapVariation.SceneElement.Lights",
                "MapVariation.SceneElement.NoMajorLoot",
            ],
            "open flags verbatim",
            str(probe.get("flags")),
        )
        check(
            len(probe.get("overrides", [])) == 1
            and probe["overrides"][0]["tag"] == "MapVariation.SceneElement.Locks.Doors",
            "overrides kept",
            str(probe.get("overrides")),
        )
        check(
            probe.get("map_id") == "Buildings/Probe",
            "map_id derivation kept",
            str(probe.get("map_id")),
        )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"SCENE_VARIANTS_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
