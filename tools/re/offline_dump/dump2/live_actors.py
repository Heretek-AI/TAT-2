#!/usr/bin/env python3
"""dump2: live named actor/component census + player teleport (process_vm_readv
read-only census; teleport is an EXPERIMENTAL raw-memory write, opt-in).

Why this exists: Lane F proved FNamePool VA 0x1493bf640 + unattended mission
entry, but its census is class-pointer counts only — no per-actor transforms.
This tool walks GUObjectArray, names every object via fname_resolver, and for
every object whose class chain reaches AActor emits {name, class, outer,
root_component, rel_loc, rel_rot, rel_scale, vel}. It can also snapshot the
player pawn position before/after a proposed teleport and (only with
--teleport-write) write RelativeLocation on the pawn's RootComponent.

Offsets — all proven in-tree, never guessed:
  UObjectBase: ClassPrivate +0x10, NamePrivate +0x18, OuterPrivate +0x20
    (tools/ue4ss/output/UE4SS.log MEMBER OFFSETS, quoted in fname_resolver.py)
  AActor.RootComponent: +0x1C0 in CXXHeaderDump Engine.hpp:9043 (size 0x8);
    UE4SS log says 0x1B8 — the two disagree by 8. st_dumper.actor_pos uses
    0x1C0 and produced sane mission locs in Lane F (F9 series locs), so 0x1C0
    is primary; --root-off overrides. Sanity-probed per run: a candidate root
    offset is accepted only if the pointer looks like a SceneComponent
    (class name ends with 'Component' or is a known scene class) AND its
    RelativeLocation is finite and |v| < 1e7. Both offsets are tried; the
    winning offset + rejected counts are recorded in the output JSON.
  USceneComponent: RelativeLocation +0x130, RelativeRotation +0x148,
    RelativeScale3D +0x160, ComponentVelocity +0x178 (Engine.hpp:23044-23047).
  APlayerController.AcknowledgedPawn: proven at runtime or not at all —
    this tool tries offsets by scanning the controller object for a pointer
    whose class chain reaches Pawn/Character AND whose RootComponent loc is
    sane; the found offset is recorded. Fallbacks (0x2F0 AController.Pawn per
    st_dumper comment) are tried first.

Teleport write honesty: writing RelativeLocation does NOT run the engine's
teleport machinery (no physics sweep, no overlap update, no encapsulation
fix). It is recorded as EXPERIMENTAL-RAW-WRITE. Success criterion is
empirical: after the write, re-read the loc; then drive keys and re-read.
If the pawn snaps back (movement component re-derives from velocity/ground),
that is recorded as the result — never silently claimed as a working teleport.

Usage:
  live_actors.py <pid> --out actors.json [--only-classes A,B] [--limit-types]
  live_actors.py <pid> --player-pos            # print pawn loc/rot + offsets used
  live_actors.py <pid> --teleport-write X,Y,Z  # EXPERIMENTAL: write + verify
Read-only by default. --teleport-write requires --yes-i-mean-it.
"""

import argparse
import json
import math
import struct
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "laneF"))
import st_dumper as sd  # noqa: E402
import fname_resolver as fr  # noqa: E402

CLASS_OFF = 0x10
ROOT_OFF_CANDIDATES = [0x1C0, 0x1B8]  # CXX header vs UE4SS log (see docstring)
SCENE_LOC = 0x130
SCENE_ROT = 0x148
SCENE_SCALE = 0x160
SCENE_VEL = 0x178
PAWN_OFF_CANDIDATES = [0x2F0, 0x2E8, 0x300, 0x308, 0x318, 0x2F8]
ACTOR_CLASS_NAMES = {"Actor", "Pawn", "Character"}


def collect_objects_fast(rd, gu_info):
    """Bulk GU walk: same semantics as st_dumper.collect_objects (item-size
    probe at idx100, chunk shift 16) but reads each 64k-item chunk in ONE
    process_vm_readv instead of 64k single reads. Proven-equivalent output
    shape; used by all dump2 paths (teleport probes must fit 300s runs)."""
    objects = gu_info["objects"]
    numobj = gu_info["numobj"]
    chunk0 = rd.u64(objects)
    item_size = None
    for cand in sd.ITEM_SIZES:
        try:
            item = rd.u64(chunk0 + 100 * cand)
            if item and 0x10000 < item < 0x0000800000000000:
                if rd.u32(item + 0x0C) == 100:
                    item_size = cand
                    break
        except OSError:
            continue
    if item_size is None:
        raise SystemExit("FUObjectItem size probe failed (tried 0x10/0x18)")
    nchunks = min(gu_info["numchunks"] + 1, 300)
    raw = rd.read(objects, 8 * nchunks)
    chunk_ptrs = [struct.unpack_from("<Q", raw, i * 8)[0] for i in range(nchunks)]
    out = []
    for ci, chunk in enumerate(chunk_ptrs):
        if not chunk:
            continue
        lo = ci * sd.CHUNK_SIZE
        hi = min(lo + sd.CHUNK_SIZE, numobj)
        if hi <= lo:
            break
        try:
            blob = rd.read(chunk, (hi - lo) * item_size)
        except OSError:
            continue
        for k in range(hi - lo):
            (obj,) = struct.unpack_from("<Q", blob, k * item_size)
            if obj:
                out.append(obj)
    return out


def sane_vec(v):
    return all(math.isfinite(x) and abs(x) < 1e7 for x in v)


def read_vec3(rd, addr):
    return list(struct.unpack("<3d", rd.read(addr, 24)))


def comp_loc(rd, comp):
    try:
        return read_vec3(rd, comp + SCENE_LOC)
    except OSError:
        return None


def w2n(pt):
    """UE world -> Recast nav coords used by tat2 nav dumps: (x, z, -y)."""
    return (pt[0], pt[2], -pt[1])


def n2w(pt):
    """Recast nav coords -> UE world: (x, -z, y)."""
    return (pt[0], -pt[2], pt[1])


def nav_load(path):
    """TAT2NAV1 reader: magic/ver/nverts/npolys/nlinks, verts i32x3, polys u8+u16,
    areas u8, links (a i32x3, b i32x3, r u16, h u16, bi u8, flags u8, rec u16)."""
    import struct as _s

    b = Path(path).read_bytes()
    if b[:8] != b"TAT2NAV1":
        raise SystemExit(f"nav: bad magic in {path}")
    off = 8
    _ver, nv, npoly, nlink = _s.unpack_from("<IIII", b, off)
    off += 16
    verts = [_s.unpack_from("<iii", b, off + 12 * i) for i in range(nv)]
    off += 12 * nv
    polys = []
    for _ in range(npoly):
        n = b[off]
        off += 1
        polys.append([_s.unpack_from("<H", b, off + 2 * k)[0] for k in range(n)])
        off += 2 * n
    areas = list(b[off : off + npoly])
    off += npoly
    links = []
    for _ in range(nlink):
        ax, ay, az, bx, by, bz, r, h, bi, fl, rec = _s.unpack_from(
            "<iiiiiiHHBBH", b, off
        )
        # <iiiiiiHHBBH is 32 bytes (parse_nav.write_bin); a 30-byte stride
        # corrupted every link after the first (RE-2 wedge root cause).
        off += 32
        links.append(
            {
                "a": (ax, ay, az),
                "b": (bx, by, bz),
                "r": r,
                "h": h,
                "bi": bool(bi),
                "flags": fl,
                "records": rec,
            }
        )
    return {"verts": verts, "polys": polys, "areas": areas, "links": links}


def nav_adjacency(mesh):
    import math as _m

    polys, verts = mesh["polys"], mesh["verts"]
    edge_map = {}
    for pi, poly in enumerate(polys):
        for k in range(len(poly)):
            a, b = poly[k], poly[(k + 1) % len(poly)]
            edge_map.setdefault(frozenset((a, b)), []).append(pi)
    adj = [set() for _ in polys]
    for _edge, owners in edge_map.items():
        for i in range(len(owners)):
            for j in range(i + 1, len(owners)):
                adj[owners[i]].add(owners[j])
                adj[owners[j]].add(owners[i])
    cent = []
    for poly in polys:
        xs = [verts[i] for i in poly]
        cent.append(tuple(sum(c[axis] for c in xs) / len(xs) for axis in range(3)))
    # Wire the authored off-mesh links (parse_nav link_census -> .nav.bin):
    # each endpoint attaches to its nearest poly (dz<=4000 guard mirrors the
    # servo-nav target selection). Without these the extracted mesh reads
    # 765 components / largest 1302 polys and A* cannot cross door cuts or
    # window/ladder jumps the game itself routes over (RE-2 wedge root
    # cause; measured 718 components / largest 2771 with them).
    for lk in mesh.get("links") or []:
        ends = []
        for pt in (lk["a"], lk["b"]):
            best, bd = None, None
            for i, c in enumerate(cent):
                if abs(c[2] - pt[2]) > 4000.0:
                    continue
                d = _m.dist(c, pt)
                if bd is None or d < bd:
                    best, bd = i, d
            ends.append(best)
        if ends[0] is not None and ends[1] is not None and ends[0] != ends[1]:
            # One-way authored links keep direction (parse_nav census);
            # a bidirectional link connects both ways.
            adj[ends[0]].add(ends[1])
            if lk.get("bi"):
                adj[ends[1]].add(ends[0])
    return adj, cent


