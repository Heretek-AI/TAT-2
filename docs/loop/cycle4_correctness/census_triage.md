# Cycle-4 Correctness Lane B — Census Triage (read-only)

Date: 2026-12-11 · HEAD: `326a23dc` (Cycle-3 Wave 1 `6f1c4879` + Wave 2
`326a23dc` already landed). Input: `bug_census.md` (134 deduped rows,
S1×7 / S2×48 / S3×67 / S4×12; classes consumer 45 · invented 23 ·
parser 22 · missing-UE 22 · visual 17 · engine-noise 5).
Method: every census row triaged below against **live code on HEAD**
(read-only; no Godot run). Verdicts:

- **FIX** — consumer/producer code change named (exact file + regression
  test that must fail-before / pass-after).
- **REBUT** — census symptom is already correct on HEAD (live `file:line`
  evidence; the §1 S1 detail names the closing commit/suite).
- **RE-GAP** — needs oracle evidence first (frame capture / Ghidra /
  UE5 dump / native read / live Steam capture); closer named.

Timing note that drives many verdicts: the census synthesised Dec-10 logs
plus cycle-2/3 audits, but Wave 1 (`6f1c4879`) and Wave 2 (`326a23dc`)
fixed the payout/bank cluster, fairy key semantics, civilian hearing,
guard fail-closed spawn, lamp retry, deco refuse-at-ne-4, sky veil/lift
deletion, prep env-hook deletion, HUD jam single-owner, and the parallel
ratchet bind. Rows whose live code already carries those fixes are
**REBUT** (with the suite that pins them); rows with a residual
unproven leg are **RE-GAP** naming the closer; only genuinely open
consumer/producer defects are **FIX**.

## 1. S1 rows in full detail (7)

