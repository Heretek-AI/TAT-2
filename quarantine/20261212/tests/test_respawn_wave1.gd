extends SceneTree
## Wave 1 respawn regressions for #333 (H-H19 / H-H20 / H-L05).
##
## Steam truth (`clip_20261203_steam_full` S18/S22, KF101/KF068): a knockout
## drops the carried haul into the world where it can be walked back and
## re-collected, and the safe-room respawn block is an "enemy inside the room"
## condition — not a guard behind a wall or on the floor above. A downed thief
## also sheds combat stagger / interaction state; the authored post-revive
## attribute set (`GE_SetPlayerAttributesAfterRecoverFromDowned`) is unextracted,
## so the port keeps a documented full-health PORT_DECISION.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_respawn_wave1.gd

const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const FLOOR_TOP_Y: float = 0.0
const WALL_MIN_X: float = 2.8
const DROPPED_CLEARANCE: float = 0.35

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
	var root: Window = get_root()
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		_check(false, "GameState autoload present", "GameState autoload missing")
		_finish()
		return
	var sv_state: String = str(gs.get("state"))
	var sv_map: String = str(gs.get("active_map_id"))
	var sv_order: int = int(gs.get("active_contract_order"))

	# Isolated-at-origin test arena: a 20 m floor whose top is y=0 and a wall
	# slab whose inner face is x=2.8 (matches WALL_MIN_X).
	var floor_body: StaticBody3D = _make_box_body(Vector3(20.0, 1.0, 20.0), Vector3(0.0, -0.5, 0.0))
	var wall_body: StaticBody3D = _make_box_body(Vector3(0.4, 4.0, 10.0), Vector3(3.0, 2.0, 0.0))
	root.add_child(floor_body)
	root.add_child(wall_body)

	# --- H-H19: dropped loot rests on the floor and keeps wall clearance -----
	var mission_script: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(
		mission_script != null,
		"mission_controller.gd loads",
		"mission_controller.gd failed to load",
	)
	var mission: Node3D = mission_script.new() as Node3D
	root.add_child(mission)
	await process_frame
	await physics_frame
	await physics_frame
	gs.set("state", "playing")
	mission.set("respawn_block_override", 0)
	mission.call("set_test_spawn_pos", Vector3(2.0, 2.0, 0.0))
	var drop_entries: Array[Dictionary] = []
	for i: int in range(6):
		drop_entries.append({
			"name": "Relic %d" % i, "display_name": "Relic %d" % i, "value": 100,
			"tier": "major", "is_quest_item": false, "is_large_carry": false,
			"loot_tag": "", "mesh_path": "", "carry_mesh_path": "", "objective_id": "",
		})
	mission.call("_spawn_dropped_loot", drop_entries, Vector3(2.0, 2.0, 0.0))
	await process_frame
	var dropped_nodes: Array[Node] = []
	for c: Node in mission.get_children():
		if c is Area3D and c.has_meta("knockout_drop"):
			dropped_nodes.append(c)
	_check(dropped_nodes.size() == 6,
		"H-H19 spawns one world actor per dropped entry",
		"dropped actors=%d want 6" % dropped_nodes.size())
	var grounded: int = 0
	var clear: int = 0
	var max_x: float = -INF
	for c: Node in dropped_nodes:
		var item: Node3D = c as Node3D
		var bottom: float = float(mission.call("_spawned_mesh_bottom", item))
		if absf((item.position.y + bottom) - 0.03) < 0.05 and item.position.y < 1.0:
			grounded += 1
		if item.position.x <= WALL_MIN_X - DROPPED_CLEARANCE + 0.001:
			clear += 1
		max_x = maxf(max_x, item.position.x)
		c.queue_free()
	_check(grounded == dropped_nodes.size(),
		"H-H19 every drop's mesh bottom rests on the floor (0.03 m), not +0.5 m in the air",
		"grounded=%d/%d" % [grounded, dropped_nodes.size()])
	_check(clear == dropped_nodes.size(),
		"H-H19 every drop keeps %.2f m from the wall face (max x=%.2f, face=%.2f)" % [
			DROPPED_CLEARANCE,
			max_x,
			WALL_MIN_X,
		],
		"clear=%d/%d max_x=%.2f" % [clear, dropped_nodes.size(), max_x])
	await process_frame
	await process_frame

	# H-H19 wall-adjacent KO: capsule radius 0.32 lets the player stand at
	# x=2.4 next to the x=2.8 wall; the +0.6 m grid slot is x=3.0, i.e. inside
	# the wall solid. A clearance ray starting inside the solid must still
	# report blocked (`hit_from_inside`), so the slot shrinks back instead of
	# spawning an embedded drop.
	_check(mission.call("_dropped_loot_xz_clear", Vector3(3.0, 2.0, 0.0)) == false,
		"H-H19 a slot inside the wall solid is reported blocked",
		"_dropped_loot_xz_clear(3.0,2.0,0) returned true for an embedded slot")
	mission.call("_spawn_dropped_loot", drop_entries, Vector3(2.4, 2.0, 0.0))
	var adjacent_nodes: Array[Node] = []
	for c: Node in mission.get_children():
		if c is Area3D and c.has_meta("knockout_drop") and not c.is_queued_for_deletion():
			adjacent_nodes.append(c)
	var adjacent_grounded: int = 0
	var adjacent_clear: int = 0
	var adjacent_max_x: float = -INF
	for c: Node in adjacent_nodes:
		var item: Node3D = c as Node3D
		var bottom: float = float(mission.call("_spawned_mesh_bottom", item))
		if absf((item.position.y + bottom) - 0.03) < 0.05 and item.position.y < 1.0:
			adjacent_grounded += 1
		if item.position.x <= WALL_MIN_X - DROPPED_CLEARANCE + 0.001:
			adjacent_clear += 1
		adjacent_max_x = maxf(adjacent_max_x, item.position.x)
		c.queue_free()
	_check(adjacent_nodes.size() == 6 and adjacent_clear == adjacent_nodes.size() \
		and adjacent_grounded == adjacent_nodes.size(),
		"H-H19 wall-adjacent KO keeps every drop outside the wall solid and on the floor (max x=%.2f, face=%.2f)" % [
			adjacent_max_x,
			WALL_MIN_X,
		],
		"adjacent size=%d clear=%d grounded=%d max_x=%.2f" % [
			adjacent_nodes.size(),
			adjacent_clear,
			adjacent_grounded,
			adjacent_max_x,
		])
	await process_frame

	# --- H-H20: wall / floor aware respawn block ------------------------------
	mission.set("respawn_block_override", -1)
	mission.call("set_test_spawn_pos", Vector3.ZERO)
	var guard := MockGuard.new()
	guard.alert_state = "COMBAT"
	guard.add_to_group("guards")
	root.add_child(guard)
	guard.position = Vector3(5.0, 0.0, 0.0)
	_check(mission.call("is_respawn_blocked") == false,
		"H-H20 a guard behind a wall does not block [HOLD] RESPAWN",
		"wall-blind block: guard at x=5 behind the x=2.8 wall still blocks")
	guard.position = Vector3(0.0, 0.0, 7.0)
	_check(mission.call("is_respawn_blocked") == true,
		"H-H20 a guard 7 m away in the same room still blocks",
		"same-room guard at 7 m was ignored")
	guard.position = Vector3(5.0, 3.0, 0.0)
	_check(mission.call("is_respawn_blocked") == false,
		"H-H20 a guard on the floor above does not block",
		"adjacent-floor guard (y+3) still blocks")
	guard.position = Vector3(5.0, 0.0, 0.0)
	mission.set("respawn_block_override", 1)
	_check(mission.call("is_respawn_blocked") == true,
		"H-H20 respawn_block_override=1 still forces the block seam",
		"override=1 ignored")
	mission.set("respawn_block_override", 0)
	_check(mission.call("is_respawn_blocked") == false,
		"H-H20 respawn_block_override=0 still forces clear",
		"override=0 ignored")
	root.remove_child(guard)
	guard.free()
	root.remove_child(mission)
	mission.free()

	# --- H-L05: downed state hygiene + documented revive HP contract ---------
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_script != null, "thief_character.gd loads", "thief_character.gd failed to load")
	var thief: CharacterBody3D = thief_script.new() as CharacterBody3D
	thief.set("staggered", true)
	thief.set("stagger_active", true)
	thief.set("_interact_hold_sec", 0.4)
	thief.set("astral_active", true)
	thief.call("_enter_downed")
	_check(bool(thief.get("staggered")) == false and bool(thief.get("stagger_active")) == false \
		and float(thief.get("_interact_hold_sec")) < 0.0 and (thief.get("astral_active") == null or thief.get("astral_active") == false),
		"H-L05 _enter_downed clears stagger, interaction hold and astral",
		"staggered=%s stagger_active=%s hold=%s astral=%s" % [
			str(thief.get("staggered")), str(thief.get("stagger_active")),
			str(thief.get("_interact_hold_sec")), str(thief.get("astral_active"))])
	var max_hp: float = float(thief.get("max_health"))
	thief.set("health", 1.0)
	thief.call("revive")
	# Wave2 Lane A / GOALS G6: authored GE_SetPlayerAttributesAfterRecoverFromDowned
	# Overrides Health and Stamina to 0.3 x Max (Coefficient 0.3 in extracted
	# dump). The former full-restore PORT_DECISION pin contradicted shipped data.
	_check(bool(thief.get("is_downed")) == false and is_equal_approx(float(thief.get("health")), 0.3 * max_hp),
		"H-L05 revive clears downed and applies authored 0.3xMax restore",
		"downed=%s health=%s max=%s" % [
			str(thief.get("is_downed")), str(thief.get("health")), str(max_hp)])
	_check(bool(thief.call("can_act")) == true,
		"H-L05 a revived thief can act (no stale stagger lockout)",
		"can_act() false after revive")
	thief.free()

	root.remove_child(floor_body)
	root.remove_child(wall_body)
	floor_body.free()
	wall_body.free()

	gs.set("state", sv_state)
	gs.set("active_map_id", sv_map)
	gs.set("active_contract_order", sv_order)
	_finish()


func _finish() -> void:
	print("RESPAWN_WAVE1_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)


class MockGuard extends Node3D:
	var alert_state: String = "COMBAT"

	func get_alert_state() -> Dictionary:
		return { "state": alert_state }
