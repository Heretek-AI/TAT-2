extends Node3D
## Goo pipe valve + Slithersap eruption (BP_GooPipe_C, B1 #278).
##
## 135 placed (90 guildhall, 45 old_manor). The static batch hides the valve
## bodies + cranks (`level_loader.is_movable_runtime_mesh`); this node builds
## them: `SM_GooValve_Body.glb` + crank `SM_GooValve_Valve.glb` at the authored
## `VALVE_OFFSET`. Opening the valve erupts 3-blob bursts every
## `spawn_interval_seconds` (2.5) until `auto_off_seconds` (7.0) closes it.
## Blobs fly the authored cone (45 deg, 2.5-6.0 m/s, gravity 9.8); each burst
## spawns one SlipPuddle (`puddle_radius_m` 2.0, 10 s KO) at the first blob
## floor impact (raycast hit, or a deterministic 1 m-below-origin fallback
## when no physics world exists, e.g. headless tests).

signal valve_changed(device_id: String, active: bool)

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const SlipPuddleScript := preload("res://src/interact/slip_puddle.gd")
const BODY_GLB := "res://assets/ue/Content/Art/Gameplay/GooValve/SM_GooValve_Body.glb"
const VALVE_GLB := "res://assets/ue/Content/Art/Gameplay/GooValve/SM_GooValve_Valve.glb"
const BODY_UE_MESH := "/Game/Art/Gameplay/GooValve/SM_GooValve_Body"
const VALVE_UE_MESH := "/Game/Art/Gameplay/GooValve/SM_GooValve_Valve"
const VALVE_OFFSET := Vector3(-0.297, 0.531, 0.357)
## Authored emitter (#369, BP_GooPipe `PuddleEmitterTransform` CDO):
## Unreal-local (0, 60, 53) cm yawed 90 deg about Unreal up -> Godot-local offset
## (0, 0.53, 0.60) m firing along local +Z. Blobs cone around that axis
## transformed by this node's authored basis, never world up.
const NOZZLE_OFFSET := Vector3(0.0, 0.53, 0.60)
const NOZZLE_AXIS_LOCAL := Vector3(0.0, 0.0, 1.0)
## Authored crank timeline is 1.0 s linear (0 -> 1 amount); one full turn
## of the crank mesh per timeline second while the valve erupts (#369).
const CRANK_ROTATE_SPEED_RAD_S: float = TAU
const FALLBACK_AUTO_OFF_SECONDS: float = 7.0
const FALLBACK_SPAWN_INTERVAL_SECONDS: float = 2.5
const FALLBACK_PARTICLE_COUNT: int = 3
const FALLBACK_CONE_DEG: float = 45.0
const FALLBACK_SPEED_MIN: float = 2.5
const FALLBACK_SPEED_MAX: float = 6.0
const GRAVITY: float = 9.8
const BLOB_RADIUS: float = 0.08
## Dome honesty (audit-20261207): shipped dressing is the TATPuddleCluster actor; the port does not
## instantiate it, so persistent domes stay unbuilt and blobs use the authored MagicSlime
## PuddleColor.
const BLOB_COLOR := Color(0.6035, 0.0943, 0.8177)

var device_id: String = ""
var family: String = "goo_pipe"
var params: Dictionary = {}

## #278: authored crank timeline length (`BP_GooPipe_C` CrankTimeline = 1.0 s,
## 0 -> 1 NormalizedCrankAmount). Drives one full wheel turn per timeline
## second; the constant below is only the fallback when the payload is absent.
const FALLBACK_CRANK_SECONDS: float = 1.0

var crank_seconds: float = FALLBACK_CRANK_SECONDS
var auto_off_seconds: float = FALLBACK_AUTO_OFF_SECONDS
var spawn_interval_seconds: float = FALLBACK_SPAWN_INTERVAL_SECONDS
var particle_count: int = FALLBACK_PARTICLE_COUNT
var trace_cone_deg: float = FALLBACK_CONE_DEG
var speed_min: float = FALLBACK_SPEED_MIN
var speed_max: float = FALLBACK_SPEED_MAX
var puddle_radius_m: float = 2.0
var player: Node3D = null
var action_targets: Array = []
var power_source: Node = null
var awake: bool = true
var alive: bool = true
var active: bool = false
var active_elapsed: float = 0.0
var burst_timer: float = 0.0
var bursts_fired: int = 0
var blobs_fired: int = 0
var puddles_spawned: int = 0
var _built: bool = false
var _valve: Node3D = null
var _blobs: Array = []
var _rng := RandomNumberGenerator.new()


## #278: `configure()` runs before the device is added to the tree, so a
## Node.get_node() on an absolute path errors ("outside the active scene tree").
## Resolve the GameData autoload through the scene tree instead.
## Port-only: GameData autoload resolver via Engine main loop (pre-tree configure per doc above);
## no shipped counterpart
static func _autoload(name: String) -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null(name)
	return null


