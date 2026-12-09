extends Node3D
## Real swinging door built from extracted UE data (one node per
## TATSwingingDoorPivotComponent, see tools/parse_tables.py).
##
## The door root sits at the authored pivot world transform (pos + basis from
## the .tatlevel.json swinging_doors entry). A child pivot node carries one
## MeshInstance3D per leaf at its authored relative transform (real GLB +
## materials resolved through the level loader's existing
## _get_mesh_and_shape/get_material_for_ue path) plus one AnimatableBody3D
## (sync_to_physics) + BoxShape3D collider per leaf, so collision rotates
## with the door. Past OPEN_DISABLE_DEG the leaf shapes are disabled
## (deferred) and the leaf layer is 0 so the open doorway never blocks;
## closing re-enables them. Frame/jamb stay StaticBody3D level collision.
## interact() toggles a 90-degree swing around the pivot's local up axis over
## ~0.4 s; only the pivot rotates (no physics teleport), closing returns to 0,
## and repeated toggles are ignored while the tween runs.
##
## Close-while-occupied contract (todo 6, behavior of record): closing only
## rotates the pivot back to 0 and re-enables the leaf shapes; occupants are
## never moved or teleported — a body standing in the doorway is simply
## overlapped by the re-enabled leaf until it steps out.

signal lockpick_updated(active: bool, progress: float, lock_level: int)

const LockableDoorScript := preload("res://src/interact/lockpick_table.gd") # W4: statics extracted; door class deleted
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const _VfxManager := preload("res://src/core/vfx_manager.gd")
const ReactionRoles := preload("res://src/ai/reaction_roles.gd")

## Sprint Wave-3 W2 (audit 07 + appendix_native_door): AUTHORED-EXACT.
## ATATSwingingDoor native defaults (constructor immediates, Tier-2 RE):
## _closedAngle 0.0, _openFrontAngle -90.0, _openBackAngle +90.0,
## _swingDuration 0.4 s (exact 0x3ecccccd), broken multiplier 2.0.
## Fields are CPF_Edit only (not Blueprint-visible) -- which is why cooked
## assets lack them. The port's 90 deg / 0.4 s is authored-exact; relabelled,
## no numeric change. (Dormant lockable_door 88 deg/0.35 s is refuted --
## deleted in Wave 4 purge.)
## Half-turn swing target in radians (90 degrees about pivot-local +Y).
const OPEN_YAW_RAD: float = PI * 0.5
## Swing duration in seconds (matches the authored door feel).
const SWING_SEC: float = 0.4
## Past this pivot yaw the open leaf must not block the doorway.
const OPEN_DISABLE_DEG: float = 70.0
## W7H: authored AI.Stim.Hearing.OpeningCreak MaxRange (5 m, hearing.json). A
## swing is the noise; the base value is only the mirror for the legacy path,
## the authored row supplies the radius the guard actually gets.
const OPENING_CREAK_M: float = 5.0
## W10-A defect 8 (NOT REPRODUCED — the port is already faithful): the authored
## value of `_lockConfig.CanBeLockpicked` when a record authors no such key.
## The dump serialises a DELTA against the archetype, so an absent property
## means "inherit", not "false" (build/qa/w10/re-1-locks.md §2). `TATSwingingDoor`
## is native (`/Script/TAT`) and no `/Script` package is dumped, so its C++
## initialiser is unreadable (§3.4) — but the resolved value is forced to `true`
## by the same-class FTUE door `BP_Res_Int_Doorway_C`, which writes
## `CanBeLockpicked: false` explicitly on object #53 of
## `Maps/FTUE/FTUE_Building_SpawnArea.json`: a delta serializer would have
## dropped that write if the inherited value were already `false` (§3.2), and
## 33 placed actors author `false` while not one authors `true` (§3.1).
## Named and branched on so an absent flag is DELIBERATELY the authored default
## rather than an `else` accident. Do not flip this to `false`: see §7.1.
const AUTHORED_CAN_BE_LOCKPICKED_DEFAULT: bool = true

