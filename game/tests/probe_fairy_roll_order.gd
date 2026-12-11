extends SceneTree
## C3-1 / C2-05-01 regression (Cycle 3 Phase C, test-first rewrite):
## the pickpocket fairy must follow BP_PickpocketFairy_FollowActor bytecode:
##   TryPickpocketLoot (export .28, 32 stmts): GetRandomLootItem roll ->
##   JumpIfNot on fail -> falls through at stmt24 @892 to TryPickpocketKey.
##   TryPickpocketKey (export .27, 55 stmts): FindRandomItemOfCategory
##   (Item.Key) -> AuthorityAddItem -> AuthorityRemoveItem -- params are
##   (tag, stackId) only, NO chance arg: the key leg is DETERMINISTIC.
##   DropOnGroundBySource is only a move-failure disposition arg, never a
##   GotLoot=false drop: a failed roll transfers nothing.
##
## Pre-fix port bug (pinned by the old FakeGuard legs 3-4, now replaced):
## key pockets rolled the 1.0% MINOR threshold and a failed roll freed the
## fairy with the key left behind; the proxy loot path dropped the item on
## a failed roll (invented disposition).
##
## Legs (production path: REAL guard_ai via GuardScript.new(), wave5 pattern):
##   L1 loot (major tier pocket, 6.0%) forced-fail -> pocket intact, zero
##      emit, GameState loot unchanged, detection unchanged, proxy intact;
##      a later manual lift awards exactly once (no duplication).
##   L2 loot forced-pass -> awarded exactly once (double _arrive).
##   L3 key pocket, forced-fail seed @1% -> key STILL awarded exactly once
##      (GameState.has_stolen_key, carried_item_stolen count==1, pocket
##      empty, proxy freed) -- FAILS pre-fix.
##   L4 key leg seed-independence + no-randf: fairy key _arrive consumes no
##      global randf beyond the steal call itself (manual-lift control),
##      and keys award under multiple forced-fail seeds.
##   L5 minor loot leg: minor-tier pocket rolls the 1.0% MINOR threshold
##      (pass awards once; fail leaves pocket intact).
##   L6 proxy loot path (minimal double): failed roll -> interact never
##      called and the proxy is NOT dropped/detached (UE fail = no move).
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/probe_fairy_roll_order.gd
## Exits 0 when every leg passes, 1 otherwise.

var fails: int = 0
var _emit_count: int = 0
var _gs: Node = null


