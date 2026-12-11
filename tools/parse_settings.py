#!/usr/bin/env python3
"""
Parse the authored loot-inventory / payout settings into
game/data/generated/gameplay/loot_settings.json (W7S-S2).

Every value traces to a source JSON path recorded in "sources"; nothing is
invented. The runtime (src/interact/loot_inventory.gd) keeps the same numbers
as code constants and only overrides them when this file is readable, so a
missing generated table degrades to the documented authored defaults.

Authored inputs
  Core/BP_TATPlayerState.json
      TATLootInventoryComponent.InventorySlotMaxCapacity = 12
  Gameplay/Loot/Data/DT_LootInfo_{Minor,Major,Quest}.json
      UseSlotSizeOverride / SlotSizeOverride / IsLargeCarry / Value per row
  Gameplay/Tuning/DT_PlayerExperience.json
      XP category tags (11 rows incl. XP.Cooperative) with ST_PostMatch keys;
      the per-award amounts live in DefaultGame.ini (see xp_authored_awards)
  Gameplay/Tuning/CT_XPToLevel.json
      XPToLevel curve keys (per-level thresholds)
  extracted/raw/TAT/Config/DefaultGame.ini   (H-H26: the authored numbers
      behind the old port claims)
      [TATProgressionSettings] per-award XP amounts (LevelUpXP 500,
      XPPerMinute 0.6, MaximumTimeInGameXP 25, Win/Mission/Contracts 80/20/20,
      OpenQueue 5, Major/MinorLoot 6/2, LootingPlayerXPMultiplier 1.1,
      Easy/Normal/HardDifficultyXPMultiplier 1/2/3, CoopXPMultiplier 1.5)
      [TATLootSettings] DefaultLootSlotSize
      [0..2] = 1/1/3, declared and read from [TATLootSettings] only
      ([TATPlayerInventorySettings] carries no slot array). The ini never names the array indices, but the
      index-to-tier mapping is resolved by ETATLootType order
      (None=0, MinorLoot=1, MajorLoot=2, MAX=3 —
      tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:600-605 in the main
      checkout): index 1 (MinorLoot) = 1 and index 2 (MajorLoot) = 3, so the
      runtime-facing slot_cost_port minor/major values are AUTHORED. Quest
      has no ETATLootType member (DT_LootInfo_Quest rows carry MinorLoot x15
      / MajorLoot x30 lootTypes); the port quest-tier cost 1 is retained.
  Gameplay/Quests/DT_Missions_*.json (generated tables copy)
      Rewards[] money quantities (1000 on the shipped maps)
  StringTables/ST_Interactables.json
      authored prompt/error text ("INVENTORY FULL", stash prompts)
  Gameplay/Loot/Actors/BP_LootBagActor.json
      _minInteractDuration = 1.0 (the loot bag's one-second pickup beat)
  Gameplay/Loot/Actors/Stash/BP_LootStashInteractable.json
      Ability.Stash.Use / instant take animation tag

Port decisions (recorded in "port_decisions", not presented as authored):
  slot costs minor 1 / major 3 are AUTHORED (DefaultGame.ini
  DefaultLootSlotSize[ETATLootType] under [TATLootSettings]; see
  slot_cost_basis — DT row SlotSizeOverride=1 with UseSlotSizeOverride=false
  everywhere is the unused override, not the cost). The port quest tier
  (no ETATLootType member) costs 1, retained from the DT quest rows,
  the cap is enforced at pickup with the authored INVENTORY FULL line,
  each secret stash is a one-use deposit-all,
  kept ratio has NO dump source (KeptRatio grep = 0 hits): keys omitted
  from loot_settings.json; loot_inventory.gd keeps labelled
  STILL_UNVERIFIED constants (closer: native payout leg),
  a completed contract pays the mission reward once on a successful getaway.

Fails closed: any missing or unreadable source aborts with a non-zero exit.
"""

import json
import sys
from pathlib import Path

import parse_project_ini as ppi
import producer_cli