## Authored SawIncorrectObject sender identity (`DT_ReactionEvents` row
## `SawIncorrectObject`, verified against
## `extracted/json/AI/Data/DT_ReactionEvents.json`): the wrong-object event
## targets this actor class (`/Script/TAT.TATSwingingDoor`), the default role
## is None, and the conditional role is `AI.Behavior.Role.Fixer` (max 1,
## grace 0.0 s). The guard-side claimant (sight of a wrong-state door) is
## unwired — guard_ai is owned by #89 — so this is the sender half: the door
## announces the event into the registry and a future listener claims Fixer
## through `ReactionRoles.claim_fixer`. No invented values: row name, target
## path and role tag are the authored strings, caps live in reaction_roles.
const SAW_INCORRECT_OBJECT_ROW := "SawIncorrectObject"
const SAW_INCORRECT_OBJECT_TARGET := "/Script/TAT.TATSwingingDoor"
const SAW_INCORRECT_OBJECT_FIXER_TAG := "AI.Behavior.Role.Fixer"

var door_entry: Dictionary = {}
var level_loader: Node = null
var pivot: Node3D = null
var is_open: bool = false
@export var locked: bool = false
@export var lock_level: int = 0
## B1 #334: key lock state, tracked separately from `locked` (suite 101/114:
## an unpickable `can_lockpick == false` record must leave `locked == false`).
## `key_locked` is true only for the unpickable + KeyTag case (key-only doors
## and vault doors); pickable `locked` doors are unaffected.
var key_locked: bool = false
var key_tag: String = ""
## Authored `_lockConfig` band from the record (0 = the record authors none).
## S21's porch doors author `MinLockLevel 2 / MaxLockLevel 3`
## (`Building_Guildhall_POI` BP_Manor_Porch_Door_8x8_C_0/1 `_lockConfig`).
var authored_min_lock_level: int = 0
var authored_max_lock_level: int = 0
var lockpick_progress: float = 0.0
var is_lockpicking: bool = false

var _valid: bool = false
var _tweening: bool = false
var _tween: Tween = null
var _lockpick_actor: Node = null
## Leaf movers toggled by open angle (frame/jamb stay static level bodies).
var _leaf_bodies: Array = []
var _leaf_disabled: bool = false
## W9-P2 B2: authored locks this port deliberately does not apply, counted per
## reason+class (printed once per class). Reasons: `unpickable` (explicit
## `CanBeLockpicked == false`; the port has no key inventory) and `window` (no
## window interaction; the door prepass also resolves swinging pivots on window
## actors). W10-A defect 8 label correction: the reason used to be `key_only`,
## but the authored flag does not mean "needs a key" — 26 of the 33 placed
## explicit-false actors carry no KeyTag at all
## (build/qa/w10/re-1-locks.md §3.3).
static var _lock_excluded: Dictionary = {}


func _note_lock_exclusion(reason: String, p_class: String) -> void:
	var key: String = reason + "|" + p_class
	var seen: int = int(_lock_excluded.get(key, 0))
	_lock_excluded[key] = seen + 1
	if seen == 0:
		print("[swinging_door] authored lock not applied (", reason, "): ", p_class)


static func lock_exclusions() -> Dictionary:
	return _lock_excluded.duplicate()


## W10-A defect 8: the authored `CanBeLockpicked == false` bucket, reason key
## `unpickable`. Prefer this name; `key_only` was a mislabel (26 of the 33
## explicit-false actors have no KeyTag — build/qa/w10/re-1-locks.md §3.3).
static func unpickable_exclusions() -> Dictionary:
	var out: Dictionary = {}
	for k: String in _lock_excluded:
		if k.begins_with("unpickable|"):
			out[k.trim_prefix("unpickable|")] = int(_lock_excluded[k])
	return out


## Deprecated alias of `unpickable_exclusions()` (W10-A defect 8 label rename).
## Kept so callers written before the rename — e.g. tests/test_w9p2_locks.gd,
## which must not be edited — keep reading the same per-class tally.
static func key_only_exclusions() -> Dictionary:
	return unpickable_exclusions()


