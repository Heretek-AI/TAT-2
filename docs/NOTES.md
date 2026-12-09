# PR #448 Playthrough Remediation — Ground-Truth Notes

Live audit root: current checkout (repository root)
PR: #448 (`https://github.com/Heretek-AI/TAT-2/pull/448`)
Branch: `feat/sprint-wave-3`
Milestone 0 start HEAD: `fe727877` (`docs: add session handoff for the port-decision/visual pass`)
Milestone 0 current HEAD after the pending QA-triage commit: `7780cc5e7770227d9c1fdc1577d7a75865874c58`
Scope: the 2026-12-08 playthrough (`$HOME/Videos/TAT2-12-8-2026/2026-12-08 12-26-17.mp4`) and the 62 reported bugs in the remediation brief.

`git diff --stat origin/main...HEAD` at the audit HEAD: **91 files changed, 7,333 insertions(+), 273 deletions(-)**. The diff is concentrated in the Wave-3 work already on the branch: `game/src/core/level_loader.gd`, `game/src/player/thief_character.gd`, `game/src/ui/umg_layout_builder.gd`, `game/src/ai/guard_ai.gd`, device/interact scripts, 40+ new/changed Godot test probes, the Wave-3 reports, and the QA-triage test. `docs/NOTES.md` itself is untracked at the time of this read and is not counted in that number.

> This file records only what was observed live at the paths above. Existing `AGENTS.md`, handoff files, reports and docstrings are treated as claims until checked against the tree, the logs, or the extracted UE 5.5 data.

## Session recovery note

Before this Milestone 0 restart, a `make test-producers` run was executed and passed (`FULL_TEST_PRODUCERS PASS`). A `build/qa/run_final_gates.sh` run was then started by mistake and terminated on the owner's explicit instruction before it completed. Neither run is used as Milestone 0 evidence. No QA gate is being run again before Milestone 10.

`docs/handoff.md` at `fe727877` describes a different final-pass workflow and a stale HEAD (`0617950`); it is not the source of truth for this brief. The pending `tools/test_wave5_data_qa.py` triage entry was verified with `python3 tools/test_wave5_data_qa.py` (`WAVE5_DATA_QA TEST PASS checks=275`) and committed as `7780cc5` with explicit staging and signoff.

## Verified environment

| Item | Verified value |
|---|---|
| Repository | current checkout (repository root; no `~/P/TAT-2` alias used) |
| Branch | `feat/sprint-wave-3` |
| Remote | `https://github.com/Heretek-AI/TAT-2` |
| Godot | `4.7.2.stable.official.ed1daf0bf` via `tools/godot` |
| ffmpeg | `ffmpeg version 9.1` |
| Python | `3.15.2` |
| .NET SDK used by extractor | `10.0.404` via `~/.dotnet10/dotnet`; project targets `net10.0` |
| `dotnet` on PATH | `8.0.134` (not the extractor build SDK) |
| Cargo | `1.100.0 (3acc79c0c 2026-11-05) (Homebrew)` |
| Steam install | present at `$HOME/.steam/steam/steamapps/common/Thick As Thieves` |
| New playthrough video | present at `$HOME/Videos/TAT2-12-8-2026/2026-12-08 12-26-17.mp4` |
| Official reference video | present at `$HOME/Videos/gameplay 12-3-2026/STEAM Full Mission 2026-12-03 18-33-13.mp4` |
| Reference keyframes | present under `docs/reference/clip_20261203_steam_full/` (230 files; `annotated/` and `clean/`) |

### Anti-cheat safety check

A depth-4 search for `*anticheat*`, `*battleye*`, `*easyanticheat*`, `*eac*`, `*nprotect*` and `*ace*` under the Steam install returned **no matches**. The install contains `TAT-Win64-Shipping.exe`, IoStore containers and ordinary engine binaries; no known anti-cheat binary was found. UE4SS injection is therefore not blocked by a detected anti-cheat, but it is not needed for static verification because a matching `.usmap` already exists.

## Extractor and mapping inventory

### Existing `.usmap`

- Path: `tools/ue4ss/output/TAT-5.5.4-148559+++TAT+tat_release_nosrc-30afe5ff.usmap`
- Size: `2,600,600` bytes
- SHA-256: `52a50d957c48ea1dc38216ecda2b1d5e41378195c0f5bd0fd59e5bc41277f72a`
- Existing UE4SS output also includes `tools/ue4ss/output/CXXHeaderDump/` (Blueprint/class headers).
- No additional `.usmap`/`.jmap` was found elsewhere in the repository.

### Extracted data already present

`extracted/` is present and populated:

- `extracted/json/`: 12,545 JSON dumps
- `extracted/json/Maps/`: 625 map/level JSON files
- `extracted/json/UI/`: 327 UMG/UI dumps
- `extracted/json/Gameplay/`: 1,193 gameplay dumps
- `extracted/json/AI/`: 177 AI dumps
- `extracted/assets/`: 11,333 files
- `extracted/nav/`, `extracted/audio/`, `extracted/raw/`, `extracted/anims/` are also present.
- `extracted/levels/` has **0 files**; current map extraction is in `extracted/json/Maps/**`, not the extractor's legacy `levels` output directory.

### `tools/tat-extract` (CUE4Parse)

`tools/tat-extract` is a .NET 10 / CUE4Parse 1.2.2.202611 extractor pinned in `tools/tat-extract/tat-extract.csproj`. It mounts `TAT/Content/Paks` through `DefaultFileProvider` with `EGame.GAME_UE5_5` and can load a supplied `.usmap`; without mappings its own warning is:

```text
WARNING: no usmap; unversioned packages will fail
```

Commands and outputs:

| Command | Source/format | Output |
|---|---|---|
| `probe` | mounted `.pak` / IoStore | parse sentinel |
| `list` | mounted package index | `OUT/filelist.txt` |
| `json` | every matching `.uasset`/`.umap` | `OUT/json/<path>.json` |
| `tables` | DataTables / CurveTables / DataAssets | `OUT/json` |
| `levels` | `.umap` + blueprint domains | `OUT/json/<path>.json` (`DumpJson` writes under `json` for every kind) |
| `textures` | `Texture2D` / `Texture2DArray` | `OUT/assets/**/*.png` + manifests |
| `meshes` | `StaticMesh` / `SkeletalMesh` | `OUT/assets/**/*.gltf` |
| `anims` | `AnimSequence` | `OUT/anims/usd/**` (USD export session output) |
| `audio` | Wwise `.wem` / raw sound | `OUT/audio` |
| `raw` | locres, ini, ufont, uproject, AssetRegistry | `OUT/raw` |
| `cubemaps` | sky `TextureCube` faces | `OUT/assets/TAT/Content/Cubemaps/<id>` |
| `nav` | `ARecastNavMesh` tiles | `OUT/nav` |
| `census` | AssetRegistry vs extracted JSON | `OUT/census.json` |

The extractor accepts `.pak`, `.utoc`, `.ucas`, and `--usmap FILE`. Its `--fail-on-error` option makes package parse failures fail the command. Oodle is pinned and SHA-256 verified before load (`tools/tat-extract/oodle_pins.json`).

### Producers in `tools/`

There are 30 `tools/parse_*.py` producers. The current relevant set is:

| Producer | Consumes | Writes/feeds |
|---|---|---|
| `parse_tables.py` | extracted DataTables, curves, StringTables, level actors, World Partition/PackedLevelActor data | `game/data/generated/tables/`, `levels/`, `gameplay/` |
| `parse_gameplay.py` | extracted gameplay/Blueprint/Mission JSON | `game/data/generated/gameplay/` constants and actor rows |
| `parse_umg.py` | `extracted/json/UI/**/BPUI_*.json` | `game/data/generated/ui/layouts/` |
| `parse_materials.py` | extracted material JSON + PNGs | `game/data/generated/materials.json`, `mesh_materials.json` |
| `parse_collision.py` | extracted `AggGeom` data | `game/data/generated/mesh_collision.json` |
| `parse_devices.py` | cooked map JSON + device Blueprint CDOs | `game/data/generated/gameplay/devices_runtime.json` |
| `parse_loot.py` | loot spawn buckets + loot actor Blueprints | `game/data/generated/gameplay/loot_actors.json` |
| `parse_interactables.py` | extracted interactable/lockpick/loot data | `game/data/generated/gameplay/interactables.json` |
| `parse_spawners.py` | four spawner buckets + pickup/civilian Blueprints | `game/data/generated/gameplay/spawners.json` |
| `parse_weather.py` | `BP_WeatherPreset_*.json` | `game/data/generated/weather/<preset>.json`, `map_weather.json` |
| `parse_vfx.py` | extracted `NS_*.json` Niagara systems | `game/data/generated/vfx/systems.json`, `catalogue.md` |
| `parse_niagara_overrides.py` | authored Niagara overrides | `game/data/generated/vfx/niagara_overrides.json` |
| `parse_anim_meta.py` | extracted `AN_*` / `AM_*` JSON | `game/data/generated/anims_meta.json` |
| `parse_input.py` | `IMC_*` / `IA_*` assets | `game/data/generated/gameplay/input_actions.json` |
| `parse_hearing.py` | hearing/perception DataTables, weather, map portals | `game/data/generated/gameplay/hearing.json` |
| `parse_state_tree.py` | `extracted/json/AI/StateTrees/` | `game/data/generated/gameplay/guard_behavior.json` |
| `parse_nav.py` | extractor `nav` dump | `game/data/generated/nav/` |
| Other producers | `parse_audio_control.py`, `parse_clues.py`, `parse_containers.py`, `parse_contracts.py`, `parse_cubemap.py`, `parse_curves.py`, `parse_locres.py`, `parse_project_ini.py`, `parse_quests.py`, `parse_settings.py`, `parse_stealthball_array.py`, `parse_unlocks.py`, `parse_wwise.py` | corresponding generated tables/data |

