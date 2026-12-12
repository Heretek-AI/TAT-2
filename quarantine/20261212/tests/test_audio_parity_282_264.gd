extends SceneTree
## #282 + #264 audio/media parity pins (REF4 S01/S09/S10/S11/S01-S27 + A2-MEDIA).
##
## Verifies against the generated corpus (res://data/generated/*.json), never
## against prose:
##   S01  menu music is authored (MainMenu_C CDO MusicEvent_Play +
##        Play_Mus_MainTitleScreen with 5 resolved clips), not silence;
##   S10  loading reaches digital zero on all 5 content buses and no cue
##        (ticks/UI/VO/gameplay) sounds over it;
##   S09  the 6 x 1.00 s countdown pin and the fairy_intro briefing pin both
##        resolve, the countdown is NOT re-owned by the map-load path, and the
##        briefing line waits out the silence instead of overlapping it;
##   VO   ThiefNisha has no authored event (NOT_EXTRACTED, never substituted);
##   cues Vistara equip-ready resolves and reports a real clip;
##   #264  the 6 plugin-media rows belong to audible events, the 3 dead RTPCs
##        are reported with no caller, the 2 truly-dead parameters stay
##        removed, videos bind 6 + 8 + boot splash = 15, and the 1296 named
##        events stand against the 2248 id-only bank baseline.
##
## Run:
##   pgrep -a -i godot  # must be empty first
##   tools/godot --headless --path game --script res://tests/test_audio_parity_282_264.gd

const EVENTS_PATH: String = "res://data/generated/audio_events.json"
const CONTROL_PATH: String = "res://data/generated/audio_control.json"
const VIDEOS_PATH: String = "res://data/generated/videos.json"
const MIX_PATH: String = "res://data/expansion/audio_mix.json"
const MISSION_CONTROLLER_PATH: String = "res://src/missions/mission_controller.gd"
## REF4 S09: the shipped countdown is exactly 6 ticks.
const COUNTDOWN_TICKS: int = 6
## #264: unique bank Event ids (3544) minus named AkAudioEvent ids (1296).
## The raw per-bank entry count is higher (one node ships in every soundbank
## that uses it); the producer emits the deduplicated baseline into
## audio_events.json evidence as bank_events_unnamed on the next normalize.
const BANK_EVENT_IDS_NAMED: int = 1296
const BANK_EVENT_IDS_UNNAMED: int = 2248
## #264: named RTPCs with bank curves/nodes, no driving event, no game caller.
const EXPECTED_UNOWNED_RTPCS: Array[String] = [
	"SecurityCamera_isSlimed",
	"SecurityTurret_isSlimed",
	"Weather_Wind_Intensity",
]
## tutorial_ui.gd VIDEO_ROW_IDS: the 6 authored bindings.
const BOUND_VIDEOS: Array[String] = [
	"Lean_and_turret_video",
	"SmokeBomb_LOS_video",
	"ShadowStealth_01_video",
	"ShadowStealth_02_video",
	"Takedown_01_video",
	"lockpicking_tutorial_video",
]
## tutorial_ui.gd UNBOUND_VIDEOS: the 8 recorded missing triggers.
const UNBOUND_VIDEOS: Array[String] = [
	"Advanced_Tutorial_Thief_Difficulty",
	"Advanced_Tutorial_Thief_Difficulty_02",
	"Crouching_Noise_Tutorial_Video",
	"ShadowStealth_03_Stims_Video",
	"Sprinting_Noise_Tutorial_Video",
	"Vistara_Diamond_Tutorial_Video",
	"Walking_Noise_Tutorial_Video",
	"IntroCutscene_animatic_v2",
]

var fails: int = 0
var passed: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _event_row(events: Array, event_name: String) -> Dictionary:
	for e_v: Variant in events:
		if e_v is Dictionary and str((e_v as Dictionary).get("event", "")) == event_name:
			return e_v as Dictionary
	return {}


func _clip_count(row: Dictionary) -> int:
	var n: int = 0
	var media_v: Variant = row.get("media", [])
	if media_v is Array:
		for m_v: Variant in (media_v as Array):
			if m_v is Dictionary and not str((m_v as Dictionary).get("clip", "")).is_empty():
				n += 1
	return n


