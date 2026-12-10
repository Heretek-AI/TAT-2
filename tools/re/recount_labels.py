#!/usr/bin/env python3
"""Reproducible five-label recount of docs/re_validation/_fresh_0*.md.

Motivation: two historical totals disagreed (596 synthesis vs 275 scripted)
because they counted different things. This script prints, per domain:
  (A) a row-token census — every ticket-looking row line contributes its
      FIRST verdict token (raw vocabulary), and
  (B) the same census mapped onto the five prescribed labels via LEGACY_MAP,
  (C) separately-reported non-five buckets (REFUTED_PRIOR / PARTIAL / …),
plus each domain file's own FINAL stated ticket total (regex-extracted from
its Counts section; NOT-FOUND is printed, never guessed).

Row detection is format-tolerant on purpose: domains use different row
layouts (`- `01-01` — … | Verdict X`, `- `path` | TAG | P#`, `F06-12 — …`,
`| FRESH-04-29 |`), so a row is any line that starts (after `- ` bullet or
table pipe) with a backtick/ID token AND contains a verdict token.
Multi-line rows whose verdict sits on a continuation line are undercounted
by (A) — that gap vs (C) is itself reported, not hidden.

Usage: recount_labels.py [repo-root]   (default: cwd)
"""

import collections
import json
import re
import sys
from pathlib import Path

DOMAINS = [
    "_fresh_01_parsers.md",
    "_fresh_02_ui_hud.md",
    "_fresh_03_den.md",
    "_fresh_04_world_lighting.md",
    "_fresh_05_player_gadgets.md",
    "_fresh_06_ai_devices.md",
    "_fresh_07_interactables_loot.md",
    "_fresh_08_native_cpp_ghidra.md",
]

# Raw tokens seen in the fresh domain files, longest-first so alternation
# prefers MISMATCH_CONFIRMED over MISMATCH etc.
TOKENS = [
    "MISMATCH_CONFIRMED",
    "VERIFIED_EXACT",
    "INVENTED_IN_PORT",
    "MISSING_IN_PORT",
    "STILL_UNVERIFIED",
    "FIXED_VERIFIED",
    "VERIFIED_CLEAN",
    "REFUTED_PRIOR",
    "INVENTED_LOGIC",
    "REGRESSION_IN_FINAL_FIX",
    "CLAIM-DRIFT",
    "TECH_DEBT",
    "MISMATCH",
    "INVENTED",
    "MISSING",
    "UNVERIFIED",
    "VERIFIED",
    "RESOLVED",
    "TERMINAL",
    "PARTIAL",
    "REGRESSION",
    "FIXED",
    "CLEAN",
]
TOKEN_RE = re.compile(r"\b(" + "|".join(re.escape(t) for t in TOKENS) + r")\b")

LEGACY_MAP = {
    "VERIFIED_EXACT": "VERIFIED_EXACT",
    "VERIFIED_CLEAN": "VERIFIED_EXACT",
    "FIXED_VERIFIED": "VERIFIED_EXACT",
    "VERIFIED": "VERIFIED_EXACT",
    "RESOLVED": "VERIFIED_EXACT",
    "CLEAN": "VERIFIED_EXACT",
    "FIXED": "VERIFIED_EXACT",
    "MISMATCH_CONFIRMED": "MISMATCH_CONFIRMED",
    "MISMATCH": "MISMATCH_CONFIRMED",
    "REGRESSION": "MISMATCH_CONFIRMED",
    "REGRESSION_IN_FINAL_FIX": "MISMATCH_CONFIRMED",
    "INVENTED_IN_PORT": "INVENTED_IN_PORT",
    "INVENTED": "INVENTED_IN_PORT",
    "INVENTED_LOGIC": "INVENTED_IN_PORT",
    "MISSING_IN_PORT": "MISSING_IN_PORT",
    "MISSING": "MISSING_IN_PORT",
    "STILL_UNVERIFIED": "STILL_UNVERIFIED",
    "UNVERIFIED": "STILL_UNVERIFIED",
    "TERMINAL": "STILL_UNVERIFIED",
}
NONFIVE = {"REFUTED_PRIOR", "PARTIAL", "CLAIM-DRIFT", "TECH_DEBT"}

ROW_START = re.compile(
    r"^\s*(?:-\s+|`|\|\s*`?FRESH-04-|F\d\d-\d+\s+—|\d\d-\d+\s+—|`?(?:\d\d|F\d\d|PAR)-\d+`?\s*(?:—|\|))"
)

STATED_PATTERNS = [
    re.compile(r"Total:\s*\**(\d+)\s*tickets"),
    re.compile(r"Tickets written:\s*\**(\d+)\*\*"),
    re.compile(r"FINAL ledger \((\d+) tickets"),
    re.compile(r"\*\*(\d+) tickets \(FRESH-04-"),
    re.compile(r"(\d+) tickets, F06-"),
    re.compile(r"(63) tickets 05-01"),
]


def stated_totals(text):
    found = []
    for pat in STATED_PATTERNS:
        for m in pat.finditer(text):
            found.append(int(m.group(1)))
    return found


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    base = root / "docs" / "re_validation"
    grand_raw = collections.Counter()
    grand_mapped = collections.Counter()
    grand_nonfive = collections.Counter()
    report = {}
    for name in DOMAINS:
        path = base / name
        text = path.read_text(encoding="utf-8", errors="replace")
        raw = collections.Counter()
        for line in text.splitlines():
            if not ROW_START.match(line):
                continue
            m = TOKEN_RE.search(line)
            if not m:
                continue
            raw[m.group(1)] += 1
        mapped = collections.Counter()
        nonfive = collections.Counter()
        for tok, n in raw.items():
            if tok in LEGACY_MAP:
                mapped[LEGACY_MAP[tok]] += n
            else:
                nonfive[tok] += n
        grand_raw.update(raw)
        grand_mapped.update(mapped)
        grand_nonfive.update(nonfive)
        report[name] = {
            "stated_final_totals_found": stated_totals(text),
            "row_token_raw": dict(sorted(raw.items())),
            "row_token_mapped5": dict(sorted(mapped.items())),
            "row_token_nonfive": dict(sorted(nonfive.items())),
            "row_lines_with_token": sum(raw.values()),
        }
        print(f"== {name}")
        print(
            f"   stated FINAL totals found: {report[name]['stated_final_totals_found']}"
        )
        print(
            f"   row-token lines: {sum(raw.values())}  mapped5: {dict(sorted(mapped.items()))}"
        )
        print(f"   non-five buckets: {dict(sorted(nonfive.items()))}")
    print("\n== GRAND TOTALS (row-token census)")
    print("raw:", dict(sorted(grand_raw.items())))
    print(
        "mapped5:",
        dict(sorted(grand_mapped.items())),
        "sum=",
        sum(grand_mapped.values()),
    )
    print(
        "nonfive:",
        dict(sorted(grand_nonfive.items())),
        "sum=",
        sum(grand_nonfive.values()),
    )
    print(
        "\nJSON="
        + json.dumps(
            {
                "domains": report,
                "grand_mapped5": dict(grand_mapped),
                "grand_nonfive": dict(grand_nonfive),
            },
            sort_keys=True,
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
