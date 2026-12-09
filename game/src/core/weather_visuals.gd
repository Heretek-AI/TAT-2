extends RefCounted
## Real night sky + weather-driven rain from the extracted TAT presets.
##
## Every visual comes from `game/data/generated/weather/*.json` (parsed by
## weather_profile.gd); fields absent from the JSON keep engine defaults and
## are never invented. Procedural stand-ins (star sparkle, cloud haze, moon
## panorama framing, rain particle counts) are labelled APPROXIMATE below and
## in tat_sky.gdshader.
##
## UE -> Godot value mapping used here:
## - Sky gradient: authored_colour * sky.overall_color, where authored_colour
##   is sky.horizon_color / sky.zenith_color. The multiplier is applied
##   exactly once, and only to a colour that came from horizon_color,
##   zenith_color or background_color.
##   Missing horizon falls back to sky.background_color, then to the authored
##   zenith darkened x0.55 (multiplied by overall_color when present), then to
##   sky.overall_color returned UNMULTIPLIED (that colour already is the
##   multiplier, so multiplying again would square it), then to
##   FALLBACK_HORIZON. Missing zenith falls back to the authored horizon
##   darkened x0.6 (multiplied by overall_color when present), then to
##   sky.overall_color returned UNMULTIPLIED, then to FALLBACK_ZENITH.
##   (The JSON carries only horizon/zenith/overall colors;
##   background_color/zenith aliases are accepted defensively.)
##   sky.overall_color is UE M_Sky's Overall Color multiplier (e.g.
##   midnight_clear 0.001), so the authored HDR horizon [1.9796, 2.5866, 3.0]
##   becomes a legitimately very dark night gradient and is not re-brightened.
##   APPROXIMATE fallback only when a preset has no authored overall_color:
##   the HDR colour is normalised by its max channel (not divided by 255)
##   before upload, because the cooked M_Sky curve cannot be recovered.
##   In-range values pass through unchanged on that fallback path.
## - Moon disc: placed along the moon DirectionalLight3D's +Z axis (the axis
##   the light shines from). moon.size is the authored SM_Moon static-mesh
##   RelativeScale3D.x; the real angular DIAMETER comes from the sphere
##   geometry: 2 * asin(sphere_radius * size / (orbit_distance +
##   moon.distance_offset)). A preset with no authored size keeps the 6-degree
##   fallback. moon.visible == false hides the disc. The disc maps the whole
##   real T_Moon_D lunar panorama onto the visible hemisphere (4096x2048
##   equirectangular, atan/acos UV over the near hemisphere nz >= 0); the
##   cooked M_Moon / MI_Moon_Base materials kept the texture but no UV framing
##   rect, so the hemisphere mapping is APPROXIMATE.
##   Tint = moon.emissive (the authored MoonlightEmissiveColor tint; the
##   binding to the disc material is INFERRED), else moon.color (the authored
##   `Sun / Moon Color` sky term), else the directional light colour
##   (moon_light.color). Energy =
##   clamp(0.3 + 0.5 * moon.brightness, 0.25, 2.0) (UE brightness spans
##   0.15-50, so the compressive map is APPROXIMATE). The sky-light intensity
##   is an ambient term and deliberately does not scale the disc.
## - Stars: sky.stars_brightness drives a sparse procedural term only when it
##   is > 0 (star_amount = clamp(brightness / 8, 0, 1); thieves_den 3.0 reads
##   0.375, 0 disables). Guildhall's midnight_clear (10.0 -> 1.0) is scaled by
##   MIDNIGHT_CLEAR_STAR_SCALE (0.12 -> 0.15) because the authored UE star
##   colour is black and the reference is starless. APPROXIMATE: hash
##   sparkle, no recovered star catalogue.
## - Clouds: sky.cloud_color tints a horizon haze band with strength
##   clamp(cloud_opacity * 0.18, 0, 0.55). This is an APPROXIMATE term, not the
##   cooked volumetric cloud material, and its tint follows the authored
##   `Overall Color` multiplier (cloud_color * sky.overall_color when present),
##   matching UE M_Sky's whole-sky multiply. No cloud texture is invented.
##   tat_sky.gdshader uses ONE moonlit cloud colour for both the FBM wisps and
##   the horizon band (no raw cloud_color mix), with coverage driving the FBM
##   threshold and cloud_haze driving alpha only.
## - Horizon haze floor: the authored sky sphere sits inside height fog, so a
##   fogged horizon that blends toward the pre-exposed inscattering turns
##   black. Outdoor presets get `horizon_haze` (0.55, horizon-weighted) tinted
##   by the authored cloud colour around the KF16/KF17-calibrated neutral
##   (0.12/0.13/0.15); indoor presets (thieves_den) keep 0. ZERO exposure
##   change: the term is a colour mix limited to the horizon band.
## - Warm SkyAtmosphere veil: `haze_amount` 1.0 on night presets, full-sky on
##   the clear sky (MI_Sky_Base) and altitude-faded on overcast night skies
##   (issue #310) so the zenith keeps the authored indigo gradient + moon.
## - Rain: GPUParticles3D box 60x40x60 m around the emitter, amount =
##   1800 * clamp(intensity, 0, 1.5) clamped to [100, 2700] (APPROXIMATE;
##   Niagara ratios were not recovered, only the on/off + intensity scalar),
##   lifetime 1.1 s, gravity 30 m/s^2, unshaded ADDITIVE streak quads
##   (0.019 x 0.7 m: length kept, width set to the authored SizeRatio aspect
##   55.0/1.5 = 36.67 from the decoded HeavyRain Niagara scalars; the old
##   0.035 m width gave aspect 20 and read as discrete thick bars against
##   Steam KF01's unresolvable streaks; authored MI_RainDrops_Additive is
##   BLEND_Additive/MSM_Unlit)
##   with emitter transform_align Z_BILLBOARD_Y_TO_VELOCITY and no material
##   billboard, so streaks follow the fall direction even under camera roll
##   (draw-side billboards discard the velocity orientation; authored
##   FaceCamera sprites are velocity-driven). Emission uses world space so
##   the volume can follow the player without smearing.

