extends SceneTree
## Wave 4 UI parity (H-H15, H-H22, H-H23 + #346, H-H24, H-H12 prompt, H-H29 root
## cause): behavior tests over real HUD/UI nodes. Every live-defect check fails
## on the base head and passes with the fix; verify/pin checks stay green.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_ui_wave4.gd

const HUD_SCRIPT := "res://src/ui/hud.gd"
const CLUE_ITEM_SCRIPT := "res://src/interact/clue_item.gd"
const READER_SCRIPT := "res://src/ui/clue_reader_ui.gd"
const POST_MATCH_SCRIPT := "res://src/ui/post_match_ui.gd"
const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const BELT_SCRIPT := "res://src/ai/guard_carried_item.gd"
const PING_SCRIPT := "res://src/ui/ping_radial_ui.gd"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const InputGlyphsScript := preload("res://src/ui/input_glyphs.gd")

var fails: int = 0
var checks: int = 0


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _labels_text(root_node: Node) -> String:
	var out: PackedStringArray = []
	for l: Node in root_node.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	return "\n".join(out)


func _gs() -> Node:
	return root.get_node_or_null("/root/GameState")


func _ss() -> Node:
	return root.get_node_or_null("/root/SaveSystem")


func _run() -> void:
	await _clue_reread_checks()
	await _marker_anchor_checks()
	await _post_match_no_contract_checks()
	await _prompt_glyph_checks()
	await _deferred_hide_checks()
	await _ping_pin_checks()
	print("W4_UI_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


# --- 1. H-H15: re-read, title-only toast, cancellable timer --------------------


func _clue_reread_checks() -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "W4Hud"
	root.add_child(hud)
	hud.add_to_group("hud")
	await _wait(4)
	var clue: Area3D = (load(CLUE_ITEM_SCRIPT) as GDScript).new() as Area3D
	clue.name = "W4Clue"
	var long_body: String = "W4U_TOKEN_" + "x".repeat(180)
	clue.set("clue_title", "Warburg Letter")
	clue.set("clue_body", long_body)
	clue.set("fact_ids", [] as Array[String])
	root.add_child(clue)
	await _wait(2)
	var stub := Node3D.new()
	stub.name = "W4Player"
	root.add_child(stub)
	var emitted: Array = []
	clue.connect("clue_collected", func(_t: String, _b: String) -> void: emitted.append(true))
	# Mirror mission_controller:3336 (out of lane): clue_collected drives the
	# HUD toast on the live path; the reader is driven by the item itself.
	clue.connect("clue_collected", Callable(hud, "show_clue_toast"))
	clue.call("interact", stub)
	await _wait(2)
	_check(bool(clue.get("collected")), "W4.1 first read collects the clue")
	_check(emitted.size() == 1, "W4.2 first read emits clue_collected once (n=%d)" % emitted.size())
	_check(bool(hud.call("is_clue_reader_open")), "W4.3 first read opens the parchment reader")
	var toast_lbl: Label = hud.get("clue_toast_lbl") as Label
	var toast_txt: String = toast_lbl.text if toast_lbl != null else ""
	_check(toast_lbl != null and toast_lbl.visible, "W4.4 first read shows the toast")
	_check(toast_txt.find("Warburg Letter") >= 0, "W4.5 toast carries the title (%s)" % toast_txt)
	_check(
		toast_txt.find("W4U_TOKEN_") < 0,
		"W4.6 toast carries no body text (no 110-char truncation, %s)" % toast_txt,
	)
	hud.call("close_clue_reader")
	await _wait(1)
	clue.call("interact", stub)
	await _wait(2)
	_check(
		bool(hud.call("is_clue_reader_open")),
		"W4.7 re-read re-opens the reader (no one-shot block)",
	)
	_check(
		emitted.size() == 1,
		"W4.8 re-read stays silent: no second clue_collected (n=%d)" % emitted.size(),
	)
	var toast_txt2: String = (hud.get("clue_toast_lbl") as Label).text
	_check(toast_txt2.find("Warburg Letter") >= 0, "W4.9 re-read re-toasts the title hint")
	# Cancellable hide: a stale token stands down, the current token hides.
	_check(hud.has_method("_hide_clue_toast_if_current"), "W4.10 toast hide is token-gated")
	var tok0: int = int(hud.get("_clue_toast_token"))
	hud.call("show_toast", "first")
	var tok1: int = int(hud.get("_clue_toast_token"))
	hud.call("show_toast", "second")
	var tok2: int = int(hud.get("_clue_toast_token"))
	_check(
		tok2 > tok1 and tok1 > tok0,
		"W4.11 every toast arms a fresh token (%d<%d<%d)" % [tok0, tok1, tok2],
	)
	hud.call("_hide_clue_toast_if_current", tok1)
	_check(
		(hud.get("clue_toast_lbl") as Label).visible,
		"W4.12 stale timer does not hide the fresh toast",
	)
	hud.call("_hide_clue_toast_if_current", tok2)
	_check(not (hud.get("clue_toast_lbl") as Label).visible, "W4.13 current timer hides the toast")
	clue.queue_free()
	stub.queue_free()
	hud.remove_from_group("hud")
	hud.queue_free()
	await _wait(2)


# --- 2. H-H22: safe-room marker anchored ---------------------------------------


func _marker_anchor_checks() -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "W4MarkerHud"
	root.add_child(hud)
	await _wait(3)
	var marker: TextureRect = hud.get("safe_room_marker") as TextureRect
	_check(marker != null, "W4.14 safe_room_marker node exists")
	if marker == null:
		hud.queue_free()
		return
	_check(marker.get_anchor(SIDE_LEFT) == 0.5 and marker.get_anchor(SIDE_RIGHT) == 0.5 \
		and marker.get_anchor(SIDE_TOP) == 0.0,
		"W4.15 marker is center-top anchored (l=%s r=%s t=%s)" % [
			str(marker.get_anchor(SIDE_LEFT)),
			str(marker.get_anchor(SIDE_RIGHT)),
			str(marker.get_anchor(SIDE_TOP)),
		])
	_check(marker.position != Vector2.ZERO,
		"W4.16 marker is never at (0,0) (pos=%s)" % str(marker.position))
	_check(marker.position.x > 290.0,
		"W4.17 marker sits compass-adjacent right of the strip (x=%.1f)" % marker.position.x)
	_check(str(marker.texture.resource_path) == "res://assets/ue/Raw/Art/UI/Icons/T_Glyph_SafeRoom.png",
		"W4.18 marker keeps the authored safe-room glyph")
	hud.call("set_safe_room_linked", true)
	await _wait(1)
	_check(marker.visible, "W4.19 set_safe_room_linked(true) shows the anchored marker")
	hud.call("set_safe_room_linked", false)
	await _wait(1)
	_check(not marker.visible, "W4.20 set_safe_room_linked(false) hides it (contract kept)")
	hud.queue_free()
	await _wait(2)


# --- 3. H-H23 + #346: No Contract earned rows ----------------------------------


func _post_match_no_contract_checks() -> void:
	var gs: Node = _gs()
	var ss: Node = _ss()
	_check(gs != null and ss != null, "W4.21 GameState + SaveSystem present")
	if gs == null or ss == null:
		return
	var free_snap: bool = bool(gs.get("free_play"))
	var clean_snap: bool = bool(gs.get("cleanout_run"))
	var xp_snap: Dictionary = ss.call("last_xp_award_detail") as Dictionary
	var no_contract_label: String = UIStringsScript.raw(
		"ST_PostMatch",
		"XP.Breakdown.Contract.NoContract",
		"No Contract",
	)
	var unsuccessful_label: String = UIStringsScript.raw(
		"ST_PostMatch",
		"XP.Breakdown.Contract.Unsuccessful",
		"Contract Unsuccessful",
	)
	# Credited free-play getaway: earned rows + No Contract label.
	gs.set("free_play", true)
	gs.set("cleanout_run", false)
	ss.set("_last_xp_award", {"awarded": 131, "calculated": 131, "reason": "credited",
		"difficulty": 1, "contract_xp": 21, "mission_xp": 22, "extraction_xp": 83,
		"time_xp": 7, "difficulty_mult": 1.0, "ftue_xp": 0,
		"major_loot": { "count": 1, "xp": 6 }, "minor_loot": { "count": 2, "xp": 4 },
		"matchmaking_bonus": 0, "coop_bonus": 0, "no_contract": true,
		"xp_before": 1000, "xp_after": 1131, "level_before": 1, "level_after": 1})
	var scr: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	root.add_child(scr)
	await _wait(3)
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 131)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var text: String = _labels_text(scr)
	_check(
		text.find(no_contract_label) >= 0,
		"W4.22 No Contract escape shows the '%s' label" % no_contract_label,
	)
	for want: String in ["+21", "+22", "+83", "+7", "+6", "+4"]:
		_check(text.find(want) >= 0, "W4.23 No Contract escape shows earned row %s" % want)
	_check(text.find(unsuccessful_label) < 0, "W4.24 No Contract escape shows no Unsuccessful row")
	# Cleanout control: zeros stay zeros.
	gs.set("free_play", false)
	gs.set("cleanout_run", true)
	ss.set("_last_xp_award", {"awarded": 0, "reason": "cleanout", "difficulty": 1,
		"base": 0, "contract_xp": 0, "mission_xp": 0, "extraction_xp": 0,
		"time_xp": 0, "difficulty_mult": 1.0, "ftue_xp": 0,
		"major_loot": { "count": 0, "xp": 0 }, "minor_loot": { "count": 0, "xp": 0 },
		"matchmaking_bonus": 0, "coop_bonus": 0, "no_contract": true,
		"xp_before": 1000, "xp_after": 1000, "level_before": 1, "level_after": 1})
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 0)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var clean_text: String = _labels_text(scr)
	_check(clean_text.find(no_contract_label) >= 0 and clean_text.find("+0") >= 0,
		"W4.25 cleanout keeps the zero rows under the No Contract label")
	_check(clean_text.find("Mission Unsuccessful") >= 0,
		"W4.26 cleanout keeps the Unsuccessful mission row")
	# Captured run after a credited free-play escape in the same session:
	# the stale credited detail must not supply earned rows.
	gs.set("free_play", true)
	gs.set("cleanout_run", false)
	ss.set("_last_xp_award", {"awarded": 131, "calculated": 131, "reason": "credited",
		"difficulty": 1, "contract_xp": 21, "mission_xp": 22, "extraction_xp": 83,
		"time_xp": 7, "difficulty_mult": 1.0, "ftue_xp": 0,
		"major_loot": { "count": 1, "xp": 6 }, "minor_loot": { "count": 2, "xp": 4 },
		"matchmaking_bonus": 0, "coop_bonus": 0, "no_contract": true,
		"xp_before": 1000, "xp_after": 1131, "level_before": 1, "level_after": 1})
	scr.call("open_result", false, 0, {}, 0)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var captured_text: String = _labels_text(scr)
	_check(captured_text.find("Mission Unsuccessful") >= 0 and captured_text.find("+0") >= 0,
		"W4.26b captured run after credited free-play shows zero/Unsuccessful rows")
	_check(captured_text.find("+21") < 0 and captured_text.find("+83") < 0,
		"W4.26c captured run does not reuse stale credited rows (+21/+83 absent)")
	gs.set("free_play", free_snap)
	gs.set("cleanout_run", clean_snap)
	ss.set("_last_xp_award", xp_snap)
	scr.queue_free()
	await _wait(2)