func set_locked(p_locked: bool, p_lock_level: int = 1) -> void:
	locked = p_locked
	# Wave2 Lane E D8: an authored level-0 lock stays level 0.
	lock_level = clampi(p_lock_level, 0, LockableDoorScript.table_max_lock_level()) if p_locked else 0
	lockpick_progress = 0.0
	is_lockpicking = false


func get_minigame_variation() -> Dictionary:
	if lock_level <= 0:
		return {}
	return LockableDoorScript.minigame_variation_for_level(lock_level, 0)


func get_minigame_track() -> Dictionary:
	if lock_level <= 0:
		return {}
	return LockableDoorScript.minigame_track_for_level(lock_level, 0)


func get_track_duration() -> float:
	return float(get_minigame_track().get("duration_s", 0.0))


## Must be called before add_child (like world_pickup.setup). Applies the
## pivot world transform immediately; visuals/colliders are built in _ready.
func configure(entry: Dictionary, loader: Node) -> void:
	door_entry = entry
	level_loader = loader
	# W9-P2 B2 authored locks only, same labelled port decision as
	# loot_container.configure: a record's level = its authored
	# `_lockConfig.MaxLockLevel` cap (no `LockLevel` exists anywhere in the
	# dump), clamped by set_locked to the authored door cap
	# (interactables.json doors.max_lock_level = 4); `locked` with no authored
	# cap locks at 1. `locked` absent/false stays unlocked.
	# W10-A defect 8: the lockpick gate is the authored `CanBeLockpicked`, and an
	# absent flag is DELIBERATELY `AUTHORED_CAN_BE_LOCKPICKED_DEFAULT` (`true`,
	# see the constant; build/qa/w10/re-1-locks.md §2-§3). A bool is taken
	# literally; anything else (absent) resolves to the authored default.
	# The prison doorway (BP_Prison_WallA_DoorwayB2_6x6_C,
	# `StaticMeshActor_528`) authors a KeyTag and `_locked: true` but no
	# CanBeLockpicked, so it is pickable by authorship and locks at the 1
	# fallback. Do not turn that into a key-only rule: it contradicts 7 other
	# locked doors that carry a key, and this actor binds no KeyItemInfo, so
	# key-only would be unopenable (re-1-locks.md §4.1, §7.1).
	# Unpickable doors (explicit `CanBeLockpicked == false`: the 3
	# BP_VaultDoor_Sliding_C and the Res/FTUE apartment doorway) are excluded —
	# the port has no key inventory and such a lock would soft-lock the route.
	# Window actors are excluded too: the swinging-door prepass also resolves
	# pivots on window Blueprints (8 of the 8 authored-locked windows are in
	# OldManor_Geo swinging_doors records), and the port has no window
	# interaction, so an authored window lock would be dead state.
	# `scene_locked` (SceneVariant Locks.Doors) is supplied by mission_controller
	# and is a separate branch; it does not come through this dict.
	# The authored lock band travels with every record, locked or not: a
	# `[HOLD] LOCK` on an authored-unlocked door must never invent a level
	# outside it (S21's porch doors author MinLockLevel 2 / MaxLockLevel 3 and
	# the old fallback re-locked them at Lv1, below the authored minimum).
	var auth_max_v: Variant = entry.get("max_lock_level", null)
	var auth_min_v: Variant = entry.get("min_lock_level", null)
	var auth_max: int = int(auth_max_v) if (auth_max_v is int or auth_max_v is float) else 0
	var auth_min: int = int(auth_min_v) if (auth_min_v is int or auth_min_v is float) else 0
	authored_max_lock_level = clampi(auth_max, 0, LockableDoorScript.table_max_lock_level())
	authored_min_lock_level = clampi(auth_min, 0, authored_max_lock_level)
	if entry.get("locked") == true:
		var cls_name: String = str(entry.get("class", ""))
		var can_pick: bool = AUTHORED_CAN_BE_LOCKPICKED_DEFAULT
		var can_pick_v: Variant = entry.get("can_lockpick", null)
		if can_pick_v is bool:
			can_pick = bool(can_pick_v)
		# B1 #334: the key-only shape (explicit CanBeLockpicked == false with a
		# KeyTag) is key-locked, not pick-locked: locked stays false (suite
		# 101/114) and GameState.has_stolen_key() gates the swing.
		key_tag = str(entry.get("key_tag", ""))
		key_locked = false
		if cls_name.to_lower().find("window") >= 0:
			_note_lock_exclusion("window", cls_name)
		elif not can_pick:
			_note_lock_exclusion("unpickable", cls_name)
			if key_tag != "":
				key_locked = true
		else:
			# Sprint Wave-3 W2 (audit 07 P1 #5): cap is a CEILING, not the
			# level. No per-instance level exists in the dumps; level = 1
			# clamped into [authored_min, authored_max] when authored.
			var cap_lvl: int = int(entry.get("max_lock_level", authored_max_lock_level if authored_max_lock_level > 0 else 1))
			var lvl: int = 1
			if authored_min_lock_level > 0:
				lvl = maxi(lvl, authored_min_lock_level)
			lvl = mini(lvl, cap_lvl if cap_lvl > 0 else lvl)
			set_locked(true, clampi(lvl, 1, LockableDoorScript.table_max_lock_level()))
	var pos_arr: Array = entry.get("pos", [])
	var basis_arr: Array = entry.get("basis", [])
	if pos_arr.size() < 3 or basis_arr.size() < 9:
		return
	var b := Basis(
		Vector3(float(basis_arr[0]), float(basis_arr[3]), float(basis_arr[6])),
		Vector3(float(basis_arr[1]), float(basis_arr[4]), float(basis_arr[7])),
		Vector3(float(basis_arr[2]), float(basis_arr[5]), float(basis_arr[8]))
	).orthonormalized()
	if absf(b.determinant()) < 0.0001:
		return
	transform = Transform3D(
		b, Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	)
	_valid = true