const WeatherProfile := preload("res://src/core/weather_profile.gd")
const MobileProfile := preload("res://src/core/mobile_profile.gd")
const SKY_SHADER := preload("res://src/core/tat_sky.gdshader")
const LENS_RAIN_SHADER := preload("res://src/core/tat_lens_rain.gdshader")
const LENS_DROP_TEXTURE := "res://assets/ue/Raw/Art/VFX/Environment/RainStorm/Textures/T_RainDropsPacked.png"
const MOON_PANORAMA_PATH := "res://assets/ue/Raw/Art/Environment/City/Architecture/BeautifulCorner/Materials/T_Moon_D.png"
# Moon disc: authored SM_Moon scale -> real angular diameter (see mapping).
# MOON_SPHERE_RADIUS_CM: SM_Moon SphereRadius, 10771.60558231864 cm
#   (extracted/json/Art/Environment/City/Architecture/BeautifulCorner/SM_Moon.json).
const MOON_SPHERE_RADIUS_CM := 10_771.60558231864
# MOON_ORBIT_DISTANCE_CM: |Moon_GEN_VARIABLE RelativeLocation.X|, 1469413.0 cm
#   (extracted/json/Art/Environment/Weather/BP_WeatherPreset_Base_Skybox.json).
const MOON_ORBIT_DISTANCE_CM := 1_469_413.0
# moon.size is the authored Blueprint variable "Moon Size", which the extracted
# data exposes as the Moon_GEN_VARIABLE RelativeScale3D.x. The BP graph that
# drives it is cooked, so the correspondence is INFERRED from the matching
# value (9.838636 in both), not decompiled. "Moon Distance Offset" is treated
# as an additive centimetre term (worth 0.048 degrees on DenseFog).
const DEFAULT_MOON_DIAMETER_DEG := 6.0
const MOON_ENERGY_MIN := 0.25
const MOON_ENERGY_MAX := 2.0
const STAR_NORMALIZER := 8.0
## The port renders the authored sky sphere only, so the upper sky reads
## 0.009-0.019 linear instead of UE's ~0.24 sRGB. These values restore the
## authored fog over that sky for every authored night preset (`gloomy` and the
## `midnight_clear*` rows -- the calibration was measured on Guildhall KF16-KF18
## frames, so `gloomy` is the row it belongs to; the guard used to be an exact
## match on `midnight_clear`, which no map resolves to). Indoor rows keep their
## own fog/star treatment via WeatherProfile.is_indoor_preset.
const MIDNIGHT_CLEAR_FOG_SKY_AFFECT := 0.80
const MIDNIGHT_CLEAR_BACKGROUND_ENERGY := 2.0
const MIDNIGHT_CLEAR_STAR_SCALE := 0.10
## Neutral haze floor approximating UE SkyAtmosphere-lit height fog (see apply_sky).
const MIDNIGHT_CLEAR_HAZE_COLOR := Color(0.12, 0.13, 0.15)
const MIDNIGHT_CLEAR_HAZE_ENERGY := 1.0
## APPROXIMATE warm SkyAtmosphere veil for the exact midnight_clear preset.
## LINEAR radiance, before background_energy_multiplier; see tat_sky.gdshader.
const MIDNIGHT_CLEAR_SKY_HAZE_COLOR := Color(0.0520, 0.0400, 0.0280)
const MIDNIGHT_CLEAR_SKY_HAZE_AMOUNT := 1.0
const MIDNIGHT_CLEAR_SKY_HAZE_FALLOFF := 0.0
## Overcast night skies (issue #310) fade that same veil with altitude: the
## horizon keeps the KF-calibrated warm fog match, while the zenith keeps the
## authored indigo gradient + moon + clouds. 1.0 = fully faded at zenith (see
## tat_sky.gdshader haze_height_falloff). Clear night skies keep 0.0.
const OVERCAST_SKY_HAZE_FALLOFF := 1.0
const CLOUD_OPACITY_TO_HAZE := 0.18
const CLOUD_HAZE_MAX := 0.55
## Outdoor horizon haze floor (tat_sky.gdshader `horizon_haze`). The authored
## sky sphere sits inside the height fog, so the fogged horizon must be a haze
## band rather than black; this is horizon-weighted and never touches exposure
## or the zenith gradient. Strength 0 for indoor presets (the Den sky is a
## window pane). The colour reuses the KF16/KF17-calibrated neutral floor
## (0.12/0.13/0.15, luminance ~0.13) tinted by the preset's authored cloud
## colour, so each overcast preset keeps its own hue.
const OUTDOOR_HORIZON_HAZE := 0.55
const HORIZON_HAZE_NEUTRAL := Color(0.12, 0.13, 0.15)
const HORIZON_HAZE_CLOUD_TINT := 0.35
# Rain volume (documented approximations, see mapping above).
const RAIN_MIN_INTENSITY := 0.05
const RAIN_AMOUNT_AT_FULL := 1800
const RAIN_AMOUNT_MAX := 2700
const RAIN_AMOUNT_MIN := 100
const RAIN_LIFETIME := 1.1
const RAIN_GRAVITY := 30.0
const RAIN_BOX_HALF := Vector3(30.0, 20.0, 30.0)
## Roof occlusion: the volume is split into an 8x8 grid of rain columns
## (7.5 m cells). Each column probes upward at its centre and four corners;
## a column is hidden only when every probe hits (conservative outdoors).
## APPROXIMATE: eave lines between probes can still show rain, but columns
## fully under a roof never emit (the old global box rained through ceilings,
## and the 4x4/15 m centre-only grid leaked at partial roofs).
## #61: 8x8 grid of 7.5 m columns (was 4x4 / 15 m). The 15 m centre-ray
## approximation leaked rain indoors at authenticated foyer poses (live census:
## foyer shown=8/16, upper foyer shown=3/16). Finer cells plus corner
## sampling in update_rain_occlusion() cut the straddle leak while keeping
## the authored 60x40x60 m volume and particle budget unchanged.
const RAIN_GRID := 8
const RAIN_PROBE_INTERVAL_MS := 250
const RAIN_PROBE_UP_M := 30.0
const FALLBACK_HORIZON := Color(0.02, 0.03, 0.06)
const FALLBACK_ZENITH := Color(0.005, 0.008, 0.02)

