class_name BlendspaceEvaluator
extends RefCounted
## Data-driven blendspace evaluation over the two generated blendspace
## tables (REAP2-BLEND). No sample table is hand-quoted here: every weight
## comes from a generated row, and an absent/invalid row is a counted
## unknown (empty weights, rate sentinel 1.0), never a defaulted blend.
##
## Data sources (merge policy lives in GuardAnimationLibrary.blendspace_row):
## - anim_maps.json "blendspaces" (tools/parse_class_assets.py:
##   extract_blendspace) authors triangles / segments / grid_samples /
##   dimension_indices / interpolate_using_grid /
##   target_weight_interpolation_speed_per_sec and samples
##   {animation, sample_value{x,y,z}, rate_scale}. It DROPS
##   InterpolationTime.
## - anims_meta.json "blendspaces" (tools/parse_anim_meta.py:
##   _blendspace_row) authors {name,type,skeleton,
##   blend_parameters[{name,min,max,grid}], samples[{clip,x,y,rate_scale}]}
##   plus interpolation{interpolation_time} when authored (AimOffset
##   0.2). It has NO triangles/grid, so it can never feed the triangle
##   law; its samples fill a merged row only when anim_maps has none.
## evaluate_row accepts either parser's row shape directly (samples are
## normalized from both); evaluate_named always pulls the merged row.
##
## Convention: x = blend_parameters[0] value, y = blend_parameters[1]
## value. Inputs clamp to authored param min/max where present; yaw is
## NEVER wrapped (AimOffset authors distinct +/-180 columns). Laws:
## - "triangle_2d": barycentric over authored triangles in normalized UV
##   (authored min/max; a null bound falls back to the sample extent,
##   derivation). Outside the hull -> closest-edge clamp (derivation).
## - "segment_1d": linear on the chosen axis (dimension_indices[0] when
##   authored; else BlendSpace1D -> axis 0; else the axis with authored
##   sample variation, axis 0 on a both-vary tie). Authored `segments`
##   (sample-index pairs) drive it when present; sorted-sample
##   bracketing is then a derivation. Outside range -> edge sample 1.0.
## - "grid_derivation": interpolate_using_grid rows. The cell-indexing
##   formula is NOT in the dump, so this is a labelled continuous
##   derivation: bilinear over authored sample positions for 2D grid
##   assets, segment-linear for 1D grid assets. Never hard bands, never
##   axis drops.
## - "unknown": absent/invalid row (counted, see unknown_asset_count).
## Weights aggregate by clip name with += per sample row (duplicate
## clips accumulate); rate_scale = sum(weight_i * RateScale_i) per
## sample row, before clip aggregation.
##
## STILL_UNVERIFIED (carried, never applied): grid cell indexing;
## perimeter/outside-hull clamp formula (closest-edge here is a
## derivation); temporal application law for InterpolationTime /
## TargetWeightInterpolationSpeedPerSec / ease flags (authored VALUES
## only — no smoothing/damping is applied); unauthored param bounds
## (sample-extent substitution inside evaluation only, never reported
## as authored — see blend_param_limits); RateScale -> AnimationPlayer
## speed_scale landing (no consumer seam is proven, see callers).
##
## Steam: tools/parse_anim_meta.py:324 (_blendspace_row), :375-392
## Steam: tools/parse_class_assets.py:459 (extract_blendspace), :476-534

static var _unknown_count: int = 0


## Port-only: port unknown-asset counter over generated rows; no shipped
## Script counterpart function
static func unknown_asset_count() -> int:
	return _unknown_count


## Port-only: port unknown-asset counter reset; no shipped Script
## counterpart function
static func reset_unknown_count() -> void:
	_unknown_count = 0


## Merged-row evaluation by asset name. Unknown asset -> counted unknown
## (empty weights, rate sentinel 1.0, law "unknown").
## Port-only: port evaluation glue over the merged generated row
## Steam: row shapes tools/parse_anim_meta.py:324-392; tools/
##   parse_class_assets.py:459-534
static func evaluate_named(asset: String, x: float, y: float = 0.0) -> Dictionary:
	var row: Dictionary = GuardAnimationLibrary.blendspace_row(asset)
	if row.is_empty():
		_count_unknown(asset)
		return _unknown_result(asset)
	var result: Dictionary = evaluate_row(row, x, y)
	result["asset"] = asset
	return result


