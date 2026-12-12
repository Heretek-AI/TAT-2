extends SceneTree
## C5-Set (cycle4 audit3 §2): a prep-selected Set mission row must play its
## QG set objective on contract deploy. Pre-fix precedence: contract deploy
## always read the contract row's objective, shadowing the Set QG plan
## (Set rows "play as single-item vault"). Fixed precedence: when the
## resolved mission row's plan carries a kind=set objective, the plan wins;
## free play/cleanout keep plan precedence; all other contract deploys keep
## the contract objective.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c5_set_precedence.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _resolve(gd: Node, mission_id: String, order: int, difficulty: int, free_play: bool, cleanout: bool) -> Dictionary:
	var v: Variant = gd.call("get_deploy_objective", mission_id, order, difficulty, free_play, cleanout)
	return v as Dictionary if v is Dictionary else {}


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "C5-Set GameData autoload present", "C5-Set GameData autoload missing")
	if gd == null:
		_finish()
		return

	# 1. Contract deploy (order 2 = guildhall single-item) hosting the
	# Guildhall Set row: the QG set objective must win.
	var r1: Dictionary = _resolve(gd, "Mission.Guildhall.Set", 2, 2, false, false)
	var o1: Dictionary = r1.get("objective", {}) as Dictionary
	_check(str(r1.get("source", "")) == "plan" and str(o1.get("kind", "")) == "set",
		"C5-Set.1 Set row on contract deploy plays QG set objective",
		"C5-Set.1 source=%s kind=%s (want plan/set)" % [str(r1.get("source", "")), str(o1.get("kind", ""))])
	var items1: Array = o1.get("items", []) as Array
	_check(items1.size() == 3,
		"C5-Set.1b set objective carries its 3 authored items",
		"C5-Set.1b items=%d (want 3)" % items1.size())

	# 2. OldManor Set on its set contract (order 7): plan kind=set too.
	var r2: Dictionary = _resolve(gd, "Mission.OldManor.Set", 7, 2, false, false)
	var o2: Dictionary = r2.get("objective", {}) as Dictionary
	_check(str(r2.get("source", "")) == "plan" and str(o2.get("kind", "")) == "set",
		"C5-Set.2 OldManor Set row plays QG set objective on deploy",
		"C5-Set.2 source=%s kind=%s" % [str(r2.get("source", "")), str(o2.get("kind", ""))])

	# 3. VaultHeist row on contract deploy: contract objective still wins
	# (single-item contract shape; no regression).
	var r3: Dictionary = _resolve(gd, "Mission.Guildhall.VaultHeist", 2, 2, false, false)
	_check(str(r3.get("source", "")) == "contract",
		"C5-Set.3 VaultHeist contract deploy keeps contract objective",
		"C5-Set.3 source=%s (want contract)" % str(r3.get("source", "")))

	# 4. Free play keeps plan precedence (unchanged behaviour).
	var r4: Dictionary = _resolve(gd, "Mission.Guildhall.VaultHeist", 0, 2, true, false)
	_check(str(r4.get("source", "")) == "plan",
		"C5-Set.4 free play resolves plan objective",
		"C5-Set.4 source=%s (want plan)" % str(r4.get("source", "")))
	_finish()


func _finish() -> void:
	print("C5_SET_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
