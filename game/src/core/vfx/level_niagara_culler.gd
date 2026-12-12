extends Node3D
## Distance culler and runtime switch for the chunked level-Niagara MultiMeshes
## (T12-VFX, RE-E-14 + RE-E-03).
##
## Before this node existed the loader parented one MultiMeshInstance3D per
## system straight to the map root, so each system's AABB spanned the whole map
## and all 3,308 additive quads stayed in the frustum test from anywhere. The
## loader now splits each system per 32 m chunk and registers every chunk here.
##
## Culling is a pure distance test against the registered chunk centre, shrunk by
## the chunk's bounding radius, with hysteresis so a boundary walk does not
## flicker. It is deliberately *not* a Godot `visibility_range`: that would need
## a real camera per viewport, while this can be exercised headless through
## [method update_for_position] and measured in the probe.
##
## [method set_system_active] is the Blueprint switch counterpart of the authored
## `bAutoActivate`: an event-gated system (turret destroyed, door broken, eye
## alerted, goo pipe opened) is spawned but kept invisible until the owning device
## turns it on. Device wiring is owned by the device layer; this is the API.

## REAP-VFX §f.5: per-system authored cull distance from NET_*
## SystemScalabilitySettings (producer `cull_distance_m`, metres). Systems
## without an authored distance (-1) keep the global default below. The
## loader feeds this via add_chunk's cull_distance_m argument; existing
## 4-arg callers keep the default. Authored values are UE centimetres in the
## dump (producer converts); STILL_UNVERIFIED whether UE's significance
## distance matches this chunk-centre test exactly.
const CULL_DISTANCE_M: float = 60.0
const HYSTERESIS_M: float = 10.0
const TICK_S: float = 0.5
const NiagaraLibrary := preload("res://src/core/vfx/niagara_library.gd")

var _chunks: Array[Node3D] = []
var _radii: Array[float] = []
var _systems: Array[String] = []
var _actors: Array[String] = []
var _cull_dists: Array[float] = []
## REAP2 §f.12: per-chunk authored empty-shell flag (parallel to _chunks).
## Shells (niagara_library is_empty_shell: 0 enabled emitters, 0 renderers)
## render NOTHING — every visibility write below ANDs `not _shells[i]`, so a
## shell chunk stays hidden even when its system is switched on (event
## bridge included). Unknown/missing systems are never shells (false), so
## absent catalogue data cannot hide a real system. The loader still
## instantiates shell MultiMeshes; skipping that instantiation is loader
## wiring debt (level_loader.gd _spawn_level_niagara loop), not done here.
var _shells: Array[bool] = []
var _system_on: Dictionary = {}
var _origin: Vector3 = Vector3.ZERO
var _have_origin: bool = false
var _elapsed: float = 0.0
var _last_visible: int = -1
var _last_switched: int = 0


## H-H02: the culler owns the level-Niagara activation state for one map, so
## register it with the VfxManager facade as soon as it enters the tree. The
## loader still keeps ctx["niagara_culler"]; devices can use either seam.
## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	VfxManager.register_niagara_culler(self)


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < TICK_S:
		return
	_elapsed = 0.0
	var cam: Camera3D = null
	var vp: Viewport = get_viewport()
	if vp != null:
		cam = vp.get_camera_3d()
	if cam != null:
		update_for_position(cam.global_position)
	elif _have_origin:
		update_for_position(_origin)


## [param system] is the authored system file name (`NS_SecurityTurret_Destruction`);
## empty means "always on" (a system with no activation state to switch).
## [param source_actor] (03-08) optionally scopes activation to one authored
## actor instance sharing the system name (candelabra _C_0/_C_1); empty =
## legacy system-wide key. Additive: existing 3-arg callers unchanged.
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func add_chunk(
	node: Node3D,
	radius: float,
	system: String = "",
	source_actor: String = "",
	cull_distance_m: float = -1.0
) -> void:
	if node == null:
		return
	var key: String = system.get_file()
	var shell: bool = NiagaraLibrary.is_empty_shell(key)
	_chunks.append(node)
	_radii.append(maxf(0.0, radius))
	_systems.append(key)
	_actors.append(source_actor)
	_cull_dists.append(cull_distance_m if cull_distance_m > 0.0 else CULL_DISTANCE_M)
	_shells.append(shell)
	# H-H02: the loader spawns event-gated systems hidden and records the
	# switch before/after the chunk loop; a chunk added while its system is
	# already off must not flash on until the next cull tick.
	# INSTALL fix (Depth-1): mirror update_for_position/is_system_active's
	# scoped-then-system-wide fallback. The staged check only consulted the
	# scoped key, so a scoped chunk added after a system-wide off switch
	# (loader records bAutoActivate=false system-wide) stayed visible —
	# authored-off systems flashed on until the first cull tick.
	var scoped_on: bool = bool(_system_on.get(_key_for(key, source_actor), _system_on.get(key, true)))
	if not scoped_on or shell:
		node.visible = false


