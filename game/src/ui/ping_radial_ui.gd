class_name PingRadialUI
extends Control
## Data-driven ping wheel (T09-05): the sectors are the `ShowInMenu`
## contexts of the shipped ping data asset (16 of the 19 `PingInfo`
## entries), in authored DA order, with DA gameplay tags, `ST_Social`
## names and authored `Color` values. The gamepad retraction deadzone
## comes from the shipped radial settings asset. Generated inputs:
## `res://data/generated/ui/ping_system.json` +
## `res://data/generated/ui/radial_settings.json`
## (tools/parse_ping_system.py). Extracted from hud.gd so the HUD keeps
## only ping delegation (open/close/is_open/get_active_pings).
##
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: OSERadialSettingsAsset DA_TATRadialSettings
## (extracted/json/UI/Radial/DA_TATRadialSettings.json)
##
## Sector geometry (screen coords, 0 deg = east, clockwise positive,
## `atan2(y, x)` convention): equal sectors of `360 / sector_count`
## degrees; sector `i` spans `[i * step, (i + 1) * step)` and is centred
## at `(i + 0.5) * step`. The starting angle and DA order around the
## wheel are STILL_UNVERIFIED against the shipped
## `BPUI_PingSystemRadial_Ping` item creation (its
## `FallbackGameplayTags` order differs); paging via the radial
## Next/PreviousPage inputs is likewise not reproduced here.
##
## Radii are Port-only: neither DA carries a radius/size field for the
## wheel disc (STILL_UNVERIFIED vs `BPUI_RadialWidget` /
## `M_RadialWidgetCircle`), so `R_OUT`/`R_IN` below are the port's
## presentation constants, not authored values.

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ThemeScript := preload("res://src/ui/art_nouveau_theme.gd")
const PING_SYSTEM_PATH: String = "res://data/generated/ui/ping_system.json"
const RADIAL_SETTINGS_PATH: String = "res://data/generated/ui/radial_settings.json"
## Port-only disc radii (no DA field; see header). Ring/label geometry.
const R_OUT: float = 98.0
const R_IN: float = 34.0
## Fail-soft deadzone mirror, only used when the generated radial
## settings are absent: the authored DA value, duplicated so a clean
## checkout without `make normalize` still retracts identically.
const FALLBACK_DEADZONE: float = 0.25

## Legacy aliases kept for existing callers/tests; synced by
## `_ensure_data()` from the generated menu contexts. Prefer
## `sector_count()` / `sector_color(idx)`.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
static var LABEL_COUNT: int = 0
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
static var COLORS: Array[Color] = []
static var _ping_system: Dictionary = {}
static var _radial_settings: Dictionary = {}
static var _menu_contexts: Array = []
static var _data_loaded: bool = false

