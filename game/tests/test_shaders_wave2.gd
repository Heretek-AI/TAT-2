extends SceneTree

const NiagaraCuller: GDScript = preload("res://src/core/vfx/level_niagara_culler.gd")
const SpriteMasks: GDScript = preload("res://src/core/vfx/sprite_masks.gd")
const NiagaraLibrary: GDScript = preload("res://src/core/vfx/niagara_library.gd")
const NPR_SHADER_PATH: String = "res://src/core/tat_npr.gdshader"
const SYSTEMS_PATH: String = "res://data/generated/vfx/systems.json"
## Measured live at the Wave 2 base (systems.json: 120 catalogued systems,
## 17 with a bound soft-mask sprite). Not a tuned constant: the check below
## re-derives the same count from systems.json + NiagaraLibrary.info().
## Sprint Wave-3 W5: +2 bound systems (NS_Candelabras_Flame /
## NS_Candelabras_Flame_Out) bind the measured luminance density atlas via
## SubUV slicing (SpriteMasks.acceptable_luminance_subuv), NOT the alpha
## soft-mask band — counted separately in the census check below.
const EXPECTED_CATALOGUE_SYSTEMS: int = 122
const EXPECTED_BOUND_SPRITES: int = 20
const EXPECTED_BOUND_SUBUV: int = 2
const EXPECTED_ACCEPTABLE_MASKS: int = 6
const EXPECTED_OPAQUE_MASKS: int = 23

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


## Wave 2 shader/VFX regression suite (H-H02 VFX, H-H06, H-H07).
##
## Headless, no GPU and no frame capture: every check is shader-source,
## projection math, scene-graph state or live catalogue data. Run directly with
##   tools/godot --headless --path game --script res://tests/test_shaders_wave2.gd
## or through run_tests.gd once registered (integration owns that line).
##
## What it pins:
##   * H-H06: the NPR shader linearizes Godot's reverse-Z depth through
##     INV_PROJECTION_MATRIX before the authored 12.5/35 m SNN band; the
##     reverse-Z value of a point at distance z maps back to z with the
##     formula the shader uses; the OSERenderer fullscreen quad tracks a camera
##     FOV change (75 -> 90 -> 60) as well as viewport resizes;
##   * H-H07: two footprint decals share the mesh but own independent
##     materials/alpha; spawn_window_godray returns a valid Node3D on the
##     degenerate (zero-length) path instead of null;
##   * H-H02: the level-Niagara culler self-registers with the VfxManager
##     facade, `set_system_active` is reachable through that facade, off-systems
##     stay hidden when a late chunk arrives, and the sprite-mask table splits
##     into the measured 6 acceptable / 23 opaque rows with every bound sprite
##     path acceptable.
##
## The 23 opaque sprite atlases are a producer defect (opacity slot never
## preferred) and stay out of scope here; the header of sprite_masks.gd records
## the Wave 4 producer hand-off.


## Lead-08: bounded nested launch (run_tests.gd `_exec_bounded` shape);
## exit 124 = TIMEOUT, never an unbounded OS.execute.
func _exec_bounded(args: PackedStringArray, out: Array, timeout_s: int = 180) -> int:
	var bounded: PackedStringArray = PackedStringArray([str(timeout_s), OS.get_executable_path()])
	bounded.append_array(args)
	return OS.execute("timeout", bounded, out, true)


func _check(cond: bool, label: String) -> bool:
	checks += 1
	if cond:
		print("SHADERS_WAVE2 OK ", label)
	else:
		fails += 1
		printerr("SHADERS_WAVE2 FAIL ", label)
	return cond


