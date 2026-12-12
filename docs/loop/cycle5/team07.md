# T07 — Levels, Nav, Collision (Wave 1 dossier, READ-ONLY)

HEAD `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` · branch state as found
(working tree dirty from other lanes; this lane edited nothing else).
Scope: `game/src/core/level_loader.gd` (11,326 lines, 224 funcs),
`game/src/ai/nav_runtime.gd:834`, `nav_steering.gd:249`,
`game/src/core/collision/authored_collision.gd:987`,
`core/foyer_dressing.gd:329`, `missions/safe_room_dressing.gd:211`.
Data read: 107 `game/data/generated/levels/**/*.tatlevel.json`,
`game/data/generated/nav/{manifest.json,*.nav.bin,*.pairs.json}`,
`/tmp/opencode/dump2/nav/{old_manor.edges,tlinks90,doorlinks}.json`,
`extracted/json/**` samples. **Nothing run** (no Godot/Ghidra/game/
drive.sh): every runtime-behaviour claim below is static evidence or
marked `not verified`.

---

## T07-01 — level_loader census → **REWRITE** (core KEEP, drop-list below)

### Subsystems (224 funcs, by line cluster)

| Lines | Subsystem | Anchor funcs |
|---|---|---|
| 1–483 | consts/state: texture budget, landscape tex, beam/vault tables, tier counters | `is_movable_runtime_mesh:59` |
| 484–2276 | materials/PBR: DB load, albedo/normal/ORM, roughness bake, wet ground, emissive/CPD, glass, beam cards | `get_material_for_ue:1963`, `_apply_ue_pbr_params:1136` |
| 2277–3537 | mesh resolve, mirror split/bake, spline lofts, override materials, den-window/moonshape fixes | `_ue_mesh_to_res:2277`, `_bake_mirrored_mesh:3145`, `spline_deform_mesh:3385` |
| 3542–4496 | scene-variant selection/apply, safe-room links, collider budget ctx | `select_scene_variants_from:3913`, `apply_scene_variant_overrides:4004` |
| 4582–5279 | **the parse**: meshes, lights, actors (2 classes), markers, decals/rect/volumes/sky/fog/post/niagara/splines, swinging doors, patrols | `_parse_sublevel_file:4582` |
| 5375–7487 | draw items: chunking/culling, merge cells, roofs/occluders, den-window split, collider emission | `_build_draw_items:7471`, `_add_collider:6121` |
| 7488–8387 | landscapes, curbs, light planning/budget | `_build_landscapes_sync:7488`, `plan_light_selection:7968` |
| 8388–9166 | finalize census, decals, rect lights, fog volumes | `_finalize:8388`, `_build_decals:8873` |
| 9167–9931 | extras store, Niagara spawn/culler, GI fills, streaming prescan | `_spawn_level_niagara:9244`, `_prescan_merged_sublevels:9845` |
| 9931–10281 | sync/async sublevel load | `load_sublevels:9931`, `load_sublevels_async:10045` |
| 10321–11326 | GC destruction layers, light build, landscape weighted material/build | `_build_gc_layers:10335`, `_landscape_weighted_material:10888`, `_build_one_landscape:11133` |

### Generated feature census (107 files, summed)

`meshes 139,838 · actors 12,941 (477 classes) · markers 4,516 (75
classes) · niagara 3,695 · spawn_elements 3,389 · lights 2,142 ·
decals 675 · gc 375+gc_leaves 168 · volumes 288 · swinging_doors 287 ·
patrol_paths 210 · landscapes 210 · level_instances 190 ·
streaming_levels 67 · landscape_splines 33 · rect_lights 31 ·
map_boundaries 13 · post_process 3 · sky_lights 2 · fog_volumes 2 ·
sky_atmospheres 2`.

Consumed by loader: meshes, landscapes, gc/gc_leaves, lights (deduped
integer-metre key, `:4970`), markers (if/elif chain `:5056`), decals,
rect_lights, volumes, niagara, landscape_splines, swinging_doors,
patrol_paths, streaming/level_instances (bookkeeping only, `:4601`).
`sky_lights`/`fog_volumes`/`post_process`: only `[0]` stored
(`_store_level_extras:9167`); sky/fog are log-only in
`mission_controller:1715` (WeatherProfile single-writer), post `[0]`
applied.

