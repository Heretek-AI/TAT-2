class_name PostMatchUI
extends CanvasLayer
## Authored post-match rack-up + end-match XP screen (W9-P3-C1).
##
## Shipped counterparts: `BPUI_PostMatchRackup_AllPlayers` (the rack-up) and
## `EndMatchXPScreen` (the XP breakdown / level-up card). The copy comes from
## `ST_PostMatch` (71 rows), `ST_Screens` (the PostMatch/rankup rows) and the
## locres-only rows `Level {CurrentLevel}` / `LEVEL UP!`; the XP weights come
## from `Progression.xp_award` (`DefaultGame.ini` via project_settings.json), so
## no number on this screen is a literal. The single non-authored string is the
## total label (`PORT_XP_EARNED`): the shipped table has breakdown rows but no
## "XP earned" total row.
##
## Data: `SaveSystem.get_level_progress()` / `get_last_match()` are read through
## `/root/SaveSystem` (guarded) because this screen must also load in a bare
## SceneTree. `xp_awarded` is the *measured* award (the caller passes what the
## save actually gained); -1 means "not measured" and the total/level-up block
## stays absent rather than printing a guess.
##
## Tip line (T09-04): the shipped post-match feedback tip is data, not copy —
## `DA_PostMatchFeedbackTips` (TATPostMatchFeedbackTipDataAsset) authors
## exactly one tip, parsed by `tools/parse_post_match_tips.py` into
## `res://data/generated/ui/post_match_tips.json`. Page 1 shows the tip at
## `match_index % tips.size()` (match index = applied-match ledger size, so
## the rotation advances per banked match; with the single shipped tip it is
## always that tip). The tip sprite path is carried in the payload but not
## rendered: no verified port texture binding exists for the Paper2D sprite,
## so only the authored text shows rather than an invented texture.

signal continue_requested()
signal closed()

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const ProgressionScript := preload("res://src/core/progression.gd")
const CatalogScript := preload("res://src/ui/unlock_catalog.gd")
## Steam: TATPostMatchFeedbackTipDataAsset (DA_PostMatchFeedbackTips) via
## tools/parse_post_match_tips.py -> generated/ui/post_match_tips.json.
const TIPS_PATH: String = "res://data/generated/ui/post_match_tips.json"
const PANEL_MIN_SIZE: Vector2 = Vector2(1100, 660)
const DIM_COLOR: Color = Color(0.008, 0.012, 0.025, 0.86)
const SCROLL_MIN_HEIGHT: int = 420
## PORT LABEL (1/1 on this screen): the authored ST_PostMatch carries every
## breakdown row and `XP.MaxLevel`, but no label for the measured total award.
## Routed through UIStrings.loc() so the literal is census-visible and
## st_port-registerable (audit 02 row 20: raw const bypassed localization).
## Never claim authored.
const PORT_XP_EARNED: String = "XP earned"

var _built: bool = false
var _root: Control = null
var _panel: PanelContainer = null
var _status_lbl: Label = null
var _contract_lbl: Label = null
var _haul_box: VBoxContainer = null
var _xp_box: VBoxContainer = null
var _total_box: VBoxContainer = null
var _level_lbl: Label = null
var _xp_bar: XpBar = null
var _xp_tally_lbl: Label = null
var _levelup_lbl: Label = null
var _unlocks_box: VBoxContainer = null
var _continue_btn: Button = null
var _back_btn: Button = null
## Lane B2 (#335): sequential 2-page flow (KF104 summary -> KF105 XP).
## Page 1 = success/haul, Page 2 = XP breakdown + animated level bar.
var _page: int = 1
var _page1_box: VBoxContainer = null
var _page2_box: VBoxContainer = null
var _xp_btn: Button = null
var _success_lbl: Label = null
var _mission_lbl: Label = null
var _inactive_lbl: Label = null
var _xp_gain_lbl: Label = null
var _catalog: RefCounted = null
## Steam: TATPostMatchFeedbackTipDataAsset — parsed tip rows (empty until
## _load_tips() reads the generated payload; never invented locally).
var _tips: Array = []
var _tips_loaded: bool = false
var _tip_lbl: Label = null
var _won: bool = false
var _escaped: bool = false
var _mission_success: bool = false
var _score: int = 0
var _info: Dictionary = {}
var _xp_awarded: int = -1


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _ready() -> void:
	visible = false
	_ensure_built()


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var escaped: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			escaped = true
	if escaped:
		# W10-A INV-1c.2/INV-1c.3: the HUD polls the same Escape through the
		# `pause` action in `_process`, and `set_input_as_handled()` does not
		# clear that action state. Stamp the shared FocusNav frame hook (the
		# lockpick `_pause_consumed_frame` protocol in hud.gd) so the
		# pause menu cannot open behind this close. The stamp names the exact
		# frame, so a later pause press still works (INV-1c.8).
		FocusNavScript.mark_escape_consumed()
		close()
		get_viewport().set_input_as_handled()


## Port-only: PORT_XP_EARNED total label (no authored XP-earned row; shipped has breakdown rows
## only)
static func xp_earned_label() -> String:
	return UIStringsScript.loc(PORT_XP_EARNED)


## Public API: `won` is the run outcome, `score` is the caller's run score
## (display only — never a payout source; the haul renders exclusively from
## the banked last_match record, C2-02-01), `info` is the contract/mission
## record the caller already has, and `xp_awarded` is the measured XP gain
## (-1 = unmeasured).
## Steam: BPUI_PostMatchRackup_AllPlayers
## (extracted/json/UI/PostMatch/BPUI_PostMatchRackup_AllPlayers.json); XP via Progression.xp_award +
## save payout glue port-side
func open_result(won: bool, score: int, info: Dictionary, xp_awarded: int = -1) -> void:
	_won = won
	# D2: getaway (escaped) and mission-success are separate axes. Legacy
	# callers pass only `won`, which then means both, as before.
	_escaped = bool(info.get("escaped", won))
	if info.has("mission_success"):
		_mission_success = bool(info.get("mission_success"))
	elif info.has("objectives_complete"):
		_mission_success = _escaped and bool(info.get("objectives_complete"))
	else:
		_mission_success = _escaped
	_score = maxi(score, 0)
	_info = info.duplicate(true)
	_xp_awarded = xp_awarded
	_page = 1
	_ensure_built()
	_refresh()
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	FocusNavScript.install_and_focus(_panel)


