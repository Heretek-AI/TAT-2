extends SceneTree
## Sprint Wave-3 W5 live-playthrough regression (found 2026-12-09):
## Shift is bound to BOTH `sprint` (IA_Movement_Run) and `dodge`
## (IA_Movement_Dodge) in the authored IMC_Character AND in the port's
## project.godot. UE Enhanced Input resolves the double-bind by context;
## Godot fires both, so holding Shift backsteps/dodges first, then sprints.
## Port decision (John, 2026-12-09): tap Shift = dodge, hold Shift = sprint.
## Mouse side-button dodge (authored ThumbMouseButton rows) stays instant.
##
## Contract pinned here (drives the REAL _unhandled_input path):
##  * short tap of the shared key -> dodge fires on release (deferred while held)
##  * hold past DODGE_SPRINT_HOLD_SEC -> no dodge; sprint engages (physics polls)
##  * toggle-mode tap -> dodge on release AND the sprint toggle latches
##    (Case 3; hold-mode release clears sprint, toggle-mode does not)
##
## UNDECIDED LEG (C2-05-30): whether UE suppresses IA_Movement_Run during
## a dodge-tap on the shared key is STILL_UNVERIFIED -- IMC_Character
## binds both actions to LeftShift with Triggers=[] (no context-priority
## evidence), InputTriggerHold 0.2 exists only on
## IA_Ability_Action_Primary_Hold, and no GA_*Sprint*/GA_*Run* asset
## exists in the dumps. This probe therefore pins the PORT's poll
## behaviour honestly (the hold-mode sprint poll engages immediately
## while the shared key is held, Case 1) and does NOT claim UE
## tap==dodge-only. Gating want_sprint on tap-window expiry in
## production awaits that RE.
## Assertions run against a bare player in an empty arena; movement input is
## fed via Input.action_press so _do_dodge's impulse is observable.

const PLAYER_SCRIPT := "res://src/player/thief_character.gd"

