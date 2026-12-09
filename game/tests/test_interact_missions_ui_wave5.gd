extends SceneTree
## Wave 5 w5-interact-missions-ui behaviour suite (H-M17..H-M24 MEDIUMs).
##
## Pins every behavior this lane changed, plus executable proof pins for the
## sub-claims verified as already-landed at HEAD (no code change there):
##   M18 loot_tag on spawned container loot (bucket + fallback paths).
##   M18 _deposit_stash re-prompts on EVERY failed deposit (no was_open gate).
##   M19 carry() preserves fact/quest provenance in the carried entry.
##   M19 set_highlighted restores the spawn label policy, never invents it.
##   M23 gramophone prompt is the authored bare verb (KF09); no MUSIC noun.
##   M23 map-table reticle keeps ENTER MATCH (KF10#3) beside the authored
##   Prepare-for-Mission card (KF10#1): coexistence, not a conflict.
##   M24 crank prompt re-renders on device swap; prompt rows wrap, never clip.
##   M21 respawn readout window 0:04..0:00, hidden above 5 s (behavioral).
##   M17/M21-gloat/M22 landed wiring (source pins with file:line evidence in
##   the audit reply; suite 153 already pins the live spectate behavior).
##
## Run:
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 900 tools/godot --headless --path game --script res://tests/test_interact_missions_ui_wave5.gd"

const LOOT_ITEM_SCRIPT := "res://src/interact/loot_item.gd"
const LOOT_INVENTORY_SCRIPT := "res://src/interact/loot_inventory.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const GRAMO_SCRIPT := "res://src/missions/den_interactables/den_gramophone_area.gd"
const MAPTABLE_SCRIPT := "res://src/missions/den_interactables/den_map_table_area.gd"
const ESCAPE_SCRIPT := "res://src/interact/escape_gate.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _func_body(src: String, func_name: String) -> String:
	var start: int = src.find("func " + func_name)
	if start < 0:
		return ""
	var rest: String = src.substr(start)
	var nl: int = rest.find("\nfunc ")
	if nl < 0:
		return rest
	return rest.substr(0, nl)


