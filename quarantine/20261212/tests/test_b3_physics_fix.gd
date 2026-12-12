extends SceneTree
## B3 physics fix legs (cycle4 audit2 B3-01..06, V5-proven), test-first.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_b3_physics_fix.gd
## Covers: B3-01 gravity 15.0 (DefaultEngine.ini:654 DefaultGravityZ=-1500)
## + jump-apex discrimination; B3-02 per-variant capsule/eyes (Spider hh89
## vs Base hh91 inherited by Chameleon); B3-03 sprint increments bound,
## 5.4 UNCHANGED (sum semantics STILL_UNVERIFIED); B3-04 JSON binding +
## drift fixture; B3-05 coyote/buffer relabel (values unchanged); B3-06
## carry-cap stamina drain gate (GE SprintingDisabled).

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _approx(v: Variant, want: float) -> bool:
	return v != null and (v is int or v is float) and is_equal_approx(float(v), want)


func _add_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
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
	arena.name = "B3FixArena"
	root.add_child(arena)
	_add_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(60.0, 1.0, 60.0))

	# -- B3-01 gravity: authored DefaultGravityZ=-1500 cm/s^2 = 15.0 m/s^2
	# (extracted/raw/TAT/Config/DefaultEngine.ini:654). JumpZVelocity 550
	# proven (BP_Player_Base.json:10828): UE apex ~100.8 cm, port-at-9.8
	# ~154 cm. Semi-implicit Euler at 60 Hz lands slightly under the
	# continuous apex; band (0.92, 1.10) discriminates 15.0 from 9.8.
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

	# -- B3-04 binding values: exports come from character_movement.json rows.
	_check(_approx(spider.get("walk_speed"), 3.6) and _approx(spider.get("crouch_speed"), 1.8)
			and _approx(spider.get("jump_velocity"), 5.5) and _approx(spider.get("sprint_speed"), 5.4),
		"B3-04 walk/crouch/jump/sprint bound from character_movement.json (3.6/1.8/5.5/5.4)",
		"B3-04 binding drift: walk=" + str(spider.get("walk_speed")) + " crouch=" + str(spider.get("crouch_speed"))
			+ " jump=" + str(spider.get("jump_velocity")) + " sprint=" + str(spider.get("sprint_speed")))

	# -- B3-03 sprint: increments bound from JSON rows; 5.4 UNCHANGED
	# (sum-vs-forward-only semantics STILL_UNVERIFIED, V5).
	_check(_approx(spider.get("_sprint_inc_base_m_s"), 0.9) and _approx(spider.get("_sprint_inc_fwd_m_s"), 0.9),
		"B3-03 sprint increments bound (base/forward 0.9/0.9, BP_Player_Base.json:10686-10687); sprint_speed stays 5.4",
		"B3-03 increments missing/wrong: base=" + str(spider.get("_sprint_inc_base_m_s"))
			+ " fwd=" + str(spider.get("_sprint_inc_fwd_m_s")) + " sprint=" + str(spider.get("sprint_speed")))

	# -- B3-06 drain gate helper (GE_CarryingLargeCarryLoot grants
	# Status.SprintingDisabled; capped sprint must not drain).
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
			and _approx(spider.call("body_height_m"), 1.78)
			and _approx(spider.get("_crouch_head_h"), 0.88875),
		"B3-02 spider capsule 1.78 m, stand head 1.66875, crouch head 0.88875 (BP_Player_Thief_Spider hh89)",
		"B3-02 spider capsule wrong: h=" + str(cap_s.height if cap_s != null else -1.0)
			+ " head_y=" + str(head_s.position.y if head_s != null else -1.0))

	# -- B3-04 drift fixture: edited rows drive behaviour; stale gravity
	# row (9.8, pre-normalize) falls back to the authored INI value counted.
	var fixture: Dictionary = {
		"max_walk_m_s": 2.0,
		"max_walk_crouched_m_s": 1.0,
		"jump_z_velocity_m_s": 4.0,
		"sprint_speed_m_s": 4.4,
		"sprint_increment_base_m_s": 0.9,
		"sprint_increment_forward_m_s": 0.9,
		"gravity_m_s2": 9.8,
		"capsule_half_height_m": 0.89,
		"capsule_radius_m": 0.32,
		"stand_head_height_m": 1.66875,
		"crouch_head_height_m": 0.88875,
	}
	spider.call("_bind_character_movement", fixture)
	_check(_approx(spider.get("walk_speed"), 2.0) and _approx(spider.get("jump_velocity"), 4.0)
			and _approx(spider.get("sprint_speed"), 4.4) and _approx(spider.get("gravity"), 15.0)
			and int(spider.get("_movement_binding_fallbacks")) == 1,
		"B3-04 drift fixture followed (walk 2.0/jump 4.0/sprint 4.4); stale gravity 9.8 guarded to INI 15.0 (fallbacks=1)",
		"B3-04 drift/guard wrong: walk=" + str(spider.get("walk_speed")) + " jump=" + str(spider.get("jump_velocity"))
			+ " sprint=" + str(spider.get("sprint_speed")) + " gravity=" + str(spider.get("gravity"))
			+ " fallbacks=" + str(spider.get("_movement_binding_fallbacks")))
	spider.queue_free()
	await process_frame
	await process_frame

	# -- B3-02 Chameleon inherits Base capsule/eyes (hh91, eye 79.625/38.625:
	# stand head 1.70625, crouch head 0.88625, body 1.82; BP_Player_Base;
	# BP_Player_Thief_Chameleon.json carries no capsule/eye overrides).
	var cham: CharacterBody3D = _make_player(arena, "chameleon")
	await process_frame
	await process_frame
	var cap_c: CapsuleShape3D = _capsule(cham)
	var head_c: Node3D = cham.get("head") as Node3D
	_check(cap_c != null and is_equal_approx(cap_c.height, 1.82)
			and head_c != null and is_equal_approx(head_c.position.y, 1.70625)
			and _approx(cham.call("body_height_m"), 1.82)
			and _approx(cham.get("_crouch_head_h"), 0.88625)
			and _approx(cham.get("gravity"), 15.0),
		"B3-02 chameleon Base capsule 1.82 m, stand head 1.70625, crouch head 0.88625, gravity 15.0",
		"B3-02 chameleon uses Spider capsule: h=" + str(cap_c.height if cap_c != null else -1.0)
			+ " head_y=" + str(head_c.position.y if head_c != null else -1.0)
			+ " body=" + str(cham.call("body_height_m")) + " crouch_head=" + str(cham.get("_crouch_head_h"))
			+ " gravity=" + str(cham.get("gravity")))
	cham.queue_free()
	await process_frame
	await process_frame

	# -- B3-03/B3-05 honest labels: invented/unproven semantics carry an
	# explicit STILL_UNVERIFIED label in thief_character.gd; coyote/buffer
	# values UNCHANGED (relabel only, no invented-as-authored claim).
	var src_text: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var coyote_val: Variant = thief_script.get_script_constant_map().get("COYOTE_SEC")
	_check(src_text.contains("STILL_UNVERIFIED") and src_text.contains("SprintSpeedIncrementForward")
			and coyote_val != null and is_equal_approx(float(coyote_val), 0.10),
		"B3-03/B3-05 STILL_UNVERIFIED labels present; coyote 0.10 unchanged (relabel only)",
		"B3-03/B3-05 labels missing: unverified=" + str(src_text.contains("STILL_UNVERIFIED"))
			+ " sprint_fwd_field=" + str(src_text.contains("SprintSpeedIncrementForward")))

	arena.queue_free()
	await process_frame
	await process_frame
	print("B3_PHYSICS_FIX_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