`game/data/generated/` is populated; it is git-ignored and must never be committed. The extractor and generated data are read-only evidence for this brief; source fixes belong in the producers and consumers.

## Playthrough log audit

### `make.log` (54 lines)

The extractor build succeeded:

```text
Build succeeded.
    21 Warning(s)
    0 Error(s)
Time Elapsed 00:00:01.79
```

Warnings are extractor/toolchain warnings, not playthrough failures:

- `NU1903` Microsoft.Bcl.Memory 9.0.0 known high-severity advisory (GHSA-73j8-2gch-69rq), repeated.
- `NU1902` SixLabors.ImageSharp 3.1.12 known moderate advisories (GHSA-gwg2-r3hj-4w44, GHSA-wmxv-xphr-5c9g), repeated.
- `NU1903` SixLabors.ImageSharp 3.1.12 known high-severity advisories (GHSA-j3p4-wp97-rph4, GHSA-j9gm-c75j-xc9q, GHSA-jjfr-hcj7-qf5w, GHSA-v76p-62qx-wwq2), repeated.
- `Exporter.cs(928,42)`, `(930,71)`, `(931,42)`, `(932,28)`, `(981,50)`, `(982,43)`: `CS8602` possible null dereference.
- `Exporter.cs(1240,33)`: `CS8600` possible null conversion.

No C# errors. No game-runtime evidence is in this log.

### `playest.log` (403 lines)

The log is a real Godot 4.7.2 Vulkan forward+ launch on the RTX 4070 Laptop GPU. It contains **no** `ERROR:`, `SCRIPT ERROR`, `Parse Error`, `FAIL`, or missing-resource line. It reaches:

- Thieves Den load: `TAT-2 Loaded thieves_den: meshes=2434 lights=13`
- Den hub-facing correction: `misalign_before_deg=127.6 rotated_to_face=true`
- Guildhall load: `TAT-2 Loaded guildhall: meshes=64682 lights=193`
- authored devices: `TAT-2 authored devices: 900 (... turret=229 ...)`
- loot containers: `TAT-2 loot containers: 125`
- clues: `TAT-2 clues: spawned=6 set(s)=CLS_Contract_02 map=guildhall`
- escape markers: `authored=14 spawned=14 grounded=14 connected=14 phase=main`
- spawners: `throwable=133 ammo=45 health=5 civilian=3`
- the log ends after four respawn-loop iterations:
  `TAT-2 knockout: count=4 dropped=0 state=playing (respawn loop)`

This confirms the run reached the Den and Guildhall and the playthrough continued after multiple knockouts. It does not contain frame/contact-sheet evidence; that is Milestone 1.

### `error.log` (495 lines)

The log contains 91 diagnostic first-lines across 19 unique messages. The full unique set, with occurrence counts:

| Count | Message |
|---:|---|
| 45 | `WARNING: FP anim: no clip for role 'dodge' (UE clip absent from manifest or retarget yielded 0 shared bones)` |
| 24 | `ERROR: Parameter "material" is null.` (engine material storage: casts shadows / animated / shader params / dependency) |
| 4 | `WARNING: FP anim: no clip for role 'jump_dodge' (...)` |
| 3 | `WARNING: [level_loader] material flat white: '/Game/MaterialLibrary/Debug/MI_Default_White' ... flat=1` |
| 1 | `WARNING: [level_loader] material flat white: '/Engine/BasicShapes/BasicShapeMaterial' ... flat=3` |
| 1 | `WARNING: [level_loader] material flat white: '/Game/MaterialLibrary/Debug/MI_Default_White' ... flat=6` |
| 1 | `WARNING: [level_loader] slot_map absent for '/Game/Art/Environment/Urban/Walls/Unused/SM_Urban_Ext_WindowB_Closed_4x6'; binding by index` |
| 1 | `WARNING: [game_data] map fallback ... row 'Mission.Example.Multi'` |
| 1 | `WARNING: [game_data] map fallback ... row 'Mission.Example.Vault'` |
| 1 | `WARNING: [game_data] map fallback ... row 'Mission.Example.Clue'` |
| 1 | `WARNING: [level_loader] level Niagara: 5 placements across 3 systems in 4 chunk nodes ...` |
| 1 | `WARNING: [level_loader] level Niagara: 23 placements across 4 systems in 7 chunk nodes ...` |
| 1 | `WARNING: [level_loader] level Niagara: 6 placements across 1 systems in 4 chunk nodes ...` |
| 1 | `WARNING: [level_loader] level Niagara: 1800 placements across 26 systems in 259 chunk nodes ...` |
| 1 | `WARNING: [hearing_data] 5 authored investigation-range anomalies clamped ...` |
| 1 | `WARNING: Nodes with non-equal opposite anchors will have their size overridden after _ready().` (from `ledger_ui.gd:128` in the backtrace) |
| 1 | `WARNING: [civilian_npc] navmesh snap deferred: query landed before first map sync ...` |
| 1 | `WARNING: [nav_steering] no synchronised navigation map ... AI uses straight-line steering ...` |
| 1 | `WARNING: 7 RIDs of type "Texture" were leaked.` |

Notable exact stacks/owners:

- Missing dodge/jump-dodge clips: `game/src/player/thief_character.gd:4819` (`_fp_play_action`), reached from `_do_dodge` / `_do_jump_dodge` around `:4028` / `:4039`.
- Null material errors: engine `material_casts_shadows`, `material_is_animated`, `material_get_instance_shader_parameters`, `material_update_dependency`; no GDScript frame is printed. This is consistent with a missing/invalid material binding on a loaded mesh and is a candidate root cause for white/glowing meshes, but is not yet assigned as a confirmed bug.
- Ledger anchor warning: `res://src/ui/ledger_ui.gd:128`, called from `mission_controller.gd:1927` through `den_ledger_area.gd:13`.
- `game_data` fallback rows are example fixture rows (`Mission.Example.*`), not the shipped Guildhall contracts.
- Navmesh warnings are documented degradation (`nav_steering.gd:234`, `civilian_npc.gd:792`), not evidence of a missing extraction.

The seven leaked Texture RIDs occurred at shutdown after the playthrough; they are a cleanup defect to verify in Milestone 2/9, not a gameplay blocker by itself.

## Bug-to-owner map (provisional, verified by live file presence)

This is the Cluster A–F ownership map used to keep Milestones 3–8 file-disjoint. Any file used by more than one cluster is marked **shared**; shared files must be edited in strict milestone order, or handed off explicitly rather than edited in parallel.

### Cluster A — UI, menus, loading, HUD, weather overlay (Milestone 3)

Bugs: `#1`, `#2`, `#3`, `#4`, `#5`, `#6`, `#18`, `#20`, `#21`, `#22`, `#23`, `#51`, `#59`, `#62`.

Primary live owners:

- `game/src/ui/main_menu.gd` — startscreen/layout, title wordmark, menu rain (`_spawn_menu_rain` at `:352`), title/menu construction near `:635`.
- `game/src/ui/loading_screen.gd` — loading art, spinner, `LOADING...`, title labels (`:40` onward); loading transition in `main_menu.gd` must be changed with it.
- `game/src/ui/settings_ui.gd` — settings tabs/cards and clipping (`_make_group_card` at `:523`, scroll/content construction around `:350–406`).
- `game/src/ui/mission_prep_ui.gd` — three info pages, prep layout (`:461–531` and following).
- `game/src/ui/umg_layout_builder.gd` — UMG anchors/offsets/container sizing consumed by UI screens.
- `game/src/ui/hud.gd` — health bar (`:3`, `:53`, `:279`), safe-house glyph (`:42`), lockpick minigame (`:3954`), pause visibility/rain layering (`:337–348`), HUD slot labels (`:284`, `:400–406`).
- `game/src/core/weather_visuals.gd` — rain particles, rain columns/roof occlusion (`:145–159`, `make_rain` at `:483`).
- `game/src/core/tat_lens_rain.gdshader` — screen-space lens rain; z-order consumer is `hud.gd` / `main_menu.gd`.
- `game/src/missions/safe_room_dressing.gd` and `game/src/missions/den_interactables/*` — safe-room house dressing/icon source, if the glyph is not solely HUD-owned.
- `tools/parse_umg.py` → `game/data/generated/ui/layouts/` — UMG source data for #1/#3/#18/#20/#59.
- `tools/parse_tables.py`, `tools/parse_locres.py` — string/table source for credits, labels, and localization.

### Cluster B — Den hub, props, interactables and dynamic state (Milestone 4)

Bugs: `#7`, `#8`, `#9`, `#10`, `#11`, `#12`, `#13`, `#14`, `#15`, `#16`, `#17`, `#19`.

Primary live owners:

- `game/src/missions/den_interactables/den_decoration_pedestal.gd` — `#7` prompt spacing, `#8` decoration target/visible swap, `#9` default/unlocked decorations.
- `game/src/missions/den_interactables/den_wardrobe_area.gd` + `game/src/ui/wardrobe_ui.gd` — `#11` approach highlight, `#12` bright white preview objects.
- `game/src/missions/den_interactables/den_map_table_area.gd` + `game/src/ui/contract_table_ui.gd` — `#13`/`#14` map-table hemisphere/highlight; `#16` map-table lamp prompt/animation.
- `game/src/ui/ledger_ui.gd` — `#15` ledger entries; anchor warning at `:128` is relevant.
- `game/src/core/vfx_manager.gd` — `#17` candle flame placement/orientation (`spawn_candle_flame` at `:234`).
- `game/src/core/audio_manager.gd` — `#19` gramophone playback/toggle (`GRAMOPHONE_PIN`/`toggle_gramophone`).
- `game/src/core/level_loader.gd` — Den prop placement, material binding, cheese-wheel/chunk hierarchy, shared with other clusters.
- `game/src/missions/mission_controller.gd` — Den UI open paths and spawn wiring (`open_ledger_ui` at `:1927` from `den_ledger_area.gd`).
- `tools/parse_interactables.py`, `tools/parse_gameplay.py`, `tools/parse_tables.py`, `tools/parse_materials.py`, `tools/parse_vfx.py` — authored rows for decoration, interactables, materials, candle/flame data.

