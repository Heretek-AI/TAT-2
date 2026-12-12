extends Area3D
## Authored pressure plate (BP_Detector_PressurePlate_C).
##
## The authored overlap sphere is 45 cm and the authored shape is a 45x45x3 cm
## plate (family_defaults.pressure_plate.metric). Trigger is 1.5 s, reset 0.2 s;
## a crossing applies the authored 10 Physical damage once and fires the
## authored TrapActionsToTrigger graph. Leaving the plate is required before the
## next crossing can re-fire, so standing still does not tick damage.

signal plate_triggered(source: Node)
signal power_state_changed(on: bool)

const Geometry := preload("res://src/devices/device_geometry.gd")
const CUE_TRIGGER: String = "jawtrap"
## Lane C1 (#337, KF090): visible dark metallic frame (0.92 x 0.04 x 0.92 m)
## + raised crimson floor pad (0.82 x 0.05 x 0.82 m) matching
## plate_extent_cm = [45.0, 45.0, 3.0]. The pad depresses -0.025 m (0.2 s)
## and brightens on trigger. Area3D trigger geometry is untouched.
const FRAME_SIZE := Vector3(0.92, 0.04, 0.92)
const PAD_SIZE := Vector3(0.82, 0.05, 0.82)
const PAD_COLOR := Color(0.76, 0.12, 0.12)
const PAD_HOT_COLOR := Color(1.0, 0.24, 0.18)
const PAD_PRESS_DEPTH := 0.025
const PAD_PRESS_SECONDS := 0.2

var _frame: MeshInstance3D = null
var _pad: MeshInstance3D = null
var _pad_mat: StandardMaterial3D = null
var _pad_base_y: float = 0.065
var device_id: String = ""
var family: String = "pressure_plate"
var params: Dictionary = {}
var radius_m: float = 0.45
var trigger_seconds: float = 1.5
var reset_seconds: float = 0.2
var damage_amount: float = 10.0
var damage_type: String = "DamageType.Physical"
## Authored hearing stimulus
## (family_defaults.pressure_plate.hearing_stim, AI.Stim.Hearing.Tool.JawTrapTrigger
## 10 m Heavy). A jaw trap snapping on the player is audible to guards; the
## plate used to fire the damage graph in silence.
var hearing_stim_tag: String = ""
var hearing_stim_range_m: float = 10.0
var player: Node3D = null
var action_targets: Array = []
var actions_fired: int = 0
var damage_applied: int = 0
var awake: bool = true
var alive: bool = true
var power_source: Node = null
var power_required: bool = false
var _powered: bool = true
var _shape_node: CollisionShape3D = null
var _dwell: float = 0.0
var _cooldown: float = 0.0
var _inside: bool = false
var _needs_exit: bool = false
var _built: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("devices")
	add_to_group("device_detector")
	_build()


## Steam: BP_Detector_PressurePlate_C
## (extracted/json/Gameplay/Traps/Detectors/PressurePlate/BP_Detector_PressurePlate.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "pressure_plate"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	radius_m = float(metric.get("overlap_radius_m", 0.45))
	trigger_seconds = float(metric.get("trigger_seconds", 1.5))
	reset_seconds = float(metric.get("reset_seconds", 0.2))
	var damage: Dictionary = metric.get("damage", {}) as Dictionary
	damage_amount = float(damage.get("amount", 10.0))
	damage_type = str(damage.get("type", "DamageType.Physical"))
	var stim_v: Variant = defaults.get("hearing_stim", {})
	if stim_v is Dictionary:
		var stim: Dictionary = stim_v as Dictionary
		hearing_stim_tag = str(stim.get("tag", ""))
		hearing_stim_range_m = float(stim.get("max_range_cm", 1000.0)) / 100.0
	var power_v: Variant = rec.get("power", {})
	var power: Dictionary = power_v as Dictionary if power_v is Dictionary else {}
	var req_v: Variant = power.get("require", null)
	# Wave-3 power policy (H4-F1): ONLY an explicit require=true gates;
	# require=null is ungated. Alarm/noise CDOs author no require flag
	# (census: 181 alarm + 136 noise null-require records), detector CDOs
	# author true, turret/vault author false. See
	# tests/test_devices_power_defaults.gd.
	power_required = bool(req_v) if req_v is bool else false
	var src_v2: Variant = power.get("source", null)
	# C8 (audit3_devices.md §6 P1, mirror of security_beam H2-1): plates author
	# require=true census-wide; the ONE sourceless placement
	# (OldManor_PickUps:..._C_0, 1/581) must fail CLOSED like the 3 foyer
	# beams, never fail open with _powered=true (it damaged + stimmed with no
	# source). No source id is invented; a live source powers it later.
	if power_required and (src_v2 == null or str(src_v2) == ""):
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
	collision_mask = 2
	monitoring = awake
	monitorable = false
	_shape_node = CollisionShape3D.new()
	_shape_node.name = "PlateShape"
	var sphere := SphereShape3D.new()
	sphere.radius = radius_m
	_shape_node.shape = sphere
	add_child(_shape_node)
	_build_meshes()
	_apply_geometry()


## Port-only: _apply_geometry() Godot state-application glue; no shipped UFunction cou
func _apply_geometry() -> void:
	if _shape_node == null:
		return
	var sphere: SphereShape3D = _shape_node.shape as SphereShape3D
	if sphere != null:
		sphere.radius = radius_m


