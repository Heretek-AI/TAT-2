# Audit3 — AI Perception / Combat (C7, cycle4 correctness)

- Date/HEAD: 2026-12-11, `4acab3c2` (`git rev-parse HEAD` verified by C7 lead + all 3 leaves; dirty tree preserved, nothing edited except this file).
- Mode: **READ-ONLY static audit** (dump + generated data + port code + tests). No Godot/UE run this pass — all runtime behaviour *not verified live*.
- Leaves: L1 sight/light · L2 hearing/reaction/propagation · L3 combat/search/disguise. Lead: §4 targeting + synthesis.
- Ground truth: Steam dumps `extracted/json/AI/**` (`AIC_*`, `DT_HearingStimProperties`, `DT_ReactionEvents`, `DA_DetectionSettings`, `DA_PerceptionSharedConfig_*`, `ST_Guard` + subtrees, `EQS_*`, `DT_DisguiseV3IntegrityReduction`), generated mirrors in `game/data/generated/gameplay/{guard_ai,guard_behavior,hearing,detection}.json`.

**Headline:** authored *constants* are largely dump-exact in the port (14/14 sight rows, 54/54 hearing rows producer-exact, detection ramps/decay exact, disguise drain rates exact). The failures are structural, not numeric: (a) class-binding (bucket→profile) misroutes Security guards; (b) 38/54 hearing rows have no emitter, incl. the entire ShareKnowledge/knowledge leg; (c) no EQS runner and no targeting/knowledge/event bus — the shipped brain is a hand FSM with invented SEARCH state, 15/45/100 ladder, timers and shout radii (A3 D1–D12 all still open, plus N1–N9 below); (d) hedges (layer 32) are see-through.

---

## 1. Sight / light perception (L1)

### 1.1 Per-class constant coverage

Terminology settlement (load-bearing): **“Chameleon” is a thief** (`ThiefCotter`), not a guard class. Guard sight rows exist for GuardBase / Bouncer / Hauntstable / Civilian. Port = `game/src/ai/sight_model.gd` `AUTHORED_FALLBACK` overlaid by `game/data/generated/gameplay/guard_ai.json` (`SightModel.row()` `sight_model.gd:277-284`), consumed `guard_ai.gd:614-615,622-662`.

| Class | FOV (half ×2) port/dump | Sight/Lose port/dump | Light scaling | Peripheral/central timers | Probe threshold |
|---|---|---|---|---|---|
| GuardBase Fresh/Mindful/Vigilant | 40°×2=80° (`guard_ai.gd:94`, `sight_model.gd:94,104,114`) / 40° (`AIC_GuardBase.json:1451,1464,1477`) ✅ | 20/25 m / 2000/2500 cm ✅ | Shared curve ✅ (not per-class in dump either) | **Absent both sides** (§1.4) | N/A (§1.4) |
| GuardBase Drowsy | 60°×2 ✅ (`:1438`) | 30/35 m ✅ | ×0.1 Drowsy.Asleep (`guard_ai.gd:670-671`) ✅ | Absent | N/A |
| Bouncer Fresh/Mindful/Vigilant | 40°×2 ✅ (`AIC_Bouncer.json:367,380,393`) | 25/30 m ✅ | Shared ✅ | Absent | N/A |
| Bouncer Drowsy | Port reuses Fresh (`sight_model.gd:123-132`) / dump ships **no Drowsy row** ⚠️ invented-but-pinned (91a-ii, `run_tests.gd:13151-13160`) | 25/30 (Fresh copy) / MISSING in dump | ×0.1 via KO path | Absent | N/A |
| **Chameleon (thief)** | **No sight config**; disguise viewcone separate (`VIEWCONE_DISGUISE_RANGE_M=10.0`, `HALF_DEG=65.0`, `guard_ai.gd:56-57`) / **no `AIC_Chameleon`** 🔴 brief premise false | n/a | Player light sampled (`light_probe.gd`) ✅ curve endpoints | Absent | Disguise gate ≥35 etc. — port-invented (§3.4) |
| Hauntstable | 40° ✅ (`AIC_Hauntstable.json:393,406,419`) | **30/35 m** ✅ ≠ Bouncer 25/30 | Shared ✅ | Absent | N/A |
| Civilian | Drowsy10/Fresh50/Mindful50/Vigilant60 ✅ (`AIC_Civilian.json:649,662,675,688`) | 10/15, 15/20, 20/25, 25/30 ✅ | **None applied** (`civilian_npc.gd:638-668`, no light multiplier) ⚠️ | Absent | Binary instant flee |

Extra frustum fields (fallback-only, §1.3): GuardBase min 1.0 m/POV-back 1.2/near-clip 1.5/aspect 2.0/pitch −22°; Bouncer 1.0/0.5/0.5/**aspect 1.2**/**pitch −21°**; Hauntstable 1.0/1.2/1.5/2.0/−22; Civilian Drowsy pitch −10, Vigilant 0.0, min 0.0. Elevation bands pinned 91a: guardbase/hauntstable (−44.75,0.75), bouncer (−55.96,13.96), civilian (−50.79,10.79) (`run_tests.gd:13097-13102`).

### 1.2 B3-02 capsule-class trap — two traps, do not merge

**(a) Thief capsule (documented B3-02, physics lane):** `audit2_physics.md:13,79-81` — Chameleon/all thieves use Spider capsule/eyes (Spider `hh=89`, Base `hh=91`, `BaseEyeHeight 79.625`; Chameleon overrides nothing). Pinned `test_cycle4_physics_b3.gd:131-186`. Sight impact indirect only: guard eye/target heights are constants (`EYE_HEIGHT_M=1.5`, `TARGET_HEIGHT_M=1.0`, `sight_model.gd:254,256`, admitted), so thief-capsule error shifts the tested target point ~cm.

