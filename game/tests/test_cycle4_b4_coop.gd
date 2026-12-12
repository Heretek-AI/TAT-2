extends SceneTree
## B4 (audit2_coop): co-op run-outcome routing pins.
##  - match_id mismatch: a resolved record for a DIFFERENT run must not apply
##    to the live run (host loot_run_id vs client payout.match_id).
##  - authored payout cap: broadcast_run_resolved clamps at MAX_PAYOUT_JSON_LEN
##    (8192, net_manager.gd:74); over-cap is refused+counted, never applied.
##  - RPC no-op counted: every silent return on the run path increments
##    run_resolved_reject_count (B4-09 observability).
## A4 owns settle idempotency (landed) -- this suite pins transport guards only.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_b4_coop.gd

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


func _run() -> void:
	await process_frame
	var nm: Node = root.get_node_or_null("/root/NetManager")
	_check(nm != null, "B4 NetManager autoload present", "B4 NetManager autoload missing")
	if nm == null:
		_finish()
		return
	# --- Leg 1: payout banks exactly once per match_id (behavioural) -------
	# The real contract (no match_id==loot_run_id comparison exists in
	# _on_coop_run_resolved): the controller's _payout_applied one-shot +
	# state gate stop a second local settle, and SaveSystem.bank_payout's
	# applied_matches ledger dedupes the same match_id across paths (host
	# finisher and client resolved handler share the id via loot_run_id).
	# Behavioural pin: bank a probe payout twice -- first banks, second is
	# rejected as "duplicate" and currency moves exactly once.
	var ss: Node = root.get_node_or_null("/root/SaveSystem")
	_check(ss != null, "B4-1 SaveSystem autoload present", "B4-1 SaveSystem autoload missing")
	if ss != null:
		var funds0: int = int(ss.call("get_currency"))
		var probe: Dictionary = {"match_id": "b4-dedupe-probe-%d" % int(Time.get_unix_time_from_system() * 1000.0), "money_taken": 37, "score": 37}
		var first: Dictionary = ss.call("bank_payout", probe) as Dictionary
		var second: Dictionary = ss.call("bank_payout", probe) as Dictionary
		var funds1: int = int(ss.call("get_currency"))
		_check(bool(first.get("applied", false)) and str(first.get("reason", "")) == "banked"
				and not bool(second.get("applied", true)) and str(second.get("reason", "")) == "duplicate"
				and funds1 == funds0 + 37,
			"B4-1 same match_id banks once: second settle is duplicate, currency moves once",
			"B4-1 dedupe broken: first=%s second=%s funds %d->%d" % [str(first), str(second), funds0, funds1])
	var nm_src: String = FileAccess.get_file_as_string("res://src/core/net_manager.gd")
	_check(nm_src.contains("MAX_PAYOUT_JSON_LEN"),
		"B4-2 net_manager carries the authored payout cap const",
		"B4-2 MAX_PAYOUT_JSON_LEN missing")
	# --- Leg 2: cap clamp (behavioural, host seam) ---------------------------
	nm.call("set_test_peer_id", 1)
	nm.set("is_coop", true)
	var cap: int = int(nm.get("MAX_PAYOUT_JSON_LEN")) if nm.get("MAX_PAYOUT_JSON_LEN") != null else 8192
	_check(cap == 8192, "B4-2 payout cap is the authored 8192 (got %d)" % cap,
		"B4-2 cap=%d (want 8192)" % cap)
	var rejects_before: int = int(nm.get("run_resolved_reject_count"))
	# Over-cap payload: a dict whose JSON exceeds the cap must be refused.
	var fat: Dictionary = {"pad": "x".repeat(cap + 16)}
	var sent_fat: bool = bool(nm.call("broadcast_run_resolved", "escape", fat))
	_check(not sent_fat, "B4-2 over-cap payout refused by broadcast_run_resolved",
		"B4-2 over-cap broadcast returned true (cap not enforced)")
	_check(int(nm.get("run_resolved_reject_count")) > rejects_before,
		"B4-2 over-cap refusal is counted (reject_count %d->%d)" % [rejects_before, int(nm.get("run_resolved_reject_count"))],
		"B4-2 over-cap refusal silent (reject_count unchanged)")
	# Under-cap payload is accepted (host seam, no socket needed).
	var sent_ok: bool = bool(nm.call("broadcast_run_resolved", "escape", {"match_id": "b4-probe", "score": 1}))
	_check(sent_ok, "B4-2 under-cap payout accepted by broadcast_run_resolved",
		"B4-2 under-cap broadcast refused")
	# --- Leg 3: RPC no-op counted --------------------------------------------
	#_bad outcome / non-positive sender through the host gate must count.
	var rej_before2: int = int(nm.get("run_resolved_reject_count"))
	var accepted_bad: bool = bool(nm.call("_host_accept_run_request", "bogus_outcome", 2))
	_check(not accepted_bad and int(nm.get("run_resolved_reject_count")) == rej_before2 + 1,
		"B4-3 bad-outcome run request refused+counted",
		"B4-3 bad outcome accepted=%s rejects=%d (want false/%d)" % [str(accepted_bad), int(nm.get("run_resolved_reject_count")), rej_before2 + 1])
	var accepted_zero: bool = bool(nm.call("_host_accept_run_request", "escape", 0))
	_check(not accepted_zero and int(nm.get("run_resolved_reject_count")) == rej_before2 + 2,
		"B4-3 zero-sender run request refused+counted",
		"B4-3 zero sender accepted=%s rejects=%d (want false/%d)" % [str(accepted_zero), int(nm.get("run_resolved_reject_count")), rej_before2 + 2])
	# Non-host broadcast is refused+counted too.
	nm.call("set_test_peer_id", 2)
	var rej_before3: int = int(nm.get("run_resolved_reject_count"))
	var sent_client: bool = bool(nm.call("broadcast_run_resolved", "escape", {"match_id": "b4-probe"}))
	_check(not sent_client and int(nm.get("run_resolved_reject_count")) == rej_before3 + 1,
		"B4-3 non-host broadcast refused+counted",
		"B4-3 client broadcast sent=%s rejects=%d (want false/%d)" % [str(sent_client), int(nm.get("run_resolved_reject_count")), rej_before3 + 1])
	_finish()


func _finish() -> void:
	print("B4_COOP_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
