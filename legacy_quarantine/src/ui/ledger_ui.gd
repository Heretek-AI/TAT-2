class_name LedgerUI
extends Control
## Journal & Black Market Ledger modal for the Thieves' Den hub.
## Q | E switches tabs. JOURNAL shows the KF07 portrait/Level/XP header and the
## contract carousel from GameData.contracts (widget text bindings in the
## extracted/json/UI/Progression/BPUI_Ledger.json JSON dump only; no CXX BPUI
## dump is claimed). When GameData.contracts is empty the Journal fails closed
## to an explicit catalog-unavailable notice (# PORT COPY (no authored row):
## _journal_notice in _refresh_journal), never invented/fallback rows.
## BLACK MARKET is the KF08 layout: assets banner, selected-item preview card,
## and the four authored tables (TOOLS / GUILD PERKS / SPIDER COSMETICS / CHAMELEON
## COSMETICS) read from the emitted unlock catalog. Every price, gate and icon
## comes from unlocks.json through UnlockCatalog; there is no hard-coded row and
## no "unknown price" state. ESC / BACK closes.

signal closed()

const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const CatalogScript := preload("res://src/ui/unlock_catalog.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const ProgressionUIScript := preload("res://src/ui/progression_ui.gd")
const ToolPreviewScript := preload("res://src/ui/tool_preview.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const PORTRAIT_PATH: String = "res://assets/ue/Raw/Art/UI/Shell/CharacterSelect/T_portrait_%s.png"
const CHECK_ICON_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/T_CheckMark.png"
const LOCK_ICON_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/T_Icon_Locked.png"

## Sprint Wave-3 W3 (audit 02 P1, tickets 02-06/02-09): FALLBACK_CONTRACTS
## deleted (no such const in this file). The invented six-contract table
## (incl. Jaspering Hall / Kilcairn Rooftops lore) rendered fabricated heists
## whenever GameData.contracts was empty. Missing generated data now fails
## closed in both tabs: the Journal shows _journal_notice and the Black
## Market shows _market_notice (the _market_notice pattern in
## _refresh_market), never invented contracts. Both notices are PORT COPY
## (no authored row); neither is an authored empty-state row.

var _tab: int = 0
var _panel: Control = null
var _progression_btn: Button = null
var _catalog: RefCounted = null
var _journal_btn: Button
## Lane-A BACK button (device-aware keycap, KF012).
var _back_btn: Button = null
var _market_btn: Button
var _journal_page: VBoxContainer
var _market_page: VBoxContainer
var _portrait: TextureRect
var _level_badge: Label
var _level_lbl: Label
var _thief_lbl: Label
var _xp_bar: XpBar
var _xp_lbl: Label
var _contracts_box: HBoxContainer
var _journal_clues_box: VBoxContainer
var _assets_lbl: Label
var _preview_icon: TextureRect
var _preview_tool_host: Control
var _preview_tool_view: SubViewportContainer
var _tool_stage: Node3D = null
var _preview_state: Label
var _preview_title: Label
var _preview_desc: Label
var _preview_condition: Label
var _preview_status: Label
var _buy_btn: Button
var _market_notice: Label
var _journal_notice: Label
var _tables_row: HBoxContainer
var _right_tables_row: HBoxContainer
var _selected_id: String = ""
## KF015: authored "Buy {item} for £{price}?" confirm step (ST_ThievesDen
## Ledger.BlackMarket.ConfirmPurchase), shown before any Black Market charge.
var _buy_confirm_root: Control = null
var _buy_confirm_lbl: Label = null
var _buy_confirm_active: bool = false


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _ready() -> void:
	InputGlyphs.ensure_tab_actions()
	_catalog = CatalogScript.new()
	if not _catalog.is_available():
		push_warning("TAT-2 Ledger: unlock catalog unavailable (%s); Black Market fails closed" % ", ".join(_catalog.errors()))
	else:
		print("TAT-2 UI ledger: %d authored catalog rows, %d columns, %d icons" % [
			_catalog.entries().size(), _catalog.columns().size(),
			_catalog.entries().size()])
	assert(ThemeScript != null, "LedgerUI requires res://src/ui/art_nouveau_theme.gd")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# The ledger is added under a CanvasLayer (mission_controller), which is not
	# a Control: anchors alone leave the panel at (0,0) and uncentred. Size the
	# root to the viewport's logical rect so the CenterContainer centres the
	# KF08 panel at 1280x720 and at 1920x1080 (canvas_items stretch).
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_sync_logical_size)
	_build_ui()
	_watch_device()
	if AudioManager != null and AudioManager.has_method("wire_hover_sfx"):
		AudioManager.wire_hover_sfx(self)
	if not GameState.clue_facts_changed.is_connected(_on_clue_facts_changed):
		GameState.clue_facts_changed.connect(_on_clue_facts_changed)
	_refresh_journal()
	_refresh_market()
	_show_tab(0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# W9-P3-C3: pad focus enters the tab row and rings through the open page.
	FocusNavScript.install_and_focus(_panel)


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _buy_confirm_active:
		if (event.is_action_pressed("ui_cancel")
				or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE)):
			FocusNavScript.mark_escape_consumed()
			_hide_buy_confirm(true)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		FocusNavScript.mark_escape_consumed()
		_close_ui()
		get_viewport().set_input_as_handled()
		return
	# Review R21: pad BACK shows [B] (review R21 label); accept JOY_BUTTON_B explicitly —
	# ui_cancel carries Escape only in this project, so the displayed input would otherwise do
	# nothing.
	if (event is InputEventJoypadButton
			and (event as InputEventJoypadButton).pressed
			and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B):
		FocusNavScript.mark_escape_consumed()
		_close_ui()
		get_viewport().set_input_as_handled()
		return
	# Lane C3: pad/gamepad tab switching (LB/RB) shares the Q/E action pair.
	if event.is_action_pressed("tab_prev"):
		_show_tab(0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("tab_next"):
		_show_tab(1)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE:
				FocusNavScript.mark_escape_consumed()
				_close_ui()
				get_viewport().set_input_as_handled()


## Instance helper: show the ledger and take mouse control.
## Steam: BPUI_Ledger (extracted/json/UI/Progression/BPUI_Ledger.json); BPUI_BlackMarket
## (extracted/json/UI/Progression/BPUI_BlackMarket.json) — journal rows from contracts, market from
## UnlockCatalog
func open_ledger() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("ledger_open")
	_refresh_journal()
	_refresh_market()
	_show_tab(_tab)
	FocusNavScript.install_and_focus(_panel)


## Keeps the modal centred at the viewport's logical size under the
## canvas_items stretch (1280x720 design, 1920x1080 output).
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _sync_logical_size() -> void:
	if is_inside_tree():
		size = get_viewport_rect().size


## Shipped BACK keycap (KF012 ledger, KF019/KF021/KF030): [B] on pad, [ESC] on KBM. The pause action
## renders [MENU] on pad, so BACK must not use it.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
static func _back_key() -> String:
	return InputGlyphs.key_label("Gamepad_FaceButton_Right") if InputGlyphs.current_device() == InputGlyphs.DEVICE_PAD else InputGlyphs.text("ui_cancel")


## Steam: BPUI_Ledger (extracted/json/UI/Progression/BPUI_Ledger.json); BPUI_BlackMarket
## (extracted/json/UI/Progression/BPUI_BlackMarket.json) — chrome port-side
func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.008, 0.012, 0.025, 0.86)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	_panel = panel
	panel.custom_minimum_size = Vector2(1100, 660)
	panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_panel_style(2, 6, ThemeScript.TEAL_PANEL_BG, 20),
	)
	center.add_child(panel)
	ThemeScript.add_teal_filigree(panel)
	var serif: Font = ThemeScript.font_serif()
	var sans: Font = ThemeScript.font_sans()
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vb.add_child(header)
	_journal_btn = Button.new()
	# Lane C3: tab glyph follows the live device ([Q] KBM / [LB] pad).
	_journal_btn.name = "JournalTab"
	_journal_btn.custom_minimum_size = Vector2(200, 40)
	ThemeScript.style_teal_tab(_journal_btn, true)
	_journal_btn.pressed.connect(_show_tab.bind(0))
	header.add_child(_journal_btn)
	_market_btn = Button.new()
	_market_btn.name = "MarketTab"
	_market_btn.custom_minimum_size = Vector2(220, 40)
	ThemeScript.style_teal_tab(_market_btn, false)
	_market_btn.pressed.connect(_show_tab.bind(1))
	header.add_child(_market_btn)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	var back_btn: Button = Button.new()
	_back_btn = back_btn
	back_btn.text = "%s [%s]" % [
		UIStringsScript.st_upper("ST_Screens", "Screen.Back", "Back"),
		LedgerUI._back_key(),
	]
	back_btn.custom_minimum_size = Vector2(150, 40)
	ThemeScript.style_teal_button(back_btn, false, 20)
	back_btn.pressed.connect(_on_back_pressed)
	header.add_child(back_btn)
	vb.add_child(ThemeScript.teal_divider())
	_refresh_tab_hints()

	_journal_page = VBoxContainer.new()
	_journal_page.add_theme_constant_override("separation", 8)
	_journal_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_journal_page)

	# KF07: portrait card (with its level square) at the far left, the handle
	# under it, then "Level N" over the slanted XP bar and the "94/500" tally.
	var head_row: HBoxContainer = HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 18)
	_journal_page.add_child(head_row)
	var portrait_col: VBoxContainer = VBoxContainer.new()
	portrait_col.add_theme_constant_override("separation", 2)
	head_row.add_child(portrait_col)
	var portrait_stack: Control = Control.new()
	portrait_stack.custom_minimum_size = Vector2(88, 100)
	portrait_col.add_child(portrait_stack)
	var portrait_frame: PanelContainer = PanelContainer.new()
	portrait_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_frame.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_card_style(1, 3, ThemeScript.TEAL_GROUP_BG, 2),
	)
	portrait_stack.add_child(portrait_frame)
	_portrait = TextureRect.new()
	_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_stack.add_child(_portrait)
	_level_badge = Label.new()
	_level_badge.text = "1"
	_level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level_badge.add_theme_font_size_override("font_size", 13)
	_level_badge.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	var badge_bg: StyleBoxFlat = StyleBoxFlat.new()
	badge_bg.bg_color = Color(0.035, 0.078, 0.100, 0.96)
	badge_bg.border_color = ThemeScript.TEAL_BORDER
	badge_bg.set_border_width_all(1)
	_level_badge.add_theme_stylebox_override("normal", badge_bg)
	_level_badge.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_level_badge.custom_minimum_size = Vector2(20, 18)
	_level_badge.offset_left = -10.0
	_level_badge.offset_top = -20.0
	_level_badge.offset_right = 10.0
	_level_badge.offset_bottom = -2.0
	_level_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_stack.add_child(_level_badge)
	_thief_lbl = Label.new()
	_thief_lbl.text = GameState.player_display_name()
	_thief_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_thief_lbl.add_theme_font_size_override("font_size", 14)
	_thief_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	if sans != null:
		_thief_lbl.add_theme_font_override("font", sans)
	portrait_col.add_child(_thief_lbl)
	var xp_col: VBoxContainer = VBoxContainer.new()
	xp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_col.add_theme_constant_override("separation", 2)
	head_row.add_child(xp_col)
	_level_lbl = Label.new()
	_level_lbl.text = UIStringsScript.loc_template("Level {CurrentLevel}", { "CurrentLevel": 1 })
	_level_lbl.add_theme_font_size_override("font_size", 24)
	_level_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	if serif != null:
		_level_lbl.add_theme_font_override("font", serif)
	xp_col.add_child(_level_lbl)
	_xp_bar = XpBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 26)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_col.add_child(_xp_bar)
	_xp_lbl = Label.new()
	_xp_lbl.add_theme_font_size_override("font_size", 20)
	_xp_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	if serif != null:
		_xp_lbl.add_theme_font_override("font", serif)
	xp_col.add_child(_xp_lbl)
	# W9-P3-C1: the authored BPUI_Progression hub is reachable from the level
	# block. The row label is authored (ST_Screens.Screen.Label.Stats); the
	# screen itself shows level/XP, the current contract and the unlock ladder.
	_progression_btn = Button.new()
	_progression_btn.name = "ProgressionEntry"
	_progression_btn.flat = true
	_progression_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_progression_btn.text = UIStringsScript.st_upper("ST_Screens", "Screen.Label.Stats", "Stats")
	_progression_btn.add_theme_font_size_override("font_size", 14)
	_progression_btn.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
	_progression_btn.pressed.connect(_open_progression)
	xp_col.add_child(_progression_btn)

	# KF07: contracts read as a horizontal carousel (Contract #1 clipped left,
	# #2 Completed center, #3 Active right) with the status word floating ABOVE
	# each card and a top-center "Contract #N" tab.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_journal_page.add_child(scroll)
	_contracts_box = HBoxContainer.new()
	_contracts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contracts_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_contracts_box.add_theme_constant_override("separation", 16)
	scroll.add_child(_contracts_box)
	_journal_notice = Label.new()
	_journal_notice.visible = false
	_journal_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_journal_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_journal_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_notice.add_theme_font_size_override("font_size", 13)
	_journal_notice.add_theme_color_override("font_color", ThemeScript.PINK_HINT)
	_journal_page.add_child(_journal_notice)
	# Clue journal: GameState.clue_facts in authored order (display_priority
	# then learned order). The labels carry the exact journal_text.
	var clue_scroll: ScrollContainer = ScrollContainer.new()
	clue_scroll.custom_minimum_size = Vector2(0, 120)
	clue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clue_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_page.add_child(clue_scroll)
	_journal_clues_box = VBoxContainer.new()
	_journal_clues_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_clues_box.add_theme_constant_override("separation", 6)
	clue_scroll.add_child(_journal_clues_box)

	_market_page = VBoxContainer.new()
	_market_page.add_theme_constant_override("separation", 8)
	_market_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_market_page)

	# KF08#1: "YOUR TOTAL ASSETS: (£) 26,275" in a gold-bordered banner.
	var assets_card: PanelContainer = PanelContainer.new()
	assets_card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var assets_style: StyleBoxFlat = StyleBoxFlat.new()
	assets_style.bg_color = Color(0.10, 0.085, 0.055, 0.94)
	assets_style.border_color = ThemeScript.GOLD_DIM
	assets_style.set_border_width_all(2)
	assets_style.set_corner_radius_all(3)
	assets_style.set_content_margin_all(8)
	assets_style.content_margin_left = 40
	assets_style.content_margin_right = 40
	assets_card.add_theme_stylebox_override("panel", assets_style)
	_market_page.add_child(assets_card)
	_assets_lbl = Label.new()
	_assets_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_assets_lbl.add_theme_font_size_override("font_size", 19)
	_assets_lbl.add_theme_color_override("font_color", ThemeScript.GOLD)
	if serif != null:
		_assets_lbl.add_theme_font_override("font", serif)
	assets_card.add_child(_assets_lbl)

	_market_notice = Label.new()
	_market_notice.visible = false
	_market_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_market_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_market_notice.add_theme_font_size_override("font_size", 13)
	_market_notice.add_theme_color_override("font_color", ThemeScript.PINK_HINT)
	_market_page.add_child(_market_notice)

	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_market_page.add_child(split)

	# Left half: preview card above the TOOLS / GUILD PERKS tables.
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 8)
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(left_col)
	left_col.add_child(_build_preview_card())
	_tables_row = HBoxContainer.new()
	_tables_row.add_theme_constant_override("separation", 10)
	_tables_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tables_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_child(_tables_row)

	# Right half: the two cosmetic tables (KF08#4/#5), each scrollable.
	var right_row: HBoxContainer = HBoxContainer.new()
	right_row.add_theme_constant_override("separation", 10)
	right_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right_row)
	_right_tables_row = right_row


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _build_preview_card() -> PanelContainer:
	var serif: Font = ThemeScript.font_serif()
	var sans: Font = ThemeScript.font_sans()
	var preview: PanelContainer = PanelContainer.new()
	preview.custom_minimum_size = Vector2(0, 250)
	preview.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_card_style(1, 5, ThemeScript.TEAL_GROUP_BG, 10),
	)
	ThemeScript.add_teal_filigree(preview, 3.0, 14.0)
	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 2)
	preview.add_child(pv)
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	pv.add_child(top_row)
	_preview_state = Label.new()
	_preview_state.add_theme_font_size_override("font_size", 14)
	_preview_state.add_theme_color_override("font_color", ThemeScript.GREEN_PURCHASED)
	if sans != null:
		_preview_state.add_theme_font_override("font", sans)
	top_row.add_child(_preview_state)
	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(top_spacer)
	var art_host: Control = Control.new()
	art_host.name = "PreviewArtHost"
	art_host.custom_minimum_size = Vector2(0, 132)
	art_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	art_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(art_host)
	_preview_icon = TextureRect.new()
	_preview_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_host.add_child(_preview_icon)
	# KF08: a live 3D gear preview replaces the flat reward icon for tools. The
	# world/mesh code is ToolPreviewStage, shared with the Wardrobe tool card;
	# non-tools (perks, cosmetics) keep the authored icon.
	_preview_tool_view = SubViewportContainer.new()
	_preview_tool_view.name = "LedgerToolPreview"
	_preview_tool_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preview_tool_view.stretch = true
	_preview_tool_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview_tool_view.visible = false
	art_host.add_child(_preview_tool_view)
	var tool_sv: SubViewport = SubViewport.new()
	tool_sv.name = "LedgerToolViewport"
	tool_sv.own_world_3d = true
	tool_sv.size = Vector2i(360, 220)
	tool_sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_preview_tool_view.add_child(tool_sv)
	var stage: Node3D = ToolPreviewScript.new() as Node3D
	tool_sv.add_child(stage)
	stage.call("setup", tool_sv)
	stage.set("auto_rotate", true)
	_tool_stage = stage
	_preview_title = Label.new()
	_preview_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_title.add_theme_font_size_override("font_size", 19)
	_preview_title.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	if serif != null:
		_preview_title.add_theme_font_override("font", serif)
	pv.add_child(_preview_title)
	_preview_desc = Label.new()
	_preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_desc.max_lines_visible = 3
	_preview_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_preview_desc.add_theme_font_size_override("font_size", 12)
	_preview_desc.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	if sans != null:
		_preview_desc.add_theme_font_override("font", sans)
	pv.add_child(_preview_desc)
	var buy_row: HBoxContainer = HBoxContainer.new()
	buy_row.add_theme_constant_override("separation", 8)
	pv.add_child(buy_row)
	_preview_condition = Label.new()
	_preview_condition.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_condition.add_theme_font_size_override("font_size", 12)
	_preview_condition.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	if sans != null:
		_preview_condition.add_theme_font_override("font", sans)
	buy_row.add_child(_preview_condition)
	_preview_status = Label.new()
	_preview_status.add_theme_font_size_override("font_size", 15)
	_preview_status.add_theme_color_override("font_color", ThemeScript.GOLD)
	if sans != null:
		_preview_status.add_theme_font_override("font", sans)
	buy_row.add_child(_preview_status)
	_buy_btn = Button.new()
	# Authored Black Market purchase verb (ST_ThievesDen.Ledger.BlackMarket.Purchase
	# is "Purchase"); the port used to invent a short "BUY".
	_buy_btn.text = UIStringsScript.st_upper(
		"ST_ThievesDen",
		"Ledger.BlackMarket.Purchase",
		"Purchase",
	)
	_buy_btn.custom_minimum_size = Vector2(150, 32)
	ThemeScript.style_teal_button(_buy_btn, true, 24)
	_buy_btn.pressed.connect(_on_buy_button_pressed)
	buy_row.add_child(_buy_btn)
	return preview


