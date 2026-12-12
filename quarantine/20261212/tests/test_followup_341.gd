extends SceneTree
## Regression suite for #341, #343 (items 4-5-6), and #348 (H-H10).
## Run: tools/godot --headless --path game --script res://tests/test_followup_341.gd

var fails: int = 0
var passed: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
		passed += 1
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	root.add_child(arena)

	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	player.global_position = Vector3(0.0, 5.0, 0.0)
	await process_frame

	# (a) #341 #1: Thief Vision enable -> disable -> enable -> disable on a guard
	# in both "thief_vision_highlight" and "guards" must leave no red overlay.
	var guard := MockGuard.new()
	arena.add_child(guard)
	player.set("_manual_vision_active", true)
	player.call("_sync_thief_vision")
	var on1_mat: Material = guard.body_mesh.material_overlay
	player.set("_manual_vision_active", false)
	player.call("_sync_thief_vision")
	var off1_mat: Material = guard.body_mesh.material_overlay
	var off1_meta_ok: bool = not guard.body_mesh.has_meta("_xray_on") and not guard.body_mesh.has_meta("_xray_sil_on")
	player.set("_manual_vision_active", true)
	player.call("_sync_thief_vision")
	var on2_mat: Material = guard.body_mesh.material_overlay
	player.set("_manual_vision_active", false)
	player.call("_sync_thief_vision")
	var off2_mat: Material = guard.body_mesh.material_overlay
	_check(
		on1_mat != null and off1_mat == null and off1_meta_ok and on2_mat != null and off2_mat == null,
		"341.1 Thief Vision enable/disable/enable leaves no stale guard overlay",
		"341.1 Guard overlay leaked: on1=%s off1=%s meta_ok=%s on2=%s off2=%s" % [
			str(on1_mat),
			str(off1_mat),
			str(off1_meta_ok),
			str(on2_mat),
			str(off2_mat),
		]
	)

	# (b) #341 #2: Clue-reader open blocks horizontal movement in _physics_process
	# while preserving gravity, and closing restores movement.
	var hud := MockHud.new()
	arena.add_child(hud)
	hud.clue_open = true
	player.global_position = Vector3(0.0, 5.0, 0.0)
	player.velocity = Vector3(4.0, 0.0, 0.0)
	var can_act_open: bool = bool(player.call("can_act"))
	Input.action_press("move_right")
	player._physics_process(0.05)
	Input.action_release("move_right")
	var vx_while_open: float = player.velocity.x
	var vy_while_open: float = player.velocity.y
	hud.clue_open = false
	var can_act_closed: bool = bool(player.call("can_act"))
	player.velocity = Vector3.ZERO
	Input.action_press("move_right")
	player._physics_process(0.05)
	Input.action_release("move_right")
	var vx_after_close: float = player.velocity.x
	_check(
		not can_act_open and vx_while_open < 4.0 and vy_while_open < 0.0 and can_act_closed and vx_after_close > 0.0,
		"341.2 Clue-reader gate blocks horizontal movement, preserves gravity, and restores on close",
		"341.2 Clue-reader gate failed: can_act_open=%s vx_open=%.3f vy_open=%.3f can_act_closed=%s vx_closed=%.3f" % [
			str(can_act_open),
			vx_while_open,
			vy_while_open,
			str(can_act_closed),
			vx_after_close,
		]
	)

	# (c) #343 #4 & #5: _enter_downed clears interact hold state and calls _end_astral().
	var hold_target := MockHoldTarget.new()
	arena.add_child(hold_target)
	player.set("_interact_hold_ms", 12_345)
	player.set("_interact_hold_sec", 1.5)
	player.set("_hold_target", hold_target)
	player.set("_hold_required_sec", 0.5)
	player.set("interact_hold_progress", 0.8)
	player.set("astral_active", true)
	player.set("astral_ttl", 4.0)
	player.set("_vistara_vision_active", false)
	player.set("_manual_vision_active", false)
	player.call("_sync_thief_vision")
	player.call("_enter_downed")
	var hold_cleared: bool = (
		int(player.get("_interact_hold_ms")) == -1
		and float(player.get("_interact_hold_sec")) < 0.0
		and player.get("_hold_target") == null
		and is_zero_approx(float(player.get("_hold_required_sec")))
		and is_zero_approx(float(player.get("interact_hold_progress")))
	)
	var astral_cleared: bool = (
		(player.get("astral_active") == null or player.get("astral_active") == false)
		and (player.get("astral_ttl") == null or is_zero_approx(float(player.get("astral_ttl"))))
		and not bool(player.get("thief_vision_on"))
	)
	# Also verify independent Vistara vision is preserved when _enter_downed ends astral.
	player.set("is_downed", false)
	player.set("astral_active", true)
	player.set("astral_ttl", 3.0)
	player.set("_vistara_vision_active", true)
	player.call("_sync_thief_vision")
	player.call("_enter_downed")
	var vistara_preserved: bool = (
		(player.get("astral_active") == null or player.get("astral_active") == false)
		and (player.get("astral_ttl") == null or is_zero_approx(float(player.get("astral_ttl"))))
		and bool(player.get("thief_vision_on"))
	)
	# Simulate revival + stale release event: hold_target.interact must not fire.
	player.set("is_downed", false)
	var rel_ev := InputEventAction.new()
	rel_ev.action = "interact"
	rel_ev.pressed = false
	player._unhandled_input(rel_ev)
	_check(
		hold_cleared and astral_cleared and vistara_preserved and hold_target.interact_calls == 0,
		"343.4-5 _enter_downed clears interact hold state and ends astral while preserving Vistara vision",
		"343.4-5 _enter_downed failed: hold_cleared=%s astral_cleared=%s vistara_preserved=%s interact_calls=%d" % [
			str(hold_cleared),
			str(astral_cleared),
			str(vistara_preserved),
			hold_target.interact_calls,
		]
	)

	# (d) #348 H-H10: Dash/dodge overlap determinism.
	player.set("is_downed", false)
	player.set("staggered", false)
	player.set("stagger_active", false)
	player.set("dash_cooldown", 0.0)
	player.set("dodge_cooldown", 0.0)
	player.set("dash_active", false)
	player.set("dodge_active", false)
	player.call("_use_dash")
	var dash_started: bool = bool(player.get("dash_active")) and float(player.get("dash_timer")) > 0.0 and not bool(player.get("dodge_active"))
	player.call("_do_dodge")
	var dodge_overrode_dash: bool = (
		bool(player.get("dodge_active"))
		and float(player.get("dodge_timer")) > 0.0
		and not bool(player.get("dash_active"))
		and is_zero_approx(float(player.get("dash_timer")))
	)
	player.set("dash_cooldown", 0.0)
	player.call("_use_dash")
	var dash_overrode_dodge: bool = (
		bool(player.get("dash_active"))
		and float(player.get("dash_timer")) > 0.0
		and not bool(player.get("dodge_active"))
		and is_zero_approx(float(player.get("dodge_timer")))
	)
	var dash_dur: float = float(ThiefScript.get_script_constant_map().get("DASH_DURATION", 0.25))
	player._physics_process(dash_dur + 0.05)
	var dash_expired: bool = not bool(player.get("dash_active")) and is_zero_approx(float(player.get("dash_timer")))
	_check(
		dash_started and dodge_overrode_dash and dash_overrode_dodge and dash_expired,
		"348.H10 Dash/dodge overlap cancels prior action/timer and expires cleanly",
		"348.H10 Dash/dodge overlap failed: dash_started=%s dodge_overrode=%s dash_overrode=%s dash_expired=%s" % [
			str(dash_started),
			str(dodge_overrode_dash),
			str(dash_overrode_dodge),
			str(dash_expired),
		]
	)

	arena.queue_free()
	await process_frame
	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
		for _a: int in range(8):
			await process_frame
	XrayOverlay.clear_static_caches()
	VfxManager.cleanup_static_caches()
	for _b: int in range(8):
		await process_frame
	print("FOLLOWUP_341_SUMMARY: fails=%d passed=%d" % [fails, passed])
	quit(0 if fails == 0 else 1)


class MockGuard extends Node3D:
	var visual_root: Node3D
	var body_mesh: MeshInstance3D

	func _init() -> void:
		add_to_group("guards")
		add_to_group("thief_vision_highlight")
		visual_root = Node3D.new()
		visual_root.name = "VisualRoot"
		add_child(visual_root)
		body_mesh = MeshInstance3D.new()
		body_mesh.mesh = BoxMesh.new()
		visual_root.add_child(body_mesh)

	func set_xray_highlight(on: bool, _category: String = "") -> void:
		XrayOverlay.set_xray_highlight(visual_root, on, "guard")


class MockHud extends Node:
	var clue_open: bool = false

	func _init() -> void:
		add_to_group("hud")

	func is_clue_reader_open() -> bool:
		return clue_open


class MockHoldTarget extends Node3D:
	var interact_calls: int = 0

	func interact(_actor: Node) -> void:
		interact_calls += 1
