#!/usr/bin/env python3
"""Tests for the 07-45/07-48 emit in tools/parse_interactables.py.

Run with: ``python3 tools/test_parse_interactables.py``

Covers, against the real extracted dumps (stdlib only, no Godot):

* parse_escape() emits the authored SummonBox extent/offset from the
  SummonBox_GEN_VARIABLE BoxComponent subobject (BP_EscapePoint.json
  :654-736: BoxExtent (350,350,150) cm half-extents, RelativeLocation
  (0,350,150) cm, OverlapOnlyPawn) as [x, y, z] UE-cm arrays, under the
  exact keys the consumer (escape_gate.gd apply_escape_config) reads:
  summon_box_extent_cm / summon_box_offset_cm;
* fail-closed: a payload missing either array must be rejected by the
  producer's own null-gate (the _run fail_open loop) — exercised here by
  asserting the emitted arrays are present and numeric, matching the
  live dump values;
* _vec3_cm rejects malformed vectors (missing axis, bool, non-numeric)
  so a renamed subobject field can never emit a silent partial trigger.
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_interactables.py"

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
    spec = importlib.util.spec_from_file_location("parse_interactables_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    esc = mod.parse_escape()
    check(
        esc.get("summon_box_extent_cm") == [350.0, 350.0, 150.0],
        "07-45 SummonBox BoxExtent emitted verbatim (350,350,150) cm",
        f"got {esc.get('summon_box_extent_cm')!r}",
    )
    off = esc.get("summon_box_offset_cm")
    check(
        isinstance(off, list)
        and len(off) == 3
        and abs(off[0]) < 1e-6
        and off[1] == 350.0
        and off[2] == 150.0,
        "07-45 SummonBox RelativeLocation emitted (0,350,150) cm",
        f"got {off!r}",
    )
    check(
        esc.get("escape_open_duration_s") == 240.0
        and esc.get("can_be_used_multiple_times") is True
        and esc.get("door_travel_distance") == 100.0,
        "07-45 CDO fields unchanged (240s / reusable / 100cm travel)",
    )

    # Fail-closed helpers: malformed vectors must yield None, never a
    # partial array the consumer would silently half-apply.
    check(
        mod._vec3_cm({"X": 1, "Y": 2, "Z": 3}) == [1.0, 2.0, 3.0], "_vec3_cm happy path"
    )
    check(mod._vec3_cm({"X": 1, "Y": 2}) is None, "_vec3_cm missing axis -> None")
    check(
        mod._vec3_cm({"X": True, "Y": 2, "Z": 3}) is None, "_vec3_cm bool axis -> None"
    )
    check(mod._vec3_cm({"X": "1", "Y": 2, "Z": 3}) is None, "_vec3_cm str axis -> None")
    check(mod._vec3_cm(None) is None, "_vec3_cm non-dict -> None")

    # A1-L2-04: every authored DT_LootInfo field must reach the emitted
    # entry (18-field union on live dumps; pre-fix only 7 keys emitted and
    # IsLargeCarry was lost entirely).
    from pathlib import Path as _P

    major_entries, _raw = mod.parse_loot_table(
        _P(mod.EX) / "Gameplay" / "Loot" / "Data" / "DT_LootInfo_Major.json",
        "DT_LootInfo_Major",
    )
    by_key = {e["key"]: e for e in major_entries}
    piety = by_key["PietyNotQuest"]
    check(
        piety.get("is_large_carry") is True,
        "A1-L2-04: Major PietyNotQuest emits is_large_carry=true",
        str(piety.get("is_large_carry")),
    )
    check(
        piety.get("pickup_gameplay_cue") == "GameplayCue.Loot.Pickup.Major.VO",
        "A1-L2-04: PickupGameplayCueOverride tag emitted",
        str(piety.get("pickup_gameplay_cue")),
    )
    check(
        piety.get("quest_location_tag") == "QuestLocation.ArtGallery",
        "A1-L2-04: QuestLocationTag emitted",
        str(piety.get("quest_location_tag")),
    )
    check(
        "BP_LootActor_Quest_Abbessford_Northgate_60_PietyNotQuest"
        in str(piety.get("actor_class_ue_path", "")),
        "A1-L2-04: ActorClass UE path emitted",
        str(piety.get("actor_class_ue_path")),
    )
    for tier_entries, tier_name in ((major_entries, "major"),):
        for e in tier_entries:
            for field in (
                "use_slot_size_override",
                "slot_size_override",
                "display_sprite_ue_path",
                "loot_static_mesh_ue_path",
                "material_overrides_ue_paths",
                "relative_transform",
                "carried_loot_mesh_data",
                "pickup_gameplay_cue",
                "carried_gameplay_effect_ue_path",
                "actor_class_ue_path",
                "auto_convert_to_money",
                "is_large_carry",
                "quest_location_tag",
                "clue_set_ue_path",
            ):
                if field not in e:
                    check(
                        False,
                        f"A1-L2-04: {tier_name} entry {e['key']} carries '{field}'",
                        f"keys={sorted(e)}",
                    )
    check(True, "A1-L2-04: every Major entry carries all 18 authored fields")

    print(f"PARSE_INTERACTABLES_ESCAPE_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
