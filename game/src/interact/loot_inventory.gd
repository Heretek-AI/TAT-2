extends RefCounted

const ProgressionScript := preload("res://src/core/progression.gd")

## Carried loot inventory, payout model and picked-up-actor linger (W7S-S2).
##
## The authored inventory component is TATLootInventoryComponent on
## BP_TATPlayerState: InventorySlotMaxCapacity = 12. The carried list is run
## state (GameState.carried_loot); LootInventory owns the rules, the save file
## only ever sees the payout summary (SaveSystem v8).
##
## Slot costs (authored, Wave 3):
##   * a major item occupies 3 of the 12 slots, minor 1: `DefaultGame.ini
##     [TATLootSettings] DefaultLootSlotSize[0..2] = 1/1/3`, indexed by
##     ETATLootType (None=0, MinorLoot=1, MajorLoot=2), emitted as
##     `slot_cost_port` by tools/parse_settings.py. The DT row
##     `SlotSizeOverride = 1` is the unused override
##     (`UseSlotSizeOverride=false` everywhere), not the cost. Quest has no
##     ETATLootType member: DT_LootInfo_Quest rows (Major x30 / Minor x15)
##     resolve by their authored per-row lootType, and a bare `quest` tier
##     falls back to the majority Major cost (C2-07-19/20; see
##     `normalize_tier`/`tier_slot_cost`).
##   * the cap (12, BP_TATPlayerState.InventorySlotMaxCapacity) IS authored.
##   * a picked-up actor stays visible for the authored 1.0 s loot-bag pickup
##     beat (BP_LootBagActor._minInteractDuration) instead of vanishing in the
##     same frame;
##   * binary keep: a getaway keeps the carried haul (1.0), a capture keeps
##     only stashed value (0.0); stashed value is always kept.
##
## Every number has a hard-coded fallback equal to the parsed settings, so a
## tree without the generated file still plays; the provenance test asserts the
## generated values match these constants.

const SLOTS := 12
## "quest" is deliberately absent (C2-07-19): not an ETATLootType member,
## it carries no cost; quest items resolve via their authored type.
const SLOT_COST: Dictionary = { "minor": 1, "major": 3 }
const CAP_ENFORCED := true
const ACTOR_LINGER_S := 1.0
## STILL_UNVERIFIED (A1 kept-ratio): no dump source exists (KeptRatio grep
## over extracted/json = 0 hits; parse_settings.py now omits the keys).
## These constants are the port's labelled fallback, NOT authored values.
## Closer: native payout calc (TatDump payout graph / KF100-KF104 leg).
const KEPT_ON_ESCAPE := 1.0
const KEPT_ON_CAPTURE := 0.0
const CONTRACT_REWARD_FALLBACK := 1000
const INVENTORY_FULL_FALLBACK := "INVENTORY FULL"
const SETTINGS_PATH := "res://data/generated/gameplay/loot_settings.json"
## Groups a picked-up loot actor leaves immediately (economy audits, tactical
## map, thief vision and the interaction targeter must not see it again). A
## contract quest item also leaves the compass/TAB-map "objectives" group, so
## the marker disappears the moment the objective is taken.
const PICKUP_GROUPS: Array[String] = [
	"loot", "interactables", "xray_target", "thief_vision_highlight", "objectives",
]
## Authored large-carry movement penalties. `GE_CarryingLargeCarryLoot` sets
## MovementMaxSpeedMultiplier 0.6 (walk) and `GE_CarryingLargeCarryLoot_Climbing`
## 0.3 (wall climb) on the 8 DT_LootInfo rows with `IsLargeCarry`. They are not
## in loot_settings.json yet (the GE assets are not parsed); these constants are
## the authored values and the settings keys override them when a producer lands
## them. Carrying ANY large-carry entry applies the single authored multiplier.
const LARGE_CARRY_WALK_MULTIPLIER := 0.6
const LARGE_CARRY_CLIMB_MULTIPLIER := 0.3

static var _settings: Dictionary = {}
static var _settings_loaded: bool = false
## Serial for the build_payout match_id fallback when no loot_run_id exists
## (staged runs): mission|map|elapsed_sec alone collides across runs in the
## same second (07-44), so each mint appends the next serial.
static var _match_id_fallback_serial: int = 0


## Generated loot_settings.json ({} when unreadable/absent).
## Port-only: settings() port glue - no shipped UFunction counterpart verified; behaviour anchor in
## file header
static func settings() -> Dictionary:
	if _settings_loaded:
		return _settings
	_settings_loaded = true
	if not FileAccess.file_exists(SETTINGS_PATH):
		return _settings
	var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if f == null:
		return _settings
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_settings = parsed as Dictionary
	return _settings


