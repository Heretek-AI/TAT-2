# T07 — Levels, Nav, Collision (depth-2 lane-worker dossier)

HEAD `b5ee979cd2c032415acc325460e581850bba0496` · 2026-12-11 · read-only: no
Godot/Ghidra/game/`drive.sh` run (`not verified` where unrun). Merged from 10
depth-2 lane workers (T07-01…T07-10); each lane below is worker evidence
verbatim-condensed with file:line anchors. Corrections to
`docs/loop/dump2/unparsed86.md` / program briefs marked **[CORR]**.

Sources: `docs/loop/cycle5/CYCLE_5_PROGRAM.md`,
`docs/loop/dump2/unparsed86.md`, `docs/loop/dump2/SUMMARY.md`,
`/tmp/opencode/dump2/nav/` sidecars, `game/src/core/level_loader.gd`
(11,326 lines), `game/src/core/nav_runtime.gd`, `tools/parse_tables.py`,
`tools/parse_collision.py`, `tools/parse_spawners.py`.

## Counts table

| Lane asset | Shipped / generated | Runtime consumer in `game/src` |
|---|---|---|
| `.tatlevel.json` levels | 107 files, 34 top-level keys, 139,838 meshes / 12,941 actors / 4,516 markers (non-empty census §01) | core arrays consumed; `spawn_elements` + diagnostics dropped (§01) |
| Nav (TAT2NAV1) | old_manor 9,059p/64 links · guildhall 14,709p/80 · ftue 5,576p/4 | runtime loads + live door synthesis; TLinks/doorlink sidecars unconsumed (§02) |
| Dump2 nav sidecars (OldManor only) | tlinks90 1,487 · doorlinks 225 links / 178 doors / 54 with_polys · edges 1,709 | 0 `game/` consumers; servo only (§02) |
| Skeleton / collision | Skeleton 32/29 dumped; `SKEL_*` 28 + `SK_KnockoutBomb_Skeleton` 1; `mesh_collision.json` 1,992 meshes / 8,601 elems / 219 skeletal | bones via `.glb` (2,065 extracted); per-bone `body_setups` discarded (§03) |
| Vault doors | nav-frame fix `286a09ad`: 178 doors, 54 with polys, vaults 1/7/5 polys | 0/64 baked links near vaults; `vault_door` never nav-registered (§04) |
| Scene variants | `TATSceneAsset` 51 (SC 17 + S 34), 215 `Variants` refs; `SS_*` 8 sets / 52 refs | producer emits `scene_links` (SC-only); runtime reads `variants` only (§05) |
| SpawnData | `TATSpawnDataAsset` 4 (3 globbed + `DA_ClueSpawner_Gym`); generated GH 90 / OM 83 groups, LSR 86+77 | producer landed (R-16); runtime reads buckets only (§06) |
| Landscape layers | 11 `*LayerInfo*.json` (texture-free by design); authority `M_Landscape` | hardcoded `LANDSCAPE_LAYER_TEX` sole source; GroundA wrong (§07) |
| Foyer / safe-room | POI 9,899 meshes / 730 actors; safe-room authored wall/sconce in PeripheryA | generated bulk consumed; code dressing STILL_UNVERIFIED/PORT_APPROX (§08) |
| MapBuildDataRegistry | 2 dumps (MainMenu + Launcher), no cubemap field | NOT-CONSUMED-PROVEN; cubemap via weather, IBL default-off (§09) |
| Foliage / grass | FoliageType×40 (37 mesh refs, Density 2–500); `LGT_GrassBaseA`×1 (densities 1000/500/300) | FISC instances baked (3,403 `sf2`); grass blades 0 generated (§10) |

Verdicts: 01 PORT-MISSING · 02 PORT-MISSING · 03 KEEP + latent PORT-MISSING ·
04 PORT-MISSING · 05 PORT-MISSING · 06 PORT-MISSING · 07 REWRITE ·
08 KEEP-SPLIT · 09 NOT-CONSUMED-PROVEN (+ cubemap default-off) ·
10 SPLIT (foliage KEEP-via-FISC / grass PORT-MISSING).

---

## T07-01 — `level_loader` census: every generated `.tatlevel.json` feature consumed? — **PORT-MISSING**

Producer `tools/parse_tables.py:2326` `extract_levels()`; payload keys
`:4459-4499` (`source, meshes, gc, gc_leaves, gc_stats, lights, markers,
map_boundaries, actors, spawn_elements, patrol_paths, landscapes, rect_lights,
sky_lights, fog_volumes, post_process, sky_atmospheres, decals, niagara,
volumes, landscape_splines, swinging_doors, …, streaming_levels,
level_instances`), written `:4636-4638`. On disk: **107** `.tatlevel.json`,
top-level union 34 keys (32 in all 107, often empty; `content_overrides`/
`spawner_require_meta` in 5).

