extends SceneTree
## SWARM clinic (turret sweep + lamp state): reproduces the user report
## 'power switches dont animate, the lamps are all broken' against HEAD.
##
##   tools/godot --headless --path game --script res://tests/probe_turret_clinic.gd
##
## Prints one OK/FAIL line per check plus:
##   TURRET_CLINIC_SUMMARY: fails=N passed=N
##      e.g., for a 90_C it should print:
##        OK 90_C spot energy=15.0 angle=36.0 range=11.0
##        OK 90_C lamp idle albedo=(0.479,0.379,0.265,1.0) emission=1.0
##   TURRET_CLINIC_SUMMARY: fails=0 passed=3 (illustrative)
##
## Legs:
##  1. 90_C (authored ON, 45deg/1s/pause1/reset1): spot authored params,
##     idle lamp Normal, yaw sweeps over 3s of ticks (trapezoid), visible head
##     (fallback under pivot) follows node yaw.
##  2. Base OldManor C_10 (per-instance starts_on=true, 90deg/12s): spot/lamp
##     authored, yaw sweeps (slow), starts_on/is_on true.
##  3. 180_C (authored ON, direct-field 0.0 s): lamp ON (Normal), spot ON,
##     yaw static (authored-static pin, dump-verified).
##  4. 180_Triggered C_50 (authored OFF): lamp off-color (0,0,0,0), spot 0,
##     yaw frozen; activate_from() lights lamp+spot and sweep resumes.
##  5. Adopt path: a stand-in authored head adopted via adopt_turret_head
##     lands under HeadPivot with the LensLamp; direct-child LensLamp lookup
##     and recursive lookup both recorded.

const DEVICES_JSON := "res://data/generated/gameplay/devices_runtime.json"
const ID_90 := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_90_C_1"
const ID_BASE := "old_manor/OldManor_Gameplay:BP_SecurityTurret_C_10"
const ID_180 := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_180_C_1"
const ID_TRIG := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_C_50"
const SPOT_COLOR := Color(0.82, 0.894, 1.0)
const LAMP_NORMAL := Color(0.479167, 0.378829, 0.26454, 1.0)
const LAMP_OFF := Color(0.0, 0.0, 0.0, 0.0)

var _fails: int = 0
var _checks: int = 0
var _turret_script: GDScript = null


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("TURRET_CLINIC OK ", line)
	else:
		_fails += 1
		printerr("TURRET_CLINIC FAIL ", line)


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _yaw_deg(n: Node3D) -> float:
	return rad_to_deg(n.rotation.y)


func _lamp_node(t: Node3D) -> Node:
	var direct: Node = t.get_node_or_null("LensLamp")
	if direct != null:
		return direct
	var deep: Node = t.find_child("LensLamp", true, false)
	if deep != null:
		return deep
	var pivot: Node = t.get_node_or_null("HeadPivot")
	if pivot != null:
		return pivot.get_node_or_null("LensLamp")
	return null


func _lamp_check(t: Node3D, want_color: Color, want_energy: float, label: String) -> void:
	var lamp: Node = _lamp_node(t)
	var mat: StandardMaterial3D = null
	if lamp is MeshInstance3D:
		var m: Variant = (lamp as MeshInstance3D).material_override
		if m is StandardMaterial3D:
			mat = m as StandardMaterial3D
	var col_ok: bool = mat != null and mat.albedo_color.is_equal_approx(want_color)
	var ene_ok: bool = mat != null and is_equal_approx(mat.emission_energy_multiplier, want_energy)
	# Binary-toggle states (warning/triggered flicker) accept 0.0/1.0; the
	# caller pins steady states with an exact want_energy here.
	_check(
		col_ok and ene_ok,
		"%s lamp color_ok=%s energy_ok=%s albedo=%s emission_x=%s (want %s/%s)" % [
			label,
			str(col_ok),
			str(ene_ok),
			str(mat.albedo_color if mat != null else "null"),
			str(mat.emission_energy_multiplier if mat != null else -1.0),
			str(want_color),
			str(want_energy),
		],
	)


