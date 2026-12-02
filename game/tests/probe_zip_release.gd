extends SceneTree
## #254 zipwire release probe (real input path).

var fails: int = 0
func _check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: printerr("FAIL: ", msg); fails += 1

func _initialize() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		printerr("TRAVERSAL TIMEOUT"); quit(2)
	)
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing"); gs.set("thief_id", "spider"); gs.set("difficulty", 2)

	var arena := Node3D.new(); root.add_child(arena)
	var floor_sb := StaticBody3D.new(); floor_sb.collision_layer = 1
	var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(40.0,1.0,40.0); cs.shape=bx; floor_sb.add_child(cs); arena.add_child(floor_sb); floor_sb.global_position = Vector3(0.0,-0.5,0.0)

	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player); player.global_position = Vector3(0.0,5.0,0.0)
	await process_frame; await process_frame
	player.call("equip_tool", "zipwire")
	player.set("grapple_target", Vector3(0.0,5.0,-12.0))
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
	print("DEBUG after release: hang=", hang, " cranking=", cranking, " suppressed=", suppressed, " gear_clip=", gear_clip)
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

	arena.queue_free()
	await process_frame
	print("ZIP_RELEASE_PROBE fails=", fails)
	quit(0 if fails == 0 else 1)
