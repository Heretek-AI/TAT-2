extends SceneTree
## Movement M1/M2 regression (docs/re_validation/_fresh_05_player_gadgets.md):
##  M1 05-32leg[M1-crouch]: standing up from crouch must headroom-test the
##      authored standing capsule (1.78 m vs crouched 1.0 m); blocked -> stay
##      crouched. Clear -> stand.
##  M2: jump must honour coyote time (0.10 s after leaving floor) and input
##      buffering (0.10 s press before landing fires on landing). Both are
##      PORT_DECISION in thief_character.gd (no Coyote/JumpBuffer fields in
##      the UE dumps); this suite pins the port behaviour only.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_movement_m1_m2.gd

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
	# Position before entering the tree (test_traversal_routes pattern).
	sb.position = pos
	parent.add_child(sb)
	return sb


func _crouch_press() -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = "crouch"
	ev.pressed = true
	return ev


func _capsule(player: CharacterBody3D) -> CapsuleShape3D:
	var cs: CollisionShape3D = player.get("col_shape") as CollisionShape3D
	if cs == null:
		return null
	return cs.shape as CapsuleShape3D


func _force_crouch(player: CharacterBody3D) -> void:
	# Fixture setup only (restore a known crouched body between legs).
	player.set("is_crouching", true)
	var cap: CapsuleShape3D = _capsule(player)
	var cs: CollisionShape3D = player.get("col_shape") as CollisionShape3D
	if cap != null:
		cap.height = 1.0
	if cs != null:
		cs.position.y = 0.5


