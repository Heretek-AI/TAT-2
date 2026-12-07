extends RefCounted
## Authored reaction-role caps (RE-I-12), `DT_ReactionEvents`.
##
## Shipped asset: `extracted/json/AI/Data/DT_ReactionEvents.json`, row struct
## `TATAIReactionEventConfig`, 8 rows. The rows that matter to the port:
##   HeavyStim              -> default Standby, Investigator max 2, grace 0.5 s
##   FootstepStim/Landed/   -> Investigator max 2, grace 0.0, Standby unlimited
##     Panting/FootstepStim_Running
##   Phonograph             -> Investigator max 0 (nobody investigates)
##   Combat                 -> default Combat.RangedAttack, Chaser max 1, grace 5.0
##   SawIncorrectObject     -> Fixer max 1, grace 0.0 (registry + door sender
##     land here; the guard-side claimant is unwired, see claim_fixer)
## The port's listener is still a broadcast: `_hear` pulls every guard in
## radius (RE-I-12). This module is the registry the listener consults before
## it moves: hearing (investigator/standby), combat (chaser/ranged) and the
## SawIncorrectObject Fixer row are all capped here.
##
## SEMANTICS (inference, stated): an "event" is one emitted stimulus, identified
## by `NoiseBus`'s monotonic `event_id`. The authored registration grace is the
## window during which the event stays open for more registrants; after it, a
## late listener gets the default role (Standby for hearing stimuli), which is
## what stops the whole room converging. `MaxRegistrants == 0` on the Standby row
## means "unlimited", matching UE's 0 = no cap convention used on that row.
##
## Deterministic, no RNG: ties are broken by registration order within a frame,
## which is the order the bus delivers. `EQS_ReactionEvaluator_Default` scored
## these in UE; the scoring query is not recoverable, so the port keeps arrival
## order and says so (no invented score).

const ROLE_INVESTIGATOR := "investigator"
const ROLE_STANDBY := "standby"
const ROLE_CHASER := "chaser"
const ROLE_RANGED := "ranged"
const ROLE_FIXER := "fixer"
const ROLE_NONE := "none"

## Authored caps (DT_ReactionEvents).
const INVESTIGATOR_MAX := 2
const INVESTIGATOR_GRACE_S := 0.5
const LIGHT_INVESTIGATOR_MAX := 2
const LIGHT_INVESTIGATOR_GRACE_S := 0.0
const PHONOGRAPH_INVESTIGATOR_MAX := 0
const CHASER_MAX := 1
const CHASER_GRACE_S := 5.0
## SawIncorrectObject row: default None, conditional AI.Behavior.Role.Fixer,
## RegistrationGracePeriod 0.0, MaxRegistrants 1. The zero grace means the
## window is the emit instant: only claims stamped at the announced time take
## Fixer; everyone else reads the authored default (ROLE_NONE).
const FIXER_MAX := 1
const FIXER_GRACE_S := 0.0

## Stimulus tags that route to their own row. Everything else uses the severity
## row (Heavy -> HeavyStim, Light -> light rows).
const STIM_PHONOGRAPH := "AI.Stim.Hearing.Device.Phonograph"

## event_id -> { "key": String, "opened_ms": int, "grace_ms": int,
##               "cap": int, "claims": { listener_id: ms } }
static var _events: Dictionary = {}
## target key -> { "opened_ms": int, "claims": { listener_id: ms } } for Combat.
static var _combat: Dictionary = {}
## door key -> { "opened_ms": int, "claims": { listener_id: ms } } for the
## SawIncorrectObject Fixer row (target actor type TATSwingingDoor).
static var _fixer: Dictionary = {}
static var _next_event_id: int = 0
static var _granted_investigator: int = 0
static var _granted_standby: int = 0
static var _granted_chaser: int = 0
static var _granted_ranged: int = 0
static var _granted_fixer: int = 0


## Monotonic stimulus id. `NoiseBus` stamps it on every record; exposed so a
## record built by hand (tests) can share the space.
static func next_event_id() -> int:
	_next_event_id += 1
	return _next_event_id


