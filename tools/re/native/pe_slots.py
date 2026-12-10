#!/usr/bin/env python3
"""Offline PE walk of StateTree vtable-slot roots in the UE5.5 shipping binary.

Moved into tools/re from the RE-validation scratch workspace (see
tools/re/README.md). Resolves each root slot array (17 qwords) to its target
VA + first 16 bytes, and prints the distinct-target census. This is the
offline half of the evidence6/10 slot exhaustion (no Ghidra needed).

Usage:
  pe_slots.py <TAT-Win64-Shipping.exe> [rootVA ...]
Default roots are the five anchored StateTreeComponent slot arrays.
"""

import struct
import sys
from pathlib import Path

DEFAULT_ROOTS = [0x1480EC3C8, 0x1480EC8E0, 0x1480EC920, 0x1480EC950, 0x1480EC998]


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    exe = Path(sys.argv[1])
    roots = [int(a, 0) for a in sys.argv[2:]] or DEFAULT_ROOTS
    d = exe.read_bytes()
    pe = struct.unpack_from("<I", d, 0x3C)[0]
    assert d[pe : pe + 4] == b"PE\0\0", "not a PE image"
    nsec = struct.unpack_from("<H", d, pe + 6)[0]
    optsz = struct.unpack_from("<H", d, pe + 20)[0]
    imagebase = struct.unpack_from("<Q", d, pe + 24 + 24)[0]
    print(f"imagebase=0x{imagebase:x} nsec={nsec} exelen={len(d)}")
    secs = []
    for i in range(nsec):
        o = pe + 24 + optsz + i * 40
        name = d[o : o + 8].rstrip(b"\0").decode("ascii", "replace")
        vsz, va, rsz, rp = struct.unpack_from("<IIII", d, o + 8)
        secs.append((name, va, vsz, rp, rsz))
        print(
            f"sec {name} VA=0x{imagebase + va:x} vsz=0x{vsz:x} rawptr=0x{rp:x} rawsz=0x{rsz:x}"
        )

    def va2off(va):
        for name, sva, vsz, rp, rsz in secs:
            if imagebase + sva <= va < imagebase + sva + max(vsz, rsz):
                return rp + (va - (imagebase + sva))
        raise ValueError(hex(va))

    def qword(va):
        return struct.unpack_from("<Q", d, va2off(va))[0]

    def firstbytes(va, n=16):
        try:
            return d[va2off(va) : va2off(va) + n].hex()
        except Exception as e:
            return "ERR:" + str(e)

    allent = []
    distinct = {}
    for r in roots:
        fo = va2off(r)
        print(f"\nROOT 0x{r:x} fileoff=0x{fo:x} ({fo})")
        for i in range(17):
            v = qword(r + i * 8)
            print(
                f"  [{i:2d}] +0x{i * 8:02x} slotVA=0x{r + i * 8:x} -> 0x{v:x} bytes16={firstbytes(v)}"
            )
            allent.append((r, i, v))
            distinct.setdefault(v, []).append((r, i))
    print(f"\nTOTAL entries={len(allent)} distinct targets={len(distinct)}")
    for v in sorted(distinct):
        occ = ",".join(f"0x{r:x}[{i}]" for r, i in distinct[v])
        print(f"DISTINCT 0x{v:x} n={len(distinct[v])} {occ} bytes16={firstbytes(v)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
