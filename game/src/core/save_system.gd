extends Node
## Atomic JSON save system (mirrors TATAtomicSave): XP, level, completed contracts, settings.
## Workstream 2: progression state (currency, unlocks, loadouts, den decoration).

## Authored progression data (W9-P1): level cap, XP weights, FTUE bankroll and
## the endgame ladder all come from game/data/generated/project_settings.json.
const Progression := preload("res://src/core/progression.gd")
const SAVE_PATH := "user://tat2_save.json"
const TMP_PATH := "user://tat2_save.json.tmp"
## Root save schema (W7S-S2 = v8): the loot/payout layer stamps its own
## loot_schema and writes last_match + pending_payout. Older saves migrate in
## one pass; unknown keys inside a payout record are dropped, never minted.
## reap-cheap (a)/(b): SAVE_SCHEMA_VERSION is this port's save-format stamp,
## NOT a UTATVersionV2 build value and NOT the shipped selected environment.
## UTATVersionV2 build values are STILL_UNVERIFIED (getters proven at
## tools/ue4ss/output/CXXHeaderDump/TATVersionV2.hpp:7-14; values absent from
## all extracted ini/json); [EnvironmentConfig] DefaultEnvironment=Dev
## (DefaultGame.ini:858-859) is the shipped default, selection STILL_UNVERIFIED.
## Neither is stamped into saves: no shipped save format carries them.
## Dossier: docs/loop/cycle6/reap-cheap-re.md sections (a),(b).
const SAVE_SCHEMA_VERSION := 8
const LOOT_SCHEMA_VERSION := 1
## Payout records are bounded so a hand-edited save cannot smuggle an
## oversized string into the UI or the log.
const PAYOUT_MAX_ID_CHARS := 96
const PAYOUT_MAX_CARRIED := 64
## Bounded ledger of banked match_ids (F-ALPHA-01). last_match alone cannot
## reject a historical replay (A->B->A re-mints A once B is last), so every
## applied payout appends its match_id here and bank_payout consults the
## ledger before staging anything. Ring cap: the oldest id is evicted first,
## so an evicted id can re-bank only after APPLIED_MATCH_LEDGER_CAP *other*
## runs bank in between — 128 full missions, far outside the accidental
## same-session / crash-retry / co-op double-delivery window this guard
## exists for. No UI path re-banks an old match (mission_controller banks
## only the live loot_run_id behind _payout_applied); the ledger is the
## backstop for direct API replays.
const APPLIED_MATCH_LEDGER_CAP := 128
const XP_CURVE_TABLE := "CT_XPToLevel"
const XP_CURVE_ROW := "XPToLevel"
# Fallback only if the authored curve is unreadable (its level 1-4 value).
const XP_PER_LEVEL_FALLBACK := 500
# Defensive bounds for save-sourced values so a corrupt or hand-edited save
# cannot drive the per-level loops for an absurd number of iterations.
# These are not gameplay caps: the gameplay cap is the authored 25
# (Progression.maximum_level()), applied by level_for_xp()/xp_total_for_level().
const MAX_SAVE_LEVEL := 200
const MAX_SAVE_XP := 1_000_000
## Authored-progression migration (W9-P1). Root keys `progression_schema` and
## `progression_migrated` follow the _migrate_* precedent: an old save is
## backfilled by _ensure_defaults(), migrated once, and stamped, so the 5,000
## FTUE bankroll can never be re-granted after the player spends it. The root
## save_schema stays 8: no existing key changed shape.
const PROGRESSION_SCHEMA_VERSION := 1
## Settings schema (v2) and the one-time FOV migration. Saves written before
## the authored lens existed stored fov=75.0 (the old flat default), which
## overrode the authored 54.54 vertical / 85 horizontal at 16:9. v2 records
## `fov_migrated` so that exact legacy default is rewritten once, while an
## explicit non-75 value (or a deliberate 75 chosen after migration) stays.
const SETTINGS_SCHEMA_VERSION := 2
const LEGACY_FOV_DEFAULT := 75.0
const AUTHORED_FOV_DEG := 54.54
## Desktop quality ladder consumed by WeatherProfile.quality_level(). The value
## is perf policy, not extracted data; "high" is the shipped desktop behaviour.
const GRAPHICS_QUALITY_KEYS: Array[String] = ["low", "medium", "high"]
const GRAPHICS_QUALITY_DEFAULT := "high"
## INF-M06: authored Video row values applied on boot (mirror settings_ui.gd).
const WINDOW_MODES: Array[String] = ["windowed", "fullscreen", "windowed_fullscreen"]
const DEFAULT_RESOLUTION := "1920x1080"
## Default handle: blank means "no explicit handle", so the UI shows the
## authored thief title (GameState.player_display_name). Persisted at the save
## root; GameState exposes the live copy the HUD/ledger read.
const DEFAULT_PLAYER_NAME := ""
const MAX_PLAYER_NAME_CHARS := 48
## The capture machine's Steam persona, never shipped game copy. Saves written
## before the identity correction persisted it as the default, so one boot
## rewrites exactly that value to blank (guarded by player_name_migrated).
const CAPTURE_PERSONA_NAME := "Johnny Cipher"
## Unlock-catalog migration (W6U2). The Black Market is data-driven from
## game/data/generated/gameplay/unlocks.json (see src/ui/unlock_catalog.gd),
## whose stable save ids are snake_case for tools/perks and the authored outfit
## tag for cosmetics. Saves written by the old hard-coded ledger stored short
## UI ids; they are rewritten exactly once and unknown ids are preserved.
const UNLOCK_IDS_SCHEMA_VERSION := 1
## Catalog save category -> persisted array. Keep this the only mapping: the
## catalog test validates every authored row against it.
const UNLOCK_CATEGORY_KEYS: Dictionary = {
	"tools": "unlocked_tools",
	"perks": "unlocked_perks",
	"cosmetics": "unlocked_cosmetics",
}
## Tool ids the gameplay layer uses that predate the catalog ids.
const LEGACY_TOOL_IDS: Dictionary = {
	"slithersap": "slither_sap",
	"fairy": "pickpocket_fairy",
	# 05-47: glamour<->disguise bridge (catalog vs gameplay spelling).
	"disguise": "glamour",
}
## Old ledger/Wardrobe cosmetic ids -> authored outfit tags. A short id shared
## by both thieves (bowler_hat, top_hat, ...) maps to both authored rows: a
## migration must never take a cosmetic away, so the ambiguous id is granted on
## both sides instead of guessing which thief the player meant. Fresh saves own
## only the Spider starter set (KF08 shows the Chameleon rows locked).
const LEGACY_COSMETIC_TAGS: Dictionary = {
	"no_hat": ["Outfit.Spider.Head.NoCap"],
	"bob_hair": ["Outfit.Spider.Head.Hair.Bob"],
	"bob_hair_eyepatch": ["Outfit.Spider.Head.Hair.Bob.EyepatchA"],
	"parted_hair": ["Outfit.Chameleon.Head.HairB"],
	"cap": ["Outfit.Chameleon.Head.CapA"],
	"bowler_hat": ["Outfit.Spider.Head.BowlerA", "Outfit.Chameleon.Head.BowlerA"],
	"top_hat": ["Outfit.Spider.Head.TopHatA", "Outfit.Chameleon.Head.TopHatA"],
	"mustache": ["Outfit.Spider.Head.MustacheA", "Outfit.Chameleon.Head.MustacheA"],
	"full_beard": ["Outfit.Spider.Head.BeardA", "Outfit.Chameleon.Head.BeardA"],
	"glasses": ["Outfit.Spider.Head.GlassesA", "Outfit.Chameleon.Head.GlassesA"],
	"thief_mask": ["Outfit.Spider.Head.ThiefMaskA", "Outfit.Chameleon.Head.ThiefMaskA"],
	"monocle": ["Outfit.Spider.Head.MonocleA", "Outfit.Chameleon.Head.MonocleA"],
	"eyepatch": ["Outfit.Spider.Head.EyepatchA", "Outfit.Chameleon.Head.EyepatchA"],
	"tarantula": ["Outfit.Spider.Body.AltA"],
	"tarantula_patternb": ["Outfit.Spider.Body.AltA.PatternB"],
}
## Cosmetic rows the shipped profile already owned: the three Spider defaults
## plus the Bowler Hat worn in KF03 and checked in KF08.
const STARTER_COSMETICS: Array[String] = [
	"Outfit.Spider.Head.Default",
	"Outfit.Spider.Body.Default",
	"Outfit.Spider.CallingCard.Default",
	"Outfit.Spider.Head.BowlerA",
]
## Tools the shipped profile owns (KF08: Zipwire and Smoke Bomb checked). The
## other catalog tools are gate-locked; blackjack is a built-in, not a row.
const STARTER_TOOLS: Array[String] = ["zipwire", "smoke_bomb"]
## C6-L3-03 (audit3_economy.md §3a): authored loadout categories in save
## ids — DA_CharactersMetadata ToolLoadoutConfig is 1 PrimaryTool +
## 2 SecondaryTool (MovementAbility seat ships empty); port-behaved set
## mirrors thief_character LOADOUT_PRIMARY_TOOLS / LOADOUT_SECONDARY_TOOLS
## (DT_GearMetadata slot categories, save-id spellings).
const LOADOUT_PRIMARY_SAVE_IDS: Array[String] = ["zipwire", "blackjack", "glamour", "vistara_diamond"]
const LOADOUT_SECONDARY_SAVE_IDS: Array[String] = ["smoke_bomb", "slither_sap", "pickpocket_fairy", "dash"]
## Rows always owned without a purchase: £0 no-gate catalog tools
## (zipwire/glamour/vistara_diamond — unlocks.json, KF08), the blackjack
## built-in (unlocks.json catalog.built_ins), and dash (thief
## STARTER_TOOLS; DT_GearMetadata SecondaryTool, no shop row).
const LOADOUT_ALWAYS_OWNED_SAVE_IDS: Array[String] = ["zipwire", "glamour", "vistara_diamond", "blackjack", "dash"]
const STARTER_PERKS: Array[String] = [
	"novice_difficulty", "guildhall", "old_manor", "spider",
]
## The Chameleon is the Contract 3 reward (Thief.Chameleon, £10,000). Any
## completed contract used to unlock it, which let contract 1 hand over a
## 10,000-unit disguise; the authored gate is contract order 3.
const CHAMELEON_CONTRACT_ORDER := 3
## Personal quest (Spider "The Theban Owl") save schema. The chain itself is
## authored in game/data/expansion/personal_spider.json; this module owns only
## the persisted per-thief record so it can normalize a hand-edited or corrupt
## save without loading the expansion data. Facts are stored as ids, never as
## journal records: the journal is rehydrated from GameData on deploy and
## contract clue facts never reach this record.
const PERSONAL_QUEST_SCHEMA_VERSION := 1
const PERSONAL_QUEST_KEY := "personal_quest"
const PERSONAL_QUEST_STAGES: Array[String] = [
	"", "intro", "letter", "electrotype", "located", "carrying", "delivered",
	"info", "complete",
]
const PERSONAL_QUEST_OWL_STATES: Array[String] = ["none", "held", "delivered"]
const PERSONAL_QUEST_THIEVES: Array[String] = ["spider", "chameleon"]
## The only fact ids the chain may persist. ObjectiveComplete_* rows carry no
## journal text, Reminder is only the dropped 03 electrotype and Renegade is
## the dropped 04 warning, so none of those are ever stored.
const PERSONAL_QUEST_FACT_INTRO := "DT_ClueFacts_Personal_Spider_01:Intro"
const PERSONAL_QUEST_FACT_LETTER := "DT_ClueFacts_Personal_Spider_01:FoundLetter"
const PERSONAL_QUEST_FACT_MALLICK := "DT_ClueFacts_Personal_Spider_01:MallickSlip"
const PERSONAL_QUEST_FACT_STATUE := "DT_ClueFacts_Personal_Spider_01:StatuePet"
const PERSONAL_QUEST_FACT_OWL_LOCATION := "DT_ClueFacts_Personal_Spider_02:OwlLocation"
const PERSONAL_QUEST_FACT_HANDED_OFF := "DT_ClueFacts_Personal_Spider_03:HandedOff"
const PERSONAL_QUEST_FACT_GOT_INFO := "DT_ClueFacts_Personal_Spider_04:GotInfo"
const PERSONAL_QUEST_PERSISTED_FACTS: Array[String] = [
	PERSONAL_QUEST_FACT_INTRO,
	PERSONAL_QUEST_FACT_LETTER,
	PERSONAL_QUEST_FACT_MALLICK,
	PERSONAL_QUEST_FACT_STATUE,
	PERSONAL_QUEST_FACT_OWL_LOCATION,
	PERSONAL_QUEST_FACT_HANDED_OFF,
	PERSONAL_QUEST_FACT_GOT_INFO,
]
## Fact id -> earliest stage it proves. Normalization raises a stage when the
## saved facts already prove a later beat (e.g. a crash between the fact grant
## and the stage write cannot strand a delivered Owl at "carrying").
const PERSONAL_QUEST_FACT_STAGES: Dictionary = {
	PERSONAL_QUEST_FACT_INTRO: "intro",
	PERSONAL_QUEST_FACT_LETTER: "letter",
	PERSONAL_QUEST_FACT_MALLICK: "electrotype",
	PERSONAL_QUEST_FACT_STATUE: "electrotype",
	PERSONAL_QUEST_FACT_OWL_LOCATION: "located",
	PERSONAL_QUEST_FACT_HANDED_OFF: "delivered",
	PERSONAL_QUEST_FACT_GOT_INFO: "info",
}

## Populated from _defaults() in _ready() so the schema has one source of truth.
var data: Dictionary = {}
## RE-N-03 load-failure state. A save file that exists but cannot be read or
## parsed is quarantined, never overwritten, and this boot keeps defaults in
## memory without writing them back. `load_failure` is
## {reason, path, backup_path, error}; T05 renders it and offers the backup.
## GDScript rejects a signal and a variable with the same name, so the flag is
## private and `load_failed` is the signal (the documented read API is
## has_load_failure() / get_load_failure()).
var _load_failed: bool = false
var load_failure: Dictionary = {}

signal load_failed(reason: String, backup_path: String)

