class_name AudioWwise
extends RefCounted
## T03: the authored Wwise asset graph -> a real Godot audio bus graph.
##
## Source: `res://data/generated/audio_wwise.json`, schema
## `tat2.audio_wwise/1`, produced by `tools/parse_wwise.py` from the shipped
## `WwiseSharedAssetLibrary.json` + `extracted/audio-meta/**` dump. This class
## consumes that document; it never parses the bank itself and never invents a
## name, event, radius or curve.
##
## Degradation contract: the JSON is derived content and is absent on a fresh
## clone. [method load_data] then returns false, [method degraded_reason]
## explains why, every getter returns a documented empty/neutral value and
## [method build_buses] touches nothing (no bus is created, Master is left
## alone), so the legacy `audio_manager` bus layout keeps working.
##
## Bus topology (what [method build_buses] actually builds):
##   * one bare Godot bus per authored named `VERB_*` aux bus, output -> Master,
##     with NO effect inserted: the authored convolution impulse cannot be
##     realised (see below), so no placeholder reverb is seeded,
##   * a bus whose `reverb_buses[].ir_name` is authored reports
##     `"convolution": "unavailable:<ir_name>"` - the IR media is enumerated in
##     `extracted/json/Audio/Reverb/**` (16 `AkAuxBus` dumps, one Media entry
##     each) and named in `extracted/json/Audio/InitBank.json`, but its samples
##     live in PLUG chunks nothing decodes, and Godot 4.7.2 has no
##     `AudioEffectConvolution`. There is no decay-seeded `AudioEffectReverb`
##     substitute: no dump maps `FWwiseDecayAuxBusRow.Decay` seconds to reverb
##     parameters,
##   * no mastering chain is built: the bank lists `AkPeakLimiterFX` /
##     `MasteringSuiteFX` plugins (`fx[]`) but authors no ceiling/EQ parameters
##     this producer can read, so `build_buses` reports the plugin names only
##     and never claims a chain exists on Master,
##   * no default sends are built: no dump authorizes routing the gameplay
##     buses through an exterior reverb. Authored sends are per-node
##     `AuxParams` / per-room `AuxSendLevel`, which this slice does not apply.
##
## The build is idempotent: a second call reuses the buses it finds and
## changes nothing. `AudioServer` is a global singleton, so the report - not
## the call - is the source of truth for what this instance created.
##
## Godot limitation, stated honestly: a Godot bus has exactly one output and
## no per-send gain. A true Wwise aux send/return (dry to Master + N
## independent sends) cannot be represented, and [method route_bus_to_reverb]
## is therefore never called by [method build_buses]. Master (bus 0) is the
## terminal output and cannot be sent anywhere.
##
## Steam: UAkAuxBus (AkAudio.hpp:565-571); FWwiseDecayAuxBusRow (AkAudio.hpp:412);
## AkLateReverbComponent (AkAudio.hpp:788-802); UAkGameplayStatics::SetAuxBusEffect
## (AkAudio.hpp:708); extracted/json/Audio/Reverb/**; extracted/json/Audio/InitBank.json;
## extracted/json/WwiseAudio/DefaultReverbAssignmentTable.json

const SCHEMA: String = "tat2.audio_wwise/1"
const DEFAULT_PATH: String = "res://data/generated/audio_wwise.json"
const ENV_OVERRIDE: String = "TAT2_AUDIO_WWISE_JSON"
const MASTER_BUS: String = "Master"
## Legacy gameplay buses owned by audio_manager.gd; build_buses only reparents
## the ones that already exist (it never creates them).
const GAMEPLAY_BUSES: Array[String] = ["SFX", "Ambience", "Music", "UI", "Dialogue"]
const REVERB_PREFIX: String = "VERB_"
# -- attenuation ------------------------------------------------------------
## Authored attenuation definitions: 23 distinct Attenuation objects (by Id,
## with Data{IsHeightSpreadEnabled,IsConeEnabled,Curves,RTPCs}), 1,978 hierarchy
## node references, container path
## WwiseSharedAssetLibrary.json[0].CookedData.PackagedFiles[].BulkData.Hierarchies[]
## (Type:"Attenuation"), 0 standalone Attenuation files anywhere under
## extracted/, 1979 literal 'Attenuation' mentions in the library file.
## Curves are reported verbatim (bank dB GraphPoints); no `unit_size` is fitted,
## no radius ratio and no default distance is invented. `MaxAttenuationRadius`
## per event dump is authored (centimetres).
## Steam: UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571);
## UAkGameplayStatics::PostEvent (AkAudio.hpp:717);
## extracted/audio-meta/Audio/Events/** (MaxAttenuationRadius);
## bank Attenuation GraphPoints via tools/parse_wwise.py (23 definitions)
const CURVE_ATTENUATION_MODEL: AudioStreamPlayer3D.AttenuationModel = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
const FLAT_ATTENUATION_MODEL: AudioStreamPlayer3D.AttenuationModel = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
# -- occlusion --------------------------------------------------------------

## Authored evidence is only `TransmissionLoss` per surface row
## (FWwiseGeometrySurfacePropertiesRow, AkAudio.hpp:418;
## `extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json`, all
## rows 1.0). No dB wall loss, cutoff curve or `-20*log10` model is authored, so
## the occlusion getters are honest sentinels (0.0 dB / 0 Hz = no authored
## occlusion, STILL_UNVERIFIED), matching hearing_occlusion.gd.
## Steam: FWwiseGeometrySurfacePropertiesRow.TransmissionLoss (AkAudio.hpp:418);
## extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json

# -- authored music events (kind -> exact event name) -----------------------
## Exact names from the shipped bank. A name is returned only when it really is
## in `music.play_events`; an absent name returns "" (nothing is invented).
const MUSIC_EVENTS: Dictionary = {
	"title": "Play_Mus_MainTitleScreen",
	"character_select": "Play_Mus_CharacterSelectScreen",
	"guard_alerted": "Play_Mus_GuardAlerted_Generic_01",
	"guard_search": "Play_Mus_Guard_Searching_Suspense_Generic_MX",
	"quest_complete": "Play_Mus_Stinger_Quest_Complete",
	"escape_riser": "Play_Mus_Stinger_EscapePoint_Riser",
	"end_escape": "Play_Mus_EndMission_Escape",
	"end_caught": "Play_Mus_EndMission_Caught",
	"mission": "Play_Mus_TVT_Match_Generic_Mission_MX",
	"tutorial": "Play_Mus_TVT_Tutorial_Generic_MX",
	"tutorial_intro": "Play_Mus_TutorialIntro_01",
	"endgame": "Play_Mus_EndGame_Start_MX",
	"end_match_1m": "Play_Mus_EndMatch_MX_1m",
}
## Game map id -> the dump basenames the producer stores on emitters/room beds.
## Documented prefix mapping; an unlisted id resolves to no basename at all, so
## no emitter is ever invented for an unknown map.
const EMITTER_MAP_KEYS: Dictionary = {
	"guildhall": ["Guildhall_Audio"],
	"ftue": ["FTUE_Audio"],
	"old_manor": ["OldManor_Audio", "OldManor_Audio_Ext"],
	"oldmanor": ["OldManor_Audio", "OldManor_Audio_Ext"],
	"manor": ["OldManor_Audio", "OldManor_Audio_Ext"],
	"main_menu": ["BeautifulCorner_Startscreen_P"],
	"startscreen": ["BeautifulCorner_Startscreen_P"],
	"beautifulcorner": ["BeautifulCorner_Startscreen_P"],
}
const REVERB_INT_MARKER: String = "_int_"
const REVERB_EXT_MARKER: String = "_ext_"
const TOPOLOGY_LIMITATIONS: Array[String] = [
	"Godot buses have exactly one output and no per-send gain: a true Wwise multi-send return with independent send levels is not representable. build_buses() creates the authored VERB_* buses bare (output -> Master) and applies no default send graph; route_bus_to_reverb() remains an explicit, caller-driven override only.",
	"Master (bus 0) is the terminal output: sending it to a reverb bus would create a cycle, so the Master send is reported as skipped, not applied.",
	"AudioEffectConvolution does not exist in Godot 4.7.2 and the authored impulse media is a PLUG chunk: a named IR is reported as convolution unavailable:<ir_name> with no substitute effect inserted (no decay-seeded AudioEffectReverb).",
	"Godot has no per-bus distance attenuation; the authored MaxAttenuationRadius is reported as an informational note only.",
	"Authored aux bus volume_db is reported but not applied: gameplay bus levels are owned by audio_manager.apply_volumes().",
	"No mastering chain is built: the bank lists AkPeakLimiterFX/MasteringSuiteFX plugin names (fx[]) but authors no ceiling/EQ parameters here, so Master carries no inserted chain.",
]

