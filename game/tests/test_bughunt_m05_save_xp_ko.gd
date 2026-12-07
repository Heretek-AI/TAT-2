extends SceneTree
## Bug-hunt M05 verification suite (#373, #374, #381, #382, #383).
##
## Covers:
##   1. #382: load_save preserves every live settings key written by
##      settings_ui.gd / input_rebinder.gd (bindings + bindings_schema,
##      resolution, fps_limit, the three look/move sensitivity labels and
##      the "custom" graphics-quality preset) instead of stripping them.
##   2. #383: a pre-schema save (no save_schema/loot_schema/applied_matches)
##      is migrated visibly: the stamps land on disk on that same load
##      instead of being backfilled silently by _ensure_defaults.
##   3. #383: a No Contract (free-play) getaway awards no contracts XP and
##      no time XP; a normal contract run still does; the co-op bonus is
##      part of the credited XP, not just the breakdown record.
##   4. #381: loot deposited in a stash still earns Major/Minor Loot XP:
##      build_payout carries the stashed entries in last_match and
##      record_contract_complete counts them.
##   5. #373: carried entries preserve requires_hold_take (plus the fact
##      provenance), _spawn_dropped_loot restores fact/authored-class/
##      hold metadata on the world actor, and a KO drop only reverts
##      objectives backed by entries actually in the dropped bag —
##      already-stashed set_item_* credit survives.
##   6. #374: start_contract guards tree membership right after
##      `await _start_nav_runtime(...)`.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_bughunt_m05_save_xp_ko.gd

const SAVE_SCRIPT := "res://src/core/save_system.gd"
const LOOT_ITEM_SCRIPT := "res://src/interact/loot_item.gd"
const LOOT_INV_SCRIPT := "res://src/interact/loot_inventory.gd"
const LOOT_STASH_SCRIPT := "res://src/interact/loot_stash.gd"
const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const TEST_SAVE_PATH := "user://m05_save_xp_ko_test.json"

var fails: int = 0
var checks: int = 0
var _gs: Node = null
var _ss: Node = null
var _snap: Dictionary = {}


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _gs_set_if_exists(prop: String, value: Variant) -> void:
	for p_v: Variant in _gs.get_property_list():
		var p: Dictionary = p_v as Dictionary
		if str(p.get("name", "")) == prop:
			_gs.set(prop, value)
			return


