extends SceneTree
## H1-1 regression: loot-bag inventory must NOT block dash/dodge. Only a
## physically carried world prop does (Lane C3 / #338). The authored
## large-carry model is slow-not-blocked: GE_CarryingLargeCarryLoot sets
## MovementMaxSpeedMultiplier 0.6 (walk) and the Climbing variant 0.3, and
## Primary = Drop. Before the fix _is_carrying() ORed GameState.carried_loot
## into the gate, so the first loot pickup silently deleted both traversal
## abilities for the rest of the heist.
##
## Run: tools/godot --headless --path game --script res://tests/test_carry_gating.gd

var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		fails += 1


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		printerr("CARRY_GATING TIMEOUT")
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
		gs.set("carried_loot", [])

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

	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	player.global_position = Vector3(0.0, 0.2, 0.0)
	await physics_frame
	await physics_frame
	player.set_physics_process(false)

	# 1. One loot entry in the bag, no prop: dash must still fire.
	if gs != null:
		(gs.get("carried_loot") as Array).append({ "name": "test_loot", "value": 10, "tier": "minor" })
	player.set("dash_cooldown", 0.0)
	player.set("dash_active", false)
	player.set(
		"velocity",
		Vector3(0.0, 0.0, -0.4),
	) # W2 gate fixture: >0.5cm threshold via planar 0.4, boost-dominated (~8.4)
	player.call("_use_dash")
	_check(bool(player.get("dash_active")) == true,
		"H1-1 bag-only carry: dash fires (dash_active=%s)" % str(player.get("dash_active")))

	# 2. Same bag, dodge must fire too (grounded path).
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.call("_do_dodge")
	_check(bool(player.get("dodge_active")) == true,
		"H1-1 bag-only carry: dodge fires (dodge_active=%s)" % str(player.get("dodge_active")))

	# 3. A physically carried prop still blocks both (authored carry behaviour).
	var prop := Node3D.new()
	arena.add_child(prop)
	player.set("carried_prop", prop)
	player.set("dash_cooldown", 0.0)
	player.set("dash_active", false)
	player.set(
		"velocity",
		Vector3(0.0, 0.0, -0.4),
	) # W2 gate fixture: >0.5cm threshold via planar 0.4, boost-dominated (~8.4)
	player.call("_use_dash")
	_check(bool(player.get("dash_active")) == false,
		"H1-1 prop carry: dash stays blocked (dash_active=%s)" % str(player.get("dash_active")))
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.call("_do_dodge")
	_check(bool(player.get("dodge_active")) == false,
		"H1-1 prop carry: dodge stays blocked (dodge_active=%s)" % str(player.get("dodge_active")))
	player.set("carried_prop", null)
	prop.queue_free()

	# 4. Large-carry penalties are untouched: 0.6 walk / 0.3 climb.
	var LootInventoryScript: GDScript = load("res://src/interact/loot_inventory.gd") as GDScript
	var large: Array = [{ "is_large_carry": true }]
	var walk: float = float(LootInventoryScript.call("carry_speed_multiplier", large))
	var climb: float = float(LootInventoryScript.call("carry_climb_multiplier", large))
	var none_walk: float = float(LootInventoryScript.call("carry_speed_multiplier", []))
	_check(is_equal_approx(walk, 0.6), "large-carry walk multiplier preserved 0.6 (got %f)" % walk)
	_check(
		is_equal_approx(climb, 0.3),
		"large-carry climb multiplier preserved 0.3 (got %f)" % climb,
	)
	_check(is_equal_approx(none_walk, 1.0), "no large carry -> 1.0 speed (got %f)" % none_walk)

	if gs != null:
		gs.set("carried_loot", [])
	arena.queue_free()
	await process_frame
	print("CARRY_GATING SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
