extends Node
## Wave-2 T05 fresh probe (disposable; owner rule: suites untrusted).
## Run: godot --headless --path . res://tests/probe_wave2_t05.tscn
## (scene run, not --script: autoload globals GameState/NoiseBus must be
## registered for depended scripts (loot_container/loot_stash/hud) to compile)
## Asserts shipped semantics directly against the live facades:
##  - lockpick level->difficulty identity (DA difficulty == lock level),
##    first-match selector (native FUN_145093fb0 first-match return),
##  - facade exposes ALL tracks (no tracks[0] truncation),
##  - jam damage = CT_LockpickDamage constant extrapolation (40 at 5/6),
##  - HUD _pick_lockpick_tracks = facade first-match variation tracks,
##  - container bucket pick is RNG (no position hash): same marker yields
##    varying picks over repeated draws; tier_entry fallback untouched,
##  - stash policy bound to shipped JSON fields (else multi-use, no
##    invented 1-use): a fresh stash deposits twice when no authored
##    uses field exists; uses_remaining_text still honours authored counts.
## Exits 0 with PROBE-PASS when every leg holds; else prints PROBE-FAIL legs.

const LockpickTable := preload("res://src/interact/lockpick_table.gd")
const LootContainerScript := preload("res://src/interact/loot_container.gd")
const LootStashScript := preload("res://src/interact/loot_stash.gd")
const HudScript := preload("res://src/ui/hud.gd")

var failures: Array[String] = []


func _ready() -> void:
	# Scene run: autoloads are live; two frames let registries settle.
	await get_tree().process_frame
	await get_tree().process_frame
	print("[probe] wave2-t05 start")
	_lockpick_legs()
	_hud_legs()
	_bucket_legs()
	_stash_legs()
	if failures.is_empty():
		print("PROBE-PASS all legs")
		get_tree().quit(0)
	else:
		print("PROBE-FAIL %d leg(s): %s" % [failures.size(), ", ".join(failures)])
		get_tree().quit(1)


func check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   ", label)
	else:
		failures.append(label)
		print("  FAIL ", label)


func _lockpick_legs() -> void:
	print("[probe] lockpick legs")
	var table: Dictionary = LockpickTable.lockpick_table()
	var by_diff: Dictionary = table.get("variations_by_difficulty", {})
	check(not by_diff.is_empty(), "lockpick table loaded")

	# Identity offset + first-match: level L resolves to difficulty L,
	# variant 0 (native first match, FUN_145093fb0 scans and returns the
	# first DifficultyLevel == complexityLevel entry). variant_index must
	# not rotate the pick.
	for lvl: int in [0, 1, 2, 3, 4, 5]:
		var v: Dictionary = LockpickTable.minigame_variation_for_level(lvl, 0)
		var want_list: Array = by_diff.get(str(lvl), []) as Array
		var want: Dictionary = want_list[0] if not want_list.is_empty() else {}
		# Generated variation rows carry only "tracks" (difficulty is the
		# group key), so identity is proven by equality with the first
		# entry of the same-numbered difficulty group.
		check(v == want, "level %d -> difficulty %d first match (identity)" % [lvl, lvl])
		var v7: Dictionary = LockpickTable.minigame_variation_for_level(lvl, 7)
		check(v7 == want, "level %d variant_index 7 still first match" % lvl)

	# No tracks[0] truncation: the composed variation carries every
	# authored track of the first-match variation.
	for lvl: int in [2, 3, 4, 5]:
		var tracks: Array = (LockpickTable.minigame_variation_for_level(lvl, 0)).get("tracks", [])
		var want_tracks: Array = (((by_diff.get(str(lvl), []) as Array)[0]) as Dictionary).get("tracks", [])
		check(tracks.size() == want_tracks.size() and tracks.size() > 1,
			"level %d facade tracks %d == authored %d (no truncation)"
			% [lvl, tracks.size(), want_tracks.size()])

	# minigame_tracks_for_level (post-fix whole-array surface) agrees.
	# Called via an instance so this probe still parses pre-fix (a direct
	# static call to a not-yet-existing function aborts the whole script).
	var lt_inst: Object = LockpickTable.new()
	for lvl: int in [2, 4, 5]:
		var want2: Array = (((by_diff.get(str(lvl), []) as Array)[0]) as Dictionary).get("tracks", [])
		if lt_inst.has_method("minigame_tracks_for_level"):
			var tracks2_v: Variant = lt_inst.call("minigame_tracks_for_level", lvl, 0)
			var tracks2: Array = tracks2_v as Array if tracks2_v is Array else []
			check(tracks2 == want2, "level %d minigame_tracks_for_level == authored tracks" % lvl)
		else:
			check(
				false,
				"level %d minigame_tracks_for_level exists (facade whole-array surface)" % lvl,
			)

	# Jam damage: CT constant extrapolation — keys 1..4 authored (5/10/20/
	# 40), Pre/PostInfinityExtrap = RCCE_Constant, so eval(0)=5 and
	# eval(5)=eval(6)=40 (never the invented doubling 80/160).
	check(LockpickTable.jam_damage_for_level(1) == 5.0, "jam lv1 == 5")
	check(LockpickTable.jam_damage_for_level(4) == 40.0, "jam lv4 == 40")
	check(LockpickTable.jam_damage_for_level(5) == 40.0,
		"jam lv5 == 40 (constant extrap, not invented 80), got %s" % str(LockpickTable.jam_damage_for_level(5)))
	check(LockpickTable.jam_damage_for_level(6) == 40.0,
		"jam lv6 == 40 (constant extrap, not invented 160), got %s" % str(LockpickTable.jam_damage_for_level(6)))
	check(LockpickTable.jam_damage_for_level(0) == 5.0, "jam lv0 == 5 (pre-constant)")


