# TEAM 10 DOSSIER — Audio, VFX, Materials, Weather, GAS, Data Pipeline, Dead-Code Court (Wave 1, READ-ONLY)

HEAD `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` · 2026-12-11 · Method: read-only greps + python JSON reads only.
No Godot/Ghidra/game/`drive.sh`/`make normalize` run by this team — anything needing them is **not verified**.
Standing docs read: `docs/loop/cycle5/CYCLE_5_PROGRAM.md`, `docs/loop/CYCLE_4_STATE.md`,
`docs/loop/dump2/unparsed86.md` + `static_gaps.json`, `Makefile` NORMALIZERS `:142-150` + extract stages `:85-108`.

Census cross-check this wave: `extracted/census.json` total=12560 dumped=12453 missing=107 (45 non-test);
`static_gaps.json` missing107 dispositions {CONSUMED-VIA-OTHER-PATH:9, REAL-CONTENT-UNEXTRACTED:2,
EDITOR-ONLY:15, TEST-ONLY:63, MEDIA-SIDECANNEL:18}; unparsed86 {NEEDS-PRODUCER:37, CONSUMED-UNVERIFIED:17,
CONSUMED-GENERIC:8, NOT-CONSUMED-PROVEN:24}. Steam Audio prefix = 1560 manifest files
(`docs/loop/cycle5/STEAM_INVENTORY.md:19`).

---

## T10-01 GAS runtime — verdict: KEEP runtime + producers; PORT-MISSING (set application, MMC body)

- Runtime `game/src/core/gas/`: `ability_system.gd` 181L, `attribute_set.gd` 99L, `gameplay_effect.gd` 62L,
  `gameplay_tags.gd` 70L. Header (`ability_system.gd:2-22`): Depth-1 UE-GAS subset, dash vertical slice only
  (GA_Dash cooldown GE 10.0 s, cost absent). Consumer wired: `thief_character.gd:5461-5466` loads
  `res://data/generated/gameplay/gas.json` into `AbilitySystem.load_gas_data`, float fallback when absent.
- Two producers, agreeing counts: `tools/parse_gas.py` (NORMALIZERS, `Makefile:150`) → `gas.json`
  (census: abilities=181, effects=180, ability_sets_scanned=39, **effect_sets_scanned=11**, tags_distinct=425,
  duration policies HasDuration 50 / Infinite 75 / None 55, ga_with_cooldown 9, ga_with_cost 4);
  `tools/parse_tables.py:5403-5417` → `abilities_runtime.json` (ga=181, ge=180) consumed by
  `game_data.gd:21,181-208` (`ABILITIES_RUNTIME_PATH`, `_load_abilities_runtime`). Test: `game/tests/test_ue_gas.gd:91,134`.
- OSEGameplayEffectSet ×11 NEEDS-PRODUCER is **resolved at producer level**: dumps verified on disk
  (`extracted/json/Gameplay/Abilities/Effects/EffectSet_*.json` ×9 + `Tools/LargeCarryLoot/` +
  `Interactables/Breakables/Effects/EffectSet_ElectricalDevice.json`, each single export Type=OSEGameplayEffectSet
  with `EffectEntries[].Effect`); `parse_gas.py:447-542` emits `effect_sets` (11) and `ability_sets` (39).
  But no runtime applies sets at spawn/equip: `AbilitySystem` holds only `_abilities/_effects` dicts
  (`ability_system.gd:44-45`); `load_gas_data` ignores `effect_sets/ability_sets`.
- Fail-closed remainder: `gas.json fail_closed = ["MMC_StaggerDuration_C: no-tag base magnitude absent… closer:
  TATMMC_SwitchOnTargetTagPresence native body"]`; `gameplay_effect.gd:50` returns null for that branch.
- **Closer (Wave 2):** wire grant-application of `ability_sets`/`effect_sets` in the ASC + Ghidra the
  `TATMMC_SwitchOnTargetTagPresence` body; decide single-producer convergence (parse_gas vs parse_tables runtime).

## T10-02 save_system offsets — verdict: REWRITE (port-shaped schema; UE field axes missing)

