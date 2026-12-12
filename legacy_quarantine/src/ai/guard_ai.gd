extends CharacterBody3D
## Constabulary Guard AI: Neutral -> Suspicious -> Alerted -> Combat.
## Implements sight cone + light visibility scaling + smoke LOS blocking + NoiseBus hearing.
##
## StateTree stance (#442; Cycle-4 rewrite, KEEP 0): hand FSM ships and the
## authored 21-tree StateTree runs shadow-only beside it
## (statetree/shadow_runner.gd, default off; the experimental writer spike
## is deleted -- zero writer activation). STILL_UNVERIFIED permanent leg:
## the shipped StateTree tick body has no static body to decompile (85-slot
## / 35-distinct exhaustion, 0 tick bodies -- `_fresh_final_evidence6.md`
## Task 2 / evidence9; INDEX:98 "tick is runtime `UBrainComponent`
## dispatch"); tick semantics are verified live only
## (`_fresh_runtime_tracing3.md` F08-18/25). No parity claim is made for
## the FSM beyond the authored numbers it consumes (sight rows, reaction
## caps, speeds). Issue #442 tracks the event-bus gap (16 of 17 trees
## cannot emit) that blocks any honest cutover.

enum Alertness {
	NEUTRAL,
	SUSPICIOUS,
	ALERTED,
	COMBAT,
	SEARCH,
	KNOCKED_OUT,
}

signal alert_state_changed(state_info: Dictionary)
signal carried_item_stolen(item: Dictionary)
## W8: one authored ranged attack landed. `result` = RangedAttack.deliver()
## output ({damage, shock_seconds, shock_applied, damage_type, hud_icon}).
signal ranged_attack_fired(result: Dictionary)

const GuardAnimLib = preload("res://src/core/animation_library.gd")
const LightProbeScript = preload("res://src/stealth/light_probe.gd")
## W6G authored hearing + perception (hearing.json / perception.json) and the
## weather SoundCarry accessor (map weather tag -> range row).
const HearingData = preload("res://src/ai/hearing_data.gd")
const WeatherProfile = preload("res://src/core/weather_profile.gd")
## W8 authored AI consumers (RE-I): the five dropped sight fields, the roster,
## the reaction-role caps, the ranged attack and binary acoustic occlusion.
const SightModel = preload("res://src/ai/sight_model.gd")
const GuardRoster = preload("res://src/ai/guard_roster.gd")
const ReactionRoles = preload("res://src/ai/reaction_roles.gd")
const RangedAttack = preload("res://src/ai/ranged_attack.gd")
const HearingOcclusion = preload("res://src/ai/hearing_occlusion.gd")
const NavSteering = preload("res://src/ai/nav_steering.gd")
## Wave-2 T02-04: DA_CombatCombos step consumer (guard_combat.json).
const GuardCombat = preload("res://src/ai/guard_combat.gd")
## Wave-2 T02-05: UBS_Drowsy_Neutral Sleep evaluator (re-sleep cooldown gate).
const DrowsyEvaluator = preload("res://src/ai/drowsy_evaluator.gd")
## B3-24: profile-transparent sight rays (Visibility-Ignore profiles pass).
const SurfaceResolver = preload("res://src/stealth/surface_resolver.gd")
## W9-P4 S1: the authored StateTree shadow interpreter (`TAT2_STATETREE=off|shadow`).
## `off` is one null check per frame; nothing is loaded until a guard exists.
const StateTreeShadow = preload("res://src/ai/statetree/shadow_runner.gd")
## Phase 3B.1: the authored `StateTreeEvent.*` tag vocabulary and the live
## emitter census (`StateTreeEvents.EMITTERS`).
const StateTreeEvents = preload("res://src/ai/statetree/events.gd")
const LANTERN_GLB_PRIMARY := "res://assets/ue/Content/Art/Environment/Lights/Mobile/SM_LanternGuardA.glb"
const LANTERN_GLB_FALLBACK := "res://assets/ue/Content/Art/Gameplay/Gear/Lantern/SK_Lantern.glb"
const DEFAULT_KEY_GLB := "res://assets/ue/Content/Art/Gameplay/KeyCabinets/SM_LootableKeys_LockedRoomKey.glb"
const VIEWCONE_DISGUISE_RANGE_M: float = 10.0
const VIEWCONE_DISGUISE_HALF_DEG: float = 65.0
# Real UE values (tools/parse_gameplay.py; sources in
# game/data/generated/gameplay/*.json "sources"). Curve-table overrides are kept
# only for rows the real data defines (GuardBaseHealth, GuardKnockoutDuration).
const PATROL_SPEED: float = 1.5 # DA_AIStatesToSpeed_Guard Neutral 150 cm/s
const SUSPICIOUS_SPEED: float = 1.7 # DA_AIStatesToSpeed_Guard Suspicious 170 cm/s
const ALERTED_SPEED: float = 2.5 # BP_Guard_Base TATCharacterAIMovement MaxWalkSpeed 250 cm/s
## Authored in-place ground speed per locomotion clip (root-motion audit in
## docs/reports/guard-animations.md). Playback is scaled by scripted speed /
## clip speed so the feet plant instead of sliding.
const CLIP_GROUND_SPEED: Dictionary = {
	"neutral_walk": 1.24,
	"suspicious_walk": 2.5,
	"alert_run": 7.6,
}
## Per-clip overrides where one role resolves to a different clip than the
## measured club/Hauntstable set above (RE-F-13). Values are the authored root
## travel / clip length x the 1.16 rig scale, measured from each GLB:
## lantern run __F 673.4 cm / 1.450 s = 4.64 m/s -> 5.39 m/s world, so the
## shared 7.6 constant clamped playback to 0.35 and the legs cycled at ~1.9 m/s
## under a 2.5 m/s body. `..._Run_F` has a zero-length root track (in-place),
## so it must never be rate-scaled.
const CLIP_GROUND_SPEED_BY_CLIP: Dictionary = {
	"AN_GuardEnforcer_Lantern_Alert_Run__F": 5.39,
	"AN_GuardEnforcer_Lantern_Alert_Run_F": 0.0,
}
## Authored melee hit window source: the AnimSequence carries the 9 overlapping
## CombatHitbox states (0.920-1.170 s of a 2.133 s swing) while the played
## _Montage sibling repeats only the audio/VO events (RE-F-06/RE-F-12).
const AnimNotifyScript = preload("res://src/player/anim_notify.gd")
## Issue #4 / Phase 17 task 17.1: the carried-item belt proxy is a checked-in
## script, preloaded once. It used to be a static dynamic-GDScript cache.
const CarriedItemScript = preload("res://src/ai/guard_carried_item.gd")
const UIStringsScript = preload("res://src/ui/ui_strings.gd")
const SIGHT_RANGE: float = 20.0 # AIC_GuardBase Fresh SightRadius 2000cm
const LOSE_SIGHT_RANGE: float = 25.0 # AIC_GuardBase Fresh/Mindful/Vigilant LoseSightRadius 2500cm (extracted/json/AI/Controllers/AIC_GuardBase.json:1449/1462/1475); Bouncer 3000cm (AIC_Bouncer.json:365) is its escalation row, not this default
const HEARING_RANGE: float = 25.0 # AIC_GuardBase TATAISenseConfig_Hearing.HearingRange 2500cm
const FOV_DEG: float = 80.0 # PeripheralVisionAngleDegrees 40 (UE half-angle) x 2
## W7H indoor weather scope: a listener's authored sound-carry side is decided by
## a straight-up ceiling probe, throttled to one probe per second and re-run when
## the guard has moved 2 m (see _update_weather_scope).
const WEATHER_SCOPE_PROBE_SEC: float = 1.0
const WEATHER_SCOPE_MOVE_M: float = 2.0
## W6G escalation profiles (game/data/generated/gameplay/guard_ai.json
## escalation_tables). Every BP_GuardEnforcer_Club-rooted pawn chain
## (incl. all Lantern variants + KeyHolder) inherits AIC_Bouncer_C
## (extracted/json/Character/Guards/BP_GuardEnforcer_Club.json:248-250);
## only BP_Hauntstable declares AIC_Hauntstable_C. Bouncer Fresh sight=
## 2500cm/lose=3000cm (extracted/json/AI/Controllers/AIC_Bouncer.json:360-372).
## The GuardBase rows are identical for Fresh/Mindful/Vigilant;
## only Drowsy differs (30/35/60) and its vision range is scaled by the authored
## AI.Status.Escalation.Drowsy.Asleep x0.1 perception modifier.
const ESCALATION_PROFILE_GUARD: String = "guardbase"
const ESCALATION_PROFILE_BOUNCER: String = "bouncer"
## C7-2 sight-ray mask: layer 1 world + layers 2/4 bodies + layer 32
## QueryOnly geometry. UE QueryOnly (HidingSpot hedges/bushes,
## level_loader.gd:561 QUERY_ONLY_LAYER=32, assigned :6155) answers
## traces but never blocks a pawn -- the player capsule excludes layer
## 32, while every sight/light ray must include it or guards see
## through authored hedges. Civilian layer 8 stays excluded (RE-I-09).
const SIGHT_MASK: int = 1 | 2 | 4 | 32
const ESCALATION_STATE_ROWS: Dictionary = {
	Alertness.NEUTRAL: "Fresh",
	Alertness.SUSPICIOUS: "Mindful",
	Alertness.SEARCH: "Mindful",
	Alertness.ALERTED: "Vigilant",
	Alertness.COMBAT: "Vigilant",
	Alertness.KNOCKED_OUT: "Drowsy",
}
const MELEE_DAMAGE: float = 10.0 # CT_Melee_RangedAttackDamage close key
const MELEE_COOLDOWN: float = 2.0 # GE_Melee_RangedAttack_Cooldown
## Close-engagement distance reused from the ranged attack's authored splash
## radius (GA_MeleeRangedAttack DamageRadius 100 cm); the dump authors no melee
## reach, so the chaser's 1 m is this value, not a separate invention.
const MELEE_RADIUS: float = 1.0
## W8 ranged attack (RE-I-11). The authored guard attack is a 20 m falloff
## weapon, not a 1 m melee: the Chaser role closes (melee above) while every
## other combatant holds the authored EQS band 2..10 m and fires for
## 10 dmg @ 0 m -> 2 dmg @ 20 m on a 2 s cooldown. See src/ai/ranged_attack.gd.
const COMBAT_ROLE_CHASER: String = ReactionRoles.ROLE_CHASER
const COMBAT_ROLE_RANGED: String = ReactionRoles.ROLE_RANGED
## Downed-guard witnesses (RE-I-12 `DT_StimProperties.GuardDowned`, Heavy). A
## body is noticed through the same authored sight geometry, throttled so eight
## guards do not scan eight bodies every physics frame.
const BODY_SCAN_INTERVAL_S: float = 0.5
const GUARD_BODY_GROUP: String = "guard_bodies"

## C3-2 (cycle3_fairy_civilian.md): break/gramophone authored tags live in
## the central HearingData.PORT_TAG_TO_STIM (single owner); the guard-local
## AUTHORED_EMITTER_TAGS duplicate is DELETED and the empty-stim re-resolve
## below routes through HearingData.resolve_port_tag. dash/dodge have no
## authored row (0 DT rows, C2-06-19) and stay fail-closed: STILL_UNVERIFIED
## (invented port tags, never authored audibility).


## C2-06-3: the per-body synthetic stimulus id shared by every witness of a
## downed guard. One owner so the mint site and both release sites agree.
## Port-only: synthetic per-body stimulus id minted for witness claims; no shipped UE helper.
static func _downed_body_event_id(body: Object) -> int:
	return 0x40000000 + (body.get_instance_id() % 0x3fffffff)


## Direct pickpocket reach is the player's single interaction predicate
## (TATInteractionTargeterComponent.MaxInteractionRange 175 cm, capsule-centre
## origin). The fallback applies only to a scripted/QA actor that is not the
## player controller: such an actor drives no HUD prompt, so no prompt/outcome
## disagreement is possible. These are the eye/torso ray heights.
const PICKPOCKET_FALLBACK_RANGE_M: float = 1.75
const PICKPOCKET_PLAYER_EYE_M: float = 1.3
const PICKPOCKET_GUARD_TORSO_M: float = 1.1
# Real UE values (game/data/generated/gameplay/downed.json + CT_AIStats;
# fallbacks are the extracted numbers and apply only when sources are missing).
const DOWNED_PATH := "res://data/generated/gameplay/downed.json"
const REVIVE_HOLD_FALLBACK: float = 5.0 # GA_SyncedAbility_Revive InteractHoldDuration
const GUARD_REGEN_FALLBACK: float = 15.0 # CT_AIStats GuardBaseHealthRegenRate
const GUARD_MAX_HP_FALLBACK: float = 30.0 # CT_AIStats GuardBaseHealth

static var _downed_data: Dictionary = {}

# Detection ramps: time-to-detect(s) = agnostic * dist_m + critical_time;
# rate = 100/time. Crouch x0.75 applies at/over crouch_min (DA_DetectionSettings).
const DETECTION_RAMPS: Dictionary = {
	0: {
		"agnostic": 0.4,
		"critical_time": 0.0,
		"critical_range": 2.0,
		"crouch_min": 2.75,
		"crouch_mult": 0.75,
	},
	1: {
		"agnostic": 0.4,
		"critical_time": 0.0,
		"critical_range": 2.0,
		"crouch_min": 2.75,
		"crouch_mult": 0.75,
	},
	2: {
		"agnostic": 0.2,
		"critical_time": 0.0,
		"critical_range": 2.0,
		"crouch_min": 2.75,
		"crouch_mult": 0.75,
	},
	3: {
		"agnostic": 0.2,
		"critical_time": 0.0,
		"critical_range": 2.0,
		"crouch_min": 2.0,
		"crouch_mult": 0.75,
	},
}
# Authored detection decay timing. game/data/generated/gameplay/detection.json
# `decay` rows 30-34 (fields rows 31-33) is parsed from
# extracted/json/AI/Data/DA_DetectionSettings.json DetectionSettings.DecaySettings
# rows 130-134:
# - min_seconds_in_level_before_decay 6.0
#   = MinSecondsInCurrentDetectionLevelBeforeDecay (row 131): gate, the guard
#     must spend 6 s in the current alertness level before the meter may decay.
# - min_seconds_since_visible_before_decay 4.0
#   = MinSecondsSinceVisibleBeforeDecay (row 132): gate, the guard must go 4 s
#     without seeing the player before the meter may decay.
# - detection_decay_seconds 7.0
#   = DetectionDecaySeconds (row 133): authored base duration for the 0..100
#     meter. SEARCH has no authored DA_AlertnessSettings row (it is Godot-only),
#     so its fallback duration is DetectionDecaySeconds 7.0. That reuse is an
#     inference from the data, not decompiled behaviour.
const DECAY_MIN_SECONDS_IN_LEVEL: float = 6.0
const DECAY_MIN_SECONDS_SINCE_VISIBLE: float = 4.0
const DECAY_BASE_SECONDS: float = 7.0
# extracted/json/AI/Alertness/DA_AlertnessSettings.json
# Properties.DecaySettings.DecayTimeSeconds rows 26-43: the per-state duration
# over which the 0..100 detection meter empties once both gates above are met.
# Neutral 1.0 (row 29), Suspicious 5.0 (row 33), Alerted 10.0 (row 37),
# Combat 10.0 (row 41). SEARCH falls back to DECAY_BASE_SECONDS.
const DECAY_SECONDS_BY_STATE: Dictionary = {
	Alertness.NEUTRAL: 1.0,
	Alertness.SUSPICIOUS: 5.0,
	Alertness.ALERTED: 10.0,
	Alertness.COMBAT: 10.0,
}
# Retained Godot state thresholds (no UE source; docs/reports/gameplay-constants.md
# records "15/45/100 state thresholds"). STILL_UNVERIFIED RE gap (needs dump;
# was PORT_DECISION — downgraded 2026-12-11, not an expansion/never-implemented
# feature). The upward ramp branches and the
# downward-transition clamp below both read these constants, so the numbers have
# one source.
const DETECTION_SUSPICIOUS_AT: float = 15.0
const DETECTION_ALERTED_AT: float = 45.0
const DETECTION_COMBAT_AT: float = 100.0
# Alertness order used to detect a DOWNWARD transition. The enum's declaration
# order puts SEARCH after COMBAT, so it cannot be used directly: SEARCH sits
# above SUSPICIOUS and below ALERTED for detection purposes.
const ALERTNESS_RANK: Dictionary = {
	Alertness.NEUTRAL: 0,
	Alertness.SUSPICIOUS: 1,
	Alertness.SEARCH: 2,
	Alertness.ALERTED: 3,
	Alertness.COMBAT: 4,
}
# Detection ceiling applied when a guard drops into a state, so stale detection
# cannot carry across. NEUTRAL has no threshold of its own; it reuses the 15
# value below which the guard stays Neutral and at/above which it becomes
# Suspicious. SEARCH is absent on purpose: it is Godot-only with no authored row
# and no retained threshold, so it decays unconditionally instead (see
# decay_step_detection).
const DETECTION_ENTRY_CEILING: Dictionary = {
	Alertness.NEUTRAL: DETECTION_SUSPICIOUS_AT,
	Alertness.SUSPICIOUS: DETECTION_SUSPICIOUS_AT,
	Alertness.ALERTED: DETECTION_ALERTED_AT,
	Alertness.COMBAT: DETECTION_COMBAT_AT,
}
# game/data/generated/gameplay/detection.json
# tag_ramp_modifiers["Status.Sprinting"] rows 54-59 (values rows 55-58, all
# 8.0), parsed from DA_DetectionSettings.GameplayTagRampModifiers rows 105-115.
const SPRINT_RAMP_MULTIPLIER: float = 8.0
# extracted/json/AI/Alertness/Curve_AI_HeightDifferenceToStrengthMultiplier.json
# FloatCurve.Keys rows 10-33: (2.0 m -> 1.0) RCIM_Constant rows 15-16,
# (3.0 m -> 0.0) RCIM_Linear rows 26-27. DA_DetectionSettings wires this curve
# only on the Neutral ramp
# (RampSettings[0].Value.HeightDifferenceToStrengthMultiplierCurve rows 18-21);
# the Suspicious/Alerted/Combat ramps author null (rows 35/49/63).
const HEIGHT_STRENGTH_ZERO_M: float = 3.0

@export var patrol_points: Array[Vector3] = []
## Authored patrol timing/orientation, parallel to patrol_points (mission
## controller fills these from APatrolPath points). Empty arrays keep the
## legacy behaviour: no dwell, no authored facing, wrap-around loop.
@export var patrol_waits: Array[float] = []
@export var patrol_yaws: Array[float] = []
@export var patrol_facing: Array[bool] = []
## Authored `EPatrolPointType` per point (`EPatrolPointType::PatrolToLocation` /
## `SmartObjectInteraction`), parallel to patrol_points. The shipped data has
## 668/673 location points and 5 smart-object points, so a consumer must not
## assume one type. Empty = no authored type (synthetic fallback patrol).
@export var patrol_types: Array[String] = []
## Authored `FPatrolPoint.WaitDeviation` per point. 24 of the 673 authored points
## have a non-zero deviation, so a consumer must not assume 0.0.
@export var patrol_wait_deviations: Array[float] = []
## APatrolPath.LoopType, e.g. "EPatrolLoopType::PingPong". Any value containing
## "pingpong" reverses at both ends instead of wrapping.
@export var patrol_loop_mode: String = ""
## Authored roster bucket or bucket class (`BP_GuardEnforcer_Club_C`,
## `DA_SpawnBucket_KeyHolder`, ...). guard_roster.gd resolves it to the authored
## sense profile, animation set, body model, lantern and carried key. Empty =
## no bucket was supplied (today's spawner passes none); the name heuristic below
## then keeps the legacy behaviour and `roster_source()` reports "unbound" so the
## gap is visible instead of silent (RE-I-07).
@export var roster_bucket: String = ""
## Per-instance switch for the authored vertical frustum gate (SightModel). On by
## default; a designer or test can isolate the pitch on one guard. The
## `--sight-frustum=off` diagnostic is global.
@export var sight_frustum_enabled: bool = true
@export var patrol_speed: float = PATROL_SPEED
@export var suspicious_speed: float = SUSPICIOUS_SPEED
@export var chase_speed: float = ALERTED_SPEED
@export var sight_range: float = SIGHT_RANGE
@export var lose_sight_range: float = LOSE_SIGHT_RANGE
@export var hearing_range: float = HEARING_RANGE
@export var fov_deg: float = FOV_DEG

var state: int = Alertness.NEUTRAL
var health: float = 30.0
var detection: float = 0.0 # 0..100
var ko_timer: float = 0.0
var wp_index: int = 0
## W6G authored hearing. The stimulus's authored MaxRange replaces the emitter's
## hand-tuned metre value (capped by hearing_range x weather x perception); the
## query bitmask gates which stim families this listener accepts.
var hearing_query_mask: int = 127
var last_heard_tag: String = ""
var last_heard_stim_tag: String = ""
var last_heard_distance_m: float = -1.0
var last_heard_radius_m: float = -1.0
## "short" / "long": the authored AI.Behaviors.Investigate.Short/Long row
## (ST_InvestigateStims_Guard -> Short/Long Investigation). Long fans the
## post-investigation search out for longer.
var last_investigation_kind: String = ""
var investigation_search_seconds: float = 4.0

## Steam: ST_Subtree_GeneralInvestigateStim / ST_Guard InitialInvestigation
## @extracted/json/AI/StateTrees (QueryConfig Donut.InnerRadius=100cm,
## OuterRadius=400cm, RunMode=RandomBest25Pct). SEARCH goals are drawn from
## this shipped donut band (radius in [100,400] cm) instead of the invented
## 4 m ring. The EQS evaluator (graphs/eqs.gd) classifies the shipped
## AIDependentDonut UNRESOLVED and generated data drops 2/13 queries, so the
## band is bound here as data; nav-projection + RandomBest25Pct selection
## remain STILL_UNVERIFIED (closer: decode AIDependentDonut production).
const SEARCH_DONUT_INNER_M := 1.0 # 100 cm, shipped Donut.InnerRadius
const SEARCH_DONUT_OUTER_M := 4.0 # 400 cm, shipped Donut.OuterRadius