## One KF08 table: centered caps header + (£) column mark, then rows. Rows are
## rebuilt from the catalog on every refresh so price/lock/check state is live.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _build_table(column: Dictionary) -> VBoxContainer:
	var sans: Font = ThemeScript.font_sans()
	var table: VBoxContainer = VBoxContainer.new()
	table.add_theme_constant_override("separation", 2)
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 4)
	table.add_child(hdr)
	var title_lbl: Label = Label.new()
	title_lbl.text = str(column.get("title", ""))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	if sans != null:
		title_lbl.add_theme_font_override("font", sans)
	hdr.add_child(title_lbl)
	var unit: Label = Label.new()
	unit.text = "(£)"
	unit.custom_minimum_size = Vector2(34, 0)
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	unit.add_theme_font_size_override("font_size", 12)
	unit.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	if sans != null:
		unit.add_theme_font_override("font", sans)
	hdr.add_child(unit)
	var rule: ColorRect = ColorRect.new()
	rule.color = Color(
		ThemeScript.TEAL_BORDER.r,
		ThemeScript.TEAL_BORDER.g,
		ThemeScript.TEAL_BORDER.b,
		0.55,
	)
	rule.custom_minimum_size = Vector2(0, 1)
	table.add_child(rule)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	table.add_child(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.name = "Rows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	return table


## Lane C3: tab glyphs follow the live device ([Q]/[E] KBM, [LB]/[RB] pad).
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _watch_device() -> void:
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and not ic.is_connected("device_changed", _on_input_device_changed)):
		ic.connect("device_changed", _on_input_device_changed)


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_input_device_changed(_device: String) -> void:
	_refresh_tab_hints()
	if _back_btn != null:
		_back_btn.text = "%s [%s]" % [
			UIStringsScript.st_upper("ST_Screens", "Screen.Back", "Back"),
			LedgerUI._back_key(),
		]


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _refresh_tab_hints() -> void:
	if _journal_btn != null:
		_journal_btn.text = "%s %s" % [
			InputGlyphs.bracket("tab_prev"),
			UIStringsScript.st_upper("ST_Screens", "Screen.Ledger.Journal", "Journal"),
		]
	if _market_btn != null:
		_market_btn.text = "%s %s" % [
			UIStringsScript.st_upper("ST_Screens", "Screen.Ledger.BlackMarket", "Black Market"),
			InputGlyphs.bracket("tab_next"),
		]


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _show_tab(idx: int) -> void:
	var changed: bool = clampi(idx, 0, 1) != _tab
	_tab = clampi(idx, 0, 1)
	# S06/S08: tab switch is the crisp radial tab tick, not the generic click.
	if changed and AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("tab")
	if _journal_page != null:
		_journal_page.visible = (_tab == 0)
	if _market_page != null:
		_market_page.visible = (_tab == 1)
	if _journal_btn != null:
		_journal_btn.disabled = (_tab == 0)
		ThemeScript.style_teal_tab(_journal_btn, _tab == 0)
	if _market_btn != null:
		_market_btn.disabled = (_tab == 1)
		ThemeScript.style_teal_tab(_market_btn, _tab == 1)
	# Rows on the visible page were just shown/hidden: re-ring them.
	FocusNavScript.install(_panel)


