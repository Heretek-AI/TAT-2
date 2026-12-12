extends SceneTree
## H3-2 precedence pin (Sprint Wave-3 serial lane).
##
## Endgame window precedence, all live-read:
##   1. KF13 briefing override (LootTheRoom 1200 s) — always wins;
##   2. authored per-difficulty ladder [1200, 600, 300] when a difficulty
##      index is published (index order only; mapping unproven upstream);
##   3. mission plan QG EndgameDuration (VaultHeist 300 s);
##   4. PORT_DECISION 480 s fallback when nothing resolves (both
##      mission_controller.ENDGAME_FALLBACK_SEC and the game_state
##      begin_endgame backstop; values must not drift apart).
## Behaviour is unchanged by Wave-3; this pins the order + the tag.
##
## Run: tools/godot --headless --path game --script res://tests/test_endgame_precedence.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(gd != null and gs != null, "GameData + GameState autoloads present", "autoload missing")
	if gd == null or gs == null:
		quit(1)
		return

	# 1. KF13 override beats ladder at every difficulty index.
	for idx: int in [0, 1, 2]:
		var secs: float = float(gd.call("get_mission_endgame_seconds", "Mission.Guildhall.LootTheRoom", idx))
		var src: String = str(gd.call("get_mission_endgame_source", "Mission.Guildhall.LootTheRoom", idx))
		_check(is_equal_approx(secs, 1200.0) and src == "KF13",
			"KF13 override wins at idx=%d (1200/KF13)" % idx,
			"LootTheRoom idx=%d secs=%.0f src=%s want 1200/KF13" % [idx, secs, src])

	# 2. Ladder beats QG when an index is published.
	var ladder: Array = [1200.0, 600.0, 300.0]
	for idx2: int in [0, 1, 2]:
		var secs2: float = float(gd.call("get_mission_endgame_seconds", "Mission.Guildhall.VaultHeist", idx2))
		var src2: String = str(gd.call("get_mission_endgame_source", "Mission.Guildhall.VaultHeist", idx2))
		_check(is_equal_approx(secs2, ladder[idx2]) and src2 == "project_settings",
			"ladder wins over QG at idx=%d (%.0f/project_settings)" % [idx2, ladder[idx2]],
			"VaultHeist idx=%d secs=%.0f src=%s want %.0f/project_settings" % [
				idx2,
				secs2,
				src2,
				ladder[idx2],
			])

	# 3. No published index -> authored QG EndgameDuration (300 s VaultHeist).
	gd.call("clear_difficulty_index")
	var qg_secs: float = float(gd.call("get_mission_endgame_seconds", "Mission.Guildhall.VaultHeist"))
	var qg_src: String = str(gd.call("get_mission_endgame_source", "Mission.Guildhall.VaultHeist"))
	_check(is_equal_approx(qg_secs, 300.0) and qg_src == "quest_graph",
		"QG EndgameDuration when no index published (300/quest_graph)",
		"VaultHeist no-idx secs=%.0f src=%s want 300/quest_graph" % [qg_secs, qg_src])

	# 4. Nothing resolves -> DATA census 480 s backstop in begin_endgame
	# (Cycle-4 W-1: the 480.0 value is the authored QG EndgameDuration mode,
	# 7 of 8 shipped quest graphs; game_state.gd:660/:674).
	var prev_phase: String = str(gs.get("phase"))
	var prev_limit: float = float(gs.get("endgame_time_limit"))
	gs.set("phase", "main") # PHASE_MAIN (game_state.gd const)
	gs.set("endgame_time_limit", 0.0)
	var began: bool = bool(gs.call("begin_endgame"))
	var fb_limit: float = float(gs.get("endgame_time_limit"))
	_check(began and is_equal_approx(fb_limit, 480.0),
		"sourceless begin_endgame applies DATA census 480 s fallback (got %.0f)" % fb_limit,
		"begin_endgame=%s limit=%.0f want true/480" % [str(began), fb_limit])
	gs.set("phase", prev_phase)
	gs.set("endgame_time_limit", prev_limit)

	# Tags + no-drift source pin.
	var gs_src: String = FileAccess.get_file_as_string("res://src/core/game_state.gd")
	var mc_src: String = FileAccess.get_file_as_string("res://src/missions/mission_controller.gd")
	_check(gs_src.find("DATA (Cycle-4 W-1 census") >= 0, "game_state 480 s fallback tagged DATA (Cycle-4 W-1 census)",
		"game_state DATA (Cycle-4 W-1 census) tag missing")
	_check(mc_src.find("STILL_UNVERIFIED RE gap (H3-2") >= 0 and mc_src.find("ENDGAME_FALLBACK_SEC: float = 480.0") >= 0,
		"mission_controller fallback tagged STILL_UNVERIFIED RE gap at 480.0",
		"mission_controller RE-gap/480 pin missing")

	# #444, decided from shipped footage 2026-12-08: the reference full-mission
	# capture (Vault Heist) shows `2ND FLOOR EXIT 19:57` on the Warburg Effigy
	# grab (BREAKDOWN.md:206-208, KF098) = a 1200 s window at the default
	# difficulty, which is the LADDER value, not the 300 s QG row. So the ladder
	# staying player-facing is authored-evidence-backed, and the QG value is
	# authored-plan data only. This pins the cite alongside the order.
	var mc_444: String = FileAccess.get_file_as_string("res://src/missions/mission_controller.gd")
	_check(mc_444.find("2ND FLOOR EXIT 19:57") >= 0 and mc_444.find("KF098") >= 0,
		"#444: player-facing window cites shipped footage (KF098, 1200 s)",
		"#444: shipped-footage cite missing from mission_controller")

	print("ENDGAME_PRECEDENCE_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
