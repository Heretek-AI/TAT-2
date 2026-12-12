extends SceneTree
## Wave 2 audio/save HIGH regression suite (H-H08, H-H09).
##
## H-H08: `AudioManager._is_indoor()` used to pass
## `PhysicsBody3D.get_collision_exceptions()` (Array[PhysicsBody3D]) through
## `append_array()` into an Array[RID]. The audit called that a runtime type
## error, but the exact pre-fix construct is clean on Godot 4.7.2
## (probe: EXACT_OLD size=2 all_rid=true, exit 0), so this is a type-safety /
## clarity fix, not a reproduced crash. This suite drives the real ceiling
## probe with a collision exception and proves the exclusion still works. It
## also proves `_scene_surface()` keeps the authored Carpet / Glass / Metal
## surfaces instead of collapsing them to the map default (the live defect).
##
## H-H09: `SaveSystem.record_contract_complete()` now includes Major/Minor
## Loot XP and credits the authored No Contract ("Contract Inactive") getaway.
## The reference values are the Steam XP BREAKDOWN (KF104-KF105):
##   Getaway Successful 100 (contracts 20 + win 80) + Mission 20
##   + Major Loot 12 (2 x 6) + Minor Loot 18 (9 x 2) = +150 XP.
## A Cleanout / side-mission row stays no-credit, and `write_save()` must fail
## closed after a corrupt load (H-H09) instead of minting a fresh profile.
##
## Run (pgrep -a -i godot must be empty first):
##   tools/godot --headless --path game --script res://tests/test_audio_save_wave2.gd

const SaveScriptPath: String = "res://src/core/save_system.gd"
const TEST_DIR: String = "user://wave2_audio_save"

var fails: int = 0
var passed: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	await process_frame
	var am: Node = root.get_node_or_null("AudioManager")
	var ss: Node = root.get_node_or_null("SaveSystem")
	var gs: Node = root.get_node_or_null("GameState")
	_check(
		am != null,
		"W2AUD0 AudioManager autoload present",
		"W2AUD0 AudioManager autoload missing",
	)
	if am == null:
		_finish()
		return

	await _check_indoor_exclusion(am)
	_check_scene_surface(am, gs)

	if ss == null or gs == null:
		_check(false, "", "W2SAV0 SaveSystem/GameState autoloads present")
	else:
		_check_xp_contract(ss, gs)
	_check_corrupt_write_refusal()

	_finish()


# --- H-H08: _is_indoor type error + exclusion semantics ---------------------


func _check_indoor_exclusion(am: Node) -> void:
	var player := CharacterBody3D.new()
	player.name = "Wave2IndoorPlayer"
	player.add_to_group("player")
	player.position = Vector3.ZERO
	var player_shape := CollisionShape3D.new()
	player_shape.name = "PlayerShape"
	player_shape.shape = SphereShape3D.new()
	player.add_child(player_shape)
	root.add_child(player)

	var ceiling := StaticBody3D.new()
	ceiling.name = "Wave2Ceiling"
	ceiling.position = Vector3(0.0, 5.0, 0.0)
	var ceiling_shape := CollisionShape3D.new()
	ceiling_shape.name = "CeilingShape"
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 0.5, 6.0)
	ceiling_shape.shape = box
	ceiling.add_child(ceiling_shape)
	root.add_child(ceiling)

	# `get_collision_exceptions()` is non-empty here: the exact shape of the
	# old app-end input. 4.7.2 coerces it, so this asserts the explicit RID
	# path runs cleanly and still honors the exclusions.
	var bystander := StaticBody3D.new()
	bystander.name = "Wave2Bystander"
	root.add_child(bystander)
	player.add_collision_exception_with(bystander)

	for _i: int in range(3):
		await physics_frame
	var indoor: bool = bool(am.call("_is_indoor"))
	_check(
		indoor,
		"W2AUD1 _is_indoor() runs with PhysicsBody3D collision exceptions and sees the ceiling",
		"W2AUD1 _is_indoor() returned false with a ceiling overhead (or raised the Array[RID] type error)",
	)

	# The exclusion set must still be honored: excluding the ceiling makes the
	# ceiling probe miss and report outdoors.
	player.add_collision_exception_with(ceiling)
	for _i: int in range(2):
		await physics_frame
	var excluded_indoor: bool = bool(am.call("_is_indoor"))
	_check(
		not excluded_indoor,
		"W2AUD2 _is_indoor() honors collision exceptions (excluded ceiling -> outdoors)",
		"W2AUD2 excluded ceiling still counted as indoor (semantics lost)",
	)

	player.remove_from_group("player")
	player.queue_free()
	ceiling.queue_free()
	bystander.queue_free()
	for _i: int in range(2):
		await process_frame