### Dropped on load (the 01 answer)

1. **`actors[]` — 12,941 records, loader reads 2 classes.**
   The actors loop (`:5006`) consumes only `BP_TestDecoArea_Interactable_C`
   (`deco_positions`) and `TATSafeRoom*` links (plus a name prescan
   `:4677`). 409 actor-only classes / 9,056 records never enter the
   loader: breakables 659+223+74, pressure plates 581, moonshapes 508
   (intentionally hidden `:4739`), audio rooms 393, clue spawners
   364+208(+192 test, +168 guildhall), light beams 330, acoustic
   portals 287, hedges 285, turrets 390, magic alarms 137, goo pipes
   135, puddles 127, wall lights 256, glyph indicators 92, perf
   cameras 71. **Most are recovered off-loader** by
   `tools/parse_devices.py` → `devices_runtime.json`
   ("2,095 loaded-map devices", `device_layer.gd:4-6`), spawned by
   `mission_controller._spawn_devices:6243` — so the drop is a loader
   architectural hole, not (for device families) a runtime hole.
   Not recovered anywhere found: clue-spawner actors, audio-room
   components, hedge actors as actors (their meshes ride `meshes[]`).
2. **`spawn_elements[]` — 3,389 records, never read** (loader says so:
   `:3720` "does NOT read the producer's `spawn_elements` array"; its
   own `scene_element_spawns` is rebuilt from markers for
   civilian/guard/loot/door only, `:4533`). Quest/civilian element
   records exist only in the producer array.
3. **Markers falling through the chain: 321 of 4,516** (592 raw
   minus 271 in `LOOT_CONTAINER_CLASSES:5214`, which *is* handled):
   `BP_AIPatrolPath_C` 249 (recovered via `patrol_paths[]`, 210),
   `BP_ClimbDownPoint_*` 35 (**no consumer found**), minor-loot-place
   13, `BP_LootActor_*` singles 9, `BP_UtilityBoxA` 1,
   `BP_MapActor_MajorLoot_FTUE` 1, `BP_ThievesDenLootDecoMgr` 1,
   `Guildhall_Loot_C` 2, airship guards 4 (intentionally excluded
   skybox dressing, `:5127`).
4. **Top-level keys never referenced in level_loader.gd** (grep):
   `sky_atmospheres` (2, dev map only), `map_boundaries` (13 FTUE
   `TATWorldMapBoundary` — city-map labels dead), `content_overrides`
   (10 files, producer provenance dict), `guard_spawn_meta`,
   `spawner_require_meta`, `gc_stats`, `bp_mesh_*` (5),
   `door_leaves_excluded`, `markers_origin_fixed`,
   `swinging_doors_unresolved` (0 records). Producer diagnostics —
   acceptable, but `map_boundaries` is shipped gameplay/UI data.
5. **Intentional mesh drops (counted, keep)**: moonshapes `:4739`,
   fog/volumetric/sky spheres 16 `:4751`, `SM_WardBox` 8 `:4763`,
   `/Game/Test/SM_Shape_*` 171 `:4775`, movable vault/goo instances
   hidden for device ownership `:4817`.

**Closer (W2):** loader must either consume `actors[]` generically
(device/clue/audio families) or the dossier split must be codified —
`parse_devices` is the de-facto actors consumer; clue/audio/hedge
actors need a named consumer or a proven-delete. `map_boundaries`
needs the city-map consumer (T09-08 overlap). `BP_ClimbDownPoint`
needs a mantle/climb consumer check (T01 overlap).

---

## T07-02 — nav_runtime/steering vs TAT2NAV1 + sidecars → **PORT-MISSING**

### Bin format: reader ≡ writer ≡ dump2 reader (verified field-level)

