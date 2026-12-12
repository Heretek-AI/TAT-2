extends SceneTree
## Issue-#97 dressing probe (NEW, deliberately unregistered).
##
## Pins what `probe_p1_safe.gd` does not: the safe-room portal's authored
## presence and the authored derivation of every dressing offset. Owned by the
## #97 lane; #114 owns `probe_p1_safe.gd`, which this file must not touch.
## Nothing here is registered in any runner (no new gate lines by contract).
##
## What this probe measures (all headless, no GPU):
##   A. The dressing anchor is the authored oval-sconce row and the attached
##      room's authored floor top (both re-read from the tatlevel).
##   B. `SafeRoomPortalTrigger` exists: an Area3D sized exactly to the authored
##      BP_EscapePoint SummonBox `BoxExtent` (re-read from the extracted CDO),
##      centred on the portal, inert (monitoring off, layer/mask 0), and
##      deliberately NOT in the `escape_points` group (no node of the dressing
##      subtree may join it: the 14 authored endgame markers own that group
##      and S5.8c pins the count).
##   C. Every offset derives from an authored row on the same wall (rows
##      re-read from the tatlevel + mesh AABBs through the live loader):
##      portal west edge clears tilted Graham2, lamp cage base clears tilted
##      E's top, flyer sits on E's row/plane in the poster-free run.
##
## Run (one Godot at a time):
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 900 tools/godot --headless --path game --script res://tests/probe_safe_dressing.gd"
##
## Prints `SAFE_DRESSING PASS` / `SAFE_DRESSING FAIL fails=<n>` and exits 0 / 1.

const LevelLoaderScript: GDScript = preload("res://src/core/level_loader.gd")
const LEVELS := "res://data/generated/levels/"

## Runtime-loaded, NOT preloaded: the dressing preloads `escape_gate.gd`,
## which references the `GameState` autoload, and in a `--script` SceneTree
## run a preload compiles before the autoloads exist (see probe_p1_safe.gd).
var DressingScript: GDScript = null
## The extracted UE dumps live beside the Godot project (game/), not inside
## res://; globalize the project root and step out one level.
var _extracted_root: String = ProjectSettings.globalize_path("res://").path_join("../extracted/json")
var fails: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _near(a: float, b: float, tol: float = 0.01) -> bool:
	return absf(a - b) <= tol


func _check(ok: bool, label: String) -> void:
	checks += 1
	if ok:
		print("  ok: ", label)
	else:
		fails += 1
		printerr("  FAIL: ", label)


func _json(path: String) -> Variant:
	if path.begins_with("res://"):
		if not FileAccess.file_exists(path):
			return null
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f == null:
			return null
		return JSON.parse_string(f.get_as_text())
	var f2: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f2 == null:
		return null
	return JSON.parse_string(f2.get_as_text())


func _bp_props(bp: Variant, type_name: String) -> Array:
	var out: Array = []
	if bp is Array:
		for o: Variant in bp:
			if o is Dictionary and str((o as Dictionary).get("Type", "")) == type_name:
				var p: Variant = (o as Dictionary).get("Properties", {})
				if p is Dictionary:
					out.append(p)
	return out


## Tilt-aware horizontal half-width of an authored wall poster: the 5-14 deg
## in-plane crookedness widens the footprint beyond the raw mesh half-width.
func _tilted_halfwidth(aabb_size: Vector3, basis_arr: Array) -> float:
	var x_axis := Vector3(float(basis_arr[0]), float(basis_arr[3]), float(basis_arr[6]))
	var y_axis := Vector3(float(basis_arr[1]), float(basis_arr[4]), float(basis_arr[7]))
	return aabb_size.x * 0.5 * absf(x_axis.x) + aabb_size.y * 0.5 * absf(y_axis.x)


