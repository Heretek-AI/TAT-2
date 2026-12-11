extends SceneTree
## Issue #312: street ground renders beige matte — no wet specular, no puddles.
## (UE S13 wet cobbles + lamp pools + splash; V1-04/V3-01.)
##
## Authored (read-only) wet path:
##   * gloomy preset ground_wetness=1.0 (Guildhall map_weather preset).
##   * MI_Landscape per-layer multipliers (CobbleA spec 0.32 / rough 1.2,
##     GroundA spec 0.32 / rough 0.7, Wetness Range 0..1).
##   * FloorExterior / Sidewalk MIs with "Enable Rain Effect ?"=true
##     (MI_SidewalkStones Low 0.0/High 1.0, MI_FloorStoneBlockF Low 0.43/High
##     0.7597), bound to authored meshes via mesh_materials.json.
##   * /Game/Art/Effects/Puddles/M_Decal_Puddle: authored PuddleColor
##     (0.0275,0.0275,0.0157), BLEND_TranslucentGreyTransmittance, no authored
##     albedo (parsed albedo is fallback-ranked crate art that must never bind);
##     shape/relief from the authored T_Decal_Puddle_1_Opacity/Normal pair.
##   * 130 authored M_Decal_Puddle decals (BP_Puddle_C) across 5 level files,
##     20 of them in the Contract 02 load set (PeripheryA 5 + POI_3rdFloor 15).
##
## Port gaps under test:
##   1. Every M_Decal_Puddle decal is rejected by the strict token rule, so zero
##      puddle Decals spawn (R1).
##   2. Rain-enabled street-ground static materials keep dry ORM roughness under
##      ground_wetness=1.0, so lamp pools never form (R2-R4). A rain-disabled
##      curb material is the dry control (R5).
##
## Run:
##   flock /tmp/opencode/tat2-godot.lock -c \
##     'tools/godot --headless --path game --script res://tests/probe_wet_ground.gd'
##
## Prints WET_GROUND_SUMMARY; exits 1 on failure.
##
## Suite 146 (assigned: skybox keeps 144, rain takes 145).

const CONTRACT_ORDER := 2
const PUDDLE_MAT := "/Game/Art/Effects/Puddles/M_Decal_Puddle"
const SIDEWALK_MAT := "/Game/Art/Environment/City/Architecture/BeautifulCorner/Materials/ML/MI_SidewalkStones"
const FLOOR_MAT := "/Game/MaterialLibrary/Environment/Stone/FloorExterior/ML/MI_FloorStoneBlockF"
const CURB_MAT := "/Game/Art/Environment/Materials/MI_ModularStoneBlockA"
const SIDEWALK_MESH := "/Game/Art/Environment/City/Streets/Sidewalks/SM_SidewalkCityStones_A"
const PUDDLE_OPACITY := "res://assets/ue/Raw/Art/Effects/Puddles/T_Decal_Puddle_1_Opacity.png"
const PUDDLE_NORMAL := "res://assets/ue/Raw/Art/Effects/Puddles/T_Decal_Puddle_1_Normal.png"

var _checks: int = 0
var _fails: int = 0
var _helpers: RefCounted


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, id: String, detail: String = "") -> bool:
	_checks += 1
	if ok:
		print("WET_GROUND CHECK PASS ", id, " ", detail)
	else:
		_fails += 1
		printerr("WET_GROUND CHECK FAIL ", id, " ", detail)
	return ok


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _authored_puddle_decals(paths: Array) -> int:
	var n: int = 0
	for p in paths:
		var d: Dictionary = _read_json(str(p))
		for dec_var in d.get("decals", []):
			if (
				dec_var is Dictionary
				and str((dec_var as Dictionary).get("material", "")) == PUDDLE_MAT
			):
				n += 1
	return n


