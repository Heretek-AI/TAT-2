extends Node

signal noise_emitted(origin: Vector3, loudness_meters: float, source: Node, tag: String)
## W6G rich emission. Keys:
##   origin: Vector3, base_loudness_m: float, loudness_m: float (final, surface
##   modified), source: Node, tag: String (emitter tag, unchanged), gait: String,
##   surface: String, surface_multiplier: float, stim_tag: String,
##   stim: Dictionary (normalised authored row or {}), emitted_ms: int
##   (monotonic Time.get_ticks_msec() at build_record; consumers may anchor
##   registration grace at emission instead of at first hear — see 06-03).
signal noise_record_emitted(record: Dictionary)

## Global acoustic stimulus bus connecting player/gadget noises to AI hearing.
## AudioManager mirrors these stimuli as 3D positional audio on the SFX bus;
## guard VO and footstep variation are layered there (PG-6 full audio runtime).
##
## Footstep-surface loudness (AU3 + DA_LoudnessModifiers). The surface now
## travels with an emitted noise: emit_noise(..., surface) multiplies the
## emitted loudness by GameData.get_surface_loudness(surface) from the authored
## AI/Data/DA_LoudnessModifiers table (Carpet/Foliage/Dirt 0.0, Glass/Stone/
## Metal 1.5, ...). Listeners (guards, HUD arcs) receive the already-modified
## value, so nobody applies the multiplier twice. Existing callers without a
## surface keep 1.0 (unmodified). An unknown surface (not a canonical authored
## name, not one of the seven AudioManager tokens, and not resolved by any
## SurfaceResolver name rule) warns once per distinct string (06-50) and keeps
## the 1.0 multiplier: fail-loud, not fail-closed, on the audio path. Legitimate
## no-DA-row physmats (Roofing/ShallowWater/Slime/ClimbablePipe, 06-58) resolve
## by name rule and therefore do not warn; their neutral 1.0 is authored.
##
## W6G authored hearing (S1a): every emission also produces a record carrying
## the resolved stim row from hearing.json (see src/ai/hearing_data.gd):
## authored MaxRange / Inner-Outer investigation ranges, severity, short/long
## behaviour, heard-by flags, query bitmask and the surface multiplier as its own
## field. `noise_emitted` keeps its exact 4-argument contract and its loudness
## value so existing listeners (AudioManager, HUD arcs, tests) are unchanged;
## `noise_record_emitted` is the richer signal AI hearing consumes. Tags with no
## honest authored row (guard_alert, smoke, ...; see HearingData.LEGACY_TAGS)
## resolve to an empty stim and stay on the legacy loudness path.
##
## STILL_UNVERIFIED decoupling (06-51, closure TERMINAL): for authored tags the
## emitter loudness is discarded for range purposes (the stim row's MaxRange
## governs; loudness only feeds the record's legacy fields), while legacy tags
## keep emitter loudness capped by the sense range. `FTATHearingEventStimSettings`
## (`TAT.hpp:1292-1304`) has no Loudness field; loudness reaches the native sense
## via `ClientHearingStimTriggered(stimTag, Loudness)` (`TAT.hpp:13010`) and its
## in-range decay law is in undumped native code — do not invent a curve here.
## STILL_UNVERIFIED step model (06-60, closure TERMINAL): consumers apply a pure
## step (full effect inside the effective radius, ignored outside); Inner/Outer
## investigation ranges govern the investigation target, not audibility. The
## record therefore carries no distance-decayed strength.

const HearingData: GDScript = preload("res://src/ai/hearing_data.gd")
const SurfaceResolver: GDScript = preload("res://src/stealth/surface_resolver.gd")
## AU3 footstep surfaces. Emitters pass one of these; AudioManager falls back
## to "wood" (Den interiors) when the surface is unknown.
const SURFACE_WOOD: String = "wood"
const SURFACE_STONE: String = "stone"
const SURFACE_CARPET: String = "carpet"
const SURFACE_METAL: String = "metal"
const SURFACE_WET: String = "wet"
const SURFACE_EARTH: String = "earth"
const SURFACE_GLASS: String = "glass"
const SURFACES: Array[String] = ["wood", "stone", "carpet", "metal", "wet", "earth", "glass"]