Writer `tools/parse_nav.py:569-591`: magic `TAT2NAV1`, ver u32,
nverts/npolys/nlinks u32, verts i32×3 cm, polys `u8 n + u16×n`,
areas `u8×npolys`, links `a i32×3, b i32×3, radius u16, height u16,
bidir u8, flags u8, records u16`. Reader `nav_runtime._read_bin:697`
matches exactly (incl. trailing-byte and area-0 fail-closed checks);
dump2 `live_actors.py:137` same layout. Counts on disk:
old_manor 17,643v/9,059p/64 links, guildhall 30,918/14,709/80,
ftue 11,711/5,576/4 (manifest == bin headers, re-read here).

### What the runtime drops

- **Link `radius`/`height`/`flags`/`records`: read, discarded**
  (`_read_bin:770` stores them; `setup:211` uses only `a`,`b`,
  `bidirectional`). Agent radius/height come from manifest
  `nav_data_config` instead (`:189`), link radius = fixed 1.0 m
  (`MAP_LINK_RADIUS_M:42`). NavigationLink3D has no per-link
  radius/height in Godot — acceptable, but unrecorded.
- **Per-poly area ids: validated then discarded** (`:751` rejects 0
  only). All polys land on navigation layer 1. Shipped areas are
  material: guildhall Bushes=144 polys, Obstacle=7; old_manor
  Door-area=185 (id 4 there, 3=Door in code comment `:31` is stale
  vs manifest). Guards pay no bush/door-area cost distinction.
- **TLinks/doorlinks/edges sidecars: zero game consumers**
  (`grep tlinks90|doorlinks|edges.json game/src` = 0). Schemas:
  `tat2.dump2.nav_edges/1` links=1,709 poly-pairs;
  `nav_tlinks/1` links=1,487 (file params border_cm=25, max_dz=120 —
  the "~90 cm" name in SUMMARY.md:68 does not match the params
  recorded in the file; count 1,487 does); `nav_doorlinks/1`
  links=225 (see T07-04). All three index `.nav.bin` poly order and
  are built for dump2 `live_actors.py` A* (18,538→20,852 graph edges
  per REPORT §3), **not** baked into the bin (64 links only).
  parse_nav welds verts by exact cm only (`parse_nav.py` docstring
  rule 1) → dump2 measured **765 disconnected components**.
  Whether Godot `cell 0.01 / edge_margin 0.05` (`:201`) bridges
  cross-tile seams at runtime is `not verified` (no Godot run here) —
  this is the single biggest open nav question for W2.
- **Door links are synthesized, not authored**: `register_swinging_doors:283`
  builds ±2.2 m links per swinging-door group, gated at 70°,
  snap-fail >2.5 m, plus baked-link adoption (≤2.5 m, |dot|≥0.90,
  window-class excluded, `:414`; measured 4 guildhall bindings).
  Coherent, but it is a port invention layered over the authored
  off-mesh set — shipped `GA_NavLink_*` behaviours/EQS cited in
  `nav_steering:4` have no consumer (`not verified` beyond grep).
- **nav_steering** (`:159`): lazy NavigationAgent3D, no avoidance,
  repath deadband 0.35 m; degraded mode = straight-line with
  chest-ray hold (`straight_blocked:204`, mask 1). Honest logging,
  keep.

**Closer:** bake TLinks (+area→layer/cost) into `.nav.bin` v2 or a
runtime-consumed sidecar; prove/disprove cross-tile connectivity in
Godot (component census probe). KEEP reader; PORT-MISSING the graph
augmentation + areas.

---

## T07-03 — authored_collision vs Skeleton → **KEEP** (static complete)

Producer is `tools/parse_collision.py` (`BODY_TYPES =
("BodySetup","SkeletalBodySetup")` `:175` — brief's
"authored_collision.gd BODY_TYPES" is this tuple's consumer side:
`authored_collision.gd:54` KIND_BOX/SPHERE/CAPSULE/CONVEX).
`mesh_collision.json`: **1,992 meshes / 8,601 elements**
(box 2,334, convex 5,922, sphyl 295, sphere 50, tapered_capsule 0),
`skeletal_body_setups=219` elements included, 334 no-simple packages
(293 complex-as-simple / 41 no_collision per producer docstring;
file count re-read: 334), 40 multi-body packages concatenated.

