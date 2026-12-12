extends SceneTree
## Wave 2 OSEXray probe (H-H21): shader declaration, back-face normals,
## category switches while the highlight is already on, and the two additive
## silhouette paths (emerald safe-room guard, crimson Vistara belt key).
##
## Headless, no GPU and no capture: checks the shader source, the material
## parameters and the scene-graph state. Run:
##   tools/godot --headless --path game --script res://tests/probe_xray_wave2.gd

const SHADER_PATH: String = "res://src/core/tat_xray.gdshader"

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> bool:
	checks += 1
	if cond:
		print("XRAY_WAVE2 OK ", label)
	else:
		fails += 1
		printerr("XRAY_WAVE2 FAIL ", label)
	return cond


func _run() -> void:
	XrayOverlay.clear_static_caches()
	_test_shader_declaration()
	_test_category_switch()
	_test_belt_key_icon()
	_test_guard_silhouette()
	XrayOverlay.clear_static_caches()
	if fails == 0:
		print("XRAY_WAVE2 PASS checks=", checks)
	print("XRAY_WAVE2 SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _test_shader_declaration() -> void:
	var shader: Shader = load(SHADER_PATH) as Shader
	if not _check(shader != null, "xray shader loads"):
		return
	var code: String = shader.code
	_check(not code.contains("uniform vec4 xray_color : source_color")
		and not code.contains("uniform vec4 xray_highlight : source_color"),
		"linear HDR xray colours are not declared source_color (no sRGB double-decode)")
	_check(code.contains("!FRONT_FACING") and code.contains("view_normal = -view_normal"),
		"back faces flip the view normal under cull_disabled")
	_check(code.contains("cull_disabled"), "shader keeps cull_disabled")
	_check(code.contains("depth_test_disabled"), "shader keeps depth_test_disabled")
	# The authored guard highlight is the HDR Color(5, 0, 0); the material
	# parameter must still carry it verbatim.
	var hi: Color = XrayOverlay.material_for("guard").get_shader_parameter("xray_highlight") as Color
	print("XRAY_HIGHLIGHT guard=", hi)
	_check(is_equal_approx(hi.r, 5.0), "guard highlight stays authored HDR 5.0, not sRGB-corrected")


func _test_category_switch() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	host.add_child(mi)
	var base := StandardMaterial3D.new()
	mi.material_overlay = base

	XrayOverlay.set_xray_highlight(host, true, "guard")
	var guard_mat: ShaderMaterial = mi.material_overlay as ShaderMaterial
	_check(guard_mat != null and guard_mat == XrayOverlay.material_for("guard"),
		"guard highlight applies the authored guard material")
	_check(str(mi.get_meta("_xray_category", "")) == "guard", "guard category is recorded")
	_check((mi.get_meta("_xray_prev_overlay", null) as Material) == base,
		"pre-xray overlay is saved once")

	# H-H21: the old code skipped this because `_xray_on` was already true.
	XrayOverlay.set_xray_highlight(host, true, "loot")
	var loot_mat: ShaderMaterial = mi.material_overlay as ShaderMaterial
	var loot_col: Color = XrayOverlay.category_color("loot")
	_check(loot_mat != null and loot_mat == XrayOverlay.material_for("loot"),
		"category switch while on swaps guard -> loot")
	_check(loot_mat != guard_mat, "category switch is a real material change")
	_check(loot_mat != null and (loot_mat.get_shader_parameter("xray_color") as Color).is_equal_approx(loot_col),
		"switched material carries the loot colour")
	_check((mi.get_meta("_xray_prev_overlay", null) as Material) == base,
		"category switch does not overwrite the saved pre-xray overlay")
	_check(str(mi.get_meta("_xray_category", "")) == "loot", "recorded category follows the switch")

	XrayOverlay.set_xray_highlight(host, true, "clue")
	_check(mi.material_overlay == XrayOverlay.material_for("clue"),
		"category switch loot -> clue while on")
	# Re-applying the same category must not churn the overlay.
	var clue_mat: Material = mi.material_overlay
	XrayOverlay.set_xray_highlight(host, true, "clue")
	_check(mi.material_overlay == clue_mat, "same category re-apply is a no-op")

	XrayOverlay.set_xray_highlight(host, false, "clue")
	_check(mi.material_overlay == base, "disable restores the original overlay after switches")
	_check(not mi.has_meta("_xray_on") and not mi.has_meta("_xray_category"),
		"disable clears the xray metadata")
	host.queue_free()


func _test_belt_key_icon() -> void:
	var guard := Node3D.new()
	root.add_child(guard)
	XrayOverlay.set_belt_key_icon(guard, true)
	var icon: MeshInstance3D = guard.get_node_or_null("BeltKeyIcon") as MeshInstance3D
	if not _check(
		icon != null and icon.visible,
		"Vistara belt-key billboard shows on a key carrier",
	):
		guard.queue_free()
		return
	var quad: QuadMesh = icon.mesh as QuadMesh
	var mat: StandardMaterial3D = quad.material as StandardMaterial3D
	_check(mat != null and mat.albedo_color.is_equal_approx(XrayOverlay.BELT_KEY_COLOR),
		"belt-key icon is crimson over the authored key/glyph texture")
	_check(mat != null and mat.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED,
		"belt-key icon billboards")
	_check(mat != null and mat.no_depth_test, "belt-key icon reads through geometry")
	_check(is_equal_approx(icon.position.y, 1.0), "belt-key icon sits at hip height (+1.0 m)")
	XrayOverlay.set_belt_key_icon(guard, false)
	_check(not icon.visible, "belt-key icon hides when the key is gone")
	guard.queue_free()


func _test_guard_silhouette() -> void:
	var guard := Node3D.new()
	root.add_child(guard)
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	guard.add_child(mesh)
	XrayOverlay.set_guard_silhouette(guard, true)
	var sil: StandardMaterial3D = mesh.material_overlay as StandardMaterial3D
	if not _check(sil != null, "safe-room guard silhouette applies an overlay"):
		guard.queue_free()
		return
	_check(sil.albedo_color.is_equal_approx(XrayOverlay.GUARD_SILHOUETTE_COLOR),
		"silhouette keeps the authored emerald green")
	_check(sil.albedo_color.g > sil.albedo_color.r and sil.albedo_color.g > sil.albedo_color.b,
		"silhouette colour is green-dominant (safe-room readability)")
	_check(sil.no_depth_test and sil.cull_mode == BaseMaterial3D.CULL_DISABLED,
		"silhouette reads through walls on both faces")
	XrayOverlay.set_guard_silhouette(guard, false)
	_check(mesh.material_overlay == null and not mesh.has_meta("_xray_sil_on"),
		"silhouette disable restores the mesh cleanly")
	guard.queue_free()
