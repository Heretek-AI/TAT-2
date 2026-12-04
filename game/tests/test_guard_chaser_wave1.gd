extends SceneTree
## Wave 1 H-C03 (`docs/reports/audit-20261204-comprehensive-codebase-and-inflight.md`
## §3.1): the guard `ROLE_CHASER` was unreachable outside `MELEE_RADIUS` (1.0 m).
##
## Bug: `guard_ai._service_combat` asked `ReactionRoles.claim_combat` for the
## chaser role with `wants_chaser=false` whenever `dist > 1.0 m`. `claim_combat`
## returns `ROLE_RANGED` before it consults the existing-claim branch, so a
## guard could never be granted the chaser role past 1.0 m, and a guard that
## held it at 1.0 m was demoted to ranged the instant the player stepped to
## 1.01 m.
##
## Fix pinned here: `guard_ai` asks for the chaser role when it already holds it
## OR when the player is inside the authored EQS band minimum (2.0 m). A guard
## with no claim at 8 m still reads `ranged`, so the default role, the
## `CHASER_MAX` cap, and the 5 s registration grace are unchanged.
##
## The decision is exercised by calling `_service_combat` directly. Both bodies
## live under a bare Node3D so `global_position` is real (Godot returns the
## origin for out-of-tree nodes, which would collapse every distance to 0 m).
## Physics processing is disabled on each spawned guard: only the manual call
## drives the decision. The live in-tree 8 m firing curve stays pinned by
## `run_tests.gd` suite 91i.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_guard_chaser_wave1.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const REACTION_SCRIPT := "res://src/ai/reaction_roles.gd"
const RANGED_SCRIPT := "res://src/ai/ranged_attack.gd"
const COMBAT_STATE := 3 # GuardAI.Alertness.COMBAT

var fails: int = 0
var checks: int = 0
var _host: Node3D = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if ok:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


## Spawn a guard under the bare host. `_ready` runs (it needs the project
## autoloads); physics is switched off immediately so the only combat frame is
## the explicit `_service_combat` call.
func _make_guard() -> CharacterBody3D:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	_host.add_child(guard)
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.set("state", COMBAT_STATE)
	# Keep the 1.0 m melee branch from starting a swing/animation.
	guard.set("attack_cooldown", 5.0)
	return guard


func _make_player() -> CharacterBody3D:
	var player: CharacterBody3D = CharacterBody3D.new()
	_host.add_child(player)
	return player


## One independent decision: a fresh guard (no prior role, no claim) and a
## player stub at `dist` metres, then `_service_combat` once. Returns the role
## the guard decided. ReactionRoles is reset by the caller so every case starts
## with an empty combat registry.
func _decide_at(dist: float) -> String:
	var guard: CharacterBody3D = _make_guard()
	var player: CharacterBody3D = _make_player()
	guard.global_position = Vector3.ZERO
	player.global_position = Vector3(dist, 0.0, 0.0)
	guard.call("_service_combat", player, 0.0)
	var role: String = str(guard.get("combat_role"))
	guard.free()
	player.free()
	return role


