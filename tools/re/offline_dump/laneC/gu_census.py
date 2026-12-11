#!/usr/bin/env python3
"""GUObjectArray census walk for Lane C cycle3 (read-only, process_vm_readv).

Enumerates every UObject in GUObjectArray, groups by ClassPrivate, counts
instances per class, and dumps CDO instances (Name == Default__<Class> as
readable from FName pool is NOT available without name-pool walk — instead
we identify CDOs structurally: objects whose Outer is a UClass and whose
InternalIndex... no. Conservative approach used here:

- For each live class object (UClass instances in the array, i.e. objects
  whose own ClassPrivate chain reaches UClass), record its address.
- For every UObject, record (class_addr, outer_addr).
- A CDO is an object whose Outer == its own class (Default__ pattern in UE:
  CDO's Outer is the UClass itself). Count those per class.
- For targeted classes (player/guard/turret/hearing senses/loot) emit raw
  double/float probe reads at CXXHeaderDump offsets so the matrix can
  compare live numeric constants to static JSON without FName decoding.

FName decoding: UObject +0x18 holds FName {ComparisonIndex i32, Number i32}.
Name-pool base was not validated offline (UE4SS log gives GNatives but no
GNamePool VA); class NAMES in live memory are therefore reported as
'Class@0x...' addresses, matched to CXXHeaderDump by the 5 statically-known
registration slots + CDO-structural heuristics. The dumper fails closed on
implausible GU shape (same validation as st_dumper).

Usage: gu_census.py <pid> [--out census.json]
"""

import argparse
import ctypes
import json
import struct
import sys

libc = ctypes.CDLL("libc.so.6", use_errno=True)
GU_BASE = 0x1494A2DA0
CLASS_SLOTS = {
    0x149673058: "StateTreeComponent",
    0x149672FB0: "StateTreeAIComponent",
    0x14967DF68: "TATSecurityTurret",
    0x14967EB48: "TATAISense_Sight",
    0x14967E760: "TATAISense_Hearing",
}
# CXXHeaderDump offsets (TAT.hpp PIOS): ATATSecurityTurret._fireRate +0x580,
# UTATAISense_Hearing.SpeedOfSoundSq +0x88.
# Keys MUST match CLASS_SLOTS labels. Cycle3 run1 bug: 'ATATSecurityTurret'
# never matched slot label 'TATSecurityTurret' -> empty probes; live values
# were recovered from the st_dumper poll turret/hearing rows instead.
PROBES = {
    "TATSecurityTurret": [
        (0x580, "<f", "_fireRate"),
        (0x584, "<f", "_targetDistanceUncertainty"),
        (0x588, "<f", "_targetLeadingAmount"),
    ],
    "TATAISense_Hearing": [(0x88, "<f", "SpeedOfSoundSq")],
}


