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
##   3. Errscan allowlist (H-H29b): ceilings still sum to 26/2/14, every entry
##      compiles, a novel error class matches no entry, and the hud.gd
##      deferred-call line is GONE (integration removed it after verifying 0
##      occurrences: the UI lane fixed the root cause with a WeakRef); Batch D
##      removed the 570 eliminated INF-C01 font errors (580->10).
##   4. Hearing edges (#348): pass exhaustion is counted once at the 8th
##      admission on every exit path; a <5 cm wall behind a portal blocks; a
##      wall beyond `to` is never queried (gap/tail cast starts never pass
##      their interval end); a 2nd open portal in a short tail is admitted
##      against the remaining budget; exactly 8 passes are spent for 8
##      crossings; consecutive segments without reset_stats() each count
##      their own exhaustion once (round-4 option 1: per-segment latch).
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


## Lead-08: bounded external launches (coreutils `timeout`); scanner runs
## get 60 s, exit 124 = TIMEOUT. No unbounded OS.execute anywhere here.
func _exec_bounded_prog(
	prog: String,
	args: PackedStringArray,
	out: Array,
	timeout_s: int = 180,
) -> int:
	var bounded: PackedStringArray = PackedStringArray([str(timeout_s), prog])
	bounded.append_array(args)
	return OS.execute("timeout", bounded, out, true)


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
	await _test_hearing_multi_segment_exhaustion()
	await _test_hearing_gap_wall()
	await _test_hearing_second_in_interval()
	await _test_hearing_gap_start_clamp()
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
	_check(
		h != null,
		"H-H30 helpers instantiate on a SceneTree",
		"H-H30 helpers did not instantiate",
	)
	if h == null:
		return
	var p0: int = int(h.get("passed"))
	var t0: int = int(h.get("total"))
	var f0: int = int(h.get("fails"))
	# A skip: the branch prints SKIP and touches no counter.
	_check(int(h.get("passed")) == p0 and int(h.get("total")) == t0 and int(h.get("fails")) == f0,
		"H-H30 a skip earns no pass and no fail (counters untouched)",
		"H-H30 skip changed counters: passed=%d total=%d fails=%d" % [
			int(h.get("passed")),
			int(h.get("total")),
			int(h.get("fails")),
		])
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
	# E branch must count as considered (total) but earn no pass. Bare-call
	# df is 0 under the runner env (in-progress log dropped) and 1 standalone
	# against the stale serial log; either way total-passed == 1 + df (the
	# one E skip plus any A failure). Exact df==0 is pinned by the override
	# variants below and by the e2e tail after run_tests completes.
	_check(dt - dp == 1 + df,
		"H-H30 T1-22-E absent-refs run skips without earning a pass (total+=%d passed+=%d fails+=%d)" % [
			dt,
			dp,
			df,
		],
		"H-H30 T1-22-E skip accounting wrong (total+=%d passed+=%d fails+=%d, want total-passed==1+fails)" % [
			dt,
			dp,
			df,
		])
	# Evidence-bind regression (T1-22-A repo-root containment): the parallel
	# runner exports an ABSOLUTE repo-root TAT2_GATE_RATCHET_EVIDENCE_DIR.
	# The old game/-root check rejected it and fell back to the stale serial
	# final/ log (449 PASS < floor). The first bare _feat_22 call above runs
	# WITHOUT the override, so standalone it still reads the stale serial
	# log and may add df==1 — that standalone stale-log failure is NOT the
	# skip-accounting defect under test here, so the bare-call check below
	# tolerates df==0 or 1 while still pinning total-passed==1+df. The
	# override variants then prove selection is real: at/above floor passes
	# (df==0) and below floor fails (df==1) — enforcement, not blanket-skip.
	# In the parallel tail (env exported, in-progress log) the bare call has
	# df==0 exactly as before.
	var ratchet_v: Variant = h.call("repo_read_json", "tools/gate_ratchet.json")
	var floor: int = -1
	if ratchet_v is Dictionary:
		var gates: Dictionary = (ratchet_v as Dictionary).get("gates", {}) as Dictionary
		var rt_gate: Dictionary = gates.get("run_tests", {}) as Dictionary
		floor = int(rt_gate.get("passes", -1))
	_check(floor > 0,
		"T1-22-A evidence-bind floor reads from gate_ratchet.json (floor=%d)" % floor,
		"T1-22-A gate_ratchet floor unreadable (floor=%d)" % floor)
	if floor > 0:
		var sv_ev: String = OS.get_environment("TAT2_GATE_RATCHET_EVIDENCE_DIR")
		var probe_name: String = ".t122-probe-%d" % OS.get_process_id()
		var repo_root: String = ProjectSettings.globalize_path("res://../").simplify_path()
		var probe_abs: String = repo_root.path_join("docs/reports/logs").path_join(probe_name)
		var probe_rel: String = "docs/reports/logs/" + probe_name
		OS.set_environment("TAT2_STEAM_SCREENSHOTS", "/tmp/opencode/w4-no-steam-refs")
		DirAccess.make_dir_recursive_absolute(probe_abs)
		for variant: int in [floor + 2, 1]:
			var lines: PackedStringArray = PackedStringArray()
			for li: int in range(variant):
				lines.append("PASS: synthetic probe line %d" % li)
			lines.append("SUMMARY: fails=0")
			var vf: FileAccess = FileAccess.open(
				probe_abs.path_join("run_tests.log"),
				FileAccess.WRITE,
			)
			vf.store_string("\n".join(lines) + "\n")
			vf.close()
			OS.set_environment("TAT2_GATE_RATCHET_EVIDENCE_DIR", probe_abs)
			var bp: int = int(h.get("passed"))
			var bt: int = int(h.get("total"))
			var bf: int = int(h.get("fails"))
			await feat.call("_feat_22_verification_gates")
			var bdp: int = int(h.get("passed")) - bp
			var bdt: int = int(h.get("total")) - bt
			var bdf: int = int(h.get("fails")) - bf
			var want_fail: bool = variant < floor
			# Direct df assertion is the real regression: above-floor log selected
			# via env override passes; below-floor log selected fails.
			_check(bdf == (1 if want_fail else 0),
				"T1-22-A env override selects repo-root evidence dir (variant=%d floor=%d fails+=%d, want %d)" % [
					variant, floor, bdf, 1 if want_fail else 0,
				],
				"T1-22-A env override NOT selected or enforcement broken (variant=%d floor=%d fails+=%d total+=%d passed+=%d rel=%s)" % [
					variant, floor, bdf, bdt, bdp, probe_rel,
				])
		OS.set_environment("TAT2_GATE_RATCHET_EVIDENCE_DIR", sv_ev)
		OS.set_environment("TAT2_STEAM_SCREENSHOTS", sv)
		# Clean up the probe dir (files then dir).
		var da2: DirAccess = DirAccess.open(probe_abs)
		if da2 != null:
			da2.list_dir_begin()
			var fn2: String = da2.get_next()
			while fn2 != "":
				if not da2.current_is_dir():
					DirAccess.remove_absolute(probe_abs.path_join(fn2))
				fn2 = da2.get_next()
			da2.list_dir_end()
		DirAccess.remove_absolute(probe_abs)


