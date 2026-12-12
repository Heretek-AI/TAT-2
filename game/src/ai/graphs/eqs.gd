extends RefCounted
## Authored EQS runtime for the 11 shipped `EnvQuery` assets (dump2
## `tat2.dump2.ai_graphs/1`, wired by `tools/parse_ai_graphs.py` ->
## `game/data/generated/ai/ai_graphs.json`).
##
## Each query evaluates exactly as authored in the dump: one
## `EnvQueryOption`, its generator, then its tests in authored order.
## Filters cull candidates; score tests rank the survivors (ties keep the
## earliest candidate, matching UE's first-best retention when no score
## test separates items). Authored parameters are spent verbatim, in
## metres (the dump authors centimetres; conversion is /100 and nothing
## else). Scoring rules, all dump-proven or counted UNRESOLVED:
##
## * A score is computed only when the dump authors a `ScoringEquation`
##   AND a normalisation span (`FloatValueMax`, or `ReferenceValue`).
##   `FloatValueMin` defaults to the UE native 0.0 where the equation
##   needs a span floor; `ScoringFactor` defaults to the UE native 1.0.
##   `ReferenceValue` normalisation follows the Epic-documented meaning:
##   the candidate farthest from the reference scores 0, linearly between.
## * A score test without dump-proven params (equation or span) is
##   UNRESOLVED: counted, named in the result, and excluded from the
##   ranking. Its weight is never invented. `EnvQueryTest_Trace` as a
##   score test and `EnvQueryTest_Dot` without an authored equation are
##   UNRESOLVED on the same rule (closers in the reason strings).
## * Filters need only their authored bounds / match value: absent
##   `TestPurpose` is the UE default Filter; absent `FilterType` derives
##   from which bounds are authored (both -> Range, max -> Maximum,
##   min -> Minimum). `EnvQueryTest_GameplayTags` carries a struct
##   TagQuery the producer does not flatten to scalars, so it is
##   UNRESOLVED (closer: producer decode of the TagQuery property).
## * `EnvQueryTest_Trace` (Filter) passes iff the fixture's
##   trace-blocked flag equals the authored `BoolValue` -- the UE
##   "expected value for Match filters" reading: authored `false` keeps
##   candidates whose trace to the context is NOT blocked.
##
## Generators: the fixture world supplies candidate points, so generator
## classes that produce points in-shipped are "fixture-satisfied"
## (`SimpleGrid`, `Donut`, `CurrentLocation`, `Composite` of those).
## Generators whose production logic lives in undecoded bodies
## (`ActorKnowledge`, `SmartObjects*`, `ContextualLocations`,
## `AIDependentDonut`, `ConditionalRoleAISet`) are UNRESOLVED-counted:
## evaluation proceeds on the fixture candidates and the query can never
## report `resolved`. Any authored generator/test class outside the
## implemented set is a counted STILL_UNVERIFIED stub (closer: Ghidra /
## body decode) that neither filters nor scores.
##
## Fixture world contract (all arrays parallel to `candidates`):
##   candidates: Array[Vector3]        querier: Vector3
##   target_actor: Vector3             target_location: Vector3
##   reaction_target: Vector3 (optional; defaults to target_actor)
##   trace_blocked: Array[bool]        path_length_m: Array[float]
##   path_exists: Array[bool] (optional; defaults to path_length present)
##   on_nav: Array[bool]
## A test whose fixture array is absent is UNRESOLVED for that evaluation.

const STATUS_RESOLVED := "resolved"
const STATUS_PARTIAL := "partial"
const STATUS_UNRESOLVED := "unresolved"
const STATUS_NO_CANDIDATE := "no_candidate"
const STATUS_UNKNOWN_QUERY := "unknown_query"
const STATUS_STILL_UNVERIFIED := "still_unverified"
# Generator classes whose point production a fixture can satisfy.
const _GENERATOR_FIXTURE_OK := [
	"EnvQueryGenerator_SimpleGrid",
	"EnvQueryGenerator_Donut",
	"EnvQueryGenerator_CurrentLocation",
]
const _GENERATOR_UNRESOLVED_PREFIXES := [
	"EnvQueryGenerator_ActorKnowledge",
	"EnvQueryGenerator_SmartObjects",
	"TATEnvQueryGenerator_ContextualLocations",
	"TATEnvQueryGenerator_AIDependentDonut",
	"EnvQueryGenerator_ConditionalRoleAISet",
]

var _queries: Dictionary = {}  # query_name -> generated query definition
var unresolved_count: int = 0
var unverified_count: int = 0
var unknown_query_count: int = 0


