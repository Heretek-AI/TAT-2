# Agent 072 — props / world dressing parity audit (2026-12-11)

Scope: prop census (extracted dumps vs generated levels), `level_loader.gd` prop
handling, foyer dressing, safe-room dressing, Den hub dressing. Frame stills in
`/tmp/opencode/parity-audit/agent_072/` (f_30…f_1900 = 00:30,02:00,03:00,04:00,
05:00,06:00,08:00,10:00,12:00,15:00,18:00,25:00,31:40 of 2255.75 s). No r2 run:
prop placement is data (tatlevel `meshes[]`), not native code; r2wave
INDEX/LEDGER grepped clean for prop/dressing rows.

## Census (measured this audit)

| Surface | Count | Source |
|---|---|---|
| Generated tatlevels | 107 files, 139,838 mesh entries, 12,941 actors | `game/data/generated/levels/**/*.tatlevel.json` |
| Distinct mesh paths in generated | 1,673 | census this audit |
| `/Props/`-subtree mesh entries | 15,647 (528 distinct paths) | same |
| Props subcat leaders | Debris 3,039 / Containers 2,925 / Books 2,098 / WoodPlanks 1,425 / Pipes 1,255 / Furniture 1,146 / Kitchen 694 | same |
| GLB coverage | 2,065 GLBs; **all 1,673 distinct paths have a basename-matched GLB** | `extracted/assets/**/*.glb` |
| mesh_materials DB miss | **24 distinct paths / 591 entries (0.42%)** — `/OLD/` (139), `/Unused/` walls (315), `/Engine/BasicShapes` (110), skysphere/template/bush | `mesh_materials.json` (2,065 keys) vs census |
| ThievesDen_Geo | 131 meshes / 74 distinct / 17 actors; 70 Props entries | generated level |
| Guildhall POI (foyer) | 9,899 meshes / 730 actors; DisplayCase 34, Museum_DisplayCase_2x2_Tall 20 (4 vitrine assemblies + Salute), Sofa 32, SignPlate 15 | same |
| extracted Props dumps | 1,281 files `extracted/json/Art/Environment/Props/**` | — |
| `_mid_unresolved.json` | unresolved_count = 0 | generated |

## Findings

