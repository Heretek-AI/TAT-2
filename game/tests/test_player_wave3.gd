extends SceneTree
## Wave 3 HIGH regressions: H-H10 (dash/dodge horizontal velocity) and
## H-H13 (SpotLight3D cone + global-basis directional occlusion).
##
## These are behaviour tests, not source greps:
##   * H-H10 steps real physics frames on a CharacterBody3D and asserts the
##     dash/dodge impulse survives past the first frame (the pre-fix physics
##     branch zeroed velocity.x/z every frame), that a wall stops the dash,
##     that the impulse decays after the authored window, and that a stagger
##     still zeroes horizontal velocity.
##   * H-H13 lights a synthetic SpotLight3D and samples inside/outside/behind
##     its cone, then raycasts a rotated DirectionalLight3D against a wall to
##     prove occlusion follows the global basis, not the local one.
##
## Run:
##   XDG_DATA_HOME=/tmp/opencode/w3-player-data tools/godot --headless --path game \
##     --script res://tests/test_player_wave3.gd

const LightProbeScript := preload("res://src/stealth/light_probe.gd")
const DASH_SPEED_EXPECTED: float = 8.0 # thief_character.DASH_SPEED_BOOST
const DODGE_DISTANCE: float = 3.0 # thief_character.DODGE_DISTANCE
const DODGE_DURATION: float = 0.3 # thief_character.DODGE_DURATION
const DODGE_SPEED_EXPECTED: float = DODGE_DISTANCE / DODGE_DURATION # 10 m/s
const AMBIENT_FLOOR: float = 0.08 # light_probe.sample_visibility ambient

var fails: int = 0
var checks: int = 0
var ThiefScript: GDScript = null
var _arena: Node3D


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		fails += 1


func _horiz(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _near(a: float, b: float, eps: float = 0.35) -> bool:
	return absf(a - b) <= eps


func _playing_state() -> Node:
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		gs = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)
		var carried: Variant = gs.get("carried_loot")
		if carried is Array:
			(carried as Array).clear()
	return gs


