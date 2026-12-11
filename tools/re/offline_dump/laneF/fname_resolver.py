#!/usr/bin/env python3
"""Lane F (cycle3): FNamePool resolver for TAT-Win64-Shipping.exe (UE 5.5).

Static derivation (no game launched, objdump on ~/tat2-ref-build exe):
  UE4SS log (tools/ue4ss/output/UE4SS.log):
    [PS] Found FName::ToString: 0x141137ca0   (ImageBase 0x140000000)
  objdump -d --start-address=0x141137ca0 (FName::ToString, Number==0 path):
    141137cd3: lea 0x1493bf640,%rcx        ; pool object P
    141137cda: call 0x1411287f0            ; init(P) if byte 0x1493bf3e7 == 0
    141137cc1: cmpb $0,0x1493bf3e7         ; initialized flag
    141137cee: shr $0x10,%edx              ; block = ComparisonIndex >> 16
    141137ceb: movzwl %bx,%eax             ; off16 = ComparisonIndex & 0xFFFF
    141137d02: lea (%rax,%rax,1),%ecx      ; byte_off = off16 * 2   <-- *2!
    141137d05: add 0x10(%r8,%rdx,8),%rcx   ; entry = Blocks[block] + byte_off
                                         ; Blocks array at P+0x10
    141137d0a: movzwl (%rcx),%eax          ; FNameEntryHeader (u16)
    141137d17: shr $0x6,%r8d               ; len = hdr >> 6
    141137d1b: test $0x1,%al               ; wide = hdr & 1
    141137d0d: lea 0x2(%rcx),%rdx          ; chars at entry+2
  Init 0x1411287f0 confirms: [P+0x10] = first 0x10000-byte block,
  Blocks table 8192 entries (0x10000 bytes) at P+0x10..P+0x10010,
  hash buckets at P+0x10040, reserved-name indices at P+0x14040+.

Why every cycle3 run got names=null (Lane B live_census.py bugs):
  1. discover_fname_pool scanned .data for pointer VALUES v and tried v
     (and v+0x10/v+0x18) as the Blocks-array ADDRESS. The Blocks array
     address (pool+0x10) is essentially never stored as a value in .data,
     so the true candidate was never tried. Correct scan: candidate =
     ADDRESS a in the rw segment whose stored u64(a) (=Blocks[0]) is a
     plausible heap block pointer.
  2. _try_decode used byte offset = idx & 0xFFFF, missing the *2 scale
     proven above. Even a correct pool would decode garbage.

This resolver uses the statically-derived preferred VA P=0x1493bf640
(RVA 0x93bf640), slide-corrected from /proc/<pid>/maps, Blocks at P+0x10,
and falls back to a corrected address-scan if the constant fails.

Usage:
  fname_resolver.py <pid> --validate [--find NAME ...] [--out json]
  fname_resolver.py <pid> --census [--headers-dir DIR] [--out json]
  fname_resolver.py --selftest
Read-only: process_vm_readv only (via st_dumper.Reader).
"""

import argparse
import json
import re
import struct
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import st_dumper as sd  # noqa: E402

PREFERRED_IMAGEBASE = 0x140000000
POOL_PREFERRED_VA = 0x1493BF640  # lea target in FName::ToString @0x141137ca0
BLOCKS_OFFSET = 0x10  # add 0x10(%r8,%rdx,8) in ToString
NAME_PRIVATE_OFF = 0x18  # UObjectBase::NamePrivate (UE4SS log MEMBER OFFSETS)
CLASS_PRIVATE_OFF = 0x10
CLASS_SLOTS = {  # preferred VAs from st_dumper.CLASS_SLOTS
    0x149673058: "StateTreeComponent",
    0x149672FB0: "StateTreeAIComponent",
    0x14967DF68: "TATSecurityTurret",
    0x14967EB48: "TATAISense_Sight",
    0x14967E760: "TATAISense_Hearing",
}


def exe_slide(pid):
    """Slide of the main exe mapping vs preferred ImageBase (0 under Wine)."""
    base = None
    for line in Path(f"/proc/{pid}/maps").read_text().splitlines():
        parts = line.split()
        if len(parts) < 6 or "TAT-Win64-Shipping.exe" not in parts[5]:
            continue
        lo = int(parts[0].split("-")[0], 16)
        off = int(parts[2], 16)
        cand = lo - off
        base = cand if base is None else min(base, cand)
    if base is None:
        raise SystemExit("no TAT-Win64-Shipping.exe mapping in /proc/pid/maps")
    return base - PREFERRED_IMAGEBASE