**(b) Guard-class conflation (sight-relevant) — CONFIRMED LIVE:**
- Selector fixed: `guard_ai.gd:577-588` admits old Bouncer↔Hauntstable conflation; roster bucket wins, else name `haunt`→hauntstable, `bouncer`→bouncer, else guardbase.
- 🔴 **Bucket misrouting (D1):** UE declares `BP_GuardSecurity_Club.json:248-250` and `BP_GuardEnforcer_Club.json:248-250` → `AIC_Bouncer_C` (25/30, aspect 1.2, pitch −21), `BP_Hauntstable.json:649-651` → `AIC_Hauntstable_C` (30/35). Port roster (`guard_roster.gd:49-113`) assigns `PROFILE_GUARDBASE` to PrivateSecurity/KeyHolder/JasperingHall → a Security guard gets **20/25 m, aspect 2.0, pitch −22** instead of Bouncer 25/30 (−5 m sight/lose, different vertical frustum). Constants belong to the **controller class the pawn declares**, not the port bucket.
- 🔴 **Producer binding absent (D5):** generated `spawners.json` has **no `guard_buckets`** key (producer `BUCKET_KIND` only Bottles/Ammo/Health/Civilians, `parse_spawners.py:186-190`); `GuardRoster.produced()==False` (`guard_roster.gd:169-171`), so the contract fallback + name heuristic is the *default* path; unbound spawns (synthetic `Guard_%d`, `mission_controller.gd:5281-5285`) → almost always guardbase. `roster_source()=="unbound"` logged (`guard_ai.gd:601-603`) but gameplay proceeds.
- Stale comment contradicts code+dump: `guard_ai.gd:100-105` “AIC_Bouncer drives the Hauntstable guards” (D3).
- Capsule: port hardcodes `radius=0.45, height=2.36` (`guard_ai.gd:727-733`); producer emits `capsule_radius_m=0.45, half_height_m=1.18` from `BP_Guard_Base` (118/45) but **no consumer reads them** (D13). Single size is dump-consistent (other guard BPs inherit empty overlay) but unbound. Hauntstable UE overlay is `Ghost`/no-gravity; port gives it the same solid capsule (D14).
- Producer-half historical trap closed: top-level `lose_sight_range_m` is Bouncer Fresh 30.0 while `lose_sight_source_m.guardbase_fresh=25.0` recorded (`parse_gameplay.py:700-702,717,744`, M26).

### 1.3 Producer vs runtime preservation

`sight_table()` emits only 3/8 fields (`sight_radius_m, lose_sight_radius_m, peripheral_half_angle_deg`, `parse_gameplay.py:642-646`); `build_guard_ai()` builds only guardbase+bouncer (`:692-693,741`). Hauntstable/Civilian + 5 frustum fields never reach JSON — carried solely by `AUTHORED_FALLBACK` (`sight_model.gd:10-28` “BLOCKED-ON T01”). `row()` = fallback then JSON overwrite (`sight_model.gd:277-284`): today JSON's 3 fields agree with fallback so runtime = dump, but 91a (`run_tests.gd:13085-13166`) effectively tests the fallback, not JSON. Difficulty scale `lerpf(0.85,1.25)` (`guard_ai.gd:527-529,657-659`) is port-invented (A3-D6). State→row: NEUTRAL→Fresh, SUSPICIOUS/SEARCH→Mindful, ALERTED/COMBAT→Vigilant, KO→Drowsy (`guard_ai.gd:108-115`) — invisible for GuardBase, sharp for Civilian.

### 1.4 Peripheral vs central timers — DO NOT EXIST (either side)

Dump search: `Peripheral|Central` in `extracted/json/AI/` hits only `PeripheralVisionAngleDegrees` (the FOV field). `DA_DetectionSettings.json` ramps carry `CriticalRange/CriticalTimeSeconds/AgnosticTimeSecondsPerMeter/…` — no angle-split timers. Port: no peripheral/central branch; `_can_see_player` (`guard_ai.gd:2302-2375`) is one boolean, angle does not modulate rate. What exists — **single continuous ramp, dump-exact**: `DETECTION_RAMPS` (`guard_ai.gd:164-193`): agnostic 0.4 Neutral/Suspicious, 0.2 Alerted/Combat; `critical_time 0.0, critical_range 2.0` (instant inside 2 m); crouch ×0.75 ≥2.75 m (Combat ≥2.0 m); rate `100/(agnostic·dist)` (`:1624-1632`); sprint ×8 (`:255,1721-1722`); Neutral-only height curve 1.0 <3.0 m → 0.0 ≥3.0 m (`:262,1727-1730`). Decay dump-exact: gates 6.0 s in-level / 4.0 s since-visible / base 7.0 s; durations Neutral 1.0/Suspicious 5.0/Alerted 10.0/Combat 10.0 (`:209-222`, `DA_AlertnessSettings` rows 29/33/37/41). Divergences: `WeaponEquippedDetectionMultiplier=1.0` ×4 ramps **unconsumed** (D7, behaviour-neutral today); 15/45/100 thresholds port-retained, admitted “no UE source” (`guard_ai.gd:223-229,1790-1791`, D9). UE-style peripheral-slower/central-faster is **absent from shipped data**; any invention would be PORT_DECISION.

### 1.5 Light probe

