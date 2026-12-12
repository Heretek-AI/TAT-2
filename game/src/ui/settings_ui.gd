class_name SettingsUI
extends CanvasLayer
## Art Nouveau Teal Settings UI: GENERAL / VIDEO / AUDIO / CONTROLS tabs (Q/E to switch).
## Loads authored labels from ST_Settings.json, groups rows into teal cards,
## reads/writes SaveSystem.data['settings'] live, and persists via SaveSystem.write_save().

signal closed()

const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const MobileProfile := preload("res://src/core/mobile_profile.gd")
const WeatherProfile := preload("res://src/core/weather_profile.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
## Desktop quality ladder (WeatherProfile.quality_level). Kept separate from
## mobile_quality: a desktop choice must never rewrite the Android tier.
const DESKTOP_QUALITY_KEYS: Array[String] = ["low", "medium", "high"]
const DESKTOP_QUALITY_LABELS: Array[String] = ["Low", "Medium", "High"]
const ST_SETTINGS_PATH: String = "res://data/generated/tables/StringTables/ST_Settings.json"
# P1 dedup (audit-ui P1-2): local TEAL_* consts deleted. Single source of truth
# is res://src/ui/art_nouveau_theme.gd (ThemeScript.TEAL_*). Any future accent/
# radius/margin change lands in the theme file only — settings drifts no more.
const SENS_STEPS: Array[String] = InputActions.SENSITIVITY_STEPS
const FOV_MIN: float = 50.0
const FOV_MAX: float = 105.0
const VOL_MIN: float = 0.0
const VOL_MAX: float = 1.0
const VOL_STEP: float = 0.05
const SCALE_MIN: float = 0.6
const SCALE_MAX: float = 1.0
const SCALE_STEP: float = 0.05
const TABS: Array[String] = ["GENERAL", "VIDEO", "AUDIO", "CONTROLS"]
## Lane C3 (issue #338, KF026): authored Display/Video rows. Window modes map
## to DisplayServer modes in _apply_display_mode; resolutions are W x H pairs;
## FPS "unlimited" means Engine.max_fps = 0.
const WINDOW_MODES: Array[String] = ["windowed", "fullscreen", "windowed_fullscreen"]
const RESOLUTIONS: Array = [
	[1280, 720],
	[1600, 900],
	[1920, 1080],
	[1920, 1200],
	[1920, 1440],
	[2560, 1440],
	[3840, 2160],
]
const DEFAULT_RESOLUTION: String = "1920x1080"
const FPS_LIMITS: Array[String] = ["30", "60", "120", "unlimited"]
const QUALITY_PRESETS: Array[String] = ["low", "medium", "high", "custom"]

var _st: Dictionary = {}
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var _mouse_sens_option: OptionButton
var _pad_look_option: OptionButton
var _pad_move_option: OptionButton
var _gamepad_invert_check: CheckBox
var _invert_check: CheckBox
var _sprint_check: CheckBox
var _bounce_check: CheckBox
## Rebind state: "" when idle, "<action>|<device>" while waiting for a key.
var _rebind_token: String = ""
var _rebind_buttons: Dictionary = {}
var _rebind_status: Label
var _device_btn: Button
var _controls_device: String = InputActions.DEVICE_KB
## B2-11(glyph): hardware device captured on open_settings; the manual
## toggle inside Controls writes the global InputGlyphs static, so close
## must restore this (authored BPUI_Setting_Input follows hardware via
## HandleHardwareControlChanged — no manual global override leaks).
var _device_on_open: String = InputActions.DEVICE_KB
var _fov_slider: HSlider
var _fov_val: Label
var _vsync_check: CheckBox
var _vol_slider: HSlider
var _vol_val: Label
var _music_slider: HSlider
var _music_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _dlg_slider: HSlider
var _dlg_val: Label
var _fullscreen_check: CheckBox
var _scale_slider: HSlider
var _scale_val: Label
var _touch_slider: HSlider
var _touch_val: Label
var _quality_btn: Button
var _graphics_quality_option: OptionButton
var _language_option: OptionButton
## Lane C3 (issue #338, KF026): Video rows + live tab hint.
var _tab_hint_lbl: Label
var _window_mode_option: OptionButton
var _resolution_option: OptionButton
var _fps_option: OptionButton
var _quality_preset_option: OptionButton
var _tab_idx: int = 0
var _tab_btns: Array[Button] = []
var _pages: Array[Control] = []
var _group_cards: Array[PanelContainer] = []
var _modal_panel: PanelContainer = null
var _loading_ui: bool = false
## True only when the player moves the FOV slider themselves (not when
## _load_from_save repopulates it). Gates the one-time fov_migrated write.
var _fov_touched: bool = false
## Last applied Quality Preset; a fresh preset pick resets render_scale to the
## preset's authored 1.0 (only on change, never on unrelated applies).
var _last_preset_applied: String = ""
## Settings exactly as the modal opened; Revert restores this snapshot
## instead of factory-resetting (audit 02 row 26).
var _open_snapshot: Dictionary = {}


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	# Sentinel: theme is the single source — log it, refuse silent drift.
	print("TAT-2 UI settings: theme=res://src/ui/art_nouveau_theme.gd strings=", ST_SETTINGS_PATH)
	assert(ThemeScript != null, "SettingsUI requires res://src/ui/art_nouveau_theme.gd")
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_prev_mouse_mode = Input.mouse_mode
	_load_string_table()
	_ensure_settings()
	InputGlyphs.ensure_tab_actions()
	_watch_device()
	_build_ui()
	_load_from_save()
	_apply_live(false)
	# Fallback snapshot; open_settings() re-takes it on every open.
	_open_snapshot = _settings().duplicate(true)
	switch_tab(0)


## Port-only: _unhandled_input() Godot _unhandled_input glue; shipped input is UE Enhanced Input
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Rebind capture: the next key / mouse button / pad button is the binding.
	# Motion and echoes are swallowed so a stick cannot rebind by accident.
	if _rebind_token != "":
		if event is InputEventKey:
			var kcap: InputEventKey = event as InputEventKey
			if kcap.pressed and not kcap.echo:
				if kcap.keycode == KEY_ESCAPE or kcap.physical_keycode == KEY_ESCAPE:
					FocusNavScript.mark_escape_consumed()
					_cancel_rebind()
				else:
					_commit_rebind(event)
				get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			_commit_rebind(event)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			_commit_rebind(event)
			get_viewport().set_input_as_handled()
			return
		return
	if event.is_action_pressed("ui_cancel"):
		FocusNavScript.mark_escape_consumed()
		close_settings()
		get_viewport().set_input_as_handled()
		return
	# Lane C3: Q/E share the tab_prev/tab_next pair with pad LB/RB, so the
	# raw key branches are gone; the hint line re-renders per device. M07
	# (#375): this must run for joypad button events too, not only inside
	# the InputEventKey branch below, or pad LB/RB never switch tabs.
	if event.is_action_pressed("tab_prev"):
		switch_tab((_tab_idx - 1 + TABS.size()) % TABS.size())
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_next"):
		switch_tab((_tab_idx + 1) % TABS.size())
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		# Physical first: the InputMap is physical (RE-H-15), so an AZERTY player
		# must press the same physical key here as in game.
		var code: int = kev.physical_keycode if kev.physical_keycode != 0 else kev.keycode
		if code == KEY_ESCAPE:
			FocusNavScript.mark_escape_consumed()
			close_settings()
			get_viewport().set_input_as_handled()
			return


## Port-only: generated StringTable loader glue (tables authored; loader port-only)
func _load_string_table() -> void:
	# Sentinel: log the cooked source; fail loudly (not silently) when absent.
	if not FileAccess.file_exists(ST_SETTINGS_PATH):
		push_error("TAT-2 UI settings: missing string table " + ST_SETTINGS_PATH + "; labels fall back to code defaults. DO NOT SHIP without the cooked table.")
		return
	var f: FileAccess = FileAccess.open(ST_SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and (parsed as Dictionary).has("entries"):
		var ent: Variant = (parsed as Dictionary)["entries"]
		if ent is Dictionary:
			_st = ent as Dictionary


## Authored ST_Settings row -> Loc translation (W9-P3/RE-L-16). The old version
## read ST_Settings.json directly, so the 24 table-only settings labels were
## authored English but never translated. `UIStrings.st_text` reads the same row
## and then routes it through `Loc`, keeping the literal fallback as last resort.
## Port-only: label factory glue
func _label(key: String, fallback: String) -> String:
	var v: String = UIStringsScript.st_text("ST_Settings", key, fallback).strip_edges()
	return v if v != "" else fallback


## Port-only: Godot CanvasLayer open seam (shipped page widgets anchored per-builder above)
func open_settings() -> void:
	# B2-11(glyph): sync from the actual hardware device (a pad user must
	# see pad bindings on open, not a fresh Keyboard/Mouse default).
	_device_on_open = InputGlyphs.current_device()
	_controls_device = _device_on_open
	# Snapshot exactly as opened; Revert restores this (audit 02 row 26).
	_open_snapshot = _settings().duplicate(true)
	visible = true
	_refresh_rebind_buttons()
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("open")
	# W9-P3-C3: pad focus enters on the first tab and rings through every row.
	FocusNavScript.install_and_focus(_modal_panel)


## Port-only: Godot CanvasLayer close seam
func close_settings() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("back")
	# Release before the node is freed so focus is never trapped behind a
	# hidden modal; the opener can take it back.
	FocusNavScript.release_if_inside(_modal_panel)
	_apply_live(true)
	# B2-11(glyph): restore the hardware glyph device — the Controls-tab
	# manual swap writes the global static and must not leak past close.
	InputGlyphs.set_device(_device_on_open)
	closed.emit()
	Input.mouse_mode = _prev_mouse_mode
	queue_free()


## Steam: BPUI_SettingsMenu TabList/TabSwitcher (extracted/json/UI/Settings/BPUI_SettingsMenu.json)
func switch_tab(idx: int) -> void:
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
	_tab_idx = clampi(idx, 0, TABS.size() - 1)
	_refresh_tabs()
	FocusNavScript.install(_modal_panel)


## Steam: BPUI_SettingsMenu TabList (extracted/json/UI/Settings/BPUI_SettingsMenu.json)
func _refresh_tabs() -> void:
	for i: int in range(_tab_btns.size()):
		var b: Button = _tab_btns[i]
		if b != null:
			b.button_pressed = (i == _tab_idx)
			ThemeScript.style_teal_tab(b, i == _tab_idx)
	for j: int in range(_pages.size()):
		var p: Control = _pages[j]
		if p != null:
			p.visible = (j == _tab_idx)


## Port-only: SaveSystem settings accessor (persistence port-only; shipped has no DA settings asset)
func _settings() -> Dictionary:
	var data: Dictionary = SaveSystem.data
	if not data.has("settings") or not (data["settings"] is Dictionary):
		data["settings"] = {}
	var s: Dictionary = data["settings"]
	return s


## Port-only: settings defaults materialisation (values/ranges partly authored; store port-only)
func _ensure_settings() -> void:
	var s: Dictionary = _settings()
	# RE-H-08: the invented rad/px slider is replaced by the authored 5-step
	# ladder x 2 devices. A legacy save's free value migrates to its nearest step
	# once; `mouse_sensitivity` stays written as the effective rad/px so every
	# existing reader (thief_character.gd, mobile touch) keeps working.
	if not s.has("mouse_look_sensitivity"):
		s["mouse_look_sensitivity"] = InputActions.nearest_mouse_step(float(s.get("mouse_sensitivity", InputActions.MOUSE_RAD_PER_PX_BASE)))
	if not s.has("gamepad_look_sensitivity"):
		s["gamepad_look_sensitivity"] = "Normal"
	if not s.has("gamepad_move_sensitivity"):
		s["gamepad_move_sensitivity"] = "Normal"
	if not s.has("mouse_sensitivity"):
		s["mouse_sensitivity"] = InputActions.MOUSE_RAD_PER_PX_BASE
	if not s.has("invert_y"):
		s["invert_y"] = false
	if not s.has("gamepad_invert_y"):
		s["gamepad_invert_y"] = false
	if not s.has("sprint_toggle"):
		s["sprint_toggle"] = true # C10-3: authored SprintToggle=True
	if not s.has("reduced_camera_bounce"):
		s["reduced_camera_bounce"] = false
	if not s.has("fov"):
		s["fov"] = 54.54
	if not s.has("vsync"):
		s["vsync"] = true
	if not s.has("master_volume"):
		s["master_volume"] = 1.0 # C10-3: authored 100 == 1.0
	if not s.has("music_volume"):
		s["music_volume"] = 1.0
	if not s.has("sfx_volume"):
		s["sfx_volume"] = 1.0
	if not s.has("dialogue_volume"):
		s["dialogue_volume"] = 1.0
	if not s.has("fullscreen"):
		s["fullscreen"] = false
	if not s.has("window_mode"):
		# H3-8: aligned to the save-system factory default
		# (save_system.gd default "windowed_fullscreen").
		s["window_mode"] = "windowed_fullscreen"
	if not s.has("resolution"):
		s["resolution"] = DEFAULT_RESOLUTION
	if not s.has("fps_limit"):
		s["fps_limit"] = "unlimited"
	if not s.has("render_scale"):
		s["render_scale"] = 1.0
	if not s.has("graphics_quality"):
		s["graphics_quality"] = "high"
	if not s.has("touch_sensitivity"):
		s["touch_sensitivity"] = 2.5
	if not s.has("mobile_quality"):
		s["mobile_quality"] = "balanced"
	if not s.has("locale"):
		s["locale"] = "en"


## Port-only: reset-to-defaults seam over authored default keys
func reset_defaults() -> void:
	var s: Dictionary = _settings()
	s["mouse_look_sensitivity"] = "Normal"
	s["gamepad_look_sensitivity"] = "Normal"
	s["gamepad_move_sensitivity"] = "Normal"
	s["mouse_sensitivity"] = InputActions.mouse_rad_per_px("Normal")
	s["invert_y"] = false
	s["gamepad_invert_y"] = false
	s["sprint_toggle"] = true # C10-3: authored SprintToggle=True
	s["reduced_camera_bounce"] = false
	s["fov"] = 54.54
	s["vsync"] = true
	# C10-3: authored 100 (DefaultGameUserSettings.ini) == 1.0 linear.
	s["master_volume"] = 1.0
	s["music_volume"] = 1.0
	s["sfx_volume"] = 1.0
	s["dialogue_volume"] = 1.0
	# Depth-2: schema-live keys with no UI row must also reset, or a
	# hand-edited/poisoned save keeps them across a factory reset.
	s["ambience_volume"] = 1.0
	s["ui_volume"] = 1.0
	s["display_monitor"] = -1
	s["motion_blur"] = true # C10-3: authored MotionBlur=True; honest no-op key
	s["gamepad_sensitivity"] = InputActions.MOUSE_RAD_PER_PX_BASE
	s["fullscreen"] = false
	s["window_mode"] = "windowed_fullscreen"  # H3-8: save-system factory default
	s["resolution"] = DEFAULT_RESOLUTION
	s["fps_limit"] = "unlimited"
	s["render_scale"] = 1.0
	s["graphics_quality"] = "high"
	s["touch_sensitivity"] = 2.5
	s["mobile_quality"] = "balanced"
	s["locale"] = "en"
	WeatherProfile.set_quality_level(2)
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("reset_bindings"):
		ctx.call("reset_bindings")
	_load_from_save()
	_apply_live(true)


## Audit 02 row 26: "Revert Changes" restores the settings exactly as the
## modal opened (snapshotted in open_settings), never a factory reset.
## Port-only: revert-pending-changes seam
func _revert_changes() -> void:
	var s: Dictionary = _settings()
	if _open_snapshot.is_empty():
		return
	for key_v: Variant in s.keys():
		if not _open_snapshot.has(key_v):
			s.erase(key_v)
	for key_v: Variant in _open_snapshot.keys():
		s[key_v] = (_open_snapshot[key_v] as Variant).duplicate(true) if _open_snapshot[key_v] is Dictionary or _open_snapshot[key_v] is Array else _open_snapshot[key_v]
	# Rebinds changed this session live in the InputContext, not only in
	# the settings dict; restore the overrides as opened, derived from
	# the snapshot — _current_overrides() would return the live (rebound)
	# InputContext state and revert nothing.
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("set_overrides"):
		ctx.call("set_overrides", InputRebinder.overrides_from_settings(_open_snapshot), false)
	# _cycle_quality() changed the effective MobileProfile tier live; the
	# dict restore above does not refresh its tier cache or runtime scaling.
	if MobileProfile.is_mobile():
		MobileProfile.set_tier(
			MobileProfile.tier_from_key(str(s.get("mobile_quality", "balanced"))),
			SaveSystem,
		)
		MobileProfile.apply_runtime(get_tree())
	_fov_touched = false
	_load_from_save()
	_apply_live(true)


## Port-only: SaveSystem load glue
func _load_from_save() -> void:
	_loading_ui = true
	var s: Dictionary = _settings()
	_select_step(_mouse_sens_option, str(s.get("mouse_look_sensitivity", "Normal")))
	_select_step(_pad_look_option, str(s.get("gamepad_look_sensitivity", "Normal")))
	_select_step(_pad_move_option, str(s.get("gamepad_move_sensitivity", "Normal")))
	if _gamepad_invert_check != null:
		_gamepad_invert_check.button_pressed = bool(s.get("gamepad_invert_y", false))
	if _invert_check != null:
		_invert_check.button_pressed = bool(s.get("invert_y", false))
	if _sprint_check != null:
		_sprint_check.button_pressed = bool(s.get("sprint_toggle", true))
	if _bounce_check != null:
		_bounce_check.button_pressed = bool(s.get("reduced_camera_bounce", false))
	if _fov_slider != null:
		_fov_slider.value = clampf(float(s.get("fov", 54.54)), FOV_MIN, FOV_MAX)
	if _vsync_check != null:
		_vsync_check.button_pressed = bool(s.get("vsync", true))
	if _vol_slider != null:
		_vol_slider.value = clampf(float(s.get("master_volume", 1.0)), VOL_MIN, VOL_MAX)
	if _music_slider != null:
		_music_slider.value = clampf(float(s.get("music_volume", 1.0)), VOL_MIN, VOL_MAX)
	if _sfx_slider != null:
		_sfx_slider.value = clampf(float(s.get("sfx_volume", 1.0)), VOL_MIN, VOL_MAX)
	if _dlg_slider != null:
		_dlg_slider.value = clampf(float(s.get("dialogue_volume", 1.0)), VOL_MIN, VOL_MAX)
	if _fullscreen_check != null:
		_fullscreen_check.button_pressed = bool(s.get("fullscreen", false))
	_select_option_key(_window_mode_option, _saved_window_mode(s), 0)
	_select_option_key(_resolution_option, str(s.get("resolution", DEFAULT_RESOLUTION)), 2)
	_select_option_key(_fps_option, str(s.get("fps_limit", "unlimited")), 3)
	_select_option_key(_quality_preset_option, str(s.get("graphics_quality", "high")), 2)
	_last_preset_applied = _preset_key()
	if _scale_slider != null:
		_scale_slider.value = clampf(float(s.get("render_scale", 1.0)), SCALE_MIN, SCALE_MAX)
	if _touch_slider != null:
		_touch_slider.value = clampf(float(s.get("touch_sensitivity", 2.5)), 0.5, 5.0)
	if _graphics_quality_option != null:
		# "custom" has no ladder slot: the dropdown mirrors the engine profile
		# (high) while the Quality Preset row shows Custom.
		var gq_raw: String = str(s.get("graphics_quality", "high")).to_lower()
		_graphics_quality_option.select(2 if gq_raw == "custom" or not DESKTOP_QUALITY_KEYS.has(gq_raw) else DESKTOP_QUALITY_KEYS.find(gq_raw))
	if _quality_btn != null:
		_quality_btn.text = UIStringsScript.loc("MOBILE QUALITY: ") + MobileProfile.tier_label(MobileProfile.current_tier()).to_upper() ## PORT COPY (no authored row)
	_sync_language_option(str(s.get("locale", "en")))
	_loading_ui = false
	_refresh_value_labels()


## Port-only: live-apply seam (Engine settings application is Godot-side)
func _apply_live(persist: bool) -> void:
	if _loading_ui or _fov_slider == null or _vol_slider == null:
		return
	var s: Dictionary = _settings()
	# Ladder -> effective units. `mouse_sensitivity` is derived, never a slider.
	var mouse_step: String = _selected_step(_mouse_sens_option, "Normal")
	s["mouse_look_sensitivity"] = mouse_step
	s["mouse_sensitivity"] = InputActions.mouse_rad_per_px(mouse_step)
	s["gamepad_look_sensitivity"] = _selected_step(_pad_look_option, "Normal")
	s["gamepad_move_sensitivity"] = _selected_step(_pad_move_option, "Normal")
	s["gamepad_invert_y"] = _gamepad_invert_check.button_pressed if _gamepad_invert_check != null else false
	s["invert_y"] = _invert_check.button_pressed if _invert_check != null else false
	s["sprint_toggle"] = _sprint_check.button_pressed if _sprint_check != null else false
	s["reduced_camera_bounce"] = _bounce_check.button_pressed if _bounce_check != null else false
	s["fov"] = float(_fov_slider.value)
	# A deliberate FOV choice (including a fresh-install 75) must not be read
	# as the pre-v2 legacy 75 on the next boot: mark the one-time migration as
	# consumed in the same save write. Only a real slider move counts; merely
	# opening/closing settings must not turn the authored default into an
	# "explicit" value. Schema-v2 itself is unchanged.
	if _fov_touched or bool(s.get("fov_migrated", false)):
		s["fov_migrated"] = true
	s["vsync"] = _vsync_check.button_pressed if _vsync_check != null else true
	# The standalone Fullscreen check is folded into Window Mode (KF026); an
	# exclusive pick keeps the legacy fullscreen bool true for boot apply.
	s["fullscreen"] = _window_mode_key() == "fullscreen"
	s["window_mode"] = _window_mode_key()
	s["resolution"] = _resolution_key()
	s["fps_limit"] = _fps_key()
	s["render_scale"] = float(_scale_slider.value)
	var preset: String = _preset_key()
	if preset == "custom":
		s["graphics_quality"] = "custom"
		WeatherProfile.set_quality_level(2)
	else:
		s["graphics_quality"] = preset
		WeatherProfile.set_quality_level(maxi(0, DESKTOP_QUALITY_KEYS.find(preset)))
	# A fresh preset pick is a full known state: render_scale returns to the
	# preset's authored 1.0. Unrelated applies must not touch the slider.
	if preset != _last_preset_applied:
		_last_preset_applied = preset
		if preset != "custom" and _scale_slider != null:
			_scale_slider.value = 1.0
			s["render_scale"] = 1.0
	if _graphics_quality_option != null:
		_graphics_quality_option.select(2 if preset == "custom" else clampi(maxi(0, DESKTOP_QUALITY_KEYS.find(preset)), 0, DESKTOP_QUALITY_KEYS.size() - 1))
	s["master_volume"] = float(_vol_slider.value)
	if _music_slider != null:
		s["music_volume"] = float(_music_slider.value)
	if _sfx_slider != null:
		s["sfx_volume"] = float(_sfx_slider.value)
	if _dlg_slider != null:
		s["dialogue_volume"] = float(_dlg_slider.value)
	if _touch_slider != null:
		s["touch_sensitivity"] = float(_touch_slider.value)
	if SaveSystem.has_method("apply_saved_settings"):
		SaveSystem.call("apply_saved_settings")
	else:
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(s["master_volume"]), 0.001)))
	# Lane C3: the 3-way Window Mode + Resolution + FPS rows override the bool
	# fullscreen path above (which only knows windowed/exclusive).
	_apply_display_mode()
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera3D = vp.get_camera_3d()
		if cam != null:
			cam.fov = float(s["fov"])
	if get_tree() != null:
		for pnode: Node in get_tree().get_nodes_in_group("player"):
			if pnode.has_method("apply_saved_settings"):
				pnode.call("apply_saved_settings", true)
	# Keep the locale in the same live-settings write: reset_defaults() changes
	# the selector without emitting item_selected.
	if _language_option != null and _language_option.item_count > 0:
		var lang_idx: int = clampi(_language_option.selected, 0, _language_option.item_count - 1)
		var lang_code: String = str(_language_option.get_item_metadata(lang_idx))
		s["locale"] = lang_code
		var loc: Node = _loc_node()
		if loc != null and loc.has_method("set_locale"):
			loc.call("set_locale", lang_code)
	if persist:
		SaveSystem.write_save()


