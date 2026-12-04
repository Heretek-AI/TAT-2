extends SceneTree
## Lane C3 (issue #338) unit suite: prop carry/drop, 3-sector ping wheel,
## SafeRoomMarker link, InputGlyphs sprites/tabs, Den/ledger/settings prompts.
## Standalone: tools/godot --headless --path game --script
##   res://tests/test_batch3_c3_carry_ping_ui.gd
## (Scheduled in game/tests/run_tests.gd at Batch 3 integration.)

const ThiefScript := preload("res://src/player/thief_character.gd")
const WorldPickupScript := preload("res://src/interact/world_pickup.gd")
const PingRadialUIRef := preload("res://src/ui/ping_radial_ui.gd")
const HudScript := preload("res://src/ui/hud.gd")
const SettingsUIScript := preload("res://src/ui/settings_ui.gd")
const LedgerUIScript := preload("res://src/ui/ledger_ui.gd")
const GramophoneScript := preload("res://src/missions/den_interactables/den_gramophone_area.gd")

var _fails: int = 0
var _checks: int = 0


class CarryMockActor extends Node:
	var charges: Dictionary = {"bottle": 0, "slithersap": 4, "smoke_bomb": 1, "pickpocket_fairy": 999, "grapple": 4}
	var health: float = 100.0
	var max_health: float = 100.0
	var taken: Node = null

	func pickup_prop(prop: Node) -> bool:
		taken = prop
		return true


class NoCarryMockActor extends Node:
	var charges: Dictionary = {"bottle": 0, "slithersap": 4, "smoke_bomb": 1, "pickpocket_fairy": 999, "grapple": 4}
	var health: float = 100.0
	var max_health: float = 100.0


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok: ", name, " ", detail)
	else:
		_fails += 1
		printerr("  FAIL: ", name, " ", detail)


