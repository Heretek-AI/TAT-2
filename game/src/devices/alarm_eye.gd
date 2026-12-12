extends Node3D
## Authored magic alarm eye / security camera (BP_MagicAlarm*_C).
##
## Sight/lose/FOV and swivel come from the merged variant metric in
## stats.family_defaults.alarm_eye.variants[class]; per-instance _swivel*
## overrides win. The instance's OuterConeAngle/InnerConeAngle/LightRange are
## the authored spotlight cone (visual), not the TATAISenseConfig_Sight
## perception half-angle, so detection uses the variant metric instead. The
## alarm delay is the authored per-variant base (2.0 s, or 0.25 s on the FTUE
## eye) times the authored difficulty multiplier 1.0 / 0.5 / 0.1. On expiry it
## emits the authored AI.Stim.Hearing.SecurityDevice.Alarm.Triggered stimulus
## (Heavy, 2500 cm — DT_HearingStimProperties Rows.SecurityDeviceTriggeredCamera)
## through NoiseBus (06-43/06-102, replacing the legacy guard_alert shout, so
## guards take the HeavyStim claim_hearing cap and civilians hear it), and
## repeats it every AlarmStimRepeatDelay (10.0 s authored) while sight holds.
## On suspicion/alarm the eye tracks: the node yaws toward the target
## completing in _timeToFullyRotateCameraToLookAtTarget (1.0 s authored,
## 06-93) within the ±110 deg tracking yaw restriction, then blends back
## to patrol over SwivelResetTime (06-97). Difficulty swivel seconds/pause
## scale by _difficultyToSwivelSettingsMap multipliers (06-95).
##
## Authored breakable health (C8, dump-verified): BP_MagicAlarm [65]
## _maxHealth {Value:5, Curve:CT_Prop_Breakables/Defense_Small} evaluates to
## the constant 10.0, so the effective authored max is 10.0. configure()
## reads the producer-emitted `breakable` record when present; the counted
## fallback is the same authored 10.0 (pre-C8 50 was falsified on either
## reading, audit3_devices.md §2). A cheap emissive flash marks the alarm;
## the authored camera mesh itself is level geometry and is never duplicated.

signal alarm_triggered(source: Node)
signal power_state_changed(on: bool)

const Geometry := preload("res://src/devices/device_geometry.gd")
const ALARM_LOUDNESS_M: float = 25.0
## Authored stim tag (DT_HearingStimProperties Rows.SecurityDeviceTriggeredCamera,
## Heavy, MaxRange 2500 cm; the same tag security_turret.gd emits). 06-43/06-102:
## replaces the legacy "guard_alert" shout path — guards now route through
## claim_hearing Heavy policy (cap 2) and civilians hear it as neutrals.
## ALARM_LOUDNESS_M is kept for the NoiseBus call shape; the stim MaxRange governs.
const ALARM_TAG: String = "AI.Stim.Hearing.SecurityDevice.Alarm.Triggered"
## Authored fallback (C8): curve-effective Defense_Small = 10.0
## (BP_MagicAlarm.json[65] _maxHealth {Value:5, Curve:Defense_Small}).
const FALLBACK_HEALTH: float = 10.0
## Authored consumer defaults (BP_MagicAlarm [2] Properties). The producer does
## not emit these rows yet (06-94, Wave3/Lead01), so configure() reads them from
## params/metric when present and falls back to these authored values:
## _timeToFullyRotateCameraToLookAtTarget=1.0 s (06-93),
## _trackingAngleRestrictionYaw=110.0 deg (_trackingRestrictions=22, bitmask
## semantics not in the dumps — only the yaw angle is honoured),
## AlarmStimRepeatDelay=10.0 s (06-102), NearClippingRadius=150 cm (06-100).
const DEFAULT_ROTATE_TO_TARGET_SECONDS: float = 1.0
const DEFAULT_TRACKING_YAW_RESTRICTION_DEG: float = 110.0
const DEFAULT_ALARM_REPEAT_DELAY_SECONDS: float = 10.0
const DEFAULT_NEAR_CLIP_M: float = 1.5
## 06-101 UNVERIFIED: the authored viewpoint height (_eyesViewpointComponent,
## TAT.hpp:6817) is not in the dumps; 1.0 m is retained from the prior
## pov_backward_m read, which was a backward offset (TAT.hpp:2026), not a height.
const DEFAULT_SIGHT_ORIGIN_HEIGHT_M: float = 1.0

