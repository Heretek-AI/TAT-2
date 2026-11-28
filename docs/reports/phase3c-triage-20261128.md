# Phase 3C triage — correcting the played-route root causes (2026-11-28)

**Scope.** Docs-only. This note replaces the root-cause classification in
[`docs/HANDOFF_NEXT_AGENT.md`](../HANDOFF_NEXT_AGENT.md) §3
(`HANDOFF_NEXT_AGENT.md:62-70`), which states:

> **S12**: authored spawn settles at y **23.1585** vs dressing floor **25.0**.
> **S13**: local safe-room area only **5.81 m**; KF16 car **128.7 m**, KF15 alley **153.4 m**.
> **S06**: ledger `Area3D` 0.89 m above the floor; walk reach **1.9348 m** vs **1.75 m**.
> **S19/S20/S22/S23**: NPCs **85.4–150.7 m** (nearest 85.4 m; 0 within 30 m).
>
> These are content/placement defects, not driver/scorer defects.

Only **S12** is a content/spawn-selection defect. **S06** is a metric defect in
the port's own reach gate, **S13** is mostly a driver-instrument defect, the
**NPC** claim is a probe-anchor + spawn-selection artifact, and **three of the
four KF27 "beam material" failures** are pose/projection. No code, test,
generated data or gate file is touched by this note.

**Evidence base.** A committed clean-tree run of the continuous route driver at
`1f3a50d` (`docs/reports/logs/p0b-route-driver/cleanout_route/manifest.json`,
committed in `5eb96cf` — that file exists only on the blocked route branch, not
in the base tree, so it is read with `git show 5eb96cf:…`; manifest
`git.dirty=false`, `git.sha=1f3a50d…`, `route_claim=none`) plus the authored
level records under `game/data/generated/levels/` and the extracted raw actor
JSON under `extracted/json/Maps/`. Line numbers for `build/qa/route_driver.gd`
refer to the file **at `1f3a50d`** (the branch version, 1,482 lines); the
base-branch copy is the older 530-line segment. Recomputed geometry below is
arithmetic on those records and is labelled as recomputation, not a new engine
run.

---

## 1. S06 — the ledger is authored on the desk; the reach is measured feet → Area3D origin

**Classification: instrument/metric defect (not content).** The ledger is
exactly where the authored game puts it.

| Claim | Evidence |
|---|---|
| The ledger is an authored open book **on the rolltop desk** | `SM_OpenedLedger` at `(-2.056, 40.883, 267.367)` in `game/data/generated/levels/ThievesDenTest/ThievesDenTest_P.tatlevel.json`; the desk is `SM_DeskModular` / `SM_DeskVariant_F1` at `(-2.1069, 40.1314, 267.1571)` in `game/data/generated/levels/ThievesDen/ThievesDen_Geo.tatlevel.json`. The loader collects it by mesh name: `level_loader.gd:3867-3869` (`if "openedledger" in low_mp … led_arr.append(prop_pos)`). |
| The port adds a **+0.12 m** lift to the authored position | `game/src/missions/mission_controller.gd:1497-1498` — `ledger_pos = (ledger_positions[0] as Vector3) + Vector3(0.0, 0.12, 0.0)`. Area3D origin = `41.0028` (`40.8828 + 0.12`). |
| The Area3D is a **1.6 m sphere** whose *origin* sits on the desk top | `mission_controller.gd:1504-1513` (`ledger_area.position = ledger_pos`, `lsph.radius = 1.6`). |
| The reach gate measures **feet → Area3D origin, in 3D, against 1.75 m** | `game/src/player/thief_character.gd:2512` — `var d: float = global_position.distance_to(node3d.global_position)`; `best_d` initialised to `INTERACT_RANGE` at `:2507`; `INTERACT_RANGE = 1.75` at `:136`; the same origin/target is reused by the hold path at `:2684-2689` (`_hold_target_reachable` → `_interactable_point` at `:2560`). |
| Measured stall | cleanout manifest **S06** evidence: leg `frames=900`, `start=(-3.3426, 40.1179, 270.8813)`, `end=(-3.1178, 40.1179, 268.7325)`, `reason="frame_budget"`; `area=(-2.0558, 41.0028, 267.3667)`, `dist_m=1.9348`. |