func _spot_check(t: Node3D, want_energy: float, label: String) -> void:
	var spot: Node = t.get_node_or_null("CameraViewLight")
	var s: SpotLight3D = spot as SpotLight3D
	var ok: bool = s != null \
		and is_equal_approx(s.spot_angle, 36.0) \
		and is_equal_approx(s.spot_range, 11.0) \
		and is_equal_approx(s.light_energy, want_energy) \
		and s.light_color.is_equal_approx(SPOT_COLOR)
	_check(
		ok,
		"%s spot angle=%s range=%s energy=%s color_ok=%s (want 36/11/%s/D1E4FF)" % [
			label,
			str(s.spot_angle if s != null else -1.0),
			str(s.spot_range if s != null else -1.0),
			str(s.light_energy if s != null else -1.0),
			str(s != null and s.light_color.is_equal_approx(SPOT_COLOR)),
			str(want_energy),
		],
	)


func _make(id: String, recs: Dictionary, defaults: Dictionary, pos: Vector3) -> Node3D:
	var rec: Dictionary = recs.get(id, {}) as Dictionary
	var n: Node3D = _turret_script.new() as Node3D
	root.add_child(n)
	n.call("configure", rec, defaults, 2)
	n.global_position = pos
	return n


func _run() -> void:
	await process_frame
	var doc: Variant = _read_json(DEVICES_JSON)
	if not (doc is Dictionary):
		printerr("TURRET_CLINIC FAIL devices_runtime.json missing")
		print("TURRET_CLINIC_SUMMARY: fails=1 passed=0")
		quit(1)
		return
	var stats: Dictionary = (doc as Dictionary).get("stats", {}) as Dictionary
	var defaults: Dictionary = stats.get("family_defaults", {}) as Dictionary
	var recs: Dictionary = {}
	for map_v in ((doc as Dictionary).get("maps", {}) as Dictionary).values():
		for rec_v in (map_v as Dictionary).get("devices", []) as Array:
			if rec_v is Dictionary:
				recs[str((rec_v as Dictionary).get("id", ""))] = rec_v
	for id: String in [ID_90, ID_BASE, ID_180, ID_TRIG]:
		if not recs.has(id):
			printerr("TURRET_CLINIC FAIL record missing ", id)
			print("TURRET_CLINIC_SUMMARY: fails=1 passed=0")
			quit(1)
			return

	_turret_script = load("res://src/devices/security_turret.gd") as GDScript

	# --- Leg 1: 90_C authored ON sweeps + lamp/spot authored ---
	var g90: Node3D = _make(ID_90, recs, defaults, Vector3(-50.0, 0.0, 0.0))
	await process_frame
	_spot_check(g90, 15.0, "90_C initial")
	_lamp_check(g90, LAMP_NORMAL, 1.0, "90_C initial")
	var yaw0: float = _yaw_deg(g90)
	# 3 s of ticks at the 10 Hz layer cadence (0.1 s steps x30).
	# Trapezoid: dwell +22.5 (0-1s), travel to -22.5 (1-2s), dwell(2-3s -amp),
	# return leg starts at t=3.0: expect yaw3 ~ -22.5 exactly.
	for _i: int in range(30):
		g90.call("tick", 0.1)
	var byaw3_leg1: float = _yaw_deg(g90)
	_check(
		absf(byaw3_leg1 - yaw0 + 22.5) < 3.0,
		"90_C sweeps over 3s yaw0=%.2f yaw3=%.2f expect yaw0-22.5" % [yaw0, byaw3_leg1],
	)
	_spot_check(g90, 15.0, "90_C after 3s ticks")
	_lamp_check(g90, LAMP_NORMAL, 1.0, "90_C after 3s ticks")
	# Head-drift leg: _apply_sweep writes the NODE yaw, so the fallback head
	# (child under HeadPivot) must track the SAME delta as the node. Snapshot
	# the head yaw BEFORE and AFTER the tick window instead of comparing to
	# the node yaw in mixed units.
	g90.queue_free()

	# --- Leg 1b: visible-head tracking (dedicated device, clean window) ---
	var gh: Node3D = _make(ID_90, recs, defaults, Vector3(-60.0, 0.0, 0.0))
	await process_frame
	var hnode: Node = gh.get("_head") as Node
	var hyaw_before: float = rad_to_deg((hnode as Node3D).global_rotation.y) if hnode is Node3D else 999.0
	var nyaw_before: float = _yaw_deg(gh)
	gh.call("tick", 0.5)
	gh.call("tick", 0.5)
	var hyaw_after: float = rad_to_deg((hnode as Node3D).global_rotation.y) if hnode is Node3D else 999.0
	var nyaw_after: float = _yaw_deg(gh)
	_check(
		hnode is Node3D and absf(hyaw_after - hyaw_before) > 1.0 \
			and absf((hyaw_after - hyaw_before) - (nyaw_after - nyaw_before)) < 0.5,
		"90_C head follows node yaw head_d=%.2f node_d=%.2f" % [hyaw_after - hyaw_before, nyaw_after - nyaw_before],
	)
	gh.queue_free()

	# --- Leg 2: base OldManor C_10 per-instance ON sweeps slowly ---
	var gbase: Node3D = _make(ID_BASE, recs, defaults, Vector3(50.0, 0.0, 0.0))
	await process_frame
	_spot_check(gbase, 15.0, "base initial")
	_lamp_check(gbase, LAMP_NORMAL, 1.0, "base initial")
	var byaw0: float = _yaw_deg(gbase)
	for _i: int in range(30):
		gbase.call("tick", 0.1)
	var byaw3: float = _yaw_deg(gbase)
	# 90deg/12s with 1s pause: t=3.0 is mid-travel at +45-90*((3-1)/12)=+30.
	_check(
		absf(byaw3 - 30.0) < 3.0,
		"base sweeps yaw0=%.2f yaw3=%.2f expect~+30 (90deg/12s pause1)" % [byaw0, byaw3],
	)
	gbase.queue_free()

	# --- Leg 3: 180_C authored ON + authored-static (direct 0.0 s) ---
	var g180: Node3D = _make(ID_180, recs, defaults, Vector3(0.0, 0.0, 60.0))
	await process_frame
	_spot_check(g180, 15.0, "180_C initial")
	_lamp_check(g180, LAMP_NORMAL, 1.0, "180_C initial")
	g180.call("tick", 2.0)
	_check(
		is_equal_approx(g180.rotation.y, 0.0),
		"180_C authored-static yaw=%.3f (direct-field 0.0s, dump-verified)" % rad_to_deg(g180.rotation.y),
	)
	g180.queue_free()

	# --- Leg 4: 180_Triggered authored OFF, then activate ---
	var gtrig: Node3D = _make(ID_TRIG, recs, defaults, Vector3(0.0, 0.0, -60.0))
	await process_frame
	_spot_check(gtrig, 0.0, "triggered off")
	_lamp_check(gtrig, LAMP_OFF, 0.0, "triggered off")
	gtrig.call("activate_from", null)
	await process_frame
	_spot_check(gtrig, 15.0, "triggered ON after activate")
	_lamp_check(gtrig, LAMP_NORMAL, 1.0, "triggered ON after activate")
	# Authored amp for the 180_Triggered variant = swivel_angle_deg/2 = 45.
	# Read it off the live device rather than hard-coding per variant.
	var trig_amp_deg: float = float(gtrig.get("swivel_angle_deg")) * 0.5
	gtrig.call("tick", 0.25)
	var trig_yaw: float = _yaw_deg(gtrig)
	_check(
		absf(trig_yaw - trig_amp_deg) < 1.0,
		"triggered ON sweeps yaw=%.2f expect amp~%.1f (dwell opens at +amp)" % [trig_yaw, trig_amp_deg],
	)
	# --- Leg 5: adopt path (lamp reparent check) ---
	var standin := Node3D.new()
	standin.name = "StandInHead"
	root.add_child(standin)
	standin.global_position = gtrig.global_position
	await process_frame
	gtrig.call("adopt_turret_head", standin)
	await process_frame
	var direct: Node = gtrig.get_node_or_null("LensLamp")
	var pivot: Node = gtrig.get_node_or_null("HeadPivot")
	var under: Node = (pivot.get_node_or_null("LensLamp") if pivot != null else null)
	var head_under: bool = standin.get_parent() == pivot
	_check(
		head_under and under != null,
		"adopt: head under pivot=%s lamp under pivot=%s direct-child lookup=%s(recursive find: %s)" % [
			str(head_under),
			str(under != null),
			str(direct != null),
			str(gtrig.find_child("LensLamp", true, false) != null),
		],
	)
	gtrig.call("release_turret_head")
	gtrig.queue_free()

	print("TURRET_CLINIC_SUMMARY: fails=%d passed=%d" % [_fails, _checks - _fails])
	if _fails == 0:
		print("PASS turret clinic fails=0")
	await process_frame
	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
		for _i: int in range(30):
			await process_frame
	quit(0 if _fails == 0 else 1)
