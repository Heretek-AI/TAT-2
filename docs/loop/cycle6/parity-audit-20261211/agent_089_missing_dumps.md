# Agent 089 — Missing extracted files (prior ~122-class gap) parity audit (2026-12-11)

Scope: live file-set diff of `extracted/json/` in TAT-2 vs the read-only Soruce tree
(`<sibling TAT-Soruce checkout>/extracted/json`), both `census.json`/`errors.log`,
`docs/loop/cycle5/SORUCE_MONITOR.md`, and port-consumer search (`game/src/**`,
`tools/*.py|*.gd`, `game/data/generated/**`). Nothing copied or overwritten. No r2 run:
the gap is dump-root selection, not a native-code question, so no VA could settle it.

## Census (live, this audit)

| Measure | TAT-2 | Soruce | Delta |
|---|---|---|---|
| `json/` files | 12,557 | 12,669 | **112 missing, 0 extra** |
| Shared files size-differing | 71 (all `Art/Animation/**`, all larger in TAT-2) | — | TAT-2 richer, see below |
| `census.json` universe | 12,560 pkgs, 12,465 dumped, **95 missing** (62 test + 33 non-test) | 12,560 / 12,560 / **0 missing** | 95 |
| `errors.log` | 0 errors (run 2026-12-12T03:27Z) | 0 errors (2026-12-12T01:57Z) | same filelist hash `f9c0fe30…` both |
| `raw/` files | 141 | 141 | identical |
| `assets/*.png` | 2,556 | 2,556 | identical; ex-`.import` asset sets identical (4,636 extra `.import` are local Godot imports) |

Reconciliation of the three numbers (this is where the stale "122" came from):

- Monitor's original sweep: **124** missing JSONs. Coordinator then copied the 12
  real-content JSONs (Cloth×7, Camera VelocityFOV×1, Ranking×1, PerfTest camera×1,
  VFX `SM_{thick,thin}`×2) — all verified present in TAT-2 now. 124 − 12 = **112** filesystem.
- Census universe is 12,560 *game* packages (`/Game` 12,547 + `/OSECore` 6 +
  `/UltraDynamicSky` 5 + `/Wwise` 2): missing **95** = 62 test + 33 non-test.
- 95 + 17 `Engine/`-mount files (outside the census universe) = **112**. Exact.
- "122" matches no live count (132 census classes, 112 files, 95 census-missing) — superseded.

Census missing by class: StaticMesh 42, Texture2D 20, Blueprint 15, FileMediaSource 14,
MediaPlayer 2, MediaTexture 2. Both `errors.log`s are header-only (0 errors): the gap is
Exporter root-set selection (`Tables()` roots skip `Test/`, `Movies/`, `Editor/`, `Engine/`),
not extraction failure.

## Domain verdicts (the scoped domains)

| Domain | Missing | Evidence |
|---|---|---|
| **Sky** | 12 EngineSky + 3 UDS brushes (+2 MapTemplates sky-adjacent) | Port sky is procedural (`tat_sky.gdshader`); `tools/parse_weather.py:191` reads the game's own `Art/Environment/Weather/Skybox/C_Sky_Gradient.json`, present both sides (Weather dir 40 = 40). No consumer for Engine templates. |
| **Blendspace** | **0** | `Art/Animation/` 1,209 = 1,209; `BS_*` 16 = 16; `*Blend*` 40 = 40. The 71 size-diffs are all here — see below. |
| **Effects** | 2 test field-nodes only | `VFX/` 7 = 7 (`SM_thick/thin` present post-copy). `Test/FieldNodes/FS_*_EDITORCOPY` ×2: zero src/generated hits. |
| **Audio** | **0** | `Audio/` 1,559 = 1,559; `WwiseAudio/` 2 = 2. |
| **UI** | **0** (in `UI/`) | 327 = 327. Movies/FTUE stubs are UI-adjacent — side-channel covered, row below. |
| **AI** | **0** | 177 = 177. |
| **Gameplay** | **0 real** | `Gameplay/` 1,193 = 1,193; `TAT/` 10 vs 13 (only the 3 UDS brush textures); `Core/` 31, `Missions/` 30, `Matchmaking/` 1 (Ranking present), `Camera/` 1 (VelocityFOV present), `ClothSimulation/` 7 (present). The 12 previously-real gaps are closed. |

## The 112 missing files, classified by group

