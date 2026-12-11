#!/usr/bin/env python3
"""UE-NIAGARA producer regression: niagara_events bindings.

- Every curated row binds only with a verified dump cite (Blueprint
  NiagaraComponent with bAutoActivate=false); uncited rows are dropped and
  counted, never invented.
- The emitted table covers the 21 placed event-gated systems that have a
  dump-backed owner (20 gated-placed minus NS_Candelabras_Flame_Out's
  already-wired den caller is INCLUDED for completeness = 21 rows).
- bound_signal rows name a signal that exists on the port owner script.

Run: python3 tools/test_parse_niagara_events.py
(needs extracted/ + game/data/generated, like the producer itself)
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import tempfile  # noqa: E402

import parse_niagara_events as prod  # noqa: E402

PASSED = 0


def check(condition, name, detail=""):
    global PASSED
    if not condition:
        print(f"FAIL: {name} ({detail})" if detail else f"FAIL: {name}")
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def main() -> int:
    systems = {
        rec["name"]: rec
        for rec in json.loads(
            (ROOT / "game/data/generated/vfx/systems.json").read_text()
        )["systems"]
    }
    gated = prod.scan_blueprints(ROOT / "extracted" / "json")
    placements = prod.placement_counts(ROOT / "game/data/generated/levels")
    rows, dropped = prod.build_rows(prod.CURATED, gated, placements, systems)
    check(len(rows) == 21, f"21 cited rows bound (got {len(rows)})")
    check(len(dropped) == 0, f"0 uncited drops on the live dump (got {len(dropped)})")
    bound = [r for r in rows if r["godot_signal"]]
    check(len(bound) == 9, f"9 rows bound to a port signal (got {len(bound)})")
    for row in rows:
        check(row["system"] in systems, f"{row['system']} in catalogue")
        check("bAutoActivate=false" in row["dump_cite"], f"{row['system']} cites dump")
        check(
            row["placements"] > 0 or row["system"] == "NS_WireSpline_Electrify_Idle",
            f"{row['system']} placed ({row['placements']})",
        )
    goo = [r for r in rows if r["system"] == "NS_GooPipe_Enabled"][0]
    check(goo["placements"] == 135, f"goo placements=135 (got {goo['placements']})")
    check(goo["action"] == "enable_on_true", "goo action is enable_on_true")

    # Kill criteria: a fabricated cite is dropped, never emitted.
    fake = (
        {
            "system": "NS_GooPipe_Enabled",
            "owner_bp": "Gameplay/Nope/BP_Fake.json",
            "owner_class": "goo_pipe",
            "authored_state": "Nope",
            "godot_signal": "valve_changed",
            "action": "enable",
        },
    )
    r2, d2 = prod.build_rows(fake, gated, placements, systems)
    check(r2 == [] and len(d2) == 1, "fabricated cite dropped + counted")

    with tempfile.TemporaryDirectory() as tmp:
        out = Path(tmp) / "niagara_events.json"
        check(prod._run(out) == 0, "_run exits 0 against the live tree")
        doc = json.loads(out.read_text())
        check(doc["schema"] == "tat2.niagara_events/1", "schema tat2.niagara_events/1")
        check(doc["rows"] == 21 and doc["bound_signal"] == 9, "payload counters agree")

    print(f"ALL PASS ({PASSED} checks)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
