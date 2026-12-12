class_name ProgressionUI
extends CanvasLayer
## Authored progression / Journal panel (W9-P3-C1, cycle6 REAP-UI cuts).
##
## Shipped counterparts: `BPUI_Progression` (level + XP header, the KF07 card)
## and `BPUI_Progression_Contract` (the contract rows). Every label is read
## from `ST_Screens` / `ST_PostMatch`; the only screen title candidate in
## `ST_Screens` is `Screen.Ledger.Journal` ("Journal"), which is also what the
## KF07 Ledger uses, because the dump carries no "Progression" / "Character"
## title row.
##
## ## Port-only: EXPANSION-candidate — this standalone panel (dim/scroll/
## footer Back chrome) is NOT shipped `BPUI_Progression`, which is an
## activatable Ledger tab (`BPUI_Ledger`, `BP_OnHandleBackAction`
## tutorial-gated). Kept with this label per cycle6 coordinator call; not
## presented as the shipped screen.
##
## Data gaps this screen refuses to fake:
##   * VM surface is `UTATCharacterProgressionViewModel` (TAT.hpp:8809-8832):
##     `GetXP` :8821, `GetPossibleContracts` :8825, `GetMoney` :8826,
##     `GetLastActiveContract` :8829. There are no per-run stat getters, so
##     the old GameState-counter stat trio (StealthKOs/CluesFound/KeysFound)
##     was CUT in REAP-UI; `BPUI_Progression_Stat` StatTag values are
##     UNKNOWN in the extract (CDO StatTag=None) and must be RE'd before any
##     stat row returns. The TotalAssets money row (= `GetMoney`) stays.
##   * Contracts are keyed by authored FGameplayTag (`Contract.Main.N` in
##     port quest data; shipped `UTATSaveGame.GetContractState(FGameplayTag)`
##     TAT.hpp:12335), never a 1..16 order sweep. The port save record keys
##     completions by order string (save_system.gd `record_contract_complete`)
##     — that port save shape is labelled where read below.
##   * No unlocks section: `BPUI_Progression` children are only XPBar /
##     ContractList / StatList, and the VM has no unlock getter. The old
##     next-5 ladder (BlackMarket data transplanted) was CUT in REAP-UI.

signal closed()

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const ProgressionScript := preload("res://src/core/progression.gd")
# ## Port-only: EXPANSION-candidate standalone panel vs authored Ledger tab (02-54)
const PANEL_MIN_SIZE: Vector2 = Vector2(1100, 660)
const DIM_COLOR: Color = Color(0.008, 0.012, 0.025, 0.86)
const SCROLL_MIN_HEIGHT: int = 470

var _built: bool = false
var _root: Control = null
var _panel: PanelContainer = null
var _thief_lbl: Label = null
var _level_lbl: Label = null
var _xp_bar: XpBar = null
var _xp_tally_lbl: Label = null
var _stats_box: VBoxContainer = null
var _contracts_box: VBoxContainer = null
var _back_btn: Button = null


## Port-only: progression glue (rows anchored at open_progression)
func _ready() -> void:
	visible = false
	_ensure_built()


## Port-only: progression glue (rows anchored at open_progression)
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var escaped: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			escaped = true
	if escaped:
		# W10-A INV-1c.6/INV-1c.7: Progression's live opener is the Ledger
		# (`ledger_ui._open_progression()`), not the HUD, so the stamp lives on
		# FocusNav (which every screen preloads) instead of a HUD-side `closed`
		# connection. The HUD's `_process` pause poll reads it for exactly this
		# frame, because `set_input_as_handled()` does not clear the `pause`
		# action state.
		FocusNavScript.mark_escape_consumed()
		close()
		get_viewport().set_input_as_handled()


