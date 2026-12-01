extends SceneTree
## Debug probe: renders one lit box and saves the frame. Output defaults to
## /tmp/opencode/probe_ambient.png and may be overridden with TAT2_AMBIENT_OUT,
## which must stay under the repo root or the shared scratch root (#133).

const OUT_DEFAULT: String = "/tmp/opencode/probe_ambient.png"

## Out-dir containment (#133): same containment shape as p0b_capture.gd
## `_contained_path`, plus physical (`realpath -m`) symlink resolution
## (direct `--script` invocation has no shell wrapper); fail closed
## (exit 2) before any write.
const SCRATCH_ROOT: String = "/tmp/opencode"

var out_path: String = OUT_DEFAULT
var _repo_root: String = ""


## Resolve symlinks in a caller-supplied path with `realpath -m` (#133
## re-review: `simplify_path` is lexical only, so a symlinked component under
## an approved root would otherwise redirect writes outside it). Fail closed
## (empty) when realpath is missing or fails: direct `--script` invocation
## has no shell wrapper to do this.
func _resolve_physical(path: String) -> String:
	var out: Array = []
	var code: int = OS.execute("realpath", PackedStringArray(["-m", "--", path]), out)
	if code != 0 or out.is_empty():
		return ""
	return str(out[0]).strip_edges()


## Resolve a caller-supplied output path against the repo root and reject a
## `..`/symlink escape. Copy of the p0b fleet `_contained_path` with the scratch root
## as the second allowed evidence root (the probe default lives there).
func _contained_path(value: String) -> String:
	var base: String = _resolve_physical(_repo_root)
	var scratch: String = _resolve_physical(SCRATCH_ROOT)
	if base == "" or scratch == "":
		return ""
	var full: String = value
	if not full.is_absolute_path():
		full = base.path_join(full)
	full = full.simplify_path()
	var physical: String = _resolve_physical(full)
	if physical == "":
		return ""
	if physical == base or physical.begins_with(base + "/"):
		return full
	if physical == scratch or physical.begins_with(scratch + "/"):
		return full
	return ""


func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_repo_root = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	if OS.has_environment("TAT2_AMBIENT_OUT"):
		var req_out: String = OS.get_environment("TAT2_AMBIENT_OUT")
		var ok_out: String = _contained_path(req_out)
		if ok_out == "":
			var hint: String = " (must stay under the repo root or " + SCRATCH_ROOT + ")"
			printerr("AMBIENT bad TAT2_AMBIENT_OUT=", req_out, hint)
			quit(2)
			return
		out_path = ok_out
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	root.size = Vector2i(640, 360)
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	root.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(vp)
	var scene_root := Node3D.new()
	vp.add_child(scene_root)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.2, 0.0, 0.0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 8.0
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	we.environment = e
	scene_root.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	cam.current = true
	scene_root.add_child(cam)
	cam.look_at(Vector3.ZERO, Vector3.UP)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1, 1, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6, 0.6, 0.6)
	bm.material = mat
	mi.mesh = bm
	scene_root.add_child(mi)
	for _i in range(10):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out_path)
	print("AMBIENT PROBE saved center=", img.get_pixel(320, 180), " corner=", img.get_pixel(10, 10))
	quit()