def adj(va, slide):
    return va + slide


def decode_entry(rd, blocks_ptr, comp_idx, _read=None):
    """FNameEntry decode per ToString: block=idx>>16, byte=2*(idx&0xFFFF),
    hdr u16: len=hdr>>6, wide=hdr&1, chars at entry+2."""
    read = _read or rd.read
    block = (comp_idx >> 16) & 0xFFFF
    byte_off = (comp_idx & 0xFFFF) * 2
    try:
        block_ptr = struct.unpack("<Q", read(blocks_ptr + 8 * block, 8))[0]
        if not block_ptr:
            return None
        hdr = struct.unpack("<H", read(block_ptr + byte_off, 2))[0]
        ln = hdr >> 6
        wide = hdr & 1
        if ln == 0 or ln > 1024:
            return None
        raw = read(block_ptr + byte_off + 2, ln * (2 if wide else 1))
        return (
            raw.decode("utf-16-le", "replace")
            if wide
            else raw.decode("utf-8", "replace")
        )
    except (OSError, struct.error):
        return None


class Namer:
    def __init__(self, rd, blocks_ptr):
        self.rd = rd
        self.blocks = blocks_ptr
        self.cache = {}

    def name_of_obj(self, obj):
        if obj in self.cache:
            return self.cache[obj]
        out = None
        if self.blocks and obj:
            try:
                idx = self.rd.u32(obj + NAME_PRIVATE_OFF)
                out = decode_entry(self.rd, self.blocks, idx & 0x7FFFFFFF)
            except OSError:
                out = None
        self.cache[obj] = out
        return out

    def name_of_idx(self, idx):
        return (
            decode_entry(self.rd, self.blocks, idx & 0x7FFFFFFF)
            if self.blocks
            else None
        )


def scan_for_blocks(rd, pid, targets):
    """Corrected fallback scan: candidate = ADDRESS a in exe rw segments
    (step 8) whose stored qword (=Blocks[0]) is a plausible heap pointer.
    targets: [(comp_idx, expected_name), ...]. Returns blocks_ptr or None."""
    idx0, exp0 = targets[0]
    maps = Path(f"/proc/{pid}/maps").read_text().splitlines()
    segs = []
    for line in maps:
        p = line.split()
        if len(p) < 6 or "TAT-Win64-Shipping.exe" not in p[5] or "w" not in p[1]:
            continue
        lo, hi = (int(x, 16) for x in p[0].split("-"))
        if hi - lo <= 64 * 1024 * 1024:
            segs.append((lo, hi))
    tried = 0
    for lo, hi in reversed(segs):  # .data/.bss last
        try:
            blob = rd.read(lo, hi - lo)
        except OSError:
            continue
        for off in range(0, len(blob) - 8, 8):
            (v,) = struct.unpack_from("<Q", blob, off)
            if not (0x10000 < v < 0x0000800000000000) or v & 7:
                continue
            addr = lo + off
            tried += 1
            if decode_entry(rd, addr, idx0) != exp0:
                continue
            if all(decode_entry(rd, addr, i) == e for i, e in targets):
                print(
                    f"scan: blocks candidate hit @{addr:#x} after {tried}",
                    file=sys.stderr,
                )
                return addr
    print(
        f"scan: exhausted rw segs, {tried} heap-ptr candidates, no hit", file=sys.stderr
    )
    return None