## Evaluate one generated blendspace row (either parser's shape) at
## (x, y). Returns {weights:{clip:w}, rate_scale, dominant, asset, law}
## plus interpolation_time_s / target_weight_speed_per_sec only when the
## row authors them (absent otherwise — never invented, never smoothed).
## Port-only: STILL_UNVERIFIED derivation laws over authored rows (grid
##   cell indexing and outside-hull clamp are not in the dumps)
## Steam: tools/parse_anim_meta.py:324-392 (meta row + interpolation);
##   tools/parse_class_assets.py:459-534 (maps row: triangles, segments,
##   grid_samples, dimension_indices, interpolate_using_grid)
static func evaluate_row(row: Dictionary, x: float, y: float = 0.0) -> Dictionary:
	var asset: String = str(row.get("name", row.get("asset", "")))
	var samples: Array = _samples(row)
	if samples.is_empty():
		_count_unknown(asset)
		return _unknown_result(asset)
	var cx: float = _clamp_authored(row, 0, x)
	var cy: float = _clamp_authored(row, 1, y)
	var law: String = "unknown"
	var per_row: Array = []
	if _is_grid(row):
		law = "grid_derivation"
		if _is_two_dimensional(row, samples):
			per_row = _bilinear_per_row(samples, cx, cy)
		else:
			var axis: int = _segment_axis(row, samples)
			per_row = _sorted_per_row(samples, axis, cx if axis == 0 else cy)
	else:
		var triangles = row.get("triangles", null)
		if triangles is Array and not (triangles as Array).is_empty():
			law = "triangle_2d"
			per_row = _triangle_per_row(row, samples, cx, cy)
		else:
			law = "segment_1d"
			var seg_axis: int = _segment_axis(row, samples)
			var segs = row.get("segments", [])
			per_row = _segment_per_row(
				samples,
				seg_axis,
				cx if seg_axis == 0 else cy,
				segs as Array if segs is Array else []
			)
	if per_row.is_empty():
		_count_unknown(asset)
		return _unknown_result(asset)
	var result: Dictionary = _finish(row, samples, asset, law, per_row)
	if (result.get("weights", {}) as Dictionary).is_empty():
		_count_unknown(asset)
		return _unknown_result(asset)
	return result


## Authored blend-parameter limits for one asset, keyed by stringified
## param index: {asset, "0": {name?, min?, max?}, "1": {...}}. A null
## authored bound OMITS that key (D8: inferred/sample-extent bounds are
## never presented as authored; the extent fallback exists only inside
## evaluation). Unknown asset -> counted unknown, {} returned.
## Steam: blend_parameters tools/parse_anim_meta.py:331-348 (name/min/
##   max/grid); tools/parse_class_assets.py:446-456 (display_name/min/
##   max/grid_num/snap_to_grid)
static func blend_param_limits(asset: String) -> Dictionary:
	var row: Dictionary = GuardAnimationLibrary.blendspace_row(asset)
	if row.is_empty():
		_count_unknown(asset)
		return {}
	var out: Dictionary = { "asset": asset }
	var params = row.get("blend_parameters", [])
	if not (params is Array):
		return out
	for i in range((params as Array).size()):
		var entry: Dictionary = {}
		var p = (params as Array)[i]
		if p is Dictionary:
			var pd := p as Dictionary
			var nm = pd.get("display_name", pd.get("name", null))
			if nm is String and str(nm) != "":
				entry["name"] = str(nm)
			var mn = pd.get("min", null)
			if _is_num(mn):
				entry["min"] = float(mn)
			var mx = pd.get("max", null)
			if _is_num(mx):
				entry["max"] = float(mx)
		out[str(i)] = entry
	return out


## Port-only: counted-unknown idiom (mirror GameplayTags.unknown_count)
static func _count_unknown(asset: String) -> void:
	_unknown_count += 1
	push_warning("BlendspaceEvaluator: unknown blendspace '" + asset + "' (counted)")


