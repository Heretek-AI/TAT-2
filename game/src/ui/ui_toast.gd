class_name UIToast
extends Control
## Authored HUD toast widget (W9-P3-C4).
##
## The shipped loot pickup is a toast, not a world-space label:
## `extracted/json/UI/HUD/BPUI_ToastWidget.json` is a `Border Border_255` whose
## Background is the UI material `M_UI_Smoke` (MaterialDomain MD_UI,
## BlendMode BLEND_TranslucentGreyTransmittance, global params CornerRadius /
## Power — it is a rounded translucent smoke panel, no texture ships), a
## `CommonTextBlock ToastText`, an `Image MessageIcon` and a `SizeBox` icon well,
## with the animations `Show` and `EyeCatchingShow`.
## `BPUI_ToastContainerWidget` stacks them in a `VerticalBox`.
## The loot row itself is `DT_ToastConfig.NewRow_12` (icon
## `S_LootItem_Artifact_Chalice`, sound `Play_ToastSystem_LootDeposited_Message_FlyIn`)
## with the authored text `ST_Toasts.MajorLootTaken` =
## "{PlayerName} took the {MajorLootName}!" (C5-03, RE-L-09).
##
## This is the port reconstruction: a rounded smoke-style panel (StyleBoxFlat;
## the authored material is not convertible, so the label says so), the authored
## icon when a decoded sprite exists, the authored template with the live
## player/loot names, and the two authored animations as Tweens. The local
## player's name is `GameState.player_display_name()` ("The Spider" /
## "The Chameleon", localised).

