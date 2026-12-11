# A5 — Effects / Audio / Animation correctness audit (cycle 4)

- **Lead:** Depth-1 fleet lead A5 (effects/audio/animation), tat-2 25-agent audit.
- **HEAD verified:** `4acab3c22161d2bd4781433b538641b4edb4e4a5` (brief said `aee166a0`; live HEAD is `4acab3c2`, dirty tree owned by sibling agents — left untouched). Static + logs + dump analysis only; no Godot/GPU run (`not verified` for live playback/emission).
- **Method:** 4 read-only leaves fanned (≤5 concurrent): Niagara census, Wwise audio, AnimBP/animation, fairy/Vistara invented constants. Lead re-verified anchors live (`git rev-parse HEAD`, `systems.json`/`audio_events.json`/`audio_wwise.json`/`anims_meta.json` counts, `level_loader.gd:9567`, `vfx_manager.gd:95-96`, `weather_profile.gd:375`, `ui_toast.gd:60-69`).
- **dump2 preserved:** no edits under `docs/loop/dump2/` or `tools/re/offline_dump/dump2/`.
- **IDs:** unified A5-NN renumbering (leaf-local IDs discarded; leaf provenance noted per section).

## Census (headline)

| Surface | Dump / generated | Port consumed | Orphan / missing |
|---|---|---|---|
| Niagara systems (`game/data/generated/vfx/systems.json:1`, `system_count=120`) | 120 (21 graph-heavy, 70 mesh/ribbon, 29 sprite-only) | 17 emitted/switched-on (16 authored-active placed + `NS_Candelabras_Flame_Out`) | **103** (20 gated-placed = 2,260 instances invisible + 83 dynamic-only) |
| Niagara placements (107 `*.tatlevel.json`) | 3,695 across 37 systems | 1,048 authored-active spawned visible | **2,647 event-gated in 21 switched-off systems** (`probe_niagara.log:33`; pins `probe_niagara.gd:79-80`) |
| Wwise named events (`extracted/json/Audio/Events/`, `audio_events.json`) | 1,296 named (645 VO, 546 Play, 84 Stop, 16 Eqp, 5 toggles) | ~430–480 triggered incl. dynamic VO/emitter legs (~35%); 79 distinct literals in `game/src` | ~820–870 orphaned (344 VO unmapped, 83/84 Stop never fired, 21/23 music never started) |
| Wwise bank (`audio_wwise.json`) | 3,544 events (1,296 named + 2,248 unnamed ids), 645 VO lines, 90 emitters, 136 room beds, 23 music play events, 5,018 clips | 5,018 OGGs decoded present | 2,248 unnamed unreachable by name; 6 plugin-media unresolved |
| Anim clips (`anims_meta.json` stats) | 995 (782 sequences + 213 montages), 3,594 notifies, 235 montage sections | 109 distinct `AN_*` refs in `game/src` (11%); **14 montages played** | **199/213 montages unplayed (93%)**; 50 AnimBPs, 30 state machines / 127 states, 13 BlendSpaces + AimOffset — **0 in port** |

Only 6 exact `NS_*` literals exist in `game/src`: `NS_Candelabras_Flame`, `NS_Candelabras_Flame_Out`, `NS_Lightings_Guard`, `NS_LightningBeam_Continuous`, `NS_SecurityTurret_Desactivated`, `NS_SecurityTurret_Shooting`.

## Findings

### Niagara (leaf: A5-Niagara)

**A5-01 [P0] 20/21 event-gated placed systems never switched on — 2,260 instances invisible forever.**
Port: `game/src/core/level_loader.gd:9550-9554` switches off at load (`level_loader.gd:9567` warning); facade `vfx_manager.gd:554-573` → `level_niagara_culler.gd:89,115` has exactly one gameplay caller, `den_candelabra_area.gd:156-161` (candelabra flame on/off). Dump/receipt: `niagara_params.gd:270-301` (30-system `bAutoActivate=False` table), `docs/reports/logs/final/probe_niagara.log:33` (`2647 event-gated placements in 21 switched-off systems`). The other 20: `NS_SecurityTurret_Desactivated` 478, `NS_SecurityTurret_Destruction` 478, `NS_DoorBreakDust` 283, `NS_SecurityEye_Alerted`/`_Spotted` 181 ea, `NS_NoiseAlarm_TargetEffect` 136, `NS_GooPipe_Enabled`/`NS_GooTrails` 135 ea, `NS_ChestBreakDust` 93, `NS_WardZone_Shards` 80, `NS_EscapePoint` 25, `NS_PowerSupplyWall_BrokenState` 15, `NS_PowerSupply_Electrify` 11, `NS_LootAura` 9, `NS_TutorialFairy_Spawn` 5, `NS_WireSpline_Electrify_Idle` 5, `NS_WaterSinking_*` 1/4/4, `NS_LootGlint` 1.