## Open the authored progression screen above the ledger; closing it restores
## the ledger focus (no focus trapped behind the closed panel).
## Steam: BPUI_Progression (extracted/json/UI/Progression/BPUI_Progression.json)
func _open_progression() -> void:
	FocusNavScript.remember()
	var ui: CanvasLayer = ProgressionUIScript.new() as CanvasLayer
	# The Ledger is a layer-20 CanvasLayer; a default layer-1 child would sit
	# behind its dim + opaque panel (audit-c1 F1). 25 puts the screen above it.
	ui.layer = 25
	add_child(ui)
	ui.call("open_progression")
	if ui.has_signal("closed"):
		ui.connect("closed", func() -> void:
			FocusNavScript.install(_panel)
			FocusNavScript.restore())


## Steam: GameData.contracts <- contracts.json <- DT_Contracts_1_to_16
## (extracted/json/Gameplay/Quests/DT_Contracts_1_to_16.json)
func _collect_contracts() -> Array:
	var out: Array = []
	var raw: Array = GameData.contracts
	if not raw.is_empty():
		for c: Variant in raw:
			if c is Dictionary:
				var cd: Dictionary = c as Dictionary
				var order: int = int(cd.get("order", 0))
				var disp: Dictionary = GameData.get_contract_display(order)
				# KF012: the shipped journal cards carry the authored journal
				# narrative (DT_Contracts_1_to_16 Intro/CompleteJournalEntry,
				# emitted by parse_quests.py into quests.json), not the short
				# Description. Completed contracts show the completion entry;
				# active ones the intro entry. Description stays as fallback.
				var journal_text: String = ""
				if GameData.has_method("get_quest_contract"):
					var qc: Dictionary = GameData.get_quest_contract(order) as Dictionary
					var key: String = "complete_journal_text" if _is_contract_complete(order) else "intro_journal_text"
					journal_text = str(qc.get(key, "")).strip_edges()
					if journal_text == "":
						journal_text = str(qc.get("intro_journal_text", "")).strip_edges()
				if journal_text == "":
					journal_text = str(disp.get("description", ""))
				out.append({
					"order": order,
					"title": str(disp.get("title", cd.get("id", "Contract %d" % order))),
					"description": journal_text,
					"location": str(disp.get("location", cd.get("map_id", ""))),
				})
	else:
		# W3 (02-09): no fallback contracts -- empty catalog is an unavailable
		# state, never fabricated lore. The caller (_refresh_journal) shows
		# _journal_notice; the market notice in _refresh_market is the Black
		# Market tab only and does not cover the Journal.
		pass
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _is_contract_complete(order: int) -> bool:
	var cc_raw: Variant = SaveSystem.data.get("completed_contracts", {})
	if cc_raw is Dictionary:
		return (cc_raw as Dictionary).has(str(order))
	return false


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _portrait_for_active_thief() -> Texture2D:
	var thief: String = str(GameState.thief_id).strip_edges().to_lower()
	if thief != "chameleon":
		thief = "spider"
	var path: String = PORTRAIT_PATH % thief
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = ResourceLoader.load(path)
	return res as Texture2D if res is Texture2D else null


