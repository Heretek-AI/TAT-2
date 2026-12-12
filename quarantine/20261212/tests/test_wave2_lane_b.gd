extends SceneTree
## Wave2 Lane B regression suite (audit-20261207 defect wave).
##
## Covers:
##   1. Civilian sight escalation: `CivilianNPC.sight_row()` hardcoded the
##      authored Fresh row (15 m / 50 deg). It must select
##      `SightModel.row("civilian", escalation)` from the civilian's own
##      escalation state (Mindful 20 m, Vigilant 25 m / 60 deg, Drowsy 10 m),
##      fall back to Fresh for an unknown row, and be driven by the existing
##      suspicion hooks (`_start_flee` -> Vigilant, calm-cooldown expiry ->
##      Fresh, knockout -> Drowsy / wake -> Mindful).
##   2. Guard alert fan: three bar meshes above the head, driven from
##      `_update_indicator` alongside the unchanged Label3D text --
##      NEUTRAL hidden, SUSPICIOUS 1 dim-amber bar, ALERTED 2 orange-red
##      bars, COMBAT 3 bright-crimson bars, SEARCH 1 bar, KNOCKED_OUT
##      hidden (including immediately on `knock_out()`, whose KO early
##      return would otherwise freeze the combat fan).
##
## Run (from the worktree root, serialized):
##   tools/godot --headless --path game --script res://tests/test_wave2_lane_b.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const CIVILIAN_SCRIPT := "res://src/ai/civilian_npc.gd"
# GuardAI.Alertness values (guard_ai.gd enum order).
const ST_NEUTRAL: int = 0
const ST_SUSPICIOUS: int = 1
const ST_ALERTED: int = 2
const ST_COMBAT: int = 3
const ST_SEARCH: int = 4
const ST_KNOCKED_OUT: int = 5
# Alert-fan colours pinned against guard_ai.gd.
const FAN_AMBER := Color(0.9, 0.62, 0.15, 0.9)
const FAN_ORANGE_RED := Color(1.0, 0.35, 0.08, 0.95)
const FAN_CRIMSON := Color(1.0, 0.07, 0.1, 1.0)
const FAN_SEARCH := Color(1.0, 0.6, 0.1, 0.9)

var fails: int = 0
var checks: int = 0
var _host: Node3D = null


