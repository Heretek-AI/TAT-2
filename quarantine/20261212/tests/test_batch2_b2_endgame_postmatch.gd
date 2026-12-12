extends SceneTree
## Lane B2 (#335): endgame HUD readout, stash value toast, XP breakdown
## persistence, live extraction -> spectate -> loading -> 2-page PostMatchUI.
##
## Preserves: suite 89.61-63 notify/deposit toast semantics, suite 91 immediate
## banking, suite 106 labels/focus/ui_cancel, suite 108 stash toasts, suite 112
## Continue/close/focus contracts, Batch 1 revert toast. Heavy integration
## (run_tests.gd scheduling) is owned by the batch integrator.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_batch2_b2_endgame_postmatch.gd

const HUD_SCRIPT: String = "res://src/ui/hud.gd"
const TOAST_SCRIPT: String = "res://src/ui/ui_toast.gd"
const STASH_SCRIPT: String = "res://src/interact/loot_stash.gd"
const GATE_SCRIPT: String = "res://src/interact/escape_gate.gd"
const MISSION_SCRIPT: String = "res://src/missions/mission_controller.gd"
const POST_MATCH_SCRIPT: String = "res://src/ui/post_match_ui.gd"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _labels_text(root_node: Node) -> String:
	var out: PackedStringArray = []
	for l: Node in root_node.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	for b: Node in root_node.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return "\n".join(out)


func _gs() -> Node:
	return root.get_node_or_null("/root/GameState")


func _ss() -> Node:
	return root.get_node_or_null("/root/SaveSystem")


func _nm() -> Node:
	return root.get_node_or_null("/root/NetManager")


