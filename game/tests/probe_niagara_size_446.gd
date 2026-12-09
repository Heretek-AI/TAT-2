extends SceneTree
## #446: Niagara per-instance size precedence (authored beats the guessed band).
##
## `level_loader.gd` used to inline the size decision, so two size authorities
## existed with no test: the authored `User.Scale` / `User.SpriteSize` values and
## the catalogue's guessed complexity-class band (PORT_DECISION guessed size).
## The decision is now `niagara_instance_size(params)`, and this probe pins it:
##
##   1. `User.SpriteSize` (fairy fleet 40 = 40 cm) marks the size ABSOLUTE, so the
##      guessed band can never be used for that placement.
##   2. `User.Scale` (candle 5,10 cm) wins over SpriteSize and is absolute.
##   3. `SpriteScaleMultiply` multiplies the resolved size.
##   4. No user size at all -> NOT absolute, i.e. the band is the documented
##      fallback for that case only.
##
## Run: tools/godot --headless --path game --script res://tests/probe_niagara_size_446.gd

const LOADER_PATH := "res://src/core/level_loader.gd"
const NIAGARA_PARAMS := "res://data/generated/vfx/niagara_overrides.json"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var loader_scr: GDScript = load(LOADER_PATH) as GDScript
	_check(loader_scr != null and loader_scr.has_method("niagara_instance_size"),
		"loader exposes niagara_instance_size()", "pure size function missing")
	if loader_scr == null or not loader_scr.has_method("niagara_instance_size"):
		print("NIAGARA_SIZE_446_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return

	# 1. SpriteSize 40 -> 0.40 m, absolute (band never consulted).
	var r1: Dictionary = loader_scr.call(
		"niagara_instance_size",
		{ "SpriteSize": 40.0 },
	) as Dictionary
	print("NIAGARA_SIZE sprite_size=", r1)
	_check(bool(r1.get("abs", false)) == true,
		"SpriteSize marks the size absolute (guessed band is bypassed)",
		"abs=%s for SpriteSize - the band would override authored size" % str(r1.get("abs")))
	var s1: Vector2 = r1.get("scale", Vector2.ZERO) as Vector2
	_check(is_equal_approx(s1.x, 0.40) and is_equal_approx(s1.y, 0.40),
		"SpriteSize 40 reads as 0.40 m (UE centimetres, PORT_DECISION)",
		"scale=%s (want 0.40,0.40)" % str(s1))

	# 2. Scale (candle 5,10) wins over SpriteSize and is absolute.
	var r2: Dictionary = loader_scr.call("niagara_instance_size",
		{ "Scale": Vector2(5.0, 10.0), "SpriteSize": 40.0 }) as Dictionary
	var s2: Vector2 = r2.get("scale", Vector2.ZERO) as Vector2
	_check(bool(r2.get("abs", false)) == true and is_equal_approx(s2.x, 0.05) and is_equal_approx(s2.y, 0.10),
		"Scale (5,10 cm) beats SpriteSize and is absolute (%s)" % str(s2),
		"scale=%s abs=%s" % [str(s2), str(r2.get("abs"))])

	# 3. SpriteScaleMultiply multiplies the resolved size.
	var r3: Dictionary = loader_scr.call("niagara_instance_size",
		{ "SpriteSize": 40.0, "SpriteScaleMultiply": 1.1 }) as Dictionary
	var s3: Vector2 = r3.get("scale", Vector2.ZERO) as Vector2
	_check(is_equal_approx(s3.x, 0.44) and is_equal_approx(s3.y, 0.44),
		"SpriteScaleMultiply 1.1 multiplies the authored size to 0.44 (%s)" % str(s3),
		"scale=%s (want 0.44)" % str(s3))

	# 4. No user size -> NOT absolute, so the band is the only source.
	var r4: Dictionary = loader_scr.call("niagara_instance_size", {}) as Dictionary
	_check(bool(r4.get("abs", true)) == false,
		"no user size leaves the size relative (band fallback applies only here)",
		"abs=%s with no authored size - a guess would be labelled absolute" % str(r4.get("abs")))

	# Data census: at least one placed system really carries SpriteSize, so the
	# precedence above is not hypothetical.
	var doc: Variant = null
	if FileAccess.file_exists(NIAGARA_PARAMS):
		doc = JSON.parse_string(FileAccess.get_file_as_string(NIAGARA_PARAMS))
	var sprite_size_hits: int = 0
	var scale_hits: int = 0
	if doc is Dictionary:
		var text: String = JSON.stringify(doc)
		sprite_size_hits = text.count("\"SpriteSize\"")
		scale_hits = text.count("\"Scale\"")
	print("NIAGARA_SIZE_446 data SpriteSize=%d Scale=%d" % [sprite_size_hits, scale_hits])
	_check(sprite_size_hits > 0, "authored SpriteSize appears in the decoded parameter data (%d)" % sprite_size_hits,
		"no SpriteSize in the decoded parameters - the precedence would be dead code")

	await process_frame
	print("NIAGARA_SIZE_446_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
