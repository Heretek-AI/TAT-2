extends SceneTree
## Wave2 Lane C regression (audit-20261207 DEFECTS.md D2/D11/D16):
##
## D2 — escape without the objectives labels victory. Shipped axes are
## separate (GOALS.md G6): getaway/XP extraction axis vs mission-success
## axis. Escaping Effigy-less must resolve as escaped-but-unsuccessful
## (state != "victory", no MISSION SUCCESS header, payout reward stays 0),
## while a completed escape still resolves "victory". `_on_extracted`
## routes through the same `_finish_run`, so it is guarded too.
##
## D11 — shipped KO presentation is per-death compass POI skull markers
## (`BP_KOIndicator`, GOALS.md G6: "per-KO compass skull POI markers at the
## death site with distance labels ... stacking across deaths (not a death
## counter; port `☠ xN` is invented)"). GameState stores each death
## position and the HUD paints one labelled skull POI per death on the
## compass; the `☠ xN` counter label is retired.
##
## D16 — authored `DifficultyToLootMultiplier` (Easy 1 / Normal 2 / Hard 3,
## DefaultGame.ini via generated project_settings.json
## tat_tuning[/Script/TAT.TATLootSettings]) had no runtime consumer:
## `LootInventory.carry` banks the raw face value (loot_inventory.gd:294)
## and level spawning applies no difficulty scaling, so the multiplier was
## absent everywhere and is now applied in `build_payout`. The contract
## reward is a flat bonus, not loot value, and is not multiplied.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_wave2_lane_c.gd

const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const POST_MATCH_SCRIPT := "res://src/ui/post_match_ui.gd"
const LOOT_INVENTORY_SCRIPT := "res://src/interact/loot_inventory.gd"
const PROGRESSION_SCRIPT := "res://src/core/progression.gd"

var fails: int = 0
var checks: int = 0
var _gs: Node = null
var _ss: Node = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _stage_run(run_id: String, objectives_complete: bool) -> void:
	_gs.set("state", "playing")
	_gs.set("phase", "endgame")
	_gs.set("difficulty", 1)
	_gs.set("free_play", false)
	_gs.set("cleanout_run", false)
	_gs.set("active_contract_order", 2)
	_gs.set("active_map_id", "guildhall")
	_gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	_gs.set("loot_run_id", run_id)
	_gs.set("loot_goal", 0)
	_gs.set("loot_needed", 0)
	_gs.set("carried_loot", [])
	_gs.set("carried_tracking_active", false)
	_gs.set("stashed_loot_value", 100)
	_gs.set("loot_value", 500)
	_gs.set("ever_spotted", true)
	_gs.set("ever_chased", true)
	if objectives_complete:
		_gs.set("mission_objectives", [
			{
				"id": "vault_main",
				"label": "Steal the Warburg Effigy",
				"current": 1,
				"target": 1,
				"done": true,
			},
		])
		_gs.set("quest_item_acquired", true)
	else:
		_gs.set("mission_objectives", [
			{
				"id": "vault_main",
				"label": "Steal the Warburg Effigy",
				"current": 0,
				"target": 1,
				"done": false,
			},
		])
		_gs.set("quest_item_acquired", false)


func _new_mission() -> Node:
	var mc_script: GDScript = load(MISSION_SCRIPT) as GDScript
	var mc: Node = mc_script.new() as Node
	mc.set("contract_info", {})
	mc.set("hud", null)
	mc.set("_payout_applied", false)
	return mc


func _labels_text(root_node: Node) -> String:
	var out: PackedStringArray = []
	for l: Node in root_node.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return "\n".join(out)


