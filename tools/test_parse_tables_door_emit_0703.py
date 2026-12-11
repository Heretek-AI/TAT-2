#!/usr/bin/env python3
"""Producer test for 07-03/07-16 door emits in tools/parse_tables.py.

TAT.hpp declares ``FTATLockConfig.KeyItemInfo`` (:1528),
``IncorrectKeyTags`` (:1529) and ``IncorrectKeyMessage`` (:1530), plus
the per-door ``FTATSwingingDoorAllowedDirections`` structs
(``_normalAllowedDirections`` / ``_lockdownAllowedDirections``,
:3728-3735, :6201-6202). A full Maps census (Depth-1 closure,
2026-12-09) over extracted/json proved the producer silently dropped
all of them:

* ``_normalAllowedDirections.AllowedOpenDirection`` on 19 placed
  actors (12x ``EDoorOpenDirection::None``, 7x ``::Both``) — the normal
  swing gate. The lockdown struct's direction (OldManor_Geo x5 Both)
  must NEVER be emitted as the normal gate.
* ``KeyItemInfo`` on 81 placed actors' ``_lockConfig`` (e.g.
  Building_Guildhall_POI.json:36517 ``BP_Key_POI_Guildhall_ItemInfo_C``).
* ``IncorrectKeyTags`` / ``IncorrectKeyMessage`` on 6 actors.

``_authored_lock_fields()`` now emits ``allowed_open_direction``
(short verb), ``key_item_info`` (short class name),
``incorrect_key_tags`` and ``incorrect_key_message`` verbatim when
authored. This test feeds real-shaped fixtures and asserts the mapping,
including the fail-closed cases (lockdown-only direction emits nothing,
unknown enum spellings emit nothing, empty props emit nothing).
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_tables.py"
sys.path.insert(0, str(ROOT / "tools"))

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        msg = f"FAIL: {name}"
        if detail:
            msg += f" ({detail})"
        print(msg)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_tables_door_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()
    f = mod._authored_lock_fields

    # Full emit: normal direction + all three 07-16 fields (Guildhall
    # POI / vault shapes). "None" tag inside the list is filtered.
    out = f(
        {
            "_normalAllowedDirections": {
                "AllowedOpenDirection": "EDoorOpenDirection::None"
            },
            "_lockConfig": {
                "KeyItemInfo": {
                    "ObjectName": "BlueprintGeneratedClass'BP_Key_POI_Guildhall_ItemInfo_C'",
                    "ObjectPath": "/Game/Maps/Templates/BP_Key_POI_Guildhall_ItemInfo.0",
                },
                "IncorrectKeyTags": ["Item.Key.Vault.VaultA", "None"],
                "IncorrectKeyMessage": {
                    "TableId": "/Game/StringTables/ST_Lockpicking.ST_Lockpicking",
                    "Key": "Locked.Vault.IncorrectKey",
                    "SourceString": "A vault key can only open the vault it was made for.",
                },
            },
        }
    )
    check(
        out.get("allowed_open_direction") == "none",
        "07-03 normal direction None emitted",
        str(out),
    )
    check(
        out.get("key_item_info") == "BP_Key_POI_Guildhall_ItemInfo",
        "07-16 KeyItemInfo short class emitted",
        str(out),
    )
    check(
        out.get("incorrect_key_tags") == ["Item.Key.Vault.VaultA"],
        "07-16 IncorrectKeyTags emitted (None filtered)",
        str(out),
    )
    check(
        out.get("incorrect_key_message")
        == {
            "key": "Locked.Vault.IncorrectKey",
            "source": "A vault key can only open the vault it was made for.",
        },
        "07-16 IncorrectKeyMessage emitted as {key, source} (vault precedent)",
        str(out),
    )

    # Enum verb mapping for the remaining authored values.
    for raw, verb in (
        ("EDoorOpenDirection::Both", "both"),
        ("EDoorOpenDirection::OpenFrontOnly", "frontonly"),
        ("EDoorOpenDirection::OpenBackOnly", "backonly"),
    ):
        got = f({"_normalAllowedDirections": {"AllowedOpenDirection": raw}}).get(
            "allowed_open_direction"
        )
        check(got == verb, f"07-03 verb {raw} -> {verb}", f"got {got!r}")

    # Fail-closed: lockdown direction alone must NOT gate normal opening.
    out = f(
        {
            "_lockdownAllowedDirections": {
                "AllowedOpenDirection": "EDoorOpenDirection::Both"
            }
        }
    )
    check(
        "allowed_open_direction" not in out,
        "lockdown-only direction emits no gate",
        str(out),
    )

    # Fail-closed: unknown enum spelling emits nothing (never guess a gate).
    out = f(
        {
            "_normalAllowedDirections": {
                "AllowedOpenDirection": "EDoorOpenDirection::Sideways"
            }
        }
    )
    check(
        "allowed_open_direction" not in out,
        "unknown direction spelling emits nothing",
        str(out),
    )

    # Fail-closed: no authored fields -> empty dict (absence != default).
    check(f({}) == {}, "empty props emit nothing")

    print(f"PARSE_TABLES_DOOR_EMIT_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
