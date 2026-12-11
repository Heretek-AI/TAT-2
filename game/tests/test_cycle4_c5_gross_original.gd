extends SceneTree
## C5-5 (cycle4 audit3): gross-Original must be idempotent per loot
## INSTANCE. KF100 carried £4,855 -> KO drop £0 carried; KF101 re-collect
## restores the SAME world loot. Original (gross ever-collected) counts a
## physical item once: re-collecting a KO drop must not double-count,
## while a NEW item (incl. guard pickpockets, which pass no instance id)
## always counts.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c5_gross_original.gd

## Lazy loads only (same pattern as test_cycle4_c6_economy.gd): const
## preloads pull autoload-dependent scripts (loot_item references the
## GameState autoload) at parse time and fail --script compile with
## "Identifier not found: GameState" BEFORE autoloads register. Load after
## two frames so /root/GameState exists for the dependency closure, and
## wait a frame after loading loot_item before instantiating it.
var LootItemScript: GDScript = null
var LootInventoryScript: GDScript = null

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


func _make_item(instance_id: String, value: int) -> Node:
	var item: Node = LootItemScript.new()
	item.set("item_name", "C5 Gem")
	item.set("display_name", "C5 Gem")
	item.set("value", value)
	item.set("loot_tier", "minor")
	item.set("authored_loot_type", "minor")
	item.set("authored_instance_id", instance_id)
	return item


func _run() -> void:
	await process_frame
	await process_frame
	LootItemScript = load("res://src/interact/loot_item.gd") as GDScript
	LootInventoryScript = load("res://src/interact/loot_inventory.gd") as GDScript
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(gs != null, "C5-5 GameState autoload present", "C5-5 GameState autoload missing")
	if gs == null:
		_finish()
		return
	# Snapshot everything touched; restore before exit.
	var sv: Dictionary = {
		"gross": int(gs.get("gross_ever_collected")),
		"value": int(gs.get("loot_value")),
		"collected": int(gs.get("loot_collected")),
		"carried": (gs.get("carried_loot") as Array).duplicate(true),
		"history": (gs.get("collected_loot_entries") as Array).duplicate(true),
		"tracking": bool(gs.get("carried_tracking_active")),
		"counted": (gs.get("gross_counted_instances") as Array).duplicate() if gs.get("gross_counted_instances") is Array else [],
	}
	# Fresh run accounting.
	gs.set("gross_ever_collected", 0)
	gs.set("loot_value", 0)
	gs.set("loot_collected", 0)
	gs.set("carried_loot", [])
	gs.set("collected_loot_entries", [])
	gs.set("carried_tracking_active", false)
	if gs.get("gross_counted_instances") is Array:
		gs.set("gross_counted_instances", [])

	# 1. First carry of instance A (£2,600) counts into gross.
	var r1: Dictionary = LootInventoryScript.call("carry", _make_item("c5-gem-a", 2600))
	_check(bool(r1.get("ok", false)), "C5-5.1 first carry accepted", "C5-5.1 carry rejected: %s" % str(r1.get("reason", "")))
	_check(int(gs.get("gross_ever_collected")) == 2600,
		"C5-5.1 gross counts first pickup (£2600)",
		"C5-5.1 gross=%d (want 2600)" % int(gs.get("gross_ever_collected")))
	var entry1: Dictionary = r1.get("entry", {}) as Dictionary
	_check(str(entry1.get("authored_instance_id", "")) == "c5-gem-a",
		"C5-5.1 carried entry preserves authored_instance_id",
		"C5-5.1 entry instance='%s'" % str(entry1.get("authored_instance_id", "")))

	# 2. KO drop: carried gives back, gross survives (KF100).
	var drop: Dictionary = gs.call("drop_carried_loot_for_knockout") as Dictionary
	_check((drop.get("dropped", []) as Array).size() == 1,
		"C5-5.2 KO drops the carried entry",
		"C5-5.2 dropped=%s" % str(drop.get("dropped", [])))
	_check(int(gs.get("gross_ever_collected")) == 2600 and int(gs.get("loot_value")) == 0,
		"C5-5.2 gross survives KO drop, carried value reverts (KF100)",
		"C5-5.2 gross=%d loot_value=%d (want 2600/0)" % [int(gs.get("gross_ever_collected")), int(gs.get("loot_value"))])

	# 3. Re-collect the SAME instance (KF101): gross must NOT double-count.
	var r2: Dictionary = LootInventoryScript.call("carry", _make_item("c5-gem-a", 2600))
	_check(bool(r2.get("ok", false)), "C5-5.3 re-collect accepted", "C5-5.3 re-carry rejected")
	_check(int(gs.get("gross_ever_collected")) == 2600,
		"C5-5.3 re-collect of same instance does not double-count gross",
		"C5-5.3 gross=%d (want 2600, double-counted)" % int(gs.get("gross_ever_collected")))
	_check(int(gs.get("loot_value")) == 2600,
		"C5-5.3 carried value restored on re-collect (KF101)",
		"C5-5.3 loot_value=%d (want 2600)" % int(gs.get("loot_value")))

	# 4. A NEW instance counts again.
	var r3: Dictionary = LootInventoryScript.call("carry", _make_item("c5-gem-b", 700))
	_check(bool(r3.get("ok", false)), "C5-5.4 new instance carry accepted", "C5-5.4 carry rejected")
	_check(int(gs.get("gross_ever_collected")) == 3300,
		"C5-5.4 new instance advances gross (£3300)",
		"C5-5.4 gross=%d (want 3300)" % int(gs.get("gross_ever_collected")))

	# 5. No-instance pickups (guard pickpocket path) always count.
	gs.call("add_loot", 1, 100, false)
	_check(int(gs.get("gross_ever_collected")) == 3400,
		"C5-5.5 instance-less add_loot still counts (£3400)",
		"C5-5.5 gross=%d (want 3400)" % int(gs.get("gross_ever_collected")))

	# Restore snapshot.
	gs.set("gross_ever_collected", int(sv.get("gross")))
	gs.set("loot_value", int(sv.get("value")))
	gs.set("loot_collected", int(sv.get("collected")))
	gs.set("carried_loot", sv.get("carried"))
	gs.set("collected_loot_entries", sv.get("history"))
	gs.set("carried_tracking_active", bool(sv.get("tracking")))
	if gs.get("gross_counted_instances") is Array:
		gs.set("gross_counted_instances", sv.get("counted"))
	_finish()


func _finish() -> void:
	print("C5_GROSS_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
