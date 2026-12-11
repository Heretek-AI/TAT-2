#!/usr/bin/env python3
"""B6-01 regression: duplicate English values must not let the first
(sorted) key shadow the authored translation.

`parse_locres.py` writes `sources.json` (key -> English source). The runtime
consults it as source -> [keys], taking the *first translated* key in the
active locale. That only works if (a) the producer emits the full candidate
list per source in a deterministic order, (b) authored `ST_*` keys lead the
list (bare GUID keys sort first and are the ones upstream left untranslated
in every non-en culture, e.g. `EB31B4...` for "Constables' Guildhall" while
`ST_MapTool.Guildhall.MapName` is translated), and (c) the English source is
stripped of the zero-width space U+200B that no shipped face carries
(B6-05 ZWSP hole) — the CSV value stays byte-faithful.

Hermetic: builds minimal v2 (Optimized_CRC32 layout) locres blobs in memory.
Run with: ``python3 tools/test_parse_locres.py``.
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from parse_locres import build_sources, parse_locres  # noqa: E402

MAGIC = bytes.fromhex("0e147475674a03fc4a15909dc3377f1b")


def _fstring(text: str) -> bytes:
    body = text.encode("utf-8")
    return struct.pack("<i", len(body) + 1) + body + b"\x00"


def build_locres_v2(namespaces: list[tuple[str, list[tuple[str, str]]]]) -> bytes:
    """Minimal Optimized_CRC32 locres: LUT of strings + namespace entries."""
    strings: list[str] = []
    index: dict[str, int] = {}
    for _, entries in namespaces:
        for _, text in entries:
            if text not in index:
                index[text] = len(strings)
                strings.append(text)
    body = bytearray()
    body += struct.pack("<i", 0)  # total entry count (skipped by parser)
    body += struct.pack("<I", len(namespaces))
    for namespace, entries in namespaces:
        body += struct.pack("<I", 0)  # namespace CRC32
        body += _fstring(namespace)
        body += struct.pack("<I", len(entries))
        for key, text in entries:
            body += struct.pack("<I", 0)  # key CRC32
            body += _fstring(key)
            body += struct.pack("<I", 0)  # source string CRC32
            body += struct.pack("<i", index[text])
    lut = bytearray()
    lut += struct.pack("<i", len(strings))
    for text in strings:
        lut += _fstring(text)
        lut += struct.pack("<i", 1)  # RefCount, interleaved per entry
    header = MAGIC + b"\x02" + struct.pack("<q", 16 + 1 + 8 + len(body))
    return bytes(header + body + lut)


# Duplicate-value groups shaped like the live census: a bare GUID key that
# sorts first and a namespaced ST_ key carrying the same English source.
BUILD = build_locres_v2(
    [
        (
            "",
            [
                ("EB31B4744BD6A745829DB0A177C2C3D5", "Constables' Guildhall"),
                ("Z_FIRST_GUID", "Play"),
            ],
        ),
        (
            "ST_MapTool",
            [("Guildhall.MapName", "Constables' Guildhall")],
        ),
        (
            "ST_Screens",
            [("Screen.MainMenu.Play", "Play")],
        ),
        (
            "ST_Credits",
            [("Associate.Manager", "Associate Community Manager\u200b")],
        ),
    ]
)
ENTRIES = parse_locres(BUILD)


def test_parse_roundtrip() -> None:
    assert ENTRIES["ST_MapTool.Guildhall.MapName"] == "Constables' Guildhall"
    assert ENTRIES["EB31B4744BD6A745829DB0A177C2C3D5"] == "Constables' Guildhall", (
        "producer must keep every duplicate key (no producer loss)"
    )


def test_sources_authored_key_wins() -> None:
    sources = build_sources(ENTRIES)
    guildhall = sources["Constables' Guildhall"]
    assert guildhall[0] == "ST_MapTool.Guildhall.MapName", (
        "authored ST_ key must lead the candidate list, not the bare GUID "
        f"that sorts first; got {guildhall}"
    )
    assert guildhall[1] == "EB31B4744BD6A745829DB0A177C2C3D5"
    assert sources["Play"][0] == "ST_Screens.Screen.MainMenu.Play"


def test_sources_zwsp_stripped() -> None:
    # CSV values stay byte-faithful; the runtime source key must not carry
    # U+200B (absent from every shipped face — B6-05). UI code speaks the
    # stripped form, so the reverse-map key must be the stripped form too.
    sources = build_sources(ENTRIES)
    assert "Associate Community Manager" in sources, (
        "stripped source must be the lookup key"
    )
    assert "Associate Community Manager\u200b" not in sources
    assert "\u200b" in ENTRIES["ST_Credits.Associate.Manager"], (
        "CSV value unchanged (byte-faithful locres decode)"
    )


def test_explicit_preferred_key_wins() -> None:
    sources = build_sources(
        ENTRIES, preferred_keys=["EB31B4744BD6A745829DB0A177C2C3D5"]
    )
    assert sources["Constables' Guildhall"][0] == (
        "EB31B4744BD6A745829DB0A177C2C3D5"
    ), "explicit preferred_keys override the ST_ heuristic"


def main() -> int:
    test_parse_roundtrip()
    test_sources_authored_key_wins()
    test_sources_zwsp_stripped()
    test_explicit_preferred_key_wins()
    print("PASS test_parse_locres (4 tests)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
