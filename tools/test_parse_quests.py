#!/usr/bin/env python3
"""Tests for tools/parse_quests.py Cycle-2 Phase C fixes (C2-01-009/011).

Run with: ``python3 tools/test_parse_quests.py``

Covers:
* C2-01-011: ``_run`` validates BEFORE writing. A failing validation must
  exit 1 and leave NO output file (previously quests.json was written and
  the process exited 1 afterwards, so a failed run persisted bad data).
* C2-01-009: LocTable is fail-closed when en.csv is missing or empty
  (previously an absent CSV silently produced an empty table and
  ``validation.ok=true`` shipped with missing objective text).

Test-first: written before the producer fix and run against the pre-fix
producer to record the failure, then re-run after the fix.
"""

from __future__ import annotations

import importlib.util
import json
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCER = ROOT / "tools" / "parse_quests.py"

PASSED = 0


def check(condition: bool, name: str, detail: str = "") -> None:
    global PASSED
    if not condition:
        message = f"FAIL: {name}"
        if detail:
            message += f" ({detail})"
        print(message)
        raise SystemExit(1)
    PASSED += 1
    print(f"PASS: {name}")


def load_producer():
    sys.path.insert(0, str(ROOT / "tools"))
    spec = importlib.util.spec_from_file_location("parse_quests_test", PRODUCER)
    mod = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(mod)
    return mod


def stub_loaders(mod, *, loc) -> None:
    """Replace the extracted-data loaders with minimal empty payloads so
    _run exercises only the validate/write/LocTable contract under test."""
    mod.LocTable = lambda: loc  # noqa: SLF001 - test stub
    mod.load_contracts = lambda loc_arg, warnings: {}
    mod.load_missions = lambda loc_arg, warnings: {}
    mod.load_quest_graphs = lambda loc_arg, warnings: {}
    mod.link_missions_and_graphs = lambda missions, graphs: None
    mod.load_loot_quest = lambda loc_arg, warnings: ({}, {})
    mod.load_text_replacement = lambda: {}
    mod.load_mission_briefings = lambda missions, warnings: {}
    mod.load_matchquest_facts = lambda warnings: {}
    mod.load_quest_spawners = lambda loc_arg: ({}, {})
    mod.load_readable_by_level = lambda: {}
    mod.load_clue_sets_for_validation = lambda: {}

    def failing_validate(*args):
        return {
            "ok": False,
            "checks": [
                {
                    "name": "stub_check",
                    "ok": False,
                    "checked": 0,
                    "failures": ["stub failure"],
                }
            ],
            "failures": ["stub failure"],
        }

    mod.validate = failing_validate


def main() -> int:
    mod = load_producer()
    tmp = Path(tempfile.mkdtemp(prefix="parse_quests_test_"))
    try:
        # ---- C2-01-009: LocTable fail-closed on missing/empty en.csv ----
        real_loc_csv = mod.LOC_CSV
        missing_csv = tmp / "no_such_en.csv"
        mod.LOC_CSV = missing_csv
        missing_raised: str | None = None
        try:
            mod.LocTable()
        except SystemExit as exc:  # noqa: BLE001 - asserting fail-closed
            missing_raised = str(exc)
        except Exception as exc:  # noqa: BLE001 - any loud failure counts
            missing_raised = f"{type(exc).__name__}: {exc}"
        check(
            missing_raised is not None and "en.csv" in missing_raised,
            "LocTable fails closed when en.csv is missing",
            missing_raised or "no error raised",
        )

        empty_csv = tmp / "empty_en.csv"
        empty_csv.write_text("keys,en\n", encoding="utf-8")
        mod.LOC_CSV = empty_csv
        empty_raised: str | None = None
        try:
            mod.LocTable()
        except SystemExit as exc:  # noqa: BLE001
            empty_raised = str(exc)
        except Exception as exc:  # noqa: BLE001
            empty_raised = f"{type(exc).__name__}: {exc}"
        check(
            empty_raised is not None and "en.csv" in empty_raised,
            "LocTable fails closed when en.csv has no rows",
            empty_raised or "no error raised",
        )
        mod.LOC_CSV = real_loc_csv

        # A present, populated en.csv still loads (no false failure).
        check(real_loc_csv.is_file(), "real en.csv present for happy-path LocTable")
        loc = mod.LocTable()
        check(len(loc.rows) > 0, "LocTable loads real en.csv rows", str(len(loc.rows)))

        # ---- C2-01-011: validate BEFORE write (atomic emit) ----
        stub_loaders(mod, loc=loc)
        out_path = tmp / "quests.json"
        exit_code: int | None = None
        try:
            mod._run(out_path)
        except SystemExit as exc:
            exit_code = exc.code if isinstance(exc.code, int) else 1
        check(exit_code == 1, "failing validation exits 1", str(exit_code))
        check(
            not out_path.exists(),
            "failing validation writes no quests.json (validate before write)",
            str(out_path),
        )
        if out_path.exists():
            payload = json.loads(out_path.read_text(encoding="utf-8"))
            print(
                f"  DIAG: persisted validation.ok={payload.get('validation', {}).get('ok')}"
            )

        # ---- A1-L2-06: contract journal/post-match/tag fields emitted ----
        mod2 = load_producer()
        contracts = mod2.load_contracts(mod2.LocTable(), [])
        c1 = contracts["Contract.Main.1"]
        check(
            c1.get("quest_tag") == "Contract.Main.1",
            "A1-L2-06: QuestTag emitted",
            str(c1.get("quest_tag")),
        )
        check(
            bool(c1.get("intro_journal_text")),
            "A1-L2-06: IntroJournalEntry text emitted",
            str(c1.get("intro_journal_text"))[:80],
        )
        check(
            bool(c1.get("complete_journal_text")),
            "A1-L2-06: CompleteJournalEntry text emitted",
            str(c1.get("complete_journal_text"))[:80],
        )
        check(
            bool(c1.get("post_match_success_text")),
            "A1-L2-06: PostMatchSuccessText emitted",
            str(c1.get("post_match_success_text"))[:80],
        )
        check(
            "objective_failed_encounter_text" in c1,
            "A1-L2-06: ObjectiveFailedEncounterText key present (authored empty on live data)",
        )
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print(f"\nPASS total: {PASSED}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
