extends RefCounted
## Engine-neutral StateTree interpreter (W9-P4 S1).
##
## Semantics come from the cooked UE 5.5 assets (`guard_behavior.json`) plus the
## UE StateTree execution model; where the payload cannot prove a rule the
## comment says so and the choice is a documented port decision.
##
## WHAT THE INTERPRETER DOES
##   * keeps a stack of active frames (root .. selected leaf); a frame is
##     `{tree, state, bags}` so a `LinkedAsset` state can run another tree
##     without flattening the two;
##   * builds one parameter BAG per entered state (`bindings.state_bags`), which
##     is how a `StateParameterData` / `SharedInstanceData` binding reaches the
##     node that reads it (`bindings.resolve` walks the active frames);
##   * enters states by evaluating `enter_condition_nodes` (TRUE / FALSE /
##     UNKNOWN), then runs `TrySelectChildrenInOrder` / `TryEnterState`
##     selection;
##   * drives task instances through `bindings.task_enter(node, ctx)` /
##     `task_tick` / `task_exit` and propagates RUNNING / SUCCEEDED / FAILED /
##     UNSET up the frame stack;
##   * arbitrates transitions from every active frame: enabled, trigger match,
##     every condition TRUE, highest `EStateTreeTransitionPriority` first, then
##     deepest frame, then lowest authored transition index;
##   * handles `to_kind == "state"` (enter the target), `"Succeeded"` (the owning
##     state completes successfully) and `"Next"` (the owning state's parent
##     advances past it);
##   * queues events (`StateTreeEvent.*` tags) and matches them against
##     `RequiredEvent`; a state with `required_event_to_enter` is only entered
##     while a matching event is live, and `consume_event_on_select` (state or
##     transition) removes it so no later selection in the same tick can use it.
##
## PROVEN RULES ENCODED (citations in `build/qa/w9/p4-re-statetree.md`):
##   * priority order is `None < Low < Normal < Medium < High < Critical` (UE
##     5.5 enum values; `Medium` outranks `Normal`);
##   * all active states are candidate sources, leaf first; highest priority
##     wins, ties go to the deepest state then to authored array order;
##   * `OnStateCompleted` fires on success OR failure; `OnStateSucceeded` /
##     `OnStateFailed` are the discriminated forms;
##   * a candidate whose target cannot be selected is skipped and the next
##     candidate is considered (`ST_Subtree_Combat_ActivateAttack` state 3),
##     unless it authors `Fallback = NextSelectableSibling` (39 of 467), in which
##     case the next selectable sibling of the target is entered instead -- the
##     "if/else" idiom of this AI (`ST_Patrol` `Set Next Patrol Path Point`);
##   * a state with children that cannot select any child is not selected
##     (Epic's selection docs), so its entry is rolled back and the parent tries
##     its next sibling;
##   * a no-task state has finished its own work on entry, which is how a Group
##     waits for a child and how a no-task leaf completes at once.
##
## PORT DECISIONS (no UE reference was available for these, so they are stated
## rather than hidden):
##   1. UNKNOWN is treated like FALSE for both selection and transition
##      conditions. The interpreter never fires a transition on a condition the
##      payload cannot evaluate; every UNKNOWN is recorded in the trace.
##   2. A state whose children all fail to enter stays the active leaf instead of
##      failing its parent. A no-task state (every Group with no tasks) is
##      already "own work done" on entry, so it completes on the next pass and
##      its parent advances -- it never fails. UE's
##      `EStateTreeSelectionFallback` is `None`/`NextSelectableSibling`; the
##      payload does not carry the property, and this reading keeps the tree
##      alive rather than collapsing it when one branch cannot be entered.
##   3. EVENT GATE ORDER. A `required_event_to_enter` state must still be able to
##      see the event that selected it, so the event is consumed only AFTER the
##      target state and its children have been selected. This is forced by the
##      authored data: `ST_InvestigateStims_Guard` transition 2 both consumes
##      the event (`consume_event_on_select: true`) and targets a gated state
##      (`ST_InvestigateStims_Guard[6]`). Consuming before entry would make that
##      authored pair impossible.
##   4. An event is live for the tick that delivered it (plus any tick where a
##      caller re-pushes it). `consume_event_on_select: false` therefore means
##      "a later selection in the same tick may still use it"; the event is not
##      carried into the next tick.
##
## The interpreter is gameplay-agnostic: it never touches a Node, a transform, a
## player or an autoload. Everything observable goes through `bindings`.

const TreeModel = preload("res://src/ai/statetree/tree_model.gd")
const Bindings = preload("res://src/ai/statetree/bindings.gd")
## Frame status values (same numbering as the bindings' run status).
const RUNNING: int = 0
const RUNNING_LATENT: int = 1
const SUCCEEDED: int = 2
const FAILED: int = 3
const UNSET: int = 4
## Enter results.
const ENTER_OK: int = 0
const ENTER_FALSE: int = 1
const ENTER_UNKNOWN: int = 2
const MAX_FRAMES: int = 32

var trees: Dictionary = {}
var tree_name: String = ""
var bindings: RefCounted = null
var trace: RefCounted = null
## Merged into every trace row (the shadow runner puts the guard identity here).
var trace_context: Dictionary = {}
var frames: Array[Dictionary] = []
var pending_events: Array[Dictionary] = []
var tick_events: Array[Dictionary] = []
var time_s: float = 0.0
var ticks: int = 0
var running: bool = false
var tree_status: int = RUNNING
## Diagnostics, all measured (never reset unless `reset_stats()` is called).
var stats: Dictionary = {
	"entries": 0,
	"exits": 0,
	"transitions": 0,
	"conditions_true": 0,
	"conditions_false": 0,
	"conditions_unknown": 0,
	"tasks_entered": 0,
	"tasks_succeeded": 0,
	"tasks_failed": 0,
	"tasks_unset": 0,
	"blocks": 0,
	"unknown_enters": 0,
	"unknown_transition_votes": 0,
	"fallback_selections": 0,
	"selection_refused": 0,
	"events": 0,
	"event_gate_checks": 0,
	"event_gate_blocked": 0,
	"event_gate_enters": 0,
	"events_consumed": 0,
	"events_kept": 0,
	"max_frames": 0,
}
var visited: Dictionary = {}
var transitions_fired: Array[Dictionary] = []
var blocks: Array[Dictionary] = []
var unknown_conditions: Dictionary = {}
var _pending_transition: Dictionary = {}
var _pending_remaining: float = 0.0
var _pending_frame_key: String = ""
var _enter_depth: int = 0


