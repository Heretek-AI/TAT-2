extends Node3D
## Chambers vault circular door (BP_VaultDoor_Sliding_*, B1 #334 + #278).
##
## Variants from `devices_runtime.json` params: `single` (5 placed),
## `single_starts_open` (5), `double` (1), `double_always_open` (1). The static
## batch keeps the wall frames visible and hides the movable leaves/wheels
## (`level_loader.is_movable_runtime_mesh`), so this node builds leaves only:
## a circular leaf (`SM_VaultLargeA_Door.glb`) + spin wheel child
## (`SM_VaultLargeA_Wheel.glb`) for singles, twin sliding leaves
## (`SM_VaultDoor.glb`) for doubles. The single root-parented StaticBody3D
## `VaultBlocker` stays fixed at the aperture while the leaves slide, and
## disables only once the door is fully open.
##
## Open timeline (`KF096`): the shipped 8.0 s TimelineTemplate drives leaf
## Position and wheel Rotation simultaneously from its RichCurve tracks (see
## the curve consts below). The leaf slides `slide_distance_m` (-3.0 single,
## -2.75 double). Double variants part their two leaves either side of the
## centre. Completion emits this node's `opened` and `GameState.vault_opened`
## and plays the `opening_vault` VO cue. `single_starts_open` /
## `double_always_open` initialize open and unlocked.

