extends SceneTree
## Cycle4 BC-17 regression (docs/loop/cycle4_correctness/
## receipt_mission_example_fallback.md): the authored DT_Missions_Example
## template rows (Mission.Example.Multi/Vault/Clue, CDT_Missions composite)
## declare no playable map — Multi/Vault QuestGraph.AssetPathName == "",
## Clue declares the Developers localization graph (no level) — so
## _mission_map_id routes them to "example". They are KNOWN-authored rows,
## so the unknown-row map-fallback warning must not fire for them; a truly
## unknown row keeps warning + counting (fail loud, BC-17).
##
## Run: timeout 900 tools/godot_locked.sh --headless --path game \
##   --script res://tests/test_cycle4_data_freshness.gd

const EXAMPLE_ROWS: Array[String] = [
	"Mission.Example.Multi",
	"Mission.Example.Vault",
	"Mission.Example.Clue",
]
const UNKNOWN_ROW := "Mission.Bogus.Unknown"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _fallback_count(gd: Node) -> int:
	return int(gd.get("map_fallback_count"))


func _fallback_rows(gd: Node) -> Array:
	var rows_v: Variant = gd.get("map_fallback_rows")
	if rows_v is Array:
		return (rows_v as Array).duplicate()
	return []


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData autoload missing")
	if gd == null:
		_finish()
		return

	# (b) Reload: the 3 authored example rows contribute 0 fallbacks.
	var count_before: int = _fallback_count(gd)
	gd.call("_load_missions")
	var count_after: int = _fallback_count(gd)
	_check(count_after == count_before,
		"BC-17 _load_missions adds 0 map fallbacks for the 3 DT_Missions_Example rows (delta=0)",
		"BC-17 _load_missions fallback delta=%d (want 0; authored Mission.Example.* rows still warn)" % (count_after - count_before))
	var rows_now: Array = _fallback_rows(gd)
	var rows_hit: Array[String] = []
	for rid: String in EXAMPLE_ROWS:
		if rows_now.has(rid):
			rows_hit.append(rid)
	_check(rows_hit.is_empty(),
		"BC-17 map_fallback_rows names none of Mission.Example.Multi/Vault/Clue",
		"BC-17 map_fallback_rows still names authored example rows: %s" % str(rows_hit))

	# (a) Rows exist and route to "example".
	var by_id: Dictionary = gd.get("missions_by_id") as Dictionary
	for rid: String in EXAMPLE_ROWS:
		var entry_v: Variant = by_id.get(rid) if by_id != null else null
		_check(entry_v is Dictionary and str((entry_v as Dictionary).get("map_id", "")) == "example",
			"BC-17 %s present in missions_by_id with map_id=example" % rid,
			"BC-17 %s missing or map_id != example: %s" % [rid, str(entry_v)])

	# Router-level: exact ids return "example" with no counter movement.
	var router_rows: Dictionary = {
		"Mission.Example.Multi": {},
		"Mission.Example.Vault": {},
		"Mission.Example.Clue": { "QuestGraph": { "AssetPathName": "/Game/Developers/JCamera/QG_Localization_Map.QG_Localization_Map" } },
	}
	for rid: String in EXAMPLE_ROWS:
		var c0: int = _fallback_count(gd)
		var route: String = str(gd.call("_mission_map_id", rid, router_rows.get(rid, {})))
		var c1: int = _fallback_count(gd)
		_check(route == "example" and c1 == c0,
			"BC-17 _mission_map_id(%s) = example with 0 fallback firings" % rid,
			"BC-17 _mission_map_id(%s) = %s, fallback delta=%d (want example/0)" % [
				rid,
				route,
				c1 - c0,
			])

	# (c) Unknown row still fails loud: routes to example AND warns/counts.
	var cu0: int = _fallback_count(gd)
	var uroute: String = str(gd.call("_mission_map_id", UNKNOWN_ROW, {}))
	var cu1: int = _fallback_count(gd)
	_check(uroute == "example" and cu1 == cu0 + 1 and _fallback_rows(gd).has(UNKNOWN_ROW),
		"BC-17 unknown row %s still routes to example and increments/names map fallback" % UNKNOWN_ROW,
		"BC-17 unknown row silenced: route=%s delta=%d rows=%s (want example/+1/named)" % [
			uroute,
			cu1 - cu0,
			str(_fallback_rows(gd)),
		])

	# (d) get_mission_plan on the empty-map_id producers (Multi/Vault) adds none.
	for rid: String in ["Mission.Example.Multi", "Mission.Example.Vault"]:
		var cp0: int = _fallback_count(gd)
		var plan: Dictionary = gd.call("get_mission_plan", rid) as Dictionary
		var cp1: int = _fallback_count(gd)
		_check(str(plan.get("map_id", "")) == "example" and cp1 == cp0,
			"BC-17 get_mission_plan(%s) map_id=example with 0 fallback firings" % rid,
			"BC-17 get_mission_plan(%s) map_id=%s delta=%d (want example/0)" % [
				rid,
				str(plan.get("map_id", "")),
				cp1 - cp0,
			])

	_finish()


func _finish() -> void:
	print("DATA_FRESHNESS_CYCLE4 fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