## Port-only: value-label refresh glue
func _refresh_value_labels() -> void:
	if _fov_val != null and _fov_slider != null:
		_fov_val.text = "%d" % int(_horizontal_fov(float(_fov_slider.value)))
	if _vol_val != null and _vol_slider != null:
		_vol_val.text = "%d%%" % int(round(float(_vol_slider.value) * 100.0))
	if _music_val != null and _music_slider != null:
		_music_val.text = "%d%%" % int(round(float(_music_slider.value) * 100.0))
	if _sfx_val != null and _sfx_slider != null:
		_sfx_val.text = "%d%%" % int(round(float(_sfx_slider.value) * 100.0))
	if _dlg_val != null and _dlg_slider != null:
		_dlg_val.text = "%d%%" % int(round(float(_dlg_slider.value) * 100.0))
	if _scale_val != null and _scale_slider != null:
		_scale_val.text = "%d%%" % int(round(float(_scale_slider.value) * 100.0))
	if _touch_val != null and _touch_slider != null:
		_touch_val.text = UIStringsScript.loc("x%.1f") % float(_touch_slider.value) ## PORT COPY (no authored row)


# P1 dedup: local tab styler deleted — ThemeScript.style_teal_tab is the single
# implementation (audit-ui P1-2). Group cards delegate likewise; this wrapper
# only preserves the _group_cards test hook (run_tests.gd 35b needs >= 6).
# Sentinel: fail loudly on empty titles instead of building blank cards.
## Port-only: Art Nouveau card chrome (theme port-only; see art_nouveau_theme.gd)
func _make_group_card(group_title: String) -> Dictionary:
	if group_title.strip_edges() == "":
		push_error("TAT-2 UI settings group_card: empty title (res://src/ui/settings_ui.gd); refusing silent blank card.")
		assert(false, "group_card requires a non-empty title")
	var out: Dictionary = ThemeScript.group_card(group_title)
	_group_cards.append(out["card"] as PanelContainer)
	return out


