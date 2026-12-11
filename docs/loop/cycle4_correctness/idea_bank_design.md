# Cycle-4 idea bank — systems-design angle (idea generator, read-only)

- HEAD verified: `4acab3c2` (`git rev-parse --short HEAD`); dirty tree preserved untouched.
- Dedupe skimmed: `audit*.md` headings/IDs in this directory (A1 parsers, A2 gameplay
  **stub — synthesis sections empty**, A3 navmesh, A4 races, A5 effects/audio/anim,
  A6 UI, A7 visual, A8 gates, B2 input, B3 physics, B4 coop, B5 perf, B6 loc,
  B7 build, B8 security), `proof_census.md` headline (only 4/556 files whole-file KEEP),
  `PLAN.md` (proof stack, G1/G2 gates), `GOALS.md` G1–G10, `docs/REWRITE_SUMMARY.md` head.
- Rank = player-impact (what breaks the run first). Owner lanes: A1 parsers · A2 gameplay ·
  A3 nav · A4 races/lifecycle · A5 effects/audio/anim · A6 UI/HUD/Den · A7 visual · A8 gates ·
  B2 input · B3 physics · B4 coop · B5 perf · B6 loc · B7 build · B8 security · `new` = propose lane.
- Lens: core loop contract→prep→infiltrate→loot→escape→payout→Den; stealth verbs, guard
  cognition, light/noise, disguise, economy, failure states, FTUE order, co-op asymmetry,
  replay variance, feel, spatial audio, HUD truth, difficulty, streaming fairness,
  save exploits, speedrun tech, accessibility, platform surface.

---

## D-01 — Exit-path ledger matrix: every mission ending × five money/progress axes
1. **Claim:** Cash-in-hand, Stashed Cash, XP, Contract credit, and unlocks each follow a different rule per exit path (success, escape-without-effigy, abandon/quit, KO-loop exit, host-loss), and at least one path diverges from shipped axes.
2. **Why noticed:** Player banks £4,635 on KF104 but loses XP/contract (or vice-versa) on a quit — feels like theft/bug; settled contract says Original=gross-ever-collected vs Free-play banks haul, so any cross-path leak double-counts or zeroes a haul.
3. **Evidence:** `game/src/missions/mission_controller.gd`, `game/src/core/game_state.gd` (outbox/bank), `game/src/interact/loot_inventory.gd`, `game/src/interact/loot_stash.gd`, `game/src/core/progression.gd`; KF098–KF106; GOALS G6 axes; `tools/parse_contracts.py`.
4. **Method:** Static census of every terminal transition + fault-injection test per path asserting all five ledgers.
5. **NEW vs EXTENDS:** EXTENDS A4-04/A4-09/A4-10 + B4-01/B4-02/B4-04 (those pin coop/contract-1 cases; solo full-matrix is unrun).
6. **Owner:** A2 (support A4).

## D-02 — Objective timer start + escape-window precedence (1200/600/300 s vs 300/480 s)
1. **Claim:** The 20:00 endgame clock starts at Effigy-take in KF098, but authored INI ladder (1200/600/300 s) conflicts with per-graph values (300 s Guildhall Vault / 480 s elsewhere); port precedence may start the clock at mission start or use the wrong ladder rung.
2. **Why noticed:** Player grabs Effigy and sees 19:57 (KF098) vs a 5-minute window — unwinnable or trivially long escape; wrong start = whole third act differs.
3. **Evidence:** `DefaultGame.ini` escape ladder vs per-graph rows via `tools/parse_contracts.py` / `tools/parse_tables.py`; `mission_controller.gd` timer start; KF098/KF102 (16:59); GOALS G6 "native precedence UNPROVEN".
4. **Method:** Live dump of INI + graph rows for all 16 contracts; test pinning timer value at Effigy-take event per map.
5. **NEW vs EXTENDS:** NEW (no audit ID owns timer-start/precedence; A4-03 is portal occupants only).
6. **Owner:** A2 (A1 support).

## D-03 — Guard perception truth table: sight fill/decay × light × distance × stance × disguise
1. **Claim:** Detection fill/decay (`DA_AlertnessSettings` decay 1/5/10/10 legs) is not consumed as one function of distance, light exposure, crouch, and disguise — e.g. LOSE_SIGHT 30.0 Bouncer value shipped where GuardBase=25.0 belongs.
2. **Why noticed:** Player stands in shadow crouched and is spotted (or lit mid-room and ignored) — stealth game's core fairness contract breaks silently.
3. **Evidence:** `game/src/ai/sight_model.gd`, `game/src/ai/guard_ai.gd`, `game/src/stealth/light_probe.gd`; `DA_AlertnessSettings.json:26-43`; PLAN spot-drift `guard_ai.gd:88 LOSE_SIGHT`; KF052/KF065/KF069.
4. **Method:** Static census sight_profile rows × archetype; headless test sweeping distance×exposure×stance asserting fill rate monotonic.
5. **NEW vs EXTENDS:** EXTENDS A3 §5 (movement divergence only) + missing A2-L2.
6. **Owner:** A2.

## D-04 — Noise truth table: radius × surface × gait × door × portal × weather
1. **Claim:** Footstep/verb loudness per surface and gait, closed-door attenuation, acoustic-portal basis (285 authored, 14 loaded), and weather sound-carry do not compose into the authored `DT_HearingStimProperties` radii (e.g. gramophone authored 20 m vs port 10.0 m in PLAN).
2. **Why noticed:** Sprinting on marble is silent / crouching on gravel alerts a floor away; lure tools (gramophone, truck horn 50 m) fail or over-pull — player cannot learn noise rules.
3. **Evidence:** `game/src/ai/hearing_data.gd`, `hearing_occlusion.gd`, `game/src/stealth/noise_bus.gd`, `surface_resolver.gd`; `DT_HearingStimProperties` Phonograph 2000 cm=20 m; `civilian_npc.gd:refresh_weather_sound_carry`; KF041–KF047, KF091.
4. **Method:** Census emitter radii × consumer thresholds; test placing emitter behind closed `swinging_door.gd` leaf + portal-adjacent room.
5. **NEW vs EXTENDS:** EXTENDS A5 audio-cue mapping (existence, not audibility math) + B3-29 blocking volumes.
6. **Owner:** A2 (A5 support).

