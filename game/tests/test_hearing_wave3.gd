extends SceneTree
## Wave 3 H-H11 hearing-occlusion regression (audit-20261204 H-H11).
##
## Three independent defects in `src/ai/hearing_occlusion.gd`:
##   a. `path()` returned `clear=true` on the first open-portal hit and never
##      looked for a wall behind the portal. A wall behind the doorway must
##      block, while an unobstructed remainder stays clear.
##   b. `_point_in_row()` rejected every portal whose origin was farther than
##      `PORTAL_BROAD_PHASE_M = 3.0` m from the hit even when the hit was inside
##      the authored box. Authored boxes reach a ~8.47 m half-diagonal / 16.94 m
##      full diagonal, so the reject must be extent-aware.
##   c. `closed_door_at()` only accepted a door within 1.6 m of its pivot, so a
##      wide authored doorway (leaf > 1.6 m from the hinge) was treated as open
##      while shut. The gate must also use the door's authored extent.
##
## The test builds a real `PhysicsDirectSpaceState3D`, real `StaticBody3D` walls
## and real authored portal rows (`HearingData.acoustic_portals()`), and uses a
## minimal `Node3D` in the `swinging_doors` group with an `is_open` flag plus a
## `BoxMesh` leaf for the door-extent case (see `_make_door`).
##
## Run (serial Godot):
##   XDG_DATA_HOME=/tmp/opencode/w3-ai-data tools/godot --headless --path game \
##     --script res://tests/test_hearing_wave3.gd
##
## Expected marker: `HEARING_WAVE3 PASS checks=N fails=0`.

const HearingOcclusion := preload("res://src/ai/hearing_occlusion.gd")
const HearingData := preload("res://src/ai/hearing_data.gd")
## The rejected pre-fix broad phase; tests compare the authored box against it.
const LEGACY_BROAD_PHASE_M := 3.0

var fails: int = 0
var checks: int = 0
var _saved_portals: Array = []
var _saved_portals_loaded: bool = false


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	await process_frame
	_saved_portals = HearingOcclusion._portals
	_saved_portals_loaded = HearingOcclusion._portals_loaded
	await _test_live_portal_extents()
	await _test_portal_continuation()
	await _test_broad_phase()
	await _test_closed_door_extent()
	await _test_profile_transparency()
	_test_fail_open()
	HearingOcclusion._portals = _saved_portals
	HearingOcclusion._portals_loaded = _saved_portals_loaded
	print("HEARING_WAVE3 %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)


func _parse_row_geometry(row: Dictionary) -> Dictionary:
	var pos_v: Variant = row.get("pos", [])
	var scale_v: Variant = row.get("scale", [1.0, 1.0, 1.0])
	var origin := Vector3.ZERO
	if pos_v is Array and (pos_v as Array).size() >= 3:
		origin = Vector3(float(pos_v[0]), float(pos_v[1]), float(pos_v[2]))
	var sx: float = 1.0
	var sy: float = 1.0
	var sz: float = 1.0
	if scale_v is Array and (scale_v as Array).size() >= 3:
		sx = absf(float(scale_v[0]))
		sy = absf(float(scale_v[1]))
		sz = absf(float(scale_v[2]))
	var b := Basis.IDENTITY
	var basis_v: Variant = row.get("basis", [])
	if basis_v is Array and (basis_v as Array).size() >= 9:
		var a: Array = basis_v as Array
		b = Basis(
			Vector3(float(a[0]), float(a[1]), float(a[2])),
			Vector3(float(a[3]), float(a[4]), float(a[5])),
			Vector3(float(a[6]), float(a[7]), float(a[8])),
		).transposed()
	return { "origin": origin, "basis": b, "half": Vector3(0.5 * sx, 0.5 * sy, 0.5 * sz) }


## Measure the live 285-row authored data. Two metrics: the half-diagonal (the
## farthest a point in the box can be from the origin, the only metric that can
## make the old 3.0 m origin reject drop an interior point) and the full box
## diagonal (the audit's 209/285 figure is this one). Printed verbatim so the
## report can quote it.
func _test_live_portal_extents() -> void:
	var rows: Array = HearingData.acoustic_portals()
	var over_half: int = 0
	var over_full: int = 0
	var max_half: float = 0.0
	var max_full: float = 0.0
	for row_v: Variant in rows:
		if not (row_v is Dictionary):
			continue
		var g: Dictionary = _parse_row_geometry(row_v as Dictionary)
		var half: Vector3 = g["half"] as Vector3
		var half_diag: float = half.length()
		var full_diag: float = (half * 2.0).length()
		max_half = maxf(max_half, half_diag)
		max_full = maxf(max_full, full_diag)
		if half_diag > LEGACY_BROAD_PHASE_M:
			over_half += 1
		if full_diag > LEGACY_BROAD_PHASE_M:
			over_full += 1
	print("PORTAL_STATS rows=%d halfdiag_gt_3m=%d fulldiag_gt_3m=%d max_halfdiag_m=%.4f max_fulldiag_m=%.4f" \
		% [rows.size(), over_half, over_full, max_half, max_full])
	_check(rows.size() == 285, "285 authored portals measured (got %d)" % rows.size(),
		"acoustic_portals() row count = %d, expected 285" % rows.size())
	_check(over_half > 0 and over_full > 0,
		"authored boxes exceed 3 m (half-diag >3 m: %d; full diag >3 m: %d)" % [
			over_half,
			over_full,
		],
		"no authored box exceeds the old 3.0 m metric (half=%d full=%d)" % [over_half, over_full])


func _make_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)
	return body


