class_name AnimNotifyClock
extends RefCounted
## Polls an AnimationPlayer against the authored UE notify windows that the
## extractor recovered into `anims_meta.json` (RE-F-06/RE-F-12).
##
## UE fires FAnimNotifyEvents from the montage timeline. Godot cannot: the
## notifies are not in the GLB, and every animated state in the port is a
## hand-written AnimationPlayer state machine. The clock keeps the authored
## timing instead of a hand-coded constant: the owner arms it with the clip it
## just played, calls `poll(player.current_animation_position)` once per frame,
## and applies the gameplay effect when a window is returned. Nothing fires on
## arming, so an attack cannot damage on frame 0 (the RE-F-12 defect).
##
## Data source: GuardAnimationLibrary.load_meta()/get_notifies() (the single
## parsed copy of anims_meta.json). This helper only turns notify entries into
## [start, end] windows and tracks the crossing.
##
## Usage:
##   var clock := AnimNotifyClock.new()
##   clock.arm("AN_GuardEnforcer_Club_Attack_Light_A_Montage")
##   # every frame while that clip plays:
##   var window := clock.poll(player.current_animation_position)
##   if window != Vector2.ZERO and in_reach: apply_damage()

const HITBOX_CLASS := "AnimNotifyState_CombatHitbox"
## Authored MotionWarping state notify (REAP-MOTION): the 5 montage rows in
## GuardAnimationLibrary.MOTION_WARP_ROWS. Data seam only — poll_warp below
## never applies displacement.
## Steam: UAnimNotifyState_MotionWarping (tools/ue4ss/output/
##   CXXHeaderDump/MotionWarping.hpp:82-96); rows @extracted/json montages
##   cited in GuardAnimationLibrary.MOTION_WARP_ROWS (TAT.hpp:4696)
const MOTION_WARPING_CLASS := "AnimNotifyState_MotionWarping"
## Authored Wwise events carried on montages (FX-PARSE F3): payload Event
## names are the shipped event assets, never invented here.
const AK_EVENT_CLASS := "AnimNotify_AkPlayerEvent"
## Authored foot-contact events: the only per-foot timing the extract carries.
const FOOTSTEP_CLASSES: Array[String] = [
	"AnimNotify_Footstep_Previewable_C", "AnimNotify_Footstep",
]

var clip: String = ""
## Windows this clock watches, sorted by start. Empty when the clip has none.
var windows: Array[Vector2] = []
var _next: int = 0
var _last_pos: float = -1.0
## Generic Ak dispatch state (native recovery): authored AkPlayerEvent
## entries armed by arm_ak, fired once each by poll_ak. Separate cursor
## from the hitbox clock so one clock can arm both seams.
var _ak_events: Array = []
var _ak_next: int = 0
var _ak_last: float = -1.0


## Authored length in seconds for a clip basename from anims_meta.json, or
## -1.0 when the clip has no metadata entry.
## Steam: anims_meta clip meta (GuardAnimationLibrary.get_clip_meta; generated
## res://data/generated/anims_meta.json)
static func authored_length(clip_name: String) -> float:
	var meta: Dictionary = GuardAnimationLibrary.get_clip_meta(clip_name)
	if meta.is_empty():
		return -1.0
	return float(meta.get("length", -1.0))


## Windows of `notify_class` for a clip, clipped to the authored length and
## sorted by start. A montage whose own notify list carries no window falls
## back to the same-named sequence (UE authors combat hitboxes on the
## AnimSequence; the `_Montage` wrapper repeats only the audio/VO events --
## e.g. AN_GuardEnforcer_Club_Attack_Light_A* carries 9 hitbox states while
## its _Montage sibling has none).
## Steam: AnimNotifyState_CombatHitbox windows in anims_meta (generated
## res://data/generated/anims_meta.json)
static func windows_for(clip_name: String, notify_class: String = HITBOX_CLASS) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if clip_name == "":
		return out
	var found := _windows_once(clip_name, notify_class)
	if found.is_empty() and clip_name.ends_with("_Montage"):
		found = _windows_once(clip_name.trim_suffix("_Montage"), notify_class)
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return found


