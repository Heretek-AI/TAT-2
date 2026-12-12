extends Area3D
## Authored security-turret projectile (BP_Projectile_SecurityTurret_C).
##
## Family metric: 40 m/s max speed, 10 damage, 30 s life. Motion is a per-frame
## raycast from the previous position, which prevents tunnelling at 40 m/s
## (0.67 m per 60 Hz frame) without relying on a thin area overlap. Any world
## body ends the projectile; the authored 10 damage applies to whatever pawn
## it hits (#122: guards via take_knockout/apply_damage, civilians + player
## via take_damage — never a silent absorb).
##
## Art (#94, Wave 4 H-H17/KF052): the shaft mesh is the authored
## FireArrow_01_FireArrow_Shaft_01 GLB, oriented at build so its longest axis
## lies along the flight direction. The MI_MetalCleanA override resolves
## through the live level loader when one exists
## (mesh_materials.json slot); with no loader in tree (unit suite) a
## metallic-gray fallback matching the authored BaseColorTint 0.698 keeps the
## bolt off the invented-white path and records material_source=fallback.
## Both paths layer the authored cyan electric emission (0.28, 0.90, 1.0 at
## energy 3.0, the guard-lightning/turret-arc recipe) so the in-flight bolt
## reads as lightning, not a gray arrow.

const Geometry := preload("res://src/devices/device_geometry.gd")
const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const AUTHORED_MESH_RES := "res://assets/ue/Content/Art/VFX/FluidNinja/WIP/Meshes/FireArrow_01_FireArrow_Shaft_01.glb"
const AUTHORED_MESH_UE := "/Game/Art/VFX/FluidNinja/WIP/Meshes/FireArrow_01_FireArrow_Shaft_01"
const AUTHORED_MATERIAL_UE := "/Game/Art/VFX/Materials/Objects/MI_MetalCleanA"
## Authored BaseColorTint of MI_MetalCleanA (materials.json), reused for the
## loader-less fallback so the bolt is never invented white.
const FALLBACK_TINT := Color(0.698, 0.698, 0.698, 1.0)
## Sprint Wave-3 W2 (audit 06 + appendix RE 7): authored lifetimes from
## BP_Projectile_SecurityTurret CDO -- DestroySeconds 2.0 (in-flight despawn
## timer), StuckToWallSeconds 2.0 (stuck bolt sticks, then destroys; parent
## BP_TATProjectile PostHitNonPawn arms DoDestroy at StuckToWallSeconds).
## The port previously freed instantly on any hit. Life span stays 30.0.
const DESTROY_SECONDS: float = 2.0
const STUCK_TO_WALL_SECONDS: float = 2.0
## Wave 4 H-H17: the in-flight bolt carries the authored cyan electric
## recipe (KF052: emission Color(0.28, 0.90, 1.0) at energy 3.0 — the same
## constants as `vfx_manager.spawn_electric_arc` and the guard baton arc),
## layered over the MetalCleanA authored tint so the bolt is never invented
## white. Per-instance overrides only; the shared imported Mesh is never
## mutated.
const ELECTRIC_EMISSION := Color(0.28, 0.90, 1.0)
const ELECTRIC_ENERGY := 3.0

## Authored shaft mesh shared read-only across projectiles (ResourceLoader
## caches the import; the mesh is never mutated, only override materials are
## set per instance). Null when the media is absent (records mesh_source).
static var _shaft_cache: Mesh = null
static var _shaft_miss: bool = false

var speed_m_s: float = 40.0
var damage_amount: float = 10.0
var life_seconds: float = 30.0
var direction: Vector3 = Vector3.RIGHT
var shooter: Node = null
## Provenance for the gates: "authored:<ue path>" or "fallback:<kind>".
var mesh_source: String = ""
var material_source: String = ""
var _ttl: float = 30.0
var _done: bool = false
var _stuck: bool = false
var _stuck_ttl: float = 0.0
var _built: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	_build()
	_upgrade_material()


## Port-only: _physics_process() Godot _physics_process glue; shipped tick is a UE actor tick
func _physics_process(delta: float) -> void:
	if _done:
		return
	if _stuck:
		# Authored stuck-bolt persistence (StuckToWallSeconds 2.0): the bolt
		# stays in the wall, then destroys. No motion, no re-impact.
		_stuck_ttl -= delta
		if _stuck_ttl <= 0.0:
			queue_free()
		return
	_ttl -= delta
	if _ttl <= 0.0:
		queue_free()
		return
	var from: Vector3 = global_position
	var to: Vector3 = from + direction * speed_m_s * delta
	var mask: int = 1 | 2 | 4 | 8
	if is_inside_tree():
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		var exclusions: Array[RID] = [get_rid()]
		if is_instance_valid(shooter) and shooter is CollisionObject3D:
			exclusions.append((shooter as CollisionObject3D).get_rid())
		var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclusions)
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			var body_v: Variant = hit.get("collider")
			if body_v is Node:
				_impact(body_v as Node)
				return
	global_position = to