## W1: the 4096x2048 moon panorama was load()ed synchronously on every
## make_sky call. One static cache: disk decode happens once per session,
## every later sky build reuses the texture. RefCounted Sky/ShaderMaterial
## pairs are still built per preset (W2) — they are small and the old pair
## is refcount-freed when env.sky is reassigned, so no Sky objects
## accumulate; the 4K texture was the allocation that mattered.
static var _pano_cache: Texture2D = null
static var _pano_cache_miss_logged: bool = false


static func _color3(raw: Variant) -> Variant:
	if raw is Array and (raw as Array).size() >= 3:
		var a: Array = raw
		return Color(float(a[0]), float(a[1]), float(a[2]))
	return null


## Real angular diameter of the moon disc for an authored SM_Moon scale and
## orbit offset. See the header mapping.
static func moon_diameter_deg(size: float, distance_offset: float) -> float:
	var r: float = MOON_SPHERE_RADIUS_CM * size
	var d: float = MOON_ORBIT_DISTANCE_CM + distance_offset
	# Result clamp is a corrupt-data guard only; shipped presets span 2.10-11.90.
	return clampf(2.0 * rad_to_deg(asin(clampf(r / d, 0.0, 0.999))), 0.0, 20.0)


## APPROXIMATE tone-map for authored HDR sky colors when the preset carries no
## overall_color: normalise by the max channel so the shader's source_color
## vec3 keeps its hue instead of clipping.
static func _tone_safe(c: Color) -> Color:
	var m: float = maxf(c.r, maxf(c.g, c.b))
	if m > 1.0:
		return Color(c.r / m, c.g / m, c.b / m, c.a)
	return c


## UE M_Sky multiplies the authored gradient by sky.overall_color. Apply that
## authored multiplier when present; only the no-overall_color fallback uses
## the approximate tone-map.
static func _authored_sky_color(c: Color, overall: Variant) -> Color:
	if overall != null:
		return c * (overall as Color)
	return _tone_safe(c)


## Horizon gradient color with the documented fallback chain.
static func horizon_color_of(preset: Dictionary) -> Color:
	var sky: Dictionary = preset.get("sky", {})
	var overall: Variant = _color3(sky.get("overall_color"))
	for key: String in ["horizon_color", "background_color"]:
		var c: Variant = _color3(sky.get(key))
		if c != null:
			return _authored_sky_color(c as Color, overall)
	var z: Variant = _color3(sky.get("zenith_color", sky.get("zenith", null)))
	if z != null:
		return _authored_sky_color((z as Color) * Color(0.55, 0.55, 0.55, 1.0), overall)
	# An authored overall_color is already the multiplier: return it as-is so it
	# is never multiplied by itself (which would square it).
	if overall != null:
		return overall as Color
	return FALLBACK_HORIZON


## Zenith gradient color with the documented fallback chain.
static func zenith_color_of(preset: Dictionary) -> Color:
	var sky: Dictionary = preset.get("sky", {})
	var overall: Variant = _color3(sky.get("overall_color"))
	for key: String in ["zenith_color", "zenith"]:
		var c: Variant = _color3(sky.get(key))
		if c != null:
			return _authored_sky_color(c as Color, overall)
	var h: Variant = _color3(sky.get("horizon_color", sky.get("background_color", null)))
	if h != null:
		return _authored_sky_color((h as Color) * Color(0.6, 0.6, 0.6, 1.0), overall)
	# An authored overall_color is already the multiplier: return it as-is so it
	# is never multiplied by itself (which would square it).
	if overall != null:
		return overall as Color
	return FALLBACK_ZENITH


## W1 cached fetch: logs the UE path once on first decode (hit or miss),
## then serves the cache silently — one pano load per session, never per sky.
static func _moon_panorama() -> Texture2D:
	if _pano_cache != null:
		return _pano_cache
	if ResourceLoader.exists(MOON_PANORAMA_PATH):
		_pano_cache = load(MOON_PANORAMA_PATH) as Texture2D
	if not _pano_cache_miss_logged:
		_pano_cache_miss_logged = true
		if _pano_cache != null:
			print(
				"MoonPanorama: cached ",
				MOON_PANORAMA_PATH,
				" (4096x2048, one decode per session)",
			)
		else:
			push_warning(
				"[weather_visuals] moon panorama missing at ",
				MOON_PANORAMA_PATH,
				"; moon disc hidden (no invented texture)",
			)
	return _pano_cache


