extends SceneTree
## Bug-hunt M06 verification suite (#368, #369, #370, #371, #372).
##
## Covers:
##   1. #368: VaultDoor returns "" prompt and ignores interact while the
##      opening sequence runs; authored vault open/close SFX events fire
##      (open at unlock begin, close when the leaf seats fully open).
##   2. #369: GooPipe erupts its first burst immediately on valve turn,
##      aims blobs along the authored nozzle axis/offset (local +Z at
##      (0, 0.53, 0.60) m; KF110), and rotates the valve crank while active.
##   3. #370: SecurityTurret._aim_at preserves vertical pitch so elevated
##      targets are aimed at in 3D, not flattened to the horizontal plane.
##   4. #371: DisplayCase [HOLD] LOCK clears stale lockpick_progress, emits
##      the "lock" noise (which AudioManager mirrors to SFX), and stays
##      available when a broken overlay is bound.
##   5. #372: hold-take loot prompt routes through InputGlyphs.prompt so
##      the [F]/[X] keycap prefix appears.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_bughunt_m06_devices_interact.gd

const VAULT_SCRIPT := "res://src/devices/vault_door.gd"
const GOO_SCRIPT := "res://src/devices/goo_pipe.gd"
const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const LOOT_SCRIPT := "res://src/interact/loot_item.gd"
const NOZZLE_OFFSET := Vector3(0.0, 0.53, 0.60)