## Port-only: reset_settings_cache() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func reset_settings_cache() -> void:
	_settings = {}
	_settings_loaded = false


## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func max_slots() -> int:
	var v: Variant = settings().get("slots", SLOTS)
	var n: int = int(v) if v is int or v is float else SLOTS
	return maxi(n, 1)


## STILL_UNVERIFIED (N7, dump2 REPORT §5): whether a quest pickup charges
## InventorySlotMaxCapacity (12, BP_TATPlayerState.json:1588) or a separate
## path is native-only (TAT.hpp:10791 UseInventorySlotMaxCapacity / :10792
## InventorySlotMaxCapacity on UTATLootInventoryComponent; parse_settings.py
## hardcodes cap_enforced=True with no dump source). Port charges ALL tiers
## including quest against the cap as its labelled fallback. Named closer:
## Ghidra decompile of AuthorityTryPickupLootItem/BP_HasRoomForLootIdentifier
## bodies (DoorProject analysis in flight; GHIDRA_QUEUE query set).
## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func capacity_enforced() -> bool:
	var v: Variant = settings().get("cap_enforced", CAP_ENFORCED)
	return bool(v) if v is bool else CAP_ENFORCED


## Canonical loot-tier key for cost lookup (C2-07-18): producer rows carry
## the raw enum string `ETATLootType::MajorLoot`/`::MinorLoot`
## (quests.json loot_quest[].loot_type; interactables.json
## loot.quest.entries[].loot_type); spawners/tests may also pass lowercase
## `majorloot` or bare `MajorLoot`. Strip the enum prefix, lowercase, and
## fold the `*Loot` suffix onto the port tier keys (minor/major) so every
## authored spelling resolves to the same DefaultLootSlotSize cost.
## Port-only: normalize_tier() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func normalize_tier(tier: String) -> String:
	var k: String = tier.strip_edges().to_lower()
	if k.begins_with("etatloottype::"):
		k = k.trim_prefix("etatloottype::")
	if k == "majorloot":
		k = "major"
	elif k == "minorloot":
		k = "minor"
	return k


## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func tier_slot_cost(tier: String) -> int:
	var key: String = normalize_tier(tier)
	if key == "quest":
		# C2-07-19/20: bare quest has no ETATLootType member and no cost of
		# its own (the generated slot_cost_port quest=1 was the dead flat
		# tier). DT_LootInfo_Quest rows cost by authored type (Major x30 /
		# Minor x15, slot sizes 3/1); the bare fallback is majority Major.
		key = "major"
	elif key == "none" or key == "":
		# DefaultLootSlotSize[None=0] = 1 (DefaultGame.ini).
		return 1
	var costs: Variant = settings().get("slot_cost_port", {})
	if costs is Dictionary and (costs as Dictionary).has(key):
		var n: int = int((costs as Dictionary)[key])
		return maxi(n, 0)
	return maxi(int(SLOT_COST.get(key, 1)), 0)


## Port-only: actor_linger_s() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func actor_linger_s() -> float:
	var v: Variant = settings().get("actor_linger_s", ACTOR_LINGER_S)
	var s: float = float(v) if v is int or v is float else ACTOR_LINGER_S
	return maxf(s, 0.0)


## Sprint Wave-3 W2 (audit 07) + A1 kept-ratio fix: ratios are
## STILL_UNVERIFIED. Dump grep KeptRatio = 0 hits (verified this session);
## parse_settings.py omits kept_on_escape/kept_on_capture entirely and
## records kept_ratio_status={STILL_UNVERIFIED, dump_hits=0} instead of
## hardcoded literals. TatDump BP_TATGameState + BP_TATPlayerState graphs
## carry no kept-ratio computation. KF104 proves only the escape branch
## (2,845 + 790 + 1,000 = 4,635). Named closer: the native payout calc
## (TatDump payout graph / KF100-KF104 frame leg) — bytecode/native payout
## leg. Labelled, never quoted as authored.
## Port-only: kept_ratio() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func kept_ratio(outcome: String) -> float:
	if outcome == "escape":
		var v: Variant = settings().get("kept_on_escape", KEPT_ON_ESCAPE)
		return float(v) if v is int or v is float else KEPT_ON_ESCAPE
	var c: Variant = settings().get("kept_on_capture", KEPT_ON_CAPTURE)
	return float(c) if c is int or c is float else KEPT_ON_CAPTURE