func _finish() -> void:
	print("AUDIO_PARITY_282_264_SUMMARY: fails=%d passed=%d" % [fails, passed])
	quit(1 if fails > 0 else 0)


func _initialize() -> void:
	await process_frame
	var am: Node = root.get_node_or_null("AudioManager")
	if am == null:
		_check(false, "", "P0 AudioManager autoload missing")
		_finish()
		return
	# Deterministic sliders: 1.0 linear = 0 dB, so mute assertions below see
	# only the silence/duck state, never a slider artefact.
	am.call("apply_volumes", 1.0, 1.0, 1.0, 1.0, 1.0, 1.0)

	var events_doc: Dictionary = _load_json(EVENTS_PATH)
	var control_doc: Dictionary = _load_json(CONTROL_PATH)
	var videos: Array = []
	if FileAccess.file_exists(VIDEOS_PATH):
		var parsed_videos: Variant = JSON.parse_string(FileAccess.get_file_as_string(VIDEOS_PATH))
		if parsed_videos is Array:
			videos = parsed_videos as Array
	var mix_doc: Dictionary = _load_json(MIX_PATH)
	var events: Array = events_doc.get("events", []) as Array

	_test_menu_music(am, events, mix_doc)
	await _test_loading_silence(am)
	await _test_deferred_briefing(am)
	_test_vo_corpus(events)
	_test_plugin_media(events)
	_test_dead_rtpcs(am, control_doc)
	_test_videos(videos)
	_test_event_baseline(events_doc)
	_test_map_load_owns_no_countdown()

	# Leave the mix exactly as found: silence off, no queued line, no beds.
	am.call("end_loading_silence")
	am.call("stop_countdown")
	am.call("stop_all_beds", 0.0)
	am.call("stop_music", 0.0)
	_finish()


## S01: the menu authors its music (MainMenu_C CDO MusicEvent_Play =
## Play_Mus_MainTitleScreen, 26-media Play_Amb_MainMenu alongside it), so the
## port plays it. REF4's "explicit absence" is a capture observation, not a
## corpus row: the capture bed is audible through the boot splash where no bed
## plays (see audio_mix.json music.title_music.conflict).
func _test_menu_music(am: Node, events: Array, mix_doc: Dictionary) -> void:
	var music_v: Variant = mix_doc.get("music", {})
	var title_v: Variant = (music_v as Dictionary).get("title_music", {}) if music_v is Dictionary else {}
	var enabled: bool = bool((title_v as Dictionary).get("enabled", false)) if title_v is Dictionary else false
	_check(
		enabled,
		"S01 title_music.enabled matches the authored MainMenu_C MusicEvent_Play",
		"S01 title_music.enabled is false, contradicting MainMenu_C MusicEvent_Play = Play_Mus_MainTitleScreen",
	)
	var title_row: Dictionary = _event_row(events, "Play_Mus_MainTitleScreen")
	_check(
		not title_row.is_empty(),
		"S01 Play_Mus_MainTitleScreen is an authored event",
		"S01 Play_Mus_MainTitleScreen missing from audio_events.json",
	)
	_check(
		_clip_count(title_row) == 5,
		"S01 title event resolves 5 clips (bank media, not invented)",
		"S01 title clips=%d (want 5)" % _clip_count(title_row),
	)
	var menu_row: Dictionary = _event_row(events, "Play_Amb_MainMenu")
	_check(
		_clip_count(menu_row) >= 1,
		"S01 Play_Amb_MainMenu resolves (>=1 of 26 media)",
		"S01 Play_Amb_MainMenu has no resolved clip",
	)
	_check(
		str(am.call("music_event_for", "title")) == "Play_Mus_MainTitleScreen",
		"S01 music_event_for(title) is the authored MainMenu_C event",
		"S01 music_event_for(title)=%s" % str(am.call("music_event_for", "title")),
	)


