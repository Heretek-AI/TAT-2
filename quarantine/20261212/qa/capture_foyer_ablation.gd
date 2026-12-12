extends SceneTree
## #284 foyer one-lever ablation.
##
## Loads the Guildhall mission once, poses the player at the same foyer anchor the
## parity harness uses (S10b), hides the HUD, captures one PNG, and quits. The
## wrapper (ablate_foyer.sh) runs it under different TAT2_* environment levers so
## the +22 % foyer brightness delta can be attributed to a named renderer switch
## instead of tuned by eye.
##
## Run (wrapper drives DISPLAY and env):
##   tools/godot --path game --rendering-driver vulkan \
##     --script ../build/qa/capture_foyer_ablation.gd -- --tag=baseline

const TARGET_SIZE := Vector2i(1280, 720)

var _out_dir: String = ""
var _tag: String = "baseline"


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="):
			_tag = arg.substr("--tag=".length())
	_out_dir = ProjectSettings.globalize_path("res://").path_join("../build/qa/e2e_parity")
	DirAccess.make_dir_recursive_absolute(_out_dir)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _aim_player_at(player: CharacterBody3D, target: Vector3) -> void:
	var eye: Vector3 = player.global_position + Vector3(0.0, 1.67, 0.0)
	var diff: Vector3 = target - eye
	var flat_len: float = Vector2(diff.x, diff.z).length()
	if flat_len > 0.001:
		player.rotation = Vector3(0.0, atan2(-diff.x, -diff.z), 0.0)
	var head_var: Variant = player.get("head")
	if head_var is Node3D:
		var pitch: float = atan2(diff.y, maxf(flat_len, 0.001))
		(head_var as Node3D).rotation.x = clampf(pitch, deg_to_rad(-78.0), deg_to_rad(78.0))


func _snap_to_floor(mission: Node3D, xz: Vector3) -> Vector3:
	var w3d: World3D = mission.get_world_3d()
	if w3d == null:
		return xz
	# CR T14: S10b snap bounds (+4/-16, +0.12 m lift) so the ablation pose is
	# the pose whose delta it investigates.
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		xz + Vector3(0.0, 4.0, 0.0), xz + Vector3(0.0, -16.0, 0.0), 1)
	var hit: Dictionary = w3d.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return xz
	var p: Variant = hit.get("position", null)
	return (p as Vector3) + Vector3(0.0, 0.12, 0.0) if p is Vector3 else xz


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.set("thief_id", "spider")
		gs.set("active_contract_order", 4)
		gs.set("active_map_id", "guildhall")
	var scene: PackedScene = load("res://scenes/mission.tscn") as PackedScene
	if scene == null:
		printerr("ABLATE_FATAL: mission scene missing")
		quit(1)
		return
	var mission: Node3D = scene.instantiate() as Node3D
	root.add_child(mission)
	var waited: int = 0
	while mission.get("player") == null and waited < 1200:
		await process_frame
		waited += 1
	var player: CharacterBody3D = mission.get("player") as CharacterBody3D
	if player == null:
		printerr("ABLATE_FATAL: player timeout")
		quit(1)
		return
	var hud: Node = mission.get("hud") as Node
	if hud is CanvasLayer:
		(hud as CanvasLayer).visible = false
	var foyer: Vector3 = _snap_to_floor(mission, Vector3(30.70, 28.0, -47.1))
	player.global_position = foyer
	var target: Vector3 = Vector3(30.70, 29.2, -58.0)
	# CR T14: mirror the S10b pose (capture_e2e_parity.gd): body yaw on the
	# flat direction, pitch on the head node — look_at() from the body origin
	# pitched the whole body up by the 1.67 m eye offset instead.
	_aim_player_at(player, target)
	await _wait_frames(20)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("ABLATE_FATAL: empty capture")
		quit(1)
		return
	var path: String = _out_dir.path_join("ablation_%s.png" % _tag)
	var err: int = img.save_png(path)
	print("ABLATE tag=%s size=%dx%d save=%d path=%s" % [_tag, img.get_width(), img.get_height(), err, path])
	quit(0 if err == OK else 1)
