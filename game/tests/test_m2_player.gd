extends SceneTree
## Standalone Milestone M2 test suite (Features #7-#12 & M2<->M3/M4 Interface Contracts).
## Run: flatpak run org.godotengine.Godot --headless --path game --script res://tests/test_m2_player.gd
##
## H-H30 / H-C06 pin: no `--fixed-fps` dependency. The runner must not pin a
## fixed frame rate for this suite: the M2.3 settle gate is wall-clock based
## (M2_FP_ANIM_BLEND_S / M2_SETTLE_MAX_WAIT_S below), so fixed and uncapped
## hosts converge on the same pose. Do not re-add a `--fixed-fps 10` pin.

## The equip crossfade window in thief_character.gd (FP_ANIM_BLEND = 0.2 s).
## The M2.3 settle loop must not accept a pose until this much animation time
## has elapsed, or a fast headless host samples the pre-blend idle pose.
const M2_FP_ANIM_BLEND_S: float = 0.2
## Wall-clock cap for the settle loop. Frame-count caps are fps-dependent (60
## frames is < 0.2 s at high frame rates); a wall cap always covers the blend,
## and the safety frame bound is sized for high frame rates (>1000 fps).
const M2_SETTLE_MAX_WAIT_S: float = 2.0
const M2_SETTLE_MAX_FRAMES: int = 2400

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _add_static_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var SmokeProjScript: GDScript = load("res://src/player/smoke_projectile.gd") as GDScript
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	# 0. Generated gameplay JSON exports (tools/parse_gameplay.py)
	var cm_doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/generated/gameplay/character_movement.json"))
	var pt_doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/generated/gameplay/player_tools.json"))
	var cm_p: Dictionary = (cm_doc as Dictionary).get("player", {}) if cm_doc is Dictionary else {}
	var pt_zw: Dictionary = (pt_doc as Dictionary).get("zipwire", {}) if pt_doc is Dictionary else {}
	var pt_sb: Dictionary = (pt_doc as Dictionary).get("smoke_bomb", {}) if pt_doc is Dictionary else {}
	var json_ok: bool = is_equal_approx(float(cm_p.get("mantle_max_height_m", 0.0)), 4.0) \
		and is_equal_approx(float(cm_p.get("mantle_max_angle_deg", 0.0)), 25.0) \
		and cm_p.get("allow_mantle_from_crouch", false) == true \
		and is_equal_approx(float(cm_p.get("wall_climb_speed_m_s", 0.0)), 2.5) \
		and is_equal_approx(float(pt_zw.get("crank_duration_s", 0.0)), 6.0) \
		and is_equal_approx(float(pt_zw.get("crank_min_time_s", 0.0)), 0.5) \
		and is_equal_approx(float(pt_sb.get("initial_speed_m_s", 0.0)), 30.0) \
		and is_equal_approx(float(pt_sb.get("bounciness", 0.0)), 0.064) \
		and is_equal_approx(float(pt_sb.get("destroy_delay_s", 0.0)), 0.5)
	_check(json_ok, "M2.0 parse_gameplay.py exports mantle/climb/crank/smoke_bomb constants",
		"M2.0 parse_gameplay.py missing expected keys: cm=" + str(cm_p) + " zw=" + str(pt_zw) + " sb=" + str(pt_sb))

	# Issue #92: the authored wall-climb gate must be exported (flag + raw
	# SurfaceTypeNN keys + resolved Lattice/Ivy/ClimbablePipe names + the Ivy
	# 125 cm/s per-surface override at the authored 0.1 s dash duration).
	var wc_raw: Array = cm_p.get("wall_climbable_surfaces", [])
	var wc_names: Array = cm_p.get("wall_climbable_surface_names", [])
	var wc_by_name: Dictionary = cm_p.get("surface_wall_climb_by_name", {})
	var wc_ivy: Dictionary = wc_by_name.get("Ivy", {})
	var gate_ok: bool = cm_p.get("wall_climb_only_on_some_surfaces", false) == true \
		and wc_raw == ["SurfaceType12", "SurfaceType13", "SurfaceType24"] \
		and wc_names == ["Lattice", "Ivy", "ClimbablePipe"] \
		and is_equal_approx(float(wc_ivy.get("dash_speed_m_s", 0.0)), 1.25) \
		and is_equal_approx(float(wc_ivy.get("wall_climb_speed_m_s", 0.0)), 1.25) \
		and is_equal_approx(float(cm_p.get("wall_climb_dash_duration_s", 0.0)), 0.1)
	_check(gate_ok, "M2.0b parse_gameplay.py exports the wall-climb surface gate (flag + Lattice/Ivy/ClimbablePipe + Ivy 125cm/s)",
		"M2.0b wall-climb gate missing: raw=" + str(wc_raw) + " names=" + str(wc_names) + " ivy=" + str(wc_ivy))

	# 0b. World FOV is the authored UE 85 deg horizontal angle converted to the
	# vertical angle at 16:9 (54.54 deg). Sprint feedback stays +4, and the
	# first-person viewmodel lock stays 85 deg (vm-only, not the world).
	var vfov_deg: float = float(ThiefScript.CAMERA_FOV)
	var hfov_deg: float = rad_to_deg(2.0 * atan(tan(deg_to_rad(vfov_deg) * 0.5) * (16.0 / 9.0)))
	var sprint_fov: float = float(ThiefScript.CAMERA_FOV_SPRINT)
	var vm_fov: float = float(ThiefScript.FP_VM_FOV_DEG)
	var fov_ok: bool = absf(vfov_deg - 54.54) < 0.01 \
		and absf(hfov_deg - 85.0) < 0.1 \
		and absf(sprint_fov - (vfov_deg + 4.0)) < 0.001 \
		and absf(vm_fov - 85.0) < 0.001
	_check(fov_ok, "M2.9 world FOV 54.54 vertical = 85 horizontal at 16:9 (h=" + str(snappedf(hfov_deg, 0.01)) + ", sprint=" + str(snappedf(sprint_fov, 0.01)) + ", vm=85)",
		"M2.9 FOV failed: v=" + str(vfov_deg) + " h=" + str(hfov_deg) + " sprint=" + str(sprint_fov) + " vm=" + str(vm_fov))

	# Create world arena for player tests
	var arena := Node3D.new()
	arena.name = "M2Arena"
	root.add_child(arena)
	# Floor slab
	_add_static_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))

	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	# Entering the tree re-enables the physics process; disable after add so
	# the stationary 1P-anim checks do not pick up gravity/steering velocity.
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	# 1. Feature #8: 1P arms real GLB, upright orientation, PBR + VM ShaderMaterial
	var real_arms: bool = player.is_test_fp_use_real_arms() == true
	var arm_holder: Node3D = player.get_test_fp_arm_holder() as Node3D
	var body_upper: Node3D = arm_holder.get_node_or_null("BodyUpper1P") as Node3D if arm_holder != null else null
	var arms_yaw_ok: bool = body_upper != null and is_equal_approx(
		body_upper.rotation_degrees.y,
		180.0,
	) and absf(body_upper.rotation_degrees.x) < 0.1
	var arm_vm_surfaces: int = 0
	var arm_tex_surfaces: int = 0
	if body_upper != null:
		for ch: Node in body_upper.find_children("*", "MeshInstance3D", true, false):
			var mi := ch as MeshInstance3D
			if mi != null and mi.mesh != null:
				for s: int in range(mi.mesh.get_surface_count()):
					var sm := mi.get_surface_override_material(s) as ShaderMaterial
					if sm != null and is_equal_approx(
						float(sm.get_shader_parameter("vm_fov_deg")),
						85.0,
					):
						arm_vm_surfaces += 1
						if sm.get_shader_parameter("albedo_tex") != null:
							arm_tex_surfaces += 1
	_check(real_arms and arms_yaw_ok and arm_vm_surfaces >= 2 and arm_tex_surfaces >= 2,
		"M2.1 1P BodyUpper1P real arms upright (yaw=180) with PBR + VM isolation (" + str(arm_vm_surfaces) + " surfaces)",
		"M2.1 1P arms check failed: real=" + str(real_arms) + " yaw_ok=" + str(arms_yaw_ok) + " vm=" + str(arm_vm_surfaces) + " tex=" + str(arm_tex_surfaces))

	# 2. Feature #7: All 6 tools load real GLBs at scale 1.0, socket roll -90, PBR + VM isolation
	var fallback_names: Array[String] = ["ZipwireBody", "SmokeBomb", "SapVial", "FairyOrb", "BlackjackHandle"]
	var all_tools: Array[String] = ["zipwire", "smoke_bomb", "slithersap", "blackjack", "fairy", "vistara_diamond"]
	var tools_ok: bool = true
	var tools_dbg: String = ""
	var bj_ok: bool = false
	var vistara_ok: bool = false
	var fairy_ok: bool = false
	for tid: String in all_tools:
		player.call("equip_tool", tid)
		await process_frame
		var troot: Node3D = player.get("fp_tool_root") as Node3D
		if troot == null or troot.get_child_count() == 0:
			tools_ok = false
			tools_dbg += tid + ":empty "
			continue
		var inst := troot.get_child(0) as Node3D
		var is_fallback: bool = false
		for fn: String in fallback_names:
			if troot.get_node_or_null(fn) != null:
				is_fallback = true
		var scale_ok: bool = inst != null and inst.scale.is_equal_approx(Vector3.ONE)
		var roll_ok: bool = inst != null and is_equal_approx(inst.rotation_degrees.x, -90.0)
		var vm_cnt: int = 0
		var surface_mats: Array = []
		for ch: Node in troot.find_children("*", "MeshInstance3D", true, false):
			var mi := ch as MeshInstance3D
			if mi != null and mi.mesh != null:
				for s: int in range(mi.mesh.get_surface_count()):
					var sm := mi.get_surface_override_material(s) as ShaderMaterial
					if sm != null and is_equal_approx(
						float(sm.get_shader_parameter("vm_fov_deg")),
						85.0,
					):
						vm_cnt += 1
						surface_mats.append(sm)
		if is_fallback or not scale_ok or not roll_ok or vm_cnt == 0:
			tools_ok = false
			tools_dbg += tid + "(fb=" + str(is_fallback) + ",sc=" + str(scale_ok) + ",rl=" + str(roll_ok) + ",vm=" + str(vm_cnt) + ") "
		if tid == "blackjack" and surface_mats.size() >= 1:
			var bsm := surface_mats[0] as ShaderMaterial
			bj_ok = bsm.get_shader_parameter("albedo_tex") != null \
				and bsm.get_shader_parameter("orm_tex") != null \
				and is_equal_approx(float(bsm.get_shader_parameter("metallic_val")), 1.0)
		if tid == "vistara_diamond" and surface_mats.size() >= 2:
			var g0 := surface_mats[0] as ShaderMaterial
			var g1 := surface_mats[1] as ShaderMaterial
			vistara_ok = g0.shader != g1.shader and g1.get_shader_parameter("albedo_tex") != null and float(g0.get_shader_parameter("fresnel_strength")) > 0.5
		if tid == "fairy" and surface_mats.size() >= 5:
			var f0 := surface_mats[0] as ShaderMaterial
			var f2 := surface_mats[2] as ShaderMaterial
			fairy_ok = f0.get_shader_parameter("use_albedo_tex") == false and f2.get_shader_parameter("use_albedo_tex") == false
	_check(tools_ok and bj_ok and vistara_ok and fairy_ok,
		"M2.2 All 6 1P tool GLBs loaded (scale=1, roll=-90, VM ShaderMaterial, Blackjack/Vistara/Fairy PBR verified)",
		"M2.2 Tool GLB check failed: " + tools_dbg + " bj=" + str(bj_ok) + " vistara=" + str(vistara_ok) + " fairy=" + str(fairy_ok))

	# 3. Feature #8: Stationary 1P animations & bone in camera front (-Z)
	player.call("equip_tool", "zipwire")
	# Issue #81 / H-C06: equip starts the 0.2 s FP_ANIM_BLEND crossfade, so one
	# headless frame used to sample the blend midpoint (a host-pacing
	# measurement: idle z≈-0.037 vs settled z≈-0.094). The Wave 0 "3 stable
	# frames" loop could still exit before 0.2 s had elapsed on a fast host,
	# because frames were counted without regard to time. Gate the stable exit
	# on >= 0.2 s of wall time (the clock the blend advances on), advance the
	# player explicitly through the window where available, and cap the wait by
	# wall time (not a frame count) so the bound holds at any frame rate.
	# The z < -0.05 bound below is unchanged.
	var settle_start_usec: int = Time.get_ticks_usec()
	var settle_cam: Camera3D = player.get("cam") as Camera3D
	var settle_root: Node3D = player.get("fp_tool_root") as Node3D
	var settle_ap: AnimationPlayer = player.get("fp_anim_player") as AnimationPlayer
	if settle_ap != null and settle_ap.is_playing():
		settle_ap.advance(M2_FP_ANIM_BLEND_S)
	var settle_prev_z: float = 999.0
	var settle_stable: int = 0
	var settle_elapsed: float = 0.0
	var settle_frames: int = 0
	var settle_converged: bool = false
	while settle_frames < M2_SETTLE_MAX_FRAMES and settle_elapsed < M2_SETTLE_MAX_WAIT_S:
		await process_frame
		settle_frames += 1
		settle_elapsed = float(Time.get_ticks_usec() - settle_start_usec) / 1_000_000.0
		if settle_cam != null and settle_root != null and is_instance_valid(settle_root):
			var settle_z: float = settle_cam.to_local(settle_root.global_position).z
			if settle_elapsed >= M2_FP_ANIM_BLEND_S and absf(settle_z - settle_prev_z) < 0.0005:
				settle_stable += 1
				if settle_stable >= 3:
					settle_converged = true
					break
			else:
				settle_stable = 0
			settle_prev_z = settle_z
	_check(settle_converged,
		"M2.3 1P zipwire pose converged in " + str(snappedf(settle_elapsed, 0.001)) + "s (stable=" + str(settle_stable) + ")",
		"M2.3 1P zipwire pose did not converge before deadline: elapsed=" + str(snappedf(settle_elapsed, 0.001)) + "s stable=" + str(settle_stable) + " frames=" + str(settle_frames))
	var ap: AnimationPlayer = player.get("fp_anim_player") as AnimationPlayer
	var zw_idle_clip: String = str(player.get_test_fp_current_clip())
	var zw_playing: bool = ap != null and ap.is_playing() and zw_idle_clip == "AN_ThiefNisha_Zipwire_StandIdle"
	var cam: Camera3D = player.get("cam") as Camera3D
	var troot_now: Node3D = player.get("fp_tool_root") as Node3D
	var tool_in_cam: Vector3 = cam.to_local(troot_now.global_position) if (cam != null and troot_now != null) else Vector3.ZERO
	var tool_front_ok: bool = tool_in_cam.z < -0.05 and tool_in_cam.z > -1.0
	player.call("equip_tool", "smoke_bomb")
	await process_frame
	var sb_idle_ok: bool = str(player.get_test_fp_current_clip()) == "AN_SmokeBomb__Idle"
	player.set("disguise_active", true)
	player.set("is_crouching", true)
	# H-H30: drive the public engine entrypoint instead of the private tick.
	# `_update_fp_anim_state()` runs every `_process` frame in production, so
	# one real frame applies the disguise/crouch clip change identically.
	await process_frame
	var disg_clip_ok: bool = str(player.get_test_fp_current_clip()) == "AN_Disguise_Crouch_Idle_1P"
	player.set("disguise_active", false)
	player.set("is_crouching", false)
	_check(zw_playing and tool_front_ok and sb_idle_ok and disg_clip_ok,
		"M2.3 1P anims stay active stationary (zipwire/smoke/disguise) & tool in camera front z=" + str(snappedf(tool_in_cam.z, 0.001)),
		"M2.3 1P anim check failed: zw=" + str(zw_playing) + "(" + zw_idle_clip + ") cam_pos=" + str(tool_in_cam) + " sb=" + str(sb_idle_ok) + " disg=" + str(disg_clip_ok))

	# 4. Feature #9: Equip state machine, Vistara Diamond ThiefVision & M2<->M3 Interface Contracts
	var equipped_events: Array = []
	player.connect("tool_equipped", func(tid: String, slot_idx: int) -> void:
		equipped_events.append([tid, slot_idx])
	)
	# Sprint Wave-3 W2 (audit 05): Vistara is a toggle overlay (Ability_17),
	# not an equipped slot. equip_tool("vistara_diamond") toggles vision and
	# leaves equipped_tool on zipwire; the slot-4 seat reports active.
	player.call("equip_tool", "vistara_diamond")
	var tv_on_vistara: bool = player.call("is_thief_vision_active") == true
	var eq_vistara: String = str(player.call("get_equipped_tool"))
	var slots: Array = player.call("get_tool_slots") as Array
	# 05-44 (Wave-3 integration): get_tool_slots() is 1P+2S+vistara overlay —
	# no permanent slot 5; indices 0/1/3 unchanged, size 4.
	var slots_ok: bool = slots.size() == 4 \
		and str((slots[0] as Dictionary).get("id", "")) == "zipwire" \
		and str((slots[1] as Dictionary).get("id", "")) == "smoke_bomb" \
		and int((slots[3] as Dictionary).get("count", 0)) == -1 \
		and (slots[3] as Dictionary).get("active", false) == true
	var reticle: Dictionary = player.call("get_active_reticle_state") as Dictionary
	var reticle_ok: bool = str(reticle.get("mode", "")) == "vistara_diamond" \
		and reticle.has("target_valid") and reticle.has("crank_progress") \
		and reticle.has("crank_active") and reticle.get("hints") is Array
	player.call("equip_tool", "vistara_diamond")
	var tv_off_after: bool = player.call("is_thief_vision_active") == false
	player.call("equip_tool", "zipwire")
	_check(tv_on_vistara and eq_vistara == "smoke_bomb" and slots_ok and reticle_ok and tv_off_after and equipped_events.size() >= 2,
		"M2.4 Equip state machine, Vistara Diamond ThiefVision & HUD Interface Contract verified",
		"M2.4 Equip/contract failed: tv_on=" + str(tv_on_vistara) + " eq=" + eq_vistara + " slots=" + str(slots_ok) + " ret=" + str(reticle_ok) + " tv_off=" + str(tv_off_after))

	# 5. Feature #10a: Zipwire target validation, persistent cable, and [RMB] crank
	# Place an elevated ledge wall at z = -10, y = 4
	var zw_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 4.0, -10.0),
		Vector3(6.0, 6.0, 1.0),
	)
	await physics_frame
	await physics_frame
	# Aim straight at (0, 4, -10)
	var head_node: Node3D = player.get("head") as Node3D
	if head_node != null:
		head_node.rotation.x = atan2(4.0 - 1.67, 9.5)
	var valid_res: Dictionary = player.call("validate_zipwire_target") as Dictionary
	var valid_hit_ok: bool = valid_res.get("valid", false) == true
	var launched: bool = player.test_try_spider_grapple() == true
	var cable_node: MeshInstance3D = player.get_test_zipwire_cable_mesh() as MeshInstance3D
	var cable_vis: bool = cable_node != null and cable_node.visible and cable_node.top_level
	player.set("is_grappling", false)
	player.test_update_zipwire_cable()
	var cable_hid: bool = cable_node != null and not cable_node.visible
	# Crank test: partial cranks grant nothing (GA_Hotwire_Crank full-crank
	# reward only); a full 6.0s crank clears cooldown and restores +1 charge.
	player.set("wire_cooldown", 5.0)
	player.set("wire_cooldown", 5.0)
	var ch_before: int = int((player.get("charges") as Dictionary).get("grapple", 0))
	player.test_begin_wire_crank()
	player.test_tick_wire_crank(1.0, true)
	var crank_prog_mid: float = float(player.get("crank_progress"))
	var crank_ret: Dictionary = player.call("get_active_reticle_state") as Dictionary
	# Wave-3 integration (05-53): GA_Hotwire_Crank requires the cooldown
	# active — a grounded crank cannot START inside post-launch cooldown
	# (wire_cooldown=5.0 fixture above), so progress stays 0 and the channel
	# never activates. The hang-crank chain below (M2.5b) owns progress.
	var crank_active_ok: bool = crank_ret.get(
		"crank_active",
		false,
	) == false and crank_prog_mid == 0.0
	player.test_end_wire_crank()
	var cd_unchanged: bool = is_equal_approx(
		float(player.get("wire_cooldown")),
		5.0,
	) and is_equal_approx(float(player.get("wire_cooldown")), 5.0)
	player.test_begin_wire_crank()
	player.test_tick_wire_crank(6.1, true)
	var ch_after: int = int((player.get("charges") as Dictionary).get("grapple", 0))
	# H1-4: grounded crank with no cable/anchor grants nothing; only the
	# hanging crank (M2.5b below) rewards. Cooldown + charge unchanged.
	var crank_full_ok: bool = is_equal_approx(
		float(player.get("wire_cooldown")),
		5.0,
	) and ch_after == ch_before
	# Attached-crank chain: launch -> RMB attach (hang) -> crank progress and
	# height -> release holds/cable stays -> re-press resumes -> completion
	# grants the charge, hides the cable and resets the gear/crank state.
	player.set("wire_cooldown", 0.0)
	player.set("wire_cooldown", 0.0)
	(player.get("charges") as Dictionary)["grapple"] = 2
	var hang_launched: bool = player.test_try_spider_grapple() == true
	var travel_ok: bool = player.get("is_grappling") == true
	player.test_begin_wire_crank() # RMB during travel
	var hang_ok: bool = player.get("is_wire_hanging") == true and player.get("is_grappling") == false
	var hang_cable_ok: bool = cable_node != null and cable_node.visible
	var hang_start_y: float = (player as Node3D).global_position.y
	player.test_tick_wire_crank(1.0, true)
	var hang_prog: float = float(player.get("crank_progress"))
	var hang_height_ok: bool = (player as Node3D).global_position.y > hang_start_y + 0.05
	var hang_progress_ok: bool = player.get("is_wire_hanging") == true and hang_prog > 0.1 and hang_height_ok
	player.test_end_wire_crank(true) # early RMB release
	var hold_pos: Vector3 = (player as Node3D).global_position
	var hold_prog: float = float(player.get("crank_progress"))
	# H-H30: step the public engine entrypoint instead of the private tick.
	# Two real physics frames run the same `_physics_process` hang-hold path
	# (position frozen, progress frozen without RMB) with live deltas.
	# Scoped physics re-enable: the suite disables player physics at setup
	# (line ~116); the hang-hold path only runs with it on.
	player.set_physics_process(true)
	await physics_frame
	await physics_frame
	var release_ok: bool = player.get("is_wire_hanging") == true \
		and (player as Node3D).global_position.distance_to(hold_pos) < 0.001 \
		and is_equal_approx(float(player.get("crank_progress")), hold_prog) \
		and cable_node != null and cable_node.visible
	player.set_physics_process(false)
	player.test_begin_wire_crank() # re-press resumes the same channel
	var resume_ok: bool = player.get("is_wire_hanging") == true and player.is_test_cranking() == true \
		and is_equal_approx(float(player.get("crank_progress")), hold_prog)
	var ch_hang_before: int = int((player.get("charges") as Dictionary).get("grapple", 0))
	player.set("wire_cooldown", 5.0)
	player.set("wire_cooldown", 5.0)
	player.test_tick_wire_crank(6.1, true)
	var ch_hang_after: int = int((player.get("charges") as Dictionary).get("grapple", 0))
	var complete_ok: bool = player.get("is_wire_hanging") == false and player.is_test_cranking() == false \
		and is_equal_approx(float(player.get("wire_cooldown")), 0.0) \
		and ch_hang_after == mini(4, ch_hang_before + 1) \
		and cable_node != null and not cable_node.visible \
		and str(player.get_test_gear_current_clip()) == "" \
		and is_equal_approx(float(player.get("crank_progress")), 0.0)
	_check(hang_launched and travel_ok and hang_ok and hang_cable_ok and hang_progress_ok and release_ok and resume_ok and complete_ok,
		"M2.5b Zipwire attach -> hang (cable) -> crank height/progress -> release holds -> resume -> completion",
		"M2.5b attach/hang failed: launch=" + str(hang_launched) + " travel=" + str(travel_ok) + " hang=" + str(hang_ok) + " cable=" + str(hang_cable_ok) + " progress=" + str(hang_progress_ok) + "/" + str(hang_prog) + "/" + str(hang_height_ok) + " release=" + str(release_ok) + " resume=" + str(resume_ok) + " complete=" + str(complete_ok) + " charges=" + str(ch_hang_before) + "->" + str(ch_hang_after))
	zw_wall.queue_free()
	if head_node != null:
		head_node.rotation.x = 0.0
	await physics_frame
	_check(valid_hit_ok and launched and cable_vis and cable_hid and crank_active_ok and cd_unchanged and crank_full_ok,
		"M2.5 Zipwire target validation, persistent cable & [RMB] crank verified",
		"M2.5 Zipwire failed: valid=" + str(valid_hit_ok) + " launch=" + str(launched) + " cable=" + str(cable_vis) + "/" + str(cable_hid) + " crank=" + str(crank_active_ok) + "/" + str(cd_unchanged) + "/" + str(crank_full_ok))

	# 6. Feature #10b: Auto-mantle (4.0m max, 25 deg, crouch allowed) & stamina-burning wall-climb
	#    (2.5 m/s)
	var ledge: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 1.25, -1.0),
		Vector3(4.0, 2.5, 1.2),
	)
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation_degrees = Vector3.ZERO
	player.set("is_crouching", true)
	var mantle_crouch_ok: bool = player.call("try_auto_mantle") == true and player.get("is_mantling") == true
	player.set("is_mantling", false)
	player.set("is_crouching", false)
	# Off-angle > 25 deg must fail
	player.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	var mantle_angle_reject: bool = player.call("try_auto_mantle") == false
	player.rotation_degrees = Vector3.ZERO
	# Wall-climb test (airborne facing wall).
	# Issue #92 Defect1: the bare ledge box resolves to stone (no surface meta)
	# and must REJECT the climb — pre-fix it climbed every Stone/Metal/Glass
	# wall because the authored gate never left the producer. Lattice (resolved
	# name) and SurfaceType12 (raw E2E tag) accept; MetalPipe (SurfaceType3 is
	# not in the authored set) rejects. The dash lasts the authored 0.1 s: two
	# 0.05 s ticks climb, the third detaches on Lattice, while Ivy sustains the
	# authored 125 cm/s past the window.
	player.global_position = Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	var into_wall: Vector3 = Vector3(0.0, 0.0, -1.0)
	player.set("stamina", 260.0)
	var stone_climb: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var stone_still: bool = player.get("is_wall_climbing") == false
	ledge.queue_free()
	await physics_frame
	var stone_wall_box: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	var lattice_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(6.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	lattice_wall.set_meta("surface_type", "Lattice")
	var rawtag_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(-6.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	rawtag_wall.set_meta("surface_type", "SurfaceType12")
	var ivy_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(12.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	ivy_wall.set_meta("surface_type", "Ivy")
	var pipe_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(-12.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	pipe_wall.set_meta("surface_type", "MetalPipe")
	await physics_frame
	await physics_frame
	# Stone (bare box, no surface meta) must not climb.
	player.global_position = Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var stam_before: float = float(player.get("stamina"))
	var stone_rejected: bool = player.test_tick_wall_climb(0.05, into_wall) == false \
		and player.get("is_wall_climbing") == false
	var stam_after_stone: float = float(player.get("stamina"))
	# Lattice (resolved name) climbs with stamina burn at dash speed.
	player.global_position = Vector3(6.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	stam_before = float(player.get("stamina"))
	var lattice_t1: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var lattice_t2: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	# C4 authored scramble (05-17 flip): ST12 Lattice sustains 250 cm/s for
	# 120 s (BP_Player_Base.json CharMoveComp:10625; producer
	# parse_gameplay.py build_scramble_ledge) -- the former M2.6c detach pin
	# recorded the scoped-out wall-climb substitute, now deleted.
	var lattice_detach: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var stam_after: float = float(player.get("stamina"))
	var climb_vel_ok: bool = player.velocity.y > 2.4 and player.velocity.y <= 2.51
	# Raw SurfaceType12 tag (the E2E convention) climbs too.
	player.global_position = Vector3(-6.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var rawtag_climbed: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	# Ivy sustains the authored 125 cm/s past the dash window.
	player.global_position = Vector3(12.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var ivy_t1: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var ivy_t2: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var ivy_t3: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var ivy_t4: bool = player.test_tick_wall_climb(0.05, into_wall) == true
	var ivy_slow_ok: bool = absf(player.velocity.y - 1.25) < 0.05
	# MetalPipe (SurfaceType3, not climbable) rejects.
	player.global_position = Vector3(-12.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	var pipe_rejected: bool = player.test_tick_wall_climb(0.05, into_wall) == false
	stone_wall_box.queue_free()
	lattice_wall.queue_free()
	rawtag_wall.queue_free()
	ivy_wall.queue_free()
	pipe_wall.queue_free()
	await physics_frame
	_check(mantle_crouch_ok and mantle_angle_reject,
		"M2.6 Auto-mantle (crouch allowed, <=25 deg) verified",
		"M2.6 Mantle failed: mantle=" + str(mantle_crouch_ok) + " angle_rej=" + str(mantle_angle_reject))
	_check((not stone_climb) and stone_rejected and stone_still and is_equal_approx(stam_after_stone, 260.0),
		"M2.6b Stone wall (no surface meta) rejects the climb with no stamina burn",
		"M2.6b Stone climbed (issue #92): ledge_box=" + str(stone_climb) + " rejected=" + str(stone_rejected) + " still=" + str(stone_still) + " stam=260->" + str(stam_after_stone))
	# Wave2 Lane A / authored CT_StaminaSystem: Climb.Base burns 0/s, so the
	# Lattice scramble sustains with stamina unchanged. (Former expectation
	# of burn pinned the invented 5.0/s fallback; the former detach leg
	# pinned the 05-17 substitute -- flipped in Cycle-4 per above.)
	_check(lattice_t1 and lattice_t2 and lattice_detach and is_equal_approx(stam_after, stam_before) and climb_vel_ok,
		"M2.6c Lattice scrambles at authored ST12 250 cm/s with zero stamina burn (sustains past dash window)",
		"M2.6c Lattice failed: t1=" + str(lattice_t1) + " t2=" + str(lattice_t2) + " sustain=" + str(lattice_detach) + " stam=" + str(stam_before) + "->" + str(stam_after) + " vy=" + str(player.velocity.y))
	_check(rawtag_climbed and ivy_t1 and ivy_t2 and ivy_t3 and ivy_t4 and ivy_slow_ok and pipe_rejected,
		"M2.6d SurfaceType12 tag climbs, Ivy sustains 1.25 m/s past the dash, MetalPipe rejects",
		"M2.6d Surface speeds failed: raw=" + str(rawtag_climbed) + " ivy=" + str([ivy_t1, ivy_t2, ivy_t3, ivy_t4]) + " vy=" + str(player.velocity.y) + " pipe_rej=" + str(pipe_rejected))
	# Issue #92 Defect2: a 0.12 m partition with a +1.0 m floor beyond must NOT
	# mantle — the straight lerp crosses the partition (destination capsule and
	# core-path sweep reject it). Pre-fix this accepted (teleport repro).
	var partition: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 1.0, -0.58),
		Vector3(4.0, 2.0, 0.12),
	)
	var far_floor: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 0.5, -1.50),
		Vector3(4.0, 1.0, 2.4),
	)
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation_degrees = Vector3.ZERO
	player.velocity = Vector3.ZERO
	player.set("is_mantling", false)
	player.set("is_crouching", false)
	player.set("stamina", 260.0)
	var mantle_blocked: bool = player.call("try_auto_mantle") == false and player.get("is_mantling") == false
	var pos_held: bool = (player as Node3D).global_position.distance_to(Vector3(0.0, 0.05, 0.0)) < 0.01
	partition.queue_free()
	far_floor.queue_free()
	await physics_frame
	_check(mantle_blocked and pos_held,
		"M2.6e Thin partition with far floor rejects the mantle (no teleport), body holds position",
		"M2.6e Partition mantled through the wall: blocked=" + str(mantle_blocked) + " held=" + str(pos_held))

	# 7. Feature #11: Smoke Bomb ballistic projectile (30 m/s, bounciness 0.064, 0.5s delay) &
	#    trajectory arc
	var proj_consts: Dictionary = SmokeProjScript.get_script_constant_map()
	var proj_consts_ok: bool = is_equal_approx(
		float(proj_consts.get("INITIAL_SPEED_M_S", 0.0)),
		30.0,
	) \
		and is_equal_approx(float(proj_consts.get("BOUNCINESS", 0.0)), 0.064) \
		and is_equal_approx(float(proj_consts.get("DETONATE_DELAY_S", 0.0)), 0.5) \
		and is_equal_approx(float(proj_consts.get("FAILSAFE_LIFETIME_S", 0.0)), 25.0)
	if gs != null:
		gs.set("state", "playing")
	player.call("equip_tool", "smoke_bomb")
	(player.get("charges") as Dictionary)["smoke_bomb"] = 1
	# Swarm #25: arc is an aim preview — hidden on equip alone, visible only
	# while primary_action is held.
	player.test_update_smoke_trajectory()
	var traj_node: MeshInstance3D = player.get_test_smoke_traj_mesh() as MeshInstance3D
	var traj_hidden_on_equip: bool = traj_node == null or not traj_node.visible
	Input.action_press("primary_action")
	# No frame await: the player's own input handling would consume the press
	# as a throw and zero the charge before the refresh reads it.
	player.test_update_smoke_trajectory()
	# Re-fetch: the equip-only refresh above returns before creating the mesh.
	traj_node = player.get_test_smoke_traj_mesh() as MeshInstance3D
	var traj_vis: bool = traj_node != null and traj_node.visible
	Input.action_release("primary_action")
	var before_children: int = arena.get_child_count()
	player.test_use_smoke_bomb()
	await process_frame
	var spawned_proj: RigidBody3D = null
	for i: int in range(before_children, arena.get_child_count()):
		var c: Node = arena.get_child(i)
		if c is RigidBody3D and c.name.begins_with("SmokeProjectile"):
			spawned_proj = c as RigidBody3D
			break
	var proj_speed_ok: bool = spawned_proj != null and is_equal_approx(
		spawned_proj.linear_velocity.length(),
		30.0,
	)
	player.test_update_smoke_trajectory()
	var traj_hid_empty: bool = traj_node != null and not traj_node.visible
	if spawned_proj != null and is_instance_valid(spawned_proj):
		spawned_proj.queue_free()
	_check(proj_consts_ok and traj_hidden_on_equip and traj_vis and proj_speed_ok and traj_hid_empty,
		"M2.7 Smoke Bomb ballistic throw (30 m/s, bounce 0.064, 0.5s, 25 s lifespan) & trajectory arc aim-gated verified",
		"M2.7 Smoke Bomb failed: consts=" + str(proj_consts_ok) + " traj_hidden=" + str(traj_hidden_on_equip) + " traj=" + str(traj_vis) + "/" + str(traj_hid_empty) + " proj=" + str(proj_speed_ok))

	# 7b. Issue #112: authored 25 s InitialLifeSpan; the failsafe must never
	# detonate a cloud + noise mid-air (thrown_bottle silent-despawn precedent).
	# Skyward throw with zero impacts: failsafe fires -> freed, never detonated.
	var sky_proj: RigidBody3D = SmokeProjScript.new() as RigidBody3D
	arena.add_child(sky_proj)
	sky_proj.test_on_failsafe_timeout()
	var silent_ok: bool = sky_proj.is_test_detonated() == false and sky_proj.is_queued_for_deletion()
	await process_frame
	await process_frame
	silent_ok = silent_ok and not is_instance_valid(sky_proj)
	# Impacted bomb: failsafe is a backstop only; the 0.5 s impact timer detonates.
	var imp_proj: RigidBody3D = SmokeProjScript.new() as RigidBody3D
	arena.add_child(imp_proj)
	imp_proj.test_on_body_entered(null)
	var armed_ok: bool = imp_proj.is_test_impact_started() == true and not imp_proj.is_queued_for_deletion()
	await create_timer(0.8).timeout
	await process_frame
	var impact_detonated_ok: bool = armed_ok and not is_instance_valid(imp_proj)
	_check(silent_ok and impact_detonated_ok,
		"M2.7b Smoke failsafe 25 s: mid-air expiry despawns silently, impact detonates at +0.5 s",
		"M2.7b Smoke failsafe failed: silent=" + str(silent_ok) + " impact_detonated=" + str(impact_detonated_ok))

	# 8. Feature #12: Disguise Integrity Reduction (Lockpicking 5.0/s, GuardViewCone 10.0/s)
	var r_base: float = float(ThiefScript.call("disguise_drain_rate", false, false))
	var r_lock: float = float(ThiefScript.call("disguise_drain_rate", false, false, true, false))
	var r_cone: float = float(ThiefScript.call("disguise_drain_rate", false, false, false, true))
	var r_both: float = float(ThiefScript.call("disguise_drain_rate", false, false, true, true))
	player.set("disguise_active", true)
	player.set("disguise_ttl", 60.0)
	player.call("set_lockpicking_active", true)
	var lp_flag_ok: bool = player.get("is_lockpicking") == true
	player.call("set_lockpicking_active", false)
	# P1 call-order fix: external viewcone decay is queued and consumed once per
	# sustained-systems tick, and the tick always applies the base timer drain.
	player.set("disguise_integrity", 100.0)
	player.call("apply_guard_viewcone_disguise_decay", 1.0, false)
	player.test_tick_sustained_systems(1.0)
	var no_cone_drained: float = 100.0 - float(player.get("disguise_integrity"))
	player.set("disguise_integrity", 100.0)
	player.call("apply_guard_viewcone_disguise_decay", 1.0, true)
	player.test_tick_sustained_systems(1.0)
	var cone_drained: float = 100.0 - float(player.get("disguise_integrity"))
	var no_cone_ok: bool = is_equal_approx(no_cone_drained, r_base)
	var cone_drain_ok: bool = is_equal_approx(cone_drained, r_cone)
	_check(is_equal_approx(r_base, 1.0) and is_equal_approx(r_lock, 6.0) and is_equal_approx(r_cone, 11.0) and is_equal_approx(r_both, 16.0) and lp_flag_ok and no_cone_ok and cone_drain_ok,
		"M2.8 Disguise Lockpicking (5.0/s) & GuardViewCone (10.0/s) decay verified",
		"M2.8 Disguise failed: rates=" + str([r_base, r_lock, r_cone, r_both]) + " lp=" + str(lp_flag_ok) + " no_cone=" + str(no_cone_ok) + "/" + str(no_cone_drained) + " cone=" + str(cone_drain_ok) + "/" + str(cone_drained))

	# 9. RE-F-11: the authored synced takedown pair plays on the visible 3P rig.
	# The attacker half must be the stealth Atk montage (the same pair as the
	# guard's Vic half), the rig must become visible for the montage, a
	# third-person camera must take over, and stopping must restore first person.
	var td_skel: Skeleton3D = player.test_tp_crank_body_skel() as Skeleton3D
	var mesh_root: Node3D = player.get("mesh_root") as Node3D
	var cam_node: Camera3D = player.get("cam") as Camera3D
	var td_atk: String = str(ThiefScript.get_script_constant_map().get("TAKEDOWN_ATK_CLIP", ""))
	var td_playing: bool = false
	var td_visible: bool = false
	var td_cam_ok: bool = false
	var td_restored: bool = false
	if td_skel != null and mesh_root != null:
		player.test_tp_takedown_atk_start(null)
		var tp_player: AnimationPlayer = mesh_root.find_child(
			"TPTakedownPlayer",
			true,
			false,
		) as AnimationPlayer
		td_playing = tp_player != null and tp_player.current_animation == td_atk

		td_visible = mesh_root.visible and bool(player.is_test_takedown_presenting())
		var td_cam: Camera3D = player.get_node_or_null("TakedownCam") as Camera3D
		td_cam_ok = td_cam != null and td_cam.current and cam_node != null and not cam_node.current
		player.test_tp_takedown_stop()
		var leftover_cam: Camera3D = player.get_node_or_null("TakedownCam") as Camera3D
		td_restored = not bool(player.is_test_takedown_presenting()) and not mesh_root.visible \
			and cam_node != null and cam_node.current \
			and (leftover_cam == null or not leftover_cam.current)
	_check(td_skel != null and td_playing and td_visible and td_cam_ok and td_restored,
		"M2.10 synced takedown plays on the visible 3P rig (" + td_atk + ") and restores first person",
		"M2.10 takedown presentation failed: skel=" + str(td_skel) + " clip=" + str(td_playing) + " visible=" + str(td_visible) + " cam=" + str(td_cam_ok) + " restored=" + str(td_restored))

	# 10. Issue #90: the player implements the RangedAttack shock contract.
	# apply_shock() stores the authored GE_Melee_RangedAttack_Shock debuff
	# (3.0 s / x1.1, numbers owned by ranged_attack.gd), binds the authored
	# electric montage + Shocked VO event names, ticks down to expiry, and
	# makes deliver() report shock_applied=true against the real player
	# (false by construction before, when the method did not exist).
	var RangedAttackScript: GDScript = load("res://src/ai/ranged_attack.gd") as GDScript
	var shock_montage: String = str(ThiefScript.get_script_constant_map().get("SHOCK_MONTAGE", ""))
	var shock_vo: String = str(ThiefScript.get_script_constant_map().get("SHOCK_VO_EVENT", ""))
	var shock_consts_ok: bool = shock_montage == "AN_Damage_Electric_Montage" \
		and shock_vo == "Play_Player_VO_Exertion_Brawling_Damage_Shocked"
	_check(shock_consts_ok,
		"M2.11a shock binds authored montage + VO (" + shock_montage + " / " + shock_vo + ")",
		"M2.11a shock consts wrong: montage=" + shock_montage + " vo=" + shock_vo)
	var has_shock_method: bool = player.has_method("apply_shock")
	player.call("apply_shock", 3.0, 1.1)
	var shock_stored_ok: bool = has_shock_method \
		and is_equal_approx(float(player.get("shock_seconds_remaining")), 3.0) \
		and is_equal_approx(float(player.get("shock_damage_mult")), 1.1) \
		and bool(player.call("is_shocked"))
	player.test_tick_shock(1.0)
	var shock_tick_ok: bool = is_equal_approx(float(player.get("shock_seconds_remaining")), 2.0) \
		and bool(player.call("is_shocked"))
	player.test_tick_shock(5.0)
	var shock_expire_ok: bool = is_equal_approx(float(player.get("shock_seconds_remaining")), 0.0) \
		and not bool(player.call("is_shocked"))
	var live_deliver: Dictionary = RangedAttackScript.call(
		"deliver",
		player,
		5.0,
		"guard_ranged",
	) as Dictionary
	var deliver_ok: bool = bool(live_deliver.get("shock_applied", false)) \
		and is_equal_approx(
			float(live_deliver.get("damage", 0.0)),
			float(RangedAttackScript.call("damage_at_m", 5.0)),
		) \
		and bool(player.call("is_shocked"))
	_check(shock_stored_ok and shock_tick_ok and shock_expire_ok and deliver_ok,
		"M2.11b apply_shock stores/ticks/expires the debuff and deliver() lands shock on the real player",
		"M2.11b shock failed: stored=" + str(shock_stored_ok) + " tick=" + str(shock_tick_ok) + " expire=" + str(shock_expire_ok) + " deliver=" + str(deliver_ok) + " out=" + str(live_deliver))

	# 11. Issue #113: a stale sap arm-timer refunds at most the authored
	# MaxAmmo (BP_MagicSlime_Tool MaxAmmo 4 = SLITHERSAP_CHARGES). At full ammo
	# the stale refund must stay 4 (was 5); below cap the +1 refund still lands.
	var sap_cap: int = int(ThiefScript.get_script_constant_map().get("SLITHERSAP_CHARGES", -1))
	player.set(
		"charges",
		{ "slithersap": 4, "smoke_bomb": 1, "pickpocket_fairy": 999, "grapple": 4, "bottle": 0 },
	)
	player.test_on_sap_armed(-999, Vector3.ZERO)
	var sap_full_ok: bool = int((player.get("charges") as Dictionary).get("slithersap", -1)) == 4
	player.set(
		"charges",
		{ "slithersap": 2, "smoke_bomb": 1, "pickpocket_fairy": 999, "grapple": 4, "bottle": 0 },
	)
	player.test_on_sap_armed(-999, Vector3.ZERO)
	var sap_partial_ok: bool = int((player.get("charges") as Dictionary).get("slithersap", -1)) == 3
	_check(sap_cap == 4 and sap_full_ok and sap_partial_ok,
		"M2.12 stale sap refund clamps to authored MaxAmmo 4 (full stays 4, partial 2->3)",
		"M2.12 sap refund failed: cap=" + str(sap_cap) + " full=" + str(sap_full_ok) + " partial=" + str(sap_partial_ok))

	arena.queue_free()
	await process_frame
	# Same process-lifetime teardown as run_tests: audio playbacks, VFX/weather
	# caches and animation retarget caches otherwise report leaked resources.
	var m2_am: Node = root.get_node_or_null("/root/AudioManager")
	if m2_am != null and m2_am.has_method("cleanup_on_exit"):
		m2_am.call("cleanup_on_exit")
		for _a: int in range(8):
			await process_frame
	VfxManager.cleanup_static_caches()
	GuardAnimationLibrary.cleanup_static_caches()
	ArtNouveauTheme.cleanup_static_caches()
	(load("res://src/core/weather_profile.gd") as GDScript).cleanup_static_caches()
	(load("res://src/core/weather_visuals.gd") as GDScript).cleanup_static_caches()
	(load("res://src/ai/guard_ai.gd") as GDScript).cleanup_static_caches()
	for _b: int in range(8):
		await process_frame
	print("M2_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
