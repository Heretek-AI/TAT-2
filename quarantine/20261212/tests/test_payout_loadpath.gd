extends SceneTree
## PAYOUT CLUSTER Cycle 2 Phase C (C2-03-01/02): the load path must reach
## settle_pending_payout for a legitimately staged pending payout.
##
## Stage -> save -> fresh instance -> load_save() (NEVER a direct settle call
## on the load-path cases; direct calls exist only as the known-good leg):
##   * valid id, money_taken > 0        -> banked exactly once on load
##   * valid id, money_taken == 0       -> zero-settle-clear on load (1ba53ff)
##   * blank id, staged fields present  -> cleared, not banked, on load
##   * valid id already ledgered        -> cleared, no double-bank, on load
##   * applied:true staged record       -> cleared via ledger-dup, no re-bank
##   * untouched default record         -> true no-op on load (currency kept)
##   * second load after settle         -> no double-bank
##
## Run (never beside another Godot):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_payout_loadpath.gd

const TEST_DIR := "user://payout_loadpath"

var fails: int = 0
var checks: int = 0
## Loaded inside _run (after autoloads register), never as a top-level
## preload: save_system.gd references autoload identifiers that do not
## resolve at cold `godot --script` parse time (test_payout_guards_07.gd pattern).
var SaveScript: GDScript = null


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [loadpath] ", ok)
		return true
	fails += 1
	printerr("FAIL: [loadpath] ", fail if fail != "" else ok)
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


func _fresh_load(path: String) -> Node:
	## Fresh instance over the same file, then the real production load path.
	var sv: Node = SaveScript.new() as Node
	sv.set("path_override", path)
	sv.set("data", sv.call("_defaults"))
	sv.call("load_save")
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


func _pending(sv: Node) -> Dictionary:
	return sv.call("get_pending_payout") as Dictionary


func _last(sv: Node) -> Dictionary:
	return sv.call("get_last_match") as Dictionary