signal opened(door_id: String)

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
## Authored vault mechanical SFX (#368): `Play_Prop_Int_Door_Vault_Open`
## fires when unlocking begins, `..._Close` when the leaf seats fully open
## at completion. The slide duration is authored and bound: TatDump
## BP_VaultDoor_Sliding TimelineLength = 8.0 s (EXECUTED W-2; _metric_seconds
## reads it via get_timelines, FALLBACK_SLIDE_SECONDS is the same value).
## STILL_UNVERIFIED: the Close-fire site -- the port has no authored
## closing timeline (the door is one-shot open), so the authored
## Window_Close event marks the leaf seating into its recess instead of a
## closing animation. Named closer: TatDump BP_VaultDoor_Sliding timeline
## finish leg / live-read.
const VAULT_OPEN_EVENT := "Play_Prop_Int_Door_Vault_Open"
const VAULT_CLOSE_EVENT := "Play_Prop_Int_Door_Vault_Close"
## Shipped 8.0 s TimelineTemplate curves, bound as constants because
## game/data/generated/gameplay/timelines.json drops the tangents.
## Source (keys + tangents): extracted/json/Gameplay/Interactables/Doors/
## BP_VaultDoor_Sliding.json + BP_VaultDoor_SlidingDouble.json
## Timeline_Template (CurveFloat_0 Position / CurveFloat_1 Rotation).
## Key row: [time_s, value, leave_tangent, arrive_tangent, interp_to_next]
## with interp 1 = cubic Hermite (this key's LeaveTangent + next key's
## ArriveTangent), 0 = linear; the last key's interp is unused.
## Double Rotation is included but only APPLIED where a wheel exists
## (single): the shipped Double ExecuteUbergraph ChildProperties contain
## NO MakeRotator/SetRelativeRotation (only 2x SetRelativeLocation), i.e.
## no rotation consumer. BP_VaultDoor_SlidingDouble_AlwaysOpen_C inherits
## Double and has no own Timeline_Template.
## StartsOpen tracks are LINEAR 0->1 / 0->90 over 8.0 s; those instances
## initialise OPEN in the port, so only the endpoint pose matters
## (pos frac 1.0, rot 90 deg) via _apply_open_pose.
const SINGLE_POSITION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 1],
	[0.9829325, 0.005409837, 0.0, 0.0, 0],
	[2.0187354, 0.075565875, 0.13786629, 0.09343433, 1],
	[8.0, 1.0, 0.0, 0.0, 0],
]
const SINGLE_ROTATION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 1],
	[0.9961165, 0.039981842, 0.9524344, 0.057888746, 1],
	[2.0089486, 5.913864, 12.0, 7.059848, 1],
	[8.0, 90.0, 0.0, 0.0, 0],
]
const DOUBLE_POSITION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 1],
	[0.6380887, 0.016429156, 0.035314318, 0.035314318, 1],
	[2.1303844, 0.07523307, 0.12849343, 0.12849343, 1],
	[8.0, 1.0, 0.0, 0.0, 0],
]
const DOUBLE_ROTATION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 0],
	[8.0, 90.0, 0.0, 0.0, 0],
]
const STARTS_OPEN_POSITION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 0],
	[8.0, 1.0, 0.0, 0.0, 0],
]
const STARTS_OPEN_ROTATION_KEYS := [
	[0.0, 0.0, 0.0, 0.0, 0],
	[8.0, 90.0, 0.0, 0.0, 0],
]
const FALLBACK_SLIDE_SECONDS: float = 8.0
const FALLBACK_SLIDE_SINGLE_M: float = -3.0
const FALLBACK_SLIDE_DOUBLE_M: float = -2.75
const SINGLE_LEAF_GLB := "res://assets/ue/Content/Art/Environment/VaultDoors/SM_VaultLargeA_Door.glb"
const SINGLE_WHEEL_GLB := "res://assets/ue/Content/Art/Environment/VaultDoors/SM_VaultLargeA_Wheel.glb"
const DOUBLE_LEAF_GLB := "res://assets/ue/Content/Art/Environment/Bank/SM_VaultDoor.glb"
const SINGLE_LEAF_UE_MESH := "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door"
const SINGLE_WHEEL_UE_MESH := "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wheel"
const DOUBLE_LEAF_UE_MESH := "/Game/Art/Environment/Bank/SM_VaultDoor"
## Authored aperture offsets relative to the BP_VaultDoor_Sliding* actor origin:
## Single (`BP_VaultDoor_Sliding_C`): `Offset(-300, 0, 0) + MeshRoot(0, -80, 210)` cm
## -> Godot `(-3.0, 2.1, -0.8)` m, centered inside `SM_VaultLargeA_Wall`.
## `SM_VaultLargeA_Wheel.glb` already encodes its +Z face offset (`[0.52, 0.74]` m),
## so it shares the leaf origin directly.
const SINGLE_APERTURE_OFFSET := Vector3(-3.0, 2.1, -0.8)
const SINGLE_BLOCKER_SIZE := Vector3(4.0, 4.2, 1.3)
## Double (`BP_VaultDoor_SlidingDouble_C`): `SM_VaultDoor_B` sits at `(-2.75, 0, 0)` m;
## left `-X` leaf (`DoorMesh1`) sits at `(-5.56, 0, 0)` m rotated PI around Y, and
## right `+X` leaf (`DoorMesh`) sits at `(0, 0, 0)` m unrotated.
const DOUBLE_LEFT_LEAF_OFFSET := Vector3(-5.56, 0.0, 0.0)
const DOUBLE_RIGHT_LEAF_OFFSET := Vector3(0.0, 0.0, 0.0)
const DOUBLE_APERTURE_CENTER := Vector3(-2.75, 2.1, 0.0)
const DOUBLE_BLOCKER_OFFSET := Vector3(-2.75, 3.3, 0.0)
const DOUBLE_BLOCKER_SIZE := Vector3(5.6, 6.6, 1.35)

## STILL_UNVERIFIED: the runtime door builds leaves + blocker only. Static wall
## frames (`SM_VaultLargeA_Wall`, `SM_VaultDoor_B`) stay visible/collidable in
## the batch, so a runtime frame would z-fight them. Named closer:
## frame-diff doorway (KF096).

