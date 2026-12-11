extends SceneTree
## Parkour animation-speed parity (B3-physics support lane).
##
## Authored playback rates come from the UE dump, never from tuning:
##   - extracted/json/Art/Animation/Base/Anim/Traversal/AN_Mantle_300CM_Montage.json:535
##     `"RateScale": 1.5` (segment AnimPlayRate 1.0 at :52) — the ONLY parkour
##     montage with a non-1.0 RateScale (full-tree scan: 2 non-1.0 RateScales
##     total, the other being a firecracker placeholder).
##   - Every other parkour montage (Mantle 050-250, CrouchMantle_100/vault,
##     Climb_WallToMantle_200CM/climb_wall, Climb_Ledge_ToMantle, Dash_F,
##     BlackJack dodge) has no RateScale property and segment AnimPlayRate 1.0,
##     so its authored rate is 1.0.
##   - ABP_Climb.json SequencePlayer nodes carry no PlayRate override
##     (PlayRateScaleBiasClampState {} — runtime state, not authored rate).
##
## UE wall-time for the 300 cm mantle is therefore 2.583333 / 1.5 = 1.722222 s,
## not the raw sequence length. This suite drives real auto-mantles and pins:
##   - mantle_300: fp_anim_player.speed_scale == 1.5 and
##     _mantle_move_sec == 2.583333 / 1.5 (FAIL on pre-fix HEAD: raw 1.0 / 2.583333)
##   - mantle_100 (control): speed_scale == 1.0 and _mantle_move_sec == 1.0
##   - vault + climb_to_mantle (controls): speed_scale == 1.0
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_parkour_anim_speed.gd

const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const EPS: float = 0.002

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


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
	expected_rate: float,
	expected_move_sec: float,
) -> void:
	player.set("is_mantling", false)
	player.rotation_degrees = Vector3.ZERO
	player.global_position = Vector3(0.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	await process_frame
	await process_frame

	var arena: Node = player.get_parent()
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
		"parkour-speed " + expected_role + ": mantle accepted (band y=" + str(ledge_y_center) + ")",
	)
	if not mantled:
		return
	var role: String = str(player.get("_mantle_clip_role"))
	_check(
		role == expected_role,
		"parkour-speed clip role == " + expected_role + " (got " + role + ")",
	)

	var ap: AnimationPlayer = player.get("fp_anim_player") as AnimationPlayer
	_check(ap != null, "parkour-speed " + expected_role + ": fp_anim_player exists")
	if ap == null:
		return
	var clip: String = str(player.get("_fp_current_clip"))
	var clip_len: float = ap.get_animation(clip).length if ap.has_animation(clip) else 0.0
	var rate: float = ap.speed_scale
	_check(
		ap.is_playing(),
		"parkour-speed " + expected_role + ": clip playing (current=" + str(ap.current_animation) + ")",
	)
	_check(
		absf(rate - expected_rate) <= EPS,
		"parkour-speed " + expected_role
			+ ": speed_scale == authored "
			+ str(expected_rate)
			+ " (got "
			+ str(rate)
			+ ", clip_len="
			+ str(clip_len)
			+ ")",
	)
	var move_sec: float = float(player.get("_mantle_move_sec"))
	_check(
		absf(move_sec - expected_move_sec) <= EPS,
		"parkour-speed " + expected_role
			+ ": _mantle_move_sec == authored wall-time "
			+ str(expected_move_sec)
			+ " (got "
			+ str(move_sec)
			+ ")",
	)
	# The body must finish with the arms: effective clip wall-time at the
	# applied rate must equal the movement duration.
	if clip_len > 0.0 and rate > 0.0:
		_check(
			absf(clip_len / rate - move_sec) <= EPS,
			"parkour-speed " + expected_role
				+ ": clip_len/rate == _mantle_move_sec ("
				+ str(clip_len / rate)
				+ " vs "
				+ str(move_sec)
				+ ")",
		)


func _run() -> void:
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_script != null, "parkour-speed: thief_character.gd loads")
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "ParkourAnimSpeedArena"
	root.add_child(arena)
	_add_floor(arena)

	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	# Discriminating case: 3.5 m ledge selects mantle_300 (authored RateScale 1.5).
	await _run_one(player, 1.75, 3.5, "mantle_300", 1.5, 2.583333 / 1.5)
	# Control: 1.0 m band, authored rate 1.0 — passes pre- and post-fix.
	await _run_one(player, 0.5, 1.0, "mantle_100", 1.0, 1.0)
	# Controls: vault (AN_CrouchMantle_100) and climb_to_mantle authored 1.0.
	player.set("is_crouching", true)
	await _run_one(player, 0.5, 1.0, "vault", 1.0, 0.9)
	player.set("is_crouching", false)
	player.set("_climb_crest_grace", 0.1)
	await _run_one(player, 0.75, 1.5, "climb_to_mantle", 1.0, 2.066667)
	player.set("_climb_crest_grace", 0.0)

	arena.queue_free()
	await process_frame

	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
	for _a in range(8):
		await process_frame
	GuardAnimationLibrary.cleanup_static_caches()
	print("PARKOUR_ANIM_SPEED checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	call_deferred("_run")