## Authored range modifiers active on this listener. The port authors no
## gameplay tag for Status.Nervous, so this stays empty until a system pushes
## one; the plumbing is asserted by test_hearing_ranges.
var perception_tags: Array[String] = []
var _weather_sound_carry: float = 1.0
## W7H: the guard's own indoor/outdoor side. Probed at most every
## WEATHER_SCOPE_PROBE_SEC so a guard walking a corridor into a courtyard
## crosses the authored row instead of keeping its spawn-side multiplier.
var _weather_indoors: bool = false
var _weather_scope_next_ms: int = 0
var _weather_scope_pos: Vector3 = Vector3.ZERO
## Authored escalation writes the sense exports only while they still hold the
## value this script last wrote. A caller/test that pins sight_range (E2E LOS
## probes do) disables the authored writes for that instance instead of being
## silently overwritten on the next alertness transition.
var _authored_senses_enabled: bool = true
var _sense_diff_scale: float = 1.0
var _written_sight: float = -1.0
var _written_lose: float = -1.0
var _written_fov: float = -1.0
## Authored waypoint dwell/patrol direction. _patrol_wait_left > 0 means the
## guard is standing at patrol_points[wp_index] until the authored WaitSeconds
## elapses; _patrol_dir is +1/-1 for PingPong reversal.
var _patrol_wait_left: float = 0.0
var _patrol_dir: int = 1
## Per-guard wait-roll stream for waypoint dwell (the shipped ST_Patrol binds
## FPatrolPoint.WaitSeconds -> Delay-task Duration and WaitDeviation ->
## RandomDeviation; the task waits Duration +/- RandomDeviation, uniform,
## clamped at 0). Rolled once per arrival in _patrol_wait_for; randomised at
## spawn like the execution-context stream, so two guards on one path desync.
var _wait_rng := RandomNumberGenerator.new()
var investigate_pos: Vector3 = Vector3.ZERO
var state_timer: float = 0.0
var _seconds_in_state: float = 0.0
var _seconds_since_visible: float = 0.0
var attack_cooldown: float = 0.0
var _speed_scale: float = 1.0
var gravity: float = 18.0
var walk_phase: float = 0.0
var search_scan_phase: float = 0.0
var _ko_tween: Tween
var _search_goal: Vector3 = Vector3.ZERO
var _search_goal_timer: float = 0.0
var _revive_target: Node = null
var _revive_progress: float = 0.0
var _regen_blackout: float = 0.0 # P1 in-combat regen: damage starts a blackout window; regen is gated on it (see _tick_regen).
var _ally_scan_timer: float = 0.0
## W8 authored sight row for the current alertness (SightModel.row output) plus
## the resolved roster row. Rebuilt on every escalation write.
var _sight_row: Dictionary = {}
var _sight_key: String = ""
var _roster_row: Dictionary = {}
## W8 ranged attack: authored accuracy stacks (GE limit 3, 10 s window) and the
## last combat role this guard registered for (DT_ReactionEvents.Combat).
var ranged_accuracy_stacks: int = 0
var _accuracy_age_s: float = 0.0
var combat_role: String = ""
## #442: last target this guard reported to the StateTree event bus, so
## TargetChange fires only on an actual acquisition/switch, and the loss event
## fires once when combat ends.
var _st_target_id: int = 0
var _role_prune_timer: float = 0.0
## 06-26 shout storm-breaker: guard_alert event_ids this guard already acted
## on (recipients never re-shout a shout), plus the last emission time so the
## sight path's ALERTED(14 m) -> COMBAT(12 m) pair cannot burst twice inside
## the breaker window. STILL_UNVERIFIED shape; radii themselves are unchanged.
var _shout_seen: Dictionary = {}
var _last_shout_emit_ms: int = -1_000_000

const SHOUT_REEMIT_BREAKER_MS := 2000

var last_ranged_damage: float = 0.0
var _ranged_hits: int = 0
var _body_scan_timer: float = 0.0
var bodies_seen: int = 0
var _roster_cache_key: String = ""
## W8 navigation: NavigationAgent3D consumer with documented degradation.
var _nav: NavSteering = NavSteering.new()
## W9-P4 S1 shadow runner (null unless TAT2_STATETREE=shadow; patrol is
## refused inert -- Cycle-4 deleted the writer spike, #442 shadow-only).
var _st_shadow: RefCounted = null
var _nav_bound: bool = false
## Hearing diagnostics: stimuli refused by occlusion / by the role cap.
var heard_blocked_by_wall: int = 0
var heard_as_standby: int = 0
# Real-clip animation state (animation_library.gd). When _use_real_anims is
# false the guard falls back to the procedural bob in _update_procedural_anim.
var anim_player: AnimationPlayer
var _anim_lib: RefCounted
var _anim_weapon: String = "club"
var _use_real_anims: bool = false
var _attack_anim_lock: float = 0.0
## Authored hitbox clock for the swing in flight (null outside a swing).
var _attack_clock = null
var _attack_clip: String = ""
## FX-PARSE F3: authored AkPlayerEvent payloads for the current swing,
## {"event","time","duration"} dicts sorted by time; _attack_ak_idx is the
## first unfired entry.
var _attack_ak_events: Array = []
var _attack_ak_idx: int = 0
## T02-04: DA_CombatCombos step sequencer (reset on KO / leaving combat).
var _combat_combo = GuardCombat.new()
## T02-05: drowsy Sleep evaluator; cooldown starts at KO recovery (the port's
## Sleep-ability end), ticked while conscious. See drowsy_evaluator.gd.
var _drowsy = DrowsyEvaluator.new()
## Ability tag of the swing in flight (Ability.Melee.Attack.Light today).
var _attack_combo_tag: String = ""
var _slip_anim: bool = false
var _takedown_vic_anim: bool = false
var visual_root: Node3D
var body_mesh: MeshInstance3D
var _highlight_mat: StandardMaterial3D
var alert_indicator: Label3D
var level_ctrl: Node

@export var carries_lantern: bool = false

var carried_item: Dictionary = {}
var lantern_root: Node3D = null
var lantern_light: OmniLight3D = null
var _carried_node: Node3D = null
var _last_emitted_suspicion: float = -1.0

# Authored guard materials (F11 ground truth). mesh_materials.json keys are UE
# paths without extension; materials.json keys are UE material paths. Coverage
# (task-3.md, extended task-7.md): SK_Hauntstable__Body 2/2 + SK_Hauntstable__Head
# 3/3 via head sub-skeleton attach, SK_GuardSecurity_01_Body 5/5 headed (path
# swap from the headless __Body torso), SK_GuardEnforcer__Preview 8 slots
# (slots 0-2 empty upstream -> authored eye rescue below; slots 3-7 covered).
# Only a genuinely missing bind falls back to the retained navy uniform below
# with the UE path logged; never white.
const GUARD_NAVY: Color = Color(0.14, 0.19, 0.36)
## Eye-material rescue (task-7). The Preview GLB carries generic eye material
## names (Cornea/Eyes/Overlay) for slots 0-2, which are empty upstream; a raw
## substring match would misroute the "Eyes" surface onto the HelmetEyes slot
## ("helmeteyes".find("eyes")). Exact-match rescue binds the authored eye
## materials instead. All three rescue paths are covered in materials.json with
## albedo textures on disk (see task-7.md).
const GUARD_EYE_RESCUE := {
	"cornea": "/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Cornea",
	"eyes": "/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Base_Brown",
	"overlay": "/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Overlay",
}
## Preview slot-index eye rescue (task-7). When the import leaves surface names
## empty, slots 0-2 fall through to slot-index fallback; map those indices to
## the authored eye materials instead of navy (same three paths as above).
const GUARD_PREVIEW_EYE_BY_SLOT := [
	"/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Cornea",
	"/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Base_Brown",
	"/Game/MaterialLibrary/Character/EyeLibrary/MI_Eye_Overlay",
]
## Head-GLB attach map (task-7): body-only SK res path -> headed SK res path.
## SK_Hauntstable__Body.glb carries torso only (2 prims); its head geometry
## lives in SK_Hauntstable__Head.glb (3 prims, 97 joints in identical name+order
## to the body — verified by GLB JSON dump in task-7.md). Security needs no
## entry: SK_GuardSecurity_01_Body is the skeleton-identical headed variant, so
## the path swap in _resolve_guard_glb_path covers it with no extra instance.
const GUARD_HEAD_GLB := {
	"res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Hauntstable/SK_Hauntstable__Body.glb": "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Hauntstable/SK_Hauntstable__Head.glb",
	"res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Base/Dyn/SK_GuardEnforcer_Dyn__Body.glb": "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Base/Heads/SK_Guard_Head01__Helm.glb",
}

var _guard_mats_db: Dictionary = {}
var _guard_mats_lower: Dictionary = {}

## Lane C1 (#337, KF026/KF047/KF050/KF052): guard VFX. The eye glow is an
## additive emissive mesh pair (STILL_UNVERIFIED: authored MI_Eye_Base_Brown slot
## rescue above is never mutated — shared authored materials stay intact).
## The hip SpotLight3D + cone, the suspicion fill behind the billboarded
## alert icon, and the cyan baton glow are all siblings alongside the GLB so
## the authored bind/attach path is untouched.
const GUARD_EYE_GLOW_COLOR := Color(1.0, 0.12, 0.10)
const GUARD_EYE_GLOW_ENERGY := 2.8
const GUARD_HIP_LIGHT_COLOR := Color(1.0, 0.93, 0.78)
const GUARD_HIP_LIGHT_RANGE := 10.0
const GUARD_HIP_LIGHT_ANGLE := 32.0
const GUARD_BATON_COLOR := Color(0.24, 0.85, 1.0)
const GUARD_BATON_FLASH_COLOR := Color(0.25, 0.86, 1.0)
## Wave2 Lane B alert fan: lit-bar count + colour per Alertness in
## `_update_alert_fan()`. NEUTRAL/KNOCKED_OUT show no bars; SEARCH (Godot-only
## state, the Label3D "?" orange) shows one bar in its label colour.
const GUARD_ALERT_FAN_SUSPICIOUS_COLOR := Color(0.9, 0.62, 0.15, 0.9)
const GUARD_ALERT_FAN_ALERTED_COLOR := Color(1.0, 0.35, 0.08, 0.95)
const GUARD_ALERT_FAN_COMBAT_COLOR := Color(1.0, 0.07, 0.1, 1.0)
const GUARD_ALERT_FAN_SEARCH_COLOR := Color(1.0, 0.6, 0.1, 0.9)

var _eye_glow_nodes: Array = []
var _hip_light: SpotLight3D = null
var _hip_cone: MeshInstance3D = null
var _alert_fill: MeshInstance3D = null
var _alert_fill_mat: StandardMaterial3D = null
var _alert_fan_bars: Array = []
var _alert_fan_mat: StandardMaterial3D = null
var _baton_vfx: MeshInstance3D = null
var _guard_mesh_mats: Dictionary = {}
var _guard_mesh_lower: Dictionary = {}
var _guard_tex_cache: Dictionary = {}
var _guard_std_cache: Dictionary = {}


## Port-only: Godot _ready() spawn glue (groups, collision, difficulty scaling); no shipped UE
## counterpart.
func _ready() -> void:
	add_to_group("guards")
	add_to_group("thief_vision_highlight")
	add_to_group("xray_target")
	collision_layer = 4
	collision_mask = 1 | 2
	if name.to_lower().find("lantern") >= 0:
		carries_lantern = true
	var diff_x := GameState.difficulty_curve_x()
	health = _guard_max_hp()
	_speed_scale = lerpf(0.85, 1.2, (diff_x - 1.0) * 0.5)
	patrol_speed *= _speed_scale
	suspicious_speed *= _speed_scale
	# P1 ALERTED-outruns-COMBAT: chase_speed was never scaled while ALERTED was
	# (ALERTED 3.0 m/s > COMBAT 2.5 m/s at max scale: the guard slowed down on
	# catching the player). Scale the chase with the same difficulty lever
	# (UE TATCharacterAIMovement MaxWalkSpeed 250 cm/s base).
	chase_speed *= _speed_scale
	# W6G: the authored escalation rows are the sense base; difficulty keeps its
	# retained 0.85..1.25 lever applied on top, and the exports stay overridable.
	_sense_diff_scale = lerpf(0.85, 1.25, (diff_x - 1.0) * 0.5)
	sight_range *= _sense_diff_scale
	lose_sight_range *= _sense_diff_scale
	_apply_authored_escalation(state)
	_nav.setup(self)
	_wait_rng.randomize()
	refresh_weather_sound_carry()
	# W8 authored roster (RE-I-07): a supplied bucket decides the lantern and the
	# class patrol speed (DA_AIStatesToSpeed_Hauntstable authors 75 cm/s). An
	# unbound spawn keeps today's index/name behaviour and says so.
	if roster_source() != "unbound":
		carries_lantern = roster().get("lantern", carries_lantern) == true
		patrol_speed = GuardRoster.patrol_speed_m_s(roster()) * _speed_scale
		# The authored KeyHolder carries the map's key from spawn; steal_carried_item
		# is then the only way it reaches GameState.stolen_keys.
		var key_id: String = GuardRoster.carried_key_id(roster(), str(GameState.active_map_id))
		if key_id != "" and carried_item.is_empty():
			carried_item = {
				"id": key_id,
				"name": GuardRoster.carried_key_name(key_id),
				"kind": "key",
				# #362 (KF043/KF047): a stolen key pays GBP 0, never cash loot.
				"value": 0,
				"mesh_path": DEFAULT_KEY_GLB,
			}
	_build_visuals()
	if carries_lantern:
		_build_lantern()
	if not carried_item.is_empty():
		_rebuild_carried_visual()
	# INF-H04 (#337): the belt-key billboard follows the spawn-time pocket.
	_refresh_belt_key_icon()
	NoiseBus.noise_record_emitted.connect(_on_noise_record)
	if patrol_points.is_empty():
		patrol_points = [
			global_position,
			global_position + Vector3(6, 0, 0),
			global_position + Vector3(6, 0, 6),
		]
	# W9-P4 S1 shadow mode is attached after the patrol data exists so the first
	# observation is the real path, not the seeded fallback. `attach` returns null
	# when the mode is off (or patrol, refused inert -- writer spike deleted),
	# so the steady-state cost is one null check per frame. The runner is
	# read-only: nothing writes movement back to this guard (#442).
	_st_shadow = StateTreeShadow.attach(self)


## Authored sense profile for this guard (RE-I-07). The roster bucket wins when
## the spawner supplies one; the legacy node-name heuristic is kept as the
## documented fallback so an unbound spawn behaves exactly as before. The old
## heuristic conflated Bouncer and Hauntstable -- they are different assets
## (Bouncer 2500/3000/40, aspect 1.2, pitch -21; Hauntstable 3000/3500/40).
## Steam: AIC_Bouncer_C profile rows Bouncer 2500/3000 vs GuardBase
## (extracted/json/AI/Controllers/AIC_Bouncer.json)
func escalation_profile() -> String:
	var profile: String = str(roster().get("profile", ""))
	if profile != "":
		return profile
	var lname: String = name.to_lower()
	if lname.find("haunt") >= 0:
		return GuardRoster.PROFILE_HAUNTSTABLE
	if lname.find("bouncer") >= 0:
		return ESCALATION_PROFILE_BOUNCER
	return ESCALATION_PROFILE_GUARD


## Roster row backing this guard, with `source` = authored/contract/unbound.
## Re-resolved whenever `roster_bucket` changes, so a spawner that assigns the
## bucket after add_child() still wins.
## Port-only: Godot spawner roster cache (_roster_row/roster_bucket) wrapping authored profile
## selection; no shipped roster accessor.
func roster() -> Dictionary:
	if _roster_row.is_empty() or _roster_cache_key != roster_bucket:
		_roster_cache_key = roster_bucket
		_roster_row = GuardRoster.roster_for(roster_bucket)
	return _roster_row


## Where the roster row came from ("unbound" when no spawner bucket was passed).
## Port-only: Godot spawner provenance accessor (authored/contract/unbound); no shipped
## counterpart.
func roster_source() -> String:
	return str(roster().get("source", "unbound"))


## Authored escalation row name ("Fresh"/"Mindful"/"Vigilant"/"Drowsy") for an
## alertness level. KNOCKED_OUT is the Drowsy/asleep row.
## Steam: UTATAISenseConfig_Sight::_EscalationStateToSettings keys
## Fresh/Mindful/Vigilant/Drowsy (TAT.hpp:8112)
static func escalation_row_name(alertness: int) -> String:
	return str(ESCALATION_STATE_ROWS.get(alertness, "Fresh"))


## Authored escalation row for this guard + alertness (producer JSON, else the
## documented asset fallback in SightModel.AUTHORED_FALLBACK).
## Steam: UTATAISenseConfig_Sight::_EscalationStateToSettings (TAT.hpp:8112); row data
## AIC_GuardBase.json
func escalation_row(alertness: int) -> Dictionary:
	return SightModel.row(escalation_profile(), escalation_row_name(alertness))


## Authored full sight row for the current alertness: the five fields the
## producer drops are included (RE-I-02). Rebuilt when the alertness level or a
## pinned export changes, so a test/pose override takes effect immediately while
## an unpinned guard reads the authored row without per-frame work.
## Steam: FTATPerEscalationLevelSettings SightRadius/LoseSightRadius (TAT.hpp:2022); cached
## authored row, Godot cache glue.
func sight_row() -> Dictionary:
	var key: String = "%d|%.3f|%.3f" % [state, sight_range, fov_deg]
	if _sight_row.is_empty() or key != _sight_key:
		_sight_key = key
		_rebuild_sight_row()
	return _sight_row


## Port-only: Godot cache rebuild pinning exported sight_range/fov_deg overrides over the
## authored row; no shipped rebuild helper.
func _rebuild_sight_row() -> void:
	_sight_row = escalation_row(state)
	# The exported fov/range stay authoritative when a caller pins them: the
	# horizontal half-angle the geometry test uses is the export, not a second
	# copy of the authored number (a pinned pose must stay pinned).
	var row: Dictionary = _sight_row.duplicate(true)
	row["peripheral_half_angle_deg"] = fov_deg * 0.5
	row["sight_radius_m"] = sight_range
	row["lose_sight_radius_m"] = lose_sight_range
	_sight_row = row


## Writes the authored sense values for an alertness level (scaled by the
## retained difficulty lever). Refuses once a caller has pinned the exports, so
## authored escalation can never clobber a test/pose override.
## Steam: ATATCharacterAIBase::OnEscalationStateChanged (TAT.hpp:4667); Godot pinned-export
## guard is port glue.
func _apply_authored_escalation(alertness: int) -> void:
	if not _authored_senses_enabled:
		return
	if _written_sight >= 0.0 \
		and (not is_equal_approx(sight_range, _written_sight) \
			or not is_equal_approx(lose_sight_range, _written_lose) \
			or not is_equal_approx(fov_deg, _written_fov)):
		_authored_senses_enabled = false
		return
	var row: Dictionary = escalation_row(alertness)
	if row.is_empty():
		return
	sight_range = float(row.get("sight_radius_m", sight_range / maxf(_sense_diff_scale, 0.001))) * _sense_diff_scale
	lose_sight_range = float(row.get("lose_sight_radius_m", lose_sight_range / maxf(_sense_diff_scale, 0.001))) * _sense_diff_scale
	fov_deg = float(row.get("peripheral_half_angle_deg", fov_deg * 0.5)) * 2.0
	_written_sight = sight_range
	_written_lose = lose_sight_range
	_written_fov = fov_deg


## Effective sight range for the current alertness. KNOCKED_OUT maps to the
## authored Drowsy/asleep row and its x0.1 vision range modifier
## (AI.Status.Escalation.Drowsy.Asleep). Conscious states are unchanged.
## Steam: DA_Escalation_Drowsy x0.1 vision modifier row
## (extracted/json/AI/Escalation/Drowsy/DA_Escalation_Drowsy.json)
func effective_vision_range(use_lose_range: bool = false) -> float:
	var base: float = lose_sight_range if use_lose_range else sight_range
	if state == Alertness.KNOCKED_OUT:
		base *= HearingData.drowsy_vision_multiplier()
	return base


## Weather sound carry for this guard's map (authored Weather.SoundCarry row).
## W7H: the outdoor side is chosen by the guard's own ceiling probe, not only by
## the map's preset. Old Manor (DenseFog) and Jaspering (HeavyRain) are outdoor
## presets that also cover interiors, so a guard standing in a room used to
## attenuate every footstep with the street multiplier (0.9 / 0.8) instead of the
## authored indoors row (1.0). The probe is throttled (WEATHER_SCOPE_PROBE_SEC)
## and re-runs when the guard moves; `refresh_weather_sound_carry()` still forces
## a fresh classification at spawn and for tests/mission reloads.
## Port-only: Godot weather sound-carry refresh wrapper forcing an indoor/outdoor re-probe; no
## shipped UE weather-scope helper.
func refresh_weather_sound_carry() -> void:
	_update_weather_scope(true)


## Port-only: Godot ceiling-probe throttle (1 s / 2 m move) classifying indoor vs outdoor sound
## carry; no shipped counterpart.
func _update_weather_scope(force: bool = false) -> void:
	var now_ms: int = Time.get_ticks_msec()
	var moved: bool = global_position.distance_squared_to(_weather_scope_pos) >= WEATHER_SCOPE_MOVE_M * WEATHER_SCOPE_MOVE_M
	if not force and not moved and now_ms < _weather_scope_next_ms:
		return
	_weather_scope_next_ms = now_ms + int(WEATHER_SCOPE_PROBE_SEC * 1000.0)
	_weather_scope_pos = global_position
	var map_id: String = GameState.active_map_id
	var preset_indoor: bool = WeatherProfile.map_is_indoor(map_id)
	if preset_indoor or not is_inside_tree() or get_world_3d() == null:
		_weather_indoors = preset_indoor
	else:
		_weather_indoors = WeatherProfile.is_indoors_at(
			get_world_3d().direct_space_state,
			global_position + Vector3.UP * 1.2,
			[get_rid()])
	_weather_sound_carry = WeatherProfile.sound_carry_multiplier_for_map(map_id, _weather_indoors)


## W7H: the listener side actually used for the current sound-carry row.
## Port-only: Godot listener-side indoor flag accessor for weather sound carry; no shipped
## counterpart.
func weather_indoors() -> bool:
	return _weather_indoors


## Port-only: Godot weather sound-carry multiplier accessor applied once in _hear; no shipped
## counterpart.
func hearing_weather_multiplier() -> float:
	return _weather_sound_carry


## One listening-side range multiplier: weather sound carry x the shared-config
## perception modifiers for the tags currently on this guard. Applied once, in
## _hear; the emitter never applies it.
## Port-only: Godot listening-side product (weather carry x perception tags) decomposed from
## the hearing path; no single shipped helper.
func hearing_sense_multiplier() -> float:
	var perception: float = HearingData.perception_range_multiplier(
		HearingData.SENSE_HEARING,
		perception_tags,
	)
	return maxf(0.0, _weather_sound_carry * perception)


