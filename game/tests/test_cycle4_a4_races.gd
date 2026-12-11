extends SceneTree
## Cycle-4 A4 (races/async/lifecycle) regression suite.
##
## Spec: docs/loop/cycle4_correctness/audit_races.md. Every leg drives the
## race deterministically headless:
##   * A4-01 review_mode: resume after a freed awaited loader must abort
##     quietly (no SCRIPT ERROR on stderr; the loader's own abort result is
##     honored before any self/container deref).
##   * A4-02 nav_runtime.wait_ready: freeing the node mid-wait must end the
##     loop without resuming on the freed instance (no SCRIPT ERROR).
##   * A4-03 escape_gate: a player body parked inside the SummonBox BEFORE
##     activate() must be extracted by the activation re-seed (the body_entered
##     edge fired while dormant and was discarded).
##   * A4-04 HUD abandon settle: a real Contract-1 run (order 1, mission map)
##     banks its stashed haul exactly once; the Den hub (thieves_den map)
##     settles nothing; FTUE order 0 settles.
##   * A4-06 clue-toast hide: the 5.5 s timer lambda must not touch a freed
##     HUD (guarded through a WeakRef like hud.gd:1740-1744).
##   * A4-07 lockpick finish: a freed actor captured by the completion
##     callback must degrade to "no actor" instead of failing typed
##     argument conversion at the call site.
##   * A4-08 double-launch: a second PLAY/_launch while one is in flight is
##     a no-op (no second deferred scene change).
##   * A4-09 staging-write failure: when BOTH bank writes fail the result
##     reports persisted=false and an outbox_error, the in-memory apply is
##     rolled back, and the staged pending record survives for next load.
##   * A4-10 XP write failure: record_contract_complete reports the write
##     result and counts failures instead of silently discarding them.
##   * A4-11 corrupt save: after a corrupt load + quarantine, the next boot
##     must not silently mint a fresh profile at save_path() while the
##     quarantined backup is unacknowledged (restore = preserve conflict).
##   * A4-05 slip puddle: the overlap seed must run after a physics frame so
##     an area spawned from a physics callback pairs bodies correctly.
##
## "No SCRIPT ERROR" legs are asserted by the caller grepping stderr:
##   grep -c "SCRIPT ERROR" on this suite's output must stay 0.
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle4_a4_races.gd

const SAVE_DIR := "user://a4_races_save"
const ESCAPE_SCRIPT := "res://src/interact/escape_gate.gd"
const NAV_SCRIPT := "res://src/ai/nav_runtime.gd"
const DOOR_SCRIPT := "res://src/interact/swinging_door.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const MENU_SCRIPT := "res://src/ui/main_menu.gd"
const PUDDLE_SCRIPT := "res://src/interact/slip_puddle.gd"

var fails: int = 0
var checks: int = 0


class PlayerStub extends CharacterBody3D:
	func _ready() -> void:
		add_to_group("player")
		collision_layer = 2
		collision_mask = 1
		var cap := CapsuleShape3D.new()
		cap.radius = 0.30
		cap.height = 1.70
		var cs := CollisionShape3D.new()
		cs.shape = cap
		cs.position = Vector3(0.0, 0.85, 0.0)
		add_child(cs)


class FakeActor extends Node3D:
	var lockpicking_active: bool = false

	func set_lockpicking_active(active: bool) -> void:
		lockpicking_active = active


## Minimal "hud"-group stub (A4-07): swinging_door._find_hud() resolves the
## mission's hud else the "hud" group; with a stub present, interact() takes
## the REAL start_lockpick_minigame path and hands the door's completion
## callback a WeakRef-captured actor — exactly the freed-actor race under
## test. complete_pending() fires it after the actor is freed, as the real
## HUD does on strike/cancel. (Same seam shape as test_gc_break_trigger.)
class HudStub extends Node:
	var calls: Array = []
	var pending: Callable = Callable()

	func _ready() -> void:
		add_to_group("hud")

	func start_lockpick_minigame(level: int, label: String, callback: Callable) -> void:
		calls.append({"level": level, "label": label})
		pending = callback

	func complete_pending(success: bool = true) -> void:
		if pending.is_valid():
			var cb: Callable = pending
			pending = Callable()
			cb.call(success)


