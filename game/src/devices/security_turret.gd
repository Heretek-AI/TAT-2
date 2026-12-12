extends Node3D
## Authored security turret (BP_SecurityTurret*_C).
##
## Family metric: 12 m sight, +/-15 deg half-FOV, 0.5 s fire interval at the
## Normal difficulty, 40 m/s projectile, 10 damage, 30 s projectile life.
## Per-variant starts_on/swivel values merge from
## stats.family_defaults.turret.variants[class]; a per-instance starts_on or
## _state.bIsOn wins. BP_SecurityTurret_180_Triggered_C starts off and is
## switched on by a linked plate/beam through activate_from().
## 06-63 fail-closed: a null/absent starts_on with no authored State.bIsOn
## and no authored variant bool resolves OFF + one fail-loud warning (the
## base BP_SecurityTurret_C CDO serializes no State; the 90/180/360 variants
## author starts_on=true). Null is never coalesced to ON.
##
## Authored breakable health (C8, dump-verified): BP_SecurityTurret [3]
## _maxHealth {Value:15, Curve:CT_Prop_Breakables/Defense_Small}; Defense_Small
## evaluates to the constant 10.0, so the effective authored max is 10.0.
## configure() reads the producer-emitted `breakable` record
## (max_health/fallback_value/curve_row/curve_value/is_breakable) and uses it
## when present; the counted fallback is the same authored 10.0 (Curve wins
## per corpus pattern, audit3_devices.md §2; the pre-C8 150 was falsified on
## either reading). At zero the turret stops firing. Detection is
## a point/FOV/LOS test against the player's authored body aim point, never a
## distance-only radius.
##
## Presentation (#94): the device node carries the authored camera lamp
## (CameraViewLight: 36 deg outer cone, D1E4FF, intensity 15, 11 m range) plus
## a lens-lamp sphere showing idle vs spotted state. The visible gun/base/bulb
## meshes stay with the static level batch at the identical authored transform
## (duplicating them here would z-fight; same rationale as alarm_eye's camera
## mesh), so the sweep/tracking writes the NODE rotation and the spotlight
## follows it.
## Sweep timing (#120): trapezoid patrol honoring the authored swivel pause
## (dwell at each end of travel) and reset (return-to-patrol blend after
## tracking), both from the variant metric; the 360 variant rotates continuously.

signal turret_fired(source: Node, projectile: Node)
signal turret_activated(source: Node)
signal turret_alarmed(source: Node)
signal power_state_changed(on: bool)

