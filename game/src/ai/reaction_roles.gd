extends RefCounted
## Authored reaction-role caps (RE-I-12), `DT_ReactionEvents`.
##
## Shipped asset: `extracted/json/AI/Data/DT_ReactionEvents.json`, row struct
## `TATAIReactionEventConfig`, 8 rows. The rows that matter to the port:
##   HeavyStim              -> default Standby, Investigator max 2, grace 0.5 s
##   FootstepStim/Landed/   -> Investigator max 2, grace 0.0, Standby-0 paired
##     Panting/FootstepStim_Running                         (DefaultRole=None)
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
## what stops the whole room converging. 06-04 correction: `MaxRegistrants == 0`
## is NOT "unlimited" — Phonograph's Investigator row enforces cap-0 in the same
## table, and the light rows pair Standby-0 with `DefaultRole=None`. The port
## maps every non-investigator to hold-post behaviour (its guard code treats all
## non-Investigator roles alike), so the observable behaviour matches the DT
## default while the role NAME diverges from the authored `None` on light rows.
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
## Stimulus tags that route to their own authored row FIRST (06-02/06-39: the
## DT rows are keyed by stim type, and FootstepStim_Running authors grace 0.0
## despite the Running stim row being Heavy severity in hearing.json).
## Everything else uses the severity row (Heavy -> HeavyStim, Light -> light).
const STIM_PHONOGRAPH := "AI.Stim.Hearing.Device.Phonograph"
## Light rows with grace 0.0 / Investigator cap 2 (DT_ReactionEvents verbatim).
const LIGHT_ROW_STIM_TAGS: Array[String] = [
	"AI.Stim.Hearing.Footstep.Walking",
	"AI.Stim.Hearing.Footstep.Running",
	"AI.Stim.Hearing.Landed",
	"AI.Stim.Hearing.Player.SprintingPanting",
	"footstep.walking",
	"footstep.running",
	"footstep",
	"landed",
	"sprinting_panting",
]
## Drop expired events so a long session does not grow the registry. A hearing
## event lives for its grace window plus one second of slack (late listeners
## must still read Standby from the same id), a fixer event likewise. 06-06:
## a COMBAT event is never pruned while its claims are non-empty (DT Combat
## `EndEventWhenNoConditionalRolesAssigned=false`); empty combat events expire
## at grace+1 s (target-loss age, since release keeps opened_ms — 06-32).
## STILL_UNVERIFIED (CR457 #39 adjudication, C2-06-3/06-04): downed-body events
## ("vision.guard_downed", synthetic id per body in guard_ai) are RETAINED
## by prune until release_body_event() — expiring them on the hearing grace
## would reopen the per-body cap for a late witness reusing the same
## synthetic id while the body is still down. DT_StimProperties authors
## GuardDowned Heavy severity only; DT_ReactionEvents has no GuardDowned
## row and no UE lifecycle dump found authorises expiry — this retention
## is an owner decision, not authored expiry semantics (do not claim
## authored lifecycle). The retained set is bounded by downed bodies per
## scene; reset() (scene teardown) and release_body_event() (body
## recovery/scene exit) free them.
const BODY_STIM_TAG := "vision.guard_downed"

## 06-07: event_ids already claimed once. A late re-claim of the same id after
## prune must not recreate a fresh cap for that stimulus.
static var _seen_events: Dictionary = {}
## event_id -> { "key": String, "opened_ms": int, "grace_ms": int,
##               "cap": int, "claims": { listener_id: ms } }
static var _events: Dictionary = {}
## target key -> { "opened_ms": int, "empty_since_ms": int, "claims": { listener_id: ms } } for
## Combat.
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
## Port-only: port NoiseBus monotonic id accessor for hand-built records
static func next_event_id() -> int:
	_next_event_id += 1
	return _next_event_id


## Port-only: clears port static reaction registries (scene teardown)
static func reset() -> void:
	_events.clear()
	_seen_events.clear()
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
## Steam: DT_ReactionEvents HeavyStim/FootstepStim/Phonograph caps
## (extracted/json/AI/Data/DT_ReactionEvents.json)
static func investigator_policy(stim_tag: String, severity: String) -> Dictionary:
	# 06-02: stim tag first (own DT row), severity second. Footstep.Running is
	# Heavy in hearing.json but its DT row authors grace 0.0 — severity-first
	# routing wrongly gave it the HeavyStim 0.5 s window.
	var tag_l: String = stim_tag.to_lower()
	if stim_tag == STIM_PHONOGRAPH or tag_l == "phonograph":
		return { "cap": PHONOGRAPH_INVESTIGATOR_MAX, "grace_s": LIGHT_INVESTIGATOR_GRACE_S }
	if LIGHT_ROW_STIM_TAGS.has(stim_tag) or LIGHT_ROW_STIM_TAGS.has(tag_l):
		return { "cap": LIGHT_INVESTIGATOR_MAX, "grace_s": LIGHT_INVESTIGATOR_GRACE_S }
	if severity.to_lower() == "heavy":
		return { "cap": INVESTIGATOR_MAX, "grace_s": INVESTIGATOR_GRACE_S }
	return { "cap": LIGHT_INVESTIGATOR_MAX, "grace_s": LIGHT_INVESTIGATOR_GRACE_S }