Authored curves dump-verbatim: `C_LightIntensityToRangeMultiplier` (0→**0.15**, 1→**1.0**); `C_MovementSpeedToMinimumLightDetectionValue` (0→0, 600 cm/s→**0.1**). Port endpoints exact (`light_probe.gd:29-33,141-167`), single-application contract: light gates *range only*, never the ramp (`guard_ai.gd:1635-1640,1792-1795`, pinned `test_light_once.gd`). **No authored binary probe threshold exists** — visibility is continuous 0..1 → range multiplier (min 0.15×). Sampling itself is port reconstruction: ambient floor 0.08 uncited (`:217`), local weight `energy·0.9` clamp [0.15,0.9] (`:42-44`, rationale = loader 1/15 scale), directional `energy·0.25` cap 0.35, sample range 25 m/throttle 0.08 s (D10). Only hard light threshold in sight code is the invented disguise gate `light<0.35` (`guard_ai.gd:2320`, §3.4). Fog does not shorten sight in dump or port (weather vision modifiers all ×1.0; Drowsy ×0.1 excepted).

### 1.6 Smoke / hedge occlusion

Smoke: port-complete, dump-silent. `_smoke_blocks` (`guard_ai.gd:2286-2296`, fail-open without mission) gates guards/civilians/turret/alarm_eye; volume `SMOKE_HALF_EXTENTS=(2.5,2.0,2.5)`, `SMOKE_TTL=25.0` (`mission_controller.gd:6534-6535`) — port reconstruction, no dump row. 🔴 **Hedge/HidingSpot MISSING (D2/B3-23):** UE `HidingSpot` blocks Visibility; port routes QueryOnly to layer 32 (`level_loader.gd:549-550`) but **no sight/hearing/light mask includes 32** (guard `1|2|4`, civilian `1|2|4`, hearing `1`, light `1`, `light_probe.gd:50`) — guards see through authored bushes/hedges. (B3-24 converse: `BlockAllExceptVision`/`SemiSolidWall` collapse to layer 1 and *do* block in port vs UE Ignore.)

---

## 2. Hearing / reaction / propagation (L2)

### 2.1 Producer fidelity — EXACT

`DT_HearingStimProperties.json` 54 rows → generated `hearing.json` `stimuli` 54; row-for-row `max_range/inner/outer/severity` verbatim (0 diffs; Heavy 26/Light 28, Long 24/Short 30, masks {127:50, 30:2, 62:1, 86:1}, portals 285/7, surfaces 22, weather 11).

### 2.2 Stim resolution — central `PORT_TAG_TO_STIM`

Single owner `game/src/ai/hearing_data.gd:77-104` (former guard-local duplicate deleted); path `NoiseBus.build_record` → `HearingData.resolve_stim` (`noise_bus.gd:177`) → guard re-resolve fallback (`guard_ai.gd:2424-2427`); authored tags resolve directly (`hearing_data.gd:359-370`).

| Port tag | Authored row (dump cm) | Emitter | Verdict |
|---|---|---|---|
| `takedown` | Takedown Heavy 250/50/100 Long `thief_character.gd:6271` | EXACT* | |
| `bottle` | **ImpactGeo** Heavy **1000**/150/800 Short (`hearing_data.gd:79`) vs emitter-claimed `ProjectileImpact` 1500 (`thrown_bottle.gd:10-16`, `IMPACT_NOISE_M=15.0`) | 🚩 **BLOCKER mis-map**: guards hear at 10 m Heavy vs authored 15 m; point+search follow wrong row | |
| `door`/`lock` | OpeningCreak Light 500/75/100 (`swinging_door.gd:926,787`) | EXACT* / APPROX (one row, two mechanisms) | |
| `lockpick` | LockPicking.Picked Light 300/100/**500⚠** | EXACT range; outer clamped (§2.3) | |
| `lockpick_jammed` | Jammed Light 1000/50/100 | EXACT | |
| `noise_alarm` | Trap.NoiseAlarm Heavy 1500/50/100 Long | EXACT | |
| `combat_hit` | Combat.Hit Heavy 1000/100/300 Long | EXACT | |
| `npc_yelp` / `npc_call_help` | Yelp Heavy 2500/200/1000; CallForHelp Heavy **3000**/250/500 | EXACT / effective capped 25 m (§2.3) | |
| `car_alarm` | CarAlarm Heavy **5000**/250/500 | effective capped 25 m | |
| `break` | BreakObject.Default Heavy 2500/200/800, 1-1-0 (C3-2 fix: central map) | EXACT | |
| `gramophone` | Device.Phonograph Light 2000/50/100, mask 86 | EXACT | |
| `footstep`→walk/run | Walking Light 400/50/100 mask 30; Running Heavy **2000**/50/100 mask 30 (own-row grace 0) | EXACT (crouch→Walking labelled PORT_DECISION) | |
| direct: `SecurityDevice.Alarm.Triggered` (alarm_eye/turret), `Tool.JawTrapTrigger` (pressure_plate, data-driven) | Heavy 2500/50/100; Heavy 1000/50/150 | EXACT | |

\*EXACT = authored MaxRange governs, emitter loudness discarded (labelled PORT_DECISION step model, `noise_bus.gd:40-46`).