## C10/B2-29: counted settings-persist refusals (corrupt-save write
## gate). InputRebinder.persist() bumps this instead of claiming
## success; the settings UI surfaces it. Public var (not `_`-prefixed)
## because the rebinder reads it by name across the seam.
var settings_persist_failures: int = 0
## Test seam: when non-empty, every read/write/rename/quarantine path uses this
## path instead of SAVE_PATH, so a suite can exercise load, write and the payout
## outbox on a throwaway file without touching the developer save. Production
## leaves it "" (the consts apply, and tmp_path() == TMP_PATH).
var path_override: String = ""
## Last XP award detail (#100 noisy no-XP signal). Every
## record_contract_complete() call — credited or skipped — replaces this with
## {awarded, reason, ...}; a no-credit run (Cleanout / side mission) records
## awarded=0 with the mode named instead of vanishing silently. A No Contract
## (free-play) getaway is credited with no_contract=true (KF104-KF105).
## Query it with last_xp_award_detail(); a skipped run additionally warns once
## per reason per instance (see _record_no_xp).
var _last_xp_award: Dictionary = {}
## Reasons already warned about (per instance): the no-XP warning fires once
## per reason so a Cleanout/side-mission session does not spam the log once
## per contract.
var _no_xp_warned: Dictionary = {}
## #99 payout-ledger eviction signal. The 128-entry applied_matches ring evicts
## oldest-first; an evicted id CAN re-bank after 128 other runs (by design, far
## outside the accidental same-session/crash-retry/co-op double-delivery window
## the ledger guards). The eviction is therefore counted, not silent: every
## evicted id bumps _ledger_evicted_total and replaces _last_ledger_evicted.
## Query with ledger_eviction_detail(). The production append path warns per
## eviction; the backfill normaliser warns once per call (a hand-edited oversize
## ledger must not spam once per id on every load).
var _ledger_evicted_total: int = 0
var _last_ledger_evicted: String = ""
## #99 carried-overflow signal. Payout records cap carried entries at
## PAYOUT_MAX_CARRIED (64); the live bag (12 authored slots) can never reach it,
## so a truncation means a hand-crafted/legacy staged record. The dropped count
## is recorded, not silent: bank_payout/stage_pending_payout bump
## _carried_truncated_total by the dropped entries and stamp
## _carried_truncated_last. Query with carried_overflow_detail().
var _carried_truncated_total: int = 0
var _carried_truncated_last: int = 0
## 07F-34: blank match_id banks are rejected (counted). A blank id can
## never dedupe, so banking it would double-pay on every call. Query with
## blank_match_id_reject_detail().
var _blank_match_id_rejects: int = 0
## A4-09: both-write bank failures (stage + apply writes both failed) are
## counted, never silent; the in-memory apply is rolled back and the staged
## pending record kept. Query get_bank_write_failures().
var _bank_write_failures: int = 0
var _currency_before_bank: int = -1
var _ledger_before_bank: Array = []
var _last_match_before_bank: Dictionary = {}
## A4-10: XP/contract-row write outcomes are counted and returned.
## record_contract_complete() used to discard write_save()'s result: a
## failed XP write after the money bank left XP permanently lost with no
## signal. Query get_xp_write_failures()/get_xp_write_count().
var _xp_write_failures: int = 0
var _xp_write_count: int = 0
## A4-11: quarantined-backup restore state. After a corrupt load the bytes
## live at `<path>.corrupt-<ts>`; the NEXT boot used to mint a fresh profile
## at save_path() and orphan the backup forever. has_unacknowledged_backup()
## surfaces the conflict and install_backup_as_save() restores the bytes.
var _pending_backup: String = ""


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_bank_write_failures() -> int:
	return _bank_write_failures


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_xp_write_failures() -> int:
	return _xp_write_failures


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_xp_write_count() -> int:
	return _xp_write_count


## A4-11: true when this instance's save_path() was quarantined on a previous
## load and the backup has not been restored or acknowledged. A caller that
## offers restore must check this before any fresh mint.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func has_unacknowledged_backup() -> bool:
	if _pending_backup == "" or not FileAccess.file_exists(_pending_backup):
		return false
	return not FileAccess.file_exists(save_path())


## A4-11: restore the quarantined bytes to save_path() and acknowledge the
## backup (the backup file is consumed by the rename). Returns false when no
## unacknowledged backup exists. After restore, writes are unblocked and a
## fresh load re-runs the normal fail-closed quarantine on the restored
## (still corrupt) bytes.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func install_backup_as_save() -> bool:
	if not has_unacknowledged_backup():
		return false
	var target: String = save_path()
	var err: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(_pending_backup),
		ProjectSettings.globalize_path(target))
	if err != OK:
		err = DirAccess.copy_absolute(
			ProjectSettings.globalize_path(_pending_backup),
			ProjectSettings.globalize_path(target))
		if err != OK or not FileAccess.file_exists(target):
			push_warning("[save_system] could not restore quarantined save from %s" % _pending_backup)
			return false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_pending_backup))
	_pending_backup = ""
	_load_failed = false
	load_failure = {}
	return true


## Path this instance reads/writes. The only place SAVE_PATH is resolved.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func save_path() -> String:
	return path_override if path_override != "" else SAVE_PATH


## Atomic-write scratch path next to save_path(); equals TMP_PATH with no
## override, so the shipped file names are unchanged.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func tmp_path() -> String:
	return (path_override + ".tmp") if path_override != "" else TMP_PATH


## True when the last load_save() could not use the file on disk (it was
## quarantined and defaults are live for this boot).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func has_load_failure() -> bool:
	return _load_failed


## Copy of the last load failure ({reason, path, backup_path, error}); empty
## when the last load was clean.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_load_failure() -> Dictionary:
	return load_failure.duplicate(true)


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _ready() -> void:
	data = _defaults()
	load_save()
	apply_saved_settings()
	_sync_player_name()


## Push the validated saved handle into GameState (the HUD/ledger source).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _sync_player_name() -> void:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("player_name", str(data.get("player_name", DEFAULT_PLAYER_NAME)))


## Persist a new handle. Blank is valid and means "show the authored thief
## title"; oversized input is truncated. This is the profile-name API (there
## is no Settings field; the UI reads GameState.player_display_name()).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func set_player_name(new_name: String) -> void:
	var clean: String = new_name.strip_edges()
	data["player_name"] = clean.substr(0, MAX_PLAYER_NAME_CHARS)
	# An explicit choice is never migrated again, even if it happens to match
	# the legacy capture persona.
	data["player_name_migrated"] = true
	_sync_player_name()
	write_save()


## Port-only: port settings store; shipped settings ride UTATSaveGame _uxSaveData@0x168
## (TAT.hpp:12300) not a settings getter
func get_settings() -> Dictionary:
	if not data.has("settings") or not (data["settings"] is Dictionary):
		data["settings"] = {}
	return data["settings"] as Dictionary


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func apply_saved_settings() -> void:
	var s: Dictionary = get_settings()
	# C10-3: authored defaults are 100 on the UE 0-100 scale
	# (DefaultGameUserSettings.ini [Settings.Audio]) == 1.0 linear.
	var vol: float = clampf(float(s.get("master_volume", 1.0)), 0.0, 1.0)
	var music_vol: float = clampf(float(s.get("music_volume", 1.0)), 0.0, 1.0)
	var sfx_vol: float = clampf(float(s.get("sfx_volume", 1.0)), 0.0, 1.0)
	var ambience_vol: float = clampf(float(s.get("ambience_volume", sfx_vol)), 0.0, 1.0)
	var ui_vol: float = clampf(float(s.get("ui_volume", sfx_vol)), 0.0, 1.0)
	var dialogue_vol: float = clampf(float(s.get("dialogue_volume", sfx_vol)), 0.0, 1.0)
	# D8: address the Master bus by name, not index 0 — bus layout is data,
	# not law (AudioManager._ensure_buses appends in fixed order today, but
	# a user-added bus would shift index 0).
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(vol, 0.001)))
	elif AudioServer.get_bus_count() > 0:
		push_warning("[save_system] Master bus missing; leaving bus levels untouched")
	# Route the full bus architecture (PG-6): AudioManager owns bus creation
	# and per-bus volumes; direct AudioServer writes here keep volumes applied
	# even if the AudioManager autoload is unavailable in a minimal scene.
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("apply_volumes"):
		am.call("apply_volumes", vol, music_vol, sfx_vol, ambience_vol, ui_vol, dialogue_vol)
	else:
		_apply_bus_direct("Music", music_vol)
		_apply_bus_direct("SFX", sfx_vol)
		_apply_bus_direct("Ambience", ambience_vol)
		_apply_bus_direct("UI", ui_vol)
		_apply_bus_direct("Dialogue", dialogue_vol)
	# INF-M06: the Video rows must take effect on boot, not only when Settings
	# opens. Engine.max_fps is process-global, so it applies in headless too.
	var fps_key: String = str(s.get("fps_limit", "unlimited")).strip_edges()
	Engine.max_fps = maxi(0, int(fps_key)) if fps_key.is_valid_int() else 0
	if DisplayServer.get_name() != "headless":
		# H-M06: authored DisplayMonitor row. PR #350: -1 is the unset
		# sentinel (no stored preference) — skip screen selection and keep
		# the current screen instead of forcing screen 0. An explicit
		# selection, including explicit screen 0, is clamped to the live
		# screen list and applied before the mode/size calls so the mode
		# lands on the chosen screen.
		var monitor_raw: int = int(s.get("display_monitor", -1))
		if monitor_raw >= 0 and DisplayServer.get_screen_count() > 0:
			var max_screen: int = maxi(0, DisplayServer.get_screen_count() - 1)
			DisplayServer.window_set_current_screen(clampi(monitor_raw, 0, max_screen))
		# `fullscreen` is the legacy bool and wins over a stale default
		# `windowed_fullscreen` (settings_ui._saved_window_mode contract).
		var fullscreen: bool = bool(s.get("fullscreen", false))
		var window_mode: String = str(s.get("window_mode", "")).strip_edges()
		if fullscreen:
			window_mode = "fullscreen"
		elif not WINDOW_MODES.has(window_mode):
			window_mode = "windowed"
		match window_mode:
			"fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
			"windowed_fullscreen":
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			_:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				var parts: PackedStringArray = str(s.get("resolution", DEFAULT_RESOLUTION)).split("x")
				if parts.size() == 2 and int(parts[0]) > 0 and int(parts[1]) > 0:
					DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))
		var vsync_on: bool = bool(s.get("vsync", true))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_on else DisplayServer.VSYNC_DISABLED)
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.scaling_3d_scale = clampf(float(s.get("render_scale", 1.0)), 0.6, 1.0)
		# H-M06 carries: `motion_blur` has no Godot 4 renderer effect to drive
		# (accepted + persisted above, visually a no-op); `fov` stays vertical
		# storage (settings_ui._horizontal_fov renders the 85 hFOV label, the
		# thief rig takes base_fov at build, staged cameras keep scene framing
		# such as main_menu STARTSCREEN_CAM_VFOV), so boot never rewrites a
		# staged camera here.
	# Locale is save data, not a display-server setting: apply on headless too so
	# tests/export scripts see the same UI language as a client boot.
	var locale_code: String = str(s.get("locale", "en")).strip_edges()
	if locale_code == "":
		locale_code = "en"
	var loc: Node = get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("set_locale"):
		loc.call("set_locale", locale_code)
	else:
		TranslationServer.set_locale(locale_code)


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _apply_bus_direct(bus_name: String, bus_vol: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(bus_vol, 0.001)))
	AudioServer.set_bus_mute(idx, bus_vol <= 0.001)


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _default_loadout() -> Dictionary:
	return {
		"head": "",
		"body": "",
		"calling_card": "",
		# KF03 slots: 1 Zipwire (signature), 2 Smoke Bomb, 3 empty/swappable,
		# 4 Vistara Diamond (signature). Active indices are UI state only.
		"tools": ["zipwire", "smoke_bomb", "", "vistara_diamond"],
		"perks": [],
		"active_tool": 0,
		"active_tool_id": "zipwire",
	}


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _default_personal_quest_entry() -> Dictionary:
	return { "stage": "", "owl": "none", "facts": [] }


## Canonical payout record (last_match / pending_payout). Every field is
## authored by src/interact/loot_inventory.build_payout; unknown keys are
## dropped by _normalise_payout so a save cannot mint new state.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _default_payout_record() -> Dictionary:
	return {
		"match_id": "",
		"mission_id": "",
		"contract_order": 0,
		"map_id": "",
		"outcome": "none",
		"original": 0,
		"kept": 0,
		"stashed": 0,
		"reward": 0,
		"score": 0,
		"money_taken": 0,
		"stealth_mult": 1.0,
		"loot_mult": 1.0,
		"escape_order_placement": -1,
		"objectives_complete": false,
		"capture": false,
		"free_play": false,
		"applied": false,
		"banked": 0,
		"carried": [],
	}