func _ready() -> void:
	if not _valid:
		return
	add_to_group("interactables")
	add_to_group("swinging_doors")
	pivot = Node3D.new()
	pivot.name = "DoorPivot"
	add_child(pivot)
	for leaf_var in door_entry.get("leaves", []):
		if leaf_var is Dictionary:
			_build_leaf(leaf_var as Dictionary)


func _leaf_transform(leaf: Dictionary) -> Transform3D:
	var p: Array = leaf.get("rel_pos", [0.0, 0.0, 0.0])
	var b: Array = leaf.get("rel_basis", [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0])
	var basis := Basis(
		Vector3(float(b[0]), float(b[3]), float(b[6])),
		Vector3(float(b[1]), float(b[4]), float(b[7])),
		Vector3(float(b[2]), float(b[5]), float(b[8]))
	).orthonormalized()
	if absf(basis.determinant()) < 0.0001:
		basis = Basis.IDENTITY
	return Transform3D(
		basis,
		Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() >= 3 else Vector3.ZERO
	)


## One leaf: real mesh/material from the level loader plus a BoxShape3D body
## parented to the pivot. A leaf whose mesh cannot be resolved is skipped
## (fail closed, never a placeholder box).
func _build_leaf(leaf: Dictionary) -> void:
	if level_loader == null or pivot == null:
		return
	var ue_mesh := str(leaf.get("mesh", ""))
	if ue_mesh == "" or not level_loader.has_method("_get_mesh_and_shape"):
		return
	var info: Dictionary = level_loader.call("_get_mesh_and_shape", ue_mesh)
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh == null:
		return
	var ltr := _leaf_transform(leaf)
	var sc_arr: Variant = leaf.get("rel_scale", null)
	var leaf_scale: Vector3 = Vector3.ONE
	if sc_arr is Array and (sc_arr as Array).size() >= 3:
		var sa: Array = sc_arr as Array
		leaf_scale = Vector3(maxf(absf(float(sa[0])), 0.01), maxf(absf(float(sa[1])), 0.01), maxf(absf(float(sa[2])), 0.01))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(ltr.basis.scaled(leaf_scale), ltr.origin)
	# Mirrored leaves: 36 POI + 4 vault pivots carry a negative-determinant
	# basis. UE draws those two-sided; a single-sided Godot surface culls the
	# face the player sees and the leaf disappears. The leaf-local mi basis is
	# always +1 for an identity leaf stub, so test the composed door-root x
	# leaf basis the pivot actually renders (global when the door is already
	# parented, so a mirrored host is caught; local fallback before _ready's
	# add_child path is inside the tree). Duplicate only the BaseMaterial3D
	# surfaces with culling disabled — multi-slot doors must keep per-surface
	# materials, so never use one material_override.
	var leaf_basis: Basis = mi.transform.basis
	var door_basis: Basis = global_transform.basis if is_inside_tree() else transform.basis
	if door_basis.determinant() * leaf_basis.determinant() < 0.0:
		# #385: put the mirrored materials on a duplicated mesh instead of
		# per-instance overrides; freed mirrored leaves otherwise leave
		# null-material override instances behind (material-null engine errors).
		var mirrored_mesh := mesh.duplicate() as Mesh
		if mirrored_mesh != null:
			for s: int in range(mesh.get_surface_count()):
				var bm := mesh.surface_get_material(s) as BaseMaterial3D
				if bm == null:
					continue
				var mirrored := bm.duplicate() as BaseMaterial3D
				if mirrored == null:
					continue
				mirrored.cull_mode = BaseMaterial3D.CULL_DISABLED
				mirrored_mesh.surface_set_material(s, mirrored)
			mi.mesh = mirrored_mesh
	pivot.add_child(mi)
	var aabb: AABB = mesh.get_aabb()
	var body := AnimatableBody3D.new()
	body.sync_to_physics = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.transform = ltr
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(
		maxf(aabb.size.x * leaf_scale.x, 0.05),
		maxf(aabb.size.y * leaf_scale.y, 0.05),
		maxf(aabb.size.z * leaf_scale.z, 0.05)
	)
	cs.shape = box
	cs.position = aabb.get_center() * leaf_scale
	body.add_child(cs)
	pivot.add_child(body)
	_leaf_bodies.append(body)


