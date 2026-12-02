extends SceneTree
## W1-C diagnosis probe: Guildhall exterior (courtyard) atmosphere sample.
## Extended for issue #256: samples several courtyard/roof points, lights within
## 16 m per point, fog transmittance at 20/30/60 m, sky contribution.
## Run: tools/godot --headless --path game --script res://tests/probe_w1c_void.gd

const MISSION_SCRIPT_PATH := "res://src/missions/mission_controller.gd"

func _make_mc() -> Node:
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.active_map_id = "guildhall"
	var LightProbeScript: GDScript = load("res://src/stealth/light_probe.gd") as GDScript
	var MissionScript: GDScript = load(MISSION_SCRIPT_PATH) as GDScript
	var mc: Node = MissionScript.new() as Node
	if LightProbeScript != null:
		mc.light_probe = LightProbeScript.new()
	root.add_child(mc)
	mc.call("_setup_environment")
	return mc

func _init() -> void:
	call_deferred("_run")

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
		print("W1C_VOID_SAMPLE ambient_source=", e.ambient_light_source, " ambient_color=", e.ambient_light_color, " ambient_energy=", e.ambient_light_energy, " ambient_sky_contrib=", e.ambient_light_sky_contribution)
		print("W1C_VOID_SAMPLE fog_enabled=", e.fog_enabled, " fog_density=", e.fog_density, " fog_light_color=", e.fog_light_color, " fog_light_energy=", e.fog_light_energy, " fog_sky_affect=", e.fog_sky_affect, " fog_height_density=", e.fog_height_density, " background_mode=", e.background_mode, " sky=", e.sky != null, " sky_contrib=", e.ambient_light_sky_contribution)
		print("W1C_VOID_SAMPLE tonemap_mode=", e.tonemap_mode, " tonemap_exposure=", e.tonemap_exposure, " glow=", e.glow_enabled, e.glow_intensity)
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
		print("W1C_VOID_SAMPLE sample=", sample, " registered_lights_within_16m=", near_count, " names=", near_names)
	if mc != null:
		mc.queue_free()
	quit()