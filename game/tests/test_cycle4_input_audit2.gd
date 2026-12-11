extends SceneTree
## Cycle-4 audit2 (B2 input) fix pins. Each leg drives the REAL code paths with
## synthetic events / Input.action_press, in the style of test_input.gd and
## probe_shift_tap_hold.gd.
##
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_input_audit2.gd
##
## Prints `INPUT_AUDIT2_SUMMARY: fails=<N>` and exits non-zero on failure.

var _fails: int = 0
var _checks: int = 0
var _player: Node = null
var _gs: Node = null


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("PASS: " + what)
	else:
		_fails += 1
		printerr("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _key(code: int, pressed: bool, echo: bool = false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	ev.echo = echo
	return ev


func _run() -> void:
	await process_frame
	_gs = get_root().get_node_or_null("GameState")
	if _gs != null:
		_gs.set("state", "playing")
	# Headless joypad note_event is a no-op without this opt-in (existing pattern).
	InputGlyphs.set_headless_joypad_events(true)
	await _leg_echo()
	await _leg_settings_device()
	await _leg_chord()
	await _leg_move_curve()
	await _leg_edge_boost()
	await _leg_focus()
	await _leg_glyphs()
	await _leg_consumers()
	InputGlyphs.set_headless_joypad_events(false)
	print("INPUT_AUDIT2_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)


func _make_player() -> Node:
	var script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var p: Node = script.new() as Node
	get_root().add_child(p)
	await process_frame
	await physics_frame
	return p


# ---------------------------------------------------------------------------
# B2-20: OS key-echo must not re-fire toggle/edge handlers.
# ---------------------------------------------------------------------------


func _leg_echo() -> void:
	var p: Node = await _make_player()
	# Crouch: real press toggles once; echo presses must not toggle back.
	# (One echo only: a second echo would mask a re-flip by parity.)
	p.call("_unhandled_input", _key(KEY_CTRL, true))
	var after_first: bool = bool(p.get("is_crouching"))
	p.call("_unhandled_input", _key(KEY_CTRL, true, true))
	_expect(after_first and bool(p.get("is_crouching")) == after_first,
		"B2-20 echo: held Ctrl (echo repeat) toggles crouch exactly once (first=%s now=%s)"
		% [str(after_first), str(bool(p.get("is_crouching")))])

	# Sprint toggle: echo repeats must not flip parity.
	p.set("sprint_toggle_mode", true)
	p.set("_sprint_toggled", false)
	p.call("_unhandled_input", _key(KEY_SHIFT, true))
	var t1: bool = bool(p.get("_sprint_toggled"))
	p.call("_unhandled_input", _key(KEY_SHIFT, true, true))
	_expect(t1 and bool(p.get("_sprint_toggled")) == t1,
		"B2-20 echo: Shift echo does not re-flip the sprint toggle")

	# Dodge: an echo press must not reset the tap window. Expire the window
	# first (as if held past DODGE_SPRINT_HOLD_SEC), then feed an echo; the
	# release must NOT dodge (window already belonged to sprint).
	p.set("dodge_cooldown", 0.0)
	p.set("dodge_active", false)
	# Fixture: window already expired (elapsed past the hold window). A
	# non-echo press would reset (elapsed=0, expired=false); an echo must not.
	p.set("_dodge_tap_elapsed", 0.26)
	p.set("_dodge_tap_expired", true)
	p.call("_unhandled_input", _key(KEY_SHIFT, true, true))
	var elapsed_after_echo: float = float(p.get("_dodge_tap_elapsed"))
	_expect(is_equal_approx(elapsed_after_echo, 0.26) and bool(p.get("_dodge_tap_expired")),
		"B2-20 echo: Shift echo does not reset the dodge tap window (elapsed=%s)" % str(elapsed_after_echo))
	p.call("_unhandled_input", _key(KEY_SHIFT, false))
	_expect(not bool(p.get("dodge_active")),
		"B2-20 echo: long Shift hold released after echo does not fire dodge")
	p.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# B2-11(glyph): Settings controls-device syncs from hardware on open and
# restores the global glyph device on close.
# ---------------------------------------------------------------------------


func _leg_settings_device() -> void:
	var ui: CanvasLayer = (load("res://src/ui/settings_ui.gd") as GDScript).new() as CanvasLayer
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	get_root().add_child(ui)
	await process_frame
	ui.call("open_settings")
	await process_frame
	_expect(str(ui.get("_controls_device")) == InputGlyphs.DEVICE_PAD,
		"B2-11g: settings opens on the real hardware device (pad), not fresh KB")
	ui.call("_toggle_controls_device")
	_expect(str(ui.get("_controls_device")) == InputGlyphs.DEVICE_KB
			and InputGlyphs.current_device() == InputGlyphs.DEVICE_KB,
		"B2-11g: manual device toggle still works inside settings")
	ui.call("close_settings")
	await process_frame
	_expect(InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD,
		"B2-11g: closing settings restores the hardware glyph device (no leak)")
	if is_instance_valid(ui):
		ui.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# B2-06/B2-28: LB chord gates only the authored PAD rows; the authored
# Hold(0.2) on IA_ControllerLeftShoulder is honoured before the chord engages.
# ---------------------------------------------------------------------------


func _leg_chord() -> void:
	var ctx: Node = get_root().get_node_or_null("InputContext")
	_expect(ctx != null, "B2-06: InputContext autoload present")
	if ctx == null:
		return
	# KB lean (Q/E) must survive while LB is up: the chord constrains only the
	# pad rows. Drive the real per-frame tick.
	Input.action_press("lean_left")
	ctx.call("_tick_chords", 0.016)
	_expect(Input.is_action_pressed("lean_left"),
		"B2-06: kb lean_left is not released by chord gating while LB is up")
	Input.action_release("lean_left")
	# Hold(0.2): a fresh LB press must not engage the chord instantly.
	Input.action_release("input_chord_lb")
	Input.action_press("input_chord_lb")
	ctx.call("_tick_chords", 0.016)
	_expect(ctx.get("_lb_chord_engaged") != null and not bool(ctx.get("_lb_chord_engaged")),
		"B2-28: LB chord does not engage on the first frame (authored Hold 0.2)")
	# After the hold time the chord engages and pad look/move are suppressed.
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 250:
		await process_frame
	ctx.call("_tick_chords", 0.016)
	_expect(ctx.get("_lb_chord_engaged") != null and bool(ctx.get("_lb_chord_engaged")),
		"B2-28: LB chord engages after the authored 0.2 s hold")
	Input.action_release("input_chord_lb")
	ctx.call("_tick_chords", 0.016)


# ---------------------------------------------------------------------------
# B2-22: authored Curve_GamepadMoveThumbstickResponse applied to pad move.
# ---------------------------------------------------------------------------


func _leg_move_curve() -> void:
	var ia: RefCounted = InputActions.new()
	_expect(ia.has_method("gamepad_move_response"),
		"B2-22: InputActions exposes the authored move response curve reader")
	if not ia.has_method("gamepad_move_response"):
		return
	_expect(is_equal_approx(float(ia.call("gamepad_move_response", 0.0)), 0.0),
		"B2-22: curve(0) = authored 0.0")
	_expect(is_equal_approx(float(ia.call("gamepad_move_response", 0.25)), 0.1),
		"B2-22: curve(0.25) = authored 0.1")
	_expect(is_equal_approx(float(ia.call("gamepad_move_response", 0.5)), 0.2),
		"B2-22: curve(0.5) = authored 0.2 (strong mid-range dampening)")
	_expect(is_equal_approx(float(ia.call("gamepad_move_response", 1.0)), 1.0),
		"B2-22: curve(1) = authored 1.0")
	# The curve must actually shape the consumer vector: a half-deflected
	# stick produces a much smaller wish than raw input.
	var p: Node = await _make_player()
	var shaped: Vector2 = p.call("shaped_move_input", Vector2(0.5, 0.0), true) as Vector2
	_expect(shaped.length() < 0.35,
		"B2-22: pad move consumer applies the curve (0.5 stick -> %s)" % str(snappedf(shaped.length(), 0.01)))
	var kb: Vector2 = p.call("shaped_move_input", Vector2(0.5, 0.0), false) as Vector2
	_expect(is_equal_approx(kb.length(), 0.5),
		"B2-22: keyboard move is untouched by the pad curve")
	p.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# B2-23: the edge-boost reader has a live consumer in the gamepad look tick.
# ---------------------------------------------------------------------------


func _leg_edge_boost() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	_expect(src.contains("gamepad_look_edge_boost(") and src.contains("_pad_look_edge_seconds"),
		"B2-23: _tick_gamepad_look consumes gamepad_look_edge_boost with edge-time state")


# ---------------------------------------------------------------------------
# B2-21: desktop focus loss releases held actions (no frozen sprint/crank).
# ---------------------------------------------------------------------------


func _leg_focus() -> void:
	var ctx: Node = get_root().get_node_or_null("InputContext")
	_expect(ctx != null, "B2-21: InputContext autoload present")
	if ctx == null:
		return
	Input.action_press("move_forward")
	Input.action_press("primary_action")
	_expect(Input.is_action_pressed("move_forward") and Input.is_action_pressed("primary_action"),
		"B2-21: fixture holds move+primary")
	ctx.call("on_focus_lost")
	_expect(not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("primary_action"),
		"B2-21: focus loss releases held gameplay actions (no stuck keys)")
	# The HUD desktop focus-out path must route here (release-all); mobile
	# additionally pauses (unchanged). Source-pin the desktop branch.
	var hud_src: String = FileAccess.get_file_as_string("res://src/ui/hud.gd")
	_expect(hud_src.contains("on_focus_lost"),
		"B2-21: HUD focus-out calls the release-all path on desktop too")


# ---------------------------------------------------------------------------
# P2 glyph tail: signed-axis icons, literal [] on unbound, KBM glyphs,
# localized rebind labels.
# ---------------------------------------------------------------------------


func _leg_glyphs() -> void:
	# Signed axis keys reverse-map to the unsigned authored DT rows.
	_expect(InputGlyphs.icon_name("look_gamepad", "pad") == "S_Controller_Gamepad_AnalogStick_Right",
		"B2-10g: signed-axis look resolves the authored AnalogStick sprite")
	_expect(InputGlyphs.icon_texture("look_gamepad", "pad") != null,
		"B2-10g: signed-axis look resolves a texture")
	# Unbound-on-device never prints a literal empty keycap.
	_expect(InputGlyphs.bracket("jump", "touch") == "" and InputGlyphs.prompt("jump", "JUMP", "touch") == "JUMP",
		"B2-12g: unbound keycap hides instead of printing []")
	# KBM glyph path is live: text fallback exists and the badge shows on KB.
	_expect(InputGlyphs.icon_texture("interact", "kb") != null,
		"B2-13g: KBM glyph texture resolves for kb interact")
	var hud_src: String = FileAccess.get_file_as_string("res://src/ui/hud.gd")
	_expect(not hud_src.contains("show_badge and tex != null") or hud_src.contains("icon_texture(\"interact\")"),
		"B2-13g: HUD den badge no longer hard-gates KBM glyphs off")
	# Localized rebind labels route through the locale bridge.
	_expect(InputGlyphs.action_label("move_forward") != "",
		"B2-17g: action_label returns a label")
	var glyph_src: String = FileAccess.get_file_as_string("res://src/ui/input_glyphs.gd")
	_expect(glyph_src.contains("ST_Settings_Input") and (glyph_src.contains("UIStrings") or glyph_src.contains("Loc")),
		"B2-17g: action_label routes through the localization bridge")


# ---------------------------------------------------------------------------
# B2-03 + B2-07: consumer-less actions are unbound with evidence; wired
# actions gain real consumers; context priority is spec'd in code.
# ---------------------------------------------------------------------------


func _leg_consumers() -> void:
	var unbound: Array[String] = [
		"attack", "block", "ranged_attack", "ranged_reload", "traversal",
		"melee_toggle", "mission_panel", "display_input_cycle", "display_input_debug",
		"secondary_interact",
	]
	for id: String in unbound:
		_expect(not InputActions.ids().has(id),
			"B2-03: %s unbound (no granted-set consumer in dumps)" % id)
		_expect(InputActions.row_for(id).is_empty() or str(InputActions.row_for(id).get("id", "")) == "",
			"B2-03: %s has no live owner row" % id)
	# Wired consumers exist and are reachable.
	_expect(InputActions.ids().has("tool_select_next") and InputActions.ids().has("tool_select_prev"),
		"B2-03: tool_select_next/prev stay bound (GA_CycleEquippedTool in granted set)")
	_expect(InputActions.ids().has("crouch_hold"),
		"B2-26: crouch_hold stays bound (GA_Traversal_CrouchHold in granted set)")
	# Context priorities from the dumps are recorded (collision-safe subset).
	var prio: Dictionary = {}
	var ia_obj: RefCounted = InputActions.new()
	if ia_obj.get("CONTEXT_PRIORITIES") is Dictionary:
		prio = ia_obj.get("CONTEXT_PRIORITIES") as Dictionary
	_expect(prio.get("IMC_Radial", -1) == 90
			and prio.get("IMC_Character", -1) == 0
			and prio.get("IMC_Character_ClimbTest", -1) == 1
			and prio.get("IMC_MapTool", -1) == 1,
		"B2-07: authored context priorities recorded (Default 0 / Items 1 / Blueprint_0 90)")
	var ctx_src: String = FileAccess.get_file_as_string("res://src/core/input_context.gd")
	_expect(ctx_src.contains("CONTEXT_PRIORITY") or ctx_src.contains("context_priority"),
		"B2-07: InputContext documents the priority subset it enforces")
	# Streaming priority: the 0.5 s HUD scan must not leave a stale modal for
	# half a second; the scan interval is tightened or the sync is event-driven.
	_expect(float(InputContext.HUD_SCAN_INTERVAL) <= 0.1,
		"B2-07: modal sync interval tightened (was 0.5 s stale window)")
