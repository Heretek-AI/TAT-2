extends Area3D
## Openable placed loot container (chest / display case / secret stash).
##
## One node is spawned per UE container marker by mission_controller. The
## container MESH is level geometry (spawned by the level loader) and is never
## duplicated here: this node is an Area3D trigger only, with no mesh children
## and no per-frame work.
##
## Opening is one-shot and instant (no Interact duration is authored on the
## container Blueprints). Major/minor containers spawn one loot item per
## authored slot entry (plus one per extra-spawner slot entry) from their
## mapped bucket, drawn uniformly over the authored bucket class list
## (duplicates in the list carry designer weight; native
## TATContainerSpawnerComponent pick body STILL_UNVERIFIED -- the old
## deterministic position-hash pick was invented and is deleted); the
## secret stash (kind "stash", no spawn bucket) is a deposit-all whose
## uses count binds only to shipped fields (none authored -- unbound,
## see loot_stash.gd) -- its own loot arrives as separately placed actors.

signal lockpick_updated(active: bool, progress: float, lock_level: int)
## W10-A3-GC: destructible container state. `container_broken` is the gameplay
## event (one per container, idempotent); `broken_changed` mirrors the visual
## layer swap for HUD/audio consumers. Both fire before the one-shot loot spawn
## so a listener can react to the smash independently of the loot payout.
signal container_broken(container: Node, actor: Node)
signal broken_changed(is_broken: bool)