var device_id: String = ""
var family: String = "alarm_eye"
var class_name_hint: String = ""
var params: Dictionary = {}
var variant: String = "base"
var sight_m: float = 25.0
var lose_sight_m: float = 30.0
var half_fov_deg: float = 10.0
## Sight origin height above the node (06-101). The variant metric's
## pov_backward_m row (1.0 m) is PointOfViewBackwardOffset — a BACKWARD offset
## (TAT.hpp:2026), not a height — and is no longer read as one. A metric
## sight_origin_height_m row wins when produced; until then the height is the
## UNVERIFIED DEFAULT_SIGHT_ORIGIN_HEIGHT_M (the coincident prior value).
var sight_origin_height_m: float = DEFAULT_SIGHT_ORIGIN_HEIGHT_M
var alarm_base_seconds: float = 2.0
var alarm_delay_s: float = 2.0
## Authored visual cone/range for the alarm-eye spotlight (OuterConeAngle,
## AttenuationRadius in UE cm). Used by the KF29 crimson alarm wash.
var cone_deg: float = 15.0
var light_range_m: float = 15.33
## 06-93/06-97/06-100/06-102 authored scalars (BP_MagicAlarm [2] /
## TATAISenseConfig_Sight NearClippingRadius=150cm / AlarmStimRepeatDelay).
## Declarations restored by Lead 06 finalize (formatter drop ate the block;
## configure()/tick() already read these names).
var near_clip_m: float = 1.5
var rotate_to_target_seconds: float = 1.0
var tracking_yaw_restriction_deg: float = 110.0
var alarm_repeat_delay_s: float = 10.0
var swivel_reset_seconds: float = 1.0
var swivel_angle_deg: float = 45.0
var swivel_seconds: float = 10.0
var swivel_pause_seconds: float = 2.0
var health: float = FALLBACK_HEALTH
var max_health: float = FALLBACK_HEALTH
var player: Node3D = null
var action_targets: Array = []
var awake: bool = true
var alive: bool = true
var power_source: Node = null
var power_required: bool = false
var alarms: int = 0
var _powered: bool = true
var _seen_seconds: float = 0.0
## 06-102: seconds since the last authored alarm stim emission while alarmed.
var _alarm_repeat_timer: float = 0.0
var _time: float = 0.0
## Sprint Wave-3 W2 (audit 06 P1): the eye NODE rotates with the sweep
## (turret _apply_sweep pattern). _forward() already composes the offset
## into the detection basis, so detection math is unchanged; the visible
## sweep now follows it instead of being invisible.
var _base_yaw: float = 0.0
var _alarmed: bool = false
## 06-93 tracking state (turret _aim_at/_apply_sweep shape): while _tracking,
## _forward() composes _track_offset_rad instead of the sweep offset, so the
## detection basis and the node yaw stay the same vector. _track_from is the
## offset at track start; the blend completes in rotate_to_target_seconds
## (linear, shortest arc, easing curve UNVERIFIED — no bytecode in the dump).
var _tracking: bool = false
var _track_offset_rad: float = 0.0
var _track_from: float = 0.0
var _track_to: float = 0.0
var _track_t: float = 0.0
## 06-97 return-to-patrol blend (turret _resume_from/_resume_t pattern):
## after sight loss the tracked offset eases back to the live sweep offset
## over swivel_reset_seconds instead of snapping.
var _resuming: bool = false
var _resume_from: float = 0.0
var _resume_t: float = 0.0
## STILL_UNVERIFIED (HL-3): the Kismet lockdown alarm holds longer than the
## camera's 2 s sight reset, so the crimson wash survives the stair ascent
## (KF29 shows it 03:38.20-03:39.60). Closer EXECUTED (W-2): TatDump
## BP_MagicAlarm authors SwivelResetTime 2.0/1.0/1.0 and
## AlarmStimRepeatDelay 10.0 -- no 6.0 s hold row. Named closer: TatDump
## BP_MagicAlarm hold-timer graph (KF29 frame leg secondary). Cleared by
## reset_alarm().
var _alarm_hold_seconds: float = 0.0
var _flash: MeshInstance3D = null
var _flash_mat: StandardMaterial3D = null
var _built: bool = false
## Significance tick cadence (native recovery lane): authored
## _significanceThresholds (BP_MagicAlarm[2], identical in BP_SecurityTurret[4])
## band the perception tick by viewer distance.
var _sig_accum: float = 0.0
var _sig_started: bool = false
## W5D: this eye's sustained alarm_loop handle (cue|position), so a reset or
## teardown stops only its own loop and not another camera's.
var _alarm_loop_pos: Vector3 = Vector3.ZERO
var _alarm_loop_started: bool = false


## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "alarm_eye"))
	class_name_hint = str(rec.get("class", ""))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	var variants: Dictionary = defaults.get("variants", {}) as Dictionary
	var variant_def: Dictionary = variants.get(class_name_hint, {}) as Dictionary
	var variant_metric: Dictionary = variant_def.get("metric", {}) as Dictionary
	variant = str(params.get("variant", variant_def.get("variant", "base")))
	sight_m = float(variant_metric.get("sight_m", 25.0))
	lose_sight_m = float(variant_metric.get("lose_sight_m", 30.0))
	half_fov_deg = float(variant_metric.get("half_fov_deg", 10.0))
	# 06-101: sight_origin_height_m only — pov_backward_m is a backward POV
	# offset (TAT.hpp:2026), NOT a height, and is no longer read as one. The
	# UNVERIFIED 1.0 m default stands until the viewpoint height is dumped.
	sight_origin_height_m = _float_from_sources(
		[variant_metric, metric], ["sight_origin_height_m"], DEFAULT_SIGHT_ORIGIN_HEIGHT_M)
	# 06-100(i) authored NearClippingRadius (150 cm; emitted as near_clip_m in
	# every variant metric today) and the 06-93/06-102 rows the producer does
	# not emit yet (06-94) — params/metric win, authored consts otherwise.
	near_clip_m = _float_from_sources(
		[variant_metric, metric], ["near_clip_m"], DEFAULT_NEAR_CLIP_M)
	rotate_to_target_seconds = _float_from_sources(
		[params, variant_metric, metric],
		[
			"_timeToFullyRotateCameraToLookAtTarget",
			"rotate_to_target_seconds",
			"tracking_rotate_seconds",
		],
		DEFAULT_ROTATE_TO_TARGET_SECONDS)
	tracking_yaw_restriction_deg = _float_from_sources(
		[params, variant_metric, metric],
		["_trackingAngleRestrictionYaw", "tracking_angle_restriction_yaw_deg"],
		DEFAULT_TRACKING_YAW_RESTRICTION_DEG)
	alarm_repeat_delay_s = _float_from_sources(
		[params, variant_metric, metric],
		["AlarmStimRepeatDelay", "alarm_repeat_delay_seconds"],
		DEFAULT_ALARM_REPEAT_DELAY_SECONDS)
	# Authored spotlight cone/range (visual, not the perception half-angle).
	var cone_v: Variant = params.get("OuterConeAngle", null)
	if cone_v is float or cone_v is int:
		cone_deg = float(cone_v)
	var range_cm_v: Variant = params.get("AttenuationRadius", params.get("LightRange", null))
	if range_cm_v is float or range_cm_v is int:
		light_range_m = maxf(float(range_cm_v) * 0.01, 0.5)
	swivel_angle_deg = _param_or_metric(
		"_swivelAngle",
		"swivel_angle_deg",
		variant_metric,
		float(metric.get("swivel_angle_deg", 45.0)),
	)
	swivel_seconds = _param_or_metric(
		"_swivelSeconds",
		"swivel_seconds",
		variant_metric,
		float(metric.get("swivel_seconds", 10.0)),
	)
	# Authored variant-root pause (#120): every alarm variant authors
	# `_swivelPauseSeconds = 3.0` at the variant root (BP_MagicAlarm_C and the
	# Long/ShortRange rows), but the variant metric carries no swivel rows, so
	# _param_or_metric falls through to the family 2.0 s Normal row. Prefer the
	# variant root after per-instance params, before the family fallback.
	var pause_root: float = float(variant_def.get("_swivelPauseSeconds", variant_metric.get("swivel_pause_seconds", metric.get("swivel_pause_seconds", 2.0))))
	if params.has("_swivelPauseSeconds"):
		var pv: Variant = params.get("_swivelPauseSeconds")
		if pv is float or pv is int:
			pause_root = float(pv)
	swivel_pause_seconds = pause_root
	# 06-95 authored difficulty swivel scaling (BP_MagicAlarm [2]
	# _difficultyToSwivelSettingsMap, UseMultiplierInsteadOfSeconds=true):
	# swivel seconds 10.0 x 1.0/0.75/0.5, pause 3.0 x 1.0/0.66/0.33, reset row
	# 2.0/1.0/1.0 s. The producer emits the full map (variant root and family
	# level in devices_runtime.json); per-instance _swivelSeconds/
	# _swivelPauseSeconds overrides keep absolute precedence (no scaling).
	# _timeToFullyResetAfterTracking (TAT.hpp:6826) is not emitted today, so
	# the reset falls back to the difficulty row, then 1.0 s.
	var diff_for_swivel: int = difficulty_value if difficulty_value >= 0 else int(GameState.difficulty)
	var swivel_rows_v: Variant = variant_def.get("_difficultyToSwivelSettingsMap", null)
	if not (swivel_rows_v is Array):
		swivel_rows_v = defaults.get("_difficultyToSwivelSettingsMap", null)
	if not (swivel_rows_v is Array):
		swivel_rows_v = metric.get("_difficultyToSwivelSettingsMap", null)
	var swivel_row_value: Dictionary = {}
	if swivel_rows_v is Array and not (swivel_rows_v as Array).is_empty():
		var swivel_rows: Array = swivel_rows_v as Array
		var swivel_row_v: Variant = swivel_rows[clampi(diff_for_swivel - 1, 0, swivel_rows.size() - 1)]
		if swivel_row_v is Dictionary:
			var swivel_value_v: Variant = (swivel_row_v as Dictionary).get("Value", {})
			if swivel_value_v is Dictionary:
				swivel_row_value = swivel_value_v as Dictionary
	var reset_fallback: float = float(swivel_row_value.get("SwivelResetTime", 1.0))
	swivel_reset_seconds = _float_from_sources(
		[params, variant_metric, metric],
		["_timeToFullyResetAfterTracking", "swivel_reset_seconds"],
		reset_fallback)
	if not swivel_row_value.is_empty():
		var use_mult: bool = bool(swivel_row_value.get("UseMultiplierInsteadOfSeconds", true))
		if not params.has("_swivelSeconds"):
			if use_mult:
				swivel_seconds *= float(swivel_row_value.get("SwivelSecondsMultiplier", 1.0))
			elif swivel_row_value.has("SwivelSeconds"):
				swivel_seconds = float(swivel_row_value.get("SwivelSeconds"))
		if not params.has("_swivelPauseSeconds"):
			if use_mult:
				swivel_pause_seconds *= float(swivel_row_value.get("SwivelPauseSecondsMultiplier", 1.0))
			elif swivel_row_value.has("SwivelPauseSeconds"):
				swivel_pause_seconds = float(swivel_row_value.get("SwivelPauseSeconds"))
	else:
		# No map emitted: authored fallback multipliers (BP_MagicAlarm [2]).
		var swivel_mults: Array = [1.0, 0.75, 0.5]
		var pause_mults: Array = [1.0, 0.66, 0.33]
		var swivel_idx: int = clampi(diff_for_swivel - 1, 0, 2)
		if not params.has("_swivelSeconds"):
			swivel_seconds *= float(swivel_mults[swivel_idx])
		if not params.has("_swivelPauseSeconds"):
			swivel_pause_seconds *= float(pause_mults[swivel_idx])
	_tracking = false
	_resuming = false
	_track_offset_rad = 0.0
	_track_t = 0.0
	_resume_t = 0.0
	_alarm_repeat_timer = 0.0
	var delay_steps_v: Variant = metric.get(
		"alarm_delay_multipliers_by_difficulty",
		[1.0, 0.5, 0.1],
	)
	var delay_steps: Array = delay_steps_v as Array if delay_steps_v is Array else [1.0, 0.5, 0.1]
	var diff: int = difficulty_value if difficulty_value >= 0 else int(GameState.difficulty)
	var multiplier: float = float(delay_steps[clampi(diff - 1, 0, delay_steps.size() - 1)]) if not delay_steps.is_empty() else 1.0
	var fallback_delay: float = 2.0
	var family_delays_v: Variant = metric.get("alarm_delay_seconds_by_difficulty", [2.0])
	if family_delays_v is Array and not (family_delays_v as Array).is_empty():
		fallback_delay = float((family_delays_v as Array)[0])
	alarm_base_seconds = float(variant_metric.get("alarm_delay_seconds", fallback_delay))
	alarm_delay_s = maxf(alarm_base_seconds * multiplier, 0.0)
	# Authored breakable health (C8): per-record emitted `breakable` wins
	# (max_health = evaluated curve constant 10.0); absent/null record uses
	# the counted authored fallback (10.0) with one fail-loud warning.
	var breakable_v3: Variant = rec.get("breakable", {})
	var authored_health_e: float = FALLBACK_HEALTH
	var health_source_e: String = "fallback"
	if breakable_v3 is Dictionary:
		var brk_e: Dictionary = breakable_v3 as Dictionary
		var mh_e: Variant = brk_e.get("max_health", null)
		if mh_e is float or mh_e is int:
			authored_health_e = float(mh_e)
			health_source_e = "authored"
	if health_source_e == "fallback":
		push_warning(
			"[alarm_eye] %s: no authored breakable.max_health in record; counted fallback %.1f (authored Defense_Small curve)"
			% [device_id, FALLBACK_HEALTH])
	health = authored_health_e
	max_health = authored_health_e
	var power_v: Variant = rec.get("power", {})
	var power: Dictionary = power_v as Dictionary if power_v is Dictionary else {}
	var req_v: Variant = power.get("require", null)
	# Wave-3 power policy (H4-F1): ONLY an explicit require=true gates;
	# require=null is ungated. Alarm/noise CDOs author no require flag
	# (census: 181 alarm + 136 noise null-require records), detector CDOs
	# author true, turret/vault author false. See
	# tests/test_devices_power_defaults.gd.
	power_required = bool(req_v) if req_v is bool else false
	_build()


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