## Port-only: unknown sentinel result (empty weights, rate 1.0)
static func _unknown_result(asset: String) -> Dictionary:
	return {
		"weights": {},
		"rate_scale": 1.0,
		"dominant": "",
		"asset": asset,
		"law": "unknown",
	}


## Port-only: aggregate per-sample-row weights by clip (+=), rate_scale
## = sum(weight_i * RateScale_i) per sample row, dominant = max weight
## (first wins ties); carry authored temporal values verbatim.
## Steam: sample rows tools/parse_anim_meta.py:349-374 (clip, x, y,
##   rate_scale); tools/parse_class_assets.py:460-475 (animation,
##   sample_value, rate_scale); temporal tools/parse_anim_meta.py:
##   382-391 (interpolation_time), tools/parse_class_assets.py:526-528
##   (target_weight_interpolation_speed_per_sec)
static func _finish(
	row: Dictionary, samples: Array, asset: String, law: String, per_row: Array
) -> Dictionary:
	var weights: Dictionary = {}
	var rate: float = 0.0
	for pr in per_row:
		if not (pr is Dictionary):
			continue
		var idx: int = int((pr as Dictionary).get("index", -1))
		var w: float = float((pr as Dictionary).get("weight", 0.0))
		if idx < 0 or idx >= samples.size() or w <= 0.0:
			continue
		var s := samples[idx] as Dictionary
		var clip: String = str(s.get("clip", ""))
		if clip == "":
			continue
		weights[clip] = float(weights.get(clip, 0.0)) + w
		rate += w * float(s.get("rate_scale", 1.0))
	var dominant: String = ""
	var best: float = -1.0
	for clip_v in weights.keys():
		var clip: String = str(clip_v)
		var w: float = float(weights[clip_v])
		if w > best:
			best = w
			dominant = clip
	var result: Dictionary = {
		"weights": weights,
		"rate_scale": rate,
		"dominant": dominant,
		"asset": asset,
		"law": law,
	}
	var interp = row.get("interpolation", null)
	if interp is Dictionary:
		var it = (interp as Dictionary).get("interpolation_time", null)
		if _is_num(it):
			result["interpolation_time_s"] = float(it)
	var tw = row.get("target_weight_interpolation_speed_per_sec", null)
	if _is_num(tw):
		result["target_weight_speed_per_sec"] = float(tw)
	return result


## Steam: both parsers' sample shapes (see _finish cites)
static func _samples(row: Dictionary) -> Array:
	var out: Array = []
	var raw = row.get("samples", [])
	if not (raw is Array):
		return out
	for s in raw as Array:
		if not (s is Dictionary):
			continue
		var sd := s as Dictionary
		var clip: String = ""
		var sx: float = 0.0
		var sy: float = 0.0
		var sv = sd.get("sample_value", null)
		if sv is Dictionary:
			clip = str(sd.get("animation", ""))
			sx = _num_or((sv as Dictionary).get("x", null), 0.0)
			sy = _num_or((sv as Dictionary).get("y", null), 0.0)
		else:
			clip = str(sd.get("clip", sd.get("animation", "")))
			sx = _num_or(sd.get("x", null), 0.0)
			sy = _num_or(sd.get("y", null), 0.0)
		out.append({
			"clip": clip,
			"x": sx,
			"y": sy,
			"rate_scale": _num_or(sd.get("rate_scale", null), 1.0),
		})
	return out


## Port-only: numeric guard for generated JSON values (null unauthored)
static func _is_num(v: Variant) -> bool:
	return (v is int or v is float) and not (v is bool)


## Port-only: numeric-or-default for generated JSON values
static func _num_or(v: Variant, fallback: float) -> float:
	return float(v) if _is_num(v) else fallback


## Port-only: sample coordinate on axis 0 (x) / 1 (y), normalized rows
static func _coord(sample: Dictionary, axis: int) -> float:
	return float(sample.get("x" if axis == 0 else "y", 0.0))


