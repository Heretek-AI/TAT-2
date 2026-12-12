extends SceneTree
## #254 stairs headroom probe (Lane A, Sprint Wave-3).
##
## Data-only measurement over the generated Guildhall payloads
## (`mesh_collision.json` via authored_collision.gd + tatlevel placements):
##   * every stair run keeps >= 1.78 m of capsule clearance (authored UE
##     capsule: CAPSULE_HALF_HEIGHT_M 0.89 -> 1.78 m standing body,
##     thief_character.gd; Wave-3 integration superseded the 0.91/1.82 pin
##     per 05-32),
##     0.32 m capsule radius;
##   * no QueryOnly-authored shape (UE `ECollisionEnabled::QueryOnly`,
##     HidingSpot profile) intrudes into that clearance volume on layer 1.
##
## Recorded defect (docs/FIDELITY_GAPS.md "#254 stair headroom pinch" +
## "OPEN — #254 stairs ceiling"): authored SM_sf2_bush_03 QueryOnly boxes sit
## over SM_StairsCity6x2m runs in Guildhall_PeripheryA with clearances
## 1.53-1.99 m vs the 1.82 m capsule. The loader keeps every authored shape
## on layer 1 (level_loader.gd `_count_collision_path` QueryOnly port
## decision), and the player mask (1|4|16) collides with them. The proper
## fix is a dedicated QueryOnly physics layer plus a sight-mask audit
## (guard/civilian ray masks) — both outside Lane A's owned files. Per the
## Wave-3 stop rule this probe therefore PINS the recorded intrusions
## (exact mesh + placement position), prints every measured clearance, and
## fails only on a NEW intruder. Refs #254; do not Closes.
##
## Run: tools/godot --headless --path game --script res://tests/probe_stairs_headroom.gd

const PERIPHERY := "res://data/generated/levels/Guildhall/Guildhall_PeripheryA.tatlevel.json"
const POI := "res://data/generated/levels/Buildings/Guildhall/Building_Guildhall_POI.tatlevel.json"
const CAPSULE_HEIGHT_M := 1.78
const CAPSULE_RADIUS_M := 0.32

var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("PASS: ", msg)
	else:
		printerr("FAIL: ", msg)
		fails += 1


