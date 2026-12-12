extends SceneTree
## Wave 3 mission-side regression for H-H22 (authored safe-room link -> HUD).
##
## Steam truth (`clip_20261203_steam_full` S18/S22): after a KO the player
## respawns in the safe room, and the Guildhall HUD marks that safe room.
## H-H04 (Wave 2) publishes `safe_room_linked` on the authored PlayerStart;
## this suite pins the mission side of the contract: `_spawn_player()` prefers
## the linked start over an earlier unlinked one and calls
## `hud.set_safe_room_linked(true)` for it, while an unlinked start and the
## test-only override pose clear the flag.
##
## The zero-position `safe_room_marker` placement in `hud.gd` is Wave 4 UI
## scope; this suite asserts only the flag the HUD consumes (suite 133 owns
## the visibility/icon behavior).
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_missions_wave3.gd

const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const LINKED_XZ: Vector3 = Vector3(5.0, 0.0, 5.0)
const UNLINKED_XZ: Vector3 = Vector3(-5.0, 0.0, -5.0)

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


func _make_floor(size: Vector3, at: Vector3) -> StaticBody3D:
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


func _last_linked_call(mock: MockHud) -> Variant:
	if mock.linked_calls.is_empty():
		return null
	return mock.linked_calls[mock.linked_calls.size() - 1]


func _run() -> void:
	await process_frame
	var root: Window = get_root()
	var gs: Node = root.get_node_or_null("GameState")
	_check(gs != null, "GameState autoload present", "GameState autoload missing")
	if gs == null:
		_finish()
		return
	var sv_state: String = str(gs.get("state"))
	var sv_map: String = str(gs.get("active_map_id"))
	var sv_order: int = int(gs.get("active_contract_order"))
	var sv_override: String = OS.get_environment("TAT2_SPAWN_OVERRIDE")
	OS.set_environment("TAT2_SPAWN_OVERRIDE", "")

	# A 40 m floor whose top is y=0 so both authored starts ground.
	var floor_body: StaticBody3D = _make_floor(Vector3(40.0, 1.0, 40.0), Vector3(0.0, -0.5, 0.0))
	root.add_child(floor_body)
	await physics_frame
	await physics_frame

	var mission_script: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(
		mission_script != null,
		"mission_controller.gd loads",
		"mission_controller.gd failed to load",
	)
	if mission_script == null:
		root.remove_child(floor_body)
		floor_body.free()
		_finish()
		return
	var mission: Node3D = mission_script.new() as Node3D
	root.add_child(mission)
	await process_frame
	await physics_frame
	await physics_frame
	# `_ready()` builds its own HUD; swap in the observable mock so the manual
	# `_spawn_player()` calls below record their `set_safe_room_linked` argument.
	var mock: MockHud = MockHud.new()
	root.add_child(mock)
	mission.set("hud", mock)

	# --- Linked start wins when it is authored after an unlinked start. ------
	var unlinked: Dictionary = {
		"name": "TATPlayerStart_0",
		"pos": UNLINKED_XZ,
		"safe_room_linked": false,
	}
	var linked: Dictionary = {
		"name": "TATSafeRoomPlayerStart_0",
		"pos": LINKED_XZ,
		"safe_room_linked": true,
		"safe_room_index": 6,
	}
	mission.call("_spawn_player", [], [unlinked, linked], {})
	await physics_frame
	await physics_frame
	var called_linked: Variant = _last_linked_call(mock)
	_check(mock.linked_calls.size() == 1 and called_linked is bool and bool(called_linked),
		"H-H22 a linked start calls hud.set_safe_room_linked(true)",
		"calls=%s (expected exactly [true])" % str(mock.linked_calls))
	var run_pos: Vector3 = mission.get("_run_spawn_pos") as Vector3
	# #348: the linked start must also sit within a vertical range of the
	# floor (top y=0), not merely below y=1.0: a floating or sunk spawn
	# passes the old bound but breaks the respawn contract.
	_check(absf(run_pos.x - LINKED_XZ.x) < 0.2 and absf(run_pos.z - LINKED_XZ.z) < 0.2 and run_pos.y > -0.5 and run_pos.y < 0.5,
		"H-H22 the linked start is selected as the spawn (x=%.2f, y=%.2f, z=%.2f)" % [
			run_pos.x,
			run_pos.y,
			run_pos.z,
		],
		"spawn pos=%s is not the linked start %s (earlier unlinked start still won?) or floats/sinks (y outside [-0.5, 0.5])" % [
			str(run_pos),
			str(LINKED_XZ),
		])

	# --- Unlinked start clears the flag. -------------------------------------
	mission.call("_spawn_player", [], [unlinked], {})
	await physics_frame
	await physics_frame
	var called_unlinked: Variant = _last_linked_call(mock)
	_check(mock.linked_calls.size() == 2 and called_unlinked is bool and not bool(called_unlinked),
		"H-H22 an unlinked start calls hud.set_safe_room_linked(false)",
		"calls=%s (expected [true, false])" % str(mock.linked_calls))
	run_pos = mission.get("_run_spawn_pos") as Vector3
	# #348: the unlinked spawn must also sit within a vertical range of the
	# floor (top y=0), not only at the right x/z: the old check accepted a
	# floating or sunk pose.
	_check(absf(run_pos.x - UNLINKED_XZ.x) < 0.2 and absf(run_pos.z - UNLINKED_XZ.z) < 0.2 and run_pos.y > -0.5 and run_pos.y < 0.5,
		"H-H22 the unlinked start is used when no linked start exists (x=%.2f, y=%.2f, z=%.2f)" % [
			run_pos.x,
			run_pos.y,
			run_pos.z,
		],
		"spawn pos=%s is not the unlinked start %s or floats/sinks (y outside [-0.5, 0.5])" % [
			str(run_pos),
			str(UNLINKED_XZ),
		])

	# --- Test-only override pose clears the flag even with a linked start. ---
	OS.set_environment("TAT2_SPAWN_OVERRIDE", "1,0,1")
	mission.call("_spawn_player", [], [linked], {})
	await physics_frame
	await physics_frame
	var called_override: Variant = _last_linked_call(mock)
	_check(mock.linked_calls.size() == 3 and called_override is bool and not bool(called_override),
		"H-H22 the override spawn pose clears the safe-room flag",
		"calls=%s (expected [true, false, false])" % str(mock.linked_calls))
	OS.set_environment("TAT2_SPAWN_OVERRIDE", sv_override)

	root.remove_child(mission)
	mission.free()
	root.remove_child(mock)
	mock.free()
	root.remove_child(floor_body)
	floor_body.free()

	gs.set("state", sv_state)
	gs.set("active_map_id", sv_map)
	gs.set("active_contract_order", sv_order)
	_finish()


func _finish() -> void:
	print("MISSIONS_WAVE3_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)


## Observable stand-in for the real HUD: records every mission-side flag call
## so the test checks the actual `hud.set_safe_room_linked(...)` argument
## instead of grepping source text.
class MockHud extends CanvasLayer:
	var linked_calls: Array[bool] = []

	func set_safe_room_linked(linked: bool) -> void:
		linked_calls.append(linked)
