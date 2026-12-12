# REAP-COREMASS — RE dossier (level_loader / mission_controller / thief_character)

Date: 2026-12-12 · Worktree: `this worktree` · Branch `cycle6-reap-coremass` · HEAD `a79c7332` (verified `git rev-parse --short HEAD`).
Scope (read-only here except this dossier): `game/src/core/level_loader.gd` (12,086 lines), `game/src/missions/mission_controller.gd` (8,026), `game/src/player/thief_character.gd` (8,486). Line counts re-measured with `wc -l` — coordinator numbers confirmed exactly.

## Evidence availability (explicit)

| Source | In this worktree | Sibling evidence tree (read-only, cited paths) |
| --- | --- | --- |
| `extracted/json/**` | **ABSENT** (`ls extracted/json` → No such file). Not regenerated (per instructions). | Present at `extracted/json/**` (Maps, Gameplay, Character, MaterialLibrary, Art…). All `extracted/json/...` citations below refer to that sibling tree. |
| `game/data/generated/**` | Only `cloth_simulation.json` + `tables/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json` tracked. `.tatlevel.json` levels, `materials.json`, `scene_variants.json` etc. **ABSENT** here. | Present at `game/data/generated/levels/**` (Guildhall/OldManor/ThievesDen `*.tatlevel.json`). Cited as `sibling-generated` where used. |
| `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` | **ABSENT** here (`tools/ue4ss/` has only scripts). | Present at `tools/ue4ss/output/CXXHeaderDump/TAT.hpp` (14,341 lines) + sibling plugin headers (`DynamicIvyGen.hpp` etc.). All `TAT.hpp:<line>` citations verified against that file. |
| `docs/loop/cycle5/r2wave/INDEX.md` + `LEDGER.md` | Present here. | — |
| `game/data/expansion/*.json` | Present here (7 files: `audio_mix, briefing_overrides, content_overrides, coop_provenance, personal_spider, prep_skyline, st_port`). Not used as shipped evidence. | — |

Anything that could not be checked against the sibling trees is marked `STILL_UNVERIFIED` / `UNVERIFIABLE-ABSENT`. No extraction was run; no Ghidra was run; the three `.gd` files were not edited.

## Method (reproducible)

Census (per file):

```python
import re, pathlib
for p in ["game/src/core/level_loader.gd","game/src/missions/mission_controller.gd","game/src/player/thief_character.gd"]:
    lines = pathlib.Path(p).read_text(errors="ignore").splitlines()
    funcs = [(i+1, m.group(2)) for i,l in enumerate(lines)
             if (m := re.match(r"^\s*(static\s+)?func\s+([A-Za-z_]\w*)", l))]
    # end of func = next func start - 1 (EOF for last); span = end-start+1
    # anchor = nearest preceding contiguous comment block (walk up over blanks/# lines, ≤120 lines)
    #   containing "## Steam:" and/or "## Port-only"
```

Dead-function hunt: for every census function, `\b<name>\b` searched over **all 149 `game/src/**/*.gd`** files; definition line excluded. Zero-hit candidates re-checked over `game/**` + `tools/**` (`.gd/.py/.tscn/.tres`) including string-dispatch forms (`"name"`, `call("name")`, `has_method("name")`, `Callable(self,"name")`, `connect(`). Engine virtuals (`_ready/_process/_physics_process/_enter_tree/_exit_tree/_unhandled_input`) are Godot-dispatched and never counted dead on grep alone.

Headline census (re-measured, matches coordinator):

| File | Lines | Funcs (incl. `static func`) | `## Steam:` funcs | `## Port-only` funcs | Unanchored |
| --- | --- | ---: | ---: | ---: | ---: |
| `core/level_loader.gd` | 12,086 | 231 (62 static) | 27 | 204 | **0** |
| `missions/mission_controller.gd` | 8,026 | 190 (6 static) | 13 | 177 | **0** |
| `player/thief_character.gd` | 8,486 | 293 (8 static) | 72 | 221 | **0** |

Notes: every function carries exactly one anchor class (Steam XOR Port-only) in its preceding comment block; there are no zero-anchor functions. Raw `grep -c "## Steam:"` gives 28/13/74 because one Steam comment in `level_loader.gd` is a const header (`:73`, `LANDSCAPE_LAYER_TEX`, not a function) and two in `thief_character.gd` are continuation lines — function-level counts above are the correct denominators. Distinct `## Port-only:` texts: loader 6 (140× "port UE5 level builder…", 34× "port material binder…", 23× "port light-budget planner…", 3× lifecycle, 3× async entry, 1× entry); mission 23 (60× spawn/objective seam, 50× Den/Guildhall dressing, 29× helper seam, 8× environment, 8× run-state, 5× co-op glue, 11 singletons); thief 6 (182× composite/presentation helper, 31× test seam wrapper, 5× lifecycle, 1× shock, 1× damage, 1× stagger).

---

## (a) Per-file function census by subsystem

Groups are contiguous start-line bands (every function counted once). `Span lines` = sum of per-function spans (func start → next func start − 1); adjacent bands therefore tile the function mass. Data-source column gives the loader's actual input for that group (code `FileAccess` reads + sibling evidence), or `ABSENT/UNKNOWN` where the runtime input cannot be evidenced from this worktree.

### `game/src/core/level_loader.gd` — 231 funcs (27 Steam / 204 Port-only)

