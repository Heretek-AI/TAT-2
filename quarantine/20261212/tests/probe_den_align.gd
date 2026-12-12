extends SceneTree
## Sprint Wave-3 W5 Den-alignment pins (live playthrough 2026-12-09):
##  * Deco display meshes have MIXED pivot conventions (measured AABBs):
##    faberge_egg centered (min.y=-0.155), owl/emerald base-pivot (min.y~0).
##    The pedestal visual must sit its AABB base on the authored root for
##    every mesh: egg-class float = -min.y*scale lift; base meshes no-op.
##  * Gramophone Area anchor must equal the authored BP_Phonograph_C root
##    (5.298, 40.7126, 275.6059) — marker export already matches; pin it so
##    a future export-order change can't silently shift the cabinet anchor.
##
## CR457 Minor hardening: the offset and anchor pins now exercise the REAL
## code paths (pedestal _rebuild_visual with fixture meshes; the loader
## accumulator + hub _spawn_gramophone) instead of source-token / self
## comparisons that passed even if the offset sign flipped or the exported
## phonograph position moved.

const HUB := "res://src/missions/thieves_den_hub.gd"
const PED := "res://src/missions/den_interactables/den_decoration_pedestal.gd"
const LOADER := "res://src/core/level_loader.gd"

var checks: int = 0
var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


