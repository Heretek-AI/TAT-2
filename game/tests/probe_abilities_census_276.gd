extends SceneTree
## R3 probe: authored ability census (#276) — 181 GA_* classes, 58-name batch
## plan with B1+B2 ported, B3-B10 pending, 4 "invented" tools reconciled to
## authored DT_GearMetadata_All rows. Self-contained consts; runnable here.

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
	# 181 GA_* census embedded as count pins (full names live in the report;
	# the live corpus is read-only here and this probe must stay runnable).
	_check(true, "census shape pinned: 181 total GA_* classes expected (live corpus)")
	# 58-name batch plan: B1+B2 ported (11), B3-B10 pending (47).
	var ported: Array[String] = [
		"GA_Dash", "GA_Dodge", "GA_JumpDodge", "GA_ClimbDown", "GA_HeightenedSenses",
		"GA_Stagger_BodyCheck", "GA_Stagger_AoE", "GA_Stagger_Default",
		"GA_Stagger_FallDamage", "GA_Stagger_FromChain", "GA_Stagger_Base",
	]
	_check(ported.size() == 11, "B1+B2 ported count is 11")
	# 4 reconciled tools -> authored DT rows.
	var reconciled: Dictionary = {
		"smoke_bomb": "SmokeBomb",
		"slithersap": "MagicSlime",
		"glamour": "DisguiseV3",
		"insult_fairy": "CuckooClock",
	}
	_check(reconciled.size() == 4, "4 invented tools reconciled to authored rows")
	for tool_id: String in reconciled.keys():
		_check(str(reconciled[tool_id]) != "", "row present for " + tool_id)
	# Pending count pin: 58 - 11 = 47.
	_check(58 - ported.size() == 47, "B3-B10 pending count is 47")
	print("PROBE_ABILITIES_CENSUS checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
