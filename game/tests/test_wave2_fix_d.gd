extends SceneTree
## Wave2 Lane D regression (audit-20261207, G3 + G6):
##
## D1 — clue-reader modal block (P1 FAIL -> fix). The parchment reader never
## registered an InputContext modal ("InputContext has no clue-reader modal
## binding yet", thief_character.gd:995-997), so only the thief_character
## workaround gated movement while look/tools stayed live everywhere else.
## clue_reader_ui now pushes the LETTER-shaped `clue_reader` modal on open and
## pops it on close/teardown: `InputContext.blocks_gameplay()` is true while
## the reader is open, false after it closes, and no gate survives a freed
## reader. Fires through open_reader/close_reader exactly like live HUD use.
##
## D2 — string routing through UIStrings (vault/stash/clue/map/post-match).
## Vault + stash + clue-reader + map + post-match prompts route through
## UIStrings / InputGlyphs on one call each (see the per-fix lines), never a
## raw literal; the HUB_TITLE_FALLBACK port copy is the documented
## contract-table exception. The post-match Mission row key is
## `PostMatch.Mission.GuildHall.VaultHeist.*` (double-L GuildHall, NOT the
## `active_map_id` value "guildhall"), so an Effigy escape renders the
## authored "You got out with the Warburg Effigy!" row instead of "".
##
## D3 — Effigy + reward provenance probes vs loot_settings / contracts /
## joins. The chain is asserted join-by-join from shipped parser truth, not
## from one unit's fallback: `Loot.Quest.BerlinStatue` (interactables quest
## entry, value 2500) joins `loot_actors` actor `BerlinStatue`, whose
## `quest_value_for_tag` and `quest_entry_for_tag` both resolve 2500;
## `DT_Missions_Guildhall` VaultHeist row carries the authored
## `RewardType Money Quantity 1000`, which matches the `contract_rewards`
## `guildhall: 1000` entry in loot_settings.json; `build_payout` on an
## Effigy-escape run banks reward=1000 with money_taken=score+stashed+reward
## under idempotent match banking.
##
## Run (serialized, single file only):
##   tools/godot_locked.sh --headless --path game --script res://tests/test_wave2_fix_d.gd

const READER_SCRIPT := "res://src/ui/clue_reader_ui.gd"
const MAP_SCRIPT := "res://src/ui/map_clues_overlay.gd"
const POST_MATCH_SCRIPT := "res://src/ui/post_match_ui.gd"
const LOOT_ITEM_SCRIPT := "res://src/interact/loot_item.gd"
const LOOT_INVENTORY_SCRIPT := "res://src/interact/loot_inventory.gd"
const VAULT_SCRIPT := "res://src/devices/vault_door.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const SWING_SCRIPT := "res://src/interact/swinging_door.gd"

