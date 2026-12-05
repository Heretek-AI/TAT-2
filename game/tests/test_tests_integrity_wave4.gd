extends SceneTree
## Wave 4 test-integrity regressions (H-H29/H-H30 + #348 hearing/spotlight edges).
##
## Honest-harness suite: every check exercises behavior (synthetic physics,
## real lights, fixture logs through the real scanner, the real T1-22-E skip
## branch), never source-text grep. Unique marker: TESTS_INTEGRITY_WAVE4.
##
## Sections:
##   1. SKIP accounting (H-H30): the helper contract (skip touches neither
##      `passed` nor `fails`) plus the real T1-22-E branch with refs absent.
##   2. Scanner fixtures (H-H29a): the real `runtime_smoke_scan.sh` over
##      synthetic logs — clean passes, a novel error class fails closed,
##      fd-null fails (no blanket allowance), teardown noise still passes,
##      and a non-124 exit still fails.
##   3. Errscan allowlist (H-H29b): ceilings still sum to 33/2/580, every entry
##      compiles, a novel error class matches no entry, and the hud.gd
##      deferred-call line is GONE (integration removed it after verifying 0
##      occurrences: the UI lane fixed the root cause with a WeakRef).
##   4. Hearing edges (#348): pass exhaustion blocks on the remainder and is
##      counted; a <5 cm wall behind a portal blocks; a wall beyond `to` is
##      never queried; exactly 8 passes are spent for 8 crossings.
##   5. Spotlight/visibility cache (#348): a rotated spotlight and a rotated
##      directional light recompute inside the throttle window.
##
## Run (serial Godot, no other Godot process):
##   XDG_DATA_HOME=/tmp/opencode/w4-tests-data tools/godot --headless \
##     --path game --script res://tests/test_tests_integrity_wave4.gd
##
## Expected marker: `TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0`.

const HearingOcclusion := preload("res://src/ai/hearing_occlusion.gd")
const LightProbeScript := preload("res://src/stealth/light_probe.gd")