func _remove_user_file(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _write_json_file(path: String, data: Dictionary) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _snapshot_gs() -> void:
	var bag: Array[Dictionary] = []
	for e_v: Variant in (_gs.get("carried_loot") as Array):
		if e_v is Dictionary:
			bag.append((e_v as Dictionary).duplicate(true))
	var collected: Array = []
	var collected_v: Variant = _gs.get("collected_loot_entries")
	if collected_v is Array:
		collected = (collected_v as Array).duplicate(true)
	var peers: Array[int] = []
	var peers_v: Variant = _gs.get("extracted_players")
	if peers_v is Array:
		for peer_v: Variant in (peers_v as Array):
			peers.append(int(peer_v))
	_snap = {
		"carried_loot": bag,
		"collected_loot_entries": collected,
		"extracted_players": peers,
		"loot_value": int(_gs.get("loot_value")),
		"loot_collected": int(_gs.get("loot_collected")),
		"loot_goal": int(_gs.get("loot_goal")),
		"loot_needed": int(_gs.get("loot_needed")),
		"carried_tracking_active": bool(_gs.get("carried_tracking_active")),
		"stashed_loot_value": int(_gs.get("stashed_loot_value")),
		"mission_objectives": (_gs.get("mission_objectives") as Array).duplicate(true),
		"quest_item_acquired": bool(_gs.get("quest_item_acquired")),
		"free_play": bool(_gs.get("free_play")),
		"cleanout_run": bool(_gs.get("cleanout_run")),
		"difficulty": int(_gs.get("difficulty")),
		"elapsed_sec": float(_gs.get("elapsed_sec")),
		"active_mission_id": str(_gs.get("active_mission_id")),
		"active_map_id": str(_gs.get("active_map_id")),
		"active_contract_order": int(_gs.get("active_contract_order")),
		"loot_run_id": str(_gs.get("loot_run_id")),
		"last_payout": (_gs.get("last_payout") as Dictionary).duplicate(true),
		"knockout_count": int(_gs.get("knockout_count")),
	}


func _restore_gs() -> void:
	_gs.set("carried_loot", _snap.get("carried_loot", []))
	_gs_set_if_exists("collected_loot_entries", _snap.get("collected_loot_entries", []))
	_gs.set("extracted_players", _snap.get("extracted_players", []))
	_gs.set("loot_value", int(_snap.get("loot_value", 0)))
	_gs.set("loot_collected", int(_snap.get("loot_collected", 0)))
	_gs.set("loot_goal", int(_snap.get("loot_goal", 0)))
	_gs.set("loot_needed", int(_snap.get("loot_needed", 0)))
	_gs.set("carried_tracking_active", bool(_snap.get("carried_tracking_active", false)))
	_gs.set("stashed_loot_value", int(_snap.get("stashed_loot_value", 0)))
	_gs.set("mission_objectives", _snap.get("mission_objectives", []))
	_gs.set("quest_item_acquired", bool(_snap.get("quest_item_acquired", false)))
	_gs.set("free_play", bool(_snap.get("free_play", false)))
	_gs.set("cleanout_run", bool(_snap.get("cleanout_run", false)))
	_gs.set("difficulty", int(_snap.get("difficulty", 1)))
	_gs.set("elapsed_sec", float(_snap.get("elapsed_sec", 0.0)))
	_gs.set("active_mission_id", str(_snap.get("active_mission_id", "")))
	_gs.set("active_map_id", str(_snap.get("active_map_id", "")))
	_gs.set("active_contract_order", int(_snap.get("active_contract_order", 0)))
	_gs.set("loot_run_id", str(_snap.get("loot_run_id", "")))
	_gs.set("last_payout", _snap.get("last_payout", {}))
	_gs.set("knockout_count", int(_snap.get("knockout_count", 0)))
	_gs.call("notify_carried_loot_changed")


func _fresh_save_data() -> Dictionary:
	return (_ss.call("_defaults") as Dictionary).duplicate(true)


func _setup_save() -> void:
	_remove_user_file(TEST_SAVE_PATH)
	_remove_user_file(TEST_SAVE_PATH + ".tmp")
	var ss: Node = (load(SAVE_SCRIPT) as GDScript).new()
	ss.set("path_override", TEST_SAVE_PATH)
	root.add_child(ss)
	_ss = ss


func _teardown_save() -> void:
	if _ss != null and is_instance_valid(_ss):
		root.remove_child(_ss)
		_ss.free()
		_ss = null
	_remove_user_file(TEST_SAVE_PATH)
	_remove_user_file(TEST_SAVE_PATH + ".tmp")


# ------------------------------------------------------------------ #382 ---


func _check_settings_preserved() -> void:
	var craft: Dictionary = _fresh_save_data()
	var s: Dictionary = (craft["settings"] as Dictionary).duplicate(true)
	s["bindings"] = { "interact": { "kb": ["E"] } }
	s["bindings_schema"] = 1
	s["resolution"] = "1280x720"
	s["fps_limit"] = "60"
	s["mouse_look_sensitivity"] = "High"
	s["gamepad_look_sensitivity"] = "Low"
	s["gamepad_move_sensitivity"] = "High"
	s["graphics_quality"] = "custom"
	craft["settings"] = s
	# The live target is a fresh _defaults() profile (what _ready installs);
	# load_save must preserve the written keys through the validated merge.
	_ss.set("data", _fresh_save_data())
	_write_json_file(TEST_SAVE_PATH, craft)
	_ss.call("load_save")
	var live: Dictionary = _ss.call("get_settings") as Dictionary
	var bindings: Variant = live.get("bindings", null)
	_check(bindings is Dictionary and str(((bindings as Dictionary).get("interact", {}) as Dictionary).get("kb", [])[0] if ((bindings as Dictionary).get("interact", {}) as Dictionary).get("kb", []) is Array and (((bindings as Dictionary).get("interact", {}) as Dictionary).get("kb", []) as Array).size() > 0 else "") == "E",
		"#382 bindings survive load_save",
		"#382 bindings lost on load: settings=%s" % str(live.get("bindings", "<missing>")))
	_check(int(live.get("bindings_schema", -1)) == 1,
		"#382 bindings_schema survives load_save",
		"#382 bindings_schema lost on load: %s" % str(live.get("bindings_schema", "<missing>")))
	_check(str(live.get("resolution", "")) == "1280x720",
		"#382 resolution survives load_save",
		"#382 resolution lost on load: %s" % str(live.get("resolution", "<missing>")))
	_check(str(live.get("fps_limit", "")) == "60",
		"#382 fps_limit survives load_save",
		"#382 fps_limit lost on load: %s" % str(live.get("fps_limit", "<missing>")))
	_check(str(live.get("mouse_look_sensitivity", "")) == "High",
		"#382 mouse_look_sensitivity survives load_save",
		"#382 mouse_look_sensitivity lost on load: %s" % str(live.get("mouse_look_sensitivity", "<missing>")))
	_check(str(live.get("gamepad_look_sensitivity", "")) == "Low",
		"#382 gamepad_look_sensitivity survives load_save",
		"#382 gamepad_look_sensitivity lost on load: %s" % str(live.get("gamepad_look_sensitivity", "<missing>")))
	_check(str(live.get("gamepad_move_sensitivity", "")) == "High",
		"#382 gamepad_move_sensitivity survives load_save",
		"#382 gamepad_move_sensitivity lost on load: %s" % str(live.get("gamepad_move_sensitivity", "<missing>")))
	_check(str(live.get("graphics_quality", "")) == "custom",
		"#382 custom graphics_quality preset survives load_save",
		"#382 custom quality reset on load: %s" % str(live.get("graphics_quality", "<missing>")))


# ------------------------------------------------------------------ #383 ---


func _check_migrate_visible() -> void:
	var craft: Dictionary = _fresh_save_data()
	# Every other one-time migration already stamped, so only the root
	# save-schema migration can trigger the persistence write.
	craft["unlock_ids_migrated"] = true
	craft["progression_migrated"] = true
	craft["player_name_migrated"] = true
	craft["personal_quest_migrated"] = true
	var s: Dictionary = (craft["settings"] as Dictionary).duplicate(true)
	s["fov_migrated"] = true
	craft["settings"] = s
	craft.erase("save_schema")
	craft.erase("loot_schema")
	craft.erase("applied_matches")
	var lm: Dictionary = (craft["last_match"] as Dictionary).duplicate(true)
	lm["match_id"] = "m05-match-1"
	lm["applied"] = true
	lm["money_taken"] = 100
	craft["last_match"] = lm
	_ss.set("data", _fresh_save_data())
	_write_json_file(TEST_SAVE_PATH, craft)
	_ss.call("load_save")
	var on_disk: Dictionary = _read_json_file(TEST_SAVE_PATH)
	_check(int(on_disk.get("save_schema", -1)) == 8,
		"#383 save_schema stamp persisted by the migrating load",
		"#383 save_schema stamp not persisted: file=%s" % str(on_disk.get("save_schema", "<missing>")))
	_check(int(on_disk.get("loot_schema", -1)) == 1,
		"#383 loot_schema stamp persisted by the migrating load",
		"#383 loot_schema stamp not persisted: file=%s" % str(on_disk.get("loot_schema", "<missing>")))
	var ledger: Variant = on_disk.get("applied_matches", [])
	_check(ledger is Array and (ledger as Array).has("m05-match-1"),
		"#383 applied_matches backfill persisted by the migrating load",
		"#383 applied_matches not persisted: file=%s" % str(ledger))


func _stage_xp_run(free_play: bool, coop: bool) -> Dictionary:
	_gs.set("free_play", free_play)
	_gs.set("cleanout_run", false)
	_gs.set("difficulty", 1)
	_gs.set("elapsed_sec", 600.0)
	_gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	var peers: Array[int] = []
	if coop:
		peers = [11, 22]
	_gs.set("extracted_players", peers)
	var data: Dictionary = _fresh_save_data()
	data["xp"] = 0
	data["completed_contracts"] = { "1": { "best_score": 10, "ghost": false } }
	var lm: Dictionary = (data["last_match"] as Dictionary).duplicate(true)
	lm["carried"] = [
		{ "tier": "major", "is_quest_item": false, "value": 500 },
		{ "tier": "minor", "is_quest_item": false, "value": 100 },
		{ "tier": "minor", "is_quest_item": false, "value": 100 },
	]
	data["last_match"] = lm
	_ss.set("data", data)
	_ss.call("record_contract_complete", 1, 100, false, 600.0)
	return _ss.call("last_xp_award_detail") as Dictionary


func _check_xp_rules() -> void:
	var nc: Dictionary = _stage_xp_run(true, false)
	_check(bool(nc.get("no_contract", false)),
		"#383 No Contract run is flagged no_contract",
		"#383 free-play run not flagged: %s" % str(nc))
	_check(int(nc.get("contract_xp", -1)) == 0,
		"#383 No Contract run awards no contracts XP",
		"#383 No Contract contracts XP=%s (want 0)" % str(nc.get("contract_xp", "<missing>")))
	_check(int(nc.get("time_xp", -1)) == 0,
		"#383 No Contract run awards no time XP",
		"#383 No Contract time XP=%s (want 0)" % str(nc.get("time_xp", "<missing>")))
	var normal: Dictionary = _stage_xp_run(false, false)
	_check(int(normal.get("contract_xp", -1)) == 20,
		"#383 contract run still awards contracts XP (20)",
		"#383 contract run contracts XP=%s (want 20)" % str(normal.get("contract_xp", "<missing>")))
	_check(int(normal.get("time_xp", -1)) == 6,
		"#383 contract run still awards time XP (6 for 10 min)",
		"#383 contract run time XP=%s (want 6)" % str(normal.get("time_xp", "<missing>")))
	var solo: Dictionary = _stage_xp_run(false, false)
	var solo_xp: int = int(solo.get("xp_after", -1))
	var coop_run: Dictionary = _stage_xp_run(false, true)
	var coop_bonus: int = int(coop_run.get("coop_bonus", -1))
	var coop_xp: int = int(coop_run.get("xp_after", -1))
	_check(coop_bonus > 0,
		"#383 co-op run records a positive coop_bonus",
		"#383 coop_bonus=%d (want > 0)" % coop_bonus)
	_check(coop_xp - solo_xp == coop_bonus,
		"#383 coop_bonus is included in the credited XP",
		"#383 coop delta=%d but coop_bonus=%d" % [coop_xp - solo_xp, coop_bonus])


# ------------------------------------------------------------------ #381 ---


func _make_loot_item(tier: String, value: int, item_name: String) -> Node:
	var item: Node = (load(LOOT_ITEM_SCRIPT) as GDScript).new() as Node
	item.set("loot_tier", tier)
	item.set("value", value)
	item.set("item_name", item_name)
	item.set("display_name", item_name)
	item.set("is_quest_item", false)
	item.set("mesh_path", "")
	item.set("carry_mesh_path", "")
	return item


func _tier_counts(entries: Array) -> Dictionary:
	var major: int = 0
	var minor: int = 0
	for e_v: Variant in entries:
		if e_v is Dictionary:
			var e: Dictionary = e_v as Dictionary
			if bool(e.get("is_quest_item", false)):
				continue
			if str(e.get("tier", "")) == "major":
				major += 1
			elif str(e.get("tier", "")) == "minor":
				minor += 1
	return { "major": major, "minor": minor }


func _check_stashed_loot_xp() -> void:
	var inv: GDScript = load(LOOT_INV_SCRIPT) as GDScript
	var stash: GDScript = load(LOOT_STASH_SCRIPT) as GDScript
	_gs.call("reset_run", 1, "guildhall")
	_gs.set("difficulty", 1)
	stash.call("reset_for_test")
	var item_a: Node = _make_loot_item("major", 500, "M05 Major")
	var item_b: Node = _make_loot_item("minor", 100, "M05 Minor A")
	var item_c: Node = _make_loot_item("minor", 100, "M05 Minor B")
	var r1: Dictionary = inv.call("carry", item_a)
	var r2: Dictionary = inv.call("carry", item_b)
	var r3: Dictionary = inv.call("carry", item_c)
	item_a.free()
	item_b.free()
	item_c.free()
	_check(bool(r1.get("ok", false)) and bool(r2.get("ok", false)) and bool(r3.get("ok", false)),
		"#381 carry accepts major + 2 minors",
		"#381 carry refused: %s / %s / %s" % [
			str(r1.get("ok")),
			str(r2.get("ok")),
			str(r3.get("ok")),
		])
	stash.call("deposit_all")
	_check((_gs.get("carried_loot") as Array).is_empty() and int(_gs.get("stashed_loot_value")) == 700,
		"#381 deposit stashes the whole bag (700)",
		"#381 after deposit carried=%d stashed=%d" % [
			(_gs.get("carried_loot") as Array).size(),
			int(_gs.get("stashed_loot_value")),
		])
	var payout: Dictionary = inv.call("build_payout", "escape", { "objectives_complete": false })
	var counts: Dictionary = _tier_counts(payout.get("carried", []) as Array)
	_check(int(counts.get("major", -1)) == 1 and int(counts.get("minor", -1)) == 2,
		"#381 payout carries the stashed major/minor entries",
		"#381 payout counts=%s (want major 1 minor 2)" % str(counts))
	# Bank it and award XP: the recorded detail must count the stashed tiers.
	var data: Dictionary = _fresh_save_data()
	data["xp"] = 0
	data["completed_contracts"] = { "1": { "best_score": 10, "ghost": false } }
	_ss.set("data", data)
	_ss.call("bank_payout", payout)
	_gs.set("free_play", false)
	_ss.call("record_contract_complete", 1, 0, false, 0.0)
	var detail: Dictionary = _ss.call("last_xp_award_detail") as Dictionary
	var major_d: Dictionary = detail.get("major_loot", {}) as Dictionary
	var minor_d: Dictionary = detail.get("minor_loot", {}) as Dictionary
	_check(int(major_d.get("count", -1)) == 1 and int(minor_d.get("count", -1)) == 2,
		"#381 stashed loot earns Major/Minor Loot XP counts",
		"#381 detail major=%s minor=%s (want counts 1/2)" % [str(major_d), str(minor_d)])


# ------------------------------------------------------------------ #373 ---


func _objective(id: String) -> Dictionary:
	for o_v: Variant in (_gs.get("mission_objectives") as Array):
		if o_v is Dictionary and str((o_v as Dictionary).get("id", "")) == id:
			return (o_v as Dictionary).duplicate(true)
	return {}


func _check_ko_metadata() -> void:
	var inv: GDScript = load(LOOT_INV_SCRIPT) as GDScript
	_gs.call("reset_run", 1, "guildhall")
	# Carry-entry provenance: requires_hold_take + fact fields. (E1)
	var item: Node = _make_loot_item("quest", 2500, "M05 Relic")
	item.set("is_quest_item", true)
	item.set("requires_hold_take", true)
	item.set("authored_actor_class", "BP_LootBagActor")
	item.set("fact_source", "clue")
	var fids: Array[String] = ["Fact.M05"]
	item.set("fact_ids", fids)
	item.set("fact_params", { "location": "Vault" })
	item.set("objective_id", "vault_main")
	var carried: Dictionary = inv.call("carry", item)
	item.free()
	var entry: Dictionary = carried.get("entry", {}) as Dictionary
	_check(bool(entry.get("requires_hold_take", false)),
		"#373 carried entry preserves requires_hold_take",
		"#373 entry requires_hold_take=%s (want true)" % str(entry.get("requires_hold_take", "<missing>")))
	_check(entry.get("fact_ids", []) is Array and (entry.get("fact_ids", []) as Array).has("Fact.M05")
		and str((entry.get("fact_params", {}) as Dictionary).get("location", "")) == "Vault"
		and str(entry.get("fact_source", "")) == "clue"
		and str(entry.get("authored_actor_class", "")) == "BP_LootBagActor",
		"#373 carried entry preserves fact provenance",
		"#373 entry fact fields drifted: %s" % str(entry))
	# KO drop with a stashed set item: only the dropped minor leaves the bag,
	# so set_item_0/set_main credit must survive untouched. (E2)
	_gs.call("set_mission_objectives", [
		{ "id": "set_main", "label": "Set", "current": 1, "target": 2 },
		{ "id": "set_item_0", "label": "A", "current": 1, "target": 1 },
		{ "id": "set_item_1", "label": "B", "current": 0, "target": 1 },
		{ "id": "vault_main", "label": "Vault", "current": 0, "target": 1 },
	], 0)
	_gs.set("quest_item_acquired", true)
	_gs.set("loot_value", 100)
	_gs.set("loot_collected", 1)
	var bag: Array[Dictionary] = [
		{
			"name": "M05 Minor",
			"display_name": "M05 Minor",
			"value": 100,
			"tier": "minor",
			"slot_cost": 1,
			"is_quest_item": false,
			"is_large_carry": false,
			"loot_tag": "",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "",
		},
	]
	_gs.set("carried_loot", bag)
	var drop1: Dictionary = _gs.call("drop_carried_loot_for_knockout") as Dictionary
	var set0: Dictionary = _objective("set_item_0")
	var set_main: Dictionary = _objective("set_main")
	_check(bool(set0.get("done", false)) and int(set0.get("current", -1)) == 1,
		"#373 stashed set_item_0 stays done after KO",
		"#373 set_item_0 reverted by unrelated drop: %s" % str(set0))
	_check(int(set_main.get("current", -1)) == 1,
		"#373 set_main credit survives a KO that drops no set item",
		"#373 set_main current=%s (want 1)" % str(set_main.get("current", "<missing>")))
	_check(not bool(drop1.get("reverted", true)),
		"#373 unrelated drop reports no objective revert",
		"#373 unrelated drop reverted=%s" % str(drop1.get("reverted", "<missing>")))
	# KO drop carrying the set_item_1 quest piece: that objective (and one
	# set_main credit) revert, the stashed set_item_0 does not. (E3)
	_gs.call("set_mission_objectives", [
		{ "id": "set_main", "label": "Set", "current": 2, "target": 2 },
		{ "id": "set_item_0", "label": "A", "current": 1, "target": 1 },
		{ "id": "set_item_1", "label": "B", "current": 1, "target": 1 },
	], 0)
	_gs.set("quest_item_acquired", true)
	_gs.set("loot_value", 2500)
	_gs.set("loot_collected", 1)
	var bag2: Array[Dictionary] = [
		{
			"name": "M05 Set Piece",
			"display_name": "M05 Set Piece",
			"value": 2500,
			"tier": "quest",
			"slot_cost": 1,
			"is_quest_item": true,
			"is_large_carry": false,
			"loot_tag": "",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "set_item_1",
		},
	]
	_gs.set("carried_loot", bag2)
	var drop2: Dictionary = _gs.call("drop_carried_loot_for_knockout") as Dictionary
	var set1: Dictionary = _objective("set_item_1")
	var set0b: Dictionary = _objective("set_item_0")
	var set_main2: Dictionary = _objective("set_main")
	_check(not bool(set1.get("done", true)) and int(set1.get("current", -1)) == 0,
		"#373 dropped set_item_1 reverts on KO",
		"#373 set_item_1 did not revert: %s" % str(set1))
	_check(bool(set0b.get("done", false)),
		"#373 stashed set_item_0 still done after dropping set_item_1",
		"#373 set_item_0 reverted: %s" % str(set0b))
	_check(int(set_main2.get("current", -1)) == 1 and not bool(set_main2.get("done", true)),
		"#373 set_main loses exactly the dropped credit",
		"#373 set_main=%s (want current 1 not done)" % str(set_main2))
	_check(bool(drop2.get("reverted", false)),
		"#373 dropping a set piece reports the revert",
		"#373 drop2 reverted=%s" % str(drop2.get("reverted", "<missing>")))


func _check_spawn_metadata() -> void:
	# Mission instance with _ready neutralised (start_contract would load a
	# full map); _spawn_dropped_loot is inherited unchanged.
	var shim: GDScript = GDScript.new()
	shim.source_code = "extends \"res://src/missions/mission_controller.gd\"\nfunc _ready() -> void:\n\tpass\n"
	var err: int = shim.reload()
	if err != OK:
		_check(false, "#373 spawn shim compiles", "#373 shim reload err=%d" % err)
		return
	var mc: Node = shim.new()
	root.add_child(mc)
	await process_frame
	var dropped: Array = [{
		"name": "M05 Relic", "display_name": "M05 Relic", "value": 2500,
		"tier": "quest", "slot_cost": 1, "is_quest_item": true,
		"is_large_carry": false, "loot_tag": "Loot.Quest.M05",
		"mesh_path": "", "carry_mesh_path": "", "objective_id": "vault_main",
		"fact_ids": ["Fact.M05"], "fact_params": { "location": "Vault" },
		"fact_source": "clue", "authored_actor_class": "BP_LootBagActor",
		"requires_hold_take": true,
	}]
	mc.call("_spawn_dropped_loot", dropped, Vector3.ZERO)
	var spawned: Node = null
	for child: Node in mc.get_children():
		if child.has_meta("knockout_drop"):
			spawned = child
			break
	_check(
		spawned != null,
		"#373 KO drop spawns a world actor",
		"#373 no knockout_drop actor spawned",
	)
	if spawned != null:
		var sfids: Variant = spawned.get("fact_ids")
		var ok_facts: bool = sfids is Array and (sfids as Array).has("Fact.M05") \
			and str((spawned.get("fact_params") as Dictionary).get("location", "")) == "Vault" \
			and str(spawned.get("fact_source")) == "clue"
		_check(ok_facts,
			"#373 spawned drop restores fact_ids/fact_params/fact_source",
			"#373 spawned facts drifted: ids=%s params=%s source=%s" % [
				str(sfids),
				str(spawned.get("fact_params")),
				str(spawned.get("fact_source")),
			])
		_check(str(spawned.get("authored_actor_class")) == "BP_LootBagActor",
			"#373 spawned drop restores authored_actor_class",
			"#373 spawned authored_actor_class=%s" % str(spawned.get("authored_actor_class")))
		_check(bool(spawned.get("requires_hold_take")),
			"#373 spawned drop restores requires_hold_take",
			"#373 spawned requires_hold_take=%s (want true)" % str(spawned.get("requires_hold_take")))
	root.remove_child(mc)
	mc.free()


# ------------------------------------------------------------------ #374 ---


func _check_nav_guard() -> void:
	var text: String = FileAccess.get_file_as_string(MISSION_SCRIPT)
	var lines: PackedStringArray = text.split("\n")
	var guard_ok: bool = false
	for i: int in range(lines.size()):
		if lines[i].contains("await _start_nav_runtime(map_id)"):
			for j: int in range(i + 1, mini(i + 4, lines.size())):
				var clean: String = lines[j].strip_edges()
				if clean == "":
					continue
				guard_ok = clean == "if not is_inside_tree(): return"
				break
			break
	_check(guard_ok,
		"#374 start_contract guards is_inside_tree after the nav await",
		"#374 no is_inside_tree guard immediately after await _start_nav_runtime")


# ------------------------------------------------------------------ main ---


func _run() -> void:
	await process_frame
	_gs = root.get_node_or_null("GameState")
	if _gs == null:
		printerr("FAIL: GameState autoload missing")
		print("M05_SUMMARY: fails=1 checks=0")
		quit(1)
		return
	_snapshot_gs()
	_setup_save()
	await process_frame
	await process_frame
	_check_settings_preserved()
	_check_migrate_visible()
	_check_xp_rules()
	_check_stashed_loot_xp()
	_check_ko_metadata()
	await _check_spawn_metadata()
	_check_nav_guard()
	_teardown_save()
	_restore_gs()
	print("M05_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