UE layout proven arithmetically from `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`:
`UTATSaveGame._playerSaveData@0xE0` (`:12301`) + `FTATPlayerSaveData` (`:2133-2139`: SelectedCharacter@0x0,
PlayerProgression@0x8 size 0x78, FtueState@0x80 size 2) + `FTATPlayerProgression` (`:2120-2131`:
XP@0x0, Money@0xC, Contracts TArray@0x28, LastActiveContract@0x38) ⇒ **Contracts data @save+0x110**,
**LastActiveContract @save+0x120**, **FtueState @save+0x160** — matches live pokes
(`docs/loop/dump2/REPORT.md:63,289`; `SUMMARY.md:63-71`). Entry `FTATContractWithStatus` tag@0x0/state@0x8
size 0xC (`TAT.hpp:919-924`); `FTATSavedFtueState{State@0,Version@1}` (`:2491-2496`);
`FTATPlayerExperience{XP,Level,CurrentLevelXP}` (`:2033-2039`).

Port (`game/src/core/save_system.gd`, 2434L) divergences, all file:line-verified:
- `completed_contracts: {}` (`:523`) stores order→{best_score,ghost} (`:1686-1690`) — **no per-contract
  State axis, no LastActiveContract key** (grep `LastActiveContract|active_contract` in save_system = 0;
  active order lives only in `GameState.active_contract_order`, `mission_controller.gd:301,323`).
- `ftue_state` int 0..2 (`:538`, get/set `:1962-1968`) — **FtueState.Version byte absent**;
  transitions now wired: Complete via `mission_controller._mark_ftue_complete_if_tutorial:7063-7069`,
  veteran migration `_migrate_progression:1151-1152` (audit2 B1-01 fixed). 1/InThievesDen setter still
  native-only (`OnlyIfLower`, own comment `:1960-1961`) — STILL_UNVERIFIED.
- Missing UE axes (audit2 B1-05/06, `docs/loop/cycle4_correctness/audit2_save_load.md:111-145`, still true at HEAD):
  `SelectedCharacter` (per-deploy `thief_id` instead), authoritative `Level`/`CurrentLevelXP` (derived from
  cumulative XP, `_sync_level_from_xp:1170`), `SeenUnlockableContent[]`, `CharacterProgression[]`
  (MatchCount `:742`, loot stacks, badges `:751`) — port keeps flattened scalars.
- Carry-over edges from audit2 not re-verified this wave (audit at `4acab3c2`): B1-02 `{}`-root write-back,
  B1-03 forward-version silent downgrade, B1-04 dead legacy-loadout branches, B1-07 no fsync, B1-09 no
  corrupt-save recovery UI. **Closer:** field-equivalence table above is the spec; Wave 2 decides
  UE-import compatibility vs documented port-shaped schema, per-field.

## T10-03 producer wiring + Exporter roots — verdict: REWRITE pipeline wiring (roots fix is the lever)

- `tools/parse_*.py` = 33 files. NORMALIZERS (`Makefile:142-150`) = 35 entries (32 parse_* +
  `extract_audio`, `convert_wwise`, `convert_videos`). **Standalone-only parse producer:
  `parse_niagara_events.py`** (414L) — header `:28-34` "REGEN-AT-MERGE … NOT in Makefile NORMALIZERS";
  `tools/manifest_audit.py:449-462` records the deferral. All other parse_* are wired.
- dump2 extractors (`tools/re/offline_dump/dump2/`, all standalone, outputs to `/tmp/opencode/dump2/static_extract/`
  — tmpfs, not durable):
  - `extract_ai_graphs.py` (185L): BehaviorTree/BlackboardData/EnvQuery/AnimBlueprint → `ai_graphs.json`.
    Successor `tools/parse_ai_graphs.py` (591L) is now wired (NORMALIZERS).
  - `extract_class_assets.py` (173L): TARGETS list (`:28-61`) = 33 remaining NEEDS-PRODUCER classes
    (BlendSpaces, DAM sets, OSE ability/effect sets, camera configs, escalation, tutorial, UI colors…) →
    `class_assets.json`. **These 33 have no wired producer at HEAD** (except the GAS sets, covered by
    `parse_gas.py` — verify per-class in Wave 2 before duplicating).
  - `live_actors.py` (2064L), `nav_doorlinks.py`, `nav_tlinks.py`, `test_re2_nav_wedges.py`: live-run
    tooling, correctly outside `make normalize`.