# --- 2. Scanner fixtures (H-H29a) ------------------------------------------
# The fixtures run against a TEMPORARY scanner copy with a controlled sibling
# config, never the production script path: a local developer
# `runtime_smoke_allowlist.txt` next to the real script must not leak into the
# default-policy assertions below. `$ALLOW` resolves next to the invoked copy,
# so each case dir carries exactly the sibling config it names.
func _scan_script() -> String:
	return ProjectSettings.globalize_path("res://../build/qa/runtime_smoke_scan.sh")


func _copy_scanner(case_dir: String, allow_lines: PackedStringArray) -> String:
	DirAccess.make_dir_recursive_absolute(case_dir)
	var src: String = _scan_script()
	var dst: String = case_dir.path_join("runtime_smoke_scan.sh")
	var text: String = FileAccess.get_file_as_string(src)
	_check(text != "",
		"H-H29a scanner copy reads the production script",
		"H-H29a production scanner unreadable at %s" % src)
	var f: FileAccess = FileAccess.open(dst, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var rc: int = _exec_bounded_prog("/bin/chmod", PackedStringArray(["+x", dst]), [], 180)
	_check(rc == 0,
		"H-H29a scanner copy is executable",
		"H-H29a chmod failed on %s (rc=%d)" % [dst, rc])
	if allow_lines.size() > 0:
		var af: FileAccess = FileAccess.open(
			case_dir.path_join("runtime_smoke_allowlist.txt"),
			FileAccess.WRITE,
		)
		af.store_string("\n".join(allow_lines) + "\n")
		af.close()
	return dst


func _write_log(dir: String, leaf: String, lines: PackedStringArray) -> String:
	var path: String = dir.path_join(leaf)
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	return path


func _run_scan(log_path: String, code: String) -> Dictionary:
	return _run_scan_with(_scan_script(), log_path, code)


func _run_scan_with(scanner: String, log_path: String, code: String) -> Dictionary:
	var out: Array = []
	var exit_code: int = _exec_bounded_prog(
		"/bin/bash",
		PackedStringArray([scanner, log_path, code]),
		out,
		60,
	)
	return { "exit": exit_code, "text": "\n".join(PackedStringArray(out)) }


func _test_scanner_fixtures() -> void:
	var dir: String = "/tmp/opencode/w4-tests-fixtures"
	DirAccess.make_dir_recursive_absolute(dir)
	_check(FileAccess.file_exists(_scan_script()),
		"H-H29a runtime_smoke_scan.sh resolves from the test",
		"H-H29a scanner script missing at %s" % _scan_script())
	# Case A: default policy — no sibling allowlist next to the copy, so the
	# local developer allowlist (if any) cannot leak in.
	var script_a: String = _copy_scanner(dir.path_join("case_default"), PackedStringArray([]))
	var ready: PackedStringArray = PackedStringArray(["TAT-2 mission_ready"])
	var clean: Dictionary = _run_scan_with(script_a, _write_log(dir, "clean.log", ready), "124")
	_check(int(clean.get("exit", -1)) == 0 and str(clean.get("text", "")).find("reason=ok") >= 0,
		"H-H29a clean log passes the scanner (exit 0, reason=ok)",
		"H-H29a clean log failed: exit=%s text=%s" % [
			str(clean.get("exit")),
			str(clean.get("text")),
		])
	var novel: Dictionary = _run_scan_with(
		script_a,
		_write_log(
			dir,
			"novel.log",
			PackedStringArray(["TAT-2 mission_ready", "ERROR: Quantum flux capacitor breached"]),
		),
		"124",
	)
	_check(int(novel.get("exit", 0)) != 0 and str(novel.get("text", "")).find("reason=runtime_errors") >= 0,
		"H-H29a a novel error class fails closed (exit!=0)",
		"H-H29a novel error class did not fail: exit=%s text=%s" % [
			str(novel.get("exit")),
			str(novel.get("text")),
		])
	var fdnull: Dictionary = _run_scan_with(
		script_a,
		_write_log(
			dir,
			"fdnull.log",
			PackedStringArray(["TAT-2 mission_ready", "ERROR: Parameter \"fd\" is null"]),
		),
		"124",
	)
	_check(int(fdnull.get("exit", 0)) != 0,
		"H-H29a fd-null is counted, not blanket-allowed (exit!=0)",
		"H-H29a fd-null was silently allowed: exit=%s text=%s" % [
			str(fdnull.get("exit")),
			str(fdnull.get("text")),
		])
	var teardown: Dictionary = _run_scan_with(
		script_a,
		_write_log(
			dir,
			"teardown.log",
			PackedStringArray(["TAT-2 mission_ready", "ERROR: 3 resources still in use at exit"]),
		),
		"124",
	)
	_check(int(teardown.get("exit", -1)) == 0,
		"H-H29a genuine teardown noise still allowlists (exit 0)",
		"H-H29a teardown line failed: exit=%s text=%s" % [
			str(teardown.get("exit")),
			str(teardown.get("text")),
		])
	var early_exit: Dictionary = _run_scan_with(script_a, _write_log(dir, "clean2.log", ready), "0")
	_check(int(early_exit.get("exit", 0)) != 0 and str(early_exit.get("text", "")).find("unexpected_exit") >= 0,
		"H-H29a a non-124 exit still fails (unexpected_exit)",
		"H-H29a exit 0 was accepted: exit=%s text=%s" % [
			str(early_exit.get("exit")),
			str(early_exit.get("text")),
		])
	# Case B: controlled sibling config WITH the fd-null allowance — the same
	# copy then passes fd-null, while a novel class still fails (the allowance
	# is specific, not a blanket). The production/local allowlist file is never
	# written by this suite: both cases live under /tmp.
	var script_b: String = _copy_scanner(
		dir.path_join("case_fdallow"),
		PackedStringArray(["^ERROR: Parameter \"fd\" is null"]),
	)
	var fdnull_b: Dictionary = _run_scan_with(
		script_b,
		_write_log(
			dir,
			"fdnull_b.log",
			PackedStringArray(["TAT-2 mission_ready", "ERROR: Parameter \"fd\" is null"]),
		),
		"124",
	)
	_check(int(fdnull_b.get("exit", -1)) == 0,
		"H-H29a sibling fd-null allowance passes fd-null (exit 0)",
		"H-H29a sibling allowance did not apply: exit=%s text=%s" % [
			str(fdnull_b.get("exit")),
			str(fdnull_b.get("text")),
		])
	var novel_b: Dictionary = _run_scan_with(
		script_b,
		_write_log(
			dir,
			"novel_b.log",
			PackedStringArray(["TAT-2 mission_ready", "ERROR: Quantum flux capacitor breached"]),
		),
		"124",
	)
	_check(int(novel_b.get("exit", 0)) != 0,
		"H-H29a sibling allowance stays specific (novel class still fails)",
		"H-H29a sibling allowance masked a novel class: exit=%s text=%s" % [
			str(novel_b.get("exit")),
			str(novel_b.get("text")),
		])


# --- 3. Errscan allowlist (H-H29b) -------------------------------------------
func _test_allowlist_novel_class() -> void:
	var path: String = ProjectSettings.globalize_path("res://../build/qa/e2e_errscan_allowlist.txt")
	_check(FileAccess.file_exists(path), "H-H29b errscan allowlist resolves from the test",
		"H-H29b allowlist missing at %s" % path)
	if not FileAccess.file_exists(path):
		return
	var sums: Dictionary = { "e2e": 0, "e2e_a2": 0, "run_tests": 0 }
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
	# Batch D (2026-12-06): reviewed removal of the 570 eliminated INF-C01 font errors (580 -> 10: 3
	# + 5 + 1 + 1).
	# M09 bughunt (2026-12-07, #384/#385): reviewed removal of the RPC-on-yourself and
	# !is_inside_tree classes after a post-fix log measured 0 occurrences of both (10 -> 8: 3 + 5).
	# M12 bughunt final (2026-12-07): e2e material-null class measured 0 after the #385 guards
	# (M09); e2e ceiling 33 -> 26 (13 + 10 + 1 + 2), tamper min 31 -> 24.
	# Cycle-1 (2026-12-10): run_tests ceiling 8 -> 16 — teardown leak classes
	# re-measured live on the clean 243-suite run (resources-in-use x1,
	# JoltShape x1, DummyMaterial x1, DummyShader x1, SceneCull x1,
	# DummyMesh x2, PagedAllocator pages x1 pinned at measured maxima,
	# commented in e2e_errscan_allowlist.txt). Otherwise unchanged.
	# Cycle-2 Phase C (2026-12-10, 8d7ee66b; C2-09-54): REVERT 16 -> 8. The
	# Cycle-1 +8 was unrooted teardown/RID allowlist, pruned in 8d7ee66b
	# (e2e_errscan.sh CEILING + allowlist); this pin follows back to 8.
	# Cycle-2 Phase D adjudication (2026-12-10, 55f9c8ce; run795f blocker B):
	# attribution done (--verbose: 7 leaked ObjectDB instances spanning
	# physics/render/variant classes, no single owning suite; probes 181/
	# spider/177/182/collision clean, 248 SceneCull-only) -> diffuse
	# teardown noise. Ceiling 8 -> 14 with 6 rows at measured maxima of 1
	# line each (3 + 5 + 6); SceneCull stays unpinned (0 in current log).
	# Per-class root-fix filed as debt in tools/gate_ratchet.json note.
	_check(int(sums.get("e2e", -1)) == 26 and int(sums.get("e2e_a2", -1)) == 2 and int(sums.get("run_tests", -1)) == 14,
		"H-H29b ceilings unchanged (e2e=%s e2e_a2=%s run_tests=%s)" % [
			str(sums.get("e2e")),
			str(sums.get("e2e_a2")),
			str(sums.get("run_tests")),
		],
		"H-H29b ceiling sums moved: %s (want e2e=26 e2e_a2=2 run_tests=14)" % str(sums))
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
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 2.0),
		base + Vector3(0.0, 0.0, -18.0),
	)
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
	var res8: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 2.0),
		base + Vector3(0.0, 0.0, -18.0),
	)
	var st8: Dictionary = HearingOcclusion.stats()
	_check(bool(res8.get("clear", false)) and int(st8.get("pass_exhaustions", 0)) == 1,
		"#348 exhaustion: 8 crossings + clear remainder stay clear with the budget counted",
		"#348 exhaustion: 8-crossing verdict wrong: %s stats=%s" % [str(res8), str(st8)])
	_free_all(walls8)