const ST_TOASTS: String = "ST_Toasts"
## Authored major-loot indicator glyph. Counted fallback for the Dropped row
## (NewRow_13) and whenever a row's atlas sheet is missing on disk; never
## silent. The Taken row's authored PaperSprite (S_LootItem_Artifact_Chalice)
## is decoded below (CHALICE_REGION) and preferred when its sheet loads.
const MAJOR_LOOT_ICON: String = "res://assets/ue/Raw/Art/UI/Icons/T_Glyph_MajorLoot.png"
## Authored stash glyph for the Deposited row (DT_ToastConfig NewRow_0,
## Toast.Type.Gameplay.Loot.Deposited, DefaultIcon S_Glyph_Stash — decoded on
## disk, so this is the authored icon, not a substitution).
const STASH_ICON: String = "res://assets/ue/Raw/Art/UI/Icons/T_Glyph_Stash.png"
## Authored atlas-cropped PaperSprites (02-77/78/79/84/87). Regions are
## transcribed from the extracted sprites' BakedSourceUV (origin) +
## BakedSourceDimension (size) on their BakedSourceTexture sheets under
## extracted/json/Art/UI/Icons/; sheets live on disk under
## game/assets/ue/Raw/Art/UI/Icons/. `_atlas_icon()` returns null when a
## sheet is missing, and callers fall back to the glyphs above.
const LULLABY_SHEET: String = "res://assets/ue/Raw/Art/UI/Icons/T_Icon_AbilitySheet.png"
## S_ToolAbility_Lullaby: BakedSourceUV (0,1540), dimension 220x220 (not the
## usual 128 cell — read from extracted/json/Art/UI/Icons/S_ToolAbility_Lullaby.json).
const LULLABY_REGION: Rect2 = Rect2(0, 1540, 220, 220)
const VAULT_SHEET: String = "res://assets/ue/Raw/Art/UI/Icons/CompassIcons/T_MapAndCompassIcons_spriteSheet.png"
## S_glyph_Vault: BakedSourceUV (1024,0), dimension 256x256 on
## T_MapAndCompassIcons_spriteSheet (S_glyph_Vault.json). Shared by the
## Objective row (NewRow_4) and the VaultOpened row (NewRow_19).
const VAULT_REGION: Rect2 = Rect2(1024, 0, 256, 256)
const RECALL_STONE_SHEET: String = "res://assets/ue/Raw/Art/UI/Icons/T_Icon_Abilities.png"
## S_Gear_RecallStone: BakedSourceUV (1280,0), dimension 256x256 on
## T_Icon_Abilities (S_Gear_RecallStone.json).
const RECALL_STONE_REGION: Rect2 = Rect2(1280, 0, 256, 256)
const LOOT_SHEET: String = "res://assets/ue/Raw/Art/UI/Icons/T_Icon_Loot.png"
## S_LootItem_Artifact_Chalice: BakedSourceUV (1024,768), dimension 256x256
## on T_Icon_Loot (S_LootItem_Artifact_Chalice.json).
const CHALICE_REGION: Rect2 = Rect2(1024, 768, 256, 256)
## Per-row authored cues (DT_ToastConfig SoundEffect, 02-81; the dead
## LOOT_SOUND const is deleted). A5-15: `AudioManager.play_ui` routes an
## authored `Play_*` event name through the audio_events.json join
## (fire_event) and refuses unknown names instead of substituting ui_click;
## the vault stinger is a music event and goes through play_music_event.
const CUE_LOOT_TAKEN: String = "Play_ToastSystem_LootDeposited_Message_FlyIn" ## NewRow_12 Loot.Taken
const CUE_GENERIC: String = "Play_ToastSystem_Generic_Message_FlyIn" ## NewRow_0 Loot.Deposited, NewRow_13 Loot.Dropped
const CUE_KNOCKOUT_GUARD: String = "Play_ToastSystem_Knockout_ByNPC_Message_FlyIn" ## NewRow_7 Knockout.ByGuard
const CUE_OBJECTIVE: String = "Play_ToastSystem_LootDeposited_Message_FlyIn" ## NewRow_4 Quest.Objective
const CUE_RESPAWNED: String = "Play_ToastSystem_RespawnTotem_Player_Message_FlyIn" ## NewRow_16 Respawn
const CUE_VAULT_OPENED: String = "Play_Mus_Stinger_Treasure_Reveal_Generic" ## NewRow_19 Cooperation.VaultOpened (music stinger)
const TOAST_WIDTH: float = 560.0
const TOAST_MARGIN_TOP: float = 118.0
const HOLD_SECONDS: float = 3.6
const SHOW_SECONDS: float = 0.22
const MAX_VISIBLE: int = 4
## H-C05.4 (KF053/KF100): one KO emits the knocked-out row + one row per
## dropped entry (LootInventory.SLOTS = 12) + an optional objective revert, so
## a single KO payload is up to 14 rows. Freeing the oldest live row at
## MAX_VISIBLE would evict the knocked-out row and the first dropped rows
## before the player can read them. Extra rows wait in this bounded queue and
## enter the live stack as older rows retire; overflow only ever drops rows
## queued *after* the visible window is full, never a live row.
const MAX_QUEUED: int = 20

var _stack: VBoxContainer
var _live: Array[Control] = []
var _queue: Array[Dictionary] = []
var _shown: int = 0
var _icon_fallback: int = 0
var _sheet_cache: Dictionary = {}


## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func _ready() -> void:
	name = "ToastStack"
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -TOAST_WIDTH * 0.5
	offset_right = TOAST_WIDTH * 0.5
	offset_top = TOAST_MARGIN_TOP
	offset_bottom = TOAST_MARGIN_TOP + 400.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stack = VBoxContainer.new()
	_stack.name = "ToastContainer"
	_stack.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_stack.add_theme_constant_override("separation", 8)
	_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stack)


## The authored local pickup line: `Toasts.MajorLootTaken`.
## Steam: ST_Toasts MajorLootTaken (extracted/json/StringTables/ST_Toasts.json); DT_ToastConfig
## (extracted/json/UI/Toasts/DT_ToastConfig.json)
static func major_loot_text(player_name: String, loot_name: String) -> String:
	return UIStrings.st_template(ST_TOASTS, "MajorLootTaken",
		"{PlayerName} took the {MajorLootName}!",
		{ "PlayerName": player_name, "MajorLootName": loot_name })


## The authored stash line: `Toasts.DepositedMajorLoot_Local`.
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json); DT_ToastConfig
## (extracted/json/UI/Toasts/DT_ToastConfig.json)
static func stashed_text(loot_name: String) -> String:
	return UIStrings.st_template(ST_TOASTS, "DepositedMajorLoot_Local",
		"You stashed the {MajorLootName}!", { "MajorLootName": loot_name })


