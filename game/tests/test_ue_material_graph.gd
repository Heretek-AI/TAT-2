extends SceneTree
## UE material-graph evaluator checks (cycle4 UE-MATERIALS).
##
## Proves the fairy splice class from live materials.json WITHOUT touching
## thief_character.gd (FX/A5 lane owns those overrides): the evaluator over
## MI_PocketFairy_Bubble_InHand must yield the authored constants, and over
## MI_PickpocketFairy_Jar the authored Multiply + roughness range. Also pins:
## unknown graph class is counted (never silent), Overlay blend math,
## DiffuseOverlayA/BaseColorAdd param composition, and that the loader's
## get_material_for_ue now routes graph materials through the evaluator
## (ue_albedo_composite meta) while parameter-only materials are untouched.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_ue_material_graph.gd

const Evaluator := preload("res://src/core/material_graph_evaluator.gd")
const LOADER_PATH := "res://src/core/level_loader.gd"
const MAT_DB := "res://data/generated/materials.json"
const BUBBLE := "/Game/Art/Effects/MagicSlime/MI_PocketFairy_Bubble_InHand"
const JAR := "/Game/Art/Gameplay/Gear/PickpocketFairy/MI_PickpocketFairy_Jar"
const GEM := "/Game/ThirdParty/GemShader/Materials/MI_VistaraDiamond"
const BULB := "/Game/Art/Gameplay/Turrets/BoltTurret/MI_TurretBulb"
const XRAY_GUARD := "/Game/Graphics/MI_XrayGuard"
const NPC_SHADER := "res://src/core/tat_npr.gdshader"
const HDR_SHADER := "res://src/core/tat_hdr_emissive.gdshader"
const XRAY_SHADER := "res://src/core/tat_xray.gdshader"

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name)


func _close(a: float, b: float, tol: float = 0.0006) -> bool:
	return absf(a - b) <= tol


func _v4_close(v: Variant, x: float, y: float, z: float) -> bool:
	if not (v is Vector4):
		return false
	var q: Vector4 = v as Vector4
	return _close(q.x, x) and _close(q.y, y) and _close(q.z, z)


