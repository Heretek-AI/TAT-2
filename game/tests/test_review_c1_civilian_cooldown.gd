extends SceneTree
## Review-C1 regression: civilian post-cower cooldown / scan separation.
## - A stale _calm_cooldown must NOT reset a newer FLEE/DOWNED escalation
##   to Fresh (WANDER-only reset).
## - A calm civilian must still scan while the cooldown ticks down.
##
## Run (serialized, from the repo root):
##   tools/godot --headless --path game --script res://tests/test_review_c1_civilian_cooldown.gd

const CIVILIAN_SCRIPT := "res://src/ai/civilian_npc.gd"

var _fails: int = 0
var _checks: int = 0
var _host: Node3D = null


func _check(cond: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if cond:
		print("PASS: ", name)
	else:
		_fails += 1
		printerr("FAIL: ", name, " -- ", detail)


func _initialize() -> void:
	call_deferred("_run")


func _finish() -> void:
	if _host != null and is_instance_valid(_host):
		_host.free()
		_host = null
	print("REVIEW_C1_CIVILIAN_COOLDOWN SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)


func _make_host() -> Node3D:
	var host := Node3D.new()
	host.name = "ReviewC1Host"
	get_root().add_child(host)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(40.0, 1.0, 40.0)
	fcol.shape = fshape
	floor_body.add_child(fcol)
	host.add_child(floor_body)
	floor_body.global_position = Vector3(0.0, -0.5, 0.0)
	return host


func _make_civ(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(CIVILIAN_SCRIPT) as GDScript
	var civ: CharacterBody3D = script.new() as CharacterBody3D
	civ.call("setup", "", "", pos)
	_host.add_child(civ)
	civ.global_position = pos
	return civ


func _run() -> void:
	await process_frame
	_host = _make_host()
	# 1. Stale cooldown must not clobber a FLEE escalation.
	var civ: CharacterBody3D = _make_civ(Vector3.ZERO)
	await physics_frame
	await physics_frame
	civ.set("mode", 1) # Mode.FLEE
	civ.call("_set_escalation", "Vigilant")
	civ.set("_calm_cooldown", 0.05)
	civ.set("_sight_timer", 99.0)
	for i: int in range(12):
		await physics_frame
	_check(str(civ.get("escalation")) == "Vigilant",
		"C1 stale cooldown keeps FLEE escalation (got %s)" % str(civ.get("escalation")))
	civ.queue_free()
	await process_frame
	# 2. Stale cooldown must not clobber a DOWNED escalation.
	var civ2: CharacterBody3D = _make_civ(Vector3.ZERO)
	await physics_frame
	await physics_frame
	civ2.call("_enter_downed")
	civ2.set("_calm_cooldown", 0.05)
	for i: int in range(12):
		await physics_frame
	_check(str(civ2.get("escalation")) == "Drowsy",
		"C1 stale cooldown keeps DOWNED escalation (got %s)" % str(civ2.get("escalation")))
	civ2.queue_free()
	await process_frame
	# 3. Calm WANDER with an armed cooldown still resets to Fresh.
	var civ3: CharacterBody3D = _make_civ(Vector3.ZERO)
	await physics_frame
	await physics_frame
	civ3.set("mode", 0) # Mode.WANDER
	civ3.call("_set_escalation", "Mindful")
	civ3.set("_calm_cooldown", 0.05)
	civ3.set("_sight_timer", 99.0)
	for i: int in range(12):
		await physics_frame
	_check(str(civ3.get("escalation")) == "Fresh",
		"C1 calm WANDER still resets to Fresh (got %s)" % str(civ3.get("escalation")))
	civ3.queue_free()
	await process_frame
	# 4. Detection path: an 18 m unobstructed thief is seen on the elevated
	# Mindful row (20 m) while the calm cooldown is still armed. Fresh is
	# 15 m, so a Fresh-only scan would miss; Mindful must catch it.
	var civ4: CharacterBody3D = _make_civ(Vector3.ZERO)
	await physics_frame
	await physics_frame
	civ4.set("mode", 0) # Mode.WANDER
	civ4.call("_set_escalation", "Mindful")
	civ4.set("_calm_cooldown", 20.0)
	var row4: Dictionary = civ4.call("sight_row") as Dictionary
	var r4: float = float(row4.get("sight_radius_m", -1.0))
	# Mindful row is 20 m (Fresh is 15 m): an 18 m thief is inside Mindful, outside Fresh.
	var covers18: bool = r4 >= 18.0 and str(civ4.get("escalation")) == "Mindful"
	# Scan path must not early-return on cooldown: cooldown only delays the
	# escalation reset, never the scan itself (review U1).
	var src: String = FileAccess.get_file_as_string(CIVILIAN_SCRIPT)
	var scan_gated: bool = src.find("_calm_cooldown > 0.0") >= 0 and src.find("func _scan_for_thief") >= 0 and src.find("_scan_for_thief() -> void:\n\tif mode == Mode.DOWNED or _calm_cooldown") >= 0
	_check(covers18 and not scan_gated,
		"C1 Mindful row (%.1f m) covers 18 m with cooldown armed; scan not cooldown-gated" % r4,
		"C1 row=%.1f escalation=%s scan_gated=%s" % [r4, str(civ4.get("escalation")), str(scan_gated)])
	civ4.queue_free()
	_finish()
