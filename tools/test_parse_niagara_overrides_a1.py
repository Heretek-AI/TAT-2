#!/usr/bin/env python3
"""A1-L5-06/07 regression: parse_niagara_overrides fail-closed legs.

- A1-L5-06: missing Blueprint dumps were omitted from `files` with no
  counter (80 sources -> 78 files live). Post-fix payload carries
  missing_sources[] (sorted) so the gap is self-auditing data.
- A1-L5-07: collect_sources() always adds 5 hardcoded probe fixtures, so a
  standalone run with LEVELS missing still wrote a 5-source artifact
  exit 0. Post-fix: fail when LEVELS dir missing OR level-sourced count
  == 0 (probes alone never satisfy the run).

Run: python3 tools/test_parse_niagara_overrides_a1.py
"""

from __future__ import annotations

import importlib.util
import json
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_niagara_overrides.py"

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
        "parse_niagara_overrides_a1", PRODUCER
    )
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def main() -> int:
    mod = load_producer()

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        levels = tmp_path / "levels"
        ex = tmp_path / "extracted" / "json"
        levels.mkdir(parents=True)
        ex.mkdir(parents=True)

        # One present BP (empty exports -> known-empty files entry) and one
        # level-referenced MISSING BP.
        present_rel = "Art/Environment/Weather/BP_WeatherPreset_HeavyRain.json"
        present = ex / present_rel
        present.parent.mkdir(parents=True, exist_ok=True)
        present.write_text("[]", encoding="utf-8")
        level_doc = {
            "niagara": [
                {"source": present_rel},
                {"source": "Menus/MainMenu/BeautifulCorner_Startscreen_P.json"},
            ]
        }
        (levels / "Guildhall.tatlevel.json").write_text(
            json.dumps(level_doc), encoding="utf-8"
        )

        mod.LEVELS = levels
        mod.EX_JSON = ex
        out = tmp_path / "niagara_overrides.json"
        rc = mod._run(out)
        check(rc == 0, "A1-L5-06: mixed present/missing run succeeds", f"rc={rc}")
        payload = json.loads(out.read_text(encoding="utf-8"))
        check(
            "Menus/MainMenu/BeautifulCorner_Startscreen_P.json"
            in (payload.get("missing_sources") or []),
            "A1-L5-06: missing_sources[] names the absent BP dump",
            str(payload.get("missing_sources")),
        )
        check(
            present_rel not in (payload.get("missing_sources") or []),
            "A1-L5-06: present BP is not listed missing",
        )
        check(
            present_rel in payload.get("files", {}),
            "A1-L5-06: present BP keeps its (known-empty) files entry",
        )

        # A1-L5-07a: LEVELS missing -> fail (probes must not mask it).
        mod.LEVELS = tmp_path / "no_levels_here"
        rc2 = mod.collect_sources()
        level_count = (
            mod.level_source_count(rc2) if hasattr(mod, "level_source_count") else None
        )
        out2 = tmp_path / "should_not_exist.json"
        try:
            rc_run = mod._run(out2)
        except SystemExit:
            rc_run = 1
        check(
            rc_run == 1 and not out2.exists(),
            "A1-L5-07: missing LEVELS dir fails closed, no artifact written",
            f"rc_run={rc_run} exists={out2.exists()}",
        )

        # A1-L5-07b: LEVELS present but zero level placements -> fail.
        mod.LEVELS = levels
        (levels / "Guildhall.tatlevel.json").write_text(
            json.dumps({"niagara": []}), encoding="utf-8"
        )
        out3 = tmp_path / "probes_only.json"
        try:
            rc_run3 = mod._run(out3)
        except SystemExit:
            rc_run3 = 1
        check(
            rc_run3 == 1 and not out3.exists(),
            "A1-L5-07: probe-only sources (0 level placements) fail closed",
            f"rc={rc_run3} exists={out3.exists()}",
        )

    print(f"PARSE_NIAGARA_OVERRIDES_A1_TEST: PASS checks={PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
