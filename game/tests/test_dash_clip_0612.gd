extends SceneTree
## Swarm gadgets/tools (A11): dash FP clip must resolve to the authored
## AN_Thief_Dash_F_Montage (extracted/json/Art/Animation/Thief/Anim/Gear/
## Dash/AN_Thief_Dash_F_Montage.json: 0.283333 s, AnimPlayRate 1.0).
## Pre-fix _fp_play_action("dash") no-ops (no FP_TOOL_CLIPS["dash"] entry).
## Also pins PLAYED_MONTAGE_LENGTHS census holds the dash entry (producer
## rerun_tests.py expects the table assert to keep passing).
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_dash_clip_0612.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("DASH_CLIP_0612 TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var Lib: GDScript = load("res://src/core/animation_library.gd") as GDScript
	_check(Lib != null, "dash clip: animation_library.gd loads", "dash clip: animation_library.gd failed to load")
	if Lib == null:
		print("DASH_CLIP_0612 SUMMARY: fails=", fails)
		quit(1)
		return
	var lib: RefCounted = Lib.new()
	_check(bool(lib.call("has_fp_role", "dash")),
		"dash clip: has_fp_role('dash') true (FP_TOOL_CLIPS['dash'] entry)",
		"dash clip REGRESSION: has_fp_role('dash') false (A11: _fp_play_action('dash') no-ops)")
	_check(str(lib.call("fp_clip_for_role", "dash")) == "AN_Thief_Dash_F_Montage",
		"dash clip: fp role maps to authored AN_Thief_Dash_F_Montage",
		"dash clip REGRESSION: fp role maps to '%s' (want AN_Thief_Dash_F_Montage)" % str(lib.call("fp_clip_for_role", "dash")))
	var census: Dictionary = Lib.PLAYED_MONTAGE_LENGTHS
	_check(census.has("AN_Thief_Dash_F_Montage") and absf(float(census["AN_Thief_Dash_F_Montage"]) - 0.283333) < 1e-3,
		"dash clip: PLAYED_MONTAGE_LENGTHS pins AN_Thief_Dash_F_Montage ~= 0.2833",
		"dash clip REGRESSION: PLAYED_MONTAGE_LENGTHS missing/wrong for AN_Thief_Dash_F_Montage")
	print("DASH_CLIP_0612 SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