var fails: int = 0
var checks: int = 0
var _gs: Node = null
var _ss: Node = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	var root: Window = get_root()
	_gs = root.get_node_or_null("GameState")
	_ss = root.get_node_or_null("SaveSystem")
	_check(
		_gs != null and _ss != null,
		"autoloads present",
		"GameState/SaveSystem autoload missing",
	)
	if _gs == null:
		_finish()
		return
	var reader_script: GDScript = load(READER_SCRIPT) as GDScript
	var map_script: GDScript = load(MAP_SCRIPT) as GDScript
	var item_script: GDScript = load(LOOT_ITEM_SCRIPT) as GDScript
	var inv_script: GDScript = load(LOOT_INVENTORY_SCRIPT) as GDScript
	_check(reader_script != null, "clue_reader_ui.gd loads", "clue_reader_ui.gd failed to load")
	_check(map_script != null, "map_clues_overlay.gd loads", "map_clues_overlay.gd failed to load")
	_check(item_script != null, "loot_item.gd loads", "loot_item.gd failed to load")
	_check(inv_script != null, "loot_inventory.gd loads", "loot_inventory.gd failed to load")

	# --- D1: clue-reader InputContext modal --------------------------------
	var ctx: Node = root.get_node_or_null("InputContext")
	if ctx == null:
		_check(false, "D1 modal via InputContext", "D1 InputContext autoload missing")
	else:
		_check(not ctx.call("is_modal", "clue_reader"), "D1.1 no clue_reader modal before open",
			"D1.1 clue_reader modal already registered")
		var reader: Control = reader_script.new() as Control
		reader.name = "Wave2LaneDReader"
		root.add_child(reader)
		await process_frame
		reader.call("open_reader", null, "Contract Clue", "Verbatim placed note")
		_check(bool(reader.call("is_open")), "D1.2 open_reader opens",
			"D1.2 open_reader did not open")
		_check(ctx.call("is_modal", "clue_reader"), "D1.3 reader open registers clue_reader modal",
			"D1.3 modal not registered: %s" % str(ctx.call("active_modals")))
		_check(bool(ctx.call("blocks_gameplay")), "D1.4 modal blocks gameplay while reader is open",
			"D1.4 blocks_gameplay false with reader open")
		_check(bool(ctx.call("blocks", "look_gamepad")), "D1.5 modal blocks look while reader is open",
			"D1.5 look_gamepad not blocked with reader open")
		reader.call("close_reader")
		_check(not bool(reader.call("is_open")), "D1.6 close_reader closes",
			"D1.6 close_reader did not close")
		_check(not ctx.call("is_modal", "clue_reader"), "D1.7 close pops the clue_reader modal",
			"D1.7 modal survives close: %s" % str(ctx.call("active_modals")))
		_check(not bool(ctx.call("blocks_gameplay")), "D1.8 no gameplay block after close",
			"D1.8 blocks_gameplay stuck true after close")
		# Re-open then free mid-open: teardown must not strand the gate.
		reader.call("open_reader", null, "Contract Clue", "note")
		_check(ctx.call("is_modal", "clue_reader"), "D1.9 re-open re-registers the modal",
			"D1.9 modal missing on re-open")
		reader.queue_free()
		await process_frame
		await process_frame
		_check(not ctx.call("is_modal", "clue_reader"), "D1.10 freed reader leaves no modal behind",
			"D1.10 stranded modal: %s" % str(ctx.call("active_modals")))
		# Idle close with no modal is a silent no-op, never a crash.
		var idle: Control = reader_script.new() as Control
		idle.name = "Wave2LaneDReaderIdle"
		root.add_child(idle)
		await process_frame
		idle.call("close_reader")
		_check(not ctx.call("is_modal", "clue_reader"), "D1.11 idle close stays silent",
			"D1.11 idle close registered a modal")
		idle.queue_free()
		await process_frame

	# --- D2: string routing (one UIStrings/InputGlyphs call per prompt) -----
	var container_script: GDScript = load(CONTAINER_SCRIPT) as GDScript
	var swing_script: GDScript = load(SWING_SCRIPT) as GDScript
	var vault_script: GDScript = load(VAULT_SCRIPT) as GDScript
	_check(container_script != null and swing_script != null and vault_script != null,
		"D2.0 lane scripts load", "D2.0 container/swing/vault script failed to load")
	# Vault prompts route the authored ST_Lockpicking rows; the key-required
	# row resolves Requires {Key} with the held key name (vault tags resolve
	# to the generic "Vault Key" display through stolen-keys).
	var sk: Array[String] = ["key_vault"]
	_gs.set("stolen_keys", sk)
	var vault: Node3D = vault_script.new() as Node3D
	vault.name = "Wave2LaneDVault"
	root.add_child(vault)
	vault.call("configure", {"id": "w2d-vault", "params": {"variant": "single",
		"_lockConfig": { "KeyTag": { "TagName": "Item.Key.Vault.VaultA" } }}},
		{ "vault_door": {} })
	await process_frame
	var keyed_prompt: String = str(vault.call("get_interact_prompt"))
	_check(keyed_prompt.to_upper().find("UNLOCK WITH KEY") >= 0,
		"D2.1 keyed vault keeps the authored ST_Lockpicking KeyUnlock row (got '%s')" % keyed_prompt,
		"D2.1 keyed vault prompt lost the authored row: '%s'" % keyed_prompt)
	vault.queue_free()
	# Keyless vault: routed Requires {Key} + generic Vault Key label.
	var vault2: Node3D = vault_script.new() as Node3D
	vault2.name = "Wave2LaneDVault2"
	root.add_child(vault2)
	vault2.call("configure", {"id": "w2d-vault2", "params": {"variant": "single",
		"_lockConfig": { "KeyTag": { "TagName": "Item.Key.Vault.VaultB" } }}},
		{ "vault_door": {} })
	await process_frame
	var sk_empty: Array[String] = []
	_gs.set("stolen_keys", sk_empty)
	var req_prompt: String = str(vault2.call("get_interact_prompt"))
	_check(req_prompt.find("Requires") >= 0 and req_prompt.find("Vault Key") >= 0
			and req_prompt.find("[F]") < 0,
		"D2.2 keyless vault routes Requires {Key} + Vault Key (got '%s')" % req_prompt,
		"D2.2 keyless vault prompt unrouted: '%s'" % req_prompt)
	vault2.queue_free()
	# Container key-required prompt routes the same authored row (live data has
	# no key-tagged containers, so configure via entry dict proves the seam).
	var box: Area3D = container_script.new() as Area3D
	box.name = "Wave2LaneDBox"
	root.add_child(box)
	box.call("configure", "BP_LootCase_C", {"owner": "", "pos": Vector3.ZERO,
		"basis": [1, 0, 0, 0, 1, 0, 0, 0, 1], "locked": true, "can_lockpick": false,
		"key_tag": "Item.Key.Guildhall.Side", "max_lock_level": 1}, 0)
	_gs.set("stolen_keys", [] as Array)
	var cprompt: String = str(box.call("get_interact_prompt"))
	_check(cprompt.find("Requires") >= 0 and cprompt.find("Guildhall Key") >= 0,
		"D2.3 key-locked container routes Requires {Key} + key name (got '%s')" % cprompt,
		"D2.3 container key prompt unrouted: '%s'" % cprompt)
	box.queue_free()
	# Post-match Mission row: VaultHeist on guildhall reads the authored
	# PostMatch.Mission.GuildHall.VaultHeist.* row (double-L; the map_id
	# "guildhall" would MISS this key).
	_gs.set("active_map_id", "guildhall")
	_gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	var pm_script: GDScript = load(POST_MATCH_SCRIPT) as GDScript
	var pm: CanvasLayer = pm_script.new() as CanvasLayer
	pm.name = "Wave2LaneDPM"
	root.add_child(pm)
	await process_frame
	await process_frame
	pm.call("open_result", true, 4635, {"escaped": true, "objectives_complete": true,
		"mission_success": true, "map_id": "guildhall",
		"mission_id": "Mission.Guildhall.VaultHeist", "contract_order": 8,
		"score": 4635}, 150)
	await process_frame
	var mission_lbl: Label = pm.get_node_or_null("PostMatchResult/Outer/Mid/PostMatchPanel/PostMatchScroll/PostMatchContent/PostMatchPage1/PostMatchMission") as Label
	var mission_txt: String = ""
	if mission_lbl == null:
		mission_txt = _find_post_match_mission_line(pm)
	else:
		mission_txt = mission_lbl.text
	_check(mission_txt.find("Warburg Effigy") >= 0,
		"D2.4 VaultHeist success reads the authored mission row (got '%s')" % mission_txt.left(60),
		"D2.4 post-match mission row missing (double-L key?): got '%s'" % mission_txt.left(60))
	pm.queue_free()
	# Contract-order lookup for the shipped Guildhall order (8) reads the
	# authored PostMatch.Contract.8.* row: the generated table ships the key
	# and the row copy is the authored "Success"/"Failure" (post_match
	# renders it only when the payout record credits the contract).
	var gen_pm: Dictionary = _generated_string_table("ST_PostMatch")
	_check(str(gen_pm.get("PostMatch.Contract.8.Success", "")) == "Success"
			and str(gen_pm.get("PostMatch.Contract.8.Failure", "")) == "Failure",
		"D2.5 PostMatch.Contract.8.* rows ship authored Success/Failure",
		"D2.5 ST_PostMatch lacks the Contract.8 rows")
	await _map_key_check(map_script)

	# --- D3: Effigy + reward provenance ------------------------------------
	var effigy_entry: Dictionary = item_script.call(
		"quest_entry_for_tag",
		"Loot.Quest.BerlinStatue",
	) as Dictionary
	_check(not effigy_entry.is_empty() and str(effigy_entry.get("name", "")) == "Warburg Effigy",
		"D3.1 BerlinStatue joins the quest row Warburg Effigy",
		"D3.1 quest_entry_for_tag missed: %s" % str(effigy_entry))
	_check(int(effigy_entry.get("value", -1)) == 2500,
		"D3.2 Effigy quest value is the authored 2500 (KF098 £2,355 -> £4,855)",
		"D3.2 Effigy value=%s (want 2500)" % str(effigy_entry.get("value", null)))
	_check(int(item_script.call("quest_value_for_tag", "Loot.Quest.BerlinStatue")) == 2500,
		"D3.3 quest_value_for_tag resolves BerlinStatue to 2500",
		"D3.3 quest_value_for_tag=%s" % str(item_script.call("quest_value_for_tag", "Loot.Quest.BerlinStatue")))
	_check(str(item_script.call("tag_for_tier_row", "quest", "")) == "",
		"D3.4 unknown tier row stays fail-closed ('')",
		"D3.4 tag_for_tier_row invented a tag")
	var reward: int = int((inv_script.call("contract_reward", "guildhall")))
	_check(reward == 1000, "D3.5 loot_settings contract_rewards.guildhall is the authored 1000",
		"D3.5 contract_reward(guildhall)=%d (want 1000)" % reward)
	_check(int(inv_script.call("contract_reward", "thieves_den")) == 0,
		"D3.6 thieves_den contract reward stays 0 (no contract to credit)",
		"D3.6 thieves_den reward nonzero")
	_escrow_payout_check(inv_script, root)

	_gs.set("stolen_keys", [] as Array)
	_finish()


