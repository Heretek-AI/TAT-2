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
	var sv_pos_v: Variant = gs.get("knockout_positions")
	var sv_ko_positions: Array = (sv_pos_v as Array).duplicate() if sv_pos_v is Array else []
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
		"record_knockout returned %d (knockout_count=%s)" % [
			ko_count,
			str(gs.get("knockout_count")),
		])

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
		{
			"id": "vault_main",
			"label": "Steal the Warburg Effigy",
			"current": 1,
			"target": 1,
			"done": true,
		},
		{
			"id": "cleanout_loot",
			"label": "Steal loot",
			"current": 0,
			"target": 4000,
			"done": false,
		},
	], 4000)
	var value_before: int = int(gs.get("loot_value"))
	# Carried entries are written by LootInventory.carry (GameState.add_loot
	# only moves the counters/objectives), so stage both halves like the live
	# pickup flow does. The bag is Array[Dictionary]: the fixture must be
	# typed or set() refuses the assignment.
	var bag: Array[Dictionary] = [
		{
			"name": "Hippo Statue",
			"display_name": "Hippo Statue",
			"value": 100,
			"tier": "major",
			"slot_cost": 3,
			"is_quest_item": false,
			"is_large_carry": false,
			"loot_tag": "",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "",
		},
		{
			"name": "Warburg Effigy",
			"display_name": "Warburg Effigy",
			"value": 2500,
			"tier": "quest",
			"slot_cost": 1,
			"is_quest_item": true,
			"is_large_carry": false,
			"loot_tag": "Loot.Quest.Effigy",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "vault_main",
		},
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
	# Sprint Wave-3 W2 (audit 07 #14): carried counter gives back the drop;
	# gross Original (gross_ever_collected) is NEVER shrunk by a KO.
	_check((gs.get("carried_loot") as Array).is_empty() and int(gs.get("loot_value")) == value_before,
		"bag empties and the haul value gives back the dropped £2600",
		"carried=%d loot_value=%d (was %d)" % [
			(gs.get("carried_loot") as Array).size(),
			int(gs.get("loot_value")),
			value_before,
		])
	_check(int(gs.get("gross_ever_collected")) == 2600,
		"W2 gross Original survives KO drop (KF100->KF101 no double-shrink)",
		"gross=%d (want 2600)" % int(gs.get("gross_ever_collected")))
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
		"cleanout_loot stale: %s (want current=%d)" % [
			str(gs.get("mission_objectives")),
			mini(value_before, 4000),
		])
	var empty_result: Dictionary = gs.call("drop_carried_loot_for_knockout") as Dictionary
	_check((empty_result.get("dropped", [null]) as Array).is_empty() and not bool(empty_result.get("reverted", true)),
		"dropping with an empty bag is a no-op",
		"empty drop returned %s" % str(empty_result))

	# --- 4. HUD: skull, respawn copy, prompts ---------------------------------
	var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
	_check(hud_script != null, "hud.gd loads", "hud.gd failed to load")
	# H-C05.2 / D11: GameState already records KO deaths; a HUD built now
	# paints one compass skull POI per death site (BP_KOIndicator), not a
	# `☠ xN` counter. Proof for retiring xN: GOALS.md G6 — shipped per-KO
	# compass BP_KOIndicator skull POI markers at the death site with
	# distance labels stacking across deaths; the port counter is invented.
	gs.set("knockout_count", 0)
	(gs.get("knockout_positions") as Array).clear()
	gs.call("record_knockout", Vector3(3, 0, -4))
	gs.call("record_knockout", Vector3(-4, 0, -3))
	var hud: CanvasLayer = hud_script.new() as CanvasLayer
	root.add_child(hud)
	await process_frame
	await process_frame
	_check(str(hud.call("knockout_skull_text")) == "",
		"HUD build retires the ☠ xN counter (D11, BP_KOIndicator per-KO POIs)",
		"counter text=%s" % str(hud.call("knockout_skull_text")))
	var poi_player := Node3D.new()
	root.add_child(poi_player)
	await process_frame
	hud.call("_update_compass_pois", poi_player)
	await process_frame
	var poi_texts: PackedStringArray = hud.call("knockout_poi_texts") as PackedStringArray
	_check(poi_texts.size() == 2 and poi_texts[0].find("☠") >= 0 and poi_texts[0].find("5m") >= 0,
		"compass paints one labelled skull POI per death (☠ 5m x2)",
		"poi_texts=%s" % str(poi_texts))
	poi_player.queue_free()
	gs.set("knockout_count", 1)
	hud.call("set_knockout_count", 1)
	_check(not bool(hud.get("skull_lbl").visible) and str(hud.call("knockout_skull_text")) == "",
		"counter label stays hidden after the first KO (D11)",
		"skull text=%s visible=%s" % [
			str(hud.call("knockout_skull_text")),
			str(hud.get("skull_lbl").visible),
		])
	hud.call("set_knockout_count", 2)
	_check(str(hud.call("knockout_skull_text")) == "",
		"counter stays retired at two KOs (POIs carry the count)",
		"skull text=%s" % str(hud.call("knockout_skull_text")))
	# H-C05.3: U+2620 is not in the shipping Latin faces; the label must carry
	# an explicit font override and a box wide enough for `☠ x12`.
	var skull_label: Label = hud.get("skull_lbl") as Label
	var skull_font: Font = skull_label.get_theme_font("font") if skull_label.has_theme_font_override("font") else null
	_check(skull_label.has_theme_font_override("font") and skull_font != null,
		"skull label carries an explicit font override (H-C05.3)",
		"skull font override missing: has=%s font=%s" % [
			str(skull_label.has_theme_font_override("font")),
			str(skull_font),
		])
	var glyph_ok: bool = skull_font != null and skull_font.has_char(0x2620)
	print("SKULL_FONT_GLYPH_U2620: present=%s font=%s" % [str(glyph_ok), str(skull_font)])
	var widest: float = 0.0
	if skull_font != null:
		widest = skull_font.get_string_size("☠ x12", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_check(skull_label.custom_minimum_size.x >= 72.0 and widest <= skull_label.custom_minimum_size.x,
		"skull box fits the widest row (☠ x12, width=%.1f <= %.1f)" % [
			widest,
			skull_label.custom_minimum_size.x,
		],
		"skull box too narrow: text=%.1f box=%.1f" % [widest, skull_label.custom_minimum_size.x])
	# H-M21 (KF053-KF055): the 10->5 s bleed-out is unlabelled; the readout
	# shows 0:04..0:00 only once the respawn window is open.
	hud.call("set_downed_display", true, 9.7)
	_check(bool(hud.get("downed_lbl").visible) == false,
		"10->5 s bleed-out hides the respawn readout (no frozen 0:04, KF053-KF055)",
		"downed text=%s visible=%s during bleed-out" % [
			str(hud.get("downed_lbl").text),
			str(hud.get("downed_lbl").visible),
		])
	hud.call("set_downed_display", true, 5.0)
	_check(bool(hud.get("downed_lbl").visible) and str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:04",
		"respawn window opens at 0:04 (KF053-KF055)",
		"downed text=%s visible=%s at 5.0 s" % [
			str(hud.get("downed_lbl").text),
			str(hud.get("downed_lbl").visible),
		])
	hud.call("set_downed_display", true, 4.0)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:04",
		"0:04 holds through the 5->4 s second",
		"downed text=%s at 4.0 s" % str(hud.get("downed_lbl").text))
	hud.call("set_downed_display", true, 3.0)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:03",
		"countdown ticks 0:03 mid-window",
		"downed text=%s" % str(hud.get("downed_lbl").text))
	hud.call("set_downed_display", true, 1.0)
	hud.call("set_downed_display", true, 0.0)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:00",
		"countdown reaches 0:00 (KF055)",
		"downed text=%s at 0.0 s" % str(hud.get("downed_lbl").text))
	# Process-level: `_process` used to pass `not _respawn_open`, hiding the
	# readout exactly when Steam shows 0:04..0:00. Drive the split helper.
	var downed_stub := DownedStub.new()
	root.add_child(downed_stub)
	hud.call("set_respawn_prompt", true, false)
	downed_stub.remaining = 5.0
	hud.call("_update_downed_readout", downed_stub)
	_check(bool(hud.get("downed_lbl").visible) and str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:04",
		"process-level readout stays visible while the respawn prompt is open (H-M21)",
		"process readout text=%s visible=%s" % [
			str(hud.get("downed_lbl").text),
			str(hud.get("downed_lbl").visible),
		])
	downed_stub.remaining = 3.0
	hud.call("_update_downed_readout", downed_stub)
	_check(str(hud.get("downed_lbl").text) == "Time Until Respawn: 0:03",
		"process-level countdown ticks with downed_remaining",
		"process readout text=%s" % str(hud.get("downed_lbl").text))
	downed_stub.is_downed = false
	hud.call("_update_downed_readout", downed_stub)
	_check(bool(hud.get("downed_lbl").visible) == false,
		"process-level readout hides when the player is no longer downed",
		"readout still visible after revive")
	hud.call("set_respawn_prompt", false, false)
	root.remove_child(downed_stub)
	downed_stub.free()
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
		"open prompt reports the window open (readout shows 0:04..0:00 with it)",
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
	# H-C05.4: a full KO payload (1 KO + 12 dropped + 1 revert = 14 rows) must
	# not evict the KO row or the first dropped rows from MAX_VISIBLE=4.
	var flood: UIToast = toast_script.new() as UIToast
	root.add_child(flood)
	await process_frame
	var ko_line: String = "%s was knocked out by the guards" % player_name
	flood.call("show_text", ko_line, "", true)
	for drop_i: int in range(12):
		flood.call("show_text", "%s dropped the Relic %d!" % [player_name, drop_i], "", true)
	flood.call("show_text", "Quest objective is no longer complete.", "", true)
	var flood_live: Array = flood.call("toast_texts") as Array
	var flood_all: Array = flood.call("all_texts") as Array
	var flood_queued: int = int(flood.call("queued_count"))
	_check(flood_live.size() == int(flood.MAX_VISIBLE) and flood_live.has(ko_line) \
		and flood_live.has("%s dropped the Relic 0!" % player_name),
		"KO + first dropped row stay visible when a 14-row payload floods the stack (H-C05.4)",
		"live=%d first=%s queue=%d" % [flood_live.size(), str(flood_live), flood_queued])
	_check(flood_all.size() == 14 and flood_queued == 14 - int(flood.MAX_VISIBLE),
		"queued rows preserve the rest of the KO payload instead of freeing it",
		"all=%d queued=%d" % [flood_all.size(), flood_queued])
	root.remove_child(flood)
	flood.free()
	# H-C05.1: show_result must clear a prompt that was open when the run
	# resolved, or the hold/block labels paint over PostMatchPanel.
	hud.call("set_respawn_prompt", true, true)
	hud.call("show_result", false, 0, { "timed_out": true, "timeout_reason": "TIME EXPIRED" })
	_check(bool(hud.call("is_respawn_window_open")) == false \
		and bool(hud.get("respawn_lbl").visible) == false \
		and bool(hud.get("respawn_block_lbl").visible) == false,
		"show_result clears the respawn prompt and block line over PostMatch (H-C05.1)",
		"window=%s label=%s block=%s" % [
			str(hud.call("is_respawn_window_open")),
			str(hud.get("respawn_lbl").visible),
			str(hud.get("respawn_block_lbl").visible),
		])
	hud.call("set_respawn_prompt", false, false)

	# --- 5. Mission controller: KO keeps the run, respawn revives ------------
	var mission_script: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(
		mission_script != null,
		"mission_controller.gd loads",
		"mission_controller.gd failed to load",
	)
	var mission: Node = mission_script.new()
	mission.set("respawn_block_override", 0)
	mission.call("set_test_spawn_pos", Vector3(1.0, 2.0, 3.0), 1.5)
	gs.set("state", "playing")
	var bag5: Array[Dictionary] = [
		{
			"name": "Chalice",
			"display_name": "Chalice",
			"value": 400,
			"tier": "major",
			"slot_cost": 3,
			"is_quest_item": false,
			"is_large_carry": false,
			"loot_tag": "",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "",
		},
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
	# H-M21: the KO gloat belongs to the 5 s arming, not the 0 s downed signal.
	mission.set("knockout_gloat_attempts", 0)
	mission.call("_on_player_downed_started", 10.0)
	_check(int(mission.get("knockout_gloat_attempts")) == 0,
		"downed start does not voice the gloat at 0 s (H-M21)",
		"gloat attempts=%d at downed start" % int(mission.get("knockout_gloat_attempts")))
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
	_check(int(mission.get("knockout_gloat_attempts")) == 1,
		"gloat voices once when the 5 s respawn loop arms (H-M21)",
		"gloat attempts=%d after arming" % int(mission.get("knockout_gloat_attempts")))
	mission.call("_on_player_downed")
	_check(int(mission.get("knockout_gloat_attempts")) == 1,
		"the later 0 s downed signal does not double-fire the gloat",
		"gloat attempts=%d after downed" % int(mission.get("knockout_gloat_attempts")))
	mission.set("respawn_block_override", 0)
	mission.call("try_respawn")
	_check(int(mission.get("knockout_gloat_attempts")) == 1,
		"respawn does not replay the gloat",
		"gloat attempts=%d after respawn" % int(mission.get("knockout_gloat_attempts")))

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
		{
			"name": "Relic",
			"display_name": "Relic",
			"value": 500,
			"tier": "major",
			"slot_cost": 3,
			"is_quest_item": false,
			"is_large_carry": true,
			"loot_tag": "",
			"mesh_path": "",
			"carry_mesh_path": "",
			"objective_id": "",
		},
	]
	mission.call("_spawn_dropped_loot", big, Vector3.ZERO)
	var kept_flag: bool = false
	for c: Node in mission.get_children():
		if c is Area3D and c.has_meta("knockout_drop") and bool(c.get("is_large_carry")) == true:
			kept_flag = true
			c.queue_free()
	_check(kept_flag, "dropped large-carry keeps its carry flag for recovery",
		"is_large_carry lost on the KO world actor")
	# --- 8. Run resolution clears a pending respawn window (H-C05.1) --------
	mission.set("hud", hud)
	gs.set("state", "playing")
	mission.set("_respawn_pending", true)
	mission.set("_respawn_hold_t", 0.7)
	mission.set("_respawn_delay_t", 2.0)
	hud.call("set_respawn_prompt", true, true)
	mission.call("_finish_run", "timeout", "TIME EXPIRED")
	_check(bool(mission.get("_respawn_pending")) == false \
		and is_zero_approx(float(mission.get("_respawn_hold_t"))) \
		and float(mission.get("_respawn_delay_t")) < 0.0 \
		and bool(hud.call("is_respawn_window_open")) == false \
		and bool(hud.get("respawn_lbl").visible) == false \
		and bool(hud.get("respawn_block_lbl").visible) == false,
		"_finish_run clears pending/hold/delay and the HUD prompt (H-C05.1)",
		"pending=%s hold=%s delay=%s window=%s label=%s block=%s" % [
			str(mission.get("_respawn_pending")), str(mission.get("_respawn_hold_t")),
			str(mission.get("_respawn_delay_t")), str(hud.call("is_respawn_window_open")),
			str(hud.get("respawn_lbl").visible), str(hud.get("respawn_block_lbl").visible)])
	root.remove_child(mission)
	mission.free()

	# --- 9. _exit_tree releases carried_loot_changed / vault_opened ----------
	var cb_carried: Callable = Callable(hud, "_on_carried_loot_changed")
	var cb_vault: Callable = Callable(hud, "_on_vault_opened")
	var has_vault_signal: bool = gs.has_signal("vault_opened")
	_check(gs.is_connected("carried_loot_changed", cb_carried) \
		and (not has_vault_signal or gs.is_connected("vault_opened", cb_vault)),
		"HUD connects carried_loot_changed (and vault_opened when present)",
		"carried=%s vault=%s" % [
			str(gs.is_connected("carried_loot_changed", cb_carried)),
			str(has_vault_signal and gs.is_connected("vault_opened", cb_vault)),
		])
	hud.call("_exit_tree")
	_check(not gs.is_connected("carried_loot_changed", cb_carried) \
		and (not has_vault_signal or not gs.is_connected("vault_opened", cb_vault)),
		"_exit_tree disconnects carried_loot_changed and vault_opened (H-C05.2)",
		"carried=%s vault=%s" % [
			str(gs.is_connected("carried_loot_changed", cb_carried)),
			str(has_vault_signal and gs.is_connected("vault_opened", cb_vault)),
		])

	hud.queue_free()
	var am: Node = root.get_node_or_null("AudioManager")
	if am != null and am.has_method("cleanup_on_exit"):
		am.call("cleanup_on_exit")
	for _f: int in range(4):
		await process_frame
	ArtNouveauTheme.cleanup_static_caches()
	# Restore live run state.
	gs.set("knockout_count", sv_knockouts)
	if gs.get("knockout_positions") is Array:
		(gs.get("knockout_positions") as Array).clear()
		for sv_pos_v2: Variant in sv_ko_positions:
			(gs.get("knockout_positions") as Array).append(sv_pos_v2)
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


## Minimal safe-room presence probe: only the authored alert snapshot matters.
class MockGuard extends Node3D:
	var alert_state: String = "COMBAT"

	func get_alert_state() -> Dictionary:
		return { "state": alert_state }


## H-M21 process-level stub: the HUD readout reads `is_downed` and calls
## `downed_remaining()`, nothing else.
class DownedStub extends Node:
	var is_downed: bool = true
	var remaining: float = 5.0

	func downed_remaining() -> float:
		return remaining
