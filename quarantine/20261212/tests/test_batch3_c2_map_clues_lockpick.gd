extends SceneTree
## Lane C2 (#336): parchment Map/Clues overlay, clue reader, lockpick keyhole
## gamepad prompts, container lock level / display-case lock, display-case
## hold-take, and swinging-door prompt preservation.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_batch3_c2_map_clues_lockpick.gd

const OVERLAY_SCRIPT := "res://src/ui/map_clues_overlay.gd"
const READER_SCRIPT := "res://src/ui/clue_reader_ui.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const CLUE_ITEM_SCRIPT := "res://src/interact/clue_item.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const LOOT_ITEM_SCRIPT := "res://src/interact/loot_item.gd"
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


func _esc_event() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	ev.echo = false
	return ev


func _joy_event(btn: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = btn
	ev.pressed = true
	return ev


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _run() -> void:
	var overlay_script: GDScript = load(OVERLAY_SCRIPT) as GDScript
	var reader_script: GDScript = load(READER_SCRIPT) as GDScript
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	var clue_script: GDScript = load(CLUE_ITEM_SCRIPT) as GDScript
	var container_script: GDScript = load(CONTAINER_SCRIPT) as GDScript
	var loot_script: GDScript = load(LOOT_ITEM_SCRIPT) as GDScript
	var door_script: GDScript = load(DOOR_SCRIPT) as GDScript
	_check(overlay_script != null, "map_clues_overlay.gd loads")
	_check(reader_script != null, "clue_reader_ui.gd loads")
	_check(hud_script != null, "hud.gd loads")
	_check(clue_script != null, "clue_item.gd loads")
	_check(container_script != null, "loot_container.gd loads")
	_check(loot_script != null, "loot_item.gd loads")
	_check(door_script != null, "swinging_door.gd loads")

	# --- 1. Map/Clues overlay: tabs, AUTO badge, legend, clock, markers -----
	var overlay: Control = overlay_script.new() as Control
	overlay.name = "C2MapOverlay"
	root.add_child(overlay)
	await process_frame
	_check(str(overlay.get("active_tab")) == "first_floor", "overlay defaults to FIRST FLOOR tab")
	_check(bool(overlay.get("auto_floor")), "AUTO floor-follow on by default")
	var auto_btn: Button = overlay.find_child("AutoFloorBadge", true, false) as Button
	_check(
		auto_btn != null and auto_btn.text == "AUTO",
		"AUTO badge reads AUTO (got '%s')" % (auto_btn.text if auto_btn != null else "<missing>"),
	)
	overlay.call("open_overlay")
	_check(bool(overlay.call("is_open")), "overlay opens")
	var tabs: Array[String] = ["first_floor", "second_floor", "rooftop", "basement", "clues"]
	var all_buttons: bool = true
	for tid: String in tabs:
		if overlay.call("get_tab_button", tid) == null:
			all_buttons = false
	_check(all_buttons, "all five floor/CLUES tab buttons exist")
	var legend: Array = overlay.call("get_legend_items") as Array
	_check(legend.size() == 7, "legend has 7 ST_MapTool rows (got %d)" % legend.size())
	for want: String in ["Main Target", "Contract", "Escape Point", "Clues", "Loot Stash", "Health Pickup", "Ammo Cache"]:
		_check(legend.has(want), "legend contains '%s'" % want)
	var clock_txt: String = str(overlay.call("phase_countdown_text"))
	_check(clock_txt is String, "live mission clock returns a string")
	overlay.call("add_unknown_vault_marker", Vector3(10, 0, 5), "basement", false)
	_check((overlay.get("unknown_vault_markers") as Array).size() == 1, "??? vault marker added")
	overlay.call("apply_auto_floor", "Second Floor")
	_check(
		str(overlay.get("active_tab")) == "second_floor",
		"AUTO follows authored boundary label to SECOND FLOOR",
	)
	overlay.call("select_tab", "clues")
	_check(str(overlay.get("active_tab")) == "clues", "CLUES sub-page selects")
	_check(not bool(overlay.get("auto_floor")), "manual tab select clears AUTO")
	var clues_txt: String = str(overlay.call("get_clues_text"))
	_check(clues_txt is String, "clues text readable")
	overlay.call("cycle_floor_tab", 1)
	overlay.call("select_tab", "basement")
	overlay.call("cycle_floor_tab", 1)
	_check(
		str(overlay.get("active_tab")) == "first_floor",
		"floor tabs wrap basement -> first floor",
	)
	var focusables: Array = overlay.call("debug_controls") as Array
	_check(
		focusables.size() >= 2,
		"open overlay exposes >= 2 focusable controls (got %d)" % focusables.size(),
	)
	var closed_sig: Array = []
	overlay.connect("closed", func() -> void: closed_sig.append(true))
	overlay.call("_input", _esc_event())
	_check(closed_sig.size() == 1, "ESC closes overlay via closed signal")
	_check(not bool(overlay.call("is_open")), "overlay reports closed after ESC")
	_check(FocusNav.escape_consumed_this_frame(), "overlay ESC stamps FocusNav (suite 140)")

	# --- 2. Clue reader: clues.json body, continue hint, pad close ---------
	var body: String = str(reader_script.call("resolve_body", [KNOWN_FACT], "fallback note"))
	_check(
		body == "fallback note",
		"reader body prefers placed verbatim note over journal text (got '%s')" % body,
	)
	_check(
		str(reader_script.call("resolve_body", [KNOWN_FACT], "")) != "",
		"reader body falls back to journal text when no placed note",
	)
	var reader: Control = reader_script.new() as Control
	reader.name = "C2ClueReader"
	root.add_child(reader)
	var reader_owner := HudStub.new()
	root.add_child(reader_owner)
	await process_frame
	reader.call("open_reader", reader_owner, "Contract Clue", body)
	_check(bool(reader.call("is_open")), "clue reader opens")
	_check(
		str(reader.call("continue_text")).contains("CONTINUE"),
		"continue hint reads [A]/[SPACE] CONTINUE (got '%s')" % str(reader.call("continue_text")),
	)
	_check(
		str(reader.call("reader_text")).contains("fallback note"),
		"reader shows full placed clue text",
	)
	reader.call("_unhandled_input", _joy_event(JOY_BUTTON_A))
	_check(not bool(reader.call("is_open")), "pad A closes the clue reader (via _unhandled_input)")
	_check(FocusNav.escape_consumed_this_frame(), "reader pad close stamps FocusNav (suite 140)")
	reader.call("open_reader", reader_owner, "Contract Clue", body)
	reader.call("_unhandled_input", _joy_event(JOY_BUTTON_B))
	_check(not bool(reader.call("is_open")), "pad B closes the clue reader (via _unhandled_input)")

	# --- 3. Clue item: Read prompt + collect + facts ------------------------
	var clue: Area3D = clue_script.new() as Area3D
	clue.name = "C2ClueItem"
	clue.set("clue_title", "Contract Clue")
	clue.set("fact_ids", [KNOWN_FACT] as Array[String])
	root.add_child(clue)
	await process_frame
	_check(
		str(clue.call("get_interact_prompt")).contains("READ"),
		"clue prompt routes ST_Interactables.PromptRead (got '%s')" % str(clue.call("get_interact_prompt")),
	)
	var stub := PlayerStub.new()
	stub.name = "C2Player"
	root.add_child(stub)
	clue.call("interact", stub)
	_check(bool(clue.get("collected")), "reading collects the clue")
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(
		gs != null and bool(gs.call("has_clue_fact", KNOWN_FACT)),
		"reading grants the authored clue fact",
	)

	# --- 4. Containers: LOCK LEVEL + display-case LOCK + destroy kept -------
	var locked_box: Area3D = container_script.new() as Area3D
	locked_box.name = "C2LockedChest"
	root.add_child(locked_box)
	locked_box.call("set_locked", true, 2)
	var lock_prompt: String = str(locked_box.call("get_interact_prompt"))
	_check(
		lock_prompt.contains("Lock Level 2"),
		"locked prompt shows Steam LOCK LEVEL line (got '%s')" % lock_prompt,
	)
	var case_box: Area3D = container_script.new() as Area3D
	case_box.name = "C2DisplayCase"
	case_box.set("container_class", "BP_DisplayCase_MinorLoot_C")
	root.add_child(case_box)
	var lock_hint: String = str(case_box.call("get_interact_secondary_prompt"))
	_check(
		lock_hint.contains("HOLD") and lock_hint.contains("LOCK"),
		"display case offers [HOLD] LOCK (got '%s')" % lock_hint,
	)
	case_box.call("interact_hold", stub)
	_check(
		bool(case_box.get("locked")) and int(case_box.get("lock_level")) == 1,
		"display-case [HOLD] locks at authored floor Lv1",
	)
	var smash_box: Area3D = container_script.new() as Area3D
	smash_box.name = "C2SmashChest"
	smash_box.set("container_class", "BP_ChestTrunk_MajorLoot_C_0")
	# Sprint Wave-3 W2: smash requires the authored breakable row; configure()
	# reads it from containers.json (BP_ChestTrunk_MajorLoot_C is authored).
	smash_box.call(
		"configure",
		"BP_ChestTrunk_MajorLoot_C",
		{
			"pos": Vector3(200.0, 0.0, 200.0),
			"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		},
		0,
	)
	root.add_child(smash_box)
	var leaf := Node3D.new()
	var broken_layer := Node3D.new()
	smash_box.call("bind_gc_visuals", [leaf] as Array, [broken_layer] as Array)
	var smash_hint: String = str(smash_box.call("get_interact_secondary_prompt"))
	_check(
		smash_hint.contains("DESTROY"),
		"destructible keeps [HOLD] DESTROY (got '%s')" % smash_hint,
	)
	# W2: smash requires facing the container (BREAK_HOLD_FACING_DOT gate);
	# place the stub in front of the configured chest (marker at x=200, the
	# stub's default +Z basis faces -Z toward it from z=202).
	stub.global_position = Vector3(200.0, 0.0, 202.0)
	smash_box.call("interact_hold", stub)
	_check(bool(smash_box.get("broken")), "destructible hold still smashes via break_container")
	leaf.queue_free()
	broken_layer.queue_free()

	# --- 5. Loot items: hold-take floor, prompt; prompt_for untouched --------
	var plain: Area3D = loot_script.new() as Area3D
	plain.name = "C2PlainLoot"
	root.add_child(plain)
	await process_frame
	_check(
		str(plain.call("get_interact_prompt")) == InputGlyphs.prompt("interact", "Steal Silver Candlestick"),
		"prompt_for unchanged for ordinary loot",
	)
	var cased: Area3D = loot_script.new() as Area3D
	cased.name = "C2CasedLoot"
	cased.set("requires_hold_take", true)
	root.add_child(cased)
	await process_frame
	_check(
		float(cased.call("get_interact_hold_seconds")) >= 0.5,
		"display-case take keeps the 0.5 s hold floor",
	)
	var take_prompt: String = str(cased.call("get_interact_prompt"))
	_check(
		take_prompt.contains("HOLD") and take_prompt.contains("TAKE SILVER"),
		"[HOLD] TAKE prompt via ST_HUD/ST_Interactables (got '%s')" % take_prompt,
	)

	# --- 6. Swinging door prompt preservation (suite 53 / probe_p1_doors) ----
	var door: Node3D = door_script.new() as Node3D
	door.name = "C2SwingDoor"
	root.add_child(door)
	door.set("locked", true)
	door.set("lock_level", 2)
	_check(
		str(door.call("get_interact_prompt")) == "[F] PICK LOCK (Lv 2)",
		"swinging door keeps exact (Lv %%d) prompt",
	)

	# --- 7. HUD: lockpick prompts, pad X/B, reader + map wiring -------------
	var hud: CanvasLayer = hud_script.new() as CanvasLayer
	hud.name = "C2Hud"
	root.add_child(hud)
	hud.add_to_group("hud")
	await process_frame
	hud.set_process(false)
	_check(
		hud.get("_map_root") != null and hud.get("_map_draw") != null,
		"hud keeps _map_root/_map_draw (suites 108/112)",
	)
	_check(hud.get("_map_overlay") != null, "parchment overlay hosted in hud")
	_check(hud.get("_clue_reader") != null, "clue reader hosted in hud")
	hud.call("show_clue_reader", "Contract Clue", body)
	_check(bool(hud.call("is_clue_reader_open")), "hud opens the clue reader")
	hud.call("close_clue_reader")
	_check(not bool(hud.call("is_clue_reader_open")), "hud closes the clue reader")
	var got: Array = []
	hud.call(
		"start_lockpick_minigame",
		3,
		"Safe Lock",
		func(success: bool = true) -> void: got.append(success),
	)
	_check(bool(hud.call("is_lockpicking")), "lockpick minigame starts")
	var status_lbl: Label = hud.get("_lockpick_status_lbl") as Label
	var status_txt: String = status_lbl.text if status_lbl != null else ""
	_check(
		status_txt.contains("CRACK") and status_txt.contains("CANCEL"),
		"lockpick prompts read PRESS [X] TO CRACK / PRESS [B] TO CANCEL (got '%s')" % status_txt,
	)
	hud.call("_input", _joy_event(JOY_BUTTON_X))
	_check(bool(hud.call("is_lockpicking")), "pad X strikes without closing the minigame")
	hud.call("_input", _joy_event(JOY_BUTTON_B))
	_check(not bool(hud.call("is_lockpicking")), "pad B cancels the minigame")
	_check(got == [false], "pad B cancel reports failure to the callback")
	_check(
		int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames(),
		"pad B cancel stamps _pause_consumed_frame (suite 102/140)",
	)

	overlay.queue_free()
	reader.queue_free()
	clue.queue_free()
	locked_box.queue_free()
	case_box.queue_free()
	smash_box.queue_free()
	plain.queue_free()
	cased.queue_free()
	door.queue_free()
	stub.queue_free()
	reader_owner.queue_free()
	hud.queue_free()
	await process_frame

	if fails == 0:
		print("BATCH3_C2_MAP_CLUES_LOCKPICK PASS checks=%d fails=%d" % [checks, fails])
	else:
		print("BATCH3_C2_MAP_CLUES_LOCKPICK FAIL checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)


class PlayerStub extends Node3D:
	func set_lockpicking_active(_active: bool) -> void:
		pass


class HudStub extends Node:
	var _pause_consumed_frame: int = -1