**Coverage: 16/54 reachable, 38 unreachable** (static census): reachable = the 14 above + Alarm.Triggered + JawTrapTrigger. 🚩 Stale gate pin: `run_tests.gd:13549-13572` (91j) hardcodes 12 tags, omits break/gramophone/car_alarm/Alarm.Triggered — would not catch loss of those legs. Unreachable 38 incl. live gameplay rows: **Landed** (750/100/300, 1-0-0), **Player.SprintingPanting** (400, mask 62), **BreakObject ok but** `Combat.Block` (750 H), `ProjectileImpact(.Heavy)` 1500/25/50 ×2, `Tool.DartLaunch`⚠ 350/300/200, `Tool.GenericLaunch`, `Trap.*` ×4 (only NoiseAlarm reachable), `Tool.Firecracker*`, `Tool.AntiStealthActive`, `Tool.RecallStone*`, `Trap.GlyphActivation`, **`GlassBreak` 10000cm**, `CuckooClock`, `EnterExitHedge`⚠/`Device.SecretSwitch`⚠ 750/150/800, `Loot.TalkingLoot(.Dropped)`, `NPC.ThrowBody`, coughs ×3, `Hotwire.*` ×4, `FallingDamage`, and **🚩 `Alert.ShareKnowledge` (Heavy 1500/1000/3000 Long) — no emitter anywhere**. (5 TEST rows arguably intentional.) Legacy tags (`guard_alert`, `disguise`, `pickpocket`, `clue`, `generic`) have no DT row — port radii invented/labelled; `dash`/`dodge` emits fail-closed, dead (HUD/audio only); `smoke/wire/slithersap/fairy` stale registry entries, zero emitters.

### 2.3 Thresholds — Inner/Outer bands, alert bands, caps

Port formula `radius = min(stim.max×surface_mult, hearing_range×sense_mult)` (`guard_ai.gd:2437-2438`; civilian identical `civilian_npc.gd:715-722`); sense ceiling 25.0 m both sides = authored `HearingRange 2500` ✅. Audibility is a pure step (`dist>radius→return`, `guard_ai.gd:2462-2463`); Inner/Outer do **not** grade audibility (native decay law undumped — UNVERIFIED, disclosed). Investigation target: `dist≤outer→origin`, else band-midpoint `(inner+outer)/2` (`hearing_data.gd:463-466`, labelled inference). Alert-on-hear: investigator NEUTRAL→SUSPICIOUS `state_timer=5.0` (`guard_ai.gd:2586-2588`); Heavy claim via cap; durations 5/6/8/4 s are port values (no DT seconds). Weather carry exact (High 1.0/Mid 0.9/Low 0.8) but **Nervous 1.2 never fires** (`perception_tags=[]` both listeners). HeardBy gate exact; query-bitmask predicate vs 127 is a no-op in practice. Sense ceiling caps authored 30/50/100 m rows (CallForHelp/CarAlarm/GlassBreak) to ≤25 m — native behaviour UNVERIFIED.

🚩 **Anomaly clamp diverges from authored (5 rows)** — `hearing_data.gd:247-255` (`outer>max→max` etc.), raw kept in `authored_*` (`:282-283`), logged once. Verbatim (`docs/reports/logs/w7g-e2e.log:83`): *"5 authored investigation-range anomalies clamped: LockPicking.Picked: outer 5.0 m > max 3.0 m; Alert.ShareKnowledge: outer 30.0 > max 15.0; Tool.DartLaunch: inner 3.0 > outer 2.0; EnterExitHedge: outer 8.0 > max 7.5; Device.SecretSwitch: outer 8.0 > max 7.5"*. Only **LockPicked is reachable+divergent**: at 4 m authored→origin, port→2.0 m midpoint (pinned as-is, `test_hearing_ranges.gd` W6G.13). ShareKnowledge clamp inert (max gate dominates); other 3 moot (no emitter). No authored source authorises clamping to MaxRange.

### 2.4 Reaction events — `DT_ReactionEvents` caps (8 rows)

| Row | Authored | Port (`reaction_roles.gd`) | Enforced? |
|---|---|---|---|
| HeavyStim | Investigator max **2**, grace **0.5 s**, EQS scorer | `INVESTIGATOR_MAX=2, GRACE=0.5` (`:41-42`) | ✅ guards `claim_hearing` (`guard_ai.gd:2566-2575`); ❌ civilians (§2.6) |
| FootstepStim / _Running / Landed / Panting | Inv 2, grace 0.0, Default None | tag-first light policy (`:60-70,133-142`) | ✅ guards (Running row-own grace applied, 06-02 fix); Landed/Panting ⚠ policy ready, no emitters |
| Phonograph | Inv max **0**, grace 0.0 | `PHONOGRAPH_INVESTIGATOR_MAX=0` (`:45`) | ✅ Standby observable |
| Combat | Chaser max **1**, grace **5.0 s**, Default RangedAttack | `CHASER_MAX=1/GRACE=5.0` (`:46-47`), `claim_combat` (`:200-224`) | ✅ (`guard_ai.gd:2051`, inside authored EQS band `:1996`) |
| SawIncorrectObject | Fixer max **1**, grace 0.0, target swinging door | `FIXER_MAX=1` (`:52-53`), door sender `announce_saw_incorrect_object` (`swinging_door.gd:1116-1119`) | 🚩 **BLOCKER — registry only**: `claim_fixer` + sender have **zero production callers** (`reaction_roles.gd:291-294` admitted) |

Cross-cutting: grace anchored at first-hear, not emission (record carries `emitted_ms`, guard anchoring admitted follow-up); scoring = arrival order, not `EQS_ReactionEvaluator_Default` (disclosed); `guard_alert` now Heavy-capped (3266-era bypass closed); downed-body witnesses use synthetic `vision.guard_downed` Heavy (labelled PORT_DECISION; DT has no GuardDowned reaction row).