# --- H-H08: authored surfaces survive the map rule --------------------------


func _check_scene_surface(am: Node, gs: Node) -> void:
	if gs == null:
		_check(false, "", "W2AUD3 GameState autoload missing for surface resolution")
		return
	var map_snap: String = str(gs.get("active_map_id"))
	var cases: Array = [
		["guildhall", "carpet", "carpet", "W2AUD3 Guildhall keeps the authored carpet"],
		["guildhall", "metal", "metal", "W2AUD4 Guildhall keeps the authored metal"],
		["guildhall", "glass", "glass", "W2AUD5 Guildhall keeps the authored glass"],
		["thieves_den", "carpet", "carpet", "W2AUD6 Thieves Den keeps the authored carpet"],
		["old_manor", "Carpet", "carpet", "W2AUD7 authored surface name is case-insensitive"],
		[
			"guildhall",
			"stone",
			"wet",
			"W2AUD8 Guildhall still defaults generic stone to wet outside",
		],
		[
			"thieves_den",
			"stone",
			"wood",
			"W2AUD9 Thieves Den still defaults generic stone to timber",
		],
		[
			"old_manor",
			"stone",
			"stone",
			"W2AUD10 Old Manor still defaults generic stone to stone outside",
		],
	]
	for c: Array in cases:
		gs.set("active_map_id", str(c[0]))
		var got: String = str(am.call("_scene_surface", str(c[1])))
		_check(
			got == str(c[2]),
			str(c[3]) + " (%s+%s -> %s)" % [str(c[0]), str(c[1]), got],
			str(c[3]) + " (%s+%s -> %s, want %s)" % [str(c[0]), str(c[1]), got, str(c[2])],
		)
	gs.set("active_map_id", map_snap)


# --- H-H09: XP award (KF104-KF105) + No Contract + Cleanout ----------------


func _carried_reference() -> Array:
	# 2 major + 9 minor carried items -> 12 + 18 loot XP at the authored 6 and
	# 2 weights (KF105), and no quest relic in the count.
	var carried: Array = []
	for i: int in range(2):
		carried.append({ "name": "M%d" % i, "tier": "major", "value": 100, "is_quest_item": false })
	for i: int in range(9):
		carried.append({ "name": "m%d" % i, "tier": "minor", "value": 20, "is_quest_item": false })
	carried.append({ "name": "Quest Relic", "tier": "major", "value": 500, "is_quest_item": true })
	return carried


func _xp_fixture(ss: Node, credits_contract: bool = true, xp: int = 1000) -> Dictionary:
	var data: Dictionary = ss.call("_defaults") as Dictionary
	data["xp"] = xp
	if credits_contract:
		data["completed_contracts"] = { "1": { "best_score": 100, "ghost": false } }
	data["last_match"] = { "carried": _carried_reference() }
	ss.set("data", data)
	return data


