extends SceneTree
## C8 breakable-health bindings (audit3_devices.md §2 + V5 C8-a..f).
##
## Authored effective maxima (dump-verified): turret 10.0 (Defense_Small
## constant curve; fallback Value 15), alarm_eye 10.0 (same curve; fallback
## Value 5), power_switch NON-BREAKABLE (_isBreakable=false, flat max 5.0),
## power_wall 50.0 flat. Pre-fix port values: turret 150, alarm 50, switch
## breakable at 20, wall 50 (correct).
##
## Pre-fix this suite FAILS on: turret max_health 150, alarm 50, switch
## breakable at 20 (take_damage breaks it). Post-fix it passes.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c8_breakable.gd
##
## C6 lazy-load pattern: the device scripts reference autoloads
## (GameState/GameData/AudioManager/InputGlyphs...) that do not resolve at
## --script parse time, so this suite holds NO const preload of them (the
## pre-fix preloads hung the run before quit() -- Depth-0 root cause). All
## three scripts load() inside _run() after two process frames (autoloads
## registered), and every failure path still reaches quit() via _finish().
## Same shape as test_cycle4_c6_economy.gd.

var TurretScript: GDScript = null
var AlarmEyeScript: GDScript = null
var PowerSourceScript: GDScript = null
var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _finish() -> void:
	print("C8_BREAKABLE_TEST passed=%d failed=%d" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name)


func _turret_rec(breakable_v: Variant) -> Dictionary:
	var rec := {
		"id": "test/turret_c8",
		"family": "turret",
		"class": "BP_SecurityTurret_C",
		"params": { "variant": "base", "starts_on": true },
		"power": { "require": false, "source": null, "edges": 0 },
		"actions": [],
	}
	rec["breakable"] = breakable_v
	return rec


func _alarm_rec(breakable_v: Variant) -> Dictionary:
	var rec := {
		"id": "test/alarm_c8",
		"family": "alarm_eye",
		"class": "BP_MagicAlarm_LongRange_Narrow_C",
		"params": { "variant": "long_range_narrow", "OuterConeAngle": 10.0 },
		"power": { "require": null, "source": null, "edges": 0 },
		"actions": [],
	}
	rec["breakable"] = breakable_v
	return rec


func _power_rec(family: String, breakable_v: Variant) -> Dictionary:
	var rec := {
		"id": "test/power_c8",
		"family": family,
		"class": "BP_PowerSupply_LightSwitch_C" if family == "power_switch" else "BP_PowerSupply_Wall_C",
		"params": { "_state": { "bIsOn": true } },
		"power": { "require": null, "source": null, "edges": 0 },
		"actions": [],
	}
	rec["breakable"] = breakable_v
	return rec


func _metric() -> Dictionary:
	return {"metric": {
		"sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0,
		"pov_backward_m": 0.5,
		"fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
		"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.25],
		"projectile": { "speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0 },
	}}


func _run() -> void:
	# Autoloads register over the first frames (--script mode); wait for
	# them before touching any device script (C6 _wait(2) shape).
	await _wait_frames(2)
	TurretScript = load("res://src/devices/security_turret.gd") as GDScript
	AlarmEyeScript = load("res://src/devices/alarm_eye.gd") as GDScript
	PowerSourceScript = load("res://src/devices/power_source.gd") as GDScript
	if TurretScript == null or AlarmEyeScript == null or PowerSourceScript == null:
		printerr("FAIL: a device script failed to load (turret=%s alarm=%s power=%s)" % [
			TurretScript != null, AlarmEyeScript != null, PowerSourceScript != null])
		_failed += 1
		_finish()
		return
	_body()


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _body() -> void:
	# ---- turret: emitted authored record wins; counted fallback = 10 ----
	var authored := {"max_health": 10.0, "fallback_value": 15.0,
		"curve_row": "Defense_Small", "curve_value": 10.0,
		"is_breakable": null, "component_present": true}
	var t1: Node = TurretScript.new()
	t1.configure(_turret_rec(authored), { "turret": _metric() }, 2)
	_check(is_equal_approx(float(t1.get("max_health")), 10.0),
		"turret max_health = authored curve 10.0 (pre-fix 150)")
	_check(is_equal_approx(float(t1.get("health")), 10.0), "turret health init = max")

	var t2: Node = TurretScript.new()
	t2.configure(_turret_rec(null), { "turret": _metric() }, 2)
	_check(is_equal_approx(float(t2.get("max_health")), 10.0),
		"turret counted fallback = authored 10.0 when breakable absent (pre-fix 150)")

	# Damage leg: 10 authored damage kills the turret (pre-fix: 150 survives).
	t1.take_damage(10.0, "test")
	_check(bool(t1.get("alive")) == false, "turret dies at authored 10 damage (pre-fix survives)")

	# ---- alarm eye: same curve, same fix ----
	var t3: Node = AlarmEyeScript.new()
	t3.configure(_alarm_rec(authored), { "alarm_eye": { "metric": {} } }, 2)
	_check(is_equal_approx(float(t3.get("max_health")), 10.0),
		"alarm max_health = authored curve 10.0 (pre-fix 50)")
	var t4: Node = AlarmEyeScript.new()
	t4.configure(_alarm_rec(null), { "alarm_eye": { "metric": {} } }, 2)
	_check(is_equal_approx(float(t4.get("max_health")), 10.0),
		"alarm counted fallback = authored 10.0 (pre-fix 50)")
	t3.take_damage(10.0, "test")
	_check(bool(t3.get("alive")) == false, "alarm dies at authored 10 damage (pre-fix survives)")

	# ---- power switch: authored NON-BREAKABLE (smash verb absent) ----
	var switch_brk := {"max_health": 5.0, "fallback_value": 5.0,
		"curve_row": null, "curve_value": null,
		"is_breakable": false, "component_present": true}
	var p1: Node = PowerSourceScript.new()
	p1.configure(_power_rec("power_switch", switch_brk), { "power_switch": {} }, -1)
	_check(is_equal_approx(float(p1.get("max_health")), 5.0),
		"switch max_health = authored flat 5.0 (pre-fix 20)")
	p1.take_damage(999.0, "test")
	_check(bool(p1.get("broken")) == false,
		"switch non-breakable: huge damage never breaks (pre-fix breaks at 20)")

	# ---- power wall: 50 flat stays correct, now emission-backed ----
	var wall_brk := {"max_health": 50.0, "fallback_value": 50.0,
		"curve_row": null, "curve_value": null,
		"is_breakable": null, "component_present": true}
	var p2: Node = PowerSourceScript.new()
	p2.configure(_power_rec("power_wall", wall_brk), { "power_wall": {} }, -1)
	_check(is_equal_approx(float(p2.get("max_health")), 50.0),
		"wall max_health = authored flat 50.0")
	p2.take_damage(50.0, "test")
	_check(bool(p2.get("broken")) == true, "wall breaks at authored 50 damage")

	_finish()
