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
const DEVICE_LABELS: Dictionary = { "kb": "Keyboard / Mouse", "pad": "Gamepad", "touch": "Touch" }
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


## Steam: DT_InputKeysToGlyphs 132 rows (extracted/json/Art/UI/Icons/DT_InputKeysToGlyphs.json) +
## ST_Settings_Input (extracted/json/StringTables/ST_Settings_Input.json) via generated tables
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


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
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


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func current_device() -> String:
	return _device


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func set_device(device: String) -> void:
	if device == DEVICE_PAD or device == DEVICE_TOUCH:
		_device = device
	else:
		_device = DEVICE_KB


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func set_headless_joypad_events(enabled: bool) -> void:
	_headless_joypad_events = enabled


## Called by InputContext for every input event: the last device to produce input
## is the device whose glyphs the UI should show (authored `IA_ChangeInputMapping`
## is the manual override).
## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func note_event(event: InputEvent) -> void:
	if DisplayServer.get_name() == "headless" and not _headless_joypad_events:
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		_device = DEVICE_KB
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		_device = DEVICE_PAD


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func toggle_device() -> String:
	_device = DEVICE_PAD if _device == DEVICE_KB else DEVICE_KB
	return _device


# ---------------------------------------------------------------------------
# Text
# ---------------------------------------------------------------------------


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func key_label(key_name: String) -> String:
	if KEY_LABELS.has(key_name):
		return str(KEY_LABELS[key_name])
	if key_name.length() == 1:
		return key_name.to_upper()
	return key_name.to_upper()


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func device_of_key(key_name: String) -> String:
	return DEVICE_PAD if key_name.begins_with("Gamepad_") else DEVICE_KB


## First bound key name for an action on a device ("" when unbound).
## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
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


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func chord_of(id: String) -> String:
	var row: Dictionary = InputActions.row_for(id)
	return str(row.get("chord", ""))


## "F" / "X" / "LB + LS LEFT"; "" when the action resolves to nothing on `device`.
## Steam: UOSEInputFunctionLibrary GetKeyTextForInputAction behaviour (OSE plugin; no TAT.hpp line)
## — formatter port-side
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
## Steam: BPUI_InputActionIcon _OnInputHardwareTypeChanged
## (extracted/json/UI/HUD/BPUI_InputActionIcon.json) — formatter port-side
static func bracket(id: String, device: String = "") -> String:
	var t: String = text(id, device)
	return "[" + t + "]" if t != "" else ""


## The one call a prompt needs: prompt("interact", "OPEN") -> "[F] OPEN".
## Steam: ST_Interactables PromptTake* composition
## (extracted/json/StringTables/ST_Interactables.json) — formatter port-side
static func prompt(id: String, verb: String, device: String = "") -> String:
	var k: String = bracket(id, device)
	if k == "":
		return verb.strip_edges()
	return (k + " " + verb.strip_edges()).strip_edges()


## Rewrites only the leading "[KEY]" of a legacy sentence, e.g. the interactable
## strings "[E] Pick Lock (Lv 3)" / "[F] OPEN". Text after the token is untouched,
## so the KF24 phrasings and every test-facing `get_interact_prompt()` stay valid.
## `id` empty or unbound leaves the sentence unchanged.
## Port-only: legacy-label re-keying helper over authored prompt rows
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
## Port-only: legend formatting helper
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
## Steam: DT_InputKeysToGlyphs (extracted/json/Art/UI/Icons/DT_InputKeysToGlyphs.json)
static func icon_name(id: String, device: String = "") -> String:
	_ensure_tables()
	var key_name: String = key_name_for_action(id, device)
	if key_name == "":
		return ""
	var icon: String = str(_icons.get(key_name, ""))
	if icon != "":
		return icon
	# B2-10(glyph): signed axis keys (Gamepad_RightX±) reverse-map from
	# joypad-motion events, but the authored DT rows are unsigned
	# (Gamepad_RightX/Y -> AnalogStick sprites). Strip the sign and retry.
	var unsigned: String = key_name
	if unsigned.ends_with("+") or unsigned.ends_with("-"):
		unsigned = unsigned.substr(0, unsigned.length() - 1)
		icon = str(_icons.get(unsigned, ""))
		if icon != "":
			return icon
	# 2D stick actions (look_gamepad binds both axes): fall back to the
	# authored 2D row for the same stick.
	var two_d: String = unsigned.replace("RightX", "Right2D").replace("RightY", "Right2D") \
		if unsigned.contains("Right") else unsigned.replace("LeftX", "Left2D").replace("LeftY", "Left2D")
	var icon2: String = str(_icons.get(two_d, ""))
	return icon2


