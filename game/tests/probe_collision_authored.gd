extends SceneTree
## W9-P1 A/B probe: authored UE `AggGeom` collision vs the pre-W9 AABB heuristic.
## W10-A: three authored map sets (Guildhall, OldManor, FTUE), per-map gates and
## the name of every reduced mesh.
##
## For each map it prints one line:
##
##   COL_MAP map=<id> files=<n> placed_meshes=<n> placed_instances=<n>
##     authored=<n> elements=<n> complex=<n> no_record=<n> absent=<n>
##     coverage=<f> reduced=<n> planar_skipped=<n>
##     drops=<n> shapes=<n> bodies=<n> load_ms=<n>
##
## then one line per reduced mesh (`COL_REDUCED`) and one assertion line:
##
##   COL_MAP_ASSERT map=<id> coverage>=F dropped==0 coverage=<f>
##     dropped=<n> PASS|FAIL
##
## The Guildhall legacy lines are unchanged (backward compatible):
##
##   COL_AUDIT mode=<authored|aabb> placed_meshes=<n> placed_meshes_seen=<n>
##     placed_instances=<n> authored_hull=<n> authored_prims=<n> absent=<n>
##     no_collision=<n> query_only=<n> reduced=<n> shapes=<n> bodies=<n>
##     dropped=<n> load_ms=<n> coverage=<f> fps_pose=n/a
##   COL_DETAIL …   COL_ASSERT …   COL_WALL total_ms=<n> (whole probe)
##
## The probe ends with the line the gate ratchet reads:
##
##   COL_MAPS PASS maps=3 min_coverage=<f> dropped=0 planar_skipped=<n>
##     coverage_ppm=<n>
##
## Counter meanings (all distinct-path counts unless noted):
##   placed_meshes   the independent draw-item census (distinct collidable UE
##                   paths, counted before any classification). The identity
##                   `authored + absent == placed_meshes`, the class split
##                   `elements + complex + no_collision == authored` and the
##                   coverage definition `elements / placed_meshes >= floor` are
##                   the per-map gates; `authored_prims` is a subset of
##                   `authored` and is asserted to be one.
##   authored        paths with a non-absent classification (elements, render
##                   trimesh or an authored no-collision flag).
##   elements        paths with authored simple collision elements (hull/prims).
##                   THIS is the true authored-collision coverage: a render
##                   trimesh is a fallback to render geometry and a no-record
##                   package has no authored collision at all.
##   complex         paths that fall back to the render trimesh (authored
##                   complex-as-simple: a BodySetup with no AggGeom under the
##                   default trace flag / CTF_UseComplexAsSimple).
##   no_collision    paths with no collider: authored NoCollision, or a package
##                   with no BodySetup dump (see no_record). No trimesh invented.
##   no_record       the subset of no_collision whose package has no BodySetup
##                   record at all (the old code invented a trimesh here).
##   absent          paths with no dump at all (/Game/Test/) -> AABB heuristic.
##   reduced         paths coalesced to one trimesh by the element/cost cap;
##                   every one is named by a `COL_REDUCED` line.
##   planar_skipped  coplanar convex elements skipped by the W10-A D7 rule in
##                   THIS load (Δ of the process counter, snapshot per load).
##   shapes/bodies   the loader's real emitted counts.
##   drops           collider-budget drops; must be 0.
##
## Map sets are explicit file lists (never `_map_id_to_sublevels()` with its
## default order=2, which appends a Guildhall contract sublevel to an FTUE
## load). Guildhall = the 15 authored ground sublevels; OldManor = the 9 base
## sublevels; FTUE = the 10 base sublevels (no contract append: the tutorial
## route sets contract order 0). Each map gets a fresh host, a fresh loader and
## a fresh 45 s collider deadline, then is freed: the loader's per-instance mesh
## cache keys the reduction decision on ONE placement count, so sharing an
## instance across maps would report a mesh reduced by another map's count.
##
## Run:
##   tools/godot --headless --path game --script res://tests/probe_collision_authored.gd
##   TAT2_COLLISION=aabb tools/godot … (A/B control; coverage gate skipped)
##   … -- --validate   (extra: authored vs render-mesh AABB table, 3 meshes/type)
##
## FAIL (exit 1) when a different mode is active than requested, when any map
## emits no shape or classifies no placed mesh, when anything was dropped, when
## its classification does not add up, when fewer reduced meshes are named than
## counted, when the collider deadline was hit, or (authored mode) when a map's
## authored ELEMENT coverage (`elements / placed_meshes`) is below the floor.
## The floor is the measured W10-P2 minimum (previous metric counted the
## render-trimesh fallback as authored and measured 0.976321, which overstated
## real authored-simple coverage by ~7 points).

