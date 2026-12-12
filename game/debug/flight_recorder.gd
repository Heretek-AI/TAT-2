extends Node
## FlightRecorder — opt-in telemetry autoload (Milestone 2).
##
## Enabled ONLY when the env var TAT2_TELEMETRY_LOG names a writable path,
## or a user arg --tat2-telemetry=<path> is supplied (same value forms as
## perf_profile's CLI parsing: user args after `--` win, then engine args).
## When disabled this autoload is a true no-op: _ready() returns before any
## timer, file, or viewport work is set up, so shipped/exported runs pay
## nothing but one env lookup at startup.
##
## When enabled it appends JSONL (one object per line) at 10 Hz plus on
## scene/camera/visual-state transitions:
##   {"type":"meta", ...}                       startup banner (path, version)
##   {"type":"sample","t":..,"scene":..,"cam":..,"pos":[..],"yaw":..,
##    "pitch":..,"fov":..,"fps":..,"draws":..,"prims":..,
##    "thief_vision":bool,"paused":bool,"clipped":[...]}
##   {"type":"transition","t":..,"event":"scene_changed","from":..,"to":..}
##   {"type":"transition","t":..,"event":"camera_fov","fov":..,"prev_fov":..}
## Clipped controls mirror build/qa/capture_e2e_parity.gd semantics: a
## visible Control whose global rect leaves the viewport. Zero entries is
## the pass condition used by Milestone 9.
##
## Log cleanly to the requested path only; never to user:// implicitly, so a
## stale env var cannot spray files into a player profile.

const ENV_TELEMETRY_LOG := "TAT2_TELEMETRY_LOG"
const ARG_PREFIX := "--tat2-telemetry="
const SAMPLE_HZ := 10.0
const SAMPLE_INTERVAL := 0.1

