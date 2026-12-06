extends SceneTree
## Bug-hunt M02 verification suite (#353, #358, #366, #367).
##
## Covers:
##   1. #353: AuthoredCollision._append_sphere parenthesizes radius before xf
##      multiplication (no origin scaling), and _append_capsule bottom cap uses
##      outward clockwise winding.
##   2. #358: HearingOcclusion._point_in_row parses row-major acoustic portal
##      basis via .transposed() (0/285 mismatches on hearing.json, idx=32 true).
##   3. #366: VaultDoor single leaf/wheel/blocker/interact_point align to the
##      authored SM_VaultLargeA_Wall aperture (-3.0, 2.1, -0.8); double leaves
##      sit on opposite sides of center and part outward without crossing.
##   4. #367: DeviceLayer deduplicates co-located VaultDoor pairs (< 0.5 m) to
##      1 active VaultDoor per physical site (3 per map on guildhall/old_manor).
##
## Run (serial Godot):
##   tools/godot --headless --path game --script res://tests/test_bughunt_m02_geom_vault.gd

const AuthoredCollisionScript := preload("res://src/core/collision/authored_collision.gd")
const HearingOcclusionScript := preload("res://src/ai/hearing_occlusion.gd")
const HearingDataScript := preload("res://src/ai/hearing_data.gd")