var device_id: String = ""
var family: String = "vault_door"
var params: Dictionary = {}
var variant: String = "single"
var key_tag: String = ""
var incorrect_key_tags: Array = []
var slide_seconds: float = FALLBACK_SLIDE_SECONDS
var slide_distance_m: float = FALLBACK_SLIDE_SINGLE_M
var is_open: bool = false
var locked: bool = true
var player: Node3D = null
var action_targets: Array = []
var power_source: Node = null
var awake: bool = true
var alive: bool = true
var _built: bool = false
var _opening: bool = false
var _timeline_t: float = 0.0
var _leaf_root: Node3D = null
var _leaf_b: Node3D = null
var _wheel: Node3D = null
var _blocker: StaticBody3D = null
var _blocker_shape: CollisionShape3D = null
## Authored vault SFX requests in fire order (#368), recorded even when no
## AudioManager clip is loaded so headless probes can pin the edges.
var vault_cues: Array[String] = []
var last_vault_cue: String = ""


## #278: `configure()` runs before the device is added to the tree, so a
## Node.get_node() on an absolute path errors ("outside the active scene tree").
## Resolve the GameData autoload through the scene tree instead.
## Port-only: _autoload() port autoload lookup glue; UE has no Godot autoloads
static func _autoload(name: String) -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null(name)
	return null


## Steam: BP_VaultDoor_Sliding_C
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "vault_door"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	variant = str(params.get("variant", "single"))
	if variant == "":
		variant = "single"
	var lock_v: Variant = params.get("_lockConfig", {})
	var lock_cfg: Dictionary = lock_v as Dictionary if lock_v is Dictionary else {}
	var tag_v: Variant = (lock_cfg.get("KeyTag", {}) as Dictionary).get("TagName", "") if lock_cfg.get("KeyTag", {}) is Dictionary else ""
	key_tag = str(tag_v)
	var incorrect_v: Variant = lock_cfg.get("IncorrectKeyTags", [])
	incorrect_key_tags = (incorrect_v as Array).duplicate() if incorrect_v is Array else []
	slide_seconds = _metric_seconds(params, family_defaults, variant)
	slide_distance_m = _metric_distance(params, family_defaults, variant)
	var starts_open: bool = variant == "single_starts_open" or variant == "double_always_open"
	# STILL_UNVERIFIED: single_starts_open records carry
	# AllowedToggleTransition=EOSESyncedToggleAllowedTransition::OnlyToggleOff
	# (devices_runtime.json), but the SyncTimelines reverse leg is native OSE
	# plugin code with no bytecode read this lane, so there is no data-backed
	# close path. Keep the one-shot open behaviour. Named closer:
	# r2/Ghidra OSESyncedToggle::SyncTimelines / live-read of a StartsOpen
	# instance toggling off.
	is_open = starts_open
	locked = not starts_open
	if _built:
		_apply_open_pose()


## Steam: BP_VaultDoor_Sliding_C timeline (header/KF096); open/close seconds
func _metric_seconds(
	rec_params: Dictionary,
	family_defaults: Dictionary,
	variant_name: String,
) -> float:
	var metric_v: Variant = rec_params.get("metric", {})
	if metric_v is Dictionary and float((metric_v as Dictionary).get("slide_seconds", 0.0)) > 0.0:
		return float((metric_v as Dictionary)["slide_seconds"])
	var variants_v: Variant = ((family_defaults.get("vault_door", {}) as Dictionary).get("variants", {}) if family_defaults.get("vault_door", {}) is Dictionary else {})
	if variants_v is Dictionary:
		for cls_v: Variant in (variants_v as Dictionary).values():
			if (cls_v is Dictionary
					and str((cls_v as Dictionary).get("variant", "")) == variant_name):
				if float((cls_v as Dictionary).get("slide_seconds", 0.0)) > 0.0:
					return float((cls_v as Dictionary)["slide_seconds"])
	var metric2: Dictionary = (family_defaults.get("vault_door", {}) as Dictionary).get("metric", {}) as Dictionary
	if float(metric2.get("slide_seconds", 0.0)) > 0.0:
		return float(metric2["slide_seconds"])
	# #278: authored TimelineComponent length (BP_VaultDoor_SlidingDouble_C
	# Timeline = 8.0 s, Rotation 0 -> 90) beats the port fallback.
	var gd: Node = _autoload("GameData")
	if gd != null and gd.has_method("get_timelines"):
		for cls_name: String in ["BP_VaultDoor_SlidingDouble_C", "BP_VaultDoor_Sliding_C", "BP_VaultDoor_Sliding_StartsOpen_C"]:
			for rec_v: Variant in (gd.call("get_timelines", cls_name) as Array):
				if rec_v is Dictionary and float((rec_v as Dictionary).get("length", 0.0)) > 0.0:
					return float((rec_v as Dictionary)["length"])
	return FALLBACK_SLIDE_SECONDS