const Geometry := preload("res://src/devices/device_geometry.gd")
const ProjectileScript := preload("res://src/devices/turret_projectile.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
## Authored fallback (C8): curve-effective Defense_Small = 10.0
## (BP_SecurityTurret.json[3] _maxHealth {Value:15, Curve:Defense_Small};
## _eval_curve constant 10.0, tools/parse_devices.py scalable_float_effective).
const FALLBACK_HEALTH: float = 10.0
## Authored camera lamp (BP_SecurityTurret CameraViewLight_GEN_VARIABLE):
## 36 deg outer cone (30 inner), D1E4FF = (209, 228, 255), intensity 15,
## 11 m range (AttenuationRadius 1100 cm), 0.523 m forward / 0.194 m up.
## bToggleLight=true: the lamp is dark when the trap is off, dead or
## unpowered (CDO LightColor 00000000).
## D13/SF-07 honesty (audit-20261207): the CDO serializes exactly two colors, D1E4FF on and 00000000
## off; fire_vfx.binding="unplaced" (NS_SecurityTurret_Shooting bound to nothing);
## VolumetricScatteringIntensity 0.0 means no volumetric shaft. KF053 cyan is the guard baton strike
## (BREAKDOWN S18 08:42.3), the turret finishes the KO (08:45.3). No volumetric
## SearchCone exists (06-17/06-21: VolumetricScatteringIntensity 0.0, no cone
## mesh); the invented per-shot cyan arc was removed in Wave-3 (H2-2), and the
## dead CONE_IDLE_COLOR / ALERT_COLOR stand-ins are deleted in Cycle-4 (the
## _cone/_cone_mat poke-safety nulls remain, colourless). The Friendly-grade
## trigger mapping (friendly_detected: no production producer yet) is
## STILL_UNVERIFIED over the authored grade tuples (06-65; closer bytecode
## grade-producer graph, evidence12) -- not a port decision.
const SPOT_COLOR := Color(0.82, 0.894, 1.0)
const SPOT_ENERGY := 15.0
const SPOT_ANGLE_DEG := 36.0
const SPOT_RANGE_M := 11.0
const SPOT_OFFSET_M := Vector3(0.523, 0.194, 0.0)
## Lens-lamp state colors are AUTHORED by the UpdateLightColor bytecode
## switch (appendix_re_extracts 1b; flicker constants 0.0/0.1/0.2 per 1a +
## evidence12, colours verbatim per 06-65): Normal (0.479167,0.378829,
## 0.26454,1), DetectedFriendly (0,0.875,0,1), Warning (1.0,0.74902,
## 0.12549,1), Triggered (0.960784,0.152941,0.145098,1), others (0,0,0,0).
## The spot keeps authored D1E4FF in every state; only the lens-lamp bulb
## shifts. Swarm #37's MI_TurretBulb 866F4A idle-tint pin was REFUTED by the
## bytecode switch (different surface) — see LAMP_COLOR_NORMAL below.
const LAMP_IDLE_COLOR := Color(0.2396, 0.1596, 0.0692)
## Sprint Wave-3 W2 (audit 06 + appendix RE): AUTHORED flicker/codes
## (BP_SecurityTurret bytecode GetLightFlickerInterval / UpdateLightColor /
## ToggleLight, verified constants):
##   intervals: Normal 0.0 / Friendly 0.0 / Warning 0.2 / Triggered 0.1 /
##     Suppressed-Destroyed-Paused 0.0 (looping timer);
##   dim is a BINARY visibility toggle (EmissiveStrength 1.0 / 0.0), never
##     a 0.35 scalar;
##   colours: Normal (0.479,0.379,0.265,1), Friendly green (0,0.875,0,1),
##     Warning amber (1.0,0.749,0.125,1), Triggered red
##     (0.961,0.153,0.145,1), others (0,0,0,0).
## The old port model (single 0.22 s interval, 0.35 dim, crimson for both
## suspicious and triggered) is REFUTED by the bytecode.
const FLICKER_INTERVAL_WARNING_S: float = 0.2
const FLICKER_INTERVAL_TRIGGERED_S: float = 0.1
const FLICKER_DIM: float = 0.0 # binary toggle off-state (authored 1.0/0.0)
const LAMP_COLOR_NORMAL := Color(0.479167, 0.378829, 0.26454, 1.0)
const LAMP_COLOR_FRIENDLY := Color(0.0, 0.875, 0.0, 1.0)
const LAMP_COLOR_WARNING := Color(1.0, 0.74902, 0.12549, 1.0)
const LAMP_COLOR_TRIGGERED := Color(0.960784, 0.152941, 0.145098, 1.0)
## Lane C1 (#337) / Cycle-4: the earlier LAMP_SPOTTED_COLOR (1.0, 0.07, 0.05)
## and ALERT_COLOR (0.95, 0.14, 0.14) were dead stand-ins beside the authored
## UpdateLightColor bytecode colours below and are deleted; the Triggered
## crimson sole source is now LAMP_COLOR_TRIGGERED.
## 06-67: authored off (UpdateLightColor Suppressed/Destroyed/Paused
## (0,0,0,0); CDO CameraViewLight off 00000000).
const LAMP_OFF_COLOR := Color(0.0, 0.0, 0.0, 0.0)
const LAMP_RADIUS_M := 0.035
## 06-17/06-21 (#424): NO volumetric SearchCone is built. The authored
## BP_SecurityTurret CameraViewLight (SpotLightComponent, no cone mesh)
## serializes VolumetricScatteringIntensity=0.0, so the former volumetric
## shaft (and its idle/alert colours) are deleted; the spot + lens lamp
## carry the state. _cone/_cone_mat below stay declared-but-null so any
## external poke reads absent instead of crashing.
## Authored tracking restrictions (BP_SecurityTurret CDO): `_trackingRestrictions`
## = 22 (bitmask; semantics not in the dumps -- carried verbatim, yaw angle
## honoured like alarm_eye), `_trackingAngleRestrictionYaw` = 110.0 deg,
## `_targetLeadingAmount` = 0.33 (`extracted/json/Gameplay/Traps/Turrets/
## BP_SecurityTurret.json:1471/:1472/:1397`; CXX fields `TAT.hpp:6830`
## 0x0405, `:6832` 0x040C, `:6075` 0x0588). Per-instance params win when
## present; the CDO values are the authored fallback (object discipline:
## BP-CDO values here, never the travelled native-instance reads -- 0.5
## leading / 1.0 fireRate instances are a different object, dump2 H1-H6).
const TRACKING_RESTRICTIONS: int = 22
const TRACKING_YAW_RESTRICTION_DEG: float = 110.0
const TARGET_LEADING_AMOUNT: float = 0.33

var tracking_restrictions: int = TRACKING_RESTRICTIONS
var tracking_yaw_restriction_deg: float = TRACKING_YAW_RESTRICTION_DEG
var target_leading_amount: float = TARGET_LEADING_AMOUNT

## Authored perception memory (TATAISenseConfig_Sight_0): MaxAge 5.0 s and
## AutoSuccessRangeFromLastSeenLocation 5.0 UE units (BP_SecurityTurret
## [114].Properties; TAT.hpp:8109). UE units are centimetres, so the
## authored radius is 0.05 m — the prior 5.0 m read was a 100x unit error
## (Cycle-5 T06-03). A recently seen player keeps the gun tracking through
## brief occlusion; firing still needs can_see().
const TRACK_MEMORY_S := 5.0
const TRACK_AUTO_SUCCESS_M := 0.05
## Authored turret audio (#121): CDO OnEvent/TriggeredEvent/WarningEvent plus
## the lever OnOff row (see audio_events.json SecurityTurret/*). The alive
## loop is position-keyed sustained like alarm_eye's alarm_loop; alert/beeps/
## switch are one-shots. Requests are recorded in last_*_cue even when no
## AudioManager is live so the probe pins edges without audio hardware.
const CUE_ALIVE_LOOP: String = "turret_alive_loop"
const CUE_ALERT: String = "turret_alert"
const CUE_BEEPS: String = "turret_beeps"
const CUE_SWITCH: String = "turret_switch"

var device_id: String = ""
var family: String = "turret"
var class_name_hint: String = ""
var params: Dictionary = {}
var variant: String = "base"
var sight_m: float = 12.0
var lose_sight_m: float = 12.0
var half_fov_deg: float = 15.0
## Authored NearClippingRadius 150 cm (BP_SecurityTurret[114]
## TATAISenseConfig_Sight_0; native recovery lane): inside the near clip the
## turret is blind however centred the target, mirroring alarm_eye 06-100i.
## configure() reads near_clip_m from the variant/family metric (1.5 m).
var near_clip_m: float = 1.5
## Sight origin height above the node; UNVERIFIED default retained —
## pov_backward_m is PointOfViewBackwardOffset (TAT.hpp:2026), a BACKWARD
## offset, not a height (mirror of alarm_eye 06-101). A metric
## sight_origin_height_m row wins when produced.
var sight_origin_height_m: float = 0.6
## Authored PointOfViewBackwardOffset (50 cm = 0.5 m, TAT.hpp:2026 EPS):
## the sight origin sits this far BEHIND the node origin along -forward.
var pov_backward_m: float = 0.5
var fire_interval_s: float = 0.5
var projectile_speed_m_s: float = 40.0
var projectile_damage: float = 10.0
var projectile_life_s: float = 30.0
var swivel_angle_deg: float = 0.0
var swivel_seconds: float = 0.0
## Authored patrol dwell (variant metric `_swivelPauseSeconds`, 1 s on the base
## CDO, 1 s on the 90/180_Triggered rows, 0 s on static/360 rows) and
## return-to-patrol blend (variant metric `_swivelResetTime`, 3 s base, 1 s on
## the 90/180_Triggered rows). Both are read in configure() and honored by
## _swivel_offset_rad() (pause) and _apply_sweep() (reset); see #120.
var swivel_pause_seconds: float = 0.0
var swivel_reset_seconds: float = 0.0
var swivel_type: String = ""
## 06-63: default OFF (fail-closed); configure() may raise it only from an
## authored bool source, never from null.
var starts_on: bool = false
var health: float = FALLBACK_HEALTH
var max_health: float = FALLBACK_HEALTH
## Authored alarm (BP_SecurityTurret `_difficultyToSwivelSettingsMap[*].Value
## .SecondsUntilAlarmTriggers` = 2.0/1.0/0.25 s) and reset (10 s without a
## target). The turret used to shoot in silence: guards never heard it and the
## alarm state never re-armed.
var alarm_delay_s: float = 2.0
var reset_seconds: float = 10.0
var alarm_raised: bool = false
var alarm_count: int = 0
var _alarm_hold: float = 0.0
var _no_target_sec: float = 0.0

## The authored security-device alarm stim (hearing.json
## SecurityDevice.Alarm.Triggered, 25 m Heavy). No turret-specific hearing row
## is authored, so the security alarm row is the honest stimulus.
const ALARM_STIM_TAG: String = "AI.Stim.Hearing.SecurityDevice.Alarm.Triggered"
const ALARM_STIM_RANGE_M: float = 25.0

var player: Node3D = null
var action_targets: Array = []
var awake: bool = true
var alive: bool = true
var is_on: bool = false
var shots_fired: int = 0
var last_projectile: Node = null
var power_source: Node = null
var power_required: bool = false
var _powered: bool = true
var _fire_cooldown: float = 0.0
var _time: float = 0.0
## Significance tick cadence (native recovery lane): authored
## _significanceThresholds (BP_SecurityTurret[4], identical in BP_MagicAlarm[2])
## band the perception tick by viewer distance. _sig_accum carries gated
## sub-band time so far devices process perception on the band cadence.
var _sig_accum: float = 0.0
var _sig_started: bool = false
var _built: bool = false
## Sweep/tracking pose. The authored spawn basis is captured lazily on the
## first tick (configure() runs before device_layer sets node.transform, so
## the base yaw cannot be read there); every later tick writes rotation.y.
var _base_yaw: float = 0.0
var _base_yaw_init: bool = false
## Last authored stimulus (body aim point + turret time) for MaxAge memory.
var _last_seen_pos: Vector3 = Vector3.ZERO
var _last_seen_time: float = -1000.0
## Return-to-patrol blend (#120): when tracking drops, the gun eases from the
## last tracking yaw back to the trapezoid patrol over the authored
## swivel_reset_seconds instead of snapping. _was_tracking marks the streak;
## _resume_from/_resume_t drive the linear blend.
var _was_tracking: bool = false
var _resume_from_yaw: float = 0.0
var _resume_t: float = 1_000_000.0
var _spot: SpotLight3D = null
var _lamp: MeshInstance3D = null
var _lamp_mat: StandardMaterial3D = null
var _cone: MeshInstance3D = null
var _cone_mat: ShaderMaterial = null
## Lane C1: true while the gun holds a seen/recently-seen target (drives the
## crimson alert shift alongside _alarm_hold/alarm_raised).
var _tracking: bool = false
## UE DetectedFriendly grade input (UpdateLightColor state 1, F06-98). The
## port's perception tracks the player thief only, so no production producer
## sets this yet; the grade branch in _update_light_state is bound from
## bytecode and a future friendly-pawn perception leg owns the trigger.
var friendly_detected: bool = false
var _head: Node3D = null
## #36/#38: pitch lives on this pivot (at the head swivel centre), never on
## the device node. The node carries yaw only, so the base/skirt stay
## vertical while the gun elevates about the head (reference KF050/KF051).
var _head_pivot: Node3D = null
## Adopted authored head provenance (device_layer._adopt_turret_heads reparents
## the loader's per-instance SM_TurretHead under this device). Stored so
## release_turret_head() can hand it back on teardown (mirror of the beam-card
## adopt/release pair); without it clear_spawned() would free the authored
## head with the device and a same-instance re-spawn would lose 229 heads.
## The fallback GLB head is freed on adopt and recreated on release so a
## surviving device is never left headless.
var _head_original_parent: Node = null
var _head_base_xform: Transform3D = Transform3D.IDENTITY
var _head_adopted: bool = false
var last_vfx_request: String = ""
var vfx_requests: Array = []
var _last_alive_cue: String = ""
var _last_alert_cue: String = ""
var _last_beeps_cue: String = ""
var _last_switch_cue: String = ""
var _alive_loop_pos: Vector3 = Vector3.ZERO
var _alive_loop_started: bool = false


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "turret"))
	class_name_hint = str(rec.get("class", ""))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	var variants: Dictionary = defaults.get("variants", {}) as Dictionary
	var variant_def: Dictionary = variants.get(class_name_hint, {}) as Dictionary
	var variant_metric: Dictionary = variant_def.get("metric", {}) as Dictionary
	variant = str(params.get("variant", variant_def.get("variant", "base")))
	sight_m = float(metric.get("sight_m", 12.0))
	lose_sight_m = float(metric.get("lose_sight_m", sight_m))
	half_fov_deg = float(metric.get("half_fov_deg", 15.0))
	near_clip_m = float(variant_metric.get("near_clip_m", metric.get("near_clip_m", 1.5)))
	_sig_accum = 0.0
	# Cycle-5 T06-03: pov_backward_m is a BACKWARD offset (TAT.hpp:2026), not
	# a height. Read it as the backward shift; the height is the UNVERIFIED
	# 0.6 m default unless a sight_origin_height_m row is produced (mirror
	# of alarm_eye 06-101).
	pov_backward_m = float(metric.get("pov_backward_m", 0.5))
	if metric.has("sight_origin_height_m"):
		sight_origin_height_m = float(metric["sight_origin_height_m"])
	fire_interval_s = _difficulty_interval(metric, difficulty_value)
	alarm_delay_s = _difficulty_alarm_delay(defaults, difficulty_value)
	reset_seconds = float(defaults.get("reset_seconds", 10.0))
	var projectile: Dictionary = metric.get("projectile", {}) as Dictionary
	projectile_speed_m_s = float(projectile.get("speed_m_s", 40.0))
	projectile_damage = float(projectile.get("damage", 10.0))
	projectile_life_s = float(projectile.get("life_seconds", 30.0))
	swivel_angle_deg = _param_or_metric("_swivelAngle", "swivel_angle_deg", variant_metric, 0.0)
	swivel_seconds = _param_or_metric("_swivelSeconds", "swivel_seconds", variant_metric, 0.0)
	# Authored patrol dwell + return blend (#120): per-instance overrides win,
	# then the variant metric (base 1 s pause / 3 s reset), then static 0.
	swivel_pause_seconds = _param_or_metric("_swivelPauseSeconds",
		"swivel_pause_seconds", variant_metric, 0.0)
	swivel_reset_seconds = _param_or_metric("_swivelResetTime",
		"swivel_reset_seconds", variant_metric, 0.0)
	# Patrol starts settled (no resume blend pending); the first _apply_sweep
	# snaps to the trapezoid instead of easing from yaw 0.
	_was_tracking = false
	_resume_t = swivel_reset_seconds
	# Authored tracking restrictions (Cycle-4): per-instance params win,
	# then the variant metric, then the BP CDO constants (22 / 110.0 / 0.33).
	tracking_restrictions = int(_param_or_metric(
		"_trackingRestrictions", "tracking_restrictions", variant_metric,
		float(TRACKING_RESTRICTIONS)))
	tracking_yaw_restriction_deg = _param_or_metric(
		"_trackingAngleRestrictionYaw", "tracking_yaw_restriction_deg",
		variant_metric, TRACKING_YAW_RESTRICTION_DEG)
	target_leading_amount = _param_or_metric(
		"_targetLeadingAmount", "target_leading_amount", variant_metric,
		TARGET_LEADING_AMOUNT)
	swivel_type = str(params.get("_swivelType", variant_metric.get("swivel_type", "")))
	# A 360 variant carries the rotation type but no per-instance seconds; use
	# the authored difficulty swivel table instead of inventing a speed
	# (C8/B7-09 producer fix: rows come from the VARIANT's own map
	# (32/24/16 s at 360 per BP_SecurityTurret_360 CDO), never the base-class
	# family map (12/10/8 s) -- audit3_devices.md §5 verdict: the difficulty
	# map is the authored authority for the 360 patrol rate; direct-field
	# precedence for NON-360 rows (_90 direct 1.0 s vs map 8/6/4) stays
	# STILL_UNVERIFIED (native _OnMatchSettingsUpdated bytecode not in the
	# dumps) and their direct-field values are kept until that closer lands.
	# Rows ride the variant def (family_defaults.turret.variants[class]) and
	# the per-instance record (regenerated devices_runtime.json); the base
	# family row is used ONLY when the variant carries none (degenerate
	# fixture), never to override a variant's own authored map.
	if swivel_seconds <= 0.0 and swivel_type.find("ThreeSixty") >= 0:
		var swivel_rows_v: Variant = variant_def.get("_difficultyToSwivelSettingsMap", null)
		if swivel_rows_v == null:
			swivel_rows_v = rec.get("_difficultyToSwivelSettingsMap", null)
		if swivel_rows_v == null:
			swivel_rows_v = defaults.get("_difficultyToSwivelSettingsMap", [])
		if swivel_rows_v is Array and not (swivel_rows_v as Array).is_empty():
			var rows: Array = swivel_rows_v as Array
			var diff_idx: int = clampi(
				(difficulty_value if difficulty_value >= 0 else int(GameState.difficulty)) - 1,
				0,
				rows.size() - 1,
			)
			var row_v: Variant = rows[diff_idx]
			if row_v is Dictionary:
				var row_d: Dictionary = row_v as Dictionary
				# Producer regeneration may emit the row as the raw dump Value
				# (nested under "Value") or normalized flat; both are authored.
				var value_v: Variant = row_d.get("Value", row_d)
				if value_v is Dictionary:
					var secs_v: Variant = (value_v as Dictionary).get("SwivelSeconds", null)
					if secs_v is float or secs_v is int:
						if float(secs_v) > 0.0:
							swivel_seconds = float(secs_v)
						else:
							push_warning(
								"[security_turret] %s (%s): authored 360 %s SwivelSeconds is 0; keeping 0 (static) -- no speed invented"
								% [
									class_name_hint,
									device_id,
									["easy", "normal", "hard"][diff_idx],
								])
	# 06-63 fail-closed resolution: per-instance bool starts_on wins; then
	# per-instance State.bIsOn (06-64: a null bIsOn does NOT resolve and
	# falls through); then the variant metric bool. Null/absent at every
	# authored source resolves OFF (never coalesced ON) plus one fail-loud
	# warning naming the device class/id.
	if params.get("starts_on") is bool:
		starts_on = bool(params.get("starts_on"))
	elif (params.has("State")
			and params.get("State") is Dictionary
			and (params.get("State") as Dictionary).get("bIsOn") is bool):
		starts_on = bool((params.get("State") as Dictionary).get("bIsOn"))
	elif variant_metric.get("starts_on") is bool:
		starts_on = bool(variant_metric.get("starts_on"))
	else:
		starts_on = false
		push_warning(
			"[security_turret] %s (%s): no authored starts_on (per-instance/variant/State.bIsOn all null or absent); fail-closed OFF (06-63)"
			% [class_name_hint, device_id])
	is_on = starts_on
	alive = true
	_tracking = false
	alarm_raised = false
	_alarm_hold = 0.0
	# Authored breakable health (C8): per-record emitted `breakable` wins
	# (max_health = evaluated curve constant 10.0); absent/null record uses
	# the counted authored fallback (10.0) with one fail-loud warning.
	var breakable_v2: Variant = rec.get("breakable", {})
	var authored_health: float = FALLBACK_HEALTH
	var health_source: String = "fallback"
	if breakable_v2 is Dictionary:
		var brk_d: Dictionary = breakable_v2 as Dictionary
		var mh_v: Variant = brk_d.get("max_health", null)
		if mh_v is float or mh_v is int:
			authored_health = float(mh_v)
			health_source = "authored"
	if health_source == "fallback":
		push_warning(
			"[security_turret] %s (%s): no authored breakable.max_health in record; counted fallback %.1f (authored Defense_Small curve)"
			% [class_name_hint, device_id, FALLBACK_HEALTH])
	health = authored_health
	max_health = authored_health
	var power_v: Variant = rec.get("power", {})
	var power: Dictionary = power_v as Dictionary if power_v is Dictionary else {}
	var req_v: Variant = power.get("require", null)
	# D7 (audit-20261207): authored require is class-CDO (_requirePowerSource: false); runtime
	# census 478/478 require=false, 223 sourced. Explicit false fires regardless of supply; only
	# explicit true gates, null (unset) reads ungated.
	power_required = bool(req_v) if req_v is bool else false
	_build()
	_sync_cone_geometry()
	_update_light_state()
	_update_spot_aim()


## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings SwivelSeconds/SwivelPauseSeconds
## (TAT.hpp:4162-4163); interval selector is port glue over authored ticks
func _difficulty_interval(metric: Dictionary, difficulty_value: int) -> float:
	var diff: int = difficulty_value
	if diff < 0:
		diff = int(GameState.difficulty)
	var steps_v: Variant = metric.get("fire_interval_seconds_by_difficulty", [1.0, 0.5, 0.33])
	var steps: Array = steps_v as Array if steps_v is Array else [1.0, 0.5, 0.33]
	if steps.is_empty():
		return 0.5
	return float(steps[clampi(diff - 1, 0, steps.size() - 1)])


## Port-only: param-over-metric lookup over producer records; no shipped UFunction counterpart
## verified
func _param_or_metric(
	param_key: String,
	metric_key: String,
	variant_metric: Dictionary,
	fallback: float,
) -> float:
	if params.has(param_key):
		var v: Variant = params.get(param_key)
		if v is float or v is int:
			return float(v)
	return float(variant_metric.get(metric_key, fallback))


## Authored per-difficulty `SecondsUntilAlarmTriggers`
## (family_defaults.turret.alarm_delay_seconds_by_difficulty 2.0/1.0/0.25).
## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings::SecondsUntilAlarmTriggers
## (TAT.hpp:4161); delay selector is port glue
func _difficulty_alarm_delay(defaults: Dictionary, difficulty_value: int) -> float:
	var diff: int = difficulty_value
	if diff < 0:
		diff = int(GameState.difficulty)
	var steps_v: Variant = defaults.get("alarm_delay_seconds_by_difficulty", [2.0, 1.0, 0.25])
	var steps: Array = steps_v as Array if steps_v is Array else [2.0, 1.0, 0.25]
	if steps.is_empty():
		return 2.0
	return maxf(float(steps[clampi(diff - 1, 0, steps.size() - 1)]), 0.0)