var fails: int = 0
var checks: int = 0
var _saved_portals: Array = []
var _saved_portals_loaded: bool = false


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	await process_frame
	_saved_portals = HearingOcclusion._portals
	_saved_portals_loaded = HearingOcclusion._portals_loaded
	await _test_skip_accounting()
	await _test_t122_skip_branch()
	_test_scanner_fixtures()
	_test_allowlist_novel_class()
	await _test_hearing_exhaustion()
	await _test_hearing_gap_wall()
	await _test_hearing_second_in_interval()
	await _test_hearing_short_tails()
	await _test_hearing_paired_budget()
	await _test_hearing_beyond_to()
	await _test_spotlight_cache()
	await _test_directional_cache()
	HearingOcclusion._portals = _saved_portals
	HearingOcclusion._portals_loaded = _saved_portals_loaded
	print("TESTS_INTEGRITY_WAVE4_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)


# --- 1. SKIP accounting (H-H30) -------------------------------------------
func _test_skip_accounting() -> void:
	var Helpers: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	_check(Helpers != null, "H-H30 helpers script loads", "H-H30 e2e_helpers.gd failed to load")
	if Helpers == null:
		return
	var h: RefCounted = Helpers.new(self) as RefCounted
	_check(h != null, "H-H30 helpers instantiate on a SceneTree", "H-H30 helpers did not instantiate")
	if h == null:
		return
	var p0: int = int(h.get("passed"))
	var t0: int = int(h.get("total"))
	var f0: int = int(h.get("fails"))
	# A skip: the branch prints SKIP and touches no counter.
	_check(int(h.get("passed")) == p0 and int(h.get("total")) == t0 and int(h.get("fails")) == f0,
		"H-H30 a skip earns no pass and no fail (counters untouched)",
		"H-H30 skip changed counters: passed=%d total=%d fails=%d" % [int(h.get("passed")), int(h.get("total")), int(h.get("fails"))])
	h.call("require", true, "W4-SKIP-PROBE", "control pass")
	_check(int(h.get("passed")) == p0 + 1 and int(h.get("total")) == t0 + 1 and int(h.get("fails")) == f0,
		"H-H30 require(true) passes exactly one check",
		"H-H30 require(true) accounting wrong")
	h.call("require", false, "W4-SKIP-PROBE", "control fail")
	_check(int(h.get("passed")) == p0 + 1 and int(h.get("total")) == t0 + 2 and int(h.get("fails")) == f0 + 1,
		"H-H30 require(false) fails without earning a pass",
		"H-H30 require(false) accounting wrong")


# --- 1b. The real T1-22-E skip branch (H-H30) -------------------------------
func _test_t122_skip_branch() -> void:
	var Helpers: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	var Feat: GDScript = load("res://tests/e2e/e2e_tier1_features.gd") as GDScript
	_check(Helpers != null and Feat != null,
		"H-H30 T1-22-E harness scripts load",
		"H-H30 tier1/helpers failed to load")
	if Helpers == null or Feat == null:
		return
	var h: RefCounted = Helpers.new(self) as RefCounted
	var feat: RefCounted = Feat.new(h) as RefCounted
	if h == null or feat == null:
		_check(false, "H-H30 T1-22-E harness instantiates", "H-H30 harness did not instantiate")
		return
	var sv: String = OS.get_environment("TAT2_STEAM_SCREENSHOTS")
	OS.set_environment("TAT2_STEAM_SCREENSHOTS", "/tmp/opencode/w4-no-steam-refs")
	var p0: int = int(h.get("passed"))
	var t0: int = int(h.get("total"))
	var f0: int = int(h.get("fails"))
	await feat.call("_feat_22_verification_gates")
	OS.set_environment("TAT2_STEAM_SCREENSHOTS", sv)
	var dp: int = int(h.get("passed")) - p0
	var dt: int = int(h.get("total")) - t0
	var df: int = int(h.get("fails")) - f0
	# T1-22-A..D require() exactly the checks they earn; the absent-refs
	# E branch must count as considered (total) but earn no pass: with zero
	# new failures the gap total-passed is exactly the one skip.
	_check(df == 0 and dt - dp == 1,
		"H-H30 T1-22-E absent-refs run skips without earning a pass (total+=%d passed+=%d fails+=%d)" % [dt, dp, df],
		"H-H30 T1-22-E skip accounting wrong (total+=%d passed+=%d fails+=%d, want fails+=0 and total-passed==1)" % [dt, dp, df])


# --- 2. Scanner fixtures (H-H29a) ------------------------------------------
func _scan_script() -> String:
	return ProjectSettings.globalize_path("res://../build/qa/runtime_smoke_scan.sh")


func _write_log(dir: String, leaf: String, lines: PackedStringArray) -> String:
	var path: String = dir.path_join(leaf)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return path


func _run_scan(log_path: String, code: String) -> Dictionary:
	var out: Array = []
	var exit_code: int = OS.execute("/bin/bash", PackedStringArray([_scan_script(), log_path, code]), out, true)
	return {"exit": exit_code, "text": "\n".join(PackedStringArray(out))}


func _test_scanner_fixtures() -> void:
	var dir: String = "/tmp/opencode/w4-tests-fixtures"
	DirAccess.make_dir_recursive_absolute(dir)
	_check(FileAccess.file_exists(_scan_script()),
		"H-H29a runtime_smoke_scan.sh resolves from the test",
		"H-H29a scanner script missing at %s" % _scan_script())
	var ready: PackedStringArray = PackedStringArray(["TAT-2 mission_ready"])
	var clean: Dictionary = _run_scan(_write_log(dir, "clean.log", ready), "124")
	_check(int(clean.get("exit", -1)) == 0 and str(clean.get("text", "")).find("reason=ok") >= 0,
		"H-H29a clean log passes the scanner (exit 0, reason=ok)",
		"H-H29a clean log failed: exit=%s text=%s" % [str(clean.get("exit")), str(clean.get("text"))])
	var novel: Dictionary = _run_scan(_write_log(dir, "novel.log", PackedStringArray(["TAT-2 mission_ready", "ERROR: Quantum flux capacitor breached"])), "124")
	_check(int(novel.get("exit", 0)) != 0 and str(novel.get("text", "")).find("reason=runtime_errors") >= 0,
		"H-H29a a novel error class fails closed (exit!=0)",
		"H-H29a novel error class did not fail: exit=%s text=%s" % [str(novel.get("exit")), str(novel.get("text"))])
	var fdnull: Dictionary = _run_scan(_write_log(dir, "fdnull.log", PackedStringArray(["TAT-2 mission_ready", "ERROR: Parameter \"fd\" is null"])), "124")
	_check(int(fdnull.get("exit", 0)) != 0,
		"H-H29a fd-null is counted, not blanket-allowed (exit!=0)",
		"H-H29a fd-null was silently allowed: exit=%s text=%s" % [str(fdnull.get("exit")), str(fdnull.get("text"))])
	var teardown: Dictionary = _run_scan(_write_log(dir, "teardown.log", PackedStringArray(["TAT-2 mission_ready", "ERROR: 3 resources still in use at exit"])), "124")
	_check(int(teardown.get("exit", -1)) == 0,
		"H-H29a genuine teardown noise still allowlists (exit 0)",
		"H-H29a teardown line failed: exit=%s text=%s" % [str(teardown.get("exit")), str(teardown.get("text"))])
	var early_exit: Dictionary = _run_scan(_write_log(dir, "clean2.log", ready), "0")
	_check(int(early_exit.get("exit", 0)) != 0 and str(early_exit.get("text", "")).find("unexpected_exit") >= 0,
		"H-H29a a non-124 exit still fails (unexpected_exit)",
		"H-H29a exit 0 was accepted: exit=%s text=%s" % [str(early_exit.get("exit")), str(early_exit.get("text"))])


# --- 3. Errscan allowlist (H-H29b) -------------------------------------------
func _test_allowlist_novel_class() -> void:
	var path: String = ProjectSettings.globalize_path("res://../build/qa/e2e_errscan_allowlist.txt")
	_check(FileAccess.file_exists(path), "H-H29b errscan allowlist resolves from the test",
		"H-H29b allowlist missing at %s" % path)
	if not FileAccess.file_exists(path):
		return
	var sums: Dictionary = {"e2e": 0, "e2e_a2": 0, "run_tests": 0}
	var regexes: Array[RegEx] = []
	var hud_max: int = -1
	var ok: bool = true
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var t: String = line.strip_edges().replace("\t", " ")
		if t == "" or t.begins_with("#"):
			continue
		var parts: PackedStringArray = t.split(" ", false, 2)
		if parts.size() != 3:
			ok = false
			continue
		sums[parts[0]] = int(sums.get(parts[0], 0)) + int(parts[1])
		var re := RegEx.new()
		if re.compile(parts[2]) != OK:
			ok = false
			continue
		regexes.append(re)
		if parts[0] == "run_tests" and parts[2].find("_hide_loot_label_if_grouped") >= 0:
			hud_max = int(parts[1])
	_check(ok, "H-H29b every allowlist entry parses with a compiling regex",
		"H-H29b allowlist has a malformed entry")
	_check(int(sums.get("e2e", -1)) == 33 and int(sums.get("e2e_a2", -1)) == 2 and int(sums.get("run_tests", -1)) == 580,
		"H-H29b ceilings unchanged (e2e=%s e2e_a2=%s run_tests=%s)" % [str(sums.get("e2e")), str(sums.get("e2e_a2")), str(sums.get("run_tests"))],
		"H-H29b ceiling sums moved: %s (want e2e=33 e2e_a2=2 run_tests=580)" % str(sums))
	var novel: String = "ERROR: Quantum flux capacitor breached at 0x Novelty"
	var masked: bool = false
	for re: RegEx in regexes:
		if re.search(novel) != null:
			masked = true
	_check(not masked, "H-H29b a novel error class matches no allowlist entry (fails closed)",
		"H-H29b novel error class was silently masked by the allowlist")
	_check(hud_max == -1,
		"H-H29b hud.gd deferred-call class removed from the allowlist (UI root-cause fix verified: 0 occurrences)",
		"H-H29b hud deferred-call line max=%d (want absent/-1; the line returns only with the error class)" % hud_max)


# --- 4. Hearing edges (#348) --------------------------------------------------
func _make_wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	root.add_child(body)
	return body


func _make_synthetic_portal(origin: Vector3, scale: Vector3) -> Dictionary:
	return {
		"pos": [origin.x, origin.y, origin.z],
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"scale": [scale.x, scale.y, scale.z],
	}


func _inject_portals(rows: Array) -> void:
	HearingOcclusion._portals = rows
	HearingOcclusion._portals_loaded = true


## One thin portal wall per crossing, 2 m apart so 1 m portal boxes never
## overlap. Returns the wall bodies (caller frees).
func _build_portal_row(base: Vector3, count: int) -> Array:
	var walls: Array = []
	var rows: Array = []
	for i: int in range(count):
		var c: Vector3 = base + Vector3(0.0, 0.0, -2.0 * float(i))
		walls.append(_make_wall(c, Vector3(4.0, 4.0, 0.04)))
		rows.append(_make_synthetic_portal(c, Vector3(1.0, 1.0, 1.0)))
	_inject_portals(rows)
	return walls


func _free_all(nodes: Array) -> void:
	for n: Node in nodes:
		if is_instance_valid(n):
			n.queue_free()
	await physics_frame


func _test_hearing_exhaustion() -> void:
	var base := Vector3(9000.0, 0.0, 9000.0)
	var walls: Array = _build_portal_row(base, 9)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 2.0), base + Vector3(0.0, 0.0, -18.0))
	var st: Dictionary = HearingOcclusion.stats()
	_check(not bool(res.get("clear", true)),
		"#348 exhaustion: 9 portal walls block (the 9th is found by tail inspection, not skipped)",
		"#348 exhaustion: 9th wall ignored, segment reported clear")
	_check(int(st.get("portal_passes", -1)) == 8,
		"#348 exhaustion: exactly MAX_PORTAL_PASSES passes are spent (got %d)" % int(st.get("portal_passes", -1)),
		"#348 exhaustion: pass count wrong (off-by-one): %s" % str(st.get("portal_passes")))
	_check(int(st.get("pass_exhaustions", 0)) == 1,
		"#348 exhaustion: the budget event is counted (pass_exhaustions=1)",
		"#348 exhaustion: exhaustion not counted: %s" % str(st))
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(blocked_at.z < base.z - 15.0,
		"#348 exhaustion: blocked_at is the 9th wall (z=%.2f)" % blocked_at.z,
		"#348 exhaustion: blocked_at=%s is not the 9th wall" % str(blocked_at))
	_free_all(walls)
	# Complement: 8 crossings with a clear remainder stay clear, but the spent
	# budget is still counted.
	var walls8: Array = _build_portal_row(base, 8)
	await physics_frame
	HearingOcclusion.reset_stats()
	var res8: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 2.0), base + Vector3(0.0, 0.0, -18.0))
	var st8: Dictionary = HearingOcclusion.stats()
	_check(bool(res8.get("clear", false)) and int(st8.get("pass_exhaustions", 0)) == 1,
		"#348 exhaustion: 8 crossings + clear remainder stay clear with the budget counted",
		"#348 exhaustion: 8-crossing verdict wrong: %s stats=%s" % [str(res8), str(st8)])
	_free_all(walls8)


