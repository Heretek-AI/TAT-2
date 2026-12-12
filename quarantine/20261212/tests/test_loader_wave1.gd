extends SceneTree
## Wave 1 loader regression suite (H-C01 + issue #341 item 4).
##
## H-C01: `TAT2_PARITY_ONLY=1` must filter expansion meshes on the FIRST map
## load. The bug was that `load_sublevels` / `load_sublevels_async` parsed the
## sublevels BEFORE `_new_build_ctx` resolved `_parity_only`, so the first load
## always saw `false`. This suite drives a synthetic `.tatlevel.json` through
## both entry points (the flag-off control is checked too, so the assertion
## cannot pass vacuously) and asserts the skip counter — a full real map load
## would exceed the run_tests child-suite timeout.
##
## #341 item 4: a parent freed while `load_sublevels_async` awaits
## `process_frame` must abort cleanly at the SAME stage, before the next
## parent use/build, on every async yield point (parse, lights, terrain, draw).
## The probe frees the parent from a `process_frame` callback connected before
## the loader starts, so it dies exactly while the loader is suspended.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_loader_wave1.gd

const LOADER_SCRIPT := "res://src/core/level_loader.gd"
const BASIS_IDENTITY: Array = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _write_level(level_name: String, payload: Dictionary) -> String:
	var path: String = "user://%s.tatlevel.json" % level_name
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(payload))
	f.close()
	return path


func _mesh(mp: String, extra: Dictionary = {}) -> Dictionary:
	var rec: Dictionary = {
		"mesh": mp,
		"pos": [0.0, 0.0, 0.0],
		"basis": BASIS_IDENTITY.duplicate(),
		"scale": [1.0, 1.0, 1.0],
	}
	rec.merge(extra)
	return rec