## Steam: BP_GooPipe_C (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "goo_pipe"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var top: Dictionary = family_defaults.get("goo_pipe", {}) as Dictionary
	var metric: Dictionary = top.get("metric", {}) as Dictionary
	auto_off_seconds = _num(metric, top, "auto_off_seconds", FALLBACK_AUTO_OFF_SECONDS)
	# #278: prefer the authored TimelineComponent length over the fallback.
	crank_seconds = FALLBACK_CRANK_SECONDS
	var gd: Node = _autoload("GameData")
	if gd != null and gd.has_method("get_timelines"):
		for rec_v: Variant in (gd.call("get_timelines", "BP_GooPipe_C") as Array):
			if rec_v is Dictionary and float((rec_v as Dictionary).get("length", 0.0)) > 0.0:
				crank_seconds = float((rec_v as Dictionary)["length"])
				break
	spawn_interval_seconds = _num(
		metric,
		top,
		"spawn_interval_seconds",
		FALLBACK_SPAWN_INTERVAL_SECONDS,
		["puddle_spawn_interval_seconds"],
	)
	trace_cone_deg = _num(
		metric,
		top,
		"trace_cone_deg",
		FALLBACK_CONE_DEG,
		["puddle_trace_cone_deg"],
	)
	puddle_radius_m = _num(metric, top, "puddle_radius_m", 2.0, ["puddle_radius_cm"], 0.01)
	var count_v: Variant = metric.get(
		"particle_count",
		top.get("particle_count", FALLBACK_PARTICLE_COUNT),
	)
	if count_v is Dictionary:
		particle_count = int((count_v as Dictionary).get("max", (count_v as Dictionary).get("min", FALLBACK_PARTICLE_COUNT)))
	elif count_v is int or count_v is float:
		particle_count = int(count_v)
	var vel_v: Variant = metric.get(
		"velocity_m_s",
		top.get(
			"velocity_m_s",
			top.get("puddle_emitter_velocity_m_s", top.get("puddle_emitter_velocity_cm_s", {})),
		),
	)
	if vel_v is Dictionary:
		speed_min = float((vel_v as Dictionary).get("min", FALLBACK_SPEED_MIN))
		speed_max = float((vel_v as Dictionary).get("max", FALLBACK_SPEED_MAX))
		if top.has("puddle_emitter_velocity_cm_s") and not metric.has("velocity_m_s"):
			speed_min *= 0.01
			speed_max *= 0.01
	_rng.seed = hash(device_id)


## Port-only: metric/top/key numeric fallback reader; no shipped UFunction counterpart verified
func _num(
	metric: Dictionary,
	top: Dictionary,
	key: String,
	fallback: float,
	alt_keys: Array = [],
	alt_scale: float = 1.0,
) -> float:
	if metric.has(key):
		return float(metric[key])
	for alt: Variant in alt_keys:
		if metric.has(str(alt)):
			return float(metric[str(alt)]) * alt_scale
	if top.has(key):
		return float(top[key])
	for alt: Variant in alt_keys:
		if top.has(str(alt)):
			return float(top[str(alt)]) * alt_scale
	return fallback


## Port-only: Godot _ready group registration + _build; shipped BP_GooPipe_C is a UE actor,
## registration is port glue
func _ready() -> void:
	add_to_group("devices")
	add_to_group("interactables")
	_build()


## Port-only: valve body+crank GLB builder at authored VALVE_OFFSET (header); builder glue is port
func _build() -> void:
	if _built:
		return
	_built = true
	var body: Node3D = _try_mesh(BODY_GLB, Vector3.ZERO, BODY_UE_MESH)
	if body != null:
		body.name = "GooValveBody"
		add_child(body)
	_valve = _try_mesh(VALVE_GLB, VALVE_OFFSET, VALVE_UE_MESH)
	if _valve != null:
		_valve.name = "GooValveCrank"
		add_child(_valve)


## Port-only: exists+imported GLB PackedScene loader; no shipped counterpart
func _try_mesh(glb: String, offset: Vector3, ue_path: String = "") -> Node3D:
	if not ResourceLoader.exists(glb):
		return null
	var packed: PackedScene = ResourceLoader.load(glb) as PackedScene
	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	if not (inst is Node3D):
		if is_instance_valid(inst):
			inst.free()
		return null
	var bound_mesh: Mesh = _bound_mesh_for(ue_path)
	if ue_path != "":
		_apply_bound_mesh(inst, bound_mesh, ue_path)
	(inst as Node3D).position = offset
	return inst as Node3D


