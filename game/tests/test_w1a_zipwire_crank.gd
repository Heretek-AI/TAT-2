extends SceneTree
## W1-A zipwire crank regression (#234, #235). Standalone SceneTree probe.

var fails: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		fails += 1

func _initialize() -> void:
	get_tree().create_timer(20.0).timeout.connect(func() -> void:
		printerr("W1A TIMEOUT")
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

	# 1. Swing suppression during crank.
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
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame
	player.call("equip_tool", "zipwire")
	await process_frame
	player.call("_begin_wire_crank")
	player.set("fp_swing_t", 0.32)
	player.call("_update_first_person", 0.016)
	var troot: Node3D = player.get("fp_tool_root") as Node3D
	var rot_x: float = troot.rotation_degrees.x if troot != null else 999.0
	var pos: Vector3 = troot.position if troot != null else Vector3.ZERO
	_check(absf(rot_x) <= 1e-4, "W1A-swing: rotation_degrees.x=0 after crank (got %f)" % rot_x)
	_check(pos == Vector3.ZERO, "W1A-swing: position=ZERO after crank (got %s)" % str(pos))

	# 2. Crank reachable from primary_action, not secondary_action.
	player.call("_exit_wire_states")
	await process_frame
	player.set("is_grappling", true)
	var ev_primary := InputEventAction.new()
	ev_primary.action = "primary_action"
	ev_primary.pressed = true
	player.call("_input", ev_primary)
	_check(bool(player.get("_is_cranking")), "W1A-bind: primary_action starts crank")
	player.call("_exit_wire_states")
	await process_frame
	player.set("is_grappling", true)
	var ev_secondary := InputEventAction.new()
	ev_secondary.action = "secondary_action"
	ev_secondary.pressed = true
	player.call("_input", ev_secondary)
	_check(not bool(player.get("_is_cranking")), "W1A-bind: secondary_action does not start crank")

	# 3. Glyph routing: no literal button-name denylist keys.
	var deny: Array[String] = ["LMB", "RMB", "4", "E", "F"]
	var tools: Array[String] = ["zipwire", "smoke_bomb", "slithersap", "fairy", "vistara_diamond", ""]
	for tid: String in tools:
		if tid != "":
			player.call("equip_tool", tid)
		await process_frame
		var rs: Dictionary = player.call("get_active_reticle_state") as Dictionary
		var hints: Array = rs.get("hints", [])
		for hv: Variant in hints:
			if hv is Dictionary:
				var hd: Dictionary = hv as Dictionary
				var key: String = str(hd.get("key", ""))
				_check(not deny.has(key), "W1A-glyph: tool=%s hint key '%s' not literal denylist" % [tid, key])
	# bracket routing present in source
	var src: String = ""
	var f: FileAccess = FileAccess.open("res://src/player/thief_character.gd", FileAccess.READ)
	if f != null:
		src = f.get_as_text()
		f.close()
	_check(src.find("InputGlyphs.bracket") >= 0, "W1A-glyph: InputGlyphs.bracket routing present")

	arena.queue_free()
	await process_frame

	print("W1A_ZIPWIRE_CRANK SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)