func _delete_level(path: String) -> void:
	if path != "" and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _run() -> void:
	await process_frame
	var holder: Node3D = Node3D.new()
	holder.name = "Wave1LoaderHolder"
	root.add_child(holder)
	var loader_scr: GDScript = load(LOADER_SCRIPT) as GDScript
	_check(loader_scr != null, "level_loader.gd loads", "level_loader.gd failed to load")
	if loader_scr == null:
		print("LOADER_WAVE1_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	OS.set_environment("TAT2_PARITY_ONLY", "0")
	var expansion_path: String = _write_level("wave1_expansion_mesh", {
		"meshes": [_mesh("/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall", {
			"content_rule": "wave1-expansion",
			"content_parity_class": "tat2_expansion",
		})],
	})
	_check(expansion_path != "" and FileAccess.file_exists(expansion_path),
		"synthetic parity level written", "could not write the synthetic parity level")
	if expansion_path != "":
		await _check_parity_first_parse(loader_scr, expansion_path, holder)
	_delete_level(expansion_path)
	await _check_async_parent_aborts(loader_scr)
	OS.set_environment("TAT2_PARITY_ONLY", "0")
	holder.free()
	print("LOADER_WAVE1_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


## H-C01: the first parse of each load path must see the flag. Also checks the
## flag-off control so a mesh that is skipped for an unrelated reason (unknown
## rule, missing record) can never make the assertion pass vacuously.
func _check_parity_first_parse(
	loader_scr: GDScript,
	expansion_path: String,
	holder: Node3D,
) -> void:
	OS.set_environment("TAT2_PARITY_ONLY", "0")
	var off_loader: Node = loader_scr.new()
	var off_paths: Array[String] = [expansion_path]
	var off_v: Variant = off_loader.call("load_sublevels", off_paths, holder, null, 96, false)
	var off_res: Dictionary = off_v as Dictionary
	_check(int(off_res.get("authored_meshes", 0)) == 1,
		"flag-off control parses the authored expansion mesh (1)",
		"flag-off control did not parse the mesh: authored=%d" % int(off_res.get("authored_meshes", 0)))
	_check(int(off_res.get("parity_skipped_expansion_meshes", 0)) == 0,
		"flag off keeps the expansion mesh (0 skipped)",
		"flag off skipped %d mesh(es)" % int(off_res.get("parity_skipped_expansion_meshes", 0)))
	_check(not bool(off_res.get("parity_only", true)),
		"flag off reports parity_only=false",
		"flag off reported parity_only=true")
	off_loader.free()

	OS.set_environment("TAT2_PARITY_ONLY", "1")
	var sync_loader: Node = loader_scr.new()
	var sync_paths: Array[String] = [expansion_path]
	var sync_v: Variant = sync_loader.call("load_sublevels", sync_paths, holder, null, 96, false)
	var sync_res: Dictionary = sync_v as Dictionary
	_check(int(sync_res.get("authored_meshes", 0)) == 1,
		"parity-only first sync parse still counts the authored mesh (1)",
		"parity-only first sync parse counted %d authored mesh(es)" % int(sync_res.get("authored_meshes", 0)))
	_check(int(sync_res.get("parity_skipped_expansion_meshes", 0)) == 1,
		"parity-only filters the expansion mesh on the FIRST sync parse (H-C01)",
		"first sync parse saw the flag too late: skipped=%d (expected 1)" % int(sync_res.get("parity_skipped_expansion_meshes", 0)))
	_check(bool(sync_res.get("parity_only", false)),
		"sync load resolves parity_only=true",
		"sync load reported parity_only=false")
	sync_loader.free()

	var async_loader: Node = loader_scr.new()
	var async_paths: Array[String] = [expansion_path]
	var async_v: Variant = await async_loader.call(
		"load_sublevels_async",
		async_paths,
		holder,
		null,
		96,
		false,
	)
	var async_res: Dictionary = async_v as Dictionary
	_check(int(async_res.get("parity_skipped_expansion_meshes", 0)) == 1,
		"parity-only filters the expansion mesh on the FIRST async parse (H-C01)",
		"first async parse saw the flag too late: skipped=%d (expected 1)" % int(async_res.get("parity_skipped_expansion_meshes", 0)))
	_check(bool(async_res.get("parity_only", false)),
		"async load resolves parity_only=true",
		"async load reported parity_only=false")
	_check(int(async_res.get("parity_skipped_expansion_meshes", -1)) == int(sync_res.get("parity_skipped_expansion_meshes", -2)),
		"sync and async parity filtering agree",
		"sync/async parity mismatch: sync=%d async=%d" % [
			int(sync_res.get("parity_skipped_expansion_meshes", -1)),
			int(async_res.get("parity_skipped_expansion_meshes", -2)),
		])
	async_loader.free()


## #341 item 4: free the parent while the loader is suspended at each async
## yield point and assert the post-await re-check aborts at that stage.
func _check_async_parent_aborts(loader_scr: GDScript) -> void:
	OS.set_environment("TAT2_PARITY_ONLY", "0")
	var cases: Array[Dictionary] = [
		# free_at counts process_frame emissions before the parent is freed.
		# The killer is connected BEFORE the loader starts, so it runs first on
		# the frame the loader's continuation would resume.
		{ "stage": "parse", "free_at": 1, "payload": {} },
		{"stage": "lights", "free_at": 2, "payload": {
			"lights": [{ "type": "PointLight", "intensity": 10.0, "pos": [0.0, 2.0, 0.0], "visible": true }],
		}},
		{"stage": "terrain", "free_at": 2, "payload": {
			"landscapes": [{ "heightmap": "" }],
		}},
		{"stage": "draw", "free_at": 2, "payload": {
			"meshes": [_mesh("/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall")],
		}},
	]
	for probe_case: Dictionary in cases:
		var stage: String = str(probe_case.get("stage", ""))
		var level_path: String = _write_level(
			"wave1_abort_" + stage,
			probe_case.get("payload", {}) as Dictionary,
		)
		if level_path == "":
			_check(
				false,
				"%s: synthetic level written" % stage,
				"%s: could not write synthetic level" % stage,
			)
			continue
		var parent: Node3D = Node3D.new()
		parent.name = "AbortParent_" + stage
		root.add_child(parent)
		var loader: Node = loader_scr.new()
		var free_at: int = int(probe_case.get("free_at", 1))
		var frames: Dictionary = { "n": 0 }
		var killer: Callable = func() -> void:
			frames["n"] = int(frames["n"]) + 1
			if int(frames["n"]) >= free_at and is_instance_valid(parent):
				parent.free()
		process_frame.connect(killer)
		var paths: Array[String] = [level_path]
		var res_v: Variant = await loader.call(
			"load_sublevels_async",
			paths,
			parent,
			null,
			96,
			false,
		)
		var res: Dictionary = res_v as Dictionary
		if process_frame.is_connected(killer):
			process_frame.disconnect(killer)
		_check(not is_instance_valid(parent),
			"%s: probe freed the parent mid-await" % stage,
			"%s: probe failed to free the parent" % stage)
		_check(str(loader.get("_async_abort_stage")) == stage,
			"%s: async load aborts cleanly when the parent is freed during the await (#341 item 4)" % stage,
			"%s: abort stage was '%s', expected '%s'" % [
				stage,
				str(loader.get("_async_abort_stage")),
				stage,
			])
		_check(not res.has("parity_only"),
			"%s: aborted load returns the partial accumulator (never finalizes)" % stage,
			"%s: aborted load still finalized: keys=%s" % [stage, str(res.keys())])
		if is_instance_valid(parent):
			parent.free()
		loader.free()
		_delete_level(level_path)
	# A parent that stays valid must finish, proving the re-checks do not abort
	# a healthy load (no false positive).
	var ok_path: String = _write_level(
		"wave1_abort_control",
		{ "meshes": [_mesh("/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall")] },
	)
	if ok_path != "":
		var ok_parent: Node3D = Node3D.new()
		ok_parent.name = "AbortControlParent"
		root.add_child(ok_parent)
		var ok_loader: Node = loader_scr.new()
		var ok_paths: Array[String] = [ok_path]
		var ok_v: Variant = await ok_loader.call(
			"load_sublevels_async",
			ok_paths,
			ok_parent,
			null,
			96,
			false,
		)
		var ok_res: Dictionary = ok_v as Dictionary
		_check(str(ok_loader.get("_async_abort_stage")) == "" and ok_res.has("parity_only"),
			"a valid parent lets the async load finalize normally",
			"valid-parent async load did not finalize: stage='%s' keys=%s" % [
				str(ok_loader.get("_async_abort_stage")),
				str(ok_res.keys()),
			])
		ok_loader.free()
		ok_parent.free()
		_delete_level(ok_path)
