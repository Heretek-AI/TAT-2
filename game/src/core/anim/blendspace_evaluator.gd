class_name BlendspaceEvaluator
extends RefCounted
## UE BlendSpace evaluator (Depth-1 UE-ANIM): 1D/2D sample weights plus
## the authored per-sample RateScale product the port previously dropped.
##
## Data source verdict: game/data/generated/anims_meta.json now carries
## generated `blendspaces` rows (tools/parse_anim_meta.py). Every row
## below was quoted from the raw dump asset + field at authoring time and
## matches the generated payload:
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
## (anim_proof_census.md §5). Generated payload: anims_meta.json
## `blendspaces` (tools/parse_anim_meta.py); this table is kept as the
## audit quote cross-checked against it.
##
## Semantics (UE BlendSpace1D/2D):
## - 1D: two neighbouring samples by |value - sample X|; weights linear,
##   outside the range the edge sample takes weight 1.0.
## - 2D: triangle-barycentric interpolation over the authored
##   BlendSpaceData.Triangles (sample indices + UV vertices), clamped to
##   the authored extents; interior points get barycentric weights over
##   their containing triangle, exterior points clamp to the nearest
##   triangle edge/vertex (UE perimeter behaviour). The old inverse-
##   distance (1/d2) over ALL samples is GONE (T08-02 flaw: it contradicts
##   the authored triangulation and bleeds weight to far samples).
##   AimOffset keeps its regular-grid bilinear path (15 samples).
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
## BS_HitReactAdd authored triangulation (dump BlendSpaceData.Triangles,
## sample-index triples over HITREACT_SAMPLES order R0/B1/L2/F3/Neutral4;
## vertices are the UV coords of those samples — evaluate_2d recomputes
## barycentrics from the sample X/Y, which the UV vertices mirror).
## Steam: UBlendSpace::BlendSpaceData.Triangles @extracted
##   BS_HitReactAdd.json (4 triangles)
const HITREACT_TRIANGLES: Array = [
	{ "indices": [1, 4, 2] },
	{ "indices": [1, 0, 4] },
	{ "indices": [4, 3, 2] },
	{ "indices": [0, 3, 4] },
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
const CRAWL_IDLE_WEIGHT: Dictionary = {
	"weights": { "AN_Crawl_Idle": 1.0 },
	"rate_scale": 1.0,
	"dominant": "AN_Crawl_Idle",
}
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

static var _unknown_count: int = 0


## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
static func unknown_asset_count() -> int:
	return _unknown_count


## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
static func reset_unknown_count() -> void:
	_unknown_count = 0


## 1D evaluation: returns {weights: {clip: w}, rate_scale, dominant}.
## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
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
## Steam: UBlendSpace BS_Ladder
## (extracted/json/Art/Animation/Base/Anim/Traversal/Ladder/BS_Ladder.json)
static func evaluate_ladder(vertical: float) -> Dictionary:
	return evaluate_1d(LADDER_SAMPLES, vertical)


## Pipe vertical blend (BS_Pipe Up/Down parameter).
## Steam: UBlendSpace BS_Pipe
## (extracted/json/Art/Animation/Base/Anim/Traversal/Pipe/BS_Pipe.json)
static func evaluate_pipe(vertical: float) -> Dictionary:
	return evaluate_1d(PIPE_SAMPLES, vertical)


## 2D triangle-barycentric weights over the authored triangulation.
## `samples` are {clip, x, y, rate_scale} rows in authored order (indices
## match the dump SampleData order); `triangles` are the authored
## BlendSpaceData.Triangles rows ({sample_indices[3], vertices[3]} in
## UV space — vertices are used ONLY for containment/barycentric tests,
## weights always land on the sample clips). A point inside a triangle
## gets exact barycentric weights; a point outside clamps to the
## nearest edge point (closest point on the nearest segment, barycentric
## along that edge) so weights stay in [0,1] and sum to 1.0. When
## `triangles` is empty (pre-generated-payload callers), the authored
## diamond hull around the samples is built once via _diamond_triangles
## (Neutral centre = last sample when it sits at the centroid).
## Steam: UBlendSpace::BlendSpaceData.Triangles @extracted
##   BS_HitReactAdd.json (Triangles[SampleIndices,Vertices])
static func evaluate_2d(
	samples: Array,
	x: float,
	y: float,
	triangles: Array = [],
) -> Dictionary:
	if samples.is_empty():
		_unknown_count += 1
		push_warning("BlendspaceEvaluator: evaluate_2d with no samples (counted)")
		return { "weights": {}, "rate_scale": 1.0, "dominant": "" }
	var tris: Array = triangles
	if tris.is_empty():
		tris = _diamond_triangles(samples)
	var weights: Dictionary = _barycentric_weights(samples, tris, x, y)
	var rate: float = 0.0
	var dominant: String = ""
	var best: float = -1.0
	for s in samples:
		var clip: String = str(s.get("clip", ""))
		var w2: float = float(weights.get(clip, 0.0))
		rate += w2 * float(s.get("rate_scale", 1.0))
		if w2 > best:
			best = w2
			dominant = clip
	return { "weights": weights, "rate_scale": rate, "dominant": dominant }


## Triangle rows in evaluate_2d shape ({indices, verts}), built from the
## authored sample points when a caller supplies no triangulation: the
## centroid sample (last row) fans to consecutive hull pairs — the
## HitReactAdd diamond (R/B/L/F around Neutral) this evaluator ships.
## Port-only: _diamond_triangles() port blendspace triangulation helper; UE BlendSpace
static func _diamond_triangles(samples: Array) -> Array:
	var n: int = samples.size()
	if n < 3:
		return []
	var centre: int = n - 1
	var out: Array = []
	for i in range(n - 1):
		var nxt: int = (i + 1) % (n - 1)
		out.append({
			"indices": [i, nxt, centre],
			"verts": [
				_sample_xy(samples[i]),
				_sample_xy(samples[nxt]),
				_sample_xy(samples[centre]),
			],
		})
	return out


## Port-only: _sample_xy() port blendspace triangulation helper; UE BlendSpace samplin
static func _sample_xy(s: Dictionary) -> Vector2:
	return Vector2(float(s.get("x", 0.0)), float(s.get("y", 0.0)))


## Port-only: _tri_verts() port blendspace triangulation helper; UE BlendSpace samplin
static func _tri_verts(tri: Dictionary) -> Array:
	var verts: Array = tri.get("verts", []) as Array
	if verts.size() == 3:
		return verts
	# Authored rows carry vertices[3] as {x,y} dicts (anim_maps shape).
	var out: Array = []
	for v in tri.get("vertices", []) as Array:
		if v is Dictionary:
			var vd := v as Dictionary
			out.append(Vector2(float(vd.get("x", 0.0)), float(vd.get("y", 0.0))))
		elif v is Vector2:
			out.append(v)
	return out


## Port-only: _tri_indices() port blendspace triangulation helper; UE BlendSpace sampl
static func _tri_indices(tri: Dictionary) -> Array:
	var idx: Variant = tri.get("indices", tri.get("sample_indices", null))
	return idx as Array if idx is Array else []


## Barycentric weights {clip: w} for (x,y) over `tris` (evaluate_2d
## shape). Interior test per triangle via barycentric coords; falls back
## to the closest edge point of the nearest triangle (perimeter clamp).
## Port-only: _barycentric_weights() port blendspace triangulation helper; UE BlendSpa
static func _barycentric_weights(
	samples: Array,
	tris: Array,
	x: float,
	y: float,
) -> Dictionary:
	var p := Vector2(x, y)
	for tri_v in tris:
		var tri := tri_v as Dictionary
		var geom: Dictionary = _tri_geom(samples, tri)
		if geom.is_empty():
			continue
		var bary: Vector3 = _barycentric(
			p, geom["a"] as Vector2, geom["b"] as Vector2, geom["c"] as Vector2)
		if bary.x >= -0.0001 and bary.y >= -0.0001 and bary.z >= -0.0001:
			return _weights_from(
				samples, geom["idx"] as Array, [bary.x, bary.y, bary.z])
	var edge: Dictionary = _closest_edge(samples, tris, p)
	if edge.is_empty():
		return {}
	var eidx: Array = edge.get("indices", []) as Array
	var et: float = float(edge.get("t", 0.0))
	return _weights_from(samples, eidx, [1.0 - et, et])


## Resolved triangle geometry {idx, a, b, c} for one tri row, or {} when
## malformed. Index-only rows (HITREACT_TRIANGLES) derive UV verts from
## the samples (UV vertices mirror sample X/Y in the dump).
## Port-only: _tri_geom() port blendspace triangulation helper; UE BlendSpace sampling
static func _tri_geom(samples: Array, tri: Dictionary) -> Dictionary:
	var idx: Array = _tri_indices(tri)
	var verts: Array = _tri_verts(tri)
	if verts.size() != 3 and idx.size() == 3:
		verts = [
			_sample_xy(samples[int(idx[0])]),
			_sample_xy(samples[int(idx[1])]),
			_sample_xy(samples[int(idx[2])]),
		]
	if idx.size() != 3 or verts.size() != 3:
		return {}
	return {
		"idx": idx,
		"a": verts[0],
		"b": verts[1],
		"c": verts[2],
	}


## Closest perimeter point over all edges: {indices[2], t} of the edge
## whose closest point to `p` is nearest (UE perimeter clamp).
## Port-only: _closest_edge() port blendspace triangulation helper; UE BlendSpace samp
static func _closest_edge(samples: Array, tris: Array, p: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_d2: float = INF
	for tri_v in tris:
		var geom: Dictionary = _tri_geom(samples, tri_v as Dictionary)
		if geom.is_empty():
			continue
		var idx: Array = geom["idx"] as Array
		var corners: Array = [geom["a"], geom["b"], geom["c"]]
		for e in range(3):
			var e0: Vector2 = corners[e] as Vector2
			var e1: Vector2 = corners[(e + 1) % 3] as Vector2
			var t: float = _closest_t(p, e0, e1)
			var d2: float = p.distance_squared_to(e0.lerp(e1, t))
			if d2 < best_d2:
				best_d2 = d2
				best = {
					"indices": [idx[e], idx[(e + 1) % 3]],
					"t": t,
				}
	return best


## Port-only: _barycentric() port blendspace triangulation helper; UE BlendSpace sampl
static func _barycentric(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Vector3:
	var v0: Vector2 = b - a
	var v1: Vector2 = c - a
	var v2: Vector2 = p - a
	var den: float = v0.x * v1.y - v1.x * v0.y
	if is_equal_approx(den, 0.0):
		return Vector3(-1.0, -1.0, -1.0)
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var v: float = (v0.x * v2.y - v2.x * v0.y) / den
	return Vector3(1.0 - u - v, u, v)


## Port-only: _closest_t() port blendspace triangulation helper; UE BlendSpace samplin
static func _closest_t(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var len2: float = ab.length_squared()
	if is_equal_approx(len2, 0.0):
		return 0.0
	return clampf((p - a).dot(ab) / len2, 0.0, 1.0)


## Port-only: _weights_from() port blendspace triangulation helper; UE BlendSpace samp
static func _weights_from(samples: Array, idx: Array, ws: Array) -> Dictionary:
	var out: Dictionary = {}
	for i in range(idx.size()):
		var si: int = int(idx[i])
		if si < 0 or si >= samples.size():
			continue
		var clip: String = str((samples[si] as Dictionary).get("clip", ""))
		var w: float = float(ws[i]) if i < ws.size() else 0.0
		if w > 0.0 and clip != "":
			out[clip] = float(out.get(clip, 0.0)) + w
	return out


## BS_HitReactAdd additive blend: lr in -1..1 (L/R), fb in -1..1 (F/B).
## Steam: UBlendSpace::GetWeight (BS_HitReactAdd) @extracted
##   BS_HitReactAdd.json
static func evaluate_hit_react(lr: float, fb: float) -> Dictionary:
	return evaluate_2d(
		HITREACT_SAMPLES,
		clampf(lr, -1.0, 1.0),
		clampf(fb, -1.0, 1.0),
		HITREACT_TRIANGLES)


## AimOffset additive evaluation: clamps to the authored BlendParameters
## limits, then bilinear-interpolates the 15-sample grid. Returns the
## clamped yaw/pitchthe consumer applies to the aim bones, plus weights.
## Yaw wraps at +/-180 (sample X -180 and +180 are the same facing).
## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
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
## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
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


## Steam: AimOffset SampleData (raw dump, see header); sample-name keying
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


## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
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
## Port-only: port blendspace mathematics; shipped UBlendSpace assets are data (BlendSpaceData),
## engine-side GetWeight has no port body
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