## Port-only: refusal_text() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func refusal_text() -> String:
	var prompts: Variant = settings().get("prompts", {})
	if prompts is Dictionary:
		var text: String = str((prompts as Dictionary).get("ErrorInventoryFull", ""))
		if text != "":
			return text
	return INVENTORY_FULL_FALLBACK


## Port-only: contract_reward() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func contract_reward(map_id: String) -> int:
	# C6-03 consumer: authored contract Rewards (DT_Contracts Money=1000,
	# GameData.contract_reward_for_order) win over the parallel
	# loot_settings table. Contract.Main.1 (thieves_den) authors Money 1000
	# but the loot_settings row says 0 -- the old consumer trusted the table
	# and paid £0 (audit3_economy C6-03). Resolve by the run's contract
	# order first, then by map over the authored rows; the settings table
	# is the fallback ONLY when no authored row carries a Money reward.
	# Order wins only when the order's row actually hosts THIS map --
	# the test harness (and any reordered table) can leave an unrelated
	# active_contract_order set, and a guildhall payout must not inherit
	# the thieves_den reward by that stale order (C6 fallback leg).
	var gs0: Node = _game_state_node()
	var authored_order: int = _authored_contract_money_for_order(
		int(gs0.get("active_contract_order")) if gs0 != null else 0,
		map_id,
	)
	if authored_order >= 0:
		return authored_order
	var authored: int = _authored_contract_money(map_id)
	if authored > 0:
		return authored
	var rewards: Variant = settings().get("contract_rewards", {})
	if rewards is Dictionary and (rewards as Dictionary).has(map_id):
		return maxi(int((rewards as Dictionary)[map_id]), 0)
	if map_id == "thieves_den":
		return 0
	var fb: Variant = settings().get("contract_reward_fallback", CONTRACT_REWARD_FALLBACK)
	return maxi(int(fb) if fb is int or fb is float else CONTRACT_REWARD_FALLBACK, 0)


## Authored Money for a contract order via GameData (C6-03); -1 when
## GameData is unavailable or the row authors no Money reward.
## Port-only: _authored_contract_money_for_order() port authored-data accessor; values
static func _authored_contract_money_for_order(order: int, map_id: String = "") -> int:
	if order <= 0:
		return -1
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return -1
	var gd: Node = (loop as SceneTree).root.get_node_or_null("GameData")
	if gd == null or not gd.has_method("contract_reward_for_order"):
		return -1
	if map_id != "":
		# The order's row must host this map, else the caller falls
		# through to the map-keyed resolution below.
		var contracts_v: Variant = gd.get("contracts")
		if contracts_v is Array:
			var hosted: bool = false
			for c_v: Variant in (contracts_v as Array):
				if c_v is Dictionary and int((c_v as Dictionary).get("order", -1)) == order:
					hosted = str((c_v as Dictionary).get("map_id", "")) == map_id
					break
			if not hosted:
				return -1
	return int(gd.call("contract_reward_for_order", order, map_id))


## Authored Money total from the contract row(s) hosting `map_id`
## (0 when GameData is unavailable or the row authors no Money reward).
## Port-only: _authored_contract_money() port authored-data accessor; values authored,
static func _authored_contract_money(map_id: String) -> int:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return 0
	var gd: Node = (loop as SceneTree).root.get_node_or_null("GameData")
	if gd == null:
		return 0
	var contracts_v: Variant = gd.get("quest_contracts")
	if not (contracts_v is Dictionary):
		return 0
	for row_v: Variant in (contracts_v as Dictionary).values():
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		if str(row.get("map_id", "")) != map_id:
			continue
		var total: int = 0
		for rew_v: Variant in (row.get("rewards", []) as Array):
			if rew_v is Dictionary:
				var rew: Dictionary = rew_v as Dictionary
				if str(rew.get("reward_type", "")).contains("Money"):
					total += maxi(int(rew.get("quantity", 0)), 0)
		if total > 0:
			return total
	return 0


## Slot cost of one carried entry (falls back to its tier cost).
## Port-only: entry_slot_cost() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func entry_slot_cost(entry: Dictionary) -> int:
	if entry.has("slot_cost"):
		return maxi(int(entry.get("slot_cost", 1)), 0)
	return tier_slot_cost(str(entry.get("tier", "minor")))


## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func used_slots(items: Array = []) -> int:
	var source: Array = items
	if source.is_empty():
		source = _live_carried_loot()
	var used: int = 0
	for entry_v: Variant in source:
		if entry_v is Dictionary:
			used += entry_slot_cost(entry_v as Dictionary)
	return used


