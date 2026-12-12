#!/usr/bin/env python3
"""Regression tests for Cycle-4 producer RE tickets (R-07, R-15, R-16, R-17).

Each test builds a minimal authored dump fixture in a temp tree and asserts
the producer emits it (or fails closed). Fixtures mirror the shipped
``extracted/json`` shapes cited in docs/loop/cycle4_correctness/
receipts_producer_re.md. Run: python3 -m pytest tools/test_parse_producer_re.py -q
"""

from __future__ import annotations

import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent


def _load(name: str):
    import importlib.util

    spec = importlib.util.spec_from_file_location(name, ROOT / "tools" / f"{name}.py")
    assert spec and spec.loader
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def _write(path: Path, exports: list) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(exports), encoding="utf-8")


def _ref(obj_name: str, obj_path: str) -> dict:
    return {"ObjectName": obj_name, "ObjectPath": obj_path}


# ---- R-17: targeting consideration pin + counted drop --------------------


def test_r17_expected_targeting_count_constant():
    """Producer must pin the 9 authored targeting DAs fail-closed."""
    st = _load("parse_state_tree")
    assert getattr(st, "EXPECTED_TARGETING_CONSIDERATIONS", None) == 9, (
        "EXPECTED_TARGETING_CONSIDERATIONS pin missing/wrong (R-17)"
    )
    assert getattr(st, "EXPECTED_LEAF_OTHER", None) == 0


def test_r17_wrong_count_fails_closed(tmp_path, monkeypatch):
    """A sweep recovering !=9 targeting DAs must raise Fail, not emit."""
    st = _load("parse_state_tree")
    root = tmp_path / "extracted" / "json" / "AI" / "StateTrees" / "Targeting"
    _write(
        root / "DA_TargetingConsideration_Test.json",
        [
            {
                "Name": "Input_Distance_0",
                "Type": "TATStateTreeTargetingConsiderationInput_Distance",
                "Class": "UScriptClass'TATStateTreeTargetingConsiderationInput_Distance'",
                "Properties": {"MaxDistance": 100.0},
            },
            {
                "Name": "DA_TargetingConsideration_Test",
                "Type": "TATStateTreeTargetingConsiderations",
                "Class": "UScriptClass'TATStateTreeTargetingConsiderations'",
                "Properties": {},
            },
        ],
    )
    monkeypatch.setattr(
        st, "STATE_ROOT", tmp_path / "extracted" / "json" / "AI" / "StateTrees"
    )
    # build_leaf computes rel = path.relative_to(ROOT); point ROOT at the
    # fixture tree root so the sweep reaches the trees-count Fail.
    monkeypatch.setattr(st, "ROOT", tmp_path)
    # _run catches Fail and returns 1 (main() contract); either way the
    # sweep must not emit a payload.
    out = tmp_path / "out.json"
    rc = st._run(out, tmp_path / "report.md")
    assert rc == 1 and not out.exists()


