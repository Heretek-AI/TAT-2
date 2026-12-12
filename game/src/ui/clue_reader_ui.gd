class_name ClueReaderUI
extends Control
## Parchment clue reader (Steam parity #336): Barnaby/Commissioner notes from
## clues.json on a `T_Paper01.png` sheet with a live continue glyph.
##
## Opens on `clue_item` Read; closes on SPACE/ENTER/ESC/pad A/B, stamping
## `_pause_consumed_frame` + `FocusNav` per suite 140 like every ESC overlay.

signal closed()

## D1 modal (Wave-2 Lane D): the reader never registered an InputContext modal, so movement/tools
## stayed live under the parchment. LETTER-shaped gate (move/look/tools/map), pushed on open, popped
## on close + exit.
const CLUE_READER_MODAL_ID: String = "clue_reader"
const CLUE_READER_DISABLED: Array[String] = ["move_forward", "move_backward", "move_left", "move_right", "jump", "crouch", "sprint", "lean_left", "lean_right", "interact", "secondary_interact", "tool_1", "tool_2", "tool_3", "tool_4", "primary_action", "secondary_action", "ping_menu", "ability", "thief_vision", "look_gamepad", "map_toggle"]
const PAPER_TEX_PATH: String = "res://assets/ue/Raw/Art/UI/InGameScreens/T_Paper01.png"
const PARCHMENT_CREAM: Color = Color(0.90, 0.85, 0.74, 0.98)
const INK_DARK: Color = Color(0.12, 0.10, 0.08, 0.96)
const INK_MUTED: Color = Color(0.32, 0.27, 0.22, 0.90)

var _built: bool = false
var _owner_hud: Node = null
var _prev_mouse: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _sheet: Control = null
var _title_lbl: Label = null
var _body_lbl: Label = null
var _continue_lbl: Label = null


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_ensure_built()


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _exit_tree() -> void:
	_pop_modal()


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _input(event: InputEvent) -> void:
	_handle_close_event(event)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _unhandled_input(event: InputEvent) -> void:
	# Route joypad close buttons directly: a headless drive of _unhandled_input
	# (no viewport dispatch) still needs the pad A/B close path, and the engine
	# would route the same event here in live play.
	if event is InputEventJoypadButton:
		var jv2: InputEventJoypadButton = event as InputEventJoypadButton
		if jv2.pressed and (jv2.button_index == JOY_BUTTON_A or jv2.button_index == JOY_BUTTON_B):
			_stamp_escape()
			close_reader()
			_mark_handled()
			return
	_handle_close_event(event)
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("jump"):
		_stamp_escape()
		close_reader()
		_mark_handled()


## Full reader body. Wave2 Lane E D9: a placed note's verbatim text wins
## over the fact journal; authored fact ids (clues.json journal_text) join
## as paragraphs only when no placed note text is supplied.
## Steam: generated clues.json journal_text <- ST_MatchQuest_Facts_*
## (extracted/json/StringTables/Clues/) via GameData.get_fact — BPUI_ReadableClue_Simple anchor
## UNUSED here
static func resolve_body(fact_ids: Array, fallback: String = "") -> String:
	var placed_text: String = fallback.strip_edges()
	if placed_text != "":
		return placed_text
	var parts: Array[String] = []
	for id_v: Variant in fact_ids:
		var rec: Dictionary = GameData.get_fact(str(id_v))
		var txt: String = str(rec.get("journal_text", "")).strip_edges()
		if txt != "":
			parts.append(txt)
	if parts.is_empty():
		return fallback.strip_edges()
	return "\n\n".join(parts)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func set_owner_hud(owner_hud: Node) -> void:
	_owner_hud = owner_hud


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func open_reader(owner_hud: Node, title: String, body: String) -> void:
	_ensure_built()
	_push_modal()
	_owner_hud = owner_hud
	_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _title_lbl != null:
		_title_lbl.text = title.strip_edges()
	if _body_lbl != null:
		_body_lbl.text = body.strip_edges()
	_refresh_continue_hint()
	visible = true
	FocusNav.install_and_focus(_sheet)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func close_reader() -> void:
	if not visible:
		return
	_pop_modal()
	FocusNav.release_if_inside(_sheet)
	visible = false
	Input.mouse_mode = _prev_mouse
	closed.emit()


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func is_open() -> bool:
	return visible


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func reader_text() -> String:
	var out: String = ""
	if _title_lbl != null:
		out += _title_lbl.text
	if _body_lbl != null:
		out += "\n" + _body_lbl.text
	return out


## Steam: ST_Screens Screen.Continue (extracted/json/StringTables/ST_Screens.json)
func continue_text() -> String:
	return _continue_lbl.text if _continue_lbl != null else ""


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _push_modal() -> void:
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("push_modal"):
		var disabled: Array = []
		disabled.assign(CLUE_READER_DISABLED)
		ctx.call("push_modal", CLUE_READER_MODAL_ID, disabled)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _pop_modal() -> void:
	var ctx: Node = _input_context()
	if ctx != null and ctx.has_method("pop_modal"):
		ctx.call("pop_modal", CLUE_READER_MODAL_ID)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _input_context() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return null
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("InputContext")