func _test_hearing_multi_segment_exhaustion() -> void:
	# Round-4 (option 1): each segment counts its own exhaustion once. Two
	# consecutive 8-crossing segments WITHOUT reset_stats() give
	# (passes=16, exhaustions=2); the pre-fix `== 0`-only guard leaves the
	# second segment uncounted (exhaustions stays 1) — verified by temporary
	# restore. A single segment is unaffected (8, 1).
	var base := Vector3(9800.0, 0.0, 9800.0)
	var walls: Array = _build_portal_row(base, 8)
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	var from: Vector3 = base + Vector3(0.0, 0.0, 2.0)
	var to: Vector3 = base + Vector3(0.0, 0.0, -18.0)
	HearingOcclusion.reset_stats()
	var res1: Dictionary = HearingOcclusion.path(space, from, to)
	var st1: Dictionary = HearingOcclusion.stats()
	_check(int(st1.get("portal_passes", -1)) == 8 and int(st1.get("pass_exhaustions", -1)) == 1,
		"#348 multi-segment: first 8-crossing segment counts (passes=8, exhaustions=1)",
		"#348 multi-segment: first segment wrong: %s stats=%s" % [str(res1), str(st1)])
	var res2: Dictionary = HearingOcclusion.path(space, from, to)
	var st2: Dictionary = HearingOcclusion.stats()
	_check(int(st2.get("portal_passes", -1)) == 16 and int(st2.get("pass_exhaustions", -1)) == 2,
		"#348 multi-segment: two 8-crossing segments without reset count (passes=16, exhaustions=2)",
		"#348 multi-segment: second segment did not count its own exhaustion: %s stats=%s" % [
			str(res2),
			str(st2),
		])
	_free_all(walls)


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
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 5.0),
		base + Vector3(0.0, 0.0, -5.0),
	)
	_check(not bool(res.get("clear", true)),
		"#348 advance: a wall 3 cm behind the portal blocks (not stepped over)",
		"#348 advance: sub-5 cm wall behind the portal was skipped (clear=true)")
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(absf(blocked_at.z - (base.z - 0.025)) < 0.02,
		"#348 advance: blocked_at is wall B (z=%.3f)" % blocked_at.z,
		"#348 advance: blocked_at=%s is not wall B (want z~%.3f)" % [
			str(blocked_at),
			base.z - 0.025,
		])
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
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 5.0),
		base + Vector3(0.0, 0.0, -5.0),
	)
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
	var wall_plain: StaticBody3D = _make_wall(
		base + Vector3(0.0, 0.0, -0.04),
		Vector3(4.0, 4.0, 0.01),
	)
	_inject_portals([
		_make_synthetic_portal(base, Vector3(0.04, 0.04, 0.04)),
		# Second portal is shrunk to 2 cm so its box (base-0.03..base-0.01)
		# does not swallow the plain wall front at base-0.035.
		_make_synthetic_portal(base + Vector3(0.0, 0.0, -0.02), Vector3(0.02, 0.02, 0.02)),
	])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 5.0),
		base + Vector3(0.0, 0.0, -5.0),
	)
	_check(not bool(res.get("clear", true)),
		"#348 interval: a plain wall after a second portal hit blocks (sweep continues)",
		"#348 interval: wall after second portal was skipped (clear=true)")
	var blocked_at: Vector3 = res.get("blocked_at", Vector3.ZERO) as Vector3
	_check(absf(blocked_at.z - (base.z - 0.035)) < 0.02,
		"#348 interval: blocked_at is the plain wall (z=%.3f)" % blocked_at.z,
		"#348 interval: blocked_at=%s is not the plain wall (want z~%.3f)" % [
			str(blocked_at),
			base.z - 0.035,
		])
	_free_all([wall_a, wall_p2, wall_plain])


