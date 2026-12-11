extends SceneTree
## Cycle-4 C6 economy fixes (audit3_economy.md), test-first:
##
##   C6-L3-02/03: loadout ownership below the wardrobe press handlers.
##     - wardrobe _default_slots() must not seat the unpurchased 15,000-unit
##       slither_sap in secondary-B (DA_CharactersMetadata.DefaultLoadout
##       length 2 -> second seat ships EMPTY; save_system default agrees).
##     - wardrobe _normalize_slots() must drop saved unowned tools.
##     - SaveSystem.set_loadout() must sanitise unowned seats (blind merge
##       was the fail-open persist path).
##     - thief_character._apply_save_loadout_seats() must refuse unowned
##       secondary seats at the apply path (was roster-only).
##   C6-L3-03 remainder (item 1b, audit3_economy.md §3a): category
##     enforcement below the wardrobe — a Secondary seated as Primary (or
##     a Primary in a Secondary seat) is refused at BOTH set_loadout and
##     the apply path, tools[3] is the fixed Vistara overlay, duplicate
##     Secondary seats are refused, and an OWNED pickpocket_fairy seats via
##     the gameplay->save id bridge (the old apply check compared the
##     gameplay id "fairy" against save ids). Owned/built-in seats survive.
##   C6-03: authored DT Rewards win in the payout. GameData carries the
##     contract row's Rewards Money (1000, DT_Contracts_1_to_16); when
##     present it beats the map-keyed loot_settings table; loot_settings
##     is the fallback ONLY when no Rewards entry is authored. Fixture
##     row (thieves_den, settings=0) proves the path without regen.
##   Item 4 (bonus fields): UTATScoringSettings
##     Stashed/CarriedLootValueMultiplierBonus (+0x38/+0x3C, ini 0.1/0.1)
##     parse (progression.gd) but do NOT scale the payout legs -- the live
##     KF104 frame (Cash in Hand £2,845 + Stashed £790 + £1,000 = £4,635)
##     forbids an x(1+0.1) leg multiplier, and no native payout body or BP
##     consumer was ever isolated (r2_receipts.md T3; audit3_economy A2-I03
##     NEEDS-DEEPER). Counted-only. The legacy pins in
##     test_w7s_loot_inventory (89.65-89.80) encoded this face x difficulty
##     composition throughout.
##
## Run (never beside another Godot):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_cycle4_c6_economy.gd
##
## Autoload identifiers (GameState/GameData/...) do not resolve at entry
## parse time in --script mode, so this suite reaches the autoloads via
## root.get_node + get/set/call (same pattern as test_payout_guards_07).
## SaveSystem autoload data is backed up and restored; nothing is
## written to the developer save.

const TEST_DIR := "user://cycle4_c6_economy"
## Difficulty.NOVICE (game_state.gd enum: NOVICE=1, THIEF=2, MASTER_THIEF=3).
const DIFF_NOVICE := 1

var fails: int = 0
var checks: int = 0
var SaveScript: GDScript = null
var LootInventoryScript: GDScript = null
var WardrobeScript: GDScript = null
var ThiefScript: GDScript = null
var GS: Node = null
var GD: Node = null


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [C6] ", ok)
		return true
	fails += 1
	printerr("FAIL: [C6] ", fail if fail != "" else ok)
	return false


func _wait(frames: int) -> void:
	for _i: int in range(frames):
		await process_frame


func _reset_dir() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(TEST_DIR)
	if DirAccess.dir_exists_absolute(abs_dir):
		var dir: DirAccess = DirAccess.open(TEST_DIR)
		if dir != null:
			for name: String in dir.get_files():
				dir.remove(name)
			dir.list_dir_end()
		DirAccess.remove_absolute(abs_dir)
	DirAccess.make_dir_recursive_absolute(abs_dir)


## Fresh-profile SaveSystem instance (never touches the developer save).
func _new_save(path: String) -> Node:
	var sv: Node = SaveScript.new() as Node
	sv.set("path_override", path)
	sv.set("data", sv.call("_defaults"))
	return sv


