# Cycle-4 idea orchestration — unified registry, dedupe, finder waves (read-only)

- HEAD verified `7497e52f817b9752e71c0c79c97e97bb65a6fe41` (`git rev-parse HEAD`); dirty tree (102 porcelain lines) preserved untouched. No edits/commits/Godot runs by this orchestrator; sole output is this file.
- Inputs read in full: `docs/loop/cycle4_correctness/idea_bank_design.md` (D-01..50, 427 lines, untracked at HEAD), `docs/loop/cycle4_correctness/idea_bank_adversarial.md` (E-01..46, 254 lines, untracked at HEAD). `idea_bank_evidence.md` **absent at start — PENDING** (`ls` no such file): V-bank contributes 0 ideas; re-run reconciliation when it lands.
- Dedupe skim (24 files, grep ID patterns `A\d-..|B\d-..|BC-..|C\d-` + headings): `audit_effects/audit_gameplay/audit_gates/audit_navmesh/audit_parsers/audit_races/audit_ui/audit_visual.md`, `audit2_build/coop/input/localization/perf/physics/security.md`, `audit3_ai_perception/animation/audio_complete/devices/economy/input_feel/missions/settings/streaming.md`. Banks were written against `4acab3c2` and skimmed only audit/audit2; audit3 files (untracked, same HEAD tree) supersede several bank `NEW` tags — verdicts below are post-audit3 (changed verdicts flagged "bank NEW superseded").
- Rank: E-bank tags `[S1/P1/P2/P3]` verbatim. D-bank gives **no per-idea tag** (header only: "Rank = player-impact") — D ranks below are orchestrator-inferred, marked `†`, from each idea's Why-noticed break. Merged-topic rank = max of constituents.
- Evidence/method: first/anchor path from each bank idea's Evidence line, expanded to repo-relative exact path (all anchors `find`-verified this session); method = bank Method first clause, shortened. Full evidence strings remain in the two bank files cited per row.
- In-flight overlap: anchor (or bank-cited producer) filename present in `git diff --name-only HEAD` + untracked list (102 names). `DIRTY` = file differs from HEAD (a fix/test may be in flight — finder must re-read diff before filing); `PARSE-DIRTY` = cited `tools/parse_*.py` dirty; `TEST-DIRTY` = cited test/probe dirty or untracked; `NONE` = no name match. Overlap is filename evidence only, not a claim a fix landed. Notably `save_system.gd`, `thief_character.gd`, `guard_ai.gd`, `sight_model.gd`, `light_probe.gd`, `hearing_occlusion.gd`, `nav_runtime.gd`, `nav_steering.gd`, `net_manager.gd`, `settings_ui.gd` are **clean** at HEAD; `mission_controller.gd`, `game_state.gd`, `hud.gd`, `loot_inventory.gd`, `escape_gate.gd`, `swinging_door.gd`, `vault_door.gd`, `animation_library.gd`, `game_data.gd`, `perf_profile.gd` are dirty.

## 1. Count reconciliation (machine-counted)

Method (actual bank formats): design bank uses `## D-NN —` headings; adversarial bank uses `### E-NN [SEV] …` headings. Counts via `grep -cE '^## D-[0-9]+'` / `grep -cE '^### E-[0-9]+'` equivalents (python `re.findall` on file text, this session):

| Source | Pattern | Count |
|---|---|---|
| `idea_bank_design.md` | `^## D-\d+` | 50 (D-01..50 contiguous) |
| `idea_bank_adversarial.md` | `^### E-\d+` | 46 (E-01..46 contiguous) |
| `idea_bank_evidence.md` | file absent | 0 — **pending** |
| **Total ideas in** | | **96** |

E severity split (regex `### E-\d+ \[([SP]\d)\]`): S1×13 (E-01..13), P1×17 (E-14..30), P2×14 (E-31..44), P3×2 (E-45..46) = 46 ✓. Bank-tagged NEW (pre-merge, pre-audit3): D=11 (D-02,06,07,10,11,12,13,19,28,45,47), E=9 (E-02,05,19,20,24,34,35,37,45).

Reconciliation to assignable topics: 96 ideas → **76 unique topics** (8 NEW, 68 EXTENDS) + **20 absorbed** as DUPLICATE-OF/subcase inside 14 merged clusters (§2). 8+68+20 = 96 ✓. Rank split of 76 topics: S1×16, P1×35, P2×24, P3×1.

## 2. Dedupe collisions — 14 merged clusters (20 absorbed ideas)

Same underlying gap from two angles → one finder topic; absorbed ideas are `DUPLICATE-OF` the canonical topic (their specific interleavings become checklist legs of the canonical deliverable, not separate finders):