## Steam: BP_Projectile_SecurityTurret_C
## (extracted/json/Gameplay/Traps/Turrets/BP_Projectile_SecurityTurret.json)
func configure(
	origin: Vector3,
	dir: Vector3,
	speed: float,
	damage: float,
	life: float,
	source: Node = null,
) -> void:
	# configure() runs before add_child() in the turret, so only local
	# position is safe here; the turret applies global_position after adding.
	position = origin
	direction = dir.normalized() if dir.length_squared() > 0.000001 else Vector3.RIGHT
	speed_m_s = speed
	damage_amount = damage
	life_seconds = life
	_ttl = life
	shooter = source
	_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true
	collision_layer = 0
	collision_mask = 1 | 2 | 4 | 8
	monitorable = false
	# Motion is raycast-based; an overlap area is not needed and would add a
	# second, tunnelling-prone collision path.
	monitoring = false
	var shape_node := CollisionShape3D.new()
	shape_node.name = "ProjectileShape"
	var sphere := SphereShape3D.new()
	sphere.radius = 0.12
	shape_node.shape = sphere
	add_child(shape_node)
	var mesh := MeshInstance3D.new()
	mesh.name = "ProjectileVisual"
	var shaft: Mesh = _authored_shaft_mesh()
	if shaft != null:
		mesh.mesh = shaft
		mesh_source = "authored:" + AUTHORED_MESH_UE
		_orient_shaft(mesh, shaft)
	else:
		var sphere_mesh := SphereMesh.new()
		sphere_mesh.radius = 0.07
		sphere_mesh.height = 0.14
		sphere_mesh.radial_segments = 6
		sphere_mesh.rings = 3
		mesh.mesh = sphere_mesh
		mesh_source = "fallback:sphere"
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	_apply_fallback_material(mesh)


## Port-only: _authored_shaft_mesh() port authored-data accessor; values authored, acc
func _authored_shaft_mesh() -> Mesh:
	if _shaft_cache != null:
		return _shaft_cache
	if _shaft_miss:
		return null
	if not ResourceLoader.exists(AUTHORED_MESH_RES):
		_shaft_miss = true
		return null
	var packed: Variant = load(AUTHORED_MESH_RES)
	if not (packed is PackedScene):
		_shaft_miss = true
		return null
	var inst: Node = (packed as PackedScene).instantiate()
	var mi: MeshInstance3D = _find_first_mesh(inst)
	var out: Mesh = null
	if mi != null and mi.mesh != null:
		out = mi.mesh
	# The instance was never added to the tree (queue_free would never fire),
	# so free it now; the Mesh resource survives via the returned reference.
	inst.free()
	if out == null:
		_shaft_miss = true
		return null
	_shaft_cache = out
	return out


