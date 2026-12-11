#!/usr/bin/env python3
"""Regression tests for bughunt M11 / #391: DefaultGame.ini tuning sections.

Run with: ``python3 tools/test_bughunt_m11_ini_progression.py``

Before the fix, ``tools/parse_project_ini.py`` emitted only the five core
sections (progression/project/scoring/general/session) and the 25 remaining
``/Script/TAT.*`` (+ TATPragmaIntegration) gameplay-tuning sections were
carried unparsed in ``tools/parser_ignored_params.json``. This suite runs the
real producer against the read-only ``extracted/`` tree and asserts every one
of the 25 sections now parses cleanly under ``payload["tat_tuning"]``: typed
snake_case values for every authored key, a byte-exact ``raw`` map verified
against an independent ini scan, and no structured-value fallbacks. Spot
values are derived from the authored ini text, not copied from producer
output. It also pins the documented-inert status of the unused Progression
scoring/looting getters in the ledger (wiring them would require consumer
edits outside the M11 ownership boundary).
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_project_ini.py"
EXTRACTED = ROOT / "extracted"
INI = EXTRACTED / "raw" / "TAT" / "Config" / "DefaultGame.ini"
LEDGER = ROOT / "tools" / "parser_ignored_params.json"
PROGRESSION_GD = ROOT / "game" / "src" / "core" / "progression.gd"

sys.path.insert(0, str(ROOT / "tools"))
sys.dont_write_bytecode = True
import parse_project_ini as ppi

# The 25 sections carried as `unreviewed_baseline` before M11 (ledger names at
# 8a65b94f; ini order in DefaultGame.ini).
EXPECTED_TUNING_SECTIONS = [
    "/Script/TAT.TATNetJobSettings",
    "/Script/TAT.TATUIDeveloperSettings",
    "/Script/TAT.TATLockpickingSettings",
    "/Script/TAT.TATPlayerInventorySettings",
    "/Script/TAT.TATSquadAlarmStationSettings",
    "/Script/TAT.TATAnimSettings",
    "/Script/TAT.TATDirectionalToolSlotManager",
    "/Script/TAT.TATDirectionalToolMultiSlot",
    "/Script/TAT.TATAISense_Hearing",
    "/Script/TAT.TATAISettings",
    "/Script/TAT.TATAudioWorldSubsystem",
    "/Script/TAT.TATLootSettings",
    "/Script/TAT.TATToolSettings",
    "/Script/TAT.TATThiefScoreboardEntryWidget",
    "/Script/TAT.TATDamageSettings",
    "/Script/TAT.TATCombatSettings",
    "/Script/TAT.TATThiefsignSettings",
    "/Script/TAT.TATWeatherSettings",
    "/Script/TAT.TATAIReactionSettings",
    "/Script/TAT.TATAbilitySettings",
    "/Script/TAT.TATUnifiedStealthSettings",
    "/Script/TAT.TATCooperationSettings",
    "/Script/TATPragmaIntegration.TATPragmaSettings",
    "/Script/TAT.TATOutfitSettings",
    "/Script/TAT.TATInputDeveloperSettings",
]

PASSED = 0


def check(condition: bool, name: str, detail: str = "") -> None:
    global PASSED
    if not condition:
        message = f"FAIL: {name}"
        if detail:
            message += f" ({detail})"
        print(message)
        raise SystemExit(1)
    print(f"ok {name}")
    PASSED += 1


def scan_raw(text: str, section_name: str) -> dict[str, str | list[str]]:
    """Independent raw scan (deliberately not the producer's parser)."""
    grouped: dict[str, list[str]] = {}
    inside = False
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("["):
            inside = stripped == f"[{section_name}]"
            continue
        if not inside or not stripped or stripped.startswith(";"):
            continue
        key, sep, value = line.partition("=")
        if not sep:
            continue
        key = re.sub(r"^[+\-.!]", "", key.strip())
        grouped.setdefault(key, []).append(value)
    return {
        key: values[0] if len(values) == 1 else values
        for key, values in grouped.items()
    }


def main() -> int:
    check(INI.is_file(), "DefaultGame.ini present")
    text = INI.read_text(encoding="utf-8")
    payload = ppi.build_payload(
        text,
        "0" * 64,  # sha is not under test here
    )

    # -- the 25 sections are present, typed, and raw-exact ------------------
    check(
        "tat_tuning" in payload,
        "payload carries tat_tuning (#391: 25 sections parsed)",
    )
    tuning = payload.get("tat_tuning", {})
    check(
        set(tuning) == set(EXPECTED_TUNING_SECTIONS) and len(tuning) == 25,
        "tat_tuning covers exactly the 25 formerly carried sections",
        f"missing={sorted(set(EXPECTED_TUNING_SECTIONS) - set(tuning))} "
        f"extra={sorted(set(tuning) - set(EXPECTED_TUNING_SECTIONS))}",
    )

    sections = ppi.parse_ini_text(text)
    for name in EXPECTED_TUNING_SECTIONS:
        block = tuning[name]
        expected_raw = scan_raw(text, name)
        check(
            block.get("raw") == expected_raw,
            f"{name}: raw map byte-exact vs independent scan",
        )
        distinct_keys = {e.key for e in sections[name].entries}
        typed = {k for k in block if k != "raw"}
        check(
            len(typed) == len(distinct_keys),
            f"{name}: one typed field per authored key",
            f"typed={len(typed)} authored={len(distinct_keys)}",
        )
        fallback = [
            e.raw_name
            for e in sections[name].entries
            if e.fallback and e.raw_value.lstrip().startswith("(")
        ]
        check(
            not fallback,
            f"{name}: no structured-value fallbacks",
            repr(fallback),
        )

    # -- spot typed values, cross-checked against the authored raw text -----
    def raw_text(section: str, key: str) -> str:
        value = scan_raw(text, section)[key]
        assert isinstance(value, str)
        return value

    lock = tuning["/Script/TAT.TATLockpickingSettings"]
    check(
        lock["turn_speed_multiplier"]
        == float(raw_text("/Script/TAT.TATLockpickingSettings", "TurnSpeedMultiplier"))
        == 1.5
        and lock["pick_damage_multiplier"] == 10.0
        and lock["tumblers_for_complexity_level"] == [0, 1, 2, 3, 4],
        "lockpicking typed scalars and +add list",
    )
    coop = tuning["/Script/TAT.TATCooperationSettings"]
    check(
        coop["respawn_penalty"] == -200
        and coop["seconds_to_wait_for_cooperation_request"] == 30
        and coop["if_already_on_a_team_allow_merging"] is True,
        "cooperation RespawnPenalty=-200 wiring data",
    )
    loot = tuning["/Script/TAT.TATLootSettings"]
    check(
        loot["default_loot_slot_size"] == [1, 1, 3]
        and loot["difficulty_to_loot_multiplier"]
        == [["Easy", 1.0], ["Normal", 2.0], ["Hard", 3.0]],
        "loot slot sizes and difficulty multipliers",
    )
    ai = tuning["/Script/TAT.TATAISettings"]
    check(
        ai["distance_for_max_alertness_calculation"] == 3000.0
        and ai["difficulty_to_vigilant_loop_count"]
        == [["Easy", 2], ["Normal", 4], ["Hard", 8]],
        "AI alertness distance and vigilant loop counts",
    )
    slot_mgr = tuning["/Script/TAT.TATDirectionalToolSlotManager"]
    check(
        slot_mgr["tool_page_count"] == 1
        and len(slot_mgr["slot_direction_to_flat_index_mappings"]) == 4
        and slot_mgr["slot_direction_to_flat_index_mappings"][0]
        == {"SlotDirection": "Up", "SlotIndex": 0},
        "directional tool slot set+add mapping",
    )
    stealth = tuning["/Script/TAT.TATUnifiedStealthSettings"]
    check(
        stealth["should_use_stepped_lighting"] is False
        and stealth["decreasing_stim_speed_multiplier"] == 10.0
        and len(stealth["light_value_settings"]) == 4,
        "unified stealth flags and light ladder",
    )
    combat = tuning["/Script/TAT.TATCombatSettings"]
    check(
        combat["required_charge_attack_percentage_to_negate_block"] == 75.0
        and combat["can_block_charge_attacks"] is True,
        "combat block scalars",
    )
    check(
        tuning["/Script/TAT.TATPlayerInventorySettings"][
            "seconds_in_mission_before_loadout_loss"
        ]
        == 60.0
        and tuning["/Script/TAT.TATAISense_Hearing"]["speed_of_sound_sq"] == 0
        and tuning["/Script/TAT.TATWeatherSettings"]["max_wind_strength"] == 1000.0,
        "inventory/hearing/weather scalars",
    )
    pragma = tuning["/Script/TATPragmaIntegration.TATPragmaSettings"]
    check(
        pragma["is_pragma_enabled"] is False
        and pragma["min_num_players_to_enable_exclusive_matchmaking"] == 2,
        "pragma flags",
    )
    curves = tuning["/Script/TAT.TATInputDeveloperSettings"]
    check(
        "MouseLookSensitivityCurve" in curves["mouse_look_sensitivity_curve"]
        and "GamepadLookSensitivityCurve" in curves["gamepad_look_sensitivity_curve"],
        "input sensitivity curve refs",
    )

    # -- ledger: 25 moved to reviewed, baseline empty, inert getters pinned -
    ledger = json.loads(LEDGER.read_text(encoding="utf-8"))
    entry = ledger.get("parse_project_ini", {})
    reviewed = entry.get("reviewed", {})
    check(
        all(name in reviewed for name in EXPECTED_TUNING_SECTIONS),
        "ledger reviewed covers all 25 tuning sections",
    )
    baseline = entry.get("unreviewed_baseline", {})
    check(
        baseline.get("count") == 0 and baseline.get("names") == [],
        "ledger unreviewed_baseline is empty after M11",
        repr(baseline),
    )
    inert_keys = [
        "Progression.looting_player_xp_multiplier",
        "Progression.contract_complete_bonus",
        "Progression.mission_complete_bonus",
    ]
    wired_keys = [
        "Progression.stashed_loot_value_multiplier_bonus",
        "Progression.carried_loot_value_multiplier_bonus",
    ]
    check(
        all("inert" in str(reviewed.get(key, "")).lower() for key in inert_keys),
        "ledger documents the three inert scoring/looting getters",
        repr({k: reviewed.get(k) for k in inert_keys}),
    )
    check(
        all(
            "loot_inventory" in str(reviewed.get(key, "")).lower() for key in wired_keys
        ),
        "ledger documents the two wired loot-multiplier getters (C6-L2-02)",
        repr({k: reviewed.get(k) for k in wired_keys}),
    )
    # Live verification: the getters exist in progression.gd; the three
    # inert ones still have zero runtime callers, the two loot-multiplier
    # bonuses are wired by loot_inventory.gd (C6-L2-02).
    gd = PROGRESSION_GD.read_text(encoding="utf-8")
    getter_names = [key.split(".", 1)[1] for key in inert_keys + wired_keys]
    check(
        all(f"static func {name}(" in gd for name in getter_names),
        "progression.gd defines the five scoring/looting getters",
    )
    callers = {
        name: [
            str(p.relative_to(ROOT))
            for p in (ROOT / "game" / "src").rglob("*.gd")
            if p.resolve() != PROGRESSION_GD.resolve()
            and f".{name}(" in p.read_text(encoding="utf-8")
        ]
        for name in getter_names
    }
    inert_names = [key.split(".", 1)[1] for key in inert_keys]
    wired_names = [key.split(".", 1)[1] for key in wired_keys]
    check(
        all(not callers[name] for name in inert_names),
        "three inert getters have zero runtime callers in game/src",
        repr({n: callers[n] for n in inert_names}),
    )
    check(
        all(
            "game/src/interact/loot_inventory.gd" in callers[name]
            for name in wired_names
        ),
        "two loot-multiplier getters are wired by loot_inventory.gd",
        repr({n: callers[n] for n in wired_names}),
    )

    # -- end-to-end producer run is deterministic ---------------------------
    with tempfile.TemporaryDirectory(prefix="test_m11_ini_") as tmp:
        out = Path(tmp)
        run = subprocess.run(
            [
                sys.executable,
                str(PRODUCER),
                "--extracted",
                str(EXTRACTED),
                "--out-dir",
                str(out),
                "--quiet",
            ],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=False,
        )
        check(run.returncode == 0, "producer end-to-end exits 0", run.stderr)
        emitted = json.loads((out / "project_settings.json").read_text())
        check(
            set(emitted.get("tat_tuning", {})) == set(EXPECTED_TUNING_SECTIONS),
            "emitted project_settings.json carries all 25 sections",
        )

    print(f"PASS: {PASSED} checks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