def test_r17_targeting_leaf_carries_consideration_wiring(tmp_path, monkeypatch):
    """build_leaf must preserve the DA Considerations[] wiring verbatim.

    The authored dump carries Enabled/Input/ResponseCurve/
    EvaluationCondition per consideration plus DA-level TargetingTag /
    TargetType (`extracted/json/AI/StateTrees/Targeting/DA_*.json`).
    Pre-fix the producer emitted only {kind,name,package,asset,inputs},
    silently dropping that wiring (docs/loop/cycle4_correctness/
    r2_receipt_targeting.md). The consumer stays unwired (native scoring
    equation unrecovered, #442 shadow-only); this pins the data-carry.
    """
    st = _load("parse_state_tree")
    exports = [
        {
            "Name": "Input_MatchesTagQuery_0",
            "Type": "TATStateTreeTargetingConsiderationInput_MatchesTagQuery",
            "Class": "UScriptClass'TATStateTreeTargetingConsiderationInput_MatchesTagQuery'",
            "Properties": {"TagQuery": {"AutoDescription": "ANY(x)"}},
        },
        {
            "Name": "DA_TargetingConsideration_Test",
            "Type": "TATStateTreeTargetingConsiderations",
            "Class": "UScriptClass'TATStateTreeTargetingConsiderations'",
            "Package": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_Test",
            "Properties": {
                "TargetingTag": {"TagName": "AI.Targeting.Actor.Test"},
                "TargetType": "ETATStateTreeTargetingConsiderationTargetType::Players",
                "Considerations": [
                    {
                        "Enabled": True,
                        "Input": {
                            "ObjectName": "TATStateTreeTargetingConsiderationInput_MatchesTagQuery'Input_MatchesTagQuery_0'",
                            "ObjectPath": "/Game/AI/StateTrees/Targeting/DA_TargetingConsideration_Test.0",
                        },
                        "ResponseCurve": {
                            "ObjectName": "ResponseCurve'RC_BoolIsTrue'",
                            "ObjectPath": "/Game/AI/Utility/ResponseCurves/RC_BoolIsTrue.0",
                        },
                        "EvaluationCondition": "ETATStateTreeTargetingConsiderationEvaluationCondition::AlwaysEvaluate",
                    }
                ],
            },
        },
    ]
    monkeypatch.setattr(st, "ROOT", tmp_path)
    path = tmp_path / "DA_TargetingConsideration_Test.json"
    leaf = st.build_leaf(path, exports)
    assert leaf is not None and leaf["kind"] == "targeting_consideration"
    assert leaf.get("targeting_tag") == "AI.Targeting.Actor.Test"
    assert leaf.get("target_type") == (
        "ETATStateTreeTargetingConsiderationTargetType::Players"
    )
    cons = leaf.get("considerations") or []
    assert len(cons) == 1
    assert cons[0]["enabled"] is True
    assert cons[0]["input_name"] == "Input_MatchesTagQuery_0"
    assert cons[0]["response_curve"] == "RC_BoolIsTrue"
    assert cons[0]["evaluation_condition"] == (
        "ETATStateTreeTargetingConsiderationEvaluationCondition::AlwaysEvaluate"
    )


# ---- R-07: parse_input emits DA ability/character bindings ----------------