func _initialize() -> void:
	await process_frame
	InputGlyphs.set_device("kb")
	InputGlyphs.ensure_tab_actions()

	# --- 1. Tab actions: Q/E on KBM, LB/RB on pad. ---
	_check(InputMap.has_action("tab_prev") and InputMap.has_action("tab_next"), "tab_prev/tab_next actions registered", "")
	_check(InputGlyphs.bracket("tab_prev", "kb") == "[Q]", "kb tab_prev is [Q]", InputGlyphs.bracket("tab_prev", "kb"))
	_check(InputGlyphs.bracket("tab_next", "kb") == "[E]", "kb tab_next is [E]", InputGlyphs.bracket("tab_next", "kb"))
	_check(InputGlyphs.bracket("tab_prev", "pad") == "[LB]", "pad tab_prev is [LB]", InputGlyphs.bracket("tab_prev", "pad"))
	_check(InputGlyphs.bracket("tab_next", "pad") == "[RB]", "pad tab_next is [RB]", InputGlyphs.bracket("tab_next", "pad"))

	# --- 2. Sprite glyphs. ---
	var badge: Texture2D = InputGlyphs.icon_texture("interact", "pad")
	_check(badge != null, "pad interact badge non-null", "")
	_check(badge != null and badge.get_size().x == 56 and badge.get_size().y == 56, "pad badge is 56x56", str(badge.get_size()) if badge != null else "null")
	_check(InputGlyphs.icon_texture("no_such_action_xyz", "pad") == null, "unknown action yields null icon", "")
	_check(InputGlyphs.icon_name("interact", "pad") == "S_Controller_Xbox_X", "pad interact sprite is S_Controller_Xbox_X", InputGlyphs.icon_name("interact", "pad"))

	# --- 3. Ping wheel: 3 sectors, routed labels, cancel line, geometry. ---
	_check(PingRadialUIRef.LABEL_COUNT == 3, "ping LABEL_COUNT == 3", str(PingRadialUIRef.LABEL_COUNT))
	_check(PingRadialUIRef.sector_label(0) == "QUESTION", "sector 0 is QUESTION", PingRadialUIRef.sector_label(0))
	_check(PingRadialUIRef.sector_label(1) == "X", "sector 1 is X", PingRadialUIRef.sector_label(1))
	_check(PingRadialUIRef.sector_label(2) == "ALERT", "sector 2 is ALERT", PingRadialUIRef.sector_label(2))
	var cancel_txt: String = PingRadialUIRef.cancel_text()
	_check(cancel_txt == "[B] TO CANCEL" or cancel_txt == "[CTRL] TO CANCEL", "cancel line is [B]/[CTRL] TO CANCEL", cancel_txt)
	_check(PingRadialUIRef.sector_for_angle(200.0) == 0, "angle 200 -> QUESTION", "")
	_check(PingRadialUIRef.sector_for_angle(0.0) == 1 and PingRadialUIRef.sector_for_angle(300.0) == 1, "angles 0/300 -> X", "")
	_check(PingRadialUIRef.sector_for_angle(90.0) == 2, "angle 90 -> ALERT", "")

	# --- 4. HUD ping delegation: open/close/is_open/get_active_pings kept. ---
	var hud: CanvasLayer = HudScript.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame
	_check(hud.has_method("open_ping_radial") and hud.has_method("close_ping_radial") and hud.has_method("is_ping_radial_open") and hud.has_method("get_active_pings"), "ping delegation methods preserved", "")
	_check(HudScript.ping_label_text(0) == "QUESTION" and HudScript.ping_label_text(2) == "ALERT", "hud ping labels delegate to wheel", HudScript.ping_label_text(0))
	hud.call("open_ping_radial")
	_check(bool(hud.call("is_ping_radial_open")), "open_ping_radial opens", "")
	hud.call("close_ping_radial", false)
	_check(not bool(hud.call("is_ping_radial_open")) and (hud.call("get_active_pings") as Array).is_empty(), "cancel close commits no ping", "")
	hud.call("open_ping_radial")
	hud.call("close_ping_radial", true)
	_check((hud.call("get_active_pings") as Array).size() == 1, "commit close adds one ping", "")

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
	_check(int((mock_plain.get("charges") as Dictionary).get("bottle", -1)) == 1, "non-carry hands keep +1 bottle fallback", "")
	var mock_carry: Node = CarryMockActor.new()
	var pk_carry: Node = WorldPickupScript.new()
	pk_carry.call("setup", 0, "")
	pk_carry.call("interact", mock_carry)
	_check(mock_carry.get("taken") == pk_carry, "carry hands take the prop", "")
	_check(int((mock_carry.get("charges") as Dictionary).get("bottle", -1)) == 0, "carry path grants no +1 bottle", "")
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
	_check(str(thief.call("get_look_secondary_prompt")) == "[RMB] DROP", "secondary prompt is [RMB] DROP", str(thief.call("get_look_secondary_prompt")))
	var anchor: Node = thief.get("_carry_anchor") as Node
	_check(anchor != null and (anchor as Node3D).position == Vector3(0.0, -0.35, -0.75), "CarryAnchor at front-lower camera space", str((anchor as Node3D).position) if anchor != null else "null anchor")
	_check(not prop.is_in_group("interactables"), "held prop leaves interactables", "")
	thief.call("drop_carried_prop")
	_check(thief.get("carried_prop") == null and not thief.call("_is_carrying"), "drop clears carry state", "")
	_check(prop.is_in_group("interactables"), "dropped prop rejoins interactables", "")
	_check(int((prop as Area3D).collision_layer) == 0, "dropped prop collision restored", str((prop as Area3D).collision_layer))
	thief.queue_free()
	prop.queue_free()
	await process_frame

	# --- 8. Gramophone routes PromptTurnOn/Off, keeps Music (probe untouched). ---
	var gram: Node = GramophoneScript.new()
	gram.set("playing", false)
	_check(str(gram.call("get_interact_prompt")) == "[X] TURN ON MUSIC" or str(gram.call("get_interact_prompt")) == "[F] TURN ON MUSIC", "gramophone prompt names Music + Turn On", str(gram.call("get_interact_prompt")))
	gram.set("playing", true)
	var gp_off: String = str(gram.call("get_interact_prompt"))
	_check(gp_off.to_upper().find("MUSIC") >= 0 and gp_off.to_upper().find("TURN OFF") >= 0, "gramophone off prompt keeps Music subject", gp_off)
	gram.free()

	# --- 9. Settings Video rows: vertical FOV preserved, horizontal label. ---
	var sui: CanvasLayer = SettingsUIScript.new() as CanvasLayer
	root.add_child(sui)
	await process_frame
	_check(sui.get("_window_mode_option") != null and (sui.get("_window_mode_option") as OptionButton).item_count == 3, "Window Mode row has 3 options", "")
	_check(sui.get("_resolution_option") != null and (sui.get("_resolution_option") as OptionButton).item_count == 7, "Resolution row has 7 options", "")
	_check(sui.get("_fps_option") != null and (sui.get("_fps_option") as OptionButton).item_count == 4, "FPS Limit row has 4 options", "")
	_check(sui.get("_quality_preset_option") != null and (sui.get("_quality_preset_option") as OptionButton).item_count == 4, "Quality Preset row has 4 options", "")
	var fov_sl: HSlider = sui.get("_fov_slider") as HSlider
	var fov_val: Label = sui.get("_fov_val") as Label
	_check(fov_sl != null and fov_sl.value >= 50.0 and fov_sl.value <= 105.0, "FOV slider stays vertical", str(fov_sl.value) if fov_sl != null else "null")
	_check(fov_val != null and fov_val.text == "%d" % int(SettingsUIScript._horizontal_fov(float(fov_sl.value))), "FOV label is horizontal equivalent", fov_val.text if fov_val != null else "null")
	_check(absf(SettingsUIScript._horizontal_fov(54.54) - 85.0) < 0.6, "54.54 vertical renders ~85 horizontal", str(SettingsUIScript._horizontal_fov(54.54)))
	var lang_opt: OptionButton = sui.get("_language_option") as OptionButton
	_check(lang_opt != null and lang_opt.item_count == 8, "8-locale language option preserved", str(lang_opt.item_count) if lang_opt != null else "null")
	InputGlyphs.set_device("pad")
	sui.call("_refresh_tab_hint")
	_check(str((sui.get("_tab_hint_lbl") as Label).text).find("[LB]") >= 0, "settings tab hint flips to [LB] on pad", (sui.get("_tab_hint_lbl") as Label).text)
	InputGlyphs.set_device("kb")
	sui.call("_refresh_tab_hint")
	_check(str((sui.get("_tab_hint_lbl") as Label).text).find("[Q]") >= 0, "settings tab hint back to [Q] on kb", "")
	sui.queue_free()
	await process_frame

	# --- 10. Ledger tab hints follow the device. ---
	var lui: Control = LedgerUIScript.new() as Control
	root.add_child(lui)
	await process_frame
	var jb: Button = lui.get("_journal_btn") as Button
	var mb: Button = lui.get("_market_btn") as Button
	_check(jb != null and str(jb.text).begins_with("[Q]"), "ledger journal tab is [Q] on kb", jb.text if jb != null else "null")
	InputGlyphs.set_device("pad")
	lui.call("_refresh_tab_hints")
	_check(str(jb.text).begins_with("[LB]") and str(mb.text).ends_with("[RB]"), "ledger tabs flip to [LB]/[RB] on pad", jb.text + " / " + mb.text)
	InputGlyphs.set_device("kb")
	lui.call("_refresh_tab_hints")
	lui.queue_free()
	await process_frame

	hud.queue_free()
	await process_frame

	print("C3_CARRY_PING_UI %s checks=%d fails=%d" % ["PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)
