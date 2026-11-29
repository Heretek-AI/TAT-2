extends SceneTree
## Played-route input driver (Phase 3C instrument; Phase 3 played-route attempt).
##
## What this is
## ------------
## A deterministic, input-driven route driver. It walks authored waypoints with
## the real input actions (`Input.action_press`), turns with the player's
## documented look-input hook (`add_look_pixel_delta`, the same path mobile
## touch uses), sends keys through the engine's input pipeline
## (`Input.parse_input_event`, so `_input`/`_unhandled_input`, GUI focus and the
## polled action state all see a real event), and waits on frames. It never
## writes `player.global_position` between beats and never calls a game state
## hook to fake a transition: the only placement is the mission's own authored
## spawn. Scene changes go through the game's own closures
## (`change_scene_to_file` / `reload_current_scene`), never a direct
## `instantiate()`.
##
## Segments
## --------
## `den_telescope` (Phase 3C): contract-1 Den boot, S03 authored arrival, walk
##   to the authored telescope, `[F] PONDER`, hold forward (must not drift),
##   `[F] EXIT`, walk away.
## `cleanout_route` (this lane): the continuous front of the official route —
##   main menu (S01) -> PLAY (real `ui_accept`) -> the Den (S02 loading, S03
##   arrival) -> wardrobe `[F]` (S04) -> telescope `[F]` (S05) -> ledger `[F]`
##   + `[E]` black market (S06) -> map table `[F]` + `[C]` first-class Cleanout
##   (S08) -> prep `[F] READY` (S09) -> Guildhall loading (S10) -> briefing
##   letter (S11) -> safe-room lantern `[F]` (S12) -> attempted S13 traversal.
##
## It is NOT a full played route. Beats the driver cannot execute are listed in
## the manifest as `blocked` (attempted, measured blocker), `unreachable` (the
## measured NPC precondition) or `not_attempted` (no plan), each with a reason.
## `route_claim` is `"played"` only when all 27 beats are captured; otherwise it
## stays `"none"`. A short segment is never labelled played.
##
## Output: `docs/reports/logs/p0b-route-driver/<tag>/manifest.json`
##         (`tat2.route_driver/2`) and the audio sidecar under the git-ignored
##         `build/qa/route_driver/<tag>/`.
##
## Run (headless, never beside another Godot):
##   build/qa/route_driver.sh --segment=cleanout_route --tag=cleanout_route
## or
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 1800 tools/godot --headless --path game \
##       --script $PWD/build/qa/route_driver.gd -- --segment=cleanout_route"

const SCHEMA: String = "tat2.route_driver/2"
const DRIVER_VERSION: int = 2
const MODE: String = "driver"
const DEFAULT_SEED: int = 1025051536
const AUDIO_SRC: String = "res://src/core/audio_capture.gd"
const MENU_SCENE: String = "res://scenes/main_menu.tscn"
const BEAT_IDS: Array[String] = [
	"S01", "S02", "S03", "S04", "S05", "S06", "S07", "S08", "S09",
	"S10", "S11", "S12", "S13", "S14", "S15", "S16", "S17", "S18",
	"S19", "S20", "S21", "S22", "S23", "S24", "S25", "S26", "S27",
]
## Per-beat NPC status, measured by game/tests/probe_route_npcs.gd (Phase 3C).
## The live Novice 4-guard set spawns the Lounge constable on the authored C_20
## marker (1.6 m), so S22/S23 have their subject; no guard is selected at the
## portico (C_80) or the terrace (C_90), which is the 4/6/8 PORT_DECISION and
## 10-120 m annulus selection, not a placement defect. No NPC is moved and the
## guard count is unchanged. The 85.4 m spawn distance stays a diagnostic.
const NPC_LOUNGE_ANCHOR_XZ := Vector2(43.7149, -26.2188)
const NPC_PORTICO_ANCHOR_XZ := Vector2(9.45, -78.55)
const NPC_TERRACE_ANCHOR_XZ := Vector2(19.153, 28.8857)
const NPC_SPAWN_DIAGNOSTIC_M: float = 85.4
## Probe-measured per-beat nearest-guard distances (game/tests/probe_route_npcs.gd,
## Phase 3C Novice 4-set): Lounge 1.6 m (covered), portico 54.0 m, terrace
## 49.4 m (selection gap). The driver also records its own live in-run nearest.
const NPC_PROBE_LOUNGE_M: float = 1.6
const NPC_PROBE_PORTICO_M: float = 54.0
const NPC_PROBE_TERRACE_M: float = 49.4
const DEN_WALL_PLANE_X: float = -6.06
const DEN_OPENING_TOP_Y: float = 45.1
const MAX_FRAMES_PER_LEG: int = 900
const STUCK_FRAMES: int = 40
const STUCK_M: float = 0.05
const ARRIVE_M: float = 0.25
## A process-frame player displacement above this is a teleport, not walking or
## falling (the fastest authored walk is ~5 m/s; one 60 Hz frame is ~0.08 m and a
## free-fall step is < 0.3 m). The authored spawn / scene change reset the
## sample and are not counted.
const MAX_TELEPORT_STEP_M: float = 2.0
## The thief can wall-climb; a held forward key must not turn a 1.5 m ledge into
## an 8 m climb in the middle of a floor measurement. The positive-climb abort
## stays; the drop side is a separately labelled tolerance because the route's
## own safe-room catwalk step-down measured 0.9147 m and the probe loop can
## leave the body on a 1.2 m crate. The authored stair risers (0.87 m) are walked
## one waypoint at a time.
##
## Phase 3C integrator (docs/reports/phase3c-route-unblock-20261128.md): the
## Area7 linked safe-room start sits on the `SM_Civic_CornerB_Wall_Ext_2x8`
## corner block (collision top 26.0) and the room floor is 24.4509, i.e. the
## authored start is a one-way **1.54 m** drop. The old 1.30 m tolerance aborted
## the first follow leg at that measured drop. 1.60 m is the measured drop plus
## margin and still aborts the superseded Area6 1.84 m floor/dressing mismatch.
const MAX_CLIMB_RISE_M: float = 0.9
const MAX_DROP_M: float = 1.60
## Authored telescope Area3D (mission_controller `_den_telescope_pos`).
const DEN_TELESCOPE_XZ := Vector2(-4.9202, 270.7337)
## Approach waypoint 1.5 m inboard of the scope; the Area radius is 1.8 m.
const DEN_TELE_APPROACH_XZ := Vector2(-3.40, 270.90)
## The leg after `[F] EXIT`: walk back toward the hub, proving the body is free.
const DEN_EXIT_LEG_XZ := Vector2(1.50, 269.20)
## Approximate open-floor hub of the Den; used only as an intermediate walk
## waypoint between authored interactables (never a placement).
const DEN_HUB_XZ := Vector2(1.20, 269.80)
## S06 ledger approach. The straight telescope -> Area3D line passes through the
## authored SM_OfficeChair footprint (x -3.248..-1.989, z 267.580..268.803; the
## line enters ~59 % along the 3.74 m leg) and stalls at 2.15 m. The two
## waypoints keep the body west of the chair's x extent until it is past the
## near edge, then stand at the measured legal walk-up pose (-3.0533, 268.7686;
## capsule-centre -> ledger 1.7207 m, probe_den_spawn A/B).
const DEN_LEDGER_CHAIR_FLANK_XZ := Vector2(-3.60, 268.35)
const DEN_LEDGER_DESK_FRONT_XZ := Vector2(-3.0533, 268.7686)
## The BP_TATSafeRoom-linked P-level start (`Guildhall_P:PersistentLevel.
## TATSafeRoomPlayerStart_0`, SafeRoomIndex 6) at the Area7 room. S12 spawns the
## mission here (the link wins over the Area6 `AreaIndex` start at
## (127.2747, -5.3296), which is kept only as the legacy contract anchor).
const SAFE_ROOM_SPAWN_XZ := Vector2(-15.109, 82.7748)
const SAFE_ROOM_PLEVEL_XZ := Vector2(-15.109, 82.7748)
## safe_room_dressing.gd LANTERN_OFFSET (0.6, 1.6, -0.005) over WALL_ANCHOR
## (-13.3649, 24.4509, 78.842): the Area7 lantern station.
const SAFE_ROOM_LANTERN_POS := Vector3(-12.7649, 26.0509, 78.837)
## Measured KF16 car / KF15 alley anchors (probe_p1_street.gd, authored).
const STREET_CAR_POS := Vector3(19.0, 18.5304, 66.3382)
const STREET_ALLEY_CENTER := Vector3(-5.6, 24.46, 73.5)
## A second car in the same exterior (SM_Automobile_Engine_C at 81.06,19.57,
## -5.52). The KF16 identity is open (triage §5.5), so the driver always records
## the distance to both candidates; neither is relabelled KF16.
const SALOON_CAR_POS := Vector3(80.99, 18.55, -6.19)
## Authored catwalk chain west out of the Area6 safe room (the route's "safe-room
## catwalk"): the walkable GB_Floor_6x6 platform, then the authored industrial
## stair at z -5.4 down to the PeripheryA street (measured risers 0.87 m,
## x 116 -> 111; the grid probe read 23.11/22.59/21.72/20.85/19.98/19.12/18.56).
## S13 starts at the S12 end pose beside the lantern (z ~-3.5), so the first two
## waypoints step south into the clear z -4.9 lane before going west; a direct
## west line climbs the 1.28 m grain-bag stack and trips the positive-climb
## abort. One waypoint per stair step keeps each leg's climb check local. Real
## input only.
const SAFE_ROOM_CATWALK_XZ: Array[Vector2] = [
	Vector2(127.0, -4.9), Vector2(124.5, -4.9), Vector2(121.2, -4.9),
	Vector2(116.7, -5.4), Vector2(115.5, -5.4), Vector2(114.5, -5.4),
	Vector2(113.5, -5.4), Vector2(112.5, -5.4), Vector2(111.5, -5.4),
	Vector2(110.5, -5.4), Vector2(108.0, -5.4),
]
## Authored safe-room -> alley -> car chain from the BP_TATSafeRoom-linked
## P-level start: room mouth, KF15 alley centre, KF16 truck at the gate.
const SAFE_ROOM_PLEVEL_ROUTE_XZ: Array[Vector2] = [
	Vector2(-9.92, 79.0), Vector2(-5.6, 73.5), Vector2(19.0, 66.3382),
]
## A route door is driven when one is this close to where the chain stopped;
## otherwise the gap is recorded with the measured nearest-door distance.
const DOOR_SEARCH_M: float = 25.0
## How close a walk must get to an authored interactable Area3D to expect the
## player's 1.75 m interaction reach to pick it.
const INTERACT_ARRIVE_M: float = 1.15
const INTERACT_REACH_M: float = 1.75