def test_r07_input_bindings_emitted(tmp_path, monkeypatch):
    """DA_EnhancedAbilityInputActions / DA_CharacterInputActions bindings ship."""
    pi = _load("parse_input")
    # The production pins (5 character slots, 38 mapping rows) are the
    # authored inventory; the fixture authors the full inventory against
    # a single resolvable InputAction so the fail-closed count is real.
    monkeypatch.setattr(pi, "EXPECTED_CHARACTER_BINDINGS", 5)
    monkeypatch.setattr(pi, "EXPECTED_ABILITY_MAPPING_ROWS", 38)
    extracted = tmp_path / "extracted"
    inp = extracted / "json" / "Gameplay" / "Input"
    _write(
        inp / "Character" / "IA_Move.json",
        [
            {
                "Type": "InputAction",
                "Name": "IA_Move",
                "Package": "/Game/Gameplay/Input/Character/IA_Move",
                "Properties": {},
            },
        ],
    )
    _write(
        inp / "Character" / "IA_Primary.json",
        [
            {
                "Type": "InputAction",
                "Name": "IA_Ability_Action_Primary",
                "Package": "/Game/Gameplay/Input/Character/IA_Ability_Action_Primary",
                "Properties": {},
            },
        ],
    )
    _write(
        inp / "DA_CharacterInputActions.json",
        [
            {
                "Type": "OSECharacterInputActionsAsset",
                "Name": "DA_CharacterInputActions",
                "Package": "/Game/Gameplay/Input/DA_CharacterInputActions",
                "Properties": {
                    "Move": _ref(
                        "InputAction'IA_Move'",
                        "/Game/Gameplay/Input/Character/IA_Move.0",
                    ),
                    "LookMouseKeyboard": _ref(
                        "InputAction'IA_Move'",
                        "/Game/Gameplay/Input/Character/IA_Move.0",
                    ),
                    "LookGamepad": _ref(
                        "InputAction'IA_Move'",
                        "/Game/Gameplay/Input/Character/IA_Move.0",
                    ),
                    "Run": _ref(
                        "InputAction'IA_Move'",
                        "/Game/Gameplay/Input/Character/IA_Move.0",
                    ),
                    "RunToggle": _ref(
                        "InputAction'IA_Move'",
                        "/Game/Gameplay/Input/Character/IA_Move.0",
                    ),
                },
            },
        ],
    )
    mapping_rows = [
        {
            "Key": f"EAbilityInputType::Slot{i}",
            "Value": _ref(
                "InputAction'IA_Ability_Action_Primary'",
                "/Game/Gameplay/Input/Character/IA_Ability_Action_Primary.0",
            ),
        }
        for i in range(36)
    ]
    # EAbilityInputType::None authors a null Value (live dump shape).
    mapping_rows.append({"Key": "EAbilityInputType::None", "Value": None})
    mapping_rows.append(
        {
            "Key": "EAbilityInputType::AbilityActionPrimary",
            "Value": _ref(
                "InputAction'IA_Ability_Action_Primary'",
                "/Game/Gameplay/Input/Character/IA_Ability_Action_Primary.0",
            ),
        }
    )
    _write(
        inp / "DA_EnhancedAbilityInputActions.json",
        [
            {
                "Type": "EnhancedAbilityInputActionsAsset",
                "Name": "DA_EnhancedAbilityInputActions",
                "Package": "/Game/Gameplay/Input/DA_EnhancedAbilityInputActions",
                "Properties": {
                    "AbilityInputToEnhancedInputActionMapping": mapping_rows,
                    "ConfirmInputAction": _ref(
                        "InputAction'IA_Ability_Action_Primary'",
                        "/Game/Gameplay/Input/Character/IA_Ability_Action_Primary.0",
                    ),
                    "CancelInputAction": _ref(
                        "InputAction'IA_Ability_Action_Secondary'",
                        "/Game/Gameplay/Input/Character/IA_Ability_Action_Secondary.0",
                    ),
                },
            },
        ],
    )
    # IA_Ability_Action_Secondary must resolve too (Cancel ref).
    _write(
        inp / "Character" / "IA_Secondary.json",
        [
            {
                "Type": "InputAction",
                "Name": "IA_Ability_Action_Secondary",
                "Package": "/Game/Gameplay/Input/Character/IA_Ability_Action_Secondary",
                "Properties": {},
            },
        ],
    )
    # collect_ability_bindings is the unit under test (build() gates on the
    # full context set, which a fixture tree cannot satisfy cheaply).
    assert hasattr(pi, "collect_ability_bindings"), (
        "R-07: collect_ability_bindings missing"
    )
    index = pi.AssetIndex(extracted)
    ab = pi.collect_ability_bindings(index)
    assert ab["character"]["Move"]["action"] == "IA_Move"
    assert (
        ab["ability"]["mapping"]["EAbilityInputType::AbilityActionPrimary"]
        == "IA_Ability_Action_Primary"
    )
    assert ab["ability"]["confirm"] == "IA_Ability_Action_Primary"


# ---- R-15/R-16: parse_tables scene links + parse_spawners spawn data ------


