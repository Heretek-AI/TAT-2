extends SceneTree
## Issue #4 / Phase 17 task 17.1 evidence probe: a Thieves Den load/free must
## create no runtime GDScript and leave none alive afterwards.
##
## The six Den interactables and the guard carried-item proxy used to be inline
## `GDScript.new()` source strings compiled at runtime. This probe:
##   1. positive control: a pathless runtime source script must be detected;
##   2. loads Contract 1 (Thieves Den), records every runtime-compiled script
##      attached inside the mission subtree, frees it;
##   3. builds one bare guard, gives it a carried item (the belt proxy path that
##      used the static script cache), records/flips the same way, frees it;
##   4. runs the documented `guard_ai.cleanup_static_caches()` and re-checks the
##      recorded script objects through WeakRefs (so the probe itself holds no
##      strong reference and cannot mask a leak).
##
## A runtime-compiled script (`GDScript.new()` + `source_code`) has no
## `resource_path` AND carries non-empty `source_code`. GDScript inner classes
## (`class Foo extends Control:` inside hud.gd) are also pathless but carry
## empty `source_code` — they are part of a checked-in file, not a runtime
## compile, and the Den HUD legitimately creates five of them per load.
##
## Success marker:
##   DEN_SCRIPT_LEAK PASS runtime_scripts_on_load=0 runtime_scripts_guard=0 leaked_after_free=0
## Measured on bf2d0fa before the fix: 6 runtime scripts on the Den load (one
## per interactable) and 1 on the guard carry proxy, all 7 still alive after
## free. After the checked-in/preloaded refactor all three counts are 0.


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	var h: RefCounted = helpers_scr.new(self)
	var problems: Array[String] = []
	var leaked: int = 0

	# 1. Positive control: the detector must see a pathless runtime script.
	var control_parent := Node3D.new()
	control_parent.name = "DenScriptLeakControl"
	root.add_child(control_parent)
	var control_scr := GDScript.new()
	control_scr.source_code = "extends Node3D\n"
	var control_err: Error = control_scr.reload()
	control_parent.set_script(control_scr)
	var control_seen: Dictionary = {}
	_collect_runtime_scripts(control_parent, control_seen)
	var control_detected: bool = control_err == OK and control_seen.size() == 1
	if not control_detected:
		problems.append("detector positive control failed (runtime script not seen)")
	control_parent.queue_free()
	await process_frame
	await process_frame

	# 2. Den load: no runtime script may be attached inside the mission.
	var recorded: Dictionary = {}
	var den_paths: String = ""
	var res: Dictionary = await h.instantiate_mission(1, 240, 1)
	var mission: Node = res.get("mission") as Node
	var den_timed_out: bool = bool(res.get("timed_out"))
	var runtime_on_load: int = 0
	if mission == null:
		problems.append("Den mission failed to instantiate")
	else:
		_collect_runtime_scripts(mission, recorded)
		runtime_on_load = recorded.size()
		den_paths = _paths_of(recorded)
		if den_timed_out:
			problems.append("Den load timed out before mission_ready")
		await h.free_node(mission)
		for _i: int in range(8):
			await process_frame

	# 3. Guard carried-item proxy (the former static GDScript cache).
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var guard_scripts: Dictionary = {}
	var guard: Node3D = guard_script.new() as Node3D
	var runtime_guard: int = -1
	if guard == null:
		problems.append("guard_ai instantiate failed")
	else:
		guard.name = "Guard_DenScriptLeak"
		guard.position = Vector3(9800.0, 0.0, 9800.0)
		root.add_child(guard)
		await process_frame
		await process_frame
		guard.set_physics_process(false)
		guard.call(
			"set_carried_item",
			{ "name": "Probe Key", "kind": "key", "id": "probe_key", "value": 10 },
		)
		await process_frame
		_collect_runtime_scripts(guard, guard_scripts)
		runtime_guard = guard_scripts.size()
		for sid: int in guard_scripts:
			recorded[sid] = guard_scripts[sid]
		guard.queue_free()
		for _i: int in range(8):
			await process_frame

	# 4. Documented static-cache clear, then the leak count.
	(load("res://src/ai/guard_ai.gd") as GDScript).cleanup_static_caches()
	for _i: int in range(4):
		await process_frame
	for sid: int in recorded:
		var entry: Dictionary = recorded[sid] as Dictionary
		var wr: WeakRef = entry.get("ref") as WeakRef
		if wr != null and wr.get_ref() != null:
			leaked += 1
	var strapes: int = _count_runtime_scripts_in_tree(root)
	if runtime_on_load != 0:
		problems.append("Den load attached %d runtime GDScript(s): %s" % [runtime_on_load, den_paths])
	if runtime_guard != 0:
		problems.append("guard carry attached %d runtime GDScript(s): %s" % [runtime_guard, _paths_of(guard_scripts)])
	if leaked != 0:
		problems.append("%d runtime GDScript(s) still alive after free" % leaked)
	if strapes != 0:
		problems.append("%d runtime GDScript(s) still attached in the tree" % strapes)

	if problems.is_empty():
		print("DEN_SCRIPT_LEAK PASS runtime_scripts_on_load=%d runtime_scripts_guard=%d leaked_after_free=%d tree_after_free=%d control_detected=%s" % [
			runtime_on_load, runtime_guard, leaked, strapes, str(control_detected)])
		quit(0)
	else:
		printerr("DEN_SCRIPT_LEAK FAIL runtime_scripts_on_load=%d runtime_scripts_guard=%d leaked_after_free=%d tree_after_free=%d control_detected=%s problems=%s" % [
			runtime_on_load, runtime_guard, leaked, strapes, str(control_detected), str(problems)])
		quit(1)


## Records every attached runtime-compiled script: pathless (no resource_path)
## and source-backed (non-empty source_code). Inner-class sub-scripts are
## pathless but source-free, so they are not counted. Only a WeakRef is stored
## so the probe never keeps the script alive itself.
func _collect_runtime_scripts(node: Node, out: Dictionary) -> void:
	var scr: Script = node.get_script() as Script
	if scr is GDScript:
		var gd: GDScript = scr as GDScript
		if str(gd.resource_path) == "" and str(gd.source_code) != "":
			out[gd.get_instance_id()] = { "ref": weakref(gd), "path": str(node.get_path()) }
	for child: Node in node.get_children():
		_collect_runtime_scripts(child, out)


func _paths_of(entries: Dictionary) -> String:
	var paths: Array[String] = []
	for sid: int in entries:
		paths.append(str((entries[sid] as Dictionary).get("path", "?")))
	return ",".join(paths)


func _count_runtime_scripts_in_tree(node: Node) -> int:
	var seen: Dictionary = {}
	_collect_runtime_scripts(node, seen)
	return seen.size()