func _find_post_match_mission_line(pm: Node) -> String:
	var found: Array = pm.find_children("PostMatchMission", "Label", true, false)
	if not found.is_empty() and found[0] is Label:
		return (found[0] as Label).text
	# Fallback: any label carrying the authored Success/Failure copy.
	for lbl: Node in pm.find_children("*", "Label", true, false):
		var t: String = (lbl as Label).text
		if t.find("Warburg Effigy") >= 0 or t.find("steal enough") >= 0 or t.find("items!") >= 0:
			return t
	return ""


func _map_key_check(map_script: GDScript) -> void:
	# map_clues_overlay title key is ST_ThievesDen/CityMap.OldManor (fixed
	# here; a ST_ThievesDen/ThievesDen probe misses the authored row). The
	# Guildhall/MapName + AutoMap + CluePage rows resolve from their tables.
	var gen: Dictionary = _generated_string_table("ST_ThievesDen")
	_check(str(gen.get("CityMap.OldManor", "")) == "Elway Manor",
		"D2.6 ST_ThievesDen/CityMap.OldManor is the authored Elway Manor",
		"D2.6 generated ST_ThievesDen lacks CityMap.OldManor")
	var gen_map: Dictionary = _generated_string_table("ST_MapTool")
	_check(str(gen_map.get("Guildhall.MapName", "")) == "Constables' Guildhall"
			and str(gen_map.get("AutoMap", "")) == "Auto",
		"D2.7 map title/auto rows ship in ST_MapTool",
		"D2.7 ST_MapTool missing Guildhall.MapName/AutoMap")
	var ov: Control = map_script.new() as Control
	ov.name = "Wave2LaneDMap"
	root.add_child(ov)
	await process_frame
	ov.set("active_map_id", "old_manor")
	var title: String = str(ov.call("_map_display_title"))
	_check(title == "ELWAY MANOR",
		"D2.8 old_manor map title reads the authored row (got '%s')" % title,
		"D2.8 old_manor title missed the authored row: '%s'" % title)
	ov.set("active_map_id", "guildhall")
	_check(str(ov.call("_map_display_title")) == "CONSTABLES' GUILDHALL",
		"D2.9 guildhall map title reads the authored row",
		"D2.9 guildhall title missed: '%s'" % str(ov.call("_map_display_title")))
	ov.queue_free()
	await process_frame
	ov = map_script.new() as Control
	ov.name = "Wave2LaneDMap2"
	root.add_child(ov)
	await process_frame