## D-05 — Alarm escalation graph: local investigate → global alarm → decay/reset points
1. **Claim:** Spotted/investigate states (`SecurityEye Alerted/Spotted`, guard `escalation_profile`) propagate locally-or-globally and decay via authored paths the port may flatten into per-guard timers with no shared alarm state or reset (saferoom/stash/time).
2. **Why noticed:** One guard sees you, distant floor instantly alerts (or never does) — escape routing and KO recovery depend on alarm scope.
3. **Evidence:** `game/src/ai/guard_ai.gd` escalation, `game/src/devices/alarm_eye.gd`, `noise_alarm.gd`; A5-03 (181×2 eye states never activated); KF052, KF076.
4. **Method:** Static state-graph extraction from StateTree payloads (`game/src/ai/statetree/`) vs hand FSM; live-dump tick series (dump2 StateTree rows).
5. **NEW vs EXTENDS:** EXTENDS A5-03 + A3 §5.
6. **Owner:** A2.

## D-06 — KO → drop → respawn → recovery loop fairness
1. **Claim:** Shipped loop (5 s countdown → hold-respawn at standable saferoom pose → per-KO compass skull markers → physical loot drop away from walls → partial hold-take recovery) diverges in at least one leg: drop scatter, standable check, or marker stacking (port `☠ xN` invented per GOALS).
2. **Why noticed:** Death 5 drops five items (KF100), recovery nets £2,845 of £4,855 (KF101) — if drops embed in walls or respawn pose self-KOs, recovery is impossible and deaths cascade.
3. **Evidence:** `mission_controller.gd` respawn hold, `loot_inventory.gd`, `world_pickup.gd`, `hud.gd` KO markers; KF053–KF056, KF067–KF070, KF099–KF101; GOALS G6.
4. **Method:** Test: KO at wall/corner/stairs per map → assert drop positions standable + recoverable; capture KF055/KF101 poses.
5. **NEW vs EXTENDS:** NEW as loop audit (A4/A6 touch single legs: prompt routing A6-21, outbox A4-09).
6. **Owner:** A2 (A6 support).

## D-07 — Difficulty scaling matrix across every system (Novice/Thief/MasterThief)
1. **Claim:** Difficulty multiplies KO durations (300/180/90 s), turret intervals, alertness decay, and lock/shock values in authored data, but the port binds only some — no cross-system difficulty table exists.
2. **Why noticed:** Selecting MasterThief silently keeps Novice guard forgivingness/turret cadence — difficulty select is a no-op lie at the map table (KF007 LB Difficulty).
3. **Evidence:** `game/src/devices/security_turret.gd:_difficulty_interval`, `guard_ai.gd` KO rows, `lockpick_table.gd` (BC-14), settings/INI difficulty rows via `tools/parse_tables.py`; GOALS G5 durations.
4. **Method:** Static census: grep difficulty consumers × authored DT rows; test matrix difficulty×system constants.
5. **NEW vs EXTENDS:** NEW (B3-03 sprint semantics, A1-L3 settings parser touch edges only).
6. **Owner:** A2 (A1 support).

## D-08 — Gear roster consumer matrix: all 26 `DT_GearMetadata` rows wired end-to-end
1. **Claim:** Each tool row (charges, cooldown, duration, radius, damage) — Blackjack 40/75, zipwire refund-1-of-max-4 per full 6 s crank, slithersap 150 cm/30 s, Insult cuckoo 30 s chirp, fairy, traps — lacks a row-by-row authored-vs-consumer proof; several rows terminate at parser or stub.
2. **Why noticed:** Equipping a tool that silently does nothing (or wrong radius) is the wardrobe's core promise broken; prep choices become placebo.
3. **Evidence:** `DT_GearMetadata` via `tools/parse_tables.py`; `game/src/player/thief_character.gd`, `game/src/ui/wardrobe_ui.gd`; KF019–KF024, KF041; GOALS G2 gear list; A5-10/A5-11 (fairy/smoke legs).
4. **Method:** Census table: 26 rows × (parser emitted? consumer read? UI pip shown? effect fired?) — fail any row stopping early.
5. **NEW vs EXTENDS:** EXTENDS A5-10/A5-11/A5-39 + A2 stub (gameplay synthesis empty).
6. **Owner:** A2.

## D-09 — Stamina ledger: sprint/climb/carry drains, recovery curve, exhaustion lockout, HUD truth
1. **Claim:** Dash spends 0 (settled), but sprint drain, large-carry cap-drain (B3-06), climb drain, recovery rate, and exhaustion state follow no authored stamina table, and the HUD may not surface stamina at all.
2. **Why noticed:** Vault-climb then sprint-escape from a turret fails mid-corridor with no warning — a resource the player cannot see or plan around.
3. **Evidence:** `thief_character.gd` stamina legs, `loot_inventory.gd` carry ×0.6/×0.3, `hud.gd`; B3-03/B3-06; KF049/KF063 traversal frames; authored stamina rows in `DT_*`/`BP_Player_Base`.
4. **Method:** Drain/recovery matrix test (method × carry tier); capture HUD during exhaustion.
5. **NEW vs EXTENDS:** EXTENDS B3-03/B3-06 (single legs) into full ledger.
6. **Owner:** A2 (B3 support).

## D-10 — Damage/KO source table: baton, turret, ward, trap, lockpick shock, fall
1. **Claim:** Every damage source's amount, ticks-to-KO, and difficulty scaling (lockpick Shock 5/10/20/40 by level, 0.5 s delay) matches authored data, and KO attribution text/HUD is truthful (turret-lightning attribution unproven in KF053).
2. **Why noticed:** Three lockpick failures KO-ing (or never) changes risk calculus; misattributed KO hides which verb is lethal.
3. **Evidence:** `lockpick_table.gd`, `thrown_bottle.gd`/`security_turret.gd` projectiles, `ward_zone.gd`, `thief_character.gd` health; KF053, KF108/KF109; BC-14/B3 legs.
4. **Method:** Static census damage rows × consumers; test ticks-to-KO per source×difficulty.
5. **NEW vs EXTENDS:** NEW (BC-14 is lockpick table values, not cross-source KO math).
6. **Owner:** A2.

## D-11 — Loot route economics: value density vs risk, carry capacity, smash-vs-take tradeoff
1. **Claim:** Authored loot values per room/container, `max_slots`, large-carry penalties, and hold-take (silent) vs smash (loud) geometry swaps compose into the shipped greed-vs-escape curve (Effigy £2,500 + £1,000 bonus inside a £4,635 haul); port may flatten values or penalties.
2. **Why noticed:** Optimal route is unlearnable if a rolltop desk (£745 KF081) equals a display case (£420 KF079) in noise/max slots — heist planning evaporates.
3. **Evidence:** `game/src/interact/loot_container.gd`, `loot_inventory.gd:max_slots`, `loot_stash.gd`; `tools/parse_loot.py` outputs; KF075–KF083, KF088, KF097/KF104 totals.
4. **Method:** Census: container value/noise/slots table per map; route-cost model vs KF104 haul composition.
5. **NEW vs EXTENDS:** NEW (A1-L2 parses loot; nobody audits the designed curve).
6. **Owner:** A2 (A1 support).

