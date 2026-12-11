#!/usr/bin/env python3
"""dump2: emit Detour-style cross-tile TLinks for the extracted TAT navmesh.

Why: `tools/parse_nav.py` welds vertices only by exact coordinate and emits no
cross-tile links, so `old_manor.nav.bin` has 765 disconnected components
(REPORT §3). Detour connects neighbouring tiles by TLinks between polygons
whose borders nearly touch; that data was never dumped. This sidecar rebuilds
those links from the raw extractor JSON (world-space verts, per-tile tx/ty)
and writes a small edge list consumed by `live_actors.py --nav-edges`.

Output schema: {"schema":"tat2.dump2.nav_tlinks/1", "links":[[polyA,polyB],...],
"counts":{...}}  (indices refer to the polygons in the matching .nav.bin, in
tile order — the same order parse_nav.py appends them).

Usage:
  nav_tlinks.py --map-json extracted/nav/Maps/OldManor/OldManor_P.json \
                --nav-bin game/data/generated/nav/old_manor.nav.bin \
                --out /tmp/opencode/dump2/nav/old_manor.tlinks.json
"""

import argparse
import json
import math
from pathlib import Path

# border tolerance (cm): Detour uses bv quantization at ~1.5 cm; Recast's
# neighbour polys overlap or touch within a couple of cm. 25 cm covers the
# dumped integer rounding without bridging real gaps.
BORDER_CM = 25.0
MAX_DZ_CM = 120.0
PREFILTER_CM = 700.0


def seg_dist2(p1, p2, q1, q2):
    """2D min distance between segments p1p2 and q1q2 (cm)."""

    def point_seg(pt, a, b):
        ax, ay = a
        bx, by = b
        px, py = pt
        dx, dy = bx - ax, by - ay
        L2 = dx * dx + dy * dy
        if L2 == 0:
            return math.hypot(px - ax, py - ay)
        t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / L2))
        return math.hypot(px - (ax + t * dx), py - (ay + t * dy))

    candidates = [
        point_seg(p1, q1, q2),
        point_seg(p2, q1, q2),
        point_seg(q1, p1, p2),
        point_seg(q2, p1, p2),
    ]

    # proper intersection => 0
    def orient(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    o1, o2 = orient(p1, p2, q1), orient(p1, p2, q2)
    o3, o4 = orient(q1, q2, p1), orient(q1, q2, p2)
    if ((o1 > 0) != (o2 > 0)) and ((o3 > 0) != (o4 > 0)):
        return 0.0
    return min(candidates)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--map-json", required=True)
    ap.add_argument("--nav-bin", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--border-cm", type=float, default=BORDER_CM,
                    help="border proximity threshold (cm); doorways need >25")
    args = ap.parse_args()

    raw = json.loads(Path(args.map_json).read_text())
    tiles = raw.get("tiles") or []
    tw = float(raw.get("tile_width_cm") or 0.0) or 1.0
    th = float(raw.get("tile_height_cm") or 0.0) or 1.0

    # Map local tile polys to the .nav.bin global order (parse_nav appends in
    # tile order, so a running counter is exact).
    tile_polys, tile_verts, global_off = [], [], 0
    for t in tiles:
        verts = [
            (t["verts"][i], t["verts"][i + 1], t["verts"][i + 2])
            for i in range(0, len(t["verts"]), 3)
        ]
        polys = t.get("polys") or []
        tile_polys.append((int(t["tx"]), int(t["ty"]), int(t.get("layer") or 0), polys))
        tile_verts.append(verts)
        global_off += len(polys)
    # global polygons from the bin (single source of truth for ordering)
    import struct

    b = Path(args.nav_bin).read_bytes()
    if b[:8] != b"TAT2NAV1":
        raise SystemExit("bad nav magic")
    _v, nv, npoly, _nl = struct.unpack_from("<IIII", b, 8)
    off = 24 + 12 * nv
    gverts = [struct.unpack_from("<iii", b, 24 + 12 * i) for i in range(nv)]
    gpolys = []
    for _ in range(npoly):
        n = b[off]
        off += 1
        gpolys.append([struct.unpack_from("<H", b, off + 2 * k)[0] for k in range(n)])
        off += 2 * n
    assert len(gpolys) == sum(len(p) for _, _, _, p in tile_polys), "poly order mismatch"

    def centroid(poly):
        pts = [gverts[i] for i in poly]
        return (
            sum(p[0] for p in pts) / len(pts),
            sum(p[1] for p in pts) / len(pts),
            sum(p[2] for p in pts) / len(pts),
        )

    gcent = [centroid(p) for p in gpolys]
    # index: tile -> global poly ids
    tile_ids = []  # (tx, ty, layer, ids) — duplicates per (tx,ty) are real layers
    gid = 0
    for tx, ty, layer, polys in tile_polys:
        tile_ids.append((tx, ty, layer, list(range(gid, gid + len(polys)))))
        gid += len(polys)

    links = set()
    checked = 0
    for ti, (tx, ty, layer, ids) in enumerate(tile_ids):
        for tj, (ux, uy, ulayer, nb) in enumerate(tile_ids):
            if tj == ti or ulayer != layer:
                continue
            if abs(ux - tx) > 1 or abs(uy - ty) > 1:
                continue
            if (ux, uy) == (tx, ty):
                continue
            if True:
                for a in ids:
                    ca = gcent[a]
                    for b in nb:
                        cb = gcent[b]
                        if (
                            abs(ca[0] - cb[0]) > PREFILTER_CM
                            or abs(ca[1] - cb[1]) > PREFILTER_CM
                        ):
                            continue
                        if abs(ca[2] - cb[2]) > MAX_DZ_CM:
                            continue
                        checked += 1
                        pa = [gverts[i] for i in gpolys[a]]
                        pb = [gverts[i] for i in gpolys[b]]
                        best = min(
                            seg_dist2(
                                (pa[i][0], pa[i][1]),
                                (pa[(i + 1) % len(pa)][0], pa[(i + 1) % len(pa)][1]),
                                (pb[j][0], pb[j][1]),
                                (pb[(j + 1) % len(pb)][0], pb[(j + 1) % len(pb)][1]),
                            )
                            for i in range(len(pa))
                            for j in range(len(pb))
                        )
                        if best <= args.border_cm:
                            links.add((min(a, b), max(a, b)))
    out = {
        "schema": "tat2.dump2.nav_tlinks/1",
        "map_json": str(args.map_json),
        "nav_bin": str(args.nav_bin),
        "params": {
            "border_cm": BORDER_CM,
            "max_dz_cm": MAX_DZ_CM,
            "prefilter_cm": PREFILTER_CM,
        },
        "counts": {
            "tiles": len(tiles),
            "polys": len(gpolys),
            "pairs_checked": checked,
            "links": len(links),
        },
        "links": sorted(links),
    }
    dest = Path(args.out)
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_text(json.dumps(out))
    print(f"wrote {dest}: links={len(links)} checked={checked} polys={len(gpolys)} border={args.border_cm}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
