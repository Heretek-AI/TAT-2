#!/usr/bin/env python3
"""Wave-4 producer regressions for H-H25-H-H28 (stdlib only, pure/fixture).

Run with: ``python3 tools/test_wave4_producers.py``

Every check asserts measured authored values/paths from the read-only
``extracted/`` tree (independently re-scanned, never copied from a producer's
output) or the payload a producer builds into a temporary directory. Nothing
here writes to ``game/data/generated/`` and nothing runs ``make normalize``:
the integration owns the main-checkout regenerate.

Authored citations under test
  H-H25  GE_HealthPickup.json (0.33 x HealthMax),
         GA_HoldThrowable.json (MaxSpeed 2300 cm/s = 23.0 m/s),
         BP_Throwable_Base_Projectile.json (stim tag
         AI.Stim.Hearing.ProjectileImpact) +
         DT_HearingStimProperties.json (ProjectileImpact MaxRange 1500 cm).
  H-H26  DefaultGame.ini [TATProgressionSettings] XP awards incl.
         CoopXPMultiplier=1.5, [TATLootSettings] DefaultLootSlotSize [1,1,3]
         (index-to-tier mapping unproven: no ETATLootType enum dump).
  H-H27  QG_OldManor_LootTheRoom.json (Node_16=4000, Node_15=6000,
         Node_17=8000 -> ladder [4000,6000,8000]),
         DT_Missions_OldManor.json Mission.OldManor.LootTheRoom (4500/1800/1500),
         ST_Missions_OldManor_Clues.json briefing variants (5/5/4),
         ST_MatchQuest_Facts_OldManor.json (12 rows).
  H-H28  BP_VaultDoor_* CDOs (TimelineLength 8.0, _lockConfig.MaxLockLevel 4
         via the BP_OSESimpleWindow_C parent chain),
         11 placed noise alarms serialize _triggeringDuration=0.5 while 125
         carry null (class CDO default not in the capture).
"""

from __future__ import annotations

import importlib.util
import json
import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
EX = ROOT / "extracted" / "json"
RAW_INI = ROOT / "extracted" / "raw" / "TAT" / "Config" / "DefaultGame.ini"

sys.path.insert(0, str(TOOLS))
sys.dont_write_bytecode = True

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
    print(f"ok {name}")


def load_producer(name: str):
    path = TOOLS / f"{name}.py"
    spec = importlib.util.spec_from_file_location(name, path)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def read_json(rel: str):
    path = EX / rel
    check(path.is_file(), f"authored source present: {rel}")
    return json.loads(path.read_text(encoding="utf-8"))


def walk_find(node, key: str) -> list:
    found: list = []

    def walk(v):
        if isinstance(v, dict):
            for k, vv in v.items():
                if k == key:
                    found.append(vv)
                walk(vv)
        elif isinstance(v, list):
            for vv in v:
                walk(vv)

    walk(node)
    return found


# ---------------------------------------------------------------- H-H25 ---