## Port-only: Godot _ready group/interactable registration; authored TATInteractableToggle cited in
## body, registration is port glue
func _ready() -> void:
	add_to_group("devices")
	# Swarm #41: authored TATInteractableToggle — the turret is a player
	# interactable. 06-72: prompt evidence is the CDO TurnOffPrompt
	# (BP_SecurityTurret.json:1348, ST_Interactables PromptTurnOff), not
	# KF061 (turret close-up + Light Gem only, no prompt).
	add_to_group("interactables")
	add_to_group("device_action")
	_build()
	_update_spot_aim()


## Port-only: Godot node build (cone/lamp/head) for BP_SecurityTurret_C; visual construction is
## port glue
func _build() -> void:
	if _built:
		return
	_built = true
	# Authored CameraViewLight: shadowed. The extracted BP_SecurityTurret
	# CameraViewLight_GEN_VARIABLE carries no CastShadows=false (UE default
	# true) and sets bCastVolumetricShadow=true, so the port's former
	# unshadowed spot let cones flood through rooflines/balustrades (#49).
	# Cost stays bounded: the spot is energised only while switched+awake
	# (60 m device cull, 11 m range). Range 11 m, 36 deg outer cone, D1E4FF,
	# energy 15. The visual gun/base/bulb
	# meshes are NOT duplicated here: the static level batch already carries
	# SM_TurretHead/Base/Bulb/Switch at this exact authored transform, so a
	# co-located copy would z-fight.
	_spot = SpotLight3D.new()
	_spot.name = "CameraViewLight"
	_spot.light_color = SPOT_COLOR
	_spot.light_energy = SPOT_ENERGY
	_spot.spot_angle = SPOT_ANGLE_DEG
	_spot.spot_range = SPOT_RANGE_M
	_spot.shadow_enabled = true
	# 06-20: authored VolumetricScatteringIntensity=0.0 (BP_SecurityTurret
	# [104]) set explicitly instead of relying on the engine default.
	_spot.light_volumetric_fog_energy = 0.0
	_spot.position = SPOT_OFFSET_M
	add_child(_spot)
	# Authored head pivot (#94): prefer the loader-adopted per-instance mesh;
	# fall back to the authored GLB so a free-standing turret still carries a
	# visible rotating head.
	_ensure_fallback_head()
	_update_spot_aim()
	# Lens lamp: a small unshaded sphere at the spot offset (open air ahead of
	# the head) showing idle vs spotted vs off. Unshaded so the state reads
	# without needing scene light.
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_lamp_mat.albedo_color = LAMP_IDLE_COLOR
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = LAMP_IDLE_COLOR
	_lamp_mat.emission_energy_multiplier = 1.0
	_lamp = MeshInstance3D.new()
	_lamp.name = "LensLamp"
	var bulb := SphereMesh.new()
	bulb.radius = LAMP_RADIUS_M
	bulb.height = LAMP_RADIUS_M * 2.0
	bulb.radial_segments = 8
	bulb.rings = 4
	_lamp.mesh = bulb
	_lamp.material_override = _lamp_mat
	# A2-WHITE samples surface materials; bind on surface too.
	_lamp.set_surface_override_material(0, _lamp_mat)
	if _lamp.mesh != null:
		_lamp.mesh.surface_set_material(0, _lamp_mat)
	_lamp.position = SPOT_OFFSET_M
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp)
	# 06-17 (#424): no volumetric SearchCone is built — authored
	# VolumetricScatteringIntensity=0.0 and the UE BP has no cone mesh
	# (spot + lens lamp only). _cone/_cone_mat stay null; _sync_cone_geometry
	# and the _update_light_state/_update_spot_aim cone blocks null-guard.
	_update_light_state()


## Port-only: Godot CylinderMesh cone resize to authored lamp cone (CameraViewLight 36 deg per
## header); no shipped cone-geometry UFunction verified
func _sync_cone_geometry() -> void:
	if _cone == null or not (_cone.mesh is CylinderMesh):
		return
	var cone_mesh: CylinderMesh = _cone.mesh as CylinderMesh
	cone_mesh.top_radius = maxf(tan(deg_to_rad(half_fov_deg)) * sight_m, 0.25)
	cone_mesh.height = sight_m
	if _cone_mat != null:
		# Cylinder local Y spans -height/2 (emitter tip) .. +height/2 (range end).
		_cone_mat.set_shader_parameter("axial_min", -sight_m * 0.5)
		_cone_mat.set_shader_parameter("axial_max", sight_m * 0.5)


## Authored GLB fallback for the rotating head (used when no loader-adopted
## per-instance mesh is present: free-standing turrets and post-release
## devices). Shared by _build() and release_turret_head() so both paths
## resolve the same authored mesh. Null-safe when the media is absent.
## #36/#38: parent the visible head under a pitch pivot placed at the head's
## own origin, preserving its world transform. The pivot rotates about the
## head centre (gun elevation), so the housing never swings through the base
## about the ground origin the way node-level pitch did.
## Port-only: Godot pitch-pivot parenting preserving world transform; shipped head is a UE
## component hierarchy, no UFunction verified
func _parent_head_under_pivot(head: Node3D) -> void:
	if head == null or not is_instance_valid(head):
		return
	if _head_pivot == null or not is_instance_valid(_head_pivot):
		_head_pivot = Node3D.new()
		_head_pivot.name = "HeadPivot"
		add_child(_head_pivot)
	if not is_inside_tree():
		return
	var head_global: Transform3D = head.global_transform
	_head_pivot.global_transform = Transform3D(Basis.IDENTITY, head_global.origin)
	# The lens lamp rides the head: keep it with the pitching gun.
	if _lamp != null and is_instance_valid(_lamp) and _lamp.get_parent() == self:
		var lamp_global: Transform3D = _lamp.global_transform
		remove_child(_lamp)
		_head_pivot.add_child(_lamp)
		_lamp.global_transform = lamp_global
	if head.get_parent() != _head_pivot:
		if head.get_parent() != null:
			head.get_parent().remove_child(head)
		_head_pivot.add_child(head)
		head.global_transform = head_global


