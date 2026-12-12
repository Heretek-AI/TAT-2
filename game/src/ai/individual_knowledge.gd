extends RefCounted
## Per-owner individual-knowledge store (cycle6 REAP-AI).
##
## Shipped shape (OSEIndividualKnowledge.hpp, CXXHeaderDump):
##   * `FIndividualKnowledge` (:4) is Size 0x20 with NO fields in the dump --
##     the inner layout is opaque: NOT FOUND / STILL_UNVERIFIED (searched:
##     whole OSEIndividualKnowledge.hpp). No inner field is invented here.
##   * `UOSEIndividualKnowledgeComponent` (:22-27) holds
##     `TMap<TWeakObjectPtr<AActor>, FIndividualKnowledge> _knowledgeMap`
##     (0xA8, size 0x50) (:24) and `OnRemoveAfterTime(Actor, GameplayTag)`
##     (:26) -- native per-tag timed removal exists; its body/store shape
##     inside the 0x20 value is not evidenced.
##   * Blueprint function library (:12-20): UnSetIndividualKnowledgeForActor
##     (:15), SetIndividualKnowledge (:16), HasIndividualKnowledge (:17),
##     GetIndividualKnowledgeComponent (:18), ClearIndividualKnowledgeOfActor
##     (:19). Authored instances exist as StateTree tasks, e.g.
##     `TATState Tree Task Set Individual Knowledge` with
##     {ShouldAdd, Tag, TagShouldExpireIn: 0.0 | 15.0} (payload census,
##     dossier cycle6 reap-ai-re.md §b.5).
##   * The component pointer lives on the CONTROLLER, not the pawn:
##     `ATATAIController._individualKnowledgeComponent` (TAT.hpp:4398; class
##     at TAT.hpp:4391). (Distinct from `UTATKnowledgeComponent`
##     TAT.hpp:4394 / BP_TOWKnowledgeComponent.json -- a TAT-side component,
##     not this OSE store.)
##
## Port-only representation (the 0x20 value layout is NOT evidenced):
##   * Store = Dictionary[target_instance_id -> {target: Object,
##     tags: Dictionary[String tag -> float remove_at]}]. Godot has no
##     FGameplayTag native type, so a tag is a String (e.g.
##     "AI.Knowledge.Observed"). This is a representation seam only; no
##     shipped inner struct field is claimed.
##   * The shipped BFL takes the owner Actor because it looks the component
##     up; here one store instance IS one owner's store, so the owner
##     parameter collapses into the instance (arg order: target first).
##   * Clock seam: timed calls take explicit `now_s` (world seconds); there
##     is no hidden clock. A tag expires when `now_s >= remove_at` and is
##     pruned on has/set (the OnRemoveAfterTime semantics, :26).
##   * `expires_in_s <= 0.0` means no expiry (remove_at = INF). Port-only
##     interpretation: the authored TagShouldExpireIn values are 0.0 | 15.0,
##     which suggests 0 disables expiry, but the native body is
##     STILL_UNVERIFIED.
##   * Weak targets: entries keep the Object reference plus its instance
##     id; a freed/invalid target's tags are pruned on the next timed call.
##
## Shadow-only today: guard_bindings holds one store per guard and mutates()
## stays false; nothing here drives the hand FSM (#442).

## The owner this store belongs to (the shipped component's host actor).
## Steam: UOSEIndividualKnowledgeComponent owner _individualKnowledgeComponent
## (TAT.hpp:4398)
var owner: Object = null
## TMap<TWeakObjectPtr<AActor>, FIndividualKnowledge> _knowledgeMap shape,
## with the opaque 0x20 value represented Port-only as a tag->remove_at map
## (see header).
## Steam: _knowledgeMap (OSEIndividualKnowledge.hpp:24); FIndividualKnowledge
## opaque Size 0x20 (OSEIndividualKnowledge.hpp:4)
var _by_target: Dictionary = {}


