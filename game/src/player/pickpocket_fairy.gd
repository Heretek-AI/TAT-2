extends Node3D

## Pickpocket fairy follow-actor (Sprint Wave-3 W2, audit 05 P1).
##
## Authored (BP_PickpocketFairy_FollowActor CDO, verified):
##   FairySpeed 450 cm/s, FairyLifeDuration 20.0 s,
##   MaximumFacingAngleToBlock 30 deg, DelayedStartTime 0.2 s,
##   Minor Loot Chance 1.0 / Major Loot Chance 6.0 (relative weights),
##   DefaultPickpocketFailureMode DropOnGroundBySource,
##   PlayFairyChase loop while chasing.
## The fairy is a PERSISTENT follow actor: it chases the mark, steals
## key/loot from the mark's INVENTORY (not nearest world loot in an
## invented 10 m radius). The 05-41 toggleable-by-fairy verb is wired
## in _arrive() as a guarded seam (fires only when the mark or an
## ancestor sets `toggleable_by_fairy` meta / `_toggleableByFairy`
## property true; UE ATATPowerSource TAT.hpp:5776, DT_GearMetadata
## Pickpocket "flip switches at a distance") -- scoped-out note: NO
## port actor yet sets that flag, so the verb is inert until one does.
## Blocked-angle (30 deg: the mark facing the thief) and lifetime expiry
## are the authored failure modes. The old port tap-cast an orb to a
## snapshot point and looted world loot nearby -- replaced here.
##
## Hold-to-acquire contract (05-40): the thief's primary-action path arms
## the 0.5 s hold and calls deploy() only after the hold completes; this
## actor owns flight + steal only (it never sees the hold itself).
const FAIRY_SPEED_M_S: float = 4.5  # 450 cm/s authored
const FAIRY_LIFE_S: float = 20.0  # authored
const BLOCK_ANGLE_DEG: float = 30.0  # authored MaximumFacingAngleToBlock
const DELAYED_START_S: float = 0.2  # authored DelayedStartTime
const MINOR_LOOT_CHANCE: float = 1.0  # authored relative weight
# 05-38 / N1 RESOLVED (cycle5 N1_NATIVE.md): the native
# UTATLootInventoryComponent::GetRandomLootItem body @0x145079700
# (TAT.hpp:10829; exec stub @0x1450952f0; loot string VA 0x1481bf868 --
# 0x1481bec68 is IsLargeCarry) treats the two chances as RELATIVE WEIGHTS:
# absent tier weight forced 0, total = sum of clamped weights, tier picked
# by cumulative walk on rand01*total, then a uniform index inside the tier.
# NOT percent-vs-100 rolls. Single-slot fold below (ported pocket holds
# one item) keeps the tier test in _pick_loot_type() -- see its comment.
# Owner values ARE proven: fairy CDO Major 6.0 (GA Major 3.0 is dead --
# 0 GetRandomLootItem calls in GA bytecode).
const MAJOR_LOOT_CHANCE: float = 6.0  # authored relative weight

var mark: Node3D = null
var thief: Node = null
## FX-PARSE F4: authored death system recorded by _fail (observable seam
## for suites; the live leg requests it through VfxManager below).
var last_death_system: String = ""
var _age_s: float = 0.0
var _arrived: bool = false
var _failed: bool = false

# 05-42 STILL_UNVERIFIED presentation values (no UE CDO source; mesh-bounds
# citation absent): target offset UP*1.2, arrive distance 0.35, spawn
# offset UP*1.3, sphere r=0.09, omni 0.35 / range 3.0. Values kept as-is.


## Steam: BP_PickpocketFairy_FollowActor CDO FairySpeed 450cm/s, FairyLifeDuration 20.0s,
## DelayedStartTime 0.2s
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json) —
## flight integration port-only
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


## Port-only: spawn/presentation seam (mesh/light values STILL_UNVERIFIED; steal contract authored)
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


## Steam: BP_PickpocketFairy_FollowActor MaximumFacingAngleToBlock 30deg
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json)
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


