# Lane A — Static Completeness Census (Cycle 3)

Branch `cycle3` @ `9e90991a7e6bb31a320c336d4454e4256c1445a3`. Static lane only:
no game launch, no Godot, no Ghidra queries (Lane D owns the Ghidra budget;
candidates listed in §5, none run). Mount read-only; all exports under
`/tmp/opencode/huntA/` (referenced, not committed). Verbatim numbers only;
`UNVERIFIED` where a class could not be fully enumerated or where substring
evidence cannot prove semantic consumption.

**Verdict (one line):** every AssetRegistry package in the shipped Steam
build is inventoried below as EXTRACTED-VERIFIED (JSON on disk), with the
107-package missing set named exactly (§2), media assets recovered via the
`.mp4` side-channel (§3.4), and the residual gaps classified as
unparsed-by-class-name (86 classes / 3,439 packages, §3.2) or
parsed-but-unconsumed-by-class-name (17 classes / 1,694 packages, §3.3) —
both `UNVERIFIED` semantically because generic path-driven producers and
renamed output keys defeat substring accounting. No gameplay class is
PROVEN-ABSENT: there is no inventory class with `total=0`, and the two
`dumped=0` classes (`FileMediaSource`, `MediaTexture`) exist in the pak
(`total=14`, `total=2`) with their payloads present as loose `.mp4` files.

## 1. Package inventory (live, this run)

Steam install: `~/.steam/steam/steamapps/common/Thick As Thieves/TAT/Content/Paks/`
containing exactly 5 files (no sibling pak chunks mounted or present):

| File | Size | SHA-256 (verbatim, this run) |
|---|---|---|
| `global.ucas` | 3.1M | `109bf93a35482ce42e061c96f67119e9d92995d9c12686bb26aad54c5f25bbe0` |
| `global.utoc` | 806B | `ad50e13c0a9b4bc66fc1b5a1909a7868e453779da1722afa50ba6f00466950f9` |
| `pakchunk0-Windows.pak` | 172.7M | `80359812dbfd6b4532010f7ecc56ee4efeb26f3672eae5c764b442f098b93382` |
| `pakchunk0-Windows.ucas` | 2653.9M | `a4e4f7f78dc18eb43a5fe7a75f67f8c5e1abbae4acf4acddfed5d917ebfef931` |
| `pakchunk0-Windows.utoc` | 3.4M | `b23eb452038bafc012a4bc9cf2d5d5330f6c144864c7ec0b050681a69f2d4f74` |

Tools (in-tree, prebuilt): `tat-extract` (`tools/tat-extract/bin/Debug/net10.0/`,
.NET 10 at `/usr/lib64/dotnet`, dotnet 10.0.115) and `TatDump`
(`tools/re/tat_dump/bin/Debug/net10.0/TatDump`), usmap
`tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap`
(2,600,600 bytes, sha256 `52a50d957c48ea1dc38216ecda2b1d5e41378195c0f5bd0fd59e5bc41277f72a`).
Oodle pinned: `liboodle-data-shared.so sha256=f21d70299bbe873f63e8aef778b30f4dee6dec1fc09140c185caf1f8d153f771`.

Commands run (verbatim output quoted in §6):

```bash
dotnet tools/tat-extract/bin/Debug/net10.0/tat-extract.dll list \
  --game "$HOME/.steam/steam/steamapps/common/Thick As Thieves" \
  --out /tmp/opencode/huntA/fresh_list --usmap tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap
# -> mounted 22005 files ; == list ; 22005 entries

dotnet tools/tat-extract/bin/Debug/net10.0/tat-extract.dll census \
  --game ... --out /tmp/opencode/huntA/census_fresh --usmap ...   # json/ symlinked read-only from baseline
# -> mounted 22005 files ; == census ; census: total=12560 dumped=12453 missing=107 classes=132
```

`mounted 22005 files` matches `extracted/filelist.txt` (22,005 lines) and
the fresh `filelist.txt` is **byte-identical** to the baseline
(`diff -q` → identical; see §6). The census reads `TAT/AssetRegistry.bin`
from the live mount (`tools/tat-extract/Exporter.cs:1483-1602`) — this is a
full enumeration, not a sample: all 12,560 registered packages grouped by
AssetClass into 132 classes.

VFS composition (fresh list, `/tmp/opencode/huntA/vfs_summary.txt`):

- Total files in mount: **22,005** = `TAT/Content` 16,712 + `Engine` 5,214 +
  `TAT/Config` 33 + plugin content (`OSECore` 6, `UltraDynamicSky` 5,
  `Wwise` 5) + `.uplugin`/misc 30.
- By extension: `uasset` 13,055, `ubulk` 4,232, `res` 3,438, `png` 421,
  `svg` 283, `uplugin` 193, `umap` 107, `ini` 105, `ufont` 71, `locres` 43,
  `ttf` 15, `brk` 12, `locmeta` 6, `dict` 5, `icu` 4, `nrm` 3, `tps` 3,
  `bin` 2, `udic` 2, `ushaderbytecode` 2, `cfu` 1, `upluginmanifest` 1,
  `uproject` 1.
- `/Game` packages (`.uasset`+`.umap`) by top dir: `Art` 6,763, `Audio`
  1,559, `MaterialLibrary` 1,228, `Gameplay` 1,193, `Maps` 625,
  `ThirdParty` 343, `UI` 327, `AI` 177, `Test` 64, `StringTables` 54,
  `Developers` 47, `Character` 43, `Core` 31, `Missions` 30, `Movies` 20,
  `Editor` 14, `ClothSimulation` 7, `Graphics` 7, `VFX` 7, `Destructibles`
  4, `WwiseAudio` 2, `Camera` 1, `Matchmaking` 1.
- Non-package `TAT/Content` payloads: `ubulk` 4,088, `ufont` 64, `locres` 8
  (the 8 game locales: `en, de-DE, es-ES, fr-FR, ja-JP, pt-BR, zh-Hans,
  zh-Hant`), `udic` 2, `ushaderbytecode` 2, `locmeta` 1. Loose media:
  15 `.mp4` under `TAT/Content/Movies/` on disk (see §3.4); **0** `.mp4`/
  `.wem`/`.bnk` entries inside the pak VFS itself (`grep -c` → 0).
- Mounts in AssetRegistry: `/Game` 12,547, `/OSECore` 6, `/UltraDynamicSky`
  5, `/Wwise` 2 = 12,560 total.

## 2. Per-class coverage (AssetRegistry total vs extracted JSON)

Source: `extracted/census.json` (`schema: tat2.census/1`), re-derived live
this run — **identical** (`classes equal? True`, `missing equal? True`).
Floors in `tools/check_census.py` (dumps ≥ 12,451, missing_non_test ≤ 47,
unparsed classes ≤ 93) pass: `check_census: dumps=12545 OK`.

Totals: `total_packages=12560`, `dumped_packages=12453`, `missing=107`
(45 non-Test, 62 Test). On-disk JSON count is 12,545 = 12,453 dumped
packages + 92 `Engine/Content/EngineMaterials/*` dumps outside the
AssetRegistry mounts (`Widget3DPassThrough*`, `WorldGridMaterial`, …).

Grouped gameplay classes (counts per class; full 132-class table in
Appendix A, raw at `/tmp/opencode/huntA/classes_table.md`):