Non-empty census (files/items): `meshes` 70/139,838 · `actors` 98/12,941 ·
`lights` 33/2,142 · `markers` 27/4,516 · `niagara` 29/3,695 · `spawn_elements`
22/3,389 · `landscapes` 3/210 · `decals` 17/675 · `volumes` 12/288 ·
`swinging_doors` 10/287 · `patrol_paths` 5/210 · `gc` 19/375 · `gc_leaves`
7/168 · `level_instances` 9/190 · `streaming_levels` 6/67 · `rect_lights`
7/31 · `map_boundaries` 4/13 · `post_process` 3/3 · `landscape_splines` 3/33 ·
`sky_lights` 2/2 · `fog_volumes` 2/2 · `sky_atmospheres` 2/2. Sampled verbatim:
landscape `'weightmap_scale_bias': [0.015625, 0.015625, 0.007812, 0.007812],
'layers': [{'layer': 'GroundA', 'tex': 0, 'channel': 0}, ...]`; spawn element
`{'kind': 'door', 'name': 'BP_Manor_Porch_Door_8x8_C_0', 'class':
'BP_Civic_Doorway_6x8_C', 'spawn_type': 'percent', 'spawn_chance_percent': 50.0}`;
lockdown actor `'lockdown_binds': [{'target': "BP_SecurityTurret_C_0'", ...}]`.

Consumed (verified): `meshes` (`level_loader.gd:4683`, count `:4594`),
`markers` (`:5056`, guard fields `spawn_bucket/spawn_layers/spawn_type/
spawn_group:5149-5152`), `actors` (`:4677,4950,5006`), `lights` (`:4970`),
`niagara` (`:4662,5259`), `landscapes` (`:4607` → builders `:7488,9994`), `gc`
(`:4615`), `gc_leaves` (`:4621`), `level_instances` (`:4601`), `streaming_levels`
(`:4603`), verbatim pass-through `decals/rect_lights/volumes/sky_lights/
fog_volumes/post_process/landscape_splines` (`:5241-5266`), `swinging_doors`
(`:5269`), `patrol_paths` (`:5276`); `map_boundaries` at
`ui/map_boundaries.gd:87`; `content_rule` `level_loader.gd:4514`,
`content_parity_class` `parity_governance.gd:194` (tracked table `:33`, not
tatlevel copy).

**Dropped by loader** (quoted-key grep =0 in `level_loader.gd`): top-level
`spawn_elements` (22/3,389 — `_note_scene_element:4533-4554` reads `markers`
fields, never `spawn_elements[]` records), `sky_atmospheres` (2/2),
diagnostics in all 107 (`gc_stats`, `guard_spawn_meta`), `bp_mesh_visible`
(49 nonzero), `bp_mesh_unresolved` (5), `bp_mesh_dev_skipped` (6),
`bp_mesh_unresolved_samples` (5/40), `door_leaves_excluded` (8),
`markers_origin_fixed` (14), `spawner_require_meta` (5), tatlevel
`content_overrides` copy (5), `swinging_doors_unresolved` (0 — no loss).
Item-field drops inside consumed arrays: `actors[].lockdown_binds` (478;
producer `parse_tables.py:3606`) — loader branches only
`BP_TestDecoArea_Interactable_C` (`:4678,5019`) + `TATSafeRoom` (`:5042`) of
**477 distinct actor classes / 12,941 records** (409 classes absent from
`markers`); `level_instance` (meshes 34,435 / actors 504 / gc 39 / lights 48 /
markers 36; used by `tools/parse_devices.py:746,2484`, not loader);
`basis_repaired` (24+8+5+4); `landscapes[].weightmap_scale_bias` (210, loader
reads scale_bias form `:10890-10939`); `fog_volumes[].density/height_falloff/
inscattering/directional_inscattering` (2 each; builder `:6416` reads
`params/vectors:6427-6428`); `sky_lights[].source_type`/`.cubemap` (2);
`gc[].owner_class` (375/168); `patrol_paths[].loop_type` (210).

**Dropped-feature list:** `spawn_elements`, `sky_atmospheres`,
`actors[].lockdown_binds`, 409 actor classes, diagnostic meta keys.
**Closer:** wire `spawn_elements` into scene-element spawns (or prove exact
duplication vs `markers` by census test); `sky_atmospheres` builder or delete
key (`parse_tables.py:4476`); route `lockdown_binds`; strip-or-audit meta keys.

## T07-02 — `nav_runtime`/steering vs TAT2NAV1 + TLinks + doorlinks — **PORT-MISSING**

Runtime core **KEEP**: `nav_runtime.gd:34-37,129-234` loads `manifest.json`
(`schema=tat2.nav/1`) + `<map>.nav.bin` (`TAT2NAV1` v1, `:705-714`); builds
`NavigationRegion3D` (`:205-209`) + baked links `NavigationLink3D` (`:211-230`),
door links synthesized live per swinging-door actor
(`register_swinging_doors:283-408`, snap ≤2.5m `:370`, open >70° `:516`).
Consumers `mission_controller.gd:45,1533-1537,6097-6128`; steering
`guard_ai.gd:46,1976`, `civilian_npc.gd:53,595,607`. Frame verts
`(x,y,-z)*0.01` (`:729`), `_nav_to_world:796-799`.

