extends SceneTree
## Blackjack winnability probe (T11-AI, RE-I-02a / RE-I-14).
##
## The port invented a 3.5 m all-round sight bypass (`angle > fov*0.5 and dist >
## 3.5`) against the authored MinimumSightRadius of 100 cm. Inside the 2.4 m
## blackjack reach that made every rear approach "seen", and the detection ramp
## then beat the 0.45 s takedown hold: at 2.4 m the authored ramp runs
## 100 / (0.4 * 2.4) = 104.2 points/s, so ALERTED (45) lands at 0.432 s, before
## the hold completes, and `ever_spotted` forfeits the GHOST bonus.
##
## Phase A is the geometry proof (stub player, no animation load): the old gate
## and the authored frustum are both evaluated on the same pose.
## Phase B is the behavioural proof: real thief, live physics, the real
## 0.45 s hold accumulation and the real `_perform_hold_action` (suite 55c froze
## physics and called `_try_blackjack` directly, so neither raced).
##
## Run: tools/godot --headless --path game --script res://tests/probe_blackjack_race.gd
## Exits 0 when the takedown is winnable, 1 otherwise.

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const HOLD_SEC: float = 0.45
const REACH_M: float = 2.2
const OLD_BYPASS_M: float = 3.5

## F-ALPHA-04 reach contract (Phase C pins it): the shared 1.75 m
## capsule-centre interact predicate (INTERACT_RANGE) vs the intentional 2.4 m
## takedown combat exception (BLACKJACK_REACH_M: a melee swing reaches past the
## targeter press, while prompt, swing gate and contact gate share one constant
## and one origin). The four boundary points sit 1 cm inside/outside each
## radius; the values below are re-pinned against the script constants at
## runtime so a contract move fails loudly instead of silently.

var fails: int = 0


func _initialize() -> void:
	await process_frame
	var root: Window = get_root()
	if root == null:
		printerr("PROBE FAIL: no root")
		quit(1)
		return
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		printerr("PROBE FAIL: GameState autoload missing")
		quit(1)
		return
	gs.set("state", "playing")
	_build_floor(root, Vector3(0, -0.55, 0))
	_build_floor(root, Vector3(100, -0.55, 0))
	await physics_frame

	await _phase_a_geometry(root)
	await _phase_b_hold(root)
	await _phase_c_boundary(root)
	await _phase_d_windup(root)
	print("BLACKJACK_PROBE ", "PASS" if fails == 0 else "FAIL", " fails=", fails)
	# Leak gate: one-shots still playing at quit() survive in script mode
	# (AudioManager._exit_tree never runs) — sanctioned cleanup + drain
	# (30 frames: 8 raced on this host; wrapper pattern, run_tests.gd:11527).
	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
		for _i: int in range(30):
			await process_frame
	quit(0 if fails == 0 else 1)


func _build_floor(root: Node, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 1.0, 40.0)
	shape.shape = box
	body.add_child(shape)
	body.position = at
	root.add_child(body)


func _stub_player(root: Node, at: Vector3) -> CharacterBody3D:
	var p := CharacterBody3D.new()
	p.name = "ProbePlayer"
	p.collision_layer = 2
	p.collision_mask = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	shape.shape = cap
	shape.position = Vector3(0, 0.9, 0)
	p.add_child(shape)
	p.position = at
	root.add_child(p)
	return p


