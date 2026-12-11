extends SceneTree
## Route NPC population re-measure (C4-08 / L4-08), per-beat anchors.
##
## The P0b staged route reports "4 guards + 3 civilians at 48-151 m" and the
## Phase 3 cleanout driver recorded S19/S20/S22/S23 as `unreachable` from a
## single 30 m spawn-distance rule. That rule is a spawn diagnostic, not a
## per-beat reach test: the authored Lounge constable `C_20` is where the live
## Novice guard spawns, while the portico/terrace markers are simply not
## selected by the former 4-guard cap (since removed -- BC-72).
##
## This probe boots the same Novice Contract 2 Guildhall safe-room spawn the
## route uses and measures every live guard and civilian twice:
##   * `dist_spawn` - the diagnostic distance from the player's authored spawn;
##   * per-beat distance to the authored beat anchor:
##       S22/S23 -> Lounge constable marker `C_20` (43.7149, 27.05, -26.2188)
##       S19     -> portico marker `C_80` at the S21 porch doors
##       S20     -> terrace marker `C_90` (side-wing garden terrace)
##
## It does not move anything and does not change the guard count: the authored
## spawn placement and the selection are the measurement.
##
## Output (machine-readable, consumed by build/qa/p0b_route_stats.py notes):
##   ROUTE_NPC guard id=... pos=(x,y,z) dist_spawn=NN.N
##   ROUTE_NPC civilian id=... pos=(x,y,z) dist_spawn=NN.N
##   ROUTE_NPC beat=S22 anchor=lounge pos=(x,y,z) nearest_id=... nearest_m=NN.N covered=...
##   ROUTE_NPC SUMMARY guards=N civilians=N nearest_m=NN.N in_range_30m=N ...
##   ROUTE_NPC PASS checks=N fails=0 reachable_beats=S20,S22,S23 selection_gap_beats=S19
##
## "covered" means a spawned guard of the live Novice set is within
## NPC_ANCHOR_TOL_M of that beat's authored marker. S22/S23 are covered by the
## Lounge constable and S20 is covered at C_90 (1.2 m measured post BC-72);
## S19 records "no spawned guard at the portico" (34.6 m nearest measured) - a
## selection gap, not a placement defect. This probe never moves an NPC to
## make a beat pass.
##
## Run (never beside another Godot):
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 900 tools/godot --headless --path game \
##       --script res://tests/probe_route_npcs.gd"

const MAP_ID: String = "guildhall"
const CONTRACT_ORDER: int = 2
const BOOT_FRAME_LIMIT: int = 3600
const SETTLE_PHYSICS_FRAMES: int = 60
## Spawn-distance diagnostic radius, kept from the Phase 3 report.
const NPC_REACH_M: float = 30.0
## A spawned guard this close to an authored beat marker is on that beat's
## subject. 3 m is wider than the measured 1.6 m Guard_3 -> C_20 gap and much
## narrower than the 85 m spawn distance the old rule reported.
const NPC_ANCHOR_TOL_M: float = 3.0
## The P0b report's claim, re-measured here.
const REPORTED_GUARDS: int = 4
const REPORTED_CIVILIANS: int = 3
## Authored beat anchors (Guildhall_Gameplay.tatlevel.json markers). Names and
## positions are the level records; nothing here is a new spawn.
const BEAT_ANCHORS := {
	"S22": {
		"name": "lounge",
		"pos": Vector3(43.7149, 27.05, -26.2188),
		"authored": "BP_MissionSpawner_Character_C_20 (Lounge constable)",
	},
	"S23": {
		"name": "lounge",
		"pos": Vector3(43.7149, 27.05, -26.2188),
		"authored": "BP_MissionSpawner_Character_C_20 (Lounge constable)",
	},
	"S19": {
		"name": "portico",
		"pos": Vector3(9.45, 28.5, -78.55),
		"authored": "BP_MissionSpawner_Character_C_80 at the S21 porch doors",
	},
	"S20": {
		"name": "terrace",
		"pos": Vector3(19.153, 21.6072, 28.8857),
		"authored": "BP_MissionSpawner_Character_C_90 (side-wing garden terrace)",
	},
}