func _run() -> void:
	await _wait(2)
	SaveScript = load("res://src/core/save_system.gd") as GDScript
	LootInventoryScript = load("res://src/interact/loot_inventory.gd") as GDScript
	WardrobeScript = load("res://src/ui/wardrobe_ui.gd") as GDScript
	ThiefScript = load("res://src/player/thief_character.gd") as GDScript
	GS = root.get_node_or_null("GameState")
	GD = root.get_node_or_null("GameData")
	if SaveScript == null or LootInventoryScript == null or WardrobeScript == null or ThiefScript == null or GS == null or GD == null:
		printerr("FAIL: [C6] a script or autoload failed to load")
		quit(1)
		return
	_reset_dir()

	# The thief apply path reads the /root/SaveSystem autoload. Stage a
	# fresh profile into its in-memory data (backed up, restored, never
	# written back) so ownership answers describe a NEW player.
	var autoload_save: Node = root.get_node_or_null("SaveSystem")
	var backup_data: Variant = null
	if autoload_save != null:
		backup_data = (autoload_save.get("data") as Dictionary).duplicate(true)
		autoload_save.set("data", autoload_save.call("_defaults"))

	await _check_item1_loadout()
	await _check_item1b_loadout_enforcement()
	_check_item3_rewards()
	await _check_item4_bonus()

	if autoload_save != null and backup_data is Dictionary:
		autoload_save.set("data", backup_data)

	print("C6_SUMMARY: checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)


# ---------------------------------------------------------------- item 1 ---
func _check_item1_loadout() -> void:
	# --- wardrobe defaults: fresh profile must not seat unowned slither_sap.
	var wardrobe: Node = WardrobeScript.new() as Node
	wardrobe.set("_thief_id", "spider")
	var defaults: Array = wardrobe.call("_default_slots") as Array
	var d2: String = str(defaults[2]) if defaults.size() > 2 else "<short>"
	_check(defaults.size() == 4 and d2 == "",
		"C6-L3-02 wardrobe default seat-B is empty (DA DefaultLoadout length 2)",
		"wardrobe default seat-B = '%s' (unpurchased slither_sap seated by default)" % d2)
	var d1: String = str(defaults[1]) if defaults.size() > 1 else "<short>"
	_check(defaults.size() == 4 and d1 == "smoke_bomb",
		"C6-L3-02 wardrobe default seat-A stays the owned smoke_bomb",
		"wardrobe default seat-A = '%s'" % d1)

	# --- wardrobe normalize: a saved unowned tool is dropped, owned kept.
	# _tools is populated by _ready in game; stage the candidate rows.
	var tools: Array[Dictionary] = [
		{"id": "smoke_bomb"},
		{"id": "slither_sap"},
		{"id": "pickpocket_fairy"},
	]
	wardrobe.set("_tools", tools)
	var normalised: Array = wardrobe.call("_normalize_slots",
		["zipwire", "smoke_bomb", "slither_sap", "vistara_diamond"]) as Array
	var n2: String = str(normalised[2]) if normalised.size() > 2 else "<short>"
	_check(normalised.size() == 4 and n2 == "",
		"C6-L3-02 _normalize_slots drops unowned slither_sap (fresh profile)",
		"_normalize_slots kept seat-B = '%s'" % n2)
	var n1: String = str(normalised[1]) if normalised.size() > 1 else "<short>"
	_check(normalised.size() == 4 and n1 == "smoke_bomb",
		"C6-L3-02 _normalize_slots keeps owned smoke_bomb",
		"_normalize_slots seat-A = '%s'" % n1)
	wardrobe.free()

	# --- save layer: set_loadout sanitises unowned seats before persisting.
	var sv: Node = _new_save(TEST_DIR + "/fresh.json")
	var fresh_tools: Array = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(not fresh_tools.has("slither_sap"),
		"C6-L3-02 fresh profile default loadout seats no slither_sap",
		"fresh loadout tools = %s" % str(fresh_tools))
	sv.call("set_loadout", "spider", {
		"tools": ["zipwire", "smoke_bomb", "slither_sap", "vistara_diamond"],
	})
	var after: Array = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	var a2: String = str(after[2]) if after.size() > 2 else "<short>"
	_check(after.size() == 4 and a2 == "",
		"C6-L3-03 set_loadout sanitises unowned seat-B to empty",
		"set_loadout persisted seat-B = '%s'" % a2)
	var a1: String = str(after[1]) if after.size() > 1 else "<short>"
	_check(after.size() == 4 and a1 == "smoke_bomb",
		"C6-L3-03 set_loadout keeps owned seat-A",
		"set_loadout seat-A = '%s'" % a1)
	sv.free()

	# --- apply path: thief_character refuses an unowned secondary seat.
	var thief: Node = ThiefScript.new() as Node
	root.add_child(thief)
	await _wait(2)
	# Stage the persisted loadout through the save layer the apply path
	# reads (autoload data was reset to fresh defaults in _run).
	var autoload_save: Node = root.get_node_or_null("SaveSystem")
	autoload_save.call("set_loadout", "spider", {
		"tools": ["zipwire", "smoke_bomb", "slither_sap", "vistara_diamond"],
	})
	thief.call("_apply_save_loadout_seats")
	var seat_b: String = str(thief.get("_loadout_secondary_b"))
	_check(seat_b != "slithersap",
		"C6-L3-03 apply path refuses unowned slithersap seat (fresh profile)",
		"_apply_save_loadout_seats seated unowned tool: seat-B = '%s'" % seat_b)
	var seat_a: String = str(thief.get("_loadout_secondary_a"))
	_check(seat_a == "smoke_bomb",
		"C6-L3-03 apply path keeps owned smoke_bomb seat-A",
		"apply path seat-A = '%s'" % seat_a)
	thief.queue_free()
	await _wait(2)


# --------------------------------------------------------------- item 1b ---
func _seat(tools: Array, idx: int) -> String:
	return str(tools[idx]) if tools.size() > idx else "<short>"


## Stage one apply-path case: fresh profile (+grants), hand-edited save
## tools written straight into equipped_loadout (bypassing set_loadout,
## as a tampered save file would), authored tuning presets restored,
## then the apply leg under test.
func _apply_case(ss: Node, thief: Node, thief_id: String, tools: Array, grant: Array) -> void:
	ss.set("data", ss.call("_defaults"))
	var d: Dictionary = ss.get("data") as Dictionary
	var unlocked: Array = d.get("unlocked_tools") as Array
	for g_v: Variant in grant:
		unlocked.append(str(g_v))
	var eq: Dictionary = d.get("equipped_loadout") as Dictionary
	(eq[thief_id] as Dictionary)["tools"] = tools.duplicate()
	GS.set("thief_id", thief_id)
	thief.set("_loadout_primary", "disguise" if thief_id == "chameleon" else "zipwire")
	thief.set("_loadout_secondary_a", "smoke_bomb")
	thief.set("_loadout_secondary_b", "")
	thief.call("_apply_save_loadout_seats")


func _check_item1b_loadout_enforcement() -> void:
	var autoload_save: Node = root.get_node_or_null("SaveSystem")
	if autoload_save == null:
		_check(false, "C6-L3-03 autoload SaveSystem present", "autoload SaveSystem missing")
		return
	autoload_save.set("data", autoload_save.call("_defaults"))
	var orig_thief: String = str(GS.get("thief_id"))
	GS.set("thief_id", "spider")

	# --- save layer: category + fixed Vistara seat.
	var sv: Node = _new_save(TEST_DIR + "/enforce.json")
	sv.call(
		"set_loadout",
		"spider",
		{ "tools": ["smoke_bomb", "smoke_bomb", "", "vistara_diamond"] },
	)
	var t: Array = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(_seat(t, 0) == "zipwire",
		"C6-L3-03 set_loadout refuses a Secondary in the Primary seat (resets to signature)",
		"set_loadout Primary seat = '%s'" % _seat(t, 0))
	sv.call("set_loadout", "spider", { "tools": ["blackjack", "zipwire", "", "vistara_diamond"] })
	t = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(_seat(t, 0) == "blackjack" and _seat(t, 1) == "smoke_bomb",
		"C6-L3-03 set_loadout keeps built-in blackjack Primary, refuses zipwire in Secondary-A",
		"set_loadout tools[0..1] = %s" % str(t))
	sv.call("set_loadout", "spider", { "tools": ["zipwire", "slither_sap", "", "vistara_diamond"] })
	t = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(_seat(t, 1) == "smoke_bomb",
		"C6-L3-03 set_loadout refuses unowned slither_sap in Secondary-A (falls back to smoke_bomb)",
		"set_loadout seat-A = '%s'" % _seat(t, 1))
	sv.call(
		"set_loadout",
		"spider",
		{ "tools": ["zipwire", "smoke_bomb", "zipwire", "smoke_bomb"] },
	)
	t = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(_seat(t, 2) == "" and _seat(t, 3) == "vistara_diamond",
		"C6-L3-03 set_loadout refuses a Primary in Secondary-B, fixes the Vistara overlay seat",
		"set_loadout tools[2..3] = %s" % str(t))
	var sv_data: Dictionary = sv.get("data") as Dictionary
	(sv_data.get("unlocked_tools") as Array).append("slither_sap")
	sv.call(
		"set_loadout",
		"spider",
		{ "tools": ["zipwire", "smoke_bomb", "slither_sap", "vistara_diamond"] },
	)
	t = (sv.call("get_loadout", "spider") as Dictionary).get("tools", []) as Array
	_check(_seat(t, 2) == "slither_sap",
		"C6-L3-03 set_loadout keeps an owned slither_sap in Secondary-B",
		"set_loadout owned seat-B = '%s'" % _seat(t, 2))
	sv.free()

	# --- apply path: hand-edited saves (category + ownership, not roster).
	var thief: Node = ThiefScript.new() as Node
	_check(str(thief.get("_loadout_secondary_b")) == "",
		"C6-L3-03 fresh thief instance seats nothing in Secondary-B before tuning (DA length 2)",
		"fresh thief _loadout_secondary_b = '%s'" % str(thief.get("_loadout_secondary_b")))
	root.add_child(thief)
	await _wait(2)
	_apply_case(autoload_save, thief, "spider",
		["smoke_bomb", "smoke_bomb", "", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_primary")) == "zipwire",
		"C6-L3-03 apply path refuses a Secondary in the Primary seat (spider)",
		"apply path Primary = '%s'" % str(thief.get("_loadout_primary")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "zipwire", "", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_secondary_a")) == "smoke_bomb",
		"C6-L3-03 apply path refuses a Primary in Secondary-A",
		"apply path seat-A = '%s'" % str(thief.get("_loadout_secondary_a")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "slither_sap", "", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_secondary_a")) == "smoke_bomb",
		"C6-L3-03 apply path refuses unowned slithersap in Secondary-A (fresh profile)",
		"apply path seat-A = '%s'" % str(thief.get("_loadout_secondary_a")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "smoke_bomb", "zipwire", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_secondary_b")) == "",
		"C6-L3-03 apply path refuses a Primary in Secondary-B",
		"apply path seat-B = '%s'" % str(thief.get("_loadout_secondary_b")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "smoke_bomb", "pickpocket_fairy", "vistara_diamond"], ["pickpocket_fairy"])
	_check(str(thief.get("_loadout_secondary_b")) == "fairy",
		"C6-L3-03 apply path seats OWNED pickpocket_fairy in Secondary-B (id bridge)",
		"apply path seat-B = '%s' (owned fairy refused)" % str(thief.get("_loadout_secondary_b")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "smoke_bomb", "slither_sap", "vistara_diamond"], ["slither_sap"])
	_check(str(thief.get("_loadout_secondary_b")) == "slithersap",
		"C6-L3-03 apply path seats OWNED slither_sap in Secondary-B",
		"apply path seat-B = '%s'" % str(thief.get("_loadout_secondary_b")))
	_apply_case(autoload_save, thief, "spider",
		["zipwire", "smoke_bomb", "smoke_bomb", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_secondary_b")) == "",
		"C6-L3-03 apply path refuses a duplicate Secondary-B (same tool as A)",
		"apply path seat-B = '%s'" % str(thief.get("_loadout_secondary_b")))
	_apply_case(autoload_save, thief, "chameleon",
		["smoke_bomb", "smoke_bomb", "", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_primary")) == "disguise",
		"C6-L3-03 apply path refuses a Secondary in the Primary seat (chameleon)",
		"apply path Primary = '%s'" % str(thief.get("_loadout_primary")))
	_apply_case(autoload_save, thief, "chameleon",
		["glamour", "smoke_bomb", "", "vistara_diamond"], [])
	_check(str(thief.get("_loadout_primary")) == "disguise",
		"C6-L3-03 apply path seats the chameleon signature Primary (glamour->disguise)",
		"apply path Primary = '%s'" % str(thief.get("_loadout_primary")))
	thief.queue_free()
	await _wait(2)
	GS.set("thief_id", orig_thief)


# ---------------------------------------------------------------- item 2 ---
func _check_item3_rewards() -> void:
	# Fixture: order-1 contract row carrying authored Rewards Money=1000 on
	# thieves_den, where the map-keyed loot_settings table says 0. The
	# authored row must win; without the key the settings fallback applies.
	_check(GD.has_method("contract_reward_for_order"),
		"C6-03 GameData exposes contract_reward_for_order (consumer wired)",
		"GameData.contract_reward_for_order missing")
	if not GD.has_method("contract_reward_for_order"):
		return
	var contracts_v: Variant = GD.get("contracts")
	if not (contracts_v is Array):
		_check(false, "C6-03 GameData.contracts is an Array", "contracts not an Array")
		return
	var real_contracts: Array = contracts_v as Array
	var saved_rows: Array[Dictionary] = []
	for c_v: Variant in real_contracts:
		if c_v is Dictionary:
			saved_rows.append((c_v as Dictionary).duplicate(true))
	# Fixture row first (order 1 is what the accessor lookup finds).
	var fixture: Array[Dictionary] = [{"id": "Contract.Main.1", "order": 1, "map_id": "thieves_den", "reward_money": 1000}]
	fixture.append_array(real_contracts as Array[Dictionary])
	GD.set("contracts", fixture)
	_check(int(GD.call("contract_reward_for_order", 1, "thieves_den")) == 1000,
		"C6-03 authored Rewards=1000 beats loot_settings thieves_den=0",
		"contract_reward_for_order(1) = %d" % int(GD.call("contract_reward_for_order", 1, "thieves_den")))
	# FALLBACK leg (corrected expectation): contract_reward_for_order
	# returns -1 for an unknown order -- its documented "no authored row,
	# caller falls back" sentinel (game_data.gd). The previous assertion
	# compared that sentinel to the map consumer's resolved 1000, which
	# can never hold; the contract is: accessor absent (-1) AND the
	# consumer resolves the loot_settings map table for guildhall.
	_check(int(GD.call("contract_reward_for_order", 99, "guildhall")) == -1,
		"C6-03 unknown order returns the -1 fallback sentinel",
		"contract_reward_for_order(99) = %d (want -1)" % int(GD.call("contract_reward_for_order", 99, "guildhall")))
	_check(int(LootInventoryScript.call("contract_reward", "guildhall")) == 1000,
		"C6-03 consumer falls back to loot_settings guildhall=1000 when no order row matches",
		"contract_reward(guildhall) = %d (want 1000)" % int(LootInventoryScript.call("contract_reward", "guildhall")))

	_snapshot_run()
	GS.set("active_contract_order", 1)
	GS.set("active_map_id", "thieves_den")
	GS.set("free_play", false)
	GS.set("cleanout_run", false)
	GS.set("active_mission_id", "Mission.ThievesDen.Tutorial")
	GS.set("loot_value", 0)
	GS.set("carried_loot", [])
	GS.set("carried_tracking_active", false)
	GS.set("stashed_loot_value", 0)
	GS.set("difficulty", DIFF_NOVICE)
	var payout: Dictionary = LootInventoryScript.call("build_payout", "escape",
		{"objectives_complete": true, "match_id": "c6-rewards"}) as Dictionary
	_check(int(payout.get("reward", -1)) == 1000,
		"C6-03 build_payout uses authored Rewards=1000 on thieves_den (fixture)",
		"build_payout reward = %d (want authored 1000)" % int(payout.get("reward", -1)))
	_restore_run()

	# Restore the real contract rows (fixture must not leak).
	GD.set("contracts", saved_rows)


# ---------------------------------------------------------------- item 4 ---
## UTATScoringSettings fields (TAT.hpp:12440-12441): StashedLootValue-
## MultiplierBonus +0x38 / CarriedLootValueMultiplierBonus +0x3C;
## DefaultGame.ini scoring 0.1/0.1 (project_settings.json:scoring). The port
## parses them (progression.gd:521-536) but does NOT apply them to the
## payout legs -- the only live-shipped composition observer (KF104,
## BREAKDOWN.md:219, Cash in Hand £2,845 + Stashed £790 + £1,000 = £4,635
## with the carried HUD sum £2,845 intact at escape) forbids an x(1+0.1)
## leg multiplier (~+£285 on that run). r2 (r2_receipts.md T3) proves the
## fields exist and the values are CDO/BP-side but isolates no native
## payout body or BP ubergraph consumer; audit3_economy.md A2-I03 records
## composition as NEEDS-DEEPER, so payout stays face x difficulty only
## (counted-only). Tested at NOVICE (loot_mult 1) with staged face values.
func _check_item4_bonus() -> void:
	await _wait(1)
	_snapshot_run()
	GS.set("difficulty", DIFF_NOVICE)
	GS.set("free_play", false)
	GS.set("cleanout_run", false)
	GS.set("active_map_id", "guildhall")
	GS.set("ever_spotted", false)
	GS.set("ever_chased", false)
	# Typed staging (probe-proven): GameState.carried_loot is
	# Array[Dictionary]; GS.set with an UNTYPED Array silently no-ops in
	# Godot 4 (the staged haul read back as [] and kept/score were 0).
	# Stage typed, exactly like test_w7s_loot_inventory.gd does.
	var carried: Array[Dictionary] = [
		{"tier": "minor", "value": 100, "is_quest_item": false},
		{"tier": "major", "value": 900, "is_quest_item": false},
	]
	GS.set("carried_loot", carried)
	GS.set("carried_tracking_active", true)
	GS.set("loot_value", 1000)
	GS.set("gross_ever_collected", 1000)
	GS.set("stashed_loot_value", 250)

	var ghost: Dictionary = LootInventoryScript.call("build_payout", "escape",
		{"objectives_complete": true, "match_id": "c6-bonus-ghost"}) as Dictionary
	_check(int(ghost.get("kept", -1)) == 1000,
		"payout legs carry face value (no bonus composition): kept 1000",
		"ghost kept = %d (want 1000 = face, per KF104 exact-sum composition)" % int(ghost.get("kept", -1)))
	_check(int(ghost.get("stashed", -1)) == 250,
		"payout legs carry face value (no bonus composition): stashed 250",
		"ghost stashed = %d (want 250 = face)" % int(ghost.get("stashed", -1)))
	_check(int(ghost.get("score", -1)) == 1250,
		"ghost score = 1000 x 1.25 = 1250",
		"ghost score = %d" % int(ghost.get("score", -1)))
	_check(int(ghost.get("money_taken", -1)) == 2500,
		"ghost MoneyTaken = 1250 + 250 + 1000 = 2500 (KF104 composition)",
		"ghost money_taken = %d" % int(ghost.get("money_taken", -1)))
	_check(int(ghost.get("original", -1)) == 1000,
		"Original (gross display) is face value: 1000",
		"ghost original = %d (want 1000)" % int(ghost.get("original", -1)))
	_check(float(ghost.get("stashed_bonus", -1.0)) == 0.1 and float(ghost.get("carried_bonus", -1.0)) == 0.1 \
		and not bool(ghost.get("bonus_applied", true)),
		"bonus fields parse 0.1/0.1 but are counted-only (bonus_applied=false)",
		"bonus fields = %s/%s applied=%s" % [str(ghost.get("stashed_bonus", null)), str(ghost.get("carried_bonus", null)), str(ghost.get("bonus_applied", null))])

	var capture: Dictionary = LootInventoryScript.call("build_payout", "capture",
		{"objectives_complete": true, "match_id": "c6-bonus-capture"}) as Dictionary
	_check(int(capture.get("money_taken", -1)) == 250,
		"capture keeps face stashed only: 250",
		"capture money_taken = %d (want 250)" % int(capture.get("money_taken", -1)))
	_restore_run()


# ------------------------------------------------------------- GameState ---
var _snap: Dictionary = {}


func _snapshot_run() -> void:
	_snap = {
		"loot_value": GS.get("loot_value"),
		"carried": (GS.get("carried_loot") as Array).duplicate(true),
		"tracking": GS.get("carried_tracking_active"),
		"gross": GS.get("gross_ever_collected"),
		"stashed": GS.get("stashed_loot_value"),
		"free_play": GS.get("free_play"),
		"cleanout": GS.get("cleanout_run"),
		"map": GS.get("active_map_id"),
		"mission": GS.get("active_mission_id"),
		"order": GS.get("active_contract_order"),
		"difficulty": GS.get("difficulty"),
		"spotted": GS.get("ever_spotted"),
		"chased": GS.get("ever_chased"),
	}


func _restore_run() -> void:
	GS.set("loot_value", int(_snap.get("loot_value", 0)))
	GS.set("carried_loot", (_snap.get("carried", []) as Array).duplicate(true))
	GS.set("carried_tracking_active", bool(_snap.get("tracking", false)))
	GS.set("gross_ever_collected", int(_snap.get("gross", 0)))
	GS.set("stashed_loot_value", int(_snap.get("stashed", 0)))
	GS.set("free_play", bool(_snap.get("free_play", false)))
	GS.set("cleanout_run", bool(_snap.get("cleanout_run", false)))
	GS.set("active_map_id", str(_snap.get("map", "")))
	GS.set("active_mission_id", str(_snap.get("mission", "")))
	GS.set("active_contract_order", int(_snap.get("order", 0)))
	GS.set("difficulty", int(_snap.get("difficulty", DIFF_NOVICE)))
	GS.set("ever_spotted", bool(_snap.get("spotted", false)))
	GS.set("ever_chased", bool(_snap.get("chased", false)))