ROOT = Path(__file__).resolve().parent.parent
EX = ROOT / "extracted" / "json"
RAW_INI = ROOT / "extracted" / "raw" / "TAT" / "Config" / "DefaultGame.ini"
OUT = ROOT / "game" / "data" / "generated" / "gameplay" / "loot_settings.json"
MISSION_TABLES = ROOT / "game" / "data" / "generated" / "tables" / "Gameplay" / "Quests"

# Authored slot-cost array lives under [TATLootSettings] only
# (TATPlayerInventorySettings carries prompts/loadout rules, no slot array).
INV_SECTION = "/Script/TAT.TATLootSettings"

# ETATLootType order, resolved Wave 3 from the shipped header dump
# (tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:600-605, main checkout;
# not every checkout carries ue4ss output, so the order is pinned here and
# the ini array length is validated against it fail-closed):
#   enum class ETATLootType { None = 0, MinorLoot = 1, MajorLoot = 2, MAX = 3 };
# DefaultLootSlotSize[i] is the slot cost for the loot type with enum value i.
ETAT_LOOT_TYPE_ORDER = {"none": 0, "minor": 1, "major": 2}

PLAYER_STATE = "Core/BP_TATPlayerState.json"
LOOT_TABLES = {
    "minor": "Gameplay/Loot/Data/DT_LootInfo_Minor.json",
    "major": "Gameplay/Loot/Data/DT_LootInfo_Major.json",
    "quest": "Gameplay/Loot/Data/DT_LootInfo_Quest.json",
}
XP_CATEGORIES = "Gameplay/Tuning/DT_PlayerExperience.json"
XP_CURVE = "Gameplay/Tuning/CT_XPToLevel.json"
STRINGS = "StringTables/ST_Interactables.json"
LOOT_BAG = "Gameplay/Loot/Actors/BP_LootBagActor.json"
STASH_ACTOR = "Gameplay/Loot/Actors/Stash/BP_LootStashInteractable.json"
MISSION_REWARD_TABLES = {
    "guildhall": "DT_Missions_Guildhall.json",
    "old_manor": "DT_Missions_OldManor.json",
    "thieves_den": "DT_Missions_ThievesDen_Tutorial.json",
    "ftue": "DT_Missions_Tutorial.json",
}
PROMPT_KEYS = [
    "ErrorInventoryFull",
    "PromptStashDepositLoot",
    "PromptStashNoLoot",
    "PromptStashUsesRemaining",
    "PromptStashUse",
    "PromptTakeLootBagContents",
    "PromptStashStealLoot",
]


class Fail(Exception):
    pass


def load(rel: str):
    p = EX / rel
    if not p.is_file():
        raise Fail(f"missing source file: {rel}")
    try:
        return json.loads(p.read_text())
    except Exception as e:  # noqa: BLE001 - fail closed with the path
        raise Fail(f"unparseable source file {rel}: {e}")


def need(props: dict, key: str, where: str):
    if key not in props:
        raise Fail(f"missing property {key!r} in {where}")
    return props[key]


def find_export(data, type_name: str, name: str = "") -> dict:
    for entry in data:
        if not isinstance(entry, dict):
            continue
        if entry.get("Type") != type_name:
            continue
        if name and entry.get("Name") != name:
            continue
        return entry.get("Properties") or {}
    raise Fail(f"export not found: {type_name} {name}")


def _table_export(data, name: str) -> dict:
    """DataTable/CurveTable JSON keeps its rows at the export root.

    Unlike Blueprint exports these files have no Properties wrapper:
    {"Type": "DataTable", "Name": ..., "Rows": {...}}.
    """
    for entry in data if isinstance(data, list) else []:
        if isinstance(entry, dict) and entry.get("Name") == name:
            return entry
    raise Fail(f"table not found: {name}")