## Current pivot yaw in degrees (0 = closed, 90 = fully open).
func open_angle_deg() -> float:
	if pivot == null:
		return 0.0
	return absf(rad_to_deg(pivot.rotation.y))


## Pure helper so tests can assert the 70-degree gate without physics.
func should_disable_leaf(angle_deg: float) -> bool:
	return absf(angle_deg) > OPEN_DISABLE_DEG


## Disables the leaf movers past OPEN_DISABLE_DEG (deferred + layer 0),
## re-enables on close. Frame/jamb level statics are never touched here.
func _update_leaf_collision() -> void:
	if pivot == null:
		return
	_leaf_bodies = _leaf_bodies.filter(func(b: Variant) -> bool: return is_instance_valid(b))
	var disable: bool = should_disable_leaf(open_angle_deg())
	if disable == _leaf_disabled:
		return
	_leaf_disabled = disable
	for b_var: Variant in _leaf_bodies:
		if not (b_var is AnimatableBody3D):
			continue
		var leaf: AnimatableBody3D = b_var as AnimatableBody3D
		if disable:
			leaf.set_deferred("collision_layer", 0)
			for ch: Node in leaf.get_children():
				if ch is CollisionShape3D:
					(ch as CollisionShape3D).set_deferred("disabled", true)
		else:
			leaf.set_deferred("collision_layer", 1)
			for ch2: Node in leaf.get_children():
				if ch2 is CollisionShape3D:
					(ch2 as CollisionShape3D).set_deferred("disabled", false)


func _process(_delta: float) -> void:
	if is_lockpicking and check_lockpick_distance():
		return
	if pivot != null and not _leaf_bodies.is_empty():
		_update_leaf_collision()


