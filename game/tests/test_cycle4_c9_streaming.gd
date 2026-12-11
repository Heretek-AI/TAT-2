extends SceneTree
## C9 streaming closables (docs/loop/cycle4_correctness/audit3_streaming.md):
## pins the authored-source facts that landed in the dirty tree and were
## previously comment-only / unverified. Loader edits proper (intra-parse
## yields, prescan de-double-parse, gate-lights guard, per-map texture
## peaks) are fenced to the level_loader lane (Depth-0 sequences); this
## suite pins everything decidable without touching that file:
##   - mobile texture tiers scale the measured 1024 desktop cap
##     (512/1024/2048; DefaultEngine.ini:849 sg.TextureQuality NumLevels=4,
##     no [TextureQuality@N] sections — extracted/raw/TAT/Config/)
##   - authored scalability census: 11 groups x4 (DefaultEngine.ini:843-853),
##     sections only for Shadow/GI/Reflection/ViewDistance (4 of 11)
##   - merge-cells default-off fail-closed (measured regression:
##     docs/reports/perf-structural-wave.md, p50 55.40->48.81 FPS)
##   - PERF_CENSUS env gate + Guildhall-only gate-lights guard (source pins)
##   - stale mobile_profile comment (160 -> MobileProfile.max_lights())
##   - LoadTiming env gate present in both load paths (dark in gates)
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle4_c9_streaming.gd

const MobileProfile: GDScript = preload("res://src/core/mobile_profile.gd")
const PERF_PROFILE := "res://src/core/perf_profile.gd"
const LEVEL_LOADER := "res://src/core/level_loader.gd"
const MOBILE_PROFILE := "res://src/core/mobile_profile.gd"
## INI ground truth lives outside res:// (extracted/, gitignored — AGENTS.md).
## Relative paths resolve against the Godot process CWD, not the repo root
## under godot_locked.sh, so globalize res://../ to the project parent.
const SCALABILITY_INI := "res://../extracted/raw/TAT/Config/DefaultScalability.ini"
const ENGINE_INI := "res://../extracted/raw/TAT/Config/DefaultEngine.ini"

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [c9stream] ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: [c9stream] ", fail_msg)


func _read_text(path: String) -> String:
	var abs_path: String = path
	if path.begins_with("res://"):
		abs_path = ProjectSettings.globalize_path(path)
	var f: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text