# --- 4. H-H12: device-glyph pickpocket prompt ----------------------------------


func _prompt_glyph_checks() -> void:
	var guard_script: GDScript = load(GUARD_SCRIPT) as GDScript
	_check(guard_script != null, "W4.27 guard_ai.gd loads")
	var device_snap: String = InputGlyphsScript.current_device()
	InputGlyphsScript.set_device(InputGlyphsScript.DEVICE_KB)
	var g: Node = guard_script.new() as Node
	g.set("carried_item", { "kind": "loot", "name": "Coin Purse", "id": "coin1", "value": 5 })
	var prompt: String = str(g.call("get_interact_prompt"))
	_check(prompt == InputGlyphsScript.prompt("interact", "PICK POCKET"),
		"W4.28 pickpocket prompt is device-wired (got '%s')" % prompt)
	_check(prompt == "[F] PICK POCKET",
		"W4.29 KBM prompt keeps the pinned shape (got '%s')" % prompt)
	g.set("state", 5) # Alertness.KNOCKED_OUT
	var loot_prompt: String = str(g.call("get_interact_prompt"))
	_check(loot_prompt == "[F] LOOT Coin Purse",
		"W4.30 KO loot prompt keeps the pinned shape (got '%s')" % loot_prompt)
	InputGlyphsScript.set_device(InputGlyphsScript.DEVICE_PAD)
	g.set("state", 0) # back to NEUTRAL: the pad check covers PICK POCKET
	var pad_prompt: String = str(g.call("get_interact_prompt"))
	_check(pad_prompt == InputGlyphsScript.prompt("interact", "PICK POCKET") and pad_prompt != "[F] PICK POCKET",
		"W4.31 pad prompt follows the active device glyph (got '%s')" % pad_prompt)
	InputGlyphsScript.set_device(device_snap)
	var belt: Node3D = (load(BELT_SCRIPT) as GDScript).new() as Node3D
	_check(str(belt.call("get_interact_prompt")) == "[F] PICK POCKET",
		"W4.32 ownerless belt proxy keeps the pinned fallback")
	g.free()
	belt.free()
	await _wait(1)


