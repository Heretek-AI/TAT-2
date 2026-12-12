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
## Sprint Wave-2 (07-08 leg): single source is lockpick_table.gd:29; the
## nav_runtime.gd duplicate is another lane's to single-source (flagged).
const OPEN_DISABLE_DEG: float = LockableDoorScript.OPEN_DISABLE_DEG
## Sprint Wave-2 (07-09): authored `_brokenSwingSpeedMultiplier` 2.0
## (TAT.hpp:6217; header above) scales swing progress when broken.
const BROKEN_SWING_MULTIPLIER: float = 2.0
## Sprint Wave-2 (07-03): authored `EDoorOpenDirection` values
## (TAT_enums.hpp:28-34), stored as int in `_allowed_open_dir`.
const OPEN_DIR_NONE: int = 0
const OPEN_DIR_BACK_ONLY: int = 1
const OPEN_DIR_FRONT_ONLY: int = 2
const OPEN_DIR_BOTH: int = 3
## W7H: authored AI.Stim.Hearing.OpeningCreak MaxRange (5 m, hearing.json). A
## swing is the noise; the base value is only the mirror for the legacy path,
## the authored row supplies the radius the guard actually gets.
const OPENING_CREAK_M: float = 5.0
## A2-I01 (r2 T2, VA 0x14504e230 PROVEN; appendix_native_door ctor
## 0x14502e8e8: `_secondaryAngleOffset = 180.0` @+0x4a4, `_swingAxis = 3`
## @+0x4c8): the secondary pivot's target angle is `angle - offset` along
## the swing axis. Port model: the primary door drives its SecondPivot
## partner by the local negation of its own pivot yaw delta (the 180-deg
## offset itself is realised by the partner record's authored basis,
## which the producer already hands us; subtracting it again here would
## double-apply into a closed-door offset error).
const SECONDARY_ANGLE_OFFSET_DEG: float = 180.0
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
## Sprint Wave-2 (07-09): broken state scales swing speed by
## BROKEN_SWING_MULTIPLIER. Callerless until the breakable lane wires it
## (set_broken below; flagged in the Wave-2 report).
var is_broken: bool = false

@export var locked: bool = false
@export var lock_level: int = 0

## B1 #334: key lock state, tracked separately from `locked` (suite 101/114:
## an unpickable `can_lockpick == false` record WITH a KeyTag must leave
## `locked == false`). Sprint Wave-2 (07-11): the no-KeyTag unpickable case
## now fails closed (`locked == true` AND `key_locked == true`, mirroring
## loot_container) — 0 such records in the live census.
## `key_locked` is true for the unpickable + KeyTag case (key-only doors and
## vault doors) and the fail-closed no-opener case; pickable `locked` doors
## are unaffected.
var key_locked: bool = false
var key_tag: String = ""
## 07-16 (Depth-1 final-fix #2): authored KeyItemInfo class captured in
## configure (producer emits `key_item_info`, parse_tables.py
## _authored_lock_fields; level_loader MARKER_LOCK_KEYS carries it).
## Display-name fallback only -- match decisions stay on key_tag.
var key_item_info: String = ""
## 07-16: authored IncorrectKeyTags (vault doors; wrong-vault feedback).
var incorrect_key_tags: Array[String] = []
## Authored `_lockConfig` band from the record (0 = the record authors none).
## S21's porch doors author `MinLockLevel 2 / MaxLockLevel 3`
## (`Building_Guildhall_POI` BP_Manor_Porch_Door_8x8_C_0/1 `_lockConfig`).
var authored_min_lock_level: int = 0
var authored_max_lock_level: int = 0
## Sprint Wave-2 (07-02): sign of the next opening swing (+1 = back angle
## +90 deg, -1 = front angle -90 deg; TAT.hpp:6213-6214). Legacy default +1.
var _open_sign: float = 1.0
## Sprint Wave-2 (07-03): authored EDoorOpenDirection (OPEN_DIR_* above;
## default Both until the producer emits the key — see
## _resolve_allowed_open_dir).
var _allowed_open_dir: int = OPEN_DIR_BOTH
## Sprint Wave-2 (07-11/12/15/17): authored lock facts captured
## unconditionally in configure (not only inside the locked branch).
var _authored_can_pick: bool = true
var _window_class: bool = false
var lockpick_progress: float = 0.0
var is_lockpicking: bool = false
var _valid: bool = false
## Sprint Wave-2 (07-07): last bind failure on this door ("" = none) and
## the process-wide count of failed binds. Failures are loud (push_error),
## never silent early returns; mission_controller consumes is_bind_valid().
var bind_error: String = ""

static var bind_failure_count: int = 0

var _ready_done: bool = false
var _leaves_built: int = 0
var _leaves_authored: int = 0
var _leaves_unresolved: int = 0
var _bind_refuse_noted: bool = false
var _tweening: bool = false
var _tween: Tween = null
var _lockpick_actor: Node = null
## Leaf movers toggled by open angle (frame/jamb stay static level bodies).
var _leaf_bodies: Array = []
var _leaf_disabled: bool = false
## A2-I01: SecondPivot partner (same `actor`, name `*.SecondPivot`), resolved
## lazily by tree sibling lookup and cached as a WeakRef (freed -> re-resolve).
## Only the primary (non-SecondPivot) record drives; a peer applying a host
## swing resolves it identically, so no new transport field is needed.
var _partner_ref: WeakRef = null

## A2-I02 (audit_gameplay §2.1 #2): counted opt-in for suites/tests that
## legitimately need the old headless timed unlock. Default OFF: no-HUD
## interact fails closed. Every bypass ticks this counter and prints a
## line -- env-only bypass is counted/logged, never silent.
static var _headless_lockpick_bypass_count: int = 0
## W9-P2 B2: authored locks this port deliberately does not apply, counted per
## reason+class (printed once per class). Reasons: `unpickable` (explicit
## `CanBeLockpicked == false`; the port has no key inventory) and `window` (no
## window interaction; the door prepass also resolves swinging pivots on window
## actors). W10-A defect 8 label correction: the reason used to be `key_only`,
## but the authored flag does not mean "needs a key" — 26 of the 33 placed
## explicit-false actors carry no KeyTag at all
## (build/qa/w10/re-1-locks.md §3.3).
static var _lock_excluded: Dictionary = {}