## Live GameState autoload node (null before autoloads register / in
## embedded harnesses). Static payout/carry helpers read run state
## through this seam instead of the bare `GameState` identifier, which
## is unbound in --script suites and silently nulls the haul legs.
## Port-only: _live_carried_loot() port authored-data accessor; values authored, acces
static func _live_carried_loot() -> Array:
	var gs: Node = _game_state_node()
	if gs == null:
		return []
	var carried_direct: Array = gs.carried_loot as Array if gs.get("carried_loot") is Array else []
	return carried_direct


## Port-only: _game_state_node() port autoload lookup glue; UE has no Godot autoloads
static func _game_state_node() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null("GameState")


## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func carried_value(items: Array = []) -> int:
	var source: Array = items
	if source.is_empty():
		source = _live_carried_loot()
	var total: int = 0
	for entry_v: Variant in source:
		if entry_v is Dictionary:
			total += maxi(int((entry_v as Dictionary).get("value", 0)), 0)
	return total


## Port-only: has_depositable() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func has_depositable(items: Array = []) -> bool:
	var source: Array = items
	if source.is_empty():
		source = _live_carried_loot()
	for entry_v: Variant in source:
		if entry_v is Dictionary and not bool((entry_v as Dictionary).get("is_quest_item", false)):
			return true
	return false


## True when any carried entry is an authored large carry (IsLargeCarry).
## Port-only: carries_large_carry() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func carries_large_carry(items: Array = []) -> bool:
	var source: Array = items
	if source.is_empty():
		source = _live_carried_loot()
	for entry_v: Variant in source:
		if entry_v is Dictionary and bool((entry_v as Dictionary).get("is_large_carry", false)):
			return true
	return false


## Authored walk-speed multiplier while carrying a large relic
## (GE_CarryingLargeCarryLoot.MovementMaxSpeedMultiplier 0.6, Multiplicitive).
## Port-only: large_carry_walk_multiplier() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func large_carry_walk_multiplier() -> float:
	var v: Variant = settings().get("large_carry_walk_multiplier", LARGE_CARRY_WALK_MULTIPLIER)
	var m: float = float(v) if v is int or v is float else LARGE_CARRY_WALK_MULTIPLIER
	return clampf(m, 0.05, 1.0)


## Authored wall-climb multiplier while carrying a large relic
## (GE_CarryingLargeCarryLoot_Climbing 0.3).
## Port-only: large_carry_climb_multiplier() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func large_carry_climb_multiplier() -> float:
	var v: Variant = settings().get("large_carry_climb_multiplier", LARGE_CARRY_CLIMB_MULTIPLIER)
	var m: float = float(v) if v is int or v is float else LARGE_CARRY_CLIMB_MULTIPLIER
	return clampf(m, 0.05, 1.0)


## Combined locomotion multiplier from the carried haul (1.0 when the bag holds
## no large carry). The player controller multiplies its authoritative
## ward/difficulty speed by this.
## Port-only: carry_speed_multiplier() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func carry_speed_multiplier(items: Array = []) -> float:
	return large_carry_walk_multiplier() if carries_large_carry(items) else 1.0


## Combined wall-climb multiplier from the carried haul.
## Port-only: carry_climb_multiplier() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func carry_climb_multiplier(items: Array = []) -> float:
	return large_carry_climb_multiplier() if carries_large_carry(items) else 1.0


## HUD capacity contract (T05 owns the widget). Returns the numbers a capacity
## readout needs; the HUD draws `used/max` plus the full-state cue.
## Port-only: capacity_snapshot() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func capacity_snapshot() -> Dictionary:
	var used: int = used_slots()
	var slots: int = max_slots()
	return {
		"used": used,
		"slots": slots,
		"free": maxi(slots - used, 0),
		"full": used >= slots,
	}


## Publish the capacity state to the HUD. The HUD owns the widget; this is the
## only producer of the numbers, so a pickup, a refusal and a payout all agree.
## `hud.show_loot_capacity(used_slots, max_slots, full)` is the contract T05
## implements; a HUD without it is a no-op (never a crash, never a clue toast).
## Port-only: broadcast_capacity() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func broadcast_capacity(actor: Node = null) -> Dictionary:
	var snap: Dictionary = capacity_snapshot()
	var hud: Node = _find_hud(actor)
	if hud != null and hud.has_method("show_loot_capacity"):
		hud.call("show_loot_capacity", int(snap["used"]), int(snap["slots"]), bool(snap["full"]))
	return snap