| Group | Lines (func starts) | Funcs | Steam | Port-only | Span lines | Data source (evidence) |
| --- | --- | ---: | ---: | ---: | ---: |---|
| L1 Material binder + helpers (`is_movable_runtime_mesh` → `get_material_for_ue`, incl. wet-ground/emissive/glass/beam) | 61–2398 | 46 | 0 | 46 | 2,338 | Runtime reads `res://data/generated/materials.json` (`level_loader.gd:955-962`), `mesh_materials.json` (`:970-977`), `mesh_materials_provenance.json` (`:990-1003`). All **ABSENT in this worktree**; sibling-produced. Shipped-side: extracted materials (e.g. `M_Landscape.json:217` — see L11). |
| L2 Sign / light-shaft / WorldGrid / skybox-mountain fixes | 2399–3089 | 19 | 6 | 13 | 691 | Steam funcs cite extracted meshes/materials (`SM_Guildhall_Sign`, WorldGrid, `/skybox/mountains/`). Port-only remainder consumes same extracted mesh/material DBs as L1. |
| L3 Mesh / collision / mirror / spline helpers (`_extract_override_materials` → `spline_shape_for`, `_find_first_mesh`, `_has_token`) | 3090–3716 | 25 | 0 | 25 | 627 | `.tatlevel.json` mesh rows + `mesh_materials.json` slot order (`level_loader.gd:2542,2809` comments). Generated tatlevels ABSENT here; sibling `Guildhall_Gameplay.tatlevel.json` has `meshes: 2742` rows (sibling-generated). |
| L4 Accumulator / scene-variants / spawn-group consumption (`_new_accumulator` → `_merge_actor_report`, incl. `_resolve_safe_room_links` STEAM, `load_scene_variants`, `apply_scene_variant_overrides`) | 3717–5029 | 28 | 9 | 19 | 1,313 | `res://data/generated/scene_variants.json` (`:4100-4101`, ABSENT here); `devices_runtime.json` (`:4971-4977`, ABSENT here); `.tatlevel.json` `actors[]/markers[]`. Shipped anchors: `UTATSpawnDataAsset::SpawnGroups` (`TAT.hpp:12678`) / `FTATSpawnGroup` (`TAT.hpp:2754`) — verified; `DA_Guildhall_SpawnData.json:9-61` SpawnGroups MinorLoot/MajorLoot/Throwables/AmmoRefill/EscapeRoutes (sibling extracted). |
| L5 Sublevel parse / draw-items / culling / roof / Den-window / collider (`_parse_sublevel_file` → `check_collider_budget`) | 5030–6964 | 30 | 0 | 30 | 1,935 | `.tatlevel.json` via `FileAccess` (`:5053-5059`); `LEVELS_RES_ROOT = "res://data/generated/levels/"` (`:10467`). Generated levels ABSENT here. Largest single function `_parse_sublevel_file` 5053–5800 (748 span lines). |
| L6 Fog volumes / periphery / draw-batch / merge cells (incl. `_build_landscapes_sync` 8092 STEAM — band corrected to 6965–8124: 21 funcs, 3 Steam, 1,160 span lines) | 6965–8124 | 21 | 3 | 18 | 1,160 | Fog: extracted `MI_LocalVolumetricFog_Outside_Preset_A` (Steam cites); sibling `Guildhall_LocalVolumetric.json:6` `BP_LocalFog_Volume`. Merge: tatlevel mesh rows. |
| L7 Curb ribbons + light planning/budget (`_build_one_curb_ribbon` → `_log_perf_census`) | 8125–9018 | 17 | 0 | 17 | 894 | tatlevel `lights[]` + spline rows; light-budget planner is port-side (shipped lighting baked/cooked per `:8795`). No Steam anchor in band. |
| L8 Finalize / decals / rect-lights / volumes / extras / Niagara spawn (`_finalize` → `_authored_flame_near`) | 9019–10362 | 12 | 4 | 8 | 1,344 | tatlevel `decals[]/rect_lights[]/volumes[]/niagara[]` (`niagara: 1134` rows in sibling Guildhall_Gameplay tatlevel). Steam: `_build_rect_lights` (9609), `_spawn_level_niagara` (9915, 418 span lines). |
| L9 GI fills / authored streaming / sync+async entries (`_build_post_process_gi_fills` → `load_sublevels_async`) | 10363–11045 | 13 | 0 | 13 | 683 | tatlevel `post_process[]` (0 rows in sibling Guildhall_Gameplay tatlevel) + level-instance graph (`level_instances: 0` there; PeripheryA has 4). Entry points `load_sublevels` (10649) / `load_sublevels_async` (10766). |
| L10 GC destructible layers / transforms / `_build_light` STEAM / Guildhall saferoom floor | 11046–11546 | 11 | 1 | 10 | 501 | tatlevel `gc[]/gc_leaves[]` (sibling Guildhall_Gameplay: `gc:1, gc_leaves:1`; PeripheryA: `gc:4`). Saferoom slab is self-labelled EXPANSION (`:11491`) — see §(b). |
| L11 Landscape masks / weighted materials / hole grid / build | 11547–12086 | 9 | 4 | 5 | 540 | Extracted `M_Landscape.json:217` ReferencedTextures (+ `:300-305` `T_GroundDirtC_D`) — code cite `:73-75` verified. tatlevel `landscapes[]` (0 rows in sibling Guildhall_Gameplay tatlevel; landscape lives in `Guildhall_Landscape` sublevel). |

Loader subsystem roll-up (task grouping):

- **Map loading** (L4-parse/L5/L9 entries + `_parse_sublevel_file`): data = generated `.tatlevel.json` (`res://data/generated/levels/<Map>/<Sublevel>.tatlevel.json`, `:10467-10468`) produced from sibling extracted `Maps/<Map>/*.json`. In this worktree every tatlevel path is **ABSENT** — consumers degrade (missing-file guards at `:5054`, `:10609`).
- **Placement** (L5 draw-items/cull/roof/Den-window + L10 GC): data = tatlevel `meshes[]/markers[]/actors[]`. Den-window split (`_add_den_window_split` :6461, `_clip_den_window_visual` :6554) is driven by tatlevel mesh paths (`thievesden_window`/`windowborder` tokens, `:5394,6401`), not by the dead `den_window_gap_spec` accessor (see §c).
- **Dressing** (L8 decals/rect/volumes + L2 fixes): data = tatlevel `decals[]/rect_lights[]/volumes[]` + extracted materials. `MAX_DECALS_PER_MAP=256` cap is port-side (`:578`).
- **Fog/weather/other** (L6 fog + L7 light budget + L11 landscapes): fog data = tatlevel `fog_volumes[]` (0 rows in sibling Guildhall_Gameplay tatlevel — fog lives in `Guildhall_LocalVolumetric` sublevel, whose extracted dump is `BP_LocalFog_Volume` actors, `:6` above). Weather itself is owned by `weather_profile.gd` (out of scope, read-only cross-ref).

### `game/src/missions/mission_controller.gd` — 190 funcs (13 Steam / 177 Port-only)

| Group | Lines (func starts) | Funcs | Steam | Port-only | Span lines | Data source |
| --- | --- | ---: | ---: | ---: | ---: |---|
| M1 Bootstrap / co-op glue / environment (`_ready` → `_apply_fallback_moon`) | 288–565 | 7 | 0 | 7 | 278 | Port lifecycle + NetManager/world-event seams (`:337-348` connects). No shipped UFunction counterpart (honest). |
| M2 Guildhall dressing fills (gate/road/car/street-car/ladder/macleod/sign/skyline/saferoom/foyer) | 566–1186 | 17 | 0 | 17 | 621 | **Hard-coded transforms** (see §b samples 2–6). Ladder trucks match authored data; light fills + clocktower placement do not (by design, KF16/KF17 dressing). |
| M3 `start_contract` STEAM + run clock + atmosphere/post-process | 1187–1902 | 7 | 1 | 6 | 716 | `GameData.get_contract_display/get_mission_plan` → `DT_Contracts_1_to_16.json` (sibling extracted, `:15-17` `Contract.Main.1` verified); sublevel list built at `:1851-1893` as literal `res://data/generated/levels/...` paths (ABSENT here) with `GameData.get_contract_sublevels/order` + `get_ftue_sublevels()` fallbacks. `start_contract` span 1187–1597 (411 lines). |
| M4 Thieves Den hub / map-table / window vista / ponder vista | 1903–3808 | 47 | 5 | 42 | 1,906 | Den interactables (`BP_ThievesDenExitDoorInteractable`, `BP_ContractJournalInteractable`, `BP_CompleteContract_Interactable`, `BP_HidingSpot_Telescope` — all verified present in sibling extracted). Window/ponder vistas are procedural replicas (samples 7–8). `toggle_telescope_ponder` STEAM (3376, 136 lines). |
| M5 Objectives / clues / personal quests | 3809–4734 | 30 | 3 | 27 | 926 | `GameData.missions_by_id/mission_durations/get_mission_plan` (generated from `DT_Contracts_1_to_16` + `DT_LootInfo_Quest.json` sibling); clue sets via `GameData.get_clue_set` (`CLS_Personal_Spider_01.json` verified). |
| M6 Player spawn + grounding helpers (`_spawn_player` → `_ground_spawn_node` family) | 4735–5336 | 11 | 0 | 11 | 602 | tatlevel `player_spawn_transforms` + SafeRoom links (loader L4). Fallback chain ends at literal `Vector3(0,2,0)` legacy (`mission_controller.gd:4891-4894`, counted `fallback_spawn_source="legacy"` — honest, not faked success). |
| M7 Guard/loot spawn / patrol assignment / loot tables/nav start | 5337–6359 | 20 | 1 | 19 | 1,023 | tatlevel markers + `loot_actors.json` (`:6195-6200`, ABSENT here) + `spawners.json` (`:6792`, ABSENT here); spawn groups via `GameData.get_spawn_data_groups` → `DA_*_SpawnData.json` (verified Guildhall). SmartObject exclusion at `:5400,5541-5555`. |
| M8 Nav clear / doors / devices / foyer lockdown / escape spawn / spawner content / pickups/civilians | 6360–6945 | 15 | 1 | 14 | 586 | `devices_runtime.json` (ABSENT here) via device layer; foyer ids `FOYER_WARD_ID/BEAM_ID/ALARM_ID` (`:67-69`) match sibling-generated actor names (sample 2). Vine pos is APPROX (`:70-78`). |
| M9 Smoke / process / respawn-extraction / finish / downed-respawn loop | 6946–8026 | 36 | 2 | 34 | 1,081 | Run state (`GameState` autoload, read-only cross-ref); respawn ritual values cited in-code to `GA_RespawnRitual_SafeRoom.json:477` / `..._SingleCharacter_Base.json:963` (both verified present in sibling extracted `Gameplay/Tools/PrimaryTools/AstralProjection/Abilities/RespawnRitual/`). Endgame STEAM `_start_endgame` (7184) → `ATATGameState::AuthorityStartEndgame` (`TAT.hpp:5077`, verified). |