## Steam: BPUI_Ledger journal (extracted/json/UI/Progression/BPUI_Ledger.json) over
## GameData.contracts
func _refresh_journal() -> void:
	var prog: Dictionary = SaveSystem.get_level_progress()
	var level: int = int(prog.get("level", 1))
	var in_level: int = int(prog.get("xp_in_level", 0))
	var needed: int = int(prog.get("xp_needed", 500))
	_level_lbl.text = UIStringsScript.loc_template(
		"Level {CurrentLevel}",
		{ "CurrentLevel": level },
	)
	if _level_badge != null:
		_level_badge.text = str(level)
	if _thief_lbl != null:
		_thief_lbl.text = GameState.player_display_name()
	if _portrait != null:
		var tex: Texture2D = _portrait_for_active_thief()
		_portrait.texture = tex
		_portrait.visible = tex != null
	_xp_bar.set_ratio(float(in_level) / float(maxi(1, needed)))
	_xp_lbl.text = "%d/%d" % [in_level, needed]
	for child: Node in _contracts_box.get_children():
		child.queue_free()
	var contracts: Array = _collect_contracts()
	if _journal_notice != null:
		_journal_notice.visible = contracts.is_empty()
		if contracts.is_empty():
			# PORT COPY (no authored row): no authored Journal empty-state row
			# exists in the BPUI_Ledger JSON dump; this diagnostic names the
			# port's own producer output (mirrors the _market_notice pattern).
			_journal_notice.text = UIStringsScript.loc("The contract catalog could not be read. No contracts are shown. Run python3 tools/parse_contracts.py and reload.")
	var italic: Font = ThemeScript.font_italic()
	var serif: Font = ThemeScript.font_serif()
	for c: Variant in contracts:
		var cd: Dictionary = c as Dictionary
		var order: int = int(cd.get("order", 0))
		var done: bool = _is_contract_complete(order)
		# KF07 cite: status floats above the card; card opens with a
		# top-center "Contract #N" tab, then the italic-serif title.
		var slot: VBoxContainer = VBoxContainer.new()
		slot.custom_minimum_size = Vector2(340, 0)
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.add_theme_constant_override("separation", 4)
		_contracts_box.add_child(slot)
		var status_above: Label = Label.new()
		status_above.text = UIStringsScript.st_text(
			"ST_Screens",
			"Screen.Ledger.Contract.Status.Complete",
			"Completed",
		) if done \
			else UIStringsScript.st_text(
				"ST_Screens",
				"Screen.Ledger.Contract.Status.InProgress",
				"Active",
			)
		status_above.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_above.add_theme_font_size_override("font_size", 14)
		status_above.add_theme_color_override(
			"font_color",
			ThemeScript.GREEN_COMPLETED if done else ThemeScript.TEAL_ACCENT,
		)
		if italic != null:
			status_above.add_theme_font_override("font", italic)
		slot.add_child(status_above)
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(340, 0)
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cstyle: StyleBoxFlat = ThemeScript.teal_card_style(1, 5, ThemeScript.TEAL_GROUP_BG, 12)
		if done:
			cstyle.border_color = ThemeScript.GREEN_CARD_BORDER
		card.add_theme_stylebox_override("panel", cstyle)
		ThemeScript.add_teal_filigree(card, 3.0, 12.0)
		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)
		var tab: Label = Label.new()
		tab.text = UIStringsScript.st_template(
			"ST_Screens",
			"Screen.Contract.Number",
			"Contract #{number}",
			{ "number": order },
		)
		tab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.add_theme_font_size_override("font_size", 15)
		tab.add_theme_color_override("font_color", ThemeScript.TEAL_ACCENT)
		cv.add_child(tab)
		var head: HBoxContainer = HBoxContainer.new()
		head.add_theme_constant_override("separation", 10)
		cv.add_child(head)
		var t: Label = Label.new()
		t.text = str(cd.get("title", UIStringsScript.st_text("ST_MapTool", "Legend.Contract", "Contract")))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", 18)
		t.add_theme_color_override(
			"font_color",
			ThemeScript.TEAL_TITLE if not done else ThemeScript.TEAL_TEXT,
		)
		var title_font: Font = italic if italic != null else serif
		if title_font != null:
			t.add_theme_font_override("font", title_font)
		head.add_child(t)
		var loc: String = str(cd.get("location", ""))
		var desc: String = str(cd.get("description", ""))
		if loc != "" or desc != "":
			var d: Label = Label.new()
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.text = desc
			d.add_theme_font_size_override("font_size", 14)
			d.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
			cv.add_child(d)
		slot.add_child(card)
	_refresh_journal_clues()


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_clue_facts_changed() -> void:
	if is_inside_tree():
		_refresh_journal_clues()


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _refresh_journal_clues() -> void:
	if _journal_clues_box == null:
		return
	for child: Node in _journal_clues_box.get_children():
		child.queue_free()
	var facts: Array[Dictionary] = []
	for entry: Dictionary in GameState.clue_facts:
		facts.append(entry.duplicate(true))
	facts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("display_priority", 0))
		var pb: int = int(b.get("display_priority", 0))
		if pa != pb:
			return pa < pb
		return int(a.get("learned_index", 0)) < int(b.get("learned_index", 0))
	)
	var sans: Font = ThemeScript.font_sans()
	for entry: Dictionary in facts:
		var text: String = str(entry.get("journal_text", ""))
		if text == "":
			continue
		var label: Label = Label.new()
		label.text = text
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
		if sans != null:
			label.add_theme_font_override("font", sans)
		_journal_clues_box.add_child(label)


