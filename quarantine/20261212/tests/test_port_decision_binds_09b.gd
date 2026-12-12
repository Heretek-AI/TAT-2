extends SceneTree
## Depth-1 Lead 09b (Cycle 1): PROVEN-FIXABLE PORT_DECISION exact binds.
## Covers inventory rows: game_data.gd:1173 (Contract3.TItle typo key, 02-03),
## level_loader.gd:10383 (18 deg spot-cone floor drop, 04-63) and :8762
## (inverse-square attenuation 2.0 everywhere, FRESH-04-20),
## security_turret.gd:56/:64 (lamp grades incl. Friendly, evidence12/F06-98),
## foyer_dressing.gd:47 (MI_EmissiveShape loader-DB bind, GAP-foyer_dressing-2).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_port_decision_binds_09b.gd
##
## Prints PORT_DECISION_BINDS PASS/FAIL per check; exits 1 on any failure.

const GAME_DATA_SCRIPT := "res://src/core/game_data.gd"
const LEVEL_LOADER_SCRIPT := "res://src/core/level_loader.gd"
const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const FOYER_SCRIPT := "res://src/core/foyer_dressing.gd"
const NODE_MAT_UE := "/Game/MaterialLibrary/Environment/Lights/MI_EmissiveShape"

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, check_name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PORT_DECISION_BINDS PASS ", check_name, " ", detail)
	else:
		_fails += 1
		printerr("PORT_DECISION_BINDS FAIL ", check_name, " ", detail)