**A5-02 [P0] Turret Destruction/Desactivated/Shooting: record-only stubs, zero emission.**
Port: `security_turret.gd:565-575` records `NS_SecurityTurret_Desactivated` only; `:1068-1078` records Shooting + procedural muzzle quad (`vfx_manager.gd:1577-1615`); stub `vfx_manager.gd:1566-1570` appends a string, emits nothing. Dump: `systems.json:33692` (`NS_SecurityTurret_Destruction`), `:34231` (Shooting); `BP_SecurityTurret.json:4756,4835` (`bAutoActivate:false`); placements `FTUE_Gameplay.tatlevel.json:1`.

**A5-03 [P0] SecurityEye Alerted/Spotted (181 ea) never activated; only Neutral shows.**
Port: `alarm_eye.gd:580,646` procedural crimson spot only; `NS_SecurityEye` grep in `game/src` = table rows `niagara_params.gd:289-290` only. Dump: `systems.json:32535` (`NS_SecurityEye_Alerted`); placements `FTUE_Gameplay.tatlevel.json:1`.

**A5-04 [P0] DoorBreakDust (283) / ChestBreakDust (93) break dust never fires.**
Port: ABSENT consumer; mentions only `niagara_params.gd:275,436`. Dump: `systems.json:6348`; placements `Building_Guildhall_POI.tatlevel.json:1`, `FTUE_Gameplay.tatlevel.json:1`.

**A5-05 [P0] GooPipe_Enabled (135) / GooTrails (135) never enabled; pipe sim runs FX-less.**
Port: `goo_pipe.gd:331,375,418` spawns blobs/puddles only; NS literal ABSENT (table `niagara_params.gd:278-279`). Dump: `systems.json:10676`; `BP_GooPipe.json:2635,2925` (`bAutoActivate:false`); placements `Guildhall_Gameplay.tatlevel.json:1`.

**A5-06 [P1] WardZone_Shards (80) placed-off; device fakes shards/veil.**
Port: comment-only `ward_zone.gd:29`. Dump: `systems.json` `Art/Effects/WardZones/NS_WardZone_Shards` (0/3 emitters, no renderers — degenerate in source too); placements `Guildhall_Gameplay.tatlevel.json:1`.

**A5-07 [P1] NoiseAlarm/PowerSupply/WireSpline/EscapePoint/TutorialFairy placed-off, no switch-on.**
Port: ABSENT for all; `NS_TutorialFairy_Spawn` sole mention `mission_controller.gd:1996` comment ("loader-spawned") — loader spawns it off. Dump placements: `Guildhall_Gameplay.tatlevel.json:1` (NoiseAlarm, PowerSupply_Electrify), `Guildhall_PeripheryA.tatlevel.json:1` (WireSpline), `FTUE_Geometry.tatlevel.json:1` (EscapePoint), `FTUE_Fairy.tatlevel.json:1` (TutorialFairy, BrokenState).

**A5-08 [P1] LootAura (9) / LootGlint (1) / WaterSinking (9 total): no consumer.**
Port: ABSENT (table only `niagara_params.gd:282-283,297-299`). Dump placements: `Building_Guildhall_POI.tatlevel.json:1`, `ThievesDenTest_Contracts.tatlevel.json:1`, `OldManor_Geo.tatlevel.json:1`.

**A5-09 [P1] `record_vfx_request` stub masks missing emission (guard beam pair).**
Port: `vfx_manager.gd:1566-1570`; callers `ranged_attack.gd:57-58,160-168` record `NS_Lightings_Guard`/`NS_LightningBeam_Continuous`, beam itself procedural cylinder (`guard_ai.gd:2106` → `vfx_manager.gd:1635` `spawn_lightning_beam`). Dump: catalogue entries in TakeDown_Electricity/Lightning folders, `systems.json`; no tatlevel placement (dynamic-only).

**A5-10 [P1] 81/84 dynamic-only gameplay systems have no consumer literal.**
Top evidence (23/23 or 14/14 emitters): `NS_Stamina_Bomb:37217`, `NS_KnockoutGas:17476`, `NS_EyeGlint_Activated:8386`, `NS_AVAlarm:131`, `NS_PressurePlate_Activated:28163`, `NS_DoorWard_Explosion:7085`, `NS_AntiStealth_Laser:863`, `NS_Disguise_Cast:4432`, `NS_Hauntstable_DamageZone:13949`, `NS_LootBagValue:21786`, `NS_VrilWire_Active:42746`, `NS_Truncheon_Hit:41388`, `NS_WeaponTrailBrushStroke:47268`, `NS_ThrowPath:39604` (all `systems.json` line refs), plus all `NS_AntiStealth_*`, `NS_Disguise_*`, `NS_SmokeBomb_*_Trail`, `NS_PoisonDart*`, `NS_RecallingStone*`. Port: ABSENT (exact-literal grep = 0).

**A5-11 [P1] SmokeBomb system unported; procedural GPUParticles stand-in only.**
Port: `vfx_manager.gd:951-963` admits "compiled Niagara system (NS_SmokeBomb…) was NOT decompiled"; callers `smoke_projectile.gd:165`, `mission_controller.gd:6557` use the stand-in. Dump: `systems.json:35361` `NS_SmokeBomb` (11/14 emitters enabled).

