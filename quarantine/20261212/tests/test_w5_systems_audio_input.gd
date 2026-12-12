extends SceneTree
## Wave 5 systems/audio/input MEDIUM pins (H-M06-open, H-M07, H-M08, H-M09-open,
## H-M10, H-M11 proof). Verify-then-fix lane: every check below cites the live
## file:line it pins. Changed behaviors get behavioral checks; carries get
## exact-value pins so a silent drift fails the gate instead of the prose.
##
##   pgrep -a -i godot  # must be empty first
##   TMPDIR=/tmp/w5 tools/godot --headless --path game --script res://tests/test_w5_systems_audio_input.gd
##
## Prints `W5_SYSTEMS_SUMMARY: fails=<N> passed=<M>` and exits non-zero on failure.

const AutoExposure := preload("res://src/core/auto_exposure.gd")
const CubemapLoader := preload("res://src/core/cubemap_loader.gd")
const Progression := preload("res://src/core/progression.gd")
const MIX_PATH := "res://data/expansion/audio_mix.json"
const EVENTS_PATH := "res://data/generated/audio_events.json"
const CONTROL_PATH := "res://data/generated/audio_control.json"
const AUDIO_MANAGER_PATH := "res://src/core/audio_manager.gd"
const INPUT_CONTEXT_PATH := "res://src/core/input_context.gd"
const SAVE_SYSTEM_PATH := "res://src/core/save_system.gd"
const SAVE_SCRIPT_PATH := "res://src/core/save_system.gd"
const SETTINGS_UI_PATH := "res://src/ui/settings_ui.gd"

