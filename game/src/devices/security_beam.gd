extends Area3D
## Authored security light beam (BP_Detector_LightBeam_C).
##
## Geometry comes from devices_runtime.json: BeamLength is the authored cooked
## centimetre clear span, emitted as a capsule along the detector's authored
## actor-local +Z with the authored 0.10 m radius. (The static SM_LightBeam
## card is authored with a 90 deg component yaw; the merged level record's
## basis **column 2** is that same actor-local +Z beam direction, and the
## loader rotates the card's 0.10 m local X onto it, so card and capsule point
## the same way. The pre-P0a code scaled column 0 instead and drew every card
## 90 deg across the beam.)
## Trigger/reset timings and the radius come from
## family_defaults.light_beam.metric; per-instance BaseRotation is applied
## to the component pivot, never to the actor transform.
##
## Visual ownership: the level loader now spawns the authored additive
## SM_LightBeam card per detector (group "lightbeam_cards"). When the device
## layer can pair one of those cards with this detector it calls
## adopt_beam_card(): the card becomes the single visual and follows power
## state; the cheap stand-in cylinder is only used when no authored card
## exists (other maps/tests).
##
## The beam is repeatable: a continuous intrusion re-fires after
## trigger_seconds + reset_seconds. The authoritative test is the distance
## between the beam axis and the thief's authored body segment (feet -> 1.78 m
## standing / 1.0 m crouched), so a 7.748 m beam rejects a body at 7.9 m while
## still crossing a standing body at 1.75 m. The Area3D capsule is kept for
## proximity/wake-up parity and ignores every body that is not the player.

signal beam_triggered(source: Node)
signal power_state_changed(on: bool)

const Geometry := preload("res://src/devices/device_geometry.gd")
const BEAM_SHADER: Shader = preload("res://src/core/tat_beam.gdshader")
const CUE_TRIP: String = "lightbeam_trip"
## UE-AUDIO: sustained beam hum (LOOP_CUES pin Play_Obj_LightBeam_Beam_Loop).
const CUE_HUM: String = "lightbeam_hum"
## Authored centre line is 0.015 m thick (MI_LightBeam_SM Center Line
## Thickness), so the fallback cylinder's radius is half of it. The authored
## card core mesh is 0.014 m across.
const VISUAL_RADIUS_M: float = 0.0075

var device_id: String = ""
var family: String = "light_beam"
var params: Dictionary = {}
var beam_length_m: float = 10.0
var beam_radius_m: float = 0.1
var trigger_seconds: float = 0.5
var reset_seconds: float = 0.2
var base_rotation_deg: Vector2 = Vector2.ZERO
var player: Node3D = null
var action_targets: Array = []
var actions_fired: int = 0
var awake: bool = true
var alive: bool = true
var power_source: Node = null
var power_required: bool = false
var _powered: bool = true
var _pivot: Node3D = null
var _shape_node: CollisionShape3D = null
var _visual: MeshInstance3D = null
## Authored loader card adopted as the single visual (null when absent).
var _card: Node3D = null
var _card_base_basis: Basis = Basis.IDENTITY
var _dwell: float = 0.0
var _cooldown: float = 0.0
var _inside: bool = false
var _built: bool = false
## Last in-tree hum position/handle state, so _exit_tree can stop the loop
## without querying global_position while the node is leaving the tree.
var _hum_pos: Vector3 = Vector3.ZERO
var _hum_active: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("devices")
	add_to_group("device_detector")
	_build()


## Port-only: _exit_tree() Godot tree lifecycle glue; no shipped counterpart
func _exit_tree() -> void:
	# No global_position query here: it is unreliable while leaving the tree.
	# Stop through the cached hum handle position instead (no-op if silent).
	if AudioManager != null and AudioManager.has_method("stop_cue") and _hum_active:
		AudioManager.call("stop_cue", CUE_HUM, _hum_pos)
		_hum_active = false


