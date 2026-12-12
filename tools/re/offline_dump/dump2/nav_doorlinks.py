#!/usr/bin/env python3
"""dump2: add navmesh links THROUGH doorways from the authored level data.

Why: `parse_nav.py` welds vertices only by exact coordinate and emits no
cross-tile links, and Detour-style border links (`nav_tlinks.py`) do not bridge
doorways (the navmesh is cut at doors). The authored level JSON lists every
door/doorway actor with its world transform, so we can connect the nav polygons
on both sides of each door.

Output schema: {"schema":"tat2.dump2.nav_doorlinks/1","links":[[a,b],...],
"doors":n,"counts":{...}} consumed by live_actors --nav-edges (same format as
nav_tlinks.py).

Usage:
  nav_doorlinks.py --level-json game/data/generated/levels/OldManor/OldManor_P.tatlevel.json \
                   --nav-bin game/data/generated/nav/old_manor.nav.bin \
                   --out /tmp/opencode/dump2/nav/old_manor.doorlinks.json

Frame: level JSON `pos` is UE world (metres); nav centroids are in Recast
nav coords (x, z, -y) — the same (x,z,-y) map live_actors.w2n applies.
Door positions are converted at load; the emitted `door` field is nav
coords. (Pre-fix the raw UE point was compared against nav centroids:
115/178 doors matched 0 polys and links bridged wrong polys.)
"""

import argparse
import json
import math
from pathlib import Path

RADIUS_CM = 400.0  # polys within this horizontal radius of a door are "at" it
MAX_DZ_CM = 250.0  # same-floor guard
MAX_LINK_CM = 900.0  # do not connect polys that are farther apart than this


def nav_load(path):
    import struct

    b = Path(path).read_bytes()
    if b[:8] != b"TAT2NAV1":
        raise SystemExit(f"bad nav magic in {path}")
    _v, nv, npoly, _nl = struct.unpack_from("<IIII", b, 8)
    off = 24
    verts = [struct.unpack_from("<iii", b, off + 12 * i) for i in range(nv)]
    off += 12 * nv
    polys = []
    for _ in range(npoly):
        n = b[off]
        off += 1
        polys.append([struct.unpack_from("<H", b, off + 2 * k)[0] for k in range(n)])
        off += 2 * n
    return verts, polys


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--level-json", default="", help="single level JSON (optional)")
    ap.add_argument(
        "--levels-dir",
        default="",
        help="directory of *.tatlevel.json to merge (streamed sublevels)",
    )
    ap.add_argument("--nav-bin", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    files = []
    if args.level_json:
        files.append(Path(args.level_json))
    if args.levels_dir:
        files.extend(sorted(Path(args.levels_dir).rglob("*.tatlevel.json")))
    doors = []
    for f in files:
        try:
            level = json.loads(f.read_text())
        except (OSError, json.JSONDecodeError):
            continue
        for a in level.get("actors") or []:
            cls = a.get("class") or ""
            pos = a.get("pos")
            if "Door" in cls and pos:
                # UE world metres -> cm, then UE (x,y,z) -> nav (x,z,-y).
                doors.append((pos[0] * 100.0, pos[2] * 100.0, -pos[1] * 100.0, cls))
        for d in level.get("swinging_doors") or []:
            pos = d.get("pos") or d.get("location")
            if pos:
                doors.append(
                    (
                        pos[0] * 100.0,
                        pos[2] * 100.0,
                        -pos[1] * 100.0,
                        d.get("class") or "swinging_door",
                    )
                )

    verts, polys = nav_load(args.nav_bin)
    cent = []
    for poly in polys:
        pts = [verts[i] for i in poly]
        cent.append(
            (
                sum(p[0] for p in pts) / len(pts),
                sum(p[1] for p in pts) / len(pts),
                sum(p[2] for p in pts) / len(pts),
            )
        )

    links = set()
    per_door = []
    for dx, dy, dz, cls in doors:
        near = [
            i
            for i, c in enumerate(cent)
            if abs(c[2] - dz) <= MAX_DZ_CM
            and math.hypot(c[0] - dx, c[1] - dy) <= RADIUS_CM
        ]
        per_door.append(
            {
                "class": cls,
                "door": [round(dx), round(dy), round(dz)],
                "polys": len(near),
            }
        )
        for i in range(len(near)):
            for j in range(i + 1, len(near)):
                a, b = near[i], near[j]
                if math.dist(cent[a], cent[b]) <= MAX_LINK_CM:
                    links.add((min(a, b), max(a, b)))
    out = {
        "schema": "tat2.dump2.nav_doorlinks/1",
        "level_json": args.level_json,
        "nav_bin": args.nav_bin,
        "params": {
            "radius_cm": RADIUS_CM,
            "max_dz_cm": MAX_DZ_CM,
            "max_link_cm": MAX_LINK_CM,
        },
        "counts": {
            "doors": len(doors),
            "links": len(links),
            "doors_with_polys": sum(1 for d in per_door if d["polys"]),
        },
        "doors": per_door[:200],
        "links": sorted(links),
    }
    dest = Path(args.out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(out))
    print(
        f"wrote {dest}: doors={len(doors)} with_polys={out['counts']['doors_with_polys']} links={len(links)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