## Capacity check for one pickup. Returns
## {ok, reason, used, cost, slots, prompt} — never mutates state.
## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func can_carry(
	tier: String,
	is_quest_item: bool = false,
	authored_loot_type: String = "",
) -> Dictionary:
	# Sprint Wave-3 W2 (audit 07 P1 #15): quest cost follows the AUTHORED
	# loot_type (DT_LootInfo_Quest rows are MajorLoot/MinorLoot -- ETATLootType
	# has no Quest member). The old flat quest=1 let the bag hold 12 majors
	# instead of 4. authored_loot_type wins when supplied; production
	# spawners wire it (C2-07-17: mission quest spawner + KO-drop restore).
	var cost: int = tier_slot_cost(tier)
	if is_quest_item and authored_loot_type != "":
		cost = tier_slot_cost(authored_loot_type)
	elif is_quest_item and tier == "quest":
		# No authored type supplied: majority-Major default (DT_LootInfo_Quest
		# Major x30 / Minor x15; C2-07-20). Minor quest rows must carry
		# their authored type to cost 1 -- the spawner wires it.
		cost = tier_slot_cost("major")
	var used: int = used_slots()
	var slots: int = max_slots()
	var out: Dictionary = {
		"ok": true,
		"reason": "",
		"used": used,
		"cost": cost,
		"slots": slots,
		"is_quest_item": is_quest_item,
	}
	if not capacity_enforced():
		return out
	if used + cost > slots:
		out["ok"] = false
		out["reason"] = "inventory_full"
		out["prompt"] = refusal_text()
	return out


## Capacity check for a real loot item node.
## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func can_carry_item(item: Node) -> Dictionary:
	var _authored_type: String = str(item.get("authored_loot_type")) if item.get("authored_loot_type") != null else ""
	return can_carry(str(item.get("loot_tier")), bool(item.get("is_quest_item")), _authored_type)


## Authored refusal text shown when a pickup does not fit. The HUD owns the
## channel: `hud.show_inventory_full_toast(text)` when it exists (a dedicated
## capacity cue, T05), else the legacy toast. The capacity broadcast runs either
## way so the bag readout shows WHY the pickup failed.
## Port-only: show_inventory_full() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func show_inventory_full(actor: Node = null) -> String:
	var text: String = refusal_text()
	var hud: Node = _find_hud(actor)
	if hud != null:
		if hud.has_method("show_inventory_full_toast"):
			hud.call("show_inventory_full_toast", text)
		elif hud.has_method("show_toast"):
			hud.call("show_toast", text)
	broadcast_capacity(actor)
	return text


## Carry one loot item node into GameState. Returns
## {ok, reason, entry, used, slots, prompt}. The caller owns the objective/fact
## side effects and the world-actor linger; the gross loot_value counter and
## the carried entry are written here so both can never drift.
## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func carry(item: Node, actor: Node = null) -> Dictionary:
	var tier: String = str(item.get("loot_tier"))
	var is_quest_item: bool = bool(item.get("is_quest_item"))
	var authored_type: String = str(item.get("authored_loot_type")) if item.get("authored_loot_type") != null else ""
	var check: Dictionary = can_carry(tier, is_quest_item, authored_type)
	if not bool(check.get("ok", false)):
		check["text"] = show_inventory_full(actor)
		check["entry"] = {}
		return check
	var value: int = maxi(int(item.get("value")), 0)
	var fact_ids_v: Variant = item.get("fact_ids")
	var fact_ids: Array = (fact_ids_v as Array).duplicate() if fact_ids_v is Array else []
	var fact_params_v: Variant = item.get("fact_params")
	var fact_params: Dictionary = (fact_params_v as Dictionary).duplicate(true) if fact_params_v is Dictionary else {}
	var entry: Dictionary = {
		"name": str(item.get("item_name")),
		"display_name": str(item.get("display_name")),
		"value": value,
		"tier": tier,
		# C2-07-17: persist the authored type so a KO-drop restore recovers
		# the correct Major/Minor slot cost on re-pickup.
		"authored_loot_type": authored_type,
		# C5-5: the physical instance id rides the carried record so the
		# KO-drop restore (and gross-Original dedupe in GameState.add_loot)
		# can name the same world loot item across drop/re-collect (KF101).
		"authored_instance_id": str(item.get("authored_instance_id")) if item.get("authored_instance_id") != null else "",
		"slot_cost": int(check.get("cost", tier_slot_cost(tier))),
		"is_quest_item": is_quest_item,
		"is_large_carry": bool(item.get("is_large_carry")),
		"loot_tag": str(item.get("loot_tag")),
		"mesh_path": str(item.get("mesh_path")),
		"carry_mesh_path": str(item.get("carry_mesh_path")),
		"objective_id": str(item.get("objective_id")),
		# H-M19: the carried entry preserves the authored fact/quest
		# provenance, not just the payout fields. The payout, stash filter
		# and ledger read these back; dropping them severed quest relics,
		# personal-quest routing and clue facts from the carried record.
		"fact_ids": fact_ids,
		"fact_params": fact_params,
		"fact_source": str(item.get("fact_source")),
		"personal_quest_id": str(item.get("personal_quest_id")),
		"authored_actor_class": str(item.get("authored_actor_class")),
		# #373: the hold-to-take gate must survive the carried record so a KO
		# drop can restore it on the world actor (display-case items).
		"requires_hold_take": bool(item.get("requires_hold_take")),
	}
	GameState.carried_tracking_active = true
	GameState.carried_loot.append(entry)
	# #381: remember every pickup this run so a later stash deposit can
	# still be named in the payout (deposit moves entries out of the bag).
	GameState.collected_loot_entries.append(entry.duplicate(true))
	GameState.add_loot(
		1,
		value,
		is_quest_item,
		str(item.get("objective_id")),
		str(item.get("authored_instance_id")) if item.get("authored_instance_id") != null else "",
	)
	GameState.notify_carried_loot_changed()
	# T05 capacity widget contract: every accepted pickup publishes used/max so
	# the bag gauge and the refusal share one source of truth.
	broadcast_capacity(actor)
	# W11-A: authored pickup VO. Major tier -> Player/PickupLoot/Major; a quest
	# relic -> the talking bag's MatchLootIsPickedUp; the first carried entry of
	# a run -> PlayerIsCarryingLoot. The director owns cooldowns and refuses an
	# authored triple the speaker never recorded.
	_vo_for_pickup(tier, is_quest_item, actor)
	check["entry"] = entry
	check["used"] = used_slots()
	return check