## Steam: AnimNotifyState_CombatHitbox windows in anims_meta (generated
## res://data/generated/anims_meta.json)
static func _windows_once(clip_name: String, notify_class: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var length: float = authored_length(clip_name)
	for n: Variant in GuardAnimationLibrary.get_notifies(clip_name):
		if not (n is Dictionary):
			continue
		var notify: Dictionary = n as Dictionary
		if str(notify.get("class", "")) != notify_class:
			continue
		var start: float = float(notify.get("time", 0.0))
		var dur: float = maxf(0.0, float(notify.get("duration", 0.0)))
		var end: float = start + dur
		if length > 0.0:
			start = clampf(start, 0.0, length)
			end = clampf(end, start, length)
		out.append(Vector2(start, end))
	return out


## The window's contact instant: midpoint between the first hitbox start and
## the last hitbox end. -1.0 when the clip authors no hitbox.
## Port-only: window-crossing computation over authored notify windows (no UE polling equivalent)
static func hit_time(clip_name: String) -> float:
	var w := windows_for(clip_name, HITBOX_CLASS)
	if w.is_empty():
		return -1.0
	var last_end: float = 0.0
	for win: Vector2 in w:
		last_end = maxf(last_end, win.y)
	return 0.5 * (w[0].x + last_end)


## Full hitbox span [first start, last end], or Vector2.ZERO when unauthored.
## Port-only: hit-span computation over authored notify windows
static func hit_span(clip_name: String) -> Vector2:
	var w := windows_for(clip_name, HITBOX_CLASS)
	if w.is_empty():
		return Vector2.ZERO
	var last_end: float = 0.0
	for win: Vector2 in w:
		last_end = maxf(last_end, win.y)
	return Vector2(w[0].x, last_end)


## Authored AkPlayerEvent entries for a clip, sorted by time, as
## {"event", "time", "duration"} dicts. `event` is the payload's authored
## Event property (empty when the notify authors only a BlueprintEvent --
## those resolve through other seams and are skipped here, never guessed).
## Same _Montage-to-sequence fallback as windows_for.
## Steam: AnimNotify_AkPlayerEvent Event payload in anims_meta (generated
## res://data/generated/anims_meta.json)
static func ak_events_for(clip_name: String) -> Array:
	var out: Array = []
	if clip_name == "":
		return out
	out = _ak_events_once(clip_name)
	if out.is_empty() and clip_name.ends_with("_Montage"):
		out = _ak_events_once(clip_name.trim_suffix("_Montage"))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("time", 0.0)) < float(b.get("time", 0.0)))
	return out


## Steam: AnimNotify_AkPlayerEvent Event payload in anims_meta (generated
## res://data/generated/anims_meta.json)
static func _ak_events_once(clip_name: String) -> Array:
	var out: Array = []
	for n: Variant in GuardAnimationLibrary.get_notifies(clip_name):
		if not (n is Dictionary):
			continue
		var notify: Dictionary = n as Dictionary
		if str(notify.get("class", "")) != AK_EVENT_CLASS:
			continue
		var payload_v: Variant = notify.get("payload", {})
		if not (payload_v is Dictionary):
			continue
		var ev: String = str((payload_v as Dictionary).get("Event", ""))
		if ev == "":
			continue
		out.append({
			"event": ev,
			"time": float(notify.get("time", 0.0)),
			"duration": float(notify.get("duration", 0.0)),
		})
	return out


## Arms the clock for `clip_name`. Returns the number of windows it will watch
## (0 means the caller must keep its non-animated fallback).
## Port-only: Godot AnimationPlayer polling clock arm (UE fires FAnimNotifyEvents natively)
func arm(clip_name: String, notify_class: String = HITBOX_CLASS) -> int:
	clip = clip_name
	windows = windows_for(clip_name, notify_class)
	_next = 0
	_last_pos = -1.0
	return windows.size()


## Port-only: polling-clock state accessor
func is_armed() -> bool:
	return not windows.is_empty()


## Advances to `position` (seconds into the armed clip) and returns the window
## whose start was crossed since the previous poll, or Vector2.ZERO. Loops are
## handled: a position that moves backwards rewinds the cursor. Overlapping
## windows (the club authors 9 concurrent hitbox states) collapse into one
## return per poll, earliest start first.
## Port-only: per-frame poll glue (UE notify firing has no Godot equivalent)
func poll(position: float) -> Vector2:
	if windows.is_empty():
		return Vector2.ZERO
	if position < _last_pos:
		_next = 0
	_last_pos = position
	if _next >= windows.size():
		return Vector2.ZERO
	var hit := Vector2.ZERO
	while _next < windows.size() and position >= windows[_next].x:
		if hit == Vector2.ZERO:
			hit = windows[_next]
		_next += 1
	return hit


