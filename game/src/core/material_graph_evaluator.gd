class_name MaterialGraphEvaluator
extends RefCounted
## UE material-graph interpreter for the cooked-data subset that actually
## exists in this repo (RC-H: the former
## former census-doc citation was a
## dangling path; the census claim is re-derived from the dumps below).
##
## Cooked dumps carry NO MaterialExpression* node topology (0 tokens in
## 12,545 files): a Material reduces to CachedExpressionData parallel arrays
## (plain parameter names + values) and instances to parameter overrides.
## The UE "graph" therefore survives only as authored PARAMETER COMPOSITION
## against the parent master: vector ops named Multiply / Overlay /
## DiffuseMultiplyA / DiffuseOverlayA / BaseColorAdd / EmissiveTintA+B /
## Fresnel Highlight, scalar ranges (Roughness Low/High), and switches.
## This evaluator evaluates exactly those proven compositions into a
## deterministic dict the loader applies to StandardMaterial3D fields or
## shader uniforms. It never invents a surface: an unknown graph class is
## counted (unknown_class_count), warned once per material+class, and the
## result falls back to plain parameter binding.
##
## Colour conventions (mirror level_loader.gd): authored vectors are LINEAR.
## `albedo_linear` is the raw authored composite; `albedo_color` is the
## sRGB-encoded form for Godot's source_color albedo_color, produced by the
## same rule as _srgb_encode_albedo_tint (HDR >1 passes through untouched).
## The loader applies `albedo_color` only when the record carries a tint
## (the shipped tint rule); texture-only records keep albedo_color white and
## receive the composite as `albedo_composite` metadata instead.

const GRAPH_VECTOR_OPS: Array[String] = [
	"multiply", "overlay", "diffusemultiplya", "diffusemultiplyb",
	"diffuseoverlaya", "diffuseoverlayb", "maskediffusemultiply",
	"maskediffuseoverlay", "basecoloradd", "basecolor", "basecolorconst",
	"secondarycoloradd", "tertiarycoloradd", "emissivetinta", "emissivetintb",
	"fresnelhighlight", "fresnelcolor",
]
const SCALAR_RANGE_PAIRS: Array = [
	["roughnesslow", "roughnesshigh"],
	["metallicmin", "metallicmax"],
	["gradientmin", "gradientmax"],
]
const RANGE_OPS: Array[String] = ["remapvaluerange", "adjustroughness", "adjustmetallic"]