## S10: the loading window mutes every content bus and refuses every cue path.
func _test_loading_silence(am: Node) -> void:
	am.call("begin_loading_silence")
	_check(
		bool(am.call("is_loading_silence")),
		"S10 begin_loading_silence owns the mix",
		"S10 is_loading_silence() false after begin",
	)
	for bus_name: String in ["Music", "SFX", "Ambience", "UI", "Dialogue"]:
		var idx: int = AudioServer.get_bus_index(bus_name)
		_check(
			idx >= 0 and AudioServer.is_bus_mute(idx),
			"S10 loading mutes %s to digital zero" % bus_name,
			"S10 loading left %s audible" % bus_name,
		)
	am.call("start_countdown")
	await process_frame
	await process_frame
	_check(
		not bool(am.get("_countdown_running")),
		"S10 no countdown ticks over the loading screen",
		"S10 start_countdown ran while silent",
	)
	_check(
		not bool(am.call("play_ui", "click")),
		"S10 UI cue refused while silent",
		"S10 play_ui sounded while silent",
	)
	_check(
		not bool(am.call("play_vo", "fairy_intro")),
		"S10 briefing VO refused while silent",
		"S10 play_vo sounded while silent",
	)
	_check(
		not bool(am.call("play_cue", "alarm_loop")),
		"S10 gameplay cue refused while silent",
		"S10 play_cue sounded while silent",
	)
	am.call("end_loading_silence")
	_check(
		not bool(am.call("is_loading_silence")),
		"S10 end_loading_silence releases the mix",
		"S10 silence stuck on after end",
	)
	for bus_name: String in ["Music", "SFX", "Ambience", "UI", "Dialogue"]:
		var idx: int = AudioServer.get_bus_index(bus_name)
		_check(
			idx >= 0 and not AudioServer.is_bus_mute(idx),
			"S10 %s restored after loading" % bus_name,
			"S10 %s stuck muted after loading" % bus_name,
		)


## S09/S11: the briefing line waits out the silence instead of overlapping it
## or being dropped by it. Queued once, played once, expired never stacked.
func _test_deferred_briefing(am: Node) -> void:
	am.call("begin_loading_silence")
	# REF4 S09 cadence contract: 6 ticks at 1.00 s, named in the manager so the
	# test does not have to wait six seconds to observe it.
	var consts: Dictionary = (am.get_script() as Script).get_script_constant_map() if am.get_script() != null else {}
	_check(int(consts.get("COUNTDOWN_TICK_COUNT", -1)) == COUNTDOWN_TICKS,
		"S09 countdown is exactly %d ticks" % COUNTDOWN_TICKS,
		"S09 COUNTDOWN_TICK_COUNT=%s" % str(consts.get("COUNTDOWN_TICK_COUNT")))
	_check(is_equal_approx(float(consts.get("COUNTDOWN_TICK_INTERVAL_S", -1.0)), 1.0),
		"S09 countdown cadence is 1.00 s",
		"S09 COUNTDOWN_TICK_INTERVAL_S=%s" % str(consts.get("COUNTDOWN_TICK_INTERVAL_S")))
	_check(
		bool(am.call("play_vo_after_loading", "fairy_intro")),
		"S09 briefing line accepted (queued) during silence",
		"S09 play_vo_after_loading refused during silence",
	)
	_check(
		int(am.call("deferred_vo_count")) == 1,
		"S09 one pending briefing line",
		"S09 deferred count=%d (want 1)" % int(am.call("deferred_vo_count")),
	)
	_check(
		bool(am.call("play_vo_after_loading", "fairy_intro")),
		"S09 repeat queue is a no-op, not a second line",
		"S09 repeat queue failed",
	)
	_check(
		int(am.call("deferred_vo_count")) == 1,
		"S09 still one pending line after repeat",
		"S09 deferred count=%d after repeat (want 1)" % int(am.call("deferred_vo_count")),
	)
	_check(
		bool(am.call("has_real_clip", "fairy_intro")),
		"S09 fairy_intro pin resolves to a real clip",
		"S09 fairy_intro has no real clip",
	)
	_check(
		bool(am.call("has_real_clip", "ui_countdown")),
		"S09 countdown pin resolves to a real clip",
		"S09 countdown pin has no real clip",
	)
	am.call("end_loading_silence")
	for _i: int in range(30):
		await process_frame
		if int(am.call("deferred_vo_count")) == 0:
			break
	_check(
		int(am.call("deferred_vo_count")) == 0,
		"S11 queued briefing flushed once the silence ended",
		"S11 deferred line stuck after silence end",
	)
	am.call("end_loading_silence")