## Lane B2 (#335): sequential page switch (1 = KF104 summary, 2 = KF105 XP).
## Each page keeps >= 2 visible focusables; the ring is re-installed because
## hidden subtrees never take part in navigation.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func set_page(n: int) -> void:
	_page = clampi(n, 1, 2)
	_ensure_built()
	_apply_page_visibility()
	FocusNavScript.install(_panel)
	# INF-H03: hiding the focused button (XP on page 1, Back on page 2) leaves
	# the pad ring with no owner. Reassign to the first visible focusable.
	var owner: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if owner == null or not owner.is_visible_in_tree():
		FocusNavScript.focus_first(_panel)
	if _page == 2:
		_play_level_tween()


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func current_page() -> int:
	return _page


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _apply_page_visibility() -> void:
	var on_page1: bool = _page == 1
	if _page1_box != null:
		_page1_box.visible = on_page1
	if _page2_box != null:
		_page2_box.visible = not on_page1
	if _xp_btn != null:
		_xp_btn.visible = on_page1
	if _back_btn != null:
		_back_btn.visible = not on_page1


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func close() -> void:
	_close(true)


## W10-A INV-1a.2: the Continue press must actually close the rack-up, not only
## emit `continue_requested`. `_on_continue_pressed()` already played the
## "click" cue, so it closes through the silent variant; `close()` (Back button
## and every other caller) keeps the authored "back" cue exactly as before.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _close(with_cue: bool) -> void:
	if not visible:
		return
	if with_cue:
		_play_ui("back")
	FocusNavScript.release_if_inside(_panel)
	visible = false
	closed.emit()


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func is_open() -> bool:
	return visible


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func debug_controls() -> Array[Control]:
	return FocusNavScript.focusable_controls(_panel)


# --- construction ----------------------------------------------------------


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_catalog = CatalogScript.new()
	_root = Control.new()
	_root.name = "PostMatchRoot"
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
	_panel.name = "PostMatchPanel"
	_panel.custom_minimum_size = PANEL_MIN_SIZE
	_panel.add_theme_stylebox_override("panel",
		ThemeScript.teal_panel_style(2, 6, ThemeScript.TEAL_PANEL_BG, 20))
	center.add_child(_panel)
	ThemeScript.add_authored_frame(_panel, true, 0)
	ThemeScript.add_teal_filigree(_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)

	# Lane B2 (#335, KF104): MISSION SUCCESS! header on a win, above the
	# authored Escaped/Caught status row (suite 106 reads both).
	_success_lbl = Label.new()
	_success_lbl.name = "PostMatchSuccess"
	_success_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_success_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_success_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_HEADER)
	_success_lbl.add_theme_color_override("font_color", ThemeScript.GOLD)
	_apply_font(_success_lbl, ThemeScript.font_display())
	vb.add_child(_success_lbl)

	_status_lbl = Label.new()
	_status_lbl.name = "PostMatchStatus"
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_HEADER)
	_status_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TITLE)
	_apply_font(_status_lbl, ThemeScript.font_display())
	vb.add_child(_status_lbl)
	vb.add_child(ThemeScript.teal_divider(0.55))

	_contract_lbl = Label.new()
	_contract_lbl.name = "PostMatchContractOutcome"
	_contract_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contract_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_contract_lbl.visible = false
	_contract_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_contract_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	_apply_font(_contract_lbl, ThemeScript.font_italic())
	vb.add_child(_contract_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "PostMatchScroll"
	scroll.custom_minimum_size = Vector2(0, SCROLL_MIN_HEIGHT)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.name = "PostMatchContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	scroll.add_child(content)

	# Lane B2 (#335): Page 1 (KF104 summary) vs Page 2 (KF105 XP breakdown).
	_page1_box = VBoxContainer.new()
	_page1_box.name = "PostMatchPage1"
	_page1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page1_box.add_theme_constant_override("separation", 6)
	content.add_child(_page1_box)
	_mission_lbl = Label.new()
	_mission_lbl.name = "PostMatchMission"
	_mission_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_mission_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_TEXT)
	_apply_font(_mission_lbl, ThemeScript.font_sans())
	_page1_box.add_child(_mission_lbl)
	_inactive_lbl = Label.new()
	_inactive_lbl.name = "PostMatchContractInactive"
	_inactive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_inactive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inactive_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_inactive_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	_apply_font(_inactive_lbl, ThemeScript.font_italic())
	_page1_box.add_child(_inactive_lbl)
	# T09-04: authored feedback tip line (Steam: TATPostMatchFeedbackTipDataAsset,
	# DA_PostMatchFeedbackTips via tools/parse_post_match_tips.py). Text only —
	# no verified port texture binding exists for the tip sprite.
	_tip_lbl = Label.new()
	_tip_lbl.name = "PostMatchTip"
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_SESSION)
	_tip_lbl.add_theme_color_override("font_color", ThemeScript.TEAL_MUTED)
	_apply_font(_tip_lbl, ThemeScript.font_italic())
	_page1_box.add_child(_tip_lbl)
	_load_tips()

	_page2_box = VBoxContainer.new()
	_page2_box.name = "PostMatchPage2"
	_page2_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page2_box.add_theme_constant_override("separation", 6)
	content.add_child(_page2_box)

	_haul_box = VBoxContainer.new()
	_haul_box.name = "HaulBox"
	_haul_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_haul_box.add_theme_constant_override("separation", 2)
	_page1_box.add_child(_haul_box)

	_xp_box = VBoxContainer.new()
	_xp_box.name = "XpBreakdownBox"
	_xp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_box.add_theme_constant_override("separation", 2)
	_page2_box.add_child(_xp_box)

	_total_box = VBoxContainer.new()
	_total_box.name = "XpTotalBox"
	_total_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_total_box.add_theme_constant_override("separation", 2)
	_page2_box.add_child(_total_box)

	_page2_box.add_child(ThemeScript.teal_divider(0.35))
	_page2_box.add_child(_build_level_block())

	_unlocks_box = VBoxContainer.new()
	_unlocks_box.name = "UnlocksBox"
	_unlocks_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unlocks_box.add_theme_constant_override("separation", 4)
	_unlocks_box.visible = false
	_page2_box.add_child(_unlocks_box)

	vb.add_child(ThemeScript.teal_divider(0.45))
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	vb.add_child(footer)
	# Lane B2 (#335): XpBreakdownButton (Page 1 -> Page 2) and
	# SummaryBackButton (Page 2 -> Page 1). Each page keeps >= 2 visible
	# focusables with the shared ContinueButton (focus_walk / suite 112).
	_xp_btn = Button.new()
	_xp_btn.name = "XpBreakdownButton"
	_xp_btn.text = UIStringsScript.st_upper("ST_PostMatch", "XP.Breakdown", "XP BREAKDOWN")
	_xp_btn.custom_minimum_size = Vector2(220, 42)
	ThemeScript.style_teal_button(_xp_btn, false, ThemeScript.PX_BODY)
	_xp_btn.pressed.connect(func() -> void: set_page(2))
	footer.add_child(_xp_btn)
	_back_btn = Button.new()
	_back_btn.name = "SummaryBackButton"
	_back_btn.text = UIStringsScript.st_upper("ST_Screens", "Screen.Back", "Back")
	_back_btn.custom_minimum_size = Vector2(180, 42)
	ThemeScript.style_teal_button(_back_btn, false, ThemeScript.PX_BODY)
	_back_btn.pressed.connect(func() -> void: set_page(1))
	footer.add_child(_back_btn)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.text = UIStringsScript.st_upper("ST_Screens", "Screen.Continue", "")
	_continue_btn.custom_minimum_size = Vector2(240, 42)
	ThemeScript.style_teal_button(_continue_btn, true, ThemeScript.PX_BODY)
	_continue_btn.pressed.connect(_on_continue_pressed)
	footer.add_child(_continue_btn)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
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
	# Lane B2 (#335, KF105): the measured +N gain badge on the level block.
	_xp_gain_lbl = Label.new()
	_xp_gain_lbl.name = "LevelXpGain"
	_xp_gain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_gain_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_BODY)
	_xp_gain_lbl.add_theme_color_override("font_color", ThemeScript.GOLD)
	_apply_font(_xp_gain_lbl, ThemeScript.font_serif())
	block.add_child(_xp_gain_lbl)
	_levelup_lbl = Label.new()
	_levelup_lbl.name = "LevelUpLabel"
	_levelup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_levelup_lbl.visible = false
	_levelup_lbl.add_theme_font_size_override("font_size", ThemeScript.PX_HEADER)
	_levelup_lbl.add_theme_color_override("font_color", ThemeScript.GOLD)
	_apply_font(_levelup_lbl, ThemeScript.font_display())
	block.add_child(_levelup_lbl)
	return block


