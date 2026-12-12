extends SceneTree
## UE-AIGRAPH runtime suite: authored blackboard / behavior tree / EQS
## consumption of dump2 `tat2.dump2.ai_graphs/1` as wired by
## `tools/parse_ai_graphs.py` into `game/data/generated/ai/ai_graphs.json`.
##
## Fixtures below are the authored values from that generated payload
## (BB_NPC_Base's 40 typed keys, BT_WaitInfinite's Selector->Wait 0.1 s,
## and each EnvQuery's generator/tests/params). When the generated file
## exists (REGEN-AT-MERGE pending at this commit) it is loaded and used
## instead of the embedded copies; its absence is printed as a BLOCKER
## line, not a silent skip of the runtime checks.
##
## Pinned semantics:
## * BB: typed set/get, defaults, counted unknown-key/type-mismatch,
##   per-instance isolation of non-synced keys, shared-store pass-through
##   for (synthetic) synced keys. BB_NPC_Base authors zero synced keys.
## * BT: dt=0.05 against WaitTime 0.1 -> RUNNING, SUCCESS, RUNNING, ...
##   Unknown task/root/decorator classes are counted STILL_UNVERIFIED
##   stubs that never report SUCCESS.
## * EQS: each of the 11 queries on a fixture world; filters cull,
##   dump-proven scores rank, unproven scores are UNRESOLVED + counted
##   with a closer, never an invented weight. Best-point expectations are
##   chosen so the first surviving candidate is also the authored-score
##   winner where both readings exist.
##
## Run: tools/godot_locked.sh --headless --path game \
##   --script res://tests/test_ue_ai_graphs.gd

const BB_SCRIPT_PATH := "res://src/ai/graphs/blackboard.gd"
const BT_SCRIPT_PATH := "res://src/ai/graphs/behavior_tree.gd"
const EQS_SCRIPT_PATH := "res://src/ai/graphs/eqs.gd"
const GENERATED_PATH := "res://data/generated/ai/ai_graphs.json"

# BB_NPC_Base authored keys [name, type]; every key instance_synced=false.
const BB_KEYS := [
	["TargetActor", "BlackboardKeyType_Object"],
	["LastKnownLocation", "BlackboardKeyType_Vector"],
	["PatrolPointActor", "BlackboardKeyType_Object"],
	["PatrolPointIndex", "BlackboardKeyType_Int"],
	["TargetLocation", "BlackboardKeyType_Vector"],
	["TargetRotation", "BlackboardKeyType_Rotator"],
	["TargetInterest", "BlackboardKeyType_Object"],
	["WaitTime", "BlackboardKeyType_Float"],
	["WatchPointWaitTime", "BlackboardKeyType_Float"],
	["WatchPointLocation", "BlackboardKeyType_Vector"],
	["WatchPointIndex", "BlackboardKeyType_Int"],
	["TargetInteractable", "BlackboardKeyType_Object"],
	["CanSeeTarget", "BlackboardKeyType_Bool"],
	["UtilityBehaviorName", "BlackboardKeyType_Name"],
	["AlertnessLevel", "BlackboardKeyType_Enum"],
	["HasFullyIdentifiedTarget", "BlackboardKeyType_Bool"],
	["GoalObject", "BlackboardKeyType_Object"],
	["SelfActor", "BlackboardKeyType_Object"],
	["TargetId", "BlackboardKeyType_Int"],
	["PatrolPathBrokenLocation", "BlackboardKeyType_Vector"],
	["PatrolHasInitialized", "BlackboardKeyType_Bool"],
	["EventGameplayTag", "BlackboardKeyType_SingleGameplayTag"],
	["DurationGameplayTag", "BlackboardKeyType_SingleGameplayTag"],
	["EQSQuery", "BlackboardKeyType_Object"],
	["CancelGameplayTag", "BlackboardKeyType_SingleGameplayTag"],
	["UtilityStateTarget", "BlackboardKeyType_UtilityStateTarget"],
	["SmartObjectClaimHandleKey", "BlackboardKeyType_SOClaimHandle"],
	["Incident", "BlackboardKeyType_Object"],
	["AcknowledgedAlertness", "BlackboardKeyType_Enum"],
	["RequestedSprint", "BlackboardKeyType_Bool"],
	["GuardLocation", "BlackboardKeyType_Vector"],
	["SmartObjectBehaviorDefinitionClass", "BlackboardKeyType_Class"],
	["PatrolPointDirectionForward", "BlackboardKeyType_Bool"],
	["WatchPointDirection", "BlackboardKeyType_Bool"],
	["TargetSlotIndex", "BlackboardKeyType_Int"],
	["InvestigationOuterRange", "BlackboardKeyType_Float"],
	["InvestigationInnerRange", "BlackboardKeyType_Float"],
	["MoveBlockedFromLocation", "BlackboardKeyType_Vector"],
	["MoveBlockedFromDirection", "BlackboardKeyType_Vector"],
	["AlarmInstigator", "BlackboardKeyType_Object"],
]

# BT status ints (behavior_tree.gd enum Status {FAILURE, SUCCESS, RUNNING}).
const BT_FAILURE := 0
const BT_SUCCESS := 1
const BT_RUNNING := 2

var checks: int = 0
var fails: int = 0


