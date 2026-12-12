extends Node
## Global run state: selected thief, contract, difficulty, loot, stealth ratings.

signal loot_changed(collected: int, needed: int, value: int)
## Carried inventory (W7S-S2). The HUD tickers are deferred; these signals are
## the wiring point (used slots, capacity, carried face value) and stash change.
signal carried_loot_changed(used_slots: int, max_slots: int, carried_value: int)
signal stash_changed(stashed_value: int)
signal objective_completed()
signal state_changed(new_state: String)
signal objectives_updated()
signal mission_letter_requested(title: String, intro_text: String)
signal clue_facts_changed()
signal knockout_count_changed(count: int)
signal knockout_positions_changed(positions: Array)
## Emitted when a chambers vault door finishes its slide timeline (B1 #334).
## `vault_door.gd` notifies through this signal so `hud.gd` needs no B1 edit.
signal vault_opened(door_id: String)
## Emitted when the two-phase run clock changes phase (main -> endgame ->
## resolved). HUD/pause screens may poll GameState.phase instead; the signal is
## for QA and future listeners.
signal phase_changed(new_phase: String)

enum Difficulty {
	NOVICE = 1,
	THIEF = 2,
	MASTER_THIEF = 3,
}

## Two-phase run clock (W7E). The main window is the mission row's authored
## match duration (LootTheRoom 3300 s = 55:00); completing the objectives
## summons the escape doors and starts the endgame window (KF13 override
## 1200 s = 20:00 for LootTheRoom, authored QG values for other missions).
const PHASE_MAIN: String = "main"
const PHASE_ENDGAME: String = "endgame"
const PHASE_RESOLVED: String = "resolved"
## Authored endgame ladder rung count - 1 (see reset_run). Asserted by
## test_w9_progression.gd against Progression.ladder_size().
const LADDER_INDEX_MAX: int = 2

var thief_id: String = "spider" # spider (Nisha) | chameleon (Cotter)
## Optional player-chosen handle. Blank means "no explicit handle": the HUD
## portrait plate, ledger and prep screen then show the authored thief title
## ("The Spider" / "The Chameleon"). SaveSystem owns the persisted,
## type-validated copy (SaveSystem.set_player_name() is the API).
var player_name: String = ""
## LEGACY lossy mirror (short names such as "BowlerA"), nothing reads it. The
## authored tags live in SaveSystem.equipped_loadout and are exposed through
## active_outfit()/outfit_tag() below (RE-N-10); wardrobe_ui still writes these
## three and T05 should drop those writes (recorded as a doc correction).
var outfit_body: String = "Default"
var outfit_head: String = "Default"
var calling_card: String = "Default"
var difficulty: int = Difficulty.NOVICE
var active_contract_order: int = 2
var active_map_id: String = "old_manor"
var active_mission_id: String = ""
var active_mission_mode: String = "Solo"

## Free-play ("Contract Inactive") mode: a Guildhall Cleanout run with no
## active contract. Hosted on the existing Guildhall contract order (2) so the
## shipped 16-contract tables and the Den hub's `order <= 1` semantics are
## untouched; contract 2 is also the order the prep UI already resolves to the
## LootTheRoom row for the Guildhall map (matching[2 % 3]).
const FREE_PLAY_CONTRACT_ORDER: int = 2
const FREE_PLAY_MISSION_ID: String = "Mission.Guildhall.LootTheRoom"

var free_play: bool = false
## reset_run() clears the live run fields (including free_play and
## active_mission_id on a map change), so the mode choice is staged here and
## republished by reset_run. Prep and the QA autostart set these; the deploy
## closure re-stages them around its own reset_run call.
var free_play_pending: bool = false
var pending_mission_id: String = ""
## First-class Cleanout deploy (Phase 3B.5): the authored side-mission row runs
## with free_play=false so the haul is banked normally, but the hosting contract
## is NOT credited (record_contract_complete records a noisy no-XP outcome but
## writes no XP and no completion row; no contract reward). Staged
## across the map-change reset exactly like free play.
var cleanout_run: bool = false
var cleanout_pending: bool = false
var pending_cleanout_mission_id: String = ""
# Run-selection state used by SV_* scene variants.
var active_map_seed: int = 0
var active_scene_variants: Array[String] = []

## RE-N-16: `active_match_mode` (a never-written "solo|coop_host|coop_client"
## duplicate of active_mission_mode's "Solo|Co-op" UI label) was removed here.
## The live mode label is active_mission_mode, owned by the contract table.

## Canonical identity accessor (contract name); keeps thief_id as the store.
var active_thief_id: String:
	get:
		return thief_id
	set(value):
		thief_id = value

var state: String = "menu" # menu | hub | playing | paused | victory | escaped | failed
var elapsed_sec: float = 0.0
var run_time_limit: float = 0.0 # main-phase match timer seconds; 0 = unlimited (FTUE/tutorial/expansion)
## W7E two-phase clock. `phase` is main until the objectives complete, then
## endgame while the summoned doors are open, then resolved once the run is
## banked/failed. Each phase owns its own elapsed counter so only the active
## phase ticks (the main clock freezes when the doors open).
var phase: String = PHASE_MAIN
var endgame_time_limit: float = 0.0 # endgame door window seconds; 0 = unlimited
var endgame_elapsed: float = 0.0
## Authored BP_EscapePoint markers spawned for this run, one record per marker:
## {index, authored, position, grounded, connected, activated, expired, gate}.
var escape_markers: Array[Dictionary] = []
## Peer ids that have already extracted this run (host-once local transport).
var extracted_players: Array[int] = []
var loot_collected: int = 0
var loot_needed: int = 0 # LEGACY compat for loot_changed/snapshots only; the live threshold is loot_goal.
## Carried haul value (display + objective progress). Stashing moves carried
## entries to stashed_loot_value; a KO drop subtracts. Sprint Wave-3 W2
## (audit 07 P1 #14): this counter is NOT the post-match Original -- Original
## is gross_ever_collected below (KF100 £4,855 -> £0 carried, KF101
## re-collect must not double-count into Original).
var loot_value: int = 0
## Gross ever-collected value this run (post-match Original field).
## Monotonically increasing: never subtracted by stash or KO drop, and
## per-instance idempotent -- KF101 re-collects the SAME physical loot
## after a KO drop (KF100), so a re-pickup of an already-counted instance
## must NOT advance gross again (pinned by
## tests/test_cycle4_c5_gross_original.gd). `gross_counted_instances`
## holds every authored instance id already folded into gross this run;
## instance-less pickups (guard pickpocket path) always count.
var gross_ever_collected: int = 0
var gross_counted_instances: Array[String] = []
var loot_goal: int = 0
## Carried loot (W7S-S2): one entry per carried item, written by
## src/interact/loot_inventory.gd. Slots are 12 (authored
## TATLootInventoryComponent.InventorySlotMaxCapacity); a major entry costs 3.
var carried_loot: Array[Dictionary] = []
## False until the first tracked pickup. Staged/legacy runs that only set
## loot_value are paid from the gross counter (see LootInventory.build_payout).
var carried_tracking_active: bool = false
## Value already deposited in a stash; always kept at match end.
var stashed_loot_value: int = 0
## Every entry picked up this run, in pickup order (#381). LootInventory.carry
## appends here; a KO drop removes its dropped entries. Entries deposited in
## a stash stay listed, so stashed_loot_entries() can still name them for the
## payout/XP record after they leave carried_loot.
var collected_loot_entries: Array[Dictionary] = []
## Payout id for this run (idempotent SaveSystem.bank_payout key).
var loot_run_id: String = ""
## First match_id claimed for this run by LootInventory.build_payout. Two
## same-peer settlers on the same run (HUD abandon settle + mission
## controller _finish_run) reuse this one id so SaveSystem's applied ledger
## dedupes the second bank. Cleared with loot_run_id in reset_run.
var claimed_payout_match_id: String = ""
## Last built payout record (UI/read-only mirror of SaveSystem.last_match).
var last_payout: Dictionary = {}

