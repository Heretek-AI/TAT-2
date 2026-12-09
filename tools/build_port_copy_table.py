#!/usr/bin/env python3
"""#445: build the tracked PORT COPY string table from the inline literals.

Every `## PORT COPY (no authored row)` site in game/src is a user-visible string
the shipped StringTables do not carry. They are legitimate port copy, but inline
they can never be translated and cannot be counted. This script extracts them
into game/data/expansion/st_port.json (tracked expansion data, not generated)
with a stable key derived from the owning file and the literal.

Run:  python3 tools/build_port_copy_table.py [--check]
  --check  do not write; exit 1 if the table is out of sync with the code.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "game" / "src"
OUT = ROOT / "game" / "data" / "expansion" / "st_port.json"

# `UIStringsScript.loc("Text") ## PORT COPY (no authored row)` and the
# st_text/st_upper/st_template variants all end with the marker comment.
CALL_RE = re.compile(
    r'(?:loc|st_text|st_upper|st_template)\(\s*"((?:[^"\\]|\\.)*)"\s*\)'
    r"[^\n]*PORT COPY \(no authored row\)"
)


def slug(text: str) -> str:
    s = re.sub(r"[^A-Za-z0-9]+", "_", text).strip("_").lower()
    return s or "empty"


def scan() -> list[dict]:
    rows: list[dict] = []
    for gd in sorted(SRC.rglob("*.gd")):
        try:
            text = gd.read_text(encoding="utf-8")
        except Exception:
            continue
        if "PORT COPY (no authored row)" not in text:
            continue
        lines = text.splitlines()
        for i, line in enumerate(lines, 1):
            if "PORT COPY (no authored row)" not in line:
                continue
            # A call site may span lines (`... ) ## PORT COPY`). Look back up to
            # three lines for the string literal; a marker on a comment-only
            # line (no call nearby) is documentation, not a user-visible string.
            m = CALL_RE.search(line)
            literal = m.group(1) if m else ""
            if not m:
                for back in range(2, 5):
                    if i - back < 1:
                        break
                    m2 = re.search(
                        r'(?:loc|st_text|st_upper|st_template)\(\s*"((?:[^"\\]|\\.)*)"',
                        lines[i - back],
                    )
                    if m2:
                        literal = m2.group(1)
                        break
            if literal == "" and not m:
                continue
            rel = str(gd.relative_to(ROOT)).replace("\\", "/")
            rows.append(
                {
                    "key": f"{gd.stem}.{slug(literal)}",
                    "text": literal,
                    "file": rel,
                    "line": i,
                }
            )
    return rows


def build_payload(rows: list[dict], existing_translations: dict | None = None) -> dict:
    # CR T3: translations are translator-owned. Regeneration must preserve
    # existing locale overrides per key instead of resetting them to {}.
    # Overrides for keys no longer in source are dropped with their key.
    existing_translations = existing_translations or {}
    by_key: dict[str, dict] = {}
    for r in rows:
        key = r["key"]
        # Same literal in the same file collapses to one row with all sites.
        if key in by_key:
            by_key[key]["sites"].append({"file": r["file"], "line": r["line"]})
            continue
        by_key[key] = {
            "text": r["text"],
            # #445: translation slot. `UIStrings.t()` consults this by locale, so
            # a translator overrides port copy by editing this table only.
            "translations": dict(existing_translations.get(key, {})),
            "sites": [{"file": r["file"], "line": r["line"]}],
        }
    return {
        "schema": "tat2.st_port/1",
        "description": (
            "Tracked TAT-2 expansion string table for PORT COPY: user-visible "
            "strings the shipped StringTables do not carry. Hand-authored "
            "expansion data, never generated. Keys are stable; translate the "
            "values per locale without touching game/src."
        ),
        "count": len(by_key),
        "sites": len(rows),
        "strings": dict(sorted(by_key.items())),
    }


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="verify only, write nothing")
    args = ap.parse_args(argv)

    rows = scan()
    existing_translations: dict[str, dict] = {}
    if OUT.exists():
        try:
            existing = json.loads(OUT.read_text(encoding="utf-8"))
            for k, entry in (existing.get("strings") or {}).items():
                if isinstance(entry, dict) and isinstance(entry.get("translations"), dict):
                    existing_translations[k] = entry["translations"]
        except (ValueError, AttributeError):
            existing_translations = {}
    payload = build_payload(rows, existing_translations)
    text = json.dumps(payload, indent=2, ensure_ascii=False) + "\n"

    if args.check:
        if not OUT.exists():
            print(f"PORT_COPY FAIL missing {OUT.relative_to(ROOT)}", file=sys.stderr)
            return 1
        current = OUT.read_text(encoding="utf-8")
        if current != text:
            print(
                "PORT_COPY FAIL table out of sync with game/src "
                f"(expected {payload['count']} keys / {payload['sites']} sites); "
                "run python3 tools/build_port_copy_table.py",
                file=sys.stderr,
            )
            return 1
        print(f"PORT_COPY OK keys={payload['count']} sites={payload['sites']}")
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8")
    print(
        f"PORT_COPY wrote keys={payload['count']} sites={payload['sites']} -> {OUT.relative_to(ROOT)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
