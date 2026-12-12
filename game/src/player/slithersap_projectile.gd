extends RigidBody3D

## Ballistic MagicSlime exploding projectile (Sprint Wave-3 W2, audit 05 P1).
##
## Authored (BP_MagicSlime_ExplodingProjectile CDO + appendix):
##   Puddle Radius 200 cm, MinExplosionVelocity 500 cm/s, ExplosionDelayTime
##   0.0, InhibitableActorSearchRadius 150 cm, PuddleCluster projection
##   traces (Thickness 40-100 cm, TraceCount 5-8, Cone 35 deg, WorldStatic).
## The old port raycast an invented 30 m aim point, waited 0.3 s, then
## teleported the puddle to the snapshot -- no arc, bounce, impact
## explosion or inhibitor search. This projectile flies ballistically,
## detonates on impact (ExplosionDelayTime 0), and spawns the puddle
## cluster at the impact point (slip_puddle.setup runs the 1.5 m / 30 s
## light inhibitor search with the thrower's live light_probe).
##
## Honest gap: the cooked ProjectileMovementComponent serializes NO
## InitialSpeed (verified in the dump), so no launch speed is invented
## here either -- the thrower supplies the authored tool's throw velocity
## (viewmodel throw arc) and this body detonates on first eligible impact.
## MinExplosionVelocity 500 cm/s: an impact slower than that does NOT
## explode (the slime settles unfused, counted, never silent).
const MIN_EXPLOSION_VELOCITY_M_S: float = 5.0  # 500 cm/s authored
# Authored ExplosionDelayTime 0.0: detonation is immediate on an
# eligible impact, so this const is intentionally unused (05-24).
const EXPLOSION_DELAY_S: float = 0.0  # authored
const PUDDLE_RADIUS_M: float = 2.0  # authored 200 cm (slip_puddle owns it)
# 05-24 STILL_UNVERIFIED: an unfused (below-threshold) settled projectile
# silently despawns after this long instead of persisting forever.
const SETTLE_DESPAWN_S: float = 2.0

var thrower: Node = null
var light_probe: Node = null
var _detonated: bool = false
var _settled: bool = false
var _settle_age_s: float = 0.0
## Speed captured in _physics_process BEFORE the integration step that
## may collide this step. body_entered fires only after that step, when
## linear_velocity already reflects the bounce (CR457 #05), so gating on
## the live velocity would settle fast head-on throws unfused.
var _pre_collision_speed: float = 0.0


## Port-only: Godot RigidBody3D setup (class anchor ATATExplodingProjectile TAT.hpp:5001)
func _ready() -> void:
	name = "SlithersapProjectile"
	collision_layer = 0
	collision_mask = 1
	contact_monitor = true
	max_contacts_reported = 1
	continuous_cd = true
	mass = 0.3
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.07
	col.shape = sph
	add_child(col)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.6035, 0.0943, 0.8177, 0.95)
	mat.emission_enabled = true
	mat.emission = Color(0.6035, 0.0943, 0.8177)
	mat.emission_energy_multiplier = 0.6
	sm.material = mat
	mi.mesh = sm
	add_child(mi)
	body_entered.connect(_on_body_entered)


## Port-only: ballistic integration glue; SETTLE_DESPAWN_S STILL_UNVERIFIED
func _physics_process(delta: float) -> void:
	# CR457 #05: record pre-collision speed first; the physics step runs
	# after this callback, so this is the speed preceding any body_entered
	# emitted by that step.
	if not _detonated:
		_pre_collision_speed = linear_velocity.length()
	# 05-24: a settled (unfused) projectile must not persist forever --
	# silently despawn after SETTLE_DESPAWN_S (STILL_UNVERIFIED).
	if _settled and not _detonated:
		_settle_age_s += delta
		if _settle_age_s >= SETTLE_DESPAWN_S:
			queue_free()


## Port-only: spawn seam (throw velocity from port viewmodel arc; shipped cooked component
## serializes no InitialSpeed)
static func throw_from(
	parent: Node,
	origin: Vector3,
	velocity_vec: Vector3,
	p_thrower: Node,
	p_probe: Node = null,
) -> RigidBody3D:
	var script_res := load("res://src/player/slithersap_projectile.gd") as GDScript
	var proj := script_res.new() as RigidBody3D
	proj.thrower = p_thrower
	proj.light_probe = p_probe
	if parent != null:
		parent.add_child(proj)
	if proj.is_inside_tree():
		proj.global_position = origin
	else:
		proj.position = origin
	proj.linear_velocity = velocity_vec
	proj.set("_pre_collision_speed", velocity_vec.length())
	return proj


## Steam: ATATExplodingProjectile MinExplosionVelocity 500cm/s (TAT.hpp:5004;
## extracted/json/Gameplay/Tools/PrimaryTools/MagicSlime/BP_MagicSlime_ExplodingProjectile.json)
func _on_body_entered(_body: Node) -> void:
	if _detonated:
		return
	# Authored MinExplosionVelocity gate: below-threshold impacts settle.
	# 05-24 recheck: no early `_settled` bail -- a later impact above
	# threshold (knocked/rolling) still detonates.
	# CR457 #05: gate on the PRE-collision speed -- body_entered arrives
	# after the physics step resolved the contact, so the live velocity
	# is already post-bounce. A zero record (no physics tick yet) falls
	# back to the live velocity.
	var gate_speed: float = _pre_collision_speed if _pre_collision_speed > 0.0 else linear_velocity.length()
	if gate_speed < MIN_EXPLOSION_VELOCITY_M_S:
		_settled = true
		return
	_detonate()


## Steam: ATATExplodingProjectile TriggerExplosion @ ExplosionDelayTime 0.0 (TAT.hpp:5006,5008;
## extracted/json/Gameplay/Tools/PrimaryTools/MagicSlime/BP_MagicSlime_ExplodingProjectile.json)
func _detonate() -> void:
	if _detonated:
		return
	_detonated = true
	var impact_pos: Vector3 = global_position
	var host: Node = get_parent()
	if host == null:
		host = self
	# Puddle cluster at the impact point; inhibitor search runs inside
	# setup() with the thrower's probe (1.5 m / 30 s authored).
	var slip_puddle_script: GDScript = load("res://src/interact/slip_puddle.gd") as GDScript
	var puddle: Area3D = slip_puddle_script.new() as Area3D
	host.add_child(puddle)
	var gs: Node = get_node_or_null("/root/GameState")
	var now_sec: float = float(gs.get("elapsed_sec")) if gs != null else 0.0
	puddle.call("setup", impact_pos, light_probe, now_sec)
	var vm: Node = get_node_or_null("/root/VfxManager")
	if vm != null and vm.has_method("spawn_sap_burst"):
		vm.call("spawn_sap_burst", host, impact_pos + Vector3.UP * 0.2)
	# 05-58/05-25: invented 4.0 m "slithersap" NoiseBus emit DELETED --
	# no hearing row/source for sap (GC_MagicSlime_Hit is audio-only).
	# Puddle spawn + sap burst above are kept.
	queue_free()
