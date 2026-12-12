extends Node3D
## In-game free-camera review of the static world, built through the real
## LevelLoader and nothing else (no mission, player, AI, HUD or gameplay).
##
##   tools/godot --path game res://scenes/review_mode.tscn -- --map=guildhall
##   make review MAP=guildhall
##
## Controls
##   WASD        move, mouse look (LMB captures / releases the pointer)
##   Shift       fast, Q/E down/up
##   1..9, 0     Periphery / POI / Gameplay / Lighting / Decals / Collision /
##               Niagara / Beams / World labels / Emissive plates
##   H           Hidden in game: reveal authored bHiddenInGame fixtures
##   F1..F6      bookmarks (KF16 gate, foyer, library, POI lounge, safe room, ..)
##   P           save a PNG to user://review_captures/
##   Esc         quit
##
## Options
##   --map=<id>                  guildhall (default), thieves_den, old_manor, ..
##   --review-env=auto|none      build the review-only environment (default auto)
##   --gameplay-fills            add the mission's Guildhall hand fills
##   --hide=<toggle,...>         start with a show-toggle off
##   --quit-after-load           exit after the load (headless CI smoke)
##   --capture=<png>|--capture-dir=<dir> [--capture-quit]
##
## Authored `bHiddenInGame` fixtures load visible=false and stay hidden unless
## the `H` toggle is on. Review captures are labelled review_only=1: review has
## its own environment (fallback + the map's weather preset + moon), not the
## shipped mission's lighting.
##
## Sublevel membership is the load-container ancestry (one Loader call per
## .tatlevel.json) so the number-key filters can hide whole sublevels. The
## shipped game loads all sublevels in one call with one 160-light budget;
## here each sublevel gets its own budget so its authored lights survive the
## split. Documented in docs/reports/review-map-baker.md.

const LevelLoaderScript: GDScript = preload("res://src/core/level_loader.gd")
const MobileProfile: GDScript = preload("res://src/core/mobile_profile.gd")
const MapData: GDScript = preload("res://addons/tat2_review/review_map_data.gd")
const Tagger: GDScript = preload("res://addons/tat2_review/review_tagger.gd")
const Filters: GDScript = preload("res://addons/tat2_review/review_filters.gd")
const ReviewEnvironment: GDScript = preload("res://addons/tat2_review/review_environment.gd")
const MOVE_SPEED: float = 12.0
const FAST_MULT: float = 4.0
const LOOK_SENSITIVITY: float = 0.0022
# CR T10: resolve through MobileProfile at the call site (desktop 193);
	# the old hardcoded 160 starved review captures of the shared budget.
const CAPTURE_DIR: String = "user://review_captures"
const HIDDEN_TOGGLE: String = Filters.AUTHORED_HIDDEN_TOGGLE
const NUMBER_TOGGLES: Array[String] = [
	"Periphery", "POI", "Gameplay", "Lighting", "Decals",
	"Collision", "Niagara", "Beams", "World labels", "Emissive plates",
]