## Steam: BP_VaultDoor_Sliding_C (header); leaf slide distance from runtime params
func _metric_distance(
	rec_params: Dictionary,
	family_defaults: Dictionary,
	variant_name: String,
) -> float:
	var metric_v: Variant = rec_params.get("metric", {})
	if (metric_v is Dictionary
			and float((metric_v as Dictionary).get("slide_distance_m", 0.0)) != 0.0):
		return float((metric_v as Dictionary)["slide_distance_m"])
	var variants_v: Variant = ((family_defaults.get("vault_door", {}) as Dictionary).get("variants", {}) if family_defaults.get("vault_door", {}) is Dictionary else {})
	if variants_v is Dictionary:
		for cls_v: Variant in (variants_v as Dictionary).values():
			if (cls_v is Dictionary
					and str((cls_v as Dictionary).get("variant", "")) == variant_name):
				if float((cls_v as Dictionary).get("slide_distance_m", 0.0)) != 0.0:
					return float((cls_v as Dictionary)["slide_distance_m"])
	if variant_name == "double" or variant_name == "double_always_open":
		return FALLBACK_SLIDE_DOUBLE_M
	return FALLBACK_SLIDE_SINGLE_M


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("devices")
	add_to_group("interactables")
	_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true
	_leaf_root = Node3D.new()
	_leaf_root.name = "VaultLeaf"
	add_child(_leaf_root)
	if variant_name_is_double():
		_build_leaf(_leaf_root, DOUBLE_LEAF_GLB, DOUBLE_LEFT_LEAF_OFFSET, DOUBLE_LEAF_UE_MESH, PI)
		_leaf_b = Node3D.new()
		_leaf_b.name = "VaultLeafB"
		add_child(_leaf_b)
		_build_leaf(_leaf_b, DOUBLE_LEAF_GLB, DOUBLE_RIGHT_LEAF_OFFSET, DOUBLE_LEAF_UE_MESH, 0.0)
	else:
		_build_leaf(_leaf_root, SINGLE_LEAF_GLB, SINGLE_APERTURE_OFFSET, SINGLE_LEAF_UE_MESH)
		_wheel = _try_mesh(SINGLE_WHEEL_GLB, SINGLE_APERTURE_OFFSET, SINGLE_WHEEL_UE_MESH)
		if _wheel != null:
			_wheel.name = "VaultWheel"
			_leaf_root.add_child(_wheel)
	_blocker = StaticBody3D.new()
	_blocker.name = "VaultBlocker"
	_blocker.collision_layer = 1
	_blocker.collision_mask = 0
	add_child(_blocker)
	_blocker_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = DOUBLE_BLOCKER_SIZE if variant_name_is_double() else SINGLE_BLOCKER_SIZE
	_blocker_shape.shape = box
	_blocker_shape.position = DOUBLE_BLOCKER_OFFSET if variant_name_is_double() else SINGLE_APERTURE_OFFSET
	_blocker.add_child(_blocker_shape)
	_apply_open_pose()


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func variant_name_is_double() -> bool:
	return variant == "double" or variant == "double_always_open"


func _build_leaf(
	host: Node3D,
	glb: String,
	offset: Vector3,
	ue_path: String = "",
	yaw_rad: float = 0.0,
) -> void:
	var inst: Node3D = _try_mesh(glb, offset, ue_path)
	if inst == null:
		return
	inst.name = "VaultLeafMesh"
	inst.rotation.y = yaw_rad
	host.add_child(inst)


