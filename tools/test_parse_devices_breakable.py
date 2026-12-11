#!/usr/bin/env python3
"""C8 breakable-emission tests for tools/parse_devices.py.

Run with: ``python3 tools/test_parse_devices_breakable.py``

Authored ground truth (dump-verified, verification_physics_devices.md V5
C8-a..f + audit3_devices.md §2):
* turret  BP_SecurityTurret.json[3]  _maxHealth {Value:15, Curve:CT_Prop_Breakables/
  Defense_Small} -> curve constant 10.0 = effective authored max.
* alarm   BP_MagicAlarm.json[65]      _maxHealth {Value:5, Defense_Small} -> 10.0.
* switch  BP_PowerSupply_LightSwitch.json[4] {_isBreakable:false,
  _maxHealth:{Value:5.0}} -> non-breakable, max 5.0 if forced.
* wall    BP_PowerSupply_Wall.json[2] {_maxHealth:{Value:50.0}} (no _isBreakable
  serialized -> null/native default).
* goo     BP_GooPipe.json[49] TATBreakableComponent, Properties null ->
  component present, values unknown (never invented).
* vault   BP_VaultDoor_Sliding.json[3] {_isBreakable:false} -> non-breakable.
* beam/plate/noise/ward_slow/ward_blocker/junction/acoustic: no
  BreakableComponent in the CDO chain -> is_breakable false.
* turret per-variant _difficultyToSwivelSettingsMap emitted for every variant
  (fix for the port's 360 patrol reading the base map): 360 = 32/24/16 s.
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_devices.py"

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
    spec = importlib.util.spec_from_file_location("parse_devices_breakable", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()
    bp = mod.bp_index()

    turret = mod.breakable_for_family(bp, "turret")
    check(turret is not None, "turret breakable emitted (not None)")
    check(
        turret["max_health"] == 10.0,
        "turret effective max_health = curve 10.0",
        str(turret),
    )
    check(turret["fallback_value"] == 15.0, "turret fallback Value = 15.0")
    check(turret["curve_row"] == "Defense_Small", "turret curve row cited")
    check(turret["curve_value"] == 10.0, "turret curve_value = 10.0")

    alarm = mod.breakable_for_family(bp, "alarm_eye")
    check(
        alarm["max_health"] == 10.0,
        "alarm effective max_health = curve 10.0",
        str(alarm),
    )
    check(alarm["fallback_value"] == 5.0, "alarm fallback Value = 5.0")

    switch = mod.breakable_for_family(bp, "power_switch")
    check(switch["is_breakable"] is False, "switch authored non-breakable")
    check(switch["max_health"] == 5.0, "switch flat max_health = 5.0", str(switch))

    wall = mod.breakable_for_family(bp, "power_wall")
    check(wall["max_health"] == 50.0, "wall flat max_health = 50.0", str(wall))
    check(wall["is_breakable"] is None, "wall _isBreakable not serialized -> null")

    goo = mod.breakable_for_family(bp, "goo_pipe")
    check(
        goo["component_present"] is True,
        "goo breakable component present (empty props)",
    )
    check(goo["max_health"] is None, "goo max_health unknown -> null, never invented")

    vault = mod.breakable_for_family(bp, "vault_door")
    check(vault["is_breakable"] is False, "vault authored non-breakable")

    # Car pin: BP_Automobile_AlarmBase[50] {_isBreakable:true, _maxHealth:{Value:5000}}
    # (V5 C8-e). Not a devices_runtime family (street props, consumed by
    # game/src/interact/street_car.gd) — pinned here so the producer's curve
    # evaluator and the car claim cannot drift apart silently.
    car = mod.breakable_for_family(bp, "automobile_alarm")
    check(car["is_breakable"] is True, "car authored breakable", str(car))
    check(car["max_health"] == 5000.0, "car flat max_health = 5000.0 (V5 C8-e)")

    for family in (
        "light_beam",
        "pressure_plate",
        "noise_alarm",
        "ward_slow",
        "ward_blocker",
        "junction",
        "acoustic_portal",
    ):
        rec = mod.breakable_for_family(bp, family)
        check(
            rec["is_breakable"] is False, f"{family} no breakable component", str(rec)
        )

    # ---- per-variant turret difficulty swivel maps (360 patrol fix leg) ----
    defaults = mod.family_defaults(bp, {})
    variants = defaults["turret"]["variants"]
    for cls in (
        "BP_SecurityTurret_C",
        "BP_SecurityTurret_90_C",
        "BP_SecurityTurret_180_C",
        "BP_SecurityTurret_360_C",
        "BP_SecurityTurret_180_Triggered_C",
    ):
        check(
            "_difficultyToSwivelSettingsMap" in variants[cls],
            f"{cls} variant carries difficulty swivel map",
        )
    m360 = mod.difficulty_map(
        variants["BP_SecurityTurret_360_C"]["_difficultyToSwivelSettingsMap"]
    )
    check(
        mod._by_difficulty(m360, "SwivelSeconds") == [32.0, 24.0, 16.0],
        "360 SwivelSeconds by difficulty = 32/24/16",
        str(mod._by_difficulty(m360, "SwivelSeconds")),
    )
    m90 = mod.difficulty_map(
        variants["BP_SecurityTurret_90_C"]["_difficultyToSwivelSettingsMap"]
    )
    check(
        mod._by_difficulty(m90, "SwivelSeconds") == [8.0, 6.0, 4.0],
        "90 SwivelSeconds by difficulty = 8/6/4",
        str(mod._by_difficulty(m90, "SwivelSeconds")),
    )

    print(f"DEVICES_BREAKABLE_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