- Exporter roots fix spec (DO NOT edit parsers): `tools/tat-extract/Exporter.cs:184-250`.
  Deny-by-default roots array `:217-241`; documented skips `:208-216`
  (`Camera/ :209`, `ClothSimulation/ :210`, `Matchmaking/ :213`, Editor/Graphics/Movies/Test/VFX).
  The 2 REAL-CONTENT-UNEXTRACTED gaps are exactly under skipped roots:
  `/Game/ClothSimulation/BP_PhysicalCloth` (static_gaps evidence: TatDump OK exports=7, SKM_TarpA,
  TickInterval 0.04; placements already in generated MainMenu level) and
  `/Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus` (curve (0,100)(1,50)(2,25)(3,15)).
  CONSUMED-VIA-OTHER-PATH ×9 also sit in skipped roots (Camera VelocityFOV BP, SK_TarpA/B/C skeletons,
  SKM_TarpA/B/C, VFX SM_thick/SM_thin).
  **Patch spec:** add `"TAT/Content/Camera/"`, `"TAT/Content/ClothSimulation/"`,
  `"TAT/Content/Matchmaking/Ranking/"` (prefix match, `Exporter.cs:243`) to `roots[]` and flip the
  `:209-213` comments; then re-run the tables stage only (`Makefile:85`, second-agent serialized).
  Optional: `VFX/` top-level (9 pkgs) — SM_thick/thin already mesh-consumed, defer.

## T10-04 audio vs Wwise — verdict: KEEP (producers wired); PORT-MISSING (AkAcousticTexture payloads)

- Consumers: `audio_wwise.gd` 1683L (`DEFAULT_PATH res://data/generated/audio_wwise.json :44`),
  `audio_manager.gd` 3640L (loads wwise when present `:738`, VoDirector `:789`), `audio_control.gd` 1111L
  (`audio_control.json`, switch/state/RTPC plane, header counts 14 switch groups/84 values, 16 RTPCs).
  All degrade fail-open with documented reason when JSON absent (`load_data()` false paths).
- Producers all wired: `parse_wwise`, `parse_audio_control`, `extract_audio`, `convert_wwise` (NORMALIZERS).
  `audio_wwise.json counts`: events_total=3544, events_play=3228, vo_events=645, buses=130 (91 audio/39 aux),
  attenuations=23, bank_packaged_files=8593, objects_unique=18355. Steam manifest Audio=1560 files vs
  `extracted/json/Audio` = 1559 JSON on disk (find count) — parity within the InitBank/settings delta
  (exact delta not verified).
- Gap stands: AkAcousticTexture ×8 CONSUMED-UNVERIFIED (`unparsed86.md:11` — refs consumed at
  `parse_wwise.py:~1101` transmission-loss rows, `AT_*` curve payloads never glob-read).
  Curve interpolation in `audio_control.gd` header: exp/log/SCurve evaluated linearly + counted (labelled
  approximation). **Closer:** one producer sweep of `extracted/audio-meta/Audio/Textures/AT_*.json` into
  `audio_wwise.json`; curve-shape fidelity stays STILL_UNVERIFIED until a Wwise-accurate evaluator lands.

## T10-05 VO court — verdict: KEEP event index; PORT-MISSING (identity/conditions/conversations)

Path today: `parse_wwise.py:157 VO_PREFIX="Play_VO_"` + `parse_vo (~:1049-1110)` → `audio_wwise.json`
`vo.lines`=645 (7 speakers) → `audio_wwise.gd:1191 _build_vo_index`, `:761 vo_index()` →
`vo_director.gd` GUARD_CUES (`:47`)/GUARD_BEAT_CUES (`:181`)/EVENT_CUES (`:226`), `vo_pick*` (`:532-617`).
Per unread class (dumps sampled this wave):

