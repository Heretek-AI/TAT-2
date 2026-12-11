#!/usr/bin/env python3
"""A1-L2-02/03 regression: parse_clues fail-closed legs.

- A1-L2-02: LocTable silently yielded empty rows when en.csv was missing
  (quests fails closed instead). Post-fix: missing/empty en.csv raises
  SystemExit naming the file. NOTE: this needs the dirty-file load_json
  (B8-15) intact — the test only touches LocTable/_run ordering.
- A1-L2-03: _run wrote clues.json BEFORE the failure exit (the defect
  quests fixed at parse_quests.py C2-01-011). Post-fix: validate-before-
  write; a failed run must not create/overwrite the output.

Run: python3 tools/test_parse_clues_a1.py
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = (ROOT / "tools" / "parse_clues.py").read_text()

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
    spec = importlib.util.spec_from_file_location(
        "parse_clues_a1_test", ROOT / "tools" / "parse_clues.py"
    )
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    # A1-L2-02: missing en.csv raises.
    saved = mod.LOC_CSV
    mod.LOC_CSV = ROOT / "definitely" / "missing" / "en.csv"
    try:
        mod.LocTable()
    except SystemExit as exc:
        check(
            "en.csv" in str(exc),
            "A1-L2-02: missing en.csv raises SystemExit naming the file",
            str(exc),
        )
    else:
        check(
            False,
            "A1-L2-02: missing en.csv raises SystemExit naming the file",
            "no raise",
        )
    finally:
        mod.LOC_CSV = saved

    # Empty en.csv raises too (mirror quests).
    import tempfile

    with tempfile.TemporaryDirectory() as tmp:
        empty_csv = Path(tmp) / "en.csv"
        empty_csv.write_text("key,en\n", encoding="utf-8")
        mod.LOC_CSV = empty_csv
        try:
            mod.LocTable()
        except SystemExit:
            check(True, "A1-L2-02: empty en.csv raises")
        else:
            check(False, "A1-L2-02: empty en.csv raises", "no raise")
        finally:
            mod.LOC_CSV = saved

    # A1-L2-03: write happens only after the failures gate (source order).
    write_pos = SRC.find('with open(OUT, "w"')
    gate_pos = SRC.find("if failures:")
    check(
        0 < gate_pos < write_pos,
        "A1-L2-03: failures gate precedes the clues.json write",
        f"gate={gate_pos} write={write_pos}",
    )

    # Dirty-file preservation: the B8-15 load_json fail-closed must survive.
    check(
        "cannot parse JSON" in SRC and "raise SystemExit(1) from exc" in SRC,
        "B8-15 dirty load_json fail-closed preserved",
    )

    print(f"PARSE_CLUES_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