## Port-only: port setup wiring tree dict + bindings/trace refs; no UE counterpart.
func setup(
	p_trees: Dictionary,
	p_tree_name: String,
	p_bindings: RefCounted,
	p_trace: RefCounted = null,
) -> void:
	trees = p_trees
	tree_name = p_tree_name
	bindings = p_bindings
	trace = p_trace


## Enter the tree's first root. Returns true when a root was selected.
## Port-only: port root entry via _enter_state over generated trees; no UE func.
func start() -> bool:
	reset_stats()
	frames.clear()
	pending_events.clear()
	tick_events.clear()
	time_s = 0.0
	ticks = 0
	tree_status = RUNNING
	running = false
	var tree: Dictionary = trees.get(tree_name, {})
	if tree.is_empty():
		_record_block("", -1, "tree", "unknown tree '%s'" % tree_name)
		return false
	var entry: int = int(tree.get("entry", -1))
	if entry < 0:
		_record_block(tree_name, -1, "tree", "tree has no entry root")
		return false
	var result: int = _enter_state(tree_name, entry)
	if result == ENTER_OK:
		running = true
		_emit({ "kind": "start", "tree": tree_name, "state": entry, "path": current_path() })
		return true
	_record_block(tree_name, entry, "enter", "root refused to enter (%s)" % _enter_name(result))
	return false


## Steam: UStateTreeComponent::SendStateTreeEvent (GameplayStateTreeModule.hpp:102)
func push_event(tag: String, payload: Dictionary = {}) -> void:
	if tag == "":
		return
	pending_events.append({ "tag": tag, "payload": payload, "t": time_s })
	stats["events"] = int(stats["events"]) + 1


## One interpreter tick. `delta` is seconds.
## Port-only: port tick driver (pending/delayed transitions, tasks, events).
func tick(delta: float) -> void:
	if not running:
		return
	ticks += 1
	time_s += delta
	tick_events = pending_events
	pending_events = []

	if not _pending_transition.is_empty():
		_pending_remaining -= delta
		if _pending_remaining <= 0.0 and _pending_frame_key == _frame_key(frames.size() - 1):
			var delayed: Dictionary = _pending_transition
			_pending_transition = {}
			_pending_frame_key = ""
			_apply_transition(delayed)
			if not running:
				return

	_tick_tasks(delta)
	_resolve_completions()

	# A completed frame is resolved by its own OnStateCompleted/Succeeded/Failed
	# transitions first, then by the parent's next-sibling selection.
	var completion_applied: bool = _collect_and_apply(_completion_candidates(), true)
	if not completion_applied and _pending_transition.is_empty():
		_resolve_terminal_fallback()
	_collect_and_apply(_tick_candidates(), false)
	_collect_and_apply(_event_candidates(), false)

	if bindings != null:
		bindings.after_tick(self)


## The current leaf path, e.g. `"ST_Guard:Root/Standard States/... -> ST_Patrol:Root"`.
## Port-only: port leaf-path formatter over frame stack + TreeModel paths.
func current_path() -> String:
	var parts: PackedStringArray = []
	for frame: Dictionary in frames:
		parts.append("%s:%s" % [str(frame.get("tree", "")), TreeModel.path_string(trees.get(str(frame.get("tree", "")), {}), int(frame.get("state", -1)))])
	return " -> ".join(parts)


## Port-only: port leaf-state accessor over interpreter frame stack.
func current_state() -> int:
	if frames.is_empty():
		return -1
	return int(frames[frames.size() - 1].get("state", -1))


## Port-only: port leaf-tree accessor over interpreter frame stack.
func current_tree() -> String:
	if frames.is_empty():
		return ""
	return str(frames[frames.size() - 1].get("tree", ""))


## Port-only: port leaf-name accessor via TreeModel over frame stack.
func current_state_name() -> String:
	if frames.is_empty():
		return ""
	var frame: Dictionary = frames[frames.size() - 1]
	return TreeModel.state_name(trees.get(str(frame["tree"]), {}), int(frame["state"]))


## Port-only: port frame-depth accessor over interpreter frame stack.
func selected_index() -> int:
	return frames.size() - 1


## Port-only: port blocked-state diagnostic (_leaf_blocked + block rows).
func is_blocked() -> bool:
	return not blocks.is_empty() and _leaf_blocked()


## Port-only: port last-block-reason accessor over diagnostic rows.
func blocked_reason() -> String:
	if blocks.is_empty():
		return ""
	return str((blocks[blocks.size() - 1] as Dictionary).get("reason", ""))


## Port-only: port stats/diagnostic reset for interpreter counters.
func reset_stats() -> void:
	for key: Variant in stats.keys():
		stats[key] = 0
	visited.clear()
	transitions_fired.clear()
	blocks.clear()
	unknown_conditions.clear()
	_pending_transition = {}
	_pending_remaining = 0.0
	_pending_frame_key = ""


# ---------------------------------------------------------------------------
# Frame stack
# ---------------------------------------------------------------------------


## Port-only: port UNSET-leaf check over frame 'own' status.
func _leaf_blocked() -> bool:
	if frames.is_empty():
		return true
	return int(frames[frames.size() - 1].get("own", RUNNING)) == UNSET


## Port-only: port frame identity string '<tree>:<state>' for pending timers.
func _frame_key(index: int) -> String:
	if index < 0 or index >= frames.size():
		return ""
	var f: Dictionary = frames[index]
	return "%s:%d" % [str(f.get("tree", "")), int(f.get("state", -1))]


## Port-only: port frame-to-tree-dict lookup over generated payload.
func _tree_of(frame: Dictionary) -> Dictionary:
	return trees.get(str(frame.get("tree", "")), {})


