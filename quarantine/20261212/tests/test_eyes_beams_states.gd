extends SceneTree
## EYES-BEAMS audit pins (alarm_eye / security_beam / noise_alarm vs BP dumps).
##
## Authored ground truth (dump-verified 2026-12-11):
##  * BP_MagicAlarm [64] TATAISenseConfig_Sight: SightRadius 1500/Lose 2000
##    (base), variants 2500/3000; [65] _maxHealth {Value:5, Defense_Small}
##    -> curve row Defense_Small = 10.0 (CT_Prop_Breakables.json).
##  * BP_MagicAlarm CDO [2] State.bIsOn=true; variants inherit (no override).
##    Eye CDOs author NO _requirePowerToTrigger and NO power.require (census:
##    181 null-require) -> ungated (Wave-3 H4-F1). Starts-on + ungated =
##    powered from spawn even before a source is wired.
##  * BP_Detector_LightBeam CDO [4]: _triggeringDuration 0.5, _resetDuration
##    0.2, _requirePowerToTrigger=true, BeamLength default 1000cm,
##    MaxDistanceToFireBeam default 5000cm (50m), NO BreakableComponent
##    (producer: component_present=false on all 330) -> beams never break.
##  * BP_Trap_Action_NoiseAlarm CDO [1]: NO _triggeringDuration (12 placements
##    null of 136 -> 0.5s authored-placed fallback), NO BreakableComponent.
##    Class is a trap ACTION (TATTrapDetectorComponent [16]), not a detector:
##    fires only via linked beam/plate trigger_from/activate paths.
##
## Pre-fix this suite FAILS on: beam/s29 sourceless re-power (beam configure
## leaves _powered=true until _resolve_graph wires a source; the device layer
## connects only when source_id non-empty, so sourceless beams stay live),
## noise sourceless re-power while configure() already powered-on via
## ungated path, eye starts_on absent consumption.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_eyes_beams_states.gd

var _passed: int = 0
var _failed: int = 0

const EyeScriptPath := "res://src/devices/alarm_eye.gd"
const BeamScriptPath := "res://src/devices/security_beam.gd"
const NoiseScriptPath := "res://src/devices/noise_alarm.gd"


func _init() -> void:
	call_deferred("_run")


