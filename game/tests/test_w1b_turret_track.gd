extends SceneTree
## W1-B turret track regression (#94/#127/#93).
##
##   tools/godot --headless --path game --script res://tests/test_w1b_turret_track.gd
##
## Prints: W1B_TURRET_TRACK_SUMMARY: fails=0 passed=N

const DEVICES_JSON := "res://data/generated/gameplay/devices_runtime.json"
const TURRET_ID := "guildhall/Guildhall_Gameplay:BP_SecurityTurret_180_C_1"

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")
	# Hard watchdog so a wedged test can never hold the host lock.
	var wd: SceneTreeTimer = create_timer(20.0)
	wd.timeout.connect(
		func():
			printerr("W1B_TURRET_TRACK TIMEOUT")
			quit(2)
	)


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("W1B_TURRET_TRACK OK ", line)
	else:
		_fails += 1
		printerr("W1B_TURRET_TRACK FAIL ", line)


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	var out: Variant = JSON.parse_string(f.get_as_text())
	return out


func _run() -> void:
	await process_frame
	var doc: Variant = _read_json(DEVICES_JSON)
	if not (doc is Dictionary):
		printerr("W1B_TURRET_TRACK FAIL devices_runtime.json missing")
		print("W1B_TURRET_TRACK_SUMMARY: fails=1 passed=0")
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
	if rec.is_empty():
		printerr("W1B_TURRET_TRACK FAIL record missing")
		print("W1B_TURRET_TRACK_SUMMARY: fails=1 passed=0")
		quit(1)
		return

	var turret_scr: GDScript = load("res://src/devices/security_turret.gd") as GDScript
	var turret: Node3D = turret_scr.new() as Node3D
	root.add_child(turret)
	turret.call("configure", rec, defaults, 2)
	turret.global_position = Vector3.ZERO
	await process_frame

	var aim_point: Vector3 = Vector3(0.0, 0.0, 10.0)
	turret.call("_aim_at", aim_point)
	await process_frame

	# head visible MeshInstance3D basis rotates with aim
	var head: Node = turret.get("_head")
	var head_mi: MeshInstance3D = null
	if head is MeshInstance3D:
		head_mi = head as MeshInstance3D
	elif head != null:
		var found: Array[Node] = head.find_children("*", "MeshInstance3D", true, false)
		if not found.is_empty():
			head_mi = found[0] as MeshInstance3D
	var fwd: Vector3 = turret.call("forward_direction") as Vector3
	var head_ok: bool = head_mi != null
	if head_ok:
		var dotv: float = head_mi.global_transform.basis.x.dot(fwd)
		head_ok = dotv > 0.999
	_check(
		head_ok,
		(
			"visible head MeshInstance basis.x dot forward = %.6f (>0.999)"
			% (head_mi.global_transform.basis.x.dot(fwd) if head_mi != null else 0.0)
		)
	)

	# spot basis.z ≈ -forward
	var spot: SpotLight3D = turret.get_node_or_null("CameraViewLight") as SpotLight3D
	var spot_ok: bool = spot != null
	if spot_ok:
		var dotv: float = spot.global_transform.basis.z.dot(fwd)
		spot_ok = dotv < -0.999
	_check(
		spot_ok,
		(
			"spot basis.z dot forward = %.6f (< -0.999)"
			% (spot.global_transform.basis.z.dot(fwd) if spot != null else 0.0)
		)
	)

	# _fire recorded VFX request + spawned nodes
	turret.call("_fire")
	await process_frame
	var last_req: String = str(turret.get("last_vfx_request"))
	_check(last_req == "NS_SecurityTurret_Shooting", "turret last_vfx_request=%s" % last_req)

	var VfxManagerRef: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	var vfx_req_ok: bool = false
	var arr: Array = []
	if VfxManagerRef != null:
		arr = VfxManagerRef.get("vfx_requests") as Array
		vfx_req_ok = (arr != null and arr.has("NS_SecurityTurret_Shooting"))
	_check(
		vfx_req_ok,
		(
			"VfxManager recorded NS_SecurityTurret_Shooting (count=%d)"
			% (arr.size() if arr != null else 0)
		)
	)

	var muzzle_node: Node = turret.find_child("MuzzleFlash", true, false)
	_check(muzzle_node != null, "MuzzleFlash node spawned on _fire (%s)" % str(muzzle_node != null))

	# RangedAttack.deliver records a VFX request
	var RangedAttackRef: GDScript = load("res://src/ai/ranged_attack.gd") as GDScript
	var victim: Node = Node.new()
	root.add_child(victim)
	var res: Dictionary = RangedAttackRef.call("deliver", victim, 5.0) as Dictionary
	var ra_last: String = str(RangedAttackRef.get("last_vfx_request"))
	var ra_ok: bool = ra_last != "" and res.has("vfx_request")
	_check(ra_ok, "RangedAttack.deliver recorded vfx (last=%s)" % ra_last)

	# lightning beam node + material path
	var guard_scr: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var beam_node: Node = null
	if VfxManagerRef != null and VfxManagerRef.has_method("spawn_lightning_beam"):
		var b: Variant = VfxManagerRef.call(
			"spawn_lightning_beam", root, Vector3.ZERO, Vector3(5.0, 0.0, 0.0), 0.35
		)
		if b is Node:
			beam_node = b as Node
	_check(beam_node != null, "spawn_lightning_beam returned node (%s)" % str(beam_node != null))
	if beam_node != null:
		var mp: String = str(beam_node.get_meta("material_path", ""))
		_check(
			mp == "/Game/Art/Effects/TakeDown_Electricity/Materials/M_Lightning",
			"beam material_path=%s" % mp
		)

	# negative control: aim unchanged -> head basis does not change
	var basis_before: Basis = head_mi.global_transform.basis if head_mi != null else Basis.IDENTITY
	turret.call("_aim_at", aim_point)
	await process_frame
	var basis_after: Basis = head_mi.global_transform.basis if head_mi != null else Basis.IDENTITY
	var nc_ok: bool = true
	if head_mi != null:
		nc_ok = basis_before.x.dot(basis_after.x) > 0.999
	_check(nc_ok, "negative control head basis stable")

	victim.queue_free()
	if beam_node != null and is_instance_valid(beam_node):
		beam_node.queue_free()
	turret.queue_free()
	print("W1B_TURRET_TRACK_SUMMARY: fails=%d passed=%d" % [_fails, _checks - _fails])
	# Teardown drain: deferred frees + audio playbacks release async;
	# quitting after 1 frame leaked instances at exit under bundle load
	# (wave2 leak gate). Drain 30 frames like the clinic probe.
	for _i: int in range(30):
		await process_frame
	quit(0 if _fails == 0 else 1)
