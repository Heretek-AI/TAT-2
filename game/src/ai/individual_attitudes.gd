extends RefCounted
## Per-owner individual-attitude store (cycle6 REAP-AI).
##
## Shipped shape (OSEIndividualAttitudes.hpp, CXXHeaderDump):
##   * `FIndividualAttitude` (:6-12): `_Target` weak actor ptr (0x0, size 0x8),
##     `_WorldTimeToRemoveAttitude` float (0x8), `_Attitude` enum byte (0xC);
##     size 0x10.
##   * `UOSEIndividualAttitudeComponent` (:22-26) holds
##     `TArray<FIndividualAttitude> _individualAttitudes` (0xC0, size 0x10).
##     The component pointer lives on the pawn: `ATATCharacterAIBase`
##     `_individualAttitudeComponent` (TAT.hpp:4708; class at TAT.hpp:4661).
##   * Blueprint function library (:28-35): `ShareAllIndividualAttitudesWithTarget`
##     (:31), `SetIndividualAttitude(..., shouldExpire, MaxAge)` (:32),
##     `GetIndividualAttitudeComponent` (:33), `ClearIndividualAttitude` (:34).
##   * Enums (OSEIndividualAttitudes_enums.hpp):
##     EOSEIndividualAttitude {Unknown=0, Hostile=1, Neutral=2, Friendly=3};
##     EOSEAttitudeCopyRules {Ignore=0, PreferLeastHostile=1, Overwrite=2,
##     PreferMostHostile=3}; EOSEExpirationTimeCopyRules {Ignore=0,
##     PreferLower=1, Overwrite=2, PreferGreater=3}.
##
## Port-only adaptations (documented, not claimed shipped):
##   * The shipped BFL takes SourceActor because it looks the component up;
##     here one store instance IS one owner's store (held by the owner-side
##     binding), so the source parameter collapses into the instance. The
##     BFL names/semantics are kept; argument order is (target, ...).
##   * No per-target getter exists in the BFL dump (only
##     GetIndividualAttitudeComponent, :33): `get_individual_attitude` is a
##     read over the evidenced `_individualAttitudes` array.
##   * Clock seam: every timed call takes explicit `now_s` (world seconds).
##     There is no hidden clock; the caller owns the time source. An entry
##     expires when `now_s >= remove_time`; non-expiring entries store INF.
##     Whether shipped non-expiring entries store 0 or INF is not evidenced
##     (no native body in the dump) -- STILL_UNVERIFIED, semantics here are
##     "never removed".
##   * Copy-rule conflict resolution has no native body in evidence:
##     PreferLeastHostile/PreferMostHostile compare attitude enum values
##     numerically over {Hostile=1, Neutral=2, Friendly=3} (least hostile =
##     greatest value, most hostile = smallest value); Unknown(0) is treated
##     as "no value" and never wins a preference. IGNORE keeps an existing
##     destination entry and still creates one where none exists. All of
##     this is a Port-only interpretation of the enum names.
##   * Weak targets: entries keep the Object reference plus its instance id;
##     a freed/invalid target is pruned on the next timed call. Godot has
##     no TWeakObjectPtr equivalent used here.
##
## Shadow-only today: guard_bindings holds one store per guard and mutates()
## stays false; nothing here drives the hand FSM (#442).