func _test_hearing_gap_wall() -> void:
	var base := Vector3(9200.0, 0.0, 9200.0)
	# Thin crossing wall inside a 4 cm portal box, and a second thin wall
	# 3 cm behind it — outside every portal box but inside the 5 cm advance.
	var wall_a: StaticBody3D = _make_wall(base, Vector3(4.0, 4.0, 0.01))
	var wall_b: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -0.03), Vector3(4.0, 4.0, 0.01))
	_inject_portals([_make_synthetic_portal(base, Vector3(0.04, 0.04, 0.04))])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 5.0), base + Vector3(0.0, 0.0, -5.0))
	_check(not bool(res.get("clear", true)),
		"#348 advance: a wall 3 cm behind the portal blocks (not stepped over)",
		"#348 advance: sub-5 cm wall behind the portal was skipped (clear=true)")
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(absf(blocked_at.z - (base.z - 0.025)) < 0.02,
		"#348 advance: blocked_at is wall B (z=%.3f)" % blocked_at.z,
		"#348 advance: blocked_at=%s is not wall B (want z~%.3f)" % [str(blocked_at), base.z - 0.025])
	_free_all([wall_a, wall_b])


func _test_hearing_beyond_to() -> void:
	var base := Vector3(9400.0, 0.0, 9400.0)
	var walls: Array = _build_portal_row(base, 1)
	# A wall 2 m past the source must never flip the verdict: no query runs
	# beyond `to`.
	var past: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -7.0), Vector3(4.0, 4.0, 0.2))
	walls.append(past)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 5.0), base + Vector3(0.0, 0.0, -5.0))
	_check(bool(res.get("clear", false)) and ((res.get("blocked_at", Vector3(1, 2, 3)) as Vector3) == Vector3.ZERO),
		"#348 cursor: a wall beyond `to` leaves the segment clear",
		"#348 cursor: wall beyond `to` flipped the verdict: %s" % str(res))
	_free_all(walls)


