extends SceneTree
## #225 crank-gem capture-repro probe (Lane C, Sprint Wave-3). REPRO FIRST.
##
## Claim (issue #225, P5 ui_pixel_stats): crank-shot gem lit=0.002 vs
## safe_room lit=0.012, prompt ROIs clip top/bottom. Measurement, not
## verdict. This probe reproduces the gem/prompt pipeline headlessly:
##   * GameState.player_light_visibility -> _vis_smooth lerp ->
##     apply_light_gem_state -> authored-array slice selection /
##     fallback shader `lit_amount`, read back via light_gem_state();
##   * crank prompt label text width vs its fixed 180x22 box.
## Pixel fractions need a GPU capture (P5 harness, orchestrator-serial);
## headless can only prove/disprove pipeline fidelity. Verdict line:
##   CRANK_GEM_VERDICT reproduced|not-reproduced
## If the pipeline is faithful at every amount (including 0.002), the
## dark crank gem is pose lighting/capture-ROI, not a HUD defect:
## report not-verified, change no HUD code.
##
## Run: tools/godot --headless --path game --script res://tests/probe_crank_gem.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("CRANK_GEM TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	var hud_scr: GDScript = load("res://src/ui/hud.gd") as GDScript
	_check(hud_scr != null, "hud.gd loads")
	if hud_scr == null or gs == null:
		print("CRANK_GEM_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var hud: CanvasLayer = hud_scr.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame

	var faithful: bool = true
	var targets: Array = [0.002, 0.012, 0.2, 0.5, 0.9, 0.0, 1.0]
	for tv: Variant in targets:
		var target: float = float(tv)
		gs.set("player_light_visibility", target)
		for i: int in range(240):
			hud.call("_update_stealth_ball_and_soundwaves", null, 1.0 / 60.0, false)
		var st: Dictionary = hud.call("light_gem_state") as Dictionary
		var amount: float = float(st.get("amount", -1.0))
		var frac: float = float(st.get("lit_area_fraction", -1.0))
		var amount_ok: bool = absf(amount - target) <= 0.01
		var frac_ok: bool = is_equal_approx(frac, amount)
		print("CRANK_GEM amount_target=%.3f amount=%.4f lit_area=%.4f path=%s slice=%d" % [
			target, amount, frac, str(st.get("gem_path", "?")), int(st.get("slice_index", -1))])
		_check(amount_ok, "gem amount converges to visibility %.3f (got %.4f)" % [target, amount],
			"gem amount %.4f != visibility %.3f" % [amount, target])
		_check(frac_ok, "lit_area_fraction == amount at %.3f" % target,
			"lit_area %.4f != amount %.4f" % [frac, amount])
		faithful = faithful and amount_ok and frac_ok

	# Slice/shader fidelity across the full ramp.
	var st0: Dictionary = hud.call("light_gem_state") as Dictionary
	var bound: bool = bool(st0.get("array_bound", false))
	var prev_lit: float = -1.0
	var monotone: bool = true
	var nearest_ok: bool = true
	var table: Array = []
	var mapping: Dictionary = hud.get("_gem_array_mapping") as Dictionary
	if mapping.get("slices") is Array:
		table = mapping.get("slices") as Array
	for step: int in range(21):
		var a: float = float(step) / 20.0
		hud.call("apply_light_gem_state", a, Vector3(0.0, 0.0, 1.0), 0.0)
		if bound and not table.is_empty():
			# Replicate gem_slice_for scoring (hud.gd): lit gap plus, for a
			# directional array, angle_weight * normalised angle distance.
			var idx: int = int(hud.call("gem_slice_for", a, Vector3(0.0, 0.0, 1.0)))
			var kind: String = str(mapping.get("kind", ""))
			var weight: float = float(mapping.get("angle_weight", 0.35))
			var want_angle: float = rad_to_deg(atan2(0.0, 0.0))
			var lit: float = -1.0
			var my_score: float = INF
			var best_score: float = INF
			for e_v: Variant in table:
				var e: Dictionary = e_v as Dictionary
				var sc: float = absf(float(e.get("lit_fraction", 0.0)) - a)
				if kind == "directional":
					var da: float = absf(fposmod(float(e.get("angle_deg", 0.0)) - want_angle + 180.0, 360.0) - 180.0) / 180.0
					sc += weight * da
				best_score = minf(best_score, sc)
				if int(e.get("index", -99)) == idx:
					lit = float(e.get("lit_fraction", -1.0))
					my_score = sc
			if lit < prev_lit - 0.0001:
				monotone = false
			if idx < 0 or my_score > best_score + 0.0001:
				nearest_ok = false
			prev_lit = lit
		else:
			var mat: ShaderMaterial = hud.get("_stealth_orb_mat") as ShaderMaterial
			var param: float = float(mat.get_shader_parameter("lit_amount")) if mat != null else -1.0
			if absf(param - a) > 0.0001:
				nearest_ok = false
			prev_lit = a
	_check(monotone, "gem slice lit_fraction monotone over amount ramp 0..1 (bound=%s)" % str(bound),
		"gem slice selection not monotone (bound=%s)" % str(bound))
	_check(nearest_ok, "gem selection is nearest-lit (array) or exact lit_amount param (fallback)",
		"gem selection diverges from amount ramp (bound=%s)" % str(bound))
	faithful = faithful and monotone and nearest_ok
	print("CRANK_GEM path=%s array_bound=%s table=%d" % [str(st0.get("gem_path", "?")), str(bound), table.size()])

	# Crank prompt geometry: fixed 180x22 centred label, clip_text off,
	# 12 px font. Measure the rendered text width against the box.
	var lbl: Label = hud.get("_crank_prompt_lbl") as Label
	_check(lbl != null, "crank prompt label exists", "crank prompt label missing")
	if lbl != null:
		var font: Font = lbl.get_theme_font("font")
		var size_px: int = lbl.get_theme_font_size("font_size")
		var text_w: float = font.get_string_size(
			lbl.text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			size_px,
		).x if font != null else -1.0
		print("CRANK_GEM prompt text='%s' width=%.1f box=%.0fx%.0f clip_text=%s" % [
			lbl.text, text_w, lbl.size.x if lbl.size.x > 0.0 else 180.0, lbl.size.y if lbl.size.y > 0.0 else 22.0, str(lbl.clip_text)])
		_check(text_w > 0.0 and text_w <= 180.0,
			"crank prompt text fits its 180 px box (width=%.1f)" % text_w,
			"crank prompt text width %.1f exceeds/clips 180 px box" % text_w)
		_check(
			not lbl.clip_text,
			"crank prompt label does not clip text",
			"crank prompt clip_text=true",
		)

	var verdict: String = "not-reproduced" if faithful else "reproduced"
	print("CRANK_GEM_VERDICT ", verdict, " pipeline_faithful=", faithful)
	print("CRANK_GEM_SUMMARY: fails=", fails, " checks=", checks)
	hud.queue_free()
	quit(0 if fails == 0 else 1)
