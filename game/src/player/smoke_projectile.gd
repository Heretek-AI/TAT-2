extends RigidBody3D
## Ballistic Smoke Bomb projectile.
## Authored constants from BP_Projectile_SmokeBomb.json:
##   InitialSpeed = 3000.0 cm/s -> 30.0 m/s
##   Bounciness   = 0.064
##   Friction     = 1.0
##   DestroySeconds = 0.5 s (delay after impact before cloud detonation)
##   BP_SmokeBomb_WorldActor.InitialLifeSpan = 25.0 s (smoke cloud TTL)
## Steam: ABP_TATProjectile InitialLifeSpan (extracted/json/Core/BP_TATProjectile.json) — BP parent
## default, native addr not claimed.

const VfxManager = preload("res://src/core/vfx_manager.gd")
const INITIAL_SPEED_M_S: float = 30.0
const BOUNCINESS: float = 0.064
const FRICTION: float = 1.0
const DETONATE_DELAY_S: float = 0.5
const SMOKE_TTL_S: float = 25.0
# BP_TATProjectile InitialLifeSpan = 10.0 s (extracted/json/Core/BP_TATProjectile.json),
# inherited by this projectile: a bomb that never impacts lives 10.0 s, then
# despawns silently (thrown_bottle precedent) — it must never detonate a
# cloud + noise mid-air. SMOKE_TTL_S above stays 25.0: that is the smoke
# cloud's own lifespan (BP_SmokeBomb_WorldActor InitialLifeSpan 25), a
# different actor than the projectile.
const FAILSAFE_LIFETIME_S: float = 10.0
const SMOKE_MESH_PATH: String = "res://assets/ue/Content/Art/Gameplay/Gear/SmokeBomb/SM_Bomb_Smoke.glb"
const SMOKE_TEX_D: String = "res://assets/ue/Raw/Art/Gameplay/Gear/SmokeBomb/T_SmokeBomb_D.png"
const SMOKE_TEX_N: String = "res://assets/ue/Raw/Art/Gameplay/Gear/SmokeBomb/T_SmokeBomb_N.png"
const SMOKE_TEX_ORM: String = "res://assets/ue/Raw/Art/Gameplay/Gear/SmokeBomb/T_SmokeBomb_ORM.png"

var thrower: Node = null
var level_ctrl: Node = null
var _impact_started: bool = false
var _detonated: bool = false


## Steam: BP_Projectile_SmokeBomb InitialSpeed/Bounciness/Friction/DestroySeconds
## (extracted/json/Gameplay/Tools/Bombs/SmokeBomb/BP_Projectile_SmokeBomb.json); BP_TATProjectile
## InitialLifeSpan (extracted/json/Core/BP_TATProjectile.json)
func _ready() -> void:
	name = "SmokeProjectile"
	collision_layer = 0
	collision_mask = 1
	contact_monitor = true
	max_contacts_reported = 1
	continuous_cd = true
	mass = 0.5
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.bounce = BOUNCINESS
	physics_material_override.friction = FRICTION

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.08
	col.shape = sph
	add_child(col)

	var added_mesh := false
	if ResourceLoader.exists(SMOKE_MESH_PATH):
		var packed := ResourceLoader.load(SMOKE_MESH_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE
				_apply_smoke_mat(inst)
				add_child(inst)
				added_mesh = true
	if not added_mesh:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.055
		sm.height = 0.11
		var fallback_mat := StandardMaterial3D.new()
		fallback_mat.albedo_color = Color(0.14, 0.16, 0.14)
		fallback_mat.roughness = 0.7
		sm.material = fallback_mat
		mi.mesh = sm
		add_child(mi)

	body_entered.connect(_on_body_entered)
	var tree := get_tree()
	if tree != null:
		tree.create_timer(FAILSAFE_LIFETIME_S).timeout.connect(_on_failsafe_timeout)


## Steam: ATATProjectile class (TAT.hpp:5811); UTATProjectileToolComponent ProjectileToSpawn
## (TAT.hpp:11936) — angular velocity port-only
static func throw_from(
	parent: Node,
	origin: Vector3,
	direction: Vector3,
	p_thrower: Node,
	p_level_ctrl: Node = null
) -> RigidBody3D:
	var ScriptRes := load("res://src/player/smoke_projectile.gd") as GDScript
	var proj := ScriptRes.new() as RigidBody3D
	proj.thrower = p_thrower
	proj.level_ctrl = p_level_ctrl
	if parent != null:
		parent.add_child(proj)
	if proj.is_inside_tree():
		proj.global_position = origin
	else:
		proj.position = origin
	var dir: Vector3 = direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD
	proj.linear_velocity = dir * INITIAL_SPEED_M_S
	proj.angular_velocity = Vector3(6.0, 2.0, 4.0)
	# S18: smoke-bomb equip/throw foley (real Wwise Eqp_SmokeBomb_Cast).
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
		if am != null and am.has_method("play_cue"):
			am.call("play_cue", "smoke_cast", origin)
	return proj


## Port-only: smoke material presentation glue
func _apply_smoke_mat(root_node: Node) -> void:
	var mat := StandardMaterial3D.new()
	if ResourceLoader.exists(SMOKE_TEX_D):
		mat.albedo_texture = ResourceLoader.load(SMOKE_TEX_D) as Texture2D
	if ResourceLoader.exists(SMOKE_TEX_N):
		mat.normal_enabled = true
		mat.normal_texture = ResourceLoader.load(SMOKE_TEX_N) as Texture2D
	if ResourceLoader.exists(SMOKE_TEX_ORM):
		var orm := ResourceLoader.load(SMOKE_TEX_ORM) as Texture2D
		if orm != null:
			mat.ao_enabled = true
			mat.ao_texture = orm
			mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.roughness_texture = orm
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			mat.metallic = 1.0
			mat.metallic_texture = orm
			mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	for child in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi != null and mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, mat)