## Port-only: Godot scene construction (capsule, visual_root, highlight material); no shipped
## UE visual-build function.
func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.36
	col.shape = cap
	col.position = Vector3(0, 1.18, 0)
	add_child(col)

	visual_root = Node3D.new()
	add_child(visual_root)

	_highlight_mat = StandardMaterial3D.new()
	_highlight_mat.albedo_color = Color(0.95, 0.2, 0.2, 0.45)
	_highlight_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_highlight_mat.emission_enabled = true
	_highlight_mat.emission = Color(0.95, 0.2, 0.2)
	_highlight_mat.emission_energy_multiplier = 1.6
	# Thief Vision silhouette reads through walls (x-ray overlay) for all thieves.
	_highlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_highlight_mat.no_depth_test = true
	_highlight_mat.render_priority = 1

	var glb_path: String = _resolve_guard_glb_path()
	var packed := ResourceLoader.load(glb_path) as PackedScene
	if packed != null:
		var inst := packed.instantiate()
		inst.rotation_degrees.y = 180.0
		visual_root.add_child(inst)
		# F11/task-7: bind the authored slot materials. Untextured GLB imports
		# render white; every missing bind below resolves to logged navy, never
		# white. Body-only SKs then get their extracted head sub-skeleton.
		_bind_guard_glb_materials(inst)
		_attach_guard_head(inst, glb_path)
	else:
		# Retained navy capsule fallback (compare civilian rest-pose + bob:
		# missing art holds a readable pose, never white). Unexpected: all 3
		# task-3.md SK GLBs ship, so log the missing GLB path.
		push_warning("[guard_ai] guard GLB missing, navy capsule fallback (never white): " + glb_path)
		body_mesh = MeshInstance3D.new()
		var m := CapsuleMesh.new()
		m.radius = 0.45
		m.height = 2.36
		body_mesh.mesh = m
		body_mesh.position = Vector3(0, 1.18, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.14, 0.19, 0.36)
		body_mesh.material_override = mat
		visual_root.add_child(body_mesh)

	alert_indicator = Label3D.new()
	alert_indicator.position = Vector3(0, 2.56, 0)
	alert_indicator.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	alert_indicator.font_size = 48
	alert_indicator.text = ""
	add_child(alert_indicator)
	# Lane C1 (#337): eye glow, hip flashlight, suspicion fill and baton VFX
	# live alongside the authored visuals (node name/visible/text of
	# alert_indicator preserved; lane B1 owns the pickpocket regions below).
	_build_eye_glow()
	_build_hip_flashlight()
	_build_alert_fill()
	_build_alert_fan()
	_build_baton_vfx()
	_setup_guard_anims()


## UE weapon-set mapping (F12 ground truth): "hauntstable" -> HA_CLIPS
## (AnimSet_Guard_Hauntsable + DAM_CharacterAnimationMapping_GuardHauntsable);
## every other guard (club / ClubLantern / Security bodies) -> CLUB_CLIPS
## (AnimSet_Guard_Club + DAM_CharacterAnimationMapping_GuardBase). Retained
## approximation, not silence: AnimSet_Guard_ClubLantern authors its own
## Lantern locomotion rows (AN_GuardEnforcer_Lantern_* in anims_manifest.json)
## and the Security SK has no Security-specific anims, so both reuse the Club
## table until a lantern/security clip table is authored.
## W8: the authored roster bucket decides the set when one was supplied
## (RE-I-07); the name heuristic stays for unbound spawns.
## Port-only: Godot roster/name heuristic mapping guard to club/lantern/hauntstable clip set;
## no shipped weapon-set selector.
func _guard_weapon_set() -> String:
	var roster_weapon: String = str(roster().get("weapon", ""))
	if roster_source() != "unbound" and roster_weapon != "":
		return roster_weapon
	var lname: String = name.to_lower()
	if lname.find("haunt") >= 0:
		return "hauntstable"
	if carries_lantern or lname.find("lantern") >= 0:
		return "lantern"
	return "club"


## Phase 3B.3: plays an authored guard exertion/attack line through the VO
## director (`VoDirector.GUARD_BEAT_CUES`). The speaker is this guard's authored
## weapon set, so a Hauntstable (which never recorded either beat) is refused
## rather than given an Enforcer1 recording. Audio-only: no state, damage or
## timing changes here.
## Authored VO speaker for this guard (`Enforcer1` / `Hauntstable1`), from the
## same weapon-set derivation the transition and exertion call sites use. One
## derivation, three readers (transitions, exertion beats, KO-gloat
## attribution); the director still refuses a triple the speaker never recorded.
## Port-only: Godot VO speaker derivation (Enforcer1/Hauntstable1 refusals) from weapon set;
## shipped VO lines are data, selector is port glue.
func vo_speaker() -> String:
	return "Hauntstable1" if _guard_weapon_set() == "hauntstable" else "Enforcer1"


## True while this guard is actively engaged with the player (chasing,
## fighting or searching after contact). Used only for the KO-gloat
## attribution: a guard that never engaged has no honest claim to the
## `ChasingThiefKnockOutThief` line.
## Port-only: Godot predicate for KO-gloat attribution (ALERTED/COMBAT/SEARCH engaged); no
## shipped predicate.
func is_hunting() -> bool:
	return state == Alertness.ALERTED or state == Alertness.COMBAT or state == Alertness.SEARCH


## Port-only: Godot AudioManager exertion-beat dispatch shim; shipped content is the VO
## recordings, call path is port glue.
func _play_exertion_vo(beat: String) -> void:
	if AudioManager == null or not AudioManager.has_method("play_vo_guard_beat"):
		return
	AudioManager.play_vo_guard_beat(beat, vo_speaker(), global_position)


## Real-clip AnimationPlayer (UE sources: ST_Guard StateTree states,
## DAM_CharacterAnimationMapping_GuardBase / _GuardHauntsable tags,
## AnimSet_Guard_Club / _Hauntsable rows, anims_manifest.json clip GLBs).
## Guarded: any failure (missing manifest, unreadable GLB, zero shared bones)
## leaves anim_player null and the procedural fallback in charge.
## Steam: ST_Guard states + DAM_CharacterAnimationMapping_Guard tags
## (extracted/json/AI/StateTrees/ST_Guard.json)
func _setup_guard_anims() -> void:
	_use_real_anims = false
	anim_player = null
	_anim_lib = null
	if visual_root == null:
		return
	var skels := visual_root.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return
	var sk := skels[0] as Skeleton3D
	if sk == null or sk.get_bone_count() == 0:
		return
	_anim_weapon = _guard_weapon_set()
	var lib = GuardAnimLib.new()
	if not lib.setup(_anim_weapon, sk):
		return
	var skel_parent := sk.get_parent()
	if skel_parent == null:
		return
	var player := lib.build_player(sk, skel_parent, visual_root)
	if player == null or lib.applied_clip_count() < 4:
		return
	_anim_lib = lib
	anim_player = player
	_use_real_anims = true
	anim_player.animation_finished.connect(_on_guard_anim_finished)


## Port-only: Godot AnimationPlayer validity guard (real-anims flag, tree membership, lib); no
## shipped UE guard.
func _anim_can_play() -> bool:
	return _use_real_anims and is_instance_valid(anim_player) and anim_player.is_inside_tree() and not is_queued_for_deletion() and _anim_lib != null


## Role playback (UE clip role; see GuardAnimationLibrary.clip_for_role).
## Port-only: Godot role-to-clip playback dispatch via GuardAnimLib.clip_for_role; no shipped
## UE playback helper.
func _play_guard_clip(role: String, force: bool = false) -> void:
	if not _anim_can_play():
		return
	var key := String(_anim_lib.clip_for_role(role))
	if key == "" or not anim_player.has_animation(key):
		return
	if not force and anim_player.current_animation == key:
		return
	anim_player.play(key, 0.25)


## Melee attack one-shot (UE role "attack":
## AN_GuardEnforcer_Club_Attack_Light_A_Montage for both weapon sets; no
## HA-specific attack clip exists in anims_manifest.json. DAM
## Guard.Attack.Ranged (AN_GuardEnforcer_Club_Attack_Ranged_Montage) is the
## ranged tag, not this melee swing). Locks locomotion for the clip length.
## Steam: TATAICombatCombosAsset DA_CombatCombos Combos[0].AbilityTags
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json)
func _play_guard_attack() -> void:
	# Lane C1 (#337): the cyan baton glow rides the whole swing, including the
	# instant-damage fallback below (which calls _apply_guard_melee_hit).
	# T02-04: consume the next authored DA_CombatCombos step for this swing.
	## Steam: TATAICombatCombosAsset DA_CombatCombos Combos[0].AbilityTags
	## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json:9-43)
	_attack_combo_tag = _combat_combo.next_tag()
	_flash_baton_vfx()
	if not _anim_can_play():
		return
	var key := String(_anim_lib.clip_for_role("attack"))
	if key == "" or not anim_player.has_animation(key):
		return
	_attack_anim_lock = maxf(0.5, _anim_lib.clip_length(key))
	_slip_anim = false
	_takedown_vic_anim = false
	anim_player.speed_scale = 1.0
	anim_player.play(key, 0.15)
	# Phase 3B.3: the melee swing is the owning system for the authored
	# ExertionCombat/Attacking bark (9 Enforcer1 recordings; Hauntstable1 has
	# none and is refused by the director).
	_play_exertion_vo("attacking")
	# RE-F-12: the swing owns the damage window. Arm the authored CombatHitbox
	# states (the _Montage sibling has none, so the clock resolves the sequence)
	# and let _tick_attack_hit_window apply MELEE_DAMAGE when the club connects.
	# build_player names the animation after the role ("attack"), so the source
	# clip name for the notify lookup comes from the same weapon table.
	_attack_clock = AnimNotifyScript.new()
	_attack_clip = key
	# FX-PARSE F3: the authored AkPlayerEvent payloads on this montage
	# (e.g. Play_Weapon_Scourge_Swing at 0.839447 s) fire from the tick
	# below at their authored times; hitbox arming is unchanged.
	_attack_ak_events = AnimNotifyScript.ak_events_for(_attack_source_clip())
	_attack_ak_idx = 0
	if int(_attack_clock.arm(_attack_source_clip())) == 0:
		# No authored hitbox for this clip: keep the legacy instant hit rather
		# than silently dropping damage, and say so (a manifest/meta drift bug).
		push_warning("GuardMelee: no authored CombatHitbox for " + key + "; falling back to instant damage")
		_attack_clock = null
		_apply_guard_melee_hit()


## Authored manifest clip for a role in this weapon set. The animation library
## renames retargeted animations to role keys, so `player.current_animation`
## cannot be used for anims_meta lookups (notify windows, per-clip speeds).
## Port-only: Godot manifest source-clip lookup by weapon set for notify windows; no shipped
## counterpart.
func _source_clip_for_role(role: String) -> String:
	var table: Dictionary = GuardAnimLib.CLUB_CLIPS
	if _anim_weapon == "lantern":
		table = GuardAnimLib.LANTERN_CLIPS
	elif _anim_weapon == "hauntstable":
		table = GuardAnimLib.HA_CLIPS
	for nm: Variant in (table.get(role, []) as Array):
		if AnimNotifyScript.authored_length(str(nm)) > 0.0:
			return str(nm)
	return ""


## Authored manifest clip for the "attack" role (notify lookup).
## Port-only: Godot one-line attack-role wrapper over _source_clip_for_role (notify lookup); no
## shipped counterpart.
func _attack_source_clip() -> String:
	return _source_clip_for_role("attack")


## Applies the authored melee contact if the player is still inside the UE
## DamageRadius (GA_MeleeRangedAttack 100 cm). Called from the notify poll, so
## the hit lands at 0.92-1.17 s of the 2.13 s club swing instead of frame 0.
## Steam: GA_MeleeRangedAttack DamageRadius 100 cm
## (extracted/json/Gameplay/Combat/Guard/Melee/RangedAttack/GA_MeleeRangedAttack.json)
func _apply_guard_melee_hit() -> void:
	if not is_inside_tree():
		return
	var player := _nearest_player(get_tree().get_nodes_in_group("player"))
	if player == null or not is_instance_valid(player):
		return
	if global_position.distance_to(player.global_position) > MELEE_RADIUS:
		return
	# Lane C1 (#337, KF052): cyan electric baton hit — glow, arc to the
	# player, and a cyan damage flash on the player (guarded: the flash is a
	# purely cosmetic seam the player may not implement in every harness).
	_flash_baton_vfx()
	var VfxRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxRef != null and VfxRef.has_method("spawn_electric_arc"):
		var arc_host: Node = get_parent()
		if arc_host == null:
			arc_host = self
		VfxRef.call(
			"spawn_electric_arc",
			arc_host,
			global_position + Vector3.UP * 1.2,
			player.global_position + Vector3.UP * 1.0,
			0.18,
		)
	if player.has_method("trigger_damage_flash"):
		player.call("trigger_damage_flash", GUARD_BATON_FLASH_COLOR)
	if player.has_method("take_damage"):
		player.take_damage(MELEE_DAMAGE, "melee")
		# Authored stagger on a landed melee body check (GA_CauseStaggerFromBodyCheck).
		if player.has_method("apply_stagger"):
			player.call("apply_stagger", 0.4, "guard_melee", "default")
		# A landed chaser melee is the authored non-lethal Combat.Hit stim
		# (10 m Heavy Long); the blackjack path emits its own Takedown row.
		NoiseBus.emit_noise(player.global_position, 10.0, self, "combat_hit")


## Port-only: Godot notify-window poll firing authored AkPlayerEvents as the attack clip
## crosses them; no shipped UE tick helper.
func _tick_attack_hit_window() -> void:
	if _attack_clock == null:
		return
	if not _anim_can_play() or anim_player.current_animation != _attack_clip:
		_attack_clock = null
		return
	# FX-PARSE F3: fire each authored AkPlayerEvent as its time crosses.
	# The event clip resolves through the AudioManager events join
	# (fire_event); an unresolvable name refuses there, never invented.
	var pos_now: float = anim_player.current_animation_position
	while _attack_ak_idx < _attack_ak_events.size():
		var ak: Dictionary = _attack_ak_events[_attack_ak_idx] as Dictionary
		if pos_now < float(ak.get("time", 0.0)):
			break
		var ev_name: String = str(ak.get("event", ""))
		_attack_ak_idx += 1
		if ev_name == "":
			continue
		if AudioManager != null and AudioManager.has_method("fire_event"):
			AudioManager.call("fire_event", ev_name, global_position, true)
	var window: Vector2 = _attack_clock.poll(anim_player.current_animation_position)
	if window == Vector2.ZERO:
		return
	_apply_guard_melee_hit()
	_attack_clock = null # one contact per swing, like the montage's single hitbox set


## Plays the MagicSlime slip montage once (UE role "slip":
## AN_GuardEnforcer_Slip_MagicSlime_Montage, anims_manifest.json), then falls
## through to the prone knockdown loop. Called by the tool wave; forces KO
## visuals if needed.
## Port-only: Godot slip-montage trigger (MagicSlime role) forcing KO visuals; shipped clip is
## data, trigger glue is port-specific.
func play_slip() -> void:
	# A5-19: slip onset bark (Enforcer1 SlippingLosingBalance, 5 recordings).
	_play_exertion_vo("slipping")
	if state != Alertness.KNOCKED_OUT:
		knock_out()
	if not _anim_can_play():
		return
	var key := String(_anim_lib.clip_for_role("slip"))
	if key == "" or not anim_player.has_animation(key):
		return
	_slip_anim = true
	_takedown_vic_anim = false
	_attack_anim_lock = 0.0
	_attack_clock = null # a cancelled swing must not land after the state changed
	anim_player.speed_scale = 1.0
	anim_player.play(key, 0.2)


## Takedown victim entry (synced montage, UE role "takedown_vic":
## AN_StealthTakedown_GuardEnforcer__Vic_Montage primary, overhead behind /
## front as manifest fallback, anims_manifest.json). Wired on the blackjack
## takedown path via take_knockout -> knock_out, which calls this explicitly;
## falls through to the prone knockdown loop on finish. Loud UE-path warning
## (never a crash) when the role did not retarget or the player cannot play,
## so a silent procedural fallback is always diagnosable.
## Port-only: Godot takedown-victim montage entry/fallback warning glue; shipped synced clip is
## data, entry is port-specific.
func play_takedown_vic() -> void:
	if not _anim_can_play():
		push_warning("[guard_ai] play_takedown_vic no-op, real anims unavailable (UE clip TAT/Content/Art/Animation/Base/Anim/Synced/AN_StealthTakedown_GuardEnforcer__Vic_Montage); knockdown loop owns KO")
		return
	var key := String(_anim_lib.clip_for_role("takedown_vic"))
	if key == "" or not anim_player.has_animation(key):
		push_warning("[guard_ai] play_takedown_vic no-op, role 'takedown_vic' did not retarget (UE clip TAT/Content/Art/Animation/Base/Anim/Synced/AN_StealthTakedown_GuardEnforcer__Vic_Montage); knockdown loop owns KO")
		return
	_takedown_vic_anim = true
	_slip_anim = false
	_attack_anim_lock = 0.0
	_attack_clock = null # a cancelled swing must not land after the state changed
	anim_player.speed_scale = 1.0
	anim_player.play(key, 0.2)


## One-shot handoff: slip montage -> knockdown loop, takedown victim montage
## -> knockdown loop (all UE roles above); attack montage end releases the
## locomotion lock.
## Port-only: Godot animation_finished signal handoff (slip/takedown -> knockdown loop, attack
## lock release); no shipped signal handler.
func _on_guard_anim_finished(anim_name: StringName) -> void:
	if not _anim_can_play():
		_slip_anim = false
		_takedown_vic_anim = false
		_attack_anim_lock = 0.0
		_attack_clock = null # a cancelled swing must not land after the state changed
		return
	if _slip_anim:
		_slip_anim = false
		if state == Alertness.KNOCKED_OUT:
			_play_guard_clip("knockdown", true)
		return
	if _takedown_vic_anim:
		_takedown_vic_anim = false
		if state == Alertness.KNOCKED_OUT:
			_play_guard_clip("knockdown", true)
		return
	var attack_key := String(_anim_lib.clip_for_role("attack"))
	if attack_key != "" and String(anim_name) == attack_key:
		_attack_anim_lock = 0.0
		_attack_clock = null


## Alertness -> ST_Guard / clip_for_state state name. KNOCKED_OUT never
## reaches clip_for_state (KO handling owns the player in _update_guard_anim).
## Port-only: Godot alertness-to-animation-state string shim over alertness_name; no shipped UE
## string helper.
func _anim_state_name() -> String:
	return alertness_name(state)


## Alertness enum -> the authored state name. Single source for the animation
## state machine and the W11-A VO transition mapping (which keys on the same
## six names).
## Port-only: Godot enum-to-authored-state-name table (NEUTRAL..KNOCKED_OUT) shared by anim +
## VO; no shipped single-source helper.
static func alertness_name(value: int) -> String:
	match value:
		Alertness.NEUTRAL:
			return "NEUTRAL"
		Alertness.SUSPICIOUS:
			return "SUSPICIOUS"
		Alertness.ALERTED:
			return "ALERTED"
		Alertness.COMBAT:
			return "COMBAT"
		Alertness.SEARCH:
			return "SEARCH"
		Alertness.KNOCKED_OUT:
			return "KNOCKED_OUT"
	return "NEUTRAL"


## Drives the real-clip state machine, single-sourced against
## GuardAnimationLibrary.clip_for_state so every transition cites the UE clip
## roles (ST_Guard states + DAM tags + AnimSet rows; KF16 patrol/alert,
## KF25 idle stance, KF26 grapple). Falls back to procedural bob when no
## clips are available. Never plays while KO handling owns the player, while
## the slip or takedown-victim montage owns it, or while the attack lock holds it.
## Steam: ST_Guard alert states via GuardAnimationLibrary.clip_for_state roles
## (extracted/json/AI/StateTrees/ST_Guard.json)
func _update_guard_anim(delta: float) -> void:
	if not _use_real_anims or not _anim_can_play():
		_update_procedural_anim(delta)
		return
	_tick_attack_hit_window()
	if _slip_anim or _takedown_vic_anim:
		return
	if state == Alertness.KNOCKED_OUT:
		_play_guard_clip("knockdown")
		anim_player.speed_scale = 1.0
		return
	_attack_anim_lock = maxf(0.0, _attack_anim_lock - delta)
	if _attack_anim_lock > 0.0:
		return
	var moving: bool = Vector2(velocity.x, velocity.z).length() > 0.5
	# Single transition source: Alertness -> clip_for_state -> UE clip role.
	# (Repaired: the per-state match duplicated clip_for_state here and pinned
	# SEARCH to the stationary search clip even while fanning out; ST_Guard
	# search states Move to nearby location / EQS, so clip_for_state now plays
	# suspicious_walk while SEARCH is moving.)
	var role: String = String(_anim_lib.clip_for_state(_anim_state_name(), _anim_weapon, moving))
	if role == "":
		_update_procedural_anim(delta)
		return
	_update_guard_loco_playback(role, moving, delta)


## Foot-slide fix: match locomotion playback to the speed the controller is
## actually moving. The authored clips carry root speeds of 1.24 m/s (neutral
## walk), 2.5 m/s (suspicious walk) and 7.6 m/s (alert run); scripted speeds
## are 1.5/1.7/2.5, so the unmodified clips slide. Clamped to [0.35, 1.8] so a
## blend or a stall can never freeze or whirl the legs.
## Port-only: Godot foot-slide playback-rate scaling (scripted vs authored clip root speed,
## clamped [0.35,1.8]); no shipped counterpart.
func _update_guard_loco_playback(role: String, moving: bool, delta: float) -> void:
	_play_guard_clip(role)
	if not _anim_can_play():
		return
	# Per-clip override first: one role can resolve to different clips per weapon
	# set (RE-F-13), and the measured speed belongs to the clip, not the role.
	var source_clip: String = _source_clip_for_role(role)
	var clip_speed: float = float(CLIP_GROUND_SPEED_BY_CLIP.get(source_clip, CLIP_GROUND_SPEED.get(role, 0.0)))
	if not moving or clip_speed <= 0.0:
		anim_player.speed_scale = 1.0
		return
	var planar: float = Vector2(velocity.x, velocity.z).length()
	var target_rate: float = clampf(planar / clip_speed, 0.35, 1.8)
	anim_player.speed_scale = lerpf(
		anim_player.speed_scale,
		target_rate,
		clampf(delta * 8.0, 0.0, 1.0),
	)


## Port-only: Godot roster/name heuristic selecting the guard GLB skin path; no shipped UE
## skin-path selector.
func _resolve_guard_glb_path() -> String:
	var roster_model: String = str(roster().get("model", ""))
	if roster_source() != "unbound" and roster_model != "":
		return roster_model
	var lname: String = name.to_lower()
	if lname.find("haunt") >= 0:
		return "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Hauntstable/SK_Hauntstable__Body.glb"
	if lname.find("security") >= 0:
		# task-7: headed _Body variant (skeleton-identical to the headless __Body
		# torso, 97 joints same name+order; mesh_materials slots cover head+badge).
		return "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Security/SK_GuardSecurity_01_Body.glb"
	if lname.find("enforcer") >= 0:
		return "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Base/Dyn/SK_GuardEnforcer_Dyn__Body.glb"
	match GameState.difficulty:
		GameState.Difficulty.MASTER_THIEF:
			return "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Hauntstable/SK_Hauntstable__Body.glb"
		_:
			return "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Base/Dyn/SK_GuardEnforcer_Dyn__Body.glb"