## Lane B2 (#335, KF083): the authored stash VALUE line: `ST_Toasts.StashValueChanged`.
## Wave2 Lane E D10: no pound prefixes (Steam prints bare values here).
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json)
static func stash_value_changed_text(delta_value: int, total_value: int) -> String:
	return UIStrings.st_template(
		"ST_Toasts",
		"StashValueChanged",
		"{StashDelta} worth of loot added to the stash (now {StashTotal})",
		{ "StashDelta": _thousands(delta_value), "StashTotal": _thousands(total_value) },
	)


## Lane B2 (#335): thousands grouping for the stash value line. Local copy of
## the GameState.format_thousands algorithm so this static text helper stays
## usable without an autoload (headless/standalone toast tests).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
static func _thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	var seen: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		seen += 1
		if seen % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out


## Authored drop line: `ST_Toasts.MajorLootDropped` (`{PlayerName} dropped the {MajorLootName}!`).
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json); DT_ToastConfig NewRow_13
static func dropped_text(player_name: String, loot_name: String) -> String:
	return UIStrings.st_template(
		"ST_Toasts",
		"MajorLootDropped",
		"{PlayerName} dropped the {MajorLootName}!",
		{ "PlayerName": player_name, "MajorLootName": loot_name },
	)


## Authored objective revert line: `ST_Toasts.QuestObjectiveUncomplete`.
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json)
static func objective_reverted_text() -> String:
	return UIStrings.st_text(
		"ST_Toasts",
		"QuestObjectiveUncomplete",
		"Quest objective is no longer complete.",
	)


## Authored KO line: `ST_Toasts.PlayerKnockedOutByGuard` (`{PlayerName} was knocked out by the
## guards`).
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json)
static func knocked_out_text(player_name: String) -> String:
	return UIStrings.st_template(
		"ST_Toasts",
		"PlayerKnockedOutByGuard",
		"{PlayerName} was knocked out by the guards",
		{ "PlayerName": player_name },
	)


## Authored respawned line: `ST_Toasts.PlayerRespawned` (`{PlayerName} has respawned`).
## Steam: ST_Toasts (extracted/json/StringTables/ST_Toasts.json)
static func respawned_text(player_name: String) -> String:
	return UIStrings.st_template(
		"ST_Toasts",
		"PlayerRespawned",
		"{PlayerName} has respawned",
		{ "PlayerName": player_name },
	)


## Show the authored major-loot toast for the local player (02-87, DT row
## NewRow_12 Loot.Taken). `icon_res` is the authored per-item icon when a
## decoded PNG exists; empty decodes the row's S_LootItem_Artifact_Chalice
## atlas cell (CHALICE_REGION) and keeps the counted MAJOR_LOOT_ICON glyph
## substitution only when that sheet is missing/unloaded.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_major_loot(loot_name: String, icon_res: String = "") -> Dictionary:
	var player: String = "The Spider"
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("player_display_name"):
		player = str(gs.call("player_display_name"))
	var atlas: Texture2D = _atlas_icon(LOOT_SHEET, CHALICE_REGION) if icon_res == "" else null
	return show_text(
		major_loot_text(player, loot_name),
		icon_res,
		false,
		"MajorLootTaken",
		HOLD_SECONDS,
		atlas,
		CUE_LOOT_TAKEN,
	)


## Show the authored stash toast for a deposited major item (#137).
## DT_ToastConfig NewRow_0 is Toast.Type.Gameplay.Loot.Deposited; the template
## is ST_Toasts.DepositedMajorLoot_Local and the row icon is the authored
## S_Glyph_Stash (STASH_ICON), used unless the caller passes an exact icon.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_stashed_loot(loot_name: String, icon_res: String = "") -> Dictionary:
	var icon: String = icon_res if icon_res != "" else STASH_ICON
	return show_text(
		stashed_text(loot_name),
		icon,
		false,
		"DepositedMajorLoot_Local",
		HOLD_SECONDS,
		null,
		CUE_GENERIC,
	)