## Authored display label ("Interact", "Slot 4", ...) from ST_Settings_Input.
## Steam: ST_Settings_Input (extracted/json/StringTables/ST_Settings_Input.json)
static func action_label(id: String) -> String:
	_ensure_tables()
	var row: Dictionary = InputActions.row_for(id)
	var mappable: Dictionary = row.get("mappable", {}) as Dictionary
	var key: String = str(mappable.get("label", ""))
	if key == "":
		return id.capitalize()
	return str(_strings.get(key, id.capitalize()))


## Authored category ("Movement", "Interaction", "Tools", "Primary Fire").
## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func action_category(id: String) -> String:
	var row: Dictionary = InputActions.row_for(id)
	var mappable: Dictionary = row.get("mappable", {}) as Dictionary
	return str(mappable.get("category", ""))


## Every rebindable action, grouped by authored category in the authored order.
## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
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
## Sprint Wave-3 W3 (audit 02 P1): authored KBM sprite regions, transcribed
## from extracted PaperSprites (BakedSourceUV + 128x128 dims). Letters/symbols
## bake into T_Icon_Controls_More; mouse/nav keys into T_Icon_Controls_Sheet.
## The old KBM path returned the WHOLE sheet texture (latent defect).
const KBM_MORE_PATH: String = "res://assets/ue/Raw/Art/UI/Icons/Input/T_Icon_Controls_More.png"
const KBM_MORE_REGIONS: Dictionary = {
	"S_Controller_PC_A": Rect2(0, 0, 128, 128),
	"S_Controller_PC_AltL": Rect2(512, 896, 128, 128),
	"S_Controller_PC_AltR": Rect2(640, 896, 128, 128),
	"S_Controller_PC_Asterix": Rect2(256, 512, 128, 128),
	"S_Controller_PC_B": Rect2(128, 0, 128, 128),
	"S_Controller_PC_Backspace": Rect2(0, 896, 128, 128),
	"S_Controller_PC_BracketLeft": Rect2(256, 384, 128, 128),
	"S_Controller_PC_BracketRight": Rect2(384, 384, 128, 128),
	"S_Controller_PC_C": Rect2(256, 0, 128, 128),
	"S_Controller_PC_Comma": Rect2(896, 384, 128, 128),
	"S_Controller_PC_D": Rect2(384, 0, 128, 128),
	"S_Controller_PC_Delete": Rect2(896, 768, 128, 128),
	"S_Controller_PC_E": Rect2(512, 0, 128, 128),
	"S_Controller_PC_End": Rect2(768, 768, 128, 128),
	"S_Controller_PC_Equals": Rect2(128, 896, 128, 128),
	"S_Controller_PC_F": Rect2(640, 0, 128, 128),
	"S_Controller_PC_F1": Rect2(640, 512, 128, 128),
	"S_Controller_PC_F10": Rect2(768, 640, 128, 128),
	"S_Controller_PC_F11": Rect2(896, 640, 128, 128),
	"S_Controller_PC_F12": Rect2(0, 768, 128, 128),
	"S_Controller_PC_F2": Rect2(768, 512, 128, 128),
	"S_Controller_PC_F3": Rect2(896, 512, 128, 128),
	"S_Controller_PC_F4": Rect2(0, 640, 128, 128),
	"S_Controller_PC_F5": Rect2(128, 640, 128, 128),
	"S_Controller_PC_F6": Rect2(256, 640, 128, 128),
	"S_Controller_PC_F7": Rect2(384, 640, 128, 128),
	"S_Controller_PC_F8": Rect2(512, 640, 128, 128),
	"S_Controller_PC_F9": Rect2(640, 640, 128, 128),
	"S_Controller_PC_G": Rect2(768, 0, 128, 128),
	"S_Controller_PC_H": Rect2(896, 0, 128, 128),
	"S_Controller_PC_Home": Rect2(384, 768, 128, 128),
	"S_Controller_PC_I": Rect2(0, 128, 128, 128),
	"S_Controller_PC_Insert": Rect2(256, 768, 128, 128),
	"S_Controller_PC_J": Rect2(128, 128, 128, 128),
	"S_Controller_PC_K": Rect2(256, 128, 128, 128),
	"S_Controller_PC_L": Rect2(384, 128, 128, 128),
	"S_Controller_PC_M": Rect2(512, 128, 128, 128),
	"S_Controller_PC_Minus": Rect2(384, 512, 128, 128),
	"S_Controller_PC_N": Rect2(640, 128, 128, 128),
	"S_Controller_PC_NumLock": Rect2(128, 768, 128, 128),
	"S_Controller_PC_O": Rect2(768, 128, 128, 128),
	"S_Controller_PC_P": Rect2(896, 128, 128, 128),
	"S_Controller_PC_Period": Rect2(0, 512, 128, 128),
	"S_Controller_PC_PgDn": Rect2(640, 768, 128, 128),
	"S_Controller_PC_PgUp": Rect2(512, 768, 128, 128),
	"S_Controller_PC_Q": Rect2(0, 256, 128, 128),
	"S_Controller_PC_Quotation": Rect2(768, 384, 128, 128),
	"S_Controller_PC_R": Rect2(128, 256, 128, 128),
	"S_Controller_PC_S": Rect2(256, 256, 128, 128),
	"S_Controller_PC_SemiColon": Rect2(640, 384, 128, 128),
	"S_Controller_PC_ShiftL": Rect2(256, 896, 128, 128),
	"S_Controller_PC_ShiftR": Rect2(384, 896, 128, 128),
	"S_Controller_PC_SlashBack": Rect2(512, 384, 128, 128),
	"S_Controller_PC_SlashForward": Rect2(128, 512, 128, 128),
	"S_Controller_PC_T": Rect2(384, 256, 128, 128),
	"S_Controller_PC_Tilde": Rect2(768, 896, 128, 128),
	"S_Controller_PC_U": Rect2(512, 256, 128, 128),
	"S_Controller_PC_V": Rect2(640, 256, 128, 128),
	"S_Controller_PC_W": Rect2(768, 256, 128, 128),
	"S_Controller_PC_X": Rect2(896, 256, 128, 128),
	"S_Controller_PC_Y": Rect2(0, 384, 128, 128),
	"S_Controller_PC_Z": Rect2(128, 384, 128, 128),
}
const KBM_SHEET_REGIONS: Dictionary = {
	"S_Controller_PC_Cancel": Rect2(128, 384, 128, 128),
	"S_Controller_PC_CapsLock": Rect2(768, 384, 128, 128),
	"S_Controller_PC_Confirm": Rect2(0, 384, 128, 128),
	"S_Controller_PC_Ctrl": Rect2(512, 512, 128, 128),
	"S_Controller_PC_Enter": Rect2(512, 640, 128, 128),
	"S_Controller_PC_Hotkey00": Rect2(768, 768, 128, 128),
	"S_Controller_PC_Hotkey01": Rect2(0, 896, 128, 128),
	"S_Controller_PC_Hotkey02": Rect2(128, 896, 128, 128),
	"S_Controller_PC_Hotkey03": Rect2(256, 896, 128, 128),
	"S_Controller_PC_Hotkey04": Rect2(384, 896, 128, 128),
	"S_Controller_PC_Hotkey05": Rect2(512, 896, 128, 128),
	"S_Controller_PC_Hotkey06": Rect2(640, 896, 128, 128),
	"S_Controller_PC_Hotkey07": Rect2(768, 896, 128, 128),
	"S_Controller_PC_Hotkey08": Rect2(896, 896, 128, 128),
	"S_Controller_PC_Hotkey09": Rect2(896, 768, 128, 128),
	"S_Controller_PC_Left": Rect2(256, 768, 128, 128),
	"S_Controller_PC_Mouse_LMB": Rect2(640, 256, 128, 128),
	"S_Controller_PC_Mouse_MMB": Rect2(768, 256, 128, 128),
	"S_Controller_PC_Mouse_RMB": Rect2(896, 256, 128, 128),
	"S_Controller_PC_Mouse_Thumb1": Rect2(128, 256, 128, 128),
	"S_Controller_PC_Mouse_Thumb2": Rect2(256, 256, 128, 128),
	"S_Controller_PC_Pause": Rect2(640, 640, 128, 128),
	"S_Controller_PC_Right": Rect2(384, 768, 128, 128),
	"S_Controller_PC_ScrollLock": Rect2(768, 640, 128, 128),
	"S_Controller_PC_Space": Rect2(128, 640, 128, 128),
	"S_Controller_PC_Tab": Rect2(128, 512, 128, 128),
}

