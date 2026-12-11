extends SceneTree
## #434 / Cycle-4 strip: guard concurrency caps 4/6/8 are REMOVED.
##
## Measured on the shipped extract (re-verified Cycle-4):
##   * Guildhall carries 116 `BP_MissionSpawner_Character_C` markers, all
##     `SpawnType=Always`, `SpawnGroup=None` (generated tatlevel markers:
##     `spawn_type='always'` x116, no `spawn_group` key).
##   * `DA_Guildhall_SpawnData.json` authors 90 SpawnGroups (OldManor 83,
##     FTUE 5) governing ITEM groups only (`TAT.hpp:2754-2760`
##     `FTATSpawnGroup{SpawnGroupTag, SpawnCount{FInt32Interval}, Modifiers}`);
##     no guard-tagged SpawnGroup exists (sole "Guard" hit is the item group
##     `...GH_SlithersapValves_CeremonialGuardpost 1-1`).
##   * Difficulty gating rides `require_variant` (loader-applied), leaving
##     113 of the 116 markers eligible on Novice (3 MasterThief-gated).
##
## There is therefore NO authored guard cap and no spawn-group count for
## guards: every Always/None marker spawns. This probe fails if any
## GUARD_LIMIT_* constant returns, if the #434 port-tuning tag returns, or
## if the measured marker census changes.
##
## Run: tools/godot --headless --path game --script res://tests/probe_guard_cap_434.gd

const MC := "res://src/missions/mission_controller.gd"
const GUILDHALL := "res://data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json"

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
	var src: String = FileAccess.get_file_as_string(MC)
	_check(src != "", "mission_controller readable", "cannot read " + MC)
	_check(src.find("GUARD_LIMIT") < 0,
		"C4: no GUARD_LIMIT_* cap constant remains (authored Always/None, no cap)",
		"a GUARD_LIMIT_* cap returned to mission_controller.gd")
	_check(src.find("PORT_DECISION (#434") < 0,
		"C4: the #434 port-tuning cap tag is deleted",
		"#434 PORT_DECISION cap tag returned")

	# Measured marker census must not drift silently.
	var doc: Variant = null
	if FileAccess.file_exists(GUILDHALL):
		doc = JSON.parse_string(FileAccess.get_file_as_string(GUILDHALL))
	_check(doc is Dictionary, "Guildhall gameplay payload parses", "cannot parse " + GUILDHALL)
	if not (doc is Dictionary):
		print("GUARD_CAP_434_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	# Scene-variant traits decide which markers survive a difficulty. Every
	# marker names its variant in require_variant; a variant carrying
	# Difficulty.MasterThief is suppressed below that difficulty.
	var traits_by_id: Dictionary = {}
	var sv_doc: Variant = null
	if FileAccess.file_exists("res://data/generated/scene_variants.json"):
		sv_doc = JSON.parse_string(FileAccess.get_file_as_string("res://data/generated/scene_variants.json"))
	if sv_doc is Dictionary:
		for v_v: Variant in ((sv_doc as Dictionary).get("variants", []) as Array):
			if v_v is Dictionary:
				traits_by_id[str((v_v as Dictionary).get("id", ""))] = (v_v as Dictionary).get("traits", [])
	var markers: int = 0
	var eligible_novice: int = 0
	var suppressed: int = 0
	var always_ungrouped: int = 0
	for a_v: Variant in ((doc as Dictionary).get("actors", []) as Array):
		if not (a_v is Dictionary):
			continue
		var a: Dictionary = a_v as Dictionary
		if str(a.get("class", "")) != "BP_MissionSpawner_Character_C":
			continue
		markers += 1
		if str(a.get("spawn_type", "")).strip_edges().to_lower() == "always" \
				and str(a.get("spawn_group", "")).strip_edges() in ["", "None"]:
			always_ungrouped += 1
		var rv: String = str(a.get("require_variant", ""))
		var tr: Array = traits_by_id.get(rv, []) as Array
		var master_only: bool = false
		for t_v: Variant in tr:
			if str(t_v).find("MasterThief") >= 0:
				master_only = true
		if master_only:
			suppressed += 1
		else:
			eligible_novice += 1
	print("GUARD_CAP_434 markers=%d eligible_novice=%d suppressed=%d always_ungrouped=%d" % [markers, eligible_novice, suppressed, always_ungrouped])
	_check(markers == 116, "Guildhall authors 116 character spawners (measured)",
		"marker census drifted: %d (want 116)" % markers)
	_check(always_ungrouped == 116,
		"C4: all 116 character spawners are SpawnType=Always + SpawnGroup=None (authored census)",
		"always_ungrouped=%d (want 116)" % always_ungrouped)
	_check(suppressed == 3 and eligible_novice == 113,
		"exactly 3 markers are MasterThief-gated (SV_Security_SecondFloorC), pool 113 on Novice",
		"suppressed=%d eligible=%d (want 3/113)" % [suppressed, eligible_novice])

	print("GUARD_CAP_434_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