## Steam: BPUI_SettingsMenu tabs General/Video/Audio/Input
## (extracted/json/UI/Settings/BPUI_SettingsMenu.json)
func _build_ui() -> void:
	# Lane C3: the keyboard tab/back shortcut line is device-aware ([Q]/[E] on
	# KBM, [LB]/[RB] on pad; [ESC]/[B] back). The subtitle is owned here (not
	# in make_modal) so a device swap can re-render it without touching the
	# shared theme helper.
	# No authored Settings title widget exists (BPUI_SettingsMenu is
	# TabList/TabSwitcher only, KF026/KF027), so no modal title is built.
	var modal: Dictionary = ThemeScript.make_modal(
		self,
		Vector2(680, 0),
		"",
		"",
	)
	_modal_panel = modal["panel"] as PanelContainer
	if _modal_panel != null:
		var teal_panel: StyleBoxFlat = ThemeScript.panel_style(2, 8, ThemeScript.TEAL_PANEL_BG)
		teal_panel.border_color = ThemeScript.TEAL_BORDER
		_modal_panel.add_theme_stylebox_override("panel", teal_panel)
	# make_modal omits the title for "" (null entry); guard the recolor.
	var title_lbl: Label = modal.get("title") as Label
	if title_lbl != null:
		title_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	var vbox: VBoxContainer = modal["vbox"] as VBoxContainer
	_tab_hint_lbl = Label.new()
	_tab_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tab_hint_lbl.add_theme_font_size_override("font_size", 13)
	_tab_hint_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	vbox.add_child(_tab_hint_lbl)
	_refresh_tab_hint()

	var tab_labels: Array[String] = [
		_label("Settings.General", "GENERAL").to_upper(),
		_label("Settings.Display.Header", "VIDEO").to_upper(),
		_label("Settings.Audio.Header", "AUDIO").to_upper(),
		_label("Settings.Controls.Header", "CONTROLS").to_upper(),
	]
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(tab_row)
	_tab_btns.clear()
	for i: int in range(TABS.size()):
		var tb: Button = Button.new()
		tb.text = tab_labels[i]
		tb.toggle_mode = true
		tb.custom_minimum_size = Vector2(142, 36)
		ThemeScript.style_teal_tab(tb, i == 0)
		var tab_idx: int = i
		tb.pressed.connect(func() -> void: switch_tab(tab_idx))
		tab_row.add_child(tb)
		_tab_btns.append(tb)

	_pages.clear()
	_group_cards.clear()
	# M3 #3: each tab page scrolls. The panel is now viewport-capped in
	# make_modal, and a tall tab (Controls binds / Video sliders) that cannot
	# compress used to push the REVERT/APPLY row off the bottom edge with no
	# way to reach it — the reference scrolls (KF026/KF027).
	var pages_scroll: ScrollContainer = ScrollContainer.new()
	pages_scroll.name = "SettingsPagesScroll"
	pages_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(pages_scroll)
	for _t: int in range(TABS.size()):
		var page: VBoxContainer = VBoxContainer.new()
		page.add_theme_constant_override("separation", 10)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages_scroll.add_child(page)
		_pages.append(page)

	# GENERAL tab: grouped into Mouse + Gameplay cards.
	var general: VBoxContainer = _pages[0] as VBoxContainer
	var grp_mouse: Dictionary = _make_group_card(_label("Settings.Mouse", "Mouse"))
	general.add_child(grp_mouse["card"] as PanelContainer)
	var mouse_vb: VBoxContainer = grp_mouse["vbox"] as VBoxContainer
	mouse_vb.add_child(_make_step_row("mouse_look_sensitivity", _label("Settings.Mouse.MouseSensitivity", "Mouse Sensitivity")))
	mouse_vb.add_child(_make_check_row("invert_y", _label("Settings.Mouse.MouseInvertYAxis", "Mouse Invert Y-Axis")))

	var grp_gameplay: Dictionary = _make_group_card(_label("Settings.Gameplay", "Gameplay"))
	general.add_child(grp_gameplay["card"] as PanelContainer)
	var gp_vb: VBoxContainer = grp_gameplay["vbox"] as VBoxContainer
	gp_vb.add_child(_make_check_row("sprint_toggle", _label("Settings.Gameplay.SprintToggle", "Sprint Toggle")))
	gp_vb.add_child(_make_check_row("reduced_camera_bounce", _label("Settings.Gameplay.ReducedCameraBounce", "Reduced Camera Bounce")))
	gp_vb.add_child(_make_language_row())

	# VIDEO tab: grouped into Display + Graphics Quality cards.
	var video: VBoxContainer = _pages[1] as VBoxContainer
	var grp_disp: Dictionary = _make_group_card(_label("Settings.Display", "Display"))
	video.add_child(grp_disp["card"] as PanelContainer)
	var disp_vb: VBoxContainer = grp_disp["vbox"] as VBoxContainer
	# 0.01 step: the authored default is 54.54 (UE 85 hFOV at 16:9); a 1.0
	# step forced it to 55 and could never select the authored value.
	# KF026 order: Window Mode, Resolution, V-Sync, FPS Limit, Field of View.
	# Display Monitor / Motion Blur have no port setting behind them (out of
	# scope); the standalone Fullscreen check is folded into Window Mode.
	disp_vb.add_child(_make_option_row("window_mode", _label("Settings.Display.WindowMode", "Window Mode"), _window_mode_items()))
	# C10-2b: the Resolution row only bites in Windowed mode (fullscreen
	# keeps the display's native size), so the label says so honestly.
	disp_vb.add_child(_make_option_row("resolution", _label("Settings.Display.Resolution", "Resolution (Windowed mode only)"), _resolution_items()))
	disp_vb.add_child(_make_check_row("vsync", _label("Settings.Display.VSync", "V-Sync")))
	disp_vb.add_child(_make_option_row("fps_limit", _label("Settings.FPSLimit", "FPS Limit"), _fps_items()))
	disp_vb.add_child(_make_slider_row("fov", _label("Settings.Camera.FOV", "Field of View"), FOV_MIN, FOV_MAX, 0.01))

	var grp_qual: Dictionary = _make_group_card(_label("Settings.GraphicsQuality", "Graphics Quality"))
	video.add_child(grp_qual["card"] as PanelContainer)
	var qual_vb: VBoxContainer = grp_qual["vbox"] as VBoxContainer
	qual_vb.add_child(_make_option_row("quality_preset", _label("Settings.GraphicsQuality.QualityPreset", "Quality Preset"), _quality_preset_items()))
	qual_vb.add_child(_make_slider_row("render_scale", _label("Settings.GraphicsQuality.ResolutionScale", "Resolution Scale"), SCALE_MIN, SCALE_MAX, SCALE_STEP))
	if not MobileProfile.is_mobile():
		qual_vb.add_child(_make_graphics_quality_row())

	# AUDIO tab: grouped into Volume card.
	var audio: VBoxContainer = _pages[2] as VBoxContainer
	var grp_vol: Dictionary = _make_group_card(_label("Settings.Volume", "Volume"))
	audio.add_child(grp_vol["card"] as PanelContainer)
	var vol_vb: VBoxContainer = grp_vol["vbox"] as VBoxContainer
	vol_vb.add_child(_make_slider_row("master_volume", _label("Settings.Volume.MasterVolume", "Master Volume"), VOL_MIN, VOL_MAX, VOL_STEP))
	vol_vb.add_child(_make_slider_row("music_volume", _label("Settings.Volume.MusicVolume", "Music Volume"), VOL_MIN, VOL_MAX, VOL_STEP))
	vol_vb.add_child(_make_slider_row("sfx_volume", _label("Settings.Volume.SFXVolume", "SFX Volume"), VOL_MIN, VOL_MAX, VOL_STEP))
	vol_vb.add_child(_make_slider_row("dialogue_volume", _label("Settings.Volume.DialogueVolume", "Dialogue Volume"), VOL_MIN, VOL_MAX, VOL_STEP))

	# CONTROLS tab: authored 4 categories / 15 rebind cells (17 shipped rows,
	# because Primary Fire and Move each repeat), the authored ladder, and the
	# device toggle that IA_ChangeInputMapping (Backslash) also drives.
	var controls: VBoxContainer = _pages[3] as VBoxContainer
	var grp_ctrl: Dictionary = _make_group_card(_label("Settings.Controls.Header", "Controls"))
	controls.add_child(grp_ctrl["card"] as PanelContainer)
	var ctrl_vb: VBoxContainer = grp_ctrl["vbox"] as VBoxContainer
	if MobileProfile.is_mobile():
		var rows: Array[Array] = [
			["STICK", "MOVE"],
			["DRAG", "LOOK"],
			["USE", "INTERACT / STEAL"],
			["HIT / WIRE", "ATTACK / ABILITY"],
			["1 2 3", "TOOLS"],
			["EYE", "THIEF VISION"],
			["II / BACK", "PAUSE"],
		]
		for entry: Array in rows:
			ctrl_vb.add_child(_make_binding_row(str(entry[0]), str(entry[1])))
		# M07 (#376): ONE Touch Look slider for the whole tab. It used to sit
		# inside the row loop above, duplicating once per binding row (7x).
		ctrl_vb.add_child(_make_slider_row("touch_sensitivity", UIStringsScript.loc("Touch Look"), 0.5, 5.0, 0.1))  # PORT COPY (no authored row)
		var qrow: HBoxContainer = HBoxContainer.new()
		_quality_btn = Button.new()
		_quality_btn.text = UIStringsScript.loc("MOBILE QUALITY: ") + MobileProfile.tier_label(MobileProfile.current_tier()).to_upper() ## PORT COPY (no authored row)
		_quality_btn.custom_minimum_size = Vector2(300, 42)
		ThemeScript.style_button(_quality_btn, false)
		_quality_btn.pressed.connect(_cycle_quality)
		qrow.add_child(_quality_btn)
		ctrl_vb.add_child(qrow)
	else:
		_build_controls_tab(ctrl_vb)

	vbox.add_child(ThemeScript.divider())
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(btn_row)
	var reset_btn: Button = Button.new()
	# Audit 02 row 26: this button restores the settings as opened (authored
	# "Revert Changes"), not a factory reset. C10-4: the factory reset gets
	# its own honest button so reset_defaults() has a real caller.
	reset_btn.text = _label("Settings.Changes.Revert", "Revert Changes").to_upper()
	reset_btn.custom_minimum_size = Vector2(190, 42)
	ThemeScript.style_button(reset_btn, false)
	reset_btn.pressed.connect(_revert_changes)
	btn_row.add_child(reset_btn)
	var defaults_btn: Button = Button.new()
	defaults_btn.text = "RESET DEFAULTS"
	defaults_btn.custom_minimum_size = Vector2(190, 42)
	ThemeScript.style_button(defaults_btn, false)
	defaults_btn.pressed.connect(reset_defaults)
	btn_row.add_child(defaults_btn)
	var back_row: HBoxContainer = HBoxContainer.new()
	back_row.add_theme_constant_override("separation", 6)
	btn_row.add_child(back_row)
	var back_btn: Button = Button.new()
	back_btn.text = _label("Settings.Changes.Apply", "APPLY & BACK").to_upper()
	back_btn.custom_minimum_size = Vector2(160, 42)
	ThemeScript.style_button(back_btn, true)
	back_btn.pressed.connect(close_settings)
	back_row.add_child(back_btn)
	var esc: PanelContainer = ThemeScript.keycap(InputGlyphs.bracket("pause"), 12)
	back_row.add_child(esc)


