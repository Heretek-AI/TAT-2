extends SceneTree
## Issue #257: Guildhall contract HUD safe-house marker.

const HUD_PATH := "res://src/ui/hud.gd"
const ICON_PATH := "res://assets/ue/Raw/Art/UI/Icons/T_Glyph_SafeRoom.png"

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	await process_frame
	var hud_scr: GDScript = load(HUD_PATH) as GDScript
	var hud: CanvasLayer = hud_scr.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame

	var marker: Variant = hud.get("safe_room_marker")
	_check(marker != null, "safe_room_marker node created", "safe_room_marker is null")
	if marker == null:
		print("SAFEHOUSE_MARKER FAIL fails=", fails)
		quit()
		return

	hud.set("safe_room_linked", false)
	await process_frame
	_check(marker.visible == false,
		"unlinked: safe_room_marker.visible == false",
		"unlinked: visible=%s (expected false)" % str(marker.visible))

	hud.set("safe_room_linked", true)
	await process_frame
	_check(marker.visible == true,
		"linked: safe_room_marker.visible == true",
		"linked: visible=%s (expected true)" % str(marker.visible))
	_check(marker.texture != null,
		"linked: safe_room_marker.texture != null",
		"linked: texture is null")
	if marker.texture != null:
		_check(str(marker.texture.resource_path) == ICON_PATH,
			"linked: icon path == %s" % ICON_PATH,
			"linked: icon path=%s (expected %s)" % [str(marker.texture.resource_path), ICON_PATH])

	hud.call("set_safe_room_linked", false)
	await process_frame
	_check(marker.visible == false,
		"set_safe_room_linked(false) hides marker",
		"set_safe_room_linked(false) did not hide marker")

	hud.call("set_safe_room_linked", true)
	await process_frame
	_check(marker.visible == true,
		"set_safe_room_linked(true) shows marker",
		"set_safe_room_linked(true) did not show marker")

	if fails == 0:
		print("SAFEHOUSE_MARKER PASS checks=7 fails=0 icon=%s" % ICON_PATH)
	else:
		print("SAFEHOUSE_MARKER FAIL fails=%d" % fails)
	quit()
