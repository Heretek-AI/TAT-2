extends SceneTree
## Map-token grow regression (authored BP_MapNode Timeline_Template:
## 0.25s LINEAR Scale track 0->1 peaking at SelectedMeshScale x1.5, CDO).
## Pins: selected token peaks at ratio 1.5 (+/-0.02) after the grow, and the
## midpoint at 0.125s is ~1.25 (+/-0.06) — linear, not sine/ease-out.
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_map_token_grow.gd

const PEAK_RATIO: float = 1.5
const PEAK_TOL: float = 0.02
const MID_RATIO: float = 1.25
const MID_TOL: float = 0.06
const MID_TIME: float = 0.125
const FINAL_TIME: float = 0.6

var _fails: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		print("FAIL: ", fail_msg)
		_fails += 1


func _find_by_script(root_node: Node, suffix: String) -> Array:
	var out: Array = []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n == null:
			continue
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path.ends_with(suffix):
			out.append(n)
		for c: Node in n.get_children():
			stack.append(c)
	return out


func _ratio(mi: Node3D, base_sc: float) -> float:
	if base_sc == 0.0:
		return -1.0
	return mi.scale.x / base_sc


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	var h: RefCounted = helpers_scr.new(self)
	var den_res: Dictionary = await h.instantiate_mission(1, 240, 1)
	var mission: Node = den_res.get("mission", null) as Node
	_check(mission != null, "Den mission instantiated", "Den mission failed to instantiate")
	if mission == null:
		print("MAP_TOKEN_GROW_SUMMARY: fails=", _fails)
		quit(1)
		return
	await process_frame
	await physics_frame
	await process_frame

	var controllers: Array = _find_by_script(mission, "mission_controller.gd")
	_check(not controllers.is_empty(), "mission_controller found", "mission_controller not found")
	if controllers.is_empty():
		await h.free_node(mission)
		print("MAP_TOKEN_GROW_SUMMARY: fails=", _fails)
		quit(1)
		return
	var mc: Node = controllers[0] as Node
	var tokens: Dictionary = mc.get("_den_tokens") as Dictionary
	_check(not tokens.is_empty(), "Den map tokens spawned (count=%d)" % tokens.size(),
		"_den_tokens empty")

	var chosen: String = ""
	var other: String = ""
	for k: Variant in tokens.keys():
		var ks: String = str(k)
		if "guild" in ks.to_lower():
			chosen = ks
		elif other == "":
			other = ks
	_check(chosen != "", "guildhall token present (id=%s)" % chosen,
		"no guildhall token in keys=%s" % str(tokens.keys()))

	if chosen != "":
		var mi: MeshInstance3D = tokens[chosen] as MeshInstance3D
		_check(mi != null and is_instance_valid(mi), "guildhall token is a valid MeshInstance3D",
			"guildhall token missing/invalid")
		if mi != null and is_instance_valid(mi):
			var base_sc: float = float(mi.get_meta("minis_base", mi.scale.x))
			_check(base_sc > 0.0, "guildhall minis_base=%f" % base_sc, "minis_base not positive")
			# Pin the start at base so the tween origin is exact regardless
			# of any boot-time highlight pass.
			mi.scale = Vector3(base_sc, base_sc, base_sc)
			mc.set("_den_selected_map_id", chosen)
			var t0_ms: int = Time.get_ticks_msec()
			mc.call("_update_map_token_highlights")
			await create_timer(MID_TIME).timeout
			var mid_ratio: float = _ratio(mi, base_sc)
			var mid_ms: int = Time.get_ticks_msec() - t0_ms
			print("MAP_TOKEN_GROW mid t_ms=", mid_ms, " ratio=", mid_ratio)
			_check(absf(mid_ratio - MID_RATIO) <= MID_TOL,
				"linear midpoint ratio=%.4f ~= %.2f (+/-%.2f) at ~%.3fs"
					% [mid_ratio, MID_RATIO, MID_TOL, MID_TIME],
				"midpoint ratio=%.4f != %.2f (+/-%.2f) at %.3fs"
					% [mid_ratio, MID_RATIO, MID_TOL, MID_TIME])
			await create_timer(FINAL_TIME - MID_TIME).timeout
			var final_ratio: float = _ratio(mi, base_sc)
			var fin_ms: int = Time.get_ticks_msec() - t0_ms
			print("MAP_TOKEN_GROW final t_ms=", fin_ms, " ratio=", final_ratio)
			_check(absf(final_ratio - PEAK_RATIO) <= PEAK_TOL,
				"peak ratio=%.4f ~= %.2f (+/-%.2f) after %.1fs"
					% [final_ratio, PEAK_RATIO, PEAK_TOL, FINAL_TIME],
				"peak ratio=%.4f != %.2f (+/-%.2f) after %.1fs"
					% [final_ratio, PEAK_RATIO, PEAK_TOL, FINAL_TIME])
			if other != "":
				var omi: MeshInstance3D = tokens[other] as MeshInstance3D
				if omi != null and is_instance_valid(omi):
					var obase: float = float(omi.get_meta("minis_base", omi.scale.x))
					var oratio: float = _ratio(omi, obase)
					_check(absf(oratio - 1.0) <= PEAK_TOL,
						"unselected token ratio=%.4f ~= 1.0" % oratio,
						"unselected token ratio=%.4f != 1.0" % oratio)

	await h.free_node(mission)
	await process_frame
	await process_frame
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		await process_frame
		await process_frame
	VfxManager.cleanup_static_caches()
	GuardAnimationLibrary.cleanup_static_caches()
	ArtNouveauTheme.cleanup_static_caches()
	print("MAP_TOKEN_GROW_SUMMARY: fails=", _fails)
	quit(1 if _fails > 0 else 0)