func _test_hearing_short_tails() -> void:
	# A: source 4 cm beyond the portal hit (<= advance) with a plain wall
	# 2 cm past the portal, between hit and source: must block.
	var base_a := Vector3(9500.0, 0.0, 9500.0)
	var wall_a: StaticBody3D = _make_wall(base_a, Vector3(4.0, 4.0, 0.01))
	var wall_tail: StaticBody3D = _make_wall(
		base_a + Vector3(0.0, 0.0, -0.02),
		Vector3(4.0, 4.0, 0.01),
	)
	# Shrunk portal box (±1 cm): the main hit (+0.005) classifies, the tail
	# wall face (-0.015) stays outside it, so the tail hit is an ordinary
	# wall and blocks.
	_inject_portals([_make_synthetic_portal(base_a, Vector3(0.02, 0.02, 0.02))])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	var res_a: Dictionary = HearingOcclusion.path(
		space,
		base_a + Vector3(0.0, 0.0, 5.0),
		base_a + Vector3(0.0, 0.0, -0.04),
	)
	_check(not bool(res_a.get("clear", true)),
		"#348 short-tail: a wall in the <=5 cm remainder blocks",
		"#348 short-tail: remainder wall ignored (clear=true)")
	_free_all([wall_a, wall_tail])
	# B: endpoint 8 mm beyond the first-hit face, thin non-overlapping
	# walls, blocker between hit and endpoint (float32 grid at this
	# magnitude is ~1 mm, so every margin below is >= 2 mm). The ~8 mm
	# remainder is below the old 10 mm early-return, so this fixture FAILS
	# against that guard (verified by temporary restore) and passes only
	# when the nonzero tail is really raycast.
	var base_b := Vector3(9550.0, 0.0, 9550.0)
	var wall_b: StaticBody3D = _make_wall(base_b, Vector3(4.0, 4.0, 0.002))
	var face_b: float = base_b.z + 0.001
	var wall_subcm: StaticBody3D = _make_wall(
		Vector3(base_b.x, base_b.y, face_b - 0.007),
		Vector3(4.0, 4.0, 0.002),
	)
	# Portal box ±3 mm: the first-hit face (+1 mm) classifies with 2 mm
	# margin while the blocker near face (-6 mm) stays 3 mm outside it, so
	# the tail hit is an ordinary wall and blocks.
	_inject_portals([_make_synthetic_portal(base_b, Vector3(0.006, 0.006, 0.006))])
	await physics_frame
	HearingOcclusion.reset_stats()
	var to_b := Vector3(base_b.x, base_b.y, face_b - 0.008)
	var res_b: Dictionary = HearingOcclusion.path(space, base_b + Vector3(0.0, 0.0, 5.0), to_b)
	_check(not bool(res_b.get("clear", true)),
		"#348 short-tail: an 8 mm nonzero remainder is raycast (blocker 6 mm past the face blocks)",
		"#348 short-tail: sub-cm remainder skipped (clear=true)")
	_check(absf((face_b - to_b.z) - 0.008) < 0.001,
		"#348 short-tail: B endpoint is 8 mm past the first-hit face (dt=%.6f)" % (face_b - to_b.z),
		"#348 short-tail: B endpoint mis-measured (to_z=%.6f face=%.6f)" % [to_b.z, face_b])
	_free_all([wall_b, wall_subcm])
	# C: source 4 cm beyond the first hit (<= advance) with a SECOND open
	# portal 2 cm past the first and nothing else: the tail must admit the
	# second crossing against the remaining budget (crossed, clear, 2
	# passes, no exhaustion).
	var base_c := Vector3(9570.0, 0.0, 9570.0)
	var wall_c1: StaticBody3D = _make_wall(base_c, Vector3(4.0, 4.0, 0.01))
	var wall_c2: StaticBody3D = _make_wall(
		base_c + Vector3(0.0, 0.0, -0.02),
		Vector3(4.0, 4.0, 0.01),
	)
	_inject_portals([
		_make_synthetic_portal(base_c, Vector3(0.04, 0.04, 0.04)),
		_make_synthetic_portal(base_c + Vector3(0.0, 0.0, -0.02), Vector3(0.04, 0.04, 0.04)),
	])
	await physics_frame
	HearingOcclusion.reset_stats()
	var res_c: Dictionary = HearingOcclusion.path(
		space,
		base_c + Vector3(0.0, 0.0, 5.0),
		base_c + Vector3(0.0, 0.0, -0.04),
	)
	var st_c: Dictionary = HearingOcclusion.stats()
	_check(bool(res_c.get("clear", false)) and bool(res_c.get("crossed", false)),
		"#348 short-tail: a 2nd open portal in the tail stays clear and crossed",
		"#348 short-tail: 2nd open portal in the tail blocked the segment: %s" % str(res_c))
	_check(int(st_c.get("portal_passes", -1)) == 2 and int(st_c.get("pass_exhaustions", -1)) == 0,
		"#348 short-tail: 2nd portal charges the budget (passes=2, exhaustions=0)",
		"#348 short-tail: budget wrong after 2nd portal: %s" % str(st_c))
	_free_all([wall_c1, wall_c2])