func _hud_legs() -> void:
	print("[probe] hud legs")
	var hud: Object = HudScript.new()
	hud.call("_load_lockpick_db")
	var table: Dictionary = LockpickTable.lockpick_table()
	var by_diff: Dictionary = table.get("variations_by_difficulty", {})
	for lvl: int in [0, 2, 4, 5]:
		var hud_tracks: Array = hud.call("_pick_lockpick_tracks", lvl)
		var want: Array = (((by_diff.get(str(lvl), []) as Array)[0]) as Dictionary).get("tracks", [])
		check(hud_tracks == want,
			"hud level %d tracks == facade first-match authored tracks (%d)"
			% [lvl, want.size()])
	hud.free()


func _bucket_legs() -> void:
	print("[probe] bucket legs")
	var tables: Dictionary = LootContainerScript.loot_tables()
	var buckets: Dictionary = tables.get("buckets", {})
	var bucket: Array = (buckets.get("minor", {}) as Dictionary).get("classes", [])
	check(not bucket.is_empty(), "minor bucket loaded (n=%d)" % bucket.size())
	if bucket.size() < 2:
		return
	# No position hash: the same marker must not always pick the same
	# class. A hash (pure function of pos/order/size) collapses to one
	# index at fixed pos/order; shipped bucket weights are duplicates in
	# the class list, picked (native TATContainerSpawnerComponent,
	# STILL_UNVERIFIED body) — the port draws uniformly over the list.
	var seen: Dictionary = {}
	for i: int in range(40):
		seen[LootContainerScript.bucket_index(Vector3(3.25, 1.5, -7.75), 0, bucket.size())] = true
	check(seen.size() > 1,
		"bucket pick varies at fixed pos/order (RNG; got %d distinct of %d)"
		% [seen.size(), bucket.size()])


func _stash_legs() -> void:
	print("[probe] stash legs")
	# Shipped-fields policy: containers.json stash row carries no
	# uses field in the extracted dump, and loot_settings.json stash
	# defaults carry none either; the producer-invented stash_uses/
	# one_use/uses_per_stash fields bind only when they mirror an
	# extracted field. Behavioural leg: without an authored uses field
	# the stash must NOT be one-use-invented — re-depositing after a
	# first successful deposit succeeds again (multi-use default).
	GameState.carried_loot.clear()
	GameState.carried_loot.append({ "value": 45, "is_quest_item": false })
	GameState.stashed_loot_value = 0
	var host := Node3D.new()
	get_tree().root.add_child(host)
	var first: Dictionary = LootStashScript.deposit_all(host)
	GameState.carried_loot.clear()
	GameState.carried_loot.append({ "value": 30, "is_quest_item": false })
	# Per-stash uses are container state: thread the first result's
	# uses_left into the second deposit exactly as loot_container does.
	var second: Dictionary = LootStashScript.deposit_all(host, int(first.get("uses_left", 1)))
	check(bool(first.get("ok", false)), "first deposit ok")
	check(not bool(first.get("ok", false)) or int(first.get("uses_left", 0)) != 0,
		"first deposit does not spend the stash to zero (authored uses unbound: -1 or >0), uses_left=%s"
		% str(first.get("uses_left", "<none>")))
	check(bool(second.get("ok", false)),
		"second deposit also ok (no invented one-use), reason=%s" % str(second.get("reason", "")))
	# Authored-count surface stays honest: explicit uses_left is honoured.
	var spent: Dictionary = LootStashScript.deposit_all(host, 0)
	check(not bool(spent.get("ok", true)) and str(spent.get("reason", "")) == "spent",
		"explicit uses_left=0 still declines (authored count honoured)")
	check(LootStashScript.uses_remaining_text(2) == "2 Uses Remaining",
		"uses_remaining_text honours authored count")
	host.queue_free()
