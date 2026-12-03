#!/usr/bin/env python3
"""Producer test for TATSpawnerComponent component-level overrides (#262).

Audit A2-ACTORS measured 2,679 TATSpawnerComponent placements whose
per-component overrides never reach the generated level data: the marker and
actor passes in parse_tables.py read the *actor's* Properties only
(``_scene_requirement_tag`` = ElementTag shape), so a component-level
``_sceneRequirement`` of ``RequireVariant`` shape (241 records: 113 Guildhall
guard postings gated on ``SV_Security_*``, quest loot/safes/escape points
gated on ``SV_Quest_*_On``) and the component ``SpawnType`` /
``SpawnChancePercent`` (Always 212 / Disabled 156 / PercentChance 54 /
UseSpawnGroup 13) are dropped with no counter.

``_spawner_component_fields()`` maps one component's Properties to the verbatim
record fields (``require_variant``, ``require_element_tag``, ``spawn_type``,
``spawn_chance_percent``); the level passes merge them onto the owning
marker/actor/spawn_element record. This test feeds real-shaped fixtures and
asserts the mapping. It fails on the unpatched producer (no such helper).
"""

from __future__ import annotations

import importlib.util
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
    spec = importlib.util.spec_from_file_location("parse_tables_req_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def variant_req(name, with_type=True):
    """Real component-level _sceneRequirement shape (Guildhall_Gameplay)."""
    sr = {
        "Variant": {
            "ObjectName": f"TATSceneVariantConfig'{name}'",
            "ObjectPath": f"/Game/Maps/Guildhall/Scenes/{name}.0",
        }
    }
    if with_type:
        sr["Type"] = "ETATSceneRequirementType::RequireVariant"
    return sr


def main() -> int:
    mod = load_producer()
    fn = mod._spawner_component_fields  # AttributeError = red on unpatched tree

    # 1. Guildhall guard shape: RequireVariant + Type + SpawnType Always.
    f = fn(
        {
            "SpawnType": "ETATSpawnChanceType::Always",
            "SpawnBucket": {
                "ObjectName": "TATActorSpawnBucketAsset'DA_SpawnBucket_Hauntstable'",
                "ObjectPath": "/Game/Missions/Spawners/Buckets/DA_SpawnBucket_Hauntstable.0",
            },
            "_sceneRequirement": variant_req("SV_Security_LowerCourtyardC"),
        }
    )
    check(
        f.get("require_variant") == "SV_Security_LowerCourtyardC",
        "typed RequireVariant verbatim",
        str(f.get("require_variant")),
    )
    check(f.get("spawn_type") == "always", "Always -> always", str(f.get("spawn_type")))
    check("spawn_chance_percent" not in f, "no chance when unauthored", str(f))
    check("require_element_tag" not in f, "no element tag when unauthored", str(f))

    # 2. Bare-Variant shape (96 Guildhall records carry no Type key).
    f = fn(
        {
            "SpawnType": "ETATSpawnChanceType::Disabled",
            "_sceneRequirement": variant_req("SV_Quest_Archival_On", with_type=False),
        }
    )
    check(
        f.get("require_variant") == "SV_Quest_Archival_On",
        "bare Variant verbatim",
        str(f.get("require_variant")),
    )
    check(
        f.get("spawn_type") == "disabled",
        "Disabled -> disabled",
        str(f.get("spawn_type")),
    )

    # 3. ElementTag + Variant shape (2 OldManor_Clues records).
    f = fn(
        {
            "SpawnType": "ETATSpawnChanceType::Always",
            "_sceneRequirement": {
                "Type": "ETATSceneRequirementType::RequireVariant",
                "ElementTag": {"TagName": "MapVariation.SceneElement.Vault"},
                "Variant": {
                    "ObjectName": "TATSceneVariantConfig'SV_Quest_OldManor_GallaryVault'",
                    "ObjectPath": "/Game/Maps/OldManor/Scenes/SV_Quest_OldManor_GallaryVault.0",
                },
            },
        }
    )
    check(
        f.get("require_variant") == "SV_Quest_OldManor_GallaryVault",
        "element-tagged Variant verbatim",
        str(f.get("require_variant")),
    )
    check(
        f.get("require_element_tag") == "MapVariation.SceneElement.Vault",
        "component ElementTag surfaced",
        str(f.get("require_element_tag")),
    )

    # 4. PercentChance shape (25.0 Guildhall_Loot / 50.0 Guildhall_Gameplay).
    f = fn(
        {
            "SpawnType": "ETATSpawnChanceType::PercentChance",
            "SpawnChancePercent": 25.0,
        }
    )
    check(
        f.get("spawn_type") == "percent",
        "PercentChance -> percent",
        str(f.get("spawn_type")),
    )
    check(
        f.get("spawn_chance_percent") == 25.0,
        "chance percent verbatim float",
        str(f.get("spawn_chance_percent")),
    )
    check("require_variant" not in f, "no variant when unauthored", str(f))

    # 5. UseSpawnGroup shape (13 records defer to the SpawnGroup tag).
    f = fn({"SpawnType": "ETATSpawnChanceType::UseSpawnGroup"})
    check(
        f.get("spawn_type") == "group",
        "UseSpawnGroup -> group",
        str(f.get("spawn_type")),
    )

    # 6. Empty / missing shapes stay empty (no invented keys).
    check(fn({}) == {}, "empty props -> {}", str(fn({})))
    check(
        fn({"SpawnType": "ETATSpawnChanceType::Always", "_sceneRequirement": None})
        == {"spawn_type": "always"},
        "null requirement drops only the variant keys",
        str(
            fn({"SpawnType": "ETATSpawnChanceType::Always", "_sceneRequirement": None})
        ),
    )
    check(
        fn({"_sceneRequirement": {"Variant": {"ObjectName": "bogus"}}}) == {},
        "malformed Variant ref -> {}",
        str(fn({"_sceneRequirement": {"Variant": {"ObjectName": "bogus"}}})),
    )

    print(f"SPAWNER_REQUIRE_VARIANT_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
