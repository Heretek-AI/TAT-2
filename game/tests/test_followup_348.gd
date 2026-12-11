extends SceneTree
## Follow-up regressions for #343 #3 and #348 (H-H11 & H-H13).
##
## Tests:
##   (a) Pruned Chaser claim + move guard to 8 m -> expects Ranged (not Chaser)
##       and no fresh Chaser entry recreated in ReactionRoles.
##   (b) HearingOcclusion (#348 / H-H11):
##       - MAX_PORTAL_PASSES exhaustion inspects remaining segment, runs max 8
##         crossings, and increments stats().pass_exhaustions.
##       - <5 cm thin wall behind portal blocks (not skipped by PORTAL_ADVANCE_M).
##       - Cursor never overshoots `to` (wall beyond `to` does not block).
##       - Opening SwingingDoor still blocks acoustics while leaf collision is
##         active (is_open=true before OPEN_DISABLE_DEG), and passes once leaf
##         collision is disabled past OPEN_DISABLE_DEG.
##   (c) LightProbe (#348 / H-H13):
##       - Moving or rotating a registered SpotLight3D invalidates/updates the
##         cached light level immediately within the 80 ms throttle window.
##
## Run (serial Godot):
##   tools/godot --headless --path game --script res://tests/test_followup_348.gd
##
## Expected marker: `FOLLOWUP_348_SUMMARY: fails=0`.

const ReactionRoles := preload("res://src/ai/reaction_roles.gd")
const HearingOcclusion := preload("res://src/ai/hearing_occlusion.gd")
const LightProbeScript := preload("res://src/stealth/light_probe.gd")
const COMBAT_STATE := 3 # GuardAI.Alertness.COMBAT

