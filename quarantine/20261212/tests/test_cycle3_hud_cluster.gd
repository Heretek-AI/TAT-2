extends SceneTree
## Cycle 3 Phase C HUD cluster (C3-P1-1 sub-items a-d + C3-P1-2 FTUE),
## spec: docs/re_validation/cycle3_hud_payout.md (C3-01..C3-04), tickets
## ADV 01/02 twin (C2-02-01), ADV03-01 (C2-03-03), UIH-03 (C2-02-06),
## UIH-04 (C2-02-07).
##
##   * C3-01: HUD show_result must not fabricate kept/original/money_taken
##     from the score argument when SaveSystem.last_match is blank
##     (match_id == ""); a banked record still paints its distinct fields.
##     UE: FMatchPersistentData has no score field (TAT.hpp:85-113) and the
##     rackup bytecode builds amounts only from the persisted struct; the
##     Unset completion state takes the Invalid/zero path.
##   * C3-02: pause-menu Quit To Desktop and WM_CLOSE settle the run as a
##     capture (PORT_DECISION settle-as-capture pending the native dump --
##     BP quit leg is DestroySession-only, TAT.hpp:9866/:4642 bodies are
##     declarations only) instead of a bare get_tree().quit() that banks 0
##     and loses the stashed haul. Client-side server_disconnected /
##     connection_failed settle once as capture; host peer-disconnect stays
##     despawn-only (cannot bank another profile).
##   * C3-03: ESC / pad B during live spectate is inert-consumed (A1):
##     stamps _pause_consumed_frame in _input AND is ignored by the _process
##     pause poll, stays spectating; ENTER/Space/A still advance and pause
##     works again afterwards. Authored spectate finish is Jump/Space
##     (BP_TATSpectatorPawn CDO; IMC_Character Jump=SpaceBar), no ESC proof.
##   * C3-04: main-menu Play/PlayTutorial visibility follows the decoded
##     BPUI_MainMenu UpdatePlayButtonVisibility predicate (export [20]):
##     tutorial visible iff ftue_state==0 OR ShowTutorialMapAfterComplete,
##     play visible iff ftue_state!=0 OR ShowNormalPlayIfTutorialUnstarted
##     (shipped flags both False: project_settings.json:607-608); invalid
##     save leaves both rows untouched. ftue_state persists in SaveSystem
##     mirroring Set/GetFtueState (TAT.hpp:12312/:12334, storage
##     FTATPlayerSaveData.FtueState:2137); the ONLY wired transition is
##     Complete=2 at successful FTUE-map completion (precedent
##     DA_Tutorial_ThievesDen SetSavedFtueState NewState=Complete,
##     DA_Tutorial_ThievesDen.json:612-621). Fresh-save default is
##     ASSUMED Unstarted=0 (struct zero-default; the CDO/initial-save
##     default was not dumped -- C3-04 flagged assumption, confirmed here
##     against SaveSystem._defaults()).
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle3_hud_cluster.gd

const HUD_SCRIPT := "res://src/ui/hud.gd"
const MENU_SCRIPT := "res://src/ui/main_menu.gd"
const MC_SCRIPT := "res://src/missions/mission_controller.gd"
const ProgressionScript := preload("res://src/core/progression.gd")

var fails: int = 0
var checks: int = 0


class FakeMission extends Node:
	var cycles: int = 0
	var idx: int = 0

	func spectate_active() -> bool:
		return true

	func cycle_spectate(dir: int) -> int:
		cycles += 1
		idx = posmod(idx + (1 if dir >= 0 else -1), 3)
		return idx


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [c3hud] ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: [c3hud] ", fail_msg)


func _wait(frames: int) -> void:
	for i: int in range(frames):
		await process_frame


func _esc_event() -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	ev.echo = false
	return ev


func _key_event(code: int) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = true
	ev.echo = false
	return ev


func _joy_b_event() -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_B
	ev.pressed = true
	return ev


func _result_text(hud: Node) -> String:
	var lines: Node = hud.get("_result_lines") as Node
	var txt: String = ""
	if lines != null:
		for l: Node in lines.find_children("*", "Label", true, false):
			txt += (l as Label).text + "\n"
	return txt


