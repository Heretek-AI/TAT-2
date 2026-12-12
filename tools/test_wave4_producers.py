#!/usr/bin/env python3
"""Wave-4 producer regressions for H-H25-H-H28 (stdlib only, pure/fixture).

Run with: ``python3 tools/test_wave4_producers.py``

Every check asserts measured authored values/paths from the read-only
``extracted/`` tree (independently re-scanned, never copied from a producer's
output) or the payload a producer builds into a temporary directory. Nothing
here writes to ``game/data/generated/`` and nothing runs ``make normalize``:
the integration owns the main-checkout regenerate.

R5 (audit-20261204-wave4-review) extends the ledger to per-item Tier 1:
all 147 device + all 1122 material params carry an explicit [R5:...] resolution
in ``parser_ignored_params.json`` (unreviewed baselines are zero), the GA 181 /
AnimMontage 213-vs-317 / Timeline 67 / Puddle systems carry per-system reviews
with counting rules, and every pin below fails on an unresolved item: the
ledger-completeness pin, the live producer regens into temp dirs (coverage
must equal the reviewed set; parsed params must be emitted; carried params
must not leak), and the live ground-truth rescans.

Authored citations under test
  H-H25  GE_HealthPickup.json (0.33 x HealthMax),
         GA_HoldThrowable.json (MaxSpeed 2300 cm/s = 23.0 m/s),
         BP_Throwable_Base_Projectile.json (stim tag
         AI.Stim.Hearing.ProjectileImpact) +
         DT_HearingStimProperties.json (ProjectileImpact MaxRange 1500 cm).
  H-H26  DefaultGame.ini [TATProgressionSettings] XP awards incl.
         CoopXPMultiplier=1.5, [TATLootSettings] DefaultLootSlotSize [1,1,3]
         (Wave 3: index-to-tier resolved by ETATLootType order).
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
        and slots["index_to_tier"].startswith("ETATLootType order")
        and slots["authored_by_tier"] == {"major": 3, "minor": 1, "none": 1},
        "H-H26 slot array is [1,1,3] mapped by ETATLootType order (Wave3)",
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
        and "AUTHORED" in payload["slot_cost_basis"]["status"]
        and payload["slot_cost_basis"]["ini_default_loot_slot_size"]["authored_by_tier"]
        == {"major": 3, "minor": 1, "none": 1}
        and "major_slot_cost" not in payload["port_decisions"],
        "H-H26/Wave3 slot_cost_port minor+major authored via ETATLootType ini indices",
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
    # Synthetic fail-closed regression (#349 T13/T14): a token appearing
    # only in Var2 must join the placeholder union over ALL variants, the
    # record must be retained (not dropped), and validate_briefings must
    # fail on it — while the carried Vault {Item} allowance still passes.
    orig_table = pq.OLDMANOR_CLUES_TABLE
    orig_facts_loader = pq.load_matchquest_facts
    try:
        with tempfile.TemporaryDirectory(prefix="test_wave4_h27_synth_") as tmp:
            synth_path = Path(tmp) / "ST_Synthetic_OldManor.json"
            synth_path.write_text(
                json.dumps(
                    [
                        {
                            "Name": "ST_Synthetic_OldManor",
                            "StringTable": {
                                "TableNamespace": "Synthetic",
                                "KeysToEntries": {
                                    "OldManor.Set.Briefing.Var1": "A plain letter.",
                                    "OldManor.Set.Briefing.Var2": "A letter with {Unexpected}.",
                                    "OldManor.Vault.Briefing.Var1": "Steal the {Item}.",
                                    "OldManor.Vault.Briefing.Var2": "Take the {Item} quietly.",
                                },
                            },
                        }
                    ]
                ),
                encoding="utf-8",
            )
            pq.OLDMANOR_CLUES_TABLE = synth_path
            pq.load_matchquest_facts = lambda warnings: {}
            synth = pq.load_oldmanor_briefings(
                {
                    "Mission.OldManor.Set": {"id": "Mission.OldManor.Set"},
                    "Mission.OldManor.Vault": {"id": "Mission.OldManor.Vault"},
                },
                [],
            )
            check(
                "Mission.OldManor.Set" in synth,
                "H-H27 synthetic Var2-token record retained despite uncarried gap",
                repr(sorted(synth)),
            )
            check(
                "Unexpected" in synth["Mission.OldManor.Set"]["placeholders"]
                and "Unexpected"
                in synth["Mission.OldManor.Set"]["unknown_placeholders"],
                "H-H27 synthetic Var2-only {Unexpected} joins the all-variant union",
                repr(synth["Mission.OldManor.Set"].get("placeholders")),
            )
            check(
                synth["Mission.OldManor.Vault"]["placeholders"] == ["Item"]
                and synth["Mission.OldManor.Vault"]["runtime_substitution_gap"]
                == ["Item"],
                "H-H27 synthetic Vault {Item} carried allowance preserved",
                repr(synth["Mission.OldManor.Vault"].get("placeholders")),
            )
            synth_check = pq.validate_briefings(synth)
            check(
                not synth_check["ok"]
                and any("Unexpected" in f for f in synth_check["failures"]),
                "H-H27 synthetic uncarried Var2 token fails closed in validate_briefings",
                repr(synth_check),
            )
            check(
                any("OldManor.Vault" in c for c in synth_check.get("carried", [])),
                "H-H27 synthetic Vault {Item} reported carried, not failed",
                repr(synth_check.get("carried")),
            )
    finally:
        pq.OLDMANOR_CLUES_TABLE = orig_table
        pq.load_matchquest_facts = orig_facts_loader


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
        dev["unreviewed_baseline"]["count"] == 0
        and dev["unreviewed_baseline"]["names"] == [],
        "H-H28 device ledger has zero unreviewed params after the R5 review",
        repr(dev["unreviewed_baseline"]),
    )
    check(
        dev["h28_census"]["count"] == 147 and len(dev["h28_census"]["names"]) == 147,
        "H-H28 frozen device census is 147 names",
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
                "gameplay_effects",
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


# ---------------------------------------------------------------- R5 ---

R5_DEVICE_TAGS = {
    "parsed-default",
    "parsed-param",
    "parsed-consumer",
    "ignored-infra",
    "infra-component",
    "infra-engine",
    "carried-audio",
    "carried-renderer",
    "carried-gameplay",
    "carried-vfx",
    "carried-ui",
    "carried-ai",
    "carried-hearing",
}
R5_MATERIAL_TAGS = {
    "parsed-instance",
    "carried-gameplay",
    "carried-ui",
    "carried-renderer",
}
R5_DEVICE_TAG_COUNTS = {
    "parsed-default": 24,
    "parsed-param": 1,
    "parsed-consumer": 5,
    "ignored-infra": 16,
    "infra-component": 3,
    "infra-engine": 1,
    "carried-audio": 35,
    "carried-renderer": 26,
    "carried-gameplay": 22,
    "carried-vfx": 2,
    "carried-ui": 3,
    "carried-ai": 8,
    "carried-hearing": 1,
}
R5_MATERIAL_TAG_COUNTS = {
    # Depth-1 closure (2026-12-09): DensityMap left `reviewed` for the
    # documented `reclassified` section (producer classifies it into
    # texs.opacity since W5, PAR-08 VERIFIED_EXACT; coverage regen excludes
    # it). Reviewed set 1132 -> 1131; the exit is documented in the ledger,
    # not silent. carried-renderer 446 -> 445.
    "parsed-instance": 651,
    "carried-renderer": 445,
    "carried-gameplay": 23,
    "carried-ui": 12,
}
# Material samples verified through the producer's own _extract_real_params:
# (param, extracted/json relpath, authored real value).
R5_MATERIAL_INSTANCE_SAMPLES = (
    ("Fresnel Exp", "Graphics/MI_XrayClue.json", 1.0),
    ("UV Tiling", "MaterialLibrary/Environment/Brick/MI_OldBricksA.json", 2.0),
    (
        "Desaturation",
        "MaterialLibrary/Environment/Brick/MI_OldBricksA_Nanite.json",
        0.36,
    ),
    ("AnimPhaseTime", "Art/Effects/Hotwire/MI_Hotwire_Electricity.json", 4.0),
    ("U Tiling", "MaterialLibrary/Environment/Brick/MI_OldBricksA.json", 1.0),
    ("RotateUv", "MaterialLibrary/Environment/Brick/MI_CivicBrickA.json", 0.0),
    (
        "AO Contrast",
        "MaterialLibrary/Environment/Stone/FloorExterior/ML/MI_FloorStoneBlockF.json",
        0.0,
    ),
    ("U Offset", "MaterialLibrary/Environment/Brick/MI_OldBricksA_Nanite.json", 1.0),
    ("V Tiling", "MaterialLibrary/Environment/Brick/MI_OldBricksA.json", 1.0),
    ("V Offset", "MaterialLibrary/Environment/Brick/MI_OldBricksA_Nanite.json", 1.0),
)


def _r5_tag(reason: str) -> str:
    m = re.match(r"\[R5:([a-z-]+)\]", reason)
    return m.group(1) if m else ""


def test_r5_ledger_complete() -> None:
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    for section, census_count, tag_set, tag_counts in (
        ("parse_devices", 147, R5_DEVICE_TAGS, R5_DEVICE_TAG_COUNTS),
        ("parse_materials", 1122, R5_MATERIAL_TAGS, R5_MATERIAL_TAG_COUNTS),
    ):
        entry = ledger[section]
        check(
            entry["unreviewed_baseline"]["count"] == 0
            and entry["unreviewed_baseline"]["names"] == [],
            f"R5 {section} has zero unreviewed params",
            repr(entry["unreviewed_baseline"]),
        )
        check(
            "not reviewed" not in json.dumps(entry),
            f"R5 {section} carries no 'not reviewed' label",
        )
        census = entry["h28_census"]
        check(
            census["count"] == census_count and len(census["names"]) == census_count,
            f"R5 {section} frozen H-H28 census is {census_count} names",
        )
        reviewed = entry["reviewed"]
        # Depth-1 closure: a census name may exit `reviewed` ONLY via the
        # documented `reclassified` section (producer now classifies it).
        reclassified = set(entry.get("reclassified", {}).keys()) - {"note"}
        missing = [
            n for n in census["names"] if n not in reviewed and n not in reclassified
        ]
        check(
            not missing,
            f"R5 {section} every census name is reviewed (or documented reclassified)",
            repr(missing[:5]),
        )
        bad_tags: list = []
        counts: dict = {}
        for name, reason in reviewed.items():
            if name in ("SlideDistance", "_triggeringDuration"):
                continue
            tag = _r5_tag(reason)
            if tag not in tag_set:
                bad_tags.append(name)
            else:
                counts[tag] = counts.get(tag, 0) + 1
        check(
            not bad_tags,
            f"R5 {section} every reason carries a valid tag",
            repr(bad_tags[:5]),
        )
        check(
            counts == tag_counts,
            f"R5 {section} tag distribution matches the reviewed census",
            repr(counts),
        )


def test_r5_device_parsed_values() -> None:
    pd = load_producer("parse_devices")
    bp = pd.BlueprintIndex()
    table = pd.hearing_stim_table()
    defaults = pd.family_defaults(bp, table)

    goo = defaults["goo_pipe"]
    check(
        goo["auto_off_seconds"] == 7.0, "R5 goo auto_off_seconds is the authored 7.0 s"
    )
    check(
        goo["puddle_radius_cm"] == 200.0,
        "R5 goo puddle_radius_cm is the authored 200.0",
    )
    check(
        goo["puddle_spawn_interval_seconds"] == 2.5,
        "R5 goo puddle_spawn_interval_seconds is the authored 2.5 s",
    )
    check(
        goo["puddle_emitter_velocity_cm_s"] == {"min": 250.0, "max": 600.0},
        "R5 goo emitter velocity range is the authored {250, 600}",
    )
    check(
        goo["puddle_emitter_particle_count"] == {"min": 3, "max": 3},
        "R5 goo emitter particle count is the authored {3, 3}",
    )
    check(
        goo["puddle_trace_cone_deg"] == 45.0,
        "R5 goo puddle_trace_cone_deg is the authored 45.0",
    )

    turret = defaults["turret"]
    check(turret["beam_distance_cm"] == 2500.0, "R5 turret beam_distance_cm is 2500.0")
    check(turret["reset_seconds"] == 10.0, "R5 turret reset_seconds is 10.0")
    check(turret["_fireRate"] == 1.0, "R5 turret _fireRate is 1.0")
    check(
        turret["fire_interval_seconds_by_difficulty"] == [1.0, 0.5, 0.33],
        "R5 turret fire intervals by difficulty are [1.0, 0.5, 0.33]",
        repr(turret["fire_interval_seconds_by_difficulty"]),
    )
    check(
        isinstance(turret["_difficultyToTuningMap"], list)
        and len(turret["_difficultyToTuningMap"]) == 3,
        "R5 turret _difficultyToTuningMap carries the 3 authored difficulty rows",
    )

    plate = defaults["pressure_plate"]
    check(
        plate["trigger_seconds"] == 1.5,
        "R5 plate trigger_seconds is the authored 1.5 s",
    )
    check(plate["reset_seconds"] == 0.2, "R5 plate reset_seconds is the authored 0.2 s")
    check(plate["overlap_radius_cm"] == 45.0, "R5 plate overlap_radius_cm is 45.0")
    check(plate["timeline_seconds"] == 0.2, "R5 plate timeline_seconds is 0.2")
    check(
        plate["damage"]["DamageAmount"]["Value"] == 10.0
        and plate["damage"]["DamageType"]["TagName"] == "DamageType.Physical",
        "R5 plate damage is the authored 10.0 Physical",
    )
    check(
        plate["hearing_stim"]["tag"] == "AI.Stim.Hearing.Tool.JawTrapTrigger",
        "R5 plate hearing stim is the authored JawTrapTrigger tag",
        repr(plate["hearing_stim"].get("tag")),
    )
    check(
        plate["require_power_to_trigger"] is True,
        "R5 plate require_power_to_trigger is the authored true",
    )

    beam = defaults["light_beam"]
    check(
        beam["trigger_seconds"] == 0.5, "R5 beam trigger_seconds is the authored 0.5 s"
    )
    check(beam["reset_seconds"] == 0.2, "R5 beam reset_seconds is the authored 0.2 s")
    check(
        beam["require_power_to_trigger"] is True,
        "R5 beam require_power_to_trigger is the authored true",
    )

    slow = defaults["ward_slow"]
    check(slow["WardInitiallyActive"] is False, "R5 ward_slow initially inactive")
    check(
        slow["WardImmunityDuration"] == 1.0,
        "R5 ward_slow immunity is the authored 1.0 s",
    )
    check(
        slow["activate_hold_seconds"] == 1.0, "R5 ward_slow hold is the authored 1.0 s"
    )
    check(slow["slow_seconds"] == 6.0, "R5 ward_slow slow_seconds is 6.0")
    check(slow["slow_multiplier"] == 0.25, "R5 ward_slow slow_multiplier is 0.25")
    check(slow["magic_damage"] == 50.0, "R5 ward_slow magic_damage is 50.0")
    blocker = defaults["ward_blocker"]
    check(blocker["WardInitiallyActive"] is False, "R5 ward_blocker initially inactive")
    check(
        blocker["ImpactFXCooldown"] == 1.0,
        "R5 ward_blocker cooldown is the authored 1.0 s",
    )

    alarm = defaults["alarm_eye"]
    check(
        alarm["_secondsUntilAlarmTriggers"] == 2.0,
        "R5 alarm delay is the authored 2.0 s",
    )
    check(
        alarm["alarm_delay_multipliers_by_difficulty"] == [1.0, 0.5, 0.1],
        "R5 alarm delay multipliers are [1.0, 0.5, 0.1]",
        repr(alarm["alarm_delay_multipliers_by_difficulty"]),
    )
    check(
        alarm["alarm_delay_seconds_by_difficulty"] == [2.0, 1.0, 0.2],
        "R5 alarm delay seconds are [2.0, 1.0, 0.2]",
        repr(alarm["alarm_delay_seconds_by_difficulty"]),
    )

    switch = defaults["power_switch"]
    check(
        switch["starts_on"] is False, "R5 power_switch starts_on is the authored false"
    )
    check(
        switch["_state_default"] == {"ChangedServerTime": 0.0, "bIsOn": False},
        "R5 power_switch _state_default is the authored struct",
        repr(switch["_state_default"]),
    )

    lamp = turret.get("lamp") or {}
    check(
        lamp.get("cdo_light_intensity") == 15.0,
        "R5 turret lamp cdo_light_intensity is the authored 15.0",
        repr(lamp.get("cdo_light_intensity")),
    )

    # parsed-param: the alarm per-instance path consumes the tracking yaw.
    import types

    rec = types.SimpleNamespace(family="alarm_eye", cls="BP_MagicAlarm_C")
    out = pd.device_params(rec, {"_trackingAngleRestrictionYaw": 90.0})
    check(
        out.get("_trackingAngleRestrictionYaw") == 90.0,
        "R5 alarm device_params consumes _trackingAngleRestrictionYaw per instance",
        repr(out.get("_trackingAngleRestrictionYaw")),
    )

    # parsed-consumer: the Godot side adopts the authored prompt keys/strings.
    goo_src = (ROOT / "game" / "src" / "devices" / "goo_pipe.gd").read_text(
        encoding="utf-8"
    )
    for key in ("PromptCloseValve", "PromptOpenValve", "Close Valve", "Open Valve"):
        check(f'"{key}"' in goo_src, f"R5 goo_pipe.gd adopts the authored {key}")
    lantern_src = (
        ROOT / "game" / "src" / "interact" / "toggleable_lantern.gd"
    ).read_text(encoding="utf-8")
    for key in ("PromptTurnOff", "PromptTurnOn", "Turn Off", "Turn On"):
        check(
            f'"{key}"' in lantern_src,
            f"R5 toggleable_lantern.gd adopts the authored {key}",
        )
    ward_src = (ROOT / "game" / "src" / "devices" / "ward_zone.gd").read_text(
        encoding="utf-8"
    )
    for key in ("WARD_ACTIVE_COLOR", "FF4DFD", "7DFFB2"):
        check(key in ward_src, f"R5 ward_zone.gd adopts the authored {key}")


def test_r5_material_instance_samples() -> None:
    pm = load_producer("parse_materials")
    for name, rel, want in R5_MATERIAL_INSTANCE_SAMPLES:
        doc = read_json(rel)
        props = doc[0].get("Properties") or {}
        params, vectors, _switches, _render, _phys = pm._extract_real_params(props)
        got = params.get(name, vectors.get(name, "<absent>"))
        check(
            got == want,
            f"R5 material instance authors {name}={want} ({rel})",
            repr(got),
        )


def test_r5_regen_devices() -> None:
    pd = load_producer("parse_devices")
    for rel in (
        "game/data/generated/tables/AI/Data/DT_HearingStimProperties.json",
        "game/data/generated/gameplay/contracts.json",
    ):
        check((ROOT / rel).is_file(), f"R5 devices regen input present: {rel}")
    with tempfile.TemporaryDirectory(prefix="test_wave4_r5_devices_") as tmp:
        out = Path(tmp) / "gameplay" / "devices_runtime.json"
        check(pd._run(out) == 0, "R5 parse_devices regenerates into a temp dir")
        regen = json.loads(
            (Path(tmp) / "parser_coverage" / "parse_devices.json").read_text(
                encoding="utf-8"
            )
        )
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    reviewed = ledger["parse_devices"]["reviewed"]
    ignored = set(pd.IGNORED_DEVICE_PARAMS)
    # Every reviewed name except the explicitly ignored infra set must appear
    # in a fresh coverage regen (the two H-H28 names included: consumed for
    # some families but unclassified for others). Anything else in the regen
    # is a new unreviewed param; anything missing is a silent drop.
    expected = {n for n in reviewed if n not in ignored}
    regen_names = [e["param"] for e in regen]
    check(
        sorted(regen_names) == sorted(expected),
        "R5 regenerated device coverage is exactly the reviewed-minus-ignored set",
        f"regen={len(regen_names)} expected={len(expected)}",
    )
    outside = [e["param"] for e in regen if e["param"] not in reviewed]
    check(
        not outside, "R5 every regenerated device param is reviewed", repr(outside[:5])
    )
    leaked = [n for n in ignored if n in regen_names]
    check(
        not leaked,
        "R5 ignored infra params stay out of the regenerated coverage",
        repr(leaked[:5]),
    )


def test_r5_regen_materials() -> None:
    pm = load_producer("parse_materials")
    check(
        (ROOT / "extracted" / "assets").is_dir(),
        "R5 materials regen input present: extracted/assets",
    )
    with tempfile.TemporaryDirectory(prefix="test_wave4_r5_materials_") as tmp:
        check(pm._run(Path(tmp)) == 0, "R5 parse_materials regenerates into a temp dir")
        mats = json.loads((Path(tmp) / "materials.json").read_text(encoding="utf-8"))
        regen = json.loads(
            (Path(tmp) / "parser_coverage" / "parse_materials.json").read_text(
                encoding="utf-8"
            )
        )
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    reviewed = ledger["parse_materials"]["reviewed"]
    regen_names = [e["param"] for e in regen]
    # RC-A1 (2026-12-12): _scalar_kept now keeps master-default scalars
    # (was an allow-list dropping 1,131 names / 40,321 occurrences incl.
    # all M_Sky scalars). The 332 carried-renderer *scalar* names are now
    # emitted as params (verified live: all 651 R5 parsed-instance params
    # still emitted, 0 dropped); the unclassified coverage therefore holds
    # only the still-dropped set (vectors/textures not in the PBR map).
    # The exact-set check becomes: regen == reviewed-carried-reclassified
    # minus names now emitted, and NO regen name is outside reviewed.
    emitted_for_coverage: set = set()
    for _k, _m in mats.items():
        if isinstance(_m, dict):
            emitted_for_coverage.update((_m.get("params") or {}).keys())
            emitted_for_coverage.update((_m.get("vectors") or {}).keys())
    check(
        not [n for n in regen_names if n not in reviewed],
        "R5 regenerated material coverage has no unreviewed param",
        f"regen-not-reviewed={[n for n in regen_names if n not in reviewed][:5]}",
    )
    still_carried = {
        n
        for n, r in reviewed.items()
        if _r5_tag(r) != "parsed-instance" and n not in emitted_for_coverage
    }
    # Coverage also records texture/vector params the producer classifies
    # under a different slot (texs/switches), so regen legitimately holds
    # parsed-instance names classified elsewhere; the invariant that
    # matters is: every still-carried name IS in regen (nothing silently
    # dropped from accounting) and nothing unreviewed appears (checked
    # above). Exact-set equality held pre-RC-A1 only because the scalar
    # allow-list was the sole drop path.
    check(
        still_carried <= set(regen_names),
        "R5 every still-carried param stays in coverage accounting",
        f"missing={sorted(still_carried - set(regen_names))[:5]}",
    )
    emitted: set = set()
    for _key, mat in mats.items():
        if not isinstance(mat, dict):
            continue
        emitted.update((mat.get("params") or {}).keys())
        emitted.update((mat.get("vectors") or {}).keys())
    missing: list = []
    leaking: list = []
    for name, reason in reviewed.items():
        tag = _r5_tag(reason)
        if tag == "parsed-instance":
            if name not in emitted:
                missing.append(name)
        else:
            if name in emitted:
                leaking.append(name)
    check(not missing, "R5 every parsed-instance param is emitted", repr(missing[:5]))
    # RC-A1: carried *scalar* params are now deliberately emitted (master
    # defaults kept); only carried vector/texture params — whose names the
    # vector allow-list still drops — must not leak. The leaking set is
    # therefore restricted to non-scalar-classified names: a name is a
    # leak iff it is carried AND now emitted as a *vector* (params kept
    # scalars are the RC-A1 reclassification, documented in the producer).
    vector_emitted: set = set()
    for _k, _m in mats.items():
        if isinstance(_m, dict):
            vector_emitted.update((_m.get("vectors") or {}).keys())
    vector_leaking = [n for n in leaking if n in vector_emitted]
    check(
        not vector_leaking,
        "R5 no carried vector param leaks into emitted vectors (RC-A1 params kept)",
        repr(vector_leaking[:5]),
    )


def test_r5_systems() -> None:
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    systems = ledger.get("unparsed_ue_systems", {})

    ga_files: list = []
    for path in (EX).rglob("GA_*.json"):
        ga_files.append(path)
    check(len(ga_files) == 181, "R5 live census is 181 GA files", str(len(ga_files)))

    primary = 0
    mentions = 0
    delta_cats: dict = {}
    for path in EX.rglob("*.json"):
        try:
            text = path.read_text(encoding="utf-8")
        except Exception:
            continue
        if "AnimMontage" not in text:
            continue
        mentions += 1
        if re.search(r'"Type"\s*:\s*"AnimMontage"', text):
            primary += 1
        else:
            try:
                doc = json.loads(text)
            except Exception:
                delta_cats["<unparsed>"] = delta_cats.get("<unparsed>", 0) + 1
                continue
            if isinstance(doc, dict):
                cat = str(doc.get("Type"))
            elif isinstance(doc, list) and doc and isinstance(doc[0], dict):
                cat = "list-first-" + str(doc[0].get("Type"))
            else:
                cat = "other"
            delta_cats[cat] = delta_cats.get(cat, 0) + 1
    check(
        primary == 213,
        "R5 live census is 213 primary AnimMontage exports",
        str(primary),
    )
    check(
        mentions == 317,
        "R5 live census is 317 files mentioning AnimMontage",
        str(mentions),
    )
    check(
        mentions - primary == 104,
        "R5 AnimMontage delta is 104 referencers, not montages",
        str(mentions - primary),
    )
    check(
        delta_cats.get("list-first-BlueprintGeneratedClass") == 66,
        "R5 66 BPs reference montages without owning them",
        repr(sorted(delta_cats.items())),
    )

    timelines = 0
    for path in EX.rglob("*.json"):
        try:
            text = path.read_text(encoding="utf-8")
        except Exception:
            continue
        if re.search(r'"Type"\s*:\s*"TimelineTemplate"', text):
            timelines += 1
    check(
        timelines == 67, "R5 live census is 67 TimelineTemplate exports", str(timelines)
    )

    puddle_dir = EX / "Art" / "Effects" / "Puddles"
    puddle_files = (
        sorted(p.name for p in puddle_dir.glob("*.json")) if puddle_dir.is_dir() else []
    )
    check(
        puddle_files
        == [
            "BP_Puddle.json",
            "M_Decal_Puddle.json",
            "T_Decal_Puddle_1_Normal.json",
            "T_Decal_Puddle_1_Opacity.json",
            "T_Decal_Puddle_4_Opacity.json",
            "T_Decal_Puddle_5_Opacity.json",
        ],
        "R5 puddle system is the 6 authored files",
        repr(puddle_files),
    )

    for key in (
        "gameplay_abilities",
        "gameplay_effects",
        "anim_montage",
        "timeline_template",
        "materials",
        "lockdown_ambient",
        "multi_spawner_sibling_drop",
        "bp_puddle",
    ):
        check(
            bool(systems.get(key, {}).get("reason")),
            f"R5 system {key} has an explicit reason",
        )
    check(
        len(systems.get("gameplay_abilities", {}).get("ga_files", [])) == 181,
        "R5 ledger lists all 181 GA files",
    )
    ge_live = sorted(p.relative_to(EX).as_posix() for p in EX.rglob("GE_*.json"))
    check(len(ge_live) == 180, "R5 live census is 180 GE files", str(len(ge_live)))
    check(
        systems.get("gameplay_effects", {}).get("ge_files", []) == ge_live,
        "R5 ledger lists all 180 GE files (sorted, live-equal)",
        f"ledger={len(systems.get('gameplay_effects', {}).get('ge_files', []))}",
    )
    check(
        len(systems.get("timeline_template", {}).get("timeline_files", [])) == 67,
        "R5 ledger lists all 67 Timeline files",
    )
    check(
        "counting_rule" in systems.get("anim_montage", {}),
        "R5 ledger records the AnimMontage counting rule",
    )
    check(
        "per_file" in systems.get("bp_puddle", {}),
        "R5 ledger records the per-file puddle review",
    )
    check(
        "resolved per-item" in systems.get("materials", {}).get("status", ""),
        "R5 materials system points at the per-item resolutions",
    )


def main() -> int:
    global PASSED
    test_h25()
    test_h26()
    test_h27()
    test_h28()
    test_r5_ledger_complete()
    test_r5_device_parsed_values()
    test_r5_material_instance_samples()
    test_r5_regen_devices()
    test_r5_regen_materials()
    test_r5_systems()
    print(f"PASS: {PASSED} checks")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
