"""Producer-side A5-19 census helper (pytest): proves every closable VO row
added in vo_director.gd names a real authored triple in the shipped
audio_wwise.json index — rows are additive consumer wiring, no generated
data is touched (REGEN-AT-MERGE not required: parse_wwise.py already emits
all 645 lines; the gap was consumer mapping, not producer emission).

Run: python3 -m pytest tools/test_a5_vo_rows_pytest.py -q
"""

import json
import re
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
WWISE = ROOT / "game/data/generated/audio_wwise.json"
DIRECTOR = ROOT / "game/src/core/vo_director.gd"

# Triples this wave wires (closable, honest callers exist in the port).
CLOSABLE = {
    ("Enforcer1", "NoiseHeard", "LowSeverityNoise"),
    ("Hauntstable1", "NoiseHeard", "LowSeverityNoise"),
    ("Enforcer1", "NoiseHeard", "HighSeverityNoiseSearching"),
    ("Hauntstable1", "NoiseHeard", "HighSeverityNoiseSearching"),
    ("Enforcer1", "NoiseHeard", "NothingFoundLowSeverity"),
    ("Hauntstable1", "NoiseHeard", "NothingFoundLowSeverity"),
    ("Enforcer1", "BrokenObjectObserved", "Window"),
    ("Enforcer1", "BrokenObjectObserved", "Door"),
    ("Enforcer1", "BrokenObjectObserved", "Chest"),
    ("Enforcer1", "IncorrectStateObserved", "General"),
    ("Enforcer1", "ExertionCombat", "React"),
    ("Enforcer1", "SmokeGrenade", "Cough"),
    ("Enforcer1", "SlippingLosingBalance", ""),
    ("Hauntstable1", "GenericStim", "React"),
    ("Hauntstable1", "Exertion", "AffectedBySoundEmitter"),
    ("Enforcer1", "ThiefObserved", "InsidePrivateZoneFoundThief"),
    ("Hauntstable1", "ThiefObserved", "InsidePrivateZoneFoundThief"),
    ("Enforcer1", "IdleAloneOnPatrol", "NearOtherGuard"),
    ("Hauntstable1", "IdleAloneOnPatrol", "NearOtherGuard"),
    ("Enforcer1", "ThiefObserved", "ChasingThiefFightingThenFlees"),
    ("Hauntstable1", "ThiefObserved", "ChasingThiefFightingThenFlees"),
    ("Enforcer1", "ThiefObserved", "ChasingThiefLostTargetEvaded"),
    ("Hauntstable1", "ThiefObserved", "ChasingThiefLostTargetEvaded"),
    ("Enforcer1", "WakingUp", "AboutToWakeUp"),
    ("Enforcer1", "WakingUp", "RevivedByAlly"),
    ("Enforcer1", "MainQuestLoot", "ContainerSeenOpen"),
}


def _triples():
    doc = json.loads(WWISE.read_text())
    out = set()
    for line in doc["vo"]["lines"]:
        out.add((line["speaker"], line["verb"], line.get("state") or ""))
    return out


def _director_rows():
    src = DIRECTOR.read_text()
    rows = set()
    for m in re.finditer(
        r'"speaker":\s*"([^"]+)",\s*"verb":\s*"([^"]+)",\s*"state":\s*"([^"]*)"', src
    ):
        rows.add((m.group(1), m.group(2), m.group(3)))
    return rows


def test_closable_triples_exist_in_shipped_index():
    triples = _triples()
    missing = CLOSABLE - triples
    assert not missing, (
        f"closable triples absent from audio_wwise.json: {sorted(missing)}"
    )


def test_director_names_every_closable_triple():
    rows = _director_rows()
    missing = CLOSABLE - rows
    assert not missing, (
        f"vo_director.gd does not name closable triples: {sorted(missing)}"
    )


def test_director_never_invents_a_triple():
    triples = _triples()
    invented = _director_rows() - triples
    assert not invented, (
        f"vo_director.gd names triples absent from shipped index: {sorted(invented)}"
    )


if __name__ == "__main__":
    raise SystemExit(pytest.main([__file__, "-q"]))
