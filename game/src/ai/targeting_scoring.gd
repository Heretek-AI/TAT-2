extends RefCounted
## Targeting consideration scoring consumer (T02-06) -- skeleton.
##
## ## Steam: TATStateTreeTargetingConsiderationsAsset DA_TargetingConsideration_* Considerations[]
## (extracted/json/AI/StateTrees/Targeting/)
##
## Registry: `res://data/generated/gameplay/guard_behavior.json`
## `targeting_considerations` (len=9, produced by `tools/parse_state_tree.py`
## from `extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_*.json`).
## All 9 DAs are live in shipped trees (ST_Guard 7 / ST_Civilian 4 /
## ST_ClueGiving 1, union = 9; team02.md T02-06) -- DELETE is refused. The
## port previously had zero scoring: `game/src` grep Targeting = 0 outside
## this wave's bindings notes.
##
## What this skeleton does, and its exact limits:
##   * `score(da_name, facts)` evaluates each enabled authored consideration
##     whose input kind is mapped below, applying its authored response curve
##     (RC_BoolIsTrue / RC_BoolIsFalse on the 0..1 bool score).
##   * `matches` is true only when EVERY enabled consideration resolved and
##     passed (score >= 0.5). Any unresolved input makes `matches` false and
##     is listed in `unresolved` -- never silently true. This is the closer
##     shape: feed facts from knowledge/perception and the registry answers.
##   * Facts keys (all optional; missing = unresolved unless noted):
##       distance_cm (float), target_tags (Array[String]),
##       visible (bool)           -> MatchesVisibility
##       trait_ok (bool)          -> HasTrait
##       attitude_ok (bool)       -> IsAttitude (input = attitude matches)
##       alertness_ok (bool)      -> AlertnessMatches
##       accessible_zone (bool)   -> IsInAccessibleZone
##       has_path (bool)          -> HasPathToTarget
##       slot_available (bool)    -> SmartObjectHasSlotAvailable
##       clue_interactable (bool) -> IsClueInteractableByTarget
##       line_of_sight (bool)     -> LineTraceToTarget
##       detection_ok (bool)      -> DetectionMatches
##       knowledge_ok (bool)      -> HasIndividualKnowledgeOfTarget
##       is_current_target (bool) -> IgnoreIfCurrentTarget evaluation
##   * TagQuery inputs are evaluated from the authored TagQuery stream
##     (opcode 1=ANY, 2=ALL, 3=NONE over TagDictionary, token stream
##     [0,1,op,idx...,0]) against `target_tags` only when the DA's input
##     carries a TagDictionary; CheckUtilityTargetingGroup with no
##     TagDictionary in facts stays unresolved (targeting-group membership
##     is not tracked -- STILL_UNVERIFIED, needs the group registry).
##   * EvaluationCondition IgnoreIfCurrentTarget skips evaluation (passes)
##     when facts.is_current_target is true; otherwise it resolves normally.
##   * Distances are authored cm (MaxDistance in the input properties).
##
## This module does NOT mutate anything and is not yet fed by the shadow
## bindings at tree level (guard_bindings.targeting_score delegates here;
## Add/Track Targeting Groups remain vacuous because observe() supplies no
## facts -- that is the ST-cutover closer, out of scope this wave).

## Steam: TATStateTreeTargetingConsiderationsAsset targeting_considerations
## (tools/parse_state_tree.py sweep; game/data/generated/gameplay/guard_behavior.json)
const PAYLOAD_PATH := "res://data/generated/gameplay/guard_behavior.json"
const OP_ANY := 1
const OP_ALL := 2
const OP_NONE := 3

var _registry: Dictionary = {}
var _loaded: bool = false