| Group (classes) | Total | Dumped | Missing | % exported |
|---|---|---|---|---|
| DT — `DataTable` 60 + `CompositeDataTable` 4 | 64 | 64 | 0 | 100.00 |
| ST — `StateTree` 21 + `TATStateTreeTargetingConsiderations` 9 | 30 | 30 | 0 | 100.00 |
| BT — `BehaviorTree` 1 + `BlackboardData` 1 + `EnvQuery` 13 | 15 | 15 | 0 | 100.00 |
| BP — `Blueprint` | 1,446 | 1,428 | 18 | 98.76 |
| Curves — `CurveFloat` 15 + `CurveLinearColor` 2 + `CurveTable` 23 + `CurveLinearColorAtlas` 1 + `ResponseCurve` 2 | 43 | 42 | 1 | 97.67 |
| Anim — `AnimSequence` 782 + `AnimMontage` 213 + `AnimBlueprint` 50 + `BlendSpace` 8 + `BlendSpace1D` 5 + `AimOffsetBlendSpace` 1 + `Skeleton` 32 + `SkeletalMesh` 155 + `PhysicsAsset` 34 | 1,280 | 1,274 | 6 | 99.53 |
| Audio/Wwise — `AkAudioEvent` 1,297 + `AkSwitchValue` 87 + `AkRtpc` 16 + `AkInitBank` 1 + `AkAuxBus` 16 + `AkStateValue` 11 + `AkAcousticTexture` 8 + `WwiseAssetLibrary` 1 | 1,437 | 1,437 | 0 | 100.00 |
| Maps — `World` | 107 | 107 | 0 | 100.00 |
| Materials — `Material` 370 + `MaterialInstanceConstant` 1,245 + `MaterialFunction` 115 + `MaterialFunctionInstance` 40 + `MaterialFunctionMaterialLayerInstance` 249 + `MaterialFunctionMaterialLayer` 11 + `MaterialFunctionMaterialLayerBlend` 7 + `MaterialFunctionMaterialLayerBlendInstance` 8 + `MaterialParameterCollection` 8 + `PhysicalMaterial` 1 + `BP_TATPhysicalMaterial_C` 26 + `SubsurfaceProfile` 4 | 2,084 | 2,084 | 0 | 100.00 |
| Meshes — `StaticMesh` 2,016 + `SkeletalMesh` 155 (also in Anim) + `GeometryCollection` 22 + `FoliageType_InstancedStaticMesh` 40 + `LandscapeGrassType` 1 | 2,234* | 2,187* | 47* | 97.90 (*SkeletalMesh counted in both Anim and Mesh rows) |
| Localization — `StringTable` | 57 | 57 | 0 | 100.00 |
| Input — `InputAction` 65 + `InputMappingContext` 5 + `OSECharacterInputActionsAsset` 1 + `EnhancedAbilityInputActionsAsset` 1 | 72 | 72 | 0 | 100.00 |
| UI — `WidgetBlueprint` | 225 | 225 | 0 | 100.00 |
| Textures — `Texture2D` 2,287 + `Texture2DArray` 5 + `TextureCube` 5 + `TextureRenderTarget2D` 10 + `TextureRenderTargetCube` 1 + `PaperSprite` 289 + `Font` 15 + `FontFace` 64 + `RuntimeVirtualTexture` 5 | 2,681 | 2,661 | 20 | 99.25 |
| Niagara/VFX — `NiagaraSystem` 122 + `NiagaraEffectType` 13 + `NiagaraParameterCollection` 8 + `ParticleSystem` 1 | 144 | 144 | 0 | 100.00 |
| Ability — `GameplayAbilityBlueprint` 105 + `OSEGameplayAbilitySet` 39 + `OSEGameplayEffectSet` 11 | 155 | 155 | 0 | 100.00 |
| Media — `MediaPlayer` 3 + `MediaTexture` 2 + `FileMediaSource` 14 | 19 | 1 | 18 | 5.26 |
| `LevelSequence` | 3 | 3 | 0 | 100.00 |
| `UserDefinedStruct` 14 + `UserDefinedEnum` 22 | 36 | 36 | 0 | 100.00 |
| `SmartObjectDefinition` | 10 | 10 | 0 | 100.00 |
| Remaining 54 single-purpose classes (`TAT*`/`OSE*` DataAssets, camera configs, clue/quest assets, voice-over sets, utility AI, …) | 560 | 560 | 0 | 100.00 |

Parsed/consumed fractions per group (class-name substring; §3.2–3.3 caveats
apply — generic sweeps and renamed outputs make these lower bounds,
`UNVERIFIED` semantically): DT 2/2 parsed, 1/2 consumed; ST 1/2, 1/2;
BT 0/3, 0/3; BP 1/1, 1/1; Curves 4/5, 2/5; Anim 4/9, 5/9; Audio 5/8, 4/8;
World 1/1, 1/1; Materials 4/12, 4/12; Meshes (excl. SkeletalMesh) 2/4, 2/4;
StringTable 1/1, 1/1; Input 2/4, 1/4; Widget 1/1, 0/1; Textures 3/9, 5/9;
Niagara 1/4, 1/4; Ability 0/3, 0/3; Media 0/3, 1/3 (substring collision,
§3.4). Package-weighted: 44 parsed classes = 9,014 dumped (72.38%),
33 consumed-named classes = 9,626 dumped (77.30%), 27 both = 7,320 (58.78%).

The 107 missing packages, exactly (45 non-Test; full list Appendix B,
raw `/tmp/opencode/huntA/missing_table.md`): 18 `Blueprint`
(`BP_CameraModifier_VelocityFOV`, `BP_PhysicalCloth`, `BP_PerfTest_Camera`,
15 Test/graybox), 44 `StaticMesh` (42 Test graybox/primitives +
`/Game/VFX/Meshes/SM_thick`, `/Game/VFX/Meshes/SM_thin`), 20 `Texture2D`
(5 Test grunge/shader-test, 12 Editor icons, 3 UltraDynamicSky brushes),
3 `Skeleton` + 3 `SkeletalMesh` (cloth tarps `SK_TarpA/B/C`,
`SKM_TarpA/B/C`), 1 `CurveFloat` (`/Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus`),
14 `FileMediaSource` + 2 `MediaTexture` + 2 of 3 `MediaPlayer` (Movies —
see §3.4). **Gameplay-relevant missing (non-Test, non-Editor):**
`BP_CameraModifier_VelocityFOV` (camera FOV — gameplay-adjacent),
`BP_PhysicalCloth` + tarp skeleton/meshes (cloth sim), `SM_thick`/`SM_thin`
(VFX meshes), `C_Ranking_EscapeOrderBonus` (matchmaking curve), plus the
Movies set. All other missing are Test graybox, Editor icons, or weather
brush textures. Why these fail to dump is `UNVERIFIED` from the census
alone (the Exporter records them missing without a per-package error in
`census.json`); TatDump spot-checks in §6 exported 24/24 sampled assets
including the neighboring `M_IntroCinematic`, so the pak is readable.

Side corpora on disk (gitignored, counted this run): `extracted/json`
**12,545** `.json`; `extracted/assets` **11,333** files (`.png` 2,550,
`.json` 2,069, `.glb` 2,065, `.import` 4,630 sidecars, `.hdr` 18);
`extracted/audio` **5,019** (`.wav` 5,018 + 1 `.ubulk` — the 676 MB
`WwiseSharedAssetLibrary.ubulk`); `extracted/anims` **995** `.usda`;
`extracted/raw` **141** (`ufont` 64, `ini` 37, `uplugin` 26, `locres` 8,
`udic` 2, `uproject` 1, `bin` 1, …); `extracted/audio-meta/` present
(Events/States/Switches/Textures/Reverb banks). `_manifest.json`
(2026-11-24) claims `manifest_entries: 12704, resolved: 12703, coverage:
1.0` with stage counts `json: 12541` — 4 fewer than today's 12,545 on-disk
count; the delta is `UNVERIFIED` (manifest predates the current tree;
`content` block therein: levels 107, tables 144, materials 1,629 entries,
devices 4,118, anims 995/995, audio clips 5,018, loc 8/8, videos 15/15,
scene variants 222, niagara 3,695 — all consistent with live counts
except the json stage count).

## 3. Cross-check: exported → parsed → consumed

### 3.1 Producers (`tools/parse_*.py`)

**30** producers (brief said 31; `ls tools/parse_*.py | wc -l` → `30`),
all wired in `Makefile:132-140` `NORMALIZERS` (`make normalize` fails on
any error, `:142-143`). Three further non-`parse_` producers feed the same
outputs: `extract_audio`, `convert_wwise`, `convert_videos` (Makefile).
Full per-producer input→output map (leaf-verified, file:line) is in the
Lane-A leaf report summarized in Appendix C; headline bindings:

- Generic sweeps: `parse_tables.py` (every `extracted/json/**/*.json` →
  `tables/**` 160 files, `levels/**/*.tatlevel.json` 108, `scene_variants.json`),
  `parse_collision.py` (every json → `mesh_collision.json`),
  `parse_materials.py` (every json + assets → `materials.json`,
  `mesh_materials*.json`), `parse_curves.py` (every json → `tables/<pkg>/`,
  `curves.json`).