## Authored night sky calibration. The guard used to be an EXACT match on the
## bare preset id "midnight_clear", which no map resolves to: `map_weather.json`
## maps guildhall -> gloomy and the Den/lobby -> midnight_clear_*. The constants
## below were measured on KF16/KF17/KF18, which are Guildhall frames, so the
## whole calibration was scoped away from the map it was calibrated on (C1-04).
## T07 matches the authored night presets instead (WeatherProfile.is_night_preset)
## and keeps the indoor Den out of the outdoor sky treatment.
static func _uses_night_sky_calibration(preset: Dictionary) -> bool:
	if WeatherProfile.is_indoor_preset(preset):
		return false
	return WeatherProfile.is_night_preset(preset)


## Overcast night branch (issue #310). The MIDNIGHT_CLEAR_* calibration above
## was measured on the CLEAR sky (MI_Sky_Base, authored stars, no volumetric
## clouds). An overcast night preset (gloomy: MI_Sky_HeavyRain plus authored
## `volumetric_cloud_visible`) carries its own indigo gradient + moon; the
## full-sky warm veil + neutral-grey fog overwrite bury both under flat
## mid-grey (2026-12-02 street captures vs the UE S02 dark-indigo + moon
## reference). The overcast sky keeps the veil at the horizon (the KF fog
## match) but fades it with altitude, and keeps the authored-hue fog haze.
## Amount, colour and fog affect are unchanged, so the T07/T1-01/T4-04 pins
## (haze > 0, fog 0.8-0.9) keep holding on both branches.
static func sky_is_overcast_night(preset: Dictionary) -> bool:
	if not _uses_night_sky_calibration(preset):
		return false
	var sky_v: Variant = preset.get("sky", {})
	if not (sky_v is Dictionary):
		return false
	return not str((sky_v as Dictionary).get("material", "")).contains("MI_Sky_Base")


## Horizon haze strength: 0 indoors (the Den sky is a window pane), a constant
## outdoor floor otherwise. Static so the invariant test can pin both cases.
static func horizon_haze_strength(preset: Dictionary) -> float:
	if WeatherProfile.is_indoor_preset(preset):
		return 0.0
	# Swarm #67 v6: the 0.55 neutral floor washed gloomy's top strip
	# (pow4 still ~0.2 at up=0.3 toward neutral 0.12/0.13/0.15); overcast
	# nights use 0.18, horizon stays fog-floored. Single source so the
	# W5C invariant reads the scoped value.
	if sky_is_overcast_night(preset):
		return 0.18
	return OUTDOOR_HORIZON_HAZE


## Horizon haze colour: the calibrated neutral floor tinted by the authored
## cloud colour (fallback: authored horizon colour) and rescaled back to the
## neutral's luminance, so a saturated authored cloud tint cannot glow.
## Null when the preset authors neither, so the shader default is used.
static func horizon_haze_color(preset: Dictionary) -> Variant:
	var tint: Variant = WeatherProfile.sky_cloud_color(preset)
	if tint == null:
		var sky_v: Variant = preset.get("sky", {})
		var sky: Dictionary = sky_v as Dictionary if sky_v is Dictionary else {}
		tint = _color3(sky.get("horizon_color"))
	if tint == null:
		return null
	var t: Color = tint as Color
	var haze: Color = HORIZON_HAZE_NEUTRAL.lerp(t, HORIZON_HAZE_CLOUD_TINT)
	var target: float = HORIZON_HAZE_NEUTRAL.get_luminance()
	var lum: float = haze.get_luminance()
	if lum > target and lum > 0.0:
		var s: float = target / lum
		haze = Color(haze.r * s, haze.g * s, haze.b * s, 1.0)
	return haze


