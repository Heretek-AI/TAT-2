extends SceneTree
## #279: the Niagara `light` renderer kind is honoured as a BUDGETED light.
##
## Before this, `RENDERER_FALLBACK["light"]` said "no node spawned" and the loader
## counted the placement as a fallback. That left 16 authored systems - 156
## placements in real levels - with their light emitter silently dropped.
##
## The contract this probe pins:
##   1. ONE OmniLight3D per SYSTEM, not per placement (a system with 96
##      placements must add one light, not 96).
##   2. Never budget-exempt: the level light planner publishes its applied cap,
##      and a placement that does not fit is counted
##      (`niagara_light_budget_skipped`), never silently added.
##   3. A system the cook left off stays dark until its device activates it
##      (`niagara_light_inactive_skipped`), so the map is not lit by VFX that
##      are supposed to be dormant.
##   4. The emitted light carries the authored tint and the documented
##      PORT_DECISION energy/range.
##
## Run: tools/godot --headless --path game --script res://tests/probe_niagara_light_279.gd

const LOADER_PATH := "res://src/core/level_loader.gd"
const LEVELS_DIR := "res://data/generated/levels"
## Placed light systems from systems.json: Train_SparksEngine is authored ON,
## NoiseAlarm_TargetEffect is in EVENT_GATED_SYSTEMS (authored OFF).
const ACTIVE_LIGHT_ASSET := "/Game/Art/Effects/Trains/NS_Train_SparksEngine"
const DORMANT_LIGHT_ASSET := "/Game/Art/Effects/NoiseAlarm/NS_NoiseAlarm_TargetEffect"