# --- refresh ---------------------------------------------------------------


## Steam: BPUI_PostMatchRackup_AllPlayers
## (extracted/json/UI/PostMatch/BPUI_PostMatchRackup_AllPlayers.json); ST_PostMatch
## (extracted/json/StringTables/ST_PostMatch.json)
func _refresh() -> void:
	if _panel == null:
		return
	var status_text: String = ""
	# W10-A INV-1d.1-INV-1d.3: a timed-out run is not a capture. The producer
	# (`mission_controller._finish_run`) sets `timed_out` plus a `timeout_reason`
	# that is already the port constant `TIME_EXPIRED_REASON` /
	# `DOOR_COLLAPSED_REASON` (mission_controller.gd:97-98), so render that
	# reason rather than the authored Caught row. There is no ST_PostMatch key
	# for these outcomes; inventing one would be fake authored copy. Non-timeout
	# runs keep the authored PostMatch.Status.* rows untouched (INV-1d.4).
	if bool(_info.get("timed_out", false)):
		status_text = str(_info.get("timeout_reason", "")).strip_edges().to_upper()
	if status_text == "":
		var status_key: String = "PostMatch.Status.Escaped" if _won else "PostMatch.Status.Caught"
		status_text = UIStringsScript.st_upper("ST_PostMatch", status_key, "")
	_status_lbl.text = status_text
	# #379: KF104 carries one header (MISSION SUCCESS!); showing ESCAPED under
	# it doubles the header, so the status row only paints on a loss. D2: an
	# escaped-but-unsuccessful run is not a loss-capture either — the status
	# row (Escaped) paints and the success header stays hidden.
	_status_lbl.visible = not _mission_success
	# Lane B2 (#335, KF104): success header + Page 1 mission/inactive rows.
	if _mission_success:
		_success_lbl.text = UIStringsScript.st_upper(
			"ST_Screens",
			"Screen.PostMatch.Success",
			"Mission Success!",
		)
	else:
		_success_lbl.text = ""
	_success_lbl.visible = _mission_success
	var contract_line: String = _contract_outcome_line()
	_contract_lbl.text = contract_line
	_contract_lbl.visible = contract_line != ""
	_mission_lbl.text = _mission_outcome_line()
	_mission_lbl.visible = _mission_lbl.text != ""
	var inactive_line: String = ""
	if not _credits_contract():
		inactive_line = UIStringsScript.st_text(
			"ST_Screens",
			"Screen.MissionLobby.ContractInactive",
			"Contract Inactive",
		)
	_inactive_lbl.text = inactive_line
	_inactive_lbl.visible = inactive_line != ""
	_refresh_tip()
	_refresh_haul()
	_refresh_xp()
	_refresh_level()
	_apply_page_visibility()
	FocusNavScript.install(_panel)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _refresh_haul() -> void:
	_clear(_haul_box)
	var payout: Dictionary = _payout()
	var kept: int = int(payout.get("kept", 0))
	var cash: int = int(payout.get("money_taken", kept))
	var haul_header: String = UIStringsScript.st_text("ST_PostMatch", "PostMatch.Haul", "")
	if haul_header != "":
		_haul_box.add_child(ThemeScript.section_header(haul_header, ThemeScript.PX_SESSION + 2))
	# #379 (KF104): Page 1 carries Cash in Hand / Stashed Cash / Total Haul /
	# Total Assets only -- no Loot Earned/Lost block. Cash in Hand is the
	# priced carried haul (payout score); Total Haul sums Cash in Hand +
	# Stashed Cash + Mission Bonus (reward), matching banked money_taken.
	var stashed_amt: int = int(payout.get("stashed", 0))
	var reward_amt: int = int(payout.get("reward", 0))
	var cash_hand: int = int(payout.get("score", maxi(cash - stashed_amt - reward_amt, 0)))
	var cash_label: String = UIStringsScript.st_text(
		"ST_Screens",
		"Screen.PostMatch.CashInHand",
		"",
	)
	if cash_label != "":
		_add_row(_haul_box, cash_label, "£ " + _money(cash_hand), ThemeScript.TEAL_TITLE)
	var stash_label: String = UIStringsScript.st_text(
		"ST_Screens",
		"Screen.PostMatch.CashInStash",
		"",
	)
	if stash_label != "":
		_add_row(
			_haul_box,
			stash_label,
			"£ " + _money(int(payout.get("stashed", 0))),
			ThemeScript.TEAL_TEXT,
		)
	var assets_label: String = UIStringsScript.st_text("ST_Screens", "Screen.Label.TotalAssets", "")
	if assets_label != "":
		_add_row(_haul_box, assets_label, "(£) " + _money(_currency()), ThemeScript.GOLD)
	var total_haul_label: String = UIStringsScript.st_text(
		"ST_Screens",
		"Screen.Label.TotalHaul",
		"",
	)
	if total_haul_label != "":
		_add_row(
			_haul_box,
			total_haul_label,
			"£ " + _money(cash_hand + stashed_amt + reward_amt),
			ThemeScript.TEAL_TITLE,
		)