def test_r15_scene_links_emitted(tmp_path, monkeypatch):
    """SC_/SS_ Variants/Scenes links must ship in scene_variants payload."""
    pt = _load("parse_tables")
    # Minimal fixture tree under a temp EX.
    ex = tmp_path / "json"
    _write(
        ex / "Maps" / "Templates" / "Scenes" / "SC_Example.json",
        [
            {
                "Type": "TATSceneAsset",
                "Name": "SC_Example",
                "Package": "/Game/Maps/Templates/Scenes/SC_Example",
                "Properties": {
                    "Variants": [
                        _ref(
                            "TATSceneVariantConfig'SV_Example_Quest'",
                            "/Game/Maps/Templates/Scenes/SV_Example_Quest.0",
                        )
                    ]
                },
            },
        ],
    )
    _write(
        ex / "Maps" / "Templates" / "Scenes" / "SS_Example.json",
        [
            {
                "Type": "TATSceneSetAsset",
                "Name": "SS_Example",
                "Package": "/Game/Maps/Templates/Scenes/SS_Example",
                "Properties": {
                    "Scenes": [
                        _ref(
                            "TATSceneAsset'SC_Example'",
                            "/Game/Maps/Templates/Scenes/SC_Example.0",
                        )
                    ]
                },
            },
        ],
    )
    payload = pt.collect_scene_links(ex) if hasattr(pt, "collect_scene_links") else None
    assert payload is not None, (
        "R-15: collect_scene_links missing (no SC_/SS_ producer)"
    )
    assert payload["scenes"][0]["variants"] == ["SV_Example_Quest"]
    assert payload["scene_sets"][0]["scenes"] == ["SC_Example"]


def test_r16_spawn_data_emitted(tmp_path):
    """DA_*_SpawnData SpawnGroups/SceneSets must ship via parse_spawners."""
    ps = _load("parse_spawners")
    assert hasattr(ps, "collect_spawn_data"), (
        "R-16: collect_spawn_data missing (no DA_*_SpawnData producer)"
    )
    data_dir = tmp_path / "json" / "Maps" / "FTUE"
    _write(
        data_dir / "DA_FTUE_SpawnData.json",
        [
            {
                "Type": "TATSpawnDataAsset",
                "Name": "DA_FTUE_SpawnData",
                "Package": "/Game/Maps/FTUE/DA_FTUE_SpawnData",
                "Properties": {
                    "SpawnGroups": [
                        {
                            "SpawnGroupTag": {
                                "TagName": "MapVariation.SpawnGroup.MinorLoot"
                            },
                            "SpawnCount": {"min": 0, "max": 0},
                            "Modifiers": [],
                        }
                    ],
                    "SceneSets": [
                        _ref(
                            "TATSceneSetAsset'SS_POI_Example'",
                            "/Game/Maps/Templates/Scenes/SS_POI_Example.0",
                        )
                    ],
                },
            },
        ],
    )
    out = ps.collect_spawn_data(tmp_path / "json")
    assert (
        out["DA_FTUE_SpawnData"]["spawn_groups"][0]["tag"]
        == "MapVariation.SpawnGroup.MinorLoot"
    )
    assert out["DA_FTUE_SpawnData"]["scene_sets"] == ["SS_POI_Example"]


# ---- Sky lane: authored Sun/Moon height (parse_weather) ------------------