var fails: int = 0
var checks: int = 0
var _host: Node3D = null
var _saved_portals: Array = []
var _saved_portals_loaded: bool = false


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	await process_frame
	_host = Node3D.new()
	root.add_child(_host)
	_saved_portals = HearingOcclusion._portals
	_saved_portals_loaded = HearingOcclusion._portals_loaded

	_test_pruned_chaser_at_8m()
	await _test_hearing_exhaustion()
	await _test_hearing_thin_wall_behind_portal()
	await _test_hearing_cursor_no_overshoot()
	await _test_hearing_opening_door_state()
	await _test_light_probe_spot_move_and_rotate()

	HearingOcclusion._portals = _saved_portals
	HearingOcclusion._portals_loaded = _saved_portals_loaded
	ReactionRoles.reset()
	if _host != null and is_instance_valid(_host):
		_host.queue_free()
	await process_frame
	print("FOLLOWUP_348_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)


# --- (a) Pruned Chaser claim re-grant (#343 #3) ------------------------------
func _test_pruned_chaser_at_8m() -> void:
	ReactionRoles.reset()
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd")
	var guard: CharacterBody3D = guard_script.new() as CharacterBody3D
	_host.add_child(guard)
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.set("state", COMBAT_STATE)
	guard.set("attack_cooldown", 5.0)

	var player := CharacterBody3D.new()
	_host.add_child(player)

	# Step 1: guard within EQS band_min (1.5 m) claims Chaser.
	guard.global_position = Vector3.ZERO
	player.global_position = Vector3(1.5, 0.0, 0.0)
	guard.call("_service_combat", player, 0.0)
	var role_close: String = str(guard.get("combat_role"))
	_check(role_close == ReactionRoles.ROLE_CHASER,
		"#343 #3: guard at 1.5 m claims Chaser",
		"#343 #3: expected Chaser at 1.5 m, got '%s'" % role_close)

	# Step 2: release the combat claim (the guard left combat range), let
	# the empty event expire via prune, then move guard to 8 m.
	# 06-06 (Depth-1 closure): a COMBAT event with non-empty claims is NEVER
	# pruned (DT Combat EndEventWhenNoConditionalRolesAssigned=false);
	# the old fixture called prune on a live claim and expected erasure.
	var key: String = "combat:%d" % player.get_instance_id()
	ReactionRoles.release_combat_at(guard.get_instance_id(), Time.get_ticks_msec())
	ReactionRoles.prune(Time.get_ticks_msec() + 10_000)
	_check(ReactionRoles.combat_claim_count(key) == 0,
		"#343 #3: prune erased the Chaser claim",
		"#343 #3: prune did not erase claim (count=%d)" % ReactionRoles.combat_claim_count(key))

	guard.global_position = Vector3(-8.0, 0.0, 0.0)
	player.global_position = Vector3.ZERO
	guard.call("_service_combat", player, 0.0)
	var role_far: String = str(guard.get("combat_role"))
	_check(role_far == ReactionRoles.ROLE_RANGED,
		"#343 #3: pruned Chaser at 8 m demotes to Ranged",
		"#343 #3: pruned Chaser at 8 m stayed/re-granted '%s'" % role_far)
	_check(ReactionRoles.combat_claim_count(key) == 0,
		"#343 #3: no fresh Chaser claim recreated at 8 m",
		"#343 #3: fresh Chaser claim was recreated at 8 m (count=%d)" % ReactionRoles.combat_claim_count(key))

	guard.queue_free()
	player.queue_free()


# --- (b) HearingOcclusion helpers --------------------------------------------
func _make_wall(pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	body.position = pos
	_host.add_child(body)
	return body


func _make_portal(pos: Vector3, scale_v: Vector3) -> Dictionary:
	return {
		"pos": [pos.x, pos.y, pos.z],
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"scale": [scale_v.x, scale_v.y, scale_v.z],
	}


func _inject_portals(rows: Array) -> void:
	HearingOcclusion._portals = rows
	HearingOcclusion._portals_loaded = true


func _build_portal_row(base: Vector3, count: int) -> Array:
	var walls: Array = []
	var portals: Array = []
	for i: int in range(count):
		var p: Vector3 = base + Vector3(0.0, 0.0, -float(i) * 2.0)
		walls.append(_make_wall(p, Vector3(4.0, 4.0, 0.04)))
		portals.append(_make_portal(p, Vector3(1.0, 1.0, 1.0)))
	_inject_portals(portals)
	return walls


func _free_nodes(nodes: Array) -> void:
	for n: Variant in nodes:
		if n is Node and is_instance_valid(n as Node):
			(n as Node).queue_free()


# --- (b1) MAX_PORTAL_PASSES exhaustion ---------------------------------------
func _test_hearing_exhaustion() -> void:
	var base := Vector3(12_000.0, 0.0, 12_000.0)
	var walls9: Array = _build_portal_row(base, 9)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res9: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 2.0),
		base + Vector3(0.0, 0.0, -18.0),
	)
	var st9: Dictionary = HearingOcclusion.stats()
	_check(not bool(res9.get("clear", true)),
		"H-H11 exhaustion: 9th portal wall blocks via tail inspection",
		"H-H11 exhaustion: 9th portal wall was skipped (clear=true)")
	_check(int(st9.get("portal_passes", -1)) == HearingOcclusion.MAX_PORTAL_PASSES,
		"H-H11 exhaustion: max 8 crossings charged (portal_passes=8)",
		"H-H11 exhaustion: portal_passes=%s (want 8)" % str(st9.get("portal_passes")))
	_check(int(st9.get("pass_exhaustions", -1)) == 1,
		"H-H11 exhaustion: pass_exhaustions incremented to 1",
		"H-H11 exhaustion: pass_exhaustions=%s (want 1)" % str(st9.get("pass_exhaustions")))
	_free_nodes(walls9)
	await process_frame


# --- (b2) <5 cm thin wall behind portal --------------------------------------
func _test_hearing_thin_wall_behind_portal() -> void:
	var base := Vector3(12_200.0, 0.0, 12_200.0)
	var wall_a: StaticBody3D = _make_wall(base, Vector3(4.0, 4.0, 0.01))
	var wall_b: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -0.03), Vector3(4.0, 4.0, 0.01))
	_inject_portals([_make_portal(base, Vector3(0.04, 0.04, 0.04))])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 1.0),
		base + Vector3(0.0, 0.0, -1.0),
	)
	_check(not bool(res.get("clear", true)),
		"H-H11 thin wall: 3 cm behind portal inside 5 cm advance still blocks",
		"H-H11 thin wall: 3 cm wall behind portal was skipped")
	_free_nodes([wall_a, wall_b])
	await process_frame


# --- (b3) Cursor never overshoots `to` ---------------------------------------
func _test_hearing_cursor_no_overshoot() -> void:
	var base := Vector3(12_400.0, 0.0, 12_400.0)
	var portal_wall: StaticBody3D = _make_wall(base, Vector3(4.0, 4.0, 0.01))
	var beyond_wall: StaticBody3D = _make_wall(
		base + Vector3(0.0, 0.0, -0.04),
		Vector3(4.0, 4.0, 0.01),
	)
	_inject_portals([_make_portal(base, Vector3(0.04, 0.04, 0.04))])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	# `to` is 2 cm past portal_wall (shorter than 5 cm advance); `beyond_wall` is 4 cm past.
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 1.0),
		base + Vector3(0.0, 0.0, -0.02),
	)
	_check(bool(res.get("clear", false)),
		"H-H11 cursor: wall beyond `to` does not block when remaining distance < PORTAL_ADVANCE_M",
		"H-H11 cursor: overshot `to` and hit wall beyond target (%s)" % str(res))
	_free_nodes([portal_wall, beyond_wall])
	await process_frame


