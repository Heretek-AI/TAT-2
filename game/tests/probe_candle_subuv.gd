extends SceneTree
## Sprint Wave-3 W5 (live playthrough 2026-12-09): Den candelabra flames
## rendered as detached procedural radial orbs instead of authored flames.
## Root causes (verified live):
##  * `MI_FlameCandleOrangeB` authors DensityMap=Fire_CandleFlame_01_Density_0
##    (FluidNinja 8x8 SubUV atlas, luminance-coded), but parse_materials.py
##    never classifies DensityMap into a texs slot -> fallback-ranked albedo.
##  * parse_vfx TEX_PREFERENCE never prefers opacity.
##  * Runtime refuses to bind SubUV atlases (subuv_atlas excluded).
## Contract pinned here:
##  * SpriteTokens resolves MI_FlameCandleOrangeB to the authored density
##    texture with a subuv grid (not the fallback atlas);
##  * NiagaraLibrary.info() exposes a bindable sprite_path + subuv grid for
##    NS_Candelabras_Flame (no longer procedural fallback);
##  * level_niagara shader carries a subuv slicing mode (uniforms exist).

const TOKENS := "res://src/core/vfx/sprite_tokens.gd"
const LIBRARY := "res://src/core/vfx/niagara_library.gd"
const SHADER := "res://src/core/level_niagara.gdshader"
const CANDLE_MAT := "/Game/Art/Environment/Lights/Candles/MI_FlameCandleOrangeB"

var checks: int = 0
var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var tokens: GDScript = load(TOKENS) as GDScript
	_check(tokens != null, "sprite_tokens.gd loads")
	if tokens != null:
		var res: Dictionary = tokens.call("resolve_sprite_texture", CANDLE_MAT, "") as Dictionary
		var path: String = str(res.get("path", ""))
		_check(
			path.find("Fire_CandleFlame") >= 0,
			(
				"resolver returns authored density texture (path=%s slot=%s reason=%s subuv=%s)"
				% [
					path,
					str(res.get("slot", "")),
					str(res.get("reason", "")),
					str(res.get("subuv", "")),
				]
			)
		)
		_check(
			str(res.get("subuv", "")) == "8x8",
			"resolver reports 8x8 subuv grid (subuv=%s)" % str(res.get("subuv", ""))
		)
	var library: GDScript = load(LIBRARY) as GDScript
	_check(library != null, "niagara_library.gd loads")
	if library != null:
		library.call("ensure_loaded")
		var info: Dictionary = (
			(
				library
				.call(
					"info",
					"/Game/Art/VFX/NiagaraSystems/NS_Candelabras_Flame",
				)
			)
			as Dictionary
		)
		var sp: String = str(info.get("sprite_path", ""))
		_check(
			sp.find("Fire_CandleFlame") >= 0,
			(
				"NS_Candelabras_Flame binds authored atlas sprite (sprite_path=%s subuv=%s)"
				% [sp, str(info.get("subuv", ""))]
			)
		)
		_check(
			str(info.get("subuv", "")) == "8x8",
			"info carries subuv grid (subuv=%s)" % str(info.get("subuv", ""))
		)
	var shader: Shader = load(SHADER) as Shader
	_check(shader != null, "level_niagara.gdshader loads")
	if shader != null:
		var code: String = shader.code
		_check(
			code.find("subuv_grid") >= 0 and code.find("use_subuv") >= 0,
			"shader has subuv slicing uniforms (use_subuv/subuv_grid)"
		)
	# W5 producer wick-lift: generated candelabra flame records must carry
	# wick_lift_y (holder origin -> wick tip, mesh-measured in producer).
	var gen: Dictionary = (
		JSON.parse_string(
			FileAccess.get_file_as_string(
				"res://data/generated/levels/ThievesDen/ThievesDen_Geo.tatlevel.json"
			)
		)
		as Dictionary
	)
	var lifts: Array = []
	var invalid_lifts: int = 0
	for r_v: Variant in gen.get("niagara", []) as Array:
		var r: Dictionary = r_v as Dictionary
		if (
			str(r.get("asset", "")).find("NS_Candelabras_Flame") >= 0
			and str(r.get("asset", "")).find("_Out") < 0
		):
			# CR457 Minor: validate EVERY record — a missing wick_lift_y
			# must fail here, not ride the -1.0 placeholder past the band
			# checks (the loader would silently default it to zero lift).
			var lv: float = float(r.get("wick_lift_y", -1.0))
			lifts.append(lv)
			if not r.has("wick_lift_y") or lv < 0.0 or lv > 0.55:
				invalid_lifts += 1
	_check(lifts.size() == 10, "candelabra flame records present (%d)" % lifts.size())
	_check(
		invalid_lifts == 0 and lifts.size() > 0,
		"every flame record carries a valid wick_lift_y (invalid=%d/%d)" % [
			invalid_lifts,
			lifts.size(),
		]
	)
	var side_ok: bool = false
	var center_ok: bool = false
	for lv: float in lifts:
		if lv > 0.3 and lv < 0.55:
			side_ok = true
		if lv >= 0.0 and lv < 0.15:
			center_ok = true
	_check(side_ok, "side-candle wick lift emitted (~0.37-0.50m)")
	_check(center_ok, "center-candle wick lift emitted (~0-0.095m, nearest tip at/above origin)")
	print("PROBE_CANDLE_SUBUV_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