## Phase A: the same rear pose evaluated by the invented gate and by the
## authored frustum. The guard faces -Z, so "behind" is +Z.
func _phase_a_geometry(root: Node) -> void:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	guard.name = "ProbeGuardA"
	guard.position = Vector3(0, 0, 0)
	guard.rotation = Vector3.ZERO
	guard.set("patrol_points", [Vector3(0, 0, 0)])
	root.add_child(guard)
	await process_frame
	var player: CharacterBody3D = _stub_player(root, Vector3(0, 0, REACH_M))
	await physics_frame
	var sees_now: bool = bool(guard.call("_can_see_player", player))
	# The old model on the same pose: the cone is bypassed for anything inside
	# 3.5 m, so a 2.2 m rear approach is seen.
	var to_player: Vector3 = player.global_position - guard.global_position
	var fwd: Vector3 = -guard.global_transform.basis.z
	fwd.y = 0.0
	var dist: float = to_player.length()
	var angle: float = rad_to_deg(fwd.angle_to(to_player.normalized()))
	var fov: float = float(guard.get("fov_deg"))
	var old_seen: bool = (angle <= fov * 0.5) or (dist <= OLD_BYPASS_M)
	var ramp_rate: float = 100.0 / (0.4 * dist)
	var seconds_to_alerted: float = 45.0 / ramp_rate
	print("[phase A] pose: dist=%.2f m angle=%.1f deg fov=%.1f" % [dist, angle, fov])
	print(
		"[phase A] inhabited 3.5 m bypass -> seen=",
		old_seen,
		" (ramp ",
		snappedf(ramp_rate, 0.1),
		" pts/s, ALERTED at ",
		snappedf(seconds_to_alerted, 0.001),
		" s vs hold ",
		HOLD_SEC,
		" s)",
	)
	print("[phase A] authored frustum    -> seen=", sees_now)
	if old_seen and seconds_to_alerted < HOLD_SEC:
		print("[phase A] reproduced: the invented gate sees the rear approach and the ramp wins the race")
	else:
		printerr("[phase A] could not reproduce the invented gate")
		fails += 1
	if sees_now:
		printerr("[phase A] FAIL: a rear approach inside the blackjack reach is still seen by the authored frustum")
		fails += 1
	else:
		print("[phase A] PASS: rear approach outside the authored frustum")
	player.queue_free()
	guard.queue_free()
	await process_frame


## Phase B: the real hold. A live thief behind a live guard holds F for the
## authored duration; the guard's own physics ticks, so a detection ramp race
## would show up as a non-KO or a set `ever_spotted`.
func _phase_b_hold(root: Node) -> void:
	var gs: Node = root.get_node("GameState")
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	guard.name = "ProbeGuardB"
	guard.position = Vector3(100, 0, 0)
	guard.rotation = Vector3.ZERO
	guard.set("patrol_points", [Vector3(100, 0, 0)])
	guard.set("patrol_speed", 0.0)
	guard.set("suspicious_speed", 0.0)
	guard.set("chase_speed", 0.0)
	root.add_child(guard)
	var player: Node3D = (load(THIEF_SCRIPT) as GDScript).new() as Node3D
	player.name = "ProbeThief"
	player.position = Vector3(100, 0, REACH_M)
	root.add_child(player)
	await process_frame
	await physics_frame
	guard.set("detection", 0.0)
	guard.set("state", 0)
	gs.set("ever_spotted", false)
	var prompt: String = str(player.call("get_look_secondary_prompt"))
	print("[phase B] prompt=", prompt)
	# Exactly what the input handler does on a press: open the hold clock.
	player.set("_interact_hold_ms", Time.get_ticks_msec())
	player.set("_interact_hold_sec", 0.0)
	var frames: int = 0
	while float(player.get("_interact_hold_sec")) < HOLD_SEC and frames < 240:
		await physics_frame
		frames += 1
	var held: float = float(player.get("_interact_hold_sec"))
	var seen_during_hold: bool = bool(guard.call("_can_see_player", player))
	var detection_during_hold: float = float(guard.get("detection"))
	var peak_detection: float = 0.0
	# Release: the handler reads the physics-accumulated seconds and fires.
	player.set("_interact_hold_ms", -1)
	player.set("_interact_hold_sec", -1.0)
	player.call("_perform_hold_action")
	# T04-ANIM (RE-F-12): the KO lands inside the authored CombatHitbox window
	# (0.390 s of the 0.667 s light swing), not on the release frame. Wait for
	# the contact, bounded so a real failure still fails fast.
	var ko_frames: int = 0
	while int(guard.get("state")) != 5 and ko_frames < 90:
		await physics_frame
		ko_frames += 1
	peak_detection = maxf(detection_during_hold, float(guard.get("detection")))
	var ko: bool = int(guard.get("state")) == 5
	var spotted: bool = bool(gs.get("ever_spotted"))
	var takedowns: int = int(gs.get("takedowns"))
	print("[phase B] held=%.3f s seen_during_hold=%s det=%.2f ko=%s ever_spotted=%s takedowns=%d" % [
		held, str(seen_during_hold), peak_detection, str(ko), str(spotted), takedowns,
	])
	if held + 0.0001 < HOLD_SEC:
		printerr("[phase B] FAIL: hold never reached the authored duration")
		fails += 1
	if seen_during_hold:
		printerr("[phase B] FAIL: guard saw the thief during the hold")
		fails += 1
	if not ko:
		printerr("[phase B] FAIL: takedown did not knock the guard out")
		fails += 1
	if spotted:
		printerr("[phase B] FAIL: ever_spotted was set by the takedown")
		fails += 1
	if peak_detection > 0.0:
		printerr("[phase B] FAIL: detection ramp ran during the hold (", peak_detection, ")")
		fails += 1
	if fails == 0:
		print("[phase B] PASS: authored %.2f s hold inside the %.1f m reach knocks out an unaware guard without ever_spotted" % [HOLD_SEC, REACH_M])
	player.queue_free()
	guard.queue_free()
	await process_frame


