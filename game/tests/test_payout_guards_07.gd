extends SceneTree
## Wave-2 Depth-1 Lead 07 payout guards (07F-34 / 07F-36 / 07F-38):
##
##   * 07F-34: bank_payout must reject a blank match_id loudly (counted
##     return, currency unchanged) -- the old guard `if match_id != "" and
##     ledger.has(...)` let a blank id bank in full on every call with no
##     dedupe possible. Whitespace-only ids must be rejected too (the
##     normaliser strips them to blank).
##   * 07F-36: settle_pending_payout must route a legitimately staged
##     zero-value payout (money_taken == 0, non-blank id) through the
##     apply-and-clear path instead of silently retrying it forever; a
##     blank-id pending record is cleared with an explicit reason, not
##     left poisoned either. An empty (default) pending record is the
##     `none` no-op.
##   * 07F-38: the kept-ratio definition (KEPT_ON_ESCAPE / KEPT_ON_CAPTURE
##     + kept_ratio()) is labelled PORT_DECISION -- no authored source
##     exists (dump grep 0 hits, KF amounts only), so the label is the
##     contract. Values are pinned so the label pass cannot drift them.
##
## Every SaveScript instance carries a `path_override` into
## `user://payout_guards_07/`, so the developer save is never touched.
##
## Run (never beside another Godot):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_payout_guards_07.gd

const TEST_DIR := "user://payout_guards_07"

