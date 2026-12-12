extends SceneTree
## Leaf 3-9 regression: authored Ability.Pickpocket.Deployed (Infinite GE,
## GE_PickpocketFairy_Deployed.json:72 + GA ActivationBlockedTags
## GA_Pickpocket_AcquireTarget.json:2900-2905) must block a second
## _deploy_fairy_now while a fairy is still live. Pre-fix the port gated
## only the 0.5 s cooldown (thief_character.gd:5851-5853) while the fairy
## lives 20 s (pickpocket_fairy.gd:27), so a second deploy at cooldown
## expiry spawned a concurrent fairy. Legs: L1 second deploy blocked
## while live; L2 first deploy allowed; L3 deploy re-allowed after the
## live fairy ends; L4 (partial-L1) static gate present (defense if the
## behavioural fixture cannot arm can_act).
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_pickpocket_deployed_gate.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		printerr("PICKPOCKET_DEPLOYED_GATE TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _count_live_fairies(host: Node) -> int:
	var n: int = 0
	for c: Node in host.get_children():
		if c.get_script() != null and str(c.get_script().resource_path) == "res://src/player/pickpocket_fairy.gd":
			n += 1
	return n


func _run() -> void:
	await process_frame
	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	_check(thief_script != null, "thief: thief_character.gd loads", "thief: thief_character.gd failed to load")
	# Static guard (L4): the deployed gate symbol must exist in source.
	var src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	_check(src.find("_pickpocket_fairy_deployed") >= 0 or src.find("fairy_deployed") >= 0,
		"deployed-gate: a deployed-state reference exists (L4)",
		"deployed-gate REGRESSION: no deployed-state reference in thief_character.gd (L4)")
	if thief_script == null:
		print("PICKPOCKET_DEPLOYED_GATE SUMMARY: fails=", fails)
		quit(1 if fails > 0 else 0)
		return
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.set("state", "playing")

	var host := Node3D.new()
	root.add_child(host)
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var guard: Node3D = guard_script.new() as Node3D
	host.add_child(guard)
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.global_position = Vector3(0.0, 0.0, -5.0)
	guard.rotation = Vector3.ZERO  # guard forward is -Z: faces away from the thief at origin (unblocked)
	guard.add_to_group("guards")
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	host.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3.ZERO
	await process_frame
	await physics_frame
	guard.set("state", 0)
	player.set("pickpocket_cooldown", 0.0)
	# Pose sanity: mark must be unblocked and selectable, else setup is wrong.
	var blocked_now: bool = bool(player.call("pickpocket_is_blocked", guard, player.global_position))
	_check(not blocked_now, "fixture: mark unblocked (setup)", "fixture: mark blocked; setup wrong (blocked=true)")
	var sel: Node = player.call("pickpocket_select_target", [guard], player.global_position, -player.global_transform.basis.z)
	_check(sel == guard, "fixture: mark selectable (setup)", "fixture: mark not selectable; setup wrong")

	# L2: first deploy allowed -> exactly one live fairy.
	player.call("_deploy_fairy_now")
	await process_frame
	var after1: int = _count_live_fairies(host)
	print("[dep] after first deploy live=", after1)
	_check(after1 == 1, "L2 first deploy: one live fairy", "L2 first deploy wrong: live=%d (want 1)" % after1)

	# L1: cooldown expired (0.5 s) but first fairy still live -> second
	# deploy must be BLOCKED (authored Deployed gate). Pre-fix this spawns
	# a second concurrent fairy.
	player.set("pickpocket_cooldown", 0.0)
	player.call("_deploy_fairy_now")
	await process_frame
	var after2: int = _count_live_fairies(host)
	print("[dep] after second deploy (cooldown cleared, fairy live) live=", after2)
	_check(after2 == 1, "L1 second deploy blocked while fairy live (authored Deployed)",
		"L1 REGRESSION: second deploy spawned concurrent fairy: live=%d (want 1)" % after2)

	# L3: free the live fairy (ends Deployed) -> redeploy allowed again.
	# Free directly (fixture): queue_free + drain frames so tree_exited
	# cleanup, if any, runs; then clear cooldown and deploy.
	for c: Node in host.get_children():
		if c.get_script() != null and str(c.get_script().resource_path) == "res://src/player/pickpocket_fairy.gd":
			c.queue_free()
	await process_frame
	await process_frame
	player.set("pickpocket_cooldown", 0.0)
	player.call("_deploy_fairy_now")
	await process_frame
	var after3: int = _count_live_fairies(host)
	print("[dep] after post-free deploy live=", after3)
	_check(after3 == 1, "L3 deploy re-allowed after fairy ends",
		"L3 redeploy wrong: live=%d (want 1)" % after3)

	for c: Node in host.get_children():
		c.queue_free()
	await process_frame
	print("PICKPOCKET_DEPLOYED_GATE SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