## Port-only: fallback SM_TurretHead GLB load when no authored head adopted; no shipped
## fallback-head UFunction verified
func _ensure_fallback_head() -> void:
	if _head != null and is_instance_valid(_head):
		return
	var head_glb := "res://assets/ue/Content/Art/Gameplay/Turrets/BoltTurret/SM_TurretHead.glb"
	var head_packed := ResourceLoader.load(head_glb) as PackedScene
	if head_packed == null:
		return
	var head_inst: Node = head_packed.instantiate()
	if head_inst is Node3D:
		_head = head_inst as Node3D
		_head.name = "TurretHead"
		add_child(_head)
		_parent_head_under_pivot(_head)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_player(p: Node3D) -> void:
	player = p


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_action_targets(targets: Array) -> void:
	action_targets = targets


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_power_source(src: Node) -> void:
	power_source = src
	if src != null and src.has_signal("powered"):
		if not src.is_connected("powered", Callable(self, "_on_power_changed")):
			src.connect("powered", Callable(self, "_on_power_changed"))
		_powered = bool(src.call("is_powered")) if src.has_method("is_powered") else true
	else:
		_powered = true
	if _built:
		_update_light_state()


## Port-only: power-state signal handler (device protocol seam, see configure annotations);
## authored state is BP_SecurityTurret State.bIsOn per header
func _on_power_changed(on: bool) -> void:
	_powered = on
	power_state_changed.emit(on)
	_update_light_state()


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func can_fire() -> bool:
	return alive and awake and is_on and (not power_required or _powered)


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func activate_from(_source: Node = null) -> void:
	if not alive or is_on:
		return
	is_on = true
	_update_light_state()
	_play_one_shot(CUE_SWITCH, "_last_switch_cue")
	_ensure_alive_loop()
	turret_activated.emit(self)


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func activate() -> void:
	activate_from(null)


## Swarm #41: authored BP_SecurityTurret turn-off (CDO TurnOffPrompt =
## ST_Interactables PromptTurnOff; IsInteractable = eligible ∧ powered).
## Symmetric to activate_from with lever cue, alive-loop stop and the
## NS_SecurityTurret_Desactivated VFX request at the switch.
## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func deactivate_from(_source: Node = null) -> void:
	if not alive or not is_on:
		return
	is_on = false
	_tracking = false
	_stop_alive_loop()
	_update_light_state()
	_play_one_shot(CUE_SWITCH, "_last_switch_cue")
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null and VfxManagerRef.has_method("request_niagara_system"):
		# A5-01/02: switch the authored placed system on (records + activates).
		VfxManagerRef.call(
			"request_niagara_system",
			"NS_SecurityTurret_Desactivated",
			self,
			global_position,
		)
	elif VfxManagerRef != null and VfxManagerRef.has_method("record_vfx_request"):
		VfxManagerRef.call("record_vfx_request", "NS_SecurityTurret_Desactivated")


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func is_interactable() -> bool:
	return alive and (not power_required or _powered)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_prompt() -> String:
	if not is_interactable():
		return ""
	if is_on:
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off"),
		)
	return InputGlyphs.prompt(
		"interact",
		UIStringsScript.st_upper("ST_Interactables", "PromptTurnOn", "Turn On"),
	)


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func interact(_actor: Node = null) -> void:
	if not is_interactable():
		return
	if is_on:
		deactivate_from(_actor)
	else:
		activate_from(_actor)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_point() -> Vector3:
	if _head_pivot != null and is_instance_valid(_head_pivot):
		return _head_pivot.global_transform * SPOT_OFFSET_M
	return global_position + Vector3.UP * 0.6


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value
	_update_light_state()


## Authored significance band (BP_SecurityTurret[4] _significanceThresholds,
## identical in BP_MagicAlarm[2]): viewer-distance -> TickInterval seconds.
## No live camera (headless/unit paths) reads full rate 0.0 -- the suite's
## logic paths must stay deterministic at every distance.
## Steam: ATATVisionPerceptionDevice::_significanceThresholds (TAT.hpp:6835); viewer-distance ->
## TickInterval mapping is port glue
func _significance_interval_s() -> float:
	if not is_inside_tree():
		return 0.0
	var vp: Viewport = get_viewport()
	if vp == null:
		return 0.0
	var cam: Camera3D = vp.get_camera_3d()
	if cam == null:
		return 0.0
	var d: float = global_position.distance_to(cam.global_position)
	if d <= 15.0:
		return 0.0
	if d <= 30.0:
		return 0.03
	if d <= 60.0:
		return 0.05
	if d <= 100.0:
		return 0.1
	return 0.2


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func tick(delta: float) -> void:
	_time += delta
	if _fire_cooldown > 0.0:
		_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	# Significance cadence: sub-band ticks skip the perception pass (the
	# first tick in a far band always processes, so acquisition is never
	# starved). Fire cooldown above stays on the real clock.
	var _sig_band: float = _significance_interval_s()
	if _sig_band > 0.0:
		if not _sig_started:
			_sig_started = true
		else:
			_sig_accum += delta
			if _sig_accum < _sig_band:
				return
			_sig_accum = 0.0
	else:
		_sig_accum = 0.0
		_sig_started = false
	if not can_fire():
		_tracking = false
		_stop_alive_loop()
		_update_light_state()
		return
	_ensure_alive_loop()
	_init_base_yaw()
	var target: Node3D = _resolve_player()
	if target == null:
		_no_target_sec += delta
		_tracking = false
		_release_alarm_if_reset()
		_apply_sweep(delta)
		_update_light_state()
		return
	if can_see(target):
		_last_seen_pos = Geometry.body_aim_point(target)
		_last_seen_time = _time
		_no_target_sec = 0.0
		_tracking = true
		_was_tracking = true
		_resume_t = swivel_reset_seconds
		# Authored SecondsUntilAlarmTriggers: detection must persist before the
		# security alarm is raised (guards then investigate the authored 25 m stim).
		if not alarm_raised:
			_alarm_hold += delta
			if _alarm_hold + 0.000001 >= alarm_delay_s:
				_raise_alarm()
		_aim_at(_last_seen_pos)
		if _fire_cooldown <= 0.0:
			_fire()
			_fire_cooldown = fire_interval_s
	else:
		var mem_ok: bool = _time - _last_seen_time <= TRACK_MEMORY_S \
			and target.global_position.distance_to(_last_seen_pos) <= TRACK_AUTO_SUCCESS_M
		if mem_ok:
			# Authored MaxAge/AutoSuccess memory (#94 tracking): keep the gun
			# on the last stimulus through brief occlusion or a sidestep, so
			# a strafing player is re-acquired instead of lost. No fire here:
			# firing still requires can_see() (range/FOV/LOS).
			_tracking = true
			_was_tracking = true
			_resume_t = swivel_reset_seconds
			_aim_at(_last_seen_pos)
		else:
			_tracking = false
			_apply_sweep(delta)
		# The alarm re-arms on the authored reset cadence measured from the
		# last SEEN frame (memory only spans 5 s of the 10 s window, so the
		# reset instant is unchanged from the pre-#94 behavior).
		_no_target_sec += delta
		_release_alarm_if_reset()
	_update_light_state()


## Sight origin (Cycle-5 T06-03): authored PointOfViewBackwardOffset
## (50 cm) shifts the origin BEHIND the node along -forward (TAT.hpp:2026);
## the height is the UNVERIFIED 0.6 m default (see var doc). Mirrors
## alarm_eye 06-101, where pov_backward_m was likewise misread as a height.
## Steam: FTATPerEscalationLevelSettings::PointOfViewBackwardOffset (TAT.hpp:2026); origin
## composition is port glue (height UNVERIFIED per doc above)
func _sight_origin() -> Vector3:
	return global_position - forward_direction() * pov_backward_m \
		+ Vector3.UP * sight_origin_height_m