- Targeted: `parse_gameplay.py` (`BP_Player_Base`, `BP_Guard_Base`, DT tuning
  → `gameplay/{character_movement,detection,downed,fall_damage,guard_ai,health_blocks,player_tools}.json`),
  `parse_hearing.py` (`DT_HearingStimProperties`, `DA_LoudnessModifiers`,
  `DT_StimProperties`, perception configs → `hearing.json`, `perception.json`),
  `parse_state_tree.py` (all `AI/StateTrees/**` → `guard_behavior.json`),
  `parse_input.py` (`Gameplay/Input/**`: 5 IMC, 65 IA, curves →
  `input_actions.json`), `parse_wwise.py` + `parse_audio_control.py`
  (`WwiseSharedAssetLibrary`, audio-meta Events → `audio_wwise.json`,
  `audio_control.json`), `parse_locres.py` (8 `.locres` → `localization/*.csv`
  25 files), `parse_umg.py` (`UI/**/BPUI_*.json` → `ui/layouts/**`),
  `parse_weather.py` (16 presets → `weather/*.json`), `parse_vfx.py`
  (`NS_*.json` → `vfx/systems.json`), `parse_nav.py` (`extracted/nav/*` →
  `nav/*.nav.bin` 7 files), `parse_anim_meta.py` (`AN_*/AM_*` → `anims_meta.json`;
  995 anims), `parse_clues/quests/contracts/loot/spawners/containers/devices/
  interactables/unlocks/settings/project_ini/cubemap/niagara_overrides/
  stealthball_array` → their `gameplay/*` / `ui/*` / `ibl/*` / `vfx/*` outputs.

Generated corpus: `game/data/generated` **589** files (root 15, `gameplay`
23, `levels` 108, `tables` 160, `localization` 25, `ui` 227, `weather` 17,
`nav` 7, `ibl` 1, `vfx` 3, `parser_coverage` 3). Parser-coverage reports
exist for only 3 of 30 producers (`parse_curves.json` 4 entries/6 occ,
`parse_devices.json` 133 entries/3,418 occ, `parse_materials.json` 1,131
entries/40,321 occ) — the other 27 producers have **no coverage report**,
so their ignored-parameter surface is `UNVERIFIED` by that instrument.
Ledger `tools/parser_ignored_params.json` tracks 5 keys incl.
`unparsed_ue_systems` (8 systems: gameplay_abilities, gameplay_effects,
anim_montage, materials, …); `parse_devices` reviewed 149 vs 133 current
entries — discrepancy `UNVERIFIED`.

CXXHeaderDump: `tools/ue4ss/output/CXXHeaderDump/` holds **1,050** `.hpp`
flat files (brief claim verified). Filename census: `DT_*` 0, `ST_*` 1
(`ST_InputKeysToGlyphs`), `BT_*` 0, `BP_*` 119, `*Input*` 19, Ak/Wwise 17,
StateTree/OSE/TAT-module 44. Headers declare native class shapes only —
they contain no DT/ST/BT instance data, so header presence proves the
*type* exists, never the authored values. usmap type count inside the
2.5 MB `.usmap`: `UNVERIFIED` (not decoded this lane).

### 3.2 Exported-but-unparsed (by class-name substring)

Method: exact class-name substring in concatenated `tools/parse_*.py`
(30 files) vs `extracted/census.json` classes. **86 classes** with
`dumped>0` have zero substring hits, covering **3,439 dumped packages**
(27.62% of 12,453; 3,464 total incl. missing). This is a **lower bound —
`UNVERIFIED` semantically**: generic producers (`parse_tables`,
`parse_collision`, `parse_materials`) sweep every JSON by path glob
without naming classes, so e.g. `Texture2D` (2,267 dumped),
`MaterialFunction*` (430), `Skeleton` (29) are certainly ingested by the
Exporter/materials pipeline even though no producer names them.

Worst gameplay-relevant examples (exact paths, all dumped=total unless noted):

- `GameplayAbilityBlueprint` 105/105 — e.g. `extracted/json/Gameplay/Abilities/**`
  (no producer names the class; `parse_gameplay` reads DT tuning tables, and
  the ledger lists `gameplay_abilities` under `unparsed_ue_systems`).
  `OSEGameplayAbilitySet` 39/39, `OSEGameplayEffectSet` 11/11 likewise.
- `Texture2D` 2,267/2,287 — handled by Exporter textures stage
  (`extracted/assets/**/*.png` 2,550) + `parse_materials` png sweep, not by
  any class-naming producer.
- `AnimBlueprint` 50/50, `BlendSpace` 8/8, `BlendSpace1D` 5/5,
  `AimOffsetBlendSpace` 1/1, `Skeleton` 29/32 — anims-meta producer covers
  `AnimSequence`/`AnimMontage` exports only (995 `.usda`); blend graphs and
  skeletons rely on the `.glb`/collision sweeps.
- `BehaviorTree` 1/1 (`extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json`),
  `BlackboardData` 1/1, `EnvQuery` 13/13 — no producer; the port's AI is the
  hand FSM + StateTree shadow (`parse_state_tree` covers `StateTree` 21/21).
- `TATAlertnessSettingsAsset` 1/1 (`AI/Alertness/DA_AlertnessSettings.json`),
  `TATEscalationDataAsset` 4/4, `TATStateTreeTargetingConsiderations` 9/9,
  `OSEAISenseSharedConfigData` 2/2 — AI tuning DataAssets with no named
  producer (consumed, if at all, via `parse_gameplay` DT paths — `UNVERIFIED`).
- `MaterialFunction` 115/115 + instances/layers 348, `MaterialParameterCollection`
  8/8, `SubsurfaceProfile` 4/4, `RuntimeVirtualTexture` 5/5,
  `TextureRenderTarget2D` 10/10, `FontFace` 64/64 — material-graph internals;
  `parse_materials` flattens instances but names no function-layer class.
- `MediaPlayer` 1/3 (the one dumped: `M_IntroCinematic` material, not a
  player) — see §3.4.
- Small `TAT*` config singletons (1/1 each, no producer): `TATCameraBobConfig`,
  `TATCameraDipConfig`, `TATLocationLagConfig`, `TATPITCHOffsetConfig`
  (filed as `TATPitchOffsetConfig`), `TATRotationLagConfig`,
  `TATCharactersMetadata`, `TATSignificanceBasedTickConfig`,
  `TATPlayerGlobalMaterialParameterConfig`, `TATUIColorsData`,
  `TATSpawnDataAsset` 4/4 (partially swept by `parse_spawners` bucket globs —
  `UNVERIFIED`), `TATSceneAsset` 51/51 + `TATSceneSetAsset` 8/8 (scene-variant
  pipeline sweeps by path — `UNVERIFIED`), `TATTutorialScript` 7/7,
  `OSEVoiceOver*` 110 total, `OSELedgeAnimSet`/`OSEMantleAnimSet` anim sets 11.

### 3.3 Parsed-but-unconsumed (by class-name substring)

**17 classes** are named in a producer, have `dumped>0`, and never appear
as a substring in `game/src/**/*.gd` (137 files), covering **1,694 dumped
packages** (13.60%): `AkAuxBus`, `CompositeDataTable`, `CurveLinearColor`,
`InputMappingContext`, `MaterialInstanceConstant` (1,245 — the largest;
output lands in `materials.json`/`mesh_materials.json` under renamed keys,
so semantic consumption is `UNVERIFIED` but near-certain via the loader DB),
`NiagaraSystem` (122; lands in `vfx/systems.json`), `ResponseCurve`,
`SmartObjectDefinition`, `TATAIStatesSpeedMapping`,
`TATClueSet` (43), `TATCompoundClueSet`, `TATDetectionSettingsAsset` (3),
`TATHearingStimLoudnessModifiers`, `TATQuestGraphModule` (9),
`TATReadableClueVisuals` (3), `TATUnlockableContentDataAsset`,
`WidgetBlueprint` (225; lands in `ui/layouts/**` via `parse_umg`).

Conversely only **33 classes** appear as substrings anywhere in `game/src`
(9,626 dumped packages, 77.30%), and most of those hits are comments or
Godot-native type collisions (`Material` 625 lines = Godot `Material`,
`Texture2D` 160 lines = Godot `Texture2D`, `Skeleton` → `Skeleton3D`,
`World` → `World3D`, `AkAudioEvent`/`AkRtpc`/`AnimSequence`/`CurveFloat`/
`PaperSprite` hits are 100% comment lines). Real loader-code hits are
narrow: `DataTable`/`CurveTable`/`StringTable` kind dispatch
(`game_data.gd:336-337,719`), `StateTree` shadow interpreter (21
non-comment lines), `TATQuestGraph` node dispatch (`game_data.gd:1674,1676`).
Substring accounting therefore **overstates** consumption for collided
names and **understates** it for renamed outputs; both directions are
`UNVERIFIED` without per-file data-flow tracing (out of static scope).