func _read_db() -> Dictionary:
	var f := FileAccess.open(MAT_DB, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


func _run() -> void:
	await process_frame
	var db: Dictionary = _read_db()
	_check(not db.is_empty(), "materials.json loads (%d entries)" % db.size())
	if db.is_empty():
		quit(1)
		return
	Evaluator.reset_counters()
	_fairy_bubble(db[BUBBLE] as Dictionary)
	_fairy_jar(db[JAR] as Dictionary)
	_fresnel_terms(db)
	_unknown_class()
	_composition()
	_shader_uniforms(db)
	_loader_routing()
	print("UE_MAT_GRAPH passed=%d failed=%d unknown=%d" % [
		_passed, _failed, Evaluator.unknown_class_count])
	quit(1 if _failed > 0 else 0)


func _fairy_bubble(rec: Dictionary) -> void:
	var r: Dictionary = Evaluator.evaluate(rec)
	_check(bool(r["is_graph"]), "bubble: classified as graph material")
	_check(_v4_close(r["albedo_linear"], 0.4793, 0.1413, 1.0),
		"bubble: BaseColor authored (0.4793,0.1413,1.0) got %s" % str(r["albedo_linear"]))
	_check(_v4_close(r["emissive_linear"], 0.0062, 0.0026, 0.0208),
		"bubble: EmissiveColor authored (0.0062,0.0026,0.0208) got %s" % str(r["emissive_linear"]))
	_check(r["opacity"] != null and _close(float(r["opacity"]), 0.4),
		"bubble: Opacity 0.4 got %s" % str(r["opacity"]))
	_check(r["roughness"] != null and _close(float(r["roughness"]), 0.15),
		"bubble: Roughness 0.15 got %s" % str(r["roughness"]))
	var ac: Color = r["albedo_color"] as Color
	_check(_close(ac.g, Color(0.4793, 0.1413, 1.0).linear_to_srgb().g),
		"bubble: albedo_color is sRGB-encoded authored linear (g=%s)" % str(ac.g))
	var direct: StandardMaterial3D = StandardMaterial3D.new()
	Evaluator.apply_to_standard(direct, rec)
	_check(direct.has_meta("ue_albedo_composite")
		and _v4_close(direct.get_meta("ue_albedo_composite"), 0.4793, 0.1413, 1.0),
		"bubble: apply_to_standard records authored composite meta")


func _fairy_jar(rec: Dictionary) -> void:
	var r: Dictionary = Evaluator.evaluate(rec)
	_check(bool(r["is_graph"]), "jar: classified as graph material (Multiply)")
	_check(_v4_close(r["albedo_linear"], 0.0469, 0.0314, 0.0239),
		"jar: Multiply (0.0469,0.0314,0.0239) over white got %s" % str(r["albedo_linear"]))
	var rr: Variant = r["roughness_range"]
	_check(rr is Vector2 and _close((rr as Vector2).x, 0.4) and _close((rr as Vector2).y, 1.0),
		"jar: Roughness Low/High (0.4,1.0) got %s" % str(rr))
	_check(r["desaturation"] != null and _close(float(r["desaturation"]), 0.2),
		"jar: Desaturation param 0.2 got %s" % str(r["desaturation"]))


## Leaf 8-4 (Fresnel/highlight): `fresnelcolor` is advertised in
## GRAPH_VECTOR_OPS (line 32) but _apply_vector_ops never extracted it, so
## all 20 FresnelColor records (GemShader, GlassBulb, SecurityEye, goo)
## silently lost their rim colour while is_graph claimed coverage. The
## evaluator must surface it in `fresnel_highlight` (the same slot
## Fresnel Highlight uses) plus the authored exponent where present.
## Ground truth: materials.json vectors/params above; dumps
## MI_VistaraDiamond (FresnelColor (1.0,0.2159,0.3712), FresnelExponentIn
## 4.5), MI_TurretBulb via M_GlassBulb (FresnelColor (0.3593,0.9713,1.0)),
## MI_XrayGuard (Fresnel Highlight (5,0,0) — already extracted, pinned
## as the regression control). Graph topology itself stays
## STILL_UNVERIFIED (no MaterialExpression dumps); only the parameter
## hand-off is pinned here.
func _fresnel_terms(db: Dictionary) -> void:
	var gem: Dictionary = db[GEM] as Dictionary
	var gr: Dictionary = Evaluator.evaluate(gem)
	_check(_v4_close(gr["fresnel_highlight"], 1.0, 0.2159, 0.3712),
		"gem: FresnelColor authored (1.0,0.2159,0.3712) got %s" % str(gr["fresnel_highlight"]))
	var gunifs: Dictionary = gr["uniforms"] as Dictionary
	var gu: Variant = gunifs.get("fresnel_exponent", null)
	_check(gu != null and _close(float(gu), 4.5),
		"gem: FresnelExponentIn 4.5 got %s" % str(gu))
	var bulb: Dictionary = db[BULB] as Dictionary
	var br: Dictionary = Evaluator.evaluate(bulb)
	_check(_v4_close(br["fresnel_highlight"], 0.3593, 0.9713, 1.0),
		"bulb: FresnelColor authored (0.3593,0.9713,1.0) got %s" % str(br["fresnel_highlight"]))
	var xray: Dictionary = db[XRAY_GUARD] as Dictionary
	var xr: Dictionary = Evaluator.evaluate(xray)
	_check(_v4_close(xr["fresnel_highlight"], 5.0, 0.0, 0.0),
		"xray-guard control: Fresnel Highlight (5,0,0) still extracted got %s" % str(xr["fresnel_highlight"]))


func _unknown_class() -> void:
	var before: int = Evaluator.unknown_class_count
	var rec: Dictionary = {
		"path": "/Game/Test/MI_UnknownGraph",
		"tint": [1.0, 1.0, 1.0, 1.0],
		"vectors": {"BaseColor": [0.5, 0.5, 0.5, 1.0]},
		"params": {},
		"switches": {},
		"texs": {},
		"graph_functions": ["/Engine/Functions/Engine_MaterialFunctions99/Nonsense/MF_NotReal.0"],
	}
	var r: Dictionary = Evaluator.evaluate(rec)
	_check(not (r["unknown"] as Array).is_empty(),
		"unknown: unimplemented function class reported, not silent")
	_check(Evaluator.unknown_class_count == before + 1,
		"unknown: counted exactly once (count=%d)" % Evaluator.unknown_class_count)
	_check(_v4_close(r["albedo_linear"], 0.5, 0.5, 0.5),
		"unknown: falls back to parameter binding (BaseColor kept)")
	# Leaf 8-1 (RemapValueRange spelling): authored FunctionInfos use
	# `RemapValueRange` (×4001 in the census), whose lowered short is
	# `remapvaluerange` — the evaluator's match table carried the typo
	# `remapvaluerrange`, so every authored remap counted as an unknown
	# class and polluted unknown_class_count instead of the pass branch.
	# The count must not move for the authored spelling; a synthetic
	# unimplemented class still must.
	var before2: int = Evaluator.unknown_class_count
	var remap_rec: Dictionary = {
		"path": "/Game/Test/MI_RemapAuthored",
		"tint": [1.0, 1.0, 1.0, 1.0],
		"vectors": {"BaseColor": [0.5, 0.5, 0.5, 1.0]},
		"params": {},
		"switches": {},
		"texs": {},
		"graph_functions": ["/Engine/Functions/Engine_MaterialFunctions03/Math/RemapValueRange.0"],
	}
	var remap_r: Dictionary = Evaluator.evaluate(remap_rec)
	_check((remap_r["unknown"] as Array).is_empty(),
		"unknown: authored RemapValueRange spelling is a known class, not counted")
	_check(Evaluator.unknown_class_count == before2,
		"unknown: RemapValueRange leaves unknown_class_count unchanged (count=%d)" % Evaluator.unknown_class_count)


func _composition() -> void:
	var rec: Dictionary = {
		"path": "/Game/Test/MI_Compose",
		"tint": [0.5, 0.25, 1.0, 1.0],
		"vectors": {
			"Multiply": [0.5, 1.0, 0.25, 1.0],
			"DiffuseOverlayA": [0.5, 0.5, 0.5, 1.0],
			"BaseColorAdd": [0.0, 0.05, 0.0, 0.0],
			"EmissiveTintA": [0.1, 0.0, 0.0, 1.0],
			"EmissiveTintB": [0.0, 0.8, 0.1, 1.0],
		},
		"params": {"Desaturation": 0.0},
		"switches": {},
		"texs": {},
	}
	var r: Dictionary = Evaluator.evaluate(rec)
	# (0.5,0.25,1) * Multiply(0.5,1,0.25) = (0.25,0.25,0.25); overlay(0.5) is identity;
	# + BaseColorAdd = (0.25,0.30,0.25).
	_check(_v4_close(r["albedo_linear"], 0.25, 0.30, 0.25),
		"compose: Multiply*DiffuseOverlayA+BaseColorAdd got %s" % str(r["albedo_linear"]))
	_check(_v4_close(r["emissive_linear"], 0.0, 0.8, 0.1),
		"compose: two-tone emissive picks brighter end B got %s" % str(r["emissive_linear"]))
	_check(_close(Evaluator.overlay_blend(0.25, 0.5), 0.25),
		"compose: overlay_blend(0.25,0.5)=0.25")
	_check(_close(Evaluator.overlay_blend(0.75, 0.5), 0.75),
		"compose: overlay_blend(0.75,0.5)=0.75")
	var plain: Dictionary = Evaluator.evaluate({
		"path": "/Game/Test/MI_Plain", "tint": [1.0, 1.0, 1.0, 1.0],
		"vectors": {}, "params": {}, "switches": {}, "texs": {}})
	_check(not bool(plain["is_graph"]), "compose: parameter-only material is not graph")


func _shader_uniforms(db: Dictionary) -> void:
	var files_ok: bool = FileAccess.file_exists(NPC_SHADER) \
		and FileAccess.file_exists(HDR_SHADER) and FileAccess.file_exists(XRAY_SHADER)
	_check(files_ok, "shaders: tat_npr/tat_hdr_emissive/tat_xray present")
	# ONE material each side, grepped live:
	# NPR side = MPC_Painterly scalars -> tat_npr uniforms snn_hsv/snn_depth/
	# snn_hue/snn_effect (authored 0.65/1.25/0.55/0.0, ose_renderer defaults).
	# HDR side = MI_Neon Color (50,4.109,0.521) -> hdr_color/hdr_scale.
	var neon: Dictionary = db.get(
		"/Game/Art/Environment/City/Architecture/BeautifulCorner/MI_Neon", {}) as Dictionary
	var nr: Dictionary = Evaluator.evaluate(neon)
	_check(_v4_close(nr["albedo_linear"], 50.0, 4.109, 0.521),
		"uniforms: MI_Neon HDR Color preserved >1 got %s" % str(nr["albedo_linear"]))
	_check((nr["albedo_color"] as Color).r > 1.0 or (nr["albedo_color"] as Color).g > 1.0,
		"uniforms: HDR albedo_color passes through unencoded (shader carries ratio)")


func _loader_routing() -> void:
	var ll: Node = (load(LOADER_PATH) as GDScript).new()
	get_root().add_child(ll)
	ll.call("_load_material_dbs")
	var jar_mat: Material = ll.call("get_material_for_ue", JAR) as Material
	_check(jar_mat != null and jar_mat.has_meta("ue_albedo_composite")
		and _v4_close(jar_mat.get_meta("ue_albedo_composite"), 0.0469, 0.0314, 0.0239),
		"loader: jar routes through evaluator (composite meta authored)")
	var bubble_mat: Material = ll.call("get_material_for_ue", BUBBLE) as Material
	_check(bubble_mat != null and bubble_mat.has_meta("ue_albedo_composite")
		and _v4_close(bubble_mat.get_meta("ue_albedo_composite"), 0.4793, 0.1413, 1.0),
		"loader: bubble routes through evaluator (composite meta authored)")