Generated (measured headers): old_manor 17,643v/9,059p/**64 links** (60 bidir/
4 one-way), guildhall 30,918v/14,709p/**80** (78/2), ftue 11,711v/5,576p/**4**
(`manifest.json:59-62,139-142,219-222`). `*.pairs.json` audit-only (216/221/11
records → 113/123/8 pairs; fields `a,b,radius,height,flags,dir,copies,link`) —
never read by runtime.

Dump2 sidecars (OldManor only, `/tmp/opencode/dump2/nav/`):
`old_manor.tlinks90.json` links=**1,487** (tiles 1469, polys 9059,
pairs_checked 8856; **[CORR]** `nav_tlinks.py:172` writes constant
`BORDER_CM=25.0`, not `args.border_cm` — "90cm" param not verified);
`old_manor.doorlinks.json` links=**225**, doors=178, **with_polys=54** (fields
`class,door[nx,ny,nz],polys`); `old_manor.edges.json` links=**1,709**
(=1487∪225, overlap 3). **[CORR]** REPORT/SUMMARY "doorlinks 284 /
with_polys=63 / merged 1,765" (`REPORT.md:261,268`) is pre-RE-2-frame-fix stale
(`test_re2_nav_wedges.py`: buggy frame read 63; honest current 54).

Consumer gap: grep `tlinks|doorlinks|nav_edges|edges.json` over `game/` =
**zero consumers**; sole consumer dump2 servo `live_actors.py:410-413,1101-1107`
(`--nav-edges` → A* adjacency; `SUMMARY.md:125`). `tools/parse_nav.py` emits
**no cross-tile links** (`nav_tlinks.py:4-9` "never dumped"); runtime inherits
shared-edge fragmentation (worker recompute old_manor: 9,269 undirected /
18,538 directed ✓ / **765 components** / largest 1,302; +edges1709 → 735 /
1,329; REPORT 733/20,852 not reproduced — counting differs, **not verified**).
No guildhall/ftue sidecars exist. Fallback `nav_steering.gd:159-188`: no map →
straight-line `:191-196` + chest-ray blocked-hold ZERO `:204-222`.

**Closer:** bake reconstruction into producer — extend `tools/parse_nav.py` to
emit TLinks + door-cut links into TAT2NAV1 v2 (or `*.links.json` sidecar loaded
in `nav_runtime.setup`), regenerate all 3 maps, fix `nav_tlinks.py:172` param
write, probe asserting component count ≤735 / guard-route reachability.

## T07-03 — `authored_collision` BODY_TYPES vs Skeleton JSON unread — **KEEP** (Skeleton generic) / latent PORT-MISSING

Producer (`tools/parse_collision.py`): `BODY_TYPES=("BodySetup",
"SkeletalBodySetup")` `:175`; scans `extracted/json/**/*.json` (`:722,775`),
emits `meshes{}` from `Properties.AggGeom` (`BoxElems/SphereElems/SphylElems/
ConvexElems/TaperedCapsuleElems:176-189`). `BoneName→bone_name` preserved via
`BODY_EXTRA_KEYS:256` → `_body_json:581-599`; elements flattened `:632-637`.
Source counts: `BodySetup` 3292 exports (2935 with AggGeom),
`SkeletalBodySetup` 219/219 with AggGeom+BoneName. Generated
`mesh_collision.json` (`tat2.mesh_collision/1`): meshes=1992, elements=8601
(box2334/sphere50/sphyl295/convex5922), body_setups=2935,
skeletal_body_setups=219 (e.g. `PHYS_Base`: pelvis/spine_01/hand_r/thigh_l, 20
bodies). Regeneration **not verified**.

Skeleton JSON: census `unparsed86.md:58` 32/29 CONSUMED-GENERIC. On disk:
`SKEL_*.json`=28 + `SK_KnockoutBomb_Skeleton.json`=29 ✓. `Properties` keys
`BoneTree, AssetUserData` (+Sockets/VirtualBoneGuid/SlotGroups/BlendProfiles);
BoneTree lengths: `SKEL_Default`=438, Dyn Body/Head=171, `SKEL_Base`=167,
Guard Dyn=100, gear 1–33. Dump stripped: all 1207 BoneTree entries carry only
`{TranslationRetargetingMode}` — no names/parents/rests; `ReferenceSkeleton`
=0. Parsing cannot reconstruct hierarchy. Sockets present (17 exports, e.g.
`SKEL_Base: weapon_r_1pSocket→weapon_r_1p`) but non-collision.

Consumer grep: `tools/parse_*.py` Skeleton hits = `TargetSkeleton` refs only
(`parse_anim_meta.py:267,272`, `parse_ai_graphs.py:240`). `game/src` Skeleton
(52 hits) all Godot `Skeleton3D` from `.glb` — `animation_library.gd:573-594`
rests/parents, `thief_character.gd:6483,6731,6885` `find_bone`. Zero
ReferenceSkeleton/BoneTree consumption (comments `thief_character.gd:7364,7488`).
`authored_collision.gd:62,570-589` loads only elements/profile;
`bone_name|body_setups` in `authored_collision.gd`+`level_loader.gd`=0;
`PHYS_|ragdoll` in `game/src`=0 (comment `authored_collision.gd:539`).

**Skeleton→collision: nothing dropped** (no AggGeom/transforms in JSON).
Latent gap: 219 per-bone entries retained by producer, discarded by
`resolve()` (`authored_collision.gd:344-515` builds one mesh-local shape set
per `ue_path`, no bone attach). No placed `PHYS_*` resolved today.
**Closer:** (a) prove unused (resolve-paths ∩ `PHYS_*`=∅ census + pinning test)
or (b) retain `body_setups[]` slices via `BoneAttachment3D`, fail-pre/pass-post
on `PHYS_Base`. No BoneTree parser needed either way.

## T07-04 — Vault island + door-link frame conversion — **PORT-MISSING**

`286a09ad` msg: `nav_doorlinks.py` UE `(x,y,z)*100` → Recast `(x,z,-y)`;
pre-fix 115/178 doors `0 polys`; post-fix `178 doors, 54 with polys, all 3
vaults resolve (1/7/5)`; `+30→32B` offmesh stride; residual “vaultA island
unreachable without door-open state”. Fix live offline:
`tools/re/offline_dump/dump2/nav_doorlinks.py:19-23,82-83` (`pos*100 →
(x,z*100,-y*100)`). `/tmp/opencode/dump2/nav/doorlinks.json` absent;
`old_manor.doorlinks.json` present: `doors:178, links:225, doors_with_polys:54`,
params `radius_cm:400, max_dz_cm:250, max_link_cm:900`. Vault samples (nav cm):
`BP_VaultDoor_Sliding_C [8294,2350,-1000] polys=1`, `[-5500,950,700] polys=7`,
`[-9680,450,-4200] polys=5` (+`_StartsOpen_C` dup rows), matching marker
`OldManor_Gameplay.tatlevel.json [82.9351,10.0,23.5]`×100→`(x,z,-y)`.
`SUMMARY.md:89` vault `path_polys=0 (interior island)`; `:68-70` door links 284.

Generated nav: old_manor `9059 polys/64 links`; `old_manor.pairs.json links=64
bidir=60 one_way=4 records=216`. Direct `.nav.bin` scan: **0/64 baked links
within 600cm of any vault point** — island persists in shipped asset. Game
frame conversion already correct (`nav_runtime.gd:729,796-799`; level `pos`
Godot metres via producer `level_loader.gd:9117-9118`).

Consumer grep: `nav_runtime.gd:283,295-296` `register_swinging_doors()`
(group `swinging_doors` only, requires `open_angle_deg()`; endpoint snap
`:362-391`, `DOOR_SIDE_M=2.2`, `DOOR_SNAP_LIMIT_M=2.5`). `swinging_door.gd:471`
joins group; `vault_door.gd:181-182` joins only `devices`/`interactables`,
exposes `is_open:75`/`open_fraction():420`/`_aperture_center():368` — **never
called** by nav (`mission_controller.gd:1537` calls only
`register_swinging_doors()`). Zero `game/` consumers of doorlinks/tlinks/edges.
Probes cover swinging doors, no vault hits. Tests **not run — not verified**.

**Closer:** extend `nav_runtime` to register vault doors (snap/toggle on
`is_open`/`open_fraction`, ±2.2m normal from aperture); regression fail-pre
(no vault link) → pass-post; rerun `test_re2_nav_wedges.py` + `probe_nav_doors`.

## T07-05 — Scene variants `SC_*` Variants field — **PORT-MISSING** (producer partial, runtime absent) **[CORR stale brief]**

`unparsed86.md:79` claim (“SC_* Variants unread”) now **stale for SC/SS, still
true for non-SC `S_*` and for runtime**. Counts: `SC_*.json`=17 (Templates=4:
`SC_POI_Example_NPC/VaultA/VaultB/VaultC`); `SS_*.json`=8 (Templates=2);
Type scan `TATSceneAsset`=51 (`SC_`=17 + `S_`=34), only PropKey `Variants`
(51/51); `TATSceneSetAsset`=8 (`Scenes` 8/8, `SelectionPhases` 2/8).
Verbatim: `SC_Apartment_Balcony_1A`: `SV_Apartment_Balcony_1A_Open/_Closed/_Quest`;
`SC_Guildhall_Vault`=5 (`SV_Quest_Archival_On/.../LootTheRoom_On`);
`SC_POI_Example_NPC`=6. `SC_` total=48 refs (43 distinct), `S_*` total=167 refs
(e.g. `S_Guildhall_Security_Basement_CeremonialVault→SV_...A/A_Easy/B…`,
`S_Weather→SV_Weather_Dry/Wet`, `S_OldManor_Security_*`×10→8 refs each).
`SS_*` sampled: `SS_Guildhall_Security:22 Scenes`, `SS_OldManor_Security:10`,
`SS_TVTDefault_Shops:9` + `SelectionPhases=[{RequiredTrait:
MapVariation.SceneTrait.Open, SceneCount{min:5,max:7}}]`;
`SS_OldManor_Quest:1` + QuestOnly 1/1; total SS refs=52.

Producer NOW reads SC/SS: `parse_tables.py:4921-4969 collect_scene_links` —
`rglob("SC_*.json")` (`:4943`) → `Variants` short names (`:4952`);
`rglob("SS_*.json")` (`:4956`) → `Scenes` (`:4965`) +
`selection_phases: props.get("SelectionPhases") or []` (`:4966`).
`write_scene_variants:4972-5037` sweeps `SV_*.json` (`:4981`, 222 files) then
adds `"scene_links"` (`:5032`); comment admits gap (`:5030-5031`
“level_loader.gd reads only .get("variants")”). Generated
`scene_variants.json` keys `[count,variants,scene_links]`, count=222,
`scenes`=17, `scene_sets`=8; all 210 distinct Variant refs exist (0 missing).
Regeneration **not verified**.

Consumer: grep `scene_links|SelectionPhases|SC_|SS_` `game/src`=0.
`level_loader.gd:3882-3889 load_scene_variants()` reads only
`get("variants",[])` (`:3888`); selection `:3929-3944` filters then derives
groups by stripping suffixes `_open/_closed/_quest/_damaged/_locked/_on/_off`
from SV id — authored membership ignored. `mission_controller.gd:1225-1251`/
`game_state.gd:83-85,340-350,765` consume only selected SV ids. Producer test
`test_parse_producer_re.py:286-332 test_r15_scene_links_emitted` (run: not verified).

**Dropped:** `S_*` by producer (34/34 assets, 167 refs; glob `SC_*` only) +
`SelectionPhases` at runtime (emitted, unused).
**Closer:** glob all 51 `TATSceneAsset` dumps + `S_`-fixture assertion; wire
`scene_links`/`SelectionPhases` membership selection, retire suffix heuristic.

## T07-06 — Spawn data `DA_OldManor/Guildhall_SpawnData` — **PORT-MISSING** (producer landed, runtime absent) **[CORR stale row]**

`unparsed86.md:82` (“DA_Guildhall_SpawnData unread”) **stale**: producer now
reads SpawnData (R-16, `aee166a0`). Files: `DA_*_SpawnData.json`=**3**
(FTUE/Guildhall/OldManor under `Maps/`); `Type=="TATSpawnDataAsset"` scan=**4**
(4th: `DA_ClueSpawner_Gym`, 38 groups all 0/0, name lacks `_SpawnData`).
Each: 1 export, `Properties=['SpawnGroups','SceneSets']`
(+`LayerSceneRequirements` GH/OM). Verbatim:
`{"SpawnGroupTag":{"TagName":"MapVariation.SpawnGroup.MinorLoot"},
"SpawnCount":{"min":0,"max":0},"Modifiers":[]}`; GH Throwables `{75,100}`,
OM `{125,150}`; GH LSR `{"Layer":"PathBlockersA", Requirement:{
Type::RequireVariant, Variant:SV_PathBlockersA}}`. Counts: FTUE groups=5/
sets=2/LSR=0/nonzero=1; GH 90/3/**86**/75; OM 83/3/**77**/75; `Modifiers`
non-empty=**0** everywhere. `DA_SpawnBucket_*` different assets (22 files,
generated sources=22).

Producer: `parse_spawners.py:498-500` `"spawn_data": collect_spawn_data(EX)`;
`:534-544` rglobs `DA_*_SpawnData.json`; `:560-571` emits
`{tag,min,max,modifiers}`, scene_sets, verbatim LSR. Generated
`spawners.json` `spawn_data` keys FTUE/GH/OM groups 5/90/83, sets 2/3/3, LSR
0/86/77; buckets=8. Rerun **not verified**. Test `test_r16_spawn_data_emitted`
(`test_parse_producer_re.py:335-374`, FTUE fixture; pass not verified).

Consumer: `game/src` `SpawnData` comments only (`guard_placement.gd:24`,
`mission_controller.gd:5195`); `layer_scene_requirements|scene_sets`=**0**;
`"spawn_data"` never read. `game_data.gd:1594-1596` reads `civilian_meshes`
only; `mission_controller.gd:6557` reads `buckets` only. Guards proven NOT
SpawnData-driven (`guard_placement.gd:20-29`, `mission_controller.gd:5191-5204`:
116 GH markers `SpawnType=Always, SpawnGroup=None`); `level_loader.gd:3812-3826`
`scene_spawn_group_category()` maps per-marker tag→major/minor/quest only;
`SpawnCount min/max` never enforced.

**Dropped:** item-count enforcement for 75+75 nonzero groups; LSR (86+77) +
`scene_sets` unread in gd (tatlevel encoding of LSR **not verified**);
`DA_ClueSpawner_Gym` glob-missed (inert, undocumented).
**Closer:** `GameData.get_spawn_data(map)` + item-spawn selection on
`{min,max}` (e.g. GH Throwables 75–100 regression); glob-or-exclude Gym asset;
update `unparsed86.md:82` after consumer lands.

## T07-07 — Landscape layers hardcoded — **REWRITE**

Def `level_loader.gd:71-77` **[CORR]** (program `:70` = comment `:68-70`, use
**:10966** not `:10753**; grep count=2 incl. def): `"CobbleA"→T_RoadBricksA_D.png,
"GroundA"→T_GroundDirtA_D.png, "GrassA"→T_GrassA_DA.png,
"RockTileA"→T_RockTile_D.png, "CobbleB"→T_GroundCobbleA_D.png` (5 keys).
`extracted/json/**/*LayerInfo*.json`=11 (7 base + City/GroundA, City/Puddle,
Urban/CobbleA, Urban/GroundA). All 11 sampled: **no texture field** — only
`LayerName`, `PhysMaterial` (`Stone|Grass|Dirt|GroundWet|Puddle`),
`LayerUsageDebugColor.Hex`, `Puddle.Hardness=1.0`. Distinct LayerNames =
{CobbleA,CobbleB,GrassA,GroundA,GroundWet,Puddle,RockTileA}: all 5 hardcoded
keys match a LayerName; Puddle/GroundWet handled separately (`:10941,10951`).