func _make_synthetic_portal(origin: Vector3, scale: Vector3) -> Dictionary:
	return {
		"pos": [origin.x, origin.y, origin.z],
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"scale": [scale.x, scale.y, scale.z],
	}


func _inject_portals(rows: Array) -> void:
	HearingOcclusion._portals = rows
	HearingOcclusion._portals_loaded = true


func _test_portal_continuation() -> void:
	var door_at := Vector3(2000.0, 0.0, 2000.0)
	var row: Dictionary = _make_synthetic_portal(door_at, Vector3(1.0, 1.0, 1.0))
	_inject_portals([row])
	var from: Vector3 = door_at + Vector3(0.0, 0.0, 5.0)
	var to: Vector3 = door_at + Vector3(0.0, 0.0, -5.0)
	# Wall A is the doorway crossing (thin, inside the portal box); wall B is a
	# real wall behind the doorway, 2 m past it and outside the 1 m portal box.
	var wall_a: StaticBody3D = _make_wall(door_at, Vector3(4.0, 4.0, 0.04))
	var wall_b: StaticBody3D = _make_wall(door_at + Vector3(0.0, 0.0, -2.0), Vector3(4.0, 4.0, 0.2))
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var res: Dictionary = HearingOcclusion.path(space, from, to)
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(not bool(res.get("clear", true)),
		"portal continuation: wall behind the portal blocks (clear=false)",
		"portal continuation: wall behind the portal was ignored (clear=true)")
	_check(bool(res.get("through_portal", false)),
		"portal continuation: through_portal stays true for the crossed portal",
		"portal continuation: through_portal=false for a crossed open portal")
	_check(absf(blocked_at.z - (door_at.z - 1.9)) < 0.2,
		"portal continuation: blocked_at is wall B (z=%.3f, want ~%.3f)" % [
			blocked_at.z,
			door_at.z - 1.9,
		],
		"portal continuation: blocked_at=%s, want wall B at z~%.3f" % [
			str(blocked_at),
			door_at.z - 1.9,
		])
	# Remove wall B: the same portal crossing with nothing behind must stay clear.
	wall_b.queue_free()
	await physics_frame
	var res_clear: Dictionary = HearingOcclusion.path(space, from, to)
	_check(bool(res_clear.get("clear", false)) and bool(res_clear.get("through_portal", false)),
		"portal continuation: unobstructed remainder beyond the portal stays clear",
		"portal continuation: clear path beyond the portal was blocked (%s)" % str(res_clear))
	wall_a.queue_free()
	await physics_frame