## R10 authored lockpick cancel radius (GA_Lockpick distance_before_cancel
## 200 cm): walking away ends the pick instead of letting it run from the
## corridor. Returns true when this call cancelled the session.
func check_lockpick_distance() -> bool:
	if not is_lockpicking:
		return false
	if _lockpick_actor == null or not is_instance_valid(_lockpick_actor) or not (_lockpick_actor is Node3D):
		return false
	var d: float = global_position.distance_to((_lockpick_actor as Node3D).global_position)
	if d <= LockableDoorScript.lockpick_cancel_distance_m():
		return false
	_cancel_lockpick()
	return true


## End the minigame as a failure through the HUD (which owns the dialog and the
## completion callback), so the cancel path is exactly one failure, never two.
func _cancel_lockpick() -> void:
	var actor: Node = _lockpick_actor
	var hud_node: Node = _find_hud()
	if hud_node != null:
		if hud_node.has_method("cancel_lockpick"):
			hud_node.call("cancel_lockpick")
			return
		if hud_node.has_method("_finish_lockpick") and hud_node.has_method("is_lockpicking") \
				and bool(hud_node.call("is_lockpicking")):
			hud_node.call("_finish_lockpick", false)
			return
	_on_lockpick_finished(false, actor)


func get_interact_prompt() -> String:
	if key_locked and not _actor_has_key():
		return UIStringsScript.st_template("ST_Lockpicking", "LockPicking.Lock.KeyRequired", "Requires {Key} to Unlock", {"Key": GameState.key_display_name_for_tag(key_tag)})
	if key_locked:
		return InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.KeyUnlock", "Unlock with Key"))
	if locked:
		if is_lockpicking:
			return "[Picking Lock...]"
		return InputGlyphs.prompt("interact", "PICK LOCK (Lv %d)" % lock_level)
	if is_open:
		return InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Interactables", "PromptClose", "Close"))
	return InputGlyphs.prompt("interact", UIStringsScript.st_upper("ST_Interactables", "PromptOpen", "Open"))


## B1 #334: true when the player holds the key this door wants. Pure (no tree)
## so the prompt and the outcome agree.
func _actor_has_key() -> bool:
	if key_tag == "":
		return false
	return GameState.has_matching_key(key_tag)


## Interaction LOS point (W2): the door root is the hinge at the jamb, which
## sits inside the frame; target the average leaf centre instead.
func get_interact_point() -> Vector3:
	var acc: Vector3 = Vector3.ZERO
	var n: int = 0
	for body_var: Variant in _leaf_bodies:
		var body: Node3D = body_var as Node3D
		if body == null or not is_instance_valid(body):
			continue
		var local_center: Vector3 = Vector3.ZERO
		for child: Node in body.get_children():
			if child is CollisionShape3D:
				local_center = (child as CollisionShape3D).position
				break
		acc += body.global_transform * local_center
		n += 1
	if n == 0:
		return global_position + Vector3.UP * 1.1
	return acc / float(n)


## KF24: closed unlocked doors stack [HOLD] LOCK under the primary OPEN.
## Device-aware: the keycap follows the bound `interact` action (KBM [F],
## pad [X]); the verb stays the authored `NoKeyLock` row.
func get_interact_secondary_prompt() -> String:
	if locked or is_open or _tweening:
		return ""
	return InputGlyphs.prompt("interact", "[HOLD] " + UIStringsScript.st_upper("ST_Lockpicking", "LockPicking.Lock.NoKeyLock", "Lock"))


## KF24 secondary action: hold F to lock the closed door again.
## The level stays inside the record's authored `_lockConfig` band: an
## authored `MinLockLevel` is honoured (the old `maxi(lock_level, 1)` fallback
## re-locked S21's 2..3 porch doors at Lv1). With no authored band the legacy
## Lv1 fallback stands. PORT_DECISION: the band's floor is used, not its cap,
## because neither authored value is "the" level and the floor is the cheaper
## authored lock; an already-locked door keeps its level.
func relock_level() -> int:
	if authored_max_lock_level > 0:
		return clampi(maxi(lock_level, authored_min_lock_level),
			maxi(authored_min_lock_level, 1), authored_max_lock_level)
	return maxi(lock_level, 1)


