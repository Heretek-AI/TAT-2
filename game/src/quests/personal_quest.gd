extends RefCounted
## Spider personal quest: "The Theban Owl" (CLS_Personal_Spider_01..04).
##
## Static, scene-free controller over the authored expansion record
## `game/data/expansion/personal_spider.json` plus the SaveSystem record and
## GameState journal. `on_deploy` / `on_hub_enter` are the W1S runtime hooks the
## mission controller calls; the NPC actors and the modal line live in
## `npc_clue_actor.gd` / `npc_clue_dialogue.gd` and only call this API.
##
## Invariants (checked by tools/check_clue_quests.py and suite 86):
##   * stages only move forward one beat at a time;
##   * `03:Reminder` / `04:Renegade` / `ObjectiveComplete_*` are never granted;
##   * the Owl is held only while carrying and delivered from `delivered` on;
##   * `info`/`complete` require GotInfo and a delivered Owl;
##   * completion is a follow-up close, not a new fact.

const EXPANSION_PATH := "res://data/expansion/personal_spider.json"
const THIEF_ID := "spider"

static var _chain_cache: Dictionary = {}


## Parsed expansion record (cached; the file is tracked authored data).
## P0b parity-only: the whole Spider chain is TAT-2 expansion content, so
## `chain()` returns {} and every hook/plan below becomes inert. Default off
## keeps the authored record.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func chain() -> Dictionary:
	if not ParityGovernance.record_allowed(EXPANSION_PATH):
		return {}
	if not _chain_cache.is_empty():
		return _chain_cache
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EXPANSION_PATH))
	if parsed is Dictionary:
		_chain_cache = parsed as Dictionary
	else:
		push_error("[personal_quest] cannot read ", EXPANSION_PATH)
	return _chain_cache


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func stages() -> Array:
	return chain().get("stages", []) as Array


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func stage_index(stage: String) -> int:
	return stages().find(stage)


## Port-only: is_valid_stage() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func is_valid_stage(stage: String) -> bool:
	return stage_index(stage.strip_edges()) >= 0


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func fact_order() -> Array:
	return chain().get("fact_order", []) as Array


## Port-only: never_grant_fact_ids() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func never_grant_fact_ids() -> Array:
	return chain().get("never_grant_fact_ids", []) as Array


## True only for the seven authored chain facts; Reminder/Renegade and both
## ObjectiveComplete_* rows are refused even if a caller asks for them.
## Port-only: is_grantable() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func is_grantable(fact_id: String) -> bool:
	return fact_order().has(fact_id.strip_edges())


## The only fact ids the chain may ever grant (shell for runtime callers).
## Port-only: grantable_fact_ids() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func grantable_fact_ids() -> Array:
	return fact_order().duplicate()


## Clue sets whose first beat has not been reached yet: the later runtime
## should not distribute these from the contract clue pass. A set is released
## as soon as any of its beats is current (CLS_01 spans intro/letter/electrotype
## but its Library note exists from the intro deploy).
## Port-only: suppressed_clue_sets() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func suppressed_clue_sets(stage: String) -> Array:
	var first_beat: Dictionary = {}
	for beat_v: Variant in chain().get("beats", []) as Array:
		if not (beat_v is Dictionary):
			continue
		var beat: Dictionary = beat_v as Dictionary
		var set_name: String = str(beat.get("clue_set", ""))
		if set_name == "":
			continue
		var beat_index: int = stage_index(str(beat.get("stage", "")))
		if not first_beat.has(set_name) or beat_index < int(first_beat[set_name]):
			first_beat[set_name] = beat_index
	var current: int = stage_index(stage)
	var out: Array = []
	for set_name: String in first_beat.keys():
		if int(first_beat[set_name]) > current:
			out.append(set_name)
	return out


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func beat_for(stage: String) -> Dictionary:
	for beat_v: Variant in chain().get("beats", []) as Array:
		if beat_v is Dictionary and str((beat_v as Dictionary).get("stage", "")) == stage:
			return (beat_v as Dictionary).duplicate(true)
	return {}


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func next_stage(stage: String) -> String:
	var beat: Dictionary = beat_for(stage)
	return str(beat.get("on_complete", ""))


# --- Autoload access -------------------------------------------------------


## Port-only: _autoload() port autoload lookup glue; UE has no Godot autoloads
static func _autoload(node_name: String) -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("/root/" + node_name)


## Port-only: _save() port save/state seam (autoload); no shipped counterpart
static func _save() -> Node:
	return _autoload("SaveSystem")