Consumer search: exact-stem match over 294 `game/src`+`tools` files and 569 generated
JSONs. "Consumer exists" below means a runtime/generated consumer, not a substring accident.

| Group (count) | Consumer? | Disposition | Priority |
|---|---|---|---|
| `Test/LevelKits/**` Graybox×48 + Mansion `curtain_001` (49) | **Generated exists**: referenced by name in generated `.tatlevel.json` (FTUE, Guildhall, MainMenu startscreen, OldManor) and `mesh_materials_provenance.json` rows (`glb_found: true`); `level_loader.gd:11439` binds them via the generic mesh path "where present". Dump absent in TAT-2 `extracted/` ⇒ re-deriving generated data from the TAT-2 dump alone would drop these rows. | Copy-candidate for producer reproducibility (agent_090/082 territory) or census-exempt as test. Not a runtime block. | **P2 reproducibility / P3 runtime** |
| `Test/Art/Primitives/SM_Shape_*` (6) | **Src exists as explicit skip**: `level_loader.gd:5245-5256` hides them as debug debris (`debug_shape_hidden`), `_is_debug_shape_mesh` at `:5799-5824`; exceptions are deliberate re-uses (`SM_Shape_Plane` moon backlight `:5833+`, `SM_Shape_Sphere` moon `:2702` mission_controller). Generated mesh_materials row keeps the slot check working. | Exclude — editor test primitives the port intentionally hides. | P3 |
| `Test/Art/Grunge/*` (4) + `Test/Art/Nisha_ShaderTest/.../Blank_N` (1) | **Missing** (no exact-stem src/generated hit) | Exclude — shader-test/grunge test textures. | P3 |
| `Test/FieldNodes/FS_{Base,Radial}Field_EDITORCOPY` (2) | **Missing** (no hits) | Exclude — editor-copy field nodes, no VFX consumer. | P3 |
| `Movies/**` Intro×3 + FTUE×15 (18) | **Exists side-channel**: `tutorial_ui.gd:36-92,323,531` binds authored ids from `game/data/generated/videos.json` (15 ids) to `.ogv` assets — 15/15 `.ogv` present on disk. Missing dumps are 391–685 B `MediaPlayer`/`FileMediaSource`/`MediaTexture` stubs (census classes 14+2+2). | Accept side-channel as authoritative; optional stub copy for census completeness only. | P3 |
| `Engine/Content/EngineSky/**` (12: `C_Sky_{Cloud,Horizon,Zenith}_Color`, `SM_SkySphere`, `T_Sky_{Blue,Clouds_M,Stars}`, 5× `VolumetricClouds/T_*`,`VT_*`) | **Missing** for the templates (the word "VolumetricCloud" in `weather_visuals.gd:703`/`parse_weather.py:381` is the game's own cloud component from present preset dumps; `SM_SkySphere` instances are intentionally invisible, `level_loader.gd:5230-5235`). Generated `materials.json` mentions EngineSky only as provenance. | Exclude engine templates. Selective copy (5 volumetric textures + 3 sky curves) only if agent_001/002 wants template params. | P2 research / P3 runtime |
| `Engine/Content/MapTemplates/**` (4) + `EngineMeshes/Sphere` (1) | **Missing** (`SM_Template_Map_Floor` appears only in generated provenance for a `Developers/` test level) | Exclude — engine template content, outside census universe. | P3 |
| `Editor/ClassIcons/*` (8) + `Editor/Icons/*` (4) | **Missing** (zero src/generated hits, incl. `T_TOWMission*`, `T_TATWeatherManagerIcon`) | Exclude — editor tooling icons only (the `TOWMission*` names are icon textures for editor asset classes, not the mission data, which is present). | P3 |
| `TAT/Plugins/UltraDynamicSky/.../Weather/*Brush*` (3: `DLWE_Radial_Brush`, `Brush_Circle`, `Brush_Radial`) | **Missing** (zero exact-stem hits; UDS materials present in generated data are the present-side files) | Defer/exclude — brush-mask weather textures; port weather is preset-driven from present `BP_WeatherPreset` dumps. Copy only if a weather-brush parity item is opened. | P3 (P2 if such an item opens) |

Counts check: 49 + 6 + 5 + 2 + 18 + 12 + 5 + 12 + 3 = **112**. ✓

## The 71 size-differing shared files — do not overwrite

All 71 are `Art/Animation/**`; TAT-2 is larger in **71/71**; `CompressedCurveData` present in
71/71 TAT-2 files, 0/71 Soruce files (verified live, e.g. `AN_Crawl_Turn90_L` 102,680 B vs
3,539 B). Soruce's dump used a curve-stripping compression profile for this subset. TAT-2's
dumps are the richer ones — **no action; never overwrite TAT-2 anims from Soruce** (per task
instruction, nothing was copied).

## STILL_UNVERIFIED

- Whether the `glb_found: true` meshes behind the Graybox rows were generated from a Soruce
  dump run (provenance records the result, not the run) — agent_090's reproducibility question.
- Shipped-game semantics of the 3 UDS brush masks (whether `BP_WeatherPreset` dumps reference
  them) — not checked here; belongs to agent_001/002 if pursued.
- Origin of the brief's "122" figure — no live artifact contains it.

## Bottom line

There is no remaining real-content gap in the scoped domains: every previously-real file
(cloth, camera, ranking, VFX meshes, perf camera) is present in TAT-2, and
blendspace/effects/audio/UI/AI/gameplay trees are file-identical to Soruce. The live 112-file
diff is entirely test/editor/engine-template/media-stub content. The only item above P3 is
Test/LevelKits Graybox (49) as a *reproducibility* debt — generated data already covers
runtime — and EngineSky (12) as optional sky research material. Recommended closer is the
Exporter-roots fix + census regen (monitor T10-03), not wholesale copying.

## Appendix — the 112 missing files (relative to `extracted/json/`)

```
Editor/ClassIcons/T_TATWeatherManagerIcon.json
Editor/ClassIcons/T_TOWActorSpawnBucketAsset.json
Editor/ClassIcons/T_TOWMissionAsset.json
Editor/ClassIcons/T_TOWMissionGoalsAsset.json
Editor/ClassIcons/T_TOWMissionPatronAccoladeAsset.json
Editor/ClassIcons/T_TOWMissionPatronComplicationAsset.json
Editor/ClassIcons/T_TOWMissionPatronRuleSetAsset.json
Editor/ClassIcons/T_TOWMissionSpawnDataAsset.json
Editor/Icons/T_Pedestrian.json
Editor/Icons/T_Swordsman.json
Editor/Icons/ammo-box-128.json
Editor/Icons/jug-128.json
Engine/Content/EngineMeshes/Sphere.json
Engine/Content/EngineSky/C_Sky_Cloud_Color.json
Engine/Content/EngineSky/C_Sky_Horizon_Color.json
Engine/Content/EngineSky/C_Sky_Zenith_Color.json
Engine/Content/EngineSky/SM_SkySphere.json
Engine/Content/EngineSky/T_Sky_Blue.json
Engine/Content/EngineSky/T_Sky_Clouds_M.json
Engine/Content/EngineSky/T_Sky_Stars.json
Engine/Content/EngineSky/VolumetricClouds/T_CloudMask.json
Engine/Content/EngineSky/VolumetricClouds/T_CloudPattern.json
Engine/Content/EngineSky/VolumetricClouds/T_Profile_08.json
Engine/Content/EngineSky/VolumetricClouds/VT_Lightning.json
Engine/Content/EngineSky/VolumetricClouds/VT_PerlinWorley_Balanced.json
Engine/Content/MapTemplates/SM_Template_Map_Floor.json
Engine/Content/MapTemplates/Sky/Desert_Outer_HDR.json
Engine/Content/MapTemplates/TilingNoise05.json
Engine/Content/MapTemplates/daylight.json
Movies/IntroCinematic/IntroCinematicMediaPlayer.json
Movies/IntroCinematic/IntroCinematicMediaPlayer_Video.json
Movies/IntroCinematic/IntroCutscene_animatic_v2.json
Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer.json
Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer_Video.json
Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial.json
Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial_02.json
Movies/Tutorial/FTUE/crouching_noise_tutorial.json
Movies/Tutorial/FTUE/lean_and_turret_tutorial.json
Movies/Tutorial/FTUE/lockpicking_tutorial_video.json
Movies/Tutorial/FTUE/shadoworb_tutorial_01.json
Movies/Tutorial/FTUE/shadoworb_tutorial_02.json
Movies/Tutorial/FTUE/shadoworb_tutorial_03.json
Movies/Tutorial/FTUE/smokebomb_los_tutorial.json
Movies/Tutorial/FTUE/sprinting_noise_tutorial.json
Movies/Tutorial/FTUE/takedown_tutorial_video.json
Movies/Tutorial/FTUE/vistara_diamond_tutorial.json
Movies/Tutorial/FTUE/walking_noise_tutorial.json
TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/DLWE_Radial_Brush.json
TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/Mask_Brushes/Brush_Circle.json
TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/Mask_Brushes/Brush_Radial.json
Test/Art/Grunge/Grunge_Floor_Wear_01.json
Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_01.json
Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_02.json
Test/Art/Grunge/T_Grunge_Tiling_01a.json
Test/Art/Nisha_ShaderTest/AdvancedFresnelSegment/Textures/Blank_N.json
Test/Art/Primitives/SM_Shape_Cube.json
Test/Art/Primitives/SM_Shape_Cube_1M.json
Test/Art/Primitives/SM_Shape_Cylinder.json
Test/Art/Primitives/SM_Shape_NarrowCapsule.json
Test/Art/Primitives/SM_Shape_Plane.json
Test/Art/Primitives/SM_Shape_Sphere.json
Test/FieldNodes/FS_BaseField_EDITORCOPY.json
Test/FieldNodes/FS_RadialField_EDITORCOPY.json
Test/LevelKits/Graybox/BP_BlockingSpike_3x12m.json
Test/LevelKits/Graybox/BP_BlockingSpike_3x6m.json
Test/LevelKits/Graybox/BP_GB_DoorSolo.json
Test/LevelKits/Graybox/BP_GB_Window_6x5.json
Test/LevelKits/Graybox/BP_LineMesh_Ceiling_DrywallBeam.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Concrete.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Granite.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Wood.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m_Int_4m.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_8m.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_4m.json
Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_6m.json
Test/LevelKits/Graybox/GB_ArchTunnel_6x5x3m.json
Test/LevelKits/Graybox/GB_ArchTunnel_6x5x6m.json
Test/LevelKits/Graybox/GB_ArchTunner_6x8x6m.json
Test/LevelKits/Graybox/GB_Arch_4x5.json
Test/LevelKits/Graybox/GB_Ceiling_2x2.json
Test/LevelKits/Graybox/GB_Cube_1m.json
Test/LevelKits/Graybox/GB_Cube_2m.json
Test/LevelKits/Graybox/GB_Cube_3m.json
Test/LevelKits/Graybox/GB_Cube_6m.json
Test/LevelKits/Graybox/GB_Door_3x5.json
Test/LevelKits/Graybox/GB_FenceA.json
Test/LevelKits/Graybox/GB_Floor_2x2.json
Test/LevelKits/Graybox/GB_Floor_3x2.json
Test/LevelKits/Graybox/GB_Floor_3x3.json
Test/LevelKits/Graybox/GB_Floor_4x4.json
Test/LevelKits/Graybox/GB_Floor_6x6.json
Test/LevelKits/Graybox/GB_GateB.json
Test/LevelKits/Graybox/GB_Pillar_5m_NoCover.json
Test/LevelKits/Graybox/GB_RailingA_1m.json
Test/LevelKits/Graybox/GB_RailingA_Corner.json
Test/LevelKits/Graybox/GB_RoofShedB_EndL.json
Test/LevelKits/Graybox/GB_RoofShedB_Mid_3m.json
Test/LevelKits/Graybox/GB_Stairs3x3m.json
Test/LevelKits/Graybox/GB_Wall_3x5.json
Test/LevelKits/Graybox/GB_Wall_3x6x3m.json
Test/LevelKits/Graybox/GB_Wall_6X8.json
Test/LevelKits/Graybox/GB_WindowB.json
Test/LevelKits/Graybox/GB_WindowE.json
Test/LevelKits/Graybox/GB_WindowStaticC.json
Test/LevelKits/Graybox/GB_WindowStaticE.json
Test/LevelKits/Graybox/GB_Window_3x5.json
Test/LevelKits/Graybox/GB_Window_6x5.json
Test/LevelKits/Graybox/Graveyard/GB_GraveC.json
Test/LevelKits/Graybox/Graveyard/GB_GraveF.json
Test/LevelKits/Graybox/SM_Ceiling_DrywallBeam.json
Test/LevelKits/Mansion/curtain_001_curtain_001.json
```