var map_id: String = "guildhall"
var capture_path: String = ""
var capture_dir: String = ""
var capture_quit: bool = false
var quit_after_load: bool = false
var review_env_mode: String = "auto"
var gameplay_fills: bool = false
var hide_toggles: Array[String] = []
var _world_root: Node3D
var _camera: Camera3D
var _yaw: float = 0.0
var _pitch: float = 0.0
var _mouse_captured: bool = false
var _toggles: Dictionary = {}
var _containers: Array[Node3D] = []
var _bookmarks: Array = []
var _hud_title: Label
var _hud_counts: Label
var _hud_toggles: Label
var _hud_hint: Label
var _hud_status: Label
var _loading: bool = true
var _stats: Dictionary = {}
var _env_report: Dictionary = {}


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _ready() -> void:
	_parse_args()
	for t: String in NUMBER_TOGGLES:
		_toggles[t] = true
	# Authored-hidden fixtures stay hidden by default. `H` is the only path
	# that may reveal them.
	_toggles[HIDDEN_TOGGLE] = false
	for t: String in hide_toggles:
		if _toggles.has(t):
			_toggles[t] = false
		else:
			push_warning("[review] unknown --hide toggle: %s" % t)
	_build_hud()
	call_deferred("_load_world")


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _parse_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			map_id = arg.substr("--map=".length())
		elif arg.begins_with("--capture="):
			capture_path = arg.substr("--capture=".length())
		elif arg.begins_with("--capture-dir="):
			capture_dir = arg.substr("--capture-dir=".length())
		elif arg == "--capture-quit":
			capture_quit = true
		elif arg == "--quit-after-load":
			quit_after_load = true
		elif arg.begins_with("--review-env="):
			review_env_mode = arg.substr("--review-env=".length()).strip_edges().to_lower()
		elif arg == "--gameplay-fills":
			gameplay_fills = true
		elif arg.begins_with("--hide="):
			for t: String in arg.substr("--hide=".length()).split(",", false):
				hide_toggles.append(t.strip_edges())
	if review_env_mode != "auto" and review_env_mode != "none":
		push_warning("[review] unknown --review-env=%s (want auto|none); using auto" % review_env_mode)
		review_env_mode = "auto"


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _load_world() -> void:
	var resolved: Dictionary = MapData.resolve_sublevels(map_id)
	var paths: Array = resolved.get("paths", [])
	if paths.is_empty():
		_loading = false
		_status("No sublevels resolved for map '%s'." % map_id)
		_update_hud()
		return
	_status("Loading %d sublevels through LevelLoader..." % paths.size())
	_update_hud()

	_world_root = Node3D.new()
	_world_root.name = "ReviewWorld"
	add_child(_world_root)
	var loader: Node = LevelLoaderScript.new()
	loader.name = "ReviewLevelLoader"
	add_child(loader)
	await get_tree().process_frame
	if not is_instance_valid(self):
		return

	var index: int = 0
	var existing: Array[String] = []
	for path_v: Variant in paths:
		var json_path: String = str(path_v)
		index += 1
		if not FileAccess.file_exists(json_path):
			_status("Missing sublevel: %s" % json_path)
			continue
		existing.append(json_path)
	if existing.is_empty():
		_loading = false
		_status("No readable sublevels for map '%s'." % map_id)
		_update_hud()
		return
	# One call, like the shipped game: a single 160-light budget and the
	# loader's cross-sublevel dedupe. Per-sublevel calls multiplied the light
	# count (562) and shader variants until the window never left the splash.
	var container: Node3D = Node3D.new()
	container.name = map_id
	_world_root.add_child(container)
	_status("Loading %d sublevels in one LevelLoader call..." % existing.size())
	_update_hud()
	var load_res: Variant = await loader.call(
		"load_sublevels_async",
		existing,
		container,
		null,
		MobileProfile.max_lights(),
		true,
	)
	# A4-01: the load is the longest awaited call in game/src; a free/quit
	# during it must abort before ANY self/container deref (mirrors the
	# level_loader _async_parent_alive pattern). The loader already aborts
	# its own work; the caller must not resume on the freed scene.
	if not is_instance_valid(self) or not is_instance_valid(container):
		return
	if (load_res is Dictionary
			and (bool((load_res as Dictionary).get("aborted", false)) or not bool((load_res as Dictionary).get("valid", true)))):
		push_warning("REVIEW load aborted/invalid for map=%s" % map_id)
		_loading = false
		return
	print("REVIEW loader done nodes=", container.get_child_count())
	Tagger.apply_tags(container)
	print("REVIEW tagged")
	_containers.append(container)

	_stats = Tagger.collect_stats(_world_root)
	print(
		"REVIEW stats nodes=",
		int(_stats.get("nodes", 0)),
		" draws=",
		int((_stats.get("kinds", {}) as Dictionary).get("mesh", 0)) + int((_stats.get("kinds", {}) as Dictionary).get("multimesh", 0)),
		" lights=",
		int(_stats.get("lights", 0)),
		" hidden_nodes=",
		int(_stats.get("hidden_nodes", 0)),
		" hidden_records=",
		int(_stats.get("hidden_records", 0)),
	)
	set_meta("review_authored_hidden_nodes", int(_stats.get("hidden_nodes", 0)))
	set_meta("review_authored_hidden_records", int(_stats.get("hidden_records", 0)))
	_setup_review_environment()
	_bookmarks = MapData.bookmarks_for(map_id)
	_spawn_camera()
	_loading = false
	_apply_toggles()
	_update_hud()
	var leaked: int = _visible_authored_hidden_count()
	set_meta("review_hidden_visible", leaked)
	print(
		"REVIEW ready map=",
		map_id,
		" bookmarks=",
		_bookmarks.size(),
		" review_only=1 env=",
		review_env_mode,
		" hidden_visible=",
		leaked,
	)
	if quit_after_load:
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
		get_tree().quit()
		return
	if capture_dir != "":
		DirAccess.make_dir_recursive_absolute(capture_dir)
		for i: int in range(_bookmarks.size()):
			if not is_instance_valid(self):
				return
			_go_bookmark(i)
			await get_tree().process_frame
			if not is_instance_valid(self):
				return
			await get_tree().process_frame
			if not is_instance_valid(self):
				return
			var bm: Dictionary = _bookmarks[i]
			var label: String = str(bm.get("name", "bm%d" % i)).to_lower().replace(" ", "_")
			var out: String = capture_dir.path_join("review_%s_%02d_%s.png" % [map_id, i + 1, label])
			await _capture(out)
			if not is_instance_valid(self):
				return
		if capture_quit:
			get_tree().quit()
	elif capture_path != "":
		await _capture(capture_path)
		if not is_instance_valid(self):
			return
		if capture_quit:
			get_tree().quit()


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _setup_review_environment() -> void:
	# The mission controller owns the shipped environment; review has none, so
	# without this the Foyer/Library render on Godot's blank default. This is a
	# review-only fallback + the map's authored weather preset, never shipped.
	set_meta("review_only", true)
	set_meta("review_env_mode", review_env_mode)
	if review_env_mode == "none":
		print("REVIEW env=review_only skipped (--review-env=none)")
		return
	_env_report = ReviewEnvironment.build(self, map_id, gameplay_fills)
	print("REVIEW env=review_only preset=", str(_env_report.get("preset", "")),
		" sky=", bool(_env_report.get("sky", false)),
		" ambient=", str(_env_report.get("ambient_source", "")),
		" bg=", int(_env_report.get("background_mode", -1)),
		" fills=", int(_env_report.get("gameplay_fills", 0)))
	_update_hud()


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _spawn_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "ReviewCamera"
	_camera.fov = 54.54
	_camera.near = 0.05
	_camera.far = 2000.0
	add_child(_camera)
	_camera.current = true
	if _bookmarks.is_empty():
		_camera.position = Vector3(0.0, 5.0, 10.0)
	else:
		_go_bookmark(0)


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _go_bookmark(i: int) -> void:
	if _camera == null or i < 0 or i >= _bookmarks.size():
		return
	var b: Dictionary = _bookmarks[i]
	var pos: Vector3 = b.get("pos", Vector3.ZERO)
	var target: Vector3 = b.get("target", pos + Vector3(0, 0, -5))
	_camera.global_position = pos
	var dir: Vector3 = (target - pos).normalized()
	_yaw = atan2(-dir.x, -dir.z)
	_pitch = asin(clampf(dir.y, -1.0, 1.0))
	_camera.rotation = Vector3(_pitch, _yaw, 0.0)
	_status("Bookmark F%d: %s" % [i + 1, str(b.get("name", ""))])


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _process(delta: float) -> void:
	if _camera == null or _loading:
		return
	var dir: Vector3 = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		dir -= _camera.global_basis.z
	if Input.is_physical_key_pressed(KEY_S):
		dir += _camera.global_basis.z
	if Input.is_physical_key_pressed(KEY_A):
		dir -= _camera.global_basis.x
	if Input.is_physical_key_pressed(KEY_D):
		dir += _camera.global_basis.x
	if Input.is_physical_key_pressed(KEY_E):
		dir += Vector3.UP
	if Input.is_physical_key_pressed(KEY_Q):
		dir -= Vector3.UP
	if dir.length_squared() > 0.0:
		var speed: float = MOVE_SPEED
		if Input.is_physical_key_pressed(KEY_SHIFT):
			speed *= FAST_MULT
		_camera.global_position += dir.normalized() * speed * delta


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_mouse_captured = not _mouse_captured
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mouse_captured else Input.MOUSE_MODE_VISIBLE
		return
	if event is InputEventMouseMotion and _mouse_captured and _camera != null:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_yaw -= mm.relative.x * LOOK_SENSITIVITY
		_pitch = clampf(_pitch - mm.relative.y * LOOK_SENSITIVITY, -1.5, 1.5)
		_camera.rotation = Vector3(_pitch, _yaw, 0.0)
		return
	if not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code == KEY_ESCAPE:
		get_tree().quit()
		return
	if code == KEY_P:
		_save_capture()
		return
	if code == KEY_H:
		_toggles[HIDDEN_TOGGLE] = not bool(_toggles.get(HIDDEN_TOGGLE, false))
		_apply_toggles()
		_update_hud()
		return
	if code >= KEY_F1 and code <= KEY_F6:
		_go_bookmark(int(code - KEY_F1))
		_update_hud()
		return
	var idx: int = _number_toggle_index(code)
	if idx >= 0:
		var name: String = NUMBER_TOGGLES[idx]
		_toggles[name] = not bool(_toggles.get(name, true))
		_apply_toggles()
		_update_hud()


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _number_toggle_index(code: Key) -> int:
	if code >= KEY_1 and code <= KEY_9:
		return int(code - KEY_1)
	if code == KEY_0:
		return 9
	return -1


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _capture(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	for _i: int in range(3):
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
	await RenderingServer.frame_post_draw
	if not is_instance_valid(self):
		return
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		print("REVIEW capture failed empty path=", path)
		return
	var err: int = img.save_png(path)
	print(
		"REVIEW capture path=",
		path,
		" size=",
		img.get_size(),
		" err=",
		err,
		" review_only=1 env=",
		review_env_mode,
	)
	_write_capture_label(path)


## Captures from review mode are review-only: they use the review environment,
## not the shipped mission's lighting. Keep a sidecar so a PNG can never be
## mistaken for a shipped-lighting reference.
## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _write_capture_label(png_path: String) -> void:
	var label: Dictionary = {
		"review_only": true,
		"map": map_id,
		"env_mode": review_env_mode,
		"env_preset": str(_env_report.get("preset", "")),
		"gameplay_fills": gameplay_fills,
		"hidden_nodes": int(_stats.get("hidden_nodes", 0)),
		"hidden_records": int(_stats.get("hidden_records", 0)),
		"hidden_in_game_toggle": bool(_toggles.get(HIDDEN_TOGGLE, false)),
		"captured_at": Time.get_datetime_string_from_system(),
	}
	var sidecar: String = png_path + ".review.json"
	var f: FileAccess = FileAccess.open(sidecar, FileAccess.WRITE)
	if f == null:
		push_warning("[review] could not write capture label %s" % sidecar)
		return
	f.store_string(JSON.stringify(label, "  ") + "\n")
	f.close()


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _save_capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CAPTURE_DIR))
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		_status("Capture failed (empty image).")
		return
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-")
	var path: String = CAPTURE_DIR.path_join("review_%s_%s.png" % [map_id, stamp])
	var err: int = img.save_png(path)
	_status("Saved %s (err=%d, review-only)" % [path, err])
	_write_capture_label(path)


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _apply_toggles() -> void:
	if _world_root == null:
		return
	for node: Node in _iter_nodes(_world_root):
		if not (node is Node3D) or node == _world_root:
			continue
		var n3: Node3D = node as Node3D
		# Authored bHiddenInGame nodes stay hidden unless H is on; show-toggles
		# can only ever hide further. Never `visible = not hidden` alone.
		n3.visible = Filters.visible_after_toggles(node, _toggles)


