# S12 safe-room A/B — the authored SafeRoom link (Phase 3C, 2026-11-28)

**Scope.** One headless probe boots a real Contract 02 (order 2) Guildhall
mission twice at two authored poses and measures the body, the dressing and the
route landmarks. No content is moved by the A/B itself, no collision is added,
and `route_claim` stays `none`: this is a measurement, not a played route. The
played Cleanout S12 beat is verified by the route-driver lane.

**Probe.** `game/tests/probe_s12_spawn_ab.gd` (committed) uses
`TAT2_SPAWN_OVERRIDE` — a test-only env override in
`mission_controller._spawn_override_position()`; the default path never reads
it. The probe also prints an authored-room fingerprint from the generated
Guildhall rows and the floor mesh under the body.

```bash
flock /tmp/opencode/tat2-godot.lock -c \
  "timeout 900 tools/godot --headless --path game \
     --script res://tests/probe_s12_spawn_ab.gd -- --spawn=area7"
# area6 | area7 | default | x,y,z
```

## 1. The two authored poses

| Pose | Actor | Position (Godot m) |
|---|---|---|
| Area6 start | `TATSafeRoomPlayerStart_0` in `Guildhall_Gameplay`, `AreaIndex 6` (1-based `Area6_PlayerStart`) | (127.2747, 25.4694, -5.3296) |
| Linked start | `TATSafeRoomPlayerStart_0` in `Guildhall_P` (`SafeRoom7_` label), owned by `BP_TATSafeRoom_C_0` (`SafeRoomIndex 6`, **0-based**) | (-15.109, 26.1198, 82.7748) |

The link is two-way in the raw dump: the actor's `SafeRoomPlayerStart` names
the start, and the start's `SafeRoom` names the actor. The linked start sits at
the **Area7** location (the Area7 Gameplay starts are at z 81.7748/83.5748).
Matching `AreaIndex 6` to `SafeRoomIndex 6` selects the wrong Area6 start; the
fix follows the link instead.

## 2. Measured A/B (headless, one mission load per run)

| Measurement | `--spawn=area6` | `--spawn=area7` (linked) | `default` (after fix) |
|---|---|---|---|
| player settle | (127.2747, 23.1588, -5.3296) | (-15.3271, 26.0011, 82.7087) | (-15.3271, 26.0011, 82.7087) |
| floor under player | **23.1585** `GB_Floor_6x6` | **26.0001** `SM_Civic_CornerB_Wall_Ext_2x8` | 26.0001 |
| dressing pos | (-13.3649, 24.4509, 78.842) | same | same |
| player → dressing (3D) | **163.91 m** | **4.60 m** | 4.60 m |
| player → lantern (3D) | 164.45 m | 4.10 m | 4.10 m |
| lantern floor (ray) | 24.4594 | 24.4594 | 24.4594 |
| lantern height above floor | 1.5915 m | 1.5915 m | 1.5915 m |
| min standable reach to lantern | 1.6295 m (0.35 m out) | 1.6295 m | 1.6295 m |
| **KF15 alley XZ** | **154.4985 m** | **13.3946 m** | 13.3946 m |
| **KF16 car XZ** | **129.8448 m** | **38.0308 m** | 38.0308 m |
| nearest NPC from spawn | 84.15 m | 74.30 m (override anchor) | 107.87 m (contract anchor) |
| guards / civilians | 4 / 3 | 4 / 3 | 4 / 3 |

The `--spawn=*` runs are probes: their contract anchor follows the override
pose, so their NPC figure is not a population claim. The `default` run keeps the
authored population on the legacy anchor (§5); the same 4 guards / 3 civilians
are selected as before the spawn move and are simply farther from the new
safe-room room. That is the recorded S19/S20 selection gap, not a placement
change.

Pre-fix reference: the committed Cleanout manifest at `1f3a50d` (read with
`git show 5eb96cf:…/cleanout_route/manifest.json`, `route_claim=none`) records
`player_y_at_spawn_settle 23.1588`, `floor_under_player_settle 23.1585`,
`floor_under_lantern 25.0`, `player_to_lantern_3d_m 3.6406`, and stalled KF15 /
KF16 distances of **153.3734 / 128.669 m**. The 25.0 was not a floor; the only
floor under Area6 is `GB_Floor_6x6` top 23.159.

The linked pose collapses the KF15/KF16 distances by **141.1 m / 91.8 m** and
puts the dressing in the same room as the body (164 → 4.6 m). The lantern sits
**1.5915 m** above the floor under it and the nearest standable point is
**1.6295 m** from the lantern origin (capsule-centre clearance checked), inside
the authored 1.75 m reach.

## 3. Room comparison vs the official KF14 frame

Reference: `docs/reference/clip_1795033698901/clean/KF14_01m15s_saferoom_portal_hud.jpg`
(a first-person look up at the portal: brick wall left, a timber roof truss with
an octagonal gusset plate right, a glowing wall lantern top-left, dark wooden
structure at the bottom). The probe's room fingerprint (generated rows within
8 m of each anchor):

