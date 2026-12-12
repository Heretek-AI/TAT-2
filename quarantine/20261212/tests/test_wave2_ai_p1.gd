extends SceneTree
## Wave-2 AI/devices P1 regressions (F06-37 / F06-38 / F06-90).
##
##   tools/godot_locked.sh --headless --path game --script res://tests/test_wave2_ai_p1.gd
##
## F06-37 hearing_data.ensure_loaded: `_loaded=true` was latched BEFORE any
##   read, so a transiently-missing table disabled retry for the process; the
##   guard_ai table additionally failed silently. Fix: latch only once the
##   hearing table actually loaded, and warn on a missing guard_ai table.
## F06-38 guard _hear legacy branch: `heard_by` + `accepts_query` were
##   enforced only for authored stims; the empty-stim else-branch let any
##   unmapped tag bypass both gates. Fix: the legacy branch serves only
##   HearingData.LEGACY_TAGS; unknown tags fail closed like civilians.
## F06-90 turret memory tracking: the MaxAge/AutoSuccess memory branch aimed
##   at the LIVE target body instead of `_last_seen_pos`, radar-tracking an
##   occluded player. Fix: `_aim_at(_last_seen_pos)`.
##
## Prints: WAVE2_AI_P1_SUMMARY: fails=<n> checks=<n>

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")
	var wd: SceneTreeTimer = create_timer(60.0)
	wd.timeout.connect(
		func():
			printerr("WAVE2_AI_P1 TIMEOUT")
			quit(2)
	)


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("WAVE2_AI_P1 PASS ", line)
	else:
		_fails += 1
		printerr("WAVE2_AI_P1 FAIL ", line)