const LEVELS_ROOT := "res://data/generated/levels/"
const AuthoredCollision: GDScript = preload("res://src/core/collision/authored_collision.gd")
## The 15 authored Guildhall ground sublevels, verbatim from
## `game/src/missions/mission_controller.gd::_map_id_to_sublevels` (the
## contract sublevels append no meshes for order 2).
const GUILDHALL_SUBLEVELS: Array[String] = [
	"Buildings/Guildhall/Building_Guildhall_POI",
	"Buildings/Guildhall/Building_Guildhall_POI_3rdFloor",
	"Buildings/Guildhall/Guildhall_Vault_CeremonialChambers",
	"Guildhall/Guildhall_Gameplay",
	"Guildhall/Guildhall_P",
	"Guildhall/Guildhall_Geometry",
	"Guildhall/Guildhall_Landscape",
	"Guildhall/Guildhall_LightingNoGameplay",
	"Guildhall/Guildhall_LocalVolumetric",
	"Guildhall/Guildhall_PeripheryA",
	"Guildhall/Guildhall_Loot",
	"Guildhall/Guildhall_Contracts",
	"Guildhall/Guildhall_SetSpawners",
	"Guildhall/Guildhall_MissionClues",
	"Guildhall/Guildhall_SkyboxGeo",
]
## The 9 authored OldManor base sublevels (mission_controller base list). No
## contract-only sublevel is appended: those files carry no static meshes except
## order 10's two FX quads, whose collision comes from the heuristic path either
## way, and this probe measures the base map the static replay predicted.
const OLDMANOR_SUBLEVELS: Array[String] = [
	"OldManor/OldManor_P",
	"OldManor/OldManor_Geo",
	"OldManor/OldManor_Landscape",
	"OldManor/OldManor_Gameplay",
	"OldManor/OldManor_Loot",
	"OldManor/OldManor_PickUps",
	"OldManor/OldManor_Clues",
	"OldManor/OldManor_Contracts",
	"OldManor/OldManor_SkyboxGeo",
]
## The 10 authored FTUE base sublevels (`GameData.get_ftue_sublevels()`). The
## FTUE route runs contract order 0, so `get_contract_sublevels(0)` is empty and
## the base list is the whole load.
const FTUE_SUBLEVELS: Array[String] = [
	"FTUE/FTUE_P",
	"FTUE/FTUE_Checkpoints",
	"FTUE/FTUE_AI",
	"FTUE/FTUE_Fairy",
	"FTUE/FTUE_TutorialRunner",
	"FTUE/FTUE_Building_JewelryStore",
	"FTUE/FTUE_Building_SpawnArea",
	"FTUE/FTUE_Gameplay",
	"FTUE/FTUE_Geometry",
	"FTUE/FTUE_Audio",
]
## True authored-collision coverage floor: authored simple ELEMENTS / placed
## meshes. Measured 2026-11-26 after the W10-P2 classification fix: Guildhall
## 866/952 = 0.910, OldManor 641/703 = 0.912, FTUE 477/549 = 0.869 (the min).
## Raise it when a data wave improves the ratio; never lower it without a new
## measurement and a report entry.
const MIN_AUTHORED_ELEMENT_COVERAGE := 0.868
## One representative mesh per element type for `--validate`, plus a rotated box
## so the `P·M·P` basis is exercised (not just identity rotations).
const VALIDATE_MESHES: Array[String] = [
	"/Game/Art/Environment/Urban/Walls/SM_Urban_Ext_Wall_4x6",        # box, rotation 0
	"/Game/Art/Environment/Civic/Exterior/SM_Civic_RailA_1x1",        # box (narrow core)
	"/Game/Art/Environment/Urban/Walls/SM_Urban_Ext_Wall_2x6",        # box, second sample
	"/Game/Art/Environment/Basement/Pillars/SM_PillarBasementA_12m",  # sphyl, rotation 0
	"/Game/Art/Environment/Lights/Candles/SM_CandleA",                # sphyl, small
	"/Game/Art/Environment/Civic/Interior/SM_Civic_GuildhallOfficeFloor", # convex
	"/Game/Art/Environment/Civic/Stairs/SM_Stairs_Civic_GuildhallEntrance", # convex set
	"/Game/Art/Environment/Urban/Walls/SM_Urban_ext_Door_4x6",        # convex set, door
]

