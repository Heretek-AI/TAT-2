#!/usr/bin/env python3
"""FourCC-span DXBC rebuilds of UE shader blobs + dxv verdict per variant.

Moved into tools/re from the RE-validation scratch workspace (see
tools/re/README.md). UE stored blobs carry no chunk-size fields between
FourCCs, so this rebuilds a standard DXBC container (span-derived sizes,
rewritten offsets, zero/blob hash) per DXIL-payload variant and runs dxv.

Usage:
  rebuild_dxbc.py --dxv <path-to-dxv> --outdir <dir> <blob.bin> [...]
Blob labels come from each file's stem (e.g. entry3297).
"""

import argparse
import struct
import subprocess
import sys
from pathlib import Path


def chunks_of(b):
    order = []
    for tag in [b"SFI0", b"ISG1", b"OSG1", b"PSV0", b"HASH", b"DXIL"]:
        order.append((b.find(tag), tag))
    order.sort()
    out = []
    for i, (p, t) in enumerate(order):
        end = order[i + 1][0] if i + 1 < len(order) else len(b)
        out.append(
            (t, b[p + 4 : end])
        )  # content after FourCC (verbatim, incl any in-blob size-ish bytes for DXIL)
    return out


def build(chunks, hash16, path):
    n = len(chunks)
    hdrlen = 32 + 4 * n
    offs = []
    cur = hdrlen
    body = b""
    for t, c in chunks:
        offs.append(cur)
        body += t + struct.pack("<I", len(c)) + c
        cur += 8 + len(c)
    total = hdrlen + len(body)
    hdr = (
        b"DXBC"
        + hash16
        + struct.pack("<III", 1, total, n)
        + b"".join(struct.pack("<I", o) for o in offs)
    )
    Path(path).write_bytes(hdr + body)
    return total


def dxil_content_variants(b, dxilpos):
    bcpos = b.find(b"BC\xc0\xde", dxilpos)
    bc = b[bcpos:]
    # 3299/3300 pattern: +4 chunk-size-like, +8 P0, +12 P1
    P0 = struct.unpack_from("<I", b, dxilpos + 8)[0]
    P1 = struct.unpack_from("<I", b, dxilpos + 12)[0]
    yield "A_verbatim_afterFourCC", b[dxilpos + 4 :]
    yield "B_skip4", b[dxilpos + 8 :]
    # C: control-style payload [P0][P1]["DXIL"][256][16][len(BC)+8][BC]
    yield (
        "C_ctrlstyle",
        struct.pack("<II", P0, P1)
        + b"DXIL"
        + struct.pack("<III", 256, 16, len(bc) + 8)
        + bc,
    )
    # D: ctrl-style but P1 = chunk_size_dwords for our built chunk
    p1d = (32 + len(bc)) // 4
    yield (
        "D_ctrlstyle_P1fix",
        struct.pack("<II", P0, p1d)
        + b"DXIL"
        + struct.pack("<III", 256, 16, len(bc) + 8)
        + bc,
    )


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--dxv", required=True, help="path to dxv (see tools/re/fetch_dxc.sh)"
    )
    ap.add_argument("--outdir", required=True, type=Path)
    ap.add_argument("blobs", nargs="+", type=Path)
    args = ap.parse_args()
    args.outdir.mkdir(parents=True, exist_ok=True)

    for blobpath in args.blobs:
        n = blobpath.stem.removeprefix("msky_entry").removeprefix("entry")
        b = blobpath.read_bytes()
        doff = b.find(b"DXBC")
        hash16 = b[doff + 4 : doff + 20]
        ch = chunks_of(b)
        dxilpos = b.find(b"DXIL")
        print(
            f"\n=== {n} chunks={[(t.decode(), len(c)) for t, c in ch]} hash={hash16.hex()} ==="
        )
        for name, dxc_ in dxil_content_variants(b, dxilpos):
            chunks2 = [(t, (dxc_ if t == b"DXIL" else c)) for t, c in ch]
            for hname, h in (("blobhash", hash16), ("zerohash", b"\x00" * 16)):
                p = args.outdir / f"e{n}_{name}_{hname}.dxbc"
                tot = build(chunks2, h, p)
                r = subprocess.run([args.dxv, str(p)], capture_output=True, text=True)
                out = (r.stdout + r.stderr).strip().replace("\n", " | ")[:300]
                print(f" {name}/{hname} tot={tot} rc={r.returncode} :: {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
