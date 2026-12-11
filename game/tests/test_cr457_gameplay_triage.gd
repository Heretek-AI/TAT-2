extends SceneTree
## PR #457 CodeRabbit gameplay triage (Depth-1 CR-V): regression pins for
## the still-valid threads only -- disguise primary dispatch (CXcrA), #04 fairy guard-API theft, #05
## slithersap
## pre-collision impact gate, #31 smoke extents Godot axes, #32 secondary
## charge counts by tool ID, #39 downed-body registration retention,
## #40 power-source repair timer while broken, #41 overlapping slip
## puddles, #43 touch Map InputEventAction consumer.
## (#02/#07 loot locks, #03 gramophone no-op, #06 fairy seating and #42
## dash seating were verified already-reconciled/authored on live HEAD
## and are pinned by their existing suites, not duplicated here.)
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cr457_gameplay_triage.gd

const RR = preload("res://src/ai/reaction_roles.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		printerr("CR457_GAMEPLAY_TRIAGE TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _ready_parent() -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	return n


func _test_slithersap_pre_collision() -> void:
	var host := _ready_parent()
	var script_res: GDScript = load("res://src/player/slithersap_projectile.gd") as GDScript
	# Fast pre-collision speed, post-bounce linear_velocity below threshold:
	# must still detonate (body_entered fires after the physics step).
	# Hosted in-tree so _detonate's global_position / autoload lookups run.
	var fast: Node = script_res.new()
	host.add_child(fast)
	fast.set("_pre_collision_speed", 12.0)
	fast.set("linear_velocity", Vector3(1.0, 0.0, 0.0))
	fast.call("_on_body_entered", null)
	_check(bool(fast.get("_detonated")),
		"#05 slithersap detonates on pre-collision speed 12 despite post-bounce 1.0",
		"#05 slithersap did NOT detonate: pre=12 post=1.0 settled=%s" % str(fast.get("_settled")))
	if is_instance_valid(fast):
		fast.queue_free()
	# Slow pre-collision speed, high current velocity: must settle, not boom.
	var slow: Node = script_res.new()
	host.add_child(slow)
	slow.set("_pre_collision_speed", 2.0)
	slow.set("linear_velocity", Vector3(8.0, 0.0, 0.0))
	slow.call("_on_body_entered", null)
	_check(bool(slow.get("_settled")) and not bool(slow.get("_detonated")),
		"#05 slithersap settles on pre-collision speed 2 despite current 8.0",
		"#05 slithersap wrongly detonated/settled: settled=%s detonated=%s" % [
			str(slow.get("_settled")), str(slow.get("_detonated"))])
	if is_instance_valid(slow):
		slow.queue_free()
	host.queue_free()


func _test_power_repair_timer() -> void:
	var script_res: GDScript = load("res://src/devices/power_source.gd") as GDScript
	var ps: Node = script_res.new()
	ps.set("auto_reset_seconds", 10.0)
	ps.set("switched_on", true)
	ps.set("_is_on", true)
	ps.set("health", 20.0)
	ps.set("max_health", 20.0)
	ps.call("take_damage", 999.0)
	_check(bool(ps.get("broken")) and float(ps.call("auto_reset_remaining")) > 0.0,
		"#40 lethal damage on ON supply keeps repair timer armed",
		"#40 timer cleared by set_power_state: broken=%s remaining=%.2f" % [
			str(ps.get("broken")), float(ps.call("auto_reset_remaining"))])
	ps.call("tick", 11.0)
	_check(not bool(ps.get("broken")) and bool(ps.call("is_powered")),
		"#40 broken ON supply auto-repairs and re-powers on tick",
		"#40 supply stuck broken: broken=%s powered=%s" % [
			str(ps.get("broken")), str(ps.call("is_powered"))])
	# Unbroken semantics unchanged: ON clears the off-reset timer.
	ps.call("set_power_state", false)
	var armed: float = float(ps.call("auto_reset_remaining"))
	ps.call("set_power_state", true)
	_check(armed > 0.0 and float(ps.call("auto_reset_remaining")) == 0.0,
		"#40 OFF arms timer / ON (unbroken) clears it (unchanged)",
		"#40 unbroken arm/clear regressed: armed=%.2f after_on=%.2f" % [
			armed, float(ps.call("auto_reset_remaining"))])
	ps.free()


func _test_slip_overlap() -> void:
	var host := _ready_parent()
	var thief := FakeThief.new()
	thief.add_to_group("player")
	host.add_child(thief)
	var puddle_script: GDScript = load("res://src/interact/slip_puddle.gd") as GDScript
	var pa: Node = puddle_script.new()
	var pb: Node = puddle_script.new()
	host.add_child(pa)
	host.add_child(pb)
	pa.call("_on_body_entered", thief)
	_check(is_equal_approx(thief.speed_multiplier, 1.6) and is_equal_approx(thief.jump_velocity, 0.0),
		"#41 enter A applies x1.6 + jump-off",
		"#41 enter A: speed=%.3f jump=%.2f" % [thief.speed_multiplier, thief.jump_velocity])
	pb.call("_on_body_entered", thief)
	_check(is_equal_approx(thief.speed_multiplier, 1.6),
		"#41 enter B keeps shared x1.6 (no stacking)",
		"#41 enter B stacked: speed=%.3f (want 1.6)" % thief.speed_multiplier)
	pa.call("_on_body_exited", thief)
	_check(is_equal_approx(thief.speed_multiplier, 1.6) and is_equal_approx(thief.jump_velocity, 0.0),
		"#41 exit A keeps B's slippery effect + jump-off",
		"#41 exit A restored early: speed=%.3f jump=%.2f" % [
			thief.speed_multiplier,
			thief.jump_velocity,
		])
	pb.call("_on_body_exited", thief)
	_check(is_equal_approx(thief.speed_multiplier, 1.0) and is_equal_approx(thief.jump_velocity, 5.0),
		"#41 exit B (last) restores baseline speed + jump",
		"#41 exit B did not restore baseline: speed=%.3f jump=%.2f" % [
			thief.speed_multiplier,
			thief.jump_velocity,
		])
	pa.queue_free()
	pb.queue_free()
	thief.queue_free()
	host.queue_free()


func _test_secondary_charges() -> void:
	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: Node = thief_script.new()
	player.set("_loadout_secondary_a", "slithersap")
	player.set("_loadout_secondary_b", "smoke_bomb")
	var slots: Array = player.call("get_tool_slots") as Array
	var by_slot := {}
	for s_v: Variant in slots:
		var s: Dictionary = s_v as Dictionary
		by_slot[int(s.get("slot", 0))] = s
	var sap_count: int = int((by_slot.get(2, {}) as Dictionary).get("count", -99))
	var smoke_count: int = int((by_slot.get(3, {}) as Dictionary).get("count", -99))
	_check(sap_count == 4 and smoke_count == 1,
		"#32 swapped seats report charges by tool ID (sap=4 smoke=1)",
		"#32 swapped-seat counts wrong: seatA(sap)=%d seatB(smoke)=%d (want 4/1)" % [
			sap_count,
			smoke_count,
		])
	player.free()


# PORT_DECISION (CR457#39 adjudication, C2-06-4): prune retains downed-body
# events until release_body_event; no UE lifecycle dump authorises expiry.
func _test_reaction_body_retention() -> void:
	var rr: Object = RR.new()
	rr.call("reset")
	var ev_id: int = 0x40000000 + 777_001
	var r1: String = RR.claim_hearing(ev_id, "vision.guard_downed", "Heavy", 101, 0)
	var r2: String = RR.claim_hearing(ev_id, "vision.guard_downed", "Heavy", 102, 0)
	_check(r1 == RR.ROLE_INVESTIGATOR and r2 == RR.ROLE_INVESTIGATOR and RR.claim_count(ev_id) == 2,
		"#39 two witnesses claim the downed-body slots",
		"#39 initial claims wrong: r1=%s r2=%s count=%d" % [r1, r2, RR.claim_count(ev_id)])
	RR.prune(2000)
	var r3: String = RR.claim_hearing(ev_id, "vision.guard_downed", "Heavy", 103, 2000)
	_check(r3 == RR.ROLE_STANDBY and RR.claim_count(ev_id) == 2,
		"#39 prune keeps downed-body registration; third witness Standby",
		"#39 third witness got %s count=%d after prune (cap reopened)" % [
			r3,
			RR.claim_count(ev_id),
		])
	_check(rr.has_method("release_body_event"),
		"#39 release_body_event exists for body recovery/scene exit",
		"#39 release_body_event missing: retained body state can never be released")
	if rr.has_method("release_body_event"):
		rr.call("release_body_event", ev_id)
		RR.prune(100_000)
		var r4: String = RR.claim_hearing(ev_id, "vision.guard_downed", "Heavy", 104, 100_000)
		_check(r4 == RR.ROLE_INVESTIGATOR,
			"#39 released body event frees the synthetic id for a fresh claim",
			"#39 after release claim=%s (want investigator on fresh event)" % r4)
	rr.call("reset")


func _test_smoke_extents() -> void:
	var mc_script: GDScript = load("res://src/missions/mission_controller.gd") as GDScript
	var consts: Dictionary = mc_script.get_script_constant_map()
	var mc_ext: Vector3 = consts.get("SMOKE_HALF_EXTENTS", Vector3.ZERO) as Vector3
	_check(mc_ext == Vector3(2.5, 2.0, 2.5),
		"#31 mission SMOKE_HALF_EXTENTS is Godot-axis (2.5, 2.0, 2.5)",
		"#31 mission extents=%s (want (2.5, 2.0, 2.5))" % str(mc_ext))
	var host := _ready_parent()
	var vfx: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	var plume: Node = vfx.call("spawn_smoke_plume", host, Vector3.ZERO)
	var billow: Node = plume.get_node_or_null("PlumeBillow") if plume != null else null
	var ext_got: Vector3 = Vector3.ZERO
	if billow != null and billow.get("process_material") != null:
		ext_got = (billow.get("process_material") as ParticleProcessMaterial).emission_box_extents
	_check(ext_got == Vector3(2.5, 2.0, 2.5),
		"#31 plume default extents are Godot-axis (2.5, 2.0, 2.5)",
		"#31 plume billow extents=%s (want (2.5, 2.0, 2.5))" % str(ext_got))
	if plume != null:
		plume.queue_free()
	host.queue_free()


func _test_fairy_guard_api() -> void:
	var host := _ready_parent()
	var guard := FakeGuard.new()
	host.add_child(guard)
	# Real guard shape: CarriedItemNode under visual_root, not a direct child.
	var visual := Node3D.new()
	visual.name = "visual_root"
	guard.add_child(visual)
	var proxy := FakeProxy.new()
	proxy.name = "CarriedItemNode"
	proxy.add_to_group("loot")
	proxy.set_meta("collected", false)
	visual.add_child(proxy)
	var thief := FakeThief.new()
	host.add_child(thief)
	# Deterministic roll: find a seed whose first randf*100 passes the
	# minor-key chance (1.0) used by the shared steal roll.
	var found_seed: int = -1
	for s in range(0, 20_000):
		seed(s)
		if randf() * 100.0 <= 1.0:
			found_seed = s
			break
	seed(found_seed if found_seed >= 0 else 0)
	var fairy_script: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy: Node = fairy_script.new()
	fairy.set("mark", guard)
	fairy.set("thief", thief)
	host.add_child(fairy)
	fairy.call("_arrive")
	_check(guard.stolen_flag and guard.carried_item.is_empty() and not proxy.proxied,
		"#04 fairy steals via guard inventory API (not visual_root proxy)",
		"#04 fairy stole nothing: api=%s pocket_empty=%s proxy_interact=%s" % [
			str(guard.stolen_flag), str(guard.carried_item.is_empty()), str(proxy.proxied)])
	host.queue_free()


func _test_touch_map_action() -> void:
	# CanvasLayer cannot parent under Node3D (rp_child error): host it on root.
	var host := Node.new()
	root.add_child(host)
	var overlay_script: GDScript = load("res://src/ui/map_clues_overlay.gd") as GDScript
	# Overlay is a Control (root from map_clues_overlay.gd), not a CanvasLayer:
	# a CanvasLayer cast yields null and every call on it errors (harness bug).
	var overlay: Control = overlay_script.new() as Control
	host.add_child(overlay)
	overlay.set("visible", true)
	await process_frame
	var ev := InputEventAction.new()
	ev.action = "map_toggle"
	ev.pressed = true
	overlay.call("_input", ev)
	_check(not overlay.visible,
		"#43 touch Map InputEventAction closes the open overlay",
		"#43 overlay still visible after InputEventAction map_toggle")
	host.queue_free()
	await process_frame


func _test_disguise_primary_dispatch() -> void:
	# CXcrA: Chameleon equips "disguise" as Primary, but
	# _use_equipped_primary() had no "disguise" branch, so the primary
	# action fell through to _try_blackjack() (stamina swing) instead of
	# toggling disguise on its own GE_Disguise cooldown. Real thief node:
	# equip disguise, fire the primary dispatch, assert disguise toggled
	# on + cooldown armed + NO blackjack swing (tool_used never emits
	# "blackjack"); then pin the blackjack path stays intact.
	var gs: Node = root.get_node_or_null("/root/GameState")
	var saved_thief: String = str(gs.get("thief_id")) if gs != null else ""
	if gs != null:
		gs.set("thief_id", "chameleon")
	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: Node = thief_script.new()
	var host := _ready_parent()
	host.add_child(player)
	await process_frame
	var seen: Array[String] = []
	var on_tool: Callable = func(id: String, _c: int) -> void: seen.append(id)
	player.connect("tool_used", on_tool)
	player.set("equipped_tool", "disguise")
	player.set("disguise_active", false)
	player.set("disguise_cooldown", 0.0)
	player.set("disguise_integrity", 100.0)
	player.call("_use_equipped_primary")
	_check(bool(player.get("disguise_active")) and float(player.get("disguise_cooldown")) > 0.0
			and "disguise" in seen and not ("blackjack" in seen),
		"CXcrA disguise primary dispatch toggles disguise on its cooldown (no blackjack fallthrough)",
		"CXcrA disguise dispatch wrong: active=%s cooldown=%.2f tool_used=%s" % [
			str(player.get("disguise_active")), float(player.get("disguise_cooldown")), str(seen)])
	# Cooldown gate: a second primary press while cooling must not toggle.
	player.call("_use_equipped_primary")
	_check(bool(player.get("disguise_active")),
		"CXcrA disguise primary respects its cooldown (no double toggle)",
		"CXcrA disguise double-toggled during cooldown: active=%s" % str(player.get("disguise_active")))
	# Blackjack path kept: equipping blackjack still swings blackjack.
	seen.clear()
	player.set("equipped_tool", "blackjack")
	player.call("_use_equipped_primary")
	_check("blackjack" in seen,
		"CXcrA blackjack primary dispatch unchanged",
		"CXcrA blackjack path regressed: tool_used=%s" % str(seen))
	host.queue_free()
	if gs != null:
		gs.set("thief_id", saved_thief)
	await process_frame


func _run() -> void:
	await _test_disguise_primary_dispatch()
	_test_slithersap_pre_collision()
	_test_power_repair_timer()
	_test_slip_overlap()
	_test_secondary_charges()
	_test_reaction_body_retention()
	_test_smoke_extents()
	_test_fairy_guard_api()
	await _test_touch_map_action()
	print("CR457_GAMEPLAY_TRIAGE SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)


class FakeThief:
	extends Node3D


	signal speed_multiplier_changed(v: float)


	var speed_multiplier: float = 1.0


	var jump_velocity: float = 5.0


class FakeProxy:
	extends Node3D
	var proxied: bool = false
	func interact(_actor: Node) -> void:
		proxied = true


class FakeGuard:
	extends Node3D
	var carried_item: Dictionary = { "kind": "key", "id": "key_vault", "value": 150 }
	var stolen_flag: bool = false
	func has_carried_item() -> bool:
		return not carried_item.is_empty()
	func steal_carried_item() -> Dictionary:
		if carried_item.is_empty():
			return {}
		stolen_flag = true
		var s: Dictionary = carried_item.duplicate(true)
		carried_item = {}
		return s
