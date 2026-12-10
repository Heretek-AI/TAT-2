# Cycle 2 Phase B — 09_merge_validate (RE & PROVE, read-only)

HEAD `a70ac6e3` (audit enumeration at `2753348e`/`6ff4bff5`; no drift in any cited
code line — verified live). Inputs: `docs/loop/MASTER_PROMPT.md`,
`docs/loop/cycle_2/audit/INDEX.md`, `docs/loop/cycle_2/audit/09_merge_validate.md`
(audit 09-01…09-13 + PF15/Q38 enumeration :28-63),
`docs/audit_post_rewrite/PORT_DECISION_INVENTORY.md` (160 rows).
Mode: read-only. No Godot run, no code edited; sole write this file.
Format: `C2-09-<n>|inventory ref|verdict|Godot/consumer file:line|UE exact proof|action`.
PF-now = Phase-C PROVEN-FIXABLE now (complete authored replacement specified +
live-bindable; inventory PF definition :20-24). Verdicts use the 5 labels
(MASTER_PROMPT:24).

**PF/Q verdict histogram (53 rows, C2-09-01…53; recount-verified):**
VERIFIED_EXACT 7 · MISMATCH_CONFIRMED 29 · INVENTED_IN_PORT 12 ·
MISSING_IN_PORT 1 · STILL_UNVERIFIED 4 = 53. By origin: PF 15 =
VE 7 (01,09,19,20,25,37,38 — already bound live) · MC 7 (21,22,23,24,39,40,41)
· MIP 1 (31). Q 38 = VE 0 · MC 22 · IIP 12 · SU 4 (03,10,11,16).
**PF-now YES = 12** (05,07 removals; 21,22,23,24,31,37,38,39,40,41 binds —
37/38 remainder is header/producer-leg only; strict new parity-bind = 10).
Already-bound PF (no Phase-C work): 01,09,19,20,25,37,38.

Coordination: `cycle2_06_ai_devices.md` (C2-06-20 gramophone tag-map leg
complements C2-09-43…45 magnitude leg, no conflict) and
`cycle2_04_world_lighting.md` (C2-04-3 flat funnel VE agrees C2-09-20;
C2-04-4/5/6 mismatch legs agree C2-09-21…24,28) landed mid-phase; 04 has no
cone/attenuation/Niagara-blend row against C2-09-19/25/58. 09 is inventory
owner: numbers below are canonical for cross-domain citation.

## Inventory tickets (53)