### 2.5 Sharing / knowledge propagation

Authored (both trees): `ShareKnowledge` DT row consumed by `ST_InvestigateStims_Guard` S15 “React to Share Knowledge” → general-investigate, and `ST_InvestigateStims_Civilian` S5 (same investigate subtree, **not** flee); flee tree carries knowledge tasks (Remember Target/Actor/Location; Find Guard (Magical Knowledge); Share Target; Send event); `AIC_*` individual-knowledge components.

| Leg | Port | Verdict |
|---|---|---|
| ShareKnowledge emission + knowledge store | **None** — `guard_bindings.gd:145` “the port has no knowledge subsystem”; blackboard checks hard-FALSE | 🚩 **BLOCKER MISSING** |
| Guard→guard share | Radius shout substitute: ALERTED 14.0 m / COMBAT 12.0 m (`guard_ai.gd:1598,1605`), legacy path, cap-2 Heavy, never re-emit, 2000 ms breaker (`:388,1574`); revive direct 10.0 m bypass (`:2811`) | PARTIAL substitute; radii+breaker invented |
| Civilian→guard | Yelp/CallForHelp → guard investigate (cap 2) | ✅ |
| Civilian→civilian | Yelp/call Heavy → **flee + re-yelp** (uncapped chain) | DIVERGENT (authored = investigate) |
| Guard→civilian knowledge | No leg | MISSING |
| Alarm→all; downed-body | Direct authored emit; synthetic per-body stimulus | ✅ / PORT_DECISION labelled |

### 2.6 Civilian flee / suppress legs

Port gate (`civilian_npc.gd:694-736`): DOWNED/FLEE skip; **empty stim → deaf** (incl. `guard_alert`); **Heavy only**; neutrals; mask 127; `min(max×surface, 25×sense_mult)`; portal occlusion. ✅ Heavy→flee+ascending-yelp (incl. `break` via central map, C3-2); speed 4.25 m/s exact (BP_NPC_Base 200+225 cm/s); flee→cower structure present. ❌ Light→investigate **missing** (gramophone Light 20 m: port no-op vs authored investigate); ShareKnowledge→investigate missing (would flee if emitted); alarm-suppression gate (civ tree S2 “don't react to alarm you aren't set to”) missing; flee point = straight-away 4 m, no EQS (MISSING); help-seeking = one `npc_call_help` broadcast (vs authored targeted move-to-guard + share); **no ReactionRoles cap → yelp contagion uncapped** (bounded only by FLEE early-return); durations FLEE 6.0/COWER 8.0/calm 20.0/help-timer 1.5 s admitted port tuning (`:87-89,91-93`); COWER-mode re-flee allowed (only DOWNED/FLEE excluded, `:695`).

---

## 3. Combat / search / disguise (L3)

Prior audit **A3 = `docs/loop/cycle4_correctness/audit_navmesh.md` §5 (lines 77–98) D1–D12** — note that file is staged-added, not in HEAD tree, and its §7 “D1 fixed” claim contradicts live code (B1 below).

### 3.1 Authored ST_Guard vs port hand FSM

Authored: 126 states / 148 transitions / 160 nodes (`ST_Guard.behaviour.md:3-4`; generated mirror 21 trees/459 states/467 transitions); 17 subtree links (Lockdown, Patrol, GeneralInvestigateStim×7, InvestigateStims_Guard, ReviveNPC, SpottedIntruderReaction×2, IntruderNoLongerSuspicious×2, Combat×2); top structure Root{Add Targeting Groups}→Standard{Reset Focus→Return To Normal, React To Stims/Intruder/Broken/Conversation/Damage S93/Almost-Spotted S83/Spotted S90/Loot S48/SharedTarget S71/Stims-Guard S51/PlayerTool S106 (transition T14 **disabled**)/Projectile S59/DownedNPC S52, Locked Down→Lockdown S5, Vigilant Escalation S6{Set Alerted→EQS defensive→Loop×4→Reset}, Patrolling→ST_Patrol S17{Greet-first-time S18…}}, Combat→ST_Subtree_Combat S113 (52 states), forced {In Smoke S121, Unconscious S118, Cower S115, Forced Agro S124}. Dump2 ticking: **mission-only evidence** — D2E3 Guildhall 504 `run=0`, D2E6/F9 550/22; Den/idle all `run=4 Unset` (208 rows, changes=0). Tick cadence/body UNVERIFIED. Authored alertness enum is **4 values** (`DA_AlertnessSettings.json:12-40`: Neutral/Suspicious/Alerted/Combat — no Search, no KO).