## Steam: BP_Projectile_SmokeBomb DestroySeconds 0.5s detonate delay
## (extracted/json/Gameplay/Tools/Bombs/SmokeBomb/BP_Projectile_SmokeBomb.json)
func _on_body_entered(_body: Node) -> void:
	if _impact_started or _detonated:
		return
	_impact_started = true
	var tree := get_tree()
	if tree != null:
		tree.create_timer(DETONATE_DELAY_S).timeout.connect(_detonate)
	else:
		_detonate()


## Steam: BP_TATProjectile InitialLifeSpan 10.0s (extracted/json/Core/BP_TATProjectile.json)
func _on_failsafe_timeout() -> void:
	if _detonated:
		return
	if not _impact_started:
		# Authored InitialLifeSpan expired with zero impacts: despawn
		# silently. A mid-air cloud + 7 m noise was never authored.
		queue_free()
		return
	_detonate()


## Steam: BP_SmokeBomb_WorldActor InitialLifeSpan 25.0s (header-cited world actor; projectile parent
## extracted/json/Core/BP_TATProjectile.json)
func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	var parent_node: Node = get_parent()
	if (level_ctrl != null
			and is_instance_valid(level_ctrl)
			and level_ctrl.has_method("spawn_smoke")):
		level_ctrl.call("spawn_smoke", global_position, SMOKE_TTL_S)
	elif parent_node != null and parent_node.is_inside_tree():
		# CR457 #31: authored UE BoxExtent (250,250,200) cm -> Godot (X,Z,Y)
		# half (2.5, 2.0, 2.5) m (parse_tables._uu_vec_to_godot_m swap).
		VfxManager.spawn_smoke_cloud(
			parent_node,
			global_position,
			Vector3(2.5, 2.0, 2.5),
			SMOKE_TTL_S,
		)
	# A5-10: authored dynamic leg — the smoke cloud requests NS_KnockoutGas
	# (systems.json 23/23 emitters) through the facade; the procedural cloud
	# above stays the visible stand-in until per-instance Niagara spawning.
	VfxManager.request_niagara_system("NS_KnockoutGas", parent_node, global_position)
	# Sprint Wave-3 W2 (audit 06/appendix 6b): authored smoke is SILENT --
	# the invented 7 m detonation noise is deleted. Perception effect is
	# the vision-blocking cloud + Status.InSmoke, not an acoustic stimulus.
	# S18: sustained pressurized hiss layer over the detonation pop. W5D: the
	# pin is an Alive_Loop; give it the cloud's TTL so the handle ends with the
	# smoke instead of hissing forever.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_cue"):
		am.call("play_cue", "smoke_cloud", global_position, SMOKE_TTL_S)
	queue_free()


# ---------------------------------------------------------------------------
# Public test API for the M2 suite (game/tests/test_m2_player.gd).
# Thin wrappers so the suite makes zero `call("_...")` / `get("_...")`
# accesses on the projectile. No production behavior change: each method
# forwards to exactly one private handler/flag. Migration contract:
# test_on_body_entered / test_on_failsafe_timeout / is_test_detonated /
# is_test_impact_started.
# ---------------------------------------------------------------------------
## Test seam: deliver the impact handler (starts the 0.5 s detonate timer).
## Port-only: test seam (explicit test header in file)
func test_on_body_entered(body: Node) -> void:
	_on_body_entered(body)


## Test seam: fire the 10 s failsafe (silent despawn when never impacted).
## Port-only: test seam
func test_on_failsafe_timeout() -> void:
	_on_failsafe_timeout()


## Test seam: true once the cloud has detonated.
## Port-only: test seam
func is_test_detonated() -> bool:
	return _detonated


## Test seam: true once the first impact has armed the detonate timer.
## Port-only: test seam
func is_test_impact_started() -> bool:
	return _impact_started