## Port-only: exclusion tally counter; lock state itself is ATATSwingingDoor::SetLocked
## (TAT.hpp:6233)
func _note_lock_exclusion(reason: String, p_class: String) -> void:
	var key: String = reason + "|" + p_class
	var seen: int = int(_lock_excluded.get(key, 0))
	_lock_excluded[key] = seen + 1
	if seen == 0:
		print("[swinging_door] authored lock not applied (", reason, "): ", p_class)


## Port-only: lock_exclusions() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func lock_exclusions() -> Dictionary:
	return _lock_excluded.duplicate()


## W10-A defect 8: the authored `CanBeLockpicked == false` bucket, reason key
## `unpickable`. Prefer this name; `key_only` was a mislabel (26 of the 33
## explicit-false actors have no KeyTag — build/qa/w10/re-1-locks.md §3.3).
## Port-only: unpickable_exclusions() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func unpickable_exclusions() -> Dictionary:
	var out: Dictionary = {}
	for k: String in _lock_excluded:
		if k.begins_with("unpickable|"):
			out[k.trim_prefix("unpickable|")] = int(_lock_excluded[k])
	return out


## Deprecated alias of `unpickable_exclusions()` (W10-A defect 8 label rename).
## Kept so callers written before the rename — e.g. tests/test_w9p2_locks.gd,
## which must not be edited — keep reading the same per-class tally.
## Port-only: key_only_exclusions() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func key_only_exclusions() -> Dictionary:
	return unpickable_exclusions()


## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
func set_locked(p_locked: bool, p_lock_level: int = 1) -> void:
	locked = p_locked
	if p_locked:
		# Sprint Wave-2 (07-17): a pick-lock supersedes any key lock (the
		# fail-closed path in configure re-asserts key_locked afterwards).
		key_locked = false
	# Wave2 Lane E D8: an authored level-0 lock stays level 0.
	lock_level = clampi(
		p_lock_level,
		0,
		LockableDoorScript.table_max_lock_level(),
	) if p_locked else 0
	lockpick_progress = 0.0
	is_lockpicking = false


## Sprint Wave-2 (07-09): broken-state setter. Callerless until the
## breakable lane wires damage -> broken (flagged in the Wave-2 report);
## _begin_swing already scales duration by BROKEN_SWING_MULTIPLIER.
## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
func set_broken(v: bool) -> void:
	is_broken = v
	# A5-04: breaking switches on the authored DoorBreakDust (283 placed).
	if v:
		var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
		if VfxManagerRef != null and VfxManagerRef.has_method("request_niagara_system"):
			VfxManagerRef.call("request_niagara_system", "NS_DoorBreakDust", self, global_position)


## Port-only: get_minigame_variation() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func get_minigame_variation() -> Dictionary:
	if lock_level <= 0:
		return {}
	return LockableDoorScript.minigame_variation_for_level(lock_level, 0)


## Port-only: get_minigame_tracks() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func get_minigame_tracks() -> Array:
	if lock_level <= 0:
		return []
	return LockableDoorScript.minigame_tracks_for_level(lock_level, 0)


## Legacy current-track view (first track); the whole variation is
## get_minigame_tracks() -- shipped sequencing walks every track.
## Port-only: get_minigame_track() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func get_minigame_track() -> Dictionary:
	var tracks: Array = get_minigame_tracks()
	if not tracks.is_empty() and tracks[0] is Dictionary:
		return (tracks[0] as Dictionary).duplicate(true)
	return {}


## Total sequential variation duration (sum of all tracks, shipped
## multi-track order); the old first-track-only value underreported
## difficulties 2..5.
## Port-only: get_track_duration() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func get_track_duration() -> float:
	var total: float = 0.0
	for track_v: Variant in get_minigame_tracks():
		if track_v is Dictionary:
			total += float((track_v as Dictionary).get("duration_s", 0.0))
	return total


## Must be called before add_child (like world_pickup.setup). Applies the
## pivot world transform immediately; visuals/colliders are built in _ready.
## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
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
	# BP_VaultDoor_Sliding_C and the Res/FTUE apartment doorway) with a KeyTag
	# are key-locked. Sprint Wave-2 (07-11): unpickable WITHOUT a KeyTag now
	# fails closed (push_error + locked + key-locked, mirroring
	# loot_container) instead of staying fully open; live census has 0 such
	# records, so the path is dormant on shipped data.
	# Window actors are non-swingable too (Sprint Wave-2, 07-15): the
	# swinging-door prepass also resolves pivots on window Blueprints
	# (104 of 287 generated records across Guildhall/OldManor/FTUE), and the
	# port has no window interaction, so an authored window lock/swing would
	# be dead state. Leaves still build for collision.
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
	# Sprint Wave-2 (07-11/12/15/17): capture the authored lock facts
	# UNCONDITIONALLY — key_tag used to be read only inside the locked
	# branch, so an authored-unlocked KeyTag door relocked as a pick-lock.
	# Resolved exactly like the old locked-branch logic: an explicit bool
	# is literal, anything else is AUTHORED_CAN_BE_LOCKPICKED_DEFAULT.
	var cls_name: String = str(entry.get("class", ""))
	_window_class = cls_name.to_lower().find("window") >= 0
	if _window_class:
		# CR457 Minor: collision-only windows never enter interaction
		# selection (covers fixtures bound after _ready already joined).
		remove_from_group("interactables")
		_note_lock_exclusion("window-swing", cls_name)
	key_tag = str(entry.get("key_tag", ""))
	# 07-16 consumer capture (Depth-1 final-fix #2): producer now emits
	# key_item_info + incorrect_key_tags/message (parse_tables.py
	# _authored_lock_fields, census 81/6 actors); the loader merge
	# (MARKER_LOCK_KEYS, level_loader.gd) and mission spawner pass the
	# record verbatim. Previously KeyItemInfo-blind (07-13 Apartment
	# door unopenable without the authored class).
	key_item_info = str(entry.get("key_item_info", ""))
	incorrect_key_tags.clear()
	var _ikt_v: Variant = entry.get("incorrect_key_tags", null)
	if _ikt_v is Array:
		for _t: Variant in (_ikt_v as Array):
			if str(_t) != "":
				incorrect_key_tags.append(str(_t))
	_authored_can_pick = AUTHORED_CAN_BE_LOCKPICKED_DEFAULT
	var can_pick_v: Variant = entry.get("can_lockpick", null)
	if can_pick_v is bool:
		_authored_can_pick = bool(can_pick_v)
	_allowed_open_dir = _resolve_allowed_open_dir(entry)
	if entry.get("locked") == true:
		key_locked = false
		# Sprint Wave-3 W2 (audit 07 P1 #5): cap is a CEILING, not the
		# level. No per-instance level exists in the dumps; level = 1
		# clamped into [authored_min, authored_max] when authored.
		var cap_lvl: int = int(entry.get("max_lock_level", authored_max_lock_level if authored_max_lock_level > 0 else 1))
		var band_lvl: int = 1
		if authored_min_lock_level > 0:
			band_lvl = maxi(band_lvl, authored_min_lock_level)
		band_lvl = mini(band_lvl, cap_lvl if cap_lvl > 0 else band_lvl)
		var band_lvl_clamped: int = clampi(band_lvl, 1, LockableDoorScript.table_max_lock_level())
		if _window_class:
			# Locked windows stay unapplied (no window interaction in the
			# port); counted under "window" here, "window-swing" above.
			_note_lock_exclusion("window", cls_name)
		elif not _authored_can_pick:
			_note_lock_exclusion("unpickable", cls_name)
			if key_tag == "":
				# Sprint Wave-2 (07-11): fail closed, mirroring
				# loot_container.gd unpickable handling. set_locked(true)
				# clears key_locked (pick-lock supersedes), so re-assert
				# key_locked after the call.
				push_error("[swinging_door] unpickable door '%s' has no authored KeyTag opener; failing closed (locked, key-locked)" % cls_name)
				set_locked(true, band_lvl_clamped)
				key_locked = true
			else:
				# B1 #334: the key-only shape (explicit CanBeLockpicked ==
				# false with a KeyTag) is key-locked, not pick-locked:
				# locked stays false (suite 101/114) and
				# GameState.has_matching_key() gates the swing.
				key_locked = true
		else:
			set_locked(true, band_lvl_clamped)
	var pos_arr: Array = entry.get("pos", [])
	var basis_arr: Array = entry.get("basis", [])
	if pos_arr.size() < 3 or basis_arr.size() < 9:
		# Sprint Wave-2 (07-07): was a silent return leaving a phantom
		# interactable that mission_controller still grouped/counted.
		_fail_bind("[swinging_door] bind failed for '%s' (%s): short pos/basis (pos=%d basis=%d)" % [cls_name, str(entry.get("name", entry.get("actor", "?"))), pos_arr.size(), basis_arr.size()])
		return
	var b := Basis(
		Vector3(float(basis_arr[0]), float(basis_arr[3]), float(basis_arr[6])),
		Vector3(float(basis_arr[1]), float(basis_arr[4]), float(basis_arr[7])),
		Vector3(float(basis_arr[2]), float(basis_arr[5]), float(basis_arr[8]))
	).orthonormalized()
	if absf(b.determinant()) < 0.0001:
		_fail_bind("[swinging_door] bind failed for '%s' (%s): |det(basis)| < 1e-4" % [cls_name, str(entry.get("name", entry.get("actor", "?")))])
		return
	transform = Transform3D(
		b, Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	)
	_valid = true