## Phase C: the reach contract boundary matrix (F-ALPHA-04). The 1.75 m shared
## interact predicate and the 2.4 m takedown combat exception are both
## capsule-centre distances, so each boundary gets a point 1 cm inside and 1 cm
## outside: 1.74 (both), 1.76 (takedown only), 2.39 (takedown only), 2.41
## (neither). At every point the shown prompts AND the KO outcome must agree
## with the contract — and with each other. Moves no NPC: the guards are probe
## fixtures created at solved capsule-centre distances.
func _phase_c_boundary(root: Node) -> void:
	var thief_scr: GDScript = load(THIEF_SCRIPT) as GDScript
	var consts: Dictionary = thief_scr.get_script_constant_map()
	var interact_m: float = float(consts.get("INTERACT_RANGE", 0.0))
	var reach_m: float = float(consts.get("BLACKJACK_REACH_M", 0.0))
	if interact_m != 1.75 or reach_m != 2.4:
		printerr("[phase C] FAIL: reach contract moved (INTERACT=%.2f REACH=%.2f," % [interact_m, reach_m]
			+ " want 1.75/2.4)")
		fails += 1
		return
	print("[phase C] contract: INTERACT_RANGE=1.75 shared / BLACKJACK_REACH_M=2.4 combat exception")
	var base := Vector3(300, 0, 0)
	var ds: Array[float] = [1.74, 1.76, 2.39, 2.41]
	var i: int = 0
	for d: float in ds:
		await _check_boundary_point(root, base + Vector3(i * 50, 0, i * 50), d, interact_m, reach_m)
		i += 1


func _check_boundary_point(root: Node, at: Vector3, d: float,
		interact_m: float, reach_m: float) -> void:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	guard.name = "ProbeGuardC"
	guard.position = at
	guard.rotation = Vector3.ZERO # faces -Z, so +Z is behind
	root.add_child(guard)
	var player: Node3D = (load(THIEF_SCRIPT) as GDScript).new() as Node3D
	player.name = "ProbeThiefC"
	player.position = at
	root.add_child(player)
	guard.set_physics_process(false)
	player.set_physics_process(false)
	await process_frame
	# Capsule-centre exactness: solve the horizontal leg from the measured
	# origin height so the centre distance IS d (the feet are h below it).
	var origin: Vector3 = player.call("interaction_reach_origin") as Vector3
	var h: float = origin.y - player.position.y
	var horiz: float = sqrt(maxf(d * d - h * h, 0.01))
	player.position = at + Vector3(0, 0, horiz)
	guard.call("set_carried_item", { "name": "C Key", "kind": "key", "id": "c_key", "value": 5 })
	guard.set("state", 0)
	guard.set("detection", 0.0)
	await physics_frame
	var origin_now: Vector3 = player.call("interaction_reach_origin") as Vector3
	var got: float = origin_now.distance_to(guard.global_position)
	var want_reach: bool = d < interact_m
	var want_take: bool = d < reach_m
	var pred: bool = bool(player.call("can_reach_interactable", guard))
	var sel: Node3D = player.call("_find_nearest_guard", reach_m) as Node3D
	var pick: String = str(player.call("get_look_interact_prompt"))
	var secondary: String = str(player.call("get_look_secondary_prompt"))
	var point_ok: bool = true
	if absf(got - d) > 0.01:
		printerr("[phase C] FAIL d=%.2f: centre %.4f (want %.2f)" % [
			d, got, d])
		point_ok = false
	if pred != want_reach:
		printerr("[phase C] FAIL d=%.2f: interact=%s (want %s)" % [
			d, str(pred), str(want_reach)])
		point_ok = false
	if (sel != null) != want_take:
		printerr("[phase C] FAIL d=%.2f: selected=%s (want %s)" % [
			d, str(sel != null), str(want_take)])
		point_ok = false
	if (pick == "[F] PICK POCKET") != want_reach:
		printerr("[phase C] FAIL d=%.2f: pick='%s' vs predicate=%s" % [
			d, pick, str(pred)])
		point_ok = false
	if (secondary == "[F] [HOLD] TAKEDOWN") != want_take:
		printerr("[phase C] FAIL d=%.2f: secondary='%s' vs selected=%s" % [
			d, secondary, str(sel != null)])
		point_ok = false
	# Outcome agreement: strike the guard; the KO must land exactly when the
	# prompt selected it (same 2.4 m gate, same origin).
	player.call("_try_blackjack", guard)
	player.call("_tick_pending_melee", 0.5)
	var ko: bool = int(guard.get("state")) == 5
	if ko != want_take:
		printerr("[phase C] FAIL d=%.2f: KO=%s (want %s)" % [d, str(ko), str(want_take)])
		point_ok = false
	if point_ok:
		print("[phase C] PASS d=%.2f c=%.3f reach=%s take=%s ko=%s" % [
			d, got, str(pred), str(sel != null), str(ko)])
		print("[phase C] prompts d=%.2f pick='%s' secondary='%s'" % [
			d, pick, secondary])
	else:
		fails += 1
	player.queue_free()
	guard.queue_free()
	await process_frame