| Class | n | Verdict | Evidence |
|---|---|---|---|
| OSEVoiceOverLine | 88 | SUFFICIENT for playback | `Identities[].Value.Lines[].AudioEvent` refs: 2282 refs, 630 unique, **all 630 ⊆ 645-event index** (python set check). Lost: `VoiceIdentity.Enemy.Guard.*`→speaker binding (events carry Enforcer1/Hauntstable1 tokens; director refuses cross-speaker borrowing, correct-but-lossy) |
| OSEVoiceOverBucket | 2 | PORT-MISSING | `Entries[].Conditions + VoiceItem` (VOC/VOL refs) — condition gating not in event names |
| OSEVoiceOverConversation | 3 | PORT-MISSING | `Participants[].AcceptedTags (VoiceIdentity…)` + `ConversationRoots` node graphs — turn-taking/sequencing unrepresentable via events |
| OSEConditionalVoiceLineDataAsset (VOLC) | 8 | PORT-MISSING | `_voiceLineTag/_defaultVoiceVerbTag/_linesWithConditions[].{TagDictionary,weights}` e.g. Fleeing inside/outside — replaced today by vo_director cue mapping |
| OSEGameplayTagVOLineDataAsset | 1 | NOT-CONSUMED-PROVEN stands | sampled `DA_GameplayTagVOLines.json` export carries empty Properties — nothing to recover (first-export sample; not verified deeper) |
| OSEVoiceOverTriggers | 1 | PORT-MISSING (minor) | `VO_Player.DamageTriggers` = 2 rows: DamageContext.Fall/Combat → VOL_Player_DamagedByFall/Combat, with Priority/Interrupting/TimeInQueue — wireable to vo_pick_event in Wave 2 |

`vo_director.gd:16` PORT_DECISION (cue→triple mapping) is **not legit** under the owner rule (see T10-09):
shipped triggers exist in the DAs above. **Closer:** a `parse_vo.py` producer emitting identities/conditions/
conversations/VOLC tables from the dumps; Ghidra the native VO component for evaluation order.

## T10-06 Niagara (6 files) — verdict: KEEP 5; bridge WIRE-only; NET/NPC PORT-MISSING

Producer ground truth: `parse_vfx.py:531` sweeps `NS_*.json` (120 on disk) + `NE_*.json` (2) →
`vfx/systems.json` system_count=122; `parse_niagara_overrides` wired separately. `parse_vfx.py:529-634`
**explicitly excludes NET/NPC** ("never systems… cited in emitted notes").

| File | Lines | Consumer proof | Verdict |
|---|---|---|---|
| `vfx/level_niagara_culler.gd` | 171 | `level_loader.gd` + tests | KEEP |
| `vfx/niagara_library.gd` | 409 | `level_loader.gd`, probes/tests | KEEP (3 PORT_DECISION fallbacks → T10-09) |
| `vfx/niagara_params.gd` | 688 | `level_loader`, clue/loot/noise_alarm/power_source | KEEP |
| `vfx/sprite_masks.gd` / `sprite_tokens.gd` | 184/227 | niagara_library + level_loader | KEEP |
| `vfx/niagara_event_bridge.gd` | 364 | **self + tests only** (`test_ue_niagara_bridge`, `test_cycle4_a5_effects`); no `game/src` instantiator found | PORT-MISSING wiring (loader must create/bind it; fallback table duplicates producer rows — drift risk while `parse_niagara_events` stays REGEN-AT-MERGE) |

NET ×13 / NPC ×8 status: **CONSUMED-UNVERIFIED stands.** Sampled: `NET_LootBagValue`
{UpdateFrequency:CullReaction:DeactivateResume, SystemScalabilitySettings MaxDistance 500, bCullByDistance}
— cull/scalability semantics have no gd consumer and no producer emission; `NPC_Wind_Controls`
{Parameters[WindVector], DefaultInstance ParameterStorage SortedParameterOffsets} — collection defaults
(Wind/Weather/Rain/PlayerStealth/PlayerData) referenced from NS dumps but never decoded into generated data.
`niagara_events.json` (producer) = 21 rows/9 bound signals, `dropped_uncited=0` — healthy when regenerated.
**Closer:** extend `parse_vfx` (or new `parse_niagara_collections.py`) to emit NET scalability + NPC defaults;
instantiate the bridge in level_loader boot.

## T10-07 materials court — verdict: KEEP bake (proven-sufficient for params); ML topology UNVERIFIED

- `tools/parse_materials.py:405 MATERIAL_TYPES=(Material,MaterialInstanceConstant,MaterialInstance)`
  excludes MaterialFunction ×115, MaterialFunctionInstance ×40, ML-instance ×249, blend instances ×8.