## Beam orientation (audit-20261207): SM_LightBeam authors RelativeRotation.Yaw = 90, so record
## basis col2 is the beam direction and scale slot 2 the authored span; the card local X rotates
## onto col2. Sourceless require=true beams (GH _17/_18/_20) default unpowered and render dark until
## a live source powers them.
## Steam: BP_Detector_LightBeam_C
## (extracted/json/Gameplay/Traps/Detectors/LightBeam/BP_Detector_LightBeam.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "light_beam"))
	params = rec.get("params", {}) as Dictionary if rec.get("params", {}) is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	beam_radius_m = float(metric.get("radius_m", 0.1))
	trigger_seconds = float(metric.get("trigger_seconds", 0.5))
	reset_seconds = float(metric.get("reset_seconds", 0.2))
	if params.has("BeamLength"):
		# Authored UE centimetres.
		beam_length_m = maxf(
			float(params.get("BeamLength", 0.0)) * Geometry.CM_TO_M,
			beam_radius_m * 2.0,
		)
	else:
		# family_defaults.metric.beam_length_default_m is already metres.
		beam_length_m = maxf(float(metric.get("beam_length_default_m", 10.0)), beam_radius_m * 2.0)
	var br_v: Variant = params.get("BaseRotation", null)
	if br_v is Dictionary:
		var br: Dictionary = br_v as Dictionary
		base_rotation_deg = Vector2(float(br.get("X", 0.0)), float(br.get("Y", 0.0)))
	var pv: Variant = rec.get("power", {})
	var power: Dictionary = pv as Dictionary if pv is Dictionary else {}
	var req_v: Variant = power.get("require", null)
	# Wave-3 power policy (H4-F1): ONLY an explicit require=true gates;
	# require=null is ungated. Alarm/noise CDOs author no require flag
	# (census: 181 alarm + 136 noise null-require records), detector CDOs
	# author true, turret/vault author false. See
	# tests/test_devices_power_defaults.gd.
	power_required = bool(req_v) if req_v is bool else false
	var src_v: Variant = power.get("source", null)
	# H2-1 data gap (#415, re-validation 06-126): guildhall foyer beams
	# _17/_18/_20 author require=true with NO _powerSource in extracted
	# Guildhall_Gameplay (working beams serialize _powerSource ->
	# BP_PowerSupply_Wall_C_*). No source id is invented here; authored
	# require=true semantics keep them dark (fail-closed) until a live
	# source powers them — the consumer side is authored-correct, the
	# defect is the missing wiring data. Pinned in
	# tests/test_devices_power_defaults.gd (06-137).
	if power_required and (src_v == null or str(src_v) == ""):
		_powered = false
	if _built:
		_apply_geometry()
	else:
		_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true
	collision_layer = 0
	collision_mask = 2 # player only; non-player bodies are ignored by design
	monitoring = awake
	monitorable = false
	_pivot = Node3D.new()
	_pivot.name = "BeamPivot"
	_pivot.basis = Basis(
		Vector3.UP,
		deg_to_rad(base_rotation_deg.y),
	) * Basis(Vector3.BACK, deg_to_rad(base_rotation_deg.x))
	add_child(_pivot)

	# 06-130: the capsule mirrors the authored UE Capsule_GEN_VARIABLE
	# (CapsuleRadius=10cm) but is scaffolding — tick() detection is the
	# analytic segment test in _player_in_beam, never this shape. Kept
	# built (monitoring=false, monitorable=false, mask player-only) for
	# proximity parity; test_beam_geometry.gd pins its authored placement.
	_shape_node = CollisionShape3D.new()
	_shape_node.name = "BeamShape"
	_shape_node.disabled = true
	var cap := CapsuleShape3D.new()
	cap.radius = beam_radius_m
	cap.height = maxf(beam_length_m, beam_radius_m * 2.0)
	_shape_node.shape = cap
	_shape_node.position = Vector3(0.0, 0.0, beam_length_m * 0.5)
	_shape_node.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_pivot.add_child(_shape_node)

	# Additive authored-material stand-in for the authored UE beam card, used
	# only when no authored card was adopted. The values are MI_LightBeam_SM's
	# authored centre-line/fake-glow/fade row; the cylinder's axis is local Y,
	# so radial_axis=1 keeps the 1.5 cm centre line on the shaft.
	var cyl := CylinderMesh.new()
	cyl.height = beam_length_m
	cyl.top_radius = VISUAL_RADIUS_M
	cyl.bottom_radius = VISUAL_RADIUS_M
	cyl.radial_segments = 6
	cyl.rings = 1
	var mat := ShaderMaterial.new()
	mat.shader = BEAM_SHADER
	mat.set_shader_parameter("beam_color", Color(5.0, 4.3813, 3.5156, 0.5))
	mat.set_shader_parameter("emissive_multiplier", 3.0)
	mat.set_shader_parameter("center_line_thickness", 0.015)
	mat.set_shader_parameter("center_line_opacity", 0.5)
	mat.set_shader_parameter("fake_glow_opacity", 0.06)
	mat.set_shader_parameter("fake_glow_center_width", 0.085)
	mat.set_shader_parameter("fade_distance", 25.0)
	mat.set_shader_parameter("radial_axis", 1)
	_visual = MeshInstance3D.new()
	_visual.name = "BeamVisual"
	_visual.mesh = cyl
	_visual.material_override = mat
	_visual.position = Vector3(0.0, 0.0, beam_length_m * 0.5)
	_visual.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pivot.add_child(_visual)
	_apply_geometry()