| Cluster (canonical topic) | Constituents | Absorbed (DUPLICATE-OF) | Why merged |
|---|---|---|---|
| C1 PAYOUT-FINISHER | D-01 + E-13 | E-01, E-05 DUPLICATE-OF C1 | E-01 (pause-bank pair) and E-05 (timeout×escape same frame) are specific ordered finisher pairs inside the D-01/E-13 matrix |
| C2 FAULT-BANK | D-44 + E-27 + E-28 + E-09 | E-27, E-28, E-09 DUPLICATE-OF C2 | Same persistence-step fault family: staging double-fail, bank→XP crash window, purchase-write-fail (spend direction) |
| C3 REARM-GATE | E-04 + E-35 | E-35 DUPLICATE-OF C3 | E-35 explicitly extends E-04: `_rearm_escape_gates` every frame vs collapse timer, same two files |
| C4 CLOCK-EDGE | E-02 + E-34 | E-34 DUPLICATE-OF C4 | Both: clock frozen (letter-grace re-arm) or never expires (limit 0) — `elapsed_sec`/limit writers, same tick block |
| C5 DASH-CANCEL | D-23 + E-37 | E-37 DUPLICATE-OF C5 | E-37's dash/grapple/wire triple-cancel is the cancel-window leg of D-23 traversal-tech (fall-immunity meta = NEW leg) |
| C6 LOCKPICK-HOLD | D-21 + E-14 | E-14 DUPLICATE-OF C6 | Pause-during-lockpick freed-actor is the pause leg of D-21 hold/interrupt census |
| C7 NOISE | D-04 + E-18 | E-18 DUPLICATE-OF C7 | Fail-open hearing (spawn frame, portal-pass exhaustion, door-flip) is the occlusion-edge leg of D-04 noise truth table |
| C8 LIGHT-PROBE | D-39 + E-19 | E-19 DUPLICATE-OF C8 | Quantized-cache boundary flicker is the probe-edge leg of D-39 lantern/ward→sight consumption (E-19 flicker leg NEW) |
| C9 RNG-SEED | D-13 + E-07 + E-45 | E-07, E-45 DUPLICATE-OF C9 | One determinism gap: unseeded/global RNG (loot/patrol/weather seed, fairy `randf` save-scum, guard `_wait_rng` spawn) |
| C10 DISGUISE | D-19 + E-20 | E-20 DUPLICATE-OF C10 | KO+disguise revive-state interleavings are legs of the Glamour-integrity census |
| C11 FTUE | D-35 + E-29 | E-29 DUPLICATE-OF C11 | Missed-prompt soft-lock (D2E13 wall) is the deviation/miss leg of D-35 step-order audit |
| C12 COOP-DISC | E-15 + E-16 + E-40 | E-16, E-40 DUPLICATE-OF C12 | One outcome class (cross-process double-bank) via three disconnect signals/orders: mid-escape RPC, host-migration rejoin, connection-failed flip |
| C13 DEFERRED | E-26 + E-44 | E-44 DUPLICATE-OF C13 | Preload-overlay resume-on-freed is the menu instance of E-26 deferred-scene-change census |
| C14 FOCUS | E-25 + E-46 | E-46 DUPLICATE-OF C14 | Steam-overlay invisible focus-loss is the in-process subcase of E-25 OS focus-loss |

Deliberately **not** merged (related, distinct deliverables): D-03 perception function vs C8 light input; D-02 timer precedence vs C4 clock edges vs C1 finisher E-05 leg; D-06 player-KO loop vs D-37 guard-takedown loop; E-32 stale HUD paint vs C1 (display-after-reject, not money-once); E-38 jam persistence vs C6 (state location/reset, not hold timing); nav traps E-21/E-22/E-23/E-42 (four distinct mechanisms, one lane); D-49 XP formula vs C2 XP-row loss (formula vs persistence).

## 3. Unified registry (76 topics, impact order)

Verdict key: `NEW` / `EXTENDS <audit IDs>` / cluster rows cite all constituents; absorbed ideas per §2 are `DUPLICATE-OF` the row. Lane key: bank owner normalized (A1 parsers, A2 gameplay, A3 nav, A4 races/lifecycle incl. `save`/`mission` sub-owners, A5 effects/audio/anim, A6 UI, B2 input, B3 physics, B4 coop, B6 loc, B8 security; `NEW-*` = proposed finder lane).

### S1 (16)

