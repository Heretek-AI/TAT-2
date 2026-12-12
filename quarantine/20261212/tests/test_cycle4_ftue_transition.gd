extends SceneTree
## Cycle 4 B1 FTUE transition (audit2_save_load top finding): a successful
## FTUE-map run must flip SaveSystem ftue_state 0 -> Complete(2) through the
## REAL production finish path (mission_controller._finish_run), mirroring
## DA_Tutorial_ThievesDen action 31 (TATTutorialAction_SetSavedFtueState
## NewState=Complete, extracted/json/Gameplay/Tutorial/
## DA_Tutorial_ThievesDen.json). Before the fix the state stayed 0 forever:
## set_ftue_state (save_system.gd:1767) had zero production callers, and
## main_menu._apply_play_button_visibility with shipped flags False/False
## (project_settings.json:607-608) keeps PLAY collapsed at state 0 -- a
## fresh profile could never reach normal play. A capture (failed/abandoned
## tutorial) must NOT set Complete.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle4_ftue_transition.gd

const MC_SCRIPT := "res://src/missions/mission_controller.gd"
const MENU_SCRIPT := "res://src/ui/main_menu.gd"
const ProgressionScript := preload("res://src/core/progression.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [c4ftue] ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: [c4ftue] ", fail_msg)


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame


## Stage the live GameState exactly as main_menu._start_tutorial_mission +
## GameState.reset_run leave it for the FTUE deploy, then drive the real
## finisher. The in-tree MC autostarts a run (its _process re-stages
## mission_objectives every frame), so objectives_done is applied
## synchronously via the production mark_objective_done() completer right
## before _finish_run -- no await in between, so nothing can re-stage.
func _stage_ftue_run(gs: Node, run_id: String, objectives_done: bool) -> void:
	gs.set("state", "playing")
	gs.set("active_contract_order", 0)
	gs.set("active_map_id", "ftue")
	gs.set("active_mission_id", "Mission.Tutorial.Single")
	gs.set("difficulty", 1)
	gs.set("stashed_loot_value", 0)
	gs.set("loot_value", 0)
	gs.set("loot_goal", 0)
	gs.set("mission_objectives", [])
	gs.set("quest_item_acquired", true)
	gs.set("carried_tracking_active", false)
	gs.set("carried_loot", [])
	gs.set("loot_run_id", run_id)
	gs.set("claimed_payout_match_id", "")
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("ever_spotted", false)