func _test_broad_phase() -> void:
	# Synthetic large box: half-extent 10 m, so a point 9 m from the origin is
	# well inside. The old 3.0 m origin reject says false; the authored extent
	# says true.
	var origin := Vector3(3000.0, 0.0, 3000.0)
	var big: Dictionary = _make_synthetic_portal(origin, Vector3(20.0, 20.0, 20.0))
	var far_point: Vector3 = origin + Vector3(9.0, 0.0, 0.0)
	var outside_point: Vector3 = origin + Vector3(11.0, 0.0, 0.0)
	_check(bool(HearingOcclusion._point_in_row(big, far_point)),
		"broad phase: far corner 9 m from origin accepted (extent-aware)",
		"broad phase: far corner 9 m from origin rejected (3.0 m origin test)")
	_check(not bool(HearingOcclusion._point_in_row(big, outside_point)),
		"broad phase: point outside the authored box still rejected",
		"broad phase: point outside the authored box was accepted")
	# Live authored row: take the largest half-diagonal portal and test a point
	# at 95% of a corner. The distance from the origin exceeds any 3.0 m sphere.
	var rows: Array = HearingData.acoustic_portals()
	var best: Dictionary = {}
	var best_half: float = -1.0
	for row_v: Variant in rows:
		if not (row_v is Dictionary):
			continue
		var g: Dictionary = _parse_row_geometry(row_v as Dictionary)
		var hd: float = (g["half"] as Vector3).length()
		if hd > best_half:
			best_half = hd
			best = { "row": row_v, "geom": g }
	if best.is_empty():
		_check(
			false,
			"broad phase: live authored row available",
			"broad phase: no live authored rows",
		)
		return
	var geom: Dictionary = best["geom"] as Dictionary
	var live_half: Vector3 = geom["half"] as Vector3
	var live_origin: Vector3 = geom["origin"] as Vector3
	var live_basis: Basis = geom["basis"] as Basis
	var corner_local: Vector3 = live_half * 0.95
	var corner_world: Vector3 = live_origin + live_basis * corner_local
	var corner_dist: float = live_origin.distance_to(corner_world)
	_check(corner_dist > LEGACY_BROAD_PHASE_M,
		"broad phase: live far corner is %.3f m from the origin (>3 m)" % corner_dist,
		"broad phase: live far corner only %.3f m from the origin" % corner_dist)
	_check(bool(HearingOcclusion._point_in_row(best["row"] as Dictionary, corner_world)),
		"broad phase: live authored far corner is inside the portal",
		"broad phase: live authored far corner was rejected (max half-diag %.3f m)" % best_half)


## Minimal authored-extent door: a Node3D pivot with the `is_open` flag
## `swinging_door.gd` exposes, plus one BoxMesh leaf offset 2 m from the hinge
## (so the leaf spans x 0..4 m and is 0.12 m thick). This is the same shape the
## real door builds from its authored leaf meshes; only the mesh source differs.
func _make_door(pivot: Vector3) -> Node3D:
	var mock_script := GDScript.new()
	mock_script.source_code = "extends Node3D\nvar is_open: bool = false\n"
	mock_script.reload()
	var door: Node3D = mock_script.new() as Node3D
	door.name = "Wave3WideDoor"
	door.position = pivot
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(4.0, 2.5, 0.12)
	mi.mesh = mesh
	mi.position = Vector3(2.0, 1.25, 0.0)
	door.add_child(mi)
	root.add_child(door)
	door.add_to_group("swinging_doors")
	return door