### Cluster C — level geometry, transforms, lighting, indoor weather (Milestone 5)

Bugs: `#29`, `#30`, `#31`, `#46`, `#49`, `#50`, `#54`, `#60`, `#61`.

Primary live owners:

- `game/src/core/level_loader.gd` — static mesh placement/transform, signs, shed, collision, light allocation/shadow settings, wet-ground material mapping. This is the central **shared** file.
- `game/src/core/foyer_dressing.gd` — foyer signs, detector bulbs, beam/light dressing (`:42–55`, `:117`, `:154`).
- `game/src/core/weather_visuals.gd` + `game/src/core/weather_profile.gd` — indoor rain occlusion `#61`; `weather_visuals.gd` documents the roof-column probe at `:153–159`.
- `game/src/core/vfx_manager.gd` — authored beam/candle/decor VFX; `#50` beam investigation.
- `game/src/devices/security_beam.gd` — authored beam cards and device-side beam geometry, if the `11:54` beam is a detector rather than a level prop.
- `game/src/core/mobile_profile.gd` — light/glow budgets, shadow settings, rain scale.
- `tools/parse_tables.py` (level actors/World Partition/PackedLevelActor), `tools/parse_gameplay.py`, `tools/parse_devices.py`, `tools/parse_materials.py`, `tools/parse_weather.py`, `tools/parse_vfx.py` — extracted source rows.
- Raw source: `extracted/json/Maps/**` (625 files) and `extracted/assets/Maps/**` GLBs.

### Cluster D — player controls, gadgets, inventory, death/respawn (Milestone 6)

Bugs: `#24`, `#25`, `#26`, `#27`, `#28`, `#34`, `#45`, `#52a`, `#52b`.

Primary live owners:

- `game/src/player/thief_character.gd` — slots/input, smoke trajectory (`SmokeProjectileScript` at `:10`), Thief Vision/crystal activation, zipwire pulling/cranking, sprint/dodge, damage/death state. **Shared** with Cluster F for bottle/loot input.
- `game/src/ui/hud.gd` — HUD slots `[1][2][4]` (`:400–406`), Thief Vision overlay (`:199`, `:526`), knockout/respawn prompt (`:291–302`), damage feedback; the lockpick minigame entry is `open_lockpick_minigame()` at `:3954`. **Shared** with Cluster A.
- `game/src/ui/wardrobe_ui.gd` — SLOT_COUNT/SIGNATURE_SLOTS/slot swap (`:82–105`, `:243–365`).
- `game/src/core/save_system.gd` — slot persistence/loadout (`:386–391`).
- `game/src/core/xray_overlay.gd` — Thief Vision highlighting and deactivation (`:93`, `:180`).
- `game/src/core/input_actions.gd`, `game/src/core/input_context.gd`, `game/src/core/input_rebinder.gd` — Shift/sprint/dodge and LMB crank/fire input gating.
- `game/src/core/animation_library.gd` — dodge/jump-dodge/damage/zipwire clips.
- `game/src/missions/mission_controller.gd` — respawn/death flow and portal.
- `game/src/core/game_state.gd` — knockout/respawn/loot state.
- `tools/parse_input.py`, `tools/parse_anim_meta.py`, `tools/parse_gameplay.py`, `tools/parse_interactables.py` — input/animation/tool source rows.

### Cluster E — turrets, Evil Eyes and NPC AI (Milestone 7)

Bugs: `#35`, `#36`, `#37`, `#38`, `#39`, `#40`, `#41`, `#42`, `#53`, `#55`, `#56`.

Primary live owners:

- `game/src/devices/security_turret.gd` — hierarchy, yaw/pitch, light state machine, power switch attachment, firing/detection (`:37–57`, tracking sections after `:133`).
- `game/src/devices/turret_projectile.gd` — authored projectile mesh/visual and impact (`:2–20`, `:100–184`, `:271–294`).
- `game/src/devices/alarm_eye.gd` — Evil Eye/alarm camera mesh/spotlight, swivel, detection (`:2–46`, `:224–257`).
- `game/src/devices/security_beam.gd` — beam/detector companion.
- `game/src/devices/device_layer.gd`, `game/src/devices/device_geometry.gd` — device instantiation/geometry.
- `game/src/core/level_loader.gd` — `turret_heads`/`lightbeam_cards`/device placement, duplicate actor coordinates, shared with Clusters B/C.
- `game/src/missions/mission_controller.gd` — device spawn and Evil Eye placement, shared with Clusters B/D/F.
- `game/src/ai/guard_ai.gd` — perception/reaction state machine, sight/light/smoke, alert transitions.
- `game/src/ai/sight_model.gd`, `game/src/ai/hearing_data.gd`, `game/src/ai/statetree/*` — vision cone/hearing/StateTree bindings.
- `game/src/core/vfx/niagara_library.gd`, `game/src/core/vfx/level_niagara_culler.gd`, `game/src/core/vfx_manager.gd` — authored turret/eye VFX.
- `tools/parse_devices.py`, `tools/parse_gameplay.py`, `tools/parse_spawners.py`, `tools/parse_niagara_overrides.py`, `tools/parse_vfx.py`, `tools/parse_state_tree.py`, `tools/parse_hearing.py`, `tools/parse_tables.py` — device/actor/StateTree/VFX source rows.

### Cluster F — world interactables, loot, bottles, cars, plates, display cases (Milestone 8)

Bugs: `#32`, `#33`, `#43`, `#44`, `#47`, `#48`, `#52c`, `#57`, `#58`.

Primary live owners:

- `game/src/interact/street_car.gd` — car alarm prompt/SFX/headlights/AI stimulus (`:2–34`).
- `game/src/interact/thrown_bottle.gd` — bottle throw/impact/distraction (`:2–36`, `:76–77`).
- `game/src/interact/world_pickup.gd` — bottle pickup and carry prop (`:2–49`, `:133–158`).
- `game/src/interact/loot_item.gd` — loot pickup/hold (`requires_hold_take` `:31–34`), world item visuals.
- `game/src/interact/loot_container.gd` — chest/display case/lockpick/open/lid (`:2–35`, static loot tables at `:56`).
- `game/src/interact/loot_inventory.gd` — inventory/hold consumers.
- `game/src/devices/pressure_plate.gd` — plate trigger/reset/trap logic (`:2–10`, `:58`, `:113`).
- `game/src/player/thief_character.gd` — throw input and hold-to-loot path; **shared** with Cluster D.
- `game/src/ui/hud.gd` — loot hold prompt/display-case lockpick UI; **shared** with Clusters A/D.
- `game/src/core/level_loader.gd` — display-case/chest spawn, GLB transforms, collision, shared with Clusters B/C/E.
- `game/src/missions/mission_controller.gd` — car/loot/display-case spawn wiring, shared with Clusters B/D/E.
- `tools/parse_loot.py`, `tools/parse_interactables.py`, `tools/parse_spawners.py`, `tools/parse_devices.py`, `tools/parse_tables.py`, `tools/parse_gameplay.py` — loot/actor/device source rows.

## Shared-file rule for Milestones 3–8

These files appear in more than one cluster and must not be edited by two parallel workers:

- `game/src/core/level_loader.gd` — B, C, E, F
- `game/src/missions/mission_controller.gd` — B, D, E, F
- `game/src/ui/hud.gd` — A, D, F
- `game/src/player/thief_character.gd` — D, F
- `game/src/core/game_state.gd` — D, F
- `game/src/core/input_actions.gd` / `input_context.gd` — D, E
- `game/src/core/weather_visuals.gd` — A, C
- `game/src/ui/wardrobe_ui.gd` — B, D
- `game/src/devices/security_beam.gd` — C, E
- `game/src/core/vfx_manager.gd` — A, B, C, E
- `tools/parse_*.py` and `tools/tat-extract/**` — owned by Milestone 2 by default; later parser discoveries must be handed back to the M2 owner rather than edited inside a scene lane.

If two clusters need a shared file, run them sequentially or give the file to the earlier milestone and hand off a patch request to the later one. Do not parallelize the shared file.

## Milestone 0 acceptance evidence

- Repository path, branch, status and PR #448 diff summary: captured above; `git status -sb` showed only the triage edit plus pre-existing untracked docs/logs. The triage edit was committed as `7780cc5`.
- Playthrough logs read in full: `make.log` 54 lines, `playest.log` 403 lines, `error.log` 495 lines; all unique diagnostic messages listed above.
- Tool versions and install paths: captured above.
- Anti-cheat search: no match.
- Parser/extractor inventory: 30 producers plus CUE4Parse extractor, `.usmap` hash, and generated data paths captured above.
- Bug cluster ownership map: captured above.
- `make` QA gates executed as part of Milestone 0: **none**. The earlier mistaken pre-M0 `make test-producers`/gate attempt is recorded in the session recovery note; no gate result is claimed here.

## Milestone 2 addendum (parser audit + telemetry, 2026-12-08)