## Canonical schema. `equipped_loadout` is keyed by thief id so Spider and
## Chameleon keep independent cosmetics/tools (the old flat "loadout" key and
## the array form are migrated in _ensure_defaults). `personal_quest` is keyed
## the same way: a thief's chain record holds {stage, owl, facts} and unknown
## keys inside it are preserved by _ensure_personal_quest.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _defaults() -> Dictionary:
	return {
		"save_schema": SAVE_SCHEMA_VERSION,
		"loot_schema": LOOT_SCHEMA_VERSION,
		"last_match": _default_payout_record(),
		"pending_payout": _default_payout_record(),
		"applied_matches": [],
		"xp": 0,
		"level": 1,
		"completed_contracts": {},
		"unlocked_tools": STARTER_TOOLS.duplicate(),
		"unlocked_perks": ["novice_difficulty", "guildhall", "old_manor", "spider"],
		"unlocked_cosmetics": STARTER_COSMETICS.duplicate(),
		"unlock_ids_schema": UNLOCK_IDS_SCHEMA_VERSION,
		"unlock_ids_migrated": false,
		# Authored FTUE bankroll (project.ftue_min_thieves_den_money = 5000): a
		# new profile starts with the Thieves' Den minimum, not 0. Existing
		# profiles are raised once by _migrate_progression().
		"currency": Progression.ftue_min_thieves_den_money(),
		# C3-04 (docs/re_validation/cycle3_hud_payout.md): persisted FTUE state
		# mirroring UTATSaveGame FtueState (ETATSavedFtueState 0=Unstarted,
		# 1=InThievesDen, 2=Complete). Zero-default == Unstarted (struct
		# zero-default assumption flagged in C3-04; CDO default not dumped).
		# Schema-known so _merge_into keeps it across loads.
		"ftue_state": 0,
		"progression_schema": PROGRESSION_SCHEMA_VERSION,
		"progression_migrated": false,
		"player_name": DEFAULT_PLAYER_NAME,
		"player_name_migrated": false,
		"equipped_loadout": { "spider": _default_loadout(), "chameleon": _default_loadout() },
		"active_decoration": "faberge_egg",
		# 03-04/L1-F08 per-pedestal sentinels (4 Major areas, KF005/KF006
		# simultaneous displays): schema-known keys so _merge_into keeps
		# them; "" seeds trigger the pedestal's legacy-key migration on
		# _ready (existing profiles keep their current display), fresh
		# profiles fall through to the "faberge_egg" default there.
		"active_decoration_0": "",
		"active_decoration_1": "",
		"active_decoration_2": "",
		"active_decoration_3": "",
		"personal_quest_schema": PERSONAL_QUEST_SCHEMA_VERSION,
		"personal_quest_migrated": false,
		"personal_quest": {
			"spider": _default_personal_quest_entry(),
			"chameleon": _default_personal_quest_entry(),
		},
		"settings_schema": SETTINGS_SCHEMA_VERSION,
		"settings": {
			"mouse_sensitivity": 0.0025,
			"invert_y": false,
			"sprint_toggle": true, # C10-3: authored SprintToggle=True (DefaultGameUserSettings.ini:2)
			"reduced_camera_bounce": false,
			"fov": AUTHORED_FOV_DEG,
			"fov_migrated": false,
			"vsync": true,
			# C10-3: authored 100 (DefaultGameUserSettings.ini:17-20) == 1.0.
			"master_volume": 1.0,
			"music_volume": 1.0,
			"sfx_volume": 1.0,
			"ambience_volume": 1.0,
			"ui_volume": 1.0,
			"dialogue_volume": 1.0,
			"fullscreen": false,
			"window_mode": "windowed_fullscreen",
			# H-M06: authored ST_Settings rows with no extracted backing values.
			# display_monitor is applied at boot via window_set_current_screen
			# (-1 = unset sentinel: keep the current screen; an explicit 0 or
			# higher is clamped to the live screens and applied); motion_blur
			# is accepted and persisted but has no Godot 4 renderer effect to
			# drive, so it stays a documented no-op until a port effect exists.
			"display_monitor": -1,
			"motion_blur": true, # C10-3: authored MotionBlur=True; honest no-op key (no Godot 4 renderer effect, no UI row presents it as working)
			"gamepad_sensitivity": 0.0025,
			"gamepad_invert_y": false,
			"render_scale": 1.0,
			"graphics_quality": GRAPHICS_QUALITY_DEFAULT,
			"touch_sensitivity": 2.5,
			"mobile_quality": "balanced",
			"locale": "en",
			# Live settings_ui.gd / input_rebinder.gd keys (#382): they must be
			# in the schema or _merge_into drops them on every load (rebinds
			# and video/sensitivity choices reset to authored defaults).
			# Defaults mirror settings_ui.reset_defaults().
			"bindings": {},
			"bindings_schema": 1,
			"resolution": DEFAULT_RESOLUTION,
			"fps_limit": "unlimited",
			"mouse_look_sensitivity": "Normal",
			"gamepad_look_sensitivity": "Normal",
			"gamepad_move_sensitivity": "Normal",
		},
	}


## Loadout accessors used by the wardrobe and gameplay identity code.
## RE-N-04: the returned entry is a deep copy so a caller appending to
## `tools` (or mutating a nested value) cannot change persisted state without
## going through set_loadout() + write_save().
## Steam: UTATSaveGame::GetCharacterLoadout (TAT.hpp:12338); port mirror over equipped_loadout
func get_loadout(thief_id: String) -> Dictionary:
	var eq: Variant = data.get("equipped_loadout", {})
	if eq is Dictionary and (eq as Dictionary).get(thief_id) is Dictionary:
		var out: Dictionary = _default_loadout()
		out.merge(((eq as Dictionary)[thief_id] as Dictionary).duplicate(true), true)
		return out
	return _default_loadout()


## Steam: UTATSaveGame::UpdateCharacterLoadout (TAT.hpp:12309) (12308 UpdateGearLoadout class);
## port mirror, seat-validated
func set_loadout(thief_id: String, loadout: Dictionary) -> void:
	if not (data.get("equipped_loadout") is Dictionary):
		data["equipped_loadout"] = {}
	var eq: Dictionary = data["equipped_loadout"] as Dictionary
	var entry: Dictionary = _default_loadout()
	entry.merge(loadout, true)
	# C6-L3-03 (audit3_economy.md §3a): enforce the authored loadout below
	# the wardrobe press handlers before persisting — the old blind merge
	# seated any id a caller handed in (including the unpurchased
	# slither_sap, and a Secondary in the Primary seat). Each seat must
	# name a tool of its own category (LOADOUT_*_SAVE_IDS) that the profile
	# owns (unlocked_tools, or an always-owned row); a refused seat falls
	# back to that seat's authored default (signature Primary, smoke_bomb
	# Secondary-A, empty Secondary-B). tools[3] is the fixed Vistara
	# overlay seat, never a swappable tool.
	var tools_v: Variant = entry.get("tools", [])
	if tools_v is Array:
		var tools: Array = (tools_v as Array).duplicate()
		var unlocked_v: Variant = data.get("unlocked_tools", [])
		var unlocked: Array = unlocked_v as Array if unlocked_v is Array else []
		if tools.size() > 0:
			var primary_id: String = str(tools[0])
			if (not LOADOUT_PRIMARY_SAVE_IDS.has(primary_id)
					or not _loadout_tool_owned(primary_id, unlocked)):
				tools[0] = "glamour" if thief_id == "chameleon" else "zipwire"
		if tools.size() > 1:
			var seat_a: String = str(tools[1])
			if (not LOADOUT_SECONDARY_SAVE_IDS.has(seat_a)
					or not _loadout_tool_owned(seat_a, unlocked)):
				tools[1] = "smoke_bomb"
		if tools.size() > 2:
			var seat_b: String = str(tools[2])
			if seat_b != "" and (not LOADOUT_SECONDARY_SAVE_IDS.has(seat_b)
					or not _loadout_tool_owned(seat_b, unlocked)
					or seat_b == str(tools[1])):
				tools[2] = ""
		if tools.size() > 3:
			tools[3] = "vistara_diamond"
		entry["tools"] = tools
	eq[thief_id] = entry
	data["equipped_loadout"] = eq


## C6-L3-03 ownership leg of set_loadout sanitisation: always-owned rows
## (free/signature/built-in, LOADOUT_ALWAYS_OWNED_SAVE_IDS) or the
## profile's unlocked_tools.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _loadout_tool_owned(save_id: String, unlocked: Array) -> bool:
	return LOADOUT_ALWAYS_OWNED_SAVE_IDS.has(save_id) or unlocked.has(save_id)


## Recursive type-checked merge. Only known keys with compatible types are
## accepted; a wrong-typed value (e.g. "currency": "bad") leaves the default
## intact instead of crashing the first caller that casts it.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _merge_validated(incoming: Dictionary) -> void:
	_merge_into(incoming, data, _defaults())


## One merge level. `schema` is the matching default dictionary for `target`.
## A dictionary whose schema default is an empty Dictionary is free-form
## (today only completed_contracts): its unknown keys are accepted whether the
## live target is empty or already populated, so a second load_save() keeps
## accepting new completion rows. Unknown keys anywhere else (root, settings,
## loadout) stay ignored. Deriving this from the live target's emptiness made
## a populated map reject new rows; aliasing an empty target to the root made
## every completion row look like an unknown root key.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _merge_into(incoming: Dictionary, target: Dictionary, schema: Dictionary) -> void:
	for key_v: Variant in incoming.keys():
		var key: String = str(key_v)
		if not target.has(key):
			if schema.is_empty():
				target[key] = _duplicate_freeform(incoming[key_v])
			continue
		var base: Variant = target[key]
		var inc: Variant = incoming[key_v]
		# Per-thief chain records are free-form on purpose: replacement keeps
		# unknown entry keys, which _ensure_personal_quest then normalizes in
		# place. This must run before the generic dict merge, or the schema
		# walk drops keys it does not know.
		if key == PERSONAL_QUEST_KEY and inc is Dictionary:
			target[key] = (inc as Dictionary).duplicate(true)
			continue
		# Payout records are strict, normalised dictionaries: the authored field
		# set is the schema, so a save can never mint a new payout key.
		if key == "last_match" or key == "pending_payout":
			target[key] = _normalise_payout(inc)
			continue
		# Applied-id ledger (F-ALPHA-01): element-cleaned on every load so a
		# hand-edited entry can never smuggle a non-string or an oversized id
		# into the duplicate guard. A missing key is backfilled from the
		# trusted last_match record by _ensure_defaults, not here.
		if key == "applied_matches":
			target[key] = _normalise_applied_ledger(inc)
			continue
		if base is Dictionary and inc is Dictionary:
			var child_schema: Dictionary = {}
			var schema_v: Variant = schema.get(key, null)
			if schema_v is Dictionary:
				child_schema = schema_v as Dictionary
			_merge_into(inc as Dictionary, base as Dictionary, child_schema)
		elif key == "equipped_loadout" and (inc is Array or inc is Dictionary):
			target[key] = inc  # normalized by _ensure_defaults
		elif base is Array:
			if inc is Array:
				target[key] = (inc as Array).duplicate(true)
		elif typeof(base) == typeof(inc) \
				or (base is int and inc is float) \
				or (base is float and inc is int):
			target[key] = inc


## Free-form values have no schema to validate against, but they are still
## duplicated so a parsed JSON tree never aliases the live save map.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _duplicate_freeform(value: Variant) -> Variant:
	if value is Dictionary:
		return (value as Dictionary).duplicate(true)
	if value is Array:
		return (value as Array).duplicate(true)
	return value


## Strict payout normaliser (W7S-S2). Only the authored fields survive, each
## coerced to its schema type and bounded; unknown keys are dropped. An array
## of carried entries is normalised the same way (name/value/tier/slot cost/
## quest flag), capped at PAYOUT_MAX_CARRIED.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _normalise_payout(incoming: Variant) -> Dictionary:
	var out: Dictionary = _default_payout_record()
	if not (incoming is Dictionary):
		return out
	var src: Dictionary = incoming as Dictionary
	out["match_id"] = str(src.get("match_id", "")).strip_edges().substr(0, PAYOUT_MAX_ID_CHARS).strip_edges()
	out["mission_id"] = str(src.get("mission_id", "")).substr(0, PAYOUT_MAX_ID_CHARS)
	out["map_id"] = str(src.get("map_id", "")).substr(0, 64)
	var outcome: String = str(src.get("outcome", "none"))
	if not (outcome in ["none", "escape", "capture", "timeout"]):
		outcome = "none"
	out["outcome"] = outcome
	out["contract_order"] = maxi(_payout_int(src.get("contract_order", 0)), 0)
	for key: String in ["original", "kept", "stashed", "reward", "score", "money_taken", "banked"]:
		out[key] = maxi(_payout_int(src.get(key, 0)), 0)
	out["stealth_mult"] = clampf(_payout_float(src.get("stealth_mult", 1.0)), 0.0, 16.0)
	out["loot_mult"] = clampf(_payout_float(src.get("loot_mult", 1.0)), 0.0, 16.0)
	# W2-T04: BPUI_PostMatchRackup EscapeOrderPlacement. -1 = no escape order
	# assigned (solo / not escaped / corrupt input); the ranking bonus fails
	# closed to 0 below 0 or above the curve's last key. Display-only in the
	# record: the XP credit reads placement via _escape_order_bonus(), never
	# from a save-authored value.
	out["escape_order_placement"] = clampi(_payout_int(src.get("escape_order_placement", -1)), -1, 3)
	out["objectives_complete"] = _payout_bool(src.get("objectives_complete", false))
	out["capture"] = _payout_bool(src.get("capture", false))
	out["free_play"] = _payout_bool(src.get("free_play", false))
	out["applied"] = _payout_bool(src.get("applied", false))
	var carried_in: Variant = src.get("carried", [])
	var carried: Array = []
	if carried_in is Array:
		for entry_v: Variant in (carried_in as Array):
			if carried.size() >= PAYOUT_MAX_CARRIED:
				break
			if not (entry_v is Dictionary):
				continue
			var entry: Dictionary = entry_v as Dictionary
			var tier: String = str(entry.get("tier", "minor"))
			if not (tier in ["minor", "major", "quest"]):
				tier = "minor"
			carried.append({
				"name": str(entry.get("name", "")).substr(0, 96),
				"display_name": str(entry.get("display_name", "")).substr(0, 96),
				"value": maxi(_payout_int(entry.get("value", 0)), 0),
				"tier": tier,
				"slot_cost": clampi(_payout_int(entry.get("slot_cost", 1)), 0, 12),
				"is_quest_item": _payout_bool(entry.get("is_quest_item", false)),
				"is_large_carry": _payout_bool(entry.get("is_large_carry", false)),
				"loot_tag": str(entry.get("loot_tag", "")).substr(0, 96),
				"objective_id": str(entry.get("objective_id", "")).substr(0, 64),
			})
	out["carried"] = carried
	return out


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _payout_int(value: Variant) -> int:
	if value is int:
		return int(value)
	if value is float:
		if is_finite(float(value)):
			return int(value)
		return 0
	return 0


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _payout_float(value: Variant) -> float:
	if value is float:
		return float(value) if is_finite(float(value)) else 1.0
	if value is int:
		return float(value)
	return 1.0


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _payout_bool(value: Variant) -> bool:
	if value is bool:
		return bool(value)
	return false