Textures live in `M_Landscape.json` `ReferencedTextures`: `T_CobbleA_D,
T_CobbleStoneA_D, T_GroundCobbleA_D, T_GroundDirtC_D, T_GrassA_DA, T_RockTile_D,
T_RoadBricksA_D` (+_N/_ORM/_H). MF_* dumps stubs (381B, `StateId` only); CED
`TextureValues=[]` → no layer→texture binding in dump.
Compare: **MATCH** GrassA/RockTileA/CobbleB; **DIVERGE** GroundA→
`T_GroundDirtA_D` **absent** from shipped material (count 0; sole dirt ref
`T_GroundDirtC_D`); **AMBIGUOUS** CobbleA→`T_RoadBricksA_D` (also
`T_CobbleA_D`/`T_CobbleStoneA_D` Legacy refs) — unprovable from JSON. All 8
candidate PNGs exist under `game/assets/ue/Raw/...`; loader hardcodes
startscreen/Guildhall fallback `T_RoadBricksA_D` (`:10970,10988`).

Consumer grep: `parse_tables.py:3762-3764` derives layer *names* only from
`WeightmapLayerAllocations[].LayerInfo.ObjectName` → `.tatlevel.json`
`layers[].{layer,tex,channel}`; no texture emitted. Grep `LayerInfo` in
`tools/`=2 hits only. `materials.json`: `M_Landscape`×0, all D-textures×0 →
hardcode sole source (shader `tat_landscape.gdshader:1-7` consumes loader-bound
`layer_tex_N`). `build/qa/check_landscape.py:24` diagnostic only.
**[CORR]** CONSUMED-UNVERIFIED disposition correct for wrong reason: JSON is
texture-free by class design; authority is M_Landscape.