Exporter-stage coverage (class named in `tools/tat-extract/Exporter.cs`):
**14 classes**, 6,492 dumped packages (52.13%) — `Blueprint`, `DataTable`,
`StateTree`, `Material`, `Texture2D`(+`Texture2DArray`), `SkeletalMesh`,
`StaticMesh`, `LevelSequence`, `World` (substring of `WorldGridMaterial` —
`UNVERIFIED`), `GeometryCollection`, `TextureCube`, `CurveTable`,
`StringTable`. The remaining 118 classes reach disk via the generic `json`
command sweep (every package → property dump), which is why dumped=12,453
far exceeds named-stage coverage.

### 3.4 Media side-channel (the `dumped=0` classes)

`FileMediaSource` (14) and `MediaTexture` (2) have `dumped=0` in the JSON
census because the `json` command dumps packages, and these `.uasset`
stubs (353–463 B each) reference external files. The payloads are loose
`.mp4` files in the Steam install at
`TAT/Content/Movies/` (`IntroCinematic/IntroCutscene_animatic_v2.mp4`,
`Tutorial/FTUE/*.mp4` ×13, `SplashScreen.mp4` — 15 files, matching
`game/data/generated/videos.json` 15/15 entries and 15 `.ogv` under
`game/assets/ue/videos/`). Classification: **EXTRACTED-VERIFIED via media
side-channel** (converted, durations recorded in `videos.json`), not
PROVEN-ABSENT and not a gap. The 2 undumped `MediaPlayer` packages
(`IntroCinematicMediaPlayer`, `FTUE_Infographic_Mediaplayer` and their
`_Video` textures) are likewise stubs whose media is the same `.mp4` set;
the dumped `MediaPlayer` (1/3) is `M_IntroCinematic` (8,522 B `.uasset`,
material — gameplay-irrelevant).

## 4. Freshness proof (re-export vs current Steam paks)

Sample: **24 assets** across DT, ST, BP, BT, DataAsset, Curve, Input,
StaticMesh, Texture2D, MaterialInstance, WidgetBlueprint, AkAudio, World-
adjacent media (`/tmp/opencode/huntA/sample_assets.txt`), exported
headless with TatDump (`timeout 600`, the `tools/re/offline_dump/laneA/batch_export.sh`
pattern, against the live pak + in-tree usmap). Result: **24/24 OK**, 0
FAIL (verbatim log §6): `mounted 22005 files`, exports per asset
1 (DTs/curves) … 150 (`BP_Player_Base`), 123 (`BP_SecurityTurret`), 72
(`BP_MagicAlarm`), 37 (`ST_Guard`, `BPUI_MainMenuButton`).

Byte/semantic compare vs `extracted/json` baseline:

- **20/24 byte-identical** (same byte count and `==` parsed JSON), incl.
  `DT_HearingStimProperties` (33,027 B), `DT_LootInfo_Major` (57,261 B),
  `ST_Guard` (1,066,377 B), `ST_Civilian` (578,723 B), both loot/input/
  curve/mesh/texture/material-instance samples, `BT_WaitInfinite`,
  `InitBank`, `WwiseSharedAssetLibrary` (71,664,016 B), `M_IntroCinematic`.
- **4/24 differ only by `ScriptBytecode` presence**: `BP_Player_Base`
  (baseline 365,818 B vs fresh 1,536,778 B), `BP_SecurityTurret`
  (222,925 vs 757,732), `BP_MagicAlarm` (135,636 vs 542,344),
  `BPUI_MainMenuButton` (78,016 vs 138,971). First differing export in each
  is a function whose fresh dump adds a `ScriptBytecode` key the baseline
  lacks (`_BPOnIsCharacterReadyChanged`, `_GetEyesViewpointComponent` ×2,
  `AnimateHighlight`); after stripping `ScriptBytecode` keys recursively
  all four are **exactly equal** (`equal_after_strip_script= True` ×4).
  Cause: TatDump sets `ReadScriptData=true` (`Program.cs:29`); the baseline
  `json` sweep ran without `--read-script-data` (`Program.cs:343` in
  tat-extract). This is a tooling-flag delta, **not content drift**.
- Census-level freshness: fresh `census.json` vs baseline — `classes
  equal? True`, `missing equal? True`, mounts identical; fresh
  `filelist.txt` (22,005 lines) byte-identical to baseline. Pak SHA-256s
  in §1 pin the exact build re-exported.

**Freshness verdict: CURRENT.** The Steam build on disk is the build the
baseline was extracted from; no asset in the 24-sample (incl. the largest
BP graphs and the 71 MB Wwise library) shows content drift. The only
delta class is opt-in ScriptBytecode, which Lane B/C live dumps and any
re-extraction with `--read-script-data` would reproduce identically.

## 5. STILL_UNVERIFIED reconciliation

Method: verdict-cell regex over `docs/re_validation/cycle2_01…09_*.md`
(`S` = split-leg: verdict cell contains STILL_UNVERIFIED but the primary
verdict is otherwise). Lead recount note: raw token grep finds 104
`STILL_UNVERIFIED` occurrences across the cycle-2 files (incl. prose,
histograms and proof cells); the verdict-row census below is the unit of
truth. Proof-cell-only SU legs (verdict MC/INV, SU in the UE-proof cell —
**excluded** from the 53): 01×15 (`001,003,030,032,069,100,139,164,170,175,186,223,232,240,247`),
02-04 sub-leg, 04-23, 05-14/16/19/20/30/31, 06-22 sub-leg.

| File | Primary SU | + split SU | Total verdict-SU |
|---|---:|---:|---:|
| `cycle2_01_parsers.md` | 13 | 0 | 13 |
| `cycle2_02_ui_hud.md` | 7 | 0 | 7 |
| `cycle2_03_den.md` | 9 | 1 | 10 |
| `cycle2_04_world_lighting.md` | 4 | 2 | 6 |
| `cycle2_05_player_gadgets.md` | 2 | 0 | 2 |
| `cycle2_06_ai_devices.md` | 2 | 1 | 3 |
| `cycle2_07_interactables_loot.md` | 3 | 2 | 5 |
| `cycle2_08_gates_ci.md` | 0 | 2 | 2 |
| `cycle2_09_merge_validate.md` | 5 | 0 | 5 |
| **Total** | **45** | **8** | **53** |

Static classification of the 53 verdict-SU rows (primary class; split legs
in brackets): **(a) DATA-EXISTS-STATIC 7** [6 primary-only] · **(b)
NATIVE-BODY 16** [13] · **(c) LIVE-DUMP 1** [1] · **(d) PERMANENT 2** [2] ·
**(e) DOC/CODE-ONLY 27** [23]. "DATA exists statically" below means the
named asset's JSON dump is on disk (`extracted/json/…` existence-checked);
it does **not** mean the ticket's semantic question is answered — most
(a)-class rows still need the value read out of the dump (static parse),
which is Lane-A/B work, not a new dump.

Every verdict-SU row (ID · class · subject · assets named; ✓ = dump found):