static var _loot_run_serial: int = 0
## Per-process discriminator for loot_run_id (F-ALPHA-01/A17): the serial
## resets on every process restart, so two runs in the same wall-clock
## second on the same map would otherwise mint the same id and the second
## payout would be rejected as a duplicate. The token is drawn once per
## process, keeping ids unique across restarts without a saved counter.
static var _loot_run_token: int = -1

var mission_objectives: Array[Dictionary] = []
var contract_title: String = ""
var contract_intro: String = ""
var stolen_keys: Array[String] = []

## Shipped item names (authored text tables), not the extracted mesh/icon
## family: the pickpocketed constable key reads "Guildhall Key" (S22/KF25),
## the Old Manor key "Elway Manor Key", and the safe/lock keys "Vault Key".
## Unknown ids still render, title-cased, instead of vanishing.
const STOLEN_KEY_NAMES: Dictionary = {
	"key_guildhall": "Guildhall Key",
	"key_manor": "Elway Manor Key",
	"key_vault": "Vault Key",
}

## Journal of authored clue facts learned this run (see GameData.clue_facts).
## Ordinary facts dedupe by fact id; templated Set.Location facts dedupe by
## fact id + the quest item that supplied {item}/{Location}. This is run state
## only — the save schema is untouched.
var clue_facts: Array[Dictionary] = []
var quest_item_acquired: bool = false
var ever_spotted: bool = false
var ever_chased: bool = false
var takedowns: int = 0
## Steam full-mission knockout loop (SF-01, #333): knockouts never end the run.
## Each KO increments this counter and records its death position; the HUD
## paints one compass skull POI per recorded death (BP_KOIndicator,
## KF056/KF067 — shipped presentation is per-death POI markers with distance
## labels, not a counter). Both survive until reset_run. Stashed value is
## kept; carried loot drops into the world via drop_carried_loot_for_knockout().
var knockout_count: int = 0
var knockout_positions: Array[Vector3] = []
var player_light_visibility: float = 0.2 # 0.0 shadow .. 1.0 bright


## Player-facing handle used by the HUD portrait plate, the ledger and the
## mission-prep nameplate. An explicit non-empty saved handle wins; otherwise
## the authored title for the active thief is shown. The shipped footage's
## audience is a named player, never the capture machine's Steam persona.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func player_display_name() -> String:
	var explicit: String = player_name.strip_edges()
	if explicit != "":
		return explicit
	var source: String = "The Chameleon" if thief_id == "chameleon" else "The Spider"
	var loc: Node = get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", source))
	return source


## ---------------------------------------------------------------------------
## Authored cosmetic + co-op provenance contracts (RE-N-10, RE-N-12).
## ---------------------------------------------------------------------------

## Equipped-cosmetic slots, in the save's equipped_loadout order.
const OUTFIT_SLOTS: Array[String] = ["head", "body", "calling_card"]
## Per-thief base skeletal meshes, each verified present on disk. The Cotter
## (Chameleon) meshes live directly under Skin/Base/ — there is no Dyn/ folder,
## and the transport's old "..._Dyn__Body_NoPostProcABP.glb" Cotter candidate
## never existed (which is why the remote visual fell back to a capsule).
const THIEF_BASE_MESHES: Dictionary = {
	"spider": {
		"body": "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/Dyn/SK_ThiefNisha_Dyn__Body_NoPostProcABP.glb",
		"head": "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/Dyn/SK_ThiefNisha_Dyn__Head.glb",
		"body_1p": "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/SK_ThiefNisha__BodyUpper.glb",
	},
	"chameleon": {
		"body": "res://assets/ue/Content/Art/Animation/ThiefCotter/Skin/Base/SK_ThiefCotter__Body.glb",
		"head": "res://assets/ue/Content/Art/Animation/ThiefCotter/Skin/Base/SK_ThiefCotter__Head.glb",
		"body_1p": "res://assets/ue/Content/Art/Animation/ThiefCotter/Skin/Base/SK_ThiefCotter__BodyUpper.glb",
	},
}
## Thief ids with authored DT_CharacterOutfitsMetadata rows. "moth" (TAT-2) has
## no authored row, so it renders on the Spider skeleton until it has one.
const OUTFIT_THIEVES: Array[String] = ["spider", "chameleon"]


## The active thief's equipped cosmetics as authored outfit tags. This is the
## contract the world character (T04-ANIM) and the HUD must read; the legacy
## outfit_* fields above are a short-name mirror with no reader.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func active_outfit() -> Dictionary:
	return {
		"head": outfit_tag("head"),
		"body": outfit_tag("body"),
		"calling_card": outfit_tag("calling_card"),
	}


## One slot's authored outfit tag ("Outfit.<Thief>.<Slot>.<Row>"). A fresh save
## stores "" per slot, so the authored Default row is returned rather than a
## blank: every value is a real DT_CharacterOutfitsMetadata row, never a short
## name. An unknown slot returns "".
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func outfit_tag(slot: String) -> String:
	var clean: String = slot.strip_edges().to_lower()
	if not OUTFIT_SLOTS.has(clean):
		return ""
	var tag: String = ""
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss != null and ss.has_method("get_loadout"):
		var lo: Dictionary = ss.call("get_loadout", _outfit_thief_id()) as Dictionary
		tag = str(lo.get(clean, "")).strip_edges()
	if tag != "":
		return tag
	return "Outfit.%s.%s.Default" % [_outfit_thief_id().capitalize(), _outfit_slot_name(clean)]


## Port-only: _outfit_thief_id() port outfit-id helper over GameState data; no shipped counterpart
func _outfit_thief_id() -> String:
	return thief_id if OUTFIT_THIEVES.has(thief_id) else "spider"


## Port-only: _outfit_slot_name() port outfit-id helper over GameState data; no shipped counterpart
func _outfit_slot_name(slot: String) -> String:
	match slot:
		"body":
			return "Body"
		"calling_card":
			return "CallingCard"
	return "Head"


## Base mesh for the active thief: "body" (3P), "head" or "body_1p" (viewmodel
## torso). An unknown thief id falls back to the Spider skeleton so the world
## never renders nothing.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func thief_base_mesh(kind: String = "body") -> String:
	var entry: Variant = THIEF_BASE_MESHES.get(_outfit_thief_id(), null)
	if entry is Dictionary:
		return str((entry as Dictionary).get(kind.strip_edges().to_lower(), ""))
	return ""


## Co-op provenance record (RE-N-12). The shipped build authors the multiplayer
## stack — BP_TATPvEGameMode / BP_TATPvPGameMode, the lobby map, the session UI
## and the DT_PlayerExperience row XP.Cooperative ("Co-op Bonus") — so co-op is
## a shipped feature whose *transport* is the TAT-2-invented part. The record is
## a tracked expansion file so UI copy and reports read one label source.
const COOP_PROVENANCE_PATH := "res://data/expansion/coop_provenance.json"

var _coop_provenance: Dictionary = {}


## P0b parity-only governance mirror (`TAT2_PARITY_ONLY=1`, default off).
## A parity-only build keeps shipped behaviour and drops TAT-2 additions; the
## single switch lives in `ParityGovernance` so every reader agrees.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func parity_only() -> bool:
	return ParityGovernance.enabled()