func _await_grounded(player: CharacterBody3D, max_frames: int) -> bool:
	for _i: int in range(max_frames):
		await physics_frame
		if player.is_on_floor():
			return true
	return player.is_on_floor()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		gs = root.get_node_or_null("/root/GameState")
	if gs == null:
		printerr("FAIL: GameState autoload missing")
		fails += 1
		quit(1)
		return
	gs.set("state", "playing")
	gs.set("thief_id", "spider")
	gs.set("difficulty", 2)

	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript

	var arena := Node3D.new()
	arena.name = "M1M2Arena"
	root.add_child(arena)
	# Main floor slab, top y=0, spanning every rig below.
	_add_static_box(arena, Vector3(20.0, -0.5, 0.0), Vector3(140.0, 1.0, 60.0))
	# Coyote ledge: platform top y=1.0 at x=20 (walk off its -Z edge, fall 1.0 m).
	_add_static_box(arena, Vector3(20.0, 0.5, 0.0), Vector3(6.0, 1.0, 4.0))

	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	player.set_physics_process(false)
	arena.add_child(player)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation = Vector3.ZERO
	await process_frame
	await process_frame
	player.set_physics_process(true)
	var settled: bool = await _await_grounded(player, 30)
	_check(settled, "M1M2.0 player settles grounded on the rig floor",
		"M1M2.0 player never grounded: y=" + str(player.global_position.y))

	# -- M1: crouch -> stand under a low ceiling (clearance 1.4 m: fits the
	#    1.0 m crouched capsule, blocks the 1.78 m standing capsule). -------
	var ceiling: StaticBody3D = _add_static_box(
		arena, Vector3(0.0, 1.55, 0.0), Vector3(4.0, 0.3, 4.0))
	await physics_frame
	await physics_frame
	# Go crouched through the real input path, then try to stand.
	player.call("_unhandled_input", _crouch_press())
	var went_crouch: bool = bool(player.get("is_crouching")) == true
	player.call("_unhandled_input", _crouch_press())
	var blocked_stays_crouch: bool = bool(player.get("is_crouching")) == true
	var cap_blocked: CapsuleShape3D = _capsule(player)
	var blocked_h: float = cap_blocked.height if cap_blocked != null else -1.0
	_check(went_crouch and blocked_stays_crouch and is_equal_approx(blocked_h, 1.0),
		"M1 crouch->stand under 1.4 m ceiling stays crouched (capsule 1.0 m)",
		"M1 crouch->stand under 1.4 m ceiling STOOD UP: crouched_before=" + str(went_crouch)
		+ " still_crouched=" + str(blocked_stays_crouch) + " capsule_h=" + str(blocked_h))

	# Remove the ceiling: the same stand attempt must now succeed.
	_force_crouch(player)
	ceiling.queue_free()
	await physics_frame
	await physics_frame
	await physics_frame
	player.call("_unhandled_input", _crouch_press())
	var stands_clear: bool = bool(player.get("is_crouching")) == false
	var cap_clear: CapsuleShape3D = _capsule(player)
	var clear_h: float = cap_clear.height if cap_clear != null else -1.0
	_check(stands_clear and is_equal_approx(clear_h, 1.78),
		"M1 crouch->stand with clear headroom stands (capsule 1.78 m)",
		"M1 crouch->stand with clear headroom REFUSED: standing=" + str(stands_clear)
		+ " capsule_h=" + str(clear_h))

	# -- M2 coyote: walk off the ledge, press jump on the first airborne
	#    tick (well inside 0.10 s). Must jump via the normal impulse. -------
	player.set_physics_process(false)
	player.global_position = Vector3(20.0, 1.05, 1.2)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.set_physics_process(true)
	await _await_grounded(player, 30)
	Input.action_press("move_forward")
	var coyote_jumped: bool = false
	var coyote_air_seen: int = 0
	var coyote_vy: float = 0.0
	for _i: int in range(240):
		await physics_frame
		coyote_vy = player.velocity.y
		if coyote_vy > 1.0:
			coyote_jumped = true
			break
		if not player.is_on_floor():
			coyote_air_seen += 1
			if coyote_air_seen == 1:
				Input.action_release("move_forward")
				Input.action_press("jump")
		elif coyote_air_seen > 0:
			break # landed again without jumping: window missed
	Input.action_release("move_forward")
	Input.action_release("jump")
	_check(coyote_jumped,
		"M2 coyote: jump pressed just after ledge exit fires (vy=" + str(snappedf(coyote_vy, 0.01)) + ")",
		"M2 coyote: jump pressed just after ledge exit did NOT fire: air_seen="
		+ str(coyote_air_seen) + " vy=" + str(snappedf(coyote_vy, 0.01))
		+ " y=" + str(snappedf(player.global_position.y, 0.01)))

	# -- M2 buffer: fall from 1.2 m, press jump ~0.05 s before landing
	#    (inside the 0.10 s buffer, long past any coyote). Must fire on
	#    landing. ------------------------------------------------------------
	player.set_physics_process(false)
	player.global_position = Vector3(40.0, 1.2, 0.0)
	player.velocity = Vector3.ZERO
	player.rotation = Vector3.ZERO
	player.set_physics_process(true)
	Input.action_release("jump")
	var buffer_pressed: bool = false
	var buffer_jumped: bool = false
	var buffer_vy: float = 0.0
	var press_y: float = -1.0
	var grounded_after_press: int = 0
	for _i: int in range(160):
		await physics_frame
		buffer_vy = player.velocity.y
		if buffer_vy > 1.0:
			buffer_jumped = true
			break
		if not buffer_pressed and player.velocity.y < 0.0 and player.global_position.y < 0.25:
			Input.action_press("jump")
			buffer_pressed = true
			press_y = player.global_position.y
		elif buffer_pressed and player.is_on_floor():
			grounded_after_press += 1
			if grounded_after_press >= 3:
				break
	Input.action_release("jump")
	_check(buffer_pressed and buffer_jumped,
		"M2 buffer: jump pressed just before landing fires on landing (vy=" + str(snappedf(buffer_vy, 0.01)) + ")",
		"M2 buffer: jump pressed before landing did NOT fire on landing: pressed="
		+ str(buffer_pressed) + " press_y=" + str(snappedf(press_y, 0.01))
		+ " vy=" + str(snappedf(buffer_vy, 0.01)) + " y=" + str(snappedf(player.global_position.y, 0.01)))

	arena.queue_free()
	await process_frame
	await process_frame
	print("MOVEMENT_M1_M2_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