func interact_hold(actor: Node) -> void:
	if locked or is_open or _tweening:
		return
	# P2 relock downgrade fixed: the old set_locked(true, 1) reset any vault to
	# Lv1; keep the authored level like lockable_door.interact_hold does.
	set_locked(true, relock_level())
	lockpick_updated.emit(false, 0.0, lock_level)
	NoiseBus.emit_noise(global_position, 3.0, _audible_source(actor), "lock")


## P1 door noise sourced self (swinging leaf): same HUD-arcs gap as the
## frame door. Emits use the stored player driver when one is
## mid-interaction (UE lockpick/door noise path).
func _noise_source() -> Node:
	if _lockpick_actor != null and is_instance_valid(_lockpick_actor):
		return _lockpick_actor
	return self


## Hold/relock path carries the actor directly (no stored driver).
func _audible_source(actor: Node) -> Node:
	if actor != null and is_instance_valid(actor):
		return actor
	return _noise_source()


func _exit_tree() -> void:
	_clear_actor_lockpicking()


func _clear_actor_lockpicking() -> void:
	is_lockpicking = false
	if _lockpick_actor != null and is_instance_valid(_lockpick_actor) and _lockpick_actor.has_method("set_lockpicking_active"):
		_lockpick_actor.call("set_lockpicking_active", false)
	_lockpick_actor = null


func _find_hud() -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	var mission: Node = tree.get_first_node_in_group("mission")
	if mission != null:
		var h_v: Variant = mission.get("hud")
		if h_v is Node and is_instance_valid(h_v as Node):
			return h_v as Node
	var h_group: Node = tree.get_first_node_in_group("hud")
	if h_group != null and is_instance_valid(h_group):
		return h_group
	return null


func _start_swing_toggle() -> void:
	if pivot == null or _tweening:
		return
	is_open = not is_open
	_begin_swing()
	_announce_world_state()
	_emit_swing_creak()


## W7H: one authored OpeningCreak (5 m) per swing, open or close. Emitted by the
## local toggle only — a peer applying a host swing must not re-emit it — and
## never by the lock path, which has its own stimulus (see _on_lockpick_finished,
## which only emits here when the unlock does not start a swing).
func _emit_swing_creak() -> void:
	NoiseBus.emit_noise(global_position, OPENING_CREAK_M, _noise_source(), "door")


## Starts the authored swing toward the current is_open state. Shared by local
## interaction and host-authoritative remote application (which never echoes).
func _begin_swing() -> void:
	_tweening = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	var target: float = OPEN_YAW_RAD if is_open else 0.0
	_tween.tween_property(pivot, "rotation:y", target, SWING_SEC).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_on_swing_finished)


## W6b: a successful local interaction announces the new swing state. Solo play
## is a no-op; the transport decides whether this peer requests or applies.
func _announce_world_state() -> void:
	if NetManager == null or not NetManager.is_coop:
		return
	NetManager.send_world_event("open" if is_open else "close", name)


## W6b: apply the host-validated swing state on a peer. Idempotent, never
## announces, and retargets a local tween when the two peers disagree.
func apply_remote_toggle(p_open: bool) -> void:
	if pivot == null:
		return
	if is_open == p_open:
		return
	if _tweening:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_tweening = false
	is_open = p_open
	_begin_swing()


func _on_lockpick_finished(success: bool, actor: Node) -> void:
	is_lockpicking = false
	if actor != null and is_instance_valid(actor) and actor.has_method("set_lockpicking_active"):
		actor.call("set_lockpicking_active", false)
	if _lockpick_actor == actor:
		_lockpick_actor = null
	if not is_inside_tree():
		return
	if success:
		locked = false
		lockpick_progress = 1.0
		lockpick_updated.emit(false, 1.0, lock_level)
		# W7H: exactly one creak per unlock. A successful pick on a closed door
		# swings it, and the swing emits; an already-open door has no swing, so
		# the unlock emits the authored OpeningCreak itself. The old path emitted
		# a 5.5 m "door" here AND the swing emitted again.
		if not is_open:
			_start_swing_toggle()
		else:
			_emit_swing_creak()
	else:
		_VfxManager.spawn_lockpick_sparks(get_parent(), global_position + Vector3(0.0, 1.1, 0.0))
		# W7H: a jam is the loud outcome (authored LockPicking.Jammed 10 m); the
		# working pick ticks stay on the quiet Picked row (3 m).
		NoiseBus.emit_noise(global_position, 10.0, _noise_source(), "lockpick_jammed")
		lockpick_updated.emit(false, lockpick_progress, lock_level)