func _run() -> void:
	var ss: Node = get_root().get_node_or_null("SaveSystem")
	var gs: Node = get_root().get_node_or_null("GameState")
	_check(ss != null and gs != null, "SaveSystem/GameState autoloads present", "autoload missing")
	if ss == null or gs == null:
		print("CYCLE4_FTUE_TRANSITION FAIL fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	var save_backup: Dictionary = (ss.get("data") as Dictionary).duplicate(true)
	var gs_snap := {
		"state": str(gs.get("state")),
		"active_contract_order": int(gs.get("active_contract_order")),
		"active_map_id": str(gs.get("active_map_id")),
		"active_mission_id": str(gs.get("active_mission_id")),
		"difficulty": int(gs.get("difficulty")),
		"stashed_loot_value": int(gs.get("stashed_loot_value")),
		"loot_value": int(gs.get("loot_value")),
		"loot_goal": int(gs.get("loot_goal")),
		"quest_item_acquired": bool(gs.get("quest_item_acquired")),
		"carried_tracking_active": bool(gs.get("carried_tracking_active")),
		"loot_run_id": str(gs.get("loot_run_id")),
		"claimed_payout_match_id": str(gs.get("claimed_payout_match_id")),
		"free_play": bool(gs.get("free_play")),
		"cleanout_run": bool(gs.get("cleanout_run")),
		"ever_spotted": bool(gs.get("ever_spotted")),
	}
	var data: Dictionary = ss.get("data") as Dictionary
	var mc: Node = (load(MC_SCRIPT) as GDScript).new()
	mc.name = "C4FtueMC"
	get_root().add_child(mc)
	await _wait(3)

	# --- Leg 1 (RED before fix): successful FTUE completion -> Complete=2.
	data["ftue_state"] = 0
	_stage_ftue_run(gs, "c4ftue-success-run", true)
	# Synchronous completion via the production completer (no await between
	# staging and _finish_run, so the MC autostart cannot re-stage rows).
	var objs_now: Array = gs.get("mission_objectives") as Array
	for entry_v: Variant in objs_now:
		var entry: Dictionary = entry_v as Dictionary
		gs.call("mark_objective_done", str(entry.get("id", "")))
	_check(
		bool(gs.call("are_all_objectives_complete")),
		"C4-FTUE staged FTUE run reports all objectives complete",
		(
			"C4-FTUE objectives incomplete pre-finish (objs=%s quest=%s)"
			% [str(gs.get("mission_objectives")), str(gs.get("quest_item_acquired"))]
		)
	)
	mc.set("_payout_applied", false)
	mc.call("_finish_run", "escape")
	_check(
		int(ss.call("get_ftue_state")) == 2,
		"C4-FTUE successful FTUE escape sets ftue_state Complete=2",
		(
			"C4-FTUE ftue_state=%s after successful FTUE escape (want 2)"
			% str(ss.call("get_ftue_state"))
		)
	)
	_check(
		str(gs.get("state")) == "victory",
		"C4-FTUE successful FTUE escape resolves victory",
		"C4-FTUE escape state=%s (want victory)" % str(gs.get("state"))
	)

	# --- Leg 2: the persisted state opens PLAY under shipped flags.
	var prog: RefCounted = ProgressionScript.new()
	var flag_tut_after: bool = (
		bool(prog.call("show_tutorial_map_after_complete"))
		if prog.has_method("show_tutorial_map_after_complete")
		else false
	)
	var flag_normal_unstarted: bool = (
		bool(prog.call("show_normal_play_if_tutorial_unstarted"))
		if prog.has_method("show_normal_play_if_tutorial_unstarted")
		else false
	)
	var menu_script: GDScript = load(MENU_SCRIPT) as GDScript
	if menu_script != null:
		menu_script.set("skip_stage_for_test", true)
	var menu: Control = (load(MENU_SCRIPT) as GDScript).new() as Control
	get_root().add_child(menu)
	await _wait(5)
	var menu_v: Node = menu.get("_menu_v") as Node
	var play_btn: Button = null
	if menu_v != null:
		for c: Node in menu_v.get_children():
			var b: Button = c as Button
			if b != null and b.text == "PLAY":
				play_btn = b
	if menu.has_method("_update_play_button_visibility"):
		menu.call("_update_play_button_visibility")
	_check(
		play_btn != null and play_btn.visible and int(ss.call("get_ftue_state")) == 2,
		(
			"C4-FTUE state=2 shows PLAY under shipped flags (%s/%s)"
			% [flag_tut_after, flag_normal_unstarted]
		),
		(
			"C4-FTUE PLAY visible=%s ftue_state=%s (want true/2)"
			% [
				str(play_btn.visible) if play_btn != null else "<null>",
				str(ss.call("get_ftue_state")),
			]
		)
	)
	menu.queue_free()
	await _wait(2)

	# --- Leg 3: failed (capture) tutorial must NOT set Complete.
	data["ftue_state"] = 0
	_stage_ftue_run(gs, "c4ftue-capture-run", false)
	mc.set("_payout_applied", false)
	mc.call("_finish_run", "capture")
	_check(
		int(ss.call("get_ftue_state")) == 0 and str(gs.get("state")) == "failed",
		"C4-FTUE captured tutorial stays Unstarted=0 (failed)",
		(
			"C4-FTUE capture set ftue_state=%s state=%s (want 0/failed)"
			% [str(ss.call("get_ftue_state")), str(gs.get("state"))]
		)
	)

	# --- Leg 4: escape with objectives incomplete must NOT set Complete.
	data["ftue_state"] = 0
	_stage_ftue_run(gs, "c4ftue-incomplete-run", false)
	# Synchronous incomplete staging: quest flag off and every staged row
	# back to not-done, immediately before the finisher (no await between).
	gs.set("quest_item_acquired", false)
	var objs_now4: Array = gs.get("mission_objectives") as Array
	for i4: int in range(objs_now4.size()):
		var entry4: Dictionary = (objs_now4[i4] as Dictionary).duplicate(true)
		entry4["done"] = false
		entry4["current"] = 0
		objs_now4[i4] = entry4
	gs.set("mission_objectives", objs_now4)
	_check(
		not bool(gs.call("are_all_objectives_complete")),
		"C4-FTUE staged incomplete run reports objectives incomplete",
		(
			"C4-FTUE incomplete staging lost (objs=%s quest=%s)"
			% [str(gs.get("mission_objectives")), str(gs.get("quest_item_acquired"))]
		)
	)
	mc.set("_payout_applied", false)
	mc.call("_finish_run", "escape")
	_check(
		int(ss.call("get_ftue_state")) == 0 and str(gs.get("state")) == "escaped",
		"C4-FTUE incomplete escape stays Unstarted=0 (escaped)",
		(
			"C4-FTUE incomplete set ftue_state=%s state=%s (want 0/escaped)"
			% [str(ss.call("get_ftue_state")), str(gs.get("state"))]
		)
	)

	# --- Leg 5: non-FTUE successful run must NOT set Complete.
	data["ftue_state"] = 0
	_stage_ftue_run(gs, "c4ftue-guildhall-run", true)
	gs.set("active_map_id", "guildhall")
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	gs.set("active_contract_order", 2)
	var objs_now5: Array = gs.get("mission_objectives") as Array
	for entry_v5: Variant in objs_now5:
		var entry5: Dictionary = entry_v5 as Dictionary
		gs.call("mark_objective_done", str(entry5.get("id", "")))
	mc.set("_payout_applied", false)
	mc.call("_finish_run", "escape")
	_check(
		int(ss.call("get_ftue_state")) == 0,
		"C4-FTUE non-tutorial victory leaves ftue_state Unstarted=0",
		"C4-FTUE non-tutorial set ftue_state=%s (want 0)" % str(ss.call("get_ftue_state"))
	)

	# Restore the live save + GameState (bank_payout writes are real).
	ss.set("data", save_backup)
	ss.call("write_save")
	for k: String in gs_snap.keys():
		gs.set(k, gs_snap[k])
	gs.set("mission_objectives", [])
	mc.queue_free()

	print(
		(
			"CYCLE4_FTUE_TRANSITION %s fails=%d checks=%d"
			% ["PASS" if fails == 0 else "FAIL", fails, checks]
		)
	)
	quit(1 if fails > 0 else 0)
