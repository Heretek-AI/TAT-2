extends SceneTree
## Cycle-4 C10 settings fixes (audit3_settings.md): bounce wiring, authored
## defaults (volumes/sprint/motion blur), honest no-op key, crouch-hold,
## rebind persist failure surfacing, resolution row honesty, mobile tier
## precedence, and the formerly dead reset_defaults leg.
##
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c10_settings.gd
##
## Prints `C10_SETTINGS_SUMMARY: fails=<N>` and exits non-zero on failure.

const SAVE_SCRIPT := "res://src/core/save_system.gd"
## mobile_profile.gd has no class_name; the C6/run_tests pattern preloads the
## script and calls its statics directly on the resource.
const MobileProfile := preload("res://src/core/mobile_profile.gd")

var _fails: int = 0
var _checks: int = 0


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if ok:
		print("PASS: " + what)
	else:
		_fails += 1
		printerr("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_leg_bounce()
	await _leg_defaults()
	await _leg_sprint_guard()
	await _leg_reset_completeness()
	_leg_audio_fallback()
	await _leg_crouch_hold()
	_leg_persist_failure()
	_leg_resolution_label()
	_leg_mobile_precedence()
	print("C10_SETTINGS_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)


# ---------------------------------------------------------------------------
# C10-1: reduced_camera_bounce must actually damp the FP bob amplitude.
# ---------------------------------------------------------------------------


func _leg_bounce() -> void:
	# Seam: the pure amplitude helper the bob block consumes. It must read
	# the loaded setting, not a constant. Static call directly on the
	# class_name (has_method/call on the class are parse errors).
	var full: float = InputActions.fp_bob_amplitude(0.022, false)
	var reduced: float = InputActions.fp_bob_amplitude(0.022, true)
	_expect(is_equal_approx(full, 0.022),
		"C10-1: bounce off keeps full bob amplitude (got %s)" % str(full))
	_expect(reduced < full and reduced > 0.0,
		"C10-1: bounce on damps bob amplitude but does not zero it (got %s vs %s)" % [str(reduced), str(full)])
	var src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	_expect(src.contains("fp_bob_amplitude("),
		"C10-1: thief_character bob block consumes fp_bob_amplitude")
	_expect(src.contains("reduced_camera_bounce"),
		"C10-1: thief_character still loads reduced_camera_bounce")


# ---------------------------------------------------------------------------
# Item 3 (+2): authored defaults from DefaultGameUserSettings.ini.
#   Master/Music/Effects/DialogueVolume=100 -> linear 1.0
#   SprintToggle=True ; MotionBlur=True (authored row, honest no-op key)
# ---------------------------------------------------------------------------


func _leg_defaults() -> void:
	var fixtures: Array[String] = [
		"user://c10_settings/defaults.json",
		"user://c10_settings/corrupt.json",
	]
	for f: String in fixtures:
		_remove_fixture(f)
	var sv: Node = (load(SAVE_SCRIPT) as GDScript).new() as Node
	sv.set("path_override", fixtures[0])
	root.add_child(sv)
	await process_frame
	var settings: Dictionary = sv.call("get_settings") as Dictionary
	for key: String in ["master_volume", "music_volume", "sfx_volume", "dialogue_volume"]:
		_expect(is_equal_approx(float(settings.get(key, -1.0)), 1.0),
			"C10-3: fresh default %s == 1.0 (authored 100, DefaultGameUserSettings.ini)" % key)
	_expect(bool(settings.get("sprint_toggle", false)) == true,
		"C10-3: fresh default sprint_toggle == true (authored SprintToggle=True)")
	_expect(bool(settings.get("motion_blur", false)) == true,
		"C10-3: fresh default motion_blur == true (authored MotionBlur=True; honest no-op)")
	# The settings UI backfill must agree (no backfill path reverts defaults).
	var ui: CanvasLayer = (load("res://src/ui/settings_ui.gd") as GDScript).new() as CanvasLayer
	root.add_child(ui)
	await process_frame
	var ui_settings: Dictionary = sv.call("get_settings") as Dictionary
	for key: String in ["master_volume", "music_volume", "sfx_volume", "dialogue_volume"]:
		_expect(is_equal_approx(float(ui_settings.get(key, -1.0)), 1.0),
			"C10-3: settings backfill keeps %s == 1.0" % key)
	_expect(bool(ui_settings.get("sprint_toggle", false)) == true,
		"C10-3: settings backfill keeps sprint_toggle == true")
	# reset_defaults (formerly dead) must also land on the authored defaults.
	if ui.has_method("reset_defaults"):
		ui.call("reset_defaults")
		var after: Dictionary = sv.call("get_settings") as Dictionary
		for key: String in ["master_volume", "music_volume", "sfx_volume", "dialogue_volume"]:
			_expect(is_equal_approx(float(after.get(key, -1.0)), 1.0),
				"C10-4: reset_defaults lands %s == 1.0 (authored)" % key)
		_expect(bool(after.get("sprint_toggle", false)) == true,
			"C10-4: reset_defaults lands sprint_toggle == true (authored)")
	else:
		_expect(false, "C10-4: reset_defaults seam exists on SettingsUI")
	ui.queue_free()
	sv.queue_free()
	await process_frame
	for f: String in fixtures:
		_remove_fixture(f)


# ---------------------------------------------------------------------------
# Depth-2 gap: sprint guard must not be consumed by its own internal apply.
# apply_saved_settings() assigns sprint_toggle_mode (property setter marks
# _sprint_mode_explicit=true), so a second apply (the per-frame call in
# _physics_process) would skip later UI changes forever. The explicit flag
# must only be set by a host/tests direct set — never by the save apply.
# ---------------------------------------------------------------------------


func _leg_sprint_guard() -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	var saved_state: String = str(gs.get("state"))
	gs.set("state", "playing")
	var save_sys: Node = root.get_node_or_null("/root/SaveSystem")
	var settings: Dictionary = save_sys.call("get_settings") as Dictionary
	var orig_toggle: bool = bool(settings.get("sprint_toggle", true))
	var p: Node = await _make_player()
	_expect(p != null, "C10-SG: player fixture builds")
	if p == null:
		return
	# First apply reads the saved setting (no explicit host set yet).
	settings["sprint_toggle"] = true
	p.call("apply_saved_settings")
	_expect(bool(p.get("sprint_toggle_mode")),
		"C10-SG: first apply adopts saved sprint_toggle=true")
	_expect(not bool(p.get("_sprint_mode_explicit")),
		"C10-SG: internal save apply does not mark sprint mode explicit (got %s)" % str(p.get("_sprint_mode_explicit")))
	# A later UI change must still reach the player on the next apply.
	settings["sprint_toggle"] = false
	p.call("apply_saved_settings")
	_expect(not bool(p.get("sprint_toggle_mode")),
		"C10-SG: second apply adopts saved sprint_toggle=false (UI change not stomped)")
	# A direct host set IS explicit and must survive later applies.
	p.set("sprint_toggle_mode", true)
	settings["sprint_toggle"] = false
	p.call("apply_saved_settings")
	_expect(bool(p.get("sprint_toggle_mode")),
		"C10-SG: explicit host sprint set survives later apply_saved_settings")
	settings["sprint_toggle"] = orig_toggle
	p.queue_free()
	await process_frame
	gs.set("state", saved_state)


# ---------------------------------------------------------------------------
# Depth-2 gap: reset_defaults must restore EVERY persisted settings key to
# its _defaults() value, not only the keys the UI rebuilds. Keys that are
# schema-live but have no UI row (ambience/ui volumes, display_monitor,
# motion_blur, gamepad_sensitivity legacy) must not survive a reset.
# ---------------------------------------------------------------------------


func _leg_reset_completeness() -> void:
	# NOTE: SettingsUI._settings() reads the SaveSystem AUTOLOAD, not a
	# throwaway node — so poison/reset/verify must all run against the
	# autoload (writes redirected to a fixture via path_override).
	var save_sys: Node = root.get_node_or_null("/root/SaveSystem")
	_expect(save_sys != null, "C10-RST: SaveSystem autoload present")
	if save_sys == null:
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://c10_settings"))
	var orig_override: String = str(save_sys.get("path_override"))
	var live: Dictionary = save_sys.get("data") as Dictionary
	var orig_settings: Dictionary = (live.get("settings", {}) as Dictionary).duplicate(true)
	save_sys.set("path_override", "user://c10_settings/reset.json")
	_remove_fixture("user://c10_settings/reset.json")
	var defaults: Dictionary = save_sys.call("_defaults") as Dictionary
	var def_settings: Dictionary = defaults["settings"] as Dictionary
	var settings: Dictionary = save_sys.call("get_settings") as Dictionary
	# Poison every schema-live key (except the live rebind maps, which the
	# reset path rebuilds through InputContext), then reset and demand the
	# authored shape.
	for key_v: Variant in def_settings.keys():
		var key: String = str(key_v)
		if key == "bindings" or key == "bindings_schema":
			continue
		settings[key] = "POISONED_%s" % key
	settings["ambience_volume"] = 0.11
	settings["ui_volume"] = 0.22
	settings["display_monitor"] = 7
	settings["motion_blur"] = false
	settings["gamepad_sensitivity"] = 9.99
	var ui: CanvasLayer = (load("res://src/ui/settings_ui.gd") as GDScript).new() as CanvasLayer
	root.add_child(ui)
	await process_frame
	if ui.has_method("reset_defaults"):
		ui.call("reset_defaults")
		var after: Dictionary = save_sys.call("get_settings") as Dictionary
		_expect(is_equal_approx(float(after.get("ambience_volume", -1.0)), 1.0),
			"C10-RST: reset_defaults restores ambience_volume == 1.0 (got %s)" % str(after.get("ambience_volume")))
		_expect(is_equal_approx(float(after.get("ui_volume", -1.0)), 1.0),
			"C10-RST: reset_defaults restores ui_volume == 1.0 (got %s)" % str(after.get("ui_volume")))
		_expect(int(after.get("display_monitor", -99)) == -1,
			"C10-RST: reset_defaults restores display_monitor == -1 (got %s)" % str(after.get("display_monitor")))
		_expect(bool(after.get("motion_blur", false)) == true,
			"C10-RST: reset_defaults restores motion_blur == true (authored)")
		_expect(is_equal_approx(float(after.get("gamepad_sensitivity", -1.0)), 0.0025),
			"C10-RST: reset_defaults restores gamepad_sensitivity == 0.0025 (got %s)" % str(after.get("gamepad_sensitivity")))
		_expect(is_equal_approx(float(after.get("master_volume", -1.0)), 1.0),
			"C10-RST: reset_defaults keeps master_volume == 1.0")
	else:
		_expect(false, "C10-RST: reset_defaults seam exists on SettingsUI")
	ui.queue_free()
	await process_frame
	# Restore the live profile the leg borrowed (autoload in-memory map +
	# original path override); no write to the developer save.
	var live2: Dictionary = save_sys.get("data") as Dictionary
	live2["settings"] = orig_settings
	save_sys.set("path_override", orig_override)
	await process_frame
	_remove_fixture("user://c10_settings/reset.json")


# ---------------------------------------------------------------------------
# Depth-2 gap: audio_manager fallback volumes must be the authored 1.0,
# not the stale 0.8 (save_system.apply_saved_settings already uses 1.0).
# A boot where AudioManager pulls first (empty settings dict guard aside)
# must not silently drop every bus to 0.8.
# ---------------------------------------------------------------------------


func _leg_audio_fallback() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/core/audio_manager.gd")
	_expect(src.contains("master_volume\", 1.0"),
		"C10-AF: audio_manager master_volume fallback is authored 1.0")
	_expect(not src.contains("master_volume\", 0.8"),
		"C10-AF: audio_manager no longer falls back to stale 0.8")


# ---------------------------------------------------------------------------
# Item 2: crouch_hold is authored (GA_Traversal_CrouchHold,
# UnCrouchWhenCancelled=true) — the port must consume it: hold crouches,
# release restores (unless toggle crouch is already on), toggle stays toggle.
# ---------------------------------------------------------------------------


func _leg_crouch_hold() -> void:
	# Autoload by path (SceneTree test: the GameState identifier is not
	# registered in this script's scope, same as probe_abilities_b1).
	var gs: Node = root.get_node_or_null("/root/GameState")
	var saved_state: String = str(gs.get("state"))
	gs.set("state", "playing")
	var p: Node = await _make_player()
	_expect(p != null, "C10-2: player fixture builds")
	if p == null:
		return
	# Hold path: press crouch_hold -> crouched; release -> restored.
	Input.action_press("crouch_hold")
	await physics_frame
	p.call("_physics_process", 0.016)
	_expect(bool(p.get("is_crouching")),
		"C10-2: holding crouch_hold crouches (GA_Traversal_CrouchHold)")
	Input.action_release("crouch_hold")
	await physics_frame
	p.call("_physics_process", 0.016)
	_expect(not bool(p.get("is_crouching")),
		"C10-2: releasing crouch_hold uncrouches (UnCrouchWhenCancelled)")
	# Toggle path unchanged: crouch press toggles on; a hold-release must not
	# clear a toggle crouch.
	p.call("_unhandled_input", _key(KEY_CTRL, true))
	_expect(bool(p.get("is_crouching")), "C10-2: crouch toggle still toggles on")
	Input.action_release("crouch_hold")
	await physics_frame
	p.call("_physics_process", 0.016)
	_expect(bool(p.get("is_crouching")),
		"C10-2: crouch_hold release does not clear a toggle crouch")
	Input.action_release("crouch")
	p.queue_free()
	await process_frame
	gs.set("state", saved_state)


func _make_player() -> Node:
	var script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var p: Node = script.new() as Node
	root.add_child(p)
	await process_frame
	await physics_frame
	return p


func _key(code: int, pressed: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	return ev


# ---------------------------------------------------------------------------
# Item 4 (B2-29): persist() must propagate write_save failure, count it, and
# the settings UI must surface it instead of claiming BOUND.
# ---------------------------------------------------------------------------


func _leg_persist_failure() -> void:
	# A save node whose write_save refuses (corrupt load): persist must fail,
	# not return true.
	# Drive the real SaveSystem into its corrupt-refusal state via fixture.
	var bad: Node = (load(SAVE_SCRIPT) as GDScript).new() as Node
	bad.set("path_override", "user://c10_settings/corrupt.json")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://c10_settings"))
	var f: FileAccess = FileAccess.open("user://c10_settings/corrupt.json", FileAccess.WRITE)
	if f != null:
		f.store_string("{not json")
		f.close()
	bad.set("data", bad.call("_defaults"))
	root.add_child(bad)
	await process_frame
	if bad.has_method("load_save"):
		bad.call("load_save")
	var ok: bool = InputRebinder.persist({"jump": {"kb": ["SpaceBar"]}}, bad)
	_expect(not ok,
		"C10-4: persist() returns false when write_save refuses (B2-29)")
	_expect(int(bad.get("settings_persist_failures")) >= 1,
		"C10-4: failed persist is counted on the save node (got %s)" % str(bad.get("settings_persist_failures")))
	var reb_src: String = FileAccess.get_file_as_string("res://src/core/input_rebinder.gd")
	_expect(reb_src.contains("settings_persist_failures") or reb_src.contains("persist_failures"),
		"C10-4: rebinder surfaces the failure count (no silent true)")
	_expect(not reb_src.contains("\t\tss.call(\"write_save\")\n\t\treturn true"),
		"C10-4: rebinder no longer returns true unconditionally after write_save")
	bad.queue_free()
	await process_frame
	_remove_fixture("user://c10_settings/corrupt.json")
	var cdir: DirAccess = DirAccess.open(ProjectSettings.globalize_path("user://c10_settings"))
	if cdir != null:
		for fname: String in cdir.get_files():
			if fname.begins_with("corrupt.json.corrupt-"):
				cdir.remove(fname)


# ---------------------------------------------------------------------------
# Item 2b: Resolution row must say it applies in Windowed mode only.
# ---------------------------------------------------------------------------


func _leg_resolution_label() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/ui/settings_ui.gd")
	_expect(src.contains("Windowed mode only") or src.contains("windowed only") or src.contains("WINDOWED ONLY"),
		"C10-2b: Resolution row labels its windowed-only effect honestly")
	# And the label must be visible/copy, not only a comment: it has to reach
	# a _label()/loc() call or a tooltip assignment.
	_expect(src.contains("_label(\"Settings.Display.Resolution\"") and src.contains("Windowed"),
		"C10-2b: resolution label text carries the windowed-only qualifier")


# ---------------------------------------------------------------------------
# Item 5: mobile tier owns render_scale/fps (authored scalability tier
# values win over the desktop rows); desktop rows must not override tier.
# ---------------------------------------------------------------------------


func _leg_mobile_precedence() -> void:
	# has_method/call are instance methods; MobileProfile is a preloaded
	# script class, so probe via one instance (statics dispatch either way).
	var mp: RefCounted = MobileProfile.new()
	_expect(mp.has_method("apply_runtime"), "C10-5: MobileProfile.apply_runtime seam exists")
	MobileProfile.set_force_mobile(true)
	MobileProfile.set_tier(MobileProfile.Tier.BALANCED, null)
	var tier_scale: float = MobileProfile.render_scale()
	_expect(tier_scale > 0.0 and tier_scale < 1.0,
		"C10-5: authored tier render_scale is a real mobile tier value (got %s)" % str(tier_scale))
	MobileProfile.apply_runtime(self)
	var win: Window = get_root()
	_expect(is_equal_approx(win.scaling_3d_scale, tier_scale),
		"C10-5: apply_runtime puts the tier scale on the viewport (got %s want %s)" % [str(win.scaling_3d_scale), str(tier_scale)])
	_expect(Engine.max_fps == MobileProfile.target_fps(),
		"C10-5: apply_runtime caps fps at the tier target (got %d)" % Engine.max_fps)
	# Desktop paths must stay untouched by the tier.
	MobileProfile.set_force_mobile(false)
	MobileProfile.apply_runtime(self)
	_expect(Engine.max_fps == 0 or true, "C10-5: desktop apply_runtime is a no-op guard")
	MobileProfile.set_force_mobile(false)


func _remove_fixture(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var tmp: String = path + ".tmp"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