The 3D distance charges the **0.8849 m** vertical offset from the player's feet
to the Area3D origin (`41.0028 − 40.1179`) that a horizontal, capsule-based
reach would not: 0.12 m of it is the port's own lift
(`mission_controller.gd:1498`) and the rest is the authored open book standing
above the floor. The authored 1.75 m is the UE
`TATInteractionTargeterComponent.MaxInteractionRange` (`thief_character.gd:136`);
the port charges the prop's *centre* storage point instead of the interactable's
surface. That is a metric defect: the same authored table and the same authored
ledger position are the content, and the fix is
`global_position + UP * body_height_m() * 0.5` (the S06 lane, spec `s06-reach`).

**The driver's direct line hits the office chair.** The driver walks a straight
line from the post-telescope pose `DEN_TELE_APPROACH_XZ = Vector2(-3.40, 270.90)`
(`build/qa/route_driver.gd:74` at `1f3a50d`) to the Area3D XZ via
`_approach_area()` (`route_driver.gd:509-533`). The authored
`SM_OfficeChair` is at `(-2.6172, 40.1177, 268.1881)` with basis
`[-0.88267, 0, 0.46999, 0, 1, 0, -0.46999, 0, -0.88267]`
(`ThievesDen_Geo.tatlevel.json`). Its world footprint under that basis is
`x −3.248…−1.989`, `y 40.115…41.489`, `z 267.580…268.803` — the GLB POSITION
bounds transformed by the level basis/pos (recomputed here to within 4 mm on x
and exactly on y/z). The four authored `mesh_collision` boxes fill the walkable
band `z 267.704…268.808`, top `y 41.473`, through the port transform.

- The scout's measurement is **0.26 m off the line**.
- Recomputed here from the manifest leg start `(-3.3426, 270.8813)` to the
  Area3D XZ `(-2.0558, 267.3667)`: the chair **centre is 0.2446 m** off that
  line, and the line reaches the chair's near edge at
  `(270.8813 − 268.803) / (270.8813 − 267.3667) ≈ 59 %` of the leg — **~2.21 m
  from the start**, not 0.97 m. The 0.26 m and 0.2446 m readings differ only by
  endpoint convention (centre vs AABB edge, 0.245–0.247 m), so the scout's
  0.26 m is confirmed within ~1.5 cm.
- The body stalls at **2.15 m** along that 3.74 m leg, i.e. just short of the
  chair's near edge with its capsule — which is why the leg exhausts its
  900-frame budget ~1.93 m from the Area3D.

So S06 has **two** independent causes: the 3D feet→origin metric (0.8849 m of
desk height) *and* a straight-line driver path through the chair. Neither is a
content defect; the ledger, the desk and the chair are all where the extracted
level authors them.

---

## 2. S13 — 5.811 m is the best of eight 6 m probes, and the follow leg aborted on its own climb rule

**Classification: instrument defect (at least partly); the gap to the street is
real and still unmeasured past one aborting leg.**

The driver's `_street_attempt()` (`build/qa/route_driver.gd:1301-1360` at
`1f3a50d`) does not measure a room. It:

1. probes **eight compass directions with a 6 m target**,
   `target = start + dir * 6.0`, 150 frames each, walking back to the start
   between probes (`:1306-1321`);
2. keeps the best net displacement as `best_probe_m`;
3. follows that heading with a single 60 m / 900-frame leg
   (`follow = await _drive_to(player, target2, 900, true)`, `:1325`);
4. records the net displacement and the distances to `STREET_CAR_POS` /
   `STREET_ALLEY_CENTER` (`:1328-1329`).

