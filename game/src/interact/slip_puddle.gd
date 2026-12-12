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
## 07-58: authored sources conflict — GA_MagicSlime_GuardKnockdown SlipDuration
## 10.0 + GE_MagicSlime_Knockdown DurationMagnitude 10.0 vs the cluster
## static-list SetByCaller 5.0 (x2). Governing application path is TERMINAL
## (native cluster body absent); the GA/GE 10.0 value is kept and pinned.
const SLIP_KNOCKDOWN_DURATION: float = 10.0
## Authored NPCsOnly ApplicationInterval (BP_MagicSlime_PuddleCluster row).
const SLIP_KNOCKDOWN_INTERVAL_S: float = 2.0
## GE_MagicSlime_Slippery_Player speed multiplier (07-54).
const SLIPPERY_SPEED_MULT: float = 1.6

var radius: float = PUDDLE_RADIUS
var lifetime: float = PUDDLE_LIFETIME
var ttl: float = PUDDLE_LIFETIME
var light_probe: Node = null
var inhibited_count: int = 0
var _start_sec: float = 0.0
var _built: bool = false
var _age_s: float = 0.0


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	_build()


## Steam: BP_MagicSlime_PuddleCluster_C
## (extracted/json/Gameplay/Tools/PrimaryTools/MagicSlime/BP_MagicSlime_PuddleCluster.json)
func setup(pos: Vector3, probe: Node, now_sec: float, radius_m: float = -1.0) -> int:
	global_position = pos
	light_probe = probe
	_start_sec = now_sec
	if radius_m > 0.0:
		radius = radius_m
	_build()
	_apply_radius()
	# 07-60 / A4-05: seed bodies already overlapping at spawn (no
	# body_entered edge fires for them). The seed must wait for the PHYSICS
	# frame, not an idle deferred flush: the slither path spawns from a
	# physics callback mid-flush, and an idle flush runs before the next
	# physics step computes area<->body pairs, so stationary occupants were
	# permanently missed. _seed_overlaps_after_physics awaits twice (the
	# first await lands before pairing; the second after it).
	_seed_overlaps_after_physics()
	inhibited_count = 0
	if light_probe != null and light_probe.has_method("short_circuit_lights"):
		inhibited_count = int(light_probe.call("short_circuit_lights", pos, INHIBITOR_RADIUS, INHIBITOR_LIFESPAN, now_sec))
	return inhibited_count


## A4-05: physics-frame seed. Two physics_frame awaits: the first resumes
## before the step that pairs this area (spawned mid-flush); the second
## resumes after that step's pairing, so get_overlapping_bodies() is
## complete. A puddle freed during the wait simply never seeds.
## Port-only: _seed_overlaps_after_physics() port spawn-seed glue; shipped overlaps are UE physics
func _seed_overlaps_after_physics() -> void:
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_instance_valid(self):
		return
	await get_tree().physics_frame
	if not is_instance_valid(self):
		return
	_seed_overlaps()


## Port-only: _seed_overlaps() port spawn-seed glue; shipped overlaps are UE physics
func _seed_overlaps() -> void:
	for b_v: Variant in get_overlapping_bodies():
		var b: Node = b_v as Node
		if b != null:
			_on_body_entered(b)


## 07-61: re-short-circuit lights on the 0.5 s tick so late entrants are
## covered for the inhibitor lifespan, not only at spawn. light_probe
## semantics (light_probe.gd:96-108): disabled_until = now + duration and
## tick() restores at now >= disabled_until, so passing remaining ttl with
## now = _start_sec + _age_s pins the deadline at _start + initial lifespan.
## Class coverage beyond lights is TERMINAL (IsActorInhibitable decl-only);
## the puddle itself is NOT removed (authored-correct — inhibitor != goo off).
## Port-only: _reapply_inhibitor() port Area3D overlap glue; shipped overlap handling
func _reapply_inhibitor() -> void:
	if (light_probe != null
			and is_instance_valid(light_probe)
			and light_probe.has_method("short_circuit_lights")):
		inhibited_count = int(light_probe.call(
			"short_circuit_lights", global_position, INHIBITOR_RADIUS,
			maxf(ttl, 0.0), _start_sec + _age_s))


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true
	collision_layer = 0
	collision_mask = 1 | 2 | 4
	monitoring = true
	set_deferred("monitorable", false)
	var col := CollisionShape3D.new()
	col.name = "PuddleOverlap"
	var sph := SphereShape3D.new()
	sph.radius = radius
	col.shape = sph
	add_child(col)
	# Flat solid-colour decal derived from the real PuddleColor. The cooked
	# M_MagicSlime_Decal texture is NOT recoverable, so no texture is faked.
	var decal := MeshInstance3D.new()
	decal.name = "PuddleDecal"
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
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