## Port-only: _find_first_mesh() port scene/autoload lookup glue; no shipped counterpart
static func _find_first_mesh(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var hit: MeshInstance3D = _find_first_mesh(child)
		if hit != null:
			return hit
	return null


## Point the shaft's longest axis along the flight direction. The mesh is read
## from the authored GLB, whose local axis is not pinned, so measure it.
## Port-only: _orient_shaft() port orientation glue for imported mesh; no shipped counterpart
func _orient_shaft(mesh: MeshInstance3D, shaft: Mesh) -> void:
	var size: Vector3 = shaft.get_aabb().size
	var long_axis: int = 0
	if size.y >= size.x and size.y >= size.z:
		long_axis = 1
	elif size.z >= size.x and size.z >= size.y:
		long_axis = 2
	var dir: Vector3 = direction
	if dir.length_squared() < 0.000001:
		dir = Vector3.RIGHT
	dir = dir.normalized()
	# Basis columns are the mesh-local axes in flight space: X must be the
	# flight direction, so rotate the longest shaft axis onto X.
	var y_axis := Vector3.UP
	if absf(dir.dot(y_axis)) > 0.99:
		y_axis = Vector3.FORWARD
	var z_axis: Vector3 = dir.cross(y_axis).normalized()
	y_axis = z_axis.cross(dir).normalized()
	var map := Basis(dir, y_axis, z_axis)
	if long_axis == 1:
		map = map * Basis(Vector3.FORWARD, -PI * 0.5)
	elif long_axis == 2:
		map = map * Basis(Vector3.UP, PI * 0.5)
	mesh.transform = Transform3D(map, mesh.position)


## Loader-less fallback (unit suite): metallic gray at the authored tint with
## the cyan electric emission, so a bolt with no loader live is never invented
## white and still reads as the authored lightning. Per-instance overrides
## only; the shared imported Mesh is never mutated.
## Port-only: _apply_fallback_material() Godot state-application glue; no shipped UFun
func _apply_fallback_material(mesh: MeshInstance3D) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = FALLBACK_TINT
	mat.metallic = 0.9
	mat.roughness = 0.35
	mat.emission_enabled = true
	mat.emission = ELECTRIC_EMISSION
	mat.emission_energy_multiplier = ELECTRIC_ENERGY
	for s in range(mesh.mesh.get_surface_count()):
		mesh.set_surface_override_material(s, mat)
	material_source = "fallback:electric-tint"


## In-tree upgrade: when a level loader is live (the game, or a probe that
## instantiates one), rebind the authored MI_MetalCleanA slot overrides, then
## layer the authored cyan electric emission (H-H17/KF052) on per-instance
## duplicates so the shared authored materials are never mutated. When no
## loader is live the call is skipped silently: the suite must stay free of
## new warning classes, so the static binder (which warns once per process on
## missing slots) is only reached with a loader present.
## Port-only: _upgrade_material() port material-upgrade glue; no shipped counterpart
func _upgrade_material() -> void:
	if material_source.begins_with("authored:"):
		return
	if not is_inside_tree():
		return
	if get_tree().get_nodes_in_group("level_loader").is_empty():
		return
	var bound: int = LevelLoaderScript.bind_prop_scene_materials(self, AUTHORED_MESH_RES)
	if bound > 0:
		_apply_electric_upgrade()
		material_source = "authored:" + AUTHORED_MATERIAL_UE + "+cyan-emission"


## Wave 4 H-H17: duplicate each ProjectileVisual surface override and add the
## authored cyan electric emission. The authored MetalCleanA base (tint,
## metallic) is preserved; only the emission is electric. Null-safe: a visual
## without overrides keeps the fallback material.
## Port-only: _apply_electric_upgrade() Godot state-application glue; no shipped UFunc
func _apply_electric_upgrade() -> void:
	var visual: Node = get_node_or_null("ProjectileVisual")
	if not (visual is MeshInstance3D):
		return
	var mi := visual as MeshInstance3D
	if mi.mesh == null:
		return
	for s: int in range(mi.mesh.get_surface_count()):
		var src: Material = mi.get_surface_override_material(s)
		if src == null:
			src = mi.mesh.surface_get_material(s)
		if src == null:
			continue
		var dup: Material = src.duplicate() as Material
		if dup == null:
			continue
		if dup is StandardMaterial3D:
			(dup as StandardMaterial3D).emission_enabled = true
			(dup as StandardMaterial3D).emission = ELECTRIC_EMISSION
			(dup as StandardMaterial3D).emission_energy_multiplier = ELECTRIC_ENERGY
		mi.set_surface_override_material(s, dup)


## Test seam and shared impact path. Returns true when the projectile consumed
## its hit (world, guard, civilian or player); the caller never needs the
## physics frame. Authored 10 damage (#122, BP_Projectile_SecurityTurret Damage
## 10.0) applies to whatever pawn is hit: player/civilian via take_damage,
## guards via take_knockout (which alerts + may KO through their own 30 HP
## path) or apply_damage. A guard in the lane is therefore chipped and
## alerted, never free ablative cover; a civilian is chipped toward its 40 HP
## downed. Device-side only: guard/civilian internals are untouched.
## Port-only: _impact() port impact glue; shipped overlap handling is UE physics/BP
func _impact(body: Node) -> bool:
	if body == null or body == self:
		return false
	if is_instance_valid(shooter) and body == shooter:
		return false
	if body.has_method("take_damage"):
		# Player (take_damage(amount, source)) + civilian
		# (take_damage(amount, _source)): the source tag attributes the hit
		# without touching guard hearing/VFX lanes.
		body.call("take_damage", damage_amount, "turret")
	elif body.has_method("take_knockout"):
		body.call("take_knockout", damage_amount)
	elif body.has_method("apply_damage"):
		body.call("apply_damage", damage_amount)
	# Sprint Wave-3 W2 (audit 06 + appendix RE 7): authored lifetimes.
	# Pawn hit (consumed a hit above): DestroySeconds 2.0 in-flight despawn
	# -- the bolt lingers briefly on the victim, then destroys. World/static
	# hit (no pawn consumer): StuckToWallSeconds 2.0 stuck persistence.
	var _is_pawn_hit: bool = body.has_method("take_damage") or body.has_method("take_knockout") or body.has_method("apply_damage")
	if _is_pawn_hit:
		_stuck = true
		_stuck_ttl = DESTROY_SECONDS
	else:
		_stuck = true
		_stuck_ttl = STUCK_TO_WALL_SECONDS
	_done = false
	# Lane C1 (#337, KF052): cyan electric impact flash on a projectile KO.
	var impact_host: Node = get_parent()
	if impact_host != null and is_inside_tree():
		var VfxRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
		if VfxRef != null and VfxRef.has_method("spawn_electric_impact"):
			VfxRef.call("spawn_electric_impact", impact_host, global_position)
	return true


## Steam: BP_Projectile_SecurityTurret_C
## (extracted/json/Gameplay/Traps/Turrets/BP_Projectile_SecurityTurret.json)
func remaining_life() -> float:
	return _ttl