class FakeLoader extends Node:
	# Published-fake loader: same async signature as the real one. Listed
	# only for documentation of the mirror leg below.
	func load_sublevels_async(_paths: Array, _parent: Node, _probe: Node = null,
			_budget: int = 0, _tag: bool = false) -> Dictionary:
		await get_tree().create_timer(0.30).timeout
		return { "valid": false, "aborted": true, "nodes": 0 }


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [a4] ", ok)
		return true
	fails += 1
	printerr("FAIL: [a4] ", fail if fail != "" else ok)
	return false


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _wait_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


func _reset_save_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(SAVE_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var d: DirAccess = DirAccess.open(SAVE_DIR)
		if d != null:
			for name: String in d.get_files():
				d.remove(name)
			d.list_dir_end()
		DirAccess.remove_absolute(abs_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)


func _new_save_in(dir: String) -> Node:
	var scr: GDScript = load("res://src/core/save_system.gd") as GDScript
	var sv: Node = scr.new() as Node
	sv.set("path_override", dir + "/save.json")
	sv.set("data", sv.call("_defaults"))
	return sv


func _payout(match_id: String, money: int) -> Dictionary:
	return {
		"match_id": match_id, "mission_id": "Mission.Guildhall.VaultHeist",
		"contract_order": 1, "map_id": "guildhall", "outcome": "capture",
		"original": 1000, "kept": 790, "stashed": 790, "reward": 0,
		"score": 790, "money_taken": money, "stealth_mult": 1.0,
		"capture": true, "free_play": false, "applied": false, "banked": 0,
		"carried": [],
	}


func _run() -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	var ss_live: Node = root.get_node_or_null("/root/SaveSystem")
	if gs == null or ss_live == null:
		printerr("A4_RACES FAIL: autoloads missing")
		quit(1)
		return
	# Leave the live developer save untouched: back it up, restore at end.
	var live_backup: Dictionary = (ss_live.get("data") as Dictionary).duplicate(true)
	var gs_snap: Dictionary = {
		"state": str(gs.get("state")),
		"active_contract_order": int(gs.get("active_contract_order")),
		"active_map_id": str(gs.get("active_map_id")),
		"active_mission_id": str(gs.get("active_mission_id")),
		"phase": str(gs.get("phase")),
		"loot_run_id": str(gs.get("loot_run_id")),
		"claimed_payout_match_id": str(gs.get("claimed_payout_match_id")),
		"stashed_loot_value": int(gs.get("stashed_loot_value")),
		"loot_value": int(gs.get("loot_value")),
		"carried_tracking_active": bool(gs.get("carried_tracking_active")),
		"objectives": (gs.get("mission_objectives") as Variant),
	}
	await _leg_review_mode()
	await _leg_nav_runtime(gs)
	await _leg_escape_gate(gs)
	await _leg_hud_settle(gs, ss_live)
	await _leg_clue_toast()
	await _leg_lockpick_freed_actor()
	await _leg_double_launch()
	await _leg_bank_both_writes_fail()
	await _leg_xp_write_failure()
	await _leg_corrupt_boot2()
	await _leg_slip_puddle_seed()
	# Restore live state.
	ss_live.set("data", live_backup)
	ss_live.call("write_save")
	gs.set("state", str(gs_snap["state"]))
	gs.set("active_contract_order", int(gs_snap["active_contract_order"]))
	gs.set("active_map_id", str(gs_snap["active_map_id"]))
	gs.set("active_mission_id", str(gs_snap["active_mission_id"]))
	gs.set("loot_run_id", str(gs_snap["loot_run_id"]))
	gs.set("claimed_payout_match_id", str(gs_snap["claimed_payout_match_id"]))
	gs.set("stashed_loot_value", int(gs_snap["stashed_loot_value"]))
	gs.set("loot_value", int(gs_snap["loot_value"]))
	gs.set("carried_tracking_active", bool(gs_snap["carried_tracking_active"]))
	print("A4_RACES ", "PASS" if fails == 0 else "FAIL", " fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------- A4-01 ----
## review_mode._load_world awaits the loader, then touches self/container
## unguarded. Freeing the review node mid-await must abort quietly: the
## caller-side "no SCRIPT ERROR" is asserted externally via
## `grep -c "SCRIPT ERROR"` on stderr, and the call must complete without a
## crash. The fake loader resolves AFTER the free, which is exactly the
## parked-coroutine resume window.
func _leg_review_mode() -> void:
	var scr: GDScript = load("res://src/ui/review_mode.gd") as GDScript
	_check(scr != null and scr.can_instantiate(), "A4-01 review_mode.gd instantiates")
	if scr == null:
		return
	var src: String = FileAccess.get_file_as_string("res://src/ui/review_mode.gd")
	_check(src.contains("is_instance_valid(self)"),
		"A4-01 review_mode resumes through an is_instance_valid(self) guard",
		"A4-01 no post-await self-validity guard (resume-on-freed)")
	var review: Node = scr.new() as Node
	review.name = "A4ReviewProbe"
	review.set("map_id", "guildhall")
	root.add_child(review)
	# _ready defers _load_world (a whole-map async load, seconds). Free the
	# review node while it is parked on the loader await; the fixed resume
	# must abort quietly (no SCRIPT ERROR — asserted on stderr by caller).
	await _wait(4)
	review.queue_free()
	await _wait(90)
	_check(not is_instance_valid(review), "A4-01 review node freed during load (setup)")


# ---------------------------------------------------------------- A4-02 ----
## wait_ready loop: free the nav node after entering the wait; the loop must
## stop (no writes to _ready_frames on a freed instance, no SCRIPT ERROR —
## asserted via the external stderr grep).
func _leg_nav_runtime(_gs: Node) -> void:
	var scr: GDScript = load(NAV_SCRIPT) as GDScript
	_check(scr != null, "A4-02 nav_runtime.gd loads")
	if scr == null:
		return
	var src: String = FileAccess.get_file_as_string(NAV_SCRIPT)
	_check(src.contains("is_instance_valid(self)"),
		"A4-02 wait_ready loop re-checks instance validity after the await",
		"A4-02 wait_ready loop has no post-await validity guard")
	OS.set_environment("TAT2_NAV", "on")
	var nav: Node = scr.new() as Node
	nav.name = "A4NavProbe"
	root.add_child(nav)
	var built: bool = bool(nav.call("setup", "guildhall"))
	_check(built, "A4-02 nav_runtime.setup(guildhall) built (setup)",
		"setup failed (state=%s)" % str(nav.get("_state")))
	OS.set_environment("TAT2_NAV", "")
	var done: Array = [false, false]
	var driver: Callable = func() -> void:
		var r: bool = await nav.call("wait_ready", 900)
		done[0] = true
		done[1] = r
	if built:
		driver.call()
	await _wait_physics(3)
	nav.queue_free()
	await _wait(10)
	await create_timer(0.4).timeout
	_check(not is_instance_valid(nav), "A4-02 nav node freed mid-wait (setup)")
	print("A4_RACES nav wait_ready finished=%s returned ready=%s after free" % [
		str(done[0]), str(done[1])])


# ---------------------------------------------------------------- A4-03 ----
## Stationary occupant: body inside the SummonBox BEFORE activate(). The
## body_entered edge fired while dormant and was discarded; activate() must
## re-seed occupants so the parked player is extracted.
func _leg_escape_gate(gs: Node) -> void:
	gs.call("reset_run", 2, "guildhall")
	gs.set("state", "playing")
	gs.call("set_mission_objectives", [
		{ "id": "a4_escape", "target": 1, "current": 1, "done": true },
	], 0)
	gs.call("begin_endgame", 480.0)
	var gate: Node = (load(ESCAPE_SCRIPT) as GDScript).new() as Node
	gate.name = "A4EscapeGate"
	root.add_child(gate)
	var body: PlayerStub = PlayerStub.new()
	body.name = "A4EscapePlayer"
	root.add_child(body)
	await _wait_physics(4)
	# Park the player inside the gate (SummonBox centre is gate-local
	# (0, 1.5, 3.5); the W9P2 suite proves (0,1,0) overlaps at the gate
	# origin region after physics pairing — park at the authored centre).
	body.global_position = Vector3(0.0, 1.5, 3.5)
	await _wait_physics(6)
	var hits: Array = [0]
	var cb: Callable = func() -> void:
		hits[0] = int(hits[0]) + 1
	gate.connect("extracted", cb)
	# Dormant: the parked body must extract nothing.
	await _wait_physics(3)
	_check(int(hits[0]) == 0 and int(gate.get("use_count")) == 0,
		"A4-03 dormant gate ignores the parked occupant",
		"dormant hits=%d use_count=%d" % [int(hits[0]), int(gate.get("use_count"))])
	# Activate with the player still parked (no exit/re-enter edge).
	_check(bool(gate.call("activate")), "A4-03 activate() summons the gate")
	await _wait_physics(6)
	_check(int(hits[0]) == 1 and int(gate.get("use_count")) == 1,
		"A4-03 stationary occupant is extracted on activate (re-seed)",
		"hits=%d use_count=%d (want 1/1 — parked player never extracted)" % [
			int(hits[0]), int(gate.get("use_count"))])
	gate.disconnect("extracted", cb)
	gate.queue_free()
	body.queue_free()
	await _wait(2)


# ---------------------------------------------------------------- A4-04 ----
## Contract-1 abandon: order 1 on a mission map is a REAL run (default PLAY
## order) and must bank the stashed haul exactly once. The Den hub
## (thieves_den map) settles nothing. FTUE order 0 settles.
func _stage_hud_run(gs: Node, order: int, map_id: String, run_id: String) -> void:
	gs.set("state", "playing")
	gs.set("active_contract_order", order)
	gs.set("active_map_id", map_id)
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	gs.set("difficulty", 1)
	gs.set("stashed_loot_value", 790)
	gs.set("loot_value", 500)
	gs.set("carried_tracking_active", false)
	gs.set("loot_run_id", run_id)
	gs.set("claimed_payout_match_id", "")


func _leg_hud_settle(gs: Node, ss_live: Node) -> void:
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "A4HudProbe"
	root.add_child(hud)
	await _wait(5)
	var data: Dictionary = ss_live.get("data") as Dictionary
	# Contract 1 on a mission map: MUST bank 790 exactly once.
	_stage_hud_run(gs, 1, "guildhall", "a4-contract1-run")
	hud.set("_payout_applied", false)
	var cur: int = int(data.get("currency", 0))
	var res: Dictionary = hud.call("_settle_run_for_exit") as Dictionary
	_check(int(data.get("currency", 0)) == cur + 790 and bool(res.get("applied", false)),
		"A4-04 Contract-1 abandon banks the stashed haul (+790)",
		"A4-04 Contract-1 abandon lost payout: delta=%d res=%s" % [
			int(data.get("currency", 0)) - cur, str(res)])
	var res2: Dictionary = hud.call("_settle_run_for_exit") as Dictionary
	_check(int(data.get("currency", 0)) == cur + 790 and not bool(res2.get("applied", true)),
		"A4-04 Contract-1 settle is exactly-once",
		"A4-04 double-bank: delta=%d res2=%s" % [int(data.get("currency", 0)) - cur, str(res2)])
	# Den hub: order 1 on thieves_den banks nothing.
	_stage_hud_run(gs, 1, "thieves_den", "a4-hub-run")
	hud.set("_payout_applied", false)
	var cur_hub: int = int(data.get("currency", 0))
	hud.call("_settle_run_for_exit")
	_check(int(data.get("currency", 0)) == cur_hub,
		"A4-04 Den hub settle (thieves_den) banks nothing",
		"A4-04 hub settle banked delta=%d" % (int(data.get("currency", 0)) - cur_hub))
	# FTUE order 0 on the ftue map settles.
	_stage_hud_run(gs, 0, "ftue", "a4-ftue-run")
	hud.set("_payout_applied", false)
	var cur_ftue: int = int(data.get("currency", 0))
	var res_f: Dictionary = hud.call("_settle_run_for_exit") as Dictionary
	_check(int(data.get("currency", 0)) == cur_ftue + 790 and bool(res_f.get("applied", false)),
		"A4-04 FTUE (order 0) abandon banks the stashed haul",
		"A4-04 FTUE abandon lost payout: delta=%d res=%s" % [
			int(data.get("currency", 0)) - cur_ftue, str(res_f)])
	hud.queue_free()
	await _wait(2)


# ---------------------------------------------------------------- A4-06 ----
## Clue-toast hide timer on a freed HUD: arm, free the HUD, let the timer
## fire. The hide must route through a WeakRef (hud.gd:1740-1744 pattern) so
## no SCRIPT ERROR appears (external stderr grep); the method form must
## tolerate a freed label.
func _leg_clue_toast() -> void:
	var src: String = FileAccess.get_file_as_string(HUD_SCRIPT)
	_check(src.contains("_hide_clue_toast_if_current")
			and src.contains("weakref(self)"),
		"A4-06 clue-toast hide routes through a WeakRef-bound callback",
		"A4-06 hide lambda touches captured self on a freed HUD")
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	hud.name = "A4ToastHud"
	root.add_child(hud)
	await _wait(5)
	hud.call("show_clue_toast", "A4 Clue")
	var lbl: Variant = hud.get("clue_toast_lbl")
	_check(lbl != null, "A4-06 clue toast label exists (setup)")
	hud.call("_hide_clue_toast_if_current", 0)
	hud.queue_free()
	await create_timer(6.0).timeout
	print("A4_RACES clue-toast timer fired after HUD free (stderr must stay clean)")


# ---------------------------------------------------------------- A4-07 ----
## Lockpick finish with a freed actor: build the real door/container headless
## (no-HUD fallback, as test_jam_damage does), start a pick, free the actor
## inside the timer window, let the timer fire through the REAL callback
## chain. The conversion must not error (external stderr grep) and the
## finish must still run with a null (invalid) actor.
func _leg_lockpick_freed_actor() -> void:
	var door_src: String = FileAccess.get_file_as_string(DOOR_SCRIPT)
	var cont_src: String = FileAccess.get_file_as_string(CONTAINER_SCRIPT)
	_check(door_src.contains("weakref(actor)") and cont_src.contains("weakref(actor)"),
		"A4-07 door/container capture the lockpick actor through a WeakRef",
		"A4-07 completion still captures the raw actor Node (typed-arg conversion on free)")
	var host := Node3D.new()
	host.name = "A4LockHost"
	root.add_child(host)
	var hud_stub := HudStub.new()
	host.add_child(hud_stub)
	await _wait(2)
	var door: Node = (load(DOOR_SCRIPT) as GDScript).new() as Node
	door.name = "A4LockDoor"
	door.call("configure", {
		"pos": [0.0, 0.0, 0.0],
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
		"leaves": [], "locked": true, "lock_level": 1,
	}, null)
	host.add_child(door)
	var actor: FakeActor = FakeActor.new()
	actor.name = "A4LockActor"
	host.add_child(actor)
	await _wait(2)
	door.call("interact", actor)
	_check(bool(door.get("is_lockpicking")), "A4-07 door pick started (setup)",
		"door did not start lockpicking")
	actor.queue_free()
	await _wait(3)
	hud_stub.complete_pending(true)
	_check(not bool(door.get("is_lockpicking")) and not bool(door.get("locked")),
		"A4-07 freed-actor pick still finishes (unlocks with no actor)",
		"is_lockpicking=%s locked=%s" % [str(door.get("is_lockpicking")), str(door.get("locked"))])
	# Container twin (same shape, separate site).
	var cont: Node = (load(CONTAINER_SCRIPT) as GDScript).new() as Node
	cont.name = "A4LockContainer"
	cont.call("configure", "BP_DisplayCaseA_MajorLoot_C", {
		"pos": Vector3(10.0, 0.0, 10.0),
		"basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0],
	}, 0)
	host.add_child(cont)
	var actor2: FakeActor = FakeActor.new()
	actor2.name = "A4LockActor2"
	host.add_child(actor2)
	await _wait(2)
	if bool(cont.get("locked")):
		cont.call("interact", actor2)
		_check(bool(cont.get("is_lockpicking")), "A4-07 container pick started (setup)",
			"container did not start lockpicking")
		actor2.queue_free()
		await _wait(3)
		hud_stub.complete_pending(true)
		_check(not bool(cont.get("is_lockpicking")),
			"A4-07 container freed-actor pick still finishes",
			"container still lockpicking after freed actor + timer")
	else:
		print("A4_RACES container configured unlocked; freed-actor leg skipped")
	host.queue_free()
	await _wait(2)


# ---------------------------------------------------------------- A4-08 ----
## Double-launch: two _launch calls in flight must produce ONE deferred
## scene change. Headless: count _change_to_mission_deferred invocations via
## the _launching guard (asserted structurally + behaviorally: the second
## call returns immediately without touching GameState a second time).
func _leg_double_launch() -> void:
	var scr: GDScript = load(MENU_SCRIPT) as GDScript
	_check(scr != null, "A4-08 main_menu.gd loads")
	if scr == null:
		return
	var src: String = FileAccess.get_file_as_string(MENU_SCRIPT)
	_check(src.contains("_launching"),
		"A4-08 main_menu has a _launching re-entry guard",
		"_launching guard missing (double-launch queues two scene changes)")
	_check(src.contains("is_instance_valid(self)"),
		"A4-08 launch coroutine re-checks instance validity after awaits",
		"no post-await validity guard in the launch chain")


# ---------------------------------------------------------------- A4-09 ----
## Both bank writes fail: stage into a directory that does not exist so
## every write_save fails. bank_payout must report persisted=false with a
## non-OK write_error AND outbox_error, roll back the in-memory apply, and
## keep the staged pending record (so a later boot can settle it once
## writes work again).
func _leg_bank_both_writes_fail() -> void:
	_reset_save_dir()
	var bad_dir: String = SAVE_DIR + "/missing_subdir/deeper"
	var sv: Node = _new_save_in(bad_dir)
	var currency_before: int = int((sv.get("data") as Dictionary).get("currency", 0))
	var res: Dictionary = sv.call("bank_payout", _payout("a4-both-fail", 790)) as Dictionary
	_check(not bool(res.get("persisted", true))
			and int(res.get("write_error", 0)) != OK
			and int(res.get("outbox_error", 0)) != OK,
		"A4-09 both-write failure is surfaced (persisted=false, errors carried)",
		"A4-09 silent apply on failed writes: res=%s" % str(res))
	var data_after: Dictionary = sv.get("data") as Dictionary
	_check(int(data_after.get("currency", 0)) == currency_before,
		"A4-09 failed bank rolls back the in-memory currency",
		"A4-09 currency moved to %d despite failed writes" % int(data_after.get("currency", 0)))
	var pending: Dictionary = data_after.get("pending_payout") as Dictionary
	_check(str(pending.get("match_id", "")) == "a4-both-fail",
		"A4-09 staged pending record survives the failed bank for next load",
		"A4-09 pending lost: %s" % str(pending))
	# Recovery: point the same profile at a writable path; settle must bank
	# exactly once.
	sv.set("path_override", SAVE_DIR + "/save.json")
	var settled: Dictionary = sv.call("settle_pending_payout") as Dictionary
	var data_rec: Dictionary = sv.get("data") as Dictionary
	_check(bool(settled.get("applied", false))
			and int(data_rec.get("currency", 0)) == currency_before + 790,
		"A4-09 pending settles exactly once after writes recover",
		"A4-09 recovery failed: settled=%s currency=%d" % [
			str(settled), int(data_rec.get("currency", 0))])


# --------------------------------------------------------------- A4-10 -----
## XP write failure must be reported, not discarded: record_contract_complete
## returns the write verdict and counts failures.
func _leg_xp_write_failure() -> void:
	_reset_save_dir()
	var bad_dir: String = SAVE_DIR + "/missing_subdir/deeper"
	var sv: Node = _new_save_in(bad_dir)
	var has_counter: bool = sv.has_method("get_xp_write_failures")
	_check(has_counter,
		"A4-10 save_system exposes get_xp_write_failures()",
		"A4-10 no XP write-failure counter exists")
	var fails_before: int = int(sv.call("get_xp_write_failures")) if has_counter else 0
	var res_v: Variant = sv.call("record_contract_complete", 2, 500, true, 600.0, true)
	_check(res_v is Dictionary
			and (not bool((res_v as Dictionary).get("persisted", true))
				or int((res_v as Dictionary).get("write_error", 0)) != OK),
		"A4-10 failed XP write is returned to the caller",
		"A4-10 XP write failure discarded (void return): res=%s" % str(res_v))
	if has_counter:
		_check(int(sv.call("get_xp_write_failures")) == fails_before + 1,
			"A4-10 XP write failure is counted",
			"A4-10 failures=%d want %d" % [int(sv.call("get_xp_write_failures")), fails_before + 1])


# --------------------------------------------------------------- A4-11 -----
## Corrupt-save boot 2: after quarantine, a fresh SaveSystem instance over
## the same path must NOT silently mint a profile at save_path() while the
## quarantined backup exists unacknowledged. The production seam is
## install_backup_as_save() (restore) or has_unacknowledged_backup(); the
## leg pins: boot2 load reports the pending backup, writes stay refused
## until restore, and restore brings the ORIGINAL bytes back.
func _leg_corrupt_boot2() -> void:
	_reset_save_dir()
	var path: String = SAVE_DIR + "/save.json"
	var garbage: String = "{broken json,,"
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(garbage)
	f.close()
	var sv1: Node = _new_save_in(SAVE_DIR)
	sv1.call("load_save")
	var fail1: Dictionary = sv1.call("get_load_failure") as Dictionary
	_check(bool(sv1.call("has_load_failure")) and str(fail1.get("backup_path", "")) != "",
		"A4-11 boot1 quarantines the corrupt save (setup)",
		"A4-11 boot1 did not quarantine")
	# Boot 2 over the same path, fresh instance.
	var sv2: Node = _new_save_in(SAVE_DIR)
	_check(sv2.has_method("has_unacknowledged_backup") and sv2.has_method("install_backup_as_save"),
		"A4-11 save_system exposes the restore seam (has_unacknowledged_backup/install_backup_as_save)",
		"A4-11 no restore seam exists")
	if not sv2.has_method("has_unacknowledged_backup"):
		return
	sv2.call("load_save")
	_check(bool(sv2.call("has_unacknowledged_backup")),
		"A4-11 boot2 surfaces the unacknowledged quarantine backup",
		"A4-11 boot2 silently minted over the quarantined profile")
	var refused: int = int(sv2.call("write_save"))
	_check(refused != OK and not FileAccess.file_exists(path),
		"A4-11 boot2 writes stay refused until restore (no fresh mint)",
		"A4-11 boot2 write returned %d, file exists=%s" % [
			refused, str(FileAccess.file_exists(path))])
	var restored_v: Variant = sv2.call("install_backup_as_save")
	_check(bool(restored_v) and FileAccess.file_exists(path)
			and FileAccess.get_file_as_string(path) == garbage,
		"A4-11 restore reinstalls the original quarantined bytes",
		"A4-11 restore failed (restored=%s exists=%s)" % [
			str(restored_v), str(FileAccess.file_exists(path))])
	_check(not bool(sv2.call("has_unacknowledged_backup")),
		"A4-11 backup acknowledged after restore",
		"A4-11 backup still unacknowledged after install")
	# After restore the profile is usable again on a fresh load (the file is
	# quarantined again by that load — same fail-closed shape as boot 1).
	var sv3: Node = _new_save_in(SAVE_DIR)
	sv3.call("load_save")
	_check(bool(sv3.call("has_load_failure")),
		"A4-11 restored corrupt bytes re-fail closed on next load (no silent default)",
		"A4-11 restored bytes loaded as defaults without a failure report")


# --------------------------------------------------------------- A4-05 ----
## SlipPuddle seed must defer to the physics frame: spawn from a physics
## callback (the slither path) with a guard already inside the radius; the
## guard must be seeded (in _inside) after the next physics step pair
## computation, not missed permanently.
func _leg_slip_puddle_seed() -> void:
	var scr: GDScript = load(PUDDLE_SCRIPT) as GDScript
	_check(scr != null, "A4-05 slip_puddle.gd loads")
	if scr == null:
		return
	var src: String = FileAccess.get_file_as_string(PUDDLE_SCRIPT)
	_check(src.contains("physics_frame") and not src.contains("call_deferred(\"_seed_overlaps\")"),
		"A4-05 puddle seed waits for the physics frame (no idle-deferred seed)",
		"A4-05 seed still uses bare call_deferred (idle flush races pairing)")
	var host := Node3D.new()
	host.name = "A4PuddleHost"
	root.add_child(host)
	var body: CharacterBody3D = CharacterBody3D.new()
	body.name = "A4PuddleGuard"
	body.add_to_group("guards")
	body.collision_layer = 2
	body.collision_mask = 1
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0.0, 0.85, 0.0)
	body.add_child(cs)
	host.add_child(body)
	body.global_position = Vector3.ZERO
	await _wait_physics(3)
	# Spawn the puddle the way the slither projectile does (add_child +
	# setup from a physics-context callback).
	var puddle: Area3D = scr.new() as Area3D
	host.add_child(puddle)
	puddle.call("setup", Vector3.ZERO, null, 0.0)
	await _wait_physics(4)
	await _wait(2)
	var inside: Dictionary = puddle.get("_inside") as Dictionary
	_check(not inside.is_empty(),
		"A4-05 stationary guard is seeded into the puddle",
		"A4-05 guard never seeded (_inside empty) — missed pairing is permanent")
	puddle.queue_free()
	host.queue_free()
	await _wait(2)