## W11-A pickup cues. Static-friendly: resolves the AudioManager autoload from
## the main loop like smoke_projectile does, and tolerates its absence (tests
## that call carry() without a tree keep working).
## Port-only: _vo_for_pickup() port VO-cue glue; cue keys cited at call sites
static func _vo_for_pickup(tier: String, is_quest_item: bool, actor: Node) -> void:
	var am: Node = _audio_manager()
	if am == null or not am.has_method("play_vo_cue"):
		return
	var pos: Variant = null
	if actor is Node3D and (actor as Node3D).is_inside_tree():
		pos = (actor as Node3D).global_position
	if is_quest_item:
		am.call("play_vo_cue", "match_loot_picked", pos)
		return
	if tier == "major":
		am.call("play_vo_cue", "loot_pickup_major", pos)
	if GameState.carried_loot.size() == 1:
		am.call("play_vo_cue", "carrying_loot", pos)


## Port-only: _audio_manager() port autoload lookup glue; UE has no Godot autoloads
static func _audio_manager() -> Node:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return null
	return (loop as SceneTree).root.get_node_or_null("AudioManager")


## Authored pickup prompt for a loot item. A full inventory reads the authored
## error line instead of an action the player cannot complete.
## Port-only: prompt_for() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func prompt_for(item: Node) -> String:
	var label: String = str(item.get("display_name"))
	if label == "":
		label = str(item.get("item_name"))
	var is_quest_item: bool = bool(item.get("is_quest_item"))
	var personal: String = str(item.get("personal_quest_id"))
	if personal != "":
		return InputGlyphs.prompt("interact", "Take %s" % label)
	if not bool(can_carry_item(item).get("ok", true)):
		return InputGlyphs.prompt("interact", refusal_text())
	if is_quest_item:
		return InputGlyphs.prompt("interact", "Take %s" % label)
	return InputGlyphs.prompt("interact", "Steal %s" % label)


## Keep the collected actor visible for the authored pickup beat, then free it.
## The actor leaves every gameplay group and stops monitoring immediately, so
## loot counts, thief vision and the economy audit never see a ghost pickup.
## Port-only: begin_linger() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func begin_linger(item: Node, seconds: float = -1.0) -> float:
	var delay: float = seconds if seconds >= 0.0 else actor_linger_s()
	item.set_meta("collected", true)
	item.set_meta("linger_s", delay)
	for group: String in PICKUP_GROUPS:
		if item.is_in_group(group):
			item.remove_from_group(group)
	if item is Area3D:
		var area := item as Area3D
		area.collision_layer = 0
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = false
	if item is CollisionObject3D:
		var body := item as CollisionObject3D
		body.collision_layer = 0
		body.collision_mask = 0
	if not item.is_inside_tree():
		item.queue_free()
		return delay
	var timer: SceneTreeTimer = item.get_tree().create_timer(maxf(delay, 0.0))
	timer.timeout.connect(func() -> void:
		if is_instance_valid(item):
			item.queue_free()
	)
	return delay


