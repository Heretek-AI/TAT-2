# T02 — Guard & Civilian AI (Wave 1 dossier, READ-ONLY, depth-2 merged)

- HEAD: `b5ee979cd2c032415acc325460e581850bba0496` (cleanup commit; draft began at `970f1ccc`,
  HEAD moved during wave — all lane workers re-verified against current tree where noted)
- Scope: `game/src/ai/*` (guard_ai 3550, civilian_npc 850, guard_roster 283, guard_carried_item 29,
  reaction_roles 390, ranged_attack 168, statetree/* 8 files / 4300 lines, graphs/* 870, nav_runtime 834,
  nav_steering 249) + `game/src/missions/guard_placement.gd` (114).
- Method: 10 depth-2 lane workers + lead traces, file:line only. Nothing run under
  Godot/Ghidra/game/drive.sh = behaviour **not verified**. r2 6.2.6 + `strings` read-only only.
- Live ST evidence: `/tmp/opencode/dump2/D2E112/series_s210.jsonl` is the **Den baseline**:
  288 rows = 160 ST-class rows all `run=4` (128×StateTreeAIComponent + 32×StateTreeComponent,
  5 ST objects) + 128 non-ST rows with no `run` field (64 sight + 32 hearing + 32 turret);
  `changes>0 = 0`, ST `frames=0`, hearing events empty, `speed_of_sound_sq=0.0` (recounted).
  OldManor `2875 rows / 500 run=0 / 20 objs`, Guildhall `504 run=0 / 24 objs` quoted from
  D2E44/D2E3 via `docs/loop/dump2/SUMMARY.md:44-47`, `REPORT.md:25,37,57,284` — logs not re-read.

## Counts

| Primary verdict | Lanes |
|---|---|
| KEEP (component) | T02-02 interpreter/tree_model/trace/coverage/events; T02-03 BT, BB; T02-07 roster (data-unbound), carried; T02-10 placement, patrol, `.nav.bin` runtime |
| REWRITE | T02-01 FSM→ST cutover (subset); T02-02 bindings-to-authority; T02-03 EQS producer+wiring; T02-08 scoring selection (open); T02-09 clock anchor |
| PORT-MISSING | T02-02 patrol writer + 11 event tags; T02-04; T02-05 evaluator; T02-06 consumer; T02-07 civ subtrees; T02-08 Fixer path; T02-10 dump2 JSON consumption |
| DELETE | **none** — every candidate refuted by shipped-consumer proof (T02-05/T02-06) or unproven liveness (T02-03 BT) |

---

## T02-01 — `guard_ai.gd` tick/alertness vs BP/CDO — **REWRITE (subset: FSM→ST cutover); numbers KEEP**

**Shipped.** `AIC_GuardBase.json` `_EscalationStateToSettings`: Fresh 2000/2500 cm (:1448-1449,
half 40° :1451), Mindful 2000/2500 (:1461-1462), Vigilant 2000/2500 (:1474-1475), Drowsy 3000/3500
(:1435-1436, half 60° :1438); HearingRange 2500 (:1398); `DA_AIStatesToSpeed_Guard` Neutral 150
(:17) / Suspicious 170 (:26, no Alerted row); `BP_Guard_Base.json` MaxWalkSpeed 250 (:2279);
`AIC_Bouncer.json` Fresh 2500/3000 (:362-365), Mindful/Vigilant, **no Drowsy row**.
`guard_behavior.json` stats: 21 trees / 459 states / 467 transitions, `ST_Guard` 126/148.
Live missions tick `run=0` (above); Den does not.

**Port.** Enum `Alertness{…,SEARCH:23,KNOCKED_OUT}` :18-25; `_physics_process` :1801, KO
early-out :1804-1812, sight ramp :1827-1865, "hand FSM is sole movement authority" :1900-1902,
`_st_shadow.tick` :1904-1905. Thresholds 15/45/100 :241-243 admitted no-UE-source (:235-238,:1831).
Speeds 1.5/1.7/2.5 :63-65; `[KO→Drowsy]` :126, x0.1 :689-690 (`hearing_data.gd:148,508-509`).
SEARCH invented: rank 2 :250, fallback decay 7.0 s :223, `decay_step_detection` :1721-1732.
PORT_DECISION: 7 live (:149,398,492,2344,3083,3203,3394) + 1 downgrade note (:237).

**Divergence.** Shipped authority is `ST_Guard` on `StateTreeAIComponent`; port authority is a
6-value FSM. Sight/speed/decay *numbers* match CDO. SEARCH + 15/45/100 thresholds have no
shipped row. **Closer:** T02-02 bindings cutover, not a guard_ai rewrite.

## T02-02 — StateTree interpreter/bindings/shadow_runner — **KEEP engine / REWRITE bindings / PORT-MISSING writer+tags**

**Shipped.** 21 trees, 459/467, nodes 566, bound_bindings 676 (`guard_behavior.json:22-36`);
17 `StateTreeEvent.*` tags (:71). Live above.

**Port.** `interpreter.gd:186 tick`, priority `:33-34`; `bindings.gd:22-30` statuses + RUNNING=0…UNSET=4.
Shadow default-off: `shadow_runner.gd:4,47,104-105`; patrol **refused inert** `:11-18,110-117,155-160`,
`guard_bindings.gd:194-195 mutates()==false`. 6 emitters `events.gd:60-67` (pushes `guard_ai.gd:1558,1569,
2014,2100,2114,2549,2559` via `_st_push:2122-2124`); 11 PORT GAPs `guard_bindings.gd:95,99,103,107,111,115,
119,123,127,131,141`. Stale headers contradict EMITTERS: `events.gd:16-18` + `guard_bindings.gd:40-45`
still say "one live emitter".

**Divergence.** Only patrol-shaped path driven (`guard_bindings.gd:10-16`); smart-object/EQS/ability/
lockdown/revive/combat tasks UNSUPPORTED (:27-39); sole `fully_covered` tree is vacuous
(`ST_Subtree_IntruderNoLongerSuspicious`, `coverage.gd:55-69`); UNKNOWN conditions = FALSE
(`interpreter.gd:52-54`). **Closer:** close 11 tags + knowledge/targeting/focus/blackboard/VO
bindings, add `mutates()==true` subclass, flip authority. Do not rewrite interpreter/tree_model.

## T02-03 — BT/BB/EQS — **KEEP BT/BB / REWRITE EQS (producer drops 2/13)**

**Shipped.** `BT_WaitInfinite`: Selector "Wait Infinite" + `BTTask_Wait_1 WaitTime=0.1`, BB_NPC_Base.
BB: 40 keys all `instance_synced=false` (Object9 Vector7 Bool6 Int4 Float4 Tag3 Enum2 Rotator1 Name1
UtilityStateTarget1 SOClaimHandle1 Class1). EQS census **13 files**; producer emits 11.

**Producer bug (correction to draft).** `extract_ai_graphs.py:157-163` + inlined
`parse_ai_graphs.py:158-163` bucket by `entries[0].Type` only, dropping:
`EQS_FindInvestigationLocation.json` (entries[0]=AIDataProvider; real QueryName `EQS_FindHidingSpot`)
and `EQS_FindSharedTargetPartner.json` (unique generator `EnvQueryGenerator_SharedTargetPartners`,
absent from generated/`eqs.gd`). Loss pinned as `EXPECTED_COUNTS env_queries=11` (`parse_ai_graphs.py:47`).
Generated 11 fully enumerated by worker (generators/tests per query in lane block).

**Port.** `behavior_tree.gd:87-164` Selector+Wait exact, others stubbed-counted; `blackboard.gd` 9/12
types mapped (`:29-39`), UtilityStateTarget/SOClaimHandle/Class passthrough "any" (:175-176).
`eqs.gd`: fixture-ok `{SimpleGrid,Donut,CurrentLocation}` :64-68, UNRESOLVED prefixes :69-75 —
only 2/11 generated gens fully fixture-ok; Dot/GameplayTags/TraceScore UNRESOLVED (:241-255,359-368).
Zero runtime consumers (sole consumer `test_ue_ai_graphs.gd:29-32,90-102`).

**Closer:** scan all entries not [0], EXPECTED 11→13, regen, handle `EQS_FindHidingSpot` +
SharedTargetPartners, wire ReactionEvaluator/InitialInvestigation/Ranged/Cower into guard/civ.

## T02-04 — `DA_CombatCombos` vs melee — **PORT-MISSING**

**Shipped.** `DA_CombatCombos.json:9-43`: 3 identical `{ComboName:"L L", AbilityTags:[Light,Light]}`;
producer `consumer_hits files:0`.

**Port.** `MELEE_DAMAGE 10.0` :128, `COOLDOWN 2.0` :129, `RADIUS 1.0` :130-133, hitbox 0.920-1.170 s
of 2.133 s :85-87, swing :2024-2031, hit :976,982,1003, tick :1012,1035-1036 (one contact, clock nulled).
Grep `CombatCombo|DA_CombatCombos|Ability.Melee` over `game/src` = **0**.

**Divergence.** 2-step Light sequencing authored, single swing shipped; delta nil today (rows
identical), future distinct row silently ignored. **Closer:** wire sequencing or prove Light-only reachable.

## T02-05 — Utility drowsy — **PORT-MISSING (evaluator); KEEP KO numerics** ✅ consumer now proven

**Shipped.** `UBS_Drowsy_Neutral:9-22` Sleep Weight 20.0 Momentum 0.2 → `UB_Drowsy_Sleep_C`
(`Ability Class GA_Drowsy_Asleep_C` :184-190) via `UBE_Drowsy_Sleep` (:39-68: TargetingFlags 1;
"Am I not Dead/Unconcious?" HasTag `Condition.Negative`; "Is ability on cooldown?"
`AI.Escalation.Drowsy.Asleep.Cooldown`; both `RC_BoolIsFalse`). `GE_State_Drowsy_Asleep` Infinite
(magnitude 15.0 **inert**); operative 15 s is `GE_State_Drowsy_Asleep_Cooldown` HasDuration.
**Consumer live (correction):** `DA_Escalation_Drowsy` injects UBS on
`AI.UtilitySystem.InjectionTags.Neutral`; mapped `Drowsy→DA_Escalation_Drowsy` in
`AIC_GuardBase.json:1511-1515` + `AIC_Civilian.json:722-726`. DELETE refuted.

**Port.** Grep UBS/UBE over `game/src`+generated = 0. KO FSM: :126, :689-690, :1804-1806;
civilian :310-311 (60 s). No weight/momentum choice, no cooldown gating, no conscious-drowsy decision.

**Closer:** implement 2-consideration evaluator (inputs already tracked) wired to escalation Drowsy.

## T02-06 — Targeting considerations ×9 — **PORT-MISSING; DELETE REFUSED (all 9 live)**

**Shipped (9 DAs, `TATStateTreeTargetingConsiderations`).** ClueGiveablePlayer (Dist 1500 +
IsClueInteractable + LineTrace BlockAllDynamic); ForcedAgroActors (TargetingGroup SmartObject.PlayerTool
+ Dist 1000 + Visibility); Guard (Alertness EqualTo + Dist **5000** + HasTrait Guard + AccessibleZone +
TagQuery + Visibility); HostileActor (Detection =Identified + Attitude Hostile + TagQuery ×2);
IncorrectOrBrokenActor (Knowledge CantReach/Observed + TagQuery + Visibility); PlayerTool
(TargetingGroup + Dist 10000 + HasPath + SlotAvailable); Projectiles (TargetingGroup Projectile +
Dist 1000 + Visibility); SuspiciousActor (Detection ≥Identifying + TagQuery ×3 + Visibility);
UnconciousNPC (Dist 10000 + Attitude Hostile + TagQuery + Visibility).

**Shipped consumers:** `ST_Guard.json` Add :10276, Extract ×5, Matches :11961+, Assets :13380-13404 (7);
`ST_Civilian.json` :5872/:6219/:6398/:6671/:6920, Assets :7643-7655 (4); `ST_ClueGiving.json` :606/:646,
Asset :868 (1) — union = all 9. Producer emits len=9 (`parse_state_tree.py:1382` sweep, `:966,1009,1429,
1564,1571`; `guard_behavior.json` 36 considerations). `unparsed86.md:83` NOT-CONSUMED-PROVEN is stale
(port absence misread as shipped absence).

**Port.** `game/src` grep Targeting = 0; `coverage.gd` grep = 0; only fixture
`test_w9p4_statetree.gd:1612` + validator `check_logic_data.py:1354-1375`. Bindings vacuous
`guard_bindings.gd:125-131,172-173`.

**Closer:** targeting-group registry + evaluator in bindings; until then STILL_UNVERIFIED, never DELETE.

## T02-07 — Civilian / roster / carried — **KEEP numbers+roster+carried / PORT-MISSING civ subtrees**

**Shipped.** `AIC_Civilian` sight Drowsy 1000/1500 10°, Fresh 1500/2000 50°, Mindful 2000/2500,
Vigilant 2500/3000 60°; Hearing 2500 cm. `CT_AIStats` HP 40 / KO 60 / regen 5.
`ST_Civilian` 73 + TriggerFlee 17 + Flee 32 + ClueGiving 9. `BP_NPC_Base` walk 200 + sprint_inc(base
225, fwd 0); Hauntstable speed 75 (guard 150/170). Roster buckets 7/7 `ClassToSpawn` match
`AUTHORED_BUCKETS` verbatim (worker-checked all 7).

**Port.** `civilian_npc.gd`: speeds 2.0/4.25 :63-65, wander 6.0 HARD_LIMIT :66-68 (grep
WanderRadius extracted = 0), hearing 25 :79, HP/KO :90-92; unimplemented list honest :21-25
(ST_ClueGiving, EQS cower, civ VO, `DA_DetectionSettings_Civilian` ramp — asset exists, port
single-gate `_scan_for_thief` :631-649). Header prose omits civilian Drowsy row (present
`sight_model.gd:209-218`). `guard_roster.gd`: `produced()` false today (:187-189) — producer gap:
`parse_spawners.py:186-191 BUCKET_KIND` 4 kinds only; `spawners.json guard_buckets` ABSENT
(buckets len 8) → contract rows only. `guard_carried_item.gd:24-29` routes via owner gate — KEEP
(minor: silent no-op if owner null).

**Closer:** emit `guard_buckets` (7) + bind spawner markers; port ClueGiving/EQS-cower/ramp.

## T02-08 — Reaction roles + ranged — **KEEP numbers / PORT-MISSING Fixer (entire path dead) / REWRITE-open scoring**

**Shipped DT (8 rows verbatim):** HeavyStim Standby, Investigator 2/0.5/EQS; SawIncorrectObject
None, Fixer 1/0.0/null; Combat RangedAttack, Chaser 1/5.0/EQS, EndWhenNoCond **false**;
Footstep/Landed/Panting/Running None, Investigator 2/0.0/EQS + Standby 0; Phonograph Investigator **0**.
Ranged: curve (0cm→10.0)(2000cm→2.0) linear RCCE_Constant; GA delays 0.1/1.5/0.75, 1 shot, radius 100,
Shock; GE cooldown 2.0 s; GE shock 3.0 s ×1.1; accuracy stack 10 s limit 3; EQS band 200..1000 cm.

**Port.** Consts :40-61 (ranged) / :41-53 (roles) verbatim; `claim_hearing:149-190`,
`claim_combat:200-224`, `claim_fixer:305-318`; consumption `guard_ai.gd:2229-2247,2584-2598,2612-2621,
2041-2066,2088-2105,2130-2140`. Arrival-order admitted :29-32; port Standby vs authored None on light
rows (name-only, :24-27). **Fixer correction:** `claim_fixer` has **zero callers in `game/`** and
`swinging_door.announce_saw_incorrect_object` (`swinging_door.gd:1249-1252`) itself has **zero callers**
— both halves dead, wider than draft. Open: GA CDO ScalableFloat `Value 12.0` beside curve ref
(`GA_MeleeRangedAttack.json:2218`) — composition unproven; unused delay/radius consts.

**Closer:** EQS-score claims or formal STILL_UNVERIFIED; wire Fixer end-to-end; anchor grace to
`emitted_ms` (T02-09); prove 12.0-vs-curve.

## T02-09 — Investigator cap suite-97 — **KEEP expectation 2/2 / REWRITE clock anchor**

**Shipped.** HeavyStim Investigator 2 / grace 0.5 (`DT_ReactionEvents.json:26,36-37`). No generic
Light or ProjectileImpact DT row — port Light fallthrough mirrors named light rows by inference.

**Chain (worker-verified end-to-end, hypothesis PARTIAL).** Test `run_tests.gd:13535-13573`:
4 guards, one `bottle` record (:13550-13557), sync loop (:13558-13559), expect 2/2 (:13567-13568) +
`claim_count==2` (:13569-13570) — note test comment :13535 calls it "heavy stimulus", **wrong**:
bottle→`AI.Stim.Hearing.ProjectileImpact` (`hearing_data.gd:81`), severity **Light**
(`hearing.json:297-306`), `_hear` :2611 → policy fallthrough `{cap:2, grace_s:0.0}`
(`reaction_roles.gd:143`, tag absent from `LIGHT_ROW_STIM_TAGS:60-70`) → `claim_hearing:184`
`open = now-opened <= 0` on wall-clock `Time.get_ticks_msec()` (:2617) after weather :2460 +
occlusion :2517-2524 + prune :2610 work.
**Boundary correction:** flip needs ≥1 ms between claim1 and **claim2** (not claim3) → 1/3.
`emitted_ms` stamped `noise_bus.gd:184` with **zero consumers in `game/src/ai/`**.
`CYCLE_4_STATE.md:32-33` quote verified via `git show aa9a036d` (file deleted by HEAD cleanup `b5ee979c`).

**Closer:** pass `record.emitted_ms` (fallback wall clock) as `now_ms` at `guard_ai.gd:2617` +
shout `:2589`; regression = suite-97 91e with injected >1 ms inter-claim delay, fail 1/3 pre / pass 2/2 post (**not verified by run**).

## T02-10 — Patrol/route + nav — **KEEP placement/patrol/nav.bin / PORT-MISSING dump2 JSON consumption**

**Shipped.** `APatrolPath` 673 points (668 PatrolToLocation, 5 SmartObjectInteraction).
Live nav (on-disk counts): tlinks90 `{tiles:1469, polys:9059, pairs_checked:8856, links:1487}`;
doorlinks `{doors:178, links:225, doors_with_polys:54}`; edges schema + 1709 links, no counts key.
**Conflict:** `REPORT.md:261,267-270` says doorlinks 284 / with_polys 63 / merged 1765 — stale vs disk.

**Port.** `guard_placement.gd:20-30,96-114` SpawnGroup rule (all Always/ungrouped, authored order,
2 m skip :80-89); patrol :2255-2328 (wait uniform :2290-2299, yaw :2305-2311, Loop/PingPong :2316-2328);
`nav_runtime.gd` builds from `.nav.bin` (Guildhall 2958/14709/221→80; OldManor 1469/9059/216→64;
manifest matches), door links ≥70° :53,283-408; `nav_steering.gd:159-222` degrade+hold.
Grep `tlinks|doorlinks|nav_edges` in `game/src` = **0** — dump2 border/door graphs unconsumed;
border-detour risk asserted but **not verified** (no run; adjacency may cover).

**Closer:** recount/regenerate doorlinks vs REPORT; audit `parse_nav` tile-border adjacency live;
decide consume-vs-derive; rerun `probe_route_npcs` serialized (S19 gap = selection, not nav).

---

## Cross-lane summary

- KEEP: interpreter/tree_model, BT/BB runtimes, all authored numbers (sight/speeds/caps/curve/roster
  classes/nav bins/placement rule). No DELETE survives consumer proof.
- Top divergences: (1) EQS producer drops 2/13 authored queries + pins loss (T02-03);
  (2) targeting evaluator absent while 9 DAs live in shipped trees (T02-06);
  (3) utility choice replaced by KO timer, consumer live via DA injection (T02-05);
  (4) Fixer path entirely dead both halves (T02-08); (5) ms-clock 0-grace race claim1→claim2 (T02-09);
  (6) FSM-not-ST authority + 11 unemitted tags (T02-01/02); (7) `guard_buckets` never emitted (T02-07).
- Draft corrections merged: Den ST-row denominator, speed-const lines :63-65, 7 live PORT_DECISION,
  stale "one emitter" headers, 4300-line statetree, producer line refs, civilian Drowsy prose omission.
- Nothing in `game/`/`tools/` edited by T02; Godot/Ghidra/drive.sh not run — **not verified** until Wave-2.

---

## Wave-2 (cycle5-w2-t02) — bounded shippable scope

FSM→ST cutover **out of scope** this wave (plan only, unchanged dossier above).
Tests/gates treated as untrusted claims per owner directive; verification is
the fresh probe below + shipped-field equality, quoted verbatim.

### T02-04 DA_CombatCombos — producer + minimal consumer
- `tools/parse_guard_combat.py` emits `game/data/generated/gameplay/guard_combat.json`
  (`tat2.guard_combat/1`): 3 rows `"L L"` × `[Ability.Melee.Attack.Light,
  Ability.Melee.Attack.Light]`, fail-closed on count/tag drift. Registered in
  Makefile `NORMALIZERS`. `--check PASS (1 file(s) identical)`.
- `game/src/ai/guard_combat.gd` consumes it (`rows/next_tag/reset`, Steam
  comment); `guard_ai.gd` calls `next_tag()` per swing in `_play_guard_attack`,
  resets on KO. Honest limit: row selection among 3 identical rows is
  STILL_UNVERIFIED (row 0 fixed); no-op while all steps are Light.

### T02-05 Drowsy evaluator (DELETE refused, consumer live)
- `game/src/ai/drowsy_evaluator.gd`: `UBS_Drowsy_Neutral` Sleep (Weight 20.0,
  Momentum 0.2), `UBE_Drowsy_Sleep` 2× `RC_BoolIsFalse` over
  `Condition.Negative` + `AI.Escalation.Drowsy.Asleep.Cooldown`;
  `GA_Drowsy_Asleep` cooldown GE HasDuration 15.0 (Infinite Asleep magnitude
  inert). Wired in guard_ai: cooldown starts at `_recover_from_ko`, ticked
  while conscious; evaluator reports `should_sleep` only for a conscious
  guard off cooldown. Exact blocker: no shipped data grants conscious Drowsy
  escalation — STILL_UNVERIFIED closer named in the file header.

### T02-06 Targeting scoring skeleton (len=9)
- `game/src/ai/targeting_scoring.gd` scores any of the 9 shipped DAs from
  `guard_behavior.json:targeting_considerations` against caller facts
  (authored MaxDistance cm, TagQuery ANY/ALL/NONE, RC_BoolIsTrue/False);
  unresolved inputs are listed, never silently true.
  `guard_bindings.targeting_score()` delegates. Tree tasks stay vacuous
  (observe() feeds no facts — the ST closer). Note: producer emits
  input `class=""`, so kind is read from the input name.

### Verification (fresh probe, disposable — not a trusted suite)
- Pre-fix (3 new modules moved out): `PROBE FAIL guard_combat module loads`,
  `PROBE FAIL drowsy_evaluator module loads`, `PROBE FAIL targeting_scoring
  module loads` (bindings delegation also failed in the full run).
- Post-fix: `PROBE DONE fails=0`, 25/25 PASS (rows/counts, KO+cooldown
  gating, Guard DA 4000 cm match / 6000 cm reject, UnconciousNPC match,
  bindings delegation), exit 0.
- Compile (syntax only): `scripts checked: 690, broken: 0`, exit 0.
- gdstyle: `fmt` applied to 3 new files; touched-files check has warn debt
  only (line-length/branches), 0 errors; guard_ai.gd not reformatted.
- Not verified: in-game behaviour with this branch merged (no drive run).