func interact(actor: Node) -> void:
	if _tweening:
		return
	# B1 #334: key-locked doors never start the lockpick path. A matching key
	# unlocks and swings; anything else refuses silently (the prompt already
	# names the required key, so the outcome agrees with it).
	if key_locked:
		if _actor_has_key():
			key_locked = false
			_start_swing_toggle()
		return
	if locked:
		if is_lockpicking:
			return
		var lvl: int = clampi(lock_level, 0, LockableDoorScript.table_max_lock_level())
		lock_level = lvl
		if actor != null and actor.has_method("set_lockpicking_active"):
			_lockpick_actor = actor
			actor.call("set_lockpicking_active", true)
		var hud_node: Node = _find_hud()
		if actor != null and hud_node != null and hud_node.has_method("start_lockpick_minigame"):
			is_lockpicking = true
			lockpick_updated.emit(true, lockpick_progress, lvl)
			NoiseBus.emit_noise(global_position, 4.0, _noise_source(), "lockpick")
			hud_node.call("start_lockpick_minigame", lvl, "Door Lock", func(success: bool = true) -> void:
				_on_lockpick_finished(success, actor)
			)
			return
		if actor != null and is_inside_tree():
			# Headless fallback: timed unlock so Status.Lockpicking (5.0/s) ticks.
			is_lockpicking = true
			lockpick_updated.emit(true, lockpick_progress, lvl)
			_VfxManager.spawn_lockpick_sparks(get_parent(), global_position + Vector3(0.0, 1.1, 0.0))
			NoiseBus.emit_noise(global_position, 4.0, _noise_source(), "lockpick")
			var dur: float = clampf(get_track_duration(), 0.35, 1.2)
			get_tree().create_timer(dur).timeout.connect(func() -> void:
				if is_instance_valid(self) and is_lockpicking:
					_on_lockpick_finished(true, actor)
			)
			return
		var dmg: float = LockableDoorScript.jam_damage_for_level(lvl)
		lockpick_progress = minf(1.0, lockpick_progress + 5.0 / maxf(dmg, 1.0))
		NoiseBus.emit_noise(global_position, 4.0, _noise_source(), "lockpick")
		lockpick_updated.emit(true, lockpick_progress, lvl)
		if lockpick_progress >= 1.0:
			_on_lockpick_finished(true, actor)
		return
	_start_swing_toggle()


func _on_swing_finished() -> void:
	_tweening = false
	_update_leaf_collision()


## Registry key for this door's SawIncorrectObject event. Stable per door
## instance (mirrors the `"combat:%d"` key convention in guard_ai), unique
## across doors. Pure so tests can pin the format without a tree.
static func fixer_event_key_for(door_id: int) -> String:
	return "saw_incorrect_object:%d" % door_id


## This door's SawIncorrectObject event key (see fixer_event_key_for).
func saw_incorrect_object_key() -> String:
	return fixer_event_key_for(get_instance_id())


## Announce a wrong-object event for this door: stamps the emit instant in the
## registry so the authored zero grace is anchored to the event, not to the
## first claim. Returns the event key a listener passes to
## `ReactionRoles.claim_fixer`. PORT INFERENCE (stated): the cook carries no
## per-sight emitter call, so the door owns the announce and the registry owns
## the caps; the guard perception that should call this is #89's seam.
func announce_saw_incorrect_object(now_ms: int) -> String:
	var key: String = saw_incorrect_object_key()
	ReactionRoles.open_fixer_event(key, now_ms)
	return key