def tier_settings(rel: str) -> dict:
    data = load(rel)
    if not data or not isinstance(data, list):
        raise Fail(f"{rel}: no exports")
    props = data[0]
    rows = props.get("Rows")
    if not isinstance(rows, dict) or not rows:
        raise Fail(f"{rel}: no Rows")
    slot_sizes = sorted(
        {
            int(row.get("SlotSizeOverride", 1))
            for row in rows.values()
            if isinstance(row, dict)
        }
    )
    overrides = sorted(
        {
            bool(row.get("UseSlotSizeOverride", False))
            for row in rows.values()
            if isinstance(row, dict)
        }
    )
    large = sorted(
        key
        for key, row in rows.items()
        if isinstance(row, dict) and bool(row.get("IsLargeCarry", False))
    )
    values = [
        int(row.get("Value", 0))
        for row in rows.values()
        if isinstance(row, dict) and "Value" in row
    ]
    return {
        "rows": len(rows),
        "slot_size_values": slot_sizes,
        "use_slot_size_override": overrides,
        "is_large_carry_rows": large,
        "value_min": min(values) if values else 0,
        "value_max": max(values) if values else 0,
    }


def ini_awards_and_slots() -> tuple[dict, dict]:
    """Authored XP awards + slot-size array from DefaultGame.ini (H-H26).

    Reuses the parse_project_ini grammar (no duplicated ini logic). The
    progression scalars are explicitly named authored keys; the
    DefaultLootSlotSize array is declared and read only from
    [TATLootSettings] and mapped onto tiers by ETAT_LOOT_TYPE_ORDER
    (Wave 3: ETATLootType order resolved from the CXX header dump).
    """
    try:
        text = RAW_INI.read_text(encoding="utf-8")
    except OSError as e:
        raise Fail(f"missing authored ini: {RAW_INI.relative_to(ROOT)}: {e}")
    try:
        sections = ppi.parse_ini_text(text)
    except ppi.IniError as e:
        raise Fail(f"unparsable authored ini: {e}")
    missing = [s for s in [ppi.PROGRESSION, INV_SECTION] if s not in sections]
    if missing:
        raise Fail(f"ini sections absent: {missing}")
    prog = sections[ppi.PROGRESSION]
    try:
        awards = {
            "level_up_xp": ppi._int(prog, "LevelUpXP"),
            "xp_per_minute": ppi._float(prog, "XPPerMinute"),
            "maximum_time_in_game_xp": ppi._float(prog, "MaximumTimeInGameXP"),
            "win_xp": ppi._float(prog, "WinXP"),
            "mission_xp": ppi._float(prog, "MissionXP"),
            "contracts_xp": ppi._float(prog, "ContractsXP"),
            "open_queue_xp": ppi._float(prog, "OpenQueueXP"),
            "major_loot_xp": ppi._float(prog, "MajorLootXP"),
            "minor_loot_xp": ppi._float(prog, "MinorLootXP"),
            "looting_player_xp_multiplier": ppi._float(
                prog, "LootingPlayerXPMultiplier"
            ),
            "coop_xp_multiplier": ppi._float(prog, "CoopXPMultiplier"),
            "difficulty_xp_multipliers": {
                "Easy": ppi._float(prog, "EasyDifficultyXPMultiplier"),
                "Normal": ppi._float(prog, "NormalDifficultyXPMultiplier"),
                "Hard": ppi._float(prog, "HardDifficultyXPMultiplier"),
            },
        }
        slot_arrays = {}
        indexed = ppi.indexed_values(sections[INV_SECTION], "DefaultLootSlotSize")
        slot_arrays[INV_SECTION] = [v for _, v in indexed]
    except ppi.IniError as e:
        raise Fail(f"authored ini key error: {e}")
    first = slot_arrays[INV_SECTION]
    if len(first) != len(ETAT_LOOT_TYPE_ORDER):
        raise Fail(
            "DefaultLootSlotSize has %d entries, ETATLootType has %d members "
            "(None/MinorLoot/MajorLoot): refusing to guess the index mapping"
            % (len(first), len(ETAT_LOOT_TYPE_ORDER))
        )
    slots = {
        "default_loot_slot_size": first,
        "section": INV_SECTION,
        "index_to_tier": (
            "ETATLootType order (None=0, MinorLoot=1, MajorLoot=2; "
            "tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:600-605): "
            "DefaultLootSlotSize[i] is the cost of the loot type with enum "
            "value i"
        ),
        "authored_by_tier": {
            tier: first[idx] for tier, idx in sorted(ETAT_LOOT_TYPE_ORDER.items())
        },
    }
    return awards, slots