## D-12 — Economy sinks/faucets & grind pacing: Black Market, calling cards, unlock gates
1. **Claim:** Purchase-deducts-cash, XP curve, level gates (calling card £750,000 at Level 25), and structured-vs-copy unlock mismatches (5 authored) form a pacing curve; port may let purchases overdraw, misprice, or gate on copy text instead of structured condition.
2. **Why noticed:** KF015 buy modal / KF013–KF014 black market — a wrong price or free £750k card breaks the only long-term Den goals; GOALS G8 states shipped gating follows structured condition.
3. **Evidence:** `game/src/ui/ledger_ui.gd`, `game/src/ui/unlock_catalog.gd`, `game/src/core/save_system.gd`, `progression.gd`; `tools/parse_tables.py` unlock rows; KF011–KF016, KF024.
4. **Method:** Ledger double-entry test (buy/equip/consume) + missions-to-Level-25 estimate at KF104 rates vs authored XP curve.
5. **NEW vs EXTENDS:** NEW (A6 covers ledger panel bounds a11y, not prices/gates).
6. **Owner:** new (economy lane; A2 support).

## D-13 — Replay variance: seed derivation, loot/patrol/weather RNG determinism and display truth
1. **Claim:** Map-table shows a read-only seed (no player seed control per GOALS G1), but loot placement, guard spawn groups, patrol offsets, and weather preset selection may derive from different/unseeded RNG in port — same displayed seed, different run.
2. **Why noticed:** Replayability claim ("new run each time") fails if RNG is static, or seed display lies — speedrun/leaderboard fairness and prep planning both depend on it. Co-op guest seed divergence compounds.
3. **Evidence:** `mission_controller.gd` seed, `guard_roster.gd`, `game/src/ui/contract_table_ui.gd` seed row, `tools/parse_loot.py` spawn pools; KF007/KF030.
4. **Method:** Determinism test: pin seed → two runs → diff loot spawns/patrol phases/weather; grep unseeded `randf` in mission spawn paths.
5. **NEW vs EXTENDS:** NEW (A4-05 slip-puddle seed race is a single-site instance).
6. **Owner:** A2 (B4 support for guest divergence).

## D-14 — Patrol schedule graphs: period, dwell, revisit interval, corridor coverage overlap
1. **Claim:** Authored SpawnGroup patrol routes have periods/dwells/revisit gaps guards actually follow; port steering (A3) may move guards along links without authored schedule timing, opening permanent blind corridors or double-cover.
2. **Why noticed:** Player learns "guard passes every ~40 s" from KF036–KF064 pacing; schedule drift makes timed crossings luck.
3. **Evidence:** `game/src/ai/guard_roster.gd`, `guard_placement.gd`, `nav_steering.gd`; SpawnGroup rows via `tools/parse_tables.py`; A3 §2 link census (78/60/4).
4. **Method:** Extract route graphs per map; headless sim measuring revisit interval + coverage holes vs authored waypoints/dwells.
5. **NEW vs EXTENDS:** EXTENDS A3 (bake/links/steering) into schedule-timing layer.
6. **Owner:** A3 (A2 support).

## D-15 — Reaction-role contention & downed-body discovery escalation
1. **Claim:** `reaction_roles.gd` investigator/chaser claims release cleanly on KO/reset, and a second guard/civilian discovering a downed body escalates (`_downed_body_event_id` in guard_ai) instead of two guards claiming one clue or ignoring bodies forever.
2. **Why noticed:** Stacking two investigators on one noise wastes patrol coverage; walking past a KO'd colleague unbothered (or instant party alert) breaks stealth logic player reads.
3. **Evidence:** `game/src/ai/reaction_roles.gd`, `guard_ai.gd:_downed_body_event_id`, `guard_carried_item.gd`; GOALS G5 role claims; KF052/KF065.
4. **Method:** Static claim/release audit + two-guard scenario test (noise event, body event).
5. **NEW vs EXTENDS:** EXTENDS A3 §5 guard divergences.
6. **Owner:** A2 (A3 support).

## D-16 — Enemy archetype stat sheets: GuardBase/Bouncer/Enforcer/Hauntstable × role
1. **Claim:** Per-archetype sight/hearing/speed/KO/resistance rows and Chaser/Ranged/Investigator role assignment (Melee = 1.0 m branch, not role) differ in authored data; port may run Bouncer numbers on GuardBase (LOSE_SIGHT precedent) and never request Enforcer/Hauntstable VO (A5-19: 344/645 lines unmapped).
2. **Why noticed:** Every guard feels identical; Hauntstable safe-room silhouette (KF069) with red-eye bowler is a distinct threat the player must read differently.
3. **Evidence:** `guard_roster.gd`, `sight_model.gd`, `ranged_attack.gd`, `vo_director.gd` speaker triples (76); `tools/parse_tables.py` guard DTs; KF052/KF069.
4. **Method:** Census archetype×stat table from DT rows vs consumer defaults; grep speaker request sites.
5. **NEW vs EXTENDS:** EXTENDS A5-19 (VO orphans) + A3 §5.
6. **Owner:** A2.

## D-17 — Turret counterplay windows: fire interval, target leading, dormant wake, ground-pool tell
1. **Claim:** Turret fairness = authored `_fireRate` (live CDO 0.5 native / 1.0 travelled — proof census H1–H6), `_targetLeadingAmount` 0.5/0.33, dormant `180_Triggered` wake via plates/beams, and ground-pool spotlight tell; port constants (22/110/0.33 tracking absent per PLAN) may make crossing windows impossible or free.
2. **Why noticed:** KF050 warm-white idle → KF051 pink-red immediate fire; if lead/interval wrong, sprint-crossing a beam is either death or cheese.
3. **Evidence:** `game/src/devices/security_turret.gd`, `turret_projectile.gd`, `pressure_plate.gd`, `security_beam.gd`; `BP_SecurityTurret.json:6488/:6509` 5.0/5.0; dump2 H1–H6; KF050/KF051/KF061.
4. **Method:** Live-dump CDO field re-read + crossing-window sim per turret variant (ground/ceiling KF072).
5. **NEW vs EXTENDS:** EXTENDS A5-02 (emission stubs) into timing/fairness layer.
6. **Owner:** A2.