const LootScript := preload("res://src/interact/loot_item.gd")
const LootInventoryScript := preload("res://src/interact/loot_inventory.gd")
const LootStashScript := preload("res://src/interact/loot_stash.gd")
const LockableDoorScript := preload("res://src/interact/lockpick_table.gd") # W4: statics extracted; door class deleted
const _VfxManager := preload("res://src/core/vfx_manager.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const CONTAINERS_PATH := "res://data/generated/gameplay/containers.json"
const LOOT_ACTORS_PATH := "res://data/generated/gameplay/loot_actors.json"
## W10-A3-GC: the hold-to-smash secondary action requires the player to face
## the container (ordinary interact has no facing cone by design). 0.5 is a
## ~60 deg half-angle, enough to forgive camera/body mismatch at 1.75 m.
const BREAK_HOLD_FACING_DOT: float = 0.5
## Raw UE centimetres -> Godot metres (UE X-fwd/Y-right/Z-up becomes
## Godot X-right/Y-up/Z-back: the same Y/Z swap the level extractor applies).
const CM_TO_M := 0.01

static var _containers: Dictionary = {}
static var _loot_tables: Dictionary = {}
## One warning per authored container class missing from containers.json.
static var _missing_class_warned: Dictionary = {}
## W9-P2 B2: authored locks applied as key-locks or counted here. The
## `unpickable` bucket is `CanBeLockpicked == false` ("unpickable", not "key
## only" — 26 of the 33 placed explicit-false actors carry no KeyTag
## (build/qa/w10/re-1-locks.md §3.3)). Wave 4 H-H14: an unpickable record WITH
## an authored `key_tag` sets `key_locked` (gated on
## `GameState.has_matching_key`); one WITHOUT stays open and is counted here.
static var _unpickable_excluded: Dictionary = {}
## A2-I02 (audit_gameplay §2.1 #2): counted opt-in for suites needing the
## old headless timed unlock. Default OFF: no-HUD interact fails closed.
## Every bypass ticks this counter and prints -- env-only bypass is
## counted/logged, never silent. Mirrors swinging_door.gd A2-I02.
static var _headless_lockpick_bypass_count: int = 0

@export var locked: bool = false
@export var lock_level: int = 0

var container_class: String = ""
var loot_tier: String = ""
## Authored actor name (level loader marker name). The destructible leaf/broken
## layers are keyed by it; empty means this container has no GC overlay.
var owner_name: String = ""
## W10-A3-GC: true after `break_container()`. The intact leaf is hidden and the
## authored broken overlay is shown; loot behaviour is unchanged (a smashed
## container opens once, exactly like an unlocked interact).
var broken: bool = false
## Phase 2 G-2: a bookcase owns two intact doors (and two broken overlays), so
## the bindings are arrays. `_gc_leaf` / `_gc_broken` stay as first-of aliases
## for existing readers (A2 playtest, HUD); new code uses the arrays.
var _gc_leaves: Array[Node3D] = []
var _gc_broken_layers: Array[Node3D] = []
var _gc_leaf: Node3D = null
var _gc_broken: Node3D = null
## Authored secret stash (containers.json kind "stash"): the trigger is a
## one-use deposit-all, never a loot spawner.
var is_stash: bool = false
var stash_uses: int = 0
var marker_pos: Vector3 = Vector3.ZERO
var marker_basis: Basis = Basis.IDENTITY
var slot_offset_cm: Vector3 = Vector3.ZERO
var slot_rotation_deg: Vector3 = Vector3.ZERO
## Sprint Wave-3 W2: ALL authored slot entries + extra spawners (containers.json).
var slot_entries: Array = []
## Sprint Wave-3 W2: authored breakable/lock-cap (containers.json rows).
var authored_breakable: bool = false
var lock_cap: int = 0
## Authored lock floor (containers.json lock_config.min_lock_level, mirrored
## from the per-instance `min_lock_level` when the producer emits one).
var lock_min: int = 0
## True when configure() found an authored containers.json row (the
## `rec is Dictionary` branch). Distinguishes authored zero-slot classes
## (spawn 0 primary items, loud error) from the name-fallback path (labelled
## single spawn at the marker).
var authored_row_found: bool = false
var extra_spawners: Array = []
var spawn_index: int = 0
var opened: bool = false
## Wave 4 H-H14: key-lock state, tracked separately from `locked` (mirrors
## `swinging_door.key_locked`: an unpickable `can_lockpick == false` record
## with an authored `key_tag` is key-locked, never pick-locked; `locked` stays
## false so the authored-lock tallies keep their shape). Live data check at
## 8b8ab7d0: no loot-container marker carries a `key_tag` (273 markers: 152
## locked pickable, 121 unlocked, 0 with key_tag, 0 with can_lockpick=false),
## so this branch is dormant on live data and must never invent a key — an
## unpickable container with no KeyTag keeps the existing unlocked behavior.
var key_locked: bool = false
var key_tag: String = ""
var lockpick_progress: float = 0.0
var is_lockpicking: bool = false
var _lockpick_actor: Node = null


## Port-only: Godot _ready group registration + record parse gate; shipped container is a UE actor,
## registration is port glue
func _ready() -> void:
	add_to_group("interactables")
	add_to_group("loot_containers")
	set_meta("opened", false)
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = true
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.0
	col.shape = sph
	add_child(col)
	# No meshes: container visuals are level geometry. The per-frame distance
	# gate is off until a lockpick session starts (R10 authored cancel radius).
	set_process(false)


## Port-only: Godot _process lockpick-distance upkeep only (header: no per-frame work otherwise);
## no shipped tick verified
func _process(_delta: float) -> void:
	check_lockpick_distance()


## Port-only: Godot teardown clearing lockpick actor; no shipped UFunction counterpart
func _exit_tree() -> void:
	_clear_actor_lockpicking()


## Port-only: containers() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func containers() -> Dictionary:
	if _containers.is_empty():
		if FileAccess.file_exists(CONTAINERS_PATH):
			var f: FileAccess = FileAccess.open(CONTAINERS_PATH, FileAccess.READ)
			if f != null:
				var data: Variant = JSON.parse_string(f.get_as_text())
				if data is Dictionary:
					_containers = (data as Dictionary).get("classes", {})
	return _containers


## Port-only: loot_tables() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func loot_tables() -> Dictionary:
	if _loot_tables.is_empty():
		if FileAccess.file_exists(LOOT_ACTORS_PATH):
			var f: FileAccess = FileAccess.open(LOOT_ACTORS_PATH, FileAccess.READ)
			if f != null:
				var data: Variant = JSON.parse_string(f.get_as_text())
				if data is Dictionary:
					_loot_tables = {
						"buckets": (data as Dictionary).get("buckets", {}),
						"actors": (data as Dictionary).get("actors", {}),
					}
	return _loot_tables


## Weighted pick from a bucket class list: uniform draw over list entries,
## so duplicates in the authored list carry the designer weight (the
## distribution shipped bucket data preserves). STILL_UNVERIFIED: the
## native TATContainerSpawnerComponent pick body/stream is unrecovered
## (closer: native dump of the spawner component); the invented
## deterministic position-hash formula is deleted. pos/order are retained
## for call-site compat and ignored. mission_controller delegates here.
## Port-only: bucket_index() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func bucket_index(_pos: Vector3, _order: int, size: int) -> int:
	if size <= 0:
		return 0
	return randi_range(0, size - 1)


## Raw UE slot offset (cm, X-fwd/Y-right/Z-up) -> Godot metres (Y/Z swapped,
## like the level extractor).
## Port-only: ue_offset_to_godot() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func ue_offset_to_godot(offset_cm: Vector3) -> Vector3:
	return Vector3(offset_cm.x * CM_TO_M, offset_cm.z * CM_TO_M, offset_cm.y * CM_TO_M)


## Slot FRotator (degrees, UE frame: Pitch about Y, Yaw about Z, Roll about X)
## combined with the marker orientation -> Godot euler degrees for the loot
## visual. The UE rotation is conjugated by the extractor's Y/Z swap (P) into
## Godot space, then composed with the marker basis.
## Port-only: slot_world_rotation() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func slot_world_rotation(marker: Basis, pitch: float, yaw: float, roll: float) -> Vector3:
	var b_ue: Basis = Basis(
		Vector3(0, 0, 1),
		deg_to_rad(yaw),
	) * Basis(Vector3(0, 1, 0), deg_to_rad(pitch)) * Basis(Vector3(1, 0, 0), deg_to_rad(roll))
	var swap := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	var b_godot: Basis = swap * b_ue * swap
	var e: Vector3 = (marker * b_godot).get_euler()
	return Vector3(rad_to_deg(e.x), rad_to_deg(e.y), rad_to_deg(e.z))


## Marker transform for the Area: position + orientation only. Marker scale is
## recorded on the entry but never applied to the trigger (it would distort
## the interaction sphere).
## Port-only: marker_transform() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func marker_transform(entry: Dictionary) -> Transform3D:
	var pos: Vector3 = entry.get("pos", Vector3.ZERO)
	var b: Array = entry.get("basis", [1, 0, 0, 0, 1, 0, 0, 0, 1])
	var basis := Basis.IDENTITY
	if b.size() >= 9:
		basis = Basis(
			Vector3(float(b[0]), float(b[3]), float(b[6])),
			Vector3(float(b[1]), float(b[4]), float(b[7])),
			Vector3(float(b[2]), float(b[5]), float(b[8]))
		).orthonormalized()
	return Transform3D(basis, pos)


## W9-P2 B2: record an authored unpickable lock. Wave 4 H-H14: a record WITH
## an authored `key_tag` is key-locked (see configure); one WITHOUT stays
## open. Both shapes are counted here so the tally stays observable without
## per-instance spam.
## Port-only: unpickable-exclusion tally (key-locked vs open per doc above); no shipped UFunction
## counterpart verified
func _note_unpickable_exclusion(p_class: String) -> void:
	var seen: int = int(_unpickable_excluded.get(p_class, 0))
	_unpickable_excluded[p_class] = seen + 1
	if seen == 0:
		print(
			"[loot_container] authored unpickable lock counted (key-tagged records key-lock, others stay open): ",
			p_class,
		)


## Port-only: unpickable_exclusions() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func unpickable_exclusions() -> Dictionary:
	return _unpickable_excluded.duplicate()


## Deprecated alias of `unpickable_exclusions()` (W10-A defect 8 label rename).
## Kept so callers written before the rename — e.g. tests/test_w9p2_locks.gd,
## which must not be edited — keep reading the same per-class tally.
## Port-only: key_only_exclusions() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func key_only_exclusions() -> Dictionary:
	return unpickable_exclusions()


## Port-only: once-per-class missing-container warning; no shipped UFunction counterpart
func _warn_missing_container_class(p_class: String) -> void:
	if _missing_class_warned.has(p_class):
		return
	_missing_class_warned[p_class] = true
	push_warning(
		"[loot_container] containers.json has no row for '",
		p_class,
		"' (data tree older than tools/parse_containers.py CLASSES; run make normalize); opening via the authored *_MajorLoot/*_MinorLoot tier bucket",
	)


## Port-only: set_locked() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
func set_locked(p_locked: bool, p_lock_level: int = 1) -> void:
	locked = p_locked
	# Wave2 Lane E D8: an authored level-0 lock stays level 0.
	lock_level = clampi(p_lock_level, 0, 6) if p_locked else 0
	lockpick_progress = 0.0
	is_lockpicking = false


## Port-only: get_minigame_variation() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func get_minigame_variation() -> Dictionary:
	if lock_level <= 0:
		return {}
	return LockableDoorScript.minigame_variation_for_level(lock_level, spawn_index)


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


## Must be called before add_child (like world_pickup.setup). Resolves the
## loot tier and first slot entry from containers.json; unknown classes and
## unreadable JSON fail closed to kind "none" (openable, no loot, nothing
## invented); the stash class name still resolves to the deposit trigger.
## Steam: UTATLootInventoryComponent::GetRandomLootItem (TAT.hpp:10772) / ATATLootActorBase
## (TAT.hpp:5361) (extracted/json/Gameplay/Loot/Actors/BP_LootActor_Base.json)
func configure(p_class: String, entry: Dictionary, p_index: int) -> void:
	container_class = p_class
	spawn_index = p_index
	owner_name = str(entry.get("owner", ""))
	marker_pos = entry.get("pos", Vector3.ZERO)
	var tr := marker_transform(entry)
	marker_basis = tr.basis
	transform = tr
	var rec: Variant = containers().get(p_class, null)
	if rec is Dictionary:
		authored_row_found = true
		authored_breakable = str((rec as Dictionary).get("breakable_source", "")) == "authored_breakable"
		var lc_v: Variant = (rec as Dictionary).get("lock_config", null)
		if lc_v is Dictionary:
			lock_cap = int((lc_v as Dictionary).get("max_lock_level", 0))
			lock_min = int((lc_v as Dictionary).get("min_lock_level", 0))
		var kind := str((rec as Dictionary).get("kind", "none"))
		if kind == "stash":
			is_stash = true
			# Uses bind only to shipped fields: the extracted ThinWall CDO
			# (extracted/json/Gameplay/Loot/Actors/Stash/
			# BP_LootStashInteractable_Secret_ThinWall.json, Default__
			# properties) carries no uses/count field, and the producer
			# stash_uses/one_use row fields are inventions -- ignored.
			# default_uses() is the unbound sentinel (-1) until shipped.
			stash_uses = LootStashScript.default_uses()
		elif kind == "major" or kind == "minor":
			loot_tier = kind
			# Sprint Wave-3 W2 (audit 07 P0): store ALL slot entries. The old
			# code read slots[0] only, truncating multi-slot containers
			# (Bookcase Minor 4 slots, DisplayCaseD 2) to one item. Producer
			# data is correct; the consumer dropped it.
			slot_entries = (rec as Dictionary).get("slot_entries", []) as Array
			extra_spawners = (rec as Dictionary).get("extra_spawners", []) as Array
			if not slot_entries.is_empty() and slot_entries[0] is Dictionary:
				var off: Array = (slot_entries[0] as Dictionary).get("offset_cm", [0, 0, 0])
				var rot: Array = (slot_entries[0] as Dictionary).get("rotation_deg", [0, 0, 0])
				if off.size() >= 3:
					slot_offset_cm = Vector3(float(off[0]), float(off[1]), float(off[2]))
				if rot.size() >= 3:
					slot_rotation_deg = Vector3(float(rot[0]), float(rot[1]), float(rot[2]))
	# Name-based fallback when containers.json is unreadable OR missing an
	# authored container class: the authored Blueprint name carries the bucket
	# tier (`*_MajorLoot_C` / `*_MinorLoot_C`) and the per-tier authored spawn
	# bucket supplies the actors, so the marker still opens with authored loot.
	# Phase 2 G-1 landed the producer rows + loader allowlist for the K-06
	# classes (bookcases/safes); this fallback stays for a stale data tree, and
	# slot offsets are unknown for such a class, so the loot spawns at the
	# marker (labelled fallback, never invented).
	if loot_tier == "" and p_class.find("MajorLoot") >= 0:
		loot_tier = "major"
		_warn_missing_container_class(p_class)
	elif loot_tier == "" and p_class.find("MinorLoot") >= 0:
		loot_tier = "minor"
		_warn_missing_container_class(p_class)
	# The secret stash class keeps working (deposit trigger) when containers.json
	# is unreadable, with the unbound-uses default (no shipped count field).
	if p_class.find("LootStashInteractable") >= 0:
		is_stash = true
		if stash_uses == 0:
			stash_uses = LootStashScript.default_uses()
	# W9-P2 B2 authored locks only; no level is invented from the spawn index.
	# PORT DECISION (labelled, not authored data): the dump has **no**
	# per-instance lock level (`LockLevel`/`lock_level` appear 0 times in
	# 12,541 JSONs). The only numeric per-instance value is
	# `_lockConfig.MaxLockLevel`, a cap, so the record's level = that cap,
	# clamped to this consumer's 1..6 range; a record that is `locked` with no
	# authored cap locks at 1 (the minimum, never a formula). Absence of
	# `locked` means unlocked: class-default `_locked` values (BP_SmallSafe_C /
	# BP_LargeFancySafe_C) are CDO defaults, not placed authoring.
	#
	# Unpickable authored locks (`_lockConfig.CanBeLockpicked == false`) with an
	# authored `KeyTag` are key-locked (Wave 4 H-H14, the `swinging_door`
	# key-only shape): `locked` stays false, the prompt names the required
	# key via the authored `KeyRequired` row, and `interact()` gates on
	# `GameState.has_matching_key()`. Unpickable WITHOUT a key stays open and
	# is counted/labelled once per class (no per-instance spam). W10-A
	# defect 8: the flag means "cannot be picked", not "needs a key"
	# (re-1-locks.md §3.3). Live data has no key_tagged container marker, so
	# no key is ever invented here. Unsupported container classes never
	# reach this function at all (level_loader.LOOT_CONTAINER_CLASSES gates
	# them; BP_ChestTrunk_C / BP_BookcaseB_C / BP_UtilityBoxA_MinorLoot_C are
	# still outside it — Phase 2 G-1 landed the bookcase/safe rows only).
	key_tag = str(entry.get("key_tag", ""))
	key_locked = false
	if entry.get("locked") == true:
		var can_pick: Variant = entry.get("can_lockpick", null)
		if can_pick is bool and not bool(can_pick):
			_note_unpickable_exclusion(p_class)
			# Sprint Wave-3 W2 (audit 07 P1 #5): unpickable without an
			# authored KeyTag opener used to stay fully open (silent).
			if key_tag == "":
				push_error("[loot_container] unpickable container '%s' has no authored KeyTag opener; failing closed (stays shut)" % p_class)
				set_locked(true, 1)
				key_locked = true
			else:
				key_locked = true
		else:
			# Sprint Wave-3 W2 (audit 07 P1 #5): cap-as-lock-level is REFUTED
			# (KF109 chest is LOCK LEVEL 1 vs cap 3). No per-instance level
			# exists in the dumps, so level = 1 clamped into the authored
			# [min,max] band (mirrors swinging_door.gd band logic): the cap is
			# a CEILING only, the authored min_lock_level is a FLOOR, and a
			# locked container never sits at level 0.
			var cap_lvl: int = int(entry.get("max_lock_level", lock_cap if lock_cap > 0 else 1))
			var mn: int = int(entry.get("min_lock_level", lock_min))
			var eff_max: int = cap_lvl if cap_lvl > 0 else maxi(mn, 1)
			set_locked(true, clampi(maxi(1, mn), 1, maxi(eff_max, 1)))


## W10-A3-GC: bind the level-owned intact leaves and hidden broken overlays for
## this container's actor. Phase 2 G-2: both arguments are arrays (a bookcase
## has two doors); a single Node3D is still accepted for old callers and
## normalised. Safe to call with empty arrays (a map that authors no GC).
## Port-only: bind_gc_visuals() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func bind_gc_visuals(leaves: Variant, broken_layers: Variant) -> void:
	_gc_leaves.clear()
	_gc_broken_layers.clear()
	_collect_gc_nodes(leaves, _gc_leaves)
	_collect_gc_nodes(broken_layers, _gc_broken_layers)
	_gc_leaf = _gc_leaves[0] if not _gc_leaves.is_empty() else null
	_gc_broken = _gc_broken_layers[0] if not _gc_broken_layers.is_empty() else null
	_apply_gc_visuals()


## Port-only: GodotCrate visual-layer node collection for the destructible swap; shipped mesh is
## level geometry, collection is port glue
static func _collect_gc_nodes(src: Variant, out: Array[Node3D]) -> void:
	if src is Node3D:
		out.append(src as Node3D)
	elif src is Array:
		for n_var: Variant in (src as Array):
			if n_var is Node3D:
				out.append(n_var as Node3D)


## Steam: UTATLootInventoryComponent::GetRandomLootItem (TAT.hpp:10772) / ATATLootActorBase
## (TAT.hpp:5361) (extracted/json/Gameplay/Loot/Actors/BP_LootActor_Base.json)
func is_broken() -> bool:
	return broken


## True when the level bound an authored broken overlay. The gameplay smash
## trigger requires this, so a stash/storefront container that authors no GC is
## never turned into a broken trigger with no visual.
## Port-only: has_broken_overlay() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func has_broken_overlay() -> bool:
	for b: Node3D in _gc_broken_layers:
		if b != null and is_instance_valid(b):
			return true
	return false


## Swap the intact lid/door for the authored broken overlay and open the
## container once. This is the destruction event; it bypasses the lock exactly
## like the authored breakable component does, but never duplicates loot (the
## one-shot `opened` guard stays the only loot gate). Returns false when the
## container was already broken.
## Steam: UTATLootInventoryComponent::GetRandomLootItem (TAT.hpp:10772) / ATATLootActorBase
## (TAT.hpp:5361) (extracted/json/Gameplay/Loot/Actors/BP_LootActor_Base.json)
func break_container(actor: Node = null) -> bool:
	if broken:
		return false
	broken = true
	set_meta("broken", true)
	add_to_group("broken_containers")
	_clear_actor_lockpicking()
	_apply_gc_visuals()
	broken_changed.emit(true)
	# A5-04: authored break dust through the facade (placed system switch-on;
	# the broken overlay above stays the persistent visual).
	_VfxManager.request_niagara_system(
		"NS_ChestBreakDust", self, global_position)
	container_broken.emit(self, actor)
	if is_inside_tree():
		NoiseBus.emit_noise(global_position, 6.0, _noise_source(), "break")
	if not opened:
		_open_container()
	return true


## Port-only: GodotCrate broken-state visual swap; container_broken/broken_changed events are port
## presentation (header)
func _apply_gc_visuals() -> void:
	for leaf: Node3D in _gc_leaves:
		if leaf != null and is_instance_valid(leaf):
			leaf.visible = not broken
	for layer: Node3D in _gc_broken_layers:
		if layer != null and is_instance_valid(layer):
			layer.visible = broken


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
## Port-only: routes lockpick cancel through HUD owner; cancel routing is port glue, no shipped
## cancel UFunction verified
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
	if is_stash:
		return LootStashScript.prompt_for(stash_uses, LootInventoryScript.has_depositable())
	if opened:
		return UIStringsScript.loc("[Opened]") ## PORT COPY (no authored row)
	# Wave 4 H-H14: a key-locked container never offers the lockpick path. A
	# matching key unlocks via the authored `KeyUnlock` row; anything else
	# names the required key via the authored `KeyRequired` row.
	if key_locked and not _actor_has_key():
		# 07-20: never interpolate an empty key name into the authored
		# `Requires {Key}` template (fail-closed unpickable containers carry
		# key_locked=true with key_tag=="").
		if key_tag == "":
			return InputGlyphs.prompt("interact", "Locked") ## PORT COPY (no authored row)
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
	if locked:
		if is_lockpicking:
			return UIStringsScript.loc("[Picking Lock...]") ## PORT COPY (no authored row)
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper("ST_Lockpicking", "Lockpicking.Pompt.Start", "Pick Lock"),
		) + "\n" + UIStringsScript.st_template(
			"ST_Lockpicking",
			"LockPicking.Lock.Level",
			"Lock Level {LockLevel}",
			{ "LockLevel": str(lock_level) },
		)
	return InputGlyphs.prompt(
		"interact",
		UIStringsScript.st_upper("ST_Interactables", "PromptOpen", "Open"),
	)