| # | Sev | Finding | Evidence |
|---|---|---|---|
| F1 | P2 | **24 mesh paths have no material-DB entry → flat-white fallback.** All have GLBs, so they render (geometry present, material tier-3 flat + counted). 315/591 are `/Unused/` wall variants (CornerB_1x6 ×76, TrimWallBayWindowA ×80, Wall_1x6 ×133) — if any ship-visible sublevel places them, walls go chalk-white. OLD crates/planks/pipes (139) likely dev-leftovers; BasicShapes (110) are debug-ish. Loader counts them (`fallback_material_count`, `level_loader.gd:155-156`; prop path `bind_prop_scene_materials` warns once `:2958-2964`). | census above; level_loader.gd:155,2937-2965 |
| F2 | P2 | **Foyer dressing repairs are honest PORT_APPROX but 2 of 4 have no authored counterpart.** FloorPlate: 317 entries exist in 4 other files but **0 in POI** — placement (27.9,27.94,−50.8, scale 0.6) is KF27-invented, meta-labelled (`foyer_dressing.gd:70-73,386`). Cyan node: POI proxy is `hidden_in_game` SM_Sphere2Count (131 POI instances!); visible node is authored-mesh-at-KF27-size stand-in (0.03,0.35,0.10) (`:64-69,310`). Bulbs: LightBeam_Bulb 330 entries in 2 files, 0 in POI tatlevel yet `_repair_emitter_bulbs` scans scene suffixes — works only if another sublevel's batch carries them. Plaque text: 15/16 plates dressed as Label3D (font/pixel/outline invented `:339-345`); LIBRARY (`_4`) documented gap, hidden mesh (`:85-88`). Footage 31:40 (f_1900) shows LOUNGE plate + bust plinths — plate legibility at that range is exactly the invented-Label3D risk. | foyer_dressing.gd:46-91,253-389; POI census; footage f_1900 |
| F3 | P2 | **Safe-room dressing composition is STILL_UNVERIFIED by its own header** — portal/lantern/flyer placed from authored rows on the Area7 wall, but the extract authors **no** BP_EscapePoint and **no** BP_ToggleableLanternA in that room (14 escape markers elsewhere, nearest (44.5,28.0,−53.5); 4 PeripheryA lanterns all z≤−39.85). Meshes/materials/colours authored 1:1 (`safe_room_dressing.gd:15-18,85-107`); x-composition (portal 1.871 m east of sconce, flyer 2.315 m west) is KF14 eyeball, honestly labelled (`:26-36`). Trigger is inert by design (monitoring off, layer/mask 0, `:149-161`) — present but detects nothing; correct per #97, but a viewer sees a "portal" that does nothing. Census confirms wall is rich: PeripheryA poster row incl. SM_PosterGraham at (−12.75,26.3,78.8) ×2 dupes, SM_WallLightB at (−13.3649,28.3694,78.842) — anchor checks out. | safe_room_dressing.gd:26-107; PeripheryA census |
| F4 | P2 | **Den deco pedestals: EXPANSION stand-in, fail-closed anchors.** Port cycles fixed 3-item tableau (egg/owl/emerald) instead of inventory-driven `BP_ThievesDenLootDecoMgr` (`den_decoration_pedestal.gd:14-24`) — labelled EXPANSION, authored meshes only, loader-miss counted. Anchors: 4 authored `BP_TestDecoArea` roots required; empty→1 counted fallback, ≠4→0 spawned + push_error (`thieves_den_hub.gd:74-107`). Gramophone same pattern (`:134-166`). Candelabra/wall-light bubbles are port Area3D spheres (r=1.2 m) over hazards authored fixtures (`:169-211`). Honest, but Den dressing ≠ shipped manager behaviour. | thieves_den_hub.gd:57-211; den_decoration_pedestal.gd:14-30 |
| F5 | P3 | **Loader prop substitutions are scoped and counted (good), but WorldGrid swaps change authored art.** Door/gate/fence WorldGrid surfaces → MI_TrimMetalSurfaceA/MI_Glass_Display; mountain cards → MI_Mountain17 (`level_loader.gd:2992-3051`). Justified (checkerboard placeholder = unassigned slot), never global. `bind_prop_scene_materials` binds per-instance overrides, never mutates shared mesh (`:2921-2935`). Candle flames: wick heights are PORT CONSTANTS (0.16/0.46/1.35/0.55 m), quad labelled expansion (`:5364-5378`). | level_loader.gd:2992-3051,5364-5378 |
| F6 | P3 | **Den bust/wardrobe are NOT in ThievesDen_Geo — they live in ThievesDenTest_P** (SM_StatueBustHumanA at (4.5,41.1,268.2); SM_ThievesDen_Wardrobe + Mirror at (−5.03,40.11,274.34)). Mission controller reads `wardrobe_positions` from ue_level_data with anchor-offset fallback (`mission_controller.gd:2178-2184`). Footage 00:30 (f_30) shows the bust + desk lamp on the map table; 02:00 (f_120) shows the open wardrobe — both match Test_P placements, so parity holds **iff** Test_P is in the loaded sublevel set. Bust census: 67 entries / 8 files (POI 21, FTUE_Geometry 17, JewelryStore 15…). | ThievesDenTest_P census; mission_controller.gd:2178-2184; f_30, f_120 |
| F7 | info | **Foyer core dressing IS authored in POI and loader-complete:** 4× Museum_DisplayCase_2x2_Tall_01..05 + GuardEnforcer_Salute vitrines at (51.7,37.5,−52.9), (−19,36.5,−26.3), (24.37,29.2,−47.7), (51.52,37.5,−34.65) — footage f_1900 foyer (busts on plinths, statue mid-frame, LOUNGE sign) is consistent. 15 SignPlate meshes present; dressing only adds text. | POI census; footage f_1900 |

## Footage prop checks (640px stills)

- **00:30 Den map table** (f_30): desk lamp, bust, paper map with miniatures — matches ThievesDenTest_P bust + Den desk-lamp fixture.
- **02:00 wardrobe** (f_120): open bureau, shelves, mirror, gear — matches SM_ThievesDen_Wardrobe assembly.
- **05:00 street** (f_300): chest/trunk prop, wet cobbles, pink neon, lamp posts, fence — PeripheryA/Gateway props present, no white-flat surfaces visible at this range.
- **08:00 approach** (f_480): streetlamp, tree, hedges, iron fence, cobbles — crisp, no pop-in at sample.
- **31:40 foyer** (f_1900): twin bust plinths, distant Salute statue, LOUNGE plate — POI authored set confirmed visually.

## STILL_UNVERIFIED

- Whether the 24 no-DB paths (esp. 315 `/Unused/` wall entries) are placed in any shipped-visible sublevel or are producer noise — needs per-sublevel visibility check vs streaming graph (agent_005 lane).
- Safe-room portal/lantern/flyer x-composition vs KF14 frame-diff (named closer in header, not run here).
- Foyer floor-plate authored placement (none exists in POI export; KF27 visual only) and cyan-node true visual size (BP/Niagara overlay, not exported).
- Plaque Label3D legibility vs shipped Text3D mesh text at foyer distances (f_1900 at 640px cannot resolve it; needs full-res crop).
- Whether Test_P bust/wardrobe are in every Den load path or only FTUE/test contracts (mission_controller fallback exists for a reason).

## Bottom line

Prop *geometry* parity is strong: 139,838 authored placements, 100% GLB coverage, `_mid_unresolved=0`, foyer/Den authored sets verified against footage. The gaps are material-side (591 flat-white entries, F1), three honestly-labelled PORT_APPROX/EXPANSION dressing repairs (F2–F4), and one composition that is STILL_UNVERIFIED by its own admission (F3). No r2 needed; no invented values found — every stand-in is meta-labelled and counted.
