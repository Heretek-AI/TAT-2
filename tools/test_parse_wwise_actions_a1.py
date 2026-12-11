#!/usr/bin/env python3
"""A1-L5-16 regression: EventAction types must survive the wwise producer.

Pre-fix parse_events collapsed every event's actions to a Play bool +
first-Play bus/attenuation; Stop/SetGameParameter/etc (927 of 4313 live
actions) vanished. Post-fix each event carries ``actions``:
[{type, referenced_id}] in authored order (values additive; REGEN-AT-MERGE
since generated data is not regenerated in this wave).

Run: python3 tools/test_parse_wwise_actions_a1.py  (pytest-collectable too)
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_wwise.py"

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    sys.path.insert(0, str(ROOT / "tools"))
    spec = importlib.util.spec_from_file_location("parse_wwise_a1_actions", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def _event(event_id, action_ids):
    return (
        event_id,
        {
            "Data": {
                "EventActionIds": action_ids,
                "BaseParams": {"DirectParentId": 0, "PropBundle": {"Props": []}},
            }
        },
    )


def main() -> int:
    mod = load_producer()

    objects = {}

    # EventActions keyed by (type,id) objects dict shape used by parse_events:
    # objects[(obj_type, obj_id-str)] -> hierarchy. Event objects are entries
    # with type "Event"; actions with type "EventAction".
    def _hier(data):
        return {"Data": data}

    action_data = {
        "11": _hier({"EventActionType": "Play", "ReferencedId": 1001}),
        "12": _hier({"EventActionType": "Stop", "ReferencedId": 1002}),
        "13": _hier(
            {
                "EventActionType": "SetGameParameter",
                "ReferencedId": 1003,
                "Parameter": {"RtpcId": 55, "Value": 0.75},
            }
        ),
        "14": _hier({"EventActionType": "Seek", "ReferencedId": 1004}),
    }
    for aid, ah in action_data.items():
        objects[("EventAction", aid)] = ah
    objects[("Event", "9001")] = _hier({"EventActionIds": [11, 12, 13, 14, 99]})
    # nodes: referenced sound objects for bus resolution (parentless).
    nodes = {
        1001: _hier({"BaseParams": {"DirectParentId": 0, "PropBundle": {"Props": []}}}),
        1002: _hier({"BaseParams": {"DirectParentId": 0, "PropBundle": {"Props": []}}}),
        1003: _hier({"BaseParams": {"DirectParentId": 0, "PropBundle": {"Props": []}}}),
        1004: _hier({"BaseParams": {"DirectParentId": 0, "PropBundle": {"Props": []}}}),
    }

    events, counts, stats = mod.parse_events(objects, nodes, {}, {}, set(), set())
    check(len(events) == 1, "fixture yields one event", str(events))
    ev = events[0]
    check(
        ev.get("actions")
        == [
            {"type": "Play", "referenced_id": 1001},
            {"type": "Stop", "referenced_id": 1002},
            {
                "type": "SetGameParameter",
                "referenced_id": 1003,
                "parameter": {"RtpcId": 55, "Value": 0.75},
            },
            {"type": "Seek", "referenced_id": 1004},
        ],
        "A1-L5-16: per-event actions emitted in authored order (missing id 99 skipped+counted)",
        str(ev.get("actions")),
    )
    check(
        ev.get("play") is True,
        "A1-L5-16: legacy play bool preserved (additive change)",
    )
    check(
        stats.get("missing_actions") == 1,
        "A1-L5-16: missing action id counted",
        str(stats),
    )
    check(
        counts.get("events_play") == 1,
        "A1-L5-16: events_play count unchanged",
    )

    # A1-L5-17 leg: source-level — _warnings must surface missing_actions
    # when > 0 (full _warnings needs a built document; pinned by source).
    src = PRODUCER.read_text(encoding="utf-8")
    check(
        'event_stats.get("missing_actions")' in src
        and "missing_actions"
        in src.split("def _warnings")[1].split("return sorted")[0],
        "A1-L5-17: _warnings surfaces missing_actions>0 (was computed-but-invisible)",
    )

    print(f"PARSE_WWISE_ACTIONS_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