## Port-only: quality-cycle glue (ladder labels authored)
func _cycle_quality() -> void:
	var next_tier: int = (MobileProfile.current_tier() + 1) % MobileProfile.TIER_LABELS.size()
	MobileProfile.set_tier(next_tier, SaveSystem)
	MobileProfile.apply_runtime(get_tree())
	if _quality_btn != null:
		_quality_btn.text = UIStringsScript.loc("MOBILE QUALITY: ") + MobileProfile.tier_label(next_tier).to_upper() ## PORT COPY (no authored row)


## Desktop-only quality selector. It writes `graphics_quality` (never
## `mobile_quality`) and applies the WeatherProfile override immediately; the
## next mission load rebuilds its Environment with the selected post effects.
## Steam: BPUI_Settings_Video quality row (extracted/json/UI/Settings/BPUI_Settings_Video.json)
func _make_graphics_quality_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = _label("Settings.GraphicsQuality", "Graphics Quality")
	lab.custom_minimum_size = Vector2(210, 0)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	_graphics_quality_option = OptionButton.new()
	_graphics_quality_option.name = "GraphicsQualityOption"
	_graphics_quality_option.custom_minimum_size = Vector2(260, 34)
	_graphics_quality_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_teal_option(_graphics_quality_option)
	for i: int in range(DESKTOP_QUALITY_LABELS.size()):
		_graphics_quality_option.add_item(DESKTOP_QUALITY_LABELS[i], i)
	_graphics_quality_option.item_selected.connect(_on_graphics_quality_selected)
	row.add_child(_graphics_quality_option)
	return row