## The port emits one "footstep" tag at three gaits (crouch 1.5 m / walk 3.5 m /
## sprint 8.0 m; thief_character.gd). The shipped table authors two rows
## (Footstep.Walking 4 m Light, Footstep.Running 20 m Heavy), so the gait is
## resolved ONLY from the emitter's own flags (is_sprinting / is_crouching).
## 06-16/06-42: the old loudness-band fallback (>=6 m -> run, <=2 m -> crouch)
## was invented in the port — UE authors no loudness bands — and wrongly routed
## flag-less loud walkers to the Running stim (Heavy, own DT grace row) and
## quiet sprinters to Walking. It is removed. The live thief path passes
## source=self with both flags (thief_character.gd:2454), so it is unaffected;
## flag-less callers default to "walk" and warn once per process.

## W8: every record carries a monotonic `event_id` so listeners can tell "the
## same stimulus" from "another footstep" and share the authored reaction-role
## caps (AI.Stim.Hearing.* registrations, DT_ReactionEvents). The counter lives
## here (not in the AI) so a record built by a test and a record emitted by the
## bus share one id space.
static var _event_counter: int = 0
## 06-16: warn once when a flag-less emitter forces the "walk" default.
static var _gait_default_warned: bool = false
## 06-50: distinct unknown surface strings already warned about.
static var _unknown_surface_warned: Dictionary = {}


## Port-only: resets port event_id and warn-once latches; shipped
## ResetGlobalStimIDForInstigator is per-instigator (TAT.hpp:8127)
static func reset_event_counter() -> void:
	_event_counter = 0
	_gait_default_warned = false
	_unknown_surface_warned.clear()


## Port-only: port bus monotonic event_id counter (records + tests)
## (no shipped counterpart)
static func next_event_id() -> int:
	_event_counter += 1
	return _event_counter


## Port-only: seven-token membership check for emit_noise; no shipped helper
static func is_known_surface(surface: String) -> bool:
	return SURFACES.has(surface.to_lower().strip_edges())


## True when `surface` is an AudioManager token, a canonical DA_LoudnessModifiers
## name, or a name SurfaceResolver's rules classify (incl. the no-DA-row
## physmats Roofing/ShallowWater/Slime/ClimbablePipe, 06-58). Case-insensitive;
## accepts a bare token, an authored name, or a path/name text.
## Steam: TATHearingStimLoudnessModifiers /Game/AI/Data/DA_LoudnessModifiers
## (extracted/json/AI/Data/DA_LoudnessModifiers.json)
static func _is_recognised_surface(surface: String) -> bool:
	if surface.strip_edges() == "":
		return false
	if is_known_surface(surface):
		return true
	if SurfaceResolver.canonical(surface) != "":
		return true
	return SurfaceResolver.surface_from_name(surface) != ""


## 06-50: warn once per distinct unknown surface string; multiplier stays 1.0.
## Steam: TATHearingStimLoudnessModifiers /Game/AI/Data/DA_LoudnessModifiers
## (extracted/json/AI/Data/DA_LoudnessModifiers.json)
static func _warn_unknown_surface_once(surface: String) -> void:
	if _unknown_surface_warned.has(surface):
		return
	_unknown_surface_warned[surface] = true
	push_warning("[noise_bus] unknown surface '%s' passed to emit_noise; no DA_LoudnessModifiers row or name rule matches, using neutral 1.0 (06-50)" % surface)


