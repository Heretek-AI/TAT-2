#!/usr/bin/env python3
"""Wave-3 parser-lane regressions (stdlib only, pure/fixture).

Run with: ``python3 tools/test_wave3_parser.py``

Pins, all measured live from the read-only ``extracted/`` tree (nothing here
writes to ``game/data/generated/``; producers run into temp dirs):

* Item 2 — parse_curves parser-coverage census (#287 pattern): the emitted
  ``parser_coverage/parse_curves.json`` equals the ledger's reviewed set for
  ``parse_curves`` exactly (4 curve-level properties; key/channel fields are
  fully copied, so the census must stay at those 4).
* Item 3 — loot slot costs: ETATLootType order (None=0, MinorLoot=1,
  MajorLoot=2, CXXHeaderDump/TAT_enums.hpp:600-605) maps the authored
  DefaultGame.ini DefaultLootSlotSize [1,1,3] onto minor=1 / major=3;
  slot_cost_port keeps quest=1 (no Quest enum member).
* Item 4 — StringTable census: 57 StringTable exports in extracted/, 57
  generated StringTable files; the 3 outside tables/StringTables/
  (St_Clues_TextReplacement, ST_LootInfo, ST_Missions_OldManor_Clues) are
  emitted at their package-relative paths by parse_tables.py, not missing.
"""

from __future__ import annotations

import json
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"
EX = ROOT / "extracted" / "json"
GEN_TABLES = ROOT / "game" / "data" / "generated" / "tables"

sys.path.insert(0, str(TOOLS))
sys.dont_write_bytecode = True

PASSED = 0
FAILED = 0


def check(cond, msg, detail=""):
    global PASSED, FAILED
    if cond:
        PASSED += 1
        print(f"PASS: {msg}")
    else:
        FAILED += 1
        print(f"FAIL: {msg} :: {detail}")


def main() -> int:
    # --- Item 2: parse_curves census -------------------------------------
    import parse_curves

    with tempfile.TemporaryDirectory(prefix="test_wave3_curves_") as tmp:
        out = Path(tmp)
        parse_curves.write_outputs(EX.parent, out, quiet=True)
        report = json.loads(
            (out / "parser_coverage" / "parse_curves.json").read_text(encoding="utf-8")
        )
    params = [e["param"] for e in report]
    check(
        params
        == ["AdjustBrightness", "AdjustSaturation", "AdjustVibrance", "bIsEventCurve"],
        "W3 census: exactly the 4 measured unemitted curve fields",
        repr(params),
    )
    ledger = json.loads(
        (TOOLS / "parser_ignored_params.json").read_text(encoding="utf-8")
    )
    entry = ledger.get("parse_curves", {})
    check(
        set(params) == set(entry.get("reviewed", {}).keys())
        and entry.get("unreviewed_baseline", {}).get("count") == 0,
        "W3 census: report params == ledger reviewed set, baseline zero",
        repr(entry)[:200],
    )

    # --- Item 3: ETATLootType slot-cost mapping ---------------------------
    import parse_settings

    check(
        parse_settings.ETAT_LOOT_TYPE_ORDER == {"none": 0, "minor": 1, "major": 2},
        "W3 slot_cost: pinned ETATLootType order None=0/Minor=1/Major=2",
    )
    with tempfile.TemporaryDirectory(prefix="test_wave3_settings_") as tmp:
        out = Path(tmp) / "loot_settings.json"
        rc = parse_settings._run(out)
        payload = json.loads(out.read_text(encoding="utf-8")) if rc == 0 else {}
    basis = payload.get("slot_cost_basis", {})
    ini_block = basis.get("ini_default_loot_slot_size", {})
    check(
        rc == 0
        and payload.get("slot_cost_port") == {"minor": 1, "major": 3, "quest": 1}
        and ini_block.get("authored_by_tier") == {"major": 3, "minor": 1, "none": 1}
        and "AUTHORED" in basis.get("status", "")
        and "major_slot_cost" not in payload.get("port_decisions", {}),
        "W3 slot_cost: ini[MinorLoot]=1, ini[MajorLoot]=3 authored; quest=1 retained",
        repr(payload.get("slot_cost_port")) + repr(ini_block),
    )

    # --- Item 4: StringTable census 57 == 57 ------------------------------
    found = []
    for jf in sorted(EX.rglob("*.json")):
        try:
            data = json.loads(jf.read_text(encoding="utf-8", errors="replace"))
        except Exception:
            continue
        if not isinstance(data, list):
            continue
        for exp in data:
            if isinstance(exp, dict) and exp.get("Type") == "StringTable":
                found.append((jf, exp.get("Name")))
    check(len(found) == 57, "W3 StringTables: 57 extracted exports", str(len(found)))
    rel = {name: jf.relative_to(EX).as_posix() for jf, name in found}
    check(
        rel.get("St_Clues_TextReplacement")
        == "Gameplay/Clues/ClueSets/St_Clues_TextReplacement.json"
        and rel.get("ST_LootInfo") == "Gameplay/Loot/Data/ST_LootInfo.json"
        and rel.get("ST_Missions_OldManor_Clues")
        == "Maps/OldManor/QuestGraphs/ST_Missions_OldManor_Clues.json",
        "W3 StringTables: the 3 package-local tables identified",
        repr(
            {
                k: rel.get(k)
                for k in (
                    "St_Clues_TextReplacement",
                    "ST_LootInfo",
                    "ST_Missions_OldManor_Clues",
                )
            }
        ),
    )
    gen_count = 0
    gen_local = {}
    if GEN_TABLES.is_dir():
        for jf in GEN_TABLES.rglob("*.json"):
            try:
                data = json.loads(jf.read_text(encoding="utf-8"))
            except Exception:
                continue
            if isinstance(data, dict) and data.get("type") == "StringTable":
                gen_count += 1
                gen_local[data.get("name")] = jf.relative_to(GEN_TABLES).as_posix()
    check(
        gen_count == 57
        and gen_local.get("St_Clues_TextReplacement")
        == "Gameplay/Clues/ClueSets/St_Clues_TextReplacement.json"
        and gen_local.get("ST_LootInfo") == "Gameplay/Loot/Data/ST_LootInfo.json"
        and gen_local.get("ST_Missions_OldManor_Clues")
        == "Maps/OldManor/QuestGraphs/ST_Missions_OldManor_Clues.json",
        "W3 StringTables: 57 generated by type, 3 at package-relative paths",
        f"count={gen_count}",
    )

    print(f"WAVE3_PARSER_SUMMARY: fails={FAILED} checks={PASSED + FAILED}")
    return 1 if FAILED else 0


if __name__ == "__main__":
    raise SystemExit(main())