var _checks: int = 0
var _fails: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	_checks += 1
	if cond:
		print("PASS: [route_npc] ", ok)
		return true
	_fails += 1
	printerr("FAIL: [route_npc] ", fail if fail != "" else ok)
	return false


func _fmt(v: Vector3) -> String:
	return "(%.3f,%.3f,%.3f)" % [v.x, v.y, v.z]


func _wait_physics(frames: int) -> void:
	for _i: int in range(frames):
		await physics_frame


## Nearest live NPC (guards only) to an authored beat anchor. Returns
## {"id", "m", "pos"} with id "" when the groups are empty.
func _nearest_guard_to(guards: Array, anchor: Vector3) -> Dictionary:
	var best_id: String = ""
	var best_m: float = INF
	var best_pos := Vector3.ZERO
	for g_v: Node in guards:
		var g: Node3D = g_v as Node3D
		if g == null:
			continue
		var d: float = g.global_position.distance_to(anchor)
		if d < best_m:
			best_m = d
			best_id = str(g.name)
			best_pos = g.global_position
	return { "id": best_id, "m": best_m, "pos": best_pos }


func _run() -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs == null:
		printerr("ROUTE_NPC FAIL: GameState autoload missing")
		quit(1)
		return
	gs.set("active_contract_order", CONTRACT_ORDER)
	gs.set("difficulty", 1) # Novice
	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)

	var waited: int = 0
	while ((mission.get("player") == null or get_nodes_in_group("guards").is_empty())
			and waited < BOOT_FRAME_LIMIT):
		await process_frame
		waited += 1
	await _wait_physics(SETTLE_PHYSICS_FRAMES)
	if not _check(mission.get("player") != null, "Guildhall player spawned (waited=%d)" % waited,
			"player did not spawn within %d frames" % waited):
		print("ROUTE_NPC FAIL checks=%d" % _checks)
		quit(1)
		return
	var player: Node3D = mission.get("player") as Node3D
	var anchor: Vector3 = player.global_position
	print("ROUTE_NPC boot map=%s order=%d difficulty=1 anchor=%s frames=%d" % [
		str(gs.get("active_map_id")), CONTRACT_ORDER, _fmt(anchor), waited,
	])
	_check(str(gs.get("active_map_id")) == MAP_ID,
		"loaded map is guildhall", "loaded map=%s" % str(gs.get("active_map_id")))

	var guards: Array = get_nodes_in_group("guards")
	var civilians: Array = get_nodes_in_group("civilians")
	guards.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name) < str(b.name))
	civilians.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name) < str(b.name))
	var nearest_type: String = "-"
	var nearest_name: String = "-"
	var nearest_m: float = INF
	var max_m: float = 0.0
	var in_range: int = 0
	for g_v: Node in guards:
		var g: Node3D = g_v as Node3D
		if g == null:
			continue
		var d: float = g.global_position.distance_to(anchor)
		nearest_m = minf(nearest_m, d)
		max_m = maxf(max_m, d)
		if d <= NPC_REACH_M:
			in_range += 1
		if d == nearest_m:
			nearest_type = "guard"
			nearest_name = str(g.name)
		print("ROUTE_NPC guard id=%s pos=%s dist_spawn=%.1f" % [str(g.name), _fmt(g.global_position), d])
	for c_v: Node in civilians:
		var c: Node3D = c_v as Node3D
		if c == null:
			continue
		var d: float = c.global_position.distance_to(anchor)
		nearest_m = minf(nearest_m, d)
		max_m = maxf(max_m, d)
		if d <= NPC_REACH_M:
			in_range += 1
		if d == nearest_m:
			nearest_type = "civilian"
			nearest_name = str(c.name)
		print("ROUTE_NPC civilian id=%s pos=%s dist_spawn=%.1f" % [str(c.name), _fmt(c.global_position), d])

	_check(
		guards.size() >= 1,
		"live guards found (%d)" % guards.size(),
		"no guard node in the guards group",
	)
	_check(
		civilians.size() >= 1,
		"live civilians found (%d)" % civilians.size(),
		"no civilian node in the civilians group",
	)
	var count_text: String = "guards=%d civilians=%d reported_guards=%d reported_civilians=%d" % [
		guards.size(), civilians.size(), REPORTED_GUARDS, REPORTED_CIVILIANS,
	]
	if guards.size() != REPORTED_GUARDS or civilians.size() != REPORTED_CIVILIANS:
		print("ROUTE_NPC count_delta %s" % count_text)
	else:
		print("ROUTE_NPC count_matches %s" % count_text)

	# Per-beat anchors. The guard population is fixed (no NPC moves, no count
	# change); this only changes the ruler from the spawn to each authored beat.
	var reachable: Array[String] = []
	var selection_gap: Array[String] = []
	_check(BEAT_ANCHORS.size() == 4, "four authored beat anchors defined",
		"anchors=%d" % BEAT_ANCHORS.size())
	for beat: String in ["S19", "S20", "S22", "S23"]:
		var spec: Dictionary = BEAT_ANCHORS[beat] as Dictionary
		var beat_pos: Vector3 = spec["pos"] as Vector3
		var near: Dictionary = _nearest_guard_to(guards, beat_pos)
		var covered: bool = float(near["m"]) <= NPC_ANCHOR_TOL_M
		var near_name: String = str(near["id"])
		print("ROUTE_NPC beat=%s anchor=%s pos=%s nearest_id=%s nearest_m=%.1f covered=%s" % [
			beat, str(spec["name"]), _fmt(beat_pos), near_name if near_name != "" else "none",
			float(near["m"]) if near["m"] != INF else -1.0, str(covered),
		])
		if covered:
			reachable.append(beat)
		else:
			selection_gap.append(beat)
	_check(reachable.has("S22") and reachable.has("S23"),
		"S22/S23 reachable via the authored Lounge constable C_20",
		"S22/S23 not covered by a spawned guard within %.1f m of C_20" % NPC_ANCHOR_TOL_M)
	# Coverage pins re-derived from the live run (evidence in the same log):
	# S19 portico/C_80 nearest guard was 34.6 m away -> genuinely NOT covered
	# (selection gap). S20 terrace/C_90 nearest guard measured 1.2 m (covered)
	# after the BC-72 cap removal (GuardPlacement.pick spawns every
	# Always/ungrouped member; no 4/6/8 cap -- mission_controller.gd:5116,
	# guard_placement.gd:105-114), so the old "must NOT be covered" pin was
	# stale. The pins below assert the TRUE measured state, not a softened
	# one: if coverage regresses either way, this probe fails.
	_check(not reachable.has("S19"),
		"S19 portico has no spawned guard within %.1f m of C_80 (selection gap recorded)" % NPC_ANCHOR_TOL_M,
		"S19 portico has a spawned guard within %.1f m of C_80" % NPC_ANCHOR_TOL_M)
	_check(reachable.has("S20"),
		"S20 terrace is covered by a spawned guard within %.1f m of C_90" % NPC_ANCHOR_TOL_M,
		"S20 terrace has no spawned guard within %.1f m of C_90" % NPC_ANCHOR_TOL_M)

	print("ROUTE_NPC SUMMARY guards=%d civilians=%d nearest_spawn_m=%.1f nearest_type=%s nearest_id=%s max_spawn_m=%.1f in_range_%.0fm=%d" % [
		guards.size(), civilians.size(), nearest_m if nearest_m != INF else -1.0,
		nearest_type, nearest_name, max_m if max_m != INF else -1.0, NPC_REACH_M, in_range,
	])
	print("ROUTE_NPC anchors reachable_beats=%s selection_gap_beats=%s (no NPC moved)" % [
		",".join(reachable) if not reachable.is_empty() else "none",
		",".join(selection_gap) if not selection_gap.is_empty() else "none",
	])
	var ok: bool = _fails == 0
	if ok:
		print("ROUTE_NPC PASS checks=%d fails=0 reachable_beats=%s selection_gap_beats=%s nearest_spawn_m=%.1f" % [
			_checks,
			",".join(reachable) if not reachable.is_empty() else "none",
			",".join(selection_gap) if not selection_gap.is_empty() else "none",
			nearest_m if nearest_m != INF else -1.0,
		])
	else:
		print("ROUTE_NPC FAIL checks=%d fails=%d" % [_checks, _fails])
	mission.queue_free()
	quit(0 if ok else 1)