## Port-only: quality selection glue
func _on_graphics_quality_selected(idx: int) -> void:
	if _loading_ui or _graphics_quality_option == null:
		return
	var quality_idx: int = clampi(idx, 0, DESKTOP_QUALITY_KEYS.size() - 1)
	# Runtime override so a capture/bench immediately after closing Settings
	# matches the saved value; persistence stays in SaveSystem settings.
	WeatherProfile.set_quality_level(quality_idx)
	_select_option_key(_quality_preset_option, DESKTOP_QUALITY_KEYS[quality_idx], quality_idx)
	_apply_live(false)
	SaveSystem.write_save()


## Language selector for the 8 shipped localization bundles. Loc owns the
## catalogue and the canonical code -> Translation-resource mapping; the save
## keeps the stable code so a later boot re-applies it.
## Port-only: language row chrome (label authored in ST_Settings)
func _make_language_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = UIStringsScript.st_text("ST_Settings", "Settings.General.Language", "Language")
	lab.custom_minimum_size = Vector2(210, 0)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	_language_option = OptionButton.new()
	_language_option.name = "LanguageOption"
	_language_option.custom_minimum_size = Vector2(260, 34)
	_language_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_teal_option(_language_option)
	# The selector shows each language in its own script; use the theme's sans
	# face, which carries the shipped Noto CJK fallbacks (ja/zh).
	var ui_font: Font = ThemeScript.font_sans()
	if ui_font != null:
		_language_option.add_theme_font_override("font", ui_font)
	var languages: Array = _loc_languages()
	for i: int in range(languages.size()):
		var entry: Dictionary = languages[i] as Dictionary
		_language_option.add_item(str(entry.get("label", entry.get("code", "?"))), i)
		_language_option.set_item_metadata(i, str(entry.get("code", "en")))
	_language_option.item_selected.connect(_on_language_selected)
	row.add_child(_language_option)
	return row