## Sprint Wave-2 (07-07): one loud bind failure — record, count, push_error.
## Bind failures used to be silent early returns that left a phantom
## interactable grouped/counted by mission_controller.
## Port-only: bind failure record/count/push_error; Godot spawning seam, no shipped bind-fail
## UFunction verified
func _fail_bind(msg: String) -> void:
	bind_error = msg
	bind_failure_count += 1
	push_error(msg)


## Sprint Wave-2 (07-07): true when this door actually bound (valid pivot
## transform and, once _ready ran, at least one built leaf). Headless
## fixtures that never enter the tree keep today's behaviour (validity =
## _valid alone). Consumed by mission_controller grouping/counting
## (Lead03's _spawn_swinging_doors seam); exposed here for that seam.
## Port-only: is_bind_valid() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func is_bind_valid() -> bool:
	if not _valid:
		return false
	if _ready_done:
		return _leaves_built > 0
	return true


## Sprint Wave-2 (07-03): authored `EDoorOpenDirection` (TAT_enums.hpp:28-34:
## None=0, OpenBackOnly=1, OpenFrontOnly=2, Both=3), read from the record's
## direction key if the producer emits one. No record carries such a key
## today (0/287 in the Wave-2 census; producer emission is tools-owned,
## parse_tables.py _authored_lock_fields) -> Both, i.e. ungated.
## Port-only: producer direction-key reader defaulting to Both; AllowedOpenDirection gating has no
## shipped open-dir UFunction verified (see ShouldVisualizeUnopenableDirection
## TAT.hpp:6231)
func _resolve_allowed_open_dir(entry: Dictionary) -> int:
	for dir_key: String in ["allowed_open_direction", "allowed_direction", "door_open_direction"]:
		if not entry.has(dir_key):
			continue
		var v: Variant = entry[dir_key]
		if v is int or v is float:
			return clampi(int(v), OPEN_DIR_NONE, OPEN_DIR_BOTH)
		var s: String = str(v).strip_edges().to_lower()
		if s == "both":
			return OPEN_DIR_BOTH
		if s == "none":
			return OPEN_DIR_NONE
		if s == "frontonly" or s == "openfrontonly" or s == "front" or s == "openfront":
			return OPEN_DIR_FRONT_ONLY
		if s == "backonly" or s == "openbackonly" or s == "back" or s == "openback":
			return OPEN_DIR_BACK_ONLY
		# Unknown spelling: default Both (labelled) rather than guess a gate.
		return OPEN_DIR_BOTH
	return OPEN_DIR_BOTH


## Port-only: Godot _ready build gate over _valid; leaf construction is port spawning glue (native
## fields at TAT.hpp:6181)
func _ready() -> void:
	if not _valid:
		_ready_done = true
		return
	# CR457 Minor: window-class pivots are collision-only here (104/287
	# generated records) and must stay out of interaction selection.
	if not _window_class:
		add_to_group("interactables")
	# SD-02 / A2-I01: 141 SecondPivot records pair with Pivot records by
	# actor. The sign is PROVEN (r2 T2, VA 0x14504e230: secondary target =
	# base - offset, axis @+0x4c8, offset 180.0 @+0x4a4). The primary drives
	# its partner from _begin_swing (see _partner_yaw_for).
	pivot = Node3D.new()
	pivot.name = "DoorPivot"
	add_child(pivot)
	for leaf_var in door_entry.get("leaves", []):
		if leaf_var is Dictionary:
			_leaves_authored += 1
			_build_leaf(leaf_var as Dictionary)
	if _leaves_unresolved > 0:
		# Sprint Wave-2 (07-07): one loud note per door (per-leaf detail is
		# recorded in bind_error by _note_leaf_unresolved).
		bind_failure_count += 1
		if bind_error == "":
			bind_error = "[swinging_door] %d of %d authored leaves unresolved for '%s'" % [
				_leaves_unresolved,
				_leaves_authored,
				str(door_entry.get("class", "")),
			]
		push_error(bind_error)
	_ready_done = true
	# Wave-3 integration (Lead03 seam, 07-07): only-bind-valid nav grouping.
	# A door with unresolved leaves must not register as a nav blocker /
	# hearing occluder (nav_runtime.gd / hearing_occlusion.gd read this
	# group); mission_controller's pre-ready add_to_group keys off the same
	# is_bind_valid() predicate.
	if is_bind_valid():
		add_to_group("swinging_doors")