**A5-12 [P2] Motion/decal proxies counted as consumption but are not the systems.**
Port: `NS_MagicMarker_Footstep` texture-only `vfx_manager.gd:15-26,695` vs catalogue mesh renderer `systems.json:23993`; `NS_GooSplash_Explosion` comment-only `slip_puddle.gd:12`; `NS_Rain_WeatherSystem` test-only `probe_niagara.gd:353`; `NS_Fireplace` case-variant note `niagara_params.gd:320`.

**A5-13 [P2] Dead QA-only spawn helpers in VfxManager (zero gameplay callers).**
Port: `vfx_manager.gd:4-10` self-labels "QA_ONLY … no gameplay caller"; `spawn_fairy_orb:89`, `spawn_grapple_beam:161`, `spawn_blue_wisp:760`, `spawn_foyer_security_beam:1118`, `spawn_arcane_ward:1261`, `spawn_vine_lock:1384`, `spawn_crimson_alarm:1451` — grep callers outside file = 0. Receipt: ABSENT (no caller).

**A5-14 [P2] dump2/reference gaps bound the census.**
`docs/loop/dump2/unparsed86.md:39-40` NiagaraEffectType (13 files) + NiagaraParameterCollection (8) CONSUMED-UNVERIFIED; `:56` legacy `P_DashWisps` NOT-CONSUMED. `docs/reference/clip_20261203_steam_full/clean/` ABSENT for niagara data (110 images only); `game/data/expansion/` ABSENT (no niagara refs).

### Audio / Wwise (leaf: A5-Audio)

**A5-15 [P1] Toast cues play the wrong clip (`ui_click` substitute) — comment claim false.**
Port: `ui_toast.gd:64-69` (6 authored cues) → `:440-444` `play_ui(cue)`; `audio_manager.gd:2280-2314` lowercases, misses alias, falls back to `ui_click` (`:2311`). The `ui_toast.gd:60-62` comment ("no-ops unknown cues") contradicts live `play_ui`. Dump: all 5 `Play_ToastSystem_*` + `Play_Mus_Stinger_Treasure_Reveal_Generic` resolved in `audio_events.json`.

**A5-16 [P1] Subtitle leg stubbed at display: emitted to zero listeners.**
Port: `audio_manager.gd:518` signal, emitted `:798,2861`; zero listeners in `game/src` (only test `test_vo_director.gd:673`). Text also only a functional label (`audio_wwise.gd:744` from event name); no dialogue text in dump (`audio_manager.gd:36-39`, honestly labelled). VO audible; subtitles never render.

**A5-17 [P1] Music kinds orphaned: 11/13 never started.**
Port: 13-kind table `audio_wwise.gd:118-132`, `audio_manager.gd:343-357`; only `title` (`audio_manager.gd:2709`) and `guard_alerted` (`mission_controller.gd:6248`) ever started; `play_music_event` has zero external callers. Dump resolved: e.g. `Play_Mus_TVT_Match_Generic_Mission_MX` (35 media), EndMission_Escape (6) in `audio_events.json`. (`mission_music.enabled=false` in expansion mix covers the mission loop only, not stingers/end events.)

**A5-18 [P1] Dead CUE_PINS registrations (9 cues, no `play_cue` caller).**
Port: `audio_manager.gd:255-266` (`zipwire_launch/attach/crank/detach`, `pickpocket_success/fail`, `takedown_impact`, `lightbeam_hum`; hum also `LOOP_CUES:70`) — no caller outside definition; `security_beam.gd:346` fires only `lightbeam_trip`. All pin events resolve in dump. Partially masked by the NoiseBus tag path (`audio_manager.gd:2960-2986`) playing different pinned media.

**A5-19 [P1] VO orphans: 344/645 lines never mapped in any director table.**
Port: director tables reach 301 (`vo_director.gd:47,181,202`); unmapped = 213 Enforcer1 + 105 Hauntstable1 + 19 Enforcer1_HauntstableDSP + Player/TalkingLoot remnants. Wired legs real: `guard_ai.gd:839,1551`, `mission_controller.gd:7459`. Plus 7 lines under `caller:none` EVENT_CUES (`vo_director.gd:233-343`). Dump: 645 lines / 76 triples in `audio_wwise.json` vo index.

**A5-20 [P1] Room-bed system collapsed to 1/scene; emitters only on 4 maps.**
Port: `room_bed_for` (`audio_wwise.gd:672-690`) picks one lexicographic bed/scene; brush geometry absent (BLOCKED T09, `audio_manager.gd:51-52`). Placed emitters fire (`audio_manager.gd:1361,2643,2702`) but only for 4 maps in `EMITTER_MAP_KEYS` (`audio_wwise.gd:136-145`); Den/other maps fall back to legacy beds (`audio_manager.gd:2656-2665`); a no-media chosen bed silently yields no bed (`:2647-2650`). Dump: 136 room beds / 16 events, 90 emitters.

**A5-21 [P2] Gramophone: Play mapped, Stop/switch layers stubbed.**
Port Play works (`audio_manager.gd:316-319` pin → BebopJazzNoSax_01; 3D player `:2766-2774`; 30 s auto-off `:2778`; toggle `den_gramophone_area.gd:51-52`), but `Stop_Phonograph_Record_Mixed_Demo_Loop` (dump: 29 media incl. Vinyl_Stop_Off) never played — `stop_gramophone:2784-2793` just halts (admitted `:2750-2752`); `gramophone_on/off` last_sfx_cue (`den_gramophone_area.gd:31,52`) recorded, never consumed. Dump: `audio_events.json` resolved.