## Port-only: _state() port save/state seam (autoload); no shipped counterpart
static func _state() -> Node:
	return _autoload("GameState")


## Port-only: _thief_id() port thief-id normaliser; no shipped counterpart
static func _thief_id(thief_id: String) -> String:
	var clean: String = thief_id.strip_edges().to_lower()
	return clean if clean != "" else THIEF_ID


## Persisted record for a thief (blank = Spider). Never empty when SaveSystem
## is available; a scene-free test can pass an explicit thief id.
## Port-only: entry_for() port glue - no shipped UFunction counterpart verified; behaviour anchor in
## file header
static func entry_for(thief_id: String = "") -> Dictionary:
	var ss: Node = _save()
	if ss == null or not ss.has_method("get_personal_quest"):
		return { "stage": "", "owl": "none", "facts": [] }
	return ss.call("get_personal_quest", _thief_id(thief_id)) as Dictionary


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func stage_for(thief_id: String = "") -> String:
	return str(entry_for(thief_id).get("stage", ""))


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func owl_for(thief_id: String = "") -> String:
	return str(entry_for(thief_id).get("owl", "none"))


## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func facts_for(thief_id: String = "") -> Array:
	return entry_for(thief_id).get("facts", []) as Array


## Re-journal the persisted facts through GameState (used by reset_run and by
## a test that wants to prove personal facts survive a deploy).
## Port-only: hydrate_facts() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func hydrate_facts() -> int:
	var gs: Node = _state()
	if gs == null or not gs.has_method("hydrate_personal_facts"):
		return 0
	return int(gs.call("hydrate_personal_facts"))


# --- Chain transitions -----------------------------------------------------


## Start the chain on the first Guildhall deploy (contract or free play).
## `start_when_completed_contract` is 0, so it is independent of progression.
## Port-only: should_start() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func should_start(map_id: String, thief_id: String = "") -> bool:
	if not ParityGovernance.record_allowed(EXPANSION_PATH):
		return false
	if map_id != str(chain().get("start_map_id", "guildhall")):
		return false
	return stage_for(thief_id) == ""


## Authored owner of this chain ("spider"). Drives the runtime guard below.
## Port-only: character_id() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
static func character_id() -> String:
	return str(chain().get("save_thief_key", THIEF_ID))


## Thief used by the runtime hooks: an explicit id wins (QA/tests), then the
## live GameState thief, then the schema default. Never mutates the record.
## Port-only: runtime_thief() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func runtime_thief(thief_id: String = "") -> String:
	if thief_id.strip_edges() != "":
		return _thief_id(thief_id)
	var gs: Node = _state()
	if gs != null:
		var live: String = str(gs.get("thief_id")).strip_edges().to_lower()
		if live != "":
			return live
	return THIEF_ID


## Deploy hook (mission_controller calls this before the level load).
##
##   first Guildhall deploy (contract or free play) -> intro
##   pending electrotype messages -> delivered by the Den or the next deploy
##   Guildhall deploy while `electrotype` -> located (the Owl is pinned)
##
## Other maps only flush pending messages; the chain never starts there. The
## Spider-only guard means a Chameleon deploy is a no-op. Every transition is
## the existing one-beat `record()` call, so re-running a deploy is idempotent.
## Returns {ok, reason, map_id, previous, stage, transitions[], plan[]}.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func on_deploy(map_id: String, thief_id: String = "") -> Dictionary:
	if not ParityGovernance.record_allowed(EXPANSION_PATH):
		return {
			"ok": true,
			"reason": "parity_only",
			"map_id": map_id,
			"previous": "",
			"stage": "",
			"transitions": [] as Array,
			"plan": [] as Array,
		}
	var thief: String = runtime_thief(thief_id)
	var out: Dictionary = {
		"ok": true,
		"reason": "ok",
		"map_id": map_id,
		"previous": stage_for(thief),
		"stage": stage_for(thief),
		"transitions": [] as Array,
		"plan": [] as Array,
	}
	if thief != character_id():
		out["reason"] = "not_spider"
		return out
	var transitions: Array = []
	var start_map: String = str(chain().get("start_map_id", "guildhall"))
	if map_id == start_map and stage_for(thief) == "":
		transitions.append(record("intro", thief))
	if stage_for(thief) == "letter":
		transitions.append(deliver_pending_messages(thief))
	if map_id == start_map and stage_for(thief) == "electrotype":
		transitions.append(record("located", thief))
	out["stage"] = stage_for(thief)
	out["transitions"] = transitions
	out["plan"] = spawn_plan(map_id, thief)
	return out