## W10-A3-GC: the deliberate smash is the existing stacked secondary hold (F),
## the same contract doors use for [HOLD] LOCK. It is offered only on an
## unbroken container that owns an authored broken overlay. The verb is the
## authored ST_Interactables.PromptDestroyDeployable row; the keycap prefix is
## port copy.
## Port-only: get_interact_secondary_prompt() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
func get_interact_secondary_prompt() -> String:
	if broken or opened or is_stash:
		return ""
	# Lane C2 (#336, KF109): display cases lock with [HOLD] instead of smashing.
	# #371: the LOCK offer stays available even when an authored broken
	# overlay is bound (the old overlay guard hid LOCK and offered DESTROY
	# instead); the `broken` guard above still suppresses both once broken.
	if container_class.find("DisplayCase") >= 0 and not locked and not key_locked:
		return InputGlyphs.prompt(
			"interact",
			"[HOLD] " + UIStringsScript.st_upper(
				"ST_Lockpicking",
				"LockPicking.Lock.NoKeyLock",
				"Lock",
			),
		)
	if not has_broken_overlay():
		return ""
	return InputGlyphs.prompt(
		"interact",
		"[HOLD] " + UIStringsScript.st_upper(
			"ST_Interactables",
			"PromptDestroyDeployable",
			"Destroy",
		),
	)