- **01_parsers (13P):** `C2-01-123`(d)[b-law] occlusion_gain_db +6.02dB sign
  unproven — `AkAudio.hpp`/`AkAudio_enums.hpp` (CXX headers, no JSON) ·
  `143`(e) unknown/tapered→tetra reachability — none · `166`(e) corrupt map
  JSON skip portals? — none · `167`(e) rotation-unchecked authored flag? —
  none · `168`(e) weather_join_problems exits 0? — none · `169`(e)
  cross-check exits 0/checker absent? — none · `173`(e) payload_absent
  exits 0? — none · `174`(e) AUTHORED_SIZE=256 vs manifest? — none ·
  `176`(e)[c] loudness single-source/latch? — none · `177`(e) unknown
  ground→Stone×1.5? — none · `178`(e) light_probe silent hand-copied
  fallback? — curve (unnamed) · `179`(e) `_load_json` null conflation? —
  none · `250`(e) tat-extract→producer→consumer map untraced — none
  (this census §3 is the static answer to `250`'s enumeration leg).
- **02_ui_hud (7P):** `C2-02-44`(b) wardrobe press slot/candidate sig-hint —
  BPUI (generic) · `45`(b)[a✓] thief/outfit BP gating undecoded —
  `BPUI_CharacterSwitcher`✓ · `48`(b) wardrobe reset, no `reset_defaults` —
  BPUI inventory · `59`(e) settings defaults vsync/res/fps — ini absent,
  KF026/27 frames · `62`(c)[a✓] prep hidden-header BoxContainer charge,
  test not run — `BPUI_MissionLobby`✓ · `63`(e)[b via 05] dash 0-stamina
  not re-checked — none · `64`(e) DESIGN-CALL placeholder unfilled —
  `CR457_MINOR_TRIAGE.md`.
- **03_den (9P+1S):** `C2-03-03S`(b)[a✓] Quit bare `quit()`, no WM_CLOSE
  settle — `BP_Player_Base`✓, `TAT.hpp` handles · `12`(b) negative payout
  floored silently — `TAT.hpp MoneyTaken` · `13`(b) payout unbounded
  above — `TAT.hpp int32` · `17`(b)[a-miss] kept-ratio 1.0/0.0 capture leg —
  extracted searched, **missing** · `19`(e)[a-abs] spawn offsets/radii zero
  cite — CDO none found · `23`(a)[TERM] deco 3-cycle EXPANSION —
  `BP_ThievesDenLootDecoMgr`✓ CDO-empty · `27`(a) FADE_OUT=2.0, out not
  extracted — `BP_CandelabraTableA`✓, `BP_ToggleableLight_Spot`✓ ·
  `36`(a) safe_room 5×HALF_EXTENTS row-match — `Guildhall_PeripheryA`✓ ·
  `42`(b) den selection no `active_map_id` sync — `TAT.hpp ThievesDenMgr` ·
  `49`(b)[a✓] clock precedence/480s fallback — `QG_Guildhall_LootTheRoom`✓,
  `QG_OldManor_LootTheRoom`✓, `QG_Guildhall`✓.
- **04_world_lighting (4P+2S):** `C2-04-9S`(e)[a✓] VE(a/b)/SU(c) CR-M7c code
  not located — `C_Sky_Gradient`✓ · `16`(e)[a✓] `escape_markers` array vs
  group — `BP_EscapePoint`✓ · `27`(e)[KF?] Niagara 1.6/GI 0.10/spot 0.75
  uncited — none · `28S`(e)[a✓] moon 0.18 uncited (pin 0.1 VE) —
  `BeautifulCorner_Startscreen_Lighting`✓ · `32`(e) GitHub #10
  offline-undecidable — none · `33`(d) glyph Enter winner not captured —
  PERMANENT, `GetKeyTextForInputAction@0x144808040`.
- **05_player_gadgets (2P):** `C2-05-02`(b)[a✓] fairy percent-vs-weight
  native roll — `BP_PickpocketFairy_FollowActor`✓, `GA_Pickpocket_AcquireTarget`✓ ·
  `33`(e)[c-measure] COYOTE/JUMP_BUFFER 0.10 grep=0 — none.
- **06_ai_devices (2P+1S):** `C2-06-3S`(a-abs) GuardDowned lifecycle absent,
  `release_body_event` 0 prod callers — `DT_StimProperties`✓,
  `DT_ReactionEvents`✓ (no row) · `4`(e)[a-abs] #39 retention lacks
  PORT_DECISION literal — same DTs · `5`(e) #39 test pins lack literal
  (3 files) — none.
- **07_interactables_loot (3P+2S):** `C2-07-14`(e)[a-unnamed] HOLD LOCK
  relock=band floor — `TAT.hpp _lockConfig` · `16`(b) swing easing
  TRANS_SINE vs native — `appendix_native_door.md` · `20S`(b)[a✓] L51 data
  VE / native quest charge SU — `DT_LootInfo_Quest`✓ · `26S`(b) stash
  one-use, reuse count unproven — `BP_LootStashInteractable`✓ (G-B4) ·
  `37`(b)[a✓,KF] ladder visual-only, climb unproven — `BP_LadderTruckA`✓.
- **08_gates_ci (0P+2S):** `C2-08-4S`(e) routed 373→347 cause SU (lowering
  VE) — `gate_ratchet.json@a5d87f64` · `9S`(e)[live-GH] CR457 #45 anchor SU
  (counts VE) — GraphQL PR457.
- **09_merge_validate (5P):** `C2-09-03`(b)[a✓] MainMenu quit vs TitleScreen
  flow? — `BPUI_TitleScreen`✓, `BPUI_MainMenu`✓ · `10`(a)[TERM] deco
  pedestal TERMINAL — `BP_ThievesDenLootDecoMgr`✓ · `11`(a)[TERM] den_hub
  pedestals same — DecoMgr✓ · `16`(a-abs) personal_quest start trigger
  absent — `BP_PersonalQuest`✗ **MISSING** (see below) · `56`(b)[a✓]
  shift-tap/hold EnhancedInput priority absent — `IMC_Character`✓.

Asset existence for (a)-class rows: **6 distinct assets FOUND / 1
MISSING** — found: `BP_ThievesDenLootDecoMgr` (`Gameplay/ThievesDen/`),
`BP_CandelabraTableA` (`Art/Environment/Lights/Table/`),
`BP_ToggleableLight_Spot`, `Guildhall_PeripheryA` (`Maps/Guildhall/`),
`DT_StimProperties`/`DT_ReactionEvents` (`AI/Data/`), `DT_LootInfo_Quest`
(`Gameplay/Loot/Data/`), `BP_EscapePoint`
(`Gameplay/Interactables/EscapePoints/`), `C_Sky_Gradient`
(`Art/Environment/Weather/Skybox/`), `BP_LadderTruckA`
(`Art/Environment/Vehicles/Land/Interactable/`), `BPUI_TitleScreen`/
`BPUI_MainMenu` (`UI/Frontend/`), `IMC_Character`
(`Gameplay/Input/Character/`), `QG_*` (`Maps/{Guildhall,OldManor}/`),
`BP_PickpocketFairy_FollowActor`/`GA_Pickpocket_AcquireTarget`
(`Gameplay/Tools/PrimaryTools/Pickpocket/`), `BPUI_CharacterSwitcher`
(`UI/CharacterCustomization/`), `BPUI_MissionLobby` (`UI/MissionLobby/`),
`BP_Player_Base` (`Character/Player/`). **Missing:**
`BP_PersonalQuest` — no `extracted/json` file, and (verified this run) no
`BP_PersonalQuest*.uasset` in the live filelist either, and it is **not**
in the census missing-107 (`overlap = 0`); the authored chain present in
the pak is `CLS_Personal_Spider_01..04` (`Gameplay/Clues/ClueSets/Character/Spider/`)
plus `TATClueSet` 43/43. So `C2-09-16`'s start-trigger leg cannot be closed
by a BP dump — the BP it names does not exist in the shipped build
(PROVEN-ABSENT as a package; the personal-quest *content* exists as clue
sets). Broader probe: 36 asset names named across SU rows → 34 hits in
`extracted/json`; the other miss (`AkAudio`) is a CXX header, not a
package. Closing lane per class: (a) → static parse of the dump on disk
(Lane A/B); (b) → Ghidra native body (Lane D, §5 candidates below — note
`DoorProject.gpr` not yet located per INDEX/08) or live dump where the
body is a BP graph (TatDump `--read-script-data` bytecode, §4); (c) →
live measurement (Lanes B/C); (d) → permanent, recorded only; (e) → code/
doc/test work in the port, no UE data leg (except `C2-01-250`, whose
enumeration leg this census closes statically).

**PORT_DECISION_INVENTORY** (`docs/audit_post_rewrite/PORT_DECISION_INVENTORY.md`,
229 lines): **160 rows** across 43 files — PROVEN-FIXABLE 15, SCHEMA-ONLY
103 (40 with no RE ticket — provisional), QUESTIONABLE 38,
EXPANSION-JUSTIFIED? 4. Full per-row file:line/class/ticket table is at
source lines 68–227 (not repeated here; the 15 PF binds are listed at
source lines 27–45). Permanent legs, verbatim (recorded, not re-litigated):

- `cycle2_INDEX.md:45-48`: "## Permanent legs (unchanged, recorded) /
  StateTree tick body, anchorless natives, hearing-decay UE constants,
  UE glyph winner — all STILL_UNVERIFIED with exact census questions;"
- StateTree tick — `PORT_DECISION_INVENTORY.md:70` (`guard_ai.gd:5`):
  "StateTree tick body has no static body in binary (85-slot exhaustion);
  semantics observed live in capture, body permanently undecidable statically".
- Anchorless natives — `cycle2_INDEX.md:47` only; no dedicated inventory
  row (grep hits INDEX only).
- Hearing decay — `PORT_DECISION_INVENTORY.md:211` (`noise_bus.gd:40`):
  "in-range decay law in undumped native body — TERMINAL"; `:212`
  (`noise_bus.gd:47`): "No attenuation field in FTATHearingEventStimSettings
  (exhaustive search negative); decay leg open".
- Glyph winner — `cycle2_04_world_lighting.md:88` (`C2-04-33`):
  "**Permanent leg per INDEX — carried verbatim, not re-litigated**
  (no new dump sought this pass)"; `re_validation/INDEX.md:115` "Enter
  winner text not captured."
- Row-self-permanent (not in the permanent-4): `C2-01-123` "Permanent leg
  until UE5 dump proves law"; DecoMgr TERMINAL ×2 (`C2-03-23`, `C2-09-10/11`,
  CDO `UberGraphFrame` only — dump on disk, values unrecoverable statically).