## D-18 — Ward/trap counterplay readability: Slow stacking, Blocker, OneWayBarrier, player traps
1. **Claim:** `BP_WardZone_Slow` 0.25×/6 s stacking is authored-UNPROVEN yet player-feel stackable, `Blocker` is solid, vine doors are separate `BP_OneWayBarrier` sharing triggers, and player-placed JawTrap/DoorWard/Atlantic traps have ownership semantics — port timers/HUD-absence (no shipped icon) may mislead.
2. **Why noticed:** KF071–KF076/KF084: ward KO at £0 haul — if slow stacks invisibly to 0.06×, escape is silently deleted.
3. **Evidence:** `game/src/devices/ward_zone.gd`, `vine_lock.gd`; `tools/parse_tables.py` detector graph (6,005 edges); KF071/KF072/KF084/KF089.
4. **Method:** Census ward variants × trigger graph; test overlapping Slow zones asserting speed multiplier per authored stacking rule (or impossibility record).
5. **NEW vs EXTENDS:** EXTENDS A2-L3/A1-L4 device census into player-facing rules.
6. **Owner:** A2.

## D-19 — Disguise rules: Glamour integrity, Chameleon thief ≠ disguise tool, bump/talk breaks
1. **Claim:** Glamour disguise integrity decay, bump-proximity break conditions, and guard sight checks vs disguise are authored per-tool rows; Chameleon (Contract-3 unlockable thief) is a separate identity — port may conflate them or give disguise permanent free pass.
2. **Why noticed:** Disguise is a headline stealth verb (GOALS G2 gear list); if guards never check it, one toggle deletes the game; if it breaks on any proximity, it's a trap purchase.
3. **Evidence:** `DT_GearMetadata` Glamour row, `thief_character.gd` thief selection, `sight_model.gd` disguise factor, `guard_ai.gd` bump reactions; KF018/KF023 wardrobe frames.
4. **Method:** Census disguise rows; test sight-fill with disguise on/off × distance × bump event.
5. **NEW vs EXTENDS:** NEW (no audit ID names Glamour integrity; B3-02 is Chameleon capsule only).
6. **Owner:** A2.

## D-20 — Civilian system: witness alert, flee/EQS, clue-giving, crowd blocking
1. **Claim:** Civilian spawners exist in Guildhall/Old Manor with a 73-state authored tree (TriggerFlee/Flee subtrees, EQS flee points, clue-giving) — none observed in reference clip — and port may omit witness→guard alerting, making civilians pure decoration or accidental blockers.
2. **Why noticed:** A civilian watching a takedown and doing nothing (or fleeing through a locked door) breaks world logic; clue-giving civilians are a designed intel verb.
3. **Evidence:** `game/src/ai/civilian_npc.gd` (798 lines, BC-29/BC-88 FIX legs), StateTree payloads, `tools/parse_tables.py` spawner rows; GOALS G5 UNOBSERVED note.
4. **Method:** Static census civilian states/events consumed vs payload; scenario test: crime in civilian sight → guard alert assertion.
5. **NEW vs EXTENDS:** EXTENDS A3 §5 civilian movement divergence into cognition/witness layer.
6. **Owner:** A2 (A3 support).

## D-21 — Hold/interrupt verb timing census: take, smash, lockpick, vault, stash, door
1. **Claim:** Every hold-to-X verb has authored duration + interrupt rules (move/damage/cancel), e.g. lockpick 0.5 s shock delay, stash confirm `[X] TO DEPOSIT ALL`, door swing; port hold times or ESC-cancel fall-through (KF108 lockpick cancel) drift per verb.
2. **Why noticed:** Hold durations are the risk dial for each loot tier; a 0.1 s vs 2 s take on a display case decides whether a guard patrol interval is safe.
3. **Evidence:** `game/src/interact/loot_container.gd`, `lockpick_table.gd`, `swinging_door.gd`, `loot_stash.gd`, `vault_door.gd`; `DT_*` hold rows via parsers; KF078–KF083, KF095/KF096, KF108.
4. **Method:** Census hold/interrupt table per interactable class; test cancel-during-hold (damage, ESC, move) per verb.
5. **NEW vs EXTENDS:** EXTENDS A4-07 (lockpick freed-actor race) + A6-23 `[HOLD]` hand-roll.
6. **Owner:** A2 (B2 support).

## D-22 — Throwable verbs: smoke, bottle, slithersap, fairy arcs, landing noise, charges
1. **Claim:** Throw velocity/gravity/arc, landing stimulus radius, and charge costs per throwable match authored curves (smoke plume sight-block translucent-at-range; bottle KF091 carry-drop `LT/RMB`), while smoke Niagara system itself is unported (A5-11).
2. **Why noticed:** A lure bottle that lands silent/short teaches wrong placement; smoke that doesn't block sight inside plume deletes a core verb (KF041/KF042).
3. **Evidence:** `game/src/player/smoke_projectile.gd`, `slithersap_projectile.gd`, `pickpocket_fairy.gd`, `game/src/interact/thrown_bottle.gd`; gear DT rows; KF041/KF042/KF091.
4. **Method:** Projectile param census vs DT/curve rows; throw-test measuring landing point + guard investigate response.
5. **NEW vs EXTENDS:** EXTENDS A5-11 + A5-39/A5-40 fairy legs.
6. **Owner:** A2 (A5 support).

## D-23 — Traversal tech & clips: zipwire anchors, dash/dodge cancels, ward-through, astral exits
1. **Claim:** Zipwire centre-ray validation (3–20 m, no floor/below/blocking-volume, KF049 flicker), dash/dodge cancel windows, and astral through-door rules gate authored tech; port anchor acceptance invented (B3-18) may permit through-wall anchors/clips that trivialize routes — or reject shipped-valid pillar anchors.
2. **Why noticed:** Speedrun/tech identity of a stealth game lives here; an illegal anchor deletes a floor of level design, a rejected legal one strands the player mid-route.
3. **Evidence:** `thief_character.gd` zipwire/dash/dodge/astral, `level_loader.gd` anchor data; B3-17/B3-18/B3-13; KF049/KF066; GOALS G2 zipwire spec.
4. **Method:** Anchor-acceptance matrix test (blocked/floor/range edge cases); dash-cancel timing probe.
5. **NEW vs EXTENDS:** EXTENDS B3-17/B3-18/B3-13 (values) into exploit/tech classification.
6. **Owner:** B3 (A2 support).

## D-24 — Traversal fail/softlock states: hanging strand, mantle gaps, climb-down points, KO-in-astral
1. **Claim:** Every traversal verb has a fail state (zipwire detach strand, mantle ledge miss, ClimbDown placed points absent B3-22, astral exit on downed/KO) that returns the player to standable ground; port may strand hanging or drop through floors.
2. **Why noticed:** Softlock = run deleted without KO; KF063 window entry / KF064 billiard interior depend on mantle correctness at exact ledges.
3. **Evidence:** `thief_character.gd`, `game/src/core/level_loader.gd` climb points; B3-15/B3-22; KF049/KF055/KF063.
4. **Method:** Fail-state enumeration per verb × geometry case; headless strand/drop tests at authored ledges.
5. **NEW vs EXTENDS:** EXTENDS B3-15/B3-22.
6. **Owner:** B3.