def test_h25() -> None:
    ps = load_producer("parse_spawners")

    # Independent re-scan of the authored heal fraction.
    ge = read_json("Gameplay/Combat/Common/GE_HealthPickup.json")
    mags = walk_find(ge, "AttributeBasedMagnitude")
    check(len(mags) == 1, "H-H25 one AttributeBasedMagnitude in GE_HealthPickup")
    coeff = mags[0]["Coefficient"]["Value"]
    basis = mags[0]["BackingAttribute"]["AttributeToCapture"]["AttributeName"]
    check(
        coeff == 0.33 and basis == "HealthMax",
        "H-H25 authored heal is 0.33 x HealthMax",
        f"{coeff!r} x {basis!r}",
    )
    heal = ps.authored_heal()
    check(
        heal["heal_fraction"] == 0.33 and heal["heal_basis_attribute"] == "HealthMax",
        "H-H25 producer emits heal_fraction 0.33 x HealthMax",
        repr(heal),
    )
    check(
        "GE_HealthPickup.json" in heal["source"],
        "H-H25 heal cites the authored GE path",
        heal["source"],
    )

    # Independent re-scan of the authored throw speed.
    ga = read_json("Gameplay/Interactables/Throwables/Ability/GA_HoldThrowable.json")
    speeds = [
        v
        for v in walk_find(ga, "MaxSpeed")
        if isinstance(v, (int, float)) and not isinstance(v, bool)
    ]
    check(speeds == [2300.0], "H-H25 authored MaxSpeed is 2300", repr(speeds))
    throw = ps.authored_throw_speed()
    check(
        throw["throw_speed_m_s"] == 23.0,
        "H-H25 producer emits throw_speed_m_s 23.0",
        repr(throw),
    )
    check(
        "GA_HoldThrowable.json" in throw["source"],
        "H-H25 throw cites the authored GA path",
        throw["source"],
    )

    # Independent re-scan of the stim tag -> hearing row chain.
    bp = read_json(
        "Gameplay/Interactables/Throwables/Base/BP_Throwable_Base_Projectile.json"
    )
    tags = sorted(
        {
            str(t.get("TagName", ""))
            for t in walk_find(bp, "StimGameplayTag")
            if isinstance(t, dict) and str(t.get("TagName", ""))
        }
    )
    check(
        "AI.Stim.Hearing.ProjectileImpact" in tags,
        "H-H25 bottle projectile emits AI.Stim.Hearing.ProjectileImpact",
        repr(tags),
    )
    dt = read_json("AI/Data/DT_HearingStimProperties.json")
    rows: dict = {}
    for entry in dt if isinstance(dt, list) else []:
        if isinstance(entry, dict) and entry.get("Name") == "DT_HearingStimProperties":
            rows = entry.get("Rows") or {}
    row = rows.get("ProjectileImpact", {})
    check(
        (row.get("Tag") or {}).get("TagName") == "AI.Stim.Hearing.ProjectileImpact"
        and row.get("MaxRange") == 1500.0,
        "H-H25 authored ProjectileImpact MaxRange is 1500 cm",
        repr({k: row.get(k) for k in ("Tag", "MaxRange")}),
    )
    noise = ps.authored_impact_noise()
    check(
        noise["impact_noise_m"] == 15.0
        and noise["stim_tag"] == "AI.Stim.Hearing.ProjectileImpact",
        "H-H25 producer emits impact_noise_m 15.0 with the stim tag",
        repr(noise),
    )
    check(
        "BP_Throwable_Base_Projectile.json" in noise["source"]
        and "DT_HearingStimProperties.json" in noise["source"],
        "H-H25 noise cites both authored sources",
        noise["source"],
    )

    # End to end into a temp dir: authored block present, invented entries gone.
    with tempfile.TemporaryDirectory(prefix="test_wave4_spawners_") as tmp:
        out = Path(tmp) / "spawners.json"
        check(ps._run(out) == 0, "H-H25 parse_spawners runs into a temp dir")
        payload = json.loads(out.read_text(encoding="utf-8"))
    check(
        payload["authored"]["health_heal"]["heal_fraction"] == 0.33
        and payload["authored"]["bottle_throw"]["throw_speed_m_s"] == 23.0
        and payload["authored"]["bottle_impact_noise"]["impact_noise_m"] == 15.0,
        "H-H25 spawners.json carries the three authored values",
    )
    approx = payload.get("approximations", {})
    check(
        "health_heal_amount" not in approx
        and "bottle_throw_speed_m_s" not in approx
        and "bottle_impact_noise_m" not in approx,
        "H-H25 invented approximations are gone",
        repr(sorted(approx)),
    )


# ---------------------------------------------------------------- H-H26 ---


def _ini_section_text(section: str) -> list[str]:
    lines = RAW_INI.read_text(encoding="utf-8").splitlines()
    inside = False
    out: list[str] = []
    for line in lines:
        stripped = line.strip()
        if stripped.startswith("["):
            inside = stripped == f"[{section}]"
            continue
        if inside and stripped and not stripped.startswith(";"):
            out.append(stripped)
    return out