### `game/src/player/thief_character.gd` — 293 funcs (72 Steam / 221 Port-only)

| Group | Lines (func starts) | Funcs | Steam | Port-only | Span lines | Data source / anchor family |
| --- | --- | ---: | ---: | ---: | ---: |---|
| T1 Steer / ready / tuning / capsule / climb-evidence / fall | 805–1744 | 35 | 8 | 27 | 940 | Generated `character_movement.json`/`fall_damage.json` (ABSENT here) + extracted BPs. `_steer_velocity` (816) is an admitted port lerp — header `:87-103` says shipped accel fields exist in `Engine.hpp:13135-13144` but the port steers by lerp; `GROUND_STEER_RATE=14.0` remains `STILL_UNVERIFIED`. Capsule/eye values verified vs `BP_Player_Thief_Spider.json:147,235`. |
| T2 Downed/health/revive + body build + input/crouch | 1745–2405 | 15 | 4 | 11 | 661 | `ATATCharacter` (`TAT.hpp:4560`), `DownedTemporaryEffect` (`:4580`), `HealthBlockPercentages` (`:4594`) — all verified. `_set_crouching` (2389) → `ForceCrouch` (`:4637`) — annotate candidate (§c). |
| T3 Tools / thief-vision / reticle / audio gait / light sector | 2406–2942 (+`is_thief_vision_active` 2943 STEAM) | 27 | 11 | 16 | 545 | `UTATToolSetComponent` (`TAT.hpp:13309,13320,13325`), `UTATThiefVisionSubsystem` (`:13121,13134`), `UTATReticleStateComponent` (`:12234`) — verified. |
| T4 `_physics_process` composite / ward-slow / shock / disguise-emit | 2943–3685 | 19 | 3 | 16 | 735 | Ward: `FTATWardZoneGameplayEffect` (`TAT.hpp:4194,4196`, verified). Shock composite explicitly has "no TAT.hpp shock class anchor verified" (`thief_character.gd:3609`) — correctly Port-only. `_physics_process` span 2990–3448 (459 lines) drives T5–T7 ticks. |
| T5 Wire hang/crank/zipwire + step-up/down + mantle/ledge | 3686–4604 | 20 | 6 | 14 | 919 | **GRAPPLE core**: `_try_spider_grapple` is in T8 (5430 STEAM), but hang/crank/step/mantle live here. Anchors: `UTATCharacterMovement` (`TAT.hpp:8799,8803 TryToAutoMantleDuringScramble`), `DAM_Mantle_*`/`DAM_LedgeGrab_*` extracted dirs (both verified present). |
| T6 Wall-climb tick / lean / disguise / lockpick standin / viewcone / damage | 4605–4994 | 11 | 2 | 9 | 390 | `UTATDisguiseComponent` (`TAT.hpp:9354`, verified). `_tick_wall_climb` (4620, 131 lines) is the main Port-only walk-climb body; evidence gather `_wall_climb_evidence` (1383 STEAM) feeds it. |
| T7 Interaction targeter / prompts / hold / steal-disguise | 4995–5361 | 18 | 13 | 5 | 367 | Densest Steam band: `UTATInteractionTargeterComponent` (`TAT.hpp:10271,10273,10291,10292` — verified class + `GetCurrentTarget/GetCurrentPrompt`). |
| T8 GRAPPLE + zipwire aim/validate/stun + sap/smoke/bottle/pickup/fairy-pick | 5362–5828 | 16 | 7 | 9 | 467 | **GRAPPLE**: `UTATAimAssistComponent` (`TAT.hpp:8331,8339 MaxVrilwireDistance` — verified), `BP_Hotwire_Tool_C::GetHotwireRange` (sibling Steam cite :5358). `_try_spider_grapple` (5430, 53 lines), `_apply_wire_stun_on_anchor` (5483). r2: no grapple/zipwire rows in any `agent_*.md` shard (grep 0) — native body `STILL_UNVERIFIED` beyond header fields. |
| T9 Dash / dodge / climb-down / HeightenedSenses / stagger / fairy deploy | 5829–6406 | 39 | 10 | 29 | 578 | GAS depth-1: `GA_Dash.json` (verified sibling `Gameplay/Defensive/Dash/`), `GA_ClimbDown.json` + `BP_ClimbDownPoint_Base.json` (verified), `UTATGameplayAbility_Dodge` (`TAT.hpp:9959`), `..._HeightenedSenses` (`:10000`), fairy `BP_PickpocketFairy_FollowActor.json` (verified) + `UTATPickpocketableComponent` (`:11418`). Stagger cluster (6142–6320) has no class anchor (see §b/§c). |
| T10 Takedown/blackjack + FP rig / gear crank / takedown presentation | 6407–7546 | 40 | 8 | 32 | 1,140 | `UTATCombatFunctionLibrary` (`TAT.hpp:9065 PerformStealthTakedown`, `:9077 FindStealthTakedownTarget`, `:9078 CanPerformStealthTakedownAgainst` — verified). `_physics_process`-adjacent presentation is port glue. |
| T11 FP hands / tool materials / procedural fallbacks / smoke trajectory / first-person update | 7547–8310 | 22 | 0 | 22 | 764 | BP meshes (`BP_Player_Thief_Spider.json` sibling) via loader `get_material_for_ue` string calls (`:3956,6672`). **MotionWarping gap**: `_motionWarpingComponent` is `TAT.hpp:4696` on `ATATCharacterAIBase` (class at `:4661`; getter `:4729`) — verified. Zero `MotionWarp` hits in all three scope files (grep). PLUGIN_AUDIT "proven on thief character" overstates the class context; the thief-side traversal anchor actually used is `UTATCharacterMovement:8803`. Current root-motion is hand-authored AnimationPlayer (`anim_notify.gd`, out of scope) — approximation, correctly not claimed. |
| T12 Public test seams (`test_*` / `get_test_*` / `is_test_*`) | 8311–8486 | 31 | 0 | 31 | 176 | Header `:8293-8307`: "Public test API for the M2 suite (`game/tests/test_m2_player.gd`)" — **that path does not exist in this worktree** (and `find game -name "test_*.gd"` = 0 files). 22 of 31 are named in the contract comment list; 9 Cycle-4 seams are not (see §c RISKY). |

