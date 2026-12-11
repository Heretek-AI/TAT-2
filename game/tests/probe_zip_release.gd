extends SceneTree
## #254 zipwire release probe (real input path).

var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: printerr("FAIL: ", msg); fails += 1


func _initialize() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		printerr("TRAVERSAL TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	root.add_child(arena)
	var floor_sb := StaticBody3D.new()
	floor_sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(40.0, 1.0, 40.0)
	cs.shape = bx
	floor_sb.add_child(cs)
	arena.add_child(floor_sb)
	floor_sb.global_position = Vector3(0.0, -0.5, 0.0)

	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.global_position = Vector3(0.0, 5.0, 0.0)
	await process_frame
	await process_frame
	player.call("equip_tool", "zipwire")
	player.set("grapple_target", Vector3(0.0, 5.0, -12.0))
	player.set("is_wire_hanging", true)
	player.call("_begin_wire_crank")
	for i in range(3):
		player.call("_tick_wire_crank", 0.1, true)
	# real release via input path
	var ev := InputEventAction.new()
	ev.action = "primary_action"
	ev.pressed = false
	player.call("_unhandled_input", ev)
	Input.action_release("primary_action")
	var hang: bool = bool(player.get("is_wire_hanging"))
	var cranking: bool = bool(player.get("_is_cranking"))
	var suppressed: bool = bool(player.get("_fp_swing_suppressed"))
	var gear_clip: String = str(player.get("_gear_current_clip"))
	print(
		"DEBUG after release: hang=",
		hang,
		" cranking=",
		cranking,
		" suppressed=",
		suppressed,
		" gear_clip=",
		gear_clip,
	)
	_check(not hang, "detached after release")
	_check(not cranking, "not cranking after release")
	_check(not suppressed, "suppression cleared")
	_check(gear_clip == "", "crank presentation stopped")
	# gravity applies on next physics tick
	player.call("_physics_process", 0.016)
	await process_frame
	var vel: Vector3 = player.get("velocity") as Vector3
	var on_floor: bool = bool(player.call("is_on_floor"))
	print("DEBUG vel=", vel, " on_floor=", on_floor)
	_check((vel.y != 0.0) or on_floor, "falling or grounded after release")

	# #254 F1: hang WITHOUT a running crank (stagger/modal keep, grace-press
	# race) must also detach on release. Before the fix the release branch only
	# acted when _is_cranking, so this state froze mid-air: the hang branch
	# zeroed velocity every tick and nothing the player released could exit it.
	player.set("is_wire_hanging", true)
	player.set("_is_cranking", false)
	player.set("_fp_swing_suppressed", false)
	player.call("_unhandled_input", ev)
	hang = bool(player.get("is_wire_hanging"))
	_check(not hang, "F1: hang-without-crank detaches after release")
	player.call("_physics_process", 0.016)
	await process_frame
	vel = player.get("velocity") as Vector3
	on_floor = bool(player.call("is_on_floor"))
	print("DEBUG F1 vel=", vel, " on_floor=", on_floor)
	_check((vel.y != 0.0) or on_floor, "F1: falling or grounded after release")

	# #254 F2: a failed launch must surface a deny flash + reason instead of
	# failing silently. Cooldown forces the first deterministic deny path
	# (independent of camera/world state in this fixture).
	player.set("wire_cooldown", 5.0)
	var ok: bool = bool(player.call("_try_spider_grapple"))
	var ttl: float = float(player.get("_zipwire_deny_ttl"))
	var reason: String = str(player.get("_zipwire_deny_reason"))
	_check(not ok, "F2: grapple fails on cooldown")
	_check(ttl > 0.0, "F2: deny flash armed")
	_check(reason == "cooldown", "F2: deny reason recorded (got %s)" % reason)
	var rs: Dictionary = player.call("get_active_reticle_state") as Dictionary
	_check(float(rs.get("deny_flash", 0.0)) > 0.0, "F2: reticle state carries deny_flash")
	_check(str(rs.get("deny_reason", "")) == "cooldown", "F2: reticle state carries deny_reason")
	for i in range(48):
		player.call("_physics_process", 0.016)
	_check(float(player.get("_zipwire_deny_ttl")) <= 0.0, "F2: deny flash decays")
	_check(str(player.get("_zipwire_deny_reason")) == "", "F2: deny reason clears")
	player.set("wire_cooldown", 0.0)

	arena.queue_free()
	await process_frame
	print("ZIP_RELEASE_PROBE fails=", fails)
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		# Audio playbacks are released by the audio thread after the player is
		# freed; 2 frames left Ogg playback refs alive at exit.
		for _i: int in range(8):
			await process_frame
	quit(0 if fails == 0 else 1)
