extends SceneTree
## Owning probe for TAT-2 #120 + #121 + #122 (turret/alarm device territory).
##
##   tools/godot --headless --path game --script res://tests/probe_turret_120_122.gd
##
## Prints one OK/FAIL line per check plus the stable gate marker:
##   TURRET_120_122_SUMMARY: fails=0 passed=21
##
## #120 (swivel timing): trapezoid patrol honors the authored pause (dwell at
## each end) and reset (return-to-patrol blend); the alarm reads the
## variant-root 3.0 s pause, not the family 2.0 s fallback.
##   - turret base (BP_SecurityTurret_C): 90 deg / 12 s / pause 1 s / reset 3 s
##     [extracted/.../BP_SecurityTurret.json CDO + devices_runtime.json
##     turret.variants.BP_SecurityTurret_C.metric]
##   - alarm variants: `_swivelPauseSeconds = 3.0` at the variant root
##     [BP_MagicAlarm*.json CDO + devices_runtime.json alarm_eye.variants.*]
## #121 (turret audio): fire -> beeps, alarm streak -> alert, idle -> alive
## loop (position-keyed sustained like alarm_eye), activation -> switch.
## Authored CDO OnEvent/TriggeredEvent/WarningEvent + lever row
## [BP_SecurityTurret.json Properties OnEvent/TriggeredEvent/WarningEvent +
## extracted/json/Audio/Events/Objects/SecurityTurret/Play_*].
## #122 (projectile cover): the authored 10 damage
## [BP_Projectile_SecurityTurret.json Damage.DamageAmount.Value 10.0] applies
## to guards (take_knockout) and civilians (take_damage), never a silent
## absorb. Device-side only: mocks stand in for guard_ai/civilian_npc.
##
## Headless, loads no map. Does NOT overlap probe_turret_tracking.gd (that
## probe owns #94 presentation/tracking and must stay green untouched).
##
## NOTE: scripts are loaded at runtime via load(), not const preload: a
## const-preloaded device script hangs on .new() in this tree (pre-existing,
## reproduces on main without these changes; suite 70.6 already uses load()).

const DEVICES_JSON := "res://data/generated/gameplay/devices_runtime.json"
const TURRET_BASE_ID := "old_manor/OldManor_Gameplay:BP_SecurityTurret_C_10"
const TURRET_90_ID := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_90_C_1"
const TURRET_180_ID := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_180_C_1"
const ALARM_ID := "guildhall/Guildhall_Gameplay:BP_MagicAlarm_LongRange_Narrow_C_0"

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("TURRET_120_122 OK ", line)
	else:
		_fails += 1
		printerr("TURRET_120_122 FAIL ", line)


func _load_devices() -> Dictionary:
	if not FileAccess.file_exists(DEVICES_JSON):
		return {}
	var f := FileAccess.open(DEVICES_JSON, FileAccess.READ)
	var doc: Variant = JSON.parse_string(f.get_as_text())
	if not (doc is Dictionary):
		return {}
	var stats: Dictionary = (doc as Dictionary).get("stats", {}) as Dictionary
	var defaults: Dictionary = stats.get("family_defaults", {}) as Dictionary
	var rec_by_id: Dictionary = {}
	for map_v in ((doc as Dictionary).get("maps", {}) as Dictionary).values():
		for rec_v in ((map_v as Dictionary).get("devices", []) as Array):
			if rec_v is Dictionary:
				rec_by_id[str((rec_v as Dictionary).get("id", ""))] = rec_v
	return { "defaults": defaults, "recs": rec_by_id }


func _yaw_deg(n: Node3D) -> float:
	return rad_to_deg(n.rotation.y)