## Setup-after-ready fix: _ready() builds with PUDDLE_RADIUS before
## setup() sets the authored value (goo_pipe adds the child, then calls
## setup()). Re-apply the live radius to the already-built shape/decal.
## Port-only: _apply_radius() Godot state-application glue; no shipped UFunction count
func _apply_radius() -> void:
	var col: Node = get_node_or_null("PuddleOverlap")
	if col is CollisionShape3D:
		var sph: Shape3D = (col as CollisionShape3D).shape
		if sph is SphereShape3D:
			(sph as SphereShape3D).radius = radius
	var decal: Node = get_node_or_null("PuddleDecal")
	if decal is MeshInstance3D:
		var mesh: Mesh = (decal as MeshInstance3D).mesh
		if mesh is CylinderMesh:
			(mesh as CylinderMesh).top_radius = radius
			(mesh as CylinderMesh).bottom_radius = radius


## Sprint Wave-3 W2 (audit 05 P2): velocity-banded overlap effects.
## Authored BP_MagicSlime_PuddleCluster rows (verified CDO):
##   AllCharacters: velocity 25-500 cm/s -> damage 5-25/s (linear), disable
##     below minimum; NPCsOnly: velocity 0-350 cm/s -> knockdown GE on
##     2.0 s interval (chance 1.0 on enter, 0.75-1.0/s), damage 5/s.
## PlayerCharactersOnly: GE_MagicSlime_Slippery_Player (speed x1.6,
## friction/braking x0, JumpDisabled, AutoRemoveOnLeave). Classification
## (07-56): "npc" = guards OR civilians group OR has play_slip; "player" =
## player group; else "other". Speed x1.6 + jump-disable wire through real
## thief var seams (see _apply_player_slippery); friction/braking x0 have
## no var seam (steer is a hardcoded lerp) and stay documented skips.
## Angle/weather health decay (07-53) stays a documented skip. Continuous
## banded ticks while inside; body_exited (and puddle free) removes all.
var _inside: Dictionary = {} # instance_id -> {body, kind, next_kd, slip_*}
var _tick_s: float = 0.0


## Port-only: _on_body_entered() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_body_entered(body: Node) -> void:
	if body == null:
		return
	var iid: int = body.get_instance_id()
	if _inside.has(iid):
		return
	var kind: String = "other"
	if body.is_in_group("guards") or body.is_in_group("civilians") or body.has_method("play_slip"):
		kind = "npc"
	elif body.is_in_group("player"):
		kind = "player"
	var rec: Dictionary = { "body": body, "kind": kind, "next_kd": 0.0 }
	_inside[iid] = rec
	if kind == "player":
		_apply_player_slippery(body, rec)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)


## 07-54 player slippery via real thief seams ONLY (verified read-only):
## `speed_multiplier` var (thief_character.gd:303, consumed :2374 and the
## ward-slow owner :2611-2623) and `jump_velocity` @export (:290, consumed
## :2416 — a jump press assigns velocity.y = jump_velocity, so 0.0 disables
## it). Applies GE speed x1.6 on top of the CURRENT multiplier (ward-slow
## aware) and zeroes jump velocity; exit restores both (see
## _restore_player_slippery). Friction/braking x0 legs have no var seam —
## steer is a hardcoded 14.0 lerp (:2419) — and are NOT faked here.
## CR457 #41: slippery ownership is shared across ALL puddle instances.
## body instance_id -> {count, prev_speed, prev_jump, applied_speed,
## has_speed, has_jump}. The first puddle captures the baseline and
## applies x1.6/jump-off; later overlapping puddles only bump the count;
## the baseline is restored when the count reaches zero (last exit/free),
## so enter A->B, exit A, exit B can neither stack to x2.56 nor restore
## early while B still covers the player.
static var _slippery_owners: Dictionary = {}


