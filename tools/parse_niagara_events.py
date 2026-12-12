#!/usr/bin/env python3
"""Emit the Niagara event-enable table (UE-NIAGARA bridge, A5-01).

Reads the emitted systems catalogue (`game/data/generated/vfx/systems.json`),
the extracted Blueprint dumps (`extracted/json/**/BP_*.json`, every
`NiagaraComponent` export with its `bAutoActivate` flag), and the level
placements (`game/data/generated/levels/**/*.tatlevel.json`, `niagara[]` with
`source_actor`), then joins them against the curated authored-state table
below. Writes one versioned artifact:

  game/data/generated/vfx/niagara_events.json  (schema tat2.niagara_events/1)

Each row binds one event-gated system to the authored state that switches it
on/off in the dump, the Godot owner class/signal the runtime bridge observes,
and the enable action. A row is emitted only with a dump cite (the Blueprint
file whose NiagaraComponent carries `bAutoActivate=false` for that system, or
the `bAutoActivate=false` component in that Blueprint); any curated row whose
cite cannot be verified against the live dump is dropped and counted in
`dropped_uncited` -- never invented.

`NS_Candelabras_Flame_Out` is included for completeness even though the den
candelabra area already drives it through the facade (one existing caller);
the bridge table is the single generalisation of that seam, not a migration
of that caller.

Runtime consumption: `game/src/core/vfx/niagara_event_bridge.gd` reads this
artifact when present and falls back to an embedded copy of the same rows so
headless suites (and pre-regen builds) still bind. REGEN-AT-MERGE
(standalone, ``OUT.write_text`` :376; NOT in ``Makefile`` NORMALIZERS
:142-150, so ``make normalize`` never refreshes it): run
``python3 tools/parse_niagara_events.py`` at merged HEAD -- its inputs
(``vfx/systems.json`` :47, ``levels/**/*.tatlevel.json`` :48) come from a
prior ``make normalize`` phase, but this producer itself is safe to run
standalone against a checkout with ``extracted/`` present.
"""

from __future__ import annotations

import json
import os
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path

import producer_cli

ROOT = Path(os.environ.get("TAT2_ROOT", Path(__file__).resolve().parent.parent))
EX_JSON = ROOT / "extracted" / "json"
SYSTEMS_JSON = ROOT / "game" / "data" / "generated" / "vfx" / "systems.json"
LEVELS = ROOT / "game" / "data" / "generated" / "levels"
OUT = ROOT / "game" / "data" / "generated" / "vfx" / "niagara_events.json"

SCHEMA = "tat2.niagara_events/1"

