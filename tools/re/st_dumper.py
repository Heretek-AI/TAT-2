#!/usr/bin/env python3
"""StateTreeComponent live dumper (process_vm_readv, no ptrace pauses).

Polls GUObjectArray in the running TAT-Win64-Shipping.exe (Proton/Wine) and
records per-component StateTree execution fields on a wall-clock timeline:
  InstanceData(+0x160) -> storage -> ExecutionState(+0x10):
    TreeRunStatus EStateTreeRunStatus @+0x25, LastTickStatus @+0x24,
    RequestedStop @+0x26, CurrentPhase @+0x27, StateChangeCount @+0x2c,
    ActiveFrames.Num @+0x08 (TArray at ExecutionState+0x00)
Class filter: UObject.ClassPrivate (+0x10) == live UClass* read from the
registration slots 0x149673058 (UStateTreeComponent) / 0x149672fb0
(UStateTreeAIComponent) — read from the process at start, never hardcoded
object addresses.

GUObjectArray VA candidates derived offline from the UE4SS patternsleuth
AOB in UE4SS.dll (unique match @VA 0x14134f500 in the exe):
0x149180188 (lea_rdx), 0x149180198 (mov_eax MaxObjects field),
0x1494a2d90 (lea_rcx). The dumper validates FUObjectArray shape at runtime
and picks the sane base; override with --gu <VA>.

Usage:
  st_dumper.py <pid> [--enumerate-only] [--interval-ms 100]
                     [--duration-s 120] [--out series.jsonl] [--gu 0x...]
"""

import argparse
import ctypes
import json
import struct
import sys
import time
from pathlib import Path

libc = ctypes.CDLL("libc.so.6", use_errno=True)

GU_CANDIDATES = [
    0x1494A2DA0,
    0x149180188,
    0x149180198,
    0x1494A2D90,
]  # 0x1494a2da0 runtime-validated (score=12 shape + item0idx=0)
CLASS_SLOTS = {
    0x149673058: "StateTreeComponent",
    0x149672FB0: "StateTreeAIComponent",
    0x14967DF68: "TATSecurityTurret",  # ATATSecurityTurret (registrar FUN_144f10270)
    0x14967EB48: "TATAISense_Sight",  # UTATAISense_Sight (registrar FUN_144f0f9a0)
    0x14967E760: "TATAISense_Hearing",  # UTATAISense_Hearing (registrar FUN_144f16540)
}
# AActor.RootComponent +0x1C0; USceneComponent.RelativeLocation +0x130,
# ComponentVelocity +0x178 (FVector = 3 doubles); AController.Pawn +0x02F0.
# ATATVisionPerceptionDevice: _deviceState +0x378, _secondsUntilAlarmTriggers
# +0x37C, _swivelAngle +0x3E4; ATATSecurityTurret _fireRate +0x580.
# UTATAISense_Hearing: NoiseEvents TArray +0x78, SpeedOfSoundSq +0x88;
# FTATAINoiseEvent stride 0x40: NoiseLocation +0x08, Loudness +0x20,
# Instigator +0x28, Tag +0x30.
ITEM_SIZES = [0x10, 0x18]
CHUNK_SHIFT = 16
CHUNK_SIZE = 1 << CHUNK_SHIFT


class Reader:
    def __init__(self, pid):
        self.pid = pid

    def read(self, addr, n):
        # process_vm_readv(pid, local, liovcnt, remote, riovcnt, flags)
        lbuf = ctypes.create_string_buffer(n)
        l_iov = ctypes.c_void_p()
        r_iov = ctypes.c_void_p()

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
            err = ctypes.get_errno()
            raise OSError(err, f"process_vm_readv @{addr:#x} errno={err}")
        return lbuf.raw[:got]

    def u64(self, addr):
        return struct.unpack("<Q", self.read(addr, 8))[0]

    def u32(self, addr):
        return struct.unpack("<I", self.read(addr, 4))[0]

    def bytes_at(self, addr, n):
        return self.read(addr, n)


