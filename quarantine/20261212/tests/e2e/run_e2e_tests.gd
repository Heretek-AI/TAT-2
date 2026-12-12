extends SceneTree
## Master E2E Headless Test Runner for Thick As Thieves (TAT-2) Desktop Linux / Vulkan Forward+
## Parity.
## Invocation:
##   flatpak run org.godotengine.Godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd
##   flatpak run org.godotengine.Godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd -- --tier=1
##
## Rules:
## - Runtime load() ONLY (no top-level preload() on scripts that reference autoloads).
## - Emits PASS: [<ID>] ... or FAIL: [<ID>] ... for every check.
## - Ends with SUMMARY: fails=<N> passed=<M> total=<T> and quit(0 if fails == 0 else 1).


func _settle_harness() -> void:
	# 4.4(c): settle guard. Drain stuck headless Input presses left by the
	# previous tier/test (stuck secondary_action breaks crank; stuck
	# primary_action breaks smoke) and let freed mission nodes leave groups
	# before the next tier instantiates. Intra-tier timing is owned by the
	# tier files; this only hardens the cross-tier boundary.
	for act: String in ["primary_action", "secondary_action", "move_forward", "jump", "tool_1", "tool_2", "tool_3", "tool_4", "map_toggle", "ping_menu"]:
		if InputMap.has_action(act):
			Input.action_release(act)
	await process_frame
	await physics_frame
	await physics_frame
	await process_frame


func _initialize() -> void:
	await process_frame

	var tier_filter: String = "all"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tier="):
			tier_filter = arg.substr(7).strip_edges().to_lower()

	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	if helpers_scr == null:
		printerr("FAIL: [BOOT] Could not load res://tests/e2e/e2e_helpers.gd")
		print("SUMMARY: fails=1 passed=0 total=1")
		quit(1)
		return

	var h: RefCounted = helpers_scr.new(self)

	# One clear environment cause instead of 200 per-check data failures.
	var boot_missing: Array = h.call("boot_problems") as Array
	if not boot_missing.is_empty():
		for m: Variant in boot_missing:
			printerr("[BOOT] missing ", str(m))
		printerr("[BOOT] FATAL: E2E data roots incomplete; capture generated tables/extracted assets before running the suite")
		print("SUMMARY: fails=1 passed=0 total=1")
		quit(1)
		return

	# The authored target canvas is 1280x720; headless must be told explicitly.
	h.call("force_authored_viewport")
	await process_frame

	if tier_filter == "all" or tier_filter == "1":
		await _settle_harness()
		var t1_scr: GDScript = load("res://tests/e2e/e2e_tier1_features.gd") as GDScript
		if t1_scr != null:
			var t1: RefCounted = t1_scr.new(h)
			await t1.call("run")
		else:
			h.require(false, "T1-BOOT", "Failed to load e2e_tier1_features.gd")
		await _settle_harness()

	if tier_filter == "all" or tier_filter == "2":
		await _settle_harness()
		var t2_scr: GDScript = load("res://tests/e2e/e2e_tier2_boundaries.gd") as GDScript
		if t2_scr != null:
			var t2: RefCounted = t2_scr.new(h)
			await t2.call("run")
		else:
			h.require(false, "T2-BOOT", "Failed to load e2e_tier2_boundaries.gd")
		await _settle_harness()

	if tier_filter == "all" or tier_filter == "3":
		await _settle_harness()
		var t3_scr: GDScript = load("res://tests/e2e/e2e_tier3_pairwise.gd") as GDScript
		if t3_scr != null:
			var t3: RefCounted = t3_scr.new(h)
			await t3.call("run")
		else:
			h.require(false, "T3-BOOT", "Failed to load e2e_tier3_pairwise.gd")
		await _settle_harness()

	if tier_filter == "all" or tier_filter == "4":
		await _settle_harness()
		var t4_scr: GDScript = load("res://tests/e2e/e2e_tier4_scenarios.gd") as GDScript
		if t4_scr != null:
			var t4: RefCounted = t4_scr.new(h)
			await t4.call("run")
		else:
			h.require(false, "T4-BOOT", "Failed to load e2e_tier4_scenarios.gd")
		await _settle_harness()

	# W7S-S2 loot tier: one real Guildhall mission covering the carried
	# inventory, stash deposit, authored capacity refusal, major-loot mesh and
	# the escape payout. Runs alone with `--tier=s2`.
	if tier_filter == "all" or tier_filter == "s2":
		await _settle_harness()
		var s2_scr: GDScript = load("res://tests/e2e/e2e_s2_loot.gd") as GDScript
		if s2_scr != null:
			var s2: RefCounted = s2_scr.new(h)
			await s2.call("run")
		else:
			h.require(false, "S2-BOOT", "Failed to load e2e_s2_loot.gd")
		await _settle_harness()

	# Phase 3B.5 Cleanout tier: one real first-class Cleanout deploy (authored
	# side-mission row with free_play=false), bank/contract checks and the Den
	# table's separate Cleanout entry. Runs in `all` after s2_loot.
	if tier_filter == "all" or tier_filter == "s2":
		await _settle_harness()
		var co_scr: GDScript = load("res://tests/e2e/e2e_s2_cleanout.gd") as GDScript
		if co_scr != null:
			var co: RefCounted = co_scr.new(h)
			await co.call("run")
		else:
			h.require(false, "S2C-BOOT", "Failed to load e2e_s2_cleanout.gd")
		await _settle_harness()

	# P0b acceptance tier "a2": one real Contract 02 Novice mission. Runs last in
	# `all` (after s2) because it snapshots/restores GameState and frees the
	# mission, so nothing later depends on its actors. Standalone `--tier=a2`
	# stays available for the lane's own measurement.
	if tier_filter == "all" or tier_filter == "a2":
		await _settle_harness()
		var a2_scr: GDScript = load("res://tests/e2e/e2e_a2_playtest.gd") as GDScript
		if a2_scr != null:
			var a2: RefCounted = a2_scr.new(h)
			await a2.call("run")
		else:
			h.require(false, "A2-BOOT", "Failed to load e2e_a2_playtest.gd")
		await _settle_harness()

	# P0b parity tier "p2": authored-data only, expected FAIL/DELTA recorded.
	# Never part of `all` (the acceptance report owns the expected failures).
	if tier_filter == "p2":
		await _settle_harness()
		var p2_scr: GDScript = load("res://tests/e2e/e2e_p2_parity.gd") as GDScript
		if p2_scr != null:
			var p2: RefCounted = p2_scr.new(h)
			await p2.call("run")
		else:
			h.require(false, "P2-BOOT", "Failed to load e2e_p2_parity.gd")
		await _settle_harness()

	var fails: int = int(h.get("fails"))
	var passed: int = int(h.get("passed"))
	var total: int = int(h.get("total"))
	print("SUMMARY: fails=%d passed=%d total=%d" % [fails, passed, total])
	quit(0 if fails == 0 else 1)
