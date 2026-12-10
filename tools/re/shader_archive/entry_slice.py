#!/usr/bin/env python3
"""Slice raw (still compressed) entries out of a v2 FSerializedShaderArchive.

Moved into tools/re from the RE-validation scratch workspace (see
tools/re/README.md). The v2 entry table is a sequence of 17-byte records
(Offset u64, Size u32, UncompressedSize u32, Frequency u8) following the
shader-hash/map tables; the code region starts after the table. Entries tile
the code region exactly: [Offset, Offset+Size) with no gaps, and `Size` is
the *compressed* span length while `UncompressedSize` is the decompressed
length (feed slices to oodle_decompress).

Usage:
  entry_slice.py <archive.ushaderbytecode> <outdir> <entry>...
                 [--entries-base N] [--code-start N] [--verify-tile]

Defaults (measured on the TAT PC-D3D_SM6 archive, evidence10/11):
  --entries-base 288448  --code-start 795682
With --verify-tile, also assert sum(Size) over the whole table equals the
code-region length and entries tile with 0 gaps/overlaps.
"""

import argparse
import struct
import sys
from pathlib import Path

RECORD = "<QIIB"
RECORD_SIZE = struct.calcsize(RECORD)  # 17


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("archive", type=Path)
    ap.add_argument("outdir", type=Path)
    ap.add_argument("entries", type=int, nargs="+", help="entry indices to slice")
    ap.add_argument("--entries-base", type=int, default=288448)
    ap.add_argument("--code-start", type=int, default=795682)
    ap.add_argument("--verify-tile", action="store_true")
    ap.add_argument(
        "--entry-count",
        type=int,
        default=None,
        help="table entry count (required with --verify-tile; 12922 on the TAT archive)",
    )
    args = ap.parse_args()

    data = args.archive.read_bytes()
    args.outdir.mkdir(parents=True, exist_ok=True)

    def record(idx: int):
        off, size, uncomp, freq = struct.unpack_from(
            RECORD, data, args.entries_base + idx * RECORD_SIZE
        )
        return off, size, uncomp, freq

    if args.verify_tile:
        if args.entry_count is None:
            print("--verify-tile requires --entry-count", file=sys.stderr)
            return 2
        total = 0
        spans = []
        for idx in range(args.entry_count):
            off, size, uncomp, freq = record(idx)
            spans.append((off, size))
            total += size
        region = len(data) - args.code_start
        print(f"entries={args.entry_count} sumSize={total} regionLen={region}")
        if total != region:
            print("VERIFY-TILE FAIL: sum(Size) != code-region length", file=sys.stderr)
            return 1
        spans.sort()
        cursor = 0
        for off, size in spans:
            if off != cursor:
                print(
                    f"VERIFY-TILE FAIL: gap/overlap at offset {off} (cursor {cursor})",
                    file=sys.stderr,
                )
                return 1
            cursor += size
        print("VERIFY-TILE OK: entries tile the code region exactly")

    for idx in args.entries:
        off, size, uncomp, freq = record(idx)
        blob = data[args.code_start + off : args.code_start + off + size]
        if len(blob) != size:
            print(
                f"entry {idx}: SHORT READ got={len(blob)} want={size}", file=sys.stderr
            )
            return 1
        out = args.outdir / f"entry{idx}.comp"
        out.write_bytes(blob)
        print(
            idx,
            "Offset",
            off,
            "Size",
            size,
            "UncompressedSize",
            uncomp,
            "Freq",
            freq,
            "head",
            blob[:8].hex(),
            "->",
            out,
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
