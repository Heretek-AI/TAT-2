class_name InputGlyphs
extends RefCounted
## Single formatter for every printed key/prompt glyph (RE-H-06/07/14).
##
## The shipped build does not hardcode prompt text: `UOSEInputFunctionLibrary::
## GetKeyTextForInputAction()` resolves the *currently bound* key, `DT_InputKeysToGlyphs`
## (132 rows, normalised at `res://data/generated/tables/Art/UI/Icons/`) supplies the
## sprite, and `BPUI_InputActionIcon::_OnInputHardwareTypeChanged` re-renders the icon
## when the device changes. This class is the port equivalent: callers name an
## **action**, never a key, so a rebind or a device swap updates every label.
##
## Contract for T05-UI: replace hardcoded `[X]` labels with
##   InputGlyphs.bracket("interact")            -> "[F]" / "[X]"
##   InputGlyphs.prompt("interact", "OPEN")     -> "[F] OPEN"
##   InputGlyphs.format_legacy(raw, "interact") -> re-keys an interactable sentence
## and add `InputGlyphs.note_event(event)` at the top of the HUD `_input`.
## See the T06 report for the full call-site list.

const GLYPHS_PATH: String = "res://data/generated/tables/Art/UI/Icons/DT_InputKeysToGlyphs.json"
const STRINGS_PATH: String = "res://data/generated/tables/StringTables/ST_Settings_Input.json"

const DEVICE_KB: String = "kb"
const DEVICE_PAD: String = "pad"
## Touch is a port-only third surface: the shipped build has no mobile UI
## (DefaultInput.ini only inherits Engine's DefaultVirtualJoysticks, and the only
## pak is pakchunk0-Windows), so there is no authored touch glyph to print.
## Selecting it makes bracket()/text() return "" so a caller hides the keycap
## exactly as the shipped desktop HUD does on mobile.
const DEVICE_TOUCH: String = "touch"

## Authored device labels (EOSEInputHardwareType) plus the port's touch surface.
const DEVICE_LABELS: Dictionary = {"kb": "Keyboard / Mouse", "pad": "Gamepad", "touch": "Touch"}

## Tokens that are prose, not keys: never rewritten by format_legend().
const NON_KEY_TOKENS: Array[String] = [
	"HOLD", "PRESS", "AIM", "STICK", "DRAG", "USE", "HIT", "WIRE", "EYE",
	"II", "BACK", "SELECT", "CONTINUE",
]

## UE key name -> the short text the shipped HUD prints.
const KEY_LABELS: Dictionary = {
	"LeftMouseButton": "LMB", "RightMouseButton": "RMB", "MiddleMouseButton": "MMB",
	"ThumbMouseButton": "MB4", "ThumbMouseButton2": "MB5",
	"MouseWheelAxis+": "WHEEL UP", "MouseWheelAxis-": "WHEEL DOWN",
	"SpaceBar": "SPACE", "Tab": "TAB", "CapsLock": "CAPS", "Enter": "ENTER",
	"Escape": "ESC", "Backslash": "\\", "Pause": "PAUSE",
	"LeftControl": "CTRL", "RightControl": "CTRL",
	"LeftShift": "SHIFT", "RightShift": "SHIFT",
	"LeftAlt": "ALT", "RightAlt": "ALT",
	"One": "1", "Two": "2", "Three": "3", "Four": "4", "Five": "5",
	"Six": "6", "Seven": "7", "Eight": "8", "Nine": "9", "Zero": "0",
	"Gamepad_FaceButton_Bottom": "A", "Gamepad_FaceButton_Right": "B",
	"Gamepad_FaceButton_Left": "X", "Gamepad_FaceButton_Top": "Y",
	"Gamepad_LeftTrigger": "LT", "Gamepad_RightTrigger": "RT",
	"Gamepad_LeftShoulder": "LB", "Gamepad_RightShoulder": "RB",
	"Gamepad_Special_Left": "VIEW", "Gamepad_Special_Right": "MENU",
	"Gamepad_LeftThumbstick": "L3", "Gamepad_RightThumbstick": "R3",
	"Gamepad_DPad_Up": "DPAD UP", "Gamepad_DPad_Down": "DPAD DOWN",
	"Gamepad_DPad_Left": "DPAD LEFT", "Gamepad_DPad_Right": "DPAD RIGHT",
	"Gamepad_LeftX-": "LS LEFT", "Gamepad_LeftX+": "LS RIGHT",
	"Gamepad_LeftY-": "LS UP", "Gamepad_LeftY+": "LS DOWN",
	"Gamepad_RightX-": "RIGHT STICK", "Gamepad_RightX+": "RIGHT STICK",
	"Gamepad_RightY-": "RIGHT STICK", "Gamepad_RightY+": "RIGHT STICK",
	"Mouse2D": "MOUSE",
}