**Closer:** `landscape_layers.json` from M_Landscape ReferencedTextures/CED
(MF graph reconstruction); `level_loader.gd:71` reads it; regression asserting
GroundA=`T_GroundDirtC_D` fail-pre/pass-post.

## T07-08 — Foyer/safe-room dressing — **KEEP-SPLIT** (generated bulk consumed; code dressing honestly labelled)

Generated foyer consumed: `Building_Guildhall_POI.tatlevel.json` meshes=9,899,
actors=730, markers=295, lights=181. Sampled: `SM_Museum_DisplayCase_2x2_Tall_01..05`
×20, `SM_GuardEnforcer_Salute` ×6, `SM_SofaFancyA` ×18 (foyer pair
`[25.4664,28,-44.0657]`), `SM_StoolA` ×1 `[26.2797,28,-44.6557]`,
`SM_InteriorSign_WealthyA/CommonC` ×1/×6, `BP_SignPlate3D_C` ×16 (no text field
in record). Foyer-box sample 207 meshes. Cyan node `SM_Sphere2Count` exact
`[28.8973,30.4025,-58.002]` `hidden_in_game=true, MI_EmissiveShape` + authored
light `82A7FF`; `SM_LightBeam_Bulb` ×134 in `Guildhall_Gameplay` (0 POI) — the
134-detector set `foyer_dressing.gd:133-134` repairs; `SM_FloorPlate` ×0 POI
(×53 PeripheryA) confirms header `:16-17,53`.