var _fails: int = 0


func _init() -> void:
	call_deferred("_run")


func _fail(reason: String) -> void:
	_fails += 1
	printerr("COL_AUDIT FAIL %s" % reason)


func _run() -> void:
	await process_frame
	var req_mode: String = OS.get_environment("TAT2_COLLISION").strip_edges().to_lower()
	if req_mode != "aabb":
		req_mode = "authored"
	if DirAccess.open("res://assets/ue/Content") == null:
		printerr("COL_AUDIT FAIL assets/ue/Content missing (run the extract/import first)")
		quit(2)
		return
	var ll_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	if ll_scr == null or not ll_scr.can_instantiate():
		# A parse error in the loader returns a non-null script that cannot be
		# instantiated. Without this guard the probe used to run on with a null
		# loader, abort `_run` before `quit()` and idle forever holding the shared
		# Godot lock (W9-P1 incident: 25 min).
		printerr("COL_AUDIT FAIL level_loader.gd failed to compile (see the SCRIPT ERROR above)")
		quit(1)
		return
	var ll: Node = null
	var host: Node3D = null

	var maps: Array[Dictionary] = [
		{ "id": "guildhall", "files": GUILDHALL_SUBLEVELS },
		{ "id": "old_manor", "files": OLDMANOR_SUBLEVELS },
		{ "id": "ftue", "files": FTUE_SUBLEVELS },
	]
	var probe_t0: int = Time.get_ticks_msec()
	var min_coverage: float = 1.0
	var total_planar: int = 0
	var maps_checked: int = 0
	for map_def: Dictionary in maps:
		var map_id: String = str(map_def["id"])
		# A fresh host, loader and wall-clock deadline per map. The loader keeps a
		# per-instance mesh/shape cache whose reduction decision is keyed by ONE
		# placement count, so reusing an instance across maps would report a mesh
		# reduced by another map's count (measured: OldManor 37 instead of 35,
		# FTUE 16 instead of 20). A production process loads one mission, so a
		# fresh loader per map is also the faithful unit.
		if host != null:
			host.queue_free()
			ll.queue_free()
			await process_frame
		var sublevels: Array = map_def["files"] as Array
		var paths: Array[String] = []
		for sub: String in sublevels:
			paths.append(LEVELS_ROOT + sub + ".tatlevel.json")
		host = Node3D.new()
		root.add_child(host)
		ll = ll_scr.new() as Node
		if ll == null:
			_fail("%s: level_loader.gd did not instantiate" % map_id)
			break
		ll.set("_col_progress", true)
		root.add_child(ll)
		ll.set("_col_deadline_ms", Time.get_ticks_msec() + 45_000)
		var t0: int = Time.get_ticks_msec()
		var res: Dictionary = ll.call("load_sublevels", paths, host, null, 8, true) as Dictionary
		var load_ms: int = Time.get_ticks_msec() - t0

		var active_mode: String = str(res.get("collision_mode", ""))
		var placed_meshes: int = int(res.get("col_paths_seen", 0))
		var placed_instances: int = int(res.get("col_placed_instances", 0))
		var authored_hull: int = int(res.get("col_authored_hull", 0))
		var authored_elements: int = int(res.get("col_authored_elements", 0))
		var authored_complex: int = int(res.get("col_authored_complex", 0))
		var no_record: int = int(res.get("col_no_record", 0))
		var authored_prims: int = int(res.get("col_authored_prims", 0))
		var absent: int = int(res.get("col_absent", 0))
		var no_collision: int = int(res.get("col_no_collision", 0))
		var query_only: int = int(res.get("col_query_only", 0))
		var reduced: int = int(res.get("col_reduced", 0))
		var reduced_names: Array = res.get("col_reduced_names", []) as Array
		var planar_skipped: int = int(res.get("col_planar_skipped", 0))
		var planar_paths: Array = res.get("col_planar_paths", []) as Array
		var shapes: int = int(res.get("collision_shapes", 0))
		var bodies: int = int(res.get("collision_bodies", 0))
		var dropped: int = int(res.get("collision_dropped", 0))
		# True authored-coverage: author-simple elements only. The render trimesh
		# (complex) and the no-collision classes are not authored collision.
		var coverage: float = 0.0 if placed_meshes <= 0 else float(authored_elements) / float(placed_meshes)
		var map_ok: bool = true

		if map_id == "guildhall":
			# Legacy W9-P1 lines, unchanged apart from `load_ms` being this map's.
			_emit_legacy_guildhall(active_mode, placed_meshes, authored_hull, authored_prims,
				absent, no_collision, query_only, reduced, shapes, bodies, dropped,
				load_ms, coverage, res)

		print("COL_MAP map=%s files=%d placed_meshes=%d placed_instances=%d authored=%d elements=%d complex=%d no_record=%d absent=%d coverage=%.3f reduced=%d planar_skipped=%d drops=%d shapes=%d bodies=%d load_ms=%d" % [
			map_id, paths.size(), placed_meshes, placed_instances, authored_hull,
			authored_elements, authored_complex, no_record, absent,
			coverage, reduced, planar_skipped, dropped, shapes, bodies, load_ms])
		# Deterministic order: the draw-item loop visits paths in cell order, which
		# must not make the evidence log row order vary between runs.
		var rows: Array = reduced_names.duplicate(true)
		rows.sort_custom(func(a: Variant, b: Variant) -> bool:
			return str((a as Dictionary).get("path", "")) < str((b as Dictionary).get("path", "")))
		for row_var: Variant in rows:
			var row: Dictionary = row_var as Dictionary
			print("COL_REDUCED map=%s path=%s elements=%d instances=%d shapes=%d" % [
				map_id, str(row.get("path", "")), int(row.get("elements", 0)),
				int(row.get("instances", 0)), int(row.get("shapes", 0))])
		if not planar_paths.is_empty():
			var pnames: PackedStringArray = []
			for p_var: Variant in planar_paths:
				pnames.append(str(p_var))
			print("COL_PLANAR_LOAD map=%s skipped=%d paths=%s" % [
				map_id, planar_skipped, ",".join(pnames)])

		if active_mode != req_mode:
			_fail("%s: mode=%s but requested %s" % [map_id, active_mode, req_mode])
			map_ok = false
		if shapes <= 0:
			_fail("%s: shapes=%d (no collision emitted)" % [map_id, shapes])
			map_ok = false
		if placed_meshes <= 0:
			_fail("%s: placed_meshes=%d (no collidable path classified)" % [map_id, placed_meshes])
			map_ok = false
		if dropped > 0:
			_fail("%s: dropped=%d colliders (budget overflow; encoding must fit)" % [map_id, dropped])
			map_ok = false
		# B5-05: shape-cap pin. dropped==0 alone would still pass a map that
		# silently grew past the FTUE raised caps (40,000 building / 44,000
		# total, level_loader.gd MAX_*_FTUE) and degraded coverage by
		# truncation. FTUE measured 37,630 shapes; pin the total under the
		# raised 44,000 so growth past the cap fails loudly instead.
		if map_id == "ftue" and shapes > 44_000:
			_fail("%s: shapes=%d exceeds the FTUE raised total cap 44000 (pin; measured 37630)" % [map_id, shapes])
			map_ok = false
		if int(res.get("col_deadline_hit", 0)) > 0:
			_fail("%s: wall-clock deadline hit %d times (collider emission stopped; last path in COL_PROGRESS)" % [map_id, int(res.get("col_deadline_hit", 0))])
			map_ok = false
		if authored_hull + absent != placed_meshes:
			_fail("%s: classification does not add up: authored=%d + absent=%d != placed_meshes=%d" % [map_id, authored_hull, absent, placed_meshes])
			map_ok = false
		if authored_elements + authored_complex + no_collision != authored_hull:
			_fail("%s: class split does not add up: elements=%d + complex=%d + no_collision=%d != authored=%d" % [
				map_id, authored_elements, authored_complex, no_collision, authored_hull])
			map_ok = false
		if no_record > no_collision:
			_fail("%s: no_record=%d > no_collision=%d (no_record must be a subset)" % [
				map_id, no_record, no_collision])
			map_ok = false
		if authored_prims > authored_hull:
			_fail("%s: authored_prims=%d > authored=%d (double count: prims must be a subset)" % [map_id, authored_prims, authored_hull])
			map_ok = false
		if rows.size() != reduced:
			_fail("%s: reduced=%d but only %d reduced mesh names reported" % [map_id, reduced, rows.size()])
			map_ok = false
		if req_mode == "authored":
			if coverage < MIN_AUTHORED_ELEMENT_COVERAGE:
				_fail("%s: authored ELEMENT coverage %.3f < %.2f (elements=%d placed_meshes=%d; complex=%d no_collision=%d)" % [
					map_id, coverage, MIN_AUTHORED_ELEMENT_COVERAGE, authored_elements,
					placed_meshes, authored_complex, no_collision])
				map_ok = false
			print("COL_MAP_ASSERT map=%s coverage>=%.3f dropped==0 coverage=%.3f dropped=%d %s" % [
				map_id, MIN_AUTHORED_ELEMENT_COVERAGE, coverage, dropped, "PASS" if map_ok else "FAIL"])
		else:
			# N-P2 aabb control (#71 R4): zero authored elements, or the SKIP
			# would pass a mode-flag regression that ran the authored path.
			if authored_elements > 0:
				_fail("%s: aabb mode produced %d authored elements (want 0)" % [map_id, authored_elements])
			print("COL_MAP_ASSERT map=%s coverage>=%.3f dropped==0 coverage=%.3f dropped=%d SKIP (mode=%s)" % [
				map_id, MIN_AUTHORED_ELEMENT_COVERAGE, coverage, dropped, active_mode])
		maps_checked += 1
		min_coverage = minf(min_coverage, coverage)
		total_planar += planar_skipped

	if req_mode == "authored":
		print("COL_MAPS %s maps=%d min_coverage=%.3f dropped=0 planar_skipped=%d coverage_ppm=%d" % [
			"PASS" if _fails == 0 else "FAIL", maps_checked, min_coverage,
			total_planar, int(round(min_coverage * 1_000_000.0))])
	else:
		print("COL_MAPS SKIP mode=%s maps=%d min_coverage=%.3f dropped=0 planar_skipped=%d coverage_ppm=%d" % [
			req_mode, maps_checked, min_coverage, total_planar,
			int(round(min_coverage * 1_000_000.0))])

	# A11 missing-DB fail-closed proof runs in BOTH modes (the gate is
	# mode-independent: an empty library resolves every path to absent and
	# the loader keeps its heuristic either way).
	_check_missing_db(ll_scr)

	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--validate") and ll != null:
		_validate(ll)

	if host != null:
		host.queue_free()
	if ll != null:
		ll.queue_free()
	await process_frame
	print("COL_WALL total_ms=%d (whole probe: three map loads)" % (Time.get_ticks_msec() - probe_t0))
	quit(0 if _fails == 0 else 1)