## -1 means retracted (stick inside the deadzone): no sector is selected
## and committing the wheel places no ping.
var selected_idx: int = 0


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Port-only: ping-wheel glue (data anchored at _ensure_data/sector accessors)
func _ready() -> void:
	# M07 (#378): redraw on a device swap so any device-dependent drawing
	# (and the HUD-owned cancel label fed by cancel_text()) can never go
	# stale while the wheel is open.
	_ensure_data()
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and not ic.is_connected("device_changed", _on_input_device_changed)):
		ic.connect("device_changed", _on_input_device_changed)


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Port-only: ping-wheel glue (data anchored at _ensure_data/sector accessors)
func _exit_tree() -> void:
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and ic.is_connected("device_changed", _on_input_device_changed)):
		ic.disconnect("device_changed", _on_input_device_changed)


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: OSERadialSettingsAsset DA_TATRadialSettings
## (extracted/json/UI/Radial/DA_TATRadialSettings.json)
## Port-only: wheel disc radii/presentation (no DA radius field; vs BPUI_RadialWidget
## STILL_UNVERIFIED)
func _draw() -> void:
	_ensure_data()
	var c: Vector2 = size * 0.5
	draw_circle(c, R_OUT, ThemeScript.TEAL_PANEL_BG)
	draw_arc(c, R_OUT, 0.0, TAU, 56, ThemeScript.TEAL_BORDER, 2.0, true)
	draw_arc(c, R_IN, 0.0, TAU, 36, ThemeScript.TEAL_BORDER_SOFT, 1.6, true)
	var count: int = _menu_contexts.size()
	if count <= 0:
		return
	# Dividers at every sector boundary (equal sectors, see header).
	for i: int in range(count):
		var ang: float = deg_to_rad(float(i) * sector_step_deg())
		var d: Vector2 = Vector2(cos(ang), sin(ang))
		draw_line(c + d * R_IN, c + d * R_OUT, ThemeScript.TEAL_BORDER_SOFT, 1.5, true)
	if selected_idx < 0 or selected_idx >= count:
		return
	# Highlight the selected wedge (sector width minus a small gap).
	var half: float = sector_step_deg() * 0.5 - 2.0
	var a0: float = deg_to_rad(sector_center_deg(selected_idx) - half)
	var a1: float = deg_to_rad(sector_center_deg(selected_idx) + half)
	var col: Color = sector_color(selected_idx)
	draw_arc(c, (R_IN + R_OUT) * 0.5, a0, a1, 24, Color(col.r, col.g, col.b, 0.34),
		R_OUT - R_IN - 4.0, true)
	draw_arc(c, R_OUT, a0, a1, 24, col, 3.6, true)


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Port-only: ping-wheel glue (data anchored at _ensure_data/sector accessors)
func _on_input_device_changed(_device: String) -> void:
	queue_redraw()


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Port-only: ping-wheel glue (data anchored at _ensure_data/sector accessors)
static func _load_json(path: String) -> Dictionary:
	var doc: Dictionary = {}
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				doc = parsed as Dictionary
	return doc


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: OSERadialSettingsAsset DA_TATRadialSettings
## (extracted/json/UI/Radial/DA_TATRadialSettings.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) via generated
## ui/ping_system.json (A~=0/black fallback port-side)
static func _ensure_data() -> void:
	if _data_loaded:
		return
	_data_loaded = true
	_ping_system = _load_json(PING_SYSTEM_PATH)
	_radial_settings = _load_json(RADIAL_SETTINGS_PATH)
	_menu_contexts = []
	COLORS = []
	var contexts_v: Variant = _ping_system.get("contexts", [])
	if contexts_v is Array:
		for entry: Variant in contexts_v as Array:
			if entry is Dictionary and bool((entry as Dictionary).get("show_in_menu", false)):
				_menu_contexts.append(entry)
				COLORS.append(_color_from_dict((entry as Dictionary).get("color", {})))
	LABEL_COUNT = _menu_contexts.size()


## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) colour decode
## (Hex-first; fallback port-side)
static func _color_from_dict(color_v: Variant) -> Color:
	if not (color_v is Dictionary):
		return Color.WHITE
	var c: Dictionary = color_v as Dictionary
	# DA floats are UE-linear; the authored Hex is sRGB (linear_to_srgb of
	# the floats reproduces it). Build from Hex when present (project
	# rule: Color.html, hud.gd) so the render matches the authored hex.
	# An 8-char UE Hex is AARRGGBB (alpha first: e.g. 7FFF6E5D = A 7F,
	# RGB FF6E5D), while Color.html expects RRGGBBAA -- rotate it. The
	# Hex-less fallback converts the linear floats explicitly.
	var hex_str: String = str(c.get("hex", "")).strip_edges()
	var col: Color
	if hex_str.is_valid_hex_number() and hex_str.length() == 8:
		col = Color.html(hex_str.substr(2) + hex_str.substr(0, 2))
	elif hex_str.is_valid_hex_number() and hex_str.length() == 6:
		col = Color.html(hex_str)
	else:
		col = Color(
			float(c.get("r", 1.0)),
			float(c.get("g", 1.0)),
			float(c.get("b", 1.0)),
			float(c.get("a", 1.0)),
		).linear_to_srgb()
	# Port presentation rule (STILL_UNVERIFIED vs the shipped radial item
	# tint): several DA entries author A=0 (or pure black) with an RGB
	# tint / un-tinted sprite intent. An alpha-0 or black label on the
	# dark disc would be invisible, so those fall back to the authored
	# RGB at panel alpha, or to white when no tint is authored at all.
	if col.a < 0.05 or (col.r == 0.0 and col.g == 0.0 and col.b == 0.0):
		var has_tint: bool = col.r > 0.0 or col.g > 0.0 or col.b > 0.0
		col = Color(1.0, 1.0, 1.0, 0.96) if not has_tint else Color(col.r, col.g, col.b, 0.96)
	return col


## All 19 authored contexts (ShowInMenu or not), DA order.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
static func all_contexts() -> Array:
	_ensure_data()
	var contexts_v: Variant = _ping_system.get("contexts", [])
	return contexts_v as Array if contexts_v is Array else []


## The ShowInMenu subset that forms the wheel sectors, DA order.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) ShowInMenu 16/19
static func menu_contexts() -> Array:
	_ensure_data()
	return _menu_contexts


## Number of wheel sectors (0 when the generated data is absent).
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
static func sector_count() -> int:
	_ensure_data()
	return _menu_contexts.size()