func _initialize() -> void:
	await process_frame
	print("--- UE-AIGRAPH blackboard / behavior tree / EQS ---")
	var bb_scr: GDScript = load(BB_SCRIPT_PATH) as GDScript
	var bt_scr: GDScript = load(BT_SCRIPT_PATH) as GDScript
	var eqs_scr: GDScript = load(EQS_SCRIPT_PATH) as GDScript
	_check(bb_scr != null, "blackboard.gd loads", BB_SCRIPT_PATH)
	_check(bt_scr != null, "behavior_tree.gd loads", BT_SCRIPT_PATH)
	_check(eqs_scr != null, "eqs.gd loads", EQS_SCRIPT_PATH)
	if bb_scr == null or bt_scr == null or eqs_scr == null:
		_finish()
		return
	var payload: Dictionary = _load_payload()
	_test_blackboard(bb_scr, payload)
	_test_behavior_tree(bt_scr, bb_scr, payload)
	_test_eqs(eqs_scr, payload)
	_finish()


func _check(cond: bool, msg: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("  ok: ", msg)
	else:
		fails += 1
		if detail == "":
			print("  FAIL: ", msg)
		else:
			print("  FAIL: ", msg, " :: ", detail)


func _finish() -> void:
	print("UE_AI_GRAPHS checks=%d fails=%d" % [checks, fails])
	if fails == 0:
		print("UE_AI_GRAPHS: PASS")
		quit(0)
	else:
		printerr("UE_AI_GRAPHS: FAIL fails=%d" % fails)
		quit(1)


# ---------------------------------------------------------------- payload


func _load_payload() -> Dictionary:
	if FileAccess.file_exists(GENERATED_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GENERATED_PATH))
		if parsed is Dictionary:
			var data: Dictionary = parsed
			_check(
				str(data.get("schema", "")) == "tat2.ai_graphs/1",
				"generated ai_graphs.json schema",
				str(data.get("schema", "?")),
			)
			var counts: Dictionary = data.get("counts", {}) as Dictionary
			_check(
				(
					int(counts.get("behavior_trees", -1)) == 1
					and int(counts.get("blackboards", -1)) == 1
					and int(counts.get("env_queries", -1)) == 11
					and int(counts.get("anim_blueprints", -1)) == 50
				),
				"generated counts 1/1/11/50",
				str(counts),
			)
			print("  payload: generated ai_graphs.json")
			return data
		_check(false, "generated ai_graphs.json parses", GENERATED_PATH)
	print("  BLOCKER: generated ai_graphs.json absent (REGEN-AT-MERGE pending);")
	print("  BLOCKER: using embedded authored fixtures from dump2 payload")
	return _embedded_payload()


func _bb_def_from(payload: Dictionary) -> Dictionary:
	var boards: Dictionary = payload.get("blackboards", {}) as Dictionary
	if not boards.is_empty():
		return boards.values()[0] as Dictionary
	return _embedded_bb_def()


func _bt_def_from(payload: Dictionary) -> Dictionary:
	var trees: Dictionary = payload.get("behavior_trees", {}) as Dictionary
	if not trees.is_empty():
		return trees.values()[0] as Dictionary
	return _embedded_bt_def()


func _embedded_payload() -> Dictionary:
	return {
		"schema": "tat2.ai_graphs/1",
		"counts":
		{
			"behavior_trees": 1,
			"blackboards": 1,
			"env_queries": 11,
			"anim_blueprints": 50,
		},
		"blackboards": {"AI/Blackboards/BB_NPC_Base.json": _embedded_bb_def()},
		"behavior_trees":
		{"AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json": _embedded_bt_def()},
		"env_queries": _embedded_queries(),
	}


func _embedded_bb_def() -> Dictionary:
	var keys: Array = []
	for pair in BB_KEYS:
		(
			keys
			. append(
				{
					"name": str(pair[0]),
					"type": str(pair[1]),
					"instance_synced": false,
				}
			)
		)
	return {"name": "BB_NPC_Base", "keys": keys}


func _embedded_bt_def() -> Dictionary:
	return {
		"name": "BT_WaitInfinite",
		"blackboard": "BB_NPC_Base",
		"root":
		{
			"class": "BTComposite_Selector",
			"name": "BTComposite_Selector_1",
			"children":
			[
				{
					"decorators": [],
					"task":
					{
						"class": "BTTask_Wait",
						"name": "BTTask_Wait_1",
						"params": {"WaitTime": 0.1},
					},
				}
			],
		},
	}