## Hub hook (mission_controller calls this when the Den is set up): pending
## electrotype messages arrive at the Den. Safe to call on every hub entry and
## after the same deploy already flushed them.
## Returns {ok, reason, previous, stage, granted[]}.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func on_hub_enter(thief_id: String = "") -> Dictionary:
	if not ParityGovernance.record_allowed(EXPANSION_PATH):
		return {
			"ok": true,
			"reason": "parity_only",
			"previous": "",
			"stage": "",
			"granted": [] as Array,
		}
	var thief: String = runtime_thief(thief_id)
	var previous: String = stage_for(thief)
	if thief != character_id():
		return {
			"ok": true,
			"reason": "not_spider",
			"previous": previous,
			"stage": previous,
			"granted": [],
		}
	var result: Dictionary = deliver_pending_messages(thief)
	return {
		"ok": bool(result.get("ok", false)),
		"reason": str(result.get("reason", "")),
		"previous": previous,
		"stage": stage_for(thief),
		"granted": result.get("granted", []) as Array,
	}


## Grant one beat's facts to the journal and the save record. Returns the new
## ids this call actually added (idempotent: re-running a beat adds nothing).
## Port-only: _grant_beat_facts() port grant glue over save/journal records; no shippe
static func _grant_beat_facts(stage: String, thief_id: String) -> Array:
	var granted: Array = []
	var ss: Node = _save()
	var gs: Node = _state()
	var beat: Dictionary = beat_for(stage)
	for fact_v: Variant in beat.get("grants", []) as Array:
		if not (fact_v is String):
			continue
		var fact_id: String = str(fact_v).strip_edges()
		if not is_grantable(fact_id):
			continue
		var added: int = 0
		if ss != null and ss.has_method("add_personal_quest_facts"):
			added = int(ss.call("add_personal_quest_facts", _thief_id(thief_id), [fact_id]))
		if (gs != null
				and gs.has_method("grant_fact")
				and not bool(gs.call("has_clue_fact", fact_id))):
			gs.call("grant_fact", fact_id, {}, "personal_quest")
		if added > 0:
			granted.append(fact_id)
	return granted


## Apply a beat's Owl state after its facts, in the one order normalization
## accepts (the stage must already be at/after the state it implies).
## Port-only: _apply_beat_owl() Godot state-application glue; no shipped UFunction cou
static func _apply_beat_owl(stage: String, thief_id: String) -> void:
	var ss: Node = _save()
	if ss == null or not ss.has_method("set_personal_quest_owl"):
		return
	var beat: Dictionary = beat_for(stage)
	var owl: String = str(beat.get("owl", "none"))
	if owl == "":
		return
	ss.call("set_personal_quest_owl", _thief_id(thief_id), owl)


## Advance one beat. `stage` must be the next stage after the current one (or
## the current one, which is an idempotent no-op). Returns
## {ok, previous, stage, granted, reason}. The caller owns when a beat is
## eligible (deploy, note read, Den message delivery, conversation close).
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func record(stage: String, thief_id: String = "") -> Dictionary:
	var clean: String = stage.strip_edges()
	if not is_valid_stage(clean) or clean == "":
		return { "ok": false, "reason": "invalid_stage", "stage": stage_for(thief_id) }
	var current: String = stage_for(thief_id)
	if current == clean:
		return {
			"ok": true,
			"reason": "already",
			"previous": current,
			"stage": current,
			"granted": [],
		}
	if stage_index(clean) != stage_index(current) + 1:
		return {
			"ok": false,
			"reason": "out_of_order",
			"previous": current,
			"stage": current,
			"granted": [],
		}
	# Kill-switch: never let a caller grant the dropped rows by stage name.
	if not beat_for(clean).is_empty():
		for fact_v: Variant in (beat_for(clean).get("grants", []) as Array):
			if never_grant_fact_ids().has(str(fact_v)):
				return {
					"ok": false,
					"reason": "suppressed_fact",
					"previous": current,
					"stage": current,
					"granted": [],
				}
	var granted: Array = _grant_beat_facts(clean, thief_id)
	_apply_beat_owl(clean, thief_id)
	var ss: Node = _save()
	if ss != null and ss.has_method("set_personal_quest_stage"):
		ss.call("set_personal_quest_stage", _thief_id(thief_id), clean)
	# SaveSystem may have auto-advanced from the granted facts (e.g. HandedOff
	# implies delivered); report the stored stage, not the request.
	return {
		"ok": true,
		"reason": "advanced",
		"previous": current,
		"stage": stage_for(thief_id),
		"granted": granted,
	}