## Port-only: port TryEnter/TrySelect entry + linked/child rollback mechanics.
func _enter_state(tree: String, state_index: int) -> int:
	if _enter_depth > MAX_FRAMES or frames.size() >= MAX_FRAMES:
		return ENTER_UNKNOWN
	var tree_dict: Dictionary = trees.get(tree, {})
	if not TreeModel.has_state(tree_dict, state_index):
		return ENTER_FALSE
	var state: Dictionary = TreeModel.state(tree_dict, state_index)
	# `RequiredEventToEnter` (3 authored states): the state may only be selected
	# while a matching StateTreeEvent is live. Checked before the enter
	# conditions so a gated branch never even evaluates them.
	var gate: int = _event_gate(tree, state_index, true)
	if gate != ENTER_OK:
		return gate
	var result: int = _evaluate_enter_conditions(tree, state_index)
	if result != ENTER_OK:
		return result
	# A state with no tasks has finished its own work the moment it is entered;
	# its status then depends only on its selected child (or, for a leaf, on
	# nothing). That is how a Group waits for a child and how a no-task leaf
	# completes immediately -- both are load-bearing in the authored data.
	var has_tasks: bool = not (state.get("task_nodes", []) as Array).is_empty()
	# Pop any sibling frames at this depth: entering is always a replacement.
	var frame: Dictionary = {
		"tree": tree,
		"state": state_index,
		"name": str(state.get("name", "")),
		"tasks": [],
		"bags": _state_bags(tree, state_index),
		"own": RUNNING if has_tasks else SUCCEEDED,
		"child": RUNNING,
		"completion_consumed": false,
		"entered_s": time_s,
		"next_child_cursor": 0,
		"has_child": false,
	}
	frames.append(frame)
	stats["entries"] = int(stats["entries"]) + 1
	stats["max_frames"] = maxi(int(stats["max_frames"]), frames.size())
	visited[frame_key(tree, state_index, str(state.get("name", "")))] = true
	_emit({
		"kind": "enter",
		"tree": tree,
		"state": state_index,
		"name": str(state.get("name", "")),
		"path": current_path(),
		"type": str(state.get("type", "")),
	})
	_enter_tasks(frame)
	_enter_depth += 1
	# Composition: a LinkedAsset runs another asset's root; a local `Linked`
	# state runs a second root inside the same asset.
	if TreeModel.is_linked_asset(tree_dict, state_index):
		var target: String = str(state.get("linked_asset", ""))
		var target_tree: Dictionary = trees.get(target, {})
		var target_entry: int = int(target_tree.get("entry", -1))
		if target_entry >= 0:
			var linked_result: int = _enter_state(target, target_entry)
			if linked_result == ENTER_OK:
				# The link state's only child is the linked asset's root. Without
				# this the link frame looks childless, completes at once and takes
				# `OnStateCompleted -> Root` (ST_Guard "Patrolling", tick 2).
				frame["has_child"] = true
				frame["child"] = RUNNING
			else:
				_emit({ "kind": "linked_refused", "tree": target, "state": target_entry, "result": _enter_name(linked_result) })
		else:
			_record_block(tree, state_index, "link", "linked asset '%s' has no entry" % target)
	elif TreeModel.is_local_link(tree_dict, state_index):
		var local_entry: int = int(state.get("linked_state_index", -1))
		if TreeModel.has_state(tree_dict, local_entry):
			if _enter_state(tree, local_entry) == ENTER_OK:
				frame["has_child"] = true
				frame["child"] = RUNNING
	_enter_depth -= 1
	# Children: `TrySelectChildrenInOrder` selects the first child that can be
	# entered; `TryEnterState` is a leaf by construction (no children authored
	# on any of the 20 measured TryEnterState states).
	if not TreeModel.children(tree_dict, state_index).is_empty():
		var frame_index: int = frames.size() - 1
		if not _select_child_at(frame_index):
			# UE: "If a State has child States, yet none can be selected ... the
			# State will not be selected even if all its Enter Conditions passed."
			# Roll the entry back so the caller can try its next sibling.
			_exit_to(frame_index)
			stats["selection_refused"] = int(stats.get("selection_refused", 0)) + 1
			return ENTER_FALSE
	# Consume the gate event now that the whole subtree selected (port decision
	# 3). A gated child above has already used it; a later sibling cannot.
	_consume_required_event(tree, state_index)
	return ENTER_OK


## Re-run a frame's child selection starting after the currently selected child
## (`EStateTreeSelectionFallback::NextSelectableSibling`). Returns true when a
## sibling was entered.
## Port-only: port NextSelectableSibling resume-after-finished-child selection.
func _select_next_sibling(index: int, after_state: int = -1) -> bool:
	if index < 0 or index >= frames.size():
		return false
	var parent_frame: Dictionary = frames[index]
	var tree_dict: Dictionary = _tree_of(parent_frame)
	var kids: Array = TreeModel.children(tree_dict, int(parent_frame["state"]))
	# `after_state` is the state that just finished: selection resumes at the
	# sibling *after it*. Using the stored cursor instead re-enters the finished
	# child whenever a transition (not the initial selection) entered it.
	var cursor: int = int(parent_frame.get("next_child_cursor", 0))
	if after_state >= 0:
		var found: int = kids.find(after_state)
		cursor = found + 1 if found >= 0 else cursor
	while cursor < kids.size():
		var child: int = int(kids[cursor])
		cursor += 1
		parent_frame["next_child_cursor"] = cursor
		var was: int = frames.size()
		var result: int = _enter_state(str(parent_frame["tree"]), child)
		if result == ENTER_OK:
			parent_frame["has_child"] = true
			parent_frame["child"] = RUNNING
			return true
		# `_enter_state` only appends on success; truncate defensively so a
		# partial entry can never leave a stray frame behind.
		while frames.size() > was:
			frames.pop_back()
		if result == ENTER_UNKNOWN:
			stats["unknown_enters"] = int(stats["unknown_enters"]) + 1
	stats["fallback_selections"] = int(stats["fallback_selections"]) + 1
	return false


## Port-only: port TrySelectChildrenInOrder first-enterable-child selection.
func _select_child_at(index: int) -> bool:
	if index < 0 or index >= frames.size():
		return false
	var parent_frame: Dictionary = frames[index]
	var tree_dict: Dictionary = _tree_of(parent_frame)
	var kids: Array = TreeModel.children(tree_dict, int(parent_frame["state"]))
	parent_frame["next_child_cursor"] = 0
	for child: Variant in kids:
		parent_frame["next_child_cursor"] = int(parent_frame["next_child_cursor"]) + 1
		var was: int = frames.size()
		var result: int = _enter_state(str(parent_frame["tree"]), int(child))
		if result == ENTER_OK:
			parent_frame["has_child"] = true
			parent_frame["child"] = RUNNING
			return true
		while frames.size() > was:
			frames.pop_back()
		if result == ENTER_UNKNOWN:
			stats["unknown_enters"] = int(stats["unknown_enters"]) + 1
	stats["fallback_selections"] = int(stats["fallback_selections"]) + 1
	return false