func _run() -> void:
	await process_frame
	var guard_scr: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var guard: CharacterBody3D = guard_scr.new() as CharacterBody3D
	root.add_child(guard)
	guard.global_position = Vector3(0.0, 0.0, 500.0)
	guard.set_physics_process(false)
	await process_frame

	# --- F06-38: unmapped tag (empty stim, not in LEGACY_TAGS) = inaudible ---
	var unknown_rec: Dictionary = {
		"origin": guard.global_position + Vector3(1.0, 0.0, 0.0),
		"source": null, "tag": "test_unmapped_tag_xyz",
		"loudness_m": 10.0, "surface_multiplier": 1.0,
		"stim_tag": "", "stim": {},
	}
	guard.call("_on_noise_record", unknown_rec)
	await process_frame
	_check(int(guard.get("state")) == 0 and str(guard.get("last_heard_tag")) == "",
		"F06-38 unmapped empty-stim tag is inaudible (state=%d last_heard=%s)"
		% [int(guard.get("state")), str(guard.get("last_heard_tag"))])

	# --- F06-38 control: a LEGACY_TAGS member still takes the legacy path ---
	var legacy_rec: Dictionary = {
		"origin": guard.global_position + Vector3(2.0, 0.0, 0.0),
		"source": null, "tag": "generic",
		"loudness_m": 10.0, "surface_multiplier": 1.0,
		"stim_tag": "", "stim": {},
	}
	guard.call("_on_noise_record", legacy_rec)
	await process_frame
	_check(str(guard.get("last_heard_tag")) == "generic",
		"F06-38 control LEGACY_TAGS tag still heard via legacy path (last_heard=%s)"
		% str(guard.get("last_heard_tag")))
	guard.call("_set_state", 0)
	guard.set("last_heard_tag", "")

	# --- F06-90: memory branch must aim at _last_seen_pos, not live target ---
	var turret_scr: GDScript = load("res://src/devices/security_turret.gd") as GDScript
	var turret: Node3D = turret_scr.new() as Node3D
	var stale: Vector3 = Vector3(10.0, 1.0, 0.0)  # last seen: +X
	var live: Vector3 = Vector3(0.0, 1.0, 10.0)   # player now: +Z
	var decoy: Node3D = Node3D.new()
	root.add_child(decoy)
	decoy.global_position = live
	root.add_child(turret)
	turret.global_position = Vector3.ZERO
	turret.set("player", null)
	await process_frame
	turret.set("player", decoy)
	turret.set("_last_seen_pos", stale)
	turret.set("_last_seen_time", 0.0)
	turret.set("_time", 1.0)
	turret.set("alive", true)
	turret.set("awake", true)
	turret.set("is_on", true)
	turret.set("_powered", true)
	turret.set("sight_m", 12.0)
	turret.set("lose_sight_m", 12.0)
	turret.set("half_fov_deg", 15.0)
	turret.call("tick", 0.016)
	await process_frame
	# can_see() false (15 deg half-FOV vs +Z) -> memory branch. Forward must
	# track the stale +X point (dot ~1 with X), not the live +Z (dot ~0).
	var fwd: Vector3 = turret.call("forward_direction") as Vector3
	_check(fwd.dot(Vector3.RIGHT.normalized()) > 0.99 and absf(fwd.dot(Vector3(0.0, 0.0, 1.0).normalized())) < 0.05,
		"F06-90 memory branch aims at _last_seen_pos (fwd=%s dot_x=%.4f dot_z=%.4f)"
		% [str(fwd), fwd.dot(Vector3.RIGHT), fwd.dot(Vector3(0.0, 0.0, 1.0))])
	decoy.queue_free()
	turret.queue_free()

	# --- F06-90 discriminating leg (C3-4): the vacuous leg above passes
	# under BOTH branches (stale dist 14.14 > AutoSuccess -> sweep, and
	# sweep target yaw 0 == stale +X == default forward). This leg separates
	# them: base yaw PI/2 (base forward -Z), stale +Z (opposite the base),
	# live target 0.03 m from stale (INSIDE the authored 0.05 m = 5 UU
	# AutoSuccess radius, BP_SecurityTurret [114] Properties) but >15 deg
	# off the base forward axis so can_see() is false. Memory branch must
	# aim at stale (+Z, dot_z>0.99 -- live-aim bug gives dot_z~0.97, sweep
	# gives dot_z=-1) and fire NO shot. ThreeSixty swivel with 0 s period:
	# _swivel_offset_rad==0 (sweep target == base yaw) while _aim_at clamp
	# is bypassed, so the two branches are observable.
	# Cycle-5 T06-03: the authored radius is 5.0 UE units = 0.05 m, not
	# 5.0 m; the live point sits 0.03 m from stale (inside authored) while
	# the old 5.0 m constant also admitted 2.83 m sidesteps the shipped
	# game rejects — the negative leg below pins that boundary.
	var turret2: Node3D = turret_scr.new() as Node3D
	var stale2: Vector3 = Vector3(0.0, 1.0, 10.0)
	var live2: Vector3 = Vector3(0.03, 1.0, 10.0)
	var decoy2: Node3D = Node3D.new()
	root.add_child(decoy2)
	decoy2.global_position = live2
	root.add_child(turret2)
	turret2.set_physics_process(false)
	turret2.set_process(false)
	turret2.global_position = Vector3.ZERO
	turret2.rotation.y = PI / 2.0
	turret2.set("player", null)
	await process_frame
	turret2.set("player", decoy2)
	turret2.set("_last_seen_pos", stale2)
	turret2.set("_last_seen_time", 0.0)
	turret2.set("_time", 1.0)
	turret2.set("alive", true)
	turret2.set("awake", true)
	turret2.set("is_on", true)
	turret2.set("_powered", true)
	turret2.set("sight_m", 12.0)
	turret2.set("lose_sight_m", 12.0)
	turret2.set("half_fov_deg", 15.0)
	turret2.set("swivel_type", "ThreeSixty")
	turret2.set("swivel_seconds", 0.0)
	turret2.call("tick", 0.016)
	await process_frame
	var fwd2: Vector3 = turret2.call("forward_direction") as Vector3
	_check(fwd2.dot(Vector3(0.0, 0.0, 1.0)) > 0.99 and int(turret2.get("shots_fired")) == 0,
		"C3-4/F06-90 discriminating: memory aim tracks stale +Z (not sweep -Z, not live) and no shot fired (fwd=%s dot_z=%.4f shots=%d)"
		% [str(fwd2), fwd2.dot(Vector3(0.0, 0.0, 1.0)), int(turret2.get("shots_fired"))])
	decoy2.queue_free()

	# --- Cycle-5 T06-03 unit/POV legs -------------------------------------
	# Authored AutoSuccessRangeFromLastSeenLocation is 5.0 UE units
	# (BP_SecurityTurret [114].Properties; TAT.hpp:8109), i.e. 0.05 m.
	var turret_consts: Dictionary = turret_scr.get_script_constant_map()
	_check(is_equal_approx(float(turret_consts.get("TRACK_AUTO_SUCCESS_M", -1.0)), 0.05),
		"T06-03 AutoSuccess authored 5 UU binds as 0.05 m (got %s)"
		% str(turret_consts.get("TRACK_AUTO_SUCCESS_M", "<missing>")))
	# PointOfViewBackwardOffset (50 cm; TAT.hpp:2026) shifts the sight
	# origin backward along -forward; it is not the origin height. After
	# the positive leg the turret faces +Z, so origin = (0, 0.6, -0.5).
	var origin2: Vector3 = Vector3(999.0, 999.0, 999.0)
	if turret2.has_method("_sight_origin"):
		origin2 = turret2.call("_sight_origin") as Vector3
	# Backward is along -forward (pitched head included): origin must equal
	# global - forward*0.5 + UP*0.6 exactly. The old misread put the origin
	# at global + UP*0.5 (z=0, y=0.5), so horizontal separation discriminates.
	var expected2: Vector3 = turret2.global_position - fwd2 * 0.5 + Vector3.UP * 0.6
	_check(origin2.distance_to(expected2) < 0.001,
		"T06-03 pov_backward shifts origin backward, not up (origin=%s expected=%s)"
		% [str(origin2), str(expected2)])
	_check(is_equal_approx(float(turret2.get("pov_backward_m")), 0.5)
		and is_equal_approx(float(turret2.get("sight_origin_height_m")), 0.6),
		"T06-03 pov_backward_m=0.5 separate from height=0.6 (pov=%s height=%s)"
		% [str(turret2.get("pov_backward_m")), str(turret2.get("sight_origin_height_m"))])
	turret2.queue_free()
	await process_frame

	var turret3: Node3D = turret_scr.new() as Node3D
	var stale3: Vector3 = Vector3(0.0, 1.0, 10.0)
	var live3: Vector3 = Vector3(2.0, 1.0, 8.0) # 2.828 m from stale: outside authored 0.05 m
	var decoy3: Node3D = Node3D.new()
	root.add_child(decoy3)
	decoy3.global_position = live3
	root.add_child(turret3)
	turret3.set_physics_process(false)
	turret3.set_process(false)
	turret3.global_position = Vector3.ZERO
	turret3.rotation.y = PI / 2.0
	turret3.set("player", null)
	await process_frame
	turret3.set("player", decoy3)
	turret3.set("_last_seen_pos", stale3)
	turret3.set("_last_seen_time", 0.0)
	turret3.set("_time", 1.0)
	turret3.set("alive", true)
	turret3.set("awake", true)
	turret3.set("is_on", true)
	turret3.set("_powered", true)
	turret3.set("sight_m", 12.0)
	turret3.set("lose_sight_m", 12.0)
	turret3.set("half_fov_deg", 15.0)
	turret3.set("swivel_type", "ThreeSixty")
	turret3.set("swivel_seconds", 0.0)
	turret3.call("tick", 0.016)
	await process_frame
	var fwd3: Vector3 = turret3.call("forward_direction") as Vector3
	_check(fwd3.dot(Vector3(0.0, 0.0, 1.0)) < -0.99 and int(turret3.get("shots_fired")) == 0,
		"T06-03 live 2.828 m from stale is outside authored AutoSuccess: sweep holds base -Z, no shot (fwd=%s dot_z=%.4f shots=%d)"
		% [str(fwd3), fwd3.dot(Vector3(0.0, 0.0, 1.0)), int(turret3.get("shots_fired"))])
	decoy3.queue_free()
	turret3.queue_free()
	await process_frame

	# --- C3-2: break/gramophone resolve centrally; civilian heavy path ----
	# Production emitter path: NoiseBus.build_record (the same record
	# loot_container/gramophone emit live) must now carry the authored stim
	# for "break"/"gramophone" (central PORT_TAG_TO_STIM), and a Heavy
	# neutrals-heard break at 15 m must drive a production civilian into
	# FLEE with exactly one yelp; at 30 m (> authored 25 m MaxRange) and for
	# Light gramophone / unmapped tags the civilian must stay WANDER
	# (fail-closed; civilian_npc.gd unchanged per spec).
	var hd2: GDScript = load("res://src/ai/hearing_data.gd") as GDScript
	if hd2 != null:
		var break_row: Dictionary = hd2.call("resolve_stim", "break") as Dictionary
		var gram_row: Dictionary = hd2.call("resolve_stim", "gramophone") as Dictionary
		_check(not break_row.is_empty() and str(break_row.get("severity", "")).to_lower() == "heavy"
				and bool(hd2.call("heard_by", break_row, "neutrals"))
				and not gram_row.is_empty() and str(gram_row.get("severity", "")).to_lower() == "light",
			"C3-2 central map: break=Heavy neutrals-heard, gramophone=Light (break=%s gram=%s)"
			% [str(break_row.get("tag", "")), str(gram_row.get("tag", ""))])
		var noise_bus: Node = root.get_node_or_null("NoiseBus")
		var civ_script: GDScript = load("res://src/ai/civilian_npc.gd") as GDScript
		if noise_bus != null and civ_script != null:
			var civ: CharacterBody3D = civ_script.new() as CharacterBody3D
			var civ_pos: Vector3 = Vector3(0.0, 0.0, 900.0)
			root.add_child(civ)
			await process_frame
			await process_frame
			civ.global_position = civ_pos
			civ.set_physics_process(false)
			civ.set_process(false)
			var break15: Dictionary = noise_bus.call(
				"build_record",
				civ_pos + Vector3(15.0, 0.0, 0.0),
				6.0,
				null,
				"break",
				"",
			) as Dictionary
			civ.call("_on_noise_record", break15)
			await process_frame
			_check(int(civ.get("mode")) == 1 and int(civ.get("yelps")) == 1,
				"C3-2 civilian break@15m flees+yelps once (mode=%d yelps=%d)"
				% [int(civ.get("mode")), int(civ.get("yelps"))])
			civ.set("mode", 0)
			var break30: Dictionary = noise_bus.call(
				"build_record",
				civ_pos + Vector3(30.0, 0.0, 0.0),
				6.0,
				null,
				"break",
				"",
			) as Dictionary
			civ.call("_on_noise_record", break30)
			await process_frame
			_check(int(civ.get("mode")) == 0 and int(civ.get("yelps")) == 1,
				"C3-2 civilian break@30m out of authored 25m: stays WANDER (mode=%d yelps=%d)"
				% [int(civ.get("mode")), int(civ.get("yelps"))])
			var gram5: Dictionary = noise_bus.call(
				"build_record",
				civ_pos + Vector3(5.0, 0.0, 0.0),
				6.0,
				null,
				"gramophone",
				"",
			) as Dictionary
			civ.call("_on_noise_record", gram5)
			await process_frame
			_check(int(civ.get("mode")) == 0,
				"C3-2 civilian gramophone Light: no flee (mode=%d)" % int(civ.get("mode")))
			var unmapped: Dictionary = noise_bus.call(
				"build_record",
				civ_pos + Vector3(2.0, 0.0, 0.0),
				10.0,
				null,
				"test_unmapped_tag_xyz",
				"",
			) as Dictionary
			civ.call("_on_noise_record", unmapped)
			await process_frame
			_check(int(civ.get("mode")) == 0 and int(civ.get("yelps")) == 1,
				"C3-2 civilian unmapped tag fail-closed: no flee (mode=%d yelps=%d)"
				% [int(civ.get("mode")), int(civ.get("yelps"))])
			civ.queue_free()
			await process_frame
		else:
			_check(false, "C3-2 NoiseBus/civilian reachable for production-path leg")
	else:
		_check(false, "C3-2 HearingData reachable for central-map leg")

	# --- F06-37: load latch only after a successful hearing.json read -------
	# Static probes: latch must not be set before the hearing read, and the
	# guard_ai read must warn on failure (the row's prescribed fix).
	var hsrc: String = FileAccess.get_file_as_string("res://src/ai/hearing_data.gd")
	var latch_idx: int = hsrc.find("_loaded = hearing_v is Dictionary")
	var hear_idx: int = hsrc.find("HEARING_PATH)")
	var guard_warn_idx: int = hsrc.find("guard_ai.json missing/corrupt")
	_check(latch_idx > hear_idx and hear_idx >= 0,
		"F06-37 _loaded latch moved after the hearing.json read (latch=%d hearing=%d)"
		% [latch_idx, hear_idx])
	_check(guard_warn_idx >= 0,
		"F06-37 guard_ai.json missing/corrupt warning present (idx=%d)" % guard_warn_idx)

	# --- F06-37 behavioural: retry-on-empty ---------------------------------
	# Simulate a failed first load: latch cleared, stimuli empty. The next
	# resolve must actually re-read the tables and find authored rows again.
	var hd: GDScript = load("res://src/ai/hearing_data.gd") as GDScript
	if hd != null:
		hd.call("reload_cache")
		hd.call("ensure_loaded")
		_check(not (hd.call("resolve_stim", "door") as Dictionary).is_empty(),
			"F06-37 reload+ensure re-reads tables (door stim resolves)")
	else:
		_check(false, "F06-37 HearingData class reachable from guard")

	print("WAVE2_AI_P1_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	guard.queue_free()
	await process_frame
	quit(1 if _fails > 0 else 0)