## Sprint Wave-2 (07-07): count one mesh-unresolvable leaf and keep the
## first cause in bind_error (_ready pushes one loud note per door).
## Port-only: unresolved-leaf counter/first-cause note; Godot build seam, no shipped counterpart
func _note_leaf_unresolved(ue_mesh: String) -> void:
	_leaves_unresolved += 1
	if bind_error == "":
		bind_error = "[swinging_door] leaf mesh unresolved ('%s') for '%s'" % [
			ue_mesh,
			str(door_entry.get("class", "")),
		]


## Port-only: record rel_pos/rel_basis -> Transform3D decoder; authored leaf transforms ride the
## record, no shipped leaf-transform UFunction verified
func _leaf_transform(leaf: Dictionary) -> Transform3D:
	var p: Array = leaf.get("rel_pos", [0.0, 0.0, 0.0])
	var b: Array = leaf.get("rel_basis", [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0])
	if b.size() < 9 or p.size() < 3:
		# Sprint Wave-2 (07-07): was unguarded b[0..8] indexing.
		_fail_bind("[swinging_door] leaf transform too short for '%s' (basis=%d pos=%d); identity fallback" % [str(door_entry.get("class", "")), b.size(), p.size()])
		return Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var basis := Basis(
		Vector3(float(b[0]), float(b[3]), float(b[6])),
		Vector3(float(b[1]), float(b[4]), float(b[7])),
		Vector3(float(b[2]), float(b[5]), float(b[8]))
	).orthonormalized()
	if absf(basis.determinant()) < 0.0001:
		basis = Basis.IDENTITY
	return Transform3D(
		basis,
		Vector3(float(p[0]), float(p[1]), float(p[2]))
	)


## One leaf: real mesh/material from the level loader plus a BoxShape3D body
## parented to the pivot. A leaf whose mesh cannot be resolved is skipped
## (fail closed, never a placeholder box).
## Port-only: Godot leaf mesh+AnimatableBody3D builder via level_loader (ANN2-A); shipped leaves
## are UE StaticMesh components, no UFunction counterpart verified
func _build_leaf(leaf: Dictionary) -> void:
	if level_loader == null or pivot == null:
		_note_leaf_unresolved("")
		return
	var ue_mesh := str(leaf.get("mesh", ""))
	if ue_mesh == "" or not level_loader.has_method("_get_mesh_and_shape"):
		_note_leaf_unresolved(ue_mesh)
		return
	var info: Dictionary = level_loader.call("_get_mesh_and_shape", ue_mesh)
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh == null:
		_note_leaf_unresolved(ue_mesh)
		return
	var ltr := _leaf_transform(leaf)
	# C2-07-01 (SD-01, Cycle2 Phase C): consume the producer's Godot-space
	# `rel_scale_v` (parse_tables.py:2811 ue_mat4_to_godot_trs column
	# magnitudes [|X_UE|,|Z_UE|,|Y_UE|]; sign/rotation live in rel_basis).
	# The raw UE `rel_scale` is never consumed: it is UE-ordered (and dict
	# form on the 4 shipped 1.25x leaves), so the old Array+absf() path
	# dropped those leaves to identity and Y<->Z-permuted arrays. No absf():
	# rel_scale_v is magnitudes by construction; junk negatives floor at
	# 0.01. Absent rel_scale_v -> identity (fail-closed).
	var leaf_scale: Vector3 = Vector3.ONE
	var sc_v: Variant = leaf.get("rel_scale_v", null)
	if sc_v is Array and (sc_v as Array).size() >= 3:
		var sa: Array = sc_v as Array
		leaf_scale = Vector3(
			maxf(float(sa[0]), 0.01),
			maxf(float(sa[1]), 0.01),
			maxf(float(sa[2]), 0.01),
		)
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
	_leaves_built += 1


## Current pivot yaw in degrees (0 = closed, 90 = fully open).
## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
func open_angle_deg() -> float:
	if pivot == null:
		return 0.0
	return absf(rad_to_deg(pivot.rotation.y))


## Pure helper so tests can assert the 70-degree gate without physics.
## Port-only: should_disable_leaf() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func should_disable_leaf(angle_deg: float) -> bool:
	return absf(angle_deg) > OPEN_DISABLE_DEG


## Disables the leaf movers past OPEN_DISABLE_DEG (deferred + layer 0),
## re-enables on close. Frame/jamb level statics are never touched here.
## Port-only: Godot leaf-shape disable past OPEN_DISABLE_DEG; shipped collision follows the UE
## pivot hierarchy, no UFunction counterpart verified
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


## Port-only: Godot _process lockpick-distance + leaf-collision upkeep; no shipped per-frame door
## tick verified
func _process(_delta: float) -> void:
	if is_lockpicking and check_lockpick_distance():
		return
	if pivot != null and not _leaf_bodies.is_empty():
		_update_leaf_collision()


## R10 authored lockpick cancel radius (GA_Lockpick distance_before_cancel
## 200 cm): walking away ends the pick instead of letting it run from the
## corridor. Returns true when this call cancelled the session.
## Port-only: check_lockpick_distance() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func check_lockpick_distance() -> bool:
	if not is_lockpicking:
		return false
	if (_lockpick_actor == null
			or not is_instance_valid(_lockpick_actor)
			or not (_lockpick_actor is Node3D)):
		return false
	var d: float = global_position.distance_to((_lockpick_actor as Node3D).global_position)
	if d <= LockableDoorScript.lockpick_cancel_distance_m():
		return false
	_cancel_lockpick()
	return true


## End the minigame as a failure through the HUD (which owns the dialog and the
## completion callback), so the cancel path is exactly one failure, never two.
## Port-only: routes lockpick cancel through HUD owner; native context is
## ATATSwingingDoor::MakeLockContext (TAT.hpp:6240), cancel routing is port glue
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