**A5-22 [P2] Stop_* system absent — no generic Stop dispatch.**
Port: 84 Stop events in dump (71 no-media markers, 13 with media); `fire_event` (`audio_manager.gd:2909-2942`) requires a clip, so `Stop_TruckLadder_ExtendLoop` (`ladder_truck.gd:64,236-241`, 0 media) is a no-op and ladder Play loops fire as non-positional one-shots (`ladder_truck.gd:207-208` vs `vault_door.gd:412` use_3d=true) that cannot be stopped mid-extension. Music stops are generic fades (`audio_manager.gd:1555`), never `Stop_Mus_*`.

**A5-23 [P2] VO_PINS guard_* dead.**
Port: `audio_manager.gd:320-332,1934-1938` registers guard_alert/suspicious/search; `play_vo` (`:2829`) only ever called with `fairy_intro` (`:1755-1762`; `mission_controller.gd:1426`). Superseded by VoDirector; fairy_intro pin wired.

**A5-24 [P2] Plugin media approximated.**
Port: 6 unresolved `plugin_media` entries (`convert_wwise.py:854-859`) across WindowLife amb/music, Radio news loop, Train monorail ×3; 32 PLUG chunks undecodable; approximated by decay-seeded AudioEffectReverb (`audio_wwise.gd:157`). Dump: `audio_events.json` counts (51 streaming, 32 plugin).

**A5-25 [P2] Unnamed + no-media events unreachable by construction.**
Dump: 2,248 bank ids with no AkAudioEvent (id-only, `convert_wwise.py:718-722`); 13 Play_* events with 0 media (`Play_Ability_Dash_Cast`, Firefly_Charge/Loop, Drift_Cast/End, Amb_BeautifulCorner_Interior_Main…) — RTPC/state-driven; port correctly silent but parity-incomplete. Verified ABSENT-by-design (not a defect): `Play_Exertion_Brawling_Damage_Shocked` (`thief_character.gd:223`) not in the 1,296; playable `Play_Player_VO_Exertion_Brawling_Damage_Shocked` (`:219`) fired at `:2955`.

**A5-26 [P2] Doc drift on VO caller.**
Port: `vo_director.gd:295-296` marks `opening_vault` caller:none, but `vault_door.gd:472` calls it and the triple exists (`Play_VO_Player_OpeningVault`; state null → "" normalised `audio_wwise.gd:1180`) — wired, comment stale.

Mapping health (positive receipt): `audio_events.json` `mapping_unavailable=false`, `order_verified=true`, 5,862/5,868 media resolved, 9/9 gameplay tags verified, 0 fallback (producer `convert_wwise.py:650` `audit_mapping`). Caveat in its own evidence: size-check comparable subset 4,160/4,844 Data voices (99.88% match, 5 long-loop mismatches), 716 voices unresolved there. No `.bnk`/`.wem` files exist — sole bank `extracted/audio/TAT/Content/Audio/WwiseSharedAssetLibrary.ubulk` (676,561,969 B); 5,050 WEM entries = 5,018 RIFF + 32 PLUG; 5,018 OGGs present in `game/assets/ue/audio/wwise/`.

### Animation (leaf: A5-Animation)

**A5-27 [P0] No AnimBP / AnimationTree in port; locomotion state machines hand-reinvented.**
Port: 0 `AnimationTree` hits in `game/src`; 8× `AnimationPlayer.new()` (`animation_library.gd:606,676`; `thief_character.gd:1416,2971,5356,5966,6071`; `civilian_npc.gd:472`); player FP if-chain `_select_fp_anim_role:5822-5895`; guard `clip_for_state:570-586` → `_play_guard_clip` (`guard_ai.gd:880,1102-1122`). Dump: `ABP__CoreLyra` 3 machines / 21 states (Tools Locomotion Layered 1P/3P, Locomotion 1P, Locomotion 3P; Idle/Move/Pivot/Start/Stop/Jump…) `extracted/json/Art/Animation/Base/ABP/ABP__CoreLyra.json` (`AnimGraphNode_StateMachine` :2463,:2938,:3829). No 3P locomotion in port at all (3P body only for montages, `thief_character.gd:5342,6163`).

**A5-28 [P0] Root motion never extracted/applied; stripped or ignored everywhere.**
Port: `STRIP_ROOT_TRANSLATION=[neutral_walk,suspicious_walk,alert_run]` only (`animation_library.gd:110,1055`); all ensure_* pass `strip_root=true` (`:686,721,798,833,861,889`); guard locomotion pad-compensated by `speed_scale` clamp [0.35,1.8] (`guard_ai.gd:1129-1149`, authored root 1.24/2.5/7.6 m/s vs scripted 1.5/1.7/2.5); displacement always scripted velocity/mantle lerp (`thief_character.gd:2535-2537`). `root_motion` grep in `game/src` = 0. Dump: `bBlendRootMotionBasedOnRootBone=true` ×3 (`ABP__CoreLyra.json:983,1907,3655`); MotionWarping notifies ×5 (meta stats) — port ABSENT. Guard attack/slip root tracks retained but never read as motion — drift risk `not verified` live.