- Bake path verified at source: `_extract_cached_defaults (~:794-920)` reads `CachedExpressionData`
  RuntimeEntries groups 0/1/3/8 + `FunctionInfos` → `graph_functions` (Leaf 8-1, `:889-905`);
  textures group 3 (`:1506`, `:1553-1560`). Output `materials.json` = 1632 entries.
- Runtime consumer exists: `material_graph_evaluator.gd` (317L; header `:7` "0 MaterialExpression tokens
  in 12,545 files" — cooked dumps carry no graph topology to reconstruct), consumed at
  `level_loader.gd:15` preload + `:2036 apply_to_standard`.
- Layer instances (sampled `MLl_ManorMarble`: Parent + Scalar/Vector/Texture params) reach the port only
  baked into consumer MICs (e.g. `MI_ManorMarble` present in materials.json with 11 keys).
  **Verdict split:** MaterialFunction ×115 NOT-CONSUMED-PROVEN *correct* (no graph data exists in dumps —
  reconstruct impossible from this corpus); ML/MFI ×249/×40 remain CONSUMED-UNVERIFIED because
  Parent-chain/blend-order equivalence of the bake is asserted, not audited.
  **Closer (Wave 2):** bake-equivalence audit — sample N ML instances, diff params vs every consuming MIC's
  CachedExpressionData; promote to proven-sufficient or list the missing subset.

## T10-08 weather / exposure / renderer / xray — verdict: KEEP stack; PORT-MISSING (StealthScore MPC)

Files: `weather_visuals.gd` 979L, `weather_profile.gd` 1571L, `auto_exposure.gd` 260L,
`auto_exposure_controller.gd` 173L, `auto_exposure_meter.gd` 269L, `ose_renderer.gd` 136L,
`xray_overlay.gd` 227L (+ `tat_xray.gdshader`). Consumers verified: weather stack ← level_loader/mission/
menus; exposure model ← weather_profile; controller gates on `TAT2_AEM` (`wanted()`, meter mode only);
ose_renderer ← `thief_character.gd:1921 attach()`; xray ← guard_ai:2935, clue/loot/world_pickup,
mission_controller silhouettes (7320-7363).

- **MPC gap (real):** `MPC_PlayerStealth.json` = MaterialParameterCollection {StealthScore default 0.0};
  `DA_PlayerGlobalMaterialParameters.json` Parameters[0] = MPC_PlayerStealth/StealthScore,
  Filters Increase/DecreaseRate 5.0/5.0, Source {} (enum `Source_StealthDetectionScore`, `TAT.hpp:2088`;
  struct `:2041-2045`). Grep `StealthScore|MPC_PlayerStealth|PlayerGlobalMaterial` over game/src = **0 hits**
  (only `extract_class_assets.py:59` TARGETS + DT_Disguise `StealthScoreRange` rows in generated tables).
  → CONSUMED-UNVERIFIED (MPC ×8, unparsed86:37) upgrades to **PORT-MISSING**: shipped stealth-score global
  never drives any port visual; port stealthball/light_probe computes its own score unconnected.
- **INVENTED_IN_PORT `weather_visuals.gd:306` disposition: RESOLVED in code, header stale.**
  `_branch_sky_color/_has_sky_gradient (:331-336)`: curve-gradient presets keep absolute colours
  (no Overall multiply — the C2-04-5 defect), flat presets keep the multiply (BP stmts 72-75).
  But header `:20-22` still claims Godot "applies overall_color unconditionally" — contradicting the code.
  Wave 2: fix header; M_Sky-internal Overall use remains TERMINAL STILL_UNVERIFIED (04-50).
- Exposure honesty: `auto_exposure` authored AEM_Basic chain (Min −10/Max +1 EV100, SpeedUp 0.2/SpeedDown 2.0,
  V3 curve) with single `AEM_CALIBRATION=0.008984375` pinned to the 1.15 night anchor; meter path is
  GPU-only — headless claim explicitly disclaimed in controller header. **not verified** on GPU this wave.

## T10-09 PORT_DECISION COURT — live census 77 hits / 27 files (Cycle-4's 105/28 is stale)

Fresh `grep -rn PORT_DECISION game/src`: **77 lines, 27 files** (75 in .gd/26 files + 2 in
`core/tat_beam.gdshader`; matches `STEAM_INVENTORY.md` 77/27). Owner rule
(`CYCLE_5_PROGRAM.md:30`): legit ONLY (1) TAT-2 EXPANSION or (2) provably never-implemented shipped.
Expansion content at HEAD is labelled EXPANSION/`TAT2_EXPANSION`, never PORT_DECISION
(`parity_governance.gd:31-63` registry has 0 PORT_DECISION hits) — so **LEGIT-EXPANSION = 0 raw hits**.
Classification per hit (D=downgrade→STILL_UNVERIFIED+closer, M=mechanism/non-claim, N=candidate never-impl):

| File (hits) | Lines → class (closer) |
|---|---|
| `core/input_actions.gd` (9) | D:38 Items-context push (BP_Player_Base bytecode), :312 dodge tap-vs-sprint (IMC runtime). M:12,249,290,343(const decl),690,730,767(loops). Sub-entries in PORT_DECISIONS table `:343` (IA_Move split, sprint/primary merges, tool_4/LB picks, legacy Pause — "PORT DECISION:" notes, not grep hits) all DOWNGRADE individually (closer: IMC_Character runtime semantics) |
| `ai/guard_ai.gd` (8) | N-candidate:149 dash/dodge tags (proof cited: 0 DT rows C2-06-19 — needs full-DT absence proof to confirm). M:237 (historical downgrade note, already STILL). D:398 shout breaker, :492+:3083 eye glow, :2344 astral, :3203 alert fan, :3394 key-dup (closers: guard dumps/KF026-052, astral ability dump) |
| `core/weather_visuals.gd` (7) | D ×7: :21 overall approx (M_Sky graph), :24/:342 x0.55, :29/:366 x0.6, :39 tone fallback, :70 cloud tint (closers: M_Sky/M_Moon graphs, DXIL evidence, KF captures) |
| `core/level_loader.gd` (6) | D ×6: :9207/:9328 SpriteSize, :9214 size band, :9375/:9624 light energy/range, :9501 mesh tint (closers: NS renderer dumps, material-graph bake) |
| `core/weather_profile.gd` (5) | D:186 Den fog targets (KF captures), :1291/:1324 fog formulas, :1322 anisotropy fallback (ExponentialHeightFog.cpp). M:358 (delegation to single owner) |
| `missions/mission_controller.gd` (5) | D:371 co-op disconnect settle, :1608 480 s endgame (QG EndgameDuration/KF13), :3069+:3360 ponder diorama (DenWindowVista staging). M:1142 (delegation) |
| `core/animation_library.gd` (4) | D ×4:317-320 sequence-plays notes (ABP/DAM producers, T08) |
| `ui/hud.gd` (4) | D:4475 H/R shortcuts, :4993+:6839 quit settle (native quit leg). M:2531 (negation — "no PORT_DECISION introduced") |
| `core/vfx/niagara_library.gd` (3) | D ×3:24 size stand-in, :51 mesh tint, :59 light (NS renderer/material dumps) |
| `core/tat_beam.gdshader` (2) | D ×2:73 cone profile, :143 axial fade (authored beam material dump) |
| 2-hit files (×7 files) | D: `stealth/noise_bus.gd:40,47` (native hearing body); `player/slithersap_projectile.gd:27,78` (BP/GE); `player/pickpocket_fairy.gd:50,155` (CDO/cue dumps); `ai/hearing_occlusion.gd:105,110` (Ak occlusion native); `ai/civilian_npc.gd:627,713` (astral BP/GE); `ui/status_icon.gd:11,145` (LightDetection sheet/UI dumps); `devices/vine_lock.gd:41,63` (Kismet bytecode) |
| 1-hit files (×11) | D: `vfx/niagara_params.gd:88`, `core/vo_director.gd:16` (T10-05 DAs), `core/net_manager.gd:24`, `core/audio_manager.gd:2040` (#282 timing), `ai/hearing_data.gd:110`, `ai/reaction_roles.gd:77`, `ui/map_clues_overlay.gd:11`, `ui/main_menu.gd:892`. M: `core/input_context.gd:80` (table-name ref), `ui/mission_prep_ui.gd:179` (engine-minimum floor, platform constraint) |

**Court totals (77 raw): LEGIT-EXPANSION 0 · LEGIT-NEVER-IMPLEMENTED 0 proven (1 candidate: guard_ai:149) ·
DOWNGRADE 63 · MECHANISM/NON-CLAIM 13.** Substantive claims = 64 (63 D + 1 candidate).
INVENTED_IN_PORT ×5 raw / 4 sites: weather_visuals:306 RESOLVED-in-code (T10-08); thief_character:856 dash
0.2 s/8.0 m/s labelled STILL_UNVERIFIED stand-in (closer: GA_Dash ubergraph dump); hearing_occlusion:28,38
one documented gap (closer: native Ak occlusion); hud:3671 anti-invention guard comment (not live code).

## T10-10 DEAD-CODE COURT + gdstyle + blockers

Method: every `game/src/**/*.gd` (145 files) stem + class_name grepped across game/** (src+tests+scenes,
excl. generated/.godot), tools/**, Makefile, build/qa.

- **Zero-consumer game/src files: NONE.** All 145 have ≥1 non-self hit.
- **Test-only consumers (2):** `game/src/core/anim/blendspace_evaluator.gd` (`BlendspaceEvaluator` —
  test_ue_blendspace/test_anim_native_recovery only) and `game/src/ui/umg_layout_builder.gd`
  (probe_umg_441/run_tests only). Disposition: not DELETE-eligible yet (named future consumers T08/T09
  producers); Wave 2 wires or deletes with proof.
- `game/probe_leak.gd`: **alive** — hits in `game/tests/test_t08_materials.gd`, `tools/check_gate_ratchet.py`,
  `tools/gate_ratchet.json`, `build/qa/run_final_gates.sh`, `run_gates_parallel.sh` (leak-gate probe).
- `game/debug/flight_recorder.gd`: **alive** — referenced in `game/project.godot` + `run_gates_parallel.sh`.
- gdstyle: **`gdstyle.toml` EXISTS at repo root.** Not referenced in Makefile (grep: no gdstyle/gdformat
  target); `lefthook.yml` present at root (contents **not verified** this wave). Format sweep = Wave 2/3 work.
- Ratchet blocker (restated, exact files): `tools/gate_ratchet.json` measured_on stale
  (`c9442f18`, `CYCLE_4_STATE.md:40-41`); `make gate-ratchet` = `Makefile:249-252`
  (py_compile + content-overrides --table-only + `check_gate_ratchet.py --require-logs`) — restamp ONLY
  from a clean serialized rerun (Wave 3).
- Audit blocker (restated): `make audit` 51 stamp drifts need independent `APPROVED_BY` attestation
  (BETA-09; Makefile guards `:263-321` reject empty/metachar APPROVED_BY+REASON;
  `tools/manifest_audit.py` attestation log). **NOT fabricatable by any agent** — Wave 3 stalls here
  until the owner attests. Env blockers unchanged: `oracle_gate` 241 UNRESIDENT, `visual_gate` odiff missing.

---

## Wave-2 entry summary (owners per lane)

| Lane | Verdict | One-line closer |
|---|---|---|
| T10-01 GAS | PORT-MISSING | apply ability/effect sets at runtime; Ghidra MMC_Stagger body |
| T10-02 save | REWRITE | field-equivalence decision per UE axis (State/Version/LastActive/CharacterProgression) |
| T10-03 pipeline | REWRITE wiring | Exporter roots +3 (Camera/ClothSimulation/Matchmaking-Ranking); wire 33 dump2 classes (verify overlap first) |
| T10-04 audio | KEEP + PORT-MISSING | AT_* acoustic-texture sweep |
| T10-05 VO | PORT-MISSING | parse_vo producer (identities/buckets/conversations/VOLC/VO_Player) |
| T10-06 Niagara | Portable | instantiate event bridge in loader; NET/NPC collections producer |
| T10-07 materials | KEEP bake | ML bake-equivalence audit sample |
| T10-08 weather | KEEP + PORT-MISSING | wire StealthScore MPC rate/filter; fix stale :20-22 header |
| T10-09 court | 63 downgrades | mass relabel to STILL_UNVERIFIED with closers above (Wave 2) |
| T10-10 dead code | 0 dead, 2 test-only | wire-or-delete blendspace_evaluator/umg_layout_builder; gdstyle sweep; ratchet/audit restamp Wave 3 |
