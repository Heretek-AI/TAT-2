extends SceneTree
## Bug-hunt M07 verification suite (#375, #376, #377, #378, #386).
##
## Covers:
##   1. #375: Settings LB/RB (tab_prev/tab_next) switch tabs from joypad
##      button events, not only InputEventKey.
##   2. #376: mobile Controls tab builds exactly ONE Touch Look slider
##      (MobileProfile forced on), not one per binding row.
##   3. #377: contract_order 0 on the FTUE map is not treated as the Den hub:
##      the single _is_den_hub() predicate drives hotbar/health/stealth
##      visibility, and the literal gating expression survives only inside it.
##   4. #378: ESC/ui_cancel inside the Mission Start Letter and the Ping
##      Radial stamps _pause_consumed_frame so the same frame's pause poll
##      cannot open the Pause Menu; pad A/B close/confirm; the letter
##      continue glyph and the radial follow device_changed.
##   5. #386: Wardrobe LB/RB cycle thief, X activates the focused button, B
##      backs out, glyphs follow device_changed; Prep LB/RB cycle the mission
##      selector, X is READY, B is BACK, glyphs follow device_changed, and the
##      card panel min width fits the 468 wrap inside its 12px margins.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_bughunt_m07_ui_gamepad_ftue.gd

const SETTINGS_SCRIPT := "res://src/ui/settings_ui.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const WARDROBE_SCRIPT := "res://src/ui/wardrobe_ui.gd"
const PREP_SCRIPT := "res://src/ui/mission_prep_ui.gd"
const PING_SCRIPT := "res://src/ui/ping_radial_ui.gd"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const MobileProfile := preload("res://src/core/mobile_profile.gd")

var fails: int = 0
var checks: int = 0
var _gs: Node = null


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _joypad_button(button: int, pressed: bool = true) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	ev.pressed = pressed
	return ev


