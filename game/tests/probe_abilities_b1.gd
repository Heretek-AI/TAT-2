extends SceneTree
## Probe: B1 authored abilities (issue #276) — dash/dodge/jump-dodge/climb-down/senses.
## Run: tools/godot --headless --path game --script res://tests/probe_abilities_b1.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [B1] ", msg)
	else:
		printerr("FAIL: [B1] ", msg)
		fails += 1


func _add_static_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		gs = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	root.add_child(arena)
	_add_static_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))

	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	# Dash: cooldown gate, active flag, blocked while carrying.
	# 05-44 (7577a557): fixture defaults seat A=smoke_bomb B=slithersap (both
	# occupied) so dash is refused; clear B to the authored-empty seat first.
	player.set("_loadout_secondary_b", "")
	player.call("equip_tool", "dash")
	await process_frame
	_check(player.get("equipped_tool") == "dash", "dash tool equips")
	# Sprint Wave-3 W2 (audit 05): GA_Dash ActivationRequiresMoveInput --
	# an idle dash refuses. Give the fixture planar velocity (moving dash).
	player.set("velocity", Vector3(0.0, 0.0, -3.0))
	player.call("_use_dash")
	_check(bool(player.get("dash_active")) == true, "dash activates")
	_check(float(player.get("dash_cooldown")) > 0.0, "dash sets cooldown")
	# second dash blocked by cooldown
	var cd_before: float = float(player.get("dash_cooldown"))
	player.call("_use_dash")
	_check(float(player.get("dash_cooldown")) == cd_before, "dash cooldown blocks re-cast")
	# H1-1: loot-bag inventory does NOT block (authored large-carry is
	# slow-not-blocked 0.6/0.3); only a physically carried prop blocks.
	var gs2: Node = root.get_node_or_null("GameState")
	if gs2 == null:
		gs2 = root.get_node_or_null("/root/GameState")
	var prev_carried: Variant = gs2.get("carried_loot") if gs2 != null else []
	if gs2 != null:
		gs2.carried_loot.clear()
		gs2.carried_loot.append({ "id": "dummy" })
	player.set("dash_cooldown", 0.0)
	player.set("dash_active", false)
	player.set("velocity", Vector3(0.0, 0.0, -3.0))
	player.call("_use_dash")
	_check(bool(player.get("dash_active")) == true, "dash fires with loot in bag (H1-1)")
	var b1_prop := Node3D.new()
	arena.add_child(b1_prop)
	player.set("carried_prop", b1_prop)
	player.set("dash_cooldown", 0.0)
	player.set("dash_active", false)
	player.set("velocity", Vector3(0.0, 0.0, -3.0))
	player.call("_use_dash")
	_check(bool(player.get("dash_active")) == false, "dash blocked while carrying prop")
	player.set("carried_prop", null)
	b1_prop.queue_free()
	if gs2 != null:
		gs2.carried_loot.clear()
		if prev_carried is Array:
			for e in prev_carried as Array:
				gs2.carried_loot.append(e)

	# Dodge: active flag + cooldown; bag does not block, prop does (H1-1).
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	var gs3: Node = root.get_node_or_null("GameState")
	if gs3 == null:
		gs3 = root.get_node_or_null("/root/GameState")
	var prev_carried2: Variant = gs3.get("carried_loot") if gs3 != null else []
	if gs3 != null:
		gs3.set("carried_loot", [])
	player.call("_do_dodge")
	_check(bool(player.get("dodge_active")) == true, "dodge activates")
	_check(float(player.get("dodge_cooldown")) > 0.0, "dodge sets cooldown")
	# H1-1: bag does not block; prop does.
	if gs3 != null:
		gs3.carried_loot.clear()
		gs3.carried_loot.append({ "id": "dummy" })
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.call("_do_dodge")
	_check(bool(player.get("dodge_active")) == true, "dodge fires with loot in bag (H1-1)")
	var b1_prop2 := Node3D.new()
	arena.add_child(b1_prop2)
	player.set("carried_prop", b1_prop2)
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.call("_do_dodge")
	_check(bool(player.get("dodge_active")) == false, "dodge blocked while carrying prop")
	player.set("carried_prop", null)
	b1_prop2.queue_free()
	if gs3 != null:
		gs3.carried_loot.clear()
		if prev_carried2 is Array:
			for e in prev_carried2 as Array:
				gs3.carried_loot.append(e)

	# Jump-dodge variant (airborne).
	player.global_position = Vector3(0.0, 5.0, 0.0)
	player.set("dodge_cooldown", 0.0)
	player.set("dodge_active", false)
	player.call("_do_jump_dodge", Vector3.FORWARD)
	_check(bool(player.get("dodge_active")) == true, "jump-dodge activates")

	# Climb-down.
	player.set("climb_down_active", false)
	var ok: bool = bool(player.call("_try_climb_down"))
	_check(ok and bool(player.get("climb_down_active")), "climb-down activates")
	player.call("_end_climb_down")
	_check(not bool(player.get("climb_down_active")), "climb-down ends")

	# Heightened senses toggle.
	player.set("heightened_senses_active", false)
	player.call("_toggle_heightened_senses")
	_check(bool(player.get("heightened_senses_active")) == true, "heightened senses toggles on")
	player.call("_toggle_heightened_senses")
	_check(bool(player.get("heightened_senses_active")) == false, "heightened senses toggles off")

	print("PROBE_ABILITIES_B1 checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