def mission_rewards() -> tuple[dict, dict]:
    rewards = {}
    sources = {}
    for map_id, name in MISSION_REWARD_TABLES.items():
        path = MISSION_TABLES / name
        if not path.is_file():
            raise Fail(f"missing mission table: {path.relative_to(ROOT)}")
        data = json.loads(path.read_text())
        rows = data.get("rows")
        if not isinstance(rows, dict) or not rows:
            raise Fail(f"{path.relative_to(ROOT)}: no rows")
        quantity = 0
        row_name = ""
        rows_with_rewards = []
        for row_key, row in rows.items():
            if not isinstance(row, dict):
                continue
            entries = row.get("Rewards") or []
            money = 0
            for entry in entries:
                if not isinstance(entry, dict):
                    continue
                rtype = str((entry.get("RewardType") or {}).get("ObjectName", ""))
                if "RewardType_Money" in rtype:
                    money += int(entry.get("Quantity", 0))
            if money > 0:
                rows_with_rewards.append(row_key)
                if quantity == 0:
                    quantity = money
                    row_name = row_key
        rewards[map_id] = quantity
        sources[map_id] = {
            "table": str(path.relative_to(ROOT)),
            "rows_with_rewards": sorted(rows_with_rewards),
            "money_rows": row_name,
        }
    return rewards, sources


