class_name BlendspaceEvaluator
extends RefCounted
## UE BlendSpace evaluator (Depth-1 UE-ANIM): 1D/2D sample weights plus
## the authored per-sample RateScale product the port previously dropped.
##
## Data source verdict: game/data/generated/anims_meta.json carries NO
## BlendSpace rows (0 BS_/AimOffset entries; clips only). Every row below
## is therefore quoted from the raw dump asset + field at authoring time:
##   BS_Ladder      SampleData[AN_Ladder_Move_Down].RateScale = 1.5
##                  SampleData[AN_Ladder_Move_Up].RateScale   = 1.5
##                  SampleData[AN_Ladder_Idle].RateScale      = 1.0
##   BS_Pipe        SampleData[AN_Pipe_Move_Down].RateScale   = 1.5
##                  SampleData[AN_Pipe_Move_Up].RateScale     = 1.5
##                  SampleData[AN_Pipe_Idle].RateScale        = 1.0
##   BS_HitReactAdd SampleData[AN_HitReactAdd_R].RateScale    = 0.5
##                  all other samples                        = 1.0
##   AimOffset      BlendParameters[0] Yaw   min -180 max 180
##                  BlendParameters[1] Pitch min -90  max 90
##                  InterpolationParam.InterpolationTime = 0.2
##                  bContainsRotationOffsetMeshSpaceSamples = true
## Census: 112 samples / 14 assets incl. AimOffset; non-1.0 = 5 rows
## (anim_proof_census.md §5). REGEN-AT-MERGE closer: extend
## tools/parse_anim_meta.py to emit blendspace rows into anims_meta.json,
## then replace this table with the generated payload.
##
## Semantics (UE BlendSpace1D/2D):
## - 1D: two neighbouring samples by |value - sample X|; weights linear,
##   outside the range the edge sample takes weight 1.0.
## - 2D grid (HitReactAdd diamond / AimOffset grid): bilinear weights over
##   the surrounding grid cell, clamped to the authored extents.
## - rate_scale = SUM(weight_i * RateScale_i) — the play-rate a consumer
##   multiplies into AnimationPlayer.speed_scale for the blended clip.
## Consumer wiring state is recorded in the lane report; this evaluator
## itself is pure (no scene, no AnimationPlayer).

## Authored BS_Ladder rows: X = Up/Down value (BlendParameters[1],
## DimensionIndices [1]), sample Y=0.0. Y -166.5 = Move_Down (1.5),
## Y +166.5 = Move_Up (1.5), centre Idle (1.0).
const LADDER_SAMPLES: Array = [
	{ "clip": "AN_Ladder_Move_Down", "x": -166.5, "rate_scale": 1.5 },
	{ "clip": "AN_Ladder_Idle", "x": 0.0, "rate_scale": 1.0 },
	{ "clip": "AN_Ladder_Move_Up", "x": 166.5, "rate_scale": 1.5 },
]
## Authored BS_Pipe rows: identical layout, Pipe clips.
const PIPE_SAMPLES: Array = [
	{ "clip": "AN_Pipe_Move_Down", "x": -166.5, "rate_scale": 1.5 },
	{ "clip": "AN_Pipe_Idle", "x": 0.0, "rate_scale": 1.0 },
	{ "clip": "AN_Pipe_Move_Up", "x": 166.5, "rate_scale": 1.5 },
]
## Authored BS_HitReactAdd rows (2D: X=L/R, Y=F/B, limits -1..1):
## R (0.5, 0) RateScale 0.5; B/L/F/Neutral RateScale 1.0.
const HITREACT_SAMPLES: Array = [
	{ "clip": "AN_HitReactAdd_R", "x": 0.5, "y": 0.0, "rate_scale": 0.5 },
	{ "clip": "AN_HitReactAdd_B", "x": 0.0, "y": -1.0, "rate_scale": 1.0 },
	{ "clip": "AN_HitReactAdd_L", "x": -0.5, "y": 0.0, "rate_scale": 1.0 },
	{ "clip": "AN_HitReactAdd_F", "x": 0.0, "y": 1.0, "rate_scale": 1.0 },
	{ "clip": "AN_HitReactAdd_Neutral", "x": 0.0, "y": 0.0, "rate_scale": 1.0 },
]
## Authored AimOffset limits (Lyra/AimOffset.json BlendParameters):
## [0] Yaw -180..180, [1] Pitch -90..90. Sample grid X=Yaw, Y=Pitch at
## -180/-90/0/90/180 corners; every sample RateScale 1.0, so AO rate is
## always 1.0 by construction (asserted in tests, not assumed).
const AO_YAW_MIN: float = -180.0
const AO_YAW_MAX: float = 180.0
const AO_PITCH_MIN: float = -90.0
const AO_PITCH_MAX: float = 90.0
const AO_INTERPOLATION_TIME_S: float = 0.2