## Port-only: interact-protocol seam (get_interact_prompt) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_prompt() -> String:
	# Sprint Wave-2 (07-15): window-class pivots never offer interaction.
	if _window_class:
		return ""
	if key_locked and key_tag == "":
		# Sprint Wave-2 (07-12): fail-closed unpickable lock with no authored
		# KeyTag opener. Never interpolate an empty {Key} name.
		# PORT COPY (labelled): no authored row names this state.
		return InputGlyphs.prompt("interact", "Locked")
	if key_locked and not _actor_has_key():
		return UIStringsScript.st_template(
			"ST_Lockpicking",
			"LockPicking.Lock.KeyRequired",
			"Requires {Key} to Unlock",
			{ "Key": GameState.key_display_name_for_tag(key_tag) },
		)
	if key_locked:
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper(
				"ST_Lockpicking",
				"LockPicking.Lock.KeyUnlock",
				"Unlock with Key",
			),
		)
	if locked and key_tag != "" and _actor_has_key():
		# Sprint Wave-2 (07-14): a held matching key beats PICK LOCK.
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper(
				"ST_Lockpicking",
				"LockPicking.Lock.KeyUnlock",
				"Unlock with Key",
			),
		)
	if locked:
		if is_lockpicking:
			return "[Picking Lock...]"
		return InputGlyphs.prompt("interact", "PICK LOCK (Lv %d)" % lock_level)
	if is_open:
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper("ST_Interactables", "PromptClose", "Close"),
		)
	return InputGlyphs.prompt(
		"interact",
		UIStringsScript.st_upper("ST_Interactables", "PromptOpen", "Open"),
	)


## B1 #334: true when the player holds the key this door wants. Pure (no tree)
## so the prompt and the outcome agree.
## Port-only: GameState key predicate for the door's key_tag; shipped key check is tag-based, no
## door HasKey UFunction verified
func _actor_has_key() -> bool:
	if GameState.has_matching_key(key_tag):
		return true
	# 07-16 (Depth-1 final-fix #2): KeyItemInfo fallback -- the authored
	# key class (e.g. BP_Key_Apartment_ItemInfo, 07-13) may be held under
	# its class name when the door authors no usable KeyTag match.
	if key_item_info != "" and GameState.has_stolen_key(key_item_info):
		return true
	return false


## 07-16: true when the actor holds a WRONG vault key for this door
## (authored IncorrectKeyTags) -- feedback only, never an unlock.
## Port-only: wrong-vault-key feedback predicate (authored IncorrectKeyTags); no shipped
## incorrect-key UFunction verified
func _actor_has_incorrect_key() -> bool:
	if incorrect_key_tags.is_empty():
		return false
	return GameState.has_incorrect_vault_key(incorrect_key_tags)


## Interaction LOS point (W2): the door root is the hinge at the jamb, which
## sits inside the frame; target the average leaf centre instead.
## Port-only: interact-protocol seam (get_interact_point) - Godot port contract, no shipped
## UFunction counterpart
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


## Sprint Wave-2 (07-17): single eligibility predicate for the [HOLD] LOCK
## verb — an unpickable, key-locked or window door must never hold-lock into
## a pick-lock or a contradictory locked&&key_locked state.
## Port-only: [HOLD] LOCK eligibility predicate over port door state; hold-lock verb has no shipped
## UFunction verified
func _can_hold_lock() -> bool:
	return (
		not locked and not is_open and not _tweening and not key_locked
		and not _window_class and _authored_can_pick
	)


## KF24: closed unlocked doors stack [HOLD] LOCK under the primary OPEN.
## Device-aware: the keycap follows the bound `interact` action (KBM [F],
## pad [X]); the verb stays the authored `NoKeyLock` row.
## Port-only: get_interact_secondary_prompt() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func get_interact_secondary_prompt() -> String:
	if not _can_hold_lock():
		return ""
	return InputGlyphs.prompt(
		"interact",
		"[HOLD] " + UIStringsScript.st_upper(
			"ST_Lockpicking",
			"LockPicking.Lock.NoKeyLock",
			"Lock",
		),
	)


## KF24 secondary action: hold F to lock the closed door again.
## The level stays inside the record's authored `_lockConfig` band: an
## authored `MinLockLevel` is honoured (the old `maxi(lock_level, 1)` fallback
## re-locked S21's 2..3 porch doors at Lv1). With no authored band the legacy
## Lv1 fallback stands. STILL_UNVERIFIED: the band's floor is used, not its cap,
## because neither authored value is "the" level and the floor is the cheaper
## authored lock; an already-locked door keeps its level. The Min/MaxLockLevel
## band itself is authored exact (TAT.hpp:1524-25). Named closer: TatDump
## relock graph (EXECUTED W-2: BP_SwingingDoor ubergraph carries no readable
## relock-level computation; native toggle leg owed).
## Port-only: relock_level() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
func relock_level() -> int:
	if authored_max_lock_level > 0:
		return clampi(maxi(lock_level, authored_min_lock_level),
			maxi(authored_min_lock_level, 1), authored_max_lock_level)
	return maxi(lock_level, 1)


## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
func interact_hold(actor: Node) -> void:
	if not _can_hold_lock():
		return
	# P2 relock downgrade fixed: the old set_locked(true, 1) reset any vault to
	# Lv1; keep the authored level like lockable_door.interact_hold does.
	set_locked(true, relock_level())
	lockpick_updated.emit(false, 0.0, lock_level)
	NoiseBus.emit_noise(global_position, 3.0, _audible_source(actor), "lock")


## P1 door noise sourced self (swinging leaf): same HUD-arcs gap as the
## frame door. Emits use the stored player driver when one is
## mid-interaction (UE lockpick/door noise path).
## Port-only: noise-emitter source selector (stored lockpick actor or self); UE lockpick/door noise
## path per doc above, selector is port glue
func _noise_source() -> Node:
	if _lockpick_actor != null and is_instance_valid(_lockpick_actor):
		return _lockpick_actor
	return self


## Hold/relock path carries the actor directly (no stored driver).
## Port-only: hold/relock audible-source selector; port glue, no shipped counterpart
func _audible_source(actor: Node) -> Node:
	if actor != null and is_instance_valid(actor):
		return actor
	return _noise_source()


## Port-only: Godot teardown clearing lockpick actor; no shipped UFunction counterpart
func _exit_tree() -> void:
	_clear_actor_lockpicking()


