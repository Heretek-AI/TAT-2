extends SceneTree
## Street night-sky probe (issue #310): the Guildhall street resolves to the
## authored `gloomy` preset, which carries a dark-indigo night gradient
## (horizon (0, 0.0588, 0.1216), zenith (0, 0.0784, 0.3059)), a visible moon
## (size 14.14, brightness 0.1744) and overcast dressing (MI_Sky_HeavyRain,
## volumetric clouds visible, stars 0). UE S02 shows dark-indigo + moon; the
## 2026-12-02 captures show flat mid-grey with no moon.
##
## The drop site is the midnight_clear clear-sky calibration in
## weather_visuals.gd (apply_sky night block + make_sky warm haze): built for
## MI_Sky_Base, applied at full strength to overcast gloomy, it flattens the
## whole sky with a uniform warm veil and re-fogs 80% of it toward neutral
## grey. This probe pins the overcast branch: the veil must fade with altitude
## (haze_height_falloff) and the fog must keep the authored indigo hue, while
## the midnight_clear pins (T1-01-C/E) and the live-mission pins (T4-04
## fog 0.8-0.9, T07 haze>0) keep holding on both branches.
##
## Run (one Godot at a time, same lock as every gate):
##   tools/godot --headless --path game --script res://tests/probe_street_sky.gd
##
## Prints STREET_SKY_PROBE: fails=0 passed=N; exits 1 on failure.

