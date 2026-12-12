# CYCLE 5 PROGRAM — mass RE + rewrite: Steam install → Godot (2026-12-11)

Owner directive: 10 dedicated teams × 10 subagents = **100 lanes**. Use the
ongoing dump2 session data (`docs/loop/dump2/`, `/tmp/opencode/dump2/D2E*`,
`tools/re/offline_dump/dump2/`), `docs/loop/CYCLE_4_STATE.md`, and mass-scale
**r2 + Ghidra** to reverse-engineer and port **everything** in
`/home/john/.steam/steam/steamapps/common/Thick As Thieves/` to Godot.
**Rewrite the codebase; remove anything not needed.**

Execution model (honest): Wave 1 launches 10 team-lead subagents concurrently,
each executing all 10 of its sub-lane checklists and delivering
`docs/loop/cycle5/teamNN.md` (evidence-bound dossier: per lane
KEEP / REWRITE / DELETE / PORT-MISSING verdict, source paths, binary anchors,
consumer grep, named closer). Wave 2 spawns the 100 lane workers on sibling
worktrees for code rewrites/deletions with regression tests. Wave 3:
serialized gate rerun + ratchet restamp.

## Source truth (boot state, all verified this session)

| Source | Fact |
|---|---|
| Steam install | 162 files, 3.55 GiB; `TAT-Win64-Shipping.exe` 156.6 MiB; `pakchunk0-Windows.ucas` 2653.9 MiB + `.pak` 172.7 MiB; UFS manifest 22,006 lines |
| Extracted | `extracted/census.json`: total=12560 dumped=12453 missing=107 (45 non-test); `extracted/json` 12,545 files; 132 classes |
| Static gaps | `docs/loop/dump2/static_gaps.json`: 107 missing + 86 unparsed dispositioned; 2 real content gaps (`BP_PhysicalCloth`, `C_Ranking_EscapeOrderBonus`); root cause = Exporter `Tables()` roots (`Makefile:85-108`) |
| Producers | 37/37 NEEDS-PRODUCER classes have standalone producers (`tools/re/offline_dump/dump2/extract_ai_graphs.py`, `extract_class_assets.py` + `parse_*.py`); `/tmp/opencode/dump2/static_extract/{ai_graphs,class_assets}.json`; wiring into `make normalize` partial (`parse_ai_graphs`+`parse_gas` wired `c3ee02e9`) |
| Ghidra | Project **exists**: `/home/john/tat2_re_tools/ghidra_door/project/DoorProject.gpr` (2.5G). `GHIDRA_QUEUE.md` is STALE. Q1+Q2 done (`970f1ccc`): FName ctor `FUN_141137140` (descriptor `{TCHAR*@0,len@8,wide@0xC}`), pool store `FUN_141137a60`; travel stub `0x14501d6b0` → `FUN_145018490` → `FUN_143e59330`. Scripts in `tools/re/ghidra_scripts/` incl. `HearingLaw.java`, `DecompileAddrs.java` |
| r2 | `r2 6.2.6` on PATH; anchors re-disassembled live this session (`0x14501d6b0`, `0x141137140`, `0x141137a60` match Ghidra). Strings present: `GetRandomLootItem`, `SpeedOfSoundSq`, `ServerInitiateTravelToWorld`, `Conv_StringToName` |
| dump2 live | `/tmp/opencode/dump2/D2E108…D2E112` (latest `D2E112`: census/actors/fname/ft_mgr series), `nav/{old_manor.edges,doorlinks,tlinks90}.json`; driver `drive.sh`, census `live_actors.py` |
| Port today | `game/src` 145 `.gd`, 111,516 lines (level_loader 11,326; thief_character 7,943; mission_controller 7,654; hud 7,112); compile 686 broken=0 (CYCLE_4); 295 test files |
| Labels | `PORT_DECISION` ~105 / 28 files; `STILL_UNVERIFIED` 46 / 22; `INVENTED_IN_PORT` 8 — owner rule: PORT_DECISION legit ONLY for (1) TAT-2 EXPANSION or (2) provably never-implemented shipped features; everything else 1:1 RE or honest STILL_UNVERIFIED gap |

