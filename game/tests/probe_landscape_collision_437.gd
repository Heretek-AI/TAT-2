extends SceneTree
## #437: landscape collision honours the authored visibility mask.
##
## The fix gates a quad's visual triangles AND its collision faces on the
## authored `LandscapeVisibilityLayerInfo` (the same channel the shader uses to
## `discard`). Before it, every quad of the 63x63 grid produced collision, so an
## authored hole stayed a solid invisible plane - the Guildhall courtyard slab.
##
## This probe builds ONE masked component through the real loader path
## (`_build_one_landscape`) and raycasts straight down from above at
##   * a vertex whose mask marks a hole  -> must NOT hit, and
##   * a vertex whose mask is solid      -> MUST hit,
## then pins the face count as `2 * solid_quads` (holes contribute zero).
##
## Run: tools/godot --headless --path game --script res://tests/probe_landscape_collision_437.gd

const LEVELS := "res://data/generated/levels/Guildhall/Guildhall_Landscape.tatlevel.json"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		printerr("LANDSCAPE_COLLISION TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var doc: Variant = null
	if FileAccess.file_exists(LEVELS):
		doc = JSON.parse_string(FileAccess.get_file_as_string(LEVELS))
	_check(doc is Dictionary, "landscape payload parses", "cannot parse " + LEVELS)
	if not (doc is Dictionary):
		print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var loader_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	_check(loader_scr != null, "level_loader loads", "level_loader failed to load")
	if loader_scr == null:
		print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var loader: Node = loader_scr.new()
	root.add_child(loader)
	await process_frame

	# Pick the first component that actually carries a visibility layer.
	var comp: Dictionary = {}
	for lc_v: Variant in ((doc as Dictionary).get("landscapes", []) as Array):
		if not (lc_v is Dictionary):
			continue
		var lc: Dictionary = lc_v as Dictionary
		var vis: Dictionary = loader.call("landscape_visibility_layer", lc) as Dictionary
		if int(vis.get("tex", -1)) >= 0:
			comp = lc
			break
	_check(
		not comp.is_empty(),
		"found a masked landscape component",
		"no component carries a visibility layer",
	)
	if comp.is_empty():
		print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return

	var quads: int = int(comp.get("quads", 63))
	var holes: PackedByteArray = loader.call(
		"_landscape_hole_grid",
		comp,
		quads,
		quads + 1,
	) as PackedByteArray
	_check(not holes.is_empty(), "hole grid built for the component (%d verts)" % holes.size(),
		"hole grid empty - the mask was not read")
	if holes.is_empty():
		print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var hole_verts: int = 0
	for b: int in holes:
		if b != 0:
			hole_verts += 1
	print("LANDSCAPE_COLLISION grid=%dx%d hole_verts=%d" % [quads + 1, quads + 1, hole_verts])
	_check(hole_verts > 0 and hole_verts < holes.size(),
		"component is mixed (some authored holes, some solid ground)",
		"degenerate mask: %d of %d hole verts" % [hole_verts, holes.size()])

	# Build the component through the real path with collision on.
	var parent := Node3D.new()
	parent.name = "LandscapeUnderTest"
	root.add_child(parent)
	var ctx: Dictionary = {
		"generate_collision": true,
		"map_hint": "guildhall",
		"collision_bodies": 0,
		"collision_shapes": 0,
		"building_shapes": 0,
		"landscapes_built": 0,
	}
	loader.call("_build_one_landscape", comp, parent, ctx)
	await process_frame
	await physics_frame

	# Count the emitted collision faces: 2 triangles per solid quad, 0 for holes.
	var body: StaticBody3D = null
	for c: Node in parent.get_children():
		if c is StaticBody3D:
			body = c as StaticBody3D
			break
	_check(body != null, "collision body emitted", "no StaticBody3D under the component")
	if body == null:
		print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var shape_node: CollisionShape3D = null
	for c2: Node in body.get_children():
		if c2 is CollisionShape3D:
			shape_node = c2 as CollisionShape3D
			break
	_check(shape_node != null, "collision shape emitted", "no CollisionShape3D")
	var faces: int = 0
	if shape_node != null and shape_node.shape is ConcavePolygonShape3D:
		faces = (shape_node.shape as ConcavePolygonShape3D).get_faces().size() / 3
	# A quad is solid only when all four corners are non-hole (matching the fix).
	var solid_quads: int = 0
	var stride: int = quads + 1
	for qy: int in range(quads):
		for qx: int in range(quads):
			if holes[qy * stride + qx] == 0 and holes[qy * stride + (qx + 1)] == 0 \
					and holes[(qy + 1) * stride + qx] == 0 and holes[(qy + 1) * stride + (qx + 1)] == 0:
				solid_quads += 1
	print("LANDSCAPE_COLLISION faces=%d solid_quads=%d expected_faces=%d" % [faces, solid_quads, solid_quads * 2])
	_check(faces == solid_quads * 2,
		"collision faces == 2 x solid quads (authored holes emit no collider)",
		"faces=%d expected=%d (holes are still solid)" % [faces, solid_quads * 2])
	_check(faces < quads * quads * 2,
		"collision is not the full grid (the pre-fix behaviour)")

	# Raycast proof: straight down over a hole vertex must miss, over a solid one must hit.
	var space: PhysicsDirectSpaceState3D = parent.get_world_3d().direct_space_state
	var hole_pt: Vector3 = _world_point(comp, quads, _first_hole_quad_center(holes, quads))
	var solid_pt: Vector3 = _world_point(comp, quads, _first_solid_quad_center(holes, quads))
	var hit_hole: bool = _ray_down(space, hole_pt)
	var hit_solid: bool = _ray_down(space, solid_pt)
	print("LANDSCAPE_COLLISION ray hole_at=%s hit=%s solid_at=%s hit=%s" % [str(hole_pt), str(hit_hole), str(solid_pt), str(hit_solid)])
	_check(
		not hit_hole,
		"ray over an authored hole passes through",
		"ray hit a collider over a hole",
	)
	_check(hit_solid, "ray over solid ground still hits", "no collider over solid ground")

	parent.queue_free()
	loader.queue_free()
	await process_frame
	print("LANDSCAPE_COLLISION_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


## Grid index of a quad centre whose four corners are ALL holes (or ALL solid),
## so the ray lands inside a quad whose fate the fix actually decides.
func _first_hole_quad_center(holes: PackedByteArray, quads: int) -> int:
	return _first_quad_center(holes, quads, true)


func _first_solid_quad_center(holes: PackedByteArray, quads: int) -> int:
	return _first_quad_center(holes, quads, false)


func _first_quad_center(holes: PackedByteArray, quads: int, want_hole: bool) -> int:
	var stride: int = quads + 1
	for qy: int in range(quads):
		for qx: int in range(quads):
			var corners: Array[int] = [
				holes[qy * stride + qx], holes[qy * stride + (qx + 1)],
				holes[(qy + 1) * stride + qx], holes[(qy + 1) * stride + (qx + 1)],
			]
			var all_hole: bool = corners[0] != 0 and corners[1] != 0 and corners[2] != 0 and corners[3] != 0
			var all_solid: bool = corners[0] == 0 and corners[1] == 0 and corners[2] == 0 and corners[3] == 0
			if (want_hole and all_hole) or (not want_hole and all_solid):
				return qy * stride + qx
	return -1


## Grid vertex -> world position, using the component's authored transform
## (identity basis and 1 m spacing on the shipped Guildhall tiles).
func _world_point(comp: Dictionary, quads: int, idx: int) -> Vector3:
	if idx < 0:
		return Vector3.ZERO
	var stride: int = quads + 1
	var qx: int = idx % stride
	var qy: int = idx / stride
	# idx is a quad's top-left grid vertex; the centre is +0.5 on both axes.
	var p: Array = comp.get("pos", [0, 0, 0]) as Array
	var origin := Vector3(float(p[0]), float(p[1]), float(p[2]))
	# Offset to the quad interior so the ray is not exactly on a shared edge.
	return origin + Vector3(float(qx) + 0.5, 0.0, float(qy) + 0.5)


func _ray_down(space: PhysicsDirectSpaceState3D, xz: Vector3) -> bool:
	var from := Vector3(xz.x, xz.y + 40.0, xz.z)
	var to := Vector3(xz.x, xz.y - 20.0, xz.z)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1)
	return not space.intersect_ray(q).is_empty()