## Port-only: _try_mesh() port mesh-binding glue via loader seam; no shipped counterpart
func _try_mesh(glb: String, offset: Vector3, ue_path: String = "") -> Node3D:
	if not ResourceLoader.exists(glb):
		return null
	var packed: PackedScene = ResourceLoader.load(glb) as PackedScene
	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	if not (inst is Node3D):
		if is_instance_valid(inst):
			inst.free()
		return null
	var bound_mesh: Mesh = _bound_mesh_for(ue_path)
	if ue_path != "":
		_apply_bound_mesh(inst, bound_mesh, ue_path)
	(inst as Node3D).position = offset
	return inst as Node3D


## Port-only: _bound_mesh_for() port mesh-binding glue via loader seam; no shipped counterpart
func _bound_mesh_for(ue_path: String) -> Mesh:
	if ue_path == "" or not is_inside_tree():
		return null
	var loader: Node = get_tree().get_first_node_in_group("level_loader")
	if loader == null or not loader.has_method("_get_mesh_and_shape"):
		return null
	var info_v: Variant = loader.call("_get_mesh_and_shape", ue_path)
	if info_v is Dictionary:
		return (info_v as Dictionary).get("mesh") as Mesh
	return null


## Port-only: _apply_bound_mesh() Godot state-application glue; no shipped UFunction c
func _apply_bound_mesh(node: Node, bound_mesh: Mesh, ue_path: String) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if bound_mesh != null:
			mi.mesh = bound_mesh
			mi.material_override = null
			for s: int in range(mi.get_surface_override_material_count()):
				mi.set_surface_override_material(s, null)
		if ue_path != "":
			mi.set_meta("ue_mesh", ue_path)
	for child: Node in node.get_children():
		_apply_bound_mesh(child, bound_mesh, ue_path)


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
func _apply_open_pose() -> void:
	if _leaf_root == null:
		return
	# Endpoint-only pose: closed -> pos frac 0 / rot 0; open -> pos frac 1.0 /
	# rot 90 deg (single), double leaves at full distance. StartsOpen variants
	# initialise OPEN here, so their linear tracks only matter at the endpoint.
	if variant_name_is_double():
		var dist: float = absf(slide_distance_m) if is_open else 0.0
		_leaf_root.position.x = -dist
		if _leaf_b != null and is_instance_valid(_leaf_b):
			# Double doors part outward from the centre: left leaf slides -X, right leaf slides +X.
			_leaf_b.position.x = dist
	else:
		_leaf_root.position.x = slide_distance_m if is_open else 0.0
		if _wheel != null and is_instance_valid(_wheel):
			_wheel.rotation.z = deg_to_rad(90.0 if is_open else 0.0)
	_update_blocker()


## Port-only: _update_blocker() port per-frame update glue; no shipped counterpart verified
func _update_blocker() -> void:
	if _blocker == null or not is_instance_valid(_blocker):
		return
	var open_now: bool = is_open or open_fraction() >= 1.0
	_blocker.set_deferred("collision_layer", 0 if open_now else 1)
	if _blocker_shape != null and is_instance_valid(_blocker_shape):
		_blocker_shape.set_deferred("disabled", open_now)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_player(p: Node3D) -> void:
	player = p


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_action_targets(targets: Array) -> void:
	action_targets = targets


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_power_source(src: Node) -> void:
	power_source = src


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Steam: BP_VaultDoor_Sliding_C
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json)
func can_interact() -> bool:
	return alive and not is_open and not _opening


func _has_key() -> bool:
	return key_tag != "" and GameState.has_matching_key(key_tag)