## W10-A3-GC secondary action: hold F to smash the container open. Ordinary
## interact (tap E) still opens/lockpicks and never calls break_container, so a
## locked container is not bypassed by a tap. The player must face the container
## for the smash, unlike side-accessible ordinary interaction.
## Steam: UTATLootInventoryComponent::GetRandomLootItem (TAT.hpp:10772) / ATATLootActorBase
## (TAT.hpp:5361) (extracted/json/Gameplay/Loot/Actors/BP_LootActor_Base.json)
func interact_hold(actor: Node) -> void:
	if broken or opened or is_stash:
		return
	# Lane C2 (#336, KF109): closed unlocked display cases [HOLD] LOCK (within
	# the authored lock band); destructible chests keep break_container below.
	# #371: stays available with a broken overlay bound, clears any stale
	# lockpick session/progress, and emits the same "lock" noise the door
	# relock path uses (AudioManager mirrors tag "lock" to its lockpick SFX).
	if container_class.find("DisplayCase") >= 0 and not locked and not key_locked:
		var src: Node = actor if actor != null and is_instance_valid(actor) else self
		set_locked(true, maxi(lock_level, 1))
		_clear_actor_lockpicking()
		lockpick_updated.emit(false, 0.0, lock_level)
		if is_inside_tree():
			NoiseBus.emit_noise(global_position, 3.0, src, "lock")
		return
	# Sprint Wave-3 W2 (audit 07 P0 #4): a LOCKED display case must never
	# fall through to DESTROY (unlock -> HOLD relocks -> HOLD smashes
	# bypassed the authored pick verb, KF078/KF108 PRESS TO CRACK).
	if container_class.find("DisplayCase") >= 0 and (locked or key_locked):
		return
	if not authored_breakable:
		# No authored breakable row: the smash verb does not exist here.
		return
	if not has_broken_overlay():
		return
	if actor is Node3D:
		var a: Node3D = actor as Node3D
		var to: Vector3 = global_position - a.global_position
		to.y = 0.0
		var fwd: Vector3 = -a.global_transform.basis.z
		fwd.y = 0.0
		if to.length() > 0.05 and fwd.length() > 0.05 \
				and fwd.normalized().dot(to.normalized()) < BREAK_HOLD_FACING_DOT:
			return
	break_container(actor)


