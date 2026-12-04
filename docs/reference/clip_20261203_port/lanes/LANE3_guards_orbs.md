# LANE 3 — outside guards + searchlight/purple orbs

Repo `heretek-ai/tat-2`, branch `feat/playtest-1203-parity-sweep`
(HEAD `47457a2`, 2026-12-03). Scope tags: `guard-patrol-outside`,
`searchlight-orbs`. No Godot runs were performed (lane constraint);
everything below is static code + generated-data evidence plus python
replication of the pure selection logic, checked against the live port run
log and the pinned gate probes. No files were changed; see §5 for why.

## 0. Verdicts up front

- **(a) The 4 port guards are spawned-but-off-route, working as pinned.**
  Log `TAT-2 guard spawn: selection=parity_approx_layer_bucket eligible=42
  prepared=42 skipped=0 selected=4 from_prepared=4 backfilled=0`
  (`playest-1203.log (run engine log, out-of-tree):361`) replicates exactly (§1). The 4 are
  interior rooms with authored patrols — never on the outside route the
  camera plays, hence zero guards in all 29 PCKFs. Two gates pin this
  outcome (C_20-in-Lounge; S19/S20-must-stay-empty), so the selection must
  NOT be "fixed" — any change breaks the ratchet. Steam concurs: its
  outside is likewise guard-free (`steam-pair-missing`).
- **(b) The port purple discs are discrete small unlit spheres, NOT steam's
  atmospheric orb.** Measured cores: dark violet `(33,23,51)` (PCKF22),
  mauve-grey `(100,74,103)` (PCKF11 giant); red disc dark crimson
  `(47,7,18)` (PCKF27). Steam KF18 is a 2700 px atmospheric haze
  `(88,60,98)` + core — a different authored vista object. Positional +
  colour correspondence leaves slow-ward veil violet
  (`(1.0,0.0746,0.9817)`, activation-dependent) for purple and the
  alarm-eye flash bulb for red; searchlight lenses (grey-blue),
  debug spheres (hidden + white), moonshapes (hidden), escape violet
  (wrong shape/place) and contour quads (near-invisible grey-green
  stencil) are eliminated. Every remaining render path lives in
  `game/src/core/level_loader.gd` (lane-forbidden) or
  `game/src/devices/` (another lane), so per instructions no cross-lane
  fix was made — §3 lists the exact pointers for those lanes.

## 1. (a) Where the 4 selected guards are — replicated, not guessed

Entry points: `game/src/missions/mission_controller.gd:4165` (`_spawn_guards`),
`game/src/missions/guard_placement.gd:76-127`
(`eligible_spawn` + `pick`), producer
`tools/parse_tables.py:1389-1423` (`_spawn_bucket_meta`).

### 1.1 Anchor geometry (the whole story in two points)

- Frame `01:32` + keyframe `PCKF08_01m32s_saferoom_spawn.jpg`:
  `TAT-2 player spawn: source=authored pos=(-15.109, 27.1198, 82.7748)`
  (log line 358). Operative spawn = Area7 safe room, west street.
  `game/src/missions/mission_controller.gd:3681-3844` (`_spawn_player`).
- Frame `01:32` (same boot): `TAT-2 contract anchor:
  pos=(127.2747, 23.1885, -5.3296) source=legacy_first_with_floor`
  (log line 335). Anchor = file-first `TATPlayerStart` (Area6, east
  street), kept by the S12 freeze
  (`mission_controller.gd:3825-3836`) when the SafeRoom link moves the
  player. Distance anchor↔player spawn = **167.5 m**.
  Extracted ref: `Guildhall_Gameplay.tatlevel.json` marker
  `TATSafeRoomPlayerStart_0` pos `[127.2747, 25.4694, -5.3296]`
  (`area_index=6`, class `TATPlayerStart`, no safe-room link) vs the linked
  `Guildhall_P.tatlevel.json` marker `TATSafeRoomPlayerStart_0` pos
  `[-15.109, 26.1198, 82.7748]` (`safe_room=BP_TATSafeRoom_C_0`).

### 1.2 Eligibility replication (matches the log exactly)