func _check_xp_contract(ss: Node, gs: Node) -> void:
	var data_now: Variant = ss.get("data")
	var detail_now: Variant = ss.call("last_xp_award_detail")
	if not (data_now is Dictionary) or not (detail_now is Dictionary):
		_check(false, "", "W2SAV0 SaveSystem data/detail shape is not a Dictionary")
		return
	var snap: Dictionary = {
		"data": (data_now as Dictionary).duplicate(true),
		"detail": (detail_now as Dictionary).duplicate(true),
		"warned": (ss.get("_no_xp_warned") as Dictionary).duplicate(true),
		"path": str(ss.get("path_override")),
		"load_failed": bool(ss.get("_load_failed")),
		"free": bool(gs.get("free_play")),
		"clean": bool(gs.get("cleanout_run")),
		"mission": str(gs.get("active_mission_id")),
		"difficulty": int(gs.get("difficulty")),
		"elapsed": float(gs.get("elapsed_sec")),
	}
	_reset_dir()
	ss.set("path_override", TEST_DIR + "/xp.json")
	ss.set("_load_failed", false)
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	gs.set("difficulty", 1)
	gs.set("elapsed_sec", 0.0)

	# Credited reference run: KF105's 100 + 20 + 12 + 18 = 150.
	_xp_fixture(ss)
	var before: int = int((ss.get("data") as Dictionary).get("xp", 0))
	ss.call("record_contract_complete", 2, 625, true)
	var detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var major_d: Dictionary = detail.get("major_loot", {}) as Dictionary
	var minor_d: Dictionary = detail.get("minor_loot", {}) as Dictionary
	var delta: int = int((ss.get("data") as Dictionary).get("xp", 0)) - before
	_check(int(detail.get("awarded", -1)) == 150 and delta == 150,
		"W2SAV1 credited reference run awards the KF105 +150 (100 getaway + 20 mission + 12 major + 18 minor)",
		"W2SAV1 credited award=%s delta=%d (want 150); detail=%s" % [
			str(detail.get("awarded", "")),
			delta,
			str(detail),
		])
	_check(int(major_d.get("count", -1)) == 2 and int(major_d.get("xp", -1)) == 12 and int(minor_d.get("count", -1)) == 9 and int(minor_d.get("xp", -1)) == 18,
		"W2SAV2 loot XP is the authored weight x count and quest relics stay excluded",
		"W2SAV2 major=%s minor=%s (want 2/12 and 9/18)" % [str(major_d), str(minor_d)])
	_check(bool(detail.get("no_contract", true)) == false and str(detail.get("reason", "")) == "credited",
		"W2SAV3 a normal contract runs credited with no_contract=false",
		"W2SAV3 normal detail=%s" % str(detail))

	# No Contract ("Contract Inactive", KF104) still awards XP -- win 80 +
	# major 12 + minor 18 = +130, with contracts/time XP zeroed
	# (#383 + review U6: mission XP is campaign credit, withheld without a
	# completion row) -- and must not write a completion row.
	gs.set("free_play", true)
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	_xp_fixture(ss)
	var cc_before: Dictionary = ((ss.get("data") as Dictionary).get("completed_contracts", {}) as Dictionary).duplicate(true)
	var before_nc: int = int((ss.get("data") as Dictionary).get("xp", 0))
	ss.call("record_contract_complete", 2, 625, true)
	var nc_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var nc_cc: Dictionary = (ss.get("data") as Dictionary).get("completed_contracts", {}) as Dictionary
	var nc_delta: int = int((ss.get("data") as Dictionary).get("xp", 0)) - before_nc
	_check(int(nc_detail.get("awarded", -1)) == 130 and nc_delta == 130 and bool(nc_detail.get("no_contract", false)) and str(nc_detail.get("reason", "")) == "credited",
		"W2SAV4 No Contract getaway awards +130 with no_contract=true (win 80 + mission 20 + loot 30; review U1: free-play objectives complete)",
		"W2SAV4 No Contract award=%s delta=%d detail=%s (want 130, no_contract=true, reason=credited)" % [
			str(nc_detail.get("awarded", "")),
			nc_delta,
			str(nc_detail),
		])
	_check(
		str(nc_cc) == str(cc_before),
		"W2SAV5 No Contract writes no contract completion row",
		"W2SAV5 No Contract wrote a completion row: %s (want %s)" % [str(nc_cc), str(cc_before)],
	)

	# KF104-KF105: the one-time +60 FTUE credit must not repeat on No Contract
	# runs (they write no completion row to consume it). A fresh profile must
	# award 130 then 260, never 190 then 380.
	gs.set("free_play", true)
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	_xp_fixture(ss, false, 0)
	ss.call("record_contract_complete", 2, 625, true)
	var ftue_first_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var ftue_first_xp: int = int((ss.get("data") as Dictionary).get("xp", 0))
	ss.call("record_contract_complete", 2, 625, true)
	var ftue_second_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var ftue_second_xp: int = int((ss.get("data") as Dictionary).get("xp", 0))
	_check(ftue_first_xp == 130 and int(ftue_first_detail.get("awarded", -1)) == 130 and int(ftue_first_detail.get("ftue_xp", -1)) == 0,
		"W2SAV4b first No Contract run awards 130 and pays no repeatable FTUE +60 (KF105)",
		"W2SAV4b first xp=%d detail=%s (want 130)" % [ftue_first_xp, str(ftue_first_detail)])
	_check(ftue_second_xp == 260 and int(ftue_second_detail.get("awarded", -1)) == 130 and int(ftue_second_detail.get("ftue_xp", -1)) == 0,
		"W2SAV4c second No Contract run awards 130 again (xp 260), not 190/380",
		"W2SAV4c second xp=%d detail=%s" % [ftue_second_xp, str(ftue_second_detail)])

	# A first-class Cleanout row still banks the haul but earns no campaign XP.
	gs.set("free_play", false)
	gs.set("cleanout_run", true)
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	_xp_fixture(ss)
	var before_clean: int = int((ss.get("data") as Dictionary).get("xp", 0))
	ss.call("record_contract_complete", 2, 625, true)
	var clean_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	_check(int((ss.get("data") as Dictionary).get("xp", 0)) == before_clean and int(clean_detail.get("awarded", -1)) == 0 and str(clean_detail.get("reason", "")) == "cleanout" and bool(clean_detail.get("no_contract", false)),
		"W2SAV6 a Cleanout row stays no-credit (awarded=0 reason=cleanout) and names the mode",
		"W2SAV6 Cleanout xp changed / detail=%s" % str(clean_detail))

	# Restore the live autoload state exactly.
	ss.set("data", snap["data"])
	ss.set("_last_xp_award", snap["detail"])
	ss.set("_no_xp_warned", snap["warned"])
	ss.set("path_override", snap["path"])
	ss.set("_load_failed", snap["load_failed"])
	gs.set("free_play", snap["free"])
	gs.set("cleanout_run", snap["clean"])
	gs.set("active_mission_id", snap["mission"])
	gs.set("difficulty", snap["difficulty"])
	gs.set("elapsed_sec", snap["elapsed"])
	_reset_dir()