## First numeric value found across sources (in order) under any of keys;
## fallback when no source carries a numeric row. Used for the 06-93/06-95/
## 06-100/06-101/06-102 rows the producer emits only partially today.
## Port-only: first-numeric source scan over producer dicts; no shipped UFunction counterpart
## verified
func _float_from_sources(sources: Array, keys: Array, fallback: float) -> float:
	for src_v: Variant in sources:
		if not (src_v is Dictionary):
			continue
		var src: Dictionary = src_v as Dictionary
		for key_v: Variant in keys:
			var key: String = str(key_v)
			if src.has(key):
				var v: Variant = src.get(key)
				if v is float or v is int:
					return float(v)
	return fallback


## Port-only: Godot _ready group registration (devices/device_detector); shipped registration is
## BP_MagicAlarm component wiring, glue is port
func _ready() -> void:
	add_to_group("devices")
	add_to_group("device_detector")
	_base_yaw = rotation.y
	_build()


## Port-only: Godot node build (flash/spot) for BP_MagicAlarm_C; visual construction is port glue
func _build() -> void:
	if _built:
		return
	_built = true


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


## Port-only: power-state signal handler (device protocol seam, see configure annotations);
## authored state per BP_MagicAlarm State per header
func _on_power_changed(on: bool) -> void:
	_powered = on
	power_state_changed.emit(on)
	if power_required and not on:
		_seen_seconds = 0.0
		_alarm_repeat_timer = 0.0
		_end_tracking()


## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func can_trigger() -> bool:
	return alive and awake and (not power_required or _powered)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Authored significance band (BP_MagicAlarm[2] _significanceThresholds,
## identical in BP_SecurityTurret[4]): viewer-distance -> TickInterval
## seconds. No live camera (headless/unit paths) reads full rate 0.0.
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


## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func tick(delta: float) -> void:
	_time += delta
	# Significance cadence: sub-band ticks skip the perception pass (the
	# first tick in a far band always processes). Tracking/resume/seen
	# timers advance only on processed ticks.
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
	# Advance the 06-97 return-to-patrol blend (turret _resume_t pattern).
	if _resuming and not _tracking:
		_resume_t += delta
		if swivel_reset_seconds <= 0.0 or _resume_t >= swivel_reset_seconds:
			_resuming = false
	# Visible sweep/tracking: rotate the eye node onto the effective offset
	# (sweep, tracked yaw, or the resume blend). _forward() composes the SAME
	# effective offset from the _base_yaw basis, so detection and the visible
	# node yaw stay one vector (see _effective_offset_rad).
	_write_rotation()
	if _flash_mat != null:
		_flash_mat.emission_energy_multiplier = 1.5 + 1.0 * sin(_time * 18.0)
	if _alarm_hold_seconds > 0.0:
		_alarm_hold_seconds = maxf(0.0, _alarm_hold_seconds - delta)
	if not can_trigger():
		_seen_seconds = 0.0
		_end_tracking()
		return
	if _alarm_hold_seconds > 0.0:
		# Lockdown alarm hold: keep the crimson wash even when the camera's
		# perception cone has lost the player.
		return
	var target: Node3D = _resolve_player()
	if target == null:
		_seen_seconds = 0.0
		_end_tracking()
		_write_rotation()
		return
	if _sees(target):
		if _seen_seconds <= 0.0:
			# A5-03: first sighting switches on the authored Spotted system.
			_request_niagara("NS_SecurityEye_Spotted")
		_seen_seconds += delta
		# 06-93 Track mode: suspicion/alarm rotates the eye onto the target.
		_update_tracking(target, delta)
		if not _alarmed and _seen_seconds + 0.000001 >= alarm_delay_s:
			_trigger_alarm()
		elif _alarmed:
			# 06-102 authored AlarmStimRepeatDelay: re-emit the stim every
			# repeat delay while sight holds. Only the NoiseBus stim repeats —
			# the alarm_triggered signal and alarms counter stay once per
			# sight streak (existing seam/tests count one signal per streak).
			_alarm_repeat_timer += delta
			if _alarm_repeat_timer + 0.000001 >= alarm_repeat_delay_s:
				_alarm_repeat_timer = 0.0
				NoiseBus.emit_noise(global_position, ALARM_LOUDNESS_M, self, ALARM_TAG)
	else:
		_seen_seconds = maxf(0.0, _seen_seconds - delta)
		_end_tracking()
		if _seen_seconds <= 0.0:
			# A5-03: sight lost switches the Spotted system back off.
			_set_niagara("NS_SecurityEye_Spotted", false)
			if _alarmed:
				_stop_alarm_loop()
				_set_niagara("NS_SecurityEye_Alerted", false)
				# #55: clear the alarm flash with the alarm state. Leaving it
				# visible stranded a bare red sphere at the eye forever after
				# the first alarm (only reset_alarm()/death hid it).
				if _flash != null and is_instance_valid(_flash):
					_flash.visible = false
				_clear_crimson_spot()
			_alarmed = false
			_alarm_repeat_timer = 0.0
	_write_rotation()


## Write the node yaw from the effective offset (single writer, tick only).
## Port-only: single-writer node-yaw write (tick only per doc above) + spot aim; no shipped
## write-rotation UFunction verified
func _write_rotation() -> void:
	rotation.y = _base_yaw + _effective_offset_rad()
	_write_spot_aim()


## The one offset _forward() and the node yaw compose: tracked yaw while
## tracking (06-93), the 06-97 resume blend back to the live sweep offset
## after sight loss, else the authored sweep offset.
## Steam: FTATVisionPerceptionDeviceOscillationState (TAT.hpp:6825-6836) tracking/sweep offset
## composition; selector is port glue
func _effective_offset_rad() -> float:
	if _tracking:
		return _track_offset_rad
	if _resuming:
		var k: float = 1.0 if swivel_reset_seconds <= 0.0 else clampf(
			_resume_t / maxf(swivel_reset_seconds, 0.001), 0.0, 1.0)
		return lerp_angle(_resume_from, _swivel_offset_rad(), k)
	return _swivel_offset_rad()


## 06-93 Track mode (turret _aim_at shape, bounded): yaw toward the target
## completing in rotate_to_target_seconds (1.0 s authored) by linear
## shortest-arc interpolation from the offset at track start. Beyond the
## authored ±110 deg tracking yaw restriction the eye keeps sweeping
## (trackingRestrictions=22 bitmask semantics are not in the dumps).
## Steam: FTATVisionPerceptionDeviceOscillationState tracking/yaw restrictions
## (TAT.hpp:6830-6832); shortest-arc drive is port glue
func _update_tracking(target: Node3D, delta: float) -> void:
	var to_target: Vector3 = Geometry.body_aim_point(target) - global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.000001:
		return
	var target_offset: float = wrapf(atan2(-to_target.z, to_target.x) - _base_yaw, -PI, PI)
	if absf(rad_to_deg(target_offset)) > tracking_yaw_restriction_deg + 0.0001:
		_end_tracking()
		return
	if not _tracking:
		_track_from = _effective_offset_rad()
		_track_t = 0.0
		_tracking = true
		_resuming = false
	_track_to = target_offset
	_track_t += delta
	var k: float = 1.0 if rotate_to_target_seconds <= 0.0 else clampf(
		_track_t / rotate_to_target_seconds, 0.0, 1.0)
	_track_offset_rad = lerp_angle(_track_from, _track_to, k)


## Sight lost / disabled: start the 06-97 resume blend from the tracked
## offset back to the sweep offset (no snap). No-op when not tracking.
## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings::SwivelResetTime (TAT.hpp:4164);
## resume-blend starter is port glue
func _end_tracking() -> void:
	if not _tracking:
		return
	_tracking = false
	_resume_from = _track_offset_rad
	_resume_t = 0.0
	_resuming = true


## Detection seam matching the turret: range + half-FOV + LOS on 1|2|4|8,
## plus the authored near clip (06-100i) and the turret smoke gate (06-100ii).
## The origin height is sight_origin_height_m (06-101 UNVERIFIED default —
## pov_backward_m is a backward offset, not a height; see configure()).
## Steam: FTATPerEscalationLevelSettings SightRadius/LoseSightRadius/PeripheralVisionAngleDegrees
## (TAT.hpp:2022-2025) + PointOfViewBackwardOffset (TAT.hpp:2026); sight predicate is port
## glue
func _sees(target: Node3D) -> bool:
	var from: Vector3 = global_position + Vector3.UP * sight_origin_height_m
	var aim: Vector3 = Geometry.body_aim_point(target)
	var to_target: Vector3 = aim - from
	var distance: float = to_target.length()
	if distance <= 0.0001:
		return false
	var max_range: float = lose_sight_m if _seen_seconds > 0.0 else sight_m
	if distance > max_range:
		return false
	# 06-100(i) authored NearClippingRadius (150 cm): inside the near clip the
	# perception device is blind however centred the target is.
	if distance < near_clip_m:
		return false
	var fwd: Vector3 = _forward()
	var angle_deg: float = rad_to_deg(fwd.angle_to(to_target / distance))
	if angle_deg > half_fov_deg + 0.0001:
		return false
	# 06-100(ii): mirror security_turret.gd can_see — an active smoke volume
	# breaks the sightline (mission-group is_blocked_by_smoke gate).
	if is_inside_tree():
		var mission: Node = get_tree().get_first_node_in_group("mission")
		if mission != null and mission.has_method("is_blocked_by_smoke"):
			if bool(mission.call("is_blocked_by_smoke", from, aim)):
				return false
	return _has_los(target, from, aim)


## Port-only: base-basis reconstruction from captured yaw (node rotates with sweep per body cite);
## no shipped forward-reconstruction UFunction verified
func _forward() -> Vector3:
	# Authored base basis reconstructed from the captured yaw (the node
	# itself rotates with the sweep in tick(), so global basis already
	# includes the offset -- composing again would double it).
	# Preserve authored pitch/roll: strip the live yaw, reapply base yaw.
	var live: Basis = global_transform.basis
	var yaw_only: Basis = Basis(Vector3.UP, rotation.y)
	var basis: Basis = (yaw_only.inverse() * live) * Basis(Vector3.UP, _base_yaw)
	# 06-93: compose the SAME effective offset the node yaw carries (sweep,
	# tracked yaw, or resume blend) so detection follows the visible eye.
	var offset: float = _effective_offset_rad()
	if absf(offset) > 0.000001:
		basis = basis * Basis(Vector3.UP, offset)
	var fwd: Vector3 = basis.x
	return fwd.normalized() if fwd.length_squared() > 0.5 else Vector3.RIGHT


## Steam: FTATVisionPerceptionDeviceDifficultyTuningSettings SwivelSeconds (TAT.hpp:4162);
## trapezoid offset math is port glue
func _swivel_offset_rad() -> float:
	var amp: float = deg_to_rad(swivel_angle_deg * 0.5)
	if swivel_seconds <= 0.0 or amp <= 0.0:
		return 0.0
	# Authored trapezoid patrol (#120, turret twin): linear sweeps with a dwell
	# at each end over the authored swivel_pause_seconds (variant-root 3.0 s,
	# not the family 2.0 s fallback). The cycle opens with a +amp dwell so the
	# virgin pose holds during the pause window.
	var travel: float = maxf(swivel_seconds, 0.001)
	var pause: float = maxf(swivel_pause_seconds, 0.0)
	var cycle: float = 2.0 * travel + 2.0 * pause
	if cycle <= 0.0:
		return 0.0
	var t: float = fmod(_time, cycle)
	if t < pause:
		return amp
	t -= pause
	if t < travel:
		return amp - 2.0 * amp * (t / travel)
	t -= travel
	if t < pause:
		return -amp
	t -= pause
	return -amp + 2.0 * amp * (t / travel)


## Port-only: Godot raycast LOS predicate; shipped perception is UE trace/sense, no camera LOS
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


## A5-03: authored eye state systems through the facade (scoped request when
## on, explicit switch-off when the state clears; no culler = recorded only).
## Port-only: VfxManager facade request (A5-03 per doc above); shipped systems are cooked Niagara,
## request glue is port (vfx_manager annotations)
func _request_niagara(system: String) -> void:
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null and VfxManagerRef.has_method("request_niagara_system"):
		VfxManagerRef.call("request_niagara_system", system, self, global_position)


## Port-only: VfxManager facade on/off switch; shipped systems are cooked Niagara, switch glue is
## port (vfx_manager annotations)
func _set_niagara(system: String, on: bool) -> void:
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null and VfxManagerRef.has_method("set_niagara_system_active"):
		VfxManagerRef.call("set_niagara_system_active", system, on)


## Steam: BP_MagicAlarm_C alarm stimulus AI.Stim.Hearing.SecurityDevice.Alarm.Triggered
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json); trigger
## driver is port glue
func _trigger_alarm() -> void:
	_alarmed = true
	_alarm_repeat_timer = 0.0
	alarms += 1
	alarm_triggered.emit(self)
	# A5-03: alarm state switches on the authored Alerted system.
	_request_niagara("NS_SecurityEye_Alerted")
	_spawn_crimson_spot()
	NoiseBus.emit_noise(global_position, ALARM_LOUDNESS_M, self, ALARM_TAG)
	for target_v: Variant in action_targets:
		if not (target_v is Node) or not is_instance_valid(target_v as Node):
			continue
		var target: Node = target_v as Node
		if target.has_method("activate_from"):
			target.call("activate_from", self)
		elif target.has_method("trigger_from"):
			target.call("trigger_from", self)
		elif target.has_method("activate"):
			target.call("activate")
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "alarm_loop", global_position)
		_alarm_loop_pos = global_position
		_alarm_loop_started = true
	_flash_alarm()


