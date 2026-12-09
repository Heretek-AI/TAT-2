extends SceneTree
## Worker C3 carried-items unit suite:
##   1. ward_zone.gd activation/deactivation/power-gating/shatter wiring
##   2. security_turret.gd SearchCone visibility, global orientation, alert/power/death gating, and
##      re-configure sizing

const WARD_SCRIPT := "res://src/devices/ward_zone.gd"
const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const POWER_SCRIPT := "res://src/devices/power_source.gd"

var fails: int = 0
var checks: int = 0
var _spawned: Array[Node] = []


func _initialize() -> void:
	call_deferred("_run")


func _track(node: Node) -> Node:
	if node != null:
		_spawned.append(node)
	return node


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: ", ok)
		return true
	fails += 1
	printerr("FAIL: ", fail if fail != "" else ok)
	return false


func _run() -> void:
	await process_frame
	var ward_scr: GDScript = load(WARD_SCRIPT) as GDScript
	var turret_scr: GDScript = load(TURRET_SCRIPT) as GDScript
	var power_scr: GDScript = load(POWER_SCRIPT) as GDScript
	if not _check(ward_scr != null and turret_scr != null and power_scr != null,
			"C3 scripts loaded (ward_zone, security_turret, power_source)",
			"failed to load one or more C3 scripts"):
		_finish()
		return

	await _test_ward_activation_wiring(ward_scr, power_scr)
	await _test_turret_searchlight_cone(turret_scr, power_scr)
	_finish()


func _test_ward_activation_wiring(ward_scr: GDScript, power_scr: GDScript) -> void:
	var pwr: Node3D = power_scr.new() as Node3D
	root.add_child(pwr)
	_track(pwr)
	pwr.call(
		"configure",
		{ "id": "c3_pwr", "family": "power_wall", "params": { "starts_on": true } },
		{},
		-1,
	)

	var blocker: Node3D = ward_scr.new() as Node3D
	root.add_child(blocker)
	_track(blocker)
	blocker.call("configure", {
		"id": "c3_ward_blocker",
		"family": "ward_blocker",
		"params": { "WardInitiallyActive": false },
		"power": { "require": true },
	}, {}, -1)
	blocker.call("set_power_source", pwr)
	await process_frame

	var act_count: Array[int] = [0]
	var deact_count: Array[int] = [0]
	var shatter_count: Array[int] = [0]
	blocker.connect("ward_activated", func(_s: Node) -> void: act_count[0] += 1)
	blocker.connect("ward_deactivated", func(_s: Node) -> void: deact_count[0] += 1)
	blocker.connect("ward_shattered", func(_s: Node) -> void: shatter_count[0] += 1)

	var body: StaticBody3D = blocker.get("blocker_body") as StaticBody3D
	var cluster: Node3D = blocker.get("_fallback_cluster") as Node3D
	_check(not bool(blocker.get("active")) and body != null and body.collision_layer == 0 and cluster != null and not cluster.visible,
		"ward_blocker starts inactive (layer=0, cluster hidden)",
		"ward_blocker initial state wrong")

	blocker.call("activate_from", pwr)
	_check(bool(blocker.get("active")) and act_count[0] == 1 and body.collision_layer == 16 and cluster.visible,
		"ward_blocker activate_from enables collision layer 16, shows cluster, emits ward_activated",
		"ward_blocker activate_from failed")

	# Power loss disables collision and hides cluster while keeping active=true; restoring power
	# brings it back.
	pwr.call("set_power_state", false)
	_check(not bool(blocker.call("can_trigger")) and body.collision_layer == 0 and not cluster.visible,
		"ward_blocker power loss clears collision layer and hides cluster",
		"ward_blocker power loss did not disable collision/visual")

	pwr.call("set_power_state", true)
	_check(bool(blocker.call("can_trigger")) and body.collision_layer == 16 and cluster.visible,
		"ward_blocker power restore re-enables collision layer and cluster",
		"ward_blocker power restore failed")

	# Deactivate / set_active cycle
	blocker.call("deactivate", pwr)
	_check(not bool(blocker.get("active")) and deact_count[0] == 1 and body.collision_layer == 0 and not cluster.visible,
		"ward_blocker deactivate clears active, layer=0, hides cluster, emits ward_deactivated",
		"ward_blocker deactivate failed")

	blocker.call("set_active", true, pwr)
	_check(bool(blocker.get("active")) and act_count[0] == 2 and body.collision_layer == 16 and cluster.visible,
		"ward_blocker set_active(true) re-activates after deactivate",
		"ward_blocker set_active(true) failed")

	blocker.call("set_active", false, pwr)
	_check(not bool(blocker.get("active")) and deact_count[0] == 2 and body.collision_layer == 0,
		"ward_blocker set_active(false) deactivates",
		"ward_blocker set_active(false) failed")

	# Shatter is permanent
	blocker.call("set_active", true, pwr)
	blocker.call("shatter", pwr)
	_check(bool(blocker.get("shattered")) and not bool(blocker.get("active")) and shatter_count[0] == 1 and body.collision_layer == 0 and not cluster.visible,
		"ward_blocker shatter collapses ward and emits ward_shattered",
		"ward_blocker shatter failed")

	blocker.call("activate_from", pwr)
	_check(not bool(blocker.get("active")) and body.collision_layer == 0,
		"ward_blocker cannot be re-activated after shatter",
		"ward_blocker re-activated after shatter")

	# Slow ward power-gating and tick check
	var slow: Node3D = ward_scr.new() as Node3D
	root.add_child(slow)
	_track(slow)
	slow.call("configure", {
		"id": "c3_ward_slow",
		"family": "ward_slow",
		"params": { "WardInitiallyActive": false },
		"power": { "require": true },
	}, {}, -1)
	slow.call("set_power_source", pwr)
	var mp := MockPlayer.new()
	root.add_child(mp)
	_track(mp)
	mp.global_position = Vector3.ZERO
	slow.call("set_player", mp)

	var slow_area: Area3D = slow.get("slow_area") as Area3D
	var veil: MeshInstance3D = slow.get("_veil") as MeshInstance3D
	slow.call("activate_from", pwr)
	_check(slow_area != null and slow_area.monitoring and veil != null and veil.visible,
		"ward_slow activate_from enables monitoring and shows veil",
		"ward_slow activate_from failed")

	pwr.call("set_power_state", false)
	slow.call("tick", 0.1)
	_check(not slow_area.monitoring and not veil.visible and mp.slow_calls == 0 and is_zero_approx(mp.damage_taken),
		"ward_slow unpowered disables monitoring, hides veil, and tick does not slow/damage",
		"ward_slow unpowered still active or ticked")

	pwr.call("set_power_state", true)
	slow.call("tick", 0.1)
	_check(slow_area.monitoring and veil.visible and mp.slow_calls == 1 and mp.damage_taken > 0.0,
		"ward_slow power restore re-enables monitoring, veil, and tick applies slow/damage",
		"ward_slow power restore failed")