## Port-only: _apply_geometry() Godot state-application glue; no shipped UFunction cou
func _apply_geometry() -> void:
	if _pivot == null or _shape_node == null:
		return
	_pivot.basis = Basis(
		Vector3.UP,
		deg_to_rad(base_rotation_deg.y),
	) * Basis(Vector3.BACK, deg_to_rad(base_rotation_deg.x))
	var cap: CapsuleShape3D = _shape_node.shape as CapsuleShape3D
	if cap != null:
		cap.radius = beam_radius_m
		cap.height = maxf(beam_length_m, beam_radius_m * 2.0)
	_shape_node.position = Vector3(0.0, 0.0, beam_length_m * 0.5)
	_shape_node.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	if _visual != null and _visual.mesh is CylinderMesh:
		var cyl: CylinderMesh = _visual.mesh as CylinderMesh
		cyl.height = beam_length_m
		_visual.position = Vector3(0.0, 0.0, beam_length_m * 0.5)
		_visual.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_sync_card()
	_update_visual()


## Adopt an authored loader SM_LightBeam card as this detector's only visual.
## The card record is authored unrotated for BaseRotation, so apply the same
## pivot rotation the beam uses: card_world = A*pivot * A^-1 * card_basis.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func adopt_beam_card(card: Node3D) -> void:
	if card == null or not is_instance_valid(card):
		return
	if _card != null and is_instance_valid(_card) and _card != card:
		release_beam_card()
	_card = card
	_card_base_basis = card.global_transform.basis
	_sync_card()
	_update_visual()


## Drop the adopted card and restore its authored transform/visibility.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func release_beam_card() -> void:
	if _card != null and is_instance_valid(_card):
		_card.global_transform = Transform3D(_card_base_basis, _card.global_transform.origin)
		_card.visible = true
	_card = null
	_card_base_basis = Basis.IDENTITY
	_update_visual()


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func has_beam_card() -> bool:
	return _card != null and is_instance_valid(_card)


func _sync_card() -> void:
	if _card == null or not is_instance_valid(_card) or _pivot == null:
		return
	if not _card.is_inside_tree() or not is_inside_tree():
		return
	var actor_basis: Basis = global_transform.basis
	var actor_inv: Basis = actor_basis.inverse()
	var rotated: Basis = _pivot.global_transform.basis * actor_inv * _card_base_basis
	_card.global_transform = Transform3D(rotated, _card.global_transform.origin)


## Exactly one visual: the authored card when adopted, else the cheap stand-in
## cylinder. Both follow power; only the stand-in is distance-culled with the
## device (the authored card is level geometry and stays visible at range).
## Port-only: _update_visual() port per-frame update glue; no shipped counterpart verified
func _update_visual() -> void:
	_sync_hum_loop()
	var dark: bool = (not alive) or (power_required and not _powered)
	if _visual != null:
		_visual.visible = awake and not dark and not has_beam_card()
	if _card != null and is_instance_valid(_card):
		_card.visible = not dark


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_player(p: Node3D) -> void:
	player = p


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_action_targets(targets: Array) -> void:
	action_targets = targets


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_power_source(src: Node) -> void:
	# Detach the old source first: on a detached/null path a require=true
	# device FAILS CLOSED (sourceless beam stays dark). Ungated
	# (require=false) devices stay live. Mirror of pressure_plate.gd.
	var old: Node = power_source
	if old != null and is_instance_valid(old) and old.has_signal("powered"):
		var cb := Callable(self, "_on_power_changed")
		if old.is_connected("powered", cb):
			old.disconnect("powered", cb)
	power_source = src
	if src != null and src.has_signal("powered"):
		if not src.is_connected("powered", Callable(self, "_on_power_changed")):
			src.connect("powered", Callable(self, "_on_power_changed"))
		_powered = bool(src.call("is_powered")) if src.has_method("is_powered") else true
	elif src != null:
		_powered = true
	else:
		_powered = not power_required
	_update_visual()