## Builds from the generated `env_queries` map (path -> query definition).
## Steam: EnvQuery assets EQS_* (11 shipped) loaded from generated env_queries
## (extracted/json/AI/EQS/EnvironmentQuery/)
func setup(env_queries: Dictionary) -> void:
	_queries.clear()
	for rel in env_queries.keys():
		var query: Dictionary = env_queries[rel] as Dictionary
		var qname: String = str(query.get("query_name", ""))
		if qname != "":
			_queries[qname] = query


## Port-only: port-local unresolved/unverified/unknown-query diagnostic
## counters; shipped EQS_* assets author queries/tests only.
func reset_counters() -> void:
	unresolved_count = 0
	unverified_count = 0
	unknown_query_count = 0


## Evaluates one authored query against a fixture world. Returns:
## `{status, best_index, best_point, best_score, scores, unresolved,
##   unverified, option}` -- `scores[i]` is -1.0 for filtered-out
## candidates; `unresolved`/`unverified` name every element that was not
## dump-proven (with its closer), oldest first.
## Steam: EnvQuery option/test evaluation over EQS_* shipped queries
## (extracted/json/AI/EQS/EnvironmentQuery/)
func evaluate(query_name: String, world: Dictionary) -> Dictionary:
	var result := {
		"status": STATUS_UNKNOWN_QUERY,
		"best_index": -1,
		"best_point": Vector3.ZERO,
		"best_score": 0.0,
		"scores": [],
		"unresolved": [],
		"unverified": [],
		"option": "",
		"query": query_name,
	}
	if not _queries.has(query_name):
		unknown_query_count += 1
		push_warning("eqs.gd: unknown EnvQuery '%s'" % query_name)
		return result
	var candidates: Array = world.get("candidates", []) as Array
	var reasons: Array = []  # [kind, text] pairs, kind in unresolved/unverified
	var option: Dictionary = _first_winning_option(
		_queries[query_name] as Dictionary, world, candidates, reasons
	)
	result["unresolved"] = _texts_of(reasons, "unresolved")
	result["unverified"] = _texts_of(reasons, "unverified")
	unresolved_count += result["unresolved"].size()
	unverified_count += result["unverified"].size()
	if not option.is_empty():
		result["option"] = str(option.get("name", ""))
		result["scores"] = option.get("scores", [])
		result["best_index"] = int(option.get("best_index", -1))
		result["best_score"] = float(option.get("best_score", 0.0))
		if result["best_index"] >= 0:
			result["best_point"] = candidates[result["best_index"]]
	if int(result["best_index"]) >= 0:
		result["status"] = (
			STATUS_RESOLVED if reasons.is_empty() else STATUS_PARTIAL
		)
	elif not result["unverified"].is_empty():
		result["status"] = STATUS_STILL_UNVERIFIED
	elif not result["unresolved"].is_empty():
		result["status"] = STATUS_UNRESOLVED
	else:
		result["status"] = STATUS_NO_CANDIDATE
	return result


## Steam: EQS_* EnvQuery Options[] first winning option selection
## (extracted/json/AI/EQS/EnvironmentQuery/)
func _first_winning_option(
	query: Dictionary, world: Dictionary, candidates: Array, reasons: Array
) -> Dictionary:
	for opt in query.get("options", []):
		if not (opt is Dictionary):
			continue
		var scored: Dictionary = _evaluate_option(opt, world, candidates, reasons)
		if int(scored.get("best_index", -1)) >= 0:
			return scored
	return {}


## Steam: EQS_* EnvQueryOption generator + tests in authored order
## (extracted/json/AI/EQS/EnvironmentQuery/)
func _evaluate_option(
	option: Dictionary, world: Dictionary, candidates: Array, reasons: Array
) -> Dictionary:
	_classify_generator(option.get("generator", {}) as Dictionary, reasons)
	var alive: Array[bool] = []
	for _i in candidates.size():
		alive.append(true)
	var scores: Array[float] = []
	for _i in candidates.size():
		scores.append(0.0)
	for test in option.get("tests", []):
		if not (test is Dictionary):
			continue
		_run_test(test, world, candidates, alive, scores, reasons)
	var best_index: int = -1
	var best_score: float = 0.0
	for i in candidates.size():
		if not alive[i]:
			scores[i] = -1.0
			continue
		if best_index < 0 or scores[i] > best_score:
			best_index = i
			best_score = scores[i]
	return { "best_index": best_index, "best_score": best_score, "scores": scores }


