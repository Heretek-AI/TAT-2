extends SceneTree
## #434: guard concurrency cap is a recorded PORT_DECISION, not invented data.
##
## Measured 2026-12-08 on the shipped extract:
##   * Guildhall carries 116 `BP_MissionSpawner_Character_C` markers, all
##     `SpawnCollisionHandlingMethod = AlwaysSpawn`.
##   * Difficulty is encoded in their `Layers` (e.g. "Security_Basement_Kitchen_A"
##     vs "Security_Basement_Kitchen_A_Easy").
##   * Neither TATSpawnerComponent nor the spawner CDO carries a count/limit/
##     active field — so there is NO authored concurrency cap.
##   * 3 markers are gated by SV_Security_SecondFloorC (Difficulty.MasterThief),
##     leaving 113 eligible on Novice.
##
## The 4/6/8 limit is therefore port tuning and must stay tagged as such. This
## probe fails if the tag disappears, if the numbers drift from the documented
## decision, or if the measured marker census changes.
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
	_check(src.find("PORT_DECISION (#434") >= 0,
		"cap carries its #434 PORT_DECISION tag with the measured evidence",
		"#434 PORT_DECISION tag missing")
	_check(src.find("no authored concurrency cap") >= 0,
		"tag states that no authored cap exists",
		"tag does not state the authored absence")
	_check(src.find("const GUARD_LIMIT_NOVICE: int = 4") >= 0 \
			and src.find("const GUARD_LIMIT_THIEF: int = 6") >= 0 \
			and src.find("const GUARD_LIMIT_MASTER_THIEF: int = 8") >= 0,
		"named constants hold the documented 4/6/8 decision",
		"guard limit constants missing or changed value")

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
	for a_v: Variant in ((doc as Dictionary).get("actors", []) as Array):
		if not (a_v is Dictionary):
			continue
		var a: Dictionary = a_v as Dictionary
		if str(a.get("class", "")) != "BP_MissionSpawner_Character_C":
			continue
		markers += 1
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
	print("GUARD_CAP_434 markers=%d eligible_novice=%d suppressed=%d" % [markers, eligible_novice, suppressed])
	_check(markers == 116, "Guildhall authors 116 character spawners (measured)",
		"marker census drifted: %d (want 116)" % markers)
	_check(suppressed == 3 and eligible_novice == 113,
		"exactly 3 markers are MasterThief-gated (SV_Security_SecondFloorC), pool 113 on Novice",
		"suppressed=%d eligible=%d (want 3/113)" % [suppressed, eligible_novice])

	print("GUARD_CAP_434_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
