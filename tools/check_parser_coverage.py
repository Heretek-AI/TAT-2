#!/usr/bin/env python3
"""Fail-closed check of parser coverage reports (#287).

Reads game/data/generated/parser_coverage/<producer>.json (produced by the
parse_*.py producers) and verifies that every unclassified authored parameter
name is accounted for in tools/parser_ignored_params.json under either:

* ``reviewed`` (Tier 1): a real, specific reason (string).
* ``unreviewed_baseline`` (Tier 2): seeded from the measured set; the checker
  fails if the unreviewed count grows or a new unreviewed name appears.

Ledger-only census entries (Wave 4 H-H26/H-H28): an ignore entry with
``"ledger_only": true`` plus a non-empty ``ledger_note`` needs NO coverage
report. Those entries are whole-system censuses with no emitting producer
(``parse_project_ini`` section ledger, ``unparsed_ue_systems`` census); their
consistency is enforced by tools/test_wave4_producers.py, which runs in the
same serialized gate (``make test-producers``). The checker still validates
their reviewed/unreviewed shape when present, and names them in the PASS line
so the exemption is visible, never silent.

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


def _as_stem(key: str) -> str:
    return key[:-3] if key.endswith(".py") else key


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dir", type=Path, default=DEFAULT_DIR)
    args = ap.parse_args()

    if not IGNORED_PATH.is_file():
        print(f"CHECK_PARSER_COVERAGE: FAIL: missing {IGNORED_PATH}")
        return 1
    ignored_raw = json.loads(IGNORED_PATH.read_text())
    if not isinstance(ignored_raw, dict):
        print("CHECK_PARSER_COVERAGE: FAIL: ignore file is not an object")
        return 1
    # Normalise producer keys to stems.
    ignored = {_as_stem(k): v for k, v in ignored_raw.items()}

    if not args.dir.is_dir():
        print(f"CHECK_PARSER_COVERAGE: FAIL: missing dir {args.dir}")
        return 1

    # Each expected producer (from the ignore file) must have a report file,
    # unless it is a ledger-only census entry (no emitting producer; its
    # consistency is enforced by tools/test_wave4_producers.py in the same
    # serialized gate). A ledger-only entry must say so explicitly.
    expected_producers = sorted(ignored.keys())
    ledger_only: set[str] = set()
    failures = []
    for prod in expected_producers:
        entry = ignored.get(prod)
        if isinstance(entry, dict) and entry.get("ledger_only") is True:
            note = entry.get("ledger_note", "")
            if not isinstance(note, str) or not note.strip():
                failures.append(
                    f"{prod}: ledger-only entry needs a non-empty ledger_note "
                    f"(where its consistency is enforced)"
                )
            else:
                ledger_only.add(prod)
    for prod in expected_producers:
        if prod in ledger_only:
            continue
        if not (args.dir / f"{prod}.json").is_file():
            failures.append(f"{prod}: missing report {args.dir / (prod + '.json')}")

    total_reviewed = 0
    total_unreviewed = 0
    total_unclassified = 0

    for prod in expected_producers:
        report_path = args.dir / f"{prod}.json"
        if not report_path.is_file():
            if prod not in ledger_only:
                continue
            # Ledger-only census: no emitting producer, so no report. The
            # empty entry list still runs the reviewed/unreviewed shape
            # checks below; param/growth checks are vacuous.
            entries: list = []
        else:
            try:
                entries = json.loads(report_path.read_text())
            except Exception as exc:
                failures.append(f"{prod}: cannot parse report: {exc}")
                continue
            if not isinstance(entries, list):
                failures.append(f"{prod}: report is not a list")
                continue
        params = [e.get("param") for e in entries if isinstance(e, dict)]
        if params != sorted(params):
            failures.append(f"{prod}: report is not sorted by param")

        producer_ignored = ignored.get(prod, {})
        if not isinstance(producer_ignored, dict):
            failures.append(f"{prod}: ignore entry is not an object")
            continue
        reviewed = producer_ignored.get("reviewed", {})
        unreviewed = producer_ignored.get("unreviewed_baseline", {})
        if not isinstance(reviewed, dict):
            failures.append(f"{prod}: 'reviewed' is not an object")
            reviewed = {}
        if not isinstance(unreviewed, dict):
            failures.append(f"{prod}: 'unreviewed_baseline' is not an object")
            unreviewed = {}

        # Validate reviewed reasons are non-empty strings.
        for pname, reason in reviewed.items():
            if not isinstance(reason, str) or not reason.strip():
                failures.append(
                    f"{prod}: reviewed param {pname!r} has invalid reason "
                    f"(must be non-empty string)"
                )

        unreviewed_count = unreviewed.get("count")
        unreviewed_names = unreviewed.get("names", [])
        if prod in ledger_only and "unreviewed_baseline" not in producer_ignored:
            # Ledger-only census with no baseline concept (e.g. whole-system
            # censuses): nothing to grow against, so the count check is
            # vacuous. Entries WITH a baseline keep the full shape check
            # below (enforced here and by test_wave4_producers.py).
            unreviewed_count = 0
        if not isinstance(unreviewed_names, list):
            failures.append(f"{prod}: 'unreviewed_baseline.names' is not a list")
            unreviewed_names = []
        if not isinstance(unreviewed_count, int) or isinstance(unreviewed_count, bool):
            failures.append(f"{prod}: 'unreviewed_baseline.count' is not an int")
            unreviewed_count = len(unreviewed_names)
        if unreviewed_count != len(unreviewed_names):
            failures.append(
                f"{prod}: unreviewed count {unreviewed_count} != names length {len(unreviewed_names)}"
            )

        unreviewed_name_set = set(str(x) for x in unreviewed_names)

        for entry in entries:
            if not isinstance(entry, dict):
                failures.append(f"{prod}: bad entry {entry!r}")
                continue
            param = entry.get("param")
            if not isinstance(param, str) or not param:
                failures.append(f"{prod}: entry missing param")
                continue
            total_unclassified += 1
            if param in reviewed:
                total_reviewed += 1
                continue
            # Unreviewed path.
            if param not in unreviewed_name_set:
                failures.append(
                    f"{prod}: unclassified param {param!r} "
                    f"(example_asset={entry.get('example_asset')!r}) not in reviewed or unreviewed_baseline"
                )
                continue
            total_unreviewed += 1

        # Count growth check: current unreviewed count must not exceed baseline.
        current_unreviewed = sum(
            1
            for e in entries
            if isinstance(e, dict)
            and isinstance(e.get("param"), str)
            and e["param"] not in reviewed
        )
        if current_unreviewed > unreviewed_count:
            failures.append(
                f"{prod}: unreviewed count grew ({current_unreviewed} > baseline {unreviewed_count})"
            )

    if failures:
        print("CHECK_PARSER_COVERAGE: FAIL")
        for f in failures[:50]:
            print(f"  {f}")
        if len(failures) > 50:
            print(f"  ... {len(failures) - 50} more")
        return 1

    print(
        f"CHECK_PARSER_COVERAGE: PASS producers={len(expected_producers)} "
        f"unclassified={total_unclassified} reviewed={total_reviewed} "
        f"unreviewed={total_unreviewed} "
        f"ledger_only={sorted(ledger_only)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