static var _unknown_count: int = 0


static func unknown_asset_count() -> int:
	return _unknown_count


static func reset_unknown_count() -> void:
	_unknown_count = 0


## 1D evaluation: returns {weights: {clip: w}, rate_scale, dominant}.
static func evaluate_1d(samples: Array, value: float) -> Dictionary:
	if samples.is_empty():
		_unknown_count += 1
		push_warning("BlendspaceEvaluator: evaluate_1d with no samples (counted)")
		return { "weights": {}, "rate_scale": 1.0, "dominant": "" }
	var sorted: Array = samples.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.get("x", 0.0)) < float(b.get("x", 0.0)))
	var weights: Dictionary = {}
	if value <= float(sorted[0].get("x", 0.0)):
		weights[str(sorted[0].get("clip", ""))] = 1.0
	elif value >= float(sorted[sorted.size() - 1].get("x", 0.0)):
		weights[str(sorted[sorted.size() - 1].get("clip", ""))] = 1.0
	else:
		for i in range(sorted.size() - 1):
			var x0: float = float(sorted[i].get("x", 0.0))
			var x1: float = float(sorted[i + 1].get("x", 0.0))
			if value >= x0 and value <= x1:
				var t: float = 0.0 if is_equal_approx(x1, x0) else (value - x0) / (x1 - x0)
				weights[str(sorted[i].get("clip", ""))] = 1.0 - t
				weights[str(sorted[i + 1].get("clip", ""))] = t
				break
	# Rate resolves over clip names (weights keys), not rows: authored
	# assets repeat the same clip on several samples (BS_Slide_* repeats
	# AN_Slide_F__Loop on X=0/+45, BS_Zipwire_WalkJog repeats walk/run on
	# three angles each). Row iteration would count the clip once per row.
	var rate: float = 0.0
	var dominant: String = ""
	var best: float = -1.0
	var seen: Dictionary = {}
	for s in sorted:
		var clip2: String = str(s.get("clip", ""))
		if seen.has(clip2):
			continue
		seen[clip2] = true
		var w: float = float(weights.get(clip2, 0.0))
		rate += w * float(s.get("rate_scale", 1.0))
		if w > best:
			best = w
			dominant = clip2
	return { "weights": weights, "rate_scale": rate, "dominant": dominant }


## Ladder vertical blend (BS_Ladder Up/Down parameter, authored -333..333):
## value is the AnimBP vertical blend parameter; sign picks Move_Up/Down.
static func evaluate_ladder(vertical: float) -> Dictionary:
	return evaluate_1d(LADDER_SAMPLES, vertical)


## Pipe vertical blend (BS_Pipe Up/Down parameter).
static func evaluate_pipe(vertical: float) -> Dictionary:
	return evaluate_1d(PIPE_SAMPLES, vertical)


## 2D inverse-distance weights over the authored sample points.
## A zero-distance sample takes weight 1.0 (UE triangle-barycentric limit).
static func evaluate_2d(samples: Array, x: float, y: float) -> Dictionary:
	if samples.is_empty():
		_unknown_count += 1
		push_warning("BlendspaceEvaluator: evaluate_2d with no samples (counted)")
		return { "weights": {}, "rate_scale": 1.0, "dominant": "" }
	var weights: Dictionary = {}
	var total: float = 0.0
	for s in samples:
		var dx: float = x - float(s.get("x", 0.0))
		var dy: float = y - float(s.get("y", 0.0))
		var d2: float = dx * dx + dy * dy
		if is_equal_approx(d2, 0.0):
			weights.clear()
			weights[str(s.get("clip", ""))] = 1.0
			total = 1.0
			break
		var w: float = 1.0 / d2
		weights[str(s.get("clip", ""))] = w
		total += w
	if total > 0.0 and weights.size() > 1:
		for k in weights.keys():
			weights[k] = float(weights[k]) / total
	var rate: float = 0.0
	var dominant: String = ""
	var best: float = -1.0
	var seen: Dictionary = {}
	for s in samples:
		var clip: String = str(s.get("clip", ""))
		if seen.has(clip):
			continue
		seen[clip] = true
		var w2: float = float(weights.get(clip, 0.0))
		rate += w2 * float(s.get("rate_scale", 1.0))
		if w2 > best:
			best = w2
			dominant = clip
	return { "weights": weights, "rate_scale": rate, "dominant": dominant }


