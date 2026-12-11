extends SceneTree
## Wave 2 loader regression suite (H-H01, H-H03, H-H04, H-H05).
##
## H-H01: the Niagara placement `Basis` is rebuilt column-major from the authored
##        record (same convention as `_record_basis` / `_build_volumes`) before
##        `basis.scaled(inst_scale)`, so a rotated placement keeps its authored
##        yaw instead of the transposed (inverse) rotation.
## H-H03: the async merge-cell failure branch uses the same helper as the sync
##        path, clearing `_merge_skip_visual` and unwinding the plan counters so
##        the originals are emitted (no silent geometry drop). A live async
##        failure cannot be triggered today: `_prepare_merge_plan` only enqueues
##        entries whose ArrayMesh built, and `_build_merged_cell_node` fails only
##        on a null mesh/parent. This drives the exact branch the async loop runs
##        under `TAT2_MERGE_CELLS=plain` rather than claiming an unreproducible
##        live drop.
## H-H04: SafeRoom <-> PlayerStart pairs resolve across sublevels, not per file.
## H-H05: the light-plan spill is wall-aware when a wall query is supplied (fail
##        open otherwise), and the Guildhall POI coordinate bounds apply only on
##        the Guildhall map hint.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_loader_wave2.gd

const LOADER_SCRIPT := "res://src/core/level_loader.gd"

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


func _write_level(name: String, payload: Dictionary) -> String:
	var path: String = "user://%s.tatlevel.json" % name
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(payload))
	f.close()
	return path