func _run() -> void:
	await _test_game_data_title()
	await _test_level_loader_binds()
	await _test_turret_friendly()
	await _test_foyer_node_db_bind()
	if _fails == 0:
		print("PORT_DECISION_BINDS_SUMMARY: fails=0 checks=%d" % _checks)
	else:
		printerr("PORT_DECISION_BINDS_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(1 if _fails > 0 else 0)


## 02-03 (prior) MISMATCH_CONFIRMED: ST_Contract3_ElwayPapers.json ships the
## title under the transposed key "Contract3.TItle" = "In the Eye of the
## Beholder"; the exact "Contract3.Title" lookup misses, clobbering the
## contracts.json title_text seed with the raw id and forcing the invented
## rebuild. The bind must surface the authored title verbatim.
func _test_game_data_title() -> void:
	var scr: GDScript = load(GAME_DATA_SCRIPT) as GDScript
	var gd: Node = scr.new()
	root.add_child(gd)
	await process_frame
	var disp: Dictionary = gd.call("get_contract_display", 3) as Dictionary
	var title: String = str(disp.get("title", ""))
	_check(title == "In the Eye of the Beholder", "contract3_authored_title", "title='%s'" % title)
	gd.queue_free()


## 04-63 (prior) VERIFIED_EXACT + FRESH-04-20: authored outer_cone carries
## per record (Den path already unfloored at 0.5); the 18 deg art floor must
## drop. UE local lights are inverse-square renderer behaviour (no per-light
## exponent field on ULocalLightComponent), so generic omni/spot take 2.0.
func _test_level_loader_binds() -> void:
	var scr: GDScript = load(LEVEL_LOADER_SCRIPT) as GDScript
	var ll: Node = scr.new()
	root.add_child(ll)
	var spot: Light3D = ll.call("_build_light", {
		"type": "SpotLightComponent",
		"intensity": 15.0,
		"radius": 9.0,
		"outer_cone": 5.0,
	}) as Light3D
	var sl := spot as SpotLight3D
	_check(
		sl != null and is_equal_approx(sl.spot_angle, 5.0),
		"spot_cone_unfloored",
		"spot_angle=%s (authored 5.0, pre-fix floor gave 18.0)" % str(sl.spot_angle if sl != null else -1.0),
	)
	_check(
		sl != null and not sl.has_meta("tat_cone_floored"),
		"spot_cone_no_floor_meta",
		"tat_cone_floored meta must not be stamped once the floor is dropped",
	)
	_check(
		sl != null and is_equal_approx(sl.spot_attenuation, 2.0),
		"spot_attenuation_inverse_square",
		"spot_attenuation=%s (want 2.0)" % str(sl.spot_attenuation if sl != null else -1.0),
	)
	var omni: Light3D = ll.call("_build_light", {
		"type": "PointLightComponent",
		"intensity": 15.0,
		"radius": 4.5,
	}) as Light3D
	var ol := omni as OmniLight3D
	_check(
		ol != null and is_equal_approx(ol.omni_attenuation, 2.0),
		"omni_attenuation_inverse_square",
		"omni_attenuation=%s (want 2.0)" % str(ol.omni_attenuation if ol != null else -1.0),
	)
	ll.queue_free()


## evidence12 + appendix 1b: UpdateLightColor DetectedFriendly(1) =
## (0, 0.875, 0, 1) steady (GetLightFlickerInterval Friendly = 0.0).
## F06-98: the grade existed only as a dead constant; _update_light_state
## must consume it. Canonical trigger enum order: Triggered(3) > Warning(2)
## > Friendly(1) > Normal(0) in port bool derivation.
func _test_turret_friendly() -> void:
	var scr: GDScript = load(TURRET_SCRIPT) as GDScript
	var host := Node3D.new()
	root.add_child(host)
	var turret: Node3D = scr.new() as Node3D
	turret.call(
		"configure",
		{
			"id": "binds_t",
			"family": "turret",
			"class": "BP_SecurityTurret_C",
			"params": { "starts_on": true },
		},
		{ "turret": { "metric": { "sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0, "pov_backward_m": 0.6, "fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33], "projectile": { "speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0 } } } },
		2,
	)
	host.add_child(turret)
	turret.global_position = Vector3.ZERO
	await process_frame
	var lamp: MeshInstance3D = turret.get_node_or_null("LensLamp") as MeshInstance3D
	turret.set("friendly_detected", true)
	turret.call("_update_light_state")
	var lamp_mat: StandardMaterial3D = lamp.material_override as StandardMaterial3D if lamp != null else null
	_check(
		lamp_mat != null and lamp_mat.albedo_color.is_equal_approx(Color(0.0, 0.875, 0.0, 1.0)),
		"turret_friendly_grade",
		"lamp albedo=%s (want authored Friendly (0,0.875,0,1))" % str(lamp_mat.albedo_color if lamp_mat != null else "null"),
	)
	_check(
		lamp_mat != null and is_equal_approx(lamp_mat.emission_energy_multiplier, 1.0),
		"turret_friendly_steady",
		"emission_energy=%s (want steady 1.0, Friendly interval 0.0)" % str(lamp_mat.emission_energy_multiplier if lamp_mat != null else -1.0),
	)
	host.queue_free()


## GAP-foyer_dressing-2 MISMATCH_CONFIRMED: POI SM_Sphere2Count records carry
## the MI_EmissiveShape override (materials.json:12090, MSM_Unlit). The cyan
## node material must bind through the loader DB (duplicated before the
## authored 82A7FF emission tint so the cached DB instance stays pristine);
## the KF27 visual scale stays PORT_APPROX and is not asserted here.
func _test_foyer_node_db_bind() -> void:
	var scr: GDScript = load(FOYER_SCRIPT) as GDScript
	var host := Node3D.new()
	root.add_child(host)
	var item := MeshInstance3D.new()
	item.mesh = BoxMesh.new()
	item.set_meta(
		"ue_mesh",
		"/Game/Art/Environment/Lights/LightModules/EmissiveShapes/SM_Sphere2Count",
	)
	item.position = Vector3(28.8973, 30.4025, -58.002)
	host.add_child(item)
	var loader := MockLoader.new()
	host.add_child(loader)
	var dressing: Node3D = scr.call("build", host, loader, ["node"]) as Node3D
	var stats: Dictionary = dressing.get("stats") as Dictionary if dressing != null else {}
	_check(
		loader.mat_requests.has(NODE_MAT_UE),
		"foyer_node_db_request",
		"requests=%s (want MI_EmissiveShape via loader DB)" % str(loader.mat_requests),
	)
	_check(
		int(stats.get("node_db_bound", 0)) == 1,
		"foyer_node_db_bound_stat",
		"stats=%s" % str(stats),
	)
	var mat: Variant = item.get("material_override")
	var smat := mat as StandardMaterial3D
	_check(
		smat != null
			and smat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			and smat.albedo_color.b > smat.albedo_color.r + 0.4
			and smat.albedo_color.g > smat.albedo_color.r,
		"foyer_node_authored_hue",
		"mat=%s albedo=%s" % [str(smat), str(smat.albedo_color if smat != null else "null")],
	)
	host.queue_free()


class MockLoader extends Node:
	var mat_requests: Array[String] = []

	func get_material_for_ue(ue_mat_path: String) -> Material:
		mat_requests.append(ue_mat_path)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m

	func _get_mesh_and_shape(_ue_path: String) -> Dictionary:
		return { "mesh": BoxMesh.new() }