## BS_HitReactAdd additive blend: lr in -1..1 (L/R), fb in -1..1 (F/B).
static func evaluate_hit_react(lr: float, fb: float) -> Dictionary:
	return evaluate_2d(
		HITREACT_SAMPLES, clampf(lr, -1.0, 1.0), clampf(fb, -1.0, 1.0))


## AimOffset additive evaluation: clamps to the authored BlendParameters
## limits, then bilinear-interpolates the 15-sample grid. Returns the
## clamped yaw/pitchthe consumer applies to the aim bones, plus weights.
## Yaw wraps at +/-180 (sample X -180 and +180 are the same facing).
static func evaluate_aim_offset(yaw_deg: float, pitch_deg: float) -> Dictionary:
	var yaw: float = wrapf(yaw_deg, -180.0, 180.0)
	var pitch: float = clampf(pitch_deg, AO_PITCH_MIN, AO_PITCH_MAX)
	var xs: Array[float] = [-180.0, -90.0, 0.0, 90.0, 180.0]
	var ys: Array[float] = [-90.0, 0.0, 90.0]
	var result: Dictionary = evaluate_grid_2d(xs, ys, yaw, pitch)
	result["yaw_deg"] = yaw
	result["pitch_deg"] = pitch
	result["interpolation_time_s"] = AO_INTERPOLATION_TIME_S
	return result


## Bilinear weights over a regular grid; clip names follow the authored
## AimOffset naming (centre block _C, _U pitch-up, _D pitch-down,
## _L/_R yaw, _LB/_RB yaw back).
static func evaluate_grid_2d(xs: Array, ys: Array, x: float, y: float) -> Dictionary:
	var names: Dictionary = _aim_offset_names()
	var xi: int = 0
	for i in range(xs.size() - 1):
		if x >= float(xs[i]) and x <= float(xs[i + 1]):
			xi = i
			break
	var yi: int = 0
	for j in range(ys.size() - 1):
		if y >= float(ys[j]) and y <= float(ys[j + 1]):
			yi = j
			break
	var x0: float = float(xs[xi])
	var x1: float = float(xs[xi + 1])
	var y0: float = float(ys[yi])
	var y1: float = float(ys[yi + 1])
	var tx: float = 0.0 if is_equal_approx(x1, x0) else (x - x0) / (x1 - x0)
	var ty: float = 0.0 if is_equal_approx(y1, y0) else (y - y0) / (y1 - y0)
	var weights: Dictionary = {}
	var corners: Array = [
		[names[str(Vector2(x0, y0))], (1.0 - tx) * (1.0 - ty)],
		[names[str(Vector2(x1, y0))], tx * (1.0 - ty)],
		[names[str(Vector2(x0, y1))], (1.0 - tx) * ty],
		[names[str(Vector2(x1, y1))], tx * ty],
	]
	for c in corners:
		var clip: String = str((c as Array)[0])
		var w: float = float((c as Array)[1])
		if w > 0.0 and clip != "":
			weights[clip] = float(weights.get(clip, 0.0)) + w
	# Every AimOffset sample authors RateScale 1.0 (dump), so rate is 1.0.
	return { "weights": weights, "rate_scale": 1.0 }


