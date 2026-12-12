class_name VoDirector
extends RefCounted
## W11-A: authored VO director — which of the 645 authored `Play_VO_*` lines
## plays for a guard alertness transition or a player/quest beat.
##
## Pure selector. It owns no player, no tree, no `AudioServer` call and no clip
## load: `AudioManager` feeds it the index `AudioWwise.vo_index()` builds
## (`speaker -> verb -> state -> [line record]`) and plays what `vo_pick`
## returns. Time is an explicit `now_s` parameter, so cooldown behaviour is
## deterministic and testable without waiting.
##
## What is authored vs what is a port decision:
##   * authored — the 645 lines, their `(speaker, verb, state, severity,
##     variant)` and whether a line carries media. The director never invents a
##     speaker, verb, state or line name.
##   * STILL_UNVERIFIED — the mapping from a port cue ("SUSPICIOUS>ALERTED",
##     "stash_deposit", ...) to one or more authored triples. Each mapping row
##     names an authored triple; a row whose triple does not exist for the
##     requested speaker is skipped, never rewritten.
##   * REAP-AUDIO C-15: every row's `priority`/`cooldown_s` and `PRIORITY_HOLD_S`
##     are NEUTRAL (0 / 0.0 s) - the shipped values live in
##     DT_VoiceOverPriority (101-504) + DT_Audio_VoiceStateInfo CooldownMin/Max,
##     which no producer here consumes yet (STILL_UNVERIFIED). Ties resolve by
##     authored row order (first row wins), then round-robin variant rotation
##     is the deterministic Port-only tie-break. Cue->(speaker,verb,state)
##     mapping rows themselves are kept (they name authored triples only).
##
## Cooldowns / priority contract:
##   * a cooldown is per `(speaker, verb, state)` and starts when that exact
##     triple plays; a different line under the same triple is the same bark and
##     shares the cooldown;
##   * among the eligible candidates of one cue the highest `priority` wins
##     (ties keep the authored list order);
##   * a candidate whose priority is lower than the last played line cannot play
##     within `PRIORITY_HOLD_S`, so a calmer bark cannot step on an alert shout;
##   * variants of one triple rotate round-robin, so a repeated bark is not the
##     same recording twice in a row.
##
## Zero-media refusal: `Play_VO_Enforcer1_0_Silent_Empty_01` is authored silence
## (`media_count == 0`), not a missing join. `vo_pick` refuses it with reason
## `zero_media` even though it exists in the index and has a real event name.
##
## It is NOT a claim that all 645 lines are wired: the suite counts the cues this
## file maps and the authored lines left without a caller are reported.

