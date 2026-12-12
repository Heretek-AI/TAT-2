extends RefCounted
## Suite 90 (W7S-S2): save v8 (save_schema/loot_schema/last_match/
## pending_payout), payout migration and idempotency, and the major-loot mesh
## contract (one instance, authored-off point light stays off).
##
## Save objects are created outside the autoload tree so the developer save is
## only touched by the deliberate write/load round-trip at the end; the
## autoload's data + user:// file are snapshotted and restored.

const SaveScript := preload("res://src/core/save_system.gd")
const LootItemScript := preload("res://src/interact/loot_item.gd")
const LOOT_ACTORS_PATH := "res://data/generated/gameplay/loot_actors.json"

var _save_snap: Dictionary = {}


func run(host: Node) -> Array[String]:
	var problems: Array[String] = []
	_save_snap = (SaveSystem.data as Dictionary).duplicate(true)
	_check_defaults(problems)
	_check_normaliser(problems)
	_check_idempotent_bank(problems)
	_check_free_play_bank(problems)
	_check_historical_replay(problems)
	_check_padded_replay(problems)
	_check_ledger_migration(problems)
	_check_ledger_corrupt(problems)
	_check_ledger_cap(problems)
	_check_ledger_eviction_detail(problems)
	_check_carried_overflow(problems)
	_check_pending_recovery(problems)
	_check_migration(problems)
	await _check_major_mesh(host, problems)
	# Put the developer save back exactly as this suite found it.
	SaveSystem.data = _save_snap
	SaveSystem.write_save()
	return problems


func _expect(problems: Array[String], cond: bool, msg: String) -> void:
	if not cond:
		problems.append(msg)


func _new_save() -> Node:
	var sv: Node = SaveScript.new() as Node
	sv.set("data", sv.call("_defaults"))
	return sv


func _read_json(res_path: String) -> Variant:
	if not FileAccess.file_exists(res_path):
		return null
	var f: FileAccess = FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _payout(match_id: String, money: int, free_play: bool = false) -> Dictionary:
	return {
		"match_id": match_id,
		"mission_id": "Mission.Guildhall.VaultHeist",
		"contract_order": 2,
		"map_id": "guildhall",
		"outcome": "escape",
		"original": 1000,
		"kept": 1000,
		"stashed": 250,
		"reward": 1000,
		"score": 1250,
		"money_taken": money,
		"stealth_mult": 1.25,
		"capture": false,
		"free_play": free_play,
		"applied": false,
		"banked": 0,
		"carried": [],
	}