## Interaction LOS point (W2): the marker origin sits on the floor, so the
## generic origin + 0.5 m lands inside the chest/wardrobe mesh. +1.4 m clears
## every authored container lid and stays inside the 1.75 m player reach.
## Port-only: interact-protocol seam (get_interact_point) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 1.4


## Port-only: clears port lockpicking flag + process; no shipped UFunction counterpart verified
func _clear_actor_lockpicking() -> void:
	is_lockpicking = false
	set_process(false)
	if (_lockpick_actor != null
			and is_instance_valid(_lockpick_actor)
			and _lockpick_actor.has_method("set_lockpicking_active")):
		_lockpick_actor.call("set_lockpicking_active", false)
	_lockpick_actor = null


## Port-only: scene-tree HUD lookup; shipped HUD is UMG, lookup glue is port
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


## Port-only: HUD lockpick label formatter (level suffix owned by HUD per body cite C4-05); no
## shipped label UFunction verified
func _container_label() -> String:
	# The HUD appends "— LV n" itself (hud.start_lockpick_minigame); embedding
	# the level here produced "DOOR LOCK (LV 3) — LV 3" (C4-05).
	if container_class.find("DisplayCase") >= 0:
		return UIStringsScript.loc("Display Safe") ## PORT COPY (no authored row)
	if container_class.find("Chest") >= 0:
		return UIStringsScript.loc("Locked Chest") ## PORT COPY (no authored row)


	return UIStringsScript.loc("Safe Lock") ## PORT COPY (no authored row)