static var _device: String = DEVICE_KB
## A headless process has no user, but SDL still delivers a connected
## controller's startup events. Ignore those so a headless gate is not decided
## by hardware; a test that exercises note_event opts in explicitly.
static var _headless_joypad_events: bool = false
static var _icons: Dictionary = {}
static var _strings: Dictionary = {}

static func _ensure_tables() -> void:
	if _icons.is_empty() and FileAccess.file_exists(GLYPHS_PATH):
		var f: FileAccess = FileAccess.open(GLYPHS_PATH, FileAccess.READ)
		if f != null:
			var doc: Variant = JSON.parse_string(f.get_as_text())
			if doc is Dictionary and (doc as Dictionary).get("rows") is Dictionary:
				for row_v: Variant in ((doc as Dictionary)["rows"] as Dictionary).values():
					if not (row_v is Dictionary):
						continue
					var key_name: String = ""
					var icon: String = ""
					for cell_v: Variant in (row_v as Dictionary).values():
						if not (cell_v is Dictionary):
							continue
						var cell: Dictionary = cell_v as Dictionary
						if cell.has("KeyName"):
							key_name = str(cell["KeyName"])
						elif cell.has("ObjectName"):
							icon = _sprite_name(str(cell["ObjectName"]))
					if key_name != "" and icon != "" and not _icons.has(key_name):
						_icons[key_name] = icon
	if _strings.is_empty() and FileAccess.file_exists(STRINGS_PATH):
		var fs: FileAccess = FileAccess.open(STRINGS_PATH, FileAccess.READ)
		if fs != null:
			var sdoc: Variant = JSON.parse_string(fs.get_as_text())
			if sdoc is Dictionary and (sdoc as Dictionary).get("entries") is Dictionary:
				_strings = ((sdoc as Dictionary)["entries"] as Dictionary).duplicate()


static func _sprite_name(object_name: String) -> String:
	# "PaperSprite'S_Controller_Xbox_X'" -> "S_Controller_Xbox_X"
	var a: int = object_name.find("'")
	var b: int = object_name.rfind("'")
	if a >= 0 and b > a:
		return object_name.substr(a + 1, b - a - 1)
	return object_name


# ---------------------------------------------------------------------------
# Device state
# ---------------------------------------------------------------------------

static func current_device() -> String:
	return _device


static func set_device(device: String) -> void:
	if device == DEVICE_PAD or device == DEVICE_TOUCH:
		_device = device
	else:
		_device = DEVICE_KB


static func set_headless_joypad_events(enabled: bool) -> void:
	_headless_joypad_events = enabled


