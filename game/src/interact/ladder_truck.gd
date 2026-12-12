extends Area3D
## KF15/KF16 ladder-truck interaction: `[F] PULL SWITCH` toggles the authored
## extension ladder between stowed and raised over the authored 5 s timeline.
##
## Authored source (extracted/json/Art/Environment/Vehicles/Land/Interactable/
## BP_LadderTruckA.json, CDO + curves + timelines):
##   TurnOnPrompt / TurnOffPrompt  "Pull Switch" (both states prompt alike,
##                                 ST_Interactables.PromptPullSwitch)
##   SuperStruct                   Class'TATInteractableToggle' (a toggle: the
##                                 prompt stays available after each pull)
##   LadderExtension (CDO)         500.0 cm; per-instance 580.0 cm
##                                 (BP_LadderTruckA_C_1, Guildhall truck yard) and
##                                 400.0 cm (BP_LadderTruckA_C_3, KF15 alley)
##   LadderExtensionTimeline       5.0 s; Extension track CurveFloat_0 keys
##                                 0@0.0 -> 1@5.0 (RCIM_Cubic, zero tangents, so
##                                 the exact curve is smoothstep); WheelRot track
##                                 CurveFloat_1 linear keys 0@0.0, 360@1.666,
##                                 0@1.667, 360@3.32, 0@3.33, 363.93292@5.0
##                                 (degrees; crank-wheel spin, visual only)
##   Audio                         Play_TruckLadder_ExtendLoop (crank loop seq),
##                                 Play_TruckLadder_StopStart_OneOff (end clunk),
##                                 Stop_TruckLadder_ExtendLoop (stop marker, no
##                                 media — fired at timeline end, 07-79)
##
## Starts STOWED (alpha 0, is_on false): the port frame PCKF27 shows the static
## ladder with no prompt anywhere, and the steam ground truth KF15 shows the
## ladder RAISED only after the run reached the courtyard (KF16 shows the
## verbatim `F PULL SWITCH` prompt on the raised ladder — the toggle stays
## available in both states, matching TurnOn==TurnOff). Never climbed in
## either capture (KF16: "never climbed"), so this ports prompt + state +
## extension motion only; no climb volume is invented here.
##
## Visual motion: the loader batches SM_Automobile_Truck_Ladder as static
## MultiMesh, so the mission adopts the two authored instances per truck
## (Bottom stays; Top rides the timeline). The Top rides the authored
## Bottom->Top placement axis by extension_m * alpha. The crank-wheel spin
## track is sampled for QA meta only; the batched wheel instances are not
## re-based here (their authored spin axis is not recoverable from the static
## dump — see LANE5 report).

## 07-79: zero production listeners in src+tests (grep-verified); kept as a
## probe/QA seam alongside the meta mirrors (extended/toggle_count).
signal ladder_toggled(extended: bool)

const PROMPT_VERB: String = "PULL SWITCH"
const TIMELINE_DURATION_S: float = 5.0
## Authored Extension track (CurveFloat_0): 0 @ 0.0 s -> 1 @ 5.0 s, cubic with
## zero tangents = exact smoothstep, sampled here without approximation.
const EXTENSION_FROM: float = 0.0
const EXTENSION_TO: float = 1.0
## Authored WheelRot track (CurveFloat_1), linear keys (seconds, degrees).
const WHEEL_KEYS: Array[Vector2] = [
	Vector2(0.0, 0.0),
	Vector2(1.666, 360.0),
	Vector2(1.667, 0.0),
	Vector2(3.32, 360.0),
	Vector2(3.33, 0.0),
	Vector2(5.0, 363.93292),
]
## Authored Wwise events (audio_events.json: both Play events resolve clips;
## the Stop marker carries no media).
const EXTEND_LOOP_EVENT: String = "Play_TruckLadder_ExtendLoop"
const STOP_START_EVENT: String = "Play_TruckLadder_StopStart_OneOff"
const STOP_LOOP_EVENT: String = "Stop_TruckLadder_ExtendLoop"
## CDO default when an instance carries no override (500.0 cm).
const EXTENSION_DEFAULT_M: float = 5.0