## Steam: BPUI_XPGainBreakdownEntry (extracted/json/UI/XP/BPUI_XPGainBreakdownEntry.json)
func _refresh_xp() -> void:
	_clear(_xp_box)
	var header: String = UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown", "")
	if header != "":
		_xp_box.add_child(ThemeScript.section_header(header, ThemeScript.PX_SESSION + 2))
	var rows: Array[Dictionary] = _xp_rows()
	for row: Dictionary in rows:
		var label: String = str(row.get("label", ""))
		if label == "":
			continue
		_add_row(_xp_box, label, str(row.get("value", "")),
			ThemeScript.GOLD if row.get("multiplier", false) else ThemeScript.TEAL_TEXT)

	_clear(_total_box)
	# C2-02-02 (UIH-06): the Finished Tutorial row renders ONLY from the banked
	# award detail (detail.ftue_xp, written by record_contract_complete from
	# Progression.ftue_level_up_xp()). UE banks FTUE as an XPGainedArray entry
	# (TAT.hpp:105-110, FTATFinishedMatchXPGained) — never infer it as the
	# remainder over a hand-mirrored expected-XP computation, which invented
	# the row whenever the measured award and the mirror drifted apart.
	if _xp_awarded >= 0:
		var ftue_xp: int = int(_last_award().get("ftue_xp", 0))
		if ftue_xp > 0:
			var ftue_label: String = UIStringsScript.st_text(
				"ST_PostMatch",
				"XP.Breakdown.FinishedTutorial",
				"",
			)
			if ftue_label != "":
				_add_row(_total_box, ftue_label, "+" + _money(ftue_xp), ThemeScript.TEAL_MUTED)
		_add_row(_total_box, xp_earned_label(), "+" + _money(_xp_awarded), ThemeScript.GOLD)


## Steam: BPUI_XPBar (extracted/json/UI/XP/BPUI_XPBar.json)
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
	var crossed: Dictionary = _crossed_levels()
	var up: bool = bool(crossed.get("up", false))
	_levelup_lbl.visible = up
	_levelup_lbl.text = UIStringsScript.t("LEVEL UP!") if up else ""
	_rebuild_unlocks(crossed)
	# Lane B2 (#335, KF105): the measured +N gain badge on the level block.
	_xp_gain_lbl.text = ("+" + _money(_xp_awarded)) if _xp_awarded >= 0 else ""
	_xp_gain_lbl.visible = _xp_awarded >= 0
	if _page == 2:
		_play_level_tween()