## Tilt-aware top of an authored wall poster.
func _tilted_top(pos_y: float, aabb_size: Vector3, basis_arr: Array) -> float:
	var x_axis := Vector3(float(basis_arr[0]), float(basis_arr[3]), float(basis_arr[6]))
	var y_axis := Vector3(float(basis_arr[1]), float(basis_arr[4]), float(basis_arr[7]))
	return pos_y + aabb_size.y * 0.5 * absf(y_axis.y) + aabb_size.x * 0.5 * absf(x_axis.y)


func _mesh_aabb(loader: Node, ue_path: String) -> Vector3:
	if not loader.has_method("_get_mesh_and_shape"):
		return Vector3.ZERO
	var info: Dictionary = loader.call("_get_mesh_and_shape", ue_path) as Dictionary
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh == null:
		return Vector3.ZERO
	return mesh.get_aabb().size


func _run() -> void:
	print("SAFE_DRESSING probe: issue-#97 authored presence + offset derivation")
	DressingScript = load("res://src/missions/safe_room_dressing.gd") as GDScript
	_check(
		DressingScript != null and DressingScript.can_instantiate(),
		"safe_room_dressing.gd compiles",
	)
	var loader: Node = LevelLoaderScript.new()
	root.add_child(loader)
	await process_frame

	var dressing: Node3D = DressingScript.new() as Node3D
	dressing.set("level_loader", loader)
	root.add_child(dressing)
	await process_frame
	_check(dressing != null and is_instance_valid(dressing), "dressing node instantiated")

	# --- A. anchor rows (re-read, never hardcoded) ---------------------------
	var periph: Variant = _json(LEVELS + "Guildhall/Guildhall_PeripheryA.tatlevel.json")
	var sconce_pos := Vector3.INF
	var graham1_pos := Vector3.INF
	var graham1_basis: Array = []
	var graham2_pos := Vector3.INF
	var graham2_basis: Array = []
	var e_pos := Vector3.INF
	var e_basis: Array = []
	var panel_west_x: float = -9999.0
	var floor_top: float = -9999.0
	var panel_xs: Array = []
	if periph is Dictionary:
		for m_v: Variant in (periph as Dictionary).get("meshes", []):
			if not (m_v is Dictionary):
				continue
			var m: Dictionary = m_v as Dictionary
			var mesh_path: String = str(m.get("mesh", ""))
			var pos: Variant = m.get("pos", [])
			if not (pos is Array and (pos as Array).size() >= 3):
				continue
			var p := Vector3(
				float((pos as Array)[0]),
				float((pos as Array)[1]),
				float((pos as Array)[2]),
			)
			if (mesh_path.ends_with("SM_WallLightB")
					and str(m.get("override_material", "")).ends_with("MI_LightsSetB")):
				if _near(p.x, -13.3649) and _near(p.y, 28.3694) and _near(p.z, 78.842):
					sconce_pos = p
			elif mesh_path.ends_with("SM_PosterGraham") and _near(p.z, 78.8, 0.05):
				if p.x < -14.0:
					graham1_pos = p
					graham1_basis = (m.get("basis", []) as Array).duplicate()
				else:
					graham2_pos = p
					graham2_basis = (m.get("basis", []) as Array).duplicate()
			elif mesh_path.ends_with("SM_PosterWantedE") and _near(p.x, -13.6388, 0.01):
				e_pos = p
				e_basis = (m.get("basis", []) as Array).duplicate()
			elif mesh_path.ends_with("SM_Urban_Ext_Wall_4x6") and _near(p.z, 78.5417, 0.01):
				panel_xs.append(p.x)
			elif mesh_path.ends_with("GB_Floor_6x6"):
				if _near(p.x, -18.4057) and _near(p.y, 23.9509) and _near(p.z, 85.4417):
					floor_top = p.y + 0.5
	# The poster-free run starts at the nearest panel origin west of Graham1
	# (order-independent: panels and posters interleave in the dump).
	for px_v: Variant in panel_xs:
		var px: float = float(px_v)
		if px < graham1_pos.x and px > panel_west_x:
			panel_west_x = px
	_check(sconce_pos.x < 9000.0, "authored oval sconce row present (-13.3649, 28.3694, 78.842)")
	_check(_near(DressingScript.WALL_ANCHOR.x, sconce_pos.x) and _near(DressingScript.WALL_ANCHOR.z, sconce_pos.z),
		"dressing anchor x/z is the authored sconce mount (%s)" % str(DressingScript.WALL_ANCHOR))
	_check(_near(floor_top, 24.4509) and _near(DressingScript.WALL_ANCHOR.y, floor_top),
		"dressing anchor y is the authored Area7 floor top 24.4509 (GB_Floor_6x6 23.9509 + 0.5)")
	_check(graham1_pos.x < 9000.0 and graham2_pos.x < 9000.0 and e_pos.x < 9000.0,
		"authored poster row present (Graham1/Graham2/WantedE on the safe-room wall)")
	_check(
		panel_west_x > -9000.0,
		"authored wall panel origin west of the poster run found (x=%.4f)" % panel_west_x,
	)

	var graham_aabb: Vector3 = _mesh_aabb(
		loader,
		"/Game/Art/Environment/Props/Posters/SM_PosterGraham",
	)
	var e_aabb: Vector3 = _mesh_aabb(loader, "/Game/Art/Environment/Props/Posters/SM_PosterWantedE")
	var flyer_aabb: Vector3 = _mesh_aabb(loader, DressingScript.POSTER_UE_MESH)
	_check(graham_aabb.x > 0.4 and e_aabb.x > 0.4 and flyer_aabb.x > 0.4,
		"poster mesh AABBs resolved through the live loader (Graham/E/SPIDER)")

	# --- B. authored doorway volume ------------------------------------------
	var trigger: Area3D = dressing.get_node_or_null("SafeRoomPortalTrigger") as Area3D
	_check(
		trigger != null and trigger is Area3D,
		"SafeRoomPortalTrigger node exists and is an Area3D",
	)
	if trigger != null:
		_check(
			not trigger.monitoring,
			"trigger is inert: monitoring off (detects nothing, extracts nothing)",
		)
		_check(trigger.collision_layer == 0 and trigger.collision_mask == 0,
			"trigger is inert: layer/mask 0")
		_check(not trigger.is_in_group("escape_points"),
			"trigger stays out of escape_points (14 authored endgame markers own that group)")
		var shape_node: CollisionShape3D = null
		for child: Node in trigger.get_children():
			if child is CollisionShape3D:
				shape_node = child as CollisionShape3D
		var box: BoxShape3D = (shape_node.shape as BoxShape3D) if shape_node != null and shape_node.shape is BoxShape3D else null
		var bp: Variant = _json(_extracted_root.path_join("Gameplay/Interactables/EscapePoints/BP_EscapePoint.json"))
		var extent_ok: bool = false
		if bp != null and box != null:
			for p: Dictionary in _bp_props(bp, "BoxComponent"):
				var ext: Variant = p.get("BoxExtent")
				if ext is Dictionary:
					var want := Vector3(
						float(ext.get("X", 0.0)),
						float(ext.get("Z", 0.0)),
						float(ext.get("Y", 0.0)),
					) * 2.0 / 100.0
					if box.size.distance_to(want) < 0.001:
						extent_ok = true
		_check(box != null and extent_ok,
			"trigger volume is the authored SummonBox BoxExtent (92.07361 x 12.25 x 119.341095 cm): %s" % str(box.size if box != null else Vector3.INF))
		var portal: MeshInstance3D = dressing.get_node_or_null("SafeRoomPortalOutline") as MeshInstance3D
		_check(portal != null and trigger.global_position.distance_to(portal.global_position) < 0.002,
			"trigger centred on the portal outline")
		var pquad: QuadMesh = (portal.mesh as QuadMesh) if portal != null and portal.mesh is QuadMesh else null
		_check(pquad != null and _near(portal.global_position.y - pquad.size.y * 0.5, DressingScript.WALL_ANCHOR.y, 0.011),
			"portal base sits on the authored floor line")
		var subtree_clear: bool = true
		var stack: Array = [dressing]
		while not stack.is_empty():
			var n: Node = stack.pop_back() as Node
			if n != null:
				if n.is_in_group("escape_points"):
					subtree_clear = false
				for c: Node in n.get_children():
					stack.append(c)
		_check(
			subtree_clear,
			"no dressing-subtree node joins escape_points (S5.8c pins 14 live gates)",
		)

	# --- C. authored offset derivation ----------------------------------------
	var rows_ok: bool = graham1_pos.x < 9000.0 and graham2_pos.x < 9000.0 and e_pos.x < 9000.0 \
		and panel_west_x > -9000.0 and not graham1_basis.is_empty() \
		and not graham2_basis.is_empty() and not e_basis.is_empty()
	_check(rows_ok, "all derivation rows re-readable (panel origin, Graham1/2, WantedE + bases)")
	var flyer: MeshInstance3D = dressing.get_node_or_null("SafeRoomSpiderFlyer") as MeshInstance3D
	var lantern: Node3D = dressing.get_node_or_null("SafeRoomLanternStation") as Node3D
	if rows_ok and flyer != null and graham_aabb.x > 0.0 and e_aabb.x > 0.0 and flyer_aabb.x > 0.0:
		var graham1_west: float = graham1_pos.x - _tilted_halfwidth(graham_aabb, graham1_basis)
		var want_flyer_x: float = (panel_west_x + graham1_west) * 0.5
		_check(_near(flyer.global_position.x, want_flyer_x, 0.011),
			"flyer x is the poster-free run midpoint (panel %.4f / Graham1w %.4f -> %.4f, got %.4f)" % [
				panel_west_x,
				graham1_west,
				want_flyer_x,
				flyer.global_position.x,
			])
		_check(_near(flyer.global_position.y, e_pos.y, 0.011),
			"flyer y is authored WantedE's centre height (%.4f, got %.4f)" % [
				e_pos.y,
				flyer.global_position.y,
			])
		_check(_near(flyer.global_position.z, e_pos.z, 0.011),
			"flyer z is authored WantedE's poster plane (%.4f, got %.4f)" % [
				e_pos.z,
				flyer.global_position.z,
			])
		var flyer_hw: float = flyer_aabb.x * 0.5
		_check(flyer.global_position.x - flyer_hw - panel_west_x >= 0.15 \
				and graham1_west - (flyer.global_position.x + flyer_hw) >= 0.15,
			"flyer clears the panel origin and Graham1 by >= 0.15 m each side")
	if rows_ok and lantern != null and e_aabb.x > 0.0:
		var e_top: float = _tilted_top(e_pos.y, e_aabb, e_basis)
		_check(_near(lantern.global_position.y, e_top + 0.005, 0.011),
			"lamp cage base is 5 mm above tilted E's top (E-top %.4f, lamp %.4f)" % [
				e_top,
				lantern.global_position.y,
			])
		_check(lantern.global_position.y - e_top >= 0.003,
			"lamp cage clears the poster row (no clip)")
	if rows_ok and graham_aabb.x > 0.0:
		var portal2: MeshInstance3D = dressing.get_node_or_null("SafeRoomPortalOutline") as MeshInstance3D
		if portal2 != null and portal2.mesh is QuadMesh:
			var quad: QuadMesh = portal2.mesh as QuadMesh
			var graham2_east: float = graham2_pos.x + _tilted_halfwidth(graham_aabb, graham2_basis)
			var portal_west: float = portal2.global_position.x - quad.size.x * 0.5
			_check(portal_west - graham2_east >= 0.04,
				"portal west edge stands >= 0.04 m east of tilted Graham2's east edge (%.4f vs %.4f)" % [
					portal_west,
					graham2_east,
				])

	_check(
		str(dressing.call("report")).find("trigger") >= 0,
		"dressing report() covers the trigger",
	)

	loader.queue_free()
	dressing.queue_free()
	await process_frame
	print("SAFE_DRESSING %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)