## Steam: BP_PickpocketFairy_FollowActor TryPickpocketLoot (bytecode export .28;
## extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json)
func _arrive() -> void:
	_arrived = true
	# 05-41 toggleable-by-fairy verb (guarded; see header scoped-out note:
	# no port actor sets the flag yet, so this stays inert for now).
	var toggle_target: Node = _find_toggleable_by_fairy()
	if toggle_target != null:
		_play_pickpocket_cue("pickpocket_success")
		if toggle_target.has_method("toggle"):
			toggle_target.call("toggle")
		elif toggle_target.has_method("interact") and thief != null:
			toggle_target.call("interact", thief)
		queue_free()
		return
	# CR457 #04: guards carry their item in an inventory dict (guard_ai
	# carried_item: {kind:"key"|...}) behind the explicit
	# has_carried_item()/steal_carried_item() API, and the CarriedItemNode
	# proxy lives under visual_root (never a direct child). Steal through
	# the API when the mark exposes it.
	# C3-1 (cycle3_fairy_civilian.md): bytecode flow of
	# BP_PickpocketFairy_FollowActor.TryPickpocketLoot (export .28):
	# GetRandomLootItem(Minor/Major Loot Chance) is rolled FOUR times
	# (stmts 5/6, 11, 20->JumpIfNot[892]); EVERY fail path jumps to
	# stmt24 @892 TryPickpocketKey, whose FindRandomItemOfCategory
	# (Item.Key, params tag+stackId only -- NO chance arg) transfers the
	# key deterministically. So: loot pockets roll the authored chances
	# (Minor 1.0 / Major 6.0 relative weights, N1 native @0x145079700),

	# a failed loot roll falls through to the key try, and key pockets
	# never roll at all. Port single-slot pocket fold: kind dispatch --
	# _try_loot_leg declines key pockets untouched (no randf consumed),
	# _try_key_leg then awards the key unconditionally. A failed loot
	# roll on a non-key pocket finds no key and transfers NOTHING
	# (DropOnGroundBySource in UE is only the AuthorityMoveLoot failure
	# disposition argument, never a failed-roll drop; GotLoot=false just
	# plays NoLoot cues). steal_carried_item() is called at most once.
	if (
		mark != null
		and mark.has_method("has_carried_item")
		and mark.has_method("steal_carried_item")
	):
		if bool(mark.call("has_carried_item")):
			var transferred: bool = _try_loot_leg()
			if not transferred:
				transferred = _try_key_leg()
			if transferred:
				_play_pickpocket_cue("pickpocket_success")
			else:
				_play_pickpocket_cue("pickpocket_fail")
		queue_free()
		return
	# Steal from the mark's INVENTORY (authored): key/loot the mark carries.
	# Non-guard marks keep the direct-child loot proxy path below. The roll
	# is the N1 native relative-weight walk (Minor 1.0 / Major 6.0 weights,
	# single-slot fold -- see _pick_loot_type); the proxy's own tier is the
	# only present tier.
	# C3-1: a failed proxy roll transfers NOTHING and drops NOTHING --
	# the pre-fix DropOnGroundBySource detach-on-fail was invented (UE
	# uses that mode only as the AuthorityMoveLootToOtherInventory
	# failure disposition, never as a failed-roll drop).
	var stolen: Node3D = _find_mark_inventory_item()
	if stolen != null:
		var is_major: bool = bool(stolen.get_meta("is_major_loot", false))
		var picked: int = _pick_loot_type(not is_major, is_major)
		if picked != 0:
			if stolen.has_method("interact") and thief != null:
				stolen.call("interact", thief)
				_play_pickpocket_cue("pickpocket_success")
			else:
				_play_pickpocket_cue("pickpocket_fail")
		else:
			_play_pickpocket_cue("pickpocket_fail")
	queue_free()