## Port-only: port frame unwind + bindings.task_exit over frame stack.
func _exit_to(depth: int) -> void:
	while frames.size() > depth:
		var frame: Dictionary = frames[frames.size() - 1]
		for instance: Dictionary in frame.get("tasks", []):
			if bindings != null:
				bindings.task_exit(instance)
		frames.pop_back()
		stats["exits"] = int(stats["exits"]) + 1
		_emit({ "kind": "exit", "tree": str(frame["tree"]), "state": int(frame["state"]), "name": str(frame["name"]) })


# ---------------------------------------------------------------------------
# Conditions and tasks
# ---------------------------------------------------------------------------


## Port-only: port enter-condition aggregation over authored nodes via bindings.
func _evaluate_enter_conditions(tree: String, state_index: int, count_stats: bool = true) -> int:
	var tree_dict: Dictionary = trees.get(tree, {})
	var nodes: Array = TreeModel.state(tree_dict, state_index).get("enter_condition_nodes", [])
	var saw_unknown: bool = false
	var ctx: Dictionary = _ctx(tree, state_index, {})
	for node: Dictionary in nodes:
		var value: int = _condition(node, ctx, count_stats)
		if value == Bindings.COND_FALSE:
			return ENTER_FALSE
		if value == Bindings.COND_UNKNOWN:
			saw_unknown = true
	if saw_unknown:
		return ENTER_UNKNOWN
	return ENTER_OK


## Build the per-evaluation context handed to the bindings. `frames` is the
## live stack (read-only for bindings): `resolve()` walks it to find the frame
## that owns a `StateParameterData` bag.
## Port-only: port binding-context dict builder (live frame stack + tick/time).
func _ctx(tree: String, state_index: int, transition: Dictionary) -> Dictionary:
	return {
		"tree": tree,
		"state": state_index,
		"transition": transition,
		"tick": ticks,
		"time": time_s,
		"frames": frames,
		"interpreter": self,
	}


## Port-only: port per-state parameter-bag fetch via bindings.state_bags.
func _state_bags(tree: String, state_index: int) -> Dictionary:
	if bindings == null:
		return {}
	if not bindings.has_method("state_bags"):
		return {}
	var bags: Variant = bindings.call("state_bags", tree, state_index)
	return bags if bags is Dictionary else {}


## `{"tag": String, "payload_struct": String}` or {} for the state's
## `RequiredEventToEnter`.
## Steam: authored StateTree required_event shape (extracted/json/AI/StateTrees/,
## via guard_behavior.json tat2.guard_behavior/2)
func _required_event(tree: String, state_index: int) -> Dictionary:
	var gate: Variant = TreeModel.state(
		trees.get(tree, {}),
		state_index,
	).get("required_event_to_enter", {})
	return gate if gate is Dictionary else {}


## Index in `tick_events` of a live event with this tag, or -1. The oldest
## matching event wins (events are processed in push order).
## Port-only: port oldest-live-event lookup in tick_events queue.
func _event_index_for(tag: String) -> int:
	for i: int in range(tick_events.size()):
		if str((tick_events[i] as Dictionary).get("tag", "")) == tag:
			return i
	return -1


## Remove the oldest live event with `tag`. Returns true when one was removed;
## `stats.events_consumed` counts removals, so a state and its transition both
## asking to consume one event counts it once.
## Port-only: port oldest-event removal + consumed counter.
func _consume_event(tag: String) -> bool:
	var index: int = _event_index_for(tag)
	if index < 0:
		return false
	tick_events.remove_at(index)
	stats["events_consumed"] = int(stats["events_consumed"]) + 1
	return true


## Evaluate `RequiredEventToEnter` for one state. `commit` false is the dry run
## used by `_can_enter_deep` (no counters, no consumption). Consumption is NOT
## done here: it happens at the end of `_enter_state`, after the state's children
## have selected (port decision 3).
## Port-only: port RequiredEventToEnter gate; consume timing is port decision 3.
func _event_gate(tree: String, state_index: int, commit: bool) -> int:
	var gate: Dictionary = _required_event(tree, state_index)
	if gate.is_empty():
		return ENTER_OK
	var tag: String = str(gate.get("tag", ""))
	var index: int = _event_index_for(tag)
	if index < 0:
		if commit:
			stats["event_gate_checks"] = int(stats["event_gate_checks"]) + 1
			stats["event_gate_blocked"] = int(stats["event_gate_blocked"]) + 1
			_emit({
				"kind": "event_gate", "tree": tree, "state": state_index,
				"tag": tag, "result": "blocked",
				"reason": "required_event_to_enter has no live event",
			})
		return ENTER_UNKNOWN
	if commit:
		stats["event_gate_checks"] = int(stats["event_gate_checks"]) + 1
		stats["event_gate_enters"] = int(stats["event_gate_enters"]) + 1
		_emit({
			"kind": "event_gate", "tree": tree, "state": state_index,
			"tag": tag, "result": "entered",
			"payload_struct": str(gate.get("payload_struct", "")),
		})
	return ENTER_OK


## State-level `bConsumeEventOnSelect`: called at the end of `_enter_state`, after
## the state's own selection completed.
## Port-only: port consume-on-select after selection; timing is port decision 3.
func _consume_required_event(tree: String, state_index: int) -> void:
	var gate: Dictionary = _required_event(tree, state_index)
	if gate.is_empty():
		return
	var state: Dictionary = TreeModel.state(trees.get(tree, {}), state_index)
	if not bool(state.get("consume_event_on_select", true)):
		stats["events_kept"] = int(stats["events_kept"]) + 1
		_emit({
			"kind": "event_kept", "tag": str(gate.get("tag", "")),
			"state": state_index, "by": "state",
		})
		return
	var tag: String = str(gate.get("tag", ""))
	var removed: bool = _consume_event(tag)
	_emit({
		"kind": "event_consumed", "tag": tag,
		"state": state_index, "by": "state", "removed": removed,
	})


