extends SceneTree
## C2-05-01 / CR457 #51 regression: the pickpocket fairy must roll BEFORE
## any transfer on the guard inventory path.
##
## UE proof (tat_dump BP_PickpocketFairy_FollowActor.TryPickpocketLoot):
## TargetInventory.GetRandomLootItem(Minor, Major Loot Chance) ->
## JumpIfNot -> AuthorityMoveLootToOtherInventory ONLY on success.
## The transfer (and every award/alert inside it) is gated by the roll;
## a failed roll moves nothing.
##
## Port bug pinned here: _arrive() called steal_carried_item() FIRST
## (awarding cash/key, freeing the proxy, alerting the guard) and only
## then rolled; the fail branch merely re-merged the pocket dict, so the
## player kept the goods on a "failed" steal AND the restored pocket
## could be stolen a second time (duplication).
##
## Legs: forced-fail roll -> mark pocket unchanged, zero awards, proxy
## intact, and a later manual lift awards exactly once (no duplication);
## forced-pass roll -> awarded exactly once. Loot pockets roll against
## the authored major threshold (6.0), key pockets against the minor
## threshold (1.0) exactly as the pre-fix derivation did -- this probe
## pins ORDER only; chance semantics stay as-is (C2-05-02 / G1 pending).
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/probe_fairy_roll_order.gd
## Exits 0 when every leg passes, 1 otherwise.

var fails: int = 0