## Market display item: a catalog row flattened for the table/preview helpers.
## `state` is a snapshot; the UI re-derives it live through the catalog.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _item_of(entry: Dictionary) -> Dictionary:
	return {
		"id": CatalogScript.save_id_of(entry),
		"save_id": CatalogScript.save_id_of(entry),
		"tag": str(entry.get("tag", "")),
		"name": CatalogScript.title_of(entry),
		"cat": CatalogScript.category_of(entry),
		"cost": CatalogScript.price_of(entry),
		"desc": CatalogScript.description_of(entry),
		"condition": CatalogScript.condition_text(entry),
		"state": _catalog.state_of(entry),
	}


## The four authored KF08 tables, each {key, title, items}. Kept as the single
## section accessor the suite and the UI share.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _sections() -> Array:
	var out: Array = []
	if _catalog == null:
		return out
	for column: Dictionary in _catalog.columns():
		var items: Array = []
		for entry: Dictionary in _catalog.entries_for_column(str(column.get("key", ""))):
			items.append(_item_of(entry))
		out.append({
			"key": str(column.get("key", "")),
			"title": str(column.get("title", "")),
			"thief": column.get("thief", null),
			"save_category": str(column.get("save_category", "")),
			"items": items,
		})
	return out


## Steam: DA_UnlockableContentEntries via UnlockCatalog
## (extracted/json/UI/Progression/DA_UnlockableContentEntries.json)
func _refresh_market() -> void:
	_assets_lbl.text = (UIStringsScript.st_upper("ST_Screens", "Screen.Label.TotalAssets", "Your Total Assets") + ": (£) %s") % GameState.format_thousands(SaveSystem.get_currency())
	var available: bool = _catalog != null and _catalog.is_available()
	_market_notice.visible = not available
	if not available:
		# PORT COPY (no authored row): the shipped build never shows a missing
		# catalog; this diagnostic names the port's own producer.
		_market_notice.text = UIStringsScript.loc("The Black Market catalog could not be read (%s). Nothing can be purchased. Run python3 tools/parse_unlocks.py and reload.") % (
			", ".join(_catalog.errors()) if _catalog != null else "no catalog")
	for child: Node in _tables_row.get_children():
		child.queue_free()
	if _right_tables_row != null:
		for child: Node in _right_tables_row.get_children():
			child.queue_free()
	if not available:
		_selected_id = ""
		_refresh_preview()
		return
	var columns: Array[Dictionary] = _catalog.columns()
	for column: Dictionary in columns:
		var key: String = str(column.get("key", ""))
		var host: HBoxContainer = _tables_row
		if key.begins_with("spider") or key.begins_with("chameleon"):
			host = _right_tables_row
		if host == null:
			continue
		var table: VBoxContainer = _build_table(column)
		table.name = "Table_" + key
		host.add_child(table)
		var rows: VBoxContainer = table.find_child("Rows", true, false) as VBoxContainer
		if rows == null:
			continue
		for entry: Dictionary in _catalog.entries_for_column(key):
			rows.add_child(_build_market_row(entry))
	# Keep a valid selection: the shipped frame opens on Zipwire (TOOLS[0]).
	if _selected_id == "" or not _catalog.has(_selected_id):
		var first: Array[Dictionary] = _catalog.entries_for_column("tools")
		_selected_id = CatalogScript.save_id_of(first[0]) if not first.is_empty() else ""
	_refresh_preview()


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _build_market_row(entry: Dictionary) -> Button:
	var state: String = _catalog.state_of(entry)
	var btn: Button = Button.new()
	btn.text = CatalogScript.title_of(entry)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.custom_minimum_size = Vector2(0, 26)
	btn.focus_mode = Control.FOCUS_ALL
	var italic: Font = ThemeScript.font_italic()
	if italic != null:
		btn.add_theme_font_override("font", italic)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	btn.add_theme_color_override("font_hover_color", ThemeScript.TEAL_ACCENT)
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = Color(0.02, 0.05, 0.06, 0.30)
	normal.border_color = Color(
		ThemeScript.TEAL_BORDER.r,
		ThemeScript.TEAL_BORDER.g,
		ThemeScript.TEAL_BORDER.b,
		0.35,
	)
	normal.border_width_bottom = 1
	normal.content_margin_left = 7
	normal.content_margin_right = 7
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.09, 0.21, 0.25, 0.80)
	hover.border_color = ThemeScript.TEAL_ACCENT
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.14, 0.34, 0.36, 0.85)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	var slot: HBoxContainer = HBoxContainer.new()
	slot.set_anchors_preset(Control.PRESET_FULL_RECT)
	slot.alignment = BoxContainer.ALIGNMENT_END
	slot.add_theme_constant_override("separation", 2)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(slot)
	var market_id: String = CatalogScript.save_id_of(entry)
	btn.pressed.connect(_on_item_pressed.bind(market_id))
	# M4 #79: the native Godot tooltip duplicated _preview_desc and ran off
	# the right edge / over lower rows at bottom rows (A1 02:20). The
	# preview card already shows the full description; no native tooltip.
	btn.tooltip_text = ""
	if state == CatalogScript.STATE_PURCHASED:
		slot.add_child(_state_icon(CHECK_ICON_PATH, ThemeScript.GREEN_PURCHASED))
	elif state == CatalogScript.STATE_LOCKED:
		slot.add_child(_state_icon(LOCK_ICON_PATH, ThemeScript.PINK_LOCKED))
	else:
		var price: Label = Label.new()
		price.text = _catalog.price_text(entry)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price.add_theme_font_size_override("font_size", 13)
		price.add_theme_color_override("font_color", ThemeScript.GOLD)
		if italic != null:
			price.add_theme_font_override("font", italic)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(price)
	return btn


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _state_icon(path: String, tint: Color) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			rect.texture = res as Texture2D
	rect.custom_minimum_size = Vector2(18, 18)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = tint
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Row label used by both this panel and the regression suite: no placeholder
## or unknown-price marker exists -- a row is purchased, locked or priced.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _item_button_text(item: Dictionary) -> String:
	var name_text: String = str(item.get("name", "?"))
	var entry: Dictionary = _entry_for_item(item)
	var locked_badge: String = UIStringsScript.st_upper("ST_ThievesDen", "CityMap.Locked", "LOCKED")
	var purchased_badge: String = "✓ " + UIStringsScript.st_upper(
		"ST_BlackMarket",
		"Availability.Purchased",
		"Purchased",
	)
	if entry.is_empty():
		return "%s  %s" % [name_text, locked_badge]
	var state: String = _catalog.state_of(entry)
	if state == CatalogScript.STATE_PURCHASED:
		return "%s  %s" % [name_text, purchased_badge]
	if state == CatalogScript.STATE_LOCKED:
		return "%s  %s" % [name_text, locked_badge]
	return "%s  (£ %s)" % [name_text, _catalog.price_text(entry)]


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _entry_for_item(item: Dictionary) -> Dictionary:
	if _catalog == null:
		return {}
	var save_id: String = str(item.get("save_id", item.get("id", ""))).strip_edges()
	if save_id != "" and _catalog.has(save_id):
		return _catalog.entry(save_id)
	var tag: String = str(item.get("tag", "")).strip_edges()
	if tag != "" and _catalog.has(tag):
		return _catalog.entry(tag)
	return {}


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _refresh_preview() -> void:
	if _catalog == null or not _catalog.is_available():
		_preview_title.text = UIStringsScript.loc("Black Market unavailable") ## PORT COPY (no authored row)
		_preview_desc.text = UIStringsScript.loc("The authored catalog is missing. Nothing can be purchased.") ## PORT COPY (no authored row)
		_preview_condition.text = ""
		_preview_status.text = ""
		_preview_state.text = ""
		_preview_icon.texture = null
		_set_tool_preview("")
		_buy_btn.visible = false
		return
	var entry: Dictionary = _catalog.entry(_selected_id)
	if entry.is_empty():
		_preview_title.text = UIStringsScript.loc("No item selected") ## PORT COPY (no authored row)
		_preview_desc.text = UIStringsScript.loc("Select an item from a table.") ## PORT COPY (no authored row)
		_preview_condition.text = ""
		_preview_status.text = ""
		_preview_state.text = ""
		_preview_icon.texture = null
		_set_tool_preview("")
		_buy_btn.visible = false
		return
	_preview_title.text = CatalogScript.title_of(entry)
	_preview_desc.text = CatalogScript.description_of(entry)
	_preview_icon.texture = CatalogScript.icon_texture(entry)
	# KF08: tools render their authored 3D gear mesh; everything else keeps the
	# authored reward icon (no substitute model is invented).
	var preview_sid: String = ""
	if CatalogScript.category_of(entry) == "tools":
		preview_sid = CatalogScript.save_id_of(entry)
	_set_tool_preview(preview_sid)
	var condition: String = CatalogScript.condition_text(entry)
	_preview_condition.text = condition
	var state: String = _catalog.state_of(entry)
	_buy_btn.visible = false
	_buy_btn.text = UIStringsScript.st_upper(
		"ST_ThievesDen",
		"Ledger.BlackMarket.Purchase",
		"Purchase",
	)
	_preview_status.text = ""
	var purchased_badge: String = "✓ " + UIStringsScript.st_upper(
		"ST_BlackMarket",
		"Availability.Purchased",
		"Purchased",
	)
	if state == CatalogScript.STATE_PURCHASED:
		_preview_state.text = purchased_badge
		_preview_state.add_theme_color_override("font_color", ThemeScript.GREEN_PURCHASED)
		_preview_status.text = purchased_badge
		_preview_status.add_theme_color_override("font_color", ThemeScript.GREEN_PURCHASED)
	elif state == CatalogScript.STATE_LOCKED:
		_preview_state.text = UIStringsScript.st_upper("ST_ThievesDen", "CityMap.Locked", "LOCKED")
		_preview_state.add_theme_color_override("font_color", ThemeScript.PINK_LOCKED)
		_preview_status.text = CatalogScript.lock_reason(entry)
		_preview_status.add_theme_color_override("font_color", ThemeScript.PINK_LOCKED)
	else:
		_preview_state.text = ""
		_preview_status.text = "£ %s" % _catalog.price_text(entry)
		_preview_status.add_theme_color_override("font_color", ThemeScript.GOLD)
		_buy_btn.visible = true
		_buy_btn.text = "%s — £ %s" % [
			UIStringsScript.st_upper("ST_ThievesDen", "Ledger.BlackMarket.Purchase", "Purchase"),
			_catalog.price_text(entry)]