## D-25 — Interact prompt truth: range/angle/occlusion gating and denial feedback
1. **Claim:** Prompts appear only in authored range/angle/LOS and denial cases speak (`Already Have Key` KF047 repeat pickpocket, `INVENTORY FULL`, `Ammo-Full` briefcase, `Requires Vault Key` KF082); port gaze-proxy prompts (A6-25 map tokens) may prompt through walls or stay silent on denial.
2. **Why noticed:** Prompt is the only affordance language; false prompts waste holds, missing denial feedback reads as bug.
3. **Evidence:** `game/src/interact/*.gd` get_interact_prompt legs, `hud.gd` prompt rendering; KF047/KF082/KF109; A6-21/A6-25/A6-29.
4. **Method:** Prompt-distance/angle matrix test per interactable class; capture denial toasts.
5. **NEW vs EXTENDS:** EXTENDS A6-29 (presentation) into gating semantics.
6. **Owner:** A6 (A2 support).

## D-26 — HUD signal truth at decision moment: light gem sector/lag, alert fan, noise arcs, compass
1. **Claim:** Shadow gem (sector size = exposure 0–95%, angle = light direction, blue/cream, violet frame), crimson 3-bar alert fan (`?`→`!` refuted), red noise arcs only when loud, and compass POI bearing/verticality arrows report live state without lag/invention (permanent resting brackets invented per GOALS).
2. **Why noticed:** HUD is the stealth feedback loop — a lagging gem sector gets the player KO'd while "hidden"; invented brackets train false reads.
3. **Evidence:** `game/src/stealth/light_probe.gd`, `game/src/ui/hud.gd`, `status_icon.gd`; KF052/KF065/KF102; GOALS G2/G6.
4. **Method:** Capture HUD at controlled exposure/noise steps vs probe values; static census invented HUD constants.
5. **NEW vs EXTENDS:** EXTENDS A6 (routing/panels) + A5-47 silhouette legs — semantics unrun.
6. **Owner:** A6.

## D-27 — Wayfinding switches: objective change → exit floor, TAB map AUTO floors, vault `???`, saferoom icon
1. **Claim:** When Effigy is taken, guidance switches to `2ND FLOOR EXIT` (KF098/KF102); TAB parchment shows AUTO floor rail (Guildhall/Rooftop/Second/First/Basement), unknown-vault `???`, clue back-flip — port floor auto-selection and marker reveal rules match authored map data.
2. **Why noticed:** Getting lost post-Effigy with a 16:59 timer is the intended climax tension; wrong floor rail = player searches the wrong storey while clock burns.
3. **Evidence:** `game/src/ui/map_clues_overlay.gd`, `map_boundaries.gd`, `hud.gd` compass POIs; KF034/KF035 saferoom house icon, KF037–KF039, KF092; GOALS G3 map spec.
4. **Method:** Capture map at each floor + pre/post-Effigy; census `BP_MapNode` marker reveal vs clue ownership.
5. **NEW vs EXTENDS:** EXTENDS A6-25 (gaze-proxy tokens) into reveal/floor logic.
6. **Owner:** A6.

## D-28 — Ping wheel semantics: QUESTION/X/ALERT, world-ping persistence, TTL, through-wall rules
1. **Claim:** 3-sector ping wheel (triangle selector, persistent world pings) has authored duration (PLAN drift: port TTL 15.0 ≠ authored 5.0 at `hud.gd:6326`) and placement/persistence semantics in solo and co-op.
2. **Why noticed:** A 3×-too-long ping clutters routes; missing/wrong ping meaning in co-op removes the only non-voice coordination verb (KF040).
3. **Evidence:** `game/src/ui/ping_radial_ui.gd`, `hud.gd` ping TTL; KF040; PLAN §0 spot-drift ping TTL.
4. **Method:** Static TTL/lifetime census; capture ping lifecycle solo.
5. **NEW vs EXTENDS:** NEW (no audit ID owns ping lifetime; PLAN flags drift only).
6. **Owner:** A6 (B4 support).

## D-29 — Co-op player-facing asymmetry matrix (design layer above replication)
1. **Claim:** Shipped co-op intent — shared vs per-player loot/key ownership, shared alarm, KO→spectate (KF103 black transition), prep READY sync, host-loss — forms player-visible rules; port replication gaps (B4-03: 5 vs ~44 RPCs) mean guest/host literally play different missions.
2. **Why noticed:** Guest pickpockets Vault Key: who can open KF095 vault? If rules undefined, co-op runs desync into softlocks; GOALS declares online co-op out-of-scope non-goal, so shipped-intent vs offline-guard needs an impossibility record either way.
3. **Evidence:** `game/src/core/net_manager.gd`, `hud.gd` spectate, `mission_controller.gd`; KF008/KF009/KF103; B4-01…B4-10; GOALS Explicit Non-Goals.
4. **Method:** Rule matrix per shared object (loot/key/alarm/KO/loot-drop) × authority; two-instance headless test where feasible.
5. **NEW vs EXTENDS:** EXTENDS B4-03/B4-07/B4-10 (technical) into design-rule layer.
6. **Owner:** B4.

## D-30 — Prep→launch state machine under cancel/ready spam (single-reset entry)
1. **Claim:** Map-confirm (`[A] PREPARE`) → prep card READY/UNREADY (`[X]`, KF030/KF031) → countdown → loading → briefing (KF033) → saferoom entry happens exactly once; ready-toggle/cancel spam or double-launch (A4-08) must not double-charge, double-enter, or strand at briefing.
2. **Why noticed:** Every run passes this gate; a double mission-entry or lost countdown reads as crash/hang before play starts.
3. **Evidence:** `mission_prep_ui.gd`, `mission_controller.gd`, `loading_screen.gd`; A4-08, A6-33 countdown digit; KF029–KF033.
4. **Method:** State-machine trace + spam test (toggle ready ×N, cancel at each gate) asserting single entry + ledger unchanged.
5. **NEW vs EXTENDS:** EXTENDS A4-08 + A6-07/A6-19 ESC legs.
6. **Owner:** A2 (A6 support).

## D-31 — Contract roster completeness: 16 orders × type/item/timer/enemies in UI
1. **Claim:** All 16 shipped contracts (Guildhall ×8, Old Manor ×7, Den ×1 empty-Map; `Main.15` ContractOrder=0 producer-repaired; Vault Heist + Warburg Effigy row shown Contract Inactive in reference) render correct type, target item, exit timer, and difficulty in prep; `Contract Inactive` state semantics match map-table data.
2. **Why noticed:** Picking a contract and getting wrong mission type/item (KF030 prep card) breaks the loop's first step; inactive-row rendering confuses the whole roster.
3. **Evidence:** `tools/parse_contracts.py`, `game/data/generated/` contracts output, `contract_table_ui.gd`, `mission_prep_ui.gd`; KF007/KF010/KF030; GOALS G1.
4. **Method:** Census 16 rows producer→UI; capture each prep card vs authored row.
5. **NEW vs EXTENDS:** EXTENDS A1-L2 (contracts parser) into presentation/roster layer.
6. **Owner:** A1 (A6 support).

