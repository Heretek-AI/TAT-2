extends SceneTree
## Lane C3 (issue #338) unit suite: prop carry/drop, 3-sector ping wheel,
## SafeRoomMarker link, InputGlyphs sprites/tabs, Den/ledger/settings prompts.
## Standalone: tools/godot --headless --path game --script
##   res://tests/test_batch3_c3_carry_ping_ui.gd
## (Scheduled in game/tests/run_tests.gd at Batch 3 integration.)
##
## INF-C01: the autoload-dependent scripts (hud/thief/settings/ledger/
## gramophone/world_pickup) are loaded at runtime inside `_run()` after the
## first process frame, not through compile-time `preload()`. A standalone
## `--script` parse happens before the autoloads exist, so the old preloads
## failed with `Identifier not found: AudioManager/GameState` and the test
## aborted before `quit()` (reported by run_tests as a 180 s timeout). The
## watchdog guarantees `quit()` even if a later path aborts.

const ThiefScriptPath: String = "res://src/player/thief_character.gd"
const WorldPickupScriptPath: String = "res://src/interact/world_pickup.gd"
const HudScriptPath: String = "res://src/ui/hud.gd"
const SettingsUIScriptPath: String = "res://src/ui/settings_ui.gd"
const LedgerUIScriptPath: String = "res://src/ui/ledger_ui.gd"
const GramophoneScriptPath: String = "res://src/missions/den_interactables/den_gramophone_area.gd"
## Autoload-free (preload-safe) on purpose: constants/statics only.
const PingRadialUIRef := preload("res://src/ui/ping_radial_ui.gd")

var ThiefScript: GDScript
var WorldPickupScript: GDScript
var HudScript: GDScript
var SettingsUIScript: GDScript
var LedgerUIScript: GDScript
var GramophoneScript: GDScript
var _fails: int = 0
var _checks: int = 0
var _finished: bool = false


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok: ", name, " ", detail)
	else:
		_fails += 1
		printerr("  FAIL: ", name, " ", detail)


func _initialize() -> void:
	# INF-C01: never let a pre-quit abort become a harness timeout.
	var watchdog: Timer = Timer.new()
	watchdog.name = "C3HarnessWatchdog"
	watchdog.wait_time = 90.0
	watchdog.one_shot = true
	watchdog.timeout.connect(_on_watchdog)
	root.add_child(watchdog)
	watchdog.start()
	call_deferred("_run")


func _on_watchdog() -> void:
	if _finished:
		return
	_fails += 1
	printerr("  FAIL: harness did not reach its summary within 90s (pre-quit abort)")
	_finish()