Plugin-audit cross-checks (re-verified, not copied):

- **MotionWarping** (`docs/PLUGIN_AUDIT.md:359-366`): `TAT.hpp:4696 UMotionWarpingComponent* _motionWarpingComponent` confirmed; owning class is `ATATCharacterAIBase` (`:4661-4739`), getter `GetMotionWarpingComponent` (`:4729`). r2 `agent_071.md:29` independently tables an actor-ctor creating `MotionWarping` subobject at `0x144f8bcc0` (string: high / symbol: low). Port: zero warp code in scope files. Verdict stands (OPEN-RE-GAP), class-context caveat noted.
- **SmartObjects** (`PLUGIN_AUDIT:545-555`): `UTATSmartObjectComponent : USmartObjectComponent` at `TAT.hpp:12583` confirmed. Loader excludes defensive posts to `smart_objects[]` (`level_loader.gd:5591-5602`); mission never pools them (`mission_controller.gd:5400,5541-5555`). **Count re-verified**: sibling-generated Guildhall_Gameplay tatlevel markers with SmartObject class/name = **800**, OldManor_Gameplay = **907**; 800+907 = **1,707**, exactly the code comment / audit figure. Dispositioned-stub consistency holds.
- **DynamicIvyGen** (`PLUGIN_AUDIT:202-209`): sibling `DynamicIvyGen.hpp` `AMainIvyGen` (spline/arrow fields) confirmed; r2 `agent_086.md:66-68` tables `MainIvyGen` UClass stub `0x14603d5f0` + ctor `0x14603d7d0`. Scope files contain no `IvyGen`/`GenerateIvy` code (only foliage material tokens, e.g. `level_loader.gd:1518 _is_authored_foliage`). Placed `AMainIvyGen` params in maps: **not consumed** by loader (no `MainIvyGen` string in `level_loader.gd`). OPEN-RE-GAP stands.
- **GameplayAbilities / GAS** (`PLUGIN_AUDIT:258-264`): 803-claim not re-counted; class family verified (`UTATGameplayAbility_Dodge:9959`, `_DodgeTrigger:9966`, `_HeightenedSenses:10000`, `_Lockpick:10008`, `_ToggleTool:10090`, `_CycleEquippedTool:9920`, `_EquipToolByIndex:9978`, `_DispatchMeleeAttack:9926`). r2 `agent_060.md` covers GAS registration/giants only ("No nameable TAT gameplay function found in this slice", `:67`) — no native ability-body addresses there. Port depth-1 claim (`GA_Dash` cooldown gate, `thief_character.gd:5867-5882,5937`) is accurately labelled in-code.

---

## (b) DEAD / DUPLICATE hunt

### Zero-caller sweep

Method: `\b<name>\b` over all 149 `game/src/**/*.gd` (definition excluded), then re-check hits over `game/**`+`tools/**` (`.gd/.py/.tscn/.tres`) and string-dispatch patterns. Results: **37 candidates** by raw grep — 1 is a Godot engine virtual (`_enter_tree`, loader:892, live via `add_to_group` side effect), 9 are thief `test_*` seams, 1 is a Steam-anchored test-intent seam (`_use_pickpocket_fairy`), 2 are mission test seams, 24 are plain dead (see §c SAFE-CUT). No candidate appeared as a string literal, `call("…")`, `has_method("…")` target, `Callable(…)`, signal `connect`, or `.tscn` reference anywhere searched. Two near-misses corrected during verification: `stagger` (thief:6225) has comment-word hits but **no call** (`re \bstagger\s*\(` matches only its own definition) → dead; `cause_stagger_from_body_check` (6291) is called only by its own dead wrapper `_cause_stagger_from_body_check` (6304) → dead cluster (see Duplicates).

Dynamic-dispatch inventory in scope files (all checked against candidates): thief uses `has_method/call` for external seams (`apply_stagger` guard/ranged paths, `get_material_for_ue`, `interact`, `take_knockout`, audio/input) — none target a SAFE candidate except the internal `apply_stagger_default` string call at `thief_character.gd:6297-6298` (inside the dead `cause_…` cluster). Mission uses `Callable(self,"_on_foyer_beam_triggered")` (`:6537`) / `Callable(self,"_on_foyer_vine_shattered")` (`:6539`) — both live (wired). Loader `Callable` uses are `wall_query`/`on_file` parameters, never candidate names.

### Duplicated logic blocks (name both locations)

| # | Block | Locations | Proof |
| --- | --- | --- | --- |
| D1 | Stagger alias fan-out: six identical 1-line forwards to `apply_stagger(duration, source, variant)` | `thief_character.gd:6180 start_stagger`, `:6189 begin_stagger`, `:6198 _apply_stagger`, `:6207 _start_stagger`, `:6216 _do_stagger`, `:6225 stagger` | Body-identical (md5 `69ff0040`); all six zero-caller. |
| D2 | Stagger variant forwards: `apply_stagger_base` (:6234), `apply_stagger_aoe` (:6239), `apply_stagger_default` (:6244), `apply_stagger_fall_damage` (:6249, live), `apply_stagger_from_chain` (:6257) — each one line to `apply_stagger` with a fixed variant string | `thief_character.gd:6234-6261` | `base/aoe/from_chain` zero-caller; `default` referenced only as string inside dead cluster (:6297); `fall_damage` live at `:4962`. |
| D3 | `is_staggered` (:6281) ≡ `get_staggered` (:6286): identical bodies `return staggered or stagger_active` | `thief_character.gd:6281-6290` | Body-identical (md5 `885eee7f`); both zero-caller. |
| D4 | Wire-launch no-op pair: `_arm_wire_launch` (:2760) and `_tick_wire_launch` (:2766) with identical bodies (`_wire_launch_arming=false; _wire_launch_hold_sec=0.0`) | `thief_character.gd:2760-2768` | Body-identical; comment `:2754-2758` admits retention for "existing callers/tests" — but `_arm_` has **zero callers**; `_tick_` is live (`:3111`). |
| D5 | `_gc_owner_slot` (:11186) ≡ `gc_visuals_for` (:11046): identical 5-line owner-index lookups | `level_loader.gd:11046-11050` vs `:11186-11190` | Body-identical (md5 `ef0cafbc`); both live (mission calls `gc_visuals_for` via `:6305-6306`; `_gc_owner_slot` used internally in `_build_gc_layers`). Merge candidate for programmer, not a cut. |
| D6 | Dead body-check cluster: `cause_stagger_from_body_check` (:6291) + wrapper `_cause_stagger_from_body_check` (:6304) + `apply_stagger_to` (:6309) re-implement the same `has_method("apply_stagger")→call` dispatch already done inline at `:5499-5500` (wire stun) and by external callers `guard_ai.gd:1090-1091`, `ranged_attack.gd:172-173` | `thief_character.gd:6291-6320` vs `:5499-5500` | String-call form duplicated 3×; cluster zero-caller (see above). |

No other body-identical function pairs exist in the three files (full-file md5 sweep).

### Dressing/placement samples vs extracted/sibling-generated data (≥10)

Sibling-generated tatlevels below are `game/data/generated/levels/**` (evidence only; absent here). Extracted citations are the sibling `extracted/json/**` tree.

