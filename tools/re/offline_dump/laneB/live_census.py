#!/usr/bin/env python3
"""Lane B cycle-3: live GUObjectArray census via process_vm_readv.

Reuses tools/re/st_dumper.py Reader/pick_gu/collect_objects. Resolves FName
strings by discovering the FNamePool through validation against known names
(StateTreeComponent / Class class objects), then censuses: total objects,
distinct classes, UClass instances, CDOs (Default__*), DataTable instances,
World instances, top-30 classes by instance count.

Usage: live_census.py <pid> <out.json>
"""

import json
import struct
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import st_dumper as sd  # noqa: E402


def _try_decode(rd, blocks_ptr, idx):
    blk = idx >> 16
    off = idx & 0xFFFF
    try:
        block0 = rd.u64(blocks_ptr + 8 * blk)
        if not block0:
            return None
        hdr = struct.unpack("<H", rd.read(block0 + off, 2))[0]
        ln = hdr >> 6
        wide = hdr & 1
        if ln == 0 or ln > 128:
            return None
        raw = rd.read(block0 + off + 2, ln * (2 if wide else 1))
        return (
            raw.decode("utf-16-le", "replace")
            if wide
            else raw.decode("utf-8", "replace")
        )
    except OSError:
        return None


def discover_fname_pool(rd, pid, known):
    """known: list of (object_addr, expected_name). For each, read its
    ComparisonIndex (FName @obj+0x18, u32). Scan exe-image rw mappings for a
    blocks-array base whose block0 decodes those indices to expected names."""
    targets = []
    for addr, exp in known:
        try:
            idx = rd.u32(addr + 0x18)
            targets.append((idx, exp))
        except OSError:
            return None, []

    maps = Path(f"/proc/{pid}/maps").read_text().splitlines()
    segs = []
    for line in maps:
        parts = line.split()
        if len(parts) < 6 or "TAT-Win64-Shipping.exe" not in parts[5]:
            continue
        perm = parts[1]
        if "w" not in perm:
            continue
        lo, hi = (int(x, 16) for x in parts[0].split("-"))
        if hi - lo > 64 * 1024 * 1024:
            continue
        segs.append((lo, hi))
    # .data/.bss = last rw segments; scan those first (engine globals live there)
    cands = []
    for lo, hi in reversed(segs):
        try:
            blob = rd.read(lo, hi - lo)
        except OSError:
            continue
        for off in range(0, len(blob) - 8, 8):
            (v,) = struct.unpack_from("<Q", blob, off)
            if 0x10000 < v < 0x0000800000000000:
                cands.append(v)
        if len(cands) > 200000:
            break

    def decode(blocks_ptr, idx):
        return _try_decode(rd, blocks_ptr, idx)

    # two-stage: cheap single-name filter first (StateTreeComponent idx),
    # only survivors pay the second validation.
    idx0, exp0 = targets[0]
    tried = 0
    for v in cands:
        tried += 1
        if tried > 400000:
            break
        for blocks_ptr in (v, v + 0x10, v + 0x18):
            if decode(blocks_ptr, idx0) != exp0:
                continue
            if all(decode(blocks_ptr, i) == e for i, e in targets):
                return blocks_ptr, targets
    return None, targets


class Namer:
    def __init__(self, rd, blocks_ptr):
        self.rd = rd
        self.blocks = blocks_ptr
        self.cache = {}

    def name_of(self, obj):
        if obj in self.cache:
            return self.cache[obj]
        out = None
        if self.blocks:
            try:
                idx = self.rd.u32(obj + 0x18)
                blk = idx >> 16
                off = idx & 0xFFFF
                block0 = self.rd.u64(self.blocks + 8 * blk)
                if block0:
                    hdr = struct.unpack("<H", self.rd.read(block0 + off, 2))[0]
                    ln = hdr >> 6
                    wide = hdr & 1
                    if 0 < ln <= 256:
                        raw = self.rd.read(block0 + off + 2, ln * (2 if wide else 1))
                        out = (
                            raw.decode("utf-16-le", "replace")
                            if wide
                            else raw.decode("utf-8", "replace")
                        )
            except OSError:
                out = None
        self.cache[obj] = out
        return out