var fails: int = 0
var checks: int = 0
var _root: Window = null
var _gs: Node = null
var _holder: Node3D = null
var _noise_tags: Array = []


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _on_noise_emitted(_origin: Vector3, _loudness: float, _source: Node, tag: String) -> void:
	_noise_tags.append(tag)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_root = root
	_gs = _root.get_node_or_null("GameState")
	_holder = Node3D.new()
	_holder.name = "M06Holder"
	_holder.position = Vector3(100.0, 0.0, 100.0)
	_root.add_child(_holder)
	await process_frame

	var nb: Node = _root.get_node_or_null("NoiseBus")
	if nb != null and nb.has_signal("noise_emitted"):
		nb.connect("noise_emitted", _on_noise_emitted)

	await _test_368_vault_lockout(holder_pos(Vector3(0.0, 0.0, 0.0)))
	await _test_369_goo_pipe(holder_pos(Vector3(0.0, 3.0, 0.0)))
	await _test_370_turret_pitch(holder_pos(Vector3(0.0, 1.0, 0.0)))
	await _test_371_display_case_lock(holder_pos(Vector3(0.0, 0.0, 3.0)))
	await _test_372_loot_hold_prompt(holder_pos(Vector3(3.0, 0.0, 3.0)))

	print("M06_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func holder_pos(local: Vector3) -> Vector3:
	return _holder.position + local


func _test_368_vault_lockout(base: Vector3) -> void:
	var saved_keys: Array[String] = []
	saved_keys.assign(_gs.get("stolen_keys"))
	var held: Array[String] = ["Item.Key.Vault.M06"]
	_gs.set("stolen_keys", held)
	var vault: Node3D = (load(VAULT_SCRIPT) as GDScript).new() as Node3D
	vault.call(
		"configure",
		{
			"id": "m06/vault",
			"family": "vault_door",
			"params":
			{
				"variant": "single",
				"_lockConfig": { "KeyTag": { "TagName": "Item.Key.Vault.M06" } },
			},
		},
		{},
		-1
	)
	_holder.add_child(vault)
	vault.global_position = base
	await process_frame

	var pre_prompt: String = str(vault.call("get_interact_prompt"))
	_check(
		pre_prompt != "",
		"#368 vault prompt offered before unlock begins",
		"#368 vault prompt empty before unlock (got '%s')" % pre_prompt,
	)

	vault.call("interact", null)
	var opening: bool = bool(vault.call("is_opening"))
	_check(
		opening,
		"#368 vault opening sequence started on interact",
		"#368 vault did not start opening on interact",
	)
	var mid_prompt: String = str(vault.call("get_interact_prompt"))
	_check(
		mid_prompt == "",
		"#368 vault prompt is \"\" while opening runs",
		"#368 vault prompt offered while opening ('%s')" % mid_prompt,
	)
	_check(
		not bool(vault.call("can_interact")),
		"#368 vault can_interact false while opening",
		"#368 vault can_interact true while opening",
	)

	var cues_v: Variant = vault.get("vault_cues")
	var cues: Array = cues_v as Array if cues_v is Array else []
	_check(
		cues.has("Play_Prop_Int_Door_Vault_Open"),
		"#368 authored vault Open SFX fires at unlock begin %s" % str(cues),
		"#368 vault Open SFX not fired at unlock begin (cues=%s)" % str(cues)
	)

	# A second interact mid-sequence must not restart the timeline.
	vault.call("tick", 0.5)
	vault.call("interact", null)
	vault.call("tick", 0.5)
	var spin_t: float = float(vault.get("_spin_t"))
	_check(
		spin_t >= 0.99 and spin_t <= 1.21,
		"#368 second interact does not restart vault timeline (spin_t=%.2f)" % spin_t,
		"#368 vault timeline restarted by second interact (spin_t=%.2f)" % spin_t,
	)

	for i: int in range(120):
		vault.call("tick", 0.1)
	_check(
		bool(vault.get("is_open")),
		"#368 vault fully open after sequence",
		"#368 vault never finished opening",
	)
	cues_v = vault.get("vault_cues")
	cues = cues_v as Array if cues_v is Array else []
	_check(
		cues.has("Play_Prop_Int_Door_Vault_Close"),
		"#368 authored vault Close SFX fires on completion %s" % str(cues),
		"#368 vault Close SFX not fired on completion (cues=%s)" % str(cues)
	)
	# W-2 RELABEL: TatDump BP_VaultDoor_Sliding was EXECUTED -- TimelineLength
	# 8.0 is authored and already bound (get_timelines); the Close-fire site
	# (seat-open reuse) and the leaves-only frame policy stay
	# STILL_UNVERIFIED with named closers. No PORT_DECISION may remain.
	var vault_src: String = FileAccess.get_file_as_string(VAULT_SCRIPT)
	_check(
		vault_src.find("STILL_UNVERIFIED") >= 0 and vault_src.find("PORT_DECISION") < 0,
		"#368 vault_door.gd labelled STILL_UNVERIFIED (no PORT_DECISION)",
		"vault_door STILL_UNVERIFIED label missing / PORT_DECISION present"
	)
	_gs.set("stolen_keys", saved_keys)
	vault.free()


func _test_369_goo_pipe(base: Vector3) -> void:
	var pipe: Node3D = (load(GOO_SCRIPT) as GDScript).new() as Node3D
	pipe.call("configure", { "id": "m06/goo", "family": "goo_pipe", "params": {} }, {})
	_holder.add_child(pipe)
	pipe.global_position = base
	pipe.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	await process_frame

	var valve: Node3D = pipe.get("_valve") as Node3D
	var crank_rot0: float = valve.rotation.x if valve != null else 0.0

	pipe.call("interact", null)
	var bursts_now: int = int(pipe.get("bursts_fired"))
	_check(
		bursts_now == 1,
		"#369 first goo burst fires immediately on valve turn (bursts=%d)" % bursts_now,
		"#369 no immediate burst on valve turn (bursts=%d)" % bursts_now,
	)

	# Nozzle axis/offset: every live blob velocity must cone around the
	# node's authored local +Z (basis.z), and the first blob must sit at
	# the authored emitter offset, not the pipe origin / world up.
	var nozzle_dir: Vector3 = pipe.global_transform.basis.z.normalized()
	var expected_origin: Vector3 = pipe.to_global(NOZZLE_OFFSET)
	var blobs_v: Variant = pipe.get("_blobs")
	var blobs: Array = blobs_v as Array if blobs_v is Array else []
	_check(
		not blobs.is_empty(),
		"#369 immediate burst spawned blobs",
		"#369 immediate burst spawned no blobs",
	)
	var axis_ok: bool = not blobs.is_empty()
	var origin_ok: bool = not blobs.is_empty()
	for b_v: Variant in blobs:
		if not (b_v is Dictionary):
			continue
		var b: Dictionary = b_v as Dictionary
		var vel: Vector3 = b.get("vel", Vector3.ZERO) as Vector3
		if vel.length() < 0.01 or vel.normalized().dot(nozzle_dir) < 0.65:
			axis_ok = false
		var node: Node3D = b.get("node") as Node3D
		if node == null or node.global_position.distance_to(expected_origin) > 0.02:
			origin_ok = false
	_check(
		axis_ok,
		"#369 blob velocities cone around authored nozzle axis (basis.z)",
		"#369 blob velocities ignore nozzle axis (vel vs basis.z=%s)" % str(nozzle_dir),
	)
	_check(
		origin_ok,
		"#369 blobs spawn at authored nozzle offset (0, 0.53, 0.60)",
		"#369 blobs do not spawn at authored nozzle offset",
	)

	# Crank mesh rotates while active.
	pipe.call("tick", 0.3)
	var crank_rot1: float = valve.rotation.x if valve != null and is_instance_valid(valve) else crank_rot0
	_check(
		valve != null and absf(wrapf(crank_rot1 - crank_rot0, -PI, PI)) > 0.2,
		"#369 goo valve crank rotates while active (dx=%.2f)" % (crank_rot1 - crank_rot0),
		"#369 goo valve crank never rotates while active",
	)

	# Cadence after the immediate burst: next burst one interval later.
	pipe.call("tick", 2.2)
	var bursts2: int = int(pipe.get("bursts_fired"))
	_check(
		bursts2 == 2,
		"#369 second burst one spawn interval after the first (bursts=%d)" % bursts2,
		"#369 cadence broken after immediate burst (bursts=%d)" % bursts2,
	)
	pipe.free()


func _test_370_turret_pitch(base: Vector3) -> void:
	var turret: Node3D = (load(TURRET_SCRIPT) as GDScript).new() as Node3D
	_holder.add_child(turret)
	turret.call(
		"configure",
		{ "id": "m06/turret", "family": "turret", "class": "", "params": {} },
		{},
	)
	turret.global_position = base
	turret.set("swivel_type", "ThreeSixty")
	await process_frame

	# Elevated target ahead-right: yaw -45 deg, pitch +~19.5 deg.
	var up_target: Vector3 = base + Vector3(4.0, 2.0, 4.0)
	turret.call("_aim_at", up_target)
	await process_frame
	var fwd: Vector3 = turret.call("forward_direction") as Vector3
	var want_dir: Vector3 = (up_target - base).normalized()
	_check(
		fwd.y > 0.25,
		"#370 turret pitches up at elevated target (fwd.y=%.3f)" % fwd.y,
		"#370 turret aim flattened to horizontal (fwd=%s)" % str(fwd),
	)
	_check(
		fwd.dot(want_dir) > 0.95,
		"#370 turret forward tracks elevated target (dot=%.3f)" % fwd.dot(want_dir),
		"#370 turret forward off elevated target (dot=%.3f)" % fwd.dot(want_dir),
	)
	var spot: SpotLight3D = turret.get_node_or_null("CameraViewLight") as SpotLight3D
	var spot_fwd: Vector3 = -spot.global_transform.basis.z if spot != null else Vector3.ZERO
	_check(
		spot != null and spot_fwd.dot(want_dir) > 0.95,
		"#370 turret spotlight pitches with gun (dot=%.3f)" % spot_fwd.dot(want_dir),
		"#370 spotlight does not follow pitched aim",
	)

	# Depressed target: pitch must go negative, not clamp at horizontal.
	var down_target: Vector3 = base + Vector3(4.0, -2.0, 0.0)
	turret.call("_aim_at", down_target)
	await process_frame
	var fwd2: Vector3 = turret.call("forward_direction") as Vector3
	_check(
		fwd2.y < -0.25,
		"#370 turret pitches down at depressed target (fwd.y=%.3f)" % fwd2.y,
		"#370 turret aim does not pitch down (fwd=%s)" % str(fwd2),
	)
	turret.free()


func _test_371_display_case_lock(base: Vector3) -> void:
	var stub := Node3D.new()
	stub.name = "M06Stub"
	_holder.add_child(stub)
	stub.global_position = base + Vector3(0.0, 0.0, 1.0)

	var case_box: Area3D = (load(CONTAINER_SCRIPT) as GDScript).new() as Area3D
	case_box.name = "M06DisplayCase"
	case_box.set("container_class", "BP_DisplayCase_MinorLoot_C")
	_holder.add_child(case_box)
	case_box.global_position = base
	var leaf := Node3D.new()
	var broken_layer := Node3D.new()
	_holder.add_child(leaf)
	_holder.add_child(broken_layer)
	case_box.call("bind_gc_visuals", [leaf] as Array, [broken_layer] as Array)
	await process_frame

	# Stale lockpick session state that the lock must clear.
	case_box.set("lockpick_progress", 0.7)
	case_box.set("is_lockpicking", true)
	var hint: String = str(case_box.call("get_interact_secondary_prompt"))
	_check(
		hint.contains("HOLD") and hint.contains("LOCK") and not hint.contains("DESTROY"),
		"#371 DisplayCase offers [HOLD] LOCK with broken overlay bound (got '%s')" % hint,
		"#371 DisplayCase [HOLD] LOCK unavailable with broken overlay bound (got '%s')" % hint
	)

	_noise_tags.clear()
	case_box.call("interact_hold", stub)
	_check(
		bool(case_box.get("locked")) and int(case_box.get("lock_level")) >= 1,
		"#371 DisplayCase [HOLD] LOCK locks the case",
		"#371 DisplayCase [HOLD] LOCK did not lock (locked=%s level=%s)" % [
			str(case_box.get("locked")),
			str(case_box.get("lock_level")),
		],
	)
	_check(
		float(case_box.get("lockpick_progress")) == 0.0,
		"#371 lock clears stale lockpick_progress",
		"#371 stale lockpick_progress survived lock (%.2f)" % float(case_box.get("lockpick_progress")),
	)
	_check(
		not bool(case_box.get("is_lockpicking")),
		"#371 lock clears stale is_lockpicking",
		"#371 is_lockpicking survived lock",
	)
	_check(
		_noise_tags.has("lock"),
		"#371 lock emits \"lock\" noise (AudioManager mirrors to SFX) %s" % str(_noise_tags),
		"#371 lock emitted no \"lock\" noise %s" % str(_noise_tags),
	)

	case_box.free()
	leaf.free()
	broken_layer.free()
	stub.free()


func _test_372_loot_hold_prompt(base: Vector3) -> void:
	var cased: Area3D = (load(LOOT_SCRIPT) as GDScript).new() as Area3D
	cased.name = "M06CasedLoot"
	cased.set("requires_hold_take", true)
	_holder.add_child(cased)
	cased.global_position = base
	await process_frame

	var prompt_text: String = str(cased.call("get_interact_prompt"))
	var keycap: String = InputGlyphs.bracket("interact")
	_check(
		keycap != "" and prompt_text.begins_with(keycap + " "),
		"#372 hold-take prompt carries InputGlyphs keycap '%s' (got '%s')" % [keycap, prompt_text],
		"#372 hold-take prompt missing keycap prefix (got '%s')" % prompt_text
	)
	_check(
		prompt_text.contains("HOLD") and prompt_text.contains("TAKE SILVER"),
		"#372 hold-take prompt keeps HOLD TAKE SILVER wording (got '%s')" % prompt_text,
		"#372 hold-take prompt wording changed (got '%s')" % prompt_text
	)
	cased.free()
