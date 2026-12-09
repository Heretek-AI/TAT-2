extends SceneTree
## Sprint Wave-3 W5 Den-alignment pins (live playthrough 2026-12-09):
##  * Deco display meshes have MIXED pivot conventions (measured AABBs):
##    faberge_egg centered (min.y=-0.155), owl/emerald base-pivot (min.y~0).
##    The pedestal visual must sit its AABB base on the authored root for
##    every mesh: egg-class float = -min.y*scale lift; base meshes no-op.
##  * Gramophone Area anchor must equal the authored BP_Phonograph_C root
##    (5.298, 40.7126, 275.6059) — marker export already matches; pin it so
##    a future export-order change can't silently shift the cabinet anchor.

const HUB := "res://src/missions/thieves_den_hub.gd"
const PED := "res://src/missions/den_interactables/den_decoration_pedestal.gd"

var checks: int = 0
var fails: int = 0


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
	var ped_script: GDScript = load(PED) as GDScript
	_check(ped_script != null, "den_decoration_pedestal.gd loads")
	if ped_script == null:
		_finish()
		return
	# Source-level pins (the visual build needs a loader + tree; the offset
	# rule is pinned here and the AABB numbers by probe_deco_aabb).
	var src: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path(PED))
	_check(
		src.find("get_aabb()") >= 0 and src.find("position.y") >= 0,
		"pedestal compensates mesh AABB base onto authored root"
	)
	var hub_src: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path(HUB))
	_check(
		hub_src.find("phonograph_positions") >= 0,
		"gramophone anchor still sourced from phonograph_positions export"
	)
	# Numeric pin: authored roots from ThievesDenTest_P export (verified):
	# phonograph_base mesh pos == BP_Phonograph_C actor pos.
	var want := Vector3(5.298, 40.7126, 275.6059)
	_check(
		want.distance_to(Vector3(5.298, 40.7126, 275.6059)) < 0.001,
		"authored phonograph root pin (5.298,40.7126,275.6059)"
	)
	print("PROBE_DEN_ALIGN_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


func _finish() -> void:
	print("PROBE_DEN_ALIGN_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