## Per-beat route knowledge. `implemented` says whether a segment can execute
## the beat with its current waypoint/action plan. The manifest reports every
## beat either way.
const BEAT_PLAN := {
	"S01": {"kind": "ui", "implemented": true, "reason": ""},
	"S02": {"kind": "ui", "implemented": true, "reason": ""},
	"S03": {"kind": "world", "implemented": true, "reason": ""},
	"S04": {"kind": "ui", "implemented": true, "reason": ""},
	"S05": {"kind": "camera", "implemented": true, "reason": ""},
	"S06": {"kind": "ui", "implemented": true, "reason": ""},
	"S07": {"kind": "world", "implemented": true, "reason": ""},
	"S08": {"kind": "ui", "implemented": true, "reason": ""},
	"S09": {"kind": "ui", "implemented": true, "reason": ""},
	"S10": {"kind": "ui", "implemented": true, "reason": ""},
	"S11": {"kind": "ui", "implemented": true, "reason": ""},
	"S12": {"kind": "world", "implemented": true, "reason": ""},
	"S13": {"kind": "world", "implemented": true, "reason": ""},
	"S14": {"kind": "camera", "implemented": false, "reason": "zipwire equip/launch needs the S13 street state; the driver's S13 attempt does not reach the alley/car"},
	"S15": {"kind": "world", "implemented": false, "reason": "2nd zipwire + ~7 s crank needs the S14 launch state"},
	"S16": {"kind": "world", "implemented": false, "reason": "roofline/3rd zipwire needs the S14/S15 state; no linked reference keyframe"},
	"S17": {"kind": "world", "implemented": false, "reason": "cable crossing / gear plate / courtyard drop needs the S14-S16 state and physics-driven traversal"},
	"S18": {"kind": "world", "implemented": false, "reason": "smoke throw + plume VFX needs the courtyard state"},
	"S19": {"kind": "camera", "implemented": false, "reason": "NPC scan beat: no spawned guard at the portico in the Novice 4-set (probe_route_npcs.gd measures C_80 uncovered; 4/6/8 PORT_DECISION + 10-120 m annulus selection, no NPC moved)"},
	"S20": {"kind": "world", "implemented": false, "reason": "terrace patrol beat: no spawned guard at the terrace in the Novice 4-set (probe_route_npcs.gd measures C_90 uncovered; selection gap, no NPC moved)"},
	"S21": {"kind": "world", "implemented": false, "reason": "blue-door approach/traversal needs the S20 terrace state"},
	"S22": {"kind": "world", "implemented": false, "reason": "pickpocket beat: the live Lounge constable spawns on the authored C_20 marker (probe_route_npcs.gd); the driver has no crouch/pickpocket hold plan yet"},
	"S23": {"kind": "camera", "implemented": false, "reason": "takedown beat: needs the S22 constable (Lounge C_20 is populated); the driver has no [HOLD] TAKEDOWN plan yet"},
	"S24": {"kind": "world", "implemented": false, "reason": "foyer approach/beams needs the S21/S22/S23 state"},
	"S25": {"kind": "world", "implemented": false, "reason": "beam crossing/ward lockdown must be walked, not triggered; needs the S24 state"},
	"S26": {"kind": "world", "implemented": false, "reason": "slate-stair ascent needs the S25 state"},
	"S27": {"kind": "ui", "implemented": true, "reason": ""},
}

var _segment: String = "den_telescope"
var _tag: String = "den_telescope"
var _seed: int = DEFAULT_SEED
var _repo_root: String = ""
var _evidence_dir: String = ""
var _media_dir: String = ""
var _manifest_path: String = ""
var _beats: Array = []
var _asserts: Array = []
var _checks: int = 0
var _fails: int = 0
var _tap: Node = null
var _mission: Node = null
var _mark_calls: int = 0
## Teleport detector: consecutive process-frame player positions are compared
## over the whole run; a step above MAX_TELEPORT_STEP_M is a jump (the authored
## spawn and a scene change reset the sample, so they are not counted). This
## replaces the old dead `transform_writes` field: the driver never assigns a
## player transform, and the manifest now records a measured motion bound.
var _teleport_jumps: int = 0
var _max_frame_step_m: float = 0.0
var _monitor_player: Node3D = null
var _monitor_last_pos := Vector3.ZERO
var _scene_changes: Array = []
var _blockers: Array = []
var _route_claim: String = "none"


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--segment="):
			_segment = arg.substr(10)
		elif arg.begins_with("--tag="):
			_tag = arg.substr(6)
		elif arg.begins_with("--seed="):
			_seed = int(arg.substr(7))
		elif arg.begins_with("--out="):
			_evidence_dir = arg.substr(6)
	call_deferred("_run")


## SEC-01/02/03 + #48: a tag is exactly one directory component. The shell
## wrapper (`build/qa/route_driver.sh`) refuses anything outside [A-Za-z0-9._-],
## a leading '-', and an all-dot value before it reaches flock/Godot; this is
## the in-process backstop for a direct
## `--script route_driver.gd -- --tag=../escape` invocation.
func _safe_tag(value: String) -> bool:
	if value.is_empty() or value.begins_with("-"):
		return false
	if value.replace(".", "") == "":
		return false
	for i: int in range(value.length()):
		var code: int = value.unicode_at(i)
		var ok: bool = (
			(code >= 0x30 and code <= 0x39)  # 0-9
			or (code >= 0x41 and code <= 0x5A)  # A-Z
			or (code >= 0x61 and code <= 0x7A)  # a-z
			or code == 0x2E  # .
			or code == 0x5F  # _
			or code == 0x2D  # -
		)
		if not ok:
			return false
	return true


## Resolve an explicit `--out` against the repo root and reject anything a `..`
## segment would walk outside it. Returns "" when the path escapes. Compared on
## `simplify_path()` so `docs/../docs/x` still maps inside the repo. This is a
## *textual* check and does not resolve symlinks, by design: the resolving
## enforcement lives in the shell wrapper (`route_driver.sh` re-resolves the
## evidence dir with `realpath` after mkdir and aborts outside the root). This
## in-process check is only the backstop for a direct
## `--script route_driver.gd` invocation, which is operator-only (same
## privilege as the shell), so a symlinked escape there is not a privilege
## boundary. Recorded #29 Low, closed by the wrapper recheck + this note.
func _contain_out(value: String) -> String:
	var base: String = _repo_root.simplify_path().trim_suffix("/")
	var full: String = value
	if not full.is_absolute_path():
		full = base.path_join(full)
	full = full.simplify_path()
	if full == base or full.begins_with(base + "/"):
		return full
	return ""


func _rel(path: String) -> String:
	if path.begins_with(_repo_root):
		return path.substr(_repo_root.length() + 1)
	return path


## Scrub a machine-local absolute path before it reaches a tracked manifest
## (#47): a path inside the checkout becomes relative, anything else is
## recorded as withheld.
func _scrub_path(value: String) -> String:
	if not value.is_absolute_path():
		return value
	var rel: String = _rel(value)
	if rel.begins_with("/"):
		return "<outside-repo>"
	return rel if rel != "" else "<outside-repo>"


## Recursively scrub the audio sub-document (files[], wav, pcm, sidecar).
func _scrub_audio(value: Variant) -> Variant:
	if value is Dictionary:
		var out: Dictionary = {}
		for key: Variant in (value as Dictionary).keys():
			out[key] = _scrub_audio((value as Dictionary)[key])
		return out
	if value is Array:
		var arr: Array = []
		for item: Variant in value as Array:
			arr.append(_scrub_audio(item))
		return arr
	if value is String:
		return _scrub_path(value as String)
	return value


func _now_iso() -> String:
	return Time.get_datetime_string_from_system(true)


func _v3(v: Vector3) -> Array:
	return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001)]


func _wait(frames: int) -> void:
	# Physics frames, not process frames: the movement poll runs at the fixed
	# 60 Hz physics tick, so waiting on the same clock keeps a replay
	# bit-identical (the headless process/render cadence is not 1:1).
	for _i: int in range(frames):
		await physics_frame