def test_h26() -> None:
    check(RAW_INI.is_file(), "H-H26 DefaultGame.ini present")
    pset = load_producer("parse_settings")

    awards, slots = pset.ini_awards_and_slots()
    check(
        awards["coop_xp_multiplier"] == 1.5
        and awards["level_up_xp"] == 500
        and awards["win_xp"] == 80.0
        and awards["mission_xp"] == 20.0
        and awards["contracts_xp"] == 20.0
        and awards["major_loot_xp"] == 6.0
        and awards["minor_loot_xp"] == 2.0
        and awards["difficulty_xp_multipliers"]
        == {"Easy": 1.0, "Normal": 2.0, "Hard": 3.0},
        "H-H26 authored XP awards incl. CoopXPMultiplier 1.5",
        repr(awards),
    )
    # Independent re-scan: the ini really authors these scalars.
    prog_lines = _ini_section_text("/Script/TAT.TATProgressionSettings")
    for key, want in (
        ("LevelUpXP=500", "500"),
        ("CoopXPMultiplier=1.500000", "1.5"),
        ("WinXP=80.000000", "80"),
    ):
        check(
            any(l.startswith(key) for l in prog_lines),
            f"H-H26 ini authors {key}",
        )
    check(
        float(awards["coop_xp_multiplier"]) == 1.5,
        "H-H26 emitted coop multiplier matches the authored ini value",
    )
    check(
        slots["default_loot_slot_size"] == [1, 1, 3]
        and slots["index_to_tier"].startswith("unproven"),
        "H-H26 slot array is [1,1,3] with the mapping unproven",
        repr(slots),
    )
    loot_lines = _ini_section_text("/Script/TAT.TATLootSettings")
    check(
        "DefaultLootSlotSize[0]=1" in loot_lines
        and "DefaultLootSlotSize[1]=1" in loot_lines
        and "DefaultLootSlotSize[2]=3" in loot_lines,
        "H-H26 ini authors DefaultLootSlotSize [1,1,3] under TATLootSettings",
    )
    inv_lines = _ini_section_text("/Script/TAT.TATPlayerInventorySettings")
    check(
        not any(l.startswith("DefaultLootSlotSize") for l in inv_lines),
        "H-H26 TATPlayerInventorySettings authors no slot array (unproven mapping)",
    )
    check(
        not list((ROOT / "extracted").glob("CXXHeaderDump"))
        and not list((ROOT / "extracted").glob("**/TAT_enums.hpp")),
        "H-H26 no CXXHeaderDump/TAT_enums.hpp: ETATDifficulty stays unproven",
    )

    with tempfile.TemporaryDirectory(prefix="test_wave4_settings_") as tmp:
        out = Path(tmp) / "loot_settings.json"
        check(pset._run(out) == 0, "H-H26 parse_settings runs into a temp dir")
        payload = json.loads(out.read_text(encoding="utf-8"))
    check(
        "no per-category XP amounts" not in payload["xp"]["amounts_note"],
        "H-H26 amounts_note no longer claims there are no authored amounts",
        payload["xp"]["amounts_note"],
    )
    check(
        payload["xp_authored_awards"]["coop_xp_multiplier"] == 1.5,
        "H-H26 loot_settings.json carries the authored awards",
    )
    check(
        payload["slot_cost_port"] == {"minor": 1, "major": 3, "quest": 1}
        and "RETAINED port default" in payload["slot_cost_basis"]["status"],
        "H-H26 slot_cost_port retained with the authored basis recorded",
    )

    coop = json.loads(
        (ROOT / "game" / "data" / "expansion" / "coop_provenance.json").read_text(
            encoding="utf-8"
        )
    )
    blob = json.dumps(coop)
    check(
        "never awarded" not in blob and "port's invented rule" not in blob,
        "H-H26 coop_provenance.json drops the false unauthored claim",
    )
    check(
        "save_system._coop_bonus" in blob and "CoopXPMultiplier=1.5" in blob,
        "H-H26 coop_provenance.json cites the awarded path",
    )

    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    ini_entry = ledger.get("parse_project_ini", {})
    uncovered = set(ini_entry.get("unreviewed_baseline", {}).get("names", []))
    ini_sections = set()
    for line in RAW_INI.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped.startswith("[/Script/TAT"):
            ini_sections.add(stripped[1:-1])
    covered = {k for k in ini_entry.get("reviewed", {}) if k.startswith("/Script/TAT")}
    check(
        not (ini_sections - (uncovered | covered)),
        "H-H26 ledger accounts for every ini TAT section",
    )
    check(
        ini_entry.get("unreviewed_baseline", {}).get("count") == len(uncovered),
        "H-H26 ledger carried count matches its names",
    )


# ---------------------------------------------------------------- H-H27 ---