## Strict ledger normaliser (F-ALPHA-01). Keeps blank-free match_id strings
## (bounded to PAYOUT_MAX_ID_CHARS), deduped, oldest first, capped at
## APPLIED_MATCH_LEDGER_CAP with the oldest evicted first. A non-array ledger
## is corrupt: fail closed by rebuilding from `anchor_id` (the trusted
## last_match record) instead of assuming an empty history — and never by
## minting. `anchor_id` is appended when absent so a pre-ledger save keeps
## its last banked id across the upgrade.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _normalise_applied_ledger(value: Variant, anchor_id: String = "") -> Array:
	var out: Array = []
	if value is Array:
		for entry_v: Variant in (value as Array):
			if not (entry_v is String):
				continue
			var entry: String = str(entry_v).strip_edges().substr(0, PAYOUT_MAX_ID_CHARS)
			if entry == "" or out.has(entry):
				continue
			out.append(entry)
	var anchor: String = anchor_id.strip_edges().substr(0, PAYOUT_MAX_ID_CHARS)
	if anchor != "" and not out.has(anchor):
		out.append(anchor)
	var size_before: int = out.size()
	while out.size() > APPLIED_MATCH_LEDGER_CAP:
		out.pop_front()
	var evicted: int = size_before - out.size()
	if evicted > 0:
		# #99: backfill eviction is data, not silence. One summary warning per
		# call (a corrupt oversize ledger must not warn once per id per load);
		# the production append path warns per eviction in _ledger_append().
		_ledger_evicted_total += evicted
		_last_ledger_evicted = _evicted_oldest_id(value, anchor, evicted)
		push_warning("[save_system] applied ledger over cap %d: evicted %d oldest id(s) (oldest '%s'); an evicted id can re-bank after %d other runs" % [
			APPLIED_MATCH_LEDGER_CAP, evicted, _last_ledger_evicted, APPLIED_MATCH_LEDGER_CAP])
	return out


## Oldest evicted id for the backfill summary: the first kept-valid entry of
## the incoming array, i.e. what the oldest-first eviction dropped first.
## Best-effort labelling for the warning only; the count is the contract (see
## ledger_eviction_detail()).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _evicted_oldest_id(value: Variant, anchor_id: String, evicted: int) -> String:
	if evicted <= 0:
		return ""
	if value is Array:
		for entry_v: Variant in (value as Array):
			if not (entry_v is String):
				continue
			var entry: String = str(entry_v).strip_edges().substr(0, PAYOUT_MAX_ID_CHARS)
			if entry != "":
				return entry
	return anchor_id


## Trusted migration anchor: the last_match id, but only when that record was
## really banked (applied). A staged-but-never-applied id must NOT enter the
## ledger, or the first real bank of that id would be rejected as a duplicate
## (upgrade loss). Returns "" when there is nothing to anchor.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _applied_anchor_id() -> String:
	var last: Dictionary = _normalise_payout(data.get("last_match"))
	if str(last.get("match_id", "")) != "" and bool(last.get("applied", false)):
		return str(last.get("match_id", ""))
	return ""


## Append one banked id (newest last), evicting the oldest past the cap.
## Blank ids are never ledgered: the duplicate guard keys on non-blank ids.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _ledger_append(match_id: String) -> void:
	var clean: String = match_id.strip_edges().substr(0, PAYOUT_MAX_ID_CHARS)
	if clean == "":
		return
	var ledger: Array = _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id())
	if not ledger.has(clean):
		ledger.append(clean)
	while ledger.size() > APPLIED_MATCH_LEDGER_CAP:
		# #99: the production-path eviction alert. At most one eviction per
		# bank (the ledger is already capped on entry); it names the id so a
		# re-bank of that id after 128 runs is attributable, not mysterious.
		var dropped: Variant = ledger.pop_front()
		_ledger_evicted_total += 1
		_last_ledger_evicted = str(dropped)
		push_warning("[save_system] applied ledger full (%d): evicted oldest match '%s'; it can re-bank after %d other runs" % [
			APPLIED_MATCH_LEDGER_CAP, _last_ledger_evicted, APPLIED_MATCH_LEDGER_CAP])
	data["applied_matches"] = ledger


## #99 eviction signal: {total, last_id}. `total` counts every evicted id on
## this instance (append path + backfill path); `last_id` is the most recently
## evicted oldest id ("" when nothing has ever been evicted).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func ledger_eviction_detail() -> Dictionary:
	return { "total": _ledger_evicted_total, "last_id": _last_ledger_evicted }


## #99 carried-overflow signal: {total, last_dropped}. `total` counts every
## carried entry dropped by the PAYOUT_MAX_CARRIED cap on this instance;
## `last_dropped` is the drop count of the most recent bank/stage call (0 when
## the last call truncated nothing).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func carried_overflow_detail() -> Dictionary:
	return { "total": _carried_truncated_total, "last_dropped": _carried_truncated_last }


## 07F-34: counted blank match_id rejects on this instance.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func blank_match_id_reject_detail() -> Dictionary:
	return { "total": _blank_match_id_rejects }


## #99: count the carried entries an incoming payout would lose to the record
## cap, before normalising. The live bag (12 authored slots) can never reach
## the 64-entry record cap; a drop means a hand-crafted or legacy staged
## record, and it warns instead of truncating silently.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _note_carried_overflow(incoming: Variant) -> void:
	if not (incoming is Dictionary):
		_carried_truncated_last = 0
		return
	var carried_in: Variant = (incoming as Dictionary).get("carried", [])
	if not (carried_in is Array):
		_carried_truncated_last = 0
		return
	var dropped: int = maxi((carried_in as Array).size() - PAYOUT_MAX_CARRIED, 0)
	_carried_truncated_last = dropped
	if dropped > 0:
		_carried_truncated_total += dropped
		push_warning("[save_system] payout carried list truncated: %d of %d entries dropped at the %d-entry record cap" % [
			dropped, (carried_in as Array).size(), PAYOUT_MAX_CARRIED])


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _ensure_defaults() -> void:
	var defaults: Dictionary = _defaults()
	# W7S-S2 loot/payout layer: old saves have no root schema stamp, no
	# loot_schema and no payout records. Backfill the current shape in memory;
	# _migrate_save_schema() persists the stamps.
	if not data.has("save_schema"):
		data["save_schema"] = int(defaults["save_schema"])
	if not data.has("loot_schema"):
		data["loot_schema"] = int(defaults["loot_schema"])
	data["last_match"] = _normalise_payout(data.get("last_match"))
	data["pending_payout"] = _normalise_payout(data.get("pending_payout"))
	# F-ALPHA-01: a pre-ledger save carries only last_match; backfill its
	# banked id (if any) so the upgrade neither double-banks nor loses it.
	data["applied_matches"] = _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id())
	# Backfill the PG-6 bus volumes on old saves that predate them.
	if data.has("settings") and data["settings"] is Dictionary:
		var s: Dictionary = data["settings"] as Dictionary
		var fallback_vol: float = clampf(float(s.get("sfx_volume", 1.0)), 0.0, 1.0)
		for bus_key: String in ["ambience_volume", "ui_volume", "dialogue_volume"]:
			if not s.has(bus_key):
				s[bus_key] = fallback_vol
		# Locale is a short shipped code; a missing/wrong-typed/blank value
		# falls back to the authored English table (Loc still validates it).
		if (not s.has("locale")
				or not (s["locale"] is String)
				or str(s["locale"]).strip_edges() == ""):
			s["locale"] = "en"
		# Desktop quality ladder: a hand-edited or legacy save may carry an
		# unknown value; WeatherProfile would silently fall back to high, but
		# the settings UI needs a canonical stored key. Normalise in place.
		var gq: Variant = s.get("graphics_quality", GRAPHICS_QUALITY_DEFAULT)
		# "custom" is a stored preset, not a ladder rung: settings_ui writes
		# it when the player moves render_scale off a preset (#382). It must
		# survive load instead of being reset to the ladder default.
		if gq is String and str(gq).to_lower() == "custom":
			s["graphics_quality"] = "custom"
		elif not (gq is String) or not GRAPHICS_QUALITY_KEYS.has(str(gq).to_lower()):
			s["graphics_quality"] = GRAPHICS_QUALITY_DEFAULT
		else:
			s["graphics_quality"] = str(gq).to_lower()
	for key: Variant in defaults.keys():
		var k: String = str(key)
		if not data.has(k):
			data[k] = (defaults[k] as Variant)
	# Validated player handle: type and length are checked here so every
	# consumer can trust GameState.player_name/SaveSystem.data["player_name"].
	# Blank stays blank (the UI then shows the authored thief title).
	var pn_v: Variant = data.get("player_name", "")
	if not (pn_v is String):
		data["player_name"] = DEFAULT_PLAYER_NAME
	else:
		data["player_name"] = str(pn_v).strip_edges().substr(0, MAX_PLAYER_NAME_CHARS)
	# Legacy saves may use "slithersap" without underscore; normalize it.
	if data.has("unlocked_tools") and data["unlocked_tools"] is Array:
		var tools: Array = data["unlocked_tools"] as Array
		if tools.has("slithersap") and not tools.has("slither_sap"):
			tools.append("slither_sap")
	# Guarantee the two starter tools even if an old save overwrote the list.
	for starter: String in STARTER_TOOLS:
		var arr: Array = data["unlocked_tools"] as Array
		if not arr.has(starter):
			arr.append(starter)
	# Guarantee starter perks / cosmetics on old saves.
	if data.has("unlocked_perks") and data["unlocked_perks"] is Array:
		var perks: Array = data["unlocked_perks"] as Array
		for pid: String in STARTER_PERKS:
			if not perks.has(pid):
				perks.append(pid)
	if data.has("unlocked_cosmetics") and data["unlocked_cosmetics"] is Array:
		var cosmetics: Array = data["unlocked_cosmetics"] as Array
		for cid: String in STARTER_COSMETICS:
			if not cosmetics.has(cid):
				cosmetics.append(cid)
	# Normalize every legacy loadout shape into the per-thief canonical dict.
	var eq_v: Variant = data.get("equipped_loadout", null)
	if eq_v is Array:
		var legacy_tools: Array = eq_v as Array
		var lo: Dictionary = _default_loadout()
		lo["tools"] = legacy_tools.duplicate()
		data["equipped_loadout"] = { "spider": lo, "chameleon": _default_loadout() }
	elif eq_v is Dictionary and (eq_v as Dictionary).has("thief_id"):
		var flat: Dictionary = eq_v as Dictionary
		var cur: Dictionary = _default_loadout()
		for field: String in ["head", "body", "calling_card", "active_tool_id"]:
			if flat.has(field):
				cur[field] = str(flat[field])
		cur["active_tool"] = int(flat.get("active_tool", 0))
		data["equipped_loadout"] = { "spider": cur, "chameleon": _default_loadout() }
	var legacy_flat: Variant = data.get("loadout", null)
	if legacy_flat is Dictionary:
		var tid: String = str((legacy_flat as Dictionary).get("thief_id", "spider"))
		set_loadout(tid, legacy_flat as Dictionary)
		data.erase("loadout")
	var eq: Dictionary = data["equipped_loadout"] as Dictionary
	for thief: String in ["spider", "chameleon"]:
		if not (eq.get(thief) is Dictionary):
			eq[thief] = _default_loadout()
	_ensure_personal_quest()


## Stage ordering index (invalid -> -1) for the personal-quest record.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _personal_stage_index(stage: String) -> int:
	return PERSONAL_QUEST_STAGES.find(stage)


## Normalize the persisted personal-quest subtree in place. Known keys are
## type/domain-checked, facts are filtered to the seven authored ids and
## deduped, and the stage/owl pair is made self-consistent:
##   * facts raise the stage to the earliest beat they prove;
##   * "info"/"complete" need GotInfo and a delivered Owl (the 04 clamp);
##   * "delivered"+ needs HandedOff, otherwise the stage holds at "carrying";
##   * "carrying" needs the Owl held, "delivered"+ needs it delivered, and
##     anything earlier resets the Owl to "none".
## Unknown keys (entry-level and thief-level) are preserved untouched.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _ensure_personal_quest() -> void:
	var root_v: Variant = data.get(PERSONAL_QUEST_KEY, {})
	if not (root_v is Dictionary):
		root_v = {}
	var root: Dictionary = root_v as Dictionary
	# Schema marker: keep a newer integer schema intact (forward-compatible),
	# but never leave a missing/corrupt value below the known version.
	var schema_v: Variant = data.get("personal_quest_schema", 0)
	if not (schema_v is int) or int(schema_v) < PERSONAL_QUEST_SCHEMA_VERSION:
		data["personal_quest_schema"] = PERSONAL_QUEST_SCHEMA_VERSION
	for thief: String in PERSONAL_QUEST_THIEVES:
		var entry_v: Variant = root.get(thief, null)
		if not (entry_v is Dictionary):
			entry_v = _default_personal_quest_entry()
		var entry: Dictionary = entry_v as Dictionary
		var stage: String = str(entry.get("stage", ""))
		if _personal_stage_index(stage) < 0:
			stage = ""
		var owl: String = str(entry.get("owl", "none"))
		if not PERSONAL_QUEST_OWL_STATES.has(owl):
			owl = "none"
		var facts: Array = []
		var facts_v: Variant = entry.get("facts", [])
		if facts_v is Array:
			for fact_v: Variant in facts_v as Array:
				if not (fact_v is String):
					continue
				var fact_id: String = str(fact_v).strip_edges()
				if fact_id == "" or not PERSONAL_QUEST_PERSISTED_FACTS.has(fact_id):
					continue
				if not facts.has(fact_id):
					facts.append(fact_id)
		# Facts prove a minimum stage even if the stage write was lost.
		for fact_id: String in facts:
			var implied: String = str(PERSONAL_QUEST_FACT_STAGES.get(fact_id, ""))
			if _personal_stage_index(implied) > _personal_stage_index(stage):
				stage = implied
		# 04 clamps: never claim info/complete without the informant fact.
		if _personal_stage_index(stage) >= _personal_stage_index("info") \
				and not facts.has(PERSONAL_QUEST_FACT_GOT_INFO):
			stage = "delivered"
		# The drop needs the courier hand-off; without its fact hold at carrying.
		if _personal_stage_index(stage) >= _personal_stage_index("delivered") \
				and not facts.has(PERSONAL_QUEST_FACT_HANDED_OFF):
			stage = "carrying"
		# Owl consistency mirrors the stage beats.
		var stage_idx: int = _personal_stage_index(stage)
		if stage_idx >= _personal_stage_index("delivered"):
			owl = "delivered"
		elif stage_idx >= _personal_stage_index("carrying"):
			owl = "held"
		else:
			owl = "none"
		entry["stage"] = stage
		entry["owl"] = owl
		entry["facts"] = facts
		root[thief] = entry
	data[PERSONAL_QUEST_KEY] = root