static func reset() -> void:
	_events.clear()
	_combat.clear()
	_fixer.clear()
	_next_event_id = 0
	_granted_investigator = 0
	_granted_standby = 0
	_granted_chaser = 0
	_granted_ranged = 0
	_granted_fixer = 0


## Investigator cap + grace for a stimulus. Heavy rows wait 0.5 s for
## registrants; the four light rows do not; Phonograph caps at 0.
static func investigator_policy(stim_tag: String, severity: String) -> Dictionary:
	if stim_tag == STIM_PHONOGRAPH:
		return {"cap": PHONOGRAPH_INVESTIGATOR_MAX, "grace_s": LIGHT_INVESTIGATOR_GRACE_S}
	if severity.to_lower() == "heavy":
		return {"cap": INVESTIGATOR_MAX, "grace_s": INVESTIGATOR_GRACE_S}
	return {"cap": LIGHT_INVESTIGATOR_MAX, "grace_s": LIGHT_INVESTIGATOR_GRACE_S}


## Register a listener for a hearing stimulus. Returns ROLE_INVESTIGATOR when a
## slot is free (and the event is still open) or ROLE_STANDBY otherwise.
## `now_ms` is a monotonic clock (Time.get_ticks_msec in game, any clock in tests).
static func claim_hearing(event_id: int, stim_tag: String, severity: String, listener_id: int, now_ms: int) -> String:
	var policy: Dictionary = investigator_policy(stim_tag, severity)
	var cap: int = int(policy["cap"])
	var grace_ms: int = int(round(float(policy["grace_s"]) * 1000.0))
	var ev: Dictionary = _events.get(event_id, {}) as Dictionary
	if ev.is_empty():
		ev = {
			"key": stim_tag,
			"opened_ms": now_ms,
			"grace_ms": grace_ms,
			"cap": cap,
			"claims": {},
		}
		_events[event_id] = ev
	var claims: Dictionary = ev["claims"] as Dictionary
	if claims.has(listener_id):
		return ROLE_INVESTIGATOR if claims.size() <= int(ev["cap"]) else ROLE_STANDBY
	var open: bool = now_ms - int(ev["opened_ms"]) <= int(ev["grace_ms"])
	if cap > 0 and claims.size() < cap and open:
		claims[listener_id] = now_ms
		_granted_investigator += 1
		return ROLE_INVESTIGATOR
	_granted_standby += 1
	return ROLE_STANDBY


## Authored combat pair: `DefaultRole = AI.Behavior.Role.Combat.RangedAttack` for
## everyone, plus **one** `AI.Behavior.Role.Combat.Chaser` (max 1, 5 s
## registration grace). The chaser is the exception, not the default: a listener
## asks for it only when it is already inside the authored EQS band minimum
## ("Handle Ranged Attacks and Melee up close"), so the first guard to see you
## from 8 m stays ranged instead of charging. `target_key` identifies the fight
## (the target instance id).
static func claim_combat(target_key: String, listener_id: int, now_ms: int, wants_chaser: bool = false) -> String:
	var ev: Dictionary = _combat.get(target_key, {}) as Dictionary
	if ev.is_empty():
		ev = {"opened_ms": now_ms, "claims": {}}
		_combat[target_key] = ev
	var claims: Dictionary = ev["claims"] as Dictionary
	if not wants_chaser:
		return ROLE_RANGED
	if claims.has(listener_id):
		return ROLE_CHASER
	var open: bool = now_ms - int(ev["opened_ms"]) <= int(round(CHASER_GRACE_S * 1000.0))
	if open and claims.size() < CHASER_MAX:
		claims[listener_id] = now_ms
		_granted_chaser += 1
		return ROLE_CHASER
	_granted_ranged += 1
	return ROLE_RANGED


## Release any Chaser claim held by `listener_id` (on KO or COMBAT exit) so
## CHASER_MAX opens up immediately for another close guard.
static func release_combat(listener_id: int) -> void:
	for key: Variant in _combat.keys():
		var ev: Dictionary = _combat[key] as Dictionary
		var claims: Dictionary = ev.get("claims", {}) as Dictionary
		if claims.has(listener_id):
			claims.erase(listener_id)
			if claims.is_empty():
				_combat.erase(key)