## Evaluate one condition INSTANCE. Returns TRUE / FALSE / UNKNOWN and records
## the node key in `unknown_conditions` when the answer is UNKNOWN.
## Port-only: port condition wrapper + UNKNOWN recording/stats.
func _condition(node: Dictionary, ctx: Dictionary, count_stats: bool = true) -> int:
	var value: int = Bindings.COND_UNKNOWN
	if bindings != null:
		value = bindings.condition_state(node, ctx)
	var node_key: String = str(node.get("key", ""))
	if value == Bindings.COND_TRUE:
		if count_stats:
			stats["conditions_true"] = int(stats["conditions_true"]) + 1
	elif value == Bindings.COND_FALSE:
		if count_stats:
			stats["conditions_false"] = int(stats["conditions_false"]) + 1
	else:
		value = Bindings.COND_UNKNOWN
		if count_stats:
			stats["conditions_unknown"] = int(stats["conditions_unknown"]) + 1
			unknown_conditions[node_key] = int(unknown_conditions.get(node_key, 0)) + 1
			_emit({
				"kind": "condition_unknown",
				"name": str(node.get("name", "")),
				"class": str(node.get("class", "")),
				"node": int(node.get("node_index", -1)),
				"key": node_key,
				"tree": str(ctx.get("tree", "")),
				"state": int(ctx.get("state", -1)),
			})
	return value


## Port-only: port task-instance creation via bindings.task_enter lifecycle.
func _enter_tasks(frame: Dictionary) -> void:
	var tree_dict: Dictionary = _tree_of(frame)
	var nodes: Array = TreeModel.state(tree_dict, int(frame["state"])).get("task_nodes", [])
	var ctx: Dictionary = _ctx(str(frame["tree"]), int(frame["state"]), {})
	var instances: Array = []
	for node: Dictionary in nodes:
		var name: String = str(node.get("name", ""))
		stats["tasks_entered"] = int(stats["tasks_entered"]) + 1
		var instance: Dictionary = {}
		if bindings != null:
			instance = bindings.task_enter(node, ctx)
		if instance.is_empty():
			instance = {
				"task": name,
				"status": UNSET,
				"state": int(frame["state"]),
				"unsupported": true,
			}
			stats["tasks_unset"] = int(stats["tasks_unset"]) + 1
			_record_block(
				str(frame["tree"]),
				int(frame["state"]),
				"task",
				"unsupported task '%s'" % name,
			)
			_emit({
				"kind": "task_block", "task": name, "state": int(frame["state"]),
				"name": str(frame["name"]), "node": int(node.get("node_index", -1)),
				"key": str(node.get("key", "")),
			})
		else:
			instance["task"] = name
			instance["state"] = int(frame["state"])
			if not instance.has("node"):
				instance["node"] = node
			if not instance.has("status"):
				instance["status"] = RUNNING
			_emit({
				"kind": "task_enter", "task": name, "state": int(frame["state"]),
				"name": str(frame["name"]),
				"node": int(node.get("node_index", -1)),
				"key": str(node.get("key", "")),
				"duration_s": instance.get("duration_s", null),
				"duration_source": str(instance.get("duration_source", "")),
				"declaration": bindings.declaration("task", name) if bindings != null else {},
			})
		instances.append(instance)
	frame["tasks"] = instances


## Port-only: port task ticking + own-status aggregation (FAILED/UNSET/done).
func _tick_tasks(delta: float) -> void:
	for frame: Dictionary in frames:
		var instances: Array = frame.get("tasks", [])
		if instances.is_empty():
			continue
		var all_done: bool = true
		var any_failed: bool = false
		var any_unset: bool = false
		for instance: Dictionary in instances:
			var status: int = int(instance.get("status", UNSET))
			if status == RUNNING or status == RUNNING_LATENT:
				status = bindings.task_tick(instance, delta) if bindings != null else UNSET
				instance["status"] = status
				if status == SUCCEEDED:
					stats["tasks_succeeded"] = int(stats["tasks_succeeded"]) + 1
					_emit({ "kind": "task_succeeded", "task": str(instance.get("task", "")), "state": int(frame["state"]) })
				elif status == FAILED:
					stats["tasks_failed"] = int(stats["tasks_failed"]) + 1
			if status == FAILED:
				any_failed = true
			elif status == UNSET:
				any_unset = true
				all_done = false
			elif status != SUCCEEDED:
				all_done = false
		if any_failed:
			frame["own"] = FAILED
		elif any_unset:
			frame["own"] = UNSET
		elif all_done:
			frame["own"] = SUCCEEDED


## Propagate child status upward and resolve frames that completed. Completed
## frames are left in place for one tick so their own transitions can fire; the
## `_completion_candidates` pass then consumes them.
## Port-only: port child-to-parent completion propagation over frame stack.
func _resolve_completions() -> void:
	for i: int in range(frames.size() - 1, -1, -1):
		var frame: Dictionary = frames[i]
		var own: int = int(frame.get("own", RUNNING))
		var child: int = int(frame.get("child", RUNNING))
		# A parent must not inherit a completion that has not been resolved yet:
		# the completed child owns the first shot at its OnStateCompleted
		# transitions, and only after those are consumed may the status travel up.
		# Without this, ST_Patrol's `Patrol` completes on the same tick as its
		# `Set Next Patrol Path Point` child and exits the whole sub-tree.
		var child_pending: bool = false
		if i + 1 < frames.size():
			var child_frame: Dictionary = frames[i + 1]
			var child_status_raw: int = int(child_frame.get("status", RUNNING))
			if (child_status_raw == SUCCEEDED or child_status_raw == FAILED) \
					and not bool(child_frame.get("completion_consumed", false)):
				child_pending = true
		var status: int = RUNNING
		if own == FAILED or child == FAILED:
			status = FAILED
		elif own == UNSET:
			status = UNSET
		elif child_pending:
			status = RUNNING
		elif own == SUCCEEDED and (child == SUCCEEDED or not bool(frame.get("has_child", false))):
			status = SUCCEEDED
		if status != RUNNING and status != RUNNING_LATENT:
			frame["status"] = status
			if i == 0:
				tree_status = status
			else:
				(frames[i - 1] as Dictionary)["child"] = status
		else:
			frame["status"] = RUNNING


