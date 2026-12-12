# Parity audit 005 — level geometry, collision, world streaming, portals

Scope read-only; frames only `/tmp/opencode/parity-audit/agent_005/` (f_5…f_2100 =
00:05,01:00,03:00,05:00,10:00,15:00,20:00,25:00,30:00,35:00 of the 2255.75 s Steam
capture). No r2 run needed: r2wave agent_056 already tables
`WorldPartitionLevelStreamingPolicy` registrar @0x143e84c30 and WP runtime-cell
helpers @0x143e98920/0x143ea8b00 in `docs/loop/cycle5/r2wave/agent_056.md:33-84`;
INDEX/LEDGER contain no level/collision/portal rows (grep clean).

## Census (measured this audit)

| Surface | Evidence | Count |
|---|---|---|
| Generated levels | `game/data/generated/levels/**/*.tatlevel.json` | 107 files, 139,838 meshes, 12,941 actors, 2,142 lights |
| Extracted maps | `extracted/json/Maps/**/*.json` | 625 files |
| Collision producer | `game/data/generated/mesh_collision.json` (`tat2.mesh_collision/1`) | 1,994 meshes, 8,603 elements (box 2,334 / convex 5,924 / sphere 50 / sphyl 295), 334 no-simple packages (293 complex-as-simple, 41 no-collision) |
| Streaming graph (Guildhall_P) | generated `streaming_levels` == extracted `LevelStreamingAlwaysLoaded_*`/`LevelStreamingDynamic_*` in `extracted/json/Maps/Guildhall/Guildhall_P.json` | 16 always + 12 dynamic — exact match |
| Acoustic portals | `game/data/generated/gameplay/hearing.json` `acoustic_portals.count` | 285 (128 Guildhall POI_Audio, 128 OldManor_Audio, 16 menu, 8 FTUE_Audio, 2 JewelryStore, 1 Guildhall_Audio, 2 DenTest) |
| Map boundaries | generated `map_boundaries` | 13 (Guildhall 5, OldManor 6, FTUE 1, DenTest 1) |

## Findings

1. **Streaming is graph-resolved at load, never streamed at runtime (high, levels lane).**
   Shipped: Guildhall_P authors 16 `LevelStreamingAlwaysLoaded` + 12
   `LevelStreamingDynamic` (extracted dump above; POI/3rdFloor carry
   `LevelTransform` (1000,-2800,2150), Vault (750,2060,1238.447)). Port:
   `level_loader.gd:10563` `_resolve_authored_streaming` adds only `type=="always"`
   files missing from the supplied set; dynamic levels enter only via the
   hard-coded base list + contract append in
   `game/src/missions/mission_controller.gd:1835-1890` (`GameData.get_contract_sublevels`,
   `game/src/core/game_data.gd:1001`). Nothing loads/unloads during play, so the
   port cannot pop-in like a mis-tuned WP cell — but pays whole-map memory and
   would diverge if a contract sublevel is entered late. `streaming_levels`
   records carry no `LevelTransform` (only `level`+`type`), so the transform
   survives only if the producer baked it into mesh `pos` (POI tatlevel mesh
   range x −37…63 m suggests baked) — **STILL_UNVERIFIED** per-sublevel.
   Note `Guildhall_SkyboxGeo` is shipped *dynamic* (Dynamic_11) but port base
   lists load it always; harmless visually since `DECORATIVE_SUBLEVEL_TOKENS`
   (`level_loader.gd:669-673,3713`) strips its colliders/occluders.
   Footage shows seamless interior→rooftop→street at 05:00 and interior
   balustrade/library at 15:00 with no visible stream-in pop in sampled frames
   (955px stills; fine pop would need full-res frame diff — **STILL_UNVERIFIED**).

2. **Collision is authored-AggGeom-first but budgeted; drops are possible (high, collision lane).**
   `game/src/core/collision/authored_collision.gd:1-1049` converts UE cm→m with
   Y/Z swap, full-extent boxes (no 2×), capsule length+2R, baked FTransform for
   convex; merges/tessellates to one shape per instance, coalesces >16-element
   or cost>250 meshes to one AABB trimesh (`reduced=true`, counted). Loader caps:
   `MAX_BUILDING_SHAPES=31_400`/`MAX_TOTAL_SHAPES=32_000`
   (`level_loader.gd:360-386`), FTUE raised 40k/44k; measured authored demand
   30,873 building shapes leaves only ~527 headroom, so any other map at
   Guildhall density risks `collision_dropped>0` (counter exists, never silent).
   Deliberate non-colliders: clutter tokens (`level_loader.gd:665` CLUTTER_TOKENS),
   coplanar convex hulls skipped (`authored_collision.gd` PLANAR_EPS_M), absent-
   BodySetup meshes get **no** invented trimesh except `/Game/Test/` (header).
   293 complex-as-simple packages collide as render trimesh. GOALS.md:53 cites
   "8,601 elements / convex 5,922" vs current producer 8,603/5,924 — stale by 2,
   cosmetic. Footage cannot evidence collider fidelity; no grab test run here.

