# Agent 028 — Individual knowledge/attitudes, memory decay, suspicion (2026-12-12)

Sources: ROSTER.md:7,46; r2wave INDEX/LEDGER (agent_070 slice); CXX dumps
OSEIndividualKnowledge.hpp, OSEIndividualAttitudes{,_enums}.hpp, TAT.hpp;
extracted DA_DetectionSettings/DA_AlertnessSettings, ST_Guard/ST_Civilian trees;
port game/src/ai/{individual_knowledge,individual_attitudes,guard_ai}.gd,
statetree/guard_bindings.gd, targeting_scoring.gd; footage frames in
/tmp/opencode/parity-audit/agent_028/{thumbs,courtyard,indoor}/. No r2 run
needed (no new VA claim); no Ghidra.

## Census — shipped authored usage

- Knowledge tags (extracted/json/AI/StateTrees/ST_Guard.json, ST_InvestigateStims_Guard.json):
  `IndividualKnowledge.InteractingWithActor`, `.IncorrectObjectRecentlySpotted`,
  `.IncorrectObject.CantReach`, `AI.Knowledge.Observed`.
- `TATState Tree Task Set Individual Knowledge` ×5 authored (guard_behavior.json):
  ShouldAdd=true always; Tag ∈ {AI.Knowledge.Observed ×3 (0.0s), 
  IncorrectObjectRecentlySpotted (15.0s), IncorrectObject.CantReach (0.0s)};
  i.e. TagShouldExpireIn ∈ {0.0, 15.0} only.
- `Scoped Individual Knowledge` ×2 (InteractingWithActor, no expiry field);
  condition `Has Individual Knowledge` ×1; `Update Knowledge Of Actor` ×9
  (LastKnownLocation, distinct UTATKnowledgeComponent path — see below).
- `Set Individual Attitude To Target` ×7 (ST_Guard) + ×3 (ST_Civilian) +
  ×1+×1 SpottedIntruder subtrees, every instance `Attitude="EOSEIndividualAttitude::Hostile"`.
- Targeting DAs consuming them: DA_TargetingConsideration_HostileActor +
  _UnconciousNPC (`IsAttitude==Hostile`), _IncorrectOrBrokenActor
  (`HasIndividualKnowledgeOfTarget`: ANY(IncorrectObject.CantReach, AI.Knowledge.Observed)).

## Shipped shapes (dump-verified)

- Knowledge: `FIndividualKnowledge` Size 0x20, **no fields dumped**
  (OSEIndividualKnowledge.hpp:4-6); component `TMap<TWeakObjectPtr<AActor>,
  FIndividualKnowledge> _knowledgeMap @0xA8 size 0x50` + `OnRemoveAfterTime(Actor,Tag)`
  (:24-26); BFL Set/Has/UnSet/Clear/GetComponent (:15-19). Owner:
  `ATATAIController._individualKnowledgeComponent @0x0598` (TAT.hpp:4398),
  subclass `UTATIndividualKnowledgeComponent` Size 0x100 (TAT.hpp:10203).
  Task data FTATStateTreeTaskSetIndividualKnowledgeData {Controller,Target,
  ShouldAdd,Tag,TagShouldExpireIn} (TAT.hpp:3553-3561); Scoped variant
  {AIController,Target,KnowledgeTag} (:3483-3489); condition
  {Invert,KnowledgeTagToCheck} (:2903-2915).