def try_gu(rd, base):
    """Return (score, info) for FUObjectArray shape at base, or (0,None)."""
    try:
        hdr = rd.read(base, 0x20)
    except OSError:
        return 0, None
    objects, _prealloc, maxobj, numobj, maxchunks, numchunks = struct.unpack(
        "<QQiiii", hdr[:0x20]
    )
    score = 0
    if 0 < numchunks <= 256:
        score += 2
    if 1000 < numobj < 4_000_000:
        score += 2
    if maxobj >= numobj > 0:
        score += 1
    if maxchunks >= numchunks > 0:
        score += 1
    if objects and objects < 0x0000800000000000 and objects > 0x10000:
        score += 1
    # sanity: first chunk pointer plausible heap
    if objects:
        try:
            c0 = rd.u64(objects)
            if 0x10000 < c0 < 0x0000800000000000:
                score += 2
        except OSError:
            pass
    return score, dict(
        objects=objects,
        maxobj=maxobj,
        numobj=numobj,
        maxchunks=maxchunks,
        numchunks=numchunks,
    )


def pick_gu(rd, override):
    cands = [override] if override else GU_CANDIDATES
    best = (0, None, None)
    for base in cands:
        score, info = try_gu(rd, base)
        print(f"GU candidate {base:#x}: score={score} {info}", file=sys.stderr)
        if score > best[0]:
            best = (score, base, info)
    if best[1] is None or best[0] < 5:
        raise SystemExit(f"no plausible GUObjectArray (best={best})")
    return best[1], best[2]


def collect_objects(rd, gu_info):
    objects = gu_info["objects"]
    numobj = gu_info["numobj"]
    # detect item size: probe index 100's InternalIndex @obj+0x0C
    chunk0 = rd.u64(objects)
    item_size = None
    for cand in ITEM_SIZES:
        try:
            item = rd.u64(chunk0 + 100 * cand)
            if item and 0x10000 < item < 0x0000800000000000:
                idx = rd.u32(item + 0x0C)
                if idx == 100:
                    item_size = cand
                    break
        except OSError:
            continue
    if item_size is None:
        raise SystemExit("FUObjectItem size probe failed (tried 0x10/0x18)")
    out = []
    # read chunk pointer table once
    nchunks = min(gu_info["numchunks"] + 1, 300)
    chunk_ptrs = []
    raw = rd.read(objects, 8 * nchunks)
    for i in range(nchunks):
        chunk_ptrs.append(struct.unpack_from("<Q", raw, i * 8)[0])
    for idx in range(numobj):
        chunk = chunk_ptrs[idx >> CHUNK_SHIFT]
        if not chunk:
            continue
        try:
            obj = rd.u64(chunk + (idx & 0xFFFF) * item_size)
        except OSError:
            continue
        if obj:
            out.append(obj)
    return out, item_size


def sane_execution(rd, storage):
    try:
        es = rd.read(storage + 0x10, 0x38)
    except OSError:
        return None
    act_ptr, act_num, act_max = struct.unpack_from("<Qii", es, 0)
    lasttick, runstatus, reqstop, phase = es[0x24], es[0x25], es[0x26], es[0x27]
    changes = struct.unpack_from("<H", es, 0x2C)[0]
    if not (0 <= act_num <= 512 and act_max >= act_num):
        return None
    if runstatus > 4 or lasttick > 4 or reqstop > 4 or phase > 7:
        return None
    return dict(
        frames=act_num,
        lasttick=lasttick,
        run=runstatus,
        reqstop=reqstop,
        phase=phase,
        changes=changes,
    )


def is_subclass(rd, cls, targets, cache):
    """Walk SuperStruct (+0x40) chain; cache cls -> matched label or None."""
    chain = []
    cur = cls
    for _ in range(12):
        if cur in cache:
            result = cache[cur]
            break
        if cur in targets:
            result = targets[cur]
            break
        if not cur:
            result = None
            break
        chain.append(cur)
        try:
            cur = rd.u64(cur + 0x40)
        except OSError:
            result = None
            break
    else:
        result = None
    for c in chain:
        cache[c] = result
    return result