# Curated authored-state bindings. Every row names the dump file that must
# verify (a NiagaraComponent export for `system` with bAutoActivate=false, or
# at minimum an export for `system` in that file) or the row is dropped.
# `godot_signal` is the signal name on the port owner ("" = no port signal
# exists yet; the bridge binds those rows only through its explicit
# notify_owner_state() seam and counts them unbound-signal).
# `authored_state` is the dump-side state/event name.
CURATED: tuple[dict, ...] = (
    {
        "system": "NS_SecurityTurret_Destruction",
        "owner_bp": "Gameplay/Traps/Turrets/BP_SecurityTurret.json",
        "owner_class": "security_turret",
        "authored_state": "Destroyed (OnSpawnDestroyedEffects / OnRemoveDestroyedEffects)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_SecurityTurret_Desactivated",
        "owner_bp": "Gameplay/Traps/Turrets/BP_SecurityTurret.json",
        "owner_class": "security_turret",
        "authored_state": "TurnedOff (deactivate_from, is_on=false)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_SecurityEye_Alerted",
        "owner_bp": "Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json",
        "owner_class": "alarm_eye",
        "authored_state": "Alerted (perception alarm)",
        "godot_signal": "alarm_triggered",
        "action": "enable",
    },
    {
        "system": "NS_SecurityEye_Spotted",
        "owner_bp": "Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json",
        "owner_class": "alarm_eye",
        "authored_state": "Spotted (perception sight)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_NoiseAlarm_TargetEffect",
        "owner_bp": "Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json",
        "owner_class": "noise_alarm",
        "authored_state": "Triggered (BP_OnAuthorityTriggeredBy)",
        "godot_signal": "alarm_fired",
        "action": "enable",
    },
    {
        "system": "NS_GooPipe_Enabled",
        "owner_bp": "Gameplay/Interactables/GooPipe/BP_GooPipe.json",
        "owner_class": "goo_pipe",
        "authored_state": "Enabled (valve on, bIsOn)",
        "godot_signal": "valve_changed",
        "action": "enable_on_true",
    },
    {
        "system": "NS_GooTrails",
        "owner_bp": "Gameplay/Interactables/GooPipe/BP_GooPipe.json",
        "owner_class": "goo_pipe",
        "authored_state": "Enabled (valve on, bIsOn)",
        "godot_signal": "valve_changed",
        "action": "enable_on_true",
    },
    {
        "system": "NS_DoorBreakDust",
        "owner_bp": "Gameplay/Interactables/Doors/BP_SwingingDoor.json",
        "owner_class": "swinging_door",
        "authored_state": "Broken (OnBrokenChanged)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_ChestBreakDust",
        "owner_bp": "Art/Environment/Props/Furniture/Containers/Chest/BP_ChestTrunk.json",
        "owner_class": "loot_container",
        "authored_state": "Broken (OnBrokenChanged)",
        "godot_signal": "container_broken",
        "action": "enable",
    },
    {
        "system": "NS_WardZone_Shards",
        "owner_bp": "Gameplay/MagicTraps/BP_WardZone_Slow.json",
        "owner_class": "ward_zone",
        "authored_state": "Active (OnWardZoneActiveChanged)",
        "godot_signal": "ward_activated",
        "action": "enable",
    },
    {
        "system": "NS_EscapePoint",
        "owner_bp": "Gameplay/Interactables/EscapePoints/BP_EscapePoint.json",
        "owner_class": "escape_gate",
        "authored_state": "Activated (BP_OnStateChanged / summon)",
        "godot_signal": "gate_activated",
        "action": "enable",
    },
    {
        "system": "NS_PowerSupplyWall_BrokenState",
        "owner_bp": "Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json",
        "owner_class": "power_source",
        "authored_state": "Broken (OnBrokenChanged / IsBroken)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_PowerSupply_Electrify",
        "owner_bp": "Gameplay/Interactables/ElectricPower/BP_PowerJunction.json",
        "owner_class": "junction",
        "authored_state": "Powered (OnPoweredChanged)",
        "godot_signal": "powered",
        "action": "enable_on_true",
    },
    {
        "system": "NS_WireSpline_Electrify_Idle",
        "owner_bp": "Gameplay/Interactables/ElectricPower/BP_PowerLine.json",
        "owner_class": "junction",
        "authored_state": "Powered idle (line electrified)",
        "godot_signal": "powered",
        "action": "enable_on_true",
    },
    {
        "system": "NS_LootAura",
        "owner_bp": "Gameplay/Items/BP_ItemActor_Base.json",
        "owner_class": "loot_container",
        "authored_state": "Spawned/loot-present (VFX_GEN_VARIABLE)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_LootGlint",
        "owner_bp": "UI/CityMap/BP_MapNode.json",
        "owner_class": "clue_item",
        "authored_state": "Readable clue present (LootGlint_GEN_VARIABLE)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_TutorialFairy_Spawn",
        "owner_bp": "Gameplay/Quests/Contract/BP_ContractFairy.json",
        "owner_class": "tutorial_fairy",
        "authored_state": "Spawn (NiagaraSystem_GEN_VARIABLE)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_WaterSinking_Left",
        "owner_bp": "Art/Environment/Props/Bathroom/BP_InteractableProp_Sink.json",
        "owner_class": "sink_prop",
        "authored_state": "Interacted (OnRep_ServerInteractTime)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_WaterSinking_Right",
        "owner_bp": "Art/Environment/Props/Bathroom/BP_InteractableProp_Sink.json",
        "owner_class": "sink_prop",
        "authored_state": "Interacted (OnRep_ServerInteractTime)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_WaterSinking_Center",
        "owner_bp": "Art/Environment/Props/Bathroom/BP_InteractableProp_SinkFancyA.json",
        "owner_class": "sink_prop",
        "authored_state": "Interacted (OnRep_ServerInteractTime)",
        "godot_signal": "",
        "action": "enable",
    },
    {
        "system": "NS_Candelabras_Flame_Out",
        "owner_bp": "Art/Environment/Lights/Table/BP_CandelabraTableA.json",
        "owner_class": "den_candelabra_area",
        "authored_state": "Off (UpdateLightLitRuntime, lit=false)",
        "godot_signal": "",
        "action": "enable",
    },
)

_ASSET_RE = re.compile(r"NiagaraSystem'([^']+)'")


def _asset_name(prop_asset) -> str:
    if not isinstance(prop_asset, dict):
        return ""
    obj = str(prop_asset.get("ObjectName", ""))
    m = _ASSET_RE.search(obj)
    if m:
        return m.group(1)
    return ""