**Ghidra candidates (listed only — NOT run this lane; Lane D owns the
≤2 budget; INDEX queue budget 3, used 0; `DoorProject.gpr` missing per
INDEX/08):** canonical INDEX/08 queue — **G1** quest-capacity
`DT_LootInfo_Quest/DefaultLootSlotSize` (07; SU `C2-07-20`) · **G2**
fairy/stash percent semantics (05/07; SU `C2-05-02`, `C2-07-26`) · **G3**
dash-seat secondary slot (05; cf. `C2-02-63`) · G4-backup hearing law
`ReportNoiseEventWithLoudness` (06; permanent-leg caution — do not spend
without owner re-approval). 07-file queue: G-A1 SD-02 secondary-pivot
`0x14504e230` · G-A2 SD-16 easing `0x142be182a/0x1421a12e5` (SU `C2-07-16`) ·
G-A3 SD-06 `70.0f` navlink · G-A4 SD-03/04 `_broken` xrefs · G-B1/B2 L51
charge/`SlotSize` (`C2-07-20`) · G-B3 loot-bag volume · G-B4 stash uses
(`C2-07-26`) · G-B5 kept-on-capture (`C2-07-22`) · G-C1 ladder climb
(`C2-07-37`) · G-C2 slime overlap · G-C3 bottle mass · G-C4 lantern 0.293 ·
G-D1 gramophone magnitude · G-D3 lockpick Lv5-6. 05-file naming collides
(G1=`GetRandomLootItem` for `C2-05-02`; G2=`AssignLoadoutEntryByLoadoutTag`
`C2-05-15`, non-SU) — Lane D to disambiguate. 03-file via 08 (no G#): SU
`C2-03-03` (disconnect bank), `C2-03-12` (UpdateMoney), `C2-03-17`
(loot-loss), `C2-03-49` (`_GetEndgameDurationSeconds`). SU rows whose
native leg has a *named binary anchor already in the dump* and are
therefore Ghidra-ready without new discovery: `C2-04-33` (permanent —
excluded), `C2-07-16` (easing addrs above), `C2-07-20` (SlotSize field —
but the DT row itself is dumped, so static parse first).

## 6. Verbatim evidence (this run)

```text
$ mounted 22005 files          # tat-extract list/census, both commands
== list
  22005 entries
[oodle] lib=liboodle-data-shared.so sha256=f21d70299bbe873f63e8aef778b30f4dee6dec1fc09140c185caf1f8d153f771
== census
census: total=12560 dumped=12453 missing=107 classes=132
$ diff -q /tmp/opencode/huntA/fresh_list/filelist.txt extracted/filelist.txt  # (no output = identical)
FILELIST_IDENTICAL
$ python3 tools/check_census.py
check_census: dumps=12545 OK
$ TatDump <soup: 24 assets>    # /tmp/opencode/huntA/fresh_sample.log
mounted 22005 files
OK TAT/Content/AI/Data/DT_HearingStimProperties exports=1 jsonBytes=33027
OK TAT/Content/AI/StateTrees/ST_Guard exports=37 jsonBytes=1066377
OK TAT/Content/Character/Player/BP_Player_Base exports=150 jsonBytes=1536778
OK TAT/Content/Gameplay/Traps/Turrets/BP_SecurityTurret exports=123 jsonBytes=757732
OK TAT/Content/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite exports=3 jsonBytes=2324
OK TAT/Content/Audio/WwiseSharedAssetLibrary exports=1 jsonBytes=71664016
... (24/24 OK, 0 FAIL; full log /tmp/opencode/huntA/fresh_sample.log)
semantic identical 20 / 24 ; byte identical 20 / 24
Character/Player/BP_Player_Base equal_after_strip_script= True   (export[8] _BPOnIsCharacterReadyChanged, only_fresh=['ScriptBytecode'])
Gameplay/Traps/Turrets/BP_SecurityTurret equal_after_strip_script= True   (export[10] _GetEyesViewpointComponent)
Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm equal_after_strip_script= True   (export[5] _GetEyesViewpointComponent)
UI/Buttons/BPUI_MainMenuButton equal_after_strip_script= True   (export[4] AnimateHighlight)
old/new census: 12560 12453 107 45 132 == 12560 12453 107 45 132 ; classes equal? True ; missing equal? True
$ sha256sum <paks>             # §1 table; full output /tmp/opencode/huntA/paks_sha256.txt
80359812dbfd6b4532010f7ecc56ee4efeb26f3672eae5c764b442f098b93382  pakchunk0-Windows.pak
a4e4f7f78dc18eb43a5fe7a75f67f8c5e1abbae4acf4acddfed5d917ebfef931  pakchunk0-Windows.ucas
```

Raw inventories (not committed): `/tmp/opencode/huntA/census_fresh/census.json`,
`/tmp/opencode/huntA/fresh_list/filelist.txt`, `/tmp/opencode/huntA/fresh_sample/`
(48 files: 24 `.json` + 24 `.bytecode.txt`), `/tmp/opencode/huntA/sample_assets.txt`,
`/tmp/opencode/huntA/classes_table.md`, `/tmp/opencode/huntA/missing_table.md`,
`/tmp/opencode/huntA/vfs_summary.txt`, `/tmp/opencode/huntA/coverage_weights.txt`,
`/tmp/opencode/huntA/paks_sha256.txt`, `/tmp/opencode/huntA/fresh_sample.log`.

## Appendix A. All 132 classes (total / dumped / missing)

| Class | Total | Dumped | Missing |
|---|---|---|---|
| `AimOffsetBlendSpace` | 1 | 1 | 0 |
| `AkAcousticTexture` | 8 | 8 | 0 |
| `AkAudioEvent` | 1297 | 1297 | 0 |
| `AkAuxBus` | 16 | 16 | 0 |
| `AkInitBank` | 1 | 1 | 0 |
| `AkRtpc` | 16 | 16 | 0 |
| `AkStateValue` | 11 | 11 | 0 |
| `AkSwitchValue` | 87 | 87 | 0 |
| `AnimBlueprint` | 50 | 50 | 0 |
| `AnimCurveCompressionSettings` | 1 | 1 | 0 |
| `AnimMontage` | 213 | 213 | 0 |
| `AnimSequence` | 782 | 782 | 0 |
| `BP_TATPhysicalMaterial_C` | 26 | 26 | 0 |
| `BP_ToolAbilitySettings_C` | 1 | 1 | 0 |
| `BehaviorTree` | 1 | 1 | 0 |
| `BlackboardData` | 1 | 1 | 0 |
| `BlendSpace` | 8 | 8 | 0 |
| `BlendSpace1D` | 5 | 5 | 0 |
| `Blueprint` | 1446 | 1428 | 18 |
| `CompositeDataTable` | 4 | 4 | 0 |
| `CurveFloat` | 15 | 14 | 1 |
| `CurveLinearColor` | 2 | 2 | 0 |
| `CurveLinearColorAtlas` | 1 | 1 | 0 |
| `CurveTable` | 23 | 23 | 0 |
| `DataTable` | 60 | 60 | 0 |
| `EnhancedAbilityInputActionsAsset` | 1 | 1 | 0 |
| `EnvQuery` | 13 | 13 | 0 |
| `FileMediaSource` | 14 | 0 | 14 |
| `FoliageType_InstancedStaticMesh` | 40 | 40 | 0 |
| `Font` | 15 | 15 | 0 |
| `FontFace` | 64 | 64 | 0 |
| `GameplayAbilityBlueprint` | 105 | 105 | 0 |
| `GeometryCollection` | 22 | 22 | 0 |
| `InputAction` | 65 | 65 | 0 |
| `InputMappingContext` | 5 | 5 | 0 |
| `InteractMontageMappingAsset` | 4 | 4 | 0 |
| `LandscapeGrassType` | 1 | 1 | 0 |
| `LandscapeLayerInfoObject` | 11 | 11 | 0 |
| `LevelSequence` | 3 | 3 | 0 |
| `MapBuildDataRegistry` | 2 | 2 | 0 |
| `Material` | 370 | 370 | 0 |
| `MaterialFunction` | 115 | 115 | 0 |
| `MaterialFunctionInstance` | 40 | 40 | 0 |
| `MaterialFunctionMaterialLayer` | 11 | 11 | 0 |
| `MaterialFunctionMaterialLayerBlend` | 7 | 7 | 0 |
| `MaterialFunctionMaterialLayerBlendInstance` | 8 | 8 | 0 |
| `MaterialFunctionMaterialLayerInstance` | 249 | 249 | 0 |
| `MaterialInstanceConstant` | 1245 | 1245 | 0 |
| `MaterialParameterCollection` | 8 | 8 | 0 |
| `MediaPlayer` | 3 | 1 | 2 |
| `MediaTexture` | 2 | 0 | 2 |
| `NiagaraEffectType` | 13 | 13 | 0 |
| `NiagaraParameterCollection` | 8 | 8 | 0 |
| `NiagaraSystem` | 122 | 122 | 0 |
| `OSEAISenseSharedConfigData` | 2 | 2 | 0 |
| `OSECharacterInputActionsAsset` | 1 | 1 | 0 |
| `OSEConditionalVoiceLineDataAsset` | 8 | 8 | 0 |
| `OSEGameplayAbilitySet` | 39 | 39 | 0 |
| `OSEGameplayEffectSet` | 11 | 11 | 0 |
| `OSEGameplayTagVOLineDataAsset` | 1 | 1 | 0 |
| `OSELedgeAnimSet` | 4 | 4 | 0 |
| `OSEMantleAnimSet` | 7 | 7 | 0 |
| `OSEPingSystemInfoAsset` | 1 | 1 | 0 |
| `OSERadialSettingsAsset` | 1 | 1 | 0 |
| `OSESyncedAnimationDataAsset` | 10 | 10 | 0 |
| `OSEVoiceOverBucket` | 2 | 2 | 0 |
| `OSEVoiceOverConversation` | 3 | 3 | 0 |
| `OSEVoiceOverLine` | 88 | 88 | 0 |
| `OSEVoiceOverTriggers` | 1 | 1 | 0 |
| `PaperSprite` | 289 | 289 | 0 |
| `ParticleSystem` | 1 | 1 | 0 |
| `PhysicalMaterial` | 1 | 1 | 0 |
| `PhysicsAsset` | 34 | 34 | 0 |
| `ResponseCurve` | 2 | 2 | 0 |
| `RuntimeVirtualTexture` | 5 | 5 | 0 |
| `SkeletalMesh` | 155 | 152 | 3 |
| `Skeleton` | 32 | 29 | 3 |
| `SmartObjectDefinition` | 10 | 10 | 0 |
| `StateTree` | 21 | 21 | 0 |
| `StaticMesh` | 2016 | 1972 | 44 |
| `StringTable` | 57 | 57 | 0 |
| `SubsurfaceProfile` | 4 | 4 | 0 |
| `SyncedAnimationCharacterMontagesAsset` | 4 | 4 | 0 |
| `TATAICombatCombosAsset` | 1 | 1 | 0 |
| `TATAIStatesSpeedMapping` | 2 | 2 | 0 |
| `TATActorSpawnBucketAsset` | 22 | 22 | 0 |
| `TATAlertnessSettingsAsset` | 1 | 1 | 0 |
| `TATAnimSetMapping` | 6 | 6 | 0 |
| `TATAnimSetTagTriggerSet` | 1 | 1 | 0 |
| `TATCameraBobConfig` | 1 | 1 | 0 |
| `TATCameraDipConfig` | 1 | 1 | 0 |
| `TATCharacterAnimationMappingAsset` | 4 | 4 | 0 |
| `TATCharactersMetadata` | 1 | 1 | 0 |
| `TATClueSet` | 43 | 43 | 0 |
| `TATCompoundClueSet` | 1 | 1 | 0 |
| `TATDetectionSettingsAsset` | 3 | 3 | 0 |
| `TATEscalationDataAsset` | 4 | 4 | 0 |
| `TATHearingStimLoudnessModifiers` | 1 | 1 | 0 |
| `TATLocationLagConfig` | 1 | 1 | 0 |
| `TATLockpickMinigameVariationDataAsset` | 1 | 1 | 0 |
| `TATMapSpriteDataAsset` | 1 | 1 | 0 |
| `TATMatchQuestDescription` | 2 | 2 | 0 |
| `TATPeriodicChirpEmitterToolSettings` | 2 | 2 | 0 |
| `TATPitchOffsetConfig` | 1 | 1 | 0 |
| `TATPlayerGlobalMaterialParameterConfig` | 1 | 1 | 0 |
| `TATPostMatchFeedbackTipDataAsset` | 1 | 1 | 0 |
| `TATQuestGraph` | 9 | 9 | 0 |
| `TATQuestGraphModule` | 9 | 9 | 0 |
| `TATReadableClueVisuals` | 3 | 3 | 0 |
| `TATRotationLagConfig` | 1 | 1 | 0 |
| `TATSceneAsset` | 51 | 51 | 0 |
| `TATSceneSetAsset` | 8 | 8 | 0 |
| `TATSceneVariantConfig` | 222 | 222 | 0 |
| `TATSignificanceBasedTickConfig` | 1 | 1 | 0 |
| `TATSpawnDataAsset` | 4 | 4 | 0 |
| `TATStateTreeTargetingConsiderations` | 9 | 9 | 0 |
| `TATTransientMapActorDataAsset` | 1 | 1 | 0 |
| `TATTutorialScript` | 7 | 7 | 0 |
| `TATUIColorsData` | 1 | 1 | 0 |
| `TATUnlockableContentDataAsset` | 1 | 1 | 0 |
| `Texture2D` | 2287 | 2267 | 20 |
| `Texture2DArray` | 5 | 5 | 0 |
| `TextureCube` | 5 | 5 | 0 |
| `TextureRenderTarget2D` | 10 | 10 | 0 |
| `TextureRenderTargetCube` | 1 | 1 | 0 |
| `UserDefinedEnum` | 22 | 22 | 0 |
| `UserDefinedStruct` | 14 | 14 | 0 |
| `UtilityBehaviorSet` | 1 | 1 | 0 |
| `UtilityStateEvaluator` | 1 | 1 | 0 |
| `WidgetBlueprint` | 225 | 225 | 0 |
| `World` | 107 | 107 | 0 |
| `WwiseAssetLibrary` | 1 | 1 | 0 |

## Appendix B. The 107 missing packages

| Package | Class | Test? |
|---|---|---|
| `/Game/Camera/BP_CameraModifier_VelocityFOV` | `Blueprint` | no |
| `/Game/ClothSimulation/BP_PhysicalCloth` | `Blueprint` | no |
| `/Game/ClothSimulation/SK_TarpA` | `Skeleton` | no |
| `/Game/ClothSimulation/SK_TarpB` | `Skeleton` | no |
| `/Game/ClothSimulation/SK_TarpC` | `Skeleton` | no |
| `/Game/ClothSimulation/SKM_TarpA` | `SkeletalMesh` | no |
| `/Game/ClothSimulation/SKM_TarpB` | `SkeletalMesh` | no |
| `/Game/ClothSimulation/SKM_TarpC` | `SkeletalMesh` | no |
| `/Game/Editor/ClassIcons/T_TATWeatherManagerIcon` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWActorSpawnBucketAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionGoalsAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionPatronAccoladeAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionPatronComplicationAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionPatronRuleSetAsset` | `Texture2D` | no |
| `/Game/Editor/ClassIcons/T_TOWMissionSpawnDataAsset` | `Texture2D` | no |
| `/Game/Editor/Icons/ammo-box-128` | `Texture2D` | no |
| `/Game/Editor/Icons/jug-128` | `Texture2D` | no |
| `/Game/Editor/Icons/T_Pedestrian` | `Texture2D` | no |
| `/Game/Editor/Icons/T_Swordsman` | `Texture2D` | no |
| `/Game/Graphics/Performance/BP_PerfTest_Camera` | `Blueprint` | no |
| `/Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus` | `CurveFloat` | no |
| `/Game/Movies/IntroCinematic/IntroCinematicMediaPlayer` | `MediaPlayer` | no |
| `/Game/Movies/IntroCinematic/IntroCinematicMediaPlayer_Video` | `MediaTexture` | no |
| `/Game/Movies/IntroCinematic/IntroCutscene_animatic_v2` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial_02` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/crouching_noise_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer` | `MediaPlayer` | no |
| `/Game/Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer_Video` | `MediaTexture` | no |
| `/Game/Movies/Tutorial/FTUE/lean_and_turret_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/lockpicking_tutorial_video` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/shadoworb_tutorial_01` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/shadoworb_tutorial_02` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/shadoworb_tutorial_03` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/smokebomb_los_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/sprinting_noise_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/takedown_tutorial_video` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/vistara_diamond_tutorial` | `FileMediaSource` | no |
| `/Game/Movies/Tutorial/FTUE/walking_noise_tutorial` | `FileMediaSource` | no |
| `/Game/Test/Art/Grunge/Grunge_Floor_Wear_01` | `Texture2D` | yes |
| `/Game/Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_01` | `Texture2D` | yes |
| `/Game/Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_02` | `Texture2D` | yes |
| `/Game/Test/Art/Grunge/T_Grunge_Tiling_01a` | `Texture2D` | yes |
| `/Game/Test/Art/Nisha_ShaderTest/AdvancedFresnelSegment/textures/Blank_N` | `Texture2D` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_Cube` | `StaticMesh` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_Cube_1M` | `StaticMesh` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_Cylinder` | `StaticMesh` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_NarrowCapsule` | `StaticMesh` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_Plane` | `StaticMesh` | yes |
| `/Game/Test/Art/Primitives/SM_Shape_Sphere` | `StaticMesh` | yes |
| `/Game/Test/FieldNodes/FS_BaseField_EDITORCOPY` | `Blueprint` | yes |
| `/Game/Test/FieldNodes/FS_RadialField_EDITORCOPY` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_BlockingSpike_3x12m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_BlockingSpike_3x6m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_GB_DoorSolo` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_GB_Window_6x5` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_Ceiling_DrywallBeam` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Concrete` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Granite` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Wood` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m_Int_4m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_8m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_4m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_6m` | `Blueprint` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Arch_4x5` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_ArchTunnel_6x5x3m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_ArchTunnel_6x5x6m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_ArchTunner_6x8x6m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Ceiling_2x2` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Cube_1m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Cube_2m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Cube_3m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Cube_6m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Door_3x5` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_FenceA` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Floor_2x2` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Floor_3x2` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Floor_3x3` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Floor_4x4` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Floor_6x6` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_GateB` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Pillar_5m_NoCover` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_RailingA_1m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_RailingA_Corner` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_RoofShedB_EndL` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_RoofShedB_Mid_3m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Stairs3x3m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Wall_3x5` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Wall_3x6x3m` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Wall_6X8` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Window_3x5` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_Window_6x5` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_WindowB` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_WindowE` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_WindowStaticC` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/GB_WindowStaticE` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/Graveyard/GB_GraveC` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/Graveyard/GB_GraveF` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Graybox/SM_Ceiling_DrywallBeam` | `StaticMesh` | yes |
| `/Game/Test/LevelKits/Mansion/curtain_001_curtain_001` | `StaticMesh` | yes |
| `/Game/VFX/Meshes/SM_thick` | `StaticMesh` | no |
| `/Game/VFX/Meshes/SM_thin` | `StaticMesh` | no |
| `/UltraDynamicSky/Textures/Weather/DLWE_Radial_Brush` | `Texture2D` | no |
| `/UltraDynamicSky/Textures/Weather/Mask_Brushes/Brush_Circle` | `Texture2D` | no |
| `/UltraDynamicSky/Textures/Weather/Mask_Brushes/Brush_Radial` | `Texture2D` | no |

## Appendix C. Producer map (summary)

| Producer | Input (file:line anchor) | Output |
|---|---|---|
| `parse_anim_meta.py` | `AN_*.json,AM_*.json`, AnimSequence/AnimMontage exports (`:7-9`) | `anims_meta.json` |
| `parse_audio_control.py` | `WwiseSharedAssetLibrary.json:118`, `audio-meta/Audio/Events/**:119` | `audio_control.json` |
| `parse_clues.py` | `DT_*Fact*`, `CLS_*`, `QG_*`, loot actors (`:284,355,466`) + generated levels/localization | `gameplay/clues.json` |
| `parse_collision.py` | every `extracted/json/**/*.json:705` | `mesh_collision.json` |
| `parse_containers.py` | allowlisted `BP_*.json` (`CLASSES:60`) | `gameplay/containers.json` |
| `parse_contracts.py` | generated `tables/.../DT_Contracts_1_to_16.json:23` | `gameplay/contracts.json` |
| `parse_cubemap.py` | `extracted/assets/.../Cubemaps/<id>/cubemap.json:7` | `ibl/cubemaps.json` |
| `parse_curves.py` | every json (`:301`); CurveFloat/CurveLinearColor (:2) | `tables/<pkg>/`, `curves.json` |
| `parse_devices.py` | `Maps/**`, `Gameplay/**/BP_*.json:5` | `gameplay/devices_runtime.json` |
| `parse_gameplay.py` | `BP_Player_Base.json:215`, `BP_Guard_Base.json:226`, DT tuning | `gameplay/{character_movement,detection,downed,fall_damage,guard_ai,health_blocks,player_tools}.json` |
| `parse_hearing.py` | `DT_HearingStimProperties:635`, `DA_LoudnessModifiers:641`, `DT_StimProperties:8` | `gameplay/hearing.json`, `perception.json` |
| `parse_input.py` | `Gameplay/Input/**:57` (5 IMC, 65 IA, curves) | `gameplay/input_actions.json` |
| `parse_interactables.py` | `DT_LootInfo_*:33-35`, lockpick DA/GA/GE, `BP_EscapePoint`, `BP_SwingingDoor` | `gameplay/interactables.json` |
| `parse_locres.py` | raw `.locres` `extracted/raw/.../Localization/Game:145` | `localization/<locale>.csv` |
| `parse_loot.py` | `Missions/Spawners/Buckets:6`, `BP_LootActor_Quest*:307` | `gameplay/loot_actors.json` |
| `parse_materials.py` | every json (`:1282`), assets png/glb (`:1248,1996`) | `materials.json`, `mesh_materials*.json` |
| `parse_nav.py` | `extracted/nav/<map>.json:5` | `nav/manifest.json`, `nav/*.nav.bin` |
| `parse_niagara_overrides.py` | generated levels -> source BPs (`:202`) | `vfx/niagara_overrides.json` |
| `parse_project_ini.py` | `raw/TAT/Config/DefaultGame.ini:190` | `project_settings.json` |
| `parse_quests.py` | `CDT_Contracts:51`, `CDT_Missions`, `DT_LootInfo_Quest`, maps QG | `gameplay/quests.json` |
| `parse_settings.py` | `DefaultGame.ini:69`, `BP_TATPlayerState:485` | `gameplay/loot_settings.json` |
| `parse_spawners.py` | `DA_SpawnBucket_*:495` + BP stems | `gameplay/spawners.json` |
| `parse_state_tree.py` | every `AI/StateTrees/**/*.json:1410` | `gameplay/guard_behavior.json` |
| `parse_stealthball_array.py` | `assets/.../T_stealthball_Array/manifest.json:283` | `ui/stealthball_array.json` |
| `parse_tables.py` | every json (`:298`), `Maps/BPP_*`, `*_P` (`:346,401`) | `tables/**` (160), `levels/**/*.tatlevel.json` (108), `scene_variants.json` |
| `parse_umg.py` | `UI/**/BPUI_*.json:512` | `ui/layouts/**/*.json` |
| `parse_unlocks.py` | `DA_UnlockableContentEntries:562` + StringTables | `gameplay/unlocks.json` |
| `parse_vfx.py` | every `NS_*.json:511` | `vfx/systems.json`, `catalogue.md` |
| `parse_weather.py` | `BP_WeatherPreset_*:715` + `C_Sky_Gradient:215`, `Maps/**:41` | `weather/<id>.json` (16) + `map_weather.json` |
| `parse_wwise.py` | `WwiseSharedAssetLibrary:94`, audio-meta Events/Reverb, `InitBank:97` | `audio_wwise.json` |

Substring accounting (leaf-verified): 44/132 classes named in any producer
(9,014 dumped packages, 72.38%); 33/132 named in `game/src` (9,626 dumped,
77.30%); 27 both; 17 parse-only; 6 gd-only; 82 neither (incl. 2 with
`dumped=0`). Exported-but-unparsed classes (86) and parsed-but-unconsumed
classes (17) are listed in §3.2/§3.3 — both `UNVERIFIED` semantically for
the reasons given there. `tools/tat-extract/Exporter.cs` names 14 classes
(6,492 dumped, 52.13%).
