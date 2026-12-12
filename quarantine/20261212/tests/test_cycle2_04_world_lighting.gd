extends SceneTree
## Cycle 2 Phase C (04_world_lighting) regression test for C2-04-2/-4/-5.
##
## - C2-04-2 (MISMATCH): main_menu.gd stamped invented second-writer env
##   values after apply_sky (background_energy 1.8, magenta fog, density
##   0.0015, fog_sky_affect 0.5, aerial 0.4, ambient sky contribution 0.35)
##   with no UE field among Engine.hpp:14622-14652. The menu must route
##   fog/ambient/background energy through WeatherProfile.apply_environment
##   (single owner; fog_sky_affect = FOG_SKY_AFFECT_FLOOR = 0.0, energy 1.0)
##   and apply_sky only swaps the sky.
## - C2-04-5 (INVENTED): _authored_sky_color multiplied by Overall
##   unconditionally. DXIL funnel (evidence11) has no Overall x
##   Horizon/Zenith multiply; BP sets Overall only on the flat branch
##   (stmts 72-75), curve branch keeps MI (1,1,1,1). Overall must be
##   flat-branch-only: a preset carrying horizon_curve_gradient must NOT
##   get its horizon/zenith multiplied by overall_color.
## - C2-04-4 (MISMATCH): shader curve branch blends raw curve_rgb against
##   Overall-scaled zenith (magnitude split). Ticket: implement absolute-
##   colour single funnel or downgrade claim; view-up remap stays a
##   labelled PORT_DECISION literal at the remap line. This test pins that
##   the remap site carries the PORT_DECISION label + DXIL cite and that
##   GM make_sky with a gradient uploads true_absolute endpoints for the
##   curve branch (curve_rgb unchanged; flat endpoints still exist).
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle2_04_world_lighting.gd