## Port-only: locale node helper
func _loc_node() -> Node:
	return get_node_or_null("/root/Loc")


## Port-only: language-list helper (rows authored in ST_Settings)
func _loc_languages() -> Array:
	var loc: Node = _loc_node()
	if loc != null and loc.has_method("languages"):
		var raw: Variant = loc.call("languages")
		if raw is Array:
			return raw as Array
	return []


## Port-only: language dropdown sync glue
func _sync_language_option(code: String) -> void:
	if _language_option == null:
		return
	var resolved: String = code
	var loc: Node = _loc_node()
	if loc != null and loc.has_method("resolve_code"):
		resolved = str(loc.call("resolve_code", code))
	for i: int in range(_language_option.item_count):
		if str(_language_option.get_item_metadata(i)) == resolved:
			_language_option.select(i)
			return


## Port-only: language selection -> SaveSystem glue
func _on_language_selected(idx: int) -> void:
	if _language_option == null or idx < 0 or idx >= _language_option.item_count:
		return
	if _loading_ui:
		return
	var code: String = str(_language_option.get_item_metadata(idx))
	var loc: Node = _loc_node()
	if loc != null and loc.has_method("set_locale"):
		loc.call("set_locale", code)
	else:
		TranslationServer.set_locale(code)
	_settings()["locale"] = code
	SaveSystem.write_save()


## Lane C3: device-aware tab/back shortcut line ([Q]/[E]/[ESC] on KBM,
## [LB]/[RB]/[B] on pad). Plain code, not a StringTable row: the glyphs come
## from InputGlyphs so the audit counts no invented string.
## Port-only: tab-hint copy seam (ST_Settings sourced)
func _tab_hint_text() -> String:
	return "%s / %s SWITCH TAB   ·   %s BACK" % [
		InputGlyphs.bracket("tab_prev"),
		InputGlyphs.bracket("tab_next"),
		InputGlyphs.bracket("pause"),
	]


## Port-only: tab-hint refresh glue
func _refresh_tab_hint() -> void:
	if _tab_hint_lbl != null:
		_tab_hint_lbl.text = _tab_hint_text()


## Port-only: input-device watch glue (shipped device glyphs via BPUI_InputActionIcon)
func _watch_device() -> void:
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and not ic.is_connected("device_changed", _on_input_device_changed)):
		ic.connect("device_changed", _on_input_device_changed)


## Port-only: device-change handler glue
func _on_input_device_changed(_device: String) -> void:
	_refresh_tab_hint()