## Port-only: _has_wrong_key() port accessor/predicate glue; no shipped counterpart
func _has_wrong_key() -> bool:
	return GameState.has_incorrect_vault_key(incorrect_key_tags)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_prompt() -> String:
	# #368: no prompt while the 8.0 s opening timeline runs;
	# can_interact already gates the action, the prompt must not re-offer it.
	if is_open or _opening:
		return ""
	if _has_key():
		return InputGlyphs.prompt(
			"interact",
			UIStringsScript.st_upper(
				"ST_Lockpicking",
				"LockPicking.Lock.KeyUnlock",
				"Unlock with Key",
			),
		)
	if _has_wrong_key():
		return UIStringsScript.st_text(
			"ST_Lockpicking",
			"Locked.Vault.IncorrectKey",
			"A vault key can only open the vault it was made for. This is the wrong vault for the key you have. ",
		)
	return UIStringsScript.st_template(
		"ST_Lockpicking",
		"LockPicking.Lock.KeyRequired",
		"Requires {Key} to Unlock",
		{ "Key": _key_label() },
	)


## Port-only: _key_label() port lookup/index helper; no shipped counterpart verified
func _key_label() -> String:
	if key_tag == "":
		return UIStringsScript.loc("Vault Key")
	return GameState.key_display_name_for_tag(key_tag)


## Port-only: _aperture_center() port vault-key/aperture helper over runtime params; n
func _aperture_center() -> Vector3:
	return DOUBLE_APERTURE_CENTER if variant_name_is_double() else SINGLE_APERTURE_OFFSET


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_point() -> Vector3:
	return global_transform * _aperture_center()


## RID of the root-parented `VaultBlocker` body, for interaction LOS
## exclusion (thief_character). The blocker is 1.3 m deep (single) / 1.35 m
## (double) and centred on the aperture, so its half-depth (0.65 / 0.675 m)
## exceeds the 0.6 m interaction-LOS standoff: without exclusion the ray ends
## inside the blocker and the vault's own prompt is hidden. Physical
## collision is untouched — this only feeds the LOS ray's exclude list.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_blocker_rid() -> RID:
	if _blocker == null or not is_instance_valid(_blocker):
		return RID()
	return _blocker.get_rid()


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_hold_seconds() -> float:
	return 0.0


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
func interact(actor: Node) -> void:
	if is_open or _opening:
		return
	if not _has_key():
		return
	_opening = true
	_timeline_t = 0.0
	# #368: authored mechanical SFX at unlock begin, not only at completion.
	_play_vault_cue(VAULT_OPEN_EVENT)


## Fire one authored vault mechanical event (#368). Recorded in
## `vault_cues` even when AudioManager has no clip/event loaded so the
## edge is probeable headlessly (turret cue precedent).
## Port-only: _play_vault_cue() port audio-cue glue; authored cue names cited at call sites
func _play_vault_cue(event_name: String) -> void:
	last_vault_cue = event_name
	vault_cues.append(event_name)
	if AudioManager != null and AudioManager.has_method("fire_event"):
		var pos: Vector3 = global_position if is_inside_tree() else position
		AudioManager.call("fire_event", event_name, pos, true)


## Steam: BP_VaultDoor_Sliding_C
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json)
func interact_hold(actor: Node) -> void:
	interact(actor)


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
## 0.0 closed .. 1.0 fully open: the Position-curve value at _timeline_t.
func open_fraction() -> float:
	if is_open:
		return 1.0
	if not _opening:
		return 0.0
	return _eval_track(_position_keys(), _timeline_t)


## Steam: BP_VaultDoor_Sliding_C
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json)
func is_opening() -> bool:
	return _opening


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
## Layer-driven 10 Hz tick (also callable directly in tests).
func tick(delta: float) -> void:
	if not _opening or not awake or not alive:
		return
	_timeline_t += delta
	_apply_timeline_pose(_timeline_t)
	# 1e-6 epsilon: 80 x tick(0.1) accumulates to 7.99999999999999 in float;
	# shipped TimelineLength 8.0 completion must still fire on that step.
	if _timeline_t >= slide_seconds - 0.000001:
		_opening = false
		is_open = true
		locked = false
		_update_blocker()
		# #368: Close event as the leaf seats fully open (STILL_UNVERIFIED: no
		# authored closing timeline exists in the port; see consts above).
		_play_vault_cue(VAULT_CLOSE_EVENT)
		opened.emit(device_id)
		if GameState.has_signal("vault_opened"):
			GameState.emit_signal("vault_opened", device_id)
		if AudioManager != null and AudioManager.has_method("play_vo_cue"):
			var pos: Variant = global_position if is_inside_tree() else null
			AudioManager.call("play_vo_cue", "opening_vault", pos)


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
func _position_keys() -> Array:
	if variant_name_is_double():
		return DOUBLE_POSITION_KEYS
	if variant == "single_starts_open":
		return STARTS_OPEN_POSITION_KEYS
	return SINGLE_POSITION_KEYS


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
func _rotation_keys() -> Array:
	if variant_name_is_double():
		return DOUBLE_ROTATION_KEYS
	if variant == "single_starts_open":
		return STARTS_OPEN_ROTATION_KEYS
	return SINGLE_ROTATION_KEYS


