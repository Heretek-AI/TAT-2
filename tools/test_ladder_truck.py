#!/usr/bin/env python3
"""Tests for Lane 5 (truck-ladder): authored BP_LadderTruckA state machine.

Run with: ``python3 tools/test_ladder_truck.py`` (also picked up by
``make test-producers``).

The authored contract under test (all values read live from the extracted
dumps + generated level/audio below, nothing hardcoded as truth here except
the frame observations they must agree with):

* Steam KF15 (01:52, KF15_01m52s_truck_ladder.jpg): vintage truck with the
  extension ladder RAISED.
* Steam KF16 (01:58, KF16_01m58s_ladder_pull_switch.jpg): prompt verbatim
  ``F PULL SWITCH`` on the raised ladder; never climbed.
* Port PCKF27 (05:26, PCKF27_05m26s_truck_escape.jpg): trucks present, no
  prompt anywhere, ladder extended-state NOT-VERIFIED.

So the port must spawn a stowed toggle with the verbatim prompt that raises
over the authored 5 s timeline (TurnOnPrompt == TurnOffPrompt, both
"Pull Switch", i.e. the prompt stays available in both states).
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BP = (
    ROOT
    / "extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json"
)
ST = ROOT / "extracted/json/StringTables/ST_Interactables.json"
MAP = ROOT / "extracted/json/Maps/Guildhall/Guildhall_PeripheryA.json"
TATLEVEL = (
    ROOT / "game/data/generated/levels/Guildhall/Guildhall_PeripheryA.tatlevel.json"
)
AUDIO_EVENTS = ROOT / "game/data/generated/audio_events.json"
GD = ROOT / "game/src/interact/ladder_truck.gd"
MC = ROOT / "game/src/missions/mission_controller.gd"
# Clean-room M0 quarantine: the live path is a stub until M8 rebuilds the
# controller; the authored wiring contract is checked against the
# quarantined original (never edited again, deleted in M9).
MC_QUARANTINE = ROOT / "legacy_quarantine/src/missions/mission_controller.gd"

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


def load(p: Path):
    return json.loads(p.read_text(encoding="utf-8"))


def cdo_props(doc) -> dict:
    for el in doc:
        if isinstance(el, dict) and str(el.get("Name", "")).startswith("Default__"):
            return el.get("Properties", {})
    return {}


def curves(doc) -> dict[str, list[tuple[float, float]]]:
    out: dict[str, list[tuple[float, float]]] = {}
    for el in doc:
        if isinstance(el, dict) and el.get("Type") == "CurveFloat":
            keys = ((el.get("Properties") or {}).get("FloatCurve") or {}).get(
                "Keys"
            ) or []
            out[str(el.get("Name", ""))] = [
                (float(k.get("Time")), float(k.get("Value"))) for k in keys
            ]
    return out


def main() -> None:
    for p, label in [
        (BP, "extracted BP"),
        (ST, "string table"),
        (MAP, "extracted map"),
        (TATLEVEL, "generated tatlevel"),
        (AUDIO_EVENTS, "audio events"),
        (GD, "ladder_truck.gd"),
        (MC, "mission_controller.gd"),
    ]:
        check(p.is_file(), f"{label} present", str(p))

    bp = load(BP)
    props = cdo_props(bp)
    for key in ("TurnOnPrompt", "TurnOffPrompt"):
        pr = props.get(key, {})
        check(
            pr.get("Key") == "PromptPullSwitch",
            f"CDO {key} is PromptPullSwitch",
            str(pr.get("Key")),
        )
        check(
            pr.get("SourceString") == "Pull Switch",
            f"CDO {key} verbatim Pull Switch",
            str(pr.get("SourceString")),
        )
    check(
        float(props.get("LadderExtension", -1)) == 500.0,
        "CDO default LadderExtension 500.0 cm",
        str(props.get("LadderExtension")),
    )

    st_rows: dict = {}
    for el in load(ST):
        if isinstance(el, dict) and el.get("Type") == "StringTable":
            st_rows = ((el.get("StringTable") or {}).get("KeysToEntries")) or {}
    check(
        st_rows.get("PromptPullSwitch") == "Pull Switch",
        "ST_Interactables PromptPullSwitch",
        str(st_rows.get("PromptPullSwitch")),
    )

    cv = curves(bp)
    check(
        "CurveFloat_0" in cv and "CurveFloat_1" in cv,
        "both timeline curves present",
        str(sorted(cv)),
    )
    check(
        cv["CurveFloat_0"] == [(0.0, 0.0), (5.0, 1.0)],
        "Extension 0@0 -> 1@5 s",
        str(cv["CurveFloat_0"]),
    )
    check(
        cv["CurveFloat_1"]
        == [
            (0.0, 0.0),
            (1.666, 360.0),
            (1.667, 0.0),
            (3.32, 360.0),
            (3.33, 0.0),
            (5.0, 363.93292),
        ],
        "WheelRot 6 linear keys exact",
        str(cv["CurveFloat_1"]),
    )

    # Per-instance authored extensions + placements from the extracted map.
    found: dict[str, dict] = {}
    for el in load(MAP):
        if isinstance(el, dict) and el.get("Type") == "BP_LadderTruckA_C":
            found[str(el.get("Name", ""))] = el.get("Properties", {})
    check(
        set(found) == {"BP_LadderTruckA_C_1", "BP_LadderTruckA_C_3"},
        "two ladder-truck actors",
        str(sorted(found)),
    )
    check(
        float(found["BP_LadderTruckA_C_1"].get("LadderExtension", -1)) == 580.0,
        "yard truck extension 580.0 cm",
        str(found["BP_LadderTruckA_C_1"].get("LadderExtension")),
    )
    check(
        float(found["BP_LadderTruckA_C_3"].get("LadderExtension", -1)) == 400.0,
        "alley truck extension 400.0 cm",
        str(found["BP_LadderTruckA_C_3"].get("LadderExtension")),
    )

    tat = load(TATLEVEL)
    actors = {
        str(a.get("name", "")): a for a in tat.get("actors", []) if isinstance(a, dict)
    }
    for name, want in (
        ("BP_LadderTruckA_C_1", (68.5646, 18.583, -22.2639)),
        ("BP_LadderTruckA_C_3", (-1.0, 18.7, 69.2077)),
    ):
        check(name in actors, f"tatlevel actor {name}", str(sorted(actors)[:5]))
        pos = actors[name].get("pos", [])
        check(
            len(pos) == 3
            and all(abs(float(pos[i]) - want[i]) < 0.01 for i in range(3)),
            f"tatlevel {name} pos matches extracted",
            str(pos),
        )
    ladders = [
        m
        for m in tat.get("meshes", [])
        if "SM_Automobile_Truck_Ladder" in str(m.get("mesh", ""))
    ]
    check(
        len(ladders) == 4,
        "four batched ladder mesh records (Bottom+Top x2)",
        str(len(ladders)),
    )
    import math

    for name in ("BP_LadderTruckA_C_1", "BP_LadderTruckA_C_3"):
        root = actors[name].get("pos", [0, 0, 0])
        anchor = (root[0], root[1] + 4.5, root[2])
        near = [m for m in ladders if math.dist(m.get("pos", [0, 0, 0]), anchor) <= 4.0]
        check(
            len(near) == 2,
            f"two ladder instances within 4 m of {name} anchor",
            f"{len(near)} near {anchor}",
        )

    ev = {
        e.get("event", ""): e
        for e in load(AUDIO_EVENTS).get("events", [])
        if isinstance(e, dict)
    }
    for name in ("Play_TruckLadder_ExtendLoop", "Play_TruckLadder_StopStart_OneOff"):
        check(name in ev, f"audio event {name} present", "")
        resolved = [
            m for m in ev[name].get("media", []) if m.get("status") == "resolved"
        ]
        check(len(resolved) >= 1, f"{name} has resolved clips", f"{len(resolved)}")

    src = GD.read_text(encoding="utf-8")
    for needle, label in [
        ('PROMPT_VERB: String = "PULL SWITCH"', "verbatim prompt verb"),
        ("TIMELINE_DURATION_S: float = 5.0", "5 s timeline"),
        ("Vector2(1.666, 360.0)", "wheel key sample"),
        ("Vector2(5.0, 363.93292)", "wheel end key"),
        ('EXTEND_LOOP_EVENT: String = "Play_TruckLadder_ExtendLoop"', "loop event"),
        (
            'STOP_START_EVENT: String = "Play_TruckLadder_StopStart_OneOff"',
            "one-off event",
        ),
        ('STOP_LOOP_EVENT: String = "Stop_TruckLadder_ExtendLoop"', "stop marker"),
        ("extended: bool = false", "starts stowed"),
        ('add_to_group("interactables")', "interactables group"),
        ('InputGlyphs.prompt("interact", PROMPT_VERB)', "glyph prompt wiring"),
    ]:
        check(needle in src, f"ladder_truck.gd: {label}", needle[:60])

    mc = MC_QUARANTINE.read_text(encoding="utf-8")
    for needle, label in [
        ('preload("res://src/interact/ladder_truck.gd")', "ladder script preload"),
        ("_add_guildhall_ladder_trucks()", "spawn wired in guildhall block"),
        ("BP_LadderTruckA_C_1", "yard truck actor"),
        ("BP_LadderTruckA_C_3", "alley truck actor"),
        ("Vector3(68.5646, 18.583, -22.2639)", "yard root"),
        ("Vector3(-1.0, 18.7, 69.2077)", "alley root"),
        ('"extension_m": 5.8', "yard 5.8 m"),
        ('"extension_m": 4.0', "alley 4.0 m"),
        ("SM_Automobile_Truck_Ladder", "instance adoption"),
    ]:
        check(needle in mc, f"mission_controller: {label}", needle[:60])
    # The shared loader stays untouched by this lane (read-only contract).
    ll = (ROOT / "game/src/core/level_loader.gd").read_text(encoding="utf-8")
    check(
        "LadderTruck" not in ll and "ladder_truck" not in ll,
        "level_loader.gd untouched by lane 5",
        "",
    )

    print(f"LADDER_TRUCK_TEST: PASS checks={PASSED}")


if __name__ == "__main__":
    main()
