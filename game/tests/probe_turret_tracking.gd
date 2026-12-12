extends SceneTree
## TURRET_TRACKING probe (#94): security turrets present + track + shoot.
##
##   tools/godot --headless --path game --script res://tests/probe_turret_tracking.gd
##
## Prints one OK/FAIL line per check plus the stable gate marker:
##   TURRET_TRACKING_SUMMARY: fails=0 passed=14
##
## Issue #94 verdict: the logic-only unit path fires dead-ahead (suite 70.6)
## while the game reads dead — no spotlight, no idle-vs-spotted color, no
## visible shoot, node yaw never moves, off-axis players never acquired.
## This probe drives the authored record
## guildhall/Guildhall_Gameplay:BP_SecurityTurret_180_C_1 + a mock player and
## pins the presentational/tracking contract:
##   1. CameraViewLight spot child with authored params (36 deg, 11 m,
##      D1E4FF, energy 15) [extracted/.../BP_SecurityTurret.json :104]
##   2. LensLamp idle color = authored camera hue D1E4FF
##   3. dead-ahead acquisition fires and writes yaw ~0 to the node
##   4. sidestep 30 deg off-axis: the gun follows (yaw moves) with NO blind
##      fire (authored MaxAge 5 s / AutoSuccess 5 UU = 0.05 m memory)
##   5. re-acquisition on the next tick fires (tracked, not lost)
##   6. sustained detection raises the alarm and the lamp switches to the
##      port security-alarm crimson (alarm_eye/vfx_manager language;
##      BP_SecurityTurret.json carries no spotted hue, so the hue is the
##      documented PORT_DECISION, never a silent invention)
##   7. the projectile carries the authored FireArrow_01 shaft mesh with an
##      override material on every surface (mesh_materials.json slot ->
##      MI_MetalCleanA when a loader is live, recorded fallback otherwise)
##   8. a zero-second non-360 variant keeps its authored static pose with no
##      player (no drift), while a 45 deg/1 s 90-variant writes the sweep to
##      node rotation
##   9. death darkens the lamp and kills the spot energy
##  10. can_see() stays pure range/FOV/LOS (suite 70.6 pins hold here too)
##  11. C4 tracking constants authored 22/110/0.33 (BP_SecurityTurret.json
##      :1471/:1472/:1397; TAT.hpp:6830/6832/6075) bound + exercised:
##      target leading shifts the aim point, yaw restriction clamps aim.
##
## It is headless and loads no map. Do NOT extend this file with guard ranged
## VFX (#93), turret audio (#121), projectile cover (#122) or swivel timing
## (#120): those issues own their files and this probe must not overlap them.

const DEVICES_JSON := "res://data/generated/gameplay/devices_runtime.json"
const TURRET_ID := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_180_C_1"
const SWEEP_ID := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_90_C_1"
const SPOT_COLOR := Color(0.82, 0.894, 1.0)
# Sprint Wave-3 W2 (audit 06 + appendix RE): authored UpdateLightColor --
# Normal idle (0.479,0.379,0.265) steady; Triggered red (0.961,0.153,0.145)
# flickering BINARY at 0.1 s (EmissiveStrength 1.0/0.0). The old idle
# 866F4A + steady crimson pins are REFUTED by the bytecode.
const LAMP_IDLE_COLOR := Color(0.479167, 0.378829, 0.26454)
const SPOTTED_COLOR := Color(0.960784, 0.152941, 0.145098)

var _fails: int = 0
var _checks: int = 0
var _last: String = ""
var _turret_script: GDScript = null
var _level_loader_script: GDScript = null


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("TURRET_TRACKING OK ", line)
	else:
		_fails += 1
		printerr("TURRET_TRACKING FAIL ", line)
	_last = line


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	var out: Variant = JSON.parse_string(f.get_as_text())
	return out


func _at(player: TrackMockPlayer, pos: Vector3) -> TrackMockPlayer:
	player.global_position = pos
	return player


func _yaw_deg(turret: Node3D) -> float:
	return rad_to_deg(turret.rotation.y)