def test_h27() -> None:
    pc = load_producer("parse_contracts")

    # Independent re-scan of the OldManor objective nodes.
    qg_path = (
        ROOT
        / "extracted"
        / "json"
        / "Maps"
        / "OldManor"
        / "QuestGraphs"
        / "QG_OldManor_LootTheRoom.json"
    )
    check(qg_path.is_file(), "H-H27 QG_OldManor_LootTheRoom.json present")
    data = json.loads(qg_path.read_text(encoding="utf-8"))
    by_node: dict[int, int] = {}

    def walk(node) -> None:
        if isinstance(node, dict):
            if str(node.get("Type", "")) == "TATQuestGraphObjectiveNode":
                m = re.search(r"_(\d+)$", str(node.get("Name", "")))
                props = node.get("Properties") or {}
                obj = props.get("objective") if isinstance(props, dict) else {}
                amount = obj.get("amount") if isinstance(obj, dict) else None
                if m and isinstance(amount, (int, float)) and int(amount) > 0:
                    by_node[int(m.group(1))] = int(amount)
            for value in node.values():
                walk(value)
        elif isinstance(node, list):
            for value in node:
                walk(value)

    walk(data)
    check(
        by_node == {15: 6000, 16: 4000, 17: 8000},
        "H-H27 authored OldManor nodes are Node_16=4000/Node_15=6000/Node_17=8000",
        repr(by_node),
    )
    check(
        pc.qg_loot_goals(pc.LOOT_GOAL_QUESTS["Mission.OldManor.LootTheRoom"])
        == [4000, 6000, 8000],
        "H-H27 OldManor ladder is [4000,6000,8000]",
    )
    check(
        "Mission.OldManor.LootTheRoom" in pc.LOOT_GOAL_QUESTS,
        "H-H27 LOOT_GOAL_QUESTS carries the OldManor row",
    )
    entry = pc.mission_row_entry(
        pc.TABLES / "DT_Missions_OldManor.json", "Mission.OldManor.LootTheRoom"
    )
    check(
        entry["durations"] == [4500.0, 1800.0, 1500.0],
        "H-H27 OldManor side row is 4500/1800/1500 s",
        repr(entry["durations"]),
    )
    check(
        "Mission.OldManor.LootTheRoom" in pc.SIDE_MISSIONS,
        "H-H27 SIDE_MISSIONS carries the OldManor row",
    )

    pq = load_producer("parse_quests")
    missions = {
        mid: {"id": mid}
        for mid in (
            "Mission.OldManor.Vault",
            "Mission.OldManor.Set",
            "Mission.OldManor.LootTheRoom",
        )
    }
    warnings: list[str] = []
    oldmanor = pq.load_oldmanor_briefings(missions, warnings)
    check(
        sorted(oldmanor) == sorted(missions),
        "H-H27 all 3 OldManor missions get briefing records",
        repr(sorted(oldmanor)),
    )
    check(
        oldmanor["Mission.OldManor.Vault"]["variant_count"] == 5
        and oldmanor["Mission.OldManor.Set"]["variant_count"] == 5
        and oldmanor["Mission.OldManor.LootTheRoom"]["variant_count"] == 4,
        "H-H27 briefing variant counts are 5/5/4",
    )
    check(
        all(oldmanor[mid]["text"].strip() for mid in missions),
        "H-H27 every OldManor briefing text is non-empty",
    )
    check(
        "Oldmanor.LootTheRoom.Briefing.Var1"
        in [v["key"] for v in oldmanor["Mission.OldManor.LootTheRoom"]["variants"]],
        "H-H27 authored Oldmanor (lowercase m) spelling preserved",
    )
    check(
        oldmanor["Mission.OldManor.Vault"]["runtime_substitution_gap"] == ["Item"],
        "H-H27 Vault {Item} gap is explicitly flagged",
    )
    brief_check = pq.validate_briefings(oldmanor)
    check(
        brief_check["ok"] and not brief_check["failures"],
        "H-H27 briefing validation passes with the carried gap",
        repr(brief_check),
    )
    check(
        any("OldManor.Vault" in c for c in brief_check.get("carried", [])),
        "H-H27 carried gap is reported, not silent",
        repr(brief_check.get("carried")),
    )
    facts = pq.load_matchquest_facts([])
    check(len(facts) == 12, "H-H27 12 MatchQuest fact rows", str(len(facts)))
    check(
        "OldManor.Set.Briefing" in facts and "Oldmanor.LootTheRoom" in facts,
        "H-H27 MatchQuest Set/LootTheRoom briefing rows present",
    )