## Steam: authored bound read from blend_parameters (both parsers emit
##   "min"/"max"); null == unauthored in the dump
static func _authored_min(row: Dictionary, axis: int) -> Variant:
	var params = row.get("blend_parameters", [])
	if not (params is Array) or axis < 0 or axis >= (params as Array).size():
		return null
	var p = (params as Array)[axis]
	return (p as Dictionary).get("min", null) if p is Dictionary else null


## Steam: authored max read from blend_parameters (see _authored_min)
static func _authored_max(row: Dictionary, axis: int) -> Variant:
	var params = row.get("blend_parameters", [])
	if not (params is Array) or axis < 0 or axis >= (params as Array).size():
		return null
	var p = (params as Array)[axis]
	return (p as Dictionary).get("max", null) if p is Dictionary else null


## Port-only: clamp one input to its authored param bounds where present
## (unauthored bound = no clamp on that side; never wraps)
## Steam: bounds from blend_parameters (tools/parse_anim_meta.py:
##   331-348; tools/parse_class_assets.py:446-456)
static func _clamp_authored(row: Dictionary, axis: int, value: float) -> float:
	var lo = _authored_min(row, axis)
	if _is_num(lo):
		value = maxf(value, float(lo))
	var hi = _authored_max(row, axis)
	if _is_num(hi):
		value = minf(value, float(hi))
	return value


## Port-only: sample-axis extent (min when want_min) over normalized rows
static func _extent(samples: Array, axis: int, want_min: bool) -> float:
	var best: float = _coord(samples[0] as Dictionary, axis)
	for s in samples:
		var c: float = _coord(s as Dictionary, axis)
		best = minf(best, c) if want_min else maxf(best, c)
	return best


## Port-only: authored variation span on an axis (0.0 when constant)
static func _variation(samples: Array, axis: int) -> float:
	if samples.is_empty():
		return 0.0
	return _extent(samples, axis, false) - _extent(samples, axis, true)


## Port-only: UV bounds for the triangle law — authored min/max where
## present, else the sample extent (derivation, labelled in header;
## never reported as authored)
## Steam: authored triangle vertices are normalized UV coords
##   (tools/parse_class_assets.py:481-494)
static func _uv_bounds(row: Dictionary, samples: Array, axis: int) -> Vector2:
	var lo = _authored_min(row, axis)
	var hi = _authored_max(row, axis)
	var mn: float = float(lo) if _is_num(lo) else _extent(samples, axis, true)
	var mx: float = float(hi) if _is_num(hi) else _extent(samples, axis, false)
	return Vector2(mn, mx)


## Port-only: map a clamped param value into normalized UV on one axis
static func _to_uv(value: float, bounds: Vector2) -> float:
	var span: float = bounds.y - bounds.x
	return (value - bounds.x) / span if span > 1e-12 else 0.0


## Steam: bInterpolateUsingGrid (tools/parse_class_assets.py:525,
##   emitted as interpolate_using_grid)
static func _is_grid(row: Dictionary) -> bool:
	var v = row.get("interpolate_using_grid", null)
	return bool(v) if v is bool else false


## Port-only: 2D-vs-1D split for the grid derivation (BlendSpace1D
##   rows and single-axis-varying rows take the segment path)
## Steam: asset kind tools/parse_anim_meta.py:377 (type);
##   tools/parse_class_assets.py:580-584 (blendspace_kind by class)
static func _is_two_dimensional(row: Dictionary, samples: Array) -> bool:
	var kind: String = str(row.get("type", row.get("kind", "")))
	if kind == "BlendSpace1D":
		return false
	return _variation(samples, 0) > 1e-12 and _variation(samples, 1) > 1e-12


## Port-only: 1D axis choice — dimension_indices[0] when authored, else
## BlendSpace1D -> axis 0, else the axis with authored variation (axis 0
## on both-vary/neither-vary ties, a documented derivation tie-break)
## Steam: dimension_indices tools/parse_class_assets.py:524;
##   kind tools/parse_anim_meta.py:377
static func _segment_axis(row: Dictionary, samples: Array) -> int:
	var dim = row.get("dimension_indices", null)
	if dim is Array and not (dim as Array).is_empty():
		var d = (dim as Array)[0]
		if _is_num(d) and (int(d) == 0 or int(d) == 1):
			return int(d)
	elif _is_num(dim) and (int(dim) == 0 or int(dim) == 1):
		return int(dim)
	var kind: String = str(row.get("type", row.get("kind", "")))
	if kind == "BlendSpace1D":
		return 0
	if _variation(samples, 0) <= 1e-12 and _variation(samples, 1) > 1e-12:
		return 1
	return 0