## One-time personal-quest migration. No shipped build wrote this record, so
## the migration only backfills the per-thief entries and stamps the flag;
## it exists so a later schema bump rewrites an old save exactly once.
## Returns true when the save should be persisted.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_personal_quest() -> bool:
	if bool(data.get("personal_quest_migrated", false)):
		return false
	data["personal_quest_schema"] = PERSONAL_QUEST_SCHEMA_VERSION
	data["personal_quest_migrated"] = true
	return true


## One-time authored-progression migration (W9-P1). The shipped profile starts
## with the authored Thieves' Den bankroll (project.ftue_min_thieves_den_money
## = 5000), but a save written before W9-P1 starts at 0. An existing profile is
## raised to the floor exactly once — and only while it has never completed a
## contract, so a veteran who spent everything is never handed free money.
## `progression_migrated` records the decision so spending below the floor
## afterwards is permanent. Returns true when the save should be persisted.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_progression() -> bool:
	var already: bool = bool(data.get("progression_migrated", false))
	# PR#459 #57 (existing-profile migration): a pre-FTUE-key save (or any
	# profile that already has campaign progress) with ftue_state still
	# Unstarted(0) is NOT a genuinely new profile — it predates the gate or
	# has plainly played. Advance it to Complete(2) below so the main-menu
	# Play gate (main_menu.gd _apply_play_button_visibility) does not hide
	# normal Play for veterans. Genuinely new profiles (no contracts, no
	# XP, no wallet progress) keep Unstarted so the tutorial-first flow is
	# preserved; the authored Complete transition itself lives in
	# mission_controller._mark_ftue_complete_if_tutorial.
	var played_v: Variant = data.get("completed_contracts", {})
	var has_played: bool = (played_v is Dictionary and not (played_v as Dictionary).is_empty()) \
		or int(data.get("xp", 0)) > 0
	if not has_played:
		var floor_probe: int = Progression.ftue_min_thieves_den_money()
		has_played = int(data.get("currency", 0)) > maxi(floor_probe, 0)
	if has_played and int(data.get("ftue_state", 0)) < 2:
		data["ftue_state"] = 2
		already = false
	if already:
		return false
	var cc_v: Variant = data.get("completed_contracts", {})
	var has_contracts: bool = cc_v is Dictionary and not (cc_v as Dictionary).is_empty()
	var floor_money: int = Progression.ftue_min_thieves_den_money()
	if not has_contracts and int(data.get("currency", 0)) < floor_money:
		data["currency"] = floor_money
	data["progression_schema"] = PROGRESSION_SCHEMA_VERSION
	data["progression_migrated"] = true
	return true


## Stored levels are legacy: old saves used `xp / 500 + 1`, which is higher
## than the authored curve allows once XP passes 2500. The runtime level is
## therefore always re-derived from XP and never trusted; W9-P1 caps it at the
## authored 25 (Progression.maximum_level) while keeping every XP point.
## Steam: UTATSaveGame::OnXPProgressionChanged (TAT.hpp:12288) / GetXP (TAT.hpp:12327);
## port mirror re-derives level from XP over the authored progression curve
func _sync_level_from_xp() -> void:
	var raw: Variant = data.get("xp", 0)
	var xp: int = clampi(int(raw), 0, MAX_SAVE_XP)
	# Only rewrite XP when clamping actually changes it, so valid saves keep
	# their stored numeric representation; the level value is always recomputed.
	if xp != int(raw) or not (raw is int or raw is float):
		data["xp"] = xp
	data["level"] = level_for_xp(xp)


## One-time FOV migration for settings schema v2 (see the constants above).
## Runs after the defaults merge so a legacy save's `settings.fov` survives as
## data (not the new default). Only the exact legacy default 75.0 is rewritten;
## an explicit 65 stays 65. Returns true when the save should be persisted.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_settings_schema() -> bool:
	var s: Dictionary = get_settings()
	var schema: int = int(data.get("settings_schema", 1))
	var migrated: bool = bool(s.get("fov_migrated", false))
	if schema >= SETTINGS_SCHEMA_VERSION and migrated:
		return false
	if (not migrated
			and s.has("fov")
			and is_equal_approx(float(s.get("fov", 0.0)), LEGACY_FOV_DEFAULT)):
		s["fov"] = AUTHORED_FOV_DEG
	s["fov_migrated"] = true
	data["settings_schema"] = SETTINGS_SCHEMA_VERSION
	return true


## One-time identity migration: early saves defaulted the handle to the
## capture machine's Steam persona. Only that exact value is rewritten to
## blank; any other explicit handle is preserved. `player_name_migrated`
## records the decision so a later explicit persona name (or the game writing
## new saves) never re-runs it. Returns true when the save should be persisted.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_player_name() -> bool:
	if bool(data.get("player_name_migrated", false)):
		return false
	var current: String = str(data.get("player_name", "")).strip_edges()
	if current == CAPTURE_PERSONA_NAME:
		data["player_name"] = ""
	data["player_name_migrated"] = true
	return true


## One-time catalog-id migration. Rewrites only ids the old UI shipped:
##   * tools:       "slithersap" -> "slither_sap", "fairy" -> "pickpocket_fairy"
##   * cosmetics:   short ledger ids -> authored outfit tags (see
##                  LEGACY_COSMETIC_TAGS; shared ids map to both thieves)
##   * loadout:     a short head/body/card id -> the authored tag for that thief
## Unknown ids (a newer build's, a hand-edited one) are copied through
## untouched, list order is preserved, and duplicates collapse to the first
## occurrence. `unlock_ids_migrated` makes this run exactly once.
## Returns true when the save should be persisted.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_unlock_ids() -> bool:
	if bool(data.get("unlock_ids_migrated", false)):
		return false
	data["unlocked_tools"] = _migrate_id_list(
		data.get("unlocked_tools", []), LEGACY_TOOL_IDS, {}
	)
	data["unlocked_cosmetics"] = _migrate_id_list(
		data.get("unlocked_cosmetics", []), {}, LEGACY_COSMETIC_TAGS
	)
	var eq_v: Variant = data.get("equipped_loadout", {})
	if eq_v is Dictionary:
		var eq: Dictionary = eq_v as Dictionary
		for thief: String in eq.keys():
			var entry_v: Variant = eq[thief]
			if not (entry_v is Dictionary):
				continue
			var entry: Dictionary = entry_v as Dictionary
			for field: String in ["head", "body", "calling_card"]:
				var current: String = str(entry.get(field, "")).strip_edges()
				if current == "" or current.contains("."):
					continue
				entry[field] = _legacy_cosmetic_tag(current, str(thief), field)
			# Slot tool ids too, or the Wardrobe cannot resolve a legacy
			# "slithersap" against the authored catalog and drops the slot.
			entry["tools"] = _migrate_id_list(
				entry.get("tools", []), LEGACY_TOOL_IDS, {}
			)
			eq[thief] = entry
		data["equipped_loadout"] = eq
	data["unlock_ids_schema"] = UNLOCK_IDS_SCHEMA_VERSION
	data["unlock_ids_migrated"] = true
	return true


## Map one legacy id through `direct` (id -> id) then through `multi`
## (id -> Array of ids); anything unknown is kept verbatim.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_id_list(value: Variant, direct: Dictionary, multi: Dictionary) -> Array:
	var out: Array = []
	if value is Array:
		for id_v: Variant in value as Array:
			if not (id_v is String):
				continue
			var raw: String = str(id_v).strip_edges()
			if raw == "":
				continue
			if direct.has(raw):
				raw = str(direct[raw])
			if multi.has(raw):
				for mapped_v: Variant in multi[raw] as Array:
					var mapped: String = str(mapped_v)
					if mapped != "" and not out.has(mapped):
						out.append(mapped)
				continue
			if not out.has(raw):
				out.append(raw)
	return out


## Thief-scoped tag for a legacy loadout field. A shared short id resolves to
## that thief's authored row (the loadout always names its thief), falling back
## to the Spider row when the thief has no such cosmetic.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _legacy_cosmetic_tag(short_id: String, thief: String, field: String) -> String:
	var candidates: Array = []
	if LEGACY_COSMETIC_TAGS.has(short_id):
		candidates = (LEGACY_COSMETIC_TAGS[short_id] as Array).duplicate()
	if candidates.is_empty():
		return short_id
	var slot: String = "Head"
	if field == "body":
		slot = "Body"
	elif field == "calling_card":
		slot = "CallingCard"
	for mapped_v: Variant in candidates:
		var mapped: String = str(mapped_v)
		if mapped.begins_with("Outfit." + thief.capitalize() + "." + slot + "."):
			return mapped
	return str(candidates[0])


## W7S-S2 root migration: stamp save_schema 8 + loot_schema 1, then normalise
## both payout records. Returns true only when the persisted shape changed, so
## load_save writes the migration exactly once. Unknown payout keys are removed
## here (never minted).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _migrate_save_schema() -> bool:
	var before: String = JSON.stringify({
		"save_schema": data.get("save_schema", 0),
		"loot_schema": data.get("loot_schema", 0),
		"last_match": data.get("last_match", {}),
		"pending_payout": data.get("pending_payout", {}),
		"applied_matches": data.get("applied_matches", []),
	})
	var save_schema: int = int(data.get("save_schema", 0))
	if save_schema < SAVE_SCHEMA_VERSION:
		data["save_schema"] = SAVE_SCHEMA_VERSION
	var loot_schema: int = int(data.get("loot_schema", 0))
	if loot_schema < LOOT_SCHEMA_VERSION:
		data["loot_schema"] = LOOT_SCHEMA_VERSION
	data["last_match"] = _normalise_payout(data.get("last_match"))
	data["pending_payout"] = _normalise_payout(data.get("pending_payout"))
	# F-ALPHA-01 backfill (same anchor rule as _ensure_defaults): a pre-ledger
	# save keeps its banked last_match id; a never-applied id stays out.
	data["applied_matches"] = _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id())
	var after: String = JSON.stringify({
		"save_schema": data.get("save_schema", 0),
		"loot_schema": data.get("loot_schema", 0),
		"last_match": data.get("last_match", {}),
		"pending_payout": data.get("pending_payout", {}),
		"applied_matches": data.get("applied_matches", []),
	})
	return before != after


## A pending payout left by a crash between staging and banking is settled once
## on load. bank_payout is idempotent (applied ledger keyed by match_id), so a
## clean save is a no-op. The public settle API is used (no duplicated logic).
## C2-03-01: every non-default pending record must reach settle_pending_payout
## — its blank-id clear (07F-36), zero-value apply-and-clear (1ba53ff) and
## ledgered-duplicate clear are what keep a staged record from poisoning every
## future load. The untouched default record still no-ops as "none" inside
## settle, and applied:true records clear through that same ledger-dup path,
## so idempotency is preserved without load-side pre-filtering.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _settle_pending_on_load() -> void:
	settle_pending_payout()


## Read the save. A file that exists but cannot be opened or whose JSON root is
## not an object (null, array, string — an empty `{}` is valid) is quarantined
## to `<path>.corrupt-<unix_ts>` and reported through `load_failed` +
## has_load_failure(). That boot keeps the in-memory defaults and **does not
## write them back**: write_save() fails closed while the failure is live, so
## the player's bytes are never replaced by a fresh profile.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func load_save() -> void:
	_load_failed = false
	load_failure = {}
	var path: String = save_path()
	# A4-11: a previous boot quarantined this path. Surface the pending
	# backup instead of silently minting a fresh profile over the orphaned
	# bytes: remember the newest quarantine file for this path and refuse
	# writes (via _load_failed below) until install_backup_as_save() runs.
	_pending_backup = _find_pending_backup(path)
	if _pending_backup != "" and not FileAccess.file_exists(path):
		_load_failed = true
		load_failure = {
			"reason": "unacknowledged_backup",
			"path": path,
			"backup_path": _pending_backup,
			"error": "previous boot quarantined this save; restore it with install_backup_as_save() before playing",
		}
		_ensure_defaults()
		_sync_level_from_xp()
		return
	if not FileAccess.file_exists(path):
		_ensure_defaults()
		_sync_level_from_xp()
		_migrate_unlock_ids()
		_migrate_progression()
		_migrate_save_schema()
		return
	var text: String = ""
	var problem: String = ""
	var opened: bool = false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		problem = "cannot open file (error %d)" % int(FileAccess.get_open_error())
	else:
		text = f.get_as_text()
		f.close()
		opened = true
	var parsed: Variant = null
	if opened:
		var json: JSON = JSON.new()
		var parse_err: Error = json.parse(text)
		if parse_err != OK:
			problem = "%s (line %d)" % [json.get_error_message(), json.get_error_line()]
		else:
			parsed = json.data
	if not (parsed is Dictionary):
		var reason: String = "not_an_object"
		if not opened:
			reason = "unreadable"
		elif problem != "":
			reason = "parse_error"
		else:
			problem = "JSON root is %s, expected an object" % type_string(typeof(parsed))
		_report_load_failure(path, reason, problem)
		return
	_merge_validated(parsed as Dictionary)
	# _migrate_save_schema must run BEFORE _ensure_defaults (#383): the
	# backfill stamps save_schema/loot_schema and rebuilds applied_matches
	# in memory, which masked its before/after change detection — a pure
	# pre-v8 save reported migrated=false and the stamps never persisted.
	var migrated: bool = _migrate_save_schema()
	_ensure_defaults()
	_sync_level_from_xp()
	# Persist the one-time migrations (settings schema v2 FOV, capture persona
	# -> blank, personal-quest record, catalog save ids, authored progression
	# floor, W7S-S2 root v8) so the next load sees their flags and never
	# re-runs them.
	if _migrate_settings_schema():
		migrated = true
	if _migrate_player_name():
		migrated = true
	if _migrate_personal_quest():
		migrated = true
	if _migrate_unlock_ids():
		migrated = true
	if _migrate_progression():
		migrated = true
	if migrated:
		write_save()
	_settle_pending_on_load()


