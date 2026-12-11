extends SceneTree
## Cycle-4 audit2 B3 (physics) regression legs, each tied to a finding in
## docs/loop/cycle4_correctness/audit2_physics.md. Test-first: every leg here
## FAILs on the pre-fix HEAD (gravity 9.8, Spider capsule for all thieves,
## sprint any-direction, scramble datum dropped, wire length absent, layer-32
## sight mask, mesh->physmat join absent).
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_physics_b3.gd

const AuthoredCollisionScript: GDScript = preload("res://src/core/collision/authored_collision.gd")
const SurfaceResolverScript: GDScript = preload("res://src/stealth/surface_resolver.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _approx(v: Variant, want: float) -> bool:
	return v != null and (v is int or v is float) and is_equal_approx(float(v), want)


func _add_box(parent: Node, pos: Vector3, sz: Vector3, layer: int = 1, profile_meta: String = "", phys_meta: String = "") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = layer
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	if profile_meta != "":
		cs.set_meta("ue_profile", profile_meta)
	if phys_meta != "":
		cs.set_meta("surface_type", phys_meta)
	cs.set_meta("ue_mesh", "/Game/Test/SM_Stone_Block")
	sb.add_child(cs)
	sb.position = pos
	parent.add_child(sb)
	return sb


func _capsule(player: CharacterBody3D) -> CapsuleShape3D:
	var cs: CollisionShape3D = player.get("col_shape") as CollisionShape3D
	if cs == null:
		return null
	return cs.shape as CapsuleShape3D


func _make_player(arena: Node3D, thief: String) -> CharacterBody3D:
	var gs: Node = root.get_node_or_null("/root/GameState")
	gs.set("thief_id", thief)
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	player.set_physics_process(false)
	arena.add_child(player)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation = Vector3.ZERO
	return player


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs == null:
		printerr("FAIL: GameState autoload missing")
		fails += 1
		quit(1)
		return
	gs.set("state", "playing")
	gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "B3Arena"
	root.add_child(arena)
	_add_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))

	# -- B3-01 gravity: authored DefaultGravityZ=-1500 cm/s^2 = 15.0 m/s^2
	# (extracted/raw/TAT/Config/DefaultEngine.ini:654). JumpZVelocity 550 cm/s
	# proven (BP_Player_Base.json:10828): UE apex ~100.8 cm, port-at-9.8 ~154 cm.
	var spider: CharacterBody3D = _make_player(arena, "spider")
	await process_frame
	await process_frame
	var g: float = float(spider.get("gravity"))
	var jv: float = float(spider.get("jump_velocity"))
	var vy: float = jv
	var apex: float = 0.0
	var y: float = 0.0
	var dt: float = 1.0 / 60.0
	for _i: int in range(240):
		vy -= g * dt
		y += vy * dt
		apex = maxf(apex, y)
		if vy < 0.0 and y <= 0.0:
			break
	_check(_approx(spider.get("gravity"), 15.0) and apex > 0.92 and apex < 1.10,
		"B3-01 gravity=15.0 (INI DefaultGravityZ=-1500 :654), discrete jump apex %.3f m in (0.92,1.10)" % apex,
		"B3-01 gravity MISMATCH: gravity=" + str(g) + " jump_v=" + str(jv) + " apex=" + str(snappedf(apex, 0.01)) + " (want 15.0 / ~1.01)")

	# -- B3-04 binding sample: exports come from character_movement.json rows.
	_check(_approx(spider.get("walk_speed"), 3.6) and _approx(spider.get("crouch_speed"), 1.8)
			and _approx(spider.get("jump_velocity"), 5.5) and _approx(spider.get("sprint_speed"), 5.4),
		"B3-04 walk/crouch/jump/sprint bound from character_movement.json (3.6/1.8/5.5/5.4)",
		"B3-04 binding drift: walk=" + str(spider.get("walk_speed")) + " crouch=" + str(spider.get("crouch_speed"))
			+ " jump=" + str(spider.get("jump_velocity")) + " sprint=" + str(spider.get("sprint_speed")))

	# -- B3-03 sprint increments: VALUES proven, gating STILL_UNVERIFIED.
	# Rule-3 relabel pin: SprintSpeedIncrementBase/Forward=90.0 cm/s is
	# dump-proven (extracted/json/Character/Player/BP_Player_Base.json:
	# 10686-10687, CharMoveComp[133]; CXX OSECore.hpp:3076-3077 =
	# 0.9/0.9 m/s in generated character_movement.json; producer sum
	# 360+90+90=5.4 at tools/parse_gameplay.py:110 is assumed). No
	# bytecode/live read proves sum-vs-forward-only/dot-gating
	# (audit2_physics.md:83-88; verification_physics_devices.md:66-76;
	# dump2 REPORT §5: Ghidra absent, DoorProject.gpr absent; live
	# oracle_cdo.jsonl:6 UNRESIDENT reads=[]; no SprintSpeed/MaxWalkSpeed
	# key in shipped INIs). The former test_sprint_speed_for_dot seam
	# expectation never existed in code (repo grep + git log -S empty) —
	# test-leg-written-ahead, not a regression. Pinned as-is: bound
	# increments 0.9/0.9 and any-direction sprint_speed 5.4 (applied at
	# thief_character.gd:2990-2991, unchanged). STILL_UNVERIFIED:
	# forward-gating semantics; closer = native CharMoveComp bytecode
	# (Ghidra) or a live read of the sprint path. No dot threshold
	# invented here.
	_check(_approx(spider.get("_sprint_inc_base_m_s"), 0.9)
			and _approx(spider.get("_sprint_inc_fwd_m_s"), 0.9)
			and _approx(spider.get("sprint_speed"), 5.4)
			and _approx(spider.get("walk_speed"), 3.6),
		"B3-03 sprint increments bound 0.9/0.9 + sprint 5.4 as-is (values dump-proven BP_Player_Base.json:10686-10687; gating STILL_UNVERIFIED)",
		"B3-03 sprint binding drift: inc_base=" + str(spider.get("_sprint_inc_base_m_s"))
			+ " inc_fwd=" + str(spider.get("_sprint_inc_fwd_m_s")) + " sprint=" + str(spider.get("sprint_speed"))
			+ " walk=" + str(spider.get("walk_speed")))

	# -- B3-06 carry cap drains nothing: GE SprintingDisabled (x0.6 carry).
	var drain_capped: Variant = spider.call("_sprint_drain_allowed", true, 0.6) if spider.has_method("_sprint_drain_allowed") else null
	var drain_free: Variant = spider.call("_sprint_drain_allowed", true, 1.0) if spider.has_method("_sprint_drain_allowed") else null
	var drain_off: Variant = spider.call("_sprint_drain_allowed", false, 1.0) if spider.has_method("_sprint_drain_allowed") else null
	_check(drain_capped == false and drain_free == true and drain_off == false,
		"B3-06 sprint drain gated off while carry-capped (SprintingDisabled), on when free",
		"B3-06 drain gate wrong: capped=" + str(drain_capped) + " free=" + str(drain_free) + " off=" + str(drain_off))

	# -- B3-02 Spider capsule/eyes (authored Spider hh89, eye 77.875/38.875).
	var cap_s: CapsuleShape3D = _capsule(spider)
	var head_s: Node3D = spider.get("head") as Node3D
	_check(cap_s != null and is_equal_approx(cap_s.height, 1.78)
			and head_s != null and is_equal_approx(head_s.position.y, 1.66875)
			and _approx(spider.call("body_height_m"), 1.78),
		"B3-02 spider capsule 1.78 m, stand head 1.66875 (BP_Player_Thief_Spider hh89)",
		"B3-02 spider capsule wrong: h=" + str(cap_s.height if cap_s != null else -1.0)
			+ " head_y=" + str(head_s.position.y if head_s != null else -1.0))

	# -- B3-15/16 mantle + latch bindings from generated rows.
	_check(_approx(spider.get("_mantle_max_height_m"), 4.0) and _approx(spider.get("_mantle_max_angle_deg"), 25.0)
			and spider.get("_allow_mantle_from_crouch") == true and _approx(spider.get("_ledge_climb_max_m"), 2.5)
			and _approx(spider.get("_wall_climb_accel_m_s2"), 12.0),
		"B3-15/16 mantle limits + ledge max + climb accel bound from JSON (4.0/25/true/2.5/12.0)",
		"B3-15/16 mantle binding missing: h=" + str(spider.get("_mantle_max_height_m")) + " ang=" + str(spider.get("_mantle_max_angle_deg"))
			+ " crouch=" + str(spider.get("_allow_mantle_from_crouch")) + " ledge=" + str(spider.get("_ledge_climb_max_m"))
			+ " accel=" + str(spider.get("_wall_climb_accel_m_s2")))

	# -- B3-17 zipwire bindings incl authored CT_WireLength rank-0 datum (10 m).
	_check(_approx(spider.get("_wire_range_m"), 20.0) and _approx(spider.get("_wire_pull_speed_m_s"), 23.0)
			and _approx(spider.get("_wire_max_charges"), 4.0) and _approx(spider.get("_wire_length_m"), 10.0),
		"B3-17 zipwire range/pull/charges bound from player_tools.json; CT_WireLength rank0=10.0 m datum present",
		"B3-17 zipwire binding missing: range=" + str(spider.get("_wire_range_m")) + " pull=" + str(spider.get("_wire_pull_speed_m_s"))
			+ " charges=" + str(spider.get("_wire_max_charges")) + " wirelen=" + str(spider.get("_wire_length_m")))

	# -- B3-12/13 scramble full authored row + ST13 datum consumed via seam.
	var scr: Dictionary = spider.call("test_scramble_settings_for", "Lattice") as Dictionary if spider.has_method("test_scramble_settings_for") else {}
	_check(_approx(scr.get("min_ceiling_clearance_m"), 2.25) and _approx(scr.get("max_camera_pitch_deg"), -30.0)
			and _approx(scr.get("expiration_delay_s"), 0.05) and _approx(scr.get("min_stop_speed_m_s"), 1.0)
			and _approx(scr.get("start_boost_height_m"), 0.0) and scr.get("jump_enabled") == false
			and _approx(scr.get("scramble_speed_m_s"), 2.5),
		"B3-13 scramble row carries ceiling/pitch/expiry/velocity-window/boost/jump fields (Lattice ST12)",
		"B3-13 scramble datum dropped: " + str(scr))
	var wc_ivy: Dictionary = spider.call("test_wall_climb_speeds_for", "Ivy") as Dictionary if spider.has_method("test_wall_climb_speeds_for") else {}
	_check(_approx(wc_ivy.get("dash_speed_m_s"), 1.25) and _approx(wc_ivy.get("sustained_speed_m_s"), 1.25)
			and _approx(wc_ivy.get("dash_duration_s"), 0.1),
		"B3-12 ST13 wall-climb datum exposed via seam (Ivy 1.25/1.25/0.1)",
		"B3-12 ST13 seam missing/wrong: " + str(wc_ivy))
	spider.queue_free()
	await process_frame
	await process_frame

	# -- B3-02 Chameleon inherits Base capsule/eyes (hh91, eye 79.625/38.625:
	# stand head 1.70625, crouch head 0.88625, body 1.82; BP_Player_Base).
	var cham: CharacterBody3D = _make_player(arena, "chameleon")
	await process_frame
	await process_frame
	var cap_c: CapsuleShape3D = _capsule(cham)
	var head_c: Node3D = cham.get("head") as Node3D
	_check(cap_c != null and is_equal_approx(cap_c.height, 1.82)
			and head_c != null and is_equal_approx(head_c.position.y, 1.70625)
			and _approx(cham.call("body_height_m"), 1.82)
			and _approx(cham.get("_crouch_head_h"), 0.88625),
		"B3-02 chameleon Base capsule 1.82 m, stand head 1.70625, crouch head 0.88625",
		"B3-02 chameleon uses Spider capsule: h=" + str(cap_c.height if cap_c != null else -1.0)
			+ " head_y=" + str(head_c.position.y if head_c != null else -1.0)
			+ " body=" + str(cham.call("body_height_m")) + " crouch_head=" + str(cham.get("_crouch_head_h")))
	cham.queue_free()
	await process_frame
	await process_frame

	# -- B3-23/24 sensory masks: sight includes QueryOnly layer 32 (HidingSpot
	# blocks Visibility, DefaultEngine.ini:708); hearing stays AOE (32 excluded).
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var guard_consts: Dictionary = guard_script.get_script_constant_map()
	var sight_mask: int = int(guard_consts.get("SIGHT_MASK", -1))
	var light_script: GDScript = load("res://src/stealth/light_probe.gd") as GDScript
	var light_mask: int = int((light_script.get_script_constant_map()).get("OCCLUSION_MASK", -1))
	var hearing_script: GDScript = load("res://src/ai/hearing_occlusion.gd") as GDScript
	var hearing_mask: int = int((hearing_script.get_script_constant_map()).get("WORLD_MASK", -1))
	_check((sight_mask & 32) != 0 and (sight_mask & 1) != 0 and (sight_mask & 2) != 0 and (sight_mask & 4) != 0
			and light_mask == 33 and hearing_mask == 1,
		"B3-23 sight mask includes layer32+world+player+guard (%d), light=1|32 (%d), hearing=AOE world-only (%d)" % [sight_mask, light_mask, hearing_mask],
		"B3-23 mask matrix wrong: sight=" + str(sight_mask) + " light=" + str(light_mask) + " hearing=" + str(hearing_mask))

	# -- B3-24 profile-transparent ray filter (BlockAllExceptVision/SemiSolid
	# ignore Visibility INI:725-729; ExceptAOE ignores AOE INI:701).
	var sr: RefCounted = SurfaceResolverScript.new() as RefCounted
	var space: PhysicsDirectSpaceState3D = arena.get_world_3d().direct_space_state
	var semi: StaticBody3D = _add_box(arena, Vector3(0.0, 1.0, -3.0), Vector3(4.0, 4.0, 1.0), 1, "SemiSolidWall")
	await physics_frame
	await physics_frame
	var vis_transparent: Array = ["BlockAllExceptVision", "BlockAllExceptVisionDynamic", "SemiSolidWall", "SemiSolidWallDynamic"]
	var through_semi: Variant = sr.call("ray_blocked", space, Vector3(0, 1, 0), Vector3(0, 1, -10), [], 39, vis_transparent)
	_check(through_semi == false,
		"B3-24 sight ray passes SemiSolidWall body (Visibility Ignore), got blocked=" + str(through_semi),
		"B3-24 sight ray blocked by SemiSolidWall: " + str(through_semi))
	semi.queue_free()
	await physics_frame
	var normal_wall: StaticBody3D = _add_box(arena, Vector3(0.0, 1.0, -3.0), Vector3(4.0, 4.0, 1.0), 1, "BlockAll")
	await physics_frame
	await physics_frame
	var at_normal: Variant = sr.call("ray_blocked", space, Vector3(0, 1, 0), Vector3(0, 1, -10), [], 39, vis_transparent)
	normal_wall.queue_free()
	await physics_frame
	var bush: StaticBody3D = _add_box(arena, Vector3(0.0, 1.0, -3.0), Vector3(4.0, 4.0, 1.0), 32, "HidingSpot")
	await physics_frame
	await physics_frame
	var at_bush: Variant = sr.call("ray_blocked", space, Vector3(0, 1, 0), Vector3(0, 1, -10), [], 39, vis_transparent)
	_check(at_normal == true and at_bush == true,
		"B3-23/24 sight ray blocked by BlockAll and by layer-32 HidingSpot bush",
		"B3-23/24 sight block wrong: normal=" + str(at_normal) + " bush=" + str(at_bush))
	bush.queue_free()
	await physics_frame

	# -- B3-26 mesh->physmat join: authored surface stamp beats name tokens.
	var carpet_body: StaticBody3D = _add_box(arena, Vector3(0.0, 1.0, -3.0), Vector3(4.0, 4.0, 1.0), 1, "", "Carpet")
	await physics_frame
	await physics_frame
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0, 1, -1), Vector3(0, 1, -6), 1, []))
	var resolved: String = str(sr.call("surface_for_hit", hit))
	_check(resolved == "Carpet",
		"B3-26 resolver honours stamped surface_type meta (Carpet over stone-named mesh)",
		"B3-26 resolver ignored physmat stamp: " + str(resolved))
	carpet_body.queue_free()
	await physics_frame
	var ac: RefCounted = AuthoredCollisionScript.new() as RefCounted
	var phys: Variant = ac.call("phys_material_for_mesh", "/Game/Art/Environment/Urban/Scaffolding/SM_Scaffolding_6x6")
	_check(phys == "MetalSheet",
		"B3-26 mesh->material->physmat join: SM_Scaffolding_6x6 -> MetalSheet",
		"B3-26 physmat join missing/wrong: " + str(phys))

	arena.queue_free()
	await process_frame
	await process_frame
	print("CYCLE4_PHYSICS_B3_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