## Steam: EQS_* EnvQueryGenerator_* classes (fixture-ok vs unresolved)
## (extracted/json/AI/EQS/EnvironmentQuery/)
func _classify_generator(generator: Dictionary, reasons: Array) -> void:
	if generator.is_empty():
		return
	var gen_class: String = str(generator.get("class", ""))
	var subjects: Array = [gen_class]
	subjects.append_array(generator.get("sub_generators", []) as Array)
	for subject in subjects:
		var cls: String = str(subject)
		if _GENERATOR_FIXTURE_OK.has(cls) or cls == "EnvQueryGenerator_Composite":
			continue
		var unresolved_prefix: bool = false
		for prefix_v in _GENERATOR_UNRESOLVED_PREFIXES:
			if cls.begins_with(str(prefix_v)):
				unresolved_prefix = true
				break
		if unresolved_prefix:
			_add_reason(
				reasons,
				"unresolved",
				"generator '%s' production not decoded; fixture candidates "
				% cls
				+ "spent instead (closer: Ghidra/body decode of the generator)",
			)
		else:
			_add_reason(
				reasons,
				"unverified",
				"STILL_UNVERIFIED generator class '%s' "
				% cls
				+ "(closer: Ghidra/body decode of the generator)",
			)


## Steam: EQS_* EnvQueryTest_* dispatch in authored test order
## (extracted/json/AI/EQS/EnvironmentQuery/)
func _run_test(
	test: Dictionary,
	world: Dictionary,
	candidates: Array,
	alive: Array[bool],
	scores: Array[float],
	reasons: Array,
) -> void:
	var cls: String = str(test.get("class", ""))
	var params: Dictionary = test.get("params", {}) as Dictionary
	var context: Dictionary = test.get("context", {}) as Dictionary
	match cls:
		"EnvQueryTest_Distance":
			_test_distance(params, context, world, candidates, alive, scores, reasons, cls)
		"EnvQueryTest_Pathfinding", "TATEnvQueryTest_AIDependentPathfinding":
			_test_pathfinding(params, world, candidates, alive, scores, reasons, cls)
		"EnvQueryTest_Trace":
			_test_trace(params, world, candidates, alive, scores, reasons)
		"EnvQueryTest_Project":
			_test_project(world, candidates, alive, reasons)
		"EnvQueryTest_Dot":
			_add_reason(
				reasons,
				"unresolved",
				"EnvQueryTest_Dot has no authored ScoringEquation in the dump; "
				+ "score not computed (closer: decode EnvQueryTest_Dot scoring body)",
			)
		"EnvQueryTest_GameplayTags":
			_add_reason(
				reasons,
				"unresolved",
				"EnvQueryTest_GameplayTags TagQuery is a struct property the "
				+ "producer does not flatten; filter not applied (closer: "
				+ "producer decode of the GameplayTagQuery property)",
			)
		_:
			_add_reason(
				reasons,
				"unverified",
				"STILL_UNVERIFIED test class '%s' neither filters nor scores "
				% cls
				+ "(closer: Ghidra/body decode of the authored test node)",
			)


## Steam: EnvQueryTest_Distance FloatValueMin/Max filter+score
## (extracted/json/AI/EQS/EnvironmentQuery/EQS_FindNavigableLocationNearQuerier.json)
func _test_distance(
	params: Dictionary,
	context: Dictionary,
	world: Dictionary,
	candidates: Array,
	alive: Array[bool],
	scores: Array[float],
	reasons: Array,
	test_class: String,
) -> void:
	var anchor: Variant = _anchor_for(context.get("DistanceTo", ""), world)
	if anchor == null:
		_add_reason(
			reasons,
			"unresolved",
			"%s anchor '%s' missing from fixture world; test skipped"
			% [test_class, str(context.get("DistanceTo", "querier"))],
		)
		return
	var values: Array[float] = []
	for point in candidates:
		values.append((point as Vector3).distance_to(anchor))
	var purpose: String = _purpose_of(params)
	var has_min: bool = params.has("FloatValueMin")
	var has_max: bool = params.has("FloatValueMax")
	var lo_m: float = float(params.get("FloatValueMin", 0.0)) / 100.0
	var hi_m: float = (
		float(params["FloatValueMax"]) / 100.0 if has_max else INF
	)
	if purpose in ["Filter", "FilterAndScore"]:
		var ftype: String = _filter_type_of(params, has_min, has_max)
		for i in candidates.size():
			if not alive[i]:
				continue
			if not _in_filter(values[i], ftype, lo_m, hi_m):
				alive[i] = false
	if purpose in ["Score", "FilterAndScore"]:
		_add_numeric_score(
			params, values, alive, scores, reasons, test_class, "Distance"
		)


