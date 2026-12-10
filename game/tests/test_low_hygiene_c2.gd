extends SceneTree
## Targeted regression tests for Worker C2 low-hygiene fixes (H-L05, H-L07, ladder_truck.gd.uid).
## Run: tools/godot --headless --path game --script res://tests/test_low_hygiene_c2.gd

var _fails: int = 0
var _checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	_checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		_fails += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame

	var host := Node3D.new()
	host.name = "LowHygieneC2Host"
	root.add_child(host)

	# 1. H-L05: thief_character._enter_downed() resets stagger, hold clock, and astral_active.
	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	_check(ThiefScript != null, "thief_character.gd loaded", "failed to load thief_character.gd")
	if ThiefScript != null:
		var thief: CharacterBody3D = ThiefScript.new() as CharacterBody3D
		thief.name = "TestThief"
		host.add_child(thief)
		await process_frame
		thief.set_physics_process(false)

		thief.set("staggered", true)
		thief.set("stagger_active", true)
		thief.set("stagger_timer", 2.0)
		thief.set("_interact_hold_sec", 0.75)
		thief.set("astral_active", true)
		thief.set("astral_ttl", 3.0)

		thief.call("_enter_downed")

		var downed_ok: bool = bool(thief.get("is_downed")) \
			and not bool(thief.get("staggered")) \
			and not bool(thief.get("stagger_active")) \
			and is_zero_approx(float(thief.get("stagger_timer"))) \
			and is_equal_approx(float(thief.get("_interact_hold_sec")), -1.0) \
			and (thief.get("astral_active") == null or thief.get("astral_active") == false)
		_check(
			downed_ok,
			"H-L05: _enter_downed() resets staggered, stagger_active, stagger_timer, _interact_hold_sec, and astral_active",
			"H-L05: _enter_downed() left dirty state: is_downed=%s staggered=%s stagger_active=%s stagger_timer=%s _interact_hold_sec=%s astral_active=%s" % [
				str(thief.get("is_downed")),
				str(thief.get("staggered")),
				str(thief.get("stagger_active")),
				str(thief.get("stagger_timer")),
				str(thief.get("_interact_hold_sec")),
				str(thief.get("astral_active")),
			]
		)
		thief.queue_free()
		await process_frame

	# 2. H-L07: civilian_npc._on_noise_record suppresses noise when player has astral_active ==
	#    true.
	var CivScript: GDScript = load("res://src/ai/civilian_npc.gd") as GDScript
	var noise_bus: Node = root.get_node_or_null("/root/NoiseBus")
	var owns_noise_bus: bool = false
	if noise_bus == null:
		var NoiseBusScript: GDScript = load("res://src/stealth/noise_bus.gd") as GDScript
		if NoiseBusScript != null:
			noise_bus = NoiseBusScript.new() as Node
			owns_noise_bus = true
	_check(
		CivScript != null and noise_bus != null,
		"civilian_npc.gd and NoiseBus ready",
		"failed to load civilian_npc.gd or NoiseBus",
	)
	if CivScript != null and noise_bus != null:
		var civ: Node3D = CivScript.new() as Node3D
		civ.name = "TestCivilian"
		civ.call("setup", "", "", Vector3.ZERO)
		civ.position = Vector3.ZERO
		host.add_child(civ)
		await process_frame
		await physics_frame
		civ.set_physics_process(false)

		var source_script := GDScript.new()
		source_script.source_code = "extends Node3D\nvar astral_active: bool = true\n"
		source_script.reload()
		var player_stub := Node3D.new()
		player_stub.set_script(source_script)
		player_stub.add_to_group("player")
		host.add_child(player_stub)

		var astral_record: Dictionary = noise_bus.call(
			"build_record",
			Vector3(0.0, 0.0, 6.0),
			10.0,
			player_stub,
			"combat_hit",
			"",
		)
		civ.call("_on_noise_record", astral_record)
		_check(
			str(civ.call("state_name")) != "flee",
			"H-L07: civilian_npc._on_noise_record suppresses noise when player astral_active == true",
			"H-L07: civilian_npc fled despite player astral_active == true (state=%s)" % str(civ.call("state_name"))
		)

		player_stub.set("astral_active", false)
		var normal_record: Dictionary = noise_bus.call(
			"build_record",
			Vector3(0.0, 0.0, 6.0),
			10.0,
			player_stub,
			"combat_hit",
			"",
		)
		civ.call("_on_noise_record", normal_record)
		_check(
			str(civ.call("state_name")) == "flee",
			"H-L07: civilian_npc._on_noise_record hears heavy noise when player astral_active == false",
			"H-L07: civilian_npc did not flee on normal heavy noise (state=%s)" % str(civ.call("state_name"))
		)

	if owns_noise_bus and noise_bus != null:
		noise_bus.free()

	# 3. ladder_truck.gd loads cleanly and any generated .gd.uid sidecar has a valid uid:// header.
	var ladder_scr: GDScript = load("res://src/interact/ladder_truck.gd") as GDScript
	var uid_path: String = "res://src/interact/ladder_truck.gd.uid"
	var uid_exists: bool = FileAccess.file_exists(uid_path)
	var uid_text: String = FileAccess.get_file_as_string(uid_path).strip_edges() if uid_exists else ""
	var uid_ok: bool = (not uid_exists) or (uid_text.begins_with("uid://") and uid_text.length() > 6)
	_check(
		ladder_scr != null and uid_ok,
		"ladder_truck.gd loads cleanly and sidecar valid (uid_exists=%s text=%s)" % [
			str(uid_exists),
			uid_text,
		],
		"ladder_truck.gd or .uid invalid (loaded=%s exists=%s text=%s)" % [
			str(ladder_scr != null),
			str(uid_exists),
			uid_text,
		]
	)

	host.queue_free()
	await process_frame
	print("LOW_HYGIENE_C2_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)
