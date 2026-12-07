class_name PingRadialUI
extends Control
## 3-sector Ping Wheel (issue #338, KF040): Top-Left `?` QUESTION, Top-Right
## `X`, Bottom `!` ALERT, Center `[B] TO CANCEL`. Extracted from hud.gd so the
## HUD keeps only ping delegation (open/close/is_open/get_active_pings).
##
## Sector geometry (screen coords, 0 deg = east, clockwise positive):
## dividers at 150 / 270 / 30 deg, so QUESTION spans (150, 270] (upper-left),
## the X ping spans the top-right remainder, ALERT spans (30, 150] (bottom).

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
## Number of radial sectors; hud.gd sizes its labels from this.
const LABEL_COUNT: int = 3
const COLORS: Array[Color] = [
	Color(0.62, 0.72, 1.00, 0.96),
	Color(0.75, 0.78, 0.88, 0.96),
	Color(1.00, 0.82, 0.45, 0.96),
]

var selected_idx: int = 0


func _ready() -> void:
	# M07 (#378): redraw on a device swap so any device-dependent drawing
	# (and the HUD-owned cancel label fed by cancel_text()) can never go
	# stale while the wheel is open.
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and not ic.is_connected("device_changed", _on_input_device_changed)):
		ic.connect("device_changed", _on_input_device_changed)


func _exit_tree() -> void:
	var ic: Node = get_node_or_null("/root/InputContext")
	if (ic != null
			and ic.has_signal("device_changed")
			and ic.is_connected("device_changed", _on_input_device_changed)):
		ic.disconnect("device_changed", _on_input_device_changed)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r_out: float = 98.0
	var r_in: float = 34.0
	draw_circle(c, r_out, Color(0.025, 0.058, 0.080, 0.82))
	draw_arc(c, r_out, 0.0, TAU, 56, Color(0.30, 0.76, 0.78, 0.85), 2.0, true)
	draw_arc(c, r_in, 0.0, TAU, 36, Color(0.30, 0.76, 0.78, 0.70), 1.6, true)
	# Dividers between the 3 sectors (150 / 270 / 30 deg).
	for deg: float in [150.0, 270.0, 30.0]:
		var ang: float = deg_to_rad(deg)
		var d: Vector2 = Vector2(cos(ang), sin(ang))
		draw_line(c + d * r_in, c + d * r_out, Color(0.30, 0.76, 0.78, 0.45), 1.5, true)
	# Highlight selected wedge (120 deg wide, centered on the sector middle).
	var sel_center_deg: float = [210.0, 330.0, 90.0][clampi(selected_idx, 0, LABEL_COUNT - 1)]
	var a0: float = deg_to_rad(sel_center_deg - 58.0)
	var a1: float = deg_to_rad(sel_center_deg + 58.0)
	var col: Color = COLORS[clampi(selected_idx, 0, COLORS.size() - 1)]
	draw_arc(
		c,
		(r_in + r_out) * 0.5,
		a0,
		a1,
		24,
		Color(col.r, col.g, col.b, 0.34),
		r_out - r_in - 4.0,
		true,
	)
	draw_arc(c, r_out, a0, a1, 24, col, 3.6, true)


func _on_input_device_changed(_device: String) -> void:
	queue_redraw()


## Routed sector label, same order as COLORS (single-line string audit).
static func sector_label(idx: int) -> String:
	match clampi(idx, 0, LABEL_COUNT - 1):
		0:
			return UIStringsScript.loc("Question").to_upper()
		1:
			return "X"
		_:
			return UIStringsScript.loc("Alert").to_upper()


## Center cancel line: `[B] TO CANCEL` on pad, `[CTRL] TO CANCEL` on KBM.
static func cancel_text() -> String:
	return InputGlyphs.bracket("crouch") + " " + UIStringsScript.st_upper("ST_GeneralUI", "Prompt.ToCancel", "To Cancel")


## Sector index for a screen-space angle in degrees (atan2(y, x) convention).
static func sector_for_angle(deg: float) -> int:
	var a: float = fposmod(deg, 360.0)
	if a > 150.0 and a <= 270.0:
		return 0
	if a > 30.0 and a <= 150.0:
		return 2
	return 1