## Build the post-match payout record. Every authored field the shipped
## post-match UI reads is present: Original/Kept/Stashed and MoneyTaken.
##   score       = Kept x stealth multiplier (the shipped contract score)
##   money_taken = score + Stashed + Reward
## so an escape banks the full stealth-adjusted haul plus the stashed value,
## a capture keeps only Stashed, and free play banks the full haul per KF104
## (Contract Inactive Total Haul £4,635 incl. the flat £1,000 reward), once
## per match via the SaveSystem applied ledger.
## Steam: UTATLootInventoryComponent (TAT.hpp:10772) -
## BP_HasRoomForLootIdentifier/AuthorityTryPickupLootItem (TAT.hpp:10772 block)
static func build_payout(outcome: String, opts: Dictionary = {}) -> Dictionary:
	# D16: authored DifficultyToLootMultiplier (Easy 1 / Normal 2 / Hard 3).
	# Verified absent at pickup time: carry() banks the raw face value and
	# level spawning applies no difficulty scaling, and the generated
	# multiplier table had zero runtime consumers. Original/Kept/Stashed are
	# loot value and scale; the flat contract reward below does not.
	# C6 ghost leg: read run state through the live autoload NODE. The
	# bare `GameState` singleton identifier in a RefCounted static is
	# unbound (null) in --script suites until autoloads register, and
	# `GameState.carried_loot` then reads as 0 -- kept/score silently 0
	# while stashed (a set value) survives. _game_state_node() always
	# resolves the registered instance; in-game it is the same node.
	var gs: Node = _game_state_node()
	if gs == null:
		return {}
	var loot_mult: float = ProgressionScript.difficulty_loot_multiplier(int(gs.get("difficulty")))
	# Multiplier-bonus fields (UTATScoringSettings
	# Stashed/CarriedLootValueMultiplierBonus +0x38/+0x3C, DefaultGame.ini
	# 0.1/0.1, parsed at progression.gd:521-536) stay OUT of the payout
	# composition: the live-shipped observer (KF104, BREAKDOWN.md:219,
	# CALLOUT KF104_37m16s jpg) records Cash in Hand £2,845 + Stashed £790
	# + £1,000 = £4,635 with the carried HUD sum £2,845 intact at escape --
	# an applied x(1+0.1) leg multiplier would inflate Cash in Hand to
	# ~£3,130 and break the frame by hundreds. r2 (r2_receipts.md T3)
	# proves the fields exist and the values are CDO/BP-side, but no
	# native payout body or BP ubergraph consumer was ever isolated, and
	# the no-composition audit recording (audit3_economy.md: A2-I03,
	# "mechanism ... composition in native payout NEEDS-DEEPER") stands.
	# Read the fields only to assert they parse (counted-only), exactly as
	# pre-C6 builds did; see test_cycle4_c6_economy.gd item 4.
	var stashed_bonus: float = ProgressionScript.stashed_loot_value_multiplier_bonus()
	var carried_bonus: float = ProgressionScript.carried_loot_value_multiplier_bonus()
	var stashed: int = int(round(float(maxi(int(gs.get("stashed_loot_value")), 0)) * loot_mult))
	# Sprint Wave-3 W2 (audit 07 #14): Original = gross ever-collected
	# (never shrunk by KO drop); legacy staged runs without the counter
	# fall back to loot_value.
	var gross_v: Variant = gs.get("gross_ever_collected")
	var original_src: int = int(gross_v) if gross_v is int or gross_v is float else maxi(int(gs.get("loot_value")), 0)
	# Legacy staged runs (suites set loot_value directly, no add_loot):
	# gross stays 0 while loot_value carries the staged haul -- fall back.
	if original_src <= 0 and not bool(gs.get("carried_tracking_active")):
		original_src = maxi(int(gs.get("loot_value")), 0)
	var original: int = int(round(float(maxi(original_src, 0)) * loot_mult))
	var carried_total: int = carried_value()
	if not bool(gs.get("carried_tracking_active")):
		# Legacy/staged runs (and the headless suites) set loot_value directly:
		# treat the gross counter as the carried haul instead of dropping it.
		carried_total = maxi(int(gs.get("loot_value")), 0)
	carried_total = int(round(float(carried_total) * loot_mult))
	var ratio: float = kept_ratio(outcome)
	var kept: int = int(round(float(carried_total) * ratio))
	var stealth: float = float(gs.call("compute_stealth_bonus_multiplier"))
	# Multiplier bonuses stay counted-only (see above); kept/stashed ride
	# the difficulty multiplier alone.
	var score: int = int(round(float(kept) * stealth))
	var free_play: bool = bool(gs.get("free_play"))
	var complete: bool = bool(opts.get("objectives_complete", false))
	var reward: int = 0
	# A first-class Cleanout banks the haul but earns no contract reward: the
	# hosting contract was never played. Free play pays the reward too (KF104,
	# Contract Inactive, +£1,000) even though it never credits the contract, so
	# the payout gate is run_pays_contract_reward(), not run_credits_contract().
	if outcome == "escape" and complete and bool(gs.call("run_pays_contract_reward")):
		reward = contract_reward(str(gs.get("active_map_id")))
	var money_taken: int = score + stashed + reward
	var entries: Array = []
	for entry_v: Variant in _live_carried_loot():
		if entry_v is Dictionary:
			entries.append((entry_v as Dictionary).duplicate(true))
	# #381: stashed entries ride in the same list so last_match counts them
	# for Major/Minor Loot XP (KF104-KF105) exactly like carried entries.
	# The money math above is unchanged: score still prices the carried
	# haul only, stashed value already rides in money_taken via `stashed`.
	for entry_v: Variant in (gs.call("stashed_loot_entries") as Array):
		entries.append((entry_v as Dictionary).duplicate(true))
	# Match-id priority (07-44 + co-op same-peer hardening): an explicit
	# opts id wins; else the id already claimed for this run on GameState;
	# else this run's loot_run_id; else a mission|map|elapsed fallback made
	# unique by the serial. The resolved id is then claimed on GameState, so
	# a second same-peer settler (HUD abandon settle passes no match_id;
	# mission_controller _finish_run passes loot_run_id) reuses ONE id and
	# SaveSystem's applied ledger dedupes the second bank. Guarded get/set:
	# a staged/headless GameState without the field reads null and skips the
	# store instead of erroring.
	var has_claim_field: bool = "claimed_payout_match_id" in gs
	var claimed_v: Variant = gs.get("claimed_payout_match_id") if has_claim_field else null
	var claimed_id: String = str(claimed_v) if claimed_v is String else ""
	var match_id: String = str(opts.get("match_id", ""))
	if match_id == "":
		match_id = claimed_id
	if match_id == "":
		match_id = str(gs.get("loot_run_id"))
	if match_id == "":
		_match_id_fallback_serial += 1
		match_id = "%s|%s|%d|%d" % [
			str(gs.get("active_mission_id")),
			str(gs.get("active_map_id")),
			int(gs.get("elapsed_sec")),
			_match_id_fallback_serial,
		]
	if has_claim_field:
		gs.set("claimed_payout_match_id", match_id)
	return {
		"match_id": match_id,
		"mission_id": str(gs.get("active_mission_id")),
		"contract_order": int(gs.get("active_contract_order")),
		"map_id": str(gs.get("active_map_id")),
		"outcome": outcome,
		"original": original,
		"kept": kept,
		"stashed": stashed,
		"reward": reward,
		"score": score,
		"money_taken": money_taken,
		"stealth_mult": stealth,
		"loot_mult": loot_mult,
		# W2-T04: BPUI_PostMatchRackup EscapeOrderPlacement. -1 unless the
		# finisher assigned an escape order (capture/timeout never rank).
		"escape_order_placement": int(opts.get("escape_order_placement", -1)),
		# Counted-only: the authored bonus fields parse (0.1/0.1) but do not
		# scale the payout legs (KF104 exact-sum composition).
		"stashed_bonus": stashed_bonus,
		"carried_bonus": carried_bonus,
		"bonus_applied": false,
		"objectives_complete": complete,
		# Sprint Wave-3 W2 (audit 07): record the outcome faithfully. The old
		# `outcome != "escape"` mislabelled every non-escape (timeout, door
		# collapse) as "capture".
		"capture": outcome == "capture",
		"free_play": free_play,
		"applied": false,
		"banked": 0,
		"carried": entries,
	}


## Port-only: _find_hud() port scene/autoload lookup glue; no shipped counterpart
static func _find_hud(actor: Node) -> Node:
	var tree: SceneTree = null
	if actor != null and actor.is_inside_tree():
		tree = actor.get_tree()
	elif Engine.get_main_loop() is SceneTree:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var mission: Node = tree.get_first_node_in_group("mission")
	if mission != null:
		var h_v: Variant = mission.get("hud")
		if h_v is Node and is_instance_valid(h_v as Node):
			return h_v as Node
	return tree.get_first_node_in_group("hud")