- Attitudes: `FIndividualAttitude {_Target weak 0x0, _WorldTimeToRemoveAttitude
  float 0x8, _Attitude enum byte 0xC} Size 0x10`
  (OSEIndividualAttitudes.hpp:6-12); component `TArray<FIndividualAttitude>
  _individualAttitudes @0xC0` (:24), Size 0xD0; BFL ShareAll/Set(shouldExpire,
  MaxAge)/Clear/GetComponent (:31-34). Enums Unknown0/Hostile1/Neutral2/
  Friendly3; copy rules Ignore/PreferLeastHostile/Overwrite/PreferMostHostile
  and expiry Ignore/PreferLower/Overwrite/PreferGreater (_enums.hpp:1-24).
  Owner: `ATATCharacterAIBase._individualAttitudeComponent @0x1108`
  (TAT.hpp:4708), subclass Size 0xD8 (:10199). **Unexplained duplicate:**
  `ATATCharacterBase._individualAttitudes @0xC98` (TAT.hpp:4744) — port does
  not model it; purpose STILL_UNVERIFIED.
- Distinct system (not these stores): `UTATKnowledgeComponent` (TAT.hpp:10437,
  on controller :4394) with `_actors @0x2F8`, `ForgetLocationsCutoff @0x198`,
  `SetIdentifiedStateDecayPaused`, ShareRememberedTarget (:10459-10476).
  Port has no equivalent; `Update Knowledge Of Actor` ×9 writes go nowhere.

## r2 evidence

Agent_070 (slice 0x144e24e66–0x144f42ab8) tabled only registration stubs:
`0x144ed4e60` UClass stub `OOSEIndividualKnowledgeComponent` (174B, size imm
0xf8) and lea census `/Script/OSEIndividualAttitudes ×4`,
`/Script/OSEIndividualKnowledge ×3` in 0x144ec0–0x144ed… block
(agent_070.md:10,47). **No native body** for Set/Has/Share/OnRemoveAfterTime
or alertness-decay getters is tabled in any of the 100 r2 shards (grep:
only agent_070 hits) — all body semantics below are dump+data only.

## Port findings

### F1 (P-major) Stores exist but are never written — dead shadow state
`individual_knowledge.gd` (146 lines) and `individual_attitudes.gd` (231
lines) faithfully model the dump shapes (prune on `now_s>=remove_at`,
INF=no-expiry, copy-rule merges are explicitly Port-only :35-41,203-231).
But grep over game/src: **set_/share_/clear_/unset_ have zero callers**;
only readers are `guard_bindings.gd:297,307` (`resolve_attitude_fact`,
`resolve_knowledge_fact`), reached only via `targeting_score()` (:275-285)
which itself has no caller in game/. No StateTree task handler writes them:
`Set Individual Attitude To Target` / `Set Individual Knowledge` /
`Scoped …` are not in GUARD_TASK_DECL and fall to UNSET; guard_bindings.gd:33-42
documents TargetActor UNKNOWN so no honest write path. Consequences today:
knowledge_ok always false; attitude_ok true only when expected==Unknown(0)
(absent == Unknown, guard_bindings.gd:290-291). Hence HostileActor/
UnconciousNPC/IncorrectOrBrokenActor targeting considerations can never
fire from real state. `mutates()` false (:231) — correctly honest, but the
shipped memory→targeting loop is entirely unwired.
PLUGIN_AUDIT.md:415-433 ("no store at all") is now stale re stores, still
true re wiring.