func _t(cls: String, params: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	return {"class": cls, "name": cls, "params": params, "context": ctx}


func _opt(name: String, gen_class: String, tests: Array, subs: Array = []) -> Dictionary:
	return {
		"name": name,
		"generator":
		{
			"class": gen_class,
			"name": gen_class,
			"params": {},
			"sub_generators": subs,
		},
		"tests": tests,
	}


func _embedded_queries() -> Dictionary:
	var out: Dictionary = {}
	var eq_inv_lin := "EEnvTestScoreEquation::InverseLinear"
	out["EQS_FindDamagingActor"] = {
		"query_name": "EQS_FindDamagingActor",
		"options":
		[
			_opt(
				"EnvQueryOption_0",
				"EnvQueryGenerator_ActorKnowledge",
				[
					_t("EnvQueryTest_GameplayTags", {"TestPurpose": "EEnvTestPurpose::Filter"}),
					_t("EnvQueryTest_GameplayTags", {"TestPurpose": "EEnvTestPurpose::Filter"}),
					_t(
						"EnvQueryTest_Distance",
						{
							"FilterType": "EEnvTestFilterType::Maximum",
							"FloatValueMax": 5000.0,
							"ScoringEquation": eq_inv_lin,
						}
					),
				]
			)
		],
	}
	out["EQS_FindAlarmLocation"] = {
		"query_name": "EQS_FindAlarmLocation",
		"options":
		[
			_opt(
				"EnvQueryOption_1",
				"EnvQueryGenerator_SmartObjectsWithUserTagsFromActor",
				[
					_t(
						"EnvQueryTest_Pathfinding",
						{
							"FilterType": "EEnvTestFilterType::Minimum",
							"FloatValueMin": 0.0,
							"ScoringEquation": eq_inv_lin,
							"TestMode": "EEnvTestPathfinding::PathLength",
						}
					)
				]
			)
		],
	}
	out["EQS_FindCivilianCowerPoint"] = {
		"query_name": "EQS_FindCivilianCowerPoint",
		"options":
		[
			_opt(
				"EnvQueryOption_4",
				"TATEnvQueryGenerator_ContextualLocations",
				[
					_t(
						"EnvQueryTest_Distance",
						{
							"FloatValueMax": 100000.0,
							"NormalizationType": "EEQSNormalizationType::RelativeToScores",
							"ReferenceValue": 1000.0,
							"ScoringEquation": eq_inv_lin,
							"TestPurpose": "EEnvTestPurpose::Score",
						}
					)
				]
			)
		],
	}
	out["EQS_FindDistractionLocation"] = {
		"query_name": "EQS_FindDistractionLocation",
		"options":
		[
			_opt(
				"EnvQueryOption_0",
				"EnvQueryGenerator_SmartObjectsWithUserTagsFromActor",
				[
					_t(
						"EnvQueryTest_Dot",
						{
							"FloatValueMax": 1.0,
							"TestMode": "EEnvTestDot::Dot2D",
							"TestPurpose": "EEnvTestPurpose::Score",
						}
					),
					_t(
						"EnvQueryTest_Pathfinding",
						{
							"FilterType": "EEnvTestFilterType::Maximum",
							"FloatValueMax": 8000.0,
							"ScoringEquation": eq_inv_lin,
							"TestMode": "EEnvTestPathfinding::PathLength",
						}
					),
				]
			)
		],
	}
	out["EQS_FindGuardDefensivePoint"] = {
		"query_name": "EQS_FindGuardDefensivePoint",
		"options":
		[
			_opt(
				"EnvQueryOption_1",
				"EnvQueryGenerator_SmartObjectsWithUserTagsFromActor",
				[
					_t(
						"EnvQueryTest_Pathfinding",
						{
							"FilterType": "EEnvTestFilterType::Range",
							"FloatValueMax": 2500.0,
							"FloatValueMin": 200.0,
							"ScoringEquation": eq_inv_lin,
							"TestMode": "EEnvTestPathfinding::PathLength",
						}
					)
				]
			)
		],
	}
	out["EQS_FindInitialInvestigationLocation"] = {
		"query_name": "EQS_FindInitialInvestigationLocation",
		"options":
		[
			_opt(
				"EnvQueryOption_1",
				"EnvQueryGenerator_Composite",
				[
					_t("TATEnvQueryTest_AIDependentPathfinding", {}),
					_t(
						"EnvQueryTest_Trace",
						{"BoolValue": false},
						{"Context": "EnvQueryContext_BlackboardTargetLocation"}
					),
					_t(
						"EnvQueryTest_Distance",
						{
							"ScoringEquation": eq_inv_lin,
							"TestPurpose": "EEnvTestPurpose::Score",
						},
						{"DistanceTo": "EnvQueryContext_BlackboardTargetLocation"}
					),
				],
				[
					"TATEnvQueryGenerator_AIDependentDonut",
					"EnvQueryGenerator_CurrentLocation",
				]
			)
		],
	}
	out["EQS_FindMajorLootReturnLocation"] = {
		"query_name": "EQS_FindMajorLootReturnLocation",
		"options":
		[
			_opt(
				"EnvQueryOption_0",
				"EnvQueryGenerator_SmartObjects",
				[_t("EnvQueryTest_Pathfinding", {})]
			)
		],
	}
	out["EQS_FindNavigableLocationNearQuerier"] = {
		"query_name": "EQS_FindNavigableLocationNearQuerier",
		"options":
		[
			_opt(
				"EnvQueryOption_1",
				"TATEnvQueryGenerator_AIDependentDonut",
				[
					_t("EnvQueryTest_Distance", {"FloatValueMax": 2000.0}),
					_t(
						"TATEnvQueryTest_AIDependentPathfinding",
						{
							"FilterType": "EEnvTestFilterType::Range",
							"FloatValueMax": 5000.0,
							"FloatValueMin": 0.0,
							"ScoringEquation": "EEnvTestScoreEquation::Linear",
							"TestMode": "EEnvTestPathfinding::PathLength",
						}
					),
				]
			)
		],
	}
	out["EQS_FindRangedAttackLocation"] = {
		"query_name": "EQS_FindRangedAttackLocation",
		"options":
		[
			_opt(
				"EnvQueryOption_2",
				"EnvQueryGenerator_SimpleGrid",
				[
					_t(
						"EnvQueryTest_Distance",
						{"FloatValueMax": 1000.0, "FloatValueMin": 200.0},
						{"DistanceTo": "EnvQueryContext_BlackboardTargetActor"}
					),
					_t(
						"EnvQueryTest_Trace",
						{
							"BoolValue": false,
							"TestPurpose": "EEnvTestPurpose::Filter",
							"TraceFromContext": true,
						},
						{"Context": "EnvQueryContext_BlackboardTargetActor"}
					),
				]
			)
		],
	}
	out["EQS_OffNavLinkSearchPosition"] = {
		"query_name": "EQS_OffNavLinkSearchPosition",
		"options":
		[
			_opt(
				"EnvQueryOption_0",
				"EnvQueryGenerator_Donut",
				[
					_t("EnvQueryTest_Project", {}),
					_t("EnvQueryTest_Trace", {"BoolValue": false}),
					_t(
						"EnvQueryTest_Distance",
						{
							"ScoringEquation": eq_inv_lin,
							"TestPurpose": "EEnvTestPurpose::Score",
						}
					),
				]
			)
		],
	}
	out["EQS_ReactionEvaluator_Default"] = {
		"query_name": "EQS_ReactionEvaluator_Default",
		"options":
		[
			_opt(
				"EnvQueryOption_0",
				"EnvQueryGenerator_ConditionalRoleAISet",
				[
					_t(
						"EnvQueryTest_Trace",
						{
							"BoolValue": false,
							"ScoringFactor": 100.0,
							"TestPurpose": "EEnvTestPurpose::Score",
						},
						{"Context": "TATEnvQueryContext_ReactionTarget"}
					),
					_t(
						"EnvQueryTest_Pathfinding",
						{
							"FilterType": "EEnvTestFilterType::Minimum",
							"FloatValueMin": 0.0,
							"ScoringEquation": eq_inv_lin,
							"ScoringFactor": 50.0,
							"TestMode": "EEnvTestPathfinding::PathLength",
							"TestPurpose": "EEnvTestPurpose::Score",
						},
						{"Context": "TATEnvQueryContext_ReactionTarget"}
					),
					_t(
						"EnvQueryTest_Distance",
						{
							"ScoringEquation": eq_inv_lin,
							"ScoringFactor": 25.0,
							"TestPurpose": "EEnvTestPurpose::Score",
						},
						{"DistanceTo": "TATEnvQueryContext_ReactionTarget"}
					),
				]
			)
		],
	}
	return out


# ---------------------------------------------------------------- helpers


func _pts(distances: Array) -> Array:
	var out: Array = []
	for d in distances:
		out.append(Vector3(float(d), 0.0, 0.0))
	return out


func _world(candidates: Array, extra: Dictionary = {}) -> Dictionary:
	var w: Dictionary = {
		"candidates": candidates,
		"querier": Vector3.ZERO,
		"target_actor": Vector3.ZERO,
		"target_location": Vector3.ZERO,
	}
	for k in extra.keys():
		w[k] = extra[k]
	return w


func _has_reason(reasons: Array, needle: String) -> bool:
	for r in reasons:
		if str(r).contains(needle):
			return true
	return false


func _status_of(result: Dictionary) -> String:
	return str(result.get("status", ""))


func _best_of(result: Dictionary) -> int:
	return int(result.get("best_index", -2))


# ------------------------------------------------------------- blackboard


func _test_blackboard(bb_scr: GDScript, payload: Dictionary) -> void:
	print("--- BB_NPC_Base typed store ---")
	var bb_def: Dictionary = _bb_def_from(payload)
	var bb: RefCounted = bb_scr.new()
	bb.call("setup", bb_def)
	for pair in BB_KEYS:
		var kname: String = str(pair[0])
		var ktype: String = str(pair[1])
		_check(bool(bb.call("has_key", kname)), "BB has key %s" % kname)
		_check(
			str(bb.call("key_type", kname)) == ktype,
			"BB %s type %s" % [kname, ktype],
			str(bb.call("key_type", kname)),
		)
		_check(
			not bool(bb.call("is_instance_synced", kname)),
			"BB %s instance_synced=false (authored)" % kname,
		)
	# Defaults for known-but-unset keys.
	_check(float(bb.call("get_value", "WaitTime")) == 0.0, "BB WaitTime default 0.0")
	_check(bool(bb.call("get_value", "CanSeeTarget")) == false, "BB CanSeeTarget default false")
	_check(int(bb.call("get_value", "PatrolPointIndex")) == 0, "BB PatrolPointIndex default 0")
	_check(
		(bb.call("get_value", "TargetLocation") as Vector3) == Vector3.ZERO,
		"BB TargetLocation default ZERO",
	)
	_check(bb.call("get_value", "TargetActor") == null, "BB TargetActor default null")
	# Typed roundtrips.
	_check(bool(bb.call("set_value", "WaitTime", 2.5)), "BB set WaitTime float")
	_check(float(bb.call("get_value", "WaitTime")) == 2.5, "BB get WaitTime 2.5")
	_check(bool(bb.call("set_value", "CanSeeTarget", true)), "BB set CanSeeTarget bool")
	_check(bool(bb.call("set_value", "PatrolPointIndex", 3)), "BB set PatrolPointIndex int")
	_check(
		bool(bb.call("set_value", "TargetLocation", Vector3(1.0, 2.0, 3.0))),
		"BB set TargetLocation vector",
	)
	_check(
		bool(bb.call("set_value", "UtilityBehaviorName", &"Patrol")),
		"BB set UtilityBehaviorName Name",
	)
	_check(
		str(bb.call("get_value", "UtilityBehaviorName")) == "Patrol",
		"BB get UtilityBehaviorName",
	)
	_check(bool(bb.call("set_value", "TargetActor", null)), "BB clear TargetActor object")
	# Type mismatch: counted, refused, previous value intact.
	bb.call("reset_counters")
	_check(
		not bool(bb.call("set_value", "WaitTime", "fast")),
		"BB rejects string into Float key",
	)
	_check(
		int(bb.get("type_mismatch_count")) == 1,
		"BB type_mismatch_count=1",
		str(bb.get("type_mismatch_count")),
	)
	_check(
		float(bb.call("get_value", "WaitTime")) == 2.5,
		"BB WaitTime intact after refused write",
	)
	# Unknown key: counted on set and on get, never silent.
	bb.call("reset_counters")
	_check(
		not bool(bb.call("set_value", "NoSuchKey", 1)),
		"BB rejects unknown key write",
	)
	_check(
		str(bb.call("get_value", "NoSuchKey", "sentinel")) == "sentinel",
		"BB unknown key get returns caller default",
	)
	_check(
		int(bb.get("unknown_key_count")) == 2,
		"BB unknown_key_count=2 (set+get)",
		str(bb.get("unknown_key_count")),
	)
	# Per-instance isolation of non-synced keys.
	var bb2: RefCounted = bb_scr.new()
	bb2.call("setup", bb_def)
	_check(
		float(bb2.call("get_value", "WaitTime")) == 0.0,
		"BB second instance isolated (WaitTime default)",
		str(bb2.call("get_value", "WaitTime")),
	)
	# Synced isolation via synthetic fixture (BB_NPC_Base authors none):
	# shared_store carries synced keys across instances only.
	var shared: Dictionary = {}
	var sync_def_a: Dictionary = _sync_def(shared)
	var sync_def_b: Dictionary = _sync_def(shared)
	var sa: RefCounted = bb_scr.new()
	sa.call("setup", sync_def_a)
	var sb: RefCounted = bb_scr.new()
	sb.call("setup", sync_def_b)
	_check(bool(sa.call("set_value", "SyncedFloat", 7.5)), "BB sync set SyncedFloat")
	_check(bool(sa.call("set_value", "LocalFloat", 1.25)), "BB sync set LocalFloat")
	_check(
		float(sb.call("get_value", "SyncedFloat")) == 7.5,
		"BB synced key shared across instances",
		str(sb.call("get_value", "SyncedFloat")),
	)
	_check(
		float(sb.call("get_value", "LocalFloat")) == 0.0,
		"BB non-synced key isolated under shared store",
		str(sb.call("get_value", "LocalFloat")),
	)


func _sync_def(shared: Dictionary) -> Dictionary:
	return {
		"name": "BB_SyncFixture",
		"shared_store": shared,
		"keys":
		[
			{
				"name": "SyncedFloat",
				"type": "BlackboardKeyType_Float",
				"instance_synced": true,
			},
			{
				"name": "LocalFloat",
				"type": "BlackboardKeyType_Float",
				"instance_synced": false,
			},
		],
	}


# ---------------------------------------------------------- behavior tree


func _test_behavior_tree(bt_scr: GDScript, bb_scr: GDScript, payload: Dictionary) -> void:
	print("--- BT_WaitInfinite tick sequence ---")
	var bt_def: Dictionary = _bt_def_from(payload)
	var bb: RefCounted = bb_scr.new()
	bb.call("setup", _bb_def_from(payload))
	var bt: RefCounted = bt_scr.new()
	bt.call("setup", bt_def, bb)
	_check(
		int(bt.call("tick", 0.05)) == BT_RUNNING,
		"BT tick1 dt=0.05 RUNNING (WaitTime 0.1 authored)",
	)
	_check(int(bt.call("tick", 0.05)) == BT_SUCCESS, "BT tick2 dt=0.05 SUCCESS at 0.1")
	_check(int(bt.call("tick", 0.05)) == BT_RUNNING, "BT tick3 restarts wait RUNNING")
	_check(int(bt.call("tick", 0.05)) == BT_SUCCESS, "BT tick4 SUCCESS (Wait Infinite loop)")
	bt.call("reset")
	_check(int(bt.call("tick", 0.1)) == BT_SUCCESS, "BT single dt=0.1 SUCCESS immediately")
	# Blackboard-bound WaitTime fallback when params carry none.
	var bb2: RefCounted = bb_scr.new()
	bb2.call("setup", _bb_def_from(payload))
	bb2.call("set_value", "WaitTime", 0.2)
	var bt_bb_def: Dictionary = {
		"name": "BT_WaitInfiniteBB",
		"blackboard": "BB_NPC_Base",
		"root":
		{
			"class": "BTComposite_Selector",
			"name": "BTComposite_Selector_1",
			"children":
			[
				{
					"decorators": [],
					"task":
					{
						"class": "BTTask_Wait",
						"name": "BTTask_Wait_1",
						"params": {},
					},
				}
			],
		},
	}
	var bt2: RefCounted = bt_scr.new()
	bt2.call("setup", bt_bb_def, bb2)
	_check(int(bt2.call("tick", 0.1)) == BT_RUNNING, "BT BB-bound WaitTime 0.2 tick1 RUNNING")
	_check(int(bt2.call("tick", 0.1)) == BT_SUCCESS, "BT BB-bound WaitTime 0.2 tick2 SUCCESS")
	# No WaitTime source at all: UNRESOLVED, counted, never SUCCESS.
	var bt3: RefCounted = bt_scr.new()
	bt3.call("setup", bt_bb_def, null)
	_check(int(bt3.call("tick", 0.5)) == BT_RUNNING, "BT unresolved Wait stays RUNNING")
	_check(
		int(bt3.get("unresolved_count")) >= 1,
		"BT unresolved_count>=1",
		str(bt3.get("unresolved_count")),
	)
	# Unknown task class: STILL_UNVERIFIED stub, never SUCCESS.
	var bt_stub_def: Dictionary = bt_bb_def.duplicate(true)
	var stub_root: Dictionary = bt_stub_def["root"] as Dictionary
	var stub_children: Array = stub_root["children"] as Array
	(stub_children[0] as Dictionary)["task"] = {
		"class": "BTTask_MoveToNotAuthored",
		"name": "BTTask_Stub_1",
		"params": {},
	}
	var bt4: RefCounted = bt_scr.new()
	bt4.call("setup", bt_stub_def, bb)
	_check(int(bt4.call("tick", 1.0)) == BT_RUNNING, "BT unknown task stub RUNNING")
	_check(int(bt4.call("tick", 1.0)) == BT_RUNNING, "BT unknown task stub never SUCCESS")
	_check(
		int(bt4.get("unverified_count")) >= 1,
		"BT unverified_count>=1 for unknown task",
		str(bt4.get("unverified_count")),
	)
	# Unknown root composite: STILL_UNVERIFIED, fail-closed FAILURE.
	var bt_root_def: Dictionary = bt_bb_def.duplicate(true)
	(bt_root_def["root"] as Dictionary)["class"] = "BTComposite_Sequence"
	var bt5: RefCounted = bt_scr.new()
	bt5.call("setup", bt_root_def, bb)
	_check(
		int(bt5.call("tick", 0.1)) == BT_FAILURE,
		"BT unknown root composite FAILURE (fail-closed)",
	)
	_check(
		int(bt5.get("unverified_count")) >= 1,
		"BT unverified_count>=1 for unknown root",
		str(bt5.get("unverified_count")),
	)
	# Decorator present: counted STILL_UNVERIFIED, wait still evaluates.
	var bt_dec_def: Dictionary = _embedded_bt_def()
	var dec_children: Array = (bt_dec_def["root"] as Dictionary)["children"] as Array
	(dec_children[0] as Dictionary)["decorators"] = ["BTDecorator_NotAuthored"]
	var bt6: RefCounted = bt_scr.new()
	bt6.call("setup", bt_dec_def, bb)
	_check(int(bt6.call("tick", 0.05)) == BT_RUNNING, "BT decorated Wait tick1 RUNNING")
	_check(
		int(bt6.get("unverified_count")) >= 1,
		"BT unverified_count>=1 for decorator",
		str(bt6.get("unverified_count")),
	)


# ------------------------------------------------------------------- EQS


func _test_eqs(eqs_scr: GDScript, payload: Dictionary) -> void:
	print("--- EQS 11 queries on fixture worlds ---")
	var queries: Dictionary = payload.get("env_queries", {}) as Dictionary
	if queries.is_empty():
		queries = _embedded_queries()
	var eqs: RefCounted = eqs_scr.new()
	eqs.call("setup", queries)
	var r: Dictionary

	# EQS_FindDamagingActor: ActorKnowledge gen + 2x GameplayTags are
	# UNRESOLVED; Distance Maximum 50 m filters 60 m out; nearest of the
	# survivors is also the authored-order winner.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindDamagingActor",
			_world(_pts([60.0, 10.0, 30.0])),
		)
	)
	_check(_best_of(r) == 1, "EQS_FindDamagingActor best idx1 (10 m)", str(r))
	_check(_status_of(r) == "partial", "EQS_FindDamagingActor partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "ActorKnowledge"),
		"EQS_FindDamagingActor gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)
	_check(
		_has_reason(r.get("unresolved", []), "GameplayTags"),
		"EQS_FindDamagingActor tags UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindAlarmLocation: SmartObjects gen UNRESOLVED; Pathfinding
	# Minimum 0 m passes all; no dump-proven span, so authored order wins.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindAlarmLocation",
			_world(
				_pts([5.0, 1.0, 9.0]),
				{"path_length_m": [5.0, 1.0, 9.0], "path_exists": [true, true, true]}
			),
		)
	)
	_check(_best_of(r) == 0, "EQS_FindAlarmLocation best idx0 (authored order)", str(r))
	_check(_status_of(r) == "partial", "EQS_FindAlarmLocation partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "SmartObjectsWithUserTagsFromActor"),
		"EQS_FindAlarmLocation gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindCivilianCowerPoint: ContextualLocations gen UNRESOLVED;
	# Distance Score w/ ReferenceValue 10 m. Equidistant-from-reference
	# pair (5 m / 15 m) must tie-break to authored order.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindCivilianCowerPoint",
			_world(_pts([5.0, 15.0])),
		)
	)
	_check(_best_of(r) == 0, "EQS_FindCivilianCowerPoint tie best idx0 (order)", str(r))
	_check(_status_of(r) == "partial", "EQS_FindCivilianCowerPoint partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "ContextualLocations"),
		"EQS_FindCivilianCowerPoint gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindDistractionLocation: Dot score UNRESOLVED (no authored
	# equation); Pathfinding Maximum 80 m + InverseLinear ranks the
	# shortest surviving path first.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindDistractionLocation",
			_world(
				_pts([100.0, 10.0, 40.0]),
				{"path_length_m": [100.0, 10.0, 40.0], "path_exists": [true, true, true]}
			),
		)
	)
	_check(_best_of(r) == 1, "EQS_FindDistractionLocation best idx1 (10 m path)", str(r))
	_check(_status_of(r) == "partial", "EQS_FindDistractionLocation partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "EnvQueryTest_Dot"),
		"EQS_FindDistractionLocation Dot UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindGuardDefensivePoint: Pathfinding Range 2..25 m filters the
	# 30 m path; shortest survivor (4 m) is first survivor too.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindGuardDefensivePoint",
			_world(
				_pts([30.0, 4.0, 20.0]),
				{"path_length_m": [30.0, 4.0, 20.0], "path_exists": [true, true, true]}
			),
		)
	)
	_check(_best_of(r) == 1, "EQS_FindGuardDefensivePoint best idx1 (4 m path)", str(r))
	_check(_status_of(r) == "partial", "EQS_FindGuardDefensivePoint partial", _status_of(r))

	# EQS_FindInitialInvestigationLocation: Composite gen (AIDependent
	# Donut sub UNRESOLVED); path-exists + trace filters leave idx2;
	# Distance score has no span -> UNRESOLVED, no invented weight.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindInitialInvestigationLocation",
			_world(
				_pts([3.0, 4.0, 6.0, 8.0]),
				{
					"path_length_m": [3.0, 4.0, 6.0, 8.0],
					"path_exists": [false, true, true, true],
					"trace_blocked": [false, true, false, false],
				}
			),
		)
	)
	_check(
		_best_of(r) == 2,
		"EQS_FindInitialInvestigationLocation best idx2 (filters)",
		str(r),
	)
	_check(
		_status_of(r) == "partial",
		"EQS_FindInitialInvestigationLocation partial",
		_status_of(r),
	)
	_check(
		_has_reason(r.get("unresolved", []), "AIDependentDonut"),
		"EQS_FindInitialInvestigationLocation donut gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)
	_check(
		_has_reason(r.get("unresolved", []), "score not dump-proven"),
		"EQS_FindInitialInvestigationLocation Distance score UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindMajorLootReturnLocation: SmartObjects gen UNRESOLVED;
	# parameterless Pathfinding filters only on path existence here.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindMajorLootReturnLocation",
			_world(_pts([2.0, 7.0]), {"path_length_m": [2.0, 7.0], "path_exists": [false, true]}),
		)
	)
	_check(_best_of(r) == 1, "EQS_FindMajorLootReturnLocation best idx1", str(r))
	_check(
		_status_of(r) == "partial",
		"EQS_FindMajorLootReturnLocation partial",
		_status_of(r),
	)
	_check(
		_has_reason(r.get("unresolved", []), "SmartObjects"),
		"EQS_FindMajorLootReturnLocation gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindNavigableLocationNearQuerier: AIDependentDonut gen
	# UNRESOLVED; Distance Maximum 20 m filters idx2; first survivor
	# (path 30 m) is also the Linear-score winner over path 10 m.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindNavigableLocationNearQuerier",
			_world(
				_pts([5.0, 12.0, 25.0]),
				{
					"path_length_m": [30.0, 10.0, 49.0],
					"path_exists": [true, true, true],
				}
			),
		)
	)
	_check(_best_of(r) == 0, "EQS_FindNavigableLocationNearQuerier best idx0", str(r))
	_check(
		_status_of(r) == "partial",
		"EQS_FindNavigableLocationNearQuerier partial",
		_status_of(r),
	)
	_check(
		_has_reason(r.get("unresolved", []), "AIDependentDonut"),
		"EQS_FindNavigableLocationNearQuerier gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_FindRangedAttackLocation: the one fully-resolved query.
	# SimpleGrid gen is fixture-ok; Distance Range 2..10 m to target and
	# Trace BoolValue=false (unblocked) leave only idx2.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindRangedAttackLocation",
			_world(_pts([1.0, 3.0, 5.0]), {"trace_blocked": [false, true, false]}),
		)
	)
	_check(_best_of(r) == 2, "EQS_FindRangedAttackLocation best idx2 (5 m clear)", str(r))
	_check(_status_of(r) == "resolved", "EQS_FindRangedAttackLocation resolved", _status_of(r))
	var ranged_scores: Array = r.get("scores", []) as Array
	_check(
		(
			ranged_scores.size() == 3
			and float(ranged_scores[0]) == -1.0
			and float(ranged_scores[1]) == -1.0
		),
		"EQS_FindRangedAttackLocation filtered scores -1",
		str(ranged_scores),
	)
	# All filtered -> no_candidate, still fully resolved filters.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindRangedAttackLocation",
			_world(_pts([1.0, 3.0]), {"trace_blocked": [false, true]}),
		)
	)
	_check(_best_of(r) == -1, "EQS_FindRangedAttackLocation all-filtered best -1", str(r))
	_check(
		_status_of(r) == "no_candidate",
		"EQS_FindRangedAttackLocation all-filtered no_candidate",
		_status_of(r),
	)
	# Missing trace fixture -> UNRESOLVED named, distance filter still cuts.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_FindRangedAttackLocation",
			_world(_pts([1.0, 3.0])),
		)
	)
	_check(_best_of(r) == 1, "EQS_FindRangedAttackLocation missing-trace best idx1", str(r))
	_check(
		_has_reason(r.get("unresolved", []), "trace_blocked"),
		"EQS_FindRangedAttackLocation missing trace fixture UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_OffNavLinkSearchPosition: Donut gen fixture-ok; Project +
	# Trace leave idx2; Distance score has no span -> UNRESOLVED.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_OffNavLinkSearchPosition",
			_world(
				_pts([1.0, 4.0, 2.0]),
				{
					"on_nav": [false, true, true],
					"trace_blocked": [false, true, false],
				}
			),
		)
	)
	_check(_best_of(r) == 2, "EQS_OffNavLinkSearchPosition best idx2 (nav+clear)", str(r))
	_check(_status_of(r) == "partial", "EQS_OffNavLinkSearchPosition partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "score not dump-proven"),
		"EQS_OffNavLinkSearchPosition Distance score UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# EQS_ReactionEvaluator_Default: ConditionalRoleAISet gen UNRESOLVED;
	# all three score tests lack dump-proven scoring bodies here
	# (Trace-as-Score body, no spans) -> counted, authored order wins.
	r = (
		eqs
		. call(
			"evaluate",
			"EQS_ReactionEvaluator_Default",
			_world(
				_pts([6.0, 2.0, 9.0]),
				{
					"path_length_m": [6.0, 2.0, 9.0],
					"path_exists": [true, true, true],
					"trace_blocked": [false, false, false],
				}
			),
		)
	)
	_check(_best_of(r) == 0, "EQS_ReactionEvaluator_Default best idx0 (order)", str(r))
	_check(_status_of(r) == "partial", "EQS_ReactionEvaluator_Default partial", _status_of(r))
	_check(
		_has_reason(r.get("unresolved", []), "ConditionalRoleAISet"),
		"EQS_ReactionEvaluator_Default gen UNRESOLVED named",
		str(r.get("unresolved", [])),
	)
	_check(
		_has_reason(r.get("unresolved", []), "Trace as Score"),
		"EQS_ReactionEvaluator_Default Trace score UNRESOLVED named",
		str(r.get("unresolved", [])),
	)
	_check(
		_has_reason(r.get("unresolved", []), "Pathfinding score not dump-proven"),
		"EQS_ReactionEvaluator_Default Pathfinding score UNRESOLVED named",
		str(r.get("unresolved", [])),
	)

	# Unknown query: counted, fail-closed status.
	eqs.call("reset_counters")
	r = eqs.call("evaluate", "EQS_NoSuchQuery", _world(_pts([1.0])))
	_check(
		_status_of(r) == "unknown_query",
		"EQS unknown query status unknown_query",
		_status_of(r),
	)
	_check(
		int(eqs.get("unknown_query_count")) == 1,
		"EQS unknown_query_count=1",
		str(eqs.get("unknown_query_count")),
	)
	# Unknown test AND generator classes: STILL_UNVERIFIED stubs counted.
	var stub_queries: Dictionary = {
		"EQS_StubFixture":
		{
			"query_name": "EQS_StubFixture",
			"options":
			[
				_opt(
					"EnvQueryOption_0",
					"EnvQueryGenerator_NotAuthored",
					[_t("EnvQueryTest_NotAuthored", {})]
				)
			],
		}
	}
	var eqs2: RefCounted = eqs_scr.new()
	eqs2.call("setup", stub_queries)
	r = eqs2.call("evaluate", "EQS_StubFixture", _world(_pts([1.0, 2.0])))
	_check(_best_of(r) == 0, "EQS stub classes do not filter (best idx0)", str(r))
	_check(
		not (r.get("unverified", []) as Array).is_empty(),
		"EQS stub classes STILL_UNVERIFIED named",
		str(r.get("unverified", [])),
	)
	_check(
		int(eqs2.get("unverified_count")) >= 2,
		"EQS unverified_count>=2 (gen+test)",
		str(eqs2.get("unverified_count")),
	)
	_check(
		int(eqs2.get("unresolved_count")) == 0,
		"EQS stub classes count as unverified, not unresolved",
		str(eqs2.get("unresolved_count")),
	)