3. **Occlusion is a port substitute, measured-fit but not shipped-equivalent (med, levels lane).**
   `level_loader.gd:684-713,6366-6397`: max 768 `BoxOccluder3D`, 6–48 m length,
   ≥0.25 m thickness, inset 10 cm/side; roofs (12.9% AABB fill), stairs, interior/
   prison walls excluded by token after measured pop-in incidents. This is a
   Godot-side culling heuristic; shipped WP/HLOD occlusion behaviour is
   **STILL_UNVERIFIED** (r2 agent_056 tables only the WP class registrars, no
   radii/cell sizes). Footage 00:05 Den attic, 01:00 Den office, 30:00 basement
   map show no gross occlusion pop at sampled instants.

4. **Acoustic portals: 285 in hearing data, 287 in tatlevel actors — 2 level-instance portals missed by hearing scope (med, portals lane).**
   tatlevel actor census: 287 `BP_TATAcousticPortal_C` + 1 `BP_FloorPOrtal_C`
   (Building_Guildhall_POI). The extra 2 are `AkAcousticPortal_1/2` in
   `FTUE/FTUE_Geometry.tatlevel.json` tagged `level_instance: FTUE_Geometry.json::LevelInstance_35`,
   absent from `hearing.json` `by_sublevel`. Portals are **not built by the
   level loader** (only mention: marker-lock token list `level_loader.gd:409`);
   they are consumed statically by `game/src/ai/hearing_data.gd:630+`
   (`acoustic_portals()`) and `game/src/ai/hearing_occlusion.gd:1-98`: binary
   pass/block, closed swinging door blocks, `MAX_PORTAL_PASSES=8`,
   fail-open invented. Shipped `UTATAISettings.DistanceMultiplierWhenPropagatingThroughClosedPortal`
   @+0x134 (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:8148`) is
   **STILL_UNVERIFIED** (sentinel 0.0). GOALS.md:57 "285 whole-game, 14 in loaded
   scope" is stale: Guildhall always-load pulls POI_Audio (128) + Guildhall_Audio
   (1) = 129 portals in scope. Footage 15:00 (interior, crank interaction) and
   35:00 (escape) show doorway-scale spaces consistent with authored portal
   boxes, but audio behaviour is not frame-provable — **STILL_UNVERIFIED**.

5. **Map boundaries: data present, comments stale (low, doc drift).**
   `game/src/ui/map_boundaries.gd:20-57` and `game/src/ui/hud.gd:6562-6565` still
   claim generated payloads "do not carry `map_boundaries` yet / returns [] today
   (HUD 64 m fallback)", but all four *_P tatlevel files now carry the 13
   authored rows and `level_loader.gd:5790-5796,9286-9287` collects + counts
   them. Functional path exists; comments mislead. Footage 30:00 shows the
   shipped Basement floor map with floor list (ROOFTOP/SECOND/FIRST/BASEMENT),
   matching the boundary-label system.

6. **Level geometry fidelity is producer-faithful at the row level (context, high).**
   107 tatlevel files mirror 625 extracted Map JSONs; Guildhall load set =
   POI (9,899 meshes) + POI_3rdFloor (3,646) + PeripheryA (12,486) +
   SkyboxGeo (33,547, decorative) + Gameplay/Geometry/Landscape sublevels.
   `_prescan_merged_sublevels` (`level_loader.gd:10464+`) key-scans
   `level_instances` (190 corpus-wide) to avoid double-parsing merged copies —
   a port-only optimisation, labelled as such.

## Unknowns (STILL_UNVERIFIED)

- Shipped WP streaming cell radii, unload distances, and whether dynamic
  contract sublevels stream by trigger or by contract selection (r2 agent_056
  gives class names only; no targeted r2 run needed for this audit).
- Whether every sublevel `LevelTransform` is baked into tatlevel `pos` by the
  producer (spot-checked POI only).
- Closed-portal distance multiplier value/formula (TAT.hpp:8148).
- Runtime `collision_dropped` count on the current Guildhall build (needs a
  live load probe; not run — read-only audit).
- GOALS.md gates G1/G2 remain unchecked; nothing here promotes them.