static var _sheet_cache: Dictionary = {}
static var _xbox_missing: bool = false

## Authored Xbox sprite regions in T_Icon_Controls_XBox (1024x1024), transcribed
## from the extracted PaperSprites under extracted/json/Art/UI/Icons/Input/
## (BakedSourceUV + BakedSourceDimension 128x128, BakedSourceTexture
## T_Icon_Controls_XBox). S_Controller_Xbox_Confirm authors no BakedSourceUV;
## its BakedRenderData UVs span 0.0..0.125 on both axes, i.e. (0,0,128,128).
## These are the distinct sprites named by the DT_InputKeysToGlyphs Xbox
## rows (LT/RT each appear twice: button + axis), plus the four Dpad sprites
## (02-45); AnalogStick sprites bake into the Sheet (PAD_SHEET_REGIONS).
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
	"S_Controller_Gamepad_Dpad_Up": Rect2(128, 128, 128, 128),
	"S_Controller_Gamepad_Dpad_Down": Rect2(384, 128, 128, 128),
	"S_Controller_Gamepad_Dpad_Left": Rect2(512, 128, 128, 128),
	"S_Controller_Gamepad_Dpad_Right": Rect2(256, 128, 128, 128),
}
## Analog-stick sprites bake into T_Icon_Controls_Sheet (KBM_SHEET_PATH), not
## the Xbox sheet, so pad resolution picks the sheet per sprite (02-45).
const PAD_SHEET_REGIONS: Dictionary = {
	"S_Controller_Gamepad_AnalogStick_Left": Rect2(384, 128, 128, 128),
	"S_Controller_Gamepad_AnalogStick_Right": Rect2(256, 128, 128, 128),
}


