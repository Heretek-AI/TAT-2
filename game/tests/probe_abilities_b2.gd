extends SceneTree
## Probe: B2 authored stagger/combat abilities (issue #276) — body-check cause + staggered variants.
## Run: tools/godot --headless --path game --script res://tests/probe_abilities_b2.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [B2] ", msg)
	else:
		printerr("FAIL: [B2] ", msg)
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

	# GA_CauseStaggerFromBodyCheck.
	player.end_stagger()
	var ok_bc: bool = bool(player.call("cause_stagger_from_body_check", player))
	_check(ok_bc and bool(player.get("staggered")) == true, "body-check causes stagger")

	# GA_Staggered_Base.
	player.end_stagger()
	player.call("apply_stagger_base")
	_check(bool(player.get("staggered_base_active")) == true, "staggered base activates")

	# GA_Staggered_AOE.
	player.end_stagger()
	player.call("apply_stagger_aoe")
	_check(bool(player.get("staggered_aoe_active")) == true, "staggered AOE activates")

	# GA_Staggered_Default.
	player.end_stagger()
	player.call("apply_stagger_default")
	_check(bool(player.get("staggered_default_active")) == true, "staggered default activates")

	# GA_Staggered_FallDamage.
	player.end_stagger()
	player.call("apply_stagger_fall_damage")
	_check(
		bool(player.get("staggered_fall_damage_active")) == true, "staggered fall-damage activates"
	)

	# GA_Staggered_FromChain.
	player.end_stagger()
	player.call("apply_stagger_from_chain")
	_check(
		bool(player.get("staggered_from_chain_active")) == true, "staggered from-chain activates"
	)

	print("PROBE_ABILITIES_B2 checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