## Shipped `[EnvironmentConfig] DefaultEnvironment` value (reap-cheap (b)):
## `Dev` per DefaultGame.ini:859, parsed by tools/parse_project_ini.py into
## `project_settings.json:/environment/default_environment`. This is the
## shipped DEFAULT, not the selected environment: the TATEnvironmentConfig
## loader/selector semantics are STILL_UNVERIFIED (no header/asset; no per-env
## overlay is merged into the Defaults — BackendAddress/GA keys absent;
## `Prod` adds ShowEnvironment=False, candidate only). Empty string means the
## generated settings are missing/unreadable — no default is invented here.
## Steam: extracted/raw/TAT/Config/DefaultGame.ini:858-859 ([EnvironmentConfig])
## Port-only: port reader glue over generated project_settings.json; no shipped
## Script accessor for this ini key
func default_environment() -> String:
	if FileAccess.file_exists("res://data/generated/project_settings.json"):
		var parsed: Variant = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/generated/project_settings.json")
		)
		if parsed is Dictionary:
			var env_block: Variant = (parsed as Dictionary).get("environment", null)
			if env_block is Dictionary:
				var value: Variant = (env_block as Dictionary).get("default_environment", null)
				if value is String:
					return str(value)
	return ""


## STILL_UNVERIFIED: UTATVersionV2 build values (reap-cheap (a)). The 8
## getters are proven at tools/ue4ss/output/CXXHeaderDump/TATVersionV2.hpp:7-14
## (GetBuildVersionString/Minor/Major/Number/Date/ChangelistNumber/
## BranchDescriptor/Branch; no return types/fields in dump) and the Management
## screen's BuildInfo block consumes GetBuildVersionString->Conv_StringToText
## (extracted/json/UI/Management/BPUI_ManagementScreen.json [5]/[13], slot 2 of
## the footer). Values are absent from all extracted ini/json (baked at
## build/cook time); UE GeneralProjectSettings.ProjectVersion=0.0.0.1
## (DefaultGame.ini:20, already general.project_version) is a different
## system and must not be presented as a V2 value. No accessor returning an
## invented build string exists here; the BuildInfo consumer seam is
## game/src/ui/hud.gd (outside this team's scope).
##
## reap-cheap (c)/(d) dispositions (no behaviour wired):
## - OSEMetrics: subsystem + -MetricsPort=/-MetricsFileOutput= parser proven
##   (OSEMetrics.hpp:4-19; r2wave agent_065:38-40 registration 0x144906460,
##   stat exporter 0x14490a530, parser 0x1449101b0); zero ini config shipped,
##   CDO defaults unknown — shipped emission/enablement UNPROVEN, nothing wired.
## - OSEScheduler: dump-only (OSEScheduler.hpp:4-10, 12 lines, no API);
##   UTATKnowledgeComponent.UseScheduler authored true (TAT.hpp:10439;
##   extracted/json/AI/Controllers/AIC_Civilian.json:207,
##   AIC_GuardBase.json:330); scheduling semantics STILL_UNVERIFIED — absent.
## Dossier: docs/loop/cycle6/reap-cheap-re.md sections (a),(c),(d).
##
## True unless the parity-only build excludes the TAT-2-invented ENet
## transport. Co-op itself is shipped (coop_provenance().expansion is false);
## only the transport is port content, so this is the co-op exclusion surface.
## Port-only: port seam: transport invented return-false today (see doc comment); no shipped
## co-op transport function
func coop_transport_available() -> bool:
	return ParityGovernance.coop_transport_allowed()


## Port-only: port seam: expansion/provenance classification of the invented transport; no
## shipped counterpart
func coop_provenance() -> Dictionary:
	if _coop_provenance.is_empty():
		if FileAccess.file_exists(COOP_PROVENANCE_PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(COOP_PROVENANCE_PATH))
			if parsed is Dictionary:
				_coop_provenance = (parsed as Dictionary).duplicate(true)
		if _coop_provenance.is_empty():
			# Fail closed on the label: co-op is still not expansion content.
			_coop_provenance = { "expansion": false, "transport_invented": true, "shipped": {} }
	return _coop_provenance.duplicate(true)


## True only when the provenance record says the feature is TAT-2 expansion.
## Today it is always false: the transport is invented, the feature is shipped.
## Port-only: port seam: expansion classification (TAT2_PARITY_ONLY); no shipped counterpart by
## construction
func coop_is_expansion() -> bool:
	return bool(coop_provenance().get("expansion", false))


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func reset_run(contract_order: int, map_id: String, run_seed: int = -1) -> void:
	var prev_phase: String = phase
	active_contract_order = contract_order
	active_mission_id = ""
	active_map_id = map_id
	# RE-N-14: the scene-variant seed belongs to the run, not the process.
	# Derived here (single derivation point) from map+contract so every entry
	# path (contract, free play, post-capture return, tutorial) gets a
	# deterministic non-zero seed. run_seed > 0 overrides.
	if run_seed > 0:
		active_map_seed = run_seed
	else:
		active_map_seed = _run_seed_for(map_id, contract_order)
	if active_map_seed == 0:
		active_map_seed = 1
	active_scene_variants = []
	free_play = false
	if free_play_pending:
		free_play = true
		if pending_mission_id != "":
			active_mission_id = pending_mission_id
	cleanout_run = false
	if cleanout_pending:
		cleanout_run = true
		if pending_cleanout_mission_id != "":
			active_mission_id = pending_cleanout_mission_id
	# Normal (non-free-play, non-cleanout) deploy staging: a mission id staged
	# across the reset (Den deploy, plain launch, tutorial, autostart) is restored
	# here even when the map does not change, so a same-map redeploy cannot
	# inherit the previous run's mission row.
	if not free_play_pending and not cleanout_pending and pending_mission_id != "":
		active_mission_id = pending_mission_id
	elapsed_sec = 0.0
	run_time_limit = 0.0
	phase = PHASE_MAIN
	endgame_time_limit = 0.0
	endgame_elapsed = 0.0
	# W9-P1: snapshot the 0-based difficulty index for the authored endgame
	# ladder (project_settings.project.endgame_durations_by_difficulty =
	# [1200, 600, 300]). GameData.get_mission_endgame_seconds(mission_id) reads
	# it when its caller passes no index, which is exactly what
	# mission_controller._apply_run_clock() does — so the ladder reaches the run
	# clock without editing the controller. Prep picks GameState.difficulty
	# before the deploy, so reset_run is the honest publication point; a
	# mid-run difficulty change (QA cycle) does not move an already-open door.
	# Top rung of the authored EndgameDurationsByDifficulty ladder (index 0..2 =
	# Novice/Thief/Master). Kept as a named constant because game_state.gd has no
	# Progression preload (an autoload must not depend on a data reader); the W9
	# progression suite asserts LADDER_INDEX_MAX == Progression.ladder_size() - 1.
	GameData.current_difficulty_index = clampi(difficulty - 1, 0, LADDER_INDEX_MAX)
	escape_markers = []
	extracted_players = []
	loot_collected = 0
	loot_needed = 0
	loot_value = 0
	gross_ever_collected = 0
	gross_counted_instances = []
	loot_goal = 0
	carried_loot = []
	collected_loot_entries = []
	carried_tracking_active = false
	stashed_loot_value = 0
	last_payout = {}
	_loot_run_serial += 1
	if _loot_run_token < 0:
		randomize()
		_loot_run_token = int(randi() & 0xffffffff)
	claimed_payout_match_id = ""
	loot_run_id = "%s-%d-%d-%08x" % [
		map_id,
		int(Time.get_unix_time_from_system()),
		_loot_run_serial,
		_loot_run_token,
	]
	mission_objectives = []
	contract_title = ""
	contract_intro = ""
	stolen_keys = []
	quest_item_acquired = false
	# A new run starts a fresh journal. Returning to the Den hub (map_id
	# "thieves_den") is not a mission reset, so the journal survives the hub
	# transition and is only cleared when the next mission deploys.
	if map_id != "thieves_den" and not clue_facts.is_empty():
		clue_facts.clear()
		clue_facts_changed.emit()
	# Personal-quest facts are the exception: they are save state, so they are
	# re-journaled after the wipe. Contract facts only live for the run.
	hydrate_personal_facts()
	ever_spotted = false
	ever_chased = false
	takedowns = 0
	knockout_count = 0
	knockout_positions.clear()
	player_light_visibility = 0.2
	state = "playing"
	state_changed.emit(state)
	# RE-N-16: reset_run used to assign phase = PHASE_MAIN silently, so a
	# listener connected before the mission desynced at every run start. Emit
	# only on a real change (a fresh reset from main is not a transition).
	if prev_phase != phase:
		phase_changed.emit(phase)
	objectives_updated.emit()
	loot_changed.emit(loot_collected, loot_needed, loot_value)
	carried_loot_changed.emit(carried_slots_used(), 12, carried_total_value())
	stash_changed.emit(stashed_loot_value)