## Quarantine a save that cannot be used, then publish the failure. The
## original bytes are preserved under a new name before anything else happens.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _report_load_failure(path: String, reason: String, error_text: String) -> void:
	var backup: String = _quarantine_bad_save(path)
	_pending_backup = backup
	_load_failed = true
	load_failure = {
		"reason": reason,
		"path": path,
		"backup_path": backup,
		"error": error_text,
	}
	if backup == "":
		push_error("[save_system] save at %s is unusable (%s: %s) and could not be quarantined; leaving the file in place. Defaults are live for this boot and will not be written." % [path, reason, error_text])
	else:
		push_error("[save_system] save at %s is unusable (%s: %s); preserved as %s. Defaults are live for this boot and will not be written." % [path, reason, error_text, backup])
	# Defaults are what _ready() already installed; normalize them so every
	# caller sees a complete map. No migration write and no payout settle: the
	# player's profile is unknown, so this boot must not mint one on disk.
	_ensure_defaults()
	_sync_level_from_xp()
	load_failed.emit(reason, backup)


## Move a bad save to `<path>.corrupt-<unix_ts>[-n]` (rename, else verified
## copy + remove). Returns the backup path in the same path space as `path`
## (user:// for the shipped save), or "" when nothing could be preserved — in
## which case the original is kept where it is.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _quarantine_bad_save(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var stamp: int = int(Time.get_unix_time_from_system())
	var base: String = "%s.corrupt-%d" % [path, stamp]
	var target: String = base
	var counter: int = 1
	while FileAccess.file_exists(target):
		if counter > 99:
			return ""
		target = "%s-%d" % [base, counter]
		counter += 1
	var source_abs: String = ProjectSettings.globalize_path(path)
	var target_abs: String = ProjectSettings.globalize_path(target)
	var err: Error = DirAccess.rename_absolute(source_abs, target_abs)
	if err != OK:
		# Cross-device or a locked directory: copy the bytes, verify the copy,
		# then drop the original only once the quarantine is proven to exist.
		err = DirAccess.copy_absolute(source_abs, target_abs)
		if err != OK:
			push_warning("[save_system] could not quarantine save: ", error_string(err))
			return ""
		if not FileAccess.file_exists(target):
			return ""
		DirAccess.remove_absolute(source_abs)
	if not FileAccess.file_exists(target):
		return ""
	return target


## A4-11: newest `<path>.corrupt-*` sibling of `path`, or "" when none. The
## quarantine stamp is a unix timestamp, so lexicographic max is the newest.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _find_pending_backup(path: String) -> String:
	var dir_path: String = path.get_base_dir()
	var base: String = path.get_file()
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return ""
	var best: String = ""
	for name: String in dir.get_files():
		if name.begins_with(base + ".corrupt-"):
			var cand: String = dir_path.path_join(name) if dir_path != "" else name
			if cand > best:
				best = cand
	dir.list_dir_end()
	return best


## Persist `data` atomically: write <save>.tmp, read it back, require the
## read-back text to match what was written and to parse as a JSON object, then
## rename it into place. Returns the first failure; nothing is renamed on a bad
## write, so a truncated or short (ENOSPC) write can never become the save.
##
## H-H09: after a failed load the on-disk profile is unknown/corrupt, so a
## write is refused outright (ERR_FILE_CORRUPT). Defaults stay live in memory
## for the boot but are never minted over a profile the player did not get to
## recover first. This also covers the quarantine-copy-failed path where the
## original bytes are still at save_path().
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func write_save() -> Error:
	if _load_failed:
		push_warning("[save_system] refusing to write: the save on disk failed to load; its bytes are preserved and defaults are memory-only this boot")
		return ERR_FILE_CORRUPT
	var tmp: String = tmp_path()
	var target: String = save_path()
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		var open_err: Error = FileAccess.get_open_error()
		if open_err == OK:
			open_err = ERR_FILE_CANT_WRITE
		push_warning(
			"[save_system] cannot open tmp save for write: ",
			tmp,
			" (",
			error_string(open_err),
			")",
		)
		_remove_file(tmp)
		return open_err
	var payload: String = JSON.stringify(data, "\t")
	f.store_string(payload)
	f.flush()
	var write_err: Error = f.get_error()
	f.close()
	if write_err != OK:
		push_warning(
			"[save_system] tmp save write failed: ",
			tmp,
			" (",
			error_string(write_err),
			")",
		)
		_remove_file(tmp)
		return write_err
	var readback: FileAccess = FileAccess.open(tmp, FileAccess.READ)
	if readback == null:
		var rb_err: Error = FileAccess.get_open_error()
		if rb_err == OK:
			rb_err = ERR_FILE_CANT_READ
		push_warning(
			"[save_system] tmp save is unreadable after write: ",
			tmp,
			" (",
			error_string(rb_err),
			")",
		)
		_remove_file(tmp)
		return rb_err
	var written: String = readback.get_as_text()
	readback.close()
	if written != payload:
		push_warning(
			"[save_system] tmp save read-back differs (short write?): ",
			tmp,
			" (",
			written.length(),
			" of ",
			payload.length(),
			" chars)",
		)
		_remove_file(tmp)
		return ERR_FILE_CORRUPT
	if not (JSON.parse_string(written) is Dictionary):
		push_warning("[save_system] tmp save read-back does not parse as an object: ", tmp)
		_remove_file(tmp)
		return ERR_FILE_CORRUPT
	var rename_err: Error = DirAccess.rename_absolute(
		ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(target)
	)
	if rename_err != OK:
		push_warning("[save_system] atomic save rename failed: ", error_string(rename_err))
		_remove_file(tmp)
		return rename_err
	return OK


## Best-effort removal of a scratch file (never touches the save itself).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _remove_file(path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var err: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if err != OK and FileAccess.file_exists(path):
		push_warning(
			"[save_system] could not remove scratch file: ",
			path,
			" (",
			error_string(err),
			")",
		)


## Record one completed contract and award the authored XP.
##
## W9-P1 replaces the port-invented `data["xp"] += maxi(100, score / 2)` (the
## score argument is kept for the completion record, never for the award).
## The weights are authored in project_settings.json, but the capture carries
## no composition formula, so the composition below is a PORT DECISION:
##   base    = contracts_xp + mission_xp + win_xp + time_xp
##             + major_loot_xp * majors + minor_loot_xp * minors
##   time_xp = clamp(xp_per_minute * elapsed_minutes, 0, maximum_time_in_game_xp)
##   award   = round(base * difficulty_xp_multiplier) [+ FTUE credit]
##             [+ coop_bonus] [+ escape_order_bonus]
##             (No Contract: contracts/time terms are 0)
## The last_xp_award_detail() record stores the post-clamp delta the profile
## actually gains (a capped run banks only the headroom); the pre-clamp figure
## survives alongside as calculated, so ordinary awards read identically.
## At the authored weights a Novice escape with no time bonus and no loot is
## 20+20+80 = 120 XP; Thief doubles it, Master triples it.
##
## H-H09 / KF104-KF105: the Steam XP BREAKDOWN for the reference Contract-
## Inactive ("No Contract") getaway is +150 XP: Getaway Successful 100
## (contracts 20 + win 80), Mission 20, Major Loot 12, Minor Loot 18. Loot XP
## is therefore part of the award, and a No Contract run still earns the
## getaway/mission/loot award; only the contract completion row is withheld
## (KF104 renders "Contract Inactive"). A first-class Cleanout / side-mission
## row keeps the old no-credit behavior: it banks the haul but earns no
## campaign credit, recorded loudly through _record_no_xp().
##
## `elapsed_sec` is a defaulted parameter exactly so mission_controller.gd keeps
## its three-argument call sites untouched: when it is <= 0 the elapsed time is
## read from the GameState autoload (guarded, because suite save objects can
## live outside the tree). A run in FTUE (no completion row before this one)
## also receives the authored FTUE level-up credit once when the file says it
## is additive (progression.ftue_level_up_xp_is_on_top_of_regular_xp), except
## on a No Contract run: that run writes no completion row, so the one-time
## FTUE credit would repeat on every free-play escape (KF105 shows only
## 100/20/12/18 for the reference run).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func record_contract_complete(
	order: int,
	score: int,
	ghost: bool,
	elapsed_sec: float = 0.0,
	objectives_complete: bool = true,
) -> Dictionary:
	var gs: Node = get_node_or_null("/root/GameState")
	var no_contract: bool = false
	if gs != null:
		if gs.has_method("run_credits_contract"):
			if not bool(gs.call("run_credits_contract")):
				# Free play is the authored "Contract Inactive" run (KF104): the
				# getaway still earns XP, but no contract row is written. Cleanout
				# and side-mission rows keep the no-credit outcome.
				if bool(gs.get("free_play")):
					no_contract = true
				else:
					_record_no_xp(_no_credit_reason(gs))
					return { "persisted": true, "write_error": OK, "credited": false }
		elif bool(gs.get("free_play")):
			# Defensive pre-3B.5 shape (no run_credits_contract method).
			no_contract = true
	# Campaign credit requires mission success (review U4/U6; GOALS G6/RE10): an
	# escape with incomplete objectives banks the getaway (handled by bank_payout)
	# but writes no completion row and earns no contract-gated XP. Loot +
	# extraction XP are preserved below via the no_contract path.
	if not objectives_complete:
		no_contract = true
	var k: String = str(order)
	var cc_v: Variant = data.get("completed_contracts", {})
	var cc: Dictionary = cc_v as Dictionary if cc_v is Dictionary else {}
	var prev_raw: Variant = cc.get(k, {})
	var prev: Dictionary = prev_raw as Dictionary if prev_raw is Dictionary else {}
	# FTUE is decided from the profile as it was *before* this completion row.
	var is_ftue: bool = cc.is_empty()
	if not no_contract:
		cc[k] = {
			"best_score": maxi(int(prev.get("best_score", 0)), score),
			"ghost": bool(prev.get("ghost", false)) or ghost,
		}
		data["completed_contracts"] = cc
	var elapsed: float = elapsed_sec
	if elapsed <= 0.0 and gs != null:
		elapsed = float(gs.get("elapsed_sec"))
	var minutes: float = maxf(elapsed, 0.0) / 60.0
	var major_loot: Dictionary = _loot_tier_award("major")
	var minor_loot: Dictionary = _loot_tier_award("minor")
	var loot_xp: int = int(major_loot.get("xp", 0)) + int(minor_loot.get("xp", 0))
	# #383: a No Contract (free-play) getaway is not a contract completion —
	# no contracts XP and no time XP ride along with the win/mission/loot.
	var contracts_xp: int = 0 if no_contract else Progression.xp_award("contracts")
	var time_xp: int = 0 if no_contract else Progression.xp_award("time", { "minutes": minutes })
	# Review U1: mission XP is an objectives reward, not a getaway reward — only
	# credited when objectives_complete is true, so an incomplete escape matches
	# the unsuccessful +0 mission row.
	var mission_xp: int = Progression.xp_award("mission") if objectives_complete else 0
	var base: int = contracts_xp \
		+ mission_xp \
		+ Progression.xp_award("win") \
		+ time_xp \
		+ loot_xp
	# Novice is the documented default when no GameState is present (a headless
	# save fixture); the live path always reads the run's difficulty.
	var difficulty: int = 1
	if gs != null:
		difficulty = int(gs.get("difficulty"))
	var awarded: int = int(roundf(float(base) * Progression.difficulty_xp_multiplier(difficulty)))
	# KF104-KF105: the FTUE level-up credit is a one-time campaign credit tied
	# to a contract completion row. A No Contract run writes no row, so paying
	# the bonus there would repeat it on every free-play escape (the verifier
	# probe measured 210 then 420). The reference breakdown is 100/20/12/18.
	var ftue_credit: bool = is_ftue and not no_contract and Progression.ftue_level_up_xp_is_on_top_of_regular_xp()
	if ftue_credit:
		awarded += Progression.ftue_level_up_xp()
	# #383: the co-op bonus is credited XP, not just a breakdown row — the
	# record's coop_bonus must be part of what the profile gains.
	var coop_bonus: int = _coop_bonus(base)
	awarded += coop_bonus
	# W2-T04: escape-order ranking bonus (Steam C_Ranking_EscapeOrderBonus,
	# rendered as the Matchmaking XP row). Flat credited XP like the co-op
	# bonus and FTUE credit — never difficulty-multiplied; the placement is
	# the banked payout record's, 0 for the first escape in the run.
	var escape_bonus: int = _escape_order_bonus()
	awarded += escape_bonus
	# The record stores what the profile actually gains: awarded is the
	# post-clamp stored delta (a capped run banks only the headroom), while
	# calculated keeps the pre-clamp figure. Ordinary awards below the cap
	# are unaffected (delta == calculation).
	var xp_before: int = int(data["xp"])
	data["xp"] = clampi(int(data["xp"]) + awarded, 0, MAX_SAVE_XP)
	var xp_after: int = int(data["xp"])
	_last_xp_award = {
		"awarded": xp_after - xp_before,
		"calculated": awarded,
		"reason": "credited",
		"difficulty": difficulty,
		"base": base,
		"ftue": is_ftue,
		"extraction_xp": Progression.xp_award("win"),
		"mission_xp": mission_xp,
		"contract_xp": contracts_xp,
		"time_xp": time_xp,
		"difficulty_mult": Progression.difficulty_xp_multiplier(difficulty),
		"ftue_xp": Progression.ftue_level_up_xp() if ftue_credit else 0,
		"major_loot": major_loot,
		"minor_loot": minor_loot,
		# W2-T04: the Page 2 Matchmaking row is the escape-order ranking
		# bonus (placement 0..3 -> 100/50/25/15), not the open_queue weight:
		# KF105's solo Matchmaking cell is blank, and _escape_order_bonus()
		# fails closed to 0 without a co-op run assignment. The authored
		# open_queue weight has no matchmade run to attach to and stays out.
		"matchmaking_bonus": escape_bonus,
		"escape_order_bonus": escape_bonus,
		"escape_order_placement": _banked_escape_placement(),
		"coop_bonus": coop_bonus,
		"no_contract": no_contract,
		"xp_before": xp_before,
		"xp_after": xp_after,
		"level_before": level_for_xp(xp_before),
		"level_after": level_for_xp(xp_after),
	}
	_sync_level_from_xp()
	# A4-10: the money bank above already cleared pending_payout, so a failed
	# XP write loses XP/row permanently unless it is surfaced. Count and
	# return the verdict (callers may ignore the Dictionary; GDScript does
	# not error on an ignored return value). A full atomic XP outbox
	# (pending_xp staged before the money bank) is the BLOCKER-tracked
	# follow-up — see cycle4 audit A4-10.
	var xp_err: Error = write_save()
	_xp_write_count += 1
	if xp_err != OK:
		_xp_write_failures += 1
		push_error("[save_system] record_contract_complete XP write failed (%s); XP/row are memory-only this boot and will be lost on exit" % error_string(xp_err))
	return {
		"persisted": xp_err == OK,
		"write_error": int(xp_err),
		"credited": true,
		"awarded": xp_after - xp_before,
	}