## Loads materials.json + mesh_materials.json once (the same generated DBs
## the level_loader PBR path binds; re-read here so guards never depend on
## loader ordering). Keys: materials.json = UE material paths (exact +
## case-insensitive); mesh_materials.json = UE mesh paths without extension.
## Port-only: Godot loader for generated materials.json/mesh_materials.json into guard caches;
## no shipped UE material-db loader.
func _guard_ensure_material_dbs() -> void:
	if _guard_mats_db.is_empty() and FileAccess.file_exists("res://data/generated/materials.json"):
		var f := FileAccess.open("res://data/generated/materials.json", FileAccess.READ)
		if f != null:
			var p: Variant = JSON.parse_string(f.get_as_text())
			if p is Dictionary:
				_guard_mats_db = p
				for k: Variant in _guard_mats_db.keys():
					_guard_mats_lower[str(k).to_lower()] = _guard_mats_db[k]
	if (_guard_mesh_mats.is_empty()
			and FileAccess.file_exists("res://data/generated/mesh_materials.json")):
		var f2 := FileAccess.open("res://data/generated/mesh_materials.json", FileAccess.READ)
		if f2 != null:
			var p2: Variant = JSON.parse_string(f2.get_as_text())
			if p2 is Dictionary:
				_guard_mesh_mats = p2
				for k2: Variant in _guard_mesh_mats.keys():
					_guard_mesh_lower[str(k2).to_lower()] = _guard_mesh_mats[k2]


## Minimal texture load for guard binds. Returns null on a missing path; the
## caller logs the UE material path and falls back to navy, never white.
## Port-only: Godot texture load/cache helper with null-on-missing contract for material binds;
## no shipped counterpart.
func _guard_load_tex(res_path: String) -> Texture2D:
	if res_path == "":
		return null
	if _guard_tex_cache.has(res_path):
		return _guard_tex_cache[res_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded: Variant = load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	elif FileAccess.file_exists(res_path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(res_path))
		if img != null and not img.is_empty():
			if not img.has_mipmaps():
				img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_guard_tex_cache[res_path] = tex
	return tex


## Logged navy fallback. Never returns white: the retained uniform navy keeps
## the guard readable and the UE path is always pushed to the warning log
## (compare civilian rest-pose + bob: missing art holds a readable pose).
## Port-only: Godot logged navy fallback material (never white) for missing authored binds; no
## shipped fallback helper.
func _guard_navy_fallback(ue_path: String) -> StandardMaterial3D:
	push_warning("[guard_ai] missing authored bind, navy fallback (never white): " + ue_path)
	var fb := StandardMaterial3D.new()
	fb.albedo_color = GUARD_NAVY
	fb.roughness = 0.78
	return fb


## Authored PBR bind for one UE material path (materials.json "texs"
## albedo / normal / ORM + "tint"). A missing entry, a missing texture, or
## an authored white-with-no-texture all resolve to the logged navy fallback,
## never white.
## Port-only: Godot PBR bind from generated materials.json (albedo/normal/ORM/tint) with navy
## fallback; no shipped UE material binder.
func get_guard_material_for_ue(ue_mat_path: String) -> Material:
	if ue_mat_path == "":
		return _guard_navy_fallback("(empty slot)")
	if _guard_std_cache.has(ue_mat_path):
		return _guard_std_cache[ue_mat_path] as Material
	var low_mat: String = ue_mat_path.to_lower()
	var info: Variant = _guard_mats_db.get(ue_mat_path, _guard_mats_lower.get(low_mat, {}))
	if not (info is Dictionary) or (info as Dictionary).is_empty():
		var fb_missing := _guard_navy_fallback(ue_mat_path)
		_guard_std_cache[ue_mat_path] = fb_missing
		return fb_missing
	var texs: Dictionary = (info as Dictionary).get("texs", {})
	var tint: Variant = (info as Dictionary).get("tint")
	var has_tint: bool = tint is Array and (tint as Array).size() >= 3
	var alb: Texture2D = _guard_load_tex(str(texs.get("albedo", "")))
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.78
	if alb != null:
		mat.albedo_texture = alb
		if has_tint:
			mat.albedo_color = Color(
				float((tint as Array)[0]),
				float((tint as Array)[1]),
				float((tint as Array)[2]),
				1.0,
			)
	else:
		if has_tint and Color(
			float((tint as Array)[0]),
			float((tint as Array)[1]),
			float((tint as Array)[2]),
			1.0,
		) != Color(1, 1, 1, 1):
			mat.albedo_color = Color(
				float((tint as Array)[0]),
				float((tint as Array)[1]),
				float((tint as Array)[2]),
				1.0,
			)
		else:
			mat.albedo_color = GUARD_NAVY
			push_warning("[guard_ai] no recoverable albedo texture, navy fallback (never white): " + ue_mat_path)
	var norm: Texture2D = _guard_load_tex(str(texs.get("normal", "")))
	if norm != null:
		mat.normal_enabled = true
		mat.normal_texture = norm
	var orm: Texture2D = _guard_load_tex(str(texs.get("orm", "")))
	if orm != null:
		mat.ao_enabled = true
		mat.ao_texture = orm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = orm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = orm
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	_guard_std_cache[ue_mat_path] = mat
	return mat


## GLB UE key for the mesh_materials.json lookup (keys are UE paths without
## extension, e.g. /Game/Art/Animation/GuardEnforcer/Skin/Hauntstable/..).
## Port-only: Godot GLB-path to UE mesh_materials key conversion (/Game/... without extension);
## no shipped counterpart.
func _guard_ue_key_for_glb(glb_path: String) -> String:
	var p: String = glb_path
	if p.begins_with("res://assets/ue/Content/"):
		p = p.replace("res://assets/ue/Content/", "/Game/")
	if p.ends_with(".glb"):
		p = p.substr(0, p.length() - 4)
	return p


## Slot lookup shared by the body bind and the head attach (mesh_materials
## exact key first, case-insensitive fallback; empty = no authored data).
## Port-only: Godot mesh_materials slot lookup (exact then case-insensitive); no shipped
## counterpart.
func _guard_slots_for_ue_key(ue_key: String) -> Array:
	var slots: Array = []
	if _guard_mesh_mats.has(ue_key):
		var raw: Variant = _guard_mesh_mats[ue_key]
		if raw is Array:
			slots = (raw as Array).duplicate()
	if slots.is_empty():
		var low_key: String = ue_key.to_lower()
		if _guard_mesh_lower.has(low_key):
			var raw2: Variant = _guard_mesh_lower[low_key]
			if raw2 is Array:
				slots = (raw2 as Array).duplicate()
	return slots


## Per-MeshInstance3D surface bind shared by the body GLB and the head
## sub-skeleton (per-surface overrides, so the shared import is never
## mutated). Surface match mirrors level_loader _bind_glb_materials: exact
## eye rescue first (task-7: "Eyes" would substring-match the HelmetEyes
## slot), then GLB material-name substring, then slot-index fallback.
## A Preview slot-index hit on empty slots 0-2 resolves to the authored eye
## rescue; only a genuinely missing bind resolves to the logged navy fallback,
## never white.
## Port-only: Godot per-surface material override bind mirroring level_loader matching incl.
## eye rescue; no shipped UE binder.
func _bind_guard_mi_surfaces(mi: MeshInstance3D, slots: Array, ue_key: String) -> void:
	if mi == null or mi.mesh == null:
		return
	var is_preview: bool = ue_key.ends_with("SK_GuardEnforcer__Preview")
	for s in range(mi.mesh.get_surface_count()):
		var surf_name: String = str(mi.mesh.surface_get_name(s)).to_lower()
		if GUARD_EYE_RESCUE.has(surf_name):
			mi.set_surface_override_material(
				s,
				get_guard_material_for_ue(str(GUARD_EYE_RESCUE[surf_name])),
			)
			continue
		var matched: int = -1
		if surf_name != "" and surf_name.length() >= 3:
			for i in range(slots.size()):
				var mp := str(slots[i])
				if mp == "":
					continue
				var short := mp.get_file().split(".")[0].to_lower()
				if short == "" or short.length() < 3:
					continue
				if surf_name.find(short) >= 0 or short.find(surf_name) >= 0:
					matched = i
					break
		if matched == -1 and s < slots.size():
			matched = s
		if matched < 0 or matched >= slots.size():
			mi.set_surface_override_material(s, _guard_navy_fallback(ue_key + " surface " + str(s)))
			continue
		var slot_path := str(slots[matched])
		if slot_path == "":
			if is_preview and matched >= 0 and matched < GUARD_PREVIEW_EYE_BY_SLOT.size():
				mi.set_surface_override_material(
					s,
					get_guard_material_for_ue(str(GUARD_PREVIEW_EYE_BY_SLOT[matched])),
				)
			else:
				mi.set_surface_override_material(
					s,
					_guard_navy_fallback(ue_key + " slot " + str(matched)),
				)
		else:
			mi.set_surface_override_material(s, get_guard_material_for_ue(slot_path))


## Binds the authored slot materials from mesh_materials.json onto the
## instantiated guard GLB (per-MeshInstance3D surface overrides, so the shared
## import is never mutated). Head geometry for body-only SKs arrives via
## _attach_guard_head below; this bind covers the body instance only.
## Port-only: Godot walk of instantiated GLB MeshInstance3Ds applying authored slot materials;
## no shipped counterpart.
func _bind_guard_glb_materials(inst: Node) -> void:
	_guard_ensure_material_dbs()
	var ue_key: String = _guard_ue_key_for_glb(_resolve_guard_glb_path())
	var slots: Array = _guard_slots_for_ue_key(ue_key)
	if slots.is_empty():
		push_warning("[guard_ai] no mesh_materials slots for " + ue_key + "; surfaces keep import material (white risk logged)")
		return
	for mi_var in inst.find_children("*", "MeshInstance3D", true, false):
		_bind_guard_mi_surfaces(mi_var as MeshInstance3D, slots, ue_key)


## Head sub-skeleton attach (task-7). Body-only SKs carry no head geometry;
## the extracted headed SK is instanced and its MeshInstance3Ds are reparented
## under the body Skeleton3D, so the head follows the guard animation (the
## joint name+order identity is verified by GLB JSON dump in task-7.md).
## The moved meshes keep their global transform and resolve their skeleton via
## the new parent; the spare head instance is freed. Head surfaces bind the
## head UE key slots through the same authored chain; only a genuinely missing
## bind falls to logged navy with the UE path.
## Port-only: Godot head sub-skeleton reparenting for body-only SKs (joint identity verified in
## task-7); no shipped UE head attach.
func _attach_guard_head(inst: Node, body_glb_path: String) -> void:
	var head_glb: String = str(GUARD_HEAD_GLB.get(body_glb_path, ""))
	if head_glb == "":
		return
	var packed := ResourceLoader.load(head_glb) as PackedScene
	if packed == null:
		push_warning("[guard_ai] head GLB missing, body keeps torso-only mesh (never white): " + head_glb)
		return
	var skels: Array[Node] = inst.find_children("*", "Skeleton3D", true, false)
	var body_skel := (skels[0] as Skeleton3D) if not skels.is_empty() else null
	if body_skel == null:
		push_warning("[guard_ai] no body Skeleton3D under " + body_glb_path + "; head attach skipped")
		return
	_guard_ensure_material_dbs()
	var head_ue_key: String = _guard_ue_key_for_glb(head_glb)
	var head_slots: Array = _guard_slots_for_ue_key(head_ue_key)
	var head_inst := packed.instantiate() as Node
	if head_inst == null:
		push_warning("[guard_ai] head GLB failed to instantiate: " + head_glb)
		return
	var head_skels: Array[Node] = head_inst.find_children("*", "Skeleton3D", true, false)
	var head_skel: Skeleton3D = (head_skels[0] as Skeleton3D) if not head_skels.is_empty() else null
	visual_root.add_child(head_inst)
	head_inst.rotation_degrees.y = 180.0
	var moved := 0
	for mi_var in head_inst.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_var as MeshInstance3D
		if mi == null:
			continue
		if not head_slots.is_empty():
			_bind_guard_mi_surfaces(mi, head_slots, head_ue_key)
		if mi.skin != null and head_skel != null:
			# Dyn body has 100 joints, Head01 Helm 95 and a different order;
			# remap every skin bind to the body index by bone name.
			var old_skin: Skin = mi.skin
			var new_skin: Skin = old_skin.duplicate() as Skin
			if new_skin != null:
				for b in range(new_skin.get_bind_count()):
					var bn: String = str(new_skin.get_bind_name(b))
					if bn == "":
						var ob: int = new_skin.get_bind_bone(b)
						if ob >= 0 and ob < head_skel.get_bone_count():
							bn = str(head_skel.get_bone_name(ob))
					var nb: int = body_skel.find_bone(bn)
					if nb >= 0:
						new_skin.set_bind_bone(b, nb)
				mi.skin = new_skin
		var t: Transform3D = mi.global_transform
		mi.get_parent().remove_child(mi)
		body_skel.add_child(mi)
		mi.global_transform = t
		mi.skeleton = mi.get_path_to(body_skel)
		moved += 1
	head_inst.queue_free()
	if moved == 0:
		push_warning("[guard_ai] head GLB carried no meshes, body keeps torso-only mesh: " + head_glb)


## Real CT_AIStats values (GuardBaseHealth 30, GuardBaseHealthRegenRate 15/s);
## eval_curve fallbacks repeat the extracted numbers for missing tables.
## Steam: CT_AIStats GuardBaseHealth 30 (extracted/json/Gameplay/Tuning/CT_AIStats.json)
func _guard_max_hp() -> float:
	return GameData.eval_curve(
		"CT_AIStats",
		"GuardBaseHealth",
		GameState.difficulty_curve_x(),
		GUARD_MAX_HP_FALLBACK,
	)


## Steam: CT_AIStats GuardBaseHealthRegenRate 15/s
## (extracted/json/Gameplay/Tuning/CT_AIStats.json)
func _guard_regen_rate() -> float:
	return GameData.eval_curve(
		"CT_AIStats",
		"GuardBaseHealthRegenRate",
		GameState.difficulty_curve_x(),
		GUARD_REGEN_FALLBACK,
	)


## Ally-revive hold (GA_SyncedAbility_Revive InteractHoldDuration 5.0 s);
## falls back to 5.0 when downed.json is unreadable.
## Steam: GA_SyncedAbility_Revive InteractHoldDuration 5.0 s
## (extracted/json/Gameplay/Combat/SyncedAbilities/Player/GA_SyncedAbility_Revive_Guard.json)
static func revive_hold_s() -> float:
	if _downed_data.is_empty() and FileAccess.file_exists(DOWNED_PATH):
		var f: FileAccess = FileAccess.open(DOWNED_PATH, FileAccess.READ)
		if f != null:
			var data: Variant = JSON.parse_string(f.get_as_text())
			if data is Dictionary:
				_downed_data = data
	return float(_downed_data.get("revive_hold_s", REVIVE_HOLD_FALLBACK))


## Health regen while conscious: +regen_rate/s up to the real max.
## P1 in-combat regen: CT_AIStats GuardBaseHealthRegenRate 15/s healed 0->full
## in ~2 s mid-fight, so chip damage evaporated (UE CT_AIStats regen rows are
## real; the Godot-side combat gate + damage blackout below are retained
## tuning, fail-loud when the table is unreadable).
## Port-only: Godot conscious-HP regen tick with combat gate and 4 s damage blackout; rate
## value CT_AIStats data, tick glue port-specific.
func _tick_regen(delta: float) -> void:
	if state == Alertness.KNOCKED_OUT or state == Alertness.COMBAT:
		return
	if _regen_blackout > 0.0:
		return
	var cap: float = _guard_max_hp()
	if health < cap:
		health = minf(cap, health + _guard_regen_rate() * delta)


## Central alertness transition. Resets the authored "time in current detection
## level" decay gate (detection.json min_seconds_in_level_before_decay) and
## clamps detection on a downward transition so stale meter value cannot leak
## into a calmer level. SEARCH also resets this clock, but SEARCH decay bypasses
## the gate entirely (decay_step_detection), so the reset cannot freeze the meter.
## Steam: ATATCharacterAIBase::OnEscalationStateChanged (TAT.hpp:4667); Godot FSM
## transition/clamp/tag glue follows.
func _set_state(new_state: int) -> void:
	if state == new_state:
		return
	var previous_state: int = state
	state = new_state
	_seconds_in_state = 0.0
	# #442: the guard's authored alertness IS its gameplay-tag surface, so a real
	# state transition is what the 20 GameplayTagChange gates react to. Mapping
	# the numeric alertness to an `Alertness.<NAME>` tag is a PORT INFERENCE -
	# the cook serialises the tag name only - and is registered in events.gd.
	_st_push(StateTreeEvents.GAMEPLAY_TAG_CHANGE, {
		"tag": "Alertness." + alertness_name(new_state),
		"previous": "Alertness." + alertness_name(previous_state),
	})
	# P1 sticky de-escalation: state_timer was set manually at every call
	# site, so one miss = stale-timer leak. Central reset (callers overwrite).
	state_timer = 0.0
	if previous_state == Alertness.COMBAT and new_state != Alertness.COMBAT:
		_release_combat_role()
		# #442: leaving combat drops the target, and the trees gate on that.
		if _st_target_id != 0:
			_st_push(StateTreeEvents.TARGET_CHANGE, {
				"target": 0,
				"previous": _st_target_id,
				"acquired": false,
			})
			_st_target_id = 0
	# P1 ally-revive strand: escalating mid-revive left _revive_target set with
	# no reset path (the old early return skipped cleanup). Clear on leaving
	# the calm set (UE GA_SyncedAbility_Revive channel breaks on alert).
	if (new_state != Alertness.NEUTRAL
			and new_state != Alertness.SUSPICIOUS
			and new_state != Alertness.SEARCH
			and new_state != Alertness.ALERTED):
		_revive_target = null
		_revive_progress = 0.0
	detection = clamped_detection_for_transition(previous_state, new_state, detection)
	_apply_authored_escalation(new_state)
	# W11-A: authored VO for the transition. The speaker comes from the weapon
	# set (Hauntstable -> Hauntstable1); the director skips a triple that speaker
	# never authored and enforces its own cooldowns, so no line is invented and
	# no bark repeats back to back.
	if AudioManager != null and AudioManager.has_method("play_vo_transition"):
		AudioManager.play_vo_transition(
			alertness_name(previous_state), alertness_name(new_state), vo_speaker(), global_position)
	_emit_alert_state_if_needed(true)


## Typed bool read for Object.get(): Godot 4.7 rejects bool(Variant) on a
## lookup that may be null or non-bool.
## Port-only: Godot typed bool Variant read guard (Godot 4.7 rejects bool(Variant) on null); no
## shipped counterpart.
static func _bool_property(obj: Object, prop: String) -> bool:
	if obj == null:
		return false
	var value: Variant = obj.get(prop)
	return value is bool and value == true


## 06-26: shout-caused entries pass their originating event_id and never
## re-emit (recipients of a shout must not hop it 14 m further); sight-driven
## entries emit once per breaker window. Default (0) keeps legacy callers.
## Port-only: Godot NoiseBus guard_alert shout emitter with 14 m hop guard and re-emit breaker;
## no shipped UE shout emitter.
func _emit_shout(radius_m: float, shout_event_id: int) -> void:
	if shout_event_id != 0:
		# Shout-caused transition: record acted-on event, never re-emit.
		_shout_seen[shout_event_id] = Time.get_ticks_msec()
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_shout_emit_ms < SHOUT_REEMIT_BREAKER_MS:
		return
	_last_shout_emit_ms = now_ms
	# Bounded prune (06-26): stale acted-on shout ids must not accumulate;
	# shout event_ids are monotonic, pruning old ids cannot re-open them
	# (NoiseBus never re-issues an id for the same record).
	var expired: Array[int] = []
	for id: Variant in _shout_seen.keys():
		if now_ms - int(_shout_seen[id]) > SHOUT_REEMIT_BREAKER_MS:
			expired.append(int(id))
	for id: int in expired:
		_shout_seen.erase(id)
	NoiseBus.emit_noise(global_position, radius_m, self, "guard_alert")


## Steam: ATATCharacterAIBase::_alertnessComponent ALERTED entry (TAT.hpp:4706); Godot 6 s hold
## + shout glue follows.
func _enter_alerted(shout_event_id: int = 0) -> void:
	if state == Alertness.ALERTED or state == Alertness.COMBAT:
		return
	_set_state(Alertness.ALERTED)
	# Sprint Wave-3 W2 (audit 06 P1): single owner of the ALERTED hold.
	# _set_state zeroes state_timer; three call sites used to set 6.0 BEFORE
	# calling this, so the transition clobbered it and ALERTED collapsed to
	# SEARCH next frame. Set here, after the transition, never before.
	state_timer = 6.0
	_emit_shout(14.0, shout_event_id)


## Steam: ATATCharacterAIBase::_alertnessComponent COMBAT entry (TAT.hpp:4706); Godot 12 m
## shout glue follows.
func _enter_combat(shout_event_id: int = 0) -> void:
	if state == Alertness.COMBAT:
		return
	_set_state(Alertness.COMBAT)
	_emit_shout(12.0, shout_event_id)


## Steam: FTATDetectionSettings RampSettings per alertness (TAT.hpp:991); Godot SEARCH reuses
## Suspicious row.
func _ramp_for_state() -> Dictionary:
	match state:
		Alertness.NEUTRAL:
			return DETECTION_RAMPS[0]
		Alertness.SUSPICIOUS, Alertness.SEARCH:
			return DETECTION_RAMPS[1]
		Alertness.ALERTED:
			return DETECTION_RAMPS[2]
		_:
			return DETECTION_RAMPS[3]


## Real UE detection rate (detections/sec) at a distance for the current
## alertness: 100 / (agnostic * dist_m + critical_time), with the crouch
## multiplier applied only at/over CrouchSettings.MinimumDistance.
## Returns INF inside critical range (instant spot).
## Steam: FTATDetectionRampSettings CriticalRange/CriticalTime/AgnosticPerMeter (TAT.hpp:980)
func get_detection_rate(dist_m: float, crouching: bool) -> float:
	var ramp: Dictionary = _ramp_for_state()
	var time_s: float = float(ramp.get("agnostic", 0.4)) * dist_m + float(ramp.get("critical_time", 0.0))
	if dist_m <= float(ramp.get("critical_range", 2.0)) or time_s <= 0.0:
		return INF
	var rate: float = 100.0 / time_s
	if crouching and dist_m >= float(ramp.get("crouch_min", 2.75)):
		rate *= float(ramp.get("crouch_mult", 0.75))
	return rate


## Full authored detection gain (points/sec) for one visible frame: the distance
## ramp x the sprint modifier x the Neutral-only height-difference curve. Light
## visibility is deliberately absent: C_LightIntensityToRangeMultiplier gates
## acquisition range in _can_see_player, so light affects whether the guard can
## see the player, never a second multiplicative ramp once it can. Pure, so the
## single-light contract is directly testable.
## Steam: DA_DetectionSettings ramp x sprint x height curve composition
## (extracted/json/AI/Data/DA_DetectionSettings.json)
func detection_gain_per_second(
	dist_m: float,
	crouching: bool,
	sprinting: bool,
	height_diff_m: float,
) -> float:
	var rate: float = get_detection_rate(dist_m, crouching)
	rate *= sprint_ramp_multiplier(sprinting)
	if state == Alertness.NEUTRAL:
		# DA_DetectionSettings wires the height curve only on the Neutral ramp.
		rate *= height_difference_strength_multiplier(height_diff_m)
	return rate


## Authored detection-meter decay duration for an alertness level.
## Steam: DA_AlertnessSettings DecayTimeSeconds per level
## (extracted/json/AI/Alertness/DA_AlertnessSettings.json)
static func detection_decay_seconds(alertness: int) -> float:
	return float(DECAY_SECONDS_BY_STATE.get(alertness, DECAY_BASE_SECONDS))


## Authored detection-meter decay in points per second: the 0..100 meter empties
## over DA_AlertnessSettings.DecayTimeSeconds for the current alertness level.
## Steam: DA_AlertnessSettings DecayTimeSeconds -> 100/seconds
## (extracted/json/AI/Alertness/DA_AlertnessSettings.json)
static func detection_decay_per_second(alertness: int) -> float:
	var seconds: float = detection_decay_seconds(alertness)
	if seconds <= 0.0:
		return 0.0
	return 100.0 / seconds


## One frame of authored decay for the 0..100 meter. _physics_process checks
## the two detection.json gates before calling this.
## Steam: UTATAlertnessComponent decay getters (TAT.hpp:8364); Godot one-frame linear step
## clamped at 0.
static func decayed_detection(current: float, delta: float, alertness: int) -> float:
	return maxf(0.0, current - detection_decay_per_second(alertness) * delta)


## One no-sight frame of the detection meter. NEUTRAL, SUSPICIOUS, ALERTED and
## COMBAT keep both authored DA_DetectionSettings gates. SEARCH has no authored
## DA_AlertnessSettings row, so it decays unconditionally at the fallback
## duration DetectionDecaySeconds (7.0 s): an inference from the data (the
## Godot-only search level reuses the base decay duration), not decompiled
## behaviour. Its 6 s state_timer therefore cannot freeze the meter.
## Steam: FTATDetectionDecaySettings gates MinSecondsInLevel/MinSecondsSinceVisible
## (TAT.hpp:963)
static func decay_step_detection(
	alertness: int,
	current: float,
	seconds_in_state: float,
	seconds_since_visible: float,
	delta: float,
) -> float:
	if alertness != Alertness.SEARCH \
		and (seconds_in_state < DECAY_MIN_SECONDS_IN_LEVEL \
			or seconds_since_visible < DECAY_MIN_SECONDS_SINCE_VISIBLE):
		return current
	return decayed_detection(current, delta, alertness)


## Detection value a state change may carry into the new level. Upward
## transitions keep the meter; a downward transition clamps it to the new
## state's entry ceiling so stale detection cannot leak across. SEARCH has no
## authored/retained threshold, so it is never clamped: its unconditional
## fallback decay empties the meter instead.
## Port-only: Godot downward-transition detection clamp to entry ceiling (SEARCH never
## clamped); no shipped UE clamp helper.
static func clamped_detection_for_transition(
	old_state: int,
	new_state: int,
	current: float,
) -> float:
	var old_rank: int = int(ALERTNESS_RANK.get(old_state, -1))
	var new_rank: int = int(ALERTNESS_RANK.get(new_state, -1))
	if old_rank < 0 or new_rank < 0 or new_rank >= old_rank:
		return current
	var ceiling: float = float(DETECTION_ENTRY_CEILING.get(new_state, current))
	return minf(current, ceiling)


## Entry ceiling for a state, exposed for tests. -1.0 means the level has no
## clamp (SEARCH / KNOCKED_OUT).
## Port-only: Godot accessor for DETECTION_ENTRY_CEILING table (-1.0 = no clamp); no shipped
## counterpart.
static func detection_entry_ceiling(alertness: int) -> float:
	return float(DETECTION_ENTRY_CEILING.get(alertness, -1.0))


## detection.json tag_ramp_modifiers["Status.Sprinting"]: x8 detection ramp
## while the player is sprinting, x1 otherwise.
## Steam: DA_DetectionSettings Status.Sprinting tag ramp modifier x8
## (extracted/json/AI/Data/DA_DetectionSettings.json)
static func sprint_ramp_multiplier(sprinting: bool) -> float:
	return SPRINT_RAMP_MULTIPLIER if sprinting else 1.0


## Curve_AI_HeightDifferenceToStrengthMultiplier. The 2.0 m key is
## RCIM_Constant, so it holds 1.0 until the 3.0 m key drops the strength to 0.0.
## Steam: Curve_AI_HeightDifferenceToStrengthMultiplier
## (extracted/json/AI/Alertness/Curve_AI_HeightDifferenceToStrengthMultiplier.json)
static func height_difference_strength_multiplier(height_diff_m: float) -> float:
	if height_diff_m < HEIGHT_STRENGTH_ZERO_M:
		return 1.0
	return 0.0


## Light value the guard uses for the player: sampled light visibility raised to
## the authored movement-speed floor (C_MovementSpeedToMinimumLightDetectionValue,
## BP_TATPlayerCharacter LightDetectionComponent._MovementSpeedToMinimumLightIntensity).
## Steam: ATATCharacterAIBase _LightIntensityToRangeMultiplierCurve speed floor (TAT.hpp:4688)
func _player_light_value(player: CharacterBody3D) -> float:
	if player == null:
		return GameState.player_light_visibility
	var planar_speed_cm_s: float = Vector2(player.velocity.x, player.velocity.z).length() * 100.0
	var floor_value: float = LightProbeScript.minimum_light_detection_for_speed(planar_speed_cm_s)
	return maxf(GameState.player_light_visibility, floor_value)


## Real movement speed (m/s) for the current alertness state.
## Steam: UTATAIStatesSpeedMapping::StatesToSpeeds (TAT.hpp:8185); values
## DA_AIStatesToSpeed_Guard.json
func get_state_speed() -> float:
	match state:
		Alertness.NEUTRAL:
			return patrol_speed
		Alertness.SUSPICIOUS:
			return suspicious_speed
		Alertness.ALERTED:
			return ALERTED_SPEED * _speed_scale
		Alertness.SEARCH:
			return patrol_speed * 1.15
		Alertness.COMBAT:
			return chase_speed
		_:
			return 0.0


## Port-only: Godot _physics_process frame driver (KO timer, regen, perception, movement
## dispatch); no shipped UE tick counterpart.
func _physics_process(delta: float) -> void:
	if GameState.state != "playing":
		return
	if state == Alertness.KNOCKED_OUT:
		ko_timer -= delta
		if ko_timer <= 0.0:
			_recover_from_ko()
		else:
			_update_guard_anim(delta)
			if _st_shadow != null:
				_st_shadow.tick(delta)
		return

	_tick_regen(delta)
	_drowsy.tick(delta)
	_role_prune_timer -= delta
	if _role_prune_timer <= 0.0:
		_role_prune_timer = 0.25
		ReactionRoles.prune(Time.get_ticks_msec())
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	_regen_blackout = maxf(0.0, _regen_blackout - delta)
	_seconds_in_state += delta
	var players: Array[Node] = get_tree().get_nodes_in_group("player")
	var player: CharacterBody3D = _nearest_player(players)
	_update_disguise_viewcone(delta, player)
	var sees_player: bool = _can_see_player(player)

	if sees_player:
		# Real UE ramp (DA_DetectionSettings): time-to-detect(s) = agnostic *
		# dist_m + critical_time; rate = 100/time; crouch x0.75 at/over 2.75m.
		# Sprint x8 and the Neutral-only height curve are authored; the smoke/LOS
		# checks and 15/45/100 state thresholds are retained (no UE source).
		# W6G single light: light visibility gates acquisition RANGE only
		# (_can_see_player -> C_LightIntensityToRangeMultiplier). The old
		# port-only `vis_mult` here scaled the ramp too, so darkness slowed
		# detection twice; it is gone.
		_seconds_since_visible = 0.0
		var dist_m: float = player.global_position.distance_to(global_position)
		var rate: float = detection_gain_per_second(
			dist_m,
			_bool_property(player, "is_crouching"),
			_bool_property(player, "is_sprinting"),
			absf(player.global_position.y - global_position.y))
		if is_inf(rate):
			detection = 100.0
		else:
			detection = minf(100.0, detection + rate * delta)
		investigate_pos = player.global_position
		# Rank-based promotion: the enum declares SEARCH(4) after COMBAT(3),
		# so raw </== comparisons misorder it (T2 dead zone 15-99). Compare
		# detection-ladder ranks instead; KNOCKED_OUT is unranked and sorts
		# above every conscious level so sight can never promote it (the KO
		# branch returns before this ramp in any case).
		var sight_rank: int = int(ALERTNESS_RANK.get(state, 99))
		if detection >= DETECTION_COMBAT_AT:
			_enter_combat()
			GameState.ever_spotted = true
			GameState.ever_chased = true
		elif (detection >= DETECTION_ALERTED_AT
				and sight_rank < int(ALERTNESS_RANK[Alertness.ALERTED])):
			_enter_alerted() # hold owned inside (W2 single-owner)
			GameState.ever_spotted = true
		elif (detection >= DETECTION_SUSPICIOUS_AT
				and sight_rank < int(ALERTNESS_RANK[Alertness.SUSPICIOUS])):
			_set_state(Alertness.SUSPICIOUS)
			state_timer = 5.0
	else:
		_seconds_since_visible += delta
		# Authored decay: NEUTRAL/SUSPICIOUS/ALERTED/COMBAT need 6 s in level
		# and 4 s without sight. SEARCH has no authored row and decays
		# unconditionally at the fallback rate (see decay_step_detection).
		detection = decay_step_detection(
			state,
			detection,
			_seconds_in_state,
			_seconds_since_visible,
			delta,
		)
		if state == Alertness.COMBAT and detection <= 35.0:
			_set_state(Alertness.ALERTED)
			state_timer = 6.0
		elif state == Alertness.ALERTED:
			state_timer -= delta
			if state_timer <= 0.0:
				_set_state(Alertness.SEARCH)
				state_timer = 6.0
		elif state == Alertness.SUSPICIOUS and detection <= 0.0:
			_set_state(Alertness.SEARCH)
			# W6G: the authored short/long investigation selects how long the
			# guard fans out (ST_InvestigateStims_Guard Short/Long Investigation).
			state_timer = investigation_search_seconds
		elif state == Alertness.SEARCH:
			state_timer -= delta
			if state_timer <= 0.0:
				_set_state(Alertness.NEUTRAL)

	_update_indicator()
	_emit_alert_state_if_needed(false)
	_update_ally_wakeup(delta)
	_scan_downed_guards(delta)
	# The hand FSM is the sole movement authority (#442 shadow-only; the
	# Phase 3B.1 writer spike is deleted -- zero writer activation).
	_move_ai(delta, player)
	_update_guard_anim(delta)
	if _st_shadow != null:
		_st_shadow.tick(delta)


## P2 players.back(): the guard sensed only the last node in the player
## group, fragile if a decoy/astral clone ever joins. Sense the nearest
## player-group body instead (single-player behavior unchanged).
## Port-only: Godot nearest-player-group selection replacing players.back(); no shipped UE
## nearest-target helper.
func _nearest_player(players: Array[Node]) -> CharacterBody3D:
	var best: CharacterBody3D = null
	var best_d: float = INF
	for n in players:
		var b := n as CharacterBody3D
		if b == null:
			continue
		var d: float = global_position.distance_to(b.global_position)
		if d < best_d:
			best_d = d
			best = b
	return best


## Steam: ST_Patrol waypoint walk (extracted/json/AI/StateTrees/SubTrees/ST_Patrol.json); Godot
## planar dispatch glue.
func _move_ai(delta: float, player: CharacterBody3D) -> void:
	var target: Vector3 = global_position
	var spd: float = patrol_speed
	match state:
		Alertness.NEUTRAL:
			# Authored patrol: stand at a waypoint for its WaitSeconds, face the
			# authored yaw when the point carries facing, and reverse at the
			# ends of a PingPong path. Without authored data this is the same
			# walk-then-advance loop as before.
			if _patrol_service_waypoint(delta):
				target = global_position
				spd = 0.0
			else:
				target = patrol_points[wp_index]
		Alertness.SUSPICIOUS:
			target = investigate_pos
			spd = suspicious_speed
		Alertness.ALERTED:
			target = investigate_pos
			spd = get_state_speed()
		Alertness.SEARCH:
			# Fan out around the last known position instead of freezing on it.
			# Goal drawn from the shipped EQS donut band [100,400] cm around
			# investigate_pos (SEARCH_DONUT_* above; replaces the invented 4 m ring).
			_search_goal_timer -= delta
			if (_search_goal_timer <= 0.0
					or _search_goal == Vector3.ZERO
					or global_position.distance_to(_search_goal) < 1.2):
				var ang: float = fmod(search_scan_phase * 2.3 + float(get_instance_id() % 29), TAU)
				var frac: float = fmod(search_scan_phase * 1.7 + float(get_instance_id() % 13), 1.0)
				var rad: float = SEARCH_DONUT_INNER_M + frac * (SEARCH_DONUT_OUTER_M - SEARCH_DONUT_INNER_M)
				_search_goal = investigate_pos + Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
				_search_goal_timer = 2.5
			target = _search_goal
			spd = patrol_speed * 1.15 # retained search-hustle factor on the real Neutral base
		Alertness.COMBAT:
			# W8 authored ranged combat + the DT_ReactionEvents.Combat pair
			# (RE-I-11/12): one Chaser closes and melees, everyone else is the
			# default Combat.RangedAttack role and holds the authored EQS band
			# 2..10 m with line of sight, firing the CT_Melee_RangedAttackDamage
			# curve (10 dmg @ 0 m -> 2 @ 20 m) on the 2 s cooldown.
			if player != null:
				var combat: Dictionary = _service_combat(player, delta)
				target = combat.get("target", global_position) as Vector3
				spd = float(combat.get("speed", 0.0))

	var flat: Vector3 = Vector3(target.x - global_position.x, 0, target.z - global_position.z)
	if flat.length() > 0.25 and spd > 0.0:
		# RE-I-10: route through the navigation map when one exists; the helper
		# falls back to this same straight-line vector (loudly, once) when no
		# NavigationRegion3D has been baked. Arrival stays the caller's test.
		# Issue #89 fail closed: a ZERO steer means the degraded straight line
		# is blocked by a wall, a closed door leaf or a blocking volume, so
		# hold position (wait) instead of falling back to the straight vector
		# that aims through it. Retried every frame: an opening door resumes.
		var steer: Vector3 = _nav.step_towards(target)
		if steer.length() < 0.0001:
			velocity.x = 0.0
			velocity.z = 0.0
		else:
			var dir: Vector3 = steer
			velocity.x = dir.x * spd
			velocity.z = dir.z * spd
			if state == Alertness.SEARCH:
				# P2 SEARCH pan vs look_at: the body snap-turn fought the
				# procedural visual_root +/-35 deg scan. Ease the yaw so the scan
				# reads as head motion over a turning body.
				var target_yaw: float = atan2(-dir.x, -dir.z)
				rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 5.0, 0.0, 1.0))
			else:
				look_at(global_position + dir, Vector3.UP)
	else:
		velocity.x = 0.0
		velocity.z = 0.0

	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()