Skeleton JSON (29 files, `unparsed86.md:58` CONSUMED-GENERIC):
bones ride `.glb` skins (2,065 glb) — sufficient for animation and
for the capsule-driven character controllers; no level-placement
path consumes Skeleton JSON. The one real loss: the 219
SkeletalBodySetup elements are flattened per PhysicsAsset package
(`parse_collision.py:87` "one per bone", concatenated), so
`authored_collision.resolve(ue_path)` — keyed by placed StaticMesh
path — can never look them up per-bone. For level static collision
this is complete: every placed mesh resolves to authored elements,
`complex_default` render-trimesh, explicit no_collision, or
`/Game/Test/`-only heuristic fallback (`authored_collision.gd:388`,
10 guildhall paths per `:70` census). NavCollision area data is
0/1,977 packages (cooked blobs only) — nav areas correctly come
from Recast tiles, not mesh_collision.

**Verdict KEEP.** W2 note only: record skeletal-element
unreachability in the header so nobody re-litigates it; character
capsules are T01's, not Skeleton JSON's.

---

## T07-04 — vault island + door-link frame (`286a09ad`) → **PORT-MISSING**

Commit `286a09ad` fixed `nav_doorlinks.py`: UE `(x,y,z)·100` →
Recast `(x,z,−y)` at load (`nav_doorlinks.py:13,79`). Pre-fix
115/178 doors compared in the wrong frame; vaults matched 0 polys.

**Post-fix on-disk proof** (`old_manor.doorlinks.json`, re-read):
doors=178, **with_polys=54, links=225** — SUMMARY/REPORT's "284 /
with_polys=63" figures are pre-fix stale. All 3 vaults resolve:
`BP_VaultDoor_Sliding_C` at `[8294,2350,-1000]`→1 poly,
`[-5500,950,700]`→7, `[-9680,450,-4200]`→5 (each duplicated by the
`_StartsOpen` twin at identical pos).

**Remaining gap, proven not closed:**
1. doorlinks are a dump2 A\* sidecar (poly-pairs within 400 cm
   radius, ≤900 cm apart, door-state-blind). They are **not baked
   into `.nav.bin`** (old_manor still 64 links) and **not consumed
   by `nav_runtime.gd`** (grep = 0). Merging them unconditionally
   would path guards through *closed* vault doors.
2. Port vault doors are `device_layer` `vault_door.gd` devices, not
   `swinging_doors`-group pivots, so `register_swinging_doors:283`
   never creates a vault link; baked-link adoption (`:414`) needs a
   baked off-mesh link within 2.5 m + parallel — no evidence any
   vault link qualifies (`not verified`).
3. Live proof stands: vault door `path_polys=0` "interior island
   not connected to pawn's exterior island" (D2E51–54, REPORT §3);
   commit msg itself: "vaultA island unreachable without door-open
   state. No links fabricated."

**Closer:** door-state-aware vault nav link in `nav_runtime`
(bind to `vault_door` open state like `_bind_baked_links`), fed by
the corrected doorlink positions; regression = A\* exterior→vault
interior succeeds iff door open. This is the same gap T05-07 owns
from the device side — one closer, two dossiers.

---

## T07-05 — scene variants SC_* → **REWRITE** (selection)

Contrary to the brief's "unread": `parse_tables.collect_scene_links:4922`
(R-15) parses `SC_*.Variants` and `SS_*.Scenes`+`SelectionPhases`
into `scene_variants.json` `scene_links` — on disk: **17 scenes,
8 sets, 48 variant refs; 43 distinct SV ids referenced, all 43
present in the 222-variant list; 177 SVs referenced by no SC**
(building sublevel variants selected per-source instead).
`write_scene_variants:4972` emits the SV configs (overrides,
traits, flags) — that half is consumed.

**The consumer ignores the graph.** `load_scene_variants:3882`
reads only `.get("variants")` (the code comment at `:5034` of
parse_tables admits it: "level_loader.gd reads only .get(variants)").
Selection is reinvented: strip suffix (`_open/_closed/_quest/_on/…`),
group, FNV(seed|group) pick, map_id substring match
(`select_scene_variants_from:3913`). Consequences:
- `SS_OldManor_Quest` phase (exactly 1 of QuestOnly trait) and
  `SS_TVTDefault_Shops` phase (5–7 Open scenes) ship in
  `scene_links` and are executed nowhere.