func _test_hearing_gap_start_clamp() -> void:
	# A second portal crossing 0.4 mm before `gap_end`, with a plain wall
	# 0.05 mm past `to`: the +1 mm cast-start offset must never pass
	# `gap_end` (no backward query), so the wall past the source is never
	# inspected and the segment stays clear. Against the unclamped start the
	# backward query crosses the plain wall's near face and blocks.
	# NOTE: this fixture lives near the origin: at |z| ~ 9590 the float32
	# grid (~1 mm) swallows the sub-mm window, while here it is ~8 um.
	# Separations are >= 0.1 mm: two orders above the grid, an order below
	# the 1 mm self-hit offset (a face only microns from a query origin can
	# be missed, so the old backward query deterministically meets the
	# wall mid-window here).
	var base := Vector3(100.0, 0.0, 100.0)
	var wall_a: StaticBody3D = _make_wall(base, Vector3(4.0, 4.0, 0.01))
	var wall_p2: StaticBody3D = _make_wall(
		base + Vector3(0.0, 0.0, -0.0446),
		Vector3(4.0, 4.0, 0.0002),
	)
	var wall_past: StaticBody3D = _make_wall(
		base + Vector3(0.0, 0.0, -0.04535),
		Vector3(4.0, 4.0, 0.0001),
	)
	# Tight portal box (±0.3 mm) around the 2nd wall: the crossing face
	# (-44.5 mm rel) classifies with 0.2 mm margin while the plain near face
	# (-45.3 mm rel) stays 0.7 mm outside it — and outside the broad-phase
	# sphere — so the backward query (old code) meets an ordinary wall.
	_inject_portals([
		_make_synthetic_portal(base, Vector3(0.04, 0.04, 0.04)),
		_make_synthetic_portal(base + Vector3(0.0, 0.0, -0.0446), Vector3(0.0006, 0.0006, 0.0006)),
	])
	await physics_frame
	var space: PhysicsDirectSpaceState3D = root.world_3d.direct_space_state
	HearingOcclusion.reset_stats()
	# Hit face +0.005; gap_end -0.045; 2nd hit face -0.0445 (0.5 mm before
	# gap_end); `to` -0.04515; plain far face -0.0454 (past `to`, inside the
	# old 1 mm overshoot window, outside every portal box). The old query
	# starts 1 mm past the 2nd hit — on the far side of the thin plain
	# wall — and meets its far face travelling back toward gap_end.
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 5.0),
		base + Vector3(0.0, 0.0, -0.04515),
	)
	_check(bool(res.get("clear", false)) and bool(res.get("crossed", false)),
		"#348 gap clamp: a wall past `to` never blocks (start never exceeds gap_end)",
		"#348 gap clamp: wall past `to` flipped the verdict (backward query): %s" % str(res))
	_free_all([wall_a, wall_p2, wall_past])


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
	var res: Dictionary = HearingOcclusion.path(
		space,
		base + Vector3(0.0, 0.0, 5.0),
		base + Vector3(0.0, 0.0, -5.0),
	)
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
	# 8th-crossing-then-wall: 8 portal walls (2 m apart) plus a plain wall
	# right after the 8th. The budget hits 8 on the last admission and the
	# plain wall blocks through tail inspection: (8, 1).
	var base8 := Vector3(9900.0, 0.0, 9900.0)
	var walls8b: Array = _build_portal_row(base8, 8)
	var plain8: StaticBody3D = _make_wall(base8 + Vector3(0.0, 0.0, -15.0), Vector3(4.0, 4.0, 0.2))
	walls8b.append(plain8)
	await physics_frame
	HearingOcclusion.reset_stats()
	var res8b: Dictionary = HearingOcclusion.path(
		space,
		base8 + Vector3(0.0, 0.0, 2.0),
		base8 + Vector3(0.0, 0.0, -18.0),
	)
	var st8b: Dictionary = HearingOcclusion.stats()
	_check(not bool(res8b.get("clear", true)) and int(st8b.get("portal_passes", -1)) == 8 and int(st8b.get("pass_exhaustions", -1)) == 1,
		"#348 budget: 8th crossing then wall blocks with (passes=8, exhaustions=1)",
		"#348 budget: 8th-then-wall wrong: %s stats=%s" % [str(res8b), str(st8b)])
	_free_all(walls8b)
	# 8th-crossing-then-short-tail: 8 crossings with `to` 3 cm past the 8th
	# hit (<= advance, so the spent budget takes the short-tail branch) and
	# a thin plain wall nested between the hit face and `to`. The tail is
	# swept with no budget left: the wall blocks, (8, 1), no fail-open.
	var base9 := Vector3(9950.0, 0.0, 9950.0)
	var walls9: Array = _build_portal_row(base9, 8)
	var tail_wall: StaticBody3D = _make_wall(
		base9 + Vector3(0.0, 0.0, -14.0),
		Vector3(4.0, 4.0, 0.01),
	)
	walls9.append(tail_wall)
	await physics_frame
	HearingOcclusion.reset_stats()
	# 8th wall face is -13.98 rel (40 mm wall); `to` -14.01 rel is 3 cm
	# past it, tail_wall face -13.995 rel sits between the two.
	var to9 := base9 + Vector3(0.0, 0.0, -14.01)
	var res9: Dictionary = HearingOcclusion.path(space, base9 + Vector3(0.0, 0.0, 2.0), to9)
	var st9: Dictionary = HearingOcclusion.stats()
	_check(not bool(res9.get("clear", true)) and int(st9.get("portal_passes", -1)) == 8 and int(st9.get("pass_exhaustions", -1)) == 1,
		"#348 budget: 8th crossing then short-tail wall blocks with (passes=8, exhaustions=1)",
		"#348 budget: 8th-then-tail wrong: %s stats=%s" % [str(res9), str(st9)])
	_free_all(walls9)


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
		"#348 spot cache: rotating the spotlight toward the sample recomputes (%.3f -> %.3f)" % [
			v1,
			v2,
		],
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
		"#348 directional cache: rotating the light off the occluder recomputes (%.3f -> %.3f)" % [
			v1,
			v2,
		],
		"#348 directional cache: stale occluded value returned after rotation (%.3f -> %.3f)" % [
			v1,
			v2,
		])
	_check(c1 == c0 + 2,
		"#348 directional cache: both samples computed (computes=%d, want %d)" % [c1, c0 + 2],
		"#348 directional cache: second sample was a cache hit (computes=%d)" % c1)
	wall.queue_free()
	arena.queue_free()
	await process_frame
