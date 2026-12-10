extends SceneTree
## Bug-hunt M08 verification suite (#379, #380, #387, #388, #389, #390, #254.3).
##
## Covers:
##   1. #379: live spectate stays open until advanced (cycle_spectate wired
##      through HUD input), single Continue out of the HUD rack-up (legacy
##      result panel hidden behind PostMatchUI), KF104 Page 1 haul/headers.
##   2. #380: _expected_xp includes loot_xp so a non-FTUE win never renders a
##      bogus Finished Tutorial XP row.
##   3. #387: vault markers sync only when the world/tab signature changes
##      (not every _process frame); unmapped vaults default to "basement".
##   4. #388: LoadingScreen gold logo / no progress bar or %; ClueReaderUI
##      skewed undimmed parchment, no title, continue pill beneath; Lockpick
##      port headings hidden and PIN SET status replaced by the prompt.
##   5. #389: _set_prompt consults InputGlyphs.text("interact"); UIToast
##      honors duration_s; PRESET_CENTER_* controls use offsets not position.
##   6. #390: has_incorrect_vault_key ignores the generic key_vault bridge;
##      gramophone toggles playing while AudioManager is absent.
##   7. #254.3: contract-table splash grow/shrink runs identically per map.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_bughunt_m08_postmatch_hud.gd

const HUD_SCRIPT := "res://src/ui/hud.gd"
const POST_MATCH_SCRIPT := "res://src/ui/post_match_ui.gd"
const LOADING_SCRIPT := "res://src/ui/loading_screen.gd"
const CLUE_READER_SCRIPT := "res://src/ui/clue_reader_ui.gd"
const TOAST_SCRIPT := "res://src/ui/ui_toast.gd"
const CONTRACT_TABLE_SCRIPT := "res://src/ui/contract_table_ui.gd"
const GRAMOPHONE_SCRIPT := "res://src/missions/den_interactables/den_gramophone_area.gd"
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ProgressionScript := preload("res://src/core/progression.gd")

var fails: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame


func _key_event(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	return ev


func _labels_text(node: Node) -> String:
	var out: PackedStringArray = []
	for l: Node in node.find_children("*", "Label", true, false):
		out.append((l as Label).text)
	for b: Node in node.find_children("*", "Button", true, false):
		out.append((b as Button).text)
	return "\n".join(out)


func _row_value_text(node: Node, label_substr: String) -> String:
	for l: Node in node.find_children("*", "Label", true, false):
		if (l as Label).text.contains(label_substr):
			return (l as Label).text
	return ""


func _run() -> void:
	var gs: Node = get_root().get_node_or_null("GameState")
	_check(gs != null, "GameState autoload present", "GameState autoload missing")
	if gs == null:
		print("M08_SUMMARY: fails=", fails)
		quit(1)
		return
	await _test_expected_xp_loot(gs)
	await _test_postmatch_haul_and_headers()
	await _test_hud_spectate_continue_and_prompts()
	await _test_map_markers(gs)
	await _test_loading_and_clue_reader()
	await _test_toast_duration()
	await _test_keys_and_gramophone(gs)
	await _test_contract_table_animation()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	print("M08_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)


func _test_expected_xp_loot(gs: Node) -> void:
	var ss: Node = get_root().get_node_or_null("SaveSystem")
	_check(ss != null, "SaveSystem autoload present", "SaveSystem missing")
	if ss == null:
		return
	var free_snap: bool = bool(gs.get("free_play"))
	var clean_snap: bool = bool(gs.get("cleanout_run"))
	var diff_snap: int = int(gs.get("difficulty"))
	var elapsed_snap: float = float(gs.get("elapsed_sec"))
	var award_snap: Variant = ss.get("_last_xp_award")
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	gs.set("difficulty", 1)
	gs.set("elapsed_sec", 600.0)
	ss.set("_last_xp_award", {
		"reason": "credited", "awarded": 0, "ftue": false,
		"major_loot": {
			"count": 1,
			"xp": ProgressionScript.xp_award("major_loot", { "count": 1 }),
		},
		"minor_loot": {
			"count": 1,
			"xp": ProgressionScript.xp_award("minor_loot", { "count": 1 }),
		},
		"coop_bonus": 0,
	})
	var scr: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(scr)
	await _wait(3)
	scr.call("open_result", true, 1200, { "contract_order": 2 }, 100)
	await _wait(2)
	var minutes: float = 600.0 / 60.0
	var loot_xp: int = ProgressionScript.xp_award("major_loot", { "count": 1 }) \
		+ ProgressionScript.xp_award("minor_loot", { "count": 1 })
	var base: int = ProgressionScript.xp_award("contracts") \
		+ ProgressionScript.xp_award("mission") \
		+ ProgressionScript.xp_award("win") \
		+ ProgressionScript.xp_award("time", { "minutes": minutes }) \
		+ loot_xp
	var expected: int = int(roundf(float(base) * ProgressionScript.difficulty_xp_multiplier(1)))
	var got: int = int(scr.call("_expected_xp"))
	_check(got == expected,
		"#380 _expected_xp includes loot_xp (expected=%d got=%d)" % [expected, got],
		"#380 _expected_xp omits loot_xp (expected=%d got=%d)" % [expected, got])
	# Full-screen behaviour: awarding exactly the expected total on a
	# non-FTUE win must not render the Finished Tutorial remainder row.
	scr.call("open_result", true, 1200, { "contract_order": 2 }, expected)
	await _wait(2)
	scr.call("set_page", 2)
	await _wait(2)
	var ftue_label: String = UIStringsScript.st_text(
		"ST_PostMatch",
		"XP.Breakdown.FinishedTutorial",
		"",
	)
	var total_text: String = _labels_text(scr.get("_total_box") as Node)
	_check(ftue_label == "" or not total_text.contains(ftue_label),
		"#380 no bogus Finished Tutorial row on non-FTUE win",
		"#380 bogus Finished Tutorial row rendered (label='%s' total='%s')" % [
			ftue_label,
			total_text,
		])
	scr.queue_free()
	await _wait(2)
	ss.set("_last_xp_award", award_snap)
	gs.set("free_play", free_snap)
	gs.set("cleanout_run", clean_snap)
	gs.set("difficulty", diff_snap)
	gs.set("elapsed_sec", elapsed_snap)


func _test_postmatch_haul_and_headers() -> void:
	var ss: Node = get_root().get_node_or_null("SaveSystem")
	var gs: Node = get_root().get_node_or_null("GameState")
	if ss == null or gs == null:
		_check(false, "haul test prereqs", "haul test prereqs missing")
		return
	var data: Dictionary = ss.get("data") as Dictionary
	var last_snap: Variant = data.get("last_match", {})
	var free_snap: bool = bool(gs.get("free_play"))
	var clean_snap: bool = bool(gs.get("cleanout_run"))
	gs.set("free_play", false)
	gs.set("cleanout_run", false)
	data["last_match"] = {
		"match_id": "m08haul", "kept": 2845, "original": 3635,
		"money_taken": 4635, "stashed": 790, "reward": 1000, "score": 2845,
		"carried": [],
	}
	var scr: CanvasLayer = (load(POST_MATCH_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(scr)
	await _wait(3)
	scr.call("open_result", true, 4635, { "contract_order": 2 }, 60)
	await _wait(2)
	var text: String = _labels_text(scr)
	_check(not text.contains("Loot Earned"),
		"#379 Page 1 drops the Loot Earned block (KF104)",
		"#379 Page 1 still prints Loot Earned")
	_check(not text.contains("Loot Lost"),
		"#379 Page 1 drops the Loot Lost block (KF104)",
		"#379 Page 1 still prints Loot Lost")
	var haul_label: String = UIStringsScript.st_text("ST_Screens", "Screen.Label.TotalHaul", "")
	var haul_box: Node = scr.get("_haul_box") as Node
	var haul_texts: Array[String] = []
	for l: Node in haul_box.find_children("*", "Label", true, false):
		haul_texts.append((l as Label).text)
	var haul_total: String = ""
	for i: int in range(haul_texts.size()):
		if haul_label != "" and haul_texts[i].contains(haul_label) and i + 1 < haul_texts.size():
			haul_total = haul_texts[i + 1]
	_check(haul_total.contains("4,635") or haul_total.contains("4635"),
		"#379 Total Haul = Cash in Hand + Stashed + Mission Bonus (got '%s')" % haul_total,
		"#379 Total Haul does not sum cash+stash+bonus (got '%s')" % haul_total)
	var status_lbl: Label = scr.get("_status_lbl") as Label
	_check(status_lbl != null and not status_lbl.visible,
		"#379 Page 1 shows one header on a win (MISSION SUCCESS! replaces status)",
		"#379 Page 1 renders both success and status headers")
	scr.queue_free()
	await _wait(2)
	data["last_match"] = last_snap
	gs.set("free_play", free_snap)
	gs.set("cleanout_run", clean_snap)


func _test_hud_spectate_continue_and_prompts() -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(hud)
	await _wait(5)
	_check(hud != null, "HUD builds headlessly", "HUD failed to build")
	if hud == null:
		return
	# --- #389 preset offsets (built at any root size, offsets are absolute).
	var clue_lbl: Label = hud.get("clue_toast_lbl") as Label
	_check(clue_lbl != null and is_equal_approx(clue_lbl.offset_left, -280.0)
		and is_equal_approx(clue_lbl.offset_right, 280.0)
		and is_equal_approx(clue_lbl.offset_top, 56.0),
		"#389 PRESET_CENTER_* controls use offsets, not post-layout position",
		"#389 clue toast offsets drifted (l=%s r=%s t=%s)" % [
			str(clue_lbl.offset_left) if clue_lbl != null else "?",
			str(clue_lbl.offset_right) if clue_lbl != null else "?",
			str(clue_lbl.offset_top) if clue_lbl != null else "?"])
	# --- #389 prompt glyph follows the interact action on the pad device.
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	hud.call("_set_prompt", "[E] Open Door")
	var keycap_lbl: Label = hud.get("_prompt_keycap_lbl") as Label
	var want_key: String = InputGlyphs.text("interact")
	_check(keycap_lbl != null and keycap_lbl.text.to_upper() == want_key.to_upper()
		and want_key != "" and want_key.to_upper() == "X",
		"#389 _set_prompt keycap follows InputGlyphs.text(interact) on pad (got '%s' want '%s')" % [
			keycap_lbl.text if keycap_lbl != null else "?", want_key],
		"#389 _set_prompt hardcodes F on pad (got '%s' want '%s')" % [
			keycap_lbl.text if keycap_lbl != null else "?", want_key])
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	hud.call("_set_prompt", "")
	# --- #388 lockpick port headings hidden; PIN SET replaced by prompt.
	var lp_title: Label = hud.get("_lockpick_title_lbl") as Label
	var lp_track: Label = hud.get("_lockpick_track_lbl") as Label
	_check(lp_title != null and not lp_title.visible and lp_track != null and not lp_track.visible,
		"#388 lockpick port headings (LOCKPICKING / TUMBLER) hidden",
		"#388 lockpick port headings still visible")
	hud.set("_lockpick_active", true)
	hud.set("_lockpick_tracks", [{
		"duration_s": 10.0,
		"defined_sections": [
			{ "start_s": 0.0, "end_s": 2.0 }, { "start_s": 4.0, "end_s": 6.0 },
		],
	}] as Array)
	hud.call("_init_lockpick_track", 0)
	hud.set("_lockpick_cursor_t", 1.0)
	hud.call("_attempt_lockpick_strike")
	var lp_status: Label = hud.get("_lockpick_status_lbl") as Label
	_check(lp_status != null and not lp_status.text.contains("PIN SET"),
		"#388 successful strike returns to the authored prompt copy (got '%s')" % (lp_status.text if lp_status != null else "?"),
		"#388 successful strike still prints PIN SET port copy (got '%s')" % (lp_status.text if lp_status != null else "?"))
	hud.set("_lockpick_active", false)
	# --- #379 live spectate window.
	hud.call("show_result", true, 10, {})
	await _wait(2)
	var fake := FakeMission.new()
	fake.name = "M08FakeMission"
	get_root().add_child(fake)
	fake.add_to_group("mission")
	hud.call("_show_live_extraction", fake)
	await _wait(3)
	var live_v: Variant = hud.get("_spectate_live")
	_check(live_v == true,
		"#379 spectate window stays live after extraction",
		"#379 spectate ended immediately (live=%s)" % str(live_v))
	var pm: Variant = hud.get("_post_match_ui")
	var pm_open: bool = pm != null and is_instance_valid(pm as Node) and bool((pm as Node).call("is_open"))
	_check(
		not pm_open,
		"#379 PostMatchUI does not open during spectate",
		"#379 PostMatchUI opened during spectate",
	)
	hud.call("_input", _key_event(KEY_RIGHT))
	await _wait(1)
	_check(fake.cycles >= 1, "#379 RIGHT cycles the spectate target via HUD input (cycles=%d)" % fake.cycles,
		"#379 HUD input never cycles spectate (cycles=%d)" % fake.cycles)
	hud.call("_input", _key_event(KEY_ENTER))
	await _wait(4)
	pm = hud.get("_post_match_ui")
	var pm_open2: bool = pm != null and is_instance_valid(pm as Node) and bool((pm as Node).call("is_open"))
	_check(hud.get("_spectate_live") == false and pm_open2,
		"#379 confirming spectate advances LOADING -> PostMatch Page 1",
		"#379 spectate advance did not open PostMatch (live=%s open=%s)" % [
			str(hud.get("_spectate_live")),
			str(pm_open2),
		])
	# --- #379 single Continue: legacy result panel hides behind PostMatchUI.
	var result_panel: PanelContainer = hud.get("result_panel") as PanelContainer
	_check(result_panel != null and not result_panel.visible,
		"#379 legacy result panel hidden while PostMatchUI is up (no double Continue)",
		"#379 result panel left visible behind PostMatchUI (double Continue)")
	fake.remove_from_group("mission")
	fake.queue_free()
	await _wait(2)
	hud.queue_free()
	await _wait(2)


func _test_map_markers(gs: Node) -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(hud)
	await _wait(5)
	var overlay: Node = hud.get("_map_overlay")
	_check(overlay != null, "#387 map overlay present on HUD", "#387 map overlay missing")
	if overlay == null:
		return
	var floor_id: String = str(hud.call("_vault_floor_id", ""))
	_check(floor_id == "basement",
		"#387 unmapped vaults default to basement (got '%s')" % floor_id,
		"#387 unmapped vaults default to first_floor (got '%s')" % floor_id)
	var vault := FakeVault.new()
	vault.name = "M08Vault"
	get_root().add_child(vault)
	vault.position = Vector3(3.0, -2.0, 3.0)
	vault.add_to_group("devices")
	await _wait(2)
	hud.call("_sync_unknown_vault_markers")
	await _wait(1)
	var markers: Array = overlay.get("unknown_vault_markers") as Array
	_check(markers.size() == 1 and str((markers[0] as Dictionary).get("floor", "")) == "basement",
		"#387 vault marker lands on the basement tab (markers=%s)" % str(markers),
		"#387 vault marker floor wrong (markers=%s)" % str(markers))
	overlay.call("set_unknown_vault_markers", [])
	hud.call("_sync_unknown_vault_markers")
	await _wait(1)
	markers = overlay.get("unknown_vault_markers") as Array
	_check(markers.is_empty(),
		"#387 unchanged world does not rebuild vault markers every frame",
		"#387 markers rebuilt despite unchanged signature (markers=%d)" % markers.size())
	vault.position = Vector3(9.0, -2.0, 9.0)
	hud.call("_sync_unknown_vault_markers")
	await _wait(1)
	markers = overlay.get("unknown_vault_markers") as Array
	_check(markers.size() == 1,
		"#387 moved vault re-syncs markers (markers=%d)" % markers.size(),
		"#387 moved vault never re-synced (markers=%d)" % markers.size())
	vault.queue_free()
	hud.queue_free()
	await _wait(2)


func _test_loading_and_clue_reader() -> void:
	var ls: CanvasLayer = (load(LOADING_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(ls)
	await _wait(3)
	# Wave-3 integration: staged loading_screen.gd removed the _bar/_status_lbl
	# widgets (KF032 shows neither) — assert on the state vars instead.
	var bar_v: float = float(ls.get("_progress_value"))
	_check(bar_v >= 0.0,
		"#388 LoadingScreen progress state exists (KF032 has no bar widget)",
		"#388 LoadingScreen progress state missing")
	ls.call("set_progress", 0.5, "step")
	var st_v: String = str(ls.get("_status_text"))
	_check(st_v == "step",
		"#388 LoadingScreen status text is state-only, no %% label (got '%s')" % st_v,
		"#388 LoadingScreen status text wrong (got '%s')" % st_v)
	_check(ls.find_child("LoadingLogo", true, false) != null,
		"#388 LoadingScreen shows bottom-center gold logo (KF032)",
		"#388 LoadingScreen logo missing")
	ls.queue_free()
	await _wait(2)
	var reader: Control = (load(CLUE_READER_SCRIPT) as GDScript).new() as Control
	get_root().add_child(reader)
	await _wait(3)
	var backdrop: ColorRect = reader.find_child("ClueReaderBackdrop", true, false) as ColorRect
	_check(backdrop != null and is_equal_approx(backdrop.color.a, 0.0),
		"#388 clue reader world undimmed (backdrop alpha=%s)" % str(backdrop.color.a if backdrop != null else -1.0),
		"#388 clue reader still dims the world (alpha=%s)" % str(backdrop.color.a if backdrop != null else -1.0))
	var title_lbl: Label = reader.find_child("ClueReaderTitle", true, false) as Label
	_check(title_lbl != null and not title_lbl.visible,
		"#388 clue reader header title hidden (KF077/KF085)",
		"#388 clue reader header title still shown")
	_check(reader.find_child("ClueReaderContinuePill", true, false) != null,
		"#388 clue reader continue pill beneath the paper",
		"#388 clue reader continue pill missing")
	var sheet: Control = reader.get("_sheet") as Control
	_check(sheet != null and not is_equal_approx(sheet.rotation, 0.0),
		"#388 clue parchment skewed (rotation=%s)" % str(sheet.rotation if sheet != null else -1.0),
		"#388 clue parchment not skewed (rotation=%s)" % str(sheet.rotation if sheet != null else -1.0))
	reader.queue_free()
	await _wait(2)


func _test_toast_duration() -> void:
	var toast: Control = (load(TOAST_SCRIPT) as GDScript).new() as Control
	get_root().add_child(toast)
	await _wait(3)
	toast.call("show_stash_value_changed", 100, 200, 1.5)
	await _wait(1)
	var live: Array = toast.call("visible_toasts") as Array
	var hold_ok: bool = false
	if not live.is_empty():
		var panel: Control = live[0] as Control
		hold_ok = panel.has_meta("hold_s") and is_equal_approx(float(panel.get_meta("hold_s")), 1.5)
	_check(hold_ok, "#389 UIToast honors duration_s (hold_s=1.5)",
		"#389 UIToast ignores duration_s (live=%d)" % live.size())
	toast.queue_free()
	await _wait(2)


func _test_keys_and_gramophone(gs: Node) -> void:
	var keys_snap: Variant = gs.get("stolen_keys")
	gs.call("add_stolen_key", "key_vault")
	var incorrect: bool = bool(gs.call("has_incorrect_vault_key", ["Item.Key.Vault.VaultA"]))
	_check(not incorrect,
		"#390 generic key_vault is not an incorrect vault key",
		"#390 generic key_vault false-positives as incorrect")
	var vault_a_keys: Array[String] = []
	vault_a_keys.append("Item.Key.Vault.VaultA")
	gs.set("stolen_keys", vault_a_keys)
	var incorrect2: bool = bool(gs.call("has_incorrect_vault_key", ["Item.Key.Vault.VaultA", "Item.Key.Vault.VaultC"]))
	_check(incorrect2,
		"#390 held specific VaultA still reports incorrect for another vault",
		"#390 held specific VaultA no longer reports incorrect")
	gs.set("stolen_keys", keys_snap)
	# Gramophone with AudioManager removed from the tree.
	var gram: Area3D = (load(GRAMOPHONE_SCRIPT) as GDScript).new() as Area3D
	get_root().add_child(gram)
	await _wait(2)
	var am: Node = get_root().get_node_or_null("AudioManager")
	if am != null:
		get_root().remove_child(am)
	gram.call("interact", null)
	# Sprint Wave-3 W2 (audit 03 P2): with no AudioManager the interact is a
	# truthful NO-OP (prompt never lies). The old pin required the dishonest
	# local flip; pin no-op + prompt still TURN ON.
	var noop_ok: bool = not bool(gram.get("playing")) and str(gram.call("get_interact_prompt")).find("TURN ON") >= 0
	if am != null and am.get_parent() == null:
		get_root().add_child(am)
	_check(noop_ok,
		"#390 gramophone interact is a truthful no-op with AudioManager absent (W2)",
		"#390 gramophone playing=%s prompt='%s'" % [
			str(gram.get("playing")),
			str(gram.call("get_interact_prompt")),
		])
	gram.queue_free()
	await _wait(2)


func _test_contract_table_animation() -> void:
	var table: CanvasLayer = (load(CONTRACT_TABLE_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(table)
	await _wait(5)
	table.call("_update_splash", "guildhall")
	await _wait(1)
	var anim_guild: Variant = table.get("_splash_anim_map")
	var count_guild_v: Variant = table.get("_splash_anim_count")
	var count_guild: int = int(count_guild_v) if count_guild_v != null else -1
	var splash: TextureRect = table.get("_splash_rect") as TextureRect
	var guild_grown: bool = splash != null and splash.scale.x > 1.0
	table.call("_update_splash", "old_manor")
	await _wait(1)
	var anim_manor: Variant = table.get("_splash_anim_map")
	var count_manor_v: Variant = table.get("_splash_anim_count")
	var count_manor: int = int(count_manor_v) if count_manor_v != null else -1
	var manor_grown: bool = splash != null and splash.scale.x > 1.0
	_check(str(anim_guild) == "guildhall" and guild_grown and count_guild >= 1,
		"#254.3 guildhall splash grow/shrink animates (map=%s count=%d grown=%s)" % [
			str(anim_guild),
			count_guild,
			str(guild_grown),
		],
		"#254.3 guildhall splash does not animate (map=%s count=%d grown=%s)" % [
			str(anim_guild),
			count_guild,
			str(guild_grown),
		])
	_check(str(anim_manor) == "old_manor" and manor_grown and count_manor == count_guild + 1,
		"#254.3 old_manor splash grow/shrink animates identically (map=%s count=%d grown=%s)" % [
			str(anim_manor),
			count_manor,
			str(manor_grown),
		],
		"#254.3 old_manor splash animation diverges (map=%s count=%d grown=%s)" % [
			str(anim_manor),
			count_manor,
			str(manor_grown),
		])
	table.queue_free()
	await _wait(2)


class FakeMission extends Node:
	var cycles: int = 0
	var idx: int = 0

	func spectate_active() -> bool:
		return true

	func cycle_spectate(dir: int) -> int:
		cycles += 1
		idx = posmod(idx + (1 if dir >= 0 else -1), 3)
		return idx


class FakeVault extends Node3D:
	var family: String = "vault_door"
	var is_open: bool = false