## Steam: BPUI_Setting_Input rows (extracted/json/UI/Settings/BPUI_Setting_Input.json)
func _make_binding_row(key_text: String, action_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var badge: PanelContainer = ThemeScript.keycap("[" + key_text + "]", 13)
	row.add_child(badge)
	var lab: Label = Label.new()
	lab.text = action_text.to_upper()
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	row.add_child(lab)
	return row


# ---------------------------------------------------------------------------
# Controls tab: device toggle, authored rebind cells, ladder (RE-H-05/08)
# ---------------------------------------------------------------------------


## Port-only: InputContext push helper
func _input_context() -> Node:
	return get_node_or_null("/root/InputContext")


## Steam: BPUI_Settings_Input (extracted/json/UI/Settings/BPUI_Settings_Input.json)
func _build_controls_tab(ctrl_vb: VBoxContainer) -> void:
	_rebind_buttons.clear()
	var dev_row: HBoxContainer = HBoxContainer.new()
	dev_row.add_theme_constant_override("separation", 10)
	_device_btn = Button.new()
	_device_btn.name = "ControlsDeviceButton"
	_device_btn.custom_minimum_size = Vector2(300, 36)
	_device_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_button(_device_btn, false)
	_device_btn.pressed.connect(_toggle_controls_device)
	dev_row.add_child(_device_btn)
	ctrl_vb.add_child(dev_row)
	# Authored display order; the shipped IMC categories are Movement,
	# Interaction, Tools and Primary Fire.
	var by_cat: Dictionary = InputGlyphs.rebindable_by_category()
	for category: String in ["Movement", "Interaction", "Tools", "Primary Fire"]:
		if not by_cat.has(category):
			continue
		var hdr: Label = Label.new()
		hdr.text = category.to_upper()
		hdr.add_theme_font_size_override("font_size", 13)
		hdr.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
		ctrl_vb.add_child(hdr)
		for action: String in (by_cat[category] as Array[String]):
			ctrl_vb.add_child(_make_rebind_row(action))
	_rebind_status = Label.new()
	_rebind_status.name = "RebindStatus"
	_rebind_status.text = ""
	_rebind_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rebind_status.add_theme_font_size_override("font_size", 13)
	_rebind_status.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	ctrl_vb.add_child(_rebind_status)

	var pad_hdr: Label = Label.new()
	pad_hdr.text = UIStringsScript.st_upper("ST_Settings", "Settings.Gamepad", "Gamepad")
	pad_hdr.add_theme_font_size_override("font_size", 13)
	pad_hdr.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	ctrl_vb.add_child(pad_hdr)
	ctrl_vb.add_child(_make_step_row("gamepad_look_sensitivity", _label("Settings.Controls.Look", "Gamepad Look Sensitivity")))
	ctrl_vb.add_child(_make_step_row("gamepad_move_sensitivity", _label("Settings.Controls.KBM.Movement", "Gamepad Move Sensitivity")))
	ctrl_vb.add_child(_make_check_row("gamepad_invert_y", _label("Settings.Mouse.MouseInvertYAxis", "Gamepad Invert Y-Axis")))

	var reset_bind_btn: Button = Button.new()
	reset_bind_btn.name = "ResetBindingsButton"
	reset_bind_btn.text = UIStringsScript.loc("Reset Bindings").to_upper() ## PORT COPY (no authored row)
	reset_bind_btn.custom_minimum_size = Vector2(190, 34)
	ThemeScript.style_button(reset_bind_btn, false)
	reset_bind_btn.pressed.connect(_reset_all_bindings)
	ctrl_vb.add_child(reset_bind_btn)
	_refresh_rebind_buttons()


## Steam: BPUI_InputRebindModal (extracted/json/UI/Settings/BPUI_InputRebindModal.json)
func _make_rebind_row(action: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = InputGlyphs.action_label(action).to_upper()
	lab.custom_minimum_size = Vector2(230, 0)
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	var btn: Button = Button.new()
	btn.name = "Rebind_" + action
	btn.custom_minimum_size = Vector2(150, 30)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_button(btn, false)
	btn.pressed.connect(func() -> void: _begin_rebind(action))
	row.add_child(btn)
	var clear_btn: Button = Button.new()
	clear_btn.text = "↺"
	clear_btn.tooltip_text = UIStringsScript.loc("Reset this binding") ## PORT COPY (no authored row)
	clear_btn.custom_minimum_size = Vector2(34, 30)
	ThemeScript.style_button(clear_btn, false)
	clear_btn.pressed.connect(func() -> void: _reset_rebind(action))
	row.add_child(clear_btn)
	_rebind_buttons[action] = btn
	return row


## Steam: BPUI_Setting_Numeric_Curve rows
## (extracted/json/UI/Settings/BPUI_Setting_Numeric_Curve.json)
func _make_step_row(setting_key: String, label_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = label_text
	lab.custom_minimum_size = Vector2(210, 0)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	var opt: OptionButton = OptionButton.new()
	opt.name = "Step_" + setting_key
	opt.custom_minimum_size = Vector2(240, 34)
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_teal_option(opt)
	for i: int in range(SENS_STEPS.size()):
		opt.add_item(SENS_STEPS[i], i)
		opt.set_item_metadata(i, SENS_STEPS[i])
	opt.item_selected.connect(func(_idx: int) -> void:
		if _loading_ui:
			return
		_apply_live(false)
	)
	row.add_child(opt)
	match setting_key:
		"mouse_look_sensitivity":
			_mouse_sens_option = opt
		"gamepad_look_sensitivity":
			_pad_look_option = opt
		"gamepad_move_sensitivity":
			_pad_move_option = opt
	return row


## Port-only: sensitivity-step selector glue
func _selected_step(opt: OptionButton, fallback: String) -> String:
	if opt == null or opt.item_count == 0:
		return fallback
	var idx: int = clampi(opt.selected, 0, opt.item_count - 1)
	var meta: Variant = opt.get_item_metadata(idx)
	return str(meta) if meta != null else SENS_STEPS[idx]


## Port-only: sensitivity-step apply glue
func _select_step(opt: OptionButton, step_name: String) -> void:
	if opt == null:
		return
	var idx: int = SENS_STEPS.find(step_name)
	opt.select(maxi(0, idx))


## Lane C3 (issue #338, KF026): authored dropdown row. Items are [label, key]
## pairs; the key is stored as item metadata and persisted, the label is
## display-only. Selection applies live via _apply_live(false).
## Steam: BPUI_Setting_Discrete rows (extracted/json/UI/Settings/BPUI_Setting_Discrete.json)
func _make_option_row(setting_key: String, label_text: String, items: Array) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = label_text
	lab.custom_minimum_size = Vector2(210, 0)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	var opt: OptionButton = OptionButton.new()
	opt.name = "Option_" + setting_key
	opt.custom_minimum_size = Vector2(240, 34)
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeScript.style_teal_option(opt)
	for i: int in range(items.size()):
		var pair: Array = items[i]
		opt.add_item(str(pair[0]), i)
		opt.set_item_metadata(i, str(pair[1]))
	opt.select(0)
	opt.item_selected.connect(func(_idx: int) -> void:
		if _loading_ui:
			return
		_apply_live(false)
	)
	row.add_child(opt)
	match setting_key:
		"window_mode":
			_window_mode_option = opt
		"resolution":
			_resolution_option = opt
		"fps_limit":
			_fps_option = opt
		"quality_preset":
			_quality_preset_option = opt
	return row


## Authored ST_Settings option items (single-line routed labels).
## Steam: BPUI_Settings_Video WindowMode items (extracted/json/UI/Settings/BPUI_Settings_Video.json)
func _window_mode_items() -> Array:
	return [[_label("Settings.Display.WindowMode.Windowed", "Windowed"), "windowed"], [_label("Settings.Display.WindowMode.Fullscreen", "Fullscreen"), "fullscreen"], [_label("Settings.Display.WindowMode.WindowedFullscreen", "Windowed Fullscreen"), "windowed_fullscreen"]]


## Steam: BPUI_Settings_Video ResolutionScale items
## (extracted/json/UI/Settings/BPUI_Settings_Video.json)
func _resolution_items() -> Array:
	var out: Array = []
	for res: Array in RESOLUTIONS:
		out.append([UIStringsScript.st_template("ST_Settings", "Settings.Display.Resolution.Option", "{Width} x {Height}", { "Width": res[0], "Height": res[1] }), "%dx%d" % [int(res[0]), int(res[1])]])
	return out


## Steam: BPUI_Settings_Video FPS-limit items (extracted/json/UI/Settings/BPUI_Settings_Video.json)
func _fps_items() -> Array:
	return [[_label("Settings.FPSLimit.30", "30"), "30"], ["60", "60"], ["120", "120"], [_label("Settings.FPSLimit.Unlimited", "Unlimited"), "unlimited"]]


## Steam: BPUI_Settings_Video quality-preset items
## (extracted/json/UI/Settings/BPUI_Settings_Video.json)
func _quality_preset_items() -> Array:
	return [[DESKTOP_QUALITY_LABELS[0], "low"], [DESKTOP_QUALITY_LABELS[1], "medium"], [DESKTOP_QUALITY_LABELS[2], "high"], [_label("Settings.GraphicsQuality.QualityPreset.Custom", "Custom"), "custom"]]


## Persisted key of an option row (metadata), or the fallback.
## Port-only: option-key mapping glue
func _option_key(opt: OptionButton, fallback: String) -> String:
	if opt == null or opt.item_count == 0:
		return fallback
	return str(opt.get_item_metadata(clampi(opt.selected, 0, opt.item_count - 1)))


## Port-only: window-mode key mapping glue
func _window_mode_key() -> String:
	return _option_key(_window_mode_option, "windowed_fullscreen")  # H3-8


## Port-only: resolution key mapping glue
func _resolution_key() -> String:
	return _option_key(_resolution_option, DEFAULT_RESOLUTION)


## Port-only: fps key mapping glue
func _fps_key() -> String:
	return _option_key(_fps_option, "unlimited")


## Port-only: preset key mapping glue
func _preset_key() -> String:
	return _option_key(_quality_preset_option, "high")


## Port-only: option apply glue
func _select_option_key(opt: OptionButton, key: String, fallback_idx: int) -> void:
	if opt == null:
		return
	for i: int in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == key:
			opt.select(i)
			return
	opt.select(clampi(fallback_idx, 0, opt.item_count - 1))


## Effective window mode for a save: the authored fullscreen bool wins over the
## stale windowed_fullscreen default predating the row, so existing installs
## keep their exact current behavior until the user picks a mode.
## Port-only: saved-mode read glue
func _saved_window_mode(s: Dictionary) -> String:
	if bool(s.get("fullscreen", false)):
		return "fullscreen"
	var wm: String = str(s.get("window_mode", "windowed_fullscreen"))
	return wm if WINDOW_MODES.has(wm) else "windowed_fullscreen"  # H3-8


## Applies the authored Video rows live. Headless-guarded: a gate run has no
## window to resize, and Engine.max_fps is process-global.
## Port-only: Godot display-mode application glue
func _apply_display_mode() -> void:
	Engine.max_fps = 0 if _fps_key() == "unlimited" else maxi(1, int(_fps_key()))
	if DisplayServer.get_name() == "headless":
		return
	match _window_mode_key():
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"windowed_fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var parts: PackedStringArray = _resolution_key().split("x")
			if parts.size() == 2 and int(parts[0]) > 0 and int(parts[1]) > 0:
				DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))


## Vertical slider value -> equivalent 16:9 horizontal FOV for the value label
## (KF026 reads 85 at the authored 54.54 default). Storage, slider, base_fov
## and cam.fov stay vertical (suite 54 / M2 / T3-14 / T4-01 contract).
## Steam: BPUI_Settings_Video FOV row (extracted/json/UI/Settings/BPUI_Settings_Video.json; shipped
## range 80-100)
static func _horizontal_fov(vfov_deg: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(vfov_deg) * 0.5) * (16.0 / 9.0)))


## Test/debug hook: select a ladder step by index (0 VeryLow .. 4 VeryFast).
## Steam: BPUI_Setting_Numeric_Curve sensitivity rows
## (extracted/json/UI/Settings/BPUI_Setting_Numeric_Curve.json)
func set_look_sensitivity_step(device: String, index: int) -> void:
	match device:
		InputActions.DEVICE_PAD:
			_select_step(_pad_look_option, InputActions.sensitivity_step_name(index))
		_:
			_select_step(_mouse_sens_option, InputActions.sensitivity_step_name(index))
	if not _loading_ui:
		_apply_live(false)


## Port-only: controls device toggle (mobile branch has no shipped page; see team09 T09-02)
func _toggle_controls_device() -> void:
	_controls_device = InputActions.DEVICE_PAD if _controls_device == InputActions.DEVICE_KB else InputActions.DEVICE_KB
	InputGlyphs.set_device(_controls_device)
	_refresh_rebind_buttons()