# --- (b4) Opening door still blocks until collision disabled -----------------
func _test_hearing_opening_door_state() -> void:
	var base := Vector3(12_600.0, 0.0, 12_600.0)
	var door_script: GDScript = load("res://src/interact/swinging_door.gd")
	var door: Node3D = door_script.new() as Node3D
	door.name = "Followup348Door"
	door.position = base
	_host.add_child(door)
	var pivot := Node3D.new()
	door.add_child(pivot)
	door.set("pivot", pivot)
	var leaf := AnimatableBody3D.new()
	leaf.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 2.0, 0.1)
	cs.shape = box
	leaf.add_child(cs)
	pivot.add_child(leaf)
	var bodies: Array = [leaf]
	door.set("_leaf_bodies", bodies)
	door.add_to_group("swinging_doors")
	await process_frame

	var hit: Vector3 = base + Vector3(0.4, 1.0, 0.0)
	_check(HearingOcclusion.closed_door_at(hit) == "Followup348Door",
		"H-H11 door: closed door blocks acoustics",
		"H-H11 door: closed door failed to block")

	# Simulate swing start: is_open=true, angle=30 deg (< OPEN_DISABLE_DEG=70).
	door.set("is_open", true)
	pivot.rotation.y = deg_to_rad(30.0)
	door.call("_update_leaf_collision")
	_check(HearingOcclusion.closed_door_at(hit) == "Followup348Door",
		"H-H11 door: opening door at 30 deg (is_open=true) still blocks acoustics",
		"H-H11 door: opening door at 30 deg prematurely passed acoustics")

	# Swing past OPEN_DISABLE_DEG (80 deg > 70 deg): wait for deferred collision_layer=0.
	pivot.rotation.y = deg_to_rad(80.0)
	door.call("_update_leaf_collision")
	await physics_frame
	await process_frame
	_check(leaf.collision_layer == 0 and HearingOcclusion.closed_door_at(hit) == "",
		"H-H11 door: door past OPEN_DISABLE_DEG passes acoustics once collision disabled",
		"H-H11 door: door past OPEN_DISABLE_DEG still blocked acoustics (layer=%d)" % leaf.collision_layer)

	door.queue_free()
	await process_frame


# --- (c) LightProbe spotlight move/rotate invalidates 80 ms cache ------------
func _test_light_probe_spot_move_and_rotate() -> void:
	var base := Vector3(12_800.0, 0.0, 12_800.0)
	var arena := Node3D.new()
	arena.position = base
	_host.add_child(arena)
	var probe: Node = LightProbeScript.new()
	arena.add_child(probe)
	var spot := SpotLight3D.new()
	spot.light_energy = 1.0
	spot.spot_range = 12.0
	spot.spot_angle = 30.0
	spot.position = Vector3(0.0, 3.0, 0.0)
	arena.add_child(spot)
	probe.call("register_light", spot)
	await physics_frame

	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var sample: Vector3 = base + Vector3(5.0, 0.0, 0.0)
	var c0: int = int(probe.call("sample_compute_count"))
	var v1: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))

	# Rotate spotlight toward sample within 80 ms window.
	spot.look_at(sample)
	var v2: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	var c1: int = int(probe.call("sample_compute_count"))
	_check(v2 > v1 + 0.1 and c1 == c0 + 2,
		"H-H13 spot rotate: recomputes immediately within 80 ms (%.3f -> %.3f)" % [v1, v2],
		"H-H13 spot rotate: stale cache (v1=%.3f v2=%.3f c0=%d c1=%d)" % [v1, v2, c0, c1])

	# Move spotlight away so sample falls out of range/cone within 80 ms window.
	spot.global_position = base + Vector3(0.0, 3.0, 20.0)
	var v3: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	var c2: int = int(probe.call("sample_compute_count"))
	_check(v3 < v2 - 0.1 and c2 == c0 + 3,
		"H-H13 spot move: recomputes immediately within 80 ms (%.3f -> %.3f)" % [v2, v3],
		"H-H13 spot move: stale cache (v2=%.3f v3=%.3f c1=%d c2=%d)" % [v2, v3, c1, c2])

	arena.queue_free()
	await process_frame