## Port-only: clears port lockpicking flag + actor ref; no shipped UFunction counterpart verified
func _clear_actor_lockpicking() -> void:
	is_lockpicking = false
	if (_lockpick_actor != null
			and is_instance_valid(_lockpick_actor)
			and _lockpick_actor.has_method("set_lockpicking_active")):
		_lockpick_actor.call("set_lockpicking_active", false)
	_lockpick_actor = null


## Port-only: scene-tree HUD lookup; shipped HUD is UMG behind TATPlayerController (TAT.hpp:5529
## GetTATHUD), lookup glue is port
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


## Sprint Wave-2 (07-02): signed along-front offset of `actor` from this
## pivot (>0 = actor on the front side, <0 = back side, 0 = unknown/lateral:
## null/non-Node3D/not-in-tree actors and sub-millimetre offsets). Front is
## -basis.z (TAT.hpp `_frontDirection`); authored angles: front -90 deg,
## back +90 deg.
## Steam: ATATSwingingDoor::_frontDirection (TAT.hpp:6218); signed side predicate is port glue
func _side_dot(actor: Node) -> float:
	if actor == null or not (actor is Node3D) or not is_inside_tree():
		return 0.0
	var a3 := actor as Node3D
	if not a3.is_inside_tree():
		return 0.0
	return _front_dot_at(a3.global_position)


## Signed along-front offset of a world position from this pivot
## (same convention as _side_dot; 0.0 when not in tree / degenerate).
## Steam: ATATSwingingDoor::_frontDirection (TAT.hpp:6218); signed-offset predicate is port glue
func _front_dot_at(p: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var front: Vector3 = -global_transform.basis.z
	if front.length_squared() < 1e-8:
		return 0.0
	return (p - global_position).dot(front)


## CR457 Minor (net_manager.gd:505): the resolved front-side for a sender
## at `p`, using this door's own rule — outside the 0.001 m deadband the
## sender's side wins; inside it (lateral/unknown) the remembered
## _open_sign wins, exactly as _update_open_sign resolves a local toggle.
## The host broadcasts this so every peer opens to the swing angle the
## host door itself swings to.
## Port-only: front_side_for_position() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func front_side_for_position(p: Vector3) -> bool:
	var d: float = _front_dot_at(p)
	if absf(d) > 0.001:
		return d >= 0.0
	return _open_sign < 0.0


## Sprint Wave-2 (07-02): remember the approach side for the next opening
## swing. Unknown/lateral approaches keep the last sign (legacy default
## +1), so origin fixtures keep the historical +90 pin.
## Steam: ATATSwingingDoor::_openFrontAngle/_openBackAngle (TAT.hpp:6213-6214); approach-side sign
## memory is port glue
func _update_open_sign(actor: Node) -> void:
	var d: float = _side_dot(actor)
	if absf(d) > 0.001:
		_open_sign = -1.0 if d >= 0.0 else 1.0


## Sprint Wave-2 (07-03): AllowedOpenDirection gate for OPENING only
## (closing is always allowed). Unknown/lateral side -> legacy allow;
## OPEN_DIR_NONE never opens. Default OPEN_DIR_BOTH (producer emits no
## direction key yet) leaves every live door ungated.
## Steam: ATATSwingingDoor::ShouldVisualizeUnopenableDirection (TAT.hpp:6230); opening gate
## predicate is port glue
func _open_dir_allowed(actor: Node) -> bool:
	if _allowed_open_dir == OPEN_DIR_BOTH:
		return true
	if _allowed_open_dir == OPEN_DIR_NONE:
		return false
	var d: float = _side_dot(actor)
	if absf(d) <= 0.001:
		return true
	var front_side: bool = d >= 0.0
	if _allowed_open_dir == OPEN_DIR_FRONT_ONLY:
		return front_side
	return not front_side


## Steam: ATATSwingingDoor::_closedAngle/_openFrontAngle/_openBackAngle/_swingDuration
## (TAT.hpp:6212-6216); toggle driver is port glue
func _start_swing_toggle(actor: Node = null) -> void:
	if pivot == null or _tweening:
		return
	# Sprint Wave-2 (07-07): a door whose authored leaves all failed to
	# build is a phantom — refuse loudly instead of creaking/toggling
	# nothing. Deliberate leafless fixtures (no authored leaves) keep
	# swinging exactly as before; production records always author leaves
	# (the producer fails closed into swinging_unresolved otherwise).
	if _ready_done and _leaves_authored > 0 and _leaves_built == 0:
		if not _bind_refuse_noted:
			_bind_refuse_noted = true
			push_error("[swinging_door] swing refused: no leaves built for '%s' (bind_error: %s)" % [str(door_entry.get("class", "")), bind_error])
		return
	if not is_open and not _open_dir_allowed(actor):
		return
	_update_open_sign(actor)
	is_open = not is_open
	_begin_swing()
	_announce_world_state()
	_emit_swing_creak()


## W7H: one authored OpeningCreak (5 m) per swing, open or close. Emitted by the
## local toggle only — a peer applying a host swing must not re-emit it — and
## never by the lock path, which has its own stimulus (see _on_lockpick_finished,
## which only emits here when the unlock does not start a swing).
## Port-only: one authored OpeningCreak stimulus per swing via NoiseBus; creak tag is authored,
## emitter glue is port (see doc above)
func _emit_swing_creak() -> void:
	NoiseBus.emit_noise(global_position, OPENING_CREAK_M, _noise_source(), "door")


## True when this record is the SecondPivot half of a double door
## (producer name `%s.SecondPivot`, parse_tables swinging_doors).
## Steam: ATATSwingingDoor::_secondaryPivot (TAT.hpp:6208); record-name predicate is port glue
func _is_secondary_pivot() -> bool:
	return str(door_entry.get("name", "")).ends_with("SecondPivot")


## The partnered double-door leaf (A2-I01), or null when single. Cached as a
## WeakRef; a freed partner re-resolves. Lookup is tree-sibling only (the
## spawner parents paired records adjacently and names them by authored
## order), so headless leafless fixtures keep today's behaviour.
## Steam: ATATSwingingDoor::SetSecondaryPivot (TAT.hpp:6232); sibling lookup/caching is port glue
func _find_partner() -> Node:
	if _is_secondary_pivot():
		return null
	if _partner_ref != null:
		var cached: Variant = _partner_ref.get_ref()
		if cached is Node and is_instance_valid(cached):
			return cached as Node
	if not is_inside_tree():
		return null
	var actor_name: String = str(door_entry.get("actor", ""))
	if actor_name == "":
		return null
	var base_name: String = actor_name + ".SecondPivot"
	var parent: Node = get_parent()
	if parent == null:
		return null
	for child: Node in parent.get_children():
		if child == self or not (child is Node3D):
			continue
		var entry_v: Variant = child.get("door_entry")
		if entry_v is Dictionary and str((entry_v as Dictionary).get("name", "")) == base_name:
			_partner_ref = weakref(child)
			# Pair the partner back so test/spawner order cannot double-drive.
			if child.get("_partner_ref") == null:
				child.set("_partner_ref", weakref(self))
			return child
	return null


## A2-I01 sign coupling (r2 T2 PROVEN subtract): the partner's pivot yaw is
## the negation of this door's *local* yaw delta from its closed angle.
## With the partner's authored 180-deg-offset basis this is
## `target - 180.0` realised in pivot-local space (appendix table:
## "_secondaryAngleOffset 180.0 ... double-door second leaf swings
## opposite"), i.e. opposite phase about the shared swing axis, closing
## back to 0 together. Pure so probes can pin the sign without a tween.
## Steam: ATATSwingingDoor::_secondaryAngleOffset (TAT.hpp:6215); opposite-phase yaw is port glue
func _partner_yaw_for(primary_yaw: float) -> float:
	return -primary_yaw


## Drive the SecondPivot partner to the opposite-phase yaw over the same
## swing (A2-I01). Called for every primary swing path (local toggle and
## remote apply); the partner's _tweening guard is respected so a peer
## mid-swing is retargeted, never double-tweened.
## Steam: ATATSwingingDoor::_secondaryPivot (TAT.hpp:6208) + _secondaryAngleOffset (TAT.hpp:6215);
## partner drive is port glue
func _drive_partner(target: float, dur: float) -> void:
	if _is_secondary_pivot() or pivot == null:
		return
	var partner: Node = _find_partner()
	if partner == null:
		return
	var ppiv: Variant = partner.get("pivot")
	if not (ppiv is Node3D):
		return
	var partner_yaw: float = _partner_yaw_for(target)
	var ptween: Tween = partner.get("_tween") as Tween
	if partner.get("_tweening") == true and ptween != null and ptween.is_valid():
		ptween.kill()
	partner.set("_tweening", true)
	partner.set("is_open", is_open)
	var tw: Tween = partner.create_tween()
	partner.set("_tween", tw)
	tw.tween_property(ppiv, "rotation:y", partner_yaw, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Callable(partner, "_on_swing_finished"))


## Starts the authored swing toward the current is_open state. Shared by local
## interaction and host-authoritative remote application (which never echoes).
## Steam: ATATSwingingDoor::_swingDuration (TAT.hpp:6216) / SetClosedState (TAT.hpp:6234) /
## OnDoorPositionChanged (TAT.hpp:6238); tween driver is port glue
func _begin_swing() -> void:
	_tweening = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	# Sprint Wave-2 (07-02): opening target is the remembered side (+90 back /
	# -90 front); closing always returns to 0. (07-09): a broken swing runs
	# BROKEN_SWING_MULTIPLIER x faster.
	var target: float = _open_sign * OPEN_YAW_RAD if is_open else 0.0
	var dur: float = SWING_SEC / (BROKEN_SWING_MULTIPLIER if is_broken else 1.0)
	_tween.tween_property(pivot, "rotation:y", target, dur).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_on_swing_finished)
	# A2-I01: the SecondPivot partner swings opposite-phase on the same
	# tween (r2 T2 subtract). No-op for single doors and for the partner
	# record itself, so co-op remote application stays single-source.
	_drive_partner(target, dur)


