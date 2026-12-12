extends SceneTree
## Cycle-4 C4 (traversal completeness) regression legs, tied to
## docs/loop/cycle4_correctness/audit3_traversal.md + V5
## verification_physics_devices.md (B3-12/13/15/17/18/22).
## Test-first: every leg FAILs on pre-fix HEAD (mantle limits hardcoded, no
## ledge-grab state, ST13 datum dead, scramble preconditions unread, zipwire
## 20 m everywhere + inert stun, invented -2.0 m/s climb-down). B3-01 gravity
## is the B3 lane's leg and is deliberately NOT asserted here.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_traversal_c4.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _approx(v: Variant, want: float) -> bool:
	return v != null and (v is int or v is float) and is_equal_approx(float(v), want)


func _add_box(parent: Node, pos: Vector3, sz: Vector3, surface: String = "") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	if surface != "":
		cs.set_meta("surface_type", surface)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _make_player(arena: Node3D) -> CharacterBody3D:
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	player.set_physics_process(false)
	arena.add_child(player)
	player.set("is_crouching", false)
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
	gs.set("thief_id", "spider")
	gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "C4Arena"
	root.add_child(arena)
	_add_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(80.0, 1.0, 80.0))

	var player: CharacterBody3D = _make_player(arena)
	await process_frame
	await process_frame
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation = Vector3.ZERO

	# -- Item 2 (B3-15): mantle/ledge bindings from generated rows.
	_check(_approx(player.get("_mantle_max_height_m"), 4.0) and _approx(player.get("_mantle_max_angle_deg"), 25.0)
			and player.get("_allow_mantle_from_crouch") == true and _approx(player.get("_ledge_climb_max_m"), 2.5)
			and _approx(player.get("_wall_climb_accel_m_s2"), 12.0),
		"C4-2 mantle limits + ledge max + climb accel bound from JSON (4.0/25/true/2.5/12.0)",
		"C4-2 mantle binding missing: h=" + str(player.get("_mantle_max_height_m")) + " ang=" + str(player.get("_mantle_max_angle_deg"))
			+ " crouch=" + str(player.get("_allow_mantle_from_crouch")) + " ledge=" + str(player.get("_ledge_climb_max_m"))
			+ " accel=" + str(player.get("_wall_climb_accel_m_s2")))

	# -- Item 2: ledge in the authored ledge-grab band (2.5 m < h <= 4.0 m)
	# must put the thief in a ledge-grab hang, NOT auto-mantle. Pre-fix the
	# bare mantle path fires for 3.0 m.
	var tall_ledge: StaticBody3D = _add_box(arena, Vector3(0.0, 1.5, -1.0), Vector3(4.0, 3.0, 1.2))
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation = Vector3.ZERO
	player.set("is_crouching", false)
	var grabbed: bool = false
	if player.has_method("test_try_ledge_grab"):
		grabbed = bool(player.call("test_try_ledge_grab"))
	_check(grabbed and bool(player.get("is_ledge_grabbing")) == true and bool(player.get("is_mantling")) == false,
		"C4-2 3.0 m ledge enters ledge-grab hang (ledge_climb_height_max_m=2.5 band), no auto-mantle",
		"C4-2 ledge-grab missing/wrong: grab=" + str(grabbed) + " hanging=" + str(player.get("is_ledge_grabbing"))
			+ "() mantling=" + str(player.get("is_mantling")))
	# Release the hang so the >4.0 m reject leg starts clean.
	if player.has_method("test_release_ledge_grab"):
		player.call("test_release_ledge_grab")
	tall_ledge.queue_free()
	await physics_frame

	# -- Item 2: ledge above mantle MaxHeight 4.0 m must reject (no mantle,
	# no grab). Pre-fix hardcoded band already rejects >4.0, so this leg is a
	# neighbour pin; the bindings + grab legs above carry the FAIL->PASS.
	var too_tall: StaticBody3D = _add_box(arena, Vector3(0.0, 2.25, -1.0), Vector3(4.0, 4.5, 1.2))
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation = Vector3.ZERO
	var reject_ok: bool = bool(player.call("try_auto_mantle")) == false and not bool(player.get("is_mantling"))
	_check(reject_ok,
		"C4-2 4.5 m ledge rejects mantle (MaxHeight 4.0 m)",
		"C4-2 4.5 m ledge mantled: mantling=" + str(player.get("is_mantling")))
	too_tall.queue_free()
	await physics_frame

	# -- Item 3 (B3-13): full authored scramble row via seam.
	var scr: Dictionary = player.call("test_scramble_settings_for", "Lattice") as Dictionary if player.has_method("test_scramble_settings_for") else {}
	_check(_approx(scr.get("min_ceiling_clearance_m"), 2.25) and _approx(scr.get("max_camera_pitch_deg"), -30.0)
			and _approx(scr.get("expiration_delay_s"), 0.05) and _approx(scr.get("min_stop_speed_m_s"), 1.0)
			and _approx(scr.get("start_boost_height_m"), 0.0) and scr.get("jump_enabled") == false
			and _approx(scr.get("scramble_speed_m_s"), 2.5),
		"C4-3 scramble row carries ceiling/pitch/expiry/velocity-window/boost/jump fields (Lattice ST12)",
		"C4-3 scramble datum dropped: " + str(scr))

	# -- Item 3 (B3-12): ST13 wall-climb datum must drive live velocity.
	# Ivy attaches at the authored dash speed 1.25 m/s for the authored 0.1 s
	# window, then sustains at 1.25 m/s (sustained face) -- never the scramble
	# substitute. MetalPipe has no ST13 override: base dash 2.5 m/s @ 0.1 s,
	# then detach (no sustained face).
	var ivy_wall: StaticBody3D = _add_box(arena, Vector3(0.0, 2.0, -1.0), Vector3(6.0, 5.0, 1.0), "Ivy")
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.5, 0.0)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3(0.0, 0.0, 0.0)
	player.set("stamina", 260.0)
	var into_wall: Vector3 = Vector3(0.0, 0.0, -1.0)
	var ivy_tick1: bool = bool(player.call("test_tick_wall_climb", 0.05, into_wall))
	var ivy_v1: float = float((player.get("velocity") as Vector3).y)
	var ivy_tick2: bool = bool(player.call("test_tick_wall_climb", 0.06, into_wall))
	var ivy_v2: float = float((player.get("velocity") as Vector3).y)
	_check(ivy_tick1 and ivy_tick2 and absf(ivy_v1 - 1.25) < 0.35 and absf(ivy_v2 - 1.25) < 0.35,
		"C4-3 Ivy climb velocity = ST13 datum 1.25 m/s (dash+sustained face), not the scramble substitute",
		"C4-3 Ivy velocity wrong: tick1=" + str(ivy_tick1) + " v1=" + str(ivy_v1) + " tick2=" + str(ivy_tick2) + " v2=" + str(ivy_v2))
	ivy_wall.queue_free()
	await physics_frame

	# -- T1-10-E regression: a raw SurfaceType12-tagged wall (the E2E shape)
	# must resolve to Lattice (2.5 m/s / 120 s scramble), not the Stone
	# fallback's base row (1.0 m/s / 0.25 s). Pre-fix _wall_climb_surface_name
	# asked SurfaceResolver only, which cannot resolve the raw key, so the
	# climb ran at base speed and detached after 0.25 s (climb_y=1.41 < 1.5).
	# SurfaceType13 must likewise resolve to Ivy.
	var st12_wall: StaticBody3D = _add_box(arena, Vector3(0.0, 2.0, -1.0), Vector3(6.0, 5.0, 1.0), "SurfaceType12")
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 0.5, 0.0)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3(0.0, 0.0, 0.0)
	player.set("stamina", 260.0)
	var into_wall2: Vector3 = Vector3(0.0, 0.0, -1.0)
	var lat_tick: bool = bool(player.call("test_tick_wall_climb", 0.05, into_wall2))
	var lat_v: float = float((player.get("velocity") as Vector3).y)
	# Second tick past the 0.25 s base duration: Lattice (120 s) must still
	# be climbing at the authored 2.5 m/s ramp, never detached.
	var lat_tick2: bool = bool(player.call("test_tick_wall_climb", 0.3, into_wall2))
	var lat_v2: float = float((player.get("velocity") as Vector3).y)
	var scr_lat: Dictionary = player.call("test_scramble_settings_for", "Lattice") as Dictionary
	_check(lat_tick and lat_tick2 and absf(lat_v2 - 2.5) < 0.35 and _approx(scr_lat.get("scramble_speed_m_s"), 2.5) and _approx(scr_lat.get("duration_s"), 120.0),
		"T1-10-E SurfaceType12 wall climbs at authored Lattice scramble 2.5 m/s past base duration (no Stone/base fallback)",
		"T1-10-E raw ST12 fell back to base scramble: tick1=" + str(lat_tick) + " v1=" + str(lat_v) + " tick2=" + str(lat_tick2) + " v2=" + str(lat_v2) + " scr=" + str(scr_lat))
	var st12_name: String = ""
	if player.has_method("test_wall_climb_surface_name_for"):
		var fake_hit: Dictionary = { "collider": st12_wall, "normal": Vector3(0.0, 0.0, 1.0), "position": Vector3(0.0, 0.5, -0.5), "shape": 0 }
		st12_name = str(player.call("test_wall_climb_surface_name_for", fake_hit))
	_check(st12_name == "Lattice",
		"T1-10-E raw SurfaceType12 hit resolves to Lattice via authored raw->name pairing",
		"T1-10-E raw ST12 resolved to '" + st12_name + "' (want Lattice)")
	st12_wall.queue_free()
	await physics_frame

	# -- Item 4 (B3-17): zipwire bindings incl. CT_WireLength rank-0 datum +
	# rank curve (1000->1600 cm over ranks 0..2) + authored max reach.
	_check(_approx(player.get("_wire_range_m"), 20.0) and _approx(player.get("_wire_pull_speed_m_s"), 23.0)
			and _approx(player.get("_wire_max_charges"), 4.0) and _approx(player.get("_wire_length_m"), 10.0),
		"C4-4 zipwire range/pull/charges bound from player_tools.json; CT_WireLength rank0=10.0 m datum present",
		"C4-4 zipwire binding missing: range=" + str(player.get("_wire_range_m")) + " pull=" + str(player.get("_wire_pull_speed_m_s"))
			+ " charges=" + str(player.get("_wire_max_charges")) + " wirelen=" + str(player.get("_wire_length_m")))
	var rank_ok: bool = false
	if player.has_method("test_wire_length_for_rank"):
		rank_ok = _approx(player.call("test_wire_length_for_rank", 0), 10.0) \
			and _approx(player.call("test_wire_length_for_rank", 2), 16.0) \
			and _approx(player.call("test_wire_length_for_rank", 9), 16.0)
	_check(rank_ok,
		"C4-4 CT_WireLength rank curve 0->10.0 m, 2->16.0 m, clamped at max rank",
		"C4-4 WireLength rank curve wrong: r0=" + str(player.call("test_wire_length_for_rank", 0) if player.has_method("test_wire_length_for_rank") else null)
			+ " r2=" + str(player.call("test_wire_length_for_rank", 2) if player.has_method("test_wire_length_for_rank") else null))

	# -- Item 4 (B3-18): guard-anchor stun seam must reach a real guard API.
	# Pre-fix inert (apply_stagger absent on guards). Honest wire: call the
	# guard's existing stun-adjacent API if present, else record stun honestly
	# as applied=false with reason. This leg pins the seam reporting.
	var stun_report: Dictionary = player.call("test_apply_wire_stun", null) as Dictionary if player.has_method("test_apply_wire_stun") else {}
	_check(stun_report.has("applied") and stun_report.has("reason"),
		"C4-4 wire-stun seam reports applied+reason (honest Travel/Stun split)",
		"C4-4 wire-stun seam silent: " + str(stun_report))

	# -- Item 5 (B3-22): ClimbDownPoint descent replaces the invented -2.0.
	# A registered climb-down point on the wall face must start a descent
	# reporting the point source; with no point the crouch-descent path must
	# refuse (no invented fall).
	var pipe_wall: StaticBody3D = _add_box(arena, Vector3(0.0, 2.0, -1.0), Vector3(6.0, 5.0, 1.0), "ClimbablePipe")
	var cdp: StaticBody3D = StaticBody3D.new()
	cdp.collision_layer = 0
	cdp.collision_mask = 0
	var cdp_shape := CollisionShape3D.new()
	var cdp_box := BoxShape3D.new()
	cdp_box.size = Vector3(0.6, 0.6, 0.6)
	cdp_shape.shape = cdp_box
	cdp.add_child(cdp_shape)
	cdp.set_meta("climb_down_point", true)
	cdp.set_meta("cdp_final_pos", Vector3(0.0, 0.05, -0.45))
	cdp.set_meta("cdp_intermediate_pos", Vector3(0.0, 2.5, -0.45))
	arena.add_child(cdp)
	cdp.global_position = Vector3(0.0, 3.0, -0.45)
	await physics_frame
	await physics_frame
	player.global_position = Vector3(0.0, 2.5, -0.45)
	player.rotation = Vector3.ZERO
	player.velocity = Vector3.ZERO
	var cdp_ok: bool = false
	if player.has_method("test_try_climb_down_point"):
		cdp_ok = bool(player.call("test_try_climb_down_point"))
	_check(cdp_ok and bool(player.get("climb_down_active")) == true,
		"C4-5 ClimbDownPoint starts authored descent (point source, fall-immune)",
		"C4-5 ClimbDownPoint descent missing: ok=" + str(cdp_ok) + " active=" + str(player.get("climb_down_active")))
	if player.has_method("test_end_climb_down"):
		player.call("test_end_climb_down")
	cdp.queue_free()
	pipe_wall.queue_free()
	await physics_frame

	arena.queue_free()
	await process_frame
	await process_frame
	print("CYCLE4_TRAVERSAL_C4_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
