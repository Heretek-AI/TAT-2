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
# PAR-23/02-106: the marker build keeps its marked-site enumeration below,
# but the fail-closed census (census_unrouted) enumerates EVERY decoded
# loc-family literal regardless of marker — markers alone missed the
# strict-unrouted set (02-99/02-100).
CALL_RE = re.compile(
    r'(?:loc|st_text|st_upper|st_template)\(\s*"((?:[^"\\]|\\.)*)"\s*\)'
    r"[^\n]*PORT COPY \(no authored row\)"
)

# Loc-family first-arg literals: loc/_loc/loc_template/_loc_upper/loc_upper
# (02-98/02-100 ruler). GDScript escapes are decoded before any comparison —
# raw `\n` literals falsely counted as unrouted (02-98).
LOC_RE = re.compile(
    r"(?<![A-Za-z0-9_])(?:loc|_loc|loc_template|_loc_upper|loc_upper)"
    r'\(\s*"((?:[^"\\]|\\.)*)"'
)

# Authored StringTable corpus root (full-54: top-level ST_* + subdirs, 02-102).
AUTHORED_ST_ROOT = ROOT / "extracted" / "json" / "StringTables"


def gd_unescape(s: str) -> str:
    """Decode a GDScript string-literal body (\\n, \\t, \\r, \\\\, \\")."""
    out: list[str] = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            nxt = s[i + 1]
            out.append(
                {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"'}.get(nxt, nxt)
            )
            i += 2
        else:
            out.append(c)
            i += 1
    return "".join(out)


def norm_text(s: str) -> str:
    """PAR-24: canonical form for duplicate comparison (`\\n` literal == LF)."""
    return gd_unescape(s)


def authored_values() -> set[str]:
    """Distinct authored StringTable values (full-54 corpus, 02-102)."""
    values: set[str] = set()
    if not AUTHORED_ST_ROOT.is_dir():
        raise SystemExit(
            f"build_port_copy_table: authored StringTable corpus missing at "
            f"{AUTHORED_ST_ROOT.relative_to(ROOT)}; cannot run fail-closed "
            "census (extracted tree required)"
        )
    for jf in sorted(AUTHORED_ST_ROOT.rglob("*.json")):
        try:
            doc = json.loads(jf.read_text(encoding="utf-8"))
        except Exception as e:
            raise SystemExit(
                f"build_port_copy_table: corrupt authored StringTable "
                f"{jf.relative_to(ROOT)}: {type(e).__name__}: {e}"
            ) from e

        def walk(node: object) -> None:
            if isinstance(node, dict):
                for k, v in node.items():
                    if k == "KeysToEntries" and isinstance(v, dict):
                        for entry in v.values():
                            if isinstance(entry, str):
                                values.add(entry)
                    else:
                        walk(v)
            elif isinstance(node, list):
                for item in node:
                    walk(item)

        walk(doc)
    return values


ST_RE = re.compile(
    r"(?<![A-Za-z0-9_])(?:UIStrings\w*\.)?(?:st_text|st_upper|st_template)"
    r'\(\s*"((?:[^"\\]|\\.)*)"\s*,\s*"((?:[^"\\]|\\.)*)"'
    r'(?:\s*,\s*"((?:[^"\\]|\\.)*)")?'
)


def authored_keys() -> set[tuple[str, str]]:
    """Authored (table, key) pairs; coverage for st_* is per-key, since a
    fallback like "CONTINUE" need not equal the authored row value for the
    call to be routed (hud.gd:1811 Screen.Continue)."""
    pairs: set[tuple[str, str]] = set()
    if not AUTHORED_ST_ROOT.is_dir():
        raise SystemExit(
            f"build_port_copy_table: authored StringTable corpus missing at "
            f"{AUTHORED_ST_ROOT.relative_to(ROOT)}; cannot run fail-closed "
            "census (extracted tree required)"
        )
    for jf in sorted(AUTHORED_ST_ROOT.rglob("*.json")):
        try:
            doc = json.loads(jf.read_text(encoding="utf-8"))
        except Exception as e:
            raise SystemExit(
                f"build_port_copy_table: corrupt authored StringTable "
                f"{jf.relative_to(ROOT)}: {type(e).__name__}: {e}"
            ) from e
        table = jf.stem
        for exp in doc if isinstance(doc, list) else []:
            if isinstance(exp, dict):
                name = exp.get("Name")
                if isinstance(name, str) and name:
                    table = name
                kte = (exp.get("StringTable") or {}).get("KeysToEntries") or {}
                if isinstance(kte, dict):
                    for k in kte:
                        pairs.add((table, str(k)))
                        pairs.add((jf.stem, str(k)))
    return pairs


def census_unrouted(
    port_texts: set[str],
    authored: set[str],
    root: Path | None = None,
    authored_key_pairs: set[tuple[str, str]] | None = None,
) -> list[dict]:
    """PAR-23 fail-closed census: decoded literals routed nowhere.

    Marker-independent: enumerates every loc-family first-arg literal
    (decoded, normalized) and every st_text/st_upper/st_template call.
    A loc literal is unrouted when its normalized text is in neither
    st_port texts (normalized both sides, PAR-24) nor authored values.
    An st_* call is unrouted when its (table, key) has no authored row
    AND its fallback text is in neither st_port nor authored values.
    `sources.json` (locres) is NOT credited (02-100/02-109 ruler).
    Returns one row per unrouted distinct text with all sites; unreadable
    .gd files are counted in a synthetic row (PAR-24).
    """
    base = root if root is not None else SRC
    port_norm = {norm_text(t) for t in port_texts}
    pairs = authored_key_pairs
    if pairs is None and root is None:
        pairs = authored_keys()
    loc_found: dict[str, list[dict]] = {}
    st_found: dict[str, list[dict]] = {}
    unreadable = 0
    for gd in sorted(base.rglob("*.gd")):
        try:
            text = gd.read_text(encoding="utf-8")
        except Exception:
            unreadable += 1
            continue
        try:
            rel = str(gd.relative_to(ROOT)).replace("\\", "/")
        except ValueError:
            rel = str(gd).replace("\\", "/")
        for i, line in enumerate(text.splitlines(), 1):
            for m in LOC_RE.finditer(line):
                decoded = gd_unescape(m.group(1))
                loc_found.setdefault(decoded, []).append({"file": rel, "line": i})
            if pairs is not None:
                for m in ST_RE.finditer(line):
                    table, key, fallback = m.group(1), m.group(2), m.group(3)
                    if (table, key) in pairs:
                        continue
                    if fallback is None:
                        st_found.setdefault(f"<st:{table}/{key}>", []).append(
                            {"file": rel, "line": i}
                        )
                        continue
                    decoded = gd_unescape(fallback)
                    if decoded in port_norm or decoded in authored:
                        continue
                    st_found.setdefault(decoded, []).append({"file": rel, "line": i})
    found = dict(loc_found)
    for t, sites in st_found.items():
        found.setdefault(t, []).extend(sites)
    rows = [
        {"text": t, "sites": found[t]}
        for t in sorted(found)
        if t not in port_norm and t not in authored and not t.startswith("<st:")
    ]
    rows += [
        {"text": t, "sites": st_found[t]}
        for t in sorted(st_found)
        if t.startswith("<st:")
    ]
    if unreadable:
        rows.append(
            {"text": f"<{unreadable} unreadable .gd file(s) skipped>", "sites": []}
        )
    return rows


def slug(text: str) -> str:
    s = re.sub(r"[^A-Za-z0-9]+", "_", text).strip("_").lower()
    return s or "empty"


def scan(root: Path | None = None) -> list[dict]:
    """PAR-23: marker-build enumeration (PORT COPY sites only).

    The tracked table holds ONLY marked port-copy literals (59 generated
    keys) + hand `w3.` entries — absorbing every unmarked loc() literal
    here (125 keys) would let build_payload self-satisfy the census and
    silently re-table authored/locres strings. Fail-closed coverage of
    unmarked literals lives in census_unrouted(), which --check runs
    INDEPENDENTLY of this scan (02-106/02-107). `marked` field kept for
    callers that distinguish signal from coverage.
    """
    base = root if root is not None else SRC
    rows: list[dict] = []
    unreadable = 0
    for gd in sorted(base.rglob("*.gd")):
        try:
            text = gd.read_text(encoding="utf-8")
        except Exception:
            # PAR-24: counted, not silent — a skipped file could hide a
            # marked literal the table then claims does not exist.
            unreadable += 1
            continue
        rel = str(gd.relative_to(ROOT)).replace("\\", "/") if root is None else str(gd)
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
            rows.append(
                {
                    "key": f"{gd.stem}.{slug(literal)}",
                    "text": literal,
                    "file": rel,
                    "line": i,
                    "marked": True,
                }
            )
    if unreadable:
        print(
            f"build_port_copy_table: WARNING {unreadable} .gd file(s) "
            "unreadable during scan (PAR-24)",
            file=sys.stderr,
        )
    return rows


def build_payload(
    rows: list[dict],
    existing_translations: dict | None = None,
    existing_entries: dict | None = None,
) -> dict:
    # CR T3: translations are translator-owned. Regeneration must preserve
    # existing locale overrides per key instead of resetting them to {}.
    # Overrides for keys no longer in source are dropped with their key.
    existing_translations = existing_translations or {}
    # Sprint Wave-3: hand-registered entries (key prefix `w3.`) cover live
    # `loc()` literals that carry no `## PORT COPY` marker, so the scanner
    # cannot see them. They are preserved verbatim (text + translations +
    # sites) instead of being silently dropped by regeneration — dropping
    # them made `port-copy-check` pass while routed strings vanished
    # from the table their runtime consults. A hand entry whose exact text
    # is ALSO produced by the scanner under a generated key is a duplicate:
    # the generated key (which owns the marker site) wins and the hand copy
    # is dropped. Use the `w3.` prefix only for unmarked literals.
    # PAR-24: duplicate comparison is normalization-insensitive — a scanner
    # escape (`Intel:\\n`, raw backslash-n in source) and a hand row with a
    # real newline (`Intel:\n`) are the same text and must collide.
    # 02-107: preservation alone was tautological for --check (it re-read
    # the same st_port.json it then compared against). --check now also
    # runs census_unrouted (below) so unmarked/unregistered literals and
    # stale w3 entries fail closed instead of passing by construction.
    # 02-97: census corrected 59→90 (+31 w3 keys), not "33 literals, 59→92".
    existing_entries = existing_entries or {}
    by_key: dict[str, dict] = {}
    site_count = 0
    for r in rows:
        key = r["key"]
        # Same literal in the same file collapses to one row with all sites.
        if key in by_key:
            by_key[key]["sites"].append({"file": r["file"], "line": r["line"]})
            site_count += 1
            continue
        by_key[key] = {
            # Depths-1 closure (2026-12-09): store the DECODED literal.
            # ui_strings.gd keys _port_by_text by exact entry text and
            # GDScript decodes loc("Intel:\n") to a real LF, so a raw-escape
            # stored text ("Intel:\\n", the only such generated row of 52)
            # never matches at runtime. Census is norm-based, so decoding
            # is a no-op there. Slugs/keys are computed from the raw literal
            # (scan(), :275) and are unchanged.
            "text": gd_unescape(r["text"]),
            # #445: translation slot. `UIStrings.t()` consults this by locale, so
            # a translator overrides port copy by editing this table only.
            "translations": dict(existing_translations.get(key, {})),
            "sites": [{"file": r["file"], "line": r["line"]}],
        }
        site_count += 1
    generated_texts = {norm_text(str(e.get("text", ""))) for e in by_key.values()}
    for key in sorted(existing_entries):
        if not key.startswith("w3."):
            continue
        entry = existing_entries[key]
        if not isinstance(entry, dict):
            continue
        if key in by_key:
            continue
        # PAR-24: duplicates are detected normalization-insensitively.
        # Raw-equal text is dropped outright (generated key wins, pinned
        # by test_build_port_copy_table). Norm-only collision (scanner
        # raw-escape `Intel:\\n` vs hand real-LF `Intel:\n`) was a dead
        # coverage row, preserved verbatim by the Wave-4-era policy. Depth-1
        # closure (2026-12-09) removes it: census over st_port.json shows
        # exactly ONE such pair (contract_table_ui.intel_n vs
        # w3.contract_table_ui.intel, both translations {}), the w3 row's
        # recorded site is stale, and the generated row's text is now
        # unescaped at :328 so it is the runtime-matchable slot — the w3
        # row is unambiguously dead. The other 48 w3 rows are norm-distinct
        # and load-bearing; they are preserved below.
        raw_text = str(entry.get("text", ""))
        if raw_text in {str(e.get("text", "")) for e in by_key.values()}:
            continue
        if norm_text(raw_text) in generated_texts:
            # Dead coverage row (PAR-24 census: 1 pair in 101 keys): drop in
            # favour of the generated key, whose text is unescaped so
            # ui_strings.gd's exact-text _port_by_text lookup can match it.
            continue
        preserved = {
            "text": str(entry.get("text", "")),
            "translations": dict(entry.get("translations") or {}),
            "sites": list(entry.get("sites") or []),
        }
        by_key[key] = preserved
        site_count += len(preserved["sites"])
    return {
        "schema": "tat2.st_port/1",
        "description": (
            "Tracked TAT-2 expansion string table for PORT COPY: user-visible "
            "strings the shipped StringTables do not carry. Hand-authored "
            "expansion data, never generated. Keys are stable; translate the "
            "values per locale without touching game/src."
        ),
        "count": len(by_key),
        "sites": site_count,
        "strings": dict(sorted(by_key.items())),
    }


def load_existing(path: Path = OUT) -> tuple[dict, dict]:
    """PAR-24 seam: corrupt/unreadable st_port.json raises SystemExit.

    Callers must not catch-and-continue: resetting to {} and writing
    would silently destroy tracked translations.
    """
    try:
        existing = json.loads(path.read_text(encoding="utf-8"))
    except Exception as e:
        raise SystemExit(
            f"PORT_COPY FAIL corrupt {path}: {type(e).__name__}: {e} "
            "(refusing to overwrite)"
        ) from e
    if not isinstance(existing, dict) or not isinstance(
        existing.get("strings") or {}, dict
    ):
        raise SystemExit(
            f"PORT_COPY FAIL corrupt {path}: root/strings is not an object "
            "(refusing to overwrite)"
        )
    entries = existing.get("strings") or {}
    translations = {
        k: entry["translations"]
        for k, entry in entries.items()
        if isinstance(entry, dict) and isinstance(entry.get("translations"), dict)
    }
    return entries, translations


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--check", action="store_true", help="verify only, write nothing")
    args = ap.parse_args(argv)

    rows = scan()
    existing_translations: dict[str, dict] = {}
    existing_entries: dict = {}
    if OUT.exists():
        try:
            existing_entries, existing_translations = load_existing(OUT)
        except SystemExit as e:
            print(str(e), file=sys.stderr)
            return 2
    payload = build_payload(rows, existing_translations, existing_entries)
    text = json.dumps(payload, indent=2, ensure_ascii=False) + "\n"

    if args.check:
        if not OUT.exists():
            print(f"PORT_COPY FAIL missing {OUT.relative_to(ROOT)}", file=sys.stderr)
            return 1
        current = OUT.read_text(encoding="utf-8")
        byte_ok = current == text
        if not byte_ok:
            print(
                "PORT_COPY FAIL table out of sync with game/src "
                f"(expected {payload['count']} keys / {payload['sites']} sites); "
                "run python3 tools/build_port_copy_table.py",
                file=sys.stderr,
            )
        # PAR-23/02-107: byte-equality alone is tautological for w3 entries
        # (re-read from the same file). Fail closed on any decoded
        # loc-family literal routed in neither st_port nor authored
        # StringTables (ST+port ruler, 02-100/02-109 — sources.json not
        # credited). Known residual: 9 strict-unrouted distinct (02-100)
        # plus whole-tree literals outside game/src/ui; registering them
        # in st_port.json (or ST-routing) clears this gate.
        port_texts = {
            str(e.get("text", ""))
            for e in existing_entries.values()
            if isinstance(e, dict)
        }
        authored = authored_values()
        unrouted = census_unrouted(port_texts, authored)
        # No hardcoded exclusions (contract: fail-closed enumeration).
        # `Level {CurrentLevel}` (ledger_ui.gd:273) surfaces here and needs
        # st_port registration or ST-routing like every other literal.
        if unrouted:
            print(
                f"PORT_COPY FAIL {len(unrouted)} strict-unrouted distinct "
                "loc literal(s) (not in st_port, not in authored "
                "StringTables; ruler ST+port per 02-100/02-109):",
                file=sys.stderr,
            )
            for r in unrouted[:20]:
                sites = ", ".join(f"{s['file']}:{s['line']}" for s in r["sites"][:3])
                print(f"  {r['text']!r} @ {sites}", file=sys.stderr)
            return 1
        if not byte_ok:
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