func _run() -> void:
	await _wait(2)
	SaveScript = load("res://src/core/save_system.gd") as GDScript
	if SaveScript == null:
		printerr("FAIL: [loadpath] save_system failed to load")
		quit(1)
		return
	_reset_dir()

	# ------------------------------------------- valid id, money > 0 on load
	var path_a: String = TEST_DIR + "/valid.json"
	var sa: Node = _new_save(path_a)
	var cur_a0: int = int(sa.call("get_currency"))
	sa.call("stage_pending_payout", _payout("load-valid-1", 700))
	sa.free()
	var la: Node = _fresh_load(path_a)
	_check(int(la.call("get_currency")) == cur_a0 + 700,
		"load-valid banks +700 on load (%d -> %d)" % [cur_a0, int(la.call("get_currency"))],
		"load-valid currency=%d want %d" % [int(la.call("get_currency")), cur_a0 + 700])
	_check(str(_last(la).get("match_id", "")) == "load-valid-1",
		"load-valid records last_match 'load-valid-1'",
		"load-valid last_match='%s'" % str(_last(la).get("match_id", "")))
	_check(str(_pending(la).get("match_id", "")) == "",
		"load-valid clears pending after load settle",
		"load-valid pending.match_id='%s'" % str(_pending(la).get("match_id", "")))
	# Second load of the settled file must not bank again.
	la.call("load_save")
	_check(int(la.call("get_currency")) == cur_a0 + 700,
		"load-valid second load does not double-bank",
		"load-valid second-load currency=%d want %d" % [int(la.call("get_currency")), cur_a0 + 700])
	la.free()

	# -------------------------------------------- valid id, money == 0 (1ba53ff)
	var path_z: String = TEST_DIR + "/zero.json"
	var sz: Node = _new_save(path_z)
	var cur_z0: int = int(sz.call("get_currency"))
	sz.call("stage_pending_payout", _payout("load-zero-1", 0))
	sz.free()
	var lz: Node = _fresh_load(path_z)
	_check(int(lz.call("get_currency")) == cur_z0,
		"load-zero banks 0 on load (currency unchanged at %d)" % cur_z0,
		"load-zero currency %d -> %d" % [cur_z0, int(lz.call("get_currency"))])
	_check(str(_pending(lz).get("match_id", "")) == "",
		"load-zero clears pending on load (no poison retry)",
		"load-zero pending.match_id='%s'" % str(_pending(lz).get("match_id", "")))
	_check(str(_last(lz).get("match_id", "")) == "load-zero-1",
		"load-zero records last_match 'load-zero-1' (zero-settle-clear)",
		"load-zero last_match='%s'" % str(_last(lz).get("match_id", "")))
	lz.free()

	# -------------------------------------------- blank id staged poison on load
	var path_b: String = TEST_DIR + "/blank.json"
	var sb: Node = _new_save(path_b)
	var cur_b0: int = int(sb.call("get_currency"))
	var poison: Dictionary = _payout("", 500)
	poison["applied"] = false
	var data_b: Dictionary = sb.get("data") as Dictionary
	data_b["pending_payout"] = poison
	sb.set("data", data_b)
	sb.call("write_save")
	sb.free()
	var lb: Node = _fresh_load(path_b)
	_check(int(lb.call("get_currency")) == cur_b0,
		"load-blank banks nothing on load (currency unchanged at %d)" % cur_b0,
		"load-blank currency %d -> %d" % [cur_b0, int(lb.call("get_currency"))])
	_check(str(_pending(lb).get("match_id", "")) == ""
			and str(_pending(lb).get("mission_id", "")) == "",
		"load-blank clears the staged blank pending on load",
		"load-blank pending=%s" % str(_pending(lb)))
	_check(str(_last(lb).get("match_id", "")) == "",
		"load-blank never writes last_match",
		"load-blank last_match='%s'" % str(_last(lb).get("match_id", "")))
	lb.free()

	# ------------------------------------------ already-ledgered pending on load
	var path_d: String = TEST_DIR + "/dup.json"
	var sd: Node = _new_save(path_d)
	var cur_d0: int = int(sd.call("get_currency"))
	sd.call("bank_payout", _payout("load-dup-1", 300))
	_check(int(sd.call("get_currency")) == cur_d0 + 300,
		"load-dup direct bank lands +300 before staging replay",
		"load-dup currency=%d want %d" % [int(sd.call("get_currency")), cur_d0 + 300])
	# Stage the same id again (torn write / replay), then load fresh.
	sd.call("stage_pending_payout", _payout("load-dup-1", 300))
	sd.free()
	var ld: Node = _fresh_load(path_d)
	_check(int(ld.call("get_currency")) == cur_d0 + 300,
		"load-dup already-ledgered pending does not double-bank on load",
		"load-dup currency=%d want %d" % [int(ld.call("get_currency")), cur_d0 + 300])
	_check(str(_pending(ld).get("match_id", "")) == "",
		"load-dup clears the already-ledgered pending on load",
		"load-dup pending.match_id='%s'" % str(_pending(ld).get("match_id", "")))
	ld.free()

	# ------------------------------------------------ applied:true on load
	var path_ap: String = TEST_DIR + "/applied.json"
	var sap: Node = _new_save(path_ap)
	var cur_ap0: int = int(sap.call("get_currency"))
	sap.call("bank_payout", _payout("load-applied-1", 400))
	# Re-stage with applied:true persisted (stale outbox copy); load must clear
	# via the ledger-dup path and never re-bank.
	var stale: Dictionary = _payout("load-applied-1", 400)
	stale["applied"] = true
	stale["banked"] = 400
	var data_ap: Dictionary = sap.get("data") as Dictionary
	data_ap["pending_payout"] = stale
	sap.set("data", data_ap)
	sap.call("write_save")
	sap.free()
	var lap: Node = _fresh_load(path_ap)
	_check(int(lap.call("get_currency")) == cur_ap0 + 400,
		"load-applied applied:true pending does not re-bank on load",
		"load-applied currency=%d want %d" % [int(lap.call("get_currency")), cur_ap0 + 400])
	_check(str(_pending(lap).get("match_id", "")) == "",
		"load-applied clears the applied pending on load",
		"load-applied pending.match_id='%s'" % str(_pending(lap).get("match_id", "")))
	lap.free()

	# ---------------------------------------------- untouched default on load
	var path_n: String = TEST_DIR + "/none.json"
	var sn: Node = _new_save(path_n)
	var cur_n0: int = int(sn.call("get_currency"))
	sn.call("write_save")
	sn.free()
	var ln: Node = _fresh_load(path_n)
	_check(int(ln.call("get_currency")) == cur_n0,
		"load-none default pending is a no-op on load (currency %d)" % cur_n0,
		"load-none currency=%d want %d" % [int(ln.call("get_currency")), cur_n0])
	_check(str(_last(ln).get("match_id", "")) == "" and str(_pending(ln).get("match_id", "")) == "",
		"load-none writes no last_match and leaves default pending empty",
		"load-none last='%s' pending='%s'" % [
			str(_last(ln).get("match_id", "")),
			str(_pending(ln).get("match_id", "")),
		])
	ln.free()

	_reset_dir()
	var ok: bool = fails == 0
	print("PAYOUT_LOADPATH ", "PASS" if ok else "FAIL", " fails=%d checks=%d" % [fails, checks])
	quit(0 if ok else 1)