## Raise the authored security alarm once per detection streak.
## Steam: BP_SecurityTurret alarm path + ATATVisionPerceptionDevice alarm state
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json); raise-once driver is port
## glue
func _raise_alarm() -> void:
	alarm_raised = true
	alarm_count += 1
	NoiseBus.emit_noise(global_position, ALARM_STIM_RANGE_M, self, ALARM_STIM_TAG)
	_play_one_shot(CUE_ALERT, "_last_alert_cue")
	turret_alarmed.emit(self)


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func alarm_active() -> bool:
	return alarm_raised


## Public detection seam used by the suite (and by tick): range, half-FOV and
## an unobstructed LOS ray on mask 1|2|4|8 excluding the target.
## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func can_see(target: Node3D) -> bool:
	if target == null:
		return false
	var from: Vector3 = _sight_origin()
	var aim: Vector3 = Geometry.body_aim_point(target)
	var to_target: Vector3 = aim - from
	var distance: float = to_target.length()
	if distance <= 0.0001 or distance > sight_m:
		return false
	# Authored NearClippingRadius (150 cm): inside the near clip the turret
	# is blind however centred the target (mirror of alarm_eye 06-100i).
	if distance < near_clip_m:
		return false
	var fwd: Vector3 = forward_direction()
	var angle_deg: float = rad_to_deg(fwd.angle_to(to_target / distance))
	if angle_deg > half_fov_deg + 0.0001:
		return false
	# #364 (KF041-KF042): an active smoke volume breaks the sightline,
	# mirroring the GuardAI is_blocked_by_smoke gate (mission group).
	if is_inside_tree():
		var mission: Node = get_tree().get_first_node_in_group("mission")
		if mission != null and mission.has_method("is_blocked_by_smoke"):
			if bool(mission.call("is_blocked_by_smoke", from, aim)):
				return false
	return _has_los(target, from, aim)


## Authored reset_seconds (10 s): the alarm state re-arms after the turret
## has had no target for that long.
## Port-only: reset_seconds re-arm timer over port alarm state; authored reset value per doc above,
## timer glue is port
func _release_alarm_if_reset() -> void:
	if _no_target_sec >= reset_seconds:
		_alarm_hold = 0.0
		alarm_raised = false


## Adopt the loader's per-instance authored SM_TurretHead mesh as the visible
## rotating head. The original parent/world transform are recorded so
## release_turret_head() can hand the mesh back on teardown.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func adopt_turret_head(head: Node3D) -> void:
	if head == null or not is_instance_valid(head):
		return
	if _head_adopted:
		release_turret_head()
	if _head != null and is_instance_valid(_head) and _head != head:
		_head.free()
		_head = null
	_head_original_parent = head.get_parent()
	_head_base_xform = head.global_transform
	var world_xform: Transform3D = head.global_transform
	if head.get_parent() != null:
		head.get_parent().remove_child(head)
	add_child(head)
	head.global_transform = world_xform
	_head = head
	_head.name = "TurretHead"
	_head_adopted = true
	_parent_head_under_pivot(_head)


## Hand the adopted authored head back to the level batch (mirror of the
## beam-card release). Restores the recorded parent/world transform and
## recreates the GLB fallback so the device keeps a visible head.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func release_turret_head() -> void:
	if not _head_adopted:
		return
	_head_adopted = false
	var head: Node3D = _head
	_head = null
	# #36: the pitch pivot dies with the adoption; the fallback head rebuilds
	# a fresh one. Detach the head FIRST (freeing the pivot would cascade to
	# it), then free the pivot. The lamp returns to the node with the head out.
	if _head_pivot != null and is_instance_valid(_head_pivot):
		if head != null and is_instance_valid(head) and head.get_parent() == _head_pivot:
			_head_pivot.remove_child(head)
		if _lamp != null and is_instance_valid(_lamp) and _lamp.get_parent() == _head_pivot:
			var lamp_global0: Transform3D = _lamp.global_transform
			_head_pivot.remove_child(_lamp)
			add_child(_lamp)
			_lamp.global_transform = lamp_global0
		_head_pivot.free()
		_head_pivot = null
	var home: Node = _head_original_parent
	_head_original_parent = null
	var base_xform: Transform3D = _head_base_xform
	_head_base_xform = Transform3D.IDENTITY
	if head != null and is_instance_valid(head):
		if head.get_parent() != null:
			head.get_parent().remove_child(head)
		if home != null and is_instance_valid(home):
			home.add_child(head)
			head.global_transform = base_xform
		else:
			head.free()
	_ensure_fallback_head()


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func has_turret_head() -> bool:
	return _head_adopted and _head != null and is_instance_valid(_head)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func forward_direction() -> Vector3:
	# Yaw lives on the node; gun elevation lives on the head pivot (#36/#38),
	# so forward is the pivot +X when a head is parented, else the node +X.
	# _swivel_offset_rad() is the sweep SOURCE _apply_sweep() writes; adding
	# it here as well would double-apply.
	var src: Transform3D = global_transform
	if _head_pivot != null and is_instance_valid(_head_pivot):
		src = _head_pivot.global_transform
	var fwd: Vector3 = src.basis.x
	return fwd.normalized() if fwd.length_squared() > 0.5 else Vector3.RIGHT


## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings SwivelSeconds (TAT.hpp:4162);
## trapezoid offset math is port glue
func _swivel_offset_rad() -> float:
	var amp: float = deg_to_rad(swivel_angle_deg * 0.5)
	var offset: float = 0.0
	if swivel_type.find("ThreeSixty") >= 0:
		if swivel_seconds > 0.0:
			var period: float = swivel_seconds
			var angle: float = fmod(_time * TAU / period, TAU)
			offset = -angle if swivel_type.find("CounterClockwise") >= 0 else angle
	elif swivel_seconds > 0.0 and amp > 0.0:
		# Authored trapezoid patrol (#120): linear sweeps with a dwell at each
		# end of travel. swivel_seconds is the one-way traverse (-amp -> +amp);
		# the cycle opens with a +amp dwell so the virgin pose holds (the #94
		# probe pins yaw ~+22.5 deg at 0.25 s on the 45 deg/1 s/pause 1 s
		# 90-variant). A zero pause collapses to a triangle; a zero
		# travel/amp row is static.
		var travel: float = maxf(swivel_seconds, 0.001)
		var pause: float = maxf(swivel_pause_seconds, 0.0)
		var cycle: float = 2.0 * travel + 2.0 * pause
		if cycle > 0.0:
			var t: float = fmod(_time, cycle)
			if t < pause:
				offset = amp
			elif t < pause + travel:
				offset = amp - 2.0 * amp * ((t - pause) / travel)
			elif t < 2.0 * pause + travel:
				offset = -amp
			else:
				offset = -amp + 2.0 * amp * ((t - 2.0 * pause - travel) / travel)
	return offset


## Capture the authored spawn yaw on the first tick. configure() runs before
## device_layer sets node.transform, so the base cannot be read there.
## Port-only: first-tick spawn-yaw capture (configure runs pre-transform per doc above); no shipped
## UFunction verified
func _init_base_yaw() -> void:
	if _base_yaw_init:
		return
	_base_yaw_init = true
	_base_yaw = rotation.y


## Idle sweep: write the authored swivel angle onto the node rotation so the
## spotlight visibly sweeps. A zero-second non-360 row keeps its authored
## static pose (rotation returns to base). When tracking just dropped, the gun
## eases from the last tracking yaw back to the trapezoid over the authored
## swivel_reset_seconds (#120 FullyReset) instead of snapping.
## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings SwivelResetTime (TAT.hpp:4164);
## sweep/resume-blend driver is port glue
func _apply_sweep(delta: float) -> void:
	var target_yaw: float = _base_yaw + _swivel_offset_rad()
	if _was_tracking:
		_was_tracking = false
		_resume_from_yaw = rotation.y
		_resume_t = 0.0
	if swivel_reset_seconds > 0.0 and _resume_t < swivel_reset_seconds:
		var k: float = clampf(_resume_t / maxf(swivel_reset_seconds, 0.001), 0.0, 1.0)
		rotation.y = lerpf(_resume_from_yaw, target_yaw, k)
		_resume_t += delta
	else:
		rotation.y = target_yaw
		_resume_t = swivel_reset_seconds
	# Patrol pose is level: ease any tracking elevation back out (#36).
	if _head_pivot != null and is_instance_valid(_head_pivot):
		if _resume_t < swivel_reset_seconds:
			var eased: float = lerpf(_head_pivot.rotation.z, 0.0, clampf(delta * 3.0, 0.0, 1.0))
			_head_pivot.rotation = Vector3(0.0, 0.0, eased)
		else:
			_head_pivot.rotation = Vector3.ZERO
	_update_spot_aim()