`eligible_spawn` = guard bucket (`guard_placement.gd:57-67`) AND
10–120 m annulus around the anchor (`guard_placement.gd:76-80`).
Python replication over the 116 `MissionSpawner_Character` markers in
`Guildhall_Gameplay.tatlevel.json` (the only sublevel carrying any;
102 carry guard buckets, 14 are Hauntstable) with anchor
`(127.2747,23.1885,-5.3296)` yields **eligible=42** — the log's number.
All street markers near the route start are cut by distance:
`C_54` d=129.4, `C_6` d=122.7, `C_65` d=136.1, `C_64` d=170.0,
`C_10` d=165.7 (all >120 m, excluded). Truck-yard markers survive:
`C_55` d=47.7, `C_81` d=53.7, `C_30` d=59.6, `C_67` d=65.5.

### 1.3 The 4 picks (Novice limit=4, layer-diverse in marker file order)

Replicated `GuardPlacement.pick` (`guard_placement.gd:89-127`) over the 42
eligible in loader (file) order — first marker to claim each fresh layer
wins, fill to limit:

| # | Marker (file order) | Bucket | Layers | Pos (m) | d_anchor |
|---|---|---|---|---|---|
| 1 | `BP_MissionSpawner_Character_C_100` | `DA_SpawnBucket_StandardGuards_Lanterns` | `Security_SecondFloor_D` | (39.6, 36.5, -13.9) | 89.1 |
| 2 | `BP_MissionSpawner_Character_C_114` | `DA_SpawnBucket_StandardGuards_Lanterns` | `Security_Tower_D` | (49.2, 46.3, -35.9) | 86.9 |
| 3 | `BP_MissionSpawner_Character_C_18` | `DA_SpawnBucket_StandardGuards_Bouncers` | `Security_Basement_Storage_A[_Easy]` | (30.9, 12.4, -31.6) | 100.4 |
| 4 | `BP_MissionSpawner_Character_C_20` | `DA_SpawnBucket_StandardGuards_Bouncers` | `Security_GroundFloor_Lounge_A[_Easy,B…]` | (43.7, 27.1, -26.2) | 86.2 |

Code refs: limit Novice=4 `mission_controller.gd:4170-4175`; pick call
`mission_controller.gd:4266`; per-guard placement + authored-path adopt
`mission_controller.gd:4311-4372`; patrol radius
`PATROL_MATCH_RADIUS_M=30.0` (`mission_controller.gd:142`).

Each pick is 86–100 m from the anchor, **111–136 m from the player
spawn**, floors y=12–46 (SecondFloor / Tower / Basement / GroundFloor
lounge — all interior), while the played route stays outside
(x −55…+85, z +10…+100, y ~17–25). Nearest authored patrol point per
pick: 1.2 / 1.8 / 2.7 / 1.8 m (all < 30 m → authored paths, no synthetic
fallback). The log corroborates: `prepared=42 skipped=0`,
`from_prepared=4 backfilled=0`, and **zero** `patrol fallback` lines.

### 1.4 Therefore: spawned, placed, patrolling — interior, off-route

- "Never placed" is excluded: `prepared=42 skipped=0`, plan built from
  prepared, `add_child(g)` per plan entry, no errors in the log; the
  HEAD gate `probe_guard_positions_guildhall` (ratchet `guards=4`,
  `bucket_hit=4`, `lounge=1`) boots the same Contract 2/Novice and finds
  4 live, meshed, visible guards after 600 physics frames
  (`game/tests/probe_guard_positions.gd:1-35`).
- Zero guards in PCKF01–PCKF29 follows: the camera never enters the
  interior on this run (route: safe room → exit street → gate arch →
  alley → neon truck street → turret → courtyard → facade → tank yard →
  truck yard → terrace; breakdown `PS08`–`PS19`), and no selected guard
  is within ~85 m of any route beat.
- Civilians corroborate: the 3 `MissionSpawner_Civilian` markers
  (`C_0` (44.0,27.4,-25.7), `C_1` (7.6,29.0,-43.3), `C_2` (-21.8,12.8,-24.0),
  all interior) spawn 3 (`TAT-2 spawners: … civilian=3`, log line 368;
  `mission_controller.gd:5344-5356`). All 7 NPCs are interior.

### 1.5 Do NOT "fix" the selection — it is pinned