## Carried inventory helpers (W7S-S2). Slots are per-entry slot_cost (a major
## entry costs 3); the capacity constant lives in loot_inventory.gd.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func carried_slots_used() -> int:
	var used: int = 0
	for entry: Dictionary in carried_loot:
		used += maxi(int(entry.get("slot_cost", 1)), 0)
	return used


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func carried_total_value() -> int:
	var total: int = 0
	for entry: Dictionary in carried_loot:
		total += maxi(int(entry.get("value", 0)), 0)
	return total


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func notify_carried_loot_changed() -> void:
	carried_loot_changed.emit(carried_slots_used(), 12, carried_total_value())


## Entries deposited in a stash this run (#381): picked-up entries that are
## no longer carried, quest items excluded (a deposit never stashes them),
## capped by the banked stash value so staged/legacy runs that only set
## stashed_loot_value keep their old behaviour (no entries named). Pickup
## order is preserved; duplicates match the carried bag as a multiset.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func stashed_loot_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if collected_loot_entries.is_empty() or stashed_loot_value <= 0:
		return out
	var carried_pool: Array = []
	for carried_entry: Dictionary in carried_loot:
		carried_pool.append(carried_entry)
	var budget: int = stashed_loot_value
	for entry_v: Variant in collected_loot_entries:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var matched: bool = false
		for i: int in range(carried_pool.size()):
			if (carried_pool[i] as Dictionary) == entry:
				carried_pool.remove_at(i)
				matched = true
				break
		if matched or bool(entry.get("is_quest_item", false)):
			continue
		var entry_value: int = maxi(int(entry.get("value", 0)), 0)
		if entry_value > budget:
			continue
		budget -= entry_value
		out.append(entry.duplicate(true))
	return out


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func notify_stash_changed() -> void:
	stash_changed.emit(maxi(stashed_loot_value, 0))


## Steam knockout loop (SF-01, #333): record one KO. The compass paints one
## skull POI per recorded death (BP_KOIndicator, KF056); stashed value is
## untouched. `position` defaults to a non-finite sentinel so legacy
## position-less callers still count without inventing a death site.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func record_knockout(position: Vector3 = Vector3.INF) -> int:
	knockout_count = maxi(knockout_count, 0) + 1
	if position.is_finite():
		knockout_positions.append(position)
		knockout_positions_changed.emit(knockout_positions.duplicate())
	knockout_count_changed.emit(knockout_count)
	return knockout_count


## Steam knockout loop (SF-01, #333): drop all carried loot into the world.
## Returns `{"dropped": <entries in pickup order>, "reverted": <bool>}` so the
## caller can spawn world actors and toast `<Player> dropped the <Item>!` per
## entry (KF100) plus `Quest objective is no longer complete.` only when an
## objective actually re-opened. Carried slots clear, the gross counters give
## back the dropped value/count, objectives backed by the dropped entries
## re-open so the player can walk back and re-collect them (KF101; credit
## from already-stashed items stays), and the Cleanout
## `[current/target]` tracker follows the reduced haul. Stashed value is kept.
## Emits objectives_updated + carried/loot signals when anything moved.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func drop_carried_loot_for_knockout() -> Dictionary:
	var out: Dictionary = { "dropped": [], "reverted": false }
	var dropped: Array = carried_loot.duplicate(true)
	if dropped.is_empty():
		return out
	out["dropped"] = dropped
	var dropped_value: int = 0
	for entry_v: Variant in dropped:
		if entry_v is Dictionary:
			dropped_value += maxi(int((entry_v as Dictionary).get("value", 0)), 0)
	carried_loot = []
	# W2 (audit 07 #14): carried counter drops; gross Original does NOT
	# (KF100->KF101 re-collect must not shrink Original).
	loot_value = maxi(loot_value - dropped_value, 0)
	loot_collected = maxi(loot_collected - dropped.size(), 0)
	carried_tracking_active = false if carried_loot.is_empty() else carried_tracking_active
	# Dropped entries leave the pickup history too (#381): they are world
	# loot again, not banked haul, until carried a second time.
	for entry_v: Variant in dropped:
		if entry_v is Dictionary:
			var gone: Dictionary = entry_v as Dictionary
			for i: int in range(collected_loot_entries.size()):
				if collected_loot_entries[i] == gone:
					collected_loot_entries.remove_at(i)
					break
	# Which objectives the dropped bag actually backed (#373): only those
	# revert. An objective credited by an item already stashed (or never in
	# the bag) keeps its completion — the old code zeroed every set/vault
	# objective whenever anything dropped.
	var dropped_ids: Dictionary = {}
	var generic_quest_drops: int = 0
	var set_credit_drops: int = 0
	var dropped_quest: bool = false
	for entry_v: Variant in dropped:
		if not (entry_v is Dictionary):
			continue
		var dropped_entry: Dictionary = entry_v as Dictionary
		var oid: String = str(dropped_entry.get("objective_id", ""))
		if oid != "":
			dropped_ids[oid] = int(dropped_ids.get(oid, 0)) + 1
		if bool(dropped_entry.get("is_quest_item", false)):
			dropped_quest = true
			if oid.begins_with("set_item_"):
				set_credit_drops += 1
			elif oid == "" or oid == "set_main":
				generic_quest_drops += 1
				set_credit_drops += 1
	# quest_reverted drives the KF100 `Quest objective is no longer complete.`
	# toast: only a real re-open (quest flag, vault/contract/set objective, or
	# a completed Cleanout dropping back open). A mere Cleanout counter
	# tick-down is progress loss, not a lost completion.
	var quest_reverted: bool = false
	var objectives_dirty: bool = false
	if quest_item_acquired and dropped_quest:
		quest_item_acquired = false
		quest_reverted = true
		objectives_dirty = true
	for i: int in range(mission_objectives.size()):
		var entry: Dictionary = mission_objectives[i]
		var eid: String = str(entry.get("id", ""))
		if eid == "set_main":
			var decrement: int = mini(set_credit_drops, int(entry.get("current", 0)))
			if decrement > 0:
				var was_done_main: bool = entry.get("done") == true
				entry["current"] = int(entry.get("current", 0)) - decrement
				entry["done"] = int(entry.get("target", 0)) > 0 and int(entry["current"]) >= int(entry.get("target", 0))
				mission_objectives[i] = entry
				objectives_dirty = true
				if was_done_main and not bool(entry["done"]):
					quest_reverted = true
		elif eid.begins_with("set_item_"):
			var item_drops: int = int(dropped_ids.get(eid, 0))
			if item_drops > 0 and int(entry.get("current", 0)) > 0:
				var was_done_item: bool = entry.get("done") == true
				entry["current"] = maxi(int(entry.get("current", 0)) - item_drops, 0)
				entry["done"] = int(entry.get("target", 0)) > 0 and int(entry["current"]) >= int(entry.get("target", 0))
				mission_objectives[i] = entry
				objectives_dirty = true
				if was_done_item and not bool(entry["done"]):
					quest_reverted = true
		elif eid == "vault_main" or eid == "contract_main":
			if ((dropped_ids.has(eid) or generic_quest_drops > 0)
					and (entry.get("done") == true or int(entry.get("current", 0)) > 0)):
				entry["current"] = 0
				entry["done"] = false
				mission_objectives[i] = entry
				quest_reverted = true
				objectives_dirty = true
		elif eid == "cleanout_loot" and loot_goal > 0:
			var next_val: int = mini(loot_value, loot_goal)
			var next_done: bool = loot_value >= loot_goal
			if int(entry.get("current", 0)) != next_val or (entry.get("done") == true) != next_done:
				if entry.get("done") == true and not next_done:
					quest_reverted = true
				entry["current"] = next_val
				entry["done"] = next_done
				mission_objectives[i] = entry
				objectives_dirty = true
	# Generic quest pickups (no objective_id) credit the first incomplete
	# set_item_* in add_loot; the inverse drop un-completes the last done
	# one per generic piece dropped. Explicit set_item drops already
	# reverted their own objective above.
	var generic_left: int = generic_quest_drops
	if generic_left > 0:
		for i: int in range(mission_objectives.size() - 1, -1, -1):
			if generic_left <= 0:
				break
			var g_entry: Dictionary = mission_objectives[i]
			if not str(g_entry.get("id", "")).begins_with("set_item_"):
				continue
			if int(g_entry.get("current", 0)) <= 0 and g_entry.get("done") != true:
				continue
			var was_done_generic: bool = g_entry.get("done") == true
			g_entry["current"] = maxi(int(g_entry.get("current", 0)) - 1, 0)
			g_entry["done"] = int(g_entry.get("target", 0)) > 0 and int(g_entry["current"]) >= int(g_entry.get("target", 0))
			mission_objectives[i] = g_entry
			objectives_dirty = true
			generic_left -= 1
			if was_done_generic and not bool(g_entry["done"]):
				quest_reverted = true
	out["reverted"] = quest_reverted
	notify_carried_loot_changed()
	loot_changed.emit(loot_collected, loot_needed, loot_value)
	if objectives_dirty:
		objectives_updated.emit()
	return out