var fails: int = 0
var checks: int = 0
var loader_scr: GDScript = null
var loader: Node = null


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	loader_scr = load(LOADER_PATH) as GDScript
	_check(loader_scr != null, "level_loader loads", "loader failed to load")
	if loader_scr == null:
		_finish()
		return
	loader = loader_scr.new() as Node
	root.add_child(loader)
	await process_frame

	var constants: Dictionary = loader_scr.get_script_constant_map()
	var energy: float = float(constants.get("NIAGARA_LIGHT_ENERGY", -1.0))
	var light_range: float = float(constants.get("NIAGARA_LIGHT_RANGE_M", -1.0))
	_check(energy > 0.0 and light_range > 0.0,
		"documented PORT_DECISION energy/range exist (energy=%.2f range=%.2fm)" % [
			energy,
			light_range,
		],
		"missing NIAGARA_LIGHT_ENERGY / NIAGARA_LIGHT_RANGE_M")
	var mobile_profile: GDScript = constants.get("MobileProfile") as GDScript
	var niagara_library: GDScript = constants.get("NiagaraLibrary") as GDScript
	_check(mobile_profile != null and niagara_library != null,
		"loader constant map exposes MobileProfile + NiagaraLibrary", "constant map missing a script")
	if mobile_profile == null or niagara_library == null:
		_finish()
		return
	var cap: int = int(mobile_profile.get("DESKTOP_MAX_LIGHTS"))
	_check(cap == 193, "desktop light budget is the #91 owner-raised cap (193)", "budget=%d" % cap)

	# --- 1. one light per SYSTEM, not per placement ---------------------------
	var host := Node3D.new()
	host.name = "LightHost"
	root.add_child(host)
	var three_same: Array = []
	for i: int in range(3):
		three_same.append(_record(ACTIVE_LIGHT_ASSET, Vector3(float(i) * 2.0, 1.0, 0.0)))
	var ctx1: Dictionary = { "light_count": 0, "light_budget_applied": cap }
	loader.call("_spawn_level_niagara", { "niagara": three_same }, _with_parent(ctx1, host))
	await process_frame
	var lights1: Array = _lights(host)
	print("NIAGARA_LIGHT per_system placements=3 lights=%d" % lights1.size())
	_check(lights1.size() == 1,
		"3 placements of one system emit exactly 1 light", "lights=%d (want 1)" % lights1.size())
	_check(int(ctx1.get("niagara_light_count", -1)) == 1,
		"niagara_light_count reports 1", "count=%s" % str(ctx1.get("niagara_light_count")))
	if lights1.size() == 1:
		var l0: OmniLight3D = lights1[0] as OmniLight3D
		_check(is_equal_approx(l0.light_energy, energy) and is_equal_approx(l0.omni_range, light_range),
			"light uses the documented energy/range stand-ins",
			"energy=%f range=%f" % [l0.light_energy, l0.omni_range])
		_check(l0.shadow_enabled == false, "VFX light casts no shadow (cost stays inside budget)")
		_check(l0.light_color.a > 0.0, "light carries an authored/material tint with alpha")
	host.queue_free()
	await process_frame

	# --- 2. budget: a full level budget leaves no headroom --------------------
	var host2 := Node3D.new()
	root.add_child(host2)
	var ctx2: Dictionary = { "light_count": cap, "light_budget_applied": cap }
	loader.call("_spawn_level_niagara", { "niagara": [_record(ACTIVE_LIGHT_ASSET, Vector3.ZERO)] },
		_with_parent(ctx2, host2))
	await process_frame
	var lights2: Array = _lights(host2)
	print("NIAGARA_LIGHT budget_full light_count=%d lights=%d skipped=%s" % [
		cap, lights2.size(), str(ctx2.get("niagara_light_budget_skipped", 0))])
	_check(lights2.is_empty(), "a full light budget adds NO Niagara light",
		"lights=%d at cap - the cap was breached" % lights2.size())
	_check(int(ctx2.get("niagara_light_budget_skipped", 0)) == 1,
		"the budget refusal is counted, not silent",
		"skipped=%s" % str(ctx2.get("niagara_light_budget_skipped")))
	host2.queue_free()
	await process_frame

	# --- 3. dormant authored system stays dark --------------------------------
	var host3 := Node3D.new()
	root.add_child(host3)
	var ctx3: Dictionary = { "light_count": 0, "light_budget_applied": cap }
	loader.call("_spawn_level_niagara", { "niagara": [_record(DORMANT_LIGHT_ASSET, Vector3.ZERO)] },
		_with_parent(ctx3, host3))
	await process_frame
	var lights3: Array = _lights(host3)
	print("NIAGARA_LIGHT dormant lights=%d inactive_skipped=%s" % [
		lights3.size(), str(ctx3.get("niagara_light_inactive_skipped", 0))])
	_check(lights3.is_empty(), "an authored-OFF system emits no light",
		"lights=%d for an event-gated system" % lights3.size())
	_check(int(ctx3.get("niagara_light_inactive_skipped", 0)) == 1,
		"the dormant refusal is counted",
		"inactive_skipped=%s" % str(ctx3.get("niagara_light_inactive_skipped")))
	host3.queue_free()
	await process_frame

	# --- 4. real data: every placed light system is honoured or counted -------
	var files: Array[String] = []
	_json_files(LEVELS_DIR, files)
	var records: Array = []
	for f: String in files:
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
		if doc is Dictionary:
			for n: Variant in ((doc as Dictionary).get("niagara", []) as Array):
				if n is Dictionary:
					records.append(n)
	var host4 := Node3D.new()
	root.add_child(host4)
	var ctx4: Dictionary = { "light_count": 0, "light_budget_applied": cap }
	loader.call("_spawn_level_niagara", { "niagara": records }, _with_parent(ctx4, host4))
	await process_frame
	var lights4: Array = _lights(host4)
	var spawned4: int = int(ctx4.get("niagara_light_count", -1))
	var skipped_budget: int = int(ctx4.get("niagara_light_budget_skipped", 0))
	var skipped_inactive: int = int(ctx4.get("niagara_light_inactive_skipped", 0))
	# Distinct placed systems that carry the `light` kind.
	var distinct: Dictionary = {}
	for r_v: Variant in records:
		var asset: String = str((r_v as Dictionary).get("asset", ""))
		if asset == "":
			continue
		var kinds: Variant = niagara_library.call("info", asset).get("renderer_kinds", []) as Array
		if kinds.has("light"):
			distinct[asset] = true
	print("NIAGARA_LIGHT census records=%d distinct_light_systems=%d lights=%d budget_skipped=%d inactive_skipped=%d" % [
		records.size(), distinct.size(), lights4.size(), skipped_budget, skipped_inactive])
	_check(lights4.size() == spawned4 and lights4.size() == int(ctx4.get("niagara_light_count", -1)),
		"live light nodes match the reported count",
		"nodes=%d reported=%d" % [lights4.size(), spawned4])
	_check(lights4.size() + skipped_budget + skipped_inactive == distinct.size(),
		"every distinct placed light system is honoured or counted (%d = %d + %d + %d)" % [
			distinct.size(), lights4.size(), skipped_budget, skipped_inactive],
		"accounting mismatch: lights=%d budget=%d inactive=%d distinct=%d" % [
			lights4.size(), skipped_budget, skipped_inactive, distinct.size()])
	_check(lights4.size() <= cap, "spawned lights stay inside the 160 budget",
		"lights=%d exceeds %d" % [lights4.size(), cap])
	host4.queue_free()
	loader.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("NIAGARA_LIGHT_279_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _record(asset: String, at: Vector3) -> Dictionary:
	return {
		"asset": asset,
		"pos": [at.x, at.y, at.z],
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"scale": [1.0, 1.0, 1.0],
	}


func _with_parent(ctx: Dictionary, host: Node3D) -> Dictionary:
	ctx["parent"] = host
	return ctx


func _lights(host: Node3D) -> Array:
	var out: Array = []
	for c: Node in host.get_children():
		if c is OmniLight3D and str(c.name).begins_with("NiagaraLight_"):
			out.append(c)
	return out


func _json_files(dir: String, out: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir)
	if da == null:
		return
	da.list_dir_begin()
	var name: String = da.get_next()
	while name != "":
		var full: String = dir.path_join(name)
		if da.current_is_dir():
			_json_files(full, out)
		elif name.ends_with(".tatlevel.json"):
			out.append(full)
		name = da.get_next()
	da.list_dir_end()
