extends SceneTree
## 05-44 regression: equipping dash must never overwrite an authored
## non-empty Secondary seat. DT_GearMetadata Dash.ToolLoadoutSlotCategory
## = Loadout.Slot.SecondaryTool (seat-competing); DA DefaultLoadout ships
## Secondary-A=SmokeBomb, Secondary-B EMPTY. Fix: dash seats only into an
## EMPTY secondary (prefer B); refused when both are occupied.
## 05-35: GE_CarryingLargeCarryLoot carries Status.SprintingDisabled, so a
## carrying sprint caps at the authored walk cap x 0.6 = 3.6 x 0.6 = 2.16
## (not sprint 5.4 x 0.6 = 3.24).
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_dash_seat_0544.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("DASH_SEAT_0544 TIMEOUT")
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
	# carried_loot is Array[Dictionary]; gs.set with a plain Array silently
	# no-ops in headless runs (typed array) -- seed via direct append/assign
	# through the typed property instead.

	var arena := Node3D.new()
	arena.name = "DashSeat0544Arena"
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

	# Authored defaults (DA_CharactersMetadata DefaultLoadout, Spider):
	# primary=zipwire, secondary_a=smoke_bomb, secondary_b="" (empty).
	player.set("_loadout_primary", "zipwire")
	player.set("_loadout_secondary_a", "smoke_bomb")
	player.set("_loadout_secondary_b", "")
	player.call("equip_tool", "zipwire")

	# 05-44 case 1: smoke seated in A, B empty -> dash equips, seats into
	# EMPTY B, smoke seat preserved.
	player.call("equip_tool", "dash")
	var seat_a1: String = str(player.get("_loadout_secondary_a"))
	var seat_b1: String = str(player.get("_loadout_secondary_b"))
	var equipped1: String = str(player.get("equipped_tool"))
	_check(seat_a1 == "smoke_bomb",
		"05-44 smoke seat preserved after dash equip (A=%s)" % seat_a1,
		"05-44 REGRESSION: dash overwrote authored smoke seat (A=%s B=%s equipped=%s)" % [
			seat_a1,
			seat_b1,
			equipped1,
		])
	_check(equipped1 == "dash" and seat_b1 == "dash",
		"05-44 dash seated in empty Secondary-B (B=%s equipped=%s)" % [seat_b1, equipped1],
		"05-44 dash B-seat wrong (B=%s equipped=%s)" % [seat_b1, equipped1])

	# 05-44 case 2: both secondaries occupied -> dash refused, seats intact.
	player.set("_loadout_secondary_a", "smoke_bomb")
	player.set("_loadout_secondary_b", "slithersap")
	player.call("equip_tool", "zipwire")
	player.call("equip_tool", "dash")
	var seat_a2: String = str(player.get("_loadout_secondary_a"))
	var seat_b2: String = str(player.get("_loadout_secondary_b"))
	var equipped2: String = str(player.get("equipped_tool"))
	_check(seat_a2 == "smoke_bomb" and seat_b2 == "slithersap",
		"05-44 both-occupied: seats preserved (A=%s B=%s)" % [seat_a2, seat_b2],
		"05-44 both-occupied REGRESSION: seats clobbered (A=%s B=%s)" % [seat_a2, seat_b2])
	_check(equipped2 != "dash",
		"05-44 both-occupied: dash equip refused (equipped=%s)" % equipped2,
		"05-44 both-occupied: dash equipped with no empty seat (equipped=%s A=%s B=%s)" % [
			equipped2,
			seat_a2,
			seat_b2,
		])

	# 05-35: SprintingDisabled while carrying a large relic caps sprint at
	# walk_speed x 0.6 = 2.16, not sprint_speed x 0.6 = 3.24.
	if gs != null:
		(gs.get("carried_loot") as Array).append({ "name": "Golden Throne", "tier": "major", "slot_cost": 3, "is_large_carry": true })
	var walk_speed: float = float(player.get("walk_speed"))
	var sprint_speed: float = float(player.get("sprint_speed"))
	var carry_sprint: float = float(player.call("effective_speed", sprint_speed, true))
	var carry_walk: float = float(player.call("effective_speed", walk_speed))
	_check(is_equal_approx(carry_sprint, 2.16),
		"05-35 carry-sprint capped at authored walk x0.6 = 2.16 (got %.4f)" % carry_sprint,
		"05-35 carry-sprint MISMATCH: got %.4f want 2.16 (walk=%.2f sprint=%.2f carry_walk=%.4f)" % [
			carry_sprint,
			walk_speed,
			sprint_speed,
			carry_walk,
		])
	_check(is_equal_approx(carry_walk, 2.16),
		"05-35 carry-walk remains 2.16 (got %.4f)" % carry_walk,
		"05-35 carry-walk wrong: got %.4f want 2.16" % carry_walk)

	if gs != null:
		(gs.get("carried_loot") as Array).clear()
	arena.queue_free()
	await process_frame
	print("DASH_SEAT_0544 SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