var actor_name: String = ""
var extension_m: float = EXTENSION_DEFAULT_M
var extended: bool = false
var timeline_alpha: float = 0.0
## #278: authored extension duration. `BP_LadderTruckA_C`'s
## LadderExtensionTimeline is 5.0 s (Extension 0 -> 1, WheelRot 0 -> 360 over
## 1.666 s), which is what TIMELINE_DURATION_S already documents; the variable
## lets the payload win if a future extract changes it.
var timeline_duration_s: float = TIMELINE_DURATION_S
var toggle_count: int = 0
var _elapsed: float = 0.0
var _dir: int = 0
## Adopted Top visuals: {"kind": "mmi", "node": MultiMeshInstance3D,
## "index": int, "base": Transform3D, "axis": Vector3, "distance": float} or
## {"kind": "node", "node": MeshInstance3D, "base": Vector3, "axis": Vector3,
## "distance": float}. Axis is world-space, Bottom->Top.
var _tops: Array[Dictionary] = []


## Must be called before add_child. extension_m is the authored per-instance
## LadderExtension in metres (580 cm yard truck, 400 cm alley truck).
## Steam: BP_LadderTruckA_C / TATInteractableToggle
## (extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json)
func setup(p_actor_name: String, p_extension_m: float) -> void:
	actor_name = p_actor_name
	extension_m = p_extension_m
	set_meta("ladder_actor", actor_name)
	set_meta("extension_m", extension_m)
	set_meta("extended", extended)
	set_meta("toggle_count", toggle_count)
	set_meta("timeline_alpha", timeline_alpha)


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	# #278: prefer the authored TimelineComponent length over the constant.
	var gd: Node = get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_timeline_duration"):
		# The authored record serialises length 0 and carries the 5.0 s span in
		# its Extension key times, so the resolver uses max key time.
		var authored: float = float(gd.call("get_timeline_duration", "BP_LadderTruckA_C"))
		if authored > 0.0:
			timeline_duration_s = authored
	add_to_group("interactables")
	add_to_group("ladder_truck")
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1
	shape.shape = sphere
	shape.position = Vector3(0.0, 0.9, 0.0)
	add_child(shape)
	set_process(false)


## Port-only: interact-protocol seam (get_interact_prompt) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", PROMPT_VERB)


## Ladder-side target at bed height so a player on the cobbles reaches it
## inside the authored 1.75 m range (node origin itself gates the reach).
## Port-only: interact-protocol seam (get_interact_point) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 1.4


## Record one moving Top visual. No-op when the node is gone.
## Port-only: adopt_top_mmi() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func adopt_top_mmi(
	mmi: MultiMeshInstance3D, index: int, base_local: Transform3D,
	world_axis: Vector3, distance_m: float
) -> void:
	if mmi == null or not is_instance_valid(mmi):
		return
	if mmi.multimesh == null or index < 0 or index >= mmi.multimesh.instance_count:
		return
	_tops.append({
		"kind": "mmi",
		"node": mmi,
		"index": index,
		"base": base_local,
		"axis": world_axis.normalized(),
		"distance": distance_m,
	})
	set_meta("adopted_tops", _tops.size())


## Port-only: adopt_top_node() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func adopt_top_node(
	mi: MeshInstance3D, base_pos: Vector3, world_axis: Vector3, distance_m: float
) -> void:
	if mi == null or not is_instance_valid(mi):
		return
	_tops.append({
		"kind": "node",
		"node": mi,
		"base": base_pos,
		"axis": world_axis.normalized(),
		"distance": distance_m,
	})
	set_meta("adopted_tops", _tops.size())


## Steam: BP_LadderTruckA_C / TATInteractableToggle
## (extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json)
func is_extended() -> bool:
	return extended


## Steam: BP_LadderTruckA_C / TATInteractableToggle
## (extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json)
func get_timeline_alpha() -> float:
	return timeline_alpha


## Port-only: get_toggle_count() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func get_toggle_count() -> int:
	return toggle_count


## Steam: BP_LadderTruckA_C / TATInteractableToggle
## (extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json)
func wheel_degrees_at(elapsed: float) -> float:
	var t: float = clampf(elapsed, 0.0, timeline_duration_s)
	if t <= WHEEL_KEYS[0].x:
		return WHEEL_KEYS[0].y
	for i: int in range(1, WHEEL_KEYS.size()):
		var a: Vector2 = WHEEL_KEYS[i - 1]
		var b: Vector2 = WHEEL_KEYS[i]
		if t <= b.x:
			var span: float = b.x - a.x
			if span <= 0.0:
				return b.y
			var f: float = (t - a.x) / span
			return lerpf(a.y, b.y, f)
	return WHEEL_KEYS[WHEEL_KEYS.size() - 1].y