func _on_stolen(_item: Dictionary) -> void:
	_emit_count += 1


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func() -> void:
		printerr("PROBE_FAIRY_ROLL_ORDER TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


## First seed whose opening randf()*100 lands on the wanted side of chance.
func _seed_for(want_pass: bool, chance: float) -> int:
	for s in range(0, 40_000):
		seed(s)
		var r: float = randf() * 100.0
		if want_pass and r <= chance:
			return s
		if not want_pass and r > chance:
			return s
	return 0


## Real guard_ai fixture (wave5 pattern): GuardScript.new() under a host,
## physics off, pocket installed through the production set_carried_item API
## (rebuilds the carried proxy). Returns [host, guard, fairy].
func _make_fixture(pocket: Dictionary) -> Array:
	var host := Node3D.new()
	root.add_child(host)
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var guard: CharacterBody3D = guard_script.new() as CharacterBody3D
	host.add_child(guard)
	await process_frame
	await process_frame
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.call("set_carried_item", pocket.duplicate(true))
	guard.connect("carried_item_stolen", _on_stolen)
	var thief := Node3D.new()
	host.add_child(thief)
	thief.global_position = Vector3(5.0, 0.0, 0.0)
	var fairy_script: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy: Node = fairy_script.new()
	fairy.set("mark", guard)
	fairy.set("thief", thief)
	host.add_child(fairy)
	_emit_count = 0
	return [host, guard, fairy]


func _teardown(host: Node) -> void:
	host.queue_free()
	await process_frame
	await process_frame


func _loot_value() -> int:
	return int(_gs.get("loot_value")) if _gs != null else -1


func _run() -> void:
	await process_frame
	_gs = root.get_node_or_null("GameState")
	_check(_gs != null, "C3-1 GameState autoload reachable", "C3-1 GameState autoload MISSING")

	# Leg 1: loot pocket (major tier -> 6.0%), forced-fail roll
	# -> bytecode fallthrough to the key try finds no key (single-slot loot
	# pocket): nothing transfers, nothing drops, no dup on a later lift.
	# The authored selector is the pocket's loot TYPE (GetRandomLootItem
	# out ETATLootType), carried as tier -- never the cash value (the old
	# value>0 derivation was invented; see test_fairy_major_flag_0612).
	var cash: Dictionary = { "kind": "cash", "id": "c3f_cash1", "value": 100, "name": "Cash", "tier": "major" }
	var fx1: Array = await _make_fixture(cash)
	var guard1: Node = fx1[1]
	var fairy1: Node = fx1[2]
	var loot0: int = _loot_value()
	var det0: float = float(guard1.get("detection"))
	seed(_seed_for(false, 6.0))
	fairy1.call("_arrive")
	_check(
		(guard1.get("carried_item") as Dictionary) == cash
				and _emit_count == 0 and _loot_value() == loot0
				and float(guard1.get("detection")) == det0
				and guard1.get("_carried_node") != null,
		"C3-1 loot fail: pocket intact, zero emit/loot, detection unchanged, proxy intact",
		"C3-1 loot fail MOVED something: pocket=%s emits=%d loot %d->%d det %s->%s proxy=%s" % [
			str(guard1.get("carried_item")), _emit_count, loot0, _loot_value(),
			str(det0), str(guard1.get("detection")), str(guard1.get("_carried_node"))],
	)
	guard1.call("steal_carried_item")
	_check(
		_emit_count == 1 and _loot_value() == loot0 + 100
				and (guard1.get("carried_item") as Dictionary).is_empty(),
		"C3-1 loot fail: later manual lift awards exactly once (no duplication)",
		"C3-1 loot fail DUPLICATED: emits=%d loot %d->%d pocket=%s" % [
			_emit_count, loot0, _loot_value(), str(guard1.get("carried_item"))],
	)
	await _teardown(fx1[0] as Node)

	# Leg 2: loot pocket, forced-pass roll -> awarded exactly once.
	var fx2: Array = await _make_fixture(cash)
	var guard2: Node = fx2[1]
	var fairy2: Node = fx2[2]
	var loot2: int = _loot_value()
	seed(_seed_for(true, 6.0))
	fairy2.call("_arrive")
	fairy2.call("_arrive")
	_check(
		_emit_count == 1 and _loot_value() == loot2 + 100
				and (guard2.get("carried_item") as Dictionary).is_empty(),
		"C3-1 loot pass: awarded exactly once, pocket emptied",
		"C3-1 loot pass wrong: emits=%d loot %d->%d pocket=%s" % [
			_emit_count, loot2, _loot_value(), str(guard2.get("carried_item"))],
	)
	await _teardown(fx2[0] as Node)

	# Leg 3: key pocket, forced-FAIL seed @1% -> deterministic key leg must
	# still award exactly once (pre-fix this fails: 1% roll gates the key).
	var key_pocket: Dictionary = { "kind": "key", "id": "c3f_key_a", "value": 0, "name": "Key" }
	var fx3: Array = await _make_fixture(key_pocket)
	var guard3: Node = fx3[1]
	var fairy3: Node = fx3[2]
	seed(_seed_for(false, 1.0))
	fairy3.call("_arrive")
	fairy3.call("_arrive")
	_check(
		_emit_count == 1 and _gs != null and bool(_gs.call("has_stolen_key", "c3f_key_a"))
				and (guard3.get("carried_item") as Dictionary).is_empty()
				and guard3.get("_carried_node") == null,
		"C3-1 key fail-seed: deterministic award once (has_stolen_key, pocket empty, proxy freed)",
		"C3-1 key fail-seed KEY NOT AWARDED (1%% roll bug): emits=%d has_key=%s pocket=%s" % [
			_emit_count,
			str(_gs.call("has_stolen_key", "c3f_key_a")) if _gs != null else "no-gs",
			str(guard3.get("carried_item"))],
	)
	await _teardown(fx3[0] as Node)

	# Leg 4: key leg consumes no global randf beyond the steal itself:
	# seed identically, manual steal vs fairy _arrive, next randf must match.
	# steal_carried_item consumes no global randf (guard_ai.gd:3263 body:
	# belt icon, detection bump, NoiseBus emit, GameState add -- the only
	# guard RNG is the separate _wait_rng), so both streams stay in lockstep.
	var key_b: Dictionary = { "kind": "key", "id": "c3f_key_b", "value": 0, "name": "Key" }
	var fx4a: Array = await _make_fixture(key_b)
	var guard4a: Node = fx4a[1]
	var s4: int = _seed_for(false, 1.0)
	seed(s4)
	guard4a.call("steal_carried_item")
	var r_manual: float = randf()
	await _teardown(fx4a[0] as Node)
	var key_c: Dictionary = { "kind": "key", "id": "c3f_key_c", "value": 0, "name": "Key" }
	var fx4: Array = await _make_fixture(key_c)
	var guard4: Node = fx4[1]
	var fairy4: Node = fx4[2]
	seed(s4)
	fairy4.call("_arrive")
	var r_fairy: float = randf()
	_check(
		r_manual == r_fairy and _gs != null and bool(_gs.call("has_stolen_key", "c3f_key_c")),
		"C3-1 key leg consumes no randf (seed-independence: manual=%s fairy=%s)" % [
			str(r_manual),
			str(r_fairy),
		],
		"C3-1 key leg consumed randf or lost key: manual=%s fairy=%s emits=%d" % [
			str(r_manual), str(r_fairy), _emit_count],
	)
	await _teardown(fx4[0] as Node)

	# Leg 5: minor loot pocket (tier minor -> MINOR 1.0%).
	var minor_pocket: Dictionary = {
		"kind": "loot",
		"id": "c3f_minor",
		"value": 0,
		"name": "Trinket",
		"tier": "minor",
	}
	var fx5: Array = await _make_fixture(minor_pocket)
	var guard5: Node = fx5[1]
	var fairy5: Node = fx5[2]
	seed(_seed_for(true, 1.0))
	fairy5.call("_arrive")
	_check(
		_emit_count == 1 and (guard5.get("carried_item") as Dictionary).is_empty(),
		"C3-1 minor loot pass @1%%: awarded exactly once",
		"C3-1 minor loot pass wrong: emits=%d pocket=%s" % [
			_emit_count,
			str(guard5.get("carried_item")),
		],
	)
	await _teardown(fx5[0] as Node)
	var fx5b: Array = await _make_fixture(minor_pocket)
	var guard5b: Node = fx5b[1]
	var fairy5b: Node = fx5b[2]
	seed(_seed_for(false, 1.0))
	fairy5b.call("_arrive")
	_check(
		_emit_count == 0 and (guard5b.get("carried_item") as Dictionary) == minor_pocket,
		"C3-1 minor loot fail @1%%: pocket intact, no emit",
		"C3-1 minor loot fail MOVED something: emits=%d pocket=%s" % [
			_emit_count, str(guard5b.get("carried_item"))],
	)
	await _teardown(fx5b[0] as Node)

	# Leg 6: proxy loot path double -- failed roll drops NOTHING (bytecode:
	# DropOnGroundBySource is only a move-failure disposition, never a
	# failed-roll drop; pre-fix this leg FAILS with the proxy detached).
	var host6 := Node3D.new()
	root.add_child(host6)
	var mark6 := Node3D.new()
	host6.add_child(mark6)
	var proxy6 := LootDouble.new()
	proxy6.add_to_group("loot")
	mark6.add_child(proxy6)
	var thief6 := Node3D.new()
	host6.add_child(thief6)
	var fairy_script6: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy6: Node = fairy_script6.new()
	fairy6.set("mark", mark6)
	fairy6.set("thief", thief6)
	host6.add_child(fairy6)
	seed(_seed_for(false, 1.0))
	fairy6.call("_arrive")
	_check(
		proxy6.interact_calls == 0 and proxy6.get_parent() == mark6,
		"C3-1 proxy loot fail: no interact, proxy NOT dropped (still under mark)",
		"C3-1 proxy loot fail DROPPED item: interact=%d parent=%s (want mark)" % [
			proxy6.interact_calls, str(proxy6.get_parent())],
	)
	await _teardown(host6)

	print("PROBE_FAIRY_ROLL_ORDER_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)


class LootDouble:
	extends Node3D
	var interact_calls: int = 0
	func interact(_thief: Node) -> void:
		interact_calls += 1
