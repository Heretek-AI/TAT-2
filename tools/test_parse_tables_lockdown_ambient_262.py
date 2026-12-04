#!/usr/bin/env python3
"""Producer test for lockdown delegate bindings + ambient SOD nodes (#262).

TATSecurityLockdownComponent carries the OnSecurityLockdownStateChanged
delegate (target actor tail + bound FunctionName); TATActionNodeComponent_Ambient
stubs carry only AttachParent, with the authored SOD meaning in the BP
template. Neither reached generated actor records. ``_lockdown_binding_fields()``
and ``_ambient_node_fields()`` map component Properties to verbatim optional
record keys (``lockdown_binds``, ``ambient_sod``); the level pass merges them
onto the owning actor record. This test feeds real-shaped fixtures and asserts
the mapping. It fails on the unpatched producer (no such helpers).
"""

from __future__ import annotations

import importlib.util
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_tables.py"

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
    spec = importlib.util.spec_from_file_location("parse_tables_lk_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def delegate_props(
    fn="BndEvt__Turret_SecurityLockdown", tgt="BP_SecurityTurret_180_C_1"
):
    return {
        "OnSecurityLockdownStateChanged": {
            "InvocationList": [
                {"FunctionName": fn, "Object": {"ObjectName": tgt}},
            ]
        }
    }


def main() -> int:
    mod = load_producer()
    lk = mod._lockdown_binding_fields  # AttributeError = red on unpatched tree
    am = mod._ambient_node_fields

    # 1. Delegate shape: verbatim target tail + function.
    f = lk(delegate_props())
    check(len(f) == 1, "one binding parsed", str(f))
    check(f[0]["target"] == "BP_SecurityTurret_180_C_1", "target tail verbatim", str(f))
    check("SecurityLockdown" in f[0]["function"], "function verbatim", str(f))

    # 2. Malformed entries skipped, empty without delegate.
    f = lk(
        {
            "OnSecurityLockdownStateChanged": {
                "InvocationList": [{"FunctionName": "", "Object": {}}]
            }
        }
    )
    check(f == [], "malformed skipped", str(f))
    f = lk({"CreationMethod": "Instance", "UCSSerializationIndex": 7})
    check(f == [], "no delegate -> empty", str(f))
    f = lk("not-a-dict")
    check(f == [], "non-dict -> empty", str(f))

    # 3. Alternate delegate key + string target.
    f = lk(
        {
            "OnSecurityLockdownStateChangedDelegate": [
                {"FunctionName": "OnLock", "Target": "SomeActor.Target"}
            ]
        }
    )
    check(len(f) == 1 and f[0]["target"] == "Target", "alt key + string target", str(f))

    # 4. Ambient SOD: dict ObjectName shape.
    g = am({"DefinitionRef": {"ObjectName": "SOD_AmbientInteraction"}})
    check(g.get("ambient_sod") == "SOD_AmbientInteraction", "SOD dict shape", str(g))

    # 5. Ambient SOD: plain string shape.
    g = am({"AmbientSOD": "SOD_GuardLocation"})
    check(g.get("ambient_sod") == "SOD_GuardLocation", "SOD string shape", str(g))

    # 6. Ambient: no SOD -> empty.
    g = am({"AttachParent": "SomeSocket"})
    check(g == {}, "no SOD -> empty", str(g))
    g = am("not-a-dict")
    check(g == {}, "non-dict -> empty", str(g))

    # 7. Ambient: empty string SOD ignored.
    g = am({"AmbientSOD": ""})
    check(g == {}, "empty SOD ignored", str(g))

    print(f"LOCKDOWN_AMBIENT_262_TEST PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
