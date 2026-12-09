extends Area3D
## MagicSlime (Slithersap) puddle + inhibitor.
##
## Real UE sources (see docs/reports/tool-mechanics.md):
## - BP_MagicSlime_Tool MaxAmmo 4
## - BP_MagicSlime_ExplodingProjectile: Puddle Radius 200 cm, explosion delay 0,
##   InhibitableActorSearchRadius 150 cm, Inhibitor Class BP_MagicSlime_Inhibitor_C
## - BP_MagicSlime_Inhibitor InitialLifeSpan 30.0
## - BP_MagicSlime_PuddleCluster: Puddle Damage Per Overlap 5.0,
##   PuddleColor {R:0.6035, G:0.0943, B:0.8177},
##   PuddleDecalMaterial M_MagicSlime_Decal (texture NOT recoverable from the
##   cooked graph), PuddleParticleSystem NS_GooSplash_Explosion
## - GA_MagicSlime_GuardKnockdown SlipDuration 10.0 / GE_MagicSlime_Knockdown 10 s
##
## Simplification (documented): the cooked projectile has no serialized
## InitialSpeed on its ProjectileMovementComponent, so no flight speed is
## invented. The thief spawns the puddle at a raycast aim point instead of
## simulating a lobbed projectile.

const PUDDLE_RADIUS: float = 2.0 # BP_MagicSlime_ExplodingProjectile "Puddle Radius" 200 cm: the goo decal/overlap the guards slip on.
const PUDDLE_LIFETIME: float = 30.0 # BP_MagicSlime_Inhibitor_CD0 InitialLifeSpan 30.0: the inhibitor (and hence the puddle) lives 30 s.
const PUDDLE_COLOR: Color = Color(0.6035, 0.0943, 0.8177)
const PUDDLE_DAMAGE: float = 5.0 # BP_MagicSlime_PuddleCluster_CD0 "Puddle Damage Per Overlap" 5.0.
const INHIBITOR_RADIUS: float = 1.5 # BP_MagicSlime_ExplodingProjectile_CD0 InhibitableActorSearchRadius 150 cm: the light short-circuit search, NOT the 2.0 m goo puddle; one const per authored field so they cannot be merged.
const INHIBITOR_LIFESPAN: float = 30.0 # BP_MagicSlime_Inhibitor_CD0 InitialLifeSpan 30.0.
const SLIP_KNOCKDOWN_DURATION: float = 10.0 # GA_MagicSlime_GuardKnockdown_CD0 SlipDuration 10.0 + GE_MagicSlime_Knockdown 10 s.

var radius: float = PUDDLE_RADIUS
var lifetime: float = PUDDLE_LIFETIME
var ttl: float = PUDDLE_LIFETIME
var light_probe: Node = null
var inhibited_count: int = 0

var _start_sec: float = 0.0
var _built: bool = false
var _hit_ids: Dictionary = {}


func _ready() -> void:
	_build()


func setup(pos: Vector3, probe: Node, now_sec: float) -> int:
	global_position = pos
	light_probe = probe
	_start_sec = now_sec
	_build()
	inhibited_count = 0
	if light_probe != null and light_probe.has_method("short_circuit_lights"):
		inhibited_count = int(light_probe.call("short_circuit_lights", pos, INHIBITOR_RADIUS, INHIBITOR_LIFESPAN, now_sec))
	return inhibited_count