## Builds the real-sky Sky resource for a preset. The moon disc sits along the
## moon light's +Z axis (requires apply_environment to have set its rotation).
static func make_sky(preset: Dictionary, moon: DirectionalLight3D) -> Sky:
	var horizon: Color = horizon_color_of(preset)
	var zenith: Color = zenith_color_of(preset)
	var mat := ShaderMaterial.new()
	mat.shader = SKY_SHADER
	mat.set_shader_parameter("horizon_color", horizon)
	mat.set_shader_parameter("zenith_color", zenith)

	var sky_sec_v: Variant = preset.get("sky", {})
	var sky_sec: Dictionary = sky_sec_v as Dictionary if sky_sec_v is Dictionary else {}
	var overall: Variant = _color3(sky_sec.get("overall_color"))
	# Decouple rendered sky radiance from UE5's pre-exposed 0.001 overall_color
	# scalar while keeping horizon_color_of() / zenith_color_of() untouched (Suite 22).
	var sky_radiance_scale: float = 1.0
	if overall != null:
		var oc: Color = overall as Color
		var max_overall: float = maxf(oc.r, maxf(oc.g, oc.b))
		if max_overall > 0.0 and max_overall < 0.05:
			# Swarm #67 calibration: the 0.025/35 ceiling was calibrated on
			# midnight_clear's HDR gradient. Gloomy's authored gradient is
			# ~30x smaller AND crushed by a 0.0005 overall, so the same
			# formula leaves the dome ~50x below the KF057 sky target while
			# the fog veil (0.8 affect) flattens what remains to grey. For
			# overcast night presets only, lift the ceiling so the authored
			# hue ratios survive the veil; clear-sky rows keep 35.
			var overcast: bool = sky_is_overcast_night(preset)
			# Swarm #67 v9 (ablation+sweep proven): fog affect is the dominant
			# patch term; at affect 0.10 + radiance ~650 the KF057-equivalent
			# pose measured (16,24,35) B/R 2.19 vs target (19,22,39) 2.05
			# (sweep cells a10_r700/a13_r700 bracket it). Overcast only.
			var cap: float = 700.0 if overcast else 35.0
			var target: float = 0.325 if overcast else 0.025
			sky_radiance_scale = clampf(target / max_overall, 1.0, cap)
	mat.set_shader_parameter("sky_radiance_scale", sky_radiance_scale)

	var moon_dir := Vector3(0.0, 1.0, 0.0)
	if moon != null:
		var d: Vector3 = moon.basis * Vector3(0.0, 0.0, 1.0)
		if d.length() > 0.001:
			moon_dir = d.normalized()
	mat.set_shader_parameter("moon_direction", moon_dir)

	var show_moon: bool = moon != null and WeatherProfile.moon_disc_visible(preset)
	var size_raw: Variant = WeatherProfile.moon_disc_size(preset)
	var diam: float = DEFAULT_MOON_DIAMETER_DEG
	if size_raw != null:
		var moon_section_v: Variant = preset.get("moon", {})
		var moon_section: Dictionary = moon_section_v as Dictionary if moon_section_v is Dictionary else {}
		var off_raw: Variant = moon_section.get("distance_offset")
		var offset: float = float(off_raw) if off_raw != null else 0.0
		diam = moon_diameter_deg(float(size_raw), offset)
	mat.set_shader_parameter("moon_angular_radius", deg_to_rad(diam * 0.5))

	var pano: Texture2D = _moon_panorama()
	if pano != null:
		mat.set_shader_parameter("moon_texture", pano)
	else:
		show_moon = false
	mat.set_shader_parameter("moon_visible", 1.0 if show_moon else 0.0)
	# Swarm #67 v4: fixed 0.45 halo ignores authored moon brightness;
	# gloomy's warm dim moon (0.1744 vs midnight 0.333) flooded the
	# centre patch warm (measured ramp 11..104 toward moon azimuth).
	# Scale halo by authored brightness for overcast rows only.
	var halo_strength: float = 0.45
	if show_moon and sky_is_overcast_night(preset):
		var hb_raw: Variant = WeatherProfile.moon_disc_brightness(preset)
		if hb_raw != null:
			halo_strength = 0.45 * clampf(float(hb_raw) / 0.333, 0.15, 1.0)
	mat.set_shader_parameter("moon_halo_strength", halo_strength if show_moon else 0.0)
	var mcol: Variant = WeatherProfile.moon_disc_color(preset)
	if mcol == null and moon != null:
		mcol = moon.light_color
	mat.set_shader_parameter("moon_color", mcol if mcol != null else Color.WHITE)
	var bright_raw: Variant = WeatherProfile.moon_disc_brightness(preset)
	var bright: float = float(bright_raw) if bright_raw != null else 1.0
	var energy: float = clampf(0.3 + 0.5 * bright, MOON_ENERGY_MIN, MOON_ENERGY_MAX)
	mat.set_shader_parameter("moon_energy", energy)

	var stars_raw: Variant = WeatherProfile.sky_stars_brightness(preset)
	var stars: float = 0.0
	if stars_raw != null and float(stars_raw) > 0.0:
		stars = clampf(float(stars_raw) / STAR_NORMALIZER, 0.0, 1.0)
	if _uses_night_sky_calibration(preset):
		# UE's authored star colour is black and the reference is starless: dim
		# the fully-on 1.0 term instead of disabling the term.
		stars *= MIDNIGHT_CLEAR_STAR_SCALE
	mat.set_shader_parameter("star_amount", stars)

	var haze: float = 0.0
	var cloud_col: Variant = WeatherProfile.sky_cloud_color(preset)
	var cloud_op: Variant = WeatherProfile.sky_cloud_opacity(preset)
	if cloud_col != null and cloud_op != null:
		# Swarm #67 v5: near-neutral gloomy cloud tint at 0.54 alpha was the
		# last dominant wash term (uniform ~37,41,42 across the top strip
		# after halo/fog reductions). Overcast caps alpha at 0.30.
		var haze_max: float = 0.30 if sky_is_overcast_night(preset) else CLOUD_HAZE_MAX
		haze = clampf(float(cloud_op) * CLOUD_OPACITY_TO_HAZE, 0.0, haze_max)
		# Lift cloud tint separately from UE5's 0.001 dome scalar so procedural
		# FBM wisps read in deep indigo night skies (R3 APPROXIMATE stand-in
		# calibrated from MI_VolumetricCloud_* ratios and Steam captures).
		var haze_col: Color = cloud_col as Color
		if overall != null:
			var oc2: Color = overall as Color
			var mo2: float = maxf(oc2.r, maxf(oc2.g, oc2.b))
			if mo2 > 0.0 and mo2 < 0.05:
				# Swarm #67: clear-sky lift target 0.085 was calibrated against
				# midnight_clear's HDR dome; on gloomy's ~30x darker gradient
				# the same lift makes cloud wisps the brightest sky term and
				# washes the dome to neutral grey (measured centre 41,47,46
				# vs KF057 19,22,39). Overcast keeps clouds below dome level.
				var lift_cap: float = 40.0 if sky_is_overcast_night(preset) else 85.0
				var lift_tgt: float = 0.03 if sky_is_overcast_night(preset) else 0.085
				haze_col *= oc2 * clampf(lift_tgt / mo2, 1.0, lift_cap)
			else:
				haze_col *= oc2
		mat.set_shader_parameter("cloud_color", haze_col)

	var vc_mat: String = str(sky_sec.get("volumetric_cloud_material", "")).to_lower()
	var cloud_cov: float = 0.42
	if "stormy" in vc_mat:
		cloud_cov = 0.78
	elif "overcast" in vc_mat or "cloudy" in vc_mat:
		cloud_cov = 0.68
	if cloud_op != null:
		cloud_cov = clampf(cloud_cov * clampf(float(cloud_op) / 3.3, 0.3, 1.2), 0.12, 0.90)
	# Authored volumetric-cloud visibility (previously dead data): the Den and
	# midnight_clear author `volumetric_cloud_visible: false`, so the procedural
	# FBM stand-in must not draw clouds on them.
	if not WeatherProfile.sky_clouds_visible(preset):
		haze = 0.0
		cloud_cov = 0.0
	mat.set_shader_parameter("cloud_haze", haze)
	mat.set_shader_parameter("cloud_coverage", cloud_cov)

	var haze_amount: float = 0.0
	var veil_color: Color = MIDNIGHT_CLEAR_SKY_HAZE_COLOR
	if _uses_night_sky_calibration(preset):
		haze_amount = MIDNIGHT_CLEAR_SKY_HAZE_AMOUNT
		if sky_is_overcast_night(preset):
			# Swarm #67: the warm clear-sky veil greys the overcast dome even
			# with altitude falloff. Use the authored Gloomy SkyAtmosphere
			# Rayleigh hue (0.345, 0.361, 0.427) at veil luminance, reduced
			# amount, so the indigo gradient survives (KF057 B/R 2.05).
			haze_amount = 0.10
			var ray: Color = Color(0.345, 0.361, 0.427)
			var ray_lum: float = maxf(ray.get_luminance(), 0.001)
			var veil_lum: float = MIDNIGHT_CLEAR_SKY_HAZE_COLOR.get_luminance()
			veil_color = Color(
				ray.r * veil_lum / ray_lum,
				ray.g * veil_lum / ray_lum,
				ray.b * veil_lum / ray_lum,
				1.0,
			)
	mat.set_shader_parameter(
		"haze_color",
		Vector3(veil_color.r, veil_color.g, veil_color.b),
	)
	mat.set_shader_parameter("haze_amount", haze_amount)
	# Overcast night skies fade the veil with altitude (issue #310); clear
	# night skies keep the full-sky calibration.
	var veil_falloff: float = MIDNIGHT_CLEAR_SKY_HAZE_FALLOFF
	if sky_is_overcast_night(preset):
		veil_falloff = OVERCAST_SKY_HAZE_FALLOFF
	mat.set_shader_parameter("haze_height_falloff", veil_falloff)

	# Horizon haze floor (fogged horizon must not read black). Indoor presets
	# get strength 0; outdoor presets keep a hue-tinted haze band.
	mat.set_shader_parameter("horizon_haze", horizon_haze_strength(preset))
	var shore_v: Variant = horizon_haze_color(preset)
	var shore: Color = shore_v as Color if shore_v is Color else HORIZON_HAZE_NEUTRAL
	mat.set_shader_parameter("horizon_haze_color", Vector3(shore.r, shore.g, shore.b))

	var sky := Sky.new()
	sky.sky_material = mat
	return sky