## A11 missing-DB fail-closed proof: the shipped DATA_PATH is never redirected
## and the shared generated tree is never written. Every state is a private
## /tmp copy (absent path / empty file / corrupt file) fed through the real
## `_library_parse` gate, plus the real `resolve` + loader `_fill_authored_shape`
## fallback on an unknown UE path. Prints COL_MISSING_DB PASS; any deviation
## fails the probe exactly like a map gate.
func _check_missing_db(ll_scr: GDScript) -> void:
	var before: int = _fails
	# PID + random suffix: a same-UID actor that predicts the directory cannot
	# pre-create it (or symlink its files) to redirect the probe writes.
	var tmp_root: String = "/tmp/tat2-missing-db-%d-%08x" % [
		OS.get_process_id(),
		randi() & 0xffffffff,
	]
	if not tmp_root.begins_with("/tmp/"):
		_fail("missing-db tmp root escaped /tmp: %s" % tmp_root)
		return
	if DirAccess.make_dir_recursive_absolute(tmp_root) != OK:
		_fail("missing-db could not create %s" % tmp_root)
		return
	var empty_path: String = tmp_root + "/empty.json"
	var corrupt_path: String = tmp_root + "/corrupt.json"
	var w1: FileAccess = FileAccess.open(empty_path, FileAccess.WRITE)
	if w1 == null:
		_fail("missing-db could not write private copy %s" % empty_path)
		return
	w1.store_string("{}\n")
	w1.close()
	var w2: FileAccess = FileAccess.open(corrupt_path, FileAccess.WRITE)
	if w2 == null:
		_fail("missing-db could not write private copy %s" % corrupt_path)
		return
	w2.store_string("{oops\n")
	w2.close()
	# Absent: reading a path that was never created yields "".
	var absent_txt: String = FileAccess.get_file_as_string(
		tmp_root + "/does-not-exist.json")
	var absent_parsed: Variant = AuthoredCollision._library_parse(absent_txt)
	var empty_txt: String = FileAccess.get_file_as_string(empty_path)
	var corrupt_txt: String = FileAccess.get_file_as_string(corrupt_path)
	var empty_parsed: Variant = AuthoredCollision._library_parse(empty_txt)
	var corrupt_parsed: Variant = AuthoredCollision._library_parse(corrupt_txt)
	var states_ok: bool = absent_txt.is_empty() and absent_parsed == null \
		and corrupt_parsed == null \
		and (empty_parsed is Dictionary) \
		and ((empty_parsed as Dictionary).get("meshes", {}) as Dictionary).is_empty()
	if not states_ok:
		_fail("missing-db gate did not fail closed (absent_null=%s empty_table=%s corrupt_null=%s)" % [
			str(absent_parsed == null), str(empty_parsed), str(corrupt_parsed == null)])
	# Loader half, through the real code and the real shipped DB (read-only).
	# Two no-data branches exist and both are pinned: the Test prefix resolves
	# source "absent" and _fill_authored_shape keeps the heuristic box; an
	# ORDINARY unknown path resolves source "no_collision"/class "no_record"
	# (the state every production mesh hits when the library is empty) and the
	# fill pins an EMPTY shape set with no heuristic. DATA_PATH cannot be
	# redirected (R5 forbids a shipped path override), so the shipped DB stays
	# loaded and the no-record branch is driven by the unknown path itself.
	var loader_ok: bool = false
	var res: Dictionary = AuthoredCollision.resolve(
		"/Game/Test/ProbeAbsent_SM", 1) as Dictionary
	if str(res.get("source", "")) == "absent":
		var probe_ll: Node = null
		if ll_scr != null and ll_scr.can_instantiate():
			probe_ll = ll_scr.new() as Node
		if probe_ll == null:
			_fail("missing-db: level_loader.gd did not instantiate")
		else:
			var heur := BoxShape3D.new()
			heur.size = Vector3(1.0, 2.0, 3.0)
			var mesh := BoxMesh.new()
			mesh.size = Vector3(1.0, 2.0, 3.0)
			var out: Dictionary = { "shape": heur, "shape_offset": Vector3.ZERO }
			probe_ll.call("_fill_authored_shape", out,
				"/Game/Test/ProbeAbsent_SM", mesh)
			loader_ok = not out.has("shapes") \
				and (out.get("shape") as Shape3D) == heur
			probe_ll.free()
			if not loader_ok:
				_fail("missing-db loader dropped the heuristic (shapes=%s)" % [
					str(out.has("shapes"))])
	else:
		_fail("missing-db resolve is not source=absent (got %s)" % [
			str(res.get("source", ""))])
	# Ordinary-path branch (production shape of a missing DB): no record, no
	# Test prefix. Must resolve no_collision/no_record with an EMPTY shape
	# set and no heuristic — never invented collision.
	var res_ord: Dictionary = AuthoredCollision.resolve(
		"/Game/Props/NoRecord_Ordinary_SM", 1) as Dictionary
	if str(res_ord.get("source", "")) != "no_collision" \
			or str(res_ord.get("class", "")) != "no_record":
		_fail("missing-db ordinary path did not resolve no_collision/no_record (got %s/%s)" % [
			str(res_ord.get("source", "")), str(res_ord.get("class", ""))])
	else:
		var probe_ll2: Node = null
		if ll_scr != null and ll_scr.can_instantiate():
			probe_ll2 = ll_scr.new() as Node
		if probe_ll2 == null:
			_fail("missing-db: level_loader.gd did not instantiate (ordinary path)")
		else:
			var box2 := BoxShape3D.new()
			box2.size = Vector3(1.0, 2.0, 3.0)
			var mesh2 := BoxMesh.new()
			mesh2.size = Vector3(1.0, 2.0, 3.0)
			var out2: Dictionary = { "shape": box2, "shape_offset": Vector3.ZERO }
			probe_ll2.call("_fill_authored_shape", out2,
				"/Game/Props/NoRecord_Ordinary_SM", mesh2)
			var ord_empty: bool = out2.has("shapes") \
				and (out2.get("shapes") as Array).is_empty() \
				and out2.get("shape") == null
			probe_ll2.free()
			if not ord_empty:
				_fail("missing-db ordinary path did not pin empty shapes (shapes=%s shape=%s)" % [
					str(out2.has("shapes")), str(out2.get("shape"))])
	# Private-copy hygiene: everything lived under /tmp and is removed; the
	# shared res:// tree was only ever read.
	DirAccess.remove_absolute(empty_path)
	DirAccess.remove_absolute(corrupt_path)
	DirAccess.remove_absolute(tmp_root)
	if FileAccess.file_exists(empty_path) or FileAccess.file_exists(corrupt_path):
		_fail("missing-db private copies were not removed from %s" % tmp_root)
	if _fails == before:
		print("COL_MISSING_DB PASS absent=null empty=table corrupt=null")
		print("COL_MISSING_DB resolve=absent heuristic=kept tmp=%s" % tmp_root)
		print("COL_MISSING_DB ordinary=no_collision/no_record shapes=empty")