func _run() -> void:
	await process_frame
	var reaction: GDScript = load(REACTION_SCRIPT) as GDScript
	var ranged: GDScript = load(RANGED_SCRIPT) as GDScript
	if reaction == null or ranged == null:
		_check(
			false,
			"reaction/range modules load",
			"reaction_roles.gd or ranged_attack.gd failed to load",
		)
		_finish()
		return
	_host = Node3D.new()
	_host.name = "GuardChaserWave1Host"
	get_root().add_child(_host)

	# --- 1. Boundary at 1.0 / 1.01 / 2.0 m -----------------------------------
	# The 1.0 m melee branch always asks for the chaser role; the defect was
	# that the >1.0 m branch stopped asking. 1.01 and 2.0 are the pre-fix
	# failures (they returned ranged before the fix).
	reaction.call("reset")
	_check(_decide_at(1.0) == "chaser",
		"1.0 m guard is granted chaser (melee boundary)",
		"1.0 m guard was not chaser")
	reaction.call("reset")
	_check(_decide_at(1.01) == "chaser",
		"1.01 m guard is granted chaser (H-C03 boundary)",
		"1.01 m guard regressed to ranged: ROLE_CHASER unreachable past MELEE_RADIUS")
	reaction.call("reset")
	_check(_decide_at(2.0) == "chaser",
		"2.0 m guard is granted chaser (EQS band minimum, inclusive)",
		"2.0 m guard was not granted chaser")

	# --- 2. Outside the band, no claim: stay ranged --------------------------
	# This is the anti-regression half: the fix must not make every guard a
	# chaser. 2.01 m is just outside the authored EQS band minimum, 8 m is the
	# authored firing band where the default RangedAttack role must hold.
	reaction.call("reset")
	_check(_decide_at(2.01) == "ranged",
		"2.01 m guard with no claim stays ranged",
		"2.01 m guard was granted chaser outside the EQS band")
	reaction.call("reset")
	var role_8m: String = _decide_at(8.0)
	_check(role_8m == "ranged",
		"8 m guard with no claim stays ranged",
		"8 m guard was granted chaser: default ranged role regressed")
	_check(bool(ranged.call("needs_reposition", 8.0)) == false,
		"8 m is inside the authored EQS 2..10 m firing band",
		"8 m was treated as out-of-band")
	_check(bool(ranged.call("can_fire", 8.0, 0.0, true)) == true,
		"8 m ranged guard can fire the authored curve",
		"8 m ranged guard could not fire")

	# --- 3. Claim persistence past 1.01 m ------------------------------------
	# One guard keeps its role while the player walks out: 1.0 -> 1.01 -> 8 m.
	# Pre-fix the 1.01 m call returned ranged and overwrote combat_role.
	reaction.call("reset")
	var walker: CharacterBody3D = _make_guard()
	var player: CharacterBody3D = _make_player()
	walker.global_position = Vector3.ZERO
	player.global_position = Vector3(1.0, 0.0, 0.0)
	walker.call("_service_combat", player, 0.0)
	var role_at_1_0: String = str(walker.get("combat_role"))
	player.global_position = Vector3(1.01, 0.0, 0.0)
	walker.call("_service_combat", player, 0.0)
	var role_at_1_01: String = str(walker.get("combat_role"))
	player.global_position = Vector3(8.0, 0.0, 0.0)
	walker.call("_service_combat", player, 0.0)
	var role_at_8_0: String = str(walker.get("combat_role"))
	_check(role_at_1_0 == "chaser" and role_at_1_01 == "chaser" and role_at_8_0 == "chaser",
		"chaser keeps its claim at 1.0, 1.01 and 8.0 m",
		"chaser dropped its claim: 1.0=%s 1.01=%s 8.0=%s" % [
			role_at_1_0,
			role_at_1_01,
			role_at_8_0,
		])
	walker.free()
	player.free()

	# --- 4. CHASER_MAX cap: a second close guard stays ranged ----------------
	reaction.call("reset")
	var first: CharacterBody3D = _make_guard()
	var second: CharacterBody3D = _make_guard()
	var target: CharacterBody3D = _make_player()
	first.global_position = Vector3.ZERO
	second.global_position = Vector3(0.0, 0.0, 1.0)
	target.global_position = Vector3(1.5, 0.0, 0.0)
	first.call("_service_combat", target, 0.0)
	second.call("_service_combat", target, 0.0)
	var first_role: String = str(first.get("combat_role"))
	var second_role: String = str(second.get("combat_role"))
	var target_key: String = "combat:%d" % target.get_instance_id()
	var claims: int = int(reaction.call("combat_claim_count", target_key))
	_check(first_role == "chaser" and second_role == "ranged" and claims == 1,
		"only one chaser per target (CHASER_MAX=1)",
		"cap broken: first=%s second=%s claims=%d" % [first_role, second_role, claims])
	first.free()
	second.free()
	target.free()

	# --- 5. 5 s registration grace bounds new chaser grants ------------------
	reaction.call("reset")
	var grace_first: String = str(reaction.call("claim_combat", "grace:key", 101, 1000, true))
	var grace_second: String = str(reaction.call("claim_combat", "grace:key", 102, 1000, true))
	var grace_late: String = str(reaction.call("claim_combat", "grace:key", 103, 7000, true))
	var grace_retained: String = str(reaction.call("claim_combat", "grace:key", 101, 7000, true))
	_check(grace_first == "chaser" and grace_second == "ranged",
		"combat pair: first chaser, second ranged",
		"combat pair: first=%s second=%s" % [grace_first, grace_second])
	_check(grace_late == "ranged",
		"a new chaser claim 6 s after the event opened is refused",
		"late claim got %s, expected ranged" % grace_late)
	_check(grace_retained == "chaser",
		"the existing claimant keeps chaser after the grace window",
		"existing claimant got %s after grace, expected chaser" % grace_retained)

	# --- 6. `wants_chaser=false` still returns ranged (suite 91i contract) ---
	reaction.call("reset")
	var no_want: String = str(reaction.call("claim_combat", "false:key", 201, 1000, false))
	var yes_want: String = str(reaction.call("claim_combat", "false:key", 202, 1000, true))
	var capped_want: String = str(reaction.call("claim_combat", "false:key", 203, 1000, true))
	_check(no_want == "ranged" and yes_want == "chaser" and capped_want == "ranged",
		"wants_chaser=false stays ranged and does not consume the chaser slot",
		"wants_chaser contract: no=%s yes=%s capped=%s" % [no_want, yes_want, capped_want])

	reaction.call("reset")
	if _host != null:
		_host.free()
		_host = null
	_finish()


func _finish() -> void:
	print("GUARD_CHASER_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
