# TEAM 10 DOSSIER — Audio, VFX, Materials, Weather, GAS, Data Pipeline, Dead-Code Court (Wave 1, READ-ONLY)

HEAD `b5ee979cd2c032415acc325460e581850bba0496` (workers read `f6860a14`; `git diff f6860a14..HEAD -- game/src tools Makefile`
= only `drive.sh` + `gdb_fname_travel.sh` additions from another lane — every lane file:line holds) · 2026-12-11 ·
Method: read-only greps + python JSON reads only. No Godot/Ghidra/game/`drive.sh`/`make normalize` run by this team —
anything needing them is **not verified**.
Standing docs read: `docs/loop/cycle5/CYCLE_5_PROGRAM.md`, `docs/loop/CYCLE_4_STATE.md`,
`docs/loop/dump2/unparsed86.md` + `static_gaps.json`, `Makefile` NORMALIZERS `:142-150` + extract stages `:85-108`.

Census cross-check this wave: `extracted/census.json` total=12560 dumped=12453 missing=107 (45 non-test);
`static_gaps.json` missing107 dispositions {CONSUMED-VIA-OTHER-PATH:9, REAL-CONTENT-UNEXTRACTED:2,
EDITOR-ONLY:15, TEST-ONLY:63, MEDIA-SIDECANNEL:18}; unparsed86 {NEEDS-PRODUCER:37, CONSUMED-UNVERIFIED:17,
CONSUMED-GENERIC:8, NOT-CONSUMED-PROVEN:24}. Steam Audio prefix = 1560 manifest files
(`docs/loop/cycle5/STEAM_INVENTORY.md:19`).

---

## T10-01 GAS runtime — verdict: PORT-MISSING (KEEP core evaluator; do not rewrite/delete)

- Runtime `game/src/core/gas/`: `ability_system.gd` 181L, `attribute_set.gd` 99L, `gameplay_effect.gd` 62L,
  `gameplay_tags.gd` 70L (+ `tools/parse_gas.py` 630L). Header `ability_system.gd:2-22`: generic Depth-1
  evaluator (`try_activate :141-162`, `apply_effect :89-115`) but **dash-only prod wiring**:
  `thief_character.gd:5459-5467` loads `gas.json`, `:5539` discards try_activate result, `:5489-5496` float
  `dash_cooldown` is the live driver; duration comes from abilities_runtime (`:5470-5482`).
- Two producers, same corpus (GA∩=181/181, GE∩=180/180): `parse_gas.py:241-542` (NORMALIZERS `Makefile:150`) →
  `gas.json` (abilities 181, effects 180, ability_sets 39/114 rows, **effect_sets 11/28 rows**, tags 425,
  policies 50/75/55, unresolved_template_effects 41); `parse_tables.py:5403-5417` → `abilities_runtime.json`
  consumed by `game_data.gd:21,153,181-209`. fractions: GA cooldown 9/181, cost 4/181; GE with_modifiers 45.
- OSEGameplayEffectSet ×11 NEEDS-PRODUCER is **stale**: 11 dumps on disk verified 1:1 with emitted sets
  (`parse_gas.py:447-491`). Stale ledger: `tools/parser_ignored_params.json:3147-3148` falsely claims unread.
- Consumption gaps (all verified): `load_gas_data :44-50` loads only abilities/effects/tags/bases —
  **ability_sets/effect_sets silently dropped**; **attribute_bases broken in prod**: runtime expects
  `payload["attribute_bases"]` but gas.json has none (attributes=65 rows carried on modifiers) →
  AttributeSet stays `setup({})` → every prod `attribute_value()` = counted-unknown 0.0 (fixture-only in
  `test_ue_gas.gd:131`). `resolve_mmc_duration` never called by `apply_effect` → stagger duration unapplied;
  `gas.json fail_closed` names closer `TATMMC_SwitchOnTargetTagPresence` (value_without_tag=null, tag branch 0.7).
- **Closer:** consume sets (grant-by-set) + emit attribute_bases from CT_PlayerStats/StartingStats sets;
  Ghidra the MMC body; converge the two producers.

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
- Worker offset table (TAT.hpp base +0xE0): SelectedCharacter +0xE0 ABSENT (grep selected_character=0);
  Level +0xEC derived-not-authoritative (`_sync_level_from_xp :1177`); CurrentLevelXP +0xF0 ABSENT;
  Money +0xF4 counterpart but seeded 5000 + unbounded add_currency; SeenUnlockable +0x138 ABSENT;
  CharacterProgression +0x148 flattened (one loadout vs UE gear/ability/outfit triple; match_count/badges=0);
  SelectedDifficulty +0x158 ABSENT (per-run only); FtueState +0x160 State ✓ Version ABSENT. Port-only
  inventions flagged: payout outbox ledger (`:518-520`), personal_quest, player_name.
- B1 edges re-verified LIVE at HEAD by worker: B1-01 FIXED (caller mission_controller:7068); B1-02 `{}`-root
  write-back (`:1349,:1399,:1431`); B1-03 forward-version downgrade (upward-only stamps, `:689-692` drops);
  B1-04 root `loadout` ingress dead (`:720` special-case misses it); B1-07 no fsync (`:1544` flush only);
  B1-08 purchase_item blind true (`:2270`); B1-09 load_failed zero connects, backup API orphaned (`:282,:293`).
  **Closer:** per-field Wave-2 decisions in worker block (dump fresh-save bytes for defaults, Ghidra
  SetContractState/XP paths); B1-07 fsync eligibility needs Godot FileAccess API check first.

## T10-03 producer wiring + Exporter roots — verdict: REWRITE pipeline wiring (roots fix is the lever)

- `tools/parse_*.py` = 33 files; 36 candidates with `extract_audio/convert_wwise/convert_videos`.
  NORMALIZERS (`Makefile:142-150`) = 35 entries, all files exist. **Standalone-only:
  `parse_niagara_events.py`** (414L) — header `:28-34` "REGEN-AT-MERGE … NOT in NORMALIZERS";
  `tools/manifest_audit.py:447-465` sole `regen_at_merge` producer. Output exists but stale-by-design.
- 37 NEEDS-PRODUCER disposition (`unparsed86.md:5,97`): **6 wired** — BehaviorTree/BlackboardData/EnvQuery/
  AnimBlueprint via `parse_ai_graphs` (NORMALIZERS; ⚠ EnvQuery census says 13, extractor pins 11 — 2-pkg
  discrepancy open), OSEGameplayAbilitySet+EffectSet via `parse_gas` (`:422/:459`). **31 remain dump2-only**
  (BlendSpaces ×2, DAM sets, camera configs ×5, escalation/alertness, tutorial ×7, UI colors, ping/radial,
  utility-AI…): substring scan of all 35 NORMALIZERS files = 0 mentions.
- dump2 extractors (`tools/re/offline_dump/dump2/`, outputs tmpfs `/tmp/opencode/dump2/static_extract/` —
  not durable): `extract_class_assets.py` (173L, TARGETS `:33-67` = the 33 classes above; verified 33/33
  classes, 135 pkgs, `missing:[]`), `extract_ai_graphs.py` (185L, BT/BB/EQS/ABP → 1/1/11/50),
  `live_actors.py` (2064L), `nav_tlinks.py`, `nav_doorlinks.py`, `test_re2_nav_wedges.py` (live tooling,
  correctly unwired).