## Shared close path so direct `_input` calls in tests behave like the engine
## callback (a previous version only closed from `_input`, so a direct
## `_unhandled_input` drive in headless tests never fired).
## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _handle_close_event(event: InputEvent) -> void:
	if not visible:
		return
	var vp: Viewport = get_viewport()
	if vp != null and vp.is_input_handled():
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if (kev.pressed
				and not kev.echo
				and (kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER or kev.keycode == KEY_ESCAPE)):
			_stamp_escape()
			close_reader()
			_mark_handled()
			return
	if event is InputEventJoypadButton:
		var jv: InputEventJoypadButton = event as InputEventJoypadButton
		if jv.pressed and (jv.button_index == JOY_BUTTON_A or jv.button_index == JOY_BUTTON_B):
			_stamp_escape()
			close_reader()
			_mark_handled()
			return


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _stamp_escape() -> void:
	FocusNav.mark_escape_consumed()
	if _owner_hud != null and is_instance_valid(_owner_hud):
		_owner_hud.set("_pause_consumed_frame", Engine.get_process_frames())


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _mark_handled() -> void:
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.set_input_as_handled()


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _refresh_continue_hint() -> void:
	if _continue_lbl == null:
		return
	_continue_lbl.text = InputGlyphs.prompt(
		"jump",
		UIStrings.st_upper("ST_Screens", "Screen.Continue", "Continue"),
	)


## Port-only: parchment reader reconstruction (modal gate port-side;
## BPUI_ReadableClue_Simple/BPUI_NPCClueDialogue UNUSED)
func _ensure_built() -> void:
	if _built:
		return
	_built = true

	# #388 (KF077/KF085): skewed parchment over the live, un-dimmed world --
	# the backdrop is fully transparent (click-through) and the sheet is
	# rotated a few degrees like the authored held note.
	var dim: ColorRect = ColorRect.new()
	dim.name = "ClueReaderBackdrop"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.010, 0.014, 0.024, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_sheet = Control.new()
	_sheet.name = "ClueReaderSheet"
	_sheet.custom_minimum_size = Vector2(640, 480)
	_sheet.size = Vector2(640, 480)
	_sheet.pivot_offset = Vector2(320, 240)
	_sheet.rotation_degrees = -2.5
	center.add_child(_sheet)

	var paper_bg: PanelContainer = PanelContainer.new()
	paper_bg.name = "ClueReaderPaper"
	paper_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = PARCHMENT_CREAM
	pstyle.border_color = Color(0.38, 0.31, 0.22, 0.85)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(6)
	pstyle.set_content_margin_all(24)
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	pstyle.shadow_size = 16
	paper_bg.add_theme_stylebox_override("panel", pstyle)
	_sheet.add_child(paper_bg)

	if ResourceLoader.exists(PAPER_TEX_PATH):
		var paper_tex: Texture2D = ResourceLoader.load(PAPER_TEX_PATH) as Texture2D
		if paper_tex != null:
			var tr: TextureRect = TextureRect.new()
			tr.name = "ClueReaderPaperTex"
			tr.texture = paper_tex
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			paper_bg.add_child(tr)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 12)
	paper_bg.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.name = "ClueReaderTitle"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", INK_DARK)
	var map_font: Font = ArtNouveauTheme.font_map_hand()
	if map_font != null:
		_title_lbl.add_theme_font_override("font", map_font)
	# #388 (KF077/KF085): the authored note carries no header title; the node
	# and its text stay for reader_text() compatibility but never paint.
	_title_lbl.visible = false
	vb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.name = "ClueReaderBody"
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.add_theme_font_size_override("font_size", 17)
	_body_lbl.add_theme_color_override("font_color", INK_DARK)
	var type_font: Font = ArtNouveauTheme.font_typewriter()
	if type_font != null:
		_body_lbl.add_theme_font_override("font", type_font)
	vb.add_child(_body_lbl)

	# #388 (KF077/KF085): the continue prompt is a teal-bordered pill beneath
	# the paper, not inline text inside the parchment box.
	var pill := PanelContainer.new()
	pill.name = "ClueReaderContinuePill"
	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color(0.012, 0.05, 0.06, 0.92)
	pill_style.border_color = Color(0.30, 0.75, 0.72, 1.0)
	pill_style.set_border_width_all(2)
	pill_style.set_corner_radius_all(18)
	pill_style.content_margin_left = 18
	pill_style.content_margin_right = 18
	pill_style.content_margin_top = 6
	pill_style.content_margin_bottom = 6
	pill.add_theme_stylebox_override("panel", pill_style)
	pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	pill.offset_left = -120.0
	pill.offset_top = -14.0
	pill.offset_right = 120.0
	pill.offset_bottom = 34.0
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(pill)
	_continue_lbl = Label.new()
	_continue_lbl.name = "ClueReaderContinue"
	_continue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_lbl.add_theme_font_size_override("font_size", 16)
	_continue_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.88, 1.0))
	var sans_font: Font = ArtNouveauTheme.font_sans()
	if sans_font != null:
		_continue_lbl.add_theme_font_override("font", sans_font)
	_continue_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(_continue_lbl)
	_refresh_continue_hint()