## Steam: ATATGameState::_matchPhase FTATReplicatedMatchPhase (TAT.hpp:5047); port phase enum
## mirror
func is_main_phase() -> bool:
	return phase == PHASE_MAIN


## Steam: ATATGameState::_matchPhase FTATReplicatedMatchPhase (TAT.hpp:5047); port phase enum
## mirror
func is_endgame_phase() -> bool:
	return phase == PHASE_ENDGAME


## Steam: ATATGameState::_matchPhase FTATReplicatedMatchPhase (TAT.hpp:5047); port phase enum
## mirror
func is_resolved_phase() -> bool:
	return phase == PHASE_RESOLVED


## #446: single owner for the 480 s door window. MissionController's
## ENDGAME_FALLBACK_SEC referenced this value in a comment only; both sites now
## read this constant, so the pair cannot drift. DATA (Cycle-4 W-1 census):
## 480.0 is authored as the QG EndgameDuration node value in 7 of 8 shipped
## quest graphs — QG_OldManor.json:856, QG_OldManor_Set.json:1107,
## QG_OldManor_LootTheRoom.json:592, QG_Guildhall_LootTheRoom.json:941,
## QG_Guildhall_Set.json:1106, QG_FTUE_Single.json:135,
## QG_ThievesDen_Intro.json:118 (the 8th, QG_Guildhall.json:335, authors
## 300.0 for the VaultHeist). The 480 s fallback still binds only the
## mission-less path where no QG node resolved (see begin_endgame).
const ENDGAME_FALLBACK_SEC: float = 480.0


## Start the endgame door window. Only a main-phase run can transition; a
## repeated call (two objective completions, extraction races) is a no-op and
## returns false so the caller can log an idempotent transition once.
## Steam: ATATGameState::OnPhaseChanged (TAT.hpp:5034); port phase-transition mirror
func begin_endgame(seconds_override: float = -1.0) -> bool:
	if phase != PHASE_MAIN:
		return false
	if seconds_override > 0.0:
		endgame_time_limit = seconds_override
	if endgame_time_limit <= 0.0:
		# DATA (Cycle-4 W-1 census, H3-2): 480 s door window, reachable only
		# when every authored source missed. Precedence (game_data.gd
		# get_mission_endgame_seconds): KF13 briefing override 1200 > authored
		# difficulty ladder [1200/600/300] > QG EndgameDuration (480 in 7 of
		# the 8 shipped quest graphs — QG_OldManor.json:856 et al.; 300 in
		# QG_Guildhall.json:335) > this fallback. The value equals the
		# authored QG census mode (480.0) and mirrors mission_controller
		# ENDGAME_FALLBACK_SEC; the pair must not drift. No authored row
		# carries 480 as a mission-less default — that path stays a census
		# bound, not a row bind. Pinned in tests/test_endgame_precedence.gd.
		endgame_time_limit = ENDGAME_FALLBACK_SEC
	endgame_elapsed = 0.0
	phase = PHASE_ENDGAME
	phase_changed.emit(phase)
	return true


## Mark the run resolved (victory or failure). Idempotent.
## Steam: ATATGameState::OnPhaseChanged (TAT.hpp:5034); port phase-transition mirror
func resolve_phase() -> void:
	if phase == PHASE_RESOLVED:
		return
	phase = PHASE_RESOLVED
	phase_changed.emit(phase)


## Seconds budget of the phase that is actually ticking (main or endgame).
## Steam: ATATGameState::_matchDuration/_matchPhase (TAT.hpp:5049,5047); port two-phase clock
## mirror
func phase_time_limit() -> float:
	if phase == PHASE_ENDGAME:
		return endgame_time_limit
	if phase == PHASE_RESOLVED:
		return 0.0
	return run_time_limit


## Seconds already spent in the active phase.
## Steam: ATATGameState::GetCurrentPhaseStart-adjacent phase timing (TAT.hpp:5072); port clock
## mirror
func phase_elapsed() -> float:
	if phase == PHASE_ENDGAME:
		return endgame_elapsed
	if phase == PHASE_RESOLVED:
		return 0.0
	return elapsed_sec


## Seconds left in the active phase; 0 when unlimited/resolved.
## Steam: ATATGameState::GetTimeLeftInPhase/GetRemainingMatchDuration (TAT.hpp:5062,5068); port
## clock mirror
func phase_time_remaining() -> float:
	var limit: float = phase_time_limit()
	if limit <= 0.0:
		return 0.0
	return maxf(0.0, limit - phase_elapsed())


## Total run time (both phases) for result panels/logs.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func total_elapsed() -> float:
	return elapsed_sec + endgame_elapsed