## Port-only: polling-clock reset glue
func reset() -> void:
	clip = ""
	windows = []
	_next = 0
	_last_pos = -1.0
	_ak_events = []
	_ak_next = 0
	_ak_last = -1.0


## --- Generic Ak dispatch (native recovery) ---
## The guard attack tick already fires its montage Ak events inline; this
## is the reusable clock seam every other played montage/clip polls the
## same way: arm with the source clip (montage preferred via ak_events_for
## fallback), poll once per frame with the player position, fire the
## returned authored events. Nothing fires on arm (first event is at its
## authored time), and a backward position (loop/seek) rewinds the cursor
## on the Ak cursor's own last position (independent of the hitbox clock).
## Port-only: Wwise-event clock arm glue
func arm_ak(clip_name: String) -> int:
	clip = clip_name
	_ak_events = ak_events_for(clip_name)
	_ak_next = 0
	return _ak_events.size()


## Authored footstep-contact times (Footstep_Previewable_C / Footstep)
## for a clip, sorted; empty when unauthored. Same _Montage fallback.
## Steam: AnimNotify_Footstep times in anims_meta (generated res://data/generated/anims_meta.json)
static func footstep_times_for(clip_name: String) -> Array[float]:
	var out: Array[float] = []
	if clip_name == "":
		return out
	out = _footstep_times_once(clip_name)
	if out.is_empty() and clip_name.ends_with("_Montage"):
		out = _footstep_times_once(clip_name.trim_suffix("_Montage"))
	out.sort()
	return out


## Steam: AnimNotify_Footstep times in anims_meta (generated res://data/generated/anims_meta.json)
static func _footstep_times_once(clip_name: String) -> Array[float]:
	var out: Array[float] = []
	for n: Variant in GuardAnimationLibrary.get_notifies(clip_name):
		if not (n is Dictionary):
			continue
		var notify: Dictionary = n as Dictionary
		if not FOOTSTEP_CLASSES.has(str(notify.get("class", ""))):
			continue
		out.append(float(notify.get("time", 0.0)))
	return out


## Authored MotionWarping rows for a clip, verbatim from
## GuardAnimationLibrary.MOTION_WARP_ROWS (the anims_meta payload carries
## no MotionWarping windows, so the rows are carried as library data, not
## meta windows). [] == clip authors no warp notify (UNKNOWN, explicit).
## Steam: AnimNotifyState_MotionWarping rows @extracted/json montages
##   (CivMale Idle_03/04 Root x2, Hauntstable/Club Alarm StartPoint x2,
##   Climb_Ledge_Idle LedgeTarget Static (0,-40,185) CubicInOut)
static func warp_rows_for(clip_name: String) -> Array:
	return GuardAnimationLibrary.motion_warp_rows(clip_name)


## MotionWarping poll seam: returns the authored row with an explicit
## STILL_UNVERIFIED status (UNKNOWN when the clip authors no row). The
## native SkewWarp displacement is NOT applied here — poll() returning a
## window must never be read as a warp having happened. Callers keep
## their non-warped path until a native modifier body is dumped.
## Port-only: STILL_UNVERIFIED poll stub over authored warp rows (native
##   URootMotionModifier_SkewWarp body not in dumps; dossier §a3/a4)
## Steam: row data per warp_rows_for cites (TAT.hpp:4696; MotionWarping.hpp:166-172)
func poll_warp(clip_name: String, warp_target_name: String = "") -> Dictionary:
	return GuardAnimationLibrary.motion_warp_evaluation(clip_name, warp_target_name)


## Returns every authored Ak event whose time was crossed since the last
## poll (in time order). Empty array == fire nothing. Backward position
## rewinds (loop restart / seek), matching poll().
## Port-only: per-frame Wwise poll glue
func poll_ak(position: float) -> Array:
	var fired: Array = []
	if _ak_events.is_empty():
		return fired
	if position < _ak_last:
		_ak_next = 0
	_ak_last = position
	while _ak_next < _ak_events.size():
		var ak: Dictionary = _ak_events[_ak_next] as Dictionary
		if position < float(ak.get("time", 0.0)):
			break
		fired.append(ak)
		_ak_next += 1
	return fired
