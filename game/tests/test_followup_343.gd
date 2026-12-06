extends SceneTree
## Follow-up regression suite for #341 item 4 & #343 items 1-2:
##   (a) `level_loader.load_sublevels_async` marks aborted/invalid results when
##       the parent is freed mid-await, and `mission_controller` skips level
##       setup when `load_sublevels_async` returns an aborted/invalid result.
##   (b) KO dropped loot under a low ceiling (y=1.90 m) grounds onto the floor
##       (y~0), NOT onto the top of the ceiling slab.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_followup_343.gd

const LOADER_SCRIPT := "res://src/core/level_loader.gd"
const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const BASIS_IDENTITY: Array = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _write_level(level_name: String, payload: Dictionary) -> String:
	var path: String = "user://%s.tatlevel.json" % level_name
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(payload))
	f.close()
	return path


func _delete_level(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _make_box_body(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = at
	return body


func _run() -> void:
	await process_frame
	var loader_scr: GDScript = load(LOADER_SCRIPT) as GDScript
	var mission_scr: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(loader_scr != null, "level_loader.gd loads", "level_loader.gd failed to load")
	_check(
		mission_scr != null,
		"mission_controller.gd loads",
		"mission_controller.gd failed to load",
	)
	if loader_scr == null or mission_scr == null:
		_finish()
		return

	await _test_async_abort_flags(loader_scr)
	await _test_mission_skips_aborted_load_and_ko_ceiling(mission_scr)
	_finish()


func _test_async_abort_flags(loader_scr: GDScript) -> void:
	var level_path: String = _write_level("followup_343_abort", {
		"meshes": [{
			"mesh": "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall",
			"pos": [0.0, 0.0, 0.0],
			"basis": BASIS_IDENTITY.duplicate(),
			"scale": [1.0, 1.0, 1.0],
		}],
	})
	_check(level_path != "", "synthetic level written", "could not write synthetic level")
	if level_path == "":
		return

	var parent: Node3D = Node3D.new()
	parent.name = "Followup343AbortParent"
	root.add_child(parent)
	var loader: Node = loader_scr.new()
	var killer: Callable = func() -> void:
		if is_instance_valid(parent):
			parent.free()
	process_frame.connect(killer)
	var paths: Array[String] = [level_path]
	var res_v: Variant = await loader.call("load_sublevels_async", paths, parent, null, 96, false)
	if process_frame.is_connected(killer):
		process_frame.disconnect(killer)
	var res: Dictionary = res_v as Dictionary
	_check(bool(res.get("aborted", false)) == true and bool(res.get("valid", true)) == false,
		"#341/#343 aborted load_sublevels_async marks aborted=true and valid=false",
		"expected aborted=true, valid=false; got aborted=%s valid=%s" % [
			str(res.get("aborted", null)),
			str(res.get("valid", null)),
		])
	_check(str(res.get("abort_stage", "")) == "parse" and not res.has("parity_only"),
		"#341/#343 aborted load_sublevels_async records abort_stage=parse and does not finalize",
		"expected abort_stage=parse without parity_only; got stage='%s' keys=%s" % [
			str(res.get("abort_stage", "")),
			str(res.keys()),
		])
	if is_instance_valid(parent):
		parent.free()
	loader.free()

	var ok_parent: Node3D = Node3D.new()
	ok_parent.name = "Followup343ValidParent"
	root.add_child(ok_parent)
	var ok_loader: Node = loader_scr.new()
	var ok_v: Variant = await ok_loader.call(
		"load_sublevels_async",
		paths,
		ok_parent,
		null,
		96,
		false,
	)
	var ok_res: Dictionary = ok_v as Dictionary
	_check(bool(ok_res.get("aborted", true)) == false and bool(ok_res.get("valid", false)) == true and ok_res.has("parity_only"),
		"#341/#343 valid load_sublevels_async marks aborted=false, valid=true, and finalizes",
		"expected aborted=false, valid=true, parity_only; got aborted=%s valid=%s keys=%s" % [
			str(ok_res.get("aborted", null)),
			str(ok_res.get("valid", null)),
			str(ok_res.keys()),
		])
	ok_loader.free()
	ok_parent.free()
	_delete_level(level_path)


func _test_mission_skips_aborted_load_and_ko_ceiling(mission_scr: GDScript) -> void:
	var gs: Node = root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload present", "GameState autoload missing")
	if gs == null:
		return
	var sv_state: String = str(gs.get("state"))
	var sv_map: String = str(gs.get("active_map_id"))
	var sv_order: int = int(gs.get("active_contract_order"))

	# Floor top at y=0.0, low ceiling slab spanning y=1.75..1.95 (y~1.90 m).
	var floor_body: StaticBody3D = _make_box_body(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var ceiling_body: StaticBody3D = _make_box_body(
		Vector3(20.0, 0.2, 20.0),
		Vector3(0.0, 1.85, 0.0),
	)
	root.add_child(floor_body)
	root.add_child(ceiling_body)
	await physics_frame
	await physics_frame

	var mission: Node3D = mission_scr.new() as Node3D
	root.add_child(mission)
	await process_frame
	await physics_frame
	await physics_frame

	# (a) When load_sublevels_async returns an aborted/invalid dictionary,
	# `mission_controller` must skip level setup (player/guards/loot/escape).
	var old_loader: Node = mission.get("level_loader") as Node
	var mock_loader := MockAbortedLoader.new()
	mission.add_child(mock_loader)
	mission.set("level_loader", mock_loader)
	var prev_player: Variant = mission.get("player")
	if prev_player is Node and is_instance_valid(prev_player):
		(prev_player as Node).queue_free()
	mission.set("player", null)
	mission.set("_mission_ready_emitted", false)

	await mission.call("start_contract", 0)
	_check(mock_loader.called and mission.get("player") == null and not bool(mission.get("_mission_ready_emitted")),
		"#343 item 1: mission_controller skips setup and mission_ready on aborted async load",
		"mission_controller ran setup despite aborted async load (called=%s player=%s ready=%s)" % [
			str(mock_loader.called),
			str(mission.get("player")),
			str(mission.get("_mission_ready_emitted")),
		])

	mission.set("level_loader", old_loader)
	mission.remove_child(mock_loader)
	mock_loader.free()

	# (b) KO dropped loot under a y=1.90 m ceiling must ground onto the floor
	# (y~0), NOT onto the top of the ceiling slab (y=1.95).
	var dropped: Array = [{
		"name": "QuestRelic",
		"display_name": "Quest Relic",
		"value": 250,
		"tier": "major",
		"is_quest_item": true,
		"loot_tag": "quest",
		"objective_id": "obj_followup_343",
	}]
	mission.call("_spawn_dropped_loot", dropped, Vector3.ZERO)
	await physics_frame

	var drop_node: Area3D = null
	for c: Node in mission.get_children():
		if c is Area3D and c.has_meta("knockout_drop") and bool(c.get_meta("knockout_drop")):
			drop_node = c as Area3D
			break
	_check(drop_node != null,
		"#343 item 2: KO dropped loot node spawned under low ceiling",
		"KO dropped loot node was not spawned")
	if drop_node != null:
		_check(drop_node.position.y >= -0.2 and drop_node.position.y < 0.5,
			"#343 item 2: KO dropped loot grounded on floor (y=%.3f), not ceiling top" % drop_node.position.y,
			"KO dropped loot grounded at y=%.3f (expected floor y~0, not ceiling >= 1.75)" % drop_node.position.y)
		mission.remove_child(drop_node)
		drop_node.free()

	root.remove_child(mission)
	mission.free()
	root.remove_child(ceiling_body)
	ceiling_body.free()
	root.remove_child(floor_body)
	floor_body.free()

	gs.set("state", sv_state)
	gs.set("active_map_id", sv_map)
	gs.set("active_contract_order", sv_order)


func _finish() -> void:
	print("FOLLOWUP_343_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)


class MockAbortedLoader extends Node:
	signal load_progress(progress: float, status: String)
	var called: bool = false

	func load_sublevels_async(
		_json_paths: Array,
		_parent: Node3D,
		_light_probe: Node = null,
		_max_lights: int = 96,
		_generate_collision: bool = true,
	) -> Dictionary:
		called = true
		await get_tree().process_frame
		return {
			"aborted": true,
			"valid": false,
			"abort_stage": "parse",
			"player_spawns": [Vector3.ZERO],
			"guard_spawns": [{ "pos": Vector3(2.0, 0.0, 2.0) }],
			"loot_spawns": [Vector3(1.0, 0.0, 1.0)],
			"escape_points": [Vector3(3.0, 0.0, 3.0)],
		}
