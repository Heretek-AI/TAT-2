extends SceneTree

var fails: int = 0
var checks: int = 0


func _init() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("PT TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in range(n):
		await process_frame


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _run() -> void:
	var gs: Variant = root.get_node_or_null("GameState")
	if gs == null:
		_check(false, "GameState autoload present")
		print("PT_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1 if fails > 0 else 0)
		return

	# F6: seed derivation order-independent for begin_free_play/begin_cleanout.
	gs.reset_run(5, "guildhall")
	var seed_before_fp: int = gs.active_map_seed
	gs.begin_free_play()
	var expected_fp: int = gs._run_seed_for("guildhall", gs.FREE_PLAY_CONTRACT_ORDER)
	_check(
		gs.active_map_seed == expected_fp,
		"F6 begin_free_play seed=%d (want %d)" % [gs.active_map_seed, expected_fp],
	)
	gs.end_free_play()
	gs.reset_run(5, "guildhall")
	gs.begin_cleanout()
	var expected_co: int = gs._run_seed_for("guildhall", gs.FREE_PLAY_CONTRACT_ORDER)
	_check(
		gs.active_map_seed == expected_co,
		"F6 begin_cleanout seed=%d (want %d)" % [gs.active_map_seed, expected_co],
	)
	gs.end_cleanout()

	# F1: same-map redeploy clears stale mission id (no pending).
	gs.active_mission_id = "Mission.Guildhall.LootTheRoom"
	gs.pending_mission_id = ""
	gs.free_play_pending = false
	gs.cleanout_pending = false
	gs.reset_run(1, "guildhall")
	_check(
		gs.active_mission_id == "",
		"F1 same-map reset clears mission id (got %s)" % gs.active_mission_id,
	)

	# F3: serial advances exactly once per reset.
	var before_serial: int = gs._loot_run_serial
	gs.reset_run(2, "guildhall")
	var after_serial: int = gs._loot_run_serial
	_check(
		after_serial == before_serial + 1,
		"F3 serial +1 (before=%d after=%d)" % [before_serial, after_serial],
	)

	# Timeout-then-resolve race: a resolved run must not be re-finished by _on_time_expired.
	var mc_script: GDScript = load("res://src/missions/mission_controller.gd") as GDScript
	var mc: Node = mc_script.new() as Node
	mc.set("contract_info", {})
	mc.set("hud", null)
	mc.set("_payout_applied", false)
	gs.reset_run(2, "guildhall")
	gs.state = "playing"
	gs.phase = gs.PHASE_MAIN
	var run_id: String = gs.loot_run_id
	gs.stashed_loot_value = 100
	gs.carried_tracking_active = true
	gs.loot_value = 100
	gs.mission_objectives.clear()
	gs.quest_item_acquired = true
	var before_currency: int = 0
	var ss: Variant = root.get_node_or_null("SaveSystem")
	if ss != null:
		before_currency = int((ss.data as Dictionary).get("currency", 0))
	# Simulate resolve by setting state failed (phase resolved) then call _on_time_expired.
	gs.state = "failed"
	gs.resolve_phase()
	mc.call("_on_time_expired")
	_check(gs.state == "failed", "timeout race: state stays failed (got %s)" % gs.state)
	if ss != null:
		var after_currency: int = int((ss.data as Dictionary).get("currency", 0))
		_check(
			after_currency == before_currency,
			"timeout race: no bank (before=%d after=%d)" % [before_currency, after_currency],
		)
	mc.free()

	print("PT_SUMMARY: fails=%d checks=%d" % [fails, checks])
	print("PT_MISSION_ENTRY_SUMMARY: fails=%d checks=%d" % [fails, checks])
	print("SUMMARY: fails=%d" % fails)
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		# Audio playbacks are released by the audio thread after the player is
		# freed; a fixed frame count races it under bundle load (the wave2
		# leak gate caught 4 ObjectDB instances still held at exit). Drain
		# by wall time instead: up to ~2 s of frames for the thread to drop
		# the Ogg playback refs.
		var drain_deadline: int = Time.get_ticks_msec() + 2000
		while Time.get_ticks_msec() < drain_deadline:
			await process_frame
	quit(1 if fails > 0 else 0)