## Swaps the environment to the preset's real sky. Returns false (leaving env
## untouched) when the preset carries no sky/moon data, so the BG_COLOR
## fallback survives. Ambient stays COLOR-sourced from the light_color /
## intensity values weather_profile already applied; reflections switch to the
## live sky.
static func apply_sky(env: Environment, preset: Dictionary, moon: DirectionalLight3D) -> bool:
	if env == null or preset.is_empty():
		return false
	if not preset.has("sky") and not preset.has("moon"):
		return false
	if _uses_night_sky_calibration(preset):
		# The authored 400 m sky sphere sits inside height fog; restore the
		# authored fog over the sky (weather_profile pins 0.0 for other presets)
		# and lift the background so the gradient reaches the UE brightness.
		# Swarm #67: overcast keeps the reduced affect from apply_environment
		# (0.35) so the indigo dome survives; clear-sky rows keep 0.80.
		env.fog_sky_affect = 0.10 if sky_is_overcast_night(preset) else MIDNIGHT_CLEAR_FOG_SKY_AFFECT
		# Swarm #67 v7: the clear-sky 2.0 background lift doubles every
		# shader-side warm term on gloomy (measured centre (37,41,42)
		# B/R 1.14 vs KF057 (19,22,39) B/R 2.05, after fog/halo/cloud/
		# horizon reductions each moved <5%). Overcast keeps the inherited
		# energy; clear-sky rows keep the pinned 2.0 floor.
		if not sky_is_overcast_night(preset):
			env.background_energy_multiplier = maxf(
				env.background_energy_multiplier,
				MIDNIGHT_CLEAR_BACKGROUND_ENERGY,
			)
		# UE's SkyAtmosphere lights the height fog; the port's authored
		# fog inscattering (0.0011,0.0016,0.004) is self-lit and much darker
		# than the sky, so a raw blend dims the zenith. Use a neutral haze
		# floor calibrated to the KF16/KF17 sky (p50 ~0.17 vs UE 0.23-0.26).
		# Overcast night skies (issue #310) keep the authored-hue floored haze
		# from apply_environment instead: the neutral-grey overwrite belongs
		# to the clear-sky calibration and buries the authored indigo.
		if not sky_is_overcast_night(preset):
			env.fog_light_color = MIDNIGHT_CLEAR_HAZE_COLOR
			env.fog_light_energy = MIDNIGHT_CLEAR_HAZE_ENERGY
	env.sky = make_sky(preset, moon)
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	return true