func _finish() -> void:
	print("EYES_BEAMS_STATES passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("PASS eyes/beams fails=0")
	quit(1 if _failed > 0 else 0)


func _check(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name, (" | " + detail) if not detail.is_empty() else "")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _base_metric() -> Dictionary:
	return {
		"metric": {
			"sight_m": 25.0,
			"lose_sight_m": 30.0,
			"half_fov_deg": 10.0,
			"pov_backward_m": 1.0,
			"near_clip_m": 1.5,
			"light_range_m": 12.0,
			"outer_cone_deg": 10.0,
			"inner_cone_deg": 8.0,
			"attenuation_m": 10.0,
			"alarm_delay_seconds": 2.0,
		},
		"variants": {},
	}


func _eye_rec(params_extra: Dictionary = {}) -> Dictionary:
	var p: Dictionary = {
		"variant": "long_narrow",
		"OuterConeAngle": 15.0,
		"InnerConeAngle": 12.75,
		"LightRange": 1910.2051,
		"AttenuationRadius": 1910.2051,
	}
	for k: String in params_extra:
		p[k] = params_extra[k]
	return {
		"id": "test/eyes_beams_eye",
		"family": "alarm_eye",
		"class": "BP_MagicAlarm_LongRange_Narrow_C",
		"params": p,
		"power": {"require": null, "source": null, "edges": 0},
		"actions": [],
		"breakable": {
			"max_health": 10.0,
			"fallback_value": 5.0,
			"curve_row": "Defense_Small",
			"curve_value": 10.0,
			"is_breakable": null,
			"component_present": true,
		},
	}


func _beam_rec(params_extra: Dictionary = {}, power_req: Variant = true, power_src: Variant = null) -> Dictionary:
	var p: Dictionary = {"BeamLength": 774.823975}
	for k: String in params_extra:
		p[k] = params_extra[k]
	return {
		"id": "test/eyes_beams_beam",
		"family": "light_beam",
		"class": "BP_Detector_LightBeam_C",
		"params": p,
		"power": {"require": power_req, "source": power_src, "edges": 0},
		"actions": [],
		"breakable": {
			"max_health": null,
			"fallback_value": null,
			"curve_row": null,
			"curve_value": null,
			"is_breakable": false,
			"component_present": false,
		},
	}


func _beam_metric() -> Dictionary:
	return {"metric": {
		"trigger_seconds": 0.5,
		"reset_seconds": 0.2,
		"radius_m": 0.1,
		"axis": "+Z",
		"beam_length_default_m": 10.0,
		"max_distance_default_m": 50.0,
	}}


func _noise_rec(duration_v: Variant) -> Dictionary:
	return {
		"id": "test/eyes_beams_noise",
		"family": "noise_alarm",
		"class": "BP_Trap_Action_NoiseAlarm_C",
		"params": {"_triggeringDuration": duration_v},
		"power": {"require": null, "source": null, "edges": 0},
		"actions": [],
		"breakable": {
			"max_health": null,
			"fallback_value": null,
			"curve_row": null,
			"curve_value": null,
			"is_breakable": false,
			"component_present": false,
		},
	}


func _run() -> void:
	await _wait_frames(2)
	var EyeScript: GDScript = load(EyeScriptPath) as GDScript
	var BeamScript: GDScript = load(BeamScriptPath) as GDScript
	var NoiseScript: GDScript = load(NoiseScriptPath) as GDScript
	if EyeScript == null or BeamScript == null or NoiseScript == null:
		printerr("FAIL: device script failed to load")
		_failed += 1
		_finish()
		return
	_body(EyeScript, BeamScript, NoiseScript)
	_finish()


func _body(EyeScript: GDScript, BeamScript: GDScript, NoiseScript: GDScript) -> void:
	# ---- alarm_eye: starts_on default-on via CDO State.bIsOn=true (E1) ----
	var eye: Node = EyeScript.new()
	eye.configure(_eye_rec(), {"alarm_eye": _base_metric()}, 2)
	_check(bool(eye.get("alive")) and bool(eye.get("awake")),
		"E1 eye starts alive+awake (CDO State.bIsOn=true)",
		"alive=%s awake=%s" % [str(eye.get("alive")), str(eye.get("awake"))])
	_check(is_equal_approx(float(eye.get("max_health")), 10.0) and is_equal_approx(float(eye.get("health")), 10.0),
		"E2 eye health = authored Defense_Small 10.0",
		"health=%s max=%s" % [str(eye.get("health")), str(eye.get("max_health"))])
	_check(is_equal_approx(float(eye.get("sight_m")), 25.0) and is_equal_approx(float(eye.get("lose_sight_m")), 30.0),
		"E3 eye sight/lose = variant metric 25/30 (2500/3000cm)",
		"sight=%s lose=%s" % [str(eye.get("sight_m")), str(eye.get("lose_sight_m"))])
	_check(bool(eye.call("can_trigger")),
		"E4 eye ungated (null require) + starts-on -> can_trigger unpowered",
		"can_trigger=%s" % str(eye.call("can_trigger")))
	eye.take_damage(10.0, "test")
	_check(bool(eye.get("alive")) == false, "E5 eye dies at authored 10 damage")
	_check(bool(eye.call("can_trigger")) == false, "E6 dead eye cannot trigger")

	# ---- security_beam: sourceless require=true stays DARK (B1) ----
	var beam_dark: Node = BeamScript.new()
	beam_dark.configure(_beam_rec({}, true, null), {"light_beam": _beam_metric()}, 1)
	_check(bool(beam_dark.get("power_required")),
		"B0 beam require=true authored (CDO _requirePowerToTrigger=true)")
	_check(bool(beam_dark.call("can_trigger")) == false,
		"B1 sourceless require=true beam defaults UNPOWERED (fail-closed)",
		"can_trigger=%s powered=%s" % [str(beam_dark.call("can_trigger")), str(beam_dark.get("_powered"))])
	# set_power_source(null) must NOT resurrect a sourceless beam (the device
	# layer only calls it with a live source id, but a null call in any other
	# path must stay fail-closed for require=true).
	beam_dark.set_power_source(null)
	_check(bool(beam_dark.call("can_trigger")) == false,
		"B2 set_power_source(null) keeps sourceless beam dark",
		"can_trigger=%s powered=%s" % [str(beam_dark.call("can_trigger")), str(beam_dark.get("_powered"))])

	# Sourced require=true beam: starts dark until the source reports on.
	# set_power_source with a live is_powered()=true source lights it.
	var fake_src := FakePower.new()
	fake_src.powered_on = true
	beam_dark.set_power_source(fake_src)
	_check(bool(beam_dark.call("can_trigger")),
		"B3 sourced beam lights when source reports powered",
		"can_trigger=%s powered=%s" % [str(beam_dark.call("can_trigger")), str(beam_dark.get("_powered"))])
	fake_src.powered_on = false
	beam_dark.set_power_source(fake_src)
	_check(bool(beam_dark.call("can_trigger")) == false,
		"B4 sourced beam darkens when source reports unpowered",
		"can_trigger=%s powered=%s" % [str(beam_dark.call("can_trigger")), str(beam_dark.get("_powered"))])

	# Beam is authored NON-BREAKABLE: no take_damage, no health members.
	_check(not beam_dark.has_method("take_damage"),
		"B5 beam has no take_damage (no BreakableComponent in CDO chain)",
		"beam unexpectedly breakable")
	_check(is_equal_approx(float(beam_dark.get("trigger_seconds")), 0.5)
		and is_equal_approx(float(beam_dark.get("reset_seconds")), 0.2),
		"B6 beam trigger/reset = 0.5/0.2 (CDO _triggeringDuration/_resetDuration)",
		"trig=%s reset=%s" % [str(beam_dark.get("trigger_seconds")), str(beam_dark.get("reset_seconds"))])
	_check(is_equal_approx(float(beam_dark.get("beam_length_m")), 7.74823975),
		"B7 beam length = authored BeamLength cm * 0.01",
		"len=%s" % str(beam_dark.get("beam_length_m")))

	# ---- noise_alarm: action, not detector; null duration -> 0.5s (N1) ----
	var n1: Node = NoiseScript.new()
	n1.configure(_noise_rec(null), {"noise_alarm": {"metric": {
		"trigger_seconds": 0.5,
		"stim": {"tag": "AI.Stim.Hearing.Trap.NoiseAlarm", "range_m": 15.0, "severity": "EStimSeverity::Heavy"},
	}}}, 1)
	_check(is_equal_approx(float(n1.get("trigger_seconds")), 0.5),
		"N1 null _triggeringDuration -> 0.5s fallback (11 placed + CDO-class census)",
		"trig=%s" % str(n1.get("trigger_seconds")))
	var n2: Node = NoiseScript.new()
	n2.configure(_noise_rec(0.5), {"noise_alarm": {"metric": {"trigger_seconds": 0.9}}}, 1)
	_check(is_equal_approx(float(n2.get("trigger_seconds")), 0.5),
		"N2 authored 0.5 _triggeringDuration wins over metric")
	# Explicit lifetime: a re-trigger while pending restarts the delay.
	get_root().add_child(n1)
	n1.trigger_from(null)
	_check(float(n1.get("pending_seconds")) > 0.0,
		"N3 trigger_from arms the delay (0.5s pending)",
		"pending=%s" % str(n1.get("pending_seconds")))
	n1.tick(0.3)
	_check(float(n1.get("pending_seconds")) > 0.0 and int(n1.get("fires")) == 0,
		"N4 not yet fired at 0.3s into the 0.5s delay",
		"pending=%s fires=%s" % [str(n1.get("pending_seconds")), str(n1.get("fires"))])
	n1.tick(0.3)
	_check(int(n1.get("fires")) == 1,
		"N5 fires once when the delay elapses",
		"fires=%s" % str(n1.get("fires")))
	# can_trigger is the only gate: dead/awake-off/power gates block firing.
	n1.set_awake(false)
	n1.trigger_from(null)
	_check(float(n1.get("pending_seconds")) <= 0.0,
		"N6 awake=false blocks trigger_from (no pending)")
	n1.set_awake(true)
	_check(is_equal_approx(float(n1.get("trigger_seconds")), 0.5),
		"N7 trigger_seconds stable after awake toggle")


class FakePower:
	extends Node
	signal powered(on: bool)
	var powered_on: bool = true

	func is_powered() -> bool:
		return powered_on
