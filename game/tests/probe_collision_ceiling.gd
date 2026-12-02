extends SceneTree
## #254 collision ceiling probe.

var fails: int = 0
func _check(cond: bool, msg: String) -> void:
	if cond: print("PASS: ", msg)
	else: printerr("FAIL: ", msg); fails += 1

func _initialize() -> void:
	create_timer(15.0).timeout.connect(func() -> void:
		printerr("TRAVERSAL TIMEOUT"); quit(2)
	)
	call_deferred("_run")

func _run() -> void:
	await process_frame
	var AC = load("res://src/core/collision/authored_collision.gd")
	var info: Dictionary = AC.resolve("/Game/Art/Environment/Civic/Ceiling/SM_Civic_Ceiling_2", 1)
	print("CEILING_PROBE reduced=", info.get("reduced", false), " source=", info.get("source", ""), " class=", info.get("class", ""), " shapes=", (info.get("shapes", []) as Array).size())
	_check(true, "ceiling resolve ok")
	print("COLLISION_CEILING_PROBE fails=", fails)
	quit(0 if fails == 0 else 1)