## Port-only: level_loader bound-mesh lookup by UE path (ANN2-A seam); no shipped UFunction
## counterpart verified
func _bound_mesh_for(ue_path: String) -> Mesh:
	if ue_path == "" or not is_inside_tree():
		return null
	var loader: Node = get_tree().get_first_node_in_group("level_loader")
	if loader == null or not loader.has_method("_get_mesh_and_shape"):
		return null
	var info_v: Variant = loader.call("_get_mesh_and_shape", ue_path)
	if info_v is Dictionary:
		return (info_v as Dictionary).get("mesh") as Mesh
	return null


## Port-only: bound mesh/material applier onto MeshInstance3D; no shipped counterpart
func _apply_bound_mesh(node: Node, bound_mesh: Mesh, ue_path: String) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if bound_mesh != null:
			mi.mesh = bound_mesh
			mi.material_override = null
			for s: int in range(mi.get_surface_override_material_count()):
				mi.set_surface_override_material(s, null)
		if ue_path != "":
			mi.set_meta("ue_mesh", ue_path)
	for child: Node in node.get_children():
		_apply_bound_mesh(child, bound_mesh, ue_path)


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
	power_source = src


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Steam: BP_GooPipe_C (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json)
func is_active() -> bool:
	return active


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_prompt() -> String:
	if active:
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper("ST_Interactables", "PromptCloseValve", "Close Valve"),
		)
	return InputGlyphs.prompt(
		"interact",
		UIStringsScript.st_upper("ST_Interactables", "PromptOpenValve", "Open Valve"),
	)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 0.8


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_hold_seconds() -> float:
	return 0.0


## Steam: BP_GooPipe_C (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json)
func interact(actor: Node) -> void:
	if active:
		_set_active(false)
	else:
		_set_active(true)


## Steam: BP_GooPipe_C (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json)
func interact_hold(actor: Node) -> void:
	interact(actor)


## Steam: BP_GooPipe_C bIsOn toggle
## (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json); state writer is port
## glue
func _set_active(value: bool) -> void:
	active = value
	active_elapsed = 0.0
	burst_timer = 0.0
	_clear_blobs(value)
	# A5-05: the valve state switches the authored Enabled/Trails systems.
	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	if VfxManagerRef != null and VfxManagerRef.has_method("request_niagara_system"):
		if value:
			VfxManagerRef.call(
				"request_niagara_system",
				"NS_GooPipe_Enabled",
				self,
				global_position,
			)
			VfxManagerRef.call("request_niagara_system", "NS_GooTrails", self, global_position)
		elif VfxManagerRef.has_method("set_niagara_system_active"):
			VfxManagerRef.call("set_niagara_system_active", "NS_GooPipe_Enabled", false)
			VfxManagerRef.call("set_niagara_system_active", "NS_GooTrails", false)
	valve_changed.emit(device_id, active)
	# #369: the valve erupts immediately on turn; the spawn interval only
	# governs subsequent bursts (removes the authored 2.5 s dead delay).
	if value:
		_fire_burst()


## Layer-driven 10 Hz tick (also callable directly in tests).
## Steam: BP_GooPipe_C (extracted/json/Gameplay/Interactables/GooPipe/BP_GooPipe.json)
func tick(delta: float) -> void:
	if not awake or not alive:
		return
	_tick_blobs(delta)
	if not active:
		return
	active_elapsed += delta
	if active_elapsed + 0.000001 >= maxf(auto_off_seconds, 0.01):
		_set_active(false)
		return
	# #369: crank mesh turns while the valve erupts (valve GLB thin axis is
	# local X, so rotation.x spins the wheel in its authored plane).
	if _valve != null and is_instance_valid(_valve):
		# One authored turn per timeline second (#278); falls back to the
		# documented constant when the payload carries no timeline.
		var spin: float = CRANK_ROTATE_SPEED_RAD_S
		if crank_seconds > 0.0:
			spin = TAU / crank_seconds
		_valve.rotation.x += delta * spin
	burst_timer += delta
	if burst_timer + 0.000001 >= maxf(spawn_interval_seconds, 0.01):
		burst_timer = 0.0
		_fire_burst()


## Steam: BP_GooPipe_C eruption cadence (PuddleEmitterTransform emitter per header #369); burst
## driver is port glue
func _fire_burst() -> void:
	bursts_fired += 1
	# #369: spawn at the authored emitter offset (local (0, 0.53, 0.60) m),
	# not the pipe origin.
	var origin: Vector3 = to_global(NOZZLE_OFFSET) if is_inside_tree() else transform * NOZZLE_OFFSET
	var floor_y: float = _floor_y(origin)
	var landed: bool = false
	for i: int in range(maxi(particle_count, 1)):
		var dir: Vector3 = _cone_direction()
		var speed: float = _rng.randf_range(
			maxf(speed_min, 0.01),
			maxf(speed_max, maxf(speed_min, 0.01)),
		)
		_spawn_blob(origin, dir * speed, floor_y, not landed)
		blobs_fired += 1
		if not landed:
			landed = true