func _test_closed_door_extent() -> void:
	_inject_portals([])
	var pivot := Vector3(4000.0, 0.0, 4000.0)
	var door: Node3D = _make_door(pivot)
	await process_frame
	var hit: Vector3 = pivot + Vector3(3.5, 1.2, 0.0)
	var pivot_dist: float = pivot.distance_to(hit)
	_check(pivot_dist > HearingOcclusion.DOOR_GATE_RADIUS_M,
		"closed door: hit is %.2f m from the pivot (>1.6 m gate)" % pivot_dist,
		"closed door: hit only %.2f m from the pivot" % pivot_dist)
	var closed_name: String = HearingOcclusion.closed_door_at(hit)
	_check(closed_name == "Wave3WideDoor",
		"closed door: wide authored doorway blocks at its far edge (got '%s')" % closed_name,
		"closed door: wide authored doorway was treated as open (got '%s')" % closed_name)
	door.set("is_open", true)
	await process_frame
	var open_name: String = HearingOcclusion.closed_door_at(hit)
	_check(open_name == "",
		"closed door: an open door still passes",
		"closed door: an open door was still reported blocking ('%s')" % open_name)
	door.queue_free()
	await process_frame


## Authored collision-profile transparency for hearing (DefaultEngine.ini):
## SemiSolidWall/SemiSolidWallDynamic ignore BOTH Visibility and AOE
## ("sound/sight/AOE can travel through it", :728-729) and BlockAllExceptAOE
## drops the AOE response (:701), so an acoustic segment passes those with no
## portal needed. BlockAllExceptVision ignores ONLY Visibility (:725) while
## keeping its AOE response, so it still blocks hearing even though sight
## passes it via SurfaceResolver.ray_blocked. Unstamped/BlockAll still block.
func _make_profile_wall(at: Vector3, profile: String) -> StaticBody3D:
	var body: StaticBody3D = _make_wall(at, Vector3(4.0, 4.0, 0.2))
	if profile != "":
		body.set_meta("ue_profile", profile)
	await physics_frame
	return body


func _test_profile_transparency() -> void:
	_inject_portals([])
	var c := Vector3(6000.0, 0.0, 6000.0)
	var from: Vector3 = c + Vector3(0.0, 0.0, 5.0)
	var to: Vector3 = c + Vector3(0.0, 0.0, -5.0)
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	for profile: String in ["SemiSolidWall", "SemiSolidWallDynamic", "BlockAllExceptAOE"]:
		var wall: StaticBody3D = await _make_profile_wall(c, profile)
		var res: Dictionary = HearingOcclusion.path(space, from, to)
		_check(bool(res.get("clear", false)),
			"profile: %s passes hearing with no portal (AOE Ignore, ini:701/728-729)" % profile,
			"profile: %s blocked hearing (clear=%s)" % [profile, str(res.get("clear"))])
		wall.queue_free()
		await physics_frame
	for profile: String in ["BlockAllExceptVision", "BlockAllExceptVisionDynamic", "BlockAll", ""]:
		var wall2: StaticBody3D = await _make_profile_wall(c, profile)
		var res2: Dictionary = HearingOcclusion.path(space, from, to)
		var label: String = profile if profile != "" else "(unstamped)"
		_check(not bool(res2.get("clear", true)),
			"profile: %s blocks hearing (keeps AOE response / fail-closed)" % label,
			"profile: %s wrongly passed hearing" % label)
		wall2.queue_free()
		await physics_frame


func _test_fail_open() -> void:
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var p := Vector3(5000.0, 0.0, 5000.0)
	HearingOcclusion.set_enabled(false)
	var off: Dictionary = HearingOcclusion.path(space, p, p + Vector3(0.0, 0.0, 5.0))
	HearingOcclusion.set_enabled(true)
	_check(bool(off.get("clear", false)) and str(off.get("door", "")) == "disabled",
		"fail-open: disabled switch passes (door=disabled)",
		"fail-open: disabled switch did not pass (%s)" % str(off))
	var no_space: Dictionary = HearingOcclusion.path(null, p, p + Vector3(0.0, 0.0, 5.0))
	_check(bool(no_space.get("clear", false)) and str(no_space.get("door", "")) == "no_space",
		"fail-open: no physics space passes (door=no_space)",
		"fail-open: no physics space did not pass (%s)" % str(no_space))
	var degenerate: Dictionary = HearingOcclusion.path(space, p, p)
	_check(bool(degenerate.get("clear", false)) and str(degenerate.get("door", "")) == "degenerate",
		"fail-open: degenerate segment passes (door=degenerate)",
		"fail-open: degenerate segment did not pass (%s)" % str(degenerate))