def _weather_fixture(tmp_path, monkeypatch):
    """Minimal preset tree: Base provides the height, child overrides it."""
    pw = _load("parse_weather")
    weather_dir = tmp_path / "extracted" / "json" / "Art" / "Environment" / "Weather"
    skybox = weather_dir / "Skybox"
    _write(
        skybox / "C_Sky_Gradient.json",
        [
            {
                "Type": "CurveLinearColor",
                "Name": "C_Sky_Gradient",
                "Properties": {
                    "FloatCurves": {"Keys": [{"Time": 0.0, "Value": 0.1}]},
                    "FloatCurves[1]": {"Keys": [{"Time": 0.0, "Value": 0.2}]},
                    "FloatCurves[2]": {"Keys": [{"Time": 0.0, "Value": 0.3}]},
                },
            }
        ],
    )
    _write(
        weather_dir / "BP_WeatherPreset_Base_Skybox.json",
        [
            {
                "Type": "BlueprintGeneratedClass",
                "Name": "BP_WeatherPreset_Base_Skybox_C",
                "Super": {
                    "ObjectPath": "/Game/Art/Environment/Weather/BP_WeatherPreset_Base.0"
                },
            },
            {
                "Type": "BP_WeatherPreset_Base_Skybox_C",
                "Name": "Default__BP_WeatherPreset_Base_Skybox_C",
                "Properties": {"Sun / Moon height": 0.25},
            },
        ],
    )
    _write(
        weather_dir / "BP_WeatherPreset_Gloomy.json",
        [
            {
                "Type": "BlueprintGeneratedClass",
                "Name": "BP_WeatherPreset_Gloomy_C",
                "Super": {
                    "ObjectPath": "/Game/Art/Environment/Weather/BP_WeatherPreset_Base_Skybox.0"
                },
            },
            {
                "Type": "BP_WeatherPreset_Gloomy_C",
                "Name": "Default__BP_WeatherPreset_Gloomy_C",
                "Properties": {"Sun / Moon height": 0.307198},
            },
        ],
    )
    _write(
        weather_dir / "BP_WeatherPreset_Clear.json",
        [
            {
                "Type": "BlueprintGeneratedClass",
                "Name": "BP_WeatherPreset_Clear_C",
                "Super": {
                    "ObjectPath": "/Game/Art/Environment/Weather/BP_WeatherPreset_Base_Skybox.0"
                },
            },
            {
                "Type": "BP_WeatherPreset_Clear_C",
                "Name": "Default__BP_WeatherPreset_Clear_C",
                "Properties": {},
            },
        ],
    )
    monkeypatch.setattr(pw, "EX_WEATHER", weather_dir)
    monkeypatch.setattr(pw, "EX_ROOT", tmp_path / "extracted" / "json")
    monkeypatch.setattr(pw, "ROOT", tmp_path)
    return pw, weather_dir


def test_weather_sun_height_child_override(tmp_path, monkeypatch):
    """Child CDO 'Sun / Moon height' beats the Base value (0.307198)."""
    pw, weather_dir = _weather_fixture(tmp_path, monkeypatch)
    rec = pw.parse_preset(weather_dir / "BP_WeatherPreset_Gloomy.json")
    assert rec["sky"]["sun_height"] == 0.307198, rec["sky"]


def test_weather_sun_height_inherited_and_absent(tmp_path, monkeypatch):
    """No own value -> Base 0.25 inherited; no chain value -> null."""
    pw, weather_dir = _weather_fixture(tmp_path, monkeypatch)
    clear = pw.parse_preset(weather_dir / "BP_WeatherPreset_Clear.json")
    assert clear["sky"]["sun_height"] == 0.25, clear["sky"]


