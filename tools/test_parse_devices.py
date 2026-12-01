#!/usr/bin/env python3
"""Tests for the #127 addition in tools/parse_devices.py.

Run with: ``python3 tools/test_parse_devices.py``

Covers, against the real extracted dumps (stdlib only, no Godot):

* the turret fire-VFX record: authored absence is explicit (bound None, the
  NS_SecurityTurret_Shooting asset path, binding "unplaced" with a reason),
  and any newly placed Niagara binding fails instead of staying silent;
* the turret lamp/spot record: CDO light color/intensity, the
  OSELightEmitting fudge value, and the CameraViewLight spot parameters;
* fail-closed behavior: missing components abort instead of emitting nulls.
"""

from __future__ import annotations

import importlib.util
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_devices.py"
GENERATED = ROOT / "game" / "data" / "generated" / "gameplay"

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
    spec = importlib.util.spec_from_file_location("parse_devices_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


class _StubIndex:
    """Minimal BlueprintIndex stand-in for fail-closed tests."""

    def __init__(self, cdo: dict, comps: dict):
        self._cdo = cdo
        self._comps = comps

    def merged_cdo_props(self, _cls: str) -> dict:
        return self._cdo

    def first_component_props(self, _cls: str, comp_type: str) -> dict:
        return self._comps.get(comp_type, {})


def main() -> int:
    mod = load_producer()
    bp = mod.bp_index()
    frag = mod.turret_fire_and_light(bp)

    # ---- fire VFX: authored absence recorded explicitly ----
    fire = frag["fire_vfx"]
    check(fire["bound_niagara_system"] is None, "fire binding is null (unplaced)")
    check(fire["binding"] == "unplaced", "fire binding labelled unplaced")
    check(
        fire["shooting_system_asset"].endswith("NS_SecurityTurret_Shooting"),
        "shooting asset path recorded",
    )
    check("GA_SecurityTurret_Fire" in fire["reason"], "absence reason cites the scan")

    # ---- lamp / spot ----
    lamp = frag["lamp"]
    check(lamp["cdo_light_intensity"] == 15.0, "CDO LightIntensity authored 15")
    check(lamp["cdo_light_color"]["Hex"] == "000000", "CDO LightColor authored black")
    check(lamp["light_fudge"] == 5.0, "OSELightEmitting fudge authored 5")
    spot = lamp["spot"]
    check(
        (spot["color_r"], spot["color_g"], spot["color_b"]) == (209, 228, 255),
        "spot color authored D1E4FF",
    )
    check(spot["intensity"] == 15.0, "spot intensity authored 15")
    check("Lumens" in spot["intensity_units"], "spot units lumens")
    check(
        (spot["inner_cone_angle_deg"], spot["outer_cone_angle_deg"]) == (30.0, 36.0),
        "spot cones authored 30/36",
    )
    check(spot["attenuation_radius_cm"] == 1100.0, "spot attenuation radius authored")
    check(spot["falloff_exponent"] == 1.2, "spot falloff authored 1.2")
    check(
        spot["light_function_material"].endswith("M_LF_Spotlight"),
        "spot light-function material recorded",
    )
    check(spot["mount_offset_m"][0] > 0.5, "spot mount offset converted to metres")

    # ---- emitted payload carries both records ----
    doc = json.loads((GENERATED / "devices_runtime.json").read_text())
    turret = doc["stats"]["family_defaults"]["turret"]
    check("fire_vfx" in turret and "lamp" in turret, "turret defaults carry #127")
    check(
        turret["fire_vfx"]["bound_niagara_system"] is None,
        "emitted fire binding is null, not invented",
    )
    check(
        "NS_SecurityTurret_Shooting" in turret["source"],
        "turret source note cites the binding scan",
    )

    # ---- fail-closed: missing components abort ----
    for cdo, comps, name in (
        ({}, {}, "missing CDO"),
        (
            {"LightColor": {}, "LightIntensity": 15.0},
            {},
            "missing OSELightEmitting",
        ),
        (
            {"LightColor": {}, "LightIntensity": 15.0},
            {"OSELightEmittingComponent": {"_lightFudgeValue": 5.0}},
            "missing SpotLight",
        ),
    ):
        try:
            mod.turret_fire_and_light(_StubIndex(cdo, comps))
        except SystemExit:
            check(True, f"{name} aborts")
        else:
            check(False, f"{name} aborts", "no error raised")

    print(f"DEVICES_PRODUCER_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
