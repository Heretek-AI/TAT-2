# T02 — Guard & Civilian AI (Wave 1 dossier, READ-ONLY)

- HEAD: `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` (`git rev-parse HEAD` 2026-12-11)
- Scope: `game/src/ai/*` (guard_ai 3550, civilian_npc 850, guard_roster 283, guard_carried_item 29,
  reaction_roles 390, ranged_attack 168, statetree/* 8 files / 4100 lines, graphs/* 870, nav_runtime 834,
  nav_steering 249; `wc -l` verified) + `game/src/missions/guard_placement.gd` (114).
- Method: file:line quotes only; nothing run under Godot/Ghidra/drive.sh = **not verified** for
  behaviour. r2 6.2.6 read-only string scan + `extracted/json` field reads only.
- Live ST evidence correction: `/tmp/opencode/dump2/D2E112/series_s210.jsonl` on disk is the
  **Den baseline**, not a mission: 288 rows, `run={4:160}`, 5 ST objects, `changes>0 = 0`,
  `frames={0}`, hearing `events` always empty, `speed_of_sound_sq=0.0` (python count this session).
  OldManor `2875 rows / 500 run=0 / 20 objs` and Guildhall `504 run=0 / 24 objs` are from D2E44/D2E3
  logs quoted in `docs/loop/dump2/SUMMARY.md:44-47` and `REPORT.md:25,37,57,284` — NOT re-verified
  from those logs this session.

## Counts

| Verdict | Lanes | Meaning |
|---|---|---|
| KEEP | T02-01 (numbers), T02-07 (roster/carried), T02-08 (capped registry), T02-09 (test), T02-10 (placement rule) | authored numbers/structure correct; do not rewrite |
| REWRITE | T02-02 (bindings cutover, not interpreter), T02-03 (EQS wiring), T02-01 (FSM→ST cutover = strict subset) | shipped behaviour exists, port mechanism diverges |
| DELETE-candidate (0-consumer, needs Wave-2 proof) | T02-06 shadow path if kept unconsumed; no file deletion proven this wave | see lane |
| PORT-MISSING | T02-04, T02-05, T02-06 (consumer), T02-07 (clue-giving/EQS cower/civ VO) | shipped asset has no port consumer |

---

## T02-01 — `guard_ai.gd` tick/alertness vs BP/CDO — **KEEP numbers / REWRITE control (subset)**

**Shipped evidence.** Guard controller rows are the numbers the FSM consumes:
`game/src/ai/guard_ai.gd:101-110` cites `AIC_GuardBase` Fresh SightRadius 2000 cm / LoseSight 2500 cm,
`extracted/json/AI/Controllers/AIC_GuardBase.json:1449/1462/1475`, Bouncer 3000 cm
(`AIC_Bouncer.json:365`), speeds `PATROL_SPEED 1.5` (:101, DA_AIStatesToSpeed_Guard Neutral 150 cm/s),
Suspicious 1.7, Alerted 2.5 (BP_Guard_Base MaxWalkSpeed 250). Escalation mapping
`ESCALATION_STATE_ROWS` (:126 `KNOCKED_OUT: "Drowsy"`) + Drowsy x0.1
`AI.Status.Escalation.Drowsy.Asleep` (:109-110, :685-690).
Live ST: missions tick (`run=0`, SUMMARY:44-47); Den does not (`run=4`, D2E112 count above).

**Port evidence.** Tick is a hand FSM, not the authored tree:
`guard_ai.gd:1801 _physics_process` → KO early-out `:1804-1811`, regen/prune `:1814-1821`,
sight ramp `:1826-1846` ("Real UE ramp (DA_DetectionSettings) … 15/45/100 state thresholds are
retained (no UE source)"). Decay is authored-shaped: `decayed_detection` :1711,
`decay_step_detection` :1726 (SEARCH has no authored row → fallback 7.0 s, commented inference).
Header is honest: `guard_ai.gd:6-15` — "hand FSM ships and the authored 21-tree StateTree runs
shadow-only … STILL_UNVERIFIED permanent leg: the shipped StateTree tick body has no static body
to decompile (85-slot exhaustion)". Labels: 8× PORT_DECISION in guard_ai (grep this session);
owner-rule: most are unproven shipped behaviour → downgrade candidates (astral :2344 is the
legit expansion-shaped one; eye-glow mesh :492, keys £150 :3394, mesh pairs :3083/:3203 need
reclassification).

**Divergence.** Authored control is `ST_Guard` (126 states / 148 transitions,
`guard_behavior.json` stats trees=21 states=459 transitions=467) driven by
`StateTreeAIComponent` (`run=0` live in missions). Port control is a 6-value enum
(`Alertness {NEUTRAL,SUSPICIOUS,ALERTED,COMBAT,SEARCH,KNOCKED_OUT}` :17-24) — SEARCH is
Godot-only (no authored row, :1726 comment). Numbers (sight/speeds/decay) are KEEP; the
transition authority is not the shipped tree.
**Closer:** Wave-2 cutover binding set (see T02-02), not a guard_ai rewrite. r2 anchor:
`strings` on `TAT-Win64-Shipping.exe` shows only engine `EStateTree*` enums this session —
no game tick body recovered (consistent with REPORT N4 TERMINAL, `REPORT.md:316`).

## T02-02 — StateTree interpreter/bindings/shadow_runner vs live ST series — **KEEP interpreter / REWRITE bindings-to-authority**

**Shipped evidence.** 21 ST assets, 459 states / 467 transitions (REPORT.md:284;
`guard_behavior.json` stats verified this session: trees 21, states 459, transitions 467,
nodes 566, bound_bindings 676). Live: OldManor 500×`run=0`/20 objs, Guildhall 504×`run=0`/24 objs
(SUMMARY:44-47); Den 288-297 rows all `run=4` (REPORT:284,293; D2E112 file = 288 rows all run=4,
5 ST objs — python count). `run=0` = Running, `run=4` = Unset/Failed-to-start in UE enum terms
(port mirror `bindings.gd:22-28` RUNNING=0 … UNSET=4) — Den genuinely has no ticking guard AI.

**Port evidence.** Interpreter is a real UE-semantics engine: `interpreter.gd:186 tick(delta)`,
priority `None<Low<Normal<Medium<High<Critical"`, frame stack, `required_event_to_enter` +
`consume_event_on_select` (header :1-45). Bindings are honest stubs:
`bindings.gd:22-24` STATUS_IMPLEMENTED/MAPPED/UNSUPPORTED; `guard_bindings.gd:95-141` PORT GAP
notes (no focus subsystem, no targeting registry, "no StateTree blackboard" :141, VO not played).
Shadow runner default-off, patrol writer **deleted/refused**:
`shadow_runner.gd:1-20` "`patrol` — REFUSED INERT … writer spike is DELETED … Zero writer
activation". Events: 17 authored tags, 6 emitters registered
(`events.gd:60 EMITTERS` = StimChange, ReactionRoleChange, ReactionEventEnd, TargetChange,
GameplayTagChange, DistractionEvent), 11 unemitted — census function `events.gd:93+` measures it.
`guard_ai.gd:2548-2563` pushes StimChange/DistractionEvent only into shadow (`_st_shadow`).

**Divergence.** Structural coverage ≠ behaviour: `coverage.gd:1-30` separates
`fully_covered` (structural) from `fully_parity_covered` (data parity) and names vacuous trees.
Live `run=0` proves the shipped tree *ticks*; the port interpreter ticks only patrol-shaped
paths (guard_bindings reachable path ST_Guard→Patrolling→ST_Patrol, :13-18) and every
smart-object/EQS/ability/lockdown/revive/combat-positioning task is UNSUPPORTED.
**Closer:** close the 11 unemitted tags + knowledge/targeting bindings (T02-06), then flip
authority. Do NOT rewrite interpreter/tree_model (996 lines, payload /2 `Node` objects).

## T02-03 — BT/BB/EQS: `ai_graphs.json` vs `game/src/ai/graphs/` — **KEEP BT/BB / REWRITE EQS wiring (fixture-only today)**

**Shipped evidence.** Exactly 1 BehaviorTree, 1 Blackboard, 13 EnvQuery census entries
(11 `Type=EnvQuery` dumps; REPORT.md:198-202 typing split recorded). Producer
`tools/re/offline_dump/dump2/extract_ai_graphs.py` → `/tmp/opencode/dump2/static_extract/ai_graphs.json`
counts `{behavior_trees:1, blackboards:1, env_queries:11, anim_blueprints:50} errors:0`
(REPORT:193). BT is trivial: `BT_WaitInfinite` = Selector + `BTTask_Wait WaitTime=0.1`
(extracted dump verified this session). BB_NPC_Base = 40 typed keys, all `instance_synced=false`
(producer keys listed this session: TargetActor Object, LastKnownLocation Vector, … AlarmInstigator).
Generated `game/data/generated/ai/ai_graphs.json` (41.2K, schema `tat2.ai_graphs/1`, wired by
`tools/parse_ai_graphs.py`) carries full EQS options/generators/tests (verified: EQS_FindRangedAttackLocation
SimpleGrid 1500/250 + Distance test; EQS_ReactionEvaluator_Default ConditionalRoleAISet generator).

**Port evidence.** `behavior_tree.gd` (164) implements Selector+Wait honestly, everything else
counted STILL_UNVERIFIED stub (:24,90,116,124). `blackboard.gd` (176) typed store, synced-key
passthrough synthetic-only. `eqs.gd` (530) fixture-world evaluator: generators
ActorKnowledge/SmartObjects/ContextualLocations/AIDependentDonut/ConditionalRoleAISet are
UNRESOLVED-counted (:44-61 header); scoring needs authored equation+span or it refuses to invent.
**Zero runtime consumers:** grep `game/src` for graphs/behavior_tree|blackboard|eqs = only
self-preloads; sole consumer is `game/tests/test_ue_ai_graphs.gd:29-32`. Guard/civilian SEARCH
and reaction scoring that shipped EQS does are hand-coded elsewhere (guard_ai EQS-band constants
:136,1959,2003; animation_library.gd:643,652 comments only).

**Divergence.** Data is fully produced; runtime is a test-only fixture. The shipped EQS that
matter (ReactionEvaluator scoring for investigator/chaser selection, FindRangedAttackLocation
band, FindInitialInvestigationLocation donut) are approximated by constants/arrival order.
**Closer:** wire `eqs.gd` (or its band math) into guard SEARCH/reaction claims; BT/BB keep as-is
(ship no other BT — DELETE candidate only if Wave-2 proves BT_WaitInfinite dead in shipped maps;
not proven here).

## T02-04 — `DA_CombatCombos` vs guard melee — **PORT-MISSING (data trivial, consumer absent)**

**Shipped evidence.** `extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json`:
`TATAICombatCombosAsset` with `Combos` = 3× `{ComboName:"L L", AbilityTags:[Ability.Melee.Attack.Light ×2]}`
(verbatim this session). Class is NEEDS-PRODUCER in unparsed86 (`unparsed86.md:61` "consumer guard
melee combo logic in guard_ai"); producer `extract_class_assets.py` emits it
(`/tmp/opencode/dump2/static_extract/class_assets.json` `/classes/TATAICombatCombosAsset`,
`consumer_hits: {files:0}`).

**Port evidence.** Guard melee is a single-swing system: `guard_ai.gd:128 MELEE_DAMAGE 10.0`
(CT_Melee_RangedAttackDamage), `:129 MELEE_COOLDOWN 2.0`, authored CombatHitbox window
0.920-1.170 s / 2.133 s swing (:85-86, :933-950 `_tick_attack_hit_window`/`_apply_guard_melee_hit`),
DamageRadius 100 cm (:131, GA_MeleeRangedAttack). Grep `CombatCombo|DA_CombatCombos` over
`game/src` = 0 hits (only lock-combination false positives in game_data.gd:1788).

**Divergence.** Shipped data authors a 2-light combo vocabulary; port swings once per cooldown.
With 3 identical "L L" rows the *observable* delta is likely nil today — but the consumer is
absent, so any future distinct combo row would be silently ignored. Verdict PORT-MISSING, not
REWRITE: nothing to rewrite until a consumer exists.
**Closer:** Wave-2: either wire combo sequencing into the melee swing (consume DA_CombatCombos
rows) or prove Ability.Melee.Attack.Light is the only reachable tag (then record as
documented no-op, keep data).

## T02-05 — Utility drowsy `UBS_Drowsy_*` / `UBE_Drowsy_Sleep` — **PORT-MISSING (evaluator), KEEP knock-out numerics**

**Shipped evidence.** `UBS_Drowsy_Neutral`: Behaviors=[{Name:"Sleep", Weight:20.0,
MomentumBonus:0.2, Behavior:UB_Drowsy_Sleep_C, Evaluator:UBE_Drowsy_Sleep}] (verbatim).
`UBE_Drowsy_Sleep` (UtilityStateEvaluator): 2 considerations, both `RC_BoolIsFalse` —
"Am I not Dead/Unconcious?" (HasGameplayTag Condition.Negative) and "Is ability on cooldown?"
(IsOnCooldown `AI.Escalation.Drowsy.Asleep.Cooldown`), TargetingFlags=1. Companion chain:
`GA_Drowsy_Asleep_C` (OSEGameplayAbility), `GE_State_Drowsy_Asleep_C` Infinite, 15.0 s magnitude,
owned tag `AI.Status.Escalation.Drowsy.Asleep…`, `GA_State_Drowsy_C` (TATGameplayAbility_Escalation).
Classes NEEDS-PRODUCER (`unparsed86.md:93-94`).

**Port evidence.** Grep `UBS_Drowsy|UBE_Drowsy|UtilityBehavior` over `game/src` +
`game/data/generated` = 0 (only BB key name `UtilityBehaviorName` in ai_graphs.json).
Port drowsy = Alertness.KNOCKED_OUT: escalation row "Drowsy" (`guard_ai.gd:126`), x0.1 vision
(:689-690), `ko_timer` countdown (:1804-1806), civilian mirror `civilian_npc.gd:154-156,311`
(60 s KO + Drowsy). GA/GE drowsy links are asserted by probe only
(`probe_abilities_440.gd:80-90` cooldown GE tags) — runtime GAS not simulated.

**Divergence.** Shipped sleep is a *utility decision* (weight 20 + momentum 0.2, gated on
not-dead/not-unconscious and off-cooldown). Port sleep is a timer state entered on damage/KO.
Numerics that ship (Drowsy sight row, x0.1, 60 s civilian KO) are kept; the choice architecture
is absent — matters when a conscious-but-drowsy guard should *choose* sleep vs patrol.
**Closer:** Wave-2: implement the 2-consideration evaluator (both inputs are tag/cooldown
booleans the port already tracks via HearingData/escalation) or prove UBS_Drowsy_Neutral is
unreferenced by any controller dump (grep extracted controllers for UBS_Drowsy — not done this wave).

## T02-06 — Targeting considerations ×9 — **PORT-MISSING consumer (assets LIVE in shipped trees; DELETE refused)**

**Shipped evidence.** 9 DAs under `AI/StateTrees/Targeting/` (ClueGiveablePlayer, ForcedAgroActors,
Guard, HostileActor, IncorrectOrBrokenActor, PlayerTool, Projectiles, SuspiciousActor,
UnconciousNPC). Each is a `TATStateTreeTargetingConsiderationInput_*` leaf:
Distance MaxDistance 1500/10000 cm, CheckUtilityTargetingGroup TagQuery
(`AI.Behavior.TargetingGroup.Projectile` / `…SmartObject.PlayerTool`), DetectionMatches
(Identified / ≥Identifying), AlertnessMatches EqualTo, HasIndividualKnowledgeOfTarget
(`IndividualKnowledge.IncorrectObject.CantReach`, `AI.Knowledge.Observed`) — all read this session.
**Consumers in shipped trees (proven):** `ST_Civilian.json` ("Add Targeting Groups" :5872,
"Extract Target From Targeting Group" :6219/:6398/:6671, "Main Targeting Group Matches" :6920),
`ST_Guard.json`, `ST_ClueGiving.json` (grep this session). Producer already emits them:
`tools/parse_state_tree.py:253,1009,1430,1571` → `guard_behavior.json targeting_considerations`
list len=9 (verified this session, with considerations/inputs/response curves).
`unparsed86.md:83` classified NOT-CONSUMED-PROVEN because "gd grep TargetingConsideration=0" and
"port ST is PORT_DECISION shadow" — that is a *port* absence, not clipped in
`tools/parse_state_tree.py:1317` sweep. The task's "in coverage.gd?" probe: **no** —
`grep targeting game/src/ai/statetree/coverage.gd` = 0; coverage.gd counts tasks/conditions only.

**Port evidence.** Zero GDScript consumer: grep `targeting_considerations` over `game/src` = 0;
only `test_w9p4_statetree.gd:1612` (fixture `"targeting_considerations": []`) and
`tools/check_logic_data.py:1354-1375` (validates producer output). Bindings admit the gap:
`guard_bindings.gd:127,131` "PORT GAP (vacuous): no targeting-group registry".
`check_logic_data.py:86` even pins `AI.Status.Escalation.Drowsy.Asleep: 0.1` as a vision anchor.

**Divergence / verdict reasoning.** These are *live shipped inputs* to ST_Civilian/ST_Guard/
ST_ClueGiving targeting tasks — DELETE would violate program rule 4 (needs shipped-absence
proof; inverse proven). So: **PORT-MISSING** (build the targeting-group registry + consideration
evaluator in bindings), shadow path in `coverage.gd`/test fixture is NOT a deletion candidate
until a real consumer lands; if Wave-2 cannot wire one, the honest label is STILL_UNVERIFIED gap,
never DELETE.
**Closer:** implement `Extract Target From Targeting Group` against the 9 emitted leaves
(distance/tag/detection/alertness/knowledge inputs are all scalar/tag checks).

## T02-07 — `civilian_npc` + `guard_roster` + `guard_carried_item` — **KEEP roster/carried / PORT-MISSING civ subtrees**

**Shipped evidence.** Civilians: `AIC_Civilian` own sight config (Fresh 1500/2000 cm 50° half,
Mindful 2000/2500, Vigilant 2500/3000 — `civilian_npc.gd:8-14` cites), `CT_AIStats`
CivilianBaseHealth 40 / Knockout 60 s, `ST_Civilian` 73 states + `ST_TriggerFlee_Civilian` 17 +
`ST_Subtree_Flee` 32. Roster: 7 guard buckets `DA_SpawnBucket_*` (KeyHolder, Hauntstable,
PrivateSecurity{,_Lanterns}, StandardGuards_Bouncers, _Lanterns, _PrivateSecurity_JasperingHall_Lantern)
— `Entries[].ClassToSpawn` read verbatim this session (e.g. KeyHolder→`BP_GuardSecurity_KeyHolder_C`).
Carried key: KeyHolder bucket `carries_key:true` (`guard_roster.gd:49-59`).

**Port evidence.** `civilian_npc.gd` (850): WANDER→FLEE→COWER→DOWNED FSM (:18-22 header honestly
lists unimplemented: clue giving, EQS cower search, civ VO, staged detection meter), authored
speeds 2.0/4.25 m/s (:31-36), hearing 25 m (:85), HP40/KO60 (:97-99). Wander radius 6 m is
labelled `HARD_LIMIT … port decision` (:62-63, grep WanderRadius extracted = 0 — honest).
`guard_roster.gd` (283): transcribed 7 buckets with Super-chain profile cites (KeyHolder→Bouncer
via `BP_GuardEnforcer_Club.json:248-250` :52-55), `roster_for()` + `produced()` seam reading
`spawners.json guard_buckets` (:174) — **producer gap proven**: `tools/parse_spawners.py:186
BUCKET_KIND` has only 4 kinds (Bottles/Ammo/Health/Civilians); generated `spawners.json` buckets
list len=8, `guard_buckets` absent (python this session) → roster runs on contract rows
(`source="contract"`), KeyHolder ∄ in live spawns until T01 spawner data lands (header :11-22).
`guard_carried_item.gd` (29): thin proxy, routes `interact()` through owner gate (:24-29,
P1 pickpocket-bypass fix comment) — KEEP.

**Divergence.** Civilian clue-giving (`ST_ClueGiving` 9 states) + EQS cower point are shipped
and absent; civilian detection is single-gate vs staged meter. Roster profiles/models are right
but data-unbound (spawners.json never emits guard buckets; level `TATSpawnerComponent` binding
not in level dump).
**Closer:** Wave-2: emit `guard_buckets` in parse_spawners (7 buckets above) + bind markers;
port ST_ClueGiving/EQS cower into civilian FSM.

## T02-08 — `reaction_roles` + `ranged_attack` — **KEEP (authored caps/curve verbatim; scoring is the gap)**

**Shipped evidence.** `DT_ReactionEvents.json` 8 rows read verbatim this session:
HeavyStim (Standby default, Investigator max2 grace0.5, `EQS_ReactionEvaluator_Default`),
SawIncorrectObject (None, Fixer max1 grace0.0), Combat (RangedAttack default, Chaser max1
grace5.0, EndWhenNoConditional=false), Footstep/Landed/Panting/Footstep_Running (Investigator
max2 grace0.0 + Standby-0, Default None), Phonograph (Investigator max0). Ranged:
`GA_MeleeRangedAttack` curve 0cm→10.0 / 2000cm→2.0 linear RCCE_Constant, DamageType.Shock,
GE shock 3.0 s ×1.1, cooldown 2.0 s, EQS band 200..1000 cm (`ranged_attack.gd:5-22` cites;
constants :42-56 `DAMAGE_NEAR 10.0, DAMAGE_FAR 2.0, EQS 2.0..10.0`).

**Port evidence.** `reaction_roles.gd` (390): caps/graces transcribed consts (:41-53),
`claim_hearing` :149-190 (cap+grace+seen-id anti-reopen :161-165), `claim_combat` :200-224,
`claim_fixer` :305-318, prune with body-event retention PORT_DECISION (:77-88, honestly labelled
"owner decision, not authored expiry"). `guard_ai` consumes: hearing claim :2612-2621 (standby
holds post), shout claim :2584-2598, downed-body claim :2229-2247. `ranged_attack.gd` (168):
`damage_at_m` linear clamp :78-84, `needs_reposition` band :91-95, accuracy-stack jitter honestly
absent (`accuracy_randomization_available()=false`, MapProperty unserialised :24-32).

**Divergence.** Registrant selection is arrival order, not EQS scoring — both files say so
(`reaction_roles.gd:30-32` "EQS_ReactionEvaluator_Default scored these in UE; the scoring query
is not recoverable"). Default-role *names* diverge on light rows (port Standby vs authored None,
:24-27 — observable hold-post matches). Fixer guard-side claimant unwired (:291-294).
**Closer:** Wave-2: score claims with `eqs.gd` EQS_ReactionEvaluator_Default (T02-03) or accept
arrival-order as STILL_UNVERIFIED; wire Fixer claimant.

## T02-09 — Investigator cap suite-97 (`1/3` vs `2/2`) — **KEEP test expectation / REWRITE timing anchor (803 ms grace in practice)**

**Shipped evidence.** DT HeavyStim Investigator max 2, grace 0.5 s (T02-08 verbatim).
**Port test.** `run_tests.gd:13535-13573` (91e): 4 guards, one `bottle` record via
`noise_bus.build_record(arena+Vector3(22,0,3), 10.0, null, "bottle", "")` (:13550-13557),
delivered synchronously `g3.call("_on_noise_record", record)` (:13558-13559), then counts
`state==1` (SUSPICIOUS=1) investigators and `state==0 && heard_as_standby>0` standby;
expect 2/2 or problem `"91e investigator cap: investigators=%d standby=%d want 2/2"` (:13568).
Plus registry check `claim_count(event_id)==2` (:13569-13570). Suite-97 header
`run_tests.gd:11046-11055` names "investigator cap" in its PASS line.
`CYCLE_4_STATE.md:32-33`: "Suite 97 investigator cap 1/3 vs 2/2 (inline leg; comments-only
roster commit cannot explain it — determinism check on final rerun)".

**Mechanism (traced this session).**
1. Bottle path: `hearing_data.gd:81 PORT_TAG_TO_STIM["bottle"]="AI.Stim.Hearing.ProjectileImpact"`;
   `noise_bus.gd:177 resolve_stim` → generated `hearing.json` ProjectileImpact row **severity Light**
   (15 m) — verified in `game/data/generated/gameplay/hearing.json` this session.
2. `guard_ai._hear` :2611 `severity = stim.severity` = "Light"; :2612-2618
   `claim_hearing(event_id, stim_tag, "Light", …)`.
3. `reaction_roles.investigator_policy` :132-143: stim tag `AI.Stim.Hearing.ProjectileImpact`
   is NOT in `LIGHT_ROW_STIM_TAGS` (:60-70 footstep/landed/panting only), severity Light →
   fallthrough :143 `{cap:2, grace_s:0.0}` (**zero grace**, not HeavyStim 0.5 s).
4. `claim_hearing` :184-185: first caller opens event at `opened_ms=now`; `open = now-opened <= 0`.
   The 4 `_on_noise_record` calls run back-to-back in one synchronous loop — all within the same
   millisecond *usually*, so claims 1-2 grant, 3-4 standby → 2/2. **But** each `_hear` does real
   work first (weather scope probe :2460, entity-ray occlusion :2517-2524, `ReactionRoles.prune`
   :2610) and the clock is wall-clock `Time.get_ticks_msec()`. If claim 3 lands ≥1 ms after
   claim 1, `open=false` → standby even with cap free → **1 investigator / 3 standby**.
   That matches CYCLE_4's "1/3" exactly (1 grant, 3 standby — note suite prints investigators/
   standby, so "1/3" = 1 investigator, 3 standby).
5. Why intermittent: on a fast/idle host all 4 claims share one ms → pass (commit `f88e0dc1`
   claims "suites 53/95/97 PASS" serialized — that commit only re-pinned KeyHolder profile,
   no cap-logic change). Under parallel-gate load (142 gates, CYCLE_4_STATE:21) a >1 ms gap
   between claim 1 and claim 3 flips it. The inline leg is also sensitive to `prune`
   (:2610 runs before each claim; `prune` :331 evicts events older than grace+1000 — not the
   trigger here) and to `_seen_events` (:180 stamps `now+grace+1000`; with grace 0 a re-claim
   after prune reads standby — second-order).

**Hypothesis verdict:** wall-clock millisecond grace (0.0 s authored for light rows) sampled at
four sequential synchronous calls is a race the test cannot deterministically win. Root cause is
the *test harness clock*, not roster logic (roster commit was comments-only — CYCLE_4_STATE:32
already suspects this). Authored semantics (grace 0.0 = same-instant registrants only) also mean
shipped UE codes claims by EQS score within the tick, not by ms arrival — the port's ms clock is
the invented part.
**Closer (Wave-2):** inject the emission stamp — `noise_bus.gd:184` already stamps `emitted_ms`
with comment "claim_hearing's signature is unchanged (guard-side anchoring is an L1 follow-up)".
Anchor `opened_ms`/`now_ms` to `record.emitted_ms` in `_hear` (all 4 listeners share one stamp →
deterministic 2/2), keep authored 0.0 grace. Regression: suite-97 91e under artificial delay
between claims must still pass with shared stamp, fail without. **Not verified by run** (no Godot
this wave) — mechanism traced statically; Wave-2 must prove fail-pre/pass-post via godot_locked.

## T02-10 — Patrol/route: `guard_placement` + nav graphs — **KEEP placement rule / REWRITE nav-link consumption**

**Shipped evidence.** Patrol: `APatrolPath` points with `WaitSeconds/WaitDeviation/HasFacing/
Facing/EPatrolPointType` (673 authored points: 668 PatrolToLocation, 5 SmartObjectInteraction —
`guard_bindings.gd:16-20`); `ST_Patrol` binds WaitSeconds→Duration, WaitDeviation→RandomDeviation.
Nav live: `/tmp/opencode/dump2/nav/old_manor.{edges,doorlinks,tlinks90}.json` this session —
edges schema `tat2.dump2.nav_edges/1` links list; tlinks90 counts {tiles:1469, polys:9059,
links:1487} params border 25 cm/max_dz 120 cm; doorlinks counts {doors:178, links:225,
doors_with_polys:54} (note: REPORT.md:67-70 says doorlinks 284 / doors_with_polys 63 — the
on-disk D2E107 regeneration differs; recorded, not reconciled). REPORT:266-272: graph
18,538→20,852 edges with tlinks+doorlinks. Authored nav bins:
`game/data/generated/nav/{ftue,guildhall,old_manor}.nav.bin` + manifest (ls this session).

**Port evidence.** `guard_placement.gd` (114): SpawnGroup-membership rule, fail-closed on missing
spawn data (:23-31 header; Guildhall 116 Always/None census cited), 2 m grounding skip.
Patrol service: `guard_ai.gd:2255-2328` (`_patrol_service_waypoint`, wait roll uniform
`[max(0,base-dev), base+dev]` :2290-2299, yaw `-(yaw+90°)` :2310, Loop/PingPong :2321-2328);
mission assignment `mission_controller.gd:5403-5411,5552-5565`.
Nav runtime: `nav_runtime.gd` (834) builds Godot NavigationRegion3D from authored TAT2NAV1 bins
(never bakes from collision :7-12), door links ≥70° open (:20-24); `nav_steering.gd` (249)
degrades to straight-line + wall-ray hold when no map (:18-33 header). **Live tlinks/doorlinks
JSON are NOT consumed by the port** — grep consumed only via tools (nav_tlinks.py/nav_doorlinks.py
producers for dump2 servo); port nav comes from `.nav.bin` tiles + baked off-mesh links
(nav_runtime header counts: Guildhall 221 off-mesh → 80 links).

**Divergence.** (a) Shipped Recast tile-border links (1,487 @90 cm) exist only in the dump2
graph, not in port `.nav.bin` consumption — port relies on authored off-mesh records (80 links)
+ door links; border-straddling patrols may detour/fail where shipped walks across.
(b) Doorlink count drift (225 on disk vs 284 quoted) — one of them is stale; Wave-2 must recount
from `old_manor.doorlinks.json counts` before citing. (c) Route-NPC coverage gap is selection,
not nav: `probe_route_npcs.gd:1-35` S19 portico uncovered (34.6 m nearest) post BC-72 cap removal.
**Closer:** Wave-2: audit `parse_nav` tile-border handling vs tlinks90; recount doorlinks;
re-run probe_route_npcs serialized (not verified here).

---

## Cross-lane summary

- Interpreter/tree_model/producer chain (21 trees, BT/BB/EQS data, roster transcription,
  reaction caps, ranged curve) is evidence-sound — KEEP. All divergences are *authority* gaps:
  FSM-not-ST control (01/02), fixture-only EQS (03), absent targeting registry (06), absent
  utility evaluator (05), arrival-order scoring (08), ms-clock grace race (09), unbuilt
  spawner bucket data (07), unconsumed border nav links (10).
- PORT_DECISION hits in T02 files (guard_ai 8, civilian 2, reaction_roles 1): only astral
  (:2344/:627/:713) and body-event retention (reaction_roles:77) are expansion/owner-shaped;
  eye-glow/keys/mesh pairs need owner-rule reclassification in Wave 2.
- r2 this session: `strings` on shipping exe shows engine StateTree enums + game classes
  (`TATAICombatCombo`, `TATAIReactionEventConfig`, `TATAITargetingEvent_*`) — no tick body;
  consistent with REPORT N4 TERMINAL. `r2 iz` returned no rows in the window (hint only) —
  recorded as not-proven, strings fallback used.
- Nothing in `game/` or `tools/` edited; Godot/Ghidra/drive.sh not run. All behaviour claims
  above are static traces = **not verified** until Wave-2 serialized runs.