## Steam: EOSEIndividualAttitude Unknown (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_UNKNOWN: int = 0
## Steam: EOSEIndividualAttitude Hostile (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_HOSTILE: int = 1
## Steam: EOSEIndividualAttitude Neutral (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_NEUTRAL: int = 2
## Steam: EOSEIndividualAttitude Friendly (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_FRIENDLY: int = 3
## Steam: EOSEAttitudeCopyRules Ignore (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_COPY_IGNORE: int = 0
## Steam: EOSEAttitudeCopyRules PreferLeastHostile (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_COPY_PREFER_LEAST_HOSTILE: int = 1
## Steam: EOSEAttitudeCopyRules Overwrite (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_COPY_OVERWRITE: int = 2
## Steam: EOSEAttitudeCopyRules PreferMostHostile (OSEIndividualAttitudes_enums.hpp)
const ATTITUDE_COPY_PREFER_MOST_HOSTILE: int = 3
## Steam: EOSEExpirationTimeCopyRules Ignore (OSEIndividualAttitudes_enums.hpp)
const EXPIRY_COPY_IGNORE: int = 0
## Steam: EOSEExpirationTimeCopyRules PreferLower (OSEIndividualAttitudes_enums.hpp)
const EXPIRY_COPY_PREFER_LOWER: int = 1
## Steam: EOSEExpirationTimeCopyRules Overwrite (OSEIndividualAttitudes_enums.hpp)
const EXPIRY_COPY_OVERWRITE: int = 2
## Steam: EOSEExpirationTimeCopyRules PreferGreater (OSEIndividualAttitudes_enums.hpp)
const EXPIRY_COPY_PREFER_GREATER: int = 3

## The owner this store belongs to (the shipped component's host actor).
## Steam: UOSEIndividualAttitudeComponent owner _individualAttitudeComponent
## (TAT.hpp:4708)
var owner: Object = null
## FIndividualAttitude rows: {target: Object, target_id: int,
## attitude: int, remove_at: float} -- fields mirror OSEIndividualAttitudes.hpp:6-12.
## Steam: TArray<FIndividualAttitude> _individualAttitudes
## (OSEIndividualAttitudes.hpp:24)
var _entries: Array = []


## Port-only: binds this store to its owner actor; the shipped component is
## located by the BFL on the source actor instead (OSEIndividualAttitudes.hpp:28-35).
func _init(p_owner: Object = null) -> void:
	owner = p_owner


## Steam: UOSEIndividualAttitudesBlueprintFunctionLibrary SetIndividualAttitude
## (OSEIndividualAttitudes.hpp:32)
func set_individual_attitude(
	target: Object, attitude: int, should_expire: bool, max_age_s: float, now_s: float = 0.0
) -> void:
	if target == null or not is_instance_valid(target):
		return
	prune_expired(now_s)
	var target_id: int = target.get_instance_id()
	var remove_at: float = now_s + max_age_s if should_expire else INF
	var idx: int = _find_index(target_id)
	if idx >= 0:
		_entries[idx]["attitude"] = attitude
		_entries[idx]["remove_at"] = remove_at
		return
	_entries.append({
		"target": target,
		"target_id": target_id,
		"attitude": attitude,
		"remove_at": remove_at,
	})


## Port-only: per-target read over the evidenced _individualAttitudes array;
## the BFL dump exposes only GetIndividualAttitudeComponent
## (OSEIndividualAttitudes.hpp:33), no per-target getter.
## Steam: TArray<FIndividualAttitude> _individualAttitudes (OSEIndividualAttitudes.hpp:24)
func get_individual_attitude(target: Object, now_s: float = 0.0) -> int:
	if target == null or not is_instance_valid(target):
		return ATTITUDE_UNKNOWN
	prune_expired(now_s)
	var idx: int = _find_index(target.get_instance_id())
	if idx < 0:
		return ATTITUDE_UNKNOWN
	return int(_entries[idx]["attitude"])


## Steam: UOSEIndividualAttitudesBlueprintFunctionLibrary ClearIndividualAttitude
## (OSEIndividualAttitudes.hpp:34)
func clear_individual_attitude(target: Object) -> void:
	if target == null or not is_instance_valid(target):
		return
	var idx: int = _find_index(target.get_instance_id())
	if idx >= 0:
		_entries.remove_at(idx)


