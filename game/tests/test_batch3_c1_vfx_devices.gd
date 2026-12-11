extends SceneTree
## Lane C1 (#337) unit suite: turret searchlight/alert shift + cyan lightning,
## guard eye glow / hip flashlight / alert fill / electric baton, pressure
## plate mesh + press, thorny vine meshes, Vistara belt-key + guard silhouette.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_batch3_c1_vfx_devices.gd
##
## Prints BATCH3_C1 PASS/FAIL; exits 1 on failure. Scheduled by the batch
## integration commit (orphans=0); this file does not touch run_tests.gd.

const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const PROJECTILE_SCRIPT := "res://src/devices/turret_projectile.gd"
const VFX_SCRIPT := "res://src/core/vfx_manager.gd"
const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const PLATE_SCRIPT := "res://src/devices/pressure_plate.gd"
const VINE_SCRIPT := "res://src/devices/vine_lock.gd"
const XRAY_SCRIPT := "res://src/core/xray_overlay.gd"
const IDLE_SPOT := Color(0.82, 0.894, 1.0)
const ALERT_RED := Color(0.960784, 0.152941, 0.145098)
const CONE_IDLE := Color(1.0, 0.96, 0.84, 0.20)
const EYE_RED := Color(1.0, 0.12, 0.10)
const HIP_WARM := Color(1.0, 0.93, 0.78)
const CYAN := Color(0.28, 0.90, 1.0)
const BATON_CYAN := Color(0.24, 0.85, 1.0)
const BATON_FLASH := Color(0.25, 0.86, 1.0)
const PAD_RED := Color(0.76, 0.12, 0.12)
const PAD_HOT := Color(1.0, 0.24, 0.18)
const BELT_RED := Color(0.98, 0.18, 0.22)
const SIL_GREEN := Color(0.18, 0.95, 0.45, 0.45)
const VINE_GREEN := Color(0.18, 0.72, 0.26)

var _fails: int = 0
var _checks: int = 0
var _arena: Node3D = null


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("BATCH3_C1 PASS ", name, " ", detail)
	else:
		_fails += 1
		printerr("BATCH3_C1 FAIL ", name, " ", detail)


func _find_named(parent: Node, node_name: String) -> Node:
	if parent == null:
		return null
	if parent.name == node_name:
		return parent
	for child: Node in parent.get_children():
		var hit: Node = _find_named(child, node_name)
		if hit != null:
			return hit
	return null


func _run() -> void:
	_arena = Node3D.new()
	_arena.name = "C1Arena"
	root.add_child(_arena)
	_test_vfx_helpers()
	_test_turret()
	await process_frame
	await _test_guard()
	_test_plate()
	_test_vine()
	await _test_xray()
	print("BATCH3_C1 checks=", _checks, " fails=", _fails)
	if _fails > 0:
		quit(1)
	else:
		quit(0)


func _test_vfx_helpers() -> void:
	var vfx: GDScript = load(VFX_SCRIPT) as GDScript
	var arc: Node3D = vfx.call(
		"spawn_electric_arc",
		_arena,
		Vector3.ZERO,
		Vector3(0, 0, 3),
		0.18,
	) as Node3D
	_check(arc != null and arc.name == "ElectricArc", "arc_root", str(arc))
	var seg_ok: bool = false
	var mat_ok: bool = false
	if arc != null:
		for child: Node in arc.get_children():
			if child.name == "ArcSegment" and child is MeshInstance3D:
				seg_ok = true
				var m: Material = ((child as MeshInstance3D).mesh as CylinderMesh).material
				if m is StandardMaterial3D:
					var sm: StandardMaterial3D = m as StandardMaterial3D
					mat_ok = sm.albedo_color.is_equal_approx(Color(0.28, 0.90, 1.0, 0.85)) \
						and sm.emission.is_equal_approx(CYAN)
	_check(seg_ok, "arc_segments", "zigzag legs present")
	_check(mat_ok, "arc_cyan", "cyan bolt material")
	_check(
		vfx.call("spawn_electric_arc", null, Vector3.ZERO, Vector3.UP) == null,
		"arc_null_parent",
	)
	_check(
		vfx.call("spawn_electric_arc", _arena, Vector3.ZERO, Vector3.ZERO) == null,
		"arc_zero_span",
	)
	var imp: Node3D = vfx.call("spawn_electric_impact", _arena, Vector3(1, 0, 0), 0.35) as Node3D
	_check(imp != null and imp.name == "ElectricImpact", "impact_root", str(imp))
	_check(vfx.call("spawn_electric_impact", null, Vector3.ZERO) == null, "impact_null_parent")