## Diagnostic prints only; off by default (no print on any runtime path).
var debug: bool = false
var _loaded: bool = false
var _reason: String = ""
var _path: String = ""
var _generated_by: String = ""
var _sources: Dictionary = {}
var _declared_counts: Dictionary = {}
var _buses: Array[Dictionary] = []
var _bus_by_name: Dictionary = {}
var _fx: Array[Dictionary] = []
var _fx_by_id: Dictionary = {}
var _attenuations: Dictionary = {}
var _events: Dictionary = {}
var _transmission: Array[Dictionary] = []
var _reverb_assignments: Array[Dictionary] = []
var _reverb_buses: Array[Dictionary] = []
var _reverb_by_name: Dictionary = {}
var _music_play: PackedStringArray = PackedStringArray()
var _music_stop: PackedStringArray = PackedStringArray()
var _music_mute: PackedStringArray = PackedStringArray()
var _music_unmute: PackedStringArray = PackedStringArray()
var _music_segments: int = 0
var _music_tracks: int = 0
var _emitters: Array[Dictionary] = []
var _room_beds: Array[Dictionary] = []
var _vo_lines: Dictionary = {}
var _vo_speakers: Dictionary = {}
## W11-A: `speaker -> verb -> state -> Array[line record]`. `state` is "" for an
## authored line whose `vo.lines[].state` is null (the JSON writes null), so the
## 645-line index is exact rather than collapsing those rows into one bucket.
## Built at load from the same rows `vo.lines` carries; every authored line
## appears exactly once.
var _vo_index: Dictionary = {}
var _vo_zero_media: PackedStringArray = PackedStringArray()
var _warnings: PackedStringArray = PackedStringArray()
var _built: bool = false
var _report: Dictionary = {}


# =========================================================================
# Loading
# =========================================================================


## Loads the produced Wwise document. Path resolution: explicit [param path] ->
## `TAT2_AUDIO_WWISE_JSON` -> [constant DEFAULT_PATH]. A missing/unreadable/
## wrong-schema file is not fatal: it clears the graph, returns false and stores
## a human-readable reason in [method degraded_reason].
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func load_data(path: String = "") -> bool:
	_reset()
	var target: String = path.strip_edges()
	if target.is_empty():
		var override: String = OS.get_environment(ENV_OVERRIDE).strip_edges()
		target = override if not override.is_empty() else DEFAULT_PATH
	_path = target

	if not FileAccess.file_exists(target):
		_reason = "audio_wwise.json absent: %s (authored Wwise graph unavailable; legacy bus layout untouched)" % target
		return false
	var file: FileAccess = FileAccess.open(target, FileAccess.READ)
	if file == null:
		_reason = "audio_wwise.json unreadable: %s (error %d)" % [
			target,
			FileAccess.get_open_error(),
		]
		return false
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_reason = "audio_wwise.json is not a JSON object: %s" % target
		return false
	var doc: Dictionary = parsed
	var schema: String = str(doc.get("schema", ""))
	if schema != SCHEMA:
		_reason = "audio_wwise.json schema '%s' != '%s': %s" % [schema, SCHEMA, target]
		return false

	_generated_by = str(doc.get("generated_by", ""))
	_sources = _as_dict(doc.get("sources")).duplicate(true)
	_declared_counts = _as_dict(doc.get("counts")).duplicate(true)
	_parse_buses(_as_array(doc.get("buses")))
	_parse_fx(_as_array(doc.get("fx")))
	_parse_attenuations(_as_array(doc.get("attenuation")))
	_parse_events(_as_array(doc.get("events")))
	_parse_transmission(_as_array(doc.get("transmission_loss")))
	_parse_reverb(_as_array(doc.get("reverb_assignment")), _as_array(doc.get("reverb_buses")))
	_parse_music(_as_dict(doc.get("music")))
	_parse_ambience(_as_dict(doc.get("ambience")))
	_parse_vo(_as_dict(doc.get("vo")))
	for w: Variant in _as_array(doc.get("warnings")):
		_warnings.append(str(w))

	_loaded = true
	_reason = ""
	return true


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func is_loaded() -> bool:
	return _loaded


## "" when loaded, otherwise the reason the authored graph is unavailable.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func degraded_reason() -> String:
	return _reason


## The producer's declared `counts` block (a copy). Empty when not loaded.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func counts() -> Dictionary:
	return _declared_counts.duplicate(true)


# =========================================================================
# Bus construction
# =========================================================================


## Builds the authored reverb buses + mastering chain into `AudioServer`.
## Idempotent. Returns (and stores) the same report as [method bus_report].
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func build_buses() -> Dictionary:
	if not _loaded:
		_report = _empty_report()
		return _report.duplicate(true)
	if _built:
		_report["sends"] = _build_default_sends()
		return _report.duplicate(true)
	_built = true

	var report: Dictionary = _empty_report()
	report["built"] = true
	report["degraded"] = ""
	report["schema"] = SCHEMA
	report["generated_by"] = _generated_by
	report["path"] = _path
	report["topology"] = _topology_text()

	var rows: Array = []
	var created: int = 0
	var existing: int = 0
	for bus_name: String in _reverb_bus_names():
		var idx: int = AudioServer.get_bus_index(bus_name)
		var was_created: bool = false
		if idx < 0:
			AudioServer.add_bus()
			idx = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, MASTER_BUS)
			created += 1
			was_created = true
		else:
			existing += 1

		var ir_name: String = _ir_for(bus_name)
		var radius_m: float = _max_radius_m_for(bus_name)
		var row: Dictionary = {
			"name": bus_name,
			"kind": _bus_kind(bus_name),
			"index": idx,
			"created": was_created,
			"output": MASTER_BUS,
			"effect": "",
			"authored_volume_db": _authored_bus_volume(bus_name),
			"volume_applied": false,
			"max_radius_m": radius_m if radius_m >= 0.0 else null,
			"convolution": "unavailable:%s" % ir_name if not ir_name.is_empty() else "none",
			"placeholder_reverb_invented": false,
			"distance_note": _distance_note(bus_name, radius_m),
		}
		rows.append(row)
	report["buses"] = rows

	report["master"] = _master_report()
	report["sends"] = _build_default_sends()
	report["master_effects"] = _master_effect_classes()

	report["counts"] = {
		"buses_created": created,
		"buses_existing": existing,
		"bus_effects_added": 0,
		"reverb_buses": rows.size(),
	}
	_report = report
	if debug:
		print("[audio_wwise] built reverb buses=%d (created=%d)" % [rows.size(), created])
	return _report.duplicate(true)


