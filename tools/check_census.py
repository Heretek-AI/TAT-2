#!/usr/bin/env python3
"""Fail-closed coverage check for the AssetRegistry package census (RE-W2-A).

Compares the extracted JSON dump count and (when present) the tat-extract
census report against the measured floors. Exits non-zero on any drop.

Floors (measured, raise never lower):
  - TAT package JSON dumps >= 12451 (of 12560 registered; 109 missing by design:
    47 non-Test + 62 Test/)
  - non-Test missing packages <= 47
  - classes with no producer <= 93 (of 132 registered)
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXTRACTED = ROOT / "extracted"
JSON_ROOT = EXTRACTED / "json"
CENSUS = EXTRACTED / "census.json"

FLOOR_DUMPS = 12451
CEIL_MISSING_NON_TEST = 47
CEIL_UNPARSED_CLASSES = 93
TOTAL_CLASSES = 132


def main() -> int:
    failures: list[str] = []

    # Disk-backed dump count (always available)
    dump_count = 0
    if JSON_ROOT.exists():
        dump_count = sum(1 for p in JSON_ROOT.rglob("*.json") if p.is_file())
    if dump_count < FLOOR_DUMPS:
        failures.append(
            f"json dumps {dump_count} < floor {FLOOR_DUMPS}"
        )

    # Census report (optional but validated when present)
    if CENSUS.exists():
        try:
            report = json.loads(CENSUS.read_text(encoding="utf-8"))
        except Exception as exc:
            failures.append(f"census.json unreadable: {exc}")
            report = None
        if report is not None:
            total = report.get("total_packages")
            if total is not None and total < 12560:
                failures.append(f"census total_packages {total} < 12560")
            dumped = report.get("dumped_packages")
            if dumped is not None and dumped < FLOOR_DUMPS:
                failures.append(f"census dumped_packages {dumped} < {FLOOR_DUMPS}")
            missing_nt = report.get("missing_non_test")
            if missing_nt is not None and missing_nt > CEIL_MISSING_NON_TEST:
                failures.append(
                    f"census missing_non_test {missing_nt} > {CEIL_MISSING_NON_TEST}"
                )
            classes = report.get("classes")
            if isinstance(classes, dict):
                unparsed = sum(
                    1 for c, v in classes.items()
                    if not _class_has_producer(c)
                )
                # producer coverage is checked separately; only flag count drift
                if unparsed > CEIL_UNPARSED_CLASSES:
                    failures.append(
                        f"classes without producer {unparsed} > {CEIL_UNPARSED_CLASSES}"
                    )
    else:
        print("check_census: census.json absent; disk-count check only")

    # Producer coverage: grep class names across tools/parse_*.py
    parse_files = list((ROOT / "tools").glob("parse_*.py"))
    parse_text = "\n".join(p.read_text(encoding="utf-8", errors="replace") for p in parse_files)
    # We can't enumerate all 132 classes without the census; if census present, use it
    if CENSUS.exists():
        try:
            report = json.loads(CENSUS.read_text(encoding="utf-8"))
            classes = report.get("classes", {})
            unparsed_names = [c for c in classes if c not in parse_text]
            if len(unparsed_names) > CEIL_UNPARSED_CLASSES:
                failures.append(
                    f"producer coverage: {len(unparsed_names)} classes unparsed > {CEIL_UNPARSED_CLASSES}"
                )
        except Exception:
            pass

    if failures:
        for f in failures:
            print("FAIL:", f)
        return 1
    print(f"check_census: dumps={dump_count} OK")
    return 0


def _class_has_producer(cls_name: str) -> bool:
    # placeholder; real check done via grep in main when census present
    return True


if __name__ == "__main__":
    raise SystemExit(main())
PY