| Topic | Ideas | Normalized title | Verdict | Rank | Anchor evidence (exact path) | Audit method | Lane | In-flight overlap |
|---|---|---|---|---|---|---|---|---|
| C1 | D-01+E-13 (+E-01,E-05 dup) | Exit-path payout finisher matrix: every ending × five money/progress axes, finisher pairs both orders | EXTENDS A4-04/09/10/26, B4-01/02/04/06 | S1 | `game/src/missions/mission_controller.gd` | Finisher-pair matrix test + five-ledger assert per path | A2/A4-mission+save | DIRTY anchor + `hud.gd`,`game_state.gd`,`loot_inventory.gd`; TEST-DIRTY `test_payout_guards_07.gd` |
| C2 | D-44+E-27+E-28+E-09 | Save/bank fault-injection: crash/quit/buy at each persistence step, exactly-once or loud-fail | EXTENDS A4-09/10/11, A4-27(c-e) | S1 | `game/src/core/save_system.gd` | Fault-injection per write step × {stash,buy,XP,contract} | A4-save | NONE anchor clean; secondary `game_state.gd` DIRTY |
| C3 | E-04+E-35 | Escape-gate re-arm: stationary occupant, camping cycle-skip, collapse-frame extraction | EXTENDS A4-03 | S1 | `game/src/interact/escape_gate.gd` | Stationary/re-arm/collapse-frame test-first | A4-mission | DIRTY anchor + `mission_controller.gd` |
| C4 | E-02+E-34 | Run-clock edges: letter-grace freeze/re-arm and limit-0 never-expires | NEW | S1 | `game/src/missions/mission_controller.gd` | Grace-writer trace + limit-writer census, hold-letter test | A4-mission | DIRTY anchor + `game_state.gd` |
| C11 | D-35+E-29 | FTUE teaching order, deviation recovery, missed-prompt soft-lock | EXTENDS A6-01/02/03/04, BC-90; `audit3_missions.md` §4 | S1 | `game/src/ui/tutorial_ui.gd` | Step-graph extraction vs authored steps; static miss-path census now, deviation test when runner lands | A6 (RE supp) | TEST-DIRTY `test_cycle4_ftue_transition.gd`, untracked `probe_ftue_stage.gd`; anchor clean |
| C9 | D-13+E-07+E-45 | Seed/RNG determinism: loot, patrol, weather, fairy rolls, guard-wait RNG | NEW (E-07 leg EXTENDS BC-28) | S1 | `game/src/core/game_state.gd` | Pin-seed two-run diff; cold-boot `randf` record; same-frame spawn draws | A2 | DIRTY anchor; `thief_character.gd`/`guard_ai.gd` clean |
| E-03 | E-03 | Dash tunneling through thin walls at 8 m/s boost, no sweep | EXTENDS B3-physics, A4-25 pattern | S1 | `game/src/player/thief_character.gd` | Dash probe 3.6→11.6 m/s vs measured thin colliders | B3 | NONE anchor clean; TEST untracked `test_cycle4_physics_b3.gd` |
| E-06 | E-06 | Fairy key-steal dupe: guard re-acquire, KO-revive refill, drop-and-resteal loop | EXTENDS BC-28 | S1 | `game/src/player/pickpocket_fairy.gd` | Steal→KO→revive ×5, world key-count == 1 assert | A2 | NONE |
| E-08 | E-08 | Inventory overflow: quest-item overcharge beyond authored 12-slot semantics | EXTENDS BC-105, r2-T3; `audit3_economy.md` §3b | S1 | `game/src/interact/loot_inventory.gd` | Capacity fuzz (item type × fill 0..12+), `used<=slots` invariant | A2 | DIRTY anchor |
| E-10 | E-10 | Corrupt-save quarantine boot2/boot3 convergence, silent write-dead state | EXTENDS A4-11, A6-20 | S1 | `game/src/core/save_system.gd` | Quarantine fault-injection (rename/copy branches) | A4-save | NONE |
| E-11 | E-11 | Two instances one save file: whole-profile last-writer-wins loss | EXTENDS A4-27(b) | S1 | `game/src/core/save_system.gd` | Two-instance interleaved load/write harness | A4-save | NONE |
| E-12 | E-12 | Ancient/future-schema save: silent defaults, replay window, schema-99 load | EXTENDS A6-34(b), A4-27(c) | S1 | `game/src/core/save_system.gd` | Mutated-save fuzz fixture: no crash, no money creation | A4-save | NONE |
| D-02 | D-02 | Objective timer start + escape-window precedence (INI ladder vs per-graph 300/480 s) | NEW | S1† | `game/src/missions/mission_controller.gd` | INI+graph dump all 16 contracts; Effigy-take timer pin test | A2 (A1 supp) | DIRTY anchor; PARSE-DIRTY `parse_contracts.py`,`parse_tables.py` |
| D-03 | D-03 | Guard perception truth table: sight fill/decay × light × distance × stance × disguise | EXTENDS A3 §5; `audit3_ai_perception.md` §1 | S1† | `game/src/ai/sight_model.gd` | Sight-row census × archetype; distance×exposure×stance sweep | A2 | NONE (`light_probe.gd`,`guard_ai.gd` clean) |
| D-06 | D-06 | KO→drop→respawn→recovery loop fairness (standable drops, markers, hold-take) | NEW (drop-count leg EXTENDS `audit3_economy.md` C6-L1-01) | S1† | `game/src/missions/mission_controller.gd` | KO at wall/corner/stairs per map; drop standable+recoverable assert | A2 (A6 supp) | DIRTY anchor + `loot_inventory.gd`,`world_pickup.gd`,`hud.gd` |
| D-24 | D-24 | Traversal fail/softlock states: hanging strand, mantle miss, climb-down, KO-in-astral | EXTENDS B3-15/22; `audit3_animation.md` §3 | S1† | `game/src/core/level_loader.gd` | Fail-state enumeration per verb × geometry; strand/drop tests | B3 | NONE anchor clean |

### P1 (35)