## P1 container noise sourced self: same HUD-arcs gap as the doors (guards
## heard lockpicking, the player saw no feedback). Emit with the stored player
## driver when one is mid-interaction (UE lockpick noise path).
## Port-only: noise-emitter source selector (stored lockpick actor or self); UE lockpick noise path
## per doc above, selector is port glue
func _noise_source() -> Node:
	if _lockpick_actor != null and is_instance_valid(_lockpick_actor):
		return _lockpick_actor
	return self


## Port-only: lockpick-finish router (unlock -> _open_container); shipped pick resolution is UE
## ability/tag flow, router is port glue
func _on_lockpick_finished(success: bool, actor: Node) -> void:
	is_lockpicking = false
	set_process(false)
	# A4-07: freed actor resolves to null at the call sites; never compare a
	# dangling _lockpick_actor directly.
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
		_open_container()
	else:
		_VfxManager.spawn_lockpick_sparks(get_parent(), global_position + Vector3(0.0, 0.5, 0.0))
		NoiseBus.emit_noise(global_position, 5.0, _noise_source(), "lockpick")
		lockpick_updated.emit(false, lockpick_progress, lock_level)


## A2-I02 audit surface: how many times the explicit headless test bypass
## fired process-wide. The fail-closed default never increments it.
## Port-only: headless_lockpick_bypass_total() port glue - no shipped UFunction counterpart
## verified; behaviour anchor in file header
static func headless_lockpick_bypass_total() -> int:
	return _headless_lockpick_bypass_count


## A2-I02: the ONLY headless unlock path left. Suites opt in explicitly
## (never silently): counted + printed exactly once per use.
## Port-only: explicit counted headless test opt-in; never in shipped flow (see doc above)
func _headless_test_bypass_unlock(actor: Node) -> void:
	_headless_lockpick_bypass_count += 1
	print("[loot_container] A2-I02 explicit headless lockpick bypass #%d (counted test opt-in; authored pick owed)" % _headless_lockpick_bypass_count)
	var wr: WeakRef = weakref(actor)
	await get_tree().create_timer(0.35).timeout
	if is_instance_valid(self) and is_lockpicking:
		_on_lockpick_finished(true, wr.get_ref() as Node)


## Wave 4 H-H14: true when the player holds the key this container wants.
## Pure (no tree) so the prompt and the outcome agree. Reuses the generic
## `GameState.has_matching_key()` (exact id, `Item.Key.Vault.*` generic
## `key_vault` fallback, Guildhall/Manor namespaced tags) verbatim — never a
## local reimplementation, never an invented key.
## Port-only: delegates to GameState.has_matching_key verbatim (doc above); key predicate itself is
## port GameState (ANN2-A)
func _actor_has_key() -> bool:
	if key_tag == "":
		return false
	return GameState.has_matching_key(key_tag)


## One-shot open (after unlocking if locked). Major/minor containers spawn
## one loot item per authored slot entry at the marker position plus the slot
## offset (plus extra-spawner slots); a stash marker deposits the carried
## haul (one use) and spawns nothing.
## Steam: UTATLootInventoryComponent::GetRandomLootItem (TAT.hpp:10772) / ATATLootActorBase
## (TAT.hpp:5361) (extracted/json/Gameplay/Loot/Actors/BP_LootActor_Base.json)
func interact(actor: Node) -> void:
	# Stash triggers are deposit-all points, not containers: they stay usable
	# while a use remains and never spawn loot.
	if is_stash:
		_deposit_stash(actor)
		return
	if opened:
		return
	# Wave 4 H-H14: key-locked containers never start the lockpick path. A
	# matching key unlocks and opens; anything else refuses silently (the
	# prompt already names the required key, so the outcome agrees with it).
	if key_locked:
		if _actor_has_key():
			key_locked = false
			_open_container()
		return
	if locked:
		if is_lockpicking:
			return
		var lvl: int = clampi(lock_level, 0, 6)
		lock_level = lvl
		if actor != null and actor.has_method("set_lockpicking_active"):
			_lockpick_actor = actor
			actor.call("set_lockpicking_active", true)
		var hud_node: Node = _find_hud()
		if actor != null and hud_node != null and hud_node.has_method("start_lockpick_minigame"):
			is_lockpicking = true
			set_process(true)
			lockpick_updated.emit(true, lockpick_progress, lvl)
			NoiseBus.emit_noise(global_position, 4.0, _noise_source(), "lockpick")
			# A4-07: WeakRef capture (see swinging_door.gd) so a freed actor
			# degrades to null instead of a typed-conversion error.
			var actor_ref: WeakRef = weakref(actor)
			hud_node.call("start_lockpick_minigame", lvl, _container_label(), func(success: bool = true) -> void:
				_on_lockpick_finished(success, actor_ref.get_ref() as Node)
			)
			return
		if actor != null and is_inside_tree():
			# A2-I02 fail-closed: no HUD seam -> no authored completion rule
			# -> locked stays locked. The old timed auto-success was a
			# fail-open invented rule; suites opt in via the counted bypass.
			if Engine.has_meta("tat2_headless_lockpick_bypass"):
				is_lockpicking = true
				set_process(true)
				lockpick_updated.emit(true, lockpick_progress, lvl)
				NoiseBus.emit_noise(global_position, 4.0, _noise_source(), "lockpick")
				_headless_test_bypass_unlock(actor)
				return
			# Fail closed loudly: clear the phantom pick (cleanup reachable).
			_clear_actor_lockpicking()
			lockpick_updated.emit(false, lockpick_progress, lvl)
			return
		# A2-I02: off-tree/no-actor interact NEVER opens instantly (the old
		# tail set locked=false + progress 1.0 + _open_container()).
		return
	# Unlocked (and not key-locked): open once. The `opened` gate above is
	# the only once-gate, so a second press spawns nothing (T2-19-A).
	_open_container()