## Tracking: aim the node (gun + spot) at a seen or recently seen point,
## clamped to the authored sweep arc (a 360 variant rotates freely). The 30
## deg off-axis re-acquisition in #94 works because the gun follows the
## player back inside the 15 deg half-FOV instead of staring dead-ahead.
## #36/#38: gun elevation clamp. The reference turret never pitches its
## body; the head gun elevates modestly about its swivel centre. 45 deg
## covers point-blank depression without swinging the housing through the
## base (the #370 node-pitch failure this replaces).
const HEAD_PITCH_CLAMP_RAD: float = 0.7853981853071796


## Authored target leading (`_targetLeadingAmount` 0.33, BP CDO): shift the
## aim point toward the target's motion by `amount * (distance /
## projectile_speed) * velocity` -- the intercept fraction of one projectile
## flight. A stationary/null-velocity/no-projectile-speed target is unchanged.
## Steam: ATATSecurityTurret::_targetLeadingAmount (TAT.hpp:6075) / GetProjectileVelocityForTarget
## (TAT.hpp:6080); lead-point math is port glue
func _lead_point(point: Vector3) -> Vector3:
	if projectile_speed_m_s <= 0.0 or target_leading_amount == 0.0:
		return point
	var target: Node3D = player if player != null and is_instance_valid(player) else _resolve_player()
	if target == null:
		return point
	var vel_v: Variant = target.get("velocity")
	if not (vel_v is Vector3):
		return point
	var vel: Vector3 = vel_v as Vector3
	if vel.length_squared() < 0.000001:
		return point
	var flight_s: float = global_position.distance_to(point) / projectile_speed_m_s
	return point + vel * (target_leading_amount * flight_s)


## Port-only: Godot node yaw/pitch aim writer toward _lead_point; shipped aim is UE component
## rotation, no aim UFunction verified
func _aim_at(point: Vector3) -> void:
	var to: Vector3 = _lead_point(point) - global_position
	if to.length_squared() < 0.000001:
		return
	# Pitch = asin(dir.y) aims the gun at elevated/depressed targets, but it
	# is applied to the HEAD PIVOT only (#36/#38): the device node carries
	# yaw alone so base/skirt/legs stay vertical (KF050/KF051).
	var pitch: float = clampf(
		asin(clampf(to.y / to.length(), -1.0, 1.0)),
		-HEAD_PITCH_CLAMP_RAD, HEAD_PITCH_CLAMP_RAD)
	to.y = 0.0
	if to.length_squared() < 0.000001:
		# Target (near-)directly overhead/underfoot: keep the last yaw,
		# apply the gun pitch only.
		_apply_head_pitch(pitch)
		_update_spot_aim()
		return
	rotation.y = _clamp_sweep_yaw(atan2(-to.z, to.x))
	_apply_head_pitch(pitch)
	_update_spot_aim()


## Port-only: Godot head-pivot pitch writer; shipped elevation is BP_SecurityTurret
## PitchMin/PitchMax-constrained component rotation, writer is port glue
func _apply_head_pitch(pitch: float) -> void:
	if _head_pivot != null and is_instance_valid(_head_pivot):
		# Full-vector set: the pivot's local Euler may carry a yaw-compensation
		# residue from adoption; pitch must be the only local rotation.
		_head_pivot.rotation = Vector3(0.0, 0.0, pitch)


## Port-only: Godot spotlight aim writer following node rotation (header #94); no shipped spot-aim
## UFunction verified
func _update_spot_aim() -> void:
	if _spot == null or not is_inside_tree():
		return
	var fwd: Vector3 = forward_direction()
	if fwd.length_squared() < 0.5:
		fwd = Vector3.RIGHT
	fwd = fwd.normalized()
	var up: Vector3 = Vector3.UP if absf(fwd.dot(Vector3.UP)) < 0.99 else Vector3.FORWARD
	# #36/#39: the muzzle sits on the pitching head, not the node origin, so
	# the spot/cone apex tracks the gun instead of stranding at the base.
	var muzzle: Vector3
	if _head_pivot != null and is_instance_valid(_head_pivot):
		muzzle = _head_pivot.global_transform * SPOT_OFFSET_M
	else:
		muzzle = global_position + fwd * SPOT_OFFSET_M.x + Vector3.UP * SPOT_OFFSET_M.y
	_spot.global_transform = Transform3D(Basis.looking_at(fwd, up), muzzle)
	# 06-17: no SearchCone is built (_cone stays null); this guard keeps the
	# aim write inert for any cone poked in externally.
	if _cone != null and is_instance_valid(_cone):
		var x_axis: Vector3 = up.cross(fwd).normalized()
		var z_axis: Vector3 = x_axis.cross(fwd).normalized()
		if x_axis.length() < 0.5 or z_axis.length() < 0.5:
			x_axis = Vector3.RIGHT
			z_axis = Vector3.FORWARD
		_cone.global_transform = Transform3D(
			Basis(x_axis, fwd, z_axis),
			muzzle + fwd * (sight_m * 0.5),
		)


## Steam: BP_SecurityTurret_360 continuous-rotation variant
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret_360.json); clamp predicate is
## port glue
func _clamp_sweep_yaw(want: float) -> float:
	if swivel_type.find("ThreeSixty") >= 0:
		return want
	var amp: float = deg_to_rad(swivel_angle_deg * 0.5)
	var clamped: float = clampf(want, _base_yaw - amp, _base_yaw + amp)
	# Authored tracking yaw restriction (110 deg CDO): the aim yaw may not
	# leave the +-110 deg cone about the base yaw. Intersection with the
	# sweep arc above (the 45/90/180 variants author narrower arcs; this
	# leg binds only where the sweep arc is wider than the restriction).
	var restriction_rad: float = deg_to_rad(tracking_yaw_restriction_deg)
	return clampf(clamped, _base_yaw - restriction_rad, _base_yaw + restriction_rad)


