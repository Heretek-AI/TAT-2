extends SceneTree
## W2-T04 auditor probe: C_Ranking_EscapeOrderBonus production wiring.
##
## Steam source: UCurveFloat /Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus
## (extracted/json/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json;
## RCIM_Linear, zero tangents, keys (0,100),(1,50),(2,25),(3,15)).
##
## Pre-fix this probe FAILS: Progression.escape_order_bonus has zero callers,
## record_contract_complete hardcodes matchmaking_bonus=0 and the PostMatchUI
## Matchmaking row renders blank for every placement. Post-fix placement
## 0..3 must credit 100/50/25/15 through the production path
## (SaveSystem.record_contract_complete -> last_xp_award detail ->
## PostMatchUI._xp_rows Matchmaking row), and placement -1 / solo runs must
## stay fail-closed at 0 (KF105 solo Matchmaking cell is blank).
##
## Run (serial Godot, alone, isolated profile):
##   XDG_DATA_HOME=/tmp/opencode/w2t04-profile tools/godot --headless \
##     --path game --script res://tests/test_w2t04_escape_order_bonus.gd

const POST_MATCH_SCRIPT: String = "res://src/ui/post_match_ui.gd"
const PROGRESSION_SCRIPT: String = "res://src/core/progression.gd"
const TEST_SAVE_PATH: String = "user://w2t04_escape_order_test.json"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")

var fails: int = 0
var checks: int = 0
var _gs: Node = null
var _ss: Node = null
var _snap: Dictionary = {}


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what)


func _snapshot() -> void:
	_snap = {
		"path_override": str(_ss.get("path_override")),
		"data": (_ss.get("data") as Dictionary).duplicate(true),
		"last_award": (_ss.call("last_xp_award_detail") as Dictionary).duplicate(true),
		"free_play": bool(_gs.get("free_play")),
		"cleanout_run": bool(_gs.get("cleanout_run")),
		"active_mission_id": str(_gs.get("active_mission_id")),
		"difficulty": int(_gs.get("difficulty")),
		"elapsed_sec": float(_gs.get("elapsed_sec")),
		"extracted_players": (_gs.get("extracted_players") as Array).duplicate(),
	}


func _restore() -> void:
	_ss.set("data", _snap.get("data", {}))
	_ss.set("_last_xp_award", _snap.get("last_award", {}))
	_gs.set("free_play", bool(_snap.get("free_play", false)))
	_gs.set("cleanout_run", bool(_snap.get("cleanout_run", false)))
	_gs.set("active_mission_id", str(_snap.get("active_mission_id", "")))
	_gs.set("difficulty", int(_snap.get("difficulty", 1)))
	_gs.set("elapsed_sec", float(_snap.get("elapsed_sec", 0.0)))
	_gs.set("extracted_players", _snap.get("extracted_players", []))
	_ss.set("path_override", str(_snap.get("path_override", "")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))


## One credited run staged exactly as mission_controller banks it: the prior
## banked payout (data.last_match) carries the host-computed placement, the
## run is co-op (two extracted peers), and record_contract_complete is the
## unchanged 5-argument production call.
func _record_with_placement(placement: int, coop: bool) -> Dictionary:
	_ss.set("path_override", TEST_SAVE_PATH)
	var data: Dictionary = (_ss.get("data") as Dictionary).duplicate(true)
	data["xp"] = 0
	data["completed_contracts"] = { "1": { "best_score": 10, "ghost": false } }
	data["last_match"] = {
		"match_id": "w2t04-probe",
		"carried": [],
		"escape_order_placement": placement,
	}
	_ss.set("data", data)
	_gs.set("free_play", false)
	_gs.set("cleanout_run", false)
	_gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	_gs.set("difficulty", 1)
	_gs.set("elapsed_sec", 60.0)
	var peers: Array[int] = []
	if coop:
		peers.assign([11, 22])
	_gs.set("extracted_players", peers)
	_ss.call("record_contract_complete", 2, 625, true, 60.0, true)
	return _ss.call("last_xp_award_detail") as Dictionary


func _run() -> void:
	await process_frame
	var child_names: PackedStringArray = []
	for c: Node in root.get_children():
		child_names.append(c.name)
	_gs = root.get_node_or_null("/root/GameState")
	_ss = root.get_node_or_null("/root/SaveSystem")
	_check(_gs != null and _ss != null, "GameState/SaveSystem autoloads present")
	print("PROBE_ROOT_CHILDREN: ", ",".join(child_names))
	if _gs == null or _ss == null:
		print("W2T04_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	_snapshot()

	var prog: GDScript = load(PROGRESSION_SCRIPT) as GDScript
	var want: Array[int] = [100, 50, 25, 15]
	for p: int in range(4):
		var direct: float = float(prog.call("escape_order_bonus", p))
		_check(is_equal_approx(direct, float(want[p])),
			"curve placement %d -> %d (got %s)" % [p, want[p], str(direct)])
	_check(is_equal_approx(float(prog.call("escape_order_bonus", -1)), 0.0),
		"curve placement -1 -> 0 (fail-closed)")

	var baseline: Dictionary = _record_with_placement(-1, true)
	var base_awarded: int = int(baseline.get("awarded", -999))
	_check(int(baseline.get("escape_order_bonus", -1)) == 0
			and int(baseline.get("matchmaking_bonus", -1)) == 0,
		"placement -1 credits no escape bonus (got %s/%s)" % [
			str(baseline.get("escape_order_bonus", "<missing>")),
			str(baseline.get("matchmaking_bonus", "<missing>"))])

	for p: int in range(4):
		var detail: Dictionary = _record_with_placement(p, true)
		_check(int(detail.get("escape_order_bonus", -1)) == want[p],
			"production placement %d -> escape_order_bonus %d (got %s)" % [
				p, want[p], str(detail.get("escape_order_bonus", "<missing>"))])
		_check(int(detail.get("matchmaking_bonus", -1)) == want[p],
			"production placement %d -> matchmaking_bonus %d (got %s)" % [
				p, want[p], str(detail.get("matchmaking_bonus", "<missing>"))])
		_check(int(detail.get("awarded", -999)) - base_awarded == want[p],
			"placement %d bonus is credited XP (delta=%d want %d)" % [
				p, int(detail.get("awarded", -999)) - base_awarded, want[p]])

	var solo: Dictionary = _record_with_placement(0, false)
	_check(int(solo.get("escape_order_bonus", -1)) == 0
			and int(solo.get("matchmaking_bonus", -1)) == 0,
		"solo placement 0 stays fail-closed at 0 (KF105 blank Matchmaking)")

	# Ranking display: the credited award for placement 2 must render +25 on
	# the PostMatchUI Matchmaking XP row (BPUI_PostMatchRackup consumer).
	var placed: Dictionary = _record_with_placement(2, true)
	var ui: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	root.add_child(ui)
	await process_frame
	await process_frame
	ui.call("open_result", true, 625, {
		"escaped": true,
		"mission_success": true,
		"objectives_complete": true,
		"escape_order_placement": 2,
	}, int(placed.get("awarded", 0)))
	var rows: Array = ui.call("_xp_rows") as Array
	var label: String = UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Matchmaking", "")
	var shown: String = "<no row>"
	for row_v: Variant in rows:
		if row_v is Dictionary and str((row_v as Dictionary).get("label", "")) == label:
			shown = str((row_v as Dictionary).get("value", ""))
	_check(shown == "+25", "post-match Matchmaking row shows +25 for placement 2 (got %s)" % shown)
	ui.queue_free()

	_restore()
	print("W2T04_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