## Port-only: _build_meshes() Godot node/visual construction glue; shipped build is UE actor data
func _build_meshes() -> void:
	if _frame != null:
		return
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color(0.16, 0.16, 0.18)
	frame_mat.metallic = 0.9
	frame_mat.roughness = 0.4
	_frame = MeshInstance3D.new()
	_frame.name = "PlateFrame"
	var frame_box := BoxMesh.new()
	frame_box.size = FRAME_SIZE
	frame_box.material = frame_mat
	_frame.mesh = frame_box
	_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_frame)
	_frame.position = Vector3(0.0, FRAME_SIZE.y * 0.5, 0.0)
	_pad_mat = StandardMaterial3D.new()
	_pad_mat.albedo_color = PAD_COLOR
	_pad_mat.emission_enabled = true
	_pad_mat.emission = PAD_COLOR
	_pad_mat.emission_energy_multiplier = 0.35
	_pad = MeshInstance3D.new()
	_pad.name = "PlatePad"
	var pad_box := BoxMesh.new()
	pad_box.size = PAD_SIZE
	pad_box.material = _pad_mat
	_pad.mesh = pad_box
	_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_pad)
	_pad_base_y = FRAME_SIZE.y + PAD_SIZE.y * 0.5
	_pad.position = Vector3(0.0, _pad_base_y, 0.0)


## Port-only: _press_pad() port pad-animation glue; shipped motion is BP timeline/components
func _press_pad() -> void:
	if _pad == null:
		return
	_pad.position.y = _pad_base_y - PAD_PRESS_DEPTH
	if _pad_mat != null:
		_pad_mat.albedo_color = PAD_HOT_COLOR
		_pad_mat.emission = PAD_HOT_COLOR
		_pad_mat.emission_energy_multiplier = 1.2
	if not is_inside_tree():
		return
	# INF-M04: bind the pad tween to the plate node so a freed plate cannot
	# leave a SceneTree-owned tween writing into freed nodes.
	var tw: Tween = create_tween()
	tw.tween_interval(maxf(reset_seconds, 0.05))
	tw.tween_property(_pad, "position:y", _pad_base_y, PAD_PRESS_SECONDS)
	tw.tween_callback(_restore_pad)


## Port-only: _restore_pad() port pad-animation glue; shipped motion is BP timeline/components
func _restore_pad() -> void:
	if _pad != null and is_instance_valid(_pad):
		_pad.position.y = _pad_base_y
	if _pad_mat != null:
		_pad_mat.albedo_color = PAD_COLOR
		_pad_mat.emission = PAD_COLOR
		_pad_mat.emission_energy_multiplier = 0.35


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
	# device FAILS CLOSED (the OldManor sourceless placement fires nothing
	# with no source). Ungated (require=false) devices stay live.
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
		# Detach: no source means no power for a gated device. A
		# require=true plate with its source removed still fails CLOSED;
		# an ungated (require=false) plate stays live.
		_powered = not power_required


## Port-only: _on_power_changed() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_power_changed(on: bool) -> void:
	_powered = on
	power_state_changed.emit(on)
	if power_required and not on:
		_dwell = 0.0
		_inside = false


## Steam: BP_Detector_PressurePlate_C
## (extracted/json/Gameplay/Traps/Detectors/PressurePlate/BP_Detector_PressurePlate.json)
func can_trigger() -> bool:
	return alive and awake and (not power_required or _powered)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value
	monitoring = value
	if not value:
		_dwell = 0.0
		_inside = false


## Steam: BP_Detector_PressurePlate_C
## (extracted/json/Gameplay/Traps/Detectors/PressurePlate/BP_Detector_PressurePlate.json)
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
	_inside = _player_on_plate(target)
	if not _inside:
		_dwell = 0.0
		_needs_exit = false
		return
	if _needs_exit:
		# The authored reset is a re-arm; a body that never left the plate is
		# the same crossing and must not take damage again.
		return
	if _cooldown > 0.0:
		return
	_dwell += delta
	if _dwell + 0.000001 >= maxf(trigger_seconds, 0.0):
		_dwell = 0.0
		_cooldown = reset_seconds
		_needs_exit = true
		_fire(target)


## Steam: BP_Detector_PressurePlate_C
## (extracted/json/Gameplay/Traps/Detectors/PressurePlate/BP_Detector_PressurePlate.json)
func is_player_inside() -> bool:
	return _inside


func _fire(target: Node3D) -> void:
	actions_fired += 1
	plate_triggered.emit(self)
	_press_pad()
	if damage_amount > 0.0 and target.has_method("take_damage"):
		target.call("take_damage", damage_amount)
		damage_applied += 1
	# Authored JawTrapTrigger stim (10 m, Heavy, inner 0.5 / outer 1.5 m): the
	# tag is the authored row, so HearingData resolves it directly and the
	# emitter loudness is only the legacy-path mirror.
	if hearing_stim_tag != "":
		NoiseBus.emit_noise(global_position, hearing_stim_range_m, self, hearing_stim_tag)
	for target_v: Variant in action_targets:
		if not (target_v is Node) or not is_instance_valid(target_v as Node):
			continue
		var action: Node = target_v as Node
		if action.has_method("activate_from"):
			action.call("activate_from", self)
		elif action.has_method("trigger_from"):
			action.call("trigger_from", self)
		elif action.has_method("activate"):
			action.call("activate")
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", CUE_TRIGGER, global_position)


## Port-only: _player_on_plate() port overlap/geometry predicate; shipped tests are UE
func _player_on_plate(target: Node3D) -> bool:
	var body: PackedVector3Array = Geometry.body_segment(target)
	if body.size() < 2:
		return false
	return Geometry.point_segment_distance(global_position, body[0], body[1]) <= radius_m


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