| Topic | Ideas | Normalized title | Verdict | Rank | Anchor evidence (exact path) | Audit method | Lane | In-flight overlap |
|---|---|---|---|---|---|---|---|---|
| C7 | D-04+E-18 | Noise truth table (radius×surface×gait×door×portal×weather) + fail-open hearing edges | EXTENDS A5-audio-map, B3-29; `audit3_ai_perception.md` §2 | P1 | `game/src/ai/hearing_occlusion.gd` | Emitter×threshold census; behind-door/portal/spawn-frame/door-flip tests | A2 | NONE anchor clean; secondary `swinging_door.gd` DIRTY |
| C6 | D-21+E-14 | Hold/interrupt verb timing census + pause-during-lockpick freed-actor | EXTENDS A4-07, A6-23, BC-31 | P1 | `game/src/interact/swinging_door.gd` | Hold/interrupt table per class; pause at t=0.1/0.5/1.0 + free mid-pause | A2 | DIRTY anchor; TEST-DIRTY `probe_p1_doors.gd` |
| C5 | D-23+E-37 | Traversal tech: zipwire anchors, dash/dodge cancels, grapple/wire fall-immunity leak | EXTENDS B3-13/17/18 (E-37 meta leg NEW) | P1 | `game/src/player/thief_character.gd` | Anchor-acceptance matrix; grapple→dash→regrapple/dash→KO timing | B3 | NONE anchor clean |
| C8 | D-39+E-19 | Light-as-gameplay: lanterns/wards feeding sight + probe boundary flicker | EXTENDS A7-L4; `audit3_ai_perception.md` §1.5 (E-19 flicker leg NEW) | P1 | `game/src/stealth/light_probe.gd` | Lantern on/off + ward-entry fill delta; ±ε quantize-boundary suspicion trace | A2 | NONE |
| C10 | D-19+E-20 | Disguise rules: Glamour integrity, bump breaks, KO-disguise revive state | EXTENDS `audit3_ai_perception.md` §3.5/B10 (bank NEW superseded) | P1 | `game/src/ai/guard_ai.gd` | Disguise-row census; sight on/off×distance×bump; 4 KO interleavings | A2 | NONE |
| C12 | E-15+E-16+E-40 | Co-op disconnect double-bank: signal-order matrix (mid-escape, migration, conn-failed flip) | EXTENDS B4-01/05/08/09, B4-06.1 | P1 | `game/src/core/net_manager.gd` | Fake-peer timing, both signal orders, exactly-one-bank assert | B4 | NONE anchor clean; secondary `mission_controller.gd` DIRTY |
| C13 | E-26+E-44 | Deferred scene-change census + menu preload-overlay double-launch resume-on-freed | EXTENDS A4-01/08/13 | P1 | `game/src/ui/main_menu.gd` | Deferred-site census; double-trigger/autostart-collision test | A4 | NONE anchor clean; secondary `hud.gd` DIRTY |
| C14 | E-25+E-46 | Focus loss mid-dash/hold (delta spike, stuck keys) + Steam-overlay invisible focus | EXTENDS B2-21 | P1 | `game/src/ui/hud.gd` | Synthetic focus in/out + injected large delta + held actions | B2 | DIRTY anchor |
| D-07 | D-07 | Difficulty scaling matrix across every system (Novice/Thief/MasterThief) | NEW | P1† | `game/src/devices/security_turret.gd` | Difficulty-consumer × authored-row census; matrix constants test | A2 | NONE |
| D-08 | D-08 | Gear roster consumer matrix: all 26 DT_GearMetadata rows end-to-end | EXTENDS A5-10/11/39 | P1† | `game/src/ui/wardrobe_ui.gd` | 26-row census: emitted? read? pip? fired? — fail early-stop rows | A2 | PARSE-DIRTY `parse_tables.py`; anchor clean |
| D-10 | D-10 | Damage/KO source table: baton, turret, ward, trap, lockpick shock, fall | NEW (device-health leg EXTENDS `audit3_devices.md` §2) | P1† | `game/src/interact/lockpick_table.gd` | Damage-row census; ticks-to-KO per source×difficulty | A2 | NONE |
| D-12 | D-12 | Economy sinks/faucets: Black Market prices, calling cards, structured unlock gates | EXTENDS `audit3_economy.md` C6-L2-01/02, C6-L3-06/08 (bank NEW superseded) | P1† | `game/src/ui/ledger_ui.gd` | Double-entry buy/equip/consume test; missions-to-Level-25 estimate | NEW-economy (A2 supp) | NONE (`save_system.gd` clean) |
| D-05 | D-05 | Alarm escalation graph: local investigate → global alarm → decay/reset | EXTENDS A5-03, A3 §5; `audit3_devices.md` §4 | P1† | `game/src/ai/guard_ai.gd` | StateTree-vs-FSM graph extraction; live tick series | A2 | NONE anchor clean; secondary `alarm_eye.gd` DIRTY |
| D-09 | D-09 | Stamina ledger: sprint/climb/carry drains, recovery, exhaustion, HUD truth | EXTENDS B3-03/06 | P1† | `game/src/player/thief_character.gd` | Drain/recovery matrix (method × carry tier); exhaustion HUD capture | A2 | NONE |
| D-14 | D-14 | Patrol schedule graphs: period, dwell, revisit interval, coverage holes | EXTENDS A3 §2 | P1† | `game/src/ai/nav_steering.gd` | Route-graph extraction; headless revisit/coverage sim | A3 | NONE |
| D-16 | D-16 | Enemy archetype stat sheets × role (Bouncer numbers on GuardBase precedent) | EXTENDS A5-19, A3 §5; `audit3_ai_perception.md` §1.1 | P1† | `game/src/ai/guard_roster.gd` | Archetype×stat census vs consumer defaults; VO request grep | A2 | NONE |
| D-17 | D-17 | Turret counterplay windows: fire interval, target leading, dormant wake, pool tell | EXTENDS A5-02; `audit3_devices.md` §5 (L2 pending there) | P1† | `game/src/devices/turret_projectile.gd` | Live CDO re-read; crossing-window sim ground/ceiling | A2 | NONE |
| D-18 | D-18 | Ward/trap counterplay: Slow stacking, Blocker, OneWayBarrier, player traps | EXTENDS A2-L3/A1-L4; `audit3_devices.md` §6 | P1† | `game/src/devices/ward_zone.gd` | Variant×trigger census; overlapping-Slow multiplier test | A2 | TEST-DIRTY `probe_p1_ward.gd`; anchor clean |
| D-22 | D-22 | Throwable verbs: smoke/bottle/slithersap/fairy arcs, landing noise, charges | EXTENDS A5-11, A5-39/40 | P1† | `game/src/player/smoke_projectile.gd` | Projectile-param census; throw landing-point + investigate test | A2 | NONE |
| D-26 | D-26 | HUD signal truth: light-gem sector/lag, alert fan, noise arcs, compass | EXTENDS A6-routing, A5-47; `audit3_ai_perception.md` §1.5 | P1† | `game/src/ui/status_icon.gd` | HUD capture at controlled exposure/noise steps vs probe values | A6 | NONE anchor clean; secondary `hud.gd` DIRTY |
| D-27 | D-27 | Wayfinding switches: post-Effigy exit floor, TAB AUTO floors, vault ???, saferoom icon | EXTENDS A6-25 | P1† | `game/src/ui/map_clues_overlay.gd` | Per-floor + pre/post-Effigy capture; BP_MapNode reveal census | A6 | NONE |
| D-30 | D-30 | Prep→launch state machine under ready/cancel spam (single-reset entry) | EXTENDS A4-08, A6-07/19/33 | P1† | `game/src/ui/mission_prep_ui.gd` | State-machine trace + spam test, ledger-unchanged assert | A2 | NONE anchor clean; secondary `mission_controller.gd` DIRTY |
| D-31 | D-31 | Contract roster completeness: 16 orders × type/item/timer/enemies in UI | EXTENDS A1-L2; `audit3_economy.md` C6-03, `audit3_missions.md` §1-2 | P1† | `game/src/ui/contract_table_ui.gd` | 16-row producer→UI census; prep-card captures vs authored rows | A1 | PARSE-DIRTY `parse_contracts.py` |
| D-33 | D-33 | Loadout enforcement snapshot: 1P+2S+Movement, Vistara overlay, swap points | EXTENDS B2-03/35, A6-14; `audit3_economy.md` §3a, C6-L3-02/03 | P1† | `game/src/ui/unlock_catalog.gd` | Illegal-loadout validation matrix; mid-mission edit snapshot test | A2 | NONE |
| D-37 | D-37 | Takedown/body loop: prompt→KO duration→key drop→discovery→carry fragments | EXTENDS A5-33/41; `audit3_ai_perception.md` §3.4 | P1† | `game/src/ai/guard_ai.gd` | Takedown matrix (difficulty×archetype×key-carrier); carry-class census | A2 | NONE |
| D-41 | D-41 | Animation-lock windows as timing: takedown, shock, vault leaf, zipwire crank | EXTENDS A5-27..36; `audit3_animation.md` C2-01..03 | P1† | `game/src/core/animation_library.gd` | Window table: montage vs port lock timer vs collision-open time | A5 | DIRTY anchor + `vault_door.gd`,`swinging_door.gd` |
| D-43 | D-43 | Streaming-hitch fairness at thresholds: doors, portals, saferoom, escape | EXTENDS B5-05, A4-02/03, A3 §4; `audit3_streaming.md` Top-5 | P1† | `game/src/core/level_loader.gd` | Threshold-crossing capture: collider/nav-ready vs player entry | A3 | NONE anchor clean; secondary `escape_gate.gd` DIRTY |
| D-49 | D-49 | XP breakdown formula reconstruction (KF104 vector sums to 244, blank-row rules) | EXTENDS A4-10; `audit3_economy.md` §2b | P1† | `game/src/ui/post_match_ui.gd` | Row-formula census; KF104 haul-vector replay assert 244 | A2 | TEST-DIRTY `test_payout_guards_07.gd` |
| D-50 | D-50 | Door-as-verb fairness: swing direction/noise delay, lock exclusions, guard timing | EXTENDS A3 §3, B3-29; `audit3_devices.md` §6 | P1† | `game/src/interact/swinging_door.gd` | Exclusion-list census vs authored rows; swing-noise timing test | A2 | DIRTY anchor |
| E-17 | E-17 | Spectate leak/exit: inert index, ally-info strip, no exit when all allies timeout | EXTENDS B4-07, A6-08/16/30 | P1 | `game/src/ui/hud.gd` | Enter spectate, kill/timeout allies, cycle downed ally; strip capture | B4/A6 | DIRTY anchor + `escape_gate.gd` |
| E-21 | E-21 | Navmesh one-way trap: reverse traversal has no alternate poly route | EXTENDS A3 §2 | P1 | `game/src/ai/nav_steering.gd` | `map_get_path` A→B/B→A all 6 links + patrol fuzz | A3 | NONE |
| E-22 | E-22 | Door-tied links: close mid-traversal traps guard; 70° threshold flicker thrash | EXTENDS A3 §3, A4-23 | P1 | `game/src/ai/nav_runtime.gd` | Close at traversal t∈{0.25,0.5,0.75}; oscillate leaf across 70° | A3 | NONE anchor clean; secondary `swinging_door.gd`,`mission_controller.gd` DIRTY |
| E-23 | E-23 | Vault door zero nav gating: guards path through locked vault, permastuck magnet | EXTENDS A3 §3; `audit3_devices.md` §6 | P1 | `game/src/devices/vault_door.gd` | Goal-beyond-vault both maps; reaches-or-gives-up assert | A3 | DIRTY anchor |
| E-24 | E-24 | Settings-apply mid-mission: driver rebind while lockpick/dash/smoke/endgame timers run | EXTENDS `audit3_settings.md` §6, A4-16 (bank NEW superseded) | P1 | `game/src/ui/settings_ui.gd` | Apply per tab mid-timer; no SCRIPT ERROR, timers intact | A6 | NONE |
| E-30 | E-30 | Malformed generated JSON crashes runtime load sinks (type-confused fuzz) | EXTENDS B8-11/12/13/15 | P1 | `game/src/core/animation_library.gd` | Fuzz fixtures per consumer in temp tree; fail-closed assert | B8 | DIRTY anchor + `game_data.gd` |

