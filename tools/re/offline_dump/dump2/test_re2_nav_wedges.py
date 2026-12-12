#!/usr/bin/env python3
"""RE-2 regression tests: door/clue nav wedges (REPORT 2026-12-11).

Wedge 1 (vault door path_polys=0): nav_doorlinks matched door polys in the
raw UE frame while nav centroids are in Recast (x,z,-y) frame, so 115/178
doors found 0 polys and the generated links bridge wrong polys.
Wedge 2 (clue walker 365.7cm stall): live_actors.nav_load strides offmesh
links at 30 B/record (actual 32 B), corrupting all but link 0, and
nav_adjacency never wires the authored offmesh links at all (largest
component 1302 vs 2771 polys with them) -> A* routes through door cuts
whose centroid hops cross walls.

Run: python3 /tmp/opencode/test_re2_nav_wedges.py
"""

import importlib.util
import json
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
fails = []


def check(name, cond, detail=""):
    print(("PASS " if cond else "FAIL ") + name + (" | " + detail if detail else ""))
    if not cond:
        fails.append(name)


def load_mod(rel, name):
    spec = importlib.util.spec_from_file_location(name, ROOT / rel)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


# --- Wedge 2a: nav_load link stride ---------------------------------------
la = load_mod("tools/re/offline_dump/dump2/live_actors.py", "live_actors_re2")
mesh = la.nav_load(str(ROOT / "game/data/generated/nav/old_manor.nav.bin"))
links = mesh["links"]
check("nav_load link count == 64", len(links) == 64, f"got {len(links)}")
sane = all(abs(v) < 200000 for lk in links for pt in (lk["a"], lk["b"]) for v in pt)
check(
    "all offmesh endpoints sane (|v|<200000)",
    sane,
    f"link1={links[1]['a'] if len(links) > 1 else None}",
)
check(
    "link0 == authored ((-8544,1000,-2100),(-8144,1000,-2100))",
    links[0]["a"] == (-8544, 1000, -2100) and links[0]["b"] == (-8144, 1000, -2100),
    f"got {links[0]['a']} {links[0]['b']}",
)

# --- Wedge 2b: adjacency must include authored offmesh links --------------
adj, cent = la.nav_adjacency(mesh)
seen = set()
sizes = []
for i in range(len(cent)):
    if i in seen:
        continue
    stack = [i]
    seen.add(i)
    c = 0
    while stack:
        u = stack.pop()
        c += 1
        for w in adj[u]:
            if w not in seen:
                seen.add(w)
                stack.append(w)
    sizes.append(c)
largest = max(sizes)
# Directed wiring (60 bidir + 4 one-way authored): largest component 2761
# vs 1302 edge-only / 765 components pre-fix. Threshold 2700 keeps the 4
# one-way direction exclusions honest (undirected would read 2771).
check(
    "edge+offmesh largest component >= 2700 (offmesh wired)",
    largest >= 2700,
    f"largest={largest} components={len(sizes)}",
)

# --- Wedge 1: doorlinks frame ---------------------------------------------
out = Path("/tmp/opencode/re2_doorlinks_test.json")
r = subprocess.run(
    [
        sys.executable,
        "tools/re/offline_dump/dump2/nav_doorlinks.py",
        "--levels-dir",
        "game/data/generated/levels/OldManor",
        "--nav-bin",
        "game/data/generated/nav/old_manor.nav.bin",
        "--out",
        str(out),
    ],
    cwd=ROOT,
    capture_output=True,
    text=True,
)
check("nav_doorlinks runs", r.returncode == 0, (r.stdout + r.stderr).strip()[-200:])
if r.returncode == 0:
    d = json.loads(out.read_text())
    check("doorlinks schema", d.get("schema") == "tat2.dump2.nav_doorlinks/1")
    vaults = [x for x in d["doors"] if x["class"] == "BP_VaultDoor_Sliding_C"]
    check(
        "all 3 vault doors find polys in nav frame",
        len(vaults) == 3 and all(x["polys"] > 0 for x in vaults),
        f"vaults={vaults}",
    )
    # Honest criterion: the frame fix moves WHICH doors match, not the
    # count — 124/178 door actors genuinely sit >400cm from any nav poly
    # (measured nav-frame), so with_polys=54 < buggy-frame 63 is expected.
    # The bug was matching the WRONG polys (and 0 for 2/3 vaults).
    check(
        "door frames are nav coords (x,z,-y)",
        all(x["door"] == [x["door"][0], x["door"][1], x["door"][2]] for x in vaults)
        and {tuple(x["door"]) for x in vaults}
        == {(8294, 2350, -1000), (-5500, 950, 700), (-9680, 450, -4200)},
        f"vault doors={[x['door'] for x in vaults]}",
    )

print(f"RESULT fails={len(fails)} {fails}")
raise SystemExit(1 if fails else 0)