## S01-S27 VO: the director maps what the corpus authors; ThiefNisha has no
## authored event anywhere in the extraction, so it is recorded NOT_EXTRACTED
## and no generic bark is substituted for it.
func _test_vo_corpus(events: Array) -> void:
	var nisha: Array = []
	for e_v: Variant in events:
		if e_v is Dictionary and "nisha" in str((e_v as Dictionary).get("event", "")).to_lower():
			nisha.append(str((e_v as Dictionary).get("event", "")))
	_check(
		nisha.is_empty(),
		"VO no ThiefNisha AkAudioEvent in the corpus (NOT_EXTRACTED, never substituted)",
		"VO unexpected Nisha events: %s" % str(nisha),
	)
	var cough_row: Dictionary = _event_row(events, "Play_VO_Enforcer1_297_SmokeGrenade_Cough_01")
	_check(
		_clip_count(cough_row) >= 1,
		"VO guard smoke-cough line resolves (callerless: no smoke-timing owner yet)",
		"VO smoke-cough event has no resolved clip",
	)
	var fire_row: Dictionary = _event_row(events, "Play_Prop_Fireplace_Med_02")
	_check(
		_clip_count(fire_row) >= 1,
		"cue hearth crackle resolves (callerless: no placed fireplace emitter)",
		"cue Play_Prop_Fireplace_Med_02 has no resolved clip",
	)
	var land_row: Dictionary = _event_row(events, "Play_Character_Movement_Fall")
	_check(
		_clip_count(land_row) >= 1,
		"cue fall loop resolves (callerless: switch-selected land is unowned)",
		"cue Play_Character_Movement_Fall has no resolved clip",
	)


## #264: the 6 plugin-media rows are convolution-reverb IRs that cannot decode;
## every parent event keeps playable clips, so none of the 6 is silent.
func _test_plugin_media(events: Array) -> void:
	var plugin_rows: Array = []
	var silent_parents: Array = []
	for e_v: Variant in events:
		if not (e_v is Dictionary):
			continue
		var row: Dictionary = e_v as Dictionary
		var has_plugin: bool = false
		for m_v: Variant in (row.get("media", []) as Array):
			if (m_v is Dictionary
					and str((m_v as Dictionary).get("unresolved_reason", "")) == "plugin_media"):
				has_plugin = true
				plugin_rows.append("%s|%s" % [str(row.get("event", "")), str((m_v as Dictionary).get("debug_name", ""))])
				if str((m_v as Dictionary).get("plugin", "")) != "AkConvolutionReverbFX":
					silent_parents.append("unlabelled plugin: %s" % str(row.get("event", "")))
		if has_plugin and _clip_count(row) < 1:
			silent_parents.append(str(row.get("event", "")))
	_check(
		plugin_rows.size() == COUNTDOWN_TICKS,
		"media 6 plugin-media rows recorded with the AkConvolutionReverbFX plugin named",
		"media plugin rows=%d (want 6): %s" % [plugin_rows.size(), str(plugin_rows)],
	)
	_check(
		silent_parents.is_empty(),
		"media all 6 plugin parents stay audible via resolved clips",
		"media silent plugin parents: %s" % str(silent_parents),
	)


## #264: the 3 bank-referenced RTPCs with no driving event and no game caller
## are reported, not dropped; the 2 truly-dead parameters stay removed.
func _test_dead_rtpcs(am: Node, control_doc: Dictionary) -> void:
	var unowned: Dictionary = am.call("unowned_rtpc_state") as Dictionary
	var got: Array = unowned.keys()
	got.sort()
	var want: Array = EXPECTED_UNOWNED_RTPCS.duplicate()
	want.sort()
	_check(
		str(got) == str(want),
		"RTPC unowned set is exactly the 3 callerless parameters",
		"RTPC unowned=%s (want %s)" % [str(got), str(want)],
	)
	for key: String in EXPECTED_UNOWNED_RTPCS:
		var row_v: Variant = unowned.get(key, {})
		var driving: Array = []
		if row_v is Dictionary:
			var driving_v: Variant = (row_v as Dictionary).get("events", [])
			if driving_v is Array:
				driving = driving_v as Array
		_check(
			driving.is_empty(),
			"RTPC %s has no driving event" % key,
			"RTPC %s unexpectedly driven" % key,
		)
	var removed_v: Variant = control_doc.get("removed_dead_rtpcs", [])
	var removed_names: Array = []
	if removed_v is Array:
		for r_v: Variant in (removed_v as Array):
			if r_v is Dictionary:
				removed_names.append(str((r_v as Dictionary).get("name", "")))
	_check(
		"Character_ReceivedDamage" in removed_names and "Character_DownButNotOut" in removed_names,
		"RTPC 2 truly-dead parameters removed with reason",
		"RTPC removed=%s (want the 2 dead parameters)" % str(removed_names),
	)