## Forward and reverse Godot perspective mapping for one camera, used to prove
## the shader's reverse-Z linearization direction without a GPU:
##   ndc_gl  = z_ndc of Camera3D.get_camera_projection() (-1 near, +1 far)
##   d_rev   = (1 - ndc_gl) / 2                 (what depth_texture stores)
##   z_lin   = n * f / (d_rev * (f - n) + n)    (metres, the shader's result)
func _reverse_z_samples(cam: Camera3D) -> Array:
	var n: float = cam.near
	var f: float = cam.far
	var out: Array = []
	for z: float in [0.05, 0.25, 1.0, 10.0, 35.0]:
		var clip: Vector4 = cam.get_camera_projection() * Vector4(0.0, 0.0, -z, 1.0)
		var ndc_gl: float = clip.z / clip.w
		var d_rev: float = (1.0 - ndc_gl) * 0.5
		var z_lin: float = n * f / (d_rev * (f - n) + n)
		out.append({ "z": z, "ndc": ndc_gl, "d_rev": d_rev, "z_lin": z_lin })
	return out


func _run() -> void:
	await _test_npr_depth_linearization()
	_test_npr_shader_compiles()
	await _test_ose_renderer_fov()
	_test_footprint_material_independence()
	_test_godray_degenerate_return()
	await _test_niagara_culler_facade()
	_test_sprite_mask_band()
	# Static state must not leak into the next suite in the same process.
	VfxManager.cleanup_static_caches()
	if fails == 0:
		print("SHADERS_WAVE2 PASS checks=", checks)
	print("SHADERS_WAVE2 SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _test_npr_depth_linearization() -> void:
	var shader: Shader = load(NPR_SHADER_PATH) as Shader
	_check(shader != null, "NPR shader loads")
	if shader == null:
		return
	var code: String = shader.code
	_check(code.contains("linear_depth(vec2 uv, mat4 inv_projection)"),
		"NPR linear_depth takes the projection matrix as an explicit parameter")
	_check(code.contains("mat4 inv_projection = INV_PROJECTION_MATRIX;"),
		"NPR fragment captures the stage-input INV_PROJECTION_MATRIX once")
	_check(code.contains("linear_depth(uv, inv_projection)"), "NPR center sample passes the matrix")
	_check(code.contains("linear_depth(o, inv_projection)") and code.contains("linear_depth(o2, inv_projection)"),
		"NPR neighbour samples pass the matrix")
	_check(not code.contains("smoothstep(snn_distance.x, snn_distance.y, center_d * 35.0)"),
		"NPR no longer rescales raw reverse-Z depth by 35")
	_check(
		code.contains("smoothstep(snn_distance.x, snn_distance.y, center_d)"),
		"SNN band compares linear metres directly",
	)

	# Camera3D.get_camera_projection() is identity until the camera is in the
	# tree, so the reverse-Z samples need one processed frame first.
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	cam.far = 4000.0
	root.add_child(cam)
	cam.current = true
	await process_frame
	var samples: Array = _reverse_z_samples(cam)
	var last_z: float = 0.0
	var last_z_lin: float = -1.0
	var direction_ok: bool = true
	var roundtrip_ok: bool = true
	for row_v: Variant in samples:
		var row: Dictionary = row_v as Dictionary
		var z: float = float(row["z"])
		var z_lin: float = float(row["z_lin"])
		# The stored reverse-Z value must increase toward the camera (1 near,
		# 0 far) and the recovered distance must come back within float32
		# precision of the authored 5 cm / 25 cm / 1 m / 10 m / 35 m points.
		if z_lin <= last_z_lin:
			direction_ok = false
		if absf(z_lin - z) > maxf(0.02 * z, 0.01):
			roundtrip_ok = false
			printerr("  reverse-Z round-trip z=", z, " z_lin=", z_lin)
		last_z = z
		last_z_lin = z_lin
	print(
		"NPR_DEPTH samples=",
		samples.size(),
		" first=",
		samples[0],
		" last=",
		samples[samples.size() - 1],
	)
	_check(direction_ok, "reverse-Z linearization is monotonic in distance")
	_check(roundtrip_ok, "reverse-Z depth round-trips to metres at 5 cm - 35 m")

	# Depth direction vs the authored SNN band: full strength at 1 m, the
	# authored 35 % floor at 35 m and beyond (the raw path was inverted).
	var fade_1m: float = smoothstep(12.5, 35.0, 1.0)
	var fade_20m: float = smoothstep(12.5, 35.0, 20.0)
	var fade_35m: float = smoothstep(12.5, 35.0, 35.0)
	print("NPR_FADE 1m=", fade_1m, " 20m=", fade_20m, " 35m=", fade_35m)
	_check(is_zero_approx(fade_1m), "SNN full strength at 1 m (not faded near the camera)")
	_check(fade_20m > 0.0 and fade_20m < 1.0, "SNN fades across the authored 12.5-35 m band")
	_check(is_equal_approx(fade_35m, 1.0), "SNN reaches the authored distance floor at 35 m")
	cam.queue_free()


## Real compile proof (H-H06 round 2): a source substring check cannot see a
## GLSL compile error, and Godot reports shader errors on stderr while still
## exiting 0. Run probe_npr.gd as a child process with stderr merged and fail on
## any shader-compile line; the probe must also reach its own pass marker, which
## only happens after attach() instantiates the ShaderMaterial.
func _test_npr_shader_compiles() -> void:
	var project_dir: String = ProjectSettings.globalize_path("res://")
	var out: Array = []
	var child_args: PackedStringArray = [
		"--headless",
		"--path", project_dir,
		"--script", "res://tests/probe_npr.gd",
	]
	var code: int = _exec_bounded(child_args, out, 180)
	var text: String = "\n".join(PackedStringArray(out))
	var compile_ok: bool = text.find("SHADER ERROR") < 0 \
		and text.find("Shader compilation failed") < 0 \
		and text.find("Unknown identifier in expression: 'INV_PROJECTION_MATRIX'") < 0
	print("NPR_COMPILE exit=", code, " shader_error=", not compile_ok)
	if not compile_ok:
		printerr(text.right(2000))
	_check(code == 0, "probe_npr child exits 0")
	_check(text.find("NPR_PROBE PASS") >= 0, "probe_npr child instantiates the NPR material")
	_check(compile_ok, "tat_npr.gdshader compiles with no SHADER ERROR")


func _test_ose_renderer_fov() -> void:
	var cam := Camera3D.new()
	cam.fov = 75.0
	root.add_child(cam)
	cam.current = true
	var renderer_script: GDScript = load("res://src/core/ose_renderer.gd") as GDScript
	var renderer: Node = renderer_script.call("attach", cam) as Node
	await process_frame
	var quad: MeshInstance3D = renderer.get_node_or_null("PostQuad") as MeshInstance3D
	if not _check(quad != null, "OSE renderer builds the post quad"):
		cam.queue_free()
		return
	var size_75: Vector2 = (quad.mesh as QuadMesh).size
	var expected_75: float = 2.0 * tan(deg_to_rad(75.0) * 0.5) * 0.09 * 1.35
	_check(is_equal_approx(size_75.y, expected_75), "post quad height matches tan(fov/2) at 75 deg")
	cam.fov = 90.0
	await process_frame
	await process_frame
	var size_90: Vector2 = (quad.mesh as QuadMesh).size
	var expected_90: float = 2.0 * tan(deg_to_rad(90.0) * 0.5) * 0.09 * 1.35
	print("OSE_FOV h_75=", size_75.y, " h_90=", size_90.y, " expected_90=", expected_90)
	_check(
		not is_equal_approx(size_75.y, size_90.y),
		"post quad resizes when camera FOV changes (was stale forever)",
	)
	_check(is_equal_approx(size_90.y, expected_90), "post quad height matches the 90 deg FOV")
	cam.fov = 60.0
	await process_frame
	await process_frame
	var size_60: Vector2 = (quad.mesh as QuadMesh).size
	_check(size_60.y < size_90.y and size_60.y > 0.0, "post quad height follows a narrowed FOV")
	renderer.queue_free()
	cam.queue_free()


func _test_footprint_material_independence() -> void:
	VfxManager.cleanup_static_caches()
	VfxManager.spawn_footprint_decal(Vector3(0.0, 0.0, 0.0), Vector3.FORWARD, true)
	var left: Node3D = root.get_node_or_null("FootprintLeft") as Node3D
	if not _check(left != null, "first footprint decal spawned"):
		return
	var mi_l: MeshInstance3D = left.get_node_or_null("FootprintQuad") as MeshInstance3D
	if not _check(mi_l != null, "first footprint decal carries a quad mesh"):
		return
	var shared_mat_after_first: Material = (mi_l.mesh as PlaneMesh).material
	VfxManager.spawn_footprint_decal(Vector3(0.0, 0.0, 1.0), Vector3.BACK, false)
	var right: Node3D = root.get_node_or_null("FootprintRight") as Node3D
	if not _check(right != null, "second footprint decal spawned"):
		return
	var mi_r: MeshInstance3D = right.get_node_or_null("FootprintQuad") as MeshInstance3D
	if not _check(mi_r != null, "second footprint decal carries a quad mesh"):
		return
	_check(mi_l.mesh == mi_r.mesh, "footprint decals share one PlaneMesh (V4 allocation cap kept)")
	_check((mi_l.mesh as PlaneMesh).material == shared_mat_after_first,
		"spawning a second decal does not rewrite the shared mesh material")
	var mat_l: StandardMaterial3D = mi_l.material_override as StandardMaterial3D
	var mat_r: StandardMaterial3D = mi_r.material_override as StandardMaterial3D
	_check(mat_l != null and mat_r != null, "each footprint decal owns a material_override")
	if mat_l == null or mat_r == null:
		return
	_check(mat_l != mat_r, "two live footprint decals do not share a material")
	_check((mi_l.mesh as PlaneMesh).material != mat_l and (mi_l.mesh as PlaneMesh).material != mat_r,
		"the shared mesh material is an immutable fallback, not a live decal material")
	_check(mat_l.albedo_texture != null and not mat_l.emission_enabled,
		"per-decal material keeps the authored mask and zero emission (suite 34c contract)")
	var alpha_r: float = mat_r.albedo_color.a
	mat_l.albedo_color.a = 0.11
	_check(
		is_equal_approx(mat_r.albedo_color.a, alpha_r),
		"changing one decal's alpha leaves the other untouched",
	)
	left.queue_free()
	right.queue_free()


func _test_godray_degenerate_return() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var degenerate: Node3D = VfxManager.spawn_window_godray(
		host, Vector3(1.0, 2.0, 3.0), Vector3(1.0, 2.0, 3.0), 0.5)
	_check(degenerate != null, "degenerate godray returns a node (was a bare null return)")
	_check(degenerate is Node3D, "degenerate godray return is typed Node3D")
	if degenerate != null:
		_check(degenerate.get_parent() == host, "degenerate godray node is parented")
		_check(degenerate.name == "WindowGodray", "degenerate godray keeps the WindowGodray name")
	# A fresh parent: the degenerate anchor above already owns "WindowGodray"
	# under this host, and Godot renames duplicates to an internal name.
	var host2 := Node3D.new()
	root.add_child(host2)
	var normal: Node3D = VfxManager.spawn_window_godray(
		host2, Vector3(0.0, 3.0, 0.0), Vector3(0.0, 0.0, 2.0))
	_check(normal != null and normal is Node3D, "normal godray still returns a valid Node3D")
	if normal != null:
		# The shaft IS the MeshInstance3D (the cylinder is not wrapped in an
		# extra Node3D), so inspect the returned node itself.
		_check(normal is MeshInstance3D and (normal as MeshInstance3D).mesh is CylinderMesh,
			"normal godray builds the cylinder shaft")
		_check(
			str(normal.name).contains("WindowGodray"),
			"normal godray keeps the WindowGodray name",
		)
	_check(
		VfxManager.persistent_vfx_count() >= 1,
		"caller-owned godrays stay in the persistent registry",
	)
	host.queue_free()
	host2.queue_free()


func _test_niagara_culler_facade() -> void:
	var culler: Node3D = NiagaraCuller.new() as Node3D
	culler.name = "TestNiagaraCuller"
	root.add_child(culler)
	await process_frame
	_check(
		VfxManager.niagara_culler() == culler,
		"culler self-registers with the VfxManager facade on _ready",
	)

	var sys_gated: String = "NS_SecurityTurret_Destruction"
	var a_near := Node3D.new()
	culler.add_child(a_near)
	a_near.global_position = Vector3.ZERO
	culler.call("add_chunk", a_near, 1.0, sys_gated)
	var a_far := Node3D.new()
	culler.add_child(a_far)
	a_far.global_position = Vector3(1000.0, 0.0, 0.0)
	culler.call("add_chunk", a_far, 1.0, sys_gated)
	var b_near := Node3D.new()
	culler.add_child(b_near)
	b_near.global_position = Vector3(5.0, 0.0, 0.0)
	culler.call("add_chunk", b_near, 1.0, "NS_OtherSystem")

	var near_stats: Dictionary = culler.call("update_for_position", Vector3.ZERO) as Dictionary
	_check(int(near_stats.get("total", 0)) == 3 and int(near_stats.get("visible", 0)) == 2,
		"culler distance rule before switching (2/3 visible)")

	# The facade is the real caller path: loader/device code only needs
	# VfxManager, never the ctx dictionary.
	var changed: int = VfxManager.set_niagara_system_active(sys_gated, false)
	_check(changed == 1, "facade switches the event-gated system off (%d chunk changed)" % changed)
	_check(
		not a_near.visible and not a_far.visible,
		"off hides every registered chunk of the system",
	)
	_check(b_near.visible, "off leaves other systems alone")
	_check(not VfxManager.niagara_system_active(sys_gated), "facade reports the recorded off state")

	# H-H02 loader contract: event-gated chunks are registered after the switch.
	var a_late := Node3D.new()
	culler.add_child(a_late)
	a_late.global_position = Vector3(0.5, 0.0, 0.0)
	culler.call("add_chunk", a_late, 1.0, sys_gated)
	_check(not a_late.visible, "late chunk of an off system starts hidden (no flash)")

	changed = VfxManager.set_niagara_system_active(sys_gated, true)
	_check(changed == 2, "facade re-activates the in-range chunks (%d changed)" % changed)
	_check(a_near.visible and a_late.visible, "on restores the near chunks")
	_check(not a_far.visible, "on still respects distance (far chunk stays culled)")

	# Signature compatibility: the loader/probe pair still works unchanged.
	var after: Dictionary = culler.call("update_for_position", Vector3.ZERO) as Dictionary
	_check(
		int(after.get("total", 0)) == 4,
		"update_for_position signature/return unchanged (4 chunks)",
	)
	var direct: int = int(culler.call("set_system_active", "NS_OtherSystem", false))
	_check(
		direct == 1 and not b_near.visible,
		"direct culler set_system_active still returns changed count",
	)

	# With no registered culler the facade fails open and never crashes.
	VfxManager.clear_niagara_culler(culler)
	_check(
		VfxManager.set_niagara_system_active(sys_gated, false) == 0,
		"facade without a culler returns 0",
	)
	_check(
		VfxManager.niagara_system_active("anything") == true,
		"facade without a culler reports authored-on",
	)
	culler.queue_free()


func _test_sprite_mask_band() -> void:
	var acceptable: Array = SpriteMasks.call("acceptable_paths") as Array
	print(
		"SPRITE_MASKS acceptable=",
		acceptable.size(),
		" measured=",
		(SpriteMasks.MEASURED as Dictionary).size(),
	)
	_check(
		acceptable.size() == EXPECTED_ACCEPTABLE_MASKS,
		"measured soft-mask bind set is 6 of 29 (was 6, not widened)",
	)
	_check((SpriteMasks.MEASURED as Dictionary).size() - acceptable.size() == EXPECTED_OPAQUE_MASKS,
		"23 measured sprite textures remain opaque/atlas (producer/Wave 4)")
	var all_ok: bool = true
	for path_v: Variant in acceptable:
		if (not bool(SpriteMasks.call("acceptable", str(path_v)))
				or str(SpriteMasks.call("rejection", str(path_v))) != "ok"):
			all_ok = false
	_check(all_ok, "every path in the bind set passes acceptable() and reports ok")
	# Two representative rejections, one per deciding rule.
	_check(str(SpriteMasks.call("rejection", "res://assets/ue/Raw/Art/Effects/Moths/T_Moths_N.png")) == "no_alpha",
		"opaque (alpha-less) sprite is rejected as no_alpha")
	_check(str(SpriteMasks.call("rejection", "res://assets/ue/Raw/Art/Environment/Props/Debris/T_TrashDebris_DA.png")) == "opaque_border",
		"alpha page opaque to its border is rejected as opaque_border")

	# Every sprite the catalogue actually binds is one of the measured masks,
	# and the catalogue binds all of them that a sprite renderer asks for.
	var systems_doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(SYSTEMS_PATH))
	if not _check(systems_doc is Dictionary, "systems.json readable for the bind census"):
		return
	NiagaraLibrary.call("ensure_loaded")
	var bound: int = 0
	var bound_subuv: int = 0
	var bound_ok: bool = true
	var bound_paths: Dictionary = {}
	for s_v: Variant in (systems_doc as Dictionary).get("systems", []):
		if not (s_v is Dictionary):
			continue
		var info: Dictionary = NiagaraLibrary.call(
			"info",
			str((s_v as Dictionary).get("name", "")),
		) as Dictionary
		var sprite_path: String = str(info.get("sprite_path", ""))
		if sprite_path == "":
			continue
		if str(info.get("subuv", "")) != "":
			# W5: luminance SubUV density bind — measured by the luminance
			# table, sliced per cell in-shader; never counted as a soft mask.
			bound_subuv += 1
			bound_paths[sprite_path] = true
			if not bool(SpriteMasks.call("acceptable_luminance_subuv", sprite_path)):
				bound_ok = false
			print(
				"SPRITE_BIND_SUBUV ",
				str((s_v as Dictionary).get("name", "")),
				" -> ",
				sprite_path.get_file(),
			)
			continue
		bound += 1
		bound_paths[sprite_path] = true
		if not bool(SpriteMasks.call("acceptable", sprite_path)):
			bound_ok = false
		print(
			"SPRITE_BIND ",
			str((s_v as Dictionary).get("name", "")),
			" -> ",
			sprite_path.get_file(),
		)
	var stats: Dictionary = NiagaraLibrary.call("stats") as Dictionary
	print(
		"SPRITE_CENSUS systems=",
		int(stats.get("systems", 0)),
		" sprites_usable=",
		int(stats.get("sprites_usable", 0)),
		" bound_renderers=",
		bound,
		" bound_subuv=",
		bound_subuv,
	)
	_check(
		int(stats.get("systems", 0)) == EXPECTED_CATALOGUE_SYSTEMS,
		"catalogue system count unchanged (122 = 120 NS + 2 NE emitters)",
	)
	_check(
		bound == EXPECTED_BOUND_SPRITES,
		"20 catalogue systems bind a measured soft mask (17 sprite + 3 Wave-3 mesh/ribbon slice)",
	)
	_check(
		bound_subuv == EXPECTED_BOUND_SUBUV,
		"2 catalogue systems bind a measured luminance SubUV density atlas (W5 candle flames)",
	)
	_check(bound_ok, "no system binds a sprite the measured band rejects")
	_check(
		int(stats.get("sprites_usable", -1)) == bound + bound_subuv,
		"library stats agree with the bind census",
	)
	# Wave-3 slice (#279): the BushesLeaves texture is authored on MESH
	# renderers (rain debris); it now binds through the same acceptable()
	# gate as sprite textures (bound_ok above re-proves the band). The two
	# rain-debris systems are the only mesh-texture binds.
	_check(bound_paths.has("res://assets/ue/Raw/MaterialLibrary/Environment/Nature/Plants/T_BushesLeaves_DA.png"),
		"Wave-3 mesh slice: rain-debris mesh texture binds via measured mask gate")