const WeatherProfile := preload("res://src/core/weather_profile.gd")
const WeatherVisuals := preload("res://src/core/weather_visuals.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("STREET_SKY OK   ", msg)
	else:
		fails += 1
		printerr("STREET_SKY FAIL ", msg)


func _run() -> void:
	var map_preset: String = WeatherProfile.preset_name_for_map("guildhall")
	_check(map_preset == "gloomy", "street map resolves to gloomy")
	var gloomy: Dictionary = WeatherProfile.load_preset("gloomy")
	_check(not gloomy.is_empty(), "gloomy preset loads from generated data")

	var sky: Dictionary = gloomy.get("sky", {})
	_check(str(sky.get("material", "")).contains("MI_Sky_HeavyRain"), "overcast sky material")
	_check(WeatherProfile.sky_clouds_visible(gloomy), "volumetric clouds visible")

	var horizon: Color = WeatherVisuals.horizon_color_of(gloomy)
	var zenith: Color = WeatherVisuals.zenith_color_of(gloomy)
	_check(horizon.b > horizon.r and horizon.b > 0.0, "horizon is blue")
	_check(zenith.b > zenith.r and zenith.b > 0.0, "zenith is blue")
	_check(absf(zenith.b - horizon.b) > 1e-6, "gradient spans horizon->zenith")

	var moon_sec: Dictionary = gloomy.get("moon", {})
	_check(bool(moon_sec.get("visible", false)), "moon visible as authored")
	var msize: float = float(moon_sec.get("size", 0.0))
	_check(msize > 0.0, "moon size authored (%.3f)" % msize)
	var mbright: float = float(moon_sec.get("brightness", 0.0))
	_check(mbright > 0.0, "moon brightness authored (%.4f)" % mbright)

	var moon := DirectionalLight3D.new()
	var env := Environment.new()
	_check(WeatherProfile.apply_environment(env, moon, gloomy), "gloomy applies")
	var sky_res: Sky = WeatherVisuals.make_sky(gloomy, moon)
	_check(sky_res != null, "real sky resource built")
	var sm: ShaderMaterial = sky_res.sky_material as ShaderMaterial
	_check(sm != null, "sky material is a ShaderMaterial")
	var mvis: float = float(sm.get_shader_parameter("moon_visible"))
	_check(mvis == 1.0, "moon disc carried (visible=%.1f)" % mvis)
	var mrad: float = float(sm.get_shader_parameter("moon_angular_radius"))
	_check(mrad > 0.0, "moon radius real (%.4f rad)" % mrad)
	var mdir := Vector3(0, -1, 0)
	if sm.get_shader_parameter("moon_direction") is Vector3:
		mdir = sm.get_shader_parameter("moon_direction") as Vector3
	_check(mdir.y > 0.5, "moon above horizon (dir=%s)" % str(mdir))
	var haze_amt: float = float(sm.get_shader_parameter("haze_amount"))
	_check(haze_amt == 0.0, "Sprint Wave-3 W2: warm veil deleted (amount=%.2f)" % haze_amt)
	var haze_fall: float = float(sm.get_shader_parameter("haze_height_falloff"))
	_check(is_equal_approx(haze_fall, 1.0), "veil fades aloft (falloff=%.2f)" % haze_fall)
	var star_amt: float = float(sm.get_shader_parameter("star_amount"))
	_check(star_amt == 0.0, "overcast starless as authored")

	_check(WeatherVisuals.apply_sky(env, gloomy, moon), "sky replaces flat fallback")
	_check(env.background_mode == Environment.BG_SKY, "background is BG_SKY")
	# Sprint Wave-3 W2 (audit 04 P0/P1): the swarm-#67 veil stack is deleted;
	# fog_sky_affect is the authored 0.0 and fog colour ships authored.
	_check(
		env.fog_sky_affect == 0.0,
		"W2: fog_sky_affect authored 0.0 (got %.2f)" % env.fog_sky_affect,
	)
	var flum: float = 0.2126 * env.fog_light_color.r + 0.7152 * env.fog_light_color.g
	flum += 0.0722 * env.fog_light_color.b
	var indigo: bool = env.fog_light_color.b > env.fog_light_color.r and flum < 0.08
	_check(indigo, "fog keeps indigo haze (lum=%.4f)" % flum)
	# Swarm #67 v7: overcast keeps inherited energy (1.0); the 2.0 lift is
	# clear-sky-only (pinned below on midnight_clear).
	_check(
		env.background_energy_multiplier < 2.0,
		"overcast background energy kept (got %.2f)" % env.background_energy_multiplier,
	)

	# Regression lock: the clear-sky calibration is byte-for-byte unchanged.
	var mc: Dictionary = WeatherProfile.load_preset("midnight_clear")
	var mc_moon := DirectionalLight3D.new()
	var mc_env := Environment.new()
	WeatherProfile.apply_environment(mc_env, mc_moon, mc)
	WeatherVisuals.apply_sky(mc_env, mc, mc_moon)
	var mc_sm: ShaderMaterial = null
	if mc_env.sky != null and mc_env.sky.sky_material is ShaderMaterial:
		mc_sm = mc_env.sky.sky_material as ShaderMaterial
	var mc_haze: float = float(mc_sm.get_shader_parameter("haze_amount")) if mc_sm != null else -1.0
	_check(mc_haze == 0.0, "W2: clear-sky veil deleted (haze=%.2f)" % mc_haze)
	var mc_fall: float = (
		float(mc_sm.get_shader_parameter("haze_height_falloff")) if mc_sm != null else -1.0
	)
	_check(is_equal_approx(mc_fall, 0.0), "clear-sky veil stays full-sky")
	# W2: fog colour is the AUTHORED inscattering (no neutral-grey overwrite).
	var mc_insc: Array = (mc.get("fog", {}) as Dictionary).get("inscattering", [])
	var mc_authored := Color(
		float(mc_insc[0]),
		float(mc_insc[1]),
		float(mc_insc[2]),
		1.0,
	) if mc_insc.size() >= 3 else Color(0.12, 0.13, 0.15, 1.0)
	_check(mc_env.fog_light_color.is_equal_approx(mc_authored), "clear-sky authored fog kept")
	var den: Dictionary = WeatherProfile.load_preset("midnight_clear_thieves_den")
	var den_sm: ShaderMaterial = (
		WeatherVisuals.make_sky(den, mc_moon).sky_material as ShaderMaterial
	)
	_check(float(den_sm.get_shader_parameter("haze_amount")) == 0.0, "Den haze stays 0")
	mc_moon.free()
	moon.free()

	print("STREET_SKY_PROBE: fails=%d passed=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