## No transition consumed the completed frame: advance the parent's selection
## past it (`NextSelectableSibling`), or finish the tree when it is the root.
## Port-only: port completed-frame fallback (next sibling or tree finish).
func _resolve_terminal_fallback() -> void:
	for i: int in range(frames.size() - 1, -1, -1):
		var frame: Dictionary = frames[i]
		var status: int = int(frame.get("status", RUNNING))
		if ((status != SUCCEEDED and status != FAILED)
				or bool(frame.get("completion_consumed", false))):
			continue
		frame["completion_consumed"] = true
		var parent_status: int = status
		var completed_state: int = int(frame["state"])
		_exit_to(i)
		if i - 1 >= 0 and i - 1 < frames.size():
			var parent: Dictionary = frames[i - 1]
			parent["has_child"] = false
			parent["child"] = parent_status
			var advanced: bool = _select_next_sibling(i - 1, completed_state)
			_emit({"kind": "fallback", "status": parent_status, "advanced": advanced,
				"parent": int(parent["state"]), "cursor": int(parent.get("next_child_cursor", -1))})
		else:
			tree_status = parent_status
			running = false
		return


# ---------------------------------------------------------------------------
# Transitions
# ---------------------------------------------------------------------------


## Port-only: port OnState* completion-transition collection over frames.
func _completion_candidates() -> Array:
	var out: Array = []
	for i: int in range(frames.size() - 1, -1, -1):
		var frame: Dictionary = frames[i]
		var status: int = int(frame.get("status", RUNNING))
		if status != SUCCEEDED and status != FAILED:
			continue
		if bool(frame.get("completion_consumed", false)):
			continue
		var trigger_ok: String = "OnStateCompleted"
		if status == SUCCEEDED:
			trigger_ok = "OnStateSucceeded"
		var tree_dict: Dictionary = _tree_of(frame)
		for tr: Dictionary in TreeModel.state(
			tree_dict,
			int(frame["state"]),
		).get("transitions", []):
			var trigger: String = str(tr.get("trigger", ""))
			if trigger != "OnStateCompleted" and trigger != trigger_ok:
				continue
			out.append({ "frame": i, "transition": tr })
	return out


## Port-only: port OnTick-transition collection over active frames.
func _tick_candidates() -> Array:
	var out: Array = []
	for i: int in range(frames.size()):
		var frame: Dictionary = frames[i]
		var tree_dict: Dictionary = _tree_of(frame)
		for tr: Dictionary in TreeModel.state(
			tree_dict,
			int(frame["state"]),
		).get("transitions", []):
			if str(tr.get("trigger", "")) == "OnTick":
				out.append({ "frame": i, "transition": tr })
	return out


## Port-only: port OnEvent collection via bindings.event_matches verdicts.
func _event_candidates() -> Array:
	var out: Array = []
	if tick_events.is_empty():
		return out
	for i: int in range(frames.size()):
		var frame: Dictionary = frames[i]
		var tree_dict: Dictionary = _tree_of(frame)
		for tr: Dictionary in TreeModel.state(
			tree_dict,
			int(frame["state"]),
		).get("transitions", []):
			if str(tr.get("trigger", "")) != "OnEvent":
				continue
			for event: Dictionary in tick_events:
				var matched: int = Bindings.COND_FALSE
				if bindings != null:
					matched = bindings.event_matches(tr, event)
				if matched == Bindings.COND_TRUE:
					out.append({ "frame": i, "transition": tr, "event": event })
					break
	return out


## Port-only: port transition arbitration (priority/deepest/index, delays).
func _collect_and_apply(candidates: Array, completion_pass: bool) -> bool:
	if candidates.is_empty() or not running:
		return false
	# Highest priority first; ties go to the deepest active state (the docs walk
	# leaf -> root), then to authored array order ("the first transition ...").
	var ordered: Array = candidates.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: Dictionary = a["transition"]
		var tb: Dictionary = b["transition"]
		if int(ta.get("priority_rank", 0)) != int(tb.get("priority_rank", 0)):
			return int(ta.get("priority_rank", 0)) > int(tb.get("priority_rank", 0))
		if int(a["frame"]) != int(b["frame"]):
			return int(a["frame"]) > int(b["frame"])
		return int(ta.get("index", 0)) < int(tb.get("index", 0)))
	var unmet: Array = []
	var unavailable: Array = []
	for candidate: Dictionary in ordered:
		var tr: Dictionary = candidate["transition"]
		if not bool(tr.get("enabled", true)):
			continue
		var frame_index: int = int(candidate["frame"])
		if frame_index < 0 or frame_index >= frames.size():
			continue
		var frame: Dictionary = frames[frame_index]
		var verdict: Dictionary = _evaluate_transition_conditions(tr, frame)
		if not bool(verdict["ok"]):
			if not (verdict["unmet"] as Array).is_empty():
				unmet.append({ "transition": int(tr.get("index", -1)), "state": int(frame["state"]), "unmet": verdict["unmet"] })
			continue
		# "The first Transition that succeeds **and leads to State selection** is
		# selected." A candidate whose target cannot be entered is skipped and the
		# next candidate is considered -- proven by ST_Subtree_Combat_ActivateAttack
		# state 3, which has two condition-less OnTick transitions into
		# enter-conditioned states.
		if str(tr.get("to_kind", "")) == "state":
			var owner_tree: String = str(frame.get("tree", ""))
			var target: int = int(tr.get("to_state_index", -1))
			if not _can_select_target(owner_tree, target, str(tr.get("fallback", "None"))):
				unavailable.append({
					"transition": int(tr.get("index", -1)), "state": int(frame["state"]),
					"target": target, "fallback": str(tr.get("fallback", "None")),
				})
				continue
		if float(tr.get("delay_s", 0.0)) > 0.0 and not completion_pass:
			if not _pending_transition.is_empty() \
					and int(_pending_transition.get("index", -1)) == int(tr.get("index", -2)) \
					and _pending_frame_key == _frame_key(frame_index):
				# Already counting down: re-arming every tick would reset the timer
				# and the delay could never elapse.
				return false
			_pending_transition = tr
			_pending_remaining = float(tr.get("delay_s", 0.0))
			_pending_frame_key = _frame_key(frame_index)
			_emit({ "kind": "transition_armed", "transition": int(tr.get("index", -1)), "delay_s": _pending_remaining })
			return false
		_apply_transition(tr)
		if candidate.has("event"):
			_after_event_transition(tr, candidate["event"])
		return true
	if not unmet.is_empty() or not unavailable.is_empty():
		_emit({
			"kind": "transition_unmet",
			"pass": "completion" if completion_pass else "tick",
			"candidates": unmet,
			"unavailable": unavailable,
		})
	# Nothing applied: `_resolve_terminal_fallback` owns the frame now. Marking it
	# consumed here would leave the parent with child=SUCCEEDED and no next
	# sibling selected, so the parent would complete instead of advancing.
	return false