## Lane B2 (#335): authored loot-tier XP for the XP breakdown record. Counts
## the banked payout's carried entries (quest relics excluded). H-H09: the
## figure is now part of the awarded XP (KF104-KF105 Major/Minor Loot rows),
## not just tracked for Page 2.
## Steam: UTATSaveGame::GetXP (TAT.hpp:12327); port mirror feeds the XP award
## computed from the banked payout carried entries
func _loot_tier_award(tier: String) -> Dictionary:
	var count: int = 0
	var last: Variant = data.get("last_match", {})
	if last is Dictionary:
		var carried_v: Variant = (last as Dictionary).get("carried", [])
		if carried_v is Array:
			for entry_v: Variant in (carried_v as Array):
				if not (entry_v is Dictionary):
					continue
				var entry: Dictionary = entry_v as Dictionary
				if (str(entry.get("tier", "")) == tier
						and not bool(entry.get("is_quest_item", false))):
					count += 1
	var kind: String = "major_loot" if tier == "major" else "minor_loot"
	return { "count": count, "xp": Progression.xp_award(kind, { "count": count }) }


## Lane B2 (#335): tracked co-op bonus for the breakdown record. The authored
## coop_xp_multiplier prices the bonus off the run base when a co-op run is
## observed (several extracted peers or the coop transport); solo runs record
## 0. Credited since #383: the bonus is part of the awarded XP.
## W2-T04: the banked payout's escape-order placement (-1 = none). The
## record is normalised on load (clamped -1..3), and a staged pre-bank record
## already carries the host-computed placement, so both paths read the same
## value. Fail-closed: a missing/non-integer placement is -1, never a guess.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _banked_escape_placement() -> int:
	var last: Dictionary = _normalise_payout(data.get("last_match", {}))
	var v: Variant = last.get("escape_order_placement", -1)
	if v is int or v is float:
		return clampi(int(v), -1, 3)
	return -1


## Steam: UCurveFloat /Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus
## (extracted/json/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.json;
## RCIM_Linear 0->100, 1->50, 2->25, 3->15). The ranking bonus is credited
## (flat, outside the difficulty multiplier) only when the run observed a
## co-op transport — solo placement 0 is NOT first-of-four: KF105's solo
## Matchmaking cell is blank. Fail-closed defaults throughout: no GameState,
## no co-op, or placement outside 0..3 credits 0.
func _escape_order_bonus() -> int:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return 0
	var nm: Node = get_node_or_null("/root/NetManager")
	var coop_run: bool = nm != null and bool(nm.get("is_coop"))
	if not coop_run:
		var extracted_v: Variant = gs.get("extracted_players")
		coop_run = extracted_v is Array and (extracted_v as Array).size() > 1
	if not coop_run:
		return 0
	var placement: int = _banked_escape_placement()
	if placement < 0 or placement > 3:
		return 0
	return int(roundf(Progression.escape_order_bonus(placement)))


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _coop_bonus(run_base: int) -> int:
	var peers: int = 0
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		var extracted_v: Variant = gs.get("extracted_players")
		if extracted_v is Array:
			peers = (extracted_v as Array).size()
	var coop_run: bool = peers > 1
	if not coop_run:
		var nm: Node = get_node_or_null("/root/NetManager")
		if nm != null and bool(nm.get("is_coop")):
			coop_run = true
	if not coop_run:
		return 0
	return int(roundf(float(maxi(run_base, 0)) * maxf(Progression.coop_xp_multiplier() - 1.0, 0.0)))


## Name the no-credit mode for the last_xp_award record. Reads the same flags
## GameState.run_credits_contract() gates on: a first-class Cleanout run or any
## other side-mission row (named by mission id). Free play does not reach here:
## it is the authored No Contract getaway and earns XP (KF104-KF105).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _no_credit_reason(gs: Node) -> String:
	if bool(gs.get("free_play")):
		return "free_play"
	if bool(gs.get("cleanout_run")):
		return "cleanout"
	return "side_mission:%s" % str(gs.get("active_mission_id"))


## Record a zero-XP completion loudly: the queryable last_xp_award plus one
## named warning per reason per instance. No-credit runs must never be a
## silent zero (#100).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _record_no_xp(reason: String) -> void:
	var xp_now: int = int(data.get("xp", 0))
	_last_xp_award = {
		"awarded": 0,
		"reason": reason,
		"difficulty": 1,
		"base": 0,
		"ftue": false,
		"extraction_xp": 0,
		"mission_xp": 0,
		"contract_xp": 0,
		"time_xp": 0,
		"difficulty_mult": 1.0,
		"ftue_xp": 0,
		"major_loot": { "count": 0, "xp": 0 },
		"minor_loot": { "count": 0, "xp": 0 },
		"matchmaking_bonus": 0,
		"escape_order_bonus": 0,
		"escape_order_placement": -1,
		"coop_bonus": 0,
		"no_contract": true,
		"xp_before": xp_now,
		"xp_after": xp_now,
		"level_before": level_for_xp(xp_now),
		"level_after": level_for_xp(xp_now),
	}
	if not bool(_no_xp_warned.get(reason, false)):
		_no_xp_warned[reason] = true
		var no_xp_msg: String = "[save_system] record_contract_complete: no XP awarded (%s)" % reason
		push_warning(no_xp_msg + "; this run earns no campaign credit")


## Copy of the last record_contract_complete() outcome: {awarded, reason, ...}.
## reason is "credited" on the award path and the no-credit mode
## (free_play / cleanout / side_mission:<id>) on the zero path.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func last_xp_award_detail() -> Dictionary:
	return _last_xp_award.duplicate(true)


## Authored-vs-curated unlock adoption report (#100). The 8 authored initial
## tags (project.initial_unlocked_content) and 3 post-FTUE tags
## (project.post_ftue_unlocked_content) are exposed by Progression but runtime
## adoption is DEFERRED: fresh profiles still ship the curated STARTER_* lists
## below. This report keeps both sides visible in one queryable place — the
## drift is surfaced, not silently buried — without changing adoption.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func unlock_adoption_report() -> Dictionary:
	return {
		"authored_initial": Progression.initial_unlocked_content(),
		"authored_post_ftue": Progression.post_ftue_unlocked_content(),
		"curated_tools": STARTER_TOOLS.duplicate(),
		"curated_perks": STARTER_PERKS.duplicate(),
		"curated_cosmetics": STARTER_COSMETICS.duplicate(),
		"adopted": false,
		"status": "DEFERRED: curated starters ship; authored lists exposed for tests/UI copy only",
	}


## XP required to advance out of `level`, read from the authored
## CT_XPToLevel.XPToLevel curve. That curve is RCIM_Linear with constant
## extrapolation, so this evaluates linearly (integer levels land exactly on
## the authored keys: 1-4 = 500, 5-9 = 1000, 10-24 = 2500).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func xp_threshold_for_level(level: int) -> int:
	var lvl: int = maxi(1, level)
	var value: float = GameData.eval_curve(
		XP_CURVE_TABLE,
		XP_CURVE_ROW,
		float(lvl),
		float(XP_PER_LEVEL_FALLBACK),
	)
	if value <= 0.0:
		return XP_PER_LEVEL_FALLBACK
	return int(roundf(value))


## Cumulative XP needed to reach `level` (level 1 starts at 0 XP). The target
## clamps to the authored gameplay cap (Progression.maximum_level = 25 →
## 44,500 XP), so xp_total_for_level(26) is still 44,500: XP past the cap is
## stored (never destroyed) but never consumed. MAX_SAVE_LEVEL (200) remains
## only as the defensive loop bound for a hand-edited level argument.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func xp_total_for_level(level: int) -> int:
	var total: int = 0
	var lvl: int = 1
	var cap: int = clampi(mini(MAX_SAVE_LEVEL, Progression.maximum_level()), 1, MAX_SAVE_LEVEL)
	var target: int = clampi(level, 1, cap)
	while lvl < target:
		total += xp_threshold_for_level(lvl)
		lvl += 1
	return total


## Level implied by a cumulative XP total under the authored per-level curve,
## capped at the authored maximum level (25). XP past 44,500 is kept as-is: the
## cap is a level, not a currency, so a profile with 500,000 XP stays level 25.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func level_for_xp(xp: int) -> int:
	# Defensive clamps for malformed saves, not gameplay caps.
	var remaining: int = clampi(xp, 0, MAX_SAVE_XP)
	var level: int = 1
	var cap: int = clampi(mini(MAX_SAVE_LEVEL, Progression.maximum_level()), 1, MAX_SAVE_LEVEL)
	var need: int = xp_threshold_for_level(level)
	while remaining >= need and level < cap:
		remaining -= need
		level += 1
		need = xp_threshold_for_level(level)
	return level


## Steam: UTATSaveGame::GetMoney (TAT.hpp:12331); port mirror over data.currency
func get_currency() -> int:
	return int(data.get("currency", 0))


## Steam: UTATSaveGame::UpdateMoney (TAT.hpp:12307); port mirror, persists via write_save()
func add_currency(amount: int) -> void:
	data["currency"] = int(data.get("currency", 0)) + amount
	write_save()


## C3-04: FTUE state mirroring UTATSaveGame Set/GetFtueState
## (TAT.hpp:12312/:12334, storage FTATPlayerSaveData.FtueState). Valid
## values are ETATSavedFtueState 0=Unstarted, 1=InThievesDen, 2=Complete;
## out-of-range stored values clamp into 0..2, a missing key reads
## Unstarted (0). Transitions (PR#459 #57): the authored Complete=2 setter
## is DA_Tutorial_ThievesDen (SetSavedFtueState NewState=Complete), driven
## by mission_controller._mark_ftue_complete_if_tutorial on a victorious
## FTUE-map run; _migrate_progression advances pre-existing played
## profiles to Complete so the Play gate never hides normal Play for a
## veteran. Who sets InThievesDen/reset remains native OnlyIfLower
## semantics (out of gate scope, C3-04).
## Steam: UTATSaveGame::GetFtueState (TAT.hpp:12334)
func get_ftue_state() -> int:
	return clampi(int(data.get("ftue_state", 0)), 0, 2)


## Steam: UTATSaveGame::SetFtueState (TAT.hpp:12312)
func set_ftue_state(v: int) -> void:
	data["ftue_state"] = clampi(v, 0, 2)
	write_save()


## W7S-S2 payout API ---------------------------------------------------------
## A completed match hands its payout record here exactly once. Idempotency is
## keyed on match_id against the bounded applied ledger (F-ALPHA-01): a second
## call for any already-banked run — immediate or historical (A->B->A) — never
## adds currency twice. last_match alone could not do this (it only remembers
## the most recent run). Free play records the numbers but banks 0 (not a
## currency farm).
##
## RE-N-06: the record is staged to disk first (pending_payout, applied:false)
## and only then applied and written, so a crash or a failed second write is
## settled by _settle_pending_on_load() instead of losing the payout. Returns
## {applied, reason, match_id, money_taken, banked, persisted, write_error,
## outbox_error}; `persisted` is false whenever the final write did not land,
## and the in-memory profile is authoritative for the rest of the process.
##
## #99: two silent paths are now signals. A free-play bank prints its recorded
## zero; a carried list past PAYOUT_MAX_CARRIED warns and counts (see
## carried_overflow_detail()); a ledger eviction warns and counts (see
## ledger_eviction_detail()).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func bank_payout(payout: Dictionary) -> Dictionary:
	# #99: the record-cap drop is counted before normalising (the normaliser
	# itself is also read by get_last_match/get_pending_payout, which must not
	# move the counters).
	_note_carried_overflow(payout)
	var p: Dictionary = _normalise_payout(payout)
	var match_id: String = str(p.get("match_id", ""))
	# 07F-34: a blank match_id can never dedupe against the ledger, so
	# banking it would pay in full on every call. Reject loudly (counted).
	if match_id == "":
		_blank_match_id_rejects += 1
		push_warning("[save_system] bank_payout rejected blank match_id (money_taken=%d)" % int(p.get("money_taken", 0)))
		return _bank_result(
			false,
			"blank_match_id",
			match_id,
			int(p.get("money_taken", 0)),
			0,
			true,
			OK,
			OK,
		)
	# F-ALPHA-01: consult the applied ledger BEFORE staging anything. Every
	# applied id is rejected here, not just the most recent one. The ledger
	# self-heals from the trusted last_match record when it is missing or
	# corrupt, so a torn write can neither re-arm a replay nor brick the save.
	var ledger: Array = _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id())
	data["applied_matches"] = ledger
	if match_id != "" and ledger.has(match_id):
		return _bank_result(
			false,
			"duplicate",
			match_id,
			int(p.get("money_taken", 0)),
			0,
			true,
			OK,
			OK,
		)
	# Sprint Wave-3 W2 (audit 07 P0, KF104): free play BANKS the haul.
	# KF104 (Contract Inactive, +£1,000 reward): Total Haul £4,635 =
	# Cash-in-Hand £2,845 + Stashed £790 + Reward £1,000; Total Assets
	# 26,275 - 5,000 + 4,635 = 25,910 -- assets rise by the FULL haul.
	# The old deliberate-zero ("never a currency farm") contradicted the
	# authored evidence and is deleted. match_id dedupe above still
	# prevents double-banking the same run.
	var bank: int = maxi(int(p.get("money_taken", 0)), 0)
	if bool(p.get("free_play", false)):
		print("TAT-2 payout: free-play run '%s' banks haul %d (KF104 Contract Inactive evidence)" % [
			match_id, bank])
	# Write #1: stage the record (applied:false, banked:0). A crash between this
	# write and the next one leaves a pending_payout the next load settles.
	# The internal step skips the overflow note (bank already noted the raw
	# incoming above; the staged copy is already capped).
	var staged: Dictionary = stage_pending_payout(p, true)
	var outbox_err: int = int(staged.get("outbox_error", OK))
	p["banked"] = bank
	p["applied"] = true
	_currency_before_bank = int(data.get("currency", 0))
	_ledger_before_bank = (data.get("applied_matches") as Array).duplicate()
	_last_match_before_bank = (data.get("last_match") as Dictionary).duplicate(true) \
		if data.get("last_match") is Dictionary else {}
	data["currency"] = maxi(int(data.get("currency", 0)), 0) + bank
	_ledger_append(match_id)
	data["last_match"] = p
	data["pending_payout"] = _default_payout_record()
	# Write #2: the applied profile. If it fails, the staged record is still on
	# disk and settles on the next load; the profile is already updated here.
	var write_err: Error = write_save()
	if write_err != OK and outbox_err != OK:
		# A4-09: BOTH writes failed — nothing reached disk. The old code
		# applied in memory only and every caller treated applied=true as
		# "banked", so a crash lost the payout entirely while the UI showed
		# it banked. Roll the in-memory apply back, keep the staged pending
		# record live (data["pending_payout"] currently holds the default
		# cleared record; restore the staged one), and report the failure
		# counted so the caller can surface it. Money is banked exactly
		# once on the next successful settle of the staged record.
		data["currency"] = _currency_before_bank
		data["applied_matches"] = _ledger_before_bank
		data["last_match"] = _last_match_before_bank
		data["pending_payout"] = staged.duplicate(true)
		data["pending_payout"].erase("outbox_error")
		_bank_write_failures += 1
		push_error("[save_system] bank_payout %s: both writes failed (stage=%s apply=%s); in-memory apply rolled back, staged pending kept for next load" % [
			match_id, error_string(outbox_err as Error), error_string(write_err)])
		_currency_before_bank = -1
		return _bank_result(
			false,
			"write_failed",
			match_id,
			int(p.get("money_taken", 0)),
			0,
			false,
			write_err,
			outbox_err,
		)
	_currency_before_bank = -1
	return _bank_result(
		true,
		"banked",
		match_id,
		int(p.get("money_taken", 0)),
		bank,
		write_err == OK,
		write_err,
		outbox_err,
	)