## The W9-P1 Guildhall lines, kept byte-for-byte compatible so
## `build/qa/w9_collision_ab.sh` and the W9 logs stay comparable. `coverage` here
## is the historical (non-absent / placed) ratio; the true authored-element
## coverage is printed as the trailing `element_coverage` field and is the
## number the per-map gate uses.
func _emit_legacy_guildhall(active_mode: String, placed_meshes_seen: int,
		authored_hull: int, authored_prims: int, absent: int, no_collision: int,
		query_only: int, reduced: int, shapes: int, bodies: int, dropped: int,
		load_ms: int, coverage: float, res: Dictionary) -> void:
	var placed_meshes: int = authored_hull + absent
	print("COL_AUDIT mode=%s placed_meshes=%d placed_meshes_seen=%d placed_instances=%d authored_hull=%d authored_prims=%d absent=%d no_collision=%d query_only=%d reduced=%d shapes=%d bodies=%d dropped=%d load_ms=%d coverage=%.3f fps_pose=n/a" % [
		active_mode, placed_meshes, placed_meshes_seen, int(res.get("col_placed_instances", 0)),
		authored_hull, authored_prims, absent, no_collision, query_only, reduced,
		shapes, bodies, dropped, load_ms,
		0.0 if placed_meshes <= 0 else float(authored_hull) / float(placed_meshes)])
	# Independent diagnostic numbers (not part of the gate line): the payload
	# census and the load-set denominators, so a silent data regression shows up.
	var st: Dictionary = AuthoredCollision.stats() as Dictionary
	print("COL_DETAIL payload_meshes=%d payload_elements=%d payload_convex=%d payload_load_ms=%d authored_instances=%d authored_shape_demand=%d heuristic_shapes=%d mode_requested=%s elements_on_placed=%d convex_on_placed=%d complex_default_paths=%d no_record_paths=%d payload_no_simple=%d placed_paths_payload=%d scale_baked_shapes=%d" % [
		int(st.get("meshes", -1)), int(st.get("elements", -1)), int(st.get("convex", -1)),
		int(st.get("load_ms", -1)), int(res.get("col_authored_instances", 0)),
		int(res.get("col_authored_shapes", 0)), int(res.get("col_heuristic_shapes", 0)),
		active_mode, int(res.get("col_elements", 0)), int(res.get("col_convex", 0)),
		int(res.get("col_complex_default", 0)), int(res.get("col_no_record", 0)),
		int(st.get("no_simple", -1)), int(res.get("col_path_counts", 0)), int(res.get("col_scale_baked", 0))])
	if active_mode == "authored" and placed_meshes_seen > 0:
		print("COL_ASSERT coverage=%.3f (%d/%d) prims_subset=%s classification=%d+%d==%d mode=%s dropped=%d element_coverage=%.3f" % [
			0.0 if placed_meshes <= 0 else float(authored_hull) / float(placed_meshes),
			authored_hull, placed_meshes_seen, str(authored_prims <= authored_hull),
			authored_hull, absent, placed_meshes_seen, active_mode, dropped, coverage])