## Port-only: _on_power_changed() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_power_changed(on: bool) -> void:
	_powered = on
	power_state_changed.emit(on)
	if power_required and not on:
		_dwell = 0.0
		_inside = false
	_update_visual()


## Steam: BP_Detector_LightBeam_C
## (extracted/json/Gameplay/Traps/Detectors/LightBeam/BP_Detector_LightBeam.json)
func can_trigger() -> bool:
	return alive and awake and (not power_required or _powered)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value
	monitoring = value
	_update_visual()
	if not value:
		_dwell = 0.0
		_inside = false


## Steam: BP_Detector_LightBeam_C
## (extracted/json/Gameplay/Traps/Detectors/LightBeam/BP_Detector_LightBeam.json)
func tick(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if not can_trigger():
		_dwell = 0.0
		_inside = false
		return
	var target: Node3D = _resolve_player()
	if target == null:
		_dwell = 0.0
		_inside = false
		return
	_inside = _player_in_beam(target)
	if not _inside:
		_dwell = 0.0
		return
	if _cooldown > 0.0:
		return
	_dwell += delta
	if _dwell + 0.000001 >= maxf(trigger_seconds, 0.0):
		_dwell = 0.0
		_cooldown = reset_seconds
		_fire()


## Steam: BP_Detector_LightBeam_C
## (extracted/json/Gameplay/Traps/Detectors/LightBeam/BP_Detector_LightBeam.json)
func is_player_inside() -> bool:
	return _inside


## UE-AUDIO: the beam hum sounds exactly while the beam is live and powered
## (can_trigger()); it stops on power loss, awake-off, teardown and death.
func _sync_hum_loop() -> void:
	if AudioManager == null or not AudioManager.has_method("play_cue"):
		return
	# configure() runs before device_layer sets the transform/add_child, so
	# global_position is invalid pre-tree (engine ERROR + identity transform,
	# and the hum would start at the world origin). The sync resumes on the
	# in-tree _update_visual paths (_ready build, awake/power changes).
	if not is_inside_tree():
		return
	if can_trigger():
		_hum_pos = global_position
		_hum_active = true
		AudioManager.call("play_cue", CUE_HUM, _hum_pos)
	elif AudioManager.has_method("stop_cue"):
		if _hum_active:
			AudioManager.call("stop_cue", CUE_HUM, _hum_pos)
			_hum_active = false
		else:
			AudioManager.call("stop_cue", CUE_HUM, global_position)


## Port-only: _fire() port trigger-fire glue; shipped dispatch is UE delegate/BP
func _fire() -> void:
	actions_fired += 1
	beam_triggered.emit(self)
	for target_v: Variant in action_targets:
		if not (target_v is Node) or not is_instance_valid(target_v as Node):
			continue
		var target: Node = target_v as Node
		if target.has_method("activate_from"):
			target.call("activate_from", self)
		elif target.has_method("trigger_from"):
			target.call("trigger_from", self)
		elif target.has_method("activate"):
			target.call("activate")
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", CUE_TRIP, global_position)


## Port-only: _player_in_beam() port overlap/geometry predicate; shipped tests are UE
func _player_in_beam(target: Node3D) -> bool:
	if _pivot == null:
		return false
	var origin: Vector3 = _pivot.global_position
	# Authored beam axis: actor-local +Z (record col2), not actor-local +X.
	var dir: Vector3 = _pivot.global_transform.basis.z.normalized()
	if dir.length_squared() < 0.5:
		dir = Vector3.FORWARD
	var end: Vector3 = origin + dir * beam_length_m
	var body: PackedVector3Array = Geometry.body_segment(target)
	if body.size() < 2:
		return false
	return Geometry.segment_segment_distance(origin, end, body[0], body[1]) <= beam_radius_m


## Port-only: _resolve_player() port resolver glue; no shipped UFunction counterpart verified
func _resolve_player() -> Node3D:
	if player != null and is_instance_valid(player):
		return player
	if not is_inside_tree():
		return null
	var found: Node = get_tree().get_first_node_in_group("player")
	if found is Node3D:
		player = found as Node3D
		return player
	return null
