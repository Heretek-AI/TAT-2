extends SceneTree
## #280 wire crank curve + grapple arrive distance probe. Standalone SceneTree.

var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		fails += 1


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func() -> void:
		printerr("WIRE_CRANK_CURVE TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present")
	if gd == null:
		print("WIRE_CRANK_CURVE SUMMARY: fails=", fails)
		quit(1 if fails > 0 else 0)
		return
	# Authored curve row: extracted/json/.../CT_WireCrank.json CrankDuration
	# Keys [{Time 0.0, Value 6.0}, {Time 2.0, Value 4.0}].
	var d0: float = float(gd.call("eval_curve", "CT_WireCrank", "CrankDuration", 0.0, 6.0))
	var d2: float = float(gd.call("eval_curve", "CT_WireCrank", "CrankDuration", 2.0, 6.0))
	_check(is_equal_approx(d0, 6.0), "crank dur @ level 0 = 6.0 (got %f)" % d0)
	_check(is_equal_approx(d2, 4.0), "crank dur @ level 2 = 4.0 (got %f)" % d2)
	_check(
		not is_equal_approx(d0, d2),
		"crank dur differs across curve levels (%f vs %f)" % [d0, d2],
	)

	# Pin GRAPPLE_ARRIVE_DIST to the authored value chosen (1.0 m).
	var src: String = ""
	var sf: FileAccess = FileAccess.open("res://src/player/thief_character.gd", FileAccess.READ)
	if sf != null:
		src = sf.get_as_text()
		sf.close()
	var idx: int = src.find("const GRAPPLE_ARRIVE_DIST:")
	var line: String = ""
	if idx >= 0:
		var nl: int = src.find("\n", idx)
		line = src.substr(idx, (nl - idx) if nl >= 0 else 80)
	_check(line.find("1.0") >= 0, "GRAPPLE_ARRIVE_DIST pinned to 1.0 (line: %s)" % line)

	# Port decision constant present.
	_check(src.find("WIRE_CRANK_LEVEL") >= 0, "WIRE_CRANK_LEVEL port decision constant present")

	print("WIRE_CRANK_CURVE SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
