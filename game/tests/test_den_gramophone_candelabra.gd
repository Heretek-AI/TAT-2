extends SceneTree
## Den gramophone AiStim + candelabra fade/cue regression (audit rows
## _fresh_03_den 03-11 / 03-12 + gramophone AiStim; graph pins in
## _fresh_final_evidence12 Task 2):
## - BP_Phonograph.ReportAiNoise: while playing, a NoiseBus stimulus tagged
##   "gramophone" must arrive from the StimSource anchor within ~2.6 s
##   (authored AiStimPeriod = 2.0 CDO). Pre-fix: zero emissions ever.
## - BP_CandelabraTableA: toggling must fade spot light_energy over the
##   authored timeline (UseLightFade, playrate 0.25 x TimelineLength 1.0)
##   instead of instantly flipping visibility/energy, hide only at
##   fade-out end, and fire the authored Candleabra_On/Off cue keys
##   (play_cue + recorded last_sfx_cue). Pre-fix: instant flip, cue "on"/"off".
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_den_gramophone_candelabra.gd

const GRAMO_DEADLINE_MS: int = 2600
const FADE_OUT_WAIT_MS: int = 2300

var _fails: int = 0
var _gramo_hits: int = 0
var _gramo_first_ms: int = -1
var _gramo_origin: Vector3 = Vector3.ZERO
var _gramo_loudness: float = -1.0
var _gramo_stim_tag: String = ""
var _gramo_stim_max: float = -1.0
var _toggle_ms: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		print("FAIL: ", fail_msg)
		_fails += 1


func _on_noise_record(record: Dictionary) -> void:
	if str(record.get("tag", "")) == "gramophone":
		_gramo_hits += 1
		if _gramo_first_ms < 0:
			_gramo_first_ms = Time.get_ticks_msec() - _toggle_ms
			var origin_v: Variant = record.get("origin", Vector3.ZERO)
			if origin_v is Vector3:
				_gramo_origin = origin_v as Vector3
			_gramo_loudness = float(record.get("loudness_m", -1.0))
			_gramo_stim_tag = str(record.get("stim_tag", ""))
			var stim_v: Variant = record.get("stim", {})
			if stim_v is Dictionary:
				_gramo_stim_max = float((stim_v as Dictionary).get("max_range_m", -1.0))


