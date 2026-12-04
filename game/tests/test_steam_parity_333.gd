extends SceneTree
## Steam full-mission parity #333 (SF-01): knockout/respawn loop.
##
## Steam truth (`clip_20261203_steam_full` S18/S22/S37, KF053-KF056, KF067-KF070,
## KF099-KF101): a KO never ends the mission. It toasts
## `<Player> was knocked out by the guards` + `Time Until Respawn: 0:04..0:00`,
## opens `[X] [HOLD] RESPAWN` at the safe room (blocked with
## `An enemy exists within the safe room, wait for them to disperse` while an
## enemy is inside), adds a skull beside the compass, and drops all carried
## loot into the world (`<Player> dropped the <Item>!` +
## `Quest objective is no longer complete.`) for later recovery.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_steam_parity_333.gd

const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const TOAST_SCRIPT := "res://src/ui/ui_toast.gd"


## Minimal safe-room presence probe: only the authored alert snapshot matters.
class MockGuard extends Node3D:
	var alert_state: String = "COMBAT"

	func get_alert_state() -> Dictionary:
		return {"state": alert_state}

var fails: int = 0
var checks: int = 0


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
	var root: Window = get_root()
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		_check(false, "GameState autoload present", "GameState autoload missing")
		_finish()
		return
	# Snapshot live run state; every mutation below is restored before exit.
	var sv_knockouts: int = int(gs.get("knockout_count"))
	var sv_carried: Array = (gs.get("carried_loot") as Array).duplicate(true)
	var sv_value: int = int(gs.get("loot_value"))
	var sv_collected: int = int(gs.get("loot_collected"))
	var sv_quest: bool = bool(gs.get("quest_item_acquired"))
	var sv_objectives: Array = (gs.get("mission_objectives") as Array).duplicate(true)
	var sv_state: String = str(gs.get("state"))
	var sv_tracking: bool = bool(gs.get("carried_tracking_active"))

	# --- 1. Skull counter starts at zero and records one KO ------------------
	gs.set("knockout_count", 0)
	var toast_script: GDScript = load(TOAST_SCRIPT) as GDScript
	_check(toast_script != null, "ui_toast.gd loads", "ui_toast.gd failed to load")
	var ko_count: int = int(gs.call("record_knockout"))
	_check(ko_count == 1 and int(gs.get("knockout_count")) == 1,
		"record_knockout increments the skull counter to 1",
		"record_knockout returned %d (knockout_count=%s)" % [ko_count, str(gs.get("knockout_count"))])

	# --- 2. Steam KO toast copy ----------------------------------------------
	var player_name: String = str(gs.call("player_display_name"))
	_check(str(toast_script.call("knocked_out_text", player_name)) == "%s was knocked out by the guards" % player_name,
		"KO toast is verbatim Steam copy",
		"knocked_out_text mismatch: %s" % str(toast_script.call("knocked_out_text", player_name)))
	_check(str(toast_script.call("dropped_text", player_name, "Hippo Statue")) == "%s dropped the Hippo Statue!" % player_name,
		"drop toast is verbatim Steam copy",
		"dropped_text mismatch")
	_check(str(toast_script.call("objective_reverted_text")) == "Quest objective is no longer complete.",
		"objective revert line is verbatim Steam copy",
		"objective_reverted_text mismatch")
	_check(str(toast_script.call("respawned_text", player_name)) == "%s has respawned" % player_name,
		"respawned toast is verbatim Steam copy",
		"respawned_text mismatch")

	# --- 3. Loot drop + quest revert ------------------------------------------
	gs.call("set_mission_objectives", [
		{"id": "vault_main", "label": "Steal the Warburg Effigy", "current": 1, "target": 1, "done": true},
		{"id": "cleanout_loot", "label": "Steal loot", "current": 0, "target": 4000, "done": false},
	], 4000)
	var value_before: int = int(gs.get("loot_value"))
	# Carried entries are written by LootInventory.carry (GameState.add_loot
	# only moves the counters/objectives), so stage both halves like the live
	# pickup flow does. The bag is Array[Dictionary]: the fixture must be
	# typed or set() refuses the assignment.
	var bag: Array[Dictionary] = [
		{"name": "Hippo Statue", "display_name": "Hippo Statue", "value": 100, "tier": "major", "slot_cost": 3, "is_quest_item": false, "is_large_carry": false, "loot_tag": "", "mesh_path": "", "carry_mesh_path": "", "objective_id": ""},
		{"name": "Warburg Effigy", "display_name": "Warburg Effigy", "value": 2500, "tier": "quest", "slot_cost": 1, "is_quest_item": true, "is_large_carry": false, "loot_tag": "Loot.Quest.Effigy", "mesh_path": "", "carry_mesh_path": "", "objective_id": "vault_main"},
	]
	gs.set("carried_loot", bag)
	gs.call("notify_carried_loot_changed")
	gs.call("add_loot", 1, 100, false, "")
	gs.call("add_loot", 1, 2500, true, "vault_main")
	var carried_before: int = (gs.get("carried_loot") as Array).size()
	var result: Dictionary = gs.call("drop_carried_loot_for_knockout") as Dictionary
	var dropped: Array = result.get("dropped", [])
	_check(carried_before == 2 and dropped.size() == 2,
		"KO drops all carried loot (2 entries leave the bag)",
		"carried_before=%d dropped=%d" % [carried_before, dropped.size()])
	_check(bool(result.get("reverted", false)) == true,
		"drop reports the objective revert",
		"reverted=%s" % str(result.get("reverted", "missing")))
	_check((gs.get("carried_loot") as Array).is_empty() and int(gs.get("loot_value")) == value_before,
		"bag empties and the haul value gives back the dropped £2600",
		"carried=%d loot_value=%d (was %d)" % [(gs.get("carried_loot") as Array).size(), int(gs.get("loot_value")), value_before])
	_check(bool(gs.get("quest_item_acquired")) == false,
		"quest flag reverts so the Effigy can be re-collected",
		"quest_item_acquired stayed true after the drop")
	var reopened: bool = true
	for o_v: Variant in (gs.get("mission_objectives") as Array):
		if o_v is Dictionary and str((o_v as Dictionary).get("id", "")) == "vault_main":
			reopened = (o_v as Dictionary).get("done") != true and int((o_v as Dictionary).get("current", 1)) == 0
	_check(reopened, "vault objective re-opens (Quest objective is no longer complete.)",
		"vault_main did not revert: %s" % str(gs.get("mission_objectives")))
	# The Cleanout tracker follows the reduced haul (it counted the adds).
	var cleanout_ok: bool = false
	for o_v: Variant in (gs.get("mission_objectives") as Array):
		if o_v is Dictionary and str((o_v as Dictionary).get("id", "")) == "cleanout_loot":
			var want: int = mini(value_before, 4000)
			cleanout_ok = int((o_v as Dictionary).get("current", -1)) == want \
				and ((o_v as Dictionary).get("done") == true) == (value_before >= 4000)
	_check(cleanout_ok, "cleanout tracker follows the post-drop haul",
		"cleanout_loot stale: %s (want current=%d)" % [str(gs.get("mission_objectives")), mini(value_before, 4000)])
	var empty_result: Dictionary = gs.call("drop_carried_loot_for_knockout") as Dictionary
	_check((empty_result.get("dropped", [null]) as Array).is_empty() and not bool(empty_result.get("reverted", true)),
		"dropping with an empty bag is a no-op",
		"empty drop returned %s" % str(empty_result))

	# --- 4. HUD: skull, respawn copy, prompts ---------------------------------
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	_check(hud_script != null, "hud.gd loads", "hud.gd failed to load")
	var hud: CanvasLayer = hud_script.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame
	hud.call("set_knockout_count", 1)
	_check(bool(hud.get("skull_lbl").visible) and str(hud.call("knockout_skull_text")) == "☠",
		"skull appears beside the compass after the first KO",
		"skull text=%s visible=%s" % [str(hud.call("knockout_skull_text")), str(hud.get("skull_lbl").visible)])
	hud.call("set_knockout_count", 2)
	_check(str(hud.call("knockout_skull_text")) == "☠ x2",
		"second KO counts up (☠ x2)",
		"skull text=%s" % str(hud.call("knockout_skull_text")))
	hud.call("set_downed_display", true, 9.7)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:04",
		"10 s bleed-out caps at Steam 0:04",
		"downed text=%s" % str(hud.get("downed_lbl").text))
	hud.call("set_downed_display", true, 2.3)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:03",
		"countdown ticks 0:03 mid-window",
		"downed text=%s" % str(hud.get("downed_lbl").text))
	var sv_device: String = InputGlyphs.current_device()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	hud.call("set_respawn_prompt", true, false)
	_check(str(hud.call("respawn_prompt_text")) == "[F] [HOLD] RESPAWN",
		"KB hold prompt resolves interact binding ([F] [HOLD] RESPAWN)",
		"prompt=%s" % str(hud.call("respawn_prompt_text")))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	hud.call("set_respawn_prompt", true, false)
	_check(str(hud.call("respawn_prompt_text")) == "[X] [HOLD] RESPAWN",
		"pad hold prompt is verbatim Steam copy ([X] [HOLD] RESPAWN)",
		"prompt=%s" % str(hud.call("respawn_prompt_text")))
	InputGlyphs.set_device(sv_device)
	hud.call("set_respawn_prompt", true, true)
	_check(str(hud.call("respawn_prompt_text")).find("An enemy exists within the safe room, wait for them to disperse") >= 0,
		"blocked prompt carries the disperse line",
		"prompt=%s" % str(hud.call("respawn_prompt_text")))
	_check(bool(hud.call("is_respawn_window_open")) == true,
		"open prompt reports the window open (downed readout stays suppressed)",
		"is_respawn_window_open false while the prompt is visible")
	hud.call("set_respawn_prompt", false, false)
	_check(bool(hud.call("is_respawn_window_open")) == false,
		"closed prompt reports the window shut",
		"is_respawn_window_open stuck true")
	hud.call("set_downed_display", false, 0.0)
	# Stacked bridge: KO + drop lines queue on the authored stack instead of
	# overwriting each other on the single banner.
	_check(hud.has_method("show_stacked_toast"),
		"hud exposes the stacked-toast bridge",
		"hud has no show_stacked_toast")
	hud.call("show_stacked_toast", "Bridge line one", true)
	hud.call("show_stacked_toast", "Bridge line two", false)
	var stacked: Array = hud.get("_toast").call("toast_texts") as Array
	_check(stacked.has("Bridge line one") and stacked.has("Bridge line two"),
		"both stacked lines land on the toast stack",
		"stack=%s" % str(stacked))

	# --- 5. Mission controller: KO keeps the run, respawn revives ------------
	var mission_script: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(mission_script != null, "mission_controller.gd loads", "mission_controller.gd failed to load")
	var mission: Node = mission_script.new()
	mission.set("respawn_block_override", 0)
	mission.call("set_test_spawn_pos", Vector3(1.0, 2.0, 3.0), 1.5)
	gs.set("state", "playing")
	var bag5: Array[Dictionary] = [
		{"name": "Chalice", "display_name": "Chalice", "value": 400, "tier": "major", "slot_cost": 3, "is_quest_item": false, "is_large_carry": false, "loot_tag": "", "mesh_path": "", "carry_mesh_path": "", "objective_id": ""},
	]
	gs.set("carried_loot", bag5)
	gs.call("notify_carried_loot_changed")
	gs.call("add_loot", 1, 400, false, "")
	var ko: Dictionary = mission.call("debug_knockout_for_test") as Dictionary
	_check(int(ko.get("knockout_count", -1)) == 2 and (ko.get("dropped") as Array).size() == 1 and bool(ko.get("respawn_pending", false)),
		"KO records skull #2, drops the bag, opens the respawn window",
		"ko=%s" % str(ko))
	_check(str(gs.get("state")) == "playing",
		"KO never ends the run (no capture fail)",
		"state=%s after KO" % str(gs.get("state")))
	var lines: Array = []
	for line_v: Variant in (mission.get("_last_ko_toasts") as Array):
		lines.append(str(line_v))
	# Section 3 already re-opened the vault objective, so an ordinary-loot
	# drop toasts knocked-out + dropped only — no stale revert line.
	_check(lines.size() == 2 and str(lines[0]).ends_with("was knocked out by the guards") \
		and str(lines[1]).find("dropped the") >= 0,
		"KO toasts: knocked out + dropped, no revert without quest progress",
		"toasts=%s" % str(lines))
	_check(mission.call("is_respawn_blocked") == false,
		"safe room is clear with the override at 0",
		"is_respawn_blocked unexpectedly true")
	mission.set("respawn_block_override", 1)
	_check(mission.call("is_respawn_blocked") == true,
		"enemy inside the safe room blocks respawn",
		"is_respawn_blocked unexpectedly false")
	_check(mission.call("try_respawn") == false and bool(mission.get("_respawn_pending")) == true,
		"blocked hold keeps the window open",
		"try_respawn punched through the block")
	mission.set("respawn_block_override", 0)
	_check(mission.call("try_respawn") == true and bool(mission.get("_respawn_pending")) == false,
		"clear hold respawns at the safe room",
		"try_respawn failed on a clear room")

	# --- 6. Steam 5 s arming: prompt opens at 5 s remaining, not at zero -----
	mission.call("_on_player_downed_started", 10.0)
	_check(is_equal_approx(float(mission.get("_respawn_delay_t")), 5.0),
		"downed start arms the 5 s respawn window",
		"delay=%s" % str(mission.get("_respawn_delay_t")))
	mission.call("_tick_respawn_delay", 4.0)
	_check(bool(mission.get("_respawn_pending")) == false,
		"window stays shut during the first 5 s of bleed-out",
		"loop opened early")
	mission.call("_tick_respawn_delay", 1.0)
	_check(bool(mission.get("_respawn_pending")) == true,
		"hold prompt opens at 5 s remaining",
		"loop did not arm")
	mission.set("respawn_block_override", 0)
	mission.call("try_respawn")

	# --- 7. Live guard scan: KO'd guards never block; large-carry survives --
	root.add_child(mission)
	mission.set("respawn_block_override", -1)
	mission.call("set_test_spawn_pos", Vector3.ZERO)
	var hunter := MockGuard.new()
	hunter.alert_state = "COMBAT"
	hunter.position = Vector3.ZERO
	hunter.add_to_group("guards")
	root.add_child(hunter)
	mission.call("_enter_respawn_loop")
	_check(mission.call("is_respawn_blocked") == true,
		"hunting guard in the safe room blocks respawn",
		"live scan missed the hunter")
	hunter.alert_state = "KNOCKED_OUT"
	_check(mission.call("is_respawn_blocked") == false,
		"knocked-out guard does not block the safe room",
		"KO'd guard still counts as an enemy presence")
	root.remove_child(hunter)
	hunter.free()
	var plain := Node3D.new()
	plain.position = Vector3.ZERO
	plain.add_to_group("guards")
	root.add_child(plain)
	_check(mission.call("is_respawn_blocked") == true,
		"snapshot-less guard conservatively still blocks",
		"plain guard node ignored")
	root.remove_child(plain)
	plain.free()
	var big: Array[Dictionary] = [
		{"name": "Relic", "display_name": "Relic", "value": 500, "tier": "major", "slot_cost": 3, "is_quest_item": false, "is_large_carry": true, "loot_tag": "", "mesh_path": "", "carry_mesh_path": "", "objective_id": ""},
	]
	mission.call("_spawn_dropped_loot", big, Vector3.ZERO)
	var kept_flag: bool = false
	for c: Node in mission.get_children():
		if c is Area3D and c.has_meta("knockout_drop") and bool(c.get("is_large_carry")) == true:
			kept_flag = true
			c.queue_free()
	_check(kept_flag, "dropped large-carry keeps its carry flag for recovery",
		"is_large_carry lost on the KO world actor")
	root.remove_child(mission)
	mission.free()

	hud.queue_free()
	var am: Node = root.get_node_or_null("AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
	for _f: int in range(4):
		await process_frame
	ArtNouveauTheme.cleanup_static_caches()
	# Restore live run state.
	gs.set("knockout_count", sv_knockouts)
	gs.set("carried_loot", sv_carried)
	gs.set("loot_value", sv_value)
	gs.set("loot_collected", sv_collected)
	gs.set("quest_item_acquired", sv_quest)
	gs.set("mission_objectives", sv_objectives)
	gs.set("state", sv_state)
	gs.set("carried_tracking_active", sv_tracking)
	_finish()


func _finish() -> void:
	print("STEAM_PARITY_333_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)