## Lane B2 (#335, KF105): animated slanted XpBar sweeping xp_before -> xp_after
## on Page 2. The level label stays at its final _refresh_level state while the
## bar/tally fly, so a mid-flight read never reports a stale level.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _play_level_tween() -> void:
	if _xp_awarded < 0 or _xp_bar == null or not is_inside_tree():
		return
	var ss: Node = _autoload("SaveSystem")
	if (ss == null
			or not ss.has_method("level_for_xp")
			or not ss.has_method("xp_total_for_level")
			or not ss.has_method("xp_threshold_for_level")):
		return
	var detail: Dictionary = _last_award()
	var xp_after: int = int(detail.get("xp_after", -1))
	var xp_before: int = int(detail.get("xp_before", -1))
	if xp_after < 0 or xp_before < 0:
		var prog: Dictionary = _level_progress()
		var lvl_now: int = int(prog.get("level", 1))
		xp_after = int(ss.call("xp_total_for_level", lvl_now)) + int(prog.get("xp_in_level", 0))
		xp_before = maxi(xp_after - _xp_awarded, 0)
	if xp_after <= xp_before:
		return
	var tw: Tween = create_tween()
	tw.tween_method(_apply_bar_flight.bind(xp_before, xp_after), 0.0, 1.0, 1.0)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _apply_bar_flight(frac: float, from_t: int, to_t: int) -> void:
	if not is_instance_valid(_xp_bar) or not is_instance_valid(_xp_tally_lbl):
		return
	var total: int = int(roundf(lerpf(float(maxi(from_t, 0)), float(maxi(to_t, 0)), clampf(frac, 0.0, 1.0))))
	# INF-H03: derive the bar base from the level the *interpolated* total sits
	# in, never from the post-tween level. Using xp_total_for_level(lvl_after)
	# clamped `total - base` to 0 for the first half of every level-up, so the
	# bar only moved mid-tween and the tally read 0/N. At frac 0 this is the
	# pre-tween base by construction.
	var ss: Node = _autoload("SaveSystem")
	var lvl_now: int = 1
	var base: int = 0
	var need: int = ProgressionScript.level_up_xp()
	if (ss != null
			and ss.has_method("level_for_xp")
			and ss.has_method("xp_total_for_level")
			and ss.has_method("xp_threshold_for_level")):
		lvl_now = int(ss.call("level_for_xp", total))
		base = int(ss.call("xp_total_for_level", lvl_now))
		need = int(ss.call("xp_threshold_for_level", lvl_now))
	_xp_bar.set_ratio(clampf(float(total - base) / float(maxi(need, 1)), 0.0, 1.0))
	_xp_tally_lbl.text = "%d/%d" % [maxi(total - base, 0), maxi(need, 1)]


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _rebuild_unlocks(crossed: Dictionary) -> void:
	_clear(_unlocks_box)
	_unlocks_box.visible = false
	if not bool(crossed.get("up", false)) or _catalog == null:
		return
	var before: int = int(crossed.get("before", 1))
	var after: int = int(crossed.get("after", 1))
	var rows: Array[Dictionary] = []
	var entries_v: Variant = _catalog.entries()
	if entries_v is Array:
		for entry_v: Variant in (entries_v as Array):
			if not (entry_v is Dictionary):
				continue
			var entry: Dictionary = entry_v as Dictionary
			var need: int = CatalogScript.requires_level(entry)
			if need > before and need <= after:
				rows.append(entry)
	if rows.is_empty():
		return
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return CatalogScript.requires_level(a) < CatalogScript.requires_level(b))
	var header: String = UIStringsScript.st_text("ST_Screens", "Screen.PostMatch.Unlocks", "")
	if header != "":
		_unlocks_box.add_child(ThemeScript.section_header(header, ThemeScript.PX_SESSION + 2))
	for entry: Dictionary in rows:
		var title: String = CatalogScript.title_of(entry)
		var description: String = CatalogScript.description_of(entry)
		if title != "":
			_unlocks_box.add_child(_line(title, ThemeScript.TEAL_TITLE, ThemeScript.PX_SESSION, ThemeScript.font_serif()))
		if description != "":
			_unlocks_box.add_child(_line(description, ThemeScript.TEAL_MUTED, ThemeScript.PX_TINY + 4, ThemeScript.font_sans()))
	_unlocks_box.visible = true


# --- authored values -------------------------------------------------------


## The five authored breakdown rows. A captured run records no contract and
## therefore earns no XP (mission_controller records only on escape), so it
## shows the three authored "Unsuccessful" rows at +0 and nothing else; the
## time weight and the difficulty multiplier are only meaningful when won.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _xp_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var detail_nc: Dictionary = _last_award()
	# #346: a No Contract (free-play) getaway IS credited — the save records
	# reason=credited + no_contract=true with the earned components
	# (KF104–KF105). Show the earned rows from the saved award with the No
	# Contract label. Cleanout / side-mission no-credit runs (awarded=0 or a
	# non-credited reason) keep the zero rows below.
	var credited_no_contract: bool = _won and not _credits_contract() \
		and bool(detail_nc.get("no_contract", false)) \
		and str(detail_nc.get("reason", "")) == "credited" \
		and int(detail_nc.get("awarded", 0)) > 0
	# A cleanout win banks the haul but earns no campaign credit: the screen
	# must not claim the Contract/Mission/Extraction XP weights were awarded.
	if (not _won or not _credits_contract()) and not credited_no_contract:
		var contract_label: String = ""
		if not _credits_contract() or bool(detail_nc.get("no_contract", false)):
			contract_label = UIStringsScript.st_text(
				"ST_PostMatch",
				"XP.Breakdown.Contract.NoContract",
				"",
			)
		if contract_label == "":
			contract_label = UIStringsScript.st_text(
				"ST_PostMatch",
				"XP.Breakdown.Contract.Unsuccessful",
				"",
			)
		rows.append({ "label": contract_label, "value": "+0" })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Mission.Unsuccessful", ""), "value": "+0" })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Extraction.Unsuccessful", ""), "value": "+0" })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Major", ""), "value": "+0" })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Minor", ""), "value": "+0" })
		# W2-T04: the Matchmaking row is the escape-order ranking bonus.
		# Solo / uncredited runs fail closed to a blank cell (KF105); only a
		# credited co-op run whose banked award carries placement 0..3
		# renders its +N from the save record, never recomputed here.
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Matchmaking", ""), "value": _escape_order_text(detail_nc) })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Coop", ""), "value": "" })
		return rows
	var gs: Node = _autoload("GameState")
	var minutes: float = maxf(_node_float(gs, "elapsed_sec", 0.0), 0.0) / 60.0
	var difficulty: int = _node_int(gs, "difficulty", 1)
	var mult: float = ProgressionScript.difficulty_xp_multiplier(difficulty)
	var detail: Dictionary = _last_award()
	if not detail.is_empty() and str(detail.get("reason", "")) == "credited":
		var dmult: float = float(detail.get("difficulty_mult", mult))
		var loot_d: Dictionary = _detail_loot(detail)
		# #346: a credited No Contract getaway renders the earned rows with
		# the No Contract label instead of the Successful contract label.
		var no_contract_run: bool = not _credits_contract() or bool(detail.get("no_contract", false))
		var contract_label_c: String = UIStringsScript.st_text(
			"ST_PostMatch",
			"XP.Breakdown.Contract.NoContract",
			"",
		) if no_contract_run else ""
		if contract_label_c == "":
			contract_label_c = UIStringsScript.st_text(
				"ST_PostMatch",
				"XP.Breakdown.Contract.Successful",
				"",
			)
		rows.append({ "label": contract_label_c, "value": "+" + _money(int(detail.get("contract_xp", ProgressionScript.xp_award("contracts")))) })
		if _mission_success:
			rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Mission.Successful", ""), "value": "+" + _money(int(detail.get("mission_xp", ProgressionScript.xp_award("mission")))) })
		else:
			rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Mission.Unsuccessful", ""), "value": "+0" })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Extraction.Successful", ""), "value": "+" + _money(int(detail.get("extraction_xp", ProgressionScript.xp_award("win")))) })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Time", ""), "value": "+" + _money(int(detail.get("time_xp", ProgressionScript.xp_award("time", { "minutes": minutes })))) })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Difficulty", ""), "value": "×" + _mult_text(dmult), "multiplier": true })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Major", ""), "value": "+" + _money(int(loot_d.get("major", 0))) })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Minor", ""), "value": "+" + _money(int(loot_d.get("minor", 0))) })
		# W2-T04: Matchmaking = escape-order bonus credited by the save
		# (placement 0..3 -> 100/50/25/15); blank below 0 or without a
		# credited record. _escape_order_text never recomputes the curve.
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Matchmaking", ""), "value": _escape_order_text(detail) })
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Coop", ""), "value": _bonus_text(int(detail.get("coop_bonus", 0))) })
		return rows
	rows.append({"label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Contract.Successful", ""),
		"value": "+" + _money(ProgressionScript.xp_award("contracts"))})
	if _mission_success:
		rows.append({"label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Mission.Successful", ""),
			"value": "+" + _money(ProgressionScript.xp_award("mission"))})
	else:
		rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Mission.Unsuccessful", ""), "value": "+0" })
	rows.append({"label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Extraction.Successful", ""),
		"value": "+" + _money(ProgressionScript.xp_award("win"))})
	rows.append({"label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Time", ""),
		"value": "+" + _money(ProgressionScript.xp_award("time", { "minutes": minutes }))})
	rows.append({"label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Difficulty", ""),
		"value": "×" + _mult_text(mult), "multiplier": true})
	var loot: Dictionary = _loot_counts()
	rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Major", ""), "value": "+" + _money(int(loot.get("major", 0))) })
	rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Loot.Minor", ""), "value": "+" + _money(int(loot.get("minor", 0))) })
	rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Matchmaking", ""), "value": "" })
	rows.append({ "label": UIStringsScript.st_text("ST_PostMatch", "XP.Breakdown.Coop", ""), "value": "" })
	return rows


