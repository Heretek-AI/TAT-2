extends SceneTree
## Pickpocket-fairy fail-radius parity probe (stealth bug-hunt).
##
## Root cause: the P2 dynamic-fail-radius fix documented FAIRY_FAIL_RADIUS_M
## (8.0 m) as THE blocked-pickpocket noise and applied it to the throw-time
## check in _use_pickpocket_fairy, but missed the arrival-time check in
## _on_fairy_arrived (dating to the original 50252b5 implementation), which
## still emits a bare 6.0 m "pickpocket_spotted". Same tool, same cause (the
## authored MaximumFacingAngleToBlock 30 deg), same stimulus tag -- but the
## escalation/noise radius depends on WHEN the mark turned to face the player
## (before the throw vs mid-flight), not on anything authored. There is no
## authored fail radius (BP_PickpocketFairy_FollowActor authors only
## MaximumFacingAngleToBlock 30.0, FairySpeed 450 cm/s, FairyLifeDuration
## 20 s), so the port's own documented 8 m must hold on both paths.
##
## Phase S is static: every pickpocket_spotted emission in the fairy path must
## name FAIRY_FAIL_RADIUS_M. Phase R is behavioural: both failure paths are
## driven against a live guard and the NoiseBus loudness must read 8.0 m.
##
## Run: tools/godot --headless --path game --script res://tests/probe_fairy_fail_radius.gd
## Exits 0 when both paths agree on the documented radius, 1 otherwise.

const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const THIEF_SOURCE := "res://src/player/thief_character.gd"

var fails: int = 0
var _heard: Array = []  # Array of [tag: String, loudness: float]


func _initialize() -> void:
	await process_frame
	var root: Window = get_root()
	if root == null:
		printerr("PROBE FAIL: no root")
		quit(1)
		return
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		printerr("PROBE FAIL: GameState autoload missing")
		quit(1)
		return
	gs.set("state", "playing")

	_phase_static()
	await _phase_runtime(root)
	print("FAIRY_FAIL_RADIUS_PROBE ", "PASS" if fails == 0 else "FAIL", " fails=", fails)
	quit(0 if fails == 0 else 1)


## Every blocked-fairy emission must use the documented constant.
func _phase_static() -> void:
	var src: String = FileAccess.get_file_as_string(THIEF_SOURCE)
	if src.is_empty():
		printerr("[static] FAIL: could not read ", THIEF_SOURCE)
		fails += 1
		return
	var bad: int = 0
	for line: String in src.split("\n"):
		if line.find("pickpocket_spotted") >= 0 and line.find("emit_noise") >= 0:
			if line.find("FAIRY_FAIL_RADIUS_M") < 0:
				printerr(
					"[static] FAIL: bare-loudness pickpocket_spotted emission: ", line.strip_edges()
				)
				bad += 1
	if bad == 0:
		print("[static] PASS: all fairy pickpocket_spotted emissions use FAIRY_FAIL_RADIUS_M")
	else:
		fails += bad


func _on_noise(_origin: Vector3, loudness: float, _source: Node, tag: String) -> void:
	_heard.append([tag, loudness])


func _phase_runtime(root: Window) -> void:
	var noise: Node = root.get_node_or_null("NoiseBus")
	if noise == null:
		printerr("[runtime] FAIL: NoiseBus autoload missing")
		fails += 1
		return
	noise.connect("noise_emitted", _on_noise)

	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	guard.name = "ProbeFairyGuard"
	guard.position = Vector3(0, 0, -2)
	guard.rotation = Vector3(0, PI, 0)  # face +Z: toward the player at the origin
	root.add_child(guard)
	guard.set_physics_process(false)  # freeze before the first tick: a live
	# guard faces the mark, ramps sight in ~2 frames and shoots it, and the
	# shock stagger flips can_act() so both tool paths return silently.
	var player: Node3D = (load(THIEF_SCRIPT) as GDScript).new() as Node3D
	player.name = "ProbeFairyThief"
	player.position = Vector3.ZERO
	root.add_child(player)
	player.set_physics_process(false)  # hold the fixture pose (no floor here)
	await process_frame
	await physics_frame
	guard.set("state", 0)
	player.set("pickpocket_cooldown", 0.0)

	# Sanity: the pose really is blocked (mark facing the player).
	if not bool(player.call("pickpocket_is_blocked", guard, player.global_position)):
		printerr("[runtime] FAIL: fixture pose is not blocked; probe setup wrong")
		fails += 1
		return

	# Path 1: blocked at throw time.
	_heard.clear()
	player.call("_use_pickpocket_fairy")
	await process_frame
	var throw_loud: float = _loudness_of("pickpocket_spotted")
	print("[runtime] throw-time blocked loudness=", throw_loud)
	if throw_loud < 0.0:
		printerr("[runtime] FAIL: throw-time blocked fairy emitted no pickpocket_spotted")
		fails += 1
	elif not is_equal_approx(throw_loud, 8.0):
		printerr("[runtime] FAIL: throw-time loudness ", throw_loud, " (want 8.0)")
		fails += 1
	else:
		print("[runtime] PASS: throw-time blocked fairy emits the documented 8.0 m")

	# Path 2: blocked at arrival time (mark turned mid-flight). Drive the
	# handler directly with the live throw-time geometry and sequence.
	_heard.clear()
	var seq: int = int(player.get("_fairy_seq"))
	player.call("_on_fairy_arrived", guard, player.global_position, seq)
	await process_frame
	var arrival_loud: float = _loudness_of("pickpocket_spotted")
	print("[runtime] arrival-time blocked loudness=", arrival_loud)
	if arrival_loud < 0.0:
		printerr("[runtime] FAIL: arrival-time blocked fairy emitted no pickpocket_spotted")
		fails += 1
	elif not is_equal_approx(arrival_loud, 8.0):
		printerr("[runtime] FAIL: arrival-time loudness ", arrival_loud, " (want documented 8.0 m)")
		fails += 1
	else:
		print("[runtime] PASS: arrival-time blocked fairy emits the documented 8.0 m")

	noise.disconnect("noise_emitted", _on_noise)
	player.queue_free()
	guard.queue_free()
	await process_frame


func _loudness_of(tag: String) -> float:
	for entry: Array in _heard:
		if str(entry[0]) == tag:
			return float(entry[1])
	return -1.0