**A5-29 [P0] Dash montage missing: ability fires with zero animation.**
Port: `_use_dash()` burst + `_fp_play_action("dash")` (`thief_character.gd:4813-4864,4859`), but role `"dash"` absent from `FP_CLIPS`/`FP_TOOL_CLIPS` (49 keys, `animation_library.gd:114-183`) → `has_fp_role` false (`:708-709,735-736`) → `""` + warning only; no TP dash clip; tool fallback `pass` (`thief_character.gd:6394-6397`). Dump: `AN_Thief_Dash_F_Montage` (0.283 s, `AnimNotifyState_FOVBoost_C`; `extracted/json/Art/Animation/Thief/Anim/Gear/Dash/AN_Thief_Dash_F_Montage.json`) + seq `AN_Thief_Dash_F__Move` (0.35 s); `GA_Dash` uses `AbilityTask_PlayMontageAndWait` (`GA_Dash.json:165,440`). Port refs: 0.

**A5-30 [P1] Dodge direction collapsed to Forward; jump-dodge reuses same clip.**
Port: `_do_dodge()` computes input dir (`thief_character.gd:4901-4922`) then both roles → `AN_BlackJack_Dodge_F_Montage` (`animation_library.gd:177-178`, F-only admitted `:171-176`). Dump: `GA_Traversal_Dodge` binds L/R/F/B montages (`GA_Traversal_Dodge.json:1040-1073`); all 4 in meta (1.0 s ea). L/R/B ABSENT in port.

**A5-31 [P1] All 13 BlendSpaces + AimOffset unported (exporter-unsupported, no producer).**
Port: `BlendSpace` grep = 0 (comment only `animation_library.gd:239`). Dump: `BS_Lean` (×3 in `ABP__CoreLyra.json:2247,2348,2427`), `BS_Crawl`, `BS_HitReactAdd`, `BS_Slide_In/Loop/Out`, `BS_Ladder`, `BS_Pipe`, `BS_Zipwire_Cast` (17 samples), `BS_Zipwire_Travel`/`_Travel_Start`, `BS_Zipwire_WalkJog`, `BS_Zipwire_Dangle` (17), Lyra AimOffset — `docs/loop/dump2/unparsed86.md:10,18-19`; producer gap `tools/manifest_audit.py:97-114`, `docs/loop/dump2/gen_static_gaps.py:296-298` NEEDS-PRODUCER. Worst bites: zipwire cast/dangle angle (port single `AN_Zipwire_Travel_1P`, `animation_library.gd:132`) and lean (camera offset only, `thief_character.gd:2495-2505`).

**A5-32 [P1] Vault: no authored "vault" clip on either side; port substitutes crouch-mantle sequence (FP only).**
Port: role `"vault"→AN_CrouchMantle_100` sequence (`animation_library.gd:182`; `thief_character.gd:3642-3652`); `AN_CrouchMantle_100_Montage` wrapper unplayed per PORT_DECISION (`animation_library.gd:291`). Dump: `vault` = 0 clips in meta; traversal vault *is* `AN_Mantle_*CM_Montage` ×6 + CrouchMantle wrapper (9 montage wrappers). No 3P vault in port.

**A5-33 [P1] Carry/body-drag montage absent; carry is speed-multiplier only.**
Port: `_is_carrying()` blocks dash/dodge (`thief_character.gd:4818,4895`); large-loot multipliers (`loot_inventory.gd:218-253`); no carry role in `_select_fp_anim_role:5822`; `AN_Carry*` refs = 0. Dump: `AN_Carry_Body_Drag__Throw_Vic` + `_Montage` (0.817 s; `extracted/json/Art/Animation/Base/Anim/Interact/Carry/…`), `GC_CarryingBodyThrow`, `GE_CarryingLargeCarryLoot_Climbing` — all ABSENT in port.

**A5-34 [P1] Remaining AnimBP machines unported.**
`ABP_Combat` (Crawling/Down_F/B/Prone/Unconscious — port prone `AN_Knockdown_Prone`+`AN_Crawl_Idle` only, `TP_KNOCKDOWN_CLIPS:242-251`, no BS_Crawl directional blend); `ABP_Climb` (16 states incl. Pipe Loop/Let Go/Jump*/Scramble — port single FP `climb_wall` loop `animation_library.gd:166`); `ABP_Slide` (Slide Start/Loop/Stop + BS_Slide ×3 — port ABSENT, no slide anim); `ABP_HitReact` (additive + BS_HitReactAdd 5-dir — port no hit-react role in `ROLE_ORDER:91-95`); LayersTemplates Player/Guard/Civilian (6 machines ea., shared 16 states — port ABSENT; civilian plays 2 clips `civilian_npc.gd:763` vs dump `MM_Unarmed_*` 79 + `Civ*` 36). Dump: 50 AnimBPs NEEDS-PRODUCER (`unparsed86.md:13`). Guard roles in port: 11 roles × 3 tables (CLUB 16 / HA 16 / LANTERN 19 entries, `animation_library.gd:27-95`).