## Standing rules for all 100 lanes

1. Evidence-bound: every claim quotes `file:line`, command output, or binary
   address. Anything not run = `not verified`. No fabricated passes.
2. RE before asking; ask user only after RE exhaustion (project preference).
3. Bug fix ⇒ regression test proven fail-pre / pass-post. Never weaken tests,
   never silence with skips/ignores. Never bypass hooks.
4. DELETE only with: zero-consumer grep over `game/`+`tools/` AND shipped-
   absence proof (census/manifest) OR editor/test-only class. Record proof.
5. Tools: `r2 -q -c '...' $EXE` (use `-e scr.color=0`); Ghidra headless -noanalysis
   -readOnly against existing DoorProject ONLY (one at a time, serialized);
   Godot only via `tools/godot_locked.sh`. Steam path is read-only truth.
6. Wave-1 lanes edit NOTHING in `game/`; dossiers only. Code lands Wave 2.

## The 10 teams × 10 lanes

### T01 — Player & Traversal (`thief_character.gd` 7,943 lines)
01 movement constants vs CDO dumps · 02 camera: VelocityFOV (`BP_CameraModifier_VelocityFOV`, missing107 CONSUMED-VIA-OTHER-PATH) + `DA_CameraBob/Dip/LocationLag/RotationLag/PitchOffset` (NEEDS-PRODUCER) · 03 mantle/ledge DAM sets · 04 grapple/zipwire trace cap · 05 sprint storage-write · 06 crouch/lean/prone stances · 07 tool select `AbilitySet_Player_Tools` · 08 smoke/slithersap projectiles (2 PORT_DECISION files) · 09 pickpocket: Deployed gate + loot-type selector (C10) · 10 `DA_CharactersMetadata` transcription audit (thief_character:6,9,511,520,4290)

### T02 — Guard & Civilian AI
01 `guard_ai.gd` (3,550 lines) tick/alertness · 02 StateTree interpreter/bindings/shadow_runner vs live ST series (2875 rows OldManor / 504 Guildhall, `series_s210.jsonl`) · 03 BT/BB/EQS graphs (`ai_graphs.json` producer → `game/src/ai/graphs/`) · 04 `DA_CombatCombos` (TATAICombatCombosAsset) · 05 utility drowsy (`UBS_Drowsy_*`/`UBE_Drowsy_Sleep`) · 06 targeting considerations (9 DAs, NOT-CONSUMED-PROVEN — prove or delete shadow path) · 07 `civilian_npc` + roster/carried-item · 08 `reaction_roles` + ranged_attack · 09 investigator cap suite-97 1/3-vs-2/2 determinism · 10 patrol/route NPCs vs nav graphs

### T03 — Perception & Stealth Math (native-heavy)
01 sight_model cone/FOV/alertness vs `DA_AlertnessSettings` (NEEDS-PRODUCER; today reads BP `_EscalationStateToSettings`) · 02 **N2 hearing decay**: `SpeedOfSoundSq=0.0` live — Ghidra `HearingLaw.java` (anchor `ReportNoiseEventWithLoudness`) + r2 · 03 hearing_occlusion INVENTED_IN_PORT ×2 (:28,:38) — binary clear/block model · 04 noise_bus surface multipliers vs `surface_resolver` · 05 light_probe stealthball array texture (Texture2DArray allowlist) · 06 `DA_Escalation_*` tables (NEEDS-PRODUCER) · 07 MPC_PlayerStealth params (CONSUMED-UNVERIFIED) · 08 significance bands (DA_CharacterMovementSignificanceTickConfig NOT-CONSUMED) · 09 guard SEARCH EQS cites (`animation_library.gd:559,568`) · 10 suite re-pins 52/98/123/159/173/183 (subset rerun)

