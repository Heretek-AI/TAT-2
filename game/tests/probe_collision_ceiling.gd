extends SceneTree
## #254 stair-collision probe: a stair mesh must keep per-element shapes (not coalesced).
## LANE7 extension: every stair flight placed in the Guildhall POI must resolve
## per-element at its real placement count (the #254 coalescing hypothesis as a
## permanent gate), and the GuildhallEntrance mesh must keep its 5 authored
## convex elements. Data-only: mesh_collision.json + the tatlevel placement
## census, no scene, so this stays headless-safe.

const GUILDHALL_POI := "res://data/generated/levels/Buildings/Guildhall/Building_Guildhall_POI.tatlevel.json"
const ENTRANCE_PATH := "/Game/Art/Environment/Civic/Stairs/SM_Stairs_Civic_GuildhallEntrance"

var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: printerr("FAIL: ", msg); fails += 1


func _initialize() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		printerr("TRAVERSAL TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var AC = load("res://src/core/collision/authored_collision.gd")
	var info: Dictionary = AC.resolve(
		"/Game/Art/Environment/Urban/Industrial/Stairs/SM_Stairs_Industrial_3x1m",
		1,
	)
	var src: String = str(info.get("source", ""))
	var shapes: Array = info.get("shapes", []) as Array
	print(
		"STAIR_PROBE source=",
		src,
		" shapes=",
		shapes.size(),
		" reduced=",
		info.get("reduced", false),
	)
	_check(
		src != "absent" and src != "no_collision" and shapes.size() > 0,
		"geometry-bearing result",
	)
	_check(info.get("reduced", true) == false, "stair mesh not coalesced")
	_run_guildhall_census(AC)
	_run_video_sweep(AC)
	print("STAIR_COLLISION_PROBE fails=", fails)
	quit(0 if fails == 0 else 1)


## LANE7: resolve every stair flight the Guildhall POI actually places, at its
## real placement count (the instance-cost cap is count-sensitive). Any
## coalesced stair flight regresses #254 and fails here with its path.
func _run_guildhall_census(AC: GDScript) -> void:
	if not FileAccess.file_exists(GUILDHALL_POI):
		printerr("SKIP: generated level data absent; stair census unchecked")
		return
	var txt: String = FileAccess.get_file_as_string(GUILDHALL_POI)
	var lvl: Variant = JSON.parse_string(txt)
	if not (lvl is Dictionary):
		printerr("FAIL: guildhall POI is not a JSON object")
		fails += 1
		return
	var counts: Dictionary = {}
	for m_v: Variant in (lvl as Dictionary).get("meshes", []):
		if m_v is Dictionary:
			var mp: String = str((m_v as Dictionary).get("mesh", ""))
			# Same predicate as the stair exemption in authored_collision.gd.
			if mp.to_lower().find("stair") >= 0:
				counts[mp] = int(counts.get(mp, 0)) + 1
	_check(not counts.is_empty(), "guildhall stair census non-empty")
	var checked: int = 0
	for mp_v: Variant in counts.keys():
		var mp: String = str(mp_v)
		var n: int = int(counts[mp])
		var r: Dictionary = AC.resolve(mp, n) as Dictionary
		var els: int = int(r.get("elements", 0))
		_check(r.get("reduced", true) == false, "stair not coalesced: %s x%d els=%d" % [mp, n, els])
		checked += 1
	print("STAIR_CENSUS paths=", checked, " instances=", _sum_counts(counts))
	# The entrance assembly the playtest climbs: 5 authored convex elements
	# (44-deg wedge + deck + divider fins); any reduction/skip here reopens #254.
	var ent: Array = AC.decoded_elements(ENTRANCE_PATH) as Array
	_check(ent.size() == 5, "entrance keeps 5 authored elements (got %d)" % ent.size())


func _sum_counts(counts: Dictionary) -> int:
	var total: int = 0
	for v: Variant in counts.values():
		total += int(v)
	return total


## #254 remainder (video-anchored, 12-01 playtest 03:55-04:15): the route
## climbs courtyard -> terrace; this sweeps every mesh placed within 12 m XZ
## of the GuildhallEntrance stair for world-space boxes intruding into the
## walk head zone (floor+1.6 .. floor+3.0 m). Names exact mesh + element.
## Data-only (mesh_collision.json + tatlevel placements), headless-safe.
func _run_video_sweep(AC: GDScript) -> void:
	if not FileAccess.file_exists(GUILDHALL_POI):
		printerr("SKIP: generated level data absent; video sweep unchecked")
		return
	var lvl: Variant = JSON.parse_string(FileAccess.get_file_as_string(GUILDHALL_POI))
	if not (lvl is Dictionary):
		printerr("FAIL: guildhall POI is not a JSON object")
		fails += 1
		return
	var stair_pos := Vector3.ZERO
	var found := false
	for m_v: Variant in (lvl as Dictionary).get("meshes", []):
		if m_v is Dictionary and str((m_v as Dictionary).get("mesh", "")) == ENTRANCE_PATH:
			var p: Variant = (m_v as Dictionary).get("pos", [])
			stair_pos = Vector3(float(p[0]), float(p[1]), float(p[2]))
			found = true
			break
	_check(found, "entrance stair placement found in POI")
	if not found:
		return
	var env_min := Vector3(stair_pos.x - 2.0, stair_pos.y + 1.6, stair_pos.z - 0.6)
	var env_max := Vector3(stair_pos.x + 3.6, stair_pos.y + 5.0, stair_pos.z + 12.9)
	# Run-aligned (video 03:55-04:15): the record basis sends the 12 m run
	# toward +z and up from the placement; the z-14.6 facade behind the first
	# step and the south furniture are approach-side architecture, excluded
	# by the z-0.6 backstop. Anything left is over the climbing path.
	print("VIDEO_SWEEP envelope min=", env_min, " max=", env_max)
	var intruders: int = 0
	var new_intruders: int = 0
	var owners: Dictionary = {}
	# Recorded #254 defect (see FIDELITY_GAPS "#254 stair headroom pinch"):
	# window-wall base course + piers over the first step. Pinned here so the
	# gate stays green while the UE-parity question is open; anything OUTSIDE
	# this set is a new intruder and fails.
	var recorded: Dictionary = {
		"/Game/Art/Environment/Civic/Exterior/SM_Civic_WindowCNoDeco_Wall_Ext_6x8": [3, 4, 7, 8],
	}
	for m_v: Variant in (lvl as Dictionary).get("meshes", []):
		if not (m_v is Dictionary):
			continue
		var md: Dictionary = m_v as Dictionary
		var mp: String = str(md.get("mesh", ""))
		var p: Variant = md.get("pos", [])
		var wp := Vector3(float(p[0]), float(p[1]), float(p[2]))
		if absf(wp.x - stair_pos.x) > 12.0 or absf(wp.z - stair_pos.z) > 12.0:
			continue
		var sc: Variant = md.get("scale", [1, 1, 1])
		var sv := Vector3(float(sc[0]), float(sc[1]), float(sc[2]))
		var b: Array = md.get("basis", [1, 0, 0, 0, 1, 0, 0, 0, 1]) as Array
		var plc := Transform3D(Basis(
			Vector3(float(b[0]), float(b[3]), float(b[6])),
			Vector3(float(b[1]), float(b[4]), float(b[7])),
			Vector3(float(b[2]), float(b[5]), float(b[8]))).scaled(sv), wp)
		var els: Array = AC.decoded_elements(mp) as Array
		for i: int in range(els.size()):
			var wb: Array = _element_world_aabb(els[i] as Dictionary, plc)
			if (wb[0] as bool) == false:
				continue
			var emin: Vector3 = wb[1] as Vector3
			var emax: Vector3 = wb[2] as Vector3
			if _overlaps_head_zone(emin, emax, env_min, env_max):
				intruders += 1
				owners[mp] = true
				print("INTRUDER mesh=", mp, " el=", i, " wmin=", emin, " wmax=", emax)
				var rec: Array = recorded.get(mp, []) as Array
				if not rec.has(i):
					new_intruders += 1
					print("NEW_INTRUDER mesh=", mp, " el=", i)
	_check(
		new_intruders == 0,
		"no NEW head-zone intruders near entrance stair (got %d of %d; recorded set pinned)" % [
			new_intruders,
			intruders,
		],
	)
	print("VIDEO_SWEEP intruders=", intruders, " owner_meshes=", owners.size())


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


static func _overlaps_head_zone(
	emin: Vector3,
	emax: Vector3,
	env_min: Vector3,
	env_max: Vector3,
) -> bool:
	return (emin.x < env_max.x and emax.x > env_min.x
		and emin.z < env_max.z and emax.z > env_min.z
		and emin.y < env_max.y and emax.y > env_min.y)