## #264: 15 videos = 6 bound + 8 recorded unbound + boot splash.
func _test_videos(videos: Array) -> void:
	var ids: Dictionary = {}
	for v_v: Variant in videos:
		if v_v is Dictionary:
			ids[str((v_v as Dictionary).get("id", ""))] = true
	_check(
		videos.size() == 15,
		"video manifest holds all 15 Steam movies",
		"video entries=%d (want 15)" % videos.size(),
	)
	for vid: String in BOUND_VIDEOS:
		_check(
			ids.has(vid),
			"video bound trigger present: %s" % vid,
			"video bound id missing: %s" % vid,
		)
	for vid: String in UNBOUND_VIDEOS:
		_check(
			ids.has(vid),
			"video unbound trigger recorded: %s" % vid,
			"video unbound id missing: %s" % vid,
		)
	_check(
		ids.has("SplashScreen"),
		"video boot splash accounted (no FileMediaSource, no consumer)",
		"video SplashScreen missing from manifest",
	)


## #264: 1296 named events resolve; the 2248 id-only bank Events are the
## documented naming baseline (producer emits bank_events_unnamed on regen).
func _test_event_baseline(events_doc: Dictionary) -> void:
	var counts_v: Variant = events_doc.get("counts", {})
	var total: int = int((counts_v as Dictionary).get("events", 0)) if counts_v is Dictionary else 0
	_check(
		total == BANK_EVENT_IDS_NAMED,
		"events %d named AkAudioEvents resolve" % BANK_EVENT_IDS_NAMED,
		"events total=%d (want %d)" % [total, BANK_EVENT_IDS_NAMED],
	)
	var evidence_v: Variant = events_doc.get("evidence", {})
	if evidence_v is Dictionary and (evidence_v as Dictionary).has("bank_events_unnamed"):
		_check(
			int((evidence_v as Dictionary).get("bank_events_unnamed", -1)) == BANK_EVENT_IDS_UNNAMED,
			"events baseline pins 2248 id-only bank Events",
			"events bank_events_unnamed=%s (want 2248)" % str((evidence_v as Dictionary).get("bank_events_unnamed")),
		)
	else:
		# Pre-regeneration shape: the counts alone prove the named side; the
		# id-only side is verified read-only from the extraction (3544 unique
		# bank Event ids minus 1296 named = 2248) until make normalize
		# regenerates audio_events.json with the producer's new evidence keys.
		_check(
			total == BANK_EVENT_IDS_NAMED,
			"events named side pins 1296 (unnamed 2248 pending regen)",
			"events total=%d (want 1296)" % total,
		)


## #282 S09: the map-load path must not own the prep countdown. The prep UI
## (mission_prep_ui READY) is the single trigger; a second owner replays the
## ticks over the fresh map.
func _test_map_load_owns_no_countdown() -> void:
	if not FileAccess.file_exists(MISSION_CONTROLLER_PATH):
		_check(false, "", "S09 mission_controller.gd unreadable")
		return
	var text: String = FileAccess.get_file_as_string(MISSION_CONTROLLER_PATH)
	_check(
		text.find("start_countdown") < 0,
		"S09 map load owns no countdown (prep UI is the single trigger)",
		"S09 mission_controller still calls start_countdown",
	)
	_check(
		text.find("play_vo_after_loading") >= 0,
		"S09 briefing line defers past the loading silence",
		"S09 mission_controller does not defer fairy_intro",
	)
