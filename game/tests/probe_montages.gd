extends SceneTree
## Probe: montages first increment (#277) — one combat montage wired end-to-end.
## Run: tools/godot --headless --path game --script res://tests/probe_montages.gd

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


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	arena.name = "MontageProbeArena"
	root.add_child(arena)
	_add_floor(arena)

	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_script != null, "thief_character.gd loads")
	if thief_script == null:
		print("PROBE_MONTAGES checks=", checks, " fails=", fails)
		quit(0 if fails == 0 else 1)
		return

	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	var mesh_root: Node3D = player.get("mesh_root") as Node3D
	var skel: Skeleton3D = null
	if mesh_root != null:
		for n in mesh_root.find_children("*", "Skeleton3D", true, false):
			var sk := n as Skeleton3D
			if sk != null and sk.get_bone_count() > 0:
				skel = sk
				break
	_check(skel != null, "3P body skeleton present")

	var thief_anim_lib: GDScript = load("res://src/core/animation_library.gd") as GDScript
	_check(thief_anim_lib != null, "animation_library.gd loads")
	if skel == null or thief_anim_lib == null:
		print("PROBE_MONTAGES checks=", checks, " fails=", fails)
		quit(0 if fails == 0 else 1)
		return

	var lib: RefCounted = thief_anim_lib.new()
	var setup_ok: bool = bool(lib.call("setup", "club", skel))
	_check(setup_ok, "animation library setup on 3P skeleton")

	var host: Node = skel.get_parent()
	_check(host != null, "skeleton host present")
	if host == null:
		print("PROBE_MONTAGES checks=", checks, " fails=", fails)
		quit(0 if fails == 0 else 1)
		return

	var ap: AnimationPlayer = host.get_node_or_null("TPCombatPlayer") as AnimationPlayer
	if ap == null:
		ap = AnimationPlayer.new()
		ap.name = "TPCombatPlayer"
		host.add_child(ap)
		ap.root_node = ap.get_path_to(host)

	var clip_name: String = str(lib.call("ensure_tp_combat_clip", ap, "blackjack_light_r01_3p"))
	_check(clip_name != "", "wired combat montage clip non-empty (got '" + clip_name + "')")
	if clip_name == "":
		print("PROBE_MONTAGES checks=", checks, " fails=", fails)
		quit(0 if fails == 0 else 1)
		return

	_check(ap.has_animation(clip_name), "AnimationPlayer has wired clip")
	if ap.has_animation(clip_name):
		ap.play(clip_name)
		await process_frame
		_check(
			ap.is_playing(),
			"AnimationPlayer is playing (current=" + str(ap.current_animation) + ")"
		)
		var clip_len: float = ap.get_animation(clip_name).length
		_check(clip_len > 0.0, "wired montage length > 0 (" + str(clip_len) + ")")

	var clip_l01: String = str(lib.call("ensure_tp_combat_clip", ap, "blackjack_light_l01_3p"))
	_check(clip_l01 != "", "L01 combat montage clip non-empty (got '" + clip_l01 + "')")
	if clip_l01 != "" and clip_l01 != clip_name:
		_check(ap.has_animation(clip_l01), "AnimationPlayer has L01 wired clip")
		var l01_len: float = ap.get_animation(clip_l01).length if ap.has_animation(clip_l01) else 0.0
		_check(l01_len > 0.0, "L01 wired montage length > 0 (" + str(l01_len) + ")")
	else:
		_check(false, "AnimationPlayer has L01 wired clip")
		_check(false, "L01 wired montage length > 0 (missing)")

	# #277 census extension: takedown R01 wiring + crank wiring + played
	# census. Takedown/clank/crank asserts run through the same ensure_*
	# entry points as R01/L01 above; census entries assert on static meta
	# (no skeleton needed) so headless stays deterministic.
	var r01: String = str(lib.call("ensure_tp_takedown_atk_clip", ap, "takedown_atk_3p"))
	_check(r01 != "", "R01 takedown montage wired (got '" + r01 + "')")
	if r01 != "":
		_check(ap.has_animation(r01), "AnimationPlayer has R01 wired clip")
		var r01_len: float = ap.get_animation(r01).length if ap.has_animation(r01) else 0.0
		_check(
			absf(r01_len - 4.234) < 0.01,
			"R01 length ~= authored 4.234 (got " + str(r01_len) + ")",
		)
	var crank: String = str(lib.call("ensure_tp_crank_clip", ap))
	_check(crank != "", "crank montage wired (got '" + crank + "')")
	if crank != "":
		_check(ap.has_animation(crank), "AnimationPlayer has crank wired clip")
		var crank_len: float = ap.get_animation(crank).length if ap.has_animation(crank) else 0.0
		_check(crank_len > 0.0, "crank wired montage length > 0 (" + str(crank_len) + ")")
	var census: Dictionary = thief_anim_lib.PLAYED_MONTAGE_LENGTHS
	_check(census.size() == 14, "played-montage census has 14 entries (got %d)" % census.size())
	for clip_key: Variant in census.keys():
		var meta: Dictionary = thief_anim_lib.get_clip_meta(str(clip_key))
		_check(
			float(meta.get("length", 0.0)) > 0.0,
			"census clip resolves with length > 0: " + str(clip_key),
		)

	arena.queue_free()
	await process_frame

	var am: Node = root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
	for _a in range(8):
		await process_frame
	print("PROBE_MONTAGES checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


func _initialize() -> void:
	call_deferred("_run")
