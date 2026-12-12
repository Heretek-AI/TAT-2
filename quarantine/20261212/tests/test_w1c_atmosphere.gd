extends SceneTree
## W1-C atmosphere + SM_LightBeam shader regression.
## Run: tools/godot --headless --path game --script res://tests/test_w1c_atmosphere.gd

const MISSION_SCRIPT_PATH := "res://src/missions/mission_controller.gd"
const LEVEL_LOADER_PATH := "res://src/core/level_loader.gd"
const SHADER_PATH := "res://src/core/tat_beam.gdshader"

var fails: int = 0


func _check(cond: bool, title: String, detail: String = "") -> void:
	if cond:
		print("PASS: ", title)
	else:
		printerr("FAIL: ", title, " (", detail, ")")
		fails += 1


func _make_mc(map_id: String) -> Node:
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.active_map_id = map_id
	var LightProbeScript: GDScript = load("res://src/stealth/light_probe.gd") as GDScript
	var MissionScript: GDScript = load(MISSION_SCRIPT_PATH) as GDScript
	var mc: Node = MissionScript.new() as Node
	if LightProbeScript != null:
		mc.light_probe = LightProbeScript.new()
	root.add_child(mc)
	mc.call("_setup_environment")
	return mc


func _initialize() -> void:
	await process_frame
	call_deferred("_run")


func _run() -> void:
	# --- Outdoor (Guildhall) atmosphere: ambient > 0, fog on, independent of light budget ---
	var mc_gh: Node = _make_mc("guildhall")
	await process_frame
	var we_gh: WorldEnvironment = null
	for c: Node in mc_gh.get_children():
		if c is WorldEnvironment:
			we_gh = c as WorldEnvironment
			break
	var env_ok: bool = we_gh != null and we_gh.environment != null
	_check(env_ok, "W1C-1 WorldEnvironment built by map setup", "missing")
	var ambient_before: float = 0.0
	var fog_before: bool = false
	if env_ok:
		var e: Environment = we_gh.environment
		ambient_before = e.ambient_light_energy
		fog_before = e.fog_enabled
		_check(
			e.ambient_light_energy > 0.0,
			"W1C-2 (outdoor) ambient_light_energy > 0",
			"ambient=%.4f" % e.ambient_light_energy,
		)
		_check(e.fog_enabled, "W1C-3 (outdoor) fog_enabled", "fog_enabled=%s" % str(e.fog_enabled))

	var LevelLoaderScript: GDScript = load(LEVEL_LOADER_PATH) as GDScript
	if LevelLoaderScript != null:
		var ll: Node = LevelLoaderScript.new() as Node
		root.add_child(ll)
		ll.call("plan_light_selection", [], 193, "guildhall")
		ll.queue_free()
	if env_ok:
		var e2: Environment = we_gh.environment
		_check(
			is_equal_approx(e2.ambient_light_energy, ambient_before),
			"W1C-4 (outdoor) ambient unchanged after empty plan_light_selection",
			"before=%.4f after=%.4f" % [ambient_before, e2.ambient_light_energy],
		)
		_check(
			e2.fog_enabled == fog_before,
			"W1C-5 (outdoor) fog_enabled unchanged after empty plan_light_selection",
			"before=%s after=%s" % [str(fog_before), str(e2.fog_enabled)],
		)

	# --- Thieves' Den (#241): warm ambient, b < r, energy <= 0.15 ---
	var mc_den: Node = _make_mc("thieves_den")
	await process_frame
	mc_den.call("_setup_thieves_den_env", "thieves_den")
	await process_frame
	var we_den: WorldEnvironment = null
	for c: Node in mc_den.get_children():
		if c is WorldEnvironment:
			we_den = c as WorldEnvironment
			break
	if we_den != null and we_den.environment != null:
		var de: Environment = we_den.environment
		_check(
			de.ambient_light_color.b < de.ambient_light_color.r,
			"W1C-6 (den) ambient warm bias (b < r)",
			"color=%s" % str(de.ambient_light_color),
		)
		_check(
			de.ambient_light_energy <= 0.15,
			"W1C-7 (den) ambient energy <= 0.15",
			"energy=%.4f" % de.ambient_light_energy,
		)
		_check(
			de.tonemap_mode == Environment.TONE_MAPPER_AGX,
			"W1C-8 (den) AGX tonemap preserved",
			"mode=%d" % de.tonemap_mode,
		)

	# --- Shader: falloff uniforms present, no opaque white path ---
	var shader_text: String = FileAccess.get_file_as_string(SHADER_PATH)
	_check(
		shader_text.find("uniform") >= 0 and shader_text.to_lower().find("falloff") >= 0,
		"W1C-9 tat_beam declares falloff uniforms",
		"no falloff uniform",
	)
	_check(
		shader_text.find("ALBEDO = vec3(1.0)") < 0,
		"W1C-10 no unconditional opaque ALBEDO = vec3(1.0)",
		"opaque white path present",
	)

	if mc_gh != null:
		mc_gh.queue_free()
	if mc_den != null:
		mc_den.queue_free()

	print("W1C_ATMOSPHERE_SUMMARY: fails=", fails)
	print("SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
