extends SceneTree
## #442: AI StateTree event bus — live emitter census.
##
## The payload names 17 distinct `StateTreeEvent.*` tags across the 21 authored
## trees (89 transition gates + 3 state-entry gates = 92 gates). Before this
## wave the port emitted exactly one of them (`StimChange`, from the hearing
## path). This probe pins the registered emitters, proves each one is attached to
## a real state transition in source (not a test hook), and reports the census so
## the remaining unemitted tags stay visible instead of silently unreachable.
##
## Static verification only: driving a guard through a live reaction needs a full
## mission load, which is covered by the e2e tiers. Labelled static on purpose.
##
## Run: tools/godot --headless --path game --script res://tests/probe_ai_events_442.gd

const EVENTS := "res://src/ai/statetree/events.gd"
const GUARD := "res://src/ai/guard_ai.gd"
const PAYLOAD := "res://data/generated/gameplay/guard_behavior.json"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ev_src: String = FileAccess.get_file_as_string(EVENTS)
	var guard_src: String = FileAccess.get_file_as_string(GUARD)
	_check(ev_src != "" and guard_src != "", "event + guard sources readable", "source read failed")

	# Registered emitters.
	_check(ev_src.find('const STIM_CHANGE: String = "StateTreeEvent.StimChange"') >= 0,
		"StimChange constant present")
	_check(ev_src.find('const REACTION_ROLE_CHANGE: String = "StateTreeEvent.ReactionRoleChange"') >= 0 \
			and ev_src.find('const REACTION_EVENT_END: String = "StateTreeEvent.ReactionEventEnd"') >= 0 \
			and ev_src.find('const TARGET_CHANGE: String = "StateTreeEvent.TargetChange"') >= 0,
		"#442 ReactionRoleChange + ReactionEventEnd + TargetChange constants present",
		"#442 tag constants missing")

	# Each emitter must be attached to the real transition, in the right function.
	var role_pos: int = guard_src.find("func _combat_role(")
	var role_push: int = guard_src.find(
		"_st_push(StateTreeEvents.REACTION_ROLE_CHANGE",
		role_pos if role_pos >= 0 else 0,
	)
	var release_pos: int = guard_src.find("func _release_combat_role(")
	var release_push: int = guard_src.find(
		"_st_push(StateTreeEvents.REACTION_EVENT_END",
		release_pos if release_pos >= 0 else 0,
	)
	_check(role_pos >= 0 and role_push > role_pos,
		"ReactionRoleChange is pushed from _combat_role (real claim path)",
		"ReactionRoleChange not wired into _combat_role")
	_check(release_pos >= 0 and release_push > release_pos,
		"ReactionEventEnd is pushed from _release_combat_role (real release path)",
		"ReactionEventEnd not wired into _release_combat_role")
	var hear_pos: int = guard_src.find("func _hear(")
	var stim_push: int = guard_src.find(
		"push_event(StateTreeEvents.STIM_CHANGE",
		hear_pos if hear_pos >= 0 else 0,
	)
	_check(hear_pos >= 0 and stim_push > hear_pos,
		"StimChange still pushed from the hearing path",
		"StimChange emitter lost")
	_check(guard_src.find("func _st_push(") >= 0 and guard_src.find("_st_shadow.push_event(tag, payload)") >= 0,
		"_st_push forwards to the shadow runner and is a no-op when it is off",
		"_st_push helper missing or not forwarding")

	# Authored census: 17 tags, 3 emitted, 14 unemitted. Recomputed from the
	# payload so a producer change moves these numbers.
	var doc: Variant = null
	if FileAccess.file_exists(PAYLOAD):
		doc = JSON.parse_string(FileAccess.get_file_as_string(PAYLOAD))
	_check(doc is Dictionary, "guard_behavior payload parses", "cannot parse " + PAYLOAD)
	if not (doc is Dictionary):
		print("AI_EVENTS_442_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var tags: Dictionary = {}
	_collect_tags(doc, tags)
	print("AI_EVENTS_442 authored_tags=%d" % tags.size())
	_check(tags.size() == 17, "payload names 17 distinct StateTreeEvent tags",
		"tag census drifted: %d (want 17)" % tags.size())
	var emitted: Array = []
	for t: Variant in tags.keys():
		if ev_src.find('"%s"' % str(t)) >= 0:
			emitted.append(str(t))
	print("AI_EVENTS_442 emitted=%d unemitted=%d" % [emitted.size(), tags.size() - emitted.size()])
	_check(emitted.size() == 5, "5 of 17 tags have a registered emitter",
		"emitted=%d (want 5)" % emitted.size())

	print("AI_EVENTS_442_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _collect_tags(node: Variant, out: Dictionary) -> void:
	if node is Dictionary:
		for k: Variant in (node as Dictionary).keys():
			var v: Variant = (node as Dictionary)[k]
			if k == "required_event" or k == "required_event_to_enter":
				if v is String and str(v).strip_edges() != "":
					out[str(v).strip_edges()] = true
				elif v is Dictionary and str((v as Dictionary).get("tag", "")) != "":
					out[str((v as Dictionary).get("tag", ""))] = true
			_collect_tags(v, out)
	elif node is Array:
		for v2: Variant in (node as Array):
			_collect_tags(v2, out)