## Diagnostic: authored-hidden nodes that review left visible. Must be 0 unless
## the Hidden in game toggle (H) is on. Printed on load for gate evidence.
## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _visible_authored_hidden_count() -> int:
	if _world_root == null:
		return 0
	var count: int = 0
	for node: Node in _iter_nodes(_world_root):
		if (node is Node3D
				and node.has_meta("review_authored_visible")
				and not bool(node.get_meta("review_authored_visible"))
				and (node as Node3D).visible):
			count += 1
	return count


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _iter_nodes(root: Node) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		out.append(n)
		for c: Node in n.get_children():
			stack.push_back(c)
	return out


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "ReviewHUD"
	layer.layer = 100
	add_child(layer)
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(520, 0)
	layer.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	_hud_title = _label(box, 18, Color(1.0, 0.86, 0.55))
	_hud_counts = _label(box, 13, Color(0.85, 0.92, 1.0))
	_hud_toggles = _label(box, 12, Color(0.7, 0.85, 0.75))
	_hud_hint = _label(box, 12, Color(0.72, 0.72, 0.78))
	_hud_status = _label(box, 12, Color(0.95, 0.75, 0.45))
	_hud_hint.text = "WASD move  LMB mouse  Shift fast  Q/E down/up  1-0 toggles  H hidden-in-game  F1-F6 bookmarks  P capture  Esc quit"
	_update_hud()


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _label(parent: Node, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _status(text: String) -> void:
	if _hud_status != null:
		_hud_status.text = text


## Port-only: dev/QA free-camera review tool (LevelLoader-only; no shipped gameplay counterpart) —
## deletion-review
func _update_hud() -> void:
	if _hud_title == null:
		return
	_hud_title.text = "TAT-2 review  |  map=%s  |  %s" % [
		map_id,
		"loading..." if _loading else "ready",
	]
	if _stats.is_empty():
		_hud_counts.text = ""
		_hud_toggles.text = ""
		return
	var kinds: Dictionary = _stats.get("kinds", {})
	var issues: Dictionary = _stats.get("issues", {})
	var env_label: String = "review-only" if review_env_mode == "auto" else "none"
	var env_preset: String = str(_env_report.get("preset", "")) if not _env_report.is_empty() else ""
	if env_preset != "":
		env_label += " (preset=%s)" % env_preset
	_hud_counts.text = "sublevels=%d  nodes=%d  draws=%d  instances=%d  lights=%d  surfaces=%d\nhidden: nodes=%d records=%d (authored bHiddenInGame; H reveals)\nissues: beams=%d labels=%d emissive=%d collision-only=%d\nenv: %s" % [
		_containers.size(),
		int(_stats.get("nodes", 0)),
		int((kinds as Dictionary).get("mesh", 0)) + int((kinds as Dictionary).get("multimesh", 0)),
		int(_stats.get("instances", 0)),
		int(_stats.get("lights", 0)),
		int(_stats.get("surfaces", 0)),
		int(_stats.get("hidden_nodes", 0)),
		int(_stats.get("hidden_records", 0)),
		int((issues as Dictionary).get("beam_lines", 0)),
		int((issues as Dictionary).get("world_label", 0)),
		int((issues as Dictionary).get("emissive_plate", 0)),
		int((issues as Dictionary).get("collision_only", 0)),
		env_label,
	]
	var all_toggles: Array[String] = NUMBER_TOGGLES.duplicate()
	all_toggles.append(HIDDEN_TOGGLE)
	var active: Array[String] = []
	var hidden: Array[String] = []
	for i: int in range(all_toggles.size()):
		var t: String = all_toggles[i]
		var key: String = "0" if i == 9 else (str(i + 1) if i < 9 else "H")
		var line: String = "%s %s" % [key, t]
		if bool(_toggles.get(t, true)):
			active.append(line)
		else:
			hidden.append(line)
	_hud_toggles.text = "on:  %s\noff: %s" % [
		", ".join(active),
		", ".join(hidden) if not hidden.is_empty() else "(none)",
	]