## Port-only: _apply_player_slippery() Godot state-application glue; no shipped UFunct
func _apply_player_slippery(body: Node, rec: Dictionary) -> void:
	var owner_id: int = body.get_instance_id()
	var owned: Dictionary = _slippery_owners.get(owner_id, {}) as Dictionary
	if not owned.is_empty():
		owned["count"] = int(owned.get("count", 1)) + 1
		_slippery_owners[owner_id] = owned
		rec["slip_owned"] = true
		return
	var prev_speed_v: Variant = body.get("speed_multiplier")
	if prev_speed_v != null:
		var prev_speed: float = float(prev_speed_v)
		var applied: float = clampf(prev_speed * SLIPPERY_SPEED_MULT, 0.0, 4.0)
		body.set("speed_multiplier", applied)
		rec["slip_prev_speed"] = prev_speed
		rec["slip_applied_speed"] = applied
		if body.has_signal("speed_multiplier_changed"):
			body.emit_signal("speed_multiplier_changed", applied)
	var prev_jump_v: Variant = body.get("jump_velocity")
	if prev_jump_v != null:
		rec["slip_prev_jump"] = float(prev_jump_v)
		body.set("jump_velocity", 0.0)
	var new_owner: Dictionary = { "count": 1 }
	if rec.has("slip_prev_speed"):
		new_owner["prev_speed"] = float(rec["slip_prev_speed"])
		new_owner["applied_speed"] = float(rec["slip_applied_speed"])
	if rec.has("slip_prev_jump"):
		new_owner["prev_jump"] = float(rec["slip_prev_jump"])
	_slippery_owners[owner_id] = new_owner
	rec["slip_owned"] = true


## Port-only: _restore_player_slippery() port Area3D overlap glue; shipped overlap han
func _restore_player_slippery(body: Node, rec: Dictionary) -> void:
	# CR457 #41: only the LAST owning puddle restores the baseline.
	var owner_id: int = body.get_instance_id() if body != null else -1
	var owned: Dictionary = _slippery_owners.get(owner_id, {}) as Dictionary
	if not owned.is_empty():
		var remaining: int = int(owned.get("count", 1)) - 1
		if remaining > 0:
			owned["count"] = remaining
			_slippery_owners[owner_id] = owned
			return
		_slippery_owners.erase(owner_id)
		# Baseline captured by the first owner governs the restore.
		if owned.has("prev_speed"):
			rec["slip_prev_speed"] = owned["prev_speed"]
			rec["slip_applied_speed"] = owned["applied_speed"]
		if owned.has("prev_jump"):
			rec["slip_prev_jump"] = owned["prev_jump"]
	elif not bool(rec.get("slip_owned", false)):
		# No registry entry (e.g. legacy rec): fall through to per-rec restore.
		pass
	else:
		return
	if body == null or not is_instance_valid(body):
		return
	# Restore only while our applied value is still live; if the ward owner
	# overwrote speed_multiplier meanwhile, leave it (its tick-reset to 1.0
	# on expiry is the thief owner's contract — known single-var seam limit:
	# a ward slow + slippery overlap cannot stack in the port today).
	if rec.has("slip_applied_speed") and body.get("speed_multiplier") != null:
		if is_equal_approx(float(body.get("speed_multiplier")), float(rec["slip_applied_speed"])):
			var prev: float = float(rec.get("slip_prev_speed", 1.0))
			body.set("speed_multiplier", prev)
			if body.has_signal("speed_multiplier_changed"):
				body.emit_signal("speed_multiplier_changed", prev)
	if rec.has("slip_prev_jump") and body.get("jump_velocity") != null:
		if is_equal_approx(float(body.get("jump_velocity")), 0.0):
			body.set("jump_velocity", float(rec["slip_prev_jump"]))