**A5-35 [P2] Montage slots/sections flattened; layered upper-body blending absent.**
Dump: slots DefaultSlot 116 / UpperBody 59 / UpperBodyOnlyWhenMoving 39, 235 sections, 317 montage notifies (meta stats). Port: one full-body `play()` per rig (attack "locks locomotion" `guard_ai.gd:895`; overlapping TP montages fought, ad-hoc stops `thief_character.gd:6150-6158`); notifies recovered by polling clock (`anim_notify.gd:3-20,58-59`) — partial mitigation, no slot layering.

**A5-36 [P2] 199/213 montages unplayed; families conceded in-code.**
`UNUSED_MONTAGE_FAMILIES` (`animation_library.gd:285-297`): CivMale/CivFemale ambient, guard search/investigate/react, Hauntstable (enemy unimplemented), Gear_* tools (Dart/Daze/Bolas/Firecracker unported), Lean/Shove/Kick, Sleep/Cower/Revive/Interact loops — silent-absence documented; sequences substituted for Mantle/Climb/Disguise/Pickpocket/SmokeBomb wrappers (PORT_DECISION entries).

### Fairy / Vistara / vista invented constants (leaf: A5-FairyVistara)

**A5-37 [P0] Vistara gem: wrong MI cited, authored values replaced by invented ones.**
Port: `thief_character.gd:6438-6444,6453,6465-6467,6472` claims surface0=GemShader crystal, surface1=brass tongs from `Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond` (Emissive On?=false, null Emissive); sets `DIAMOND/TONGS_ENERGY_CAP=0.65` as "UE-derived"; fresnel meta cyan `(0.75,0.94,1.0)/2.4/1.8`. Dump: `mesh_materials.json` — `SK_VistaraDiamond → [ThirdParty/GemShader/Materials/MI_VistaraDiamond ×2]` (both surfaces gem; Art MI binds only `SM_VistaraDiamond_Tong`). `extracted/json/ThirdParty/GemShader/Materials/MI_VistaraDiamond.json`: **EmissiveStrength=0.5**, Color `(0.3177,0.6636,1.0)`, FresnelColor `(1.0,0.216,0.371)` pink, FresnelExponentIn=4.5, Roughness=0.2. Art MI (`extracted/json/Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond.json`): Emissive switch=false/null ✓ as cited — but that's the *tongs* asset, not SK surface 1. Verdict: albedo RGB + roughness 0.2 anchored (`thief_character.gd:6447,6449`); α0.78, emission `(0.32,0.72,1.0)`, energy 0.65≠0.5, cyan fresnel≠pink/4.5 **invented**; "UE-derived cap" claim false against both MIs.

**A5-38 [P1] Universal 0.65 emission cap fabricated from Godot bloom intensity.**
Port: `vfx_manager.gd:95-96` (FAIRY_ORB/ORBLIGHT caps, lead-verified), prints admit "(no UE orb authoring; mission glow 0.65)" (`vfx_manager.gd:125,148`, `thief_character.gd:6519`); also `thief_character.gd:6443-6444,6498,6602,6806` (+ FP caps `:6658,6773,6842`). Receipt for 0.65: sole source is Godot `env.glow_intensity=0.65` (`weather_profile.gd:375`, lead-verified) — Den bloom preset, not a UE emissive value for any fairy/vistara asset. ABSENT-invented at all fairy/vistara cap sites; cross-domain reuse (bloom ≠ emissive strength).