Code-authored foyer repair (`foyer_dressing.gd`, 329 lines, 0×PORT_DECISION):
`_repair_emitter_bulbs:115`, `_repair_cyan_node:144` (GAP-foyer_dressing-2:145),
`_add_plaque_text:206` (hardcoded `PLAQUE_TEXT:60-63`, font PORT_APPROX `:21`),
`_add_floor_plate:241` (PORT_APPROX `:269`, pos `[27.9,27.94,-50.8]:55` KF27-only).
Cyan scale PORT_APPROX `:49-52`. POI JSON has `Text3DComponent` refs for
`_C_0/_C_5` but sampled window no string — text provenance header-only.

Safe room generated: `BP_TATSafeRoom_DEPRECATED_C_0` in `Guildhall_P`
`[-9.9203,24.8418,79.0072]`, `safe_room_player_start=TATSafeRoomPlayerStart_0`
idx6; start marker `[-15.109,26.1198,82.7748]`; wall/sconce authored in
`Guildhall_PeripheryA` (12,486 meshes): `SM_WallLightB [-13.3649,28.3694,78.842]`,
`SM_PosterGraham [-12.75,26.3,78.8]`, `GB_Floor_6x6 [-18.4057,23.9509,85.4417]`
(floor top 24.4509 = anchor `safe_room_dressing.gd:90`).
Code dressing (`safe_room_dressing.gd`, 211 lines, 0×PORT_DECISION,
STILL_UNVERIFIED `:26`): portal outline + inert trigger (`:132-159`, out of
`escape_points`), `SafeRoomLanternStation:162`, `SafeRoomSpiderFlyer:169`.
Census: 14 unique `BP_EscapePoint` (Gameplay×10 + Guildhall_P×4, PeripheryA×0,
nearest `[44.4686,28.0349,-53.5376]`); PeripheryA lanterns ×4 all `z≤-39.85` —
portal/lantern/flyer are KF14 code placements on authored wall.
`mission_controller.gd:1034-1036` records downgrade STILL_UNVERIFIED (2026-12-11) ✓.