## W6b: a successful local interaction announces the new swing state. Solo play
## is a no-op; the transport decides whether this peer requests or applies.
## Sprint Wave-2 (07-02): the transport carries strings only ("open"/"close"),
## so the swing SIDE cannot ride this event yet — carriage needs a
## net_manager/mission_controller change (Lead02, flagged; not edited here).
## Port-only: NetManager world-event announce seam (host-authoritative carry); shipped replication
## is UE, transport is port (net_manager annotations)
func _announce_world_state() -> void:
	if NetManager == null or not NetManager.is_coop:
		return
	NetManager.send_world_event("open" if is_open else "close", name)


## W6b: apply the host-validated swing state on a peer. Idempotent, never
## announces, and retargets a local tween when the two peers disagree.
## Sprint Wave-2 (07-02): `p_front_side` carries the host's approach side
## (true = front angle -90 deg). The default keeps legacy 1-arg callers
## (mission_controller.gd `_on_world_event_applied`, fixtures) on the +90
## pin — the transport cannot carry the side yet (see _announce_world_state).
## Port-only: apply_remote_toggle() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func apply_remote_toggle(p_open: bool, p_front_side: bool = false) -> void:
	if pivot == null:
		return
	# CR457 Minor (swinging_door.gd:891/923): the open Boolean alone is not
	# the idempotency key — the swing TARGET is. A side disagreement (this
	# peer opened locally and is mid-tween or settled at the opposite
	# angle, host derived the other side from its cached sender position)
	# must retarget even when is_open already matches; only a matching
	# state AND target is a no-op. _begin_swing kills any live tween.
	var prev_sign: float = _open_sign
	if p_open:
		_open_sign = -1.0 if p_front_side else 1.0
	if is_open == p_open:
		var target: float = _open_sign * OPEN_YAW_RAD if p_open else 0.0
		if not _tweening and absf(pivot.rotation.y - target) <= 0.001:
			return
		if _tweening:
			var cur_target: float = prev_sign * OPEN_YAW_RAD if is_open else 0.0
			if absf(cur_target - target) <= 0.001:
				return
	if _tweening:
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_tweening = false
	is_open = p_open
	_begin_swing()


## Sprint Wave-2 (07-02): explicit-side alias of apply_remote_toggle for
## callers that know the host's approach side.
## Port-only: apply_remote_swing() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func apply_remote_swing(p_open: bool, p_front_side: bool = false) -> void:
	apply_remote_toggle(p_open, p_front_side)


## Steam: ATATSwingingDoor::MakeLockContext (TAT.hpp:6240) / SetLocked (TAT.hpp:6233); finish
## routing is port glue
func _on_lockpick_finished(success: bool, actor: Node) -> void:
	is_lockpicking = false
	# A4-07: the actor may already be freed (WeakRef-resolved to null at the
	# call sites); never compare/deref a dangling _lockpick_actor directly.
	if actor != null and is_instance_valid(actor) and actor.has_method("set_lockpicking_active"):
		actor.call("set_lockpicking_active", false)
	if _lockpick_actor != null and not is_instance_valid(_lockpick_actor):
		_lockpick_actor = null
	elif _lockpick_actor == actor:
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