static var unknown_class_count: int = 0
static var _warned: Dictionary = {}


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func reset_counters() -> void:
	unknown_class_count = 0
	_warned.clear()


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func graph_classes_of(info: Dictionary) -> Array[String]:
	var classes: Array[String] = []
	for key: String in _norm_map(info.get("vectors", {})):
		if GRAPH_VECTOR_OPS.has(key):
			classes.append("vector:" + key)
	var params: Dictionary = _norm_map(info.get("params", {}))
	for pair: Array in SCALAR_RANGE_PAIRS:
		if params.has(str(pair[0])) or params.has(str(pair[1])):
			classes.append("range:" + str(pair[0]))
	var spec: Variant = info.get("graph_functions", null)
	if spec is Array:
		for fn: String in (spec as Array):
			classes.append("function:" + fn)
	return classes


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func is_graph_material(info: Dictionary) -> bool:
	return not graph_classes_of(info).is_empty()


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func evaluate(info: Dictionary) -> Dictionary:
	var vectors: Dictionary = _norm_map(info.get("vectors", {}))
	var params: Dictionary = _norm_map(info.get("params", {}))
	var out: Dictionary = {
		"is_graph": false,
		"classes": graph_classes_of(info),
		"unknown": [],
		"albedo_linear": Vector4(1.0, 1.0, 1.0, 1.0),
		"albedo_color": Color(1.0, 1.0, 1.0, 1.0),
		"emissive_linear": Vector4.ZERO,
		"emissive_strength": 1.0,
		"roughness": null,
		"roughness_range": null,
		"metallic_range": null,
		"opacity": null,
		"fresnel_highlight": null,
		"desaturation": null,
		"uniforms": {},
	}
	var tint_v: Variant = info.get("tint", null)
	if tint_v is Array and (tint_v as Array).size() >= 3:
		var t: Array = tint_v as Array
		# The record tint IS the evaluated BaseColor parameter (producer
		# pick) rounded to 3 decimals; keep full precision when the
		# BaseColor vector exists (fairy bubble: 0.4793 vs tint 0.479).
		var bc: Variant = _vec4(vectors, ["basecolor", "basecolorconst", "color"])
		if bc is Vector4:
			out["albedo_linear"] = bc
		else:
			out["albedo_linear"] = Vector4(float(t[0]), float(t[1]), float(t[2]), 1.0)
	elif vectors.has("basecolor") or vectors.has("basecolorconst"):
		out["albedo_linear"] = _vec4(vectors, ["basecolor", "basecolorconst"]) as Vector4
	var unknown: Array = []
	_apply_vector_ops(out, vectors, unknown)
	_apply_scalar_ops(out, params, vectors, unknown)
	_apply_function_ops(out, info, unknown)
	out["unknown"] = unknown
	out["is_graph"] = not (out["classes"] as Array).is_empty()
	_note_unknown(info, out["classes"] as Array, unknown)
	var alb: Vector4 = out["albedo_linear"] as Vector4
	out["albedo_color"] = _encode_albedo(Color(alb.x, alb.y, alb.z, alb.w))
	return out


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func apply_to_standard(mat: StandardMaterial3D, info: Dictionary) -> Dictionary:
	var r: Dictionary = evaluate(info)
	mat.set_meta("ue_graph_classes", r["classes"])
	mat.set_meta("ue_graph_unknown", r["unknown"])
	mat.set_meta("ue_albedo_composite", r["albedo_linear"])
	if r["roughness_range"] != null:
		mat.set_meta("ue_roughness_range", r["roughness_range"])
	if r["metallic_range"] != null:
		mat.set_meta("ue_metallic_range", r["metallic_range"])
	if r["fresnel_highlight"] != null:
		mat.set_meta("ue_fresnel_highlight", r["fresnel_highlight"])
	if r["desaturation"] != null and mat.albedo_texture == null:
		var dc: Color = _desaturate(mat.albedo_color, float(r["desaturation"]))
		mat.albedo_color = dc
	return r


## Steam: cooked CachedExpressionData vector ops (see header); Multiply/DiffuseMultiply
static func _apply_vector_ops(out: Dictionary, vectors: Dictionary, unknown: Array) -> void:
	var alb: Vector4 = out["albedo_linear"] as Vector4
	for op: String in ["multiply", "diffusemultiplya", "diffusemultiplyb", "maskediffusemultiply"]:
		var f: Variant = _vec4(vectors, [op])
		if f is Vector4:
			var fv: Vector4 = f as Vector4
			alb = Vector4(alb.x * fv.x, alb.y * fv.y, alb.z * fv.z, alb.w)
	for op2: String in ["overlay", "diffuseoverlaya", "diffuseoverlayb", "maskediffuseoverlay"]:
		var ov: Variant = _vec4(vectors, [op2])
		if ov is Vector4:
			alb = _overlay(alb, ov as Vector4)
	for add_op: String in ["basecoloradd", "secondarycoloradd", "tertiarycoloradd"]:
		var ad: Variant = _vec4(vectors, [add_op])
		if ad is Vector4:
			var av: Vector4 = ad as Vector4
			alb = Vector4(alb.x + av.x, alb.y + av.y, alb.z + av.z, alb.w)
	out["albedo_linear"] = alb
	# Fresnel rim colour: `Fresnel Highlight` (Xray family) and
	# `FresnelColor` (Gem/GlassBulb/SecurityEye/goo families) are the same
	# authored rim slot under two producer names; both feed
	# `fresnel_highlight` so downstream meta/uniform consumers see one
	# field. Highlight wins when both are authored (no record carries
	# both today). The exponent scalars are extracted in
	# _apply_scalar_ops (params live there).
	var fh: Variant = _vec4(vectors, ["fresnelhighlight", "fresnelcolor"])
	if fh is Vector4:
		out["fresnel_highlight"] = fh
	var em: Variant = _vec4(vectors, ["emissivecolor", "emissivecolorconst", "emissive"])
	if em is Vector4:
		out["emissive_linear"] = em
	if vectors.has("emissivetinta") or vectors.has("emissivetintb"):
		var a: Variant = _vec4(vectors, ["emissivetinta"])
		var b: Variant = _vec4(vectors, ["emissivetintb"])
		out["uniforms"]["emissive_tint_a"] = a if a is Vector4 else Vector4.ZERO
		out["uniforms"]["emissive_tint_b"] = b if b is Vector4 else Vector4.ZERO
		out["emissive_linear"] = _brighter(a, b)
	var sp: Variant = _vec4(vectors, ["specular"])
	if sp is Vector4:
		var sv: Vector4 = sp as Vector4
		out["uniforms"]["specular"] = Vector3(sv.x, sv.y, sv.z)