var checks: int = 0
var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _key_event(pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_SHIFT
	ev.pressed = pressed
	return ev


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var script: GDScript = load(PLAYER_SCRIPT) as GDScript
	_check(script != null, "thief_character.gd loads")
	if script == null:
		_finish()
		return
	var player: Node3D = script.new() as Node3D
	root.add_child(player)
	await process_frame
	await physics_frame
	# _unhandled_input early-returns unless the run is playing (menu state
	# would swallow every synthetic press); set it like the other suites do.
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
	# Floor so the body is grounded; forward held so dodge/sprint have input.
	var floor_body := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20, 1, 20)
	fcs.shape = box
	fcs.position = Vector3(0, -0.5, 0)
	floor_body.add_child(fcs)
	root.add_child(floor_body)
	player.global_position = Vector3(0, 0.1, 0)
	for i: int in range(5):
		await physics_frame
	Input.action_press("move_forward")

	var hold_v: Variant = player.get("DODGE_SPRINT_HOLD_SEC")
	var window_s: float = float(hold_v) if hold_v != null else 0.25
	_check(window_s > 0.0, "tap/hold window const exists (%.3fs)" % window_s)

	# --- Case 1: short tap -> dodge on release, no sprint latch ---
	# CR457 Minor: a real Shift tap feeds BOTH the dodge and sprint actions
	# (shared key). Press both so the physics sprint poll (thief_character
	# _physics_process reads Input.is_action_pressed("sprint")) is exercised
	# during the tap, not only after the hold window.
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.set("sprint_toggle_mode", false)
	player.set("is_sprinting", false)
	player.set("is_crouching", false)
	player.set("stamina", 260.0)
	Input.action_press("dodge")
	Input.action_press("sprint")
	player.call("_unhandled_input", _key_event(true))
	await process_frame
	await physics_frame
	await physics_frame
	_check(
		not bool(player.get("dodge_active")),
		"tap: dodge deferred while key held (no instant backstep)",
	)
	# CR457 Minor probe-strengthening: the shared Shift key feeds sprint
	# immediately in hold-mode (is_sprinting follows the poll); the tap
	# contract that matters is (a) dodge deferred above, and (b) sprint
	# does NOT latch after a short release (asserted below). Asserting
	# is_sprinting==false mid-tap would pin a discrimination the port
	# does not implement; UE-side suppression is STILL_UNVERIFIED
	# (header UNDECIDED leg), so this asserts the live poll.
	_check(
		bool(player.get("is_sprinting")),
		"tap: sprint poll engages while Shift held (hold-mode, both actions pressed)",
	)
	Input.action_release("dodge")
	Input.action_release("sprint")
	player.call("_unhandled_input", _key_event(false))
	await process_frame
	await physics_frame
	_check(bool(player.get("dodge_active")), "tap: dodge fires on quick release")
	_check(
		not bool(player.get("is_sprinting")),
		"tap: sprint remains off after release",
	)

	# --- Case 2: hold past window -> sprint, no dodge ---
	# Both shared actions are fed from the initial press. Case 1 pinned
	# the poll engaging sprint immediately on the shared key held; past
	# the window the same poll must keep sprint engaged while the dodge
	# window expires with no dodge (tap-vs-hold discrimination rests on
	# dodge defer-vs-expire + release behaviour, not on mid-tap sprint).
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.set("is_sprinting", false)
	player.set("is_crouching", false)
	player.set("stamina", 260.0)
	Input.action_press("dodge")
	Input.action_press("sprint")
	player.call("_unhandled_input", _key_event(true))
	var held: float = 0.0
	while held < window_s + 0.15:
		await physics_frame
		held += 1.0 / 60.0
	_check(not bool(player.get("dodge_active")), "hold: no dodge while Shift held past window")
	_check(bool(player.get("is_sprinting")), "hold: sprint engaged while Shift held past window")
	for i: int in range(3):
		await physics_frame
	_check(bool(player.get("is_sprinting")), "hold: sprint still engaged while Shift held")
	Input.action_release("dodge")
	Input.action_release("sprint")
	player.call("_unhandled_input", _key_event(false))
	await process_frame
	await physics_frame
	_check(not bool(player.get("dodge_active")), "hold: release after window does not dodge")
	_check(not bool(player.get("is_sprinting")), "hold: sprint stops on release")

	# --- Case 3: toggle-mode tap -> dodge on release, sprint latches ---
	# Toggle mode flips _sprint_toggled on the press event instead of
	# polling the held key: a shared-key tap fires the dodge on release
	# AND leaves sprint latched while moving (contrast Case 1 hold-mode
	# release -> sprint off). Pins live poll behaviour only; UE toggle
	# arbitration is part of the header UNDECIDED leg.
	# apply_saved_settings() re-reads sprint_toggle from
	# SaveSystem.data.settings every physics tick and overwrites a
	# direct sprint_toggle_mode set, so flip the source setting
	# (restored below) instead of only the player var.
	var save_sys: Node = root.get_node_or_null("/root/SaveSystem")
	var saved_toggle: Variant = null
	if save_sys != null:
		var data_v: Variant = save_sys.get("data")
		if data_v is Dictionary:
			var settings_v: Variant = (data_v as Dictionary).get("settings", {})
			if settings_v is Dictionary:
				saved_toggle = (settings_v as Dictionary).get("sprint_toggle", false)
				(settings_v as Dictionary)["sprint_toggle"] = true
	player.set("sprint_toggle_mode", true)
	player.set("_sprint_toggled", false)
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.set("is_sprinting", false)
	player.set("is_crouching", false)
	player.set("stamina", 260.0)
	Input.action_press("dodge")
	Input.action_press("sprint")
	player.call("_unhandled_input", _key_event(true))
	await process_frame
	await physics_frame
	await physics_frame
	_check(not bool(player.get("dodge_active")), "toggle tap: dodge deferred while key held")
	_check(bool(player.get("is_sprinting")), "toggle tap: sprint latched by press while held")
	Input.action_release("dodge")
	Input.action_release("sprint")
	player.call("_unhandled_input", _key_event(false))
	await process_frame
	await physics_frame
	_check(bool(player.get("dodge_active")), "toggle tap: dodge fires on quick release")
	_check(
		bool(player.get("is_sprinting")),
		"toggle tap: sprint stays latched after release (toggle, not poll)",
	)
	player.set("sprint_toggle_mode", false)
	player.set("_sprint_toggled", false)
	player.set("is_sprinting", false)
	if save_sys != null and saved_toggle != null:
		var data_v2: Variant = save_sys.get("data")
		if data_v2 is Dictionary:
			var settings_v2: Variant = (data_v2 as Dictionary).get("settings", {})
			if settings_v2 is Dictionary:
				(settings_v2 as Dictionary)["sprint_toggle"] = saved_toggle

	player.queue_free()
	floor_body.queue_free()
	_finish()


func _finish() -> void:
	print("PROBE_SHIFT_TAP_HOLD_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
