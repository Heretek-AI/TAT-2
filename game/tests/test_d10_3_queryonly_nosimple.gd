extends SceneTree
## D10-3: authored QueryOnly must survive the no-simple-collision path.
## SM_HedgeLrgA_3m ships ECollisionEnabled::QueryOnly + profile OverlapAll
## (mesh_collision.json no_simple_collision) and is placed in the MainMenu
## level; resolve() must report enabled=QueryOnly so the loader routes it to
## the layer-32 query-only bucket, never a layer-1 solid.
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_d10_3_queryonly_nosimple.gd

const AuthoredCollisionScript: GDScript = preload("res://src/core/collision/authored_collision.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var ac: RefCounted = AuthoredCollisionScript.new() as RefCounted
	var hedge: Dictionary = ac.call("resolve", "/Game/Art/Environment/Nature/Hedges/Old/SM_HedgeLrgA_3m") as Dictionary
	_check(str(hedge.get("enabled", "")) == "QueryOnly",
		"D10-3 no-simple QueryOnly hedge keeps enabled=QueryOnly (OverlapAll, MainMenu-placed)",
		"D10-3 QueryOnly DROPPED on no-simple path: enabled=" + str(hedge.get("enabled", "")) + " source=" + str(hedge.get("source", "")))
	_check(str(hedge.get("source", "")) == "complex_default" and str(hedge.get("class", "")) == "complex",
		"D10-3 hedge stays complex_default/complex (render-trimesh answer, routing only changes)",
		"D10-3 hedge class changed: source=" + str(hedge.get("source", "")) + " class=" + str(hedge.get("class", "")))
	var bush: Dictionary = ac.call("resolve", "/Game/Art/Environment/Nature/Bushes/Assets/SM_sf2_bush_03") as Dictionary
	_check(str(bush.get("enabled", "")) == "QueryOnly" and (str(bush.get("source", "")) == "hull" or str(bush.get("source", "")) == "prims"),
		"D10-3 mesh-record HidingSpot bush still hull/QueryOnly (no behaviour change)",
		"D10-3 bush regressed: enabled=" + str(bush.get("enabled", "")) + " source=" + str(bush.get("source", "")))
	print("D10_3_QUERYONLY_NOSIMPLE_SUMMARY: fails=", fails)
	quit(0 if fails == 0 else 1)