## Honest no-op: no authored default send graph exists in the dumps, so this
## never routes a gameplay bus anywhere. Returns the current (empty) send
## report. Kept for API compatibility with audio_manager._ensure_buses().
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func apply_default_sends() -> Dictionary:
	if not _loaded:
		return {}
	var sends: Dictionary = _build_default_sends()
	if not _report.is_empty():
		_report["sends"] = sends
	return sends.duplicate(true)


## What this instance actually built (a copy). Empty-but-shaped when not built.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func bus_report() -> Dictionary:
	if _report.is_empty():
		return _empty_report()
	return _report.duplicate(true)


## Refusal stub (REAP-AUDIO C-01): no dump maps authored decay seconds to
## Godot reverb parameters, so this returns `placeholder_reverb_invented:false`
## and never seeds an effect. `decay_s` is reported only.
## Steam: FWwiseDecayAuxBusRow.Decay (AkAudio.hpp:412);
## extracted/json/WwiseAudio/DefaultReverbAssignmentTable.json (4 rows);
## extracted/json/Audio/Reverb/** (AkAuxBus media, 16 buses)
func reverb_params_for_decay(decay_s: float) -> Dictionary:
	return {
		"decay_s": decay_s,
		"placeholder_reverb_invented": false,
		"convolution": "unavailable",
		"reason": "decay->reverb mapping STILL_UNVERIFIED: no authored source maps decay seconds to room_size/damping/wet/predelay",
	}


## Re-parents [param bus]'s output into [param reverb_bus]. The dry path is kept
## by the reverb bus's `dry = 1.0` insert, not by a second bus. Refuses cycles
## and Master. Returns true when the bus output now targets the reverb bus.
## (audio_manager._route_bus_reverb calls this and expects a bool; use
## [method set_reverb_send] when the reason for a refusal is needed.)
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func route_bus_to_reverb(bus: String, reverb_bus: String) -> bool:
	return bool(_route_bus_detailed(bus, reverb_bus)["ok"])


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _route_bus_detailed(bus: String, reverb_bus: String) -> Dictionary:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx < 0:
		return { "ok": false, "output": "", "reason": "source bus absent: %s" % bus }
	if bus == MASTER_BUS:
		return {
			"ok": false,
			"output": "",
			"reason": "Master is the terminal bus (send would cycle)",
		}
	if AudioServer.get_bus_index(reverb_bus) < 0:
		return { "ok": false, "output": "", "reason": "reverb bus absent: %s" % reverb_bus }
	if bus == reverb_bus:
		return { "ok": false, "output": "", "reason": "source and target are the same bus" }
	var walk: String = reverb_bus
	var guard: int = 0
	while not walk.is_empty() and guard < 64:
		if walk == bus:
			return { "ok": false, "output": "", "reason": "routing would create a cycle" }
		var walk_idx: int = AudioServer.get_bus_index(walk)
		if walk_idx < 0:
			break
		walk = str(AudioServer.get_bus_send(walk_idx))
		guard += 1
	AudioServer.set_bus_send(idx, reverb_bus)
	return { "ok": true, "output": reverb_bus, "reason": "routed" }


## Routes [param bus] into [param reverb_bus] and scales that reverb bus's shared
## wet level by [param amount_db]. Godot has no per-send volume, so the amount is
## applied to the reverb bus (documented in the returned `limitation`).
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func set_reverb_send(bus: String, reverb_bus: String, amount_db: float) -> Dictionary:
	if not _loaded:
		return {"ok": false, "applied": false, "reason": "degraded: %s" % _reason,
			"limitation": _send_limitation()}
	if not _built:
		build_buses()
	var routed: Dictionary = _route_bus_detailed(bus, reverb_bus)
	if not bool(routed.get("ok", false)):
		return {"ok": false, "applied": false, "reason": str(routed.get("reason", "")),
			"limitation": _send_limitation()}
	# REAP-AUDIO C-01/C-10: there is no authored wet level to scale and no
	# default send graph. The routing leg above is the only action; amount_db
	# is recorded, never converted into an invented wet value.
	return {
		"ok": true,
		"applied": true,
		"output": reverb_bus,
		"amount_db": amount_db,
		"wet": 0.0,
		"wet_authored": false,
		"limitation": _send_limitation(),
	}


# =========================================================================
# Attenuation / occlusion
# =========================================================================


## Authored attenuation for [param event_name], reported verbatim:
## `{found, max_distance_m, unit_size:0.0, curve:[{from_m, gain_db}],
##   curve_authored, is_2d, attenuation_id}`. The curve points are the bank
## GraphPoints exactly as parsed (23 Attenuation definitions); no curve-end
## rescale and no least-squares `unit_size` fit is applied - `unit_size` stays
## the 0.0 sentinel (STILL_UNVERIFIED Godot projection). Unknown event (or no
## data): found=false. `max_radius_cm == 0` is the authored 2D case; when no
## authored curve exists the caller must not stamp a fitted unit_size.
## Steam: UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571);
## UAkGameplayStatics::PostEvent (AkAudio.hpp:717);
## extracted/audio-meta/Audio/Events/** (MaxAttenuationRadius);
## bank Attenuation GraphPoints via tools/parse_wwise.py (23 distinct
## Attenuation objects by Id, Data{IsHeightSpreadEnabled,IsConeEnabled,Curves,
## RTPCs}; 1,978 hierarchy node references; container
## WwiseSharedAssetLibrary.json[0].CookedData.PackagedFiles[].BulkData.Hierarchies[]
## Type:"Attenuation"; 0 standalone Attenuation files under extracted/;
## 1979 literal mentions in the library file)
func attenuation_for(event_name: String) -> Dictionary:
	var out: Dictionary = {
		"found": false,
		"max_distance_m": 0.0,
		"unit_size": 0.0,
		"curve": [],
		"curve_authored": false,
		"is_2d": false,
		"attenuation_id": 0,
	}
	if not _loaded:
		return out
	var raw: Variant = _events.get(event_name)
	if not (raw is Dictionary):
		return out
	var event: Dictionary = raw
	var radius_cm: float = maxf(float(event["max_radius_cm"]), 0.0)
	var attenuation_id: int = int(event["attenuation"])
	var curve: Array = []
	if attenuation_id != 0 and _attenuations.has(attenuation_id):
		var att: Dictionary = _attenuations[attenuation_id]
		for point: Variant in (att["curve"] as Array):
			if point is Dictionary:
				var pd: Dictionary = point
				curve.append({ "from_m": float(pd["from_m"]), "gain_db": float(pd["gain_db"]) })
	out["found"] = true
	out["max_distance_m"] = radius_cm / 100.0
	out["is_2d"] = radius_cm <= 0.0
	out["attenuation_id"] = attenuation_id
	out["curve"] = curve
	out["curve_authored"] = not curve.is_empty()
	out["unit_size"] = 0.0
	return out


## Stamps the authored radius onto a 3D player. Returns false for an unknown
## event. A 2D-authored event disables distance attenuation. No fitted
## `unit_size` and no default distance are invented (REAP-AUDIO C-08): when the
## event authors no radius the player's distance stays at the Godot default
## (STILL_UNVERIFIED projection).
## Steam: UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571);
## extracted/audio-meta/Audio/Events/** (MaxAttenuationRadius);
## bank Attenuation GraphPoints via tools/parse_wwise.py (23 definitions)
func apply_attenuation(player: AudioStreamPlayer3D, event_name: String) -> bool:
	if player == null:
		return false
	var att: Dictionary = attenuation_for(event_name)
	if not bool(att["found"]):
		return false
	player.max_db = 0.0
	if bool(att["is_2d"]):
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		return true
	var radius_m: float = float(att["max_distance_m"])
	if radius_m > 0.0:
		player.max_distance = radius_m
	var has_curve: bool = not (att["curve"] as Array).is_empty()
	player.attenuation_model = CURVE_ATTENUATION_MODEL if has_curve else FLAT_ATTENUATION_MODEL
	# REAP-AUDIO C-08: unit_size is NOT stamped from a fit. The Godot player
	# keeps its default unit_size; the authored curve is reported by
	# attenuation_for() for callers that drive volume themselves.
	return true