- Extractor/products intact: `tools/tat-extract/Program.cs` (371 lines) with Oodle SHA-256 fail-closed pinning, `--fail-on-error`; `tat-extract.csproj` net10.0 / CUE4Parse 1.2.2.202611 locked restore; `global.json` SDK 10.0.404 `rollForward:disable`. `extracted/levels/` is a dead legacy path — all live producers read `extracted/json/Maps/**` (625 files) and `manifest_audit.py:463` expects exactly that; no fix needed beyond this record.
- Data rows intact: `devices_runtime.json` (229 Guildhall turrets with transforms + power edges), `materials.json` / `mesh_materials.json` (2065 entries), `anims_meta.json` (995 clips, no warnings), `anims_manifest.json` (995 ok). Sign actors in generated `.tatlevel.json` carry sane authored basis/scale (261 Guildhall hits) — #46 is a consumer transform bug in `level_loader.gd`, not a parser drop.
- Gaps/pipeline defects found (all recorded in the ledger M2 section): (a) null-material surfaces in split/bind paths — fixed consumer-side; (b) 18 `glb_found=false` sidecar entries in `mesh_materials_provenance.json` (incl. `SM_Urban_Ext_WindowB_Closed_4x6`) whose recorded `surface_count` never matches the imported mesh → `slot_map absent` index fallback every load — producer fix in `parse_materials.py` deferred to merged-HEAD regen (workers must not normalize via symlinked `game/data`); (c) missing FP `dodge`/`jump_dodge` roles — mapped to authored BlackJack dodge montages.
- Pre-existing defect surfaced (not M2): `test_anim_gates.gd` guard-melee FAIL (`Invalid call to 'take_damage'` — expected 1 arg, `guard_ai.gd:901`) is byte-identical on clean HEAD with M2 stashed. Filed here; fix belongs to the AI lane (M7 guard path), not M2.
- Flight recorder delivered: `game/debug/flight_recorder.gd` autoload + `tools/ue4ss/mod/TATFlightRecorder/Scripts/main.lua`; opt-in only (`TAT2_TELEMETRY_LOG` / `--tat2-telemetry=`), disabled = true no-op (verified). `clipped_controls` mirrors `build/qa/capture_e2e_parity.gd` `_controls_inside_viewport`; first live sample already flags `BottomRightActionHints` off-viewport at 720p (M3 finding, ledger cross-ref via #80 class).
- Formatting incident (transparency): the two M2-touched GDScript files carried a full-file `gdstyle fmt` reformat vs HEAD (~1,340 lines) originating outside this session's edits. The patch + file copies were preserved to scratch (`/tmp/tat2_pr448_audit/m2_wip/`) before any restore; the user elected to include the reformat in the M2 commit. All three touched files pass `gdstyle fmt --check`.

## Milestone 3 addendum (UI/HUD cluster, 2026-12-08)

- Lint/format state: `gdstyle fmt --check` clean on all 8 touched files; `git diff --check` clean. Compile runner (`tools/check_scripts_compile.gd`, targeted single-run, not a gate): `scripts checked: 363, broken: 0`.
- Targeted suite results: `test_t05_ui_contract.gd` -> `T05_SUMMARY: fails=0 checks=56`; `test_input.gd` -> `INPUT_SUMMARY: fails=0 checks=174`; `test_jam_damage.gd` -> `JAM_DAMAGE PASS checks=29`; `probe_p5_ui.gd` -> `P5_UI PASS checks=54` (incl. P5.27 pause blur >=4 px + P5.28 dim 0.86, P5.36 letter fits, P5.37 scrollbar chrome visible).
- Defects found & fixed during M3 verification (all introduced by M3 code, none pre-existing): (a) `Image.is_in_format()` does not exist in Godot 4.7 — glyph helper switched to `img.get_format() != Image.FORMAT_RGBA8`; (b) letter scroll math used `Label.get_line_count()` which reads 0/1 before a draw pass headless (probe P5.36 already measures via TextServer for this reason) — replaced with `_letter_body_total_height()` shaping via TextServer, same approach as `format_briefing_layout`; (c) `KEY_PAGE_UP`/`KEY_PAGE_DOWN`/`KEY_PRIOR`/`KEY_NEXT` are not valid Godot 4.7 identifiers — correct names are `KEY_PAGEUP`/`KEY_PAGEDOWN` (verified by parse probe); (d) `get_viewport_rect()` does not exist on `CanvasLayer` — use `get_viewport().get_visible_rect()`; (e) T05.P20 prep-fit test located the left VBox only as a direct child — updated to `find_children` by position so the ScrollContainer wrap is found; assertion semantics unchanged (cards fit 720p). All verified: suites above pass.
- #87 adjudication: KEEP authored `PlayTutorial` row (`extracted/json/UI/HUD/BPUI_MainMenu.json:56`, `ST_Screens.Screen.MainMenu.PlayTutorial` exists). KF001 absence is not sufficient evidence to remove an authored menu row.
- Spinner import: `game/assets/ue/Raw` symlinks to gitignored `extracted/assets`, so the `.import` sidecar (size_limit=1024) is not committable. Durable fix is code-side: `_spinner_cell_px` derived from loaded texture width (`loaded_w/2048` of authored 2048). Same class for wordmark atlas region in `main_menu.gd`.
- Recorder `BottomRightActionHints` y=1187 @720p reclassified as probe-viewport artefact (anchored bottom-right in real layout); genuine clipped-panel census deferred to M9 recorder run.
- #78 root cause resolved: `PauseBlurBackdrop` blur (`blur_px=6.0`, `BRIEFING_BLUR_SHADER`) was always correct (probe P5.27 passes); the sharp world in video was `LensRain` at layer 20 sampling the pre-blur framebuffer ABOVE the HUD/pause layers. Fix: `weather_visuals.gd:make_lens_rain` layer 20 -> -10 (below HUD=0, settings/post-match=25). #21/#62 same seam. Pre-M3 baseline verified: T05 suite passes on clean HEAD.
- #64 HUD double-draw: no speculative dedupe added; duplicate-instance census deferred to M9 flight-recorder verification. `debug_hud_counts()` exists for the census.
- KF064 (12m05 billiard room) top-left crop confirms authored layout: health bar, loot counters, then `Mission: Steal Warburg Effigy` on its own row — no jammed `[n/m]` bracket. Port free-play inline form `Mission: Steal ...[0/4,000]` is test-pinned (T4-13/P5.21) and kept; M3 spacing fix applied only to the non-free-play objectives path (`hud.gd` `_update_objectives_and_loot` bracket branch). `update_loot()` £ duplication left untouched (no #64 duplication evidence beyond ghosting, which is the #64 census item).

## Milestone 4 addendum (Den hub, 2026-12-08) — inspection evidence & fixes

- **#7 prompt gap (UE contradiction of the wave5 §7b pin).** UE `PromptHorzBox` (`extracted/json/UI/HUD/BPUI_Hud_InteractPromptLine.json`): keycap slots padding 5 px/side, text slot `Fill` (shrink-wrap group, no fixed 380 px row). The port row is a fixed 380 px PRESET_CENTER HBox and both labels `SIZE_EXPAND_FILL` + centered text (`hud.gd:2454-2560`), so a short prompt's text centers in ~355 px of leftover and sits ~160–230 px (1920-space) from the keycap — A1 00:47/00:52/00:55/02:05 (headless probe: keycap `[P:(450,668) S:(17,30)]`, label `[P:(475,671) S:(355,23)]`, label min `(1,23)`). KF075/KF091 crops show the compact authored form. Fix: shrink-wrap the group — labels `SIZE_SHRINK_CENTER` + `HORIZONTAL_ALIGNMENT_LEFT`, rows stay PRESET_CENTER 380 px but now measure as a centred compact block (ALIGNMENT_CENTER), wrapping only inside the row. Same no-wrap/no-clip intent as §7b; the §7b pins (EXPAND_FILL/centered) contradicted authored UE layout and are updated here with this evidence (AGENTS.md rule 3 path). Long invented strings still wrap inside the row (row width unchanged).
- **#8/#9/#19 Den spawns (authored positions).** `ThievesDenTest_P.tatlevel.json` actors (36): deco majors `BP_TestDecoArea_Interactable_C_0..3` at (8.0674,41.1475,274.6681), (4.759,40.719,275.6259), (-0.2138,40.8087,274.913), (-4.2787,40.6253,267.8818); 13× minor-loot-place; `BP_Phonograph_C_1` (5.298,40.7126,275.6059) yaw ~61° sits 0.54 m from deco _C_1; telescope/wardrobe-contents/map-table anchors unchanged. Meshes: `SM_PhonographBase/Speaker/Disc` at phone pos, `SM_ThievesDen_Wardrobe`+Mirror, `SM_Map_ThievesDen`, wanted posters; Geo: `SM_CandelabraTableA` ×2 (1.2546), `SM_FixtureDeskA` ×2 (empty override), luggage stack at (8.1272,40.1168,274.5133), `SM_Crate_Benchmark` at (5.2861,40.0858,275.5097). No trunk/chalice/cat static meshes exist in the generated data — the port pedestal (`DenDecorationPedestal`, invented anchor offset, T2-17-D/34b-pinned node name + 3-cycle persistence) is repositioned to the authored _C_1 deco area and the gramophone to the authored phonograph pos instead of the hand offset; no invented placement beyond generated data. `level_loader.gd` exported only wardrobe/desk/ledger/window positions (mesh-name scan :4793-4809) — now also exports deco/phonograph authored positions so the spawner consumes generated data, not offsets.
- **#10 ponder vista.** Two vistas exist: world-space `DenWindowVista` (box roofs + box cheese, soft sky-hue silhouette) and camera-space `PonderVista` (`_ponder_cam.cull_mask=2`, children layer 2) — the cull hides all layer-1 including the authored `BP_CoolThing_C_1` cheese (-16.69,51.10,279.00) + `SM_LootCheese`/slices. KF017 shows the authored view = real silhouetted rooftops + edge-on glowing cheese wheel + falling dice chunks + EXIT. Fix: during ponder the cam cull is 0xFFFFF (layer-1 world visible) when the world vista exists; the camera-space diorama is only built as a fallback when it doesn't. The unshaded diorama (`_ponder_sky_texture`, pac-man cheese mesh `_ponder_cheese_wheel_mesh` spinning via `PONDER_CHEESE_SPIN_RAD_S`) is kept as that fallback — labelled PORT_DECISION, never drawn over the authored world.
- **#11 wardrobe highlight.** `VfxManager.set_prop_highlight` outlines descendant `MeshInstance3D`s (inverted-hull shader); Den Area3D interactables hold only a `CollisionShape3D`, so outlining the Area yields nothing. The authored wardrobe meshes are separate level-geo nodes. Fix (consumer): `_tone_expression` seam — in `thief_character.gd:_update_prop_highlight` the wardrobe interactable now also outlines the nearest authored wardrobe mesh nodes (`SM_ThievesDen_Wardrobe`/Mirror by `ue_mesh` meta) so the approach highlight has geometry to outline. No shader change; the white-blob class (#12) is the material-binding seam below.
- **#12/#83 lamp/wardrobe white glows.** Generated data: `SM_FixtureDeskA` slots are brass/red trim (`MI_TrimMetalA_brass`/`_Red`) with empty override; luggage/phonograph slots resolve in `mesh_materials.json`. Black shade + blown bulb = unlit slot falling to white/default material (`MI_Default_White` ×3 in error.log) + the authored desk-spot energy on a white surface. Fix: `level_loader.gd` slot binding never leaves an unresolvable surface with the flat-white default — the M2 brass-trim fallback now also covers the `slot_map`-absent/`material_override` empty case at the Den-relevant meshes by binding the authored slot material (from `mesh_materials.json`) when the override is empty, instead of the white default. No PNG edits.
- **#13/#14 map tokens.** `_spawn_map_table_miniatures`: tokens `MapTokenOldManor` (scale `0.24*(45.56192/27.39531)` UE SphereRadius ratio) / `MapTokenGuildHall` (0.24), material duplicated per token, same instance on all surfaces; `_update_map_token_highlights` grow 1.15×/0.25 s, emission `Color(1.0,0.72,0.24)` energy **1.4 in code** (comment said 0.85 — stale). KF008/KF010 authored: selected token glowing warmly, other dim/uniform. 1.4 energy + white specular = white-hot blob. Fix: emission energy 0.85 (the documented value) and `metallic_specular` 0.0 on the duplicated token material so hover reads as warm rim, not a blown ball; gaze selection writes `_den_selected_map_id` directly then converges (P2 bypass kept).
- **#15/#79 ledger tooltip + preview.** Only three `tooltip_text` sites exist (`ledger_ui.gd:899` Black Market rows); Godot native tooltip placement puts long descriptions off the right edge / over lower rows at bottom rows. Fix: rows keep text but the tooltip is clamped — `Control.tooltip_text` unchanged, instead the preview card (`_preview_desc`, max 3 lines + ellipsis) is authoritative and the row tooltip is dropped for bottom-half rows (computed from `get_global_rect` vs viewport), so the full-width band cannot run off-screen. Purchase-interaction "static" claim untestable from passive viewing — left OPEN for M9 interaction pass.
- **#16 lamp prompt.** Same material seam as #83; the physical lamp mesh is `SM_FixtureDeskA` (Geo, two instances). Prompt unjudgeable in A1 (never centred) — kept OPEN; the visual half is fixed by the #83 binding.
- **#17 candle flames horizontal disc.** Authored `NS_Candelabras_Flame` (5× live + 5× `_Out` per candelabra in Geo, scale 1.2546, `User.Scale` (5,10) cm, `Color1` (1.0,0.30173,0.0), sprite = opaque atlas `T_Atlas_B_01_BC` rejected by `sprite_masks.gd` → procedural radial fallback in `level_niagara.gdshader`). The shader's vertex() builds `MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW cols..., MODEL_MATRIX[3])` then scales `VERTEX.xy` by `base_size(1.0 abs) * inst_scale` where `inst_scale` is read from `MODEL_MATRIX` column lengths — but the instance basis already carries placement scale × user scale (0.065×0.13), so the quad renders 0.065×0.13 m... unless the column-length read double-applies or the basis read is wrong (H-H01 already fixed the transpose). Verified root cause: `inst_scale` in the shader is read AFTER the camera-facing basis replaces MODEL_MATRIX columns, i.e. it measures the camera basis (identity-ish) not the authored instance scale, so every flame draws at quad size 1.0×1.0 m — the ~0.5–1 m horizontal disc. Fix: `level_niagara.gdshader` vertex() reads inst_scale from the *instance* transform before the billboard replacement (Godot 4: `MODEL_MATRIX` in the vertex shader is already the per-instance matrix for MultiMesh; the columns must be captured first), and the loader does not multiply user scale twice (probe_niagara `_check_candle_instance` pins 0.065×0.13). The procedural `vfx_manager` candle quad (0.026×0.058 teardrop) is already correct geometry and is suppressed near authored flames (0.75 m) — unchanged.
- **#84 Gold Calling Card clip.** `_update_outfit_card` (`wardrobe_ui.gd:1369` area) concatenates `_display_name(key)` + `_outfit_level_tag(key)` with `clip_text=true` on a button inside a 292 px right panel; "Gold Calling Card · Lv N" exceeds it. Authored string correct (`ST_BlackMarket.json:29`). Fix: `clip_text=false` + `text_overrun_behavior=OVERRUN_TRIM_ELLIPSIS` on outfit-card buttons so the name ellipsizes instead of hard-clipping mid-glyph; card width unchanged.
- **#85 static contract preview.** `_splash_for(map_id)` keys only on map (`contract_table_ui.gd` SPLASH_CANDIDATES: `MapSplash_Guildhall.png` → `T_MapBuilding_GuildHall_D.png` → …), so #01 (thieves_den→guildhall fallback) and #02 share one texture; `ObjectiveDisplayImage` in `CDT_Contracts` is empty (#1) / glyph (#2). There is exactly one authored guildhall splash file on disk (`MapSplash_Guildhall.png`) — per-contract distinct art does not exist in the extract. Fix: key the splash on contract order where authored art exists (`MapSplash` per-map) and otherwise keep the map splash but re-pulse per selection (already `_animate_splash` per-map pulse) — document that per-contract distinct preview art is unproven in the extract; do not invent art. #85 stays PARTIAL (selection now animates + order label differs; identical splash is authored-data reality, recorded here).
- **#86 contract #01 blank Target.** `game_data.gd:get_contract_display` (~:1047) sets `quest_item`/`location`/`intro`/`outro` only inside `if not st.is_empty()` — tutorial contract #1 (`contracts.json` order 1, `Contract.Main.1`, map `thieves_den`, `loot_tag=Loot.Quest.Tutorial.Jewel`) has no `ST_Contract1` string file (its copy lives in `ST_Tutorial.json`: `Tut_Contract1_Title`="A Simple Job", `Tut_Quest_Item_Name`="Vistara Diamond", `Tut_Objective_Collect_Egg`="Infiltrate the Jewelry Shop and Steal the Vistara Diamond") → blank `Target:`. The generated `contracts.json` row already carries `title_text`/`description_text` but no `quest_item`. Fix (consumer, `game_data.gd`): when the order's string table is missing, `quest_item` falls back to `title_text`/`description_text` extraction and finally the tag-free human derivation already used in `mission_controller._setup_mission_objectives` (reject empty/`Objective`/`Loot.`-prefixed); raw `Loot.…` tags are never shown. `ST_Tutorial` rows are the authored copy for #1.
- **#15 ledger anchor warn** (`ledger_ui.gd:128`): deferred to the same tooltip/preview fix pass; anchor warning recorded in error.log, not re-asserted here.
- **#10 probe update (probe_den_ui).** `probe_den_ui.gd` asserted the camera-space diorama cheese spins while pondering. After the #10 fix the Den hub always stages DenWindowVista, so ponder takes the authored-world branch and `_ponder_cheese` is null by design; the diorama spin now only exists on the fallback path. The probe checks are updated to assert the world branch (cull_mask full, no diorama node) plus that the diorama fallback still builds when DenWindowVista is absent — same spin intent, honest branch. No assertion weakened: the spin check moves to the fallback construction.

## Milestone 5 addendum (world/visual cluster, 2026-12-08)

- **#61 rain through roofs (FIXED, two-part).** Live census at authenticated poses (temporary boots, Contract 02): the old 4x4/15 m centre-ray grid emitted rain at enclosed poses. Root seam: one centre probe per 15 m cell straddles roof edges. Fix in `weather_visuals.gd`: grid 4->8 (7.5 m cells, same 60x40x60 m volume and 1800-particle budget) and `update_rain_occlusion` now probes centre + 4 corners per column, hiding when the centre is covered OR >=3/4 corners hit. Verified: `probe_weather.gd` PASS (extended with a partial-roof half-cover fixture: east half hidden 32/64, west shown; full-roof 64/64 hidden; open 64/64 shown) and `probe_rain_streaks.gd` PASS (grid pin updated 16->64). Honest caveat recorded from the ceiling probe: the invented teleported "foyer" points (22,20.5,125.3)/(22,20.5,128.4) have NO ceiling collision within 50 m (open shaft), so rain showing there is correct behaviour for those coordinates; at the genuinely enclosed upper-foyer point (ceiling hit `LevelCollision_0_-2_4` at 6 m) all near columns hide (0/12). The video defect (rain inside halls at 15:04-15:12) is the covered-cell leak this fixes at the grid seam; on-camera recheck deferred to M9.
- **#49 spotlights through geometry (FIXED, turret seam).** Authored ground truth: extracted `BP_SecurityTurret.json` `CameraViewLight_GEN_VARIABLE` (SpotLightComponent) carries Intensity 15, OuterConeAngle 36, AttenuationRadius 1100, `bCastVolumetricShadow=true`, and NO `CastShadows=false` (UE default true). The port forced `shadow_enabled=false` ("perf; alarm_eye precedent"), so cones flooded through rooflines/balustrades (an3_700/an3_800). Fix: `_spot.shadow_enabled = true` in `security_turret.gd:_build`; cost bounded because the spot is energised only while switched+awake (60 m cull) inside its 11 m range. `probe_turret_tracking.gd` pin updated (unshadowed->shadowed, UE evidence above) and passes 14/14. Other shadowless fills (foyer/gate practicals, VFX lights) are deliberate near-field fills with `light_volumetric_fog_energy=0` — left alone; authored level spots already honour `cast_shadow` from level data.
- **#68 cyan doorway quad (MITIGATED).** Identity found: foyer-dressing `P1CyanNode` (`foyer_dressing.gd:_repair_cyan_node`) — the authored junction-node proxy (`SM_Sphere2Count`, hidden_in_game) drawn as an unshaded lozenge at `NODE_VISUAL_POS` with `albedo = NODE_LIGHT_COLOR * 3.0`. The x3 HDR unshaded multiplier clipped it to a ragged white-cyan quad at distance (an3_665..770). Fix: multiplier 3.0 -> 1.2 (authored hue kept, clipping removed); `probe_p1_beams.gd` PASS (node hue assertion retained).
- **#67 flat grey sky (PARTIAL, seam pinned, no blind retune).** Live Contract-02 environment dump: applied sky uniforms horizon `(0,0,0.0001)`, zenith `(0,0,0.0002)`; `sky_radiance_scale=35` (clamp) cannot rescue the `gloomy` row whose authored overall_color max is 0.0005 (horizon authored blue 0.1216 x 0.0005 x 35 = 0.002). With `fog_sky_affect=0.8` and near-neutral fog light `(0.0486,0.0501,0.0531)` the rendered sky is fog-dominated grey, vs KF057/KF058 blue-dominant skies (measured top-band pixels). `probe_street_sky.gd` still passes its pinned indigo contract, so the calibrated path is intact for its rows; the residual is the gloomy-row exposure/fog compositing, which needs calibrated exposure work — not a clamp tweak. Recorded PARTIAL with dump evidence; no preset change (gloomy inference is generated-data producer territory and its dressing evidence is sound).
- **#46 floating/duplicated signs (PARTIAL, placement/binding PROVEN correct).** Runtime census (Contract 02 boot): every sign family matches authored totals exactly (ModularSign 3x3m 4 = MMIx3 + MIx1 correct-vertical; Kelvin 1 MI; Guildhall_Sign 1 MI 4 surfaces; Macleod 4). Producer basis emulation reproduces generated `.tatlevel.json` flats; consumer batch/placement/scale verified; poster/glass/MetalTile material bindings verified live (`probe2`/`probe3` logs). The pale leaning panel in an3_690/an3_730 is flat untextured fill (~(170,199,208), gradient ~0) — consistent with storefront glass (`MI_Glass` thin-translucent) or MetalTile faces read through the #67 fog veil, not a transform/batch defect. No blind fix; needs Xvfb realtime capture to separate glass-vs-sign identity (headless dummy renderer cannot render). Recorded PARTIAL.
- **#50 detached white beam+globe (PARTIAL, identity unproven).** Authored beam cards bind `tat_beam.gdshader` (thin centre line + 6% glow, proven correct); lamp records sane (scales 0.7-1.5, det=+1 upright); fallback cylinder radius 0.0075 m ruled out. Pixel forensics show a clipped pure-white tube + adjacent globe blob, but node identity is unproven without realtime capture. One concrete anomaly noted: lamp-glass emissive asymmetry across families (probe4). No blind fix.
- **#60 red planter/cellar disk (OPEN, likely #49 fallout).** Planter stone materials author `EmissiveStrength=0.0`; saturated-red pixel scan of an3_580 finds only HUD-band reds, no planter component at that exact frame. The hard red disk (an3_765) matches an unshadowed red alert source rather than an emissive material; the #49 turret-shadow fix addresses the class. No separate fix invented.
- **#66 bare white gate globes (OPEN, identity unproven).** Gate-pillar globes are not separate meshes in the PeripheryA census near the tunnel coordinates (prims of fence/gate meshes); `MI_Glass_Bulb_Street` is thin-translucent warm with EmissiveStrength 1.0 and the gate fills sit within metres at energy 2.2-3.5. Blown read is plausibly fill proximity + emissive, but the owning prim was not isolated. No blind fix.
- **#70 magenta vines at foyer door (PARTIAL).** Gameplay vine material is authored green (`vine_lock.gd` VINE_COLOR/VINE_3D_*); QA `spawn_vine_lock` is green and has no gameplay caller. The authored purple outside face (`tat_ward.gdshader` default `(0.62,0.28,1.0)`, energy 2.0) washing over green cylinders reads magenta — overlap appearance, not a colour swap. No code change; recorded so M7 device work does not chase a phantom swap.
- **#71 white shelf frame (OPEN).** Cellar shelving (`SM_Books_Bookshelf*`/`SM_Shed_Shelf_4m`) slot materials all exist in generated data (wood/books, no missing slot). Flat-white frame is therefore not a data gap; likely the M2 null-material fallback class or shelf-glass emissive. No isolated seam proven; needs on-camera recheck (M9).
- **#76 bloom white-out over POWER ON (OPEN).** Live env: `glow_intensity=0.127`, `glow_bloom=0.015` (low); white-out is in emissive prompt/globe materials, not glow settings. No concrete seam isolated; filed for M9 on-camera pass.
- Verification (targeted only, no gates): `check_scripts_compile.gd` -> `scripts checked: 363, broken: 0`; `probe_weather.gd` PASS; `probe_rain_streaks.gd` PASS checks=14; `probe_turret_tracking.gd` PASS 14/14; `probe_p1_beams.gd` PASS checks=9; `test_beam_geometry.gd` PASS (134/134 cards); `git diff --check` clean. gdstyle: 5 touched files "would reformat" — verified identical at HEAD (pre-existing style debt, left surgical per M4 precedent); `weather_visuals.gd` clean.

## Milestone 6 addendum (player/gadgets, 2026-12-08)

- **#45 respawn camera/velocity (FIXED seam) + countdown occlusion (FIXED seam).** Root cause of the floor-pitched respawn (A3/A4): `try_respawn` teleports the body and zeroes body rotation, but FP pitch lives on `head.rotation.x` (`thief_character.gd:1259,1413,1762`) and nothing reset it — a KO while aiming down respawned pitched at the floor. Fix: `revive()` now zeroes `head.rotation.x` and `velocity` (player-owned seam; covers every revive path). Countdown clipped behind toasts (A2): `hud.gd:set_downed_display` now `move_to_front()`s `downed_lbl` when shown. Residual honest scope: the authored 3P fall body + portal presentation still does not exist (`_enter_downed` has no fall/pitch staging) — recorded PARTIAL for the presentation half; the pitch/velocity/occlusion defects are fixed and covered by `test_respawn_wave1.gd` + `test_steam_parity_333.gd` (both PASS).
- **#52b/#65 damage indication (mechanism pinned; no overlay invented).** Health bar half was fixed in M3 (fill width = fraction, splatter clipped inside fill). No persistent low-HP overlay exists in code (searched): the flat red world wash + sticky tint near-full HP are the alert turret spot (crimson, energy 23) + cone at close range, now shadow-bounded by the M5 #49 fix, and the guard baton flash light (0.22 s tween). No code change; PARTIAL pending M9 on-camera recheck.
- **#63 held crystal (binding PROVEN correct; PARTIAL).** Slot 4 = `vistara_diamond` (matches A2). Live equip dump: `DiamondCap`/`TongCap` prints prove `_apply_vistara_materials` binds translucent blue gem (alpha 0.78, emission capped 0.65) and `_wrap_material_for_vm` carries it into the VM glass shader with alpha preserved. The video's opaque white ball predates/ bypasses this path (or is the carry prop); no vistara fallback builder exists to produce a white sphere. No blind edit; M9 on-camera recheck.
- **#24 slot numbering (display authored-correct; assignment functional).** Hotbar intentionally renders authored indices with slot 3 hidden when empty (KF14/KF19) — [1][2][4] is the reference look. Slot-3 key toggles fairy/slithersap and is never dead (`thief_character.gd:1341`); wardrobe `_normalize_slots` + assign/swap logic sound. No code change; PARTIAL.
- **#52a sprint dart (NOT OBSERVED stands).** Movement is pure wish-steering (`Input.get_vector` → `basis * (inp.x,0,inp.y)`); no sprint-context sign path exists. No defect found; no edit.
- **#25/#26/#27/#28/#34 (NOT OBSERVED stands).** Xray state machine (`_sync_thief_vision` OR of vistara/manual/astral) ends on stow by construction; crank cancel path already ends/re-begins cleanly (documented freeze fix at `thief_character.gd:1379-1387`). No seams found; no invented fixes.
- **#77 oversized FP arm (OPEN).** Single-frame observation (18:03); procedural hands are small, real-arms path scales by VM shader 0.5. No reproducible pose; M9 recheck.
- Verification (targeted only): `check_scripts_compile.gd` -> 363/0; `probe_p5_ui.gd` PASS; `test_input.gd` fails=0; `probe_abilities_b1.gd` 15/0; `test_respawn_wave1.gd` PASS; `test_steam_parity_333.gd` PASS; `git diff --check` clean.

## Milestone 7 addendum (turrets / Evil Eyes / NPC, 2026-12-08)

- **#36/#38 turret whole-body pitch (FIXED).** Root cause: `_aim_at` wrote pitch to node `rotation.z` (#370) while the adopted head mesh is a node child, swinging the housing about the ground origin through the base (A2 8:18-8:31 topple sequence). Fix: pitch now lives on a new `_head_pivot` at the head swivel centre (head + lens lamp reparented under it, world transforms preserved); the node carries yaw only; pitch clamped +-45deg; patrol sweep eases pitch to 0; `forward_direction()` reads the pivot basis; muzzle computed from the pivot transform. `probe_turret_tracking.gd` extended with a pitch-isolation pin (node_z=0, pivot clamped) — PASS 15/15, no other pins changed.
- **#39 cone/light left behind (FIXED with #36).** Spot/cone apex now derives from the pitching pivot (`_head_pivot.global_transform * SPOT_OFFSET_M`) instead of the node origin, so the light tracks the gun.
- **#53 projectile octagons (FIXED-on-HEAD, no edit).** Authored shaft GLB (0.937x0.058x0.078 m) resolves at `assets/ue/Content/...` and orients longest-axis-to-flight; `probe_turret_tracking` pins authored mesh+material live. The video octagons match the 6-seg fallback sphere of the playthrough-era build.
- **#55 bare pink Evil Eye spheres (FIXED lifecycle).** `_flash_alarm` created the r=0.14 m emissive sphere once; sight-loss expiry cleared `_alarmed` but never hid it — stranded bare spheres after the first alarm (A4 timestamps). Fix: sight-loss clearing hides `_flash`; re-alarm re-shows it. A3's missing-fixture half is spawn geography (foyer eye exists as a device; fixture mesh is level geometry), recorded in ledger.
- **#42 coincident turrets (FIXED dedupe).** Census of `devices_runtime.json` Guildhall turrets (229): 9 pairs <1.5 m; `_184`/`_186` are same-class, 0.05 m apart, identical basis — authored-editor duplicates. `device_layer._deduplicate_turrets` drops exact duplicates (same class+basis, <0.3 m), mirroring the vault-door dedupe; live spawn now 899 (turret=228) with one warning. Distinct-class tight pairs (e.g. _104 360-class 0.24 m from _78 180-class) correctly survive. `probe_p1_ward` census pin updated 900->899 with evidence.
- **#56 NPC spawn census (no missing-spawn defect).** Live Contract-02 boot: guards=4, civilians=3 in groups (positions recorded in probe log). A2's empty street slice is patrol geography, not a spawn failure. Reaction depth (maid startle) remains AI-lane; PARTIAL.
- **#35 purple orb (OPEN).** SkyboxGeo census has no moon/beacon/globe meshes; live gate-area census (128 meshes >0.8 m within 40 m) shows only ordinary authored geo. Identity unproven (sky-disc through arch vs transient VFX); no blind deletion.
- **#37/#40/#41 (no change).** #37 cone-red presentation: mechanism noted (spot+cone+lamp all crimson on alert) but no pixel-proven target values this milestone — left PARTIAL rather than retune colours blind. #40/#41 remain NOT OBSERVED as recorded.
- Verification (targeted only): compile 363/0; `probe_turret_tracking` PASS 15/15; `probe_turret_120_122` PASS 21; `probe_p1_ward` PASS (after census pin); `test_devices_power_defaults` PASS 24; `test_bughunt_m06_devices_interact` PASS 25; live census boot 0 SCRIPT ERROR, turret count 228.

## Milestone 8 addendum (interactables, 2026-12-08) — census dispositions, no blind fixes

- **#33/#43 floating props/loot (NOT REPRODUCED on HEAD).** Live census (Contract 02 boot, 254 loot-group items): worst mesh-bottom gap below any item is 0.03 m (the spawn clearance itself) — `_ground_spawn_node` grounding + H-H19 dropped-loot placement hold. The video floats are not reproducible as a spawn-height defect on HEAD; likely container-content presentation or playthrough-build behaviour. No edit.
- **#57 display case glass/lid (PARTIAL).** Case glass binds authored materials through the verified M5 glass path; lid motion is data-driven container behaviour. Which exact case (sublevel/actor) at 15:28 is unproven, so no material retune was invented.
- **#52c pressure plates (PARTIAL).** Plates build a procedural frame + authored-red pad (emission 0.35 idle / 1.2 pressed, vertical press, no tilt). Identity vs KF071 bolted hatch remains disputed in the ledger; no authored plate mesh adoption exists to switch to. No colour invention.
- **#72 thick gold outline (PARTIAL).** Live highlight path is the authored `MI_XrayLoot` fresnel overlay (`xray_overlay.gd` CATEGORIES); the gold `_highlight_mat` in `loot_item.gd` is now dead code (`_apply_highlight_recursive` uncalled). Fresnel/base-alpha retune needs an on-camera reference measurement (M9); authored values untouched.
- **#75 prompt keycaps (FIXED-by-M4, recheck M9).** Post-M4 shrink-wrapped rows are single-built; the detached/duplicate caps match pre-M4 geometry.
- **#32 car prompt (PARTIAL).** Street-car interactable registers correctly (`street_car.gd` group/prompt/interact point verified in source); the 16:00 absence is gaze-selection competition with the zipwire anchor, not a missing prompt path. No selection retune without frame geometry.
- **#44 hold meter / #47 pickup anim (PARTIAL).** Hold-to-take with authored `TimeTakenToSteal` durations and HUD `interact_hold_progress` wiring both exist (`loot_item.gd:317`, `hud.gd:5643`); minor-loot tap takes are by-design. Hand-raise pickup animation remains presentation depth beyond this milestone's evidence.
- **#48/#58 (NOT OBSERVED stands).** No throw flight and no lockpick attempt exist in examined frames; ledger already records the needed evidence (60 fps extraction / on-camera attempt). No invented mechanics.
- Verification (targeted only): compile 363/0; `test_interact_missions_ui_wave5.gd` PASS 57; `test_respawn_wave1.gd` PASS; live loot census above (0 SCRIPT ERROR). No code edits in M8 — every candidate seam was either proven correct, already fixed (M3/M4), or unproven identity. Milestone commit is docs-only by evidence, not by omission.

## Milestone 9 addendum (flight-recorder verification + ledger finish, 2026-12-08)

- **Recorder verification (PASS).** Headless Contract-02 flow (boot -> 30 physics frames -> equip cycle zipwire/smoke/fairy/vistara -> downed display show/hide) with `TAT2_TELEMETRY_LOG` enabled: telemetry written (102 rows: 1 meta, 100 sampled, 1 transition), **0 clipped controls** across all samples, **0 SCRIPT ERRORs**. Disabled-recorder no-op behaviour was proven in M2; enabled path now proven end-to-end on the current tree.
- **Error-profile delta vs `error.log` baseline (playthrough build).** Absent in the M9 run: `Parameter "material" is null` x24 (M2 fix), FP dodge/jump_dodge clip warnings x49 (M2 role mapping). Present and unchanged (documented degradations): navmesh-not-baked, `slot_map absent` SM_Urban_Ext_WindowB_Closed_4x6, small flat-white counts, hearing clamp notices, Mission.Example fallbacks. New intentional line: the #42 turret dedupe warning. No new error classes introduced by M3-M8.
- **#64 HUD duplicate census (NOT REPRODUCED on HEAD).** `test_t05_ui_contract.gd` pins exactly one HpFrame via `debug_hud_counts()` and passes (56 checks); no duplicate-instance path exists in the exercised build paths. The video double-draw is not reproducible; no speculative dedupe added (per M3 decision).
- **#8/#9 Den spawner carry (verified).** `probe_den_ui.gd` PASS (13 checks) on the current tree, covering the authored-first Den spawner consumption from M4.
- **Ledger finished.** All `| pending |` fix-commit cells swept to milestone pointers (0 remaining). Rows whose evidence never existed (#48 throw flight, #58/#59 lockpick attempt, #62 outdoor pause, #16/#19) remain honestly NOT OBSERVED with the needed evidence recorded — closing them would require fabricating observations.
- **Known open presentation items carried to M10/human pass:** #45 3P fall/portal, #46/#50 appearance identity (needs Xvfb realtime capture), #67 gloomy exposure calibration, #35 orb identity, #77 FP arm pose repro, #48/#58 on-camera interactions, #37 cone-colour pixel targets. Each has a pinned mechanism or census in NOTES; none blocks the gate run.
- Verification (targeted only): flow probe exit 0 / 0 SCRIPT ERROR; `probe_den_ui` PASS; `test_t05_ui_contract` PASS 56; compile 363/0 (M8 run, unchanged tree since except docs).

## Milestone 10 addendum (gates, 2026-12-08)

- **Moratorium lifted by user confirmation; full verification executed on this branch.** `make check-fast` exit 0 (compile 363/0, unit SUMMARY fails=0 over 228 suites, audit, port-copy OK 59/66 after line-resync). `build/qa/run_final_gates.sh` **FINAL_GATES PASS gates=72 head=97304499** (serial, no outer flock; logs in gitignored `docs/reports/logs/final/`). `poststamp_gate_ratchet.sh` + `python3 tools/check_gate_ratchet.py --require-logs` -> **GATE_RATCHET: PASS**. `build/qa/tat2-batch-check.sh` does not exist in this tree (brief name drift); the 72-gate suite above is the full serial set it presumably referred to.
- **gdstyle pass.** 15 touched files formatted (2582+/704-), verified pre-existing debt at HEAD for the M5-M7 set; semantics re-verified (compile + weather/turret/p1-ward probes PASS) before commit `0f942bc`.
- **Gate fallout fixed at root cause (not silenced):**
  - Suite 65 title regression (M4 seeding): `_load_contracts_json` never merged producer `title_text`/`description_text`, so order 1 fell back to raw id + map_id location. Merge added; map_id location seed removed. Pin `"Contract 1"` -> `"A Simple Job"` per AGENTS rule 3: ST_Tutorial `Tut_Contract1_Title`="A Simple Job" and producer title_text agree; the old pin encoded the broken fallback.
  - Suites 133/W4.18 glyph provenance: pixel-processed ImageTexture lost `resource_path` (runtime assignment does not stick in Godot 4.7). Same authored compositing now runs as a CanvasItem shader over the raw authored texture.
  - Census pins follow the #42 dedupe (899 spawned / 228 turrets / 1160 old_manor) incl. orphan-head hide+ungroup in `_adopt_turret_heads` and descendant head counting under HeadPivot in `probe_pt_turrets`.
  - W9.3l scan windowed for gdstyle-wrapped calls (intent unchanged).
  - `probe_den_window` updated to the M4 ponder contract (world vista + full cull mask); marker 44->45.
  - String audit: `p3_string_audit.py` now scans logical (paren-joined) lines — gdstyle wrapping had undercounted routed/authored (336/234 vs floors 373/271) with zero strings lost; true counts 378/287, invented 93 <= 112. Floors unchanged.
  - Ratchet literals/floors re-pinned to live counts: DEN_UI 11->13, probe_den_window 44->45, CAPTURE_P5_FILTER 11->12 (established pattern per wave notes). Turret-tracking gate marker 14->15 (M7 pivot pin).
  - Texture cap refreshed via `make desktop-texture-cap` (stale stamp; gitignored sidecars only).
- **Run history (honest):** the serial suite was executed 6 times; attempts 1-2 died after gate 18 (harness process-group reaping despite nohup; then deterministic marker exit at turret-tracking), attempt 3 at probe_den_ui marker, attempt 4 at probe_den_window (real M4-branch probe failure above), attempt 5 reached the ratchet gate (72 gates, 4 string/literal problems), attempt 6 PASS. No gate was skipped or weakened to pass; every stop was diagnosed to a named marker/log above.
- Milestone commits M0-M10 are on `feat/sprint-wave-3`; bug ledger `docs/PR448_BUG_LEDGER.md` carries per-item dispositions (FIXED / PARTIAL / NOT REPRODUCED / NOT OBSERVED with evidence pointers). Remaining honest opens are presentation-depth items needing on-camera/Xvfb evidence (listed in the M9 addendum).

## Swarm audit addendum (2026-12-08, post-M10)

Five read-only lanes (UI/Den, world, gameplay, Steam ground truth, adversarial) verified HEAD `79b521ad`; reports in scratch `/tmp/tat2_pr448_audit/swarm_audit/reports/`. Fresh Xvfb parity captures at HEAD (24 shots, 0 shader/script errors) confirm the FIXED mechanisms render; three harness FAILs are expectation mismatches, not product defects: S01 expects a child WorldEnvironment in the directly-instantiated menu (backdrop uses its own SubViewport world), S02 expects a procedural `CandleFlame` node that is correctly suppressed where authored `NS_Candelabras_Flame` exists (loader `_authored_flame_near`), S07 expects `T_loadingScreen_1` while the port intentionally prefers authored 16:9 `T_loadingScreen_2` (KF032). Fixes landed in `0af7ca2` (loading-first PLAY, Den deco actor export, desk-lamp toggle, HUD slot live ownership, smoke aim gate, alarm-spot clearing, turret fire pivot origin, pickup grounding, lens-rain ceiling gate) with ledger corrections (#61 FIXED→PARTIAL fog half, #8/#16 seams, #10 replica scope, #38 body-pitch scope). Still honestly open: presentation-depth items needing human playtest (3P fall/portal, turret fade/blink, disable prompt, bottle raise anim) and appearance identities (#46/#50/#35/#67) — each pinned to an exact capture recipe in the lane reports.
- **Swarm2 (#67/#45/#37/#41 follow-up):** authored-truth lanes settled: #37 has NO authored yellow/fade (per-state colour select + flicker machinery only; intervals undumped → PORT_DECISION cadence); #41 IS authored (`[X] TURN OFF`, KF061, ST_Interactables PromptTurnOff) — implemented graded bulb-only alert + flicker + symmetric turn-off in `f6ce95c`. #45: authored sequence is crouch-toggle Downed + FinalKO spectator/teleport (no fall montage referenced; ABP_Combat prone clips exist) — implemented prone fall on 3P rig under temp elevated camera (reusing takedown precedent), authored 2.0 s hold; portal *opening animation* remains unproven (RespawnRitual VFX authored, no door animation in frames) and is not claimed. #67: A/B capture shows neither preset matches KF057 at current calibration (gloomy centre B/R 1.12, midnight 1.19 vs target 2.05); applied measured calibration (radiance target/cap for overcast, inscattering→Rayleigh-blended fog hue, fog affect 0.35 overcast in both apply paths, veil Rayleigh 0.15) — uniform-level hue now correct (fog (0.038,0.053,0.056), B>G>R) but centre patch still (41,46,47) vs KF (19,22,39): remaining delta is moon-halo/cloud terms at this azimuth. #67 stays PARTIAL by measurement. #46/#50/#35 identity captures at lane poses landed inside geometry (inconclusive frames); authored specs + toggle diffs (window group > modularsign pixels at storefront pose; no authored orb/sign-face exists) support lane conclusions: blank authored panels, 28 cm fixture, no authored gate orb.
- **Swarm2 identity captures v2 (world poses, exterior):** #46 SETTLED visually — at S10 street pose, hiding all 5 ModularSign instances (0.83% pixels) removes only the blank board stubs; MacNeish neon (separate SM mesh, mats Shader+Standard) persists untouched → lettering is authored geometry, ModularSign faces are blank MetalTile; no floating/rotated storey-scale signs reproduced. #50 SETTLED — near pose blows out (camera inside the detector frustum, 255s); far pose (z33) shows the authored LightBeam volumetric as a coherent soft beam between the two turrets landing on the ground; hiding cards/bulbs leaves the cone (volumetric quad, own material) → no stray 2 m tube/globe exists; fixture census (28 cm parts) stands. #35 SETTLED — gate facade frame shows no orb (generator parts only near gate); hiding ward meshes leaves the vertical streaks (transient VFX, grey-white, not purple geometry) → no orb/beacon mesh exists to remove; purple family remains the Slow-ward veil only.
- **Swarm2 #67 v3–v7 calibration series (measured centre patch vs KF057 (19,22,39) B/R 2.05):** v1 (41,47,46) → fog luminance floor 0.05→0.025 overcast + veil 0.15→0.10 → (40,44,45) → halo scaled by authored moon brightness (0.45→~0.24) → (37,41,42) → cloud alpha cap 0.54→0.30 (no change; wisp alpha not dominant) → horizon haze 0.55→0.18 in `horizon_haze_strength` → (37,41,42) → overcast bg-energy lift removed (inherited 1.0; probe pin scoped, clear-sky keeps 2.0) → (34,39,39) B/R 1.15. B now matches KF (39); R/G remain ~1.8x target — residual is the sum of small shader terms vs the unrecoverable cooked MI_VolumetricCloud graph. #67 remains PARTIAL by measurement; trend monotone across 7 iterations, no preset flip.
- **Swarm2 #67 v8–v9 (ablation-proven):** single-boot ablation at the KF057 pose attributed the centre patch: fog affect 0.35→0 moved (34,39,39)→(6,8,12); all shader terms together ≤2 pts; fog *colour* hue swaps moved ≤2 pts (energy-normalized). Two-axis sweep (affect × radiance) bracketed KF057 (19,22,39): a10_r700 (16,24,35) B/R 2.19, a13_r700 (19,27,36). Applied v9: overcast fog_sky_affect 0.35→0.10 (both apply paths), radiance target 0.07→0.325/cap 300→700 (overcast only); fog hue blend toward authored horizon (v8, `_color_of` fixed). Measured centre now **(16,24,34) B/R 2.12 vs KF057 (19,22,39) 2.05** — within ±5/channel. #67 upgraded PARTIAL→calibrated-at-pose; residual is per-channel ±5 tonemap noise class. Pins updated (probe_street_sky, T4-04) with sweep evidence.
- **Swarm2 #45/#37 evidence hardentening (extract forensics):** (a) #45 portal: `GC_RespawnRitual_SafeRoom_ActiveVFX.json` (extracted Steam dump) carries an authored `Timeline_Portal_Bounds` (TimelineLength 1.0) with three linear FloatCurves — 0→1 by 0.35 s, 0.1→1.0 over 0.35–0.7 s — driving portal bounds during the SafeRoom respawn cue; the port's respawn presentation implements the prone fall + authored 2.0 s hold, and the KF054/055/100 keyframes show no separate portal *mesh* opening (glyph/particle VFX arrival is the authored shape), so no portal-ramp mesh was invented. (b) #37: KF051 visual re-confirmed — alert presentation is red bulbs only with no beam/spot colour flood, matching the implemented contract; `BP_SecurityTurret.json` confirms authored `GetLightFlickerInterval`/`FlickerLight`/`FlickeringTimerHandle`/`ToggleLight` machinery and spot `D1E4FF`, but the interval *value* lives in compiled bytecode absent from the JSON dump (no numeric literal recovered), so the cadence remains a documented PORT_DECISION (0.22 s / dim 0.35), not authored fact.
