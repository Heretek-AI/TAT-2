extends SceneTree
## #439: authored Blueprint TimelineTemplate census.
##
## Cooked Blueprints keep their Timeline components (the EventGraph is stripped,
## the timeline data is not), so length, per-track property bindings, curve keys
## and the direction/update/finished function names are all recoverable. This
## probe pins the emitted payload so a future extract or producer change cannot
## silently drop them, and proves the GameData consumer reads it.
##
## Measured 2026-12-08 on the shipped extract: 66 classes / 85 timelines /
## 96 float tracks / 261 keys.
##
## Run: tools/godot --headless --path game --script res://tests/probe_timelines_439.gd

const TIMELINES := "res://data/generated/gameplay/timelines.json"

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
	_check(FileAccess.file_exists(TIMELINES), "timelines payload exists", "missing " + TIMELINES)
	var doc: Variant = null
	if FileAccess.file_exists(TIMELINES):
		doc = JSON.parse_string(FileAccess.get_file_as_string(TIMELINES))
	_check(doc is Dictionary, "timelines payload parses", "timelines.json unparseable")
	if not (doc is Dictionary):
		print("TIMELINES_439_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var d: Dictionary = doc as Dictionary
	_check(str(d.get("schema", "")) == "tat2.timelines/1", "schema is tat2.timelines/1",
		"schema=%s" % str(d.get("schema", "")))
	var cen: Dictionary = d.get("census", {}) as Dictionary
	var classes: int = int(cen.get("classes", -1))
	var timelines: int = int(cen.get("timelines", -1))
	var tracks: int = int(cen.get("tracks", -1))
	var keys: int = int(cen.get("keys", -1))
	print("TIMELINES_439 census classes=%d timelines=%d tracks=%d keys=%d" % [classes, timelines, tracks, keys])
	_check(classes == 66 and timelines == 85 and tracks == 96 and keys == 261,
		"census matches the measured extract (66/85/96/261)",
		"census drifted: %d/%d/%d/%d (want 66/85/96/261)" % [classes, timelines, tracks, keys])

	var by: Dictionary = d.get("by_class", {}) as Dictionary
	_check(by.size() == classes, "by_class size matches the census",
		"by_class=%d census=%d" % [by.size(), classes])

	# Every record must carry the authored binding fields; a record with no
	# tracks is allowed (vector/event-only timelines) but must keep its length.
	var bad: Array = []
	var with_keys: int = 0
	for cls: Variant in by.keys():
		for rec_v: Variant in (by[cls] as Array):
			if not (rec_v is Dictionary):
				bad.append(str(cls) + ":not-a-dict")
				continue
			var rec: Dictionary = rec_v as Dictionary
			if str(rec.get("name", "")) == "":
				bad.append(str(cls) + ":no-name")
			if float(rec.get("length", -1.0)) < 0.0:
				bad.append(str(cls) + ":negative-length")
			for tr_v: Variant in (rec.get("tracks", []) as Array):
				if not (tr_v is Dictionary):
					continue
				var tr: Dictionary = tr_v as Dictionary
				if str(tr.get("property", "")) == "":
					bad.append(str(cls) + ":track-no-property")
				if (tr.get("keys", []) as Array).size() > 0:
					with_keys += 1
	# Authored timelines may legitimately carry length 0.0 (event-only tracks or
	# a length driven by LengthMode); what must never happen is a negative or
	# missing field, or a track without its property binding.
	_check(bad.is_empty(), "every timeline carries a name and per-track property bindings (bad=%s)" % str(bad.slice(0, 5)),
		"malformed timeline records: %s" % str(bad.slice(0, 8)))
	_check(with_keys > 0, "at least one track resolves authored curve keys (%d)" % with_keys,
		"no track resolved any key")
	var timed: int = 0
	for cls2: Variant in by.keys():
		for rec3_v: Variant in (by[cls2] as Array):
			if rec3_v is Dictionary and float((rec3_v as Dictionary).get("length", 0.0)) > 0.0:
				timed += 1
	print("TIMELINES_439 timed=%d zero_length=%d" % [timed, timelines - timed])
	_check(timed >= 60, "most authored timelines carry a positive length (%d of %d)" % [timed, timelines],
		"only %d of %d timelines have a positive length" % [timed, timelines])

	# Authored sample pin: the chest trunk timeline is 0.3 s with an XRotation
	# track whose keys are 0.0 -> -90.0 (authored RCIM_Linear).
	var chest: Array = by.get("BP_ChestTrunk_C", []) as Array
	_check(chest.size() >= 1, "BP_ChestTrunk_C timeline present", "BP_ChestTrunk_C missing")
	if chest.size() >= 1:
		var rec2: Dictionary = chest[0] as Dictionary
		var trs: Array = rec2.get("tracks", []) as Array
		var ok_sample: bool = is_equal_approx(float(rec2.get("length", 0.0)), 0.3) \
			and trs.size() >= 1
		if trs.size() >= 1:
			var tr0: Dictionary = trs[0] as Dictionary
			var ks: Array = tr0.get("keys", []) as Array
			ok_sample = ok_sample and str(tr0.get("track_name", "")) == "XRotation" \
				and ks.size() >= 2 \
				and is_equal_approx(float((ks[0] as Dictionary).get("t", -1.0)), 0.0) \
				and is_equal_approx(float((ks[1] as Dictionary).get("v", 0.0)), -90.0)
		_check(ok_sample, "chest trunk timeline is the authored 0.3 s XRotation 0 -> -90",
			"chest sample mismatch: %s" % json_stringify(rec2))

	# Consumer: GameData must expose the same records.
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData missing")
	if gd != null and gd.has_method("get_timelines"):
		var via_gd: Array = gd.call("get_timelines", "BP_ChestTrunk_C") as Array
		_check(via_gd.size() == chest.size(), "GameData.get_timelines reads the payload",
			"GameData returned %d records, payload has %d" % [via_gd.size(), chest.size()])
	else:
		_check(false, "GameData exposes get_timelines", "GameData.get_timelines missing")

	print("TIMELINES_439_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func json_stringify(v: Variant) -> String:
	return JSON.stringify(v).substr(0, 400)