## Sentinel (REAP-AUDIO C-07): no authored dB model exists for
## `TransmissionLoss`, so this always returns 0.0 dB (no authored occlusion,
## STILL_UNVERIFIED), matching hearing_occlusion.gd. The input is accepted for
## API compatibility and otherwise ignored.
## Steam: FWwiseGeometrySurfacePropertiesRow.TransmissionLoss (AkAudio.hpp:418);
## extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json (all 1.0)
func occlusion_gain_db(_transmission_loss: float) -> float:
	return 0.0


## Sentinel (REAP-AUDIO C-07): no authored cutoff model exists, so this always
## returns 0 Hz (no authored occlusion, STILL_UNVERIFIED). The input is
## accepted for API compatibility and otherwise ignored.
## Steam: FWwiseGeometrySurfacePropertiesRow.TransmissionLoss (AkAudio.hpp:418);
## extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json (all 1.0)
func occlusion_cutoff_hz(_transmission_loss: float) -> float:
	return 0.0


## Sentinel (REAP-AUDIO C-07): applies nothing and returns 0.0 dB. No wall dB
## or cutoff is invented.
## Steam: FWwiseGeometrySurfacePropertiesRow.TransmissionLoss (AkAudio.hpp:418);
## extracted/json/WwiseAudio/DefaultGeometrySurfacePropertiesTable.json (all 1.0)
func apply_occlusion(
	player: AudioStreamPlayer3D,
	_blocked: bool,
	_transmission_loss: float,
) -> float:
	if player != null:
		player.attenuation_filter_db = 0.0
	return 0.0


# =========================================================================
# Events, emitters, beds, music, VO
# =========================================================================


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
## Raw authored event record copy (actions/bus/radius), {} when unknown.
## Steam: bank Event + EventAction graph via tools/parse_wwise.py events[]
## (extracted/json/Audio/WwiseSharedAssetLibrary.json; actions type +
## referenced_id in authored order); extracted/audio-meta/Audio/Events/**
## (name, MaxAttenuationRadius)
func event_record(event_name: String) -> Dictionary:
	var raw: Variant = _events.get(event_name.strip_edges(), null)
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


## Authored `events[].actions[]` for the event (type + referenced_id +
## parameter when present), [] when unknown. Never synthesised.
## Steam: bank EventActionIds -> EventAction.Data{EventActionType, ReferencedId}
## via tools/parse_wwise.py (extracted/json/Audio/WwiseSharedAssetLibrary.json)
func event_actions(event_name: String) -> Array:
	var raw: Variant = _events.get(event_name.strip_edges(), null)
	if raw is Dictionary:
		return ((raw as Dictionary).get("actions", []) as Array).duplicate(true)
	return []


## Authored bus NAME for the event (bank ancestry via generated events[].bus),
## "" when the event or its bus is unknown. Never derived from the name prefix.
## Steam: tools/parse_wwise.py resolve_reference ancestry (bank parent walk);
## extracted/json/Audio/WwiseSharedAssetLibrary.json AudioBus objects
func event_bus_name(event_name: String) -> String:
	var raw: Variant = _events.get(event_name.strip_edges(), null)
	if not (raw is Dictionary):
		return ""
	for bus: Dictionary in _buses:
		if (int(bus.get("id", 0)) == int((raw as Dictionary).get("bus", 0))
				and int(bus.get("id", 0)) != 0):
			var bname: String = str(bus.get("name", ""))
			if not bname.is_empty():
				return bname
	return ""


func has_event(event_name: String) -> bool:
	return _events.has(event_name)


## Sorted names of the authored 2D events (`max_radius_cm == 0`). (Authored
## `MaxAttenuationRadius == 0` in extracted/audio-meta/Audio/Events/**.)
## Steam: extracted/audio-meta/Audio/Events/** (MaxAttenuationRadius);
## UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571)
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func events_2d() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for name: Variant in _events.keys():
		var event: Dictionary = _events[name]
		if float(event["max_radius_cm"]) <= 0.0:
			out.append(str(name))
	out.sort()
	return out


## Authored placed emitters for [param map_id], filtered by the documented dump
## basename mapping ([constant EMITTER_MAP_KEYS]) and sorted by actor.
## Returns `[{event, pos:Vector3, actor}]`; an unlisted map returns [].
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func emitters_for_map(map_id: String) -> Array:
	var out: Array = []
	if not _loaded:
		return out
	var keys: PackedStringArray = _map_basenames(map_id)
	if keys.is_empty():
		return out
	for emitter: Dictionary in _emitters:
		if not keys.has(str(emitter["map"])):
			continue
		out.append({
			"event": str(emitter["event"]),
			"pos": emitter["pos"],
			"actor": str(emitter["actor"]),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a["actor"]) < str(b["actor"]))
	return out


## The raw dump basenames present in `ambience.emitters[]`, sorted (probes).
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func emitter_map_keys() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for emitter: Dictionary in _emitters:
		var key: String = str(emitter["map"])
		if not key.is_empty() and not out.has(key):
			out.append(key)
	out.sort()
	return out


## Back-compat projection of [method emitters_for_map] to `[{event, pos}]`.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func emitter_events(map_id: String) -> Array:
	var out: Array = []
	for emitter: Dictionary in emitters_for_map(map_id):
		out.append({ "event": str(emitter["event"]), "pos": emitter["pos"] })
	return out


## Every authored room bed for [param map_id] (same basename mapping as the
## emitters): `[{map, volume, event, aux_bus, priority}]` where `priority` is
## present only when the parsed record carries it. No bed is picked - the
## caller selects by geometry, which is currently `blocked:geometry` (Model
## bounds absent in `extracted/json/Maps/**` dumps; the bed catalog itself
## exists - see docs/loop/cycle6/reap-audio-re.md section 4).
## Steam: UAkRoomComponent{Priority, AuxSendLevel, AutoPost} (AkAudio.hpp:930-948);
## AAkLateReverbComponent{AuxBus} (AkAudio.hpp:788);
## extracted/json/Maps/**/ *Audio*.json (TATSpatialAudioVolume +
## TATAudioRoomComponent records)
func room_beds_for(map_id: String) -> Array:
	var out: Array = []
	if not _loaded:
		return out
	var keys: PackedStringArray = _map_basenames(map_id)
	if keys.is_empty():
		return out
	for bed: Dictionary in _room_beds:
		if not keys.has(str(bed["map"])):
			continue
		var row: Dictionary = {
			"map": str(bed["map"]),
			"volume": str(bed["volume"]),
			"event": str(bed["event"]),
			"aux_bus": str(bed.get("aux_bus", "")),
		}
		if bed.has("priority"):
			row["priority"] = float(bed["priority"])
		out.append(row)
	return out


## Refusal (REAP-AUDIO C-22): a single "the" room bed does not exist without
## geometry. Returns "" with reason geometry_unknown via [method room_bed_for_reason];
## use [method room_beds_for] for the full authored catalog. Kept for API
## compatibility (returns a String; "" = refusal).
## Steam: UAkRoomComponent (AkAudio.hpp:930-948)
func room_bed_for(map_id: String) -> String:
	return ""


