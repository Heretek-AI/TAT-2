extends SceneTree
## LOCKPICK A2-I02 extension pin: the HUD seam must not auto-complete headless
## by default. `start_lockpick_minigame` currently calls
## `_headless_auto_resolve_lockpick` whenever headless, which finishes with
## success=true after 0.5 s -- a silent, uncounted bypass that defeats the
## counted door/container opt-in (`tat2_headless_lockpick_bypass` +
## `headless_lockpick_bypass_total`). Fail-closed default: no auto-success
## unless the explicit Engine meta opt-in is set, and every opt-in fire is
## counted on `hud.headless_lockpick_bypass_total()`.
##
## Run (never beside another Godot; thermal rule):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_lockpick_headless_bypass.gd

const HUD_PATH := "res://src/ui/hud.gd"

var fails: int = 0
var checks: int = 0


class DummyBody extends Node3D:
	var lockpicking_active: bool = false

	func _ready() -> void:
		add_to_group("player")

	func set_lockpicking_active(active: bool) -> void:
		lockpicking_active = active

	func take_damage(_amount: float) -> void:
		pass


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [headless-bypass] ", ok)
		return true
	fails += 1
	printerr("FAIL: [headless-bypass] ", fail if fail != "" else ok)
	return false


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _run() -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs == null:
		printerr("HEADLESS_BYPASS FAIL: GameState autoload missing")
		quit(1)
		return
	gs.call("reset_run", 2, "guildhall")
	gs.set("state", "playing")

	var dummy: DummyBody = DummyBody.new()
	dummy.name = "BypassDummy"
	root.add_child(dummy)
	var hud: CanvasLayer = (load(HUD_PATH) as GDScript).new() as CanvasLayer
	hud.name = "BypassHud"
	root.add_child(hud)
	await _wait(4)
	if not _check(dummy.is_in_group("player"), "player stub is in the 'player' group",
			"stub group missing"):
		quit(1)
		return

	_check(not Engine.has_meta("tat2_headless_lockpick_bypass"),
		"no suite opted into the headless bypass before this probe",
		"Engine meta already set -- probe ordering contaminated")

	# --- Leg A: default headless must NOT auto-complete ----------------------
	var before: int = int(hud.call("headless_lockpick_bypass_total"))
	var got_a: Array = []
	hud.call("start_lockpick_minigame", 3, "Door Lock", func(_s: bool = true) -> void:
		got_a.append(_s))
	_check(bool(hud.call("is_lockpicking")), "LV3 minigame starts headless",
		"minigame did not become active")
	await create_timer(1.0).timeout # wall-clock: the old auto-resolve fired at 0.5 s
	await _wait(2)
	print("HEADLESS_BYPASS legA active=%s callbacks=%s" % [
		str(bool(hud.call("is_lockpicking"))), str(got_a)])
	_check(bool(hud.call("is_lockpicking")),
		"headless minigame stays open with no opt-in (fail-closed)",
		"minigame auto-completed headless with no authored pick")
	_check(got_a.is_empty(),
		"no completion callback fires without the opt-in",
		"callback fired without opt-in: %s" % str(got_a))
	_check(int(hud.call("headless_lockpick_bypass_total")) == before,
		"bypass counter untouched on the fail-closed path",
		"counter moved without an opt-in")
	if bool(hud.call("is_lockpicking")):
		hud.call("_finish_lockpick", false)
	await _wait(2)

	# --- Leg B: explicit opt-in auto-resolves exactly once, counted -----------
	Engine.set_meta("tat2_headless_lockpick_bypass", true)
	var before_b: int = int(hud.call("headless_lockpick_bypass_total"))
	var got_b: Array = []
	hud.call("start_lockpick_minigame", 3, "Door Lock", func(_s: bool = true) -> void:
		got_b.append(_s))
	await create_timer(1.0).timeout
	await _wait(2)
	print("HEADLESS_BYPASS legB active=%s callbacks=%s total=%d" % [
		str(bool(hud.call("is_lockpicking"))), str(got_b),
		int(hud.call("headless_lockpick_bypass_total"))])
	_check(not bool(hud.call("is_lockpicking"))
			and got_b.size() == 1 and bool(got_b[0]),
		"opt-in auto-resolves the minigame with success",
		"opt-in did not resolve (active=%s callbacks=%s)" % [
			str(bool(hud.call("is_lockpicking"))), str(got_b)])
	_check(int(hud.call("headless_lockpick_bypass_total")) == before_b + 1,
		"opt-in fire increments headless_lockpick_bypass_total by exactly 1",
		"total=%d want %d" % [
			int(hud.call("headless_lockpick_bypass_total")), before_b + 1])
	if bool(hud.call("is_lockpicking")):
		hud.call("_finish_lockpick", false)

	var ok: bool = fails == 0
	print("HEADLESS_BYPASS ", "PASS" if ok else "FAIL", " checks=%d fails=%d" % [checks, fails])
	quit(0 if ok else 1)