class Reader:
    def __init__(self, pid):
        self.pid = pid

    def read(self, addr, n):
        lbuf = ctypes.create_string_buffer(n)

        class IOV(ctypes.Structure):
            _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

        li = IOV(ctypes.addressof(lbuf), n)
        ri = IOV(addr, n)
        got = libc.process_vm_readv(
            ctypes.c_int(self.pid),
            ctypes.byref(li),
            ctypes.c_size_t(1),
            ctypes.byref(ri),
            ctypes.c_size_t(1),
            ctypes.c_ulong(0),
        )
        if got < 0:
            raise OSError(
                ctypes.get_errno(), f"read @{addr:#x} errno={ctypes.get_errno()}"
            )
        return lbuf.raw[:got]

    def u64(self, a):
        return struct.unpack("<Q", self.read(a, 8))[0]

    def u32(self, a):
        return struct.unpack("<I", self.read(a, 4))[0]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("pid", type=int)
    ap.add_argument("--out", default="census.json")
    args = ap.parse_args()
    rd = Reader(args.pid)
    hdr = rd.read(GU_BASE, 0x20)
    objects, _pre, maxobj, numobj, maxchunks, numchunks = struct.unpack("<QQiiii", hdr)
    print(
        f"GU numobj={numobj} numchunks={numchunks} objects={objects:#x}",
        file=sys.stderr,
    )
    if not (1000 < numobj < 4_000_000 and 0 < numchunks <= 256):
        raise SystemExit(f"implausible GU shape numobj={numobj} numchunks={numchunks}")
    # item size probe (idx 100 InternalIndex @+0x0C == 100)
    chunk0 = rd.u64(objects)
    item_size = None
    for cand in (0x18, 0x10):
        try:
            item = rd.u64(chunk0 + 100 * cand)
            if item and 0x10000 < item < 0x800000000000 and rd.u32(item + 0x0C) == 100:
                item_size = cand
                break
        except OSError:
            continue
    if item_size is None:
        raise SystemExit("item-size probe failed")
    nchunks = min(numchunks + 1, 300)
    raw = rd.read(objects, 8 * nchunks)
    chunk_ptrs = [struct.unpack_from("<Q", raw, i * 8)[0] for i in range(nchunks)]
    # known class ptrs from registration slots
    slot_ptrs = {}
    for slot, label in CLASS_SLOTS.items():
        try:
            slot_ptrs[rd.u64(slot)] = label
        except OSError:
            pass
    # superclass chain cache (SuperStruct +0x40 in UClass header per st_dumper)
    super_cache = {}

    def super_of(cls):
        if cls in super_cache:
            return super_cache[cls]
        try:
            s = rd.u64(cls + 0x40)
        except OSError:
            s = 0
        super_cache[cls] = s
        return s

    def is_uclass_instance(obj, cls):
        # object is a UClass if its class chain reaches the UClass-of-UClass:
        # conservative proxy: class's super chain hits a known slot class or
        # terminates at 0 within 12 hops AND obj appears as some object's ClassPrivate.
        cur = cls
        for _ in range(12):
            if cur in slot_ptrs:
                return slot_ptrs[cur]
            if not cur:
                return None
            cur = super_of(cur)
        return None

    per_class = {}  # class_addr -> {"count":n, "cdo":n, "sample":[addrs]}
    class_addrs_seen = set()
    probes = {k: [] for k in PROBES}
    fname_samples = []  # (obj, class_addr, ComparisonIndex, Number) for offline name-pool retry
    total = 0
    for idx in range(numobj):
        chunk = chunk_ptrs[idx >> 16] if (idx >> 16) < len(chunk_ptrs) else 0
        if not chunk:
            continue
        try:
            obj = rd.u64(chunk + (idx & 0xFFFF) * item_size)
        except OSError:
            continue
        if not obj:
            continue
        total += 1
        try:
            cls = rd.u64(obj + 0x10)
            outer = rd.u64(obj + 0x20)
        except OSError:
            continue
        if not cls:
            continue
        class_addrs_seen.add(cls)
        ent = per_class.setdefault(
            cls, {"count": 0, "cdo_count": 0, "cdos": [], "sample": []}
        )
        ent["count"] += 1
        if len(ent["sample"]) < 3:
            ent["sample"].append(hex(obj))
        # CDO heuristic: Outer == own ClassPrivate (Default__<Class> Outer is its UClass)
        if outer == cls:
            ent["cdo_count"] += 1
            if len(ent["cdos"]) < 3:
                ent["cdos"].append(hex(obj))
        if len(fname_samples) < 5 and cls in slot_ptrs:
            try:
                ci, num = struct.unpack("<ii", rd.read(obj + 0x18, 8))
                fname_samples.append(
                    {
                        "obj": hex(obj),
                        "cls_label": slot_ptrs[cls],
                        "cmp_idx": ci,
                        "number": num,
                    }
                )
            except OSError:
                pass
        # numeric probes for statically-known classes (exact class or subclass at depth<=3)
        cur, depth = cls, 0
        while cur and depth <= 3:
            lbl = slot_ptrs.get(cur)
            if lbl:
                if lbl in probes and len(probes[lbl]) < 8:
                    vals = {}
                    for off, fmt, nm in PROBES[lbl]:
                        try:
                            vals[nm] = struct.unpack_from(fmt, rd.read(obj + off, 4))[0]
                        except OSError:
                            vals[nm] = None
                    probes[lbl].append({"obj": hex(obj), "vals": vals})
                break
            cur = super_of(cur)
            depth += 1
    # class-of-class identification: classes whose instances include UClass objects.
    # UClass's own class addr = ClassPrivate of any class object; find by looking for
    # objects that appear BOTH as an instance class AND receive instances.
    out = {
        "pid": args.pid,
        "gu_numobj": numobj,
        "gu_numchunks": numchunks,
        "item_size": hex(item_size),
        "total_objects_read": total,
        "distinct_classes": len(per_class),
        "slot_classes": {hex(k): v for k, v in slot_ptrs.items()},
        "per_class_top": sorted(
            (
                {
                    "class": hex(c),
                    "label": slot_ptrs.get(c) or is_uclass_instance(0, c),
                    "count": v["count"],
                    "cdo_count": v["cdo_count"],
                    "cdos": v["cdos"],
                    "sample": v["sample"],
                }
                for c, v in per_class.items()
            ),
            key=lambda r: -r["count"],
        )[:200],
        "probes": probes,
        "fname_samples": fname_samples,
        # super chain for the 5 known classes (for matrix superclass checks)
        "known_super_chains": {},
    }
    for addr, lbl in slot_ptrs.items():
        chain, cur = [], addr
        for _ in range(8):
            chain.append(hex(cur))
            cur = super_of(cur)
            if not cur:
                break
        out["known_super_chains"][lbl] = chain
    with open(args.out, "w") as f:
        json.dump(out, f, indent=1)
    print(
        f"wrote {args.out}: total={total} distinct_classes={len(per_class)}",
        file=sys.stderr,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