## Camera lamp state: the lens lamp follows the trap switch state (alive +
## on + powered: D1E4FF idle patrol hue, port security crimson once alarmed,
## authored black 00000000 when off/dead/unpowered). The real SpotLight3D is
## additionally gated on awake (the 60 m device cull): 229 always-on
## spotlights would blow the per-room light budget, and a spot pool is
## sub-perceptual beyond its 11 m range, so the cull pop is invisible while
## the lamp stays readable at distance.
## Port-only: Godot lamp/spot colour+energy state writer (graded states per body cite); authored
## lamp cone/colour per header, writer is port glue
func _update_light_state() -> void:
	var switched: bool = alive and is_on and (not power_required or _powered)
	# Swarm #37 (authored shape): graded device states drive colour select +
	# flicker. Spot keeps authored D1E4FF in every state (KF051 red is
	# bulb-localized); only the lens lamp shifts crimson on triggered, and
	# flickers in suspicious grade (alarm_delay pending, not yet raised).
	# 06-66: Triggered := alarm_raised only (UE UpdateLightColor Triggered=3);
	# Warning := alarm_delay pending while seen (_alarm_hold>0). Folding
	# _tracking into triggered made Warning unreachable while seen.
	var triggered: bool = switched and alarm_raised
	var suspicious: bool = switched and not alarm_raised and _alarm_hold > 0.0
	if _spot != null:
		_spot.light_energy = SPOT_ENERGY if (switched and awake) else 0.0
		_spot.light_color = SPOT_COLOR
	# 06-17: no SearchCone is built; null-guarded so a poked-in cone still
	# tracks switched/awake visibility.
	if _cone != null and is_instance_valid(_cone):
		_cone.visible = switched and awake
	if _cone_mat != null:
		# No authored cone colour exists (VolumetricScatteringIntensity 0.0,
		# 06-17); the poke-safety cone keeps the authored spot colour.
		_cone_mat.set_shader_parameter("beam_color", SPOT_COLOR)
	if _lamp_mat == null:
		return
	if not switched:
		_lamp_mat.albedo_color = LAMP_OFF_COLOR
		_lamp_mat.emission = LAMP_OFF_COLOR
		_lamp_mat.emission_energy_multiplier = 0.0
	elif triggered:
		# Authored Triggered: red (0.961,0.153,0.145), flicker 0.1 s binary.
		_lamp_mat.albedo_color = LAMP_COLOR_TRIGGERED
		_lamp_mat.emission = LAMP_COLOR_TRIGGERED
		var ph_t: float = fmod(_time, FLICKER_INTERVAL_TRIGGERED_S * 2.0)
		_lamp_mat.emission_energy_multiplier = FLICKER_DIM if ph_t < FLICKER_INTERVAL_TRIGGERED_S else 1.0
	elif suspicious:
		# Authored Warning: amber (1.0,0.749,0.125), flicker 0.2 s binary.
		_lamp_mat.albedo_color = LAMP_COLOR_WARNING
		_lamp_mat.emission = LAMP_COLOR_WARNING
		var ph: float = fmod(_time, FLICKER_INTERVAL_WARNING_S * 2.0)
		_lamp_mat.emission_energy_multiplier = FLICKER_DIM if ph < FLICKER_INTERVAL_WARNING_S else 1.0
	elif friendly_detected:
		# Authored DetectedFriendly: green (0,0.875,0), steady (interval 0.0).
		_lamp_mat.albedo_color = LAMP_COLOR_FRIENDLY
		_lamp_mat.emission = LAMP_COLOR_FRIENDLY
		_lamp_mat.emission_energy_multiplier = 1.0
	else:
		# Authored Normal steady (interval 0.0): warm normal colour.
		_lamp_mat.albedo_color = LAMP_COLOR_NORMAL
		_lamp_mat.emission = LAMP_COLOR_NORMAL
		_lamp_mat.emission_energy_multiplier = 1.0


## Port-only: Godot raycast LOS predicate; shipped perception is UE trace/sense, no turret LOS
## UFunction verified
func _has_los(target: Node3D, from: Vector3, to: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return true
	var exclusions: Array[RID] = []
	if target is CollisionObject3D:
		exclusions.append((target as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 4 | 8, exclusions)
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty()


## Steam: BP_SecurityTurret + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json); projectile spawn driver
## is port glue
func _fire() -> void:
	var fwd: Vector3 = forward_direction()
	# Swarm #36/#39 residual: projectiles/flash leave from the same HeadPivot
	# muzzle the spot/cone use, not the node origin.
	var origin: Vector3
	if _head_pivot != null and is_instance_valid(_head_pivot):
		origin = _head_pivot.global_transform * SPOT_OFFSET_M + fwd * 0.4
	else:
		origin = global_position + fwd * 0.4 + Vector3.UP * 0.2
	var projectile: Node = ProjectileScript.new()
	projectile.call(
		"configure",
		origin,
		fwd,
		projectile_speed_m_s,
		projectile_damage,
		projectile_life_s,
		self,
	)
	var host: Node = get_parent()
	if host == null:
		host = self
	host.add_child(projectile)
	projectile.set("global_position", origin)
	shots_fired += 1
	last_projectile = projectile
	last_vfx_request = "NS_SecurityTurret_Shooting"
	if vfx_requests.size() >= 64:
		vfx_requests.pop_front()
	vfx_requests.append("NS_SecurityTurret_Shooting")
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null and VfxManagerRef.has_method("record_vfx_request"):
		VfxManagerRef.call("record_vfx_request", "NS_SecurityTurret_Shooting")
	if VfxManagerRef != null:
		var muzzle_pos: Vector3 = origin
		if VfxManagerRef.has_method("spawn_muzzle_flash"):
			VfxManagerRef.call("spawn_muzzle_flash", self, muzzle_pos, fwd)
		# H2-2: NO per-shot cyan arc. It was invented (fire_vfx.binding=
		# "unplaced"; KF053 cyan is the guard baton strike). The KF051
		# muzzle flash above is the authored per-shot cue and stays.
	if _spot != null:
		var base_energy: float = _spot.light_energy
		_spot.light_energy = SPOT_ENERGY + 8.0
		var tree: SceneTree = get_tree()
		if tree != null:
			tree.create_timer(0.12).timeout.connect(func():
				if is_instance_valid(_spot):
					_spot.light_energy = base_energy
			)
	# Authored WarningEvent: every shot beeps (CDO Play_Obj_SecurityTurret_
	# Suspicious_Beeps); the alarm streak plays the TriggeredEvent alert.
	_play_one_shot(CUE_BEEPS, "_last_beeps_cue")
	turret_fired.emit(self, projectile)


## Steam: BP_SecurityTurret_C + GA_SecurityTurret_Fire
## (extracted/json/Gameplay/Traps/Turrets/BP_SecurityTurret.json;
## extracted/json/Gameplay/Traps/Turrets/GA_SecurityTurret_Fire.json)
func take_damage(amount: float, _source: String = "") -> void:
	if amount <= 0.0 or not alive:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		alive = false
		is_on = false
		_tracking = false
		_alarm_hold = 0.0
		alarm_raised = false
		_stop_alive_loop()
		# A5-01/02: destruction switches on the authored Destruction system
		# (478 placed instances); a dead turret never comes back.
		var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
		if VfxManagerRef != null and VfxManagerRef.has_method("request_niagara_system"):
			VfxManagerRef.call(
				"request_niagara_system",
				"NS_SecurityTurret_Destruction",
				self,
				global_position,
			)
	_update_light_state()


## Authored alive loop (CDO OnEvent Play_Obj_SecurityTurret_Alive_Loop):
## position-keyed sustained like alarm_eye's alarm_loop; started on the first
## live tick and on activation, stopped on death/disable/teardown.
## Steam: Play_Obj_SecurityTurret_Alive_Loop
## (extracted/json/Audio/Events/Objects/SecurityTurret/Play_Obj_SecurityTurret_Alive_Loop.json);
## start-once driver is port glue
func _ensure_alive_loop() -> void:
	if _alive_loop_started:
		return
	_last_alive_cue = CUE_ALIVE_LOOP
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
	if am == null or not am.has_method("play_cue"):
		return
	var pos: Variant = global_position if is_inside_tree() else null
	am.call("play_cue", CUE_ALIVE_LOOP, pos)
	_alive_loop_pos = global_position
	_alive_loop_started = true


## Steam: Stop_Obj_SecurityTurret_Alive_Loop
## (extracted/json/Audio/Events/Objects/SecurityTurret/Stop_Obj_SecurityTurret_Alive_Loop.json);
## stop driver is port glue
func _stop_alive_loop() -> void:
	if not _alive_loop_started:
		return
	_alive_loop_started = false
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
	if am == null or not am.has_method("stop_cue"):
		return
	am.call("stop_cue", CUE_ALIVE_LOOP, _alive_loop_pos)


## Best-effort one-shot (lantern precedent): the request is recorded even with
## no AudioManager so the probe pins edges without audio hardware.
## Port-only: best-effort one-shot audio request recorder (lantern precedent per doc above);
## AudioManager is ANN2-A, request glue is port
func _play_one_shot(cue: String, field: String) -> void:
	set(field, cue)
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
	if am == null or not am.has_method("play_cue"):
		return
	var pos: Variant = global_position if is_inside_tree() else null
	am.call("play_cue", cue, pos)


## Port-only: Godot teardown stopping the alive loop; no shipped UFunction counterpart
func _exit_tree() -> void:
	_stop_alive_loop()


## Port-only: player node resolver (set_player cache / group lookup); no shipped UFunction
## counterpart verified
func _resolve_player() -> Node3D:
	if player != null and is_instance_valid(player):
		return player
	if not is_inside_tree():
		return null
	var found: Node = get_tree().get_first_node_in_group("player")
	if found is Node3D:
		player = found as Node3D
		return player
	return null
