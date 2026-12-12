extends SceneTree
## C8 fix 3 + fix 4 pins (audit3_devices.md §5/§6):
##  * Fix 3: turret 360 patrol binds the VARIANT's authored difficulty map
##    (BP_SecurityTurret_360: SwivelSeconds 32/24/16 s, Easy/Normal/Hard) --
##    pre-fix it read the base family map (12/10/8 s), ~2.4x too fast.
##    Non-360 direct-vs-map precedence stays STILL_UNVERIFIED (no bytecode).
##  * Fix 4: the ONE sourceless pressure plate (require=true, source=null)
##    fails CLOSED (counted), mirroring security_beam H2-1 -- pre-fix it
##    failed open (_powered=true: damaged + stimmed with no source).
##  * Fix 4b: noise_alarm.alarm_fired has a counted-drop spec -- the guard
##    reaction leg already runs through NoiseBus (guard_ai._hear), so the
##    signal is diagnostic-only; device_layer counts dropped deliveries
##    instead of inventing a second lockdown path (no listener exists in
##    mission_controller; authored lockdown binding is native-only).
##
## Lazy-load pattern (C6): device scripts load() inside _run() after
## process frames so autoloads are registered at compile time.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c8_360_plate.gd

var _passed: int = 0
var _failed: int = 0
var _turret_scr: GDScript = null
var _plate_scr: GDScript = null
var _noise_scr: GDScript = null


func _initialize() -> void:
	call_deferred("_run")


func _finish() -> void:
	print("C8_360_PLATE_TEST passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name)


func _map(secs: Array) -> Array:
	var rows: Array = []
	for s: Variant in secs:
		rows.append({ "Value": { "SwivelSeconds": float(s) } })
	return rows


func _turret_rec_360() -> Dictionary:
	return {
		"id": "test/turret360_c8", "family": "turret",
		"class": "BP_SecurityTurret_360_C",
		"params": { "variant": "360", "_swivelType": "ThreeSixtyClockwise" },
		"power": { "require": false, "source": null, "edges": 0 },
		"actions": [],
	}


func _turret_defaults() -> Dictionary:
	return {"turret": {
		"metric": {
			"sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0,
			"pov_backward_m": 0.5,
			"fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
			"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.25],
			"projectile": { "speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0 },
		},
		"reset_seconds": 10.0,
		# Base family map (12/10/8) -- the WRONG rows pre-fix read for a 360.
		"_difficultyToSwivelSettingsMap": _map([12.0, 10.0, 8.0]),
		"variants": {
			"BP_SecurityTurret_360_C": {
				"variant": "360",
				"metric": { "starts_on": true },
				"_difficultyToSwivelSettingsMap": _map([32.0, 24.0, 16.0]),
			},
		},
	}}


func _run() -> void:
	await process_frame
	await process_frame
	_turret_scr = load("res://src/devices/security_turret.gd") as GDScript
	_plate_scr = load("res://src/devices/pressure_plate.gd") as GDScript
	_noise_scr = load("res://src/devices/noise_alarm.gd") as GDScript
	if _turret_scr == null or _plate_scr == null or _noise_scr == null:
		_failed += 1
		print("FAIL: a device script failed to load")
		_finish()
		return

	# ---- Fix 3: 360 binds its OWN authored map per difficulty ----
	for diff: int in [1, 2, 3]:
		var t: Node = _turret_scr.new()
		t.configure(_turret_rec_360(), _turret_defaults(), diff)
		var want: float = [32.0, 24.0, 16.0][diff - 1]
		_check(is_equal_approx(float(t.get("swivel_seconds")), want),
			"360 patrol difficulty %d swivel_seconds=%.0f (variant map; pre-fix base 12/10/8)" % [
				diff,
				want,
			])
		t.free()

	# ---- Fix 4: sourceless require=true plate fails closed (counted) ----
	var plate: Node = _plate_scr.new()
	plate.configure({
		"id": "old_manor/OldManor_PickUps:BP_Detector_PressurePlate_C_0",
		"family": "pressure_plate", "class": "BP_Detector_PressurePlate_C",
		"params": {}, "power": { "require": true, "source": null, "edges": 0 },
		"actions": [],
	}, {}, 2)
	plate.set("alive", true)
	plate.set("awake", true)
	_check(bool(plate.call("can_trigger")) == false,
		"sourceless require=true plate can_trigger=false (fail-closed; pre-fix fail-open)")
	plate.free()

	# Sourced plate stays live (guard against over-closing).
	var plate2: Node = _plate_scr.new()
	plate2.configure({
		"id": "test/plate_sourced", "family": "pressure_plate",
		"class": "BP_Detector_PressurePlate_C", "params": {},
		"power": { "require": true, "source": "guildhall/Wall_C_3", "edges": 1 },
		"actions": [],
	}, {}, 2)
	plate2.set("alive", true)
	plate2.set("awake", true)
	_check(bool(plate2.call("can_trigger")) == true,
		"sourced require=true plate can_trigger=true")
	plate2.free()

	# ---- Fix 4b: alarm_fired counted-drop spec (diagnostic-only signal) ----
	var noise: Node = _noise_scr.new()
	noise.configure({
		"id": "test/noise_c8", "family": "noise_alarm",
		"class": "BP_Trap_Action_NoiseAlarm_C", "params": {},
		"power": { "require": null, "source": null, "edges": 0 },
		"actions": [],
	}, {}, 2)
	# Fire via the public path; the signal must not throw with zero listeners
	# and the NoiseBus leg remains the reaction channel (layer counts drops).
	noise.call("trigger_from", null)
	for _i: int in range(40):
		noise.call("tick", 0.05)
		await process_frame
	_check(int(noise.get("fires")) >= 1,
		"noise_alarm fires through NoiseBus leg; alarm_fired is diagnostic-only (counted-drop spec)")
	# Counted-drop wiring: the layer's handler observes every delivery.
	var layer_scr: GDScript = load("res://src/devices/device_layer.gd") as GDScript
	_check(layer_scr != null, "device_layer loads")
	if layer_scr != null:
		var layer: Node = layer_scr.new()
		var drops_before: int = int(layer.get("alarm_fired_drops"))
		layer.call("_on_noise_alarm_fired", noise)
		_check(int(layer.get("alarm_fired_drops")) == drops_before + 1,
			"alarm_fired counted-drop increments (no invented lockdown consumer)")
		layer.free()
	noise.free()

	_finish()