## #369: cone around the authored nozzle axis (node basis * local +Z),
## half-angle = trace_cone_deg/2. The old cone sampled around world UP,
## so a rotated pipe (KF110, rotation_degrees z=90) still fired upward.
## Steam: BP_GooPipe_C cone (trace_cone_deg per doc above #369); sampler is port glue
func _cone_direction() -> Vector3:
	var half_rad: float = deg_to_rad(maxf(trace_cone_deg, 0.0) * 0.5)
	var axis: Vector3 = _nozzle_axis()
	var ang: float = _rng.randf_range(0.0, TAU)
	var tilt: float = _rng.randf_range(0.0, half_rad)
	var ref: Vector3 = Vector3.UP if absf(axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var side: Vector3 = axis.cross(ref).normalized()
	var up2: Vector3 = side.cross(axis).normalized()
	var dir: Vector3 = axis * cos(tilt) + (side * cos(ang) + up2 * sin(ang)) * sin(tilt)
	return dir.normalized() if dir.length_squared() > 0.000001 else axis


## Steam: BP_GooPipe PuddleEmitterTransform CDO axis (header #369: local (0,0.53,0.60) m firing
## +Z); axis reader is port glue
func _nozzle_axis() -> Vector3:
	var b: Basis = global_transform.basis if is_inside_tree() else basis
	var axis: Vector3 = b * NOZZLE_AXIS_LOCAL
	if axis.length_squared() < 0.000001:
		return NOZZLE_AXIS_LOCAL
	return axis.normalized()


## Port-only: raycast floor probe with 1 m-below-origin fallback (header); no shipped floor-probe
## UFunction verified
func _floor_y(origin: Vector3) -> float:
	if is_inside_tree():
		var w3d: World3D = get_world_3d()
		if w3d != null and w3d.direct_space_state != null:
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				origin + Vector3.UP * 0.5,
				origin + Vector3.DOWN * 10.0,
				1,
			)
			var hit: Dictionary = w3d.direct_space_state.intersect_ray(q)
			if not hit.is_empty() and (hit.get("position", null) is Vector3):
				return (hit["position"] as Vector3).y
	return origin.y - 1.0


## Port-only: goo blob node spawner (mesh+velocity per body); no shipped blob-spawn UFunction
## verified
func _spawn_blob(origin: Vector3, velocity: Vector3, floor_y: float, spawns_puddle: bool) -> void:
	var blob := Node3D.new()
	blob.name = "GooBlob"
	var mesh_inst := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = BLOB_RADIUS
	sphere.height = BLOB_RADIUS * 2.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = BLOB_COLOR
	mat.emission_enabled = true
	mat.emission = BLOB_COLOR
	mesh_inst.mesh = sphere
	mesh_inst.material_override = mat
	mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.add_child(mesh_inst)
	add_child(blob)
	blob.global_position = origin
	_blobs.append({ "node": blob, "vel": velocity, "floor_y": floor_y, "spawns_puddle": spawns_puddle })


## Port-only: blob flight/impact ticker (gravity 9.8 per header); no shipped blob-tick UFunction
## verified
func _tick_blobs(delta: float) -> void:
	var kept: Array = []
	for b_v: Variant in _blobs:
		if not (b_v is Dictionary):
			continue
		var b: Dictionary = b_v as Dictionary
		var node: Node3D = b.get("node") as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var vel: Vector3 = b.get("vel", Vector3.ZERO) as Vector3
		vel.y -= GRAVITY * delta
		node.global_position += vel * delta
		b["vel"] = vel
		if node.global_position.y <= float(b.get("floor_y", node.global_position.y)):
			if bool(b.get("spawns_puddle", false)):
				_spawn_puddle(Vector3(node.global_position.x, float(b.get("floor_y", node.global_position.y)), node.global_position.z))
				b["spawns_puddle"] = false
			node.queue_free()
			continue
		kept.append(b)
	_blobs = kept


## Steam: SlipPuddle spawn (puddle_radius_m 2.0, 10 s KO per header); spawner glue is port
func _spawn_puddle(pos: Vector3) -> void:
	var puddle: Area3D = SlipPuddleScript.new()
	var host: Node = get_parent()
	if host == null:
		host = self
	host.add_child(puddle)
	puddle.call("setup", pos, null, GameState.elapsed_sec, puddle_radius_m)
	puddles_spawned += 1


## Port-only: live-blob teardown; no shipped UFunction counterpart
func _clear_blobs(keep_host: bool) -> void:
	for b_v: Variant in _blobs:
		if b_v is Dictionary:
			var node: Node3D = (b_v as Dictionary).get("node") as Node3D
			if node != null and is_instance_valid(node):
				node.queue_free()
	_blobs.clear()
