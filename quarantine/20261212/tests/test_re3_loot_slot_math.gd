extends SceneTree
## RE-3 (N1/N7): pins the proven halves of the loot/slot math and labels
## the unproven native semantics STILL_UNVERIFIED with a named closer.
##
## N1 proven: BP_PickpocketFairy_FollowActor CDO Minor=1.0/Major=6.0
## (export[2] Properties; GA_Pickpocket_AcquireTarget Major=3.0 is dead,
## 0 GetRandomLootItem calls in GA bytecode per cycle3_fairy_civilian.md:11).
## Unproven: percent-vs-weight inside native GetRandomLootItem
## (TAT.hpp:10829) -- closer: Ghidra DoorProject query 1 (dump2 REPORT §5).
##
## N7 proven: InventorySlotMaxCapacity=12 (BP_TATPlayerState.json:1588),
## DefaultLootSlotSize[0..2]=1/1/3 (DefaultGame.ini:652-654) indexed by
## ETATLootType (TAT_enums.hpp:600-605), DT_LootInfo_Quest 45 rows
## Major x30/Minor x15 with UseSlotSizeOverride=false on all rows.
## Unproven: whether quest pickup charges the cap (TAT.hpp:10791/10792)
## -- closer: Ghidra AuthorityTryPickupLootItem/BP_HasRoomForLootIdentifier.
##
## Legs: L1 fairy constants == CDO values; L2 quest tier costs resolve by
## authored type (Major 3 / Minor 1, bare-quest majority fallback 3);
## L3 quest pickup charges the cap (current labelled fallback -- flips
## test-first if the N7 decompile proves a separate path).
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_re3_loot_slot_math.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("RE3 TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var fairy_script: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	_check(
		is_equal_approx(float(fairy_script.get("MINOR_LOOT_CHANCE")), 1.0)
			and is_equal_approx(float(fairy_script.get("MAJOR_LOOT_CHANCE")), 6.0),
		"RE3-N1 fairy CDO chances 1.0/6.0 (BP_PickpocketFairy_FollowActor export[2])",
		"RE3-N1 fairy chances diverged from CDO: minor=%s major=%s" % [
			str(fairy_script.get("MINOR_LOOT_CHANCE")), str(fairy_script.get("MAJOR_LOOT_CHANCE"))],
	)

	var inv_script: GDScript = load("res://src/interact/loot_inventory.gd") as GDScript
	inv_script.call("reset_settings_cache")
	_check(
		int(inv_script.call("tier_slot_cost", "ETATLootType::MajorLoot")) == 3
			and int(inv_script.call("tier_slot_cost", "ETATLootType::MinorLoot")) == 1
			and int(inv_script.call("tier_slot_cost", "quest")) == 3
			and int(inv_script.call("max_slots")) == 12,
		"RE3-N7 slot costs 1/3 + cap 12 (DefaultGame.ini:652-654, BP_TATPlayerState.json:1588)",
		"RE3-N7 slot costs diverged: major=%s minor=%s quest=%s cap=%s" % [
			str(inv_script.call("tier_slot_cost", "ETATLootType::MajorLoot")),
			str(inv_script.call("tier_slot_cost", "ETATLootType::MinorLoot")),
			str(inv_script.call("tier_slot_cost", "quest")),
			str(inv_script.call("max_slots"))],
	)

	# L3: quest pickup against the cap (N7 labelled fallback; flip test-first
	# when the Ghidra decompile lands). 4 Major quest items = 12 slots; the
	# 5th must be refused with the authored text.
	var gs: Node = root.get_node_or_null("GameState")
	_check(gs != null, "RE3 GameState autoload reachable", "RE3 GameState autoload MISSING")
	if gs != null:
		var snap_carried: Array = (gs.get("carried_loot") as Array).duplicate(true)
		var snap_value: int = int(gs.get("loot_value"))
		var snap_tracking: bool = bool(gs.get("carried_tracking_active"))
		gs.set("carried_loot", [])
		gs.set("loot_value", 0)
		gs.set("gross_ever_collected", 0)
		gs.set("carried_tracking_active", false)
		var loot_item_script: GDScript = load("res://src/interact/loot_item.gd") as GDScript
		var refused: bool = false
		for i in range(5):
			var item: Node = loot_item_script.new()
			item.set("loot_tier", "quest")
			item.set("is_quest_item", true)
			item.set("authored_loot_type", "ETATLootType::MajorLoot")
			item.set("value", 100)
			item.set("item_name", "RE3 Relic")
			item.set("display_name", "RE3 Relic")
			item.set("mesh_path", "")
			var res: Dictionary = inv_script.call("can_carry_item", item) as Dictionary
			if not bool(res.get("ok", true)):
				refused = true
				_check(
					str(res.get("reason", "")) == "inventory_full",
					"RE3-N7 5th Major quest refused (12-slot cap charges quest)",
					"RE3-N7 refusal reason wrong: %s" % str(res.get("reason", "")),
				)
			if i < 4:
				inv_script.call("carry", item, null)
			item.free()
		_check(refused, "RE3-N7 quest charges the cap (labelled fallback)", "RE3-N7 quest bypassed the cap")
		gs.set("carried_loot", snap_carried)
		gs.set("loot_value", snap_value)
		gs.set("carried_tracking_active", snap_tracking)

	print("RE3_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