Port hand FSM (`guard_ai.gd`): enum NEUTRAL/SUSPICIOUS/ALERTED/COMBAT/**SEARCH/KNOCKED_OUT** (`:18-25`, SEARCH/KO admitted non-authored `:206,243-244`; escalation rows borrowed Mindful/Drowsy `:108-115`). Present-partial: patrol (authored waits/yaw/LoopType, speeds 1.5/1.7/2.5 `:61-63` ✓), investigate, chaser/ranged combat pair (`:1966-2030`), SEARCH fan-out, hearing via ReactionRoles caps, downed witness, ally revive (hold 5 s), KO. Shadow interpreter exists but default-off/non-mutating (`shadow_runner.gd:4-6,41-49`; `guard_bindings.gd:33-38`); **6/17 events emitted** (`events.gd:60-67`); 11 authored tags unemitted (AbandonLockdown, Civilian.Flee, ClueChange, ConversationEvent(+Response), LockdownEvent, LockdownGuardLeaving, LockdownHoldPosition, LockdownNewAlarmGuard, SharePartnerLost, ShareTarget).

Branch diff (authored → port): Greet-first-time **missing**; Almost/Spotted detecting states **missing** (single meter+rank, no tag gates); IntruderNoLongerSuspicious loop → decay only; stim Touch/ShareKnowledge missing; Damage→Raise Combat→EQS culprit **missing** (surviving hit → ALERTED at own feet `:2620`, no culprit EQS); Projectile-visible **missing** (bottle hearing only); PlayerTool **consistent** (authored transition disabled); Incorrect/Broken + 15 s CantReach **missing** (Fixer registry half only, no guard claimant); loot spot/collect/return **missing**; Downed→ReviveNPC partial (hold 5 s ✓, Post-Revival search missing); Post-Smoke **missing** (smoke only blocks LOS); Conversation/SharedTarget **missing**; Vigilant Escalation defensive-EQS loop **missing** (replaced by SEARCH fan-out); Locked Down **missing entirely**; Combat subtree 52 st → chaser-melee + ranged-pair only (melee window 0.92–1.17 s of 2.13 s ✓ `:896-997`); forced Cower/InSmoke-ability/ForcedAgro **missing** (KO = Unconscious ✓); targeting considerations **never scored** (§4).

### 3.2 A3 D1–D12 status at HEAD — **all 12 OPEN**

| # | Sev | Divergence | Status / evidence |
|---|---|---|---|
| D1 | P1 | Navmesh off by default → straight-line freeze | **OPEN** — `nav_runtime.gd:104-108` on only for `on/1/true/yes`; `mission_controller.gd:5996-5998` early-returns. A3 §7 “fixed” claim not in code 🔴B1 |
| D2 | P1 | No accel/braking, instant velocity | OPEN — `guard_ai.gd:1942-1943`, `civilian_npc.gd:598-599` |
| D3 | P1 | Snap-turn 180°/frame | OPEN (guard) — `look_at()` every non-SEARCH frame `guard_ai.gd:1951` (SEARCH/patrol/civilian eased, invented rates; UE turn law UNVERIFIED) |
| D4 | P1 | StateTree tick unexecuted | OPEN — hand FSM ships; shadow `off`/`mutates()=false` (`guard_ai.gd:5-16` “No parity claim”, #442) |
| D5 | P1 | NavLink traversal absent; 70° invented; 38/80 no link | OPEN — `DOOR_OPEN_DEG:=70.0` `nav_runtime.gd:53`; vault doors never join `swinging_doors` |
| D6 | P2 | Difficulty speed ×0.85–1.2 unauthored | OPEN — `guard_ai.gd:517` (+ sense lever `:527`); chase-scaling inversion fixed, still no UE row |
| D7 | P2 | SEARCH goals/2.5 s/×1.15 invented | OPEN verbatim — `guard_ai.gd:1905-1915` (4.0 m, 2.5 s, ×1.15) |
| D8 | P2 | Civilian wander/away-flee/durations invented | OPEN — `WANDER_RADIUS_M=6.0` admitted, away×4.0 m, 6/8/20 s tuning |
| D9 | P2 | No avoidance/separation | OPEN — `nav_steering.gd:151` `avoidance_enabled=false` |
| D10 | P2 | Combat back-off into wall ⇒ block-hold | OPEN — `guard_ai.gd:2011-2020` (+2.0 m away, no wall/EQS check) |
| D11 | P2 | Agent-failed fallthrough unchecked straight line | OPEN — `nav_steering.gd:184-188` bypasses `straight_blocked` |
| D12 | P2 | Civilian pre-sync snap fails open | OPEN — `civilian_npc.gd:807-816` iteration-0 → `return true` |

Verified-consistent: speeds 1.5/1.7/2.5, civilian 2.0/4.25, patrol waits±deviation+yaw+PingPong, Hauntstable 75 cm/s (`guard_ai.gd:539`).

**New divergences N1–N9 (extend A3):** N1 SEARCH alertness invented (no decay row/`DETECTION_ENTRY_CEILING` entry, fallback 7.0 s decay `:1681-1692`); N2 15/45/100 ladder invented “no UE source” (`:227-229`; combat-exit `≤35.0` `:1838` uncited); N3 state timers invented (ALERTED 6.0, SUSPICIOUS 5.0, SEARCH 6.0/investigate 4.0|8.0, KO-wake→SEARCH 6.0 — only decay gates/durations authored); N4 shout radii 14/12 m + 2000 ms breaker invented (authored = targeted knowledge-share); N5 disguise sight gate invented (§3.4); N6 no EQS runner (§3.3); N7 Fixer half-wired (sender+registry, zero guard callers); N8 KO regen/wake tuning invented (4.0 s blackout, no-regen-in-COMBAT, wake clamp 40); N9 blackjack geometry invented (front-refuse dot >0.35, heavy-behind dot >0.25 NEUTRAL/SUSPICIOUS-only, reach 2.4 m vs authored 1.75 m targeter).

### 3.3 EQS / query legs

Authored: 13 EnvQuery assets. Port: **no EQS runner** (`guard_bindings.gd:33`; `parse_state_tree.py:183,245`). Numeric residue only:

| Authored query | Port leg | Verdict |
|---|---|---|
| `FindRangedAttackLocation` (grid 1500/250 cm, Dist 200–1000, Trace @50) | band 2.0–10.0 m (`ranged_attack.gd:47-48,86-95`), radial positioning | PARTIAL (numbers) |
| `FindInvestigationLocation` (donut outer 600, Dist≤2000, pathfinding-linear, trace @50) | exact stim point / band midpoint (`hearing_data.gd:451-466`) + SEARCH 4 m fan | PARTIAL (point) |
| `FindInitialInvestigationLocation` | same point, no initial-vs-loop split | MISSING |
| `FindGuardDefensivePoint` (SO box 2500×2500×500) | Vigilant defensive search absent | MISSING |
| `FindAlarmLocation` | authored link disabled; absent | MISSING (authored-disabled) |
| `FindMajorLootReturnLocation`, `FindNavigableLocationNearQuerier`, `OffNavLinkSearchPosition`, `FindCivilianCowerPoint`, `FindSharedTargetPartner`, `FindDamagingActor` | absent (cower = away-vector; culprit = own feet) | MISSING |
| `FindDistractionLocation` | bottle → investigate_pos directly | PARTIAL |
| `ReactionEvaluator_Default` (Trace×100/Path×50/Dist×25) | arrival-order caps (`reaction_roles.gd:29-32` admitted) | PARTIAL (caps, no scoring) |

### 3.4 Non-lethal takedown / KO

Authored: blackjack Light **40** / Heavy **75**; guard HP **30**, regen 15/s, KO durations **300/180/90 s** by key 1/2/3; ranged 10→2 dmg 0–20 m, 1 m radius, 2 s cd; melee 10 dmg/2 s/1 m. Port: Light 40 > HP 30 ⇒ any connecting hit KOs (Heavy distinction moot at full HP); Heavy only behind-dot >0.25 in NEUTRAL/SUSPICIOUS; hit deferred to authored CombatHitbox window 0.280–0.500 s, re-reach-checked (no-window → instant KO + warning); hold path 0.45 s (probe race: authored 2.2 m ramp 104.2 pts/s ⇒ ALERTED 0.432 s < hold if seen — frustum min-radius geometry makes winnable); surviving hit → ALERTED + `combat_hit` 10 m; wake → SEARCH 6 s w/ N8 tuning; civilian HP 40/KO 60 s, wake→COWER. Tests: `probe_blackjack_race.gd`, `run_tests.gd:123-135`, `test_cr457_gameplay_triage.gd:309-315`. No test pins 0.25/0.35 dots (N9).

### 3.5 Disguise (incl. CR457)

Authored: `AbilitySet_DisguiseV3Tool` — `GA_DisguiseV3_CopyAppearance` (snapshot target, ReverseLineOfSightTrace, IsValidDisguiseTarget) + `GA_DisguiseV3_EndDisguise`; `GE_Disguise_Active` magnitude 60.0 (`Infinite` policy — port reads as 60 s TTL), cooldown 15.0 s. `DT_DisguiseV3IntegrityReduction` **enabled**: timer 1.0/s, Sprinting 40/s, Lockpicking 5/s, DamageTaken 40, GuardProximity 5/s (r=100 cm, 45°, UseSight=False), GuardViewCone 10/s (r=1000 cm, 65°, UseSight=True). Disabled correctly inert: PickupLoot_* 0/20/20, Pickpocket 0, ActivatedAbilities 20.

Dispatch (CR457, commit `67d74d26`): primary `disguise` → `_use_disguise` ✅ (previously fell through to blackjack); thief key `chameleon` → same ✅; `blackjack` unchanged ✅ (`test_cr457_gameplay_triage.gd:274-319`). Gaps: **CopyAppearance target acquisition/snapshot/appearance-swap MISSING** (instant bool toggle; FP anim + HUD vignette only); EndDisguise arms 15 s cooldown unconditionally — authored distinct-GA semantics unverified; steal-from-KO-guard range 2.8 m invented (authored targeter 1.75), **no cooldown check** on steal path (bypasses GE cooldown). Drains implemented exactly (timer/sprint/lockpick/proximity/viewcone/damage −40; single-consume-per-tick so dual viewcone paths don't double-drain); divergences: fall-damage exemption invented (`source!="fall"`, DT exempts nothing), GuardProximity ignores 45° cone (UNVERIFIED reading), detection pass-gate invented (N5: calm + integrity≥35 + dist>3.5 + (`dist>9` or light<0.35) ⇒ invisible, `guard_ai.gd:2319-2321`), civilians never recognise disguise (admitted, no DT row).

---

## 4. Targeting considerations (lead; r2 receipt — no relitigation)

Source: `docs/loop/cycle4_correctness/r2_receipt_targeting.md` (R-17 closer attempt, HEAD `08415d5b`; re-verified live at `4acab3c2` by lead: `tools/parse_state_tree.py:966` collects inputs, `game/src/` grep `targeting_considerations` = **0 hits**, `interpreter.gd` 1171 lines, 0 targeting hits).

**Binary-proven (registration layer):** all three fields are live reflected properties on live `/Script/TAT` classes — `MaxDistance` float @ offset `0x2c` (sibling `MinDistance` @ `0x28`, CDO default, absent from DA data), `TargetAttitude` enum @ `0x30`, `TagQuery` 64-byte `FGameplayTagQuery` @ `0x28`; consuming task `GetBestTargetForTargetingGroup` (exec `0x144f14b30`) registered. **None is DATA-ONLY-DEAD.** **UNRESOLVED (NEEDS-GHIDRA):** the scoring equation inside each virtual evaluator (`UConsiderationInput::GetValue` overrides) was not isolated — `axt` returns zero hits, no RTTI type names survive; exact closer = Ghidra vtable pass on the three `Z_Construct_UClass_*` bodies (`0x144f1d000` etc.) → decompile overrides → confirm `[this+0x28/0x2c/0x30]` reads vs context distance/attitude/tags. Expected shapes (unproven): `MinDistance ≤ dist ≤ MaxDistance` → `RC_BoolIsTrue`; attitude equality → bool; `MatchesGameplayTagQuery` → bool.

**Data (9 DAs):** `MaxDistance` ×6 (ClueGiveablePlayer 1500, ForcedAgro 1000, Guard 5000, PlayerTool 10000, Projectiles 1000, UnconciousNPC 10000 cm), `TargetAttitude` ×2 (HostileActor/UnconciousNPC = Hostile), `TagQuery` ×11 (+ `QueryToRun` ×1, `CollisionProfile` ×1, `Trait` ×1, `ComparisonMethod`/`DetectionLevel` ×5), wiring `Enabled`/`ResponseCurve` (`RC_BoolIsTrue`/`False`)/`EvaluationCondition` (`AlwaysEvaluate` ×35, `IgnoreIfCurrentTarget` ×1), DA-level `TargetingTag`+`TargetType`.

**Port-side gap (precise):** (1) producer carries inputs verbatim into `guard_behavior.json:targeting_considerations` (9 entries, verified at HEAD) but **drops the `Considerations[]` wiring** — no Enabled/ResponseCurve/EvaluationCondition, no TargetingTag/TargetType; (2) consumer **never reads them** — 0 hits in `game/src/`, interpreter has no scoring path; targeting is replaced by the meter/rank ladder (§3, N2). Closing R-17 needs, in order: (a) Ghidra equations above, (b) producer preservation of the wiring (data-carrying not blocked on (a)), (c) an interpreter consumption path. R-17's REFUTED-at-port-layer disposition stands regardless of the binary equation; **no parity claim for target selection is supportable until (a)+(b)+(c) land.**

---

## 5. BLOCKERs (consolidated)

| # | BLOCKER | Evidence |
|---|---|---|
| B1 | A3 §7 “D1 fixed” void — code is default-off nav at HEAD | `nav_runtime.gd:104-108`, `mission_controller.gd:5996-5998` |
| B2 | Bucket→profile misroutes Security guards to GuardBase sight; `guard_buckets` producer leg absent (T01/T09) — correct sight unreachable on bound spawns, name-heuristic default on unbound | §1.2; `BP_GuardSecurity_Club.json:248-250` vs `guard_roster.gd:65-72` |
| B3 | Layer-32 HidingSpot hedges see-through to guards/civilians/hearing/light | §1.6 (B3-23) |
| B4 | ShareKnowledge/knowledge propagation entirely missing; radius-shout substitute invented | §2.5; `guard_bindings.gd:145` |
| B5 | SawIncorrectObject/Fixer cap unenforced in production (zero callers) | §2.4; `reaction_roles.gd:305`, `swinging_door.gd:1116` |
| B6 | `bottle` mis-mapped ImpactGeo 10 m Heavy vs authored ProjectileImpact 15 m | §2.2; `hearing_data.gd:79` |
| B7 | 38/54 hearing rows unreachable (incl. Landed/Panting/Hotwire/Trap/GlassBreak); 91j pin stale (12 vs live 16) | §2.2; `run_tests.gd:13549-13572` |
| B8 | Civilian caps/light-investigate/ShareKnowledge-investigate legs missing; uncapped yelp contagion; anomaly clamp live-divergent for LockPicked | §2.6/§2.3 |
| B9 | No targeting/knowledge/event bus, no EQS runner — 11/17 events unemitted, 11/13 queries missing; SEARCH + 15/45/100 + timers + shout radii invented core (N1–N9) | §3.1–3.3 |
| B10 | Disguise identity absent — CopyAppearance snapshot missing; steal range/cooldown-bypass invented; detection gate invented | §3.5 |
| B11 | Producer contract: 5/8 sight fields + 2/4 profiles fallback-only; capsule literals unbound to JSON | §1.3 |
| B12 | Targeting (R-17): equations NEEDS-GHIDRA; wiring dropped by producer; consumer zero | §4 |

**Do-not-regress (verified ✅):** 14 authored sight rows field-equal (91a); detection ramps/decay/sprint×8/height-curve vs `DA_DetectionSettings`; light curve endpoints + single-light contract; hearing producer row-exactness (54/54); ReactionRoles guard caps (Heavy 2/0.5 s, Combat 1/5 s, Phonograph 0); disguise drain rates + CR457 dispatch; melee window; patrol waits/yaw; speeds 1.5/1.7/2.5 + civilian 2.0/4.25.

**Not verified:** any live Godot/UE perception tick (static audit); UE native hearing decay law + `outer>max` handling; peripheral-rate-split runtime semantics (no dump field); OSE evaluator equations (§4 closers); EQS scoring runtime; tick cadence/body (mission-only dump2 `run=0` evidence).

### Repro (key greps)

```
git rev-parse HEAD   # 4acab3c2…
grep -rn targeting_considerations game/src/        # 0 hits (§4)
python3 -c "import json; print(len(json.load(open('game/data/generated/gameplay/guard_behavior.json'))['targeting_considerations']))"  # 9
grep -n "ShareKnowledge" -r game/src/               # comment only (§2.5)
grep -n "claim_fixer|announce_saw_incorrect_object" -r game/src/  # definitions only (§2.4)
grep -n "width\|1|2|4" game/src/ai/guard_ai.gd      # sight masks, no bit 32 (§1.6)
```
