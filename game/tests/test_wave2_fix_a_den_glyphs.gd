extends SceneTree
## Wave-2 Lane A: Den BACK-glyph parity + prep truth pins.
##
## Shipped ground truth (pad, Xbox capture):
##   KF019/KF021 wardrobe: BACK (B) bottom-right, slot row [Zipwire, Smoke Bomb,
##     empty, Vistara] with signature grey padlocks.
##   KF030 prep: (X) READY above (B) BACK bottom-right; KF031: 6 s countdown.
##   KF012 ledger: [LB] JOURNAL / BLACK MARKET [RB], BACK (B) bottom-right.
##   KF029 confirm: [A] PREPARE FOR MISSION (jump glyph).
## Defect: the three Lane-A BACK labels used InputGlyphs.text("pause"), which
## renders [MENU] on pad (pause = the Start button), not the shipped [B].
## The fix is a per-panel _back_key(): pad "B" (mirroring the raw JOY_BUTTON_B
## close path) and KBM text("ui_cancel") (ESC-only in this project, rebind
## aware). Wardrobe/ledger also re-render BACK on device swaps now; prep
## already did through _refresh_ready_controls.
##
## Run (serialized, single-file only):
##   tools/godot --headless --path game --script res://tests/test_wave2_fix_a_den_glyphs.gd

const IG_SCRIPT := "res://src/ui/input_glyphs.gd"
const WARDROBE_SRC := "res://src/ui/wardrobe_ui.gd"
const PREP_SRC := "res://src/ui/mission_prep_ui.gd"
const LEDGER_SRC := "res://src/ui/ledger_ui.gd"

var fails: int = 0
var checks: int = 0
var _saved_overrides: Dictionary = {}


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
	var ig: GDScript = load(IG_SCRIPT) as GDScript
	_check(ig != null, "InputGlyphs loads", "InputGlyphs failed to load")
	if ig == null:
		_finish()
		return
	ig.call("ensure_tab_actions")
	# Review R22: authored-default assertions must not depend on developer rebinding.
	# Snapshot InputContext overrides, clear with persistence disabled, restore at finish.
	var ictx: Node = get_root().get_node_or_null("InputContext")
	var saved_overrides: Dictionary = {}
	if ictx != null and ictx.has_method("overrides") and ictx.has_method("set_overrides"):
		_saved_overrides = (ictx.call("overrides") as Dictionary).duplicate(true)
		ictx.call("set_overrides", {}, false)

	# --- Steam glyph truth (device-explicit, no live device dependence) ---
	_check(str(ig.call("text", "ui_cancel", "kb")) == "ESC",
		"BACK kb glyph is [ESC] (got %s)" % str(ig.call("text", "ui_cancel", "kb")),
		"BACK kb glyph=%s want ESC" % str(ig.call("text", "ui_cancel", "kb")))
	# Project fact (ui_cancel probe 2026-12-07): ui_cancel carries only the
	# Escape key here, so text("ui_cancel","pad") is "" — the panels must
	# supply pad B themselves (see each file's _back_key).
	_check(str(ig.call("text", "ui_cancel", "pad")) == "",
		"ui_cancel has no pad key (panels supply B)",
		"ui_cancel pad=%s want empty" % str(ig.call("text", "ui_cancel", "pad")))
	# Per-panel BACK keycap under both devices (KF019/KF021/KF030/KF012).
	ig.call("set_device", "pad")
	for p1: String in [WARDROBE_SRC, PREP_SRC, LEDGER_SRC]:
		var scr: GDScript = load(p1) as GDScript
		_check(scr != null and str(scr.call("_back_key")) == "B",
			"%s _back_key is B on pad" % p1,
			"%s _back_key pad want B" % p1)
	ig.call("set_device", "kb")
	for p2: String in [WARDROBE_SRC, PREP_SRC, LEDGER_SRC]:
		var scr2: GDScript = load(p2) as GDScript
		_check(scr2 != null and str(scr2.call("_back_key")) == "ESC",
			"%s _back_key is ESC on kb" % p2,
			"%s _back_key kb want ESC" % p2)
	_check(str(ig.call("text", "interact", "pad")) == "X",
		"READY pad glyph is [X] (KF030) (got %s)" % str(ig.call("text", "interact", "pad")),
		"READY pad glyph=%s want X" % str(ig.call("text", "interact", "pad")))
	_check(str(ig.call("text", "interact", "kb")) == "F",
		"READY kb glyph is [F] (got %s)" % str(ig.call("text", "interact", "kb")),
		"READY kb glyph=%s want F" % str(ig.call("text", "interact", "kb")))
	_check(str(ig.call("text", "jump", "pad")) == "A",
		"PREPARE pad glyph is [A] (KF029) (got %s)" % str(ig.call("text", "jump", "pad")),
		"PREPARE pad glyph=%s want A" % str(ig.call("text", "jump", "pad")))
	_check(str(ig.call("text", "tab_prev", "pad")) == "LB" and str(ig.call("text", "tab_next", "pad")) == "RB",
		"tab pad glyphs are [LB]/[RB] (KF012/KF019)",
		"tab pad glyphs=%s/%s want LB/RB" % [
			str(ig.call("text", "tab_prev", "pad")),
			str(ig.call("text", "tab_next", "pad")),
		])
	# Authored pause really is the Start button, proving text("pause") can
	# never render the shipped BACK [B] on pad.
	_check(str(ig.call("text", "pause", "pad")) == "MENU",
		"pause pad glyph is [MENU] (Start), not [B]",
		"pause pad glyph=%s want MENU" % str(ig.call("text", "pause", "pad")))

	# --- Source pins: no BACK label may use the pause action ---
	for path: String in [WARDROBE_SRC, PREP_SRC, LEDGER_SRC]:
		var body: String = _read_all(path)
		_check(body != "",
			"readable %s" % path,
			"unreadable %s" % path)
		if body == "":
			continue
		_check(body.find("text(\"pause\")") < 0,
			"%s has no pause BACK glyph" % path,
			"%s still uses text(\"pause\") for a BACK label" % path)
		_check(body.find("text(\"ui_cancel\")") >= 0,
			"%s routes BACK through ui_cancel" % path,
			"%s missing text(\"ui_cancel\") BACK label" % path)

	# --- Prep truth constants (KF031 6s countdown; G1 card wrap) ---
	var prep: GDScript = load(PREP_SRC) as GDScript
	_check(prep != null, "MissionPrepUI loads", "MissionPrepUI failed to load")
	if prep != null:
		_check(is_equal_approx(float(prep.get("COUNTDOWN_SECONDS")), 6.0),
			"prep countdown is 6.0 s (KF031 MISSION STARTING IN 6...1)",
			"prep COUNTDOWN_SECONDS=%s want 6.0" % str(prep.get("COUNTDOWN_SECONDS")))
		_check(is_equal_approx(float(prep.get("CARD_BODY_WRAP_WIDTH")), 468.0),
			"prep card wrap is 468.0 (G1 no-clip)",
			"prep CARD_BODY_WRAP_WIDTH=%s want 468.0" % str(prep.get("CARD_BODY_WRAP_WIDTH")))
	_finish()


func _read_all(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var out: String = f.get_as_text()
	f.close()
	return out



func _finish() -> void:
	var ictx: Node = get_root().get_node_or_null("InputContext")
	if ictx != null and ictx.has_method("set_overrides") and not _saved_overrides.is_empty():
		ictx.call("set_overrides", _saved_overrides, false)
	print("WAVE2_FIX_A_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)