## Toggles the live 3D gear preview. `save_id` empty or not a tool mesh falls
## back to the authored reward icon; the viewport is hidden (and cleared) so a
## non-tool row never shows a stale model.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _set_tool_preview(save_id: String) -> void:
	var shown: bool = false
	if save_id != "" and _tool_stage != null and _preview_tool_view != null:
		shown = bool(_tool_stage.call("show_save_id", save_id))
	if _preview_tool_view != null:
		_preview_tool_view.visible = shown
	if _preview_icon != null:
		_preview_icon.visible = not shown
	if not shown and _tool_stage != null:
		_tool_stage.call("clear")


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_item_pressed(save_id: String) -> void:
	_selected_id = save_id
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
	_refresh_preview()


## BUY button: open the KF015 authored confirm step before charging.
## The purchase itself stays in _on_buy_pressed (the suite-facing executor).
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_buy_button_pressed() -> void:
	if _catalog == null or not _catalog.is_available() or _selected_id == "":
		push_error("TAT-2 UI ledger BUY without an authored catalog row (res://src/ui/ledger_ui.gd); refusing silent continue.")
		assert(false, "BUY requires an authored catalog row")
		return
	var entry: Dictionary = _catalog.entry(_selected_id)
	if entry.is_empty() or not _catalog.conditions_met(entry):
		return
	if _catalog.state_of(entry) != CatalogScript.STATE_BUY:
		return
	show_buy_confirm()