## Register a peer that extracted. Returns false when that peer already
## completed the run (host-once guard for the local-only co-op transport).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func register_extracted_player(peer_id: int) -> bool:
	if extracted_players.has(peer_id):
		return false
	extracted_players.append(peer_id)
	return true


## Replace the run's authored escape-marker records (one per BP_EscapePoint).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func set_escape_markers(records: Array) -> void:
	escape_markers = []
	for rec_v: Variant in records:
		if rec_v is Dictionary:
			escape_markers.append((rec_v as Dictionary).duplicate(true))


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func active_escape_count() -> int:
	var count: int = 0
	for rec: Dictionary in escape_markers:
		if rec.get("activated", false) == true and rec.get("expired", false) != true:
			count += 1
	return count


## Single derivation point for the per-run scene-variant seed. Mirrors
## LevelLoaderScript._sv_fnv1a so existing map|order hashes stay identical.
## Duplicated (not called) deliberately: game_state.gd is an autoload and
## preloading level_loader.gd here would create a load cycle. Constants and
## loop body are byte-identical to _sv_fnv1a. Asserted to agree in
## test_t02_state_lifecycle.gd and test_w1d_menu_seed.gd.
## Port-only: _run_seed_for() port seed helper (duplicated FNV-1a, doc above); no ship
static func _run_seed_for(map_id: String, contract_order: int) -> int:
	var mid: String = map_id
	if mid == "":
		mid = "old_manor"
	var h: int = 0x811c9dc5
	var text: String = "%s|%d" % [mid, contract_order]
	for i: int in text.length():
		h = (h ^ text.unicode_at(i)) & 0xffffffff
		h = (h * 0x01000193) & 0xffffffff
	return (h & 0x7fffffff)


## Enter free play: stage the mode so reset_run republishes it, and publish it
## immediately for callers that are already past their reset (prep READY).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func begin_free_play(mission_id: String = FREE_PLAY_MISSION_ID) -> void:
	free_play = true
	free_play_pending = true
	pending_mission_id = mission_id
	active_mission_id = mission_id
	cleanout_run = false
	cleanout_pending = false
	pending_cleanout_mission_id = ""
	var mid: String = active_map_id
	if mid == "":
		mid = "guildhall"
	active_map_seed = _run_seed_for(mid, FREE_PLAY_CONTRACT_ORDER)
	if active_map_seed == 0:
		active_map_seed = 1


## Leave free play (a normal contract deploy / normal READY). Clears both the
## live flag and the stash so a later reset_run cannot resurrect it.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func end_free_play() -> void:
	free_play = false
	free_play_pending = false
	pending_mission_id = ""


## Enter a first-class Cleanout deploy: the authored side-mission row runs with
## free_play=false (so the haul banks) but without crediting the hosting
## contract. Same staging contract as begin_free_play().
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func begin_cleanout(mission_id: String = FREE_PLAY_MISSION_ID) -> void:
	cleanout_run = true
	cleanout_pending = true
	pending_cleanout_mission_id = mission_id
	active_mission_id = mission_id
	free_play = false
	free_play_pending = false
	pending_mission_id = ""
	var mid: String = active_map_id
	if mid == "":
		mid = "guildhall"
	active_map_seed = _run_seed_for(mid, FREE_PLAY_CONTRACT_ORDER)
	if active_map_seed == 0:
		active_map_seed = 1


## Leave Cleanout mode (a normal contract deploy / normal READY).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func end_cleanout() -> void:
	cleanout_run = false
	cleanout_pending = false
	pending_cleanout_mission_id = ""


## True when this run earns campaign credit: a normal contract deploy. False
## for free play (banks the haul in full, no contract credit) and for a
## first-class Cleanout / side-mission row (bank the haul, but never record
## the hosting contract or pay its reward).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func run_credits_contract() -> bool:
	if free_play or cleanout_run:
		return false
	if active_mission_id != "" and GameData.is_side_mission(active_mission_id):
		return false
	return true


## True when a completed escape pays the flat contract reward: every run
## that credits the contract, plus free play. KF104 is the free-play
## ("Contract Inactive") escape whose haul banks in full WITH the flat
## £1,000 reward (Total Haul £4,635 = £2,845 + £790 + £1,000; asserts rise by
## the full haul). Completion-row crediting stays gated separately by
## run_credits_contract() above: free play earns the reward but writes no
## completion row and no contract XP (KF105 No-Contract XP only). Excludes
## only Cleanout / side-mission non-credit runs, which bank the haul with no
## reward.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func run_pays_contract_reward() -> bool:
	return free_play or run_credits_contract()


## Group digits with thousands separators (4000 -> "4,000") for HUD/objective
## text that the reference prints in full (e.g. "Steal 4,000 in loot value").
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func format_thousands(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i: int in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if value < 0 else "") + out


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func set_mission_objectives(objs: Array, p_loot_goal: int = -1) -> void:
	var normalized: Array[Dictionary] = []
	for item_v: Variant in objs:
		if not (item_v is Dictionary):
			continue
		var d: Dictionary = item_v as Dictionary
		var target_val: int = maxi(int(d.get("target", 1)), 0)
		var cur_val: int = maxi(int(d.get("current", 0)), 0)
		var is_done: bool = d.get("done") == true
		if target_val > 0 and cur_val >= target_val:
			is_done = true
		normalized.append({
			"id": str(d.get("id", "obj_%d" % normalized.size())),
			"label": str(d.get("label", "")),
			"done": is_done,
			"current": cur_val,
			"target": target_val,
		})
	mission_objectives = normalized
	if p_loot_goal >= 0:
		loot_goal = p_loot_goal
		# S2 companion: loot_needed is the LEGACY HUD/gate threshold (read by
		# hud.gd + escape_gate.gd). It used to sit at 5 forever while the real
		# completion read loot_goal — two thresholds, one stale. Sync it here
		# so legacy readers follow the live goal; the loot_changed signal
		# keeps its (collected, needed, value) shape for compat.
		loot_needed = p_loot_goal
	objectives_updated.emit()


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func update_objective_progress(
	obj_id: String,
	delta_or_current: int,
	is_absolute: bool = false,
) -> bool:
	var matched_done: bool = false
	var found: bool = false
	for i: int in range(mission_objectives.size()):
		var entry: Dictionary = mission_objectives[i]
		if str(entry.get("id", "")) != obj_id:
			continue
		found = true
		var target_val: int = maxi(int(entry.get("target", 1)), 0)
		var prev_cur: int = int(entry.get("current", 0))
		var next_cur: int = delta_or_current if is_absolute else (prev_cur + delta_or_current)
		if target_val > 0:
			next_cur = clampi(next_cur, 0, target_val)
		else:
			next_cur = maxi(next_cur, 0)
		entry["current"] = next_cur
		entry["done"] = (next_cur >= target_val) if target_val > 0 else (next_cur > 0)
		mission_objectives[i] = entry
		matched_done = entry["done"] == true
		break
	if found:
		if are_all_objectives_complete():
			objective_completed.emit()
		objectives_updated.emit()
	return matched_done


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func mark_objective_done(obj_id: String) -> void:
	for i: int in range(mission_objectives.size()):
		var entry: Dictionary = mission_objectives[i]
		if str(entry.get("id", "")) == obj_id:
			var target_val: int = maxi(int(entry.get("target", 1)), 1)
			update_objective_progress(obj_id, target_val, true)
			return


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func are_all_objectives_complete() -> bool:
	if loot_goal > 0 and loot_value < loot_goal:
		return false
	if mission_objectives.is_empty():
		return quest_item_acquired
	for entry: Dictionary in mission_objectives:
		if entry.get("done") != true:
			return false
	return true


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func request_mission_letter(title: String, intro_text: String) -> void:
	contract_title = title
	contract_intro = intro_text
	mission_letter_requested.emit(title, intro_text)


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func add_stolen_key(key_id: String) -> void:
	if key_id != "" and not stolen_keys.has(key_id):
		stolen_keys.append(key_id)


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func has_stolen_key(key_id: String) -> bool:
	return stolen_keys.has(key_id)