## Port-only: sample indices sorted by (axis coord, authored index)
static func _sorted_indices(samples: Array, axis: int) -> Array:
	var order: Array = []
	for i in range(samples.size()):
		order.append(i)
	for i in range(1, order.size()):
		var j: int = i
		while j > 0:
			var a: int = int(order[j - 1])
			var b: int = int(order[j])
			var ca: float = _coord(samples[a] as Dictionary, axis)
			var cb: float = _coord(samples[b] as Dictionary, axis)
			if cb < ca - 1e-12 or (is_equal_approx(ca, cb) and b < a):
				order[j - 1] = b
				order[j] = a
				j -= 1
			else:
				break
	return order


## Port-only: sorted-sample bracketing on one axis (derivation when no
## authored segments exist); outside range -> edge sample weight 1.0
static func _sorted_per_row(samples: Array, axis: int, value: float) -> Array:
	var order: Array = _sorted_indices(samples, axis)
	var first: int = int(order[0])
	var last: int = int(order[order.size() - 1])
	if value <= _coord(samples[first] as Dictionary, axis):
		return [{ "index": first, "weight": 1.0 }]
	if value >= _coord(samples[last] as Dictionary, axis):
		return [{ "index": last, "weight": 1.0 }]
	for k in range(order.size() - 1):
		var i0: int = int(order[k])
		var i1: int = int(order[k + 1])
		var a: float = _coord(samples[i0] as Dictionary, axis)
		var b: float = _coord(samples[i1] as Dictionary, axis)
		if value < a or value > b:
			continue
		if b - a <= 1e-12:
			return [{ "index": i0, "weight": 1.0 }]
		var t: float = clampf((value - a) / (b - a), 0.0, 1.0)
		var out: Array = []
		if 1.0 - t > 0.0:
			out.append({ "index": i0, "weight": 1.0 - t })
		if t > 0.0:
			out.append({ "index": i1, "weight": t })
		return out
	return [{ "index": last, "weight": 1.0 }]


## Port-only: edge sample for a value outside every authored segment —
## the min-coord sample below range, max-coord sample above range
static func _edge_sample(samples: Array, axis: int, value: float) -> int:
	var min_i: int = 0
	var max_i: int = 0
	for i in range(samples.size()):
		var c: float = _coord(samples[i] as Dictionary, axis)
		if c < _coord(samples[min_i] as Dictionary, axis):
			min_i = i
		if c > _coord(samples[max_i] as Dictionary, axis):
			max_i = i
	var min_c: float = _coord(samples[min_i] as Dictionary, axis)
	return min_i if value < min_c else max_i


## Steam: authored segments are sample-index pairs over BlendSpaceData
##   vertices_uv (tools/parse_class_assets.py:495-510); segment-linear
##   interpolation between the pair's sample positions is the authored
##   segment law — sorted bracketing (above) is the derivation fallback
static func _segment_per_row(
	samples: Array, axis: int, value: float, segments: Array
) -> Array:
	if segments.is_empty():
		return _sorted_per_row(samples, axis, value)
	for seg in segments:
		if not (seg is Dictionary):
			continue
		var idxs = (seg as Dictionary).get("sample_indices", [])
		if not (idxs is Array) or (idxs as Array).size() < 2:
			continue
		var i0v = (idxs as Array)[0]
		var i1v = (idxs as Array)[1]
		if not _is_num(i0v) or not _is_num(i1v):
			continue
		var i0: int = int(i0v)
		var i1: int = int(i1v)
		if i0 < 0 or i1 < 0 or i0 >= samples.size() or i1 >= samples.size():
			continue
		var a: float = _coord(samples[i0] as Dictionary, axis)
		var b: float = _coord(samples[i1] as Dictionary, axis)
		if value < minf(a, b) - 1e-9 or value > maxf(a, b) + 1e-9:
			continue
		if absf(b - a) <= 1e-12:
			return [{ "index": i0, "weight": 1.0 }]
		var t: float = clampf((value - a) / (b - a), 0.0, 1.0)
		var out: Array = []
		if 1.0 - t > 0.0:
			out.append({ "index": i0, "weight": 1.0 - t })
		if t > 0.0:
			out.append({ "index": i1, "weight": t })
		return out
	var edge: int = _edge_sample(samples, axis, value)
	return [{ "index": edge, "weight": 1.0 }]


