#!/usr/bin/env python3
"""A1-L1-01/02 regression: dict-form gameplay tags + GA/GE census gate.

Live dumps carry ToolUsageTag/ThrowEventTag as {"TagName": ...} dicts
(e.g. GA_FirecrackerTool_Aim_Primary_C ThrowEventTag). The producer only
accepted str, so emitted abilities_runtime.json had throw_event_tag=0/
tool_usage_tag=0 of 122 GA, and GA/GE records whose ONLY authored data was
unread fell out of the payload entirely (181->122, 180->170) with the
census recorded but never gated.

Post-fix contract:
- _tag_value() unwraps {"TagName": name} dicts (and passes str through).
- write_ability_payload() emits a record for EVERY scanned GA/GE dump
  ({} when the CDO authors nothing the schema reads) and raises
  SystemExit when emitted count != scanned count (fail-closed census).

Run: python3 tools/test_parse_tables_ability_tags_a1.py
"""

from __future__ import annotations

import importlib.util
import json
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_tables.py"

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    spec = importlib.util.spec_from_file_location("parse_tables_atag_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def dump(path: Path, name: str, props: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(
            [
                {
                    "Name": f"Default__{name}",
                    "Type": "BlueprintGeneratedClass",
                    "Properties": props,
                }
            ]
        )
    )


def main() -> int:
    mod = load_producer()
    tag_value = mod._tag_value  # AttributeError = red on unpatched producer

    check(
        tag_value({"TagName": "Tool.Projectile.Event.Primary"})
        == "Tool.Projectile.Event.Primary",
        "dict-form tag unwraps TagName",
    )
    check(tag_value("Tool.Usage.X") == "Tool.Usage.X", "str tag passes through")
    check(tag_value({"TagName": ""}) == "", "empty TagName -> empty")
    check(tag_value(None) == "", "None -> empty")
    check(tag_value(7) == "", "non-str/non-dict -> empty")

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        ex = tmp_path / "extracted"
        out_data = tmp_path / "generated"
        dump(
            ex
            / "json"
            / "Gameplay"
            / "Abilities"
            / "GA_FirecrackerTool_Aim_Primary_C.json",
            "GA_FirecrackerTool_Aim_Primary_C",
            {
                "ThrowEventTag": {"TagName": "Tool.Projectile.Event.Primary"},
                "ToolUsageTag": {"TagName": "Tool.Usage.Bomb"},
                "NetExecutionPolicy": "LocalPredicted",
            },
        )
        dump(
            ex / "json" / "Gameplay" / "Abilities" / "GA_Empty_C.json",
            "GA_Empty_C",
            {"UberGraphFrame": {"bytes": []}},
        )
        dump(
            ex / "json" / "Gameplay" / "Effects" / "GE_CauseStagger_AOE_C.json",
            "GE_CauseStagger_AOE_C",
            {"DurationMagnitude": {"CustomMagnitude": {"Coefficient": {"Value": 1.0}}}},
        )
        dump(
            ex / "json" / "Gameplay" / "Effects" / "GE_Empty_C.json",
            "GE_Empty_C",
            {"Executions": []},
        )
        mod.EX = ex
        saved = mod.OUT_DATA
        mod.OUT_DATA = out_data
        try:
            mod.write_ability_payload()
        finally:
            mod.OUT_DATA = saved
        payload = json.loads(
            (out_data / "gameplay" / "abilities_runtime.json").read_text()
        )

    ga = payload["ga"]
    ge = payload["ge"]
    check(
        ga["GA_FirecrackerTool_Aim_Primary_C"]["throw_event_tag"]
        == "Tool.Projectile.Event.Primary",
        "A1-L1-01: dict-form ThrowEventTag emitted",
        str(ga.get("GA_FirecrackerTool_Aim_Primary_C")),
    )
    check(
        ga["GA_FirecrackerTool_Aim_Primary_C"]["tool_usage_tag"] == "Tool.Usage.Bomb",
        "A1-L1-01: dict-form ToolUsageTag emitted",
    )
    check(
        "GA_Empty_C" in ga,
        "A1-L1-02: GA with no schema-readable fields still emits an (empty) record",
        str(sorted(ga)),
    )
    check(
        "GE_CauseStagger_AOE_C" in ge and "GE_Empty_C" in ge,
        "A1-L1-02: every scanned GE emits, incl. CustomMagnitude-only and empty",
        str(sorted(ge)),
    )
    check(
        payload["census"]["ga_dumps"] == payload["census"]["ga"] == 2
        and payload["census"]["ge_dumps"] == payload["census"]["ge"] == 2,
        "A1-L1-02: census counts reconcile (dumps == emitted)",
        str(payload["census"]),
    )

    # Fail-closed leg: a scanned dump that somehow yields no record (here:
    # a GA file whose exports contain no Default__ CDO is NOT scanned, so
    # simulate drift by monkeypatching the counters is not possible —
    # instead assert the gate helper exists and rejects mismatch).
    gate = mod._assert_ability_census
    try:
        gate(3, 2, 3, 3)
    except SystemExit:
        check(True, "A1-L1-02: census gate raises on GA count mismatch")
    else:
        check(False, "A1-L1-02: census gate raises on GA count mismatch", "no raise")
    gate(2, 2, 2, 2)  # must not raise
    check(True, "A1-L1-02: census gate accepts reconciled counts")

    print(f"PARSE_TABLES_ABILITY_TAGS_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