# --- H-H09: corrupt load refuses the write ---------------------------------


func _check_corrupt_write_refusal() -> void:
	_reset_dir()
	# Loaded lazily: save_system.gd references the GameData autoload, which is
	# not registered yet when a `--script` main loop is parsed. By the time
	# this runs the autoloads exist, so the load resolves.
	var save_script: GDScript = load(SaveScriptPath) as GDScript
	if save_script == null:
		_check(false, "", "W2SAV7 save_system.gd did not load")
		_reset_dir()
		return
	var path: String = TEST_DIR + "/corrupt.json"
	var garbage: String = "{broken json,,"
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	_check(
		f != null,
		"W2SAV7 corrupt fixture writable",
		"W2SAV7 could not write the corrupt fixture",
	)
	if f == null:
		_reset_dir()
		return
	f.store_string(garbage)
	f.close()
	var sv: Node = save_script.new() as Node
	sv.set("path_override", path)
	sv.set("data", sv.call("_defaults"))
	sv.call("load_save")
	var failure: Dictionary = sv.call("get_load_failure") as Dictionary
	var backup: String = str(failure.get("backup_path", ""))
	_check(bool(sv.call("has_load_failure")) and backup != "" and FileAccess.file_exists(backup) and FileAccess.get_file_as_string(backup) == garbage,
		"W2SAV8 corrupt load quarantines the original bytes and reports the failure",
		"W2SAV8 corrupt load failure=%s backup=%s" % [str(failure), backup])
	var err: int = int(sv.call("write_save"))
	_check(
		err != OK,
		"W2SAV9 write_save() refuses after a corrupt load (fails closed)",
		"W2SAV9 write_save() returned OK after a corrupt load",
	)
	_check(
		not FileAccess.file_exists(path),
		"W2SAV10 a refused write mints nothing at save_path",
		"W2SAV10 a refused write recreated the corrupt save at save_path",
	)
	_check(
		not FileAccess.file_exists(str(sv.call("tmp_path"))),
		"W2SAV11 a refused write leaves no .tmp behind",
		"W2SAV11 a refused write left a .tmp behind",
	)
	sv.free()
	_reset_dir()


# --- helpers ---------------------------------------------------------------


func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


func _reset_dir() -> void:
	var abs_dir: String = _abs(TEST_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var dir: DirAccess = DirAccess.open(TEST_DIR)
		if dir != null:
			for name: String in dir.get_files():
				dir.remove(name)
			dir.list_dir_end()
		DirAccess.remove_absolute(abs_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _finish() -> void:
	print("AUDIO_SAVE_WAVE2_SUMMARY: fails=%d passed=%d" % [fails, passed])
	quit(1 if fails > 0 else 0)
