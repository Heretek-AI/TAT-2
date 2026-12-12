extends Node3D
## Authored noise alarm trap action (BP_Trap_Action_NoiseAlarm_C).
##
## It is not a detector: a linked beam/plate calls trigger_from() and the
## authored _triggeringDuration (0.5 s on 11 placements, null on 125) delays
## the stimulus. A null keeps the family fallback 0.5 s instead of inventing a
## per-instance zero. The alarm then emits the authored 15 m Heavy hearing
## stimulus through NoiseBus, which guards already listen to.
##
## alarm_fired is DIAGNOSTIC-ONLY (C8 counted-drop spec): the guard/civilian
## reaction leg runs entirely through NoiseBus (guard_ai._hear via
## claim_hearing Heavy cap), so delivery needs no second listener. The
## device layer connects a counting handler per noise alarm; every fired
## alarm with zero external listeners increments the counted drop instead
## of inventing a lockdown consumer (authored TATSecurityLockdownComponent
## coverage is native-only, BLOCKER in audit3_devices.md §9).

signal alarm_fired(source: Node)
signal power_state_changed(on: bool)

const FALLBACK_TRIGGER_SECONDS: float = 0.5
const STIM_LOUDNESS_M: float = 15.0
const STIM_TAG: String = "noise_alarm"
const _VfxManager := preload("res://src/core/vfx_manager.gd")

var device_id: String = ""
var family: String = "noise_alarm"
var params: Dictionary = {}
var trigger_seconds: float = FALLBACK_TRIGGER_SECONDS
var power_source: Node = null
var power_required: bool = false
var _powered: bool = true
var awake: bool = true
var alive: bool = true
var pending_seconds: float = 0.0
var fires: int = 0
var _built: bool = false


## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "noise_alarm"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	var duration_v: Variant = params.get("_triggeringDuration", null)
	if duration_v is float or duration_v is int:
		trigger_seconds = maxf(float(duration_v), 0.0)
	else:
		trigger_seconds = float(metric.get("trigger_seconds", FALLBACK_TRIGGER_SECONDS))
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


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("devices")
	add_to_group("device_action")
	_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true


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


## Port-only: _on_power_changed() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_power_changed(on: bool) -> void:
	_powered = on
	power_state_changed.emit(on)
	if power_required and not on:
		pending_seconds = 0.0


## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func can_trigger() -> bool:
	return alive and awake and (not power_required or _powered)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Linked detector entry point. A second call while pending restarts the
## authored delay rather than stacking stimuli.
## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func trigger_from(_source: Node = null) -> void:
	if not can_trigger():
		return
	if trigger_seconds <= 0.0:
		_emit_alarm()
		return
	pending_seconds = trigger_seconds


## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func activate_from(source: Node = null) -> void:
	trigger_from(source)


## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func activate() -> void:
	trigger_from(null)


## Steam: BP_Trap_Action_NoiseAlarm_C
## (extracted/json/Gameplay/Traps/Actions/BP_Trap_Action_NoiseAlarm.json)
func tick(delta: float) -> void:
	if pending_seconds <= 0.0:
		return
	if not can_trigger():
		pending_seconds = 0.0
		return
	pending_seconds = maxf(0.0, pending_seconds - delta)
	if pending_seconds <= 0.0:
		_emit_alarm()


## Steam: BP_Trap_Action_NoiseAlarm (doc below); NS_NoiseAlarm_TargetEffect emit
func _emit_alarm() -> void:
	fires += 1
	# A5-01: BP_Trap_Action_NoiseAlarm authors NS_NoiseAlarm_TargetEffect
	# (NiagaraComponent, bAutoActivate=false in niagara_params EVENT_GATED)
	# switched on at BP_OnAuthorityTriggeredBy -- this fire point.
	_VfxManager.request_niagara_system(
		"NS_NoiseAlarm_TargetEffect", self, global_position)
	alarm_fired.emit(self)
	NoiseBus.emit_noise(global_position, STIM_LOUDNESS_M, self, STIM_TAG)
