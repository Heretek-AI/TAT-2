#!/usr/bin/env python3
"""Tests for the #125 remainder + #126 additions in tools/parse_gameplay.py.

Run with: ``python3 tools/test_parse_gameplay.py``

Covers, against the real extracted dumps (stdlib only, no Godot):

* #125 remainder: the scramble/ledge/wall-jump fragment (authored speeds,
  per-surface overrides, ledge max, jump impulse, width-check flag), the
  authored regen period/coefficient read from GE_Stamina_Regen.json, and the
  four former silent ``.get()`` defaults now failing closed via ``req()``.
* #126: the guard-melee shock fragment (3 s duration, the two authored
  multipliers, HUD icon ref, stacking record).

Value pins use the exact authored numbers so a silent producer change fails
here, not in Godot at runtime.
"""

from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_gameplay.py"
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
    spec = importlib.util.spec_from_file_location("parse_gameplay_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def char_move(mod):
    base = mod.load("Character/Player/BP_Player_Base.json")
    return mod.find(base, {"Type": "TATCharacterMovement", "Name": "CharMoveComp"})


def main() -> int:
    mod = load_producer()
    move = char_move(mod)

    # ---- B3-01 (V5): gravity = authored DefaultGravityZ -1500 cm/s^2 ----
    cm_doc = mod.build_character_movement()
    check(
        cm_doc["player"]["gravity_m_s2"] == 15.0,
        "B3-01 gravity_m_s2 = 15.0 (DefaultEngine.ini:654 DefaultGravityZ=-1500)",
        str(cm_doc["player"].get("gravity_m_s2")),
    )
    check(
        "DefaultGravityZ=-1500" in cm_doc["sources"]["gravity"],
        "B3-01 gravity source cites INI (former 'UE default 980' claim deleted)",
        str(cm_doc["sources"].get("gravity")),
    )

    # ---- #125: scramble/ledge fragment ----
    scr = mod.build_scramble_ledge(move)
    check(scr["scramble_enabled"] is True, "scramble_enabled authored true")
    check(
        scr["try_auto_mantle_during_scramble"] is True,
        "try_auto_mantle_during_scramble authored true",
    )
    check(
        scr["scramble"]["scramble_speed_m_s"] == 1.0,
        "scramble base speed 100 cm/s -> 1.0 m/s",
    )
    check(scr["scramble"]["duration_s"] == 0.25, "scramble base duration 0.25 s")
    check(scr["scramble"]["jump_enabled"] is False, "scramble base JumpEnabled false")
    check(
        sorted(scr["surface_scramble"]) == ["SurfaceType12", "SurfaceType13"],
        "scramble overrides pinned to S12/S13 (S24 pipe uses base)",
    )
    s12 = scr["surface_scramble"]["SurfaceType12"]
    check(s12["scramble_speed_m_s"] == 2.5, "S12 Lattice scramble 250 cm/s")
    check(
        s12["jump_physics_m_s"]["velocity"] == [-4.2, 0.0, 4.2],
        "S12 authored jump velocity (-420,0,420) cm/s",
    )
    s13 = scr["surface_scramble"]["SurfaceType13"]
    check(s13["scramble_speed_m_s"] == 1.25, "S13 Ivy scramble 125 cm/s")
    check(s13["min_start_speed_m_s"] == -8.0, "S13 MinStartSpeed -800 cm/s verbatim")
    check(
        scr["surface_scramble_by_name"]["Lattice"]["scramble_speed_m_s"] == 2.5,
        "scramble by-name Lattice resolves via physmat map",
    )
    check(scr["ledge_climb_height_max_m"] == 2.5, "ledge ClimbHeight.max 250 -> 2.5 m")
    check(scr["wall_climb_enabled"] is True, "wall_climb_enabled authored true")
    check(
        scr["check_if_wall_wide_enough_to_climb"] is False,
        "width check authored false, emitted verbatim",
    )
    check(
        scr["wall_climb_jump_enabled"] is True, "wall-climb JumpEnabled authored true"
    )
    check(
        scr["wall_climb_jump_physics_m_s"] == {"impulse": [5.0, 0.0, 2.0]},
        "wall-climb jump impulse (500,0,200) cm/s, no invented triplets",
    )

    # ---- #125: authored regen ----
    cm = mod.build_character_movement()["player"]
    check(cm["stamina_regen_period_s"] == 0.1, "regen period read from GE (0.1 s)")
    check(cm["stamina_regen_coefficient"] == 0.25, "regen coeff read from GE (0.25)")
    check(
        cm["stamina_regen_per_s"] == round(cm["stamina_regen_rate"] * 0.25 / 0.1, 6),
        "regen formula unchanged, constants now authored",
    )
    # Former silent defaults now flow authored values (would Fail before).
    check(cm["allow_mantle_from_crouch"] is True, "mantle-from-crouch authored true")
    det = json.loads((GENERATED / "detection.json").read_text())
    check(
        det["neutral"]["crouch_minimum_distance_m"] == 2.75,
        "crouch MinimumDistance authored 275, not the old 0.0 default",
    )
    check(
        det["combat"]["detection_multiplier"] == 0.75,
        "detection multiplier authored 0.75, not the old 1.0 default",
    )
    tools = json.loads((GENERATED / "player_tools.json").read_text())
    check(
        tools["smoke_bomb"]["cloud_lifetime_s"] == 25.0,
        "smoke InitialLifeSpan authored 25, not a default",
    )

    # ---- #125: fail-closed on dropped keys ----
    for key in (
        "_scrambleEnabled",
        "_scrambleSettings",
        "_surfaceScrambleSettingOverrides",
        "_ledgeSettings",
        "_wallClimbEnabled",
        "_checkIfWallIsWideEnoughToClimb",
        "TryToAutoMantleDuringScramble",
    ):
        broken = dict(move)
        broken.pop(key, None)
        try:
            mod.build_scramble_ledge(broken)
        except mod.Fail:
            check(True, f"missing {key} fails closed")
        except Exception as exc:  # noqa: BLE001
            check(False, f"missing {key} fails closed", f"wrong error: {exc!r}")
        else:
            check(False, f"missing {key} fails closed", "no error raised")
    # A drifted scramble surface set must fail, never silently pass.
    drifted = dict(move)
    drifted["_surfaceScrambleSettingOverrides"] = list(
        drifted["_surfaceScrambleSettingOverrides"]
    ) + [{"Key": "SurfaceType99", "Value": {}}]
    try:
        mod.build_scramble_ledge(drifted)
    except mod.Fail:
        check(True, "unknown scramble surface fails closed")
    else:
        check(False, "unknown scramble surface fails closed", "no error raised")

    # The mantle flag lives in build_character_movement: prove the silent
    # default is gone from the producer source.
    src = PRODUCER.read_text(encoding="utf-8")
    check(
        'move.get("_allowMantleFromCrouch"' not in src,
        "no silent default for _allowMantleFromCrouch",
    )
    check(
        'crouch.get("MinimumDistance"' not in src,
        "no silent default for crouch MinimumDistance",
    )
    check(
        'crouch.get("DetectionMultiplier"' not in src,
        "no silent default for DetectionMultiplier",
    )
    check(
        'world.get("InitialLifeSpan"' not in src,
        "no silent default for smoke InitialLifeSpan",
    )
    check("* 0.25 / 0.1" not in src, "no hardcoded regen 0.25/0.1 constants")

    # ---- #126: shock fragment ----
    shock = mod.build_guard_shock()["shock"]
    check(shock["duration_s"] == 3.0, "shock duration 3.0 s HasDuration")
    check(
        shock["modifiers"]["DamageReductionMultiplier"]["magnitude"] == 1.1,
        "shock damage-reduction x1.1",
    )
    check(
        shock["modifiers"]["MovementMaxSpeedMultiplier"]["magnitude"] == 1.0,
        "shock move-speed x1.0",
    )
    check("S_HUD_Icon_shock" in shock["hud_icon"], "shock HUD icon asset ref")
    check(
        shock["hud_style"] == "ETATHUDIndicatorStyle::Negative",
        "shock HUD style Negative",
    )
    check(shock["hud_show_timer"] is True, "shock HUD shows timer")
    check(shock["hud_show_stack_count"] is True, "shock HUD shows stack count")
    check(shock["stack_limit_count"] == 20, "shock stack limit 20")

    # ---- Cycle4-05 T5 (05-20): ST13 wall-climb gate fields ----
    # BP_Player_Base CharMoveComp _surfaceWallClimbSettingOverrides
    # SurfaceType13 carries gates/tuning beyond the 4 speed fields the
    # producer used to emit (angles/deflection/cooldown/corner/jump/camera).
    # Re-verified live: MinClimbableWallAngle 45.0, MaxClimbableWallAngle
    # 135.0, DeflectionWallAngleDegrees 25.0, WallMovementAngleDegrees 90.0,
    # WallClimbBrakingAcceleration 1500.0, WallClimbAcceleration 1200.0,
    # MinAngleCornerTraversal 70.0, bAllowHorizontal/VerticalCornerTraversal
    # false, manuallyCanceledWallClimbCooldown 1.0, JumpEnabled false,
    # bRequireInputToAttach true, camera scalars 0.4/1.0/40 + 1.0/2.0/70,
    # bEnableCameraAutoTurn false, minimumCameraAutoTurnDegrees 60.0.
    gate = mod.build_wall_climb_gate(move)
    ivy_wc = gate["surface_wall_climb"]["SurfaceType13"]
    check(
        ivy_wc["min_climbable_wall_angle_deg"] == 45.0,
        "ST13 MinClimbableWallAngle 45.0",
    )
    check(
        ivy_wc["max_climbable_wall_angle_deg"] == 135.0,
        "ST13 MaxClimbableWallAngle 135.0",
    )
    check(
        ivy_wc["deflection_wall_angle_deg"] == 25.0,
        "ST13 DeflectionWallAngleDegrees 25.0",
    )
    check(
        ivy_wc["wall_movement_angle_deg"] == 90.0, "ST13 WallMovementAngleDegrees 90.0"
    )
    check(
        ivy_wc["wall_climb_braking_acceleration_m_s2"] == 15.0,
        "ST13 WallClimbBrakingAcceleration 1500 cm/s2 -> 15.0 m/s2",
    )
    check(
        ivy_wc["wall_climb_acceleration_m_s2"] == 12.0,
        "ST13 WallClimbAcceleration 1200 cm/s2 -> 12.0 m/s2",
    )
    check(
        ivy_wc["min_angle_corner_traversal_deg"] == 70.0,
        "ST13 MinAngleCornerTraversal 70.0",
    )
    check(
        ivy_wc["allow_horizontal_corner_traversal"] is False,
        "ST13 bAllowHorizontalCornerTraversal false",
    )
    check(
        ivy_wc["allow_vertical_corner_traversal"] is False,
        "ST13 bAllowVerticalCornerTraversal false",
    )
    check(
        ivy_wc["manual_cancel_cooldown_s"] == 1.0,
        "ST13 manuallyCanceledWallClimbCooldown 1.0",
    )
    check(
        ivy_wc["jump_enabled"] is False,
        "ST13 wall-climb JumpEnabled false (Ivy never climb-jumps)",
    )
    check(
        ivy_wc["jump_physics_m_s"]
        == {
            "velocity": [0.0, 0.0, 0.0],
            "impulse": [0.0, 0.0, 0.0],
            "acceleration": [0.0, 0.0, 0.0],
        },
        "ST13 authored zero JumpPhysics triplet",
    )
    check(ivy_wc["require_input_to_attach"] is True, "ST13 bRequireInputToAttach true")
    check(
        ivy_wc["no_walking_wall_attachment"] is False,
        "ST13 bNoWalkingWallAttachment false",
    )
    check(
        ivy_wc["enable_camera_auto_turn"] is False, "ST13 bEnableCameraAutoTurn false"
    )
    check(
        ivy_wc["minimum_camera_auto_turn_deg"] == 60.0,
        "ST13 minimumCameraAutoTurnDegrees 60.0",
    )
    check(
        ivy_wc["camera_look_towards_movement_min_scalar"] == 0.4
        and ivy_wc["camera_look_towards_movement_max_scalar"] == 1.0
        and ivy_wc["camera_look_towards_movement_radius_deg"] == 40.0,
        "ST13 camera-look-towards-movement 0.4/1.0/40 verbatim",
    )
    check(
        ivy_wc["camera_look_towards_wall_min_scalar"] == 1.0
        and ivy_wc["camera_look_towards_wall_max_scalar"] == 2.0
        and ivy_wc["camera_look_towards_wall_radius_deg"] == 70.0,
        "ST13 camera-look-towards-wall 1.0/2.0/70 verbatim",
    )
    check(
        gate["surface_wall_climb_by_name"]["Ivy"]["min_climbable_wall_angle_deg"]
        == 45.0,
        "ST13 gates resolve by-name to Ivy",
    )
    check(
        "guard_melee" in tools and "shock" in tools["guard_melee"],
        "shock nested under guard_melee in player_tools.json",
    )

    print(f"GAMEPLAY_PRODUCER_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