func _run() -> void:
	InputGlyphs.set_device("kb")
	var loot_item_script: GDScript = load(LOOT_ITEM_SCRIPT) as GDScript
	var loot_inventory_script: GDScript = load(LOOT_INVENTORY_SCRIPT) as GDScript
	var container_script: GDScript = load(CONTAINER_SCRIPT) as GDScript
	_check(loot_item_script != null, "loot_item.gd loads")
	_check(loot_inventory_script != null, "loot_inventory.gd loads")
	_check(container_script != null, "loot_container.gd loads")
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(gs != null, "GameState autoload is present")
	if gs == null:
		printerr("W5_INTERACT_MISSIONS_UI_SUMMARY: fails=1 checks=%d" % checks)
		quit(1)
		return

	# --- 1. M18: tag_for_tier_row resolves the authored LootTag ---------------
	var entries: Array = []
	var csv: Variant = loot_item_script.call("interactables")
	if csv is Dictionary:
		entries = ((csv as Dictionary).get("loot", {}) as Dictionary).get("minor", {}).get("entries", [])
	var want_tag: String = ""
	for e_v: Variant in entries:
		if e_v is Dictionary and str((e_v as Dictionary).get("key", "")) == "JewelKnife":
			want_tag = str((e_v as Dictionary).get("loot_tag", ""))
	_check(want_tag != "", "live data has a JewelKnife loot_tag to resolve (data=%s)" % want_tag)
	var jewel_tag: String = str(loot_item_script.call("tag_for_tier_row", "minor", "JewelKnife"))
	_check(jewel_tag == want_tag,
		"tag_for_tier_row resolves the bucket row (got=%s)" % jewel_tag)
	_check(str(loot_item_script.call("tag_for_tier_row", "minor", "NoSuchRow")) == "",
		"tag_for_tier_row fails closed on unknown rows")
	_check(str(loot_item_script.call("tag_for_tier_row", "minor", "")) == "",
		"tag_for_tier_row fails closed on empty rows")

	# --- 2. M18: _open_container stamps loot_tag on spawned loot --------------
	var host := Node3D.new()
	host.name = "W5Host"
	root.add_child(host)
	await process_frame
	var container: Area3D = container_script.new() as Area3D
	container.set("loot_tier", "minor")
	container.set("spawn_index", 0)
	host.add_child(container)
	await process_frame
	container.call("_open_container")
	await process_frame
	var spawned: Node = null
	for c: Node in host.get_children():
		if c != container and str(c.get_script().resource_path).ends_with("loot_item.gd"):
			spawned = c
	_check(spawned != null, "container spawn produces a loot item")
	if spawned != null:
		_check(str(spawned.get("loot_tag")) != "",
			"spawned container loot keeps its loot_tag (got=%s)" % str(spawned.get("loot_tag")))
		_check(str(spawned.get("loot_tag")).begins_with("Loot."),
			"spawned loot_tag is an authored tag (got=%s)" % str(spawned.get("loot_tag")))

	# --- 3. M18: _deposit_stash re-prompts on every failed deposit -------------
	var toast_mock := ToastMock.new()
	toast_mock.add_to_group("hud")
	root.add_child(toast_mock)
	await process_frame
	var stash_box: Area3D = container_script.new() as Area3D
	stash_box.set("stash_uses", 0)
	root.add_child(stash_box)
	await process_frame
	gs.set("carried_loot", [])
	stash_box.call("_deposit_stash", null)
	stash_box.call("_deposit_stash", null)
	_check(toast_mock.toasts.size() == 2,
		"spent stash re-prompts on every press (toasts=%d)" % toast_mock.toasts.size())
	_check(bool(stash_box.get("opened")), "failed deposit still opens the lid (T2-19-B)")

	# --- 4. M19: carry() preserves fact/quest provenance -----------------------
	var snap: Dictionary = {
		"carried": (gs.get("carried_loot") as Array).duplicate(true),
		"value": gs.get("loot_value"),
		"collected": gs.get("loot_collected"),
		"tracking": gs.get("carried_tracking_active"),
	}
	gs.set("carried_loot", [])
	var fact_item: Node = loot_item_script.new() as Node
	fact_item.set("loot_tier", "minor")
	fact_item.set("value", 45)
	fact_item.set("item_name", "W5 Fact Relic")
	fact_item.set("display_name", "W5 Fact Relic")
	fact_item.set("loot_tag", "Loot.Minor.JewelKnife")
	var w5_facts: Array[String] = ["Fact.W5"]
	fact_item.set("fact_ids", w5_facts)
	fact_item.set("fact_params", { "k": 1 })
	fact_item.set("fact_source", "test")
	fact_item.set("personal_quest_id", "")
	fact_item.set("authored_actor_class", "BP_W5_C")
	var carried: Dictionary = loot_inventory_script.call("carry", fact_item, null) as Dictionary
	_check(bool(carried.get("ok", false)), "fact-bearing item carries ok")
	var entry: Dictionary = carried.get("entry", {}) as Dictionary
	_check((entry.get("fact_ids", []) as Array) == w5_facts, "carried entry keeps fact_ids")
	_check(int((entry.get("fact_params", {}) as Dictionary).get("k", 0)) == 1,
		"carried entry keeps fact_params")
	_check(str(entry.get("fact_source", "")) == "test", "carried entry keeps fact_source")
	_check(str(entry.get("authored_actor_class", "")) == "BP_W5_C",
		"carried entry keeps authored_actor_class")
	gs.set("carried_loot", snap["carried"] as Array)
	gs.set("loot_value", int(snap["value"]))
	gs.set("loot_collected", int(snap["collected"]))
	gs.set("carried_tracking_active", bool(snap["tracking"]))
	fact_item.free()

	# --- 5. M19: set_highlighted never invents label visibility ----------------
	var minor_item: Node = loot_item_script.new() as Node
	minor_item.set("loot_tier", "minor")
	root.add_child(minor_item)
	await process_frame
	await process_frame
	var minor_lbl: Variant = minor_item.get("label")
	_check(minor_lbl is Label3D and not (minor_lbl as Label3D).visible,
		"minor loot label starts hidden (spawn policy)")
	minor_item.call("set_highlighted", true)
	_check(not (minor_lbl as Label3D).visible,
		"highlight(true) does not re-show a minor label")
	var major_item: Node = loot_item_script.new() as Node
	major_item.set("loot_tier", "major")
	root.add_child(major_item)
	await process_frame
	await process_frame
	var major_lbl: Variant = major_item.get("label")
	_check(major_lbl is Label3D and (major_lbl as Label3D).visible,
		"major loot label starts visible (spawn policy)")
	major_item.call("set_highlighted", false)
	_check((major_lbl as Label3D).visible,
		"highlight(false) keeps the major spawn policy (no invented hide)")
	minor_item.queue_free()
	major_item.queue_free()

	# --- 6. M23: gramophone bare verb; map-table coexistence -------------------
	var gramo_script: GDScript = load(GRAMO_SCRIPT) as GDScript
	var map_script: GDScript = load(MAPTABLE_SCRIPT) as GDScript
	_check(gramo_script != null, "den_gramophone_area.gd loads")
	_check(map_script != null, "den_map_table_area.gd loads")
	var gramo: Area3D = null
	var map_table: Area3D = null
	if gramo_script != null:
		gramo = gramo_script.new() as Area3D
	if map_script != null:
		map_table = map_script.new() as Area3D
	if gramo != null:
		var gp: String = str(gramo.call("get_interact_prompt"))
		_check(gp.to_upper().find("TURN ON") >= 0, "gramophone prompt is TURN ON (got=%s)" % gp)
		_check(gp.to_upper().find("MUSIC") < 0, "gramophone prompt has no MUSIC noun (got=%s)" % gp)
		gramo.set("playing", true)
		var gp_off: String = str(gramo.call("get_interact_prompt"))
		_check(
			gp_off.to_upper().find("TURN OFF") >= 0,
			"gramophone prompt flips to TURN OFF (got=%s)" % gp_off,
		)
		gramo.free()
	if map_table != null:
		var mp: String = str(map_table.call("get_interact_prompt"))
		_check(mp.find("ENTER MATCH") >= 0,
			"map-table reticle keeps ENTER MATCH per KF10#3 (got=%s)" % mp)
		map_table.free()

	# --- 7. M24 + M21: HUD prompt rows, crank refresh, respawn window ----------
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	_check(hud_script != null, "hud.gd loads")
	var hud: CanvasLayer = null
	if hud_script != null:
		hud = (hud_script.new() as CanvasLayer)
		hud.name = "W5Hud"
		root.add_child(hud)
		await process_frame
		await process_frame
	if hud != null:
		var crank_lbl: Label = hud.get("_crank_prompt_lbl") as Label
		var primary: Label = hud.get("interact_lbl") as Label
		var secondary: Label = hud.get("_prompt_secondary_lbl") as Label
		_check(crank_lbl != null and crank_lbl.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART,
			"crank prompt wraps instead of clipping")
		_check(primary != null and primary.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART,
			"primary prompt wraps instead of clipping")
		_check(secondary != null and secondary.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART,
			"secondary prompt wraps instead of clipping")
		_check(crank_lbl != null and not crank_lbl.clip_text, "crank prompt never hard-clips")
		var kb_text: String = str(hud.call("_crank_prompt_text"))
		_check(kb_text.to_upper().find("CRANK") >= 0, "crank text names CRANK (got=%s)" % kb_text)
		InputGlyphs.set_device("pad")
		hud.call("_on_input_device_changed", "pad")
		var pad_text: String = str((hud.get("_crank_prompt_lbl") as Label).text)
		_check(pad_text == str(hud.call("_crank_prompt_text")),
			"device swap re-renders the crank prompt (got=%s)" % pad_text)
		_check(pad_text != kb_text,
			"crank glyph follows the device (kb=%s pad=%s)" % [kb_text, pad_text])
		InputGlyphs.set_device("kb")
		# --- 7b. PR #350 / M4 #7: prompt labels shrink-wrap (UE PromptHorzBox).
		# UE BPUI_Hud_InteractPromptLine PromptHorzBox: keycap slots padding
		# 5 px/side, text slot Fill — the group shrink-wraps, no fixed 380 px
		# row allocation. The old EXPAND_FILL + centered-text pin put a short
		# prompt's text ~160-230 px from the keycap (A1 00:47/00:52/00:55/
		# 02:05; NOTES M4). SHRINK_CENTER + LEFT keeps the same no-wrap/no-clip
		# intent: authored prompts hold one line, long invented strings wrap
		# inside the row (row extent unchanged). This pins allocated size.
		_check(primary.size_flags_horizontal == Control.SIZE_SHRINK_CENTER,
			"primary prompt shrink-wraps with the keycap (UE PromptHorzBox)")
		_check(secondary.size_flags_horizontal == Control.SIZE_SHRINK_CENTER,
			"secondary prompt shrink-wraps with the keycap (UE PromptHorzBox)")
		_check(primary.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT,
			"primary prompt text hugs the keycap (UE PromptHorzBox)")
		_check(secondary.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT,
			"secondary prompt text hugs the keycap (UE PromptHorzBox)")
		hud.call("_set_prompt", "[F] OPEN")
		hud.call("_set_secondary_prompt", "[F] [HOLD] TAKEDOWN")
		await process_frame
		await process_frame
		var primary_row: Control = primary.get_parent() as Control
		var secondary_row: Control = secondary.get_parent() as Control
		_check(primary_row != null and absf(primary_row.size.x - 380.0) < 1.0,
			"primary row is the fixed 380 px (got=%.1f)" % (primary_row.size.x if primary_row != null else -1.0))
		_check(secondary_row != null and absf(secondary_row.size.x - 380.0) < 1.0,
			"secondary row is the fixed 380 px (got=%.1f)" % (secondary_row.size.x if secondary_row != null else -1.0))
		_check(primary.get_visible_line_count() <= 1,
			"authored OPEN holds one line (got=%d)" % primary.get_visible_line_count())
		_check(secondary.get_visible_line_count() <= 1,
			"authored TAKEDOWN holds one line (got=%d)" % secondary.get_visible_line_count())
		_check(primary.size.x > 100.0 and primary.size.x <= 380.0,
			"primary label allocated row width (got=%.1f)" % primary.size.x)
		hud.call("_set_prompt", "[F] " + "VERY LONG INVENTED PROMPT WORD ".repeat(12))
		await process_frame
		await process_frame
		_check(primary.get_visible_line_count() > 1,
			"long prompt wraps inside the row (lines=%d)" % primary.get_visible_line_count())
		_check(primary.size.x <= 380.0,
			"wrapped prompt stays within the 380 px row (got=%.1f)" % primary.size.x)
		hud.call("_set_prompt", "")
		hud.call("_set_secondary_prompt", "")
		var downed: Label = hud.get("downed_lbl") as Label
		hud.call("set_downed_display", true, 7.0)
		_check(
			downed != null and not downed.visible,
			"respawn readout hidden above 5 s (M21 KF053-055)",
		)
		hud.call("set_downed_display", true, 2.5)
		_check(downed.visible and downed.text.find("0:03") >= 0,
			"respawn readout shows 0:03 in-window (got=%s)" % downed.text)
		hud.call("set_downed_display", true, 0.0)
		_check(downed.visible and downed.text.find("0:00") >= 0,
			"respawn readout reaches 0:00 (got=%s)" % downed.text)

	# --- 8. Landed-wiring source pins (proof-of-fixed/closed evidence) ---------
	var mc_src: String = FileAccess.get_file_as_string(MISSION_SCRIPT)
	_check(mc_src.find("_begin_escape_spectate()") >= 0,
		"escape path arms spectate before show_result (M17)")
	var endgame_body: String = _func_body(mc_src, "_start_endgame")
	_check(endgame_body.find("QuestObjectiveComplete") >= 0,
		"endgame raises the authored quest-complete toast (M22)")
	_check(endgame_body.find("MAGIC DOOR HAS BEEN SUMMONED") < 0,
		"endgame prints no invented magic-door line (M22)")
	var respawn_body: String = _func_body(mc_src, "_enter_respawn_loop")
	_check(respawn_body.find("_play_knockout_gloat()") >= 0,
		"knockout gloat fires from the 5 s respawn arming (M21)")
	var hud_src: String = FileAccess.get_file_as_string(HUD_SCRIPT)
	_check(hud_src.find("Spectator.ViewNextPlayer") >= 0 and hud_src.find("Spectator.ViewPreviousPlayer") >= 0
		and hud_src.find("Loading...") >= 0,
		"live extraction shows VIEW NEXT/PREV + LOADING (M17 KF102-104)")
	var gate_script: GDScript = load(ESCAPE_SCRIPT) as GDScript
	_check(gate_script != null, "escape_gate.gd loads")
	if gate_script != null:
		var gate: Node = gate_script.new() as Node
		_check(not bool(gate.call("begin_spectate")),
			"solo/headless gate never spectates (M17 gate)")
		gate.free()

	host.queue_free()
	stash_box.queue_free()
	toast_mock.queue_free()
	if hud != null:
		hud.queue_free()
	await process_frame

	if fails == 0:
		print("W5_INTERACT_MISSIONS_UI_SUMMARY: fails=0 checks=%d" % checks)
	else:
		print("W5_INTERACT_MISSIONS_UI_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


class ToastMock extends Node:
	var toasts: Array[String] = []

	func show_toast(text: String) -> void:
		toasts.append(text)