def resolve_pool(rd, pid, slide):
    """Try static pool VA first; validate against known class slots."""
    pool = adj(POOL_PREFERRED_VA, slide)
    blocks = pool + BLOCKS_OFFSET
    known = []
    for slot, label in CLASS_SLOTS.items():
        try:
            cls = rd.u64(adj(slot, slide))
            idx = rd.u32(cls + NAME_PRIVATE_OFF)
            known.append((cls, idx, label))
        except OSError:
            pass
    hits = []
    for cls, idx, label in known:
        got = decode_entry(rd, blocks, idx)
        hits.append(
            {
                "slot_label": label,
                "class_ptr": hex(cls),
                "comp_idx": idx,
                "resolved": got,
            }
        )
        print(
            f"pool {pool:#x} blocks {blocks:#x}: slot {label} @{cls:#x} idx={idx:#x} -> {got!r}",
            file=sys.stderr,
        )
    ok = sum(1 for h in hits if h["resolved"] == h["slot_label"])
    # UClass metaclass of StateTreeComponent should resolve to "Class"
    meta = None
    if known:
        try:
            meta_cls = rd.u64(known[0][0] + CLASS_PRIVATE_OFF)
            meta = decode_entry(rd, blocks, rd.u32(meta_cls + NAME_PRIVATE_OFF))
            print(
                f"metaclass of StateTreeComponent @{meta_cls:#x} -> {meta!r}",
                file=sys.stderr,
            )
        except OSError:
            meta = None
    if ok >= 2 or meta == "Class":
        return blocks, {
            "pool_va": hex(pool),
            "blocks_va": hex(blocks),
            "method": "static ToString lea",
            "slot_hits": hits,
            "metaclass_name": meta,
            "slide": hex(slide),
        }
    print(
        "static pool validation weak; falling back to corrected address scan",
        file=sys.stderr,
    )
    targets = [(idx, label) for _c, idx, label in known[:2]]
    found = scan_for_blocks(rd, pid, targets) if targets else None
    if found:
        return found, {
            "pool_va": hex(found - BLOCKS_OFFSET),
            "blocks_va": hex(found),
            "method": "corrected address scan",
            "slot_hits": hits,
            "metaclass_name": meta,
            "slide": hex(slide),
        }
    return blocks, {
        "pool_va": hex(pool),
        "blocks_va": hex(blocks),
        "method": "static (UNVALIDATED)",
        "slot_hits": hits,
        "metaclass_name": meta,
        "slide": hex(slide),
    }


def header_class_names(headers_dir):
    names = set()
    for f in Path(headers_dir).glob("*.hpp"):
        for m in re.finditer(
            r"\bclass\s+([A-Za-z_]\w*)\s*:", f.read_text(errors="replace")
        ):
            raw = m.group(1)
            names.add(raw)
            if raw and raw[0] in "AUFI" and len(raw) > 1 and raw[1].isupper():
                names.add(raw[1:])  # UClass FName drops the A/U prefix
    return names