## W5D: stop this eye's sustained alarm loop (reset, sight lost, death or
## teardown). Position-keyed so another alarmed camera keeps its own loop.
## Port-only: position-keyed alarm-loop stop (W5D per doc above); loop start/stop plumbing is port
func _stop_alarm_loop() -> void:
	if not _alarm_loop_started:
		return
	_alarm_loop_started = false
	if AudioManager != null and AudioManager.has_method("stop_cue"):
		AudioManager.call("stop_cue", "alarm_loop", _alarm_loop_pos)


## Port-only: Godot teardown stopping the alarm loop; no shipped UFunction counterpart
func _exit_tree() -> void:
	_stop_alarm_loop()


## Port-only: emissive flash visibility writer; authored camera mesh is level geometry never
## duplicated (header), flash is port presentation
func _flash_alarm() -> void:
	if _flash != null and is_instance_valid(_flash):
		_flash.visible = true
		return
	_flash = MeshInstance3D.new()
	_flash.name = "AlarmFlash"
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	sphere.radial_segments = 8
	sphere.rings = 4
	_flash.mesh = sphere
	_flash_mat = StandardMaterial3D.new()
	_flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_mat.albedo_color = Color(1.0, 0.12, 0.08, 0.9)
	_flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.1, 0.05)
	_flash_mat.emission_energy_multiplier = 2.0
	_flash.material_override = _flash_mat
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)


