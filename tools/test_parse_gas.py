#!/usr/bin/env python3
"""UE-GAS census->data contract for tools/parse_gas.py.

Run: python3 -m pytest tools/test_parse_gas.py -q
"""

from __future__ import annotations

import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_gas.py"


@pytest.fixture(scope="module")
def gas_module():
    spec = importlib.util.spec_from_file_location("parse_gas", PRODUCER)
    assert spec is not None and spec.loader is not None
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


@pytest.fixture(scope="module")
def payload(gas_module, tmp_path_factory):
    out_dir = tmp_path_factory.mktemp("gas")
    ex = gas_module.DEFAULT_EXTRACTED_JSON
    result = gas_module.build_payload(ex)
    out = out_dir / "gas.json"
    gas_module.write_payload(result, out)
    return json.loads(out.read_text()), result


def test_census_counts_measured(payload):
    data, result = payload
    cen = data["census"]
    # Live dump floors (measured 2026-12-11 on HEAD bed8e3a4 dirty tree;
    # effect_sets added by RE-5 Top-2, same measurement date).
    assert cen["ga_scanned"] == 181, cen
    assert cen["ge_scanned"] == 180, cen
    assert cen["ability_sets_scanned"] == 39, cen
    assert cen["effect_sets_scanned"] == 11, cen
    assert len(data["abilities"]) == cen["ga_scanned"]
    assert len(data["effects"]) == cen["ge_scanned"]
    assert len(data["ability_sets"]) == cen["ability_sets_scanned"]
    assert len(data["effect_sets"]) == cen["effect_sets_scanned"]
    assert cen["tags_distinct"] >= 150, cen
    assert cen["attribute_rows"] >= 60, cen
    assert cen["mmc_rows"] >= 1, cen
    # Fail-closed: absent source rows are counted, never invented.
    assert cen["ga_without_cdo"] == 0
    assert cen["ge_without_cdo"] == 0
    assert cen["unresolved_template_effects"] == 41, cen
    # Fail-closed ledger: exactly the MMC no-tag blocker, nothing silent.
    assert len(result["fail_closed"]) == 1, result["fail_closed"]
    assert "MMC_StaggerDuration" in result["fail_closed"][0]
    print("census:", cen)


def test_dash_slice_proven(payload):
    data, _ = payload
    ga = data["abilities"]["GA_Dash_C"]
    assert "Ability.Dash" in ga["ability_tags"]
    assert ga["cooldown_effect"] == "GE_Dash_Cooldown_C"
    assert ga["cooldown_tag"] == "Cooldown.Dash"
    assert "Status.Carrying" in ga["activation_blocked_tags"]
    ge = data["effects"]["GE_Dash_Cooldown_C"]
    assert ge["duration_policy_raw"] == "EGameplayEffectDurationType::HasDuration"
    assert ge["duration_seconds"] == 10.0
    assert ge["granted_tags"] == ["Cooldown.Dash"]
    # Tag hierarchy: parent of Ability.Dash.Active is Ability.Dash.
    assert data["tags"]["Ability.Dash.Active"]["parent"] == "Ability.Dash"


def test_stagger_mmc_fail_closed(payload):
    data, _ = payload
    mmc = data["mmc"]["MMC_StaggerDuration_C"]
    assert mmc["tag_to_check"] == "Status.Crouching"
    assert mmc["value_with_tag"] == 0.7
    # The no-tag base value is NOT in the dump: must stay null + blocker.
    assert mmc["value_without_tag"] is None
    assert mmc["status"] == "STILL_UNVERIFIED"
    assert "MMC_StaggerDuration" in " ".join(mmc["blocker"])
    ge = data["effects"]["GE_CauseStagger_Base_C"]
    assert ge["duration_policy_raw"] == "EGameplayEffectDurationType::HasDuration"
    assert ge["duration_mmc"]["calculation_class"] == "MMC_StaggerDuration_C"
    assert ge["duration_mmc"]["coefficient"] == 1.5
    # Derived chain is explicit; no invented seconds leak into duration_seconds.
    assert ge["duration_seconds"] is None