## Port-only: _on_body_exited() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_body_exited(body: Node) -> void:
	if body == null:
		return
	var iid: int = body.get_instance_id()
	var rec_v: Variant = _inside.get(iid, null)
	if rec_v is Dictionary and str((rec_v as Dictionary).get("kind", "")) == "player":
		_restore_player_slippery(body, rec_v as Dictionary)
	_inside.erase(iid)


## Port-only: _exit_tree() Godot tree lifecycle glue; no shipped counterpart
func _exit_tree() -> void:
	# Puddle freed while the player stands in it: hand the vars back.
	for iid_v: Variant in _inside.keys():
		var rec_e: Dictionary = _inside[iid_v] as Dictionary
		if str(rec_e.get("kind", "")) == "player":
			var body_v: Variant = rec_e.get("body", null)
			if is_instance_valid(body_v):
				_restore_player_slippery(body_v as Node, rec_e)


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(delta: float) -> void:
	ttl -= delta
	_age_s += delta
	if ttl <= 0.0:
		queue_free()
		return
	_tick_s += delta
	while _tick_s >= 0.5:
		_tick_s -= 0.5
		_tick_bands(0.5)
		_reapply_inhibitor()


## Banded ticks: AllCharacters damage 5-25/s across 25-500 cm/s (linear,
## disabled below 25); NPC knockdown on the authored 2.0 s entry interval.
## Steam: BP_MagicSlime_PuddleCluster damage bands (header); 5-25/s + knockdown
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
			# NPCsOnly band 0-350 cm/s: damage 5/s (PUDDLE_DAMAGE) + knockdown
			# GE on the authored 2.0 s ApplicationInterval (enter chance 1.0).
			if vel_cm <= 350.0:
				# 07-57: guards have NO take_damage — guard_ai.apply_damage
				# (:2547) -> take_knockout (:2522: health -= dmg; lethal ->
				# knock_out, non-lethal -> alerted + combat_hit noise), so
				# the authored 5/s lands via apply_damage. Civilians
				# take_damage directly (civilian_npc.gd:279; lethal ->
				# downed, their down equivalent).
				if body.has_method("take_damage"):
					body.call("take_damage", PUDDLE_DAMAGE * dt)
				elif body.has_method("apply_damage"):
					body.call("apply_damage", PUDDLE_DAMAGE * dt)
				# 07-59 re-arm (replaces the one-shot knockdown_done latch):
				# a guard who wakes inside the puddle re-slips every 2.0 s.
				# knock_out(10.0) first so play_slip sees KNOCKED_OUT and
				# skips its bare curve-duration knock_out (07-58 hazard).
				if _age_s >= float(rec.get("next_kd", 0.0)):
					rec["next_kd"] = _age_s + SLIP_KNOCKDOWN_INTERVAL_S
					_inside[iid_v] = rec
					if body.has_method("knock_out"):
						body.call("knock_out", SLIP_KNOCKDOWN_DURATION)
					if body.has_method("play_slip"):
						body.call("play_slip")
		else:
			# AllCharacters band 25-500 cm/s: 5-25/s linear, disabled below 25.
			# Kind "player" intentionally stays in this band (07-55 inclusion
			# TERMINAL — the thief is NOT exempted); its slippery GE is
			# applied separately on enter/exit above.
			if vel_cm < 25.0:
				continue
			var t: float = clampf((vel_cm - 25.0) / 475.0, 0.0, 1.0)
			var dps: float = lerpf(5.0, 25.0, t)
			if body.has_method("take_damage"):
				body.call("take_damage", dps * dt)
	# Documented skips retained: friction/braking x0 legs of
	# GE_MagicSlime_Slippery_Player (no thief var seam; steer hardcode) and
	# puddle health decay from angle/weather (07-53). Never faked.