## Builds the rain volume for presets with rain.enabled and
## rain.intensity > 0.05 (intensity 1e-06 "off" presets return null).
static func make_rain(parent: Node3D, preset: Dictionary) -> Node3D:
	if parent == null or preset.is_empty():
		return null
	if not WeatherProfile.enable_rain(preset):
		return null
	var raw: Variant = WeatherProfile.rain_intensity_01(preset)
	if raw == null or float(raw) <= RAIN_MIN_INTENSITY:
		return null
	# Phase 3B.3: the converter owns the domain (0..1). The old 0..1.5 clamp
	# here let `blood_moon` (authored 10.0) draw 1.5x the full rain volume while
	# the RTPC and the lens shader both read 1.0.
	var intensity: float = float(raw)
	var tier_scale: float = MobileProfile.rain_scale()
	var scaled_max: int = maxi(int(float(RAIN_AMOUNT_MAX) * tier_scale), RAIN_AMOUNT_MIN)
	var total: int = clampi(
		int(RAIN_AMOUNT_AT_FULL * intensity * tier_scale),
		RAIN_AMOUNT_MIN,
		scaled_max,
	)
	if tier_scale < 1.0:
		print(
			"RainTier: mobile scale=",
			tier_scale,
			" max=",
			scaled_max,
			" (preset intensity=",
			intensity,
			")",
		)
	var root := Node3D.new()
	root.name = "RainVolume"
	var cell_w: float = (RAIN_BOX_HALF.x * 2.0) / float(RAIN_GRID)
	var cell_d: float = (RAIN_BOX_HALF.z * 2.0) / float(RAIN_GRID)
	var per_column: int = maxi(total / (RAIN_GRID * RAIN_GRID), 8)
	var quad := QuadMesh.new()
	# Authored streak aspect from the decoded HeavyRain Niagara scalars
	# (game/data/generated/vfx/niagara_overrides.json <- extracted
	# Art/Environment/Weather/BP_WeatherPreset_HeavyRain.json
	# RainNiagaraComponent): RainParticlesSizeRatio (1.5, 55.0), i.e. long
	# axis 55/1.5 = 36.67x the width; SizeMin/Max 0.6-1.6 scale both axes so
	# the aspect holds across the random range. The old 0.035 m width gave
	# aspect 20 and rendered as discrete thick bars (PCKF01/KF01); keep the
	# established 0.7 m length and narrow the width to the authored aspect
	# (0.7 / 36.67). Alpha stays the far-band APPROXIMATE (close 0.01-0.05 /
	# far 0.3-0.5 needs a camera-distance fade: open question below).
	quad.size = Vector2(0.019, 0.7)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.albedo_color = Color(0.62, 0.72, 0.88, 0.38)
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Authored MI_RainDrops_Additive is BLEND_Additive: streaks add light and
	# visually merge instead of occluding the street as discrete grey cards.
	qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# No material billboard: draw-side billboards discard the particle
	# transform's rotation (particles_copy.glsl hides dead particles "even
	# for materials that ignore rotation/scale (i.e. billboards)"), so a
	# BILLBOARD_* mode would pin every streak screen-vertical under camera
	# roll (Q/R lean rolls the gameplay cam up to LEAN_ROLL 0.14 rad).
	# Velocity alignment lives on the emitter instead (see below).
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	quad.material = qmat
	for ix: int in range(RAIN_GRID):
		for iz: int in range(RAIN_GRID):
			var drops := GPUParticles3D.new()
			drops.name = "RainColumn_%d_%d" % [ix, iz]
			drops.amount = per_column
			drops.lifetime = RAIN_LIFETIME
			drops.local_coords = false
			drops.visibility_aabb = AABB(
				-Vector3(cell_w * 0.75, 25.0, cell_d * 0.75),
				Vector3(cell_w * 1.5, 50.0, cell_d * 1.5),
			)
			# Emitter-side velocity alignment (issue #311): the copy shader
			# orients Z to the camera and Y to screen-projected velocity, and
			# the un-billboarded draw pass keeps the full transform. A
			# process-side particle_flag_align_y would be overwritten here, so
			# it is deliberately not set.
			drops.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
			var pm := ParticleProcessMaterial.new()
			pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
			pm.emission_box_extents = Vector3(cell_w * 0.5, RAIN_BOX_HALF.y, cell_d * 0.5)
			pm.direction = Vector3(0.0, -1.0, 0.0)
			pm.spread = 4.0
			pm.gravity = Vector3(0.0, -RAIN_GRAVITY, 0.0)
			pm.initial_velocity_min = 2.0
			pm.initial_velocity_max = 5.0
			drops.process_material = pm
			drops.draw_pass_1 = quad
			drops.position = Vector3(
				(-RAIN_BOX_HALF.x + cell_w * (float(ix) + 0.5)),
				0.0,
				(-RAIN_BOX_HALF.z + cell_d * (float(iz) + 0.5))
			)
			drops.set_meta("rain_column", true)
			root.add_child(drops)
	root.set_meta("rain_intensity", intensity)
	root.set_meta("rain_grid", RAIN_GRID)
	root.set_meta("_next_probe_ms", 0)
	parent.add_child(root)
	return root