class FakeGuard:
	extends Node3D
	var carried_item: Dictionary = {}
	var award_count: int = 0
	var loot_awarded: int = 0
	var keys_awarded: Array = []
	var proxy_freed: bool = false
	func has_carried_item() -> bool:
		return not carried_item.is_empty()
	func steal_carried_item() -> Dictionary:
		if carried_item.is_empty():
			return {}
		var s: Dictionary = carried_item.duplicate(true)
		carried_item = {}
		proxy_freed = true
		award_count += 1
		if str(s.get("kind", "")) == "key":
			var kid: String = str(s.get("id", s.get("name", "guard_key")))
			if not keys_awarded.has(kid):
				keys_awarded.append(kid)
		else:
			loot_awarded += int(s.get("value", 0))
		return s


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		printerr("PROBE_FAIRY_ROLL_ORDER TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


## First seed whose opening randf()*100 lands on the wanted side of chance.
func _seed_for(want_pass: bool, chance: float) -> int:
	for s in range(0, 40000):
		seed(s)
		var r: float = randf() * 100.0
		if want_pass and r <= chance:
			return s
		if not want_pass and r > chance:
			return s
	return 0


func _fairy_chance(fairy: Node, major: bool) -> float:
	var v: Variant = fairy.get("MAJOR_LOOT_CHANCE" if major else "MINOR_LOOT_CHANCE")
	if v == null:
		return 6.0 if major else 1.0
	return float(v)


func _make_fixture(pocket: Dictionary) -> Array:
	var host := Node3D.new()
	root.add_child(host)
	var guard := FakeGuard.new()
	guard.carried_item = pocket.duplicate(true)
	host.add_child(guard)
	var thief := Node3D.new()
	host.add_child(thief)
	thief.global_position = Vector3(5.0, 0.0, 0.0)
	var fairy_script: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	var fairy: Node = fairy_script.new()
	fairy.set("mark", guard)
	fairy.set("thief", thief)
	host.add_child(fairy)
	return [host, guard, fairy]


func _run() -> void:
	await process_frame

	# Leg 1: loot pocket, forced-fail roll -> nothing awarded, pocket intact.
	var cash: Dictionary = {"kind": "cash", "id": "cash_pocket", "value": 100}
	var fx1: Array = _make_fixture(cash)
	var guard1 = fx1[1]
	var fairy1: Node = fx1[2]
	seed(_seed_for(false, _fairy_chance(fairy1, true)))
	fairy1.call("_arrive")
	_check(
		int(guard1.award_count) == 0 and int(guard1.loot_awarded) == 0 and not bool(guard1.proxy_freed),
		"C2-05-01 loot fail: no award, proxy intact",
		"C2-05-01 loot fail AWARDED before roll: awards=%s loot=%s proxy_freed=%s" % [
			str(guard1.award_count), str(guard1.loot_awarded), str(guard1.proxy_freed)],
	)
	_check(
		(guard1.carried_item as Dictionary) == cash,
		"C2-05-01 loot fail: mark pocket unchanged",
		"C2-05-01 loot fail pocket changed: %s (want %s)" % [str(guard1.carried_item), str(cash)],
	)
	# A later successful lift must award exactly once (no duplication).
	guard1.call("steal_carried_item")
	_check(
		int(guard1.award_count) == 1 and int(guard1.loot_awarded) == 100,
		"C2-05-01 loot fail: later manual lift awards exactly once (no duplication)",
		"C2-05-01 loot fail DUPLICATED: awards=%s loot=%s (want 1/100)" % [
			str(guard1.award_count), str(guard1.loot_awarded)],
	)
	(fx1[0] as Node).queue_free()
	await process_frame
	await process_frame

	# Leg 2: loot pocket, forced-pass roll -> awarded exactly once.
	var fx2: Array = _make_fixture(cash)
	var guard2 = fx2[1]
	var fairy2: Node = fx2[2]
	seed(_seed_for(true, _fairy_chance(fairy2, true)))
	fairy2.call("_arrive")
	fairy2.call("_arrive")
	_check(
		int(guard2.award_count) == 1 and int(guard2.loot_awarded) == 100
				and (guard2.carried_item as Dictionary).is_empty(),
		"C2-05-01 loot pass: awarded exactly once, pocket emptied",
		"C2-05-01 loot pass wrong: awards=%s loot=%s pocket=%s (want 1/100/empty)" % [
			str(guard2.award_count), str(guard2.loot_awarded), str(guard2.carried_item)],
	)
	(fx2[0] as Node).queue_free()
	await process_frame
	await process_frame

	# Leg 3: key pocket, forced-fail roll -> key stays with the mark.
	var key_pocket: Dictionary = {"kind": "key", "id": "key_vault", "value": 0}
	var fx3: Array = _make_fixture(key_pocket)
	var guard3 = fx3[1]
	var fairy3: Node = fx3[2]
	seed(_seed_for(false, _fairy_chance(fairy3, false)))
	fairy3.call("_arrive")
	_check(
		int(guard3.award_count) == 0 and (guard3.keys_awarded as Array).is_empty()
				and not bool(guard3.proxy_freed)
				and (guard3.carried_item as Dictionary) == key_pocket,
		"C2-05-01 key fail: no award, pocket unchanged",
		"C2-05-01 key fail AWARDED before roll: awards=%s keys=%s pocket=%s" % [
			str(guard3.award_count), str(guard3.keys_awarded), str(guard3.carried_item)],
	)
	(fx3[0] as Node).queue_free()
	await process_frame
	await process_frame

	# Leg 4: key pocket, forced-pass roll -> key awarded exactly once.
	var fx4: Array = _make_fixture(key_pocket)
	var guard4 = fx4[1]
	var fairy4: Node = fx4[2]
	seed(_seed_for(true, _fairy_chance(fairy4, false)))
	fairy4.call("_arrive")
	_check(
		int(guard4.award_count) == 1 and (guard4.keys_awarded as Array) == ["key_vault"]
				and (guard4.carried_item as Dictionary).is_empty(),
		"C2-05-01 key pass: awarded exactly once",
		"C2-05-01 key pass wrong: awards=%s keys=%s pocket=%s" % [
			str(guard4.award_count), str(guard4.keys_awarded), str(guard4.carried_item)],
	)
	(fx4[0] as Node).queue_free()

	print("PROBE_FAIRY_ROLL_ORDER_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