## KF015: centred confirm modal quoting the authored purchase row
## ("Buy Mustache for £5,000?"). Confirm buys; cancel/ESC buys nothing.
## Steam: ST_ThievesDen Ledger.BlackMarket.ConfirmPurchase
## (extracted/json/StringTables/ST_ThievesDen.json) + catalog price — modal chrome port-side
func show_buy_confirm() -> bool:
	_ensure_buy_confirm_built()
	if _buy_confirm_root == null or _buy_confirm_lbl == null:
		return false
	var entry: Dictionary = _catalog.entry(_selected_id) if _catalog != null else {}
	if entry.is_empty():
		return false
	_buy_confirm_lbl.text = UIStringsScript.st_template(
		"ST_ThievesDen",
		"Ledger.BlackMarket.ConfirmPurchase",
		"Buy {item} for £{price}?",
		{
			"item": CatalogScript.title_of(entry),
			"price": _catalog.price_text(entry),
		},
	)
	_buy_confirm_active = true
	_buy_confirm_root.visible = true
	FocusNavScript.remember()
	FocusNavScript.install_and_focus(_buy_confirm_root)
	return true


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func is_buy_confirm_open() -> bool:
	return _buy_confirm_active


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func buy_confirm_text() -> String:
	return str(_buy_confirm_lbl.text) if _buy_confirm_lbl != null else ""