- Exporter roots fix spec (DO NOT edit parsers): `tools/tat-extract/Exporter.cs:184-250`, skips `:208-216`,
  roots `:217-241`. The 2 REAL-CONTENT-UNEXTRACTED gaps sit under skipped roots: `ClothSimulation/ :210`
  (BP_PhysicalCloth, TatDump OK exports=7, placements in generated MainMenu level, no cloth consumer) and
  `Matchmaking/ :213` (C_Ranking_EscapeOrderBonus (0,100)(1,50)(2,25)(3,15); consumer-ready via
  `parse_curves.py:120`). CONSUMED-VIA-OTHER-PATH ×9 also skipped (Camera VelocityFOV — static_gaps cites
  stale thief `:2617`, live `:3154-3155`; SK/SKM_Tarp ×6; VFX SM_thick/thin ×2, arrive as .glb).
  **Patch spec:** after `"TAT/Content/Destructibles/"` (`:233`) insert
  `"TAT/Content/Camera/"`, `"TAT/Content/ClothSimulation/"`, `"TAT/Content/Matchmaking/"` (+ flip `:209/:210/:213`
  comments; do NOT add blanket `VFX/`). +9 queued pkgs; then rebuild extractor + tables stage (`Makefile:85`,
  second-agent serialized): census 107→98, non-test 45→36. Note: `Exporter.cs` is audit INFRASTRUCTURE
  (`manifest_audit.py:473`) — refresh needs APPROVED_BY (T10-10). Roots fix closes extraction, not consumers.

## T10-04 audio vs Wwise — verdict: KEEP (producers wired); PORT-MISSING (AkAcousticTexture payloads)

- Consumers all KEEP with intact degraded-no-json contracts: `audio_wwise.gd` 1683L (`:44` path, false-paths
  `:219-239`, neutral getters), `audio_control.gd` 1111L (`:117-131`; exp/log/SCurve segments linearized +
  counted in `curve_report()` — disclosed), `audio_manager.gd` 3640L (`_ready :558-573` order wwise→control→VO;
  synth fallbacks deleted — silence, never tones). Runtime behaviour static-read only (**not verified** live).
- Producers all wired (`Makefile:142-150`, manifest `:259-271,:399-405`). Counts verified vs arrays:
  events 3544, vo 645/7 speakers, buses 130, attenuations 23, bank_files 8593. Steam reconciliation exact:
  manifest 1560 = 1559 .uasset + 1 .ubulk; `extracted/json/Audio` 1559 (0 missing 1:1); 5018 ogg clips,
  `audio_library {clips:5018, failed:0}`, `audio_events` 6 plugin-media unresolved (honest).
- Only gap: AkAcousticTexture ×8 CONSUMED-UNVERIFIED confirmed (`parse_wwise.py` now `:1115` name-only;
  `acoustic_texture` emitted = AT_Glass ×3 all-zero absorption; generated `Absorption` occurrences = 0;
  Brick/Wood/Warehouse referenced only via SurfaceReflectorSeTComponents — T09 spatial slice, separate).
  **Closer:** TEXTURES_DIR sweep in parse_wwise (dedupe by ShortId) + `absorption_for()` lookup in
  audio_wwise.gd. Surface-table impact nil today (non-zero curves matter only via reflector path).

## T10-05 VO court — verdict: KEEP event index; PORT-MISSING (identity/conditions/conversations)

Path today: `parse_wwise.py:157 VO_PREFIX="Play_VO_"` + `parse_vo (~:1049-1110)` → `audio_wwise.json`
`vo.lines`=645 (7 speakers) → `audio_wwise.gd:1191 _build_vo_index`, `:761 vo_index()` →
`vo_director.gd` GUARD_CUES (`:47`)/GUARD_BEAT_CUES (`:181`)/EVENT_CUES (`:226`), `vo_pick*` (`:532-617`).
Per unread class (dumps sampled this wave):

| Class | n | Verdict | Evidence |
|---|---|---|---|
Coverage: director maps **584/645 (90.5%)** (pinned `test_vo_director.gd:341-350`); unmapped 61 =
NonSpoken 59 + Silent/Empty 1 + InsultFairy 1. Hauntstable1 gaps are authored (KnockedOut etc., header `:43-46`).

| Class | n | Verdict | Evidence |
|---|---|---|---|
| OSEVoiceOverLine | 88 (89 files) | SUFFICIENT inventory / PORT-MISSING pooling | 2282 refs, 630 unique, **all ⊆ 645**; 15 index events referenced by no VOL (Player/Fairy/TalkingLoot). Lost: identity→speaker many-to-one (Hooded01+Enforcer2→Enforcer1 tokens; disjoint Door case `:116/117 vs 131/132` irreproducible); severity/VOL pooling — 26/61 triples fed by >1 VOL (TakingDamage merges EmotePain+Choked+KnockedOut VOLs). 25/88 VOLs carry no audio (19 no identities + 6 empty Lines) |
| OSEVoiceOverBucket | 2 | PORT-MISSING (impact ≈ nil) | `VOB_Enemy_InvestigateLight`=[VOC,VOL both silent], `VOB_TestBucket`=[VOL populated]; all `Conditions:[]` — only convo-vs-line choice lost. Entry via DT_Audio_VoiceStateInfo UsesBucket rows |
| OSEVoiceOverConversation | 3 | PORT-MISSING | Linear node chains, Participants ANY-query, SpeakerIndex, FixedDuration 2.0. Alerted: Node1 response silent; InvestigateLight: fully silent shipped; NeutralChatter: only audible convo — port plays single round-robin bark, no pairing/sequencing. Melee/Ranged identities exist only here + VoiceIdentityInfo DT |
| OSEConditionalVoiceLineDataAsset (VOLC) | 8 | PORT-MISSING (audible loss in 2) | 19 condition entries (weather/status/wealth/broken-object tags; IdleAlone weights 94/2/2/2). Resolves via **DT_Audio_VoiceStateInfo (76 rows, 29/30 tags)** — zero consumers; `Greet.ObservedInPrivateArea` dangling. Fleeing/Greet/civilian branches silent shipped; BrokenObject semantics replicated at caller, not data. Wiring: AIC_GuardBase `_voiceLineDataMap` ×7, AIC_Civilian ×2 |
| OSEGameplayTagVOLineDataAsset | 1 | PORT-MISSING/UNPROVEN | `DA_GameplayTagVOLines` empty in **every copy** (291 B, no Properties); only ref BP_NPC_Base. Authoritative equivalent = VoiceStateInfo |
| OSEVoiceOverTriggers | 1 | SUFFICIENT (by shipped emptiness) | VO_Player 2 DamageTriggers → both VOLs 5 identities, empty Lines; 0 `Play_VO_Player_Damaged*` in 645. Port omission audibly identical; pin invariant in test |