## Phase D: wind-up race for the contact gate (F-ALPHA-04 complement). Queue a
## swing with the guard at 2.39 m (inside: prompt selects, strike queues), move
## the guard out to ~2.42 m before the contact tick, and verify NO KO — the
## contact gate in _apply_blackjack_hit must refuse what the prompt-time gate
## accepted ("stepped out of reach during the wind-up: whiff"). The control
## with no movement verifies KO. Probe fixtures only; moves no NPC.
func _phase_d_windup(root: Node) -> void:
	var moved_ok: bool = await _windup_case(root, Vector3(600, 0, 0), true)
	var still_ok: bool = await _windup_case(root, Vector3(650, 0, 50), false)
	if moved_ok and still_ok:
		print("[phase D] PASS: wind-up race whiffs after step-out, KOs when still")
	else:
		printerr("[phase D] FAIL: moved_ok=%s still_ok=%s" % [str(moved_ok), str(still_ok)])
		fails += 1


func _windup_case(root: Node, at: Vector3, move_out: bool) -> bool:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	guard.name = "ProbeGuardD"
	guard.position = at
	guard.rotation = Vector3.ZERO # faces -Z, so +Z is behind
	root.add_child(guard)
	var player: Node3D = (load(THIEF_SCRIPT) as GDScript).new() as Node3D
	player.name = "ProbeThiefD"
	player.position = at
	root.add_child(player)
	guard.set_physics_process(false)
	player.set_physics_process(false)
	await process_frame
	var origin: Vector3 = player.call("interaction_reach_origin") as Vector3
	var h: float = origin.y - player.position.y
	var horiz: float = sqrt(maxf(2.39 * 2.39 - h * h, 0.01))
	player.position = at + Vector3(0, 0, horiz)
	guard.call("set_carried_item", { "name": "C Key", "kind": "key", "id": "c_key", "value": 5 })
	guard.set("state", 0)
	guard.set("detection", 0.0)
	await physics_frame
	var sel: Node3D = player.call("_find_nearest_guard", 2.4) as Node3D
	if sel == null:
		printerr("[phase D] FAIL: prompt did not select guard at 2.39 m")
		player.queue_free()
		guard.queue_free()
		await process_frame
		return false
	player.call("_try_blackjack", guard) # queues the hit; contact lands on tick
	if move_out:
		guard.position = at - Vector3(0, 0, 0.03) # step 3 cm further away
		await process_frame
	var now: Vector3 = player.call("interaction_reach_origin") as Vector3
	var got: float = now.distance_to(guard.global_position)
	player.call("_tick_pending_melee", 0.5)
	var ko: bool = int(guard.get("state")) == 5
	var want_ko: bool = not move_out
	var ok: bool = true
	if move_out and got <= 2.4:
		printerr("[phase D] FAIL: step-out did not clear the gate (c=%.3f)" % got)
		ok = false
	if ko != want_ko:
		printerr("[phase D] FAIL move_out=%s: KO=%s (want %s) at c=%.3f" % [
			str(move_out), str(ko), str(want_ko), got])
		ok = false
	if ok:
		print("[phase D] PASS move_out=%s c=%.3f ko=%s" % [str(move_out), got, str(ko)])
	player.queue_free()
	guard.queue_free()
	await process_frame
	return ok