## Authored-vs-render AABB check (lead's mandatory validation): the authored
## shape's world AABB in mesh space must sit within a few cm of the imported
## GLB's mesh AABB, per element type. Prints one line per mesh; never gates.
func _validate(ll: Node) -> void:
	for ue_path: String in VALIDATE_MESHES:
		var info: Dictionary = ll.call("_get_mesh_and_shape", ue_path) as Dictionary
		var mesh: Mesh = info.get("mesh") as Mesh
		if mesh == null:
			print("COL_VALIDATE %s mesh=<missing>" % ue_path.get_file())
			continue
		var mesh_aabb: AABB = mesh.get_aabb()
		var shapes: Array = info.get("shapes", []) as Array
		var offsets: Array = info.get("shape_offsets", []) as Array
		if shapes.is_empty() and info.get("shape") is Shape3D:
			shapes = [info.get("shape")]
			offsets = [Transform3D(Basis(), info.get("shape_offset", Vector3.ZERO))]
		var authored := AABB()
		var first: bool = true
		for s: int in range(shapes.size()):
			var sh: Shape3D = shapes[s] as Shape3D
			if sh == null:
				continue
			var off: Transform3D = (offsets[s] as Transform3D) if s < offsets.size() else Transform3D.IDENTITY
			for box: AABB in _shape_aabbs(sh, off):
				if first:
					authored = box
					first = false
				else:
					authored = authored.merge(box)
		var err: Vector3 = Vector3(
			absf(authored.position.x - mesh_aabb.position.x) + absf((authored.position.x + authored.size.x) - (mesh_aabb.position.x + mesh_aabb.size.x)),
			absf(authored.position.y - mesh_aabb.position.y) + absf((authored.position.y + authored.size.y) - (mesh_aabb.position.y + mesh_aabb.size.y)),
			absf(authored.position.z - mesh_aabb.position.z) + absf((authored.position.z + authored.size.z) - (mesh_aabb.position.z + mesh_aabb.size.z)))
		print("COL_VALIDATE %-58s shapes=%2d authored_aabb=%s mesh_aabb=%s max_axis_err_m=%.3f" % [
			ue_path.get_file(), shapes.size(), str(authored), str(mesh_aabb), maxf(err.x, maxf(err.y, err.z))])