## Lane B2 (#335, KF083): show the authored stash VALUE toast (StashValueChanged).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_stash_value_changed(
	delta_value: int,
	total_value: int,
	duration_s: float = 4.0,
) -> Dictionary:
	# #389: duration_s is honored -- it rides the queue entry into _play_show.
	return show_text(
		stash_value_changed_text(delta_value, total_value),
		STASH_ICON,
		false,
		"StashValueChanged",
		duration_s,
	)


## Steam knockout loop (SF-01, #333): toast one dropped entry (KF100).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_dropped_loot(player_name: String, loot_name: String) -> Dictionary:
	# NewRow_13 Loot.Dropped icon stays the counted MAJOR_LOOT_ICON glyph
	# (this helper's row icon is undecoded); the row cue is wired (02-81).
	return show_text(
		dropped_text(player_name, loot_name),
		MAJOR_LOOT_ICON,
		true,
		"MajorLootDropped",
		HOLD_SECONDS,
		null,
		CUE_GENERIC,
	)


## Steam knockout loop (SF-01, #333): toast the objective revert (KF100).
## 02-78: DT NewRow_4 DefaultIcon S_glyph_Vault (VAULT_REGION atlas).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_objective_reverted() -> Dictionary:
	return show_text(
		objective_reverted_text(),
		"",
		true,
		"QuestObjectiveUncomplete",
		HOLD_SECONDS,
		_atlas_icon(VAULT_SHEET, VAULT_REGION),
		CUE_OBJECTIVE,
	)


## Steam knockout loop (SF-01, #333): KO + respawned toasts (KF053/KF056).
## 02-77: DT NewRow_7 DefaultIcon S_ToolAbility_Lullaby (LULLABY_REGION atlas).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_knocked_out(player_name: String) -> Dictionary:
	return show_text(
		knocked_out_text(player_name),
		"",
		true,
		"PlayerKnockedOutByGuard",
		HOLD_SECONDS,
		_atlas_icon(LULLABY_SHEET, LULLABY_REGION),
		CUE_KNOCKOUT_GUARD,
	)


## 02-79: DT NewRow_16 DefaultIcon S_Gear_RecallStone (RECALL_STONE_REGION atlas).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_respawned(player_name: String) -> Dictionary:
	return show_text(
		respawned_text(player_name),
		"",
		false,
		"PlayerRespawned",
		HOLD_SECONDS,
		_atlas_icon(RECALL_STONE_SHEET, RECALL_STONE_REGION),
		CUE_RESPAWNED,
	)


## 02-84: DT NewRow_19 Cooperation.VaultOpened — S_glyph_Vault icon plus
## the authored music stinger (CUE_VAULT_OPENED). No cooldown timer is
## implemented (02-83 terminal-unverified: every row is NoCooldown; decode
## the toast-container graph before porting the 1200s timer). The hud.gd
## vault row calls this helper when it lands; until then the text is the
## caller's authored/loc line or the port's vault line.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_vault_opened(text: String = "") -> Dictionary:
	var line: String = text if text != "" else UIStrings.loc("You opened the vault!")
	return show_text(
		line,
		"",
		false,
		"VaultOpened",
		HOLD_SECONDS,
		_atlas_icon(VAULT_SHEET, VAULT_REGION),
		CUE_VAULT_OPENED,
	)


## Cropped authored PaperSprite cell from an on-disk sheet (02-77/78/79/87),
## following the input_glyphs.gd atlas pattern: ResourceLoader.exists guard,
## sheet cached, null when the sheet is missing (callers fall back to a glyph).
## Steam: S_* PaperSprite BakedSourceUV (extracted/json/Art/UI/Icons/) — binding glue port-side
func _atlas_icon(sheet_path: String, region: Rect2) -> Texture2D:
	var sheet: Texture2D = _sheet_cache.get(sheet_path) as Texture2D
	if sheet == null:
		if not ResourceLoader.exists(sheet_path):
			return null
		sheet = ResourceLoader.load(sheet_path) as Texture2D
		if sheet == null:
			return null
		_sheet_cache[sheet_path] = sheet
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = region
	return atlas