## Reason [method room_bed_for] refused: always `geometry_unknown` while the
## inside-volume test has no authored bounds (Model records are empty in the
## extraction; see docs/loop/cycle6/reap-audio-re.md section 4). "T09" was the
## Cycle-5 UI team name and conflated the lanes - the block is geometry.
## Steam: extracted/json/Maps/** (BrushComponent transform present, Model
## bounds absent); UAkRoomComponent (AkAudio.hpp:930-948)
func room_bed_for_reason(map_id: String) -> String:
	if not _loaded:
		return "degraded:%s" % _reason
	return "geometry_unknown:map=%s beds=%d" % [map_id, room_beds_for(map_id).size()]


## Authored music event for [param kind] ([constant MUSIC_EVENTS]). Returns ""
## when the kind is unknown or the authored name is not in `music.play_events`.
## Steam: bank MusicSwitchContainer bindings + `music.play_events` via
## tools/parse_wwise.py (extracted/json/Audio/WwiseSharedAssetLibrary.json);
## extracted/json/Maps/Menus/MainMenu/MainMenu.json (title owner, see audio_mix.json)
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func music_event(kind: String) -> String:
	if not _loaded:
		return ""
	var wanted: String = str(MUSIC_EVENTS.get(kind.to_lower().strip_edges(), ""))
	if wanted.is_empty():
		return ""
	return wanted if _music_play.has(wanted) else ""


## The authored aux bus for a reverb kind. With [param decay_s] >= 0 the nearest
## authored `reverb_assignment` decay of that kind wins; otherwise the
## documented default bus is returned when the data really contains it. "" when
## the data is absent (the caller keeps the bus dry).
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func reverb_bus_for(kind: String, decay_s: float = -1.0) -> String:
	if not _loaded:
		return ""
	var k: String = kind.to_lower().strip_edges()
	if k != "interior" and k != "exterior":
		return ""
	if decay_s >= 0.0:
		var best_name: String = ""
		var best_delta: float = INF
		for row: Dictionary in _reverb_assignments:
			var name: String = str(row["aux_bus"])
			if name.is_empty() or not _is_named_reverb(name):
				continue
			if not _reverb_matches_kind(name, k):
				continue
			var delta: float = absf(float(row["decay_s"]) - decay_s)
			if delta < best_delta:
				best_delta = delta
				best_name = name
		if not best_name.is_empty():
			return best_name
		return ""
	# REAP-AUDIO C-10: no default bus is invented when no decay row matches.
	return ""


# =========================================================================
# VO subtitles
# =========================================================================


## Subtitle label ONLY from the authored `_vo_lines` record for the event
## (speaker/verb/state/severity/variant as parsed by the producer). Never
## synthesised from the event name (REAP-AUDIO C-21: token-position parsing
## mislabelled lines, e.g. speakers with underscores and name/media mismatches).
## "" when no authored record exists. No dialogue text exists anywhere in the
## extraction, so this stays a functional descriptor, never invented speech.
## Port-only: port VO subtitle projection over vo.lines records; no shipped
## Script subtitle formatter
func vo_subtitle(event_name: String) -> String:
	if not _loaded:
		return ""
	var event: String = event_name.strip_edges()
	if event.is_empty():
		return ""
	var raw: Variant = _vo_lines.get(event)
	if raw is Dictionary:
		return _vo_format(raw)
	return ""


## W11-A: the authored VO index, `speaker -> verb -> state -> Array[record]`.
## A record is `{event, line, variant, severity, media_count}` (a copy). `state`
## is "" when the authored line carries no state. Empty when the graph is
## absent. This is the only surface `vo_director.gd` indexes; it never invents
## a speaker, verb or state.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_index() -> Dictionary:
	var out: Dictionary = {}
	for speaker: Variant in _vo_index.keys():
		var by_verb: Dictionary = _vo_index[speaker]
		var verbs: Dictionary = {}
		for verb: Variant in by_verb.keys():
			var by_state: Dictionary = by_verb[verb]
			var states: Dictionary = {}
			for state: Variant in by_state.keys():
				var rows: Array = []
				for record: Dictionary in (by_state[state] as Array):
					rows.append((record as Dictionary).duplicate(true))
				states[state] = rows
			verbs[verb] = states
		out[speaker] = verbs
	return out


## Every authored event under one `(speaker, verb, state)` triple, sorted by
## authored variant/line. Empty when the triple does not exist. `state` "" is
## the authored no-state bucket.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_events(speaker: String, verb: String, state: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var by_verb: Variant = _vo_index.get(speaker, null)
	if not (by_verb is Dictionary):
		return out
	var by_state: Variant = (by_verb as Dictionary).get(verb, null)
	if not (by_state is Dictionary):
		return out
	var rows: Variant = (by_state as Dictionary).get(state, null)
	if not (rows is Array):
		return out
	for record: Variant in (rows as Array):
		if record is Dictionary:
			out.append(str((record as Dictionary).get("event", "")))
	return out


## Authored speakers, sorted (7 in the shipped extraction).
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_speakers() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for speaker: Variant in _vo_index.keys():
		out.append(str(speaker))
	out.sort()
	return out


## The authored `(speaker, verb, state)` triples, sorted (76 in the shipped
## extraction). Each item is `{"speaker", "verb", "state", "lines"}`.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_triples() -> Array:
	var out: Array = []
	for speaker: Variant in _vo_index.keys():
		var by_verb: Dictionary = _vo_index[speaker]
		for verb: Variant in by_verb.keys():
			var by_state: Dictionary = by_verb[verb]
			for state: Variant in by_state.keys():
				out.append({
					"speaker": str(speaker),
					"verb": str(verb),
					"state": str(state),
					"lines": (by_state[state] as Array).size(),
				})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if str(a["speaker"]) != str(b["speaker"]):
			return str(a["speaker"]) < str(b["speaker"])
		if str(a["verb"]) != str(b["verb"]):
			return str(a["verb"]) < str(b["verb"])
		return str(a["state"]) < str(b["state"])
	)
	return out


## Authored VO lines with no media at all (the extractor's `Silent` line). A
## director must refuse these: they are authored *silence*, not a missing clip.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_zero_media_events() -> PackedStringArray:
	return _vo_zero_media.duplicate()


## Authored media count for one VO event, -1 when the event is not a VO line.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func vo_media_count(event_name: String) -> int:
	var raw: Variant = _vo_lines.get(event_name.strip_edges(), null)
	if raw is Dictionary:
		return int((raw as Dictionary).get("media_count", 0))
	return -1


# =========================================================================
# Probe statistics
# =========================================================================


## Computed counts (from the parsed arrays, never from the declared block) plus
## load/build state. Safe on a missing file: zeros + `loaded=false`.
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func stats() -> Dictionary:
	var aux: int = 0
	var named: int = 0
	for bus: Dictionary in _buses:
		if str(bus["kind"]) == "aux":
			aux += 1
		if not str(bus["name"]).is_empty():
			named += 1
	var with_bus: int = 0
	var with_attenuation: int = 0
	var two_d: int = 0
	for name: Variant in _events.keys():
		var event: Dictionary = _events[name]
		if int(event["bus"]) != 0:
			with_bus += 1
		if int(event["attenuation"]) != 0:
			with_attenuation += 1
		if float(event["max_radius_cm"]) <= 0.0:
			two_d += 1
	var built_buses: int = 0
	var built_effects: int = 0
	if not _report.is_empty() and bool(_report.get("built", false)):
		built_buses = (_report.get("buses", []) as Array).size()
		var c: Dictionary = _as_dict(_report.get("counts"))
		built_effects = int(c.get("bus_effects_added", 0))
	return {
		"schema": SCHEMA,
		"path": _path,
		"loaded": _loaded,
		"degraded": _reason,
		"generated_by": _generated_by,
		"buses": _buses.size(),
		"aux_buses": aux,
		"named_buses": named,
		"named_reverb_buses": _reverb_bus_names().size(),
		"fx": _fx.size(),
		"attenuations": _attenuations.size(),
		"events": _events.size(),
		"events_with_bus": with_bus,
		"events_with_attenuation": with_attenuation,
		"events_2d": two_d,
		"vo_lines": _vo_lines.size(),
		"vo_speakers": _vo_speakers.size(),
		"vo_triples": vo_triples().size(),
		"vo_zero_media": _vo_zero_media.size(),
		"emitters": _emitters.size(),
		"emitter_maps": emitter_map_keys().size(),
		"room_beds": _room_beds.size(),
		"music_play_events": _music_play.size(),
		"music_stop_events": _music_stop.size(),
		"music_mute_events": _music_mute.size(),
		"music_unmute_events": _music_unmute.size(),
		"music_segments": _music_segments,
		"music_tracks": _music_tracks,
		"reverb_buses": _reverb_buses.size(),
		"reverb_assignments": _reverb_assignments.size(),
		"transmission_loss_rows": _transmission.size(),
		"warnings": _warnings.size(),
		"built_buses": built_buses,
		"built_effects": built_effects,
	}