## One combat frame for this guard. Returns {"target": Vector3, "speed": float}.
## Chaser: close on the target and melee inside the authored damage radius.
## Ranged (default role): hold the authored 2..10 m EQS band, fire when the
## target is inside the damage curve's 20 m extent with line of sight, and back
## off when the player closes inside the band minimum.
## Steam: ST_Subtree_Combat chaser/ranged roles
## (extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Combat.json); Godot frame glue.
func _service_combat(player: CharacterBody3D, _delta: float) -> Dictionary:
	ReactionRoles.prune(Time.get_ticks_msec())
	# #442: TargetChange gates 96 authored transitions - the single highest-value
	# event in the payload. Emit only when the guard actually acquires or
	# switches target, never once per frame.
	if player != null:
		var tid: int = player.get_instance_id()
		if tid != _st_target_id:
			_st_push(StateTreeEvents.TARGET_CHANGE, {
				"target": tid,
				"previous": _st_target_id,
				"acquired": _st_target_id == 0,
			})
			_st_target_id = tid
	var to_player: Vector3 = player.global_position - global_position
	var dist: float = to_player.length()
	# "Melee up close" (ST_Subtree_Combat Chaser branch) applies to every role:
	# nobody fires a ranged weapon at 1 m.
	if dist <= MELEE_RADIUS:
		if attack_cooldown <= 0.0:
			# RE-F-12: the swing starts here; _apply_guard_melee_hit lands the
			# damage inside the authored CombatHitbox window (0.92-1.17 s of a
			# 2.13 s club swing), never on this frame. The Combat.Hit stim is
			# emitted at contact, not at swing start.
			_play_guard_attack()
			attack_cooldown = MELEE_COOLDOWN
		combat_role = _combat_role(player, true)
		return { "target": player.global_position, "speed": get_state_speed() }
	# H-C03: keep asking for the chaser role once this guard holds it, and ask
	# for it whenever the player is inside the authored EQS band minimum (the
	# "melee up close" window). Passing `false` here made claim_combat return
	# RANGED before its existing-claim branch, so ROLE_CHASER was unreachable
	# past 1.0 m and a chaser was demoted the instant the player stepped to
	# 1.01 m. A guard with no claim outside the band still reads RANGED, so the
	# default role, CHASER_MAX and the 5 s grace are unchanged.
	var band_min: float = RangedAttack.ideal_band_m().x
	if combat_role == COMBAT_ROLE_CHASER and not _has_live_chaser_claim(player):
		combat_role = ""
	var wants_chaser: bool = combat_role == COMBAT_ROLE_CHASER or dist <= band_min
	var role: String = _combat_role(player, wants_chaser)
	if role == COMBAT_ROLE_CHASER:
		return { "target": player.global_position, "speed": get_state_speed() }
	var los: bool = _los_to_player(player)
	var band: Vector2 = RangedAttack.ideal_band_m()
	if RangedAttack.needs_reposition(dist):
		if dist < band.x:
			# Too close for the authored firing position: step back to the band.
			var away: Vector3 = -to_player
			away.y = 0.0
			if away.length() < 0.001:
				away = global_transform.basis.z
			return {
				"target": global_position + away.normalized() * 2.0,
				"speed": suspicious_speed,
			}
		# Beyond the authored EQS band: close in (do not fire outside 2..10 m).
		return { "target": player.global_position, "speed": get_state_speed() }
	if RangedAttack.can_fire(dist, attack_cooldown, los):
		_fire_ranged_at(player, dist)
		return { "target": global_position, "speed": 0.0 }
	if not los or dist > band.y:
		return { "target": player.global_position, "speed": get_state_speed() }
	# Inside the band with LOS but on cooldown: hold position and keep facing.
	_face_towards(player.global_position)
	return { "target": global_position, "speed": 0.0 }


## True when this guard still holds the live Chaser claim in ReactionRoles
## for `player`. Prevents a stale cached `combat_role` from re-creating a
## pruned Chaser entry outside the EQS band minimum.
## Steam: UTATAIReactionCoordinatorSubsystem::RegisterAIForActorTarget (TAT.hpp:8079); Godot
## live-claim probe glue.
func _has_live_chaser_claim(player: CharacterBody3D) -> bool:
	if player == null:
		return false
	# 06-14: public probe only — never reach into ReactionRoles' private registry.
	return ReactionRoles.has_combat_claim(
		ReactionRoles.combat_key(player.get_instance_id()),
		get_instance_id(),
	)


## The authored combat role for this guard (DT_ReactionEvents.Combat: one Chaser
## with a 5 s registration grace, RangedAttack as the default role).
## Steam: DT_ReactionEvents Combat one Chaser + RangedAttack default
## (extracted/json/AI/Data/DT_ReactionEvents.json)
func _combat_role(player: CharacterBody3D, wants_chaser: bool) -> String:
	var key: String = ReactionRoles.combat_key(player.get_instance_id())
	var previous: String = combat_role
	combat_role = ReactionRoles.claim_combat(
		key,
		get_instance_id(),
		Time.get_ticks_msec(),
		wants_chaser,
	)
	# #442: a claim that actually changed this guard's authored reaction role is
	# the ReactionRoleChange event the trees gate on (6 gates in the payload).
	if combat_role != previous:
		_st_push(StateTreeEvents.REACTION_ROLE_CHANGE, {
			"role": combat_role,
			"previous": previous,
			"target": key,
		})
	return combat_role


## Steam: UTATAIReactionCoordinatorSubsystem::UnregisterActorForActorTarget (TAT.hpp:8077);
## Godot release glue.
func _release_combat_role() -> void:
	var previous_role: String = combat_role
	combat_role = ""
	ReactionRoles.release_combat(get_instance_id())
	# #442: the authored ReactionEventEnd fires when the reaction ends.
	if previous_role != "":
		_st_push(StateTreeEvents.REACTION_EVENT_END, { "role": previous_role })


## #442: push one authored StateTree event from a real state transition.
## Silent when the shadow runner is off (the shipped default) — the event bus is
## a no-op, never a synthetic test hook. Registered emitters live in
## `src/ai/statetree/events.gd` (EMITTERS) so the census stays honest.
## Port-only: Godot StateTree shadow event-bus push (silent when shadow off); no shipped UE
## event-bus counterpart.
func _st_push(tag: String, payload: Dictionary = {}) -> void:
	if _st_shadow == null or tag == "":
		return
	_st_shadow.push_event(tag, payload)


## Fire one authored ranged attack: damage from the distance curve, accuracy
## stack bookkeeping, 2 s cooldown, shock contract on the victim and the authored
## Combat.Hit hearing stimulus.
## Steam: GA_MeleeRangedAttack ranged delivery + accuracy/cooldown
## (extracted/json/Gameplay/Combat/Guard/Melee/RangedAttack/GA_MeleeRangedAttack.json)
func _fire_ranged_at(player: CharacterBody3D, dist_m: float) -> void:
	var result: Dictionary = RangedAttack.deliver(player, dist_m, "guard_ranged")
	last_ranged_damage = float(result.get("damage", 0.0))
	_ranged_hits += 1
	ranged_accuracy_stacks = RangedAttack.stacks_after_shot(ranged_accuracy_stacks)
	_accuracy_age_s = 0.0
	attack_cooldown = RangedAttack.COOLDOWN_S
	_play_guard_attack()
	_face_towards(player.global_position)
	ranged_attack_fired.emit(result)
	NoiseBus.emit_noise(player.global_position, 10.0, self, "combat_hit")
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null:
		var muzzle: Vector3 = global_position + Vector3.UP * 1.3
		var hit_pt: Vector3 = player.global_position + Vector3.UP * 1.0
		if VfxManagerRef.has_method("spawn_lightning_beam"):
			VfxManagerRef.call("spawn_lightning_beam", self, muzzle, hit_pt, 0.35)