## Lane B2 (#335): the SaveSystem breakdown record ({} when unmeasured).
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _last_award() -> Dictionary:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("last_xp_award_detail"):
		var value: Variant = ss.call("last_xp_award_detail")
		if value is Dictionary:
			return value as Dictionary
	return {}


## Lane B2 (#335): KF105 renders absent bonuses as blank cells, not +0.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _bonus_text(value: int) -> String:
	return ("+" + _money(value)) if value > 0 else ""


## W2-T04: the Matchmaking XP row renders the escape-order ranking bonus
## the save credited (BPUI_PostMatchRackup EscapeOrderPlacement ->
## SaveSystem matchmaking_bonus). Steam source: UCurveFloat
## /Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus
## (extracted/json/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json).
## Fail-closed: blank (KF105 cell) unless the credited award carries a
## placement in 0..3 AND a positive bonus; never recomputes the curve.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _escape_order_text(detail: Dictionary) -> String:
	var placement_v: Variant = detail.get("escape_order_placement", -1)
	if not (placement_v is int or placement_v is float):
		return ""
	var placement: int = int(placement_v)
	if placement < 0 or placement > 3:
		return ""
	return _bonus_text(int(detail.get("matchmaking_bonus", 0)))


## Lane B2 (#335): loot-tier XP preferring the breakdown record, falling back
## to the banked payout's carried entries (quest relics excluded).
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _detail_loot(detail: Dictionary) -> Dictionary:
	var major_d: Variant = detail.get("major_loot", null)
	var minor_d: Variant = detail.get("minor_loot", null)
	if major_d is Dictionary and minor_d is Dictionary:
		return {
			"major": int((major_d as Dictionary).get("xp", 0)),
			"minor": int((minor_d as Dictionary).get("xp", 0)),
		}
	return _loot_counts()


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _loot_counts() -> Dictionary:
	var major: int = 0
	var minor: int = 0
	for entry_v: Variant in _carried_entries():
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		if bool(entry.get("is_quest_item", false)):
			continue
		if str(entry.get("tier", "")) == "major":
			major += 1
		elif str(entry.get("tier", "")) == "minor":
			minor += 1
	return {
		"major": ProgressionScript.xp_award("major_loot", { "count": major }),
		"minor": ProgressionScript.xp_award("minor_loot", { "count": minor }),
	}


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _carried_entries() -> Array:
	var payout: Dictionary = _payout()
	var carried_v: Variant = payout.get("carried", [])
	if carried_v is Array:
		return (carried_v as Array).duplicate()
	return []


## Lane B2 (#335, KF104): authored mission outcome row for Page 1
## (PostMatch.Mission.<Map>.<Type>.<Result>), mirroring the HUD result panel.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _mission_outcome_line() -> String:
	var gs: Node = _autoload("GameState")
	var map_id: String = str(_info.get("map_id", ""))
	if map_id == "" and gs != null:
		map_id = str(gs.get("active_map_id"))
	var map_tag: String = ""
	match map_id:
		"guildhall":
			map_tag = "GuildHall"
		"old_manor":
			map_tag = "OldManor"
	if map_tag == "":
		return ""
	var mission: String = str(_info.get("mission_id", _info.get("mission", "")))
	if mission == "" and gs != null:
		mission = str(gs.get("active_mission_id"))
	var type_tag: String = ""
	for candidate: String in ["LootTheRoom", "VaultHeist", "SetCollection", "FTUE"]:
		if mission.find(candidate) >= 0:
			type_tag = candidate
			break
	if type_tag == "":
		return ""
	var key: String = "PostMatch.Mission.%s.%s.%s" % [
		map_tag,
		type_tag,
		"Success" if _mission_success else "Failure",
	]
	return UIStringsScript.st_text("ST_PostMatch", key, "")