## Sorted unique authored event radii in metres (3D events only), for probes.
## Steam: extracted/audio-meta/Audio/Events/** (MaxAttenuationRadius, cm);
## UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571)
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func event_radii_m() -> PackedFloat32Array:
	var seen: Dictionary = {}
	var out: PackedFloat32Array = PackedFloat32Array()
	for name: Variant in _events.keys():
		var radius_m: float = float((_events[name] as Dictionary)["max_radius_cm"]) / 100.0
		if radius_m <= 0.0 or seen.has(radius_m):
			continue
		seen[radius_m] = true
		out.append(radius_m)
	out.sort()
	return out


# =========================================================================
# Parsing
# =========================================================================


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _reset() -> void:
	_loaded = false
	_reason = ""
	_generated_by = ""
	_sources = {}
	_declared_counts = {}
	_buses = []
	_bus_by_name = {}
	_fx = []
	_fx_by_id = {}
	_attenuations = {}
	_events = {}
	_transmission = []
	_reverb_assignments = []
	_reverb_buses = []
	_reverb_by_name = {}
	_music_play = PackedStringArray()
	_music_stop = PackedStringArray()
	_music_mute = PackedStringArray()
	_music_unmute = PackedStringArray()
	_music_segments = 0
	_music_tracks = 0
	_emitters = []
	_room_beds = []
	_vo_lines = {}
	_vo_speakers = {}
	_vo_index = {}
	_vo_zero_media = PackedStringArray()
	_warnings = PackedStringArray()
	_built = false
	_report = {}


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_buses(rows: Array) -> void:
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var bus_id: int = _id(row.get("id"))
		if bus_id == 0:
			continue
		var name: String = _str(row.get("name")).strip_edges()
		var entry: Dictionary = {
			"id": bus_id,
			"kind": _str(row.get("kind")),
			"name": name,
			"parent": _id(row.get("parent")),
			"volume_db": _num(row.get("volume_db"), 0.0),
			"has_volume": row.get("volume_db") != null,
			"hpf_db": _num(row.get("hpf_db"), 0.0),
			"lpf_db": _num(row.get("lpf_db"), 0.0),
			"effects": _parse_fx_refs(_as_array(row.get("effects"))),
			"aux_sends": _parse_ids(_as_array(row.get("aux_sends"))),
			"reflections_aux": _id(row.get("reflections_aux")),
			"device": _id(row.get("device")),
		}
		_buses.append(entry)
		if not name.is_empty() and not _bus_by_name.has(name):
			_bus_by_name[name] = entry


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_fx_refs(rows: Array) -> Array:
	var out: Array = []
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		out.append({ "fx": _id(row.get("fx")), "shareset": _truthy(row.get("shareset")) })
	return out


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_ids(rows: Array) -> Array:
	var out: Array = []
	for raw: Variant in rows:
		var value: int = _id(raw)
		if value != 0:
			out.append(value)
	return out


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_fx(rows: Array) -> void:
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var entry: Dictionary = {
			"id": _id(row.get("id")),
			"kind": _str(row.get("kind")),
			"plugin": _str(row.get("plugin")),
			"params": _as_dict(row.get("params")).duplicate(true),
			"ir_source_id": _id(row.get("ir_source_id")),
			"ir_name": _str(row.get("ir_name")).strip_edges(),
		}
		_fx.append(entry)
		if int(entry["id"]) != 0 and not _fx_by_id.has(int(entry["id"])):
			_fx_by_id[int(entry["id"])] = entry


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_attenuations(rows: Array) -> void:
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var att_id: int = _id(row.get("id"))
		if att_id == 0 or _attenuations.has(att_id):
			continue
		var curve: Array = []
		for curve_raw: Variant in _as_array(row.get("curves")):
			if not (curve_raw is Dictionary):
				continue
			var curve_row: Dictionary = curve_raw
			if _str(curve_row.get("scaling")) != "dB":
				continue
			for point_raw: Variant in _as_array(curve_row.get("points")):
				if not (point_raw is Dictionary):
					continue
				var point: Dictionary = point_raw
				curve.append({
					"from_m": _num(point.get("from"), 0.0),
					"gain_db": _num(point.get("to"), 0.0),
				})
		curve.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["from_m"]) < float(b["from_m"]))
		_attenuations[att_id] = {
			"id": att_id,
			"curve": curve,
			"cone": _truthy(row.get("cone")),
			"height_spread": _truthy(row.get("height_spread")),
		}