var _enabled: bool = false
var _log_path: String = ""
var _file: FileAccess = null
var _accum: float = 0.0
var _last_scene: String = ""
var _last_fov: float = -1.0
var _last_thief_vision: bool = false
var _last_paused: bool = false
var _samples: int = 0


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- env/arg-gated enable + meta banner (true no-op when
## disabled, header)
func _ready() -> void:
	_log_path = resolve_log_path()
	if _log_path == "":
		return
	_file = FileAccess.open(_log_path, FileAccess.WRITE_READ)
	if _file == null:
		push_warning("FlightRecorder: cannot open telemetry log '" + _log_path + "' (err " + str(FileAccess.get_open_error()) + "); recorder disabled")
		return
	_file.seek_end()
	_enabled = true
	_last_scene = _current_scene_name()
	_write({
		"type": "meta",
		"version": 1,
		"godot": Engine.get_version_info().get("string", ""),
		"sample_hz": SAMPLE_HZ,
		"path": _log_path,
	})


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- log close on teardown
func _exit_tree() -> void:
	if _file != null:
		_file.close()
		_file = null
	_enabled = false


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- 10 Hz sampler + transition flush (header contract)
func _process(delta: float) -> void:
	if not _enabled or _file == null:
		return
	_accum += delta
	# Transition events flush immediately even between samples.
	var scene_now := _current_scene_name()
	if scene_now != _last_scene:
		_write({
			"type": "transition", "t": _clock(),
			"event": "scene_changed", "from": _last_scene, "to": scene_now,
		})
		_last_scene = scene_now
	var cam := _active_camera()
	var fov_now: float = cam.fov if cam != null else -1.0
	if _last_fov >= 0.0 and absf(fov_now - _last_fov) > 0.01:
		_write({
			"type": "transition", "t": _clock(),
			"event": "camera_fov", "fov": fov_now, "prev_fov": _last_fov,
		})
	_last_fov = fov_now
	var tv: bool = _thief_vision_active()
	if tv != _last_thief_vision:
		_write({
			"type": "transition", "t": _clock(),
			"event": "thief_vision", "active": tv,
		})
		_last_thief_vision = tv
	var paused_now: bool = get_tree().paused
	if paused_now != _last_paused:
		_write({
			"type": "transition", "t": _clock(),
			"event": "paused", "active": paused_now,
		})
		_last_paused = paused_now
	if _accum < SAMPLE_INTERVAL:
		return
	_accum = fmod(_accum, SAMPLE_INTERVAL)
	_samples += 1
	var clipped: Array = clipped_controls(get_tree().root)
	_write({
		"type": "sample",
		"t": _clock(),
		"scene": scene_now,
		"cam": cam.name if cam != null else "",
		"pos": _vec(cam.global_position) if cam != null else [0.0, 0.0, 0.0],
		"yaw": rad_to_deg(cam.global_rotation.y) if cam != null else 0.0,
		"pitch": rad_to_deg(cam.global_rotation.x) if cam != null else 0.0,
		"fov": fov_now,
		"fps": Engine.get_frames_per_second(),
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"thief_vision": tv,
		"paused": paused_now,
		"clipped": clipped,
		"n": _samples,
	})


## Port-only: resolve_log_path() port glue helper; no shipped UFunction counterpart verified
static func resolve_log_path() -> String:
	## User-arg form wins over the env var; empty string means disabled.
	for arg in OS.get_cmdline_user_args():
		var a := str(arg)
		if a.begins_with(ARG_PREFIX):
			return a.substr(ARG_PREFIX.length()).strip_edges()
	for arg in OS.get_cmdline_args():
		var b := str(arg)
		if b.begins_with(ARG_PREFIX):
			return b.substr(ARG_PREFIX.length()).strip_edges()
	return OS.get_environment(ENV_TELEMETRY_LOG).strip_edges()


## Port-only: is_enabled() port glue helper; no shipped UFunction counterpart verified
func is_enabled() -> bool:
	return _enabled


## Visible Button/PanelContainer controls whose global rect extends
## beyond the viewport (with the harness's 4px tolerance). Mirrors
## capture_e2e_parity.gd `_controls_inside_viewport` exactly, except the
## viewport size comes from the live window instead of the hardcoded
## 1280x720 capture size. An empty array is the M9 pass condition.
## Steam: mirrors capture_e2e_parity.gd _controls_inside_viewport (doc above)
static func clipped_controls(root: Window) -> Array:
	var out: Array = []
	if root == null:
		return out
	_collect_clipped(root, Vector2(root.size), out)
	return out


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- visible-control-outside-viewport census
## (build/qa/capture_e2e_parity.gd semantics per header)
static func _collect_clipped(node: Node, vp_size: Vector2, out: Array) -> void:
	if node is Control:
		var c := node as Control
		if c.visible and c.is_visible_in_tree() and not _has_clipped_ancestor(c):
			var r: Rect2 = c.get_global_rect()
			if r.size.x > 0.5 and r.size.y > 0.5:
				if r.position.x < -4.0 or r.position.y < -4.0 \
						or r.end.x > vp_size.x + 4.0 or r.end.y > vp_size.y + 4.0:
					if c is Button or c is PanelContainer:
						out.append({
							"path": str(c.get_path()),
							"rect": [r.position.x, r.position.y, r.size.x, r.size.y],
						})
	for child in node.get_children():
		_collect_clipped(child, vp_size, out)


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- clipped-ancestor guard (ScrollContainer walk)
static func _has_clipped_ancestor(ctrl: Control) -> bool:
	var p: Node = ctrl.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- JSONL line writer
func _write(rec: Dictionary) -> void:
	if _file == null:
		return
	_file.store_line(JSON.stringify(rec))
	_file.flush()


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- monotonic ticks-msec clock (delta-aligned, header)
func _clock() -> float:
	# Monotonic-ish run clock; wall time is intentionally not recorded so
	# two runs align by delta, not by machine clock.
	return float(Time.get_ticks_msec()) / 1000.0


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- current scene name probe
func _current_scene_name() -> String:
	var cs: Node = get_tree().current_scene
	if cs != null:
		return str(cs.name)
	return "none"


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- viewport camera probe
func _active_camera() -> Camera3D:
	var vp := get_viewport()
	if vp == null:
		return null
	return vp.get_camera_3d()


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- XrayOverlay meta probe (autoload-free per body cite)
func _thief_vision_active() -> bool:
	# XrayOverlay autoload-free read: the overlay node sets a well-known
	# meta on the player/viewport when active. Cheap probe, no hard ref.
	var cs: Node = get_tree().current_scene
	if cs == null:
		return false
	var player: Node = cs.find_child("Player", true, false)
	if player == null:
		player = cs.find_child("*Thief*", true, false)
	if player != null and player.has_meta("thief_vision_active"):
		return bool(player.get_meta("thief_vision_active"))
	return false


## Port-only: opt-in telemetry autoload (Milestone 2 per header); ships no counterpart in the UE5.5
## game -- deletion-review entry -- Vector3 -> JSON array formatter
static func _vec(v: Vector3) -> Array:
	return [v.x, v.y, v.z]