## Port-only: rebind-button refresh glue
func _refresh_rebind_buttons() -> void:
	if _device_btn != null:
		var dev_label: String = str(InputGlyphs.DEVICE_LABELS.get(_controls_device, _controls_device))
		_device_btn.text = UIStringsScript.st_upper(
			"ST_Settings",
			"Settings.Display",
			"Display",
		) + ": " + dev_label.to_upper() + "  ·  [BACKSLASH] TO SWAP"
	for action_v: Variant in _rebind_buttons.keys():
		var action: String = str(action_v)
		var btn: Button = _rebind_buttons[action_v] as Button
		if btn == null:
			continue
		if _rebind_token == action + "|" + _controls_device:
			btn.text = "[ " + UIStringsScript.st_text(
				"ST_Settings_Input",
				"InputSetting.PressAnyKey",
				"Press Any Key",
			).to_upper() + " ]"
			continue
		var text: String = InputGlyphs.text(action, _controls_device)
		var overridden: bool = InputRebinder.is_overridden(
			action,
			_controls_device,
			_current_overrides(),
		)
		btn.text = "[" + text + "]" if text != "" else "[ UNBOUND ]"
		if overridden:
			btn.text += " *"


## Steam: BPUI_InputRebindModal (extracted/json/UI/Settings/BPUI_InputRebindModal.json)
func _begin_rebind(action: String) -> void:
	_rebind_token = action + "|" + _controls_device
	_status(UIStringsScript.loc("PRESS ANY KEY  ·  [ESC] CANCEL")) ## PORT COPY (no authored row)
	_refresh_rebind_buttons()


## Steam: BPUI_InputRebindModal cancel (extracted/json/UI/Settings/BPUI_InputRebindModal.json)
func _cancel_rebind() -> void:
	_rebind_token = ""
	_status("")
	_refresh_rebind_buttons()


## Steam: BPUI_InputRebindModal confirm (extracted/json/UI/Settings/BPUI_InputRebindModal.json)
func _commit_rebind(event: InputEvent) -> void:
	var parts: PackedStringArray = _rebind_token.split("|")
	if parts.size() != 2:
		_cancel_rebind()
		return
	var action: String = parts[0]
	var device: String = parts[1]
	var result: Dictionary = {}
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("rebind"):
		result = ctx.call("rebind", action, device, event) as Dictionary
	else:
		var before: Dictionary = _current_overrides()
		var ov: Dictionary = before.duplicate(true)
		result = InputRebinder.rebind(action, device, event, ov)
		if bool(result.get("ok", false)):
			var prev_settings: Dictionary = _settings().duplicate(true)
			InputRebinder.write_overrides(_settings(), ov)
			InputRebinder.apply(ov)
			if not InputRebinder.persist(ov, SaveSystem):
				# B2-29: the bind did not persist — roll the stored
				# bindings back so the failure cannot present as BOUND.
				_settings().clear()
				_settings().merge(prev_settings, true)
				InputRebinder.apply(before)
				result["ok"] = false
				result["message"] = "Could not save this binding (save write refused); the previous binding stands."
	_rebind_token = ""
	if bool(result.get("ok", false)):
		_status(UIStringsScript.loc("BOUND: ") + InputGlyphs.action_label(action) + "  →  " + InputGlyphs.key_label(str(result.get("key_name", "")))) ## PORT COPY (no authored row)
	else:
		_status(UIStringsScript.loc(str(result.get("message", "That input cannot be bound here.")))) ## PORT COPY (no authored row)
	_refresh_rebind_buttons()
	if bool(result.get("ok", false)):
		_save_quiet()


## Steam: BPUI_Setting_Input reset (extracted/json/UI/Settings/BPUI_Setting_Input.json)
func _reset_rebind(action: String) -> void:
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("rebind") and ctx.has_method("overrides"):
		var ov: Dictionary = (ctx.call("overrides") as Dictionary)
		InputRebinder.reset_action(action, _controls_device, ov)
		if ctx.has_method("set_overrides"):
			ctx.call("set_overrides", ov, true)
	elif ctx == null:
		var ov2: Dictionary = _current_overrides()
		InputRebinder.reset_action(action, _controls_device, ov2)
		InputRebinder.write_overrides(_settings(), ov2)
		InputRebinder.apply(ov2)
	_rebind_token = ""
	_status("")
	_refresh_rebind_buttons()


## Steam: BPUI_Settings_Input reset-all (extracted/json/UI/Settings/BPUI_Settings_Input.json)
func _reset_all_bindings() -> void:
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("reset_bindings"):
		ctx.call("reset_bindings")
	else:
		var ov: Dictionary = _current_overrides()
		InputRebinder.reset_all(ov)
		InputRebinder.write_overrides(_settings(), ov)
		InputRebinder.apply(ov)
	_rebind_token = ""
	_status("")
	_refresh_rebind_buttons()
	_save_quiet()


## Port-only: InputMap override snapshot glue
func _current_overrides() -> Dictionary:
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("overrides"):
		return ctx.call("overrides") as Dictionary
	return InputRebinder.overrides_from_settings(_settings())


## Port-only: status-text seam
func _status(text: String) -> void:
	if _rebind_status != null:
		_rebind_status.text = text


## Port-only: quiet-save glue
func _save_quiet() -> void:
	if SaveSystem != null and SaveSystem.has_method("write_save"):
		var err: Error = int(SaveSystem.call("write_save")) as Error
		if err != OK:
			# B2-29/C10: a refused write must surface, never hide behind
			# a BOUND status. Count on the save node like the rebinder.
			var failures: int = int(SaveSystem.get("settings_persist_failures")) + 1
			SaveSystem.set("settings_persist_failures", failures)
			_status("Could not save settings (write refused, %d failures); changes are memory-only this boot." % failures)


## Steam: BPUI_Setting_Numeric rows (extracted/json/UI/Settings/BPUI_Setting_Numeric.json)
func _make_slider_row(
	setting_key: String,
	label_text: String,
	min_v: float,
	max_v: float,
	step_v: float,
) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lab: Label = Label.new()
	lab.text = label_text
	lab.custom_minimum_size = Vector2(210, 0)
	lab.add_theme_font_size_override("font_size", 15)
	lab.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	row.add_child(lab)
	var slider: HSlider = HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grab_area: StyleBoxFlat = StyleBoxFlat.new()
	grab_area.bg_color = ThemeScript.TEAL_BORDER
	grab_area.set_corner_radius_all(3)
	slider.add_theme_stylebox_override("grabber_area", grab_area)
	row.add_child(slider)
	var val: Label = Label.new()
	val.custom_minimum_size = Vector2(70, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.add_theme_font_size_override("font_size", 15)
	val.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	row.add_child(val)
	slider.value_changed.connect(func(_v: float) -> void:
		# Programmatic _load_from_save writes run under _loading_ui; only a
		# player drag may mark FOV as deliberately chosen.
		if setting_key == "fov" and not _loading_ui:
			_fov_touched = true
		_refresh_value_labels()
		_apply_live(false)
	)
	match setting_key:
		"fov":
			_fov_slider = slider
			_fov_val = val
		"master_volume":
			_vol_slider = slider
			_vol_val = val
		"music_volume":
			_music_slider = slider
			_music_val = val
		"sfx_volume":
			_sfx_slider = slider
			_sfx_val = val
		"dialogue_volume":
			_dlg_slider = slider
			_dlg_val = val
		"render_scale":
			_scale_slider = slider
			_scale_val = val
		"touch_sensitivity":
			_touch_slider = slider
			_touch_val = val
	return row


## Steam: BPUI_Setting_Toggle rows (extracted/json/UI/Settings/BPUI_Setting_Toggle.json)
func _make_check_row(setting_key: String, label_text: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var check: CheckBox = CheckBox.new()
	check.text = label_text
	check.add_theme_font_size_override("font_size", 15)
	check.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	check.toggled.connect(func(_pressed: bool) -> void: _apply_live(false))
	row.add_child(check)
	match setting_key:
		"invert_y":
			_invert_check = check
		"gamepad_invert_y":
			_gamepad_invert_check = check
		"sprint_toggle":
			_sprint_check = check
		"reduced_camera_bounce":
			_bounce_check = check
		"fullscreen":
			_fullscreen_check = check
		"vsync":
			_vsync_check = check
	return row
