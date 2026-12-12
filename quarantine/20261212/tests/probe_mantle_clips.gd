extends SceneTree
## Headless mantle-clip binding probe (issue #286).
##
## Performs a real auto-mantle and asserts:
##   - the resolved clip name is non-empty,
##   - the 1P AnimationPlayer is playing,
##   - _mantle_move_sec equals the playing clip's length.
## Also checks the 3.0-4.0 m band (bands stop at 300 cm) lands on mantle_300.
##
## Run:
##   flock /tmp/opencode/tat2-swarm-current/gpu.lock tools/godot --headless --path game --script res://tests/probe_mantle_clips.gd

const THIEF_SCRIPT := "res://src/player/thief_character.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)


func _add_floor(parent: Node) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(40.0, 1.0, 40.0)
	cs.shape = bx
	sb.add_child(cs)
	parent.add_child(sb)
	sb.position = Vector3(0.0, -0.5, 0.0)


func _add_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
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


func _run_one(
	player: CharacterBody3D,
	ledge_y_center: float,
	ledge_h_size: float,
	expected_role: String,
) -> void:
	# Reset. Crouch is caller-owned (the vault band mantles crouched).
	player.set("is_mantling", false)
	player.rotation_degrees = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	await process_frame
	await process_frame

	var arena: Node = player.get_parent()
	# remove old ledges
	for c in arena.get_children():
		if c is StaticBody3D and c != null and str(c.name).begins_with("Ledge"):
			c.queue_free()
	await process_frame

	var ledge: StaticBody3D = _add_box(
		arena,
		Vector3(0.0, ledge_y_center, -1.0),
		Vector3(4.0, ledge_h_size, 1.2),
	)
	ledge.name = "Ledge"
	await process_frame
	await process_frame

	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.rotation_degrees = Vector3.ZERO
	player.velocity = Vector3.ZERO
	await process_frame

	var mantled: bool = bool(player.call("try_auto_mantle"))
	_check(
		mantled,
		"mantle accepted for ledge center y=" + str(ledge_y_center) + " (mantled=" + str(mantled) + ")",
	)
	if not mantled:
		return
	var role: String = str(player.get("_mantle_clip_role"))
	_check(role == expected_role, "clip role == " + expected_role + " (got " + role + ")")

	# Diagnostics (issue #286).
	var real_arms: bool = bool(player.get("_fp_use_real_arms"))
	print("DIAG mantle ledge_y=", ledge_y_center, " real_arms=", real_arms, " role=", role)
	var lib: Variant = player.get("_fp_anim_lib")
	if lib != null:
		var has_role: bool = bool(lib.call("has_fp_role", role))
		print("DIAG has_fp_role(", role, ")=", has_role)
		var clip2: String = str(lib.call("ensure_fp_clip", player.get("fp_anim_player"), role))
		print("DIAG ensure_fp_clip(", role, ")=", clip2)

	var clip: String = str(player.get("_fp_current_clip"))
	_check(clip != "", "resolved clip name non-empty (got '" + clip + "')")

	var ap: AnimationPlayer = player.get("fp_anim_player") as AnimationPlayer
	_check(ap != null, "fp_anim_player exists")
	if ap == null:
		return
	_check(
		ap.is_playing(),
		"AnimationPlayer is playing (current=" + str(ap.current_animation) + ")",
	)

	# 3P path diagnostic.
	var mesh_root: Node = player.get("mesh_root")
	var tp_playing: bool = false
	if mesh_root != null:
		for ap3 in mesh_root.find_children("*", "AnimationPlayer", true, false):
			var p3 := ap3 as AnimationPlayer
			if p3 != null and p3.is_playing():
				tp_playing = true
	print("DIAG 3P any AnimationPlayer playing=", tp_playing)

	var move_sec: float = float(player.get("_mantle_move_sec"))
	var clip_len: float = 0.0
	if ap.has_animation(clip):
		clip_len = ap.get_animation(clip).length
	_check(clip_len > 0.0, "clip '" + clip + "' has positive length (" + str(clip_len) + ")")
	# Authored wall-time: clip length at the UE montage RateScale (only
	# mantle_300 deviates, 1.5 — AN_Mantle_300CM_Montage.json:535; see
	# FP_ROLE_RATES in animation_library.gd). Body finishes with the arms.
	var rate: float = 1.0
	var lib2: Variant = player.get("_fp_anim_lib")
	if lib2 != null and lib2.has_method("fp_role_rate"):
		rate = float(lib2.call("fp_role_rate", role))
	_check(
		absf(ap.speed_scale - rate) <= 0.002,
		"speed_scale (" + str(ap.speed_scale) + ") == authored rate " + str(rate),
	)
	_check(
		is_equal_approx(move_sec, clip_len / rate),
		"_mantle_move_sec (" + str(move_sec) + ") == clip length/rate (" + str(clip_len / rate) + ")",
	)


## Stale-clip binding check (#254 traversal remainder): _fp_play_action leaves
## _fp_current_clip untouched when a role fails to resolve, so the mantle must
## not inherit the previous action's clip length. With the 250 band's clip
## cached as current, the 050 band's duration must be the authored band length
## (0.75 s), never the stale clip's length.
func _check_stale_binding(player: CharacterBody3D) -> void:
	var cur: String = str(player.get("_fp_current_clip"))
	_check(cur != "", "stale setup: a resolved clip is cached (got '" + cur + "')")
	if cur == "":
		return
	var got: float = float(player.call("_mantle_move_duration", "mantle_050"))
	var want_msg: String = "_mantle_move_duration('mantle_050') stale==authored 0.75"
	_check(is_equal_approx(got, 0.75), want_msg + " (got " + str(got) + ")")


func _run() -> void:
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_script != null, "thief_character.gd loads")
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "MantleProbeArena"
	root.add_child(arena)
	_add_floor(arena)

	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	# Proven mantle setup (mirrors test_m2_player.gd): ~2.45 m ledge.
	await _run_one(player, 1.25, 2.5, "mantle_250")

	# Stale-clip binding must fall back to the authored band length.
	_check_stale_binding(player)

	# End-to-end band sweep: every authored height band resolves its own clip
	# and drives the move. Boxes span 0..top so all wall probes hit.
	await _run_one(player, 0.3, 0.6, "mantle_050")
	await _run_one(player, 0.5, 1.0, "mantle_100")
	await _run_one(player, 0.75, 1.5, "mantle_150")
	await _run_one(player, 1.0, 2.0, "mantle_200")
	# 3-4 m band reuses mantle_300 (PORT_DECISION recorded in #286).
	await _run_one(player, 1.75, 3.5, "mantle_300")

	# Crouch mantle selects the authored vault role.
	player.set("is_crouching", true)
	await _run_one(player, 0.5, 1.0, "vault")
	player.set("is_crouching", false)

	# Post-crest handoff selects climb_to_mantle.
	player.set("_climb_crest_grace", 0.1)
	await _run_one(player, 0.75, 1.5, "climb_to_mantle")

	arena.queue_free()
	await process_frame

	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
	for _a in range(8):
		await process_frame
	GuardAnimationLibrary.cleanup_static_caches()
	print("MANTLE_PROBE checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	call_deferred("_run")