func _make_static_box(parent: Node, pos: Vector3, size: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _spawn_player(pos: Vector3) -> CharacterBody3D:
	var p: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	_arena.add_child(p)
	p.global_position = pos
	return p


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	ThiefScript = load("res://src/player/thief_character.gd") as GDScript
	if ThiefScript == null:
		printerr("FAIL: thief_character.gd failed to load")
		fails += 1
		print("PLAYER_WAVE3_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	_playing_state()
	_arena = Node3D.new()
	root.add_child(_arena)
	_make_static_box(_arena, Vector3(0.0, -0.5, 0.0), Vector3(200.0, 1.0, 200.0))
	await physics_frame
	await physics_frame

	await _test_dash_preserves_velocity()
	await _test_dodge_preserves_velocity()
	await _test_air_dodge_preserves_velocity()
	await _test_dash_wall_stops()
	await _test_stagger_still_zeroes()
	await _test_spot_cone()
	await _test_directional_global_basis()

	print("PLAYER_WAVE3_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


## H-H10: the 8 m/s dash impulse must survive the physics frames after
## `_use_dash()` and only then decay through the steer lerp.
func _test_dash_preserves_velocity() -> void:
	var p := _spawn_player(Vector3(0.0, 0.0, 0.0))
	await physics_frame
	await physics_frame
	p.set("dash_cooldown", 0.0)
	p.set("dash_active", false)
	p.set(
		"velocity",
		Vector3(0.0, 0.0, -0.4),
	) # W2 gate fixture: >0.5cm threshold via planar 0.4, boost-dominated (~8.4)
	p.call("_use_dash")
	var v_start: float = _horiz(p.velocity)
	_check(_near(v_start, DASH_SPEED_EXPECTED, 0.5),
		"H-H10 dash sets ~8 m/s horizontal (got %.3f)" % v_start)
	for i: int in range(3):
		await physics_frame
	var v_mid: float = _horiz(p.velocity)
	_check(_near(v_mid, DASH_SPEED_EXPECTED, 0.5),
		"H-H10 dash keeps ~8 m/s across 3 physics frames (got %.3f)" % v_mid)
	# Past the authored 0.2 s window, no input: the steer lerp decays it.
	for i: int in range(18):
		await physics_frame
	var v_after: float = _horiz(p.velocity)
	_check(v_after < 2.0,
		"H-H10 dash impulse decays after the 0.2 s window (got %.3f)" % v_after)
	p.queue_free()
	await process_frame
	await physics_frame


## H-H10: the dodge impulse is DODGE_DISTANCE / DODGE_DURATION = 10 m/s and
## must also survive across frames.
func _test_dodge_preserves_velocity() -> void:
	var p := _spawn_player(Vector3(12.0, 0.0, 0.0))
	await physics_frame
	await physics_frame
	p.set("dodge_cooldown", 0.0)
	p.set("dodge_active", false)
	p.call("_do_dodge")
	var v_start: float = _horiz(p.velocity)
	_check(_near(v_start, DODGE_SPEED_EXPECTED, 0.5),
		"H-H10 dodge sets ~10 m/s horizontal (got %.3f)" % v_start)
	for i: int in range(3):
		await physics_frame
	var v_mid: float = _horiz(p.velocity)
	_check(_near(v_mid, DODGE_SPEED_EXPECTED, 0.5),
		"H-H10 dodge keeps ~10 m/s across 3 physics frames (got %.3f)" % v_mid)
	p.queue_free()
	await process_frame
	await physics_frame


## H-H10: an airborne `_do_dodge()` routes through `_do_jump_dodge()`; the
## horizontal 10 m/s component is the same contract while gravity owns y.
func _test_air_dodge_preserves_velocity() -> void:
	var p := _spawn_player(Vector3(24.0, 6.0, 0.0))
	await physics_frame
	p.set("dodge_cooldown", 0.0)
	p.set("dodge_active", false)
	var was_airborne: bool = not p.is_on_floor()
	p.call("_do_dodge")
	var v_start: float = _horiz(p.velocity)
	var air_msg: String = "H-H10 airborne dodge starts at ~10 m/s horizontal (air=%s got %.3f)" % [
		str(was_airborne),
		v_start,
	]
	_check(was_airborne and _near(v_start, DODGE_SPEED_EXPECTED, 0.5), air_msg)
	for i: int in range(3):
		await physics_frame
	var v_mid: float = _horiz(p.velocity)
	_check(_near(v_mid, DODGE_SPEED_EXPECTED, 0.5),
		"H-H10 airborne dodge keeps ~10 m/s across 3 physics frames (got %.3f)" % v_mid)
	p.queue_free()
	await process_frame
	await physics_frame


## H-H10: collisions must still resolve. A head-on wall stops the 8 m/s dash
## and the capsule never crosses the wall face.
func _test_dash_wall_stops() -> void:
	var p := _spawn_player(Vector3(48.0, 0.0, 0.0))
	# Wall face toward the player at z = -1.3 (box centre -1.5, half depth 0.2).
	_make_static_box(_arena, Vector3(48.0, 1.5, -1.5), Vector3(6.0, 4.0, 0.4))
	await physics_frame
	await physics_frame
	p.set("dash_cooldown", 0.0)
	p.set("dash_active", false)
	p.set(
		"velocity",
		Vector3(0.0, 0.0, -0.4),
	) # W2 gate fixture: >0.5cm threshold via planar 0.4, boost-dominated (~8.4)
	p.call("_use_dash")
	for i: int in range(14):
		await physics_frame
	var z: float = p.global_position.z
	var v_now: float = _horiz(p.velocity)
	var moved := z < -0.3
	var stopped := z > -1.3
	_check(moved and stopped and v_now < 2.0,
		"H-H10 dash stops at the wall without tunnelling (z=%.3f v=%.3f)" % [z, v_now])
	p.queue_free()
	await process_frame
	await physics_frame


## H-H10 guard: the stagger branch must still zero horizontal velocity even
## when the body is given a slide impulse.
func _test_stagger_still_zeroes() -> void:
	var p := _spawn_player(Vector3(72.0, 0.0, 0.0))
	await physics_frame
	await physics_frame
	p.call("apply_stagger", 0.5, "wave3", "base")
	p.velocity = Vector3(5.0, 0.0, -5.0)
	await physics_frame
	var v_now: float = _horiz(p.velocity)
	_check(v_now < 0.01,
		"H-H10 stagger still zeroes horizontal velocity (got %.3f)" % v_now)
	p.queue_free()
	await process_frame
	await physics_frame


## H-H13: a SpotLight3D illuminates only inside its `spot_angle` half-angle
## around its forward axis (-global_basis.z).
func _test_spot_cone() -> void:
	var probe: Node = LightProbeScript.new()
	_arena.add_child(probe)
	var spot := SpotLight3D.new()
	_arena.add_child(spot)
	spot.global_position = Vector3(0.0, 2.0, 0.0)
	spot.light_energy = 1.0
	spot.spot_range = 10.0
	spot.spot_angle = 30.0
	spot.visible = true
	probe.call("register_light", spot)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	var inside: float = float(probe.call("sample_visibility", Vector3(0.0, 2.0, -3.0), space))
	var behind: float = float(probe.call("sample_visibility", Vector3(0.0, 2.0, 3.0), space))
	var outside: float = float(probe.call("sample_visibility", Vector3(3.0, 2.0, -3.0), space))
	_check(inside > AMBIENT_FLOOR + 0.1,
		"H-H13 spot lights a point inside the 30 deg cone (vis %.3f)" % inside)
	_check(_near(behind, AMBIENT_FLOOR, 0.01),
		"H-H13 spot adds no local light behind the cone (vis %.3f)" % behind)
	_check(_near(outside, AMBIENT_FLOOR, 0.01),
		"H-H13 spot adds no local light outside the cone (vis %.3f)" % outside)
	spot.queue_free()
	probe.queue_free()
	await process_frame
	await physics_frame


## H-H13: directional occlusion follows the light's GLOBAL basis. A rotated
## parent leaves the light's local basis at identity, so the pre-fix local
## `light.basis` ray still points +Z while the real light axis is +X.
func _test_directional_global_basis() -> void:
	var probe: Node = LightProbeScript.new()
	_arena.add_child(probe)
	# Wall on +Z of the sample; the default directional source axis is +Z.
	_make_static_box(_arena, Vector3(100.0, 2.0, 3.0), Vector3(6.0, 6.0, 0.4))
	var pivot := Node3D.new()
	_arena.add_child(pivot)
	var dl := DirectionalLight3D.new()
	pivot.add_child(dl)
	dl.light_energy = 1.0
	dl.rotation = Vector3.ZERO
	probe.call("register_light", dl)
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.get_world_3d().direct_space_state
	var occluded: float = float(probe.call("sample_visibility", Vector3(100.0, 2.0, 0.0), space))
	_check(_near(occluded, AMBIENT_FLOOR, 0.01),
		"H-H13 directional occluded by a wall on its global axis (vis %.3f)" % occluded)

	# Rotate the PARENT 90 deg about Y. The light's local basis stays identity;
	# its global axis now runs along X, so the +Z wall must not block. The
	# pre-fix local-basis code keeps reporting occlusion here.
	pivot.rotation = Vector3(0.0, PI * 0.5, 0.0)
	await physics_frame
	var local_dir: Vector3 = (dl.basis * Vector3(0.0, 0.0, 1.0)).normalized()
	var global_dir: Vector3 = (dl.global_basis * Vector3(0.0, 0.0, 1.0)).normalized()
	var basis_delta: float = local_dir.distance_to(global_dir)
	_check(basis_delta > 0.5,
		"H-H13 rotated parent makes local/global bases differ (d=%.3f)" % basis_delta)
	var clear: float = float(probe.call("sample_visibility", Vector3(100.0, 2.0, -8.0), space))
	_check(clear > AMBIENT_FLOOR + 0.1,
		"H-H13 directional is clear along its global axis, not the local one (vis %.3f)" % clear)
	dl.queue_free()
	pivot.queue_free()
	probe.queue_free()
	await process_frame
	await physics_frame