## Consumption happens after the target state has been entered (port decision 3
## in the header): a gated target must still see the event that selected it.
## `consume_event_on_select: false` leaves it live for a later selection in the
## same tick and is counted in `stats.events_kept`.
## Port-only: port post-entry event consumption; ordering is port decision 3.
func _after_event_transition(tr: Dictionary, event: Dictionary) -> void:
	var tag: String = str(event.get("tag", ""))
	if bool(tr.get("consume_event_on_select", true)):
		var consumed: bool = _consume_event(tag)
		_emit({
			"kind": "event_consumed", "tag": tag,
			"transition": int(tr.get("index", -1)),
			"removed": consumed,
		})
	else:
		stats["events_kept"] = int(stats["events_kept"]) + 1
		_emit({
			"kind": "event_kept", "tag": tag,
			"transition": int(tr.get("index", -1)),
		})


## Port-only: port transition-condition verdict + unmet/UNKNOWN diagnostics.
func _evaluate_transition_conditions(tr: Dictionary, frame: Dictionary) -> Dictionary:
	var unmet: Array = []
	var ctx: Dictionary = _ctx(str(frame.get("tree", "")), int(frame.get("state", -1)), tr)
	for node: Dictionary in tr.get("condition_nodes", []):
		var value: int = _condition(node, ctx)
		if value != Bindings.COND_TRUE:
			unmet.append({
				"name": str(node.get("name", "")),
				"key": str(node.get("key", "")),
				"node": int(node.get("node_index", -1)),
				"result": "true" if value == Bindings.COND_TRUE else ("false" if value == Bindings.COND_FALSE else "unknown"),
			})
			if value == Bindings.COND_UNKNOWN:
				stats["unknown_transition_votes"] = int(stats["unknown_transition_votes"]) + 1
	return { "ok": unmet.is_empty(), "unmet": unmet }


## Port-only: port transition application (state/Succeeded/Next) + fired log.
func _apply_transition(tr: Dictionary) -> bool:
	stats["transitions"] = int(stats["transitions"]) + 1
	var owner_state: int = int(tr.get("state", -1))
	var to_kind: String = str(tr.get("to_kind", ""))
	var fired: Dictionary = {
		"transition": int(tr.get("index", -1)),
		"from_state": owner_state,
		"trigger": str(tr.get("trigger", "")),
		"priority": str(tr.get("priority", "")),
		"to_kind": to_kind,
		"to_state": str(tr.get("to_state", "")),
		"to_state_index": int(tr.get("to_state_index", -1)),
		"fallback": str(tr.get("fallback", "None")),
	}
	transitions_fired.append(fired)
	_emit({ "kind": "transition", "chosen": fired, "path": current_path() })
	# Find the owning frame (deepest frame whose tree AND state match the owner).
	# Matching on the state index alone picks the wrong tree whenever a
	# LinkedAsset is active and both trees have a state with that index.
	var owner_tree_name: String = str(tr.get("tree", ""))
	var owner_frame: int = -1
	for i: int in range(frames.size() - 1, -1, -1):
		var candidate: Dictionary = frames[i]
		if int(candidate.get("state", -1)) != owner_state:
			continue
		if owner_tree_name != "" and str(candidate.get("tree", "")) != owner_tree_name:
			continue
		owner_frame = i
		break
	if owner_frame < 0:
		owner_frame = frames.size() - 1
	var owner_tree: String = str((frames[owner_frame] as Dictionary).get("tree", tree_name)) if owner_frame < frames.size() else tree_name
	if to_kind == "state":
		var target: int = int(tr.get("to_state_index", -1))
		if not TreeModel.has_state(trees.get(owner_tree, {}), target):
			_record_block(owner_tree, owner_state, "transition", "target %d missing" % target)
			return false
		var entered: int = _select_target(owner_tree, target, str(tr.get("fallback", "None")))
		if entered < 0:
			_record_block(
				owner_tree,
				target,
				"transition",
				"target refused (fallback %s)" % str(tr.get("fallback", "None")),
			)
			return false
		fired["entered_state"] = entered
		return true
	# Succeeded / Next: the owning frame's status is already SUCCEEDED; exit its
	# subtree and let the parent select the next sibling.
	if owner_frame < frames.size():
		var parent_index: int = owner_frame - 1
		_exit_to(owner_frame)
		if to_kind == "Next" and parent_index >= 0 and parent_index < frames.size():
			(frames[parent_index] as Dictionary)["has_child"] = false
			(frames[parent_index] as Dictionary)["child"] = RUNNING
			_select_next_sibling(parent_index, owner_state)
		elif parent_index >= 0:
			(frames[parent_index] as Dictionary)["child"] = SUCCEEDED
			(frames[parent_index] as Dictionary)["has_child"] = false
		else:
			tree_status = SUCCEEDED
	return true


## Viability of a transition target, honouring the authored
## `Fallback == NextSelectableSibling` (39 of 467 transitions). The check is
## recursive over the child chain because `_enter_state` also selects the
## target's first enterable child: a target whose own conditions pass but whose
## children cannot be selected would otherwise be declared viable, then fail
## after the stack had been exited.
## Port-only: port dry-run target viability incl. sibling fallback check.
func _can_select_target(tree_name: String, target: int, fallback: String) -> bool:
	if _can_enter_deep(tree_name, target, 0):
		return true
	if fallback != "NextSelectableSibling":
		return false
	var tree_dict: Dictionary = trees.get(tree_name, {})
	var parent: int = TreeModel.parent_index(tree_dict, target)
	if parent < 0:
		return false
	var kids: Array = TreeModel.children(tree_dict, parent)
	var pos: int = kids.find(target)
	if pos < 0:
		return false
	for i: int in range(pos + 1, kids.size()):
		if _can_enter_deep(tree_name, int(kids[i]), 0):
			return true
	return false