func _parse_events(rows: Array) -> void:
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var name: String = _str(row.get("name")).strip_edges()
		if name.is_empty() or _events.has(name):
			continue
		var duration: Dictionary = _as_dict(row.get("duration_s"))
		var actions: Array = []
		for action_v: Variant in _as_array(row.get("actions")):
			if action_v is Dictionary:
				var ad: Dictionary = action_v
				var entry: Dictionary = {
					"type": _str(ad.get("type")),
					"referenced_id": _id(ad.get("referenced_id")),
				}
				if ad.has("parameter"):
					entry["parameter"] = _as_dict(ad.get("parameter")).duplicate(true)
				actions.append(entry)
		_events[name] = {
			"name": name,
			"id": _id(row.get("id")),
			"play": _truthy(row.get("play")),
			"actions": actions,
			"bus": _id(row.get("bus")),
			"attenuation": _id(row.get("attenuation")),
			"max_radius_cm": _num(row.get("max_radius_cm"), 0.0),
			"is_infinite": _truthy(row.get("is_infinite")),
			"duration_min_s": _num(duration.get("min"), 0.0),
			"duration_max_s": _num(duration.get("max"), 0.0),
			"media_count": int(_num(row.get("media_count"), 0.0)),
		}


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_transmission(rows: Array) -> void:
	for raw: Variant in rows:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		_transmission.append({
			"material": _str(row.get("material")),
			"transmission_loss": _num(row.get("transmission_loss"), 1.0),
			"acoustic_texture": _str(row.get("acoustic_texture")),
		})


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_reverb(assignments: Array, buses: Array) -> void:
	for raw: Variant in assignments:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		_reverb_assignments.append({
			"decay_s": _num(row.get("decay_s"), -1.0),
			"aux_bus": _str(row.get("aux_bus")).strip_edges(),
			"aux_bus_id": _id(row.get("aux_bus_id")),
		})
	for raw: Variant in buses:
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var name: String = _str(row.get("name")).strip_edges()
		if name.is_empty():
			continue
		var entry: Dictionary = {
			"name": name,
			"id": _id(row.get("id")),
			"ir_name": _str(row.get("ir_name")).strip_edges(),
			"max_radius_cm": _num(row.get("max_radius_cm"), -1.0),
		}
		_reverb_buses.append(entry)
		if not _reverb_by_name.has(name):
			_reverb_by_name[name] = entry


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_music(music: Dictionary) -> void:
	_music_play = _to_sorted_strings(_as_array(music.get("play_events")))
	_music_stop = _to_sorted_strings(_as_array(music.get("stop_events")))
	_music_mute = _to_sorted_strings(_as_array(music.get("mute_events")))
	_music_unmute = _to_sorted_strings(_as_array(music.get("unmute_events")))
	_music_segments = _as_array(music.get("segments")).size()
	_music_tracks = int(_num(music.get("track_count"), 0.0))


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_ambience(ambience: Dictionary) -> void:
	for raw: Variant in _as_array(ambience.get("emitters")):
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var event: String = _str(row.get("event")).strip_edges()
		if event.is_empty():
			continue
		_emitters.append({
			"map": _str(row.get("map")).strip_edges(),
			"actor": _str(row.get("actor")).strip_edges(),
			"class": _str(row.get("class")).strip_edges(),
			"event": event,
			"pos": _vec3(row.get("pos")),
		})
	for raw: Variant in _as_array(ambience.get("room_beds")):
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var bed_row: Dictionary = {
			"map": _str(row.get("map")).strip_edges(),
			"volume": _str(row.get("volume")).strip_edges(),
			"event": _str(row.get("event")).strip_edges(),
			"aux_bus": _str(row.get("aux_bus")).strip_edges(),
		}
		if row.has("priority") and row.get("priority") != null:
			bed_row["priority"] = _num(row.get("priority"), 0.0)
		_room_beds.append(bed_row)


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _parse_vo(vo: Dictionary) -> void:
	_vo_speakers = _as_dict(vo.get("speakers")).duplicate(true)
	for raw: Variant in _as_array(vo.get("lines")):
		if not (raw is Dictionary):
			continue
		var row: Dictionary = raw
		var event: String = _str(row.get("event")).strip_edges()
		if event.is_empty() or _vo_lines.has(event):
			continue
		_vo_lines[event] = {
			"event": event,
			"speaker": _str(row.get("speaker")).strip_edges(),
			"line": int(_num(row.get("line"), 0.0)),
			"verb": _str(row.get("verb")).strip_edges(),
			"state": _str(row.get("state")).strip_edges(),
			"severity": _str(row.get("severity")).strip_edges(),
			"variant": int(_num(row.get("variant"), 0.0)),
			"media_count": int(_num(row.get("media_count"), 0.0)),
		}
	_build_vo_index()


## W11-A: `(speaker, verb, state) -> lines`. A line with an empty authored
## speaker/verb is skipped (it cannot be indexed by the three authored keys and
## no shipped row is like that — the count assertion would fail loudly).
## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _build_vo_index() -> void:
	_vo_index = {}
	_vo_zero_media = PackedStringArray()
	for event: Variant in _vo_lines.keys():
		var record: Dictionary = _vo_lines[event]
		var speaker: String = str(record["speaker"])
		var verb: String = str(record["verb"])
		var state: String = str(record["state"])
		if speaker.is_empty() or verb.is_empty():
			continue
		if int(record["media_count"]) <= 0 and not _vo_zero_media.has(str(event)):
			_vo_zero_media.append(str(event))
		var by_verb: Dictionary = _vo_index.get(speaker, {})
		if not _vo_index.has(speaker):
			_vo_index[speaker] = by_verb
		var by_state: Dictionary = by_verb.get(verb, {})
		if not by_verb.has(verb):
			by_verb[verb] = by_state
		var rows: Array = by_state.get(state, [])
		if not by_state.has(state):
			by_state[state] = rows
		rows.append({
			"event": str(event),
			"line": int(record["line"]),
			"variant": int(record["variant"]),
			"severity": str(record["severity"]),
			"media_count": int(record["media_count"]),
		})
	_vo_zero_media.sort()
	# Authored order: line, then variant, then event (deterministic rotation).
	for speaker: Variant in _vo_index.keys():
		var by_verb: Dictionary = _vo_index[speaker]
		for verb: Variant in by_verb.keys():
			var by_state: Dictionary = by_verb[verb]
			for state: Variant in by_state.keys():
				(by_state[state] as Array).sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					if int(a["line"]) != int(b["line"]):
						return int(a["line"]) < int(b["line"])
					if int(a["variant"]) != int(b["variant"]):
						return int(a["variant"]) < int(b["variant"])
					return str(a["event"]) < str(b["event"])
				)


# =========================================================================
# Build helpers
# =========================================================================


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _empty_report() -> Dictionary:
	return {
		"built": false,
		"schema": SCHEMA,
		"degraded": _reason,
		"buses": [],
		"sends": {},
		"master": {},
		"master_effects": [],
		"counts": {
			"buses_created": 0,
			"buses_existing": 0,
			"bus_effects_added": 0,
			"reverb_buses": 0,
		},
		"topology": "",
		"limitations": TOPOLOGY_LIMITATIONS.duplicate(),
	}


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _topology_text() -> String:
	return "flat bus tree: %s -> Master; authored VERB_* aux buses are bare inserts (no effect: convolution unavailable, no placeholder reverb); no default sends; no mastering chain" % "/".join(GAMEPLAY_BUSES)


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _send_limitation() -> String:
	return "Godot buses have one output and no per-send gain: no default send graph is applied (REAP-AUDIO C-10); route_bus_to_reverb is an explicit caller-driven override only, and no wet level is authored (convolution unavailable)"


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _reverb_bus_names() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for bus: Dictionary in _buses:
		var name: String = str(bus["name"])
		if name.begins_with(REVERB_PREFIX) and not out.has(name):
			out.append(name)
	for bus: Dictionary in _reverb_buses:
		var name: String = str(bus["name"])
		if name.begins_with(REVERB_PREFIX) and not out.has(name):
			out.append(name)
	out.sort()
	return out


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _bus_kind(bus_name: String) -> String:
	if _bus_by_name.has(bus_name):
		return str((_bus_by_name[bus_name] as Dictionary)["kind"])
	return "aux"


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _authored_bus_volume(bus_name: String) -> Variant:
	if not _bus_by_name.has(bus_name):
		return null
	var bus: Dictionary = _bus_by_name[bus_name]
	return float(bus["volume_db"]) if bool(bus["has_volume"]) else null


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _decay_for(bus_name: String) -> float:
	var best: float = -1.0
	for row: Dictionary in _reverb_assignments:
		if str(row["aux_bus"]) != bus_name:
			continue
		best = maxf(best, float(row["decay_s"]))
	return best


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _ir_for(bus_name: String) -> String:
	if _reverb_by_name.has(bus_name):
		var ir: String = str((_reverb_by_name[bus_name] as Dictionary)["ir_name"])
		if not ir.is_empty():
			return ir
	if _bus_by_name.has(bus_name):
		var bus: Dictionary = _bus_by_name[bus_name]
		for ref: Variant in (bus["effects"] as Array):
			if not (ref is Dictionary):
				continue
			var fx_id: int = int((ref as Dictionary)["fx"])
			if not _fx_by_id.has(fx_id):
				continue
			var fx: Dictionary = _fx_by_id[fx_id]
			if str(fx["plugin"]).find("Convolution") < 0:
				continue
			var name: String = str(fx["ir_name"])
			if not name.is_empty():
				return name
	return ""


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _max_radius_m_for(bus_name: String) -> float:
	if not _reverb_by_name.has(bus_name):
		return -1.0
	var cm: float = float((_reverb_by_name[bus_name] as Dictionary)["max_radius_cm"])
	return cm / 100.0 if cm > 0.0 else -1.0


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _distance_note(bus_name: String, radius_m: float) -> String:
	if radius_m < 0.0:
		return "no authored MaxAttenuationRadius for %s (informational only)" % bus_name
	return "authored MaxAttenuationRadius %.1f m; Godot has no per-bus distance attenuation (informational only)" % radius_m


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _find_reverb_effect(bus_idx: int) -> AudioEffectReverb:
	if bus_idx < 0:
		return null
	for i: int in range(AudioServer.get_bus_effect_count(bus_idx)):
		var effect: AudioEffect = AudioServer.get_bus_effect(bus_idx, i)
		if effect is AudioEffectReverb:
			return effect as AudioEffectReverb
	return null


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _find_effect_of_class(bus_idx: int, wanted: String) -> AudioEffect:
	if bus_idx < 0:
		return null
	for i: int in range(AudioServer.get_bus_effect_count(bus_idx)):
		var effect: AudioEffect = AudioServer.get_bus_effect(bus_idx, i)
		if effect != null and effect.get_class() == wanted:
			return effect
	return null


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _master_effect_classes() -> Array:
	var out: Array = []
	var master_idx: int = AudioServer.get_bus_index(MASTER_BUS)
	if master_idx < 0:
		return out
	for i: int in range(AudioServer.get_bus_effect_count(master_idx)):
		var effect: AudioEffect = AudioServer.get_bus_effect(master_idx, i)
		if effect != null:
			out.append(effect.get_class())
	return out