## True when a live or queued panel already carries `key` (02-82 singleton).
## Steam: DT_ToastConfig SingletonToast semantics (extracted/json/UI/Toasts/DT_ToastConfig.json)
func _singleton_active(key: String) -> bool:
	for c: Control in _live:
		if is_instance_valid(c) and str(c.get_meta("singleton_key", "")) == key:
			return true
	for entry: Dictionary in _queue:
		var p: Control = entry.get("panel") as Control
		if is_instance_valid(p) and str(p.get_meta("singleton_key", "")) == key:
			return true
	return false


## Generic authored toast: text already localised by the caller.
## `icon_tex` (authored atlas crop) wins over `icon_res`; when neither loads
## the counted MAJOR_LOOT_ICON glyph is the fall-back. `cue` is the row's
## authored DT SoundEffect name passed to play_ui ("" keeps the legacy
## generic "toast" channel). `singleton_key` (02-82): when non-empty and a
## live/queued panel with the same key exists, the new row is suppressed
## (replace semantics are undecoded -- 02-83 is terminal-unverified; this
## port suppresses conservatively). No current typed helper is a singleton
## row (SingletonToast=true rows are FriendInvite / PartyInvite /
## Contract.Started / Contract.Completed / Pickpocket.Failure), so the
## mechanism is ready for the mission lane's Contract.Started wiring.
## No cooldown timers are implemented (02-83).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func show_text(
	text: String,
	icon_res: String = "",
	eye_catching: bool = false,
	authored_key: String = "MajorLootTaken",
	hold_s: float = HOLD_SECONDS,
	icon_tex: Texture2D = null,
	cue: String = "",
	singleton_key: String = "",
) -> Dictionary:
	if _stack == null:
		return { "shown": false }
	if singleton_key != "" and _singleton_active(singleton_key):
		return { "shown": false, "deduped": true }
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Toast_%d" % (_shown + 1)
	panel.add_theme_stylebox_override("panel", _smoke_style())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var icon_path: String = icon_res if icon_res != "" else MAJOR_LOOT_ICON
	var tex: Texture2D = icon_tex
	if tex == null and ResourceLoader.exists(icon_path):
		tex = ResourceLoader.load(icon_path) as Texture2D
	var icon_source: String = "none"
	if tex != null and icon_tex != null:
		icon_source = "authored"
	elif icon_path == MAJOR_LOOT_ICON:
		# Counted substitution: the generic authored major-loot glyph stands
		# in for a row PaperSprite that is not decoded / whose sheet is
		# missing (02-87 keeps _icon_fallback counting for this path).
		icon_source = "major_loot_glyph"
		if tex != null:
			_icon_fallback += 1
	elif tex != null:
		icon_source = "authored"
	icon_tex = tex
	if icon_tex != null:
		var well: PanelContainer = PanelContainer.new()
		var well_style: StyleBoxFlat = StyleBoxFlat.new()
		well_style.bg_color = Color(0.03, 0.06, 0.08, 0.55)
		well_style.set_corner_radius_all(3)
		well_style.set_content_margin_all(4)
		well.add_theme_stylebox_override("panel", well_style)
		var icon: TextureRect = TextureRect.new()
		icon.texture = icon_tex
		icon.custom_minimum_size = Vector2(34, 34)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		well.add_child(icon)
		row.add_child(well)
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", ArtNouveauTheme.TEAL_TEXT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	panel.visible = false
	_stack.add_child(panel)
	_shown += 1
	panel.set_meta("hold_s", hold_s)
	if singleton_key != "":
		panel.set_meta("singleton_key", singleton_key)
	_queue.append({ "panel": panel, "eye_catching": eye_catching, "hold_s": hold_s })
	while _queue.size() > MAX_QUEUED:
		# Overflow can only be a row queued after every live slot filled; drop
		# the oldest queued row (never a live row, so KO/first drop stay).
		var over: Dictionary = _queue.pop_front()
		var over_panel: Control = over.get("panel") as Control
		if is_instance_valid(over_panel):
			over_panel.queue_free()
	_fill_live()
	# Autoload identifiers are not resolvable when this script is `preload`ed by
	# a `--script` test (autoloads register after parse), so look the node up.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and cue != "":
		# A5-15: the authored DT cue is a Wwise event name; play_ui routes it
		# through the events join (ui_click is reachable only via the literal
		# "click" alias). The vault cue is an authored music stinger.
		if cue.begins_with("Play_Mus_") and am.has_method("play_music_event"):
			am.call("play_music_event", cue)
		elif am.has_method("play_ui"):
			am.call("play_ui", cue)
	return {
		"shown": true,
		"text": text,
		"icon": icon_source,
		"eye_catching": eye_catching,
		"authored_text": UIStrings.raw(ST_TOASTS, authored_key, ""),
	}