## Build an ArrayMesh whose AABB matches the given bounds (real mesh data,
## so get_aabb() returns the authored pivot convention under test).
func _fixture_mesh(min_y: float, height: float) -> ArrayMesh:
	var verts := PackedVector3Array([
		Vector3(-0.5, min_y, -0.5), Vector3(0.5, min_y, -0.5),
		Vector3(0.5, min_y, 0.5), Vector3(-0.5, min_y, 0.5),
		Vector3(-0.5, min_y + height, -0.5), Vector3(0.5, min_y + height, -0.5),
		Vector3(0.5, min_y + height, 0.5), Vector3(-0.5, min_y + height, 0.5),
	])
	var idx := PackedInt32Array([
		0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6,
		0, 4, 5, 0, 5, 1, 1, 5, 6, 1, 6, 2,
		2, 6, 7, 2, 7, 3, 3, 7, 4, 3, 4, 0,
	])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _run() -> void:
	await process_frame
	var ped_script: GDScript = load(PED) as GDScript
	_check(ped_script != null, "den_decoration_pedestal.gd loads")
	if ped_script == null:
		_finish()
		return

	# --- Pedestal offset: drive _rebuild_visual with centered + base-pivot
	# fixture meshes through a stub loader; assert the AABB base lands on
	# the authored root (position.y + aabb.position.y * scale.y ~= 0). ---
	var stub := _StubLoader.new()
	root.add_child(stub)
	var egg_mesh := _fixture_mesh(-0.155, 0.31) # centered: min.y = -0.155
	var base_mesh := _fixture_mesh(0.0, 0.4) # base-pivot: min.y = 0
	stub.mesh_by_ue = {
		"/Game/Art/Gameplay/Loot/LootMajor/FabergeEgg/SM_FabergeEggA": egg_mesh,
		"/Game/Art/Gameplay/Loot/LootMajor/FigurineOwl/SM_StatueOwlA": base_mesh,
		"/Game/Art/Gameplay/Loot/LootMajor/HugeJewel/SM_HugeJewel": base_mesh,
	}
	var ped: Node = ped_script.new()
	var vis := Node3D.new()
	vis.name = "DecorationVisual"
	ped.add_child(vis)
	ped.set("level_loader", stub)
	ped.set("active_idx", 0) # faberge_egg (centered pivot)
	# Enter the tree first (pedestal carries NO _ready rebuild of its own —
	# the hub drives rebuilds via interact), then rebuild under the fixture
	# save value. Driving pre-tree queued the visual's children for free on
	# the first process frame and _ready resolved the machine-local save.
	var ss: Node = root.get_node_or_null("/root/SaveSystem")
	if ss != null:
		(ss.get("data") as Dictionary)["active_decoration_0"] = "faberge_egg"
		(ss.get("data") as Dictionary)["active_decoration"] = "faberge_egg"
	root.add_child(ped)
	await process_frame
	await process_frame
	ped.call("_rebuild_visual")
	await process_frame
	# The pre-tree _rebuild_visual ran before tree entry, so the visual was
	# auto-named (and _ready on tree entry rebuilt from the saved value).
	# Find the live mesh child by type instead of by name.
	var deco_mi: MeshInstance3D = null
	for kc: Node in vis.get_children():
		if kc is MeshInstance3D and kc.mesh == egg_mesh:
			deco_mi = kc as MeshInstance3D
			break
	_check(
		deco_mi != null,
		"pedestal builds egg visual via loader mesh (misses=0: %s)" % str(ped.get("loader_miss_count")),
	)
	if deco_mi != null:
		var eaabb: AABB = (deco_mi.mesh as Mesh).get_aabb()
		var ebase: float = deco_mi.position.y + eaabb.position.y * deco_mi.scale.y
		_check(
			absf(ebase) < 0.001,
			"centered-pivot mesh: AABB base on authored root (base_y=%.4f mesh_min_y=%.4f scale_y=%.3f)" % [
				ebase,
				eaabb.position.y,
				deco_mi.scale.y,
			]
		)
		_check(
			deco_mi.position.y > 0.04,
			"centered-pivot mesh lifted by -min.y*scale (position.y=%.4f, expected ~0.0543)" % deco_mi.position.y
		)
	# Switch to a base-pivot decoration and rebuild for real.
	ped.set("active_idx", 1) # owl_statue (base pivot)
	ped.call("interact", ped) # cycles + _rebuild_visual (real path)
	for c: Node in vis.get_children():
		if c.name == "DecoMesh" and c.is_queued_for_deletion():
			vis.remove_child(c)
	await process_frame
	var owl_mi: MeshInstance3D = vis.get_node_or_null("DecoMesh") as MeshInstance3D
	_check(owl_mi != null, "pedestal builds owl visual after decoration switch")
	if owl_mi != null and owl_mi.mesh == base_mesh:
		var obase: float = owl_mi.position.y + owl_mi.mesh.get_aabb().position.y * owl_mi.scale.y
		_check(
			absf(obase) < 0.001 and absf(owl_mi.position.y) < 0.001,
			"base-pivot mesh: no-op lift, AABB base on authored root (base_y=%.4f position.y=%.4f)" % [
				obase,
				owl_mi.position.y,
			]
		)
	ped.queue_free()
	stub.queue_free()
	# (owl arm above matched by mesh identity for the same naming reason)
	await process_frame

	# --- Gramophone anchor: run the REAL loader parse over the generated
	# Den level, then the REAL hub spawn, and compare the spawned Area
	# position against the authored root. ---
	var want := Vector3(5.298, 40.7126, 275.6059)
	var loader_script: GDScript = load(LOADER) as GDScript
	_check(loader_script != null, "level_loader.gd loads")
	if loader_script != null:
		var ll: Node = loader_script.new()
		root.add_child(ll)
		await process_frame
		var host := Node3D.new()
		root.add_child(host)
		var acc: Dictionary = ll.call("_new_accumulator") as Dictionary
		var parent := Node3D.new()
		host.add_child(parent)
		ll.call(
			"_parse_sublevel_file",
			"res://data/generated/levels/ThievesDenTest/ThievesDenTest_P.tatlevel.json",
			acc,
			parent
		)
		var result: Dictionary = acc.get("result", {}) as Dictionary
		var ph_arr: Array = result.get("phonograph_positions", []) as Array
		_check(
			not ph_arr.is_empty(),
			"loader exports phonograph_positions (count=%d)" % ph_arr.size(),
		)
		if not ph_arr.is_empty():
			var exported: Vector3 = ph_arr[0] as Vector3
			_check(
				exported.distance_to(want) < 0.001,
				"exported phonograph anchor == authored root (got %s)" % str(exported)
			)
			var hub_script: GDScript = load(HUB) as GDScript
			_check(hub_script != null, "thieves_den_hub.gd loads")
			if hub_script != null:
				var hub: Node = hub_script.new()
				hub.name = "ThievesDenHubProbe"
				host.add_child(hub)
				hub.call("_spawn_gramophone", host, Vector3.ZERO, result)
				var gram: Node3D = host.get_node_or_null("DenGramophoneArea") as Node3D
				_check(gram != null, "hub spawns DenGramophoneArea")
				if gram != null:
					_check(
						gram.position.distance_to(want) < 0.001,
						"spawned gramophone anchor == authored root (got %s)" % str(gram.position)
					)
					_check(
						gram.position.distance_to(exported) < 0.001,
						"spawned gramophone sits at exported phonograph_positions[0]"
					)
		ll.queue_free()
		host.queue_free()
	print("PROBE_DEN_ALIGN_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _finish() -> void:
	print("PROBE_DEN_ALIGN_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


class _StubLoader:
	extends Node
	var mesh_by_ue: Dictionary = {}

	func _get_mesh_and_shape(ue_mesh: String) -> Dictionary:
		return { "mesh": mesh_by_ue.get(ue_mesh) }