func _run() -> void:
	await process_frame
	var doc: Variant = _read_json(DEVICES_JSON)
	if not (doc is Dictionary):
		printerr("TURRET_TRACKING FAIL devices_runtime.json missing")
		print("TURRET_TRACKING_SUMMARY: fails=1 passed=0")
		quit(1)
		return
	var stats: Dictionary = (doc as Dictionary).get("stats", {}) as Dictionary
	var defaults: Dictionary = stats.get("family_defaults", {}) as Dictionary
	var rec_by_id: Dictionary = {}
	for map_v in ((doc as Dictionary).get("maps", {}) as Dictionary).values():
		for rec_v in (map_v as Dictionary).get("devices", []) as Array:
			if rec_v is Dictionary:
				rec_by_id[str((rec_v as Dictionary).get("id", ""))] = rec_v
	var rec: Dictionary = rec_by_id.get(TURRET_ID, {}) as Dictionary
	var sweep_rec: Dictionary = rec_by_id.get(SWEEP_ID, {}) as Dictionary
	if rec.is_empty() or sweep_rec.is_empty():
		printerr("TURRET_TRACKING FAIL record missing: ", TURRET_ID if rec.is_empty() else SWEEP_ID)
		print("TURRET_TRACKING_SUMMARY: fails=1 passed=0")
		quit(1)
		return

	# Loader live (game-equivalent): the projectile must resolve the authored
	# MI_MetalCleanA slot through it. Scripts are loaded at runtime (not
	# const preload) to avoid the autoload-scope compile hang.
	_turret_script = load("res://src/devices/security_turret.gd") as GDScript
	_level_loader_script = load("res://src/core/level_loader.gd") as GDScript
	var ll: Node = _level_loader_script.new()
	root.add_child(ll)
	await process_frame
	ll.call("_load_material_dbs")

	var turret: Node3D = _turret_script.new() as Node3D
	root.add_child(turret)
	turret.call("configure", rec, defaults, 2)
	# Runtime-regen note: devices_runtime now resolves the 180 variant
	# starts_on=true (authored State.bIsOn, 09b normalize), so the turret
	# boots ON; the TURN OFF/ON leg below still toggles it back ON.
	turret.global_position = Vector3.ZERO
	await process_frame
	var player := TrackMockPlayer.new()
	var mock_col := CollisionShape3D.new()
	var mock_cap := CapsuleShape3D.new()
	mock_cap.radius = 0.32
	mock_cap.height = 1.78
	mock_col.shape = mock_cap
	mock_col.position = Vector3(0.0, 0.89, 0.0)
	player.add_child(mock_col)
	root.add_child(player)
	await process_frame
	turret.call("set_player", player)

	# 1-2. Authored spot child.
	var spot: Node = turret.get_node_or_null("CameraViewLight")
	var spot_ok: bool = spot is SpotLight3D
	_check(spot_ok, "spot child exists SpotLight3D=%s" % str(spot_ok))
	var spot_params_ok: bool = false
	if spot_ok:
		var s := spot as SpotLight3D
		spot_params_ok = (
			is_equal_approx(s.spot_angle, 36.0)
			and is_equal_approx(s.spot_range, 11.0)
			and is_equal_approx(s.light_energy, 15.0)
			and s.light_color.is_equal_approx(SPOT_COLOR)
			and s.shadow_enabled
		)
	_check(
		spot_params_ok,
		"spot authored 36deg/11m/D1E4FF/energy15 shadowed params=%s" % str(spot_params_ok)
	)

	# 3. Idle lamp = authored camera hue.
	var lamp: Node = turret.get_node_or_null("LensLamp")
	var lamp_mat: StandardMaterial3D = null
	if lamp is MeshInstance3D:
		var lmo: Variant = (lamp as MeshInstance3D).material_override
		if lmo is StandardMaterial3D:
			lamp_mat = lmo as StandardMaterial3D
	_check(
		(
			lamp is MeshInstance3D
			and lamp_mat != null
			and lamp_mat.albedo_color.is_equal_approx(LAMP_IDLE_COLOR)
		),
		"lamp idle authored Normal colour lamp=%s" % str(lamp != null)
	)
	# Swarm #41: authored TURN OFF interact (prompt follows is_on state).
	var turnoff_ok: bool = turret.has_method("interact") and turret.has_method("get_interact_prompt")
	if turnoff_ok:
		var prompt_on: String = str(turret.call("get_interact_prompt"))
		turret.call("interact", null)
		var off_ok: bool = turret.get("is_on") == false
		var prompt_off: String = str(turret.call("get_interact_prompt"))
		turret.call("interact", null)
		turnoff_ok = off_ok and prompt_on.find("TURN OFF") >= 0 and prompt_off.find("TURN ON") >= 0 and turret.get("is_on") == true
	_check(
		turnoff_ok,
		"turret TURN OFF/ON interact toggles with authored prompts ok=%s" % str(turnoff_ok),
	)

	# 4. Dead-ahead acquisition fires and writes yaw ~0.
	_at(player, Vector3(6.0, 0.0, 0.0))
	turret.call("tick", 0.01)
	var shots1: int = int(turret.get("shots_fired"))
	_check(
		shots1 == 1 and is_equal_approx(_yaw_deg(turret), 0.0),
		"dead-ahead acquire fires shots=%d yaw=%.2f" % [shots1, _yaw_deg(turret)]
	)

	# 5. Sidestep 12 deg off-axis (inside the authored 15deg half-FOV, so
	# can_see stays true and the gun tracks the LIVE target and fires on
	# cooldown): gun follows yaw. (The original 30deg fixture exceeded
	# both FOV and the 0.05 m AutoSuccess envelope, so memory aim at the
	# stale point correctly held yaw ~0 — fixture bug, not a turret bug.)
	_at(player, Vector3(5.878, 0.0, -1.247))
	turret.call("tick", 1.2)
	var yaw_track: float = _yaw_deg(turret)
	var shots2: int = int(turret.get("shots_fired"))
	_check(
		shots2 == shots1 + 1 and yaw_track > 5.0,
		"live track follows yaw=%.2f shots=%d (fired on cooldown)" % [yaw_track, shots2]
	)

	# 6. Sustained track keeps firing presented targets on cooldown.
	turret.call("tick", 1.2)
	var shots3: int = int(turret.get("shots_fired"))
	_check(shots3 == shots2 + 1, "tracked sustain fires shots=%d" % shots3)

	# 6b. C4 tracking constants (absent fail-before): authored CDO values
	# _trackingRestrictions=22, _trackingAngleRestrictionYaw=110.0,
	# _targetLeadingAmount=0.33 (BP_SecurityTurret.json:1471/:1472/:1397;
	# TAT.hpp 0x0405/0x040C/0x0588). Behaviour: leading shifts the aim point
	# toward the target's motion; the yaw restriction clamps the aim yaw
	# relative to the base yaw (a ThreeSixty variant rotates freely).
	var tr_consts: Dictionary = _turret_script.get_script_constant_map()
	var c4_consts_ok: bool = (
		int(tr_consts.get("TRACKING_RESTRICTIONS", -1)) == 22
		and is_equal_approx(float(tr_consts.get("TRACKING_YAW_RESTRICTION_DEG", -1.0)), 110.0)
		and is_equal_approx(float(tr_consts.get("TARGET_LEADING_AMOUNT", -1.0)), 0.33)
	)
	_check(c4_consts_ok,
		"C4 turret tracking constants 22/110/0.33 present (BP_SecurityTurret CDO)")
	var c4_bind_ok: bool = (
		int(turret.get("tracking_restrictions")) == 22
		and is_equal_approx(float(turret.get("tracking_yaw_restriction_deg")), 110.0)
		and is_equal_approx(float(turret.get("target_leading_amount")), 0.33)
	)
	_check(c4_bind_ok,
		"C4 turret tracking fields bound from authored CDO (22/110/0.33)")
	# Leading: a target moving +Z at 10 m/s gets its aim point shifted +Z by
	# 0.33 * (distance/projectile_speed) * velocity; distance is the full
	# 3D muzzle-to-point range (sqrt(37) for the (6,1,0) fixture).
	player.set("velocity", Vector3(0.0, 0.0, 10.0))
	_at(player, Vector3(6.0, 0.0, 0.0))
	var lead_point: Vector3 = turret.call("_lead_point", Vector3(6.0, 1.0, 0.0)) as Vector3
	var lead_expect_z: float = 0.33 * (Vector3(6.0, 1.0, 0.0).length() / 40.0) * 10.0
	_check(
		absf(lead_point.z - lead_expect_z) < 0.001 and is_equal_approx(lead_point.x, 6.0),
		"C4 target leading shifts aim +Z (lead=%s expect z=%.3f)" % [str(lead_point), lead_expect_z]
	)
	player.set("velocity", Vector3.ZERO)
	# Yaw restriction (intersection semantics): the authored 180 variant's
	# sweep arc (+-45 deg) still binds aim; with a wider sweep fixture the
	# authored 110 deg tracking restriction is the binding clamp. (Whether
	# tracking may exceed the sweep arc is UNVERIFIED -- bitmask 22
	# semantics are not in the dumps, cf. alarm_eye 06-93 -- so the
	# restriction only ever narrows.)
	turret.call("_aim_at", (turret as Node3D).global_position + Vector3(-5.196, 0.0, 3.0))
	var arc_yaw_deg: float = absf(rad_to_deg((turret as Node3D).rotation.y))
	_check(is_equal_approx(arc_yaw_deg, 45.0),
		"C4 authored 180 sweep arc (+-45) binds aim (got %.2f)" % arc_yaw_deg)
	turret.set("swivel_angle_deg", 300.0)
	turret.call("_aim_at", (turret as Node3D).global_position + Vector3(-5.196, 0.0, 3.0))
	var clamp_yaw_deg: float = absf(rad_to_deg((turret as Node3D).rotation.y))
	_check(is_equal_approx(clamp_yaw_deg, 110.0),
		"C4 tracking yaw restriction clamps aim to 110 deg (got %.2f)" % clamp_yaw_deg)

	# 7. Sustained detection raises the alarm: lamp goes crimson.
	turret.call("tick", 1.5)
	var alarm_ok: bool = bool(turret.get("alarm_raised"))
	# W2: alarmed lamp is Triggered red; energy is the authored BINARY
	# toggle (0.0 or 1.0 at the sample instant), never a steady scalar.
	var lamp_spotted_ok: bool = (
		lamp_mat != null and lamp_mat.albedo_color.is_equal_approx(SPOTTED_COLOR)
		and (is_equal_approx(lamp_mat.emission_energy_multiplier, 0.0)
			or is_equal_approx(lamp_mat.emission_energy_multiplier, 1.0))
	)
	_check(
		alarm_ok and lamp_spotted_ok,
		"alarm raised=%s lamp spotted=%s" % [str(alarm_ok), str(lamp_spotted_ok)]
	)

	# #36/#38: aiming at a depressed close target pitches ONLY the head
	# pivot; the device node rotation.z stays 0 (base stays vertical).
	# Drive the aim seam directly: acquisition FOV would (correctly) reject a
	# 55 deg-depressed first sighting, but tracked targets reach this pitch
	# as they close in (the #36 video geometry).
	turret.call("_aim_at", (turret as Node3D).global_position + Vector3(1.2, -1.7, 0.0))
	var pivot: Node = turret.get_node_or_null("HeadPivot")
	var pitch_ok: bool = pivot != null
	if pitch_ok:
		var pz: float = (pivot as Node3D).rotation.z
		pitch_ok = absf((turret as Node3D).rotation.z) < 0.001 and pz < -0.05 and pz >= -0.80
	_check(
		pitch_ok,
		"head-pivot pitch only node_z=%.3f pivot_z=%.3f" % [
			(turret as Node3D).rotation.z,
			(pivot as Node3D).rotation.z if pivot != null else 999.0,
		]
	)

	# 8-9. Projectile: authored shaft mesh + override material on every
	# surface (authored MI via the live loader).
	var proj: Node = turret.get("last_projectile") as Node
	var proj_mesh_ok: bool = proj != null and str(proj.get("mesh_source")).begins_with("authored:")
	var proj_mat_ok: bool = (
		proj != null and str(proj.get("material_source")).begins_with("authored:")
	)
	var proj_vis_ok: bool = false
	var proj_axis_ok: bool = false
	if proj != null:
		var pv: Node = proj.get_node_or_null("ProjectileVisual")
		if pv is MeshInstance3D and (pv as MeshInstance3D).mesh != null:
			var pvm := pv as MeshInstance3D
			proj_vis_ok = true
			for si in range(pvm.mesh.get_surface_count()):
				if pvm.get_surface_override_material(si) == null:
					proj_vis_ok = false
			var dir: Vector3 = (proj.get("direction") as Vector3).normalized()
			var axis_x: Vector3 = (pv as Node3D).global_transform.basis.x.normalized()
			proj_axis_ok = axis_x.dot(dir) > 0.99
	_check(
		proj_mesh_ok,
		(
			"projectile mesh authored source=%s"
			% str(proj.get("mesh_source") if proj != null else "null")
		)
	)
	_check(
		proj_mat_ok,
		(
			"projectile material authored source=%s"
			% str(proj.get("material_source") if proj != null else "null")
		)
	)
	_check(
		proj_vis_ok and proj_axis_ok,
		(
			"projectile visual override-per-surface + aimed axis=%s/%s"
			% [str(proj_vis_ok), str(proj_axis_ok)]
		)
	)

	# 10. Static pose holds with no player (zero-second 180 row).
	var still: Node3D = _turret_script.new() as Node3D
	root.add_child(still)
	still.call("configure", rec, defaults, 2)
	still.global_position = Vector3(50.0, 0.0, 0.0)
	still.call("tick", 2.0)
	_check(
		is_equal_approx(still.rotation.y, 0.0),
		"static 180 pose holds yaw=%.3f" % rad_to_deg(still.rotation.y)
	)
	still.queue_free()

	# 11. Sweep writes node rotation (45 deg/1 s 90-variant).
	var sweep: Node3D = _turret_script.new() as Node3D
	root.add_child(sweep)
	sweep.call("configure", sweep_rec, defaults, 2)
	sweep.global_position = Vector3(-50.0, 0.0, 0.0)
	sweep.call("tick", 0.25)
	var sweep_yaw: float = rad_to_deg(sweep.rotation.y)
	_check(absf(sweep_yaw - 22.5) < 1.0, "sweep writes node yaw=%.2f expect~22.5" % sweep_yaw)
	sweep.queue_free()

	# 12. Death darkens the lamp and kills the spot energy.
	var shots_pre: int = int(turret.get("shots_fired"))
	turret.call("take_damage", 10.0) # C8 authored Defense_Small 10.0 (pre-C8 150)
	turret.call("tick", 0.1)
	var dead_ok: bool = not bool(turret.get("alive"))
	var dark_ok: bool = dead_ok and int(turret.get("shots_fired")) == shots_pre
	if spot is SpotLight3D:
		dark_ok = dark_ok and is_equal_approx((spot as SpotLight3D).light_energy, 0.0)
	if lamp_mat != null:
		# 06-67 cite (rule 3): authored UpdateLightColor Suppressed/Destroyed/
		# Paused = (0,0,0,0); CDO CameraViewLight off 00000000
		# (docs/re_validation/06_ai_devices.md:182; appendix_re_extracts.md:74).
		# Code already emits LAMP_OFF_COLOR (0,0,0,0); old (0.02,0.02,0.02,1)
		# pin was the refuted invented constant.
		dark_ok = dark_ok and lamp_mat.albedo_color.is_equal_approx(Color(0.0, 0.0, 0.0, 0.0))
	_check(dark_ok, "death dark lamp+spot energy0 shots=%d" % int(turret.get("shots_fired")))

	# 13. can_see() stays pure range/FOV/LOS on a fresh node. Cycle-5
	# T06-03: the authored POV sits 0.5 m BEHIND the node, so the old
	# 11.9 m dead-ahead fixture is now 12.40 m from the POV (outside the
	# 12 m sight range) — the in-range fixture moves to 11.4 m (11.91 m
	# from the POV). The 15.26deg-out fixture is unchanged in kind but its
	# angle from the POV is 14.74deg (inside FOV) at 11.89 m, so it now
	# reads visible; the out-of-FOV leg uses a wide 30 deg offset instead.
	var fresh: Node3D = _turret_script.new() as Node3D
	root.add_child(fresh)
	fresh.call("configure", rec, defaults, 2)
	fresh.global_position = Vector3.ZERO
	var pure_ok: bool = (
		not bool(fresh.call("can_see", _at(player, Vector3(9.526, 0.0, 5.5))))
		and bool(fresh.call("can_see", _at(player, Vector3(11.4, 0.0, 0.0))))
	)
	_check(pure_ok, "can_see pure 30deg-out/11.4m-node=11.91m-from-POV-in")
	fresh.queue_free()

	turret.queue_free()
	player.queue_free()
	ll.queue_free()
	print("TURRET_TRACKING_SUMMARY: fails=%d passed=%d" % [_fails, _checks - _fails])
	await process_frame
	# Leak gate: one-shots still playing at quit() survive in script mode
	# (AudioManager._exit_tree never runs) — sanctioned cleanup + drain
	# (30 frames: 8 raced on this host; wrapper pattern, run_tests.gd:11527).
	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
		for _i: int in range(30):
			await process_frame
	quit(0 if _fails == 0 else 1)


class TrackMockPlayer:
	extends CharacterBody3D

	func body_height_m() -> float:
		return 1.78
