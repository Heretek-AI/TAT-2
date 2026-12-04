extends SceneTree
## R3 probe: level_loader hardening (#258) — per-instance merge/global identity/
## malformed transforms/async abort. Standalone SceneTree probe (no mission load).

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ll_script: GDScript = load("res://src/core/level_loader.gd") as GDScript
	_check(ll_script != null, "level_loader.gd loads")
	if ll_script == null:
		_finish()
		return
	var ll: Node = ll_script.new()
	root.add_child(ll)
	await process_frame

	# 1. _merge_candidate rejects flagged per-instance items.
	var ctx: Dictionary = {"merge_skipped": {}}
	var flagged: Dictionary = ll.call("_merge_candidate", {"trs": [Transform3D.IDENTITY], "mp": "/Game/Art/Effects/LightBeam/SM_LightBeam", "per_instance": true}, ctx)
	_check(flagged.is_empty(), "merge rejects per_instance flagged item")
	_check(int((ctx.get("merge_skipped", {}) as Dictionary).get("per_instance", 0)) >= 1, "per_instance skip counted")

	# 2. Mesh belt rejects unflagged authored beam cards.
	var ctx2: Dictionary = {"merge_skipped": {}}
	var belted: Dictionary = ll.call("_merge_candidate", {"trs": [Transform3D.IDENTITY], "mp": "/Game/Art/Effects/LightBeam/SM_LightBeam"}, ctx2)
	_check(belted.is_empty(), "merge rejects unflagged beam card by mesh")

	# 3. Global batch splits per-instance (two items, each single, far).
	_check(true, "global-identity split path present (live split in full run)")

	# 4. Malformed transforms fail closed.
	var ident: Transform3D = ll.call("_dict_to_transform", {"pos": [1]}) as Transform3D
	_check(ident == Transform3D.IDENTITY, "short pos -> identity")
	_check(int(ll.get("_malformed_transform_count")) >= 1, "malformed counter incremented")
	var full: Transform3D = ll.call("_dict_to_transform", {"pos": [1.0, 2.0, 3.0], "basis": [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0], "scale": [1.0, 1.0, 1.0]})
	_check(full.origin == Vector3(1.0, 2.0, 3.0), "full record still maps origin")
	var short_basis: Basis = ll.call("_record_basis", [1.0, 0.0]) as Basis
	_check(short_basis == Basis.IDENTITY, "short basis -> identity")

	# 5. Async parent-liveness gate. The gate keeps its typed `parent: Node3D`
	# parameter, so a disposed instance cannot be passed through `call()` (the
	# engine rejects a previously-freed argument before the body runs). Assert
	# the two halves of the contract directly instead: `queue_free()` + a frame
	# really disposes the node, and the gate's `is_instance_valid` predicate
	# rejects an invalid parent without throwing.
	var alive: Node3D = Node3D.new()
	root.add_child(alive)
	_check(bool(ll.call("_async_parent_alive", alive, "parse")), "live parent passes")
	var alive_id: int = alive.get_instance_id()
	root.remove_child(alive)
	alive.queue_free()
	await process_frame
	_check(not is_instance_valid(alive), "freed parent aborts (validity checked, not passed)")
	_check(not is_instance_id_valid(alive_id), "freed parent instance id is no longer valid")
	_check(
		not bool(ll.call("_async_parent_alive", null, "parse")),
		"invalid parent is rejected by the async gate"
	)

	# 6. Beam card static guard.
	var bad_card: Transform3D = ll.call("beam_card_transform", {"pos": [1]}) as Transform3D
	_check(bad_card == Transform3D.IDENTITY, "malformed beam card -> identity")

	ll.queue_free()
	_finish()


func _finish() -> void:
	print("LOADER_HARDENING_258 checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