def find_components(rd, objs, class_ptrs):
    cache = {}
    out = []
    for o in objs:
        try:
            cls = rd.u64(o + 0x10)
        except OSError:
            continue
        label = is_subclass(rd, cls, class_ptrs, cache)
        if label:
            out.append((o, label))
    return out


def actor_pos(rd, actor):
    """RootComponent RelativeLocation/ComponentVelocity as [x,y,z] lists."""
    try:
        root = rd.u64(actor + 0x1C0)
        if not root:
            return None, None
        loc = struct.unpack("<3d", rd.read(root + 0x130, 24))
        vel = struct.unpack("<3d", rd.read(root + 0x178, 24))
        return [round(v, 2) for v in loc], [round(v, 2) for v in vel]
    except OSError:
        return None, None


def owner_pos(rd, comp):
    """Component Outer (+0x20) is the owner; controllers reach the pawn via
    AController.Pawn (+0x02F0) when the direct root is null."""
    try:
        outer = rd.u64(comp + 0x20)
    except OSError:
        return None, None, None
    if not outer:
        return None, None, None
    loc, vel = actor_pos(rd, outer)
    if loc is None:
        try:
            pawn = rd.u64(outer + 0x2F0)
            if pawn:
                loc, vel = actor_pos(rd, pawn)
                return pawn, loc, vel
        except OSError:
            pass
    return outer, loc, vel


def read_turret(rd, obj):
    try:
        raw = rd.read(obj + 0x378, 0x210)
    except OSError:
        return None
    dev_state = raw[0x378 - 0x378]
    sec_until_alarm = struct.unpack_from("<f", raw, 0x37C - 0x378)[0]
    swivel = struct.unpack_from("<f", raw, 0x3E4 - 0x378)[0]
    fire_rate = struct.unpack_from("<f", raw, 0x580 - 0x378)[0]
    loc, vel = actor_pos(rd, obj)
    return dict(
        kind="turret",
        dev_state=dev_state,
        sec_until_alarm=round(sec_until_alarm, 3),
        swivel_angle=round(swivel, 3),
        fire_rate=round(fire_rate, 3),
        loc=loc,
        vel=vel,
    )


def read_hearing_sense(rd, obj):
    try:
        hdr = rd.read(obj + 0x78, 0x14)
        data_ptr, num, mx = struct.unpack_from("<Qii", hdr, 0)
        sos = struct.unpack_from("<f", rd.read(obj + 0x88, 4), 0)[0]
    except OSError:
        return None
    events = []
    if data_ptr and 0 < num <= 256:
        try:
            blob = rd.read(data_ptr, min(num, 8) * 0x40)
            for i in range(min(num, 8)):
                base = i * 0x40
                loc = struct.unpack_from("<3d", blob, base + 0x08)
                loud = struct.unpack_from("<f", blob, base + 0x20)[0]
                tag_idx = struct.unpack_from("<I", blob, base + 0x30)[0]
                events.append(
                    dict(
                        loc=[round(v, 1) for v in loc],
                        loudness=round(loud, 4),
                        tag_idx=tag_idx,
                    )
                )
        except OSError:
            pass
    return dict(
        kind="hearing_sense",
        queue_num=num,
        queue_max=mx,
        speed_of_sound_sq=round(sos, 3),
        events=events,
    )