## Difficulty-multiplied base the save actually awards (record_contract_complete).
## A cleanout/free-play run earns 0: the save refuses the credit, so the screen
## must not project an award. C2-02-02: retained only as a test seam for the
## #380 loot-inclusive pricing pin — the FTUE row no longer derives from it.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _expected_xp() -> int:
	if not _won or not _credits_contract():
		return 0
	var gs: Node = _autoload("GameState")
	var minutes: float = maxf(_node_float(gs, "elapsed_sec", 0.0), 0.0) / 60.0
	# #380: record_contract_complete prices loot_xp (major+minor) inside the
	# difficulty-multiplied base; mirror it exactly or the remainder reads as
	# a bogus Finished Tutorial row on every non-FTUE loot win.
	var detail: Dictionary = _last_award()
	var loot_d: Dictionary = _detail_loot(detail)
	var loot_xp: int = int(loot_d.get("major", 0)) + int(loot_d.get("minor", 0))
	var base: int = ProgressionScript.xp_award("contracts") \
		+ ProgressionScript.xp_award("mission") \
		+ ProgressionScript.xp_award("win") \
		+ ProgressionScript.xp_award("time", { "minutes": minutes }) \
		+ loot_xp
	var difficulty: int = _node_int(gs, "difficulty", 1)
	var expected: int = int(roundf(float(base) * ProgressionScript.difficulty_xp_multiplier(difficulty)))
	# The save also credits the co-op bonus on top of the multiplied base;
	# include the recorded bonus so a co-op win never reads as FTUE either.
	if str(detail.get("reason", "")) == "credited":
		expected += int(detail.get("coop_bonus", 0))
	return expected


## Authored PostMatch.Contract.<order>.<Result> row ("Contract: Success"), using
## the payout record first because mission_controller banks before showing this
## screen; `info` and GameState are only fallbacks. A cleanout/free-play run
## never records the hosting contract, so no contract row is shown.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _contract_outcome_line() -> String:
	if not _credits_contract():
		return ""
	var order: int = _contract_order()
	if order <= 0:
		return ""
	var key: String = "PostMatch.Contract.%d.%s" % [
		order,
		"Success" if _mission_success else "Failure",
	]
	var row: String = UIStringsScript.st_text("ST_PostMatch", key, "")
	if row == "":
		return ""
	var head: String = UIStringsScript.st_text("ST_PostMatch", "PostMatch.Contract", "")
	if head == "":
		return row
	return "%s: %s" % [head, row]


# --- authored feedback tip (T09-04) -----------------------------------------
#
# Steam: TATPostMatchFeedbackTipDataAsset (DA_PostMatchFeedbackTips,
# /Game/UI/PostMatch/DA_PostMatchFeedbackTips) — shipped tips parsed by
# tools/parse_post_match_tips.py into TIPS_PATH. The shipped asset authors
# exactly one tip (S_ToolAbility_Mask_BreakInvisibility sprite + the
# "Thick as Thieves is a game of stealth..." SourceString, key
# 21A42C9E4DCDC15E56842D95CDCD7225); no other tip is ever invented here.