| KF14 subject | Area6 (127.27, 25.47, -5.33) | Area7 linked (-15.109, 26.12, 82.775) |
|---|---|---|
| brick wall (`SM_Urban_Ext_Wall_4x6` + `MI_Urban_Ext_Stone`) | 9 panels | 4 panels |
| oval wall lantern (`SM_WallLightB`) | 1 (`MI_LightsSetD`), authored spot 5.0 lm at (126.2758, 27.1426, -2.4736) | 1 (`MI_LightsSetB`), authored spot **15.0 lm** at (-13.3649, 28.3694, 79.0366) |
| overhead timber cross beams | **0 above the floor** — 6 `SM_CrossBeam_3x3` at y 22.85, i.e. 0.31 m *below* the 23.16 floor | **2 above the floor** — `SM_CrossBeam_3x1` at y 29.26, i.e. 4.81 m above the 24.45 floor |
| floor under the room | concrete `GB_Floor_6x6` top 23.159 | concrete `GB_Floor_6x6` top 24.4509 |
| room contents | grain bags, barrels, crates (a store room); no roof timber | corner block, wall sconce + 15 lm practical, workshop vents/cabling; timber beam row overhead |

**Verdict: H1 confirms on the authored room.** The Area7 room carries the
KF14 brick wall, the wall-lantern+spot arrangement and the overhead timber beam
row; the Area6 room is a concrete store with its cross beams *below* the floor.
The distance collapse (§2) independently rules Area6 out: the reference runs
from the safe room (KF14) to the alley (KF15, 6 s later) and the gate (KF16,
~20 s later), which 154.5 / 129.8 m cannot satisfy but 13.4 / 38.0 m can.

**Residual / H1 limitations (recorded, not faked):**

- The exact KF14 truss/gusset asset is not identifiable by mesh name in the
  generated data; the `SM_CrossBeam_3x1` row is the best authored match.
- The reference's portal/lamp vertical relationship is a perspective read, not
  a measured pose (no GPU capture in this lane). The port anchors the portal
  base to the authored room floor (-13.3649, **24.4509**, 78.842) — the number
  the triage requires — never the invented 25.0.
- The linked start's XZ sits over the top of the `SM_Civic_CornerB_Wall_Ext_2x8`
  corner block (its collision top is 26.0, the authored start is 26.1198, i.e.
  0.12 m above that face), so the settled body stands on that authored block,
  1.54 m above the concrete floor at the lantern wall. This is content, not an
  invented floor, and it means the safe-room start is a one-way 1.54 m drop to
  the floor: the S12 lantern reach itself is measured from the room floor
  (1.6295 m, standable), but the played walk-off belongs to the route-driver
  lane and its climb-abort rule should be checked against this drop.

## 4. KF16 car identity (open in the triage, now recorded)

The driver's `STREET_CAR_POS (19.0, 18.5304, 66.3382)` is the truck assembly:
`SM_Automobile_Engine_TruckA` (18.3626, 19.4715, 66.3828),
`SM_Automobile_Truck_BackA` (21.5131, 18.554, 66.1625),
`SM_Automobile_Wheels_TruckA` (22.3619, 18.5304, 66.1031) and
`SM_Automobile_Wheels_Solo_Truck` (17.9033, 18.5304, 66.4149) in
`Guildhall_PeripheryA`.

The saloon candidate at (80.99, -6.19) is `SM_Automobile_Engine_C`
(81.0558, 19.5674, -5.5228) + `SM_Automobile_Trunk_A` +
`SM_Automobile_Wheels_A` (80.9856, 18.5488, -6.2033) + `SM_Automobile_Lights_C`.

The KF16 arch is the authored `SM_Guildhall_Sign` at (10.04, 25.27, 48.6854)
with the gate/fence run at z ≈ 48.9. XZ distances to that gate:

| Vehicle | XZ distance to the KF16 gate |
|---|---|
| truck (19, 66.34) | **19.56 m** — on the alley→gate axis |
| saloon (81.01, -5.99) | **89.59 m** — adjoins the separate `SM_FenceCWLrgA_Gate` at (80.31, 18.5, 15.69) |

The official KF16 frame's vehicle is a tall boxy cab with a flat windscreen and
two round headlights on a bar, filling the right side at close range, with the
gate ~20 m ahead: the truck. **KF16 reference car = the truck at (19, 66.34);
the driver constant is correct and is not changed.** (The visual read is a
recorded observation, not a GPU measurement.)

## 5. Go/no-go and what landed

**H1 confirmed → the authored link is implemented** (not the fallback):

- `tools/parse_tables.py` preserves `area_index` / `safe_room` /
  `safe_room_index` / `safe_room_player_start` on the marker/actor records.
- `level_loader.gd` carries them into `player_spawn_transforms` and only marks
  `safe_room_linked` when both directions of the link agree (a mismatch warns).
- `mission_controller.gd` selects the linked start (floor ray still required)
  and keeps the contract anchor on the legacy first-with-floor pose
  (`spawn_anchor (127.2747, 23.3085, -5.3296)`), so the 150 m spawn move does
  not re-select guards/loot/clues/escape (E2E a2 stays 22/22 with the Lounge
  `C_20` guard).
- `safe_room_dressing.gd` / `GuildhallSafeRoomFill` re-anchored to the Area7
  room, floor **24.4509**; no floor is added at 25.0 anywhere.
- `probe_p1_safe` 91 checks, `run_tests` suite 20 asserts the link, and this
  report + `docs/reports/spawn-orientation.md` record the change.

**Checks (headless, one Godot at a time):** `check_scripts_compile` 235/0;
`probe_p1_safe` 91/0; `run_tests` `SUMMARY: fails=0` (329 PASS); E2E
`--tier=a2` 22/22; the A/B probe above. The Cleanout route segment
(`build/qa/route_driver.sh --segment=cleanout_route`) is **not run here**: the
base-branch driver only implements `den_telescope` and `route_driver.gd` is
owned by the route-instruments lane, which verifies the S12 beat.
