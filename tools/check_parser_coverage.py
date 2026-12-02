#!/usr/bin/env python3
"""Fail-closed check of parser coverage reports (#287).

Reads game/data/generated/parser_coverage/*.json (produced by the parse_*.py
producers) and verifies that every unclassified authored parameter name is
present in tools/parser_ignored_params.json with a reason. A newly appearing
unclassified name that is not on the reviewed ignore list fails the gate and
names the field plus an example asset.

Usage: python3 tools/check_parser_coverage.py [--dir PATH]
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_DIR = ROOT / "game" / "data" / "generated" / "parser_coverage"
IGNORED_PATH = ROOT / "tools" / "parser_ignored_params.json"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", type=Path, default=DEFAULT_DIR)
    args = ap.parse_args()

    if not args.dir.is_dir():
        print(f"CHECK_PARSER_COVERAGE: FAIL: missing dir {args.dir}")
        return 1

    ignored = {}
    if IGNORED_PATH.is_file():
        ignored = json.loads(IGNORED_PATH.read_text())

    reports = sorted(args.dir.glob("*.json"))
    if not reports:
        print(f"CHECK_PARSER_COVERAGE: FAIL: no reports in {args.dir}")
        return 1

    failures = []
    total = 0
    for report_path in reports:
        producer = report_path.stem
        try:
            entries = json.loads(report_path.read_text())
        except Exception as exc:
            failures.append(f"{producer}: cannot parse report: {exc}")
            continue
        if not isinstance(entries, list):
            failures.append(f"{producer}: report is not a list")
            continue
        # sorted check
        params = [e.get("param") for e in entries if isinstance(e, dict)]
        if params != sorted(params):
            failures.append(f"{producer}: report is not sorted by param")
        producer_ignored = ignored.get(producer) or ignored.get(producer + ".py") or {}
        if not isinstance(producer_ignored, dict):
            producer_ignored = {}
        for entry in entries:
            if not isinstance(entry, dict):
                failures.append(f"{producer}: bad entry {entry!r}")
                continue
            param = entry.get("param")
            if not isinstance(param, str) or not param:
                failures.append(f"{producer}: entry missing param")
                continue
            total += 1
            if param not in producer_ignored:
                failures.append(
                    f"{producer}: unclassified param {param!r} "
                    f"(example_asset={entry.get('example_asset')!r}) not in parser_ignored_params.json"
                )
            # reason must be non-empty if present
            if param in producer_ignored and not str(producer_ignored.get(param, "")).strip():
                failures.append(f"{producer}: ignored param {param!r} has empty reason")

    if failures:
        print("CHECK_PARSER_COVERAGE: FAIL")
        for f in failures[:50]:
            print(f"  {f}")
        if len(failures) > 50:
            print(f"  ... {len(failures) - 50} more")
        return 1

    print(f"CHECK_PARSER_COVERAGE: PASS producers={len(reports)} unclassified={total}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