func _test_turret_searchlight_cone(turret_scr: GDScript, power_scr: GDScript) -> void:
	var consts: Dictionary = turret_scr.get_script_constant_map()
	var cone_idle: Color = consts.get("CONE_IDLE_COLOR", Color.MAGENTA)
	var cone_alert: Color = consts.get("CONE_ALERT_COLOR", Color.MAGENTA)
	var spot_offset: Vector3 = consts.get("SPOT_OFFSET_M", Vector3(0.523, 0.194, 0.0))

	var pwr: Node3D = power_scr.new() as Node3D
	root.add_child(pwr)
	_track(pwr)
	pwr.call(
		"configure",
		{ "id": "c3_tur_pwr", "family": "power_wall", "params": { "starts_on": true } },
		{},
		-1,
	)

	# 1. Triggered turret starts off -> SearchCone hidden until activate_from()
	var tur: Node3D = turret_scr.new() as Node3D
	root.add_child(tur)
	_track(tur)
	tur.call("configure", {
		"id": "c3_turret",
		"family": "turret",
		"class": "BP_SecurityTurret_180_Triggered_C",
		"params": { "starts_on": false },
		"power": { "require": true },
	}, {}, 2)
	tur.call("set_power_source", pwr)
	await process_frame

	var cone: MeshInstance3D = tur.get_node_or_null("SearchCone") as MeshInstance3D
	var cone_mat: Material = tur.get("_cone_mat") as Material
	var spot: SpotLight3D = tur.get_node_or_null("CameraViewLight") as SpotLight3D
	_check(cone != null and cone_mat != null and spot != null and not cone.visible and is_zero_approx(spot.light_energy),
		"turret starts off -> SearchCone hidden and spot dark",
		"turret off state did not hide SearchCone")

	tur.call("activate_from", pwr)
	_check(cone.visible and spot.light_energy > 0.0 and cone_mat is ShaderMaterial and ((cone_mat as ShaderMaterial).get_shader_parameter("beam_color") as Color).is_equal_approx(cone_idle),
		"turret activate_from shows SearchCone in idle color and lights spot",
		"turret activate_from did not show SearchCone")

	# 2. Rotated turret: SearchCone global +Y must align with forward_direction() (not
	#    double-rotated)
	tur.rotation.y = PI * 0.5
	tur.call("_update_spot_aim")
	var fwd: Vector3 = tur.call("forward_direction") as Vector3
	var cone_y: Vector3 = cone.global_transform.basis.y.normalized()
	var sight_m: float = float(tur.get("sight_m"))
	var expect_muzzle: Vector3 = tur.global_position + fwd * spot_offset.x + Vector3.UP * spot_offset.y
	var expect_pos: Vector3 = expect_muzzle + fwd * (sight_m * 0.5)
	_check(cone_y.dot(fwd) > 0.999 and cone.global_position.distance_to(expect_pos) < 0.01,
		"rotated turret SearchCone global +Y aligns with forward_direction and muzzle midpoint",
		"rotated SearchCone misaligned: fwd=%s cone_y=%s pos=%s expect=%s" % [
			fwd,
			cone_y,
			cone.global_position,
			expect_pos,
		])

	# 3. Alert state shifts cone color; power loss / cull / death hide cone and clear alert
	tur.set("_tracking", true)
	tur.call("_update_light_state")
	# Swarm #37: cone never floods crimson (KF051 red is bulb-localized);
	# tracking keeps the warm-white idle cone tint.
	_check(cone.visible and cone_mat is ShaderMaterial and ((cone_mat as ShaderMaterial).get_shader_parameter("beam_color") as Color).is_equal_approx(Color(1.0, 0.96, 0.84, 0.20)),
		"turret tracking keeps SearchCone warm-white (alert is bulb-localized)",
		"turret alert color mismatch")

	pwr.call("set_power_state", false)
	_check(not cone.visible and is_zero_approx(spot.light_energy),
		"turret power loss hides SearchCone and darkens spot",
		"turret power loss did not hide SearchCone")

	pwr.call("set_power_state", true)
	_check(cone.visible and spot.light_energy > 0.0,
		"turret power restore shows SearchCone again",
		"turret power restore failed")

	tur.call("set_awake", false)
	_check(not cone.visible and is_zero_approx(spot.light_energy),
		"turret set_awake(false) hides SearchCone",
		"turret cull did not hide SearchCone")
	tur.call("set_awake", true)

	tur.call("take_damage", 200.0, "test")
	_check(not bool(tur.get("alive")) and not cone.visible and is_zero_approx(spot.light_energy) and not bool(tur.get("_tracking")),
		"turret death hides SearchCone, darkens spot, and clears tracking",
		"turret death did not clean up SearchCone/alert state")

	# 4. Re-configure updates CylinderMesh dimensions
	tur.call("configure", {
		"id": "c3_turret_2",
		"family": "turret",
		"params": { "starts_on": true },
	}, {
		"turret": { "metric": { "sight_m": 8.0, "half_fov_deg": 20.0 } },
	}, 2)
	var cm: CylinderMesh = cone.mesh as CylinderMesh
	var expect_r: float = tan(deg_to_rad(20.0)) * 8.0
	_check(cm != null and is_equal_approx(cm.height, 8.0) and absf(cm.top_radius - expect_r) < 0.01,
		"turret re-configure updates SearchCone CylinderMesh height and top_radius",
		"turret re-configure cone mesh mismatch")


func _finish() -> void:
	for node: Node in _spawned:
		if is_instance_valid(node):
			if node.is_inside_tree():
				node.get_parent().remove_child(node)
			node.free()
	_spawned.clear()
	print("CARRIED_DEVICES_C3_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


class MockPlayer extends Node3D:
	var slow_calls: int = 0
	var last_mult: float = 1.0
	var last_secs: float = 0.0
	var damage_taken: float = 0.0

	func apply_ward_slow(mult: float, secs: float) -> void:
		slow_calls += 1
		last_mult = mult
		last_secs = secs

	func take_damage(amount: float, _source: String = "") -> void:
		damage_taken += amount
