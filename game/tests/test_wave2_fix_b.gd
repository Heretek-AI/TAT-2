extends SceneTree
## Wave-2 Lane B regression suite (audit-20261207 defect wave, branch
## audit/wave2-integration-20261207).
##
## Pins the four Lane B fixes against authored data:
##   1. Smoke LOS failover: a guard with level_ctrl == null still honours
##      mission smoke via the "mission" group (KF041-KF042; the turret and
##      civilian gates already read the group directly). Guard can_see path is
##      covered through the public `can_see`-adjacent helper `_smoke_blocks`.
##   2. Sap radii split: the goo puddle (Puddle Radius 200 cm) and the light
##      short-circuit search (InhibitableActorSearchRadius 150 cm) are
##      different authored fields (BP_MagicSlime_ExplodingProjectile CDO);
##      the lifespans are 30 s (BP_MagicSlime_Inhibitor CDO InitialLifeSpan);
##      the sap KO is 10 s (GA_MagicSlime_GuardKnockdown SlipDuration +
##      GE_MagicSlime_Knockdown duration).
##   3. KO durations: GuardKnockoutDuration keys 300/180/90 s at curve x 1/2/3
##      (CT_AIStats; GameState.difficulty NOVICE/THIEF/MASTER_THIEF = 1/2/3);
##      CivilianKnockoutDuration 60/60 s. Guard knock_out() reads the live
##      curve (180.0 fallback = Thief row); the civilian keeps the raw 60 s.
##   4. Astral invisibility is a PORT_DECISION: no shipped BP/GE/StateTree
##      astral-perception source exists in the dumps, so both AI listeners
##      gate on it symmetrically (guard _can_see_player/_hear, civilian
##      _is_hidden_from_civilians/_on_noise_record) and stay symmetric.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_wave2_fix_b.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const CIVILIAN_SCRIPT := "res://src/ai/civilian_npc.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const PUDDLE_SCRIPT := "res://src/interact/slip_puddle.gd"
## Minimal mission-group smoke provider: a 5 m test box around the origin.
const SMOKE_PROVIDER_SCRIPT := preload("res://tests/test_wave2_fix_b_smoke.gd")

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
	print("WAVE2_FIX_B_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


func _make_host() -> Node3D:
	var host := Node3D.new()
	host.name = "Wave2FixBHost"
	get_root().add_child(host)
	host.add_to_group("mission")
	return host


func _make_guard(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(GUARD_SCRIPT) as GDScript
	var guard: CharacterBody3D = script.new() as CharacterBody3D
	_host.add_child(guard)
	guard.global_position = pos
	guard.set_physics_process(false)
	guard.set_process(false)
	return guard


func _make_civilian(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(CIVILIAN_SCRIPT) as GDScript
	var civ: CharacterBody3D = script.new() as CharacterBody3D
	civ.call("setup", "", "", pos)
	_host.add_child(civ)
	civ.global_position = pos
	civ.set_physics_process(false)
	civ.set_process(false)
	return civ


func _run_smoke_failover() -> void:
	var guard: CharacterBody3D = _make_guard(Vector3.ZERO)
	await process_frame
	await process_frame
	_check(guard.get("level_ctrl") == null,
		"smoke: directly-built guard has null level_ctrl (failover path live)",
		"smoke: guard level_ctrl is set, failover path not exercised")
	# No smoke provider anywhere: fail-open, sees through.
	_check(guard.call("_smoke_blocks", Vector3.ZERO, Vector3(4.0, 1.0, 0.0)) == false,
		"smoke: no provider fails open (no false darkness)",
		"smoke: fail-open broken with no provider")
	# level_ctrl preference branch: a Node provider on level_ctrl blocks.
	var provider := Node.new()
	provider.set_script(SMOKE_PROVIDER_SCRIPT)
	_host.add_child(provider)
	guard.set("level_ctrl", provider)
	_check(guard.call("_smoke_blocks", Vector3.ZERO, Vector3(4.0, 1.0, 0.0)) == true,
		"smoke: level_ctrl provider blocks (preferred branch, 5x5x4 m AABB)",
		"smoke: level_ctrl provider did not block")
	guard.set("level_ctrl", null)
	_check(guard.call("_smoke_blocks", Vector3.ZERO, Vector3(4.0, 1.0, 0.0)) == false,
		"smoke: level_ctrl cleared, back to fail-open",
		"smoke: stale level_ctrl block after clear")
	# Mission-group failover: the same provider on the "mission" group blocks
	# a guard whose level_ctrl is null (turret/civilian lookup shape).
	_host.set_script(SMOKE_PROVIDER_SCRIPT)
	_check(guard.call("_smoke_blocks", Vector3.ZERO, Vector3(4.0, 1.0, 0.0)) == true,
		"smoke: mission-group provider blocks with null level_ctrl",
		"smoke: mission-group failover did not block")
	_host.set_script(null)
	provider.free()
	_check(guard.call("_smoke_blocks", Vector3.ZERO, Vector3(4.0, 1.0, 0.0)) == false,
		"smoke: provider removed, back to fail-open",
		"smoke: stale mission-group block after removal")
	guard.free()


# --- 2. sap radii / lifespans / KO -------------------------------------------
func _run_sap_pins() -> void:
	var script: GDScript = load(PUDDLE_SCRIPT) as GDScript
	var puddle: Area3D = script.new() as Area3D
	_check(is_equal_approx(float(script.get("PUDDLE_RADIUS")), 2.0),
		"sap: PUDDLE_RADIUS 2.0 m (BP_MagicSlime_ExplodingProjectile Puddle Radius 200 cm)",
		"sap: PUDDLE_RADIUS=%s, want 2.0" % str(script.get("PUDDLE_RADIUS")))
	_check(is_equal_approx(float(script.get("INHIBITOR_RADIUS")), 1.5),
		"sap: INHIBITOR_RADIUS 1.5 m (InhibitableActorSearchRadius 150 cm, NOT the 2.0 m goo)",
		"sap: INHIBITOR_RADIUS=%s, want 1.5" % str(script.get("INHIBITOR_RADIUS")))
	_check(float(script.get("INHIBITOR_RADIUS")) < float(script.get("PUDDLE_RADIUS")),
		"sap: inhibitor search (1.5) < goo puddle (2.0): two fields, never merged",
		"sap: radii not split (inhibitor=%s puddle=%s)" % [
			str(script.get("INHIBITOR_RADIUS")),
			str(script.get("PUDDLE_RADIUS")),
		])
	_check(is_equal_approx(float(script.get("PUDDLE_LIFETIME")), 30.0)
			and is_equal_approx(float(script.get("INHIBITOR_LIFESPAN")), 30.0),
		"sap: lifespans 30 s (BP_MagicSlime_Inhibitor InitialLifeSpan 30.0)",
		"sap: lifetimes=%s/%s, want 30/30" % [
			str(script.get("PUDDLE_LIFETIME")),
			str(script.get("INHIBITOR_LIFESPAN")),
		])
	_check(is_equal_approx(float(script.get("SLIP_KNOCKDOWN_DURATION")), 10.0),
		"sap: slip KO 10 s (GA_MagicSlime_GuardKnockdown SlipDuration + GE_MagicSlime_Knockdown)",
		"sap: SLIP_KNOCKDOWN_DURATION=%s, want 10.0" % str(script.get("SLIP_KNOCKDOWN_DURATION")))
	# The slippery-locomotion skip is the documented GE evidence: x1.6 speed
	# multiplier exists, but no friction/slide scalar does.
	var src: String = (script.source_code as String) if script.source_code is String else ""
	_check(src.find("GE_MagicSlime_Slippery_Player") >= 0,
		"sap: slippery NOTE cites GE_MagicSlime_Slippery_Player (x1.6 multiplier, not friction)",
		"sap: slippery NOTE missing the GE evidence cite")
	puddle.free()


# --- 3. KO durations ----------------------------------------------------------
func _run_ko_pins() -> void:
	var gs: Node = get_root().get_node_or_null("GameState")
	if gs == null:
		_check(false, "ko: GameState present", "ko: GameState autoload missing")
		return
	var gd: Node = get_root().get_node_or_null("GameData")
	if gd == null:
		_check(false, "ko: GameData present", "ko: GameData autoload missing")
		return
	var old_diff: int = int(gs.get("difficulty"))
	var curve: Array = [[1, 300.0], [2, 180.0], [3, 90.0]]
	for entry: Array in curve:
		var x: int = int(entry[0])
		var want: float = float(entry[1])
		var got: float = float(gd.call("eval_curve", "CT_AIStats", "GuardKnockoutDuration", float(x), -1.0))
		_check(is_equal_approx(got, want),
			"ko: GuardKnockoutDuration x=%d -> %.0f s (CT_AIStats)" % [x, want],
			"ko: GuardKnockoutDuration x=%d -> %s, want %.0f" % [x, str(got), want])
	var civ_got: float = float(gd.call("eval_curve", "CT_AIStats", "CivilianKnockoutDuration", 1.0, -1.0))
	_check(is_equal_approx(civ_got, 60.0),
		"ko: CivilianKnockoutDuration 60 s (CT_AIStats)",
		"ko: CivilianKnockoutDuration=%s, want 60" % str(civ_got))
	var guard: CharacterBody3D = _make_guard(Vector3.ZERO)
	await process_frame
	await process_frame
	for entry: Array in curve:
		gs.set("difficulty", int(entry[0]))
		guard.call("knock_out", -1.0)
		var timer: float = float(guard.get("ko_timer"))
		guard.call("wake_up_from_ko")
		_check(is_equal_approx(timer, float(entry[1])),
			"ko: guard knock_out() default %.0f s at difficulty %d" % [
				float(entry[1]),
				int(entry[0]),
			],
			"ko: ko_timer=%s, want %s at difficulty %d" % [
				str(timer),
				str(entry[1]),
				int(entry[0]),
			])
	gs.set("difficulty", old_diff)
	guard.free()
	var civ: CharacterBody3D = _make_civilian(Vector3(2.0, 0.0, 0.0))
	await process_frame
	await process_frame
	civ.call("take_knockout", 999.0)
	_check(is_equal_approx(float(civ.get("mode_timer")), 60.0) and str(civ.get("escalation")) == "Drowsy",
		"ko: civilian knockout 60 s + Drowsy escalation",
		"ko: civilian mode_timer=%s escalation=%s, want 60/Drowsy" % [
			str(civ.get("mode_timer")),
			str(civ.get("escalation")),
		])
	civ.free()


# --- 4. astral symmetry --------------------------------------------------------
func _make_thief(pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(THIEF_SCRIPT) as GDScript
	var thief: CharacterBody3D = script.new() as CharacterBody3D
	_host.add_child(thief)
	thief.global_position = pos
	await process_frame
	await process_frame
	return thief


func _run_astral_symmetry() -> void:
	var guard: CharacterBody3D = _make_guard(Vector3.ZERO)
	var civ: CharacterBody3D = _make_civilian(Vector3(3.0, 0.0, 0.0))
	await process_frame
	await process_frame
	# Depth-1 closure (2026-12-09) — class (a) stale pin: this section used
	# to poke `astral_active=true` on a real thief and require both AI
	# listeners blind/deaf. The dump census in this file's header proves no
	# shipped BP/GE/StateTree astral-perception source exists (PORT_DECISION
	# for an invented mechanic), and Wave-3 (audit 05, thief_character.gd:5,
	# 4156) DELETED astral_active from the thief. Poking the deleted
	# property no-ops (set() on an undeclared var), so the old pin could
	# never pass again. Successor pin: (1) the thief carries NO
	# astral_active property (deletion holds), (2) both _bool_property
	# readers stay symmetric and crash-free with it absent.
	var player: CharacterBody3D = await _make_thief(Vector3(1.0, 0.0, 0.0))
	_check(player.get("astral_active") == null,
		"astral deleted: thief carries no astral_active (audit 05 purge)",
		"astral_active resurrected on the thief")
	var guard_sees: Variant = guard.call("_can_see_player", player)
	var civ_hidden: Variant = civ.call("_is_hidden_from_civilians", player)
	_check(guard_sees is bool and civ_hidden is bool,
		"astral: both AI gates answer cleanly with the property absent (symmetric no-crash)",
		"guard_sees=%s civ_hidden=%s" % [str(guard_sees), str(civ_hidden)])
	player.free()
	guard.free()
	civ.free()


func _run() -> void:
	await process_frame
	_host = _make_host()
	await _run_smoke_failover()
	_run_sap_pins()
	await _run_ko_pins()
	await _run_astral_symmetry()
	_finish()


# --- 1. smoke failover -------------------------------------------------------
# The host carries no is_blocked_by_smoke (it is not the mission controller);
# the guard must fail OPEN. A script-level smoke object on the mission group
# proves the failover path honours a blocking volume.


class SmokeYes:
	extends RefCounted
	func is_blocked_by_smoke(_a: Vector3, _b: Vector3) -> bool:
		return true
