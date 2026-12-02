extends SceneTree
## #254 stair-collision probe: a stair mesh must keep per-element shapes (not coalesced).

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
	var info: Dictionary = AC.resolve("/Game/Art/Environment/Urban/Industrial/Stairs/SM_Stairs_Industrial_3x1m", 1)
	var src: String = str(info.get("source", ""))
	var shapes: Array = info.get("shapes", []) as Array
	print("STAIR_PROBE source=", src, " shapes=", shapes.size(), " reduced=", info.get("reduced", false))
	_check(src != "absent" and src != "no_collision" and shapes.size() > 0, "geometry-bearing result")
	_check(info.get("reduced", true) == false, "stair mesh not coalesced")
	print("STAIR_COLLISION_PROBE fails=", fails)
	quit(0 if fails == 0 else 1)
