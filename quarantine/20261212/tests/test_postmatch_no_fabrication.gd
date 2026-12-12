extends SceneTree
## PAYOUT CLUSTER Cycle 2 Phase C (C2-02-01/02, UIH-05/06 INVENTED):
## PostMatchUI must fail closed with no banked record. UE contract
## FMatchPersistentData (TAT.hpp:85-110) carries three distinct money fields
## plus banked XPGained/ftue state; there is no pending payout to invent from.
##
##   * get_last_match() blank match_id + _score > 0  -> _payout() == {}
##     (no fabricated {kept/original/money_taken=_score} dict), and no haul
##     amount row paints a fabricated £ figure.
##   * FTUE remainder inference removed: with a credited detail carrying
##     ftue_xp == 0, a winning open_result whose measured _xp_awarded exceeds
##     the hand-mirrored _expected_xp() must NOT render a Finished Tutorial
##     row; with ftue_xp > 0 it MUST render exactly that banked amount.
##
## Run (never beside another Godot):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_postmatch_no_fabrication.gd

const POST_MATCH_SCRIPT := "res://src/ui/post_match_ui.gd"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ProgressionScript := preload("res://src/core/progression.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [nofab] ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: [nofab] ", fail_msg)


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _labels_text(node: Node) -> String:
	var out: PackedStringArray = []
	for l: Node in node.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	for b: Node in node.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return "\n".join(out)


func _row_values(node: Node) -> Array[String]:
	## Value labels of _add_row rows: each row is an HBoxContainer holding
	## (label, value) Label children; the section header is a bare Label.
	var values: Array[String] = []
	for child: Node in node.get_children():
		if child is HBoxContainer:
			var labels: Array[Node] = child.find_children("*", "Label", false, false)
			if labels.size() >= 2:
				values.append((labels[1] as Label).text)
	return values