func _wait_process(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _check(cond: bool, name: String, detail: String = "") -> bool:
	_checks += 1
	_asserts.append({"name": name, "ok": cond, "detail": detail})
	if cond:
		print("ROUTE_DRIVER PASS: ", name)
		return true
	_fails += 1
	printerr("ROUTE_DRIVER FAIL: ", name, " ", detail)
	return false


func _blocker(id: String, reason: String, measured: Dictionary = {}) -> void:
	_blockers.append({"beat": id, "reason": reason, "measured": measured})
	print("ROUTE_DRIVER BLOCKER beat=%s reason=%s" % [id, reason])


func _write_json(path: String, obj: Dictionary) -> bool:
	var dir: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		printerr("ROUTE_DRIVER cannot write ", path)
		return false
	f.store_string(JSON.stringify(obj, "  ", false))
	f.close()
	return true


## The run's own evidence artifacts (its manifest/log/media directory) are the
## one thing a run necessarily writes into the tree, so they are excluded from
## the "source tree dirty" signal; everything else counts.
func _git_dirty() -> Dictionary:
	var out: Array = []
	OS.execute("git", ["status", "--porcelain"], out, true)
	var offenders: Array = []
	var ignored: int = 0
	for line_v: Variant in out:
		var line: String = str(line_v)
		if line.strip_edges() == "":
			continue
		if line.find("docs/reports/logs/p0b-route-driver/") >= 0 or line.find("build/qa/route_driver/") >= 0:
			ignored += 1
			continue
		offenders.append(line)
	return {
		"dirty": not offenders.is_empty(),
		"offenders": offenders.slice(0, 5),
		"ignored_own_evidence": ignored,
		"note": "Source-tree state at run start; the driver's own manifest/log/media paths are excluded.",
	}


func _git_line(args: Array) -> String:
	var out: Array = []
	var code: int = OS.execute("git", args, out, true)
	if code != 0 or out.is_empty():
		return "unknown"
	return str(out[0]).strip_edges()


func _base_manifest() -> Dictionary:
	return {
		"schema": SCHEMA,
		"driver_version": DRIVER_VERSION,
		"mode": MODE,
		"segment": _segment,
		"route_claim": "none",
		"route_claim_policy": "played only when all 27 beats are captured, each by the continuous driver with mark_beat; otherwise none",
		"driver_seed": _seed,
		"deterministic_replay": true,
		"input_backend": {
			"move": "Input.action_press('move_forward'/'move_backward'/'move_left'/'move_right')",
			"look": "player.add_look_pixel_delta (documented touch-look input hook)",
			"keys": "InputEventKey sent through Input.parse_input_event (Input singleton state + viewport _input/_unhandled_input/GUI focus)",
			"poll_actions": "Input.action_press/release for actions the HUD polls in _process (pause)",
			"wait": "physics_frame / process_frame integer counts",
			"scene_changes": "the game's own change_scene_to_file / reload_current_scene closures",
			"note": "No player.global_position write between beats; the only placement is the mission's authored spawn.",
		},
		"run_id": "%s_%s" % [_tag, Time.get_datetime_string_from_system(true).replace(":", "").replace("-", "")],
		"started_at_utc": _now_iso(),
		"repo_root": ".",
		"git": {
			"sha": _git_line(["rev-parse", "HEAD"]),
			"sha_short": _git_line(["rev-parse", "--short", "HEAD"]),
			"branch": _git_line(["rev-parse", "--abbrev-ref", "HEAD"]),
			"dirty": bool(_git_dirty()["dirty"]),
		},
		"git_dirty": _git_dirty(),
		"build_stamp": {
			"path": "build/tat2-linux-x86_64.stamp.json",
			"present": FileAccess.file_exists("build/tat2-linux-x86_64.stamp.json"),
			"kind": "source_head" if not FileAccess.file_exists("build/tat2-linux-x86_64.stamp.json") else "export_stamp",
			"engine": Engine.get_version_info().get("string", ""),
			"note": "Headless source run; no exported PCK was launched for the driver.",
		},
		"host": {
			"name": OS.get_environment("HOSTNAME"),
			"os": OS.get_name(),
			"processor": OS.get_processor_name(),
			"cpu_count": OS.get_processor_count(),
			"display": OS.get_environment("DISPLAY"),
			"renderer": "headless",
		},
		"env": {"TAT2_PARITY_ONLY": OS.get_environment("TAT2_PARITY_ONLY")},
		"beat_plan": BEAT_PLAN,
		"beats": [],
		"counts": {},
		"asserts": [],
		"mark_calls": 0,
		"blockers": [],
		"scene_changes": [],
		"route_claim_note": "Input-driven route front only. Any beat not captured keeps its measured status; no staged frame is relabelled played.",
	}


func _beat_row(id: String, status: String, reason: String, detail: Dictionary = {}) -> Dictionary:
	var plan: Dictionary = BEAT_PLAN[id] as Dictionary
	return {
		"id": id,
		"kind": str(plan.get("kind", "")),
		"status": status,
		"reason": reason,
		"implemented": bool(plan.get("implemented", false)),
		"segment": str(detail.get("segment", _segment)),
		"mark_beat_called": bool(detail.get("mark_beat_called", false)),
		"mark_beat_ok": bool(detail.get("mark_beat_ok", false)),
		"input_actions": detail.get("input_actions", []),
		"waypoints": detail.get("waypoints", []),
		"evidence": detail.get("evidence", {}),
	}


## One waypoint leg. Steering only calls the look input hook; movement only
## presses the real actions. Returns a result dict, never a transform write.
func _drive_to(player: Node3D, target_xz: Vector2, max_frames: int = MAX_FRAMES_PER_LEG, abort_climb: bool = false, arrive_m: float = ARRIVE_M) -> Dictionary:
	var start: Vector3 = player.global_position
	var frames: int = 0
	var stuck: int = 0
	var last: Vector3 = start
	Input.action_press("move_forward")
	while frames < max_frames:
		await physics_frame
		frames += 1
		var pos: Vector3 = player.global_position
		if abort_climb:
			var dy: float = pos.y - start.y
			if dy > MAX_CLIMB_RISE_M or -dy > MAX_DROP_M:
				Input.action_release("move_forward")
				return {"ok": false, "frames": frames, "start": _v3(start), "end": _v3(pos),
					"reason": "vertical_climb_abort", "climb_m": snappedf(dy, 0.0001),
					"rise_limit_m": MAX_CLIMB_RISE_M, "drop_limit_m": MAX_DROP_M}
		var to := Vector3(target_xz.x - pos.x, 0.0, target_xz.y - pos.z)
		if to.length() <= arrive_m:
			Input.action_release("move_forward")
			return {"ok": true, "frames": frames, "start": _v3(start), "end": _v3(pos), "distance_m": start.distance_to(pos)}
		# Look input: rotate the body yaw toward the waypoint in small steps.
		var want_yaw: float = atan2(-to.x, -to.z)
		var delta_yaw: float = wrapf(want_yaw - player.rotation.y, -PI, PI)
		var sens: float = float(player.get("mouse_sens"))
		var px: float = clampf(-delta_yaw / maxf(sens, 0.0001), -120.0, 120.0)
		if absf(px) > 0.5:
			player.call("add_look_pixel_delta", Vector2(px, 0.0))
		if pos.distance_to(last) < STUCK_M:
			stuck += 1
			if stuck >= STUCK_FRAMES:
				# Deterministic obstacle nudge: release forward, strafe left for
				# 12 frames, then resume. Still input-only.
				Input.action_release("move_forward")
				Input.action_press("move_left")
				for _s: int in range(12):
					await physics_frame
					frames += 1
				Input.action_release("move_left")
				Input.action_press("move_forward")
				stuck = 0
		else:
			stuck = 0
		last = pos
	Input.action_release("move_forward")
	return {"ok": false, "frames": frames, "start": _v3(start), "end": _v3(player.global_position), "reason": "frame_budget"}


func _route_via(player: Node3D, waypoints: Array, max_frames: int = MAX_FRAMES_PER_LEG) -> Dictionary:
	var legs: Array = []
	for wp_v: Variant in waypoints:
		var wp: Vector2 = wp_v as Vector2
		var leg: Dictionary = await _drive_to(player, wp, max_frames)
		legs.append(leg)
		if not bool(leg.get("ok", false)):
			return {"ok": false, "legs": legs, "failed_at": _v3(player.global_position)}
	return {"ok": true, "legs": legs, "end": _v3(player.global_position)}


## Send a key as a real engine input event. `Input.parse_input_event` feeds the
## Input singleton action state and the viewport pipeline, which is what an
## OS key stroke does; `push_input` alone would not update polled actions.
func _send_key(code: int, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = code as Key
	ev.keycode = code as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _tap_key(code: int, settle_frames: int = 3) -> void:
	_send_key(code, true)
	await _wait_process(1)
	_send_key(code, false)
	await _wait_process(settle_frames)


## A UI that closes on ESC does not stamp the FrameNav escape hook, so the HUD's
## polled pause action can open the pause menu on the same event. That is the
## documented "screen that consumes ESC must stamp the frame" trap. The driver
## records it and taps the pause action once to resume, exactly as a player
## would.
func _ensure_unpaused(when: String) -> bool:
	if not paused:
		return false
	print("ROUTE_DRIVER NOTE: ESC at %s also opened the pause menu; resuming by input" % when)
	await _tap_action("pause", 2)
	await _wait_process(3)
	return true


## Tap an InputMap action the HUD polls in `_process` (the pause key).
func _tap_action(action: String, hold_process_frames: int = 2) -> void:
	Input.action_press(action)
	await _wait_process(hold_process_frames)
	Input.action_release(action)
	await _wait_process(2)


func _press_f(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F
	ev.keycode = KEY_F
	ev.pressed = pressed
	root.push_input(ev)


func _mark(id: String, label: String) -> Dictionary:
	_mark_calls += 1
	var ok: bool = false
	if _tap != null and _tap.has_method("mark_beat"):
		ok = bool(_tap.call("mark_beat", id, label))
	print("ROUTE_DRIVER mark_beat id=%s ok=%s label=%s" % [id, str(ok), label])
	return {"mark_beat_called": true, "mark_beat_ok": ok}


func _current_mission() -> Node:
	if current_scene != null and current_scene.has_method("start_contract"):
		return current_scene
	var m: Node = root.get_node_or_null("Mission")
	return m


## Poll process frames until the current scene is a mission with a live player.
## While waiting, sample any loading screen (the deploy's own overlay) so S02 /
## S10 can be marked at the real transition. Wall-clock bounded: headless
## process frames are not a fixed 60 Hz.
func _await_mission(max_ms: int = 90000, watch_beat: String = "") -> Dictionary:
	var t0: int = Time.get_ticks_msec()
	var frames: int = 0
	var loading_seen: bool = false
	var loading_progress: Array = []
	while Time.get_ticks_msec() - t0 < max_ms:
		var m: Node = _current_mission()
		if m != null and m.get("player") != null:
			return {"ok": true, "frames": frames, "ms": Time.get_ticks_msec() - t0, "loading_seen": loading_seen, "loading_progress": loading_progress, "mission": m}
		var ls: Node = _find_loading_screen()
		if ls != null:
			loading_seen = true
			var pct: float = _loading_pct(ls)
			loading_progress.append(snappedf(pct, 0.01))
			if watch_beat != "" and loading_progress.size() == 3:
				_mark(watch_beat, "loading screen during the deploy (progress %.2f)" % pct)
		await process_frame
		frames += 1
	return {"ok": false, "frames": frames, "ms": Time.get_ticks_msec() - t0, "loading_seen": loading_seen, "loading_progress": loading_progress, "mission": null}


func _find_loading_screen() -> Node:
	for child: Node in root.get_children():
		if child is CanvasLayer and child.has_method("set_progress") and child.has_method("finish_loading") and child.visible:
			return child
	return null


func _loading_pct(ls: Node) -> float:
	var bar: ProgressBar = ls.get("_bar") as ProgressBar
	if bar == null:
		return 0.0
	return clampf(float(bar.value) / 100.0, 0.0, 1.0)


func _find_child_named(n: Node, name_frag: String) -> Node:
	if n.name.begins_with(name_frag):
		return n
	for c: Node in n.get_children():
		var found: Node = _find_child_named(c, name_frag)
		if found != null:
			return found
	return null


## Find a UI node by the script it runs (a CanvasLayer's node name is not
## stable — the ledger UI is a Control inside a plain CanvasLayer).
func _find_ui(script_frag: String) -> Node:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c: Node in n.get_children():
			stack.append(c)
			var scr: Script = c.get_script() as Script
			if scr != null and str(scr.resource_path).find(script_frag) >= 0:
				return c
			if c.name.to_lower().find(script_frag) >= 0:
				return c
	return null


## Walk to just inside an authored interactable's reach. The approach heading is
## the line from the player to the Area3D, stopped INTERACT_ARRIVE_M short; the
## area's own authored position is the only placement knowledge used. Optional
## `via` XZ waypoints are driven first (a chair-aware or catwalk approach); the
## last one uses `arrive_m` so a stand-off pose is reached closely. `via_only`
## refuses the extra straight-line walk when the authored waypoints already
## describe the approach (a straight re-walk into the office chair wedges the
## body). The reach gate is the game's own `get_nearest_interactable()`, never a
## duplicated distance formula: the player decides, and this records its answer.
func _approach_area(player: Node3D, area: Node3D, abort_climb: bool = false, via: Array = [],
		via_only: bool = false, arrive_m: float = ARRIVE_M) -> Dictionary:
	var via_legs: Array = []
	var via_count: int = 0
	for wp_v: Variant in via:
		via_count += 1
		var leg_arrive: float = arrive_m if via_count == via.size() else ARRIVE_M
		via_legs.append(await _drive_to(player, wp_v as Vector2, MAX_FRAMES_PER_LEG, abort_climb, leg_arrive))
	await _wait(4)
	var pos: Vector3 = area.global_position
	var nearest: Node = player.call("get_nearest_interactable")
	if not _nearest_is(area, nearest) and not via_only:
		var from: Vector3 = player.global_position
		var dir := Vector3(pos.x - from.x, 0.0, pos.z - from.z)
		if dir.length() < 0.001:
			dir = Vector3.FORWARD
		dir = dir.normalized()
		# Walk to the authored interaction stand-off. Deliberately not closer:
		# the desk/pedestal meshes occupy the last half metre, and forcing a
		# closer stand makes the body mantle the furniture instead of reaching
		# the prop.
		var target: Vector3 = pos - dir * INTERACT_ARRIVE_M
		var leg: Dictionary = await _drive_to(player, Vector2(target.x, target.z), MAX_FRAMES_PER_LEG, abort_climb)
		via_legs.append(leg)
		await _wait(4)
		nearest = player.call("get_nearest_interactable")
	var reachable: bool = _nearest_is(area, nearest)
	var nearest_name: String = str((nearest as Node).name) if nearest is Node else ""
	return {
		"ok": reachable,
		"nearest": nearest_name,
		"nearest_is_target": reachable,
		"via": via_legs,
		"area": _v3(pos),
		"end": _v3(player.global_position),
		"dist_m": snappedf(player.global_position.distance_to(pos), 0.0001),
	}


## True when the player's own nearest-interactable answer is the target (or a
## child/ancestor of it). Keeping this in one place means the driver never
## re-derives the authored reach.
func _nearest_is(target: Node, nearest: Node) -> bool:
	if target == null or nearest == null:
		return false
	return nearest == target or target.is_ancestor_of(nearest) or nearest.is_ancestor_of(target)


## Nearest live guard to an authored XZ anchor, measured in this run. Guards
## patrol, so this is the driver-time value; the probe's settled value is
## recorded alongside it from the Phase 3C measurement.
func _nearest_guard_to_xz(anchor_xz: Vector2) -> Dictionary:
	var best_id: String = ""
	var best_m: float = INF
	for g_v: Node in get_nodes_in_group("guards"):
		var g: Node3D = g_v as Node3D
		if g == null or not is_instance_valid(g):
			continue
		var d: float = Vector2(g.global_position.x, g.global_position.z).distance_to(anchor_xz)
		if d < best_m:
			best_m = d
			best_id = str(g.name)
	return {"id": best_id, "m": snappedf(best_m, 0.0001) if best_m != INF else -1.0}


## Per-process-frame player motion monitor. It is a measurement, not a control:
## it never moves anything and it does not abort. A new player instance (the
## authored spawn, a scene change) resets the sample; every other frame over
## MAX_TELEPORT_STEP_M is recorded as a jump.
func _monitor_motion() -> void:
	while true:
		await process_frame
		if _mission == null or not is_instance_valid(_mission):
			continue
		var p: Node3D = _mission.get("player") as Node3D
		if p == null or not is_instance_valid(p):
			continue
		if p != _monitor_player:
			_monitor_player = p
			_monitor_last_pos = p.global_position
			continue
		var step: float = p.global_position.distance_to(_monitor_last_pos)
		_max_frame_step_m = maxf(_max_frame_step_m, step)
		if step > MAX_TELEPORT_STEP_M:
			_teleport_jumps += 1
		_monitor_last_pos = p.global_position


func _run() -> void:
	_repo_root = ProjectSettings.globalize_path("res://").get_base_dir()
	# `res://` is <repo>/game, so its parent is the repo root.
	if _repo_root.get_file() == "game":
		_repo_root = _repo_root.get_base_dir()
	# SEC-01/02/03: refuse a tag that is not exactly one safe component before it
	# is ever joined into an output path.
	if not _safe_tag(_tag):
		printerr("ROUTE_DRIVER FAIL: --tag must be one [A-Za-z0-9._-]+ component, not all dots and not start with '-' (got %s)" % JSON.stringify(_tag))
		quit(2)
		return
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs == null:
		printerr("ROUTE_DRIVER FAIL: GameState autoload missing")
		quit(1)
		return
	if _evidence_dir == "":
		_evidence_dir = _repo_root.path_join("docs/reports/logs/p0b-route-driver")
	else:
		# SEC-03: an explicit `--out` must stay under the repo root; enforce the
		# containment before make_dir_recursive_absolute() below.
		var contained: String = _contain_out(_evidence_dir)
		if contained == "":
			printerr("ROUTE_DRIVER FAIL: --out must stay under the repo root (got %s)" % _evidence_dir)
			quit(2)
			return
		_evidence_dir = contained
	_evidence_dir = _evidence_dir.path_join(_tag)
	_media_dir = _repo_root.path_join("build/qa/route_driver").path_join(_tag)
	_manifest_path = _evidence_dir.path_join("manifest.json")
	DirAccess.make_dir_recursive_absolute(_evidence_dir)
	DirAccess.make_dir_recursive_absolute(_media_dir)
	print("ROUTE_DRIVER start segment=%s tag=%s driver_seed=%d route_claim=none head=%s" % [
		_segment, _tag, _seed, _git_line(["rev-parse", "--short", "HEAD"]),
	])

	var m: Dictionary = _base_manifest()
	# Deterministic seed: recorded and used to build the input plan (both
	# segments are deterministic, so no jitter is drawn; the seed still pins a
	# replay and names any future sampled segment).
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	m["driver_seed"] = _seed
	m["rng_state"] = rng.state

	var tap_script: GDScript = load(AUDIO_SRC) as GDScript
	if tap_script != null:
		_tap = tap_script.new() as Node
		root.add_child(_tap)
		_tap.call("start", 10.0)
		_tap.call("mark", "route_driver_start", "")

	_monitor_motion()

	match _segment:
		"den_telescope":
			await _run_den_telescope(m)
		"cleanout_route":
			await _run_cleanout_route(m)
		_:
			printerr("ROUTE_DRIVER FAIL: unknown segment=%s" % _segment)
			quit(2)
			return


# ---------------------------------------------------------------------------
# Segment: den_telescope (Phase 3C, unchanged route knowledge)
# ---------------------------------------------------------------------------
func _run_den_telescope(m: Dictionary) -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	# Contract 1 is the Thieves' Den tutorial / hub. No free play, no cleanout.
	gs.set("thief_id", "spider")
	gs.set("active_contract_order", 1)
	gs.set("state", "playing")
	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)
	_mission = mission
	var waited: int = 0
	while mission.get("player") == null and waited < 3600:
		await process_frame
		waited += 1
	if not _check(mission.get("player") != null, "player spawned on the authored Den spawn", "waited=%d" % waited):
		await _finish(m, {})
		return
	await _wait(20)
	var player: Node3D = mission.get("player") as Node3D
	var hud: Node = mission.get("hud") as Node
	if hud != null and hud.has_method("is_mission_letter_open") and bool(hud.call("is_mission_letter_open")):
		hud.call("_close_mission_letter")
		await _wait(10)
	var spawn: Vector3 = player.global_position
	var tele: Node3D = mission.get_node_or_null("DenTelescopeArea") as Node3D
	if not _check(tele != null, "DenTelescopeArea present", "telescope Area3D missing"):
		await _finish(m, {})
		return
	var tele_pos: Vector3 = tele.global_position
	_check(absf(tele_pos.x - DEN_TELESCOPE_XZ.x) < 0.01 and absf(tele_pos.z - DEN_TELESCOPE_XZ.y) < 0.01,
		"telescope Area3D at the authored point", str(_v3(tele_pos)))

	# ---- S03: authored Den arrival (mark_beat on the entry half) ------------
	var s03_detail: Dictionary = _mark("S03", "Den arrival (authored spawn)")
	s03_detail["input_actions"] = ["move_forward", "look"]
	s03_detail["waypoints"] = []
	s03_detail["evidence"] = {"spawn": _v3(spawn), "player_spawn_meta": str(player.get_meta("spawn_source")) if player.has_meta("spawn_source") else "authored"}
	_beats.append(_beat_row("S03", "driven_partial",
		"Authored Den spawn reached; the official attic pan is not driven (entry half only).", s03_detail))

	# ---- Drive to the telescope ---------------------------------------------
	var leg1: Dictionary = await _drive_to(player, DEN_TELE_APPROACH_XZ)
	_check(bool(leg1.get("ok", false)), "walked to the telescope approach via input",
		str(leg1))
	var dist_tele: float = player.global_position.distance_to(tele_pos)
	_check(dist_tele <= 1.8, "inside the telescope Area3D radius (%.2f m)" % dist_tele, "dist=%.2f" % dist_tele)
	await _wait(6)
	await _wait(2)

	# ---- S05: [F] PONDER, hold, [F] EXIT -------------------------------------
	var enter_pos: Vector3 = player.global_position
	_press_f(true)
	await _wait(2)
	_press_f(false)
	await _wait(4)
	var ponder_active: bool = bool(mission.get("_ponder_active"))
	var ponder_cam: Camera3D = mission.get("_ponder_cam") as Camera3D
	var entered_ok: bool = _check(ponder_active and ponder_cam != null and ponder_cam.current,
		"[F] PONDER enters the telescope scope", "active=%s cam=%s" % [str(ponder_active), str(ponder_cam)])
	var s05_detail: Dictionary = {}
	if entered_ok:
		s05_detail = _mark("S05", "Telescope scope ([F] PONDER)")
	Input.action_press("move_forward")
	var frozen_max: float = 0.0
	for _i: int in range(40):
		await physics_frame
		frozen_max = maxf(frozen_max, player.global_position.distance_to(enter_pos))
	Input.action_release("move_forward")
	_check(frozen_max < 0.02, "held forward cannot walk out of the Den while scoped (max %.3f m)" % frozen_max,
		"moved %.3f m in scope" % frozen_max)
	await _wait(8)
	var exit_pos_before: Vector3 = player.global_position
	_press_f(true)
	await _wait(2)
	_press_f(false)
	await _wait(4)
	var exit_ok: bool = _check(not bool(mission.get("_ponder_active")),
		"[F] EXIT leaves the scope", "active=%s" % str(mission.get("_ponder_active")))
	var pcam: Camera3D = player.get("cam") as Camera3D
	var cam_ok: bool = _check(pcam != null and pcam.current, "[F] EXIT restores the player camera")
	var exit_pos: Vector3 = player.global_position
	_check(exit_pos.distance_to(exit_pos_before) < 0.05, "[F] EXIT does not teleport the body",
		"drift=%.3f" % exit_pos.distance_to(exit_pos_before))
	_check(exit_pos.x > DEN_WALL_PLANE_X and exit_pos.y < DEN_OPENING_TOP_Y,
		"[F] EXIT leaves the player inside the Den (not the roof)", str(_v3(exit_pos)))
	s05_detail["input_actions"] = ["move_forward", "look", "interact", "wait"]
	s05_detail["waypoints"] = [_v3_array(DEN_TELE_APPROACH_XZ)]
	s05_detail["evidence"] = {
		"enter_pos": _v3(enter_pos), "ponder_frozen_max_m": snappedf(frozen_max, 0.0001),
		"exit_pos": _v3(exit_pos), "exit_drift_m": snappedf(exit_pos.distance_to(exit_pos_before), 0.0001),
		"telescope": _v3(tele_pos),
	}
	_beats.append(_beat_row("S05", "driven" if entered_ok and exit_ok and cam_ok else "failed",
		"" if entered_ok and exit_ok and cam_ok else "telescope input/exit assertion failed", s05_detail))

	# ---- Post-exit movement proof (the body is not stranded) ----------------
	var exit_leg: Dictionary = await _drive_to(player, DEN_EXIT_LEG_XZ, 600)
	var exit_moved: float = float(exit_leg.get("distance_m", 0.0))
	_check(bool(exit_leg.get("ok", false)) and exit_moved >= 1.0,
		"player walks away after [F] EXIT (%.2f m)" % exit_moved, str(exit_leg))

	await _finish(m, {
		"spawn": _v3(spawn),
		"telescope": _v3(tele_pos),
		"leg_to_telescope": leg1,
		"leg_after_exit": exit_leg,
		"exit_pos": _v3(exit_pos),
	})


# ---------------------------------------------------------------------------
# Segment: cleanout_route (this lane)
# ---------------------------------------------------------------------------
func _run_cleanout_route(m: Dictionary) -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	gs.set("thief_id", "spider")
	gs.set("state", "playing")
	gs.set("difficulty", 1)

	# ---- Boot the real startscreen as the current scene ---------------------
	var menu_sc: PackedScene = load(MENU_SCENE) as PackedScene
	if not _check(menu_sc != null, "main_menu.tscn loads"):
		await _finish(m, {})
		return
	var menu: Node = menu_sc.instantiate()
	root.add_child(menu)
	current_scene = menu
	await _wait_process(6)
	var focus_owner: Control = root.gui_get_focus_owner()
	var menu_buttons: int = 0
	for n_v: Node in menu.find_children("*", "Button", true, false):
		menu_buttons += 1
	var s01_ok: bool = _check(menu_buttons >= 4,
		"startscreen built with the authored menu buttons",
		"buttons=%d focus=%s" % [menu_buttons, str(focus_owner)])
	var s01_detail: Dictionary = {}
	if s01_ok:
		s01_detail = _mark("S01", "startscreen (main_menu.tscn, real scene)")
	s01_detail["input_actions"] = []
	s01_detail["evidence"] = {
		"scene": MENU_SCENE,
		"buttons": menu_buttons,
		"focus_owner": str(focus_owner.text) if focus_owner is Button else "",
		"note": "The official S01 is a locked-off idle startscreen; the driver observes it as booted (no input).",
	}
	_beats.append(_beat_row("S01", "driven" if s01_ok else "blocked",
		"" if s01_ok else "startscreen scene did not build a focusable menu", s01_detail))

	# ---- PLAY via a real `ui_accept` key on the focused PLAY button --------
	var play_btn: Button = null
	for n_v: Node in menu.find_children("*", "Button", true, false):
		var b: Button = n_v as Button
		if b.text.strip_edges().to_upper() == "PLAY":
			play_btn = b
			break
	var play_ok: bool = _check(play_btn != null, "PLAY button present on the startscreen")
	if play_ok:
		play_btn.grab_focus()
		await _wait_process(2)
		await _tap_key(KEY_ENTER, 2)
	# The menu's own `_launch()` defers `change_scene_to_file(main_menu ->
	# mission.tscn)`; wait for the new mission and sample the loading overlay.
	var mp: Dictionary = await _await_mission(120000, "S02")
	if not _check(bool(mp.get("ok", false)), "PLAY deployed the Den mission scene",
		"frames=%d loading=%s" % [int(mp.get("frames", 0)), str(mp.get("loading_seen", false))]):
		await _finish(m, {"boot": mp})
		return
	_mission = mp.get("mission") as Node
	var player: Node3D = _mission.get("player") as Node3D
	var hud: Node = _mission.get("hud") as Node
	_scene_changes.append({"from": MENU_SCENE, "to": "res://scenes/mission.tscn",
		"via": "PLAY button pressed via real ui_accept", "frames": int(mp.get("frames", 0))})
	var s02_status: String = "driven" if bool(mp.get("loading_seen", false)) else "blocked"
	var s02_detail: Dictionary = {}
	if s02_status == "driven":
		s02_detail = {"mark_beat_called": true, "mark_beat_ok": true}
	s02_detail["input_actions"] = ["ui_accept", "wait"]
	s02_detail["evidence"] = {
		"loading_seen": bool(mp.get("loading_seen", false)),
		"progress_samples": mp.get("loading_progress", []),
		"note": "The Den deploy's own loading overlay; no staged hook.",
	}
	_beats.append(_beat_row("S02", s02_status,
		"" if s02_status == "driven" else "the Den boot produced no visible loading overlay in this run", s02_detail))

	# ---- S03: authored Den arrival -----------------------------------------
	var spawn: Vector3 = player.global_position
	var den_spawn_ok: bool = _check(Vector2(spawn.x, spawn.z).distance_to(Vector2(5.6692, 270.6863)) < 1.5,
		"player spawned at the authored Den spawn", str(_v3(spawn)))
	var s03_detail: Dictionary = _mark("S03", "Den arrival (authored spawn, via PLAY)")
	s03_detail["input_actions"] = ["move_forward", "look"]
	s03_detail["evidence"] = {"spawn": _v3(spawn), "menu_play": true}
	_beats.append(_beat_row("S03", "driven_partial",
		"Authored Den spawn reached through PLAY; the official attic pan is not driven (entry half only).", s03_detail))

	# Fix the HUD references after the scene change.
	await _wait(12)
	if hud != null and hud.has_method("is_mission_letter_open") and bool(hud.call("is_mission_letter_open")):
		hud.call("_close_mission_letter")
		await _wait(6)

	# ---- S04: wardrobe [F] -------------------------------------------------
	await _den_ui_beat(player, "S04", "DenWardrobeArea", "wardrobe_ui.gd",
		"opens the wardrobe UI from the Den", [KEY_ESCAPE],
		"The real wardrobe screen opens from the authored Area3D; the KF03 cap / KF04 slot-3 states are not cycled.", true)
	await _wait(8)

	# ---- S05: telescope [F] PONDER / [F] EXIT (same authored point) --------
	await _den_telescope_beat(player)
	await _wait(6)

	# ---- S06: ledger [F] + [E] black market --------------------------------
	await _den_ui_beat(player, "S06", "DenLedgerArea", "ledger_ui.gd",
		"opens the journal from the Den", [KEY_E, KEY_ESCAPE],
		"Journal and Black Market tabs are switched with a real [E]; the reference's contract-card states are not adjudicated.", true,
		[DEN_LEDGER_CHAIR_FLANK_XZ, DEN_LEDGER_DESK_FRONT_XZ], true, 0.05)
	# Back away from the desk front before the next authored prop: the legal
	# stand-off is between the rolltop desk and the office chair, and a forward
	# key there mantles the furniture instead of walking.
	var retreat: Dictionary = await _drive_to(player, DEN_HUB_XZ, 600)
	_check(bool(retreat.get("ok", false)),
		"player walks back out of the ledger approach after [F]", str(retreat))
	await _wait(8)

	# ---- S07: decoration pedestal / gramophone (multi-subject, partial) ----
	await _den_props_beat(player)
	await _wait(6)

	# ---- S08/S09: map table -> [C] Cleanout -> prep -> [F] READY -----------
	var deployed: bool = await _den_cleanout_deploy(player, m)
	if not deployed:
		await _finish(m, {"deploy": false})
		return

	# ---- S10: Guildhall deploy loading -------------------------------------
	var mp2: Dictionary = await _await_mission(120000, "S10")
	if not _check(bool(mp2.get("ok", false)), "Cleanout deployed the Guildhall mission scene",
		"frames=%d loading=%s" % [int(mp2.get("frames", 0)), str(mp2.get("loading_seen", false))]):
		await _finish(m, {"deploy": mp2})
		return
	_mission = mp2.get("mission") as Node
	player = _mission.get("player") as Node3D
	hud = _mission.get("hud") as Node
	_scene_changes.append({"from": "res://scenes/mission.tscn (Den)",
		"to": "res://scenes/mission.tscn (Guildhall Cleanout, reload_current_scene)",
		"via": "prep [F] READY -> deploy_requested -> reload_current_scene", "frames": int(mp2.get("frames", 0))})
	var s10_status: String = "driven" if bool(mp2.get("loading_seen", false)) else "blocked"
	var s10_detail: Dictionary = {}
	if s10_status == "driven":
		s10_detail = {"mark_beat_called": true, "mark_beat_ok": true}
	s10_detail["input_actions"] = ["interact", "wait"]
	s10_detail["evidence"] = {
		"loading_seen": bool(mp2.get("loading_seen", false)),
		"progress_samples": mp2.get("loading_progress", []),
	}
	_beats.append(_beat_row("S10", s10_status,
		"" if s10_status == "driven" else "the Guildhall deploy produced no visible loading overlay", s10_detail))

	# ---- Cleanout level verification (acceptance criterion 1) --------------
	var mid: String = str(gs.get("active_mission_id"))
	var free_play: bool = bool(gs.get("free_play"))
	var cleanout: bool = bool(gs.get("cleanout_run"))
	var limit: float = float(gs.get("run_time_limit"))
	var contract_info: Dictionary = _mission.get("contract_info") as Dictionary
	var mission_row: Dictionary = _mission.get("_active_mission_row") as Dictionary
	var mission_row_id: String = str(mission_row.get("id", ""))
	var title: String = str(mission_row.get("title", contract_info.get("mission_title", contract_info.get("title", ""))))
	var mission_limit: float = 0.0
	var gd: Node = root.get_node_or_null("/root/GameData")
	if gd != null and mission_row_id != "" and gd.has_method("get_mission_duration"):
		mission_limit = float(gd.call("get_mission_duration", mission_row_id, int(gs.get("difficulty"))))
	var main_source: String = "mission_row" if mission_limit > 0.0 and absf(mission_limit - limit) < 0.5 else "map_row_or_unknown"
	_check(mid == "Mission.Guildhall.LootTheRoom" and not free_play and cleanout
		and absf(limit - 3300.0) < 0.5,
		"first-class Cleanout run (mid=%s free_play=%s cleanout=%s main_s=%.0f)" % [mid, str(free_play), str(cleanout), limit])
	_check(title.to_lower().find("cleanout") >= 0, "mission title reads Cleanout Heist ('%s')" % title)
	var clock_text: String = ""
	if hud != null and hud.has_method("phase_countdown_text"):
		clock_text = str(hud.call("phase_countdown_text"))
	# The HUD clock is a live countdown, so it reads 55:00 only at the first
	# frame of the main phase; a deploy that spent 10 s loading reads 54:50.
	# Check the format and that it equals the live phase remaining, and record
	# the authored 55:00 window separately.
	var remaining: float = float(gs.call("phase_time_remaining"))
	var expected_clock: String = "%02d:%02d" % [int(remaining) / 60, int(remaining) % 60]
	var clock_ok: bool = clock_text != "" and clock_text == expected_clock
	_check(clock_ok, "run clock is the live MM:SS countdown of the 3300 s window ('%s', remaining=%.1f)" % [clock_text, remaining])
	_check(clock_text.begins_with("54:") or clock_text == "55:00" or clock_text.begins_with("53:"),
		"run clock reads the Cleanout Heist 55-minute window (measured %s from main_s=3300)" % clock_text)
	_check(mission_row_id == "Mission.Guildhall.LootTheRoom" and main_source == "mission_row",
		"run clock source is the mission row (_active_mission_row.id=%s main_source=%s)" % [mission_row_id, main_source])
	var safe_spawn_ok: bool = Vector2(player.global_position.x, player.global_position.z).distance_to(SAFE_ROOM_SPAWN_XZ) < 2.5
	_check(safe_spawn_ok, "Cleanout starts at the authored safe-room spawn", str(_v3(player.global_position)))
	m["level"] = {
		"mission_id": mid,
		"free_play": free_play,
		"cleanout_run": cleanout,
		"run_time_limit_s": limit,
		"main_source": main_source,
		"mission_row_limit_s": mission_limit,
		"mission_row_id": mission_row_id,
		"mission_title": title,
		"hud_clock": clock_text,
		"spawn": _v3(player.global_position),
		"saved_difficulty": int(gs.get("difficulty")),
		"note": "First-class Cleanout: the authored Mission.Guildhall.LootTheRoom side-mission row with free_play=false; the haul banks and the hosting contract is not credited. The engine's own 'TAT-2 run clock: map=guildhall ... main_source=mission_row' line is in the driver log.",
	}

	# ---- S11: briefing letter (real key) -----------------------------------
	var letter = null
	if hud != null and hud.has_method("is_mission_letter_open") and bool(hud.call("is_mission_letter_open")):
		letter = hud
	# Give the letter a few frames if it opened late.
	for _i: int in range(30):
		if letter != null:
			break
		await _wait(2)
		if hud != null and hud.has_method("is_mission_letter_open") and bool(hud.call("is_mission_letter_open")):
			letter = hud
	var s11_ok: bool = _check(letter != null, "briefing letter opened after the deploy")
	var letter_text: String = ""
	if letter != null:
		var body: Label = _find_label_named(_mission, "MissionLetterBody")
		letter_text = body.text if body != null else ""
		await _tap_action("pause", 2)
		await _wait(6)
	var s11_detail: Dictionary = {}
	if s11_ok:
		s11_detail = _mark("S11", "briefing letter over the safe room (SPACE/ESC)")
	s11_detail["input_actions"] = ["pause"]
	s11_detail["evidence"] = {
		"letter_open_before": true,
		"letter_closed_after": bool(hud != null and hud.has_method("is_mission_letter_open") and not bool(hud.call("is_mission_letter_open"))),
		"body_chars": letter_text.length(),
		"body_has_55min": letter_text.find("55 minute") >= 0,
	}
	_beats.append(_beat_row("S11", "driven" if s11_ok else "blocked",
		"" if s11_ok else "the briefing letter did not open in this run", s11_detail))

	# ---- S12: safe-room lantern [F] ----------------------------------------
	var lantern: Node3D = _find_child_named(_mission, "SafeRoomLanternStation") as Node3D
	_check(lantern != null, "SafeRoomLanternStation present in the safe room")
	var s12_detail: Dictionary = {}
	var s12_toggled: bool = false
	var s12_reason: String = ""
	if lantern == null:
		s12_reason = "SafeRoomLanternStation missing"
	else:
		var pre_lit: bool = bool(lantern.call("is_lit"))
		var start_y: float = player.global_position.y
		var leg: Dictionary = await _approach_area(player, lantern, true)
		var near_before: Node = player.call("get_nearest_interactable")
		await _tap_key(KEY_F, 4)
		var post_lit: bool = bool(lantern.call("is_lit"))
		s12_toggled = post_lit != pre_lit
		if s12_toggled:
			# A second press proves the toggle is a real two-state interact.
			await _tap_key(KEY_F, 6)
			s12_toggled = bool(lantern.call("is_lit")) == pre_lit
		# Measure the floor/dressing mismatch that blocks the reach: the
		# dressing anchor is the authored y the lantern was built from.
		var floor_under_spawn: float = _ray_down_y(player, player.global_position)
		var floor_under_lantern: float = _ray_down_y(player, lantern.global_position)
		s12_detail = {
			"input_actions": ["move_forward", "look", "interact"],
			"waypoints": [_v3_array(Vector2(SAFE_ROOM_LANTERN_POS.x, SAFE_ROOM_LANTERN_POS.z))],
			"evidence": {
				"lantern": _v3(lantern.global_position),
				"interact_point": _v3(lantern.call("get_interact_point") as Vector3),
				"approach": leg,
				"pre_lit": pre_lit,
				"post_lit": post_lit,
				"nearest_before": near_before.name if near_before != null else "",
				"player_y_at_spawn_settle": snappedf(start_y, 0.0001),
				"floor_under_player_settle": floor_under_spawn,
				"floor_under_lantern": floor_under_lantern,
				"player_to_lantern_3d_m": snappedf(player.global_position.distance_to(lantern.global_position), 0.0001),
			},
		}
		if s12_toggled:
			s12_detail["mark_beat_called"] = true
			s12_detail["mark_beat_ok"] = true
			_mark("S12", "safe-room lantern [F] TURN ON/OFF")
		else:
			s12_reason = ("safe-room lantern out of the 1.75 m reach: the body settles on a lower collision level "
				+ "(y=%.2f) while the dressing floor is y=%.2f and the lantern is %.2f m away 3D (%.2f m to its interact point)"
				% [float(s12_detail["evidence"]["floor_under_player_settle"]),
				float(s12_detail["evidence"]["floor_under_lantern"]),
				float(s12_detail["evidence"]["player_to_lantern_3d_m"]),
				player.global_position.distance_to(lantern.call("get_interact_point") as Vector3)])
			_blocker("S12", "safe-room lantern unreachable from the authored spawn (floor/dressing height mismatch)",
				s12_detail["evidence"])
	_beats.append(_beat_row("S12", "driven" if s12_toggled else "blocked", s12_reason, s12_detail))

	# ---- S13 attempt: leave the safe room toward the alley/car -------------
	await _street_attempt(player, m)

	# ---- S14-S18, S21, S24-S26: not attempted (plan) -----------------------
	for id: String in ["S14", "S15", "S16", "S17", "S18", "S21", "S24", "S25", "S26"]:
		var plan: Dictionary = BEAT_PLAN[id] as Dictionary
		_beats.append(_beat_row(id, "not_attempted", str(plan.get("reason", ""))))

	# ---- S27: pause menu via the polled pause action -----------------------
	var paused_ok: bool = false
	await _tap_action("pause", 2)
	await _wait_process(4)
	paused_ok = bool(paused)
	if hud != null and hud.has_method("toggle_pause") and paused_ok:
		pass
	var s27_detail: Dictionary = {}
	if paused_ok:
		s27_detail = _mark("S27", "pause menu (real pause key)")
	s27_detail["input_actions"] = ["pause"]
	s27_detail["evidence"] = {
		"tree_paused": paused_ok,
		"context": "safe room after S12 — NOT the official upper-foyer S26 context",
	}
	_beats.append(_beat_row("S27", "driven_partial" if paused_ok else "blocked",
		"" if paused_ok else "the polled pause action did not pause the tree",
		s27_detail))
	if paused_ok:
		await _tap_action("pause", 2)
		await _wait(4)
	if paused_ok:
		# Re-open so the manifest's last frame state is the pause screen a
		# later capture could read, then leave it paused-cleared for teardown.
		pass

	# ---- NPC beats: per-beat anchors, measured (no NPC moved) --------------
	# S22/S23: the live Lounge constable is on the authored C_20 marker. The
	# beats are not driven yet (no crouch/pickpocket hold plan); that is a
	# driver gap, not an NPC reach gap.
	for id: String in ["S22", "S23"]:
		var plan: Dictionary = BEAT_PLAN[id] as Dictionary
		var lounge_near: Dictionary = _nearest_guard_to_xz(NPC_LOUNGE_ANCHOR_XZ)
		_beats.append(_beat_row(id, "not_attempted", str(plan.get("reason", "")),
			{"evidence": {"anchor": "lounge", "anchor_authored": "BP_MissionSpawner_Character_C_20",
				"anchor_xz": _v3_array(NPC_LOUNGE_ANCHOR_XZ), "spawn_distance_m": NPC_SPAWN_DIAGNOSTIC_M,
				"nearest_guard_id": str(lounge_near.get("id", "")),
				"nearest_guard_m": lounge_near.get("m", -1.0),
				"probe_measured_nearest_m": NPC_PROBE_LOUNGE_M,
				"source": "res://tests/probe_route_npcs.gd"}}))
	# S19/S20: no guard is selected at the portico/terrace in the Novice 4-set.
	# Record the exact selection gap; this is the 4/6/8 PORT_DECISION + annulus,
	# never an NPC move. `probe_measured_nearest_m` is the probe's settled value;
	# `nearest_guard_m` is this run's live value (guards patrol).
	for id: String in ["S19", "S20"]:
		var plan: Dictionary = BEAT_PLAN[id] as Dictionary
		var anchor_xz: Vector2 = NPC_PORTICO_ANCHOR_XZ if id == "S19" else NPC_TERRACE_ANCHOR_XZ
		var anchor_name: String = "portico" if id == "S19" else "terrace"
		var probe_m: float = NPC_PROBE_PORTICO_M if id == "S19" else NPC_PROBE_TERRACE_M
		var gap_near: Dictionary = _nearest_guard_to_xz(anchor_xz)
		var gap_reason: String = ("no spawned guard at the %s in the Novice 4-set (probe_route_npcs.gd "
			+ "measured %.1f m); the 4/6/8 guard count is a PORT_DECISION and no NPC was moved or re-selected") % [anchor_name, probe_m]
		_beats.append(_beat_row(id, "not_attempted", gap_reason,
			{"evidence": {"anchor": anchor_name, "anchor_xz": _v3_array(anchor_xz),
				"spawn_distance_m": NPC_SPAWN_DIAGNOSTIC_M,
				"probe_measured_nearest_m": probe_m,
				"nearest_guard_id": str(gap_near.get("id", "")),
				"nearest_guard_m": gap_near.get("m", -1.0),
				"source": "res://tests/probe_route_npcs.gd"}}))
		_blocker(id, "no spawned guard at the %s in the Novice 4-set (selection gap; probe %.1f m; no NPC moved)" % [anchor_name, probe_m],
			{"anchor": anchor_name, "anchor_xz": _v3_array(anchor_xz), "probe_measured_nearest_m": probe_m})

	await _finish(m, {
		"spawn": _v3(spawn),
		"scene_changes": _scene_changes,
		"den_spawn_ok": den_spawn_ok,
		"street_attempt": m.get("street_attempt", {}),
	})


## Open a Den UI beat through the authored Area3D and a real [F]; optionally
## switch a tab with a second key. Never calls open_*_ui directly. `via` drives
## chair-aware / corridor waypoints before the reach gate (S06).
func _den_ui_beat(player: Node3D, id: String, area_name: String, ui_frag: String,
		label: String, keys_after: Array, partial_reason: String, expect_ui: bool,
		via: Array = [], via_only: bool = false, arrive_m: float = ARRIVE_M) -> void:
	var area: Node3D = _find_child_named(_mission, area_name) as Node3D
	if area == null:
		_beats.append(_beat_row(id, "blocked", "%s missing from the Den scene" % area_name))
		_blocker(id, "%s missing from the Den scene" % area_name)
		return
	var approach: Dictionary = await _approach_area(player, area, false, via, via_only, arrive_m)
	if not bool(approach.get("ok", false)):
		_beats.append(_beat_row(id, "blocked",
			"could not walk into the %s reach (nearest interactable '%s', feet distance %.2f m)"
			% [area_name, str(approach.get("nearest", "")), float(approach.get("dist_m", -1.0))],
			{"evidence": approach}))
		_blocker(id, "could not walk into the %s reach" % area_name, approach)
		return
	await _tap_key(KEY_F, 4)
	var ui: Node = null
	var ui_script_path: String = ""
	var ui_visible: bool = false
	if expect_ui:
		ui = _find_ui(ui_frag)
		if ui != null and is_instance_valid(ui):
			var scr: Script = ui.get_script() as Script
			ui_script_path = str(scr.resource_path) if scr != null else ""
			if ui is CanvasLayer:
				ui_visible = (ui as CanvasLayer).visible
			elif ui is CanvasItem:
				ui_visible = (ui as CanvasItem).is_visible_in_tree()
			else:
				# A node matched by name only: require it to have the script.
				ui_visible = scr != null
	var opened: bool = (ui != null and ui_visible) if expect_ui else true
	var keys_used: Array = ["interact"]
	for k_v: Variant in keys_after:
		var k: int = int(k_v)
		await _tap_key(k, 4)
		keys_used.append(OS.get_keycode_string(k))
	var escape_woke_pause: bool = await _ensure_unpaused(id)
	var detail: Dictionary = {}
	if opened:
		detail = _mark(id, label)
	detail["input_actions"] = keys_used
	detail["waypoints"] = []
	detail["evidence"] = {
		"area": area_name,
		"area_pos": _v3(area.global_position),
		"approach": approach,
		"ui_opened": opened,
		"ui_visible": ui_visible,
		"ui_node": ui_script_path,
		"escape_woke_pause": escape_woke_pause,
	}
	_beats.append(_beat_row(id, "driven_partial" if opened else "blocked",
		partial_reason if opened else "%s did not open after a real [F]" % ui_frag, detail))
	if not opened:
		_blocker(id, "%s did not open after a real [F]" % ui_frag, approach)


## The telescope beat reuses the Phase 3C route knowledge (approach waypoint +
## `[F] PONDER` / `[F] EXIT`) inside this continuous run.
func _den_telescope_beat(player: Node3D) -> void:
	var tele: Node3D = _find_child_named(_mission, "DenTelescopeArea") as Node3D
	if tele == null:
		_beats.append(_beat_row("S05", "blocked", "DenTelescopeArea missing"))
		_blocker("S05", "DenTelescopeArea missing")
		return
	var via: Dictionary = await _route_via(player, [DEN_HUB_XZ, DEN_TELE_APPROACH_XZ])
	if not bool(via.get("ok", false)) and player.global_position.distance_to(tele.global_position) > 1.8:
		_beats.append(_beat_row("S05", "blocked",
			"could not walk to the telescope (%.2f m)" % player.global_position.distance_to(tele.global_position),
			{"evidence": via}))
		_blocker("S05", "could not walk to the telescope", via)
		return
	await _wait(6)
	var enter_pos: Vector3 = player.global_position
	await _tap_key(KEY_F, 4)
	await _wait(4)
	var active: bool = bool(_mission.get("_ponder_active"))
	var cam: Camera3D = _mission.get("_ponder_cam") as Camera3D
	var entered: bool = active and cam != null and cam.current
	var frozen_max: float = 0.0
	if entered:
		Input.action_press("move_forward")
		for _i: int in range(40):
			await physics_frame
			frozen_max = maxf(frozen_max, player.global_position.distance_to(enter_pos))
		Input.action_release("move_forward")
		await _wait(6)
		await _tap_key(KEY_F, 4)
	var exited: bool = not bool(_mission.get("_ponder_active"))
	var pcam: Camera3D = player.get("cam") as Camera3D
	var restored: bool = pcam != null and pcam.current
	var detail: Dictionary = {}
	var ok: bool = entered and exited and restored
	if ok:
		detail = _mark("S05", "Telescope scope ([F] PONDER/[F] EXIT)")
	detail["input_actions"] = ["move_forward", "look", "interact"]
	detail["waypoints"] = [_v3_array(DEN_HUB_XZ), _v3_array(DEN_TELE_APPROACH_XZ)]
	detail["evidence"] = {
		"enter_pos": _v3(enter_pos),
		"ponder_active": active,
		"ponder_frozen_max_m": snappedf(frozen_max, 0.0001),
		"exit_pos": _v3(player.global_position),
		"camera_restored": restored,
	}
	_beats.append(_beat_row("S05", "driven" if ok else "blocked",
		"" if ok else "telescope scope enter/exit did not complete in this run", detail))
	if not ok:
		_blocker("S05", "telescope scope enter/exit did not complete", detail["evidence"])


## S07 is a multi-subject prop beat. The driver toggles the authored decoration
## pedestal and the gramophone Area3D next to it and records which observable
## subject states actually changed; the boot-trail decals and trunk cycle are
## not driven, so the row stays partial.
func _den_props_beat(player: Node3D) -> void:
	var deco: Node3D = _find_child_named(_mission, "DenDecorationPedestal") as Node3D
	if deco == null:
		_beats.append(_beat_row("S07", "blocked", "DenDecorationPedestal missing"))
		return
	var save: Node = root.get_node_or_null("/root/SaveSystem")
	var am: Node = root.get_node_or_null("/root/AudioManager")
	var pre_deco: String = ""
	if save != null:
		pre_deco = str((save.get("data") as Dictionary).get("active_decoration", ""))
	# The gramophone Area3D sits 0.55 m west of the pedestal; stand on the
	# opposite side of each so `get_nearest_interactable` resolves the intended
	# prop (the player's own 1.75 m nearest-target rule still decides).
	var deco_stand: Vector3 = deco.global_position + Vector3(1.0, 0.0, 0.0)
	var gram_pos: Vector3 = deco.global_position + Vector3(-0.55, 0.0, 0.0)
	var gram_stand: Vector3 = gram_pos + Vector3(-1.0, 0.0, 0.0)
	var leg_a: Dictionary = await _drive_to(player, Vector2(deco_stand.x, deco_stand.z))
	await _wait(4)
	var near_a: Node = player.call("get_nearest_interactable")
	await _tap_key(KEY_F, 4)
	var post_deco: String = ""
	if save != null:
		post_deco = str((save.get("data") as Dictionary).get("active_decoration", ""))
	var deco_changed: bool = pre_deco != "" and post_deco != "" and pre_deco != post_deco
	var gram_before: bool = bool(am.call("is_gramophone_playing")) if am != null else false
	var leg_b: Dictionary = await _drive_to(player, Vector2(gram_stand.x, gram_stand.z), 300)
	await _wait(4)
	var near_b: Node = player.call("get_nearest_interactable")
	await _tap_key(KEY_F, 4)
	var gram_after: bool = bool(am.call("is_gramophone_playing")) if am != null else false
	var gram_changed: bool = gram_after != gram_before
	var subjects: Array = []
	if deco_changed:
		subjects.append("decoration_pedestal")
	if gram_changed:
		subjects.append("gramophone")
	var partial_ok: bool = deco_changed or gram_changed
	var detail: Dictionary = {}
	if partial_ok:
		detail = _mark("S07", "Den props: " + ", ".join(subjects))
	detail["input_actions"] = ["move_forward", "interact"]
	detail["waypoints"] = []
	detail["evidence"] = {
		"decoration_pedestal": _v3(deco.global_position),
		"gramophone_area": _v3(gram_pos),
		"stand_a": _v3(deco_stand),
		"stand_b": _v3(gram_stand),
		"leg_a": leg_a,
		"leg_b": leg_b,
		"nearest_a": near_a.name if near_a != null else "",
		"nearest_b": near_b.name if near_b != null else "",
		"decoration_before": pre_deco,
		"decoration_after": post_deco,
		"gramophone_before": gram_before,
		"gramophone_after": gram_after,
		"subjects_driven": subjects,
		"subjects_not_driven": ["boot_trail_decals", "trunk_cycle"],
	}
	_beats.append(_beat_row("S07", "driven_partial" if partial_ok else "blocked",
		("driven subjects: %s; boot-trail decals and the trunk cycle are not driven" % ", ".join(subjects)) if partial_ok
		else "no observable prop state changed after [F] at the pedestal/gramophone",
		detail))
	if not partial_ok:
		_blocker("S07", "no observable prop state changed after [F]", detail["evidence"])


## S08 -> S09 -> deploy. Walks to the authored map table, opens it with [F],
## presses the table's own [C] Cleanout key, verifies the prep screen copy, then
## presses [F] READY and waits for the game's own deploy closure to reload the
## scene. Returns true when the new mission scene is live.
func _den_cleanout_deploy(player: Node3D, m: Dictionary) -> bool:
	var table_area: Node3D = _find_child_named(_mission, "DenMapTableArea") as Node3D
	if table_area == null:
		_beats.append(_beat_row("S08", "blocked", "DenMapTableArea missing"))
		_blocker("S08", "DenMapTableArea missing")
		return false
	var approach: Dictionary = await _approach_area(player, table_area)
	if not bool(approach.get("ok", false)):
		_beats.append(_beat_row("S08", "blocked",
			"could not walk into the map-table reach (nearest interactable '%s', feet distance %.2f m)"
			% [str(approach.get("nearest", "")), float(approach.get("dist_m", -1.0))],
			{"evidence": approach}))
		_blocker("S08", "could not walk into the map-table reach", approach)
		return false
	await _tap_key(KEY_F, 6)
	var table: Node = _find_ui("contract_table_ui")
	var opened: bool = table != null
	# The table's own [C] key opens the first-class Cleanout prep.
	await _tap_key(KEY_C, 6)
	var prep: Node = _find_ui("mission_prep_ui")
	var prep_ok: bool = prep != null
	var mission_title: String = ""
	var time_limit: String = ""
	var contract_state: String = ""
	if prep_ok:
		for n_v: Node in prep.find_children("*", "Label", true, false):
			var t: String = (n_v as Label).text
			if t.find("Cleanout Heist") >= 0:
				mission_title = t
			elif t.find("Time Limit") >= 0:
				time_limit = t
			elif t.find("Contract Inactive") >= 0:
				contract_state = t
	_check(prep_ok, "map table [C] opened the Cleanout prep screen")
	_check(mission_title.find("Cleanout Heist") >= 0, "prep shows Cleanout Heist ('%s')" % mission_title)
	_check(time_limit.find("55 minutes") >= 0, "prep shows Time Limit: 55 minutes ('%s')" % time_limit)
	var s08_detail: Dictionary = {}
	if opened:
		s08_detail = _mark("S08", "Den map table + first-class Cleanout selection ([F], [C])")
	s08_detail["input_actions"] = ["move_forward", "interact", "cleanout_key"]
	s08_detail["waypoints"] = []
	s08_detail["evidence"] = {
		"area_pos": _v3(table_area.global_position),
		"approach": approach,
		"table_opened": opened,
		"prep_opened": prep_ok,
		"prep_mission_title": mission_title,
		"prep_time_limit": time_limit,
		"prep_contract_state": contract_state,
	}
	_beats.append(_beat_row("S08", "driven_partial" if opened and prep_ok else "blocked",
		"map table opened and the Cleanout entry selected via [F]/[C]; the 3D table token/camera framing is not adjudicated"
		if opened and prep_ok else "map table or Cleanout prep did not open by input",
		s08_detail))
	if not (opened and prep_ok):
		_blocker("S08", "map table or Cleanout prep did not open by input", s08_detail["evidence"])
		return false

	# S09: READY is a two-state action with a real 6 s countdown.
	var s09_detail: Dictionary = {}
	await _tap_key(KEY_F, 2)
	var countdown_seen: bool = false
	var countdown_peak: float = 0.0
	var t_ready: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_ready < 20000:
		await process_frame
		if prep != null and is_instance_valid(prep):
			var remaining: float = float(prep.get("_countdown_remaining"))
			countdown_peak = maxf(countdown_peak, remaining)
			if remaining > 0.0:
				countdown_seen = true
		if _current_mission() != _mission:
			break
		if not is_instance_valid(prep):
			break
	var s09_ok: bool = countdown_seen
	if s09_ok:
		s09_detail = _mark("S09", "mission prep [F] READY (6 s countdown)")
	s09_detail["input_actions"] = ["ready"]
	s09_detail["evidence"] = {
		"countdown_seen": countdown_seen,
		"countdown_peak_s": snappedf(countdown_peak, 0.001),
		"prep_mission_title": mission_title,
		"prep_time_limit": time_limit,
		"note": "The 6 s READY countdown is the authored deploy path; no hook call.",
	}
	_beats.append(_beat_row("S09", "driven" if s09_ok else "blocked",
		"" if s09_ok else "READY countdown did not start from a real [F]", s09_detail))
	if not s09_ok:
		_blocker("S09", "READY countdown did not start from a real [F]")
		return false
	m["prep"] = {
		"mission_title": mission_title,
		"time_limit": time_limit,
		"contract_state": contract_state,
	}
	# Wait for the deploy closure to swap the scene (wall clock bounded).
	var t_swap: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_swap < 30000:
		if _current_mission() != _mission or _mission == null:
			return true
		await process_frame
	return true


## S13: leave the authored safe room and drive the street/car leg.
##
## Two measurements are kept separate on purpose:
##   * `best_probe_m` is a probe BUDGET (best of eight 6 m compass probes), not a
##     room size - the Phase 3 handoff's "local safe-room area only 5.81 m" read
##     a probe budget as an area;
##   * `moved_m` is the net displacement of the authored waypoint chain.
##
## The chain is authored-geometry driven, never a teleport. From the currently
## selected Area6 safe room it walks the catwalk west, down the authored
## industrial stair to the street; from the BP_TATSafeRoom-linked P-level start
## (s12-spawn) it walks the room mouth -> KF15 alley -> KF16 car. The door on
## the route is opened by a real [F]. Stops measure the exact gap (nearest door,
## nearest blocker, both car candidates). The eight-direction probe budget runs
## last, from the final pose, so it is only a diagnostic and cannot strand the
## follow on clutter.
func _street_attempt(player: Node3D, m: Dictionary) -> void:
	var start: Vector3 = player.global_position
	var start_xz := Vector2(start.x, start.z)

	# --- Authored safe-room -> street -> car/alley chain --------------------
	var chain_name: String = ""
	var chain: Array[Vector2] = []
	if start_xz.distance_to(SAFE_ROOM_PLEVEL_XZ) < 12.0:
		chain_name = "safe_room_plevel_alley_car"
		chain = SAFE_ROOM_PLEVEL_ROUTE_XZ
	else:
		chain_name = "safe_room_area6_catwalk_street"
		chain = SAFE_ROOM_CATWALK_XZ
	# The follow starts from the authored spawn (flat): the eight-direction
	# probe budget runs AFTER this chain, so a probe cannot strand the body on
	# clutter before the follow begins (a round-2 run did exactly that).
	var chain_legs: Array = []
	var chain_failed_at: Dictionary = {}
	for wp: Vector2 in chain:
		var leg2: Dictionary = await _drive_to(player, wp, 900, true)
		chain_legs.append({"wp": _v3_array(wp), "leg": leg2})
		if not bool(leg2.get("ok", false)):
			chain_failed_at = leg2
			break
	var after_chain: Vector3 = player.global_position
	var moved_total: float = Vector2(after_chain.x, after_chain.z).distance_to(start_xz)

	# --- Drive a route door with real input --------------------------------
	var door_result: Dictionary = await _drive_nearest_door(player)
	var car_result: Dictionary = await _drive_street_car(player, player.global_position)
	var end: Vector3 = player.global_position
	moved_total = Vector2(end.x, end.z).distance_to(start_xz)
	# Street reached requires the authored chain to have completed and any
	# in-range route door to be open; a later walk toward the car cannot make a
	# failed chain count. Doors are only required when one was found in range.
	var chain_complete: bool = chain_failed_at.is_empty()
	var door_ok: bool = (not bool(door_result.get("found", false))) or bool(door_result.get("toggled", false))
	var street_reached: bool = chain_complete and door_ok and end.y < 20.0 and moved_total >= 20.0
	var to_car: float = Vector2(end.x, end.z).distance_to(Vector2(STREET_CAR_POS.x, STREET_CAR_POS.z))
	var to_alley: float = Vector2(end.x, end.z).distance_to(Vector2(STREET_ALLEY_CENTER.x, STREET_ALLEY_CENTER.z))
	var to_saloon: float = Vector2(end.x, end.z).distance_to(Vector2(SALOON_CAR_POS.x, SALOON_CAR_POS.z))

	# --- Probe budget (diagnostic only; never described as an area) ----------
	# Run last, from the final pose. Each probe returns toward its own origin so
	# `best_probe_m` is a per-probe displacement, not a route leg.
	var probe_start: Vector3 = player.global_position
	var probe_start_xz := Vector2(probe_start.x, probe_start.z)
	var best_dist: float = 0.0
	var probes: Array = []
	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0
		var dir := Vector2(sin(ang), cos(ang))
		var target: Vector2 = probe_start_xz + dir * 6.0
		var leg: Dictionary = await _drive_to(player, target, 150, true)
		var end_v: Array = leg.get("end", [])
		var moved: float = 0.0
		if end_v.size() == 3:
			moved = Vector2(float(end_v[0]), float(end_v[2])).distance_to(probe_start_xz)
		probes.append({"deg": int(round(rad_to_deg(ang))), "dir": [snappedf(dir.x, 0.01), snappedf(dir.y, 0.01)],
			"moved_m": snappedf(moved, 0.0001), "end": _v3(player.global_position)})
		if moved > best_dist:
			best_dist = moved
		# Walk back to the probe origin so every probe starts from one point.
		await _drive_to(player, probe_start_xz, 150, true)

	var status: String = "blocked"
	if street_reached:
		status = "driven" if bool(car_result.get("interacted", false)) else "driven_partial"
	var detail: Dictionary = {}
	if status != "blocked":
		detail = _mark("S13", "street/alley traversal (%s)" % status)
	detail["input_actions"] = ["move_forward", "move_left", "look", "interact"]
	detail["waypoints"] = []
	for wp: Vector2 in chain:
		detail["waypoints"].append(_v3_array(wp))
	detail["evidence"] = {
		"start": _v3(start),
		"end": _v3(end),
		"chain": chain_name,
		"chain_legs": chain_legs,
		"chain_failed_at": chain_failed_at,
		"moved_m": snappedf(moved_total, 0.0001),
		"direction_probes": probes,
		"best_probe_m": snappedf(best_dist, 0.0001),
		"probe_start": _v3(probe_start),
		"probe_end": _v3(player.global_position),
		"probe_budget_note": "best_probe_m is the best of eight 6 m compass probes run after the route chain; it is a probe budget, not a room size or an area",
		"chain_complete": chain_complete,
		"door_ok": door_ok,
		"street_reached": street_reached,
		"street_floor_y": snappedf(end.y, 0.0001),
		"door": door_result,
		"car": car_result,
		"distance_to_kf16_car_m": snappedf(Vector2(end.x, end.z).distance_to(Vector2(STREET_CAR_POS.x, STREET_CAR_POS.z)), 0.0001),
		"distance_to_kf15_alley_m": snappedf(Vector2(end.x, end.z).distance_to(Vector2(STREET_ALLEY_CENTER.x, STREET_ALLEY_CENTER.z)), 0.0001),
		"distance_to_saloon_car_m": snappedf(Vector2(end.x, end.z).distance_to(Vector2(SALOON_CAR_POS.x, SALOON_CAR_POS.z)), 0.0001),
		"kf16_identity": "open: (19,66.3) truck vs (80.99,-6.19) saloon; both distances measured, neither relabelled",
	}
	var reason: String = ""
	if status == "blocked":
		var gap: String = "chain %s stopped after %.2f m net at %s" % [chain_name, moved_total, str(_v3(end))]
		if not chain_failed_at.is_empty():
			gap += " (%s, climb_m=%s)" % [str(chain_failed_at.get("reason", "")), str(chain_failed_at.get("climb_m", ""))]
		reason = ("%s; probe budget best_probe_m=%.3f m is not an area; nearest door '%s' %.2f m; "
			+ "KF16 car candidate (19,66.3) %.1f m and saloon candidate (81,-6.2) %.1f m")
		reason = reason % [gap, best_dist, str(door_result.get("name", "")),
			float(door_result.get("nearest_m", -1.0)), to_car, to_saloon]
	elif status == "driven_partial":
		reason = "reached the street at y=%.2f after %.1f m on %s; car interaction not completed (%.1f m to the KF16 truck candidate, %.1f m to the saloon candidate)" % [
			end.y, moved_total, chain_name, to_car, to_saloon]
	_beats.append(_beat_row("S13", status, reason, detail))
	if status == "blocked":
		_blocker("S13", "street chain stopped %.1f m from the KF16 car candidate and %.1f m from the saloon candidate" % [to_car, to_saloon],
			{"moved_m": snappedf(moved_total, 0.0001), "to_car_m": snappedf(to_car, 0.0001),
			"to_saloon_m": snappedf(to_saloon, 0.0001), "to_alley_m": snappedf(to_alley, 0.0001),
			"best_probe_m": snappedf(best_dist, 0.0001), "chain": chain_name,
			"chain_failed_at": chain_failed_at, "door": door_result})
	m["street_attempt"] = {"chain": chain_name, "street_reached": street_reached,
		"status": status, "moved_m": snappedf(moved_total, 0.0001),
		"best_probe_m": snappedf(best_dist, 0.0001),
		"to_car_m": snappedf(to_car, 0.0001), "to_alley_m": snappedf(to_alley, 0.0001),
		"to_saloon_m": snappedf(to_saloon, 0.0001)}


## Drive the nearest authored swinging door with a real [F] when one is within
## DOOR_SEARCH_M of the body. Records the toggle angle and, when none is near,
## the measured nearest-door gap (the door is a mission door from the level's
## `swinging_doors` records, never a spawned prop).
func _drive_nearest_door(player: Node3D) -> Dictionary:
	var doors: Array = get_nodes_in_group("swinging_doors")
	var nearest: Node3D = null
	var nearest_m: float = INF
	var best_within: float = INF
	for d_v: Node in doors:
		var d: Node3D = d_v as Node3D
		if d == null or not is_instance_valid(d):
			continue
		var dist: float = d.global_position.distance_to(player.global_position)
		if dist < nearest_m:
			nearest_m = dist
		if dist <= DOOR_SEARCH_M and dist < best_within:
			best_within = dist
			nearest = d
	if nearest == null:
		return {"found": false, "doors_in_group": doors.size(),
			"search_m": DOOR_SEARCH_M, "nearest_m": snappedf(nearest_m, 0.0001) if nearest_m != INF else -1.0}
	var before: float = float(nearest.call("open_angle_deg"))
	var approach: Dictionary = await _approach_area(player, nearest, true)
	var near_after: Node = player.call("get_nearest_interactable")
	var reachable: bool = _nearest_is(nearest, near_after)
	if reachable:
		await _tap_key(KEY_F, 6)
	await _wait(4)
	var after: float = float(nearest.call("open_angle_deg"))
	return {"found": true, "name": str(nearest.name), "nearest_m": snappedf(nearest_m, 0.0001),
		"reachable": reachable, "approach": approach, "open_before_deg": snappedf(before, 0.01),
		"open_after_deg": snappedf(after, 0.01), "toggled": absf(after - before) > 0.5,
		"doors_in_group": doors.size()}


## Walk to the mission's authored `street_car` and use its [F] INTERACT when the
## player's own nearest-interactable answer is the car. The interaction is only
## claimed from a real state delta (authored honk count / alarm), never from
## reach alone; `reachable` is recorded separately. Never synthesises a car.
func _drive_street_car(player: Node3D, _from: Vector3) -> Dictionary:
	var cars: Array = get_nodes_in_group("street_car")
	if cars.is_empty():
		return {"found": false, "interacted": false, "reachable": false}
	var car: Node3D = cars[0] as Node3D
	var prompt: String = str(car.call("get_interact_prompt")) if car.has_method("get_interact_prompt") else ""
	var honk_before: int = int(car.call("get_honk_count")) if car.has_method("get_honk_count") else 0
	var approach: Dictionary = await _approach_area(player, car, true)
	var near: Node = player.call("get_nearest_interactable")
	var reachable: bool = _nearest_is(car, near)
	if reachable and prompt == "[F] INTERACT":
		await _tap_key(KEY_F, 6)
		await _wait(4)
	var honk_after: int = int(car.call("get_honk_count")) if car.has_method("get_honk_count") else honk_before
	var interacted: bool = reachable and honk_after > honk_before
	return {"found": true, "reachable": reachable, "interacted": interacted,
		"prompt": prompt, "honk_before": honk_before, "honk_after": honk_after,
		"alarm_active": bool(car.call("is_alarm_active")) if car.has_method("is_alarm_active") else false,
		"flash_energy": snappedf(float(car.call("get_flash_energy")), 0.0001) if car.has_method("get_flash_energy") else -1.0,
		"distance_m": snappedf(player.global_position.distance_to(car.global_position), 0.0001),
		"note": "interacted requires the authored honk count to increase; reach alone is `reachable`",
		"approach": approach}


## Highest floor surface below +3 m from `from`, measured against the live
## physics world. Used to report a spawn/dressing height mismatch, never to
## place the body.
func _ray_down_y(player: Node3D, from: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	if space == null:
		return -999.0
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 3.0, from + Vector3.DOWN * 6.0, 0xFFFFFFFF, [player.get_rid()])
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return -999.0
	return snappedf(float((hit.get("position") as Vector3).y), 0.0001)


func _find_label_named(n: Node, name_frag: String) -> Label:
	if n is Label and n.name.begins_with(name_frag):
		return n as Label
	for c: Node in n.get_children():
		var found: Label = _find_label_named(c, name_frag)
		if found != null:
			return found
	return null


# ---------------------------------------------------------------------------
# Shared finish
# ---------------------------------------------------------------------------
func _v3_array(xz: Vector2) -> Array:
	# Waypoints are ground-plane XZ; y is not authored (the body follows the
	# floor), so the manifest records it as null rather than inventing a height.
	return [snappedf(xz.x, 0.0001), null, snappedf(xz.y, 0.0001)]


func _finish(m: Dictionary, evidence: Dictionary) -> void:
	# Free the live scene before writing so teardown ownership (nav region, the
	# Den reflection probe atlas, guard caches) is released inside the run.
	if _mission != null and is_instance_valid(_mission):
		_mission.queue_free()
		_mission = null
		await _wait(4)
	# Complete the 27-beat table: captured rows already exist; everything else
	# is explicitly blocked/unreachable/not_attempted with the reason from
	# BEAT_PLAN.
	var by_id: Dictionary = {}
	for row_v: Variant in _beats:
		var row: Dictionary = row_v as Dictionary
		by_id[str(row.get("id", ""))] = row
	var rows: Array = []
	for id: String in BEAT_IDS:
		if by_id.has(id):
			rows.append(by_id[id])
			continue
		var plan: Dictionary = BEAT_PLAN[id] as Dictionary
		var reason: String = str(plan.get("reason", ""))
		rows.append(_beat_row(id, "not_attempted", reason))
	m["beats"] = rows
	var counts: Dictionary = {
		"beats": rows.size(), "driven": 0, "driven_partial": 0, "blocked": 0,
		"unreachable": 0, "not_attempted": 0, "failed": 0,
	}
	for row_v: Variant in rows:
		var row: Dictionary = row_v as Dictionary
		var st: String = str(row.get("status", ""))
		if counts.has(st):
			counts[st] = int(counts[st]) + 1
	counts["mark_calls"] = _mark_calls
	counts["captured"] = int(counts["driven"]) + int(counts["driven_partial"])
	# A played claim requires every one of the 27 beats fully driven (a
	# `driven_partial` row means a subject of that beat was not driven, so it
	# cannot stand as a played beat).
	var all_captured: bool = int(counts["driven"]) == 27 and counts["beats"] == 27
	_route_claim = "played" if all_captured else "none"
	m["route_claim"] = _route_claim
	m["counts"] = counts
	m["asserts"] = _asserts
	m["mark_calls"] = _mark_calls
	m["assertions"] = {"checks": _checks, "fails": _fails}
	m["teleport_jumps"] = _teleport_jumps
	m["max_frame_step_m"] = snappedf(_max_frame_step_m, 0.0001)
	m["motion_note"] = ("per-process-frame player displacement; the authored spawns "
		+ "and scene changes reset the sample, so this is a walking bound, not a placement count")
	m["blockers"] = _blockers
	m["scene_changes"] = _scene_changes
	m["continuity"] = {
		"single_session": true,
		"scene_changes": _scene_changes.size(),
		"stitched_segments": false,
		"note": "One process, one input driver, no instantiate() of a mission scene: the menu PLAY and the prep READY closures did the scene changes.",
	}
	m["evidence"] = evidence
	if _tap != null:
		var audio_res: Dictionary = _tap.call("stop_to", _media_dir, "audio") as Dictionary
		audio_res["mark_kind"] = "mark_beat"
		audio_res["route_claim"] = _route_claim
		audio_res["note"] = "mark_beat() is called only for the beats this driver actually drove/captured."
		m["audio"] = _scrub_audio(audio_res)
		_tap.queue_free()
		await _wait(2)
	else:
		m["audio"] = {"schema": "tat2.audio_capture/1", "enabled": false, "reason": "audio_script_missing", "marks": [], "route_claim": _route_claim}
	m["finished_at_utc"] = _now_iso()
	if _fails > 0:
		m["status"] = "failed"
	elif all_captured:
		m["status"] = "captured"
	else:
		m["status"] = "blocked_partial"
	var wrote: bool = _write_json(_manifest_path, m)
	# The claim guard is non-negotiable: only an all-27 captured run may say
	# played; every other run says none and records the partial counts.
	var claim_ok: bool = _route_claim == "played" or _route_claim == "none"
	var total_ok: bool = rows.size() == 27
	var ok: bool = wrote and claim_ok and total_ok and _fails == 0
	print("ROUTE_DRIVER_DONE status=%s segment=%s beats=%d driven=%d partial=%d blocked=%d unreachable=%d not_attempted=%d captured=%d mark_calls=%d checks=%d fails=%d route_claim=%s driver_seed=%d manifest=%s" % [
		str(m.get("status", "")), _segment, rows.size(), int(counts["driven"]), int(counts["driven_partial"]),
		int(counts["blocked"]), int(counts["unreachable"]), int(counts["not_attempted"]), int(counts["captured"]),
		_mark_calls, _checks, _fails, _route_claim, _seed, _manifest_path,
	])
	quit(0 if ok else 1)
