extends Node3D

## Pickpocket fairy follow-actor (Sprint Wave-3 W2, audit 05 P1).
##
## Authored (BP_PickpocketFairy_FollowActor CDO, verified):
##   FairySpeed 450 cm/s, FairyLifeDuration 20.0 s,
##   MaximumFacingAngleToBlock 30 deg, DelayedStartTime 0.2 s,
##   Minor Loot Chance 1.0 / Major Loot Chance 6.0 (roll thresholds),
##   DefaultPickpocketFailureMode DropOnGroundBySource,
##   PlayFairyChase loop while chasing.
## The fairy is a PERSISTENT follow actor: it chases the mark, steals
## key/loot from the mark's INVENTORY (not nearest world loot in an
## invented 10 m radius), and can toggle interactables at distance.
## Blocked-angle (30 deg: the mark facing the thief) and lifetime expiry
## are the authored failure modes. The old port tap-cast an orb to a
## snapshot point and looted world loot nearby -- replaced here.
##
## Hold-to-acquire: GA_Pickpocket_AcquireTarget ("[Hold] Acquire Target")
## arms the cast; the thief releases to deploy. The hold plumbing lives in
## thief_character (interact hold); this actor only owns flight + steal.
const FAIRY_SPEED_M_S: float = 4.5  # 450 cm/s authored
const FAIRY_LIFE_S: float = 20.0  # authored
const BLOCK_ANGLE_DEG: float = 30.0  # authored MaximumFacingAngleToBlock
const DELAYED_START_S: float = 0.2  # authored DelayedStartTime
const MINOR_LOOT_CHANCE: float = 1.0  # authored roll threshold (%)
const MAJOR_LOOT_CHANCE: float = 6.0  # authored roll threshold (%)

var mark: Node3D = null
var thief: Node = null
var _age_s: float = 0.0
var _arrived: bool = false
var _failed: bool = false


func _physics_process(delta: float) -> void:
	if _arrived or _failed:
		return
	_age_s += delta
	if _age_s < DELAYED_START_S:
		return
	if _age_s >= FAIRY_LIFE_S:
		_fail("lifetime")
		return
	if mark == null or not is_instance_valid(mark):
		_fail("mark_freed")
		return
	# Authored blocked test: mark facing the thief within 30 deg.
	if _is_blocked():
		_fail("blocked")
		return
	var target_pos: Vector3 = mark.global_position + Vector3.UP * 1.2
	var to: Vector3 = target_pos - global_position
	var dist: float = to.length()
	if dist <= 0.35:
		_arrive()
		return
	# Chase at authored FairySpeed; never tunnel past the mark.
	var step: float = minf(FAIRY_SPEED_M_S * delta, dist)
	global_position += to.normalized() * step


static func deploy(
	parent: Node,
	from_pos: Vector3,
	p_mark: Node3D,
	p_thief: Node,
) -> Node3D:
	var script_res := load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy: Node3D = script_res.new() as Node3D
	fairy.mark = p_mark
	fairy.thief = p_thief
	if parent != null:
		parent.add_child(fairy)
	fairy.global_position = from_pos + Vector3.UP * 1.3
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.09
	sm.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.85, 1.0)
	mat.emission_energy_multiplier = 1.2
	sm.material = mat
	mi.mesh = sm
	fairy.add_child(mi)
	var omni := OmniLight3D.new()
	omni.light_color = Color(0.65, 0.88, 1.0)
	omni.light_energy = 0.35
	omni.omni_range = 3.0
	fairy.add_child(omni)
	return fairy


func _is_blocked() -> bool:
	if thief == null or not is_instance_valid(thief) or not (thief is Node3D):
		return false
	var to_thief: Vector3 = (thief as Node3D).global_position - mark.global_position
	to_thief.y = 0.0
	if to_thief.length() < 0.05:
		return false
	var gf: Vector3 = -mark.global_transform.basis.z
	gf.y = 0.0
	if gf.length() < 0.05:
		return false
	return rad_to_deg(gf.normalized().angle_to(to_thief.normalized())) <= BLOCK_ANGLE_DEG


func _arrive() -> void:
	_arrived = true
	# Steal from the mark's INVENTORY (authored): key/loot the mark carries.
	# Guard inventory shape: guards carry keys in GameState-style dicts or
	# pickup nodes parented under them; loot items parented to the mark are
	# the authored steal candidates. Chance rolls use the authored
	# thresholds (Minor 1.0 / Major 6.0 percent); a failed roll drops the
	# item on the ground by source (authored failure mode) instead of
	# vanishing it. Toggleable interactables are NOT part of the arrival
	# contract here (distance toggle is a separate authored verb on the
	# tool, not the fairy follow actor).
	var stolen: Node3D = _find_mark_inventory_item()
	if stolen != null:
		var is_major: bool = bool(stolen.get_meta("is_major_loot", false))
		var chance: float = MAJOR_LOOT_CHANCE if is_major else MINOR_LOOT_CHANCE
		var roll: float = randf() * 100.0
		if roll <= chance or chance >= 100.0:
			if stolen.has_method("interact") and thief != null:
				stolen.call("interact", thief)
		else:
			# DropOnGroundBySource: detach to the world at the mark's feet.
			var p: Node = stolen.get_parent()
			if p != null:
				p.remove_child(stolen)
				var host: Node = get_parent()
				if host != null:
					host.add_child(stolen)
					stolen.global_position = mark.global_position + Vector3(0.0, 0.3, 0.0)
	queue_free()


func _find_mark_inventory_item() -> Node3D:
	if mark == null:
		return null
	# Prefer an explicit carried-key/loot child (group "loot" under mark),
	# else the first loot-group child of the mark.
	for child: Node in mark.get_children():
		if child is Node3D and child.has_method("interact"):
			var c3: Node3D = child as Node3D
			if c3.is_in_group("loot") and not c3.get_meta("collected", false):
				return c3
	return null


func _fail(reason: String) -> void:
	_failed = true
	# Authored failure stimulus: spotted at the mark (same tag the port has
	# always used for a blocked fairy; radius is the port's documented
	# FAIRY_FAIL_RADIUS_M constant on the thief, resolved via the thief).
	var nb: Node = get_node_or_null("/root/NoiseBus")
	if nb != null and nb.has_method("emit_noise") and mark != null and is_instance_valid(mark):
		var radius: float = 5.0
		if thief != null and is_instance_valid(thief):
			var fr: Variant = thief.get("FAIRY_FAIL_RADIUS_M")
			if fr is float or fr is int:
				radius = float(fr)
		var src: Node = thief if (thief != null and is_instance_valid(thief)) else self
		nb.call("emit_noise", mark.global_position, radius, src, "pickpocket_spotted")
	push_warning("[pickpocket_fairy] failed (%s); mark alerted" % reason)
	queue_free()
