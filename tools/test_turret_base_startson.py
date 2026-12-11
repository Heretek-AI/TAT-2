#!/usr/bin/env python3
"""Regression test for ticket 01-61 base-turret ``starts_on`` emission.

Run with: ``python3 -m pytest tools/test_turret_base_startson.py -q``
(or ``python3 tools/test_turret_base_startson.py``)

Evidence (docs/re_validation/_fresh_01_parsers.md, 01-61): the base
``BP_SecurityTurret`` CDO serializes NO ``State`` key (55 props, package-
faithful ``extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json``),
while variants 90/180/360 serialize ``State.bIsOn=true`` and
180_Triggered ``false``. The authored base default is therefore the UE
zero-init ``false``: an absent ``State`` at the producer must emit
``starts_on=false`` with NO counted ``_BIS_ON_ABSENT`` warning, while a
present-but-malformed ``State`` (``{}``, ``bIsOn="yes"``) stays fail-closed
(``None`` + counted warning; the GDScript consumer stays fail-closed OFF).
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_devices.py"
if str(ROOT / "tools") not in sys.path:
    sys.path.insert(0, str(ROOT / "tools"))


def _load_producer():
    spec = importlib.util.spec_from_file_location("pd_turret_startson_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def test_absent_state_is_authored_false_no_warning():
    """(a) Base-turret shape: no State at all -> False, nothing counted."""
    pd = _load_producer()
    pd._BIS_ON_ABSENT.clear()
    state = None  # merged.get("State") on the base BP_SecurityTurret CDO
    result = pd._starts_on_from_state(state, "turret-variant:BP_SecurityTurret_C")
    assert result is False, result
    assert dict(pd._BIS_ON_ABSENT) == {}, dict(pd._BIS_ON_ABSENT)


def test_bison_true():
    """(b) Variants 90/180/360 shape: State.bIsOn=true -> True."""
    pd = _load_producer()
    pd._BIS_ON_ABSENT.clear()
    assert pd._starts_on_from_state({"bIsOn": True}, "t") is True
    assert dict(pd._BIS_ON_ABSENT) == {}


def test_bison_false():
    """(c) 180_Triggered shape: State.bIsOn=false -> False, no warning."""
    pd = _load_producer()
    pd._BIS_ON_ABSENT.clear()
    assert pd._starts_on_from_state({"bIsOn": False}, "t") is False
    assert dict(pd._BIS_ON_ABSENT) == {}


def test_malformed_state_empty_dict_warns_and_returns_none():
    """(d1) State present but bIsOn missing -> fail-closed None + counted."""
    pd = _load_producer()
    pd._BIS_ON_ABSENT.clear()
    assert pd._starts_on_from_state({}, "malformed-empty") is None
    assert pd._BIS_ON_ABSENT.get("malformed-empty") == 1


def test_malformed_bison_string_warns_and_returns_none():
    """(d2) bIsOn mistyped (string) -> fail-closed None + counted."""
    pd = _load_producer()
    pd._BIS_ON_ABSENT.clear()
    assert pd._starts_on_from_state({"bIsOn": "yes"}, "malformed-str") is None
    assert pd._BIS_ON_ABSENT.get("malformed-str") == 1


def main() -> int:
    tests = [
        test_absent_state_is_authored_false_no_warning,
        test_bison_true,
        test_bison_false,
        test_malformed_state_empty_dict_warns_and_returns_none,
        test_malformed_bison_string_warns_and_returns_none,
    ]
    for fn in tests:
        fn()
        print(f"PASS: {fn.__name__}")
    print(f"{len(tests)} passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