## D-32 — Map-table controls reachability: LB Difficulty / Y Mode / read-only seed, per map animation
1. **Claim:** Difficulty/mode toggles at the map table (LB/Y) and per-map table animations work on all maps, seed is display-only; port may wire toggles to one map or allow seed editing that desyncs D-13 derivation.
2. **Why noticed:** KF007–KF010 flow is the front door; a dead toggle on Old Manor reads as broken save/progression.
3. **Evidence:** `contract_table_ui.gd`, `thieves_den_hub.gd` map table; KF007–KF010; GOALS G1/G8.
4. **Method:** Input-walk test per map (toggle each control, observe prep card change).
5. **NEW vs EXTENDS:** EXTENDS A6 map-table legs (A6-25 tokens) — control reachability unrun.
6. **Owner:** A6.

## D-33 — Loadout enforcement snapshot: 1 Primary + 2 Secondary + Movement, Vistara overlay, swap points
1. **Claim:** Settled loadout (1P+2S+MovementAbility; Vistara toggle overlay unswappable slot 4; tool indices 0/1/2 with slot3=index2) is validated at prep, snapshotted at mission start, and swap-denied in-mission (except authored points) — port validation/snapshot legs may leak wardrobe edits into live runs.
2. **Why noticed:** KF018–KF024 wardrobe promises slots `1 Zipwire / 2 Smoke / 3 empty / 4 Vistara (unswappable)`; mid-mission swap or vanished Vistara breaks build identity.
3. **Evidence:** `wardrobe_ui.gd`, `unlock_catalog.gd`, `input_actions.gd` tool_4/tool_5 legs (B2-10/B2-35), `thief_character.gd` equip; KF018–KF022.
4. **Method:** Validation matrix test (illegal loadouts); snapshot test (edit wardrobe mid-mission → assert no effect).
5. **NEW vs EXTENDS:** EXTENDS B2-03/B2-35 (bind legs) + A6-14 panel bounds.
6. **Owner:** A2 (A6 support).

## D-34 — Thief identity: Spider/Chameleon stat asymmetry & unlock gating (Contract 3)
1. **Claim:** Each thief (Spider base; Chameleon Contract-3 unlock) has authored capsule/eye/speed/stamina deltas (B3-02: Chameleon uses Spider capsule/eyes) and FP viewmodel differences; selection persists and gates correctly.
2. **Why noticed:** Choosing a thief is a build choice; identical stats make wardrobe selection cosmetic-only — or a wrong capsule clips doorways (KF063 entries).
3. **Evidence:** `thief_character.gd`, `wardrobe_ui.gd`, `unlock_catalog.gd`; thief DT rows via `tools/parse_tables.py`; B3-02; KF018/KF023.
4. **Method:** Stat-sheet census per thief × DT row; doorway-fit test per capsule.
5. **NEW vs EXTENDS:** EXTENDS B3-02 (capsule leg only).
6. **Owner:** B3 (A2 support).

## D-35 — FTUE teaching order & deviation recovery (step graph, retry/skip semantics)
1. **Claim:** Tutorial steps teach in authored dependency order (Den sequence steps 1–10 incl. loader step 1 / Complete step 10 per A6-01) with prompts timed to player position, and deviating (wrong order, skipping room) recovers rather than deadlocking `ftue_state`.
2. **Why noticed:** A6-01/A6-02: fresh profiles can never unlock Play — FTUE is the gate to the whole game; wrong order softlocks first-run players.
3. **Evidence:** `game/src/ui/tutorial_ui.gd`, `tutorial_text.gd`, `game_state.gd` ftue_state transitions; dump2 tutorial step-graph decode (HEAD 4acab3c2 commit); KF034 alley prompts; A6-01…A6-04.
4. **Method:** Step-graph extraction vs authored steps; deviation tests (skip station, out-of-order interact) asserting progression.
5. **NEW vs EXTENDS:** EXTENDS A6-01/A6-02/A6-03/A6-04 (absence) into order/recovery semantics.
6. **Owner:** A6 (A2 support).

## D-36 — Den station loop census: gramophone, ledger, telescope, trunk, deco wall (KF004–KF024)
1. **Claim:** Each Den interactable station has authored prompt verb + effect (gramophone play/stop layers A5-21, ledger journal/black-market KF011–KF015, telescope cheese-moon KF016/KF017, trunk chalice KF006, inventory-driven deco manager wall A6-13 vs port EXPANSION stand-in).
2. **Why noticed:** Den is the meta hub between runs; dead stations (gramophone Stop stubbed) make the hub feel broken within the first minute (KF005).
3. **Evidence:** `game/src/missions/thieves_den_hub.gd`, `den_interactables/den_ledger_area.gd`, `safe_room_dressing.gd`; KF004–KF024; A5-21, A6-13.
4. **Method:** Station-by-station prompt/effect census table; capture each prompt pose.
5. **NEW vs EXTENDS:** EXTENDS A6-13 + A5-21.
6. **Owner:** A6.

