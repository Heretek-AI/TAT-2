#!/usr/bin/env python3
"""Producer test: convert_wwise run stamp is deterministic.

The stamp lives inside the digested OUT_DIR (assets:ue/audio/wwise and
assets:ue/audio), so its content must not churn on every normalize:
identical clips/bytes must yield an identical payload regardless of
per-clip status (converted vs skipped/probed-existing), while a changed
clip byte count -- or a changed producer -- must change it.
Stdlib only.
"""

from __future__ import annotations

import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import convert_wwise  # noqa: E402


def main() -> int:
    helper = getattr(convert_wwise, "_run_stamp_payload", None)
    if helper is None:
        print("FAIL: convert_wwise._run_stamp_payload missing")
        return 1

    base_entries = [
        {"id": "2", "output_bytes": 200, "status": "converted"},
        {"id": "1", "output_bytes": 100, "status": "skipped"},
    ]
    # (a) Identical payload when only per-clip status differs.
    flipped_entries = [
        {"id": "2", "output_bytes": 200, "status": "skipped"},
        {"id": "1", "output_bytes": 100, "status": "converted"},
    ]
    payload_a = helper(base_entries, [], 300)
    payload_b = helper(flipped_entries, [], 300)
    if payload_a != payload_b:
        print("FAIL: (a) payload differs when only status differs")
        print(" a:", json.dumps(payload_a, sort_keys=True))
        print(" b:", json.dumps(payload_b, sort_keys=True))
        return 1
    if json.dumps(payload_a, sort_keys=True) != json.dumps(payload_b, sort_keys=True):
        print("FAIL: (a) serialized payload differs when only status differs")
        return 1

    # (b) Payload changes when a clip's output_bytes changes.
    changed_entries = [
        {"id": "2", "output_bytes": 200, "status": "converted"},
        {"id": "1", "output_bytes": 101, "status": "skipped"},
    ]
    payload_c = helper(changed_entries, [], 301)
    if payload_c == payload_a:
        print("FAIL: (b) payload unchanged after output_bytes change")
        return 1

    # (c) Payload contains producer SHA-256 of tools/convert_wwise.py itself.
    expected_sha = hashlib.sha256(Path(convert_wwise.__file__).read_bytes()).hexdigest()
    if payload_a.get("producer_sha256") != expected_sha:
        print("FAIL: (c) producer_sha256 != sha256(tools/convert_wwise.py)")
        print(f" expected: {expected_sha}")
        print(f" got:      {payload_a.get('producer_sha256')!r}")
        return 1
    if expected_sha not in json.dumps(payload_a, sort_keys=True):
        print("FAIL: (c) expected producer sha not in serialized payload")
        return 1

    print("CONVERT_WWISE_STAMP_TEST PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