## Pending electrotype messages: letter -> electrotype on the Den return or the
## next deploy. Safe to call repeatedly.
## Port-only: deliver_pending_messages() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func deliver_pending_messages(thief_id: String = "") -> Dictionary:
	var current: String = stage_for(thief_id)
	if stage_index(current) >= stage_index("electrotype"):
		return { "ok": true, "reason": "already", "stage": current, "granted": [] }
	if current != "letter":
		return { "ok": false, "reason": "not_pending", "stage": current, "granted": [] }
	return record("electrotype", thief_id)


## Take the Owl: located -> carrying, owl held.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func acquire_owl(thief_id: String = "") -> Dictionary:
	var current: String = stage_for(thief_id)
	if stage_index(current) >= stage_index("carrying"):
		return { "ok": true, "reason": "already", "stage": current, "granted": [] }
	if current != "located":
		return { "ok": false, "reason": "not_located", "stage": current, "granted": [] }
	return record("carrying", thief_id)


## Hand the Owl to the courier: carrying -> delivered, owl delivered,
## 03:HandedOff granted.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func deliver_owl(thief_id: String = "") -> Dictionary:
	var current: String = stage_for(thief_id)
	if stage_index(current) >= stage_index("delivered"):
		return { "ok": true, "reason": "already", "stage": current, "granted": [] }
	if current != "carrying":
		return { "ok": false, "reason": "not_carrying", "stage": current, "granted": [] }
	return record("delivered", thief_id)


## Talk to the Old Manor informant: delivered -> info, 04:GotInfo granted.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func deliver_info(thief_id: String = "") -> Dictionary:
	var current: String = stage_for(thief_id)
	if stage_index(current) >= stage_index("info"):
		return { "ok": true, "reason": "already", "stage": current, "granted": [] }
	if current != "delivered":
		return { "ok": false, "reason": "not_delivered", "stage": current, "granted": [] }
	return record("info", thief_id)


## Close the 04 follow-up: info -> complete. No fact is granted; `complete` is
## a follow-up flag, not a journal entry.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func close_info(thief_id: String = "") -> Dictionary:
	var current: String = stage_for(thief_id)
	if current == "complete":
		return { "ok": true, "reason": "already", "stage": current, "granted": [] }
	if current != "info":
		return { "ok": false, "reason": "not_info", "stage": current, "granted": [] }
	return record("complete", thief_id)


# --- Spawn pins ------------------------------------------------------------


## Anchors active for a map at the current stage **for one thief**. A
## non-Spider thief always gets an empty plan, even if its record somehow holds
## a stage (the record is per thief, the chain is Spider's). Each record is the
## authored anchor plus `active` (true) and `current_stage`; the runtime grounds
## the pin and uses `fallbacks` only when the primary actor is absent/occupied.
## No position is invented here: every pos is a producer pin.
## Steam: CLS_Personal_Spider_01..04
## (extracted/json/Gameplay/Clues/ClueSets/Character/Spider/01/CLS_Personal_Spider_01.json)
static func spawn_plan(map_id: String, thief_id: String = "") -> Array:
	var thief: String = runtime_thief(thief_id)
	if thief != character_id():
		return []
	var current: String = stage_for(thief)
	var out: Array = []
	for anchor_v: Variant in chain().get("anchors", []) as Array:
		if not (anchor_v is Dictionary):
			continue
		var anchor: Dictionary = (anchor_v as Dictionary).duplicate(true)
		if str(anchor.get("map_id", "")) != map_id:
			continue
		var stages_v: Variant = anchor.get("stages", [])
		if not (stages_v is Array) or not (stages_v as Array).has(current):
			continue
		anchor["active"] = true
		anchor["current_stage"] = current
		out.append(anchor)
	return out


## Convenience: the active pin with a given id for a thief, or {} when the
## beat/map is wrong (e.g. the informant on the Guildhall map, or a non-Spider).
## Port-only: anchor() port glue - no shipped UFunction counterpart verified; behaviour anchor in
## file header
static func anchor(map_id: String, anchor_id: String, thief_id: String = "") -> Dictionary:
	for rec_v: Variant in spawn_plan(map_id, thief_id):
		if str((rec_v as Dictionary).get("id", "")) == anchor_id:
			return rec_v as Dictionary
	return {}
