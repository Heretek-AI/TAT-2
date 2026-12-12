extends SceneTree
## Wave 2 Lane A regressions: D1 revive 0.3xMax, D6 climb stamina 0 burn.
##
## D1 authored truth: GE_SetPlayerAttributesAfterRecoverFromDowned overrides
## Health to 0.3 x HealthMax and Stamina to 0.3 x StaminaMax. The only player
## revive() caller in shipped code is mission_controller.try_respawn()
## (safe-room respawn); the guard ally wake-up in guard_ai.gd revives KO'd
## guards via wake_up_from_ko() and never calls player revive(), so there is
## no ally-vs-respawn distinction to preserve on the player path.
##
## D6 authored truth: CT_StaminaSystem StaminaPerSecond.Climb.Base stores 0.0,
## so wall-climb must not drain stamina via an invented 5.0/s fallback.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_wave2_lane_a.gd

const THIEF_SCRIPT := "res://src/player/thief_character.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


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


func _run() -> void:
	await process_frame
	var root: Window = get_root()
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		_check(false, "GameState autoload present", "GameState autoload missing")
		_finish()
		return
	var sv_state: String = str(gs.get("state"))
	gs.set("state", "playing")

	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_script != null, "thief_character.gd loads", "thief_character.gd failed to load")
	if thief_script == null:
		_finish()
		return

	var arena := Node3D.new()
	arena.name = "Wave2LaneAArena"
	root.add_child(arena)
	_add_static_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	var lattice_wall: StaticBody3D = _add_static_box(
		arena,
		Vector3(0.0, 1.5, -1.0),
		Vector3(4.0, 3.0, 1.0),
	)
	lattice_wall.set_meta("surface_type", "Lattice")

	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.5, 0.0)
	await physics_frame
	await physics_frame

	# --- D1: revive() restores authored 0.3 x Max (health AND stamina) -------
	var max_hp: float = float(player.get("max_health"))
	var max_stam: float = float(player.get("max_stamina"))
	_check(max_hp > 0.0 and max_stam > 0.0,
		"D1 max_health/max_stamina positive (hp=%.1f stam=%.1f)" % [max_hp, max_stam],
		"D1 max values invalid: hp=%s stam=%s" % [
			str(player.get("max_health")),
			str(player.get("max_stamina")),
		])
	player.set("is_downed", true)
	player.set("health", 1.0)
	player.set("stamina", max_stam)
	player.call("revive")
	_check(bool(player.get("is_downed")) == false,
		"D1 revive clears downed",
		"D1 is_downed still true after revive")
	_check(is_equal_approx(float(player.get("health")), 0.3 * max_hp),
		"D1 revive health = 0.3 x Max (health=%.4f want=%.4f max=%.1f)" % [
			float(player.get("health")),
			0.3 * max_hp,
			max_hp,
		],
		"D1 revive health=%s want 0.3*max=%s (max=%s)" % [
			str(player.get("health")),
			str(0.3 * max_hp),
			str(max_hp),
		])
	_check(is_equal_approx(float(player.get("stamina")), 0.3 * max_stam),
		"D1 revive stamina = 0.3 x Max (stamina=%.4f want=%.4f max=%.1f)" % [
			float(player.get("stamina")),
			0.3 * max_stam,
			max_stam,
		],
		"D1 revive stamina=%s want 0.3*max=%s (max=%s)" % [
			str(player.get("stamina")),
			str(0.3 * max_stam),
			str(max_stam),
		])
	_check(float(player.get("post_revive_ttl")) > 0.0,
		"D1 revive starts post-revive cooldown (ttl=%.3f)" % float(player.get("post_revive_ttl")),
		"D1 post_revive_ttl=%s want >0" % str(player.get("post_revive_ttl")))
	_check(bool(player.call("can_act")) == true,
		"D1 revived thief can act",
		"D1 can_act() false after revive")

	# --- D6: authored climb curve (=0) must not drain stamina ----------------
	# Precondition pin: the generated authored climb burn really is 0.0 here.
	var game_data: Node = root.get_node_or_null("GameData")
	var climb_curve: float = absf(float(game_data.call("eval_curve", "CT_StaminaSystem", "StaminaPerSecond.Climb.Base", 1.0, 0.0))) if game_data != null else 999.0
	_check(is_equal_approx(climb_curve, 0.0),
		"D6 authored StaminaPerSecond.Climb.Base is 0.0 (curve=%.4f)" % climb_curve,
		"D6 authored climb curve=%s want 0.0" % str(climb_curve))
	player.global_position = Vector3(0.0, 0.5, 0.0)
	player.velocity = Vector3(0.0, 1.0, 0.0)
	player.move_and_slide()
	player.set("stamina", 260.0)
	player.set("is_wall_climbing", false)
	var stam_before: float = float(player.get("stamina"))
	var into_wall: Vector3 = Vector3(0.0, 0.0, -1.0)
	var climbed: bool = bool(player.call("test_tick_wall_climb", 0.05, into_wall))
	var stam_mid: float = float(player.get("stamina"))
	_check(climbed and bool(player.get("is_wall_climbing")) == true,
		"D6 lattice wall-climb engages (climbed=%s)" % str(climbed),
		"D6 lattice climb did not engage: climbed=%s is_wall_climbing=%s" % [
			str(climbed),
			str(player.get("is_wall_climbing")),
		])
	_check(is_equal_approx(stam_mid, stam_before),
		"D6 climb tick drains no stamina when authored curve=0 (before=%.4f after=%.4f)" % [
			stam_before,
			stam_mid,
		],
		"D6 climb drained stamina: before=%s after=%s (authored curve=0)" % [
			str(stam_before),
			str(stam_mid),
		])
	# Second tick inside the authored dash window: still no drain, still attached.
	var climbed2: bool = bool(player.call("test_tick_wall_climb", 0.05, into_wall))
	var stam_after: float = float(player.get("stamina"))
	_check(climbed2 and is_equal_approx(stam_after, stam_before),
		"D6 second climb tick still drains no stamina and stays attached (after=%.4f)" % stam_after,
		"D6 second tick: climbed=%s stamina before=%s after=%s" % [
			str(climbed2),
			str(stam_before),
			str(stam_after),
		])
	# Detach-at-0 behaviour stays sane: with (authored 0) burn a thief at the
	# >2.0 gate floor must not be detached by drain alone within the dash
	# window — stamina is untouched, so she stays attached. Detach still
	# happens via the authored dash-window expiry path (third tick).
	player.set("stamina", 3.0)
	player.set("is_wall_climbing", false)
	player.global_position = Vector3(0.0, 0.5, 0.0)
	var low_climbed: bool = bool(player.call("test_tick_wall_climb", 0.05, into_wall))
	_check(low_climbed and is_equal_approx(float(player.get("stamina")), 3.0),
		"D6 low-stamina (3.0) climb engages intact, no drain-to-detach (stam=%s)" % str(player.get("stamina")),
		"D6 low-stamina climb: climbed=%s stamina=%s want 3.0" % [
			str(low_climbed),
			str(player.get("stamina")),
		])

	lattice_wall.queue_free()
	arena.queue_free()
	gs.set("state", sv_state)
	_finish()


func _finish() -> void:
	print("WAVE2_LANE_A_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)