## Port-only: HUD confirm-panel deposit-all request (Wave2 Lane E D3 per body cite); shipped stash
## is ATATLootStashInteractable (TAT.hpp:5380), panel glue is port
func _deposit_stash(actor: Node) -> void:
	# Wave2 Lane E D3: a depositable stash first asks the HUD confirm panel
	# (Cash in Hand / Stashed values, [X] deposit / [B] cancel); deposit_all
	# runs only on confirmation. No HUD/confirm seam (headless, mocks) keeps
	# the direct deposit_all path.
	if stash_uses != 0 and LootInventoryScript.has_depositable():
		var hud_node: Node = _find_hud()
		if hud_node != null and hud_node.has_method("show_stash_confirm"):
			var cash_in_hand: int = 0
			for entry_v: Variant in GameState.carried_loot:
				if (entry_v is Dictionary
						and not bool((entry_v as Dictionary).get("is_quest_item", false))):
					cash_in_hand += maxi(int((entry_v as Dictionary).get("value", 0)), 0)
			var confirm_origin: Vector3 = (actor as Node3D).global_position if actor is Node3D else global_position
			var shown_v: Variant = hud_node.call("show_stash_confirm", cash_in_hand, maxi(GameState.stashed_loot_value, 0), func() -> void:
				if (actor is Node3D
						and (actor as Node3D).global_position.distance_to(confirm_origin) > 1.75):
					# Walked away while confirming: cancel, consume nothing (review R6).
					return
				_do_deposit_stash(actor))
			if bool(shown_v):
				return
	_do_deposit_stash(actor)


## Port-only: deposit-all executor (opened flag + inventory move); shipped deposit is
## ATATLootStashInteractable flow (TAT.hpp:5380), executor is port glue
func _do_deposit_stash(actor: Node) -> void:
	opened = true
	set_meta("opened", true)
	var result: Dictionary = LootStashScript.deposit_all(self, stash_uses)
	if bool(result.get("ok", false)):
		stash_uses = int(result.get("uses_left", stash_uses))
		return
	# H-M18: opening the lid is physical (T2-19-B: an empty stash still opens),
	# but a failed deposit re-prompts on EVERY press. Gating the toast on
	# "first open only" left repeat presses on an empty/spent stash silent.
	var hud_node: Node = _find_hud()
	if hud_node != null and hud_node.has_method("show_toast"):
		hud_node.call("show_toast", str(result.get("prompt", "")))


## Port-only: one-shot open executor (header: instant, no authored Interact duration); spawn leg
## delegates to _spawn_* below, driver is port glue
func _open_container() -> void:
	if opened:
		return
	opened = true
	set_meta("opened", true)
	if loot_tier != "major" and loot_tier != "minor":
		return
	var host: Node = get_parent()
	if host == null:
		return
	# Sprint Wave-3 W2 (audit 07 P0): ONE item per authored slot entry
	# (Bookcase Minor 4, DisplayCaseD 2, others 1) plus one item per
	# extra_spawners slot entry (ChestTrunk/SmallSafe/Bookcase Major extras).
	# The single `opened` gate above stays the only once-gate.
	# 07-29: an authored class with ZERO authored slots spawns 0 primary items
	# (loud error) instead of inventing one; only the name-fallback path (no
	# authored row, offsets unknown) keeps its labelled 1-at-marker spawn.
	# Extra spawners still spawn either way.
	var slot_count: int
	if authored_row_found and slot_entries.is_empty():
		push_error(
			"[loot_container] authored class '%s' has zero authored slot_entries; spawning 0 primary items (extras still spawn)"
			% container_class
		)
		slot_count = 0
	else:
		slot_count = maxi(slot_entries.size(), 1)
	for si: int in range(slot_count):
		_spawn_slot_item(host, si)
	for ei: int in range(extra_spawners.size()):
		_spawn_extra_item(host, ei)


## Spawn one authored-tier item for slot `si` (bucket pick seeded by si so
## multi-slot containers yield distinct items deterministically).
## Steam: authored container slot entries (containers.json, producer over BP containers under
## extracted/json/Gameplay/Interactables/Containers); spawn driver is port glue
func _spawn_slot_item(host: Node, si: int) -> void:
	var s_off: Vector3 = slot_offset_cm
	var s_rot: Vector3 = slot_rotation_deg
	if si < slot_entries.size() and slot_entries[si] is Dictionary:
		var off: Array = (slot_entries[si] as Dictionary).get("offset_cm", [0, 0, 0])
		var rot: Array = (slot_entries[si] as Dictionary).get("rotation_deg", [0, 0, 0])
		if off.size() >= 3:
			s_off = Vector3(float(off[0]), float(off[1]), float(off[2]))
		if rot.size() >= 3:
			s_rot = Vector3(float(rot[0]), float(rot[1]), float(rot[2]))
	_spawn_loot_item(host, loot_tier, spawn_index + si, s_off, s_rot)