def main():
    pid = int(sys.argv[1])
    out_path = Path(sys.argv[2])
    rd = sd.Reader(pid)
    gu_base, gu_info = sd.pick_gu(rd, None)
    print(f"GUObjectArray base={gu_base:#x} {gu_info}", file=sys.stderr)
    # known class objects: StateTreeComponent slot + its metaclass (UClass)
    st_cls = rd.u64(0x149673058)
    uclass_cls = rd.u64(st_cls + 0x10)
    blocks_ptr, _ = discover_fname_pool(
        rd, pid, [(st_cls, "StateTreeComponent"), (uclass_cls, "Class")]
    )
    print(
        f"FNamePool blocks array: {blocks_ptr:#x}"
        if blocks_ptr
        else "FNamePool: NOT FOUND (names unavailable)",
        file=sys.stderr,
    )
    namer = Namer(rd, blocks_ptr)
    objs, item_size = collect = sd.collect_objects(rd, gu_info)
    print(f"objects={len(objs)} item_size={item_size:#x}", file=sys.stderr)

    def class_of(o):
        try:
            return rd.u64(o + 0x10)
        except OSError:
            return 0

    counts = Counter()
    class_objs = []
    for o in objs:
        c = class_of(o)
        counts[c] += 1
        if c == uclass_cls:
            class_objs.append(o)

    top = []
    for cls_ptr, n in counts.most_common(30):
        top.append(
            {"class_ptr": hex(cls_ptr), "name": namer.name_of(cls_ptr), "instances": n}
        )

    # CDOs: UClass instances named Default__*
    cdos = []
    for o in class_objs:
        nm = namer.name_of(o)
        if nm and nm.startswith("Default__"):
            cdos.append(nm)
    # DataTables / Worlds: UClass instances with those names
    dt_names = [
        namer.name_of(o) for o in class_objs if namer.name_of(o) in ("DataTable",)
    ]
    world_cls_ptr = None
    for o in class_objs:
        if namer.name_of(o) == "World":
            world_cls_ptr = o
            break
    # instances whose class chain (SuperStruct +0x40) hits DataTable/UWorld classes
    dt_cls_ptr = next((o for o in class_objs if namer.name_of(o) == "DataTable"), None)

    def chain_has(cls, target):
        cur = cls
        for _ in range(16):
            if cur == target:
                return True
            if not cur:
                return False
            try:
                cur = rd.u64(cur + 0x40)
            except OSError:
                return False
        return False

    dt_instances = 0
    world_instances = 0
    if dt_cls_ptr:
        dt_instances = sum(n for c, n in counts.items() if chain_has(c, dt_cls_ptr))
    if world_cls_ptr:
        world_instances = sum(
            n for c, n in counts.items() if chain_has(c, world_cls_ptr)
        )

    result = {
        "pid": pid,
        "gu_base": hex(gu_base),
        "gu_info": gu_info,
        "fname_pool_blocks": hex(blocks_ptr) if blocks_ptr else None,
        "total_objects": len(objs),
        "item_size": hex(item_size),
        "distinct_classes": len(counts),
        "uclass_instances": len(class_objs),
        "cdo_count_named": len(cdos),
        "cdo_sample": sorted(cdos)[:40],
        "datatable_class_instances": dt_instances,
        "world_class_instances": world_instances,
        "top30_classes": top,
    }
    out_path.write_text(json.dumps(result, indent=1))
    print(
        json.dumps(
            {
                k: result[k]
                for k in (
                    "total_objects",
                    "distinct_classes",
                    "uclass_instances",
                    "cdo_count_named",
                    "datatable_class_instances",
                    "world_class_instances",
                )
            },
            indent=1,
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
