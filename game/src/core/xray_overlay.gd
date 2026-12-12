class_name XrayOverlay
extends RefCounted
## OSEXray overlay (C2). The authored TATXrayComponent materials and draw
## distances are the source of truth:
##   MI_XrayGuard  Color 0.1094/0/0.0044, Fresnel Highlight 5/0/0, 2500 cm
##   MI_XrayLoot   Color 1/0.4514/0,     Fresnel Highlight 1/0.5775/0, 2000 cm
##   MI_XrayClue   Color 0/0.9583/0.0319, Fresnel Highlight 0.0076/1/0.1571, 1500 cm
##   MI_XrayPlayer 0.5677 grey, no max distance
## Traps/turrets/cameras use MI_XrayGuard (1800-2500 cm).
## Applied as material_overlay with depth test disabled: the real PBR pass is
## untouched and the silhouette reads through walls.
##
## H-H21: the values below are the authored LINEAR colours (guard highlight is
## HDR Color(5, 0, 0)). The shader declares neither uniform with `source_color`,
## so they are not sRGB-decoded twice; category switches while the highlight is
## already on swap the overlay instead of being ignored.

const XRAY_SHADER := preload("res://src/core/tat_xray.gdshader")
const CATEGORIES: Dictionary = {
	"guard": {
		"color": Color(0.1094, 0.0, 0.0044, 1.0),
		"highlight": Color(5.0, 0.0, 0.0, 1.0),
		"max_distance": 25.0,
	},
	"loot": {
		"color": Color(1.0, 0.4514, 0.0, 1.0),
		"highlight": Color(1.0, 0.5775, 0.0, 1.0),
		"max_distance": 20.0,
	},
	"clue": {
		"color": Color(0.0, 0.9583, 0.0319, 1.0),
		"highlight": Color(0.0076, 1.0, 0.1571, 1.0),
		"max_distance": 15.0,
	},
	"player": {
		"color": Color(0.5677, 0.5677, 0.5677, 1.0),
		"highlight": Color(0.5677, 0.5677, 0.5677, 1.0),
		"max_distance": 0.0,
	},
}
## Lane C1 (#337, KF065/KF069): Vistara belt-key billboard + emerald guard
## silhouette. Additive only; the authored category materials above are
## untouched.
const BELT_KEY_COLOR := Color(0.98, 0.18, 0.22)
const BELT_KEY_TEXTURES: Array = [
	"res://assets/ue/Raw/Art/UI/Icons/Rewards/Misc/T_LootableKeys_SecretChestKey_Wide.png",
	"res://assets/ue/Raw/Art/UI/Icons/T_Glyph_MajorLoot.png",
]
const GUARD_SILHOUETTE_COLOR := Color(0.18, 0.95, 0.45, 0.45)

static var _materials: Dictionary = {}
static var _silhouette_mat: StandardMaterial3D = null


## Steam: MI_XrayGuard/MI_XrayLoot/MI_XrayClue/MI_XrayPlayer
## (extracted/json/Graphics/MI_Xray*.json)
static func material_for(category: String) -> ShaderMaterial:
	var key: String = category if CATEGORIES.has(category) else "loot"
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var spec: Dictionary = CATEGORIES[key] as Dictionary
	var mat := ShaderMaterial.new()
	mat.shader = XRAY_SHADER
	mat.set_shader_parameter("xray_color", spec["color"])
	mat.set_shader_parameter("xray_highlight", spec["highlight"])
	mat.set_shader_parameter("max_distance", float(spec["max_distance"]))
	mat.set_shader_parameter("fresnel_power", 5.0)
	mat.set_shader_parameter("fresnel_intensity", 1.0)
	mat.set_shader_parameter("base_alpha", 0.58)
	_materials[key] = mat
	return mat


## The reserved component interface: enabled + category.
## Port-only: port OSEXray material-overlay applier; shipped MI_Xray* materials are data
## (extracted/json/Graphics/)
static func set_xray_highlight(target: Node, enabled: bool, category: String = "") -> void:
	if target == null or not is_instance_valid(target):
		return
	var cat: String = category
	if cat == "":
		cat = str(target.get_meta("xray_category", "loot"))
	var meshes: Array = []
	if target is MeshInstance3D or target is MultiMeshInstance3D or target is GeometryInstance3D:
		meshes.append(target)
	for child: Node in target.find_children("*", "GeometryInstance3D", true, false):
		meshes.append(child)
	for mesh_var: Variant in meshes:
		if not (mesh_var is GeometryInstance3D):
			continue
		var gi: GeometryInstance3D = mesh_var as GeometryInstance3D
		if enabled:
			var want: ShaderMaterial = material_for(cat)
			if gi.has_meta("_xray_on") and bool(gi.get_meta("_xray_on")):
				# H-H21: an already-highlighted mesh must still honour a
				# category change (guard -> loot -> clue) while Thief Vision
				# stays on. Only the overlay swaps; the saved pre-xray overlay
				# stays the original so disable still restores it.
				if gi.material_overlay != want:
					gi.material_overlay = want
					gi.set_meta("_xray_category", cat)
				continue
			var base_overlay: Material = gi.material_overlay
			if gi.has_meta("_xray_sil_on") and bool(gi.get_meta("_xray_sil_on")):
				base_overlay = gi.get_meta("_xray_sil_prev_overlay", null) as Material
			gi.set_meta("_xray_prev_overlay", base_overlay)
			gi.set_meta("_xray_on", true)
			gi.set_meta("_xray_category", cat)
			gi.material_overlay = want
		else:
			if not gi.has_meta("_xray_on"):
				continue
			var restored: Material = gi.get_meta("_xray_prev_overlay", null) as Material
			if gi.has_meta("_xray_sil_on") and bool(gi.get_meta("_xray_sil_on")):
				gi.set_meta("_xray_sil_prev_overlay", restored)
				gi.material_overlay = _get_silhouette_mat()
			else:
				gi.material_overlay = restored
			gi.remove_meta("_xray_on")
			gi.remove_meta("_xray_prev_overlay")
			gi.remove_meta("_xray_category")