## Shared spawn core for primary slots and extra-spawner slots: bucket pick
## (uniform RNG draw over the authored bucket list, duplicates = weight;
## seed_idx feeds only the labelled tier_entry fallback when the bucket
## resolves no actor row), actor-row resolution, tag assignment,
## placement at the authored slot offset/rotation, grounding. Callers
## resolve offset/rotation + seed.
## Steam: DA_SpawnBucket_MinorLoot/DA_SpawnBucket_MajorLoot buckets + ETATLootType
## MinorLoot/MajorLoot (TAT.hpp:600 via N1_NATIVE); bucket pick body STILL_UNVERIFIED per
## header, placer is port glue
func _spawn_loot_item(
	host: Node,
	p_tier: String,
	seed_idx: int,
	s_off: Vector3,
	s_rot: Vector3,
) -> void:
	var tables := loot_tables()
	var buckets: Dictionary = tables.get("buckets", {})
	var bucket: Array = (buckets.get(p_tier, {}) as Dictionary).get("classes", [])
	var actors: Dictionary = tables.get("actors", {})
	var l := LootScript.new()
	l.loot_tier = p_tier
	l.is_quest_item = false
	var loot_row: String = ""
	var resolved := false
	if not bucket.is_empty():
		var cls := str(bucket[bucket_index(marker_pos, seed_idx, bucket.size())])
		var a: Variant = actors.get(cls, null)
		if a is Dictionary:
			l.item_name = str((a as Dictionary).get("name", UIStringsScript.loc("Noble Relic"))) ## PORT COPY (no authored row)
			l.display_name = l.item_name
			l.value = int((a as Dictionary).get("value", 75))
			l.mesh_path = str((a as Dictionary).get("mesh_res", ""))
			l.carry_mesh_path = str((a as Dictionary).get("carry_mesh_res", ""))
			l.is_large_carry = bool((a as Dictionary).get("is_large_carry", false))
			loot_row = str((a as Dictionary).get("row", ""))
			resolved = true
	if not resolved:
		var entry: Dictionary = LootScript.tier_entry(p_tier, seed_idx)
		l.item_name = str(entry.get("name", UIStringsScript.loc("Noble Relic #%d") % (seed_idx + 1))) ## PORT COPY (no authored row)
		l.display_name = l.item_name
		l.value = int(entry.get("value", 75))
		l.loot_tag = str(entry.get("loot_tag", ""))
	if resolved:
		l.loot_tag = LootScript.tag_for_tier_row(p_tier, loot_row)
	l.mesh_rotation_deg = slot_world_rotation(marker_basis, s_rot.x, s_rot.y, s_rot.z)
	# Sprint Wave-3 W2 (audit 07): hold-take is NOT a class-substring rule
	# (every *DisplayCase* item got max(authored,0.5) floors). The authored
	# take durations (0.3 minor / 1.0 major) stand; display-case loot keeps
	# the deliberate hold only on authored major cases (KF109 chest pick is
	# a lockpick, not a case take).
	l.requires_hold_take = false
	host.add_child(l)
	l.global_position = marker_pos + marker_basis * ue_offset_to_godot(s_off)
	_ground_container_loot(l)


## 07-28: loot tier for an extra_spawners row, derived from the authored
## bucket strings (`DA_SpawnBucket_MinorLoot` / `..._MajorLoot`). Unknown
## bucket strings fail loud and fall back to "minor" (all live extras are
## Minor today — this fallback is labelled, never silent).
## Port-only: bucket-string -> tier mapper (unknown fails loud to minor per doc above); no shipped
## bucket-kind UFunction verified
func _extra_tier_for_row(row: Dictionary, ei: int) -> String:
	var probe: String = (str(row.get("bucket", "")) + " " + str(row.get("bucket_path", ""))).to_lower()
	if probe.find("major") >= 0:
		return "major"
	if probe.find("minor") >= 0:
		return "minor"
	push_error(
		"[loot_container] extra_spawners[%d] of '%s' has unrecognised bucket '%s'/'%s'; falling back to \"minor\""
		% [ei, container_class, str(row.get("bucket", "")), str(row.get("bucket_path", ""))]
	)
	return "minor"


## Extra-spawner items (authored extra_spawners rows): one item per slot
## entry of the row, each at the entry's own authored offset/rotation with a
## deterministic per-slot seed (07-27). A row with no slot_entries keeps the
## historic single spawn at the primary slot offset (back-compat).
## Port-only: extra-spawner slot placer (per-slot seed per doc above); shipped spawner is
## TATContainerSpawnerComponent (TAT.hpp:9186), placer is port glue
func _spawn_extra_item(host: Node, ei: int) -> void:
	if ei < 0 or ei >= extra_spawners.size() or not (extra_spawners[ei] is Dictionary):
		return
	var row: Dictionary = extra_spawners[ei] as Dictionary
	var tier: String = _extra_tier_for_row(row, ei)
	var buckets: Dictionary = loot_tables().get("buckets", {})
	var bucket: Array = (buckets.get(tier, {}) as Dictionary).get("classes", [])
	if bucket.is_empty():
		push_error(
			"[loot_container] extra_spawners[%d] of '%s' derives tier \"%s\" but loot_tables has no \"%s\" bucket; using tier_entry fallback"
			% [ei, container_class, tier, tier]
		)
	var row_slots: Array = row.get("slot_entries", []) as Array
	if row_slots.is_empty():
		_spawn_loot_item(host, tier, spawn_index + 100 + ei, slot_offset_cm, slot_rotation_deg)
		return
	for si: int in range(row_slots.size()):
		var s_off: Vector3 = slot_offset_cm
		var s_rot: Vector3 = slot_rotation_deg
		if row_slots[si] is Dictionary:
			var off: Array = (row_slots[si] as Dictionary).get("offset_cm", [0, 0, 0])
			var rot: Array = (row_slots[si] as Dictionary).get("rotation_deg", [0, 0, 0])
			if off.size() >= 3:
				s_off = Vector3(float(off[0]), float(off[1]), float(off[2]))
			if rot.size() >= 3:
				s_rot = Vector3(float(rot[0]), float(rot[1]), float(rot[2]))
		_spawn_loot_item(host, tier, spawn_index + 100 + ei * 16 + si, s_off, s_rot)


## Ground spawned container loot onto the first surface below (mission
## _ground_spawn_node parity): raycast down 3 m and snap; no hit keeps the
## authored offset (counted, never an invented float).
## Port-only: raycast-down grounding (mission _ground_spawn_node parity per doc above); no shipped
## grounding UFunction verified
func _ground_container_loot(item: Node3D) -> void:
	if not is_inside_tree():
		return
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	if space == null:
		return
	var from: Vector3 = item.global_position + Vector3.UP * 0.3
	var to: Vector3 = item.global_position - Vector3.UP * 3.0
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		item.global_position.y = float((hit.get("position", to) as Vector3).y) + 0.05