**A5-39 [P1] Pickpocket fairy follow-actor is an invented sphere; authored mesh+Niagara unconsumed.**
Port: `pickpocket_fairy.gd:64,67,87,90-105` — SphereMesh r0.09, cyan-white emission @1.2, OmniLight 0.35/range 3.0, offsets UP*1.2/1.3, arrive 0.35; self-flagged PORT_DECISION `:43-45` (offsets/size/omni only; colors+1.2 unflagged, and 1.2 busts A5-38's own cap); `_fail():245-252` warns only, no death VFX. Dump: `BP_PickpocketFairy_FollowActor.json` CDO gameplay numbers match port (`:26-35` ✓ 450 cm/s, 20 s, 30°, 0.2 s) **but** `FairyDeathSystem=NS_Pickpocket_Destroyed`; `mesh_materials.json` SK_PickpocketFairy surfaces = `[MI_PocketFairy_Bubble_InHand, MI_Eye_Base_NightGlow, MI_PickpocketFairy_Jar, MI_MetalCeramic, MI_Glass_PickpocketFairy_Jar]`; `systems.json` NS_Pickpocket_Spawn/InHand/Destroyed = 4/3/5 emitters. Port spawns none of mesh/NS; no trail.

**A5-40 [P1] `spawn_fairy_orb` dead invented projectile.**
Port: `vfx_manager.gd:89-158` — r0.16/h0.32 sphere, duration default 0.45 s, OmniLight range 4.0, energies capped per A5-38; print `:125` "(no UE orb authoring…)". Dump: ABSENT — no UE orb projectile (BP CDO is a follow-actor, A5-39). Zero callers in `game/src`+tests; superseded per `thief_character.gd:5172-5180`. Dead code presenting invented numbers as capped.

**A5-41 [P1] Vistara belt-key billboard: invented numbers + no vision gate (through-wall leak).**
Port: `xray_overlay.gd:44` color `(0.98,0.18,0.22)`, `:146` quad 0.34 m, `:151` render_priority 12, `:161` +1.0 m hip, `:150` depth-test off; shown iff `has_key` (`guard_ai.gd:3248-3251`, callers `:558,3241,3270`) — no `_vistara_vision_active` gate at any site → unequipped leak. Dump: no authored belt billboard in `MI_Xray*.json`/`BP_VistaraDiamond_Tool.json` — ABSENT-invented (KF065 frame citation only, `xray_overlay.gd:130`). Port comment `thief_character.gd:2338-2340` correctly states no green XrayGuard exists.

**A5-42 [P2] Hand-held fairy bubble/jar material numbers invented.**
Port: `thief_character.gd:6504-6523` albedo `(0.48,0.25,1.0,0.65)`, emission `(0.45,0.85,1.0)@0.65`, fresnel meta `(0.55,0.95,1.0)/2.2/1.5`; jar `:6525-6527` roughness 0.72/metallic 0.15. Dump: `MI_PocketFairy_Bubble_InHand.json` + `MI_PickpocketFairy_Bubble.json`: BaseColor `(0.4806,0.1407,1.0)`, EmissiveColor `(0.0062,0.0026,0.0208)`, Opacity 0.4/0.15; `MI_PickpocketFairy_Jar.json`: Multiply `(0.0469,0.0314,0.0239)`, Roughness Low 0.4/High 1.0. Port R/B anchored; G, α, cyan emission, fresnel, jar PBR invented.

**A5-43 [P2] FP fairy fallback orb invented.**
Port: `thief_character.gd:6805-6834` — r0.035 (`:6813`), requested energy 2.5 (`:6810`) clamped to A5-38 cap, cyan colors `(0.55,0.95,1.0)/(0.4,0.9,1.0)`, pos `(0,0.05,-0.02)`; only when GLB missing (`:6393`). Dump: ABSENT (no citation in code).

**A5-44 [P2] TutorialFairy Niagara: producer decoded, consumer partial/dark.**
Dump: `niagara_overrides.json:844-848` (+3 duplicate placements) — SpriteSize=40, HoverHeight=10, HoverRadius=6, HoverSpeed=2, HoverScale=0.1, auto=False; `systems.json` NS_TutorialFairy_Spawn = 11 emitters. Port: `niagara_params.gd:86-89` SpriteSize PORT_DECISION 40→0.40 m (consumed `level_loader.gd:9161ff` ✓); Hover* ignored-motion `:146-161`; event-gated `:286,295`; **no** `set_niagara_system_active` caller for fairy systems (only `den_candelabra_area.gd:156-161` exists) → auto=False Den notifier billboard dark (documented scope `vfx_manager.gd:37-42`, gap live).

**A5-45 [P2] Den vista (world+ponder): KF-framed invented energies/sizes; authored exterior kit unused.**
Port: `mission_controller.gd:2565-2665` moon r2.2 (`:2586`) energy 1.15 (`:2595`), cheese 0.55 (`:2625`); ponder `:2965-3176` moon energy **2.6** (`:3016`, ≠ world 1.15 same object), cheese 0.55 (`:3142`), silhouette colors (`:3046-3054`), sky 16×7.6 m (`:2987`); cheese spin 1.4 rad/s flagged PORT_DECISION (`:254-258`). Dump: `BP_MoonShape.json` + `BP_CoolThing.json` exist; port cites placements `mission_controller.gd:2553-2555` (moon cm `(750.67,27377.7,4185.19)`, cheese kit `(-1668.9,27900.4,5110.2)`, 7 glow discs) but consumes none; `level_loader.gd:5827-5830` vista_* keys deleted (MISSING-UPSTREAM). KF05 screen-fractions (`:2668-2674`) receipt the framing; energies/sizes ABSENT-invented.

**A5-46 [P2] Prep skyline grade invented (layout honestly expansion).**
Port: `mission_prep_ui.gd:1234` grade albedo `(0.11,0.14,0.21)`, `:1249` emission off (kills authored window emissive; rationale `:1240-1248`); pieces placed `:1155-1218`. Dump/data: `game/data/expansion/prep_skyline.json` — 8 pieces, `expansion:true`, KF11 notes, parity-gated `mission_prep_ui.gd:1256-1261`. Layout declared TAT-2 expansion ✓; grade color/roughness constants uncited beyond KF11-dark claim.

**A5-47 [P2] Emerald guard silhouette invented, busts own cap doctrine.**
Port: `xray_overlay.gd:49,223-224` `(0.18,0.95,0.45,α0.45)` emission @1.2; safe-room only `mission_controller.gd:7224` (KF068/069 cited `xray_overlay.gd:130,178-180`). Dump: `MI_XrayGuard.json` red-only Color `(0.1094,0,0.0044)`/Highlight `(5,0,0)` — matches authored categories `xray_overlay.gd:21-23` ✓; green exists only in `MI_XrayClue.json`. Silhouette ABSENT-invented (KF-cited), @1.2 > the 0.65 doctrine of A5-38.

**A5-48 [P2] Dead/retained invented constants.**
`thief_character.gd:682` `FAIRY_STEAL_RADIUS=10.0` ("retained: no UE source") — zero usages. `vfx_manager.gd:799` blue-wisp material emission 3.0 uncapped (light capped `:771`); test-only caller `run_tests.gd:412`, not fairy-scoped.

**A5-49 [P2] Cross-leaf scope note — briefed dump path ABSENT.**
Leaf brief said `extracted/reference/dump2`; verified ABSENT. Actual trees: `tools/re/offline_dump/dump2/` (drive.sh, live_actors.py) and `docs/loop/dump2/` (reports). Receipts above use `extracted/json/**` + `game/data/generated/**`. `docs/reference/clip_20261203_steam_full/clean/` contains 110 images, no niagara/audio/anim data tables.

Clean receipts (no finding): fairy gameplay constants (`pickpocket_fairy.gd:26-35`, `thief_character.gd:679-681` = BP CDO 450/20.0/30/0.2; chances 1.0/6.0; `FAIRY_ACQUIRE_HOLD_SEC=0.5` `thief_character.gd:178` = `GA_Pickpocket_AcquireTarget` RequiredHoldDuration ✓); Xray categories (`xray_overlay.gd:20-39` = `MI_XrayGuard/Loot/Clue/Player` dump values ✓ colors/highlights/25-20-15 m); Vistara toggle (`thief_character.gd:2122-2135`) carries no VFX numbers; `GE_VistaraDiamond_Equipped` = infinite `Status.ThiefVision` correctly cited `:2328-2337`.

## Severity roll-up

- **P0 (7):** A5-01 (20 gated systems never on), A5-02 (turret record-only), A5-03 (eye alert states), A5-04 (break dust), A5-05 (goo pipe/trails), A5-27 (no AnimBP/AnimationTree), A5-28 (root motion stripped/ignored), A5-29 (dash zero animation) — **8 P0** counting A5-01…05 separately.
  - Corrected count: **P0=8** (A5-01,02,03,04,05,27,28,29).
- **P1 (20):** A5-06…11 (6 Niagara), A5-15…20 (6 audio), A5-30…34 (5 anim), A5-38…41 (4 fairy/vistara) — minus recount below.
  - Niagara P1: A5-06,07,08,09,10,11 = 6. Audio P1: A5-15,16,17,18,19,20 = 6. Anim P1: A5-30,31,32,33,34 = 5. Fairy P1: A5-38,39,40,41 = 4. **Total P1=21.**
- **P2 (20):** Niagara A5-12,13,14 (3); audio A5-21…26 (6); anim A5-35,36 (2); fairy A5-42…48 (7); scope A5-49 (1) = 19, plus A5-37 is P0 → P2=19, P0=9 with A5-37. **Final: P0=9, P1=21, P2=19, total 49 findings (A5-01…A5-49).**

## Top-5

1. **A5-01** — 2,647 event-gated placements / 20 of 21 systems never switched on (facade has one caller: candelabra). Turret/eye/door-break/goo authored states invisible in play.
2. **A5-29 + A5-27/A5-28** — Dash fires with zero animation; no AnimBP/AnimationTree/BlendSpace in port; root motion stripped everywhere (0 `root_motion` refs).
3. **A5-38 + A5-37** — The 0.65 "UE-derived" emission cap is Godot bloom (`weather_profile.gd:375`) reused across fairy/vistara; Vistara gem authored 0.5/pink-fresnel replaced, wrong MI cited for surface 1.
4. **A5-15/A5-16/A5-17** — Toast cues audibly wrong (`ui_click`), subtitles emitted to no listener, 11/13 music kinds never started (21/23 music events callerless).
5. **A5-19/A5-10** — 344 VO lines unmapped (Enforcer/Hauntstable speakers never requested) + 81/84 dynamic Niagara systems (KnockoutGas, Stamina_Bomb 23/23 emitters) have no consumer.

## BLOCKERs

- **Producer gaps (need RE, not port code):** 50 AnimBPs + 13 BlendSpaces + AimOffset (`unparsed86.md:13,18-19`, `manifest_audit.py:97-114`, `gen_static_gaps.py:296-298` NEEDS-PRODUCER); room-bed brush geometry BLOCKED T09 (`audio_manager.gd:51-52`); plugin Wwise media (6 entries, `convert_wwise.py:854-859`).
- **Not verified (no Godot/GPU per brief):** live playback of the 14 played montages, guard root-drift risk (A5-28), emitter audibility, Niagara billboard visibility of the 16 active systems.
- **HEAD drift:** brief `aee166a0` vs live `4acab3c22161d2bd4781433b538641b4edb4e4a5` (dirty tree). Counts re-measured on live HEAD; if `aee166a0` differs materially, P-numbers may shift — re-run census before acting.
