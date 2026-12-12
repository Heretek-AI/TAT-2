extends SceneTree
## Wave-2 (Depth-1 Lead 04) sky-falloff funnel regression test.
##
## Pins the DXIL-proven M_Sky gradient funnel (evidence11, PS entry3297):
##   t = 1 - Saturate(Dot(dir, up))
##   w = (t <= 2^-25) ? 0 : Exp(Log(t) * HorizonFalloff); w = Saturate(w)
##   out = base + (target - base) * w
## HorizonFalloff is the EXPONENT on t and the pow result is the saturated
## lerp weight; there is no colour multiply/divide and no exponent
## max-guard (the guard is on t). The old port formulation (horizon-
## normalisation divide + pow(up, falloff) zenith weight, FRESH-04-05)
## must stay absent. Source-text pin, same style as test_light_once.gd.
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_sky_falloff.gd

const SKY_SOURCE := "res://src/core/tat_sky.gdshader"

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	var src: String = FileAccess.get_file_as_string(SKY_SOURCE)
	_check(not src.is_empty(),
		"SF-1 tat_sky.gdshader readable via FileAccess",
		"SF-1 tat_sky.gdshader empty/unreadable at " + SKY_SOURCE)
	# Whitespace-insensitive patterns (spaces/tabs stripped; newlines kept).
	var norm: String = src.replace(" ", "").replace("\t", "")
	var low: String = norm.to_lower()

	# (a) Funnel present: dot with the up equivalent ...
	var has_dot_up: bool = norm.contains("dot(dir,vec3(0.0,1.0,0.0))") \
		or norm.contains("dot(dir,vec3(0,1,0))")
	_check(has_dot_up,
		"SF-2 funnel t uses dot(dir, up) (Godot Y-up for UE (0,0,-1))",
		"SF-2 no dot(dir, vec3(0,1,0)) funnel term in tat_sky.gdshader")
	# ... exp(log(t)*falloff) (DXIL spelling) or pow(t, falloff) ...
	var has_pow_t: bool = norm.contains("exp(log(t)*horizon_falloff)") \
		or norm.contains("pow(t,horizon_falloff)")
	_check(has_pow_t,
		"SF-3 HorizonFalloff is the exponent on t (exp(log(t)*f) or pow(t,f))",
		"SF-3 no exp(log(t)*horizon_falloff) / pow(t,horizon_falloff) in tat_sky.gdshader")
	# ... with the weight saturated ...
	var has_sat_w: bool = norm.contains("clamp(w,0.0,1.0)") \
		or norm.contains("saturate(w)")
	_check(has_sat_w,
		"SF-4 funnel weight w is saturated (clamp/saturate)",
		"SF-4 funnel weight is not saturated in tat_sky.gdshader")
	# ... the 2^-25 guard on t (not on the exponent) ...
	_check(norm.contains("t<=2.98023223876953125e-08"),
		"SF-5 t <= 2^-25 guard present (log(0) avoidance, on t not exponent)",
		"SF-5 no 2^-25 t-guard in tat_sky.gdshader funnel")
	# ... and the base + (target-base)*w lerp shape.
	var has_lerp: bool = norm.contains("(h_scaled-z_scaled)*w") \
		or norm.contains("mix(z_scaled,h_scaled,w)")
	_check(has_lerp,
		"SF-6 funnel lerp shape base + (target-base)*w toward horizon colour",
		"SF-6 no base+(target-base)*w funnel lerp in tat_sky.gdshader")

	# (b) Old pattern absent: horizon-normalisation divide ...
	var has_divide: bool = low.contains("denom") or low.contains("at_horizon")
	_check(not has_divide,
		"SF-7 no horizon-normalisation divide remains",
		"SF-7 horizon-normalisation divide still present in tat_sky.gdshader")
	# ... pow(up, ...) as the weight ...
	var has_pow_up: bool = norm.contains("pow(clamp(up") \
		or norm.contains("pow(up,")
	_check(not has_pow_up,
		"SF-8 no pow(up, ...) zenith weight remains",
		"SF-8 pow(up, ...) weight still present in tat_sky.gdshader")
	# ... and no exponent max-guard.
	_check(not norm.contains("max(horizon_falloff,"),
		"SF-9 no max(horizon_falloff, ...) exponent guard remains",
		"SF-9 exponent max-guard still present in tat_sky.gdshader")
	# (c) Curve branch: BP RefreshMaterial stmts31/34/37 evaluate the
	# gradient at SUN-HEIGHT (evidence11 DXIL funnel, single branch);
	# the invented view-up remap mix(-0.788811,0.813163,gt) must stay gone.
	_check(not norm.contains("mix(-0.788811,0.813163,"),
		"SF-10 view-up remap mix(-0.788811,0.813163,gt) absent (DXIL evidence11 single funnel)",
		"SF-10 view-up remap still present in tat_sky.gdshader")
	_check(norm.contains("_sky_gradient(sky_sun_height)"),
		"SF-11 gradient evaluated at sky_sun_height (BP stmt30 sun/moon height)",
		"SF-11 no _sky_gradient(sky_sun_height) sun-height evaluation")

	print("SKY_FALLOFF_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)