func _run() -> void:
	await _readout_checks()
	await _stash_toast_checks()
	await _save_breakdown_checks()
	await _gate_spectate_checks()
	await _mission_flow_checks()
	await _hud_live_flow_checks()
	await _post_match_page_checks()
	print("BATCH2_B2_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


# --- 1. Endgame exit readout -----------------------------------------------


func _readout_checks() -> void:
	var gs: Node = _gs()
	_check(gs != null, "B2.1 GameState autoload is present")
	if gs == null:
		return
	var snap: Dictionary = {
		"phase": str(gs.get("phase")), "map": str(gs.get("active_map_id")),
		"run_limit": float(gs.get("run_time_limit")),
		"end_limit": float(gs.get("endgame_time_limit")),
		"end_elapsed": float(gs.get("endgame_elapsed")),
		"objs": (gs.get("mission_objectives") as Array).duplicate(true),
	}
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	root.add_child(hud)
	await _wait(4)
	gs.set("active_map_id", "guildhall")
	gs.set("phase", "main")
	gs.set("mission_objectives", [])
	var began: bool = bool(gs.call("begin_endgame"))
	_check(began, "B2.2 begin_endgame enters the endgame window")
	hud.call("_update_objectives_and_loot", false)
	var text: String = (hud.get("obj_lbl") as Label).text
	_check(text.find("2ND FLOOR EXIT") >= 0,
		"B2.3 endgame readout names the authored exit (%s)" % text)
	_check(text.find("DOOR") < 0,
		"B2.4 invented DOOR prefix is gone (%s)" % text)
	_check(text.find("08:00") >= 0,
		"B2.5 endgame countdown renders MM:SS (%s)" % text)
	var col: Color = (hud.get("obj_lbl") as Label).get_theme_color("font_color")
	_check(col.is_equal_approx(Color(0.878431, 0.227451, 0.227451)),
		"B2.6 endgame readout is red #E03A3A (%s)" % str(col))
	gs.set("active_map_id", "old_manor")
	hud.call("_update_objectives_and_loot", false)
	var om_text: String = (hud.get("obj_lbl") as Label).text
	_check(om_text.find("SECOND FLOOR STAIRWELL") >= 0,
		"B2.7 old manor defaults to its authored exit (%s)" % om_text)
	gs.set("phase", "main")
	gs.set("run_time_limit", 0.0)
	hud.call("_update_objectives_and_loot", false)
	var main_text: String = (hud.get("obj_lbl") as Label).text
	_check(main_text.find("2ND FLOOR EXIT") < 0,
		"B2.8 main phase shows no endgame exit (%s)" % main_text)
	gs.set("phase", str(snap["phase"]))
	gs.set("active_map_id", str(snap["map"]))
	gs.set("run_time_limit", float(snap["run_limit"]))
	gs.set("endgame_time_limit", float(snap["end_limit"]))
	gs.set("endgame_elapsed", float(snap["end_elapsed"]))
	gs.set("mission_objectives", snap["objs"])
	hud.queue_free()
	await _wait(2)


# --- 2. Stash value toast ----------------------------------------------------


func _stash_toast_checks() -> void:
	var gs: Node = _gs()
	_check(gs != null, "B2.9 GameState present for stash checks")
	if gs == null:
		return
	var toast_script: GDScript = load(TOAST_SCRIPT) as GDScript
	_check(toast_script != null, "B2.10 ui_toast.gd loads")
	var got: String = str(toast_script.call("stash_value_changed_text", 225, 1000))
	_check(got == "225 worth of loot added to the stash (now 1,000)",
		"B2.11 StashValueChanged text is exact (%s)" % got)
	_check(str(UIStringsScript.raw("ST_Toasts", "StashValueChanged", "")) == "{StashDelta} worth of loot added to the stash (now {StashTotal})",
		"B2.12 StashValueChanged cites the authored row")
	var stash_snap: Array = (gs.get("carried_loot") as Array).duplicate(true)
	var stash_val: int = int(gs.get("stashed_loot_value"))
	var tracking: bool = bool(gs.get("carried_tracking_active"))
	var stash_script: GDScript = load(STASH_SCRIPT) as GDScript
	stash_script.call("reset_for_test")
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "B2StashHud"
	root.add_child(hud)
	hud.add_to_group("hud")
	await _wait(4)
	var host := Node3D.new()
	root.add_child(host)
	await _wait(1)
	gs.set("carried_tracking_active", true)
	gs.set("stashed_loot_value", 0)
	# NOTE: carried_loot is typed Array[Dictionary]; assigning an untyped
	# Array via set() silently yields an empty array (see suite 108), so the
	# entries below are appended into the live typed array instead.
	var carried_arr: Array = gs.get("carried_loot") as Array
	carried_arr.clear()
	carried_arr.append({"name": "CatStatue", "display_name": "Cat Statue",
		"value": 225, "tier": "major", "slot_cost": 1, "is_quest_item": false})
	hud.call("_on_carried_loot_changed", 1, 12, 225)
	await _wait(2)
	var res: Dictionary = stash_script.call("deposit_all", host, 1) as Dictionary
	_check(bool(res.get("ok", false)) and int(res.get("deposited_value", 0)) == 225,
		"B2.13 deposit_all banks the carried major (%s)" % str(res))
	await _wait(3)
	var toast_ctl: Control = hud.get("_toast") as Control
	_check(toast_ctl != null, "B2.14a HUD owns the authored toast stack")
	var texts: Array = toast_ctl.call("toast_texts") as Array if toast_ctl != null else []
	var valued: String = ""
	var duped: String = ""
	for t_v: Variant in texts:
		var t: String = str(t_v)
		if t.find("worth of loot added to the stash") >= 0:
			valued = t
		if t.find("stashed the Cat Statue") >= 0:
			duped = t
	_check(valued.find("225 worth") >= 0 and valued.find("(now 225)") >= 0 and valued.find("£") < 0,
		"B2.14 deposit drives the KF083 value toast (%s)" % valued)
	_check(duped == "",
		"B2.15 1-frame suppression kills the per-item duplicate (%s)" % duped)
	# Synthetic notify path (suite 108): stash growth + carried shrink with NO
	# deposit_all arm must still raise the authored per-item stash toast.
	var carried_arr2: Array = gs.get("carried_loot") as Array
	carried_arr2.clear()
	carried_arr2.append({"name": "Bowl", "display_name": "Silver Bowl",
		"value": 225, "tier": "major", "slot_cost": 1, "is_quest_item": false})
	gs.call("notify_carried_loot_changed")
	await _wait(2)
	gs.set("stashed_loot_value", int(gs.get("stashed_loot_value")) + 225)
	carried_arr2.clear()
	gs.call("notify_carried_loot_changed")
	await _wait(3)
	var toast_ctl2: Control = hud.get("_toast") as Control
	var texts2: Array = toast_ctl2.call("toast_texts") as Array if toast_ctl2 != null else []
	var per_item: String = ""
	for t2_v: Variant in texts2:
		if str(t2_v).find("stashed the Silver Bowl") >= 0:
			per_item = str(t2_v)
	_check(per_item != "",
		"B2.16 synthetic deposit notify still toasts per-item (suite 108 green)")
	# Batch 1 revert toast is preserved, not duplicated by the new path.
	_check(str(toast_script.call("objective_reverted_text")) == "Quest objective is no longer complete.",
		"B2.17 Batch 1 revert toast untouched")
	gs.set("carried_loot", stash_snap)
	gs.set("stashed_loot_value", stash_val)
	gs.set("carried_tracking_active", tracking)
	stash_script.call("reset_for_test")
	host.queue_free()
	hud.queue_free()
	await _wait(2)


# --- 3. Save XP breakdown ------------------------------------------------------


func _save_breakdown_checks() -> void:
	var ss: Node = _ss()
	var gs: Node = _gs()
	_check(ss != null and gs != null, "B2.18 SaveSystem + GameState present")
	if ss == null or gs == null:
		return
	var data_snap: Dictionary = (ss.get("data") as Dictionary).duplicate(true)
	var xp_snap: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var gs_snap: Dictionary = {
		"free": bool(gs.get("free_play")), "clean": bool(gs.get("cleanout_run")),
		"mid": str(gs.get("active_mission_id")), "diff": int(gs.get("difficulty")),
		"elapsed": float(gs.get("elapsed_sec")),
	}
	ss.set("path_override", "user://tat2_b2_b2test.json")
	var data: Dictionary = ss.get("data") as Dictionary
	data["completed_contracts"] = { "1": { "best_score": 100, "ghost": false } }
	data["xp"] = 1000
	data["last_match"] = {"carried": [
		{ "name": "A", "tier": "major", "value": 100, "is_quest_item": false },
		{ "name": "B", "tier": "minor", "value": 20, "is_quest_item": false },
		{ "name": "C", "tier": "minor", "value": 30, "is_quest_item": false },
		{ "name": "Q", "tier": "major", "value": 500, "is_quest_item": true },
	]}
	ss.set("data", data)
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	gs.set("difficulty", 1)
	gs.set("elapsed_sec", 60.0)
	ss.call("record_contract_complete", 2, 625, true)
	var detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	_check(str(detail.get("reason", "")) == "credited" and int(detail.get("awarded", 0)) > 0,
		"B2.19 credited run records an award (%s)" % str(detail.get("awarded", "")))
	_check(int((detail.get("major_loot", {}) as Dictionary).get("count", -1)) == 1,
		"B2.20 major loot count recorded (quest relic excluded)")
	_check(int((detail.get("minor_loot", {}) as Dictionary).get("count", -1)) == 2,
		"B2.21 minor loot count recorded")
	_check(int((detail.get("major_loot", {}) as Dictionary).get("xp", -1)) == 6,
		"B2.22 major loot XP is the authored weight x count (6 x 1)")
	_check(int((detail.get("minor_loot", {}) as Dictionary).get("xp", -1)) == 4,
		"B2.22b minor loot XP is the authored weight x count (2 x 2)")
	_check(int(detail.get("matchmaking_bonus", -1)) == 0 and int(detail.get("coop_bonus", -1)) == 0,
		"B2.23 solo matchmaking/coop bonuses are zero")
	_check(bool(detail.get("no_contract", true)) == false,
		"B2.24 credited run clears no_contract")
	_check(int(detail.get("xp_after", -1)) - int(detail.get("xp_before", -2)) == int(detail.get("awarded", -999)),
		"B2.25 xp_before/after bracket the award")
	_check(int(detail.get("level_after", 0)) >= int(detail.get("level_before", 0)),
		"B2.26 level_before/after recorded")
	# H-H09 / KF104-KF105 + #383 + review U1: the Steam "Contract Inactive"
	# (No Contract) getaway still earns XP; contracts/time XP are zero without
	# a completion row, while mission XP is credited when objectives_complete
	# is true (free-play objectives are trivially complete on LootTheRoom). This synthetic run is
	# therefore the 80
	# getaway + 10 loot XP (1 major x 6 + 2 minor x 2) = 90, and writes no
	# contract completion row.
	var cc_before_free: Dictionary = (data.get("completed_contracts", {}) as Dictionary).duplicate(true)
	var xp_before_free: int = int(data.get("xp", 0))
	gs.set("free_play", true)
	ss.call("record_contract_complete", 2, 625, true)
	var free_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var free_cc: Dictionary = data.get("completed_contracts", {}) as Dictionary
	_check(int(free_detail.get("awarded", -1)) == 110 and str(free_detail.get("reason", "")) == "credited",
		"B2.27 No Contract getaway credits the loot-inclusive award (KF104-KF105 + #383 + U1: 100 base + 10 loot = 110)")
	_check(int(data.get("xp", 0)) - xp_before_free == 110 and str(free_cc) == str(cc_before_free),
		"B2.27b No Contract banks XP but writes no completion row")
	_check(bool(free_detail.get("no_contract", false)) == true,
		"B2.28 No Contract flags no_contract")
	# A first-class Cleanout still records the authored named zero.
	gs.set("free_play", false)
	gs.set("cleanout_run", true)
	ss.call("record_contract_complete", 2, 625, true)
	var clean_detail: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	_check(int(clean_detail.get("awarded", -1)) == 0 and str(clean_detail.get("reason", "")) == "cleanout" and bool(clean_detail.get("no_contract", false)),
		"B2.28b Cleanout still records awarded=0 reason=cleanout + no_contract")
	gs.set("cleanout_run", false)
	gs.set("free_play", bool(gs_snap["free"]))
	gs.set("cleanout_run", bool(gs_snap["clean"]))
	gs.set("active_mission_id", str(gs_snap["mid"]))
	gs.set("difficulty", int(gs_snap["diff"]))
	gs.set("elapsed_sec", float(gs_snap["elapsed"]))
	ss.set("data", data_snap)
	ss.set("_last_xp_award", xp_snap)
	ss.set("path_override", "")
	DirAccess.remove_absolute("user://tat2_b2_b2test.json")


# --- 4. Escape gate spectate -----------------------------------------------------


func _gate_spectate_checks() -> void:
	var gate_script: GDScript = load(GATE_SCRIPT) as GDScript
	_check(gate_script != null, "B2.29 escape_gate.gd loads")
	if gate_script == null:
		return
	var nm: Node = _nm()
	var coop_snap: bool = bool(nm.get("is_coop")) if nm != null else false
	if nm != null:
		nm.set("is_coop", false)
	var gate: Area3D = gate_script.new() as Area3D
	root.add_child(gate)
	await _wait(2)
	_check(not bool(gate.call("begin_spectate")),
		"B2.30 solo run never spectates")
	_check(not bool(gate.get("spectate_active")),
		"B2.31 solo gate stays inactive")
	if nm != null:
		nm.set("is_coop", true)
	var p1 := Node3D.new()
	var p2 := Node3D.new()
	p1.add_to_group("player")
	p2.add_to_group("player")
	root.add_child(p1)
	root.add_child(p2)
	await _wait(1)
	_check(bool(gate.call("begin_spectate")),
		"B2.32 co-op allies remaining enters spectate")
	_check(int(gate.get("spectate_index")) == 0,
		"B2.33 spectate starts at index 0")
	var n: int = get_nodes_in_group("player").size()
	_check(int(gate.call("cycle_spectate", 1)) == posmod(1, maxi(n, 1)),
		"B2.34 spectate cycles forward over the roster (n=%d)" % n)
	_check(int(gate.call("cycle_spectate", -1)) == 0,
		"B2.35 spectate cycles back")
	gate.call("end_spectate")
	_check(not bool(gate.get("spectate_active")) and int(gate.get("spectate_index")) == -1,
		"B2.36 end_spectate parks the state")
	_check(int(gate.call("cycle_spectate", 1)) == -1,
		"B2.37 cycling while inactive returns -1")
	# W-2 RELABEL: TatDump BPUI_SpectatorFollowedPlayerInfo was EXECUTED --
	# it is only the followed-player display widget; no authored spectate
	# roster/cycle graph shipped. Roster stays STILL_UNVERIFIED.
	var gate_src: String = FileAccess.get_file_as_string(GATE_SCRIPT)
	_check(gate_src.find("STILL_UNVERIFIED") >= 0 and gate_src.find("PORT_DECISION") < 0,
		"B2.38 escape_gate.gd spectate roster labelled STILL_UNVERIFIED (no PORT_DECISION)",
		"escape_gate STILL_UNVERIFIED label missing / PORT_DECISION present")
	p1.queue_free()
	p2.queue_free()
	gate.queue_free()
	if nm != null:
		nm.set("is_coop", coop_snap)
	await _wait(2)


# --- 5. Mission controller flow ----------------------------------------------------


func _mission_flow_checks() -> void:
	var gs: Node = _gs()
	_check(gs != null, "B2.38 GameState present for mission checks")
	if gs == null:
		return
	var snap: Dictionary = {
		"phase": str(gs.get("phase")), "state": str(gs.get("state")),
		"markers": (gs.get("escape_markers") as Array).duplicate(true),
		"extracted": (gs.get("extracted_players") as Array).duplicate(),
		"order": int(gs.get("active_contract_order")),
		"map": str(gs.get("active_map_id")),
		"mid": str(gs.get("active_mission_id")),
		"free": bool(gs.get("free_play")), "clean": bool(gs.get("cleanout_run")),
		"spotted": bool(gs.get("ever_spotted")),
		"quest": bool(gs.get("quest_item_acquired")),
		"run_id": str(gs.get("loot_run_id")),
		"carried": (gs.get("carried_loot") as Array).duplicate(true),
		"tracking": bool(gs.get("carried_tracking_active")),
		"stashed": int(gs.get("stashed_loot_value")),
		"value": int(gs.get("loot_value")),
		"payout": (gs.get("last_payout") as Dictionary).duplicate(true),
	}
	var ss: Node = _ss()
	var data_snap: Dictionary = (ss.get("data") as Dictionary).duplicate(true)
	var xp_snap: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	ss.set("path_override", "user://tat2_b2_b2test.json")
	var mc_script: GDScript = load(MISSION_SCRIPT) as GDScript
	# _start_endgame toast via a spy HUD (no level load).
	var mc: Node = mc_script.new() as Node
	var spy: SpyHud = SpyHud.new()
	mc.set("contract_info", {})
	mc.set("hud", spy)
	gs.set("phase", "main")
	gs.set("escape_markers", [])
	gs.set("state", "playing")
	var ok: bool = bool(mc.call("_start_endgame", "test"))
	_check(ok, "B2.39 _start_endgame succeeds from the main phase")
	var want: String = UIStringsScript.st_text(
		"ST_Toasts",
		"QuestObjectiveComplete",
		"Quest objective is complete! (for now)",
	)
	_check(spy.stacked.has(want) and want == "Quest objective is complete! (for now)",
		"B2.40 endgame toasts the authored objective line")
	_check(not bool(mc.call("_start_endgame", "test")) and spy.stacked.size() == 1,
		"B2.41 endgame start is idempotent (no duplicate toast)")
	mc.free()
	# _finish_run escape banks once and arms no spectate solo.
	gs.set("active_contract_order", 2)
	gs.set("active_map_id", "old_manor")
	gs.set("active_mission_id", "Mission.OldManor.VaultHeist")
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("ever_spotted", false)
	gs.set("state", "playing")
	gs.set("phase", "endgame")
	gs.set("loot_run_id", "b2-test-%d" % Time.get_ticks_usec())
	gs.set("carried_loot", [])
	gs.set("carried_tracking_active", false)
	gs.set("stashed_loot_value", 100)
	gs.set("loot_value", 100)
	gs.set("mission_objectives", [])
	# D2 staging: an endgame escape follows completed objectives, so the
	# empty-objectives legacy path needs the quest flag for victory.
	gs.set("quest_item_acquired", true)
	var mc2: Node = mc_script.new() as Node
	mc2.set("contract_info", {})
	mc2.set("hud", null)
	mc2.set("_payout_applied", false)
	mc2.call("_finish_run", "escape")
	_check(str(gs.get("state")) == "victory",
		"B2.42 escape resolves victory (suite 91 intact)")
	_check(not bool(mc2.call("spectate_active")),
		"B2.43 solo escape arms no spectate")
	mc2.free()
	gs.set("phase", str(snap["phase"]))
	gs.set("state", str(snap["state"]))
	gs.set("escape_markers", snap["markers"])
	gs.set("extracted_players", snap["extracted"])
	gs.set("active_contract_order", int(snap["order"]))
	gs.set("active_map_id", str(snap["map"]))
	gs.set("active_mission_id", str(snap["mid"]))
	gs.set("free_play", bool(snap["free"]))
	gs.set("cleanout_run", bool(snap["clean"]))
	gs.set("ever_spotted", bool(snap["spotted"]))
	gs.set("loot_run_id", str(snap["run_id"]))
	gs.set("carried_loot", snap["carried"])
	gs.set("carried_tracking_active", bool(snap["tracking"]))
	gs.set("stashed_loot_value", int(snap["stashed"]))
	gs.set("loot_value", int(snap["value"]))
	gs.set("last_payout", snap["payout"])
	gs.set("quest_item_acquired", bool(snap["quest"]))
	ss.set("data", data_snap)
	ss.set("_last_xp_award", xp_snap)
	ss.set("path_override", "")
	DirAccess.remove_absolute("user://tat2_b2_b2test.json")


# --- 6. HUD live extraction flow -----------------------------------------------------


func _hud_live_flow_checks() -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	root.add_child(hud)
	await _wait(4)
	_check(hud.call("_live_mission_node") == null,
		"B2.44 headless suite HUD has no live mission (sync path)")
	hud.call("show_result", true, 500, {})
	await _wait(2)
	_check(_postmatch_kids(hud).is_empty(),
		"B2.45 headless escape opens no PostMatchUI synchronously")
	_check(not (hud.get("_loading_lbl") as Label).visible,
		"B2.46 headless escape shows no loading strip")
	_check(int(hud.call("cycle_spectate", 1)) == -1,
		"B2.47 cycling with no live mission returns -1")
	# Live extraction through an explicit mission node.
	var stub := StubMission.new()
	stub.name = "B2StubMission"
	root.add_child(stub)
	stub.add_to_group("mission")
	hud.call("_show_live_extraction", stub)
	# INF-H02: the strip is revealed first; PostMatch must not cover it on the
	# same frame (the old synchronous open made the transition unobservable).
	_check((hud.get("_loading_lbl") as Label).visible,
		"B2.47a LOADING strip is shown before PostMatch")
	_check(_postmatch_kids(hud).is_empty(),
		"B2.47b PostMatchUI does not open on the same frame")
	await _wait(3)
	_check((hud.get("_loading_lbl") as Label).visible,
		"B2.48 live escape shows LOADING")
	var screens: Array[Node] = _postmatch_kids(hud)
	_check(screens.size() == 1,
		"B2.49 live escape opens PostMatchUI (n=%d)" % screens.size())
	if not screens.is_empty():
		_check(int(screens[0].call("current_page")) == 1,
			"B2.50 live PostMatchUI opens on Page 1")
		screens[0].call("close")
	stub._spectate = true
	var live_gate: Area3D = (load(GATE_SCRIPT) as GDScript).new() as Area3D
	root.add_child(live_gate)
	await _wait(2)
	live_gate.set("spectate_active", true)
	live_gate.set("spectate_index", 0)
	hud.call("_show_live_extraction", stub)
	await _wait(3)
	_check((hud.get("_spectate_box") as VBoxContainer).visible,
		"B2.51 spectate strip shows while allies remain")
	_check((hud.get("_spectate_title_lbl") as Label).text.find("View the next player") >= 0,
		"B2.52 spectate controls use the authored rows")
	# #379/KF103: spectate stays live during the live window until confirm;
	# the previous expectation (end_spectate on transition) encoded the
	# 1-frame spectate-death bug.
	_check(bool(live_gate.get("spectate_active")) and int(live_gate.get("spectate_index")) == 0,
		"B2.52a live transition keeps spectate live until confirm (KF103, #379)")
	live_gate.queue_free()
	await _wait(1)
	# Standalone safety: no mission context -> no scene change, no crash.
	stub.remove_from_group("mission")
	stub.queue_free()
	var before_scene: String = str(current_scene.scene_file_path) if current_scene != null else ""
	hud.call("_continue_to_den")
	await _wait(1)
	var after_scene: String = str(current_scene.scene_file_path) if current_scene != null else ""
	_check(before_scene == after_scene,
		"B2.53 standalone _continue_to_den never changes scene")
	for s: Node in _postmatch_kids(hud):
		s.call("close")
		s.queue_free()
	hud.queue_free()
	await _wait(2)


func _postmatch_kids(hud: CanvasLayer) -> Array[Node]:
	var out: Array[Node] = []
	for ch: Node in hud.get_children():
		var s: Script = ch.get_script() as Script
		if s != null and str(s.resource_path).ends_with("post_match_ui.gd"):
			out.append(ch)
	return out


# --- 7. Two-page PostMatchUI -----------------------------------------------------------


func _post_match_page_checks() -> void:
	var gs: Node = _gs()
	var order_snap: int = int(gs.get("active_contract_order"))
	var map_snap: String = str(gs.get("active_map_id"))
	var mid_snap: String = str(gs.get("active_mission_id"))
	var free_snap: bool = bool(gs.get("free_play"))
	var clean_snap: bool = bool(gs.get("cleanout_run"))
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("active_mission_id", "")
	gs.set("active_map_id", "guildhall")
	gs.set("active_contract_order", 2)
	var scr: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	root.add_child(scr)
	await _wait(3)
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 120)
	await _wait(3)
	_check(int(scr.call("current_page")) == 1,
		"B2.54 PostMatchUI opens on Page 1")
	var text: String = _labels_text(scr)
	var success: String = UIStringsScript.raw(
		"ST_Screens",
		"Screen.PostMatch.Success",
		"Mission Success!",
	).to_upper()
	_check(text.find(success) >= 0,
		"B2.55 Page 1 shows the MISSION SUCCESS header (%s)" % success)
	var escaped: String = UIStringsScript.raw(
		"ST_PostMatch",
		"PostMatch.Status.Escaped",
		"Escaped",
	).to_upper()
	_check(text.find(escaped) >= 0,
		"B2.56 Page 1 keeps the authored Escaped status")
	for key: String in ["Screen.PostMatch.CashInHand", "Screen.PostMatch.CashInStash", "Screen.Label.TotalHaul", "Screen.Label.TotalAssets"]:
		_check(text.find(UIStringsScript.raw("ST_Screens", key, "")) >= 0,
			"B2.57 Page 1 shows %s" % key)
	_check(text.find(UIStringsScript.raw("ST_PostMatch", "XP.Breakdown", "XP Breakdown").to_upper()) >= 0,
		"B2.58 Page 1 offers the XP breakdown button")
	var p1: Array = FocusNavScript.focusable_controls(scr)
	_check(p1.size() >= 2,
		"B2.59 Page 1 has >= 2 visible focusables (%d)" % p1.size())
	_check(bool(FocusNavScript.ring_is_complete(scr)),
		"B2.60 Page 1 focus ring is complete")
	# Page 2 via the authored button.
	var xp_btn: Button = scr.find_child("XpBreakdownButton", true, false) as Button
	_check(xp_btn != null and xp_btn.visible,
		"B2.61 XpBreakdownButton exists and is visible on Page 1")
	xp_btn.grab_focus()
	xp_btn.pressed.emit()
	await _wait(2)
	_check(int(scr.call("current_page")) == 2,
		"B2.62 XpBreakdownButton navigates to Page 2")
	var page_owner: Control = scr.get_viewport().gui_get_focus_owner()
	_check(page_owner != null and page_owner.is_visible_in_tree(),
		"B2.62a focus lands on a visible control after the page switch (owner=%s)" % str(page_owner))
	var text2: String = _labels_text(scr)
	_check(text2.to_lower().find(UIStringsScript.raw("ST_PostMatch", "XP.Breakdown", "XP Breakdown").to_lower()) >= 0,
		"B2.63 Page 2 shows the XP BREAKDOWN header")
	for key2: String in ["XP.Breakdown.Extraction.Successful", "XP.Breakdown.Mission.Successful", "XP.Breakdown.Contract.Successful", "XP.Breakdown.Difficulty", "XP.Breakdown.Loot.Major", "XP.Breakdown.Loot.Minor", "XP.Breakdown.Matchmaking", "XP.Breakdown.Coop", "XP.Breakdown.Time"]:
		_check(text2.find(UIStringsScript.raw("ST_PostMatch", key2, "")) >= 0,
			"B2.64 Page 2 shows %s" % key2)
	_check(text2.find("+120") >= 0,
		"B2.65 Page 2 keeps the measured +120 gain")
	var p2: Array = FocusNavScript.focusable_controls(scr)
	_check(p2.size() >= 2,
		"B2.66 Page 2 has >= 2 visible focusables (%d)" % p2.size())
	_check(bool(FocusNavScript.ring_is_complete(scr)),
		"B2.67 Page 2 focus ring is complete")
	var back_btn: Button = scr.find_child("SummaryBackButton", true, false) as Button
	_check(back_btn != null and back_btn.visible,
		"B2.68 SummaryBackButton is visible on Page 2")
	back_btn.pressed.emit()
	await _wait(2)
	_check(int(scr.call("current_page")) == 1,
		"B2.69 SummaryBackButton returns to Page 1")
	# INF-H03: a cross-level award must start the bar from the pre-tween base,
	# not from xp_total_for_level(lvl_after) (which clamped the fill to 0).
	var ss_bar: Node = _ss()
	var bar_data: Dictionary = ss_bar.get("data") as Dictionary
	var bar_award: Dictionary = ss_bar.call("last_xp_award_detail") as Dictionary
	var xp_snap_bar: int = int(bar_data.get("xp", 0))
	bar_data["xp"] = 450
	ss_bar.set("_last_xp_award", {"awarded": 100, "xp_before": 450, "xp_after": 550,
		"level_before": 1, "level_after": 2})
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 100)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var xp_bar: Control = scr.get("_xp_bar") as Control
	var bar_ratio: float = float(xp_bar.get("ratio")) if xp_bar != null else -1.0
	_check(bar_ratio > 0.05,
		"B2.69a level-up bar starts from the pre-tween base (ratio=%.3f)" % bar_ratio)
	var bar_tally: Label = scr.get("_xp_tally_lbl") as Label
	_check(bar_tally != null and not bar_tally.text.begins_with("0/"),
		"B2.69b level-up tally is not clamped to 0 mid-tween (%s)" % (bar_tally.text if bar_tally != null else "null"))
	bar_data["xp"] = xp_snap_bar
	ss_bar.set("_last_xp_award", bar_award)
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 120)
	await _wait(2)
	# Single-click Continue closes + emits exactly once.
	var emitted: Array = [0]
	scr.connect("continue_requested", func() -> void: emitted[0] += 1)
	var cont: Button = scr.find_child("ContinueButton", true, false) as Button
	_check(cont != null, "B2.70 ContinueButton exists")
	cont.pressed.emit()
	await _wait(2)
	_check(not bool(scr.call("is_open")) and int(emitted[0]) == 1,
		"B2.71 single-click Continue closes + emits once (emits=%d)" % int(emitted[0]))
	# ui_cancel closes.
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 120)
	await _wait(2)
	var cancel := InputEventAction.new()
	cancel.action = "ui_cancel"
	cancel.pressed = true
	scr.call("_unhandled_input", cancel)
	await _wait(2)
	_check(not bool(scr.call("is_open")),
		"B2.72 ui_cancel closes the screen")
	# Mission + ContractInactive rows (KF104).
	gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	scr.call("open_result", true, 1200, {}, 60)
	await _wait(2)
	_check(_labels_text(scr).find("Warburg Effigy") >= 0,
		"B2.73 Page 1 shows the authored mission row")
	gs.set("free_play", true)
	scr.call("open_result", true, 1200, {}, 0)
	await _wait(2)
	_check(_labels_text(scr).find(UIStringsScript.raw("ST_Screens", "Screen.MissionLobby.ContractInactive", "Contract Inactive")) >= 0,
		"B2.74 no-contract runs show Contract Inactive")
	gs.set("active_contract_order", order_snap)
	gs.set("active_map_id", map_snap)
	gs.set("active_mission_id", mid_snap)
	gs.set("free_play", free_snap)
	gs.set("cleanout_run", clean_snap)
	scr.queue_free()
	await _wait(2)


class SpyHud extends CanvasLayer:
	var toasts: Array[String] = []
	var stacked: Array[String] = []
	func show_toast(text: String) -> void:
		toasts.append(text)
	func show_stacked_toast(text: String, _eye: bool = false) -> void:
		stacked.append(text)


class StubMission extends Node:
	var _spectate: bool = false
	func spectate_active() -> bool:
		return _spectate
	func cycle_spectate(dir: int) -> int:
		return 1 if dir >= 0 else 0
