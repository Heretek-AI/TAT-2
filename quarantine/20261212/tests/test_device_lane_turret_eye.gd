extends SceneTree
## Native recovery lane (turret + security devices): near-clip + significance tick.
##
##  * Turret near clip: BP_SecurityTurret.json[114] TATAISenseConfig_Sight_0
##    NearClippingRadius=150.0 cm -- inside 1.5 m the turret is blind however
##    centred the target (mirror of alarm_eye 06-100i). Pre-fix can_see() has
##    no minimum-range check.
##  * Significance tick bands: BP_SecurityTurret.json[4] and BP_MagicAlarm.json[2]
##    _significanceThresholds (identical): viewer-distance bands
##    1500/3000/6000/10000/20000 cm -> TickInterval 0.0/0.03/0.05/0.1/0.2 s.
##    Beyond the perception range the device processes perception only on the
##    band cadence; near-field (<=15 m) and headless (no camera) stay full rate.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_device_lane_turret_eye.gd

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name)


func _finish() -> void:
	print("DEVICE_LANE_TEST passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("PASS device lane fails=0")
	quit(1 if _failed > 0 else 0)


func _turret_defaults() -> Dictionary:
	return {
		"turret": {
			"metric": {
				"sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0,
				"pov_backward_m": 0.5, "near_clip_m": 1.5,
				"fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
				"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.25],
				"reset_seconds": 10.0,
				"projectile": {"speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0},
			},
			"reset_seconds": 10.0,
			"variants": {"BP_SecurityTurret_C": {"variant": "base", "metric": {"starts_on": true}}},
		},
		"alarm_eye": {
			"metric": {
				"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.2],
				"alarm_delay_multipliers_by_difficulty": [1.0, 0.5, 0.1],
				# Static eye (0 swivel) for the cadence leg: the authored
				# trapezoid opens at +amp dwell, which would put the fixture
				# player (dead ahead +X) outside the 9 deg cone and make
				# _seen_seconds stay 0 regardless of the band gate. The leg
				# discriminates cadence only: no gate -> seen 0.06, gated -> 0.02.
				"swivel_angle_deg": 0.0, "swivel_seconds": 10.0, "swivel_pause_seconds": 3.0,
			},
			"variants": {
				"BP_MagicAlarm_C": {
					"variant": "base",
					"metric": {
						"sight_m": 15.0, "lose_sight_m": 20.0, "half_fov_deg": 9.0,
						"near_clip_m": 1.5, "alarm_delay_seconds": 2.0,
					},
				},
			},
		},
	}


func _turret_rec() -> Dictionary:
	return {
		"id": "test/turret_lane", "family": "turret", "class": "BP_SecurityTurret_C",
		"params": {"variant": "base", "starts_on": true},
		"power": {"require": false, "source": null, "edges": 0},
		"breakable": {"max_health": 10.0},
		"actions": [],
	}


func _eye_rec() -> Dictionary:
	return {
		"id": "test/eye_lane", "family": "alarm_eye", "class": "BP_MagicAlarm_C",
		"params": {"variant": "base"},
		"power": {"require": null, "source": null, "edges": 0},
		"breakable": {"max_health": 10.0},
		"actions": [],
	}


class LanePlayer:
	extends CharacterBody3D

	func body_height_m() -> float:
		return 1.78


func _band_of(node: Node3D) -> float:
	if node.has_method("_significance_interval_s"):
		return float(node.call("_significance_interval_s"))
	return -1.0


func _run() -> void:
	await process_frame
	await process_frame
	var turret_scr: GDScript = load("res://src/devices/security_turret.gd") as GDScript
	var eye_scr: GDScript = load("res://src/devices/alarm_eye.gd") as GDScript
	if turret_scr == null or eye_scr == null:
		_failed += 1
		print("FAIL: device script failed to load")
		_finish()
		return
	var defaults := _turret_defaults()

	# ---- turret near clip (150 cm authored) ----
	var turret: Node3D = turret_scr.new() as Node3D
	root.add_child(turret)
	turret.call("configure", _turret_rec(), defaults, 3)
	turret.global_position = Vector3.ZERO
	await process_frame
	var player := LanePlayer.new()
	root.add_child(player)
	await process_frame
	turret.call("set_player", player)
	# Near-clip fixture: aim point 1.0 m ahead (distance ~1.24 m incl. height)
	# is centred in FOV and inside NearClippingRadius 150 cm -> blind.
	player.global_position = Vector3(1.0, 0.0, 0.0)
	var near_ok: bool = not bool(turret.call("can_see", player))
	_check(near_ok,
		"turret near clip: ~1.2 m dead-ahead blind (NearClippingRadius 150 cm)")
	# Control: same bearing at 3.0 m is outside the clip and seen.
	player.global_position = Vector3(3.0, 0.0, 0.0)
	_check(bool(turret.call("can_see", player)),
		"turret near clip boundary: 3.0 m dead-ahead seen")

	# ---- significance bands: no camera -> full rate (0.0) ----
	_check(is_equal_approx(_band_of(turret), 0.0),
		"turret significance no-camera full rate 0.0 (band fn present)")

	# ---- far camera: band 0.2 s gates perception/fire ----
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(150.0, 0.0, 0.0)
	cam.make_current()
	await process_frame
	_check(is_equal_approx(_band_of(turret), 0.2),
		"turret significance 150 m viewer -> 0.2 s band")
	player.global_position = Vector3(6.0, 0.0, 0.0)
	turret.call("tick", 0.05)
	var shots1: int = int(turret.get("shots_fired"))
	_check(shots1 == 1, "turret first far tick fires (bypass) shots=%d" % shots1)
	# Ungated Hard fire interval 0.33 s would refire at accumulated 0.35 s;
	# the 0.2 s band quantizes perception to t=0.2/0.4 -> no shot yet at 0.35.
	for _i: int in range(6):
		turret.call("tick", 0.05)
	var shots2: int = int(turret.get("shots_fired"))
	_check(shots2 == 1,
		"turret far band gates fire at 0.35 s accumulated shots=%d (expect 1)" % shots2)
	turret.call("tick", 0.05)
	turret.call("tick", 0.05)
	_check(int(turret.get("shots_fired")) == 2,
		"turret far band next processed tick fires shots=%d (expect 2)" % int(turret.get("shots_fired")))

	# ---- near camera restores full rate ----
	cam.global_position = Vector3(10.0, 0.0, 0.0)
	await process_frame
	_check(is_equal_approx(_band_of(turret), 0.0),
		"turret significance 10 m viewer -> 0.0 s band")
	cam.queue_free()
	turret.queue_free()
	player.queue_free()

	# ---- alarm eye: same bands, seen-seconds accumulate only on processed ticks ----
	var eye: Node3D = eye_scr.new() as Node3D
	root.add_child(eye)
	eye.call("configure", _eye_rec(), defaults, 2)
	eye.global_position = Vector3.ZERO
	await process_frame
	var eplayer := LanePlayer.new()
	root.add_child(eplayer)
	await process_frame
	eye.call("set_player", eplayer)
	eplayer.global_position = Vector3(6.0, 0.0, 0.0)
	_check(is_equal_approx(_band_of(eye), 0.0),
		"eye significance no-camera full rate 0.0 (band fn present)")
	var cam2 := Camera3D.new()
	root.add_child(cam2)
	cam2.global_position = Vector3(50.0, 0.0, 0.0)
	cam2.make_current()
	await process_frame
	_check(is_equal_approx(_band_of(eye), 0.05),
		"eye significance 50 m viewer -> 0.05 s band")
	eye.call("tick", 0.02)
	eye.call("tick", 0.02)
	eye.call("tick", 0.02)
	# First tick bypass processes (seen 0.02); next two gated (acc 0.04 < 0.05).
	_check(is_equal_approx(float(eye.get("_seen_seconds")), 0.02),
		"eye far band: seen accumulates only on processed ticks seen=%.3f (expect 0.02)" % float(eye.get("_seen_seconds")))
	cam2.queue_free()
	eye.queue_free()
	eplayer.queue_free()

	_finish()