## Steam: EnvQueryTest_Pathfinding/TATEnvQueryTest_AIDependentPathfinding
## (extracted/json/AI/EQS/EnvironmentQuery/EQS_FindInitialInvestigationLocation.json)
func _test_pathfinding(
	params: Dictionary,
	world: Dictionary,
	candidates: Array,
	alive: Array[bool],
	scores: Array[float],
	reasons: Array,
	test_class: String,
) -> void:
	var lengths: Array = world.get("path_length_m", []) as Array
	if lengths.size() < candidates.size():
		_add_reason(
			reasons,
			"unresolved",
			"%s needs fixture path_length_m for %d candidates; test skipped"
			% [test_class, candidates.size()],
		)
		return
	var exists: Array = world.get("path_exists", []) as Array
	var values: Array[float] = []
	for i in candidates.size():
		values.append(float(lengths[i]) if lengths[i] != null else INF)
	var purpose: String = _purpose_of(params)
	var has_min: bool = params.has("FloatValueMin")
	var has_max: bool = params.has("FloatValueMax")
	var lo_m: float = float(params.get("FloatValueMin", 0.0)) / 100.0
	var hi_m: float = float(params["FloatValueMax"]) / 100.0 if has_max else INF
	if purpose in ["Filter", "FilterAndScore"]:
		var ftype: String = _filter_type_of(params, has_min, has_max)
		for i in candidates.size():
			if not alive[i]:
				continue
			if i < exists.size() and not bool(exists[i]):
				alive[i] = false
			elif not _in_filter(values[i], ftype, lo_m, hi_m):
				alive[i] = false
	if purpose in ["Score", "FilterAndScore"]:
		_add_numeric_score(
			params, values, alive, scores, reasons, test_class, "Pathfinding"
		)


## Steam: EnvQueryTest_Trace BoolValue match filter
## (extracted/json/AI/EQS/EnvironmentQuery/EQS_FindRangedAttackLocation.json)
func _test_trace(
	params: Dictionary,
	world: Dictionary,
	candidates: Array,
	alive: Array[bool],
	scores: Array[float],
	reasons: Array,
) -> void:
	var purpose: String = _purpose_of(params)
	if purpose == "Score":
		_add_reason(
			reasons,
			"unresolved",
			"EnvQueryTest_Trace as Score (ScoringFactor %s) has no "
			% str(params.get("ScoringFactor", "?"))
			+ "dump-proven scoring body; score not computed (closer: "
			+ "decode EnvQueryTest_Trace score path via Ghidra)",
		)
		return
	var blocked: Array = world.get("trace_blocked", []) as Array
	if blocked.size() < candidates.size():
		_add_reason(
			reasons,
			"unresolved",
			"EnvQueryTest_Trace needs fixture trace_blocked for %d candidates; "
			% candidates.size()
			+ "test skipped",
		)
		return
	if not params.has("BoolValue"):
		_add_reason(
			reasons,
			"unresolved",
			"EnvQueryTest_Trace authors no BoolValue in the dump; filter "
			+ "not applied (closer: raw-entry decode)",
		)
		return
	var expected: bool = bool(params["BoolValue"])
	for i in candidates.size():
		if alive[i] and bool(blocked[i]) != expected:
			alive[i] = false


## Steam: EnvQueryTest_Project on-nav filter (OffNavLinkSearchPosition)
## (extracted/json/AI/EQS/EnvironmentQuery/EQS_OffNavLinkSearchPosition.json)
func _test_project(
	world: Dictionary,
	candidates: Array,
	alive: Array[bool],
	reasons: Array,
) -> void:
	var on_nav: Array = world.get("on_nav", []) as Array
	if on_nav.size() < candidates.size():
		_add_reason(
			reasons,
			"unresolved",
			"EnvQueryTest_Project needs fixture on_nav for %d candidates; "
			% candidates.size()
			+ "test skipped",
		)
		return
	for i in candidates.size():
		if alive[i] and not bool(on_nav[i]):
			alive[i] = false


