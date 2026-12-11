# Cycle-4 Correctness Lane B — Visible-Bug Census

Date: 2026-12-11 · HEAD at census start: `326a23dc` (TODO leaf; cycle-3 audit
headers cite `9e90991a` — Phase-D gates were running during this census).
Method: read-only synthesis of ALL recorded evidence. **No Godot was run in
this lane.** Sources: `docs/FIDELITY_GAPS.md` (2,707 lines, full),
`docs/loop/cycle_3/audit/adversarial_*.md` (5 files),
`docs/loop/CYCLE_1_STATE.md` + `CYCLE_2_STATE.md`,
open GitHub issues (45, all bodies fetched), `docs/reports/logs/final-parallel/`
(2026-12-10 run) + `final/` (2026-12-09) signature census,
`TODO|FIXME|HACK|XXX` grep over `game/src`, `PORT_DECISION`/`EXPANSION`/`APPROX`
marker census over `game/src`, `build/qa/retired_tests.txt` (38 entries).

Severity: S1 game-breaking · S2 major · S3 minor · S4 cosmetic.
Root-cause classes: `parser data`, `consumer logic`, `invented value`,
`missing UE counterpart`, `visual-layout`, `engine-noise`.
Surfaces: menu / Den / HUD / mission / AI / audio / world/visual / tools
(primary player surface per row).
Ticketed: cycle-2/3 ticket IDs and/or open GitHub `#` where the evidence
carries them; `NEW` = merged here first, no ticket found in any source.
Dedupe rule: one row per root cause; cross-source repeats are merged and
their evidences stacked. `docs/FIDELITY_GAPS.md` items superseded by newer
sections of the same file are excluded (per that file's own latest-mention
reading). Runtime legs are marked UNVERIFIED where the source audit itself
ran no Godot.

## Raw source sizes (before dedupe)