## Register a listener for a hearing stimulus. Returns ROLE_INVESTIGATOR when a
## slot is free (and the event is still open) or ROLE_STANDBY otherwise.
## `now_ms` is a monotonic clock (Time.get_ticks_msec in game, any clock in tests).
## Steam: UTATAIReactionCoordinatorSubsystem::RegisterAIForStimTarget
## hearing-stim target (TAT.hpp:8078)
static func claim_hearing(
	event_id: int,
	stim_tag: String,
	severity: String,
	listener_id: int,
	now_ms: int,
) -> String:
	var policy: Dictionary = investigator_policy(stim_tag, severity)
	var cap: int = int(policy["cap"])
	var grace_ms: int = int(round(float(policy["grace_s"]) * 1000.0))
	var ev: Dictionary = _events.get(event_id, {}) as Dictionary
	if ev.is_empty():
		# 06-07: a pruned id that is claimed again must not recreate a fresh
		# cap for the same stimulus — seen ids read Standby until expiry.
		if _seen_events.has(event_id):
			_granted_standby += 1
			return ROLE_STANDBY
		ev = {
			"key": stim_tag,
			"opened_ms": now_ms,
			"grace_ms": grace_ms,
			"cap": cap,
			"claims": {},
		}
		_events[event_id] = ev
	# Seen-marker invariant (06-07): finite expiry stamp only. Every claim
	# re-stamps, so the marker can outlive the event by ≤ grace — harmless,
	# since a pruned id must read Standby anyway; it can never expire BEFORE
	# the event prunes at opened+grace+1000 while claims are live, so the
	# per-stimulus cap cannot reopen. Do NOT replace with an inert sentinel:
	# prune's `now_ms > stamp` eviction must stay reachable (bounded seen set).
	_seen_events[event_id] = now_ms + grace_ms + 1000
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
## Steam: UTATAIReactionCoordinatorSubsystem::RegisterAIForActorTarget
## combat-actor target (TAT.hpp:8079)
static func claim_combat(
	target_key: String,
	listener_id: int,
	now_ms: int,
	wants_chaser: bool = false,
) -> String:
	var ev: Dictionary = _combat.get(target_key, {}) as Dictionary
	if ev.is_empty():
		ev = { "opened_ms": now_ms, "empty_since_ms": now_ms, "claims": {} }
		_combat[target_key] = ev
	var claims: Dictionary = ev["claims"] as Dictionary
	if not wants_chaser:
		return ROLE_RANGED
	# 06-06: a live Chaser claim keeps the event (and its opened_ms) alive for
	# the whole fight; claim_combat is re-asked every combat frame, so
	# pruning a claimed event would reopen the 1-chaser cap every ~6 s.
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
## CHASER_MAX opens up immediately for another close guard. 06-32: the event
## (and its opened_ms grace anchor) SURVIVES the last release —
## `EndEventWhenNoConditionalRolesAssigned=false` on the Combat row — so
## repeated deaggro/reaggro cannot refresh the 5 s registration window.
## prune() expires empty combat events only.
## Steam: UTATAIReactionCoordinatorSubsystem::UnregisterActorForActorTarget
## (TAT.hpp:8077)
static func release_combat(listener_id: int) -> void:
	release_combat_at(listener_id, Time.get_ticks_msec())


## 06-32 testable form of release_combat with an injected monotonic clock;
## `release_combat` uses Time.get_ticks_msec. Events whose claims become empty
## stamp `empty_since_ms` (target-loss age); the event itself is NOT erased.
## Port-only: injected-clock variant of release_combat for tests
static func release_combat_at(listener_id: int, now_ms: int) -> void:
	for key: Variant in _combat.keys():
		var ev: Dictionary = _combat[key] as Dictionary
		var claims: Dictionary = ev.get("claims", {}) as Dictionary
		if claims.has(listener_id):
			claims.erase(listener_id)
			if claims.is_empty():
				ev["empty_since_ms"] = now_ms


## 06-14/06-40: the one combat-key format and the public live-claim probe
## (guard_ai must not reach into the private `_combat` registry).
## Port-only: port combat:<id> registry key format for guard_ai seam
static func combat_key(target_id: int) -> String:
	return "combat:%d" % target_id