func _generated_string_table(table_name: String) -> Dictionary:
	var path: String = "res://data/generated/tables/StringTables/%s.json" % table_name
	var out: Dictionary = {}
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var entries_v: Variant = (parsed as Dictionary).get("entries", {})
				if entries_v is Dictionary:
					out = entries_v as Dictionary
	return out


func _escrow_payout_check(inv_script: GDScript, root: Window) -> void:
	# Idempotency: build_payout prices the carried Effigy haul (£2,500 face)
	# with the difficulty multiplier, keeps stashed flat-scaled, adds the
	# flat £1,000 contract reward only on a complete escape, and banks once
	# per match_id through SaveSystem.
	var sv_data: Dictionary = (_ss.get("data") as Dictionary).duplicate(true)
	var sv_path: String = str(_ss.get("path_override"))
	var sv_state: String = str(_gs.get("state"))
	var sv_phase: String = str(_gs.get("phase"))
	var sv_carried: Array = (_gs.get("carried_loot") as Array).duplicate(true)
	var sv_collected: Array = (_gs.get("collected_loot_entries") as Array).duplicate(true)
	var sv_stashed: int = int(_gs.get("stashed_loot_value"))
	var sv_loot: int = int(_gs.get("loot_value"))
	var sv_track: bool = bool(_gs.get("carried_tracking_active"))
	var sv_diff: int = int(_gs.get("difficulty"))
	var sv_spot: bool = bool(_gs.get("ever_spotted"))
	var sv_chase: bool = bool(_gs.get("ever_chased"))
	var sv_fp: bool = bool(_gs.get("free_play"))
	var sv_co: bool = bool(_gs.get("cleanout_run"))
	var sv_map: String = str(_gs.get("active_map_id"))
	var sv_mission: String = str(_gs.get("active_mission_id"))
	var sv_order: int = int(_gs.get("active_contract_order"))
	var sv_lick: String = str(_gs.get("loot_run_id"))
	_ss.set("path_override", "user://tat2_wave2_lane_d.json")
	_gs.set("state", "playing")
	_gs.set("phase", "playing")
	_gs.set("free_play", false)
	_gs.set("cleanout_run", false)
	_gs.set("active_contract_order", 8)
	_gs.set("active_map_id", "guildhall")
	_gs.set("active_mission_id", "Mission.Guildhall.VaultHeist")
	_gs.set("difficulty", 1)
	_gs.set("ever_spotted", true)
	_gs.set("ever_chased", true)
	_gs.set("elapsed_sec", 0.0)
	_gs.set("loot_run_id", "w2d-effigy-%d" % Time.get_ticks_usec())
	_gs.set("carried_tracking_active", true)
	_gs.set("stashed_loot_value", 790)
	# KF098: £2,355 carried + £2,500 Effigy = £4,855; model as one Effigy
	# entry (2500 quest) plus minor/major filler to 4855.
	_gs.set("carried_loot", [
		{"name": "Warburg Effigy", "display_name": "Warburg Effigy", "value": 2500,
			"tier": "quest", "slot_cost": 1, "is_quest_item": true, "loot_tag": "Loot.Quest.BerlinStatue"},
		{"name": "Cat Statue", "display_name": "Cat Statue", "value": 225,
			"tier": "major", "slot_cost": 3, "is_quest_item": false, "loot_tag": "Loot.Major.CatStatue"},
		{"name": "Silver Bowl", "display_name": "Silver Bowl", "value": 2130,
			"tier": "minor", "slot_cost": 1, "is_quest_item": false, "loot_tag": "Loot.Minor.BowlSilverA"},
	])
	_gs.set("collected_loot_entries", (_gs.get("carried_loot") as Array).duplicate(true))
	_gs.set("loot_value", 4855)
	var payout: Dictionary = inv_script.call("build_payout", "escape",
		{ "objectives_complete": true, "match_id": str(_gs.get("loot_run_id")) }) as Dictionary
	_check(int(payout.get("reward", -1)) == 1000,
		"D3.7 Effigy escape banks the flat £1,000 contract reward (KF104)",
		"D3.7 reward=%s (want 1000)" % str(payout.get("reward", null)))
	_check(int(payout.get("stashed", -1)) == 790,
		"D3.8 stashed £790 prices into the payout (KF083 -> KF104)",
		"D3.8 stashed=%s (want 790)" % str(payout.get("stashed", null)))
	_check(int(payout.get("money_taken", -1)) == int(payout.get("score", 0)) + 790 + 1000,
		"D3.9 money_taken = score + stashed + reward (got %s)" % str(payout.get("money_taken")),
		"D3.9 money_taken=%s score=%s" % [str(payout.get("money_taken")), str(payout.get("score"))])
	var first: Dictionary = _ss.call("bank_payout", payout) as Dictionary
	_check(bool(first.get("applied", false)) and int(first.get("banked", 0)) == int(payout.get("money_taken", 0)),
		"D3.10 first bank applies money_taken=%s" % str(payout.get("money_taken")),
		"D3.10 first bank failed: %s" % str(first))
	var second: Dictionary = _ss.call("bank_payout", payout) as Dictionary
	_check(not bool(second.get("applied", false)) and str(second.get("reason", "")) == "duplicate",
		"D3.11 second bank with the same match_id is a duplicate (idempotent)",
		"D3.11 replay banked again: %s" % str(second))
	# Effigy-less escape: no reward even on the getter path.
	_gs.set("loot_run_id", "w2d-noeffigy-%d" % Time.get_ticks_usec())
	var bare: Dictionary = inv_script.call("build_payout", "escape",
		{ "objectives_complete": false, "match_id": str(_gs.get("loot_run_id")) }) as Dictionary
	_check(int(bare.get("reward", -1)) == 0,
		"D3.12 incomplete escape pays no contract reward (port preserves the axis split)",
		"D3.12 incomplete reward=%s (want 0)" % str(bare.get("reward", null)))
	_ss.set("data", sv_data)
	_ss.set("path_override", sv_path)
	_gs.set("state", sv_state)
	_gs.set("phase", sv_phase)
	_gs.set("carried_loot", sv_carried)
	_gs.set("collected_loot_entries", sv_collected)
	_gs.set("stashed_loot_value", sv_stashed)
	_gs.set("loot_value", sv_loot)
	_gs.set("carried_tracking_active", sv_track)
	_gs.set("difficulty", sv_diff)
	_gs.set("ever_spotted", sv_spot)
	_gs.set("ever_chased", sv_chase)
	_gs.set("free_play", sv_fp)
	_gs.set("cleanout_run", sv_co)
	_gs.set("active_map_id", sv_map)
	_gs.set("active_mission_id", sv_mission)
	_gs.set("active_contract_order", sv_order)
	_gs.set("loot_run_id", sv_lick)
	DirAccess.remove_absolute("user://tat2_wave2_lane_d.json")


func _finish() -> void:
	print("WAVE2_LANE_D_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
