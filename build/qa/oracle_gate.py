#!/usr/bin/env python3
"""G2 oracle gate wrapper (Cycle-4 lane G; gate_hardening_plan.md §G2).

Runs the Lane-O offline oracle diff (tools/re/oracle_diff.py) over the
tracked claim corpus against a saved live dump and emits ONE ratchet-bound
marker. Fail-closed per plan §G2 ("Until fixtures exist, these tasks are
absent, not skipped — AGENTS.md rule 3: missing gating data is a FAILURE,
never SKIP/PENDING") and oracle_diff.py §5.1 ("UNRESIDENT ... a residency
ticket, never a pass"):

  * live dump absent            -> FAIL line, exit 1 (every oracle-diffable
                                   claim is UNRESIDENT by absence);
  * dump present                -> checks = claims actually compared
                                   (MATCH + CONTRADICTION + WRONG-OBJECT),
                                   contradictions / unresident / wrong_object
                                   counted from the verdict stream;
  * PASS marker iff contradictions == 0 and unresident == 0 and
    wrong_object == 0 and checks >= 1, else FAIL line + exit 1.

Marker:  ORACLE_DIFF: checks=N contradictions=0 unresident=0 wrong_object=0
Live dump resolution (first hit wins):
  $TAT2_ORACLE_LIVE_DUMP, else docs/reference/oracle_fixtures/oracle_live_dump.jsonl
Claims:  docs/loop/cycle4_correctness/oracle_claims.jsonl (Lane-O corpus).
Run: python3 build/qa/oracle_gate.py [--live-dump PATH] [--claims PATH]
"""

from __future__ import annotations

import argparse
import importlib.util
import os
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
DEFAULT_DUMP = ROOT / "docs/reference/oracle_fixtures/oracle_live_dump.jsonl"
DEFAULT_CLAIMS = ROOT / "docs/loop/cycle4_correctness/oracle_claims.jsonl"


def load_oracle_diff():
    spec = importlib.util.spec_from_file_location(
        "oracle_diff", ROOT / "tools/re/oracle_diff.py"
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def diffable_count(od, claims) -> int:
    n = 0
    for c in claims:
        if c.get("class") in od.NON_ORACLE_CLASSES:
            continue
        if ((c.get("live") or {}).get("object") or "").startswith("NONE"):
            continue
        n += 1
    return n


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--live-dump")
    ap.add_argument("--claims")
    ap.add_argument("--static-root", default=str(ROOT / "extracted/json"))
    args = ap.parse_args()

    od = load_oracle_diff()
    claims_path = Path(args.claims) if args.claims else DEFAULT_CLAIMS
    if not claims_path.is_file():
        print(
            f"ORACLE_DIFF FAIL: checks=0 contradictions=0 unresident=0 "
            f"wrong_object=0 reason=claims_absent path={claims_path}"
        )
        return 1
    claims = od.load_jsonl(claims_path)
    diffable = diffable_count(od, claims)

    dump_path = (
        Path(args.live_dump)
        if args.live_dump
        else Path(os.environ.get("TAT2_ORACLE_LIVE_DUMP") or DEFAULT_DUMP)
    )
    if not dump_path.is_file():
        print(
            f"ORACLE_DIFF FAIL: checks=0 contradictions=0 unresident={diffable} "
            f"wrong_object=0 reason=UNRESIDENT live_dump_absent={dump_path} "
            f"(residency ticket, never a pass; capture per Lane-F/dump2)"
        )
        return 1

    live = od.LiveIndex(od.load_jsonl(dump_path))
    verdicts = [od.diff_claim(c, live, args.static_root) for c in claims]
    counts = Counter(v["oracle_result"] for v in verdicts)
    checks = counts["MATCH"] + counts["CONTRADICTION"] + counts["WRONG-OBJECT"]
    contradictions = counts["CONTRADICTION"]
    unresident = counts["UNRESIDENT"]
    wrong = counts["WRONG-OBJECT"]
    print(
        f"ORACLE_DIFF_VERDICTS {dict(sorted(counts.items()))} "
        f"claims={len(claims)} diffable={diffable} live={dump_path}"
    )
    if contradictions == 0 and unresident == 0 and wrong == 0 and checks >= 1:
        print(
            f"ORACLE_DIFF: checks={checks} contradictions=0 unresident=0 wrong_object=0"
        )
        return 0
    print(
        f"ORACLE_DIFF FAIL: checks={checks} contradictions={contradictions} "
        f"unresident={unresident} wrong_object={wrong} "
        f"reason=oracle_gate_red (contradictions are P1 tickets, never restamps)"
    )
    return 1


if __name__ == "__main__":
    sys.exit(main())