func _turret_defaults() -> Dictionary:
	return { "turret": { "metric": { "sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0, "pov_backward_m": 0.6, "fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33], "projectile": { "speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0 } } } }


func _test_turret() -> void:
	var scr: GDScript = load(TURRET_SCRIPT) as GDScript
	var thost := Node3D.new()
	thost.name = "TurretHost"
	_arena.add_child(thost)
	var turret: Node3D = scr.new() as Node3D
	# 06-63 (Depth-1 closure): a null/absent starts_on resolves fail-closed
	# OFF (null never coalesced ON), so the idle/amber pins need the
	# authored starts_on=true fixture row.
	turret.call(
		"configure",
		{
			"id": "c1_t",
			"family": "turret",
			"class": "BP_SecurityTurret_C",
			"params": { "starts_on": true },
		},
		_turret_defaults(),
		2,
	)
	thost.add_child(turret)
	turret.global_position = Vector3.ZERO
	var spot: SpotLight3D = turret.get_node_or_null("CameraViewLight") as SpotLight3D
	_check(
		spot != null and is_equal_approx(
			spot.spot_angle,
			36.0,
		) and is_equal_approx(
			spot.spot_range,
			11.0,
		) and is_equal_approx(
			spot.light_energy,
			15.0,
		) and spot.light_color.is_equal_approx(IDLE_SPOT),
		"turret_idle_spot",
		"suite 70.6 pins intact",
	)
	var lamp: MeshInstance3D = turret.get_node_or_null("LensLamp") as MeshInstance3D
	# Sprint Wave-3 W2 (audit 06 + appendix RE): idle bulb = authored
	# UpdateLightColor Normal (0.479,0.379,0.265); 866F4A pin REFUTED.
	var lamp_ok: bool = lamp != null and (lamp.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.479167, 0.378829, 0.26454))
	_check(lamp_ok, "turret_idle_lamp", "suite 70.6 lamp pin intact")
	# Wave-3 integration (06-17/06-21, #424): the authored turret has NO
	# volumetric SearchCone (CameraViewLight SpotLight only) — the port's
	# cone mesh/material were deleted; _cone/_cone_mat stay null. Pin the
	# absence + the spot contract instead of the superseded cone geometry.
	var cone: MeshInstance3D = turret.get_node_or_null("SearchCone") as MeshInstance3D
	_check(cone == null and turret.get("_cone") == null and turret.get("_cone_mat") == null,
		"turret_no_searchcone", "authored turret builds no SearchCone (06-17/#424)")
	turret.set("_alarm_hold", 2.0)
	turret.call("_update_light_state")
	# Sprint Wave-3 W2 (audit 06 + appendix RE): _alarm_hold>0 is the authored
	# WARNING grade -- amber (1.0,0.749,0.125) flickering BINARY at 0.2 s.
	# (Triggered red (0.961,0.153,0.145) at 0.1 s is the alarm_raised/tracking
	# grade, pinned by probe_turret_tracking.) Spot keeps D1E4FF; cone idle.
	var spot_red: bool = spot != null and spot.light_color.is_equal_approx(IDLE_SPOT)
	var lamp_red: bool = lamp != null and (lamp.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color(1.0, 0.74902, 0.12549)) \
		and (is_equal_approx((lamp.material_override as StandardMaterial3D).emission_energy_multiplier, 0.0) or is_equal_approx((lamp.material_override as StandardMaterial3D).emission_energy_multiplier, 1.0))
	# Wave-3 integration (06-17/#424): no cone exists to shift — alert grade
	# is lamp-localized only; the cone_red leg is deleted with the mesh.
	var cone_red: bool = cone == null
	_check(
		spot_red and lamp_red and cone_red,
		"turret_alert_shift",
		"lamp amber only; spot authored idle; no cone (06-17)",
	)
	turret.set("_alarm_hold", 0.0)
	turret.set("alarm_raised", false)
	turret.set("_tracking", false)
	turret.call("_update_light_state")
	_check(
		spot.light_color.is_equal_approx(IDLE_SPOT) and (lamp.material_override as StandardMaterial3D).albedo_color.is_equal_approx(Color(0.479167, 0.378829, 0.26454)),
		"turret_idle_restore",
	)
	var shots_before: int = int(turret.get("shots_fired"))
	turret.call("_fire")
	_check(
		int(turret.get("shots_fired")) == shots_before + 1 and turret.get("last_projectile") != null,
		"turret_fire",
		"projectile spawned",
	)
	# H2-2: invented per-shot cyan arc removed; KF051 muzzle flash stays.
	_check(
		_find_named(thost, "ElectricArc") == null,
		"turret_fire_arc",
		"cyan arc on shot (removed H2-2)",
	)
	_check(
		_find_named(thost, "MuzzleFlash") != null,
		"turret_fire_muzzle",
		"KF051 muzzle flash on shot",
	)
	var proj_scr: GDScript = load(PROJECTILE_SCRIPT) as GDScript
	var proj: Node = proj_scr.new()
	proj.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	thost.add_child(proj)
	proj.set("global_position", Vector3(2, 0, 0))
	var pawn := C1MockPawn.new()
	thost.add_child(pawn)
	pawn.global_position = Vector3(2, 0, 0)
	var impact_ok: bool = bool(proj.call("_impact", pawn))
	_check(
		impact_ok and is_equal_approx(pawn.health, 90.0),
		"projectile_impact_damage",
		"10 dmg KO chip",
	)
	_check(
		_find_named(thost, "ElectricImpact") != null,
		"projectile_impact_flash",
		"cyan flash on KO",
	)


func _test_guard() -> void:
	var scr: GDScript = load(GUARD_SCRIPT) as GDScript
	var ghost := Node3D.new()
	ghost.name = "GuardHost"
	_arena.add_child(ghost)
	var guard: CharacterBody3D = scr.new() as CharacterBody3D
	ghost.add_child(guard)
	guard.global_position = Vector3.ZERO
	await process_frame
	var eyes: Array = guard.get("_eye_glow_nodes") as Array
	var eye_ok: bool = eyes.size() == 2
	for e: Variant in eyes:
		if e is MeshInstance3D and (e as MeshInstance3D).mesh is SphereMesh:
			var m: Material = ((e as MeshInstance3D).mesh as SphereMesh).material
			if m is StandardMaterial3D:
				var sm: StandardMaterial3D = m as StandardMaterial3D
				eye_ok = eye_ok and sm.emission.is_equal_approx(EYE_RED) and absf(sm.emission_energy_multiplier - 2.8) <= 0.01
		else:
			eye_ok = false
	_check(eye_ok, "guard_eyes", "crimson glow x2 energy 2.8")
	var hip: SpotLight3D = guard.get("visual_root").get_node_or_null("HipFlashlight") as SpotLight3D
	_check(
		hip != null and absf(hip.spot_range - 10.0) <= 0.01 and absf(hip.spot_angle - 32.0) <= 0.01 and hip.light_color.is_equal_approx(HIP_WARM),
		"guard_hip_light",
		"10m/32deg warm-white",
	)
	var hip_y_ok: bool = hip != null and (absf(hip.position.y - 1.05) <= 0.01)
	var _hip_cone_node: Node = guard.get("visual_root").get_node_or_null("HipCone")
	# INF-H06: rotation.x = -PI/2 maps local +Y to guard forward (-Z), so the
	# 0.55 m wide base must be top_radius and the 0.06 m tip bottom_radius.
	var hip_cone_ok: bool = _hip_cone_node is MeshInstance3D \
		and (_hip_cone_node as MeshInstance3D).mesh is CylinderMesh \
		and is_equal_approx(
			((_hip_cone_node as MeshInstance3D).mesh as CylinderMesh).top_radius,
			0.55,
		) \
		and is_equal_approx(
			((_hip_cone_node as MeshInstance3D).mesh as CylinderMesh).bottom_radius,
			0.06,
		) \
		and is_equal_approx((_hip_cone_node as MeshInstance3D).rotation.x, -PI * 0.5)
	_check(hip_y_ok and hip_cone_ok, "guard_hip_cone", "hip height + wide-at-range cone")
	var ind: Label3D = guard.get("alert_indicator") as Label3D
	_check(
		ind != null and ind is Label3D and ind.billboard == BaseMaterial3D.BILLBOARD_ENABLED and str(ind.text) == "",
		"guard_indicator_preserved",
		"Label3D contract intact",
	)
	var _vr: Node = guard.get("visual_root")
	_check(
		_vr != null and _vr.get_node_or_null("AlertFill") != null and not (_vr.get_node_or_null("AlertFill") as MeshInstance3D).visible,
		"guard_fill_hidden_idle",
	)
	guard.set("detection", 50.0)
	guard.set("state", 1) # Alertness.SUSPICIOUS
	guard.call("_update_indicator")
	var fill: MeshInstance3D = _vr.get_node_or_null("AlertFill") as MeshInstance3D
	_check(
		str(ind.text) == "?" and fill != null and fill.visible and fill.scale.y > 0.2,
		"guard_suspicion_fill",
		"half suspicion fill",
	)
	guard.set("state", 2)
	guard.call("_update_indicator")
	_check(str(ind.text) == "!", "guard_alert_icon", "! at alert")
	guard.set("state", 0)
	guard.set("detection", 0.0)
	guard.call("_update_indicator")
	guard.call("knock_out")
	_check(hip != null and hip.visible == false, "guard_hip_ko_off", "hip dark on KO")
	guard.call("wake_up_from_ko")
	_check(hip != null and hip.visible == true, "guard_hip_wake_on", "hip back on wake")
	var pawn := C1MockPawn.new()
	ghost.add_child(pawn)
	pawn.global_position = Vector3(0.5, 0.0, 0.0)
	pawn.add_to_group("player")
	guard.call("_apply_guard_melee_hit")
	_check(is_equal_approx(pawn.health, 90.0), "guard_melee_damage", "10 dmg baton hit")
	_check(
		pawn.flashed and pawn.flash_color.is_equal_approx(BATON_FLASH),
		"guard_melee_flash",
		"cyan damage flash",
	)
	var baton: MeshInstance3D = guard.get("visual_root").get_node_or_null("BatonGlow") as MeshInstance3D
	var baton_ok: bool = baton != null and baton.visible
	if baton_ok:
		var bm: Material = (baton.mesh as BoxMesh).material
		baton_ok = bm is StandardMaterial3D and (bm as StandardMaterial3D).emission.is_equal_approx(BATON_CYAN)
	_check(baton_ok, "guard_baton_vfx", "cyan baton glow")
	_check(_find_named(ghost, "ElectricArc") != null, "guard_melee_arc", "arc on melee hit")
	pawn.remove_from_group("player")


func _test_plate() -> void:
	var scr: GDScript = load(PLATE_SCRIPT) as GDScript
	var plate: Area3D = scr.new() as Area3D
	_arena.add_child(plate)
	plate.global_position = Vector3.ZERO
	var frame: MeshInstance3D = plate.get_node_or_null("PlateFrame") as MeshInstance3D
	var pad: MeshInstance3D = plate.get_node_or_null("PlatePad") as MeshInstance3D
	_check(
		frame != null and (frame.mesh as BoxMesh).size.is_equal_approx(Vector3(0.92, 0.04, 0.92)),
		"plate_frame",
		"dark frame",
	)
	_check(
		pad != null and (pad.mesh as BoxMesh).size.is_equal_approx(Vector3(0.82, 0.05, 0.82)) and ((pad.mesh as BoxMesh).material as StandardMaterial3D).albedo_color.is_equal_approx(PAD_RED),
		"plate_pad",
		"crimson pad",
	)
	_check(
		plate.collision_layer == 0 and plate.monitoring and (plate.get_node_or_null("PlateShape") as CollisionShape3D).shape is SphereShape3D,
		"plate_trigger_intact",
		"Area3D + suite 70 geometry kept",
	)
	var pawn := C1MockPawn.new()
	_arena.add_child(pawn)
	pawn.global_position = Vector3.ZERO
	var base_y: float = float(plate.get("_pad_base_y"))
	plate.call("_press_pad")
	var pressed: bool = pad != null and (absf(pad.position.y - (base_y - 0.025)) <= 0.001) \
		and ((pad.mesh as BoxMesh).material as StandardMaterial3D).albedo_color.is_equal_approx(PAD_HOT)
	_check(pressed, "plate_press", "depress + brighten on trigger")
	plate.call("_restore_pad")
	_check(
		pad != null and (absf(pad.position.y - base_y) <= 0.001),
		"plate_restore",
		"pad restored",
	)


func _test_vine() -> void:
	var scr: GDScript = load(VINE_SCRIPT) as GDScript
	var vine: Node3D = scr.new() as Node3D
	vine.call("configure", Vector3.ZERO, 0.0)
	_arena.add_child(vine)
	await process_frame
	vine.call("shatter")
	await process_frame
	var vis: MeshInstance3D = vine.get("_visual") as MeshInstance3D
	var vis_ok: bool = vis != null and vis.mesh is QuadMesh \
		and (vis.mesh as QuadMesh).size.is_equal_approx(Vector2(2.6, 3.4)) \
		and is_equal_approx(vis.position.y, 1.68) \
		and is_equal_approx(vis.rotation.y, PI * 0.5)
	var mat: ShaderMaterial = null
	if vis != null:
		mat = vis.material_override as ShaderMaterial
		if mat == null:
			mat = vis.get_surface_override_material(0) as ShaderMaterial
	var shader_ok: bool = mat != null and mat.shader != null \
		and str(mat.shader.resource_path).ends_with("tat_vine_lock.gdshader") \
		and (mat.get_shader_parameter("vine_color") as Color).is_equal_approx(Color(0.1334, 1.0, 0.0, 1.0))
	_check(vis_ok, "vine_visual_pins", "probe_p1_ward QuadMesh pins")
	_check(shader_ok, "vine_shader_pins", "gdshader + vine_color pins")
	var box_shape: BoxShape3D = null
	var blocker: StaticBody3D = vine.get_node_or_null("VineBlocker") as StaticBody3D
	if blocker != null:
		var cs: CollisionShape3D = blocker.get_node_or_null("VineBox") as CollisionShape3D
		if cs != null and cs.shape is BoxShape3D:
			box_shape = cs.shape as BoxShape3D
	_check(
		box_shape != null and box_shape.size.is_equal_approx(Vector3(0.08, 3.36, 2.56)),
		"vine_blocker_pins",
		"VineBox pins",
	)
	var root3d: Node3D = vine.get_node_or_null("Vine3D") as Node3D
	var strands: int = 0
	var thorns_ok: bool = true
	if root3d != null:
		for child: Node in root3d.get_children():
			if child.name == "ThornVine":
				strands += 1
				var thorns: int = 0
				for t: Node in child.get_children():
					if t.name == "Thorn":
						thorns += 1
				thorns_ok = thorns_ok and thorns == 3
				if child is MeshInstance3D and (child as MeshInstance3D).mesh is CylinderMesh:
					var vm: Material = ((child as MeshInstance3D).mesh as CylinderMesh).material
					if vm is StandardMaterial3D:
						thorns_ok = thorns_ok and (vm as StandardMaterial3D).albedo_color.is_equal_approx(VINE_GREEN)
	_check(
		root3d != null and strands == 5 and thorns_ok and root3d.visible == false,
		"vine_3d_meshes",
		"5 thorny strands emerald, hidden",
	)
	vine.call("activate")
	_check(
		root3d != null and root3d.visible and vis != null and vis.visible,
		"vine_activate",
		"3D + quad together",
	)
	vine.call("shatter")
	_check(
		root3d != null and not root3d.visible and vis != null and not vis.visible,
		"vine_shatter",
		"both hidden",
	)


func _test_xray() -> void:
	var xray: GDScript = load(XRAY_SCRIPT) as GDScript
	var scr: GDScript = load(GUARD_SCRIPT) as GDScript
	var guard: CharacterBody3D = scr.new() as CharacterBody3D
	_arena.add_child(guard)
	await process_frame
	xray.call("set_belt_key_icon", guard, true)
	var icon: MeshInstance3D = guard.get_node_or_null("BeltKeyIcon") as MeshInstance3D
	var icon_ok: bool = icon != null and icon.visible and (absf(icon.position.y - 1.0) <= 0.01)
	if icon_ok and icon.mesh is QuadMesh:
		var im: Material = (icon.mesh as QuadMesh).material
		if im is StandardMaterial3D:
			var ism: StandardMaterial3D = im as StandardMaterial3D
			icon_ok = ism.no_depth_test and ism.render_priority == 12 \
				and ism.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED \
				and ism.albedo_color.is_equal_approx(BELT_RED)
		else:
			icon_ok = false
	_check(icon_ok, "xray_belt_key", "crimson billboard hip icon")
	xray.call("set_belt_key_icon", guard, false)
	_check(icon != null and icon.visible == false, "xray_belt_key_off", "icon hides")
	# INF-H04: guard_ai drives the same icon from its live carried pocket.
	guard.call(
		"set_carried_item",
		{ "id": "key_c1_test", "name": "Test Key", "kind": "key", "value": 1 },
	)
	_check(
		icon != null and icon.visible,
		"xray_belt_key_guard_carry",
		"guard carry path shows icon",
	)
	guard.call("set_carried_item", {})
	_check(
		icon != null and icon.visible == false,
		"xray_belt_key_guard_clear",
		"emptied pocket hides icon",
	)
	xray.call("set_guard_silhouette", guard, true)
	var overlaid: int = 0
	for child: Node in guard.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = child as GeometryInstance3D
		if gi.material_overlay != null and gi.has_meta("_xray_sil_on"):
			var om: Material = gi.material_overlay
			if (om is StandardMaterial3D
					and (om as StandardMaterial3D).albedo_color.is_equal_approx(SIL_GREEN)):
				overlaid += 1
	_check(overlaid > 0, "xray_silhouette", "emerald occluded silhouette")
	xray.call("set_guard_silhouette", guard, false)
	var leaked: int = 0
	for child2: Node in guard.find_children("*", "GeometryInstance3D", true, false):
		if (child2 as GeometryInstance3D).has_meta("_xray_sil_on"):
			leaked += 1
	_check(leaked == 0, "xray_silhouette_off", "materials restored cleanly")


class C1MockPawn extends CharacterBody3D:
	var health: float = 100.0
	var flashed: bool = false
	var flash_color: Color = Color(0, 0, 0, 0)

	func take_damage(amount: float, _source: String = "") -> void:
		health -= amount

	func trigger_damage_flash(c: Color) -> void:
		flashed = true
		flash_color = c
