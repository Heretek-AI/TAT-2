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
## toggleable_lantern.gd (active material via get_active_material, hdr
## emission uniforms). Prompts: inherited PromptTurnOn/PromptTurnOff.
## 03-45: binds nearest SM_Sphere2Count to the generated wall sphere pos
## (-4.014, 42.737, 273.6975); attribution by proximity/scale only,
## runtime-probe confirmation still owed (03-45 TERMINAL leg).
var mission_ctrl: Node = null
var lit: bool = true
var _spot: SpotLight3D = null
var _spot_energy: float = 0.0
var _lamp_mi: MeshInstance3D = null
var _glass_was_emission: bool = false
var _glass_was_energy: float = 1.0
var _bound: bool = false
var _emissive_shape: GeometryInstance3D = null
var _glass_bind_ok: bool = false
var _glass_bind_miss: int = 0


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	_bind_authored_nodes()
	_apply_lit_state()


## Steam: BP_ToggleableWallLightA3_C
## (extracted/json/Art/Environment/Lights/Wall/BP_ToggleableWallLightA3.json)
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


## Steam: BP_ToggleableWallLightA3_C
## (extracted/json/Art/Environment/Lights/Wall/BP_ToggleableWallLightA3.json)
func interact(_actor: Node) -> void:
	lit = not lit
	_apply_lit_state()


func _bind_authored_nodes() -> void:
	if mission_ctrl == null:
		return
	# C3-3 (RE cycle3_guards_sky.md): _bound is set ONLY on a spot hit (end of
	# this func), mirroring den_candelabra_area.gd:111-112; glass/shape retry
	# per-section via _glass_bind_ok/_emissive_shape in _apply_lit_state. The
	# old pre-search `_bound = true` made a first miss permanently unbound.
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
	else:
		# 03-44: spot miss counted + warned, never silent partial toggle.
		_glass_bind_miss += 1
		push_warning("den_wall_light: authored spot not found near wall fixture")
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
	if _glass_bind_ok:
		pass # C3-3: lazy retry must not re-duplicate an already-bound glass.
	elif _lamp_mi != null and _lamp_mi.mesh.get_surface_count() > GLASS_SLOT:
		# Sprint Wave-3 W2 (audit 03 P2 twin): dual-path material handling
		# via get_active_material (lantern pattern), not Standard-only.
		var src: Material = _lamp_mi.get_active_material(GLASS_SLOT)
		if src is StandardMaterial3D:
			var smat: StandardMaterial3D = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			_glass_was_emission = smat.emission_enabled
			_glass_was_energy = smat.emission_energy_multiplier
			_lamp_mi.set_surface_override_material(GLASS_SLOT, smat)
			_glass_bind_ok = true
		elif src is ShaderMaterial:
			# 03-43: capture hdr_scale at bind (was default 1.0 restore).
			var sdup: ShaderMaterial = (src as ShaderMaterial).duplicate() as ShaderMaterial
			var has_hdr: bool = sdup.shader != null and sdup.shader.get_shader_uniform_list().any(
				func(u: Dictionary) -> bool: return str(u.get("name", "")) == "hdr_scale"
			)
			if has_hdr:
				var hdr_v: Variant = sdup.get_shader_parameter("hdr_scale")
				_glass_was_energy = float(hdr_v) if hdr_v is float or hdr_v is int else 1.0
				_lamp_mi.set_surface_override_material(GLASS_SLOT, sdup)
				_glass_bind_ok = true
			else:
				_glass_bind_miss += 1
				push_warning("den_wall_light: Shader glass lacks hdr_scale; bind missed")
		else:
			_glass_bind_miss += 1
			push_warning("den_wall_light: glass src null/unsupported; bind missed")
	else:
		_glass_bind_miss += 1
		push_warning(
			"den_wall_light: SM_LightSmD glass not found (mi=%s surfaces=%s)"
			% [_lamp_mi, _lamp_mi.mesh.get_surface_count() if _lamp_mi != null else -1]
		)
	# 03-45: authored emissive sphere bind, nearest-track mirroring desk.
	var shape_pos: Vector3 = Vector3(-4.014, 42.737, 273.6975)
	var shape_d: float = 0.5
	for node3: Node in mission_ctrl.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = node3 as GeometryInstance3D
		if gi == null or not str(gi.get_meta("ue_mesh", "")).contains("SM_Sphere2Count"):
			continue
		var d3: float = gi.global_position.distance_to(shape_pos)
		if d3 <= shape_d:
			shape_d = d3
			_emissive_shape = gi
	if _emissive_shape == null:
		push_warning("den_wall_light: no SM_Sphere2Count within 0.5 m of wall sphere pos")
	if _spot != null:
		_bound = true


## Port-only: _apply_lit_state() Godot state-application glue; no shipped UFunction co
func _apply_lit_state() -> void:
	if not _bound or not _glass_bind_ok or _emissive_shape == null:
		_bind_authored_nodes()
	if _emissive_shape != null and is_instance_valid(_emissive_shape):
		_emissive_shape.visible = lit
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
