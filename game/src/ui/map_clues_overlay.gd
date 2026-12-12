class_name MapCluesOverlay
extends Control
## Parchment Tactical Map & Clues Overlay (Steam parity KF037-KF039, KF092).
##
## Standalone Control module hosted inside `hud._map_root` (or run standalone).
## Parchment sheet (`T_Paper01.png` / warm cream) over a blurred/darkened
## backdrop with floor tabs (FIRST FLOOR, SECOND FLOOR, ROOFTOP, BASEMENT),
## CLUES sub-page, AUTO badge, live mission clock, `???` unknown vault PoI
## markers, and the `ST_MapTool` legend.
##
## STILL_UNVERIFIED: AUTO floor-follow keys off the authored map-boundary label
## (`MapBoundaries` `label_source`: "First Floor" / "Second Floor" / "Rooftop" /
## "Basement") via `apply_auto_floor()`; manual tab selection clears AUTO.

signal closed()
signal tab_changed(tab_id: String)
signal auto_floor_toggled(enabled: bool)
signal waypoint_requested(world_pos: Vector3)

const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const PAPER_TEX_PATH: String = "res://assets/ue/Raw/Art/UI/InGameScreens/T_Paper01.png"
const PARCHMENT_CREAM: Color = Color(0.90, 0.85, 0.74, 0.98)
const INK_DARK: Color = Color(0.12, 0.10, 0.08, 0.96)
const INK_MUTED: Color = Color(0.32, 0.27, 0.22, 0.90)
const INK_ACCENT: Color = Color(0.14, 0.36, 0.42, 0.98)
const TAB_ACTIVE_BG: Color = Color(0.16, 0.24, 0.28, 0.92)
const TAB_IDLE_BG: Color = Color(0.76, 0.70, 0.58, 0.72)
const FLOOR_TABS: Array[String] = ["first_floor", "second_floor", "rooftop", "basement"]
const ALL_TABS: Array[String] = ["first_floor", "second_floor", "rooftop", "basement", "clues"]
const BLUR_SHADER: String = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float blur_px : hint_range(0.5, 8.0) = 3.5;
uniform vec4 tint : source_color = vec4(0.45, 0.47, 0.54, 1.0);
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_px;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb * 0.20;
	c += (texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb
		+ texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.10;
	c += (texture(screen_tex, SCREEN_UV + px).rgb
		+ texture(screen_tex, SCREEN_UV - px).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(px.x, -px.y)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(-px.x, px.y)).rgb) * 0.05;
	COLOR = vec4(c * tint.rgb, 1.0);
}
"""
const PAPER_LIFT_SHADER: String = """
shader_type canvas_item;
uniform float lift : hint_range(0.0, 0.5) = 0.24;
uniform vec4 paper_color : source_color = vec4(0.90, 0.85, 0.74, 1.0);
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(mix(t.rgb, paper_color.rgb, lift), t.a);
}
"""

var active_map_id: String = "guildhall"
var active_tab: String = "first_floor"
var auto_floor: bool = true
## Previous RT axis value for the flip edge (02-94c: shipped flip is RT).
var _rt_prev_axis: float = 0.0
var unknown_vault_markers: Array[Dictionary] = []
var _built: bool = false
var _owner_hud: Node = null
var _prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _sheet: Control = null
var _clock_lbl: Label = null
var _title_lbl: Label = null
var _floor_lbl: Label = null
var _auto_btn: Button = null
var _tab_buttons: Dictionary = {}
var _map_page: Control = null
var _clues_page: Control = null
var _canvas_holder: Control = null
var _fallback_canvas: ColorRect = null
var _hosted_canvas: Control = null
var _unknown_layer: UnknownVaultLayer = null
var _legend_box: VBoxContainer = null
var _legend_labels: Array[Label] = []
var _clues_header_lbl: Label = null
var _clues_timer_lbl: Label = null
var _prev_clue_btn: Button = null
var _next_clue_btn: Button = null
var _clues_scroll: ScrollContainer = null
var _clues_list: VBoxContainer = null
## Card rebuilt for the selected clue, so prev/next can scroll it into view.
var _clues_selected_card: Control = null
var _clue_index: int = 0
var _flip_btn: Button = null
var _close_hint_lbl: Label = null


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _process(_delta: float) -> void:
	if not visible:
		return
	if _clock_lbl != null:
		var clk: String = phase_countdown_text()
		_clock_lbl.text = clk if clk != "" else "--:--"


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _input(event: InputEvent) -> void:
	# CR457 #43: touch Map dispatches InputEventAction("map_toggle"), which
	# never matches the InputEventKey branch below -- close on it here.
	if event is InputEventAction and event.is_action_pressed("map_toggle"):
		if not visible:
			return
		_stamp_escape()
		close_overlay()
		_mark_handled()
		return
	if not visible:
		return
	var vp: Viewport = get_viewport()
	if vp != null and vp.is_input_handled():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if (kev.keycode == KEY_TAB
					or kev.keycode == KEY_ESCAPE
					or (InputMap.has_action("map_toggle") and event.is_action_pressed("map_toggle"))):
				_stamp_escape()
				close_overlay()
				_mark_handled()
				return
			if kev.keycode == KEY_Q or kev.keycode == KEY_E:
				flip_map_clues()
				_mark_handled()
				return
	# Shipped flip is RT (KF037 footer "FLIP BETWEEN MAP AND CLUES RT");
	# shoulders remain accepted alongside it. Axis events carry no pressed
	# flag, so edge on the rising crossing of the trigger threshold.
	if event is InputEventJoypadMotion:
		var jax: InputEventJoypadMotion = event as InputEventJoypadMotion
		if jax.axis == JOY_AXIS_TRIGGER_RIGHT:
			if jax.axis_value > 0.5 and _rt_prev_axis <= 0.5:
				flip_map_clues()
				_mark_handled()
			_rt_prev_axis = jax.axis_value
		return
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed:
			if jv.button_index == JOY_BUTTON_B:
				_stamp_escape()
				close_overlay()
				_mark_handled()
				return
			if (jv.button_index == JOY_BUTTON_LEFT_SHOULDER
					or jv.button_index == JOY_BUTTON_RIGHT_SHOULDER):
				flip_map_clues()
				_mark_handled()
				return
			if jv.button_index == JOY_BUTTON_DPAD_UP:
				if active_tab == "clues":
					select_prev_clue()
				else:
					cycle_floor_tab(-1)
				_mark_handled()
				return
			if jv.button_index == JOY_BUTTON_DPAD_DOWN:
				if active_tab == "clues":
					select_next_clue()
				else:
					cycle_floor_tab(1)
				_mark_handled()
				return
			if jv.button_index == JOY_BUTTON_DPAD_LEFT:
				cycle_floor_tab(-1)
				_mark_handled()
				return
			if jv.button_index == JOY_BUTTON_DPAD_RIGHT:
				cycle_floor_tab(1)
				_mark_handled()
				return


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_stamp_escape()
		close_overlay()
		_mark_handled()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func set_owner_hud(owner_hud: Node) -> void:
	_owner_hud = owner_hud


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func open_overlay(owner_hud: Node = null) -> void:
	_ensure_built()
	if owner_hud != null:
		_owner_hud = owner_hud
	_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	refresh()
	FocusNavScript.install_and_focus(_sheet)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func close_overlay() -> void:
	if not visible:
		return
	FocusNavScript.release_if_inside(_sheet)
	visible = false
	Input.mouse_mode = _prev_mouse
	closed.emit()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func is_open() -> bool:
	return visible


## Reparent a live map canvas (hud TacticalMapDraw) into the parchment holder.
## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func host_map_canvas(canvas: Control) -> void:
	_ensure_built()
	if canvas == null:
		return
	if _hosted_canvas != null and is_instance_valid(_hosted_canvas) and _hosted_canvas != canvas:
		_hosted_canvas.visible = true
	_hosted_canvas = canvas
	if canvas.get_parent() != _canvas_holder:
		if canvas.get_parent() != null:
			canvas.get_parent().remove_child(canvas)
		_canvas_holder.add_child(canvas)
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.visible = true
	if _fallback_canvas != null:
		_fallback_canvas.visible = false
	# INF-H08: the ??? marker layer maps world -> screen with the same centre and
	# span as the hosted TacticalMapDraw; sync the extent before stacking it.
	_sync_unknown_layer_extent()
	if _unknown_layer != null:
		_canvas_holder.move_child(_unknown_layer, _canvas_holder.get_child_count() - 1)


## Port-only: auto-floor keys off MapBoundaries labels STILL_UNVERIFIED vs BPUI_MapToolDisplay
## (extracted/json/UI/MapTool/BPUI_MapToolDisplay.json)
func set_auto_floor(enabled: bool) -> void:
	auto_floor = enabled
	_refresh_auto_badge()
	auto_floor_toggled.emit(auto_floor)


## AUTO floor-follow from the authored map-boundary label. State is keyed
## on the RAW producer label_source ("First Floor" / "Second Floor" /
## "Rooftop" / "Basement" locres source strings, plus Old Manor
## Ground/2nd/3rd/Tower ids), NEVER on a localized string: comparing
## against UIStrings.loc(...) only matched in English, which silently
## disabled AUTO in every other locale (audit 02 row 23). Localize only
## at paint time (MapBoundaries.label_for). No-op unless AUTO is on.
## Port-only: auto-floor apply glue (see set_auto_floor)
func apply_auto_floor(label_source: String) -> void:
	if not auto_floor:
		return
	var clean: String = label_source.strip_edges().to_lower()
	if clean == "":
		return
	var tab_id: String = ""
	if clean.find("basement") >= 0:
		tab_id = "basement"
	elif clean.find("roof") >= 0:
		tab_id = "rooftop"
	elif clean.find("second") >= 0 or clean.find("2nd") >= 0 \
			or clean.find("third") >= 0 or clean.find("3rd") >= 0 \
			or clean.find("tower") >= 0:
		tab_id = "second_floor"
	elif clean.find("first") >= 0 or clean.find("1st") >= 0 or clean.find("ground") >= 0:
		tab_id = "first_floor"
	if tab_id != "" and tab_id != active_tab:
		active_tab = tab_id
		_apply_tab_state()
		tab_changed.emit(active_tab)


## Port-only: markers port-side; anchors UNUSED here are DA_MapActorSprites/DA_TransientMapActors
## (extracted/json/Gameplay/WorldMap/) (T09-08 PORT-MISSING)
func set_unknown_vault_markers(markers: Array) -> void:
	unknown_vault_markers.clear()
	for mv: Variant in markers:
		if mv is Dictionary:
			unknown_vault_markers.append((mv as Dictionary).duplicate(true))
	_sync_unknown_layer()


## Port-only: see set_unknown_vault_markers
func add_unknown_vault_marker(
	world_pos: Vector3,
	floor_id: String = "basement",
	discovered: bool = false,
) -> void:
	unknown_vault_markers.append({ "pos": world_pos, "floor": floor_id, "discovered": discovered, "label": "???" })
	_sync_unknown_layer()


## Port-only: see set_unknown_vault_markers
func set_marker_discovered(world_pos: Vector3, discovered: bool = true) -> void:
	for i: int in range(unknown_vault_markers.size()):
		var md: Dictionary = unknown_vault_markers[i]
		if (md.get("pos", Vector3.ZERO) as Vector3).distance_to(world_pos) < 2.0:
			unknown_vault_markers[i]["discovered"] = discovered
	_sync_unknown_layer()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func select_tab(tab_id: String) -> void:
	_ensure_built()
	var clean: String = tab_id.strip_edges().to_lower()
	if not ALL_TABS.has(clean):
		return
	active_tab = clean
	if auto_floor:
		auto_floor = false
		_refresh_auto_badge()
		auto_floor_toggled.emit(auto_floor)
	_apply_tab_state()
	tab_changed.emit(active_tab)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func flip_map_clues() -> void:
	if active_tab == "clues":
		select_tab("first_floor")
	else:
		select_tab("clues")


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func cycle_floor_tab(step: int) -> void:
	var idx: int = FLOOR_TABS.find(active_tab)
	if idx < 0:
		idx = 0
	else:
		idx = posmod(idx + step, FLOOR_TABS.size())
	select_tab(FLOOR_TABS[idx])


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func select_prev_clue() -> void:
	var facts: Array = _clue_facts()
	if facts.is_empty():
		return
	_clue_index = posmod(_clue_index - 1, facts.size())
	_rebuild_clues_list()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func select_next_clue() -> void:
	var facts: Array = _clue_facts()
	if facts.is_empty():
		return
	_clue_index = posmod(_clue_index + 1, facts.size())
	_rebuild_clues_list()


## Live mission clock, mirroring hud.phase_countdown_text().
## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func phase_countdown_text() -> String:
	var limit: float = GameState.phase_time_limit()
	if limit <= 0.0:
		return ""
	var remain: float = maxf(0.0, GameState.phase_time_remaining())
	return "%02d:%02d" % [int(remain) / 60, int(remain) % 60]


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func refresh() -> void:
	_ensure_built()
	var mid: String = str(GameState.get("active_map_id")).strip_edges()
	if mid != "":
		active_map_id = mid
	if auto_floor:
		_follow_owner_floor()
	if _clock_lbl != null:
		var clk: String = phase_countdown_text()
		_clock_lbl.text = clk if clk != "" else "--:--"
	if _title_lbl != null:
		_title_lbl.text = _map_display_title()
	_refresh_auto_badge()
	_apply_tab_state()
	_rebuild_clues_list()


## Pull the live boundary label from the owner HUD's TacticalMapDraw so AUTO
## follows the player's floor without inventing height bands.
## Port-only: owner-floor follow glue
func _follow_owner_floor() -> void:
	if _owner_hud == null or not is_instance_valid(_owner_hud):
		return
	var draw: Variant = _owner_hud.get("_map_draw")
	if not (draw is Control):
		return
	var boundary: Variant = (draw as Control).get("active_boundary")
	if boundary is Dictionary:
		apply_auto_floor(str((boundary as Dictionary).get("label_source", "")))


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func get_tab_button(tab_id: String) -> Button:
	return _tab_buttons.get(tab_id, null) as Button


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func get_clues_text() -> String:
	var parts: Array[String] = []
	if _clues_list != null:
		for c: Node in _clues_list.get_children():
			if c is Label:
				parts.append((c as Label).text)
			elif c is PanelContainer:
				for sub: Node in c.find_children("*", "Label", true, false):
					parts.append((sub as Label).text)
	return "\n".join(parts)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func get_legend_items() -> Array[String]:
	var out: Array[String] = []
	for lbl: Label in _legend_labels:
		if is_instance_valid(lbl):
			out.append(lbl.text)
	return out


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func debug_controls() -> Array[Control]:
	return FocusNavScript.focusable_controls(_sheet)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _stamp_escape() -> void:
	FocusNavScript.mark_escape_consumed()
	if _owner_hud != null and is_instance_valid(_owner_hud):
		_owner_hud.set("_pause_consumed_frame", Engine.get_process_frames())


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _mark_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


## Steam: ST_MapTool labels (extracted/json/StringTables/ST_MapTool.json); T_Paper01 sheet
## (extracted/json/Art/UI/InGameScreens/T_Paper01.json) — parchment chrome port-side
func _ensure_built() -> void:
	if _built:
		return
	_built = true

	var blur: ColorRect = ColorRect.new()
	blur.name = "MapBlurBackdrop"
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.color = Color.WHITE
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bmat: ShaderMaterial = ShaderMaterial.new()
	var bsh: Shader = Shader.new()
	bsh.code = BLUR_SHADER
	bmat.shader = bsh
	blur.material = bmat
	add_child(blur)

	var dim: ColorRect = ColorRect.new()
	dim.name = "MapDarkBackdrop"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.010, 0.014, 0.024, 0.72)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_sheet = Control.new()
	_sheet.name = "ParchmentSheet"
	_sheet.custom_minimum_size = Vector2(960, 600)
	_sheet.size = Vector2(960, 600)
	center.add_child(_sheet)

	var paper_bg: PanelContainer = PanelContainer.new()
	paper_bg.name = "ParchmentBackground"
	paper_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = PARCHMENT_CREAM
	pstyle.border_color = Color(0.38, 0.31, 0.22, 0.85)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(6)
	pstyle.set_content_margin_all(20)
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	pstyle.shadow_size = 16
	paper_bg.add_theme_stylebox_override("panel", pstyle)
	_sheet.add_child(paper_bg)

	if ResourceLoader.exists(PAPER_TEX_PATH):
		var paper_tex: Texture2D = ResourceLoader.load(PAPER_TEX_PATH) as Texture2D
		if paper_tex != null:
			var tr: TextureRect = TextureRect.new()
			tr.name = "ParchmentPaperTex"
			tr.texture = paper_tex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var pmat: ShaderMaterial = ShaderMaterial.new()
			var psh: Shader = Shader.new()
			psh.code = PAPER_LIFT_SHADER
			pmat.shader = psh
			tr.material = pmat
			paper_bg.add_child(tr)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 10)
	paper_bg.add_child(vb)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.name = "MapTopHeader"
	top_bar.add_theme_constant_override("separation", 12)
	vb.add_child(top_bar)

	_clock_lbl = Label.new()
	_clock_lbl.name = "MissionClockLabel"
	_clock_lbl.custom_minimum_size = Vector2(96, 28)
	_clock_lbl.text = "--:--"
	_clock_lbl.add_theme_font_size_override("font_size", 20)
	_clock_lbl.add_theme_color_override("font_color", INK_DARK)
	_apply_font(_clock_lbl, ThemeScript.font_map_hand())
	top_bar.add_child(_clock_lbl)

	var title_box: VBoxContainer = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	top_bar.add_child(title_box)

	_title_lbl = Label.new()
	_title_lbl.name = "MapTitleLabel"
	_title_lbl.text = _map_display_title()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", INK_DARK)
	_apply_font(_title_lbl, ThemeScript.font_map_hand())
	title_box.add_child(_title_lbl)

	_floor_lbl = Label.new()
	_floor_lbl.name = "MapFloorSubtitle"
	_floor_lbl.text = _tab_label("first_floor")
	_floor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_floor_lbl.add_theme_font_size_override("font_size", 16)
	_floor_lbl.add_theme_color_override("font_color", INK_MUTED)
	_apply_font(_floor_lbl, ThemeScript.font_map_hand())
	title_box.add_child(_floor_lbl)

	_auto_btn = Button.new()
	_auto_btn.name = "AutoFloorBadge"
	_auto_btn.text = UIStrings.st_upper("ST_MapTool", "AutoMap", "Auto")
	_auto_btn.custom_minimum_size = Vector2(88, 32)
	_auto_btn.focus_mode = Control.FOCUS_ALL
	_auto_btn.pressed.connect(func() -> void: set_auto_floor(not auto_floor))
	top_bar.add_child(_auto_btn)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.name = "MapTabBar"
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 8)
	vb.add_child(tab_row)
	for tid: String in ALL_TABS:
		var btn: Button = Button.new()
		btn.name = "Tab_" + tid
		btn.text = _tab_label(tid)
		btn.custom_minimum_size = Vector2(138, 34)
		btn.focus_mode = Control.FOCUS_ALL
		btn.pressed.connect(select_tab.bind(tid))
		tab_row.add_child(btn)
		_tab_buttons[tid] = btn

	var content_wrap: Control = Control.new()
	content_wrap.name = "MapContentWrap"
	content_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(content_wrap)

	_map_page = HBoxContainer.new()
	_map_page.name = "MapFloorPage"
	_map_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_map_page as HBoxContainer).add_theme_constant_override("separation", 16)
	content_wrap.add_child(_map_page)

	_canvas_holder = Control.new()
	_canvas_holder.name = "MapCanvasHolder"
	_canvas_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas_holder.custom_minimum_size = Vector2(640, 380)
	_map_page.add_child(_canvas_holder)

	_fallback_canvas = ColorRect.new()
	_fallback_canvas.name = "ParchmentMapCanvas"
	_fallback_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fallback_canvas.color = Color(0.84, 0.78, 0.65, 0.55)
	_fallback_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_fallback_canvas.gui_input.connect(_on_fallback_canvas_input)
	_canvas_holder.add_child(_fallback_canvas)

	_unknown_layer = UnknownVaultLayer.new()
	_unknown_layer.name = "UnknownVaultLayer"
	_unknown_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_unknown_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas_holder.add_child(_unknown_layer)

	_legend_box = VBoxContainer.new()
	_legend_box.name = "MapLegendBox"
	_legend_box.custom_minimum_size = Vector2(210, 0)
	_legend_box.add_theme_constant_override("separation", 6)
	_map_page.add_child(_legend_box)
	_build_legend()

	_clues_page = VBoxContainer.new()
	_clues_page.name = "CluesSubPage"
	_clues_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_clues_page as VBoxContainer).add_theme_constant_override("separation", 10)
	_clues_page.visible = false
	content_wrap.add_child(_clues_page)

	var clues_top: HBoxContainer = HBoxContainer.new()
	clues_top.add_theme_constant_override("separation", 10)
	_clues_page.add_child(clues_top)

	_clues_header_lbl = Label.new()
	_clues_header_lbl.name = "CluesPageHeader"
	_clues_header_lbl.text = UIStrings.st_upper("ST_MapTool", "CluePage.Clues", "Clues")
	_clues_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clues_header_lbl.add_theme_font_size_override("font_size", 22)
	_clues_header_lbl.add_theme_color_override("font_color", INK_DARK)
	_apply_font(_clues_header_lbl, ThemeScript.font_map_hand())
	clues_top.add_child(_clues_header_lbl)

	_prev_clue_btn = Button.new()
	_prev_clue_btn.name = "PrevClueButton"
	_prev_clue_btn.text = UIStrings.st_upper("ST_MapTool", "Input.PrevClue", "Scroll Clues Up")
	_prev_clue_btn.focus_mode = Control.FOCUS_ALL
	_prev_clue_btn.pressed.connect(select_prev_clue)
	_style_parchment_btn(_prev_clue_btn, false)
	clues_top.add_child(_prev_clue_btn)

	_next_clue_btn = Button.new()
	_next_clue_btn.name = "NextClueButton"
	_next_clue_btn.text = UIStrings.st_upper("ST_MapTool", "Input.NextClue", "Scroll Clues Down")
	_next_clue_btn.focus_mode = Control.FOCUS_ALL
	_next_clue_btn.pressed.connect(select_next_clue)
	_style_parchment_btn(_next_clue_btn, false)
	clues_top.add_child(_next_clue_btn)

	_clues_timer_lbl = Label.new()
	_clues_timer_lbl.name = "CluesTimerInfo"
	_clues_timer_lbl.text = UIStrings.st_text(
		"ST_MapTool",
		"CluePage.TimerInfo",
		"Completing the mission objective summons a magic door and starts the exit countdown.",
	)
	_clues_timer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_clues_timer_lbl.add_theme_font_size_override("font_size", 14)
	_clues_timer_lbl.add_theme_color_override("font_color", INK_MUTED)
	_apply_font(_clues_timer_lbl, ThemeScript.font_typewriter())
	_clues_page.add_child(_clues_timer_lbl)

	_clues_scroll = ScrollContainer.new()
	_clues_scroll.name = "CluesScroll"
	_clues_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clues_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_clues_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_clues_page.add_child(_clues_scroll)

	_clues_list = VBoxContainer.new()
	_clues_list.name = "CluesList"
	_clues_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clues_list.add_theme_constant_override("separation", 8)
	# The selected card only has a position after the container sorts; scroll
	# from that signal so prev/next lands on a laid-out card (INF-H08).
	_clues_list.sort_children.connect(_apply_clue_scroll)
	_clues_scroll.add_child(_clues_list)

	var footer: HBoxContainer = HBoxContainer.new()
	footer.name = "MapFooter"
	footer.add_theme_constant_override("separation", 12)
	vb.add_child(footer)

	_close_hint_lbl = Label.new()
	_close_hint_lbl.name = "CloseMapHint"
	_close_hint_lbl.text = InputGlyphs.prompt(
		"map_toggle",
		UIStrings.st_upper("ST_Screens", "Screen.Back", "Back"),
	)
	_close_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_hint_lbl.add_theme_font_size_override("font_size", 14)
	_close_hint_lbl.add_theme_color_override("font_color", INK_DARK)
	_apply_font(_close_hint_lbl, ThemeScript.font_sans())
	footer.add_child(_close_hint_lbl)

	_flip_btn = Button.new()
	_flip_btn.name = "FlipMapCluesButton"
	_flip_btn.text = UIStrings.loc("Flip Between Map and Clues").to_upper()
	_flip_btn.focus_mode = Control.FOCUS_ALL
	_flip_btn.pressed.connect(flip_map_clues)
	_style_parchment_btn(_flip_btn, false)
	footer.add_child(_flip_btn)

	_refresh_auto_badge()
	_apply_tab_state()


## Steam: ST_MapTool legend rows (extracted/json/StringTables/ST_MapTool.json) — chrome port-side
func _build_legend() -> void:
	_legend_labels.clear()
	var rows: Array[Array] = [
		[
			Color(0.86, 0.66, 0.14),
			UIStrings.st_text("ST_MapTool", "Legend.MainTarget", "Main Target"),
		],
		[Color(0.24, 0.64, 0.72), UIStrings.st_text("ST_MapTool", "Legend.Contract", "Contract")],
		[
			Color(0.24, 0.42, 0.78),
			UIStrings.st_text("ST_MapTool", "Legend.EscapePoint", "Escape Point"),
		],
		[Color(0.26, 0.62, 0.36), UIStrings.st_text("ST_MapTool", "Legend.Clues", "Clues")],
		[
			Color(0.76, 0.44, 0.14),
			UIStrings.st_text("ST_MapTool", "Legend.LootStash", "Loot Stash"),
		],
		[
			Color(0.76, 0.18, 0.18),
			UIStrings.st_text("ST_MapTool", "Legend.HealthPickup", "Health Pickup"),
		],
		[
			Color(0.22, 0.46, 0.66),
			UIStrings.st_text("ST_MapTool", "Legend.AmmoCache", "Ammo Cache"),
		],
	]
	for r: Array in rows:
		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = r[0] as Color
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(dot)
		var lbl: Label = Label.new()
		lbl.text = str(r[1])
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", INK_DARK)
		_apply_font(lbl, ThemeScript.font_map_hand())
		hb.add_child(lbl)
		_legend_labels.append(lbl)
		_legend_box.add_child(hb)


## Steam: ST_Screens Screen.Back + ST_ThievesDen CityMap.OldManor (extracted/json/StringTables/)
func _map_display_title() -> String:
	if active_map_id == "old_manor":
		return UIStrings.st_upper("ST_ThievesDen", "CityMap.OldManor", "Elway Manor")
	if active_map_id == "guildhall":
		return UIStrings.st_upper("ST_MapTool", "Guildhall.MapName", "Constables' Guildhall")
	return UIStrings.loc("Thieves' Den").to_upper()


## Steam: ST_MapTool tab labels (extracted/json/StringTables/ST_MapTool.json)
func _tab_label(tab_id: String) -> String:
	match tab_id:
		"first_floor":
			return UIStrings.loc("First Floor").to_upper()
		"second_floor":
			return UIStrings.loc("Second Floor").to_upper()
		"rooftop":
			return UIStrings.loc("Rooftop").to_upper()
		"basement":
			return UIStrings.loc("Basement").to_upper()
		"clues":
			return UIStrings.st_upper("ST_MapTool", "CluePage.Clues", "Clues")
	return tab_id.to_upper()


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _refresh_auto_badge() -> void:
	if _auto_btn == null:
		return
	_style_parchment_btn(_auto_btn, auto_floor)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _apply_tab_state() -> void:
	var on_clues: bool = active_tab == "clues"
	if _map_page != null:
		_map_page.visible = not on_clues
	if _clues_page != null:
		_clues_page.visible = on_clues
	if _floor_lbl != null:
		_floor_lbl.text = _tab_label(active_tab)
	for tid_v: Variant in _tab_buttons.keys():
		var tid: String = str(tid_v)
		var btn: Button = _tab_buttons[tid_v] as Button
		_style_parchment_btn(btn, tid == active_tab)
	_sync_unknown_layer()
	if _close_hint_lbl != null:
		_close_hint_lbl.text = InputGlyphs.prompt(
			"map_toggle",
			UIStrings.st_upper("ST_Screens", "Screen.Back", "Back"),
		)
	if visible and _sheet != null:
		FocusNavScript.install(_sheet)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _sync_unknown_layer() -> void:
	if _unknown_layer == null:
		return
	_sync_unknown_layer_extent()
	_unknown_layer.markers = unknown_vault_markers
	_unknown_layer.active_floor = active_tab
	_unknown_layer.queue_redraw()


## INF-H08: derive the ??? marker frame from the live TacticalMapDraw extents so
## the markers reuse the same world->screen projection as every other map point.
## Called when the canvas is hosted and whenever the marker set changes.
## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _sync_unknown_layer_extent() -> void:
	if _unknown_layer == null:
		return
	var draw: Control = _hosted_canvas
	if draw == null or not is_instance_valid(draw):
		return
	# The map recomputes its authored bounds in _draw; force that before reading
	# the private extent so the marker layer cannot sample a stale/default box.
	if draw.has_method("_compute_bounds"):
		draw.call("_compute_bounds")
	var center_v: Variant = draw.get("_world_center")
	if center_v is Vector2:
		_unknown_layer.world_center = center_v as Vector2
	var span_v: Variant = draw.get("_world_span")
	if span_v != null:
		_unknown_layer.world_span = maxf(float(span_v), 1.0)


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _clue_facts() -> Array:
	var raw: Variant = GameState.get("clue_facts")
	return raw as Array if raw is Array else []


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _rebuild_clues_list() -> void:
	if _clues_list == null:
		return
	for c: Node in _clues_list.get_children():
		_clues_list.remove_child(c)
		c.queue_free()
	_clues_selected_card = null
	var facts: Array = _clue_facts()
	if facts.is_empty():
		return
	_clue_index = clampi(_clue_index, 0, facts.size() - 1)
	for i: int in range(facts.size()):
		var fv: Variant = facts[i]
		if not (fv is Dictionary):
			continue
		var fd: Dictionary = fv as Dictionary
		var body: String = str(fd.get("journal_text", "")).strip_edges()
		if body == "":
			continue
		var card: PanelContainer = PanelContainer.new()
		var st: StyleBoxFlat = StyleBoxFlat.new()
		st.bg_color = Color(
			0.84,
			0.78,
			0.65,
			0.85,
		) if i == _clue_index else Color(0.88, 0.82, 0.70, 0.50)
		st.border_color = INK_ACCENT if i == _clue_index else Color(0.45, 0.38, 0.28, 0.45)
		st.set_border_width_all(2 if i == _clue_index else 1)
		st.set_corner_radius_all(4)
		st.set_content_margin_all(10)
		card.add_theme_stylebox_override("panel", st)
		var lbl: Label = Label.new()
		lbl.text = body
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", INK_DARK)
		_apply_font(lbl, ThemeScript.font_typewriter())
		card.add_child(lbl)
		_clues_list.add_child(card)
		if i == _clue_index:
			_clues_selected_card = card
	# INF-H08: prev/next must bring the selected clue into view. Positions are
	# only final after the VBox sort; _apply_clue_scroll is also wired to
	# sort_children, and this immediate pass covers an already-sorted list.
	_apply_clue_scroll()


## Scroll the CLUES sub-page to the card that represents `_clue_index` (the
## authored prev/next selection). No-op until the list has been built.
## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _apply_clue_scroll() -> void:
	if (_clues_scroll == null
			or _clues_selected_card == null
			or not is_instance_valid(_clues_selected_card)):
		return
	if not _clues_selected_card.is_inside_tree():
		return
	_clues_scroll.ensure_control_visible(_clues_selected_card)
	_clues_scroll.scroll_vertical = int(maxf(0.0, _clues_selected_card.position.y))


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _on_fallback_canvas_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _fallback_canvas != null:
			var rel: Vector2 = (mb.position - _fallback_canvas.size * 0.5) / maxf(10.0, minf(_fallback_canvas.size.x, _fallback_canvas.size.y))
			# #387: match TacticalMapDraw's 64.0 world span (was 80.0, which
			# misaligned every fallback-canvas waypoint).
			waypoint_requested.emit(Vector3(rel.x * 64.0, 0.0, rel.y * 64.0))


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _style_parchment_btn(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = TAB_ACTIVE_BG if active else TAB_IDLE_BG
	st.border_color = INK_DARK if active else Color(0.36, 0.30, 0.22, 0.75)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("pressed", st)
	var hov: StyleBoxFlat = st.duplicate() as StyleBoxFlat
	hov.border_color = INK_ACCENT
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("focus", ThemeScript.focus_style(4, 4))
	btn.add_theme_color_override("font_color", PARCHMENT_CREAM if active else INK_DARK)
	btn.add_theme_color_override("font_hover_color", PARCHMENT_CREAM if active else INK_ACCENT)
	btn.add_theme_color_override("font_focus_color", ThemeScript.GOLD if active else INK_ACCENT)
	btn.add_theme_font_size_override("font_size", 13)
	_apply_font(btn, ThemeScript.font_map_hand())


## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
func _apply_font(ctl: Control, font: Font) -> void:
	if ctl != null and font != null:
		ctl.add_theme_font_override("font", font)


class UnknownVaultLayer extends Control:
	var markers: Array[Dictionary] = []


	var active_floor: String = "basement"


	var world_center: Vector2 = Vector2.ZERO


	## INF-H08: mirrors the hosted TacticalMapDraw extent (64.0 default) instead
	## of a hardcoded 120.0 that misaligned every ??? marker against the map.
	var world_span: float = 64.0


	## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
	## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		for mv: Variant in markers:
			if not (mv is Dictionary):
				continue
			var md: Dictionary = mv as Dictionary
			if bool(md.get("discovered", false)):
				continue
			var fl: String = str(md.get("floor", "basement")).to_lower()
			if fl != "" and fl != active_floor:
				continue
			var wpos: Vector3 = md.get("pos", Vector3.ZERO) as Vector3
			var pt: Vector2 = _world_to_screen(wpos)
			if not md.has("pos"):
				pt = Vector2(size.x * 0.44, size.y * 0.78)
			draw_circle(pt, 26.0, Color(0.84, 0.78, 0.65, 0.78))
			draw_arc(pt, 26.0, 0.0, TAU, 32, Color(0.14, 0.11, 0.08, 0.92), 2.4, true)
			draw_arc(pt, 22.0, 0.0, TAU, 28, Color(0.14, 0.11, 0.08, 0.55), 1.2, true)
			var txt: String = str(md.get("label", "???"))
			draw_string(
				font,
				pt + Vector2(-18.0, 6.0),
				txt,
				HORIZONTAL_ALIGNMENT_CENTER,
				36.0,
				18,
				Color(0.12, 0.09, 0.07, 0.96),
			)


	## Port-only: parchment map/clues reconstruction (hardcoded tabs/colours;
	## BPUI_MapToolDisplay/BP_CityMap anchors UNUSED) (T09-08 PORT-MISSING)
	func _world_to_screen(pos: Vector3) -> Vector2:
		var pad: float = 28.0
		var usable: float = maxf(10.0, minf(size.x, size.y) - pad * 2.0)
		var rel_x: float = (pos.x - world_center.x) / maxf(world_span, 1.0)
		var rel_z: float = (pos.z - world_center.y) / maxf(world_span, 1.0)
		return size * 0.5 + Vector2(rel_x, rel_z) * usable