C2-09-01|PF `core/game_data.gd:1173`|VERIFIED_EXACT|`game/src/core/game_data.gd:1165`|`extracted/json/StringTables/Missions/Contracts/ST_Contract3_ElwayPapers.json:11` `Contract3.TItle`="In the Eye of the Beholder" (prior 02-03)|Bind already live Title→TItle at :1165; PF-now NO (no Phase-C work).
C2-09-02|Q `core/input_actions.gd:303`|MISMATCH_CONFIRMED|`game/src/core/input_actions.gd:303`|`game/data/generated/gameplay/input_actions.json` `IA_Ability_OpenThiefsignRadial`×8 (lines 1701,3425,5232,6225), IMC_Radial shipping (GAP-parse_input-1)|Signature occupies authored radial slot, radial unimplemented; PF-now NO. Same leg as C2-09-53.
C2-09-03|Q `ui/main_menu.gd:833`|STILL_UNVERIFIED|`game/src/ui/main_menu.gd:834`|`extracted/json/UI/Frontend/BPUI_TitleScreen.json:740-752` Quit→BPUI_ConfirmationWindow, :962 OnQuitGameConfirmed (SUB-02-30); `BPUI_MainMenu.json:313` Quit graph body not decoded|TitleScreen flow cannot be proven the port menu's authored flow; PF-now NO.
C2-09-04|Q `ui/map_clues_overlay.gd:11`|MISMATCH_CONFIRMED|`game/src/ui/map_clues_overlay.gd:11`|`docs/reference/clip_20261203_steam_full/clean/KF037_04m20s_map_first_floor.jpg` rail AUTO→ROOFTOP→SECOND→FIRST→BASEMENT (closure 02-94 Leg A; fresh 02-54)|AUTO proven shipped, KF proves rail only not keying replacement; PF-now NO.
C2-09-05|Q `ui/mission_prep_ui.gd:162`|MISMATCH_CONFIRMED|`game/src/ui/mission_prep_ui.gd:164`|No UMG counterpart in `extracted/json/UI/MissionLobby/BPUI_MissionLobby.json` (fresh 02-04 absence census)|Hook unset in shipped paths, authored default binds when unset — move/delete to harness now; PF-now YES (removal).
C2-09-06|Q `ui/mission_prep_ui.gd:180`|INVENTED_IN_PORT|`game/src/ui/mission_prep_ui.gd:182`|No 1280×720 pin property in `BPUI_MissionLobby.json` (prior 02-56; fresh 02-05)|No authored viewport size to bind; keep labelled SSIL render floor; PF-now NO.
C2-09-07|Q `ui/mission_prep_ui.gd:482`|MISMATCH_CONFIRMED|`game/src/ui/mission_prep_ui.gd:484`|No UMG counterpart in `BPUI_MissionLobby.json` (fresh 02-04)|Hook unset in shipped paths, authored stage binds when unset — move/delete to harness now; PF-now YES (removal).
C2-09-08|Q `ui/progression_ui.gd:29`|MISMATCH_CONFIRMED|`game/src/ui/progression_ui.gd:29`|`extracted/json/UI/Progression/BPUI_Ledger.json:80-96` `ProgressionTab:BPUI_Progression_C`, :620-635 TabId=ProgressionTab; `BPUI_Progression.json:35-45` TileView 1600×1000 (fresh 02-11)|Ledger hosting proven, no live bind restructures standalone panel; PF-now NO.
C2-09-09|PF `core/foyer_dressing.gd:47`|VERIFIED_EXACT|`game/src/core/foyer_dressing.gd:160`|`game/data/generated/levels/Buildings/Guildhall/Building_Guildhall_POI.tatlevel.json` lights[132] SpotLight 0.5 colour 82A7FF pos [28.8973,30.1446,-58.4065]; SM_Sphere2Count override MI_EmissiveShape (GAP-foyer_dressing-2)|MI_EmissiveShape already DB-bound :160-163 (scale stays PORT_APPROX); PF-now NO.
C2-09-10|Q `den_decoration_pedestal.gd:14`|STILL_UNVERIFIED|`game/src/missions/den_interactables/den_decoration_pedestal.gd:14`|`extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json` CDO idx2 `Properties={UberGraphFrame:{}}` only (03-05 TERMINAL)|DecoMgr values unrecoverable; keep labelled 3-cycle; PF-now NO.
C2-09-11|Q `thieves_den_hub.gd:17`|STILL_UNVERIFIED|`game/src/missions/thieves_den_hub.gd:17`|Same DecoMgr CDO census as C2-09-10 (03-05 TERMINAL)|Same TERMINAL leg; PF-now NO.
C2-09-12|Q `personal_quest.gd:17`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:17`|`extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json` Properties.Clues[3] + 02/03/04; DT_ClueFacts_Personal_Spider_01..04 (GAP-personal_quest-1)|Authored Spider chain mis-gated as expansion; enactment blocked by GAP-2/3/4 legs; PF-now NO.
C2-09-13|Q `personal_quest.gd:28`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:28`|Same GAP-personal_quest-1 CLS/DT census as C2-09-12|`chain()` inerting contradicts proven chain; needs start/gating legs; PF-now NO.
C2-09-14|Q `personal_quest.gd:32`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:32`|Same census as C2-09-12|Port JSON not proven 1:1 for authored CLS/DT data; PF-now NO.
C2-09-15|Q `personal_quest.gd:36`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:36`|Same census as C2-09-12|Error path inherits GAP-1 mis-gating (unreachable parity-only after :28); PF-now NO.
C2-09-16|Q `personal_quest.gd:164`|STILL_UNVERIFIED|`game/src/quests/personal_quest.gd:164`|Absence: BP_PersonalQuest=0 in extracted/json; CXXHeaderDump Personal_Spider=0 (GAP-personal_quest-4)|No UE start trigger found; PF-now NO.
C2-09-17|Q `personal_quest.gd:200`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:200`|GAP-1 census + GAP-personal_quest-2: CLS01[0] grants FoundLetter+ObjectiveComplete_Clue|`on_deploy` inerting contradicts authored grants; needs GAP-2 fix first; PF-now NO.
C2-09-18|Q `personal_quest.gd:242`|MISMATCH_CONFIRMED|`game/src/quests/personal_quest.gd:242`|Same GAP-personal_quest-1 census as C2-09-12|`on_hub_enter` inerting contradicts proven chain; PF-now NO.
C2-09-19|PF `level_loader.gd:10383`|VERIFIED_EXACT|`game/src/core/level_loader.gd:10378-10381`|04-63: authored outer_cone per record, Den path kept true cone; generic was `clampf(outer_cone,18,89)`, af597b73 dropped floor|Already bound at HEAD (0.5° Godot guard both paths); PF-now NO.
C2-09-20|PF `tat_sky.gdshader:49`|VERIFIED_EXACT|`game/src/core/tat_sky.gdshader:235-255`|evidence11 PS entry3297: t=1−Saturate(Dot(dir,(0,0,−1))); w=(t≤2⁻²⁵)?0:Exp(Log(t)·HorizonFalloff); out=base+(target−base)·w; no Overall multiply|DXIL funnel bound (aba091e4); fix stale :49 header only; PF-now NO.
C2-09-21|PF `tat_sky.gdshader:224`|MISMATCH_CONFIRMED|`game/src/core/tat_sky.gdshader:244-253`|BP_WeatherPreset_Base_Skybox RefreshMaterial: MapRangeUnclamped(Pitch,0,−90,0,1)→curve→absolute Horizon/Zenith/Cloud (stmts31/34/37); no view-dir map (FRESH-04-05)|Evaluate curves at sun-height pitch→absolute colours, delete view-up remap :250-251; PF-now YES.
C2-09-22|PF `tat_sky.gdshader:233`|MISMATCH_CONFIRMED|`game/src/core/tat_sky.gdshader:244-253`|Same BP stmts31/34/37 + gate absent 16/16 CDOs ⇒ flat default (FRESH-04-06)|Same replacement as C2-09-21 at branch site; PF-now YES.
C2-09-23|PF `weather_visuals.gd:21`|MISMATCH_CONFIRMED|`game/src/core/weather_visuals.gd:315-317`|BP stmts72-75 flat branch sets Overall; curve stmts31/34/37 never set Overall (evidence11 additive funnel)|Make Overall flat-branch-only; PF-now YES.
C2-09-24|PF `weather_visuals.gd:312`|MISMATCH_CONFIRMED|`game/src/core/weather_visuals.gd:306-317`|Same BP stmts72-75 vs 31/34/37 proof as C2-09-23|Same flat-only bind at `_authored_sky_color`; PF-now YES.
C2-09-25|PF `level_loader.gd:8762`|VERIFIED_EXACT|`game/src/core/level_loader.gd:8755-8758,10382-10394`|FRESH-04-20: `ULocalLightComponent` (Engine.hpp:17375-17385) authors no per-light exponent — inverse-square renderer law|All paths already 2.0 at HEAD (af597b73); PF-now NO.
C2-09-26|Q `weather_visuals.gd:24`|INVENTED_IN_PORT|`game/src/core/weather_visuals.gd:334-336`|04-9[fallback]: ×0.55 proven invented, no BP cross-fade (BP always absolute Horizon/Zenith/Cloud); unreachable on shipped presets|No authored replacement; fail-closed deletion is fixable removal, not parity bind; PF-now NO.
C2-09-27|Q `weather_visuals.gd:29`|INVENTED_IN_PORT|`game/src/core/weather_visuals.gd:358-360`|04-9[fallback]: ×0.6 proven invented, same BP absence as C2-09-26|Fail-closed deletion only; PF-now NO.
C2-09-28|Q `weather_visuals.gd:70`|MISMATCH_CONFIRMED|`game/src/core/weather_visuals.gd:631-634`|BP curve never sets Overall; DXIL cloud terms additive, no Overall×Cloud multiply (evidence11)|Remove `*=overall` leg only; cloud stack invented FBM has no complete replacement; PF-now NO.
C2-09-29|Q `weather_visuals.gd:322`|INVENTED_IN_PORT|`game/src/core/weather_visuals.gd:336`|04-9[fallback] ×0.55 as C2-09-26|Delete ×0.55 leg fail-closed; PF-now NO.
C2-09-30|Q `weather_visuals.gd:346`|INVENTED_IN_PORT|`game/src/core/weather_visuals.gd:360`|04-9[fallback] ×0.6 as C2-09-27|Delete ×0.6 leg fail-closed; PF-now NO.
C2-09-31|PF `thief_character.gd:3554`|MISSING_IN_PORT|`game/src/player/thief_character.gd:3579-3583`|`BP_Player_Base[133]` TryToAutoMantleDuringScramble=true, _scrambleEnabled=true, ScrambleSpeed100/duration0.25/MaxAngleFacing40, ST12{250/225/120}, ST13{125/225/120}; GA_Traversal_Climb SuperStruct=OSEGameplayAbility_CharacterScramble (05-17)|Implement scramble consumer with proven values; PF-now YES.
C2-09-32|Q `slithersap_projectile.gd:27`|INVENTED_IN_PORT|`game/src/player/slithersap_projectile.gd:27-29`|`BP_MagicSlime_ExplodingProjectile` CDO MinExplosionVelocity=500, ExplosionDelayTime=0.0 only; no settle/despawn field (07F-55)|No authored despawn to bind; PF-now NO.
C2-09-33|Q `slithersap_projectile.gd:68`|INVENTED_IN_PORT|`game/src/player/slithersap_projectile.gd:79-82`|Same sap CDO census as C2-09-32|Same; PF-now NO.
C2-09-34|Q `thief_character.gd:164`|MISMATCH_CONFIRMED|`game/src/player/thief_character.gd:163-171`|`CT_WireCrank.CrankDuration` Keys[{0,6.0},{2,4.0}] on Upgrade.Wire.CrankTime rank (05-53/05-55); GA_Hotwire_Crank MinimumCrankTime=0.5|Rank-0 6.0 exact but rank policy unadjudicated, no upgrade tracking; PF-now NO.
C2-09-35|Q `thief_character.gd:2206`|MISMATCH_CONFIRMED|`game/src/player/thief_character.gd:2227-2240`|`DT_GearMetadata` VistaraDiamond InputAction=IA_ToolSelect_EquipVistaraDiamond, "see traps and treasures"; GA_ToggleVistaraDiamondTool→GE ThiefVision; KF20/21 THROW prompt observed|THROW counterpart KF-only, no bindable legend string; PF-now NO.
C2-09-36|Q `thief_character.gd:4723`|INVENTED_IN_PORT|`game/src/player/thief_character.gd:4759-4762`|`DT_HearingStimProperties` 54-row census Dash=[]; GA_Dash/BP_Dash_Tool Noise grep=0 (05-05/05-56)|Delete 3.0m emit — removal only; PF-now NO.
C2-09-37|PF `security_turret.gd:64`|VERIFIED_EXACT|`game/src/devices/security_turret.gd:60-87`|BP_SecurityTurret GetLightFlickerInterval 0.0/0.1/0.2 + ToggleLight binary 1.0/0.0 (evidence12:195-197); 06-65 VERIFIED|Constants already bound :81-87; drop stale undumped header; PF-now YES (header-only remainder).
C2-09-38|PF `security_turret.gd:56`|VERIFIED_EXACT|`game/src/devices/security_turret.gd:84-87,966-970`|UpdateLightColor ×7 branches incl. Triggered (0.961,0.153,0.145,1), Friendly (1.0,0.749,0.125,1)teal branch bound live (evidence12:192-194)|Tuples bound; `friendly_detected` producer still owed (separate leg, :207); PF-now YES for tuple leg.
C2-09-39|PF `guard_placement.gd:18`|MISMATCH_CONFIRMED|`game/src/missions/guard_placement.gd:18-21,89-127`|`Guildhall_Gameplay.json` BP_MissionSpawner_Character_C_0 VariationSpawner SpawnType=Always + SV gating, Layers=difficulty/scene (GAP-guard_placement-3)|Replace one-per-layer pick with Always+Layers gating; PF-now YES.
C2-09-40|PF `guard_placement.gd:21`|MISMATCH_CONFIRMED|`game/src/missions/guard_placement.gd:21`|116-marker census all AlwaysSpawn; no count field in TATSpawnerComponent (TAT.hpp:12715-12749)|Remove 4/6/8 cap with C2-09-39 fix; PF-now YES.
C2-09-41|PF `mission_controller.gd:5073`|MISMATCH_CONFIRMED|`game/src/missions/mission_controller.gd:5073-5086`|Same 116-marker GAP-3 census; difficulty in Layers, no authored cap|Delete GUARD_LIMIT_* cap at spawn site; PF-now YES.
C2-09-42|Q `hearing_data.gd:95`|MISMATCH_CONFIRMED|`game/src/ai/hearing_data.gd:95-103`|`DT_HearingStimProperties` 54 rows Footstep_Walking 400cm / Footstep_Running 2000cm, no Crouch row (05-59)|Crouch≡Walking invented; author crouch mapping/range; PF-now NO.
C2-09-43|Q `audio_manager.gd:433`|INVENTED_IN_PORT|`game/src/core/audio_manager.gd:427-435`|`BP_Phonograph.ReportAiNoise` period 2.0s graph-pinned (evidence12:170-173); DT Phonograph magnitude 0.0/0, no Loudness field|10.0m sourceless; pin magnitude from native/Ak or silence legacy emit; PF-now NO. Cross-ref cycle2_06 C2-06-20 (tag map leg closed there, magnitude leg open here).
C2-09-44|Q `audio_manager.gd:438`|INVENTED_IN_PORT|`game/src/core/audio_manager.gd:438-439`|Same DT 0.0/0 leg as C2-09-43|Replace const only with sourced magnitude; PF-now NO.
C2-09-45|Q `audio_manager.gd:1146`|INVENTED_IN_PORT|`game/src/core/audio_manager.gd:1144-1154`|ReportAiNoise tag/period authored 2.0s; magnitude PORT_DECISION, no authored metres|Same magnitude route as C2-09-43; PF-now NO.
C2-09-46|Q `security_turret.gd:49`|MISMATCH_CONFIRMED|`game/src/devices/security_turret.gd:49-54,105`|BP_SecurityTurret CDO VolumetricScatteringIntensity=0.0, SearchCone absent (F06-59)|Delete stale header + dead CONE_IDLE_COLOR; PF-now NO (stale-premise relabel, no parity bind).
C2-09-47|Q `vine_lock.gd:41`|MISMATCH_CONFIRMED|`game/src/devices/vine_lock.gd:39-41`|`BP_OneWayBarrier.json` RequiredTimeInsideOfShape=0.0:880, ExitGracePeriod=10.0:397 (GAP-vine_lock-3)|Resolve native SetEnabled/DetectionBox before rebinding 0.35s; PF-now NO.
C2-09-48|Q `vine_lock.gd:64`|MISMATCH_CONFIRMED|`game/src/devices/vine_lock.gd:64-65`|Same tracker 0.0/10.0 vs port 0.35 (GAP-vine_lock-3)|Keep labelled until native semantics pinned; PF-now NO.
C2-09-49|Q `mission_controller.gd:79`|MISMATCH_CONFIRMED|`game/src/missions/mission_controller.gd:79-82`|Same HL-3 leg, alias of VineLock.IMPACT_DWELL_SECONDS|Inherits GAP-vine_lock-3 ruling; PF-now NO.
C2-09-50|Q `mission_controller.gd:6138`|MISMATCH_CONFIRMED|`game/src/missions/mission_controller.gd:6138-6139`|Same HL-3 leg (GAP-vine_lock-3)|Same route; PF-now NO.
C2-09-51|Q `mission_controller.gd:6236`|MISMATCH_CONFIRMED|`game/src/missions/mission_controller.gd:6236-6238,6255`|Same HL-3 leg, foyer shatter tick dwell|Same route; PF-now NO.
C2-09-52|Q `world_pickup.gd:25`|MISMATCH_CONFIRMED|`game/src/interact/world_pickup.gd:25-42,196-218`|`BP_AmmoRefill_Pickup` amounts unserialized in JSON dumps (07-74); ErrorAmmoFull refusal live :206-210|TatDump BP_AmmoRefill bytecode for per-tool amounts; PF-now NO.
C2-09-53|Q `parity_governance.gd:73`|INVENTED_IN_PORT|`game/src/core/parity_governance.gd:73-79`|`IA_Ability_OpenThiefsignRadial`×8 generated input_actions.json, IMC_Radial shipping (GAP-parse_input-1)|Same leg as C2-09-02 (verdicts agree); implement radial or keep labelled expansion; PF-now NO.

## Pin-flip ledger — final verdicts (audit 09-04/05/06)

C2-09-54|09-04 errscan16|MISMATCH_CONFIRMED|`build/qa/e2e_errscan.sh:111`; `build/qa/e2e_errscan_allowlist.txt:59-65`; `tools/gate_ratchet.json` e2e_errscan.run_tests_ceiling=16|N/A-UE (gate discipline); git: 41433ed1 "8->16 pinned at measured maxima", allowlist 7 lines sum +8 over base 8, classes allowlisted not fixed; 21fba3a0 only followed pin|**Revert-or-justify: fix RID/teardown leaks at root and lower to 8, or keep 16 with corrected comment, per-class benign attribution + ratchet note.**
C2-09-55|09-05/09-13 completion regex|MISMATCH_CONFIRMED|`build/qa/e2e_errscan.sh:121`; `build/qa/run_gates_parallel.sh:216-217`; `build/qa/run_final_gates.sh:588`; `tools/gate_ratchet.json` e2e 311/311|N/A-UE; errscan+parallel generic `[0-9]+` vs serial pinned `(310|311) total=311` (995bdebf/41433ed1); sole compensation ratchet 311 floor (a18907f3)|**Revert errscan+parallel to pinned regex, or record ratchet-floor single-owner contract at all three sites and align serial (09-13).**
C2-09-56|09-06 shift-tap|STILL_UNVERIFIED|`game/tests/probe_shift_tap_hold.gd:97-115`|`IMC_Character.json` Mappings[13] IA_Movement_Run LeftShift + [17] IA_Movement_Dodge LeftShift (Triggers=[]; no context-priority evidence); port poll `thief_character.gd:2508`, invented window :702 (05-22)|**Restore tap/hold discrimination via velocity/impulse, or RE-prove EnhancedInput context resolution beyond double-bind and cite at pin; label 0.25s window.**
C2-09-59|09-07 stale-comment bundle|MISMATCH_CONFIRMED|`build/qa/e2e_errscan.sh:11,64,96,118`; `build/qa/e2e_errscan_allowlist.txt:8,58`; `game/tests/probe_shift_tap_hold.gd:11,118-120`; `tools/check_gate_ratchet.py:548`|Live: errscan :11/:96 say 8 vs :111 16; :118 "308/308" vs ratchet 311; allowlist :8 (33/2/10) vs 26/2/16, :58 "+6/8->14" vs +8/16; probe :11 no-sprint vs :103 sprint-on; checker invented ceiling 112 vs JSON 76|**Fix comments in same commit as C2-09-54/55/56; comment-only, no behaviour change.**

## Hygiene (audit 09-01/02/03/08) — PASS, no residuals

C2-09-57|09-01/02/03/08|VERIFIED_EXACT|`git log 32fd0e15..HEAD`; `.gitignore:63`|Forbidden-path grep empty (grep_exit=1, 46 commits); 9 breakpoint `.uid` on disk, `git ls-files`=0, check-ignore `*.uid`, status `!!`; temp.md absent; tree dirty only by sibling audit writes|**Keep. No residual hygiene ticket.** (Re-verified live @a70ac6e3.)

## Excluded Niagara P0 cross-check (not in the 53)

C2-09-58|Inventory :45-48 adjacent note|MISMATCH_CONFIRMED|`game/src/core/level_niagara.gdshader:19`|Live `blend_add` unconditional :19; loader decode `level_loader.gd:1336,1346` unused by shader path; FRESH-04-01 census materials GT376/Masked100/Additive92/AC5 vs placed GT27/Masked1/Additive11/AC1 (~73% wrong blend)|**Confirmed correctly excluded from 53 (no marker token, outside 160); ticket under 04_world_lighting as PF-now YES — split shader/material per authored `render.blend_mode`. Not a revert.**

## Notes

- Line drift since audit `6ff4bff5`: inventory anchors moved in sky/probe files
  (e.g. tat_sky :224→:244-253, thief :2206→:2227); all rows above cite live
  lines verified @a70ac6e3. PF rows 01/09/19/20/25/37/38 were already bound by
  intervening commits — inventory PF list is stale for those; Phase C must not
  re-implement them.
- Ratchet↔parallel binding drift (audit 09-11/09-12) is owned by 08_gates_ci
  Phase B; 09 records coordination only (C2-09-55 completion leg overlaps).
- Runtime behaviour **not verified** (no Godot run this phase, per brief).