Unlabelled code lights: `_add_guildhall_foyer_fills` (`mission_controller.gd:1065`),
`_add_guildhall_saferoom_fill:1015` at `[-14.6,28,82.6]` — no label on either.
Legacy slab separate: `level_loader.gd:10741 _build_guildhall_saferoom_floor`
pos `[126,18.52,-10.43]:10733` (Area6, NOT Area7 room); header `MISSING-UPSTREAM:
10714` but node `EXPANSION (04-41):10747` — reclassify candidate.
Den: 0 SafeRoom/Foyer hits in 6 files; den path `thieves_den_hub.gd` (T04-08).
Consumer: preloads `mission_controller.gd:26,46`; calls `:541-543,1393→1114`
(env `TAT2_P1_FOYER_DRESSING:1093`); slab `level_loader.gd:9996,10151`; probes
`probe_p1_beams.gd:31,663`, `probe_p1_safe.gd:112`, `probe_safe_dressing.gd:115`.
**Closer:** frame-diff KF14/KF27 pins (`safe_room_dressing.gd:29`); probes exist
but **not run — not verified**.

## T07-09 — Cubemap lighting vs MapBuildDataRegistry — **NOT-CONSUMED-PROVEN** (registry) / cubemap consumed-via-weather default-off

Dumps: exactly 2 `*BuiltData.json` — `MainMenu_BuiltData.json` (9 exports:
1×Registry, 6×LightMapTexture2D, 2×ShadowMapTexture2D),
`Launcher_BuiltData.json` (1×Registry). No OldManor/Guildhall BuiltData.
Registry export keys `[Type,Name,Flags,Class,Package,Properties,
MeshBuildData,LevelPrecomputedVolumetricLightmapBuildData]`; `Properties` sole
key `LevelLightingQuality` = `Quality_Production`/`Quality_Preview`. **No
Cubemap/SkyLight field in registry.** `MeshBuildData` (MainMenu only): 2 GUIDs,
`LightMap` textures `HQ_Lightmap0_6/LQ_Lightmap_0_6/SkyOcclusion0_6` (+`_11`),
`PF_DXT5|PF_DXT1`, `LMF_Streamed`; VL data Bounds `Min{-4517.49,-7993.85,-2762.72}`
dims 16×32×16 (Launcher 16×16×16).

Consumer grep registry terms over `game/src`+`tools` = **0**. Hits only docs
(`CYCLE_5_PROGRAM.md:67`, `unparsed86.md:30`, `gen_static_gaps.py:178,271`,
`static_gaps.json:1042-1048`) ✓ NOT-CONSUMED-PROVEN upheld.