## Gait of an emitter for the footstep stim lookup. Source flags win
## (is_sprinting -> "run", is_crouching -> "crouch"); a source with neither
## flag set — or no source at all — defaults to "walk" (06-16). Loudness NEVER
## infers gait: the pre-fix bands (>=6 run, <=2 crouch) were invented and are
## removed. `loudness_meters` is kept for signature compatibility only.
## Port-only: emitter gait flags select the authored footstep stim;
## shipped gait never comes from loudness bands
func resolve_gait(source: Node, loudness_meters: float) -> String:
	if source != null:
		if _typed_flag(source, "is_sprinting"):
			return "run"
		if _typed_flag(source, "is_crouching"):
			return "crouch"
	# Flag-less: default "walk" + warn once. The live thief passes source=self
	# with both flags (thief_character.gd:2454), so this only fires for test /
	# tool emitters that pass no node or a flag-less stub.
	if not _gait_default_warned:
		_gait_default_warned = true
		push_warning("[noise_bus] resolve_gait: emitter carries no is_sprinting/is_crouching gait flags (loudness %.2f m); defaulting gait to 'walk' (06-16: loudness bands were invented, get gait flags here)" % loudness_meters)
	return "walk"


## Port-only: duck-typed emitter flag read for resolve_gait; no shipped helper
static func _typed_flag(obj: Object, prop: String) -> bool:
	if obj == null:
		return false
	var value: Variant = obj.get(prop)
	return value is bool and value == true


## Builds the rich record without emitting it (tests and AI reuse). The bus keeps
## no state about the stimulus beyond the monotonic `event_id`, so two listeners
## receiving the same record agree on which event they are reacting to.
## Port-only: builds the rich NoiseBus record (event_id, emitted_ms, stim);
## shipped sense consumes FTATAINoiseEvent (TAT.hpp:271)
func build_record(
	origin: Vector3,
	loudness_meters: float,
	source: Node,
	tag: String,
	surface: String,
) -> Dictionary:
	var gait: String = resolve_gait(source, loudness_meters)
	var surface_mult: float = 1.0
	if surface.strip_edges() != "":
		if not _is_recognised_surface(surface):
			_warn_unknown_surface_once(surface)
		# Authored surface modifier: the value listeners receive is final.
		# Unknown / no-DA-row surfaces (Roofing/ShallowWater/Slime/
		# ClimbablePipe, 06-58) have no authored row and correctly get 1.0.
		surface_mult = GameData.get_surface_loudness(surface)
	# 06-02 (consumer half in reaction_roles, L1): the record's stim_tag is the
	# authored tag of the resolved row (HearingData.resolve_stim maps gait
	# "run" -> Footstep.Running via FOOTSTEP_STIM_BY_GAIT), and the row's
	# severity is carried unchanged (Running = Heavy in hearing.json). The
	# DT_FootstepStim_Running Light-severity inconsistency is DT-side and is
	# deliberately NOT overridden here.
	var stim: Dictionary = HearingData.resolve_stim(tag, gait)
	return {
		"event_id": next_event_id(),
		# 06-03: monotonic emission stamp so consumers may anchor reaction
		# grace at emission instead of at first hear. Additive field only;
		# claim_hearing's signature is unchanged (guard-side anchoring is an
		# L1 follow-up if it does not already consume this).
		"emitted_ms": Time.get_ticks_msec(),
		"origin": origin,
		"base_loudness_m": loudness_meters,
		"loudness_m": loudness_meters * surface_mult,
		"source": source,
		"tag": tag,
		"gait": gait,
		"surface": surface,
		"surface_multiplier": surface_mult,
		"stim_tag": str(stim.get("tag", "")),
		"stim": stim,
	}


## Steam: UFunction ReportNoiseEventWithLoudness stub @0x144f46ad0
## -> native @0x144f38f20 (docs/loop/cycle5/N1_NATIVE.md:42-44)
func emit_noise(
	origin: Vector3,
	loudness_meters: float,
	source: Node = null,
	tag: String = "generic",
	surface: String = "",
) -> void:
	if tag.strip_edges() == "":
		push_warning("[noise_bus] emit_noise called with empty tag; emitting unchanged (listeners resolve it as before)")
	var record: Dictionary = build_record(origin, loudness_meters, source, tag, surface)
	noise_emitted.emit(origin, float(record["loudness_m"]), source, tag)
	noise_record_emitted.emit(record)
