extends SceneTree
## Sprint Wave-3 W5 live-playthrough regression (found 2026-12-09):
## the main-menu preload overlay is added to the scene-tree ROOT (so it shows
## before the scene switch), but the comment in `main_menu.gd` assumes it is
## "freed with the menu scene on switch". A root child is NOT freed by
## `change_scene_to_file` — it outlives the switch forever, and nothing calls
## `finish_loading()` on it (mission_controller finishes only its OWN
## instance). The player then sits behind a permanent full-screen loading
## overlay while the mission renders underneath (observed live: Mission
## scene at 60 fps behind "Loading...").
##
## Contract pinned here: a LoadingScreen shown via the menu preload path must
## hide+free itself once `mission_ready` fires (the same signal boundary the
## mission controller uses), and a screen that never finishes must not
## outlive its owner scene change unnoticed. The probe drives the REAL
## main_menu preload helper against a stand-in mission scene.

const MENU_SCRIPT := "res://src/ui/main_menu.gd"
const LOADING_SCRIPT := "res://src/ui/loading_screen.gd"

var checks: int = 0
var fails: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _find_loading_overlay() -> Node:
	for ch: Node in root.get_children():
		if ch.get_script() != null and str(ch.get_script().resource_path) == LOADING_SCRIPT:
			return ch
	return null


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var menu_script: GDScript = load(MENU_SCRIPT) as GDScript
	_check(menu_script != null, "main_menu.gd loads")
	if menu_script == null:
		_finish()
		return
	var menu: Node = menu_script.new()
	root.add_child(menu)
	await process_frame

	# Drive the REAL preload helper exactly as _launch() does.
	await menu.call("_show_preload_overlay", "Test Contract", "", "thieves_den")
	await process_frame
	await process_frame
	var overlay: Node = _find_loading_overlay()
	_check(overlay != null, "preload overlay exists at tree root after _show_preload_overlay")
	if overlay == null:
		_finish()
		return
	_check(bool(overlay.get("visible")), "preload overlay is visible during load")

	# W5 race arm: the menu calls _watch_for_mission_ready() one frame after
	# a deferred add_child, so the first poll can run BEFORE tree entry.
	# Reproduce it: queue a fresh overlay, call watch immediately (still
	# outside the tree), then add it deferred — the watch must survive.
	var race_overlay: Node = (load(LOADING_SCRIPT) as GDScript).new()
	race_overlay.call("_watch_for_mission_ready")
	root.add_child.call_deferred(race_overlay)
	await process_frame
	await process_frame
	# CR457 Minor: _ready sets visible=false, so a race overlay that never
	# starts loading would pass the completion check vacuously. Show it
	# for real first; the finish assertion below is then only satisfiable
	# by the restarted watch actually firing finish_loading().
	race_overlay.call("start_loading", "Test Contract", "", "thieves_den")
	await process_frame
	_check(
		is_instance_valid(race_overlay) and bool(race_overlay.get("visible")),
		"W5 race: overlay visible after start_loading (pre-condition for completion check)"
	)

	# Simulate the scene switch + mission_ready boundary: the stand-in
	# becomes current_scene (what change_scene_to_file does) and emits
	# mission_ready after its load frames, exactly like mission_controller.
	var standin := _StandinMission.new()
	root.add_child(standin)
	current_scene = standin
	# mission_ready fires after the stand-in's load frames; the overlay poll
	# connects within a frame and finish_loading is deferred-free — wait
	# generously (debug trace: hidden at frame 5, freed at frame 6).
	for w: int in range(24):
		await process_frame
		if not is_instance_valid(overlay) or not bool(overlay.get("visible")):
			break
	_check(
		not is_instance_valid(overlay) or not bool(overlay.get("visible")),
		"preload overlay hides/frees itself after mission_ready (no stuck loading screen)"
	)
	# Completion, not initial hidden state: start_loading() showed it above,
	# so passing requires finish_loading() (hide+free) from the restarted
	# watch. finish_loading() hides synchronously and queue_free()s at frame
	# end, so poll briefly for the free instead of sampling the same frame.
	_check(
		not is_instance_valid(race_overlay) or not bool(race_overlay.get("visible")),
		"W5 race: watch started before tree entry still finishes on mission_ready"
	)
	for w2: int in range(12):
		if not is_instance_valid(race_overlay):
			break
		await process_frame
	_check(
		not is_instance_valid(race_overlay),
		"W5 race: overlay freed after mission_ready (finish_loading, not a stale hidden node)"
	)

	if is_instance_valid(overlay):
		overlay.queue_free()
	if is_instance_valid(race_overlay):
		race_overlay.queue_free()
	standin.queue_free()
	menu.queue_free()
	_finish()


func _finish() -> void:
	print("PROBE_LOADING_OVERLAY_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


class _StandinMission:
	extends Node
	signal mission_ready(map_id: String, stats: Dictionary)

	func _ready() -> void:
		_emit_after_load()

	func _emit_after_load() -> void:
		# Mirror the real boundary: mission_ready fires only after the load
		# completes (frames later), never during _ready.
		var tree: SceneTree = get_tree() as SceneTree
		for i: int in range(6):
			await tree.process_frame
		mission_ready.emit("thieves_den", {})