## B1 #334: key-tag matching for key-locked doors and vault doors.
## Exact ids (`key_guildhall`, `key_manor`, `key_vault`) match directly; shipped
## `Item.Key.*` tags bridge to the port's short ids (guard_roster carries the
## short id, vault `_lockConfig` authors the long tag). A generic `key_vault`
## opens any vault ONLY when no specific `Item.Key.Vault.*` tag is held, so a
## held VaultA key still mismatches VaultB (`IncorrectKeyTags` intact).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func has_matching_key(key_tag: String) -> bool:
	var tag: String = key_tag.strip_edges()
	if tag == "":
		return false
	if has_stolen_key(tag):
		return true
	if tag.begins_with("Item.Key.Vault."):
		if not has_stolen_key("key_vault"):
			return false
		for held: String in stolen_keys:
			if held.begins_with("Item.Key.Vault."):
				return false
		return true
	# Authored `.tatlevel.json` tags carry the building namespace
	# (`Item.Key.Buildings.Guildhall` / `Item.Key.Buildings.OldManor`); the
	# shorter `Item.Key.Guildhall.*` / `Item.Key.OldManor.*` forms stay for
	# older content and tests.
	if (
		tag.begins_with("Item.Key.Guildhall")
		or tag.begins_with("Item.Key.Buildings.Guildhall")
	):
		return has_stolen_key("key_guildhall")
	if (
		tag.begins_with("Item.Key.OldManor")
		or tag.begins_with("Item.Key.Manor")
		or tag.begins_with("Item.Key.Buildings.OldManor")
	):
		return has_stolen_key("key_manor")
	return false


## B1 #334: true when a held key matches one of the door's authored
## `IncorrectKeyTags` (drives the wrong-vault feedback, never an unlock).
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func has_incorrect_vault_key(incorrect_tags: Array) -> bool:
	for t_v: Variant in incorrect_tags:
		var tag: String = str(t_v).strip_edges()
		if tag == "":
			continue
		if has_stolen_key(tag):
			return true
		# #390: the generic key_vault bridge in has_matching_key is a
		# correct-key match for every vault, never an incorrect-key hit, so
		# specific Vault tags skip the bridge here (exact holds already
		# returned above).
		if tag.begins_with("Item.Key.Vault."):
			continue
		if has_matching_key(tag):
			return true
	return false


## B1 #334: display name for an authored key tag (`Requires {Key} to Unlock`).
## Vault leaves resolve to the generic Vault Key; other branches reuse the
## shipped short-id names; unknown tags fall back to title case, never blank
## for a non-empty tag.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func key_display_name_for_tag(key_tag: String) -> String:
	var tag: String = key_tag.strip_edges()
	if tag == "":
		return ""
	if tag.begins_with("Item.Key.Vault."):
		return stolen_key_display_name("key_vault")
	if (
		tag.begins_with("Item.Key.Guildhall")
		or tag.begins_with("Item.Key.Buildings.Guildhall")
	):
		return stolen_key_display_name("key_guildhall")
	if (
		tag.begins_with("Item.Key.OldManor")
		or tag.begins_with("Item.Key.Manor")
		or tag.begins_with("Item.Key.Buildings.OldManor")
	):
		return stolen_key_display_name("key_manor")
	if tag.begins_with("Item.Key."):
		var parts: PackedStringArray = tag.split(".")
		return stolen_key_display_name(str(parts[parts.size() - 1]))
	return stolen_key_display_name(tag)


## Shipped key display name; unknown ids fall back to title case ("key_foo"
## -> "Key Foo") so a new key is still readable rather than hidden.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func stolen_key_display_name(key_id: String) -> String:
	var clean: String = key_id.strip_edges()
	if clean == "":
		return ""
	if STOLEN_KEY_NAMES.has(clean):
		return str(STOLEN_KEY_NAMES[clean])
	var out: String = ""
	for part: String in clean.replace("-", "_").split("_", false):
		if out != "":
			out += " "
		out += part.substr(0, 1).to_upper() + part.substr(1).to_lower()
	return out


## Display names for the HUD key row, in acquisition order.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func stolen_key_display_names() -> Array[String]:
	var out: Array[String] = []
	for key_id: String in stolen_keys:
		var label: String = stolen_key_display_name(key_id)
		if label != "" and not out.has(label):
			out.append(label)
	return out


## Learn an authored clue fact (GameData.get_fact). Ordinary facts dedupe by
## fact id; the templated DT_ClueFacts_Quest_Guildhall:Set.Location fact dedupes
## by fact id + source_item_tag so each gem's location can be recorded once.
## Params only replace authored tokens such as {item}/{Location}; nothing is
## invented when a value is missing.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func grant_fact(
	fact_id: String,
	params: Dictionary = {},
	source: String = "",
	source_item_tag: String = "",
	source_index: int = -1,
) -> bool:
	var fact: Dictionary = GameData.get_fact(fact_id)
	if fact.is_empty():
		push_error(
			"[game_state] grant_fact: unknown authored fact id '",
			fact_id,
			"' (source=",
			source,
			")",
		)
		return false
	var templated: bool = fact_id.ends_with(":Set.Location") or fact_id.ends_with(".Set.Location")
	var dedupe_key: String = fact_id
	if templated:
		dedupe_key = fact_id + "|" + source_item_tag
	for entry: Dictionary in clue_facts:
		if str(entry.get("dedupe_key", entry.get("id", ""))) == dedupe_key:
			return false
	var journal_text: String = _format_fact_text(str(fact.get("journal_text", "")), params)
	if journal_text.strip_edges() == "":
		push_warning(
			"[game_state] grant_fact: authored fact '",
			fact_id,
			"' has no journal text; not added",
		)
		return false
	if templated and (str(params.get("item", "")) == "" or str(params.get("Location", "")) == ""):
		push_warning(
			"[game_state] grant_fact: Set.Location fact '",
			fact_id,
			"' received incomplete params (item='",
			str(params.get("item", "")),
			"', Location='",
			str(params.get("Location", "")),
			"'); journal keeps the authored placeholders",
		)
	clue_facts.append({
		"id": fact_id,
		"dedupe_key": dedupe_key,
		"fact_tag": str(fact.get("fact_tag", "")),
		"journal_text": journal_text,
		"display_priority": int(fact.get("display_priority", 0)),
		"category": str(fact.get("category", "")),
		"source": source,
		"source_item_tag": source_item_tag,
		"source_index": source_index,
		"learned_index": clue_facts.size(),
		"params": params.duplicate(true),
	})
	clue_facts_changed.emit()
	return true


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func has_clue_fact(fact_id: String, source_item_tag: String = "") -> bool:
	for entry: Dictionary in clue_facts:
		if str(entry.get("id", "")) != fact_id:
			continue
		if source_item_tag == "" or str(entry.get("source_item_tag", "")) == source_item_tag:
			return true
	return false