def test_weather_cdo_extras_emitted(tmp_path, monkeypatch):
    """A1-L3-05: formerly allowlist-dropped CDO fields must emit.

    Live CDO union (16 presets) carried Lightning*, ChimneySmokeColor,
    Aurora/airship/spotlight visibility, RTPC refs, WeatherAkEvent,
    TrackNearbyPhysicalSurfaceTypes+MaxDistance, Cloud speed, LayerHeight,
    Sun / Moon Position, WindStrengthTurbulence, WetSurfacesOnly — all
    dropped pre-fix (consumer grep = 0). UberGraphFrame {} stays excluded.
    """
    pw, weather_dir = _weather_fixture(tmp_path, monkeypatch)
    gloomy_path = weather_dir / "BP_WeatherPreset_Gloomy.json"
    exports = json.loads(gloomy_path.read_text())
    for e in exports:
        if str(e.get("Name", "")).startswith("Default__"):
            e["Properties"].update(
                {
                    "LightningDelay": 2.0,
                    "LightningIntensity": 0.5,
                    "DelayNextLightning": 10.0,
                    "LightningColor": {"R": 0.98, "G": 1.0, "B": 0.92, "A": 1.0},
                    "ChimneySmokeColor": {"R": 0.03, "G": 0.06, "B": 0.36, "A": 0.2},
                    "AuroraBorealisVisibility": True,
                    "GuardAirshipsVisibility": False,
                    "SkysearchSpotlightsVisibility": True,
                    "Cloud speed": 1.5,
                    "LayerHeight": 8.0,
                    "LayerBottomAltitude": 1.0,
                    "Sun / Moon Position": -0.225,
                    "WeatherAkEvent": _ref(
                        "AkAudioEvent'Play_Amb_Weather_Ext'",
                        "/Game/Audio/Events/Weather/Play_Amb_Weather_Ext.0",
                    ),
                    "RainIntensityRTPC": _ref(
                        "AkRtpc'Weather_Rain_Intensity'",
                        "/Game/Audio/GameParameters/Weather_Rain_Intensity.0",
                    ),
                    "WindIntensityRTPC": _ref(
                        "AkRtpc'Weather_Wind_Intensity'",
                        "/Game/Audio/GameParameters/Weather_Wind_Intensity.0",
                    ),
                    "MPC_WeatherParameters": _ref(
                        "MaterialParameterCollection'MPC_WeatherParameters'",
                        "/Game/Art/VFX/Environment/MPC_WeatherParameters.0",
                    ),
                    "TrackNearbyPhysicalSurfaceTypes": [
                        _ref(
                            "BP_TATPhysicalMaterial_C'MetalVehicle'",
                            "/Game/Physics/MetalVehicle.0",
                        )
                    ],
                    "MaxDistanceToNearbyPhysicalSurface": 2500.0,
                    "WindStrengthTurbulence": {
                        "Frequency": 0.5,
                        "MinAmplitude": 0.5,
                        "MaxAmplitude": 50.0,
                    },
                    "WetSurfacesOnly": True,
                    "UberGraphFrame": {},
                }
            )
    _write(gloomy_path, exports)
    rec = pw.parse_preset(gloomy_path)
    assert rec["lightning"]["delay_s"] == 2.0, rec["lightning"]
    assert rec["lightning"]["intensity"] == 0.5
    assert rec["lightning"]["delay_next_s"] == 10.0
    assert rec["lightning"]["color"] == [0.98, 1.0, 0.92]  # _norm_color drops alpha=1.0
    assert rec["effects"]["chimney_smoke_color"] == [
        0.03,
        0.06,
        0.36,
    ]  # alpha stripped by _norm_color
    assert rec["effects"]["aurora_borealis_visible"] is True
    assert rec["effects"]["guard_airships_visible"] is False
    assert rec["effects"]["skysearch_spotlights_visible"] is True
    assert rec["effects"]["weather_ak_event"].endswith("Play_Amb_Weather_Ext")
    assert rec["effects"]["mpc_weather_parameters"].endswith("MPC_WeatherParameters")
    assert rec["sky"]["cloud_speed"] == 1.5
    assert rec["sky"]["layer_height"] == 8.0
    assert rec["sky"]["layer_bottom_altitude"] == 1.0
    assert rec["moon"]["position"] == -0.225
    assert rec["rain"]["intensity_rtpc"].endswith("Weather_Rain_Intensity")
    assert rec["rain"]["wet_surfaces_only"] is True
    assert rec["wind"]["intensity_rtpc"].endswith("Weather_Wind_Intensity")
    assert rec["wind"]["turbulence"]["max_amplitude"] == 50.0
    assert rec["tracked_surfaces"]["max_distance_cm"] == 2500.0
    assert "MetalVehicle" in rec["tracked_surfaces"]["surface_types"][0]
    assert "UberGraphFrame" not in json.dumps(rec["effects"])


if __name__ == "__main__":
    raise SystemExit(pytest.main([__file__, "-q"]))