Cross-cutting loss: `DT_VoiceOverPriority` (18 rows, 101–504) + VoiceStateInfo per-row
Interrupting 60/16, Cooldown 18–30s in 73/76 + `AkComponent_Voice` maps (detection→tag, priority 0–5,
PitchRTPC random [−250…250]) — all zero consumers; port substitutes invented priority 10–55/cooldown/`PRIORITY_HOLD_S`.
`vo_director.gd:16` PORT_DECISION is **not legit** (T10-09). **Single highest-value closer:** generated
VoiceStateInfo/VoiceOverPriority consumer feeding vo_director (closes VOLC, priorities, interrupting,
cooldowns, convo/bucket entry points in one table) + severity/VOL-aware `_build_vo_index`.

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
| `vfx/niagara_event_bridge.gd` | 364 | **PRODUCER-CONSUMED, RUNTIME-DORMANT**: reads `niagara_events.json` (21 rows, but `systems_total=120` stale vs 122) else FALLBACK_TABLE; **zero live instantiations** — devices call `VfxManager.set_niagara_system_active` directly | instantiate in level_loader OR delete bridge+fallback (pick one seam) |

NET ×13 / NPC ×8: **re-disposition CONSUMED-UNVERIFIED → NOT-CONSUMED-PROVEN (fields) / NEEDS-PRODUCER.**
Decoded all 13 NET: UpdateFrequency Continuous/Low/Medium, MaxDistance 500–20000 cm, `NET_Fireplace
bCullByDistance=false`, caps 0–10. Port culler uses one uniform 60 m (`level_niagara_culler.gd:21`) for all —
live divergence. NPC ×8 decode cleanly (WindVector (20,200,10); Rain SpawnRate 1000; WeatherColor 17 params;
StealthScore=0 ×2 with SourceMaterialCollection=MPC_PlayerStealth) but: 0 `NPC.`-prefixed names in
systems.json exposed params, 0 hits in overrides, `EVENT_GATED_SYSTEMS` = NS names only; weather-named
values in `parse_weather.py:395,595` come from BP_WeatherPreset CDOs (different asset — double-sourcing risk).
27 NS dumps embed EffectType refs; producer never emits them. **Closer:** extend parse_vfx (decoder already
handles NPC ParameterStorage) to emit `effect_type` + `npc_collections`; per-system MaxDistance into culler.

## T10-07 materials court — verdict: SPLIT (MF proven-sufficient; 78 layered MICs reconstruct-needed)