## Test/headless entry for the modal's confirm action.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func confirm_buy() -> void:
	if not _buy_confirm_active:
		return
	_hide_buy_confirm(false)
	_on_buy_pressed()


## Test/headless entry for the modal's cancel action.
## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func cancel_buy() -> void:
	if not _buy_confirm_active:
		return
	_hide_buy_confirm(true)


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _hide_buy_confirm(play_sfx: bool) -> void:
	if play_sfx and AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("back")
	_buy_confirm_active = false
	if _buy_confirm_root != null:
		FocusNavScript.release_if_inside(_buy_confirm_root)
		_buy_confirm_root.visible = false
		FocusNavScript.install(_panel)
		FocusNavScript.restore()


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _ensure_buy_confirm_built() -> void:
	if _buy_confirm_root != null:
		return
	var dim: Control = Control.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_buy_confirm_root = dim
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.02, 0.62)
	dim.add_child(bg)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_stylebox_override(
		"panel",
		ThemeScript.teal_panel_style(2, 6, ThemeScript.TEAL_PANEL_BG, 24),
	)
	center.add_child(panel)
	ThemeScript.add_teal_filigree(panel)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	_buy_confirm_lbl = Label.new()
	_buy_confirm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buy_confirm_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buy_confirm_lbl.add_theme_font_size_override("font_size", 20)
	_buy_confirm_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	var serif: Font = ThemeScript.font_serif()
	if serif != null:
		_buy_confirm_lbl.add_theme_font_override("font", serif)
	vb.add_child(_buy_confirm_lbl)
	vb.add_child(ThemeScript.teal_divider())
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	var go_btn: Button = Button.new()
	go_btn.text = InputGlyphs.prompt(
		"jump",
		UIStringsScript.st_upper("ST_ThievesDen", "Ledger.BlackMarket.Purchase", "Purchase"),
	)
	go_btn.custom_minimum_size = Vector2(220, 44)
	ThemeScript.style_teal_button(go_btn, true, 24)
	go_btn.pressed.connect(confirm_buy)
	row.add_child(go_btn)
	var cancel_btn: Button = Button.new()
	cancel_btn.text = InputGlyphs.prompt("pause", UIStringsScript.loc("CANCEL"))
	cancel_btn.custom_minimum_size = Vector2(160, 44)
	ThemeScript.style_teal_button(cancel_btn, false, 24)
	cancel_btn.pressed.connect(cancel_buy)
	row.add_child(cancel_btn)
	dim.visible = false
	if AudioManager != null and AudioManager.has_method("wire_hover_sfx"):
		AudioManager.wire_hover_sfx(self)


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_buy_pressed() -> void:
	if _catalog == null or not _catalog.is_available() or _selected_id == "":
		push_error("TAT-2 UI ledger BUY without an authored catalog row (res://src/ui/ledger_ui.gd); refusing silent continue.")
		assert(false, "BUY requires an authored catalog row")
		return
	var entry: Dictionary = _catalog.entry(_selected_id)
	# Defensive fail-closed gate: the button is hidden for locked/owned rows,
	# and a gate/price from the catalog is the only thing that can be charged.
	if entry.is_empty() or not _catalog.conditions_met(entry):
		_refresh_preview()
		return
	if _catalog.state_of(entry) != CatalogScript.STATE_BUY:
		_refresh_preview()
		return
	var category: String = CatalogScript.category_of(entry)
	var price: int = CatalogScript.price_of(entry)
	var ok: bool = SaveSystem.purchase_by_save_id(category, _selected_id, price)
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("purchase" if ok else "error")
	if ok:
		_refresh_market()
		_refresh_preview()
		return
	var funds: int = SaveSystem.get_currency()
	_preview_status.text = UIStringsScript.loc("Insufficient funds (have (£) %s, need £ %s)") % [ ## PORT COPY (no authored row)
		GameState.format_thousands(funds), GameState.format_thousands(price)]
	_preview_status.add_theme_color_override("font_color", ThemeScript.RED_INSUFFICIENT)


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _on_back_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.play_ui("back")
	_close_ui()


## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
func _close_ui() -> void:
	FocusNavScript.release_if_inside(_panel)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	visible = false
	queue_free()


## Slanted KF07 XP bar: teal fill inside a parchment-boat frame. Canvas-only so
## it costs nothing headless.
class XpBar extends Control:
	const SKEW: float = 9.0


	var ratio: float = 0.0


	var fill_color: Color = Color(0.30, 0.75, 0.72)


	var bg_color: Color = Color(0.045, 0.09, 0.11, 0.95)


	var border_color: Color = Color(0.72, 0.86, 0.86, 0.92)


	## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


	## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 1.0 or h <= 1.0:
			return
		var skew: float = minf(SKEW, w * 0.08)
		var outer: PackedVector2Array = PackedVector2Array([
			Vector2(skew, 0.0), Vector2(w, 0.0),
			Vector2(w - skew, h), Vector2(0.0, h),
		])
		draw_colored_polygon(outer, bg_color)
		var span: float = w - skew
		if ratio > 0.001:
			var top: float = skew + ratio * span
			var bottom: float = ratio * span
			draw_colored_polygon(PackedVector2Array([
				Vector2(skew, 0.0), Vector2(top, 0.0),
				Vector2(bottom, h), Vector2(0.0, h),
			]), fill_color)
		var closed: PackedVector2Array = outer.duplicate()
		closed.append(outer[0])
		draw_polyline(closed, border_color, 1.5, true)


	## Port-only: ledger glue (journal/market data anchored at open_ledger/builders)
	func set_ratio(value: float) -> void:
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(next, ratio):
			return
		ratio = next
		queue_redraw()