Cubemap actual path (weather): `parse_weather.py:5-10` reads
`BP_WeatherPreset_*` → `weather/<preset>.json`; `:378` SkyLightComponent;
`:463-465` emits `intensity/light_color/cubemap`. Generated: `gloomy.json`
`sky.cubemap=/Game/MaterialLibrary/Utility/Cubemap_GroundFloor_01`,
`intensity=2.0`; 16 presets non-null (GroundFloor_01×8, T_FakeSpecular1×7,
daylight×1). `parse_cubemap.py:3-12,46,219-231` → `ibl/cubemaps.json`
(`tat2.cubemaps/1`): counts cubemaps=3, faces=18, rejected=0.
Consumer: `cubemap_loader.gd:38,84-94,108-153`; `weather_profile.gd:6,727-751,
1394,1399-1401` sets ambient **only `if available`**. Gating
`cubemap_loader.gd:69-81` mode from `TAT2_IBL`, unset→`off`; `:118-119`
off→`{available:false, reason:"TAT2_IBL=off"}`; `weather_profile.gd:1383-1385`
default byte-for-byte today. Runtime effect **not verified**.
`level_loader.gd` has no cubemap reference (record-only `:5250-5252,9171-9172,
8676`; `mission_controller.gd:1715-1721` “recorded only”); per-level
`sky_lights[].cubemap` (`SLS_SpecifiedCubemap`) is **not** the live ambient path.

**Gaps:** baked lightmaps/VL bricks (menu/launcher only) no consumer (Godot has
none found); gameplay-map BuiltData existence **not verified**; IBL default-off
pending visual proof (`cubemap_loader.gd:70-71` DEFERRED wave3-visual).
**Closer:** keep registry dumps as bake-quality evidence (delete the *claim*,
not dumps); verify `TAT2_IBL=ambient` vs captured ambient; optionally promote
per-level `sky_lights[].cubemap` via `ambient_for_ue_path`.

## T07-10 — Foliage/grass — **SPLIT**: FISC instances PORTED / metadata redundant / grass PORT-MISSING

FoliageType: 40 files (11 `Stylized_forest_2 SM_sf2_*` + 29 `Art/Environment`).
Sample `SM_sf2_birch_02_FoliageType.json`: `Mesh=StaticMesh'SM_sf2_birch_smallA'`,
`Density=5.0`, `ScaleX{0.8,1.5}`, `AlignToNormal=false`, `BodyInstance{QueryAndPhysics,
BlockAll,+Interact/AOE/Ping:ECR_Block}`; `SM_CityFlowerB` Density=500.0. Census:
Density 2.0–500.0, 11/40 `BodyInstance`, 40/40 `ScaleCurve.EditorCurveData={}`,
37 unique Mesh refs.

Grass: sole `LGT_GrassBaseA.json`: `GrassVarieties=3`, all
`GrassMesh=SM_Grass:/Game/Art/Environment/Nature/Grass/SM_Grass.2`,
`GrassDensity.Default=1000/500/300`, `bUseGrid=true`,
`PlacementJitter=0.3/0.5/0.5`, `EndCullDistance=9000/10000/8000`,
`ScaleX=1–2/1–2/1–2.5`, no BodyInstance. **Shipped-live** (refutes dead):
`LandscapeComponent.GrassTypes=[LGT_GrassBaseA]` OldManor_P 128/128,
Guildhall_Landscape 18/18, MainMenu 64/64; UE generates at runtime from
`GrassA` layer, never baked (`SM_Grass` in `Maps/`=0).

Placement already baked for foliage: `FoliageInstancedStaticMeshComponent`
(OldManor_P 34 comps, 34/34 `PerInstanceSMData`, 3,721 instances);
`parse_tables.py:3006-3011,3036ff` consumes `FISC/HISC/ISMC+PerInstanceSMData`
→ `.tatlevel.json meshes[]`; generated OldManor_P 3,815 meshes / 2,810 `sf2`
instances; across 107 tatlevels 3,403 `sf2` instances, `SM_Grass`=**0**.

Consumer grep: `game/src` `FoliageType|GrassType|LGT_Grass`=0 (material tokens
`surface_resolver.gd:45,154`, `audio_manager.gd:405` only); `tools/parse_*.py`
same =0 (exceptions `audit_allowlists.json:8`, `parse_materials.py:740` comment).
`SM_Grass.glb` exported but instantiated nowhere. Foliage gate current:
`level_loader.gd:469-478 FOLIAGE_TOKENS` + `:1452-1463 _is_authored_foliage()`
(shading gate only); `:653 CLUTTER_TOKENS` contains `"sm_grass"` with zero
generated instances.

**Gaps:** (1) grass blades/density/cull/jitter dropped (texture ported
`level_loader.gd:75`, surfaces via layer token; in-engine **not verified**);
(2) `Density/ScaleCurve/DensityFalloff` unread — redundant iff FISC complete;
Guildhall source FISC 664 instances vs generated 1 `sf2` **not reconciled**;
(3) tree collision (`BlockAll` vs `mesh_collision.json SM_sf2_*` + clutter
exclusions `:653,690`) string-only, runtime **not verified**.
**Closer:** FoliageType reclassify CONSUMED-VIA-FISC (prove Guildhall count +
tree collision Wave-2); LGT producer baking `SM_Grass` MultiMesh from
`GrassTypes`+weightmap at 1000/500/300, cull 8–10k; visual_gate diff = criterion.