const WV := preload("res://src/core/weather_visuals.gd")
const WeatherProfile := preload("res://src/core/weather_profile.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _preset_with_gradient() -> Dictionary:
	var channels: Array = []
	for _ci: int in range(3):
		var keys: Array = []
		for t: float in [-0.788811, 0.813163]:
			keys.append({
				"time": t, "value": 0.5,
				"arrive_tangent": 0.0, "leave_tangent": 0.0,
				"interp": "Cubic",
			})
		channels.append(keys)
	return {
		"preset": "c2_04_curve_probe",
		"weather_tag": "Weather.Type.MidnightClear",
		"moon_light": {"pitch": -45.0, "yaw": 40.0},
		"sky": {
			"material": "/Game/Art/Environment/Weather/Skybox/MI_Sky_Base",
			"overall_color": [0.001, 0.001, 0.001],
			"horizon_color": [1.9796, 2.5866, 3.0],
			"zenith_color": [0.003, 0.0096, 0.026],
			"horizon_falloff": 3.0,
			"horizon_curve_gradient": {"channels_rgb": channels},
		},
		"moon": {"visible": true},
	}


func _preset_flat() -> Dictionary:
	var p: Dictionary = _preset_with_gradient()
	var sky: Dictionary = (p["sky"] as Dictionary).duplicate(true)
	sky.erase("horizon_curve_gradient")
	p["sky"] = sky
	p["preset"] = "c2_04_flat_probe"
	return p


func _initialize() -> void:
	# ---- C2-04-2: menu env must not carry invented second-writer values ----
	var menu_src: String = FileAccess.get_file_as_string("res://src/ui/main_menu.gd")
	_check(not menu_src.is_empty(), "C2-04-2a main_menu.gd readable",
		"C2-04-2a main_menu.gd empty")
	var mnorm: String = menu_src.replace(" ", "").replace("\t", "")
	# Each invented literal/value must be gone from the menu source.
	_check(not mnorm.contains("background_energy_multiplier=1.8"),
		"C2-04-2b menu drops background_energy_multiplier=1.8",
		"C2-04-2b menu still stamps background_energy_multiplier=1.8")
	_check(not mnorm.contains("fog_sky_affect=0.5"),
		"C2-04-2c menu drops fog_sky_affect=0.5 (no UE field; Engine.hpp:14622-14652)",
		"C2-04-2c menu still stamps fog_sky_affect=0.5")
	_check(not mnorm.contains("fog_density=0.0015"),
		"C2-04-2d menu drops fog_density=0.0015 (authored FogDensity=0.02 via profile)",
		"C2-04-2d menu still stamps fog_density=0.0015")
	_check(not mnorm.contains("fog_aerial_perspective=0.4"),
		"C2-04-2e menu drops fog_aerial_perspective=0.4",
		"C2-04-2e menu still stamps fog_aerial_perspective=0.4")
	_check(not mnorm.contains("fog_light_color=Color(0.25,0.08,0.32)"),
		"C2-04-2f menu drops magenta fog_light_color",
		"C2-04-2f menu still stamps magenta fog_light_color")
	_check(not mnorm.contains("ambient_light_sky_contribution=0.35"),
		"C2-04-2g menu drops ambient_light_sky_contribution=0.35 second writer",
		"C2-04-2g menu still stamps ambient_light_sky_contribution=0.35")
	_check(not mnorm.contains("25x") and not mnorm.contains("25×"),
		"C2-04-2h stale '25x night lift' comment deleted",
		"C2-04-2h stale 25x comment still present")
	_check(mnorm.contains("apply_environment(e,_menu_moon,_menu_preset)")
			or mnorm.contains("apply_environment(e,_menu_preset"),
		"C2-04-2i menu routes fog/ambient/energy through WeatherProfile.apply_environment",
		"C2-04-2i menu does not call WeatherProfile.apply_environment")

	# Behavioural leg: apply_environment is the single owner -- after it,
	# authored fog/energy semantics hold (fog_sky_affect floor 0.0, energy
	# untouched at 1.0). A menu-style stamp would violate both.
	var preset: Dictionary = _preset_flat()
	var env := Environment.new()
	var moon_l := DirectionalLight3D.new()
	env.background_energy_multiplier = 1.0
	WeatherProfile.apply_environment(env, moon_l, preset)
	_check(absf(env.fog_sky_affect) < 1e-9,
		"C2-04-2j apply_environment leaves fog_sky_affect at floor 0.0",
		"C2-04-2j fog_sky_affect=%f != 0.0" % env.fog_sky_affect)
	_check(absf(env.background_energy_multiplier - 1.0) < 1e-9,
		"C2-04-2k apply_environment does not stamp background energy (stays 1.0)",
		"C2-04-2k background_energy_multiplier=%f != 1.0" % env.background_energy_multiplier)

	# ---- C2-04-5: Overall multiply is flat-branch-only ----
	# Curve branch: authored absolute colour, NOT Overall-multiplied. The
	# pre-existing _tone_safe HDR guard (max-channel normalise for >1.0
	# uploads) still applies, so expect (1.9796,2.5866,3.0)/3.0 exactly --
	# the key pin is that it is ~1000x the 0.001-Overall product, not the
	# 0.002-class value the unconditional multiply produced.
	var curve_h: Color = WV.horizon_color_of(_preset_with_gradient())
	_check(absf(curve_h.r - 1.9796 / 3.0) < 1e-6 and absf(curve_h.g - 2.5866 / 3.0) < 1e-6
			and absf(curve_h.b - 1.0) < 1e-6 and curve_h.b > 0.5,
		"C2-04-5a curve preset horizon NOT Overall-multiplied (tone-safe absolute, got %s)" % str(curve_h),
		"C2-04-5a curve horizon still Overall-multiplied: %s" % str(curve_h))
	var curve_z: Color = WV.zenith_color_of(_preset_with_gradient())
	_check(absf(curve_z.r - 0.003) < 1e-9 and absf(curve_z.g - 0.0096) < 1e-9
			and absf(curve_z.b - 0.026) < 1e-9,
		"C2-04-5b curve preset zenith NOT Overall-multiplied (got %s)" % str(curve_z),
		"C2-04-5b curve zenith still Overall-multiplied: %s" % str(curve_z))
	var flat_h: Color = WV.horizon_color_of(_preset_flat())
	_check(absf(flat_h.r - 0.0019796) < 1e-7 and absf(flat_h.b - 0.003) < 1e-7,
		"C2-04-5c flat preset horizon still Overall-multiplied (stmts 72-75) (got %s)" % str(flat_h),
		"C2-04-5c flat horizon lost its Overall multiply: %s" % str(flat_h))

	# make_sky curve branch: gradient uploaded, endpoints absolute.
	var sky: Sky = WV.make_sky(_preset_with_gradient(), moon_l)
	var mat: ShaderMaterial = sky.sky_material as ShaderMaterial
	_check(float(mat.get_shader_parameter("sky_gradient_enabled")) > 0.5,
		"C2-04-5d curve preset uploads sky_gradient_enabled",
		"C2-04-5d curve preset does not enable gradient branch")
	var up_h: Variant = mat.get_shader_parameter("horizon_color")
	var up_r: float = -1.0
	if up_h is Color:
		up_r = (up_h as Color).r
	elif up_h is Vector3:
		up_r = (up_h as Vector3).x
	_check(absf(up_r - 1.9796 / 3.0) < 1e-6,
		"C2-04-5e curve upload horizon_color is absolute tone-safe (no Overall)",
		"C2-04-5e curve upload horizon_color still Overall-scaled: %s" % str(up_h))

	# Sun-height upload: BP RefreshMaterial stmt10 MapRangeUnclamped(
	# Pitch,0,-90,0,1) (04-45) — pitch -45 -> t 0.5.
	var sun_v: Variant = mat.get_shader_parameter("sky_sun_height")
	_check((sun_v is float or sun_v is int) and absf(float(sun_v) - 0.5) < 1e-6,
		"C2-04-4e make_sky uploads sky_sun_height = -pitch/90 (0.5 at pitch -45)",
		"C2-04-4e sky_sun_height wrong: %s" % str(sun_v))

	# ---- C2-04-4: sun-height evaluation, no view-up remap (DXIL evidence11) ----
	var sh: String = FileAccess.get_file_as_string("res://src/core/tat_sky.gdshader")
	_check(not sh.is_empty(), "C2-04-4a tat_sky.gdshader readable", "C2-04-4a shader empty")
	var shnorm: String = sh.replace(" ", "").replace("\t", "")
	_check(not shnorm.contains("mix(-0.788811,0.813163,gt)")
			and not shnorm.contains("clamp((up+1.0)*0.5")
			and shnorm.contains("_sky_gradient(sky_sun_height)"),
		"C2-04-4b curve evaluated at sky_sun_height (BP stmts31/34/37), view-up remap deleted",
		"C2-04-4b view-up remap still present or sun-height eval missing")
	_check(sh.contains("aba091e") or sh.contains("evidence11") or sh.contains("DXIL"),
		"C2-04-4c remap cites DXIL/evidence11 (no invented equivalence claim)",
		"C2-04-4c remap has no DXIL cite")
	# Curve branch must not blend a raw curve against an Overall-scaled
	# zenith in a different magnitude class: with Overall stripped on the
	# curve branch, both endpoints are absolute authored colours.
	_check(shnorm.contains("mix(z_scaled,curve_rgb,w)")
			and shnorm.contains("_sky_gradient(sky_sun_height)"),
		"C2-04-4d curve branch blends zenith<->curve_rgb at sun-height (single DXIL funnel)",
		"C2-04-4d unexpected curve blend shape in shader")

	print("CYCLE2_04_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)