- Vault SCs (`SC_Guildhall_Vault` 5 quest variants,
  `SC_OldManor_Vault` 3) happen to group correctly by suffix-strip,
  but membership is never checked — a variant from another scene
  with the same stripped group name and matching map substring can
  be selected.
- `scene_links` payload is currently dead weight shipped to the
  game (additive, unread).

**Closer:** either consume `scene_links` (SC membership = eligible
set per source; SS phases = selection constraint) or DELETE the
`scene_links` block from the producer payload. Picking per-source
heuristic today is deterministic and tested — REWRITE, not delete
behaviour. (Group-strip heuristic kept as fallback for the 177
non-SC building variants, explicitly labelled.)

---

## T07-06 — spawn data → **PORT-MISSING** (producer done, consumer absent)

Brief says "unread per unparsed86" — stale. `parse_spawners.collect_spawn_data:534`
(R-16) emits `spawn_data` into `gameplay/spawners.json`: 
`DA_FTUE_SpawnData` 5 groups, `DA_Guildhall_SpawnData` **90**,
`DA_OldManor_SpawnData` **83**; scene_sets (SS_Guildhall{,_Quest,
_Security} etc.) and verbatim `layer_scene_requirements`
(`RequireVariant` per layer, e.g. Guildhall `PathBlockersA`).
Nonzero groups per map: 75 (both). Headliners: Throwables
Guildhall 75–100 / OldManor 125–150, HealthPickup 4–5,
per-room MajorLoot groups 1–3 each, KeyHolder 1.

**No runtime consumer.** `game_data.gd:1594` loads
`buckets`/`civilian_meshes` from the same file; `spawn_data` is
read by nothing in `game/src` (grep: only comments in
`guard_placement.gd:24` / `mission_controller:5195` citing the
counts to justify *not* using them for guards — correct for guards:
all 116 guildhall guard markers are Always/ungrouped, BC-72).
Item groups, however, are unenforced: `_spawn_pickups:6600` spawns
**every** throwable/ammo/health marker round-robin by mesh
(`count % meshes.size()`), i.e. all 529 throwable placements
campaign-wide per map load, no min/max selection, no Modifiers,
no LayerSceneRequirements. `DA_SpawnBucket_*` (Bottles/Ammo/Health/
Civilians via parse_spawners; guard buckets via hand table
`guard_roster.gd:49`) *are* consumed — buckets ≠ spawn-data groups.

**Closer:** ITEM-group selection in `mission_controller`
(stage: read `spawn_data` by map, seeded pick min..max per group
tag via marker `spawn_group` fields the loader already carries for
guards `:5147` but not for items). Until then haul/economy counts
diverge from shipped by construction.

---

## T07-07 — landscape layers → **REWRITE** (visual KEEP, provenance)

`LANDSCAPE_LAYER_TEX:71` hardcodes 5 layers (GroundA170 allocations
campaign-wide, GrassA 136, CobbleA 29, CobbleB 6, RockTileA 3 —
re-counted across 210 landscapes); lookup `:10966`, Puddle/GroundWet
special-cased to shader params with no albedo slot. All 5 hardcoded
texture files exist on disk (re-checked). Two further hardcodes
hide beside the dict: startscreen GroundA→RoadBricks (`:10970`)
and Guildhall fallback RoadBricks (`:10999` area).

LayerInfo JSON (11 distinct files; 14 paths incl. City/Urban
duplicates): `LayerName + PhysMaterial + debug color` only
(e.g. GroundA→`Dirt`, CobbleA→`Stone`, GrassA→`Grass`,
Puddle→`Puddle{,Hardness 1.0}`, GroundWet→`GroundWet`).
**No texture path is authored in LayerInfo**, so the dict cannot be
derived from LayerInfo alone — albedo binding lives in the
landscape master material graph. What LayerInfo *does* author and
the port ignores: per-layer `PhysMaterial`, which should stamp the
landscape surface for `surface_resolver` (audio/sight loudness per
layer; today the loader's landscape collision carries no physmat —
`authored_collision.phys_material_for_mesh` joins mesh materials,
not landscape allocations). Producer already strips `_LayerInfo`
suffix to layer names (`parse_tables:3762`) — PhysMaterial is
dropped there.