### F2 (P-major) Suspicion/detection decay is authored-data-driven but
thresholds + SEARCH + clamp are invented/unverified
Matches shipped data exactly: gates 6.0s-in-level / 4.0s-since-visible /
base 7.0s (DA_DetectionSettings DecaySettings; guard_ai.gd:229-231) and
per-level DecayTimeSeconds Neutral1/Suspicious5/Alerted10/Combat10
(DA_AlertnessSettings; :237-242 → decay pts/s = 100/s :1849-1861).
Gaps: (a) state thresholds 15/45/100 are retained Godot values, honestly
labelled STILL_UNVERIFIED (:243-251) — DA_AlertnessSettings
DetectionValueEffects only gives Neutral→Suspicious, Suspicious→Combat,
Alerted→Combat transitions, no numeric thresholds; (b) SEARCH (Godot-only)
decays unconditionally at fallback 7.0s (:1864-1883, :2031-2060) — inference,
not shipped (DA has no Search row; EAlertnessLevel has no Search in dump);
(c) downward-transition clamp to entry ceiling (:1893-1903) is Port-only;
(d) shipped `FTATDetectionDecaySettings` also has
`DecayMultiplierIfNPCCollidingWithGeometry` + `DecayDistanceCurve`
(TAT.hpp:966-967; Hauntstable DA authors 0.1) — port ignores both;
(e) `UTATAlertnessComponent._decayState {DecayDurationRemaining,
TotalDecayDuration,DiayMultiplier,ServerTimestamp}` (TAT.hpp:420-427,8361)
+ getters GetSecondsUntilAlertnessDecay/GetAlertnessDecayMultiplier
(:8363-8368) suggest decay is a timed state machine, not linear pts/s —
port's linear `100/seconds` (:1853) is STILL_UNVERIFIED vs native body.

### F3 (minor) Suspicion presentation diverges
Port guard shows ASCII Label3D `?/!/!!` + HUD pips green susp/red alerted
(guard_ai.gd:3190-3215, hud.gd:6248-6305, thresholds pip susp>=0.45 at
:6264 and show-gate susp>0.04 at :6251 are Port-only). Shipped footage
(sampled below) shows no readable overhead glyph at these timestamps —
glyph art/mechanism STILL_UNVERIFIED, already carried as H-M16-OPEN.

## Footage (3840×2160, 2255.75s; frames /tmp/opencode/parity-audit/agent_028/)

Sampled: thumbs every 120s (t0…t2160), courtyard fullres 07:30–10:00
(450–600s, 15 frames), indoor 15:00–18:00 (900–1080s, 12 frames).
- 07:50 (t470) / 08:00 (t480): courtyard, distant guard/turret by wall,
  **no overhead ?/! icon visible, no top-left bar**; player crouched, Guildhall Key.
- 08:10 (t490): close on turret (red eye), top-left red segmented bar
  appears ≈full; 08:20 (t500) bar ≈75% red; 09:00 (t540, gate) **bar absent**;
  10:00 (t600, vault door) bar back ≈75% + red sound icons; 15:40–16:40
  (940–1000s) bar ≈35% red persistent. Bar presence correlates with
  combat/damage context, not guard proximity — it is **not** a suspicion
  meter reading; identity (health?) STILL_UNVERIFIED. Do not use it to
  time decay.
- 04:00/06:00/12:00/14:00 thumbs: guards/turrets visible in some frames,
  no readable suspicion glyph or build/decay ramp at 640px thumbs.
Honest negative: none of the sampled frames captures a clean
suspicion-build→hold→decay sequence with a readable meter; precise
build/decay timing from footage = STILL_UNVERIFIED (needs full-res
1fps crop around a known guard encounter, e.g. re-sample 470–540s at
native res). Data-authored decay (6s+4s gates, 1/5/10/10s) is the only
reliable timing source and the port already uses it.

## Unknowns (STILL_UNVERIFIED)

1. Inner layout of FIndividualKnowledge (0x20) and native Set/Has/
   OnRemoveAfterTime bodies; whether TagShouldExpireIn=0 means no-expiry
   (port assumes yes, individual_knowledge.gd:38-41).
2. Native SetIndividualAttitude expiry sentinel (0 vs INF), ShareAll
   copy-rule conflict semantics (port's numeric merge :203-231 invented).
3. Numeric detection thresholds for Neutral→Suspicious→Alerted→Combat in
   shipped build; DecayDistanceCurve / colliding-geometry multiplier effect.
4. UTATKnowledgeComponent memory (ForgetLocationsCutoff value, identified-
   state decay pausing) — entirely unported, drives UpdateKnowledge×9.
5. ATATCharacterBase._individualAttitudes duplicate array purpose.
6. Footage suspicion glyph/meter timing (see honest negative above).