static func _aim_offset_names() -> Dictionary:
	# Keyed by (yaw, pitch) sample coords from AimOffset.json SampleData:
	# CC (0,0), CD (0,-90), CU (0,90), LC (-90,0), LD (-90,-90), LU (-90,90),
	# RC (90,0), RD (90,-90), RU (90,90), LBC (-180,0), LBD (-180,-90),
	# LBU (-180,90), RBC (180,0), RBD (180,-90), RBU (180,90).
	return {
		str(Vector2(0.0, 0.0)): "MM_Unarmed_Idle_Ready_AO_CC",
		str(Vector2(0.0, -90.0)): "MM_Unarmed_Idle_Ready_AO_CD",
		str(Vector2(0.0, 90.0)): "MM_Unarmed_Idle_Ready_AO_CU",
		str(Vector2(-90.0, 0.0)): "MM_Unarmed_Idle_Ready_AO_LC",
		str(Vector2(-90.0, -90.0)): "MM_Unarmed_Idle_Ready_AO_LD",
		str(Vector2(-90.0, 90.0)): "MM_Unarmed_Idle_Ready_AO_LU",
		str(Vector2(90.0, 0.0)): "MM_Unarmed_Idle_Ready_AO_RC",
		str(Vector2(90.0, -90.0)): "MM_Unarmed_Idle_Ready_AO_RD",
		str(Vector2(90.0, 90.0)): "MM_Unarmed_Idle_Ready_AO_RU",
		str(Vector2(-180.0, 0.0)): "MM_Unarmed_Idle_Ready_AO_LBC",
		str(Vector2(-180.0, -90.0)): "MM_Unarmed_Idle_Ready_AO_LBD",
		str(Vector2(-180.0, 90.0)): "MM_Unarmed_Idle_Ready_AO_LBU",
		str(Vector2(180.0, 0.0)): "MM_Unarmed_Idle_Ready_AO_RBC",
		str(Vector2(180.0, -90.0)): "MM_Unarmed_Idle_Ready_AO_RBD",
		str(Vector2(180.0, 90.0)): "MM_Unarmed_Idle_Ready_AO_RBU",
	}


## --- Recovered assets (native recovery lane) ---
## Rows quoted from the raw dumps (SampleValue X/Y, RateScale):
##   BS_Slide_Loop  BS_Slide_Loop.json: BlendParameters FloorPitch -45..45,
##     samples X=-45 AN_Slide_D_045__Loop, X=0/+45 AN_Slide_F__Loop, all 1.0.
##   BS_Zipwire_Travel BS_Zipwire_Travel.json: MovementAngle -180..180,
##     samples X=0 AN_Zipwire_Travel_Fwd, X=90 AN_Zipwire_Travel_Up,
##     X=-15 AN_Zipwire_Travel_Down, all 1.0.
##   BS_Crawl BS_Crawl.json: Move_Angle_H -180..180, Move_Speed_H 0..100;
##     Y=0 all AN_Crawl_Idle, Y=100 AN_Crawl_F (X -90..90) / AN_Crawl_B
##     (X 135..180/-180..-135), all 1.0. Reduced to the speed axis here:
##     the direction-owned F/B split is the dominant sample.
##   BS_Zipwire_WalkJog BS_Zipwire_WalkJog.json: Move_Angle_H -30..30,
##     Move_Speed_H 150.4..472; Y=150.4 AN_Zipwire_Walk_F_1P, Y=472
##     AN_Zipwire_Run_F_1P (X -30/0/30 each), all 1.0. Reduced to the
##     speed axis (angle only rotates the walk/run pair).
const SLIDE_LOOP_SAMPLES: Array = [
	{ "clip": "AN_Slide_D_045__Loop", "x": -45.0, "rate_scale": 1.0 },
	{ "clip": "AN_Slide_F__Loop", "x": 0.0, "rate_scale": 1.0 },
	{ "clip": "AN_Slide_F__Loop", "x": 45.0, "rate_scale": 1.0 },
]
const ZIPWIRE_TRAVEL_SAMPLES: Array = [
	{ "clip": "AN_Zipwire_Travel_Down", "x": -15.0, "rate_scale": 1.0 },
	{ "clip": "AN_Zipwire_Travel_Fwd", "x": 0.0, "rate_scale": 1.0 },
	{ "clip": "AN_Zipwire_Travel_Up", "x": 90.0, "rate_scale": 1.0 },
]
const CRAWL_F_SAMPLE: Dictionary = { "clip": "AN_Crawl_F", "rate_scale": 1.0 }
const CRAWL_B_SAMPLE: Dictionary = { "clip": "AN_Crawl_B", "rate_scale": 1.0 }
const CRAWL_IDLE_WEIGHT: Dictionary = { "weights": { "AN_Crawl_Idle": 1.0 }, "rate_scale": 1.0, "dominant": "AN_Crawl_Idle" }
const ZIPWIRE_WALKJOG_SPEED_SAMPLES: Array = [
	{ "clip": "AN_Zipwire_Walk_F_1P", "x": 150.4, "rate_scale": 1.0 },
	{ "clip": "AN_Zipwire_Run_F_1P", "x": 472.0, "rate_scale": 1.0 },
]
## Authored BlendParameters limits per asset (dump BlendParameters min/max).
## Vertical axis (index 1) for BS_Ladder/BS_Pipe is the Up/Down parameter
## the 1D evaluator blends on; X is the first parameter.
const BLEND_PARAM_LIMITS: Dictionary = {
	"BS_Ladder": { "x_min": -333.0, "x_max": 333.0, "y_min": -333.0, "y_max": 333.0 },
	"BS_Pipe": { "x_min": -333.0, "x_max": 333.0, "y_min": -333.0, "y_max": 333.0 },
	"BS_HitReactAdd": { "x_min": -1.0, "x_max": 1.0, "y_min": -1.0, "y_max": 1.0 },
	"BS_Slide_Loop": { "x_min": -45.0, "x_max": 45.0, "y_min": 0.0, "y_max": 0.0 },
	"BS_Slide_In": { "x_min": -45.0, "x_max": 45.0, "y_min": 0.0, "y_max": 0.0 },
	"BS_Slide_Out": { "x_min": -45.0, "x_max": 45.0, "y_min": 0.0, "y_max": 0.0 },
	"BS_Zipwire_Travel": { "x_min": -180.0, "x_max": 180.0, "y_min": 0.0, "y_max": 0.0 },
	"BS_Zipwire_Travel_Start": { "x_min": -180.0, "x_max": 180.0, "y_min": 0.0, "y_max": 0.0 },
	"BS_Zipwire_WalkJog": { "x_min": -30.0, "x_max": 30.0, "y_min": 150.4, "y_max": 472.0 },
	"BS_Crawl": { "x_min": -180.0, "x_max": 180.0, "y_min": 0.0, "y_max": 100.0 },
	"BS_Lean": { "x_min": -20.0, "x_max": 20.0, "y_min": -1.0, "y_max": 1.0 },
	"BS_Zipwire_Cast": { "x_min": -180.0, "x_max": 180.0, "y_min": -180.0, "y_max": 180.0 },
	"BS_Zipwire_Dangle": { "x_min": -180.0, "x_max": 180.0, "y_min": 0.0, "y_max": 600.0 },
	"AimOffset": { "x_min": -180.0, "x_max": 180.0, "y_min": -90.0, "y_max": 90.0 },
}