# --- 5. H-H29: deferred hide survives freed nodes --------------------------------


func _deferred_hide_checks() -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "W4DeferredHud"
	root.add_child(hud)
	await _wait(3)
	var loot_script: GDScript = load("res://src/interact/loot_item.gd") as GDScript
	var loot: Area3D = loot_script.new() as Area3D
	loot.name = "W4LootValid"
	loot.set("loot_tier", "major") # label starts visible; the path must hide it
	root.add_child(loot)
	var lbl: Variant = loot.get("label")
	_check(lbl is Label3D and (lbl as Label3D).visible,
		"W4.33a major loot label starts visible")
	await _wait(4)
	lbl = loot.get("label")
	_check(lbl is Label3D and not (lbl as Label3D).visible,
		"W4.33 grouped loot label hides via the deferred path")
	var doomed: Area3D = loot_script.new() as Area3D
	doomed.name = "W4LootDoomed"
	root.add_child(doomed)
	root.remove_child(doomed)
	doomed.queue_free()
	await _wait(4)
	_check(is_instance_valid(hud), "W4.34 HUD survives a freed node on the deferred path")
	var loot2: Area3D = loot_script.new() as Area3D
	loot2.name = "W4LootAfter"
	loot2.set("loot_tier", "major")
	root.add_child(loot2)
	await _wait(4)
	var lbl2: Variant = loot2.get("label")
	_check(lbl2 is Label3D and not (lbl2 as Label3D).visible,
		"W4.35 path keeps working after the freed node")
	(lbl2 as Label3D).visible = true # re-show: the WeakRef call must hide it
	hud.call("_hide_loot_label_if_grouped", weakref(loot2))
	_check(lbl2 is Label3D and not (lbl2 as Label3D).visible,
		"W4.36 WeakRef-shaped deferred call resolves (no Object-convert error)")
	loot.queue_free()
	loot2.queue_free()
	hud.queue_free()
	await _wait(2)


# --- 6. H-H24 pins: ping wheel ---------------------------------------------------


func _ping_pin_checks() -> void:
	var ping_script: GDScript = load(PING_SCRIPT) as GDScript
	_check(ping_script != null, "W4.37 ping_radial_ui.gd loads")
	if ping_script == null:
		return
	# T09-05: sector 4 is PingSystem.Context.Going ("ALERT") in DA order.
	_check(str(ping_script.call("sector_label", 4)) == "ALERT",
		"W4.38 ping sector 4 is ALERT (KF040, DA order)")
	var cancel: String = str(ping_script.call("cancel_text"))
	_check(cancel.find("TO CANCEL") >= 0 and cancel.begins_with("["),
		"W4.39 ping cancel line keeps the device keycap (got '%s')" % cancel)