## Port-only: port OSEXray material-overlay applier; shipped MI_Xray* materials are data
## (extracted/json/Graphics/)
static func clear_static_caches() -> void:
	_materials.clear()
	_silhouette_mat = null


## Steam: MI_Xray* authored colours (extracted/json/Graphics/MI_XrayGuard.json etc.)
static func category_color(category: String) -> Color:
	var spec: Dictionary = CATEGORIES.get(category, CATEGORIES["loot"]) as Dictionary
	return spec["color"] as Color


## Lane C1 (KF065): floating crimson belt-key billboard at hip height (+1.0 m)
## on a guard carrying a key. Billboarded, depth-test disabled, render
## priority 12; tinted crimson over the authored key/glyph texture when one
## resolves, untextured crimson quad otherwise (never white).
## Port-only: port OSEXray material-overlay applier; shipped MI_Xray* materials are data
## (extracted/json/Graphics/)
static func set_belt_key_icon(target: Node, enabled: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	if not (target is Node3D):
		return
	var holder: Node3D = target as Node3D
	var icon: MeshInstance3D = holder.get_node_or_null("BeltKeyIcon") as MeshInstance3D
	if enabled:
		if icon == null:
			icon = MeshInstance3D.new()
			icon.name = "BeltKeyIcon"
			var quad := QuadMesh.new()
			quad.size = Vector2(0.34, 0.34)
			var mat := StandardMaterial3D.new()
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.no_depth_test = true
			mat.render_priority = 12
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = BELT_KEY_COLOR
			var tex: Texture2D = _belt_key_texture()
			if tex != null:
				mat.albedo_texture = tex
			quad.material = mat
			icon.mesh = quad
			icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(icon)
			icon.position = Vector3(0.0, 1.0, 0.0)
		icon.visible = true
	else:
		if icon != null:
			icon.visible = false


## Port-only: _belt_key_texture() port belt-icon texture lookup; no shipped counterpart
static func _belt_key_texture() -> Texture2D:
	for path: Variant in BELT_KEY_TEXTURES:
		var p: String = str(path)
		if ResourceLoader.exists(p):
			var tex: Variant = load(p)
			if tex is Texture2D:
				return tex as Texture2D
	return null


## Lane C1 (KF069): translucent emerald-green X-ray guard silhouette for
## occluded guards while the safe-room respawn window disperse-blocks
## (applied by mission_controller, never by Thief Vision).
## Applied as material_overlay with depth test disabled; previous overlays
## are restored on disable.
## Port-only: port OSEXray material-overlay applier; shipped MI_Xray* materials are data
## (extracted/json/Graphics/)
static func set_guard_silhouette(target: Node, enabled: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	var meshes: Array = []
	if target is GeometryInstance3D:
		meshes.append(target)
	for child: Node in (target as Node).find_children("*", "GeometryInstance3D", true, false):
		meshes.append(child)
	for mesh_var: Variant in meshes:
		if not (mesh_var is GeometryInstance3D):
			continue
		var gi: GeometryInstance3D = mesh_var as GeometryInstance3D
		if enabled:
			if gi.has_meta("_xray_sil_on") and bool(gi.get_meta("_xray_sil_on")):
				continue
			var base_overlay: Material = gi.material_overlay
			if gi.has_meta("_xray_on") and bool(gi.get_meta("_xray_on")):
				base_overlay = gi.get_meta("_xray_prev_overlay", null) as Material
			gi.set_meta("_xray_sil_prev_overlay", base_overlay)
			gi.set_meta("_xray_sil_on", true)
			if not (gi.has_meta("_xray_on") and bool(gi.get_meta("_xray_on"))):
				gi.material_overlay = _get_silhouette_mat()
		else:
			if not gi.has_meta("_xray_sil_on"):
				continue
			var restored: Material = gi.get_meta("_xray_sil_prev_overlay", null) as Material
			if not (gi.has_meta("_xray_on") and bool(gi.get_meta("_xray_on"))):
				gi.material_overlay = restored
			gi.remove_meta("_xray_sil_on")
			gi.remove_meta("_xray_sil_prev_overlay")


## Port-only: _get_silhouette_mat() port accessor/predicate glue; no shipped counterpart
static func _get_silhouette_mat() -> StandardMaterial3D:
	if _silhouette_mat != null:
		return _silhouette_mat
	_silhouette_mat = StandardMaterial3D.new()
	_silhouette_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_silhouette_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_silhouette_mat.albedo_color = GUARD_SILHOUETTE_COLOR
	_silhouette_mat.emission_enabled = true
	_silhouette_mat.emission = Color(0.18, 0.95, 0.45)
	_silhouette_mat.emission_energy_multiplier = 1.2
	_silhouette_mat.no_depth_test = true
	_silhouette_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _silhouette_mat
