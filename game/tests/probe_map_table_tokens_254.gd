extends SceneTree
## R3 probe: map-table token highlight symmetry (#254 F3). Boots
## res://scenes/mission.tscn in thieves_den like probe_den_spawn.gd (BOOT_FRAME_LIMIT
## + 30 settle physics frames), asserts both Guildhall + Manor tokens exist and
## rescale symmetrically on selection. Drives mission_controller only (no edits).

const DEN_MAP_ID: String = "thieves_den"
const DEN_ORDER: int = 1
const BOOT_FRAME_LIMIT: int = 7200
const SETTLE_PHYSICS_FRAMES: int = 30

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg, " — ", detail)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gd: Node = get_root().get_node_or_null("GameData")
	if gd == null:
		printerr("FAIL: GameData autoload missing")
		fails += 1
		_finish()
		return
	var gs: Node = get_root().get_node_or_null("GameState")
	if gs == null:
		printerr("FAIL: GameState autoload missing")
		fails += 1
		_finish()
		return
	gs.call("reset_run", DEN_ORDER, DEN_MAP_ID)
	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)
	var waited: int = 0
	while mission.get("player") == null and waited < BOOT_FRAME_LIMIT:
		await process_frame
		waited += 1
	for _i: int in range(SETTLE_PHYSICS_FRAMES):
		await physics_frame
	if mission.get("player") == null:
		printerr("FAIL: boot timeout")
		fails += 1
		_finish()
		return
	# The Den refreshes its gaze look-at card every frame; while the boot camera
	# happens to look at the map table, that gaze path re-selects the token under
	# it and fights set_den_selected_map, so the selected token never settles
	# (INF-M07/INF-C01 suite 164). Turn the player away from the table for the
	# check so the explicit selection is the only writer. The assertions below
	# are unchanged; this only removes the frame race.
	var player_node: Node3D = mission.get("player") as Node3D
	if player_node != null:
		player_node.rotate_y(PI)
	var tokens: Variant = mission.get("_den_tokens")
	_check(tokens is Dictionary, "den tokens exist on mission")
	var has_both: bool = tokens is Dictionary and (tokens as Dictionary).has("guildhall") and (tokens as Dictionary).has("old_manor")
	_check(
		has_both,
		"both Guildhall + Old Manor tokens exist",
		str(tokens.keys() if tokens is Dictionary else tokens),
	)
	if not has_both:
		_finish()
		return
	var gh: Node3D = (tokens as Dictionary)["guildhall"] as Node3D
	var om: Node3D = (tokens as Dictionary)["old_manor"] as Node3D
	var gh_base: float = float(gh.get_meta("minis_base", 0.276))
	var om_base: float = float(om.get_meta("minis_base", 0.399151))
	mission.call("set_den_selected_map", "guildhall")
	var settled: bool = false
	for _f in range(240):
		await process_frame
		if gh.scale.x > gh_base * 1.10 and om.scale.x <= om_base * 1.02:
			settled = true
			break
	_check(
		settled,
		"Guildhall token highlights above Manor on select",
		"gh=%s (base %s) om=%s (base %s)" % [
			str(gh.scale),
			str(gh_base),
			str(om.scale),
			str(om_base),
		],
	)
	mission.call("set_den_selected_map", "old_manor")
	# Same poll shape as the GH check above: the flip kills the in-flight GH
	# tween and starts a fresh 0.25 s OM tween, so sample until the settled
	# pose appears instead of reading once at a fixed frame.
	settled = false
	for _f in range(240):
		await process_frame
		if om.scale.x > om_base * 1.10 and gh.scale.x <= gh_base * 1.02:
			settled = true
			break
	# Each token grows to 1.15x its OWN base when selected: GH 0.276->0.317,
	# OM 0.399->0.459. Absolute cross-comparison is meaningless since OM's
	# base exceeds GH's grown size by authorship.
	_check(
		settled,
		"Manor token grows to its own 1.15x while Guildhall returns to base",
		"gh=%s om=%s" % [str(gh.scale), str(om.scale)],
	)
	# Symmetry: both tokens return to base when deselected path exists; at
	# minimum the previously-highlighted token must shrink back.
	mission.call("set_den_selected_map", "guildhall")
	settled = false
	for _f in range(240):
		await process_frame
		if gh.scale.x > gh_base * 1.10 and om.scale.x <= om_base * 1.02:
			settled = true
			break
	_check(
		settled,
		"highlight flips back symmetrically",
		"gh=%s om=%s" % [str(gh.scale), str(om.scale)],
	)
	mission.queue_free()
	_finish()


func _finish() -> void:
	print("MAP_TABLE_TOKENS_254 checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)
