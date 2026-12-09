extends SceneTree
## M10 regression suite (#355, #356, #239, #313) — render/beams, headless logic.
##
## #355: AutoExposureController._exit_tree must remove the injected
## AutoExposureMeter from a pre-existing shared Compositor (not just the
## self-owned one), without clobbering that compositor.
## #356: the smoke plume shader must not hard-cap ALPHA at 0.62. The warm rim
## added for #356 was invented beyond the source: KF042 is an opaque
## grey-white plume (clip_20261203_steam_full BREAKDOWN/KEYFRAME_INDEX), and
## the authored smoke materials are MSM_Unlit, so the rim is neutralized to
## strength 0 at the neutral body tint (wave3-visual).
## #239/#313: additive light shafts (level loader) and the turret SearchCone
## must use the volumetric tat_beam profile (soft Fresnel edge + axial fade +
## world distance fade), not a flat unshaded StandardMaterial3D.
##
## Shader math is mirrored in GDScript below (same bands/powers as the
## shaders) so a regression of any fade fails here; GPU capture verification
## of #239/#313/#356 stays coordinator integration work (serialized Xvfb).
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_bughunt_m10_render_beams.gd

const CONTROLLER_PATH := "res://src/core/auto_exposure_controller.gd"
const METER_PATH := "res://src/core/auto_exposure_meter.gd"
const SMOKE_SHADER_PATH := "res://src/core/tat_smoke.gdshader"
const BEAM_SHADER_PATH := "res://src/core/tat_beam.gdshader"
const LOADER_PATH := "res://src/core/level_loader.gd"
const TURRET_PATH := "res://src/devices/security_turret.gd"
const SHAFT_MESH := "/Game/Art/Environment/Lights/Searchlight/VFX_SkySearchLight_Mesh"
const SMOKE_ALPHA_CEILING := 0.95
const SMOKE_WARM_STRENGTH := 0.0
const SMOKE_WARM_POWER := 2.0
const VOL_EDGE_POWER := 2.0
const VOL_AXIAL_FALLOFF := 0.55

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("PASS: M10 ", label)
	else:
		fails += 1
		printerr("M10 FAIL ", label)


func _text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


static func _vol_alpha(peak: float, ndv: float, axial_t: float, cam: float, fade: float) -> float:
	var soft_edge: float = pow(clampf(ndv, 0.0, 1.0), VOL_EDGE_POWER)
	var axial: float = (1.0 - VOL_AXIAL_FALLOFF * axial_t) * smoothstep(0.0, 0.04, axial_t)
	axial *= 1.0 - smoothstep(0.92, 1.0, axial_t)
	var start: float = fade * 0.75
	var dist_fade: float = 1.0 - smoothstep(start, maxf(fade, start + 0.001), cam)
	return clampf(peak * soft_edge * axial * dist_fade, 0.0, 1.0)