func _delete_level(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _mk_light(pos: Array, intensity: float, radius: float) -> Dictionary:
	return {
		"type": "PointLightComponent",
		"intensity": intensity,
		"radius": radius,
		"pos": pos,
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"scale": [1.0, 1.0, 1.0],
	}


func _selected(plan: Dictionary, info: Dictionary) -> bool:
	for sel_v: Variant in (plan.get("selection", []) as Array):
		var sel: Dictionary = sel_v as Dictionary
		if is_same(sel.get("info", null), info):
			return true
	return false


func _run() -> void:
	await process_frame
	var ll_script: GDScript = load(LOADER_SCRIPT) as GDScript
	_check(ll_script != null, "level_loader.gd loads", "level_loader.gd failed to load")
	if ll_script == null:
		print("LOADER_WAVE2_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var ll: Node = ll_script.new()
	root.add_child(ll)
	var host: Node3D = Node3D.new()
	host.name = "LoaderWave2Host"
	root.add_child(host)
	await process_frame

	_check_hh01_basis(ll, host)
	_check_hh03_merge_failure(ll, host)
	await _check_hh04_safe_room(ll, host)
	_check_hh05_light_plan(ll)
	await _check_hh05_live_wall(ll, host)

	ll.queue_free()
	host.queue_free()
	print("LOADER_WAVE2_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


## H-H01. `_record_basis` rebuilds a column-major authored record, and the
## Niagara spawn path uses it: the logged instance transform carries the
## authored yaw, not its transpose.
func _check_hh01_basis(ll: Node, host: Node3D) -> void:
	var yaw: float = 0.5
	var expected := Basis.from_euler(Vector3(0.0, yaw, 0.0))
	var b_arr: Array = [
		expected.x.x, expected.y.x, expected.z.x,
		expected.x.y, expected.y.y, expected.z.y,
		expected.x.z, expected.y.z, expected.z.z,
	]
	var direct: Basis = ll.call("_record_basis", b_arr) as Basis
	_check(direct.is_equal_approx(expected),
		"_record_basis rebuilds the authored column-major rotation",
		"record basis is transposed: got %s expected %s" % [str(direct), str(expected)])
	_check(direct.z.is_equal_approx(expected.z),
		"record basis keeps the authored Z column",
		"record basis Z column %s != authored %s" % [str(direct.z), str(expected.z)])

	var rec: Dictionary = {
		"asset": "/Game/Test/NS_Rotated_Synthetic",
		"pos": [1.0, 2.0, 3.0],
		"basis": b_arr,
		"scale": [1.0, 1.0, 1.0],
	}
	var ctx: Dictionary = { "parent": host, "niagara_log": true }
	ll.call("_spawn_level_niagara", { "niagara": [rec] }, ctx)
	var found: bool = false
	for e_v: Variant in (ctx.get("niagara_instance_log", []) as Array):
		var e: Dictionary = e_v as Dictionary
		if String(e.get("a", "")) != "NS_Rotated_Synthetic":
			continue
		found = true
		var tr: Transform3D = e.get("tr", Transform3D.IDENTITY) as Transform3D
		_check(tr.origin.is_equal_approx(Vector3(1.0, 2.0, 3.0)),
			"rotated placement keeps its authored origin",
			"rotated placement origin %s != (1,2,3)" % str(tr.origin))
		_check(tr.basis.is_equal_approx(expected),
			"rotated placement carries the authored yaw (column-major)",
			"rotated placement basis %s is not the authored %s" % [str(tr.basis), str(expected)])
		break
	_check(found, "rotated placement reached the instance log",
		"rotated placement missing from the instance log")


## H-H03. The async loop's exact failure branch: `_build_merged_cell_node`
## returns -1 on a null parent, then `_record_merge_failure` must clear the
## plan-time visual skip and unwind the cell/node counters.
func _check_hh03_merge_failure(ll: Node, _host: Node3D) -> void:
	OS.set_environment("TAT2_MERGE_CELLS", "plain")
	var mode: String = str(ll.call("_resolve_merge_mode"))
	_check(mode == "plain", "TAT2_MERGE_CELLS=plain resolves to the plain merge mode",
		"merge mode resolved to '%s', expected plain" % mode)

	var cand_item: Dictionary = {
		"mesh": "/Game/Test/SM_MergeCandidate",
		"_merge_skip_visual": true,
	}
	var entry: Dictionary = {
		"mesh": ArrayMesh.new(),
		"cell": Vector2i(0, 0),
		"items": [{ "item": cand_item }],
	}
	var ctx: Dictionary = { "merge_nodes": 3, "merge_cells": 2, "merge_skipped": {} }
	var code: int = int(ll.call("_build_merged_cell_node", entry, null, ctx))
	_check(
		code == -1,
		"failed merged-cell node reports -1",
		"merged-cell node returned %d, expected -1" % code,
	)
	ll.call("_record_merge_failure", entry, ctx)
	_check(not bool(cand_item.get("_merge_skip_visual", false)),
		"merge failure clears the visual skip so originals emit",
		"merge failure left _merge_skip_visual set (geometry dropped)")
	_check(int(ctx.get("merge_nodes", -1)) == 2 and int(ctx.get("merge_cells", -1)) == 1,
		"merge failure unwinds the plan cell/node counters",
		"merge counters not unwound: nodes=%s cells=%s" % [
			str(ctx.get("merge_nodes")),
			str(ctx.get("merge_cells")),
		])
	_check(int((ctx.get("merge_skipped", {}) as Dictionary).get("merged_node_failed", 0)) == 1,
		"merge failure records the reason",
		"merged_node_failed reason missing: %s" % str(ctx.get("merge_skipped")))
	OS.set_environment("TAT2_MERGE_CELLS", "")


## H-H04. The room and its PlayerStart live in different sublevel files; the
## per-file parse cannot link them, so the load-global resolver must.
func _check_hh04_safe_room(ll: Node, host: Node3D) -> void:
	var room_path: String = _write_level("w2_safe_room_room", {
		"actors": [{
			"class": "BP_TATSafeRoom_C",
			"name": "BP_TATSafeRoom_C_0",
			"safe_room_player_start": "TATSafeRoomPlayerStart_0",
			"safe_room_index": 6,
		}],
	})
	var spawn_path: String = _write_level("w2_safe_room_spawn", {
		"markers": [{
			"class": "TATSafeRoomPlayerStart_C",
			"name": "TATSafeRoomPlayerStart_0",
			"pos": [1.0, 2.0, 3.0],
			"safe_room": "BP_TATSafeRoom_C_0",
		}],
	})
	if room_path == "" or spawn_path == "":
		_check(
			false,
			"cross-sublevel safe-room fixtures written",
			"could not write safe-room fixtures",
		)
		return
	var acc: Dictionary = ll.call("_new_accumulator") as Dictionary
	ll.call("_parse_sublevel_file", room_path, acc, host)
	ll.call("_parse_sublevel_file", spawn_path, acc, host)
	var transforms: Array = (acc.get("result", {}) as Dictionary).get("player_spawn_transforms", []) as Array
	var spawn: Dictionary = {}
	for t_v: Variant in transforms:
		var t: Dictionary = t_v as Dictionary
		if str(t.get("name", "")) == "TATSafeRoomPlayerStart_0":
			spawn = t
			break
	_check(
		not spawn.is_empty(),
		"synthetic PlayerStart parsed",
		"synthetic PlayerStart missing from the parse",
	)
	_check(not bool(spawn.get("safe_room_linked", false)),
		"per-file parse cannot link a cross-sublevel safe room",
		"spawn was linked before the global resolver ran")
	var resolved: int = int(ll.call("_resolve_safe_room_links", acc.get("result", {}) as Dictionary, acc.get("safe_room_links", {}) as Dictionary))
	_check(resolved == 1, "global resolver links exactly one cross-sublevel pair",
		"global resolver linked %d pairs, expected 1" % resolved)
	_check(bool(spawn.get("safe_room_linked", false)),
		"cross-sublevel safe-room link is set",
		"safe_room_linked remained false after the global resolve")
	_check(int(spawn.get("safe_room_index", -1)) == 6,
		"cross-sublevel link carries the authored safe-room index",
		"safe_room_index %s != 6" % str(spawn.get("safe_room_index")))
	_check(str(spawn.get("safe_room_actor", "")) == "BP_TATSafeRoom_C_0",
		"cross-sublevel link carries the authored room actor",
		"safe_room_actor '%s' != BP_TATSafeRoom_C_0" % str(spawn.get("safe_room_actor")))
	_delete_level(room_path)
	_delete_level(spawn_path)
	await process_frame


## H-H05. Two independent assertions:
##  * the Guildhall POI coordinate bounds do not clip a non-Guildhall plan;
##  * a wall query stops a fixture's radius from counting as spill coverage, so
##    a wall-occluded bubble is treated as dark instead of lit.
func _check_hh05_light_plan(ll: Node) -> void:
	# (a) POI-bound gating. A and B share a spill radius and both stand inside
	# the authored Guildhall POI box; C is a true-dark bubble. On the Guildhall
	# map the POI donors are preserved; on any other map the spill redistribution
	# may move a donor to C.
	var poi_ordered: Array = [
		_mk_light([0.0, 20.0, 0.0], 100.0, 30.0),
		_mk_light([20.0, 20.0, 0.0], 50.0, 30.0),
		_mk_light([200.0, 20.0, 0.0], 10.0, 30.0),
	]
	var gh_plan: Dictionary = ll.call("plan_light_selection", poi_ordered, 2, "guildhall")
	_check(not _selected(gh_plan, poi_ordered[2]),
		"Guildhall POI donors are preserved (dark bubble stays out)",
		"Guildhall plan evicted a POI donor")
	var manor_plan: Dictionary = ll.call("plan_light_selection", poi_ordered, 2, "old_manor")
	_check(_selected(manor_plan, poi_ordered[2]),
		"non-Guildhall plan is not clipped by the Guildhall POI bounds",
		"non-Guildhall plan still applied the Guildhall POI bounds")

	# (b) Wall-aware spill. A's authored radius reaches C across a wall. With no
	# wall query C is considered spill-covered (wall-blind); with the query the
	# occluded bubble is true-dark and gets a slot from a covered donor.
	var wall_ordered: Array = [
		_mk_light([0.0, 100.0, 0.0], 100.0, 300.0),
		_mk_light([20.0, 100.0, 0.0], 50.0, 30.0),
		_mk_light([200.0, 100.0, 0.0], 10.0, 30.0),
	]
	var blind: Dictionary = ll.call("plan_light_selection", wall_ordered, 2, "old_manor")
	_check(not _selected(blind, wall_ordered[2]),
		"wall-blind spill treats the far bubble as covered",
		"wall-blind plan selected the covered bubble")
	var wall_query: Callable = func(a: Vector3, b: Vector3) -> bool:
		# One wall at x = 100: the segment is occluded when it crosses the plane.
		return (a.x < 100.0 and b.x >= 100.0) or (b.x < 100.0 and a.x >= 100.0)
	var aware: Dictionary = ll.call(
		"plan_light_selection",
		wall_ordered,
		2,
		"old_manor",
		wall_query,
	)
	_check(_selected(aware, wall_ordered[2]),
		"wall-aware spill treats the wall-occluded bubble as dark",
		"wall-aware plan kept the occluded bubble covered")


## H-H05 live wiring. The live planner helper (`_plan_lights`, used by both
## `_add_lights` and `load_sublevels_async`) must hand the real world ray query to
## `plan_light_selection`, not leave the invalid default in place. A tiny static
## world with one authored-style wall proves the query occludes, and the live
## sync and async paths record `wall_aware`.
func _check_hh05_live_wall(ll: Node, host: Node3D) -> void:
	# --- (1) Live loader path, authored data only ---------------------------
	# A synthetic authored sublevel: one `BlockingVolume` (built by
	# `_build_volumes`) and three lights whose middle bubble sits behind it.
	# The plan now runs after collision exists, so the live selection must move
	# the occluded bubble's light away, unlike the wall-blind control.
	# 04-40 (Depth-1 closure): authored designer-blocker class is
	# TATBlockingVolume; the old "BlockingVolume" fixture was rejected by
	# the loader's exact-class gate, so no wall existed and the selection
	# never moved. The stale comment below is updated to match.
	var fixture: Dictionary = {
		"volumes": [{
			"class": "TATBlockingVolume",
			"pos": [30.0, 4.0, 0.0],
			"extent": [0.2, 4.0, 10.0],
			"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		}],
		"lights": [
			{"type": "PointLightComponent", "intensity": 100.0, "radius": 300.0,
				"pos": [0.0, 2.0, 0.0], "visible": true},
			{"type": "PointLightComponent", "intensity": 50.0, "radius": 30.0,
				"pos": [20.0, 2.0, 0.0], "visible": true},
			{"type": "PointLightComponent", "intensity": 10.0, "radius": 30.0,
				"pos": [40.0, 2.0, 0.0], "visible": true},
		],
	}
	var raw_lights: Array = (fixture["lights"] as Array).duplicate(true)
	var ordered_control: Array = ll.call("_prioritize_lights", raw_lights, []) as Array
	var blind_plan: Dictionary = ll.call(
		"plan_light_selection",
		ordered_control,
		2,
		"",
	) as Dictionary
	var blind_positions: Array = (blind_plan.get("stats", {}) as Dictionary).get("selected_positions", []) as Array
	_check(_has_pos(blind_positions, [20.0, 2.0, 0.0]) and not _has_pos(blind_positions, [40.0, 2.0, 0.0]),
		"wall-blind control selects the middle bubble",
		"wall-blind control did not match the fixture: %s" % str(blind_positions))

	var level_path: String = _write_level("w2_wall_lights", fixture)
	if level_path == "":
		_check(
			false,
			"authored wall-level fixture written",
			"could not write the wall-level fixture",
		)
		return

	# (1a) sync live loader.
	var sync_host := Node3D.new()
	sync_host.name = "W2SyncWallHost"
	root.add_child(sync_host)
	var sync_paths: Array[String] = [level_path]
	var sync_res: Dictionary = ll.call(
		"load_sublevels",
		sync_paths,
		sync_host,
		null,
		2,
		# Cycle-4 Phase D (suite-171 adjudication): this leg proves the plan
		# runs after collision exists, so the load must generate collision.
		# false spawned 0 volume bodies since the C3-11 gate (6f1c4879),
		# making blind==live the correct output of a no-collision load.
		true,
	) as Dictionary
	var sync_positions: Array = (sync_res.get("light_allocation", {}) as Dictionary).get("selected_positions", []) as Array
	_check(bool(sync_res.get("light_wall_aware", false)),
		"live sync load builds collision before the wall-aware plan",
		"sync load reported wall_aware=false")
	_check(_has_pos(sync_positions, [40.0, 2.0, 0.0]) and sync_positions != blind_positions,
		"live sync plan differs from the wall-blind control on the authored wall",
		"sync live selection did not move the occluded bubble: %s (blind %s)" % [
			str(sync_positions),
			str(blind_positions),
		])
	sync_host.queue_free()
	await process_frame

	# (1b) async live loader (the path mission_controller uses).
	var async_host := Node3D.new()
	async_host.name = "W2AsyncWallHost"
	root.add_child(async_host)
	var async_paths: Array = [level_path]
	var async_res_v: Variant = await ll.call(
		"load_sublevels_async",
		async_paths,
		async_host,
		null,
		2,
		true,  # see (1a): collision-bearing load is the leg's intent
	)
	var async_res: Dictionary = async_res_v as Dictionary
	var async_positions: Array = (async_res.get("light_allocation", {}) as Dictionary).get("selected_positions", []) as Array
	_check(bool(async_res.get("light_wall_aware", false)),
		"live async load builds collision before the wall-aware plan",
		"async load reported wall_aware=false")
	_check(_has_pos(async_positions, [40.0, 2.0, 0.0]) and async_positions != blind_positions,
		"live async plan differs from the wall-blind control on the authored wall",
		"async live selection did not move the occluded bubble: %s (blind %s)" % [
			str(async_positions),
			str(blind_positions),
		])
	_delete_level(level_path)
	async_host.queue_free()
	await process_frame

	# --- (2) helper contract on an injected world wall ----------------------
	# Authored-style static blocker on layer 1 at x = 30, tall enough to cross
	# the lifted light-height ray. All segments stay inside WALL_QUERY_MAX_M.
	var wall := StaticBody3D.new()
	wall.name = "W2Wall"
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.position = Vector3(30.0, 4.0, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.4, 8.0, 20.0)
	shape.shape = box
	wall.add_child(shape)
	host.add_child(wall)
	await physics_frame
	await physics_frame

	var query: Callable = ll.call("_wall_query_for", host) as Callable
	_check(query.is_valid(), "live wall query helper returns a valid Callable",
		"wall query helper returned an invalid Callable")
	_check(bool(query.call(Vector3(0.0, 2.0, 0.0), Vector3(40.0, 2.0, 0.0))),
		"live wall query reports an occluded segment",
		"live wall query missed the authored wall")
	_check(not bool(query.call(Vector3(0.0, 2.0, 0.0), Vector3(20.0, 2.0, 0.0))),
		"live wall query leaves an open segment clear",
		"live wall query falsely blocked an open segment")

	var live_ordered: Array = ordered_control
	var live_plan: Dictionary = ll.call("_plan_lights", live_ordered, 2, "", host) as Dictionary
	var live_stats: Dictionary = live_plan.get("stats", {}) as Dictionary
	_check(bool(live_stats.get("wall_aware", false)),
		"live light plan is wall-aware when a world exists",
		"live light plan reported wall_aware=false")
	_check((live_plan.get("wall_query", Callable()) as Callable).is_valid(),
		"live light plan carries the real wall query",
		"live light plan carried an invalid wall query")

	var add_ctx: Dictionary = { "map_hint": "" }
	ll.call("_add_lights", [], host, null, 8, add_ctx)
	_check(bool(add_ctx.get("light_wall_aware", false)),
		"live _add_lights supplies the world wall query",
		"_add_lights reported wall_aware=false")
	await process_frame


## True when [param positions] contains [param want] (an authored pos array).
func _has_pos(positions: Array, want: Array) -> bool:
	for p_v: Variant in positions:
		if not (p_v is Array) or (p_v as Array).size() < 3:
			continue
		var p: Array = p_v as Array
		if absf(float(p[0]) - float(want[0])) < 0.01 \
				and absf(float(p[1]) - float(want[1])) < 0.01 \
				and absf(float(p[2]) - float(want[2])) < 0.01:
			return true
	return false