## Port-only: bracket {lo, hi, t} of value in a sorted unique axis list
static func _bracket_positions(vals: Array, value: float) -> Dictionary:
	var n: int = vals.size()
	if n == 1 or value <= float(vals[0]):
		return { "lo": 0, "hi": 0, "t": 0.0 }
	if value >= float(vals[n - 1]):
		return { "lo": n - 1, "hi": n - 1, "t": 0.0 }
	for i in range(n - 1):
		var a: float = float(vals[i])
		var b: float = float(vals[i + 1])
		if value >= a and value <= b:
			var t: float = (value - a) / (b - a) if b - a > 1e-12 else 0.0
			return { "lo": i, "hi": i + 1, "t": t }
	return { "lo": n - 1, "hi": n - 1, "t": 0.0 }


## Port-only: GRID DERIVATION (STILL_UNVERIFIED cell indexing) —
## continuous bilinear over authored sample positions. A corner with
## several exact-coordinate samples splits its weight equally; a
## missing corner (non-rectangular grid) loses its weight.
## Steam: grid rows tools/parse_class_assets.py:511-518 (grid_samples
##   authored but their cell-index formula is not in the dump) and
##   sample positions :460-475
static func _bilinear_per_row(samples: Array, cx: float, cy: float) -> Array:
	var xs: Array = []
	var ys: Array = []
	for s in samples:
		var sd := s as Dictionary
		_append_unique_sorted(xs, float(sd.get("x", 0.0)))
		_append_unique_sorted(ys, float(sd.get("y", 0.0)))
	var bx: Dictionary = _bracket_positions(xs, cx)
	var by: Dictionary = _bracket_positions(ys, cy)
	var x_pairs: Array = [[int(bx["lo"]), 1.0 - float(bx["t"])]]
	if int(bx["hi"]) != int(bx["lo"]):
		x_pairs.append([int(bx["hi"]), float(bx["t"])])
	var y_pairs: Array = [[int(by["lo"]), 1.0 - float(by["t"])]]
	if int(by["hi"]) != int(by["lo"]):
		y_pairs.append([int(by["hi"]), float(by["t"])])
	var out: Array = []
	for xp in x_pairs:
		for yp in y_pairs:
			var w: float = float((xp as Array)[1]) * float((yp as Array)[1])
			if w <= 0.0:
				continue
			var wx: float = float(xs[int((xp as Array)[0])])
			var wy: float = float(ys[int((yp as Array)[0])])
			var hits: Array = []
			for i in range(samples.size()):
				var sd := samples[i] as Dictionary
				if absf(float(sd.get("x", 0.0)) - wx) <= 1e-6 and \
						absf(float(sd.get("y", 0.0)) - wy) <= 1e-6:
					hits.append(i)
			for h in hits:
				out.append({ "index": int(h), "weight": w / float(hits.size()) })
	return out


## Port-only: insert into a sorted unique float list (insertion, small n)
static func _append_unique_sorted(vals: Array, v: float) -> void:
	for existing in vals:
		if absf(float(existing) - v) <= 1e-6:
			return
	var pos: int = vals.size()
	for i in range(vals.size()):
		if v < float(vals[i]):
			pos = i
			break
	vals.insert(pos, v)