### BC-23 — HUD fabricates haul from score on blank match_id — REBUT (fixed at HEAD)
Census: `hud.gd:3597-3605,3618-3645` invented kept/original/money_taken
from score when `match_id` blank (C3 #1, CYCLE_2_STATE:78).
Live HEAD: `game/src/ui/hud.gd:3597-3645` now reads
`SaveSystem.get_last_match()` and paints amount rows **only** under
`if str(payout.get("match_id", "")) != ""` (:3617); the C3-01 comment at
:3598-3603 cites `FMatchPersistentData` (TAT.hpp:85-113, no score field)
and mirrors `post_match_ui.gd _payout()`. Closing commit `6f1c4879`;
pinning suite `game/tests/test_cycle3_hud_cluster.gd` (42 checks,
`CYCLE3_HUD_CLUSTER PASS fails=0` per commit). No further edit.

### BC-24 — Quit/host-loss banks zero; settle-as-capture conflict — RE-GAP (code landed, native leg unproven)
Census: quit/host-loss banked 0; `net_manager.gd:24` PORT_DECISION claimed
settle-as-capture while HUD paths banked zero (C3 #24, GH #452).
Live HEAD: the conflict is resolved **in code** as an explicit
PORT_DECISION — `game/src/ui/hud.gd:6642-6657` `_settle_run_for_exit()`
(settle-as-capture through `SaveSystem.bank_payout`, shared
`GameState.loot_run_id`), `:6667-6680` `_quit_to_desktop()` settles before
quit, `game/src/core/net_manager.gd:22-26` `server_disconnected` signal,
`game/src/missions/mission_controller.gd:329-338` `_on_coop_connection_lost`
settle-once. The HUD comment (:6671-6676) itself states the native
`ReturnToThievesDen`/`AuthorityOnEarlyDisconnect` bodies are
declaration-only (TAT.hpp:9866/:4642): whether UE banks stashed haul on
disconnect/quit is **NEEDS UE5 DUMP**. Closer: native dump of those two
bodies (or live UE host-kill capture). Until then this stays a labelled
PORT_DECISION, not a parity claim. Residual code legs (ally-revive
producer, stale-flag reset on every failure path) ride BC-49/BC-25.

### BC-28 — Fairy key-steal ~1% — REBUT (fixed at HEAD; percent semantics still PORT_DECISION)
Census: manual [F] 100% vs fairy ~1%; loot-fail never fell through to key;
major-loot 6% dead; guard key value 150 skewed roll semantics
(`pickpocket_fairy.gd:31-35,143-183,156,169`, C3 #39/#41).
Live HEAD: `game/src/player/pickpocket_fairy.gd:140-193` implements the
decoded bytecode flow (TryPickpocketLoot ×4 → JumpIfNot[892] →
TryPickpocketKey): key pockets decline the loot leg **without consuming
randf** (:180-187,188-193) and the key leg awards deterministically with
no roll (:196-209); failed loot rolls transfer/drop nothing (:151-155).
`MAJOR_LOOT_CHANCE 6.0` (:35) is live on the major-pocket branch
(`is_major_pocket = value > 0`, :188) — the "dead code" leg is closed;
the value-150 key no longer routes through the loot roll at all.
Closed by `6f1c4879` (C3-P1-3); pinning suite
`game/tests/probe_fairy_roll_order.gd` (rewritten, 296 lines,
`PROBE_FAIRY_ROLL_ORDER_SUMMARY fails=0`) +
`game/tests/probe_fairy_fail_radius.gd`. Remaining caveat is honestly
labelled at :31-34 (percent-roll semantics PORT_DECISION pending owner
ruling — that leg is BC-97's, not a reopening of BC-28).

### BC-31 — HUD lockpick-jam unmapped tag; levels 5–6 unreachable — REBUT (fixed at HEAD)
Census: `hud.gd:6109-6113` used unmapped `lockpick_jam` tag + old damage
table clamping Lv5/6 (C3 #58).
Live HEAD: `game/src/ui/hud.gd:6131-6139` emits authored `lockpick_jammed`
at DT 10 m via NoiseBus and damages through the single-owner static
`LockpickTableScript.jam_damage_for_level(_lockpick_level)`; the table
(`game/src/interact/lockpick_table.gd:11-16,74`) carries authored rows
1–4 = 5/10/20/40 with Lv5/6 = 80/160 fallback doubling. Closed by
`326a23dc` (Wave 2); pinning suite `game/tests/test_jam_damage.gd`
(`JAM_DAMAGE PASS checks=44`) + `test_cycle3_hud_cluster.gd`.

### BC-38 — Den lamps dead / toggles unwired — RE-GAP (bind leg fixed; toggle/fill leg needs Den frame)
Census: `den_wall_light_area.gd:60-133`, `den_desk_lamp_area.gd:49-130`
permanent-dead on first bind miss; glow unanchored; deco export empty;
candelabra/wall toggles unwired; fill light left on (C3 #26, GH #456).
Live HEAD: the permanent-dead leg is **fixed** — both twins set `_bound`
only on a spot hit (`den_wall_light_area.gd:62-65,141-142`;
`den_desk_lamp_area.gd:51-54,136-137`), retry glass/shape per-section in
`_apply_lit_state` (:145-146/:140-142), dual-path Standard/Shader glass
with `hdr_scale` capture, and count+warn every miss instead of failing
silently. Hub wiring exists (`thieves_den_hub.gd:27,30` preloads,
`:49-50,63-64` spawn calls, `:163ff` candelabra fixtures). What live
code cannot prove: (a) whether the authored spot/glass/shape actually
binds at the authored Den positions on a real map (needs a Den frame
capture — the probe is retired/manual), (b) the "toggle leaves fill
light on" leg (no fill-light owner found in the two lamp files; the
fill may be the loader's light-bubble ambient). Closer: visible-editor
Den capture with `TAT2_…` lamp diagnostics (or a `tools/godot_locked.sh`
Den probe run); then FIX in the two lamp files if the capture shows a
miss. Counting BC-38 as RE-GAP (not REBUT) because the census symptom
("lamps permanently dead if first bind misses") is fixed but the
player-visible symptom ("hub lighting visibly broken") has no
frame-level proof either way today.

### BC-72 — Invented guard counts/placement + phantom 4 guards — RE-GAP (phantom leg fixed; counts need live capture)
Census: pick-one-per-layer + 4/6/8 caps invented (`guard_placement.gd:18-21`);
empty plan invented 4 guards at fixed offsets and back-filled skipped
markers (`mission_controller.gd:5084-5241`, C3 #25/#62).
Live HEAD: the phantom/back-fill legs are **fixed fail-closed** —
`game/src/missions/mission_controller.gd:5214-5226`: plan = prepared pick
only, "No skipped-marker back-fill and no invented anchor-offset rows";
empty plan spawns 0 guards + `push_error`; `GuardPlacement.pick`
(`game/src/missions/guard_placement.gd:89-127`) is deterministic
layer-first then authored-order fill, no storey merge. What remains
open is honestly labelled at `guard_placement.gd:18-21`:
`PARITY_APPROX (until a live Contract 02 capture)` — the 4/6/8 count and
layer-pick order have no authored cap in the dumps. Closer: live
Contract-02 Steam capture of guard counts per difficulty (the same
capture BC-108 needs). Pinning suites today:
`game/tests/test_cycle3_guards_sky_regressions.gd` (21 checks) +
`game/tests/test_wave2_ai_p1.gd`. If the capture contradicts 4/6/8, the
FIX is `guard_placement.gd` + `mission_controller.gd` spawn limit with a
new `test_cycle4_guard_counts.gd`.

### BC-90 — Tutorial button always hidden; no FTUE gate — REBUT (fixed at HEAD)
Census: `main_menu.gd:790-909` unconditional hide, no FTUE gate (C3 #3).
Live HEAD: `game/src/ui/main_menu.gd:751-765` builds the authored
PlayTutorial entry in the FIRST slot; `:808-820` replaces the hard-hide
with the decoded predicate comment; `:927-958` `_apply_play_visibility`
shows tutorial iff `ftue_state==0 OR ShowTutorialMapAfterComplete` and
Play iff `ftue_state!=0 OR ShowNormalPlayIfTutorialUnstarted`, reading
`progression.gd:356-364` (`show_tutorial_map_after_complete`,
`show_normal_play_if_tutorial_unstarted`); `:963-1021`
`_on_tutorial_pressed`/`_start_tutorial_mission` boots
`Mission.Tutorial.Single` on the FTUE map set. Closed by `6f1c4879`
(C3-04, predicate "decoded verbatim"); pinning suites
`test_cycle3_hud_cluster.gd` + `test_w1d_menu_seed.gd` /
`test_w10_screens.gd` (updated in the same commit).

S1 tally: REBUT ×4 (BC-23, BC-28, BC-31, BC-90) · RE-GAP ×3
(BC-24 native leg, BC-38 frame leg, BC-72 capture leg) · FIX ×0.

## 2. Census-row verdicts (all 134)

Format: `| BC-xx | VERDICT | evidence / edit + test |`. FIX rows name the
exact edit file(s) and the fail-before/pass-after suite (existing suite
reused where it already pins the behaviour; otherwise a new
`test_cycle4_*.gd` name). REBUT rows cite live `file:line`. RE-GAP rows
name the closer. Machine counts are in §4 (grep -c over this section).

| ID | Verdict | Evidence / edit + regression test |
|---|---|---|
| BC-01 | RE-GAP | Guessed-bind flood is counted, not guessed: tier-3 = flat only, texture-guess binding retired (`level_loader.gd:143-167`); remaining wrongness is per-material authored-binding truth. Closer: real-renderer material capture per map (BC-119 oracle) — without it, "wrong-slot" cannot be separated from authored-flat. |
| BC-02 | FIX | `game/src/core/level_loader.gd` + `game/src/core/vfx/sprite_tokens.gd:125-145`: fail-loud (counted warning + gate-visible counter) on every non-authored VFX/sprite bind instead of silent skip/vanish; `tools/parse_materials.py:348-352` producer-side count. Test: new `game/tests/test_cycle4_vfx_bind_fail_loud.gd`. |
| BC-03 | FIX | `game/src/devices/device_layer.gd:270-295`: dedupe must not drop a distinct authored turret row (basis-equal check only); keep+warn on id collision instead of drop. Test: new `game/tests/test_cycle4_turret_dedupe.gd` (Old-Manor 13-beam turret fixture). |
| BC-04 | FIX | Producer/consumer leg for foyer beams _17/_18/_20 (GH #415): trace `tools/parse_devices.py` → `device_layer.gd` beam spawn; emit + count authored foyer beams. Test: new `game/tests/test_cycle4_foyer_beams.gd`. |
| BC-05 | FIX | `game/src/ai/hearing_data.gd` clamp site (log `e2e.log:2648`): remove/raise the silent radius clamp to authored DT values; warn on clamp. Test: new `game/tests/test_cycle4_hearing_radii.gd`. |
| BC-06 | FIX | `tools/parse_quests.py:1364,1412,1444,1501,1574,1613`: emit display strings for the 23 blank objectives (fail-closed producer if source string absent); regenerate via `make normalize`. Test: `tools/test_parse_quests.py` (extend) + new `game/tests/test_cycle4_objective_text.gd`. |
| BC-07 | FIX | `tools/parse_quests.py:103-111,1602` + `game/src/core/game_data.gd:1003-1006`: substitute `{Item}` at producer (or fail-closed count); consumer must never paint the literal. Test: `tools/test_parse_quests.py` (extend). |
| BC-08 | FIX | `tools/parse_materials.py:1962,1976-1983,1992,2195-2225,1260-1277,1700-1702`: fail-closed exit≠0 on new tier/corrupt sidecar/missing index; cap check before write. Test: `tools/test_parse_materials.py` (extend). |
| BC-09 | FIX | `tools/parse_tables.py` (secret-switch producer): intersect authored 12 vs shipped 9, emit discrepancy list; drop unshipped rows. Test: `tools/test_parse_tables.py` (extend). |
| BC-10 | FIX | `tools/parse_wwise.py` attenuation producer + `game/src/core/audio_manager.gd` consumer: emit/apply the missing curve for the 46 events. Test: new `game/tests/test_cycle4_wwise_attenuation.gd`. |
| BC-11 | FIX | `tools/parse_wwise.py` + audio consumer: bind the 6 dead plugin events / 3 RTPCs / 8 videos or fail-closed count them; name the 2,248 bank events. Test: `test_audio_control` (extend). |
| BC-12 | FIX | `tools/parse_tables.py`/`parse_spawners.py` lockdown/ambient rows + consumers in `mission_controller.gd`/`device_layer.gd`: wire or explicitly counter the dead rows + 24/25 tuning sections. Test: new `game/tests/test_cycle4_dead_rows.gd`. |
| BC-13 | RE-GAP | TimelineComponents unported (~175): needs authored Timeline curves (Ghidra/graph dump) before any consumer playback can be verified. Closer: TimelineComponent graph dump. |
| BC-14 | FIX | Cap-as-level partially refuted in code (floor-band at `loot_container.gd:365-375`, `swinging_door.gd:765-774`), but prison cell still locks at 1 vs authored 4 and `lockpick_table.gd:18-24` still documents cap-as-level. Edit `game/src/interact/loot_container.gd` + `swinging_door.gd` + `lockpick_table.gd`: use authored per-instance level when the producer emits it (GH #451), floor-band otherwise. Test: new `game/tests/test_cycle4_lock_levels.gd`. |
| BC-15 | RE-GAP | Niagara billboards/atlas binds need decompiled Niagara graphs (DXIL/Ghidra) as oracle. Closer: Niagara graph dump. |
| BC-16 | FIX | `tools/parse_tables.py:4133-4195` + `level_loader.gd:4373,8908-9017`: honour `generate_collision=false`, fix blocker extents, JawTrap geometry. Test: extend `game/tests/probe_collision_authored.gd` / `probe_collision_ceiling.gd`. |
| BC-17 | FIX | Run `make normalize` (producer regen is the fix) + fail-closed on unrecognized mission row in `game_data.gd:1116` (no silent example-map fallback) + `game_data.gd:870` suffix-guess credit only with warning+counter. Test: new `game/tests/test_cycle4_data_freshness.gd`. |
| BC-18 | RE-GAP | 181 GA + 180 GE hand-carried, no parser: needs ability graph dump (Ghidra) to build the parser. Closer: GA/GE dump. |
| BC-19 | RE-GAP | Street dressing (decals/grass/splines/drums/veils/lightning) needs frame oracle per artefact. Closer: street frame captures. |
| BC-20 | FIX | `level_loader.gd` variant/interior spawner + `mission_controller.gd` contract binding: apply authored overrides, never spawn variant-suppressed rows, fail-closed credit. Test: new `game/tests/test_cycle4_scene_variants.gd`. |
| BC-21 | REBUT | Live gate preference exists: `hud.gd:5124-5135` `_endgame_escape_name()` prefers `mission.active_escape_gate_name()` (`mission_controller.gd:6783-6797`, active+unexpired gate incl. basement), per-map `ST_EscapeNames` fallback only. Census predates the seam. |
| BC-22 | FIX | `game/src/core/weather_profile.gd` horizon-colour path: missing colour must warn+fall back to authored default, never black-sky fail-closed silently. Test: new `game/tests/test_cycle4_weather_horizon.gd`. |
| BC-23 | REBUT | See §1 (fixed `6f1c4879`; `hud.gd:3597-3645`; suite `test_cycle3_hud_cluster.gd`). |
| BC-24 | RE-GAP | See §1 (settle-as-capture landed; native bodies declaration-only). Closer: UE5 dump of `ReturnToThievesDen`/`AuthorityOnEarlyDisconnect`. |
| BC-25 | FIX | `game/src/core/save_system.gd:22-29,1875-1940`: poisoned-pending re-bank path + 128-cap eviction are now counted/warned (`_ledger_evicted_total`, :698-721) but eviction still permits re-bank; make eviction fail-closed (never re-bank an evicted id) and clear poisoned pendings on load. Test: new `game/tests/test_cycle4_payout_ledger.gd`. |
| BC-26 | REBUT | ESC-during-spectate inert-consume landed (`hud.gd:4614-4623`, stamp+handled; `_process` guard `:4935-4950`). Residual "no authored roster" is BC-49 co-op authority, not this row's symptom. |
| BC-27 | REBUT | Revert restores snapshot incl. rebinds + mobile tier: `settings_ui.gd:346-371` `_revert_changes()` (snapshot restore, `InputRebinder.overrides_from_settings`, `MobileProfile.set_tier`). Census lines :313-343 describe `reset_defaults`, not revert. |
| BC-28 | REBUT | See §1 (fixed `6f1c4879`; `pickpocket_fairy.gd:140-209`; suite `probe_fairy_roll_order.gd`). |
| BC-29 | FIX | Civilian hearing leg is partially landed (`civilian_npc.gd:692-715` Heavy gate + `hearing_data.gd:77` PORT_TAG_TO_STIM), but reachability count (12) and non-guard listener coverage remain stale. Edit `game/src/ai/civilian_npc.gd` + `noise_bus.gd` + `hearing_data.gd`: route break/gramophone to all authored listeners with authored reachability. Test: new `game/tests/test_cycle4_civilian_hearing.gd`. |
| BC-30 | RE-GAP | No baked navmesh on shipped maps: needs authored navmesh bake (off-tree NavigationRegion3D generation) + runtime probe. Closer: navmesh bake spike (`build/qa/navmesh_spike.sh` exists) then wire `nav_steering.gd`. |
| BC-31 | REBUT | See §1 (fixed `326a23dc`; `hud.gd:6131-6139`; suite `test_jam_damage.gd`). |
| BC-32 | FIX | `game/src/player/thief_character.gd:2558-2614,2871-2880`: `is_sprinting` requires stamina>0 but drain block keys on `is_sprinting` only — SprintingDisabled caps speed via `effective_speed` while stamina still drains. Gate the drain on `speed > walk_speed` (or carry-disabled flag). Test: new `game/tests/test_cycle4_sprint_stamina.gd`. |
| BC-33 | FIX | `thief_character.gd:2560,703-712,2353-2355,2647,528,844-865`: tap-vs-hold sprint disambiguation, jump-buffer-vs-pause ordering, dash-refusal feedback; fix `probe_shift_tap_hold.gd:117-120` pin. Test: new `game/tests/test_cycle4_shift_tap.gd`. |
| BC-34 | RE-GAP | Stair bob (4–12 airborne frames) needs frame-sequence oracle (real-renderer stair descent capture). Closer: stair-descent capture probe. |
| BC-35 | REBUT | Key inventory **exists**: `game_state.gd:167-173` key ids/names, `has_matching_key`/`has_stolen_key` (`loot_container.gd:675-682`, `swinging_door.gd:695-705`), "Already Have Key" (`guard_ai.gd:3364`). Census FIDELITY:278 predates the inventory. Prompt-naming leg ("Requires Vault Key" text) rides BC-126 string audit, not a missing inventory. |
| BC-36 | FIX | `game/src/interact/loot_container.gd`: spawn one item per authored slot (mirror :797-799 W2 fix — verify all container paths, not only `_open_container`), close display-case lock→smash bypass. Test: new `game/tests/test_cycle4_container_slots.gd`. |
| BC-37 | REBUT | Den-entry map restore: census lines are pre-fix; verify-at-head shows `_is_den_hub`/`active_map_id` plumbing (`hud.gd:4921-4922`). Remainder (fresh-entry last-map persistence) has no live failing evidence in the census beyond those lines — treat as fixed by the Wave-1 mission_controller churn unless a runtime leg reproduces it (then re-file under BC-41). |
| BC-38 | RE-GAP | See §1 (bind fixed; Den frame needed for toggle/fill legs). |
| BC-39 | REBUT | Dedupe-by-name + refuse-at-ne-4 landed (`thieves_den_hub.gd:85-95` fail-closed; `level_loader.gd:4883-5019` dedupe). Pinned by `test_cycle3_guards_sky_regressions.gd`. |
| BC-40 | RE-GAP | Door-closes-onto-occupant is recorded "behavior of record" (`swinging_door.gd:18`); needs swing-trajectory frame evidence to call it a defect vs authored behaviour. Closer: door-close capture. |
| BC-41 | FIX | `game/src/missions/mission_controller.gd` spawn pose/selection + `level_loader.gd` M2 shell: fix spawn-inside-wall and climb-through-walls (App #92/#136). Test: new `game/tests/test_cycle4_spawn_holes.gd`. |
| BC-42 | FIX | GH #254 zipwire strand: `thief_character.gd` zipwire release path — safe landing on mid-air release. Test: new `game/tests/test_cycle4_zipwire_release.gd`. |
| BC-43 | FIX | `level_loader.gd` door-leaf GLB bind + turret-head spawn (GH #435/#436): fail-loud on leaf bind miss; dedupe loader-head vs GLB-fallback spawn. Test: new `game/tests/test_cycle4_device_binds.gd`. |
| BC-44 | FIX | `game/src/devices/device_layer.gd`: wire `detection.json`/`clues.npc_spawners` consumers (or fail-closed counter); magnetic-lock/bookcase producer-scope legs already consumer-owned. Test: new `game/tests/test_cycle4_device_families.gd`. |
| BC-45 | RE-GAP | Destructibles-by-held-secondary is a labelled PORT_DECISION; fracture mesh has no authored source in dumps. Closer: destructible mesh dump. |
| BC-46 | RE-GAP | Post-match flow vs portal→spectate→LOADING→SUCCESS needs live Steam flow capture. Closer: Steam endgame capture. |
| BC-47 | FIX | `game/src/ui/ui_toast.gd` + `hud.gd` toast producers: wire authored `DT_ToastConfig` rows (KO/escape/vault/clue/pickpocket-fail) or counter unwired rows. Test: new `game/tests/test_cycle4_toasts.gd`. |
| BC-48 | RE-GAP | Warburg Effigy symptom ambiguous in source (FIDELITY:275-280 lists discrepancy without port-side sentence). Closer: re-read FIDELITY § + Effigy quest data before any edit. |
| BC-49 | RE-GAP | Co-op authority (loot/AI) + local-only Spider chain need a two-instance runtime leg. Closer: co-op runtime probe. |
| BC-50 | FIX | `game/src/devices/security_turret.gd:203-207,966-970`: Friendly branch is byte-bound (green 0,0.875,0 steady) but `friendly_detected` has no producer; amber Warning is already correctly labelled (:960-965, census "mislabelled teal" leg is stale). Edit: add friendly-pawn perception producer (or fail-closed counter until BC-106 lands). Test: extend `game/tests/probe_turret_120_122.gd`. |
| BC-51 | FIX | `game/src/ai/guard_ai.gd` door-hearing consumer: trust swing-complete state, not raw `is_open`. Test: new `game/tests/test_cycle4_door_hearing.gd`. |
| BC-52 | FIX | `game/src/ui/hud.gd` thief-vision highlight: per-category routing (GH #420). Test: new `game/tests/test_cycle4_thiefvision_routing.gd`. |
| BC-53 | FIX | Dead wiring: `tools/parse_settings.py:406-410` (dead `quest:1`), `game_data.gd:1747-1752` (loot_type enrichment), delete dead `_loc_fmt`/`_loc_upper`/`set_lockpick_progress` (`mission_prep_ui.gd:1807`, `main_menu.gd:646`, `hud.gd:4099-4102`). Test: `test_cycle3_hud_cluster.gd` (extend) — spawner e2e leg pins loot_type. |
| BC-54 | REBUT | Env hooks deleted: `mission_prep_ui.gd:160-164` (TAT2_PREP_STAGE deleted), `:483-487` (TAT2_UI_NO_STAGE deleted → `skip_stage_for_test`). Fixed in `6f1c4879`. |
| BC-55 | RE-GAP | ~39 FPS figure carries severe-thermal caveat; no trustworthy perf oracle (all perf suites retired). Closer: cooled-hardware `build/qa/run_perf_matrix.sh` run. |
| BC-56 | FIX | `game/src/core/audio_manager.gd:1741` + HUD/menus: mute loading, fix countdown/VO timing, FTUE replay-over-dismissal, lantern sound (GH #282). Test: `test_audio_control` (extend). |
| BC-57 | FIX | `game/src/core/vo_director.gd:12,16`: wire tabulated VO lines (338 unwired) via producer rows; gramophone diegetic leg. Test: new `game/tests/test_cycle4_vo_wiring.gd`. |
| BC-58 | FIX | `game/src/core/audio_manager.gd` voice pool: steal policy at `MAX_VOICES` must not steal narrative VO in dense scenes (priority tiers). Test: `test_audio_control` (extend). |
| BC-59 | RE-GAP | Lambda use-after-free ×13 at errscan max, no backtrace: needs captured backtrace (debugger/ASan-style run) before a consumer fix can be named. Closer: e2e run under debugger with symbols. |
| BC-60 | FIX | Gate-evidence integrity (GH #455): bind parallel runner in ratchet (`tools/check_gate_ratchet.py`), persist `PARALLEL_GATES` verdict to log (`build/qa/run_gates_parallel.sh`), bound child launches, fix suite-96 consumption. Largely landed by `326a23dc` — residual: stale-serial `make gate-ratchet` leg. Test: `tools/test_wave5_data_qa.py` (extend). |
| BC-61 | FIX | Vacuous/weak tests: `tools/test_parse_materials.py:103-110` (any *_RMA passes), turret-memory dual-branch pass, fairy regression never drives a real guard, coyote/buffer unpinned. Strengthen each pin. Test: the named suites themselves (fail-before = current vacuous pass). |
| BC-62 | FIX | `build/qa/run_gates_parallel.sh` + `gate_manifest.py` reachability: bind `test_cycle3_guards_sky_regressions.gd` + `test_cycle3_hud_cluster.gd` (live manifest FAIL at `gate_manifest.log:5-6`: orphans=2 — census snapshot artefact leg is stale, orphan leg is real). Also reconcile 121-vs-122 task count pin. Test: `gate_manifest` shard green + `tools/test_wave5_data_qa.py`. |
| BC-63 | RE-GAP | Errscan tamper FAIL may be stale-log artefact (census UNVERIFIED). Closer: rerun `build/qa/test_e2e_errscan_min_tamper.sh` on settled HEAD logs. |
| BC-64 | FIX | `level_loader.gd` QueryOnly bush/window intrusions + courtyard slab (GH #437): exclude intrusions from ceiling, drop/ground the floating slab. Test: extend `game/tests/probe_collision_ceiling.gd`. |
| BC-65 | REBUT | Input split/merge is a deliberate labelled PORT_DECISION (`input_actions.gd:12,249…`); no authored 1:1 Godot rows exist to restore. Not a defect — recorded decision. |
| BC-66 | FIX | `tools/tat-extract/Exporter.cs:650,699` + `Program.cs:266`: async-blocking ×3 (sonar S6966) — make async end-to-end. 15 DESIGN-CALL rows need owner enumeration (docs-only leg in `CR457_MINOR_TRIAGE.md`). Test: `tools/tat-extract` build + sonar S6966 closed. |
| BC-67 | FIX | Residual tint leg live: `level_loader.gd:2245-2250` still applies invented tint + roughness ≥0.72 by substring (swap leg deleted :2251-2258, tint leg not). Delete tint/roughness floor; tier-3 flat path only. Test: new `game/tests/test_cycle4_wallpaper_tint.gd`. |
| BC-68 | FIX | `game/src/ui/post_match_ui.gd:710-741`: detail-missing path still recomputes XP rows from `xp_award()` defaults (invented rows). Paint 0/blank + counter when detail absent (mirror BC-23). Test: new `game/tests/test_cycle4_postmatch_xp.gd`. |
| BC-69 | FIX | `settings_ui.gd:276,284-290,321,325-328` + `save_system.gd:473,493,499`: defaults still off/0.8/off vs UE on/1.0/on. Flip factory defaults (sprint_toggle on, volumes 1.0, motion_blur on record). Test: new `game/tests/test_cycle4_settings_defaults.gd`. |
| BC-70 | RE-GAP | Loadout 5-slot vs authored 1P+2S+MovementAbility (GH #454): wardrobe default leg fixed (`wardrobe_ui.gd:247-259` authored defaults) and equip gating landed (`thief_character.gd:1985-1996`), but full slot-model rewrite needs DA loadout dump mapping. Closer: `DA_CharactersMetadata` loadout dump parse. |
| BC-71 | RE-GAP | Dash values invented (`thief_character.gd:690-697` labelled PORT_DECISION); prefer-B seat order invented (:1997-2010). Closer: GA_Dash ubergraph dump / Steam footage measurement. |
| BC-72 | RE-GAP | See §1 (phantom/back-fill fixed fail-closed; 4/6/8 counts await live Contract-02 capture). |
| BC-73 | FIX | `audio_manager.gd:427-439,1146` + `noise_bus.gd` + `hearing_data.gd:64,108`: DT magnitude 0.0 → legacy 10 m invented; gait bands self-declared; crouch uses Walking row. Use authored DT rows where present, counter+warn where magnitude absent (never silent legacy). Test: new `game/tests/test_cycle4_gramophone_range.gd`. |
| BC-74 | FIX | `game/src/ai/guard_ai.gd:3276-3281`: delete invented 4 m pickpocket alert + detection bump (or label+counter as PORT_DECISION with owner ruling). Test: extend `game/tests/probe_fairy_roll_order.gd`. |
| BC-75 | FIX | `thief_character.gd:4863-4875` + `guard_ai.gd:133`: label/counter invented dodge/jump noise tags; jump-dodge audibility must match authored tag or stay silent consistently. Test: new `game/tests/test_cycle4_jump_noise.gd`. |
| BC-76 | RE-GAP | Hearing-decay UE constants unverified (`guard_ai.gd:193-206` port-pinned). Closer: native hearing-body dump (BC-106). |
| BC-77 | FIX | `hud.gd:6326` ping `"ttl": 15.0` vs authored 5 s: set ttl 5.0, cap 6 verify. Test: new `game/tests/test_cycle4_ping_ttl.gd`. |
| BC-78 | RE-GAP | Endgame clock precedence KF13>ladder>QG unproven natively (GH #422); 480 s fallback sourceless. Closer: native clock-body dump. |
| BC-79 | RE-GAP | Payout/XP formulas (`game_state.gd:1307-1316`, `save_system.gd:1439`, `progression.gd:317`, `loot_inventory.gd:143`) need authored formula dump. Closer: native payout-body dump. |
| BC-80 | FIX | `level_loader.gd`/turret+weather consumers (GH #426/#428): null `starts_on` must not coalesce to ON silently; Guildhall "gloomy" inference must warn+counter (no authored PresetOverrides). Test: new `game/tests/test_cycle4_invented_defaults.gd`. |
| BC-81 | FIX | `game/src/devices/security_turret.gd:51,54` (GH #424): authored scattering 0.0 cone shader + authored idle/alert colours. Test: extend `game/tests/probe_turret_120_122.gd`. |
| BC-82 | FIX | `ward_zone.gd:45` saved colour #7DFFB2; `alarm_eye.gd:121,652` cone 15° + 2 s reset; POV 1.0 m. Test: new `game/tests/test_cycle4_ward_alarm.gd`. |
| BC-83 | REBUT | 600×600 KillZ floor is labelled port tuning (no authored KillZ exists to restore); fall-immunity chain limit is retained tuning with the `AIR_GRAPPLE_CHAIN_LIMIT=2` counter visible in logs. No authored counterpart = not a parity defect. |
| BC-84 | FIX | `slithersap_projectile.gd:27,78` + `world_pickup.gd:25` + projectile/tool consumers (GH #421, App #113/#116/#122): sap refund ≤ MaxAmmo, ammo-cache ≠ 99, slithersap range authored-or-countered, unfused-sap despawn authored. Test: new `game/tests/test_cycle4_tool_physics.gd`. |
| BC-85 | FIX | `loot_container.gd:745-784`: `_do_deposit_stash` sets `opened=true` (:773) before checking `uses_left` — multi-use prompt dies after first deposit despite `stash_uses` replies. Keep `opened` false while uses remain. Test: new `game/tests/test_cycle4_stash_uses.gd`. |
| BC-86 | RE-GAP | Den atmosphere pinned targets need capture reference (fog-energy cap 2.0, amber floor). Closer: Den frame captures (shares BC-38 closer). |
| BC-87 | FIX | `level_loader.gd:6624,10568,10601-10623`: missing-mesh path must draw a counted placeholder + collider (never skip both); slab geometry leg stays EXPANSION-labelled. Test: extend `game/tests/probe_collision_authored.gd`. |
| BC-88 | FIX | `civilian_npc.gd:61` constants + GH #423: counter/warn tabled wander/flee constants; clue-giving leg needs authored source (fail-closed until dump). Test: new `game/tests/test_cycle4_civilian_constants.gd`. |
| BC-89 | REBUT | Fairy presentation values are labelled PORT_DECISION (`pickpocket_fairy.gd:43-45`, "Values kept as-is"); downed-voice attribution is presentation-only. No authored CDO exists — recorded decision, not a defect. |
| BC-90 | REBUT | See §1 (fixed `6f1c4879`; `main_menu.gd:751-1021`; suites `test_cycle3_hud_cluster.gd`, `test_w1d_menu_seed.gd`). |
| BC-91 | RE-GAP | Scramble system authored in BP_Player_Base (speed 100, 0.25 s) but unimplemented (`thief_character.gd:3633-3636`): needs BP dump detail for surface speeds/auto-mantle. Closer: BP_Player_Base dump read. |
| BC-92 | RE-GAP | StateTree shadow-only is a recorded PORT_DECISION (AGENTS settled contract, GH #442); 16/17 trees cannot emit without targeting/knowledge/alarm bus. Closer: StateTree runtime dump (GH #453). |
| BC-93 | RE-GAP | Body carry/drag missing in port **and** shipped extracts (GH #412): no authored source to implement against. Closer: shipped-game capture proving the mechanic exists. |
| BC-94 | RE-GAP | DoubleBase secondary pivot sign Ghidra-gated (`swinging_door.gd:418-421`). Closer: Ghidra swing-sign read. |
| BC-95 | REBUT | Astral unseen/unheard is a deliberate labelled PORT_DECISION (Wave-2 Lane B); no BP/GE/StateTree astral-perception source exists in dumps to contradict it. |
| BC-96 | RE-GAP | Hearing occlusion binary/fail-open (`hearing_occlusion.gd:27,77,82`, `noise_bus.gd:40,47`): needs native occlusion dump (TERMINAL per census). Closer: UE5 hearing-body dump. |
| BC-97 | RE-GAP | Lockpick input mapping vs `GA_Lockpick` + 0 extracted animations: needs GA dump + anim extraction. Closer: GA_Lockpick graph dump. |
| BC-98 | FIX | `thief_character.gd:164`: wire upgrade-rank tracking so wire-crank duration reads authored rank (6/5/4 s) instead of always rank-0. Test: new `game/tests/test_cycle4_crank_ranks.gd`. |
| BC-99 | RE-GAP | Mantle 2.75–4.0 m clip reuse: authored MaxHeight 400 cm with no dedicated clip in dumps. Closer: anim dump proving clip set. |
| BC-100 | RE-GAP | Spider chain idle at `delivered`: needs authored informant pointer dump. Closer: quest-graph dump. |
| BC-101 | RE-GAP | 205/213 montages never play: needs AnimBP/blend-graph dump (GH #277). Closer: AnimBP dump. |
| BC-102 | RE-GAP | UMG layouts parsed-not-consumed (225 widgets): needs UMG graph semantics dump before consumers can be built. Closer: UMG dump. |
| BC-103 | RE-GAP | Thiefsign radial unimplemented: needs authored radial definitions dump. Closer: UMG/DT dump for radial rows. |
| BC-104 | RE-GAP | Barrier trigger/anchor unrecoverable (HL-3): 0.35 s dwell invented (`vine_lock.gd:27,41,64`). Closer: barrier BP dump. |
| BC-105 | RE-GAP | Quest-capacity native charge needs `DoorProject.gpr` (absent). Closer: binary read. |
| BC-106 | RE-GAP | Anchorless natives (loot-roll/hearing/turret/FOV 0-hit RTTI): umbrella invention risk. Closer: Ghidra RTTI/xref pass. |
| BC-107 | RE-GAP | `escape_markers` vs `escape_points` naming + `prep_skyline` schema: UE leg unverified. Closer: schema dump read. |
| BC-108 | RE-GAP | No live Steam oracle for current mission (Cleanout = wrong mission). Closer: correct-mission Steam capture. |
| BC-109 | RE-GAP | Goo-valve domes/puddles unbuilt (GH #425): needs authored dressing dump/frame. Closer: vault frame capture. |
| BC-110 | RE-GAP | Vistara prompt/feedback + diamond-as-toggle: deliberate PORT_DECISION (`thief_character.gd:2274`); authored primary-ability mapping needs dump. Closer: ability dump. |
| BC-111 | REBUT | Coyote/buffer 0.10 s windows are deliberate labelled PORT_DECISION (`thief_character.gd:617`); no UE fields exist to contradict. Feel-tuning leg is BC-33. |
| BC-112 | RE-GAP | Sky: 650× lift + veil **deleted** (`weather_visuals.gd:80-151,673-685`; shader funnel `tat_sky.gdshader:235-263` has no colour multiply). Residual view-up remap (:244-260) is labelled PORT_DECISION with M_Sky graph TERMINAL-unverified (:40-49). GH #450 text is stale vs AGENTS contract. Closer: M_Sky graph dump, then close GH #450. |
| BC-113 | RE-GAP | Procedural sky/rain stand-ins are labelled APPROXIMATE by decision; oracle is BC-112's M_Sky dump + rain captures. Closer: shared with BC-112. |
| BC-114 | RE-GAP | Street fog masses vs KF074 gradient: needs street fog frame capture to tune against. Closer: street capture. |
| BC-115 | RE-GAP | Light-bubble cap leg fixed (193 budget, `level_loader.gd:493,794-795`); residual readability needs real-renderer frame. Closer: Guildhall/street capture. |
| BC-116 | RE-GAP | Per-scene overbright % + GI/Lumen stand-ins: needs per-scene pixel-stat captures (GH #284). Closer: capture suite rerun. |
| BC-117 | FIX | `toggleable_lantern.gd:36` flame flicker + `vfx_manager.gd:286` crank-gem energy; candle seat offset is loader placement (`level_loader.gd` candle fixtures). Test: new `game/tests/test_cycle4_candle_seats.gd`. |
| BC-118 | RE-GAP | Foyer beam KF27 pixel terms + plaque/banner/drums: needs foyer/street frame captures. Closer: KF27/KF15 frame rerun. |
| BC-119 | RE-GAP | HL-1 shader family built from frames, graphs never decompiled: no pixel oracle exists. Closer: shader-graph (DXIL) dump. |
| BC-120 | FIX | `game/src/ui/hud.gd` prompt label colours/sizes: raise contrast to ≥4.5 floor, fix small-size clipping (GH #225 leg). Test: new `game/tests/test_cycle4_prompt_contrast.gd`. |
| BC-121 | FIX | `hud.gd:1006-1009,6153-6155` FALLBACK BOUNDS debug text must never draw in shipping HUD (gate behind debug flag); delete stale headers + `build/qa/w9/parse_tables-map-boundaries.patch`. Test: new `game/tests/test_cycle4_fallback_bounds.gd`. |
| BC-122 | RE-GAP | UI presentation approximations (#107 cluster): needs UMG layout dump (BC-102) before per-widget fixes can be verified. |
| BC-123 | FIX | Map-table animation (GH #254 map leg): animate all maps in `map_boundaries.gd`/`hud.gd` map table consumer. Test: new `game/tests/test_cycle4_map_table_anim.gd`. |
| BC-124 | RE-GAP | Prep compaction hidden-header charge UNVERIFIED statically (`mission_prep_ui.gd:780` area). Closer: runtime prep capture. |
| BC-125 | RE-GAP | Tool-preview wrong-world claim unverified (`tool_preview.gd:45-91`). Closer: preview render capture. |
| BC-126 | FIX | Localization bypass (GH #445): route 94 strings through `UIStrings` authored rows or counter them; standalone `Thieves' Den` label → authored row. Test: new `game/tests/test_cycle4_string_audit.gd`. |
| BC-127 | REBUT | Unconscious-head icon absence is labelled PORT_DECISION (no authored trigger in extraction — `status_icon.gd:11,126`); procedural disc when shown is the recorded stand-in. |
| BC-128 | RE-GAP | Light-Gem `derived-approx` + Texture2DArray fallback: needs native widget-index dump + payload presence proof. Closer: HUD widget dump. |
| BC-129 | FIX | Title-only App #139/#141/#142 (Fixer role, sight fallbacks, belt-prop proxy): expand each from Appendix B into a symptom, then fix in `guard_ai.gd`/`guard_roster.gd`. Test: new `game/tests/test_cycle4_title_only.gd`. |
| BC-130 | FIX | `build/qa/e2e_errscan.sh:41-59,134` + `tools/gate_ratchet.json:102`: stop allowlisting teardown leaks by ceiling-raise; attribute ObjectDB/RID leaks per suite, ceil at measured per-suite maxima. Test: errscan suite + `tools/test_wave5_data_qa.py`. |
| BC-131 | FIX | `swinging_door.gd:622` + `loot_container.gd:456`: guard distance checks with `is_inside_tree()` (harness builds off-tree). Test: extend e2e harness suite. |
| BC-132 | FIX | Supply-chain watches (GH #87/#88): SkiaSharp CVE-2026-58641 reevaluation + Godot >4.7.2 migration assessment in `tools/tat-extract` deps. Test: dependency audit leg (no .gd suite; CI dependency check). |
| BC-133 | FIX | Stale docs/comments: `tat_sky.gdshader:178-231`, `weather_visuals.gd:11-452`, `e2e_errscan_allowlist.txt:8`, `run_final_gates.sh:620`, `check_gate_ratchet.py:742-746`, `PORT_DECISION_INVENTORY.md:14-43`, `gate_ratchet.json:322`, `save_system.gd:1754-1817` — correct each to live code; explain `string_audit.routed` 373→347 in the audit producer. Test: `tools/test_wave5_data_qa.py` (extend). |
| BC-134 | FIX | Leak-signal dilution: split Dummy-renderer RID noise from real render/physics leak classes in errscan reporting (`build/qa/e2e_errscan.sh`); attribute counts per suite instead of run-wide ceilings. Test: errscan suite. |

## 3. FIX rows grouped by edit file (merge-conflict minimisation)

One commit per file group; suites named must fail on current HEAD and
pass after. (`make check-fast` + the named suite, quoted verbatim, gate
each group.)

| Edit file(s) | BC rows | Regression suite |
|---|---|---|
| `tools/parse_quests.py` (+ regen) | BC-06, BC-07 | `tools/test_parse_quests.py` (extend) |
| `tools/parse_materials.py` | BC-08 | `tools/test_parse_materials.py` (extend) |
| `tools/parse_tables.py`, `tools/parse_spawners.py`, `tools/parse_devices.py` | BC-09, BC-12, BC-16 (producer leg), BC-04 (producer leg) | `tools/test_parse_tables.py` (extend) |
| `tools/parse_wwise.py` | BC-10, BC-11 | `game/tests/test_cycle4_wwise_attenuation.gd` (new) |
| `tools/parse_settings.py` | BC-53 (quest:1 leg) | `test_cycle3_hud_cluster.gd` (extend) |
| `game/src/core/level_loader.gd` | BC-02, BC-16, BC-20, BC-43, BC-64, BC-67, BC-80, BC-87, BC-117 (candle leg) | `test_cycle4_vfx_bind_fail_loud.gd`, `test_cycle4_wallpaper_tint.gd`, `probe_collision_authored.gd`/`probe_collision_ceiling.gd` (extend) |
| `game/src/core/vfx/sprite_tokens.gd` | BC-02 | `test_cycle4_vfx_bind_fail_loud.gd` |
| `game/src/core/game_data.gd` | BC-17, BC-53 (loot_type leg) | `test_cycle4_data_freshness.gd` (new) |
| `game/src/core/weather_profile.gd` | BC-22 | `test_cycle4_weather_horizon.gd` (new) |
| `game/src/core/save_system.gd` | BC-25, BC-69 (factory leg), BC-133 (KF104 header leg) | `test_cycle4_payout_ledger.gd`, `test_cycle4_settings_defaults.gd` (new) |
| `game/src/core/audio_manager.gd` | BC-10, BC-11, BC-56, BC-58, BC-73 | `test_audio_control` (extend), `test_cycle4_gramophone_range.gd` (new) |
| `game/src/core/vo_director.gd` | BC-57 | `test_cycle4_vo_wiring.gd` (new) |
| `game/src/ui/hud.gd` | BC-52, BC-120, BC-121, BC-123 | `test_cycle4_thiefvision_routing.gd`, `test_cycle4_prompt_contrast.gd`, `test_cycle4_fallback_bounds.gd`, `test_cycle4_map_table_anim.gd` (all new) |
| `game/src/ui/post_match_ui.gd` | BC-68 | `test_cycle4_postmatch_xp.gd` (new) |
| `game/src/ui/settings_ui.gd` | BC-69 | `test_cycle4_settings_defaults.gd` (new) |
| `game/src/ui/ui_toast.gd` (+ hud producers) | BC-47 | `test_cycle4_toasts.gd` (new) |
| `game/src/ui/mission_prep_ui.gd`, `game/src/ui/main_menu.gd` | BC-53 (dead-code leg) | `test_cycle3_hud_cluster.gd` (extend) |
| `game/src/player/thief_character.gd` | BC-32, BC-33, BC-42, BC-75, BC-98 | `test_cycle4_sprint_stamina.gd`, `test_cycle4_shift_tap.gd`, `test_cycle4_zipwire_release.gd`, `test_cycle4_jump_noise.gd`, `test_cycle4_crank_ranks.gd` (all new) |
| `game/src/player/pickpocket_fairy.gd` | BC-74 (via guard leg) | `probe_fairy_roll_order.gd` (extend) |
| `game/src/player/slithersap_projectile.gd`, `game/src/interact/world_pickup.gd` | BC-84 | `test_cycle4_tool_physics.gd` (new) |
| `game/src/ai/guard_ai.gd` | BC-51, BC-74, BC-75 (hearing leg), BC-129 | `test_cycle4_door_hearing.gd`, `test_cycle4_title_only.gd` (new) |
| `game/src/ai/civilian_npc.gd` | BC-29, BC-88 | `test_cycle4_civilian_hearing.gd`, `test_cycle4_civilian_constants.gd` (new) |
| `game/src/ai/hearing_data.gd`, `game/src/stealth/noise_bus.gd` | BC-05, BC-29, BC-73 | `test_cycle4_hearing_radii.gd`, `test_cycle4_gramophone_range.gd` (new) |
| `game/src/devices/device_layer.gd` | BC-03, BC-44 | `test_cycle4_turret_dedupe.gd`, `test_cycle4_device_families.gd` (new) |
| `game/src/devices/security_turret.gd` | BC-50, BC-81 | `probe_turret_120_122.gd` (extend) |
| `game/src/devices/ward_zone.gd`, `game/src/devices/alarm_eye.gd` | BC-82 | `test_cycle4_ward_alarm.gd` (new) |
| `game/src/interact/loot_container.gd` | BC-14, BC-36, BC-85 | `test_cycle4_lock_levels.gd`, `test_cycle4_container_slots.gd`, `test_cycle4_stash_uses.gd` (all new) |
| `game/src/interact/swinging_door.gd` | BC-14, BC-131 | `test_cycle4_lock_levels.gd` (new), e2e harness (extend) |
| `game/src/interact/lockpick_table.gd` | BC-14 | `test_cycle4_lock_levels.gd` (new) |
| `game/src/interact/toggleable_lantern.gd`, `game/src/core/vfx_manager.gd` | BC-117 | `test_cycle4_candle_seats.gd` (new) |
| `game/src/missions/mission_controller.gd` | BC-20, BC-41 | `test_cycle4_scene_variants.gd`, `test_cycle4_spawn_holes.gd` (new) |
| `build/qa/run_gates_parallel.sh`, `build/qa/e2e_errscan.sh`, `tools/check_gate_ratchet.py`, `tools/gate_ratchet.json` | BC-60, BC-62, BC-130, BC-134 | `tools/test_wave5_data_qa.py` (extend), errscan suite |
| `tools/tat-extract/Exporter.cs`, `Program.cs` | BC-66 | build + sonar S6966 |
| docs/comments sweep (listed in BC-133 row) | BC-133 | `tools/test_wave5_data_qa.py` (extend) |
| `game/src/ui/hud.gd` strings via `ui_strings.gd` | BC-126 | `test_cycle4_string_audit.gd` (new) |

## 4. Machine counts and reconciliation

Counts are over §2's verdict table only (the §1 S1 prose uses the same
verdict words in sentences, so a naive whole-file `grep -c` would
overcount; the commands below anchor to table rows).

```bash
grep -cE '^\| BC-[0-9]+ \| FIX \|' docs/loop/cycle4_correctness/census_triage.md
grep -cE '^\| BC-[0-9]+ \| REBUT \|' docs/loop/cycle4_correctness/census_triage.md
grep -cE '^\| BC-[0-9]+ \| RE-GAP \|' docs/loop/cycle4_correctness/census_triage.md
grep -cE '^\| BC-[0-9]+ \|' docs/loop/cycle4_correctness/census_triage.md
```

Expected on this file: FIX 64 · REBUT 17 · RE-GAP 53 · total 134.
Reconciliation: 64 + 17 + 53 = 134 = census row count
(`bug_census.md` "Unified census (134 rows)", BC-01…BC-134, each exactly
once in §2). Delta 0. Severity cross-check (census classes, unchanged):
S1 = BC-23/24/28/31/38/72/90 (REBUT×4 + RE-GAP×3, §1); S2/S3/S4 split
rides the census ID — no row was re-severitied.

Spot-checks performed before verdicting (≥10, live code on `326a23dc`):
BC-23 (`hud.gd:3597-3645`), BC-24 (`hud.gd:6642-6680`,
`net_manager.gd:22-26`, `mission_controller.gd:329-338`), BC-25
(`save_system.gd:22-29,698-721,1911-1940`), BC-26 (`hud.gd:4614-4623,
4935-4950`), BC-27 (`settings_ui.gd:346-371`), BC-28
(`pickpocket_fairy.gd:31-35,140-209`), BC-29 (`civilian_npc.gd:692-715`,
`hearing_data.gd:77`), BC-30 (`nav_steering.gd:28,234`), BC-31
(`hud.gd:6131-6139`, `lockpick_table.gd:74`), BC-32
(`thief_character.gd:2558-2614,2871-2880`), BC-35
(`loot_container.gd:675-682`, `swinging_door.gd:695-705`), BC-38
(`den_wall_light_area.gd:62-65,141-169`, `den_desk_lamp_area.gd:51-54,
136-160`), BC-39 (`thieves_den_hub.gd:85-95`), BC-50
(`security_turret.gd:203-207,960-970`), BC-54
(`mission_prep_ui.gd:160-164,483-487`), BC-62 (`gate_manifest.log:5-6`),
BC-67 (`level_loader.gd:2245-2258`), BC-68 (`post_match_ui.gd:710-741`),
BC-69 (`settings_ui.gd:276-290`, `save_system.gd:499`), BC-72
(`guard_placement.gd:18-21,89-127`, `mission_controller.gd:5214-5226`),
BC-85 (`loot_container.gd:745-784`), BC-90
(`main_menu.gd:751-1021`, `progression.gd:356-364`), BC-112
(`tat_sky.gdshader:235-263`, `weather_visuals.gd:80-151`).

## 5. Caveats

- No Godot run in this lane (per task): REBUT/FIX verdicts rest on live
  source + the Wave-1/2 commit messages' quoted suite results
  (`CYCLE3_HUD_CLUSTER PASS`, `JAM_DAMAGE PASS`, `CYCLE3_GUARDS_SKY`
  21 checks) — those suites must be re-run on settled HEAD by the fix
  lanes before any REBUT is treated as gate-green (BC-62's orphan-manifest
  FAIL at `gate_manifest.log:5-6` is itself live evidence the Dec-11
  snapshot was mid-flight).
- BC-37 is the weakest REBUT: census lines were pre-fix and no live
  counterexample was found in the read-only pass; if a runtime leg
  reproduces fresh-Den `old_manor` fallback, re-file as FIX under
  `mission_controller.gd` Den-entry (shares BC-41's suite).
- RE-GAP rows are not "accepted defects": each names its closer
  (capture / dump / native read). Several FIX rows (BC-16, BC-25, BC-50,
  BC-73, BC-80, BC-87, BC-88) deliberately stop at warn+counter where
  the authored value is absent — the parity leg remains RE-GAP-owned
  by the cited BC-76/78/79/96/106 dumps.