## Port-only: RichCurve evaluation has no BP counterpart (shipped engine
## evaluates the FloatTracks); mirrors game_data.gd _eval_keys semantics.
func _eval_track(keys: Array, t: float) -> float:
	if keys.is_empty():
		return 0.0
	var first: Array = keys[0]
	var last: Array = keys[keys.size() - 1]
	var tc: float = clampf(t, float(first[0]), float(last[0]))
	if tc <= float(first[0]):
		return float(first[1])
	if tc >= float(last[0]):
		return float(last[1])
	for i: int in range(keys.size() - 1):
		var ka: Array = keys[i]
		var kb: Array = keys[i + 1]
		var t0: float = float(ka[0])
		var v0: float = float(ka[1])
		var t1: float = float(kb[0])
		var v1: float = float(kb[1])
		if tc > t1:
			continue
		if is_equal_approx(t0, t1):
			return v1
		if int(ka[4]) == 1:
			return _eval_hermite(ka, kb, t0, v0, t1, v1, tc)
		return lerpf(v0, v1, (tc - t0) / (t1 - t0))
	return float(last[1])


## Port-only: Hermite segment evaluation helper of _eval_track (shipped
## engine RichCurve cubic evaluation; no BP counterpart).
func _eval_hermite(
	ka: Array,
	kb: Array,
	t0: float,
	v0: float,
	t1: float,
	v1: float,
	x: float,
) -> float:
	var dt: float = t1 - t0
	if is_equal_approx(dt, 0.0):
		return v1
	var s: float = (x - t0) / dt
	var m0: float = float(ka[2])
	var m1: float = float(kb[3])
	var s2: float = s * s
	var s3: float = s2 * s
	var h00: float = 2.0 * s3 - 3.0 * s2 + 1.0
	var h10: float = s3 - 2.0 * s2 + s
	var h01: float = -2.0 * s3 + 3.0 * s2
	var h11: float = s3 - s2
	return h00 * v0 + h10 * dt * m0 + h01 * v1 + h11 * dt * m1


## Steam: BP_VaultDoor_Sliding_C::Timeline__UpdateFunc
## (extracted/json/Gameplay/Interactables/Doors/BP_VaultDoor_Sliding.json Timeline_Template
## FloatTracks Position/Rotation)
func _apply_timeline_pose(t: float) -> void:
	# Curve evaluation timebase is the authored key times (8.0 s span);
	# completion is gated separately on _timeline_t >= slide_seconds in tick.
	var eval_t: float = clampf(t, 0.0, 8.0)
	var pos_frac: float = _eval_track(_position_keys(), eval_t)
	if _leaf_root == null or not is_instance_valid(_leaf_root):
		return
	if variant_name_is_double():
		var dist: float = absf(slide_distance_m) * pos_frac
		_leaf_root.position.x = -dist
		if _leaf_b != null and is_instance_valid(_leaf_b):
			_leaf_b.position.x = dist
	else:
		_leaf_root.position.x = slide_distance_m * pos_frac
		if _wheel != null and is_instance_valid(_wheel):
			_wheel.rotation.z = deg_to_rad(_eval_track(_rotation_keys(), eval_t))