var fails: int = 0
var checks: int = 0
## Loaded inside _run (after autoloads register), never as a top-level
## preload: save_system.gd / loot_inventory.gd reference the GameData /
## GameState autoload identifiers, which do not resolve at cold
## `godot --script` parse time (same pattern as test_m2_player.gd).
var SaveScript: GDScript = null
var LootInventoryScript: GDScript = null


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [07] ", ok)
		return true
	fails += 1
	printerr("FAIL: [07] ", fail if fail != "" else ok)
	return false


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _reset_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(TEST_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var dir: DirAccess = DirAccess.open(TEST_DIR)
		if dir != null:
			for name: String in dir.get_files():
				dir.remove(name)
			dir.list_dir_end()
		DirAccess.remove_absolute(abs_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _new_save(path: String) -> Node:
	var sv: Node = SaveScript.new() as Node
	sv.set("path_override", path)
	sv.set("data", sv.call("_defaults"))
	return sv


func _payout(match_id: String, money: int) -> Dictionary:
	return {
		"match_id": match_id,
		"mission_id": "Mission.Guildhall.VaultHeist",
		"contract_order": 2,
		"map_id": "guildhall",
		"outcome": "escape",
		"original": 1000,
		"kept": 1000,
		"stashed": 250,
		"reward": 1000,
		"score": 1250,
		"money_taken": money,
		"stealth_mult": 1.25,
		"capture": false,
		"free_play": false,
		"applied": false,
		"banked": 0,
		"carried": [],
	}


func _read_source(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func _run() -> void:
	await _wait(2)
	SaveScript = load("res://src/core/save_system.gd") as GDScript
	LootInventoryScript = load("res://src/interact/loot_inventory.gd") as GDScript
	if SaveScript == null or LootInventoryScript == null:
		printerr("FAIL: [07] save_system/loot_inventory failed to load")
		quit(1)
		return
	_reset_dir()

	# ------------------------------------------------------- 07F-34 blank id
	var path34: String = TEST_DIR + "/blank.json"
	var sv34: Node = _new_save(path34)
	var cur0: int = int(sv34.call("get_currency"))
	var blank1: Dictionary = sv34.call("bank_payout", _payout("", 700)) as Dictionary
	_check(not bool(blank1.get("applied", true)),
		"07F-34 blank match_id bank is rejected (applied=false)",
		"blank bank applied=%s reason=%s banked=%s" % [
			str(blank1.get("applied", "")), str(blank1.get("reason", "")),
			str(blank1.get("banked", ""))])
	_check(str(blank1.get("reason", "")) == "blank_match_id",
		"07F-34 blank bank reason='blank_match_id' (counted signal)",
		"blank bank reason='%s' (want blank_match_id)" % str(blank1.get("reason", "")))
	_check(int(blank1.get("banked", -1)) == 0,
		"07F-34 blank bank banked=0", "blank bank banked=%s" % str(blank1.get("banked", "")))
	_check(int(sv34.call("get_currency")) == cur0,
		"07F-34 blank bank leaves currency unchanged (%d -> %d)" % [
			cur0, int(sv34.call("get_currency"))],
		"currency %d -> %d" % [cur0, int(sv34.call("get_currency"))])
	# A second blank bank must not bank either (the old code banked in full
	# every time, so this is the double-bank leg of the defect).
	var blank2: Dictionary = sv34.call("bank_payout", _payout("", 700)) as Dictionary
	_check(not bool(blank2.get("applied", true)) and int(sv34.call("get_currency")) == cur0,
		"07F-34 second blank bank also rejected (no double-bank)",
		"second blank applied=%s currency=%d" % [
			str(blank2.get("applied", "")), int(sv34.call("get_currency"))])
	# Whitespace-only ids normalise to blank and must be rejected the same way.
	var ws: Dictionary = sv34.call("bank_payout", _payout("   ", 700)) as Dictionary
	_check(not bool(ws.get("applied", true)) and str(ws.get("reason", "")) == "blank_match_id"
			and int(sv34.call("get_currency")) == cur0,
		"07F-34 whitespace-only match_id rejected as blank",
		"ws applied=%s reason='%s' currency=%d" % [
			str(ws.get("applied", "")), str(ws.get("reason", "")),
			int(sv34.call("get_currency"))])
	# Nothing blank may enter the ledger or last_match.
	var ledger34_v: Variant = (sv34.get("data") as Dictionary).get("applied_matches", [])
	_check(ledger34_v is Array and (ledger34_v as Array).is_empty(),
		"07F-34 blank banks never ledger an id",
		"applied_matches=%s" % str(ledger34_v))
	_check(str((sv34.call("get_last_match") as Dictionary).get("match_id", "")) == "",
		"07F-34 blank bank never writes last_match",
		"last_match.match_id='%s'" % str((sv34.call("get_last_match") as Dictionary).get("match_id", "")))
	# A counted signal exists for the rejects.
	var counted_ok: bool = false
	if sv34.has_method("blank_match_id_reject_detail"):
		var detail: Dictionary = sv34.call("blank_match_id_reject_detail") as Dictionary
		counted_ok = int(detail.get("total", 0)) >= 3
	_check(counted_ok,
		"07F-34 blank rejects are counted (blank_match_id_reject_detail total >= 3)",
		"blank_match_id_reject_detail missing or total < 3")
	# The normal non-blank bank still works after the rejects.
	var good: Dictionary = sv34.call("bank_payout", _payout("guard-1", 300)) as Dictionary
	_check(bool(good.get("applied", false)) and int(good.get("banked", -1)) == 300
			and int(sv34.call("get_currency")) == cur0 + 300,
		"07F-34 non-blank bank still applies after blank rejects (+300)",
		"good applied=%s banked=%s currency=%d" % [
			str(good.get("applied", "")), str(good.get("banked", "")),
			int(sv34.call("get_currency"))])
	sv34.free()

	# -------------------------------------------------- 07F-36 zero pending
	var path36: String = TEST_DIR + "/zero.json"
	var sv36: Node = _new_save(path36)
	var cur36: int = int(sv36.call("get_currency"))
	# Stage a legitimately zero-value payout exactly as the outbox would.
	var staged36: Dictionary = sv36.call("stage_pending_payout", _payout("zero-1", 0)) as Dictionary
	_check(int(staged36.get("outbox_error", -1)) == OK,
		"07F-36 zero payout stages cleanly", "stage outbox_error=%s" % str(staged36.get("outbox_error", "")))
	var settled36: Dictionary = sv36.call("settle_pending_payout") as Dictionary
	_check(bool(settled36.get("applied", false)),
		"07F-36 zero pending settles through apply-and-clear (applied=true)",
		"settle applied=%s reason='%s'" % [
			str(settled36.get("applied", "")), str(settled36.get("reason", ""))])
	_check(str(settled36.get("reason", "")) == "banked" and int(settled36.get("banked", -1)) == 0,
		"07F-36 zero settle reason='banked' banked=0",
		"settle reason='%s' banked=%s" % [
			str(settled36.get("reason", "")), str(settled36.get("banked", ""))])
	_check(int(sv36.call("get_currency")) == cur36,
		"07F-36 zero settle banks 0 (currency unchanged at %d)" % cur36,
		"currency %d -> %d" % [cur36, int(sv36.call("get_currency"))])
	_check(str((sv36.call("get_pending_payout") as Dictionary).get("match_id", "")) == "",
		"07F-36 zero settle clears the pending record (no poison retry)",
		"pending.match_id='%s'" % str((sv36.call("get_pending_payout") as Dictionary).get("match_id", "")))
	_check(str((sv36.call("get_last_match") as Dictionary).get("match_id", "")) == "zero-1",
		"07F-36 zero settle records last_match 'zero-1'",
		"last_match.match_id='%s'" % str((sv36.call("get_last_match") as Dictionary).get("match_id", "")))
	# A second settle is the `none` no-op (the record is gone, not retried).
	var again36: Dictionary = sv36.call("settle_pending_payout") as Dictionary
	_check(not bool(again36.get("applied", true)) and str(again36.get("reason", "")) == "none",
		"07F-36 second settle is the 'none' no-op",
		"second settle applied=%s reason='%s'" % [
			str(again36.get("applied", "")), str(again36.get("reason", ""))])
	sv36.free()

	# ------------------------------------------- 07F-36b blank-id pending
	var path36b: String = TEST_DIR + "/blankpending.json"
	var sv36b: Node = _new_save(path36b)
	var data36b: Dictionary = sv36b.get("data") as Dictionary
	var poison: Dictionary = _payout("", 500)
	poison["applied"] = false
	data36b["pending_payout"] = poison
	sv36b.set("data", data36b)
	var settled36b: Dictionary = sv36b.call("settle_pending_payout") as Dictionary
	_check(not bool(settled36b.get("applied", true)) and str(settled36b.get("reason", "")) == "blank_match_id",
		"07F-36 blank-id pending settles as rejected 'blank_match_id' (cleared, not banked)",
		"blank settle applied=%s reason='%s'" % [
			str(settled36b.get("applied", "")), str(settled36b.get("reason", ""))])
	_check(str((sv36b.call("get_pending_payout") as Dictionary).get("match_id", "")) == "",
		"07F-36 blank-id pending is cleared on settle (no forever retry)",
		"pending.match_id='%s'" % str((sv36b.call("get_pending_payout") as Dictionary).get("match_id", "")))
	sv36b.free()

	# ------------------------------------------------------- 07F-38 label
	# W-2 RELABEL: the kept-ratio closer (TatDump payout graph) was EXECUTED
	# this wave -- BP_TATGameState/BP_TATPlayerState show no kept-ratio
	# graph and dump grep KeptRatio = 0 (only the producer hardcodes at
	# parse_settings.py:435-436 mirror into loot_settings.json). The token
	# is therefore STILL_UNVERIFIED + named closer, never PORT_DECISION.
	var src: String = _read_source("res://src/interact/loot_inventory.gd")
	_check(src.find("STILL_UNVERIFIED") >= 0 and src.find("PORT_DECISION") < 0,
		"07F-38 loot_inventory.gd labels the kept-ratio table STILL_UNVERIFIED (no PORT_DECISION)",
		"kept-ratio STILL_UNVERIFIED label missing / PORT_DECISION still present")
	# Ghost/Shadow stealth multipliers (game_state.gd compute_stealth_bonus):
	# same executed negative -- ST_PostMatch authors XP categories only and
	# no 1.25/1.10 row exists in DefaultGame.ini loot settings. Scoped pin:
	# the header above compute_stealth_bonus_multiplier must carry the label.
	var gs_src: String = _read_source("res://src/core/game_state.gd")
	var ghost_idx: int = gs_src.find("Ghost 1.25 / Shadow 1.10")
	_check(ghost_idx >= 0 and gs_src.substr(ghost_idx, 600).find("STILL_UNVERIFIED") >= 0,
		"game_state Ghost/Shadow header labelled STILL_UNVERIFIED",
		"Ghost/Shadow STILL_UNVERIFIED label missing")
	_check(src.find("KEPT_ON_ESCAPE") >= 0 and src.find("KEPT_ON_CAPTURE") >= 0
			and src.find("kept_ratio") >= 0,
		"07F-38 kept-ratio constants and kept_ratio() still defined",
		"kept-ratio definition missing")
	var consts: Dictionary = LootInventoryScript.get_script_constant_map()
	_check(is_equal_approx(float(consts.get("KEPT_ON_ESCAPE", -1.0)), 1.0)
			and is_equal_approx(float(consts.get("KEPT_ON_CAPTURE", -1.0)), 0.0),
		"07F-38 kept-ratio values unchanged (escape 1.0 / capture 0.0)",
		"KEPT_ON_ESCAPE=%s KEPT_ON_CAPTURE=%s" % [
			str(consts.get("KEPT_ON_ESCAPE", "")),
			str(consts.get("KEPT_ON_CAPTURE", ""))])
	_check(is_equal_approx(float(LootInventoryScript.kept_ratio("escape")), 1.0)
			and is_equal_approx(float(LootInventoryScript.kept_ratio("capture")), 0.0),
		"07F-38 kept_ratio('escape')=1.0 / kept_ratio('capture')=0.0 unchanged",
		"kept_ratio mismatch")

	_reset_dir()
	var ok: bool = fails == 0
	print("PAYOUT_GUARDS_07 ", "PASS" if ok else "FAIL", " fails=%d checks=%d" % [fails, checks])
	quit(0 if ok else 1)