func _run() -> void:
	var ss: Node = get_root().get_node_or_null("SaveSystem")
	var gs: Node = get_root().get_node_or_null("GameState")
	_check(ss != null and gs != null, "SaveSystem+GameState autoloads present", "autoload missing")
	if ss == null or gs == null:
		print("POSTMATCH_NOFAB ", "FAIL", " fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	var data: Dictionary = ss.get("data") as Dictionary
	var last_snap: Variant = data.get("last_match", {})
	var award_snap: Variant = ss.get("_last_xp_award")
	var gs_snap: Dictionary = {
		"free_play": bool(gs.get("free_play")),
		"cleanout_run": bool(gs.get("cleanout_run")),
		"difficulty": int(gs.get("difficulty")),
		"elapsed_sec": float(gs.get("elapsed_sec")),
	}
	var scr: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(scr)
	await _wait(3)

	# ------------------------------------------------------------ UIH-05 (C2-02-01)
	# Blank last_match (the normaliser's default record): _score=1200 must not
	# fabricate a payout dict, and no haul row may paint £1,200.
	data["last_match"] = {
		"match_id": "", "kept": 0, "original": 0, "money_taken": 0,
		"stashed": 0, "reward": 0, "score": 0, "carried": [],
	}
	ss.set("_last_xp_award", {
		"reason": "credited", "awarded": 0, "ftue_xp": 0,
		"major_loot": { "count": 0, "xp": 0 }, "minor_loot": { "count": 0, "xp": 0 },
		"coop_bonus": 0, "matchmaking_bonus": 0, "no_contract": false,
	})
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 0)
	await _wait(2)
	var payout_now: Dictionary = scr.call("_payout") as Dictionary
	_check(payout_now.is_empty(),
		"UIH-05 _payout() is {} when last_match blank (got %s)" % str(payout_now),
		"UIH-05 fabricated payout %s for blank last_match (score=1200)" % str(payout_now))
	var haul_values: Array[String] = _row_values(scr.get("_haul_box") as Node)
	var haul_paints_score: bool = false
	for v: String in haul_values:
		if v.contains("1,200") or v.contains("1200"):
			haul_paints_score = true
	_check(not haul_paints_score,
		"UIH-05 no haul row paints fabricated £1,200 (values=%s)" % str(haul_values),
		"UIH-05 haul rows paint fabricated score (values=%s)" % str(haul_values))

	# Authored path still works: a banked record paints its distinct fields.
	data["last_match"] = {
		"match_id": "nofab-banked", "kept": 2845, "original": 3635,
		"money_taken": 4635, "stashed": 790, "reward": 1000, "score": 2845,
		"carried": [],
	}
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 0)
	await _wait(2)
	var payout_banked: Dictionary = scr.call("_payout") as Dictionary
	_check(int(payout_banked.get("money_taken", -1)) == 4635
			and int(payout_banked.get("original", -1)) == 3635,
		"UIH-05 banked last_match still surfaces distinct fields (money_taken=4635)",
		"UIH-05 banked payout wrong: %s" % str(payout_banked))

	# ------------------------------------------------------------ UIH-06 (C2-02-02)
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("difficulty", 1)
	gs.set("elapsed_sec", 600.0)
	var ftue_label: String = UIStringsScript.st_text(
		"ST_PostMatch", "XP.Breakdown.FinishedTutorial", "")
	# (a) credited detail with ftue_xp == 0: remainder must invent nothing.
	ss.set("_last_xp_award", {
		"reason": "credited", "awarded": 0, "ftue_xp": 0, "ftue": false,
		"contract_xp": ProgressionScript.xp_award("contracts"),
		"mission_xp": ProgressionScript.xp_award("mission"),
		"extraction_xp": ProgressionScript.xp_award("win"),
		"time_xp": ProgressionScript.xp_award("time", { "minutes": 10.0 }),
		"major_loot": { "count": 0, "xp": 0 }, "minor_loot": { "count": 0, "xp": 0 },
		"coop_bonus": 0, "matchmaking_bonus": 0, "no_contract": false,
	})
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 9999)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var total_no_ftue: String = _labels_text(scr.get("_total_box") as Node)
	_check(ftue_label == "" or not total_no_ftue.contains(ftue_label),
		"UIH-06 no Finished Tutorial row when banked ftue_xp==0 (total='%s')" % total_no_ftue,
		"UIH-06 remainder-invented Finished Tutorial row (total='%s')" % total_no_ftue)
	# (b) banked ftue_xp > 0 renders exactly that amount.
	var ftue_amt: int = ProgressionScript.ftue_level_up_xp()
	ss.set("_last_xp_award", {
		"reason": "credited", "awarded": 0, "ftue_xp": ftue_amt, "ftue": true,
		"contract_xp": ProgressionScript.xp_award("contracts"),
		"mission_xp": ProgressionScript.xp_award("mission"),
		"extraction_xp": ProgressionScript.xp_award("win"),
		"time_xp": ProgressionScript.xp_award("time", { "minutes": 10.0 }),
		"major_loot": { "count": 0, "xp": 0 }, "minor_loot": { "count": 0, "xp": 0 },
		"coop_bonus": 0, "matchmaking_bonus": 0, "no_contract": false,
	})
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 9999)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var total_with_ftue: String = _labels_text(scr.get("_total_box") as Node)
	_check(ftue_label != "" and total_with_ftue.contains(ftue_label)
			and total_with_ftue.contains("+" + str(ftue_amt)),
		"UIH-06 banked ftue_xp renders Finished Tutorial +%d (total='%s')" % [
			ftue_amt,
			total_with_ftue,
		],
		"UIH-06 banked ftue_xp=%d not rendered (total='%s')" % [ftue_amt, total_with_ftue])

	scr.queue_free()
	await _wait(2)
	data["last_match"] = last_snap
	ss.set("_last_xp_award", award_snap)
	gs.set("free_play", bool(gs_snap["free_play"]))
	gs.set("cleanout_run", bool(gs_snap["cleanout_run"]))
	gs.set("difficulty", int(gs_snap["difficulty"]))
	gs.set("elapsed_sec", float(gs_snap["elapsed_sec"]))
	print(
		"POSTMATCH_NOFAB ",
		"PASS" if fails == 0 else "FAIL",
		" fails=%d checks=%d" % [fails, checks],
	)
	quit(0 if fails == 0 else 1)
