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
		printerr("TRAVERSAL TIMEOUT"); quit(2)
	)
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var AC = load("res://src/core/collision/authored_collision.gd")
	var info: Dictionary = AC.resolve("/Game/Art/Environment/Urban/Industrial/Stairs/SM_Stairs_Industrial_3x1m", 1)
	var src: String = str(info.get("source", ""))
	var shapes: Array = info.get("shapes", []) as Array
	print("STAIR_PROBE source=", src, " shapes=", shapes.size(), " reduced=", info.get("reduced", false))
	_check(src != "absent" and src != "no_collision" and shapes.size() > 0, "geometry-bearing result")
	_check(info.get("reduced", true) == false, "stair mesh not coalesced")
	_run_guildhall_census(AC)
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