def selftest():
    # Synthetic block: entry for "Class" at byte_off 0x20 (idx low = 0x10),
    # entry for "StateTreeComponent" wide-flag-clear layout per ToString.
    block = bytearray(0x100)

    def put(byte_off, s, wide=False):
        hdr = (len(s) << 6) | (1 if wide else 0)
        struct.pack_into("<H", block, byte_off, hdr)
        raw = s.encode("utf-16-le") if wide else s.encode("utf-8")
        block[byte_off + 2 : byte_off + 2 + len(raw)] = raw

    put(0x20, "Class")
    put(0x80, "StateTreeComponent")
    blob = bytearray(8 * 4)
    struct.pack_into("<Q", blob, 0, 0x100000)  # fake block0 ptr (patched below)

    def fake_read(addr, n):
        if addr == 0x200000:  # blocks array: [block0,0,0,0]
            return (
                bytes(blob[:n]).ljust(n, b"\0")[:n]
                if n <= len(blob)
                else bytes(blob) + b"\0" * (n - len(blob))
            )
        if 0x100000 <= addr < 0x100100:
            return bytes(block[addr - 0x100000 : addr - 0x100000 + n])
        raise OSError("oob")

    got1 = decode_entry(None, 0x200000, (0 << 16) | (0x20 // 2), _read=fake_read)
    got2 = decode_entry(None, 0x200000, (0 << 16) | (0x80 // 2), _read=fake_read)
    # Lane-B bug regression: naive byte_off (no *2) must NOT decode "Class"
    naive_entry = 0x100000 + 0x10
    naive_hdr = struct.unpack_from("<H", block, 0x10)[0]
    print(
        f"selftest: *2 decode -> {got1!r}, {got2!r}; naive hdr@0x10={naive_hdr:#x} (expect 0)"
    )
    assert got1 == "Class" and got2 == "StateTreeComponent", (got1, got2)
    assert naive_hdr == 0
    print("SELFTEST PASS: byte_off=2*(idx&0xFFFF), len=hdr>>6, wide=hdr&1")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pid", nargs="?", type=int)
    ap.add_argument("--validate", action="store_true")
    ap.add_argument("--census", action="store_true")
    ap.add_argument("--find", nargs="*", default=[])
    ap.add_argument("--headers-dir")
    ap.add_argument("--out")
    ap.add_argument("--selftest", action="store_true")
    args = ap.parse_args()
    if args.selftest:
        return selftest()
    if not args.pid:
        ap.error("pid required (or --selftest)")
    rd = sd.Reader(args.pid)
    slide = exe_slide(args.pid)
    print(f"exe slide vs preferred: {slide:#x}", file=sys.stderr)
    blocks, info = resolve_pool(rd, args.pid, slide)
    namer = Namer(rd, blocks)
    result = {"pid": args.pid, "pool": info}

    if args.validate or args.census or args.find:
        gu_base, gu_info = sd.pick_gu(rd, None)
        objs, item_size = sd.collect_objects(rd, gu_info)
        result["gu"] = {
            "base": hex(gu_base),
            "numobj": gu_info["numobj"],
            "item_size": hex(item_size),
        }
        print(
            f"GU numobj={gu_info['numobj']} objects_read={len(objs)}", file=sys.stderr
        )

        if args.find:
            want = set(args.find)
            found = []
            for o in objs:
                nm = namer.name_of_obj(o)
                if nm in want:
                    try:
                        cls = rd.u64(o + CLASS_PRIVATE_OFF)
                    except OSError:
                        cls = 0
                    found.append(
                        {
                            "addr": hex(o),
                            "name": nm,
                            "class_ptr": hex(cls),
                            "class_name": namer.name_of_obj(cls) if cls else None,
                        }
                    )
            result["find"] = {
                w: [f for f in found if f["name"] == w] for w in sorted(want)
            }
            for w in sorted(want):
                print(f"FIND {w!r}: {result['find'][w]}", file=sys.stderr)

        if args.census:
            counts = Counter()
            class_objs = []
            try:
                uclass_name = "Class"
                for o in objs:
                    try:
                        c = rd.u64(o + CLASS_PRIVATE_OFF)
                    except OSError:
                        continue
                    counts[c] += 1
            except Exception as e:  # noqa: BLE001
                print(f"census walk error: {e}", file=sys.stderr)
            named = {}
            for cls_ptr, n in counts.items():
                nm = namer.name_of_obj(cls_ptr)
                if nm:
                    named[nm] = named.get(nm, 0) + n
            # UClass instances: objects whose class is UClass itself
            uclass_ptr = None
            for o in objs:
                if namer.name_of_obj(o) == "Class":
                    # candidate UClass class obj: name Class; verify via self-class
                    try:
                        if rd.u64(o + CLASS_PRIVATE_OFF) == o:
                            uclass_ptr = o
                            break
                    except OSError:
                        pass
            live_class_names = sorted(
                {
                    nm
                    for nm in (
                        namer.name_of_obj(o)
                        for o in objs
                        if uclass_ptr and _class_of(rd, o) == uclass_ptr
                    )
                    if nm
                }
            )
            top = [
                {"class_ptr": hex(p), "name": namer.name_of_obj(p), "instances": n}
                for p, n in counts.most_common(40)
            ]
            result["census"] = {
                "total_objects": len(objs),
                "distinct_class_ptrs": len(counts),
                "distinct_named_classes_by_instances": len(named),
                "uclass_ptr": hex(uclass_ptr) if uclass_ptr else None,
                "live_uclass_names_count": len(live_class_names),
                "live_uclass_names_sample": live_class_names[:60],
                "top40": top,
            }
            if args.headers_dir:
                hdr_names = header_class_names(args.headers_dir)
                absent = sorted(set(live_class_names) - hdr_names)
                result["census"]["headers_dir"] = args.headers_dir
                result["census"]["header_names_count"] = len(hdr_names)
                result["census"]["live_classes_absent_from_headers"] = absent
                result["census"]["live_classes_absent_count"] = len(absent)
                print(
                    f"live UClasses={len(live_class_names)} header names={len(hdr_names)} absent={len(absent)} {absent[:20]}",
                    file=sys.stderr,
                )
            print(
                f"top classes: {[(t['name'], t['instances']) for t in top[:12]]}",
                file=sys.stderr,
            )

    if args.out:
        Path(args.out).write_text(json.dumps(result, indent=1, default=str))
        print(f"wrote {args.out}", file=sys.stderr)
    else:
        print(json.dumps(result, indent=1, default=str)[:4000])
    return 0


def _class_of(rd, o):
    try:
        return rd.u64(o + CLASS_PRIVATE_OFF)
    except OSError:
        return 0


if __name__ == "__main__":
    sys.exit(main())