def read_component(rd, obj):
    """Return execution-state dict or None. Tries InstanceData layouts."""
    try:
        inst = rd.u64(obj + 0x160)
    except OSError:
        return None
    if not inst:
        return None
    # Candidate A: InstanceData holds storage ptr directly (or shared-ptr object ptr).
    got = sane_execution(rd, inst)
    if got:
        got["via"] = "direct"
        return got
    # Candidate B: TSharedPtr: {Ptr, ControlBlock*} — storage is Ptr already
    # tried; try control-block deref storage at +0x00 of ctrl block? UE
    # TSharedPtr control block embeds object at offset 0x10 usually — try it.
    try:
        ctrl = rd.u64(obj + 0x168)
        if ctrl:
            got = sane_execution(rd, ctrl + 0x10)
            if got:
                got["via"] = "ctrl+0x10"
                return got
    except OSError:
        pass
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pid", type=int)
    ap.add_argument("--enumerate-only", action="store_true")
    ap.add_argument("--interval-ms", type=int, default=100)
    ap.add_argument("--duration-s", type=float, default=120.0)
    ap.add_argument("--out", type=Path, default=Path("st_series.jsonl"))
    ap.add_argument("--gu", type=lambda s: int(s, 0), default=None)
    args = ap.parse_args()

    rd = Reader(args.pid)
    gu_base, gu_info = pick_gu(rd, args.gu)
    print(f"GUObjectArray base={gu_base:#x} {gu_info}", file=sys.stderr)
    class_ptrs = {}
    for slot, label in CLASS_SLOTS.items():
        try:
            class_ptrs[rd.u64(slot)] = label
        except OSError as e:
            print(f"class slot {slot:#x} unreadable: {e}", file=sys.stderr)
    print(
        f"class ptrs: {{ {', '.join(f'{k:#x}={v}' for k, v in class_ptrs.items())} }}",
        file=sys.stderr,
    )

    objs, item_size = collect_objects(rd, gu_info)
    print(f"objects={len(objs)} item_size={item_size:#x}", file=sys.stderr)
    comps = find_components(rd, objs, class_ptrs)
    print(f"StateTreeComponents found: {len(comps)}", file=sys.stderr)
    for o, label in comps[:20]:
        st = read_component(rd, o)
        print(f"  {label} @{o:#x} state={st}", file=sys.stderr)

    if args.enumerate_only:
        return 0

    out = args.out.open("w")
    t0 = time.time()
    end = t0 + args.duration_s
    seq = 0
    last_enum = time.time()
    while time.time() < end:
        # components spawn/despawn with worlds — re-enumerate every 5s
        if time.time() - last_enum > 5.0:
            last_enum = time.time()
            try:
                gu_info2 = try_gu(rd, gu_base)[1] or gu_info
                objs2, _ = collect_objects(rd, gu_info2)
                comps = find_components(rd, objs2, class_ptrs)
                print(
                    f"[t={time.time() - t0:.1f}s] re-enumerated: {len(comps)} components",
                    file=sys.stderr,
                )
            except Exception as e:  # keep polling with the old list
                print(f"re-enumerate failed: {e}", file=sys.stderr)
        for o, label in comps:
            if label.startswith("TATSecurityTurret"):
                st = read_turret(rd, o)
            elif label.startswith("TATAISense_Hearing"):
                st = read_hearing_sense(rd, o)
            elif label.startswith("TATAISense_Sight"):
                st = {"kind": "sight_sense"}
            else:
                st = read_component(rd, o)
                if st is not None:
                    _owner, _loc, _vel = owner_pos(rd, o)
                    st["loc"] = _loc
                    st["vel"] = _vel
            if st is None:
                # Keep raw InstanceData qwords so a layout miss is still
                # digestable offline (only emit when storage ptr non-zero).
                try:
                    inst0 = rd.u64(o + 0x160)
                    inst1 = rd.u64(o + 0x168)
                except OSError:
                    continue
                if inst0 or inst1:
                    rec = {
                        "t": round(time.time() - t0, 3),
                        "seq": seq,
                        "obj": hex(o),
                        "cls": label,
                        "raw": True,
                        "inst160": hex(inst0),
                        "inst168": hex(inst1),
                    }
                    out.write(json.dumps(rec) + "\n")
                    out.flush()
                    seq += 1
                continue
            rec = {
                "t": round(time.time() - t0, 3),
                "seq": seq,
                "obj": hex(o),
                "cls": label,
                **st,
            }
            out.write(json.dumps(rec) + "\n")
            out.flush()
            seq += 1
        time.sleep(args.interval_ms / 1000.0)
    out.close()
    print(f"wrote {seq} records to {args.out}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