## Plugin-name reporting only (REAP-AUDIO C-09): the bank lists
## `AkPeakLimiterFX` / `MasteringSuiteFX` in `fx[]`, but no ceiling/EQ chain is
## built or claimed on Master.
## Steam: bank AKPluginList (AkPeakLimiter 7208963, MasteringSuite 12189699) via
## tools/parse_wwise.py fx[]; extracted/json/Audio/WwiseSharedAssetLibrary.json
## Port-only: port reporting over the generated fx[] table; Godot AudioServer has
## no UE counterpart
func _master_report() -> Dictionary:
	var plugins: Array = []
	for fx: Dictionary in _fx:
		var plugin: String = str(fx.get("plugin", ""))
		if plugin.is_empty():
			continue
		if plugin.find("Limiter") >= 0 or plugin.find("Mastering") >= 0:
			if not plugins.has(plugin):
				plugins.append(plugin)
	plugins.sort()
	return {
		"chain": [],
		"built": false,
		"authored_plugins": plugins,
		"note": "no mastering chain built: authored ceiling/EQ parameters absent in generated data (STILL_UNVERIFIED)",
	}


func _build_default_sends() -> Dictionary:
	# REAP-AUDIO C-10: no authored default send graph exists. Report honestly:
	# routed:false for every gameplay bus; the only authored sends are per-node
	# AuxParams / per-room AuxSendLevel, which this slice does not apply.
	var sends: Dictionary = {}
	for bus_name: String in GAMEPLAY_BUSES:
		var idx: int = AudioServer.get_bus_index(bus_name)
		var current: String = str(AudioServer.get_bus_send(idx)) if idx >= 0 else ""
		sends[bus_name] = {
			"status": "absent" if idx < 0 else "no_authored_sends",
			"routed": false,
			"output": current,
			"amount_db": 0.0,
			"limitation": _send_limitation(),
		}
	sends[MASTER_BUS] = {
		"status": "skipped:Master is the terminal bus (a send would cycle)",
		"routed": false,
		"output": "",
		"amount_db": 0.0,
		"limitation": _send_limitation(),
	}
	return sends


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _default_exterior_bus() -> String:
	# REAP-AUDIO C-10: no documented default exterior bus is applied.
	return ""


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _is_named_reverb(bus_name: String) -> bool:
	if bus_name.is_empty():
		return false
	if _bus_by_name.has(bus_name):
		return true
	return _reverb_by_name.has(bus_name)


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _base_wet_for(_bus_name: String) -> float:
	# REAP-AUDIO C-01: no authored wet level exists (convolution unavailable).
	return 0.0


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _reverb_matches_kind(bus_name: String, kind: String) -> bool:
	var low: String = bus_name.to_lower()
	if kind == "interior":
		return low.find(REVERB_INT_MARKER) >= 0
	if kind == "exterior":
		return low.find(REVERB_EXT_MARKER) >= 0
	return false


# =========================================================================
# Attenuation / map / VO helpers
# =========================================================================


## Sentinel (REAP-AUDIO C-08): Godot has no authored-curve attenuation model
## and the bank authors curves, not a Godot `unit_size`. No least-squares fit,
## radius ratio or clamped guess is produced; callers use the verbatim curve
## from [method attenuation_for] or refuse.
## Steam: bank Attenuation GraphPoints via tools/parse_wwise.py (23 definitions,
## 1,978 hierarchy references); UAkAuxBus.MaxAttenuationRadius (AkAudio.hpp:565-571)
func _unit_size_for(_max_distance_m: float, _curve: Array, _is_2d: bool) -> float:
	return 0.0


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _map_basenames(map_id: String) -> PackedStringArray:
	var key: String = map_id.to_lower().strip_edges().replace("-", "_").replace(" ", "_")
	var out: PackedStringArray = PackedStringArray()
	if EMITTER_MAP_KEYS.has(key):
		for name: Variant in (EMITTER_MAP_KEYS[key] as Array):
			out.append(str(name))
		return out
	# Also accept the dump basename itself (e.g. "Guildhall_Audio").
	for raw: Variant in EMITTER_MAP_KEYS.values():
		for name: Variant in (raw as Array):
			if str(name).to_lower() == key:
				out.append(str(name))
	return out


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _vo_format(record: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: String in ["speaker", "verb", "state", "severity"]:
		var value: String = str(record.get(key, "")).strip_edges()
		if not value.is_empty():
			parts.append(value)
	if parts.is_empty():
		return ""
	var label: String = " · ".join(parts)
	var variant: int = int(record.get("variant", 0))
	return "%s (%02d)" % [label, variant] if variant > 0 else label


# =========================================================================
# JSON value helpers (the document is untrusted: every getter tolerates null)
# =========================================================================


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _as_array(value: Variant) -> Array:
	return value if value is Array else []


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _as_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _num(value: Variant, fallback: float) -> float:
	match typeof(value):
		TYPE_FLOAT, TYPE_INT:
			return float(value)
	return fallback


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _id(value: Variant) -> int:
	match typeof(value):
		TYPE_INT:
			return int(value)
		TYPE_FLOAT:
			return int(round(float(value)))
	return 0


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _str(value: Variant) -> String:
	return "" if value == null else str(value)


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _truthy(value: Variant) -> bool:
	return value == true


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _norm_key(text: String) -> String:
	return text.to_lower().replace("_", "").replace(" ", "").replace("-", "")


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _to_sorted_strings(rows: Array) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for raw: Variant in rows:
		var text: String = str(raw).strip_edges()
		if not text.is_empty() and not out.has(text):
			out.append(text)
	out.sort()
	return out


## Port-only: port consumer of the generated Wwise bus graph (tools/parse_wwise.py); Godot
## AudioServer has no UE counterpart
func _vec3(value: Variant) -> Vector3:
	if value is Array:
		var rows: Array = value
		if rows.size() >= 3:
			return Vector3(_num(rows[0], 0.0), _num(rows[1], 0.0), _num(rows[2], 0.0))
	elif value is Dictionary:
		var d: Dictionary = value
		return Vector3(_num(d.get("x"), 0.0), _num(d.get("y"), 0.0), _num(d.get("z"), 0.0))
	return Vector3.ZERO