## Steam: UTATLootInventoryComponent::GetRandomLootItem native @0x145079700
## (exec stub @0x1450952f0; TAT.hpp:10829)
## Native semantics (N1_NATIVE.md): absent tier weight forced 0, total =
## sum of clamped weights, tier by cumulative walk on rand01*total, then a
## uniform index inside the tier. The port pocket holds ONE item, so the
## two-tier table collapses to the present tier only: minor_present /
## major_present come from the pocket's authored type (never cash value),
## the walk consumes exactly one randf (rand01), and the pick is the sole
## item (uniform index over count 1). Empty pocket / both weights 0 ->
## no pick (native returns falsey with outType 0 / outIndex -1). Returns
## 0 = none, 1 = MinorLoot, 2 = MajorLoot (ETATLootType).
## Steam: UTATLootInventoryComponent::GetRandomLootItem native @0x145079700 (TAT.hpp:10829;
## docs/loop/cycle5/N1_NATIVE.md)
static func _pick_loot_type(minor_present: bool, major_present: bool) -> int:
	var w_minor: float = MINOR_LOOT_CHANCE if minor_present else 0.0
	var w_major: float = MAJOR_LOOT_CHANCE if major_present else 0.0
	w_minor = maxf(w_minor, 0.0)
	w_major = maxf(w_major, 0.0)
	var total: float = w_minor + w_major
	if total <= 0.0:
		return 0
	var roll: float = randf() * total
	# Native walk admits the first entry with roll <= cumulative; with
	# w_minor == 0 that admits a zero roll into the absent tier, so guard
	# each tier on its own weight instead of the bare cumulative test.
	if w_minor > 0.0 and roll <= w_minor:
		return 1
	if w_major > 0.0:
		return 2
	return 0


## Steam: UTATLootInventoryComponent::GetRandomLootItem native @0x145079700 (TAT.hpp:10829;
## docs/loop/cycle5/N1_NATIVE.md)
func _try_loot_leg() -> bool:
	# Bytecode TryPickpocketLoot: roll the authored loot chance on the
	# mark's loot pocket; transfer ONLY on a pass. Key pockets are not
	# loot -- decline WITHOUT consuming randf so the caller falls through
	# to the deterministic key leg (JumpIfNot[892] shape).
	var peek: Dictionary = mark.get("carried_item") as Dictionary
	if str(peek.get("kind", "")) == "key":
		return false
	# Authored selector is the pocket's loot TYPE (GetRandomLootItem out
	# ETATLootType), carried on the guard pocket as tier/authored type or an
	# explicit major flag. Cash value never selects the tier; an untyped
	# pocket fails closed to the minor tier.
	var loot_type: String = (
		str(peek.get("authored_loot_type", peek.get("tier", peek.get("loot_type", "")))).to_lower()
	)
	var is_major_pocket: bool = (
		bool(peek.get("is_major", peek.get("is_major_loot", false)))
		or loot_type == "major"
		or loot_type.ends_with("majorloot")
	)
	# Single-slot fold: only the pocket's own tier is present in the bag
	# (absent tier weight 0 -- N1 native). Untyped pockets fail closed to
	# the minor tier, as before.
	var picked: int = _pick_loot_type(not is_major_pocket, is_major_pocket)
	if picked != 0:
		# PR#459 #54: propagate the actual transfer result — a refused lift
		# (e.g. duplicate key, guard_ai.gd steal_carried_item) returns {}
		# and must not play the success cue. Nonempty dict == transferred.
		var lifted: Variant = mark.call("steal_carried_item")
		return lifted is Dictionary and not (lifted as Dictionary).is_empty()
	return false