## Shared report shape so every bank_payout outcome carries the same keys.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _bank_result(
	applied: bool,
	reason: String,
	match_id: String,
	money_taken: int,
	banked: int,
	persisted: bool,
	write_err: int,
	outbox_err: int,
) -> Dictionary:
	return {
		"applied": applied,
		"reason": reason,
		"match_id": match_id,
		"money_taken": money_taken,
		"banked": banked,
		"persisted": persisted,
		"write_error": write_err,
		"outbox_error": outbox_err,
	}


## Stage a payout before banking (crash recovery). The next load settles it via
## settle_pending_payout(); bank_payout calls this before its first apply, so
## the outbox has a production caller. The returned copy carries a transient
## `outbox_error` (the stored record does not). `skip_overflow_note` is true
## only for the bank_payout internal step: bank already noted the raw incoming,
## and the staged copy is already capped, so a second note would reset
## last_dropped to 0 on every bank.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func stage_pending_payout(payout: Dictionary, skip_overflow_note: bool = false) -> Dictionary:
	if not skip_overflow_note:
		_note_carried_overflow(payout)
	var p: Dictionary = _normalise_payout(payout)
	p["applied"] = false
	p["banked"] = 0
	data["pending_payout"] = p.duplicate(true)
	var err: Error = write_save()
	var out: Dictionary = p.duplicate(true)
	out["outbox_error"] = int(err)
	return out


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func settle_pending_payout() -> Dictionary:
	var pending: Dictionary = _normalise_payout(data.get("pending_payout"))
	var pending_id0: String = str(pending.get("match_id", ""))
	if pending_id0 == "":
		# 07F-36: distinguish the untouched default record (none no-op) from
		# a staged blank-id poison record (clear + reject, never retry).
		var staged_blank: bool = int(pending.get("money_taken", 0)) > 0 \
			or str(pending.get("mission_id", "")) != ""
		if not staged_blank:
			return { "applied": false, "reason": "none", "banked": 0, "match_id": "" }
		_blank_match_id_rejects += 1
		data["pending_payout"] = _default_payout_record()
		var bc_err: Error = write_save()
		return _bank_result(
			false,
			"blank_match_id",
			"",
			int(pending.get("money_taken", 0)),
			0,
			bc_err == OK,
			bc_err,
			OK,
		)
	# 07F-36: a legitimately staged zero-value payout (valid id, money_taken
	# == 0) settles through the normal apply-and-clear path below instead
	# of being returned as "none" and retried forever.
	# F-ALPHA-01: a pending record whose id is already ledgered was banked
	# (the ledger only holds applied ids) — e.g. a hand-crafted pending or a
	# torn write. Clear it so every load does not retry it, and report
	# duplicate instead of banking twice.
	var pending_id: String = str(pending.get("match_id", ""))
	var ledger: Array = _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id())
	if ledger.has(pending_id):
		data["pending_payout"] = _default_payout_record()
		var clear_err: Error = write_save()
		return _bank_result(
			false,
			"duplicate",
			pending_id,
			int(pending.get("money_taken", 0)),
			0,
			clear_err == OK,
			clear_err,
			OK,
		)
	return bank_payout(pending)


## Copy of the applied match_id ledger (oldest first, bounded at
## APPLIED_MATCH_LEDGER_CAP). Test/QA seam; gameplay never reads it directly
## (bank_payout consults the live array).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_applied_match_ids() -> Array:
	return _normalise_applied_ledger(data.get("applied_matches"), _applied_anchor_id()).duplicate()


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_last_match() -> Dictionary:
	return _normalise_payout(data.get("last_match"))


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_pending_payout() -> Dictionary:
	return _normalise_payout(data.get("pending_payout"))


## Persisted array for a catalog category ("tools" / "perks" / "cosmetics"),
## with the historical aliases the UI and tests used. Returns [] for an unknown
## category.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func unlock_list_for(category: String) -> Array:
	var key: String = category.strip_edges().to_lower()
	if key in ["tool", "unlocked_tools"]:
		key = "tools"
	elif key in ["perk", "guild_perks", "unlocked_perks"]:
		key = "perks"
	elif key in ["cosmetic", "unlocked_cosmetics"]:
		key = "cosmetics"
	var list_key: String = str(UNLOCK_CATEGORY_KEYS.get(key, ""))
	if list_key == "":
		return []
	if not (data.get(list_key) is Array):
		data[list_key] = []
	return data[list_key] as Array


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _unlock_list_for(category: String) -> Array:
	return unlock_list_for(category)


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func is_unlocked(category: String, item_id: String) -> bool:
	var key: String = category.strip_edges().to_lower()
	if key in ["tool", "unlocked_tools"]:
		key = "tools"
	elif key in ["perk", "guild_perks", "unlocked_perks"]:
		key = "perks"
	elif key in ["cosmetic", "unlocked_cosmetics"]:
		key = "cosmetics"
	if not UNLOCK_CATEGORY_KEYS.has(key):
		return false
	return unlock_list_for(key).has(item_id.strip_edges())


## Purchase a Black Market row by its stable catalog save id. `cost` must be
## the authored price the catalog read from unlocks.json: SaveSystem never
## derives or repairs a price. Fails closed for an unknown category, a blank
## id, an owned row, a negative/zero-cost mismatch caller or short funds.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func purchase_item(category: String, item_id: String, cost: int) -> bool:
	# C1: validate the category BEFORE deducting — the old order kept the
	# deduction in memory for unknown categories (no write_save, but the
	# autoload balance was already reduced until reload).
	var key: String = category.strip_edges().to_lower()
	if key in ["tool", "unlocked_tools"]:
		key = "tools"
	elif key in ["perk", "guild_perks", "unlocked_perks"]:
		key = "perks"
	elif key in ["cosmetic", "unlocked_cosmetics"]:
		key = "cosmetics"
	if not UNLOCK_CATEGORY_KEYS.has(key):
		return false
	var clean_id: String = item_id.strip_edges()
	if clean_id == "" or cost <= 0:
		return false
	if is_unlocked(key, clean_id):
		return false
	if int(data.get("currency", 0)) < cost:
		return false
	var lst: Array = unlock_list_for(key)
	data["currency"] = int(data.get("currency", 0)) - cost
	if not lst.has(clean_id):
		lst.append(clean_id)
	write_save()
	return true


## Named wrapper for the catalog call site: the id is the save id.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func purchase_by_save_id(category: String, save_id: String, cost: int) -> bool:
	return purchase_item(category, save_id, cost)


## Chameleon gate, shared by the Wardrobe and any other consumer: the authored
## Thief.Chameleon row (Contract 3) is the only contract that unlocks the
## disguise. Legacy explicit flags are honoured for old saves; completing *any*
## contract is not a unlock condition.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func is_thief_unlocked(thief_id: String) -> bool:
	var thief: String = thief_id.strip_edges().to_lower()
	if thief == "" or thief == "spider":
		return true
	if is_unlocked("perks", thief):
		return true
	var completed_v: Variant = data.get("completed_contracts", {})
	if completed_v is Dictionary:
		if (completed_v as Dictionary).has(str(CHAMELEON_CONTRACT_ORDER)):
			return true
	var unlocked_v: Variant = data.get("unlocked_thieves", [])
	if unlocked_v is Array and (unlocked_v as Array).has(thief):
		return true
	return bool(data.get("chameleon_unlocked", false))


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_level_progress() -> Dictionary:
	var xp: int = clampi(int(data.get("xp", 0)), 0, MAX_SAVE_XP)
	# The stored level is legacy and may be inflated; derive it from XP (which
	# also enforces the authored level-25 cap without touching the XP total).
	var level: int = level_for_xp(xp)
	var needed: int = xp_threshold_for_level(level)
	var spent: int = xp_total_for_level(level)
	var in_level: int = clampi(xp - spent, 0, maxi(0, needed - 1))
	return { "level": level, "xp_in_level": in_level, "xp_needed": needed }


# --- Personal quest record (Spider personal chain) -------------------------


## Active thief resolution for the default-argument API: GameState is the live
## source during a run, with "spider" as the schema default outside a run.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func _personal_quest_thief(thief_id: String) -> String:
	var clean: String = thief_id.strip_edges().to_lower()
	if clean != "":
		return clean
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		clean = str(gs.get("thief_id")).strip_edges().to_lower()
		if clean != "":
			return clean
	return "spider"


## Copy of one thief's chain record {stage, owl, facts} (unknown keys kept).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func get_personal_quest(thief_id: String = "") -> Dictionary:
	_ensure_personal_quest()
	var thief: String = _personal_quest_thief(thief_id)
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	var entry_v: Variant = root.get(thief, null)
	if entry_v is Dictionary:
		return (entry_v as Dictionary).duplicate(true)
	return _default_personal_quest_entry()


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func has_personal_quest_fact(thief_id: String, fact_id: String) -> bool:
	var entry: Dictionary = get_personal_quest(thief_id)
	var facts_v: Variant = entry.get("facts", [])
	return facts_v is Array and (facts_v as Array).has(fact_id.strip_edges())


## Set a valid stage. Ordering is the controller's contract; storage only
## rejects unknown domain values, then normalizes stage/owl/facts consistency.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func set_personal_quest_stage(thief_id: String, stage: String) -> bool:
	var clean: String = stage.strip_edges()
	if _personal_stage_index(clean) < 0:
		return false
	var thief: String = _personal_quest_thief(thief_id)
	_ensure_personal_quest()
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	var entry: Dictionary = (root.get(thief, _default_personal_quest_entry()) as Dictionary)
	if str(entry.get("stage", "")) == clean:
		return false
	entry["stage"] = clean
	root[thief] = entry
	data[PERSONAL_QUEST_KEY] = root
	_ensure_personal_quest()
	write_save()
	return true


## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func set_personal_quest_owl(thief_id: String, owl: String) -> bool:
	var clean: String = owl.strip_edges()
	if not PERSONAL_QUEST_OWL_STATES.has(clean):
		return false
	var thief: String = _personal_quest_thief(thief_id)
	_ensure_personal_quest()
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	var entry: Dictionary = (root.get(thief, _default_personal_quest_entry()) as Dictionary)
	if str(entry.get("owl", "none")) == clean:
		return false
	entry["owl"] = clean
	root[thief] = entry
	data[PERSONAL_QUEST_KEY] = root
	_ensure_personal_quest()
	write_save()
	return true


## Persist authored chain facts. Unknown/never-grant ids are ignored by
## normalization (contract facts, Reminder, Renegade, ObjectiveComplete_*);
## returns the number of new ids actually stored.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func add_personal_quest_facts(thief_id: String, fact_ids: Array) -> int:
	var thief: String = _personal_quest_thief(thief_id)
	_ensure_personal_quest()
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	var entry: Dictionary = (root.get(thief, _default_personal_quest_entry()) as Dictionary)
	var facts: Array = entry.get("facts", []) as Array
	if not (entry.get("facts", []) is Array):
		facts = []
	var added: int = 0
	for fact_v: Variant in fact_ids:
		if not (fact_v is String):
			continue
		var fact_id: String = str(fact_v).strip_edges()
		if fact_id == "" or not PERSONAL_QUEST_PERSISTED_FACTS.has(fact_id):
			continue
		if facts.has(fact_id):
			continue
		facts.append(fact_id)
		added += 1
	if added == 0:
		return 0
	entry["facts"] = facts
	root[thief] = entry
	data[PERSONAL_QUEST_KEY] = root
	_ensure_personal_quest()
	write_save()
	return added


## Clear one thief's chain record (blank = the active thief). The chain can
## start again on the next Guildhall deploy.
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func reset_personal_quest(thief_id: String = "") -> void:
	var thief: String = _personal_quest_thief(thief_id)
	_ensure_personal_quest()
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	root[thief] = _default_personal_quest_entry()
	data[PERSONAL_QUEST_KEY] = root
	_ensure_personal_quest()
	write_save()


## Clear every thief's chain record (new profile / QA reset).
## Port-only: port atomic-JSON save; shipped UTATSaveGame (TAT.hpp:12283) is a binary
## UOSESaveGame, setters listed per-function where 1:1
func reset_all_personal_quests() -> void:
	_ensure_personal_quest()
	var root: Dictionary = data[PERSONAL_QUEST_KEY] as Dictionary
	for thief: String in PERSONAL_QUEST_THIEVES:
		root[thief] = _default_personal_quest_entry()
	data[PERSONAL_QUEST_KEY] = root
	_ensure_personal_quest()
	write_save()
