extends SceneTree
## Pickpocket-fairy fail-radius parity probe (stealth bug-hunt).
##
## Wave-3 integration (05-39): the invented FAIRY_FAIL_RADIUS_M (8.0 m) fail
## emit is DELETED at both sites — BP_PickpocketFairy_FollowActor authors no
## fail radius (MaximumFacingAngleToBlock 30 deg, FairySpeed 450, Life 20 s
## only), so a blocked fairy is silent. The old probe pinned 8.0 m on both
## paths; it now pins the authored absence: no pickpocket_spotted emission
## and no FAIRY_FAIL_RADIUS_M constant on either failure path.
##
## Phase S is static: no FAIRY_FAIL_RADIUS_M emission may exist in the fairy
## path (05-39). Phase R is behavioural: both failure paths must stay silent.
## CR457 Minor: path 2 drives the LIVE PickpocketFairy follow actor
## (deploy -> turn the mark mid-flight -> _fail("blocked")) instead of the
## retired _on_fairy_arrived no-op, and the static scan covers
## pickpocket_fairy.gd as well as thief_character.gd.
##
## Run: tools/godot --headless --path game --script res://tests/probe_fairy_fail_radius.gd
## Exits 0 when neither path emits the deleted radius, 1 otherwise.

const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const THIEF_SOURCE := "res://src/player/thief_character.gd"
const FAIRY_SCRIPT := "res://src/player/pickpocket_fairy.gd"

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
	# CR457 Minor: scan BOTH the throw-time site (thief_character.gd) and the
	# live flight path (pickpocket_fairy.gd _fail) — scanning only the former
	# left the arrival-time emission unguarded.
	var bad: int = 0
	for source_path: String in [THIEF_SOURCE, FAIRY_SCRIPT]:
		var src: String = FileAccess.get_file_as_string(source_path)
		if src.is_empty():
			printerr("[static] FAIL: could not read ", source_path)
			fails += 1
			bad += 1
			continue
		bad += _static_scan_source(src, source_path)
	if bad == 0:
		print("[static] PASS: no live FAIRY_FAIL_RADIUS_M emission on the fairy path (05-39)")
	else:
		fails += bad


func _static_scan_source(src: String, source_path: String) -> int:
	var bad: int = 0
	for line: String in src.split("\n"):
		if line.find("pickpocket_spotted") >= 0 and line.find("emit_noise") >= 0:
			if line.find("FAIRY_FAIL_RADIUS_M") < 0:
				printerr(
					"[static] FAIL: bare-loudness pickpocket_spotted emission: ", line.strip_edges()
				)
				bad += 1
		# Depth-1 closure (2026-12-09): a DELETION MENTION (any case: the
		# 05-39 remediation comments say "deleted" lowercase) is documentation,
		# not a live emission — the old uppercase-only exemption tripped on
		# the deletion comment itself. Live emissions are still caught above
		# (pickpocket_spotted+emit_noise without the constant) and by the
		# behavioural phase, which runs the real code paths.
		if (line.find("FAIRY_FAIL_RADIUS_M") >= 0
				and line.find("05-39") < 0
				and line.to_lower().find("delet") < 0):
			printerr(
				"[static] FAIL: FAIRY_FAIL_RADIUS_M still live (non-deletion mention): ", line.strip_edges()
			)
			bad += 1
	return bad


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

	# Path 1: blocked at throw time. 05-39: silent (no fail radius authored).
	_heard.clear()
	player.call("_use_pickpocket_fairy")
	await process_frame
	var throw_loud: float = _loudness_of("pickpocket_spotted")
	print("[runtime] throw-time blocked loudness=", throw_loud)
	if throw_loud >= 0.0:
		printerr("[runtime] FAIL: throw-time blocked fairy emitted pickpocket_spotted (invented fail radius, 05-39)")
		fails += 1
	else:
		print("[runtime] PASS: throw-time blocked fairy is silent (05-39)")

	# Path 2: blocked at arrival time (mark turned mid-flight). CR457 Minor:
	# drive the LIVE follow actor, not the retired _on_fairy_arrived no-op —
	# deploy with an unblocked mark, confirm it is flying, turn the mark to
	# face the thief mid-flight, and require the blocked failure to fire
	# before asserting silence (a no-op arrival passed even if _fail emitted).
	_heard.clear()
	guard.rotation = Vector3(0, -PI * 0.5, 0) # face +X: away from the thief at origin
	await process_frame
	if bool(player.call("pickpocket_is_blocked", guard, player.global_position)):
		printerr("[runtime] FAIL: pre-flight pose unexpectedly blocked; probe setup wrong")
		fails += 1
		noise.disconnect("noise_emitted", _on_noise)
		player.queue_free()
		guard.queue_free()
		await process_frame
		return
	var fairy_script: GDScript = load(FAIRY_SCRIPT) as GDScript
	if fairy_script == null:
		printerr("[runtime] FAIL: pickpocket_fairy.gd does not load")
		fails += 1
	else:
		var fairy: Node3D = fairy_script.call(
			"deploy",
			root,
			player.global_position,
			guard,
			player,
		) as Node3D
		if fairy == null:
			printerr("[runtime] FAIL: fairy deploy returned null")
			fails += 1
		else:
			fairy.set_meta("probe_fairy", true)
			await physics_frame
			await physics_frame
			var flying: bool = is_instance_valid(fairy) and not bool(fairy.get("_failed")) and not bool(fairy.get("_arrived"))
			print("[runtime] fairy flying pre-turn=", flying)
			if not flying:
				printerr("[runtime] FAIL: fairy not in flight before the turn; probe setup wrong")
				fails += 1
			else:
				# Turn the mark mid-flight to face the thief (blocked test).
				guard.rotation = Vector3(0, PI, 0)
				await process_frame
				if not bool(player.call("pickpocket_is_blocked", guard, player.global_position)):
					printerr("[runtime] FAIL: mid-flight turn did not block the mark; probe setup wrong")
					fails += 1
				else:
					var terminated: bool = false
					for i: int in range(90):
						await physics_frame
						if not is_instance_valid(fairy):
							terminated = true
							break
					print("[runtime] fairy terminated after block=", terminated)
					if not terminated:
						if is_instance_valid(fairy) and bool(fairy.get("_failed")):
							terminated = true
						else:
							printerr("[runtime] FAIL: fairy did not reach blocked failure after the turn")
							fails += 1
					var arrival_loud: float = _loudness_of("pickpocket_spotted")
					print("[runtime] arrival-time blocked loudness=", arrival_loud)
					if arrival_loud >= 0.0:
						printerr("[runtime] FAIL: arrival-time blocked fairy emitted pickpocket_spotted (invented fail radius, 05-39)")
						fails += 1
					else:
						print("[runtime] PASS: arrival-time blocked fairy is silent (05-39)")
			if is_instance_valid(fairy):
				fairy.queue_free()

	noise.disconnect("noise_emitted", _on_noise)
	player.queue_free()
	guard.queue_free()
	await process_frame


func _loudness_of(tag: String) -> float:
	for entry: Array in _heard:
		if str(entry[0]) == tag:
			return float(entry[1])
	return -1.0