### P2 (24) and P3 (1)

| Topic | Ideas | Normalized title | Verdict | Rank | Anchor evidence (exact path) | Audit method | Lane | In-flight overlap |
|---|---|---|---|---|---|---|---|---|
| D-11 | D-11 | Loot route economics: value density vs risk, carry capacity, smash-vs-take | EXTENDS `audit3_economy.md` §1 (bank NEW superseded in part) | P2† | `game/src/interact/loot_container.gd` | Container value/noise/slots census per map vs KF104 model | A2 | PARSE-DIRTY `parse_loot.py`; anchor clean |
| D-15 | D-15 | Reaction-role contention + downed-body discovery escalation | EXTENDS A3 §5; `audit3_ai_perception.md` §2.4/2.5 | P2† | `game/src/ai/reaction_roles.gd` | Claim/release audit + two-guard noise/body scenario | A2 | NONE |
| D-20 | D-20 | Civilian system: witness alert, flee/EQS, clue-giving, crowd blocking | EXTENDS A3 §5; `audit3_ai_perception.md` §2.6 | P2† | `game/src/ai/civilian_npc.gd` | Consumed-states census vs payload; crime-in-sight scenario | A2 | NONE |
| D-25 | D-25 | Interact prompt truth: range/angle/occlusion gating + denial feedback | EXTENDS A6-21/25/29 | P2† | `game/src/ui/hud.gd` | Prompt distance/angle matrix per class; denial-toast captures | A6 | DIRTY anchor |
| D-28 | D-28 | Ping wheel semantics: sectors, persistence, TTL 15 vs authored 5, through-wall | NEW | P2† | `game/src/ui/ping_radial_ui.gd` | TTL/lifetime census; solo ping-lifecycle capture | A6 | NONE anchor clean; secondary `hud.gd` DIRTY |
| D-29 | D-29 | Co-op player-facing asymmetry matrix (design layer above replication) | EXTENDS B4-03/07/10; `audit3_economy.md` C6-L1-06 | P2† | `game/src/core/net_manager.gd` | Rule matrix per shared object × authority; two-instance test | B4 | NONE |
| D-32 | D-32 | Map-table controls reachability: LB Difficulty / Y Mode / read-only seed per map | EXTENDS A6-25 legs | P2† | `game/src/missions/thieves_den_hub.gd` | Input-walk per map, prep-card change observe | A6 | NONE anchor clean; secondary `safe_room_dressing.gd` DIRTY |
| D-34 | D-34 | Thief identity: Spider/Chameleon stat asymmetry + unlock gating (Contract 3) | EXTENDS B3-02; `audit3_ai_perception.md` §1.2 | P2† | `game/src/player/thief_character.gd` | Stat-sheet census per thief × DT; doorway-fit per capsule | B3 | NONE |
| D-38 | D-38 | Weather-as-difficulty: 16 presets × sight range × sound carry × selection UI | EXTENDS A7 §5/L5 | P2† | `game/src/core/weather_profile.gd` | Preset×(sight,sound) census; preset-selectability test | A2 | PARSE-DIRTY `parse_weather.py`; anchor clean |
| D-36 | D-36 | Den station loop census: gramophone, ledger, telescope, trunk, deco wall | EXTENDS A6-13, A5-21; `audit3_missions.md` §5 | P2† | `game/src/missions/thieves_den_hub.gd` | Station prompt/effect census table; prompt-pose captures | A6 | NONE anchor clean; secondary `safe_room_dressing.gd` DIRTY |
| D-40 | D-40 | Spatial audio fairness: VO/RTPC attenuation vs hearing radius, rain masking | EXTENDS A5-16/20; `audit3_audio_complete.md` C1 | P2† | `game/src/core/audio_wwise.gd` | Attenuation-curve census vs hearing radii; boundary loudness captures | A5 | NONE |
| D-42 | D-42 | Camera feel truth: FOV 54.54°, sprint/dash kick, zipwire sway, KO/spectate targets | EXTENDS B2-31, B4-07; `audit3_animation.md` §7, `audit3_input_feel.md` §2 | P2† | `game/src/player/thief_character.gd` | INI FOV-curve census; matched-pose KF captures | A2 | NONE |
| D-45 | D-45 | Perceptual accessibility: color-only channels, hold-vs-toggle, subtitles, text scaling | EXTENDS `audit3_settings.md` §4, A5-16, A6-15, B2-16/18 (bank NEW superseded) | P2† | `game/src/core/xray_overlay.gd` | Channel census (signal × redundant cues); assist-row census | NEW-accessibility | NONE |
| D-46 | D-46 | Settings-as-advantage bounds: authored FOV/sensitivity/invert ranges vs sliders | EXTENDS B2-31/32; `audit3_settings.md` §1/§3 | P2† | `game/src/ui/settings_ui.gd` | Authored-range vs slider-clamp census; extremes test | B2 | NONE |
| D-48 | D-48 | Mobile/touch surface: shipped mode or EXPANSION, HUD occlusion of stealth info | EXTENDS B5-02; `audit3_streaming.md` §4 | P2† | `game/src/ui/mobile_touch_ui.gd` | Authored-touch-context census; 720p touch-HUD capture | NEW-platform | PARSE-DIRTY `prepare_mobile_project.py`; anchor clean |
| E-31 | E-31 | Symlink escape via worktree data: torn/mixed-generation runtime reads | EXTENDS B8-04/14 | P2 | `tools/setup_worktree.sh` | Static guard proposal (refuse-boot/stamp check) + optional live repro | B8 | NONE |
| E-32 | E-32 | Stale-token HUD paint: rejected settle repaints previous run's haul | EXTENDS B4-06.4, BC-23 | P2 | `game/src/ui/hud.gd` | Force each reject reason; assert own (empty) record painted | A6/A4-save | DIRTY anchor |
| E-33 | E-33 | Locale/GUID overflow breaks HUD layout; ZWSP lookup miss mixed-locale UI | EXTENDS B6-01/03/05, A6-14/15/27 | P2 | `game/src/core/localization.gd` | Locale × {720p,1080p} × panel layout probe, primary action unclipped | A6/B6 | NONE |
| E-36 | E-36 | SlipPuddle seed race mirror: goo pre-flush vs slither mid-flush, stationary immune | EXTENDS A4-05 | P2 | `game/src/interact/slip_puddle.gd` | Stationary occupant both spawn paths + leave/re-enter self-heal | A4/B3 | NONE |
| E-38 | E-38 | Lockpick jam-levels × pause/abandon: jam state location and reset points | EXTENDS BC-31 | P2 | `game/src/interact/swinging_door.gd` | State-location census + pause/resume/abandon/redeploy test | A2/A6 | DIRTY anchor |
| E-39 | E-39 | Ledger eviction after 128 runs + fallback-id collision payout loss | EXTENDS A4-27(c)(d), B4-06.2/3 | P2 | `game/src/core/save_system.gd` | Threat classification + same-elapsed-second collision test | A4-save | NONE |
| E-41 | E-41 | Belt-key billboard leak after fairy steal / KO despawn (ghost key beacon) | EXTENDS A5-41 | P2 | `game/src/ai/guard_ai.gd` | Steal/KO/despawn each; billboard follows `has_key` exactly | A2 | NONE |
| E-42 | E-42 | Guard freeze-forever exploit: lure to permanently blocked target, never repaths | EXTENDS A3 §1, A4-22; `audit3_ai_perception.md` §3.2-D11 | P2 | `game/src/ai/nav_steering.gd` | Noise-lure behind corner; repath/give-up within N s assert | A3/A2 | NONE |
| E-43 | E-43 | ESC cascade peel: stacked overlays, jam-on-map-close, pause-underneath miscount | EXTENDS A6-07/08/16/19 | P2 | `game/src/ui/hud.gd` | Stack {lockpick,map,pause} all orders, single-ESC asserts | A6 | DIRTY anchor |
| D-47 | D-47 | Platform surface: Steamworks/achievements/rich-presence/screenshot focus behavior | NEW | P3† | `export_presets.cfg` | Dump class census; negative-proof record if absent | NEW-platform | NONE |

