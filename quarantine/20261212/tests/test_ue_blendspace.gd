extends SceneTree
## UE BlendSpace evaluator contract (Depth-1 UE-ANIM): centre weight 1 /
## rate 1.0; BS_Ladder/BS_Pipe vertical extremes -> RateScale 1.5
## (discriminating vs raw 1.0); BS_HitReactAdd R -> 0.5; AimOffset pitch
## clamp at authored -90..90; unknown asset counted.
## Data cited per row in blendspace_evaluator.gd header (dump assets).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_ue_blendspace.gd

const EvalScript := preload("res://src/core/anim/blendspace_evaluator.gd")

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ev = EvalScript.new()
	# --- BS_Ladder centre + extremes (discriminating) ---
	var centre: Dictionary = ev.evaluate_ladder(0.0)
	_check(is_equal_approx(float(centre.get("rate_scale", -1.0)), 1.0),
		"ladder centre rate 1.0", "centre rate=%s" % str(centre.get("rate_scale")))
	_check(is_equal_approx(float((centre.get("weights", {}) as Dictionary).get("AN_Ladder_Idle", 0.0)), 1.0),
		"ladder centre weight Idle=1", "weights=%s" % str(centre.get("weights")))
	var up: Dictionary = ev.evaluate_ladder(166.5)
	_check(is_equal_approx(float(up.get("rate_scale", -1.0)), 1.5),
		"ladder up extreme rate 1.5 (Phase 166.5, BS_Ladder SampleData)",
		"up rate=%s" % str(up.get("rate_scale")))
	_check(str(up.get("dominant", "")) == "AN_Ladder_Move_Up",
		"ladder up dominant AN_Ladder_Move_Up", "dominant=%s" % str(up.get("dominant")))
	var down: Dictionary = ev.evaluate_ladder(-166.5)
	_check(is_equal_approx(float(down.get("rate_scale", -1.0)), 1.5),
		"ladder down extreme rate 1.5", "down rate=%s" % str(down.get("rate_scale")))
	# Mid-blend: halfway idle->up gives rate 1.25 (linear product).
	var mid: Dictionary = ev.evaluate_ladder(83.25)
	_check(is_equal_approx(float(mid.get("rate_scale", -1.0)), 1.25),
		"ladder mid rate 1.25", "mid rate=%s" % str(mid.get("rate_scale")))
	# Beyond authored range clamps to edge sample (rate stays 1.5).
	var beyond: Dictionary = ev.evaluate_ladder(500.0)
	_check(is_equal_approx(float(beyond.get("rate_scale", -1.0)), 1.5),
		"ladder beyond-range clamps to edge 1.5", "beyond=%s" % str(beyond.get("rate_scale")))
	# --- BS_Pipe extremes ---
	var pipe_up: Dictionary = ev.evaluate_pipe(166.5)
	_check(is_equal_approx(float(pipe_up.get("rate_scale", -1.0)), 1.5),
		"pipe up extreme rate 1.5", "pipe rate=%s" % str(pipe_up.get("rate_scale")))
	_check(str(pipe_up.get("dominant", "")) == "AN_Pipe_Move_Up",
		"pipe dominant AN_Pipe_Move_Up", "dominant=%s" % str(pipe_up.get("dominant")))
	# --- BS_HitReactAdd: R sample RateScale 0.5, others 1.0 ---
	var hit_r: Dictionary = ev.evaluate_hit_react(0.5, 0.0)
	_check(is_equal_approx(float(hit_r.get("rate_scale", -1.0)), 0.5),
		"hit-react R rate 0.5", "hit rate=%s" % str(hit_r.get("rate_scale")))
	_check(str(hit_r.get("dominant", "")) == "AN_HitReactAdd_R",
		"hit-react dominant R", "dominant=%s" % str(hit_r.get("dominant")))
	var hit_n: Dictionary = ev.evaluate_hit_react(0.0, 0.0)
	_check(is_equal_approx(float(hit_n.get("rate_scale", -1.0)), 1.0),
		"hit-react neutral rate 1.0", "neutral=%s" % str(hit_n.get("rate_scale")))
	var hit_f: Dictionary = ev.evaluate_hit_react(0.0, 1.0)
	_check(is_equal_approx(float(hit_f.get("rate_scale", -1.0)), 1.0),
		"hit-react F rate 1.0", "F=%s" % str(hit_f.get("rate_scale")))
	# --- AimOffset: authored limits Yaw -180..180, Pitch -90..90 ---
	var ao: Dictionary = ev.evaluate_aim_offset(45.0, 45.0)
	_check(is_equal_approx(float(ao.get("yaw_deg", 0.0)), 45.0),
		"AO yaw passthrough", "yaw=%s" % str(ao.get("yaw_deg")))
	_check(is_equal_approx(float(ao.get("rate_scale", -1.0)), 1.0),
		"AO rate 1.0 (all samples authored 1.0)",
		"AO rate=%s" % str(ao.get("rate_scale")))
	var ao_clamp: Dictionary = ev.evaluate_aim_offset(0.0, 150.0)
	_check(is_equal_approx(float(ao_clamp.get("pitch_deg", 0.0)), 90.0),
		"AO pitch clamps to authored max 90", "pitch=%s" % str(ao_clamp.get("pitch_deg")))
	var ao_clamp_lo: Dictionary = ev.evaluate_aim_offset(0.0, -200.0)
	_check(is_equal_approx(float(ao_clamp_lo.get("pitch_deg", 0.0)), -90.0),
		"AO pitch clamps to authored min -90", "pitch=%s" % str(ao_clamp_lo.get("pitch_deg")))
	var ao_weights: Dictionary = ao.get("weights", {}) as Dictionary
	var total_w: float = 0.0
	for k in ao_weights.keys():
		total_w += float(ao_weights[k])
	_check(is_equal_approx(total_w, 1.0),
		"AO weights sum 1.0", "sum=%f" % total_w)
	# --- Unknown asset counted ---
	EvalScript.reset_unknown_count()
	var unk: Dictionary = ev.evaluate_named("BS_DoesNotExist", 0.0, 0.0)
	_check(is_equal_approx(float(unk.get("rate_scale", -1.0)), 1.0),
		"unknown asset falls back rate 1.0", "rate=%s" % str(unk.get("rate_scale")))
	_check(EvalScript.unknown_asset_count() == 1,
		"unknown asset counted == 1", "count=%d" % EvalScript.unknown_asset_count())
	# Named ladder through the dispatcher reaches the same 1.5.
	var named: Dictionary = ev.evaluate_named("BS_Ladder", 0.0, 166.5)
	_check(is_equal_approx(float(named.get("rate_scale", -1.0)), 1.5),
		"named BS_Ladder up rate 1.5", "named=%s" % str(named.get("rate_scale")))
	_finish()


func _finish() -> void:
	print("UE_BLENDSPACE_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