## Port-only: public probe over port _combat claims (no registry reach-in)
static func has_combat_claim(target_key: String, listener_id: int) -> bool:
	var ev: Dictionary = _combat.get(target_key, {}) as Dictionary
	if ev.is_empty():
		return false
	return (ev.get("claims", {}) as Dictionary).has(listener_id)


## 06-33: drop every claim `listener_id` holds (hearing/combat/fixer) when its
## guard leaves the tree, so a freed guard cannot strand a Chaser/Investigator
## permit until prune. Events themselves survive per their end conditions.
## Port-only: drops all port claims when a guard leaves the tree
static func release_listener(listener_id: int) -> void:
	for id: Variant in _events.keys():
		var ev: Dictionary = _events[id] as Dictionary
		var claims: Dictionary = ev.get("claims", {}) as Dictionary
		claims.erase(listener_id)
	for key: Variant in _combat.keys():
		var cev: Dictionary = _combat[key] as Dictionary
		var cclaims: Dictionary = cev.get("claims", {}) as Dictionary
		if cclaims.has(listener_id):
			cclaims.erase(listener_id)
			if cclaims.is_empty():
				cev["empty_since_ms"] = Time.get_ticks_msec()
	for fkey: Variant in _fixer.keys():
		var fev: Dictionary = _fixer[fkey] as Dictionary
		var fclaims: Dictionary = fev.get("claims", {}) as Dictionary
		fclaims.erase(listener_id)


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
## Steam: DT_ReactionEvents SawIncorrectObject Fixer row
## (extracted/json/AI/Data/DT_ReactionEvents.json)
static func open_fixer_event(door_key: String, now_ms: int) -> void:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		_fixer[door_key] = { "opened_ms": now_ms, "claims": {} }
	else:
		# A repeat announce is a new event: re-arm the window, keep the
		# existing claimants (re-claim by the same listener stays Fixer).
		ev["opened_ms"] = now_ms


## Steam: UTATAIReactionCoordinatorSubsystem::RegisterAIForActorTarget
## door-actor target (TAT.hpp:8079)
static func claim_fixer(door_key: String, listener_id: int, now_ms: int) -> String:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		ev = { "opened_ms": now_ms, "claims": {} }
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


## Port-only: erases synthetic downed-body event; retention is owner decision
static func release_body_event(event_id: int) -> void:
	_events.erase(event_id)
	_seen_events.erase(event_id)


## Port-only: expires port registries; downed-body retention is unverified
static func prune(now_ms: int) -> void:
	for id: Variant in _events.keys():
		var ev: Dictionary = _events[id] as Dictionary
		if str(ev.get("key", "")) == BODY_STIM_TAG:
			continue
		if now_ms - int(ev["opened_ms"]) > int(ev["grace_ms"]) + 1000:
			_events.erase(id)
	for sid: Variant in _seen_events.keys():
		var bev: Dictionary = _events.get(sid, {}) as Dictionary
		if not bev.is_empty() and str(bev.get("key", "")) == BODY_STIM_TAG:
			continue
		if now_ms > int(_seen_events[sid]):
			_seen_events.erase(sid)
	for key: Variant in _combat.keys():
		var ev: Dictionary = _combat[key] as Dictionary
		if not (ev.get("claims", {}) as Dictionary).is_empty():
			continue  # 06-06: never prune a combat event while claims are non-empty.
		# Claims empty → expire only on target-loss age (empty_since_ms; events
		# created already-empty stamp created-time) past grace + 1 s slack.
		var empty_since: int = int(ev.get("empty_since_ms", ev.get("opened_ms", 0)))
		if now_ms - empty_since > int(round(CHASER_GRACE_S * 1000.0)) + 1000:
			_combat.erase(key)
	for fkey: Variant in _fixer.keys():
		var fev: Dictionary = _fixer[fkey] as Dictionary
		if now_ms - int(fev["opened_ms"]) > int(round(FIXER_GRACE_S * 1000.0)) + 1000:
			_fixer.erase(fkey)


## Port-only: diagnostic counters/caps accessor for port registries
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
## Port-only: diagnostic investigator count on a port hearing event
static func claim_count(event_id: int) -> int:
	var ev: Dictionary = _events.get(event_id, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()


## Port-only: diagnostic chaser-claim count on a port combat event
static func combat_claim_count(target_key: String) -> int:
	var ev: Dictionary = _combat.get(target_key, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()


## Fixers currently registered on a door event (tests / diagnostics).
## Port-only: diagnostic fixer-claim count on a port door event
static func fixer_claim_count(door_key: String) -> int:
	var ev: Dictionary = _fixer.get(door_key, {}) as Dictionary
	if ev.is_empty():
		return 0
	return (ev["claims"] as Dictionary).size()