NEW topics (8): C4, C9, D-02, D-06, D-07, D-10, D-28, D-47. All other 68 topics EXTENDS (some with NEW legs noted: C5 fall-immunity meta, C8 boundary flicker).

## 4. Assignment waves (7 waves, ≤12 topics, anchor-disjoint within wave, impact-ordered)

Construction: topics sorted S1→P1→P2→P3 (bank order within rank), greedy first-fit into earliest wave with <12 topics whose **anchor file** (registry column 6) is unused in that wave. Within a wave all anchor files are distinct (parallel finders never audit the same primary file); secondary/read-only overlaps are noted in the registry and do not collide because finders deliver documents only. Waves run in order W1→W7 (impact order); a topic deferred past its rank peers (e.g. C4/E-10/E-11/E-12/D-02/D-06 S1s in W2–W4) was displaced only by the anchor-disjoint rule, stated here so the deferral is not read as lower priority. Deliverable per wave is one synthesis doc (`audit4_*` convention) containing one section per topic with verdict/method/evidence; no wave edits game code.

### W1 — `audit4_w1_s1_payout_perception.md` (lane: A4-mission/save + A2 + B3 S1 batch; 12 topics: S1×10, P1×2)

C1 PAYOUT-FINISHER (`mission_controller.gd`), C2 FAULT-BANK (`save_system.gd`), C3 REARM-GATE (`escape_gate.gd`), C11 FTUE (`tutorial_ui.gd`), C9 RNG-SEED (`game_state.gd`), E-03 dash-tunnel (`thief_character.gd`), E-06 fairy-dupe (`pickpocket_fairy.gd`), E-08 inv-overflow (`loot_inventory.gd`), D-03 perception-truth (`sight_model.gd`), D-24 traversal-softlock (`level_loader.gd`), C7 NOISE (`hearing_occlusion.gd`), C6 LOCKPICK-HOLD (`swinging_door.gd`).

