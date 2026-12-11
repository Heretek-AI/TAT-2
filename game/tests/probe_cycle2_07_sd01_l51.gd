extends SceneTree
## Cycle2 07 Phase C regressions (SD-01 + L51), targeted probe.
##
## SD-01 (C2-07-01): swinging_door._build_leaf must consume the producer's
## Godot-space `rel_scale_v` (tools/parse_tables.py:2811/2852), never the raw
## UE `rel_scale` (dict leaves failed the old Array guard and rendered 20%
## narrow; Array leaves landed Y<->Z permuted via absf()).
##
## L51 (C2-07-17/18/19): loot tier lookup must normalize the authored
## `ETATLootType::MajorLoot`/`MinorLoot` strings (and lowercase
## `majorloot`) to the minor=1/major=3 costs; quest pickups resolve cost by
## authored type (DT_LootInfo_Quest: Major x30 / Minor x15; slot sizes
## DefaultLootSlotSize[Minor]=1 [Major]=3), and the carried entry must
## persist `authored_loot_type` so a KO-drop restore recovers it.
##
## Also drives the real suite-89 runner (test_w7s_loot_inventory.gd `run`)
## targeted, and load-checks every script this fix touches. Autoloads are
## resolved through the root node and scripts through load() at runtime
## (the run_tests.gd / probe_door_leaves.gd pattern): in standalone
## --script mode the GameState identifier is not yet registered when a
## preload const would compile.

const IDENT9: Array = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]

var _fails: int = 0
var _door_script: GDScript = null
var _loot_item_script: GDScript = null
var _loot_inv: GDScript = null


func _init() -> void:
	call_deferred("_run")


func _note(ok: bool, msg: String) -> void:
	if ok:
		print("PASS: ", msg)
	else:
		_fails += 1
		printerr("FAIL: ", msg)


func _check_leaf(tag: String, leaf: Dictionary, want: Vector3) -> void:
	var stub := StubLoader.new()
	var door: Node = _door_script.new()
	door.call("configure", {
		"pos": [0.0, 0.0, 0.0],
		"basis": IDENT9,
		"leaves": [leaf],
	}, stub)
	root.add_child(door)
	await process_frame
	await process_frame
	var pivot: Node3D = door.get_node_or_null("DoorPivot") as Node3D
	var mi: MeshInstance3D = null
	var box_size: Vector3 = Vector3.ZERO
	if pivot != null:
		for ch_v: Variant in pivot.get_children():
			if ch_v is MeshInstance3D and mi == null:
				mi = ch_v as MeshInstance3D
			elif ch_v is AnimatableBody3D:
				for gc_v: Variant in (ch_v as Node).get_children():
					if gc_v is CollisionShape3D:
						var shp: Shape3D = (gc_v as CollisionShape3D).shape
						if shp is BoxShape3D:
							box_size = (shp as BoxShape3D).size
	var got: Vector3 = Vector3.ZERO
	if mi != null:
		got = Vector3(
			mi.transform.basis.x.length(),
			mi.transform.basis.y.length(),
			mi.transform.basis.z.length(),
		)
	_note(
		mi != null and got.distance_to(want) < 0.001 and box_size.distance_to(want) < 0.001,
		"%s leaf_scale got=%s box=%s want=%s" % [tag, str(got), str(box_size), str(want)],
	)
	root.remove_child(door)
	door.free()
	stub.free()
	await process_frame


func _make_quest_item(authored: String, value: int) -> Node:
	var item: Node = _loot_item_script.new() as Node
	item.set("loot_tier", "quest")
	item.set("is_quest_item", true)
	item.set("authored_loot_type", authored)
	item.set("value", value)
	item.set("item_name", "Probe Relic")
	item.set("display_name", "Probe Relic")
	item.set("mesh_path", "")
	return item