### T04 — Missions, Contracts, FTUE (native-heavy P1)
01 **FTUE_P entry**: FName ABI + travel semantics solved in Q1/Q2; drive `FUN_141137140` ctor + `ServerInitiateTravelToWorld` (49B) / `FUN_143e59330` path; D2E112 `ft_mgr/fname` artifacts · 02 tutorial scripts `DA_Tutorial_*` (TATTutorialScript ×7 NEEDS-PRODUCER) → `tutorial_ui` engine · 03 mission_controller 17× PORT_DECISION downgrade sweep (precedent `18d7f9df`) · 04 QG variant trait-gated union (A/B-proven) · 05 contract save offsets (`Contracts@save+0x110`, `LastActiveContract@+0x120`, stride 0xC) · 06 `C_Ranking_EscapeOrderBonus` curve (0,100)(1,50)(2,25)(3,15) — real gap #2 · 07 KF104 S5.9 £625 banked + B4 ledger dedupe · 08 den hub + 9 den_interactables (change-decoration proven D2E33) · 09 guard_placement vs spawn buckets (`DA_SpawnBucket_*` vs unread `DA_*_SpawnData`) · 10 MQD match-quest descriptions (NEEDS-PRODUCER)

### T05 — Interactables, Loot, Doors, Clues
01 **N1** `GetRandomLootItem` %/weights (exe string hit; r2 xref → Ghidra) · 02 **N7** quest pickup slot charges (`loot_inventory`, suite 298) · 03 loot_container/stash/item + purse £45 activation (D2E48/D2E50) · 04 lockpick_table + `DA_LockpickMinigameVariations` (CONSUMED-GENERIC) · 05 swinging_door (1,104 lines) verified vs BP · 06 clue_item/npc_clue_* + clue walker wedge 365.7cm · 07 vault door interior island `path_polys=0` · 08 escape_gate/ladder_truck/world_pickup/street_car · 09 thrown_bottle/slip_puddle/toggleable_lantern · 10 `BP_PhysicalCloth` + SKM_TarpA/B/C (real gap #1) — cloth consumer or proven delete

### T06 — Devices & Security
01 vault_door state machine · 02 security_beam null-power fail-closed (EYES_BEAMS 21/0) · 03 turret near-clip + projectile · 04 alarm_eye/noise_alarm · 05 magnetic_lock/pressure_plate · 06 power_source/junction network · 07 goo_pipe/vine_lock/ward_zone · 08 acoustic_portal · 09 cuckoo-clock chirp `DA_AVAlarmSettings` (NEEDS-PRODUCER) · 10 device_geometry/layer placement vs generated levels

### T07 — Levels, Nav, Collision (biggest file: level_loader 11,326)
01 level_loader census: every generated `.tatlevel.json` feature consumed? · 02 nav_runtime/steering vs TAT2NAV1 + TLinks 1,487@90cm + doorlinks 284 · 03 authored_collision BODY_TYPES vs Skeleton JSON unread · 04 vault island + door-link frame conversion (RE-2 `286a09ad`) · 05 scene variants `SC_*` Variants field unread (TATSceneAsset ×51 CONSUMED-UNVERIFIED) · 06 spawn data `DA_OldManor/Guildhall_SpawnData` unread · 07 landscape layers hardcoded `LANDSCAPE_LAYER_TEX` (level_loader:70,10753) vs LayerInfo JSON · 08 foyer/safe-room dressing · 09 cubemap lighting vs MapBuildDataRegistry (NOT-CONSUMED) · 10 foliage GRASS: LandscapeGrassType ×1 + FoliageType ×40 — prove dead or port

### T08 — Animation
01 AnimBlueprints ×50 producer counts (`parse_ai_graphs`: anim_blueprints=50) vs `animation_library.gd` · 02 BlendSpace `SampleData/BlendParameters` evaluator · 03 DAM_Interact/Ledge/Mantle/Synced/Character maps (NEEDS-PRODUCER ×5 classes) · 04 `DA_AnimSetMapping_Thief*` + `DA_AnimSetTriggers_Player` · 05 synced takedown `DA_SyncedAnimationData_*` + EventTimelineActionApplyEffect · 06 skeleton/bones in .glb skins (Skeleton JSON unread — prove sufficient) · 07 anim_notify vs BP notifies · 08 ladder/steer-rate downgrade precedents · 09 InteractMontageMappingAsset ×4 · 10 montage referencer ledger (which DAMs have zero consumers → DELETE candidates)

### T09 — UI, HUD, Menus, Localization (hud 7,112 lines)
01 hud prompt strings vs live captures (`[F] [HOLD] TAKE PURSE`, `[SPACE] CONTINUE`) · 02 main_menu/settings/mobile_touch · 03 tutorial_ui/text vs movies (15 mp4: FTUE/intro side-channel) · 04 contract_table/ledger/mission_prep/post_match (`DA_PostMatchFeedbackTips`) · 05 ping_radial vs `DA_PingSystemInfo`+`DA_TATRadialSettings` (hardcoded today) · 06 wardrobe/unlock_catalog vs `DA_CharactersMetadata` · 07 `DA_UIColorsData` semantic palettes (hardcoded today) · 08 city-map sprites `DA_MapActorSprites` + transient actors · 09 umg_layout_builder vs UMG dumps (BP_MapNode timelines) · 10 localization StringTables ×54 vs generated csv; LevelSequence ×3 (NOT-CONSUMED — delete or port player)

### T10 — Audio, VFX, Materials, Weather, GAS, Data Pipeline, Dead-Code Court
01 GAS runtime (`ability_system/gameplay_effect/tags/attribute_set`) vs `abilities_runtime.json` + EffectSets ×11 NEEDS-PRODUCER · 02 save_system (2,434 lines) offsets vs live save reader · 03 producers→`make normalize` wiring (37 standalone; Exporter roots fix `Makefile:85-108`, NOT parser edits) · 04 audio_wwise/manager/control vs Wwise banks (1560 Audio manifest files) · 05 VO: `vo_director` PORT_DECISION vs unread VO DAs (VOLine ×88, buckets, conversations — prove Wwise-event path sufficient or port) · 06 Niagara (`niagara_*` 6 files) vs NS dumps; NET/NPC collections CONSUMED-UNVERIFIED · 07 materials: MaterialFunction ×115 + layers ×249 NOT-CONSUMED vs MIC CachedExpressionData bake — prove or reconstruct · 08 weather/auto-exposure (×3 files)/ose_renderer/xray vs MPC + `DA_PlayerGlobalMaterialParameters` · 09 **PORT_DECISION court**: all ~105 hits reclassified (legit expansion/never-implemented vs downgrade); INVENTED_IN_PORT ×8 dispositioned · 10 dead-code court: 0-consumer files, `probe_leak.gd`, debug/flight_recorder, gdstyle sweep, gate ratchet restamp rules, audit APPROVED_BY blocker (51 stamps — NOT fabricatable)

## Wave gates

- W1 exit: 10 dossiers present; every lane has verdict + evidence + closer.
- W2: per-team sibling worktrees (`../TAT-2-w2-tNN`), signoff commits, regression
  tests fail-pre/pass-post quoted, `tools/godot_locked.sh` compile clean.
- W3: serialized failed-subset rerun (52/98/123/159/173/183, 97), ratchet
  restamp from clean run only, `CYCLE_5_STATE.md` opened. Known env blockers
  stay named: `oracle_gate` 241 UNRESIDENT, `visual_gate` odiff missing,
  `make audit` APPROVED_BY attestation.