## Steam: ATATSwingingDoor (TAT.hpp:6181) / BP_SwingingDoor_C
## (extracted/json/Gameplay/Interactables/Doors/BP_SwingingDoor.json)
func interact(actor: Node) -> void:
	# Sprint Wave-2 (07-15): window-class pivots are collision-only here;
	# the port has no window interaction (104/287 generated records).
	if _window_class:
		return
	if _tweening:
		return
	# Sprint Wave-2 (07-02): remember the approach side now so every swing
	# path (direct, key, lockpick-finish) opens to the correct side.
	_update_open_sign(actor)
	# B1 #334: key-locked doors never start the lockpick path. A matching key
	# unlocks and swings; anything else refuses silently (the prompt already
	# names the required key, so the outcome agrees with it).
	if key_locked:
		if _actor_has_key():
			key_locked = false
			_start_swing_toggle(actor)
		return
	if locked:
		# Sprint Wave-2 (07-14): a held matching key unlocks a pickable
		# KeyTag door directly (prompt precedence in get_interact_prompt).
		# 07-16 (Depth-1 final-fix #2): KeyItemInfo now consumed (see
		# _actor_has_key); the old tools-owned blind spot is closed.
		if key_tag != "" and _actor_has_key():
			set_locked(false, 0)
			key_locked = false
			_start_swing_toggle(actor)
			return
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
			NoiseBus.emit_noise(
				global_position,
				3.0,
				_noise_source(),
				"lockpick",
			) # authored LockPicking.Picked MaxRange 300cm (DT_HearingStimProperties LockPicked)
			# A4-07: hand the completion a WeakRef, not the raw actor: a freed
			# capture fails typed conversion at the call site before the
			# validity guard in _on_lockpick_finished can run. The WeakRef
			# degrades to null ("no actor") instead — hud.gd:1740 pattern.
			var actor_ref: WeakRef = weakref(actor)
			hud_node.call("start_lockpick_minigame", lvl, "Door Lock", func(success: bool = true) -> void:
				_on_lockpick_finished(success, actor_ref.get_ref() as Node)
			)
			return
		if actor != null and is_inside_tree():
			# A2-I02 fail-closed: no HUD seam -> no authored completion rule
			# exists -> locked stays locked. The old timed auto-success
			# (clampf(track,0.35,1.2) -> _on_lockpick_finished(true)) was a
			# fail-open invented rule; suites that need it opt in via
			# _headless_test_bypass_unlock (counted + printed, never silent).
			if Engine.has_meta("tat2_headless_lockpick_bypass"):
				is_lockpicking = true
				lockpick_updated.emit(true, lockpick_progress, lvl)
				NoiseBus.emit_noise(
					global_position,
					3.0,
					_noise_source(),
					"lockpick",
				) # authored LockPicking.Picked MaxRange 300cm (DT_HearingStimProperties LockPicked)
				_headless_test_bypass_unlock(actor)
				return
			# Fail closed loudly (A2-I02): clear the phantom pick so the
			# player is not frozen set_lockpicking_active with no session.
			if actor != null and actor.has_method("set_lockpicking_active"):
				actor.call("set_lockpicking_active", false)
			_lockpick_actor = null
			lockpick_updated.emit(false, lockpick_progress, lvl)
			return
		# A2-I02: off-tree/no-actor picks tick progress but NEVER complete
		# (the old `5.0/dmg` numerator auto-unlocked at progress 1.0).
		var dmg: float = LockableDoorScript.jam_damage_for_level(lvl)
		lockpick_progress = minf(0.99, lockpick_progress + 5.0 / maxf(dmg, 1.0))
		NoiseBus.emit_noise(
			global_position,
			3.0,
			_noise_source(),
			"lockpick",
		) # authored LockPicking.Picked MaxRange 300cm (DT_HearingStimProperties LockPicked)
		lockpick_updated.emit(true, lockpick_progress, lvl)
		return
	_start_swing_toggle(actor)


## A2-I02 audit surface: how many times the explicit headless test bypass
## fired process-wide. The fail-closed default never increments it.
## Port-only: headless_lockpick_bypass_total() port glue - no shipped UFunction counterpart
## verified; behaviour anchor in file header
static func headless_lockpick_bypass_total() -> int:
	return _headless_lockpick_bypass_count


## A2-I02: the ONLY headless unlock path left. Suites opt in explicitly
## (never silently): the call is counted and printed exactly once per use.
## Port-only: explicit counted headless test opt-in; never in shipped flow (see doc above)
func _headless_test_bypass_unlock(actor: Node) -> void:
	_headless_lockpick_bypass_count += 1
	print("[swinging_door] A2-I02 explicit headless lockpick bypass #%d (counted test opt-in; authored pick owed)" % _headless_lockpick_bypass_count)
	var wr: WeakRef = weakref(actor)
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self) and is_lockpicking:
		_on_lockpick_finished(true, wr.get_ref() as Node)


## Steam: ATATSwingingDoor::OnDoorRecentlySwung (TAT.hpp:6237) / OnDoorPositionChanged
## (TAT.hpp:6238); tween-finish tail is port glue
func _on_swing_finished() -> void:
	_tweening = false
	_update_leaf_collision()


## Registry key for this door's SawIncorrectObject event. Stable per door
## instance (mirrors the `"combat:%d"` key convention in guard_ai), unique
## across doors. Pure so tests can pin the format without a tree.
## Port-only: fixer_event_key_for() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func fixer_event_key_for(door_id: int) -> String:
	return "saw_incorrect_object:%d" % door_id


## This door's SawIncorrectObject event key (see fixer_event_key_for).
## Port-only: saw_incorrect_object_key() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func saw_incorrect_object_key() -> String:
	return fixer_event_key_for(get_instance_id())


## Announce a wrong-object event for this door: stamps the emit instant in the
## registry so the authored zero grace is anchored to the event, not to the
## first claim. Returns the event key a listener passes to
## `ReactionRoles.claim_fixer`. PORT INFERENCE (stated): the cook carries no
## per-sight emitter call, so the door owns the announce and the registry owns
## the caps; the guard perception that should call this is #89's seam.
## Port-only: announce_saw_incorrect_object() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func announce_saw_incorrect_object(now_ms: int) -> String:
	var key: String = saw_incorrect_object_key()
	ReactionRoles.open_fixer_event(key, now_ms)
	return key
