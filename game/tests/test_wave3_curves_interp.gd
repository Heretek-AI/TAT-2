extends SceneTree
## Wave 3 parser lane regressions: GameData.eval_curve must honour the authored
## UE RichCurve InterpMode (Constant / Cubic / Linear), per-key on standalone
## curves and row-level (``ERichCurveInterpMode::RCIM_*``) on CurveTables.
##
## Authored specimens (extracted/json, shipped verbatim into
## game/data/generated/tables by parse_curves.py / parse_tables.py):
##   * Curve_AI_HeightDifferenceToStrengthMultiplier: {2.0, 1.0, RCIM_Constant}
##     -> {3.0, 0.0, RCIM_Linear} (per-key Constant hold; suite 65 already pins
##     this shape through _eval_keys).
##   * CT_AIStats.GuardKnockoutDuration: row InterpMode
##     ERichCurveInterpMode::RCIM_Constant, Keys {1.0->300, 2.0->180, 3.0->90}
##     (row-level Constant: holds 300 on [1,2) and 180 on [2,3); a lerp reads
##     240 / 135 instead).
##   * Curve_FallingDamage: RCIM_Cubic keys {0.0->0.0, LeaveTangent 0.0},
##     {0.7->0.40000004, ArriveTangent 1.2960153}, {1.0->1.0, ...}. Hermite
##     midpoint of segment 1 (t=0.35, s=0.5):
##     0.5*0 + 0.125*0.7*0.0 + 0.5*0.40000004 - 0.125*0.7*1.2960153
##     = 0.08659868125 (lerp reads 0.2).
##   * C_LightIntensityToRangeMultiplier: RCIM_Cubic zero tangents
##     {0.0->0.15} -> {1.0->1.0} = UE smoothstep; at t=0.25 (s=0.25):
##     0.15 + (3s^2-2s^3)*0.85 = 0.2828125 (lerp reads 0.3625).
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_wave3_curves_interp.gd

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
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData autoload missing")
	if gd == null:
		_finish()
		return

	# (1) Per-key RCIM_Constant holds the starting key's value (authored
	# HeightDifference keys, verbatim).
	var const_keys: Array = [
		{ "Time": 2.0, "Value": 1.0, "InterpMode": "RCIM_Constant" },
		{ "Time": 3.0, "Value": 0.0, "InterpMode": "RCIM_Linear" },
	]
	var c_mid: float = float(gd.call("_eval_keys", const_keys, 2.5, -1.0))
	_check(is_equal_approx(c_mid, 1.0),
		"per-key Constant holds 1.0 at 2.5 (got %.6f)" % c_mid,
		"per-key Constant @2.5 = %.6f, want 1.0" % c_mid)

	# (2) Row-level RCIM_Constant on a CurveTable (public eval_curve path):
	# CT_AIStats.GuardKnockoutDuration {1->300, 2->180, 3->90}.
	var ko_15: float = float(gd.call("eval_curve", "CT_AIStats", "GuardKnockoutDuration", 1.5, -1.0))
	_check(is_equal_approx(ko_15, 300.0),
		"row-level Constant KO duration holds 300 at x=1.5 (got %.6f)" % ko_15,
		"row-level Constant KO @1.5 = %.6f, want 300 (lerp would read 240)" % ko_15)
	var ko_25: float = float(gd.call("eval_curve", "CT_AIStats", "GuardKnockoutDuration", 2.5, -1.0))
	_check(is_equal_approx(ko_25, 180.0),
		"row-level Constant KO duration holds 180 at x=2.5 (got %.6f)" % ko_25,
		"row-level Constant KO @2.5 = %.6f, want 180 (lerp would read 135)" % ko_25)
	var ko_30: float = float(gd.call("eval_curve", "CT_AIStats", "GuardKnockoutDuration", 3.0, -1.0))
	_check(is_equal_approx(ko_30, 90.0),
		"row-level Constant KO duration drops to 90 at x=3.0 (got %.6f)" % ko_30,
		"row-level Constant KO @3.0 = %.6f, want 90" % ko_30)

	# (3) RCIM_Cubic Hermite midpoint vs authored Curve_FallingDamage keys.
	var fall_keys: Array = [
		{"Time": 0.0, "Value": 0.0, "InterpMode": "RCIM_Cubic",
			"ArriveTangent": 0.009709674, "LeaveTangent": 0.0,
			"TangentMode": "RCTM_Auto", "TangentWeightMode": "RCTWM_WeightedNone"},
		{"Time": 0.7, "Value": 0.40000004, "InterpMode": "RCIM_Cubic",
			"ArriveTangent": 1.2960153, "LeaveTangent": 1.2960153,
			"TangentMode": "RCTM_User", "TangentWeightMode": "RCTWM_WeightedNone"},
		{"Time": 1.0, "Value": 1.0, "InterpMode": "RCIM_Linear",
			"ArriveTangent": 0.05426467, "LeaveTangent": 0.05426467,
			"TangentMode": "RCTM_User", "TangentWeightMode": "RCTWM_WeightedNone"},
	]
	var fall_mid: float = float(gd.call("_eval_keys", fall_keys, 0.35, -1.0))
	_check(absf(fall_mid - 0.08659868125) < 0.0001,
		"Cubic Hermite midpoint @0.35 = %.8f (authored tangents)" % fall_mid,
		"Cubic @0.35 = %.8f, want 0.08659868 (lerp would read 0.2)" % fall_mid)

	# (4) Zero-tangent RCIM_Cubic is UE smoothstep (authored
	# C_LightIntensityToRangeMultiplier keys), at s=0.25.
	var light_keys: Array = [
		{"Time": 0.0, "Value": 0.15, "InterpMode": "RCIM_Cubic",
			"ArriveTangent": 0.0, "LeaveTangent": 0.0,
			"TangentMode": "RCTM_User", "TangentWeightMode": "RCTWM_WeightedNone"},
		{"Time": 1.0, "Value": 1.0, "InterpMode": "RCIM_Linear",
			"ArriveTangent": 0.0, "LeaveTangent": 0.0,
			"TangentMode": "RCTM_Auto", "TangentWeightMode": "RCTWM_WeightedNone"},
	]
	var light_q: float = float(gd.call("_eval_keys", light_keys, 0.25, -1.0))
	_check(absf(light_q - 0.2828125) < 0.0001,
		"zero-tangent Cubic = smoothstep @0.25 = %.8f" % light_q,
		"zero-tangent Cubic @0.25 = %.8f, want 0.2828125 (lerp would read 0.3625)" % light_q)

	# (5) RCIM_Linear still lerps; absent InterpMode keeps the legacy lerp.
	var lin_keys: Array = [
		{ "Time": 0.0, "Value": 0.0, "InterpMode": "RCIM_Linear" },
		{ "Time": 4.0, "Value": 8.0, "InterpMode": "RCIM_Linear" },
	]
	var lin_mid: float = float(gd.call("_eval_keys", lin_keys, 1.0, -1.0))
	_check(is_equal_approx(lin_mid, 2.0),
		"Linear lerps @1.0 = 2.0 (got %.6f)" % lin_mid,
		"Linear @1.0 = %.6f, want 2.0" % lin_mid)
	var bare_keys: Array = [{ "Time": 0.0, "Value": 0.0 }, { "Time": 4.0, "Value": 8.0 }]
	var bare_mid: float = float(gd.call("_eval_keys", bare_keys, 1.0, -1.0))
	_check(is_equal_approx(bare_mid, 2.0),
		"absent InterpMode keeps legacy lerp @1.0 = 2.0 (got %.6f)" % bare_mid,
		"absent-mode @1.0 = %.6f, want 2.0" % bare_mid)

	_finish()


func _finish() -> void:
	print("WAVE3_CURVES_INTERP_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)