**Closer:** producer emits `layer → {phys_material}` (from
LayerInfo) + keep texture dict but label the two override hacks
STILL_UNVERIFIED with named closers (master-material graph read);
loader stamps physmat on landscape collision. Visual binding
itself KEEP.

---

## T07-08 — foyer/safe-room dressing → **REWRITE**

**foyer_dressing.gd (329 lines) — KEEP behaviour, REWRITE sourcing.**
Repairs only what loader export genuinely lacks, all verified
against `Building_Guildhall_POI.tatlevel.json`: emitter bulbs get
authored `MI_LightBeam` (`:115`, DB-bound with flattened fallback
counted); cyan junction node — POI record is `hidden_in_game`
proxy, port spawns visible stand-in at authored pos
(`NODE_POS:46`) with PORT_APPROX scale (`:52`, meta-tagged `:201`);
plaque text — authored strings `"Basement\nStairs"`/`"WC"`
(times/pos re-checked vs `BP_SignPlate3D_C_0` pos
[28.9186,30.6669,−58.6951] ≈ const [28.92,30.67,−58.70] ✓);
floor plate — **0 authored placements** in POI (re-grepped:
SM_FloorPlate 0 in POI meshes; vitrine 20 / sofa 32 / signs 13 all
ride normal loader meshes), placement+scale PORT_APPROX (`:55`).
Live-wired: `mission_controller:1114` (`_build_foyer_dressing`).
Debt: plaque/bulb/node transforms are hardcoded copies of tatlevel
rows (drift risk) — source them from the generated records.
Labels are honest (`PORT_APPROX` in meta, header `:20`); no
PORT_DECISION claim. Owner-rule status: floor-plate placement +
node size are *unproven shipped behaviour* — should read
STILL_UNVERIFIED, named closer = KF27 frame measure (already cited).

**safe_room_dressing.gd (211 lines) — DELETE-or-prove.**
Header admits composition **STILL_UNVERIFIED** (`:26`): 0 authored
`BP_EscapePoint` and 0 `BP_ToggleableLanternA` instances exist in
the room (`Guildhall_PeripheryA` re-checked here: escape actors 0,
posters 51 ✓; nearest escape marker is in vault/basement). The node
fabricates a KF14 composition (portal outline from
`escape_gate.make_portal_visual`, inert SummonBox trigger explicitly
kept out of `escape_points` so the 14-gate census holds `:64`,
lantern, Spider flyer) from authored *parts* at authored *offsets
from other rows*. Every prop is real; their co-location in this
room is not shipped evidence. Live-wired
(`mission_controller:1045`). Per owner rule this is exactly a
downgrade-to-gap case: either KF14 frame-diff proves the
composition (probe_p1_safe exists) or the node goes. It must not
ship as-is labelled merely by a header comment.

---

## T07-09 — cubemaps/lighting vs MapBuildDataRegistry → **DELETE** (registry lane)

`unparsed86.md:30` NOT-CONSUMED-PROVEN **verified**: class census =
2 BuiltData packages (`Launcher_BuiltData`,
`MainMenu/MainMenu_BuiltData`); content is baked
`LevelLightingQuality=Preview` volumetric-lightmap indirection
textures + `LightMapTexture2D` children for menu/launcher maps
only. `grep MapBuildData game/src tools/*.py` (parsers) = 0 consumers
anywhere. Mission maps author dynamic lighting; there is nothing
here a Godot runtime could consume 1:1 (baked editor data for two
non-mission maps).

The live cubemap path is a *different* authored asset and is
healthy: SkyLight `Cubemap` ref parsed by `parse_tables:3963` /
`parse_weather` → `parse_cubemap.py` → `ibl/cubemaps.json`
(3 cubes: `cubemap_ground_floor_01`, `daylight`,
`t_fake_specular1`; 18 faces, 0 rejected — re-read) →
`cubemap_loader.gd` CPU irradiance behind `TAT2_IBL` (default off,
`weather_profile:1384`). Level `sky_lights[]` (2 records,
dev maps) → loader `[0]` → log-only in mission_controller:1715.