func _find_button(root_node: Node, needle: String) -> Button:
	for b: Node in root_node.find_children("*", "Button", true, false):
		if (b as Button).text.contains(needle):
			return b as Button
	return null


func _stage_playing_run(gs: Node, run_id: String) -> void:
	gs.set("state", "playing")
	gs.set("active_contract_order", 2)
	gs.set("active_map_id", "guildhall")
	gs.set("active_mission_id", "Mission.Guildhall.LootTheRoom")
	gs.set("difficulty", 1)
	gs.set("stashed_loot_value", 790)
	gs.set("loot_value", 500)
	gs.set("carried_tracking_active", false)
	gs.set("loot_run_id", run_id)
	gs.set("claimed_payout_match_id", "")


func _run() -> void:
	var ss: Node = get_root().get_node_or_null("SaveSystem")
	var gs: Node = get_root().get_node_or_null("GameState")
	var nm: Node = get_root().get_node_or_null("NetManager")
	_check(ss != null and gs != null and nm != null,
		"SaveSystem/GameState/NetManager autoloads present", "autoload missing")
	if ss == null or gs == null or nm == null:
		print("CYCLE3_HUD_CLUSTER FAIL fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	var save_backup: Dictionary = (ss.get("data") as Dictionary).duplicate(true)
	var gs_snap: Dictionary = {
		"state": str(gs.get("state")),
		"active_contract_order": int(gs.get("active_contract_order")),
		"active_map_id": str(gs.get("active_map_id")),
		"active_mission_id": str(gs.get("active_mission_id")),
		"difficulty": int(gs.get("difficulty")),
		"stashed_loot_value": int(gs.get("stashed_loot_value")),
		"loot_value": int(gs.get("loot_value")),
		"carried_tracking_active": bool(gs.get("carried_tracking_active")),
		"loot_run_id": str(gs.get("loot_run_id")),
		"claimed_payout_match_id": str(gs.get("claimed_payout_match_id")),
	}
	var data: Dictionary = ss.get("data") as Dictionary

	# ------------------------------------------------------------ C3-01 twin
	data["last_match"] = {
		"match_id": "", "kept": 0, "original": 0, "money_taken": 0,
		"stashed": 0, "reward": 0, "score": 0, "carried": [],
	}
	var hud: CanvasLayer = (load(HUD_SCRIPT) as GDScript).new() as CanvasLayer
	get_root().add_child(hud)
	await _wait(5)
	hud.call("show_result", true, 1200, {})
	await _wait(2)
	var blank_text: String = _result_text(hud)
	_check(not blank_text.contains("1200") and not blank_text.contains("1,200"),
		"C3-01 blank match_id paints no fabricated £1200 (lines=%s)" % blank_text.replace("\n", " | "),
		"C3-01 HUD fabricated kept/original/money_taken from score=1200 (lines=%s)" % blank_text.replace("\n", " | "))
	var haul_header: String = ""
	for l: Node in (hud.get("_result_lines") as Node).find_children("*", "Label", true, false):
		if (l as Label).text.contains("ILL-GOTTEN") or (l as Label).text.contains("Ill-Gotten"):
			haul_header = (l as Label).text
	_check(haul_header != "",
		"C3-01 haul header still paints on blank match_id (header-only rows)",
		"C3-01 haul header missing on blank match_id")
	data["last_match"] = {
		"match_id": "c3hud-banked", "kept": 2845, "original": 3635,
		"money_taken": 4635, "stashed": 790, "reward": 1000, "score": 2845,
		"carried": [],
	}
	hud.call("show_result", true, 1200, {})
	await _wait(2)
	var banked_text: String = _result_text(hud)
	_check(banked_text.contains("2845") and banked_text.contains("790") and banked_text.contains("4635"),
		"C3-01 banked record paints kept 2845 / lost 790 / cash 4635",
		"C3-01 banked record did not paint distinct figures (lines=%s)" % banked_text.replace("\n", " | "))

	# ------------------------------------------------------------ C3-03 spectate ESC
	hud.set_process(false)
	var fake := FakeMission.new()
	fake.name = "C3FakeMission"
	get_root().add_child(fake)
	fake.add_to_group("mission")
	hud.call("_show_live_extraction", fake)
	await _wait(3)
	_check(hud.get("_spectate_live") == true,
		"C3-03 spectate window live after extraction", "C3-03 spectate not live")
	# KB ESC leg: inert-consume (stamp + handled), stay spectating, no pause.
	Input.action_press("pause")
	hud.call("_input", _esc_event())
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames(),
		"C3-03 KB ESC during spectate stamps _pause_consumed_frame",
		"C3-03 KB ESC during spectate left stamp stale (stamp=%s frame=%d)" % [
			str(hud.get("_pause_consumed_frame")), Engine.get_process_frames()])
	_check(not root.get_tree().paused and hud.get("_spectate_live") == true,
		"C3-03 KB ESC opens no pause and stays spectating (A1)",
		"C3-03 KB ESC paused=%s live=%s" % [str(root.get_tree().paused), str(hud.get("_spectate_live"))])
	if root.get_tree().paused:
		hud.call("_set_paused", false)
	# Pad B leg: same inert-consume stamp contract.
	hud.set("_pause_consumed_frame", -999)
	Input.action_press("pause")
	hud.call("_input", _joy_b_event())
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(int(hud.get("_pause_consumed_frame")) == Engine.get_process_frames()
			and not root.get_tree().paused and hud.get("_spectate_live") == true,
		"C3-03 pad B during spectate stamps, no pause, stays spectating",
		"C3-03 pad B stamp=%s paused=%s live=%s" % [
			str(hud.get("_pause_consumed_frame")), str(root.get_tree().paused),
			str(hud.get("_spectate_live"))])
	if root.get_tree().paused:
		hud.call("_set_paused", false)
	# Poll-guard leg: no _input at all, the _process elif backup must hold.
	hud.set("_pause_consumed_frame", -999)
	Input.action_press("pause")
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(not root.get_tree().paused and hud.get("_spectate_live") == true,
		"C3-03 pause poll ignores pause while spectating (poll guard)",
		"C3-03 poll toggled pause over live spectate (paused=%s)" % str(root.get_tree().paused))
	if root.get_tree().paused:
		hud.call("_set_paused", false)
	# ENTER advance still works (authored Jump/Space finish path kept).
	hud.call("_input", _key_event(KEY_ENTER))
	await _wait(4)
	_check(hud.get("_spectate_live") == false,
		"C3-03 ENTER still advances spectate to postmatch", "C3-03 ENTER advance broken")
	# No-lockout leg: pause works again once spectate is over.
	Input.action_press("pause")
	hud.call("_process", 0.016)
	Input.action_release("pause")
	_check(root.get_tree().paused,
		"C3-03 pause works again after spectate advance (no lockout)",
		"C3-03 pause locked out after spectate advance")
	if root.get_tree().paused:
		hud.call("_set_paused", false)
	# SPACE advance leg (authored Jump binding).
	hud.call("_show_live_extraction", fake)
	await _wait(2)
	hud.call("_input", _key_event(KEY_SPACE))
	await _wait(4)
	_check(hud.get("_spectate_live") == false,
		"C3-03 SPACE still advances spectate", "C3-03 SPACE advance broken")
	fake.remove_from_group("mission")
	fake.queue_free()
	await _wait(2)

	# ------------------------------------------------------------ C3-02 disconnect legs
	var mc: Node = (load(MC_SCRIPT) as GDScript).new()
	mc.name = "C3ClusterMC"
	_check(nm.has_signal("server_disconnected"),
		"C3-02 NetManager exposes server_disconnected signal",
		"C3-02 NetManager has no server_disconnected signal")
	_check(mc.has_method("_on_coop_connection_lost"),
		"C3-02 mission_controller has _on_coop_connection_lost",
		"C3-02 mission_controller lacks _on_coop_connection_lost")
	mc.call("_connect_coop_listener")
	# Client settle-once: playing run + server_disconnected banks stashed once.
	_stage_playing_run(gs, "c3hud-disc-run")
	var cur_before: int = int(data.get("currency", 0))
	if nm.has_signal("server_disconnected"):
		nm.get("server_disconnected").emit()
	_check(int(data.get("currency", 0)) == cur_before + 790
			and str(gs.get("state")) == "failed" and bool(mc.get("_payout_applied")),
		"C3-02 client server_disconnected settles capture once (+790, failed)",
		"C3-02 disconnect settle delta=%d state=%s applied=%s" % [
			int(data.get("currency", 0)) - cur_before, str(gs.get("state")),
			str(mc.get("_payout_applied"))])
	if nm.has_signal("server_disconnected"):
		nm.get("server_disconnected").emit()
	_check(int(data.get("currency", 0)) == cur_before + 790,
		"C3-02 second disconnect signal banks nothing (settle-once)",
		"C3-02 disconnect double-banked (delta=%d)" % (int(data.get("currency", 0)) - cur_before))
	# connection_failed pre-run: no bank.
	gs.set("state", "menu")
	var cur_pre: int = int(data.get("currency", 0))
	nm.get("connection_failed").emit()
	_check(int(data.get("currency", 0)) == cur_pre,
		"C3-02 connection_failed before a run banks nothing",
		"C3-02 connection_failed banked pre-run (delta=%d)" % (int(data.get("currency", 0)) - cur_pre))
	# Host peer-disconnect pin: despawn-only, never settles the local run.
	_stage_playing_run(gs, "c3hud-hostpeer-run")
	mc.set("_payout_applied", false)
	nm.call("_on_peer_disconnected_despawn", 2)
	_check(int(data.get("currency", 0)) == cur_pre and str(gs.get("state")) == "playing",
		"C3-02 host peer-disconnect despawn-only (no local settle)",
		"C3-02 host peer-disconnect settled locally (delta=%d state=%s)" % [
			int(data.get("currency", 0)) - cur_pre, str(gs.get("state"))])
	mc.free()

	# ------------------------------------------------------------ C3-04 FTUE predicate
	# Fresh-save default assumption pin (C3-04): struct zero-default ==
	# Unstarted (ETATSavedFtueState 0). The CDO/initial-save default was not
	# dumped; the port confirms _defaults() seeds 0, so a fresh profile
	# takes the Unstarted branch below.
	var defaults_v: Variant = ss.call("_defaults")
	_check(defaults_v is Dictionary and int((defaults_v as Dictionary).get("ftue_state", -1)) == 0,
		"C3-04 fresh-save default ftue_state == 0 (Unstarted zero-default assumption)",
		"C3-04 _defaults() ftue_state=%s" % str((defaults_v as Dictionary).get("ftue_state", "<missing>") if defaults_v is Dictionary else "<not dict>"))
	_check(ss.has_method("get_ftue_state") and ss.has_method("set_ftue_state"),
		"C3-04 SaveSystem mirrors Set/GetFtueState API",
		"C3-04 SaveSystem lacks get/set_ftue_state")
	if ss.has_method("set_ftue_state") and ss.has_method("get_ftue_state"):
		ss.call("set_ftue_state", 2)
		_check(int(ss.call("get_ftue_state")) == 2 and int(data.get("ftue_state", -1)) == 2,
			"C3-04 set/get ftue_state round-trips Complete=2",
			"C3-04 ftue_state round-trip broken (get=%s data=%s)" % [
				str(ss.call("get_ftue_state")), str(data.get("ftue_state", "<missing>"))])
		data["ftue_state"] = 7
		_check(int(ss.call("get_ftue_state")) == 2,
			"C3-04 get_ftue_state clamps out-of-range stored values",
			"C3-04 get_ftue_state returned unclamped %s" % str(ss.call("get_ftue_state")))
		data.erase("ftue_state")
		_check(int(ss.call("get_ftue_state")) == 0,
			"C3-04 missing ftue_state reads Unstarted=0",
			"C3-04 missing ftue_state read %s" % str(ss.call("get_ftue_state")))
	# Built-menu predicate legs (shipped flags both False).
	var _hcm0: GDScript = load(MENU_SCRIPT) as GDScript
	if _hcm0 != null:
		_hcm0.set("skip_stage_for_test", true)
	var menu: Control = (load(MENU_SCRIPT) as GDScript).new() as Control
	get_root().add_child(menu)
	await _wait(5)
	var menu_v: Node = menu.get("_menu_v") as Node
	var play_btn: Button = null
	var tut_btn: Button = null
	if menu_v != null:
		for c: Node in menu_v.get_children():
			if c is Button:
				var b: Button = c as Button
				if b.text == "PLAY":
					play_btn = b
				elif b.text.contains("TUTORIAL"):
					tut_btn = b
	_check(play_btn != null and tut_btn != null,
		"C3-04 built menu exposes PLAY and PLAY TUTORIAL rows",
		"C3-04 menu rows missing (play=%s tut=%s)" % [play_btn != null, tut_btn != null])
	if play_btn != null and tut_btn != null and menu_v != null:
		_check(tut_btn.get_index() < play_btn.get_index(),
			"C3-04 tutorial row occupies the authored FIRST slot (before Play)",
			"C3-04 tutorial slot after Play (tut idx=%d play idx=%d)" % [
				tut_btn.get_index(), play_btn.get_index()])
		_check(menu.has_method("_update_play_button_visibility"),
			"C3-04 main_menu has _update_play_button_visibility predicate",
			"C3-04 main_menu lacks the decoded predicate")
		var prog: RefCounted = ProgressionScript.new()
		var flag_tut_after: bool = bool(prog.call("show_tutorial_map_after_complete")) \
			if prog.has_method("show_tutorial_map_after_complete") else false
		_check(prog.has_method("show_tutorial_map_after_complete")
				and prog.has_method("show_normal_play_if_tutorial_unstarted"),
			"C3-04 Progression exposes both shipped settings flags",
			"C3-04 Progression lacks the FTUE settings-flag getters")
		var flag_normal_unstarted: bool = bool(prog.call("show_normal_play_if_tutorial_unstarted")) \
			if prog.has_method("show_normal_play_if_tutorial_unstarted") else false
		for st: int in [0, 1, 2]:
			data["ftue_state"] = st
			if menu.has_method("_update_play_button_visibility"):
				menu.call("_update_play_button_visibility")
			var want_tut: bool = (st == 0) or flag_tut_after
			var want_play: bool = (st != 0) or flag_normal_unstarted
			_check(tut_btn.visible == want_tut and play_btn.visible == want_play,
				"C3-04 state %d -> tutorial visible=%s play visible=%s (shipped flags)" % [st, want_tut, want_play],
				"C3-04 state %d -> tutorial=%s play=%s (want %s/%s)" % [
					st, tut_btn.visible, play_btn.visible, want_tut, want_play])
		# Flags-true truth table via the pure apply helper.
		_check(menu.has_method("_apply_play_button_visibility"),
			"C3-04 main_menu has _apply_play_button_visibility helper",
			"C3-04 main_menu lacks _apply_play_button_visibility")
		if menu.has_method("_apply_play_button_visibility"):
			menu.call("_apply_play_button_visibility", 0, true, false)
			_check(tut_btn.visible and not play_btn.visible,
				"C3-04 state0 + ShowTutorialMapAfterComplete -> tutorial only",
				"C3-04 flags leg state0 tutAfter wrong (tut=%s play=%s)" % [tut_btn.visible, play_btn.visible])
			menu.call("_apply_play_button_visibility", 0, false, true)
			_check(tut_btn.visible and play_btn.visible,
				"C3-04 state0 + ShowNormalPlayIfTutorialUnstarted -> both visible",
				"C3-04 flags leg state0 normal wrong (tut=%s play=%s)" % [tut_btn.visible, play_btn.visible])
			menu.call("_apply_play_button_visibility", 2, true, false)
			_check(tut_btn.visible and play_btn.visible,
				"C3-04 state2 + ShowTutorialMapAfterComplete -> both visible",
				"C3-04 flags leg state2 tutAfter wrong (tut=%s play=%s)" % [tut_btn.visible, play_btn.visible])
			menu.call("_apply_play_button_visibility", 1, false, false)
			_check(not tut_btn.visible and play_btn.visible,
				"C3-04 state1 shipped flags -> play only",
				"C3-04 flags leg state1 wrong (tut=%s play=%s)" % [tut_btn.visible, play_btn.visible])
		# Invalid-save early-return: neither row touched (bytecode [2]).
		play_btn.visible = true
		tut_btn.visible = false
		data["ftue_state"] = 0
		ss.set("_load_failed", true)
		if menu.has_method("_update_play_button_visibility"):
			menu.call("_update_play_button_visibility")
		ss.set("_load_failed", false)
		_check(play_btn.visible == true and tut_btn.visible == false,
			"C3-04 invalid save leaves both visibilities untouched",
			"C3-04 invalid save touched rows (play=%s tut=%s)" % [play_btn.visible, tut_btn.visible])
	menu.queue_free()
	await _wait(3)

	# ------------------------------------------------------------ C3-02 quit legs (LAST, sync)
	# _quit_to_desktop settles synchronously then requests tree quit; every
	# assert below runs in the same synchronous block (ticket sketch).
	_check(hud.has_method("_quit_to_desktop"),
		"C3-02 HUD has _quit_to_desktop (settle+disconnect+quit)",
		"C3-02 HUD lacks _quit_to_desktop")
	hud.call("_set_paused", true)
	var quit_btn: Button = _find_button(hud, "QUIT")
	_check(quit_btn != null,
		"C3-02 pause menu exposes the Quit To Desktop button", "C3-02 quit button not found")
	# WM_CLOSE leg first (re-stageable), quit-button leg last.
	_stage_playing_run(gs, "c3hud-wmclose-run")
	hud.set("_payout_applied", false)
	var cur_wm: int = int(data.get("currency", 0))
	hud.call("_notification", Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check(int(data.get("currency", 0)) == cur_wm + 790
			and str(gs.get("phase")) == "resolved",
		"C3-02 WM_CLOSE settles capture synchronously (+790, resolved)",
		"C3-02 WM_CLOSE delta=%d phase=%s" % [int(data.get("currency", 0)) - cur_wm, str(gs.get("phase"))])
	# Quit-button leg.
	_stage_playing_run(gs, "c3hud-quitbtn-run")
	hud.set("_payout_applied", false)
	var cur_q: int = int(data.get("currency", 0))
	if quit_btn != null:
		quit_btn.pressed.emit()
	_check(int(data.get("currency", 0)) == cur_q + 790
			and str(gs.get("phase")) == "resolved",
		"C3-02 Quit To Desktop settles capture synchronously (+790, resolved)",
		"C3-02 quit button delta=%d phase=%s" % [int(data.get("currency", 0)) - cur_q, str(gs.get("phase"))])
	var res2: Dictionary = hud.call("_settle_run_for_exit") as Dictionary
	_check(not bool(res2.get("applied", true)) and int(data.get("currency", 0)) == cur_q + 790,
		"C3-02 re-settle after quit banks 0 (exactly-once)",
		"C3-02 re-settle double-banked (%s)" % str(res2))
	# Hub-at-quit guard: order <=1 writes no last_match / banks nothing.
	var last_before_hub: Variant = (data.get("last_match") as Dictionary).duplicate(true)
	gs.set("active_contract_order", 1)
	gs.set("state", "playing")
	hud.set("_payout_applied", false)
	var cur_hub: int = int(data.get("currency", 0))
	hud.call("_settle_run_for_exit")
	_check(int(data.get("currency", 0)) == cur_hub
			and (data.get("last_match") as Dictionary) == (last_before_hub as Dictionary),
		"C3-02 hub settle (order<=1) banks nothing and writes no last_match",
		"C3-02 hub settle moved currency delta=%d" % (int(data.get("currency", 0)) - cur_hub))
	# Restore the live save (bank_payout writes are real; undo them).
	ss.set("data", save_backup)
	ss.call("write_save")
	gs.set("state", str(gs_snap["state"]))
	gs.set("active_contract_order", int(gs_snap["active_contract_order"]))
	gs.set("active_map_id", str(gs_snap["active_map_id"]))
	gs.set("active_mission_id", str(gs_snap["active_mission_id"]))
	gs.set("difficulty", int(gs_snap["difficulty"]))
	gs.set("stashed_loot_value", int(gs_snap["stashed_loot_value"]))
	gs.set("loot_value", int(gs_snap["loot_value"]))
	gs.set("carried_tracking_active", bool(gs_snap["carried_tracking_active"]))
	gs.set("loot_run_id", str(gs_snap["loot_run_id"]))
	gs.set("claimed_payout_match_id", str(gs_snap["claimed_payout_match_id"]))
	hud.queue_free()
	print("CYCLE3_HUD_CLUSTER ", "PASS" if fails == 0 else "FAIL", " fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