## Steam: UTATAITask_RotateToFace::RotateToFaceLocation (TAT.hpp:8198); Godot planar look_at
## snap glue.
func _face_towards(point: Vector3) -> void:
	var dir: Vector3 = point - global_position
	dir.y = 0.0
	if dir.length() > 0.25:
		look_at(global_position + dir.normalized(), Vector3.UP)


## World LOS from the guard eye to the player's torso, same mask/exclusions as
## the sight ray (layer 1 world + player/guard bodies).
## Port-only: Godot segment-ray helper (eye to torso, SIGHT_MASK, profile-filtered); sight data
## UTATAISense_Sight, ray glue port-specific.
func _los_to_player(player: CharacterBody3D) -> bool:
	if player == null or not is_inside_tree() or get_world_3d() == null:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return false
	# B3-24: same SIGHT_MASK/exclusions, profile-filtered (SemiSolid walls
	# no longer block sight; everything else still does).
	return not SurfaceResolver.ray_blocked(
		space,
		global_position + Vector3.UP * 1.5,
		player.global_position + Vector3.UP * 1.0,
		[get_rid(), player.get_rid()],
		SIGHT_MASK,
	)


## `GuardDowned` (RE-I-12): look for downed guards inside the authored sight
## geometry and react. Heavy severity, so the first two witnesses (the same
## authored investigator cap as a heavy stimulus) walk to the body; everyone who
## sees it is at least raised to SUSPICIOUS. Throttled: eight guards do not scan
## eight bodies every physics frame.
## Steam: DT_ReactionEvents GuardDowned Heavy stimulus
## (extracted/json/AI/Data/DT_ReactionEvents.json); Godot 0.5 s scan glue.
func _scan_downed_guards(delta: float) -> void:
	if not is_inside_tree():
		return
	_body_scan_timer -= delta
	if _body_scan_timer > 0.0:
		return
	_body_scan_timer = BODY_SCAN_INTERVAL_S
	var seen: int = 0
	var row: Dictionary = sight_row()
	var eye: Vector3 = SightModel.eye_position(self, row)
	var fwd: Vector3 = -global_transform.basis.z
	var max_range: float = effective_vision_range(true)
	var world: World3D = get_world_3d()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state if world != null else null
	for node: Node in get_tree().get_nodes_in_group(GUARD_BODY_GROUP):
		var body: Node3D = node as Node3D
		if body == null or body == self or not is_instance_valid(body):
			continue
		var to_body: Vector3 = body.global_position - global_position
		if to_body.length() > max_range:
			continue
		var to_target: Vector3 = SightModel.target_point(body) - eye
		if not SightModel.frustum_admits(row, to_target, fwd, -1.0, sight_frustum_enabled):
			continue
		if space != null:
			# W10-A2: `eye` orients the frustum only (it sits behind the head by
			# the authored POV offset); the occlusion ray leaves the model head,
			# or a guard backed against a wall starts the ray inside it.
			# B3-24: profile-filtered (same mask/exclusions).
			if SurfaceResolver.ray_blocked(
				space,
				SightModel.head_position(self),
				SightModel.target_point(body),
				[get_rid(), body.get_rid()],
				SIGHT_MASK,
			):
				continue
		seen += 1
		_on_downed_guard_noticed(body)
	bodies_seen = seen


## One witness reaction to a downed colleague. Every witness of the same body
## shares one stimulus id, so the authored investigator cap applies once for the
## body rather than once per witness.
## Steam: UTATAIReactionCoordinatorSubsystem::RegisterAIForStimTarget (TAT.hpp:8078); Godot
## shared body-id glue.
func _on_downed_guard_noticed(body: Node3D) -> void:
	if state == Alertness.KNOCKED_OUT or state == Alertness.COMBAT:
		return
	var event_id: int = _downed_body_event_id(body)
	var role: String = ReactionRoles.claim_hearing(
		event_id,
		"vision.guard_downed",
		"Heavy",
		get_instance_id(),
		Time.get_ticks_msec(),
	)
	if role == ReactionRoles.ROLE_INVESTIGATOR:
		investigate_pos = body.global_position
		detection = maxf(detection, DETECTION_ALERTED_AT)
		_enter_alerted()
		last_investigation_kind = HearingData.BEHAVIOUR_LONG
		investigation_search_seconds = 8.0
	else:
		# Standby witnesses still register the body: suspicion, no walk.
		detection = maxf(detection, DETECTION_SUSPICIOUS_AT)
		if state == Alertness.NEUTRAL:
			_set_state(Alertness.SUSPICIOUS)
			state_timer = 5.0


## One frame of authored waypoint handling. Returns true while the guard must
## stand still (dwelling at the current point); false when it may walk on.
## Waits come from APatrolPath FPatrolPoint.WaitSeconds; the yaw is applied only
## for points whose HasFacing was authored. Authored positions keep their y, so
## the guard never floats: _move_ai is planar and gravity/floor contact own y.
## Steam: ST_Patrol WaitSeconds dwell (extracted/json/AI/StateTrees/SubTrees/ST_Patrol.json);
## Godot service-frame glue.
func _patrol_service_waypoint(delta: float) -> bool:
	if patrol_points.is_empty():
		return false
	if _patrol_wait_left > 0.0:
		_patrol_wait_left = maxf(0.0, _patrol_wait_left - delta)
		_apply_patrol_yaw(delta, wp_index)
		if _patrol_wait_left <= 0.0:
			_advance_patrol_index()
		return true
	var to_wp: Vector3 = patrol_points[wp_index] - global_position
	to_wp.y = 0.0
	if to_wp.length() < 1.0:
		var wait_s: float = _patrol_wait_for(wp_index)
		_apply_patrol_yaw(delta, wp_index)
		if wait_s > 0.0:
			_patrol_wait_left = wait_s
			return true
		_advance_patrol_index()
	return false


## Authored dwell still owed at the current waypoint. Read-only accessor for the
## StateTree shadow binding (W9-P4 S1): `_patrol_wait_left` stays private.
## Port-only: Godot read-only dwell accessor for the StateTree shadow binding; no shipped
## counterpart.
func patrol_wait_remaining() -> float:
	return maxf(0.0, _patrol_wait_left)


## Authored WaitSeconds for a waypoint (0.0 when the index has no record).
## WaitDeviation is the authored Delay-task RandomDeviation, not an additive
## bonus: ST_Patrol binds WaitSeconds -> Duration and WaitDeviation ->
## RandomDeviation (ST_Patrol.json), and the UE task waits Duration +/-
## RandomDeviation (uniform, clamped at 0: Duration 5 + dev 1 reads as "four
## to six seconds"). Each arrival rolls uniform [max(0, base - dev),
## base + dev] on the guard's own stream. A zero deviation stays exactly the
## authored base (the common case: 649/673 authored points carry zero).
## Steam: ST_Patrol WaitSeconds->Duration, WaitDeviation->RandomDeviation
## (extracted/json/AI/StateTrees/SubTrees/ST_Patrol.json)
func _patrol_wait_for(index: int) -> float:
	if index < 0 or index >= patrol_waits.size():
		return 0.0
	var base: float = maxf(0.0, patrol_waits[index])
	var deviation: float = 0.0
	if index >= 0 and index < patrol_wait_deviations.size():
		deviation = maxf(0.0, patrol_wait_deviations[index])
	if deviation <= 0.0:
		return base
	return _wait_rng.randf_range(maxf(0.0, base - deviation), base + deviation)


## Authored facing yaw for a waypoint, in Godot radians. UE yaw 0 faces +X and
## positive yaw turns toward +Y (Godot +Z); Godot rotation.y 0 faces -Z, so
## rot.y = -(yaw + 90 deg). Applied only when HasFacing was authored.
## Steam: UTATAITask_RotateToFace::RotateToFaceDirection (TAT.hpp:8199); Godot UE-yaw
## conversion glue.
func _apply_patrol_yaw(delta: float, index: int) -> void:
	if index < 0 or index >= patrol_yaws.size() or index >= patrol_facing.size():
		return
	if not patrol_facing[index]:
		return
	var target_yaw: float = deg_to_rad(-(patrol_yaws[index] + 90.0))
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 4.0, 0.0, 1.0))


## Advance to the next waypoint: wrap for Loop, reverse at both ends for
## PingPong (APatrolPath.LoopType). No-op for a single-point path.
## Steam: APatrolPath LoopType Loop/PingPong via ST_Patrol
## (extracted/json/AI/StateTrees/SubTrees/ST_Patrol.json); Godot index glue.
func _advance_patrol_index() -> void:
	var count: int = patrol_points.size()
	if count <= 1:
		wp_index = 0
		return
	if patrol_loop_mode.to_lower().find("pingpong") >= 0:
		if wp_index + _patrol_dir >= count:
			_patrol_dir = -1
		elif wp_index + _patrol_dir < 0:
			_patrol_dir = 1
		wp_index = clampi(wp_index + _patrol_dir, 0, count - 1)
	else:
		wp_index = (wp_index + 1) % count


## Wave-2 Lane B smoke helper: true when the segment crosses an active smoke volume. Prefers the
## spawned level_ctrl; falls back to the mission group when level_ctrl == null (probes / external
## spawners); fail-open with no mission.
## Port-only: Godot smoke-volume segment query delegating to level_ctrl/mission; no shipped UE
## smoke-gate helper.
func _smoke_blocks(a: Vector3, b: Vector3) -> bool:
	if level_ctrl != null and level_ctrl.has_method("is_blocked_by_smoke"):
		return bool(level_ctrl.call("is_blocked_by_smoke", a, b))
	if is_inside_tree():
		var mission: Node = get_tree().get_first_node_in_group("mission")
		if mission != null and mission.has_method("is_blocked_by_smoke"):
			return bool(mission.call("is_blocked_by_smoke", a, b))
	return false


## Wave-2 Lane B: astral invisibility is a STILL_UNVERIFIED (no BP/GE/StateTree astral-perception
## source in the dumps; only GC_Ability_AstralProjection cue VFX reference Astral). Symmetric gate
## kept on both AI listeners.
## Steam: UTATAISense_Sight sight cone/LOS (TAT.hpp:8132); Godot cone/LOS/light/disguise
## decomposition, astral STILL_UNVERIFIED.
func _can_see_player(player: CharacterBody3D) -> bool:
	if player == null:
		return false
	# (W2: astral gate inert -- form deleted; kept for save-compat.)
	if _bool_property(player, "astral_active"):
		return false
	var dist_to_player: float = global_position.distance_to(player.global_position)
	if _bool_property(player, "disguise_active"):
		# Chameleon disguise edge cases: alerted/searching guards and tattered
		# disguises no longer pass inspection at range; close range is always risky.
		var guard_alerted: bool = state == Alertness.ALERTED or state == Alertness.COMBAT or state == Alertness.SEARCH
		var integrity: float = float(player.get("disguise_integrity"))
		# P1 hard-gate: calm + healthy disguise was invisible at 4 m in full
		# light while the viewcone drain still ran (two systems disagreeing).
		# The gate now needs distance (> 9 m) or darkness (sampled < 0.35);
		# near + lit still inspects (UE DT_DisguiseV3 proximity/viewcone rows
		# keep draining through _update_disguise_viewcone).
		if not guard_alerted and integrity >= 35.0 and dist_to_player > 3.5:
			if dist_to_player > 9.0 or GameState.player_light_visibility < 0.35:
				return false
	# Retention: once sensed, the guard holds the target out to lose_sight_range.
	# P1 retention snap + light drop: any 1-point blip held the unscaled 30 m
	# lose_sight_range and dropped the light gate acquisition obeys. Retention
	# now needs a real lead (>= SUSPICIOUS threshold or a non-neutral state)
	# and the authored light multiplier gates both branches (UE
	# _LightIntensityToRangeMultiplierCurve).
	var sensed: bool = detection >= DETECTION_SUSPICIOUS_AT or state != Alertness.NEUTRAL
	var effective_range: float = effective_vision_range(sensed)
	effective_range *= LightProbeScript.light_intensity_range_multiplier(_player_light_value(player))
	var to_player: Vector3 = player.global_position - global_position
	var dist: float = to_player.length()
	if dist > effective_range:
		return false
	# W8 authored sight geometry (RE-I-02). Before this the cone was bypassed
	# for *every* target inside 3.5 m -- 3.5x the authored MinimumSightRadius
	# (100 cm) -- so a guard saw a player anywhere in the 2.4 m blackjack reach
	# and the 0.45 s takedown hold lost the race against the detection ramp.
	# The frustum now applies the authored horizontal half-angle, the vertical
	# band (FrustumPitch -22 deg + FrustumAspectRatio 2.0 => -44.7..+0.7 deg of
	# elevation) and the authored near plane, with the authored minimum radius
	# as the only cone-free zone. The POV backward offset orients the frustum;
	# the occlusion ray still leaves the model head (a POV pushed 1.2 m behind a
	# guard backed against a wall would start inside geometry and blind it).
	var row: Dictionary = sight_row()
	var eye: Vector3 = SightModel.eye_position(self, row)
	var to_target: Vector3 = SightModel.target_point(player) - eye
	var fwd: Vector3 = -global_transform.basis.z
	# `sight_frustum_enabled` is the per-instance diagnostic: it drops only the
	# vertical band (the authored pitch), never the horizontal cone or the
	# minimum radius.
	if not SightModel.frustum_admits(row, to_target, fwd, -1.0, sight_frustum_enabled):
		return false
	# Smoke bomb LOS check with mission-group failover (probes / external spawners build guards
	# directly with level_ctrl == null; same lookup the turret/civilian gates use).
	if _smoke_blocks(global_position + Vector3.UP * 1.5, player.global_position + Vector3.UP * 1.0):
		return false
	# P1 body-transparent sight: the world-only mask let a line of guards
	# screen the player (UE sight is body-blocked). World + player + guard
	# layers. Both the guard and the player are excluded by RID: the eye ray
	# starts inside the guard capsule, and its endpoint (player + 1.0 m) sits
	# inside the player capsule on layer 2, so without the player RID every ray
	# self-occludes on the target and no guard can ever see the player.
	# W8 (RE-I-09): civilian layer 8 is NOT in the mask. A civilian standing in
	# a corridor used to make a guard blind to the player, but the shipped AI
	# treats civilians as detectable actors, not cover.
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	# B3-24: profile-filtered (same SIGHT_MASK/exclusions; layer-32
	# HidingSpot hedges still block, SemiSolid geometry no longer does).
	return not SurfaceResolver.ray_blocked(
		space,
		global_position + Vector3.UP * 1.5,
		player.global_position + Vector3.UP * 1.0,
		[get_rid(), player.get_rid()],
		SIGHT_MASK,
	)


## Steam: UTATAISense_Hearing::ReportNoiseEvent (TAT.hpp:8129); Godot legacy 4-arg entry glue.
func _on_noise_emitted(origin: Vector3, loudness: float, source: Node, tag: String) -> void:
	# Backwards-compatible 4-argument entry (external callers/tests). The bus is
	# the normal path and hands the richer record below.
	_hear(NoiseBus.build_record(origin, loudness, source, tag, ""))


## W6G hearing. The emitted record already carries the resolved authored stim
## (HearingData), so this function never guesses a range:
##   authored:  radius = min(stim.MaxRange x surface multiplier,
##                          HearingRange x weather x perception modifiers)
##   legacy:    radius = min(emitter loudness, HearingRange) x weather/perception
##             (tags with no honest authored row: guard_alert, smoke, ...)
## Hearing raises ALERTNESS only. It never writes the 0..100 detection meter
## any more (the meter is the sight ramp's; hearing used to seed 25/60 and leak
## stale suspicion into the next sight acquisition). guard_alert keeps its
## authored shout behaviour: it enters ALERTED and, when a real alerted guard is
## the caller, marks the intruder spotted.
## Steam: UTATAISense_Hearing::ReportNoiseEvent (TAT.hpp:8129); Godot bus-record forwarder
## glue.
func _on_noise_record(record: Dictionary) -> void:
	_hear(record)


## Steam: UTATAISense_Hearing::ReportNoiseEventWithLoudness (TAT.hpp:8128); Godot
## alertness-only resolution glue.
func _hear(record: Dictionary) -> void:
	if record.is_empty():
		return
	var source: Node = record.get("source") as Node
	if state == Alertness.KNOCKED_OUT or source == self:
		return
	# (W2: astral gate inert -- form deleted.)
	# makes no noise.
	if source != null and source.is_in_group("player") and _bool_property(source, "astral_active"):
		return
	var origin: Vector3 = record.get("origin", global_position)
	var tag: String = str(record.get("tag", ""))
	var dist_m: float = global_position.distance_to(origin)
	# W7H: the listener-side weather scope (indoor/outdoor) can change as the
	# guard walks, so refresh it before the multiplier is read.
	_update_weather_scope()
	var sense_mult: float = hearing_sense_multiplier()
	var stim: Dictionary = record.get("stim", {}) as Dictionary
	# C2-06-1/2 (#49) + C3-2: an empty-stim record for an emitter tag with an
	# authored DT row (break -> BreakObject.Default Heavy 25 m, gramophone ->
	# Device.Phonograph Light 20 m) resolves HERE, through the central
	# HearingData.PORT_TAG_TO_STIM (single owner; the former guard-local
	# AUTHORED_EMITTER_TAGS duplicate is deleted) and the same
	# heard-by/bitmask/range path below. The legacy-loudness gate must not
	# swallow authored tags; unknown tags still fail closed (F06-38).
	if stim.is_empty():
		var authored_tag: String = HearingData.resolve_port_tag(tag)
		if authored_tag != "":
			stim = HearingData.stim(authored_tag)
	var radius_m: float = 0.0
	var kind: String = HearingData.BEHAVIOUR_SHORT
	var stim_tag: String = ""
	if not stim.is_empty():
		if not HearingData.heard_by(stim, HearingData.FACTION_HOSTILES):
			return
		if not HearingData.accepts_query(stim, hearing_query_mask):
			return
		var surface_mult: float = float(record.get("surface_multiplier", 1.0))
		var sense_range: float = maxf(hearing_range, 0.0) * sense_mult
		radius_m = minf(float(stim.get("max_range_m", 0.0)) * surface_mult, sense_range)
		kind = str(stim.get("behaviour", HearingData.BEHAVIOUR_SHORT))
		stim_tag = str(stim.get("tag", ""))
	else:
		# F06-38: the legacy loudness path serves ONLY HearingData.LEGACY_TAGS.
		# An unmapped tag (no authored stim, not a declared legacy tag) fails
		# closed, mirroring civilian_npc's empty-stim return -- unknown is not
		# legacy, and heard_by/bitmask may not be bypassed by omitting a stim.
		if not HearingData.LEGACY_TAGS.has(tag.strip_edges().to_lower()):
			return
		# Legacy tag. Preserves the existing contract: emitter loudness capped
		# by the authored sense range.
		var loudness: float = float(record.get("loudness_m", 0.0))
		if loudness > hearing_range:
			push_warning(
				"[guard_ai] noise '",
				tag,
				"' loudness ",
				loudness,
				" m exceeds HearingRange ",
				hearing_range,
				" m; clamped (UE TATAISenseConfig_Hearing)",
			)
		radius_m = HearingData.unknown_fallback_range(loudness, hearing_range) * sense_mult
	if dist_m > radius_m:
		return
	# W8 binary acoustic occlusion (RE-I-05): all 54 authored rows declare
	# PropogateThroughOpenPortals, so a segment that crosses world geometry is
	# heard only when the crossing lies inside an authored AkAcousticPortal box
	# with no closed swinging door in it. Fail-open when the space is unusable.
	var space: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space = get_world_3d().direct_space_state
	if not HearingOcclusion.clear(
		space,
		HearingOcclusion.listener_eye(self),
		HearingOcclusion.source_point(origin),
		[get_rid()],
	):
		heard_blocked_by_wall += 1
		return
	last_heard_tag = tag
	last_heard_stim_tag = stim_tag
	last_heard_distance_m = dist_m
	last_heard_radius_m = radius_m
	last_investigation_kind = kind
	# Authored investigation target: exact stim location inside the outer
	# investigation range, otherwise the midpoint of the authored inner..outer
	# band on the guard's side (see HearingData.investigation_point).
	investigate_pos = HearingData.investigation_point(
		stim,
		origin,
		global_position,
	) if not stim.is_empty() else origin
	investigation_search_seconds = 8.0 if kind == HearingData.BEHAVIOUR_LONG else 4.0
	# Phase 3B.1: the one live `StateTreeEvent.*` emitter. PORT INFERENCE, not
	# authored data: the cook serialises only the tag name, and nothing in the
	# payload says a heard record is a `StimChange`. The inference is that a
	# record which passed the authored heard-by/query/range/occlusion filters is
	# a stimulus change for this listener, so the tag goes into the live
	# interpreter here -- before the guard_alert early return and before the
	# reaction-role cap (the stim changed even if the guard takes Standby). The
	# payload dictionary is trace metadata copied from the record; no bound
	# parameter is invented.
	if _st_shadow != null:
		_st_shadow.push_event(StateTreeEvents.STIM_CHANGE, {
			"heard_tag": tag,
			"stim_tag": stim_tag,
		})
	# #442: the distraction bottle is an authored tool
	# (BP_Tool_Throwable_Distraction_Base) and its impact record carries the
	# "bottle" tag, so an accepted bottle record is exactly what the 3
	# DistractionEvent gates listen for. Emitted on the same accepted-hearing
	# path, after the authored range/occlusion filters.
	if tag == "bottle":
		_st_push(StateTreeEvents.DISTRACTION_EVENT, {
			"heard_tag": tag,
			"distance_m": dist_m,
			"position": investigate_pos,
		})
	# guard_alert is the authored shout path (the only stim-shaped legacy tag):
	# ST_InvestigateStims_Guard "React To Guard Calling For Help" raises
	# alertness and investigates. 06-11/06-25: a shout goes through the SAME
	# DT registration as every other hearing stim (HeavyStim cap 2 / grace
	# 0.5 s) — the state tree has no bypass row, so uncapped ALERTED entry on
	# every shout was a cap bypass. Only a granted Investigator enters
	# ALERTED (and only then may the shout mark the intruder spotted); other
	# listeners hold post with the investigation memory already recorded.
	# 06-26: the entry passes the shout's event_id, so the recipient never
	# re-emits the shout onward into a 14 m hop cascade.
	if tag == "guard_alert":
		# A shout is a long investigation even on the legacy loudness path (the
		# state tree routes "React To Guard Calling For Help" through the same
		# investigate subtree with the extra nearby-location loop).
		last_investigation_kind = HearingData.BEHAVIOUR_LONG
		investigation_search_seconds = 8.0
		var shout_id: int = int(record.get("event_id", 0))
		if shout_id == 0:
			shout_id = NoiseBus.next_event_id()
		ReactionRoles.prune(Time.get_ticks_msec())
		var shout_role: String = ReactionRoles.claim_hearing(
			shout_id,
			"guard_alert",
			"Heavy",
			get_instance_id(),
			Time.get_ticks_msec(),
		)
		if shout_role != ReactionRoles.ROLE_INVESTIGATOR:
			heard_as_standby += 1
			return
		if state != Alertness.ALERTED and state != Alertness.COMBAT:
			_enter_alerted(shout_id)
		if hearing_marks_spotted(source):
			GameState.ever_spotted = true
		return
	# W8 reaction-role cap (RE-I-12, DT_ReactionEvents): only two listeners
	# investigate one stimulus (HeavyStim row, 0.5 s registration grace; the four
	# light rows cap at two with no grace; Phonograph caps at zero). Everyone
	# else takes the authored default role -- Standby -- which means "heard it,
	# hold post": the guard keeps the memory of the sound but does not walk.
	# Before this, one footstep pulled every guard in radius to the same spot.
	var event_id: int = int(record.get("event_id", 0))
	if event_id == 0:
		# 06-10: NoiseBus is the single id owner; ReactionRoles' own counter
		# minted ids that could collide with live NoiseBus event_ids.
		event_id = NoiseBus.next_event_id()
	ReactionRoles.prune(Time.get_ticks_msec())
	var severity: String = str(stim.get("severity", "")) if not stim.is_empty() else "Light"
	var role: String = ReactionRoles.claim_hearing(
		event_id,
		stim_tag if stim_tag != "" else tag,
		severity,
		get_instance_id(),
		Time.get_ticks_msec(),
	)
	if role != ReactionRoles.ROLE_INVESTIGATOR:
		heard_as_standby += 1
		return
	# A5-19: accepted-hearing bark. Severity follows the authored stim row
	# (Heavy -> searching row, else the quiet row); the director owns
	# cooldowns and refuses triples this speaker never recorded.
	if AudioManager != null and AudioManager.has_method("play_vo_guard_beat"):
		AudioManager.play_vo_guard_beat(
			"noise_heard_loud" if severity == "Heavy" else "noise_heard_quiet",
			vo_speaker(),
			global_position,
		)
	# Every other stimulus raises alertness through the existing transition and
	# leaves the meter to the sight ramp. Promotion only from NEUTRAL, so hearing
	# can never de-escalate an alerted guard.
	# W7H: a repeated noise while SEARCH is already running refreshes the
	# authored fan-out window (4 s short / 8 s long) instead of letting the
	# search expire mid-investigation; the detection meter is still untouched.
	if state == Alertness.SEARCH:
		state_timer = maxf(state_timer, investigation_search_seconds)
		if _search_goal_timer <= 0.0:
			_search_goal_timer = 2.5
	if state == Alertness.NEUTRAL:
		_set_state(Alertness.SUSPICIOUS)
		state_timer = 5.0