## KF29 V1-07 / G5-04: crimson alarm spotlight.
##
## Authored: the fixture pose is this camera's authored actor transform, and
## the cone/range are the authored OuterConeAngle (15 deg) and AttenuationRadius
## (15.33 m). Not authored: the crimson colour and the spot energy. The cooked
## alarm BP does not store the runtime light (Kismet sets it; HL-3), so the
## colour/energy are the documented KF29 approximation already used by
## `vfx_manager.spawn_crimson_alarm` (colour (1.0, 0.07, 0.05), energy 4.5).
## The light is unshadowed and unlit-bloom only; it never writes the environment.
## Port-only: CrimsonAlarmSpot light spawn (KF29 approximation per doc above, mirrors
## vfx_manager.spawn_crimson_alarm); no shipped spot-spawn UFunction verified
func _spawn_crimson_spot() -> void:
	if not is_inside_tree():
		return
	if has_node("CrimsonAlarmSpot"):
		return
	var spot: SpotLight3D = SpotLight3D.new()
	spot.name = "CrimsonAlarmSpot"
	spot.light_color = Color(1.0, 0.07, 0.05)
	spot.light_energy = 4.5
	spot.spot_range = maxf(light_range_m, 4.0)
	# APPROX_LIGHT: the authored camera cone is 15 deg (security cone). KF29's
	# wash covers the stair width; the port capture builder measured 32 deg as
	# the KF29 match. Kept as a named constant so the delta is explicit.
	spot.spot_angle = 32.0
	spot.spot_angle_attenuation = 1.0
	spot.spot_attenuation = 1.0
	spot.shadow_enabled = false
	# Child of the eye; aim computed against _forward() in LOCAL space so
	# the global aim equals _forward() exactly (06-93 single-vector contract):
	# local = parent_global.inverse() * looking_at(_forward()). _write_rotation
	# re-aims on every sweep tick so the wash tracks the eye. (Wave-4 closure:
	# the old global_transform write stranded the wash outside the envelope.)
	add_child(spot)
	_write_spot_aim()