func _build() -> void:
	if _built:
		return
	_built = true
	collision_layer = 0
	collision_mask = 1 | 2 | 4
	monitoring = true
	monitorable = false
	var col := CollisionShape3D.new()
	col.name = "PuddleOverlap"
	var sph := SphereShape3D.new()
	sph.radius = PUDDLE_RADIUS
	col.shape = sph
	add_child(col)
	# Flat solid-colour decal derived from the real PuddleColor. The cooked
	# M_MagicSlime_Decal texture is NOT recoverable, so no texture is faked.
	var decal := MeshInstance3D.new()
	decal.name = "PuddleDecal"
	var disc := CylinderMesh.new()
	disc.top_radius = PUDDLE_RADIUS
	disc.bottom_radius = PUDDLE_RADIUS
	disc.height = 0.02
	disc.radial_segments = 32
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(PUDDLE_COLOR.r, PUDDLE_COLOR.g, PUDDLE_COLOR.b, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = PUDDLE_COLOR
	mat.emission_energy_multiplier = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	disc.material = mat
	decal.mesh = disc
	decal.position = Vector3(0, 0.03, 0)
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(decal)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


## Sprint Wave-3 W2 (audit 05 P2): velocity-banded overlap effects.
## Authored BP_MagicSlime_PuddleCluster rows (verified CDO):
##   AllCharacters: velocity 25-500 cm/s -> damage 5-25/s (linear), disable
##     below minimum; NPCsOnly: velocity 0-350 cm/s -> knockdown GE on
##     2.0 s interval (chance 1.0 on enter, 0.75-1.0/s), damage 5/s.
## Player slippery GE_MagicSlime_Slippery_Player (x1.6 speed multiplier,
## not friction) + angle/weather health decay stay
## documented skips (no port-consumable scalar; see NOTE below). The old
## once-per-body-ever flat KO+slip / flat 5 damage is replaced by
## continuous banded ticks while a body is inside (body_exited removes).
var _inside: Dictionary = {} # instance_id -> {body, kind}
var _tick_s: float = 0.0


func _on_body_entered(body: Node) -> void:
	if body == null:
		return
	var iid: int = body.get_instance_id()
	if _inside.has(iid):
		return
	var kind: String = "npc" if (body.is_in_group("guards") or body.has_method("play_slip")) else "other"
	_inside[iid] = {"body": body, "kind": kind, "knockdown_done": false}
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


func _on_body_exited(body: Node) -> void:
	if body == null:
		return
	_inside.erase(body.get_instance_id())


func _process(delta: float) -> void:
	ttl -= delta
	if ttl <= 0.0:
		queue_free()
		return
	_tick_s += delta
	while _tick_s >= 0.5:
		_tick_s -= 0.5
		_tick_bands(0.5)


## Banded ticks: AllCharacters damage 5-25/s across 25-500 cm/s (linear,
## disabled below 25); NPC knockdown on the authored 2.0 s entry interval.
func _tick_bands(dt: float) -> void:
	for iid_v: Variant in _inside.keys():
		var rec: Dictionary = _inside[iid_v] as Dictionary
		var body: Node = rec.get("body") as Node
		if body == null or not is_instance_valid(body):
			_inside.erase(iid_v)
			continue
		var vel: float = 0.0
		if body is CharacterBody3D:
			vel = (body as CharacterBody3D).velocity.length()
		elif body is RigidBody3D:
			vel = (body as RigidBody3D).linear_velocity.length()
		var vel_cm: float = vel * 100.0
		var kind: String = str(rec.get("kind", "other"))
		if kind == "npc":
			# NPCsOnly band 0-350 cm/s: damage 5/s + knockdown GE (2 s interval,
			# enter chance 1.0). Port: knock_out(10.0) once per 2 s entry window
			# (guard KO early-returns while KO'd, so repeat calls are inert).
			if vel_cm <= 350.0:
				if body.has_method("take_damage"):
					body.call("take_damage", 5.0 * dt)
				if not bool(rec.get("knockdown_done", false)):
					rec["knockdown_done"] = true
					_inside[iid_v] = rec
					if body.has_method("knock_out"):
						body.call("knock_out", SLIP_KNOCKDOWN_DURATION)
					if body.has_method("play_slip"):
						body.call("play_slip")
		else:
			# AllCharacters band 25-500 cm/s: 5-25/s linear, disabled below 25.
			if vel_cm < 25.0:
				continue
			var t: float = clampf((vel_cm - 25.0) / 475.0, 0.0, 1.0)
			var dps: float = lerpf(5.0, 25.0, t)
			if body.has_method("take_damage"):
				body.call("take_damage", dps * dt)
	# NOTE (documented skip retained): player slippery GE (x1.6) + puddle
	# health decay from angle/weather are not applied -- no port-consumable
	# scalar survives the dump for the port's movement model; inventoried
	# here, never faked.