def nav_nearest_poly(cent, pt, max_dz=400.0):
    import math as _m

    best, bd = None, None
    for i, c in enumerate(cent):
        if abs(c[2] - pt[2]) > max_dz:
            continue
        d = _m.dist(c, pt)
        if bd is None or d < bd:
            best, bd = i, d
    return best, bd


def nav_astar(adj, cent, start, goal):
    import heapq as _h
    import math as _m

    if start is None or goal is None:
        return []
    openq = [(0.0, start)]
    g = {start: 0.0}
    prev = {}
    while openq:
        _f, cur = _h.heappop(openq)
        if cur == goal:
            path = [cur]
            while cur in prev:
                cur = prev[cur]
                path.append(cur)
            return list(reversed(path))
        for nb in adj[cur]:
            ng = g[cur] + _m.dist(cent[cur], cent[nb])
            if ng < g.get(nb, 1e18):
                g[nb] = ng
                prev[nb] = cur
                _h.heappush(openq, (ng + _m.dist(cent[nb], cent[goal]), nb))
    return []


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("pid", type=int)
    ap.add_argument("--out")
    ap.add_argument("--only-classes", default="", help="comma list of substrings")
    ap.add_argument("--max-actors", type=int, default=20000)
    ap.add_argument("--player-pos", action="store_true")
    ap.add_argument("--teleport-write", default="", metavar="X,Y,Z")
    ap.add_argument(
        "--teleport-nearest",
        default="",
        metavar="SUBSTR",
        help="teleport to nearest placed actor whose class contains SUBSTR",
    )
    ap.add_argument(
        "--teleport-zoff",
        type=float,
        default=90.0,
        help="Z offset above target root (cm); capsule half-height ~91",
    )
    ap.add_argument(
        "--ftue-poke",
        type=int,
        default=None,
        metavar="STATE",
        help="EXPERIMENTAL: write ETATSavedFtueState byte into the live "
        "TATSaveGame (UTATSaveGame+0x160, proven struct offsets); "
        "requires --yes-i-mean-it",
    )
    ap.add_argument(
        "--find-save",
        action="store_true",
        help="print TATSaveGame addr + current FtueState byte",
    )
    ap.add_argument(
        "--find-ufunction",
        default="",
        metavar="NAME",
        help="locate a live UFunction object by name and print offsets",
    )
    ap.add_argument(
        "--fname-bytes",
        default="",
        metavar="STRING",
        help="byte-search FName pool blocks for STRING; returns comp index",
    )
    ap.add_argument(
        "--mapnode-map",
        action="store_true",
        help="locate the TSoftObjectPtr<UWorld> map path inside live BP_MapNode objects",
    )
    ap.add_argument(
        "--read-fname-obj",
        default="",
        metavar="HEXADDR",
        help="dump an FName-bearing object's first 64 bytes (descriptor layout study)",
    )
    ap.add_argument(
        "--find-fname",
        default="",
        metavar="STRING",
        help="scan the FName pool for STRING and return its comp index",
    )
    ap.add_argument(
        "--find-object",
        default="",
        metavar="CLASSNAME",
        help="list live instances whose class name equals CLASSNAME",
    )
    ap.add_argument(
        "--list-ufunctions",
        default="",
        metavar="SUBSTR",
        help="list live UFunction objects whose name contains SUBSTR",
    )
    ap.add_argument(
        "--find-contracts",
        action="store_true",
        help="list saved contracts (tag, state) from TATSaveGame",
    )
    ap.add_argument(
        "--contract-poke",
        default="",
        metavar="TAG",
        help="set a saved contract's state (needs --contract-state)",
    )
    ap.add_argument(
        "--contract-state",
        type=int,
        default=None,
        help="ETATContractState value: 0 Unstarted .. 4 Complete",
    )
    ap.add_argument(
        "--set-active",
        action="store_true",
        help="also write the tag into LastActiveContract",
    )
    ap.add_argument(
        "--goto-actor",
        default="",
        metavar="SUBSTR",
        help="teleport to a stand-off point facing the nearest actor "
        "whose class contains SUBSTR (writes loc+rot; experimental)",
    )
    ap.add_argument(
        "--goto-dist",
        type=float,
        default=120.0,
        help="horizontal stand-off distance (cm) for --goto-actor",
    )
    ap.add_argument(
        "--goto-pitch",
        type=float,
        default=-35.0,
        help="pitch (deg) to write; negative looks down",
    )
    ap.add_argument(
        "--goto-keepz",
        action="store_true",
        help="keep the pawn's current Z when teleporting (avoid floor clip)",
    )
    ap.add_argument(
        "--goto-citymap",
        action="store_true",
        help="stand at the live BP_CityMap tabletop component and aim at it",
    )
    ap.add_argument(
        "--aim-zoff",
        type=float,
        default=0.0,
        help="aim this many cm above the target root (building body)",
    )
    ap.add_argument(
        "--aim-at",
        default="",
        metavar="SUBSTR",
        help="write only ControlRotation to face the nearest placed actor "
        "whose class contains SUBSTR; prints distance + bearing",
    )
    ap.add_argument(
        "--servo-nav",
        default="",
        metavar="SUBSTR",
        help="navmesh A* waypoint walk to the nearest actor whose class "
        "contains SUBSTR (requires --nav-file)",
    )
    ap.add_argument(
        "--nav-file",
        default="",
        metavar="FILE",
        help="TAT2NAV1 .nav.bin (game/data/generated/nav/<map>.nav.bin)",
    )
    ap.add_argument(
        "--nav-edges",
        default="",
        metavar="FILE",
        help="nav_tlinks.py output: extra cross-tile poly edges",
    )
    ap.add_argument(
        "--servo",
        default="",
        metavar="SUBSTR",
        help="closed-loop walk-to-target in ONE process (resolve once, "
        "then xdotool W holds; stops within --servo-stop cm)",
    )
    ap.add_argument("--servo-iters", type=int, default=12)
    ap.add_argument("--servo-hold", type=float, default=1.0)
    ap.add_argument("--servo-stop", type=float, default=150.0)
    ap.add_argument(
        "--servo-strafe",
        action="store_true",
        help="strafe after two iterations without >=50 cm progress",
    )
    ap.add_argument(
        "--cache",
        default="",
        metavar="FILE",
        help="session cache for the pawn/controller (aim-at only): "
        "reuse a previous resolve when the pid matches",
    )
    ap.add_argument("--yes-i-mean-it", action="store_true")
    ap.add_argument("--root-off", type=lambda s: int(s, 0), default=None)
    args = ap.parse_args()

    rd = sd.Reader(args.pid)
    slide = fr.exe_slide(args.pid)
    blocks, info = fr.resolve_pool(rd, args.pid, slide)
    namer = fr.Namer(rd, blocks)
    gu_base, gu_info = sd.pick_gu(rd, None)
    objs = collect_objects_fast(rd, gu_info)
    print(
        f"GU numobj={gu_info['numobj']} objects={len(objs)} pool={info['pool_va']} (fast-collect)",
        file=sys.stderr,
    )

    # FAST naming (dump2 opt): metaclass ptr = ClassPrivate of the
    # StateTreeComponent UClass read from its registration slot (proven in
    # st_dumper.CLASS_SLOTS / fname_resolver). UClass instances are exactly
    # the objects whose ClassPrivate == metaclass (~6.3k) — name only those,
    # never all ~146k objects. Fallback: legacy all-object scan.
    name_to_ptr = {}
    try:
        _stc_cls = rd.u64(fr.adj(0x149673058, slide))
        _meta = rd.u64(_stc_cls + CLASS_OFF)
        for o in objs:
            try:
                if rd.u64(o + CLASS_OFF) == _meta:
                    nm = namer.name_of_obj(o)
                    if nm:
                        name_to_ptr[nm] = o
            except OSError:
                continue
        print(
            f"fast-naming: metaclass={_meta:#x} named={len(name_to_ptr)}",
            file=sys.stderr,
        )
    except OSError as e:
        print(f"fast-naming failed ({e}); legacy scan", file=sys.stderr)
        name_to_ptr = {}
    if not name_to_ptr:
        for o in objs:
            nm = namer.name_of_obj(o)
            if nm and namer.name_of_obj(rd.u64(o + CLASS_OFF)) == "Class":
                if rd.u64(o + CLASS_OFF) == o:
                    name_to_ptr[nm] = o
    print(f"named UClasses: {len(name_to_ptr)}", file=sys.stderr)
    for probe in (
        "Actor",
        "Pawn",
        "Character",
        "PlayerController",
        "Controller",
        "SceneComponent",
        "StaticMeshComponent",
        "StateTreeComponent",
    ):
        print(f"  class {probe!r}: {name_to_ptr.get(probe)}", file=sys.stderr)

    cache = {}

    def chain_names(cls):
        """Class name chain via SuperStruct +0x40 (UE4SS log proven offset)."""
        if cls in cache:
            return cache[cls]
        names, cur, seen = [], cls, set()
        for _ in range(16):
            if not cur or cur in seen:
                break
            seen.add(cur)
            nm = namer.name_of_obj(cur)
            if nm:
                names.append(nm)
            try:
                cur = rd.u64(cur + 0x40)
            except OSError:
                break
        cache[cls] = names
        return names

    def is_actor(cls):
        return any(n in ACTOR_CLASS_NAMES for n in chain_names(cls))

    def root_and_loc(actor, root_off):
        try:
            root = rd.u64(actor + root_off)
        except OSError:
            return None, None
        if not root or root < 0x10000 or root > 0x800000000000:
            return None, None
        loc = comp_loc(rd, root)
        if loc is None or not sane_vec(loc):
            return None, None
        return root, loc

    # Probe root offset: prefer CXX 0x1C0; accept UE4SS 0x1B8 only if 0x1C0 fails.
    root_off = args.root_off
    probe_counts = {}
    if root_off is None:
        sample = []
        for o in objs:
            try:
                if is_actor(rd.u64(o + CLASS_OFF)):
                    sample.append(o)
            except OSError:
                continue
            if len(sample) >= 300:
                break
        for cand in ROOT_OFF_CANDIDATES:
            ok = sum(1 for o in sample if root_and_loc(o, cand)[0] is not None)
            probe_counts[hex(cand)] = {"sample": len(sample), "sane_roots": ok}
        root_off = max(
            ROOT_OFF_CANDIDATES, key=lambda c: probe_counts[hex(c)]["sane_roots"]
        )
        print(
            f"root offset probe: {probe_counts} -> using {root_off:#x}", file=sys.stderr
        )

    def find_player():
        """Locate local player pawn. A: PlayerController Pawn@0x2F0
        (Engine.hpp:9443) / Character@0x300 (:9444). B fallback (D2E2 []
        postmortem): direct Character-chain instance scan, non-CDO name,
        sane placed root; possession inferred from controller fields."""
        results = []
        pc_ptr = name_to_ptr.get("PlayerController")
        pawn_offs = [0x2F0, 0x300] + [
            c for c in PAWN_OFF_CANDIDATES if c not in (0x2F0, 0x300)
        ]
        ctrl_by_pawn = {}
        if pc_ptr:
            for o in objs:
                try:
                    cls = rd.u64(o + CLASS_OFF)
                except OSError:
                    continue
                if "PlayerController" not in chain_names(cls) and cls != pc_ptr:
                    continue
                for off in pawn_offs:
                    try:
                        pawn = rd.u64(o + off)
                    except OSError:
                        continue
                    if not pawn or pawn < 0x10000:
                        continue
                    ctrl_by_pawn.setdefault(pawn, (o, off))
                    try:
                        pcls = rd.u64(pawn + CLASS_OFF)
                    except OSError:
                        continue
                    if not is_actor(pcls):
                        continue
                    root, loc = root_and_loc(pawn, root_off)
                    if root is not None and not any(
                        r.get("pawn") == hex(pawn) for r in results
                    ):
                        try:
                            rot = [round(v, 2) for v in read_vec3(rd, root + SCENE_ROT)]
                        except OSError:
                            rot = None
                        results.append(
                            {
                                "method": "controller-field",
                                "controller": hex(o),
                                "pawn_off": hex(off),
                                "pawn": hex(pawn),
                                "pawn_name": namer.name_of_obj(pawn),
                                "pawn_class": namer.name_of_obj(pcls),
                                "class_chain": chain_names(pcls)[:6],
                                "root": hex(root),
                                "loc": [round(v, 2) for v in loc],
                                "rot": rot,
                            }
                        )
        if not results:
            for o in objs:
                try:
                    cls = rd.u64(o + CLASS_OFF)
                except OSError:
                    continue
                chain = chain_names(cls)
                if "Character" not in chain and "Pawn" not in chain:
                    continue
                nm = namer.name_of_obj(o)
                if not nm or nm.startswith("Default__"):
                    continue
                root, loc = root_and_loc(o, root_off)
                if root is None:
                    continue
                ctrl = ctrl_by_pawn.get(o)
                results.append(
                    {
                        "method": "direct-character-scan",
                        "pawn": hex(o),
                        "pawn_name": nm,
                        "pawn_class": namer.name_of_obj(cls),
                        "class_chain": chain[:6],
                        "root": hex(root),
                        "loc": [round(v, 2) for v in loc],
                        "possessed_by": (
                            {"controller": hex(ctrl[0]), "pawn_off": hex(ctrl[1])}
                            if ctrl
                            else None
                        ),
                    }
                )
        return results

    player = find_player()

    if args.player_pos:
        print(
            json.dumps(
                {
                    "root_off": hex(root_off),
                    "probe": probe_counts,
                    "player_candidates": player,
                },
                indent=1,
                default=str,
            )
        )
        return 0

    if args.list_ufunctions:
        sub = args.list_ufunctions
        rows = []
        for o in objs:
            try:
                nm = namer.name_of_obj(o) or ""
                if sub not in nm:
                    continue
                cls = rd.u64(o + CLASS_OFF)
                cname = namer.name_of_obj(cls) or ""
                if "Function" not in cname:
                    continue
                outer = rd.u64(o + 0x20)
                rows.append(
                    {
                        "name": nm,
                        "addr": hex(o),
                        "outer": namer.name_of_obj(outer),
                        "parms_size": struct.unpack("<H", rd.read(o + 0xB6, 2))[0],
                    }
                )
            except OSError:
                continue
        rows.sort(key=lambda r: (r["outer"] or "", r["name"]))
        print(
            json.dumps(
                {
                    "mode": "UFUNCTIONS",
                    "substr": sub,
                    "count": len(rows),
                    "rows": rows[:400],
                },
                indent=1,
            )
        )
        return 0

    if args.fname_bytes:
        want = args.fname_bytes
        forms = {
            "ascii": want.encode("utf-8") + b"\x00",
            "wide": (want + "\x00").encode("utf-16-le"),
        }
        hits = []
        for bi in range(512):
            try:
                block = rd.u64(blocks + 8 * bi)
            except OSError:
                break
            if not block:
                break
            try:
                data = rd.read(block, 0x10000)
            except OSError:
                continue
            for kind, pat in forms.items():
                pos = data.find(pat)
                if pos >= 2:
                    hits.append(
                        {
                            "index": (bi << 16) | ((pos - 2) // 2),
                            "block": bi,
                            "off": pos,
                            "kind": kind,
                        }
                    )
        print(
            json.dumps(
                {"mode": "FNAME-BYTES", "string": want, "hits": hits[:8]}, indent=1
            )
        )
        return 0

    if args.mapnode_map:
        rows = []
        for o in objs:
            try:
                if (namer.name_of_obj(rd.u64(o + CLASS_OFF)) or "") != "BP_MapNode_C":
                    continue
            except OSError:
                continue
            found = None
            samples = []
            for off in range(0, 0x2000, 4):
                try:
                    idx = rd.u32(o + off)
                    nm = namer.name_of_idx(idx & 0x7FFFFFFF)
                except (OSError, Exception):  # noqa: BLE001
                    continue
                if nm and ("Maps" in nm or nm.startswith("/Game")) and len(samples) < 8:
                    samples.append({"offset": hex(off), "name": nm})
                if nm and ("Maps/" in nm) and "/" in nm:
                    try:
                        idx2 = rd.u32(o + off + 8)
                        nm2 = namer.name_of_idx(idx2 & 0x7FFFFFFF)
                    except (OSError, Exception):  # noqa: BLE001
                        nm2 = None
                    found = {"offset": hex(off), "package": nm, "asset": nm2}
                    break
            rows.append({"obj": hex(o), "map": found, "samples": samples})
        print(json.dumps({"mode": "MAPNODE-MAP", "rows": rows[:20]}, indent=1))
        return 0

    if args.read_fname_obj:
        addr = int(args.read_fname_obj, 16)
        try:
            data = rd.read(addr, 64)
            dmps = [{"off": hex(i), "u32": struct.unpack_from("<I", data, i)[0],
                     "ascii": "".join(chr(c) if 32 <= c < 127 else "." for c in data[i:i+16])}
                    for i in range(0, 64, 4)]
        except OSError as e:
            dmps = [{"error": str(e)}]
        print(json.dumps({"mode": "FNAME-OBJ", "addr": hex(addr), "dwords": dmps}, indent=1))
        return 0

    if args.find_fname:
        wants = [w for w in args.find_fname.split("|") if w]
        hits = {w: [] for w in wants}
        want_list = list(wants)
        # FNameEntry: u16 Header (len = hdr>>6, wide = hdr&1), chars at +2.
        # Blocks live at pool+0x10; each block is 0x10000 bytes.
        for bi in range(512):
            try:
                block = rd.u64(blocks + 8 * bi)
            except OSError:
                break
            if not block:
                break
            try:
                data = rd.read(block, 0x10000)
            except OSError:
                continue
            off = 0
            while off + 2 <= len(data):
                hdr = struct.unpack_from("<H", data, off)[0]
                ln = hdr >> 6
                wide = hdr & 1
                if 0 < ln < 1024:
                    # header + chars + NUL, padded to 2-byte alignment
                    body = ln * (2 if wide else 1)
                    step = (2 + body + 1) & ~1  # header+chars+NUL, even-aligned
                    if off + step <= len(data):
                        raw = data[off + 2 : off + 2 + ln * (2 if wide else 1)]
                        try:
                            s = raw.decode("utf-16-le" if wide else "utf-8", "replace")
                        except Exception:  # noqa: BLE001
                            s = ""
                        if s in hits and len(hits[s]) < 8:
                            idx = (bi << 16) | (off // 2)
                            hits[s].append(
                                {
                                    "index": idx,
                                    "block": bi,
                                    "off": off,
                                    "wide": bool(wide),
                                }
                            )
                        off += step
                        continue
                off += 2
            if all(hits[w] for w in want_list):
                break
        print(
            json.dumps({"mode": "FNAME", "strings": want_list, "hits": hits}, indent=1)
        )
        return 0

    if args.find_object:
        want = args.find_object
        rows = []
        for o in objs:
            try:
                cls = rd.u64(o + CLASS_OFF)
                cname = namer.name_of_obj(cls) or ""
            except OSError:
                continue
            if cname != want:
                continue
            outer = None
            try:
                outer = namer.name_of_obj(rd.u64(o + 0x20))
            except OSError:
                pass
            rows.append({"addr": hex(o), "name": namer.name_of_obj(o), "outer": outer})
        print(
            json.dumps(
                {
                    "mode": "FIND-OBJECT",
                    "class": want,
                    "count": len(rows),
                    "rows": rows[:50],
                },
                indent=1,
            )
        )
        return 0

    # --- UFunction locator (for in-process ProcessEvent calls) -------------
    if args.find_ufunction:
        want = args.find_ufunction
        rows = []
        for o in objs:
            try:
                if (namer.name_of_obj(o) or "") != want:
                    continue
                cls = rd.u64(o + CLASS_OFF)
                cname = namer.name_of_obj(cls) or ""
            except OSError:
                continue
            if "Function" not in cname:
                continue
            outer = rd.u64(o + 0x20)
            rows.append(
                {
                    "addr": hex(o),
                    "class": cname,
                    "outer": hex(outer),
                    "outer_name": namer.name_of_obj(outer),
                    "parms_size": struct.unpack("<H", rd.read(o + 0xB6, 2))[0],
                    "func_ptr": hex(rd.u64(o + 0xD8)),
                }
            )
        print(json.dumps({"mode": "UFUNCTION", "name": want, "rows": rows}, indent=1))
        return 0

    # --- contracts: FTATPlayerProgression.Contracts (TArray @save+0x108)
    # entries are FTATContractWithStatus{tag @0x0, State @0x8}, stride 0xC;
    # LastActiveContract tag @save+0x118. Layout from TAT.hpp:922,2125,12291.
    CONTRACTS_OFF = 0x110  # 0x0E0 _playerSaveData + 0x08 PlayerProgression + 0x28
    ACTIVE_OFF = 0x120  # + 0x38 LastActiveContract
    if args.find_contracts or args.contract_poke:
        saves = [o for o in objs if namer.name_of_obj(o) == "TATSaveGame"]
        if not saves:
            print(json.dumps({"mode": "CONTRACTS", "error": "no TATSaveGame"}))
            return 6

        # Prefer the live instance: one whose contract array is non-empty or
        # whose Outer is not a package (D2E65 read the template, num=0).
        def _rank(o):
            try:
                n = rd.u32(o + CONTRACTS_OFF + 8)
            except OSError:
                n = 0
            try:
                outer = rd.u64(o + 0x20)
                ocls = namer.name_of_obj(rd.u64(outer + CLASS_OFF)) if outer else None
            except OSError:
                ocls = None
            return (n == 0, ocls in (None, "Package", "Class"), hex(o))

        saves.sort(key=_rank)
        o = saves[0]
        data_ptr = rd.u64(o + CONTRACTS_OFF)
        num = rd.u32(o + CONTRACTS_OFF + 8)
        maxn = rd.u32(o + CONTRACTS_OFF + 0xC)
        rows = []
        for i in range(min(num, 128)):
            base = data_ptr + i * 0xC
            idx = rd.u32(base)
            try:
                tag = fr.decode_entry(rd, blocks, idx & 0x7FFFFFFF)
            except OSError:
                tag = None
            state = rd.read(base + 0x8, 1)[0]
            rows.append({"i": i, "addr": hex(base), "tag": tag, "state": state})
        doc = {
            "mode": "CONTRACTS",
            "save": hex(o),
            "data": hex(data_ptr),
            "num": num,
            "max": maxn,
            "rows": rows,
        }
        if args.contract_poke:
            want = args.contract_poke
            hit = next(
                (
                    r
                    for r in rows
                    if (r["tag"] or "").split(".")[-1] == want.split(".")[-1]
                    and (r["tag"] or "") == want
                ),
                None,
            ) or next((r for r in rows if want in (r["tag"] or "")), None)
            if hit is None:
                doc["poke_error"] = f"tag {want!r} not in saved contracts"
                print(json.dumps(doc, indent=1))
                return 7
            if args.contract_state is None:
                doc["poke_error"] = "--contract-state required"
                print(json.dumps(doc, indent=1))
                return 2
            import ctypes

            libc = ctypes.CDLL("libc.so.6", use_errno=True)

            class IOV8(ctypes.Structure):
                _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

            def wr(addr, payload):
                buf = ctypes.create_string_buffer(payload, len(payload))
                li = IOV8(ctypes.addressof(buf), len(payload))
                ri = IOV8(addr, len(payload))
                return libc.process_vm_writev(
                    ctypes.c_int(args.pid),
                    ctypes.byref(li),
                    ctypes.c_size_t(1),
                    ctypes.byref(ri),
                    ctypes.c_size_t(1),
                    ctypes.c_ulong(0),
                )

            n1 = wr(int(hit["addr"], 16) + 8, bytes([args.contract_state & 0xFF]))
            doc["poke"] = {
                "tag": hit["tag"],
                "state_after": rd.read(int(hit["addr"], 16) + 8, 1)[0],
                "write_bytes": n1,
            }
            if args.set_active:
                n2 = wr(o + ACTIVE_OFF, rd.read(int(hit["addr"], 16), 8))
                doc["poke"]["set_active_bytes"] = n2
        print(json.dumps(doc, indent=1))
        return 0

    # --- FTUE save poke: UTATSaveGame._playerSaveData(0x0E0).FtueState(0x80)
    # FTATPlayerSaveData.FtueState is FTATSavedFtueState{State @0x0 size 1}
    # (TAT.hpp:2137,2491-2493); UTATSaveGame::_playerSaveData @0x0E0 (:8580 area)
    # => State byte at savegame+0x160. Statically decoded from the
    # BP_ThievesDenFTUELoader bytecode gate GetFtueState()==1.
    FTUE_OFF = 0x160
    if args.find_save or args.ftue_poke is not None:
        saves = [o for o in objs if namer.name_of_obj(o) == "TATSaveGame"]
        # D2E8 postmortem: the first TATSaveGame object can be a template/CDO
        # (Outer = package/class). The live save is the one whose Outer chain
        # reaches GameInstance (or any non-Package/Class outer). Rank, then
        # record every candidate + its outer class so the choice is auditable.
        cand = []
        for o in saves:
            outer, ocls = 0, None
            try:
                outer = rd.u64(o + 0x20)
                ocls = namer.name_of_obj(rd.u64(outer + CLASS_OFF)) if outer else None
            except OSError:
                pass
            live = ocls not in (None, "Package", "Class", "BlueprintGeneratedClass")
            cand.append(
                {
                    "addr": hex(o),
                    "outer": hex(outer) if outer else None,
                    "outer_class": ocls,
                    "live_preferred": live,
                }
            )
        cand.sort(key=lambda c: (not c["live_preferred"], c["addr"]))
        doc = {
            "mode": "FTUE-SAVE",
            "save_objects": [hex(o) for o in saves],
            "save_candidates": cand,
        }
        if not saves:
            doc["error"] = "no TATSaveGame object resident in this state"
            print(json.dumps(doc, indent=1))
            return 6
        o = int(cand[0]["addr"], 16)
        cur = rd.read(o + FTUE_OFF, 1)[0]
        doc.update({"save": hex(o), "off": hex(FTUE_OFF), "ftue_state_before": cur})
        if args.ftue_poke is not None:
            if not args.yes_i_mean_it:
                print("refusing save poke without --yes-i-mean-it", file=sys.stderr)
                return 2
            import ctypes

            libc = ctypes.CDLL("libc.so.6", use_errno=True)

            class IOV2(ctypes.Structure):
                _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

            payload = bytes([args.ftue_poke & 0xFF])
            lbuf = ctypes.create_string_buffer(payload, 1)
            li = IOV2(ctypes.addressof(lbuf), 1)
            ri = IOV2(o + FTUE_OFF, 1)
            got = libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )
            after = rd.read(o + FTUE_OFF, 1)[0]
            doc.update(
                {
                    "vm_writev_returned": got,
                    "ftue_state_requested": args.ftue_poke,
                    "ftue_state_after": after,
                    "note": "write into our own copied prefix only; loader BeginPlay "
                    "reads this gate (BP_ThievesDenFTUELoader bytecode)",
                }
            )
        print(json.dumps(doc, indent=1))
        return 0

    # --- servo-nav: A* over the extracted navmesh, then waypoint walking ----
    if args.servo_nav:
        import math as _m6
        import subprocess as _sp2
        import time as _t2

        if not args.nav_file:
            print(json.dumps({"mode": "SERVO-NAV", "error": "--nav-file required"}))
            return 2
        if not player:
            print(json.dumps({"mode": "SERVO-NAV", "error": "no player pawn"}))
            return 3
        tgt = next(
            (r for r in player if "BP_Player_Base_C" in (r.get("class_chain") or [])),
            player[0],
        )
        root = int(tgt["root"], 16)
        ctrl_i = int(tgt["controller"], 16) if tgt.get("controller") else None
        sub = args.servo_nav
        targets = []
        for o in objs:
            try:
                cn = namer.name_of_obj(rd.u64(o + CLASS_OFF)) or ""
            except OSError:
                continue
            if sub in cn:
                r2, loc2 = root_and_loc(o, root_off)
                if r2 is not None and loc2 != [0.0, 0.0, 0.0]:
                    targets.append((o, loc2, cn))
        # door actors for aimed door-opening (D2E103 postmortem: blind f never
        # faced the door). Any class containing 'Door' counts.
        doors = []
        for o in objs:
            try:
                cn = namer.name_of_obj(rd.u64(o + CLASS_OFF)) or ""
            except OSError:
                continue
            if "Door" not in cn:
                continue
            r2, loc2 = root_and_loc(o, root_off)
            if r2 is not None and loc2 != [0.0, 0.0, 0.0]:
                doors.append((loc2, cn))
        if not targets:
            print(
                json.dumps(
                    {"mode": "SERVO-NAV", "substr": sub, "error": "no placed candidate"}
                )
            )
            return 5
        mesh = nav_load(args.nav_file)
        adj, cent = nav_adjacency(mesh)
        tlink_count = 0
        if args.nav_edges:
            tl = json.loads(Path(args.nav_edges).read_text()).get("links") or []
            for a, b in tl:
                if 0 <= a < len(adj) and 0 <= b < len(adj):
                    adj[a].add(b)
                    adj[b].add(a)
                    tlink_count += 1
        cur = comp_loc(rd, root) or [0.0, 0.0, 0.0]
        _o, tloc, tcls = min(
            targets, key=lambda c: sum((a - b) ** 2 for a, b in zip(c[1], cur))
        )
        cur_n, tloc_n = w2n(cur), w2n(tloc)
        # Start-poly flake fix (D2E49): rank start polys by distance and try the
        # nearest 8; for each, also try the nearest 3 target candidates until a
        # non-empty path is found. The chosen pair is recorded.
        starts = sorted(
            range(len(cent)),
            key=lambda i: (
                abs(cent[i][2] - cur_n[2]) > 4000.0,
                math.dist(cent[i], cur_n),
            ),
        )[:8]
        # Choose a *reachable* target: iterate all placed instances (cap 8),
        # for each compute its 3 goal polys and try the 8 start polys.
        # Runtime-bounded selection (D2E60 rc=124 postmortem): one goal poly
        # per target (nearest, dz<=4000) and at most 8 start polys; A* attempts
        # are counted and recorded so a time-out is attributable.
        sp = gp = None
        path = []
        chosen = None
        astar_attempts = 0
        path_retries = 0
        for _attempt in range(3):
            cur = comp_loc(rd, root) or cur
            cur_n = w2n(cur)
            starts = sorted(
                range(len(cent)),
                key=lambda i: (
                    abs(cent[i][2] - cur_n[2]) > 4000.0,
                    math.dist(cent[i], cur_n),
                ),
            )[:8]
            path_retries = _attempt
            for t_obj, t_loc, t_cls in sorted(
                targets, key=lambda c: sum((a - b) ** 2 for a, b in zip(c[1], cur))
            )[:8]:
                t_n = w2n(t_loc)
                g_cand = min(
                    range(len(cent)),
                    key=lambda i: (
                        abs(cent[i][2] - t_n[2]) > 4000.0,
                        math.dist(cent[i], t_n),
                    ),
                )
                for s_cand in starts:
                    astar_attempts += 1
                    cand_path = nav_astar(adj, cent, s_cand, g_cand)
                    if cand_path:
                        sp, gp, path = s_cand, g_cand, cand_path
                        chosen = (t_obj, t_loc, t_cls)
                        break
                if path:
                    break
            if path:
                break
            import time as _t3

            _t3.sleep(1.5)
        if chosen:
            _o, tloc, tcls = chosen

        def wr_rot(rot):
            if ctrl_i is None:
                return -1
            import ctypes

            libc = ctypes.CDLL("libc.so.6", use_errno=True)

            class IOV7(ctypes.Structure):
                _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

            buf = ctypes.create_string_buffer(struct.pack("<3d", *rot), 24)
            li = IOV7(ctypes.addressof(buf), 24)
            ri = IOV7(ctrl_i + 0x328, 24)
            return libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )

        steps = []

        def walk_towards(pt, stop_cm, max_steps):
            prev_d = None
            stall = 0
            stall_total = 0
            forced_key = "w"
            forced_left = 0
            for s in range(max_steps):
                c2 = comp_loc(rd, root) or [0.0, 0.0, 0.0]
                dx, dy = pt[0] - c2[0], pt[1] - c2[1]
                dist = _m6.hypot(dx, dy)
                yaw = _m6.degrees(_m6.atan2(dy, dx))
                pitch = _m6.degrees(_m6.atan2(pt[2] - (c2[2] + 160.0), max(dist, 1.0)))
                wr_rot([pitch, yaw, 0.0])
                steps.append(
                    {"to": [round(v) for v in pt], "dist": round(dist, 1), "step": s}
                )
                if dist <= stop_cm:
                    return True
                stalled = prev_d is not None and (prev_d - dist) < 25.0
                stall = stall + 1 if stalled else 0
                if stalled:
                    stall_total = stall_total + 1
                if stall >= 2:
                    # 4-direction probe (D2E100 postmortem): try w/a/d/s for
                    # 0.45 s each and commit to the direction that reduces the
                    # distance to the waypoint the most (movement-feedback
                    # steering; no collision queries available).
                    best = None
                    # cheap probe (D2E101 postmortem): two sideway pulses only,
                    # 0.2 s each, so a doorway costs "~0.6 s instead of 2.5 s.
                    for key in ("a", "d"):
                        _sp2.run(["xdotool", "keydown", key], check=False)
                        _t2.sleep(0.2)
                        _sp2.run(["xdotool", "keyup", key], check=False)
                        _t2.sleep(0.1)
                        c3 = comp_loc(rd, root) or [0.0, 0.0, 0.0]
                        d3 = _m6.hypot(pt[0] - c3[0], pt[1] - c3[1])
                        steps.append({"action": f"probe_{key}", "dist": round(d3, 1)})
                        if best is None or d3 < best[1]:
                            best = (key, d3)
                    if best:
                        forced_key = best[0]
                        forced_left = 2
                    else:
                        # no sideways progress: back off briefly
                        _sp2.run(["xdotool", "keydown", "s"], check=False)
                        _t2.sleep(0.3)
                        _sp2.run(["xdotool", "keyup", "s"], check=False)
                    if stall_total >= 2 and doors:
                        # aim at the nearest door before pressing f
                        c4 = comp_loc(rd, root) or [0.0, 0.0, 0.0]
                        dloc, dcls = min(
                            doors,
                            key=lambda d: sum((a - b) ** 2 for a, b in zip(d[0], c4)),
                        )
                        ddx, ddy = dloc[0] - c4[0], dloc[1] - c4[1]
                        ddist = _m6.hypot(ddx, ddy)
                        if ddist < 900.0:
                            dyaw = _m6.degrees(_m6.atan2(ddy, ddx))
                            dpitch = _m6.degrees(
                                _m6.atan2(dloc[2] - (c4[2] + 160.0), max(ddist, 1.0))
                            )
                            wr_rot([dpitch, dyaw, 0.0])
                            steps.append(
                                {"action": f"aim_door_{dcls}", "dist": round(ddist, 1)}
                            )
                            _sp2.run(["xdotool", "key", "f"], check=False)
                            _t2.sleep(0.8)
                    stall = 0
                walk_key = "w"
                if forced_left > 0:
                    walk_key = forced_key
                    forced_left -= 1
                _sp2.run(["xdotool", "keydown", walk_key], check=False)
                _t2.sleep(0.35)
                _sp2.run(["xdotool", "keyup", walk_key], check=False)
                prev_d = dist
                _t2.sleep(0.2)
            return False

        # Poly-hop controller (D2E104 postmortem): each step recompute the
        # nearest path polygon and aim at the NEXT polygon's centroid, so drift
        # cannot accumulate across waypoints. Entry = within 90 cm of centroid.
        hop_steps = []
        idx = 0
        prev_d = None
        stall = 0
        for step in range(160):
            c2 = comp_loc(rd, root) or [0.0, 0.0, 0.0]
            # advance index while we are inside/next to the current poly
            # all comparisons/aiming in WORLD coords (D2E110 postmortem: mixing
            # nav centroids with world pawn positions sent the pawn backwards)
            while idx < len(path) - 1:
                ccur = n2w(cent[path[idx]])
                if _m6.hypot(c2[0] - ccur[0], c2[1] - ccur[1]) < 180.0:
                    idx += 1
                else:
                    break
            best_i, best_d = idx, None
            for j in range(idx, min(idx + 4, len(path))):
                cj = n2w(cent[path[j]])
                dj = _m6.hypot(c2[0] - cj[0], c2[1] - cj[1])
                if best_d is None or dj < best_d:
                    best_i, best_d = j, dj
            idx = best_i
            tgt = n2w(cent[path[idx]]) if idx < len(path) - 1 else tloc
            dx, dy = tgt[0] - c2[0], tgt[1] - c2[1]
            dist = _m6.hypot(dx, dy)
            yaw = _m6.degrees(_m6.atan2(dy, dx))
            pitch = _m6.degrees(_m6.atan2(tgt[2] - (c2[2] + 160.0), max(dist, 1.0)))
            wr_rot([pitch, yaw, 0.0])
            hop_steps.append(
                {
                    "step": step,
                    "idx": idx,
                    "dist": round(dist, 1),
                    "tgt": [round(v) for v in tgt],
                }
            )
            if idx >= len(path) - 1 and dist <= args.servo_stop:
                break
            stalled = prev_d is not None and (prev_d - dist) < 15.0
            stall = stall + 1 if stalled else 0
            if stall >= 3:
                for key in ("a", "d"):
                    _sp2.run(["xdotool", "keydown", key], check=False)
                    _t2.sleep(0.25)
                    _sp2.run(["xdotool", "keyup", key], check=False)
                if doors:
                    c4 = comp_loc(rd, root) or c2
                    dloc, dcls = min(
                        doors, key=lambda d: sum((a - b) ** 2 for a, b in zip(d[0], c4))
                    )
                    ddx, ddy = dloc[0] - c4[0], dloc[1] - c4[1]
                    ddist = _m6.hypot(ddx, ddy)
                    if ddist < 900.0:
                        wr_rot(
                            [
                                _m6.degrees(
                                    _m6.atan2(
                                        dloc[2] - (c4[2] + 160.0), max(ddist, 1.0)
                                    )
                                ),
                                _m6.degrees(_m6.atan2(ddy, ddx)),
                                0.0,
                            ]
                        )
                        _sp2.run(["xdotool", "key", "f"], check=False)
                        _t2.sleep(0.6)
                stall = 0
            _sp2.run(["xdotool", "keydown", "w"], check=False)
            _t2.sleep(0.35)
            _sp2.run(["xdotool", "keyup", "w"], check=False)
            prev_d = dist
            _t2.sleep(0.2)
        final = comp_loc(rd, root) or [0.0, 0.0, 0.0]
        final_d = _m6.hypot(tloc[0] - final[0], tloc[1] - final[1])
        ok = final_d <= args.servo_stop
        reached = [s["idx"] for s in hop_steps[:: max(1, len(hop_steps) // 10)]]
        print(
            json.dumps(
                {
                    "mode": "SERVO-NAV",
                    "substr": sub,
                    "target": tloc,
                    "target_class": tcls,
                    "start_poly": sp,
                    "goal_poly": gp,
                    "path_polys": len(path),
                    "path_retries": path_retries,
                    "tlinks": tlink_count,
                    "doors_count": len(doors),
                    "astar_attempts": astar_attempts,
                    "waypoints": [[round(v) for v in n2w(cent[p])] for p in path[:40]],
                    "waypoint_hits": reached,
                    "final_in_range": ok,
                    "final_dist_cm": round(final_d, 1),
                    "steps": hop_steps[-30:],
                },
                indent=1,
            )
        )
        return 0 if ok else 4

    # --- servo: resolve once, then loop aim+walk with xdotool (fast) --------
    if args.servo:
        import math as _m5
        import subprocess as _sp
        import time as _t

        if not player:
            print(json.dumps({"mode": "SERVO", "error": "no player pawn"}))
            return 3
        tgt = next(
            (r for r in player if "BP_Player_Base_C" in (r.get("class_chain") or [])),
            player[0],
        )
        root = int(tgt["root"], 16)
        ctrl = tgt.get("controller")
        ctrl_i = int(ctrl, 16) if ctrl else None
        sub = args.servo
        # resolve the target class ptr set ONCE
        targets = []
        for o in objs:
            try:
                cn = namer.name_of_obj(rd.u64(o + CLASS_OFF)) or ""
            except OSError:
                continue
            if sub in cn:
                r2, loc2 = root_and_loc(o, root_off)
                if r2 is not None and loc2 != [0.0, 0.0, 0.0]:
                    targets.append((o, loc2, cn))
        if not targets:
            print(
                json.dumps(
                    {"mode": "SERVO", "substr": sub, "error": "no placed candidate"}
                )
            )
            return 5
        prev = None
        stall = 0
        out = []

        def wr_rot(rot):
            if ctrl_i is None:
                return -1
            import ctypes

            libc = ctypes.CDLL("libc.so.6", use_errno=True)

            class IOV6(ctypes.Structure):
                _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

            buf = ctypes.create_string_buffer(struct.pack("<3d", *rot), 24)
            li = IOV6(ctypes.addressof(buf), 24)
            ri = IOV6(ctrl_i + 0x328, 24)
            return libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )

        for i in range(1, args.servo_iters + 1):
            cur = comp_loc(rd, root) or [0.0, 0.0, 0.0]
            o, loc2, cn = min(
                targets, key=lambda c: sum((a - b) ** 2 for a, b in zip(c[1], cur))
            )
            dx, dy = loc2[0] - cur[0], loc2[1] - cur[1]
            dist = _m5.hypot(dx, dy)
            yaw = _m5.degrees(_m5.atan2(dy, dx))
            eye = cur[2] + 160.0
            pitch = _m5.degrees(_m5.atan2(loc2[2] - eye, max(dist, 1.0)))
            wr_rot([pitch, yaw, 0.0])
            rec = {
                "i": i,
                "dist_cm": round(dist, 1),
                "bearing": round(yaw, 1),
                "pitch": round(pitch, 1),
                "class": cn,
            }
            if dist <= args.servo_stop:
                out.append(rec)
                print(
                    json.dumps(
                        {
                            "mode": "SERVO",
                            "substr": sub,
                            "iterations": out,
                            "stop": args.servo_stop,
                            "in_range": True,
                        },
                        indent=1,
                    )
                )
                return 0
            stalled = prev is not None and (prev - dist) < 50.0
            stall = stall + 1 if stalled else 0
            if args.servo_strafe and stall >= 2:
                rec["action"] = "strafe"
                _sp.run(["xdotool", "keydown", "d"], check=False)
                _t.sleep(1.0)
                _sp.run(["xdotool", "keyup", "d"], check=False)
                _sp.run(["xdotool", "keydown", "w"], check=False)
                _t.sleep(1.0)
                _sp.run(["xdotool", "keyup", "w"], check=False)
                stall = 0
            else:
                rec["action"] = "walk"
                _sp.run(["xdotool", "keydown", "w"], check=False)
                _t.sleep(args.servo_hold)
                _sp.run(["xdotool", "keyup", "w"], check=False)
            prev = dist
            out.append(rec)
            _t.sleep(0.5)
        print(
            json.dumps(
                {
                    "mode": "SERVO",
                    "substr": sub,
                    "iterations": out,
                    "stop": args.servo_stop,
                    "in_range": False,
                },
                indent=1,
            )
        )
        return 0

    # --- aim-at: closed-loop servo primitive (rotate only, never translate) --
    if args.aim_at:
        import math as _m4

        cache_doc = None
        if args.cache:
            try:
                cache_doc = json.loads(Path(args.cache).read_text())
                if cache_doc.get("pid") != args.pid:
                    cache_doc = None
            except Exception:  # noqa: BLE001 - cache miss is normal
                cache_doc = None
        if not player and cache_doc:
            # reconstruct a minimal player record from the cache
            player = [
                {
                    "root": cache_doc["root"],
                    "controller": cache_doc.get("controller"),
                    "class_chain": ["BP_Player_Base_C"],
                    "pawn_name": "cached",
                    "pawn": cache_doc.get("pawn"),
                }
            ]
        if not player:
            print(json.dumps({"mode": "AIM-AT", "error": "no player pawn"}))
            return 3
        tgt = next(
            (r for r in player if "BP_Player_Base_C" in (r.get("class_chain") or [])),
            player[0],
        )
        if args.cache and not cache_doc:
            try:
                Path(args.cache).write_text(
                    json.dumps(
                        {
                            "pid": args.pid,
                            "root": tgt["root"],
                            "controller": tgt.get("controller"),
                            "pawn": tgt.get("pawn"),
                        }
                    )
                )
            except OSError:
                pass
        sub = args.aim_at
        cand = []
        for o in objs:
            try:
                cn = namer.name_of_obj(rd.u64(o + CLASS_OFF)) or ""
            except OSError:
                continue
            if sub not in cn:
                continue
            r2, loc2 = root_and_loc(o, root_off)
            if r2 is None or loc2 == [0.0, 0.0, 0.0]:
                continue
            cand.append((loc2, cn, o))
        if not cand:
            print(
                json.dumps(
                    {"mode": "AIM-AT", "substr": sub, "error": "no placed candidate"}
                )
            )
            return 5
        root = int(tgt["root"], 16)
        cur = comp_loc(rd, root) or [0.0, 0.0, 0.0]
        loc2, cn, o = min(
            cand, key=lambda c: sum((a - b) ** 2 for a, b in zip(c[0], cur))
        )
        dx, dy = loc2[0] - cur[0], loc2[1] - cur[1]
        dist = _m4.hypot(dx, dy)
        yaw = _m4.degrees(_m4.atan2(dy, dx))
        # aim slightly below the target's origin (centre of a tabletop/node)
        eye = cur[2] + 160.0
        pitch = _m4.degrees(_m4.atan2((loc2[2] + args.aim_zoff) - eye, max(dist, 1.0)))
        rot = [pitch, yaw, 0.0]
        import ctypes

        libc = ctypes.CDLL("libc.so.6", use_errno=True)

        class IOV5(ctypes.Structure):
            _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

        buf = ctypes.create_string_buffer(struct.pack("<3d", *rot), 24)
        li = IOV5(ctypes.addressof(buf), 24)
        ri = IOV5(
            int(tgt["controller"], 16) + 0x328 if tgt.get("controller") else 0, 24
        )
        n = (
            libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )
            if tgt.get("controller")
            else -1
        )
        print(
            json.dumps(
                {
                    "mode": "AIM-AT",
                    "substr": sub,
                    "chosen": cn,
                    "player": [round(v, 1) for v in cur],
                    "target": [round(v, 1) for v in loc2],
                    "dist_cm": round(dist, 1),
                    "bearing_deg": round(yaw, 1),
                    "pitch_deg": round(pitch, 1),
                    "ctrlrot_bytes": n,
                },
                indent=1,
                default=str,
            )
        )
        return 0 if n == 24 else 4

    # --- goto-citymap: derive the stand from the live tabletop component ---
    if args.goto_citymap:
        import math as _m3

        if not args.yes_i_mean_it:
            print("refusing goto-citymap without --yes-i-mean-it", file=sys.stderr)
            return 2
        if not player:
            print("no player pawn found; refusing", file=sys.stderr)
            return 3
        tgt = next(
            (r for r in player if "BP_Player_Base_C" in (r.get("class_chain") or [])),
            player[0],
        )
        actor = None
        for o in objs:
            try:
                if (namer.name_of_obj(rd.u64(o + CLASS_OFF)) or "") == "BP_CityMap_C":
                    actor = o
                    break
            except OSError:
                continue
        if actor is None:
            print(
                json.dumps(
                    {"mode": "GOTO-CITYMAP", "error": "BP_CityMap_C not resident"}
                )
            )
            return 5
        acl = rd.u64(actor + CLASS_OFF)
        aroot, aloc = root_and_loc(actor, root_off)
        comps = []
        for o in objs:
            try:
                if rd.u64(o + 0x20) != actor:
                    continue
                ccls = rd.u64(o + CLASS_OFF)
                cname = namer.name_of_obj(ccls) or ""
            except OSError:
                continue
            if (
                "StaticMeshComponent" not in " ".join(chain_names(ccls))
                and "StaticMeshComponent" not in cname
            ):
                continue
            loc = comp_loc(rd, o)
            if loc is None:
                continue
            try:
                scl = read_vec3(rd, o + SCENE_SCALE)
            except OSError:
                scl = [1, 1, 1]
            comps.append({"comp": o, "class": cname, "rel": loc, "scale": scl})
        if not comps:
            print(
                json.dumps(
                    {
                        "mode": "GOTO-CITYMAP",
                        "error": "no StaticMeshComponent children",
                        "actor": hex(actor),
                        "actor_loc": aloc,
                    }
                )
            )
            return 5

        # Some children carry world-space coords in RelativeLocation
        # (bAbsoluteLocation); normalise, keep the ones near the actor, then
        # pick the highest surface = the parchment/table top (D2E24 postmortem:
        # the +100 cm child at world z 4111 is the map surface).
        def world_of(c):
            r = c["rel"]
            if abs(r[0] - aloc[0]) < 1 and abs(r[1] - aloc[1]) < 1:
                return list(r)  # absolute-space component
            return [aloc[0] + r[0], aloc[1] + r[1], aloc[2] + r[2]]

        near = [
            c
            for c in comps
            if abs(world_of(c)[0] - aloc[0]) < 400
            and abs(world_of(c)[1] - aloc[1]) < 400
        ]
        pool = near or comps
        pool.sort(key=lambda c: world_of(c)[2], reverse=True)
        top = pool[0]
        world = world_of(top)
        # capsule centre stands on the attic floor (~root z + 91)
        sz = aloc[2] + 91.0
        sx, sy = world[0] + args.goto_dist, world[1]
        tz = world[2] + 10.0
        yaw = _m3.degrees(_m3.atan2(world[1] - sy, world[0] - sx))
        eye = sz + 160.0
        pitch = _m3.degrees(_m3.atan2(tz - eye, max(args.goto_dist, 1.0)))
        rot = [pitch, yaw, 0.0]
        import ctypes

        libc = ctypes.CDLL("libc.so.6", use_errno=True)

        class IOV4(ctypes.Structure):
            _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

        def wr4(addr, payload):
            buf = ctypes.create_string_buffer(payload, len(payload))
            li = IOV4(ctypes.addressof(buf), len(payload))
            ri = IOV4(addr, len(payload))
            return libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )

        root = int(tgt["root"], 16)
        n1 = wr4(root + SCENE_LOC, struct.pack("<3d", sx, sy, sz))
        n2 = wr4(root + SCENE_ROT, struct.pack("<3d", *rot))
        ctrl = tgt.get("controller")
        n3 = wr4(int(ctrl, 16) + 0x328, struct.pack("<3d", *rot)) if ctrl else None
        print(
            json.dumps(
                {
                    "mode": "GOTO-CITYMAP",
                    "actor": hex(actor),
                    "actor_loc": aloc,
                    "components": [
                        {
                            **{k: v for k, v in c.items() if k != "comp"},
                            "comp": hex(c["comp"]),
                        }
                        for c in comps[:8]
                    ],
                    "chosen_tabletop": {
                        "class": top["class"],
                        "world": world,
                        "rule": "highest near-actor surface",
                    },
                    "stand": [sx, sy, sz],
                    "rot_written": rot,
                    "write_loc": n1,
                    "write_rot": n2,
                    "write_ctrlrot": n3,
                    "loc_after": comp_loc(rd, root),
                },
                indent=1,
                default=str,
            )
        )
        return 0 if n1 == 24 else 4

    # --- goto-actor: write loc AND rot so the camera faces the target ------
    if args.goto_actor:
        import math as _m

        if not args.yes_i_mean_it:
            print("refusing goto-actor without --yes-i-mean-it", file=sys.stderr)
            return 2
        if not player:
            print("no player pawn found; refusing", file=sys.stderr)
            return 3
        tgt = next(
            (r for r in player if "BP_Player_Base_C" in (r.get("class_chain") or [])),
            player[0],
        )
        sub = args.goto_actor
        cand = []
        for o in objs:
            try:
                cn = namer.name_of_obj(rd.u64(o + CLASS_OFF)) or ""
            except OSError:
                continue
            if sub not in cn:
                continue
            r2, loc2 = root_and_loc(o, root_off)
            if r2 is None or loc2 == [0.0, 0.0, 0.0]:
                continue
            cand.append((o, loc2, cn))
        if not cand:
            print(
                json.dumps(
                    {
                        "mode": "GOTO-ACTOR",
                        "substr": sub,
                        "error": "no placed candidate",
                    }
                )
            )
            return 5
        root = int(tgt["root"], 16)
        cur = comp_loc(rd, root) or [0.0, 0.0, 0.0]
        # deterministic tie-break: nearest to current pawn position
        o, loc2, cn = min(
            cand, key=lambda c: sum((a - b) ** 2 for a, b in zip(c[1], cur))
        )
        sz = cur[2] if (args.goto_keepz and cur) else loc2[2] - 50.0
        sx, sy = loc2[0] + args.goto_dist, loc2[1]
        yaw = _m.degrees(_m.atan2(loc2[1] - sy, loc2[0] - sx))
        rot = [args.goto_pitch, yaw, 0.0]
        import ctypes

        libc = ctypes.CDLL("libc.so.6", use_errno=True)

        class IOV3(ctypes.Structure):
            _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

        def wr(addr, payload):
            buf = ctypes.create_string_buffer(payload, len(payload))
            li = IOV3(ctypes.addressof(buf), len(payload))
            ri = IOV3(addr, len(payload))
            return libc.process_vm_writev(
                ctypes.c_int(args.pid),
                ctypes.byref(li),
                ctypes.c_size_t(1),
                ctypes.byref(ri),
                ctypes.c_size_t(1),
                ctypes.c_ulong(0),
            )

        n1 = wr(root + SCENE_LOC, struct.pack("<3d", sx, sy, sz))
        # pitch re-derived from the actual eye height when --goto-keepz is set
        if args.goto_keepz and cur:
            import math as _m2

            # target - eye (negative when target is below eye => look down)
            dz = loc2[2] - (cur[2] + 160.0)  # eye ~ root+160
            if args.goto_dist > 1.0:
                rot = [_m2.degrees(_m2.atan2(dz, args.goto_dist)), yaw, 0.0]
        n2 = wr(root + SCENE_ROT, struct.pack("<3d", *rot))
        # Camera yaw/pitch comes from AController::ControlRotation (0x328,
        # Engine.hpp:9446), NOT the pawn capsule (proven D2E17: pawn rot write
        # left the view unchanged). Write it too when a controller is known.
        n3 = None
        ctrl_hex = tgt.get("controller")
        if ctrl_hex:
            n3 = wr(int(ctrl_hex, 16) + 0x328, struct.pack("<3d", *rot))
        print(
            json.dumps(
                {
                    "mode": "GOTO-ACTOR",
                    "substr": sub,
                    "chosen": hex(o),
                    "class": cn,
                    "target_loc": loc2,
                    "stand": [sx, sy, sz],
                    "rot_written": rot,
                    "dist_h": args.goto_dist,
                    "write_loc_bytes": n1,
                    "write_rot_bytes": n2,
                    "write_ctrlrot_bytes": n3,
                    "controller": ctrl_hex,
                    "loc_after": comp_loc(rd, root),
                    "note": "raw writes; no engine sweep. Calls: follow with f press.",
                },
                indent=1,
                default=str,
            )
        )
        return 0 if (n1 == 24 and n2 == 24) else 4

    # --- teleport (shared): --teleport-write XYZ | --teleport-nearest SUB ---
    if args.teleport_write or args.teleport_nearest:
        if not args.yes_i_mean_it:
            print(
                "refusing raw teleport write without --yes-i-mean-it", file=sys.stderr
            )
            return 2
        if not player:
            print("no player pawn found; refusing", file=sys.stderr)
            return 3
        tgt = next(
            (
                r
                for r in player
                if "BP_Player_Base_C" in (r.get("class_chain") or [])
                or "Player" in (r.get("pawn_name") or "")
            ),
            player[0],
        )
        root = int(tgt["root"], 16)
        before = comp_loc(rd, root)
        near_doc = None
        if args.teleport_nearest:
            sub = args.teleport_nearest
            cand = []
            for o in objs:
                try:
                    cls = rd.u64(o + CLASS_OFF)
                except OSError:
                    continue
                cn = namer.name_of_obj(cls) or ""
                if sub not in cn:
                    continue
                nm = namer.name_of_obj(o)
                if not nm or nm.startswith("Default__") or o == int(tgt["pawn"], 16):
                    continue
                r2, loc2 = root_and_loc(o, root_off)
                if r2 is None or loc2 == [0.0, 0.0, 0.0]:
                    continue
                d2 = sum((a - b) ** 2 for a, b in zip(loc2, before))
                cand.append((d2, o, nm, cn, loc2))
            if not cand:
                print(
                    json.dumps(
                        {
                            "mode": "TELEPORT-NEAREST",
                            "substr": sub,
                            "error": "no placed candidate found",
                        }
                    )
                )
                return 5
            cand.sort(key=lambda c: c[0])
            d2, o, nm, cn, loc2 = cand[0]
            tx, ty, tz = loc2[0], loc2[1], loc2[2] + args.teleport_zoff
            near_doc = {
                "substr": sub,
                "chosen": hex(o),
                "name": nm,
                "class": cn,
                "target_loc": loc2,
                "dist_cm": round(d2**0.5, 1),
                "write_target": [tx, ty, tz],
                "zoff": args.teleport_zoff,
                "candidates_considered": len(cand),
            }
        else:
            tx, ty, tz = (float(v) for v in args.teleport_write.split(","))
        # EXPERIMENTAL raw write via process_vm_writev (same libc mechanism).
        import ctypes

        libc = ctypes.CDLL("libc.so.6", use_errno=True)

        class IOV(ctypes.Structure):
            _fields_ = [("iov_base", ctypes.c_void_p), ("iov_len", ctypes.c_size_t)]

        payload = struct.pack("<3d", tx, ty, tz)
        lbuf = ctypes.create_string_buffer(payload, 24)
        li = IOV(ctypes.addressof(lbuf), 24)
        ri = IOV(root + SCENE_LOC, 24)
        got = libc.process_vm_writev(
            ctypes.c_int(args.pid),
            ctypes.byref(li),
            ctypes.c_size_t(1),
            ctypes.byref(ri),
            ctypes.c_size_t(1),
            ctypes.c_ulong(0),
        )
        after = comp_loc(rd, root)
        print(
            json.dumps(
                {
                    "mode": "EXPERIMENTAL-RAW-WRITE",
                    "target": tgt,
                    "write_target": [tx, ty, tz],
                    "vm_writev_returned": got,
                    "errno": ctypes.get_errno() if got < 0 else 0,
                    "loc_before": before,
                    "loc_after_immediate": after,
                    **({"nearest": near_doc} if near_doc else {}),
                    "note": "no engine teleport/sweep; caller must re-probe after ticks (snap-back possible)",
                },
                indent=1,
                default=str,
            )
        )
        return 0 if got == 24 else 4

    # --- full actor census ---------------------------------------------------
    only = [s for s in args.only_classes.split(",") if s]
    actors, by_class = [], Counter()
    no_root = 0
    for o in objs:
        try:
            cls = rd.u64(o + CLASS_OFF)
        except OSError:
            continue
        if not is_actor(cls):
            continue
        cname = namer.name_of_obj(cls) or "?"
        if only and not any(s in cname for s in only):
            continue
        by_class[cname] += 1
        root, loc = root_and_loc(o, root_off)
        if root is None:
            no_root += 1
            continue
        if len(actors) < args.max_actors:
            try:
                rot = [round(v, 3) for v in read_vec3(rd, root + SCENE_ROT)]
                scl = [round(v, 4) for v in read_vec3(rd, root + SCENE_SCALE)]
                vel = [round(v, 2) for v in read_vec3(rd, root + SCENE_VEL)]
            except OSError:
                rot = scl = vel = None
            outer = None
            try:
                outer = namer.name_of_obj(rd.u64(o + 0x20))
            except OSError:
                pass
            actors.append(
                {
                    "addr": hex(o),
                    "name": namer.name_of_obj(o),
                    "class": cname,
                    "class_chain": chain_names(cls)[:6],
                    "outer": outer,
                    "root": hex(root),
                    "rel_loc": [round(v, 2) for v in loc],
                    "rel_rot_deg": rot,
                    "rel_scale": scl,
                    "vel": vel,
                }
            )
    out_doc = {
        "pid": args.pid,
        "gu_numobj": gu_info["numobj"],
        "objects_walked": len(objs),
        "root_off_used": hex(root_off),
        "root_off_probe": probe_counts,
        "pool": info,
        "player_candidates": player,
        "actors_with_root": len(actors),
        "actors_no_sane_root": no_root,
        "by_class_top": by_class.most_common(60),
        "actors": actors,
    }
    if args.out:
        Path(args.out).write_text(json.dumps(out_doc, indent=1, default=str))
        print(
            f"wrote {args.out}: actors={len(actors)} classes={len(by_class)} "
            f"no_root={no_root} player={player}",
            file=sys.stderr,
        )
    else:
        print(json.dumps(out_doc, indent=1, default=str)[:8000])
    return 0


if __name__ == "__main__":
    sys.exit(main())
