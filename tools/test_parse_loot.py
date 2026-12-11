#!/usr/bin/env python3
"""A1-L2-05 regression: carry_fields miss must fail closed, never default.

Pre-fix, carry_fields(None) silently returned is_large_carry=False /
slot_size_override=1 on any tier/row mismatch, so emitted loot actors
showed 0 large carries despite 5 Major + 3 Quest authored rows. Post-fix
a miss raises SystemExit naming the row; the caller passes the row key so
the error is actionable. Live positive leg reads the real DT_LootInfo
Quest table: row Piety authors IsLargeCarry=true.

Run: python3 tools/test_parse_loot.py
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_loot.py"

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_loot_a1_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    # Miss raises (pre-fix returned silent defaults).
    try:
        mod.carry_fields(None, "quest:Piety")
    except SystemExit as exc:
        check(
            "quest:Piety" in str(exc),
            "A1-L2-05: carry miss raises SystemExit naming the row",
            str(exc),
        )
    else:
        check(
            False, "A1-L2-05: carry miss raises SystemExit naming the row", "no raise"
        )

    # Non-dict row also raises.
    try:
        mod.carry_fields("nope", "major:X")
    except SystemExit:
        check(True, "A1-L2-05: non-dict row raises")
    else:
        check(False, "A1-L2-05: non-dict row raises", "no raise")

    # Live positive: real authored rows resolve.
    rows = mod.loot_info_rows()
    piety = mod.carry_fields(rows["quest"].get("Piety"), "quest:Piety")
    check(
        piety["is_large_carry"] is True,
        "A1-L2-05: live Quest Piety resolves is_large_carry=true",
        str(piety),
    )
    piety_nq = mod.carry_fields(
        rows["major"].get("PietyNotQuest"), "major:PietyNotQuest"
    )
    check(
        piety_nq["is_large_carry"] is True,
        "A1-L2-05: live Major PietyNotQuest resolves is_large_carry=true",
        str(piety_nq),
    )
    try:
        mod.carry_fields(rows["quest"].get("NoSuchRow"), "quest:NoSuchRow")
    except SystemExit:
        check(True, "A1-L2-05: live table miss raises (fail-closed)")
    else:
        check(False, "A1-L2-05: live table miss raises (fail-closed)", "no raise")

    print(f"PARSE_LOOT_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