## Dry run of `_enter_state`: enter conditions, then the first enterable child
## (and a linked asset's root). No tasks run and nothing is mutated; bindings are
## deterministic inside a tick, so a true answer commits on the real call.
## Port-only: port dry-run enterability walk (conditions/linked/children).
func _can_enter_deep(tree_name: String, state_index: int, depth: int) -> bool:
	if depth > 16:
		return false
	# A dry run: check the gate, never consume the event it finds.
	if _event_gate(tree_name, state_index, false) != ENTER_OK:
		return false
	if _evaluate_enter_conditions(tree_name, state_index, false) != ENTER_OK:
		return false
	var tree_dict: Dictionary = trees.get(tree_name, {})
	if TreeModel.is_linked_asset(tree_dict, state_index):
		var linked: String = str(TreeModel.state(tree_dict, state_index).get("linked_asset", ""))
		var entry: int = int((trees.get(linked, {}) as Dictionary).get("entry", -1))
		return entry < 0 or _can_enter_deep(linked, entry, depth + 1)
	if TreeModel.is_local_link(tree_dict, state_index):
		var local: int = int(TreeModel.state(tree_dict, state_index).get("linked_state_index", -1))
		return local < 0 or _can_enter_deep(tree_name, local, depth + 1)
	var kids: Array = TreeModel.children(tree_dict, state_index)
	if kids.is_empty():
		return true
	for child: Variant in kids:
		if _can_enter_deep(tree_name, int(child), depth + 1):
			return true
	return false


## Exit to the target's deepest active ancestor, then enter the target -- or, when
## it cannot be selected and `Fallback == NextSelectableSibling`, the first
## selectable sibling after it (the "if/else" idiom of this AI: ST_Patrol's
## `Set Next Patrol Path Point -> Has Broken Location?`). Returns the entered
## state index, or -1.
## Port-only: port exit-to-ancestor + enter target/sibling-fallback mechanics.
func _select_target(tree_name: String, target: int, fallback: String) -> int:
	var depth: int = _ancestor_depth(tree_name, target)
	_exit_to(depth)
	# The target may already be the active frame at `depth-1` -- an ancestor
	# transition, or a self-transition (71 authored transitions). Appending it
	# again would duplicate the frame and grow the stack on every fire, so the
	# re-entry REPLACES it: pop the target and its subtree, then enter it fresh
	# (tasks re-enter, selection re-runs). The stack depth is unchanged.
	if depth > 0 and depth - 1 < frames.size():
		var active: Dictionary = frames[depth - 1]
		if int(active.get("state", -1)) == target and str(active.get("tree", "")) == tree_name:
			_exit_to(depth - 1)
			if _enter_state(tree_name, target) != ENTER_OK:
				return -1
			_link_parent_child(depth - 1)
			return target
	if _enter_state(tree_name, target) == ENTER_OK:
		_link_parent_child(depth)
		return target
	if fallback != "NextSelectableSibling":
		return -1
	var tree_dict: Dictionary = trees.get(tree_name, {})
	var parent: int = TreeModel.parent_index(tree_dict, target)
	if parent < 0:
		return -1
	var kids: Array = TreeModel.children(tree_dict, parent)
	var pos: int = kids.find(target)
	if pos < 0:
		return -1
	for i: int in range(pos + 1, kids.size()):
		var sibling: int = int(kids[i])
		if _enter_state(tree_name, sibling) == ENTER_OK:
			_link_parent_child(depth)
			return sibling
	return -1


## Index one past the deepest active frame that is an ancestor of (or equal to)
## `target` in `tree_name`.
## Port-only: port ancestor-chain depth lookup over TreeModel parents.
func _ancestor_depth(tree_name: String, target: int) -> int:
	var tree_dict: Dictionary = trees.get(tree_name, {})
	var chain: Dictionary = {}
	var cursor: int = target
	var hops: int = 0
	while cursor >= 0 and hops < 64:
		chain[cursor] = true
		cursor = TreeModel.parent_index(tree_dict, cursor)
		hops += 1
	for i: int in range(frames.size() - 1, -1, -1):
		var frame: Dictionary = frames[i]
		if str(frame.get("tree", "")) != tree_name:
			continue
		if chain.has(int(frame.get("state", -1))):
			return i + 1
	return 0


## Port-only: port parent has_child/child-status relink after entry.
func _link_parent_child(depth: int) -> void:
	if depth - 1 >= 0 and depth - 1 < frames.size():
		var parent: Dictionary = frames[depth - 1]
		parent["has_child"] = true
		parent["child"] = RUNNING


## Port-only: port deduped block diagnostic rows + trace emit.
func _record_block(tree: String, state_index: int, kind: String, reason: String) -> void:
	stats["blocks"] = int(stats["blocks"]) + 1
	var row: Dictionary = {
		"tree": tree,
		"state": state_index,
		"kind": kind,
		"reason": reason,
		"t": time_s,
		"tick": ticks,
	}
	# Keep one row per (state, kind, reason): a 60 Hz block would otherwise grow
	# without bound and say the same thing.
	for existing: Dictionary in blocks:
		if (int(existing.get("state", -1)) == state_index
				and str(existing.get("reason", "")) == reason):
			existing["count"] = int(existing.get("count", 1)) + 1
			return
	row["count"] = 1
	blocks.append(row)
	_emit({ "kind": "block", "tree": tree, "state": state_index, "block": kind, "reason": reason })


## Port-only: port trace-row enrichment (tick/time/context) to trace sink.
func _emit(row: Dictionary) -> void:
	if trace == null:
		return
	row["tick"] = ticks
	row["t"] = time_s
	row["interpreter"] = tree_name
	for key: Variant in trace_context.keys():
		row[key] = trace_context[key]
	trace.push(row)


## Port-only: port enter-result label formatter (ok/false/unknown).
func _enter_name(result: int) -> String:
	match result:
		ENTER_OK:
			return "ok"
		ENTER_FALSE:
			return "false"
		ENTER_UNKNOWN:
			return "unknown"
	return "?"


## Port-only: port visited-set key formatter '<tree>/<idx>/<name>'.
static func frame_key(tree: String, state_index: int, state_name: String) -> String:
	return "%s/%d/%s" % [tree, state_index, state_name]