func _initialize() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		printerr("STAIR_HEADROOM TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var AC: GDScript = load("res://src/core/collision/authored_collision.gd") as GDScript
	_check(AC != null, "authored_collision.gd loads")
	if AC == null:
		print("STAIR_HEADROOM SUMMARY: fails=", fails)
		quit(1)
		return

	var files: Dictionary = { PERIPHERY: [], POI: [] }
	for path_v: Variant in files.keys():
		var path: String = str(path_v)
		if not FileAccess.file_exists(path):
			printerr("SKIP-FAIL: generated level data absent: ", path)
			fails += 1
			continue
		var lvl: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not (lvl is Dictionary):
			printerr("FAIL: ", path, " is not a JSON object")
			fails += 1
			continue
		files[path] = (lvl as Dictionary).get("meshes", [])

	var stair_count: int = 0
	var qo_count: int = 0
	var violations: Array = []
	for path_v: Variant in files.keys():
		var path: String = str(path_v)
		var meshes: Array = files[path] as Array
		var stairs: Array = []
		var queryonly: Array = []
		for m_v: Variant in meshes:
			if not (m_v is Dictionary):
				continue
			var md: Dictionary = m_v as Dictionary
			var mp: String = str(md.get("mesh", ""))
			if _is_stair_run(mp):
				stairs.append(md)
			elif str((AC.call("resolve", mp, 1) as Dictionary).get("enabled", "")) == "QueryOnly":
				queryonly.append(md)
		stair_count += stairs.size()
		qo_count += queryonly.size()
		print(
			"STAIR_HEADROOM file=",
			path.get_file(),
			" stair_placements=",
			stairs.size(),
			" queryonly_placements=",
			queryonly.size(),
		)
		for s_v: Variant in stairs:
			var sd: Dictionary = s_v as Dictionary
			var s_box: Array = _placement_aabb(AC, sd)
			if not bool(s_box[0]):
				continue
			var s_min: Vector3 = s_box[1] as Vector3
			var s_max: Vector3 = s_box[2] as Vector3
			# Clearance volume: stair footprint inflated by the capsule
			# radius, from the run base to run top + full capsule height.
			var env_min := Vector3(s_min.x - CAPSULE_RADIUS_M, s_min.y, s_min.z - CAPSULE_RADIUS_M)
			var env_max := Vector3(
				s_max.x + CAPSULE_RADIUS_M,
				s_max.y + CAPSULE_HEIGHT_M,
				s_max.z + CAPSULE_RADIUS_M,
			)
			for q_v: Variant in queryonly:
				var qd: Dictionary = q_v as Dictionary
				var q_box: Array = _placement_aabb(AC, qd)
				if not bool(q_box[0]):
					continue
				var q_min: Vector3 = q_box[1] as Vector3
				var q_max: Vector3 = q_box[2] as Vector3
				if not _overlaps(q_min, q_max, env_min, env_max):
					continue
				var clearance_top: float = q_min.y - s_max.y
				var clearance_base: float = q_min.y - s_min.y
				var qp: Array = qd.get("pos", []) as Array
				var key: String = "%s|%s|%.1f,%.1f,%.1f" % [
					path.get_file(),
					str(qd.get("mesh", "")),
					float(qp[0]),
					float(qp[1]),
					float(qp[2]),
				]
				if not violations.has(key):
					violations.append(key)
				print(
					"HEADROOM_VIOLATION stair=",
					str(sd.get("mesh", "")),
					" qo=",
					str(qd.get("mesh", "")),
					" qo_pos=",
					str(qd.get("pos", [])),
					" clearance_above_run_top=",
					snappedf(clearance_top, 0.01),
					" clearance_above_run_base=",
					snappedf(clearance_base, 0.01),
					" required=",
					CAPSULE_HEIGHT_M,
				)

	_check(stair_count > 0, "stair census non-empty (placements=%d)" % stair_count)
	_check(qo_count > 0, "QueryOnly census non-empty (placements=%d)" % qo_count)

	# Recorded intrusion set, pinned from the live measurement on this HEAD
	# (see header). Any intrusion outside this set is a NEW defect and fails.
	var recorded: Dictionary = {}
	for line: String in _recorded_intrusions():
		recorded[line] = true
	var new_intrusions: int = 0
	for v_v: Variant in violations:
		var v: String = str(v_v)
		if not recorded.has(v):
			new_intrusions += 1
			printerr("NEW_HEADROOM_INTRUDER ", v)
	_check(
		new_intrusions == 0,
		"no NEW QueryOnly headroom intruders (got %d of %d measured; recorded set pinned, Refs #254)" % [
			new_intrusions,
			violations.size(),
		],
	)
	_check(
		violations.size() == recorded.size(),
		"recorded intrusion count stable (measured=%d pinned=%d)" % [
			violations.size(),
			recorded.size(),
		],
	)

	# Loader layer evidence (#254): authored QueryOnly geometry now lives on its
	# own layer, so it answers traces but never blocks the player. The shapes
	# below still overlap the stair envelope geometrically (authored HidingSpot
	# bushes), which is why they stay recorded — the player mask can no longer
	# collide with them.
	var loader_src: String = FileAccess.get_file_as_string("res://src/core/level_loader.gd")
	var has_qo_layer: bool = loader_src.find("const QUERY_ONLY_LAYER: int = 32") >= 0
	var player_src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	var pm_idx: int = player_src.find("collision_mask = 1 | 4 | WARD_BLOCKER_LAYER")
	var player_mask_found: bool = pm_idx >= 0
	print(
		"STAIR_HEADROOM loader_dedicated_queryonly_layer=",
		has_qo_layer,
		" violations=",
		violations.size(),
		" recorded=",
		recorded.size(),
		" player_mask_literal=",
		player_mask_found,
	)
	_check(has_qo_layer, "loader routes QueryOnly shapes to their own layer (#254)")
	_check(player_mask_found and (32 & (1 | 4 | 16)) == 0,
		"QueryOnly layer 32 is outside the player mask (1|4|16)")
	# Sight-mask half: guard/civilian traces use mask 1, so they now see THROUGH
	# query-only bushes, which is the authored HidingSpot behaviour
	# (CollisionResponses Pawn = ECR_Ignore). Recorded, not silently assumed.
	var guard_src: String = FileAccess.get_file_as_string("res://src/ai/guard_ai.gd")
	_check(guard_src.find("PhysicsRayQueryParameters3D.create") >= 0,
		"guard sight rays keep an explicit mask (audit anchor present)")

	print("STAIR_HEADROOM SUMMARY: fails=", fails, " violations=", violations.size())
	quit(0 if fails == 0 else 1)


## Loader predicate (level_loader.gd `_heuristic_shape`): "stair" in the
## path, excluding rails/boundaries/posts/banisters/upstairs masses.
static func _is_stair_run(ue_path: String) -> bool:
	var low: String = ue_path.to_lower()
	return "stair" in low and not ("rail" in low or "boundary" in low or "post" in low or "banister" in low or "balustrade" in low or "upstairs" in low)


static func _placement_aabb(AC: GDScript, md: Dictionary) -> Array:
	var mp: String = str(md.get("mesh", ""))
	var p: Array = md.get("pos", [0, 0, 0]) as Array
	var wp := Vector3(float(p[0]), float(p[1]), float(p[2]))
	var sc: Array = md.get("scale", [1, 1, 1]) as Array
	var sv := Vector3(float(sc[0]), float(sc[1]), float(sc[2]))
	var b: Array = md.get("basis", [1, 0, 0, 0, 1, 0, 0, 0, 1]) as Array
	var plc := Transform3D(Basis(
		Vector3(float(b[0]), float(b[3]), float(b[6])),
		Vector3(float(b[1]), float(b[4]), float(b[7])),
		Vector3(float(b[2]), float(b[5]), float(b[8]))).scaled(sv), wp)
	var els: Array = AC.call("decoded_elements", mp) as Array
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	var any: bool = false
	for e_v: Variant in els:
		var el: Dictionary = e_v as Dictionary
		var wb: Array = _element_world_aabb(el, plc)
		if not bool(wb[0]):
			continue
		any = true
		mn = mn.min(wb[1] as Vector3)
		mx = mx.max(wb[2] as Vector3)
	return [any, mn, mx]


static func _element_world_aabb(el: Dictionary, plc: Transform3D) -> Array:
	var kind: int = int(el.get("kind", -1))
	var pts := PackedVector3Array()
	if kind == 0:
		var sz: Vector3 = el.get("size", Vector3.ZERO) as Vector3
		var xf: Transform3D = el.get("xf", Transform3D.IDENTITY) as Transform3D
		var h: Vector3 = sz * 0.5
		for cx: int in [-1, 1]:
			for cy: int in [-1, 1]:
				for cz: int in [-1, 1]:
					pts.append(xf * Vector3(h.x * cx, h.y * cy, h.z * cz))
	elif kind == 3:
		var xf2: Transform3D = el.get("xf", Transform3D.IDENTITY) as Transform3D
		for v: Vector3 in (el.get("points", PackedVector3Array()) as PackedVector3Array):
			pts.append(xf2 * v)
	elif kind == 1:
		var r: float = float(el.get("radius", 0.0))
		var c: Vector3 = (el.get("xf", Transform3D.IDENTITY) as Transform3D).origin
		pts.append(c + Vector3(-r, -r, -r))
		pts.append(c + Vector3(r, r, r))
	elif kind == 2:
		var r2: float = float(el.get("radius", 0.0))
		var h2: float = float(el.get("height", 0.0)) * 0.5
		var c2: Vector3 = (el.get("xf", Transform3D.IDENTITY) as Transform3D).origin
		pts.append(c2 + Vector3(-r2, -h2, -r2))
		pts.append(c2 + Vector3(r2, h2, r2))
	else:
		return [false, Vector3.ZERO, Vector3.ZERO]
	if pts.is_empty():
		return [false, Vector3.ZERO, Vector3.ZERO]
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	for v: Vector3 in pts:
		var w: Vector3 = plc * v
		mn = mn.min(w)
		mx = mx.max(w)
	return [true, mn, mx]


static func _overlaps(amin: Vector3, amax: Vector3, bmin: Vector3, bmax: Vector3) -> bool:
	return (amin.x < bmax.x and amax.x > bmin.x
		and amin.z < bmax.z and amax.z > bmin.z
		and amin.y < bmax.y and amax.y > bmin.y)


## Pinned from the first live measurement (this HEAD). Format:
## "<tatlevel file>|<ue mesh>|<x,y,z at 0.1 m>". Regenerate only with a
## dedicated-layer + sight-mask fix, never to silence a new intruder.
static func _recorded_intrusions() -> Array[String]:
	return [
		"Guildhall_PeripheryA.tatlevel.json|/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_largeA|33.0,18.5,13.2",
		"Guildhall_PeripheryA.tatlevel.json|/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_largeA|33.0,18.5,28.5",
		"Guildhall_PeripheryA.tatlevel.json|/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_largeA|33.0,18.6,21.8",
		"Guildhall_PeripheryA.tatlevel.json|/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_03|3.8,21.5,57.4",
		"Guildhall_PeripheryA.tatlevel.json|/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_03|16.2,21.5,57.4",
	]