# --------------------------------------------------------------- defaults ---
func _check_defaults(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	# RE-N-03: assert the *persisted number*, not the constant it is stamped
	# from — comparing against SaveScript.SAVE_SCHEMA_VERSION cannot catch a
	# schema bump. This literal must be updated deliberately with the bump.
	var persisted_save_schema: int = int(data.get("save_schema", 0))
	_expect(
		problems,
		persisted_save_schema == 8,
		"90.1 save_schema != 8 (persisted %d)" % persisted_save_schema,
	)
	var persisted_loot_schema: int = int(data.get("loot_schema", 0))
	_expect(
		problems,
		persisted_loot_schema == 1,
		"90.2 loot_schema != 1 (persisted %d)" % persisted_loot_schema,
	)
	_expect(problems, data.get("last_match") is Dictionary, "90.3 last_match missing")
	_expect(problems, data.get("pending_payout") is Dictionary, "90.4 pending_payout missing")
	var blank: Dictionary = sv.call("_normalise_payout", {})
	for key: String in ["match_id", "original", "kept", "stashed", "reward", "score", "money_taken", "applied", "banked", "carried"]:
		_expect(problems, blank.has(key), "90.5 default payout missing %s" % key)
	sv.free()
	print("PASS: 90 save schema (v8 root stamp, loot schema 1, payout records)")


# ------------------------------------------------------------- normaliser ---
func _check_normaliser(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var dirty: Dictionary = {
		"match_id": "m-dirty",
		"original": "1000",
		"kept": -5.0,
		"stashed": 250.0,
		"reward": 1000,
		"score": 1250,
		"money_taken": 2500,
		"stealth_mult": 1.25,
		"capture": "yes",
		"free_play": false,
		"applied": true,
		"banked": 2500,
		"evil_key": 99,
		"carried": [
			{
				"name": "Purse",
				"value": 45,
				"tier": "minor",
				"slot_cost": 1,
				"is_quest_item": false,
				"evil": 1,
			},
			{ "name": "Bad", "value": 10, "tier": "not_a_tier", "slot_cost": 999 },
			"not-a-dict",
		],
	}
	var clean: Dictionary = sv.call("_normalise_payout", dirty)
	_expect(problems, not clean.has("evil_key"), "90.6 normaliser minted an unknown payout key")
	_expect(
		problems,
		int(clean.get("original", -1)) == 0,
		"90.7 string original was coerced instead of dropped",
	)
	_expect(problems, int(clean.get("kept", -1)) == 0, "90.8 negative kept survived")
	_expect(problems, bool(clean.get("capture", true)) == false, "90.9 non-bool capture survived")
	var carried: Array = clean.get("carried", []) as Array
	_expect(problems, carried.size() == 2, "90.10 carried normaliser did not drop the non-dict")
	if carried.size() == 2:
		_expect(
			problems,
			not (carried[0] as Dictionary).has("evil"),
			"90.11 carried minted an unknown key",
		)
		_expect(
			problems,
			str((carried[1] as Dictionary).get("tier", "")) == "minor",
			"90.12 bad carried tier not reset",
		)

	# A merge cannot mint root keys or payout keys.
	var merged: Node = _new_save()
	merged.call("_merge_validated", {
		"totally_new": 1,
		"last_match": { "mint": 2, "match_id": "m1" },
		"pending_payout": { "mint": 3, "match_id": "m2", "money_taken": 500 },
	})
	var mdata: Dictionary = merged.get("data") as Dictionary
	_expect(problems, not mdata.has("totally_new"), "90.13 merge minted an unknown root key")
	var lm: Dictionary = mdata.get("last_match", {}) as Dictionary
	var pp: Dictionary = mdata.get("pending_payout", {}) as Dictionary
	_expect(
		problems,
		not lm.has("mint") and not pp.has("mint"),
		"90.14 merge minted an unknown payout key",
	)
	_expect(
		problems,
		str(pp.get("match_id", "")) == "m2" and int(pp.get("money_taken", 0)) == 500,
		"90.15 pending payout fields did not merge",
	)
	sv.free()
	merged.free()
	print("PASS: 90 payout normaliser (typed, bounded, no unknown-key minting)")


# ------------------------------------------------------------ idempotency ---
func _check_idempotent_bank(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 0
	var first: Dictionary = sv.call("bank_payout", _payout("match-1", 2500))
	_expect(problems, bool(first.get("applied", false)), "90.16 first payout not applied")
	_expect(
		problems,
		int(data.get("currency", -1)) == 2500,
		"90.17 first payout banked %d != 2500" % int(data.get("currency", -1)),
	)
	var second: Dictionary = sv.call("bank_payout", _payout("match-1", 2500))
	_expect(problems, not bool(second.get("applied", true)), "90.18 duplicate payout applied twice")
	_expect(
		problems,
		str(second.get("reason", "")) == "duplicate",
		"90.19 duplicate reason != duplicate",
	)
	_expect(
		problems,
		int(data.get("currency", -1)) == 2500,
		"90.20 duplicate payout changed currency",
	)
	var last: Dictionary = sv.call("get_last_match")
	_expect(
		problems,
		str(last.get("match_id", "")) == "match-1" and bool(last.get("applied", false)),
		"90.21 last_match not recorded",
	)
	_expect(
		problems,
		int(last.get("original", 0)) == 1000 and int(last.get("kept", 0)) == 1000 and int(last.get("stashed", 0)) == 250 and int(last.get("money_taken", 0)) == 2500,
		"90.22 Original/Kept/Stashed/MoneyTaken not persisted",
	)
	var pending: Dictionary = sv.call("get_pending_payout")
	_expect(
		problems,
		str(pending.get("match_id", "")) == "",
		"90.23 pending payout not cleared after banking",
	)
	sv.free()
	print("PASS: 90 idempotent payout (match_id key, last_match fields)")


func _check_free_play_bank(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 123
	var result: Dictionary = sv.call("bank_payout", _payout("free-1", 1500, true))
	_expect(problems, bool(result.get("applied", false)), "90.24 free-play payout not recorded")
	# Sprint Wave-3 W2 (audit 07 P0, KF104): free play banks the haul.
	# The old £0 pin encoded the refuted deliberate-zero.
	_expect(
		problems,
		int(result.get("banked", -1)) == 1500,
		"90.25 free play banked %d != 1500 (KF104)" % int(result.get("banked", -1)),
	)
	_expect(
		problems,
		int(data.get("currency", -1)) == 1623,
		"90.26 free play currency 123+1500 != 1623",
	)
	var last: Dictionary = sv.call("get_last_match")
	_expect(
		problems,
		bool(last.get("free_play", false)) and int(last.get("money_taken", 0)) == 1500,
		"90.27 free-play record fields wrong",
	)
	sv.free()
	print("PASS: 90 free play banks haul (KF104)")


# --------------------------------- F-ALPHA-01 historical replay guard ---
# last_match alone re-mints a historical id (A->B->A); the bounded applied
# ledger must reject every already-banked id, not just the most recent one.
func _check_historical_replay(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	_expect(
		problems,
		data.has("applied_matches") and data.get("applied_matches") is Array,
		"90.48 defaults lack the applied_matches ledger",
	)
	data["currency"] = 0
	var first_a: Dictionary = sv.call("bank_payout", _payout("hist-A", 100))
	_expect(problems, bool(first_a.get("applied", false)), "90.49 first A not applied")
	var first_b: Dictionary = sv.call("bank_payout", _payout("hist-B", 200))
	_expect(problems, bool(first_b.get("applied", false)), "90.50 B not applied")
	_expect(
		problems,
		int(data.get("currency", -1)) == 300,
		"90.51 A+B banked %d != 300" % int(data.get("currency", -1)),
	)
	var replay_a: Dictionary = sv.call("bank_payout", _payout("hist-A", 100))
	_expect(
		problems,
		not bool(replay_a.get("applied", true)),
		"90.52 historical replay of A applied again",
	)
	_expect(
		problems,
		str(replay_a.get("reason", "")) == "duplicate",
		"90.53 historical replay reason=%s (want duplicate)" % str(replay_a.get("reason", "")),
	)
	_expect(
		problems,
		int(data.get("currency", -1)) == 300,
		"90.54 historical replay changed currency to %d" % int(data.get("currency", -1)),
	)
	var ledger: Array = sv.call("get_applied_match_ids")
	_expect(
		problems,
		ledger.has("hist-A") and ledger.has("hist-B"),
		"90.55 ledger missing banked ids: %s" % str(ledger),
	)
	sv.free()
	print("PASS: 90 historical replay rejected (A->B->A banks 300, replay is duplicate)")


# ----------------- F-ALPHA-01 padded match_id canonicalization ---
# _normalise_payout must strip match_id the same way the ledger does, so an
# exact padded-ID replay hits the duplicate guard instead of re-banking.
func _check_padded_replay(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 0
	var first: Dictionary = sv.call("bank_payout", _payout("  pad-1  ", 100))
	_expect(problems, bool(first.get("applied", false)), "90.74 padded first bank not applied")
	_expect(
		problems,
		str(first.get("match_id", "")) == "pad-1",
		"90.75 padded id not canonicalized: %s" % str(first.get("match_id", "")),
	)
	var replay: Dictionary = sv.call("bank_payout", _payout("  pad-1  ", 100))
	_expect(
		problems,
		not bool(replay.get("applied", true)),
		"90.76 exact padded-ID replay applied again",
	)
	_expect(
		problems,
		str(replay.get("reason", "")) == "duplicate",
		"90.77 padded replay reason=%s (want duplicate)" % str(replay.get("reason", "")),
	)
	_expect(
		problems,
		int(data.get("currency", -1)) == 100,
		"90.78 padded replay changed currency to %d" % int(data.get("currency", -1)),
	)
	# Overlong id with whitespace AT the truncation boundary: the canonical
	# form strips, cuts to 96, then strips again, identically on the record
	# and ledger paths, so the exact replay is still a duplicate (not a
	# second bank under a shifted cut). Here the cut lands on the space,
	# so the canonical id is the 95-char strip.
	var long_raw: String = "Q".repeat(95) + " " + "R".repeat(10)
	var first_long: Dictionary = sv.call("bank_payout", _payout(long_raw, 50))
	_expect(
		problems,
		bool(first_long.get("applied", false)),
		"90.79 overlong boundary id not banked",
	)
	_expect(
		problems,
		str(first_long.get("match_id", "")).length() == 95,
		"90.80 boundary id not canonicalized to 95-char strip: %d" % str(first_long.get("match_id", "")).length(),
	)
	var replay_long: Dictionary = sv.call("bank_payout", _payout(long_raw, 50))
	_expect(
		problems,
		not bool(replay_long.get("applied", true)),
		"90.81 overlong boundary replay applied again",
	)
	_expect(
		problems,
		str(replay_long.get("reason", "")) == "duplicate",
		"90.82 boundary replay reason=%s (want duplicate)" % str(replay_long.get("reason", "")),
	)
	_expect(
		problems,
		int(data.get("currency", -1)) == 150,
		"90.83 boundary replay changed currency to %d" % int(data.get("currency", -1)),
	)
	sv.free()
	print("PASS: 90 padded match_id replay rejected (canonicalized, duplicate)")


# ------------------------- F-ALPHA-01 ledger migration / backfill ---
func _check_ledger_migration(problems: Array[String]) -> void:
	# A pre-ledger save (only last_match) upgrades without double-bank or loss.
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 500
	data.erase("applied_matches")
	data["last_match"] = { "match_id": "legacy-1", "money_taken": 400, "applied": true, "banked": 400 }
	var changed: bool = bool(sv.call("_migrate_save_schema"))
	_expect(problems, changed, "90.56 ledger migration did not report a change")
	var ledger: Array = sv.call("get_applied_match_ids")
	_expect(
		problems,
		ledger == ["legacy-1"],
		"90.57 migration did not backfill the banked id: %s" % str(ledger),
	)
	_expect(problems, int(data.get("currency", 0)) == 500, "90.58 migration touched currency")
	var replay: Dictionary = sv.call("bank_payout", _payout("legacy-1", 400))
	_expect(problems, not bool(replay.get("applied", true)), "90.59 migrated id re-banked")
	_expect(
		problems,
		str(replay.get("reason", "")) == "duplicate",
		"90.60 migrated replay reason=%s (want duplicate)" % str(replay.get("reason", "")),
	)
	_expect(
		problems,
		int(data.get("currency", 0)) == 500,
		"90.61 migrated replay changed currency to %d" % int(data.get("currency", 0)),
	)
	# A staged-but-never-applied id must NOT enter the ledger, or its first
	# real bank would be rejected as a duplicate (upgrade loss).
	var sv2: Node = _new_save()
	var data2: Dictionary = sv2.get("data") as Dictionary
	data2["currency"] = 0
	data2.erase("applied_matches")
	data2["last_match"] = { "match_id": "staged-1", "money_taken": 400, "applied": false, "banked": 0 }
	sv2.call("_migrate_save_schema")
	var ledger2: Array = sv2.call("get_applied_match_ids")
	_expect(
		problems,
		not ledger2.has("staged-1"),
		"90.62 unapplied id entered the ledger: %s" % str(ledger2),
	)
	var first: Dictionary = sv2.call("bank_payout", _payout("staged-1", 400))
	_expect(
		problems,
		bool(first.get("applied", false)),
		"90.63 first bank of a never-applied id rejected",
	)
	_expect(
		problems,
		int(data2.get("currency", -1)) == 400,
		"90.64 first bank landed %d != 400" % int(data2.get("currency", -1)),
	)
	sv.free()
	sv2.free()
	print("PASS: 90 ledger migration (pre-ledger saves backfill without double-bank or loss)")


# ------------------------------- F-ALPHA-01 corrupt ledger fail-closed ---
func _check_ledger_corrupt(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 700
	data["last_match"] = { "match_id": "good-1", "money_taken": 100, "applied": true, "banked": 100 }
	data["applied_matches"] = "garbage-not-an-array"
	# The trusted last_match record still anchors the guard: fail closed.
	var dup: Dictionary = sv.call("bank_payout", _payout("good-1", 100))
	_expect(
		problems,
		not bool(dup.get("applied", true)),
		"90.65 corrupt ledger fail-open: re-banked an applied id",
	)
	_expect(
		problems,
		str(dup.get("reason", "")) == "duplicate",
		"90.66 corrupt-ledger replay reason=%s (want duplicate)" % str(dup.get("reason", "")),
	)
	_expect(
		problems,
		int(data.get("currency", 0)) == 700,
		"90.67 corrupt-ledger replay changed currency to %d" % int(data.get("currency", 0)),
	)
	# ...but a genuinely fresh id still banks: corruption must not brick saves.
	var fresh: Dictionary = sv.call("bank_payout", _payout("good-2", 50))
	_expect(
		problems,
		bool(fresh.get("applied", false)),
		"90.68 corrupt ledger bricked a fresh bank",
	)
	_expect(
		problems,
		int(data.get("currency", 0)) == 750,
		"90.69 fresh bank after corruption landed %d != 750" % int(data.get("currency", 0)),
	)
	sv.free()
	print("PASS: 90 corrupt ledger fails closed (anchored duplicate, fresh ids still bank)")


# ------------------------------------ F-ALPHA-01 ledger bound / eviction ---
func _check_ledger_cap(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	for i: int in range(140):
		sv.call("_ledger_append", "cap-%d" % i)
	var ledger: Array = sv.call("get_applied_match_ids")
	_expect(problems, ledger.size() == 128, "90.70 ledger size=%d (want cap 128)" % ledger.size())
	_expect(
		problems,
		not ledger.has("cap-0") and not ledger.has("cap-11"),
		"90.71 oldest ids were not evicted first",
	)
	_expect(
		problems,
		ledger.has("cap-12") and ledger.has("cap-139"),
		"90.72 newest ids missing after eviction: tail=%s" % str(ledger.slice(-3)),
	)
	sv.call("_ledger_append", "")
	_expect(
		problems,
		sv.call("get_applied_match_ids").size() == 128,
		"90.73 blank id entered the ledger",
	)
	sv.free()
	print("PASS: 90 ledger bound (128 newest kept, oldest evicted first, blanks ignored)")


# --------------------------------------- #99 ledger eviction metric/alert ---
# An eviction is data, not silence: every evicted id is counted and the most
# recent one is named, queryable through ledger_eviction_detail(). 140 appends
# past the 128 cap evict exactly 12 (cap-0..cap-11, oldest first).
func _check_ledger_eviction_detail(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var before: Dictionary = sv.call("ledger_eviction_detail") as Dictionary
	_expect(problems, int(before.get("total", -1)) == 0 and str(before.get("last_id", "?")) == "",
		"90.84 fresh save carries eviction history: %s" % str(before))
	for i: int in range(140):
		sv.call("_ledger_append", "evict-%d" % i)
	var detail: Dictionary = sv.call("ledger_eviction_detail") as Dictionary
	_expect(
		problems,
		int(detail.get("total", -1)) == 12,
		"90.85 evicted total=%s (want 12)" % str(detail.get("total", "")),
	)
	_expect(problems, str(detail.get("last_id", "")) == "evict-11",
		"90.86 last evicted id=%s (want evict-11, oldest-first)" % str(detail.get("last_id", "")))
	# The backfill path counts too: an oversize hand-edited ledger normalises
	# down to the cap and records the drop in the same counters.
	var data: Dictionary = sv.get("data") as Dictionary
	var oversized: Array = []
	for i: int in range(135):
		oversized.append("bulk-%d" % i)
	data["applied_matches"] = oversized
	sv.call("get_applied_match_ids")
	var after_backfill: Dictionary = sv.call("ledger_eviction_detail") as Dictionary
	_expect(problems, int(after_backfill.get("total", -1)) == 12 + 7,
		"90.87 backfill eviction not counted: total=%s (want 19)" % str(after_backfill.get("total", "")))
	_expect(problems, str(after_backfill.get("last_id", "")) == "bulk-0",
		"90.88 backfill oldest evicted id=%s (want bulk-0)" % str(after_backfill.get("last_id", "")))
	sv.free()
	print("PASS: 90 ledger eviction is counted and named (append + backfill)")


# ----------------------------------------- #99 carried-overflow signal ---
# The record caps carried entries at 64; the live bag (12 authored slots) can
# never reach it, so a truncation means a hand-crafted record. The drop warns
# and counts through carried_overflow_detail() instead of truncating silently.
func _check_carried_overflow(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 0
	var before: Dictionary = sv.call("carried_overflow_detail") as Dictionary
	_expect(problems, int(before.get("total", -1)) == 0 and int(before.get("last_dropped", -1)) == 0,
		"90.89 fresh save carries overflow history: %s" % str(before))
	var big: Dictionary = _payout("big-1", 100)
	var entries: Array = []
	for i: int in range(70):
		entries.append({ "name": "Trinket %d" % i, "value": 10, "tier": "minor", "slot_cost": 1 })
	big["carried"] = entries
	var result: Dictionary = sv.call("bank_payout", big)
	_expect(
		problems,
		bool(result.get("applied", false)),
		"90.90 oversize-carried payout not applied",
	)
	var last: Dictionary = sv.call("get_last_match") as Dictionary
	_expect(problems, (last.get("carried", []) as Array).size() == 64,
		"90.91 carried record size=%d (want cap 64)" % (last.get("carried", []) as Array).size())
	var overflow: Dictionary = sv.call("carried_overflow_detail") as Dictionary
	_expect(problems, int(overflow.get("total", -1)) == 6 and int(overflow.get("last_dropped", -1)) == 6,
		"90.92 overflow not counted: %s (want total=6 last_dropped=6)" % str(overflow))
	# A capped-or-smaller bank truncates nothing and resets last_dropped while
	# keeping the cumulative total.
	var small: Dictionary = sv.call("bank_payout", _payout("small-1", 50))
	_expect(problems, bool(small.get("applied", false)), "90.93 follow-up payout not applied")
	var settled: Dictionary = sv.call("carried_overflow_detail") as Dictionary
	_expect(problems, int(settled.get("total", -1)) == 6 and int(settled.get("last_dropped", -1)) == 0,
		"90.94 follow-up did not settle last_dropped: %s (want total=6 last_dropped=0)" % str(settled))
	sv.free()
	print("PASS: 90 carried overflow warns and counts (64 cap, cumulative total)")


# --------------------------------------------------------- crash recovery ---
func _check_pending_recovery(problems: Array[String]) -> void:
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["currency"] = 100
	var staged: Dictionary = sv.call("stage_pending_payout", _payout("crash-1", 700))
	_expect(problems, not bool(staged.get("applied", true)), "90.28 staged payout marked applied")
	_expect(
		problems,
		int(sv.call("get_pending_payout").get("money_taken", 0)) == 700,
		"90.29 staged payout not pending",
	)
	# A fresh save object load_save()s the file staged above: the pending
	# record is settled exactly once. W9-P1: the staged profile has no completed
	# contract, so the authored FTUE floor (5,000) applies before the 700 lands:
	# 5,000 + 700 = 5,700. The +700 delta is the settle assertion; the payout
	# composition is unchanged.
	var reloaded: Node = SaveScript.new() as Node
	reloaded.set("data", reloaded.call("_defaults"))
	reloaded.call("load_save")
	var rdata: Dictionary = reloaded.get("data") as Dictionary
	_expect(
		problems,
		int(rdata.get("currency", -1)) == 5700,
		"90.30 crash recovery banked %d != 5700 (5000 FTUE floor + 700)" % int(rdata.get("currency", -1)),
	)
	_expect(
		problems,
		str(reloaded.call("get_last_match").get("match_id", "")) == "crash-1",
		"90.31 recovery did not record last_match",
	)
	_expect(
		problems,
		str(reloaded.call("get_pending_payout").get("match_id", "")) == "",
		"90.32 recovery left the pending record",
	)
	reloaded.call("load_save")
	var rdata2: Dictionary = reloaded.get("data") as Dictionary
	_expect(
		problems,
		int(rdata2.get("currency", -1)) == 5700,
		"90.33 second load double-banked the pending payout",
	)
	sv.free()
	reloaded.free()
	print("PASS: 90 pending payout recovery (settled once on reload)")


# ------------------------------------------------------------- migration ---
func _check_migration(problems: Array[String]) -> void:
	# A pre-v8 in-memory record (stamp 0) upgrades in one pass and stamps 8/1.
	var sv: Node = _new_save()
	var data: Dictionary = sv.get("data") as Dictionary
	data["save_schema"] = 0
	data["loot_schema"] = 0
	data["currency"] = 900
	data["last_match"] = { "match_id": "old", "original": 5, "evil": 1 }
	data["pending_payout"] = { "match_id": "old-pending", "money_taken": 0, "evil": 2 }
	var changed: bool = bool(sv.call("_migrate_save_schema"))
	_expect(problems, changed, "90.34 migration did not report a change")
	_expect(
		problems,
		int(data.get("save_schema", 0)) == 8 and int(data.get("loot_schema", 0)) == 1,
		"90.35 migration did not stamp 8/1",
	)
	var lm: Dictionary = data.get("last_match", {}) as Dictionary
	var pp: Dictionary = data.get("pending_payout", {}) as Dictionary
	_expect(
		problems,
		not lm.has("evil") and not pp.has("evil"),
		"90.36 migration kept unknown payout keys",
	)
	_expect(
		problems,
		str(lm.get("match_id", "")) == "old",
		"90.37 migration lost the last match id",
	)
	var again: bool = bool(sv.call("_migrate_save_schema"))
	_expect(problems, not again, "90.38 migration was not one-shot")
	_expect(problems, int(data.get("currency", 0)) == 900, "90.39 migration touched currency")
	# A newer forward stamp is never downgraded.
	data["save_schema"] = 9
	sv.call("_migrate_save_schema")
	_expect(
		problems,
		int(data.get("save_schema", 0)) == 9,
		"90.40 migration downgraded a newer save_schema",
	)
	sv.free()
	print("PASS: 90 save migration (pre-v8 -> v8, one-shot, no unknown keys)")


# ------------------------------------------------------------ major mesh ---
func _check_major_mesh(host: Node, problems: Array[String]) -> void:
	var actors_data: Variant = _read_json(LOOT_ACTORS_PATH)
	var faberge: Dictionary = {}
	if actors_data is Dictionary:
		var actors: Variant = (actors_data as Dictionary).get("actors", {})
		if actors is Dictionary:
			faberge = (actors as Dictionary).get("BP_LootActor_Major_FabergeEgg_C", {}) as Dictionary
	var mesh: String = str(faberge.get("mesh_res", ""))
	_expect(problems, mesh != "" and FileAccess.file_exists(mesh), "90.41 major loot mesh missing")
	if mesh == "":
		return
	var nodes: Array[Node] = []
	for i: int in range(2):
		var item: Node = LootItemScript.new() as Node
		item.set("loot_tier", "major")
		item.set("is_quest_item", false)
		item.set("value", 1000)
		item.set("item_name", "Jeweled Egg")
		item.set("display_name", "Jeweled Egg")
		item.set("mesh_path", mesh)
		item.set("carry_mesh_path", str(faberge.get("carry_mesh_res", "")))
		item.set("is_large_carry", bool(faberge.get("is_large_carry", false)))
		host.add_child(item)
		nodes.append(item)
	await host.get_tree().process_frame

	for idx: int in range(nodes.size()):
		var item: Node = nodes[idx]
		var root: Node3D = item.get("visual_root") as Node3D
		_expect(problems, root != null, "90.42 major visual root missing")
		if root == null:
			continue
		# Exactly one instantiated visual (never a duplicated GLB instance).
		_expect(
			problems,
			root.get_child_count() == 1,
			"90.43 major loot spawned %d visual roots (expected 1)" % root.get_child_count(),
		)
		var meshes: Array[int] = [0]
		var lights: Array[int] = [0]
		_count_render_nodes(root, meshes, lights)
		_expect(problems, meshes[0] >= 1, "90.44 major loot has no MeshInstance3D")
		# BP_LootActor_Major_FabergeEgg authors PointLight bVisible=false; the
		# port spawns no light for loot, so the authored-off indicator stays off.
		_expect(
			problems,
			lights[0] == 0,
			"90.45 major loot spawned %d authored-off light(s)" % lights[0],
		)
		var carry_mesh: String = str(item.get("carry_mesh_path"))
		_expect(problems, carry_mesh != "", "90.46 major loot carry mesh not applied")
		_expect(
			problems,
			not bool(item.get("is_large_carry")),
			"90.47 Faberge wrongly flagged large carry",
		)
		item.queue_free()
	await host.get_tree().process_frame
	print("PASS: 90 major loot mesh (one instance per item, zero authored-off lights)")


func _count_render_nodes(node: Node, meshes: Array[int], lights: Array[int]) -> void:
	if node is MeshInstance3D:
		meshes[0] += 1
	if node is Light3D:
		lights[0] += 1
	for child: Node in node.get_children():
		_count_render_nodes(child, meshes, lights)