## Authored `Show` (fade + slide from the right) and `EyeCatchingShow` (a single
## scale pulse) as Tweens. The authored animations are UMG widget animations;
## their curves are not in the dump, so the timing below is the port's labelled
## reconstruction of the two states.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func _play_show(panel: Control, eye_catching: bool, hold_s: float = HOLD_SECONDS) -> void:
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var start_x: float = panel.position.x
	panel.position.x = start_x + 52.0
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "modulate:a", 1.0, SHOW_SECONDS)
	tw.tween_property(
		panel,
		"position:x",
		start_x,
		SHOW_SECONDS,
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(maxf(hold_s, 0.0))
	tw.chain().tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.chain().tween_callback(func() -> void: _retire(panel))
	if eye_catching:
		var pulse: Tween = create_tween()
		pulse.tween_property(panel, "scale", Vector2(1.06, 1.06), 0.12)
		pulse.tween_property(panel, "scale", Vector2.ONE, 0.16)


## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func _retire(panel: Control) -> void:
	if not is_instance_valid(panel):
		return
	_live.erase(panel)
	panel.queue_free()
	_fill_live()


## Promote queued rows into the visible window in arrival order. Rows beyond
## MAX_VISIBLE wait here instead of being freed (H-C05.4).
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func _fill_live() -> void:
	while _live.size() < MAX_VISIBLE and not _queue.is_empty():
		var entry: Dictionary = _queue.pop_front()
		var panel: Control = entry.get("panel") as Control
		if not is_instance_valid(panel):
			continue
		panel.visible = true
		_live.append(panel)
		_play_show(
			panel,
			bool(entry.get("eye_catching", false)),
			float(entry.get("hold_s", HOLD_SECONDS)),
		)


## Port reconstruction of `M_UI_Smoke`: a rounded translucent near-black panel
## (MD_UI / BLEND_TranslucentGreyTransmittance, CornerRadius + Power params).
## Steam: M_UI_Smoke material params (extracted/json/Art/UI/Materials/M_UI_Smoke.json) —
## StyleBoxFlat substitute port-side
func _smoke_style() -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(0.020, 0.035, 0.045, 0.88)
	s.border_color = Color(0.32, 0.62, 0.64, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s


## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func visible_toasts() -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in _live:
		if is_instance_valid(c):
			out.append(c)
	return out


## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func toast_texts() -> Array[String]:
	var out: Array[String] = []
	for c: Control in visible_toasts():
		for lbl: Node in c.find_children("*", "Label", true, false):
			out.append((lbl as Label).text)
	return out


## Rows waiting behind the visible window (H-C05.4), in arrival order.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func queued_texts() -> Array[String]:
	var out: Array[String] = []
	for entry: Dictionary in _queue:
		var panel: Control = entry.get("panel") as Control
		if not is_instance_valid(panel):
			continue
		for lbl: Node in panel.find_children("*", "Label", true, false):
			out.append((lbl as Label).text)
	return out


## Every row this stack has accepted and not yet freed, visible + queued.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func all_texts() -> Array[String]:
	var out: Array[String] = toast_texts()
	out.append_array(queued_texts())
	return out


## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func queued_count() -> int:
	return _queue.size()


## Diagnostics: how many toasts were shown and how many icons used the authored
## major-loot glyph instead of the row's PaperSprite.
## Port-only: toast reconstruction (hand-built VBox/Tweens;
## BPUI_ToastWidget/BPUI_ToastContainerWidget anchors cited at text accessors)
func stats() -> Dictionary:
	return {
		"shown": _shown,
		"live": _live.size(),
		"queued": _queue.size(),
		"icon_fallback": _icon_fallback,
	}