## Hides rain columns with a roof directly overhead. Called each frame from the
## mission; the 250 ms throttle keeps the probes off the hot path (#61: an
## 8x8 grid probed at centre+4 corners when the cell centre is covered).
static func update_rain_occlusion(rain: Node3D, target: Node3D) -> void:
	# #61: per-column multi-point sampling (centre + 4 corners at 75% cell
	# half-extent). A column hides when its centre is under geometry OR when
	# at least 3 of 4 corner probes hit: straddle columns that are mostly
	# covered stay dark indoors, while fully outdoor columns (no hits) never
	# flicker off under a stray corner. The grid itself is now 8x8 (7.5 m
	# cells); live pose census at the enclosed upper-foyer point (ceiling
	# collision confirmed overhead) hides all near columns under this rule.
	if (rain == null
			or target == null
			or not is_instance_valid(rain)
			or not is_instance_valid(target)):
		return
	var now: int = Time.get_ticks_msec()
	if now < int(rain.get_meta("_next_probe_ms", 0)):
		return
	rain.set_meta("_next_probe_ms", now + RAIN_PROBE_INTERVAL_MS)
	var world: World3D = target.get_world_3d()
	if world == null:
		return
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	if space == null:
		return
	var base: Vector3 = rain.global_position
	var from_y: float = target.global_position.y + 2.0
	var to_y: float = from_y + RAIN_PROBE_UP_M + RAIN_BOX_HALF.y
	var excluded: Array[RID] = []
	if target is CollisionObject3D:
		excluded.append((target as CollisionObject3D).get_rid())
	var hidden: int = 0
	var shown: int = 0
	for child: Node in rain.get_children():
		if not (child is GPUParticles3D):
			continue
		var drops: GPUParticles3D = child as GPUParticles3D
		var col: Vector3 = base + drops.position
		# Multi-point probe: centre plus four corners of the column footprint.
		# Cell half-extent is derived from the live grid meta so presets built
		# before the 8x8 change still probe their own cell size.
		var grid_n: int = int(rain.get_meta("rain_grid", RAIN_GRID))
		var cell_half: float = RAIN_BOX_HALF.x / float(maxi(grid_n, 1))
		var offsets: Array = [
			Vector2.ZERO,
			Vector2(-cell_half * 0.75, -cell_half * 0.75),
			Vector2(cell_half * 0.75, -cell_half * 0.75),
			Vector2(-cell_half * 0.75, cell_half * 0.75),
			Vector2(cell_half * 0.75, cell_half * 0.75),
		]
		var centre_hit: bool = false
		var corner_hits: int = 0
		var probe_idx: int = 0
		for off_v: Variant in offsets:
			var off: Vector2 = off_v as Vector2
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(col.x + off.x, from_y, col.z + off.y),
				Vector3(col.x + off.x, to_y, col.z + off.y)
			)
			q.exclude = excluded
			var hit: Dictionary = space.intersect_ray(q)
			if probe_idx == 0:
				centre_hit = not hit.is_empty()
			elif not hit.is_empty():
				corner_hits += 1
			probe_idx += 1
		var clear_sky: bool = not centre_hit and corner_hits < 3
		drops.emitting = clear_sky
		drops.visible = clear_sky
		if clear_sky:
			shown += 1
		else:
			hidden += 1
	rain.set_meta("rain_columns_hidden", hidden)
	rain.set_meta("rain_columns_shown", shown)


## C3 lens drops: full-screen PPM_RainDropsOnLens overlay, gated by the same
## rain preset that drives the 3D layer. Returns null for clear presets.
static func make_lens_rain(parent: Node, preset: Dictionary) -> CanvasLayer:
	if parent == null or preset.is_empty() or not WeatherProfile.enable_rain(preset):
		return null
	var raw: Variant = WeatherProfile.rain_intensity_01(preset)
	if raw == null or float(raw) <= 0.1:
		return null
	if not ResourceLoader.exists(LENS_DROP_TEXTURE):
		return null
	var tex: Texture2D = load(LENS_DROP_TEXTURE) as Texture2D
	if tex == null:
		return null
	var layer := CanvasLayer.new()
	layer.name = "LensRain"
	# M3 #21/#62: below the HUD (layer 0) and every modal above it. Layer 20 drew
	# the drops over the objectives/health HUD and the pause backdrop, so rain
	# crossed briefings and the pause menu. Canvas physics: HUD=0, settings/
	# post-match=25; the wardrobe picker is also 20 but is a fullscreen modal
	# whose own dim/blur does not compose with a screen-texture shader, so the
	# lens rain must sit under all of them: -10 keeps it above the 3D frame only.
	layer.layer = -10
	var rect := ColorRect.new()
	rect.name = "LensDrops"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = LENS_RAIN_SHADER
	mat.set_shader_parameter("drop_tex", tex)
	mat.set_shader_parameter("intensity", float(raw))
	mat.set_shader_parameter("tiling", 2.0)
	mat.set_shader_parameter("animation_speed", 0.25)
	mat.set_shader_parameter("mask_edge", 0.2)
	mat.set_shader_parameter("mask_falloff", 0.1)
	mat.set_shader_parameter("normal_strength", 0.05)
	rect.material = mat
	layer.add_child(rect)
	parent.add_child(layer)
	return layer


## Swarm #61 (lens half): screen-space lens drops must not draw indoors.
## The mission calls this with the ceiling-probe result each frame; outdoors
## (or with no probe) the authored drops stay visible.
static func set_lens_rain_visible(layer: CanvasLayer, indoors: bool) -> void:
	if layer != null and is_instance_valid(layer):
		layer.visible = not indoors


## Keeps the rain volume centered on the follow target (called each _process).
static func snap_rain_to(rain: Node3D, target: Node3D) -> void:
	if rain == null or target == null:
		return
	if not is_instance_valid(rain) or not is_instance_valid(target):
		return
	rain.global_position = (target as Node3D).global_position


## Clears the cached panorama texture held for the process lifetime.
static func cleanup_static_caches() -> void:
	_pano_cache = null
