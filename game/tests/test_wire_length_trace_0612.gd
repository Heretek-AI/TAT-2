extends SceneTree
## Swarm gadgets/tools: zipwire trace is capped by the authored CT_WireLength
## rank datum (tools/parse_gameplay.py CT_WireLength 1000->1600 cm, rank 0
## = 10.0 m), not just by the DA range 20 m. Pre-fix validate_zipwire_target
## traces _wire_range_m (20 m) and never reads _wire_length_m.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_wire_length_trace_0612.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("WIRE_LENGTH_TRACE_0612 TIMEOUT")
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
	arena.name = "WireLengthTrace0612Arena"
	root.add_child(arena)
	var floor_sb := StaticBody3D.new()
	floor_sb.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(60.0, 1.0, 60.0)
	cs.shape = bx
	floor_sb.add_child(cs)
	arena.add_child(floor_sb)
	floor_sb.global_position = Vector3(0.0, -0.5, 0.0)

	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	await physics_frame
	await physics_frame
	player.set_physics_process(false)
	var wirelen: float = float(player.get("_wire_length_m"))
	var wirerange: float = float(player.get("_wire_range_m"))
	_check(wirelen > 0.0 and wirelen <= wirerange,
		"wire length datum present and <= authored range (len=%.2f range=%.2f)" % [wirelen, wirerange],
		"wire length datum missing/drifted (len=%.2f range=%.2f)" % [wirelen, wirerange])
	# Authored anchor trace must use the WireLength datum (the anchor is what
	# the cable reaches), never exceeding it. Pin via the source predicate:
	# validate_zipwire_target must reject a hit beyond _wire_length_m.
	var src: String = ThiefScript.source_code
	_check("minf(_wire_range_m, _wire_length_m)" in src or "minf(_wire_length_m" in src,
		"wire trace capped by WireLength datum (min(range, length) in thief_character.gd)",
		"wire trace REGRESSION: thief_character.gd validate path never reads _wire_length_m (auth AE: CT_WireLength rank-0 10.0 m)")
	arena.queue_free()
	await process_frame
	print("WIRE_LENGTH_TRACE_0612 SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