func _finish() -> void:
	if _finished:
		return
	_finished = true
	print("C3_CARRY_PING_UI %s checks=%d fails=%d" % ["PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)


func _load_script(path: String) -> GDScript:
	var script: GDScript = load(path) as GDScript
	_check(script != null, "loads after autoload boot: " + path, "")
	return script


func _run() -> void:
	await process_frame
	# Runtime loads: autoloads (GameState/AudioManager/...) now exist.
	ThiefScript = _load_script(ThiefScriptPath)
	WorldPickupScript = _load_script(WorldPickupScriptPath)
	HudScript = _load_script(HudScriptPath)
	SettingsUIScript = _load_script(SettingsUIScriptPath)
	LedgerUIScript = _load_script(LedgerUIScriptPath)
	GramophoneScript = _load_script(GramophoneScriptPath)
	if ThiefScript == null or WorldPickupScript == null or HudScript == null \
			or SettingsUIScript == null or LedgerUIScript == null or GramophoneScript == null:
		_finish()
		return

	InputGlyphs.set_device("kb")
	InputGlyphs.ensure_tab_actions()

	# --- 1. Tab actions: Q/E on KBM, LB/RB on pad. ---
	_check(
		InputMap.has_action("tab_prev") and InputMap.has_action("tab_next"),
		"tab_prev/tab_next actions registered",
		"",
	)
	_check(
		InputGlyphs.bracket("tab_prev", "kb") == "[Q]",
		"kb tab_prev is [Q]",
		InputGlyphs.bracket("tab_prev", "kb"),
	)
	_check(
		InputGlyphs.bracket("tab_next", "kb") == "[E]",
		"kb tab_next is [E]",
		InputGlyphs.bracket("tab_next", "kb"),
	)
	_check(
		InputGlyphs.bracket("tab_prev", "pad") == "[LB]",
		"pad tab_prev is [LB]",
		InputGlyphs.bracket("tab_prev", "pad"),
	)
	_check(
		InputGlyphs.bracket("tab_next", "pad") == "[RB]",
		"pad tab_next is [RB]",
		InputGlyphs.bracket("tab_next", "pad"),
	)

	# --- 2. Sprite glyphs. ---
	var badge: Texture2D = InputGlyphs.icon_texture("interact", "pad")
	_check(badge != null, "pad interact badge non-null", "")
	# Rule-3 proof (wave3-visual): the extracted PaperSprite
	# S_Controller_Xbox_X authors BakedSourceUV (256,0) + BakedSourceDimension
	# 128x128 into T_Icon_Controls_XBox, so pad glyphs crop that authored
	# region (128x128 AtlasTexture) instead of the old invented 56x56 badge.
	# The badge remains only as the missing-sheet fallback (PORT_DECISION #338).
	var atlas_ok: bool = badge is AtlasTexture \
		and (badge as AtlasTexture).region == Rect2(256, 0, 128, 128) \
		and badge.get_size() == Vector2(128, 128)
	var badge_fallback_ok: bool = badge != null and badge.get_size() == Vector2(56, 56)
	_check(atlas_ok or (badge_fallback_ok and not ResourceLoader.exists(InputGlyphs.XBOX_SHEET_PATH)),
		"pad interact glyph is the authored Xbox X crop (256,0,128,128)",
		"size=%s atlas=%s" % [
			str(badge.get_size()) if badge != null else "null",
			str(badge is AtlasTexture),
		])
	var lb_tex: Texture2D = InputGlyphs.icon_texture("tab_prev", "pad")
	_check((lb_tex is AtlasTexture and (lb_tex as AtlasTexture).region == Rect2(512, 0, 128, 128))
		or (lb_tex != null and lb_tex.get_size() == Vector2(56, 56)
			and not ResourceLoader.exists(InputGlyphs.XBOX_SHEET_PATH)),
		"pad tab_prev glyph is the authored Xbox LB crop (512,0,128,128)",
		"size=%s region=%s" % [str(lb_tex.get_size()) if lb_tex != null else "null",
			str((lb_tex as AtlasTexture).region) if lb_tex is AtlasTexture else "not-atlas"])
	_check(
		InputGlyphs.icon_texture("no_such_action_xyz", "pad") == null,
		"unknown action yields null icon",
		"",
	)
	_check(
		InputGlyphs.icon_name("interact", "pad") == "S_Controller_Xbox_X",
		"pad interact sprite is S_Controller_Xbox_X",
		InputGlyphs.icon_name("interact", "pad"),
	)

	# --- 3. Ping wheel (T09-05): 16 ShowInMenu DA sectors, routed labels,
	# cancel line, equal-sector geometry, authored retraction deadzone. ---
	_check(
		PingRadialUIRef.sector_count() == 16,
		"ping sector_count == 16 ShowInMenu contexts",
		str(PingRadialUIRef.sector_count()),
	)
	_check(
		PingRadialUIRef.LABEL_COUNT == 16,
		"ping LABEL_COUNT legacy alias synced == 16",
		str(PingRadialUIRef.LABEL_COUNT),
	)
	_check(
		PingRadialUIRef.sector_label(0) == "HERE",
		"sector 0 is HERE (PingSystem.Context.Go)",
		PingRadialUIRef.sector_label(0),
	)
	_check(
		PingRadialUIRef.sector_label(1) == "ENEMY",
		"sector 1 is ENEMY (PingSystem.Context.Enemy)",
		PingRadialUIRef.sector_label(1),
	)
	_check(
		PingRadialUIRef.sector_label(4) == "ALERT",
		"sector 4 is ALERT (PingSystem.Context.Going)",
		PingRadialUIRef.sector_label(4),
	)
	_check(
		PingRadialUIRef.sector_label(7) == "QUESTION",
		"sector 7 is QUESTION (PingSystem.Context.Suspicion)",
		PingRadialUIRef.sector_label(7),
	)
	_check(
		PingRadialUIRef.sector_tag(4) == "PingSystem.Context.Going",
		"sector 4 tag is Context.Going",
		PingRadialUIRef.sector_tag(4),
	)
	_check(
		absf(PingRadialUIRef.retraction_deadzone() - 0.25) < 0.001,
		"retraction deadzone == DA 0.25",
		str(PingRadialUIRef.retraction_deadzone()),
	)
	_check(
		PingRadialUIRef.is_retracted(0.1) and not PingRadialUIRef.is_retracted(0.5),
		"deadzone retracts below 0.25 only",
		"",
	)
	var cancel_txt: String = PingRadialUIRef.cancel_text()
	_check(
		cancel_txt == "[B] TO CANCEL" or cancel_txt == "[CTRL] TO CANCEL",
		"cancel line is [B]/[CTRL] TO CANCEL",
		cancel_txt,
	)
	# Equal 22.5-degree sectors: 200deg -> 8, 0deg -> 0, 300deg -> 13, 90deg -> 4 (ALERT).
	_check(PingRadialUIRef.sector_for_angle(200.0) == 8, "angle 200 -> sector 8", "")
	_check(
		PingRadialUIRef.sector_for_angle(0.0) == 0 and PingRadialUIRef.sector_for_angle(300.0) == 13,
		"angles 0/300 -> sectors 0/13",
		"",
	)
	_check(PingRadialUIRef.sector_for_angle(90.0) == 4, "angle 90 -> ALERT sector 4", "")

	# --- 4. HUD ping delegation: open/close/is_open/get_active_pings kept. ---
	var hud: CanvasLayer = HudScript.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame
	_check(
		hud.has_method("open_ping_radial") and hud.has_method("close_ping_radial") and hud.has_method("is_ping_radial_open") and hud.has_method("get_active_pings"),
		"ping delegation methods preserved",
		"",
	)
	_check(
		HudScript.ping_label_text(0) == "HERE" and HudScript.ping_label_text(4) == "ALERT",
		"hud ping labels delegate to wheel",
		HudScript.ping_label_text(0),
	)
	hud.call("open_ping_radial")
	_check(bool(hud.call("is_ping_radial_open")), "open_ping_radial opens", "")
	hud.call("close_ping_radial", false)
	_check(
		not bool(hud.call("is_ping_radial_open")) and (hud.call("get_active_pings") as Array).is_empty(),
		"cancel close commits no ping",
		"",
	)
	hud.call("open_ping_radial")
	hud.call("close_ping_radial", true)
	_check((hud.call("get_active_pings") as Array).size() == 1, "commit close adds one ping", "")
	# Cycle4-05 T2 (BC-77/C2-02-19): ping TTL is the authored
	# BP_PingActor_ScreenSpaceWidget PingDespawnTime=5.0
	# (extracted/json/UI/PingSystem/BP_PingActor_ScreenSpaceWidget.json;
	# AOSEPingActor.PingDespawnTime, OSECore.hpp:1749) — not the invented 15.0.
	var ping_now: Array = hud.call("get_active_pings") as Array
	var ping_ttl: float = float((ping_now[0] as Dictionary).get("ttl", -1.0)) \
		if ping_now.size() == 1 else -1.0
	_check(ping_now.size() == 1 and absf(ping_ttl - 5.0) < 0.01,
		"ping ttl == authored PingDespawnTime 5.0",
		"ping ttl=%.3f want 5.0 (BP_PingActor_ScreenSpaceWidget PingDespawnTime)" % ping_ttl)

	# --- 5. SafeRoomMarker still driven solely by safe_room_linked. ---
	var marker: Variant = hud.get("safe_room_marker")
	_check(marker != null, "safe_room_marker exists", "")
	hud.call("set_safe_room_linked", false)
	_check(marker.visible == false, "unlinked marker hidden", "")
	hud.call("set_safe_room_linked", true)
	_check(marker.visible == true and marker.texture != null, "linked marker shown with icon", "")

	# --- 6. world_pickup carryable flag + suite-48 fallback intact. ---
	var pk_throw: Node = WorldPickupScript.new()
	pk_throw.call("setup", 0, "")
	_check(bool(pk_throw.get("carryable")), "THROWABLE setup marks carryable", "")
	var pk_ammo: Node = WorldPickupScript.new()
	pk_ammo.call("setup", 1, "")
	_check(not bool(pk_ammo.get("carryable")), "AMMO setup stays non-carryable", "")
	var mock_plain: Node = NoCarryMockActor.new()
	pk_throw.call("interact", mock_plain)
	_check(
		int((mock_plain.get("charges") as Dictionary).get("bottle", -1)) == 1,
		"non-carry hands keep +1 bottle fallback",
		"",
	)
	var mock_carry: Node = CarryMockActor.new()
	var pk_carry: Node = WorldPickupScript.new()
	pk_carry.call("setup", 0, "")
	pk_carry.call("interact", mock_carry)
	_check(mock_carry.get("taken") == pk_carry, "carry hands take the prop", "")
	_check(
		int((mock_carry.get("charges") as Dictionary).get("bottle", -1)) == 0,
		"carry path grants no +1 bottle",
		"",
	)
	for n: Node in [pk_throw, pk_ammo, mock_plain, mock_carry, pk_carry]:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.free()

	# --- 7. Thief carry/drop round-trip. ---
	var thief: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	root.add_child(thief)
	await process_frame
	await process_frame
	var prop: Node = WorldPickupScript.new()
	prop.call("setup", 0, "")
	root.add_child(prop)
	await process_frame
	_check(not thief.call("_is_carrying"), "empty hands not carrying", "")
	_check(bool(thief.call("pickup_prop", prop)), "pickup_prop attaches", "")
	_check(thief.get("carried_prop") == prop, "carried_prop set", "")
	_check(thief.call("_is_carrying"), "_is_carrying true while holding", "")
	_check(
		str(thief.call("get_look_secondary_prompt")) == "[RMB] DROP",
		"secondary prompt is [RMB] DROP",
		str(thief.call("get_look_secondary_prompt")),
	)
	var anchor: Node = thief.get("_carry_anchor") as Node
	_check(
		anchor != null and (anchor as Node3D).position == Vector3(0.0, -0.35, -0.75),
		"CarryAnchor at front-lower camera space",
		str((anchor as Node3D).position) if anchor != null else "null anchor",
	)
	_check(not prop.is_in_group("interactables"), "held prop leaves interactables", "")
	thief.call("drop_carried_prop")
	_check(
		thief.get("carried_prop") == null and not thief.call("_is_carrying"),
		"drop clears carry state",
		"",
	)
	_check(prop.is_in_group("interactables"), "dropped prop rejoins interactables", "")
	_check(
		int((prop as Area3D).collision_layer) == 0,
		"dropped prop collision restored",
		str((prop as Area3D).collision_layer),
	)
	thief.queue_free()
	prop.queue_free()
	await process_frame

	# --- 8. Gramophone routes authored PromptTurnOn/Off bare verbs (H-M23 #338:
	# BP_Phonograph TurnOnPrompt/TurnOffPrompt SourceString "Turn On"/"Turn Off";
	# Steam BREAKDOWN.md KF09 shows bare [F] TURN ON -> [F] TURN OFF, no Music noun).
	var gram: Node = GramophoneScript.new()
	gram.set("playing", false)
	_check(
		str(gram.call("get_interact_prompt")) == "[X] TURN ON" or str(gram.call("get_interact_prompt")) == "[F] TURN ON",
		"gramophone prompt is bare Turn On",
		str(gram.call("get_interact_prompt")),
	)
	gram.set("playing", true)
	var gp_off: String = str(gram.call("get_interact_prompt"))
	_check(
		gp_off.to_upper().find("MUSIC") < 0 and gp_off.to_upper().find("TURN OFF") >= 0,
		"gramophone off prompt is bare Turn Off",
		gp_off,
	)
	gram.free()

	# --- 9. Settings Video rows: vertical FOV preserved, horizontal label. ---
	var sui: CanvasLayer = SettingsUIScript.new() as CanvasLayer
	root.add_child(sui)
	await process_frame
	_check(
		sui.get("_window_mode_option") != null and (sui.get("_window_mode_option") as OptionButton).item_count == 3,
		"Window Mode row has 3 options",
		"",
	)
	_check(
		sui.get("_resolution_option") != null and (sui.get("_resolution_option") as OptionButton).item_count == 7,
		"Resolution row has 7 options",
		"",
	)
	_check(
		sui.get("_fps_option") != null and (sui.get("_fps_option") as OptionButton).item_count == 4,
		"FPS Limit row has 4 options",
		"",
	)
	_check(
		sui.get("_quality_preset_option") != null and (sui.get("_quality_preset_option") as OptionButton).item_count == 4,
		"Quality Preset row has 4 options",
		"",
	)
	var fov_sl: HSlider = sui.get("_fov_slider") as HSlider
	var fov_val: Label = sui.get("_fov_val") as Label
	_check(
		fov_sl != null and fov_sl.value >= 50.0 and fov_sl.value <= 105.0,
		"FOV slider stays vertical",
		str(fov_sl.value) if fov_sl != null else "null",
	)
	_check(
		fov_val != null and fov_val.text == "%d" % int(SettingsUIScript._horizontal_fov(float(fov_sl.value))),
		"FOV label is horizontal equivalent",
		fov_val.text if fov_val != null else "null",
	)
	_check(
		absf(SettingsUIScript._horizontal_fov(54.54) - 85.0) < 0.6,
		"54.54 vertical renders ~85 horizontal",
		str(SettingsUIScript._horizontal_fov(54.54)),
	)
	var lang_opt: OptionButton = sui.get("_language_option") as OptionButton
	_check(
		lang_opt != null and lang_opt.item_count == 8,
		"8-locale language option preserved",
		str(lang_opt.item_count) if lang_opt != null else "null",
	)
	InputGlyphs.set_device("pad")
	sui.call("_refresh_tab_hint")
	_check(
		str((sui.get("_tab_hint_lbl") as Label).text).find("[LB]") >= 0,
		"settings tab hint flips to [LB] on pad",
		(sui.get("_tab_hint_lbl") as Label).text,
	)
	InputGlyphs.set_device("kb")
	sui.call("_refresh_tab_hint")
	_check(
		str((sui.get("_tab_hint_lbl") as Label).text).find("[Q]") >= 0,
		"settings tab hint back to [Q] on kb",
		"",
	)
	sui.queue_free()
	await process_frame

	# --- 10. Ledger tab hints follow the device. ---
	var lui: Control = LedgerUIScript.new() as Control
	root.add_child(lui)
	await process_frame
	var jb: Button = lui.get("_journal_btn") as Button
	var mb: Button = lui.get("_market_btn") as Button
	_check(
		jb != null and str(jb.text).begins_with("[Q]"),
		"ledger journal tab is [Q] on kb",
		jb.text if jb != null else "null",
	)
	InputGlyphs.set_device("pad")
	lui.call("_refresh_tab_hints")
	_check(
		str(jb.text).begins_with("[LB]") and str(mb.text).ends_with("[RB]"),
		"ledger tabs flip to [LB]/[RB] on pad",
		jb.text + " / " + mb.text,
	)
	InputGlyphs.set_device("kb")
	lui.call("_refresh_tab_hints")
	lui.queue_free()
	await process_frame

	# --- 11. Den card keycaps rebuild on device change (INF-M06). ---
	InputGlyphs.set_device("kb")
	hud.call(
		"set_den_lookat_card",
		{
			"visible": true,
			"title": "Den",
			"lines": [{ "key": "F", "label": "Prepare", "value": "" }],
			"bottom_hints": [{ "key": "F", "label": "Prepare" }],
		},
	)
	await process_frame
	var lines_box: VBoxContainer = hud.get("_den_card_lines_box") as VBoxContainer
	_check(
		_den_keycap_text(lines_box) == "[F]",
		"den card keycap is [F] on kb",
		_den_keycap_text(lines_box),
	)
	InputGlyphs.set_device("pad")
	hud.call("_on_input_device_changed", "pad")
	await process_frame
	_check(
		_den_keycap_text(lines_box) == "[X]",
		"den card keycap refreshes to [X] on pad",
		_den_keycap_text(lines_box),
	)
	InputGlyphs.set_device("kb")
	hud.call("_on_input_device_changed", "kb")
	_check(
		_den_keycap_text(lines_box) == "[F]",
		"den card keycap refreshes back to [F] on kb",
		_den_keycap_text(lines_box),
	)

	# --- 12. HUD pushes ??? vault markers to the parchment overlay (INF-H08). ---
	var vault := VaultMock.new()
	vault.name = "C3TestVaultDoor"
	vault.position = Vector3(12.0, 0.0, -7.0)
	root.add_child(vault)
	vault.add_to_group("devices")
	var overlay: Control = hud.get("_map_overlay") as Control
	_check(overlay != null, "parchment overlay hosted by HUD", "")
	if overlay != null:
		overlay.call("set_unknown_vault_markers", [])
		hud.call("toggle_map_overlay")
		await process_frame
		var markers: Array = overlay.get("unknown_vault_markers") as Array
		_check(
			markers.size() == 1,
			"HUD pushes one unknown vault marker on map open",
			str(markers.size()),
		)
		if not markers.is_empty():
			_check(
				(markers[0].get("pos", Vector3.ZERO) as Vector3).is_equal_approx(vault.position),
				"unknown vault marker keeps the door world pos",
				str(markers[0].get("pos", Vector3.ZERO)),
			)
		hud.call("toggle_map_overlay")
		await process_frame
	vault.queue_free()

	# --- 13. KBM lockpick prompt is [SPACE]/[ESC] and refreshes (INF-H09). ---
	InputGlyphs.set_device("kb")
	hud.call("start_lockpick_minigame", 3, "Safe Lock", func(_ok: bool = true) -> void: pass)
	await process_frame
	var lp: Label = hud.get("_lockpick_status_lbl") as Label
	var lp_txt: String = lp.text if lp != null else ""
	_check(
		lp_txt.contains("[SPACE]") and lp_txt.contains("[ESC]"),
		"KBM lockpick prompt uses [SPACE]/[ESC]",
		lp_txt,
	)
	_check(
		not lp_txt.contains("[F]") and not lp_txt.contains("[CTRL]"),
		"KBM lockpick prompt no longer prints [F]/[CTRL]",
		lp_txt,
	)
	InputGlyphs.set_device("pad")
	hud.call("_on_input_device_changed", "pad")
	_check(
		lp != null and lp.text.contains("[X]") and lp.text.contains("[B]"),
		"pad lockpick prompt uses [X]/[B]",
		lp.text if lp != null else "null",
	)
	InputGlyphs.set_device("kb")
	hud.call("_on_input_device_changed", "kb")
	_check(
		lp != null and lp.text.contains("[SPACE]") and lp.text.contains("[ESC]"),
		"lockpick prompt refreshes back to [SPACE]/[ESC]",
		lp.text if lp != null else "null",
	)
	hud.call("_finish_lockpick", false)

	# --- 14. SaveSystem applies boot Video settings (INF-M06). ---
	var ss: Node = root.get_node_or_null("/root/SaveSystem")
	_check(ss != null, "SaveSystem autoload present", "")
	if ss != null:
		var settings: Dictionary = ss.call("get_settings") as Dictionary
		var prev_fps: String = str(settings.get("fps_limit", "unlimited"))
		var prev_max_fps: int = Engine.max_fps
		settings["fps_limit"] = "60"
		ss.call("apply_saved_settings")
		_check(Engine.max_fps == 60, "boot settings apply fps_limit=60", str(Engine.max_fps))
		settings["fps_limit"] = "unlimited"
		ss.call("apply_saved_settings")
		_check(Engine.max_fps == 0, "boot settings apply fps_limit=unlimited", str(Engine.max_fps))
		settings["fps_limit"] = prev_fps
		ss.call("apply_saved_settings")
		Engine.max_fps = prev_max_fps

	# --- 15. Defensive null-font fallback keeps labels live (INF-C01). ---
	var obj_lbl: Label = hud.get("obj_lbl") as Label
	hud.set("_italic", null)
	hud.set("_sans", null)
	hud.call("_update_objectives_and_loot", false)
	await process_frame
	var live_face: Font = obj_lbl.get_theme_font("font") if obj_lbl != null else null
	_check(
		obj_lbl != null and live_face != null and is_instance_valid(live_face) and not live_face.get_rids().is_empty(),
		"obj_lbl keeps a live fallback face when _sans/_italic are null",
		str(live_face),
	)

	hud.queue_free()
	await process_frame

	_finish()


## First keycap text in the Den card lines box (row -> PanelContainer -> Label).
func _den_keycap_text(box: VBoxContainer) -> String:
	if box == null or box.get_child_count() == 0:
		return ""
	for child: Node in box.get_child(0).get_children():
		if child is PanelContainer:
			for inner: Node in child.get_children():
				if inner is Label:
					return (inner as Label).text
	return ""


class CarryMockActor extends Node:
	var charges: Dictionary = {
		"bottle": 0,
		"slithersap": 4,
		"smoke_bomb": 1,
		"pickpocket_fairy": 999,
		"grapple": 4,
	}
	var health: float = 100.0
	var max_health: float = 100.0
	var taken: Node = null

	func pickup_prop(prop: Node) -> bool:
		taken = prop
		return true


class NoCarryMockActor extends Node:
	var charges: Dictionary = {
		"bottle": 0,
		"slithersap": 4,
		"smoke_bomb": 1,
		"pickpocket_fairy": 999,
		"grapple": 4,
	}
	var health: float = 100.0
	var max_health: float = 100.0


class VaultMock extends Node3D:
	var family: String = "vault_door"
	var is_open: bool = false