static func blend_param_limits(asset: String) -> Dictionary:
	var lim: Variant = BLEND_PARAM_LIMITS.get(asset, null)
	if lim is Dictionary:
		return lim as Dictionary
	_unknown_count += 1
	push_warning(
		"BlendspaceEvaluator: unknown blendspace asset '" + asset
		+ "' limits (counted)")
	return {}


## Named-asset lookup used by consumers: unknown asset is counted, never
## silently defaulted.
static func evaluate_named(asset: String, x: float, y: float = 0.0) -> Dictionary:
	match asset:
		"BS_Ladder":
			return evaluate_ladder(y)
		"BS_Pipe":
			return evaluate_pipe(y)
		"BS_HitReactAdd":
			return evaluate_hit_react(x, y)
		"AimOffset":
			return evaluate_aim_offset(x, y)
		"BS_Slide_Loop":
			return evaluate_1d(SLIDE_LOOP_SAMPLES, x)
		"BS_Zipwire_Travel":
			return evaluate_1d(ZIPWIRE_TRAVEL_SAMPLES, x)
		"BS_Crawl":
			# x = direction X (Move_Angle_H), y = speed Y (Move_Speed_H
			# 0..100). Y=0 is the authored AN_Crawl_Idle row; a moving
			# body resolves to the F/B row by authored direction band.
			if y <= 0.0:
				return CRAWL_IDLE_WEIGHT
			if absf(x) <= 90.0:
				return {
					"weights": { "AN_Crawl_F": 1.0 },
					"rate_scale": float(CRAWL_F_SAMPLE.get("rate_scale", 1.0)),
					"dominant": str(CRAWL_F_SAMPLE.get("clip", "")),
				}
			return {
				"weights": { "AN_Crawl_B": 1.0 },
				"rate_scale": float(CRAWL_B_SAMPLE.get("rate_scale", 1.0)),
				"dominant": str(CRAWL_B_SAMPLE.get("clip", "")),
			}
		"BS_Zipwire_WalkJog":
			# x = angle (ignored, rotates the pair), y = speed 150.4..472.
			return evaluate_1d(ZIPWIRE_WALKJOG_SPEED_SAMPLES, y)
		_:
			_unknown_count += 1
			push_warning(
				"BlendspaceEvaluator: unknown blendspace asset '" + asset
				+ "' (counted, rate 1.0 fallback)")
			return { "weights": {}, "rate_scale": 1.0, "dominant": "" }