**Verdict: DELETE registry from the port backlog** (proof above);
KEEP cubemap/IBL path as-is. Named closer if ever reopened:
evidence a mission map ships BuiltData — census says none do.

---

## T07-10 — foliage → **PORT-MISSING** (grass) / DELETE (type defs)

Two different populations; conflating them produces a wrong verdict:

1. **Placed `SM_sf2_*` meshes — ALREADY PORTED (not a gap).**
   3,403 placements / 15 distinct meshes in tatlevels (birch
   smallA 810, birch_03 800, spruce_02 646, …) ride the normal
   mesh batch + foliage shading gate (`_is_authored_foliage:1452`,
   `FOLIAGE_TOKENS:475`, clutter culling `:651`). `grep grass|foliage
   game/src` = these gates + surface tokens only.
2. **Landscape grass scattering — PORT-MISSING, with shipped proof.**
   `LGT_GrassBaseA` (1 LandscapeGrassType: SM_Grass, density
   1000/500, cull 90–100 m, jitter/rotation authored) is referenced
   36× in raw `Guildhall_Landscape.json` GrassTypes and GrassA
   layer is allocated in 136 landscapes. `parse_tables` landscape
   handler (`:3744ff`) emits heightmap/weightmaps/layers only —
   GrassTypes dropped; no `.tatlevel.json` carries a foliage key
   (re-grepped Guildhall_Landscape). No grass instancing exists in
   `game/src`. This fails the DELETE test in the opposite direction:
   shipped-absence proof is impossible (it ships); absence is
   port-side. **PORT-MISSING.** Caveat for W2: whether GrassA
   weight is non-trivial on mission-map weightmaps is
   `not verified` (needs weightmap channel census — 74 mission
   weightmaps exist) — if ~0 everywhere, downgrade to proven-delete
   with that census as proof.
3. **FoliageType assets (×40) — DELETE as a lane.** Type definitions
   (mesh+density+ZOffset) whose instances, where shipped as placed
   actors, already arrive as population (1) meshes;
   `FoliageInstancedStaticMeshComponent` is handled generically in
   parse_tables (`:1143,1303,3006`). No separate consumer needed;
   raw Guildhall_Landscape carries only 2 FoliageType refs
   (tree/leaf at `:23589`).

---

## Counts snapshot

| Item | N |
|---|---|
| level_loader funcs / lines | 224 / 11,326 |
| tatlevel files / meshes / actors / markers | 107 / 139,838 / 12,941 / 4,516 |
| loader-unhandled markers (true) | 321 (249 patrolpath-recovered, 35 climbdown lost) |
| nav bins polys/verts/links | OM 9,059/17,643/64 · GH 14,709/30,918/80 · FTUE 5,576/11,711/4 |
| sidecar links (dump2, unconsumed) | edges 1,709 · tlinks 1,487 · doorlinks 225 (54/178 doors) |
| mesh_collision meshes/elements/skeletal | 1,992 / 8,601 / 219 |
| scene_links scenes/sets/refs · variants | 17 / 8 / 48 · 222 (43 SC-referenced) |
| spawn_data groups FTUE/GH/OM | 5 / 90 / 83 (75 nonzero GH+OM) |
| landscape physmat-authored layers | 11 LayerInfo files, 0 consumed |
| sf2 placements · GrassA landscapes | 3,403 · 136 |

## Top divergences (for W2 ordering)

1. **Nav graph fragmentation + areas** (T07-02/04): exact-weld bin,
   765 dump2 components, areas/radius/height discarded, vault
   island unlinked in-runtime. Biggest gameplay risk; Godot
   connectivity `not verified`.
2. **Item spawn-group counts unenforced** (T07-06): port spawns
   every marker; shipped selects 75–100 throwables etc. Haul
   economy divergence.
3. **Scene-variant selection ignores SC/SS graph** (T07-05).
4. **Loader drops `actors[]`/`spawn_elements[]`** (T07-01): rescued
   for devices by a side producer, holes remain (clues, audio,
   climbdown, map boundaries).
5. **Safe-room dressing fabricates co-location** (T07-08): prove
   KF14 or delete.
