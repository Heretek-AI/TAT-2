extends Area3D

const GLASS_SLOT := 2

## Thieves Den wall-light toggle (Sprint Wave-3 W2, audit 03 cluster 1).
##
## Authored fixture: BP_ToggleableWallLightA3_C_0 at (-4.6979, 42.665,
## 274.1127) in ThievesDen_Geo; its spot (-4.4817, 42.533, 273.9814)
## intensity 2.0 / radius 3.62 / cone 71.17 deg is built by the loader as
## permanent dressing. This Area owns the toggle: spot visibility + the
## SM_LightSmD glass emissive (slot per CDO EmissiveMaterialIndex), with
## the desk-lamp's dual-material handling mirrored from
## toggleable_lantern.gd (active material via get_active_material, hdr /

## emission uniforms). Prompts: inherited PromptTurnOn/PromptTurnOff.
var mission_ctrl: Node = null
var lit: bool = true
var _spot: SpotLight3D = null
var _spot_energy: float = 0.0
var _lamp_mi: MeshInstance3D = null
var _glass_was_emission: bool = false
var _glass_was_energy: float = 1.0
var _bound: bool = false


func _ready() -> void:
	_bind_authored_nodes()
	_apply_lit_state()


func get_interact_prompt() -> String:
	if lit:
		return (
			InputGlyphs
			.prompt(
				"interact",
				UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off"),
			)
		)
	return (
		InputGlyphs
		.prompt(
			"interact",
			UIStrings.st_upper("ST_Interactables", "PromptTurnOn", "Turn On"),
		)
	)


func interact(_actor: Node) -> void:
	lit = not lit
	_apply_lit_state()


func _bind_authored_nodes() -> void:
	if _bound or mission_ctrl == null:
		return
	_bound = true
	var spot_pos: Vector3 = Vector3(-4.4817, 42.533, 273.9814)
	var best_d: float = 0.6
	for node: Node in mission_ctrl.find_children("*", "SpotLight3D", true, false):
		var cand: SpotLight3D = node as SpotLight3D
		var d: float = cand.global_position.distance_to(spot_pos)
		if d <= best_d:
			best_d = d
			_spot = cand
	if _spot != null:
		_spot_energy = _spot.light_energy
	# Lamp glass: the SM_LightSmD instance at the wall fixture, slot 2.
	var lamp_pos: Vector3 = Vector3(-4.6979, 42.665, 274.1127)
	var lamp_d: float = 1.5
	for node2: Node in mission_ctrl.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node2 as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if not str(mi.get_meta("ue_mesh", "")).contains("SM_LightSmD"):
			continue
		var d2: float = mi.global_position.distance_to(lamp_pos)
		if d2 <= lamp_d:
			lamp_d = d2
			_lamp_mi = mi
	if _lamp_mi != null and _lamp_mi.mesh.get_surface_count() > GLASS_SLOT:
		# Sprint Wave-3 W2 (audit 03 P2 twin): dual-path material handling
		# via get_active_material (lantern pattern), not Standard-only.
		var src: Material = _lamp_mi.get_active_material(GLASS_SLOT)
		if src != null:
			var dup: Material = src.duplicate()
			if dup is StandardMaterial3D:
				var smat: StandardMaterial3D = dup as StandardMaterial3D
				_glass_was_emission = smat.emission_enabled
				_glass_was_energy = smat.emission_energy_multiplier
			_lamp_mi.set_surface_override_material(GLASS_SLOT, dup)


func _apply_lit_state() -> void:
	if _spot != null and is_instance_valid(_spot):
		_spot.visible = lit
		if lit:
			_spot.light_energy = _spot_energy
	if _lamp_mi != null and is_instance_valid(_lamp_mi):
		var mat: Material = _lamp_mi.get_surface_override_material(GLASS_SLOT)
		if mat is StandardMaterial3D:
			var smat: StandardMaterial3D = mat as StandardMaterial3D
			smat.emission_enabled = lit and _glass_was_emission
			if lit:
				smat.emission_energy_multiplier = _glass_was_energy
		elif mat is ShaderMaterial:
			var shmat: ShaderMaterial = mat as ShaderMaterial
			if (
				shmat.shader != null
				and shmat.shader.get_shader_uniform_list().any(
					func(u: Dictionary) -> bool: return str(u.get("name", "")) == "hdr_scale"
				)
			):
				shmat.set_shader_parameter("hdr_scale", _glass_was_energy if lit else 0.0)
