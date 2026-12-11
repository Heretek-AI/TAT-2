extends SceneTree
## R1 scene-lighting trace test (#284: foyer/parlor +28.4 %, safe room +87.3 %,
## cooler/desaturated, lost red fire glow).
##
## The capture-wave re-measurement (same crop method on merged HEAD) belongs to
## the orchestrator's GPU pass; this test pins every contributor this worker
## traced to a named value, so the next wave measures against fixed anchors
## instead of drifting tunables:
##   * parlor red glow: the fireplace billboard tint resolves to the authored
##     primary flame vector (MI_FireBarrelCenter FlameColor), not the atlas
##     player's secondary `Color 1` — the R1 #284 fix;
##   * tint-chain precedence: an explicit Color1 always wins (candle guard);
##   * the authored-energy mapping (safe-room spot 15 lm -> 1.0, monotonic,
##     floored);
##   * the night grade (AGX + 1.15 exposure), the flat-skylight ambient
##     substitute (gloomy 2.0 -> 0.16), the fog-energy clamp (gloomy 8x, Den
##     2x), and the fog-haze hue preservation at the 0.05 floor.
## Renderer-only deltas (UE Lumen/GI, ACES vs AGX) are separated by
## construction: nothing here asserts a pixel value.
##
## Run (needs game/data/generated, like probe_niagara.gd):
##   tools/godot --headless --path game --script res://tests/test_r1_scene_lighting_trace.gd

const NiagaraLibrary := preload("res://src/core/vfx/niagara_library.gd")
const NiagaraParams := preload("res://src/core/vfx/niagara_params.gd")
const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const WeatherProfile := preload("res://src/core/weather_profile.gd")

var fails: int = 0
var checks: int = 0
var _ll: Node = null


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("R1_SCENE OK ", label)
	else:
		fails += 1
		printerr("R1_SCENE FAIL ", label)


func _run() -> void:
	await process_frame
	_ll = LevelLoaderScript.new()
	root.add_child(_ll)
	await process_frame

	# --- parlor red fire glow (R1 fix) --------------------------------------
	var fire: Color = NiagaraLibrary.material_tint("/Game/Art/Effects/Fireplace/NS_Fireplace")
	_check(absf(fire.r - 0.8) < 0.0001 and absf(fire.g - 0.0778) < 0.0001 and absf(fire.b) < 0.0001,
		"fireplace tint is the authored FlameColor (%.3f, %.4f, %.3f), not the atlas Color 1" % [
			fire.r,
			fire.g,
			fire.b,
		])

	# --- tint-chain precedence (candle guard) --------------------------------
	var both: Color = _ll.call(
		"_niagara_param_colour",
		{ "Color1": Color(1.0, 0.3, 0.0), "Color2": Color(1.0, 0.12, 0.0) },
	)
	_check(both.is_equal_approx(Color(1.0, 0.3, 0.0)),
		"explicit Color1 wins over the late stops (candle fleet unchanged)")
	var late: Color = _ll.call("_niagara_param_colour", { "Color2": Color(0.5, 0.1, 0.0) })
	_check(late.is_equal_approx(Color(0.5, 0.1, 0.0)),
		"late stop resolves when no early colour is authored")
	var none: Color = _ll.call("_niagara_param_colour", {})
	_check(none.a <= 0.0, "no authored colour falls through to the material path")

	# --- authored-energy mapping (safe-room spot anchor) ---------------------
	var e15: float = LevelLoaderScript.light_energy_for_intensity(15.0)
	_check(absf(e15 - 1.0) < 0.0001, "15 lm maps to 1.0 (contract-2 safe-room wall spot)")
	_check(LevelLoaderScript.light_energy_for_intensity(50.0) > e15
		and e15 > LevelLoaderScript.light_energy_for_intensity(3.0),
		"mapping is monotonic (no rank inversions)")
	_check(absf(LevelLoaderScript.light_energy_for_intensity(0.0) - 0.01) < 0.00001,
		"zero intensity hits the floor, never zero-energy black")

	# --- night grade anchors ---------------------------------------------------
	var gloomy: Dictionary = {
		"preset": "gloomy",
		"sky": { "intensity": 2.0, "light_color": [1.0, 1.0, 1.0] },
	}
	_check(WeatherProfile.is_night_preset(gloomy), "gloomy is a night preset")
	_check(not WeatherProfile.is_night_preset({ "preset": "dense_fog_old_manor" }),
		"old manor fog keeps its own grade (no unmeasured edit)")
	_check(absf(float(WeatherProfile.ambient_energy(gloomy)) - 0.16) < 0.0001,
		"flat-skylight substitute: gloomy 2.0 -> 0.16 ambient")
	var grade: Dictionary = WeatherProfile.stage_grade_values(gloomy)
	_check(int(grade.get("tonemap_mode", -1)) == Environment.TONE_MAPPER_AGX
		and absf(float(grade.get("tonemap_exposure", 0.0)) - 1.15) < 0.0001,
		"night grade is AGX at 1.15 exposure (KF16 gate calibration)")

	# --- fog-energy clamp anchors ----------------------------------------------
	_check(absf(WeatherProfile._clamped_fog_compensation(29.9, false, { "preset": "gloomy" }) - 8.0) < 0.0001,
		"gloomy fog compensation clamps at 8x (cool interior wash anchor)")
	_check(absf(WeatherProfile._clamped_fog_compensation(13.4, false, { "preset": "midnight_clear_thieves_den" }) - 2.0) < 0.0001,
		"den fog compensation caps at 2x (no blue attic veil)")
	# Sprint Wave-3 W2 (audit 04 P1): no luminance floor; authored hue verbatim.
	var haze: Variant = WeatherProfile.fog_haze_color({ "sky": { "cloud_color": [0.2549, 0.2627, 0.2784] } })
	_check(haze is Color and absf((haze as Color).g - 0.2627) < 0.006
		and absf((haze as Color).r / maxf((haze as Color).g, 0.0001) - 0.2549 / 0.2627) < 0.05,
		"fog haze keeps the authored hue at the authored luminance (got %s)" % str(haze))

	print("R1_SCENE %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	_ll.queue_free()
	await process_frame
	quit(0 if fails == 0 else 1)