func _run() -> void:
	await process_frame
	var root: Window = get_root()
	_gs = root.get_node_or_null("GameState")
	_ss = root.get_node_or_null("SaveSystem")
	if _gs == null or _ss == null:
		_check(false, "autoloads present", "GameState/SaveSystem autoload missing")
		_finish()
		return
	# Snapshot everything mutated below; restore before exit.
	var sv_data: Dictionary = (_ss.get("data") as Dictionary).duplicate(true)
	var sv_award: Dictionary = (_ss.call("last_xp_award_detail") as Dictionary).duplicate(true)
	var sv_path: String = str(_ss.get("path_override"))
	var sv_state: String = str(_gs.get("state"))
	var sv_phase: String = str(_gs.get("phase"))
	var sv_knockouts: int = int(_gs.get("knockout_count"))
	_ss.set("path_override", "user://tat2_wave2_lane_c.json")

	# --- D2: Effigy-less escape is escaped-unsuccessful, not victory --------
	var stamp: int = Time.get_ticks_usec()
	_stage_run("w2c-d2-%d" % stamp, false)
	var mc: Node = _new_mission()
	mc.call("_finish_run", "escape")
	_check(str(_gs.get("state")) == "escaped",
		"D2.1 Effigy-less escape resolves escaped (not victory)",
		"D2.1 state=%s (want escaped)" % str(_gs.get("state")))
	var payout: Dictionary = _ss.call("get_last_match") as Dictionary
	_check(int(payout.get("reward", -1)) == 0,
		"D2.2 Effigy-less escape pays no contract reward (preserved)",
		"D2.2 reward=%s (want 0)" % str(payout.get("reward", null)))
	_check(bool(payout.get("objectives_complete", true)) == false,
		"D2.3 banked payout records objectives_complete=false",
		"D2.3 payout=%s" % str(payout))
	var info: Dictionary = mc.get("contract_info") as Dictionary
	_check(bool(info.get("escaped", false)) and not bool(info.get("mission_success", true))
			and bool(info.get("objectives_complete", true)) == false,
		"D2.4 contract_info splits escaped vs mission_success",
		"D2.4 info escaped=%s mission_success=%s objectives_complete=%s" % [
			str(info.get("escaped", null)), str(info.get("mission_success", null)),
			str(info.get("objectives_complete", null))])
	mc.free()

	# D2 PostMatch presentation for that same escaped-unsuccessful run.
	var pm_script: GDScript = load(POST_MATCH_SCRIPT) as GDScript
	var pm: CanvasLayer = pm_script.new() as CanvasLayer
	root.add_child(pm)
	await process_frame
	await process_frame
	var pm_info: Dictionary = info.duplicate(true)
	pm_info["map_id"] = "guildhall"
	pm_info["mission_id"] = "Mission.Guildhall.VaultHeist"
	pm_info["contract_order"] = 2
	pm.call("open_result", true, int(payout.get("score", 0)), pm_info, -1)
	await process_frame
	var success_lbl: Label = pm.find_child("PostMatchSuccess", true, false) as Label
	_check(success_lbl != null and not success_lbl.visible,
		"D2.5 PostMatch shows no MISSION SUCCESS header when mission unsuccessful",
		"D2.5 header visible=%s text=%s" % [str(success_lbl.visible) if success_lbl != null else "null",
			success_lbl.text if success_lbl != null else "null"])
	var page1: String = _labels_text(pm)
	_check(page1.find("You did not leave with the Warburg Effigy!") >= 0,
		"D2.6 Page 1 shows the authored mission-failure row",
		"D2.6 Page1 missing failure row:\n%s" % page1)
	pm.call("set_page", 2)
	await process_frame
	var page2: String = _labels_text(pm)
	_check(page2.find("Mission Unsuccessful") >= 0 and page2.find("Getaway Successful") >= 0
			and page2.find("Mission Successful") < 0,
		"D2.7 XP rows split axes: Getaway Successful + Mission Unsuccessful",
		"D2.7 Page2 axes wrong:\n%s" % page2)
	pm.call("close")
	pm.queue_free()
	await process_frame

	# D2 guard: the _on_extracted wrapper path must split the same way.
	_stage_run("w2c-d2wrap-%d" % stamp, false)
	var mc_wrap: Node = _new_mission()
	mc_wrap.call("_on_extracted")
	_check(str(_gs.get("state")) == "escaped",
		"D2.8 _on_extracted wrapper also resolves escaped-unsuccessful",
		"D2.8 state=%s (want escaped)" % str(_gs.get("state")))
	mc_wrap.free()

	# D2 control: a completed escape still resolves victory with reward.
	_stage_run("w2c-d2win-%d" % stamp, true)
	var mc_win: Node = _new_mission()
	mc_win.call("_finish_run", "escape")
	_check(str(_gs.get("state")) == "victory",
		"D2.9 completed escape still resolves victory",
		"D2.9 state=%s (want victory)" % str(_gs.get("state")))
	var win_payout: Dictionary = _ss.call("get_last_match") as Dictionary
	_check(int(win_payout.get("reward", -1)) > 0 and bool(win_payout.get("objectives_complete", false)),
		"D2.10 completed escape pays the contract reward",
		"D2.10 reward=%s objectives_complete=%s" % [str(win_payout.get("reward", null)),
			str(win_payout.get("objectives_complete", null))])
	mc_win.free()

	# --- D11: per-KO death positions + compass skull POIs --------------------
	_gs.set("knockout_count", 0)
	if _gs.get("knockout_positions") is Array:
		(_gs.get("knockout_positions") as Array).clear()
	_gs.call("record_knockout", Vector3(3, 0, -4))
	_gs.call("record_knockout", Vector3(-4, 0, -3))
	var positions_v: Variant = _gs.get("knockout_positions")
	_check(positions_v is Array and (positions_v as Array).size() == 2
			and int(_gs.get("knockout_count")) == 2,
		"D11.1 record_knockout stores each death position (count=2)",
		"D11.1 positions=%s count=%s" % [str(positions_v), str(_gs.get("knockout_count"))])
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	var hud: CanvasLayer = hud_script.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame
	var player := Node3D.new()
	root.add_child(player)
	await process_frame
	hud.call("_update_compass_pois", player)
	await process_frame
	var poi_ok: bool = hud.has_method("knockout_poi_texts")
	var poi_texts: PackedStringArray = PackedStringArray()
	if poi_ok:
		poi_texts = hud.call("knockout_poi_texts") as PackedStringArray
	_check(poi_ok and poi_texts.size() == 2,
		"D11.2 HUD compass paints one skull POI per death",
		"D11.2 poi_texts=%s" % str(poi_texts))
	var labelled: bool = poi_texts.size() == 2
	for t: String in poi_texts:
		if t.find("☠") < 0 or t.find("5m") < 0:
			labelled = false
	_check(labelled,
		"D11.3 each KO POI carries the skull glyph + distance (☠ 5m)",
		"D11.3 poi_texts=%s" % str(poi_texts))
	_check(hud.has_method("knockout_skull_text") and str(hud.call("knockout_skull_text")) == "",
		"D11.4 the ☠ xN counter is retired (no counter text)",
		"D11.4 skull_text=%s" % str(hud.call("knockout_skull_text")))
	player.queue_free()
	hud.queue_free()
	await process_frame

	# --- D16: difficulty loot multiplier in payout ---------------------------
	var prog_script: GDScript = load(PROGRESSION_SCRIPT) as GDScript
	var mult_ok: bool = prog_script != null and prog_script.has_method("difficulty_loot_multiplier")
	_check(mult_ok and is_equal_approx(float(prog_script.call("difficulty_loot_multiplier", 1)), 1.0)
			and is_equal_approx(float(prog_script.call("difficulty_loot_multiplier", 2)), 2.0)
			and is_equal_approx(float(prog_script.call("difficulty_loot_multiplier", 3)), 3.0),
		"D16.1 authored DifficultyToLootMultiplier reads 1/2/3",
		"D16.1 difficulty_loot_multiplier missing or wrong")
	var inv_script: GDScript = load(LOOT_INVENTORY_SCRIPT) as GDScript
	_stage_run("w2c-d16-%d" % stamp, false)
	_gs.set("loot_value", 500)
	_gs.set("stashed_loot_value", 0)
	_gs.set("carried_loot", [])
	_gs.set("carried_tracking_active", false)
	var expected_kept: Array[int] = [500, 1000, 1500]
	for diff: int in [1, 2, 3]:
		_gs.set("difficulty", diff)
		var pay: Dictionary = inv_script.call("build_payout", "escape",
			{ "objectives_complete": false, "match_id": "w2c-d16-%d-%d" % [stamp, diff] })
		_check(int(pay.get("kept", -1)) == expected_kept[diff - 1]
				and int(pay.get("original", -1)) == expected_kept[diff - 1]
				and int(pay.get("money_taken", -1)) == expected_kept[diff - 1],
			"D16.2 difficulty %d payout scales loot value x%d (kept=%d)" % [
				diff,
				diff,
				expected_kept[diff - 1],
			],
			"D16.2 diff=%d kept=%s original=%s money_taken=%s (want %d)" % [diff,
				str(pay.get("kept", null)), str(pay.get("original", null)),
				str(pay.get("money_taken", null)), expected_kept[diff - 1]])
	# The flat contract reward is not loot value: it must not scale.
	_gs.set("difficulty", 3)
	var reward_pay: Dictionary = inv_script.call("build_payout", "escape",
		{ "objectives_complete": true, "match_id": "w2c-d16reward-%d" % stamp })
	_check(int(reward_pay.get("reward", -1)) == 1000,
		"D16.3 contract reward stays flat at Master Thief (not loot-multiplied)",
		"D16.3 reward=%s (want 1000)" % str(reward_pay.get("reward", null)))
	# Stashed value is loot value too and scales with it.
	_gs.set("stashed_loot_value", 100)
	_gs.set("difficulty", 2)
	var stash_pay: Dictionary = inv_script.call("build_payout", "escape",
		{ "objectives_complete": false, "match_id": "w2c-d16stash-%d" % stamp })
	_check(int(stash_pay.get("stashed", -1)) == 200,
		"D16.4 stashed loot value scales x2 at Thief",
		"D16.4 stashed=%s (want 200)" % str(stash_pay.get("stashed", null)))

	# --- restore --------------------------------------------------------------
	_ss.set("data", sv_data)
	_ss.set("_last_xp_award", sv_award)
	_ss.set("path_override", sv_path)
	_gs.set("state", sv_state)
	_gs.set("phase", sv_phase)
	_gs.set("knockout_count", sv_knockouts)
	DirAccess.remove_absolute("user://tat2_wave2_lane_c.json")
	_finish()


func _finish() -> void:
	print("WAVE2_LANE_C_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
