extends SceneTree
## W1-C diagnosis probe: Guildhall exterior (courtyard) atmosphere sample.
## Extended for issue #256: samples several courtyard/roof points, lights within
## 16 m per point, fog transmittance at 20/30/60 m, sky contribution.
## Run: tools/godot --headless --path game --script res://tests/probe_w1c_void.gd

const MISSION_SCRIPT_PATH := "res://src/missions/mission_controller.gd"

var fails: int = 0
var _orphan_probe: Node = null


func _init() -> void:
	call_deferred("_run")


func _make_mc() -> Node:
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.active_map_id = "guildhall"
	var LightProbeScript: GDScript = load("res://src/stealth/light_probe.gd") as GDScript
	var MissionScript: GDScript = load(MISSION_SCRIPT_PATH) as GDScript
	var mc: Node = MissionScript.new() as Node
	var orphan_probe: Node = null
	if LightProbeScript != null:
		# add_child runs _ready, which replaces mc.light_probe with its
		# own instance (mission_controller.gd:277-278): this pre-made
		# probe is never in the tree, so nothing frees it later. Keep
		# the handle and free it in _run's teardown (orphan Node +
		# GDScript + GDScriptNativeClass leaked at exit otherwise).
		orphan_probe = LightProbeScript.new() as Node
		mc.light_probe = orphan_probe
	_orphan_probe = orphan_probe
	root.add_child(mc)
	mc.call("_setup_environment")
	return mc


func _check(cond: bool, msg: String) -> void:
	if cond:
		print("W1C_VOID_SAMPLE CHECK PASS ", msg)
	else:
		fails += 1
		printerr("W1C_VOID_SAMPLE CHECK FAIL ", msg)


func _run() -> void:
	var mc: Node = _make_mc()
	await process_frame
	var samples: Array[Vector3] = [
		Vector3(10.0, 22.0, 80.0),
		Vector3(10.0, 22.0, 90.0),
		Vector3(11.5, 23.0, 92.0),
		Vector3(10.0, 27.0, 46.0),
		Vector3(17.9, 20.0, 66.4),
		Vector3(8.6, 21.2, 52.0),
	]
	var we: WorldEnvironment = null
	for c: Node in mc.get_children():
		if c is WorldEnvironment:
			we = c as WorldEnvironment
	var e: Environment = null
	if we != null:
		e = we.environment
	if e != null:
		print(
			"W1C_VOID_SAMPLE ambient_source=",
			e.ambient_light_source,
			" ambient_color=",
			e.ambient_light_color,
			" ambient_energy=",
			e.ambient_light_energy,
			" ambient_sky_contrib=",
			e.ambient_light_sky_contribution,
		)
		print(
			"W1C_VOID_SAMPLE fog_enabled=",
			e.fog_enabled,
			" fog_density=",
			e.fog_density,
			" fog_light_color=",
			e.fog_light_color,
			" fog_light_energy=",
			e.fog_light_energy,
			" fog_sky_affect=",
			e.fog_sky_affect,
			" fog_height_density=",
			e.fog_height_density,
			" background_mode=",
			e.background_mode,
			" sky=",
			e.sky != null,
			" sky_contrib=",
			e.ambient_light_sky_contribution,
		)
		print(
			"W1C_VOID_SAMPLE tonemap_mode=",
			e.tonemap_mode,
			" tonemap_exposure=",
			e.tonemap_exposure,
			" glow=",
			e.glow_enabled,
			e.glow_intensity,
		)
		for d in [20.0, 30.0, 60.0]:
			var t: float = exp(-e.fog_density * d)
			print("W1C_VOID_SAMPLE fog_transmittance distance=", d, " t=", t)
	var lp: Node = mc.light_probe
	for sample: Vector3 in samples:
		var near_count: int = 0
		var near_names: Array[String] = []
		if lp != null:
			for l in lp.registered_lights:
				if l is Light3D and (l as Light3D).global_position.distance_to(sample) <= 16.0:
					near_count += 1
					near_names.append(str((l as Light3D).name))
		print(
			"W1C_VOID_SAMPLE sample=",
			sample,
			" registered_lights_within_16m=",
			near_count,
			" names=",
			near_names,
		)
	# Sprint Wave-3 W4 (audit 08 P1): ASSERTIONS against authored bounds.
	# The old probe printed samples with no fails var and bare quit() -- a
	# broken atmosphere still printed the marker and suite 135 PASSed.
	# Authored gloomy (parse_weather output): FogDensity 0.16 (x0.03 scale
	# = 0.0048/m), SkyLight intensity 2.0 (x0.08 = 0.16 ambient), authored
	# fog_sky_affect 0.0 (W2 single-owner; UE fog never occludes the dome).
	if e != null:
		_check(e.fog_enabled, "fog enabled on guildhall preset")
		_check(
			is_equal_approx(e.fog_density, 0.16 * 0.03),
			"fog density authored 0.0048 (got %s)" % str(e.fog_density),
		)
		_check(
			is_equal_approx(e.fog_sky_affect, 0.0),
			"fog_sky_affect authored 0.0 (got %s)" % str(e.fog_sky_affect),
		)
		_check(
			e.ambient_light_energy > 0.05 and e.ambient_light_energy <= 1.0,
			"ambient energy in authored band (got %s)" % str(e.ambient_light_energy),
		)
		_check(e.sky != null, "real sky built")
		var t30: float = exp(-e.fog_density * 30.0)
		_check(t30 > 0.80 and t30 < 0.95, "30 m transmittance in authored band (got %.3f)" % t30)
	else:
		_check(false, "environment present")
	print("W1C_VOID_SAMPLE checks done fails=", fails)
	if mc != null:
		# queue_free(mc) releases only the in-tree light_probe that
		# _ready created; the pre-made probe from _make_mc is a separate
		# never-added instance, so free it explicitly or it leaks at
		# exit (orphan Node + its GDScript/GDScriptNativeClass).
		if mc.light_probe != null and is_instance_valid(mc.light_probe) \
				and (mc.light_probe as Node) != _orphan_probe:
			mc.light_probe = null
		if _orphan_probe != null and is_instance_valid(_orphan_probe):
			_orphan_probe.free()
			_orphan_probe = null
		mc.queue_free()
		await process_frame
	quit(1 if fails > 0 else 0)