var fails: int = 0
var checks: int = 0
var _gs: Node = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_gs = root.get_node_or_null("/root/GameState")
	_check(_gs != null, "GameState autoload present", "GameState autoload missing")
	if _gs == null:
		print("M02_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var holder := Node3D.new()
	holder.name = "M02Holder"
	root.add_child(holder)

	_test_353_collision_sphere_and_capsule()
	_test_358_hearing_portal_basis()
	await _test_366_vault_door_geometry(holder)
	await _test_367_device_layer_vault_dedup(holder)

	holder.free()
	print("M02_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _test_353_collision_sphere_and_capsule() -> void:
	var tris := PackedVector3Array()
	var xf := Transform3D(Basis.IDENTITY, Vector3(0.0, 10.0, 0.0))
	AuthoredCollisionScript._append_sphere(tris, xf, 6.5)
	_check(
		tris.size() > 0,
		"#353 _append_sphere emitted %d vertices" % tris.size(),
		"#353 _append_sphere emitted 0 vertices"
	)
	if not tris.is_empty():
		var centroid := Vector3.ZERO
		var min_y: float = INF
		var max_y: float = -INF
		for v: Vector3 in tris:
			centroid += v
			min_y = minf(min_y, v.y)
			max_y = maxf(max_y, v.y)
		centroid /= float(tris.size())
		_check(
			(
				centroid.distance_to(Vector3(0.0, 10.0, 0.0)) < 0.01
				and absf(min_y - 3.5) < 0.05
				and absf(max_y - 16.5) < 0.05
			),
			"#353 sphere r=6.5 at y=10 keeps centroid=(0,10,0) and y in [3.5,16.5]",
			(
				"#353 sphere displaced: centroid=%s min_y=%.3f max_y=%.3f"
				% [str(centroid), min_y, max_y]
			)
		)

	var tris_rot := PackedVector3Array()
	var xf_rot := Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(3.0, -4.0, 2.0))
	AuthoredCollisionScript._append_sphere(tris_rot, xf_rot, 2.5)
	if not tris_rot.is_empty():
		var c_rot := Vector3.ZERO
		for v: Vector3 in tris_rot:
			c_rot += v
		c_rot /= float(tris_rot.size())
		_check(
			c_rot.distance_to(Vector3(3.0, -4.0, 2.0)) < 0.01,
			"#353 rotated sphere keeps xf.origin unscaled",
			"#353 rotated sphere centroid=%s expected (3,-4,2)" % str(c_rot)
		)

	var resolved: Dictionary = (
		AuthoredCollisionScript.resolve(
			"/Game/Art/Environment/Lights/LightModules/Fixtures/Floor/SM_FixtureFloorA", 1
		)
		as Dictionary
	)
	var shapes: Array = resolved.get("shapes", []) as Array
	_check(
		(
			str(resolved.get("source", "")) == "prims"
			and shapes.size() == 1
			and shapes[0] is ConcavePolygonShape3D
		),
		"#353 SM_FixtureFloorA resolves source=prims with 1 ConcavePolygonShape3D",
		"#353 SM_FixtureFloorA resolve unexpected: %s" % str(resolved)
	)
	if shapes.size() == 1 and shapes[0] is ConcavePolygonShape3D:
		var faces: PackedVector3Array = (shapes[0] as ConcavePolygonShape3D).get_faces()
		var f_min_y: float = INF
		var f_max_y: float = -INF
		for v: Vector3 in faces:
			f_min_y = minf(f_min_y, v.y)
			f_max_y = maxf(f_max_y, v.y)
		_check(
			f_min_y > -0.13 and f_min_y < -0.10 and f_max_y > 2.15 and f_max_y < 2.25,
			(
				"#353 SM_FixtureFloorA bounds match authored extents (min_y=%.3f max_y=%.3f)"
				% [f_min_y, f_max_y]
			),
			"#353 SM_FixtureFloorA bounds shifted: min_y=%.3f max_y=%.3f" % [f_min_y, f_max_y]
		)

	var cap_tris := PackedVector3Array()
	AuthoredCollisionScript._append_capsule(cap_tris, Transform3D.IDENTITY, 1.0, 4.0)
	var inward_tris: int = 0
	var bottom_tris: int = 0
	for i: int in range(0, cap_tris.size(), 3):
		var a: Vector3 = cap_tris[i]
		var b: Vector3 = cap_tris[i + 1]
		var c: Vector3 = cap_tris[i + 2]
		var n: Vector3 = (b - a).cross(c - a)
		var tc: Vector3 = (a + b + c) / 3.0
		var ref_center := Vector3(0.0, clampf(tc.y, -1.0, 1.0), 0.0)
		var outward_dir: Vector3 = tc - ref_center
		if tc.y < -1.001:
			bottom_tris += 1
		if n.length_squared() > 1e-10 and n.dot(outward_dir) <= 0.0:
			inward_tris += 1
	_check(
		bottom_tris > 0 and inward_tris == 0,
		(
			"#353 _append_capsule all %d tris (%d bottom-cap) have outward winding"
			% [cap_tris.size() / 3, bottom_tris]
		),
		(
			"#353 _append_capsule has %d inward-wound tris across %d bottom-cap tris"
			% [inward_tris, bottom_tris]
		)
	)


func _test_358_hearing_portal_basis() -> void:
	var rows: Array = HearingDataScript.acoustic_portals() as Array
	_check(
		rows.size() == 285,
		"#358 acoustic_portals count == 285 (got %d)" % rows.size(),
		"#358 unexpected portal count %d" % rows.size()
	)
	var mismatches: int = 0
	var idx32_in: bool = false
	var idx32_out: bool = true
	for idx: int in range(rows.size()):
		var row: Dictionary = rows[idx] as Dictionary
		var pos_v: Array = row.get("pos", [0.0, 0.0, 0.0]) as Array
		var scale_v: Array = row.get("scale", [1.0, 1.0, 1.0]) as Array
		var a: Array = row.get("basis", [1, 0, 0, 0, 1, 0, 0, 0, 1]) as Array
		var origin := Vector3(float(pos_v[0]), float(pos_v[1]), float(pos_v[2]))
		var ext := Vector3(
			0.5 * absf(float(scale_v[0])),
			0.5 * absf(float(scale_v[1])),
			0.5 * absf(float(scale_v[2]))
		)
		# Independent anchor: rebuild the true basis column-major exactly like
		# level_loader.gd's _record_basis path, not via production's
		# Basis(rows).transposed() route, so a joint transpose revert fails here.
		var b := Basis(
			Vector3(float(a[0]), float(a[3]), float(a[6])),
			Vector3(float(a[1]), float(a[4]), float(a[7])),
			Vector3(float(a[2]), float(a[5]), float(a[8]))
		)
		var interior_pt: Vector3 = origin + b * Vector3(0.7 * ext.x, 0.2 * ext.y, 0.7 * ext.z)
		var inside: bool = bool(HearingOcclusionScript._point_in_row(row, interior_pt))
		if not inside:
			mismatches += 1
		if idx == 32:
			idx32_in = inside
			var outside_pt: Vector3 = origin + b * Vector3(1.15 * ext.x, 0.0, 0.0)
			idx32_out = bool(HearingOcclusionScript._point_in_row(row, outside_pt))
	_check(
		mismatches == 0 and idx32_in and not idx32_out,
		"#358 all 285 hearing.json portals match transposed basis (mismatches=0, idx32 inside=true outside=false)",
		(
			"#358 portal basis mismatches=%d idx32_in=%s idx32_out=%s"
			% [mismatches, str(idx32_in), str(idx32_out)]
		)
	)


func _collect_local_x_bounds(node: Node, xf: Transform3D, out: Array) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var aabb: AABB = mi.get_aabb()
			for k: int in range(8):
				var corner: Vector3 = xf * aabb.get_endpoint(k)
				out[0] = minf(float(out[0]), corner.x)
				out[1] = maxf(float(out[1]), corner.x)
	for child: Node in node.get_children():
		if child is Node3D:
			_collect_local_x_bounds(child, xf * (child as Node3D).transform, out)


func _leaf_x_bounds(door: Node3D, leaf_name: String) -> Array:
	var leaf_host := door.get_node_or_null(leaf_name) as Node3D
	var leaf_mesh := door.get_node_or_null(leaf_name + "/VaultLeafMesh") as Node3D
	var out: Array = [INF, -INF]
	if leaf_host != null and leaf_mesh != null:
		_collect_local_x_bounds(leaf_mesh, leaf_host.transform * leaf_mesh.transform, out)
	return out


func _test_366_vault_door_geometry(holder: Node3D) -> void:
	var saved_keys: Array = (_gs.get("stolen_keys") as Array).duplicate()

	var single: Node3D = (load("res://src/devices/vault_door.gd") as GDScript).new() as Node3D
	(
		single
		.call(
			"configure",
			{
				"id": "m02/single_vault",
				"family": "vault_door",
				"pos": [14.0, 45.0, -47.5],
				"params":
				{
					"variant": "single",
					"_lockConfig": { "KeyTag": { "TagName": "Item.Key.Vault.VaultB" } },
				},
			},
			{},
			-1
		)
	)
	single.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(14.0, 45.0, -47.5))
	holder.add_child(single)
	await process_frame

	var s_leaf := single.get_node_or_null("VaultLeaf/VaultLeafMesh") as Node3D
	var s_wheel := single.get_node_or_null("VaultLeaf/VaultWheel") as Node3D
	var s_blocker_shape := single.get("_blocker_shape") as CollisionShape3D
	var want_single := Vector3(-3.0, 2.1, -0.8)
	_check(
		s_leaf != null and s_leaf.position.distance_to(want_single) < 0.01,
		"#366 single VaultLeafMesh aligned to aperture (-3.0, 2.1, -0.8)",
		"#366 single VaultLeafMesh misaligned: %s" % str(s_leaf.position if s_leaf else null)
	)
	_check(
		s_wheel != null and s_wheel.position.distance_to(want_single) < 0.01,
		"#366 single VaultWheel aligned flush on leaf (-3.0, 2.1, -0.8)",
		"#366 single VaultWheel misaligned: %s" % str(s_wheel.position if s_wheel else null)
	)
	_check(
		(
			s_blocker_shape != null
			and s_blocker_shape.position.distance_to(want_single) < 0.01
			and (s_blocker_shape.shape as BoxShape3D).size.x >= 3.8
		),
		"#366 single VaultBlocker aligned to aperture and spans doorway",
		(
			"#366 single VaultBlocker misaligned: pos=%s"
			% str(s_blocker_shape.position if s_blocker_shape else null)
		)
	)
	var ip_single: Vector3 = single.call("get_interact_point") as Vector3
	var expected_ip_single: Vector3 = single.global_transform * want_single
	_check(
		ip_single.distance_to(expected_ip_single) < 0.01,
		"#366 single get_interact_point matches rotated world aperture",
		"#366 single get_interact_point=%s expected %s" % [str(ip_single), str(expected_ip_single)]
	)
	single.free()

	var dbl: Node3D = (load("res://src/devices/vault_door.gd") as GDScript).new() as Node3D
	(
		dbl
		.call(
			"configure",
			{
				"id": "m02/double_vault",
				"family": "vault_door",
				"pos": [0.0, 0.0, 0.0],
				"params":
				{
					"variant": "double",
					"_lockConfig": { "KeyTag": { "TagName": "Item.Key.Vault.VaultA" } },
				},
			},
			{},
			-1
		)
	)
	holder.add_child(dbl)
	await process_frame

	var d_left_mesh := dbl.get_node_or_null("VaultLeaf/VaultLeafMesh") as Node3D
	var d_right_mesh := dbl.get_node_or_null("VaultLeafB/VaultLeafMesh") as Node3D
	_check(
		(
			d_left_mesh != null
			and d_right_mesh != null
			and is_equal_approx(d_left_mesh.rotation.y, PI)
			and is_equal_approx(d_right_mesh.rotation.y, 0.0)
		),
		"#366 double leaves oriented opposite across centre (left rot.y=PI, right rot.y=0)",
		(
			"#366 double leaf orientation wrong: left=%s right=%s"
			% [
				str(d_left_mesh.rotation.y if d_left_mesh else -1.0),
				str(d_right_mesh.rotation.y if d_right_mesh else -1.0),
			]
		)
	)

	var b0_l: Array = _leaf_x_bounds(dbl, "VaultLeaf")
	var b0_r: Array = _leaf_x_bounds(dbl, "VaultLeafB")
	var c0_l: float = (float(b0_l[0]) + float(b0_l[1])) * 0.5
	var c0_r: float = (float(b0_r[0]) + float(b0_r[1])) * 0.5
	var sep0: float = c0_r - c0_l
	_check(
		c0_l < -2.75 and c0_r > -2.75 and sep0 >= 2.8,
		(
			"#366 double leaves closed on opposite sides (L=%.3f..%.3f R=%.3f..%.3f sep=%.3f)"
			% [float(b0_l[0]), float(b0_l[1]), float(b0_r[0]), float(b0_r[1]), sep0]
		),
		(
			"#366 double leaves closed overlap/misplaced: L=%s R=%s sep=%.3f"
			% [str(b0_l), str(b0_r), sep0]
		)
	)

	var _k: Array[String] = ["Item.Key.Vault.VaultA"]
	_gs.set("stolen_keys", _k)
	dbl.call("interact", null)
	dbl.call("tick", 1.2)
	dbl.call("tick", 4.0)
	var b5_l: Array = _leaf_x_bounds(dbl, "VaultLeaf")
	var b5_r: Array = _leaf_x_bounds(dbl, "VaultLeafB")
	var sep5: float = (
		((float(b5_r[0]) + float(b5_r[1])) * 0.5) - ((float(b5_l[0]) + float(b5_l[1])) * 0.5)
	)
	_check(
		(
			is_equal_approx(float(dbl.call("open_fraction")), 0.5)
			and float(b5_l[1]) < float(b5_r[0])
			and sep5 > sep0
		),
		(
			"#366 double leaves at open_fraction=0.5 part outward with zero overlap (L_max=%.3f < R_min=%.3f sep=%.3f)"
			% [float(b5_l[1]), float(b5_r[0]), sep5]
		),
		(
			"#366 double leaves at 0.5 overlapped or did not part: L=%s R=%s sep=%.3f frac=%.3f opening=%s lx=%.3f rx=%.3f"
			% [
				str(b5_l),
				str(b5_r),
				sep5,
				float(dbl.call("open_fraction")),
				str(dbl.call("is_opening")),
				(dbl.get_node_or_null("VaultLeaf") as Node3D).position.x,
				(dbl.get_node_or_null("VaultLeafB") as Node3D).position.x,
			]
		)
	)

	dbl.call("tick", 4.0)
	var b1_l: Array = _leaf_x_bounds(dbl, "VaultLeaf")
	var b1_r: Array = _leaf_x_bounds(dbl, "VaultLeafB")
	var sep1: float = (
		((float(b1_r[0]) + float(b1_r[1])) * 0.5) - ((float(b1_l[0]) + float(b1_l[1])) * 0.5)
	)
	_check(
		(
			is_equal_approx(float(dbl.call("open_fraction")), 1.0)
			and float(b1_l[1]) < float(b1_r[0])
			and sep1 > sep5
		),
		(
			"#366 double leaves at open_fraction=1.0 fully parted with zero overlap (L_max=%.3f < R_min=%.3f sep=%.3f)"
			% [float(b1_l[1]), float(b1_r[0]), sep1]
		),
		(
			"#366 double leaves at 1.0 overlapped or did not part: L=%s R=%s sep=%.3f"
			% [str(b1_l), str(b1_r), sep1]
		)
	)

	dbl.free()
	_gs.set("stolen_keys", saved_keys)