## Gameplay tag of a sector (`PingSystem.Context.*`), "" when out of range.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
static func sector_tag(idx: int) -> String:
	_ensure_data()
	if idx < 0 or idx >= _menu_contexts.size():
		return ""
	return str((_menu_contexts[idx] as Dictionary).get("tag", ""))


## Authored sector colour, with the documented presentation fallback.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) (DA hex,
## colour-space corrected)
static func sector_color(idx: int) -> Color:
	_ensure_data()
	if idx < 0 or idx >= COLORS.size():
		return Color.WHITE
	return COLORS[idx]


## Routed sector label: the DA `Name` ST_Social row, upper-cased.
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo names -> ST_Social (extracted/json/StringTables/ST_Social.json)
static func sector_label(idx: int) -> String:
	_ensure_data()
	if idx < 0 or idx >= _menu_contexts.size():
		return ""
	var name_v: Variant = (_menu_contexts[idx] as Dictionary).get("name", null)
	if not (name_v is Dictionary):
		return ""
	var name: Dictionary = name_v as Dictionary
	var source: String = str(name.get("source_string", ""))
	var key: String = str(name.get("key", ""))
	var table_id: String = str(name.get("table_id", ""))
	var table_name: String = table_id.get_slice("/", table_id.get_slice_count("/") - 1)
	table_name = table_name.get_slice(".", 0)
	if table_name != "" and key != "":
		return UIStringsScript.st_text(table_name, key, source).to_upper()
	if source != "":
		return UIStringsScript.loc(source).to_upper()
	return ""


## Angular width of one sector in degrees (360 when there are no sectors).
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) — equal-sector
## geometry STILL_UNVERIFIED vs BPUI_PingSystemRadial_Ping
## (extracted/json/UI/PingSystem/BPUI_PingSystemRadial_Ping.json)
static func sector_step_deg() -> float:
	var count: int = sector_count()
	return 360.0 / float(count) if count > 0 else 360.0


## Centre angle of a sector in degrees (east = 0, clockwise positive).
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) — centre geometry
## STILL_UNVERIFIED (see sector_step_deg)
static func sector_center_deg(idx: int) -> float:
	return (float(idx) + 0.5) * sector_step_deg()


## Sector index for a screen-space angle in degrees (`atan2(y, x)`).
## Steam: OSEPingSystemInfoAsset DA_PingSystemInfo
## (extracted/json/UI/PingSystem/DA_PingSystemInfo.json)
## Steam: DA_PingSystemInfo (extracted/json/UI/PingSystem/DA_PingSystemInfo.json) — angle mapping
## STILL_UNVERIFIED (see sector_step_deg)
static func sector_for_angle(deg: float) -> int:
	var count: int = sector_count()
	if count <= 0:
		return -1
	return clampi(int(fposmod(deg, 360.0) / sector_step_deg()), 0, count - 1)


## Gamepad stick retraction deadzone from DA_TATRadialSettings.
## Steam: OSERadialSettingsAsset DA_TATRadialSettings
## (extracted/json/UI/Radial/DA_TATRadialSettings.json)
## Steam: DA_TATRadialSettings deadzone 0.25 (extracted/json/UI/Radial/DA_TATRadialSettings.json)
static func retraction_deadzone() -> float:
	_ensure_data()
	var settings_v: Variant = _radial_settings.get("settings", {})
	if settings_v is Dictionary:
		var dz: Variant = (settings_v as Dictionary).get(
			"gamepad_analog_stick_retraction_deadzone", null
		)
		if dz is float or dz is int:
			return float(dz)
	return FALLBACK_DEADZONE


## True when an analog magnitude is inside the retraction deadzone:
## the wheel holds no selection (retracting the stick deselects).
## Steam: OSERadialSettingsAsset DA_TATRadialSettings
## (extracted/json/UI/Radial/DA_TATRadialSettings.json)
## Steam: DA_TATRadialSettings deadzone 0.25 (extracted/json/UI/Radial/DA_TATRadialSettings.json)
## strict <0.25 no-select
static func is_retracted(magnitude: float) -> bool:
	return magnitude < retraction_deadzone()


## Center cancel line: `[B] TO CANCEL` on pad, `[CTRL] TO CANCEL` on KBM.
## Steam: ST_GeneralUI Prompt.ToCancel
## (extracted/json/StringTables/ST_GeneralUI.json via generated tables)
## Steam: ST_GeneralUI Prompt.ToCancel (extracted/json/StringTables/ST_GeneralUI.json) +
## InputGlyphs.bracket (port formatter)
static func cancel_text() -> String:
	var verb: String = UIStringsScript.st_upper(
		"ST_GeneralUI", "Prompt.ToCancel", "To Cancel"
	)
	return InputGlyphs.bracket("crouch") + " " + verb