## Steam: authored triangles {sample_indices[3], vertices{x,y}} in
## normalized UV (tools/parse_class_assets.py:476-494)
static func _normalized_triangles(row: Dictionary, samples: Array) -> Array:
	var out: Array = []
	var tris = row.get("triangles", [])
	if not (tris is Array):
		return out
	for t in tris as Array:
		if not (t is Dictionary):
			continue
		var td := t as Dictionary
		var idxs = td.get("sample_indices", [])
		var verts = td.get("vertices", [])
		if not (idxs is Array) or not (verts is Array):
			continue
		if (idxs as Array).size() < 3 or (verts as Array).size() < 3:
			continue
		var indices: Array = []
		var ok: bool = true
		for k in range(3):
			var iv = (idxs as Array)[k]
			if not _is_num(iv) or int(iv) < 0 or int(iv) >= samples.size():
				ok = false
				break
			indices.append(int(iv))
		if not ok:
			continue
		var points: Array = []
		for k in range(3):
			var vv = (verts as Array)[k]
			if not (vv is Dictionary):
				ok = false
				break
			points.append(Vector2(
				_num_or((vv as Dictionary).get("x", null), 0.0),
				_num_or((vv as Dictionary).get("y", null), 0.0)
			))
		if ok:
			out.append({ "indices": indices, "vertices": points })
	return out


## Port-only: barycentric weights of p in triangle (a, b, c), [] when
## degenerate
static func _barycentric(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> Array:
	var v0: Vector2 = b - a
	var v1: Vector2 = c - a
	var v2: Vector2 = p - a
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) <= 1e-12:
		return []
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var v: float = (v0.x * v2.y - v2.x * v0.y) / den
	return [1.0 - u - v, u, v]


## Port-only: per-sample-row weights from a triangle's indices +
## barycentric weights (tiny negatives clamped, sum renormalized)
static func _triangle_weights(indices: Array, bary: Array) -> Array:
	var ws: Array = [maxf(0.0, float(bary[0])), maxf(0.0, float(bary[1])),
		maxf(0.0, float(bary[2]))]
	var sum: float = float(ws[0]) + float(ws[1]) + float(ws[2])
	if sum <= 1e-12:
		return []
	var out: Array = []
	for k in range(3):
		var w: float = float(ws[k]) / sum
		if w > 0.0:
			out.append({ "index": int(indices[k]), "weight": w })
	return out


## Steam: triangle-barycentric law over authored UV triangles
##   (tools/parse_class_assets.py:476-494); outside-hull closest-edge
##   clamp is a Port-only derivation (STILL_UNVERIFIED formula)
static func _triangle_per_row(
	row: Dictionary, samples: Array, cx: float, cy: float
) -> Array:
	var tris: Array = _normalized_triangles(row, samples)
	if tris.is_empty():
		return []
	var uv := Vector2(
		_to_uv(cx, _uv_bounds(row, samples, 0)),
		_to_uv(cy, _uv_bounds(row, samples, 1))
	)
	for tri in tris:
		var verts: Array = (tri as Dictionary)["vertices"]
		var bary: Array = _barycentric(uv, verts[0], verts[1], verts[2])
		if bary.size() == 3 and float(bary[0]) >= -1e-9 and \
				float(bary[1]) >= -1e-9 and float(bary[2]) >= -1e-9:
			return _triangle_weights((tri as Dictionary)["indices"], bary)
	var best_dist2: float = INF
	var best_tri: Dictionary = {}
	var best_point: Vector2 = Vector2.ZERO
	for tri in tris:
		var verts: Array = (tri as Dictionary)["vertices"]
		for e in range(3):
			var p0: Vector2 = verts[e]
			var p1: Vector2 = verts[(e + 1) % 3]
			var edge: Vector2 = p1 - p0
			var len2: float = edge.length_squared()
			var t: float = 0.0 if len2 <= 1e-12 else \
				clampf((uv - p0).dot(edge) / len2, 0.0, 1.0)
			var pt: Vector2 = p0 + edge * t
			var d2: float = uv.distance_squared_to(pt)
			if d2 < best_dist2:
				best_dist2 = d2
				best_tri = tri as Dictionary
				best_point = pt
	if best_tri.is_empty():
		return []
	var bverts: Array = best_tri["vertices"]
	var bbary: Array = _barycentric(best_point, bverts[0], bverts[1], bverts[2])
	if bbary.size() != 3:
		return []
	return _triangle_weights(best_tri["indices"], bbary)