## Port-only: binds this store to its owner actor; the shipped component is
## located by the BFL on the owner actor instead (OSEIndividualKnowledge.hpp:12-20).
func _init(p_owner: Object = null) -> void:
	owner = p_owner


## Steam: UOSEIndividualKnowledgeBlueprintFunctionLibrary SetIndividualKnowledge
## (OSEIndividualKnowledge.hpp:16). `expires_in_s` mirrors the authored
## TagShouldExpireIn task parameter (payload census, dossier §b.5).
func set_individual_knowledge(
	target: Object, tag: String, expires_in_s: float = 0.0, now_s: float = 0.0
) -> void:
	if target == null or not is_instance_valid(target) or tag == "":
		return
	var target_id: int = target.get_instance_id()
	_prune_target(target_id, now_s)
	if not _by_target.has(target_id):
		_by_target[target_id] = { "target": target, "tags": {} }
	var tags: Dictionary = _by_target[target_id]["tags"] as Dictionary
	tags[tag] = now_s + expires_in_s if expires_in_s > 0.0 else INF


## Steam: UOSEIndividualKnowledgeBlueprintFunctionLibrary HasIndividualKnowledge
## (OSEIndividualKnowledge.hpp:17)
func has_individual_knowledge(target: Object, tag: String, now_s: float = 0.0) -> bool:
	if target == null or not is_instance_valid(target) or tag == "":
		return false
	var target_id: int = target.get_instance_id()
	_prune_target(target_id, now_s)
	if not _by_target.has(target_id):
		return false
	return (_by_target[target_id]["tags"] as Dictionary).has(tag)


## Steam: UOSEIndividualKnowledgeBlueprintFunctionLibrary
## UnSetIndividualKnowledgeForActor (OSEIndividualKnowledge.hpp:15)
func unset_individual_knowledge_for_actor(target: Object, tag: String) -> void:
	if target == null or not is_instance_valid(target):
		return
	var target_id: int = target.get_instance_id()
	if not _by_target.has(target_id):
		return
	(_by_target[target_id]["tags"] as Dictionary).erase(tag)
	if (_by_target[target_id]["tags"] as Dictionary).is_empty():
		_by_target.erase(target_id)


## Steam: UOSEIndividualKnowledgeBlueprintFunctionLibrary
## ClearIndividualKnowledgeOfActor (OSEIndividualKnowledge.hpp:19)
func clear_individual_knowledge_of_actor(target: Object) -> void:
	if target == null or not is_instance_valid(target):
		return
	_by_target.erase(target.get_instance_id())


## Port-only: removes every expired tag (and dead-target rows) across the
## map; returns the number of tags removed. Per-tag timed removal is the
## shipped OnRemoveAfterTime contract (OSEIndividualKnowledge.hpp:26); the
## bulk-prune shape is a port helper over it.
## Steam: OnRemoveAfterTime (OSEIndividualKnowledge.hpp:26)
func prune_expired(now_s: float) -> int:
	var removed: int = 0
	for target_id_v: Variant in _by_target.keys().duplicate():
		removed += _prune_target(int(target_id_v), now_s)
	return removed


## Port-only: prunes one target row (dead target, or tags with
## now_s >= remove_at); drops the row when it empties. Returns tags removed.
## Steam: OnRemoveAfterTime (OSEIndividualKnowledge.hpp:26)
func _prune_target(target_id: int, now_s: float) -> int:
	if not _by_target.has(target_id):
		return 0
	var row: Dictionary = _by_target[target_id] as Dictionary
	var tgt: Variant = row.get("target", null)
	var tags: Dictionary = row.get("tags", {}) as Dictionary
	if tgt == null or not is_instance_valid(tgt):
		_by_target.erase(target_id)
		return tags.size()
	var removed: int = 0
	for tag_v: Variant in tags.keys().duplicate():
		if now_s >= float(tags[tag_v]):
			tags.erase(tag_v)
			removed += 1
	if tags.is_empty():
		_by_target.erase(target_id)
	return removed