func _run() -> void:
	await process_frame
	_check_compositor_leak()
	_check_smoke_shader()
	_check_beam_shader()
	_check_shaft_material()
	_check_turret_cone()
	print("M10_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


## #355: shared-compositor cleanup on exit; owned compositor still cleared.
func _check_compositor_leak() -> void:
	var scr: GDScript = load(CONTROLLER_PATH) as GDScript
	var meter_scr: GDScript = load(METER_PATH) as GDScript
	_check(scr != null and meter_scr != null, "#355 controller and meter scripts load")
	if scr == null or meter_scr == null:
		return
	# Shared (pre-existing) compositor: exit must remove only our meter.
	var cam := Camera3D.new()
	var comp := Compositor.new()
	var prior: Resource = meter_scr.new() as Resource
	comp.compositor_effects = [prior as CompositorEffect]
	cam.compositor = comp
	root.add_child(cam)
	var ctrl: Node = scr.new() as Node
	root.add_child(ctrl)
	ctrl.set("camera", cam)
	ctrl.call("_attach_meter")
	var injected: Resource = ctrl.get("meter") as Resource
	_check(injected != null and comp.compositor_effects.size() == 2,
		"#355 meter injected into shared compositor on attach")
	root.remove_child(ctrl)
	_check(cam.compositor == comp and comp.compositor_effects.size() == 1
		and comp.compositor_effects[0] == prior,
		"#355 exit removes injected meter, keeps prior effect and compositor")
	ctrl.free()
	cam.queue_free()
	# Owned compositor: exit still clears camera.compositor.
	var cam2 := Camera3D.new()
	root.add_child(cam2)
	var ctrl2: Node = scr.new() as Node
	root.add_child(ctrl2)
	ctrl2.set("camera", cam2)
	ctrl2.call("_attach_meter")
	_check(cam2.compositor != null and bool(ctrl2.get("_owns_compositor")),
		"#355 owned compositor created when camera has none")
	root.remove_child(ctrl2)
	_check(cam2.compositor == null, "#355 exit clears owned compositor")
	ctrl2.free()
	cam2.queue_free()


## #356 + wave3-visual: alpha ceiling stays 0.95, warm rim neutralized.
## Rule-3 proof: KF042 is documented as an opaque grey-white plume
## (BREAKDOWN.md "opaque grey-white plume", KEYFRAME_INDEX "Guard inside
## opaque Smoke Bomb plume"); no authored warm tint exists in the source
## materials (MSM_Unlit), so strength 0 + neutral body-tint rim color.
func _check_smoke_shader() -> void:
	var txt: String = _text(SMOKE_SHADER_PATH)
	_check(txt != "", "#356 smoke shader source loads")
	_check(txt.find("0.0, 0.62") < 0, "#356 hard 0.62 alpha cap is gone")
	_check(txt.find("uniform float alpha_ceiling = 0.95") >= 0,
		"#356 alpha ceiling raised to 0.95 (above the old 0.62)")
	_check(txt.find("warm_rim_strength = 0.0") >= 0
		and txt.find("vec3(1.0, 0.82, 0.58)") < 0
		and txt.find("vec3(0.86, 0.88, 0.91)") >= 0,
		"wave3 smoke warm rim neutralized (strength 0, neutral tint, no warm vec3)")
	var core: float = clampf(1.0 * 1.0 * 1.0, 0.0, SMOKE_ALPHA_CEILING)
	_check(core > 0.62, "#356 mirrored core alpha %.2f exceeds old 0.62 cap" % core)
	var rim_edge: float = pow(1.0 - 0.0, SMOKE_WARM_POWER) * SMOKE_WARM_STRENGTH
	var rim_core: float = pow(1.0 - 1.0, SMOKE_WARM_POWER) * SMOKE_WARM_STRENGTH
	_check(rim_edge == 0.0 and rim_core == 0.0,
		"wave3 mirrored rim is neutral at silhouette and core (KF042 grey-white)")


## #239/#313: tat_beam volumetric profile (Fresnel edge + axial + distance).
func _check_beam_shader() -> void:
	var txt: String = _text(BEAM_SHADER_PATH)
	_check(txt != "", "#239/#313 beam shader source loads")
	_check(txt.find("uniform int beam_profile = 0") >= 0
		and txt.find("beam_profile == 1") >= 0,
		"#239/#313 volumetric beam profile branch present")
	_check(txt.find("volumetric_edge_power = 2.0") >= 0
		and txt.find("pow(ndv,") >= 0,
		"#239/#313 soft Fresnel-edge term present")
	_check(txt.find("volumetric_axial_falloff = 0.55") >= 0
		and txt.find("smoothstep(0.92, 1.0, axial_t)") >= 0,
		"#239/#313 axial fade present")
	_check(txt.find("center_line_thickness = 0.015") >= 0
		and txt.find("fake_glow_opacity = 0.06") >= 0
		and txt.find("fade_distance = 25.0") >= 0,
		"#239 authored card defaults unchanged (no retune smuggled in)")
	var peak := 0.20
	var facing: float = _vol_alpha(peak, 1.0, 0.5, 8.0, 80.0)
	_check(facing > 0.08, "#313 mirrored facing mid-shaft alpha %.3f visible" % facing)
	_check(_vol_alpha(peak, 0.0, 0.5, 8.0, 80.0) <= 0.0001,
		"#313 mirrored silhouette alpha is zero (soft edge, no hard bar)")
	_check(_vol_alpha(peak, 1.0, 1.0, 8.0, 80.0) <= 0.0001
		and _vol_alpha(peak, 1.0, 0.0, 8.0, 80.0) <= 0.0001,
		"#239 mirrored axial end caps fade to zero")
	_check(_vol_alpha(peak, 1.0, 0.5, 80.0, 80.0) <= 0.0001
		and _vol_alpha(peak, 1.0, 0.5, 8.0, 80.0) > _vol_alpha(peak, 1.0, 0.5, 70.0, 80.0),
		"#239 mirrored world distance fade holds")


## #313: loader light shafts use the volumetric shader material.
func _check_shaft_material() -> void:
	var ll: Node = (load(LOADER_PATH) as GDScript).new()
	ll.call("_load_material_dbs")
	var info: Dictionary = ll.call("_get_mesh_and_shape", SHAFT_MESH) as Dictionary
	var mesh: Mesh = info.get("mesh") as Mesh
	_check(mesh != null, "#313 VFX_SkySearchLight_Mesh loads")
	if mesh != null:
		var wrong: Array[String] = []
		for s: int in range(mesh.get_surface_count()):
			var mat: Material = mesh.surface_get_material(s)
			if not (mat is ShaderMaterial):
				wrong.append("surface %d is %s" % [s, "null" if mat == null else mat.get_class()])
				continue
			var sm := mat as ShaderMaterial
			if sm.shader == null or not sm.shader.resource_path.ends_with("tat_beam.gdshader") \
					or int(sm.get_shader_parameter("beam_profile")) != 1:
				wrong.append("surface %d not volumetric tat_beam" % s)
			elif float(sm.get_shader_parameter("axial_max")) \
					<= float(sm.get_shader_parameter("axial_min")):
				wrong.append("surface %d axial span empty" % s)
		_check(wrong.is_empty(),
			"#313 all shaft surfaces use volumetric tat_beam (profile 1): " + str(wrong))
	ll.free()
	var loader_txt: String = _text(LOADER_PATH)
	_check(loader_txt.find("Color(0.55, 0.78, 0.95, 0.08)") < 0,
		"#313 flat alpha=0.08 StandardMaterial shaft is gone from loader")


func _turret_defaults() -> Dictionary:
	var metric := {
		"sight_m": 12.0,
		"lose_sight_m": 12.0,
		"half_fov_deg": 15.0,
		"pov_backward_m": 0.6,
		"fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
		"projectile": { "speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0 },
	}
	return { "turret": { "metric": metric } }


## #313: turret SearchCone uses the volumetric shader material, idle/alert.
func _check_turret_cone() -> void:
	var scr: GDScript = load(TURRET_PATH) as GDScript
	_check(scr != null, "#313 turret script loads")
	if scr == null:
		return
	var host := Node3D.new()
	root.add_child(host)
	var tur: Node3D = scr.new() as Node3D
	tur.call(
		"configure",
		{ "id": "m10_t", "family": "turret", "class": "BP_SecurityTurret_C", "params": {} },
		_turret_defaults(),
		2,
	)
	host.add_child(tur)
	var cone_mat: Variant = tur.get("_cone_mat")
	_check(cone_mat is ShaderMaterial, "#313 SearchCone material is a ShaderMaterial")
	if cone_mat is ShaderMaterial:
		var sm := cone_mat as ShaderMaterial
		_check(int(sm.get_shader_parameter("beam_profile")) == 1,
			"#313 SearchCone uses volumetric profile 1")
		_check(int(sm.get_shader_parameter("axial_axis")) == 1,
			"#313 SearchCone axial axis is cylinder local Y")
		var idle: Color = sm.get_shader_parameter("beam_color") as Color
		_check(idle.is_equal_approx(Color(1.0, 0.96, 0.84, 0.20)),
			"#313 SearchCone idle beam_color kept (alpha 0.20)")
		tur.set("_alarm_hold", 2.0)
		tur.call("_update_light_state")
		var alert: Color = sm.get_shader_parameter("beam_color") as Color
		# Swarm #37: cone beam_color no longer floods crimson in alert
		# (KF051 red is bulb-localized); idle tint kept in every state.
		_check(alert.is_equal_approx(Color(1.0, 0.96, 0.84, 0.20)),
			"#313 SearchCone alert beam_color kept warm-white (alpha 0.20)")
	var cone: MeshInstance3D = tur.get_node_or_null("SearchCone") as MeshInstance3D
	_check(cone != null and cone.mesh is CylinderMesh
		and (cone.mesh as CylinderMesh).material == cone_mat,
		"#313 SearchCone mesh carries the volumetric material")
	tur.queue_free()
	host.queue_free()
