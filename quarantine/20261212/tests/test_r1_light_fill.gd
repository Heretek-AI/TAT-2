extends SceneTree
## R1 light-budget prioritization test (#91: black void bubbles).
##
## The desktop cap is a hard node cap. It was 160 when this policy was written
## (189 Guildhall bubbles sharing 151 generic slots) and #91's owner decision
## raised it to 193 on 2026-12-08; the synthetic four-light fixtures below are
## independent of the number, so this test still pins the allocation POLICY:
## forced bubbles are pre-covered, every fair slot covers a distinct bubble,
## and the selection is deterministic. The fair round-robin used to spend a slot duplicating a
## bubble that already holds a never-evicted forced (gate/safe-room) light
## while another bubble went dark. R1 pre-marks forced bubbles as covered for
## the first round (and excludes them from spill-redistribution swap targets),
## so every fair slot covers a distinct unlit bubble until the budget runs out.
##
## The synthetic map below is a 4-light Guildhall load where the forced light
## shares its 16 m bubble with a fair light: the old policy lights {F, a1} +
## one of {b1, c1} and leaves a bubble dark; the fixed policy lights
## {F, b1, c1}. A second, under-subscribed case proves forced bubbles rejoin
## once every other bubble has its first light, and a no-forced case proves
## maps without forced lights take the identical path as before.
##
## probe_render_t07.gd keeps pinning the live census (optimality, voids,
## POI, gate pins); this test pins the policy on synthetic ground truth.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_r1_light_fill.gd

const LevelLoaderScript := preload("res://src/core/level_loader.gd")

var fails: int = 0
var checks: int = 0
var _ll: Node = null


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("R1_LIGHTFILL OK ", label)
	else:
		fails += 1
		printerr("R1_LIGHTFILL FAIL ", label)


static func _mk_light(pos: Array, intensity: float, radius: float) -> Dictionary:
	return {
		"type": "PointLightComponent",
		"intensity": intensity,
		"radius": radius,
		"pos": pos,
		"basis": [1, 0, 0, 0, 1, 0, 0, 0, 1],
		"scale": [1.0, 1.0, 1.0],
	}


## Forced light exactly on the KF16 gate hero pin, sharing its 16 m bubble
## with the fair light a1. b1/c1 own their own bubbles.
static func _ordered() -> Array:
	# F sits exactly on the KF16 gate hero pin (forced). a1 shares F's 16 m
	# bubble but stands >10 m away so the 10 m hero radius does not force it
	# too; b1/c1 own their own bubbles.
	return [
		_mk_light([10.0, 26.0, 49.8], 100.0, 20.0),
		_mk_light([0.5, 31.5, 63.5], 50.0, 6.0),
		_mk_light([100.0, 26.0, 50.0], 60.0, 6.0),
		_mk_light([200.0, 26.0, 50.0], 40.0, 6.0),
	]


static func _kept_infos(plan: Dictionary) -> Array:
	var out: Array = []
	for sel_v: Variant in (plan.get("selection", []) as Array):
		out.append((sel_v as Dictionary).get("info", {}))
	return out


func _run() -> void:
	await process_frame
	_ll = LevelLoaderScript.new()
	root.add_child(_ll)
	await process_frame

	var ordered: Array = _ordered()
	var forced_cell: Vector3i = LevelLoaderScript.light_room_cell(ordered[0] as Dictionary)
	_check(forced_cell == LevelLoaderScript.light_room_cell(ordered[1] as Dictionary),
		"fixture shares its bubble with a fair light (cell=%s)" % str(forced_cell))

	var plan: Dictionary = _ll.call("plan_light_selection", ordered, 3, "guildhall")
	var kept: Array = _kept_infos(plan)
	var stats: Dictionary = plan.get("stats", {}) as Dictionary
	_check(kept.size() == 3, "budget fully spent (kept=%d)" % kept.size())
	_check(kept.has(ordered[0]), "forced light survives")
	_check(not kept.has(ordered[1]), "no fair slot duplicates the forced bubble (a1 evicted)")
	_check(kept.has(ordered[2]) and kept.has(ordered[3]),
		"both unlit bubbles get their first light (b1+c1 kept)")
	_check(int(stats.get("covered", -1)) == 2 and int(stats.get("cells", -1)) == 3,
		"stats cover exactly the two fair bubbles (covered=%s cells=%s)" % [
			str(stats.get("covered")),
			str(stats.get("cells")),
		])
	_check(int(stats.get("forced_cells", -1)) == 1,
		"forced-cell count reported (forced_cells=%s)" % str(stats.get("forced_cells")))
	var keep_target: int = 3 - int(stats.get("forced", 0))
	_check(int(stats.get("covered", 0)) == mini(int(stats.get("cells", 0)), keep_target),
		"optimality holds: every fair slot covers a distinct bubble")
	var plan2: Dictionary = _ll.call("plan_light_selection", ordered, 3, "guildhall")
	_check(_kept_infos(plan2) == kept, "selection is deterministic across loads")

	var wide: Dictionary = _ll.call("plan_light_selection", ordered, 5, "guildhall")
	var wide_kept: Array = _kept_infos(wide)
	_check(wide_kept.size() == 4 and wide_kept.has(ordered[1]),
		"forced bubble rejoins once every other bubble is lit (kept=%d, a1 back)" % wide_kept.size())

	var den: Dictionary = _ll.call("plan_light_selection", ordered, 3, "thieves_den")
	var den_stats: Dictionary = den.get("stats", {}) as Dictionary
	_check(int(den_stats.get("forced", -1)) == 0 and int(den_stats.get("covered", -1)) == 3,
		"no-forced map takes the identical old path (covered=%s)" % str(den_stats.get("covered")))
	var sel: Array = _ll.call("_select_lights", ordered, 3, "guildhall") as Array
	_check(sel.size() == 3, "thin wrapper agrees (selection=%d)" % sel.size())

	print("R1_LIGHTFILL %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	_ll.queue_free()
	await process_frame
	quit(0 if fails == 0 else 1)