## Steam: cooked CachedExpressionData scalar params (see header); Roughness/specular
static func _apply_scalar_ops(
	out: Dictionary,
	params: Dictionary,
	vectors: Dictionary,
	unknown: Array,
) -> void:
	if params.has("roughnesslow") or params.has("roughnesshigh"):
		out["roughness_range"] = Vector2(
			float(params.get("roughnesslow", 0.0)), float(params.get("roughnesshigh", 1.0)))
	if params.has("metallicmin") or params.has("metallicmax"):
		out["metallic_range"] = Vector2(
			float(params.get("metallicmin", 0.0)), float(params.get("metallicmax", 1.0)))
	if params.has("roughness"):
		out["roughness"] = float(params["roughness"])
	elif params.has("flatroughness") and out["roughness_range"] == null:
		out["roughness"] = float(params["flatroughness"])
	if params.has("opacity"):
		out["opacity"] = float(params["opacity"])
	var estr: Variant = _lookup(params, [
		"emissivestrength", "emissiveintensity", "emissivemultiplier",
		"emissivemultiply", "emismultiply", "emissivepower"])
	if estr != null:
		out["emissive_strength"] = float(estr)
	# Fresnel rim power (Gem FresnelExponentIn=4.5, LightBeam 1.0, Xray
	# Fresnel Power=5.0): declared uniform only — no graph topology in
	# the dumps proves how the master folds it, so the rim power stays
	# STILL_UNVERIFIED beyond this hand-off.
	var fexp: Variant = _lookup(params, [
		"fresnelexponentin", "fresnelexponent", "fresnelexp", "fresnelpower"])
	if fexp != null:
		out["uniforms"]["fresnel_exponent"] = float(fexp)
	var des: Variant = _lookup(params, ["desaturation"])
	if des == null and vectors.has("desaturation"):
		var dv: Variant = _vec4(vectors, ["desaturation"])
		des = (dv as Vector4).w if dv is Vector4 else null
	if des != null:
		out["desaturation"] = clampf(float(des), 0.0, 1.0)


## Steam: cooked CachedExpressionData graph functions (see header); Fresnel etc.
static func _apply_function_ops(out: Dictionary, info: Dictionary, unknown: Array) -> void:
	var spec: Variant = info.get("graph_functions", null)
	if not (spec is Array):
		return
	for fn_v: Variant in (spec as Array):
		var fn: String = str(fn_v).to_lower()
		var parts: PackedStringArray = fn.split("/")
		var short: String = parts[parts.size() - 1].split(".")[0]
		match short:
			"remapvaluerange", "mf_adjustroughness", "mf_adjustmetallic":
				pass  # scalar-range semantics already applied above
			"mf_adjustemissive":
				pass
			"blend_overlay", "mf_blendoverlay":
				var u: Dictionary = out["uniforms"] as Dictionary
				u["overlay_blend"] = true
			"lineargradient", "cheapcontrast", "hueshift", "flattennormal":
				# Screen/UV-space image ops: declared uniforms only; the CPU
				# leg cannot evaluate per-texel texture functions.
				(out["uniforms"] as Dictionary)[fn + ":needs_gpu"] = true
			_:
				unknown.append("function:" + fn)


