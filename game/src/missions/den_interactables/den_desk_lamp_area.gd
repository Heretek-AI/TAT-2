extends Area3D

## Thieves Den map-table desk lamp -> authored BP_ToggleableDeskLightA3 toggle.
##
## Ground truth (extracted CDO + generated ThievesDen_Geo):
##   * Actor BP_ToggleableDeskLightA3_C_0 at (4.1309, 41.1128, 267.502),
##     superclass BP_ToggleableLight_Base -> TATInteractableToggle.
##   * Fixture SM_FixtureDeskA + lamp SM_LightSmD (slot 2 =
##     MI_LightSmGlassA_Gold) + hidden SM_Sphere2Count emissive shape.
##   * Prompts: authored ST_Interactables PromptTurnOn/PromptTurnOff.
## The level already spawns the fixture, lamp mesh and spot; this Area3D only
## owns the toggle state and drives those existing nodes (no duplicates).
var mission_ctrl: Node = null
var lit: bool = true
var _spot: SpotLight3D = null
var _spot_energy: float = 2.0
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


## Steam: BP_ToggleableDeskLightA3_C
## (extracted/json/Art/Environment/Lights/Table/BP_ToggleableDeskLightA3.json)
func get_interact_prompt() -> String:
	if lit:
		return InputGlyphs.prompt(
			"interact",
			UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off"),
		)
	return InputGlyphs.prompt(
		"interact",
		UIStrings.st_upper("ST_Interactables", "PromptTurnOn", "Turn On"),
	)


## Steam: BP_ToggleableDeskLightA3_C
## (extracted/json/Art/Environment/Lights/Table/BP_ToggleableDeskLightA3.json)
func interact(_actor: Node) -> void:
	lit = not lit
	_apply_lit_state()


func _bind_authored_nodes() -> void:
	if mission_ctrl == null:
		return
	# C3-4 (RE cycle3_guards_sky.md): _bound is set ONLY on a spot hit (end of
	# this func), mirroring den_candelabra_area.gd:111-112; glass/shape retry
	# per-section via _glass_bind_ok/_emissive_shape in _apply_lit_state. The
	# old pre-search `_bound = true` made a first miss permanently unbound.
	# Desk spot: same authored position the KF10 aim pass uses.
	var spot_pos: Vector3 = Vector3(3.6446, 41.803, 267.8289)
	var best_d: float = 0.35
	for node: Node in mission_ctrl.find_children("*", "SpotLight3D", true, false):
		var cand: SpotLight3D = node as SpotLight3D
		var d: float = cand.global_position.distance_to(spot_pos)
		if d <= best_d:
			best_d = d
			_spot = cand
	if _spot != null:
		_spot_energy = _spot.light_energy
	# Lamp glass: the SM_LightSmD instance at the fixture, slot 2 (gold glass).
	var lamp_pos: Vector3 = Vector3(4.011, 41.7004, 267.5435)
	var lamp_d: float = 1.2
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
	# Sprint Wave-3 W2 (audit 03 P2): dual-path material handling via
	# get_active_material (toggleable_lantern pattern). The old code only
	# duplicated StandardMaterial3D sources; a ShaderMaterial glass was
	# silently non-toggleable (bind miss counted below, never silent).
	if _glass_bind_ok:
		pass # C3-4: lazy retry must not re-duplicate an already-bound glass.
	elif _lamp_mi != null and _lamp_mi.mesh.get_surface_count() > 2:
		var src: Material = _lamp_mi.get_active_material(2)
		if src is StandardMaterial3D:
			var dup: StandardMaterial3D = (src as StandardMaterial3D).duplicate() as StandardMaterial3D
			_glass_was_emission = dup.emission_enabled
			_glass_was_energy = dup.emission_energy_multiplier
			_lamp_mi.set_surface_override_material(2, dup)
			_glass_bind_ok = true
		elif src is ShaderMaterial:
			var sdup: ShaderMaterial = (src as ShaderMaterial).duplicate() as ShaderMaterial
			# 03-49: bind_ok only when hdr_scale uniform really exists.
			var has_hdr: bool = sdup.shader != null and sdup.shader.get_shader_uniform_list().any(
				func(u: Dictionary) -> bool: return str(u.get("name", "")) == "hdr_scale"
			)
			if has_hdr:
				var hdr_v: Variant = sdup.get_shader_parameter("hdr_scale")
				_glass_was_energy = float(hdr_v) if hdr_v is float or hdr_v is int else 1.0
				_lamp_mi.set_surface_override_material(2, sdup)
				_glass_bind_ok = true
			else:
				_glass_bind_miss += 1
				push_warning("den_desk_lamp: Shader glass lacks hdr_scale uniform; bind missed")
		else:
			# 03-48: src null/unsupported counted + warned, never silent.
			_glass_bind_miss += 1
			push_warning("den_desk_lamp: glass src null/unsupported; bind missed")
	else:
		# 03-48: _lamp_mi miss / surface_count<=2 previously silent.
		_glass_bind_miss += 1
		push_warning(
			"den_desk_lamp: SM_LightSmD glass not found (mi=%s surfaces=%s)"
			% [_lamp_mi, _lamp_mi.mesh.get_surface_count() if _lamp_mi != null else -1]
		)
	# Authored hidden emissive shape (SM_Sphere2Count at
	# (3.5712, 41.7255, 267.6955), EnableEmisShape in CDO): the loader keeps
	# it in the hidden batch; own its visibility with `lit`.
	var shape_pos: Vector3 = Vector3(3.5712, 41.7255, 267.6955)
	# 03-50: nearest-track (no break on first) like sibling loops above.
	var shape_d: float = 0.5
	for node3: Node in mission_ctrl.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = node3 as GeometryInstance3D
		if gi == null:
			continue
		if not str(gi.get_meta("ue_mesh", "")).contains("SM_Sphere2Count"):
			continue
		var d3: float = gi.global_position.distance_to(shape_pos)
		if d3 <= shape_d:
			shape_d = d3
			_emissive_shape = gi
	if _emissive_shape == null:
		push_warning("den_desk_lamp: no SM_Sphere2Count within 0.5 m of desk sphere pos")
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
		var mat: Material = _lamp_mi.get_surface_override_material(2)
		if mat is StandardMaterial3D:
			var smat: StandardMaterial3D = mat as StandardMaterial3D
			smat.emission_enabled = lit and _glass_was_emission
			if lit:
				smat.emission_energy_multiplier = _glass_was_energy
		elif mat is ShaderMaterial:
			var shmat: ShaderMaterial = mat as ShaderMaterial
			if (shmat.shader != null
					and shmat.shader.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return str(u.get("name", "")) == "hdr_scale")):
				shmat.set_shader_parameter("hdr_scale", _glass_was_energy if lit else 0.0)