## D-37 — Takedown/body loop: prompt→KO duration→key drop→body discovery→carry(#412 fragments)
1. **Claim:** Guard takedown prompt (KF043) KOs for difficulty duration (300/180/90 s; civilian 60 s), drops carried key/loot (`guard_carried_item.gd`, zero-provenance), and body-carry fragments (`PromptCarryBody`/`GA_CarryTargetThrow`/drag montage, #412) are either implemented or impossibility-recorded — not half-wired.
2. **Why noticed:** Takedown is the primary stealth verb; KF047 Already-Have-Key and KF094 parlor guard vault-key depend on drop rules being exact.
3. **Evidence:** `guard_ai.gd`, `guard_carried_item.gd`, `thief_character.gd` melee; A5-33 carry montage absent, A5-41 belt-key billboard; KF043/KF047/KF094; GOALS G2 #412 record.
4. **Method:** Takedown matrix test (difficulty×archetype×key-carrier) asserting duration/drop; dump census for carry classes.
5. **NEW vs EXTENDS:** EXTENDS A5-33/A5-41 + D-15 body discovery.
6. **Owner:** A2.

## D-38 — Weather-as-difficulty matrix: 16 presets × sight range × sound carry × selection UI
1. **Claim:** Sixteen shipped presets (incl. BloodMoon/DuskStormy) couple visibility and sound-carry (`refresh_weather_sound_carry`), per-persistent `PresetOverrides` route per map (Guildhall `gloomy` is port-inferred — zero authored overrides), and MatchSettings/time-of-day selection reachability is UNPROVEN.
2. **Why noticed:** Rain/fog should mask footsteps and shrink sight — if weather is visual-only, planning around KF046/KF059 outdoor legs is fiction.
3. **Evidence:** `game/src/core/weather_profile.gd`, `hearing_data.gd`, `civilian_npc.gd`; `tools/parse_weather.py` preset_source; GOALS G7; A7 §5 weather ownership (visual).
4. **Method:** Preset×(sight,sound-carry) census; test whether prep/weather row can select presets beyond level data.
5. **NEW vs EXTENDS:** EXTENDS A7 §5/L5 (visual ownership) into gameplay coupling.
6. **Owner:** A2 (A7 support).

## D-39 — Light-as-gameplay consumption: lanterns, wards, spotlights feeding sight_model
1. **Claim:** Toggling lanterns (`toggleable_lantern.gd`), entering ward zones (purple KF074/KF087/KF093), and searchlight cones change guard sight fill via `light_probe` exposure — visual lighting parity (A7) does not prove gameplay consumption.
2. **Why noticed:** Turning off a lantern is a canonical stealth verb; if guards ignore it, light/shadow play (whole gem system) is theatre.
3. **Evidence:** `game/src/interact/toggleable_lantern.gd`, `light_probe.gd`, `sight_model.gd`, ward visuals in `ward_zone.gd`; KF050/KF060/KF074/KF087.
4. **Method:** Test lantern on/off + ward entry measuring sight fill delta per guard profile.
5. **NEW vs EXTENDS:** EXTENDS A7 L4 lighting allocation (visual) — gameplay leg NEW.
6. **Owner:** A2 (A7 support).

## D-40 — Spatial audio fairness: VO/RTPC attenuation vs hearing radius, rain masking, turret hum direction
1. **Claim:** Guard VO barks, footstep surfaces, turret hum, and alarm loops attenuate/direct with authored RTPC/attenuation curves (23 unnamed covering 1,580 events) so players can localize threats at the radius guards actually hear them.
2. **Why noticed:** Audio is the off-screen threat channel (KF042 smoke plume, KF046 street); wrong attenuation = guard hears you before you hear guard — feels unfair, not hard.
3. **Evidence:** `game/src/core/audio_wwise.gd`, `audio_control.gd`, `vo_director.gd`; Wwise bank census in GOALS G9; A5-16 subtitles stub, A5-20 room beds.
4. **Method:** Attenuation-curve census vs `hearing_data.gd` radii; capture loudness at authored hearing boundary distances.
5. **NEW vs EXTENDS:** EXTENDS A5-16/A5-20 (mapping existence) into spatial audibility.
6. **Owner:** A5 (A2 support).

## D-41 — Animation-lock windows as gameplay timing: takedown, lockpick shock, vault opening, crank
1. **Claim:** Montage lengths define lock/invulnerability windows (takedown, lockpick 0.5 s shock delay, vault door leaf collision timing KF095/KF096, zipwire 6 s crank→refund) — with AnimBP/root-motion unported (A5-27/A5-28), port timers may expose or protect the player differently.
2. **Why noticed:** Getting hit during a takedown you already committed (or walking through a half-open vault) is a fairness bug players blame on hitboxes.
3. **Evidence:** `game/src/core/animation_library.gd`, `thief_character.gd`, `vault_door.gd`, `swinging_door.gd`; A5-27…A5-36; KF043/KF095/KF108.
4. **Method:** Window table: authored montage duration vs port lock timer vs collision-open time per verb.
5. **NEW vs EXTENDS:** EXTENDS A5-27…A5-36 (absence) into timing-window consequences.
6. **Owner:** A5 (A2 support).

## D-42 — Camera feel truth: FOV 54.54°, sprint/dash kick, zipwire sway, KO/astral/spectate targets
1. **Claim:** Authored FOV and camera curves (sprint widening, zipwire hang, KO fall, astral exit, spectate target) match port; `FOVScaling` mouse modifier dropped (B2-31) and spectate binds no camera target (B4-07) are known holes — remaining curve legs unmeasured.
2. **Why noticed:** FOV kick is speed feedback; wrong KO/zipwire camera induces motion sickness and hides the threat that downed you (KF053/KF066).
3. **Evidence:** `FOV` in `DefaultGame.ini`/settings rows, `thief_character.gd` camera, `hud.gd` spectate; B2-31, B4-07; KF049/KF053/KF103.
4. **Method:** FOV curve census (INI rows); capture sprint/zipwire/KO camera at matched poses vs KF.
5. **NEW vs EXTENDS:** EXTENDS B2-31 + B4-07.
6. **Owner:** A2 (B2 support).

## D-43 — Streaming-hitch fairness at thresholds: doors, portals, saferoom, ward zones
1. **Claim:** Section/collider/nav readiness at door thresholds and escape portal (FTUE collider raise measured B5-05; `nav_runtime.wait_ready` A4-02) never gaps collision/perception for a frame — a hitch that drops a guard or player through a threshold is an unfair KO, not a perf nit.
2. **Why noticed:** KF036 gate approach / KF102 portal entry / KF068 saferoom-disperse all hinge on loaded geometry at the exact crossing moment.
3. **Evidence:** `game/src/core/level_loader.gd`, `escape_gate.gd`, `nav_runtime.gd`; B5-05, A4-02/A4-03, A3 §4 bake failures.
4. **Method:** Live capture crossing each threshold type measuring collider/nav-ready timestamps vs player entry.
5. **NEW vs EXTENDS:** EXTENDS B5-05 + A4-02/A4-03 into fairness framing.
6. **Owner:** A3 (B5 support).

## D-44 — Save/payout fault-injection: crash/quit at each bank step must not dupe or lose
1. **Claim:** Between staging write, bank, XP row, contract row (A4-09/A4-10 outbox legs), a crash/quit-to-menu/kill at any steppoint yields exactly-once payout — including deliberate player duplication via stash-confirm cancel loops (KF083) and black-market refund paths.
2. **Why noticed:** Duplication inflates the £750k calling-card economy (D-12); loss deletes a 37-minute run's haul (KF104). Both are save-integrity exploits a player can find by pulling the plug.
3. **Evidence:** `game_state.gd` outbox, `save_system.gd`, `loot_stash.gd` confirm, `ledger_ui.gd` buy; A4-09…A4-11; KF083/KF104.
4. **Method:** Fault-injection test matrix: kill at each persistence steppoint × {stash, buy, XP, contract} asserting ledger invariants.
5. **NEW vs EXTENDS:** EXTENDS A4-09/A4-10/A4-11 (static) into adversarial sequence audit.
6. **Owner:** A4.

## D-45 — Perceptual accessibility: color-only channels, hold-vs-toggle, subtitles, text scaling
1. **Claim:** Sole-carrier color meanings (Vistara red/gold/green categories, turret warm-white→pink-red KF050/KF051, gem blue/cream, alert fan) have non-color redundancy or authored alternatives; hold-to-interact vs toggle, subtitle display (A5-16 zero listeners), and 720p text scaling (A6-15) are playable without deficit in any single channel.
2. **Why noticed:** Colorblind players cannot read turret state or Vistara categories — shipped Xbox glyph sheet exists but PS/DualSense set absent (B2-16 faithful) — accessibility surface beyond bindings is unaudited.
3. **Evidence:** `xray_overlay.gd`, `security_turret.gd` state colors, `hud.gd` gem, `settings_ui.gd`; B2-16/B2-18, A5-16, A6-15; KF025–KF027 settings frames.
4. **Method:** Channel census: every HUD/world state signal × redundant cues; settings-row census vs INI assist rows.
5. **NEW vs EXTENDS:** NEW lane (B2 covers bindings/glyphs; perceptual channels unowned).
6. **Owner:** new (accessibility; B2/A6 support).

## D-46 — Settings-as-gameplay advantage bounds: authored FOV/sensitivity/invert ranges vs shipped sliders
1. **Claim:** Settings rows that change gameplay (FOV range, sensitivity unit B2-32, inverted axes) stay within authored bounds; port sliders may allow FOV/speed advantages shipped players lacked (authored `FOVScaling` dropped B2-31).
2. **Why noticed:** 120° FOV or extreme sensitivity trivializes peripheral guard patrols (D-14) — a settings menu is a difficulty menu.
3. **Evidence:** `DefaultGame.ini` settings rows, `settings_ui.gd`, `input_actions.gd`; B2-31/B2-32; KF025 general settings.
4. **Method:** Census authored ranges vs slider clamps per row; peripheral-detection test at extremes.
5. **NEW vs EXTENDS:** EXTENDS B2-31/B2-32.
6. **Owner:** B2.

## D-47 — Platform surface census: Steamworks/achievements/rich-presence/screenshot-overlay behavior
1. **Claim:** If shipped build exposes Steamworks classes/achievement rows/rich presence (dump `Steam*`/`Achievement*` GUClasses), port has an impossibility record or a consumer; overlay/screenshot focus-loss pause behavior (B2-21) matches shipped handling.
2. **Why noticed:** Achievements are progression goals for some players; focus-loss without pause (alt-tab to screenshot) gets players KO'd — platform surface is part of feel.
3. **Evidence:** Dump GU class census (`tools/re/offline_dump/`, proof census FNamePool 6,279 UClasses), `export_presets.cfg`; B2-21 focus-loss; B7 build audit.
4. **Method:** Static census dump headers for Steamworks/achievement classes; if absent, file negative-proof record.
5. **NEW vs EXTENDS:** NEW (GOALS non-goal covers matchmaking only; achievements unexamined).
6. **Owner:** new (platform; B7 support).

## D-48 — Mobile/touch surface: shipped mode or EXPANSION, HUD occlusion of stealth info
1. **Claim:** `mobile_touch_ui.gd`/`mobile_profile.gd`/`prepare_mobile_project.py` touch controls and perf downgrade tiers (B5-02: authored 5 levels vs port 3+custom) either map to authored touch contexts or are registered EXPANSION; touch buttons must not occlude gem/compass/prompts.
2. **Why noticed:** If touch is a shipped surface, occluded light-gem = unplayable stealth; if expansion, it needs the label + perf budget honesty.
3. **Evidence:** `game/src/ui/mobile_touch_ui.gd`, `game/src/core/mobile_profile.gd`, `game/src/core/perf_profile.gd`; B5-02; authored input contexts via `tools/parse_tables.py`.
4. **Method:** Census authored mobile contexts vs port touch map; capture touch HUD at 720p.
5. **NEW vs EXTENDS:** EXTENDS B5-02.
6. **Owner:** new (platform; B5 support).

## D-49 — XP breakdown formula reconstruction: KF104–KF106 rows from haul components
1. **Claim:** Post-match Page 2 (XP BREAKDOWN, KF105/KF106: level/XP bar, inapplicable rows blank, no Time row) computes XP from loot/objective components summing to KF105's 244 on the £4,635 haul — port row formulas (blank-row rules included) match authored progression curves.
2. **Why noticed:** XP is the long-term faucet (D-12); a mis-summed row silently re-prices every unlock gate and calling card.
3. **Evidence:** `game/src/ui/post_match_ui.gd`, `progression.gd`, `progression_ui.gd`; `Progression` curves via `tools/parse_tables.py`; KF104–KF106; GOALS G6/G10.
4. **Method:** Row-by-row formula census; replay KF104 haul vector through port formula asserting 244.
5. **NEW vs EXTENDS:** EXTENDS A4-10 (XP row has no outbox) into formula correctness.
6. **Owner:** A2 (A6 support).

## D-50 — Door-as-stealth-verb fairness: swing direction, noise delay, lock exclusions, guard path timing
1. **Claim:** Swinging-door leaf swing/noise, lockpick exclusion lists (`lockpick_table.gd`/`unpickable_exclusions` in swinging_door), French-door standing entry (KF063, no window-mantle), and door-link guard pathing (A3 §3) compose so doors are predictable verbs, not random detection events.
2. **Why noticed:** Opening a door toward a guard currently hearing it at t=0 vs authored swing delay decides dozens of encounters; lock-excluded doors (safe/vault variants) are instant progression blockers if mislisted.
3. **Evidence:** `game/src/interact/swinging_door.gd` (1,116 lines, BC-14/BC-40/BC-94/BC-131 legs), `lockpick_table.gd`; KF063/KF076/KF095; A3 §3 door links, B3-29.
4. **Method:** Door census: exclusion list vs authored rows; swing-noise timing test vs hearing threshold.
5. **NEW vs EXTENDS:** EXTENDS A3 §3 + B3-29 (collision blocking) into verb-timing layer.
6. **Owner:** A2 (A3 support).

---

## Coverage note (deliberately not re-proposed)
Material binding/score floors (A7), parser fail-closed legs (A1), race guards (A4),
input contexts/glyphs/rebind persistence (B2), capsule/mantle/zipwire values (B3-01…B3-31),
replication transport (B4-01…B4-10), texture/draw budgets (B5), locale completeness (B6),
export/CI pins (B7), path containment (B8), Niagara firing existence (A5-01…A5-14),
string routing (A6-05/A6-11/B6) — all have live audit IDs; above ideas extend their
*player-facing semantics* only where named.