func _collect_vault_nodes(layer: Node3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var devices: Dictionary = layer.get("devices") as Dictionary
	for id: Variant in layer.get("device_order") as Array:
		var n: Node = devices.get(id) as Node
		if n is Node3D and str(n.get_meta("device_family", "")) == "vault_door":
			out.append(n as Node3D)
	return out


func _min_pairwise_dist(nodes: Array[Node3D]) -> float:
	var best: float = INF
	for i: int in range(nodes.size()):
		for j: int in range(i + 1, nodes.size()):
			best = minf(best, nodes[i].position.distance_to(nodes[j].position))
	return best


func _test_367_device_layer_vault_dedup(holder: Node3D) -> void:
	var saved_fp: bool = bool(_gs.get("free_play"))
	var saved_sv: Array = (_gs.get("active_scene_variants") as Array).duplicate()

	var layer := (load("res://src/devices/device_layer.gd") as GDScript).new() as Node3D
	layer.call("set_tick_enabled", false)
	holder.add_child(layer)
	await process_frame

	_gs.set("free_play", false)
	_gs.set("active_scene_variants", [] as Array[String])

	for map_id: String in ["guildhall", "old_manor"]:
		layer.call("clear_spawned")
		layer.call("spawn_for_map", map_id, null, 1)
		var vcount: int = int(layer.call("family_count", "vault_door"))
		var vnodes: Array[Node3D] = _collect_vault_nodes(layer)
		var min_d: float = _min_pairwise_dist(vnodes)
		var open_cnt: int = 0
		for vn: Node3D in vnodes:
			if bool(vn.get("is_open")):
				open_cnt += 1
		_check(
			vcount == 3 and vnodes.size() == 3 and min_d >= 0.5 and open_cnt == 0,
			(
				"#367 %s (mission/closed): 3 deduplicated vault doors, min_dist=%.2f m, 0 open duplicates"
				% [map_id, min_d]
			),
			(
				"#367 %s (mission/closed) failed: count=%d nodes=%d min_dist=%.2f open=%d"
				% [map_id, vcount, vnodes.size(), min_d, open_cnt]
			)
		)

	_gs.set("free_play", true)
	_gs.set("active_scene_variants", [] as Array[String])
	for map_id: String in ["guildhall", "old_manor"]:
		layer.call("clear_spawned")
		layer.call("spawn_for_map", map_id, null, 1)
		var vcount: int = int(layer.call("family_count", "vault_door"))
		var vnodes: Array[Node3D] = _collect_vault_nodes(layer)
		var min_d: float = _min_pairwise_dist(vnodes)
		var closed_cnt: int = 0
		for vn: Node3D in vnodes:
			if not bool(vn.get("is_open")):
				closed_cnt += 1
		_check(
			vcount == 3 and vnodes.size() == 3 and min_d >= 0.5 and closed_cnt == 0,
			(
				"#367 %s (free_play/open): 3 deduplicated vault doors, min_dist=%.2f m, 0 closed blockers"
				% [map_id, min_d]
			),
			(
				"#367 %s (free_play/open) failed: count=%d nodes=%d min_dist=%.2f closed=%d"
				% [map_id, vcount, vnodes.size(), min_d, closed_cnt]
			)
		)

	layer.call("clear_spawned")
	layer.free()
	_gs.set("free_play", saved_fp)
	_gs.set("active_scene_variants", saved_sv)