func _check(ok: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _finish() -> void:
	if _host != null and is_instance_valid(_host):
		_host.free()
		_host = null
	print("WAVE2_LANE_B_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


func _make_host() -> Node3D:
	var host := Node3D.new()
	host.name = "Wave2LaneBHost"
	get_root().add_child(host)
	# Floor so the civilian calm-expiry case runs real physics frames.
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(40.0, 1.0, 40.0)
	fcol.shape = fshape
	floor_body.add_child(fcol)
	host.add_child(floor_body)
	floor_body.global_position = Vector3(0.0, -0.5, 0.0)
	return host


func _make_civilian(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(CIVILIAN_SCRIPT) as GDScript
	var civ: CharacterBody3D = script.new() as CharacterBody3D
	civ.call("setup", "", "", pos)
	_host.add_child(civ)
	civ.global_position = pos
	civ.set_physics_process(false)
	civ.set_process(false)
	return civ


func _make_guard(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(GUARD_SCRIPT) as GDScript
	var guard: CharacterBody3D = script.new() as CharacterBody3D
	_host.add_child(guard)
	guard.global_position = pos
	guard.set_physics_process(false)
	guard.set_process(false)
	return guard


func _sight_radius(civ: CharacterBody3D) -> float:
	var row: Dictionary = civ.call("sight_row") as Dictionary
	return float(row.get("sight_radius_m", -1.0))


func _run_civilian_cases() -> void:
	var civ: CharacterBody3D = _make_civilian(Vector3.ZERO)
	await process_frame
	await process_frame

	# --- Default: Fresh authored row (control, passes pre-fix too) ----------
	_check(str(civ.get("escalation")) == "Fresh",
		"civilian escalation defaults to Fresh",
		"civilian escalation default is %s, expected Fresh" % str(civ.get("escalation")))
	_check(is_equal_approx(_sight_radius(civ), 15.0),
		"civilian default sight_row is the Fresh 15 m row",
		"civilian default sight radius is %s, expected 15.0 (Fresh)" % str(_sight_radius(civ)))

	# --- Escalation selects the authored civilian row -----------------------
	civ.set("escalation", "Mindful")
	_check(is_equal_approx(_sight_radius(civ), 20.0),
		"civilian Mindful sight_row is the authored 20 m row",
		"civilian Mindful sight radius is %s, expected 20.0" % str(_sight_radius(civ)))
	civ.set("escalation", "Vigilant")
	var vig_row: Dictionary = civ.call("sight_row") as Dictionary
	_check(is_equal_approx(float(vig_row.get("sight_radius_m", -1.0)), 25.0)
			and is_equal_approx(float(vig_row.get("peripheral_half_angle_deg", -1.0)), 60.0),
		"civilian Vigilant sight_row is the authored 25 m / 60 deg row",
		"civilian Vigilant row radius=%s half=%s, expected 25.0 / 60.0" % [
			str(vig_row.get("sight_radius_m")), str(vig_row.get("peripheral_half_angle_deg"))])
	civ.set("escalation", "Drowsy")
	_check(is_equal_approx(_sight_radius(civ), 10.0),
		"civilian Drowsy sight_row is the authored 10 m row",
		"civilian Drowsy sight radius is %s, expected 10.0" % str(_sight_radius(civ)))

	# --- Unknown escalation falls back to Fresh -----------------------------
	civ.set("escalation", "BogusRow")
	_check(is_equal_approx(_sight_radius(civ), 15.0),
		"civilian unknown escalation falls back to the Fresh row",
		"civilian BogusRow sight radius is %s, expected 15.0 (Fresh fallback)" % str(_sight_radius(civ)))
	civ.set("escalation", "")
	_check(is_equal_approx(_sight_radius(civ), 15.0),
		"civilian empty escalation falls back to the Fresh row",
		"civilian empty-escalation sight radius is %s, expected 15.0 (Fresh fallback)" % str(_sight_radius(civ)))

	# --- Existing suspicion hook drives escalation --------------------------
	# _start_flee is the shared witness/hearing reaction: a civilian who has
	# seen (or heard) the threat is Vigilant until it calms down again.
	civ.set("escalation", "Fresh")
	civ.call("_start_flee", Vector3(5.0, 0.0, 0.0))
	_check(str(civ.get("escalation")) == "Vigilant" and is_equal_approx(_sight_radius(civ), 25.0),
		"civilian _start_flee raises escalation to Vigilant (25 m row)",
		"civilian after _start_flee escalation=%s radius=%s, expected Vigilant / 25.0" % [
			str(civ.get("escalation")), str(_sight_radius(civ))])

	# --- Knockout / wake hooks ----------------------------------------------
	civ.set("escalation", "Fresh")
	civ.set("mode", 0) # Mode.WANDER (reset from FLEE above)
	civ.call("take_knockout", 999.0)
	_check(str(civ.get("escalation")) == "Drowsy" and is_equal_approx(_sight_radius(civ), 10.0),
		"civilian knockout drops escalation to Drowsy (10 m row)",
		"civilian after knockout escalation=%s radius=%s, expected Drowsy / 10.0" % [
			str(civ.get("escalation")), str(_sight_radius(civ))])
	civ.call("_wake_from_downed")
	_check(str(civ.get("escalation")) == "Mindful" and is_equal_approx(_sight_radius(civ), 20.0),
		"civilian waking from knockout is Mindful (20 m row)",
		"civilian after wake escalation=%s radius=%s, expected Mindful / 20.0" % [
			str(civ.get("escalation")), str(_sight_radius(civ))])

	# --- Calm-cooldown expiry decays back to Fresh (real physics frames) ----
	civ.set("mode", 0) # WANDER
	civ.set("velocity", Vector3.ZERO)
	civ.set("_calm_cooldown", 0.05)
	civ.set_physics_process(true)
	for _i: int in range(30):
		await physics_frame
		if str(civ.get("escalation")) == "Fresh":
			break
	civ.set_physics_process(false)
	_check(str(civ.get("escalation")) == "Fresh" and is_equal_approx(_sight_radius(civ), 15.0),
		"civilian calm-cooldown expiry decays escalation to Fresh (15 m row)",
		"civilian after calm expiry escalation=%s radius=%s, expected Fresh / 15.0" % [
			str(civ.get("escalation")), str(_sight_radius(civ))])
	civ.free()


func _fan_bars(guard: CharacterBody3D) -> Array:
	var bars: Variant = guard.get("_alert_fan_bars")
	return bars as Array if bars is Array else []


func _visible_fan_count(guard: CharacterBody3D) -> int:
	var n: int = 0
	for bar_v: Variant in _fan_bars(guard):
		var bar := bar_v as MeshInstance3D
		if bar != null and bar.visible:
			n += 1
	return n


func _fan_color(guard: CharacterBody3D) -> Color:
	for bar_v: Variant in _fan_bars(guard):
		var bar := bar_v as MeshInstance3D
		if bar != null and bar.visible:
			var mat := bar.get_active_material(0) as StandardMaterial3D
			if mat != null:
				return mat.albedo_color
	return Color(-1.0, -1.0, -1.0, -1.0)


func _run_guard_cases() -> void:
	var guard: CharacterBody3D = _make_guard(Vector3(0.0, 0.0, 10.0))
	await process_frame
	await process_frame

	var indicator: Label3D = guard.get("alert_indicator") as Label3D
	var bars: Array = _fan_bars(guard)
	_check(indicator != null and bars.size() == 3,
		"guard alert fan built: 3 bars with the Label3D indicator",
		"guard fan bars=%d indicator=%s, expected 3 bars" % [
			bars.size(), str(indicator != null)])
	if bars.size() != 3:
		guard.free()
		return
	var all_above_head: bool = true
	var all_meshes: bool = true
	for bar_v: Variant in bars:
		var bar := bar_v as MeshInstance3D
		if bar == null or bar.mesh == null:
			all_meshes = false
		elif bar.position.y <= 2.56:
			all_above_head = false
	_check(all_meshes, "guard alert fan bars are MeshInstance3D meshes",
		"guard alert fan bar missing its mesh")
	_check(all_above_head, "guard alert fan bars sit above the head (y > 2.56)",
		"guard alert fan bar at/below the indicator height (y <= 2.56)")

	# state, expected visible bars, expected first-bar colour, expected label
	var cases: Array = [
		[ST_NEUTRAL, 0, Color(-1.0, -1.0, -1.0, -1.0), ""],
		[ST_SUSPICIOUS, 1, FAN_AMBER, "?"],
		[ST_ALERTED, 2, FAN_ORANGE_RED, "!"],
		[ST_COMBAT, 3, FAN_CRIMSON, "!!"],
		[ST_SEARCH, 1, FAN_SEARCH, "?"],
		[ST_KNOCKED_OUT, 0, Color(-1.0, -1.0, -1.0, -1.0), "ZZZ"],
	]
	var state_names: Array = ["NEUTRAL", "SUSPICIOUS", "ALERTED", "COMBAT", "SEARCH", "KNOCKED_OUT"]
	for ci: int in range(cases.size()):
		var c: Array = cases[ci]
		var state_id: int = int(c[0])
		var want_count: int = int(c[1])
		var want_color: Color = c[2]
		var want_text: String = str(c[3])
		guard.set("state", state_id)
		guard.set("detection", 100.0)
		guard.call("_update_indicator")
		var got_count: int = _visible_fan_count(guard)
		var got_color: Color = _fan_color(guard)
		var color_ok: bool = true
		if want_count > 0:
			color_ok = got_color.is_equal_approx(want_color)
		# Lit bars must be the bottom prefix (bar 0 first), never a gap.
		var prefix_ok: bool = true
		var seen_hidden: bool = false
		for bar_v: Variant in bars:
			var bar := bar_v as MeshInstance3D
			if bar != null and not bar.visible:
				seen_hidden = true
			elif bar != null and bar.visible and seen_hidden:
				prefix_ok = false
		_check(got_count == want_count and color_ok and prefix_ok
				and indicator != null and indicator.text == want_text,
			"guard %s: %d fan bar(s), label '%s' unchanged" % [
				state_names[ci],
				want_count,
				want_text,
			],
			"guard %s: bars=%d color=%s prefix=%s label='%s', expected %d bar(s) label '%s'" % [
				state_names[ci], got_count, str(got_color), str(prefix_ok),
				indicator.text if indicator != null else "<null>", want_count, want_text])

	# knock_out() hides the fan immediately (KO physics early-returns before
	# _update_indicator, so a frozen COMBAT fan must not survive the KO).
	guard.set("state", ST_COMBAT)
	guard.call("_update_indicator")
	var combat_bars: int = _visible_fan_count(guard)
	guard.call("knock_out", 30.0)
	_check(combat_bars == 3 and _visible_fan_count(guard) == 0,
		"guard knock_out hides the alert fan immediately",
		"guard fan after knock_out=%d (combat baseline=%d), expected 0" % [
			_visible_fan_count(guard), combat_bars])
	guard.free()


func _run() -> void:
	await process_frame
	_host = _make_host()
	await _run_civilian_cases()
	await _run_guard_cases()
	_finish()
