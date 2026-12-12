extends RigidBody3D
## Thrown distraction bottle. Spawned by the player via secondary_action when
## a bottle charge is held; on first impact it emits a loud noise so guards
## investigate, then frees itself.
##
## Authored H-H25 values (the cooked projectile carries no InitialSpeed and no
## impact-noise value, but the UE ability/data rows do):
##   THROW_SPEED_M_S = 23.0 m/s initial velocity along the throw direction
##     (GA_HoldThrowable MaxSpeed 2300 cm/s).
##   IMPACT_NOISE_M  = 15.0 m NoiseBus radius with the "bottle" tag
##     (DT_HearingStimProperties ProjectileImpact MaxRange 1500 cm; the
##     projectile emits AI.Stim.Hearing.ProjectileImpact).

const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const THROW_SPEED_M_S: float = 23.0 # Authored: GA_HoldThrowable.json MaxSpeed 2300 cm/s (H-H25).
const IMPACT_NOISE_M: float = 15.0 # Authored: DT_HearingStimProperties ProjectileImpact MaxRange 1500 cm (H-H25).
const BOTTLE_MESHES: Array[String] = [
	"res://assets/ue/Content/Art/Environment/Props/Dining/Food/Wine/SM_BottleWineB.glb",
	"res://assets/ue/Content/Art/Environment/Props/Dining/Food/Wine/SM_BottleWineA.glb",
]

var thrower: Node = null
var _impacted: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	collision_layer = 0
	# 1|4|8: world + guard + civilian layers, so body_entered (and the
	# 05-29 damage seam) actually fires on characters, not only geometry.
	collision_mask = 1 | 4 | 8
	contact_monitor = true
	continuous_cd = true
	max_contacts_reported = 1
	mass = 0.4
	physics_material_override = PhysicsMaterial.new()
	# 05-28: BP_Throwable_Bottle1 Bounciness=0.0 overrides base 0.1.
	physics_material_override.bounce = 0.0
	# 05-28: authored Friction=100.0 (UE Friction=100; Godot clamps
	# internally as needed).
	physics_material_override.friction = 100.0
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.07
	col.shape = sph
	add_child(col)
	for mesh_path in BOTTLE_MESHES:
		if ResourceLoader.exists(mesh_path):
			var packed := ResourceLoader.load(mesh_path) as PackedScene
			if packed == null:
				continue
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * 1.0
				add_child(inst)
				# C2-01: authored glass/label slots, not the white glTF default.
				LevelLoaderScript.bind_prop_scene_materials(inst, mesh_path)
				break
	body_entered.connect(_on_body_entered)
	# Failsafe: a bottle that never impacts still despawns.
	get_tree().create_timer(6.0).timeout.connect(_on_expire)


## Throws a bottle from origin along direction. Returns the bottle node.
## Steam: GA_HoldThrowable
## (extracted/json/Gameplay/Interactables/Throwables/Ability/GA_HoldThrowable.json)
static func throw_from(parent: Node, origin: Vector3, direction: Vector3, p_thrower: Node) -> Node:
	var Script := load("res://src/interact/thrown_bottle.gd") as GDScript
	var bottle: RigidBody3D = Script.new()
	bottle.thrower = p_thrower
	parent.add_child(bottle)
	bottle.global_position = origin
	var dir: Vector3 = direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD
	bottle.linear_velocity = dir * THROW_SPEED_M_S
	# 05-28: invented spin Vector3(6,2,4) dropped -- no UE source for it.
	bottle.angular_velocity = Vector3.ZERO
	return bottle


## Port-only: _on_body_entered() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_body_entered(body: Node) -> void:
	_impact(body)


## Port-only: _on_expire() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_expire() -> void:
	# P2 mid-air failsafe: the 6 s timer used to _impact() mid-air (a loud
	# 10 m noise from the sky). A bottle that never impacted despawns silently
	# instead (UE thrown-bottle path: impact noise only on impact).
	if not _impacted:
		_impacted = true
		queue_free()


## Port-only: _impact() port impact glue; shipped overlap handling is UE physics/BP
func _impact(body: Node = null) -> void:
	if _impacted:
		return
	_impacted = true
	# 05-29 damage: CT_Prop_Throwables Light row effective 5.0
	# (BP_Throwable_Bottle1 Damage/DamageAmount curve). Guards/civilians
	# expose different damage APIs, so probe both, each guarded by
	# has_method (compile-safe headless):
	#   - civilian_npc.gd:279  take_damage(amount, _source: String)
	#   - guard_ai.gd:2547     apply_damage(dmg) (-> take_knockout)
	# Guards have NO take_damage, so a take_damage-only probe would
	# silently miss them. Shards/wine decal (Chaos RestCollection
	# GC_BottleWineB, ImpactDecal M_Puddle_Wine) NOT implemented --
	# out of scope for this leaf.
	if body != null and is_instance_valid(body):
		if body.has_method("take_damage"):
			body.call("take_damage", 5.0, "thrown_bottle")
		elif body.has_method("apply_damage"):
			body.call("apply_damage", 5.0)
	if thrower != null and is_instance_valid(thrower):
		NoiseBus.emit_noise(global_position, IMPACT_NOISE_M, thrower, "bottle")
	else:
		NoiseBus.emit_noise(global_position, IMPACT_NOISE_M, self, "bottle")
	queue_free()