| Source | Distinct items extracted |
|---|---|
| FIDELITY_GAPS main (open/partial/deferred at latest mention) | 71 |
| FIDELITY_GAPS Appendix B title-only (#89–146 subset) | 26 |
| Cycle-3 adversarial open/latent | 78 (S1×13, S2×55, S3×10) |
| CYCLE_1/2 debt open | 17 (S2×3, S3×12, S4×2) |
| Open GitHub issues | 45 (S1×2, S2×11, S3×24, S4×5, n/s×3) |
| Log signature families (final-parallel+final) | ≈78 (95 normalized signatures; 9,918 WARN+ERR lines) |
| `PORT_DECISION` clusters in `game/src` | 94 (130 exact hits / 164 variant-family) |
| Retired (not-gated) test suites | 38 (5 perf, 33 historical) |
| Strict `TODO\|FIXME\|HACK\|XXX` in `game/src` | **0** (310 files; 3 lowercase incidental hits, folded into BC-40/BC-87) |

## Unified census (134 rows)

| ID | Symptom (player wording) | Sev | Evidence | Root cause | Surface | Ticketed |
|---|---|---|---|---|---|---|
| BC-01 | Walls/props everywhere wear guessed, flat-white, or wrong-slot textures; two loot props render plain white | S2 | `docs/FIDELITY_GAPS.md:1651,1704,625`; `docs/reports/logs/final-parallel/e2e.log:58` (8,494 non-authored albedo lines, 7 sub-types), `:122` (flat white ×97), `:2115` (slot_map absent ×24), `:11424` (white GLBs ×2) | parser data | world/visual | FIDELITY main-18; logs #1/#13/#15/#22 — NEW as one row |
| BC-02 | Some VFX sprites/props silently get non-authored textures or vanish; nothing in gates counts the failures | S2 | C3 adversarial_01_02 #5/#22: `level_loader.gd:2038-2040,2632-2644,8514-8527,901-911`; `vfx/sprite_tokens.gd:125-145`; `parse_materials.py:348-352` | parser data | world/visual | C2-01-002/005, C2-01-006/01-27/28/30 |
| BC-03 | One Old Manor turret is missing and its 13 beams/plates trigger nothing | S2 | `docs/reports/logs/final-parallel/e2e.log:2768,13298`; `device_layer.gd:279` dedupe drops duplicate generated row | parser data | mission | NEW (log census #5/#6) |
| BC-04 | Foyer security beams _17/_18/_20 never light up | S3 | `docs/FIDELITY_GAPS.md:30`; GH #415 | parser data | mission | H2-1 / GH #415 |
| BC-05 | Lockpicking/knowledge hearing radii are silently clamped smaller than authored | S2 | `docs/reports/logs/final-parallel/e2e.log:2648` (5 anomalies, ×23–25) | parser data | AI | NEW (log census #14) |
| BC-06 | 23 objectives display blank yet the mission counts them done | S2 | `parse_quests.py:1364,1412,1444,1501,1574,1613` (C3 #7) | parser data | mission | C2-01-009 residual |
| BC-07 | Briefings literally say `{Item}` seven times | S2 | `parse_quests.py:103-111,1602`; `game_data.gd:1003-1006` (C3 #8) | parser data | menu | C2-01-012 |
| BC-08 | A new texture tier, corrupt sidecar, or missing index can ship uncapped materials / half-written outputs at exit 0 | S2 | `parse_materials.py:1962,1976-1983,1992,2195-2225,1260-1277,1700-1702` (C3 #6/#9/#10) | parser data | tools | C2-01-001-residual, C2-01-029, C2-01-031 |
| BC-09 | Secret switches exist in data (12) that don't exist in the shipped game (9) | S3 | GH #429 | parser data | tools | GH #429 (H4-F4) |
| BC-10 | 46 Wwise events go silent away from the listener (attenuation curve missing) | S3 | GH #431 | parser data | audio | GH #431 (H4-F8) |
| BC-11 | Menu/music/media events silent: 6 dead plugin events, 3 dead RTPCs, 8 unbound videos, 2,248 unnamed bank events | S3 | GH #264 | parser data | audio | GH #264 |
| BC-12 | Hundreds of authored lockdown/ambient/spawner/door-pivot rows and 24/25 tuning sections do nothing at runtime | S3 | GH #262, GH #430 | parser data | tools | GH #262/#430 |
| BC-13 | Bookcase/secret/bust doors, sliding gate, door shake and ward wiggle never animate (state flips, no motion); ~175 goo/vault/secret TimelineComponents unported | S3 | `docs/FIDELITY_GAPS.md:108-114`; GH #278 | parser data | mission | #439 family / GH #278 |
| BC-14 | Lock difficulty is the authored cap, not per-instance level; prison cell door locks at 1 instead of 4 | S2 | `level_loader.gd:626`; `loot_container.gd:330`; `lockpick_table.gd:18`; `swinging_door.gd:238,767`; `docs/FIDELITY_GAPS.md:1505`; GH #451 (cap leg) | parser data | mission | PORT_DECISION W9-P2; GH #451 |
| BC-15 | Most Niagara effects are billboards/tinted quads, lights are one budgeted omni, loop timing unknown, 23/29 atlas sprites never bind | S3 | `docs/FIDELITY_GAPS.md:43,145,227,407,1563`; GH #279; `level_loader.gd:9134,9255,9302,9428` | parser data | world/visual | H-H02 / GH #279 |
| BC-16 | Blocker volumes sized wrong or always-built despite `generate_collision=false`; convex/heuristic colliders stand in for 288 authored blockers; JawTrap geometry off | S2 | `parse_tables.py:4133-4195`; `level_loader.gd:4373,8908-9017,8916-8924` (C3 #35–37); `docs/FIDELITY_GAPS.md:2682,1509`; App #117/#138 | parser data | world/visual | ADV04-05/12/13/14 |
| BC-17 | Stale generated data: minor-loot spawner row missing (run `make normalize` owed); unrecognized mission row silently loads the example map; side-mission credit falls back to a suffix guess when contracts file absent | S3 | `docs/reports/logs/final-parallel/run_tests.log:10821`; `game_data.gd:1116` (×198 fallback lines); `game_data.gd:870` | parser data | mission | NEW (logs #12/#24); PORT_DECISION game_data:870 |
| BC-18 | ~58 authored abilities missing (181 GA + 180 GE hand-carried, no parser); 4 invented port tools instead | S2 | `docs/FIDELITY_GAPS.md:144,705`; GH #276 | parser data | mission | GH #276 |
| BC-19 | Street/Guildhall dressing missing: 667 decals textureless, grass/splines unparsed, steel drums unplaced, flat veils, no long-range lightning, safe-room portal is a shader stand-in, clue props carry an invented light | S4 | `docs/FIDELITY_GAPS.md:1449,1652,1704,1372,1207`; App #93/#115/#118/#124 | parser data | world/visual | HL-1; App #93/#115/#118/#124 |
| BC-20 | Scene variants/interiors: 104 variants selected with zero overrides, interiors never spawn, variant-suppressed spawns can still appear, contract binding silently gives no credit | S3 | `docs/FIDELITY_GAPS.md:2509,2531`; App #96; GH #262 (spawner leg) | parser data | mission | NEW (merged) |
| BC-21 | HUD endgame exit name is a fixed per-map string; it ignores the gate you actually summoned | S3 | `docs/FIDELITY_GAPS.md:127`; `hud.gd:5125` | parser data | HUD | Wave-5 review PARTIAL |
| BC-22 | Weather with a missing horizon colour fails closed to a black sky (latent: only synthetic presets hit it in logs) | S3 | `docs/reports/logs/final-parallel/e2e.log:13419`; `test_audio_control.log:124,134,142` (log census #27) | parser data | world/visual | NEW (latent) |
| BC-23 | Empty-banked haul is fabricated from score on blank match_id (HUD invents kept/original/money_taken) | S1 | `hud.gd:3597-3605,3618-3645`; `mission_controller.gd:423-424,6935-6936` (C3 #1); `CYCLE_2_STATE.md:78` | consumer logic | HUD | C2-02-01 twin (C3-01) OPEN |
| BC-24 | Quitting to desktop or losing the host banks **zero** haul; client timeout banks locally, stale payout flags never reset, no ally-revive producer — note PORT_DECISION cluster (`net_manager.gd:24`) claims settle-as-capture instead: paths conflict, runtime adjudication UNVERIFIED | S1 | `hud.gd:3423,6616,6634-6638,4886-4891`; `net_manager.gd:538-545,143-146`; `mission_controller.gd:318-328` (C3 #24); GH #452 | consumer logic | mission | ADV03-01 / GH #452 |
| BC-25 | A poisoned pending payout can persist and re-bank; applied-ledger evicts ids after 128 runs so old payouts can pay twice; payout ring/silent-zero | S2 | `save_system.gd:1875-1933,1894-1895,1920` (C3 #28); `e2e.log:18459`; `run_tests.log:11309` (ledger ×49); App #99 | consumer logic | mission | ADV03-05 / App #99 |
| BC-26 | ESC during spectate opens pause over the overlay; pause can double-fire after handled input; spectate roster is live-node count, no authored roster | S2 | `hud.gd:4614-4628,4917-4948,4917-4929` (C3 #2/#16); `escape_gate.gd:315` | consumer logic | HUD | UIH-03/C2-02-06, C2-02-14/UIH-11 |
| BC-27 | Settings “revert” doesn't restore rebind/mobile-tier state | S2 | `settings_ui.gd:313-343,348-371,1150,1188` (C3 #19) | consumer logic | menu | C2-02-51/53 |
| BC-28 | Fairy key-steal succeeds ~1% (manual [F] is 100%); loot-fail never falls through to key; major-loot fairy chance (6%) is dead code; guard keys carry value 150 so roll semantics key off `kind` | S1 | `pickpocket_fairy.gd:31-35,143-183,156,169`; `guard_ai.gd:3334`; `laneD/fairy_try_pickpocket.md:15-35` (C3 #39/#41) | consumer logic | mission | A05-01/C2-05-01, A05-03/C2-05-02 |
| BC-29 | Civilians never hear/flee authored breakage (25 m Heavy); break/gramophone hearing exists only inside guard code, all other listeners + reachability count (12) stale | S2 | `civilian_npc.gd:692-708,74,695`; `noise_bus.gd:177`; `hearing_data.gd:23-28,77-124,598-618`; `guard_ai.gd:129-139`; `audio_manager.gd:434-435` (C3 #49/#50); App #105 | consumer logic | AI | A06-01/C2-06-2, A06-02 |
| BC-30 | No baked navmesh on shipped maps: guards/civilians steer straight-line and press into corners; civilian snap races first sync; NPC wall penetration; LOS mask split | S2 | `e2e.log:2779` (`nav_steering.gd:234` ×17–18), `:2723` (`civilian_npc.gd:792` ×13); `docs/FIDELITY_GAPS.md:1088`; App #89/#110 | consumer logic | AI | N-P3; logs #10/#11 |
| BC-31 | HUD lockpick-jam path uses an unmapped tag + old damage table — lockpick levels 5–6 unreachable via HUD | S1 | `hud.gd:6109-6113`; `hearing_data.gd:83`; `swinging_door.gd:1017,1080` (C3 #58) | consumer logic | HUD | A09-02/SD-07/C2-07-07 |
| BC-32 | Sprint-disabled still drains stamina (only speed is capped) | S2 | `thief_character.gd:2558-2565,2586-2612,2874-2875` (C3 #42) | consumer logic | mission | A05-04/C2-05-16 |
| BC-33 | Tapping Shift sprints instead of dodging (probe pins the wrong behaviour); jump buffered before pause fires on resume; dash refusal is silent (warning only) | S3 | `thief_character.gd:2560,703-712,2353-2355,2647,528,844-865`; `probe_shift_tap_hold.gd:117-120`; `test_dash_seat_0544.gd:96` (C3 #44/#45/#46) | consumer logic | mission | A05-06, A05-07/C2-05-30, A05-08 |
| BC-34 | Walking down stairs bobs riser-by-riser (re-seated, not glued; 4–12 airborne frames) | S3 | `docs/FIDELITY_GAPS.md:2281,2127` | consumer logic | mission | NEW |
| BC-35 | No key inventory: `Guildhall Key`/`Vault Key`, “Already Have Key”, “Requires Vault Key” gating absent | S2 | `docs/FIDELITY_GAPS.md:278` | consumer logic | mission | SF-02 |
| BC-36 | Multi-slot containers truncate to `slots[0]`; display-case lock→smash bypass | S2 | GH #451 | consumer logic | mission | GH #451 |
| BC-37 | Fresh Den entry falls back to `old_manor` instead of your last map | S2 | `mission_controller.gd:225,228,291-292,1128-1129,1963,2386-2396` (C3 #30) | consumer logic | Den | ADV03-07 |
| BC-38 | Den lamps permanently dead if first bind misses; desk/wall lamp glow unanchored; deco export empty (markers loop vs actors); candelabra/wall toggles unwired; lamp toggle leaves fill light on | S1 | `den_wall_light_area.gd:60-133`; `den_desk_lamp_area.gd:49-130` (C3 #26); `e2e.log:686` (×15+15); GH #456 | consumer logic | Den | ADV03-03/C2-03-07; GH #456 |
| BC-39 | Decoration pedestals can duplicate beyond 4 slots and cycle a fixed tableau instead of your saved loot | S2 | `level_loader.gd:4883-5019`; `thieves_den_hub.gd:85-95` (C3 #27); `den_decoration_pedestal.gd:14` | consumer logic | Den | ADV03-04/C2-03-08 |
| BC-40 | Swinging door closes onto its occupant and overlaps them until they step out (settled “behavior of record”) | S3 | `swinging_door.gd:18` (lowercase-todo leaf row 3) | consumer logic | world/visual | NEW |
| BC-41 | Spawn/climb holes: M2 spawns inside wall shell, climb-through-walls, safe-room spawn pose/selection wrong (S12) | S2 | `docs/FIDELITY_GAPS.md:846,858`; App #92/#136 | consumer logic | mission | s12-spawn lane; App #92/#136 |
| BC-42 | Zipwire mid-air release strands the player | S2 | GH #254 | consumer logic | mission | GH #254 |
| BC-43 | Door-leaf GLB bind fails silently (two-sided coverage unclear); turret heads may double-spawn (loader head + 0.01 m GLB fallback) | S3 | GH #436, GH #435 | consumer logic | world/visual | GH #435/#436 |
| BC-44 | Devices only 7 families run; `detection.json`/`clues.npc_spawners` dead keys; magnetic-lock/secret-bookcase producer-scope only | S2 | `docs/FIDELITY_GAPS.md:1663,710,378` | consumer logic | mission | NEW (merged) |
| BC-45 | Destructibles only break via held-secondary smash (`PORT_DECISION`); broken-chest visual is a fallback, no fracture mesh exists | S3 | `docs/FIDELITY_GAPS.md:1418,1424` | consumer logic | mission | NEW |
| BC-46 | Post-match flow differs from shipped: inline panel + optional XP modal vs portal→spectate→LOADING→SUCCESS→XP BREAKDOWN→Den | S3 | `docs/FIDELITY_GAPS.md:281` | consumer logic | menu | SF-05 |
| BC-47 | Toasts: 21 of 23 `DT_ToastConfig` rows unwired (KO, escape, vault, clue, pickpocket-failure…) | S3 | `docs/FIDELITY_GAPS.md:1439,2683,279,504` (file internally conflicts on stash toast) | consumer logic | HUD | SF-03 |
| BC-48 | Warburg Effigy flow (£2,500, “Quest objective is complete! (for now)”, +£1,000) listed as discrepancy with no port-side sentence — symptom ambiguous in source | S2 | `docs/FIDELITY_GAPS.md:275-280` | consumer logic | mission | SF-04 |
| BC-49 | Co-op authority incomplete (loot/AI); Spider chain local-only in co-op — consumer leg of BC-100/BC-111 | S3 | `docs/FIDELITY_GAPS.md:1921,2042` | consumer logic | mission | NEW |
| BC-50 | Turret “Friendly” state has no producer (decl `:207`, consumer `:966`); amber Warning tuple mislabelled as Friendly teal | S2 | `security_turret.gd:60-87,207,966` (C3 #69; CYCLE1 #12) | consumer logic | world/visual | A09-05; F06-98 partial |
| BC-51 | Opening-door hearing trusts `is_open` while the door is still swinging | S3 | `docs/FIDELITY_GAPS.md:627,509` | consumer logic | AI | #348 |
| BC-52 | Thief-vision highlight broadcasts to all categories (no per-category routing) | S3 | GH #420 | consumer logic | HUD | GH #420 (H1-6) |
| BC-53 | Dead/fragile wiring: dead `quest:1` emitted, objective enrichment drops `loot_type` (spawner e2e untested), dead `_loc_fmt`/`_loc_upper`/`set_lockpick_progress` never deleted | S2 | `parse_settings.py:406-410`; `game_data.gd:1747-1752`; `mission_controller.gd:5748-5762` (C3 #67); `mission_prep_ui.gd:1807`; `main_menu.gd:646`; `hud.gd:4099-4102` (C3 #15) | consumer logic | tools | A07-02; C2-02-12/16/21 |
| BC-54 | Prep env hooks (`TAT2_PREP_STAGE`/`TAT2_UI_NO_STAGE`) still live in shipping prep code | S2 | `mission_prep_ui.gd:164,484` (C3 #63) | consumer logic | menu | C2-09-05/07 |
| BC-55 | Guildhall runs ~39 FPS @1080p/high; 60 FPS not achieved (absolute figures carry severe-thermal caveat) | S2 | `docs/FIDELITY_GAPS.md:1920,1970,62` | consumer logic | world/visual | NEW |
| BC-56 | Audio parity: UE menu is silent but port plays?, loading not muted, countdown/VO mistimed; prep-lobby ticks + FTUE `fairy_intro` replay over loading dismissal; lantern silent; FTUE VO deferred out of loading window | S3 | GH #282; `docs/FIDELITY_GAPS.md:1119`; App #114; `audio_manager.gd:1741` | consumer logic | audio | GH #282; FIDELITY #24 remainder |
| BC-57 | VO largely unwired: 307/645 lines mapped, 338 tabulated-but-unwired; gramophone diegetic gap | S3 | `docs/FIDELITY_GAPS.md:823,894`; App #104; `vo_director.gd:12,16` | consumer logic | audio | #103; App #104 |
| BC-58 | Voice stealing at `MAX_VOICES` in dense scenes (oldest voice stolen) | S3 | `docs/reports/logs/final/run_tests.log:1492,1662` (log census #29) | consumer logic | audio | NEW |
| BC-59 | Lambda captures freed mid-e2e (use-after-free symptom, exactly at errscan max 13, no backtrace) | S2 | `docs/reports/logs/final-parallel/e2e.log:40299` (×13) | consumer logic | tools | NEW (log census #8) |
| BC-60 | Gate evidence blind in five ways: suite-96 fail-open consumption; 9/10 child launches unbounded; ratchet parses serial runner only (parallel 121–122 tasks unbound); `PARALLEL_GATES fails=0` verdict stdout-only, never logged; bare `make gate-ratchet` re-validates stale serial `final/` and fails 12 | S2 | GH #455; `check_gate_ratchet.py:966-967,1065-1073,1513,1702` (C3 #65/#72/#75/#77); `run_gates_parallel.sh:455,461`; `Makefile:233-236`; `.github/workflows/code-quality.yml:25`, `dead-code-and-deps.yml:34`, `sonar.yml:59-73,97` | consumer logic | tools | A09-01/09-11; ADV08-01/04/06; GH #455 |
| BC-61 | Vacuous/weak tests pin bugs: any `*_RMA.png` passes ORM check; turret memory-aim passes under both sweep and memory branches; hearing-latch hardening absent; fairy regression enshrines the 1% roll and never drives a real guard; coyote/buffer windows unpinned; DXIL quotes paraphrased in pins | S2 | `test_parse_materials.py:103-110` (C3 #21); `test_wave2_ai_p1.gd:108,114-137`; `hearing_data.gd:170-192`; `probe_fairy_roll_order.gd:19-189`; `test_movement_m1_m2.gd:164,197`; `run_tests.gd:1806-1815` (C3 #33/#40/#43/#51/#52) | consumer logic | tools | C2-01-046; A06-03/F06-37; A06-04/F06-90; A05-02; A05-05; ADV04-03 |
| BC-62 | Dec-11 snapshot red: 2 new test files orphaned (`test_cycle3_guards_sky_regressions`, `test_cycle3_hud_cluster`), parallel runner declares 121 vs expected 122 tasks — correlates with in-flight partial rerun, needs settled-HEAD rerun | S2 | `docs/reports/logs/final-parallel/gate_manifest.log:5`; `test_wave5_data_qa.log:278` (log census #2/#3) | consumer logic | tools | NEW (snapshot; Dec-10 run was green 122) |
| BC-63 | Errscan tamper test FAILs 2 checks against Dec-10 log — suspect stale-log artifact, unproven | S3 | `docs/reports/logs/final-parallel/test_e2e_errscan_min_tamper.log:44` (log census #4) | consumer logic | tools | NEW (UNVERIFIED) |
| BC-64 | Invisible obstacles: QueryOnly bush/window intrusions form a ceiling over Guildhall stairs; courtyard walkable slab floats at y=27 over entrance stairs | S2 | `docs/FIDELITY_GAPS.md:35,289,638`; GH #254, GH #437 | consumer logic | world/visual | #254 / GH #437 |
| BC-65 | Input binding remap: authored 1:1 rows don't exist for Godot, so actions are split/merged (sprint merge, tap/hold merge, Vistara over Ability06, LB chord promoted) — control feel/hints differ subtly | S4 | `input_actions.gd:12,249,282,327,337-365,600,640,677` | consumer logic | mission | PORT_DECISION (deliberate) |
| BC-66 | Exporter blocks on async ×3 (`GetAwaiter().GetResult()`, sonar S6966); 15 DESIGN-CALL triage rows never enumerated, owner decisions pending | S3 | `tools/tat-extract/Exporter.cs:650,699`; `Program.cs:266`; `CYCLE_2_STATE.md:80-82`; `CR457_MINOR_TRIAGE.md:58-60` | consumer logic | tools | sonar S6966; CYCLE #8/#17 |
| BC-67 | Wallpaper/Den walls get invented tint + roughness ≥0.72 by name substring | S2 | `level_loader.gd:2245-2250` (C3 #11) | invented value | world/visual | C2-01-004-residual = ADV04-07 |
| BC-68 | Post-match XP rows recomputed/invented when detail missing | S2 | `post_match_ui.gd:710-741` (C3 #4) | invented value | HUD | C2-02-03 |
| BC-69 | Settings defaults wrong: SprintToggle off, volumes 0.8, MotionBlur off (UE: on/1.0/on) | S2 | `settings_ui.gd:276,284-290,321,325-328`; `save_system.gd:473,493` (C3 #20) | invented value | menu | C2-02-56/57/58 |
| BC-70 | Loadout is an invented fixed 5-slot (authored: 1 Primary + 2 Secondary + MovementAbility); wardrobe default slot 3 equips wrong tool (`slither_sap`); zero stamina cost on dodge/dash | S2 | GH #454; `wardrobe_ui.gd:249-258` (C3 #14) | invented value | HUD | GH #454; C2-02-10 |
| BC-71 | Dash is fully invented (0.2 s / 8 m/s / 3.0 m noise, no GA/BP/DT source) with invented prefer-B seat-fill that can refuse equips | S2 | `thief_character.gd:690,4801,2002,1986-1998` (CYCLE #3) | invented value | mission | C2-05-15 (05-44) |
| BC-72 | Guard placement is invented: pick-one-per-layer + 4/6/8 caps (116 markers exist, no authored cap); empty plan invents 4 guards at fixed offsets and back-fills skipped markers | S1 | `guard_placement.gd:18-21`; `mission_controller.gd:5084-5241` (`:5206,5215,5224,5233`) (C3 #25/#62) | invented value | AI | ADV03-02/C2-03-04/05; C2-09-39/40/41 |
| BC-73 | Gramophone/phonograph hearing range invented (DT magnitude 0.0 → legacy 10 m; probe claims 20 m bypassing the bus); noise-bus gait loudness bands self-declared invented; crouch uses Walking row; bottle impact ≈10 m | S2 | `audio_manager.gd:433,438,1146`; `probe_player_ai_wave5.gd:406-483`; `e2e.log:6926` (noise_bus ×16); `hearing_data.gd:64,108`; `audio_manager.gd:427-439` (C3 #54/#56) | invented value | audio | PORT_DECISION debt; C3 A06-06/A06-08 |
| BC-74 | Successful pickpocket emits an invented 4 m alert + detection bump, unlabelled | S3 | `guard_ai.gd:3276-3281` (C3 #47) | invented value | AI | A05-09/C2-05-39b |
| BC-75 | Dodge/jump noise unlabelled; jump-dodge silent — audibility inconsistent; dash/dodge hearing tags invented fail-closed (0 DT rows) | S3 | `thief_character.gd:4863-4875` (C3 #55); `guard_ai.gd:133` | invented value | AI | A06-07/C2-06-19 |
| BC-76 | Hearing-decay UE constants unverified; port-pinned constants stand in | S3 | `CYCLE_2_STATE.md:83-84`; `guard_ai.gd:193-206`; `cycle_2/audit/INDEX.md:50-51` | invented value | AI | F06-58/F06-139 (nearest) |
| BC-77 | Pings linger 15 s with cap 6 (UE: 5 s) | S3 | `hud.gd:6300,6302` (C3 #18) | invented value | HUD | C2-02-19 |
| BC-78 | Endgame clock precedence KF13 > ladder > QG is unproven natively; sourceless 480 s fallback fires | S3 | GH #422; `game_data.gd:963`; `game_state.gd:660,674`; `mission_controller.gd:172,178,1515`; `run_tests.log:11393` | invented value | mission | GH #422 (H1-9); PORT_DECISION debt |
| BC-79 | Payout/XP formulas invented: Ghost/Shadow multipliers +0.25/+0.10 (no authored row), XP composition formula absent in capture, FTUE XP credit 20/tag borrowed from contracts, kept-loot ratios escape 1.0/capture 0.0 hard-coded | S3 | `game_state.gd:1307-1316`; `save_system.gd:1439`; `progression.gd:317`; `loot_inventory.gd:143` | invented value | mission | PORT_DECISION debt ×4 clusters |
| BC-80 | Invented defaults: null `starts_on` turrets coalesce to ON; Guildhall weather inferred “gloomy” (zero authored PresetOverrides) | S3 | GH #428, GH #426 | invented value | world/visual | GH #426/#428 |
| BC-81 | Turret SearchCone reuses detector shader vs authored scattering 0.0; cone idle/alert colours are stand-in constants | S3 | GH #424; `security_turret.gd:51,54` | invented value | world/visual | GH #424 (H2-4) |
| BC-82 | Ward active colour purple (authored saved colour is green #7DFFB2); alarm wash cone 32° vs authored 15°, held past 2 s reset; crimson spotlight APPROX_LIGHT, Kismet triggers are PORT_DECISION stand-ins; alarm POV 0.6 vs 1.0 m | S3 | `ward_zone.gd:45`; `alarm_eye.gd:121,652`; `docs/FIDELITY_GAPS.md:1235,1241,783,1257`; App #123 | invented value | world/visual | NEW merged; App #123 |
| BC-83 | 600×600 KillZ floor is port-invented (no authored KillZ); fall-immunity chain limit is retained tuning with no UE path | S4 | `docs/FIDELITY_GAPS.md:1565`; `e2e.log:6902` (`AIR_GRAPPLE_CHAIN_LIMIT=2`) | invented value | mission | NEW |
| BC-84 | Tool physics/economy approximations: goo/slime flight+slip simplified, projectiles free-cover, sap refund >MaxAmmo, ammo-cache bottles→99, slithersap 30 m raycast on sourceless constant, unfused sap despawns at 2 s, ammo pickups refill to max | S3 | `docs/FIDELITY_GAPS.md:1659,772`; App #113/#116/#122; GH #421; `slithersap_projectile.gd:27,78`; `world_pickup.gd:25` | invented value | mission | GH #421; App #113/#116/#122 |
| BC-85 | Stash is one-use in port vs authored multi-use prompt | S3 | GH #427 | invented value | mission | GH #427 (H2-7) |
| BC-86 | Den atmosphere invented: pinned fog-energy targets (cap 2.0, no capture ref), warm-amber ambient floor (authored overall near-zero), safe-room dressing composition/transform port-authored | S3 | `weather_profile.gd:186`; `mission_controller.gd:1549-1555`; `safe_room_dressing.gd:26` | invented value | Den | GH #241 (amber); PORT_DECISION debt |
| BC-87 | Guildhall safe-room slab is invented geometry (no authored mesh; collision dropped over cap); missing-mesh paths skip draw+collider entirely (`MISSING-UPSTREAM`, todo-4 class) | S3 | `level_loader.gd:6624,10568,10601-10623`; GH #437 (slab leg) | invented value | Den | EXPANSION 04-41; GH #437 |
| BC-88 | Civilian wander/flee constants tabled (6 m radius, no authored source); EQS flee replaced by procedural away-vector, clue-giving unimplemented | S3 | `civilian_npc.gd:61`; GH #423 | invented value | AI | GH #423 (H1-10) |
| BC-89 | Fairy presentation values (offset/arrive/spawn/sphere/light) have no UE CDO source; downed-voice attribution picks nearest hunting guard (invented) | S4 | `pickpocket_fairy.gd:43`; `mission_controller.gd:7001,7012` | invented value | world/visual | PORT_DECISION debt |
| BC-90 | Tutorial button always hidden; no FTUE gate in main menu | S1 | `main_menu.gd:790-909` (C3 #3) | missing UE counterpart | menu | UIH-04/C2-02-07 |
| BC-91 | Scramble system not implemented (authored BP_Player_Base: speed 100, 0.25 s, surface speeds, auto-mantle) | S2 | `thief_character.gd:3633-3636` (C3 #61) | missing UE counterpart | mission | C2-09-31; 05-17 |
| BC-92 | StateTree shadow-only: 16/17 trees cannot emit (no targeting/knowledge/alarm bus, conversation, lockdown registry, EQS runner); interpreter semantics invented (UNKNOWN≈FALSE, required-event timing); Evil Eye never rotates; ward direct activation missing; downed-body events retained until release | S2 | GH #442, GH #453; `docs/FIDELITY_GAPS.md:164,186`; `guard_ai.gd:5`; `interpreter.gd:6,50,381,533,879`; `reaction_roles.gd:309` | missing UE counterpart | AI | GH #442/#453; F08-18/F08-25 |
| BC-93 | Body carry/drag missing in both port and shipped extracts | S3 | GH #412; `docs/FIDELITY_GAPS.md:135` | missing UE counterpart | mission | GOALS G2 / GH #412 |
| BC-94 | DoubleBase secondary door pivot never coupled/swung; secondary swing sign unresolved, Ghidra-gated; deferral absent from FIDELITY_GAPS | S2 | `swinging_door.gd:418-421` (C3 #66); `CYCLE_2_STATE.md:78-79` | missing UE counterpart | mission | A07-01/SD-02/C2-07-02 |
| BC-95 | Astral form is unseen/unheard by guards+civilians “by design decision” — no BP/GE/StateTree astral-perception source in dumps | S3 | `guard_ai.gd:2301`; `civilian_npc.gd:598,674` | missing UE counterpart | AI | PORT_DECISION (Wave-2 Lane B, deliberate) |
| BC-96 | Hearing occlusion is binary with no wall-penalty field; failed segment test passes stimulus unoccluded (fail-open, warned once); bothered-by loudness discarded for authored tags (hard in/out step) | S2 | `hearing_occlusion.gd:27,77,82`; `noise_bus.gd:40,47` | missing UE counterpart | AI | PORT_DECISION debt (TERMINAL, needs native dump) |
| BC-97 | Lockpick input mapping contradicts authored `GA_Lockpick` (carried for ruling); lockpick presentation is a stand-in (0 extracted animations, stand-in hands) | S3 | `docs/FIDELITY_GAPS.md:559,2476,1617` | missing UE counterpart | mission | H-M10b; #32(4)/PG-2 |
| BC-98 | Wire-crank always takes rank-0 duration 6.0 s; upgrade ranks (5/4 s) unreachable without upgrade-rank tracking | S3 | `thief_character.gd:164`; `docs/FIDELITY_GAPS.md:708` | missing UE counterpart | mission | #280 |
| BC-99 | Mantling 2.75–4.0 m ledges reuses the 300 cm clip/duration (authored MaxHeight 400 cm, no dedicated clip) | S4 | `docs/FIDELITY_GAPS.md:2119` | missing UE counterpart | mission | #286 |
| BC-100 | Spider personal chain can idle at `delivered` — no authored pointer to the 04 informant, informant has no VO/nameplate | S3 | `docs/FIDELITY_GAPS.md:2039` | missing UE counterpart | mission | NEW |
| BC-101 | Animation playback: 205/213 montages never play, 317 notifies unused, 14 blend-space graphs + AnimBP unparsed, montage wrappers skipped, shock montage no-ops (clip absent), electrocuted anim unbound, KO prop/camera/prone approx | S3 | GH #277; `docs/FIDELITY_GAPS.md:146,1694,2682`; `animation_library.gd:284-292`; `e2e.log:24807`; App #90; `thief_character.gd:1296,1342` | missing UE counterpart | world/visual | GH #277; App #90 |
| BC-102 | UMG layouts parsed-not-consumed (225 widgets, 0 runtime consumers); all UI is a hand-built approximation | S3 | `docs/FIDELITY_GAPS.md:147,2682` | missing UE counterpart | menu | NEW |
| BC-103 | Thiefsign radial menu unimplemented; X key bound to per-thief signature ability instead | S3 | `input_actions.gd:303`; `parity_governance.gd:73-78` | missing UE counterpart | mission | PORT_DECISION debt |
| BC-104 | Barrier (vine/ward) break trigger unrecoverable — 0.35 s body-contact dwell invented (HL-3); spawn anchor unrecoverable (anchored on measured Basement-Stairs cluster); vine volume/line mask mismatched; placement approximate, no level record | S3 | `vine_lock.gd:27,41,64`; `mission_controller.gd:70,79,6147,6245`; App #119/#145; GH #432 | missing UE counterpart | mission | HL-3; App #119/#145; GH #432 |
| BC-105 | Quest-capacity native charge path unproven (data Major=3/Minor=1 verified; needs `DoorProject.gpr`, absent) | S3 | `CYCLE_2_STATE.md:75-77`; `loot_inventory.gd:12-22,37,119-134,252-262` (C3 #71) | missing UE counterpart | mission | L51-4/C2-07-20 UNVERIFIED |
| BC-106 | Anchorless natives undecided: loot-roll/hearing/turret/FOV bodies have 0-hit RTTI/xref — umbrella invention risk | S3 | `CYCLE_2_STATE.md:83-84`; `laneD_static_binary.md:82,113` | missing UE counterpart | AI | umbrella (no single id) |
| BC-107 | `escape_markers` is a data array, real group is `escape_points`; `prep_skyline` is expansion schema — UE leg unverified | S3 | `AGENTS.md:73-75`; `game_state.gd:110,737-741`; `escape_gate.gd:196`; `hud.gd:3751`; `mission_prep_ui.gd:131-133` (C3 #38) | missing UE counterpart | mission | ADV04-06 (UE leg unverified) |
| BC-108 | No live Steam oracle for current mission: Cleanout Heist capture is the wrong (Staff) mission; 18/30 REF4 KF moments unverifiable | S3 | GH #13, GH #285 | missing UE counterpart | tools | GH #13/#285 |
| BC-109 | Goo-valve persistent purple domes/puddle dressing unbuilt | S3 | GH #425 | missing UE counterpart | world/visual | GH #425 (H2-5) |
| BC-110 | Vistara prompt/feedback gap; diamond equip mapped to thief-vision toggle (no authored primary ability/throw) | S3 | `docs/FIDELITY_GAPS.md:712`; `thief_character.gd:2274` | missing UE counterpart | HUD | #283; PORT_DECISION deliberate |
| BC-111 | Coyote-time + jump-buffer 0.10 s windows have no fields in UE dumps | S3 | `thief_character.gd:617` | missing UE counterpart | mission | PORT_DECISION deliberate |
| BC-112 | Sky divergence: colours dimmed by max-norm (not authored-verbatim); curve branch uses view-up remap not absolute sun height; fallback legs multiply horizon×0.55 / zenith×0.6 — GH #450 still describes a rebuilt sky with 650× lift + veil vs authored `C_Sky_Gradient` (conflicts with AGENTS settled contract; latest code state needs re-verification, issue OPEN) | S2 | GH #450; `weather_visuals.gd:299-361`; `tat_sky.gdshader:49,227,244-260,258`; `run_tests.gd:1809-1815` (C3 #32/#60/#70) | visual-layout | world/visual | GH #450; C2-09-21/22/26/27/29/30 |
| BC-113 | Sky/rain are procedural stand-ins: hash stars (no catalogue), FBM clouds, moon halo + 100 textureless moon planes, rain rate/speed approximated (`1800*intensity` box), occlusion grid leaks at eaves; menu rain scalar approximated | S3 | `tat_sky.gdshader:6,178,208,265,310`; `weather_visuals.gd:52-84,296,646-770,176-180`; `docs/FIDELITY_GAPS.md:1746`; `main_menu.gd:27` | visual-layout | world/visual | PORT_DECISION deliberate (labelled APPROXIMATE) |
| BC-114 | Street fog is dense blobby white-grey masses / all-encompassing dark cloud with gaps; volumetric cone is port-authored vs KF074 gradient; height-fog integral approximated with base 0 | S2 | `docs/FIDELITY_GAPS.md:2622,2630,2683`; `weather_profile.gd:694,1291-1324` | visual-layout | world/visual | #91 fog remainder |
| BC-115 | Black voids: 35×16 m / 356×8 m light bubbles with zero lights (82.6% evicted at budget) — light-bubble cap raised to 193 resolved the old form; fog remainder is BC-114 | S2 | GH #91; `docs/FIDELITY_GAPS.md:44-56` | visual-layout | world/visual | GH #91 |
| BC-116 | Per-scene lighting overbright/cooler than authored (foyer +28.4%, parlor +28.4%, street +25.4%, safe room +87.3%); interiors dark: GI `sdfgi` unmeasured, `LumenDiffuseColorBoost` not emitted, AEM NAN headless, IBL default-off; Lumen replaced by SSAO/shadow-LUT/eye-adaptation stand-ins | S2 | GH #284; `docs/FIDELITY_GAPS.md:712,243,270,1550`; `weather_profile.gd:250,542,957,1239,1431`; `level_loader.gd:9106` | visual-layout | world/visual | GH #284 (#256); R3 APPROXIMATE |
| BC-117 | Candle flames seat 10–20 cm off their wicks; 0/135 candle lights cast light (emissive only, by budget); lantern flame is a static sphere with no flicker; crank gem nearly dark (lit=0.002) | S4 | GH #458, GH #225; `docs/FIDELITY_GAPS.md:1613`; `toggleable_lantern.gd:36`; `vfx_manager.gd:286` | visual-layout | world/visual | GH #225/#458 |
| BC-118 | Foyer beam look fails KF27 (5/9 terms; cream bars, peak 49.07% vs 40.19%) and exact cyan node replaced by a `PORT_APPROX` lozenge; foyer floor plate/node geometry guessed, plaque font invented; street sign lettering dim/illegible at 27 m (4.0 loader cap eats authored 5.0 emissive); `BARRON'S DEMOLITION` banner absent; KF15 drums unplaced; street-car curve sampled linearly | S3 | `docs/FIDELITY_GAPS.md:801,1225,1248,1367,1372,1886`; `foyer_dressing.gd:21-269`; `street_car.gd:30` | visual-layout | world/visual | KF27/KF15; PORT_APPROX deliberate |
| BC-119 | Residual visible artefacts: Guildhall POI graybox floors/floating furniture, white glass/emissive plates, mirrored `PICK LOCK` reflection, vault leaves with no runtime frame, HL-1 shader family (ward/veil/vine/alarm/smoke/glass/lens-rain) built from frames not decompiled graphs, code-built VFX (flame/dust/outline/smoke plume/aim cone), foliage/neon material approximations, green guard-silhouette VFX unproven, invented eye-glow + alert-indicator meshes | S3 | `docs/FIDELITY_GAPS.md:1906,277,1207`; `vault_door.gd:26,57,457`; `tat_*.gdshader:2-9` (8 files); `vfx_manager.gd:4-1483`; `level_loader.gd:1416,2136`; `guard_ai.gd:472,3143` | visual-layout | world/visual | HL-1/R3 deliberate; SF-01 remainder |
| BC-120 | HUD prompt text contrast 3.03–4.32 (floor 4.5); prompt clipping top/bottom at small sizes | S4 | `docs/FIDELITY_GAPS.md:815`; GH #225 (clipping leg) | visual-layout | HUD | UI2-03 DELTA; GH #225 |
| BC-121 | `FALLBACK BOUNDS` debug text can draw in the shipping HUD; stale “no map boundaries yet” headers + patch file remain though 13 rows ship | S3 | `hud.gd:1006-1009,6153-6155`; `map_boundaries.gd:20-27`; `build/qa/w9/parse_tables-map-boundaries.patch` (C3 #12/#13) | visual-layout | HUD | UIH-10/C2-02-05; UIH-02/C2-02-04 |
| BC-122 | UI presentation approximations: monochrome slot-icon shader, blurred Ledger/Wardrobe backgrounds, briefing paper tone/keycap deferred; Den H/R hint glyphs invented (#338); quit is two-press (no window widget); progression panel standalone vs authored Ledger tab; prep render floor 1280×720 invented; focus navigation is tree-order ring vs authored per-widget graph; wardrobe/ledger/map/prep/countdown/briefing cluster (#107) | S4 | `docs/FIDELITY_GAPS.md:2323`; `hud.gd:4385`; `main_menu.gd:844`; `progression_ui.gd:29`; `mission_prep_ui.gd:179`; `focus_nav.gd:21`; App #107 | visual-layout | menu | App #107; PORT_DECISION deliberate ×6 |
| BC-123 | Map table animates only one map | S3 | GH #254 (map leg) | visual-layout | menu | GH #254 |
| BC-124 | Prep compaction hidden-header charge undecidable statically (UNVERIFIED claim) | S3 | `mission_prep_ui.gd:780` area (C3 #23) | visual-layout | menu | C2-02-62 UNVERIFIED |
| BC-125 | Tool-preview 3D may render in the wrong world (latent, claim unverified this wave) | S3 | `tool_preview.gd:45-91` (C3 #17) | visual-layout | HUD | C2-02-15/UIH-12 latent |
| BC-126 | 94 user-visible strings bypass localization (no authored row); 112 UI strings are labelled port copy incl. standalone `Thieves' Den` label | S4 | GH #445; `docs/FIDELITY_GAPS.md:1667,2399` | visual-layout | HUD | GH #445; FIDELITY #55 |
| BC-127 | Unconscious-head status icon has no authored trigger in extraction, so it never appears from mission play (procedural disc drawn when shown) | S4 | `docs/FIDELITY_GAPS.md:2374`; `status_icon.gd:11,126` | visual-layout | HUD | NEW (merged PORT_DECISION) |
| BC-128 | Light Gem direction/selection is `derived-approx` (native widget index selection not in dump); stealth-gem sphere falls back to procedural shader when the 21-slice `Texture2DArray` payload is absent; HUD gem/noise/status/health specifics retired with probe | S3 | `docs/FIDELITY_GAPS.md:975,2435`; `hud.gd:91,137,5237,5368`; App #106; `retired_tests.txt:40` | visual-layout | HUD | App #106 |
| BC-129 | Title-only defects with no fuller symptom anywhere: #139 Fixer role, #141 sight fallbacks, #142 belt-prop proxy | S3 | `docs/FIDELITY_GAPS.md:781` (Appendix B) | consumer logic | AI | App #139/#141/#142 |
| BC-130 | Teardown leaks allowlisted away: errscan ceiling re-raised 8→14, 7 ObjectDB instances (Node/ArrayMesh/Material/Shape/GDScript) with no owning suite, RID classes per suite, Dummy-renderer noise diluting real `RendererSceneCull Instance` + `JoltShape3D` leaks | S2 | `build/qa/e2e_errscan.sh:41-59,134`; `tools/gate_ratchet.json:102`; `docs/reports/logs/final-parallel/run_tests.log:11932-11941`; `sprint-wave3-20261208.md:145`; `CYCLE_2_STATE.md:58-61` (C3 #64) | engine-noise | tools | A09-04; errscan debt |
| BC-131 | `!is_inside_tree()` errors from e2e harness building interact nodes off-tree (distance check lacks guard) — noise in harness, would error anywhere off-tree | S4 | `e2e.log:15962` (×10, backtrace `swinging_door.gd:622`, `loot_container.gd:456`) | engine-noise | tools | NEW (allowlisted at measured max 10) |
| BC-132 | Supply-chain watches open: SkiaSharp CVE-2026-58641 reevaluation; Godot >4.7.2 migration (CVE-2026-110734/35/36) | S4 | GH #88, GH #87 | engine-noise | tools | GH #87/#88 |
| BC-133 | Stale docs/comments keep lying: sky veil/normalisation comments describe deleted code; errscan ceilings written 26/2/8 vs live 26/2/14; PF inventory “YES=12” overstates landed work ≥6 rows; ratchet note cites wrong commit `55f9c8ce` (diff is `c9442f18`); `string_audit.routed` 373→347 (−26) cause still owed; KF104 headers say free-play banks 0 while code banks haul | S3 | `tat_sky.gdshader:178-231`; `weather_visuals.gd:11-452`; `e2e_errscan_allowlist.txt:8`; `run_final_gates.sh:620`; `check_gate_ratchet.py:742-746`; `PORT_DECISION_INVENTORY.md:14-43`; `gate_ratchet.json:322`; `save_system.gd:1754-1817` (C3 #29/#34/#59/#74/#78; CYCLE #5) | engine-noise | tools | ADV04-04; ADV08-03=A09-06; A09-03; ADV08-07/C2-08-4; ADV03-06/C2-03-09 |
| BC-134 | Leak signal diluted: harmless Dummy-renderer RID lines share the same exit report as real render-instance/physics-shape leaks; leak counts nondeterministic run-to-run (ObjectDB 3–20, resources 1–10) with ceiling headroom instead of attribution | S3 | `run_tests.log:11936-11941`; `probe_blackjack_race.log:82` (14); `test_vo_director.log:99` (10 resources) | engine-noise | tools | NEW (log census leak detail) |

Excluded as not defects (recorded so dedupe is auditable): intentional
negative-test log clusters (spawn-override validation ×8, corrupt-save
suite ×5+2, authored-collision missing-file trio, env/parity `bogus` gates,
producer-tamper `FAIL:` fixtures inside PASSing suites, synthetic-texture
guards); `Niagara placements` census warnings used as info log (×71);
chapter FTUE collider-budget raise (benign, nothing dropped); hidden
deliberate `PORT_DECISION`s with no player symptom (surface-token alias
dedupe `game_data.gd:40`, curve clamp-edge inference `:396`, contract-title
fallback `:1177`, weather single-owner delegation `weather_profile.gd:358`,
map-boundary naming table `map_boundaries.gd:33`, map AUTO floor-follow
`map_clues_overlay.gd:11`, shout storm-breaker `guard_ai.gd:380`, spectate
roster leg folded into BC-26).

## Counts by root-cause class and player surface

Counts are over the 134 unified rows above (primary class/surface per row).

By root-cause class: `consumer logic` 45 · `invented value` 23 ·
`parser data` 22 · `missing UE counterpart` 22 · `visual-layout` 17 ·
`engine-noise` 5.

By player surface: mission 41 · world/visual 26 · HUD 16 · tools 16 ·
AI 14 · menu 10 · audio 6 · Den 5. (Of the six player surfaces named in
the task: menu 10, Den 5, HUD 16, mission 41, AI 14, audio 6 = 92 rows;
the remaining 42 are world/visual 26 and tools 16.)

By severity: S1=7 · S2=48 · S3=67 · S4=12 (tally-verified against the table).

### `PORT_DECISION` / `EXPANSION` / `APPROX` marker census (context for the counts above)

Exact-substring totals over 310 files in `game/src`: `PORT_DECISION` **130**
(122 word-boundary + 7 `PORT_DECISIONS` plural in `input_actions.gd` + 1
`PORT_DECISION_LITERAL`), variant-family union **164** occurrences;
`EXPANSION` (uppercase) **24**; `APPROX` **59** (incl. `APPROXIMATE` 32,
`PORT_APPROX` 9). The 1 hit at `hud.gd:2496` is a comment stating *no*
decision is introduced — counted by substring, not a cluster.

| Area | PORT_DECISION exact | variant family | EXPANSION | APPROX | of which PORT_APPROX |
|---|---|---|---|---|---|
| core | 55 | 71 | 14 | 46 | 5 |
| missions | 21 | 24 | 2 | 2 | 0 |
| player | 16 | 18 | 0 | 0 | 0 |
| ai | 14 | 22 | 0 | 1 | 0 |
| ui | 10 | 12 | 1 | 5 | 4 |
| devices | 8 | 8 | 0 | 3 | 0 |
| quests | 0 | 0 | 7 | 0 | 0 |
| interact | 4 | 7 | 0 | 2 | 0 |
| stealth | 2 | 2 | 0 | 0 | 0 |
| **Total** | **130** | **164** | **24** | **59** | **9** |

94 deduped decision clusters were extracted by the marker leaf; the
player-visible ones are folded into BC rows above (sky/rain BC-112/113,
dash BC-71, hearing BC-73/96, guard counts BC-72, lock level BC-14,
endgame BC-78, payout formulas BC-79, scramble BC-91, pickpocket semantics
inside BC-28, barrier dwell BC-104, Den dressing BC-86/87). Deliberate-
labelled stand-ins dominate visuals (HL-1/R3 shaders, Niagara, weather);
debt concentrates where a native dump or live capture is the blocker.

## Top 20 player-visible defects (visibility × severity)

1. **BC-01 — guessed/flat/wrong materials everywhere** (S2, world): the
   single largest log signal (8,494 lines final-parallel; 0 lines in
   `final/` only because instrumentation landed between runs — the guessed
   binds predate the counter). `e2e.log:58`.
2. **BC-23 + BC-24 — payout trust broken at both ends** (S1, HUD/mission):
   HUD fabricates haul from score (`hud.gd:3597-3605`) and quit/host-loss
   banks zero (`hud.gd:6634-6638`). Every run's money is suspect.
3. **BC-64 — invisible ceiling / floating slab over Guildhall stairs** (S2):
   players physically cannot ascend authored routes (`FIDELITY_GAPS.md:35`).
4. **BC-115 + BC-114 — black voids and blobby street fog** (S2, world):
   whole areas unreadable (`FIDELITY_GAPS.md:2622`; GH #91).
5. **BC-112 — sky gradient/fog divergence** (S2, world): first thing seen
   in every scene; still tracked by open GH #450 `tat_sky.gdshader:244-260`.
6. **BC-28 — fairy key-steal ~1%** (S1, mission): a headline tool silently
   almost-always fails (`pickpocket_fairy.gd:143-183`).
7. **BC-31 — lockpick levels 5–6 unreachable via HUD** (S1, HUD):
   `hud.gd:6109-6113` unmapped tag + old damage table.
8. **BC-90 — tutorial button always hidden** (S1, menu): first-run players
   get no FTUE (`main_menu.gd:790-909`).
9. **BC-38 — Den lamps dead, toggles unwired** (S1, Den): the hub's lighting
   is visibly broken (`den_wall_light_area.gd:60-133`, GH #456).
10. **BC-116 — per-scene lighting +28%…+87% overbright/cooler** (S2):
    every interior reads wrong (`weather_profile.gd:250-1431`).
11. **BC-30 — no navmesh: AI corner-presses and wall-penetrates** (S2, AI):
    `nav_steering.gd:234`, `e2e.log:2779`.
12. **BC-29 + BC-96 — civilians don't react; hearing fail-open through walls** (S2, AI):
    stealth's core feedback loop missing (`civilian_npc.gd:692-708`,
    `hearing_occlusion.gd:77-82`).
13. **BC-72 — invented guard counts/placement + phantom 4 guards** (S1, AI):
    mission difficulty is authored-by-nobody (`guard_placement.gd:18-21`,
    `mission_controller.gd:5206-5233`).
14. **BC-70 — invented 5-slot loadout, wrong default tool** (S2, HUD/menu):
    GH #454; `wardrobe_ui.gd:258`.
15. **BC-06 + BC-07 — blank objectives and literal `{Item}` briefings** (S2):
    quest text visibly broken (`parse_quests.py:1364-1613,103-111`).
16. **BC-03 + BC-04 — dead turret/detectors and dark foyer beams** (S2/S3):
    security gameplay silently absent (`e2e.log:2768`; GH #415).
17. **BC-56 + BC-57 — audio timing/muting wrong, VO mostly unwired** (S3, audio):
    GH #282; 338/645 VO lines never play (`FIDELITY_GAPS.md:823`).
18. **BC-42 — zipwire strands the player mid-air** (S2, mission): GH #254.
19. **BC-15 + BC-101 — effects are billboards; 205/213 montages never play**
    (S3, world): combat/stealth animation language absent (GH #277/#279).
20. **BC-13 — doors/gates don't animate on authored timelines** (S3):
    bookcase/sliding/secret passages flip state without motion
    (`FIDELITY_GAPS.md:108-114`).

Just outside: BC-55 perf (~39 FPS Guildhall), BC-35 missing key inventory,
BC-94 secondary door pivots never swing, BC-47 unwired toasts.

## Bug classes with NO detection today (why gates are green)

1. **Real-renderer appearance.** Gates run headless (Dummy renderer).
   Retired/manual-only: `probe_candle_capture.gd` (hangs headless),
   `probe_weather.gd` (rain occlusion/fog), `probe_xray.gd`,
   `probe_scene_variants.gd` + `probe_scene_variant_apply.gd`,
   `probe_t08_level.gd`, `test_t08_materials.gd`, `test_w5b_materials.gd`,
   `test_w6l_searchlight.gd`, `test_light_once.gd` — `retired_tests.txt:30-32,42,49-51,57`.
   HL-1 shader graphs were never decompiled, so there is no oracle for
   ward/veil/vine/alarm/smoke/glass/lens-rain pixels at all (BC-119).
2. **Full-map structural truth.** Only subsets are gated
   (`probe_perf_census.gd` full-Guildhall census retired, subset consumed
   by `probe_mirror_split`); the one acknowledged uncovered assertion in
   the whole tree: `test_w7e_endgame.gd` retired because its
   **all-25-authored-escape-markers** assertion is NOT covered elsewhere
   (`retired_tests.txt:54`, OPEN_ISSUES item 13). Explains BC-21/BC-107.
3. **Real-map end-to-end traversals.** `probe_personal_quest.gd`,
   `probe_personal_quest_subset.gd`, `test_personal_quest_spawner.gd`
   (placement policy), `probe_ftue.gd` (FTUE collider budget) all retired
   (`retired_tests.txt:24,26,27,45`). Suites 86–88 cover logic, not the
   real-map walk. Explains BC-41/BC-100.
4. **Hearing/acoustics on the real map.** `test_hearing_ranges.gd`,
   `test_w7h_surface_hearing.gd` retired (`retired_tests.txt:39,55`);
   the surviving phonograph probe bypasses bus/emitters (BC-73). No test
   drives a civilian reacting to breakage — BC-29 is structurally invisible.
5. **Actual audio output.** `test_audio_lifecycle/mix/occlusion/wwise.gd`
   retired into the single `test_audio_control` suite 121
   (`retired_tests.txt:34-37`). No listener oracle exists for mix,
   occlusion, voice-stealing audibility, or the 2,248 unnamed bank events.
6. **Input feel and timing windows.** `test_input.gd` retired to a
   binding-table assertion (`retired_tests.txt:41`); coyote/buffer/dash/
   shift-tap windows are unpinned or pinned to wrong behaviour (BC-33/BC-111).
   No footage oracle for dash/crank/scramble/mantle timing (BC-71/BC-91/BC-98/BC-99).
7. **Payout authority on quit/disconnect/co-op.** KF104 legs are code-only;
   runtime legs UNVERIFIED in every cycle audit; no ally-revive producer
   exists to test (BC-24). The port's own sources conflict (settle-as-capture
   vs banks-zero) and no gate can adjudicate without a live run.
8. **Performance/thermal.** All perf suites retired to manual GPU runs
   (`perf_matrix.gd`, `perf_matrix_runner.gd`, `test_perf_profile.gd`,
   `test_perf_structural.gd` — `retired_tests.txt:21-22,43-44,57`); the
   ~39 FPS figure carries a severe-thermal caveat, so even the manual
   number has no trustworthy oracle (BC-55).
9. **Live Steam reference for the current mission.** Cleanout Heist capture
   is the wrong mission; 18/30 REF4 moments unverifiable (BC-108). No
   pixel oracle can be built until a correct capture exists.
10. **Shipped-string completeness.** `string_audit.routed` dropped
    373→347 with cause unexplained and the floor was simply re-pinned at
    the measured value (BC-133); 94 strings bypass localization by design
    of the audit's pass condition (BC-126).
11. **Gate-evidence integrity itself.** Parallel tasks unbound by the
    ratchet, verdicts stdout-only, errscan ceilings raised to absorb leaks,
    vacuous tests passing under both branches, orphan tests failing only
    in snapshot (BC-59…BC-63, BC-130/BC-134). The green checkmarks do not
    currently prove what their names claim.
12. **Door/timeline animation timing.** TimelineComponents are
    recorded-only gaps (BC-13); no capture compares 0.5 s/2.0 s/5.0 s
    authored timelines against playback.
13. **Authored guard/spawn placement on Contract 02.** Live capture still
    pending; counts 4/6/8 are measured-once port decisions (BC-72) and
    spawner e2e was never wired (BC-53).
14. **Hardware/editor paths.** Touch input, visible-editor and `make run`
    legs are repeatedly recorded “not verified” (FIDELITY_GAPS `:126,287,299,2004`).
15. **Review-scene truth.** `test_review_core_bake.gd` /
    `test_review_visibility.gd` retired; `scenes/review` excluded from
    export and never gated (`retired_tests.txt:46-47`) — so ~600×600-class
    visual regressions have no standing capture even where one exists.

Retired-suite inventory (38): perf (5) — `perf_matrix.gd`,
`perf_matrix_runner.gd`, `test_perf_profile.gd`, `test_perf_structural.gd`,
`probe_candle_capture.gd`; historical (33) — door-aperture, FTUE-budget,
full-Guildhall census, personal-quest ×3, scene-variants ×2, T08 ×2,
weather, xray, anim-gates, audio ×4, content-overrides, hearing-ranges,
HUD-gem-compass, input, light-once, review ×2, T05-UI, W5B-materials,
searchlight, briefing, catalog/ledger, endgame-clock, surface-hearing,
UI-acceptance, RE-runtime-legs. Full lines: `build/qa/retired_tests.txt:21-58`.
Statically confirmed not gated: `gate_manifest.py:254-265` fails on
reachable retired entries and on unlisted orphans; no retired basename is
referenced by `run_final_gates.sh`, `run_gates_parallel.sh`, or `Makefile`
(except the manual `run_perf_matrix.sh:473` wrapper).

## Caveats

- Log-signature counts are from the Dec-10 `final-parallel/` run plus a
  Dec-11 partial rerun still in flight at scan time (BC-62/BC-63 may be
  snapshot artefacts; rerun on settled HEAD before filing).
- The 8,494-line albedo surge (BC-01) is instrumentation landing between
  the Dec-9 and Dec-10 runs, **not** an 8,494-line regression.
- BC-24 carries a live source conflict (settle-as-capture decision vs
  banks-zero finding); BC-112 carries GH #450 vs the AGENTS settled sky
  contract. Both need a runtime adjudication this lane did not run.
- ~200 untouched cycle-2 tickets (devices/gameplay/wwise/audio producers)
  were marked UNVERIFIED—RE-CHECK NEEDED by cycle-3 and are not itemised
  here; the true census is therefore a floor, not a ceiling.
- 38 QUESTIONABLE `PORT_DECISION_INVENTORY` rows remain an unexpanded
  bucket in CYCLE_1_STATE and are counted inside BC rows only where a
  symptom was recorded.