def test_starting_stats_authored_values(payload):
    data, _ = payload
    ge = data["effects"]["GE_PlayerStartingStats_C"]
    rows = {m["attribute"]: m for m in ge["modifiers"]}
    assert rows["Health"]["op"] == "Override"
    assert rows["Health"]["curve_row"] == "BaseHealth"
    curves = data["curve_tables"]["CT_PlayerStats"]
    assert curves["BaseHealth"]["keys"][0]["value"] == 300.0
    assert curves["BaseStamina"]["keys"][0]["value"] == 260.0
    # CounterAttackDamageMultiplier ScalableFloat Value=1.5, no curve row.
    assert rows["CounterAttackDamageMultiplier"]["scalable_value"] == 1.5
    assert rows["CounterAttackDamageMultiplier"]["curve_row"] is None


def test_ability_set_dash_and_stagger(payload):
    data, _ = payload
    dash = data["ability_sets"]["AbilitySet_DashTool"]["abilities"]
    assert dash[0]["ability_class"] == "GA_Dash_C"
    assert dash[0]["input_command"] == "AbilityActionPrimary"
    stag = data["ability_sets"]["AbilitySet_Player_Combat_Stagger"]["abilities"]
    assert stag[0]["ability_class"] == "GA_CauseStaggerFromBodyCheck_C"


def test_effect_sets_emitted(payload):
    """RE-5 Top-2: OSEGameplayEffectSet sets ship beside ability_sets."""
    data, _ = payload
    sets = data["effect_sets"]
    assert len(sets) == 11
    # Authored entry order + class refs preserved verbatim.
    player = sets["EffectSet_StartingStats_Player"]["effects"]
    assert [e["effect_class"] for e in player] == [
        "GE_PlayerStartingStats_C",
        "GE_Humanoid_Traits_C",
        "GE_Player_Traits_C",
        "GE_Stamina_Regen_Upgrade_C",
        "GE_Sprint_Increase_Upgrade_C",
        "GE_FallDamage_Decrease_Upgrade_C",
        "GE_Max_Health_Inc_Upgrade_C",
        "GE_GrantCanBeTakenDownFromBehind_C",
        "GE_GrantCanBeTakenDownFromOverhead_C",
    ]
    gated = {e["effect_class"]: e for e in player if e["use_requirements"]}
    assert set(gated) == {
        "GE_PlayerStartingStats_C",
        "GE_Stamina_Regen_Upgrade_C",
        "GE_Sprint_Increase_Upgrade_C",
        "GE_FallDamage_Decrease_Upgrade_C",
        "GE_Max_Health_Inc_Upgrade_C",
    }
    assert (
        gated["GE_Stamina_Regen_Upgrade_C"]["required_upgrade_tag"]
        == "Upgrade.Character.StaminaRegen"
    )
    assert gated["GE_Sprint_Increase_Upgrade_C"]["required_upgrade_level"] == 1
    # "None" tags decode to null, never the literal string.
    humanoid = next(e for e in player if e["effect_class"] == "GE_Humanoid_Traits_C")
    assert humanoid["required_upgrade_tag"] is None
    assert humanoid["use_requirements"] is False
    assert humanoid["use_custom_stack_count"] is False
    assert humanoid["stack_count"] == {
        "value": 0.0,
        "curve_table": None,
        "curve_row": None,
        "upgrade_tag": None,
    }
    assert humanoid["use_upgrade_level_as_effect_level"] is True
    # Breakables set named in the unparsed86 evidence column.
    elec = sets["EffectSet_ElectricalDevice"]["effects"]
    assert [e["effect_class"] for e in elec] == ["GE_Resistances_ElectricalDevice_C"]
    # Every authored set referenced only GE classes that exist in the
    # effects census (membership is by ref, never invented).
    for name, rec in sets.items():
        assert rec["source"].endswith(f"{name}.json"), name
        for e in rec["effects"]:
            assert e["effect_class"] in data["effects"], (name, e["effect_class"])


def test_tag_hierarchy_integrity(payload):
    data, _ = payload
    for tag, rec in data["tags"].items():
        parent = rec["parent"]
        if parent is not None:
            assert parent in data["tags"], (tag, parent)
            assert tag == parent + "." + rec["leaf"], (tag, parent)
    # Known authored chains.
    assert data["tags"]["Cooldown.Dash"]["parent"] == "Cooldown"
    assert data["tags"]["Status.Carrying"]["parent"] == "Status"


if __name__ == "__main__":
    raise SystemExit(pytest.main([__file__, "-q"]))