### W2 — `audit4_w2_clock_coop_difficulty.md` (lane: A4 + B3/B4/B2 + A2 batch; 12 topics: S1×2, P1×10)

C4 CLOCK-EDGE (`mission_controller.gd`), E-10 corrupt-quarantine (`save_system.gd`), C5 DASH-CANCEL (`thief_character.gd`), C8 LIGHT-PROBE (`light_probe.gd`), C10 DISGUISE (`guard_ai.gd`), C12 COOP-DISC (`net_manager.gd`), C13 DEFERRED (`main_menu.gd`), C14 FOCUS (`hud.gd`), D-07 difficulty-matrix (`security_turret.gd`), D-08 gear-roster (`wardrobe_ui.gd`), D-10 damage-KO-table (`lockpick_table.gd`), D-12 economy-sinks (`ledger_ui.gd`, NEW-economy lane).

### W3 — `audit4_w3_timer_alarm_patrol.md` (lane: A4-save/A2/A3/A6 batch; 12 topics: S1×2, P1×10)

E-11 two-instance-save (`save_system.gd`), D-02 timer-precedence (`mission_controller.gd`), D-05 alarm-graph (`guard_ai.gd`), D-09 stamina-ledger (`thief_character.gd`), D-14 patrol-schedule (`nav_steering.gd`), D-16 archetype-stats (`guard_roster.gd`), D-17 turret-windows (`turret_projectile.gd`), D-18 ward-trap (`ward_zone.gd`), D-22 throwables (`smoke_projectile.gd`), D-26 HUD-truth (`status_icon.gd`), D-27 wayfinding (`map_clues_overlay.gd`), D-30 prep-launch (`mission_prep_ui.gd`).