## Port-only: spot aim writer following node yaw; no shipped spot-aim UFunction verified
func _write_spot_aim() -> void:
	var spot: Node = get_node_or_null("CrimsonAlarmSpot") as Node
	if spot == null or not (spot is Node3D):
		return
	var fwd: Vector3 = _forward()
	if fwd.length_squared() < 0.5:
		fwd = Vector3.DOWN
	var up: Vector3 = Vector3.UP if absf(fwd.normalized().dot(Vector3.UP)) < 0.99 else Vector3.BACK
	var aim_basis: Basis = Basis.looking_at(fwd.normalized(), up)
	(spot as Node3D).transform = Transform3D(global_transform.basis.inverse() * aim_basis, Vector3.ZERO)


## Swarm #55 residual: the crimson wash clears with the alarm state (sight
## loss, reset, death) instead of stranding lit after the first alarm.
## Port-only: crimson wash teardown on alarm clear (Swarm #55 per doc above); no shipped UFunction
## counterpart
func _clear_crimson_spot() -> void:
	var spot: Node = get_node_or_null("CrimsonAlarmSpot")
	if spot != null:
		spot.queue_free()


## Public one-shot alarm entry for the foyer lockdown (KF29). Behaves exactly
## like a sight alarm except that it assumes the intruder was seen.
## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func trigger_alarm() -> void:
	if _alarmed or not alive:
		return
	_seen_seconds = alarm_delay_s
	_alarm_hold_seconds = 6.0
	_trigger_alarm()


## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func reset_alarm() -> void:
	var was_alarmed: bool = _alarmed
	_seen_seconds = 0.0
	_alarm_hold_seconds = 0.0
	_alarm_repeat_timer = 0.0
	_end_tracking()
	_alarmed = false
	if was_alarmed:
		_stop_alarm_loop()
	if _flash != null and is_instance_valid(_flash):
		_flash.queue_free()
	_clear_crimson_spot()


## Steam: BP_MagicAlarm_C / ATATVisionPerceptionDevice (TAT.hpp:6801)
## (extracted/json/Gameplay/Traps/Detectors/SecurityCamera/BP_MagicAlarm.json)
func take_damage(amount: float, _source: String = "") -> void:
	if amount <= 0.0 or not alive:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		alive = false
		_seen_seconds = 0.0
		_alarm_repeat_timer = 0.0
		_end_tracking()
		_stop_alarm_loop()
		if _flash != null and is_instance_valid(_flash):
			_flash.visible = false
		var spot: Node = get_node_or_null("CrimsonAlarmSpot")
		if spot != null:
			spot.queue_free()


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
