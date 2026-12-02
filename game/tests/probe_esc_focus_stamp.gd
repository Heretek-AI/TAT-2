extends SceneTree
## Headless probe for issue #281: every UI screen that consumes Escape must
## stamp FocusNav.mark_escape_consumed() on that frame, otherwise the HUD pause
## menu opens behind it (AGENTS.md suite-112 trap).
##
## Static source scan over game/src/ui/*.gd: a file that (a) declares a Control
## or CanvasLayer and (b) handles KEY_ESCAPE must call
## FocusNav.mark_escape_consumed(). Prints ESC_FOCUS_STAMP_PROBE: PASS/FAIL.

const UI_DIR: String = "res://src/ui"


func _init() -> void:
	var checked: int = 0
	var bad: Array[String] = []
	var dir: DirAccess = DirAccess.open(UI_DIR)
	if dir == null:
		print("ESC_FOCUS_STAMP_PROBE: FAIL reason=no_dir")
		quit(1)
		return
	var names: PackedStringArray = dir.get_files()
	for name_v: Variant in names:
		var name: String = str(name_v)
		if not name.ends_with(".gd"):
			continue
		if name == "focus_nav.gd" or name == "hud.gd":
			continue
		var path: String = UI_DIR + "/" + name
		var text: String = FileAccess.get_file_as_string(path)
		if text == "":
			continue
		# Only Control/CanvasLayer screens count.
		if not (_is_control_script(text)):
			continue
		# Only screens that actually handle Escape.
		if text.find("KEY_ESCAPE") < 0 and text.find('is_action_pressed("pause")') < 0 \
				and text.find('is_action_just_pressed("pause")') < 0:
			continue
		checked += 1
		if text.find("mark_escape_consumed") < 0:
			bad.append(name)
	if bad.is_empty():
		print("ESC_FOCUS_STAMP_PROBE: PASS checked=%d bad=0" % checked)
	else:
		print("ESC_FOCUS_STAMP_PROBE: FAIL checked=%d bad=%d %s" % [checked, bad.size(), str(bad)])
	quit(0 if bad.is_empty() else 1)


func _is_control_script(text: String) -> bool:
	for line: String in text.split("\n"):
		var s: String = line.strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		if s.begins_with("extends "):
			return s == "extends Control" or s == "extends CanvasLayer"
		# class_name lines may precede extends; keep scanning.
	return false