- `probe_guard_positions_guildhall` **requires** "at least one guard in
  the Lounge bbox with a StandardGuards bucket, and it is the authored
  C_20 marker" (`probe_guard_positions.gd:9-10,42-43,265-275,429-457`;
  ratchet floor `lounge=1`). Re-anchoring on the player spawn drops C_20
  (d=123.9 > 120 m, verified in §1.3 table) and re-ordering picks by
  proximity drops it too (name-order race is what selects it).
- `probe_route_npcs` **requires** S19 (portico `C_80`) and S20 (terrace
  `C_90`) to have NO spawned guard in the Novice 4-set, and S22/S23 to be
  covered via the Lounge constable C_20
  (`game/tests/probe_route_npcs.gd:27-33,219-227`; ratchet
  `probe_route_npcs checks=8 fails=0`). It documents the outside gap as
  "a selection gap, not a placement defect" and "never moves an NPC".
- Steam concurs for its mission: zero outside guards
  (`steam-pair-missing`; steam S10–S14). Different mission
  (Item Collection Heist vs Into the Lion's Den), so this is concurrence,
  not ground truth — but there is no UE evidence on this lane that
  Contract 02 puts Novice guards outside either.

## 2. (b) What the port purple orb is (and what steam's pair is)

Evidence template per claim: timestamp + keyframe + code + extracted ref.

### 2.1 Measured port discs (ffmpeg raw-RGB, full-res cores)

- `01:54` PCKF10 small sky orb above gate arch: core approx `(55,56,52)`
  (grey); a 17 px violet fringe `(67,45,60)` at `(1064,605)`.
- `02:01` PCKF11 frame-filling orb: avg `(100,74,103)` mauve-grey,
  soft-edged, arch/chain visible around it — camera within ~1–2 m of a
  small object while grappled at the arch top (no sphere/flat mesh
  exists at the arch top in extracted data: nearest actors are ivy
  `BP_IvyNaniteA_C_3` 1.2 m and `D_3` 1.7 m; meshes are generator parts
  + crossbeams — i.e. proximity to ordinary dressing, §2.3 unresolved
  item (i)).
- `03:20` PCKF16 orb behind `MCDONOUGH'S` sign; `04:31` PCKF22 three
  discs above facade roofline (largest core `(33,23,51)` dark violet at
  `(1210,500)`); `05:26` PCKF27 purple disc + **red** disc (dark crimson
  core `(47,7,18)` at `(1484,349)`) above the truck-yard fence.
- All port discs are discrete, flat/unlit, hard-edged — the opposite of
  steam's orb (next).

### 2.2 Steam pair (official build, distinct objects)

- `01:36–01:46` steam KF13/KF14: turret projects a **warm-white
  volumetric beam CONE with soft falloff + elliptical floor pool**
  (steam breakdown §2 S12, §3 beam-slabs). Port's counterpart is the
  flat opaque white slab (PCKF17 horizontal bar; PCKF22 vertical bar) —
  owned by the beam-slabs tag (OPEN #313/#239), NOT this lane.
- `02:04–02:19` steam KF18/KF19: ONE free-floating purple orb over the
  city: measured 2700 px haze avg `(88,60,98)` + core `(94,65,104)` —
  desaturated atmospheric haze, not a hard disc. The port has no such
  object (PCKF28 terrace SURVEY shows none). The port's discs are the
  wrong rendering of local objects and/or wrong objects, §2.3.

### 2.3 Candidate ranking (positions are Godot metres from generated data)

| Candidate | Colour authored | Positions on route | Verdict |
|---|---|---|---|
| Slow-ward contour quads `SM_SlowWardZone_Quad` ×82, override `M_WardZoneContourDecal` (Color B `(0.866,0.212,2.0)` HDR violet) — `Guildhall_Gameplay.tatlevel.json` meshes; always-visible loader geometry | HDR violet | 16 outside: courtyard `(32.1,22.6,25.2)×2`, `(32.1,22.6,10.0)×2` ≈ PCKF16/PCKF22 sightlines; street `(21.0,22.0,19.9)`, `(-1.0,22.0,20.0)` ≈ gate sightline; truck-yard `(55.9,21.0,32.6)` ≈ PCKF27; west `(-28.0,22.5,22.4)`, `(-44.1,23.1,10.3)` | ELIMINATED as the violet discs: the bound albedo `T_Crate_Decal_D.png` exists and is 84%-transparent dark grey-green (avg `(75,90,85)`), so the quad is a near-invisible grey-green stencil, not a saturated disc. Loader lane: confirm what it rasterises as — if alpha is dropped it is an opaque dark quad, a candidate for the *white/dark bar* defects (PCKF22 vertical bar, PCKF24 shed-door bar), not the violet discs. |
| Slow-ward veils (`ward_zone.gd:220-252`, tint `(1.0,0.0746,0.9817)` vivid magenta, alpha 0.2, faceted shader) at the same 16 positions (veil = zone-sized QuadMesh) | vivid magenta | same as above | Colour matches best, but `_veil.visible = active` (`ward_zone.gd:252`) and `WardInitiallyActive=false` for all authored wards (`ward_zone.gd:11-13`); the run log shows no ward activation. Size (zone-sized metres) also exceeds the small discs. Needs a live check. Devices lane. |
| Searchlight lenses `SM_SearchlightLensSmall` + `SM_Searchlight` slot 1 (`MI_SearchlightLens`, TranslucentGreyTransmittance, albedo texture avg `(132,154,165)` grey-blue) — 5 small + 2 large fixtures, e.g. courtyard `(14.5,23.4,27.6)`, `(5.6,23.4,27.6)`; street `(58.6,24.1,32.5)`, `(-33.4,22.5,15.6)`, `(-17.1,22.5,15.6)`; mesh↔material map `mesh_materials.json` | grey-blue glass | near PCKF16/PCKF27 sightlines, none at gate | ELIMINATED as the violet discs (texture is desaturated grey-blue, unlit path cannot saturate it purple). The breakdown's "unlit-lens" verdict is not supported by the material data. Loader lane only if revisited. |
| `SM_Shape_Sphere` editor visualisations at lamp heads (24 guildhall instances, e.g. `(16.0,25.8,50.2)`, `(58.1,28.8,67.0)`) | debug WHITE (`MI_Default_White`, `materials.json`) | lamp heads along route | ELIMINATED: hidden on HEAD (`level_loader.gd:4241-4252`, `_is_debug_shape_mesh` 4618-4635, present since `df9c50d`) AND white, not violet. |
| Alarm-eye flash (`alarm_eye.gd:325-345`: UNSHADED `SphereMesh` r=0.14, albedo `(1.0,0.12,0.08)`, emission `(1.0,0.1,0.05)` ×2.0) | crimson | 60 `BP_MagicAlarm_*` instances; e.g. `(51.1,30.6,17.1)`, `(44.4,28.8,16.7)` near truck yard | RED disc explained (dark crimson core `(47,7,18)` matches an energy-2.0 emissive red at distance). Exists only while alarmed (`_flash_alarm` / `reset_alarm` frees it). Devices lane to confirm an alarmed eye spans PCKF27 `05:26`. |
| Moon / moonshape billboards | — | moon renders correctly in PCKF10 (separate grey disc); moonshapes hidden (`moonshape_hidden=70`, log line 344) | ELIMINATED for the discs. |
| Escape-portal violet (`escape_gate.gd:38-47`: edge `(0.561,0.083,1.0)`, light `(0.75,0,1.0)`) | violet | doorway quads; authored points interior + courtyard z≈10 (`C_4/C_9` at z 9.996) | Wrong shape (doorway outline) and wrong place for PCKF16 (sign z≈48) / PCKF27 (no escape points in truck yard). ELIMINATED. |

So: **purple = slow-ward veil violet is the only surviving candidate with
both colour and position (activation-dependent — open question (ii))**;
**red = alarm-eye flash bulb**; **steam's orb is a third, atmospheric
object the port does not reproduce**. The PCKF10 small grey orb and the
PCKF11 near-field giant remain the least constrained (no matching mesh
within 15 m of the arch top; candidates: near-field clip through
dressing, or the same ward-violet object as PCKF16/22/27 seen close —
open question (i) below).

## 3. Pointers for the owning lanes (no cross-lane edit made)

- Loader lane (`level_loader.gd`, forbidden here): (1) what does an
  `SM_SlowWardZone_Quad` + `M_WardZoneContourDecal` (missing albedo,
  TranslucentGreyTransmittance, HDR Color B) actually rasterise as —
  white quad, violet quad, or culled? Positions §2.3. If white, these
  are the PCKF22 vertical bar / PCKF24 shed-door white bar, not the
  violet discs. (2) `VFX_SkySearchLight_Mesh` cone vs the flat white
  slabs (beam-slabs tag). (3) confirm debug-sphere hiding held in the
  playtest build.
- Devices lane (`device_layer.gd`, `ward_zone.gd`, `alarm_eye.gd`):
  (1) slow-veil visibility vs activation on the outside route
  (ward_zone.gd:127-142,220-252); (2) red flash lifecycle vs PCKF27
  `05:26` (`alarm_eye.gd:325-345`); (3) escape-portal visuals are
  correctly doorway-bound (eliminated here).
- Beam/door lanes: the opaque-white-quad hypothesis for the white bars
  (PCKF22 vertical, PCKF24 shed-door, PCKF26 edge glow) against ward
  contour-quad positions.

## 4. Files examined (no file was modified)

- `game/src/missions/mission_controller.gd` — `_spawn_guards` 4165-4334,
  anchor/S12 1023-1027/3825-3836, limits 4170-4175, pick call 4266,
  patrol 4345-4376, civilians 5344-5356, sublevels 1293-1347.
- `game/src/missions/guard_placement.gd` — full file (pure selection
  rules; replicated in python §1.2–1.3).
- `game/src/core/level_loader.gd` — READ ONLY (forbidden): guard record
  build 4487-4509 (drops `require_variant`/`spawn_type` — see regen
  note), material paths 1701-2024, debug-shape hide 4241-4252,
  moonshape hide 4212-4217, ward-box hide 4232-4240.
- `game/src/devices/ward_zone.gd` (120-369), `alarm_eye.gd`
  (1-180, 280-409), `device_layer.gd` (grep), `escape_gate.gd`
  (38-47) — READ ONLY (another lane).
- `game/src/ai/guard_roster.gd` (contract note: `guard_buckets` still
  not emitted by `parse_spawners.py` — stale comment vs the
  marker-carried `spawn_bucket` path that actually works).
- `game/tests/probe_guard_positions.gd`, `game/tests/probe_route_npcs.gd`
  — pins, READ ONLY.
- Generated (read only, never edited):
  `game/data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json`
  (116 guard markers, 3 civilian markers, 120 patrol paths, 82 ward
  quads), `Guildhall_LightingNoGameplay/PeripheryA` (searchlight
  fixtures/lenses, spheres at light positions), `materials.json`
  (Searchlight/MI_SearchlightLens, MI_Default_White, ward rows),
  `mesh_materials.json` (slot bindings), `gameplay/spawners.json`,
  `tools/gate_ratchet.json` (floors), `playest-1203.log (run engine log, out-of-tree)`.
- Keyframes (measured, §2.1): PCKF10/11/16/22/27 + steam KF13/14/18.

## 5. Changes, regen, open questions

- **Files changed: none.** Guard selection is gate-pinned (§1.5);
  every orb render path is loader- or devices-owned (§2.3, §3).
- **Regen needed: NO for this lane.** Flag for producer/loader lanes:
  `tools/parse_tables.py` emits `require_variant`/`spawn_type` on guard
  markers (113/116 carry `SV_Security_*`, all `spawn_type=always`) but
  `level_loader.gd:4495-4508` drops both keys when building
  `guard_spawns`, so variant-gating can never apply to guards. If a
  future lane wants Contract-02-accurate guard sets, the loader must
  carry the keys (loader edit + `make normalize` regen + E2E
  re-measurement) — explicitly NOT done here.
- **Open questions:** (i) PCKF11 giant-orb mesh identity (no candidate
  mesh within 15 m of the arch top in extracted data; needs a live
  projection or a grapple-path trace). (ii) Whether any outside slow
  ward activated during the run (no log line exists for activation;
  devices lane can add one). (iii) What `SM_SlowWardZone_Quad` +
  missing-albedo actually rasterises as in the playtest build
  (loader lane, one headless boot with the quad positions §2.3).