## Steam: TATStateTreeTargetingConsiderationsAsset DA_TargetingConsideration_*
## (extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_Guard.json)
func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_registry.clear()
	if not FileAccess.file_exists(PAYLOAD_PATH):
		return
	var f := FileAccess.open(PAYLOAD_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	var payload: Dictionary = parsed as Dictionary
	var rows: Array = payload.get("targeting_considerations", []) as Array
	for row_v: Variant in rows:
		if row_v is Dictionary:
			var row: Dictionary = row_v as Dictionary
			var nm: String = str(row.get("name", ""))
			if nm != "":
				_registry[nm] = row


## Registry keys, e.g. DA_TargetingConsideration_Guard (9 shipped).
## Steam: DA_TargetingConsideration_* registry keys (9 shipped)
## (extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_Guard.json)
func names() -> Array:
	ensure_loaded()
	var out: Array = _registry.keys()
	out.sort()
	return out


## Port-only: port registry-size accessor over generated targeting payload.
func size() -> int:
	return names().size()


## Steam: DA_TargetingConsideration_* registry membership
## (extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_Guard.json)
func has_da(da_name: String) -> bool:
	ensure_loaded()
	return _registry.has(da_name)


## Authored row for one DA ({} when absent).
## Steam: DA_TargetingConsideration_<name> authored row
## (extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_Guard.json)
func consideration(da_name: String) -> Dictionary:
	ensure_loaded()
	return _registry.get(da_name, {}) as Dictionary


## RC_BoolIsTrue: 0->~0, 1->~1. RC_BoolIsFalse is its inverse. Unknown
## curves are unresolved rather than guessed.
## Steam: ResponseCurve RC_BoolIsTrue/RC_BoolIsFalse FloatCurve
## (extracted/json/AI/Utility/ResponseCurves/)
static func response(curve_name: String, value: bool) -> float:
	if curve_name == "RC_BoolIsTrue":
		return 0.99999994 if value else 3.975034e-08
	if curve_name == "RC_BoolIsFalse":
		return 2.625325e-08 if value else 0.99999994
	return -1.0


## Steam: TATStateTreeTargetingConsiderationInput_* TagQuery QueryTokenStream
## (extracted/json/AI/StateTrees/Targeting/)
static func tag_query_matches(query: Dictionary, target_tags: Array) -> bool:
	var dict_arr: Array = []
	var td: Variant = query.get("TagDictionary", null)
	if td is Array:
		dict_arr = td as Array
	var tags: Array[String] = []
	for e: Variant in dict_arr:
		if e is Dictionary:
			tags.append(str((e as Dictionary).get("TagName", "")))
	var stream: Array = query.get("QueryTokenStream", []) as Array
	if stream.size() < 4 or tags.is_empty():
		return false
	var op: int = int(stream[2])
	var hits: Array[bool] = []
	for i: int in range(tags.size()):
		hits.append(target_tags.has(tags[i]))
	match op:
		OP_ANY:
			for h: bool in hits:
				if h:
					return true
			return false
		OP_ALL:
			for h: bool in hits:
				if not h:
					return false
			return true
		OP_NONE:
			for h: bool in hits:
				if h:
					return false
			return true
	return false


## Score one DA against `facts`. Returns
## {da, score, matches, unresolved: [input], per_consideration: [...]}.
## Steam: TATStateTreeTargetingConsiderationsAsset Considerations[]
## (extracted/json/AI/StateTrees/Targeting/DA_TargetingConsideration_<name>.json)
func score(da_name: String, facts: Dictionary) -> Dictionary:
	ensure_loaded()
	var out: Dictionary = {
		"da": da_name,
		"score": 0.0,
		"matches": false,
		"unresolved": [],
		"per_consideration": [],
	}
	if not _registry.has(da_name):
		(out["unresolved"] as Array).append(da_name)
		return out
	var row: Dictionary = _registry[da_name] as Dictionary
	var inputs_by_name: Dictionary = {}
	for inp_v: Variant in (row.get("inputs", []) as Array):
		if inp_v is Dictionary:
			var inp: Dictionary = inp_v as Dictionary
			inputs_by_name[str(inp.get("name", ""))] = inp
	var target_tags: Array = facts.get("target_tags", []) as Array
	var score_min: float = 1.0
	var any_enabled: bool = false
	var unresolved: Array = []
	var per: Array = []
	for cons_v: Variant in (row.get("considerations", []) as Array):
		if not (cons_v is Dictionary):
			continue
		var cons: Dictionary = cons_v as Dictionary
		if not bool(cons.get("enabled", false)):
			continue
		any_enabled = true
		var curve_name: String = str(cons.get("response_curve", ""))
		var input_ref: String = str(cons.get("input_name", ""))
		var short_name: String = input_ref
		var colon: int = input_ref.rfind(":")
		if colon >= 0:
			short_name = input_ref.substr(colon + 1)
		var inp: Dictionary = inputs_by_name.get(short_name, {}) as Dictionary
		# Producer emits class="" for these inputs (parse_state_tree sweep);
		# the authored kind lives in the input name
		# (TATStateTreeTargetingConsiderationInput_<Kind>_<n>).
		var kind: String = str(inp.get("class", ""))
		if kind == "":
			kind = short_name
		var props: Dictionary = inp.get("properties", {}) as Dictionary
		var entry: Dictionary = {
			"input": short_name,
			"kind": kind,
			"curve": curve_name,
			"resolved": false,
			"score": -1.0,
		}
		if str(cons.get("evaluation_condition", "")).find("IgnoreIfCurrentTarget") >= 0 \
				and bool(facts.get("is_current_target", false)):
			entry["resolved"] = true
			entry["score"] = 1.0
			entry["skipped"] = true
			per.append(entry)
			continue
		var resolved: bool = false
		var input_value: bool = false
		if kind.find("Distance") >= 0 and facts.has("distance_cm"):
			input_value = float(facts["distance_cm"]) <= float(props.get("MaxDistance", 0.0))
			resolved = true
		elif kind.find("MatchesTagQuery") >= 0:
			var q: Dictionary = props.get("TagQuery", {}) as Dictionary
			input_value = tag_query_matches(q, target_tags)
			resolved = true
		elif kind.find("MatchesVisibility") >= 0 and facts.has("visible"):
			input_value = bool(facts["visible"])
			resolved = true
		elif kind.find("HasTrait") >= 0 and facts.has("trait_ok"):
			input_value = bool(facts["trait_ok"])
			resolved = true
		elif kind.find("IsAttitude") >= 0 and facts.has("attitude_ok"):
			input_value = bool(facts["attitude_ok"])
			resolved = true
		elif kind.find("AlertnessMatches") >= 0 and facts.has("alertness_ok"):
			input_value = bool(facts["alertness_ok"])
			resolved = true
		elif kind.find("AccessibleZone") >= 0 and facts.has("accessible_zone"):
			input_value = bool(facts["accessible_zone"])
			resolved = true
		elif kind.find("HasPathToTarget") >= 0 and facts.has("has_path"):
			input_value = bool(facts["has_path"])
			resolved = true
		elif kind.find("SmartObjectHasSlotAvailable") >= 0 and facts.has("slot_available"):
			input_value = bool(facts["slot_available"])
			resolved = true
		elif kind.find("IsClueInteractableByTarget") >= 0 and facts.has("clue_interactable"):
			input_value = bool(facts["clue_interactable"])
			resolved = true
		elif kind.find("LineTraceToTarget") >= 0 and facts.has("line_of_sight"):
			input_value = bool(facts["line_of_sight"])
			resolved = true
		elif kind.find("DetectionMatches") >= 0 and facts.has("detection_ok"):
			input_value = bool(facts["detection_ok"])
			resolved = true
		elif kind.find("HasIndividualKnowledgeOfTarget") >= 0 and facts.has("knowledge_ok"):
			input_value = bool(facts["knowledge_ok"])
			resolved = true
		elif kind.find("CheckUtilityTargetingGroup") >= 0 and props.has("TagQuery") \
				and facts.has("target_tags"):
			input_value = tag_query_matches(props["TagQuery"] as Dictionary, target_tags)
			resolved = true
		if resolved:
			var r: float = response(curve_name, input_value)
			if r < 0.0:
				unresolved.append(short_name)
			else:
				entry["resolved"] = true
				entry["score"] = r
				entry["input_value"] = input_value
				score_min = minf(score_min, r)
		else:
			unresolved.append(short_name)
		per.append(entry)
	out["score"] = score_min if any_enabled else 0.0
	out["unresolved"] = unresolved
	out["per_consideration"] = per
	out["matches"] = any_enabled and unresolved.is_empty() and score_min >= 0.5
	return out