## Applies an authored scoring equation to `values` for surviving
## candidates. UNRESOLVED (counted, no weight invented) unless the dump
## authors both an equation and a span (or a ReferenceValue).
## Steam: EQS_* ScoringEquation/ScoringFactor/span score tests
## (extracted/json/AI/EQS/EnvironmentQuery/)
func _add_numeric_score(
	params: Dictionary,
	values: Array[float],
	alive: Array[bool],
	scores: Array[float],
	reasons: Array,
	test_class: String,
	label: String,
) -> void:
	var equation: String = str(params.get("ScoringEquation", ""))
	var has_ref: bool = params.has("ReferenceValue")
	var has_max: bool = params.has("FloatValueMax")
	if equation == "" or (not has_ref and not has_max):
		_add_reason(
			reasons,
			"unresolved",
			"%s %s score not dump-proven (equation='%s', span authored=%s); "
			% [test_class, label, equation, str(has_ref or has_max)]
			+ "score not computed, no weight invented (closer: decode the "
			+ "test's scoring params / ClampMinType-ClampMaxType via Ghidra)",
		)
		return
	var factor: float = float(params.get("ScoringFactor", 1.0))
	if has_ref:
		var ref_m: float = float(params["ReferenceValue"]) / 100.0
		var max_dev: float = 0.0
		for i in values.size():
			max_dev = maxf(max_dev, absf(values[i] - ref_m))
		for i in values.size():
			if alive[i]:
				var norm: float = (
					1.0 if max_dev <= 0.0 else 1.0 - absf(values[i] - ref_m) / max_dev
				)
				scores[i] += _apply_equation(equation, norm) * factor
		return
	var lo_m: float = float(params.get("FloatValueMin", 0.0)) / 100.0
	var hi_m: float = float(params["FloatValueMax"]) / 100.0
	for i in values.size():
		if alive[i]:
			var norm: float = clampf((values[i] - lo_m) / (hi_m - lo_m), 0.0, 1.0)
			scores[i] += _apply_equation(equation, norm) * factor


## Steam: EQS_* EEnvTestScoreEquation Linear/InverseLinear/Square/SquareRoot
## (extracted/json/AI/EQS/EnvironmentQuery/)
static func _apply_equation(equation: String, norm: float) -> float:
	match equation:
		"EEnvTestScoreEquation::Linear":
			return norm
		"EEnvTestScoreEquation::InverseLinear":
			return 1.0 - norm
		"EEnvTestScoreEquation::Square":
			return norm * norm
		"EEnvTestScoreEquation::SquareRoot":
			return sqrt(norm)
		"EEnvTestScoreEquation::Constant":
			return 1.0
		_:
			return norm


## Steam: EQS_* EnvQueryTest TestPurpose (absent = UE Filter default)
## (extracted/json/AI/EQS/EnvironmentQuery/)
static func _purpose_of(params: Dictionary) -> String:
	var authored: String = str(params.get("TestPurpose", ""))
	if authored == "":
		return "Filter"  # UE native default TestPurpose
	return authored.split("::")[-1]


## Steam: EQS_* EnvQueryTest FilterType/FloatValueMin/FloatValueMax bounds
## (extracted/json/AI/EQS/EnvironmentQuery/)
static func _filter_type_of(
	params: Dictionary, has_min: bool, has_max: bool
) -> String:
	var authored: String = str(params.get("FilterType", ""))
	if authored != "":
		return authored.split("::")[-1]
	if has_min and has_max:
		return "Range"
	if has_min:
		return "Minimum"
	return "Maximum"


## Steam: EQS_* FilterType Minimum/Maximum/Range bound test
## (extracted/json/AI/EQS/EnvironmentQuery/)
static func _in_filter(value: float, filter_type: String, lo: float, hi: float) -> bool:
	match filter_type:
		"Minimum":
			return value >= lo
		"Maximum":
			return value <= hi
		_:
			return value >= lo and value <= hi


## Steam: EQS_* EnvQueryTest_Distance context DistanceTo anchors
## TargetActor/TargetLocation/ReactionTarget contexts
## (extracted/json/AI/EQS/EnvironmentQuery/EQS_FindRangedAttackLocation.json,
## EQS_FindInitialInvestigationLocation.json,
## Reactions/EQS_ReactionEvaluator_Default.json)
func _anchor_for(context_class: String, world: Dictionary) -> Variant:
	if context_class.contains("TargetLocation"):
		return world.get("target_location", null)
	if context_class.contains("ReactionTarget"):
		if world.has("reaction_target"):
			return world["reaction_target"]
		return world.get("target_actor", null)
	if context_class.contains("TargetActor"):
		return world.get("target_actor", null)
	return world.get("querier", null)


## Port-only: port-local unresolved/unverified reason dedup plumbing for
## EQS evaluation results; shipped EQS_* assets carry no reason strings.
static func _add_reason(reasons: Array, kind: String, text: String) -> void:
	for existing in reasons:
		if existing is Array and str(existing[0]) == kind and str(existing[1]) == text:
			return
	reasons.append([kind, text])


## Port-only: port-local reason-text extraction for EQS evaluation results.
static func _texts_of(reasons: Array, kind: String) -> Array:
	var out: Array = []
	for entry in reasons:
		if entry is Array and str(entry[0]) == kind:
			out.append(str(entry[1]))
	return out
