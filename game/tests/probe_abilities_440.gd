extends SceneTree
## #440: authored GA/GE CDO census + consumer pin.
##
## Cooked Blueprints strip EventGraphs but keep each ability/effect CDO's
## serialized property bag, so tag containers, cooldown/cost GE links, net
## policies and (for effects) duration/period/stacking/modifier rows are all
## recoverable. Fail-closed: a field the extract does not carry is absent from
## the payload, never defaulted to an invented number.
##
## Measured 2026-12-08 on the shipped extract:
##   181 GA dumps -> 181 records (86 tagged, 9 with a cooldown GE;
##     pre-A1-L1-02 filtered payload carried only the 122 non-empty rows)
##   180 GE dumps -> 180 records (45 with 65 modifier rows;
##     pre-fix filtered payload carried 170)
##
## Run: tools/godot --headless --path game --script res://tests/probe_abilities_440.gd

const PAYLOAD := "res://data/generated/gameplay/abilities_runtime.json"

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
	_check(FileAccess.file_exists(PAYLOAD), "abilities payload exists", "missing " + PAYLOAD)
	var doc: Variant = null
	if FileAccess.file_exists(PAYLOAD):
		doc = JSON.parse_string(FileAccess.get_file_as_string(PAYLOAD))
	_check(doc is Dictionary, "abilities payload parses", "abilities_runtime.json unparseable")
	if not (doc is Dictionary):
		print("ABILITIES_440_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var d: Dictionary = doc as Dictionary
	_check(str(d.get("schema", "")) == "tat2.abilities_runtime/1", "schema is tat2.abilities_runtime/1",
		"schema=%s" % str(d.get("schema", "")))
	var cen: Dictionary = d.get("census", {}) as Dictionary
	print("ABILITIES_440 census ", JSON.stringify(cen))
	_check(int(cen.get("ga_dumps", -1)) == 181 and int(cen.get("ge_dumps", -1)) == 180,
		"all 181 GA and 180 GE dumps were scanned",
		"dumps scanned ga=%d ge=%d (want 181/180)" % [
			int(cen.get("ga_dumps", -1)),
			int(cen.get("ge_dumps", -1)),
		])
	# A1-L1-02 (tools/parse_tables.py _abilities): emit a record for EVERY
	# scanned dump ({} when the CDO authors nothing this schema reads); the
	# producer census gate fails closed if emitted != scanned. The 122/170
	# counts were the pre-fix filtered payload (181->122, 180->170 loss).
	_check(int(cen.get("ga", -1)) == 181 and int(cen.get("ge", -1)) == 180,
		"fail-closed payload carries the full 181 GA / 180 GE scanned sets",
		"records ga=%d ge=%d (want 181/180)" % [int(cen.get("ga", -1)), int(cen.get("ge", -1))])
	_check(int(cen.get("ge_with_modifiers", -1)) == 45 and int(cen.get("modifier_rows", -1)) == 65,
		"45 effects expose 65 authored modifier rows",
		"modifiers effects=%d rows=%d (want 45/65)" % [
			int(cen.get("ge_with_modifiers", -1)),
			int(cen.get("modifier_rows", -1)),
		])

	var ga: Dictionary = d.get("ga", {}) as Dictionary
	var ge: Dictionary = d.get("ge", {}) as Dictionary
	_check(ga.size() == int(cen.get("ga", -2)), "ga map size matches the census",
		"ga=%d census=%d" % [ga.size(), int(cen.get("ga", -2))])
	_check(ge.size() == int(cen.get("ge", -2)), "ge map size matches the census",
		"ge=%d census=%d" % [ge.size(), int(cen.get("ge", -2))])

	# Authored sample chain: GA_Drowsy_Asleep_C declares the drowsy cooldown
	# effect, and that effect is HasDuration 15 s with its owned tag.
	var drowsy: Dictionary = ga.get("GA_Drowsy_Asleep_C", {}) as Dictionary
	_check(str(drowsy.get("cooldown_ge", "")) == "GE_State_Drowsy_Asleep_Cooldown_C",
		"GA_Drowsy_Asleep_C links its authored cooldown effect",
		"cooldown_ge=%s" % str(drowsy.get("cooldown_ge", "")))
	var cd: Dictionary = ge.get("GE_State_Drowsy_Asleep_Cooldown_C", {}) as Dictionary
	var cd_dur: Dictionary = cd.get("duration", {}) as Dictionary
	_check(str(cd.get("duration_policy", "")) == "HasDuration" \
			and is_equal_approx(float(cd_dur.get("value", 0.0)), 15.0) \
			and (cd.get("owned_tags", []) as Array).has("AI.Escalation.Drowsy.Asleep.Cooldown"),
		"cooldown effect is HasDuration 15.0 with its owned tag",
		"cooldown record=%s" % JSON.stringify(cd).substr(0, 300))

	# Modifier rows must carry the attribute and operation, never a bare number.
	var bad_mods: Array = []
	for cls: Variant in ge.keys():
		var rec: Dictionary = ge[cls] as Dictionary
		for m_v: Variant in (rec.get("modifiers", []) as Array):
			if not (m_v is Dictionary):
				bad_mods.append(str(cls) + ":not-a-dict")
				continue
			var m: Dictionary = m_v as Dictionary
			if str(m.get("attribute", "")) == "" or str(m.get("op", "")) == "":
				bad_mods.append(str(cls) + ":no-attribute-or-op")
	_check(bad_mods.is_empty(), "every modifier row names its attribute and operation (bad=%s)" % str(bad_mods.slice(0, 5)),
		"modifier rows missing attribute/op: %s" % str(bad_mods.slice(0, 8)))

	# Consumer: GameData must expose the same records.
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData missing")
	if gd != null and gd.has_method("get_ability_record") and gd.has_method("get_effect_record"):
		var via_ga: Dictionary = gd.call("get_ability_record", "GA_Drowsy_Asleep_C") as Dictionary
		var via_ge: Dictionary = gd.call(
			"get_effect_record",
			"GE_State_Drowsy_Asleep_Cooldown_C",
		) as Dictionary
		_check(str(via_ga.get("cooldown_ge", "")) == str(drowsy.get("cooldown_ge", "")) \
				and is_equal_approx(
					float((via_ge.get("duration", {}) as Dictionary).get("value", 0.0)),
					15.0,
				),
			"GameData.get_ability_record / get_effect_record read the payload",
			"GameData returned ga=%s ge=%s" % [
				JSON.stringify(via_ga).substr(0, 120),
				JSON.stringify(via_ge).substr(0, 120),
			])
	else:
		_check(false, "GameData exposes ability/effect accessors", "accessors missing")

	print("ABILITIES_440_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