func _run() -> void:
	await process_frame
	var turret_script: GDScript = load("res://src/devices/security_turret.gd") as GDScript
	var alarm_script: GDScript = load("res://src/devices/alarm_eye.gd") as GDScript
	var projectile_script: GDScript = load("res://src/devices/turret_projectile.gd") as GDScript
	var loaded: Dictionary = _load_devices()
	if loaded.is_empty():
		printerr("TURRET_120_122 FAIL devices_runtime.json missing")
		print("TURRET_120_122_SUMMARY: fails=1 passed=0")
		quit(1)
		return
	var defaults: Dictionary = loaded["defaults"] as Dictionary
	var recs: Dictionary = loaded["recs"] as Dictionary
	var base_rec: Dictionary = recs.get(TURRET_BASE_ID, {}) as Dictionary
	var sweep_rec: Dictionary = recs.get(TURRET_90_ID, {}) as Dictionary
	var still_rec: Dictionary = recs.get(TURRET_180_ID, {}) as Dictionary
	var alarm_rec: Dictionary = recs.get(ALARM_ID, {}) as Dictionary
	if base_rec.is_empty() or sweep_rec.is_empty() or still_rec.is_empty() or alarm_rec.is_empty():
		printerr("TURRET_120_122 FAIL record missing")
		print("TURRET_120_122_SUMMARY: fails=1 passed=0")
		quit(1)
		return

	# #120a: turret base reads authored pause/reset (no invented values).
	var base: Node3D = turret_script.new() as Node3D
	root.add_child(base)
	base.call("configure", base_rec, defaults, 2)
	_check(is_equal_approx(float(base.get("swivel_angle_deg")), 90.0),
		"turret base angle 90 deg (%s)" % str(base.get("swivel_angle_deg")))
	_check(is_equal_approx(float(base.get("swivel_seconds")), 12.0),
		"turret base seconds 12 s (%s)" % str(base.get("swivel_seconds")))
	_check(is_equal_approx(float(base.get("swivel_pause_seconds")), 1.0),
		"turret base pause 1 s (%s)" % str(base.get("swivel_pause_seconds")))
	_check(is_equal_approx(float(base.get("swivel_reset_seconds")), 3.0),
		"turret base reset 3 s (%s)" % str(base.get("swivel_reset_seconds")))

	# #120b: 90-variant trapezoid holds during the pause window, then travels.
	var sweep: Node3D = turret_script.new() as Node3D
	root.add_child(sweep)
	sweep.call("configure", sweep_rec, defaults, 2)
	sweep.global_position = Vector3(-50.0, 0.0, 0.0)
	await process_frame
	# Virgin pose opens with the +amp dwell (pause 1 s): 0.25 s and 0.75 s match.
	sweep.call("tick", 0.25)
	var yaw_a: float = _yaw_deg(sweep)
	sweep.call("tick", 0.5)
	var yaw_b: float = _yaw_deg(sweep)
	_check(absf(yaw_a - 22.5) < 1.0 and absf(yaw_b - 22.5) < 1.0,
		"trapezoid dwells +amp during pause yaw_a=%.2f yaw_b=%.2f" % [yaw_a, yaw_b])
	# Past the 1 s dwell the gun travels toward -amp (mid-travel ~0 at 1.5 s).
	sweep.call("tick", 0.75)
	var yaw_c: float = _yaw_deg(sweep)
	_check(absf(yaw_c) < 6.0,
		"trapezoid travels after pause yaw_c=%.2f expect~0" % yaw_c)

	# #120c: static 180 row never drifts.
	var still: Node3D = turret_script.new() as Node3D
	root.add_child(still)
	still.call("configure", still_rec, defaults, 2)
	still.global_position = Vector3(50.0, 0.0, 0.0)
	still.call("tick", 2.0)
	_check(is_equal_approx(still.rotation.y, 0.0),
		"static 180 holds yaw=%.3f" % rad_to_deg(still.rotation.y))

	# #120d: reset blends back to patrol instead of snapping.
	var track: Node3D = turret_script.new() as Node3D
	root.add_child(track)
	track.call("configure", sweep_rec, defaults, 2)
	track.global_position = Vector3.ZERO
	await process_frame
	var tplayer := ProbePlayer.new()
	root.add_child(tplayer)
	tplayer.global_position = Vector3(6.0, 0.0, 0.0)
	track.call("set_player", tplayer)
	track.call("tick", 0.01)
	var yaw_track: float = _yaw_deg(track)
	# Drop the player: the first resume tick must NOT snap to the patrol
	# target (+22.5 dwell) while reset (1 s) is pending.
	track.call("set_player", null)
	# Point the resolver at nothing by freeing the player reference.
	tplayer.queue_free()
	await process_frame
	var stray := ProbePlayer.new()
	# Park the stray far outside 12 m so can_see is false and memory is empty.
	root.add_child(stray)
	stray.global_position = Vector3(500.0, 0.0, 0.0)
	track.call("set_player", stray)
	# Force memory empty: last seen was (6,0,0), stray is 494 m away.
	track.call("tick", 0.1)
	var yaw_resume: float = _yaw_deg(track)
	_check(absf(yaw_resume - yaw_track) < absf(22.5 - yaw_track),
		"reset blends yaw_track=%.2f resume=%.2f (not snapped to 22.5)" % [yaw_track, yaw_resume])
	track.queue_free()
	stray.queue_free()

	# #120e: alarm reads the variant-root 3.0 s pause, not the family 2.0 s.
	# Difficulty 2 (Normal) pin corrected with cite (rule 3): authored
	# BP_MagicAlarm _difficultyToSwivelSettingsMap Normal row has
	# SwivelPauseSecondsMultiplier=0.66 (UseMultiplierInsteadOfSeconds=true),
	# so 3.0 x 0.66 = 1.98 s is the AUTHORED Normal pause (06-95:
	# docs/re_validation/06_ai_devices.md:256; devices_runtime.json
	# alarm_eye variants BP_MagicAlarm_LongRange_Narrow_C map Normal row).
	# The old flat-3.0 pin contradicted that dump; code is correct.
	var eye: Node3D = alarm_script.new() as Node3D
	root.add_child(eye)
	eye.call("configure", alarm_rec, defaults, 2)
	_check(is_equal_approx(float(eye.get("swivel_pause_seconds")), 1.98),
		"alarm variant pause 1.98 s Normal 3.0x0.66 (%s)" % str(eye.get("swivel_pause_seconds")))
	var off_a: float = float(eye.call("_swivel_offset_rad"))
	eye.set("_time", 0.5)
	var off_b: float = float(eye.call("_swivel_offset_rad"))
	_check(is_equal_approx(off_a, off_b) and absf(off_a) > 0.01,
		"alarm dwells during pause off_a=%.4f off_b=%.4f" % [off_a, off_b])
	eye.set("_time", 3.5)
	var off_c: float = float(eye.call("_swivel_offset_rad"))
	_check(absf(off_c - off_a) > 0.01,
		"alarm travels after pause off_c=%.4f" % off_c)
	eye.queue_free()

	# #121: fire coincides with beeps, alarm streak with alert, idle with loop.
	var gun: Node3D = turret_script.new() as Node3D
	root.add_child(gun)
	gun.call("configure", base_rec, defaults, 2)
	gun.global_position = Vector3.ZERO
	await process_frame
	var shooter_player := ProbePlayer.new()
	root.add_child(shooter_player)
	shooter_player.global_position = Vector3(6.0, 0.0, 0.0)
	gun.call("set_player", shooter_player)
	gun.call("tick", 0.01)
	var fired_ok: bool = int(gun.get("shots_fired")) == 1 \
		and str(gun.get("_last_beeps_cue")) == "turret_beeps"
	_check(fired_ok,
		"fire->beeps shots=%d %s" % [int(gun.get("shots_fired")), str(gun.get("_last_beeps_cue"))])
	_check(str(gun.get("_last_alive_cue")) == "turret_alive_loop",
		"idle starts alive loop cue=%s" % str(gun.get("_last_alive_cue")))
	# Sustain detection past the Normal 1.0 s alarm delay: alert fires.
	gun.call("tick", 0.6)
	gun.call("tick", 0.6)
	var alert_ok: bool = bool(gun.get("alarm_raised")) \
		and str(gun.get("_last_alert_cue")) == "turret_alert"
	_check(alert_ok,
		"alarm->alert raised=%s %s" % [
			str(gun.get("alarm_raised")),
			str(gun.get("_last_alert_cue")),
		])
	# Activation edge plays the lever switch (triggered variant starts off).
	var trig_rec: Dictionary = recs.get(
		"guildhall/Guildhall_Gameplay:BP_SecurityTurret_C_50", {}) as Dictionary
	var trig: Node3D = turret_script.new() as Node3D
	root.add_child(trig)
	trig.call("configure", trig_rec, defaults, 2)
	_check(not bool(trig.get("is_on")) and str(trig.get("_last_switch_cue")) == "",
		"triggered variant starts off silent")
	trig.call("activate_from", null)
	var switch_ok: bool = bool(trig.get("is_on")) \
		and str(trig.get("_last_switch_cue")) == "turret_switch"
	_check(switch_ok,
		"activation emits switch cue=%s" % str(trig.get("_last_switch_cue")))
	# Death stops the sustained loop handle.
	gun.call("take_damage", 10.0) # C8 authored Defense_Small 10.0 (pre-C8 150)
	gun.call("tick", 0.1)
	var dead_ok: bool = not bool(gun.get("alive")) \
		and not bool(gun.get("_alive_loop_started"))
	var dead_loop: bool = not bool(gun.get("_alive_loop_started"))
	_check(dead_ok,
		"death stops loop alive=%s loop=%s" % [str(gun.get("alive")), str(dead_loop)])
	gun.queue_free()
	trig.queue_free()
	shooter_player.queue_free()

	# #122: guards/civilians are damaged, never silently absorbed.
	var bolt: Node = projectile_script.new()
	root.add_child(bolt)
	bolt.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var mg := MockGuard.new()
	root.add_child(mg)
	var ok_guard: bool = bool(bolt.call("_impact", mg))
	_check(ok_guard and mg.ko_calls == 1 and is_equal_approx(mg.ko_damage, 10.0),
		"guard takes 10 dmg calls=%d dmg=%.1f" % [mg.ko_calls, mg.ko_damage])
	mg.queue_free()

	var bolt2: Node = projectile_script.new()
	root.add_child(bolt2)
	bolt2.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var mc := MockCivilian.new()
	root.add_child(mc)
	var ok_civ: bool = bool(bolt2.call("_impact", mc))
	_check(ok_civ and mc.dmg_calls == 1 and is_equal_approx(mc.hp, 30.0),
		"civilian takes 10 dmg hp=%.1f" % mc.hp)
	mc.queue_free()

	var bolt3: Node = projectile_script.new()
	root.add_child(bolt3)
	bolt3.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var victim := ProbePlayer.new()
	root.add_child(victim)
	var ok_player: bool = bool(bolt3.call("_impact", victim))
	_check(ok_player and is_equal_approx(victim.hp, 90.0),
		"player takes 10 dmg hp=%.1f" % victim.hp)
	victim.queue_free()

	var bolt4: Node = projectile_script.new()
	root.add_child(bolt4)
	bolt4.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var wall := MockWall.new()
	root.add_child(wall)
	var ok_wall: bool = bool(bolt4.call("_impact", wall))
	_check(ok_wall,
		"world body consumes bolt without damage hooks")
	wall.queue_free()

	base.queue_free()
	sweep.queue_free()
	still.queue_free()
	print("TURRET_120_122_SUMMARY: fails=%d passed=%d" % [_fails, _checks - _fails])
	await process_frame
	# Leak gate: one-shots still playing at quit() survive in script mode
	# (AudioManager._exit_tree never runs) — sanctioned cleanup + drain
	# (30 frames: 8 raced on this host; wrapper pattern, run_tests.gd:11527).
	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
		for _i: int in range(30):
			await process_frame
	quit(0 if _fails == 0 else 1)


class ProbePlayer extends CharacterBody3D:
	var hp: float = 100.0

	func body_height_m() -> float:
		return 1.78

	func take_damage(amount: float, _source: String = "") -> void:
		hp = maxf(0.0, hp - amount)


class MockGuard extends Node3D:
	var ko_damage: float = 0.0
	var ko_calls: int = 0

	func take_knockout(dmg: float) -> void:
		ko_calls += 1
		ko_damage += dmg


class MockCivilian extends Node3D:
	var hp: float = 40.0
	var dmg_calls: int = 0

	func take_damage(amount: float, _source: String = "") -> void:
		dmg_calls += 1
		hp = maxf(0.0, hp - amount)


class MockWall extends Node3D:
	## World-body stand-in: no damage hooks, so the bolt is only consumed.
	var is_world_body: bool = true