## Authored SawIncorrectObject pair: `DefaultRole = None` for everyone, plus
## **one** `AI.Behavior.Role.Fixer` (max 1, 0.0 s registration grace) against
## the target swinging door. The door announces the event (see
## `swinging_door.announce_saw_incorrect_object`), which stamps the emit
## instant; only claims stamped at that same instant take Fixer, everyone else
## reads the authored default ROLE_NONE. There is no wants_fixer tier: a guard
## either saw the incorrect object or it did not, so the first claimant wins
## (arrival order, same EQS caveat as the hearing rows). The guard-side
## claimant (sight of a wrong-state door) is unwritten: guard_ai is owned by
## #89, so this is the registry half plus the door sender, and the listener
## wiring is a stacking seam for that lane.
static func open_fixer_event(door_key: String, now_ms: int) -> void:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		_fixer[door_key] = {"opened_ms": now_ms, "claims": {}}
	else:
		# A repeat announce is a new event: re-arm the window, keep the
		# existing claimants (re-claim by the same listener stays Fixer).
		ev["opened_ms"] = now_ms


static func claim_fixer(door_key: String, listener_id: int, now_ms: int) -> String:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		ev = {"opened_ms": now_ms, "claims": {}}
		_fixer[door_key] = ev
	var claims: Dictionary = ev["claims"] as Dictionary
	if claims.has(listener_id):
		return ROLE_FIXER
	var open: bool = now_ms - int(ev["opened_ms"]) <= int(round(FIXER_GRACE_S * 1000.0))
	if open and claims.size() < FIXER_MAX:
		claims[listener_id] = now_ms
		_granted_fixer += 1
		return ROLE_FIXER
	return ROLE_NONE


## Drop expired events so a long session does not grow the registry. A hearing
## event lives for its grace window plus one second of slack (late listeners
## must still read Standby from the same id), a combat event for the chaser
## grace window, a fixer event for its (zero) grace window plus the same slack.
## H-M15: downed-body events (key "vision.guard_downed") are NEVER pruned. The
## body is a persistent stimulus, not a transient sound: the authored max-2
## investigator cap applies per body for its lifetime. Pruning after
## grace+1.0 s recreated a fresh event for the same body, so a third guard
## arriving 1.5 s later became an investigator and bypassed the cap.
static func prune(now_ms: int) -> void:
	for id: Variant in _events.keys():
		var ev: Dictionary = _events[id] as Dictionary
		if str(ev.get("key", "")) == "vision.guard_downed":
			continue
		if now_ms - int(ev["opened_ms"]) > int(ev["grace_ms"]) + 1000:
			_events.erase(id)
	for key: Variant in _combat.keys():
		var ev: Dictionary = _combat[key] as Dictionary
		if now_ms - int(ev["opened_ms"]) > int(round(CHASER_GRACE_S * 1000.0)) + 1000:
			_combat.erase(key)
	for fkey: Variant in _fixer.keys():
		var fev: Dictionary = _fixer[fkey] as Dictionary
		if now_ms - int(fev["opened_ms"]) > int(round(FIXER_GRACE_S * 1000.0)) + 1000:
			_fixer.erase(fkey)


static func stats() -> Dictionary:
	return {
		"events": _events.size(),
		"combat_events": _combat.size(),
		"fixer_events": _fixer.size(),
		"investigators": _granted_investigator,
		"standby": _granted_standby,
		"chasers": _granted_chaser,
		"ranged": _granted_ranged,
		"fixers": _granted_fixer,
		"investigator_max": INVESTIGATOR_MAX,
		"chaser_max": CHASER_MAX,
		"fixer_max": FIXER_MAX,
	}


## Investigators currently registered on an event (tests / diagnostics).
static func claim_count(event_id: int) -> int:
	var ev: Dictionary = _events.get(event_id, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()


static func combat_claim_count(target_key: String) -> int:
	var ev: Dictionary = _combat.get(target_key, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()


## Fixers currently registered on a door event (tests / diagnostics).
static func fixer_claim_count(door_key: String) -> int:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()
