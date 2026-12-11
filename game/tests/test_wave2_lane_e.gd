extends SceneTree
## Wave2 Lane E (audit-20261207): D10 stash toast no pound prefixes,
## D9 clue reader prefers placed verbatim note, D3 stash confirm gate
## (X deposit / B cancel, Cash-in-Hand + Stashed values) before deposit_all,
## D8 lockpick level-0 prompts + one-press-per-track pass.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_wave2_lane_e.gd

const TOAST_SCRIPT := "res://src/ui/ui_toast.gd"
const READER_SCRIPT := "res://src/ui/clue_reader_ui.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const InputGlyphs := preload("res://src/ui/input_glyphs.gd")
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const DOOR_SCRIPT := "res://src/interact/swinging_door.gd"
const KNOWN_FACT := "DT_ClueFacts_Contracts_02:Clue01"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _joy_event(btn: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = true
	return ev


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _run() -> void:
	var toast_script: GDScript = load(TOAST_SCRIPT) as GDScript
	var reader_script: GDScript = load(READER_SCRIPT) as GDScript
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	var container_script: GDScript = load(CONTAINER_SCRIPT) as GDScript
	var door_script: GDScript = load(DOOR_SCRIPT) as GDScript
	_check(toast_script != null, "ui_toast.gd loads")
	_check(reader_script != null, "clue_reader_ui.gd loads")
	_check(hud_script != null, "hud.gd loads")
	_check(container_script != null, "loot_container.gd loads")
	_check(door_script != null, "swinging_door.gd loads")

	# --- D10: stash value toast carries no pound prefixes -------------------
	var stash_txt: String = str(toast_script.call("stash_value_changed_text", 225, 1000))
	_check(stash_txt == "225 worth of loot added to the stash (now 1,000)",
		"D10 stash text exact without pound prefixes (got '%s')" % stash_txt)
	_check(not stash_txt.contains("£"), "D10 stash text contains no pound sign")

	# --- D9: reader prefers placed verbatim note over fact journal ----------
	var placed: String = str(reader_script.call("resolve_body", [KNOWN_FACT], "Placed verbatim note"))
	_check(placed == "Placed verbatim note",
		"D9 resolve_body prefers placed verbatim note over journal (got '%s')" % placed)
	var journal: String = str(reader_script.call("resolve_body", [KNOWN_FACT], ""))
	_check(journal.contains("Constable"),
		"D9 resolve_body falls back to journal when no placed note (got '%s')" % journal.left(60))

	# --- D3: stash confirm gate before deposit_all --------------------------
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(gs != null, "GameState present for D3")
	var carried_snap: Array = (gs.get("carried_loot") as Array).duplicate(true)
	var stashed_snap: int = int(gs.get("stashed_loot_value"))
	var tracking_snap: bool = bool(gs.get("carried_tracking_active"))
	var hud: CanvasLayer = hud_script.new() as CanvasLayer
	hud.name = "Wave2LaneEHud"
	root.add_child(hud)
	hud.add_to_group("hud")
	await _wait(4)
	hud.set_process(false)
	var stash_box: Area3D = container_script.new() as Area3D
	stash_box.name = "Wave2LaneEStash"
	stash_box.set("is_stash", true)
	stash_box.set("stash_uses", 1)
	root.add_child(stash_box)
	await _wait(1)
	# carried: 225 depositable + 50 quest (never depositable).
	var carried_arr: Array = gs.get("carried_loot") as Array
	carried_arr.clear()
	carried_arr.append({"name": "CatStatue", "display_name": "Cat Statue",
		"value": 225, "tier": "major", "slot_cost": 1, "is_quest_item": false})
	carried_arr.append({"name": "Relic", "display_name": "Contract Relic",
		"value": 50, "tier": "major", "slot_cost": 1, "is_quest_item": true})
	gs.set("stashed_loot_value", 1000)
	gs.set("carried_tracking_active", true)
	stash_box.call("interact", null)
	if hud.has_method("show_stash_confirm") and hud.has_method("is_stash_confirm_open"):
		_check(
			bool(hud.call("is_stash_confirm_open")),
			"D3 stash interact opens confirm panel instead of depositing",
		)
		_check(int(gs.get("stashed_loot_value")) == 1000 and (gs.get("carried_loot") as Array).size() == 2,
			"D3 no deposit happens before confirmation (stashed=%s carried=%d)" % [
				str(gs.get("stashed_loot_value")),
				(gs.get("carried_loot") as Array).size(),
			])
		var confirm_txt: String = str(hud.call("stash_confirm_text")) if hud.has_method("stash_confirm_text") else ""
		_check(confirm_txt.contains("Cash in Hand") and confirm_txt.contains("225"),
			"D3 panel shows Cash in Hand value (got '%s')" % confirm_txt)
		_check(confirm_txt.contains("Stashed") and confirm_txt.contains("1,000"),
			"D3 panel shows Stashed value (got '%s')" % confirm_txt)
		# Device-aware keycaps: KBM shows [F]/[ESC] (the _input handler
		# accepts F/ENTER/KP_ENTER to deposit, ESC to cancel), pad shows
		# [X]/[B]. Assert both verbs plus the keycap for the active device.
		var want_deposit: String = "[X]" if InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD else "[F]"
		var want_cancel: String = "[B]" if InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD else "[ESC]"
		_check(confirm_txt.contains(want_deposit) and confirm_txt.contains("Deposit") and confirm_txt.contains(want_cancel) and confirm_txt.contains("Cancel"),
			"D3 panel shows device-aware deposit/cancel prompts (got '%s')" % confirm_txt)
		# B cancels: nothing deposits, panel closes.
		hud.call("_input", _joy_event(JOY_BUTTON_B))
		_check(not bool(hud.call("is_stash_confirm_open")), "D3 pad B cancels the confirm panel")
		_check(int(gs.get("stashed_loot_value")) == 1000 and (gs.get("carried_loot") as Array).size() == 2,
			"D3 cancel deposits nothing (stashed=%s carried=%d)" % [
				str(gs.get("stashed_loot_value")),
				(gs.get("carried_loot") as Array).size(),
			])
		# Interact again, X confirms: deposit happens now.
		stash_box.call("interact", null)
		_check(bool(hud.call("is_stash_confirm_open")), "D3 second interact reopens confirm panel")
		hud.call("_input", _joy_event(JOY_BUTTON_X))
		_check(not bool(hud.call("is_stash_confirm_open")), "D3 pad X closes the confirm panel")
		_check(int(gs.get("stashed_loot_value")) == 1225,
			"D3 X deposits the 225 haul (stashed=%s)" % str(gs.get("stashed_loot_value")))
		var left_now: Array = gs.get("carried_loot") as Array
		_check(left_now.size() == 1 and bool((left_now[0] as Dictionary).get("is_quest_item", false)),
			"D3 deposit keeps only the quest item (carried=%d)" % left_now.size())
		_check(int(stash_box.get("stash_uses")) == 0, "D3 confirmed deposit consumes the stash use")
	else:
		_check(false, "D3 HUD exposes show_stash_confirm/is_stash_confirm_open gate")
		_check(false, "D3 confirm panel gates deposit_all (values + X/B prompts)")
	stash_box.queue_free()
	gs.set("carried_loot", carried_snap)
	gs.set("stashed_loot_value", stashed_snap)
	gs.set("carried_tracking_active", tracking_snap)

	# --- D8a: level-0 prompts ------------------------------------------------
	var locked_box: Area3D = container_script.new() as Area3D
	locked_box.name = "Wave2LaneELv0Box"
	root.add_child(locked_box)
	locked_box.call("set_locked", true, 0)
	_check(int(locked_box.get("lock_level")) == 0,
		"D8 container set_locked(true,0) keeps level 0 (got %d)" % int(locked_box.get("lock_level")))
	var lv0_prompt: String = str(locked_box.call("get_interact_prompt"))
	_check(lv0_prompt.contains("Lock Level 0"),
		"D8 container prompt shows Lock Level 0 (got '%s')" % lv0_prompt)
	locked_box.queue_free()
	var door: Node3D = door_script.new() as Node3D
	door.name = "Wave2LaneELv0Door"
	root.add_child(door)
	door.call("set_locked", true, 0)
	_check(int(door.get("lock_level")) == 0,
		"D8 door set_locked(true,0) keeps level 0 (got %d)" % int(door.get("lock_level")))
	var door_prompt: String = str(door.call("get_interact_prompt"))
	_check(door_prompt.contains("(Lv 0)"),
		"D8 door prompt shows (Lv 0) (got '%s')" % door_prompt)
	door.queue_free()

	# --- CR457 Minors: door/net swing-side reconciliation ---------------------
	# Identity basis => front = -basis.z = (0,0,-1); door at origin.
	# Lateral sender (dot == 0) keeps the remembered sign (+1 back pin);
	# a settled door at the opposite angle retargets on a side-change
	# remote event even though is_open already matches.
	var ident_basis: Array = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	var mk_entry := func(nm: String) -> Dictionary:
		return { "name": nm, "class": "BP_Door_C", "pos": [0.0, 0.0, 0.0], "basis": ident_basis }
	var lat_door: Node3D = door_script.new() as Node3D
	lat_door.name = "Wave2LaneECR457Lat"
	lat_door.call("configure", mk_entry.call("Wave2LaneECR457Lat"), root)
	root.add_child(lat_door)
	await _wait(2)
	_check(not bool(lat_door.call("front_side_for_position", Vector3(5.0, 0.0, 0.0))),
		"CR457 lateral sender resolves to remembered back side (dot==0 deadband)")
	_check(bool(lat_door.call("front_side_for_position", Vector3(0.0, 0.0, -5.0))),
		"CR457 front sender resolves front (outside deadband)")
	_check(not bool(lat_door.call("front_side_for_position", Vector3(0.0, 0.0, 5.0))),
		"CR457 back sender resolves back (outside deadband)")
	lat_door.queue_free()
	var swing_door: Node3D = door_script.new() as Node3D
	swing_door.name = "Wave2LaneECR457Swing"
	swing_door.call("configure", mk_entry.call("Wave2LaneECR457Swing"), root)
	root.add_child(swing_door)
	await _wait(2)
	var pivot_node: Node3D = swing_door.get("pivot") as Node3D
	_check(pivot_node != null, "CR457 swing fixture pivot built")
	if pivot_node != null:
		swing_door.call("apply_remote_toggle", true, false)
		await _wait(120)
		_check(swing_door.get("is_open") == true and absf(pivot_node.rotation.y - PI * 0.5) < 0.05,
			"CR457 first remote open settles at +90 (rot=%.3f)" % pivot_node.rotation.y)
		swing_door.call("apply_remote_toggle", true, true)
		await _wait(120)
		_check(absf(pivot_node.rotation.y + PI * 0.5) < 0.05,
			"CR457 side-change remote event retargets settled door to -90 (rot=%.3f)" % pivot_node.rotation.y)
		swing_door.call("apply_remote_toggle", true, true)
		await _wait(10)
		_check(absf(pivot_node.rotation.y + PI * 0.5) < 0.01 and swing_door.get("is_open") == true,
			"CR457 agreeing remote event stays a no-op at -90 (rot=%.3f)" % pivot_node.rotation.y)
	swing_door.queue_free()
	await _wait(2)

	# --- D8b: HUD level-0 minigame starts with prompts -----------------------
	var got0: Array = []
	hud.call(
		"start_lockpick_minigame",
		0,
		"Door Lock",
		func(success: bool = true) -> void: got0.append(success),
	)
	_check(bool(hud.call("is_lockpicking")), "D8 level-0 lockpick minigame starts")
	var status_lbl: Label = hud.get("_lockpick_status_lbl") as Label
	var status_txt: String = status_lbl.text if status_lbl != null else ""
	_check(status_txt.contains("CRACK") and status_txt.contains("CANCEL"),
		"D8 level-0 prompt shows crack/cancel (got '%s')" % status_txt)
	var title_lbl: Label = hud.get("_lockpick_title_lbl") as Label
	var title_txt: String = title_lbl.text if title_lbl != null else ""
	_check(title_txt.contains("LV 0") or title_txt.contains("Lv 0"),
		"D8 level-0 title shows LV 0 (got '%s')" % title_txt)
	if bool(hud.call("is_lockpicking")):
		hud.call("_finish_lockpick", false)

	# --- D8c: one press per track passes (not all sections) ------------------
	var got: Array = []
	hud.call(
		"start_lockpick_minigame",
		1,
		"Door Lock",
		func(success: bool = true) -> void: got.append(success),
	)
	var track_a: Dictionary = {"duration_s": 1.8, "defined_sections": [
		{ "section_type": "Breakable", "start_s": 0.4, "end_s": 0.8 },
		{ "section_type": "Breakable", "start_s": 1.1, "end_s": 1.6 }]}
	var track_b: Dictionary = {"duration_s": 1.8, "defined_sections": [
		{ "section_type": "Breakable", "start_s": 0.4, "end_s": 0.8 }]}
	hud.set("_lockpick_tracks", [track_a, track_b])
	hud.call("_init_lockpick_track", 0)
	hud.set("_lockpick_jam_timer", 0.0)
	hud.set("_lockpick_cursor_t", 0.5)
	hud.call("_attempt_lockpick_strike")
	# Sprint Wave-3 W3 (audit 02 P1): PER-SECTION completion (authored
	# AttemptLockPick/TryHandleTrackFinished over defined sections). One
	# press cracks section 1 only; the track advances when ALL its sections
	# are broken. The old D8 one-press-pass pin encoded the refuted shortcut.
	_check(int(hud.get("_lockpick_track_idx")) == 0,
		"D8(W3) one press cracks section 1 only, track stays (idx=%d)" % int(hud.get("_lockpick_track_idx")))
	_check(bool(hud.call("is_lockpicking")), "D8(W3) still picking after section 1")
	hud.set("_lockpick_jam_timer", 0.0)
	hud.set("_lockpick_cursor_t", 1.3)
	hud.call("_attempt_lockpick_strike")
	_check(int(hud.get("_lockpick_track_idx")) == 1,
		"D8(W3) second section completes track 1 (idx=%d)" % int(hud.get("_lockpick_track_idx")))
	_check(
		bool(hud.call("is_lockpicking")),
		"D8(W3) still picking on track 2 after completing track 1",
	)
	hud.set("_lockpick_jam_timer", 0.0)
	hud.set("_lockpick_cursor_t", 0.5)
	hud.call("_attempt_lockpick_strike")
	_check(got == [true], "D8(W3) final section finishes success (got=%s)" % str(got))
	_check(not bool(hud.call("is_lockpicking")), "D8(W3) minigame closed after final section")
	if bool(hud.call("is_lockpicking")):
		hud.call("_finish_lockpick", false)

	hud.queue_free()
	await _wait(2)
	if fails == 0:
		print("WAVE2_LANE_E PASS checks=%d fails=%d" % [checks, fails])
	else:
		print("WAVE2_LANE_E FAIL checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