# ---------------------------------------------------------------- H-H28 ---


def test_h28() -> None:
    pd = load_producer("parse_devices")
    bp = pd.BlueprintIndex()
    table = pd.hearing_stim_table()
    defaults = pd.family_defaults(bp, table)

    vault = defaults["vault_door"]
    variants = vault["variants"]
    check(
        variants["BP_VaultDoor_Sliding_C"]["slide_seconds"] == 8.0
        and variants["BP_VaultDoor_SlidingDouble_C"]["slide_seconds"] == 8.0,
        "H-H28 authored vault variants measure TimelineLength 8.0",
    )
    check(
        vault["slide_seconds"] == variants["BP_VaultDoor_Sliding_C"]["slide_seconds"],
        "H-H28 family slide_seconds derives from the authored variant",
        repr(vault["slide_seconds"]),
    )
    check(
        "TimelineLength" in vault.get("slide_seconds_source", ""),
        "H-H28 slide default cites the authored timeline",
        vault.get("slide_seconds_source", ""),
    )
    check(
        vault["_lockConfig"]["MaxLockLevel"] == 4
        and "BP_VaultDoor_Sliding_C" in vault["_lockConfig"]["MaxLockLevel_source"],
        "H-H28 MaxLockLevel 4 sourced from the vault class merged CDO",
        repr(vault["_lockConfig"]),
    )

    metric = defaults["noise_alarm"]["metric"]
    check(
        metric["trigger_seconds"] == 0.5,
        "H-H28 noise trigger_seconds stays the authored 0.5 s",
    )
    check(
        "trigger_overrides" not in metric and "trigger_nulls" not in metric,
        "H-H28 hardcoded noise census keys are gone",
        repr(sorted(metric)),
    )
    check(
        "_triggeringDuration=0.5" in metric.get("trigger_seconds_source", ""),
        "H-H28 noise default cites the authored placement overrides",
        metric.get("trigger_seconds_source", ""),
    )

    # Independent placement census: 11 overrides at 0.5, 125 null-carry.
    over = 0
    null = 0
    bad: list = []
    for fname in (
        "extracted/json/Maps/Guildhall/Guildhall_Gameplay.json",
        "extracted/json/Maps/OldManor/OldManor_Gameplay.json",
    ):
        data = json.loads((ROOT / fname).read_text(encoding="utf-8"))

        def walk(node) -> None:
            nonlocal over, null
            if isinstance(node, dict):
                if node.get("Type") == "BP_Trap_Action_NoiseAlarm_C":
                    props = node.get("Properties") or {}
                    if "_triggeringDuration" in props:
                        over += 1
                        if props["_triggeringDuration"] != 0.5:
                            bad.append(props["_triggeringDuration"])
                    else:
                        null += 1
                for value in node.values():
                    walk(value)
            elif isinstance(node, list):
                for value in node:
                    walk(value)

        walk(data)
    check(over == 11 and not bad, "H-H28 11 placed overrides serialize 0.5 s")
    check(null == 125, "H-H28 125 placements carry null", str(null))

    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    dev = ledger["parse_devices"]
    check(
        dev["unreviewed_baseline"]["count"]
        == len(dev["unreviewed_baseline"]["names"])
        == 147,
        "H-H28 device ledger is 147 after the vault/noise review",
    )
    check(
        dev["reviewed"]["SlideDistance"].startswith("H-H28")
        and dev["reviewed"]["_triggeringDuration"].startswith("H-H28"),
        "H-H28 reviewed params cite the wave",
    )
    systems = ledger.get("unparsed_ue_systems", {})
    check(
        all(
            systems.get(k, {}).get("reason")
            for k in (
                "gameplay_abilities",
                "anim_montage",
                "timeline_template",
                "materials",
                "lockdown_ambient",
                "multi_spawner_sibling_drop",
                "bp_puddle",
            )
        ),
        "H-H28 every carried UE system has an explicit reason",
    )


def main() -> int:
    global PASSED
    test_h25()
    test_h26()
    test_h27()
    test_h28()
    print(f"PASS: {PASSED} checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