## Called by InputContext for every input event: the last device to produce input
## is the device whose glyphs the UI should show (authored `IA_ChangeInputMapping`
## is the manual override).
static func note_event(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless" and not _headless_joypad_events:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		_device = DEVICE_KB
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_device = DEVICE_PAD


static func toggle_device() -> String:
	_device = DEVICE_PAD if _device == DEVICE_KB else DEVICE_KB
	return _device


# ---------------------------------------------------------------------------
# Text
# ---------------------------------------------------------------------------

static func key_label(key_name: String) -> String:
	if KEY_LABELS.has(key_name):
		return str(KEY_LABELS[key_name])
	if key_name.length() == 1:
		return key_name.to_upper()
	return key_name.to_upper()


static func device_of_key(key_name: String) -> String:
	return DEVICE_PAD if key_name.begins_with("Gamepad_") else DEVICE_KB


## First bound key name for an action on a device ("" when unbound).
static func key_name_for_action(id: String, device: String = "") -> String:
	if not InputMap.has_action(id):
		return ""
	var want: String = device if device != "" else _device
	for ev: InputEvent in InputMap.action_get_events(id):
		var name: String = InputActions.key_name_for_event(ev)
		if name == "":
			continue
		if device_of_key(name) == want:
			return name
	return ""


static func chord_of(id: String) -> String:
	var row: Dictionary = InputActions.row_for(id)
	return str(row.get("chord", ""))


## "F" / "X" / "LB + LS LEFT"; "" when the action resolves to nothing on `device`.
static func text(id: String, device: String = "") -> String:
	var want: String = device if device != "" else _device
	if want == DEVICE_TOUCH:
		return "" # no authored touch glyph; callers hide the keycap
	var key_name: String = key_name_for_action(id, device)
	if key_name == "":
		return ""
	var label: String = key_label(key_name)
	var chord: String = chord_of(id)
	if chord == "":
		return label
	var chord_id: String = InputActions.port_id_for_ia(chord)
	if chord_id == "":
		return label
	var chord_key: String = key_name_for_action(chord_id, device)
	if chord_key == "":
		return label
	return "%s + %s" % [key_label(chord_key), label]


## "[F]" / "[X]" / "[LB + LS LEFT]"; "" when unbound (callers keep their fallback).
static func bracket(id: String, device: String = "") -> String:
	var t: String = text(id, device)
	return "[" + t + "]" if t != "" else ""


## The one call a prompt needs: prompt("interact", "OPEN") -> "[F] OPEN".
static func prompt(id: String, verb: String, device: String = "") -> String:
	var k: String = bracket(id, device)
	if k == "":
		return verb.strip_edges()
	return (k + " " + verb.strip_edges()).strip_edges()


## Rewrites only the leading "[KEY]" of a legacy sentence, e.g. the interactable
## strings "[E] Pick Lock (Lv 3)" / "[F] OPEN". Text after the token is untouched,
## so the KF24 phrasings and every test-facing `get_interact_prompt()` stay valid.
## `id` empty or unbound leaves the sentence unchanged.
static func format_legacy(raw: String, id: String, device: String = "") -> String:
	var txt: String = raw.strip_edges()
	if txt == "" or id == "":
		return raw
	if not txt.begins_with("["):
		return raw
	var end: int = txt.find("]")
	if end <= 1:
		return raw
	var token: String = txt.substr(1, end - 1).strip_edges()
	if NON_KEY_TOKENS.has(token.to_upper()):
		return raw
	var k: String = bracket(id, device)
	if k == "":
		return raw
	return k + " " + txt.substr(end + 1).strip_edges()


## Rewrites every "[TOKEN]" whose token is a key in `token_actions`
## ({ "LMB": "primary_action", "ESC": "pause", ... }). Used for one-line legends
## such as "[SPACE] / [LMB] STRIKE PIN · [ESC] CANCEL".
static func format_legend(raw: String, token_actions: Dictionary, device: String = "") -> String:
	var txt: String = raw
	var out: String = ""
	var idx: int = 0
	while idx < txt.length():
		var open: int = txt.find("[", idx)
		if open < 0:
			out += txt.substr(idx)
			break
		var close: int = txt.find("]", open + 1)
		if close < 0:
			out += txt.substr(idx)
			break
		out += txt.substr(idx, open - idx)
		var token: String = txt.substr(open + 1, close - open - 1).strip_edges()
		var id: String = str(token_actions.get(token.to_upper(), ""))
		if id != "" and not NON_KEY_TOKENS.has(token.to_upper()):
			var k: String = bracket(id, device)
			out += k if k != "" else "[" + token + "]"
		else:
			out += "[" + token + "]"
		idx = close + 1
	return out


## Authored sprite name for the bound key ("S_Controller_Xbox_X"), or "".
## Pinned API (H-H24): game/tests/test_input.gd + test_batch3_c3_carry_ping_ui.gd
## pin the authored sprite mapping, and icon_texture() wires it internally.
## Keep — do not delete as dead code.
static func icon_name(id: String, device: String = "") -> String:
	_ensure_tables()
	var key_name: String = key_name_for_action(id, device)
	if key_name == "":
		return ""
	return str(_icons.get(key_name, ""))


## Authored display label ("Interact", "Slot 4", ...) from ST_Settings_Input.
static func action_label(id: String) -> String:
	_ensure_tables()
	var row: Dictionary = InputActions.row_for(id)
	var mappable: Dictionary = row.get("mappable", {}) as Dictionary
	var key: String = str(mappable.get("label", ""))
	if key == "":
		return id.capitalize()
	return str(_strings.get(key, id.capitalize()))


## Authored category ("Movement", "Interaction", "Tools", "Primary Fire").
static func action_category(id: String) -> String:
	var row: Dictionary = InputActions.row_for(id)
	var mappable: Dictionary = row.get("mappable", {}) as Dictionary
	return str(mappable.get("category", ""))


## Every rebindable action, grouped by authored category in the authored order.
static func rebindable_by_category() -> Dictionary:
	var out: Dictionary = {}
	for r: Dictionary in InputActions.rows():
		var id: String = str(r.get("id", ""))
		if id == "":
			continue
		var mappable: Dictionary = r.get("mappable", {}) as Dictionary
		if mappable.is_empty():
			continue
		var cat: String = str(mappable.get("category", ""))
		if not out.has(cat):
			out[cat] = [] as Array[String]
		(out[cat] as Array[String]).append(id)
	return out


# ---------------------------------------------------------------------------
# Sprite glyphs & tab-switch actions (Lane C3, issue #338)
# ---------------------------------------------------------------------------

## Authored control sheets (game/assets/ue/Raw/Art/UI/Icons/Input/).
const XBOX_SHEET_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/Input/T_Icon_Controls_XBox.png"
const KBM_SHEET_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/Input/T_Icon_Controls_Sheet.png"

static var _badge_cache: Dictionary = {}
static var _sheet_cache: Dictionary = {}
static var _xbox_missing: bool = false

## Authored Xbox sprite regions in T_Icon_Controls_XBox (1024x1024), transcribed
## from the extracted PaperSprites under extracted/json/Art/UI/Icons/Input/
## (BakedSourceUV + BakedSourceDimension 128x128, BakedSourceTexture
## T_Icon_Controls_XBox). S_Controller_Xbox_Confirm authors no BakedSourceUV;
## its BakedRenderData UVs span 0.0..0.125 on both axes, i.e. (0,0,128,128).
## These are the 12 distinct sprites named by the 14 DT_InputKeysToGlyphs
## Xbox rows (LT/RT each appear twice: button + axis).
const XBOX_SPRITE_REGIONS: Dictionary = {
	"S_Controller_Xbox_Confirm": Rect2(0, 0, 128, 128),
	"S_Controller_Xbox_Cancel": Rect2(128, 0, 128, 128),
	"S_Controller_Xbox_X": Rect2(256, 0, 128, 128),
	"S_Controller_Xbox_Y": Rect2(384, 0, 128, 128),
	"S_Controller_Xbox_LB": Rect2(512, 0, 128, 128),
	"S_Controller_Xbox_RB": Rect2(640, 0, 128, 128),
	"S_Controller_Xbox_LT": Rect2(768, 0, 128, 128),
	"S_Controller_Xbox_RT": Rect2(896, 0, 128, 128),
	"S_Controller_Xbox_Special_Left": Rect2(896, 128, 128, 128),
	"S_Controller_Xbox_L3": Rect2(768, 384, 128, 128),
	"S_Controller_Xbox_R3": Rect2(896, 384, 128, 128),
	"S_Controller_Xbox_Special_Right": Rect2(0, 512, 128, 128),
}


## Authored cropped glyph for a pad sprite, or null when the sheet or the
## sprite's authored region is unavailable (callers fall back to badges).
static func _xbox_atlas_texture(icon: String) -> Texture2D:
	if not XBOX_SPRITE_REGIONS.has(icon) or _xbox_missing:
		return null
	var sheet: Texture2D = _sheet_cache.get(XBOX_SHEET_PATH) as Texture2D
	if sheet == null:
		if not ResourceLoader.exists(XBOX_SHEET_PATH):
			_xbox_missing = true
			return null
		sheet = ResourceLoader.load(XBOX_SHEET_PATH) as Texture2D
		if sheet == null:
			_xbox_missing = true
			return null
		_sheet_cache[XBOX_SHEET_PATH] = sheet
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = XBOX_SPRITE_REGIONS[icon] as Rect2
	return atlas


## Sprite for an action's bound key. Pad keys resolve first to the authored
## cropped Xbox glyph (XBOX_SPRITE_REGIONS above); only when the sheet or
## region is missing do they fall back to color-coded procedural badges
## (PORT_DECISION #338: badge fallback, not the primary pad resolution).
## KBM keys resolve to the authored KBM sheet. Returns null when the action
## is unbound or the art is missing (headless-safe via ResourceLoader.exists).
static func icon_texture(id: String, device: String = "") -> Texture2D:
	var icon: String = icon_name(id, device)
	if icon == "":
		return null
	var want: String = device if device != "" else _device
	var key_name: String = key_name_for_action(id, device)
	if want == DEVICE_PAD or device_of_key(key_name) == DEVICE_PAD:
		if _badge_cache.has(icon):
			return _badge_cache[icon] as Texture2D
		var pad_tex: Texture2D = _xbox_atlas_texture(icon)
		if pad_tex == null:
			pad_tex = _make_pad_badge(icon)
		_badge_cache[icon] = pad_tex
		return pad_tex
	if _sheet_cache.has(KBM_SHEET_PATH):
		return _sheet_cache[KBM_SHEET_PATH] as Texture2D
	if not ResourceLoader.exists(KBM_SHEET_PATH):
		return null
	var sheet: Texture2D = ResourceLoader.load(KBM_SHEET_PATH) as Texture2D
	_sheet_cache[KBM_SHEET_PATH] = sheet
	return sheet


## Authored face-button color for a pad sprite name.
static func _badge_color(icon: String) -> Color:
	if icon.find("Confirm") >= 0:
		return Color(0.15, 0.70, 0.25)
	if icon.find("Cancel") >= 0:
		return Color(0.85, 0.20, 0.20)
	if icon.find("Xbox_Y") >= 0:
		return Color(0.95, 0.75, 0.10)
	if icon.find("Xbox_X") >= 0:
		return Color(0.15, 0.40, 0.90)
	if icon.find("LB") >= 0 or icon.find("RB") >= 0:
		return Color(0.62, 0.66, 0.72)
	if icon.find("LT") >= 0 or icon.find("RT") >= 0:
		return Color(0.35, 0.38, 0.44)
	if icon.find("AnalogStick") >= 0 or icon.find("L3") >= 0 or icon.find("R3") >= 0:
		return Color(0.90, 0.92, 0.96)
	if icon.find("Dpad") >= 0:
		return Color(0.75, 0.80, 0.90)
	if icon.find("Special") >= 0:
		return Color(0.30, 0.32, 0.38)
	return Color(0.30, 0.76, 0.78)


## 56 px procedural pad badge: color disc + white ring. Pure Image math, no
## font rasterization, so it is deterministic headless and in game.
static func _make_pad_badge(icon: String) -> Texture2D:
	var size: int = 56
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var fill: Color = _badge_color(icon)
	var ring: Color = Color(0.95, 0.97, 1.0, 0.95)
	var c: float = float(size) * 0.5
	for y: int in range(size):
		for x: int in range(size):
			var d: float = Vector2(float(x) + 0.5 - c, float(y) + 0.5 - c).length()
			if d <= 26.0 and d >= 22.5:
				img.set_pixel(x, y, ring)
			elif d < 22.5:
				img.set_pixel(x, y, fill)
	return ImageTexture.create_from_image(img)


## Lane C3 tab-switch actions (ledger/settings [Q]/[E] <-> [LB]/[RB]).
## project.godot ships no tab_prev/tab_next rows, so the UIs register them at
## runtime (physical Q/E + LB/RB). Idempotent and headless-safe.
static func ensure_tab_actions() -> void:
	_ensure_tab_action("tab_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_ensure_tab_action("tab_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])


static func _ensure_tab_action(action: String, kb_keys: Array, pad_buttons: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var have_kb: bool = false
	var have_pad: bool = false
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			have_kb = true
		elif ev is InputEventJoypadButton:
			have_pad = true
	if not have_kb:
		for code_v: Variant in kb_keys:
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = int(code_v)
			InputMap.action_add_event(action, k)
	if not have_pad:
		for b_v: Variant in pad_buttons:
			var j: InputEventJoypadButton = InputEventJoypadButton.new()
			j.button_index = int(b_v)
			InputMap.action_add_event(action, j)