| # | Placement (code) | Evidence check | Verdict |
| --- | --- | --- | --- |
| 1 | Ladder trucks: `mission_controller.gd:793-800` C_1 `(68.5646,18.583,-22.2639)` ext 5.8 m; C_3 `(-1.0,18.7,69.2077)` ext 4.0 m | Extracted `Guildhall_PeripheryA.json:58222` `LadderExtension: 580.0` (C_1 block `:58233-58322`); sibling-generated PeripheryA tatlevel actors: C_1 pos `[68.5646,18.583,-22.2639]`, C_3 pos `[-1.0,18.7,69.2077]`; 4× `SM_Automobile_Truck_Ladder` mesh rows. | **CONSISTENT** (580 cm→5.8 m, 400 cm→4.0 m). Caveat: code hard-codes values instead of reading tatlevel `actors[]` — drift risk, not contradiction. |
| 2 | Foyer lockdown ids `mission_controller.gd:67-69`; vine `FOYER_VINE_POS (30.70,28.0,-47.1)` (`:77`) | Sibling-generated Guildhall_Gameplay tatlevel actors: `BP_WardZone_Blocker_C_31` pos `[31.1979,28.0,-41.9796]`; `BP_Detector_LightBeam_C_117` `[30.8642,29.7538,-58.743]`; `BP_MagicAlarm_LongRange_Narrow_C_38` `[32.5305,34.4717,-54.82]` — ids match. Code `:70-76` admits `APPROX_PLACEMENT`: Kismet `BP_OneWayBarrier` spawn transform not in dump. | Ids **CONSISTENT**; vine transform **STILL_UNVERIFIED-APPROX** (self-labelled, anchored to measured door cluster). |
| 3 | Guildhall saferoom floor slab `level_loader.gd:11475-11476,11485-11532` at `(126.0,18.52,-10.43)` 8×0.2×8 m | Code `:11491-11492`: "EXPANSION (04-41): invented safe-room slab geometry — no authored mesh backs this node". Sibling check: 0 meshes at that pos in Guildhall_Gameplay tatlevel (214 PeripheryA meshes within 10 m box are urban walls, e.g. `SM_Urban_Ext_Corner_2x6` at `[129.9544,31.5,-10.5209]`). | **CONTRADICTS-BY-ABSENCE / invented geometry**, self-labelled EXPANSION. Lead decision: keep-as-expansion (needs `PORT_DECISION` justification per owner rule) or cut. Not Steam-anchorable. |
| 4 | Gate/road/car fill lights `mission_controller.gd:571` (11.5,23,92), `:584` (10,27,46), `:598` (80,20,18), `:620-621` (±52 z), `:653-654` car headlights | Sibling-generated Guildhall_Gameplay tatlevel `lights: 549` rows: within 15 m — gate lamp **0**, fence lamp 5 (authored practicals ~5 m away, different pos/energy), ornate 3 (nearest 13.2 m), car headlights **0**. Code comments (`:608-645`) admit dressing, deliberately not registered with `light_probe`. | **INVENTED LIGHTS** (KF16 dressing added atop authored set). RISKY cut (visual regression risk), not safe-cut. |
| 5 | Skyline clocktower `mission_controller.gd:1006-1028`: `SM_DistantTowerA` at `(10,20,-120)`, scale 2.6 | Sibling-generated Guildhall_Gameplay + PeripheryA tatlevels: **0** `DistantTower` mesh rows in either. Mesh/mat paths are authored (`/Game/Art/Environment/Skybox/Buildings/...`); placement is code-invented. `Guildhall_SkyboxGeo` tatlevel not checked. | **PLACEMENT UNVERIFIABLE-ABSENT** (checked sublevels) / `STILL_UNVERIFIED` overall. |
| 6 | Street car root `mission_controller.gd:760` `(19.0,18.5304,66.3382)`, lens target `:691` `(17.93,19.88,66.41)` | Internal consistency only. Comment `:637-639` references authored car-underpass sublevel (`Facade_Apartment_CarUnderpass.json` exists in sibling `Maps/Guildhall/` listing); its transform was **not** verified here. | **UNVERIFIABLE** (not checked against CarUnderpass dump). |
| 7 | Den window vista procedural replica `mission_controller.gd:2733 _spawn_den_window_vista` (moon `outward*38.0` `:2767`, blocks `:2785`, wedge `:2801`) | Authored moon exists: sibling extracted `ThievesDen_Geo.json:1285-1317` `BP_MoonShape_C_0` (`SM_Shape_Sphere` mesh via `:1299`). Loader hides authored moonshape billboards (`level_loader.gd:3830 moonshape_hidden`, `:5855 _is_moonshape_mesh`); mission rebuilds a procedural moon/rooftops/cheese. Code `:2712-2731` admits "procedural replica", sizes "framed from KF05". | **DUPLICATE-REPLICA** of authored content. RISKY (both halves must change together). |
| 8 | Ponder vista `_spawn_ponder_vista` `mission_controller.gd:3149` (sky disc `:3181`, glow `:3225`, cheese wheel `:2998,3331`) | Authored cheese kit `BP_CoolThing_C_1` cited in-code `:2721-2722` (UE cm `(-1668.9495,27900.438,5110.168)`); procedural rebuild sizes from KF05 frame math (`:2725-2727`). | **DUPLICATE-REPLICA**, authoring values `STILL_UNVERIFIED` against the dump. |
| 9 | Beam cards `level_loader.gd:22-36` header (330 cards: Guildhall 134 + Old Manor 196; slot-2 scale 24.5–236.9539) + `beam_card_transform` (:11340) | Sibling-generated Guildhall_Gameplay tatlevel contains 536 `SM_LightBeam` string occurrences (mesh+material rows mixed — counting method differs from code's card count). Transform math itself not re-derived here. | **UNVERIFIED-COUNT** — needs a mesh-row recount before any contradiction claim. Header's column analysis is detailed but not independently re-proven here. |
| 10 | Landscape layer textures `level_loader.gd:76-82` (`GroundA→T_GroundDirtC_D` etc.) | Sibling extracted `M_Landscape.json:217` `"ReferencedTextures"`, `:300-301` `T_GroundDirtC_D`, `:304-305` `T_GroundDirtC_N` — matches code cite `:73-75` (`:217,1663`). | **CONSISTENT**. |
| 11 | Spider capsule/eye `thief_character.gd:64-65,72-73` (half-height 0.89 m, radius 0.32 m; eye 77.875 cm) | Sibling extracted `BP_Player_Thief_Spider.json:147` `"CapsuleHalfHeight": 89.0`, `:235` `"BaseEyeHeight": 77.875`, `:256` again 89.0. | **CONSISTENT**. |
| 12 | Spawn-group clamp `level_loader.gd:4862` / `mission_controller.gd:6817` vs authored groups | Sibling extracted `DA_Guildhall_SpawnData.json:9-61`: `MapVariation.SpawnGroup.MinorLoot/MajorLoot/Throwables/AmmoRefill/EscapeRoutes…`. Class/struct `TAT.hpp:12678/2754` verified. | **CONSISTENT**. |
| 13 | SafeRoom↔PlayerStart links `level_loader.gd:3852` (Steam `:6031/:5561`) | Sibling extracted `Guildhall_Gameplay.json:266885+` `TATSafeRoomPlayerStart_0…17` (TATPlayerStart class objects). | **CONSISTENT** (existence). Pairing rule itself is port logic over authored records. |
| 14 | Fog volumes `level_loader.gd:6965-7041` | Sibling extracted `Guildhall_LocalVolumetric.json:6,49,93,136` `BP_LocalFog_Volume` actors (BlueprintGeneratedClass `/Game/Art/Environment/Weather/LocalVolumetricFog/BP_LocalFog_Volume`). | **CONSISTENT** (class-level). Per-volume override predicate (`MI_LocalVolumetricFog_Outside_Preset_A`) not re-verified row-by-row. |
| 15 | SmartObject defensive-post exclusion `level_loader.gd:5591-5602` (claims 1,707) | Recounted in sibling-generated tatlevels: Guildhall_Gameplay 800 + OldManor_Gameplay 907 = **1,707**. | **CONSISTENT — exact**. |

---

## (c) CUT LIST

All line ranges are census spans (func start → next func start − 1, includes trailing blanks/comments of the block). "Proof: zero callers" means the §(b) sweep result. Nothing below was cut by this dossier — programmer applies after lead verification.

### SAFE-CUT — zero callers, no dynamic refs (25 functions, 218 span lines)

| Function | File:lines | Span | Proof | Consumer analysis |
| --- | --- | ---: | --- | --- |
| `cleanup_roughness_cache` | `level_loader.gd:906-916` | 11 | Zero callers in `game/src` (149 files) + `game/**`/`tools/**` re-check. Body is one `_roughness_global_cache.clear()`; the live teardown path already clears at `:929` (`_exit_tree`). | Comment `:902-905` claims a probe/test hook for out-of-tree loaders — no such caller exists in either searched tree. Lead: confirm no out-of-tree probe before cutting; evidence says safe. |
| `den_window_gap_spec` | `level_loader.gd:6416-6433` | 18 | Zero callers anywhere searched. Pure accessor over `DEN_WINDOW_*` consts; live Den-window split uses `_add_den_window_split`/`_clip_den_window_visual` directly. | No consumers. |
| `_select_lights` | `level_loader.gd:8783-8795` | 13 | Zero callers. One-line wrapper forwarding to `plan_light_selection(...)["selection"]` (`:8789`); planner itself is live. | No consumers. |
| `_level_color` | `mission_controller.gd:1776-1790` | 15 | Zero callers. Unguarded `arr[0..2]` indexing (would crash on short arrays) — dead and fragile. | No consumers. |
| `get_den_lookat_card` | `mission_controller.gd:2594-2602` | 9 | Zero callers. HUD receives the card via push (`_refresh_den_lookat_card` → `hud.call("set_den_lookat_card",…)` `:3703-3704`); getter unused. | No consumers. |
| `is_npr_effect_active` | `thief_character.gd:2472-2476` | 5 | Zero callers (setter `set_npr_effect` is live at `:2080`; getter never read). | No consumers. |
| `is_snn_effect_active` | `thief_character.gd:2477-2481` | 5 | Zero callers (cf. `ose_renderer.gd:122 set_snn_effect` is a different class's method). | No consumers. |
| `_reticle_hints` | `thief_character.gd:2865-2869` | 5 | Zero callers. One-line forward to `get_active_reticle_state().get("hints")`; Steam-anchored sibling at `:2869` is the live path. | No consumers. |
| `ward_slow_remaining` | `thief_character.gd:3596-3609` | 14 | Zero callers. `ward_zone.gd:641-642` drives `apply_ward_slow` (live, Steam `:3548`); remaining-time getter never read. | No consumers. |
| `is_shocked` | `thief_character.gd:3651-3656` | 6 | Zero callers. Shock state read internally via `shock_seconds_remaining` elsewhere. | No consumers. |
| `fairy_travel_time` | `thief_character.gd:5824-5828` | 5 | Zero callers. Pure arithmetic over `FAIRY_SPEED/FAIRY_LIFE`; fairy travel computed in `pickpocket_fairy.gd` (out of scope). | No consumers in searched trees. |
| `start_stagger` | `thief_character.gd:6180-6188` | 9 | Zero callers; body identical to 5 siblings (D1). Live entry is `apply_stagger` (external string calls `guard_ai.gd:1090-1091`, `ranged_attack.gd:172-173`, `thief_character.gd:5499-5500`). | No consumers. |
| `begin_stagger` | `thief_character.gd:6189-6197` | 9 | As above (D1). | No consumers. |
| `_apply_stagger` | `thief_character.gd:6198-6206` | 9 | As above (D1). | No consumers. |
| `_start_stagger` | `thief_character.gd:6207-6215` | 9 | As above (D1). | No consumers. |
| `_do_stagger` | `thief_character.gd:6216-6224` | 9 | As above (D1). | No consumers. |
| `stagger` | `thief_character.gd:6225-6233` | 9 | No call site (`\bstagger\s*\(` matches definition only; other hits are comment words). D1 sibling. | No consumers. |
| `apply_stagger_base` | `thief_character.gd:6234-6238` | 5 | Zero callers (D2). | No consumers. |
| `apply_stagger_aoe` | `thief_character.gd:6239-6243` | 5 | Zero callers (D2). Note `ranged_attack.gd` reaches the "aoe" variant via `apply_stagger(…, "aoe")` directly, not via this wrapper. | No consumers. |
| `apply_stagger_from_chain` | `thief_character.gd:6257-6264` | 8 | Zero callers (D2). | No consumers. |
| `_end_stagger` | `thief_character.gd:6276-6280` | 5 | Zero callers; wrapper over live `end_stagger` (`:6265`, called at `:1771,:3035`). | No consumers. |
| `is_staggered` | `thief_character.gd:6281-6285` | 5 | Zero callers; identical to `get_staggered` (D3). Internal reads use `staggered or stagger_active` directly (`:1695,3032,3338`). | No consumers. |
| `get_staggered` | `thief_character.gd:6286-6290` | 5 | Zero callers (D3). | No consumers. |
| `_cause_stagger_from_body_check` | `thief_character.gd:6304-6308` | 5 | Zero callers; wrapper over `cause_stagger_from_body_check` (itself only called by this wrapper — see RISKY cluster). | No consumers. |
| `apply_stagger_to` | `thief_character.gd:6309-6328` | 20 | Zero callers; duplicates inline dispatch at `:5499-5500` (D6). | No consumers. |

SAFE total: **25 functions / 218 span lines** (loader 3/42, mission 2/24, thief 20/152).

### RISKY / KEEP-WITH-PROOF — do not cut without lead/test-lane confirmation

| Function/block | File:lines | Span | Why risky |
| --- | --- | ---: | --- |
| `_enter_tree` | `level_loader.gd:892-905` | 14 | **KEEP.** Godot engine virtual (dispatched by frame); body registers `level_loader` group + roughness refcount (`:893-899`). Grep-zero is expected and meaningless. |
| `set_test_spawn_pos` | `mission_controller.gd:7131-7140` | 10 | Test/QA seam setter (`_run_spawn_pos/_run_spawn_yaw`). Zero callers in-tree, but name + shape match the thief test-seam pattern; external QA harness may call it. Keep until test lane confirms absence. |
| `debug_knockout_for_test` | `mission_controller.gd:7594-7605` | 12 | Test seam into `_enter_respawn_loop`. Same disposition as above. |
| `_use_pickpocket_fairy` | `thief_character.gd:6329-6335` | 7 | Steam-anchored tap entry; comment `:6323-6325` says "retained for direct-drive probes/tests". Normal play reaches `_deploy_fairy_now` via hold (`_tick_fairy_hold`). Keep unless probes confirmed gone. |
| 9 Cycle-4 test seams: `test_scramble_settings_for` (8317), `test_try_climb_down_point` (8322), `test_end_climb_down` (8327), `test_apply_wire_stun` (8332), `test_wire_length_for_rank` (8337), `test_try_ledge_grab` (8342), `test_release_ledge_grab` (8347), `test_wall_climb_speeds_for` (8352), `test_wall_climb_surface_name_for` (8358) | `thief_character.gd:8317-8363` | 47 | Zero callers **and** absent from the M2 contract list in the block header (`:8299-8307`); `game/tests/` does not exist in this worktree and no `test_*.gd` exists under `game/`. The other 22 seams in T12 have comment-list hits only (also no callers in-tree). Risk: the w4r-m2-tests lane may resurrect the suite. Keep-blocked pending test-lane verdict; if confirmed gone, whole T12 (31 funcs/176 lines) becomes safe-cut. |
| `_arm_wire_launch` | `thief_character.gd:2760-2765` | 6 | Zero callers; intentional no-op seam per `:2754-2758`. Its twin `_tick_wire_launch` (2766) **is live** (`:3111`). Cutting `_arm_` alone is low-risk but contradicts the stated retention reason — lead call. |
| Dead-cluster remainder: `cause_stagger_from_body_check` (6291, 10 lines by span to 6303) + `apply_stagger_default` (6244, 5 lines) | `thief_character.gd:6244-6248,6291-6303` | 15 | `cause_…` is called only by dead `_cause_…` (SAFE above); `apply_stagger_default` is referenced only as a string inside `cause_…` (`:6297-6298`). Cuttable **only together with** the SAFE cluster in one change; cutting the wrapper alone strands both. `guard_ai.gd:1089` comment cites authored `GA_CauseStaggerFromBodyCheck` — semantics belong to guard melee, not to this dead helper. |
| Invented-light dressing blocks (M2 light fills) | `mission_controller.gd:566-645` (`_add_guildhall_gate_fills`, `_add_guildhall_road_fills`, `_add_guildhall_car_lights`) | 111 | Not a safe cut: live-called (`:549-551`), visually load-bearing (KF16), deliberately unregistered from `light_probe`. Contradicts authored light set by addition (sample 4) — disposition is a look/expansion decision for lead, with frame-diff evidence, not a grep cut. |
| Den procedural vistas (window + ponder) | `mission_controller.gd:2733-2847,3149-3366` | 333 | Live-called (`:1980,3463`); duplicate authored moon/cheese (samples 7–8). Requires loader+mission coordinated change (un-hide authored billboards). RISKY. |
| Guildhall saferoom slab | `level_loader.gd:11485-11532` | 48 | Self-labelled EXPANSION (`:11491`). Under owner rule, expansion content may carry `PORT_DECISION`; under cut-beats-keep it needs lead justification. Not a grep cut (live via `_finalize` path). |
| KEEP-WITH-PROOF (live, cited for programmer): `apply_stagger` (6151) — external string calls `guard_ai.gd:1090-1091`, `ranged_attack.gd:172-173`; `apply_stagger_fall_damage` (6249) — called `:4962`; `end_stagger` (6265) — called `:1771,:3035`; `_tick_wire_launch` (2766) — called `:3111`; `_gc_owner_slot`/`gc_visuals_for` pair (D5) — both live, merge-don't-cut; `plan_light_selection` (8588) — live planner behind dead `_select_lights` wrapper. | | | |

Not cut candidates despite Port-only status: `_steer_velocity` (816, live `:3347`, admitted port lerp), `_physics_process`/`_process` composites (engine-dispatched), the T12 test block as a whole (see above), and all M2/M4 dressing (live-called; disposition via lead evidence, §b samples).

### ANNOTATE candidates — pin these `## Steam:` anchors verbatim (26)

Each row: replace the function's existing `## Port-only:` line(s) with the exact text below (bodies unchanged). All `TAT.hpp` lines verified in sibling dump; all extracted paths verified present in sibling tree.

| # | Function (file:line) | Exact anchor text to apply |
| --- | --- | --- |
| 1 | `_apply_tuning` (`thief_character.gd:1127`) | `## Steam: UTATCharactersMetadata (TAT.hpp:8858); DA_CharactersMetadata LoadoutSlotBlocks (extracted/json/Character/Player/DA_CharactersMetadata.json); CT_PlayerStats curves (extracted/json/Gameplay/Tuning/CT_PlayerStats.json) — defaults port-side` |
| 2 | `_load_traversal_tuning` (`thief_character.gd:1196`) | `## Steam: BP_Player_Base/Thief_Spider CharMoveComp (extracted/json/Character/Player/BP_Player_Base.json; BP_Player_Thief_Spider.json:147 CapsuleHalfHeight) — traversal binds port-side` |
| 3 | `_load_wire_tuning` (`thief_character.gd:1216`) | `## Steam: UTATAimAssistComponent MaxVrilwireDistance (TAT.hpp:8339) — wire binds port-side` |
| 4 | `wire_length_for_rank` (`thief_character.gd:1234`) | `## Steam: CT_WireLength curve (extracted/json/Gameplay/Tools/PrimaryTools/Hotwire/CT_WireLength.json) — rank read port-side` |
| 5 | `_set_crouching` (`thief_character.gd:2389`) | `## Steam: ATATCharacter ForceCrouch (TAT.hpp:4637) — crouch capsule toggle port-side` |
| 6 | `_use_disguise` (`thief_character.gd:2736`) | `## Steam: UTATDisguiseComponent (TAT.hpp:9354); ATATCharacter _disguiseComponent (TAT.hpp:4611) — disguise toggle port-side` |
| 7 | `disguise_drain_rate` (`thief_character.gd:4790`) | `## Steam: UTATDisguiseComponent (TAT.hpp:9354) — drain rate port-side` |
| 8 | `apply_guard_viewcone_disguise_decay` (`thief_character.gd:4898`) | `## Steam: UTATDisguiseComponent (TAT.hpp:9354) — viewcone decay port-side` |
| 9 | `take_damage` (`thief_character.gd:4943`) | `## Steam: ATATCharacter (TAT.hpp:4560); FTATDisguiseIntegrityReductionDataRow (TAT.hpp:1053) — damage-to-integrity port-side` |
| 10 | `_is_carrying` (`thief_character.gd:5829`) | `## Steam: GA_Dash_C blocked tags (extracted/json/Gameplay/Defensive/Dash/GA_Dash.json) — carry gate port-side` |
| 11 | `_use_dash` (`thief_character.gd:5883`) | `## Steam: GA_Dash_C (extracted/json/Gameplay/Defensive/Dash/GA_Dash.json); UTATStaminaAttributeSet Stamina (TAT.hpp:12780) — dash port-side` |
| 12 | `_end_climb_down` (`thief_character.gd:6054`) | `## Steam: GA_ClimbDown (extracted/json/Gameplay/Traversal/ClimbDown/GA_ClimbDown.json) — descent end port-side` |
| 13 | `_find_nearest_guard` (`thief_character.gd:6407`) | `## Steam: UTATCombatFunctionLibrary FindStealthTakedownTarget (TAT.hpp:9077) — nearest-target port-side` |
| 14 | `_build_first_person_rig` (`thief_character.gd:6610`) | `## Steam: BP_Player_Thief_Spider first-person meshes (extracted/json/Character/Player/BP_Player_Thief_Spider.json) — rig build port-side` |
| 15 | `load_scene_variants` (`level_loader.gd:4097`) | `## Steam: UTATSceneSetAsset (TAT.hpp:12407); UTATSceneVariantConfig (TAT.hpp:12418) — variant records port-side` |
| 16 | `select_scene_variants_from` (`level_loader.gd:4132`) | `## Steam: UTATSceneVariantUtils (TAT.hpp:12430); UTATSceneVariantConfig (TAT.hpp:12418) — selection port-side` |
| 17 | `apply_scene_variant_overrides` (`level_loader.gd:4225`) | `## Steam: ATATSceneVariantActorSet (TAT.hpp:6037); UTATSceneVariantConfig (TAT.hpp:12418) — overrides port-side` |
| 18 | `light_record_accepted` (`level_loader.gd:5030`) | `## Steam: authored light records over extracted .tatlevel.json — light-record gate port-side` |
| 19 | `light_record_key` (`level_loader.gd:5043`) | `## Steam: authored light records over extracted .tatlevel.json — light-record key port-side` |
| 20 | `_spawn_clues` (`mission_controller.gd:4134`) | `## Steam: BP_Readable_ClueSpawner_Guildhall_C (extracted/json/Gameplay/Clues/Spawners/BP_Readable_ClueSpawner_Guildhall.json) — clue spawn port-side` |
| 21 | `_spawn_player` (`mission_controller.gd:4735`) | `## Steam: ATATPlayerStart (TAT.hpp:5561); ATATSafeRoomPlayerStart (TAT.hpp:6031) — spawn port-side` |
| 22 | `_spawn_guards` (`mission_controller.gd:5397`) | `## Steam: ATATCharacterSpawner (TAT.hpp:4764); UTATSpawnerComponent (TAT.hpp:12715) — guard spawn port-side` |
| 23 | `_spawn_loot_and_quest` (`mission_controller.gd:5861`) | `## Steam: UTATSpawnDataAsset::SpawnGroups (TAT.hpp:12678) / FTATSpawnGroup (TAT.hpp:2754) — loot wave port-side` |
| 24 | `_spawn_escape` (`mission_controller.gd:6666`) | `## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json); FTATEscapePointOpenState (TAT.hpp:1161) — escape spawn port-side` |
| 25 | `_on_player_downed_started` (`mission_controller.gd:7483`) | `## Steam: ATATCharacter DownedTemporaryEffect (TAT.hpp:4580) — downed handling port-side` |
| 26 | `_setup_mission_objectives` (`mission_controller.gd:3886`) | `## Steam: DT_LootInfo_Quest (extracted/json/Gameplay/Loot/Data/DT_LootInfo_Quest.json); DT_Contracts_1_to_16 (extracted/json/Gameplay/Quests/DT_Contracts_1_to_16.json) — objectives port-side` |

Explicit non-annotates (keep Port-only; pinning Steam: would be fabrication): `_steer_velocity` (admitted port lerp, `thief_character.gd:87-103`); `apply_shock`/`_play_shock_montage` (no verified class anchor, `:3609`); stagger cluster T9 (in-code admission `:6150`); `_build_guildhall_saferoom_floor` (EXPANSION `:11491`); `_physics_process`/`_process`/`_ready` lifecycle composites; all T12 test seams.

## Gaps carried forward (STILL_UNVERIFIED)

- Grapple/zipwire native bodies: header fields verified (`TAT.hpp:8339` family); no r2 shard rows (grep 0 across `agent_*.md`). Warp-target semantics vs AnimBP: unproven (MotionWarping `TAT.hpp:4696` on `ATATCharacterAIBase`).
- `GROUND_STEER_RATE` native default: fields exist, defaults not in dump (in-code `STILL_UNVERIFIED`, `thief_character.gd:97-103`).
- Foyer vine Kismet transform + contact dwell: in-code `STILL_UNVERIFIED` (`mission_controller.gd:70-84`).
- Clocktower/street-car placements: `UNVERIFIABLE-ABSENT` in checked sublevels (samples 5–6); SkyboxGeo/CarUnderpass dumps not checked here.
- Beam-card count (330 claimed vs 536 raw occurrences): counting-method mismatch, needs mesh-row recount (sample 9).
- Herd check: `DenWindowVista`/ponder replicas vs authored billboards require a loader+mission joint change; no evidence here decides the look.

## Verification performed by this dossier

- `wc -l`: 12,086 / 8,026 / 8,486 — matches coordinator inventory exactly.
- Census script (§Method) run on live files; Steam/Port-only/unanchored = 27/204/0, 13/177/0, 72/221/0.
- Zero-caller sweep over 149 `game/src/**/*.gd` + re-check over `game/**`/`tools/**`; duplicate-body md5 sweep over all 714 functions.
- `TAT.hpp` spot-verified (sibling dump): `:2754,4194-4196,4463,4560,4580,4594,4601,4603,4637,4639,4658,4696,4708,4764,5077,5561,6031,6037,8325-8352,8799,8803,8858,9065-9078,9354,9959,9966,10000,10008,10090,10271-10292,1161,12234,12407,12418,12430,12678,12715,12780,13121-13134,13309-13325` — all present as cited.
- Sibling extracted/sibling-generated spot-checks: samples 1–15 (§b), including exact SmartObject recount 800+907=1,707.
- Not verified (no claim made): compile/style (no code changed); full tatlevel↔code parity; SkyboxGeo/CarUnderpass transforms; beam-card recount.

## Programmer execution

Date: 2026-12-11 · Scope edited only: `level_loader.gd`, `mission_controller.gd`, `thief_character.gd` (+ this section). No commit.

- Cuts applied (27): level_loader 3 (`cleanup_roughness_cache`, `den_window_gap_spec`, `_select_lights`); mission_controller 2 (`_level_color`, `get_den_lookat_card`); thief_character 22 (20 SAFE-CUT + cluster `apply_stagger_default`, `cause_stagger_from_body_check`). Keeps verified present: `apply_stagger`, `apply_stagger_fall_damage`, `end_stagger`, `_tick_wire_launch`, `_arm_wire_launch`, `_use_pickpocket_fairy`, `get_active_reticle_state`, loader `_enter_tree`/`plan_light_selection`/`_add_den_window_split`. H-M13 block at thief stagger cluster reduced to 2 lines stating aliases cut as zero-caller.
- Annotations applied (26): level_loader rows 15–19 (5), mission_controller rows 20–26 (7), thief_character rows 1–14 (14). 18 long anchors wrapped by `gdstyle fmt` (text unchanged).
- Lines (before → after, `wc -l`): level_loader 12,086 → 12,045 (−41); mission_controller 8,026 → 8,009 (−17); thief_character 8,486 → 8,334 (−152); total −210.
- Import (once, fresh tree): `tools/godot_locked.sh --headless --path game --import` → `[ DONE ] update_scripts_classes`, `[ DONE ] reimport`, `[ DONE ] loading_editor_layout`.
- Compile after each file (absolute script path per `check_scripts_compile.gd:5-7`; the relative `tools/check_scripts_compile.gd` form resolves to missing `res://tools/...`): each run `scripts checked: 395, broken: 0`, exit 0 — level_loader, mission_controller, thief_character, and again after `gdstyle fmt`.
- gdstyle: `gdstyle fmt --check --diff` showed 19 hunks, all inside touched regions (scoped, no explosion); applied `gdstyle fmt` to the 3 files, then `gdstyle fmt --check` → `3 files already formatted.`
- `git diff --stat` (3 code files): `3 files changed, 50 insertions(+), 260 deletions(-)` (level_loader 57, mission_controller 45, thief_character 208 changed lines).