## Steam: TATPostMatchFeedbackTipDataAsset — read TIPS_PATH once. Fail-closed:
## a missing payload, a non-present status, or a blank SourceString yields no
## tip rows, and the tip line simply stays hidden.
## Steam: DA_PostMatchFeedbackTips via generated post_match_tips.json
## (extracted/json/UI/PostMatch/DA_PostMatchFeedbackTips.json; tools/parse_post_match_tips.py) —
## sprite carried not rendered
func _load_tips() -> void:
	if _tips_loaded:
		return
	_tips_loaded = true
	_tips = []
	if not FileAccess.file_exists(TIPS_PATH):
		return
	var f: FileAccess = FileAccess.open(TIPS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var doc: Dictionary = parsed as Dictionary
	if str(doc.get("status", "")) != "payload_present":
		return
	var rows_v: Variant = doc.get("tips", [])
	if not (rows_v is Array):
		return
	for row_v: Variant in (rows_v as Array):
		if row_v is Dictionary and str((row_v as Dictionary).get("text_source", "")) != "":
			_tips.append(row_v)


## Steam: TATPostMatchFeedbackTipDataAsset — rotation index: banked-match
## count from the save's applied-match ledger (advances once per banked
## match), falling back to the payout match_id hash, then 0. Display-only:
## the index never feeds any payout or XP path.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _match_index() -> int:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_applied_match_ids"):
		var ids_v: Variant = ss.call("get_applied_match_ids")
		if ids_v is Array:
			return maxi((ids_v as Array).size(), 0)
	var match_id: String = str(_payout().get("match_id", ""))
	if match_id != "":
		return match_id.hash()
	return 0


## Steam: TATPostMatchFeedbackTipDataAsset — current tip row at
## match_index % tips.size() ({} when the payload carries no tips).
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _current_tip() -> Dictionary:
	if _tips.is_empty():
		return {}
	var idx: int = _match_index() % _tips.size()
	var row_v: Variant = _tips[idx]
	return row_v as Dictionary if row_v is Dictionary else {}


## Steam: TATPostMatchFeedbackTipDataAsset — the authored tip text for the
## current rotation slot ("" when no tip row exists). Test seam.
## Steam: DA_PostMatchFeedbackTips 1 tip
## (extracted/json/UI/PostMatch/DA_PostMatchFeedbackTips.json); UTATPostMatchFeedbackTipDataAsset
## SelectFeedbackTip (TAT.hpp:11599) — rotation port presentation
func current_tip_text() -> String:
	if _tip_lbl != null and _tip_lbl.text != "":
		return _tip_lbl.text
	return UIStringsScript.t(str(_current_tip().get("text_source", "")))


## Steam: TATPostMatchFeedbackTipDataAsset — paint the rotated tip on Page 1.
func _refresh_tip() -> void:
	if _tip_lbl == null:
		return
	var text: String = UIStringsScript.t(str(_current_tip().get("text_source", "")))
	_tip_lbl.text = text
	_tip_lbl.visible = text != ""


# --- data access -----------------------------------------------------------


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _payout() -> Dictionary:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_last_match"):
		var value: Variant = ss.call("get_last_match")
		if value is Dictionary:
			var payout: Dictionary = value as Dictionary
			if str(payout.get("match_id", "")) != "":
				return payout
	# C2-02-01 (UIH-05): no banked record, no payout dict. UE
	# FMatchPersistentData (TAT.hpp:85-94) carries Original/Kept/MoneyTaken as
	# three distinct persisted fields; fabricating all three from the caller's
	# _score displayed a never-banked haul as if it had been banked.
	return {}


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _level_progress() -> Dictionary:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_level_progress"):
		var value: Variant = ss.call("get_level_progress")
		if value is Dictionary:
			return value as Dictionary
	return { "level": 1, "xp_in_level": 0, "xp_needed": ProgressionScript.level_up_xp() }


## Levels crossed by the measured award: the save already holds the post-match
## XP, so subtracting the award reconstructs the pre-match level exactly.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _crossed_levels() -> Dictionary:
	if _xp_awarded < 0:
		return {}
	var ss: Node = _autoload("SaveSystem")
	if ss == null or not ss.has_method("level_for_xp") or not ss.has_method("xp_total_for_level"):
		return {}
	var level_after: int = int(_level_progress().get("level", 1))
	var in_level: int = int(_level_progress().get("xp_in_level", 0))
	var xp_after: int = int(ss.call("xp_total_for_level", level_after)) + in_level
	var xp_before: int = maxi(xp_after - _xp_awarded, 0)
	var level_before: int = int(ss.call("level_for_xp", xp_before))
	return { "before": level_before, "after": level_after, "up": level_after > level_before }


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _contract_order() -> int:
	var payout: Dictionary = _payout()
	var order: int = int(payout.get("contract_order", 0))
	if order <= 0:
		order = int(_info.get("order", _info.get("contract_order", 0)))
	if order <= 0:
		order = _node_int(_autoload("GameState"), "active_contract_order", 0)
	return order


## Single campaign-credit gate shared with the save/mission layer. True for a
## normal contract deploy; false for free play and a first-class Cleanout, so
## those screens show neither a contract outcome row nor a successful XP
## breakdown. A bare SceneTree with no GameState keeps the legacy rows.
## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _credits_contract() -> bool:
	var gs: Node = _autoload("GameState")
	if gs != null and gs.has_method("run_credits_contract"):
		return bool(gs.call("run_credits_contract"))
	return true


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _currency() -> int:
	var ss: Node = _autoload("SaveSystem")
	if ss != null and ss.has_method("get_currency"):
		return int(ss.call("get_currency"))
	return 0


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _autoload(node_name: String) -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null(node_name)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _node_int(node: Node, property: String, fallback: int) -> int:
	if node == null:
		return fallback
	var value: Variant = node.get(property)
	if value is int:
		return int(value)
	if value is float:
		return int(value)
	return fallback


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _node_float(node: Node, property: String, fallback: float) -> float:
	if node == null:
		return fallback
	var value: Variant = node.get(property)
	if value is float:
		return float(value)
	if value is int:
		return float(value)
	return fallback


# --- small UI helpers ------------------------------------------------------


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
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


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _line(text: String, color: Color, font_size: int, font: Font) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_apply_font(label, font)
	return label


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _apply_font(control: Control, font: Font) -> void:
	if control != null and font != null:
		control.add_theme_font_override("font", font)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _clear(box: VBoxContainer) -> void:
	if box == null:
		return
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _money(value: int) -> String:
	var gs: Node = _autoload("GameState")
	if gs != null and gs.has_method("format_thousands"):
		return str(gs.call("format_thousands", value))
	return str(value)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _mult_text(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return "%.1f" % value


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _on_continue_pressed() -> void:
	_play_ui("click")
	# W10-A INV-1a.2 (standalone) / INV-1a.6 (HUD-owned): emit first so the owner
	# (hud.gd `_on_post_match_continue`) sees the press, then close this screen so
	# a PostMatchUI opened without a HUD consumer still leaves the rack-up. The
	# Den transition stays with the result panel's own Continue
	# (`_result_continue_btn` -> `_continue_to_den()`); this button never changes
	# scene.
	continue_requested.emit()
	_close(false)


## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
func _play_ui(cue: String) -> void:
	var am: Node = _autoload("AudioManager")
	if am != null and am.has_method("play_ui"):
		am.call("play_ui", cue)


## Slanted KF07 XP bar: teal fill in a parchment-boat frame, copied from
## `LedgerUI.XpBar` (game/src/ui/ledger_ui.gd:34-73) so the Journal and the
## post-match level block read as one widget. Canvas-only, no GPU cost.
class XpBar extends Control:
	const SKEW: float = 9.0


	var ratio: float = 0.0


	var fill_color: Color = Color(0.30, 0.75, 0.72)


	var bg_color: Color = Color(0.045, 0.09, 0.11, 0.95)


	var border_color: Color = Color(0.72, 0.86, 0.86, 0.92)


	## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()


	## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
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


	## Port-only: post-match glue (rack-up/XP/tip anchored at open_result)
	func set_ratio(value: float) -> void:
		var next: float = clampf(value, 0.0, 1.0)
		if is_equal_approx(next, ratio):
			return
		ratio = next
		queue_redraw()