## Authored cropped glyph for a pad sprite, or null when the sheet or the
## sprite's authored region is unavailable (callers fall back to the
## Text_FallbackKey text via text()/bracket()). Per-sprite sheet: Xbox-sheet
## sprites resolve against XBOX_SHEET_PATH, AnalogStick sprites against
## KBM_SHEET_PATH (PAD_SHEET_REGIONS).
## Steam: Art/UI/Icons/Input PaperSprite regions (extracted/json/Art/UI/Icons/) — transcription
## port-side
static func _xbox_atlas_texture(icon: String) -> Texture2D:
	var regions: Dictionary = XBOX_SPRITE_REGIONS
	var path: String = XBOX_SHEET_PATH
	if PAD_SHEET_REGIONS.has(icon):
		regions = PAD_SHEET_REGIONS
		path = KBM_SHEET_PATH
	elif not XBOX_SPRITE_REGIONS.has(icon):
		return null
	if path == XBOX_SHEET_PATH and _xbox_missing:
		return null
	var sheet: Texture2D = _sheet_cache.get(path) as Texture2D
	if sheet == null:
		if not ResourceLoader.exists(path):
			if path == XBOX_SHEET_PATH:
				_xbox_missing = true
			return null
		sheet = ResourceLoader.load(path) as Texture2D
		if sheet == null:
			if path == XBOX_SHEET_PATH:
				_xbox_missing = true
			return null
		_sheet_cache[path] = sheet
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = regions[icon] as Rect2
	return atlas


## Authored cropped KBM glyph for a PC sprite, or null (callers use text).
## Steam: Art/UI/Icons/Input PaperSprite regions (extracted/json/Art/UI/Icons/) — transcription
## port-side
static func _kbm_atlas_texture(icon: String) -> Texture2D:
	var regions: Dictionary = KBM_MORE_REGIONS
	var path: String = KBM_MORE_PATH
	if not regions.has(icon):
		regions = KBM_SHEET_REGIONS
		path = KBM_SHEET_PATH
	if not regions.has(icon):
		return null
	var sheet: Texture2D = _sheet_cache.get(path) as Texture2D
	if sheet == null:
		if not ResourceLoader.exists(path):
			return null
		sheet = ResourceLoader.load(path) as Texture2D
		if sheet == null:
			return null
		_sheet_cache[path] = sheet
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = regions[icon] as Rect2
	return atlas


## Sprite for an action's bound key. Pad keys resolve to the authored
## cropped glyph for their sprite's sheet (XBOX_SPRITE_REGIONS above, plus
## PAD_SHEET_REGIONS on the Sheet); a pad miss returns null and callers fall
## back to the Text_FallbackKey label via text()/bracket() — there is no
## procedural badge fallback (02-46).
## KBM keys resolve to the authored KBM sheet. Returns null when the action
## is unbound or the art is missing (headless-safe via ResourceLoader.exists).
## Steam: DT_InputKeysToGlyphs sprite rows (extracted/json/Art/UI/Icons/DT_InputKeysToGlyphs.json) —
## atlas binding port-side
static func icon_texture(id: String, device: String = "") -> Texture2D:
	var icon: String = icon_name(id, device)
	if icon == "":
		return null
	var want: String = device if device != "" else _device
	var key_name: String = key_name_for_action(id, device)
	if want == DEVICE_PAD or device_of_key(key_name) == DEVICE_PAD:
		return _xbox_atlas_texture(icon)
	# KBM: authored cropped region (More sheet letters, Sheet mouse/nav).
	# Never return the whole sheet (W3 audit 02 P1 latent defect).
	var kbm_tex: Texture2D = _kbm_atlas_texture(icon)
	if kbm_tex != null:
		return kbm_tex
	return null


## Lane C3 tab-switch actions (ledger/settings [Q]/[E] <-> [LB]/[RB]).
## project.godot ships no tab_prev/tab_next rows, so the UIs register them at
## runtime (physical Q/E + LB/RB). Idempotent and headless-safe.
## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
static func ensure_tab_actions() -> void:
	_ensure_tab_action("tab_prev", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_ensure_tab_action("tab_next", [KEY_E], [JOY_BUTTON_RIGHT_SHOULDER])


## Port-only: Godot InputMap/device glue (touch device port-only; no shipped mobile UI)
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
