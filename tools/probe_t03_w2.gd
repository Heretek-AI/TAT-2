extends SceneTree
## Fresh disposable probe for T03 Wave-2 (deleted after use; NOT a trusted
## gate — sources: shipped-binary/JSON evidence only). Run:
##   godot --headless --path game --script res://tools/probe_t03_w2.gd
## Checks: (1) hearing seam exists + degrades to binary while unverified;
## (2) SEARCH donut band constants = shipped 100/400 cm.

const HearingOcclusion = preload("res://src/ai/hearing_occlusion.gd")
const GuardAI = preload("res://src/ai/guard_ai.gd")

## (game/ is the project root; this probe lives in ../tools/ so the
## res:// paths resolve only via --path game with the script copied in,
## or run from game/ with tools/probe_t03_w2.gd symlinked — see delivery.)

var failures := 0


func _check(cond: bool, label: String) -> void:
	if cond:
		print("PASS ", label)
	else:
		failures += 1
		printerr("FAIL ", label)


func _initialize() -> void:
	# (1a) Multiplier seam exposed as a named STILL_UNVERIFIED constant.
	_check(
		is_equal_approx(float(HearingOcclusion.closed_portal_distance_multiplier()), 0.0),
		"seam: multiplier() callable, sentinel 0.0",
	)
	_check(
		is_equal_approx(float(HearingOcclusion.scaled_distance_m({ "clear": true }, 1.0)), 1.0),
		"seam: scaled_distance_m() exists",
	)
	_check(
		float(HearingOcclusion.closed_portal_distance_multiplier()) == 0.0,
		"seam: multiplier sentinel 0.0 (unrecovered, no guess)",
	)
	# (1b) While unverified, closed-door paths stay unheard (binary model) and
	# clear paths keep geometric distance — no silent behaviour change.
	var closed := { "clear": false, "closed_doors": 1 }
	var clear := { "clear": true, "closed_doors": 0 }
	_check(
		is_inf(float(HearingOcclusion.scaled_distance_m(closed, 12.0))),
		"seam: closed door -> INF while multiplier unknown",
	)
	_check(
		is_equal_approx(float(HearingOcclusion.scaled_distance_m(clear, 12.0)), 12.0),
		"seam: clear path keeps geometric distance",
	)
	# (1c) Seam counter is live in stats.
	HearingOcclusion.reset_stats()
	var st: Dictionary = HearingOcclusion.stats()
	_check(st.has("closed_portal_crossings"), "seam: stats() exposes closed_portal_crossings")
	# (2) Shipped EQS donut band bound as SEARCH constants (100/400 cm).
	_check(
		is_equal_approx(float(GuardAI.SEARCH_DONUT_INNER_M), 1.0),
		"search: inner radius 100 cm = shipped Donut.InnerRadius",
	)
	_check(
		is_equal_approx(float(GuardAI.SEARCH_DONUT_OUTER_M), 4.0),
		"search: outer radius 400 cm = shipped Donut.OuterRadius",
	)
	if failures == 0:
		print("PROBE-T03-W2 OK")
	else:
		printerr("PROBE-T03-W2 FAILURES=", failures)
	quit(1 if failures > 0 else 0)
