#!/usr/bin/env python3
"""Structural walk of a UE shader entry blob (compressed slice or decompressed).

Moved into tools/re from the RE-validation scratch workspace (see
tools/re/README.md). Reports: DXBC/DXIL/BC offsets, DXIL header words,
FourCC scan, HASH-chunk layout, ASCII/UTF-16 strings, and raw f32/f64
candidate hits (the HorizonFalloff exponent search used this).

Usage:
  dxbc_walk.py <blob.bin> [<blob.bin> ...]
Entry labels are derived from each file's stem.
"""

import re
import struct
import sys
from pathlib import Path

CANDS = {
    "3.0": 3.0,
    "0.8484375": 0.8484375,
    "0.848437": 0.848437,
    "0.85": 0.85,
    "1.0": 1.0,
    "0.5": 0.5,
    "650.0": 650.0,
    "0.0": 0.0,
    "2.0": 2.0,
    "-1.0": -1.0,
}


def find_all(d, p):
    out = []
    i = 0
    while True:
        j = d.find(p, i)
        if j < 0:
            break
        out.append(j)
        i = j + 1
    return out


def walk(path: Path) -> None:
    data = path.read_bytes()
    entry = path.stem
    b = data.find(b"DXBC")
    dx = data.find(b"DXIL")
    bc = data.find(bytes([0x42, 0x43, 0xC0, 0xDE]), max(dx, 0))
    print(
        f"\n=== {entry} size={len(data)} DXBC@{b} (preDXBC={b}B) DXIL@{dx} BC@{bc} DXILhdr={bc - dx if dx >= 0 else '?'}B ==="
    )
    if dx < 0:
        print(" no DXIL tag; stopping walk")
        return
    print(f" DXILhdr bytes (DXIL..BC): {data[dx:bc].hex(' ')}")
    print(
        f" DXIL size u32@+4={struct.unpack_from('<I', data, dx + 4)[0]} u16@+4={struct.unpack_from('<H', data, dx + 4)[0]} u32@+8={struct.unpack_from('<I', data, dx + 8)[0] if dx + 12 <= len(data) else '?'}"
    )
    print(f" BC first64 hex: {data[bc : bc + 64].hex()}")
    print(
        f" BC rem len={len(data) - bc} mult4={len(data) - bc}%4={(len(data) - bc) % 4}"
    )
    print(" FourCC scan:")
    for fc in [
        b"SFI0",
        b"ISG1",
        b"OSG1",
        b"PSV0",
        b"HASH",
        b"DXIL",
        b"DXBC",
        b"Main",
        b"MainPS",
    ]:
        hits = find_all(data, fc)
        if hits:
            print(f"  {fc.decode()} abs={hits} relDXBC={[h - b for h in hits]}")
    h = data.find(b"HASH")
    if h >= 0:
        print(
            f" HASH@{h} byte@+4=0x{data[h + 4]:02x}({data[h + 4]}) hash16={data[h + 5 : h + 21].hex()} next4={data[h + 21 : h + 25]!r} (expect DXIL@{h + 21})"
        )
    print(" ASCII strings >=4 (whole blob, offset:value) max 70 meaningful:")
    strs = [(m.start(), m.group().decode()) for m in re.finditer(rb"[ -~]{4,}", data)]
    shown = 0
    for off, s in strs:
        if len(s) >= 6 or any(
            k in s
            for k in (
                "dx.",
                "$Globals",
                "Material",
                "View",
                "Main",
                "Scene",
                "SV_",
                "TEXCOORD",
                "PRIM",
                "HASH",
                "Loose",
                "UERoot",
            )
        ):
            print(f"  @{off}: {s[:160]!r}")
            shown += 1
            if shown >= 70:
                break
    print(f"  ... total ASCII>=4 count={len(strs)} shown={shown}")
    print(" ASCII in BC..EOF (DXIL payload) >=4:")
    payload = data[bc:]
    ps = [
        (m.start() + bc, m.group().decode())
        for m in re.finditer(rb"[ -~]{4,}", payload)
    ]
    for off, s in ps[:80]:
        print(f"  @{off}: {s[:160]!r}")
    print(f"  ... DXILpayload ASCII>=4 count={len(ps)}")
    try:
        txt = data.decode("utf-16le", errors="ignore")
        us = [s for s in re.findall(r"[ -~]{4,}", txt) if len(s) >= 4]
        print(f" UTF16LE approx strings>=4 count={len(us)} sample={us[:15]}")
    except Exception as e:
        print(" utf16 err", e)
    for needle in [
        b"HorizonFalloff",
        b"Horizon Falloff",
        b"Horizon",
        b"Falloff",
        b"Zenith",
        b"Overall",
        b"NoisePower",
    ]:
        print(
            f"  needle {needle!r}: ascii hits={find_all(data, needle)} utf16le hits={find_all(data, needle.decode().encode('utf-16le'))}"
        )
    print(" RAW float scan (whole blob | BC..EOF): f32pat / f64pat")
    for name, val in CANDS.items():
        p32 = struct.pack("<f", val)
        p64 = struct.pack("<d", val)
        w32 = find_all(data, p32)
        w64 = find_all(data, p64)
        b32 = [x for x in w32 if x >= bc]
        b64 = [x for x in w64 if x >= bc]
        print(
            f"  {name:12s} val={val!r:12} f32 whole={len(w32)} first={w32[:4]} inBC={len(b32)} firstBC={b32[:4]} | f64 whole={len(w64)} first={w64[:4]}"
        )
    print(" NEARBY raw f32 candidates:")
    for name, val in [
        ("0.8484375", 0.8484375),
        ("0.8484", 0.8484),
        ("0.84843701f32", struct.unpack("<f", struct.pack("<f", 0.848437))[0]),
        ("3.0", 3.0),
        ("0.15000001 (1-0.85)", 0.15),
        ("54/64=0.84375", 0.84375),
    ]:
        p32 = struct.pack("<f", val)
        hits = find_all(data, p32)
        print(
            f"  {name} f32bits={struct.unpack('<I', p32)[0]:08x} count={len(hits)} first={hits[:6]}"
        )


def main(argv) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    for p in argv[1:]:
        walk(Path(p))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
