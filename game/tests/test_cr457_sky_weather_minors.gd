extends SceneTree
## CR-M7 (PR #457 minors, sky/weather cluster) regression test.
##
## 1. tat_sky.gdshader / weather_visuals.gd interp packing: UE stores
##    InterpMode on the key that STARTS a segment (game_data.gd _eval_keys,
##    parse_curves.py doc), so segment i must use key i's flag. The old
##    packing used the END key (key i+1), which made the final segment
##    linear off the terminal key's mode (shipped gradients author
##    Cubic...Cubic,Linear -> the last segment must stay Cubic).
## 2. weather_profile.gd sky_clouds_visible (and moon_disc_visible):
##    authored `false` is a valid value, never counted as invalid data;
##    absent/invalid still fail closed AND count.
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cr457_sky_weather_minors.gd

const WeatherProfile := preload("res://src/core/weather_profile.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	# --- (1) shader must select the segment from its STARTING key ---
	var src: String = FileAccess.get_file_as_string("res://src/core/tat_sky.gdshader")
	_check(not src.is_empty(), "CM7-0 tat_sky.gdshader readable",
		"CM7-0 tat_sky.gdshader empty/unreadable")
	var norm: String = src.replace(" ", "").replace("\t", "")
	_check(norm.contains("lin0.x);") and norm.contains("l0.x,a0.y,lin0.x"),
		"CM7-1 segment 0 uses lin0.x (starting key 0)",
		"CM7-1 segment 0 does not use lin0.x (starting-key flag)")
	_check(norm.contains("lin1.y);") and norm.contains("l1.y,a1.z,lin1.y"),
		"CM7-2 final segment uses lin1.y (starting key 4), not the terminal key flag",
		"CM7-2 final segment does not use lin1.y")

	# --- (1b) uploader must pack START-key flags ---
	var vis: String = FileAccess.get_file_as_string("res://src/core/weather_visuals.gd")
	var vnorm: String = vis.replace(" ", "").replace("\t", "")
	_check(vnorm.contains("Vector3(_lin[0],_lin[1],_lin[2])"),
		"CM7-3 uploader packs linear0 = _lin[0],_lin[1],_lin[2]",
		"CM7-3 uploader does not pack start-key linear0")
	_check(vnorm.contains("Vector3(_lin[3],_lin[4],0.0)"),
		"CM7-4 uploader packs linear1 = _lin[3],_lin[4],pad",
		"CM7-4 uploader does not pack start-key linear1")

	# --- (2) authored false is valid, not invalid data ---
	var base: int = WeatherProfile.invalid_value_total()
	var p_false: Dictionary = {
		"preset": "cm7_false",
		"sky": { "volumetric_cloud_visible": false },
	}
	var clouds_false: bool = WeatherProfile.sky_clouds_visible(p_false)
	_check(not clouds_false, "CM7-5 authored false -> clouds not visible",
		"CM7-5 authored false wrongly reports clouds visible")
	var after_false: int = WeatherProfile.invalid_value_total()
	_check(after_false == base,
		"CM7-6 authored false not counted invalid (total %d)" % base,
		"CM7-6 authored false counted invalid: %d -> %d" % [base, after_false])

	var p_moon_false: Dictionary = { "preset": "cm7_moon_false", "moon": { "visible": false } }
	var moon_false: bool = WeatherProfile.moon_disc_visible(p_moon_false)
	_check(not moon_false, "CM7-7 authored moon false -> disc not visible",
		"CM7-7 authored moon false wrongly reports disc visible")
	_check(WeatherProfile.invalid_value_total() == base,
		"CM7-8 authored moon false not counted invalid",
		"CM7-8 authored moon false counted invalid: total %d" % WeatherProfile.invalid_value_total())

	# Absent/invalid still fail closed AND count (guard against overcorrection).
	var p_absent: Dictionary = { "preset": "cm7_absent", "sky": {} }
	_check(not WeatherProfile.sky_clouds_visible(p_absent),
		"CM7-9 absent cloud visibility fails closed",
		"CM7-9 absent cloud visibility not fail-closed")
	_check(WeatherProfile.invalid_value_total() == base + 1,
		"CM7-10 absent cloud visibility still counted invalid",
		"CM7-10 absent cloud visibility not counted: total %d" % WeatherProfile.invalid_value_total())
	var p_bad: Dictionary = { "preset": "cm7_bad", "sky": { "volumetric_cloud_visible": "yes" } }
	_check(not WeatherProfile.sky_clouds_visible(p_bad),
		"CM7-11 invalid cloud visibility fails closed",
		"CM7-11 invalid cloud visibility not fail-closed")
	_check(WeatherProfile.invalid_value_total() == base + 2,
		"CM7-12 invalid cloud visibility still counted invalid",
		"CM7-12 invalid cloud visibility not counted: total %d" % WeatherProfile.invalid_value_total())

	print("CR457_SKY_WEATHER_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)
