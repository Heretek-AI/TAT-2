extends SceneTree
## Swarm gadgets/tools: pickpocket fairy major/minor selector must come from
## the pocket's loot TYPE (GetRandomLootItem(out ETATLootType) decides
## major vs minor; BP_PickpocketFairy_FollowActor.json CDO Minor 1.0 / Major
## 6.0), not from the key cash value. Pre-fix _try_loot_leg uses
## int(carried_item.value) > 0, so a minor-type valued cash pocket rolls 6%.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_fairy_major_flag_0612.gd

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("FAIRY_MAJOR_FLAG_0612 TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _run() -> void:
	await process_frame
	# Static contract: a loot-type-tagged minor pocket must NOT roll the
	# major chance. The authored selector is the pocket's loot tier metadata,
	# never the authored-£0-or-valued cash amount.
	var FairyScript: GDScript = load("res://src/player/pickpocket_fairy.gd") as GDScript
	_check(FairyScript != null, "fairy: pickpocket_fairy.gd loads", "fairy: pickpocket_fairy.gd failed to load")
	if FairyScript != null:
		var src: String = FairyScript.source_code
		_check('int(peek.get("value", 0)) > 0' not in src,
			"fairy: invented value>0 major selector removed",
			"fairy REGRESSION: _try_loot_leg still classifies major by cash value (authored selector is loot type)")
		_check('"is_major"' in src or "is_major_loot" in src or "loot_tier" in src or '"tier"' in src,
			"fairy: loot-type major/minor flag consumed",
			"fairy REGRESSION: no loot-type major flag read (GetRandomLootItem type semantics dropped)")
	print("FAIRY_MAJOR_FLAG_0612 SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
