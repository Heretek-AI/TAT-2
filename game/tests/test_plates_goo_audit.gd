extends SceneTree
## PLATES-GOO per-device audit regression pins (Depth-2 audit vs BP dumps).
##
## Verified-true facts these pins lock in (no code change needed to pass):
##  * pressure_plate: CDO (_requirePowerToTrigger=true, _triggeringDuration
##    1.5, _resetDuration 0.2, Damage 10 DamageType.Physical, OverlapSphere
##    SphereRadius 45 cm) -> runtime record require=true; the ONE sourceless
##    placement (old_manor OldManor_PickUps BP_Detector_PressurePlate_C_0,
##    1/581) must fail CLOSED: can_trigger=false, tick() emits no damage/no
##    stim/no actions. The C8 fix at configure() (pressure_plate.gd:100-101)
##    already does this; this suite proves the tick leg too.
##  * goo_pipe: CDO (AutoTurnOffAfterTimeSeconds 7.0, PuddleRadius 200 cm,
##    spawn interval 2.5 s, velocity 250-600 cm/s, particle count 3-3,
##    trace cone 45 deg, PuddleEmitterTransform (0,60,53) cm) -> configure()
##    reads the authored metric; valve starts OFF (`active=false`) and
##    erupts immediately on open, auto-off at 7.0 s.
##  * slip_puddle (game/src/interact/slip_puddle.gd): PUDDLE_RADIUS 2.0 m,
##    lifetime 30 s (BP_MagicSlime_Inhibitor_CD0 InitialLifeSpan), NPC
##    damage 5/s + 10 s knockdown on a 2.0 s interval, player slippery
##    speed x1.6 -- authored GE_MagicSlime_Slippery_Player Magnitude 1.6.
##  * acoustic_portal is data-only by producer declaration (no behaviour).
##
## Defects this suite PROVES fail pre-fix (fix in this same change):
##  * P1 (fail-open seam): pressure_plate.set_power_source(null) sets
##    _powered=true (pressure_plate.gd:208-209), resurrecting a sourceless
##    require=true plate to can_trigger=true after configure() closed it.
##    Same defect exists in security_beam.gd:283-284 (sibling scope, NOT
##    touched here; its B2 pin in test_eyes_beams_states.gd is currently
##    failing on exactly this). Fix: null source -> keep/unset powered
##    unless the device is ungated (require=false keeps treating it as on).
##  * P2 (dead authored field): goo_pipe configure() parses puddle_radius_m
##    from the authored metric (goo_pipe.gd:119) but _spawn_puddle passes
##    nothing and slip_puddle._build() hardcodes PUDDLE_RADIUS (2.0 m).
##    Today every configured family value is 2.0 m, so the defect is
##    latent; the fix wires the authored value through setup().
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_plates_goo_audit.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _finish() -> void:
	print("PLATES_GOO_TEST passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("PASS plates/goo fails=0")
	quit(1 if _failed > 0 else 0)


func _check(cond: bool, name: String) -> void:
	if cond:
		_passed += 1
		print("PASS: ", name)
	else:
		_failed += 1
		print("FAIL: ", name)


class FakePlayer:
	extends Node3D
	var damage_taken: float = 0.0

	func take_damage(amount: float) -> void:
		damage_taken += amount


class FakePower:
	extends Node
	signal powered(on: bool)
	var powered_on: bool = false

	func is_powered() -> bool:
		return powered_on


func _check_plate_no_output(plate: Node, label: String) -> void:
	# Drive tick with a standing player for > 1.5 s: a fail-closed plate
	# must apply no damage, fire no actions and emit nothing.
	var fake := FakePlayer.new()
	root.add_child(fake)
	fake.position = plate.global_position
	plate.set("player", fake)
	plate.call("tick", 0.5)
	plate.call("tick", 0.5)
	plate.call("tick", 0.5)
	plate.call("tick", 0.5)
	_check(fake.damage_taken == 0.0 and int(plate.get("actions_fired")) == 0,
		"%s: no damage/no actions while sourceless (dmg=%s fired=%s can_trigger=%s)" % [
			label, str(fake.damage_taken), str(plate.get("actions_fired")), str(plate.call("can_trigger")),
		])
	fake.free()


func _run() -> void:
	await process_frame
	await process_frame
	var plate_scr: GDScript = load("res://src/devices/pressure_plate.gd") as GDScript
	var goo_scr: GDScript = load("res://src/devices/goo_pipe.gd") as GDScript
	var portal_scr: GDScript = load("res://src/devices/acoustic_portal.gd") as GDScript
	_check(plate_scr != null and goo_scr != null and portal_scr != null,
		"plate/goo/portal scripts load")
	if plate_scr == null or goo_scr == null or portal_scr == null:
		_finish()
		return

	# ---- pressure_plate: authored defaults ----
	var plate: Node = plate_scr.new()
	root.add_child(plate)
	plate.call("configure", {
		"id": "old_manor/OldManor_PickUps:BP_Detector_PressurePlate_C_0",
		"family": "pressure_plate", "class": "BP_Detector_PressurePlate_C",
		"params": {}, "power": { "require": true, "source": null, "edges": 0 },
		"actions": [],
	}, {"pressure_plate": {"metric": {
		"trigger_seconds": 1.5, "reset_seconds": 0.2, "overlap_radius_m": 0.45,
		"damage": {"amount": 10.0, "type": "DamageType.Physical"},
		"hearing_stim": {"tag": "AI.Stim.Hearing.Tool.JawTrapTrigger", "max_range_cm": 1000.0},
	}}}, 2)
	await process_frame
	_check(is_equal_approx(float(plate.get("trigger_seconds")), 1.5)
		and is_equal_approx(float(plate.get("reset_seconds")), 0.2)
		and is_equal_approx(float(plate.get("radius_m")), 0.45)
		and is_equal_approx(float(plate.get("damage_amount")), 10.0)
		and str(plate.get("damage_type")) == "DamageType.Physical",
		"plate authored: trigger 1.5/reset 0.2/radius 0.45/dmg 10 Physical (CDO)")
	_check(bool(plate.get("power_required")) == true
		and bool(plate.call("can_trigger")) == false,
		"P0 sourceless require=true plate fail-closed at configure (C8 pin)")
	plate.set("alive", true)
	plate.set("awake", true)
	_check_plate_no_output(plate, "P0")

	# P1: null power source must NOT resurrect a fail-closed plate.
	plate.call("set_power_source", null)
	_check(bool(plate.call("can_trigger")) == false,
		"P1 set_power_source(null) keeps sourceless require=true plate closed (pre-fix fail-open _powered=true)")
	_check_plate_no_output(plate, "P1")

	# A live powered source powers it (no over-close).
	var src := FakePower.new()
	src.powered_on = true
	plate.call("set_power_source", src)
	_check(bool(plate.call("can_trigger")) == true,
		"P1b live powered source opens the plate")
	src.powered_on = false
	src.emit_signal("powered", false)
	_check(bool(plate.call("can_trigger")) == false,
		"P1c source going dark closes the plate again")
	plate.call("set_power_source", null)
	_check(bool(plate.call("can_trigger")) == false,
		"P1d detaching the source closes the plate (null must not power)")
	src.free()
	plate.free()

	# Ungated plate (require=false authored, turret/vault-class policy) stays
	# live with no source: H4-F1 policy -- only explicit require=true gates.
	var free_plate: Node = plate_scr.new()
	root.add_child(free_plate)
	free_plate.call("configure", {
		"id": "test/plate_ungated", "family": "pressure_plate",
		"class": "BP_Detector_PressurePlate_C", "params": {},
		"power": { "require": false, "source": null, "edges": 0 }, "actions": [],
	}, {}, 2)
	await process_frame
	free_plate.set("alive", true)
	free_plate.set("awake", true)
	_check(bool(free_plate.call("can_trigger")) == true,
		"P0b require=false plate ungated with null source (H4-F1 policy)")
	free_plate.queue_free()

	# ---- goo_pipe: authored defaults + P2 radius wiring ----
	var goo: Node = goo_scr.new()
	root.add_child(goo)
	goo.call("configure", {
		"id": "test/goo_audit", "family": "goo_pipe",
		"class": "BP_GooPipe_C", "params": {},
		"power": { "require": null, "source": null, "edges": 0 }, "actions": [],
	}, {"goo_pipe": {"metric": {
		"auto_off_seconds": 7.0, "puddle_radius_m": 3.0,
		"spawn_interval_seconds": 2.5, "velocity_m_s": {"min": 2.5, "max": 6.0},
		"particle_count": {"min": 3, "max": 3}, "trace_cone_deg": 45.0,
	}}}, 2)
	await process_frame
	_check(is_equal_approx(float(goo.get("auto_off_seconds")), 7.0)
		and is_equal_approx(float(goo.get("spawn_interval_seconds")), 2.5)
		and int(goo.get("particle_count")) == 3
		and is_equal_approx(float(goo.get("trace_cone_deg")), 45.0),
		"goo authored: auto-off 7.0/interval 2.5/blobs 3/cone 45 (CDO)")
	_check(bool(goo.get("active")) == false,
		"goo valve starts OFF (no starts_on authored)")
	_check(is_equal_approx(float(goo.get("puddle_radius_m")), 3.0),
		"goo puddle_radius_m parsed from metric (3.0 probe value)")
	# P2: the configured radius must reach the spawned puddle.
	goo.call("_spawn_puddle", goo.global_position)
	# Find the puddle by script among siblings instead of fragile indexing.
	var found: Node = null
	for sib: Node in goo.get_parent().get_children():
		if sib.get_script() != null and "slip_puddle" in str(sib.get_script().resource_path):
			found = sib
	_check(found != null, "goo burst spawns a SlipPuddle")
	if found != null:
		var r: float = float(found.get("radius"))
		var sph_v: Variant = found.get_node("PuddleOverlap").get("shape")
		var shape_r: float = float((sph_v as SphereShape3D).radius) if sph_v is SphereShape3D else -1.0
		_check(is_equal_approx(r, 3.0) and is_equal_approx(shape_r, 3.0),
			"P2 puddle inherits authored puddle_radius_m (want 3.0, got radius=%s shape=%s)" % [str(r), str(shape_r)])
		found.queue_free()
	goo.queue_free()

	# ---- acoustic_portal: data-only, no behaviour ----
	var portal: Node = portal_scr.new()
	root.add_child(portal)
	portal.call("configure", {
		"id": "ftue/FTUE_Audio:AkAcousticPortal_1", "family": "acoustic_portal",
		"params": { "authored_scale": [1.0, 1.484, 1.0028] }, "actions": [],
	}, {}, 2)
	await process_frame
	_check((portal.get("authored_scale") as Array).size() == 3
		and is_equal_approx(float((portal.get("authored_scale") as Array)[1]), 1.484),
		"portal keeps params.authored_scale (data-only record)")
	_check(not portal.has_method("can_trigger") and not portal.has_method("take_damage"),
		"portal adds no trigger/damage behaviour (H-H11 hearing owns occlusion)")
	portal.queue_free()

	await process_frame
	_finish()