## Re-journal the active thief's persisted personal-quest facts. Called by
## reset_run() after the contract journal is wiped, so the Spider chain's
## facts survive a deploy while contract facts (which are never in the save
## record) do not. Returns how many facts were added this call; already
## journaled facts are skipped, so calling it on the Den transition is cheap.
## Facts are authored rows only (SaveSystem already filtered the record), and
## each one is re-read from GameData.grant_fact so the journal text stays
## authoritative.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func hydrate_personal_facts() -> int:
	if not ParityGovernance.record_allowed("res://data/expansion/personal_spider.json"):
		# P0b parity-only: the Spider chain is TAT-2 expansion content; its
		# persisted facts are not re-journaled into a parity-only run.
		return 0
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null or not ss.has_method("get_personal_quest"):
		return 0
	var entry: Dictionary = ss.call("get_personal_quest", thief_id) as Dictionary
	if entry.is_empty():
		return 0
	var facts_v: Variant = entry.get("facts", [])
	if not (facts_v is Array):
		return 0
	var added: int = 0
	for fact_v: Variant in facts_v as Array:
		if not (fact_v is String):
			continue
		var fact_id: String = str(fact_v).strip_edges()
		if fact_id == "" or has_clue_fact(fact_id):
			continue
		if grant_fact(fact_id, {}, "personal_quest"):
			added += 1
	return added


## Port-only: _format_fact_text() port text-format helper; no shipped counterpart
func _format_fact_text(text: String, params: Dictionary) -> String:
	var out: String = text
	for key_v: Variant in params.keys():
		var key: String = str(key_v)
		var value: String = str(params[key_v])
		if key == "":
			continue
		out = out.replace("{%s}" % key, value)
		out = out.replace("{%s}" % key.to_lower(), value)
		out = out.replace("{%s}" % key.capitalize(), value)
	return out


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func add_loot(
	amount: int,
	value: int,
	is_quest_item: bool = false,
	objective_id: String = "",
	instance_id: String = "",
) -> void:
	loot_collected += amount
	loot_value += value
	# C5-5 gross-Original idempotence (KF100/KF101): an authored instance
	# folds into gross exactly once per run; re-collecting a KO drop of the
	# same instance restores carried value (loot_value above) without
	# double-counting Original. Instance-less pickups always count.
	if instance_id == "" or not gross_counted_instances.has(instance_id):
		gross_ever_collected += maxi(value, 0)
		if instance_id != "":
			gross_counted_instances.append(instance_id)
	var obj_dirty: bool = false
	var should_emit_complete: bool = false
	if loot_goal > 0:
		for i: int in range(mission_objectives.size()):
			var entry: Dictionary = mission_objectives[i]
			if str(entry.get("id", "")) == "cleanout_loot":
				var next_val: int = mini(loot_value, loot_goal)
				entry["current"] = next_val
				entry["done"] = loot_value >= loot_goal
				mission_objectives[i] = entry
				obj_dirty = true
				break
		# S1: the loot path used to set quest_item_acquired + emit complete
		# on its own, so a rich run finished with vault/set objectives open
		# (dual completion sources). Now it only completes when the full
		# objective list — including the quest item — is actually done.
		if are_all_objectives_complete():
			should_emit_complete = true
	if is_quest_item:
		var handled_set: bool = false
		if objective_id != "":
			for i: int in range(mission_objectives.size()):
				var entry: Dictionary = mission_objectives[i]
				if str(entry.get("id", "")) == objective_id:
					var target_val: int = maxi(int(entry.get("target", 1)), 1)
					entry["current"] = mini(int(entry.get("current", 0)) + 1, target_val)
					entry["done"] = int(entry["current"]) >= target_val
					mission_objectives[i] = entry
					obj_dirty = true
					break
		# S2: the old code bumped set_main on EVERY quest pickup, even when
			# a specific objective_id was given (double-counting that item
			# toward both its own objective and the set counter). The set
			# counter now advances only for generic pickups (objective_id
			# "" — the live loot_item flow) or an explicit "set_main".
		if objective_id == "" or objective_id == "set_main":
			for i: int in range(mission_objectives.size()):
				var entry: Dictionary = mission_objectives[i]
				if str(entry.get("id", "")) == "set_main":
					var target_val: int = maxi(int(entry.get("target", 3)), 1)
					var next_cur: int = mini(int(entry.get("current", 0)) + 1, target_val)
					entry["current"] = next_cur
					entry["done"] = next_cur >= target_val
					mission_objectives[i] = entry
					# Also mark the next incomplete set sub-item done.
					for j: int in range(mission_objectives.size()):
						var sub: Dictionary = mission_objectives[j]
						if (str(sub.get("id", "")).begins_with("set_item_")
								and sub.get("done") != true):
							sub["current"] = maxi(int(sub.get("target", 1)), 1)
							sub["done"] = true
							mission_objectives[j] = sub
							break
					obj_dirty = true
					handled_set = true
					if entry["done"] == true:
						quest_item_acquired = true
						should_emit_complete = true
					break
		if not handled_set:
			quest_item_acquired = true
			should_emit_complete = true
			for i: int in range(mission_objectives.size()):
				var entry: Dictionary = mission_objectives[i]
				var eid: String = str(entry.get("id", ""))
				if eid == "vault_main" or eid == "contract_main":
					var t_val: int = maxi(int(entry.get("target", 1)), 1)
					entry["current"] = t_val
					entry["done"] = true
					mission_objectives[i] = entry
					obj_dirty = true
	if obj_dirty:
		objectives_updated.emit()
	if should_emit_complete:
		objective_completed.emit()
	loot_changed.emit(loot_collected, loot_needed, loot_value)


## Authored Set quest-item pickup: advance set_main once for a specific
## set_item_N objective. Kept out of add_loot() so the legacy dedupe contract
## (T2-18-B: a repeated set_item id never advances set_main by itself) holds.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func advance_set_objective() -> void:
	for i: int in range(mission_objectives.size()):
		var entry: Dictionary = mission_objectives[i]
		if str(entry.get("id", "")) != "set_main":
			continue
		var target_val: int = maxi(int(entry.get("target", 1)), 1)
		var next_cur: int = mini(int(entry.get("current", 0)) + 1, target_val)
		entry["current"] = next_cur
		entry["done"] = next_cur >= target_val
		mission_objectives[i] = entry
		if entry["done"] == true and are_all_objectives_complete():
			quest_item_acquired = true
			objective_completed.emit()
		objectives_updated.emit()
		return


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func difficulty_label() -> String:
	match difficulty:
		Difficulty.NOVICE: return "Novice"
		Difficulty.THIEF: return "Thief"
		Difficulty.MASTER_THIEF: return "Master Thief"
	return "Novice"


## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func difficulty_curve_x() -> float:
	return float(difficulty)


## Sprint Wave-3 W2 (audit 07): the Ghost 1.25 / Shadow 1.10 stealth
## multipliers are STILL_UNVERIFIED -- no authored row was found for them
## in the dumps (ST_PostMatch authors only the XP breakdown categories;
## DefaultGame.ini TATLootSettings carries no stealth-bonus field; TatDump
## BP_TATGameState/BP_TATPlayerState show no multiplier graph; KF104
## proves the escape haul arithmetic, not a stealth multiplier). Named
## closer: TatDump payout calc. Labelled, never quoted as authored.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func compute_stealth_bonus_multiplier() -> float:
	var mult := 1.0
	if not ever_spotted:
		mult += 0.25 # Ghost (STILL_UNVERIFIED, see header)
	elif not ever_chased:
		mult += 0.10 # Shadow (STILL_UNVERIFIED, see header)
	return mult


## Test-isolation helper (issue #209): delegate to GameData.
## Port-only: port run-state mirror; shipped ATATGameState (TAT.hpp:5028) replicated phase fields
## have no plain Script setters for this surface
func clear_difficulty_index() -> void:
	GameData.clear_difficulty_index()