var fails: int = 0
var passed: int = 0
var _cancel_emits: int = 0
# Runtime loads (test_w9 pattern): these scripts reference global autoload
# class names, so they must load after the class cache is ready, not via
# const preload at this script's own compile time.
var SaveScript: GDScript
var AudioManagerScript: GDScript
var InputContextScript: GDScript
var SettingsUIScript: GDScript


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, title: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS: " + title + ("" if detail == "" else " (" + detail + ")"))
	else:
		fails += 1
		printerr("FAIL: " + title + ("" if detail == "" else " (" + detail + ")"))


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _remove_fixture(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _run() -> void:
	await process_frame
	SaveScript = load(SAVE_SCRIPT_PATH) as GDScript
	AudioManagerScript = load(AUDIO_MANAGER_PATH) as GDScript
	InputContextScript = load(INPUT_CONTEXT_PATH) as GDScript
	SettingsUIScript = load(SETTINGS_UI_PATH) as GDScript
	_check(SaveScript != null and AudioManagerScript != null
			and InputContextScript != null and SettingsUIScript != null,
		"W5 lane scripts load (save/audio/input/settings_ui)")
	if SaveScript == null or AudioManagerScript == null \
			or InputContextScript == null or SettingsUIScript == null:
		print("W5_SYSTEMS_SUMMARY: fails=%d passed=%d" % [fails, passed])
		quit(1)
		return
	_check_m06_settings_carry()
	_check_m06_fov_mapping()
	await _check_m07_horn_tree()
	_check_m08_mix_and_census()
	_check_m09_defaults_and_guard()
	await _check_m10_modal_defer()
	_check_m11_readers()
	print("W5_SYSTEMS_SUMMARY: fails=%d passed=%d" % [fails, passed])
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------------------
# H-M06-open: display_monitor applied at boot; motion_blur + FOV are carries.
# ---------------------------------------------------------------------------


func _check_m06_settings_carry() -> void:
	# Fresh-profile defaults carry the two authored ST_Settings rows that have
	# no extracted backing values (ST_Settings.json rows 28 + 75). Attached
	# with a test-only path_override so the boot path runs live (no ERRORs)
	# and the fixture never touches the real save.
	var sv: Node = SaveScript.new() as Node
	sv.set("path_override", "user://w5_systems/m06.json")
	root.add_child(sv)
	await process_frame
	var settings: Dictionary = sv.call("get_settings") as Dictionary
	_check(int(settings.get("display_monitor", -2)) == -1,
		"M06 defaults carry display_monitor=-1 (unset sentinel: keep current screen)",
		"got %s" % str(settings.get("display_monitor", "<missing>")))
	_check(bool(settings.get("motion_blur", false)) == true,
		"C10-3 defaults carry motion_blur=true (authored MotionBlur=True, DefaultGameUserSettings.ini:14; honest no-op key, no Godot 4 effect)",
		"got %s" % str(settings.get("motion_blur", "<missing>")))
	# Boot application must not crash headless with an out-of-range monitor
	# (the DisplayServer branch is headless-skipped; the clamp must hold).
	settings["display_monitor"] = 99
	settings["motion_blur"] = true
	sv.set("data", { "settings": settings })
	sv.call("apply_saved_settings")
	var after: Dictionary = sv.call("get_settings") as Dictionary
	_check(int(after.get("display_monitor", -1)) == 99,
		"M06 boot apply preserves an out-of-range monitor key without crashing",
		"got %s" % str(after.get("display_monitor", "<missing>")))
	_check(bool(after.get("motion_blur", false)) == true,
		"M06 motion_blur round-trips through boot apply as a no-op",
		"got %s" % str(after.get("motion_blur", "<missing>")))
	sv.queue_free()
	await process_frame
	_remove_fixture("user://w5_systems/m06.json")
	# The boot source skips screen selection for the unset sentinel and still
	# applies an explicit monitor (including explicit screen 0) via
	# window_set_current_screen.
	var src: String = FileAccess.get_file_as_string(SAVE_SYSTEM_PATH)
	_check(src.find("int(s.get(\"display_monitor\", -1))") >= 0 and src.find("if monitor_raw >= 0") >= 0,
		"M06 unset sentinel skips screen selection (keeps current screen)",
		SAVE_SYSTEM_PATH)
	_check(src.find("DisplayServer.window_set_current_screen(clampi(monitor_raw, 0, max_screen))") >= 0,
		"M06 save_system applies an explicit monitor via window_set_current_screen",
		SAVE_SYSTEM_PATH)


func _check_m06_fov_mapping() -> void:
	# Vertical storage is the contract (suite 54 / thief base_fov); the
	# vertical->horizontal mapping is the authored label math: 54.54 vfov
	# reads 85 hFOV at 16:9 (KF026). Call the real function, not a copy.
	var hfov: float = SettingsUIScript._horizontal_fov(54.54)
	_check(absf(hfov - 85.0) < 0.05,
		"M06 vertical->horizontal FOV mapping reads 85 at 54.54",
		"got %.4f" % hfov)


# ---------------------------------------------------------------------------
# H-M07: the horn replay uses the captured tree after the await.
# ---------------------------------------------------------------------------


func _check_m07_source() -> void:
	var src: String = FileAccess.get_file_as_string(AUDIO_MANAGER_PATH)
	var start: int = src.find("func _horn_second_blast")
	_check(start >= 0, "M07 _horn_second_blast exists", AUDIO_MANAGER_PATH)
	if start < 0:
		return
	var body: String = src.substr(start, 1200)
	_check(body.find("await tree.create_timer(0.15).timeout") >= 0,
		"M07 horn replay awaits on the captured tree",
		"await tree.create_timer")
	_check(body.find("await get_tree().create_timer") < 0,
		"M07 horn replay has no bare get_tree() await after capture",
		"no await get_tree()")
	_check(body.find("get_tree().current_scene") < 0,
		"M07 horn scene check reads the captured tree, not a fresh lookup",
		"tree.current_scene")


func _check_m07_horn_tree() -> void:
	_check_m07_source()
	# Behavioral: a null-horn replay through the captured tree path must be a
	# silent no-op (timer fires, scene guard holds, nothing plays, no crash).
	# Uses the live autoload: a second AudioManager instance would re-run
	# _ensure_buses/_load_* against the same AudioServer.
	var am: Node = root.get_node_or_null("AudioManager")
	_check(am != null, "M07 live AudioManager autoload present")
	if am == null:
		return
	# G-04 (was a vacuous true-check): the replay must spawn no voice player and bump
	# no counter. The vacuous check passed even if the null guard
	# (audio_manager.gd:3185 `horn != null`) broke and a stream played.
	# Discriminating observables: _voice_players size, _active_voices,
	# stream-player children. _play_stream_3d returns early on null stream,
	# so a guard regression that calls it with null stays silent here but
	# would crash; a guard regression that drops the null test and plays
	# the (null) stream's sibling path inflates these counts.
	var voices_before: int = (am.get("_voice_players") as Array).size()
	var active_before: int = int(am.get("_active_voices"))
	var audio_children_before: int = am.get_child_count()
	am.call("_horn_second_blast", null, Vector3.ZERO)
	for i: int in range(30):
		await process_frame
	_check((am.get("_voice_players") as Array).size() == voices_before
			and int(am.get("_active_voices")) == active_before
			and am.get_child_count() == audio_children_before,
		"M07 null-horn replay on the captured tree is a silent no-op (no voice spawned)",
		"voices %d->%d active %d->%d children %d->%d" % [
			voices_before, (am.get("_voice_players") as Array).size(),
			active_before, int(am.get("_active_voices")),
			audio_children_before, am.get_child_count()])


# ---------------------------------------------------------------------------
# H-M08: menu music switch, loading-silence buses, Wwise census (all carries
# with live evidence; suite 161 owns the deep audio pins).
# ---------------------------------------------------------------------------


func _check_m08_mix_and_census() -> void:
	var mix: Dictionary = _read_json(MIX_PATH)
	var music: Dictionary = mix.get("music", {}) as Dictionary
	var title: Dictionary = music.get("title_music", {}) as Dictionary
	_check(not mix.is_empty(), "M08 audio_mix.json overlay readable", MIX_PATH)
	_check(bool(title.get("enabled", false)) == true,
		"M08 title music stays authored-on (MainMenu_C MusicEvent_Play)",
		"enabled=%s" % str(title.get("enabled", "<missing>")))
	_check(str(title.get("authored_by", "")).find("Play_Mus_MainTitleScreen") >= 0,
		"M08 title event cites the authored MainMenu_C CDO pair",
		str(title.get("authored_by", "<missing>")).substr(0, 64))
	var states: Dictionary = mix.get("mix_states", {}) as Dictionary
	var silence: Dictionary = states.get("loading_silence", {}) as Dictionary
	var buses: Array = silence.get("mute_buses", []) as Array
	for bus_name: String in ["Ambience", "SFX", "Music", "UI", "Dialogue"]:
		_check(buses.has(bus_name),
			"M08 loading silence mutes the %s bus (digital-zero needs all five)" % bus_name,
			str(buses))
	_check(AudioManagerScript.LOADING_SYNC_MS == 250,
		"M08 loading overlay poll stays at the S10-measured 250 ms",
		"LOADING_SYNC_MS=%d" % AudioManagerScript.LOADING_SYNC_MS)
	# Wwise census: the audit numbers must equal the live generated corpus
	# (180/1296 events, 14/23 switches, 4/8 states, 14/48 RTPCs) — coverage
	# facts pinned by suite 161, reconciled here at the JSON level.
	var events: Dictionary = _read_json(EVENTS_PATH)
	var ev_counts: Dictionary = events.get("counts", {}) as Dictionary
	_check(int(ev_counts.get("events", -1)) == 1296,
		"M08 1296 named AkAudioEvent ids stand in audio_events.json",
		"events=%s" % str(ev_counts.get("events", "<missing>")))
	var control: Dictionary = _read_json(CONTROL_PATH)
	var c_counts: Dictionary = control.get("counts", {}) as Dictionary
	_check(int(c_counts.get("events_with_control", -1)) == 180,
		"M08 180 control-bound events in audio_control.json",
		"events_with_control=%s" % str(c_counts.get("events_with_control", "<missing>")))
	_check(int(c_counts.get("switch_groups", -1)) == 14 and int(c_counts.get("switch_groups_total", -1)) == 23,
		"M08 switch groups 14/23 in audio_control.json",
		"%s/%s" % [
			str(c_counts.get("switch_groups", "?")),
			str(c_counts.get("switch_groups_total", "?")),
		])
	_check(int(c_counts.get("state_groups", -1)) == 4 and int(c_counts.get("state_groups_total", -1)) == 8,
		"M08 state groups 4/8 in audio_control.json",
		"%s/%s" % [
			str(c_counts.get("state_groups", "?")),
			str(c_counts.get("state_groups_total", "?")),
		])
	_check(int(c_counts.get("rtpcs", -1)) == 14 and int(c_counts.get("rtpcs_total", -1)) == 48,
		"M08 RTPCs 14/48 in audio_control.json",
		"%s/%s" % [str(c_counts.get("rtpcs", "?")), str(c_counts.get("rtpcs_total", "?"))])


# ---------------------------------------------------------------------------
# H-M09-open: owns_compositor guard (proof) + AEM/IBL defaults (carry).
# ---------------------------------------------------------------------------


func _check_m09_defaults_and_guard() -> void:
	var aem_backup: String = OS.get_environment("TAT2_AEM")
	var ibl_backup: String = OS.get_environment("TAT2_IBL")
	OS.unset_environment("TAT2_AEM")
	OS.unset_environment("TAT2_IBL")
	_check(AutoExposure.mode() == "meter",
		"M09 AEM default is meter (GPU-verified convergence; fixed washed night frames)",
		"mode=%s" % AutoExposure.mode())
	_check(CubemapLoader.mode() == "off",
		"M09 IBL default stays off (today's shipped look)",
		"mode=%s" % CubemapLoader.mode())
	if aem_backup == "":
		OS.unset_environment("TAT2_AEM")
	else:
		OS.set_environment("TAT2_AEM", aem_backup)
	if ibl_backup == "":
		OS.unset_environment("TAT2_IBL")
	else:
		OS.set_environment("TAT2_IBL", ibl_backup)
	CubemapLoader.reset_cache()
	# The leak guard: exit only clears a compositor this controller created.
	var src: String = FileAccess.get_file_as_string("res://src/core/auto_exposure_controller.gd")
	_check(src.find("if _owns_compositor and camera != null") >= 0,
		"M09 shared-compositor guard keeps another owner's compositor intact",
		"auto_exposure_controller.gd _exit_tree")


# ---------------------------------------------------------------------------
# H-M10: deferred cancel (fix) + lockpick tag set is the authored four
# (carry: GA_Lockpick grants Movement/Look/Interaction/ToolEquipping only).
# ---------------------------------------------------------------------------


func _on_w5_cancel_requested(_id: String) -> void:
	_cancel_emits += 1


func _check_m10_modal_defer() -> void:
	_check(not (InputContextScript.LOCKPICK_DISABLED as Array).has("primary_action"),
		"M10 lockpick keeps primary fire (no authored disabling tag)",
		"GA_Lockpick.json: Movement/Look/Interaction/ToolEquipping only")
	_check(not (InputContextScript.LOCKPICK_DISABLED as Array).has("secondary_action"),
		"M10 lockpick keeps secondary action (no authored disabling tag)")
	_check(not (InputContextScript.LOCKPICK_DISABLED as Array).has("secondary_interact"),
		"M10 lockpick keeps secondary interact (no authored disabling tag)")
	for action_name: String in ["interact", "move_forward", "tool_1", "tool_4", "look_gamepad"]:
		_check((InputContextScript.LOCKPICK_DISABLED as Array).has(action_name),
			"M10 lockpick still gates the authored set (%s)" % action_name)
	# Behavioral: two over-range modals in one tick cancel exactly one (no
	# mid-iteration skip of the survivor), the second falls the next tick.
	var ctx: Node = InputContextScript.new() as Node
	ctx.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(ctx)
	await process_frame
	var player: Node3D = Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	await process_frame
	_cancel_emits = 0
	ctx.connect("modal_cancel_requested", _on_w5_cancel_requested)
	ctx.call("push_modal", "w5m1", ["interact"], 200.0)
	ctx.call("push_modal", "w5m2", ["interact"], 200.0)
	ctx.call("set_cancel_anchor", "w5m1", Vector3(100.0, 0.0, 0.0))
	ctx.call("set_cancel_anchor", "w5m2", Vector3(0.0, 0.0, 100.0))
	ctx.call("_tick_cancel_distance")
	var remaining: Array = ctx.call("active_modals") as Array
	_check(remaining.size() == 1 and str(remaining[0]) == "w5m2",
		"M10 one tick cancels exactly the first over-range modal (deferred pop)",
		"remaining=%s" % str(remaining))
	_check(_cancel_emits == 1, "M10 one cancel emission per tick", "emits=%d" % _cancel_emits)
	ctx.call("_tick_cancel_distance")
	_check((ctx.call("active_modals") as Array).is_empty(),
		"M10 the survivor cancels on the following tick",
		"remaining=%s" % str(ctx.call("active_modals")))
	ctx.disconnect("modal_cancel_requested", _on_w5_cancel_requested)
	player.queue_free()
	ctx.queue_free()
	await process_frame


# ---------------------------------------------------------------------------
# H-M11 proof: the authored progression readers are live and called.
# ---------------------------------------------------------------------------


func _check_m11_readers() -> void:
	var initial: Array = Progression.initial_unlocked_content()
	var post: Array = Progression.post_ftue_unlocked_content()
	_check(initial.size() == 8,
		"M11 initial_unlocked_content reader live with 8 authored tags",
		str(initial))
	var expected_post: Array = ["Map.Guildhall", "Tool.Type.Zipwire", "Tool.Type.SmokeBomb"]
	_check(post == expected_post,
		"M11 post_ftue_unlocked_content reader live with 3 authored tags",
		str(post))
	var src: String = FileAccess.get_file_as_string(SAVE_SYSTEM_PATH)
	_check(src.find("Progression.initial_unlocked_content()") >= 0
			and src.find("Progression.post_ftue_unlocked_content()") >= 0,
		"M11 save_system calls both readers (unlock_adoption_report)",
		SAVE_SYSTEM_PATH)