## A guard shout marks the intruder spotted only when a real guard that is
## already alerted/combat is the caller (the sight path sets ever_spotted there
## anyway). Alarm eyes and revive calls share the guard_alert tag but are not
## "the thief was spotted" evidence.
## Port-only: Godot shout-provenance predicate (real ALERTED/COMBAT guard caller only); no
## shipped UE predicate.
static func hearing_marks_spotted(source: Node) -> bool:
	if source == null or not source.is_in_group("guards"):
		return false
	var source_state: Variant = source.get("state")
	if source_state == null:
		return false
	return int(source_state) == Alertness.ALERTED or int(source_state) == Alertness.COMBAT


## Steam: ATATCharacterAIBase unconscious effects (TAT.hpp:4677); Godot HP/alert-raise glue
## follows.
func take_knockout(dmg: float) -> void:
	health -= dmg
	_regen_blackout = 4.0 # P1: chip damage must stick; regen resumes 4 s after the last hit.
	# W8 `React to Damage` (RE-I-08): the port lowered HP with no alertness
	# change, so a guard that survived a hit kept patrolling. The authored
	# transition raises alertness on damage; a lethal hit falls through to the KO
	# below and never writes it. A *non-lethal* hit is also the authored
	# Combat.Hit hearing stimulus (10 m Heavy Long) -- a blackjack one-shot is
	# the Takedown row instead, which is why this is gated on surviving.
	if health > 0.0 and state != Alertness.KNOCKED_OUT:
		# Phase 3B.3: a surviving hit is the owning system for the authored
		# ExertionCombat/TakingDamage bark (30 Enforcer1 recordings). Played
		# BEFORE the ALERTED transition so the yelp wins the director's 2 s
		# priority window and the sight line stays for an actual sighting; the
		# lethal path stays silent here and the KO bark owns it.
		_play_exertion_vo("taking_damage")
		# A5-19: the React row (14 Enforcer1 recordings) is the softer pain
		# reaction; the director's cooldown keeps the two from stacking.
		_play_exertion_vo("exertion_react")
		investigate_pos = global_position
		detection = maxf(detection, DETECTION_ALERTED_AT)
		if state != Alertness.ALERTED and state != Alertness.COMBAT:
			_enter_alerted()
		NoiseBus.emit_noise(global_position, 10.0, self, "combat_hit")
	if health <= 0.0:
		knock_out()


## Port-only: Godot generic damage entry delegating to take_knockout; no shipped UE
## apply_damage on the guard pawn.
func apply_damage(dmg: float) -> void:
	take_knockout(dmg)