func _run() -> void:
	var gs: Node = root.get_node_or_null("GameState")
	_note(gs != null, "autoload GameState present")
	if gs == null:
		print("C2_07_SUMMARY: fails=", _fails)
		quit(1)
		return

	# --- compile/load gate for every touched script ---
	for p: String in [
		"res://src/interact/swinging_door.gd",
		"res://src/interact/loot_inventory.gd",
		"res://src/missions/mission_controller.gd",
		"res://src/quests/personal_quest_spawner.gd",
	]:
		_note(load(p) != null, "loads: %s" % p)
	_door_script = load("res://src/interact/swinging_door.gd") as GDScript
	_loot_item_script = load("res://src/interact/loot_item.gd") as GDScript
	_loot_inv = load("res://src/interact/loot_inventory.gd") as GDScript

	# --- SD-01 leaf scale ---
	await _check_leaf("SD01-A dict-1.25", {
		"mesh": "probe",
		"rel_pos": [0.0, 0.0, 0.0],
		"rel_basis": IDENT9,
		"rel_scale": { "X": 1.25, "Y": 1.0, "Z": 1.0 },
		"rel_scale_v": [1.25, 1.0, 1.0],
	}, Vector3(1.25, 1.0, 1.0))
	await _check_leaf("SD01-B identity", {
		"mesh": "probe",
		"rel_pos": [0.0, 0.0, 0.0],
		"rel_basis": IDENT9,
		"rel_scale": null,
		"rel_scale_v": [1.0, 1.0, 1.0],
	}, Vector3.ONE)
	await _check_leaf("SD01-C godot-YZ", {
		"mesh": "probe",
		"rel_pos": [0.0, 0.0, 0.0],
		"rel_basis": IDENT9,
		"rel_scale": [1.0, 3.0, 2.0],
		"rel_scale_v": [1.0, 2.0, 3.0],
	}, Vector3(1.0, 2.0, 3.0))
	# Legacy fixture shape (run_tests 46b): rel_scale Array only, identity.
	await _check_leaf("SD01-D legacy-array-identity", {
		"mesh": "probe",
		"rel_pos": [0.0, 0.0, 0.0],
		"rel_basis": IDENT9,
		"rel_scale": [1.0, 1.0, 1.0],
	}, Vector3.ONE)

	# --- L51 tier normalization ---
	_note(
		int(_loot_inv.call("tier_slot_cost", "ETATLootType::MajorLoot")) == 3,
		"L51 raw ETATLootType::MajorLoot -> 3",
	)
	_note(int(_loot_inv.call("tier_slot_cost", "majorloot")) == 3, "L51 lowercase majorloot -> 3")
	_note(int(_loot_inv.call("tier_slot_cost", "MajorLoot")) == 3, "L51 MajorLoot -> 3")
	_note(
		int(_loot_inv.call("tier_slot_cost", "ETATLootType::MinorLoot")) == 1,
		"L51 raw ETATLootType::MinorLoot -> 1",
	)
	_note(int(_loot_inv.call("tier_slot_cost", "minorloot")) == 1, "L51 lowercase minorloot -> 1")
	_note(
		int(_loot_inv.call("tier_slot_cost", "quest")) == 3,
		"L51 bare quest fallback -> majority Major 3",
	)

	# --- L51 quest carry costs + persistence ---
	gs.set("loot_value", 0)
	gs.set("gross_ever_collected", 0)
	var empty_bag: Array[Dictionary] = []
	gs.set("carried_loot", empty_bag)
	gs.set("carried_tracking_active", false)
	var q_major: Node = _make_quest_item("ETATLootType::MajorLoot", 1000)
	var r1: Dictionary = _loot_inv.call("carry", q_major, null) as Dictionary
	_note(bool(r1.get("ok", false)), "L51 quest Major(raw) pickup refused")
	_note(
		int(gs.call("carried_slots_used")) == 3,
		"L51 quest Major(raw) used=%d want 3" % int(gs.call("carried_slots_used")),
	)
	var bag: Array = gs.get("carried_loot") as Array
	var entry1: Dictionary = bag[0] as Dictionary if not bag.is_empty() else {}
	_note(
		str(entry1.get("authored_loot_type", "")) == "ETATLootType::MajorLoot",
		"L51 carried entry persists authored_loot_type (got '%s')" % str(entry1.get("authored_loot_type", "<missing>")),
	)
	q_major.free()
	var q_minor: Node = _make_quest_item("ETATLootType::MinorLoot", 100)
	var r2: Dictionary = _loot_inv.call("carry", q_minor, null) as Dictionary
	_note(bool(r2.get("ok", false)), "L51 quest Minor(raw) pickup refused")
	_note(
		int(gs.call("carried_slots_used")) == 4,
		"L51 quest Minor(raw) used=%d want 4 (3+1)" % int(gs.call("carried_slots_used")),
	)
	q_minor.free()
	var q_lower: Node = _make_quest_item("majorloot", 500)
	var r3: Dictionary = _loot_inv.call("carry", q_lower, null) as Dictionary
	_note(bool(r3.get("ok", false)), "L51 quest majorloot pickup refused")
	_note(
		int(gs.call("carried_slots_used")) == 7,
		"L51 quest majorloot used=%d want 7 (4+3)" % int(gs.call("carried_slots_used")),
	)
	q_lower.free()

	# --- suite 89 targeted (real runner) ---
	var suite_script: GDScript = load("res://tests/test_w7s_loot_inventory.gd") as GDScript
	_note(suite_script != null, "suite89 script loads")
	if suite_script != null:
		var runner: RefCounted = suite_script.new() as RefCounted
		var out: Variant = await runner.call("run", root)
		var problems: Array = out as Array if out is Array else []
		for p_v: Variant in problems:
			_fails += 1
			printerr("FAIL: suite89: ", str(p_v))
		_note(problems.is_empty(), "suite89 targeted run problems=%d" % problems.size())

	print("C2_07_SUMMARY: fails=", _fails)
	quit(0 if _fails == 0 else 1)


class StubLoader:
	extends Node

	func _get_mesh_and_shape(_ue_mesh: String) -> Dictionary:
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		return { "mesh": m }
