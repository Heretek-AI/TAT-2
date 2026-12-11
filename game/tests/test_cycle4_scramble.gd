extends SceneTree
## Cycle4-05 T1 (05-17): the authored scramble system is consumed by
## thief_character.gd, replacing the wall-climb-tick substitute.
##
## Authored proof (re-verified live on HEAD bc9b85fd):
##   extracted/json/Character/Player/BP_Player_Base.json CharMoveComp:
##     _scrambleEnabled=true, TryToAutoMantleDuringScramble=true,
##     _scrambleSettings {ScrambleSpeed 100.0, ScrambleSpeedBaseRatio 1.0,
##       StartBoostHeight 50.0, duration 0.25, MaxAngleFacing 40.0,
##       JumpEnabled false},
##     _surfaceScrambleSettingOverrides SurfaceType12 {ScrambleSpeed 250.0,
##       duration 120.0, ExpirationDelay 0.05, MaxAngleFacing 40.0, ...},
##       SurfaceType13 {ScrambleSpeed 125.0, duration 120.0, ...};
##     GA_Traversal_Climb SuperStruct=OSEGameplayAbility_CharacterScramble.
##   Producer tools/parse_gameplay.py build_scramble_ledge emits these into
##   generated character_movement.json (scramble / surface_scramble /
##   surface_scramble_by_name); pre-fix the consumer read none of them
##   (grep scramble game/src = comment only) and _tick_wall_climb substituted
##   with the WallClimb dash window (Lattice detached after 0.1 s).
##
## Run: timeout 900 tools/godot_locked.sh --headless --path game \
##   --script res://tests/test_cycle4_scramble.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _add_static_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	if ThiefScript == null:
		_check(false, "thief script loads", "thief script failed to load")
		quit(1 if fails > 0 else 0)
		return
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "ScrambleArena"
	root.add_child(arena)
	_add_static_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	var lattice_wall: StaticBody3D = _add_static_box(
		arena, Vector3(6.0, 1.5, -1.0), Vector3(4.0, 3.0, 1.0))
	lattice_wall.set_meta("surface_type", "Lattice")
	var pipe_wall: StaticBody3D = _add_static_box(
		arena, Vector3(-6.0, 1.5, -1.0), Vector3(4.0, 3.0, 1.0))
	pipe_wall.set_meta("surface_type", "ClimbablePipe")

	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame
	await physics_frame
	await physics_frame

	# --- Resolver: authored scramble rows (base/ST12/ST13), JSON wins. ---
	var has_seam: bool = player.has_method("test_scramble_settings_for")
	_check(has_seam, "scramble resolver seam exists (test_scramble_settings_for)",
		"thief_character.gd has no scramble consumer seam (05-17 substitute still live)")
	var lat: Dictionary = player.call("test_scramble_settings_for", "Lattice") \
		if has_seam else {}
	var ivy: Dictionary = player.call("test_scramble_settings_for", "Ivy") \
		if has_seam else {}
	var pipe: Dictionary = player.call("test_scramble_settings_for", "ClimbablePipe") \
		if has_seam else {}
	_check(is_equal_approx(float(lat.get("scramble_speed_m_s", 0.0)), 2.5)
			and is_equal_approx(float(lat.get("duration_s", 0.0)), 120.0)
			and is_equal_approx(float(lat.get("max_angle_facing_deg", 0.0)), 40.0),
		"ST12 Lattice scramble = authored 250 cm/s for 120.0 s, MaxAngleFacing 40",
		"ST12 rec=%s" % str(lat))
	_check(is_equal_approx(float(ivy.get("scramble_speed_m_s", 0.0)), 1.25)
			and is_equal_approx(float(ivy.get("duration_s", 0.0)), 120.0),
		"ST13 Ivy scramble = authored 125 cm/s for 120.0 s",
		"ST13 rec=%s" % str(ivy))
	_check(is_equal_approx(float(pipe.get("scramble_speed_m_s", 0.0)), 1.0)
			and is_equal_approx(float(pipe.get("duration_s", 0.0)), 0.25),
		"no-override surface (ClimbablePipe) uses authored base scramble 100 cm/s / 0.25 s",
		"base rec=%s" % str(pipe))

	# --- Behaviour: Lattice sustains at scramble speed past the old 0.1 s
	# wall-climb dash window (substitute removed). ---
	var into_wall: Vector3 = Vector3(0.0, 0.0, -1.0)
	player.global_position = Vector3(6.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var lt1: bool = player.call("test_tick_wall_climb", 0.05, into_wall) == true
	var lt2: bool = player.call("test_tick_wall_climb", 0.05, into_wall) == true
	var lt3: bool = player.call("test_tick_wall_climb", 0.05, into_wall) == true
	var lat_vy: float = player.velocity.y
	_check(lt1 and lt2 and lt3 and lat_vy > 2.4,
		"Lattice scramble sustains 2.5 m/s past the 0.1 s dash window (duration 120.0 authored)",
		"Lattice t=%s/%s/%s vy=%.3f (pre-fix dash-detach at tick 3)" % [lt1, lt2, lt3, lat_vy])

	# --- Behaviour: base scramble (pipe) runs at 1.0 m/s for authored 0.25 s
	# then detaches; re-press re-arms via was_climbing reset. ---
	player.global_position = Vector3(-6.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var pt1: bool = player.call("test_tick_wall_climb", 0.05, into_wall) == true
	var pipe_vy: float = player.velocity.y
	var pt_alive: bool = pt1
	for _i: int in range(5):
		pt_alive = player.call("test_tick_wall_climb", 0.05, into_wall) == true
	# 6th tick: elapsed 0.30 > duration 0.25 -> detached on the 6th call,
	# so pt_alive (result of 6th call) must be false; first tick vy ~1.0.
	_check(pt1 and not pt_alive and absf(pipe_vy - 1.0) < 0.05,
		"base scramble climbs at authored 1.0 m/s and detaches after 0.25 s",
		"pipe t1=%s vy=%.3f final=%s (pre-fix dash was 2.5 m/s / 0.1 s)" % [pt1, pipe_vy, pt_alive])

	lattice_wall.queue_free()
	pipe_wall.queue_free()
	await physics_frame
	print("CYCLE4_SCRAMBLE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
