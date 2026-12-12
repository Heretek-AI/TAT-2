extends SceneTree
## Native UI recovery (UI/HUD lane) — pins authored rules not covered by
## probe_p5_ui (which stays at 54 PASS):
##   NUI1  main menu exposes the authored BP_GetDesiredFocusTarget model
##         (first visible child of the authored ButtonsBox order).
##   NUI2  hotbar keycaps follow the BOUND tool_N action glyph
##         (BPUI_HotbarItemInput / IA_Ability03..06), not a hardcoded digit:
##         rebinding tool_1 to KEY_9 must repaint the slot-1 keycap "9".
##   NUI4  Map/Ping hint badges hide (never an empty padded box) when their
##         action is unbound on the active device or the device is touch
##         (B2-12g / prompt() correct pattern, input_glyphs.gd:211-214);
##         the MAP / [HOLD] PING MENU verb labels stay visible.
##   NUI3  compass POIs beyond the 85deg cone edge-clamp to the strip edge
##         instead of dropping (audit 02 row 499 fix directive).
## Every check prints PASS/FAIL; summary one line:
##   NUI PASS checks=N / NUI FAIL checks=N fails=M

const HUD_PATH: String = "res://src/ui/hud.gd"
const MENU_PATH: String = "res://src/ui/main_menu.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _finish() -> void:
	if fails == 0:
		print("NUI PASS checks=", checks, " fails=0")
	else:
		print("NUI FAIL checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	await process_frame

	# --- NUI1: authored desired-focus-target API on the main menu ---------
	var menu_src: String = FileAccess.get_file_as_string(MENU_PATH)
	_check(menu_src.find("func desired_focus_target") >= 0
			and menu_src.find("BP_GetDesiredFocusTarget") >= 0,
		"NUI1 main_menu implements BP_GetDesiredFocusTarget (first visible ButtonsBox child)",
		"NUI1 no desired_focus_target / BP_GetDesiredFocusTarget in main_menu.gd")

	# --- NUI2: hotbar keycaps follow the bound action ----------------------
	var hud_scr: GDScript = load(HUD_PATH) as GDScript
	var hud: CanvasLayer = hud_scr.new() as CanvasLayer
	root.add_child(hud)
	await _wait(3)
	var key_lbls: Array = hud.get("_slot_key_lbls") as Array
	_check(key_lbls.size() == 4,
		"NUI2a hotbar builds four slot keycap labels",
		"NUI2a keycap labels=%d" % key_lbls.size())
	var slot1: Label = key_lbls[0] as Label if key_lbls.size() > 0 else null
	# Default bindings: tool_1 == KEY_1, so the live glyph reads "1".
	_check(slot1 != null and slot1.text == "1",
		"NUI2b slot-1 keycap reads the bound tool_1 glyph (1)",
		"NUI2b slot-1 keycap='%s'" % (slot1.text if slot1 != null else "<null>"))
	# Rebind tool_1 -> KEY_9: the authored InputActionIcon re-renders.
	var saved_events: Array[InputEvent] = InputMap.action_get_events("tool_1").duplicate()
	var ev9 := InputEventKey.new()
	ev9.physical_keycode = KEY_9
	InputMap.action_erase_events("tool_1")
	InputMap.action_add_event("tool_1", ev9)
	hud.call("_on_input_device_changed", "kb")
	await process_frame
	_check(slot1 != null and slot1.text == "9",
		"NUI2c slot-1 keycap follows rebind tool_1->9 (authored InputActionIcon rule)",
		"NUI2c slot-1 keycap='%s' after rebind (hardcoded digit?)" % (
			slot1.text if slot1 != null else "<null>"))
	InputMap.action_erase_events("tool_1")
	for e: InputEvent in saved_events:
		InputMap.action_add_event("tool_1", e)
	hud.call("_on_input_device_changed", "kb")
	await process_frame
	_check(slot1 != null and slot1.text == "1",
		"NUI2d keycap restores when tool_1 binding is restored",
		"NUI2d slot-1 keycap='%s'" % (slot1.text if slot1 != null else "<null>"))

	# --- NUI4: hint badges hide (no empty box) when unbound/touch ---------
	var map_badge: PanelContainer = hud.get("_hint_map_badge") as PanelContainer
	var ping_badge: PanelContainer = hud.get("_hint_ping_badge") as PanelContainer
	var map_lbl: Label = hud.get("_hint_map_key_lbl") as Label
	var ping_lbl: Label = hud.get("_hint_ping_key_lbl") as Label
	_check(map_badge != null and ping_badge != null and map_lbl != null and ping_lbl != null,
		"NUI4a hint badges + labels are built",
		"NUI4a map=%s ping=%s map_lbl=%s ping_lbl=%s" % [
			str(map_badge != null), str(ping_badge != null),
			str(map_lbl != null), str(ping_lbl != null)])
	# Default bindings: both badges read their bound glyph and stay visible.
	_check(map_badge != null and map_badge.is_visible_in_tree() and map_lbl.text != ""
			and ping_badge.is_visible_in_tree() and ping_lbl.text != "",
		"NUI4b bound hint badges read glyphs and stay visible (map='%s' ping='%s')" % [
			map_lbl.text if map_lbl != null else "<null>",
			ping_lbl.text if ping_lbl != null else "<null>"],
		"NUI4b bound hint badge empty/hidden (map_vis=%s map='%s' ping_vis=%s ping='%s')" % [
			str(map_badge.is_visible_in_tree()) if map_badge != null else "n/a",
			map_lbl.text if map_lbl != null else "<null>",
			str(ping_badge.is_visible_in_tree()) if ping_badge != null else "n/a",
			ping_lbl.text if ping_lbl != null else "<null>"])
	# Unbound leg: erase map_toggle's kb events -> kb glyph is "", badge hides,
	# verb label stays. (kb device: text() filters by device, so erasing the
	# joypad event too keeps this pad-independent.)
	var glyphs: GDScript = load("res://src/ui/input_glyphs.gd") as GDScript
	var prev_device: String = str(glyphs.call("current_device"))
	var saved_map_events: Array[InputEvent] = InputMap.action_get_events("map_toggle").duplicate()
	var saved_ping_events: Array[InputEvent] = InputMap.action_get_events("ping_menu").duplicate()
	InputMap.action_erase_events("map_toggle")
	InputMap.action_erase_events("ping_menu")
	hud.call("_on_input_device_changed", "kb")
	await process_frame
	_check(map_badge != null and not map_badge.is_visible_in_tree() and map_lbl.text == ""
			and ping_badge != null and not ping_badge.is_visible_in_tree() and ping_lbl.text == "",
		"NUI4c unbound hint badges hide with empty glyphs (no empty padded box)",
		"NUI4c unbound hint badge drawn (map_vis=%s map='%s' ping_vis=%s ping='%s')" % [
			str(map_badge.is_visible_in_tree()) if map_badge != null else "n/a",
			map_lbl.text if map_lbl != null else "<null>",
			str(ping_badge.is_visible_in_tree()) if ping_badge != null else "n/a",
			ping_lbl.text if ping_lbl != null else "<null>"])
	# Touch leg: no authored touch glyph (input_glyphs.gd:186-187) -> hide.
	glyphs.call("set_device", "touch")
	hud.call("_on_input_device_changed", "touch")
	await process_frame
	_check(map_badge != null and not map_badge.is_visible_in_tree()
			and ping_badge != null and not ping_badge.is_visible_in_tree(),
		"NUI4d touch hint badges hide (no authored touch glyph)",
		"NUI4d touch hint badge drawn (map_vis=%s ping_vis=%s)" % [
			str(map_badge.is_visible_in_tree()) if map_badge != null else "n/a",
			str(ping_badge.is_visible_in_tree()) if ping_badge != null else "n/a"])
	glyphs.call("set_device", prev_device)
	InputMap.action_erase_events("map_toggle")
	for e: InputEvent in saved_map_events:
		InputMap.action_add_event("map_toggle", e)
	InputMap.action_erase_events("ping_menu")
	for e: InputEvent in saved_ping_events:
		InputMap.action_add_event("ping_menu", e)
	hud.call("_on_input_device_changed", prev_device)
	await process_frame
	_check(map_badge != null and map_badge.is_visible_in_tree() and map_lbl.text != "",
		"NUI4e hint badge restores after touch+unbound legs (map='%s')" % (
			map_lbl.text if map_lbl != null else "<null>"),
		"NUI4e hint badge did not restore after legs (map_vis=%s map='%s')" % [
			str(map_badge.is_visible_in_tree()) if map_badge != null else "n/a",
			map_lbl.text if map_lbl != null else "<null>"])

	# --- NUI3: compass POI edge-clamp past 85deg ---------------------------

	# --- NUI3: compass POI edge-clamp past 85deg ---------------------------
	var player := Node3D.new()
	root.add_child(player)
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	var saved_kos: Array = []
	if gs != null and gs.get("knockout_positions") is Array:
		saved_kos = (gs.get("knockout_positions") as Array).duplicate()
		(gs.get("knockout_positions") as Array).clear()
	if gs != null and gs.has_method("record_knockout"):
		# At origin facing -Z (Godot forward): this site sits ~119deg off-axis,
		# beyond the old 85deg drop cone but inside the authored strip.
		gs.call("record_knockout", Vector3(4.33, 0.0, 2.5))
	hud.call("_update_compass_pois", player)
	await process_frame
	var texts: PackedStringArray = hud.call("knockout_poi_texts") as PackedStringArray
	_check(texts.size() == 1 and texts[0].find("5m") >= 0,
		"NUI3 KO POI at ~119deg edge-clamps to the strip instead of dropping (texts=%s)" % str(texts),
		"NUI3 POI beyond 85deg dropped (texts=%s)" % str(texts))
	if gs != null and gs.get("knockout_positions") is Array:
		(gs.get("knockout_positions") as Array).clear()
		for v: Variant in saved_kos:
			(gs.get("knockout_positions") as Array).append(v)
	player.queue_free()
	hud.queue_free()
	await _wait(2)
	_finish()