func _run() -> void:
	await process_frame
	# --- Authored data (read-only; documents the trap, passes pre- and post-fix).
	var gloom: Dictionary = _read_json("res://data/generated/weather/gloomy.json")
	var wet: Variant = (gloom.get("rain", {}) as Dictionary).get("ground_wetness", null)
	_check(
		wet is float and absf(float(wet) - 1.0) <= 0.001,
		"WET-PRESET",
		"gloomy ground_wetness=%s authored" % str(wet)
	)

	var mats: Dictionary = _read_json("res://data/generated/materials.json")
	var puddle: Dictionary = mats.get(PUDDLE_MAT, {}) as Dictionary
	var pcol: Variant = (puddle.get("vectors", {}) as Dictionary).get("PuddleColor", null)
	var pblend: String = str((puddle.get("render", {}) as Dictionary).get("blend_mode", ""))
	_check(
		(
			puddle.size() > 0
			and pcol is Array
			and pblend.find("Translucent") >= 0
			and str(puddle.get("albedo_source", "")) == "fallback-ranked"
		),
		"WET-PUDDLE-MAT",
		(
			"PuddleColor=%s blend=%s albedo_source=%s (invented crate albedo must never bind)"
			% [str(pcol), pblend, str(puddle.get("albedo_source", ""))]
		)
	)
	_check(
		FileAccess.file_exists(PUDDLE_OPACITY) and FileAccess.file_exists(PUDDLE_NORMAL),
		"WET-PUDDLE-TEX",
		"authored opacity+normal pair on disk"
	)

	var all_levels: Array = []
	for f in DirAccess.get_files_at("res://data/generated/levels/Guildhall/"):
		all_levels.append("res://data/generated/levels/Guildhall/" + f)
	for f in DirAccess.get_files_at("res://data/generated/levels/Buildings/Guildhall/"):
		all_levels.append("res://data/generated/levels/Buildings/Guildhall/" + f)
	for f in DirAccess.get_files_at("res://data/generated/levels/FTUE/"):
		all_levels.append("res://data/generated/levels/FTUE/" + f)
	for f in DirAccess.get_files_at("res://data/generated/levels/OldManor/"):
		all_levels.append("res://data/generated/levels/OldManor/" + f)
	var placed_total: int = _authored_puddle_decals(all_levels)
	var placed_loadset: int = _authored_puddle_decals(
		[
			"res://data/generated/levels/Guildhall/Guildhall_PeripheryA.tatlevel.json",
			"res://data/generated/levels/Buildings/Guildhall/Building_Guildhall_POI_3rdFloor.tatlevel.json",
		]
	)
	_check(
		placed_total == 130 and placed_loadset == 20,
		"WET-PUDDLE-PLACED",
		(
			"authored M_Decal_Puddle decals total=%d (130) contract02-loadset=%d (5+15=20)"
			% [placed_total, placed_loadset]
		)
	)

	var sw: Dictionary = mats.get(SIDEWALK_MAT, {}) as Dictionary
	var fl: Dictionary = mats.get(FLOOR_MAT, {}) as Dictionary
	var sw_rain: Variant = (sw.get("switches", {}) as Dictionary).get("Enable Rain Effect ?", null)
	var fl_rain: Variant = (fl.get("switches", {}) as Dictionary).get("Enable Rain Effect ?", null)
	_check(
		(
			sw_rain == true
			and fl_rain == true
			and float((sw.get("params", {}) as Dictionary).get("Roughness Low", -1)) == 0.0
			and float((sw.get("params", {}) as Dictionary).get("Roughness High", -1)) == 1.0
			and float((fl.get("params", {}) as Dictionary).get("Roughness Low", -1)) == 0.43
			and float((fl.get("params", {}) as Dictionary).get("Roughness High", -1)) == 0.7597
		),
		"WET-RAIN-SWITCH",
		"SidewalkStones+FloorStoneBlockF Enable Rain Effect=true (Low/High 0.0/1.0 + 0.43/0.7597)"
	)

	var bindings: Dictionary = _read_json("res://data/generated/mesh_materials.json")
	var bound: Array = bindings.get(SIDEWALK_MESH, []) as Array
	_check(
		bound.has(SIDEWALK_MAT),
		"WET-STREET-BINDING",
		"SM_SidewalkCityStones_A -> MI_SidewalkStones authored"
	)

	# --- Runtime: real Contract 02 Guildhall mission (same boot as P1 probes).
	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	if helpers_scr == null:
		printerr("WET_GROUND FAIL cannot load e2e_helpers.gd")
		print("WET_GROUND_SUMMARY: fails=1 checks=%d" % _checks)
		quit(1)
		return
	_helpers = helpers_scr.new(self)
	var missing: Array = _helpers.call("boot_problems") as Array
	if not missing.is_empty():
		for m: Variant in missing:
			printerr("WET_GROUND BOOT missing ", str(m))
		print("WET_GROUND_SUMMARY: fails=1 checks=%d" % _checks)
		quit(1)
		return
	_helpers.call("snapshot_state")
	var res: Dictionary = await _helpers.call("instantiate_mission", CONTRACT_ORDER, 900, 1)
	var mission: Node = res.get("mission") as Node
	var timed_out: bool = bool(res.get("timed_out", true))
	if not _check(
		mission != null and not timed_out,
		"WET-BOOT",
		"real Contract 02 Guildhall mission timed_out=%s" % str(timed_out)
	):
		_helpers.call("restore_state")
		print("WET_GROUND_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
		quit(1)
		return
	var gs: Node = _helpers.call("game_state") as Node
	var map_id: String = str(gs.get("active_map_id")) if gs != null else ""
	_check(map_id == "guildhall", "WET-MAP", "active_map_id=%s" % map_id)

	# R1: authored puddle decals must spawn as Decal nodes.
	var puddle_decals: int = 0
	var decal_total: int = 0
	var stack: Array[Node] = [mission]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
			if c is Decal:
				decal_total += 1
				var d: Decal = c as Decal
				if bool(d.get_meta("ue_puddle", false)):
					puddle_decals += 1
				else:
					for tex: Texture2D in [d.texture_albedo, d.texture_normal] as Array:
						if tex != null and str(tex.resource_path).to_lower().find("puddle") >= 0:
							puddle_decals += 1
							break
	# Exact: 20 authored in the load set (pinned by WET-PUDDLE-PLACED), 165 total decals < 256 cap,
	# deterministic load.
	_check(
		puddle_decals == 20,
		"WET-PUDDLE-SPAWNED",
		"puddle Decal nodes=%d of %d (authored 20 in load set)" % [puddle_decals, decal_total]
	)

	# R2-R5: street-ground wet response through the real material path.
	var loaders: Array[Node] = get_nodes_in_group("level_loader")
	var loader: Node = (loaders[0] as Node) if not loaders.is_empty() else null
	if not _check(loader != null, "WET-LOADER", "level_loader in group"):
		mission.queue_free()
		await process_frame
		_helpers.call("restore_state")
		print("WET_GROUND_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
		quit(1)
		return
	var sw_mat: Material = loader.call("get_material_for_ue", SIDEWALK_MAT) as Material
	var fl_mat: Material = loader.call("get_material_for_ue", FLOOR_MAT) as Material
	var curb_mat: Material = loader.call("get_material_for_ue", CURB_MAT) as Material
	var sw_rough: float = (
		(sw_mat as StandardMaterial3D).roughness if sw_mat is StandardMaterial3D else -1.0
	)
	var fl_rough: float = (
		(fl_mat as StandardMaterial3D).roughness if fl_mat is StandardMaterial3D else -1.0
	)
	_check(
		sw_mat is StandardMaterial3D and sw_rough <= 0.71,
		"WET-SIDEWALK-ROUGH",
		"MI_SidewalkStones roughness=%.3f (wet must be <= 0.71)" % sw_rough
	)
	_check(
		fl_mat is StandardMaterial3D and fl_rough <= 0.71,
		"WET-FLOOR-ROUGH",
		"MI_FloorStoneBlockF roughness=%.3f (wet must be <= 0.71)" % fl_rough
	)
	var sw_alb: Color = (
		(sw_mat as StandardMaterial3D).albedo_color if sw_mat is StandardMaterial3D else Color.WHITE
	)
	var sw_lum: float = 0.299 * sw_alb.r + 0.587 * sw_alb.g + 0.114 * sw_alb.b
	_check(
		sw_lum <= 0.95,
		"WET-SIDEWALK-DARKEN",
		"MI_SidewalkStones albedo lum=%.3f (GroundWet darkening)" % sw_lum
	)
	var curb_rough: float = (
		(curb_mat as StandardMaterial3D).roughness if curb_mat is StandardMaterial3D else -1.0
	)
	_check(
		curb_mat is StandardMaterial3D and absf(curb_rough - 1.0) <= 0.001,
		"WET-CONTROL-DRY",
		"MI_ModularStoneBlockA (rain switch false) roughness=%.3f stays 1.0" % curb_rough
	)

	var mission_free: Node = mission
	mission_free.queue_free()
	await process_frame
	_helpers.call("restore_state")
	print("WET_GROUND_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	if _fails == 0:
		print("WET_GROUND PASS")
		quit(0)
	else:
		print("WET_GROUND FAIL fails=%d" % _fails)
		quit(1)