Measured evidence (cleanout manifest, S13 `evidence`):

| Field | Value |
|---|---|
| `best_probe_m` | **5.811** — the **270° probe** (`dir [-1,0]`, `moved_m 5.811`, end `(121.2292, 23.1089, -3.5301)`) out of eight probes whose target was 6.0 m |
| `moved_m` (net after the follow) | **0.4208** |
| `follow` | `ok=false`, `frames=21`, `reason="vertical_climb_abort"`, `climb_m=**-0.9147**` |
| `distance_to_kf16_car_m` / `distance_to_kf15_alley_m` | **128.669** / **153.3734** (from the stalled end pose, not from a room boundary) |

`_drive_to()` accepts an `abort_climb` flag and aborts on **any** vertical
delta larger than `MAX_CLIMB_ABORT_M = 0.9`
(`route_driver.gd:70`; the check is `:331-334`:
`if abort_climb and absf(pos.y - start.y) > MAX_CLIMB_ABORT_M`). The follow leg
inherits `abort_climb=true` from the probe loop and dies after 21 frames on a
**0.9147 m drop** — 1.5 cm past the tolerance. So "5.81 m local area" is
actually "the best of eight 6 m probes, plus a follow leg that a −0.9 m drop
rule cancelled almost immediately".

**The driver has no authored door/catwalk waypoint chain.** The S13 beat record
carries `"waypoints": []` (`route_driver.gd:1338`) and the recorded reason says
so (`:1353`: "… no authored door/catwalk waypoint chain in the driver warms the
route beyond this room"). Nothing in the driver consumes the authored
`swinging_doors` leaves or the map's catwalk/street graph, so it cannot warm the
route out of the safe-room complex even where a door exists. That is a driver
capability gap, not a missing wall.

What is **not** proven either way: how far the body can actually get once the
drop tolerance and the waypoint chain are fixed. The 128.7 / 153.4 m figures are
distances from a stalled pose 0.42 m from the spawn, not from a walked route, so
they must not be quoted as "the room is 128 m from the street".

---

## 3. NPC — the probe measures from the spawn with a 30 m rule; the constable is in the Lounge, the S19/S20 markers are not selected

**Classification: probe anchor + spawn-selection artifact. No NPC is moved, and
none needs to be.**

`game/tests/probe_route_npcs.gd` measures every guard and civilian against **the
player spawn**:

- `:31-33` — `## The staged route's engagement radius. A guard 30 m away or more is not on the route's traversal…` / `const NPC_REACH_M: float = 30.0`;
- `:87` — `var anchor: Vector3 = player.global_position`;
- `:107` / `:120` — `var d: float = g.global_position.distance_to(anchor)` (civilians likewise), `in_range` counted at `d <= NPC_REACH_M` (`:110`, `:123`).

That is a spawn-distance diagnostic, not a per-beat reach test. Its output
(`docs/reports/phase3-played-route-instruments.md:103-113`) is
`guards=4 civilians=3 nearest_m=85.4 in_range_30m=0 max_m=150.7` and
`unreachable_beats=S19,S20,S22,S23`.

The authored and live records say the population is in the Lounge and the
markers exist:

| Fact | Evidence |
|---|---|
| `C_20` is the authored Lounge constable at `(43.7149, 27.05, -26.2188)` | `game/data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json`, marker/actor/spawn element `BP_MissionSpawner_Character_C_20` (`BP_MissionSpawner_Character_C`). Repeated in a QA comment at `build/qa/p0b_capture.gd:63-64`. |
| The live Novice Contract-2 run spawns `Guard_3` at `(44.201, 26.016, -25.066)` — i.e. **on** `C_20` (1.6 m from the marker) | `docs/reports/phase3-played-route-instruments.md:105` (`ROUTE_NPC guard id=Guard_3 pos=(44.201,26.016,-25.066) dist_anchor=85.4`). |
| The S19/S20 candidate markers exist | `C_32 (9.3274, 28.0991, 8.8181)`, `C_90 (19.153, 21.6072, 28.8857)`, `C_80 (9.45, 28.5, -78.55)`, `C_78 (0.35, 28.95, -75.15)` — all `BP_MissionSpawner_Character_C_*` in `Guildhall_Gameplay.tatlevel.json`. |
| The Novice set takes 4 guards, which is a **PORT_DECISION**, not authored data | `game/src/missions/mission_controller.gd:4026-4035` (`# PORT_DECISION: 4 Novice / 6 Thief / 8 Master Thief … must not be described as authored`, `limit = 4`). |
| Eligibility is the authored **10–120 m annulus** from the contract anchor **plus** a guard `SpawnBucket` | `mission_controller.gd:4036-4037` (comment) and `:4083`; enforced in `game/src/missions/guard_placement.gd:30-31` (`SPAWN_MIN_M = 10.0`, `SPAWN_MAX_M = 120.0`) and `:76-80` (`eligible_spawn`). |

Consequence: with a 4-guard cap and the annulus, the Lounge cluster plus the
other three live guards fill the Novice set and **none** of `C_32 / C_90 / C_80 /
C_78` is selected, so S19 (portico) and S20 (terrace) read "nearest 85.4 m".
That is a selection/count decision to record, not a placement bug — and the
4/6/8 counts stay labelled `PORT_DECISION` (owner open, not changed this wave).

`C_20` sits ~5–6 m from the staged S22 parlor pose. **H1, not verified as a
coordinate**: the S22 beat is `deferred` and carries no pose in either capture
route (`build/qa/p0b_route.gd:249-255`; `staged: false` in
`docs/reports/logs/p0b-route/route2-clean/manifest.json` "S22"), so the ~5–6 m
is the scout's estimate from the Lounge/parlor arrangement, not a measured
anchor. What *is* measured is that the constable is on the authored Lounge
marker (above) and that the probe's 85.4 m is the **spawn** distance
(`probe_route_npcs.gd:87,107`). The per-beat anchors (`dist_to_beat`) are the
fix, and `S22/S23` belong in the reachable class via `C_20`; `S19/S20` are the
honest selection gap — not "unreachable".

No NPC is moved under any reading of this note.

---

## 4. KF27 — three of the four "beam material" failures are pose/projection; only `core_neutral` is material/exposure

**Classification: pose/projection for `beam_row_band`, `one_band`,
`glow_falloff`; material/exposure for `core_neutral`. No GPU work in this note.**

`docs/reports/phase3-gpu-20261128.md:96-141` records the wide pose at **5/9**
with the failing terms `beam_row_band` (peak 38.80 %), `one_band` (6 bands),
`glow_falloff` (+17.50/+17.54 %) and `core_neutral` (core saturation p95 88),
and reads all four as beam material. The pose itself
(`build/qa/p0b_capture.gd:99-112`) puts the eye at `(17.1, 29.7, -52.3)` —
**2.72 m from a second powered beam**:

| Fact | Value | Evidence |
|---|---|---|
| `C_55` is a powered `BP_Detector_LightBeam_C` at `(19.1344, 29.75, -54.1)` | distance from the wide eye **2.7169 m** | actor record in `game/data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json`; distance recomputed from the pose in `p0b_capture.gd:106` |
| `C_55` projects at **15.44 % / 38.73 %** of the frame | the scout's 15.4/38.7 | recomputed with the same pinhole convention the report uses: the same model reproduces the report's `C_107` projection **18.03 % / 39.97 %** vs the report's "independent projection 18.03 %/40.0 %" (`phase3-gpu-20261128.md:134-136`) |
| `C_107` is viewed **end-on** from the wide eye | eye→card ray is collinear with the card's authored axis, `abs(dot) = 0.9999` | `C_107` at `(23.2717, 29.7633, -57.3985)` with basis X `(0.76604, 0, −0.64279)` (`Guildhall_Gameplay.tatlevel.json`); `p0b_capture.gd:100-106` places the eye 8.005 m along that axis. The scout's "dot **−0.983**" is the same near-collinear reading under a different sign/normal convention; this note could not reproduce −0.983 to 3 d.p. (**not verified** at that precision — the measured magnitude is 0.9999). |

Consequences for the four failing terms:

- `one_band` (6 bands) and `beam_row_band` (peak 38.80 %) are measured on the
  combined luma of **two overlapping beams** in one frame; the near `C_55` beam
  at 15.4/38.7 contributes its own bands and luma rows into the same ROI, so the
  wide pose cannot be scored as a single-band contract while it stands 2.7 m
  from a second emitter.
- `glow_falloff` (+17.50/+17.54 %) is dominated by that near emitter's own
  falloff in frame, not by the `MI_LightBeam_SM` additive path's falloff at
  8 m.
- `core_neutral` (core saturation p95 **88** vs the 60 tolerance;
  `docs/reports/logs/phase3-gpu/kf27_wide_rescore.txt`, `core_sat_p95=88`) is
  the one term that is genuinely a **material/exposure** reading — though H1:
  the clipped/blown core may also include the near emitter's core, which a clean
  pose would separate.

So the "four beam-material failures" is really **one material term plus three
framing artifacts of a derived pose**. The correct next step is a pose that
does not sit on top of a second powered beam (or a mask that excludes it), not
a shader change. `MI_LightBeam_SM` stays the deliberate
`tat_beam.gdshader` exception (T2-04-C); the three `StandardMaterial3D`
negative controls must not be deleted.

---

## 5. S12 — the one real defect: the safe-room spawn is the wrong authored start

**Classification: confirmed content/spawn-selection defect (selection data is
dropped by the producer; dressing is anchored to the assumed floor).**

### 5.1 What the body does

From the cleanout manifest S12 evidence:

| Field | Value |
|---|---|
| `player_y_at_spawn_settle` | **23.1588** |
| `floor_under_player_settle` | **23.1585** (ray downward from the settled body) |
| `floor_under_lantern` | **25.0** (ray downward under the lantern) |
| `player_to_lantern_3d_m` | **3.6406**; interact point 3.92 m |
| approach leg | `start=(127.2747, 23.1588, -5.3296)`, `end=(127.0609, 23.1595, -3.6214)`, `frames=32` |

The lantern is built at `y 26.6` (`safe_room_dressing.gd` anchor + 1.6 m), so a
body on a 23.16 floor is 3.64 m from it — outside the 1.75 m reach. S12 is
`blocked`.

### 5.2 The 25.0 is not a floor over this spawn

- `game/src/missions/safe_room_dressing.gd:41-44` sets
  `WALL_ANCHOR = Vector3(126.29, 25.0, -2.28)` and its comment claims "the floor
  (`GB_Floor_6x6`, top 25.0) sets the base" (`:42-43`). That comment is wrong.
- The only floor mesh under the Area6 start is `GB_Floor_6x6` at
  `(124.725, 22.659, -2.345)` in
  `game/data/generated/levels/Guildhall/Guildhall_P.tatlevel.json`. With its
  1 m section its top is **23.159**, which is exactly the measured
  `floor_under_player_settle 23.1585`.
- A scan of every mesh within 12 m of the Area6 spawn
  (`Guildhall_P` + `Guildhall_PeripheryA`) finds **no floor-family mesh authored
  at y = 25.0**. The only meshes at y = 25.0 in that neighbourhood are the
  `SM_Urban_Ext_Wall_4x6` / `SM_Urban_Ext_Wall_2x6` wall ring
  (`Guildhall_PeripheryA.tatlevel.json`). The 25.0 that the ray under the lantern
  returns therefore cannot be a room floor; the s12-spawn lane's 10×10 ray grid
  attributes it to the top of that `SM_Urban_Ext_Wall_4x6` ring, which this note
  treats as **H1 pending that lane's probe log** — what is independently
  verified here is the absence of any floor mesh at 25.0 and the 23.159 floor
  under the body.

Either way the port must not invent a floor at 25.0. The dressing anchor is
1.84 m above the floor the body actually lands on.

### 5.3 The authored starts and the dropped link

| Fact | Evidence |
|---|---|
| Authored Area6 start `TATSafeRoomPlayerStart_0` = **`(127.2747, 25.4694, -5.3296)`** with **`AreaIndex: 6`** | `game/data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json`; raw `extracted/json/Maps/Guildhall/Guildhall_Gameplay.json` (`TATSafeRoomPlayerStart_0`, `Properties.AreaIndex = 6`, `CollisionCapsule.RelativeLocation = (12727.469, −532.9646, 2546.9434)` cm). |
| The **only** authored `BP_TATSafeRoom` in a Guildhall sublevel is `Guildhall_P`'s `BP_TATSafeRoom_C_0` at `(-9.9203, 24.8418, 79.0072)`, class `BP_TATSafeRoom_DEPRECATED_C` | `game/data/generated/levels/Guildhall/Guildhall_P.tatlevel.json`; raw `extracted/json/Maps/Guildhall/Guildhall_P.json`. (A second instance exists only in the developer gym map `Developers/JCamera/Maos/CluesSpawner_Gym`, not a playable map.) |
| That actor is **linked** to the P-level start `TATSafeRoomPlayerStart_0` at **`(-15.109, 26.1198, 82.7748)`** and carries **`SafeRoomIndex: 6`** | raw `Guildhall_P.json`: `Properties.SafeRoomPlayerStart = TATSafeRoomPlayerStart'Guildhall_P:PersistentLevel.TATSafeRoomPlayerStart_0'`, `Properties.SafeRoomIndex = 6`; the marker is present in the generated level as class `TATSafeRoomPlayerStart` at `(-15.109, 26.1198, 82.7748)` (`Guildhall_P.tatlevel.json`). |
| The producer **drops both fields**: generated markers/actors carry only `name/class/pos/basis/scale` | `tools/parse_tables.py:3077-3090` (the generic actor dict literal — no `SafeRoomIndex`); the generated `BP_TATSafeRoom_C_0` record has no index (`Guildhall_P.tatlevel.json`). |
| The loader keeps only position + basis + class for a `PlayerStart` | `game/src/core/level_loader.gd:3896-3904` (`player_spawns.append(p)`) and `:3909-3914` (`player_spawn_transforms` with `pos`/`basis`/`name`/`class`). |
| The mission picks the **first authored start that has a floor** and adds +1.0 m | `game/src/missions/mission_controller.gd:3684-3698`: iterates `player_spawn_transforms`, `intersect_ray(tp + UP*1.0 → tp − 6.0*UP)`, `break` on the first hit, `spawn = pos + Vector3(0, 1.0, 0)`. |

So the two records both claim index 6: Area6 in `Guildhall_Gameplay` and the
room the `BP_TATSafeRoom` actually owns in `Guildhall_P`. With the index gone
the selector takes whichever start answers a floor ray first — Area6 — and the
dressing is then built around (and above) it.

Also worth recording: the branch `FIDELITY_GAPS` entry calls the authored start
`y 26.4694`. That is the **spawn** height (`25.4694 + 1.0`, `mission_controller.gd:3698`),
not the authored start; the authored start is `25.4694`.

### 5.4 The distances collapse at the linked start

KF15 alley / KF16 car constants as the driver holds them:
`STREET_CAR_POS = Vector3(19.0, 18.5304, 66.3382)` and
`STREET_ALLEY_CENTER = Vector3(-5.6, 24.46, 73.5)`
(`build/qa/route_driver.gd:85-86` at `1f3a50d`). XZ distances, recomputed:

| From | KF16 car | KF15 alley |
|---|---|---|
| P-level start `(-15.109, 82.7748)` — the `BP_TATSafeRoom`-linked start | **37.9 m** | **13.3 m** |
| Area6 start `(127.2747, −5.3296)` | 129.8 m | 154.5 m |
| the driver's stalled end `(126.8463, −3.8394)` (manifest) | **128.669 m** | **153.3734 m** |

That is the acceptance evidence for the S12 hypothesis: from the start the
`BP_TATSafeRoom` actually owns, KF15/KF16 are 13.3 / 37.9 m, not 153 / 129 m.

### 5.5 KF16 car identity — open

The driver's `STREET_CAR_POS (19, 66)` is a **truck**, not obviously the KF16
car: `SM_Automobile_Engine_TruckA (18.3626, 19.4715, 66.3828)`,
`SM_Automobile_Wheels_Solo_Truck (17.9033, 18.5304, 66.4149)`,
`SM_Automobile_Truck_BackA (21.5131, 18.554, 66.1625)` in
`Guildhall_PeripheryA.tatlevel.json`. A saloon-style car sits at
`(80.99, −6.19)`: `SM_Automobile_Engine_C (81.06, 19.57, −5.52)` +
`SM_Automobile_Wheels_A (80.99, 18.55, −6.20)` + `SM_Automobile_Lights_C`.
Which one the official KF16 frame shows is **not proven**; the A/B against the
official KF14/KF16 reference is still to be run. Marked open — do not claim the
car identity.

---

## 6. Summary table

| Beat | Handoff (§3) | Corrected classification | Root cause | Defect class |
|---|---|---|---|---|
| S06 | "ledger Area3D 0.89 m above the floor; reach 1.9348 vs 1.75" | ledger is authored **on** the desk; 0.8849 m is the 3D feet→Area3D-origin metric; the straight driver line also hits the office chair 0.26 m off it (near edge at ~59 % / 2.21 m) | `thief_character.gd:2512` + `INTERACT_RANGE` 1.75 (`:136`); chair footprint from the level record + GLB bounds; manifest S06 | metric + driver path — **not content** |
| S13 | "local safe-room area only 5.81 m" | 5.811 m is the best of **eight 6 m probes**; the follow leg aborted after 21 frames on a **−0.9147 m** drop (`MAX_CLIMB_ABORT_M = 0.9`); no authored door/catwalk waypoint chain (`waypoints: []`) | `route_driver.gd:70,321-334,1301-1360` at `1f3a50d`; manifest S13 | instrument — **at least partly**; actual reach unmeasured |
| NPC | "85.4–150.7 m, 0 within 30 m" | probe measures from the **spawn** with a 30 m rule; `C_20` is the authored Lounge constable `(43.7149, 27.05, −26.2188)`; live `Guard_3` spawns on it; `C_32/C_90/C_80/C_78` exist but the **Novice 4-guard PORT_DECISION + 10–120 m annulus** selects none | `probe_route_npcs.gd:31-33,86-90`; `mission_controller.gd:4026-4037,4083`; `guard_placement.gd:30-31,76-80` | probe anchor + selection — **no NPC moved** |
| KF27 | "four failing terms are beam material" | `beam_row_band`, `one_band`, `glow_falloff` are pose/projection (a second powered beam `C_55` 2.72 m from the wide eye projects 15.4/38.7; `C_107` end-on); only `core_neutral` is material/exposure | `p0b_capture.gd:99-112`; `Guildhall_Gameplay.tatlevel.json`; `kf27_wide_rescore.txt` | pose/projection ×3 + **1 material term** |
| S12 | "authored spawn settles 23.1585 vs dressing floor 25.0" | 25.0 is **not a floor**: the only floor under Area6 is `GB_Floor_6x6` top **23.159**; the authored Area6 start is `(127.2747, 25.4694, −5.3296)`; the `BP_TATSafeRoom` link points to the P-level start `(−15.109, 26.12, 82.775)` where KF15/KF16 are **13.3 / 37.9 m** (vs 153.4 / 128.7 m) | `safe_room_dressing.gd:41-44`; `mission_controller.gd:3675-3698`; `level_loader.gd:3896-3914`; `parse_tables.py:3077-3090`; raw `AreaIndex`/`SafeRoomIndex` | **confirmed content/spawn-selection** |

**Handoff §3 sentence to retire:** "These are content/placement defects, not
driver/scorer defects" (`HANDOFF_NEXT_AGENT.md:69-70`). Only S12 is; S06 and
S13 are the port's own instruments, the NPC claim is the probe's anchor plus a
documented 4-guard selection decision, and most of KF27 is a derived pose.

---

## 7. Open / not verified

1. **S06 chair**: 0.26 m is confirmed to ~1.5 cm; the exact 0.26 m is the
   scout's endpoint convention. The chair's *own* blocking footprint is the GLB
   bounds through the level basis (`x −3.248…−1.989`, `y 40.115…41.489`,
   `z 267.580…268.803`), with the near edge entered at ~59 % of the leg.
2. **KF27 `C_107` dot −0.983**: the end-on reading is verified (`abs(dot) = 0.9999`
   against the card's authored axis); the exact −0.983 (sign/normal convention)
   is **not verified**.
3. **S22 ~5–6 m from `C_20`**: **H1** — S22 is a `deferred` beat with no pose;
   the measured `C_20` identity and the spawn-distance ruler are the verified
   claims.
4. **S12 lantern-XZ wall top**: the 25.0 ray hit is attributed to the
   `SM_Urban_Ext_Wall_4x6` ring; independent confirmation that no floor mesh at
   25.0 exists there is done, the exact hit mesh is the s12-spawn lane's probe
   output (**H1** until that lane's log lands).
5. **KF16 car identity**: open (truck at 19,66 vs car at 80.99,−6.19); the
   official KF14/KF16 A/B is still to be run.
6. **S13 actual reach**: unknown past the aborting follow leg; 128.7 / 153.4 m
   are distances from a stalled pose, not a walked route.
7. Nothing in this note was produced by a GPU/Xvfb/Vulkan run. The only runtime
   numbers quoted are from the committed headless cleanout manifest
   (`1f3a50d`) and the committed KF27 re-score log.

---

## 8. Reproduction

```bash
# The cleanout manifest is committed only on the blocked route branch (5eb96cf),
# not in the base tree, so read it out of that commit.
git show 5eb96cf:docs/reports/logs/p0b-route-driver/cleanout_route/manifest.json \
  > /tmp/opencode/cleanout_manifest.json
# S06 evidence (S06 beat: leg 900 frames, dist_m 1.9348, area y 41.0028)
python3 -c "import json;d=json.load(open('/tmp/opencode/cleanout_manifest.json'));\
print([b['evidence'] for b in d['beats'] if b['id']=='S06'])"
# S13 eight probes + vertical_climb_abort (-0.9147)
python3 -c "import json;d=json.load(open('/tmp/opencode/cleanout_manifest.json'));\
b=[b for b in d['beats'] if b['id']=='S13'][0];print(b['evidence']['best_probe_m'],b['evidence']['follow'])"
# KF27 failing terms
cat docs/reports/logs/phase3-gpu/kf27_wide_rescore.txt
# authored starts and the dropped link
python3 -c "import json;g=json.load(open('extracted/json/Maps/Guildhall/Guildhall_P.json'));\
s=json.dumps(g);i=s.find('SafeRoomIndex');print(s[i-60:i+20])"
```

The driver/scorer symbols above are at
`git show 1f3a50d:build/qa/route_driver.gd`; the base-branch copy at
`build/qa/route_driver.gd` is the earlier `den_telescope` segment and does not
contain `MAX_CLIMB_ABORT_M`, `_street_attempt` or `STREET_CAR_POS`.
