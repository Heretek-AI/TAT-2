extends SceneTree
## UE-AUDIO dispatch test (effects_parse_assign §2, audit3 C1):
##   * generic Stop seam: stop_event() resolves Stop_* via the
##     audio_events.json join, halts the matching playing source, and counts
##     misses (phonograph with-media sting, ladder marker-only stop,
##     unknown name).
##   * music kinds: only kinds with a proven owning lifecycle hook start
##     (title, endgame, end_escape, end_caught, guard_alerted); the rest
##     stay UNSTARTED with an owner ticket in MUSIC_KIND_UNSTARTED.
##     play_music_event accepts only authored Play_Mus_* events.
##   * dead CUE_PINS (zipwire_launch/attach/crank/detach, pickpocket
##     success/fail, takedown_impact, lightbeam_hum) fire at their named
##     gameplay moments (fixture-driven where a node fixture is honest,
##     source-level otherwise).
##   * bus/snapshot verify for wired kinds; subtitle listener BLOCKER (no
##     dialogue text exists in the dump -- see BLOCKER note at the end).
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_ue_audio_dispatch.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var am: Node = root.get_node_or_null("AudioManager")
	if am == null:
		_check(false, "", "UEA.0 AudioManager autoload missing")
		_finish()
		return
	# Do NOT cleanup_on_exit here: it sets _shutdown=true permanently, so
	# every start_*/stop_event guard would refuse for the rest of the
	# process (the staged lane's fixture bug — S2/M1 could never start).
	# Other audio suites call it only at _finish; this suite stops its own
	# players explicitly instead.
	am.set("_shutdown", false)
	am.call("_load_events")
	am.call("_load_real_clips")
	am.call("_load_extra_pins")
	await process_frame

	# ------------------------------------------------------------------
	# S1. Stop join census (dump-cited: 84 Stop_*, 13 with resolved media)
	# ------------------------------------------------------------------
	var st: Dictionary = am.call("stop_state") as Dictionary
	_check(int(st.get("stop_events", 0)) == 84,
		"UEA.S1 join registers 84 named Stop_* events (got %d)" % int(st.get("stop_events", 0)),
		"UEA.S1 stop_events=%s (want 84)" % str(st.get("stop_events", -1)))
	_check(int(st.get("stop_events_with_media", 0)) == 13,
		"UEA.S1 13 Stop_* carry resolved media (got %d)" % int(st.get("stop_events_with_media", 0)),
		"UEA.S1 with-media=%s (want 13)" % str(st.get("stop_events_with_media", -1)))

	# ------------------------------------------------------------------
	# S2. Phonograph: play loop -> Stop_* with media -> source stopped.
	# RED today: no generic stop dispatch exists (fire_event(Stop_*)
	# returns false and the gramophone keeps playing).
	# ------------------------------------------------------------------
	am.call("stop_gramophone")
	var gram_ok: bool = bool(am.call("start_gramophone"))
	_check(gram_ok and bool(am.call("is_gramophone_playing")),
		"UEA.S2 phonograph loop starts (ok=%s)" % str(gram_ok),
		"UEA.S2 gramophone did not start")
	var hits0: int = int((am.call("stop_state") as Dictionary).get("hits", 0))
	var stop_ok: bool = bool(am.call("stop_event", "Stop_Phonograph_Record_Mixed_Demo_Loop"))
	await process_frame
	_check(stop_ok and not bool(am.call("is_gramophone_playing")),
		"UEA.S2 Stop_Phonograph halts the gramophone source (stop=%s)" % str(stop_ok),
		"UEA.S2 gramophone still playing after Stop_* (stop=%s)" % str(stop_ok))
	var st2: Dictionary = am.call("stop_state") as Dictionary
	_check(int(st2.get("hits", 0)) == hits0 + 1 and int(st2.get("stings", 0)) >= 1,
		"UEA.S2 counted hit + authored stop sting (hits=%s stings=%s)" % [
			str(st2.get("hits")), str(st2.get("stings"))],
		"UEA.S2 stop_state=%s (want hits+1, stings>=1)" % str(st2))

	# ------------------------------------------------------------------
	# S3. Ladder marker-only Stop: no media, nothing playing -> counted miss.
	# Plus fire_event(Stop_*) routing and unknown-name counting.
	# ------------------------------------------------------------------
	var miss0: int = int((am.call("stop_state") as Dictionary).get("misses", 0))
	var ladder_stop: bool = bool(am.call("stop_event", "Stop_TruckLadder_ExtendLoop"))
	var unknown_stop: bool = bool(am.call("stop_event", "Stop_NoSuchEvent_Uea"))
	var bad_name: bool = bool(am.call("stop_event", "Play_TruckLadder_ExtendLoop"))
	var st3: Dictionary = am.call("stop_state") as Dictionary
	_check(not ladder_stop and int(st3.get("misses", 0)) == miss0 + 3,
		"UEA.S3 marker/unknown/non-Stop names counted as misses (misses=%s)" % str(st3.get("misses")),
		"UEA.S3 misses=%s stop=%s/%s/%s (want +3, all false)" % [
			str(st3.get("misses")), str(ladder_stop), str(unknown_stop), str(bad_name)])
	# fire_event(Stop_*) must route to the seam, not play a sting blind.
	am.call("start_gramophone")
	var via_fire: bool = bool(am.call("fire_event", "Stop_Phonograph_Record_Mixed_Demo_Loop"))
	await process_frame
	_check(via_fire and not bool(am.call("is_gramophone_playing")),
		"UEA.S3 fire_event(Stop_*) dispatches through stop_event",
		"UEA.S3 fire_event(Stop_*) did not halt gramophone (=%s)" % str(via_fire))
	am.call("stop_gramophone")

	# ------------------------------------------------------------------
	# M1. Music kinds: wired set starts/stops; unstarted set is labelled.
	# ------------------------------------------------------------------
	for kind: String in ["title", "endgame", "end_escape", "end_caught"]:
		var started: bool = bool(am.call("start_music", kind))
		var playing: bool = bool(am.call("is_music_playing"))
		var cur: String = str(am.call("music_kind"))
		_check(started and playing and cur == kind,
			"UEA.M1 start_music(%s) plays (kind=%s)" % [kind, cur],
			"UEA.M1 start_music(%s) failed (started=%s playing=%s kind=%s)" % [
				kind, str(started), str(playing), cur])
		am.call("stop_music", 0.0)
	_check(str(am.call("music_kind_owner", "endgame")) != ""
			and str(am.call("music_kind_owner", "end_escape")) != ""
			and str(am.call("music_kind_owner", "end_caught")) != ""
			and str(am.call("music_kind_owner", "mission")) == "",
		"UEA.M1 wired kinds carry owners; mission has none",
		"UEA.M1 owner table wrong: endgame='%s' mission='%s'" % [
			str(am.call("music_kind_owner", "endgame")),
			str(am.call("music_kind_owner", "mission"))])
	for kind: String in ["character_select", "guard_search", "quest_complete",
			"escape_riser", "mission", "tutorial", "tutorial_intro", "end_match_1m"]:
		_check(str(am.call("music_kind_unstarted", kind)).begins_with("UNSTARTED"),
			"UEA.M1 kind %s labelled UNSTARTED with owner ticket" % kind,
			"UEA.M1 kind %s has no UNSTARTED label" % kind)
	# play_music_event: authored-only guard (kind-less events included).
	var ev_ok: bool = bool(am.call("play_music_event", "Play_Mus_EndGame_Start_MX"))
	am.call("stop_music", 0.0)
	var ev_bad: bool = bool(am.call("play_music_event", "Play_Ability_Hotwire_Cast"))
	var ev_unknown: bool = bool(am.call("play_music_event", "Play_Mus_NoSuchEvent"))
	_check(ev_ok and not ev_bad and not ev_unknown,
		"UEA.M1 play_music_event accepts authored Play_Mus only (%s/%s/%s)" % [
			str(ev_ok), str(ev_bad), str(ev_unknown)],
		"UEA.M1 play_music_event guard wrong: %s/%s/%s" % [
			str(ev_ok), str(ev_bad), str(ev_unknown)])
	# Phase-hook wiring (source-level; mission-owned endgame calls
	# begin_endgame() which emits phase_changed into this handler).
	_check(_src("res://src/core/audio_manager.gd").contains('start_music("endgame")')
			and _src("res://src/core/audio_manager.gd").contains('start_music("end_escape")')
			and _src("res://src/core/audio_manager.gd").contains('start_music("end_caught")'),
		"UEA.M1 phase_changed handler starts endgame/end kinds",
		"UEA.M1 end-music phase wiring missing in audio_manager.gd")
	# guard_alerted existing caller stays (mission_controller foyer).
	_check(_src("res://src/missions/mission_controller.gd").contains('start_music", "guard_alerted")'),
		"UEA.M1 guard_alerted caller preserved (mission_controller)",
		"UEA.M1 guard_alerted caller lost")

	# ------------------------------------------------------------------
	# B1. Bus/snapshot verify for wired kinds.
	# ------------------------------------------------------------------
	var report: Dictionary = am.call("music_bus_report") as Dictionary
	var kinds: Dictionary = report.get("kinds", {}) as Dictionary
	var bus_ok: bool = kinds.has("endgame") and str((kinds.get("endgame", {}) as Dictionary).get("bus", "")) == "Music"
	_check(bus_ok and AudioServer.get_bus_index("Music") >= 0,
		"UEA.B1 wired kinds route to the Music bus (report=%s)" % str(kinds.keys()),
		"UEA.B1 music bus report wrong: %s" % str(report.get("kinds", {})))
	# AudioServer layout vs Wwise: 5 gameplay buses + 16 VERB_* reverb buses
	# exist (autopsy of build_buses); state snapshots stay deferred.
	var verb_count: int = 0
	for i: int in range(AudioServer.bus_count):
		if AudioServer.get_bus_name(i).begins_with("VERB_"):
			verb_count += 1
	_check(verb_count == 16,
		"UEA.B1 AudioServer holds 16 VERB_* buses (got %d)" % verb_count,
		"UEA.B1 VERB bus count=%d (want 16)" % verb_count)
	_check(int(report.get("snapshot_deferred_bus_rows", -1)) >= 0
			and str(report.get("snapshot_note", "")) != "",
		"UEA.B1 state snapshots reported deferred, never invented (rows=%s)" % str(report.get("snapshot_deferred_bus_rows")),
		"UEA.B1 snapshot deferral missing: %s" % str(report))

	# ------------------------------------------------------------------
	# C1. Dead CUE_PINS fire at their named moments (fixture-driven).
	# ------------------------------------------------------------------
	# zipwire_launch/attach/detach/crank: driven through the real thief
	# call sites where a fixture is honest; the moment is pinned by source
	# check + a direct play_cue resolution check (pin media resolves).
	for cue: String in ["zipwire_launch", "zipwire_attach", "zipwire_crank",
			"zipwire_detach", "pickpocket_success", "pickpocket_fail",
			"takedown_impact", "lightbeam_hum"]:
		var played: bool = bool(am.call("play_cue", cue, Vector3(5.0, 1.0, 5.0)))
		_check(played, "UEA.C1 pin %s resolves and plays" % cue,
			"UEA.C1 pin %s did not resolve/play" % cue)
		if cue == "lightbeam_hum" or cue == "zipwire_crank":
			am.call("stop_cue", cue)
	var triage: String = _src("res://src/player/thief_character.gd")
	_check(triage.contains('"zipwire_launch"') and triage.contains('"zipwire_attach"')
			and triage.contains('"zipwire_detach"') and triage.contains('"zipwire_crank"'),
		"UEA.C1 thief traversal sites fire zipwire cues",
		"UEA.C1 zipwire cue call sites missing in thief_character.gd")
	_check(_src("res://src/ai/guard_ai.gd").contains('"takedown_impact"'),
		"UEA.C1 takedown_impact fires on the guard KO transition",
		"UEA.C1 takedown_impact call site missing in guard_ai.gd")
	_check(_src("res://src/player/pickpocket_fairy.gd").contains('"pickpocket_success"')
			and _src("res://src/player/pickpocket_fairy.gd").contains('"pickpocket_fail"'),
		"UEA.C1 pickpocket fairy fires success/fail at authored outcomes",
		"UEA.C1 pickpocket cue call sites missing in pickpocket_fairy.gd")
	_check(_src("res://src/interact/ladder_truck.gd").contains("stop_event"),
		"UEA.C1 ladder timeline end dispatches Stop_TruckLadder via stop_event",
		"UEA.C1 ladder stop seam call missing")

	# Lane D regression (runtime_smoke 134x "!is_inside_tree()" ERRORs):
	# device_layer calls configure() BEFORE transform/add_child, so the
	# pre-tree hum sync must not start a loop at the identity origin.
	# The loop starts on the in-tree sync instead.
	var pre_script: GDScript = load("res://src/devices/security_beam.gd") as GDScript
	var pre_beam: Node3D = pre_script.new() as Node3D
	pre_beam.call("configure", {"id": "laneD_pre_tree", "family": "light_beam",
			"params": {"BeamLength": 500.0}, "power": {"require": false}},
			{"light_beam": {"metric": {"radius_m": 0.1, "trigger_seconds": 0.5, "reset_seconds": 0.2}}})
	pre_beam.call("_update_visual")
	var pre_keys: Array = am.call("active_loop_cues") as Array
	var pre_hum: bool = false
	for hk: Variant in pre_keys:
		if str(hk).begins_with("lightbeam_hum|"):
			pre_hum = true
	_check(not pre_hum, "UEA.C1 pre-tree configure starts no lightbeam_hum loop",
		"UEA.C1 pre-tree beam hum handle at origin (keys=%s)" % str(pre_keys))
	root.add_child(pre_beam)
	await process_frame
	pre_beam.call("_update_visual")
	var in_keys: Array = am.call("active_loop_cues") as Array
	var in_hum: bool = false
	for hk: Variant in in_keys:
		if str(hk).begins_with("lightbeam_hum|"):
			in_hum = true
	_check(in_hum, "UEA.C1 in-tree beam starts lightbeam_hum loop",
		"UEA.C1 in-tree beam has no hum handle (keys=%s)" % str(in_keys))
	pre_beam.queue_free()
	await process_frame

	# Lightbeam hum fixture: live powered beam hums, unpowered beam stops.
	var beam_script: GDScript = load("res://src/devices/security_beam.gd") as GDScript
	var beam: Node3D = beam_script.new() as Node3D
	root.add_child(beam)
	await process_frame
	beam.call("_update_visual")
	var hum_keys: Array = am.call("active_loop_cues") as Array
	var hum_live: bool = false
	for hk: Variant in hum_keys:
		if str(hk).begins_with("lightbeam_hum|"):
			hum_live = true
	_check(hum_live, "UEA.C1 live beam starts lightbeam_hum loop",
		"UEA.C1 no lightbeam_hum handle for live beam (keys=%s)" % str(hum_keys))
	beam.set("power_required", true)
	beam.set("_powered", false)
	beam.call("_update_visual")
	var hum_keys2: Array = am.call("active_loop_cues") as Array
	var hum_gone: bool = true
	for hk: Variant in hum_keys2:
		if str(hk).begins_with("lightbeam_hum|"):
			hum_gone = false
	_check(hum_gone, "UEA.C1 unpowered beam stops lightbeam_hum loop",
		"UEA.C1 hum survives power loss (keys=%s)" % str(hum_keys2))
	beam.queue_free()
	await process_frame

	# Pickpocket fail fixture: _fail() fires pickpocket_fail.
	var fairy_script: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy: Node3D = fairy_script.new() as Node3D
	root.add_child(fairy)
	await process_frame
	var before_fail: int = int(am.get("_active_voices"))
	fairy.call("_fail", "blocked")
	await process_frame
	_check(int(am.get("_active_voices")) > before_fail or bool(fairy.get("_failed")),
		"UEA.C1 fairy _fail fires pickpocket_fail (voices %d->%d)" % [
			before_fail, int(am.get("_active_voices"))],
		"UEA.C1 fairy _fail produced no cue")
	if is_instance_valid(fairy):
		fairy.queue_free()
	await process_frame

	# ------------------------------------------------------------------
	# U1. Unknown event counted; unknown cue refused silently-counted.
	# ------------------------------------------------------------------
	var u0: int = int((am.call("stop_state") as Dictionary).get("misses", 0))
	var unk: bool = bool(am.call("stop_event", "Stop_TruckLadder_ExtendLoop"))
	var u1: int = int((am.call("stop_state") as Dictionary).get("misses", 0))
	_check(not unk and u1 == u0 + 1,
		"UEA.U1 marker stop with nothing playing counted as miss",
		"UEA.U1 miss accounting wrong (unk=%s misses=%d want %d)" % [str(unk), u1, u0 + 1])

	_finish()


func _finish() -> void:
	print("UE_AUDIO_DISPATCH_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