## Steam: UOSEIndividualAttitudesBlueprintFunctionLibrary
## ShareAllIndividualAttitudesWithTarget (OSEIndividualAttitudes.hpp:31).
## `other` is the destination owner's store (instance of this class).
## Port-only: copy-rule conflict resolution (see header); no native body
## is evidenced in the dump.
func share_all_individual_attitudes_with_target(
	other: Variant, attitude_copy_rule: int, expiry_copy_rule: int, now_s: float = 0.0
) -> void:
	if other == null or not is_instance_valid(other):
		return
	prune_expired(now_s)
	other.prune_expired(now_s)
	for entry_v: Variant in _entries.duplicate():
		var entry: Dictionary = entry_v as Dictionary
		other._merge_shared_entry(entry, attitude_copy_rule, expiry_copy_rule)


## Port-only: removes entries whose remove time has passed (now_s >=
## remove_at; see header clock seam) and entries whose weak target died.
## Steam: _WorldTimeToRemoveAttitude (OSEIndividualAttitudes.hpp:9)
func prune_expired(now_s: float) -> int:
	var removed: int = 0
	var kept: Array = []
	for entry_v: Variant in _entries:
		var entry: Dictionary = entry_v as Dictionary
		var tgt: Variant = entry.get("target", null)
		if tgt == null or not is_instance_valid(tgt) or now_s >= float(entry.get("remove_at", INF)):
			removed += 1
			continue
		kept.append(entry)
	_entries = kept
	return removed


## Port-only: linear index lookup by target instance id over the evidenced
## TArray<FIndividualAttitude> (OSEIndividualAttitudes.hpp:24).
func _find_index(target_id: int) -> int:
	for i: int in range(_entries.size()):
		if int(_entries[i]["target_id"]) == target_id:
			return i
	return -1


## Port-only: merges one shared entry into this store under the copy rules;
## conflict semantics are the documented Port-only interpretation in the
## header (no native body evidenced).
## Steam: ShareAllIndividualAttitudesWithTarget (OSEIndividualAttitudes.hpp:31)
func _merge_shared_entry(
	src: Dictionary, attitude_copy_rule: int, expiry_copy_rule: int
) -> void:
	var src_attitude: int = int(src.get("attitude", ATTITUDE_UNKNOWN))
	var src_remove_at: float = float(src.get("remove_at", INF))
	var idx: int = _find_index(int(src.get("target_id", 0)))
	if idx < 0:
		_entries.append(src.duplicate())
		return
	var dst_attitude: int = int(_entries[idx]["attitude"])
	var dst_remove_at: float = float(_entries[idx]["remove_at"])
	_entries[idx]["attitude"] = _merge_attitude(dst_attitude, src_attitude, attitude_copy_rule)
	_entries[idx]["remove_at"] = _merge_expiry(dst_remove_at, src_remove_at, expiry_copy_rule)


## Port-only: numeric PreferLeast/MostHostile merge over
## EOSEIndividualAttitude values; Unknown(0) never wins (see header).
## Steam: EOSEAttitudeCopyRules (OSEIndividualAttitudes_enums.hpp)
static func _merge_attitude(dst: int, src: int, rule: int) -> int:
	var out: int = dst
	if rule == ATTITUDE_COPY_OVERWRITE:
		out = src
	elif rule == ATTITUDE_COPY_PREFER_MOST_HOSTILE:
		if dst == ATTITUDE_UNKNOWN:
			out = src
		elif src != ATTITUDE_UNKNOWN:
			out = mini(dst, src)
	elif rule == ATTITUDE_COPY_PREFER_LEAST_HOSTILE:
		if dst == ATTITUDE_UNKNOWN:
			out = src
		elif src != ATTITUDE_UNKNOWN:
			out = maxi(dst, src)
	return out


## Port-only: expiry merge under EOSEExpirationTimeCopyRules values; no
## native body evidenced.
## Steam: EOSEExpirationTimeCopyRules (OSEIndividualAttitudes_enums.hpp)
static func _merge_expiry(dst: float, src: float, rule: int) -> float:
	match rule:
		EXPIRY_COPY_OVERWRITE:
			return src
		EXPIRY_COPY_PREFER_LOWER:
			return minf(dst, src)
		EXPIRY_COPY_PREFER_GREATER:
			return maxf(dst, src)
	return dst