def _run(OUT: Path) -> int:
    try:
        player = load(PLAYER_STATE)
        inv = find_export(
            player, "TATLootInventoryComponent", "TATLootInventoryComponent"
        )
        slots = int(need(inv, "InventorySlotMaxCapacity", "TATLootInventoryComponent"))
        if slots <= 0:
            raise Fail(f"invalid InventorySlotMaxCapacity {slots}")

        loot_tables = {tier: tier_settings(rel) for tier, rel in LOOT_TABLES.items()}

        xp_rows = load(XP_CATEGORIES)
        xp_table = _table_export(xp_rows, "DT_PlayerExperience")
        categories = sorted((xp_table.get("Rows") or {}).keys())
        if not categories:
            raise Fail("DT_PlayerExperience: no XP category rows")

        curve = load(XP_CURVE)
        curve_table = _table_export(curve, "CT_XPToLevel")
        curve_row = (curve_table.get("Rows") or {}).get("XPToLevel")
        if not isinstance(curve_row, dict):
            raise Fail("CT_XPToLevel: XPToLevel row missing")
        curve_keys = [
            {"level": float(k.get("Time", 0.0)), "xp": float(k.get("Value", 0.0))}
            for k in (curve_row.get("Keys") or [])
            if isinstance(k, dict)
        ]
        if not curve_keys:
            raise Fail("CT_XPToLevel: XPToLevel has no keys")

        strings = load(STRINGS)
        if not strings or not isinstance(strings[0].get("StringTable"), dict):
            raise Fail("ST_Interactables: StringTable missing")
        entries = (strings[0]["StringTable"]).get("KeysToEntries")
        if not isinstance(entries, dict):
            raise Fail("ST_Interactables: KeysToEntries missing")
        prompts = {}
        for key in PROMPT_KEYS:
            if key not in entries:
                raise Fail(f"ST_Interactables: missing {key}")
            prompts[key] = str(entries[key])

        bag = load(LOOT_BAG)
        bag_props = find_export(bag, "BP_LootBagActor_C", "Default__BP_LootBagActor_C")
        linger = float(need(bag_props, "_minInteractDuration", "BP_LootBagActor_C"))
        if linger <= 0.0:
            raise Fail(f"invalid loot-bag pickup beat {linger}")

        stash = load(STASH_ACTOR)
        stash_props = find_export(
            stash, "BP_LootStashInteractable_C", "Default__BP_LootStashInteractable_C"
        )
        stash_interact = str(
            (
                need(
                    stash_props, "_interactGameplayEvent", "BP_LootStashInteractable_C"
                )
                or {}
            ).get("TagName", "")
        )
        stash_anim = str(
            (
                need(
                    stash_props,
                    "_interactInstantAnimation",
                    "BP_LootStashInteractable_C",
                )
                or {}
            ).get("TagName", "")
        )
        if not stash_interact or not stash_anim:
            raise Fail("BP_LootStashInteractable_C: stash interact tags missing")

        rewards, reward_sources = mission_rewards()
        awards, slots_ini = ini_awards_and_slots()
        reward_fallback = 0
        for map_id in ("guildhall", "old_manor", "ftue"):
            if rewards.get(map_id, 0) > 0:
                reward_fallback = int(rewards[map_id])
                break
        if reward_fallback <= 0:
            raise Fail("no authored money reward found in the mission tables")

        payload = {
            "version": 1,
            "slots": slots,
            "cap_enforced": True,
            "slot_cost_authored": {
                tier: (values[0] if len(values) == 1 else 1)
                for tier, values in (
                    (t, info["slot_size_values"]) for t, info in loot_tables.items()
                )
            },
            # slot_cost_port minor/major come from authored_by_tier (the ini
            # array indexed by ETATLootType); quest keeps the explicit port
            # cost 1 (no ETATLootType member). Result unchanged for the
            # shipped [1,1,3] array: minor=1, major=3, quest=1.
            "slot_cost_port": {
                "minor": slots_ini["authored_by_tier"]["minor"],
                "major": slots_ini["authored_by_tier"]["major"],
                "quest": 1,
            },
            "slot_cost_basis": {
                "dt_rows": (
                    "DT_LootInfo_Minor/Major/Quest author SlotSizeOverride=1 "
                    "with UseSlotSizeOverride=false on every row "
                    "(see authored_slot_tables)"
                ),
                "ini_default_loot_slot_size": slots_ini,
                "status": (
                    "slot_cost_port minor/major are AUTHORED: DefaultGame.ini "
                    "[TATLootSettings] DefaultLootSlotSize[0..2]=1/1/3 indexed "
                    "by ETATLootType (None=0, MinorLoot=1, MajorLoot=2), so "
                    "minor=1 and major=3 (loot_inventory.gd reads "
                    "slot_cost_port). The DT rows' SlotSizeOverride=1 is the "
                    "unused override (UseSlotSizeOverride=false everywhere), "
                    "not the cost. Quest has no ETATLootType member "
                    "(DT_LootInfo_Quest rows are MinorLoot/MajorLoot types); "
                    "the port quest-tier cost 1 is retained from those rows"
                ),
            },
            "is_large_carry": {
                tier: info["is_large_carry_rows"] for tier, info in loot_tables.items()
            },
            "authored_slot_tables": loot_tables,
            "actor_linger_s": linger,
            # A1 kept-ratio invention fix: NO dump source exists for a kept
            # ratio (KeptRatio grep over extracted/json = 0 hits; only
            # KeptCarriedLootValue=0 UI vars on 2 BPUI dumps). The keys are
            # ABSENT (not 1.0/0.0 literals); loot_inventory.gd falls back to
            # its labelled STILL_UNVERIFIED constants. Counted below.
            "kept_ratio_status": {
                "status": "STILL_UNVERIFIED",
                "dump_hits": 0,
                "closer": "native payout calc via TatDump payout graph (kept_ratio leg)",
                "warnings_counted": 1,
            },
            "contract_rewards": rewards,
            "contract_reward_fallback": reward_fallback,
            "stash": {
                "kind": "stash",
                "uses_per_stash": 1,
                "one_use": True,
                "interact_gameplay_event": stash_interact,
                "interact_animation": stash_anim,
                "depositable_tiers": ["minor", "major"],
                "quest_items_depositable": False,
            },
            "prompts": prompts,
            "xp": {
                "curve_table": "CT_XPToLevel",
                "curve_row": "XPToLevel",
                "curve_keys": curve_keys,
                "categories": categories,
                "amounts_note": (
                    "DT_PlayerExperience authors category tags with ST_PostMatch "
                    "display keys; the per-award amounts are authored in "
                    "DefaultGame.ini [TATProgressionSettings] and emitted in "
                    "xp_authored_awards (project_settings.json progression is "
                    "the typed authority)."
                ),
                "amounts_source": (
                    "extracted/raw/TAT/Config/DefaultGame.ini "
                    "([TATProgressionSettings])"
                ),
            },
            "xp_authored_awards": awards,
            "port_decisions": {
                "capacity_refusal_line": prompts["ErrorInventoryFull"],
                "actor_linger_s": (
                    "The 1.0 s pickup beat reuses the authored loot-bag "
                    "_minInteractDuration; the port keeps the picked-up actor "
                    "visible for that beat instead of freeing it in the same frame."
                ),
                "secret_stash_one_use": (
                    "Each secret stash deposit is a one-use deposit-all; "
                    "the count is a port policy (no count is authored)."
                ),
                "kept_on_escape_capture": (
                    "Binary keep: a successful getaway keeps the carried haul, "
                    "a capture keeps only the already-stashed value."
                ),
            },
            "sources": {
                "slots": (
                    "extracted/json/Core/BP_TATPlayerState.json "
                    "(TATLootInventoryComponent.InventorySlotMaxCapacity)"
                ),
                "loot_tables": {
                    tier: f"extracted/json/{rel}" for tier, rel in LOOT_TABLES.items()
                },
                "xp_categories": f"extracted/json/{XP_CATEGORIES}",
                "xp_curve": f"extracted/json/{XP_CURVE}",
                "xp_authored_awards": (
                    "extracted/raw/TAT/Config/DefaultGame.ini "
                    "([TATProgressionSettings]; typed copy in "
                    "project_settings.json progression)"
                ),
                "slot_cost_ini": (
                    "extracted/raw/TAT/Config/DefaultGame.ini "
                    "([TATLootSettings] DefaultLootSlotSize; indices resolved "
                    "by ETATLootType order, CXXHeaderDump/TAT_enums.hpp:600-605)"
                ),
                "prompts": f"extracted/json/{STRINGS}",
                "actor_linger_s": (
                    f"extracted/json/{LOOT_BAG} (_minInteractDuration; port beat)"
                ),
                "stash_tags": f"extracted/json/{STASH_ACTOR}",
                "contract_rewards": reward_sources,
            },
        }
    except Fail as e:
        print(f"parse_settings: FAIL-CLOSED: {e}", file=sys.stderr)
        return 1

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(json.dumps(payload, indent=2) + "\n")
    print(
        f"wrote game/data/generated/gameplay/loot_settings.json "
        f"(slots={slots}, linger={linger}s, reward={reward_fallback}, "
        f"{len(categories)} XP categories)"
    )
    # A1: counted fail-closed warning — kept ratio has no dump source, so
    # the payload omits the keys and the consumer's STILL_UNVERIFIED
    # constants apply. Counted (warnings_counted) so the gap is data.
    print(
        "parse_settings: WARN kept_ratio STILL_UNVERIFIED "
        "(KeptRatio dump grep = 0 hits; keys omitted, closer=native payout leg)",
        file=sys.stderr,
    )
    return 0


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit loot_settings.json from player-state and tuning tables.",
        default_out=OUT.parent,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp / OUT.name), args.out_dir, "parse_settings"
        )
    return _run(args.out_dir / OUT.name)


if __name__ == "__main__":
    sys.exit(main())
