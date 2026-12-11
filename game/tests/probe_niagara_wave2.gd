extends SceneTree
## Wave 2 focused probe: H-H01 (Niagara placement basis) + H-H02 loader part
## (event-gated placements retained and switched off through the culler).
##
## It walks the shipped extraction, spawns every authored placement once, and
## checks:
##   * all 3,695 placements are retained across 37 systems (the old 1,048/16
##     census encoded dropping the event-gated set);
##   * the 1,048 authored-active placements across 16 systems start on and the
##     2,647 event-gated placements across 21 systems start switched off, via
##     the culler's own `is_system_active` state;
##   * a real rotated placement's logged transform rebuilds the authored basis
##     column-major (`_record_basis`), not its transpose.
##
## Run:
##   tools/godot --headless --path game --script res://tests/probe_niagara_wave2.gd

const LOADER_SCRIPT := "res://src/core/level_loader.gd"
const EXPECTED_AUTHORED: int = 3695
const EXPECTED_ACTIVE_INSTANCES: int = 1048
const EXPECTED_EVENT_GATED_INSTANCES: int = 2647
const EXPECTED_SYSTEMS: int = 37
const EXPECTED_INACTIVE_SYSTEMS: int = 21

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _json_files(dir: String, out: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var n: String = da.get_next()
	while n != "":
		var full: String = dir.path_join(n)
		if da.current_is_dir():
			_json_files(full, out)
		elif n.ends_with(".tatlevel.json"):
			out.append(full)
		n = da.get_next()
	da.list_dir_end()


func _record_basis_matches(ll: Node, record: Dictionary, log: Array) -> bool:
	var b: Array = record.get("basis", []) as Array
	var expected: Basis = ll.call("_record_basis", b) as Basis
	var asset_name: String = str(record.get("asset", "")).get_file()
	var pos: Array = record.get("pos", [0.0, 0.0, 0.0]) as Array
	var want_pos := Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	for e_v: Variant in log:
		var e: Dictionary = e_v as Dictionary
		if str(e.get("a", "")) != asset_name:
			continue
		var got_pos: Vector3 = e.get("p", Vector3.ZERO) as Vector3
		if got_pos.distance_to(want_pos) > 0.0001:
			continue
		# The loader logs the pre-scale placement basis (`b`), so the check is
		# independent of the per-placement size applied afterwards.
		var got: Basis = e.get("b", Transform3D.IDENTITY.basis) as Basis
		var ok: bool = got.is_equal_approx(expected)
		if not ok:
			print("NIAGARA_WAVE2_BASIS asset=", asset_name, " pos=", want_pos,
				" authored=", b, " expected=", expected, " got=", got)
		return ok
	return false


func _run() -> void:
	await process_frame
	var files: Array[String] = []
	_json_files("res://data/generated/levels", files)
	var records: Array = []
	for f: String in files:
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
		if doc is Dictionary:
			for n_v: Variant in ((doc as Dictionary).get("niagara", []) as Array):
				if n_v is Dictionary:
					records.append(n_v)
	var host := Node3D.new()
	host.name = "NiagaraWave2Host"
	root.add_child(host)
	var ll_script: GDScript = load(LOADER_SCRIPT) as GDScript
	var ll: Node = ll_script.new() as Node
	root.add_child(ll)
	var ctx: Dictionary = { "parent": host, "niagara_log": true }
	ll.call("_spawn_level_niagara", { "niagara": records }, ctx)

	var spawned: int = int(ctx.get("niagara_spawned", -1))
	var systems: int = int(ctx.get("niagara_systems", -1))
	var active_instances: int = int(ctx.get("niagara_active_instances", -1))
	var gated_instances: int = int(ctx.get("niagara_event_gated_instances", -1))
	var inactive_systems: Array = ctx.get("niagara_inactive_systems", []) as Array
	var skipped: int = int(ctx.get("niagara_inactive_skipped", -1))
	print("NIAGARA_WAVE2 authored=", records.size(), " retained=", spawned,
		" active_instances=", active_instances, " event_gated_instances=", gated_instances,
		" systems=", systems, " inactive_systems=", inactive_systems.size(), " skipped=", skipped)

	_check(records.size() == EXPECTED_AUTHORED,
		"authored placements = %d" % EXPECTED_AUTHORED,
		"authored placements %d != %d" % [records.size(), EXPECTED_AUTHORED])
	_check(spawned == EXPECTED_AUTHORED,
		"all %d authored placements are retained (H-H02)" % EXPECTED_AUTHORED,
		"retained %d != %d" % [spawned, EXPECTED_AUTHORED])
	_check(active_instances == EXPECTED_ACTIVE_INSTANCES,
		"authored-active instances = %d" % EXPECTED_ACTIVE_INSTANCES,
		"active instances %d != %d" % [active_instances, EXPECTED_ACTIVE_INSTANCES])
	_check(gated_instances == EXPECTED_EVENT_GATED_INSTANCES,
		"event-gated instances = %d" % EXPECTED_EVENT_GATED_INSTANCES,
		"event-gated instances %d != %d" % [gated_instances, EXPECTED_EVENT_GATED_INSTANCES])
	_check(systems == EXPECTED_SYSTEMS,
		"placed systems = %d" % EXPECTED_SYSTEMS,
		"systems %d != %d" % [systems, EXPECTED_SYSTEMS])
	_check(inactive_systems.size() == EXPECTED_INACTIVE_SYSTEMS,
		"switched-off systems = %d" % EXPECTED_INACTIVE_SYSTEMS,
		"inactive systems %d != %d" % [inactive_systems.size(), EXPECTED_INACTIVE_SYSTEMS])
	_check(skipped == 0, "no placement is dropped as malformed", "malformed skipped=%d" % skipped)

	var culler: Node3D = ctx.get("niagara_culler", null) as Node3D
	_check(culler != null, "no Niagara culler", "no Niagara culler installed")
	if culler != null:
		_check(not bool(culler.call("is_system_active", "NS_SecurityEye_Alerted")),
			"event-gated system starts switched off through the culler",
			"event-gated system NS_SecurityEye_Alerted is active")
		_check(not bool(culler.call("is_system_active", "NS_GooPipe_Enabled")),
			"event-gated GooPipe system starts switched off",
			"event-gated system NS_GooPipe_Enabled is active")
		_check(bool(culler.call("is_system_active", "NS_Candelabras_Flame")),
			"authored-active system starts on",
			"authored-active system NS_Candelabras_Flame is off")
		var log: Array = ctx.get("niagara_instance_log", []) as Array
		var rotated_checked: bool = false
		var rotated_ok: bool = true
		for r_v: Variant in records:
			if not (r_v is Dictionary):
				continue
			var rec: Dictionary = r_v as Dictionary
			var b_v: Variant = rec.get("basis", [])
			if not (b_v is Array) or (b_v as Array).size() != 9:
				continue
			var b: Array = b_v as Array
			var is_identity: bool = true
			for i: int in range(9):
				var want: float = 1.0 if (i == 0 or i == 4 or i == 8) else 0.0
				if absf(float(b[i]) - want) > 0.0001:
					is_identity = false
					break
			if is_identity:
				continue
			var probe_basis: Basis = ll.call("_record_basis", b) as Basis
			# Pick a pure rotation (det ~ +1): a mirrored/scaled record cannot be
			# compared to its orthonormalized rotation without sign ambiguity.
			if absf(probe_basis.determinant() - 1.0) > 0.001:
				continue
			rotated_checked = true
			rotated_ok = _record_basis_matches(ll, rec, log)
			break
		_check(rotated_checked, "a real rotated placement was exercised",
			"no rotated placement found in the extraction")
		_check(rotated_ok, "rotated placements rebuild the authored basis column-major (H-H01)",
			"a rotated placement's logged basis is not the authored column-major basis")

	print("NIAGARA_WAVE2 ", "PASS" if fails == 0 else "FAIL", " checks=", checks, " fails=", fails)
	ll.queue_free()
	host.queue_free()
	await process_frame
	quit(0 if fails == 0 else 1)