## Port-only: _note_unknown() port diagnostic-note glue; no shipped counterpart
static func _note_unknown(info: Dictionary, classes: Array, unknown: Array) -> void:
	var path: String = str(info.get("path", "?"))
	for cls_v: Variant in unknown:
		var cls: String = str(cls_v)
		unknown_class_count += 1
		var key: String = path + "|" + cls
		if not _warned.has(key):
			_warned[key] = true
			push_warning("[material_graph] unknown class %s in %s: counted fallback to parameter binding" % [cls, path])


## Port-only: port parameter-composition evaluator; cooked dumps carry no MaterialExpression
## topology to mirror
static func overlay_blend(base: float, over: float) -> float:
	if base <= 0.5:
		return 2.0 * base * over
	return 1.0 - 2.0 * (1.0 - base) * (1.0 - over)


static func _overlay(base: Vector4, over: Vector4) -> Vector4:
	return Vector4(
		overlay_blend(base.x, over.x), overlay_blend(base.y, over.y),
		overlay_blend(base.z, over.z), base.w)


## Port-only: _desaturate() port colour-math helper for material composition; no shipped counterpart
static func _desaturate(c: Color, amt: float) -> Color:
	var lum: float = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
	return Color(lerpf(c.r, lum, amt), lerpf(c.g, lum, amt), lerpf(c.b, lum, amt), c.a)


## Port-only: _brighter() port colour-math helper for material composition; no shipped counterpart
static func _brighter(a: Variant, b: Variant) -> Variant:
	var a_ok: bool = a is Vector4
	var b_ok: bool = b is Vector4
	if a_ok and not b_ok:
		return a
	if b_ok and not a_ok:
		return b
	if not a_ok and not b_ok:
		return Vector4.ZERO
	var av: Vector4 = a as Vector4
	var bv: Vector4 = b as Vector4
	var al: float = av.x * 0.2126 + av.y * 0.7152 + av.z * 0.0722
	var bl: float = bv.x * 0.2126 + bv.y * 0.7152 + bv.z * 0.0722
	return av if al >= bl else bv


## Port-only: _encode_albedo() port colour-math helper for material composition; no sh
static func _encode_albedo(c: Color) -> Color:
	if maxf(c.r, maxf(c.g, c.b)) > 1.0:
		return c
	var s: Color = c.linear_to_srgb()
	s.a = c.a
	return s


## Port-only: _norm_key() port key-normalisation glue; no shipped counterpart
static func _norm_key(k: String) -> String:
	return k.to_lower().replace(" ", "").replace("_", "")


## Port-only: _norm_map() port key-normalisation glue; no shipped counterpart
static func _norm_map(d: Variant) -> Dictionary:
	var out_d: Dictionary = {}
	if not (d is Dictionary):
		return out_d
	for k: Variant in (d as Dictionary):
		out_d[_norm_key(str(k))] = (d as Dictionary)[k]
	return out_d


## Port-only: _lookup() port value-conversion helper; no shipped counterpart
static func _lookup(normed: Dictionary, names: Array) -> Variant:
	for n: String in names:
		if normed.has(n):
			return normed[n]
	return null


## Port-only: _vec4() port value-conversion helper; no shipped counterpart
static func _vec4(normed: Dictionary, names: Array) -> Variant:
	var v: Variant = _lookup(normed, names)
	if v is Vector4:
		return v
	if v is Color:
		var c: Color = v as Color
		return Vector4(c.r, c.g, c.b, c.a)
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v as Array
		var alpha: float = float(a[3]) if (a.size() >= 4) else 1.0
		return Vector4(float(a[0]), float(a[1]), float(a[2]), alpha)
	if v is Vector3:
		var v3: Vector3 = v as Vector3
		return Vector4(v3.x, v3.y, v3.z, 1.0)
	return null