## Steam: BP_LadderTruckA_C / TATInteractableToggle
## (extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json)
func interact(_actor: Node) -> void:
	extended = not extended
	_dir = 1 if extended else -1
	toggle_count += 1
	set_meta("extended", extended)
	set_meta("toggle_count", toggle_count)
	# Authored one-offs: start clunk + crank loop; the loop is stopped at
	# timeline end in _process (STOP_LOOP_EVENT, 07-79).
	var loop_played: bool = false
	var clunk_played: bool = false
	if AudioManager != null and AudioManager.has_method("fire_event"):
		clunk_played = bool(AudioManager.fire_event(STOP_START_EVENT, global_position))
		loop_played = bool(AudioManager.fire_event(EXTEND_LOOP_EVENT, global_position))
	set_meta("stop_start_played", clunk_played)
	set_meta("extend_loop_played", loop_played)
	set_process(true)
	ladder_toggled.emit(extended)


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(delta: float) -> void:
	if _dir == 0:
		return
	_elapsed += delta * float(_dir)
	var done: bool = false
	if _elapsed >= timeline_duration_s:
		_elapsed = timeline_duration_s
		done = true
	elif _elapsed <= 0.0:
		_elapsed = 0.0
		done = true
	timeline_alpha = lerpf(
		EXTENSION_FROM, EXTENSION_TO,
		smoothstep(0.0, 1.0, _elapsed / timeline_duration_s)
	)
	set_meta("timeline_alpha", timeline_alpha)
	set_meta("wheel_degrees", wheel_degrees_at(_elapsed))
	_apply_alpha()
	if done:
		_dir = 0
		set_process(false)
		# 07-79 + UE-AUDIO: dispatch the authored Stop_TruckLadder_ExtendLoop
		# through the generic stop seam at timeline end (marker carries no
		# media; stop_event counts the miss when nothing is playing and
		# halts the tracked extend-loop player when it is).
		var stop_played: bool = false
		if AudioManager != null and AudioManager.has_method("stop_event"):
			stop_played = bool(AudioManager.stop_event(STOP_LOOP_EVENT, global_position))
		elif AudioManager != null and AudioManager.has_method("fire_event"):
			stop_played = bool(AudioManager.fire_event(STOP_LOOP_EVENT, global_position))
		set_meta("stop_loop_played", stop_played)


## Port-only: _apply_alpha() Godot state-application glue; no shipped UFunction counterpart verified
func _apply_alpha() -> void:
	var keep: Array[Dictionary] = []
	for rec: Dictionary in _tops:
		# Guard before any cast: a freed instance errors on `as`, while
		# is_instance_valid on the raw Variant is safe for null and freed.
		var obj: Variant = rec.get("node", null)
		if not is_instance_valid(obj):
			continue
		var node: Node = obj as Node
		var axis: Vector3 = rec.get("axis", Vector3.UP) as Vector3
		var dist: float = float(rec.get("distance", extension_m))
		var delta_world: Vector3 = axis * (timeline_alpha * dist)
		if str(rec.get("kind", "")) == "mmi" and node is MultiMeshInstance3D:
			var mmi: MultiMeshInstance3D = node as MultiMeshInstance3D
			if mmi.multimesh == null:
				continue
			var idx: int = int(rec.get("index", -1))
			if idx < 0 or idx >= mmi.multimesh.instance_count:
				continue
			var base: Transform3D = rec.get("base", Transform3D.IDENTITY) as Transform3D
			var to_local: Transform3D = mmi.global_transform.affine_inverse()
			var t: Transform3D = base
			t.origin = base.origin + (to_local.basis * delta_world)
			mmi.multimesh.set_instance_transform(idx, t)
		elif str(rec.get("kind", "")) == "node" and node is Node3D:
			var n3d: Node3D = node as Node3D
			var base_pos: Vector3 = rec.get("base", n3d.position) as Vector3
			var parent: Node = n3d.get_parent()
			var local_delta: Vector3 = delta_world
			if parent is Node3D:
				local_delta = (parent as Node3D).global_transform.affine_inverse().basis * delta_world
			n3d.position = base_pos + local_delta
		keep.append(rec)
	_tops = keep