func _find_by_script(root_node: Node, suffix: String) -> Array:
	var out: Array = []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n == null:
			continue
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path.ends_with(suffix):
			out.append(n)
		for c: Node in n.get_children():
			stack.append(c)
	return out


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	var h: RefCounted = helpers_scr.new(self)
	var den_res: Dictionary = await h.instantiate_mission(1, 240, 1)
	var mission: Node = den_res.get("mission", null) as Node
	_check(mission != null, "Den mission instantiated", "Den mission failed to instantiate")
	if mission == null:
		print("DEN_GRAMO_CANDELABRA_SUMMARY: fails=", _fails)
		quit(1)
		return
	await process_frame
	await physics_frame
	await process_frame

	var am: Node = root.get_node_or_null("/root/AudioManager")
	var nb: Node = root.get_node_or_null("/root/NoiseBus")
	_check(am != null and nb != null, "AudioManager + NoiseBus autoloads present",
		"autoload missing am=%s nb=%s" % [str(am), str(nb)])
	if nb != null and nb.has_signal("noise_record_emitted"):
		nb.connect("noise_record_emitted", Callable(self, "_on_noise_record"))

	# --- Gramophone AiStim leg ---
	var gram_nodes: Array = _find_by_script(mission, "den_gramophone_area.gd")
	_check(not gram_nodes.is_empty(), "gramophone area found (%d)" % gram_nodes.size(),
		"gramophone area not found")
	if not gram_nodes.is_empty() and am != null:
		var gram: Node3D = gram_nodes[0] as Node3D
		_toggle_ms = Time.get_ticks_msec()
		gram.call("interact", null)
		await process_frame
		var playing_now: bool = bool(am.call("is_gramophone_playing"))
		_check(playing_now, "gramophone playing after interact", "gramophone not playing after interact")
		while _gramo_hits == 0 and Time.get_ticks_msec() - _toggle_ms < GRAMO_DEADLINE_MS:
			await create_timer(0.05).timeout
		print("MEASURE gramophone hits=", _gramo_hits, " first_ms=", _gramo_first_ms,
			" origin=", _gramo_origin, " anchor=", gram.global_position)
		_check(_gramo_hits >= 1,
			"gramophone-tagged NoiseBus stimulus within 2.6s (first=%dms)" % _gramo_first_ms,
			"no gramophone NoiseBus stimulus within 2.6s (hits=%d)" % _gramo_hits)
		if _gramo_hits >= 1:
			_check(_gramo_origin.distance_to(gram.global_position) < 1.0,
				"stimulus origin at StimSource anchor",
				"stimulus origin %s != anchor %s" % [str(_gramo_origin), str(gram.global_position)])
			# Authored range: DT_HearingStimProperties Phonograph MaxRange
			# 2000 cm = 20.0 m (hearing.json stimuli[32]); the emitted
			# magnitude must match it, not the deleted 10.0 m PORT_DECISION.
			_check(absf(_gramo_loudness - 20.0) < 0.001,
				"gramophone AiStim magnitude is authored 20.0 m (DT Phonograph MaxRange 2000 cm)",
				"gramophone AiStim magnitude %.3f != 20.0 m (authored DT Phonograph MaxRange)" % _gramo_loudness)
			_check(_gramo_stim_tag == "AI.Stim.Hearing.Device.Phonograph"
					and absf(_gramo_stim_max - 20.0) < 0.001,
				"gramophone resolves authored Phonograph stim row (max_range_m 20.0)",
				"gramophone stim tag=%s max=%.3f (want Device.Phonograph / 20.0)" % [_gramo_stim_tag, _gramo_stim_max])
		am.call("stop_gramophone")
		await process_frame

	# --- Candelabra fade + cue leg ---
	var cand_nodes: Array = _find_by_script(mission, "den_candelabra_area.gd")
	_check(not cand_nodes.is_empty(), "candelabra area(s) found (%d)" % cand_nodes.size(),
		"candelabra area not found")
	if not cand_nodes.is_empty():
		var cand: Node = cand_nodes[0] as Node
		var spot: SpotLight3D = cand.get("_spot") as SpotLight3D
		var captured: float = float(cand.get("_spot_energy"))
		var was_lit: bool = bool(cand.get("lit"))
		print("MEASURE candelabra node=", cand.name, " lit0=", was_lit,
			" captured=", captured, " spot=", str(spot),
			" energy0=", (spot.light_energy if spot != null else -1.0),
			" visible0=", (spot.visible if spot != null else false))
		_check(spot != null and is_instance_valid(spot) and captured > 0.0,
			"candelabra spot bound with captured energy %.3f" % captured,
			"candelabra spot unbound (spot=%s captured=%.3f)" % [str(spot), captured])
		_check(was_lit, "candelabra starts lit", "candelabra starts unlit")
		if am != null:
			_check(bool(am.call("has_real_clip", "candelabra_on")),
				"candelabra_on cue pin resolves a real clip",
				"candelabra_on cue pin unresolved (no CUE_PINS entry/clip)")
			_check(bool(am.call("has_real_clip", "candelabra_off")),
				"candelabra_off cue pin resolves a real clip",
				"candelabra_off cue pin unresolved (no CUE_PINS entry/clip)")
		if spot != null and is_instance_valid(spot) and captured > 0.0:
			# Toggle OFF: fade-out must be mid-transition at +1 frame, not final.
			cand.call("interact", null)
			var off_cue: String = str(cand.get("last_sfx_cue"))
			_check(not bool(cand.get("lit")), "candelabra toggled off", "candelabra lit did not flip off")
			_check(spot.visible,
				"spot still visible at fade-out start (no instant flip)",
				"spot hidden instantly on toggle-off (visible=false at +0 frames)")
			_check(off_cue == "candelabra_off",
				"off cue recorded as candelabra_off",
				"off cue recorded as '%s' (want candelabra_off)" % off_cue)
			await create_timer(0.5).timeout
			var mid_out: float = spot.light_energy
			print("MEASURE fade-out +0.5s energy=", mid_out, " captured=", captured,
				" visible=", spot.visible)
			_check(mid_out > 0.0 and mid_out < captured and spot.visible,
				"fade-out mid-transition at +0.5s energy=%.3f" % mid_out,
				"fade-out not mid-transition at +0.5s energy=%.3f visible=%s" % [mid_out, str(spot.visible)])
			var waited_ms: int = 500
			while waited_ms < FADE_OUT_WAIT_MS:
				await create_timer(0.1).timeout
				waited_ms += 100
			print("MEASURE fade-out end energy=", spot.light_energy, " visible=", spot.visible)
			_check(spot.light_energy <= 0.01 and not spot.visible,
				"fade-out complete: energy~0 and hidden at end",
				"fade-out end state energy=%.3f visible=%s" % [spot.light_energy, str(spot.visible)])
			# Toggle ON: fade-in must start near 0, not jump to captured.
			cand.call("interact", null)
			var on_cue: String = str(cand.get("last_sfx_cue"))
			await process_frame
			print("MEASURE fade-in +1f energy=", spot.light_energy, " captured=", captured,
				" visible=", spot.visible)
			_check(spot.light_energy < captured * 0.5 and spot.visible,
				"fade-in mid-transition at +1 frame energy=%.3f" % spot.light_energy,
				"fade-in instant at +1 frame energy=%.3f (captured=%.3f)" % [spot.light_energy, captured])
			_check(on_cue == "candelabra_on",
				"on cue recorded as candelabra_on",
				"on cue recorded as '%s' (want candelabra_on)" % on_cue)
			await create_timer(0.5).timeout
			print("MEASURE fade-in +0.5s energy=", spot.light_energy, " captured=", captured)
			_check(spot.light_energy > 0.0 and spot.light_energy < captured * 0.5,
				"fade-in still rising at +0.5s energy=%.3f" % spot.light_energy,
				"fade-in at +0.5s energy=%.3f (want 0 < e < %.3f)" % [spot.light_energy, captured * 0.5])

	await h.free_node(mission)
	await process_frame
	await process_frame
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		await process_frame
		await process_frame
	VfxManager.cleanup_static_caches()
	GuardAnimationLibrary.cleanup_static_caches()
	ArtNouveauTheme.cleanup_static_caches()
	print("DEN_GRAMO_CANDELABRA_SUMMARY: fails=", _fails)
	quit(1 if _fails > 0 else 0)