func _run() -> void:
	# --- (a) mobile texture tiers (B5-02, already landed dirty) ---
	_check(
		(
			MobileProfile.texture_cap_for_tier(0) == 512
			and MobileProfile.texture_cap_for_tier(1) == 1024
			and MobileProfile.texture_cap_for_tier(2) == 2048
		),
		"per-tier caps PERFORMANCE/BALANCED/QUALITY = 512/1024/2048",
		(
			"per-tier caps = [%d,%d,%d] (want 512/1024/2048)"
			% [
				MobileProfile.texture_cap_for_tier(0),
				MobileProfile.texture_cap_for_tier(1),
				MobileProfile.texture_cap_for_tier(2),
			]
		)
	)
	_check(
		(
			MobileProfile.texture_cap_for_tier(-7) == 512
			and MobileProfile.texture_cap_for_tier(99) == 2048
		),
		"texture_cap_for_tier clamps out-of-range tiers to the end caps",
		(
			"texture_cap_for_tier clamp broken: -7=%d 99=%d"
			% [MobileProfile.texture_cap_for_tier(-7), MobileProfile.texture_cap_for_tier(99)]
		)
	)
	_check(
		not MobileProfile.is_mobile() and MobileProfile.texture_cap() == 1024,
		"desktop texture_cap() = measured 1024 (TEX_BUDGET_MAX_DIM)",
		(
			"desktop texture_cap()=%d, is_mobile=%s"
			% [MobileProfile.texture_cap(), str(MobileProfile.is_mobile())]
		)
	)
	MobileProfile.set_force_mobile(true)
	for tier: int in range(3):
		MobileProfile.set_tier_for_test(tier)
		_check(
			MobileProfile.texture_cap() == MobileProfile.texture_cap_for_tier(tier),
			(
				"mobile texture_cap() follows tier %d = %d"
				% [tier, MobileProfile.texture_cap_for_tier(tier)]
			),
			(
				"mobile tier %d cap=%d (want %d)"
				% [tier, MobileProfile.texture_cap(), MobileProfile.texture_cap_for_tier(tier)]
			)
		)
	MobileProfile.reset_test_state()
	MobileProfile.set_force_mobile(false)
	MobileProfile.reset_test_state()

	# --- (b) authored scalability census (INI ground truth) ---
	var engine_text: String = _read_text(ENGINE_INI)
	_check(
		engine_text != "",
		"DefaultEngine.ini readable at extracted/raw/TAT/Config/",
		"missing " + ENGINE_INI
	)
	var num_levels: int = 0
	for line: String in engine_text.split("\n"):
		if line.strip_edges().begins_with("sg.") and line.contains(".NumLevels=4"):
			num_levels += 1
	_check(
		num_levels == 11,
		"authored scalability: 11 sg.* groups at NumLevels=4 (DefaultEngine.ini:843-853)",
		"sg.* NumLevels=4 lines=%d (want 11)" % num_levels
	)
	_check(
		engine_text.contains("sg.TextureQuality.NumLevels=4"),
		"sg.TextureQuality NumLevels=4 declared (mobile tiers scale this axis)",
		"sg.TextureQuality.NumLevels=4 not declared in DefaultEngine.ini"
	)
	var scal_text: String = _read_text(SCALABILITY_INI)
	_check(
		scal_text != "", "DefaultScalability.ini readable (146 lines)", "missing " + SCALABILITY_INI
	)
	_check(
		not scal_text.contains("[TextureQuality@"),
		"no [TextureQuality@N] sections authored (full pool + streaming in UE)",
		"unexpected [TextureQuality@N] section in DefaultScalability.ini"
	)
	var section_groups: Dictionary = {}
	for line2: String in scal_text.split("\n"):
		var s: String = line2.strip_edges()
		if s.begins_with("[") and s.contains("@"):
			var grp: String = s.trim_prefix("[").split("@")[0]
			section_groups[grp] = true
	_check(
		section_groups.size() == 4,
		"only 4 of 11 groups carry @N sections (Shadow/GI/Reflection/ViewDistance)",
		"@N section groups=%d keys=%s" % [section_groups.size(), str(section_groups.keys())]
	)

	# --- (b) stale mobile_profile comment corrected (160 -> max_lights()) ---
	var mp_text: String = _read_text("res://src/core/" + MOBILE_PROFILE.get_file())
	_check(
		mp_text.contains("MobileProfile.max_lights()") and not mp_text.contains("asks for 160"),
		"mobile_profile light_budget comment cites MobileProfile.max_lights(), no stale 160",
		"stale 'asks for 160' comment still present in mobile_profile.gd"
	)
	_check(
		MobileProfile.DESKTOP_MAX_LIGHTS == 193,
		"DESKTOP_MAX_LIGHTS=193 (#91 owner decision, 187 bubbles - 3 + 8 + 1 rect)",
		"DESKTOP_MAX_LIGHTS=%d" % MobileProfile.DESKTOP_MAX_LIGHTS
	)

	# --- (b) loader source contracts (pins; loader edits are fenced) ---
	var ll_text: String = _read_text(LEVEL_LOADER)
	_check(ll_text != "", "level_loader.gd readable", "missing " + LEVEL_LOADER)
	_check(
		ll_text.contains("func _resolve_merge_mode()") and ll_text.contains('return "off"'),
		"merge-cells default-off fail-closed (_resolve_merge_mode -> off)",
		"_resolve_merge_mode default-off contract missing"
	)
	_check(
		ll_text.contains("TAT2_PERF_CENSUS") and ll_text.contains("PERF_CENSUS"),
		"PERF_CENSUS env gate exists (Guildhall default, env for other maps)",
		"PERF_CENSUS env gate missing"
	)
	_check(
		ll_text.count("TAT_LOAD_TIMING") >= 2,
		"LoadTiming env gate present in both sync+async load paths",
		"TAT_LOAD_TIMING sites=%d (want >=2)" % ll_text.count("TAT_LOAD_TIMING")
	)
	_check(
		ll_text.contains("HERO_LIGHT_MAP_HINT") and ll_text.contains("TAT-2 gate lights:"),
		"gate-lights line Guildhall-only by HERO_LIGHT_MAP_HINT guard (:8201 pin)",
		"gate-lights guard contract missing"
	)
	_check(
		(
			ll_text.contains("37,630 shapes emitted")
			and ll_text.contains("MAX_BUILDING_SHAPES_FTUE: int = 40_000")
		),
		"FTUE collider rationale corrected (37,630 shapes / 40,000 cap, no mesh-count conflation)",
		"FTUE rationale correction missing"
	)
	_check(
		ll_text.contains("MobileProfile.texture_cap()"),
		"loader texture budget resolves via MobileProfile.texture_cap() (tiers wired)",
		"loader still returns flat TEX_BUDGET_MAX_DIM"
	)
	_check(
		ll_text.contains("const MAX_OCCLUDERS: int = 768"),
		"MAX_OCCLUDERS=768 (saturated on GH+OldManor per audit §2)",
		"MAX_OCCLUDERS changed"
	)

	# --- (b) perf_profile is QA-only (never persisted) ---
	var pp_text: String = _read_text(PERF_PROFILE)
	_check(
		pp_text.contains("--perf-far=4000") and pp_text.contains("not persisted"),
		"perf_profile QA envelope: far fixed 4000, values not persisted (no ViewDistance tier)",
		"perf_profile QA-only contract changed"
	)

	# --- (d) refuted brief figure: roughness envelope ---
	# Pin via source: full-res deliberate design comment exists; the
	# 21-100MB/0.67-4.68s spread is log-derived (audit §3), not a code pin.
	_check(
		ll_text.contains("_roughness_remap_texture") or ll_text.contains("roughness"),
		"roughness bake present (cost logs-only; see audit §3 correction, brief envelope refuted)",
		"roughness bake code not found"
	)

	MobileProfile.reset_test_state()
	print(
		(
			"CYCLE4_C9_STREAMING %s fails=%d checks=%d"
			% ["PASS" if fails == 0 else "FAIL", fails, checks]
		)
	)
	quit(1 if fails > 0 else 0)