func _key_event(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	return ev


func _count_labels_with_text(node: Node, text: String) -> int:
	var n: int = 0
	if node is Label and (node as Label).text == text:
		n += 1
	for ch: Node in node.get_children():
		n += _count_labels_with_text(ch, text)
	return n


func _run() -> void:
	_gs = get_root().get_node_or_null("GameState")
	_check(_gs != null, "GameState autoload present", "GameState autoload missing")
	if _gs == null:
		print("M07_SUMMARY: fails=", fails)
		quit(1)
		return
	await _test_settings_tabs_and_touch()
	await _test_ftue_hub_predicate()
	await _test_letter_and_ping_esc_gamepad()
	await _test_wardrobe_gamepad()
	await _test_prep_gamepad_and_card_width()
	# Isolation: restore shared static state for suites that run after us.
	MobileProfile.set_force_mobile(false)
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	print("M07_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)


## #375 + #376.
func _test_settings_tabs_and_touch() -> void:
	var settings_script: GDScript = load(SETTINGS_SCRIPT) as GDScript
	_check(settings_script != null, "settings script loads", "settings script failed to load")
	if settings_script == null:
		return
	InputGlyphs.ensure_tab_actions()
	# --- #375: LB/RB joypad events switch tabs.
	var settings: Node = settings_script.new()
	get_root().add_child(settings)
	await process_frame
	await process_frame
	settings.set("visible", true)
	settings.call("switch_tab", 0)
	var idx: int = int(settings.get("_tab_idx"))
	settings.call("_unhandled_input", _joypad_button(JOY_BUTTON_RIGHT_SHOULDER))
	_check(
		int(settings.get("_tab_idx")) == idx + 1,
		"#375 RB joypad switches tab next",
		"#375 RB joypad did not switch tab (idx=%d)" % int(settings.get("_tab_idx")),
	)
	settings.call("_unhandled_input", _joypad_button(JOY_BUTTON_LEFT_SHOULDER))
	_check(
		int(settings.get("_tab_idx")) == idx,
		"#375 LB joypad switches tab prev",
		"#375 LB joypad did not switch tab back (idx=%d)" % int(settings.get("_tab_idx")),
	)
	settings.queue_free()
	await process_frame
	# --- #376: exactly one Touch Look slider on the forced-mobile Controls tab.
	MobileProfile.set_force_mobile(true)
	var mobile_settings: Node = settings_script.new()
	get_root().add_child(mobile_settings)
	await process_frame
	await process_frame
	var touch_text: String = UIStringsScript.loc("Touch Look")
	var slider_count: int = _count_labels_with_text(mobile_settings, touch_text)
	_check(
		slider_count == 1,
		"#376 exactly one Touch Look slider (n=%d)" % slider_count,
		"#376 Touch Look slider count=%d, want 1" % slider_count,
	)
	mobile_settings.queue_free()
	MobileProfile.set_force_mobile(false)
	await process_frame


## #377: FTUE (order 0, map_id "ftue") is not the Den hub.
func _test_ftue_hub_predicate() -> void:
	var hud_text: String = FileAccess.get_file_as_string(HUD_SCRIPT)
	var gate_count: int = hud_text.count("active_contract_order <= 1")
	_check(
		gate_count == 1,
		"#377 hub gate lives in one predicate (count=%d)" % gate_count,
		"#377 raw order<=1 gates=%d, want 1" % gate_count,
	)
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	_check(hud_script != null, "hud script loads", "hud script failed to load")
	if hud_script == null:
		return
	_gs.set("active_contract_order", 0)
	_gs.set("active_map_id", "ftue")
	var hud: Node = hud_script.new()
	get_root().add_child(hud)
	await process_frame
	await process_frame
	var has_pred: bool = hud.has_method("_is_den_hub")
	_check(
		has_pred and bool(hud.call("_is_den_hub")) == false,
		"#377 FTUE order 0 is not den hub",
		"#377 FTUE order 0 still treated as den hub",
	)
	var stealth: Variant = hud.get("_stealth_holder")
	_check(
		stealth is CanvasItem and (stealth as CanvasItem).visible,
		"#377 FTUE stealth gem visible at build",
		"#377 FTUE stealth gem hidden at build",
	)
	var hp: Variant = hud.get("_hp_container")
	_check(
		hp is CanvasItem and (hp as CanvasItem).visible,
		"#377 FTUE health bar visible at build",
		"#377 FTUE health bar hidden at build",
	)
	# Den hub semantics preserved: order 0 on the den map is still the hub.
	_gs.set("active_map_id", "thieves_den")
	_check(
		has_pred and bool(hud.call("_is_den_hub")) == true,
		"#377 den order 0 stays hub",
		"#377 den order 0 no longer hub",
	)
	hud.queue_free()
	_gs.set("active_contract_order", 2)
	_gs.set("active_map_id", "old_manor")
	await process_frame


## #378: letter/ping ESC consumption + pad A/B + glyph refresh.
func _test_letter_and_ping_esc_gamepad() -> void:
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	if hud_script == null:
		_check(false, "hud loads for #378", "hud script failed to load")
		return
	_gs.set("state", "menu")
	var hud: Node = hud_script.new()
	get_root().add_child(hud)
	await process_frame
	await process_frame
	# --- Letter: ESC closes AND stamps the pause-consumed frame.
	hud.call("show_mission_letter", "Esteemed Colleague -", "Body text")
	_check(
		bool(hud.call("is_mission_letter_open")),
		"#378 letter opens",
		"#378 letter did not open",
	)
	hud.call("_input", _key_event(KEY_ESCAPE))
	_check(
		not bool(hud.call("is_mission_letter_open")),
		"#378 letter ESC closes letter",
		"#378 letter ESC did not close",
	)
	_check(
		int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames(),
		"#378 letter ESC stamps pause-consumed frame",
		"#378 letter ESC left stamp=%d frame=%d" % [
			int(hud.get("_pause_consumed_frame")),
			Engine.get_process_frames(),
		],
	)
	Input.action_press("pause")
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(
		not paused,
		"#378 letter ESC does not leak into Pause Menu",
		"#378 letter ESC opened the Pause Menu",
	)
	paused = false
	# --- Letter: pad A confirms/closes, pad B cancels/closes (+stamp).
	hud.call("show_mission_letter", "Esteemed Colleague -", "Body text")
	hud.call("_input", _joypad_button(JOY_BUTTON_A))
	_check(
		not bool(hud.call("is_mission_letter_open")),
		"#378 letter pad A closes",
		"#378 letter pad A did not close",
	)
	hud.call("show_mission_letter", "Esteemed Colleague -", "Body text")
	hud.call("_input", _joypad_button(JOY_BUTTON_B))
	_check(
		not bool(hud.call("is_mission_letter_open")),
		"#378 letter pad B closes",
		"#378 letter pad B did not close",
	)
	_check(
		int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames(),
		"#378 letter pad B stamps pause-consumed frame",
		"#378 letter pad B left stamp=%d" % int(hud.get("_pause_consumed_frame")),
	)
	# --- Letter continue glyph follows a device swap.
	var cont_btn: Variant = hud.get("_letter_continue_btn")
	_check(
		cont_btn != null,
		"#378 letter continue button retained for glyph refresh",
		"#378 letter continue button not retained",
	)
	if cont_btn is Button:
		var kb_text: String = (cont_btn as Button).text
		InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
		hud.call("_on_input_device_changed", InputGlyphs.DEVICE_PAD)
		_check(
			(cont_btn as Button).text != kb_text,
			"#378 letter continue glyph refreshes on pad swap",
			"#378 letter continue glyph stale after pad swap",
		)
		InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
		hud.call("_on_input_device_changed", InputGlyphs.DEVICE_KB)
	# --- Ping radial: ESC closes + stamps, pad B cancels, pad A commits.
	hud.call("open_ping_radial")
	_check(
		bool(hud.call("is_ping_radial_open")),
		"#378 ping radial opens",
		"#378 ping radial did not open",
	)
	hud.call("_input", _key_event(KEY_ESCAPE))
	_check(
		not bool(hud.call("is_ping_radial_open")),
		"#378 ping ESC closes radial",
		"#378 ping ESC did not close",
	)
	_check(
		int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames(),
		"#378 ping ESC stamps pause-consumed frame",
		"#378 ping ESC left stamp=%d" % int(hud.get("_pause_consumed_frame")),
	)
	Input.action_press("pause")
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(
		not paused,
		"#378 ping ESC does not leak into Pause Menu",
		"#378 ping ESC opened the Pause Menu",
	)
	paused = false
	hud.call("open_ping_radial")
	var pings_before: int = (hud.call("get_active_pings") as Array).size()
	hud.call("_input", _joypad_button(JOY_BUTTON_A))
	_check(
		not bool(hud.call("is_ping_radial_open")),
		"#378 ping pad A closes radial",
		"#378 ping pad A did not close",
	)
	_check(
		(hud.call("get_active_pings") as Array).size() == pings_before + 1,
		"#378 ping pad A commits the ping",
		"#378 ping pad A did not commit",
	)
	hud.call("open_ping_radial")
	hud.call("_input", _joypad_button(JOY_BUTTON_B))
	_check(
		not bool(hud.call("is_ping_radial_open")),
		"#378 ping pad B cancels radial",
		"#378 ping pad B did not close",
	)
	# --- PingRadialUI itself tracks device_changed.
	var ping_script: GDScript = load(PING_SCRIPT) as GDScript
	if ping_script != null:
		var radial: Node = ping_script.new()
		get_root().add_child(radial)
		await process_frame
		_check(
			radial.has_method("_on_input_device_changed"),
			"#378 PingRadialUI handles device_changed",
			"#378 PingRadialUI has no device_changed handler",
		)
		radial.queue_free()
		await process_frame
	hud.queue_free()
	await process_frame


## #386 wardrobe slice.
func _test_wardrobe_gamepad() -> void:
	var wardrobe_script: GDScript = load(WARDROBE_SCRIPT) as GDScript
	_check(wardrobe_script != null, "wardrobe script loads", "wardrobe script failed to load")
	if wardrobe_script == null:
		return
	InputGlyphs.ensure_tab_actions()
	var wardrobe: Node = wardrobe_script.new()
	get_root().add_child(wardrobe)
	await process_frame
	await process_frame
	wardrobe.set("visible", true)
	var thief_before: String = str(wardrobe.get("_thief_id"))
	wardrobe.call("_unhandled_input", _joypad_button(JOY_BUTTON_LEFT_SHOULDER))
	var hint_lbl: Variant = wardrobe.get("_hint_lbl")
	var hint_text: String = str((hint_lbl as Label).text).to_lower() if hint_lbl is Label else ""
	_check(
		str(wardrobe.get("_thief_id")) != thief_before or hint_text.contains("locked"),
		"#386 wardrobe LB cycles thief",
		"#386 wardrobe LB did nothing (thief=%s hint='%s')" % [
			str(wardrobe.get("_thief_id")),
			hint_text,
		],
	)
	# X activates the focused slot button.
	var slot_btns: Variant = wardrobe.get("_slot_btns")
	if slot_btns is Array and (slot_btns as Array).size() > 2 and (slot_btns as Array)[2] is Button:
		((slot_btns as Array)[2] as Button).grab_focus()
		await process_frame
		wardrobe.call("_unhandled_input", _joypad_button(JOY_BUTTON_X))
		_check(
			int(wardrobe.get("_slot_index")) == 2,
			"#386 wardrobe X activates focused slot",
			"#386 wardrobe X slot_index=%d, want 2" % int(wardrobe.get("_slot_index")),
		)
	else:
		_check(false, "#386 wardrobe slot buttons exist", "#386 wardrobe slot buttons missing")
	# Glyphs follow a device swap.
	var prev_btn: Variant = wardrobe.get("_thief_prev_btn")
	_check(
		prev_btn is Button,
		"#386 wardrobe prev-thief button retained",
		"#386 wardrobe prev button not retained",
	)
	if prev_btn is Button:
		var kb_text: String = (prev_btn as Button).text
		InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
		wardrobe.call("_on_input_device_changed", InputGlyphs.DEVICE_PAD)
		_check(
			(prev_btn as Button).text != kb_text,
			"#386 wardrobe glyphs refresh on pad swap",
			"#386 wardrobe glyphs stale after pad swap",
		)
		InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
		wardrobe.call("_on_input_device_changed", InputGlyphs.DEVICE_KB)
	# B backs out (closed emitted, panel hidden).
	var closed_seen: Array[bool] = [false]
	wardrobe.connect("closed", func() -> void: closed_seen[0] = true)
	wardrobe.call("_unhandled_input", _joypad_button(JOY_BUTTON_B))
	_check(
		closed_seen[0] and not bool(wardrobe.get("visible")),
		"#386 wardrobe B backs out",
		"#386 wardrobe B did not close",
	)
	wardrobe.queue_free()
	await process_frame


## #386 prep slice + card width.
func _test_prep_gamepad_and_card_width() -> void:
	var prep_script: GDScript = load(PREP_SCRIPT) as GDScript
	_check(prep_script != null, "prep script loads", "prep script failed to load")
	if prep_script == null:
		return
	InputGlyphs.ensure_tab_actions()
	var prep: Node = prep_script.new()
	get_root().add_child(prep)
	await process_frame
	await process_frame
	# Card width: panel min must fit wrap + the 12px style margins both sides.
	var panel: PanelContainer = prep.call("_make_card", "H", "T", "B") as PanelContainer
	var wrap_w: float = float(prep.get("CARD_BODY_WRAP_WIDTH"))
	_check(
		panel.custom_minimum_size.x >= wrap_w + 24.0,
		"#386 prep card fits wrap width (panel=%f wrap=%f)" % [panel.custom_minimum_size.x, wrap_w],
		"#386 prep card panel=%f < wrap=%f + 24 margins" % [panel.custom_minimum_size.x, wrap_w],
	)
	panel.queue_free()
	prep.call("open_prep", "old_manor", 1, "Solo", 1, false, "")
	await process_frame
	var rows: Array = prep.get("_mission_rows") as Array
	var idx_before: int = int(prep.get("_selected_mission_idx"))
	prep.call("_unhandled_input", _joypad_button(JOY_BUTTON_RIGHT_SHOULDER))
	var idx_after_rb: int = int(prep.get("_selected_mission_idx"))
	_check(
		rows.size() > 1 and idx_after_rb != idx_before,
		"#386 prep RB cycles mission",
		"#386 prep RB idx %d -> %d (rows=%d)" % [idx_before, idx_after_rb, rows.size()],
	)
	prep.call("_unhandled_input", _joypad_button(JOY_BUTTON_LEFT_SHOULDER))
	_check(
		int(prep.get("_selected_mission_idx")) == idx_before,
		"#386 prep LB cycles mission back",
		"#386 prep LB idx=%d, want %d" % [int(prep.get("_selected_mission_idx")), idx_before],
	)
	# X is READY (starts the countdown), B is BACK (closes).
	prep.call("_unhandled_input", _joypad_button(JOY_BUTTON_X))
	_check(
		bool(prep.get("_countdown_running")),
		"#386 prep X starts READY countdown",
		"#386 prep X did not start countdown",
	)
	var closed_seen: Array[bool] = [false]
	prep.connect("closed", func() -> void: closed_seen[0] = true)
	prep.call("_unhandled_input", _joypad_button(JOY_BUTTON_B))
	_check(closed_seen[0], "#386 prep B backs out", "#386 prep B did not close")
	# Glyphs follow a device swap (back button built once at _build_all).
	var back_btn: Variant = prep.get("_back_btn")
	_check(
		back_btn is Button,
		"#386 prep back button retained",
		"#386 prep back button not retained",
	)
	if back_btn is Button:
		var kb_text: String = (back_btn as Button).text
		InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
		prep.call("_on_input_device_changed", InputGlyphs.DEVICE_PAD)
		_check(
			(back_btn as Button).text != kb_text,
			"#386 prep glyphs refresh on pad swap",
			"#386 prep glyphs stale after pad swap",
		)
		InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
		prep.call("_on_input_device_changed", InputGlyphs.DEVICE_KB)
	prep.queue_free()
	await process_frame