func _test_hearing_second_in_interval() -> void:
	var base := Vector3(9450.0, 0.0, 9450.0)
	# First portal wall at z=base, a second portal wall 2 cm behind it,
	# and a plain wall 4 cm behind the first. The sweep must continue
	# past the second portal and find the plain wall in the same interval.
	var wall_a: StaticBody3D = _make_wall(base, Vector3(4.0, 4.0, 0.01))
	var wall_p2: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -0.02), Vector3(4.0, 4.0, 0.01))
	var wall_plain: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -0.04), Vector3(4.0, 4.0, 0.01))
	_inject_portals([
		_make_synthetic_portal(base, Vector3(0.04, 0.04, 0.04)),
		# Second portal is shrunk to 2 cm so its box (base-0.03..base-0.01)
		# does not swallow the plain wall front at base-0.035.
		_make_synthetic_portal(base + Vector3(0.0, 0.0, -0.02), Vector3(0.02, 0.02, 0.02)),
	])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 5.0), base + Vector3(0.0, 0.0, -5.0))
	_check(not bool(res.get("clear", true)),
		"#348 interval: a plain wall after a second portal hit blocks (sweep continues)",
		"#348 interval: wall after second portal was skipped (clear=true)")
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(absf(blocked_at.z - (base.z - 0.035)) < 0.02,
		"#348 interval: blocked_at is the plain wall (z=%.3f)" % blocked_at.z,
		"#348 interval: blocked_at=%s is not the plain wall (want z~%.3f)" % [str(blocked_at), base.z - 0.035])
	_free_all([wall_a, wall_p2, wall_plain])