## Steam: BPUI_Progression (extracted/json/UI/Progression/BPUI_Progression.json);
## BPUI_Progression_Contract/_Stat (extracted/json/UI/Progression/) — standalone panel form is port
## EXPANSION over authored Ledger tab
func open_progression() -> void:
	_ensure_built()
	_refresh()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	FocusNavScript.install_and_focus(_panel)


## Port-only: progression glue (rows anchored at open_progression)
func close() -> void:
	if not visible:
		return
	_play_ui("back")
	FocusNavScript.release_if_inside(_panel)
	visible = false
	closed.emit()


## Port-only: progression glue (rows anchored at open_progression)
func is_open() -> bool:
	return visible


## Port-only: progression glue (rows anchored at open_progression)
func debug_controls() -> Array[Control]:
	return FocusNavScript.focusable_controls(_panel)


# --- construction ----------------------------------------------------------


## Port-only: progression glue (rows anchored at open_progression)
func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_root = Control.new()
	_root.name = "ProgressionRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = DIM_COLOR
	_root.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "ProgressionPanel"
	_panel.custom_minimum_size = PANEL_MIN_SIZE
	_panel.add_theme_stylebox_override("panel",
		ThemeScript.teal_panel_style(2, 6, ThemeScript.TEAL_PANEL_BG, 20))
	center.add_child(_panel)
	ThemeScript.add_authored_frame(_panel, true, 0)
	ThemeScript.add_teal_filigree(_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	vb.add_child(header)
	var title: Label = Label.new()
	title.name = "ProgressionTitle"
	title.text = UIStringsScript.st_text("ST_Screens", "Screen.Ledger.Journal", "").to_upper()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", ThemeScript.PX_HEADER)
	title.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	_apply_font(title, ThemeScript.font_display())
	header.add_child(title)
	_thief_lbl = Label.new()
	_thief_lbl.name = "ProgressionThief"
	_thief_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_thief_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_thief_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	_apply_font(_thief_lbl, ThemeScript.font_sans())
	header.add_child(_thief_lbl)
	# 02-54: the gate-only duplicate HeaderBackButton is deleted. The footer
	# BackButton below (connected to close) is the single back control.
	# FocusNav relies on Godot default traversal (no neighbour ring), so a
	# single focusable control needs no special case.
	vb.add_child(ThemeScript.teal_divider(0.55))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "ProgressionScroll"
	scroll.custom_minimum_size = Vector2(0, SCROLL_MIN_HEIGHT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.name = "ProgressionContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	content.add_child(_build_level_block())
	content.add_child(ThemeScript.teal_divider(0.35))
	_stats_box = _box("StatsBox")
	content.add_child(_stats_box)
	content.add_child(ThemeScript.teal_divider(0.35))
	_contracts_box = _box("ContractsBox")
	content.add_child(_contracts_box)

	vb.add_child(ThemeScript.teal_divider(0.45))
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vb.add_child(footer)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_back_btn = Button.new()
	_back_btn.name = "BackButton"
	_back_btn.text = UIStringsScript.st_upper("ST_Screens", "Screen.Back", "")
	_back_btn.custom_minimum_size = Vector2(180, 42)
	ThemeScript.style_teal_button(_back_btn, false, ThemeScript.PX_BODY)
	_back_btn.pressed.connect(close)
	footer.add_child(_back_btn)


## Port-only: progression glue (rows anchored at open_progression)
func _build_level_block() -> Control:
	var block: VBoxContainer = VBoxContainer.new()
	block.name = "LevelBlock"
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", 4)
	_level_lbl = Label.new()
	_level_lbl.name = "LevelLabel"
	_level_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_NUMBERS)
	_level_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	_apply_font(_level_lbl, ThemeScript.font_serif())
	block.add_child(_level_lbl)
	_xp_bar = XpBar.new()
	_xp_bar.name = "LevelXpBar"
	_xp_bar.custom_minimum_size = Vector2(0, 24)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(_xp_bar)
	_xp_tally_lbl = Label.new()
	_xp_tally_lbl.name = "LevelXpTally"
	_xp_tally_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_xp_tally_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	_apply_font(_xp_tally_lbl, ThemeScript.font_serif())
	block.add_child(_xp_tally_lbl)
	return block


# --- refresh ---------------------------------------------------------------


## Steam: BPUI_Progression rows (extracted/json/UI/Progression/BPUI_Progression.json)
func _refresh() -> void:
	if _panel == null:
		return
	var gs: Node = _autoload("GameState")
	_thief_lbl.text = _display_name(gs)
	_refresh_level()
	_refresh_stats()
	_refresh_contracts(gs)
	FocusNavScript.install(_panel)


## Steam: UTATCharacterProgressionViewModel.GetXP TAT.hpp:8821 +
## BPUI_XPBar (extracted/json/UI/Progression/BPUI_Progression.json);
## tally string format STILL_UNVERIFIED (no authored format row)
func _refresh_level() -> void:
	var prog: Dictionary = _level_progress()
	var level: int = int(prog.get("level", 1))
	var in_level: int = int(prog.get("xp_in_level", 0))
	var needed: int = int(prog.get("xp_needed", 0))
	var cap: int = ProgressionScript.maximum_level()
	_level_lbl.text = UIStringsScript.t("Level {CurrentLevel}").replace("{CurrentLevel}", str(level))
	if level >= cap:
		_xp_bar.set_ratio(1.0)
		_xp_tally_lbl.text = UIStringsScript.st_text("ST_PostMatch", "XP.MaxLevel", "")
	else:
		_xp_bar.set_ratio(float(in_level) / float(maxi(1, needed)))
		_xp_tally_lbl.text = "%d/%d" % [in_level, needed]


## Stats area keeps only the VM-mapped money row. The per-run stat trio
## (StealthKOs/CluesFound/KeysFound over GameState counters) was CUT in
## REAP-UI: `UTATCharacterProgressionViewModel` (TAT.hpp:8821-8829) has no
## such getters, and `BPUI_Progression_Stat` rows are StatTag-keyed with
## tag values UNKNOWN in the extract (CDO StatTag=None). No live refresh
## is subscribed: the port has no OnMoneyChanged/OnLootChanged delegate
## equivalents (TAT.hpp:8813/:8811), so this polls SaveSystem on open
## (documented divergence, not invented signals).
## Steam: UTATCharacterProgressionViewModel.GetMoney TAT.hpp:8826 (money row)
func _refresh_stats() -> void:
	_clear(_stats_box)
	var header: String = UIStringsScript.st_text("ST_Screens", "Screen.Label.Stats", "")
	if header != "":
		_stats_box.add_child(ThemeScript.section_header(header, ThemeScript.PX_SESSION + 2))
	var assets_label: String = UIStringsScript.st_text("ST_Screens", "Screen.Label.TotalAssets", "")
	var ss: Node = _autoload("SaveSystem")
	if assets_label != "" and ss != null and ss.has_method("get_currency"):
		_add_row(
			_stats_box,
			assets_label,
			"(£) " + _money(int(ss.call("get_currency"))),
			ThemeScript.GOLD,
		)


## Contract list, tag-keyed. Authored possible contracts are the
## `Contract.Main.N` gameplay tags (`GetPossibleContracts` TAT.hpp:8825;
## port quest data `GameData.quest_contracts` keyed by that tag, row
## `order` field); completion state is the port save record
## (`completed_contracts` keyed by order string — port save shape, see
## `_contract_completed`); the active contract mirrors
## `GetLastActiveContract` (TAT.hpp:8829) via GameState/payout order.
## When generated quest data is absent (fresh tree), only completed rows
## plus the active contract can be listed — never a fabricated sweep.
## Steam: BPUI_Progression_Contract (extracted/json/UI/Progression/BPUI_Progression_Contract.json)
## + GetPossibleContracts TAT.hpp:8825 / GetLastActiveContract TAT.hpp:8829
func _refresh_contracts(gs: Node) -> void:
	_clear(_contracts_box)
	var header: String = UIStringsScript.st_text("ST_PostMatch", "PostMatch.Contract", "")
	if header != "":
		_contracts_box.add_child(ThemeScript.section_header(header, ThemeScript.PX_SESSION + 2))
	var rows: Array[Dictionary] = _contract_rows(gs)
	if rows.is_empty():
		_contracts_box.visible = false
		return
	var rows_added: int = 0
	for row: Dictionary in rows:
		var order: int = int(row.get("order", 0))
		var label: String = UIStringsScript.st_text(
			"ST_Screens",
			"Screen.Contract.Number",
			"",
		).replace("{number}", str(order))
		if label == "":
			continue
		var complete: bool = bool(row.get("complete", false))
		var status_key: String = "Screen.Ledger.Contract.Status.Complete" if complete else "Screen.Ledger.Contract.Status.InProgress"
		var status: String = UIStringsScript.st_text("ST_Screens", status_key, "")
		_add_row(_contracts_box, label, status,
			ThemeScript.GREEN_COMPLETED if complete else ThemeScript.TEAL_ACCENT)
		rows_added += 1
	_contracts_box.visible = rows_added > 0


## Tag-keyed contract rows {order, complete} in authored order: quest-data
## tags sorted by row `order` when available, else completed save rows plus
## the active contract. Completion reads the port save record only.
## Steam: GetPossibleContracts TAT.hpp:8825 (tag list) +
## GetContractState UTATSaveGame TAT.hpp:12335 (state per tag; port save
## keys that state by order string — labelled port shape)
func _contract_rows(gs: Node) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var by_order: Dictionary = {}
	var gd: Node = _autoload("GameData")
	if gd != null:
		var quests_v: Variant = gd.get("quest_contracts")
		if quests_v is Dictionary:
			for tag_v: Variant in (quests_v as Dictionary).keys():
				var row_v: Variant = (quests_v as Dictionary).get(tag_v, null)
				if not (row_v is Dictionary):
					continue
				var qrow: Dictionary = row_v as Dictionary
				var qorder: int = int(qrow.get("order", 0))
				if qorder > 0 and not by_order.has(qorder):
					by_order[qorder] = { "order": qorder, "complete": _contract_completed(qorder) }
	for order: int in _completed_orders():
		if not by_order.has(order):
			by_order[order] = { "order": order, "complete": true }
	var current: int = _current_contract_order(gs)
	if current > 0 and not by_order.has(current):
		by_order[current] = { "order": current, "complete": _contract_completed(current) }
	var orders: Array[int] = []
	for k_v: Variant in by_order.keys():
		orders.append(int(k_v))
	orders.sort()
	for order: int in orders:
		rows.append(by_order[order] as Dictionary)
	return rows


# --- data access -----------------------------------------------------------


## Port-only: progression glue (rows anchored at open_progression)
func _level_progress() -> Dictionary:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_level_progress"):
		var value: Variant = ss.call("get_level_progress")
		if value is Dictionary:
			return value as Dictionary
	return { "level": 1, "xp_in_level": 0, "xp_needed": ProgressionScript.level_up_xp() }


## Port-only: progression glue (rows anchored at open_progression)
func _payout() -> Dictionary:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_last_match"):
		var value: Variant = ss.call("get_last_match")
		if value is Dictionary:
			return value as Dictionary
	return {}


## Completed orders from the port save record (`completed_contracts`,
## keyed by order string — port save shape written by
## `save_system.gd:record_contract_complete`). Shipped state is per-tag
## (`GetContractState`, TAT.hpp:12335); the order key is the port's
## translation of that record, labelled here, not claimed as authored.
## Steam: UTATSaveGame.GetContractState TAT.hpp:12335 (per-tag state)
func _completed_orders() -> Array[int]:
	var out: Array[int] = []
	var ss: Node = _autoload("SaveSystem")
	if ss == null:
		return out
	var data_v: Variant = ss.get("data")
	if data_v is Dictionary:
		var cc_v: Variant = (data_v as Dictionary).get("completed_contracts", {})
		if cc_v is Dictionary:
			for k_v: Variant in (cc_v as Dictionary).keys():
				var order: int = int(str(k_v))
				if order > 0:
					out.append(order)
	out.sort()
	return out


## Port-only: progression glue (rows anchored at open_progression)
func _contract_completed(order: int) -> bool:
	return _completed_orders().has(order)


## Port-only: progression glue (rows anchored at open_progression)
func _current_contract_order(gs: Node) -> int:
	var order: int = int(_payout().get("contract_order", 0))
	if order <= 0:
		order = _node_int(gs, "active_contract_order", 0)
	return order


## Port-only: progression glue (rows anchored at open_progression)
func _display_name(gs: Node) -> String:
	if gs != null and gs.has_method("player_display_name"):
		return str(gs.call("player_display_name"))
	return ""


## Port-only: progression glue (rows anchored at open_progression)
func _autoload(node_name: String) -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(node_name)


## Port-only: progression glue (rows anchored at open_progression)
func _node_int(node: Node, property: String, fallback: int) -> int:
	if node == null:
		return fallback
	var value: Variant = node.get(property)
	if value is int:
		return int(value)
	if value is float:
		return int(value)
	return fallback


# --- small UI helpers ------------------------------------------------------


## Port-only: progression glue (rows anchored at open_progression)
func _box(node_name: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = node_name
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	return box


## Port-only: progression glue (rows anchored at open_progression)
func _add_row(
	box: VBoxContainer,
	label_text: String,
	value_text: String,
	value_color: Color,
) -> void:
	if box == null or label_text == "":
		return
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var label: Label = Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	label.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	_apply_font(label, ThemeScript.font_sans())
	row.add_child(label)
	var value: Label = Label.new()
	value.text = value_text
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	value.add_theme_color_override("font_color", value_color)
	_apply_font(value, ThemeScript.font_serif())
	row.add_child(value)


## Port-only: progression glue (rows anchored at open_progression)
func _apply_font(control: Control, font: Font) -> void:
	if control != null and font != null:
		control.add_theme_font_override("font", font)


## Port-only: progression glue (rows anchored at open_progression)
func _clear(box: VBoxContainer) -> void:
	if box == null:
		return
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Port-only: progression glue (rows anchored at open_progression)
func _money(value: int) -> String:
	var gs: Node = _autoload("GameState")
	if gs != null and gs.has_method("format_thousands"):
		return str(gs.call("format_thousands", value))
	return str(value)


## Port-only: progression glue (rows anchored at open_progression)
func _play_ui(cue: String) -> void:
	var am: Node = _autoload("AudioManager")
	if am != null and am.has_method("play_ui"):
		am.call("play_ui", cue)


## Slanted KF07 XP bar, copied from `LedgerUI.XpBar`
## (game/src/ui/ledger_ui.gd:34-73) so the level card is identical everywhere.
class XpBar extends Control:
	const SKEW: float = 9.0


	var ratio: float = 0.0


	var fill_color: Color = Color(0.30, 0.75, 0.72)


	var bg_color: Color = Color(0.045, 0.09, 0.11, 0.95)


	var border_color: Color = Color(0.72, 0.86, 0.86, 0.92)


	## Port-only: progression glue (rows anchored at open_progression)
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


	## Port-only: progression glue (rows anchored at open_progression)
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
		var closed_poly: PackedVector2Array = outer.duplicate()
		closed_poly.append(outer[0])
		draw_polyline(closed_poly, border_color, 1.5, true)


	## Port-only: progression glue (rows anchored at open_progression)
	func set_ratio(value: float) -> void:
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(next, ratio):
			return
		ratio = next
		queue_redraw()