## Steam: BP_PickpocketFairy_FollowActor TryPickpocketKey deterministic (bytecode comment;
## extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json)
func _try_key_leg() -> bool:
	# Bytecode TryPickpocketKey (stmt24 @892 fallthrough_target too):
	# FindRandomItemOfCategory(Item.Key) -> AuthorityAddItem ->
	# AuthorityRemoveItem. Deterministic: NO chance roll, no randf.
	# Single-slot port pocket: succeeds only when the carried item IS
	# the key; a loot pocket that failed its roll finds no key here
	# and nothing transfers (authored NoLoot outcome, no drop).
	if mark == null or not bool(mark.call("has_carried_item")):
		return false
	var peek: Dictionary = mark.get("carried_item") as Dictionary
	if str(peek.get("kind", "")) != "key":
		return false
	# PR#459 #54: nonempty result only — a duplicate-key refusal ({})
	# must fall through to the fail cue, not claim a transfer.
	var lifted_key: Variant = mark.call("steal_carried_item")
	return lifted_key is Dictionary and not (lifted_key as Dictionary).is_empty()


## Port-only: guarded inert seam (no port actor sets toggleable_by_fairy; ATATPowerSource
## TAT.hpp:5776 cited in header)
func _find_toggleable_by_fairy() -> Node:
	# 05-41: walk mark -> parents; an actor opts in via `toggleable_by_fairy`
	# meta or an `_toggleableByFairy` property set true (UE
	# ATATPowerSource._toggleableByFairy:5776). Absent everywhere today.
	var n: Node = mark
	while n != null:
		# n.get() on a missing property returns null and bool(null) is a
		# runtime error in GDScript, so test identity before bool().
		if bool(n.get_meta("toggleable_by_fairy", false)) or n.get("_toggleableByFairy") == true:
			return n
		n = n.get_parent()
	return null


## Port-only: mark-inventory proxy search glue
func _find_mark_inventory_item() -> Node3D:
	if mark == null:
		return null
	# Non-guard marks (no inventory API): search the whole subtree, since
	# carried proxies may nest under a visual root (CR457 #04 shape note).
	var stack: Array[Node] = [mark]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for child: Node in cur.get_children():
			stack.append(child)
			if child is Node3D and child.has_method("interact"):
				var c3: Node3D = child as Node3D
				if c3.is_in_group("loot") and not c3.get_meta("collected", false):
					return c3
	return null


## UE-AUDIO pickpocket result cues (Play_PickpocketingTool_Success/Failure).
## Fired at the exact authored outcomes: a transfer in _arrive (success) and
## the _fail() terminal paths (blocked/lifetime/mark_freed). AudioManager is
## an autoload lookup so isolated fixtures without it stay inert.
## Port-only: AudioManager dispatch glue
func _play_pickpocket_cue(cue: String) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var am: Node = tree.root.get_node_or_null("AudioManager")
	if am != null and am.has_method("play_cue"):
		am.call("play_cue", cue, global_position)


## Steam: BP_PickpocketFairy_FollowActor FairyDeathSystem/PlayFairyDeath
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json)
func _fail(reason: String) -> void:
	_failed = true
	_play_pickpocket_cue("pickpocket_fail")
	# FX-PARSE F4: authored fairy death leg. BP_PickpocketFairy_FollowActor
	# CDO binds FairyDeathSystem = NS_Pickpocket_Destroyed and
	# PlayFairyDeath = Play_PickpocketingTool_Fairy_Death
	# (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/
	# BP_PickpocketFairy_FollowActor.json); both resolve in the generated
	# catalogues (vfx/systems.json, audio_events.json).
	last_death_system = "NS_Pickpocket_Destroyed"
	if ClassDB.class_exists("VfxManager"):
		VfxManager.request_niagara_system(last_death_system, self, global_position)
	var tree: SceneTree = get_tree()
	if tree != null:
		var am: Node = tree.root.get_node_or_null("AudioManager")
		if am != null and am.has_method("fire_event"):
			am.call("fire_event", "Play_PickpocketingTool_Fairy_Death", global_position)
	# 05-39: the invented 5.0 m / FAIRY_FAIL_RADIUS_M NoiseBus emit is
	# DELETED -- no FailRadius/Noise property exists on the
	# BP_PickpocketFairy_FollowActor or GA_Pickpocket_AcquireTarget CDOs
	# (0 hits across all six Pickpocket JSONs). Warning only.
	push_warning("[pickpocket_fairy] failed (%s); mark alerted" % reason)
	queue_free()