## Mesh-space AABBs of one shape at one element offset. The local AABB corners
## are transformed, so a rotated element is bounded correctly (never the raw
## `aabb_min/max` of the producer, which is pre-transform).
func _shape_aabbs(sh: Shape3D, off: Transform3D) -> Array[AABB]:
	var out: Array[AABB] = []
	var mn := Vector3.ZERO
	var mx := Vector3.ZERO
	if sh is BoxShape3D:
		var h: Vector3 = (sh as BoxShape3D).size * 0.5
		mn = -h
		mx = h
	elif sh is SphereShape3D:
		var r: float = (sh as SphereShape3D).radius
		mn = Vector3(-r, -r, -r)
		mx = Vector3(r, r, r)
	elif sh is CapsuleShape3D:
		var cs: CapsuleShape3D = sh as CapsuleShape3D
		mn = Vector3(-cs.radius, -cs.height * 0.5, -cs.radius)
		mx = Vector3(cs.radius, cs.height * 0.5, cs.radius)
	elif sh is ConvexPolygonShape3D:
		var pts: PackedVector3Array = (sh as ConvexPolygonShape3D).points
		if pts.is_empty():
			return out
		mn = pts[0]
		mx = pts[0]
		for p: Vector3 in pts:
			mn = mn.min(p)
			mx = mx.max(p)
	elif sh is ConcavePolygonShape3D:
		var faces: PackedVector3Array = (sh as ConcavePolygonShape3D).get_faces()
		if faces.is_empty():
			return out
		mn = faces[0]
		mx = faces[0]
		for p2: Vector3 in faces:
			mn = mn.min(p2)
			mx = mx.max(p2)
	else:
		return out
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i: int in range(8):
		var c := Vector3(
			mx.x if (i & 1) != 0 else mn.x,
			mx.y if (i & 2) != 0 else mn.y,
			mx.z if (i & 4) != 0 else mn.z)
		var w: Vector3 = off * c
		lo = lo.min(w)
		hi = hi.max(w)
	out.append(AABB(lo, hi - lo))
	return out
