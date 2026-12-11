#!/usr/bin/env python3
"""A1-L5-01/03 regression: anim clip props + notify payload census.

Pre-fix:
- clip records emitted only {asset,kind,length,notifies,sections,slots,
  source_file}; authored Skeleton/bEnableRootMotion/BlendIn/BlendOut/
  AdditiveAnimType/bLoop/RateScale/SyncGroup dropped wholesale.
- classed notifies whose object Properties is not a dict (live 1495)
  silently got payload={} with zero warnings/counters.

Post-fix contract:
- clips carry skeleton/root_motion/blend_in_s/blend_out_s/additive_type/
  loop/rate_scale/sync_group (+ sync_markers?) only when authored.
- stats.notify_payload_missing counts classed notifies with non-dict
  Properties, and a warning is emitted (once per clip-class).

Run: python3 tools/test_parse_anim_meta_a1.py  (also collected by pytest)
"""

from __future__ import annotations

import importlib.util
import json
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_anim_meta.py"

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
    spec = importlib.util.spec_from_file_location("parse_anim_meta_a1", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def fixture(mod) -> dict:
    warnings: list[str] = []
    objects = {
        "AnimNotify_CombatAnimationEnd_0": {
            "Type": "AnimNotify_CombatAnimationEnd",
            "Name": "AnimNotify_CombatAnimationEnd_0",
            "Properties": None,
        },
        "AnimNotify_Ak_0": {
            "Type": "AnimNotify_AkPlayerEvent",
            "Name": "AnimNotify_Ak_0",
            "Properties": {"AkPlayerEvent": {"ObjectName": "AkAudioEvent'Play_X'"}},
        },
    }
    props = {
        "SequenceLength": 2.0,
        "Skeleton": {"ObjectName": "Skeleton'SKEL_Zipwire'"},
        "bEnableRootMotion": True,
        "BlendIn": {"BlendTime": 0.15},
        "BlendOut": {"BlendTime": 0.3},
        "AdditiveAnimType": "EAdditiveAnimationType::AAT_LocalSpaceBase",
        "bLoop": True,
        "RateScale": 1.5,
        "SyncGroup": "attack",
        "Notifies": [
            {
                "NotifyName": "End",
                "Notify": {
                    "ObjectName": "AnimNotify_CombatAnimationEnd'AnimNotify_CombatAnimationEnd_0'"
                },
                "TriggerTimeOffset": 1.0,
            },
            {
                "NotifyName": "Ak",
                "Notify": {"ObjectName": "AnimNotify_AkPlayerEvent'AnimNotify_Ak_0'"},
                "TriggerTimeOffset": 0.5,
            },
        ],
    }
    notifies = mod._notifies(props, 2.0, objects, "AN_Test", warnings)
    return {"props": props, "notifies": notifies, "warnings": warnings}


def main() -> int:
    mod = load_producer()
    built = fixture(mod)

    # A1-L5-01: clip-level authored props surface via _clip_props.
    clip_fields = mod._clip_props(built["props"])
    check(
        clip_fields.get("skeleton") == "SKEL_Zipwire",
        "A1-L5-01: Skeleton emitted",
        str(clip_fields),
    )
    check(clip_fields.get("root_motion") is True, "A1-L5-01: bEnableRootMotion emitted")
    check(clip_fields.get("blend_in_s") == 0.15, "A1-L5-01: BlendIn emitted")
    check(clip_fields.get("blend_out_s") == 0.3, "A1-L5-01: BlendOut emitted")
    check(
        clip_fields.get("additive_type") == "AAT_LocalSpaceBase",
        "A1-L5-01: AdditiveAnimType emitted (enum tail)",
        str(clip_fields.get("additive_type")),
    )
    check(clip_fields.get("loop") is True, "A1-L5-01: bLoop emitted")
    check(clip_fields.get("rate_scale") == 1.5, "A1-L5-01: RateScale emitted")
    check(clip_fields.get("sync_group") == "attack", "A1-L5-01: SyncGroup emitted")
    check(
        mod._clip_props({}) == {},
        "A1-L5-01: unauthored props emit no keys (no invented defaults)",
    )

    # A1-L5-03: non-dict Properties counted + warned, payload still {}.
    end_notify = next(n for n in built["notifies"] if n["name"] == "End")
    check(
        end_notify["payload"] == {},
        "A1-L5-03: non-dict Properties payload stays {} (no invented data)",
    )
    check(
        any("payload" in w.lower() and "End" in w for w in built["warnings"]),
        "A1-L5-03: warning names the missing-payload notify",
        str(built["warnings"]),
    )
    stats = mod._stats(
        {
            "AN_Test": {
                "kind": "sequence",
                "notifies": built["notifies"],
                "sections": [],
                "slots": [],
            }
        },
        2,
        None,
        [],
    )
    check(
        stats.get("notify_payload_missing") == 1,
        "A1-L5-03: stats.notify_payload_missing counts it",
        str(stats.get("notify_payload_missing")),
    )

    # A1-L5-23: missing manifest must raise (fail-closed), not warn+exit 0.
    _saved_manifest = mod.MANIFEST
    mod.MANIFEST = ROOT / "definitely" / "missing" / "anims_manifest.json"
    try:
        mod._run(ROOT / "unused_out.json")
    except SystemExit as _exc:
        check(
            "anims_manifest" in str(_exc),
            "A1-L5-23: missing manifest raises SystemExit naming it",
            str(_exc),
        )
    else:
        check(
            False, "A1-L5-23: missing manifest raises SystemExit naming it", "no raise"
        )
    finally:
        mod.MANIFEST = _saved_manifest

    print(f"PARSE_ANIM_META_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