## Port-only: _key_for() port lookup/index helper; no shipped counterpart verified
func _key_for(system_key: String, source_actor: String) -> String:
	return "%s|%s" % [system_key, source_actor] if source_actor != "" else system_key


## The Blueprint switch. Returns the number of chunk nodes whose visibility
## changed. Off wins over distance; turning a system back on restores the normal
## distance rule immediately.
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func set_system_active(system: String, on: bool) -> int:
	var key: String = system.get_file()
	_system_on[key] = on
	# 03-08 back-compat: legacy system-wide switch stamps every scoped key.
	for i: int in range(_actors.size()):
		if _systems[i] == key and _actors[i] != "":
			_system_on[_key_for(key, _actors[i])] = on
	_last_switched = 0
	for i: int in range(_chunks.size()):
		if _systems[i] != key:
			continue
		var node: Node3D = _chunks[i]
		if not is_instance_valid(node):
			continue
		var was: bool = node.visible
		# Before the first cull tick there is no reference position; treat the
		# chunk as in range instead of measuring it against the world origin.
		var in_range: bool = _in_range(i) if _have_origin else true
		node.visible = on and in_range and not (i < _shells.size() and _shells[i])
		if node.visible != was:
			_last_switched += 1
	return _last_switched


## 03-08: switch one (system, source_actor) scope only — the other instance
## sharing the system name keeps its authored state. Returns switched count.
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func set_system_active_for_actor(system: String, source_actor: String, on: bool) -> int:
	var key: String = system.get_file()
	if source_actor.strip_edges() == "":
		return set_system_active(system, on)
	_system_on[_key_for(key, source_actor)] = on
	_last_switched = 0
	for i: int in range(_chunks.size()):
		if _systems[i] != key or _actors[i] != source_actor:
			continue
		var node: Node3D = _chunks[i]
		if not is_instance_valid(node):
			continue
		var was: bool = node.visible
		var in_range: bool = _in_range(i) if _have_origin else true
		node.visible = on and in_range and not (i < _shells.size() and _shells[i])
		if node.visible != was:
			_last_switched += 1
	return _last_switched


## Whether [param system] is switched on (default true: authored-on systems).
## Optional [param source_actor] scopes the query (03-08).
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func is_system_active(system: String, source_actor: String = "") -> bool:
	if source_actor.strip_edges() != "":
		return bool(_system_on.get(_key_for(system.get_file(), source_actor), _system_on.get(system.get_file(), true)))
	return bool(_system_on.get(system.get_file(), true))


## Hide every chunk whose bounding sphere is farther than its per-system
## cull distance (authored NET distance when recorded, else
## CULL_DISTANCE_M) from [param origin]. Returns {"visible", "hidden", "total"}.
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func update_for_position(origin: Vector3) -> Dictionary:
	_origin = origin
	_have_origin = true
	var visible: int = 0
	for i: int in range(_chunks.size()):
		var node: Node3D = _chunks[i]
		if not is_instance_valid(node):
			continue
		node.visible = (
			_in_range(i)
			and bool(_system_on.get(_key_for(_systems[i], _actors[i]), _system_on.get(_systems[i], true)))
			and not (i < _shells.size() and _shells[i])
		)
		if node.visible:
			visible += 1
	_last_visible = visible
	return { "visible": visible, "hidden": _chunks.size() - visible, "total": _chunks.size() }


## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func stats() -> Dictionary:
	return { "visible": _last_visible, "total": _chunks.size(), "origin": _origin }


func _in_range(i: int) -> bool:
	var node: Node3D = _chunks[i]
	var reach: float = maxf(0.0, node.global_position.distance_to(_origin) - _radii[i])
	var base: float = CULL_DISTANCE_M
	if i >= 0 and i < _cull_dists.size() and _cull_dists[i] > 0.0:
		base = _cull_dists[i]
	var limit: float = base + (HYSTERESIS_M if node.visible else 0.0)
	return reach <= limit


## The authored cull distance (m) registered for [param system], or the
## global default when none was authored/recorded. Probe seam.
## Port-only: port distance culler/switch for chunked level Niagara; shipped UNiagaraComponent
## activation is engine-side
func cull_distance_for(system: String) -> float:
	var key: String = system.get_file()
	for i: int in range(_systems.size()):
		if _systems[i] == key and i < _cull_dists.size() and _cull_dists[i] > 0.0:
			return _cull_dists[i]
	return CULL_DISTANCE_M