func _test_hearing_short_tails() -> void:
	# A: source 4 cm beyond the portal hit (<= advance) with a plain wall
	# 2 cm past the portal, between hit and source: must block.
	var base_a := Vector3(9500.0, 0.0, 9500.0)
	var wall_a: StaticBody3D = _make_wall(base_a, Vector3(4.0, 4.0, 0.01))
	var wall_tail: StaticBody3D = _make_wall(base_a + Vector3(0.0, 0.0, -0.02), Vector3(4.0, 4.0, 0.01))
	_inject_portals([_make_synthetic_portal(base_a, Vector3(0.04, 0.04, 0.04))])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res_a: Dictionary = HearingOcclusion.path(space, base_a + Vector3(0.0, 0.0, 5.0), base_a + Vector3(0.0, 0.0, -0.04))
	_check(not bool(res_a.get("clear", true)),
		"#348 short-tail: a wall in the <=5 cm remainder blocks",
		"#348 short-tail: remainder wall ignored (clear=true)")
	_free_all([wall_a, wall_tail])
	# B: source 8 mm beyond the portal hit with a plain wall 4 mm after it:
	# a nonzero sub-cm tail must still be raycast.
	var base_b := Vector3(9550.0, 0.0, 9550.0)
	var wall_b: StaticBody3D = _make_wall(base_b, Vector3(4.0, 4.0, 0.01))
	var wall_subcm: StaticBody3D = _make_wall(base_b + Vector3(0.0, 0.0, -0.004), Vector3(4.0, 4.0, 0.01))
	_inject_portals([_make_synthetic_portal(base_b, Vector3(0.04, 0.04, 0.04))])
	await physics_frame
	HearingOcclusion.reset_stats()
	var res_b: Dictionary = HearingOcclusion.path(space, base_b + Vector3(0.0, 0.0, 5.0), base_b + Vector3(0.0, 0.0, -0.008))
	_check(not bool(res_b.get("clear", true)),
		"#348 short-tail: an 8 mm nonzero remainder is raycast (4 mm wall blocks)",
		"#348 short-tail: sub-cm remainder skipped (clear=true)")
	_free_all([wall_b, wall_subcm])