## Guard alertness transitions -> authored candidate triples, in authored
## preference order. The speaker is supplied by the guard (`Enforcer1` or
## `Hauntstable1`); a candidate the requested speaker never authored is skipped.
##
## Measured authored gap: Hauntstable1 never recorded an `ExertionCombat/
## KnockedOut` row (Enforcer1 has 8), so the five `*>KNOCKED_OUT` transitions
## refuse for a Hauntstable instead of borrowing the Enforcer recording. Suite
## 122 pins that gap by name; it is authored data, not a director defect.
const GUARD_CUES: Dictionary = {
	"NEUTRAL>SUSPICIOUS": [
		{ "verb": "ThiefSeen", "state": "VisionStim", "priority": 0, "cooldown_s": 0.0 },
	],
	"NEUTRAL>SEARCH": [
		{ "verb": "IdleAloneOnPatrol", "state": "Searching", "priority": 0, "cooldown_s": 0.0 },
		{
			"verb": "NoiseHeard",
			"state": "LowSeverityNoiseSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"SUSPICIOUS>NEUTRAL": [
		{
			"verb": "ThiefObserved",
			"state": "LostTargetToPatrol",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"SUSPICIOUS>ALERTED": [
		{ "verb": "CallForHelp", "state": "CallForGuards", "priority": 0, "cooldown_s": 0.0 },
		{ "verb": "ThiefObserved", "state": "ChasingThief", "priority": 0, "cooldown_s": 0.0 },
	],
	"SUSPICIOUS>SEARCH": [
		{ "verb": "IdleAloneOnPatrol", "state": "Searching", "priority": 0, "cooldown_s": 0.0 },
		{
			"verb": "NoiseHeard",
			"state": "LowSeverityNoiseSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"ALERTED>COMBAT": [
		{
			"verb": "ThiefObserved",
			"state": "ChasingThiefFighting",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"ALERTED>SEARCH": [
		{
			"verb": "ThiefObserved",
			"state": "ChasingThiefLostTargetSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"ALERTED>NEUTRAL": [
		{
			"verb": "ThiefObserved",
			"state": "LostTargetToPatrol",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"COMBAT>ALERTED": [
		{ "verb": "ThiefObserved", "state": "ChasingThief", "priority": 0, "cooldown_s": 0.0 },
	],
	"COMBAT>SEARCH": [
		{
			"verb": "ThiefObserved",
			"state": "ChasingThiefLostTargetSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"COMBAT>NEUTRAL": [
		{
			"verb": "ThiefObserved",
			"state": "LostTargetToPatrol",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"SEARCH>ALERTED": [
		{
			"verb": "ThiefObserved",
			"state": "ChasingThiefLostTargetFound",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{ "verb": "ThiefObserved", "state": "ChasingThief", "priority": 0, "cooldown_s": 0.0 },
	],
	"SEARCH>NEUTRAL": [
		{
			"verb": "ThiefObserved",
			"state": "LostTargetToPatrol",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"NEUTRAL>KNOCKED_OUT": [
		{ "verb": "ExertionCombat", "state": "KnockedOut", "priority": 0, "cooldown_s": 0.0 },
	],
	"SUSPICIOUS>KNOCKED_OUT": [
		{ "verb": "ExertionCombat", "state": "KnockedOut", "priority": 0, "cooldown_s": 0.0 },
	],
	"SEARCH>KNOCKED_OUT": [
		{ "verb": "ExertionCombat", "state": "KnockedOut", "priority": 0, "cooldown_s": 0.0 },
	],
	"ALERTED>KNOCKED_OUT": [
		{ "verb": "ExertionCombat", "state": "KnockedOut", "priority": 0, "cooldown_s": 0.0 },
	],
	"COMBAT>KNOCKED_OUT": [
		{ "verb": "ExertionCombat", "state": "KnockedOut", "priority": 0, "cooldown_s": 0.0 },
	],
	"KNOCKED_OUT>NEUTRAL": [
		{ "verb": "WakingUp", "state": "RevivedSelf", "priority": 0, "cooldown_s": 0.0 },
		{ "verb": "IdleAloneOnPatrol", "state": "Idle", "priority": 0, "cooldown_s": 0.0 },
	],
	"KNOCKED_OUT>ALERTED": [
		{ "verb": "ThiefObserved", "state": "ChasingThief", "priority": 0, "cooldown_s": 0.0 },
	],
	"KNOCKED_OUT>SUSPICIOUS": [
		{ "verb": "ThiefSeen", "state": "VisionStim", "priority": 0, "cooldown_s": 0.0 },
	],
}
## Guard exertion/attack barks, keyed by a port beat. The speaker is the guard's
## own authored speaker (`Enforcer1` / `Hauntstable1`), supplied by the caller;
## a speaker that never recorded the triple is skipped, never borrowed.
##
## Phase 3B.3 measured gap: only `Enforcer1` recorded `ExertionCombat/
## TakingDamage` (30) and `ExertionCombat/Attacking` (9); `Hauntstable1` has
## neither, so both beats refuse for a Hauntstable and their two recordings stay
## silent rather than reusing the Enforcer1 set. Suite 122 pins that gap.
##
## `caller` documents the existing port system that owns the beat — these are
## wired because that system already exists, not because a line was looking for
## a home:
##   * taking_damage -> GuardAi.take_knockout(), non-lethal hit only (health > 0)
##   * attacking     -> GuardAi._play_guard_attack(), the melee swing
const GUARD_BEAT_CUES: Dictionary = {
	"taking_damage": [
		{ "verb": "ExertionCombat", "state": "TakingDamage", "priority": 0, "cooldown_s": 0.0 },
	],
	"attacking": [
		{ "verb": "ExertionCombat", "state": "Attacking", "priority": 0, "cooldown_s": 0.0 },
	],
	"knocked_out_thief": [
		{
			"verb": "ThiefObserved",
			"state": "ChasingThiefKnockOutThief",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# A5-19 (closable legs): caller GuardAi._hear() noise acquisition + the
	# searching-failure fallthrough; severity split follows the authored
	# High/Low stimulus rows. Hauntstable1 recorded all three states.
	"noise_heard_quiet": [
		{ "verb": "NoiseHeard", "state": "LowSeverityNoise", "priority": 0, "cooldown_s": 0.0 },
	],
	"noise_heard_loud": [
		{
			"verb": "NoiseHeard",
			"state": "HighSeverityNoiseSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"noise_nothing_found": [
		{
			"verb": "NoiseHeard",
			"state": "NothingFoundLowSeverity",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller GuardAi smoke block while a smoke cloud crosses LOS.
	"smoke_cough": [
		{ "verb": "SmokeGrenade", "state": "Cough", "priority": 0, "cooldown_s": 0.0 },
	],
	# caller GuardAi.play_slip() (MagicSlime slip onset).
	"slipping": [
		{ "verb": "SlippingLosingBalance", "state": "", "priority": 0, "cooldown_s": 0.0 },
	],
	# caller: GuardAi.take_knockout() surviving-hit reaction.
	"exertion_react": [
		{ "verb": "ExertionCombat", "state": "React", "priority": 0, "cooldown_s": 0.0 },
	],
}
## Port cue -> authored candidate triples for the player/quest beats. Speaker is
## part of the row because these lines belong to a specific authored character.
## `caller` documents the shipping trigger; `caller: none` is an authored line
## the port has no honest trigger for yet (never silently mapped onto another
## event).
const EVENT_CUES: Dictionary = {
	# caller: LootInventory.carry(), major tier only (port tiers are minor/major).
	"loot_pickup_major": [
		{
			"speaker": "Player",
			"verb": "PickupLoot",
			"state": "Major",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: LootInventory.carry(), quest/contract relic (is_quest_item).
	"match_loot_picked": [
		{
			"speaker": "TalkingLoot01",
			"verb": "MatchLootIsPickedUp",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: LootInventory.carry(), first non-quest entry of a run.
	"carrying_loot": [
		{
			"speaker": "TalkingLoot01",
			"verb": "PlayerIsCarryingLoot",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — the port has no drop-carried-loot action.
	"loot_dropped": [
		{
			"speaker": "TalkingLoot01",
			"verb": "LootIsDropped",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: LootStash.deposit_all() success.
	"stash_deposit": [
		{
			"speaker": "Player",
			"verb": "StashInteract",
			"state": "StoringLoot",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GameState.phase_changed -> endgame.
	"escape_phase": [
		{
			"speaker": "Player",
			"verb": "EscapePhaseStarted",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — the mission begin already plays the authored fairy intro pin
	# (`Play_tristan_fairy_ftue_intro_01`); a second simultaneous line would be a
	# mix change, not a fix. Kept mapped so a future briefing hook can pick it.
	"main_quest_intro": [
		{
			"speaker": "Player",
			"verb": "MainQuestIntro",
			"state": "Generic",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: AudioManager on the disguise_changed signal when integrity hits 0.
	"disguise_ending": [
		{
			"speaker": "Player",
			"verb": "DisguiseEnding",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — no authored new-objective pop-up hook exists yet.
	"new_objective": [
		{
			"speaker": "FairyTristan",
			"verb": "PopUp",
			"state": "NewObjective",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: VaultDoor opening path (vault_door.gd).
	"opening_vault": [
		{
			"speaker": "Player",
			"verb": "OpeningVault",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — POI is a level/art term in this port, not a gameplay event.
	"poi_entered": [
		{
			"speaker": "Player",
			"verb": "POI",
			"state": "Entered",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — single-player build, no revive action.
	"reviving_teammate": [
		{
			"speaker": "Player",
			"verb": "Reviving",
			"state": "Teammate",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: none — the port's loot tiers are minor/major, not mission/story.
	"pickup_loot_mission": [
		{
			"speaker": "Player",
			"verb": "PickupLoot",
			"state": "Mission",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"pickup_loot_story": [
		{
			"speaker": "Player",
			"verb": "PickupLoot",
			"state": "Story",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# --- A5-19 closable rows (additive; each names a real authored triple) ---
	# caller: GuardAi._hear() noise acquisition (quiet leg). Speaker is the
	# hearing guard; both speakers recorded LowSeverityNoise.
	"noise_heard_low": [
		{
			"speaker": "Enforcer1",
			"verb": "NoiseHeard",
			"state": "LowSeverityNoise",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "NoiseHeard",
			"state": "LowSeverityNoise",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi._hear() loud-stim acquisition / searching re-acquire.
	"noise_heard_high_searching": [
		{
			"speaker": "Enforcer1",
			"verb": "NoiseHeard",
			"state": "HighSeverityNoiseSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "NoiseHeard",
			"state": "HighSeverityNoiseSearching",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi._hear() searching fallthrough to NEUTRAL.
	"noise_nothing_found": [
		{
			"speaker": "Enforcer1",
			"verb": "NoiseHeard",
			"state": "NothingFoundLowSeverity",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "NoiseHeard",
			"state": "NothingFoundLowSeverity",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: LootContainer.break_container() (window variant has no port
	# window-break actor; chest/door are the wired containers). Enforcer1 only.
	"broken_window": [
		{
			"speaker": "Enforcer1",
			"verb": "BrokenObjectObserved",
			"state": "Window",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"broken_door": [
		{
			"speaker": "Enforcer1",
			"verb": "BrokenObjectObserved",
			"state": "Door",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"broken_chest": [
		{
			"speaker": "Enforcer1",
			"verb": "BrokenObjectObserved",
			"state": "Chest",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard first sights a broken object (initial-sighting variants).
	"broken_object_initial": [
		{
			"speaker": "Enforcer1",
			"verb": "BrokenObjectObserved",
			"state": "InitialSightingOfBrokenObject",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard inspects a broken object already seen (general inspection).
	"broken_object_inspection": [
		{
			"speaker": "Enforcer1",
			"verb": "BrokenObjectObserved",
			"state": "InspectionOfBrokenObjectGeneral",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: device reset/repair paths (door relock, fixture restore).
	"incorrect_state": [
		{
			"speaker": "Enforcer1",
			"verb": "IncorrectStateObserved",
			"state": "General",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard observes a previously wrong state now fixed.
	"incorrect_state_fixed": [
		{
			"speaker": "Enforcer1",
			"verb": "IncorrectStateObserved",
			"state": "FixedGeneral",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi._hear() Heavy-stim acquisition (non-searching rows).
	"noise_heard_high": [
		{
			"speaker": "Enforcer1",
			"verb": "NoiseHeard",
			"state": "HighSeverityNoise",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi.take_knockout() non-lethal hit reaction (Enforcer1 only).
	"exertion_react": [
		{
			"speaker": "Enforcer1",
			"verb": "ExertionCombat",
			"state": "React",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi smoke block (Enforcer1 SmokeGrenade/Cough).
	"smoke_cough": [
		{
			"speaker": "Enforcer1",
			"verb": "SmokeGrenade",
			"state": "Cough",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: GuardAi.play_slip() (Enforcer1 SlippingLosingBalance).
	"slipping": [
		{
			"speaker": "Enforcer1",
			"verb": "SlippingLosingBalance",
			"state": "",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: Hauntstable1 GenericStim reaction beats (sound emitters/devices).
	"generic_stim_react": [
		{
			"speaker": "Hauntstable1",
			"verb": "GenericStim",
			"state": "React",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"sound_emitter_affected": [
		{
			"speaker": "Hauntstable1",
			"verb": "Exertion",
			"state": "AffectedBySoundEmitter",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard entering a private zone and seeing the thief there.
	"inside_private_zone": [
		{
			"speaker": "Enforcer1",
			"verb": "ThiefObserved",
			"state": "InsidePrivateZoneFoundThief",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "ThiefObserved",
			"state": "InsidePrivateZoneFoundThief",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard_ai checks_thief_private_zone dwell (thief stays in a
	# private zone past the too-long threshold). Enforcer1 rows are the
	# *_Suspicious variants; Hauntstable1 authored both spellings.
	"inside_private_zone_too_long": [
		{
			"speaker": "Enforcer1",
			"verb": "ThiefObserved",
			"state": "InsidePrivateZoneTooLongSuspicious",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "ThiefObserved",
			"state": "InsidePrivateZoneTooLongSuspicious",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "ThiefObserved",
			"state": "InsidePrivateZoneTooLong",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: two guards in proximity on patrol (cooldown-gated bark).
	"near_other_guard": [
		{
			"speaker": "Enforcer1",
			"verb": "IdleAloneOnPatrol",
			"state": "NearOtherGuard",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "IdleAloneOnPatrol",
			"state": "NearOtherGuard",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard transition into pursuit loss (target flees).
	"chasing_flees": [
		{
			"speaker": "Enforcer1",
			"verb": "ThiefObserved",
			"state": "ChasingThiefFightingThenFlees",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "ThiefObserved",
			"state": "ChasingThiefFightingThenFlees",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	"lost_target_evaded": [
		{
			"speaker": "Enforcer1",
			"verb": "ThiefObserved",
			"state": "ChasingThiefLostTargetEvaded",
			"priority": 0,
			"cooldown_s": 0.0,
		},
		{
			"speaker": "Hauntstable1",
			"verb": "ThiefObserved",
			"state": "ChasingThiefLostTargetEvaded",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: KNOCKED_OUT>NEUTRAL wake lead-in (revive progress threshold).
	"about_to_wake": [
		{
			"speaker": "Enforcer1",
			"verb": "WakingUp",
			"state": "AboutToWakeUp",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: ally revive completion (coop/revive path; single-player refuses
	# cleanly through the director when no ally actor exists).
	"revived_by_ally": [
		{
			"speaker": "Enforcer1",
			"verb": "WakingUp",
			"state": "RevivedByAlly",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
	# caller: guard first sees a quest container left open.
	"container_seen_open": [
		{
			"speaker": "Enforcer1",
			"verb": "MainQuestLoot",
			"state": "ContainerSeenOpen",
			"priority": 0,
			"cooldown_s": 0.0,
		},
	],
}
## A lower-priority line is suppressed for this long after a higher-priority one.
const PRIORITY_HOLD_S: float = 0.0  # REAP-AUDIO C-15: neutral (no invented hold); see header

var _index: Dictionary = {}
var _loaded: bool = false
## key "speaker\u001fverb\u001fstate" -> last accepted `now_s`.
var _cooldowns: Dictionary = {}
## key -> next variant offset.
var _rotation: Dictionary = {}
var _last_priority: int = -1
var _last_priority_at: float = -100_000.0
var _last_pick: Dictionary = {}
var _picks: int = 0
var _refusals: int = 0
var _zero_media_refusals: int = 0
## REAP-AUDIO VO seam (section 5.3): injected knowledge provider (REAP-AI owns
## the store). Callable(actor_id) -> Dictionary, or Dictionary actor_id ->
## Dictionary. Null = no provider injected (knowledge_tags_for returns {}).
var _knowledge_provider: Variant = null


## Loads the index `AudioWwise.vo_index()` produced. False (and a cleared
## index) when it is empty, so every getter stays neutral on a fresh clone.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func load_index(index: Dictionary) -> bool:
	reset()
	_index = index.duplicate(true)
	_loaded = not _index.is_empty()
	return _loaded


## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func is_loaded() -> bool:
	return _loaded


## Number of authored lines in the index (645 in the shipped extraction).
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func line_count() -> int:
	var total: int = 0
	for speaker: Variant in _index.keys():
		var by_verb: Dictionary = _index[speaker]
		for verb: Variant in by_verb.keys():
			var by_state: Dictionary = by_verb[verb]
			for state: Variant in by_state.keys():
				total += (by_state[state] as Array).size()
	return total


## Number of authored `(speaker, verb, state)` triples (76 shipped).
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func triple_count() -> int:
	var total: int = 0
	for speaker: Variant in _index.keys():
		var by_verb: Dictionary = _index[speaker]
		for verb: Variant in by_verb.keys():
			var by_state: Dictionary = by_verb[verb]
			total += by_state.size()
	return total


## Picks the authored line for a guard alertness transition.
## [param previous]/[param next] are the guard state names (`NEUTRAL`,
## `SUSPICIOUS`, `ALERTED`, `COMBAT`, `SEARCH`, `KNOCKED_OUT`).
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func vo_pick_transition(
	previous: String,
	next: String,
	speaker: String,
	now_s: float,
	actor_id: String = "",
	voice_line_tag: String = "",
	conditional_assets: Dictionary = {},
) -> Dictionary:
	var cue: String = "%s>%s" % [previous.strip_edges().to_upper(), next.strip_edges().to_upper()]
	if not voice_line_tag.strip_edges().is_empty():
		var seam: Dictionary = _seam_pick(
			voice_line_tag,
			speaker,
			actor_id,
			conditional_assets,
			now_s,
		)
		if not seam.is_empty():
			return seam
		return _refuse(
			cue,
			"verb_unmapped",
			"conditional resolution refused for '%s'" % voice_line_tag,
		)
	if not GUARD_CUES.has(cue):
		return _refuse(cue, "unknown_cue", "no authored guard mapping for '%s'" % cue)
	return _pick(cue, GUARD_CUES[cue] as Array, speaker, now_s)


## Picks the authored line for a player/quest cue (see [constant EVENT_CUES]).
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func vo_pick_event(
	cue: String,
	now_s: float,
	actor_id: String = "",
	voice_line_tag: String = "",
	conditional_assets: Dictionary = {},
	speaker: String = "",
) -> Dictionary:
	var key: String = cue.strip_edges().to_lower()
	if not voice_line_tag.strip_edges().is_empty():
		var seam: Dictionary = _seam_pick(
			voice_line_tag,
			speaker,
			actor_id,
			conditional_assets,
			now_s,
		)
		if not seam.is_empty():
			return seam
		return _refuse(
			key,
			"verb_unmapped",
			"conditional resolution refused for '%s'" % voice_line_tag,
		)
	if not EVENT_CUES.has(key):
		return _refuse(key, "unknown_cue", "no authored event mapping for '%s'" % key)
	return _pick(key, EVENT_CUES[key] as Array, "", now_s)


## Picks the authored exertion/attack bark for a guard beat (see
## [constant GUARD_BEAT_CUES]). [param speaker] is the guard's authored speaker;
## a beat that speaker never recorded is refused, never borrowed.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func vo_pick_guard_beat(
	cue: String,
	speaker: String,
	now_s: float,
	actor_id: String = "",
	voice_line_tag: String = "",
	conditional_assets: Dictionary = {},
) -> Dictionary:
	var key: String = cue.strip_edges().to_lower()
	if not voice_line_tag.strip_edges().is_empty():
		var seam: Dictionary = _seam_pick(
			voice_line_tag,
			speaker,
			actor_id,
			conditional_assets,
			now_s,
		)
		if not seam.is_empty():
			return seam
		return _refuse(
			key,
			"verb_unmapped",
			"conditional resolution refused for '%s'" % voice_line_tag,
		)
	if not GUARD_BEAT_CUES.has(key):
		return _refuse(key, "unknown_cue", "no authored guard beat mapping for '%s'" % key)
	return _pick(key, GUARD_BEAT_CUES[key] as Array, speaker, now_s)


## Generic picker: [param cue] is only for reporting; [param speaker] overrides
## the row's speaker when non-empty. Returns `{ok, event, speaker, verb, state,
## priority, media_count, cue, reason}`; `ok=false` carries a `reason`
## (`index_absent`, `unknown_cue`, `unknown_triple`, `zero_media`, `cooldown`,
## `priority`) and never an invented event.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func vo_pick(
	cue: String,
	rows: Array,
	speaker: String,
	now_s: float,
	actor_id: String = "",
	voice_line_tag: String = "",
	conditional_assets: Dictionary = {},
) -> Dictionary:
	if not voice_line_tag.strip_edges().is_empty():
		var seam: Dictionary = _seam_pick(
			voice_line_tag,
			speaker,
			actor_id,
			conditional_assets,
			now_s,
		)
		if not seam.is_empty():
			return seam
		return _refuse(
			cue,
			"verb_unmapped",
			"conditional resolution refused for '%s'" % voice_line_tag,
		)
	return _pick(cue, rows, speaker, now_s)


## Seconds before the exact `(speaker, verb, state)` triple may play again.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func cooldown_remaining(
	speaker: String,
	verb: String,
	state: String,
	now_s: float,
	cooldown_s: float,
) -> float:
	var key: String = _key(speaker, verb, state)
	if not _cooldowns.has(key):
		return 0.0
	var elapsed: float = now_s - float(_cooldowns[key])
	return maxf(0.0, cooldown_s - elapsed)


## Forgets every cooldown, rotation offset and the priority window.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func reset() -> void:
	_index = {}
	_loaded = false
	_cooldowns = {}
	_rotation = {}
	_last_priority = -1
	_last_priority_at = -100_000.0
	_last_pick = {}
	_picks = 0
	_refusals = 0
	_zero_media_refusals = 0
	_knowledge_provider = null


## Forgets only the cooldowns, rotation cursors and priority window. The index
## stays loaded, so a scene change or a QA probe can start from a clean slate
## without re-reading the authored document.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func reset_cooldowns() -> void:
	_cooldowns = {}
	_rotation = {}
	_last_priority = -1
	_last_priority_at = -100_000.0
	_last_pick = {}


## QA surface: what this director holds and what it refused.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func report() -> Dictionary:
	return {
		"loaded": _loaded,
		"lines": line_count(),
		"triples": triple_count(),
		"guard_cues": GUARD_CUES.size(),
		"guard_beat_cues": GUARD_BEAT_CUES.size(),
		"event_cues": EVENT_CUES.size(),
		"cooldowns": _cooldowns.size(),
		"picks": _picks,
		"refusals": _refusals,
		"zero_media_refusals": _zero_media_refusals,
		"last_pick": _last_pick.duplicate(true),
	}


## Authored line names this director can reach through a mapped cue (every
## candidate row that exists in the index). Used by suite 122 to prove the
## mapping never names a line outside the 645.
## Port-only: port pure VO selector over the extracted Play_VO_* index; no shipped Script
## director
func mapped_events() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for cue: Variant in GUARD_CUES.keys():
		for row: Dictionary in (GUARD_CUES[cue] as Array):
			for speaker: String in ["Enforcer1", "Hauntstable1"]:
				for event: String in _rows(speaker, str(row["verb"]), str(row["state"])):
					if not out.has(event):
						out.append(event)
	for cue: Variant in GUARD_BEAT_CUES.keys():
		for row: Dictionary in (GUARD_BEAT_CUES[cue] as Array):
			for speaker: String in ["Enforcer1", "Hauntstable1"]:
				for event: String in _rows(speaker, str(row["verb"]), str(row["state"])):
					if not out.has(event):
						out.append(event)
	for cue: Variant in EVENT_CUES.keys():
		for row: Dictionary in (EVENT_CUES[cue] as Array):
			for event: String in _rows(str(row["speaker"]), str(row["verb"]), str(row["state"])):
				if not out.has(event):
					out.append(event)
	out.sort()
	return out


# =========================================================================
# Knowledge seam (REAP-AUDIO section 5.3; REAP-AI owns the store)
# =========================================================================


## Injects the knowledge provider: a Callable(actor_id)->Dictionary or a
## Dictionary actor_id->Dictionary. Mechanism only - the store is REAP-AI's
## (STILL_UNVERIFIED). Pass null to clear.
## Steam: OSEVoiceLineKnowledge.hpp:45-50 UOSEVoiceLineKnowledgeComponent
## {_voiceLineDataMap, _individualKnowledgeComponent}
## Port-only: port injection mechanism (Godot has no UE component lookup)
func set_knowledge_provider(provider: Variant) -> void:
	_knowledge_provider = provider


## Knowledge tag container for [param actor_id] ({String: bool}), or {} when
## no provider is injected / the store has no entry. Keys are TagName strings
## from the VOLC vocabulary only (extracted/json/AI/VO/Conditional/VOLC_*.json
## section 5.1); nothing is invented here.
## Steam: OSEVoiceLineKnowledge.hpp:45-50; OSEVoiceLineKnowledge.hpp:37-43
## Port-only: port store bridge; truth is owned by REAP-AI's store
func knowledge_tags_for(actor_id: String) -> Dictionary:
	if _knowledge_provider is Callable:
		var cb: Callable = _knowledge_provider as Callable
		if cb.is_valid():
			var got: Variant = cb.call(actor_id)
			return (got as Dictionary).duplicate(true) if got is Dictionary else {}
	if _knowledge_provider is Dictionary:
		var row: Variant = (_knowledge_provider as Dictionary).get(actor_id, null)
		return (row as Dictionary).duplicate(true) if row is Dictionary else {}
	return {}


## Evaluates one VOLC `FGameplayTagQuery` against [param tags]. Parses the
## authored AutoDescription ALL/NONE/AND/OR expansion (e.g.
## "ALL(AI.Object.Broken.Door)" / "ALL(Status.Indoors) AND NONE(...)").
## Unknown form (including any token-stream-only query) returns false.
## Token-stream opcodes are UNKNOWN (documented): only AutoDescription
## semantics are evaluated here.
## Steam: OSEVoiceLineKnowledge.hpp:4-12 FVoiceLineWithCondition
## {_tagConditionsToMeet}; extracted/json/AI/VO/Conditional/VOLC_*.json
## Port-only: port AutoDescription parser (no UE query evaluator in Godot)
func tag_query_matches(query: Dictionary, tags: Dictionary) -> bool:
	var desc: String = str(query.get("AutoDescription", "")).strip_edges()
	if desc.is_empty():
		return false
	return _eval_auto_description(desc, tags) == 1


## Recursive-descent over the AutoDescription grammar:
##   expr := term (("AND"|"OR") term)* ; term := ALL(tags) | NONE(tags) | tag
## Returns 1 (true), 0 (false) or -1 (unknown form). Space-tolerant.
## Port-only: port parser helper for tag_query_matches
func _eval_auto_description(text: String, tags: Dictionary) -> int:
	var holder: Dictionary = { "pos": 0 }
	var result: int = -1
	var pending_op: String = ""
	var end: int = text.length()
	while int(holder["pos"]) < end:
		var pos: int = int(holder["pos"])
		while pos < end and text[pos] == " ":
			pos += 1
		holder["pos"] = pos
		if pos >= end:
			break
		if result >= 0:
			if text.substr(pos, 4) == "AND ":
				pending_op = "AND"
				pos += 4
			elif text.substr(pos, 3) == "OR ":
				pending_op = "OR"
				pos += 3
			else:
				return -1
			while pos < end and text[pos] == " ":
				pos += 1
			holder["pos"] = pos
			if pos >= end:
				return -1
		var term: int = _eval_term(text, tags, holder)
		if term < 0:
			return -1
		if result < 0:
			result = term
		elif pending_op == "OR":
			result = 1 if (result == 1 or term == 1) else 0
		else:
			result = 1 if (result == 1 and term == 1) else 0
		pending_op = ""
	return result


## One ALL(...)/NONE(...)/bare-tag term. Returns 1/0, or -1 when unknown.
## [param holder] carries {"pos": int} advanced past the eaten characters.
## Port-only: port parser helper for _eval_auto_description
func _eval_term(text: String, tags: Dictionary, holder: Dictionary) -> int:
	var end: int = text.length()
	var cur: int = int(holder["pos"])
	if cur >= end:
		return -1
	var is_all: bool = text.substr(cur, 4) == "ALL("
	var is_none: bool = text.substr(cur, 5) == "NONE("
	if is_all or is_none:
		cur += 4 if is_all else 5
		var close: int = text.find(")", cur)
		if close < 0:
			return -1
		var inside: String = text.substr(cur, close - cur)
		holder["pos"] = close + 1
		var acc: bool = true
		for tok_v: Variant in inside.split(",", false):
			var tok: String = str(tok_v).strip_edges()
			if tok.is_empty():
				continue
			var present: bool = bool(tags.get(tok, false))
			if is_all and not present:
				acc = false
			if is_none and present:
				acc = false
		return 1 if acc else 0
	var stop: int = cur
	while stop < end and text[stop] != " " and text[stop] != ")" and text[stop] != ",":
		stop += 1
	if stop == cur:
		return -1
	holder["pos"] = stop
	var bare: String = text.substr(cur, stop - cur).strip_edges()
	if bare == "AND" or bare == "OR":
		return -1
	return 1 if bool(tags.get(bare, false)) else 0


## VOLC resolution over passed VOLC-shaped asset dicts: first matching
## `_linesWithConditions` row -> `_tagToPlayIfConditionsMet`; weighted rows ->
## deterministic weighted pick by [param rng_seed] over
## `_tagsToPlayIfConditionsMetWithWeights`/`_totalWeight`; no match ->
## `_defaultVoiceVerbTag`; unknown asset -> "". [param conditional_assets]
## maps VoiceLine tag -> asset Dictionary (VOLC shape:
## {_voiceLineTag, _defaultVoiceVerbTag, _linesWithConditions[]}). Token-stream
## opcodes UNKNOWN (AutoDescription only - see tag_query_matches).
## Steam: OSEVoiceLineKnowledge.hpp:29-35 UOSEConditionalVoiceLineDataAsset
## {_voiceLineTag, _defaultVoiceVerbTag, _linesWithConditions};
## OSEVoiceLineKnowledge.hpp:4-12,14-19 FVoiceLineWithCondition /
## FVoiceLineWithWeight{TagToPlay, Weight};
## extracted/json/AI/VO/Conditional/VOLC_*.json (8 assets)
## Port-only: port resolver over caller-supplied asset dicts (REAP-AI owns loading)
func resolve_conditional_verb(
	voice_line_tag: String,
	tags: Dictionary,
	rng_seed: int = 0,
	conditional_assets: Dictionary = {},
) -> String:
	var asset: Variant = conditional_assets.get(voice_line_tag.strip_edges(), null)
	if not (asset is Dictionary):
		return ""
	var props: Dictionary = asset
	if props.has("Properties") and props["Properties"] is Dictionary:
		props = props["Properties"] as Dictionary
	var lines: Array = props.get("_linesWithConditions", []) as Array
	for row_v: Variant in lines:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		var query: Dictionary = row.get("_tagConditionsToMeet", {}) as Dictionary
		if not tag_query_matches(query, tags):
			continue
		var weighted: Array = row.get("_tagsToPlayIfConditionsMetWithWeights", []) as Array
		var total: int = int(row.get("_totalWeight", 0))
		if not weighted.is_empty() and total > 0:
			return _weighted_pick(weighted, total, rng_seed)
		var single: String = str(row.get("_tagToPlayIfConditionsMet", ""))
		if not single.is_empty() and single != "None":
			return single
		if not weighted.is_empty():
			return _weighted_pick(weighted, total, rng_seed)
		return ""
	return str(props.get("_defaultVoiceVerbTag", ""))


## Deterministic weighted pick: xorshift-style hash of [param rng_seed] mod
## total, walked in authored order over {TagToPlay, Weight} rows. Never
## unseeded randi() (shipped UE rand is not reproduced - documented Port-only
## determinism).
## Port-only: port deterministic seeded pick; no shipped Script equivalent
func _weighted_pick(weighted: Array, total: int, rng_seed: int) -> String:
	if weighted.is_empty() or total <= 0:
		return ""
	var h: int = (rng_seed * 1_103_515_245 + 12_345) & 0x7fffffff
	var roll: int = h % total
	var acc: int = 0
	for row_v: Variant in weighted:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v as Dictionary
		var tag: String = str(row.get("TagToPlay", row.get("tag", "")))
		var w: int = int(row.get("Weight", row.get("weight", 0)))
		if tag.is_empty() or w <= 0:
			continue
		acc += w
		if roll < acc:
			return tag
	return str(((weighted[weighted.size() - 1] as Dictionary).get("TagToPlay", "")))


## Bridge VoiceVerb tag -> index triple. REFUSAL (REAP-AUDIO section 5.3):
## VoiceVerb dotted hierarchies do not tokenise 1:1 onto
## Play_VO_<Speaker>_<Line>_<Verb>_<State>_... names and NO producer mapping
## them exists today, so this always returns {} with reason "verb_unmapped"
## (STILL_UNVERIFIED). Never borrows another verb/speaker.
## Steam: OSEVoiceLineKnowledge.hpp:37-43 (GetVoiceVerbFromKnowledge /
## GetVoiceVerbFromConditionalLineWithTagContainer);
## extracted/json/AI/VO/Conditional/VOLC_*.json (_defaultVoiceVerbTag values)
## Port-only: port refusal bridge; mapping producer does not exist
func triple_for_verb(_voice_verb_tag: String, _speaker: String) -> Dictionary:
	return { "reason": "verb_unmapped" }


## Seam-first pick used by vo_pick_*: resolves the conditional verb from the
## speaker's knowledge tags, bridges via triple_for_verb, and only then
## indexes. Returns {} (refusal, no borrow) whenever any leg refuses -
## triple_for_verb currently always refuses (verb_unmapped).
## Steam: OSEVoiceLineKnowledge.hpp:37-43,45-50; VOLC assets (section 5.1)
## Port-only: port seam glue over the generated VO index
func _seam_pick(
	voice_line_tag: String,
	speaker: String,
	actor_id: String,
	conditional_assets: Dictionary,
	now_s: float,
) -> Dictionary:
	if not _loaded:
		return {}
	var tags: Dictionary = knowledge_tags_for(actor_id)
	var verb: String = resolve_conditional_verb(
		voice_line_tag,
		tags,
		int(now_s * 1000.0),
		conditional_assets,
	)
	if verb.is_empty():
		return {}
	var triple: Dictionary = triple_for_verb(verb, speaker)
	if triple.is_empty() or triple.has("reason"):
		return {}
	var rows: Array = [{
		"speaker": speaker,
		"verb": str(triple.get("verb", "")),
		"state": str(triple.get("state", "")),
		"priority": 0,
		"cooldown_s": 0.0,
	}]
	return _pick(voice_line_tag, rows, speaker, now_s)


# =========================================================================
# Internals
# =========================================================================


## Port-only: _pick() port lookup/index helper; no shipped counterpart verified
func _pick(cue: String, rows: Array, speaker_override: String, now_s: float) -> Dictionary:
	if not _loaded:
		return _refuse(cue, "index_absent", "audio_wwise.json VO index is absent")
	var best: Dictionary = {}
	var best_priority: int = -1_000_000
	var saw_triple: bool = false
	var saw_zero: bool = false
	var saw_cooldown: bool = false
	var saw_priority: bool = false
	for row_v: Variant in rows:
		if not (row_v is Dictionary):
			continue
		var row: Dictionary = row_v
		var speaker: String = str(row.get("speaker", "")).strip_edges()
		if not speaker_override.is_empty():
			speaker = speaker_override
		var verb: String = str(row.get("verb", "")).strip_edges()
		var state: String = str(row.get("state", "")).strip_edges()
		var priority: int = int(row.get("priority", 0))
		var cooldown_s: float = float(row.get("cooldown_s", 0.0))
		var events: PackedStringArray = _rows(speaker, verb, state)
		if events.is_empty():
			continue
		saw_triple = true
		# Zero-media lines are authored silence: refused, never played.
		var playable: PackedStringArray = PackedStringArray()
		for event: String in events:
			var media: int = _media_count(speaker, verb, state, event)
			if media <= 0:
				saw_zero = true
				_zero_media_refusals += 1
				continue
			playable.append(event)
		if playable.is_empty():
			continue
		if cooldown_remaining(speaker, verb, state, now_s, cooldown_s) > 0.0:
			saw_cooldown = true
			continue
		if priority < _last_priority and now_s - _last_priority_at < PRIORITY_HOLD_S:
			saw_priority = true
			continue
		if priority > best_priority:
			best_priority = priority
			best = {
				"speaker": speaker,
				"verb": verb,
				"state": state,
				"priority": priority,
				"cooldown_s": cooldown_s,
				"events": playable,
			}
	if best.is_empty():
		if not saw_triple:
			return _refuse(cue, "unknown_triple", "no authored triple exists for '%s'" % cue)
		if saw_cooldown:
			return _refuse(cue, "cooldown", "'%s' is on cooldown" % cue)
		if saw_priority:
			return _refuse(cue, "priority", "'%s' is below the last line's priority" % cue)
		if saw_zero:
			return _refuse(cue, "zero_media", "'%s' resolves only a zero-media authored line" % cue)
		return _refuse(cue, "unknown_triple", "no playable authored line for '%s'" % cue)
	var key: String = _key(str(best["speaker"]), str(best["verb"]), str(best["state"]))
	var events: PackedStringArray = best["events"]
	var offset: int = int(_rotation.get(key, 0)) % events.size()
	var event: String = events[offset]
	_rotation[key] = offset + 1
	_cooldowns[key] = now_s
	_last_priority = int(best["priority"])
	_last_priority_at = now_s
	_picks += 1
	_last_pick = {
		"ok": true,
		"cue": cue,
		"event": event,
		"speaker": str(best["speaker"]),
		"verb": str(best["verb"]),
		"state": str(best["state"]),
		"priority": int(best["priority"]),
		"media_count": _media_count(
			str(best["speaker"]),
			str(best["verb"]),
			str(best["state"]),
			event,
		),
		"reason": "ok",
	}
	return _last_pick.duplicate(true)


## Port-only: _refuse() port refusal-record helper; no shipped counterpart
func _refuse(cue: String, reason: String, detail: String) -> Dictionary:
	_refusals += 1
	return {
		"ok": false,
		"cue": cue,
		"event": "",
		"reason": reason,
		"detail": detail,
	}


## Port-only: _key() port lookup/index helper; no shipped counterpart verified
func _key(speaker: String, verb: String, state: String) -> String:
	return "%s\u001f%s\u001f%s" % [speaker, verb, state]


## Port-only: _rows() port lookup/index helper; no shipped counterpart verified
func _rows(speaker: String, verb: String, state: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var by_verb: Variant = _index.get(speaker, null)
	if not (by_verb is Dictionary):
		return out
	var by_state: Variant = (by_verb as Dictionary).get(verb, null)
	if not (by_state is Dictionary):
		return out
	var rows: Variant = (by_state as Dictionary).get(state, null)
	if not (rows is Array):
		return out
	for record: Variant in (rows as Array):
		if record is Dictionary:
			out.append(str((record as Dictionary).get("event", "")))
	return out


## Port-only: _media_count() port media-count helper over VO index; no shipped counterpart
func _media_count(speaker: String, verb: String, state: String, event: String) -> int:
	var by_verb: Variant = _index.get(speaker, null)
	if not (by_verb is Dictionary):
		return -1
	var by_state: Variant = (by_verb as Dictionary).get(verb, null)
	if not (by_state is Dictionary):
		return -1
	var rows: Variant = (by_state as Dictionary).get(state, null)
	if not (rows is Array):
		return -1
	for record: Variant in (rows as Array):
		if record is Dictionary and str((record as Dictionary).get("event", "")) == event:
			return int((record as Dictionary).get("media_count", 0))
	return -1
