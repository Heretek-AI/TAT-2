# Cycle 3 Phase A — Adversarial verifier: 05_player_gadgets + 06_ai_devices

- **Role/mode:** READ-ONLY adversarial verifier. Sole write = this file. No code edits, no Godot run (runtime pass/fail = **not verified** throughout).
- **HEAD:** `cycle3` @ `9e90991a` (merge of PR #457). Cycle-2 fix commit under attack: `8d7ee66b` ("fix(cycle2): Phase C batch — … fairy roll, hearing DT wire …").
- **Inputs read:** `docs/loop/CYCLE_2_STATE.md`, `docs/loop/cycle_2/audit/INDEX.md` + `05_player_gadgets.md` + `06_ai_devices.md`, `docs/re_validation/cycle2_INDEX.md` + `cycle2_05_player_gadgets.md` + `cycle2_06_ai_devices.md`.
- **Method:** 4 depth-2 leaf readers in parallel (fairy / dash-coyote-shift-sprint / hearing-DT / body-event-F06; leaves spawn nothing) + lead live re-reads and greps at HEAD. Leaves: `ses_d9d5fe0c0ffese1QHa0TyrdcMt` (fairy), `ses_d9d5fe0bfffeTw80EH3Cdlp0t3` (dash/coyote), `ses_d9d5fe0bfffdFej74fXWzGljQl` (hearing), `ses_d9d5fe0bcffecVE1ElAKlCYYcD` (body/F06). Every anchor below spot-re-verified by lead at live `file:line` unless marked leaf-traced.
- **Verdict semantics:** CONFIRMED = Cycle-2 claim holds at HEAD (for defect claims: defect persists). REFUTED = claim false at HEAD (for "fixed" claims: fix absent/wrong; for defect claims: fixed). STALE = claim/comment no longer describes HEAD. Runtime-only semantics → UNVERIFIED—RE-CHECK NEEDED with exact command (§5).
- **Severity/tags:** P0/P1/P2 per brief; tags from `MASTER_PROMPT.md:23` (`BROKEN|STUB_OR_NOOP|BAD_TEST_OR_GATE|UNVERIFIED_PORT_DECISION|INVENTED_LOGIC|TECH_DEBT|REWRITE_REGRESSION`).

## 0. Counts

Claims table (§1): **34 rows — CONFIRMED 15 · REFUTED 17 · STALE 2 · UNVERIFIED 0** (runtime legs carved out to §5, all UNVERIFIED—RE-CHECK NEEDED).
Findings (§2): **P1 ×2 · P2 ×9 · P3 ×8** (05: P1×1 P2×4 P3×5; 06: P1×1 P2×5 P3×3).

## 1. Claims table

### 05_player_gadgets

| ID | Cycle-2 claim | Verdict | Evidence (lead-verified) |
|---|---|---|---|
| C-05-01 | Fairy rolls before award on guard path; no duplication on failed roll (C2-05-01 narrow leg) | CONFIRMED | `pickpocket_fairy.gd:153-161` peek→roll→`steal_carried_item()` once on pass only; fail branch only `queue_free()`. All award side-effects inside API after roll: `guard_ai.gd:3272-3300` (`add_loot:3294`, `add_stolen_key:3298`, `carried_item_stolen.emit:3299`, proxy free `:3282-3287`, 4 m noise `:3281`). Proxy path same order `:171-174`. |
| C-05-02 | Keys deterministic, no chance gate (C2-05-01 RE prescription) | REFUTED | Key pocket → `kind != "key"` false → `MINOR_LOOT_CHANCE` 1.0% roll (`pickpocket_fairy.gd:156-158`), contradicting its own comment `:143-145` ("deterministic transfer, no chance gate"). UE: `tools/re/offline_dump/laneD/fairy_try_pickpocket.md:15-16,34-35`. Every production pocket is a key (`guard_ai.gd:548-555`; `mission_controller.gd:5041-5065`; grep `"cash"` in `game/src` = 0). |
| C-05-03 | Failed loot roll falls through to key steal | REFUTED | UE jumps to `TryPickpocketKey` (`laneD/fairy_try_pickpocket.md:16,24`); port guard path single-slot pocket, fail → `queue_free(); return` (`pickpocket_fairy.gd:160-161`); proxy path drops the one selected node, no second selection (`:167,175-183`). |
| C-05-04 | Failed roll applies `DropOnGroundBySource` (guard path) | REFUTED | Guard fail drops nothing (item stays in pocket). Only proxy path drops (`pickpocket_fairy.gd:176-183`). RE prescription `cycle2_05:11`; UE mode value exists (`BP_PickpocketFairy_FollowActor.json` `/Properties DefaultPickpocketFailureMode`, own-verified), caller semantics on `GotLoot=false` not in laneD dump — prescription itself partially grounded, guard leg unimplemented either way. |
| C-05-05 | CR457 #51 genuinely closed (broad C2-05-01 ticket) | REFUTED | Narrow award-before-roll leg closed (C-05-01); every other RE leg refuted (C-05-02/03/04) and the new regression pins the wrong key semantics (§2 A05-02). Thread-count state taken as given per brief; code is not closed. |
| C-05-06 | Fairy regression truly forces fail/pass RNG | CONFIRMED | `probe_fairy_roll_order.gd:72-80` seed-scan (`seed(s)` until `randf()*100` on wanted side), `seed(...)` immediately before `fairy.call("_arrive")` (`:115,144,163,181`); registered `run_tests.gd:12272`. |
| C-05-07 | Probe asserts real inventory/awards (not tautology) | REFUTED | `FakeGuard` reimplements `steal_carried_item()` (`probe_fairy_roll_order.gd:30-52`); asserts fake counters only (`:117-135`). No real `GameState` award, `carried_item_stolen` emit, noise, or detection asserted anywhere. Key legs 3–4 (`:163-189`) pin the 1%-key-roll bug — a correct deterministic-key fix fails leg 3. Header admits scope (`:19-22` "pins ORDER only"). |
| C-05-08 | `is_major_loot` dead meta (C2-05-02 defect) | CONFIRMED (persists) | Sole hit in `game/` is the read `pickpocket_fairy.gd:169` `bool(stolen.get_meta("is_major_loot", false))`; never set by any producer. Guard-path "major" = invented `kind != "key" and value > 0` (`:156`), unreachable with key-only pockets. |
| C-05-09 | Dash-seat pin has no `PORT_DECISION` label (05-C2-15) | REFUTED (fixed) | Label now at `thief_character.gd:2002-2011` ("PORT_DECISION (C2-05-15): the prefer-B / refuse-when-both-occupied seating ORDER below is invented in port…"). Category cite supported: `extracted/json/Gameplay/Tools/Metadata/DT_GearMetadata.json` Rows.Dash `ToolLoadoutSlotCategory` contains `Slot.SecondaryTool` (own-verified). |
| C-05-10 | Prefer-B / refuse-when-both-occupied behaviour | CONFIRMED | `thief_character.gd:2012-2019` verbatim B→A→refuse; hotkeys route through `equip_tool` (leaf-traced `:1707,1710,1714`); no bypass found. Save-roster bypass persists by design (A05-08). |
| C-05-11 | Coyote/buffer timers freeze across traversal (05-C2-14) | REFUTED (fixed, one residual) | `_clear_jump_windows()` `thief_character.gd:632-634`, called every tick in modal `:2397`, downed `:2413`, wire hang `:2467`, mantle `:2480`, grapple `:2502`, wall-climb `:2569`. Residual: pause/menu early return `:2353-2355` does not clear (A05-06). |
| C-05-12 | Shift-tap probe pins sprint-on-tap (05-C2-30 defect) | CONFIRMED (persists, now admitted) | `probe_shift_tap_hold.gd:117-120` asserts `is_sprinting == true` mid-tap; production poll unconditional `thief_character.gd:2560`. Phase C took the "record as known defect" branch: header `UNDECIDED LEG (C2-05-30)` (`probe:16-25`) honestly admits UE suppression STILL_UNVERIFIED. |
| C-05-13 | Probe toggle-mode uncovered (05-C2-30 leg) | REFUTED (fixed) | Case 3 (`probe_shift_tap_hold.gd:163-212`) flips real `SaveSystem` setting (`:181`, restored `:212`), asserts latch `:196,203`. |
| C-05-14 | SprintingDisabled suppresses sprint state/drain (C2-05-16 fix claim) | REFUTED | Only speed cap EP: `effective_speed` `thief_character.gd:2874-2875` `capped = minf(base_speed, walk_speed)`; `is_sprinting` set with no carry check (`:2558,2560-2561`); full drain + regen-delay continue (`:2586-2612`, arm `:2562-2565`). Cap arithmetic 2.16 itself CONFIRMED. |
| C-05-15 | Dash refusal test asserts exact prior (05-C2-37) | CONFIRMED (still weak) | `test_dash_seat_0544.gd:96` `_check(equipped2 != "dash",` with prior zipwire set at `:88` never asserted `==` (contrast leaf-cited exact pins in m04/wave5). |

### 06_ai_devices

| ID | Cycle-2 claim | Verdict | Evidence |
|---|---|---|---|
| C-06-01 | BreakObject DT row: Heavy, 2500 cm (25 m) | CONFIRMED | Own read `extracted/json/AI/Data/DT_HearingStimProperties.json` Rows.HearBrokenObject: `AI.Stim.Hearing.BreakObject.Default`, `EStimSeverity::Heavy`, `MaxRange 2500.0`, HeardBy hostiles/neutrals true, friendlies false, QueryBitmask 127, Behaviour Long. Generated mirror `game/data/generated/gameplay/hearing.json` row 39: `max_range_cm 2500.0`. |
| C-06-02 | Guard resolves break/gramophone through heard-by/bitmask/range before legacy gate | CONFIRMED | `guard_ai.gd:2429-2432` empty-stim re-resolve via `AUTHORED_EMITTER_TAGS` (`:136-139`) → `heard_by` `:2437` → `accepts_query` `:2439` → `radius_m = minf(stim.max_range_m * surface_mult, sense_range)` `:2443`; legacy gate only in `else` `:2451`. Values DT-derived via `HearingData.stim()` (`hearing_data.gd:261-275`), not hardcoded numbers. Bitmask predicate is labelled port approximation (`hearing_data.gd:420-422`). |
| C-06-03 | Civilian hears break (Heavy flee) | REFUTED | `civilian_npc.gd:692-694` `if stim.is_empty(): return` — no re-resolution; `noise_bus.gd:177` `resolve_stim("break")` = `{}` (`hearing_data.gd:363-373` via absent `PORT_TAG_TO_STIM` entry). RE C2-06-2 cited this exact leg (`cycle2_06:17`); fix commit touched no civilian/hearing_data/noise_bus hunk. Zero civilian-break tests. |
| C-06-04 | Phonograph mapped for guards (Light, 20 m, cap-0) | CONFIRMED (code) | DT row own-verified: Light, `MaxRange 2000.0`, QBitmask 86, Short; `DT_ReactionEvents.json` Phonograph Investigator `MaxRegistrants=0`, DefaultRole None. Guard path tag-first cap-0 (`reaction_roles.gd:45,119-120`); severity flows `:2570-2577`; hold-post `:2578-2580`. Range *test* unproven (A06-06). Native 0-semantics remains STILL_UNVERIFIED per RE — disclosed `reaction_roles.gd:22-27`. |
| C-06-05 | Central wiring via `PORT_TAG_TO_STIM` (RE fix sketch) | REFUTED | `hearing_data.gd:77-91` still lacks `break`/`gramophone`; `LEGACY_TAGS:113-124` lacks both. Fix is a guard-local duplicate map (`guard_ai.gd:129-139`, self-described "does not carry yet"). Every non-guard consumer sees `{}`. |
| C-06-06 | Dash/dodge fail-closed for guards (no DT row) | CONFIRMED | Dump census own-verified: `dash`=0, `dodge`=0 in `DT_HearingStimProperties.json`. Guard `:2451-2452` rejects (not in `AUTHORED_EMITTER_TAGS`, not legacy). Emits retained (`thief_character.gd:4804` dash 3.0 m, `:4863` dodge 2.0 m) — dead to AI, alive to HUD arcs. |
| C-06-07 | Dodge emit carries PORT_DECISION label | REFUTED | Dash label present (`thief_character.gd:4801-4803`, also `guard_ai.gd:134-135`); dodge emit `:4863` bare, no adjacent comment. RE C2-06-19 flagged exactly this leg. |
| C-06-08 | `release_body_event` zero prod callers (06-18 defect) | REFUTED (fixed) | Own grep `game/` (src): def `reaction_roles.gd:323` + prod callers `guard_ai.gd:2724` (`_recover_from_ko`, before `remove_from_group:2725`) and `:3496` (`_exit_tree` if grouped). Single helper `_downed_body_event_id` (`:142-145`) shared by mint `:2190` and both releases; sole `0x40000000` in `game/src`. Timer path `:1768-1771` and ally `wake_up_from_ko:2707-2711` (+ caller `:2811-2812`) funnel into `_recover_from_ko`. Backstop `cleanup_static_caches:3484-3488` intact. |
| C-06-09 | #39 retention has no `PORT_DECISION` label (06-03/04) | REFUTED (fixed) | Present at all 4 sites: `reaction_roles.gd:309-319`, `probe_player_ai_wave5.gd:370`, `test_bughunt_m03_states_zipwire.gd:624`, `test_cr457_gameplay_triage.gd:180` (own greps). Retention semantics honestly scoped ("no UE lifecycle dump found… owner decision, not authored expiry"); `DT_StimProperties.json` GuardDowned = Heavy only (own-verified), `DT_ReactionEvents` 8 rows no GuardDowned row (leaf). |
| C-06-10 | Production-path KO→recover→re-witness tests exist (C2-06-7) | REFUTED (blanket) | Wave5 leg real but partial: `probe_player_ai_wave5.gd:484-522` drives `wake_up_from_ko` + `free()` release (would fail pre-fix). But witness claim seeded by direct `claim_hearing` with inline-recomputed id (`:493-495`) — `_scan_downed_guards`/`_on_downed_guard_noticed`/helper never exercised; "re-KO re-witness" check `:506-509` runs *before* second `knock_out:511`; timer-expiry trigger bypassed (physics off `:491`). m03/cr457 legs remain direct-call unit-only (`m03:624-633`, `cr457:180-206`). Source-text pin `:513-516` `find("release_body_event") >= 0` is weak alone. |
| C-06-11 | F06-37 latch-after-read code fix | CONFIRMED | `hearing_data.gd:170-192`: reads `:176-190` + `_build_stimuli:191` precede `_loaded = hearing_v is Dictionary:192`. |
| C-06-12 | F06-37 hardening (per-table latch / warn-once / backoff) | REFUTED | Single global latch `:192`; hearing-ok with perception/guard missing latches forever (empty tables until `reload_cache`, zero `game/src` callers); hearing-missing re-reads 3 files + rebuilds + warns every call (`:180,185,190` unconditional). Only warn-once is anomalies (`:146,290-293`). |
| C-06-13 | F06-37 test covers absent-file recovery (C2-06-10 sketch) | REFUTED | `test_wave2_ai_p1.gd:114-137` unchanged: static substring pins (`:118,120`) + present-file leg (`reload_cache`+`ensure_loaded`, door resolves `:132-135`). No removal/corruption. Behavioural leg passes pre-fix too. Gated `run_tests.gd:12224` — vacuous-but-green (A06-03). |
| C-06-14 | F06-38 case handling (C2-06-11: audit case claim wrong) | CONFIRMED (code) | Lowercasing everywhere: gate `guard_ai.gd:2430,2451`, `resolve_stim:365`, `resolve_port_tag:355-356`. Mixed-case pin (`"Generic"`) still absent — legs lowercase-only (`test_wave2_ai_p1.gd:55,68,134`). Residual seam: `stim()` short-form fallback exact-case (`hearing_data.gd:335`); no emitter produces mixed case (A06-09). |
| C-06-15 | F06-90 turret memory code (aim stale, no blind fire) | CONFIRMED | `security_turret.gd:631-641` `mem_ok` (age ≤ `TRACK_MEMORY_S` 5.0 `:110`, dist ≤ `TRACK_AUTO_SUCCESS_M` 5.0 `:111`) → `_aim_at(_last_seen_pos):641`; fire only in `can_see` branch `:626-629`. |
| C-06-16 | F06-90 test degenerate (C2-06-13) | CONFIRMED (persists) | Lead math: stale `(10,1,0)` vs live `(0,1,10)` dist √200 ≈ 14.14 > 5.0 ⇒ `mem_ok=false` → sweep. Raw turret never `configure()`d: swivel defaults 0/`""` (`:135-144`), `_swivel_offset_rad:776-804` = 0, `_base_yaw:813` = 0 ⇒ sweep target yaw 0 == stale dir yaw 0 == default forward `+X`. Assert `test_wave2_ai_p1.gd:108` `dot_x>0.99` passes under **both** branches. No occluded-memory leg in `probe_turret_tracking.gd` (grep `_last_seen_pos` = comments only `:20,201`). |
| C-06-17 | Retired hearing/light suites manual-only (06-27) | CONFIRMED (persists) | `build/qa/retired_tests.txt:39,42,55` verbatim "historical… not a gate" (own read). Own grep of three names across both runners + `Makefile` + `run_tests.gd` = 0 hits. Residual partial coverage pre-dates Cycle 2 (leaf-traced `run_tests.gd:2903-2987,8190-8302,8921-8935`); gaps remain (A06-05). |
| C-06-18 | Reachable-hearing count current (12) | STALE | `hearing_data.gd:598-618` `reachable_stim_tags` uses `resolve_stim` only ⇒ BreakObject/Phonograph count unreachable despite guard-local hearing. Pin `run_tests.gd:13513-13536` still `reachable.size() != 12` with emitter list containing neither tag. |
| C-06-19 | `audio_manager` gramophone comments current | STALE | `:434-435` "Tag gramophone maps to no authored hearing row yet, so guards take the legacy-loudness path" — false at HEAD (guard-local map; and `gramophone ∉ LEGACY_TAGS` would fail closed). `:431` "DT Phonograph magnitude row is 0.0/0" imprecise — `DT_ReactionEvents` has no magnitude field; the 0 is `MaxRegistrants`. Cross-ref open magnitude leg C2-09-43/44/45 (`cycle2_09_merge_validate.md:74-76`, PF-now NO). |

## 2. Findings

### 05_player_gadgets

#### A05-01 · P1 · BROKEN — Fairy key pockets roll at 1%; no loot-fail→key fallthrough; guard-path fail drops nothing
- `game/src/player/pickpocket_fairy.gd:153-161` (own read):
  ```
  var is_major_pocket: bool = str(peek.get("kind", "")) != "key" and int(peek.get("value", 0)) > 0
  var pocket_chance: float = MAJOR_LOOT_CHANCE if is_major_pocket else MINOR_LOOT_CHANCE
  if randf() * 100.0 <= pocket_chance or pocket_chance >= 100.0:
      mark.call("steal_carried_item")
  ```
- UE (`tools/re/offline_dump/laneD/fairy_try_pickpocket.md:15-16,24,34-35`, corroborated by own counts in `extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json`: `TryPickpocketLoot` ×5, `GetRandomLootItem` ×3, CDO Minor 1.0 / Major 6.0): `GetRandomLootItem` fail → `TryPickpocketKey` deterministic `FindRandomItemOfCategory(Item.Key)`, "no chance argument".
- Impact: all production pockets are keys (C-05-02 evidence) ⇒ fairy-vs-guard succeeds ~1% in real play; manual `[F]` pickpocket (`guard_ai.gd:3407`) takes same key at 100%. RE prescription "keys deterministic" (`cycle2_05:11`) unimplemented; port comment `:143-145` asserts the opposite of the code below it.
- Action: deterministic key leg + loot-fail→key fallthrough; rewrite probe legs 3–4 (A05-02) in same change. Ground `DropOnGroundBySource` caller semantics (`GotLoot=false`) before implementing guard-path drop.

#### A05-02 · P2 · BAD_TEST_OR_GATE — Fairy regression pins the bug; real guard API never exercised
- `probe_fairy_roll_order.gd:30-52` `FakeGuard` (leaf+lead read); legs 3–4 `:163-189` seed key fail/pass and assert 1%-roll semantics. A correct fix fails leg 3. Header `:19-22` admits "pins ORDER only".
- `test_cr457_gameplay_triage.gd:246-264` still pass-only (seed-scans `randf()*100 <= 1.0` for a `kind:"key"` pocket) — enshrines 1%-key-roll.
- Missing leg: real `guard_ai` through fairy, seeded fail ⇒ assert pocket intact, no `carried_item_stolen`, no `"pickpocket"` noise, proxy alive, detection unchanged; seeded pass ⇒ exactly one award. (`probe_fairy_fail_radius.gd` unchanged per C2-05-39c: spotted-only listening `:135,198`, static `"delet"/"05-39"` exemption `:85-87` — leaf-traced.)

#### A05-03 · P2 · STUB_OR_NOOP — Major chance dead on both paths (C2-05-02 unresolved)
- Guard path derivation invented + unreachable with key-only pockets (`:156`); proxy path `is_major_loot` meta sole read `:169`, never set. `MAJOR_LOOT_CHANCE` 6.0 unreachable in production. Either wire real categorisation (native `GetRandomLootItem` distribution still Ghidra-gated, `laneD_static_binary.md:112`) or delete const + meta read. Percent semantics (`randf()*100<=chance`) remain assumption — honestly labelled at `:31-35` (`STATE UNVERIFIED / PORT_DECISION`); label leg CONFIRMED, wiring leg REFUTED.

#### A05-04 · P2 · INVENTED_LOGIC — SprintingDisabled caps speed only; sprint drain/regen-delay persist at capped speed
- `thief_character.gd:2558,2560-2561` flag set without carry check; `:2586-2612` full drain (`absf(raw_drain) * SPRINT_STAMINA_COEF:2603`) + regen-delay arm `:2562-2565`; suppression only in `effective_speed:2874-2875`. Prop-carry (`carried_prop`) gates dash/dodge (`:4758,4835` leaf-traced) but never sprint speed/flag/drain; `carry_speed_multiplier` derives solely from loot bag (`loot_inventory.gd:244-245` own read). UE legs (`GE_CarryingLargeCarryLoot` 0.6 + `Status.SprintingDisabled`, `SprintSuppressionTags`) per RE C2-05-16 — native branch itself STILL_UNVERIFIED there; port behaviour contradicts the GE's own tag semantics as coded.

#### A05-05 · P2 · BAD_TEST_OR_GATE — Coyote/buffer tests pin existence, not windows; no stale-traversal leg for the new clear
- `test_movement_m1_m2.gd` coyote presses first airborne tick (`:164` `coyote_air_seen == 1`), buffer presses at `y < 0.25` (`:197` leaf/lead read) — any window ≥1 tick passes. Own grep: zero hits for `stale|_clear_jump|coyote.*mantle` in the file. The `8d7ee66b` clear (C-05-11) has no regression leg: press-falling→mantle→land must NOT jump is untested. Add expiry + stale-across-mantle/grapple/climb legs (05-C2-34 persists).

#### A05-06 · P3 · BROKEN — Pause/menu freeze residual in jump windows (new)
- `thief_character.gd:2353-2355`: `if GameState.state != "playing": _update_zipwire_cable(); return` — no `_clear_jump_windows()`. Buffer armed pre-pause can fire on resume via `:2647 elif … _jump_buffer_t > 0.0`. Narrow (pause is the only uncovered early return; all traversal returns clear). Runtime UNVERIFIED (§5).

#### A05-07 · P3 · BAD_TEST_OR_GATE — Shift-tap probe still pins sprint-on-tap in production; stale summary count
- Probe honesty improved (Case 3 + UNDECIDED header, C-05-12/13) but discrimination remains unimplemented: `thief_character.gd:2560` hold poll unconditional; 0.25 s window (`:713`) gates dodge only (`_tick_dodge_tap:4822-4827`). Owner contract at `:703-712` ("tap = dodge, hold = sprint") still not enforced against sprint. A future correct gating fix fails `probe:117-120` by design — recorded, not silent.
- `docs/REWRITE_SUMMARY.md:295` still "(fails=0 checks=7)" (own read); live probe has 15 `_check` sites (leaf enumerated; `8d7ee66b` message recorded checks=15). Fix count or drop it.

#### A05-08 · P3 · TECH_DEBT — Dash residuals: weak refusal assert, stale summary, undocumented roster bypass
- `test_dash_seat_0544.gd:96` `!= "dash"` (C-05-15). `docs/FINAL_FIX_SUMMARY.md:497-501` (own read): "dash takes its `_slot_for_tool` fallback Secondary seat when it holds none" — superseded overwrite behaviour still documented. Save-apply seats dash directly via `STARTER_TOOLS` (`thief_character.gd:528,2053` leaf-traced; apply site `:844-865` no roster-exception note) — 05-C2-36 leg persists. Dash refusal remains `push_warning`-only (`:2018`), no HUD signal (05-C2-35, leaf-traced; not re-hunted this pass).

#### A05-09 · P3 · INVENTED_LOGIC — Success-path 4 m "pickpocket" alert emit unlabelled (C2-05-39b residual)
- `guard_ai.gd:3276-3281`: comment concedes "UE path: none authored for theft awareness" yet NEUTRAL lift bumps detection + emits 4 m noise. Neither deletion nor `PORT_DECISION` literal. Fail path clean (C-05-01); this fires on fairy success and manual lift alike.

#### A05-10 · P3 · STUB_OR_NOOP — Toggle-before-loot order still inverted (latent, C2-05-03)
- `pickpocket_fairy.gd:127-134` toggle walk precedes any loot roll and `queue_free()`s unconditionally (even with neither `toggle()` nor `interact()`); UE tries loot first, toggle fallback (`cycle2_05:13`). Inert today (zero `toggleable_by_fairy` producers; header `:17-18` honest). `TAT.hpp:5776` `_toggleableByFairy` citation own-verified — supported.

### 06_ai_devices

#### A06-01 · P1 · BROKEN — Civilian deaf to authored break (central-wiring bypass)
- `civilian_npc.gd:692-694` empty-stim return (own read); no `AUTHORED_EMITTER_TAGS` equivalent in file (leaf grep). Break row would flee if populated: Heavy (`:695`), neutrals=true, 25 m vs civilian range 25.0 (`:74,708`). At HEAD: silent. RE C2-06-2 explicitly included the civilian leg; Cycle-2 "fix" covered guards only. No civilian-break test exists (leaf grep).
- Action: move mapping into `HearingData.PORT_TAG_TO_STIM` (central) or mirror re-resolution in civilian; add production-path flee leg.

#### A06-02 · P2 · BROKEN — Fix is guard-local duplicate; central resolve still empty; reachability/metric stale
- `hearing_data.gd:77-91,113-124,363-373` (own read) + `noise_bus.gd:177`: records for `break`/`gramophone` carry `stim={}`/`stim_tag=""` for every consumer except guard `_hear`. Header model `hearing_data.gd:23-28` ("listed in LEGACY_TAGS") now false for these tags (neither list). `reachable_stim_tags:598-618` counts both unreachable; gated pin `run_tests.gd:13533` still expects 12. `audio_manager.gd:434-435` stale (C-06-19). Any future third listener inherits deafness silently — the exact F06-38 failure mode the gate was built to close.

#### A06-03 · P2 · BAD_TEST_OR_GATE — F06-37: hardening absent, gated leg vacuous
- Code mechanism CONFIRMED (C-06-11); prescribed hardening REFUTED (C-06-12); test leg present-file only, passes pre-fix (C-06-13). Suite gated (`run_tests.gd:12224`). Add absent-then-restored `hearing.json` leg asserting recovery + warn-once/retry behaviour; implement per-table latch or documented retry bound.

#### A06-04 · P2 · BAD_TEST_OR_GATE — F06-90 turret memory leg vacuous under both branches
- Lead proof in C-06-16 (distance √200 > 5.0 ⇒ sweep; sweep target == stale dir == default forward). Would pass with memory-aim regression reintroduced. No occluded leg anywhere (`probe_turret_tracking.gd` gated at `run_final_gates.sh:431-434` / `run_gates_parallel.sh:192` — fixture gap, not registration). Add: live target within 5 m of stale, `can_see=false`, stale off base-yaw ⇒ aim tracks stale, no fire.

#### A06-05 · P2 · BAD_TEST_OR_GATE — Retired suites still manual-only; residual gaps unchanged
- C-06-17 evidence. Uncovered per RE C2-06-8 + leaf grep = 0 in `run_tests.gd`: `effective_vision_range` scaling + escalation legs, `surface_resolver` geometry, full heard-at matrix, swing-door single-`OpeningCreak`. 40 + 39 `_check` calls in the two larger retired files reachable only manually. Neither sketch branch taken (register / re-home).

#### A06-06 · P2 · BAD_TEST_OR_GATE — Hearing probe bypasses bus/emitters; phonograph range & rejections unpinned
- `probe_player_ai_wave5.gd:406-483` hand-builds records (`:422-471`, admitted `:420-421`) fed to `_on_noise_record` — `NoiseBus.emit_noise`/`build_record`, `loot_container.break_container`, gramophone tick never driven. Break leg at 15 m with loudness 6.0 proves authored-25 m-discards-loudness for guards (`:427-438`) ✓. Phonograph leg at 2 m (`:443`) inside both 10 m and 20 m — 20 m range unproven; no out-of-range rejection leg (break 30 m / phonograph 25 m) for either tag. `heard_by` friendlies=false and bitmask rejection never exercised through `_hear` (resolve-level pins only, in retired `test_hearing_ranges.gd:130-144` leaf-traced). Civilian break: zero tests (A06-01).

#### A06-07 · P3 · UNVERIFIED_PORT_DECISION — Dodge emit unlabelled; jump-dodge emits nothing
- Ground dodge `thief_character.gd:4863` bare emit (C-06-07). `_do_jump_dodge:4866-4875` (own read) emits no noise at all — ground/air dodge audibility inconsistent, neither labelled. Dash/dodge emits retained dead-to-AI (fail-closed confirmed); either remove, LEGACY-tag as labelled decision, or label dodge emit. Bridge: HUD still flashes arcs (tag-agnostic, loudness-driven) so emits are not fully dead — behaviour note only.

#### A06-08 · P3 · TECH_DEBT — Gramophone citations imprecise/stale; magnitude leg still open
- `audio_manager.gd:431` "DT Phonograph magnitude row is 0.0/0" (no magnitude field exists; 0 = `MaxRegistrants`); `:427-430` graph-pin `ReportAiNoise(…, AI.Stim.Hearing.Device.Phonograph…)` citing `_fresh_final_evidence12` — ubergraph tag arg not re-read this pass ⇒ UNVERIFIED (period 2.0 own-verified in `extracted/json/Art/Environment/Props/Musical/Phonograph/BP_Phonograph.json` AiStimPeriod/TimeToWait…Off 30.0). Magnitude 10.0 m labelled PORT_DECISION (`:438-439`); guard radius uses DT 20 m (`guard_ai.gd:2443` min with sense 25.0) so magnitude affects only record/HUD leg. Cross-ref C2-09-43/44/45 still open (PF-now NO) — not a Cycle-2 regression created here, recorded so Phase C does not double-count.

#### A06-09 · P3 · BAD_TEST_OR_GATE — F06-38 mixed-case pin absent (code confirmed)
- C-06-14. One-line pin (`"Generic"` legacy + `"BREAK"` authored-emitter) would close; also pin or fix `hearing_data.gd:335` exact-case short-form seam.

## 3. Confirmed-fixed (attacked, held)

- Fairy narrow order/duplication (C-05-01); dash label + prefer-B/refuse, no hotkey bypass (C-05-09/10); coyote clears on all traversal states (C-05-11, pause residual A05-06); shift Case 3 + honest UNDECIDED header (C-05-13).
- Guard break/phonograph DT resolution order + DT-derived values (C-06-01/02/04); dash/dodge guard fail-closed (C-06-06).
- Body-event: single helper, both prod release callers, backstop (C-06-08); #39 labels ×4 (C-06-09); wave5 prod-release leg fails pre-fix by trace (C-06-10 partial).
- F06-37 latch-after-read code (C-06-11); F06-38 lowercasing code (C-06-14); F06-90 memory-aim/no-blind-fire code (C-06-15).

## 4. Unsupported / imprecise citations flagged

1. `cycle2_05:11` C2-05-01 cites "tat_dump bytecode" with no in-repo path in the ticket; laneD decode (`tools/re/offline_dump/laneD/fairy_try_pickpocket.md:3`) points at ephemeral `/tmp/opencode/laneD_fresh/...`. Corroborated this pass via `extracted/json/.../BP_PickpocketFairy_FollowActor.json` occurrence counts + CDO values — claim stands, citation as written does not self-support.
2. `audio_manager.gd:427-435` — see A06-08 (magnitude-row phrasing wrong; graph-pin path `_fresh_final_evidence12` not discharged here).
3. Supported on re-check (recorded to close the question): `pickpocket_fairy.gd:190` → `TAT.hpp:5776` (`bool _toggleableByFairy`); dash category → `DT_GearMetadata.json` Rows.Dash `Slot.SecondaryTool`; GuardDowned Heavy-only → `DT_StimProperties.json`.

## 5. UNVERIFIED—RE-CHECK NEEDED (runtime; none run this pass per brief)

| Leg | Exact command | Decides |
|---|---|---|
| Fairy probe (order only) | `tools/godot_locked.sh --headless --path game --script res://tests/probe_fairy_roll_order.gd` | Exit 0/1 + `PROBE_FAIRY_ROLL_ORDER_SUMMARY` — seeded legs as coded (incl. bug-pinning key legs) |
| Fairy fail vs real guard | Same probe after adding real-guard leg (does not exist yet) | A05-01/A05-02 runtime award/emit/noise behaviour |
| Dash seat | `tools/godot_locked.sh --headless --path game --script res://tests/test_dash_seat_0544.gd` | Refusal + 2.16 cap at runtime |
| Coyote stale (incl. pause) | `tools/godot_locked.sh --headless --path game --script res://tests/test_movement_m1_m2.gd` after adding stale/pause legs (do not exist yet) | A05-05/A05-06 |
| Shift probe | `tools/godot_locked.sh --headless --path game --script res://tests/probe_shift_tap_hold.gd` | `PROBE_SHIFT_TAP_HOLD_SUMMARY checks=15` claim |
| Hearing (wave5 C2-06 leg) | `tools/godot_locked.sh --headless --path game --script res://tests/probe_player_ai_wave5.gd` | Break 15 m leg, phonograph resolve, dash/dodge fail-closed, KO release via `wake_up_from_ko`/`free()` |
| Civilian break flee | No existing command — leg does not exist; add production-path pin then run via `run_tests.gd` suite registration | A06-01 |
| F06-37/F06-38/F06-90 | `tools/godot_locked.sh --headless --path game --script res://tests/test_wave2_ai_p1.gd` | Green-but-vacuous legs as coded |
| Turret tracking | `tools/godot_locked.sh --headless --path game --script res://tests/probe_turret_tracking.gd` | Live-track legs; memory leg absent regardless of result |
| Native `GetRandomLootItem` distribution; UE sprint/dodge arbitration; Phonograph cap-0 native semantics | Ghidra/Steam-runtime only (Lane D query 1 / `tools/re/st_dumper.py`) — no command run this pass | C2-05-02, C2-05-30, C2-06-20 sub-legs remain STILL_UNVERIFIED by design |

## 6. Scope notes

- `CYCLE_2_STATE.md` gate verdicts / recounts / CR457 thread counts: not re-derived this pass (lane = 05/06 code claims; thread count taken as given per brief, fix attacked directly).
- Severity: no P0. The two P1s are the surviving halves of the two Cycle-2 headline fixes (#51 key leg, #49 civilian leg) — both fixes are real but partial, and in the fairy case the regression test now blocks the correct fix.