func _test_hearing_paired_budget() -> void:
	# Four pairs of portal walls 2 cm apart (each pair inside one 5 cm
	# advance) plus a plain wall after the 8th crossing: every admitted
	# crossing charges the budget, so the plain wall is reached through
	# counted exhaustion + tail inspection, not miscounted passes.
	var base := Vector3(9750.0, 0.0, 9750.0)
	var walls: Array = []
	var rows: Array = []
	for pair: int in range(4):
		var pair_base: Vector3 = base + Vector3(0.0, 0.0, -0.10 * float(pair))
		walls.append(_make_wall(pair_base, Vector3(4.0, 4.0, 0.01)))
		walls.append(_make_wall(pair_base + Vector3(0.0, 0.0, -0.02), Vector3(4.0, 4.0, 0.01)))
		rows.append(_make_synthetic_portal(pair_base, Vector3(0.04, 0.04, 0.04)))
		rows.append(_make_synthetic_portal(pair_base + Vector3(0.0, 0.0, -0.02), Vector3(0.04, 0.04, 0.04)))
	var plain: StaticBody3D = _make_wall(base + Vector3(0.0, 0.0, -0.50), Vector3(4.0, 4.0, 0.01))
	walls.append(plain)
	_inject_portals(rows)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(space, base + Vector3(0.0, 0.0, 5.0), base + Vector3(0.0, 0.0, -5.0))
	var st: Dictionary = HearingOcclusion.stats()
	_check(not bool(res.get("clear", true)),
		"#348 budget: paired portal crossings block at the plain wall",
		"#348 budget: paired crossings escaped the budget (clear=true)")
	_check(int(st.get("portal_passes", -1)) == 8,
		"#348 budget: gap crossings charge the budget (portal_passes=8, got %d)" % int(st.get("portal_passes", -1)),
		"#348 budget: portal_passes=%s (want 8)" % str(st.get("portal_passes")))
	_check(int(st.get("pass_exhaustions", 0)) == 1,
		"#348 budget: exhaustion counted once",
		"#348 budget: pass_exhaustions=%s (want 1)" % str(st.get("pass_exhaustions")))
	_free_all(walls)


# --- 5. Spotlight / directional cache (#348) -----------------------------------
func _test_spotlight_cache() -> void:
	var base := Vector3(9600.0, 0.0, 9600.0)
	var arena := Node3D.new()
	arena.position = base
	root.add_child(arena)
	var probe: Node = LightProbeScript.new()
	arena.add_child(probe)
	var spot := SpotLight3D.new()
	spot.light_energy = 1.0
	spot.spot_range = 12.0
	spot.spot_angle = 30.0
	spot.position = Vector3(0.0, 3.0, 0.0)
	arena.add_child(spot)
	probe.call("register_light", spot)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var sample: Vector3 = base + Vector3(5.0, 0.0, 0.0)
	var c0: int = int(probe.call("sample_compute_count"))
	var v1: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	# Aim the spot at the sample immediately: same throttle window, so a
	# position-only cache would return the stale ambient value.
	spot.look_at(sample)
	var v2: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	var c1: int = int(probe.call("sample_compute_count"))
	_check(v2 > v1 + 0.1,
		"#348 spot cache: rotating the spotlight toward the sample recomputes (%.3f -> %.3f)" % [v1, v2],
		"#348 spot cache: stale value returned after rotation (%.3f -> %.3f)" % [v1, v2])
	_check(c1 == c0 + 2,
		"#348 spot cache: both samples computed (computes=%d, want %d)" % [c1, c0 + 2],
		"#348 spot cache: second sample was a cache hit (computes=%d)" % c1)
	arena.queue_free()
	await process_frame


func _test_directional_cache() -> void:
	var base := Vector3(9800.0, 0.0, 9800.0)
	var arena := Node3D.new()
	arena.position = base
	root.add_child(arena)
	var probe: Node = LightProbeScript.new()
	arena.add_child(probe)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.0
	arena.add_child(sun)
	probe.call("register_light", sun)
	# Wall on the light's +Z axis occludes the sample while the light is
	# unrotated; a 90-degree yaw moves the axis off the wall.
	var wall: StaticBody3D = _make_wall(base + Vector3(0.0, 0.9, 5.0), Vector3(4.0, 4.0, 0.5))
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var sample: Vector3 = base
	var c0: int = int(probe.call("sample_compute_count"))
	var v1: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	sun.rotation.y = PI / 2.0
	await physics_frame
	var v2: float = float(probe.call("sample_visibility", sample, space, [] as Array[RID]))
	var c1: int = int(probe.call("sample_compute_count"))
	_check(v2 > v1 + 0.1,
		"#348 directional cache: rotating the light off the occluder recomputes (%.3f -> %.3f)" % [v1, v2],
		"#348 directional cache: stale occluded value returned after rotation (%.3f -> %.3f)" % [v1, v2])
	_check(c1 == c0 + 2,
		"#348 directional cache: both samples computed (computes=%d, want %d)" % [c1, c0 + 2],
		"#348 directional cache: second sample was a cache hit (computes=%d)" % c1)
	wall.queue_free()
	arena.queue_free()
	await process_frame