### W4 — `audit4_w4_save_ko_loadout.md` (lane: A4-save/A2/A5/A3/B4 batch; 12 topics: S1×2, P1×10)

E-12 ancient-schema (`save_system.gd`), D-06 KO-loop (`mission_controller.gd`), D-31 contract-roster (`contract_table_ui.gd`), D-33 loadout-enforce (`unlock_catalog.gd`), D-37 takedown-body (`guard_ai.gd`), D-41 anim-lock (`animation_library.gd`), D-43 streaming-fair (`level_loader.gd`), D-49 XP-formula (`post_match_ui.gd`), D-50 door-verb (`swinging_door.gd`), E-17 spectate-leak (`hud.gd`), E-21 nav-oneway (`nav_steering.gd`), E-22 door-link-trap (`nav_runtime.gd`).

### W5 — `audit4_w5_nav_settings_loot.md` (lane: A3/A6/B8/A2 batch; 12 topics: P1×3, P2×9)

E-23 vault-nav (`vault_door.gd`), E-24 settings-apply (`settings_ui.gd`), E-30 malformed-data (`animation_library.gd`), D-11 loot-economics (`loot_container.gd`), D-15 reaction-roles (`reaction_roles.gd`), D-20 civilian (`civilian_npc.gd`), D-25 prompt-truth (`hud.gd`), D-28 ping (`ping_radial_ui.gd`), D-29 coop-design (`net_manager.gd`), D-32 map-table-controls (`thieves_den_hub.gd`), D-34 thief-identity (`thief_character.gd`), D-38 weather-difficulty (`weather_profile.gd`).

### W6 — `audit4_w6_a11y_mobile_save.md` (lane: A6/A5/A2/NEW-platform/B8/A4 batch; 12 topics: P2×12)

D-36 den-stations (`thieves_den_hub.gd`), D-40 spatial-audio (`audio_wwise.gd`), D-42 camera-feel (`thief_character.gd`), D-45 accessibility (`xray_overlay.gd`, NEW-accessibility lane), D-46 settings-bounds (`settings_ui.gd`), D-48 mobile-touch (`mobile_touch_ui.gd`, NEW-platform lane), E-31 symlink-worktree (`tools/setup_worktree.sh`), E-32 stale-paint (`hud.gd`), E-33 locale-overflow (`localization.gd`), E-36 slip-puddle (`slip_puddle.gd`), E-38 jam-persist (`swinging_door.gd`), E-39 ledger-eviction (`save_system.gd`).

### W7 — `audit4_w7_tail_billboard_platform.md` (lane: A2/A3/A6/NEW-platform tail; 4 topics: P2×3, P3×1)

E-41 billboard-leak (`guard_ai.gd`), E-42 guard-freeze (`nav_steering.gd`), E-43 ESC-cascade (`hud.gd`), D-47 platform-steam (`export_presets.cfg`, NEW-platform lane).

Wave check: 12+12+12+12+12+12+4 = 76 topics, each topic assigned exactly once, anchors distinct within every wave (verified by construction above; e.g. `guard_ai.gd` appears in W2/W3/W4/W7 only across waves, `mission_controller.gd` in W1–W4 only, `save_system.gd` in W1/W2/W3/W4/W6 only — sequential waves may revisit a file, parallel topics within a wave never do).

## 5. Notes for whoever runs the waves

- Re-check the dirty list at wave start: 20 of 76 anchors are DIRTY/PARSE-DIRTY/TEST-DIRTY at `7497e52f` (anchors: `mission_controller.gd`×4 topics, `hud.gd`×5, `swinging_door.gd`×3, `animation_library.gd`×2, `escape_gate.gd`, `loot_inventory.gd`, `game_state.gd`, `vault_door.gd`, plus parse/test-dirty topics). Findings on dirty files must cite the dirty diff, per repo convention.
- When `idea_bank_evidence.md` (V-bank) lands: append V-topics with the same verdict/rank columns, re-run the §1 counts (total becomes 96+V), and slot V-topics into W7 first (only wave under 12) before opening W8.
- NEW finder lanes proposed by the banks, retained: `NEW-economy` (D-12, A2 supp), `NEW-accessibility` (D-45, B2/A6 supp), `NEW-platform` (D-47/D-48, B7/B5 supp). No other new lane is needed; `save`/`mission`/`RE` bank owners normalize into A4/A6 as shown.