## KO durations (CT_AIStats.GuardKnockoutDuration keys 1/2/3 -> 300/180/90 s; difficulty 1/2/3
## NOVICE/THIEF/MASTER_THIEF): knock_out reads the live curve, 180.0 fallback is the Thief row.
## Steam: CT_AIStats GuardKnockoutDuration 300/180/90 s
## (extracted/json/Gameplay/Tuning/CT_AIStats.json); Godot KO transition glue.
func knock_out(duration_override: float = -1.0) -> void:
	if state == Alertness.KNOCKED_OUT:
		return
	# UE-AUDIO takedown_impact pin (Play_Ability_TakeDown_BodyFall): the body
	# fall lands on the KO transition itself, before any montage branch.
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "takedown_impact", global_position)
	_release_combat_role()
	_set_state(Alertness.KNOCKED_OUT)
	# W8 `GuardDowned` (RE-I-12): a downed guard is a Heavy *visual* stimulus
	# (DT_StimProperties), so the body joins the group other guards scan.
	add_to_group(GUARD_BODY_GROUP)
	if duration_override > 0.0:
		ko_timer = duration_override
	else:
		ko_timer = GameData.eval_curve(
			"CT_AIStats",
			"GuardKnockoutDuration",
			GameState.difficulty_curve_x(),
			180.0,
		)
	alert_indicator.text = "ZZZ"
	# #361 (KF052/KF053): KO early-returns _physics_process before
	# _update_indicator, so clear the frozen combat presentation here:
	# white tint, hidden AlertFill (state is already KNOCKED_OUT), eyes off.
	alert_indicator.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_update_alert_fill()
	_update_alert_fan()
	for eye_var: Variant in _eye_glow_nodes:
		var eye_node: Node3D = eye_var as Node3D
		if eye_node != null and is_instance_valid(eye_node):
			eye_node.visible = false
	if lantern_light != null and is_instance_valid(lantern_light):
		lantern_light.visible = false
	_update_hip_light()
	_slip_anim = false
	_takedown_vic_anim = false
	_attack_anim_lock = 0.0
	_attack_clock = null # a cancelled swing must not land after the state changed
	_combat_combo.reset()
	_attack_combo_tag = ""
	if visual_root == null:
		return
	if _use_real_anims and _anim_can_play():
		# Explicit victim-montage call: take_knockout -> knock_out -> play_takedown_vic.
		# play_takedown_vic warns loudly when the role did not retarget.
		play_takedown_vic()
		if _takedown_vic_anim:
			return
		push_warning("[guard_ai] knock_out victim montage unavailable, falling back to knockdown loop (UE clip TAT/Content/Art/Animation/Base/Anim/Synced/AN_StealthTakedown_GuardEnforcer__Vic_Montage)")
		var ko_key := String(_anim_lib.clip_for_role("knockdown"))
		if ko_key != "" and anim_player.has_animation(ko_key):
			anim_player.play(ko_key, 0.25)
			return
		push_warning("[guard_ai] knock_out knockdown role missing too; procedural tween owns KO")
	if _ko_tween != null and _ko_tween.is_valid():
		_ko_tween.kill()
	_ko_tween = create_tween()
	_ko_tween.set_parallel(true)
	_ko_tween.tween_property(
		visual_root,
		"rotation_degrees:x",
		90.0,
		0.28,
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_ko_tween.tween_property(
		visual_root,
		"position:y",
		0.25,
		0.28,
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Port-only: Godot KO timer-force wrapper into _recover_from_ko; no shipped wake_up_from_ko
## helper.
func wake_up_from_ko() -> void:
	if state != Alertness.KNOCKED_OUT:
		return
	ko_timer = 0.0
	_recover_from_ko()


## Steam: GA_Drowsy_Asleep GE_State_Drowsy_Asleep_Cooldown
## (extracted/json/AI/Escalation/Drowsy/GA_Drowsy_Asleep.json); Godot recovery glue.
func _recover_from_ko() -> void:
	# T02-05: Sleep ability ends here, so its cooldown GE starts (15 s).
	## Steam: GA_Drowsy_Asleep_C CooldownGameplayEffectClass GE_State_Drowsy_Asleep_Cooldown
	## (extracted/json/AI/Escalation/Drowsy/GA_Drowsy_Asleep.json CDO)
	_drowsy.start_cooldown()
	health = _guard_max_hp()
	alert_indicator.text = ""
	# #361 wake counterpart: the KO cleanup hid the EyeGlow spheres.
	for eye_var: Variant in _eye_glow_nodes:
		var eye_node: Node3D = eye_var as Node3D
		if eye_node != null and is_instance_valid(eye_node):
			eye_node.visible = true
	# C2-06-3: freed per-body stimulus — witness claims on this body must not
	# outlive the recovery (retained by prune until release_body_event).
	ReactionRoles.release_body_event(_downed_body_event_id(self))
	remove_from_group(GUARD_BODY_GROUP)
	if lantern_light != null and is_instance_valid(lantern_light):
		lantern_light.visible = true
	# P1 KO wake searches own feet + keeps pre-KO 100: clamp the meter to the
	# revive ceiling (40, like the ally-revive path) and keep the last
	# stimulus instead of overwriting investigate_pos with the fall spot
	# (UE path: none authored for wake position/meter; Godot-side parity with
	# wake_up_from_ko, fail-loud if the meter table is unreadable).
	detection = minf(detection, 40.0)
	if investigate_pos == Vector3.ZERO:
		investigate_pos = global_position
	_set_state(Alertness.SEARCH)
	state_timer = 6.0
	_update_hip_light()
	if visual_root == null:
		return
	if _use_real_anims and _anim_can_play():
		# The real search clip owns the next frames; no tip-over tween.
		_slip_anim = false
		_takedown_vic_anim = false
		_play_guard_clip("search", true)
		return
	if _ko_tween != null and _ko_tween.is_valid():
		_ko_tween.kill()
	_ko_tween = create_tween()
	_ko_tween.set_parallel(true)
	_ko_tween.tween_property(
		visual_root,
		"rotation_degrees:x",
		0.0,
		0.4,
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_ko_tween.tween_property(
		visual_root,
		"position:y",
		0.0,
		0.4,
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Steam: GA_SyncedAbility_Revive_Guard InteractHoldDuration 5.0 s
## (extracted/json/Gameplay/Combat/SyncedAbilities/Player/GA_SyncedAbility_Revive_Guard.json);
## Godot scan glue.
func _update_ally_wakeup(delta: float) -> void:
	# P1 ally-revive: the old scan acted on the first KO in group order (a
	# distant KO blocked an adjacent one) and stranded progress when the
	# reviver escalated (early return skipped the reset). Scan nearest-first;
	# _set_state clears the strand on escalation. ALERTED may revive (COMBAT
	# may not: it is fighting for its life; UE GA_SyncedAbility_Revive
	# InteractHoldDuration 5.0 s still gates the hold).
	if (state != Alertness.NEUTRAL
			and state != Alertness.SUSPICIOUS
			and state != Alertness.SEARCH
			and state != Alertness.ALERTED):
		_revive_target = null
		_revive_progress = 0.0
		return
	_ally_scan_timer -= delta
	if _ally_scan_timer > 0.0:
		return
	_ally_scan_timer = 0.4
	var best_ko: Node = null
	var best_d: float = 6.0
	for g in get_tree().get_nodes_in_group("guards"):
		if g == self or not (g is Node3D):
			continue
		var d: float = global_position.distance_to((g as Node3D).global_position)
		if d > best_d:
			continue
		var state_var: Variant = g.get("state")
		if state_var == null or int(state_var) != Alertness.KNOCKED_OUT:
			continue
		best_ko = g
		best_d = d
	var revived: bool = false
	if best_ko != null:
		var other_pos: Vector3 = (best_ko as Node3D).global_position
		investigate_pos = other_pos
		if best_d <= 1.8:
			# Reviving an ally takes a sustained hold over them (real
			# GA_SyncedAbility_Revive InteractHoldDuration 5.0 s).
			if _revive_target != best_ko:
				_revive_target = best_ko
				_revive_progress = 0.0
			_revive_progress += 0.4
			if _revive_progress >= revive_hold_s():
				_revive_target = null
				_revive_progress = 0.0
				best_ko.set("ko_timer", 0.0)
				if best_ko.has_method("wake_up_from_ko"):
					best_ko.call("wake_up_from_ko")
				_set_state(Alertness.SEARCH)
				state_timer = 6.0
				detection = maxf(detection, 40.0)
				NoiseBus.emit_noise(global_position, 10.0, self, "guard_alert")
				revived = true
		elif state == Alertness.NEUTRAL:
			_set_state(Alertness.SUSPICIOUS)
			state_timer = 5.0
	if not revived and _revive_target != null:
		var still_close: bool = false
		if is_instance_valid(_revive_target) and _revive_target is Node3D:
			still_close = global_position.distance_to((_revive_target as Node3D).global_position) <= 2.0
		if not still_close or _revive_target != best_ko:
			_revive_target = null
			_revive_progress = 0.0


## Port-only: Godot procedural fallback bob/pan when real clips unavailable; no shipped UE
## procedural animator.
func _update_procedural_anim(delta: float) -> void:
	if visual_root == null:
		return
	if state == Alertness.KNOCKED_OUT:
		return
	if state == Alertness.SEARCH:
		search_scan_phase += delta * 1.6
		var pan: float = sin(search_scan_phase) * 35.0
		var rot: Vector3 = visual_root.rotation_degrees
		rot.y = pan
		visual_root.rotation_degrees = rot
		var planar: float = Vector2(velocity.x, velocity.z).length()
		if planar > 0.5:
			walk_phase += delta * planar * 2.2
			var pos: Vector3 = visual_root.position
			pos.y = abs(sin(walk_phase)) * 0.05
			visual_root.position = pos
		return
	if (state == Alertness.NEUTRAL
			or state == Alertness.SUSPICIOUS
			or state == Alertness.ALERTED
			or state == Alertness.COMBAT):
		var speed: float = Vector2(velocity.x, velocity.z).length()
		if speed > 0.5:
			walk_phase += delta * speed * 2.2
			var bob: float = abs(sin(walk_phase)) * 0.05
			var sway: float = sin(walk_phase) * 3.0
			var p: Vector3 = visual_root.position
			p.y = bob
			visual_root.position = p
			var r: Vector3 = visual_root.rotation_degrees
			r.y = sway
			r.x = 0.0
			visual_root.rotation_degrees = r
		else:
			var p0: Vector3 = visual_root.position
			p0.y = lerpf(p0.y, 0.0, minf(1.0, delta * 8.0))
			visual_root.position = p0
			if state != Alertness.SEARCH:
				var r0: Vector3 = visual_root.rotation_degrees
				r0.y = lerpf(r0.y, 0.0, minf(1.0, delta * 6.0))
				visual_root.rotation_degrees = r0


## Port-only: Godot XrayOverlay guard-silhouette toggle (MI_XrayGuard category red); no shipped
## UE highlight setter.
func set_highlighted(on: bool) -> void:
	# C2: authored MI_XrayGuard silhouette (through walls, category red).
	if visual_root == null:
		return
	XrayOverlay.set_xray_highlight(visual_root, on, "guard")


## Port-only: Godot xray interface shim delegating to set_highlighted; no shipped counterpart.
func set_xray_highlight(on: bool, _category: String = "") -> void:
	set_highlighted(on)


## Port-only: Godot recursive MeshInstance3D material_overlay walk; no shipped counterpart.
func _apply_highlight_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = mat
	for c in node.get_children():
		_apply_highlight_recursive(c, mat)


## Port-only: Godot Label3D alert glyphs (?/!/!!/ZZZ) + hip/fill/fan updates; no authored
## marker mesh in dumps (STILL_UNVERIFIED).
func _update_indicator() -> void:
	# H-M16-OPEN (carried): the alert markers stay ASCII Label3D glyphs
	# (?/!/!!/ZZZ) with the C1 suspicion fill + state colors. No authored
	# marker mesh exists in the dump, so there is no authored glyph to bind;
	# replacing Label3D would invent art. Carried until authored marker assets
	# are identified. Hip spotlight + baton VFX LANDED (C1, proof-of-fixed).
	# Lane C1 (#337): hip light follows KO; suspicion fill follows detection.
	_update_hip_light()
	_update_alert_fill()
	_update_alert_fan()
	match state:
		Alertness.NEUTRAL: alert_indicator.text = ""
		Alertness.SUSPICIOUS:
			alert_indicator.text = "?"
			alert_indicator.modulate = Color(1.0, 0.85, 0.2)
		Alertness.ALERTED:
			alert_indicator.text = "!"
			alert_indicator.modulate = Color(1.0, 0.45, 0.1)
		Alertness.COMBAT:
			alert_indicator.text = "!!"
			alert_indicator.modulate = Color(1.0, 0.15, 0.15)
		Alertness.SEARCH:
			alert_indicator.text = "?"
			alert_indicator.modulate = Color(1.0, 0.6, 0.1)
		Alertness.KNOCKED_OUT:
			alert_indicator.text = "ZZZ"


## Port-only: Godot instance state-name string match (duplicate of alertness_name for HUD); no
## shipped helper.
func _state_name() -> String:
	match state:
		Alertness.NEUTRAL:
			return "NEUTRAL"
		Alertness.SUSPICIOUS:
			return "SUSPICIOUS"
		Alertness.ALERTED:
			return "ALERTED"
		Alertness.COMBAT:
			return "COMBAT"
		Alertness.SEARCH:
			return "SEARCH"
		Alertness.KNOCKED_OUT:
			return "KNOCKED_OUT"
	return "NEUTRAL"


## Alert telemetry snapshot consumed by M3 HUD pips & offscreen threat arcs.
## Port-only: Godot M3 HUD telemetry snapshot (state/suspicion/hearing diagnostics); no shipped
## UE telemetry getter.
func get_alert_state() -> Dictionary:
	return {
		"state": _state_name(),
		"suspicion": clampf(detection / 100.0, 0.0, 1.0),
		"world_pos": global_position,
		"alerted": state == Alertness.ALERTED or state == Alertness.COMBAT,
		"combat": state == Alertness.COMBAT,
		# W6G diagnostic: what the hearing path last resolved (authored stim,
		# distance vs the final radius, short/long investigation).
		"hearing_multiplier": hearing_sense_multiplier(),
		"last_heard_stim": last_heard_stim_tag,
		"last_heard_tag": last_heard_tag,
		"last_heard_distance_m": last_heard_distance_m,
		"last_heard_radius_m": last_heard_radius_m,
		"investigation_kind": last_investigation_kind,
	}


## Port-only: Godot throttled alert_state_changed signal emitter (0.05 suspicion band); no
## shipped counterpart.
func _emit_alert_state_if_needed(force: bool) -> void:
	var norm: float = clampf(detection / 100.0, 0.0, 1.0)
	if not force and absf(norm - _last_emitted_suspicion) < 0.05:
		return
	_last_emitted_suspicion = norm
	alert_state_changed.emit(get_alert_state())


## Enables the warm handheld lantern on ClubLantern guards and registers its
## OmniLight3D with LightProbe so the guard illuminates the player for stealth.
## Port-only: Godot lantern enable flag + lazy _build_lantern trigger for ClubLantern guards;
## no shipped UE enable helper.
func enable_lantern() -> void:
	carries_lantern = true
	if visual_root != null and lantern_light == null:
		_build_lantern()


## Port-only: Godot handheld lantern mesh/light construction (SM_LanternGuardA/SK_Lantern
## GLBs); no shipped UE build helper.
func _build_lantern() -> void:
	if visual_root == null or lantern_root != null:
		return
	lantern_root = Node3D.new()
	lantern_root.name = "GuardLantern"
	lantern_root.position = Vector3(-0.36, 1.12, -0.38)
	visual_root.add_child(lantern_root)

	var glb_path: String = ""
	if ResourceLoader.exists(LANTERN_GLB_PRIMARY):
		glb_path = LANTERN_GLB_PRIMARY
	elif ResourceLoader.exists(LANTERN_GLB_FALLBACK):
		glb_path = LANTERN_GLB_FALLBACK
	if glb_path != "":
		var packed: PackedScene = ResourceLoader.load(glb_path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				inst.name = "LanternMesh"
				lantern_root.add_child(inst)

	lantern_light = OmniLight3D.new()
	lantern_light.name = "LanternLight"
	lantern_light.position = Vector3(0.0, 0.08, 0.0)
	lantern_light.light_color = Color(1.0, 0.72, 0.34)
	lantern_light.light_energy = 1.4
	lantern_light.omni_range = 8.5
	lantern_light.omni_attenuation = 1.35
	lantern_light.shadow_enabled = false
	lantern_root.add_child(lantern_light)
	_register_lantern_with_probe()


## Port-only: Godot LightProbe registration lookup via level_ctrl/mission group; no shipped
## counterpart.
func _register_lantern_with_probe() -> void:
	if lantern_light == null:
		return
	var lp: Node = null
	if level_ctrl != null:
		var lp_v: Variant = level_ctrl.get("light_probe")
		if lp_v is Node:
			lp = lp_v as Node
	if lp == null and is_inside_tree():
		var m: Node = get_tree().get_first_node_in_group("mission")
		if m != null:
			var lp_v2: Variant = m.get("light_probe")
			if lp_v2 is Node:
				lp = lp_v2 as Node
	if lp != null and lp.has_method("register_light"):
		lp.call("register_light", lantern_light)


## Lane C1 (#337, KF026): crimson emissive eye glow. Two small unshaded
## spheres ride the visual root at head height; the authored MI_Eye_Base_Brown
## slot rescue is preserved untouched (shared authored materials are never
## mutated — the glow is an additive mesh pair, a STILL_UNVERIFIED).
## Port-only: Godot additive crimson eye-glow sphere pair (STILL_UNVERIFIED; authored eye slots
## untouched).
func _build_eye_glow() -> void:
	if visual_root == null or not _eye_glow_nodes.is_empty():
		return
	var glow_mat := StandardMaterial3D.new()
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.albedo_color = GUARD_EYE_GLOW_COLOR
	glow_mat.emission_enabled = true
	glow_mat.emission = GUARD_EYE_GLOW_COLOR
	glow_mat.emission_energy_multiplier = GUARD_EYE_GLOW_ENERGY
	# Forward is -Z on the visual root (the GLB inst is yawed 180 deg).
	for side_x: float in [-0.12, 0.12]:
		var eye := MeshInstance3D.new()
		eye.name = "EyeGlow"
		var orb := SphereMesh.new()
		orb.radius = 0.035
		orb.height = 0.07
		orb.radial_segments = 8
		orb.rings = 4
		orb.material = glow_mat
		eye.mesh = orb
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual_root.add_child(eye)
		eye.position = Vector3(side_x, 1.98, -0.34)
		_eye_glow_nodes.append(eye)


## Lane C1 (#337, KF047/KF050): directional hip SpotLight3D (10 m, 32 deg,
## warm-white) + a subtle volumetric cone at hip height (y = 1.05 m).
## Disabled while KNOCKED_OUT (state 5).
## Port-only: Godot hip SpotLight3D + cone construction (10 m/32 deg, off while KO); no shipped
## UE hip-light builder.
func _build_hip_flashlight() -> void:
	if visual_root == null or _hip_light != null:
		return
	_hip_light = SpotLight3D.new()
	_hip_light.name = "HipFlashlight"
	_hip_light.light_color = GUARD_HIP_LIGHT_COLOR
	_hip_light.light_energy = 2.0
	_hip_light.spot_range = GUARD_HIP_LIGHT_RANGE
	_hip_light.spot_angle = GUARD_HIP_LIGHT_ANGLE
	_hip_light.shadow_enabled = false
	# SpotLight3D shines along -Z, which is the guard forward — no rotation.
	visual_root.add_child(_hip_light)
	_hip_light.position = Vector3(0.25, 1.05, -0.1)
	var cone_mat := StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone_mat.albedo_color = Color(1.0, 0.93, 0.78, 0.10)
	_hip_cone = MeshInstance3D.new()
	_hip_cone.name = "HipCone"
	var cone := CylinderMesh.new()
	# INF-H06: rotation.x = -PI/2 maps cylinder local +Y to -Z (guard forward),
	# so the wide base belongs on top_radius (range) and the narrow tip on
	# bottom_radius (emitter). The pre-fix values were inverted 180 degrees.
	cone.top_radius = 0.55
	cone.bottom_radius = 0.06
	cone.height = 3.0
	cone.radial_segments = 12
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = cone_mat
	_hip_cone.mesh = cone
	_hip_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_hip_cone)
	_hip_cone.position = Vector3(0.25, 1.0, -1.6)
	_hip_cone.rotation.x = -PI * 0.5


## Lane C1: hip light follows the KO state (off while KNOCKED_OUT).
## Port-only: Godot KO-driven hip light/cone visibility toggle; no shipped counterpart.
func _update_hip_light() -> void:
	var ko: bool = state == Alertness.KNOCKED_OUT
	if _hip_light != null and is_instance_valid(_hip_light):
		_hip_light.visible = not ko
	if _hip_cone != null and is_instance_valid(_hip_cone):
		_hip_cone.visible = not ko


## Lane C1 (#337, KF052): suspicion fill behind the billboarded alert icon.
## A billboarded quad above the head scales upward with suspicion
## (detection / 100, amber -> red); the Label3D text/visibility contract is
## preserved and the icon still flips to ! at alert via _update_indicator.
## Port-only: Godot billboard suspicion-fill quad behind alert icon; no shipped UE alert-fill
## builder.
func _build_alert_fill() -> void:
	if _alert_fill != null:
		return
	_alert_fill_mat = StandardMaterial3D.new()
	_alert_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_alert_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_alert_fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_fill_mat.albedo_color = Color(1.0, 0.85, 0.2, 0.55)
	_alert_fill = MeshInstance3D.new()
	_alert_fill.name = "AlertFill"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.45)
	quad.material = _alert_fill_mat
	_alert_fill.mesh = quad
	_alert_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_alert_fill)
	_alert_fill.position = Vector3(0.0, 2.95, 0.0)
	_alert_fill.visible = false


## Lane C1: suspicion fill follows the alert state every frame.
## Port-only: Godot suspicion-fill scale/color follow per frame; no shipped counterpart.
func _update_alert_fill() -> void:
	if _alert_fill == null or _alert_fill_mat == null:
		return
	var susp: float = clampf(detection / 100.0, 0.0, 1.0)
	var show: bool = state == Alertness.SUSPICIOUS or state == Alertness.SEARCH or state == Alertness.ALERTED or state == Alertness.COMBAT
	_alert_fill.visible = show
	if not show:
		return
	var h: float = maxf(susp, 0.03)
	_alert_fill.scale = Vector3(1.0, h, 1.0)
	_alert_fill.position = Vector3(0.0, 2.95 - 0.225 * (1.0 - h), 0.0)
	_alert_fill_mat.albedo_color = Color(1.0, lerpf(0.85, 0.15, susp), lerpf(0.2, 0.15, susp), 0.55)


## Wave2 Lane B: three-bar alert fan above the head (billboarded quads
## stacked bottom-to-top over the Label3D at y=2.56 and the AlertFill).
## STILL_UNVERIFIED mesh pair beside the retained Label3D glyphs: no authored
## marker mesh exists in the dump (see `_update_indicator`), so the fan is
## plain unshaded quads, one shared material tinted per alertness.
## Port-only: Godot three-bar alert fan quads (STILL_UNVERIFIED mesh pair beside Label3D; no
## authored marker mesh).
func _build_alert_fan() -> void:
	if visual_root == null or not _alert_fan_bars.is_empty():
		return
	_alert_fan_mat = StandardMaterial3D.new()
	_alert_fan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_alert_fan_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_alert_fan_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_alert_fan_mat.albedo_color = GUARD_ALERT_FAN_SUSPICIOUS_COLOR
	for i: int in range(3):
		var bar := MeshInstance3D.new()
		bar.name = "AlertFanBar%d" % i
		var quad := QuadMesh.new()
		quad.size = Vector2(0.34, 0.09)
		quad.material = _alert_fan_mat
		bar.mesh = quad
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual_root.add_child(bar)
		bar.position = Vector3(0.0, 3.28 + float(i) * 0.15, 0.0)
		bar.visible = false
		_alert_fan_bars.append(bar)


## Wave2 Lane B: fan follows the alertness every `_update_indicator` --
## NEUTRAL/KNOCKED_OUT hidden, SUSPICIOUS/SEARCH 1 bar, ALERTED 2 bars,
## COMBAT 3 bars (bottom prefix lit). `knock_out()` also calls this because
## the KO branch early-returns `_physics_process` before `_update_indicator`.
## Port-only: Godot alert-fan bar-count/tint follow (1/2/3 bars per alertness); no shipped
## counterpart.
func _update_alert_fan() -> void:
	if _alert_fan_bars.is_empty():
		_build_alert_fan()
	if _alert_fan_mat == null:
		return
	var lit: int = 0
	match state:
		Alertness.SUSPICIOUS:
			lit = 1
			_alert_fan_mat.albedo_color = GUARD_ALERT_FAN_SUSPICIOUS_COLOR
		Alertness.ALERTED:
			lit = 2
			_alert_fan_mat.albedo_color = GUARD_ALERT_FAN_ALERTED_COLOR
		Alertness.COMBAT:
			lit = 3
			_alert_fan_mat.albedo_color = GUARD_ALERT_FAN_COMBAT_COLOR
		Alertness.SEARCH:
			lit = 1
			_alert_fan_mat.albedo_color = GUARD_ALERT_FAN_SEARCH_COLOR
		_:
			lit = 0
	for i: int in range(_alert_fan_bars.size()):
		var bar := _alert_fan_bars[i] as MeshInstance3D
		if bar != null and is_instance_valid(bar):
			bar.visible = i < lit


## Lane C1 (#337, KF052): emissive cyan-blue baton glow, flashed on swing.
## Port-only: Godot emissive baton-glow mesh construction for swing flashes; no shipped UE
## baton-VFX builder.
func _build_baton_vfx() -> void:
	if visual_root == null or _baton_vfx != null:
		return
	var baton_mat := StandardMaterial3D.new()
	baton_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	baton_mat.albedo_color = GUARD_BATON_COLOR
	baton_mat.emission_enabled = true
	baton_mat.emission = GUARD_BATON_COLOR
	baton_mat.emission_energy_multiplier = 2.5
	_baton_vfx = MeshInstance3D.new()
	_baton_vfx.name = "BatonGlow"
	var streak := BoxMesh.new()
	streak.size = Vector3(0.07, 0.07, 0.55)
	streak.material = baton_mat
	_baton_vfx.mesh = streak
	_baton_vfx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_root.add_child(_baton_vfx)
	_baton_vfx.position = Vector3(0.45, 1.2, -0.2)
	_baton_vfx.visible = false


## Lane C1: show the baton glow for one swing beat (auto-hides in tree).
## Port-only: Godot timed baton-glow show/hide (0.25 s tree timer); no shipped counterpart.
func _flash_baton_vfx() -> void:
	if _baton_vfx == null or not is_instance_valid(_baton_vfx):
		return
	_baton_vfx.visible = true
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	tree.create_timer(0.25).timeout.connect(_hide_baton_vfx)


## Port-only: Godot baton-glow hide callback for the flash timer; no shipped counterpart.
func _hide_baton_vfx() -> void:
	if _baton_vfx != null and is_instance_valid(_baton_vfx):
		_baton_vfx.visible = false


## Port-only: Godot carried-loot setter rebuilding belt visual/icon; no shipped UE carried-item
## setter for the guard pawn.
func set_carried_item(item: Dictionary) -> void:
	carried_item = item.duplicate(true)
	if visual_root != null:
		_rebuild_carried_visual()
	_refresh_belt_key_icon()


## INF-H04 (#337): the Vistara belt-key billboard is owned by the guard. The
## static XrayOverlay API (pinned by test_batch3_c1_vfx_devices.gd) is reused
## so there is one implementation; a hidden icon is reused when the pocket is
## emptied instead of leaking a second node.
## Port-only: Godot belt-key billboard refresh via XrayOverlay (INF-H04); no shipped UE
## belt-icon helper.
func _refresh_belt_key_icon() -> void:
	var has_key: bool = not carried_item.is_empty() \
		and str(carried_item.get("kind", "")) == "key"
	XrayOverlay.set_belt_key_icon(self, has_key)


## Port-only: Godot carried-item emptiness predicate; no shipped UE has-item helper on the
## guard.
func has_carried_item() -> bool:
	return not carried_item.is_empty()


## Steam: UTATPickpocketableComponent AllowTakingDuplicates (TAT.hpp:11428); Godot steal payout
## glue.
func steal_carried_item() -> Dictionary:
	if carried_item.is_empty():
		return {}
	# B1 #334: lifting a key the player already holds refuses with feedback
	# and moves nothing: no loot, no stolen_keys duplicate, no group removal.
	if is_duplicate_carried_key():
		if AudioManager != null and AudioManager.has_method("play_ui"):
			AudioManager.call("play_ui", "error")
		return {}
	var stolen: Dictionary = carried_item.duplicate(true)
	carried_item = {}
	# INF-H04: the key has left the guard's pocket; hide the belt billboard.
	_refresh_belt_key_icon()
	# P1 pickpocket not free/silent: a calm (NEUTRAL) lift still risks the
	# victim noticing (UE path: none authored for theft awareness; Godot-side
	# SUSPICIOUS bump + 4 m tell, fail-loud below if the meter table breaks).
	if state == Alertness.NEUTRAL:
		detection = maxf(detection, DETECTION_SUSPICIOUS_AT)
		NoiseBus.emit_noise(global_position, 4.0, self, "pickpocket")
	if _carried_node != null and is_instance_valid(_carried_node):
		_carried_node.set_meta("collected", true)
		_carried_node.remove_from_group("loot")
		_carried_node.remove_from_group("interactables")
		_carried_node.queue_free()
	_carried_node = null
	if is_in_group("interactables"):
		remove_from_group("interactables")
	# #362 (KF043/KF047): keys award GBP 0 whatever value the pocket dict
	# carries (mission key pools included); only cash pockets pay out.
	var val: int = int(stolen.get("value", 0))
	if val > 0 and str(stolen.get("kind", "")) != "key":
		GameState.add_loot(1, val, false)
	if str(stolen.get("kind", "")) == "key":
		var kid: String = str(stolen.get("id", stolen.get("name", "guard_key")))
		if GameState.has_method("add_stolen_key"):
			GameState.call("add_stolen_key", kid)
	carried_item_stolen.emit(stolen)
	return stolen


## Port-only: Godot carried-item GLB node rebuild + interactables group management; no shipped
## UE visual rebuilder.
func _rebuild_carried_visual() -> void:
	if _carried_node != null and is_instance_valid(_carried_node):
		_carried_node.set_meta("collected", true)
		_carried_node.remove_from_group("loot")
		_carried_node.queue_free()
	_carried_node = null
	if carried_item.is_empty() or visual_root == null:
		if is_in_group("interactables"):
			remove_from_group("interactables")
		return
	add_to_group("interactables")
	_carried_node = Node3D.new()
	_carried_node.name = "CarriedItemNode"
	_carried_node.position = Vector3(0.32, 0.96, 0.08)
	_carried_node.add_to_group("loot")
	_carried_node.set_meta("collected", false)
	# Issue #4: checked-in script (preloaded const), no runtime compile and no
	# static script cache to clear.
	_carried_node.set_script(CarriedItemScript)
	_carried_node.set("owner_guard", self)
	visual_root.add_child(_carried_node)

	var mesh_path: String = str(carried_item.get("mesh_path", DEFAULT_KEY_GLB))
	if mesh_path != "" and ResourceLoader.exists(mesh_path):
		var packed: PackedScene = ResourceLoader.load(mesh_path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			if inst != null:
				inst.name = "CarriedKeyMesh"
				inst.scale = Vector3(0.85, 0.85, 0.85)
				_carried_node.add_child(inst)


## B1 #334: true when the carried pocket is a key the player already holds.
## STILL_UNVERIFIED: the port's guard keys carry loot value (150 in
## `_key_pool_for_map`), so `value <= 0` alone would never trigger on a real
## guard key; a `kind == "key"` pocket whose id is already held (short id or
## authored `Item.Key.*` tag) is the duplicate, while value-bearing non-key
## loot still steals normally.
## Port-only: Godot duplicate-key pocket predicate (STILL_UNVERIFIED: short ids / Item.Key.*
## tags); no shipped UE predicate.
func is_duplicate_carried_key() -> bool:
	if carried_item.is_empty():
		return false
	if str(carried_item.get("kind", "")) != "key":
		return false
	var kid: String = str(carried_item.get("id", carried_item.get("name", ""))).strip_edges()
	if kid == "":
		return false
	if int(carried_item.get("value", 0)) > 0 and not _is_known_key_id(kid):
		return false
	return GameState.has_stolen_key(kid) or GameState.has_matching_key(kid)


## Short port ids and authored `Item.Key.*` tags are key pockets even when a
## value is present (see is_duplicate_carried_key).
## Port-only: Godot known-key-id table (key_guildhall/manor/vault, Item.Key.*); no shipped
## counterpart.
func _is_known_key_id(kid: String) -> bool:
	if kid == "key_guildhall" or kid == "key_manor" or kid == "key_vault":
		return true
	return kid.begins_with("Item.Key.")


## Port-only: Godot prompt selection (LOOT vs PICK POCKET glyphs) over carried_item;
## duplicate-key string row in ST_Guard.json.
func get_interact_prompt() -> String:
	if carried_item.is_empty():
		return ""
	if is_duplicate_carried_key():
		return UIStringsScript.st_upper("ST_Interactables", "ErrorDuplicateKey", "Already Have Key")
	var item_name: String = str(carried_item.get("name", "Key"))
	if state == Alertness.KNOCKED_OUT:
		return InputGlyphs.prompt("interact", "LOOT %s" % item_name)
	return InputGlyphs.prompt("interact", "PICK POCKET")


## Steam: ATATCharacterAIBase::GetPickpocketableItems (TAT.hpp:4727); Godot direct-pickpocket
## gate glue.
func interact(_actor: Node) -> void:
	if carried_item.is_empty():
		return
	# Direct pickpocket gate: reach <= 1.75 m and clear world LOS from the
	# player eye to the guard torso. No facing cone: lifting from behind is
	# intended. A blocked attempt refuses silently and never escalates, so the
	# prompt and the outcome agree (get_nearest_interactable applies the same
	# world LOS for the carried-item prompt).
	if not _pickpocket_reachable(_actor):
		return
	# P1 pickpocket free/silent on alert victims: SUSPICIOUS/ALERTED/SEARCH
	# victims used to pay out with no check, cooldown, detection bump, noise
	# or state change. Only calm (NEUTRAL) victims can be lifted and knocked
	# down (KNOCKED_OUT) victims are looted; an attempt on an alert victim
	# escalates it instead (UE path: none authored for alert theft; Godot-side
	# escalation, fail-loud below if the alert path breaks).
	if state != Alertness.NEUTRAL and state != Alertness.KNOCKED_OUT:
		var actor_pos: Vector3 = global_position
		if _actor is Node3D:
			actor_pos = (_actor as Node3D).global_position
		investigate_pos = actor_pos
		detection = maxf(detection, DETECTION_ALERTED_AT)
		if state != Alertness.ALERTED and state != Alertness.COMBAT:
			_enter_alerted() # hold owned inside (W2 single-owner)
		NoiseBus.emit_noise(global_position, 6.0, self, "pickpocket_spotted")
		return
	# B1 #334: duplicate-key feedback on BOTH states (standing pickpocket and
	# KO loot); steal_carried_item() itself also refuses, so this is the prompt
	# path agreeing with the outcome.
	if is_duplicate_carried_key():
		if AudioManager != null and AudioManager.has_method("play_ui"):
			AudioManager.call("play_ui", "error")
		return
	steal_carried_item()


## Reach + world-geometry LOS for a direct pickpocket (layer 1 only; both the
## player and this guard are excluded so capsules can never self-occlude).
## Reach calls the player's shared predicate (capsule-centre origin) — the same
## one get_nearest_interactable() uses for the prompt. A feet-origin check here
## showed [F] PICK POCKET on a guard ~1 m above the player and then refused the
## action (item kept), because 1.845 m at the feet is 1.553 m at the body centre.
## Port-only: Godot reach + world-LOS predicate (player can_reach_interactable or 1.75 m
## fallback); no shipped UE reach helper.
func _pickpocket_reachable(actor: Node) -> bool:
	if not (actor is Node3D):
		return false
	var actor3d: Node3D = actor as Node3D
	if actor3d.has_method("can_reach_interactable"):
		if not bool(actor3d.call("can_reach_interactable", self)):
			return false
	elif actor3d.global_position.distance_to(global_position) > PICKPOCKET_FALLBACK_RANGE_M:
		# Scripted/QA actor without the player controller: no HUD prompt exists
		# for it, so the legacy feet gate cannot disagree with a shown prompt.
		return false
	var w3d: World3D = get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return false
	var from: Vector3 = actor3d.global_position + Vector3.UP * PICKPOCKET_PLAYER_EYE_M
	var to: Vector3 = global_position + Vector3.UP * PICKPOCKET_GUARD_TORSO_M
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from,
		to,
		1,
		[get_rid(), actor3d.get_rid()],
	)
	return w3d.direct_space_state.intersect_ray(q).is_empty()


## DT_DisguiseV3IntegrityReduction GuardViewCone row: drains Chameleon disguise
## integrity at 10.0/s when disguised player is within 10.0 m and <= 65 deg
## half-cone with unobstructed LOS.
## Steam: DT_DisguiseV3IntegrityReduction GuardViewCone row
## (extracted/json/Gameplay/Tools/PrimaryTools/Disguise/DT_DisguiseV3IntegrityReduction.json);
## Godot tick glue.
func _update_disguise_viewcone(delta: float, player: CharacterBody3D) -> void:
	if player == null or state == Alertness.KNOCKED_OUT or delta <= 0.0:
		return
	if _bool_property(player, "astral_active"):
		return
	if not _bool_property(player, "disguise_active"):
		return
	if not player.has_method("apply_guard_viewcone_disguise_decay"):
		return
	var guard_eye: Vector3 = global_position + Vector3.UP * 1.5
	var player_eye: Vector3 = player.global_position + Vector3.UP * 1.3
	var to_player: Vector3 = player_eye - guard_eye
	var dist: float = to_player.length()
	if dist > VIEWCONE_DISGUISE_RANGE_M or dist < 0.05:
		return
	var fwd: Vector3 = -global_transform.basis.z
	if fwd.length() < 0.05:
		return
	var angle_deg: float = rad_to_deg(fwd.normalized().angle_to(to_player / dist))
	if angle_deg > VIEWCONE_DISGUISE_HALF_DEG:
		return
	if _smoke_blocks(guard_eye, player_eye):
		return
	var w3d: World3D = get_world_3d()
	if w3d == null:
		return
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	# P1 body-transparent sight (disguise ray): same layer fix as _can_see_player.
	# B3-24: profile-filtered (same mask/exclusions).
	if not SurfaceResolver.ray_blocked(
		space, guard_eye, player_eye, [get_rid(), player.get_rid()], SIGHT_MASK
	):
		player.call("apply_guard_viewcone_disguise_decay", delta, true)


## Drops per-guard shared caches held for the process lifetime.
## Port-only: Godot static-cache teardown (downed data, reaction registries, shadow caches); no
## shipped UE cleanup helper.
static func cleanup_static_caches() -> void:
	_downed_data.clear()
	# 06-09/06-33: reaction registries must not leak across missions.
	ReactionRoles.reset()
	StateTreeShadow.cleanup_static_caches()


## 06-33: a freed guard releases its reaction claims so permits do not strand.
## Port-only: Godot _exit_tree teardown releasing reaction claims/body event; no shipped UE
## _exit_tree counterpart.
func _exit_tree() -> void:
	# C2-06-3: a still-downed body leaving the tree frees its retained
	# per-body event (witness claims) instead of leaking it until teardown.
	if is_in_group(GUARD_BODY_GROUP):
		ReactionRoles.release_body_event(_downed_body_event_id(self))
	ReactionRoles.release_listener(get_instance_id())