def scan_blueprints(ex_json: Path) -> dict[str, list[dict]]:
    """system -> [{bp, component, auto}] for gated (auto is False) comps only."""
    gated: dict[str, list[dict]] = defaultdict(list)
    if not ex_json.is_dir():
        return dict(gated)
    for path in sorted(ex_json.rglob("BP_*.json")):
        try:
            exports = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if not isinstance(exports, list):
            continue
        rel = path.relative_to(ex_json).as_posix()
        for exp in exports:
            if not isinstance(exp, dict) or exp.get("Type") != "NiagaraComponent":
                continue
            props = exp.get("Properties")
            if not isinstance(props, dict):
                continue
            asset = _asset_name(props.get("Asset"))
            if not asset:
                continue
            auto = props.get("bAutoActivate")
            if auto is False:
                gated[asset].append(
                    {
                        "bp": rel,
                        "component": str(exp.get("Name", "")),
                        "auto": False,
                    }
                )
    return dict(gated)


def placement_counts(levels: Path) -> dict[str, int]:
    counts: Counter[str] = Counter()
    if not levels.is_dir():
        return dict(counts)
    for path in sorted(levels.rglob("*.tatlevel.json")):
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if not isinstance(doc, dict):
            continue
        for rec in doc.get("niagara", []) or []:
            if not isinstance(rec, dict):
                continue
            asset = str(rec.get("asset", "")).split("/")[-1]
            if asset:
                counts[asset] += 1
    return dict(counts)


def build_rows(
    curated: tuple[dict, ...],
    gated: dict[str, list[dict]],
    placements: dict[str, int],
    systems: dict[str, dict],
) -> tuple[list[dict], list[dict]]:
    rows: list[dict] = []
    dropped: list[dict] = []
    for spec in curated:
        system = spec["system"]
        owner_bp = spec["owner_bp"]
        comps = [c for c in gated.get(system, []) if c["bp"] == owner_bp]
        if system not in systems or not comps:
            dropped.append(
                {
                    "system": system,
                    "owner_bp": owner_bp,
                    "reason": "no dump cite: system=%s gated_component_in_bp=%s"
                    % (system in systems, bool(comps)),
                }
            )
            continue
        # Sorted unique component names for a stable, diffable payload.
        comp_names = sorted({c["component"] for c in comps})
        rows.append(
            {
                "system": system,
                "owner_bp": owner_bp,
                "owner_class": spec["owner_class"],
                "authored_state": spec["authored_state"],
                "godot_signal": spec["godot_signal"],
                "action": spec["action"],
                "placements": int(placements.get(system, 0)),
                "dump_cite": "%s: %s bAutoActivate=false"
                % (owner_bp, ", ".join(comp_names)),
                "components": comp_names,
            }
        )
    rows.sort(key=lambda r: (r["system"], r["owner_class"]))
    return rows, dropped


def _run(OUT: Path) -> int:
    if not SYSTEMS_JSON.is_file():
        print(
            f"FAIL: systems catalogue missing: {SYSTEMS_JSON}; run make normalize first"
        )
        return 1
    if not EX_JSON.is_dir():
        print(f"FAIL: extracted json missing: {EX_JSON}; cannot verify dump cites")
        return 1
    if not LEVELS.is_dir():
        print(f"FAIL: levels dir missing: {LEVELS}; run make normalize first")
        return 1
    try:
        catalogue = json.loads(SYSTEMS_JSON.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        print(f"FAIL: cannot read systems catalogue: {exc}")
        return 1
    systems: dict[str, dict] = {}
    for rec in catalogue.get("systems", []) or []:
        if isinstance(rec, dict) and rec.get("name"):
            systems[str(rec["name"])] = rec
    gated = scan_blueprints(EX_JSON)
    placements = placement_counts(LEVELS)
    rows, dropped = build_rows(CURATED, gated, placements, systems)
    bound_signal = sum(1 for r in rows if r["godot_signal"])
    payload = {
        "schema": SCHEMA,
        "systems_total": len(systems),
        "rows": len(rows),
        "bound_signal": bound_signal,
        "unbound_signal": len(rows) - bound_signal,
        "dropped_uncited": len(dropped),
        "dropped": dropped,
        "bindings": rows,
    }
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(
        json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    print(
        f"Wrote {OUT} systems={len(systems)} rows={len(rows)} "
        f"bound_signal={bound_signal} unbound_signal={len(rows) - bound_signal} "
        f"dropped_uncited={len(dropped)}"
    )
    print(
        f"NIAGARA_EVENTS_OK rows={len(rows)} bound={bound_signal} "
        f"dropped_uncited={len(dropped)}"
    )
    for row in dropped:
        print(f"  dropped {row['system']}: {row['reason']}")
    return 0


def _parse_args(argv: list[str] | None = None):
    return producer_cli.parse_args(
        "Emit niagara_events.json (event-enable bindings) from the dump.",
        default_out=OUT.parent,
        argv=argv,
    )


def main(argv: list[str] | None = None) -> int:
    args = _parse_args(argv)
    if args.check:
        return producer_cli.check_build(
            lambda tmp: _run(tmp / OUT.name), args.out_dir, "parse_niagara_events"
        )
    return _run(args.out_dir / OUT.name)


if __name__ == "__main__":
    raise SystemExit(main())