- Exclusion verified: `parse_materials.py:405` (unparsed86's `:357` stale) `MATERIAL_TYPES` selection
  `:1353-1363`; `_extract_cached_defaults :790-905` reads CED groups 0/1/3/8 + FunctionInfos→graph_functions
  (`:897-904`) on Material/MIC exports only. materials.json = 1632 entries, 1342 with graph_functions,
  **0 with any layer key**.
- Census claim TRUE: `material_graph_census.md:10-11` — live `grep -rl MaterialExpression extracted/json`
  = 0 files / 12545. MF ×115 dumps carry `Properties=['StateId']` only (sampled
  MF_WorldAlignedTexture_WithRotation; base ML_/MLB_ likewise) → **MF NOT-CONSUMED-PROVEN correct,
  reconstruction impossible from this corpus** (nothing to reconstruct). Evaluator
  `material_graph_evaluator.gd` (317L; level_loader `:15,:2036`) counts/stubs functions (`:207-239`), never evaluates.
- Layer subset is lossy (worker samples): single-layer `MI_ManorMarble` bakes fully (proven);
  `MI_OldBricksA` (2 layers+1 blend) and `MI_CivicBrickA` (5 layers+4 blends) lose upper-layer
  Diffuse/masks — root cause dict-by-bare-name (`:713-728`,`:849-888`), Association/Index ignored,
  `CED.MaterialLayers` never read (comment `:1553` only). Census: 78 multi-layer/blend MICs of 153 layered.
- **Closer:** for the 78, emit `layers:[{instance,params,vectors,texs,blend_after}]` keyed by
  (Association,Index); regression pins MI_CivicBrickA (≥2 layer tex sets + blend mask), MI_OldBricksA
  (dirt layer), MI_ManorMarble byte-unchanged. Then MFI/MLl → CONSUMED-PROVEN; MF row closes permanently.

## T10-08 weather / exposure / renderer / xray — verdict: KEEP stack; PORT-MISSING (StealthScore MPC)

Files: `weather_visuals.gd` 979L, `weather_profile.gd` 1571L, `auto_exposure.gd` 260L,
`auto_exposure_controller.gd` 173L, `auto_exposure_meter.gd` 269L, `ose_renderer.gd` 136L,
`xray_overlay.gd` 227L (+ `tat_xray.gdshader`). Consumers verified: weather stack ← level_loader/mission/
menus; exposure model ← weather_profile; controller gates on `TAT2_AEM` (`wanted()`, meter mode only);
ose_renderer ← `thief_character.gd:1921 attach()`; xray ← guard_ai:2935, clue/loot/world_pickup,
mission_controller silhouettes (7320-7363).

- **MPC gap (real, PORT-MISSING — downgrade CONSUMED-UNVERIFIED):** `MPC_PlayerStealth` {StealthScore 0.0};
  `DA_PlayerGlobalMaterialParameters.Parameters[0]` = MPC/StealthScore, Source{} (consistent with field-less
  `Source_StealthDetectionScore TAT.hpp:2088` — inference, not raw JSON fact), Filters Smooth 5.0/5.0
  (`:2071`). Grep game/src StealthScore/PlayerGlobalMaterial = **0 hits** (raw hits: MPC_Painterly comments —
  different MPC). 28 extracted JSONs reference the MPC (loot-shimmer MIs, anti-stealth, NPC collections) —
  a real shipped global shader param. Port instead: `light_probe.gd:202` → `GameState.player_light_visibility`
  (`game_state.gd:196,428`) → guards/HUD stealthball; no Smooth tick, no global write, no material consumer.
- **INVENTED_IN_PORT `weather_visuals.gd:306`: RESOLVED-raw (code), header stale (docs only).**
  `_has_sky_gradient :316` + `_branch_sky_color :335`: curve presets ship absolute (no Overall multiply —
  C2-04-5 fix landed; all callers `:353,:356,:377,:380,:665` route through it); flat presets multiply
  (BP stmts 72-75). Header `:11,:20-22` still says "unconditionally" — contradicts code. Doc-only closer.
  M_Sky-internal Overall remains TERMINAL STILL_UNVERIFIED (04-50).
- Exposure: AEM_Basic chain authored (Min −10/Max +1, 0.2/2.0, V3 curve); `aem mode()` unset→meter;
  controller meter-gated (`mission_controller:530`, `main_menu:544`); meter GPU path **not verified**
  (CPU mirror only). ose_renderer consumed (thief `:1921`); xray consumed (guard:2935,3313; clue/loot/
  world_pickup; mission silhouettes 7320-7363) — no closers needed there.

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
| `ai/guard_ai.gd` (8) | D:149 dash/dodge invented tags (0 DT rows proves table absence only; closer ND hearing path). M:237 (historical downgrade note, exemplary). D:398 shout breaker, :492+:3083 eye glow, :2344 astral, :3203 alert fan, :3394 key-dup (closers: guard dumps/KF026-052, astral ability decompile) |
| `core/weather_visuals.gd` (7) | D ×7: :21 overall approx (M_Sky graph), :24/:342 x0.55, :29/:366 x0.6, :39 tone fallback, :70 cloud tint (closers: M_Sky/M_Moon graphs, DXIL evidence, KF captures) |
| `core/level_loader.gd` (6) | D ×6: :9207/:9328 SpriteSize, :9214 size band, :9375/:9624 light energy/range, :9501 mesh tint (closers: NS renderer dumps, material-graph bake) |
| `core/weather_profile.gd` (5) | D:186 Den fog targets (KF captures), :1291/:1324 fog formulas, :1322 anisotropy fallback (ExponentialHeightFog.cpp). M:358 (delegation to single owner) |
| `missions/mission_controller.gd` (5) | D:371 co-op disconnect settle, :1608 480 s endgame (QG EndgameDuration/KF13), :3069+:3360 ponder diorama (DenWindowVista staging). M:1142 (delegation) |
| `core/animation_library.gd` (4) | D ×4:317-320 sequence-plays notes (ABP/DAM producers, T08) |
| `ui/hud.gd` (4) | D:4475 H/R shortcuts, :4993+:6839 quit settle (native quit leg). M:2531 (negation — "no PORT_DECISION introduced") |
| `core/vfx/niagara_library.gd` (3) | D ×3:24 size stand-in, :51 mesh tint, :59 light (NS renderer/material dumps) |
| `core/tat_beam.gdshader` (2) | D ×2:73 cone profile, :143 axial fade (authored beam material dump) |
| 2-hit files (×7 files) | D: `stealth/noise_bus.gd:40,47` (native hearing body); `player/slithersap_projectile.gd:27,78` (BP/GE); `player/pickpocket_fairy.gd:50,155` (CDO/cue dumps); `ai/hearing_occlusion.gd:105,110` (Ak occlusion native); `ai/civilian_npc.gd:627,713` (astral BP/GE); `ui/status_icon.gd:11,145` (LightDetection sheet/UI dumps); `devices/vine_lock.gd:41,63` (Kismet bytecode) |
| 1-hit files (×10) | D: `vfx/niagara_params.gd:88`, `core/vo_director.gd:16` (T10-05 DAs), `core/net_manager.gd:24`, `core/audio_manager.gd:2040` (#282 timing), `ai/hearing_data.gd:110`, `ai/reaction_roles.gd:77`, `ui/map_clues_overlay.gd:11`, `ui/main_menu.gd:892`, `ui/mission_prep_ui.gd:179` (1280×720 floor; closer BPUI size dump). M: `core/input_context.gd:80` (table-name ref) |

**Court totals (77 raw): LEGIT-EXPANSION 0 · LEGIT-NEVER-IMPLEMENTED 0 proven · DOWNGRADE 67 live lines ·
MECHANISM/NON-CLAIM 10** (input_actions ×7 table mechanics, input_context:80, guard_ai:237 historical note,
hud:2531 negation) **+ 6 space-variant table entries** (`"PORT DECISION:"` in PORT_DECISIONS rows) all
downgrade-label. Worker correction: guard_ai:149 also downgrades (0 DT rows proves table absence, not
shipped-behaviour absence — DT_ rows ≠ native hearing path). Census notes: CYCLE_5_PROGRAM's ~105/28,
STILL 46/22, INV 8 all stale vs live 77/27, 73/23, 5/4 (STEAM_INVENTORY exact); cited
`docs/loop/CYCLE_4_STATE.md` no longer in tree at HEAD.
INVENTED_IN_PORT ×5 raw / 4 sites: weather_visuals:306 RESOLVED-in-code (T10-08); thief_character:856 dash
0.2 s/8.0 m/s labelled STILL_UNVERIFIED stand-in (closer: GA_Dash ubergraph dump); hearing_occlusion:28,38
one documented gap (closer: native Ak occlusion); hud:3671 anti-invention guard comment (not live code).

## T10-10 DEAD-CODE COURT + gdstyle + blockers

Method: every `game/src/**/*.gd` (145 files) stem + class_name grepped across game/** (src+tests+scenes,
excl. generated/.godot), tools/**, Makefile, build/qa.

Worker method note: `--no-ignore` rg sweep required (gitignore hides test consumers — first pass falsely
listed 44 zeros; discarded). `.godot/` cache excluded.
- **Zero-consumer game/src files: NONE (0/145).**
- **Test-only (2), line-verified:** `core/anim/blendspace_evaluator.gd` (364L, `BlendspaceEvaluator :1` —
  preloads `test_ue_blendspace.gd:11`, `test_anim_native_recovery.gd:25` only) and
  `ui/umg_layout_builder.gd` (145L — `probe_umg_441.gd:18` preload + `run_tests.gd:12148` census string).
  Near-test-only: `vfx/niagara_event_bridge.gd` (tests + producer contract only — matches T10-06 dormant).
  Closer: wire to runtime (animation graph / HUD layout) with src consumer, or delete file+tests.
- Explained-live: autoloads (`project.godot:13-23`: game_data/game_state/noise_bus/audio_manager/net_manager/
  save_system/localization/input_context), main_menu via `:10` run/main_scene; all 145 compile-scanned
  (`check_scripts_compile.gd`, `Makefile:352`) — compile-live ≠ runtime-live for the 2 above.
- `game/probe_leak.gd`: **LIVE** — SceneTree probe (`:1,:8,:36-49`), wired `run_final_gates.sh:611-616`,
  `run_gates_parallel.sh:199,210`, ratchet-bound `check_gate_ratchet.py:1127,1958-2111` + `gate_ratchet.json:44`.
  (`test_t08_materials.gd:25` is a comment, not a consumer.)
- `game/debug/flight_recorder.gd`: **LIVE** — autoload `project.godot:23`, opt-in telemetry
  (`TAT2_TELEMETRY_LOG`), fed by `run_gates_parallel.sh:21-23,257`.
- gdstyle: **`gdstyle.toml` EXISTS (root, 26L: max_line_length=100 :8, use_tabs :9, max_function 50 :10)** —
  header admits ~11k warning debt, warn-only. Wired in **`lefthook.yml:56-77`** (gdstyle check +
  fmt --check on staged .gd; missing tool warns unless LEFTHOOK_STRICT=1). Absent from Makefile and all
  `.github/workflows/` — advisory, not a court defect; burn-down or accept is owner's call.
- Ratchet blocker confirmed: `tools/gate_ratchet.json:364` `measured_on=c9442f18…` stale;
  `Makefile:249-252` → `check_gate_ratchet.py --require-logs` (`:1825-1826`, binding `:2169-2201`) fails
  closed by design. Restamp ONLY from a full green serialized run (Wave 3).
- Audit blocker **live-reproduced by worker** (read-only manifest_audit run, exit 1): **56 FAILs / 26 distinct
  producers** (supersedes carried "51 drifts") + 4 infra (Makefile, csproj, Exporter.cs, packages.lock.json)
  + blender 5.3.0→5.3.1; non-refresh FAILs: `w5e-guard-state-tree.md` missing/decreased 1→0 (regen owed),
  `parse_vfx` no longer declares `gen:vfx`. Needed stamps require `APPROVED_BY` (Makefile `:262-321` guards,
  BETA-09 attestation `tools/audit_baseline.attestation.jsonl`). **NOT fabricatable** — owner attests after
  regen at clean HEAD. Env: `oracle_gate` 241 UNRESIDENT, `visual_gate` odiff missing (unchanged).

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
| T10-07 materials | SPLIT | layered-MIC emission for 78 MICs (CED.MaterialLayers, (Association,Index) keys) |
| T10-08 weather | KEEP + PORT-MISSING | wire StealthScore MPC rate/filter; fix stale :20-22 header |
| T10-09 court | 63 downgrades | mass relabel to STILL_UNVERIFIED with closers above (Wave 2) |
| T10-10 dead code | 0 dead, 2 test-only (+bridge dormant) | wire-or-delete blendspace_evaluator/umg_layout_builder; audit: 56 live FAILs need owner APPROVED_BY after regen |

## T10-09 Wave-2 EXECUTION (2026-12-12, branch `cycle5-w2-t10`)

Court executed: **67 `PORT_DECISION` → `STILL_UNVERIFIED`** (integer lines per T10-09 table incl.
guard_ai:149 and the weather/mission single-owner pair 04-32) **+ 6 `"PORT DECISION:"` →
`"STILL_UNVERIFIED:"` notes** (`input_actions.gd` PORT_DECISIONS rows 353,358,369,374,379,385) —
73 token swaps, 26 files, closers/rationale preserved verbatim. Reflow only at
`niagara_library.gd:24-26` (+3 chars crossed gdstyle 100-col limit; comment re-wrapped, 0
behaviour). MECHANISM 10 untouched, byte-identical to HEAD: `input_actions` 12,249,290,343,690,730,767;
`input_context:80`; `guard_ai:237` (historical downgrade note); `hud:2531` (negation).
Census: `grep -rn PORT_DECISION game/src` **77 lines/27 files → 10 lines/4 files** (before from
`git grep HEAD`, after live; independent auditor recomputed both).

Proofs (auditor, verbatim quoted): per-line token proof `new == old.replace(...)` PASS on all
73 lines (`MECHANISM lines touched: NONE`); token-stream identity mod token+`##` markers after
reflow PASS on 26/26 files; `git diff -w --stat` = `26 files, 75+/74−` (reflow +1/−1).
No `game/src` code branches on the literal token (grep 0); changed string payloads are data
rows (`PARAM_STATUS`/`RENDERER_FALLBACK`/`UNUSED_MONTAGE_FAMILIES`/input notes) — one test
consumer (`test_r1_niagara_status.gd:187`) survives via its `"budget"` fallback arm.
gdstyle (25 touched `.gd`): **1887 → 1887 warnings, 0 errors, exit 0** both sides (auditor
caught the transient +1; reflow closed it). Compile: **not verified in this tree** — auditor
run exit 1 `scripts checked: 687, broken: 303` from missing `game/.godot` import (env
cascade hits untouched files too); see coordinator note. Tests under `game/tests` still
assert the old literal in ~8 exploratory checks — quarantined evidence per Wave-2 directive,
not gating; a literal-sweep of tests is Wave-3 hygiene.

## T10-A03 Wave-2 EXECUTION — Materials T-slot (`T` param) (2026-12-12, branch `cycle5-w2-t10`)

**Verdict: NOT derivable from dumps — ledger disposition KEPT, no `texs` slot added.**
`tools/parser_ignored_params.json:1278` (`T` → `[R5:carried-renderer]`, "28x cached_texture")
stands unchanged (A10 owns disposition docs; this lane owns `parse_materials.py` + consumers
and made **no code change** — an unproven slot would be invented art).

Evidence (all from `extracted/json`, main-tree read-only):

- `T` exists on exactly **one** master: `M_BasicCharSkinSSS_Profile`
  (`MSM_SubsurfaceProfile`). Group-3 order `RuntimeEntries[3]` names
  `[T, ORM, N, BaseColor, Mask, A, EyebrowMask]` ↔ `TextureValues[0..6]` =
  `[_T, _ORM, _N, _D, _Ma, _A, _Eyebrows_A]` (master default
  `T_GuardEnforcer_Head_02_T`). `M_BasicChar_Tintable` has **no** `T` param
  (its group-3 is `Normal/ORM/Emissive/BaseColorOpacity/Source Color Texture/
  Tint Mask/Pattern Alpha`), so `T` is SSS-master-specific, not a char-wide slot.
- **27 MIs** bind `T` (all parented to that master; after full-corpus scan of the
  2,565-entry `materials_index.json`), covering **15 distinct `_T` textures**
  (CivF/CivM Base×3, GuardEnforcer Body/Head/Head_02/Head_03, GuardSecurity Head,
  ThiefCotter Body/Head, ThiefNisha Body/Head). **Every one of the 27 also binds
  `BaseColor`→`_D`, `N`, `ORM`** — so `T` is provably *not* albedo/normal/ORM;
  the five defined `texs` slots (albedo/normal/orm/emissive/opacity) are already
  spoken for, and no tint-mask slot exists in `level_loader.gd` consumers.
- All 15 `_T` assets: `SRGB=False`, `TC_Grayscale` where authored (rest default),
  512–2048², single-channel (some 4-ch exports), per-pixel values mid-grey-heavy
  (e.g. `T_GuardEnforcer_Head_02_T` 1024² grey: modes 255/0/147) — i.e. a linear
  auxiliary scalar map, consistent with **either** an SSS-thickness map **or** the
  luma/blend input of the master's recolour chain (vectors `BaseColorReference/
  Target/Add` × Secondary/Tertiary + Eyebrows colours; `CachedExpressionData.
  FunctionInfos` = `MF_OSE_Color_Recolor`×2, `RGBToYCbCr`×3, `YCbCrToRGB`,
  `MakeFloat3`×6). The dumps cannot separate these two readings.
- **Missing evidence (exact):** the `UMaterialExpression` graph of
  `M_BasicCharSkinSSS_Profile` — which output pin `TextureParameterValues[T]` /
  group-3 `TextureValues[0]` feeds, and the internal wiring of
  `MF_OSE_Color_Recolor` (570-byte stub dump, 0 expression nodes). Proof of
  absence: 0 hits for `MaterialExpression`/`EditorOnlyData`/`"Expression"` in
  both master dumps and the Recolor function dump; `CachedExpressionData`
  carries only `ParameterInfoSet` names + flat values. Closer: a dump that
  includes `EditorOnlyData.Expression`/material-graph nodes (or Ghidra/Recon
  of the shipped `.uasset`), then re-test tint-luma vs thickness.

Counts (auditor-verifiable): materials carrying a `T`-derived slot **before 0 →
after 0** (no slot implemented). Before-state measured on the generated
`materials.json` (gitignored, `.gitignore:6`): 1,632 materials, slots
albedo 1377 / normal 1109 / orm 961 / emissive 219 / opacity 100, **0 with any
`_T.png` in `texs`** — the 15 `_T` PNGs already sit under
`game/assets/ue/Raw/Art/Character/**` in the main tree but bind to nothing.
Ledger "28x" vs live scan (27 MI binds + 1 master default = 28 param
occurrences): consistent; corpus scan found no other master defining `T`.

Checks: `python3 -m py_compile tools/parse_materials.py` → OK (unchanged file);
0 `.gd` files touched → gdstyle delta none (consumer files unmodified);
`game/data/generated/materials.json` not regenerated (gitignored + no slot change).

## A10 Appendix — Asset disposition audit (Wave-2, cycle5-w2-t10)

Scope: 3 mandated groups. Method: package-path regex sweep (per-asset `/Game/...`/`/Engine/...`/`/UltraDynamicSky/...` pkg, derived from each Soruce file's own `Package` field; 1 case mismatch corrected) over TAT-2 `extracted/json` (12,557 files), main-checkout `game/data/generated`, and port `game`+`tools`; payload existence under `extracted/assets/{TAT/Content/,}` (`*.glb`/`*.png`); 3-per-class content spot-checks in Soruce JSONs. `extracted/`+`generated/` are gitignored — evidence read from main checkout, verdicts apply to w2-t10 `HEAD 5e59c9f8` + this appendix. Counts below are live greps this session (auditor re-grep required before sign-off).

### A10-1 BP_PerfTest_Camera — verdict: PROVEN EXCLUSION (perf-harness only)

- Shipped role: `BlueprintGeneratedClass` super `Class'OSEPerformanceTestCameraActor'` (`/Script/OSECore`); native `AOSEPerformanceTestCameraActor : ACameraActor` (`tools/ue4ss/output/CXXHeaderDump/OSECore.hpp:1738-1743`: `PerformanceTestCameraName@0x9E0`, `AllowRotation@0x9F0`), CDO = `OSECameraComponent` (OrthoWidth 512) + SceneRoot only; no gameplay properties.
- Placements: exactly 3 maps — `Maps/Guildhall/Guildhall_Perf` (27), `Maps/OldManor/OldManor_Perf` (32), `Maps/FTUE/FTUE_Perf` (12) = 71 `BP_PerfTest_Camera_C` actors (grep `PerfTest` over `extracted/json` = 4 files incl. the BP itself; `OSEPerformanceTestCameraActor` = 1 file). Generated `Guildhall_Perf.tatlevel.json` actors = 27×`BP_PerfTest_Camera_C` only. No non-`_Perf` map references it.
- Port: `grep -rn BP_PerfTest_Camera|PerfTest game/` = **0**; `tools/` = 2 allowlist hits only (`tools/audit_allowlists.json:116,157` classifying the `.uasset` `perf_harness` disk-missing). No consumer invented. **Verdict: scope-exclusion recorded; do NOT port.**

### A10-2 SM_thick / SM_thin — verdict: REAL PLACEMENTS; CONSUMER BUG FIXED (first-renderer drop)

- Shipped referencer (sole): `NS_GooPipe_Enabled` mesh renderers — `NiagaraEmitter_3`→`SM_thick` (`/Game/VFX/Meshes/SM_thick.2`, slot `MI_loopableLiquid_thick`, authored mat `/Engine/EngineMaterials/WorldGridMaterial`), `NiagaraEmitter_4`→`SM_thin` (slot `MI_loopableLiquid_thin`, authored mat `M_GooPipe`); grep `SM_thick|SM_thin` over `extracted/json` = 2 files each (own dump + `NS_GooPipe_Enabled.json`). Chain upward: `BP_GooPipe` `EnabledParticles`→`NS_GooPipe_Enabled`; generated levels place it 90× (Guildhall) + 45× (OldManor) with `BP_GooPipe_C` actors 90/45; port `goo_pipe.gd:289` requests the system live.
- Producer (already wired): `parse_vfx.py` → `vfx/systems.json:11972-73,11991,12016` (`referenced_meshes` + both renderers, scale 0.1, override `MI_GooPipe`); `mesh_materials.json` + provenance carry both (GLB found). Payloads present (`SM_thick.glb`/`SM_thin.glb`).
- Bug (proven): `level_loader.gd` spawned only `mesh_recs[0]` (`NS_GooPipe_Enabled` has **5** mesh renderers: SM_thick, SM_thin, Splash03, Splash01, Splash04; 21/42 mesh systems are multi-renderer, 87 total) → SM_thin + 3 others silently dropped. Fix (this commit): resolve **all** mesh renderers, one chunk variant each (`_r<N>` suffix when >1; legacy name/counters when 1), billboard fallback preserved; new census `niagara_mesh_renderers`; active/event-gated stay placement-units.
- Proof: `tools/godot --headless --path game --import` exit 0, then `probe_niagara.gd` **PASS** (`NIAGARA_PROBE files=107 authored=3695 nodes=735 mesh(inst/sys/miss)=1823/11/3`, exit 0). Before the fix the same probe (run1, partially-missing Content) showed `356/3/11` — the drop, live. `test_r1_niagara_status.gd` unchanged (still pins 87 carried renderers).
- Residual (honest): mesh surface still uses the system tint chain (authored VFX graph not reproducible — pre-existing `STILL_UNVERIFIED` at the site); 3 placed mesh systems still miss (counted). Niagara emitter-graph playback (which emitter fires) remains the existing billboard approximation — shapes now all spawn, timing semantics unchanged.

### A10-3 The 112 Soruce-only JSONs — verdict: NOT zero-consumer blanket; per-class dispositions below

Inventory reproduced exactly: in `TAT-Soruce/extracted/json` (12,669) but not `TAT-2/extracted/json` (12,557) = **112** (Test 62 = LevelKits/Graybox 49 + Art 11 + FieldNodes 2; Movies 18; Engine 17; Editor 12; UDS 3 = `TAT/Plugins/UltraDynamicSky`). Package-ref sweep: **98/112 have ≥1 shipped referencer** in TAT-2 extracted (Test 56/62, Movies 18/18, Engine 17/17, Editor 4/12, UDS 3/3); **46/112 appear in generated** port data (42 via `mesh_materials*`/levels incl. graybox, `EngineMeshes/Sphere`+`SM_Shape_Cube_1M` via `vfx/systems.json`, `daylight` via `ibl/`+`weather/`); only **10 never referenced anywhere** (8 Editor ClassIcons + `FS_BaseField_EDITORCOPY` + `Blank_N` under its lowercase pkg `/Game/Test/Art/Nisha_ShaderTest/AdvancedFresnelSegment/textures/Blank_N` → `MI_CallingCard_Spider:64`). Task premise 'zero-consumer per class' is **REFUTED** for Test/Movies/Engine/UDS and Editor/Icons; true only for Editor/ClassIcons + base field node. Spot-checks (3+/class, Soruce types/keys): graybox `StaticMesh{StaticMaterials,AggGeom,ExtendedBounds}` only; primitive same; grunge/icon/sky/UDS `Texture2D{ImportedSize,…}` (+sky curves `CurveLinearColor{FloatCurves}`, `daylight` `TextureCube`, VT `VolumeTexture`); movies `FileMediaSource{FilePath}`/`MediaPlayer{PlayOnOpen}`/`MediaTexture{MediaPlayer}`; fieldnode `BlueprintGeneratedClass`+`FieldSystemComponent{Field Magnitude}` — **no hidden gameplay fields in any sampled class** (values live in the shipped referencers, which TAT-2 already carries). Table: refs = TAT-2 extracted files citing the pkg; gen = generated files citing it; payload = `extracted/assets` sidecar.

| Asset (Soruce rel) | Shipped type | Producer | Consumer (shipped → port) | Verdict |
|---|---|---|---|---|
| `Editor/ClassIcons/T_TATWeatherManagerIcon.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWActorSpawnBucketAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionGoalsAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionPatronAccoladeAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionPatronComplicationAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionPatronRuleSetAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/ClassIcons/T_TOWMissionSpawnDataAsset.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | EXCLUDED zero-consumer (editor-only) |
| `Editor/Icons/T_Pedestrian.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | CONSUMED-SHIPPED editor-icon only; no port consumer |
| `Editor/Icons/T_Swordsman.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | CONSUMED-SHIPPED editor-icon only; no port consumer |
| `Editor/Icons/ammo-box-128.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | CONSUMED-SHIPPED editor-icon only; no port consumer |
| `Editor/Icons/jug-128.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | CONSUMED-SHIPPED editor-icon only; no port consumer |
| `Engine/Content/EngineMeshes/Sphere.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=1; payload=- | CONSUMED-VIA-NAME-COLLISION (generated systems.json; live path miss counted) +BasicShapes GLB present |
| `Engine/Content/EngineSky/C_Sky_Cloud_Color.json` | CurveLinearColor | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=- | CONSUMED-SHIPPED via BP_WeatherPreset curves (parse_weather _cdo_color) |
| `Engine/Content/EngineSky/C_Sky_Horizon_Color.json` | CurveLinearColor | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=- | CONSUMED-SHIPPED via BP_WeatherPreset curves (parse_weather _cdo_color) |
| `Engine/Content/EngineSky/C_Sky_Zenith_Color.json` | CurveLinearColor | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=- | CONSUMED-SHIPPED via BP_WeatherPreset curves (parse_weather _cdo_color) |
| `Engine/Content/EngineSky/SM_SkySphere.json` | BodySetup | Soruce-only JSON (uncopied) | refs=2 (blueprint/material+other); gen=1; payload=.glb,.materials.json | CONSUMED (generated level + GLB; loader RE-B-14 comment) |
| `Engine/Content/EngineSky/T_Sky_Blue.json` | Texture2D | Soruce-only JSON (uncopied) | refs=2 (asset+blueprint/material); gen=0; payload=.png | SHIPPED-REF (M_Sky); no port consumer proven |
| `Engine/Content/EngineSky/T_Sky_Clouds_M.json` | Texture2D | Soruce-only JSON (uncopied) | refs=2 (asset+blueprint/material); gen=0; payload=.png | SHIPPED-REF (M_Sky); no port consumer proven |
| `Engine/Content/EngineSky/T_Sky_Stars.json` | Texture2D | Soruce-only JSON (uncopied) | refs=4 (asset+blueprint/material); gen=0; payload=.png | SHIPPED-REF (M_Sky); no port consumer proven |
| `Engine/Content/EngineSky/VolumetricClouds/T_CloudMask.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=.png | SHIPPED-REF asset; no port consumer proven |
| `Engine/Content/EngineSky/VolumetricClouds/T_CloudPattern.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=.png | SHIPPED-REF asset; no port consumer proven |
| `Engine/Content/EngineSky/VolumetricClouds/T_Profile_08.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=.png | SHIPPED-REF asset; no port consumer proven |
| `Engine/Content/EngineSky/VolumetricClouds/VT_Lightning.json` | VolumeTexture | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=- | SHIPPED-REF only; no payload, no consumer |
| `Engine/Content/EngineSky/VolumetricClouds/VT_PerlinWorley_Balanced.json` | VolumeTexture | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=- | SHIPPED-REF only; no payload, no consumer |
| `Engine/Content/MapTemplates/SM_Template_Map_Floor.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (other); gen=1; payload=.glb,.materials.json | CONSUMED (generated CluesSpawner_Gym level + GLB) |
| `Engine/Content/MapTemplates/Sky/Desert_Outer_HDR.json` | TextureCube | Soruce-only JSON (uncopied) | refs=4 (other); gen=0; payload=- | SHIPPED-REF only; no payload, no consumer |
| `Engine/Content/MapTemplates/TilingNoise05.json` | Texture2D | Soruce-only JSON (uncopied) | refs=9 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (9 materials); no port consumer proven |
| `Engine/Content/MapTemplates/daylight.json` | TextureCube | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=2; payload=- | PRODUCER+CONSUMED (ibl/cubemaps + weather; cubemap_loader.gd:8) |
| `Movies/IntroCinematic/IntroCinematicMediaPlayer.json` | MediaPlayer | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER sidecar of above (wrapper); no separate consumer |
| `Movies/IntroCinematic/IntroCinematicMediaPlayer_Video.json` | MediaTexture | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=- | PRODUCER sidecar of above (wrapper); no separate consumer |
| `Movies/IntroCinematic/IntroCutscene_animatic_v2.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer.json` | MediaPlayer | Soruce-only JSON (uncopied) | refs=14 (widget); gen=0; payload=- | PRODUCER sidecar of above (wrapper); no separate consumer |
| `Movies/Tutorial/FTUE/FTUE_Infographic_Mediaplayer_Video.json` | MediaTexture | Soruce-only JSON (uncopied) | refs=1 (asset); gen=0; payload=- | PRODUCER sidecar of above (wrapper); no separate consumer |
| `Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/advanced_change_match_difficulty_tutorial_02.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/crouching_noise_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/lean_and_turret_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/lockpicking_tutorial_video.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/shadoworb_tutorial_01.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/shadoworb_tutorial_02.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/shadoworb_tutorial_03.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/smokebomb_los_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/sprinting_noise_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/takedown_tutorial_video.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/vistara_diamond_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `Movies/Tutorial/FTUE/walking_noise_tutorial.json` | FileMediaSource | Soruce-only JSON (uncopied) | refs=1 (widget); gen=0; payload=- | PRODUCER+INDEX (convert_videos->videos.json; playback PORT-MISSING) |
| `TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/DLWE_Radial_Brush.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (materials); no port consumer proven |
| `TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/Mask_Brushes/Brush_Circle.json` | Texture2D | Soruce-only JSON (uncopied) | refs=2 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (materials); no port consumer proven |
| `TAT/Plugins/UltraDynamicSky/Content/Textures/Weather/Mask_Brushes/Brush_Radial.json` | Texture2D | Soruce-only JSON (uncopied) | refs=2 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (materials); no port consumer proven |
| `Test/Art/Grunge/Grunge_Floor_Wear_01.json` | Texture2D | Soruce-only JSON (uncopied) | refs=2 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (loot/weather materials); no port consumer proven |
| `Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_01.json` | Texture2D | Soruce-only JSON (uncopied) | refs=3 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (loot/weather materials); no port consumer proven |
| `Test/Art/Grunge/Grunge_Floor_Wear_A_DirtMask_02.json` | Texture2D | Soruce-only JSON (uncopied) | refs=10 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (loot/weather materials); no port consumer proven |
| `Test/Art/Grunge/T_Grunge_Tiling_01a.json` | Texture2D | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=0; payload=.png | SHIPPED-REF (loot/weather materials); no port consumer proven |
| `Test/Art/Nisha_ShaderTest/AdvancedFresnelSegment/Textures/Blank_N.json` | Texture2D | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=.png | SHIPPED-REF via lowercase pkg (MI_CallingCard_Spider); no port consumer proven |
| `Test/Art/Primitives/SM_Shape_Cube.json` | BodySetup | Soruce-only JSON (uncopied) | refs=3 (blueprint/material); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/Art/Primitives/SM_Shape_Cube_1M.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/Art/Primitives/SM_Shape_Cylinder.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (blueprint/material); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/Art/Primitives/SM_Shape_NarrowCapsule.json` | BodySetup | Soruce-only JSON (uncopied) | refs=6 (blueprint/material+level); gen=6; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/Art/Primitives/SM_Shape_Plane.json` | BodySetup | Soruce-only JSON (uncopied) | refs=6 (level); gen=8; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/Art/Primitives/SM_Shape_Sphere.json` | BodySetup | Soruce-only JSON (uncopied) | refs=21 (blueprint/material+level+other); gen=14; payload=.glb,.materials.json | PRODUCER+CONSUMED (mesh_materials/levels/systems + GLB) |
| `Test/FieldNodes/FS_BaseField_EDITORCOPY.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=0 (-); gen=0; payload=- | EXCLUDED zero-consumer (base; only Radial copy referenced) |
| `Test/FieldNodes/FS_RadialField_EDITORCOPY.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=6 (blueprint/material); gen=0; payload=- | SHIPPED-REF (6 BPs, editor-copy field); no port consumer |
| `Test/LevelKits/Graybox/BP_BlockingSpike_3x12m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=4 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_BlockingSpike_3x6m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=4 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_GB_DoorSolo.json` | AIPerceptionStimuliSourceComponent | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_GB_Window_6x5.json` | AIPerceptionStimuliSourceComponent | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_Ceiling_DrywallBeam.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Concrete.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=3 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Granite.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Floor_Wood.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=7 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=3 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_6m_Int_4m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Ext_8m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_4m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=1 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/BP_LineMesh_GB_Wall_Int_6m.json` | BlueprintGeneratedClass | Soruce-only JSON (uncopied) | refs=2 (level); gen=0; payload=- | PRODUCER+CONSUMED via actor class (generated levels; BP_LineMesh expansion) |
| `Test/LevelKits/Graybox/GB_ArchTunnel_6x5x3m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=4; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_ArchTunnel_6x5x6m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_ArchTunner_6x8x6m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=4; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Arch_4x5.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=4; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Ceiling_2x2.json` | BodySetup | Soruce-only JSON (uncopied) | refs=2 (level); gen=4; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Cube_1m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=3 (level); gen=5; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Cube_2m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=6; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Cube_3m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Cube_6m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=5 (level); gen=10; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Door_3x5.json` | BodySetup | Soruce-only JSON (uncopied) | refs=0 (-); gen=4; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_FenceA.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Floor_2x2.json` | BodySetup | Soruce-only JSON (uncopied) | refs=33 (level); gen=15; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Floor_3x2.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Floor_3x3.json` | BodySetup | Soruce-only JSON (uncopied) | refs=4 (level); gen=7; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Floor_4x4.json` | BodySetup | Soruce-only JSON (uncopied) | refs=16 (level); gen=13; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Floor_6x6.json` | BodySetup | Soruce-only JSON (uncopied) | refs=30 (level); gen=31; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_GateB.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Pillar_5m_NoCover.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_RailingA_1m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_RailingA_Corner.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_RoofShedB_EndL.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_RoofShedB_Mid_3m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Stairs3x3m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Wall_3x5.json` | BodySetup | Soruce-only JSON (uncopied) | refs=9 (level); gen=14; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Wall_3x6x3m.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Wall_6X8.json` | BodySetup | Soruce-only JSON (uncopied) | refs=7 (level); gen=10; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_WindowB.json` | BodySetup | Soruce-only JSON (uncopied) | refs=3 (blueprint/material); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_WindowE.json` | BodySetup | Soruce-only JSON (uncopied) | refs=0 (-); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_WindowStaticC.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_WindowStaticE.json` | BodySetup | Soruce-only JSON (uncopied) | refs=0 (-); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Window_3x5.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/GB_Window_6x5.json` | BodySetup | Soruce-only JSON (uncopied) | refs=0 (-); gen=2; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/Graveyard/GB_GraveC.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/Graveyard/GB_GraveF.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Graybox/SM_Ceiling_DrywallBeam.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated levels/mesh_materials + GLB) |
| `Test/LevelKits/Mansion/curtain_001_curtain_001.json` | BodySetup | Soruce-only JSON (uncopied) | refs=1 (level); gen=3; payload=.glb,.materials.json | PRODUCER+CONSUMED (generated MainMenu level + GLB) |

Class roll-up: Test 62 = 42 PRODUCER+CONSUMED (35 graybox meshes + curtain + 6 primitives) + 13 BP-graybox PRODUCER+CONSUMED-via-actor-class + 4 grunge SHIPPED-REF + Blank_N SHIPPED-REF + FS_Radial SHIPPED-REF + FS_Base EXCLUDED. Movies 18 = 15 FileMediaSource PRODUCER+INDEX (`.mp4`→`.ogv` via `convert_videos.py`, `Makefile:149`; `tutorial_ui.gd:36-88` indexes 14 + 8 unbound + SplashScreen; playback PORT-MISSING — no `VideoStreamPlayer` in port) + 3 wrappers. Engine 17 = daylight PRODUCER+CONSUMED + Sphere NAME-COLLISION + SM_SkySphere/SM_Template_Map_Floor CONSUMED + 3 C_Sky curves SHIPPED-via-preset + 8 sky/cloud textures SHIPPED-REF + VT×2/Desert HDR SHIPPED-REF-no-payload. Editor 12 = 4 Icons SHIPPED-editor-only + 8 ClassIcons EXCLUDED. UDS 3 = SHIPPED-REF, no consumer proven. **No code wired for A10-3** — every consumed row already flows through existing producers (levels/materials/vfx/weather/videos); the uncopied JSONs themselves are redundant with GLB/PNG/MP4 payloads TAT-2 already carries. Copying them in would be churn without a consumer change.

Verification: `gdstyle` on the 2 touched `.gd` = 571 warnings (baseline 569 at HEAD; +2 `quality/max-file-length` threshold crossings from file growth — warn-only per `gdstyle.toml`); `probe_niagara.gd` PASS quoted above; `py_compile` n/a (no `.py` touched); Godot compile of run = pass (probe executed both scripts). Link to `Main` generated/assets used for evidence only; symlinks removed before commit (`git status` clean except the 2 code files + this doc).
