extends RefCounted
## Authored behavior-tree runtime for `BT_WaitInfinite` (dump2
## `tat2.dump2.ai_graphs/1`, wired by `tools/parse_ai_graphs.py` ->
## `game/data/generated/ai/ai_graphs.json`).
##
## The shipped tree is exactly one authored structure:
##
## * Root: `BTComposite_Selector_1` ("Wait Infinite"), blackboard
##   `BB_NPC_Base`, no decorators anywhere.
## * One child: `BTTask_Wait_1`, authored `WaitTime = 0.1` (seconds).
##
## Selector semantics implemented here are the UE ones: tick children in
## authored order; the first child that does not FAIL decides the tick --
## SUCCESS returns SUCCESS at once, RUNNING returns RUNNING and that child
## resumes on the next tick. `BTTask_Wait` accumulates `delta` while
## RUNNING and returns SUCCESS once the accumulated time reaches the
## authored wait; the next tree tick starts the wait over (that is what
## "Wait Infinite" is: an endless SUCCESS loop of 0.1 s waits -- the
## authored status sequence for dt=0.05 is RUNNING, SUCCESS, RUNNING,
## SUCCESS, ...).
##
## Scope guard: only the node classes present in `ai_graphs.json` are
## implemented (this tree's Selector + Wait). Any other authored composite
## or task class, and any decorator, is a counted STILL_UNVERIFIED stub
## (closer: decode the node body via Ghidra against the UE 5.5
## `UBehaviorTree`/`BTTask_Wait` implementation) -- it never fakes a
## SUCCESS, and a stubbed child never lets the selector claim success
## through it. This tree ships no decorators; if a future authored tree
## carries any, they are counted and skipped-but-reported, never
## silently evaluated.

enum Status {
	FAILURE,
	SUCCESS,
	RUNNING,
}

const BlackboardScript := preload("res://src/ai/graphs/blackboard.gd")

var _root_class: String = ""
var _children: Array = []  # [{"task_class", "params", "decorators"}]
var _blackboard: RefCounted = null
var _running_child: int = -1
var _wait_elapsed: float = 0.0
var _wait_started: bool = false
var unverified_count: int = 0
var unresolved_count: int = 0


## Builds the tree from one generated behavior-tree definition:
## `{"name", "blackboard", "root": {"class", "name", "children":
##   [{"decorators": [...], "task": {"class", "name", "params"}}]}}`.
## `blackboard` may be null; a Wait with no authored WaitTime param falls
## back to the blackboard `WaitTime` key (the authored `BB_NPC_Base` Float
## key the UE task binds to), and with neither source it is UNRESOLVED.
## Steam: BT_WaitInfinite RootNode BTComposite_Selector_1
## Children[0] BTTask_Wait_1 WaitTime
## (extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json)
func setup(tree_def: Dictionary, blackboard: RefCounted = null) -> void:
	_blackboard = blackboard
	var root: Dictionary = tree_def.get("root", {}) as Dictionary
	_root_class = str(root.get("class", ""))
	_children.clear()
	for child in root.get("children", []):
		if not (child is Dictionary):
			continue
		var task: Dictionary = child.get("task", {}) as Dictionary
		_children.append(
			{
				"task_class": str(task.get("class", "")),
				"task_name": str(task.get("name", "")),
				"params": task.get("params", {}) as Dictionary,
				"decorators": child.get("decorators", []) as Array,
			}
		)
	reset()


## Port-only: port-local Selector/Wait run-state reset for the BT_WaitInfinite
## runtime; the shipped asset authors structure only, no reset function.
func reset() -> void:
	_running_child = -1
	_wait_elapsed = 0.0
	_wait_started = false


## Port-only: port-local STILL_UNVERIFIED/UNRESOLVED diagnostic counters for
## the BT_WaitInfinite runtime; no shipped counter-reset counterpart exists.
func reset_counters() -> void:
	unverified_count = 0
	unresolved_count = 0


## Ticks the tree once. Returns a `Status` int.
## Steam: BT_WaitInfinite BTComposite_Selector_1 Selector tick semantics
## (extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json)
func tick(delta: float) -> int:
	if _root_class != "BTComposite_Selector":
		unverified_count += 1
		push_warning(
			"behavior_tree.gd: STILL_UNVERIFIED root composite '%s' "
			% _root_class
			+ "(closer: Ghidra decode of the UE 5.5 BTComposite node body)"
		)
		return Status.FAILURE
	var start: int = 0
	if _running_child >= 0:
		start = _running_child
		_running_child = -1
	for i in range(start, _children.size()):
		var status: int = _tick_child(int(i), delta)
		if status == Status.RUNNING:
			_running_child = i
			return Status.RUNNING
		if status == Status.SUCCESS:
			return Status.SUCCESS
		# FAILURE: selector tries the next child.
	return Status.FAILURE


## Steam: BT_WaitInfinite BTComposite_Selector_1 Children[0] task dispatch
## (extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json)
func _tick_child(index: int, delta: float) -> int:
	var child: Dictionary = _children[index]
	var decorators: Array = child.get("decorators", []) as Array
	if not decorators.is_empty():
		unverified_count += 1
		push_warning(
			"behavior_tree.gd: STILL_UNVERIFIED decorator(s) %s on '%s' skipped"
			% [str(decorators), str(child.get("task_name", "?"))]
		)
	var task_class: String = str(child.get("task_class", ""))
	if task_class == "BTTask_Wait":
		return _tick_wait(child, delta)
	unverified_count += 1
	push_warning(
		"behavior_tree.gd: STILL_UNVERIFIED task class '%s' "
		% task_class
		+ "(closer: Ghidra/body decode of the authored task node)"
	)
	# A stubbed task never reports SUCCESS; RUNNING keeps the selector
	# parked on it instead of silently succeeding through it.
	return Status.RUNNING


## Steam: BT_WaitInfinite BTTask_Wait_1 WaitTime accumulation (authored 0.1 s)
## (extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json)
func _tick_wait(child: Dictionary, delta: float) -> int:
	if not _wait_started:
		_wait_elapsed = 0.0
		_wait_started = true
	_wait_elapsed += delta
	var wait_time: float = _resolve_wait_time(child)
	if wait_time < 0.0:
		# No authored source: UNRESOLVED, counted, never a faked success.
		unresolved_count += 1
		return Status.RUNNING
	if _wait_elapsed >= wait_time:
		_wait_started = false
		_wait_elapsed = 0.0
		return Status.SUCCESS
	return Status.RUNNING


## Steam: BT_WaitInfinite BTTask_Wait_1 WaitTime param, BB_NPC_Base WaitTime
## key fallback (extracted/json/AI/BehaviorTrees/Trees/Utility/BT_WaitInfinite.json)
func _resolve_wait_time(child: Dictionary) -> float:
	var params: Dictionary = child.get("params", {}) as Dictionary
	if params.has("WaitTime"):
		return float(params["WaitTime"])
	if _blackboard != null and _blackboard.has_method("has_key"):
		if bool(_blackboard.call("has_key", "WaitTime")):
			var bound: Variant = _blackboard.call("get_value", "WaitTime")
			if bound is float or bound is int:
				return float(bound)
	push_warning(
		"behavior_tree.gd: BTTask_Wait on '%s' has no authored WaitTime "
		% str(child.get("task_name", "?"))
		+ "source (closer: decode the task's blackboard binding via Ghidra)"
	)
	return -1.0
