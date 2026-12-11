extends SceneTree
## S12 A/B probe: the Guildhall safe-room spawn, measured without moving content.
##
## Phase 3C. The defect: the mission picked the first `PlayerStart` whose floor
## ray hit, which is `Area6_PlayerStart` at (127.2747, 25.4694, -5.3296). The
## authored two-way link `BP_TATSafeRoom_C_0 -> TATSafeRoomPlayerStart_0`
## (`Guildhall_P`, SafeRoomIndex 6 = 0-based SafeRoom7) owns the P-level start
## at (-15.109, 26.1198, 82.7748) in the Area7 location. Note the numbering:
## `AreaIndex` 6 is 1-based Area6; matching it to the 0-based SafeRoomIndex 6
## selects the wrong start.
##
## This probe boots one real Contract 02 (order 2) Guildhall mission with the
## test-only `TAT2_SPAWN_OVERRIDE` env var and measures the body's settled pose:
##
##   * floor under the player, the dressing and lantern 3D distances;
##   * the floor under the lantern and the min 3D reach from a standable floor
##     point (the old Area6 lantern is 3.4+ m above the floor the body lands on);
##   * KF15 alley / KF16 car XZ distances (the driver constants at
##     `build/qa/route_driver.gd:85-86`, copied here read-only);
##   * the NPC anchor (nearest guard/civilian from the spawn);
##   * an authored-room fingerprint for both anchors (brick wall, wall sconce,
##     overhead timber cross beams) so the KF14 comparison is data, not prose.
##
## #95 split-brain: the player pose and the contract anchor (the legacy
## first-with-floor start the population is selected around) DIVERGE by design
## when the authored SafeRoom link moves the player. This probe asserts the
## divergence instead of assuming it: a per-map census of the authored
## two-way room<->start links from the generated rows (only the Guildhall
## Contract-02 set may carry one), plus the live player-vs-anchor distance on
## this boot (`S12_ANCHOR`, default expects the authored ~167 m Area6->Area7
## split pinned at both ends; override runs expect no split).
##
## It is a probe, not a played route: `route_claim` stays `none` and no content
## is moved. `--spawn=area6|area7|default|x,y,z` selects the pose (default keeps
## the mission's own selection so the fixed path can be re-checked).
##
## #136 spawn-box: the authored Area7 start sat inside the Civic wall shell,
## so the legacy snap perched the body on the wall top wedged between faces
## (drive test 3/4 facings 0.000 m). The probe pins the settled body standable
## (S12_SPAWN_BOX): the standing capsule is clear, no opposing knee-height
## wall faces box it in, and a short drive in the clearest facing moves the
## body. Probe-only: it moves the player body and claims no route.
##
## Run (one Godot at a time):
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 900 tools/godot --headless --path game \
##        --script res://tests/probe_s12_spawn_ab.gd -- --spawn=area7"

const HelpersScript: GDScript = preload("res://tests/e2e/e2e_helpers.gd")
const AREA6_START: Vector3 = Vector3(127.2747, 25.4694, -5.3296)
const LINKED_START: Vector3 = Vector3(-15.109, 26.1198, 82.7748)
## build/qa/route_driver.gd:85-86 (owned by the route-instruments lane; copied
## read-only so this probe never edits it).
const KF15_ALLEY_CENTER: Vector3 = Vector3(-5.6, 24.46, 73.5)
const KF16_CAR_POS: Vector3 = Vector3(19.0, 18.5304, 66.3382)
const LEVELS_DIR: String = "res://data/generated/levels/Guildhall/"
## #46 negative/positive matrix for the test-only spawn override. Each row is
## `raw` (the exact env value), `expect` (null = default path, Vector3 = accepted)
## and a short `why`. The valid control must still parse so the hardening did
## not over-reject a legitimate authored pose.
const OVERRIDE_CASES: Array = [
	{ "raw": "nan,nan,nan", "expect": null, "why": "NaN" },
	{ "raw": "inf,0,0", "expect": null, "why": "Inf" },
	{ "raw": "1e999,0,0", "expect": null, "why": "1e999 -> non-finite" },
	{ "raw": "abc,0,0", "expect": null, "why": "non-numeric" },
	{ "raw": "", "expect": null, "why": "empty" },
	{ "raw": "1,2", "expect": null, "why": "two fields" },
	{ "raw": "100000,0,0", "expect": null, "why": "out of sane range" },
	{ "raw": " 1 , 2 , 3 ", "expect": Vector3(1, 2, 3), "why": "valid control (spaced)" },
]

var _h: RefCounted = null
var _run_label: String = "default"
var _spawn_request: String = "default"
## #95: divergence/anchor assertions (own counters; the S12_OVERRIDE_MATRIX
## marker above is untouched). Summary `S12_ANCHOR checks=N fails=M`.
var _anchor_checks: int = 0
var _anchor_fails: int = 0


func _anchor_check(cond: bool, msg: String) -> void:
	_anchor_checks += 1
	if cond:
		print("  S12_ANCHOR ok: ", msg)
	else:
		_anchor_fails += 1
		printerr("  S12_ANCHOR FAIL: ", msg)


func _initialize() -> void:
	call_deferred("_run")


func _arg_value(prefix: String, fallback: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _run() -> void:
	_h = HelpersScript.new(self)
	var problems: Array[String] = _h.boot_problems()
	if not problems.is_empty():
		printerr("S12_AB FAIL boot: ", problems)
		quit(1)
		return
	_spawn_request = _arg_value("--spawn=", "default")
	var override: Vector3 = Vector3.INF
	match _spawn_request:
		"default":
			_run_label = "default"
		"area6":
			override = AREA6_START
			_run_label = "area6"
		"area7":
			override = LINKED_START
			_run_label = "area7"
		_:
			var parts: PackedStringArray = _spawn_request.split(",")
			if parts.size() != 3:
				printerr("S12_AB FAIL --spawn must be default|area6|area7|x,y,z (got '%s')" % _spawn_request)
				quit(1)
				return
			override = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
			_run_label = "custom"
	if override != Vector3.INF:
		OS.set_environment(
			"TAT2_SPAWN_OVERRIDE",
			"%.4f,%.4f,%.4f" % [override.x, override.y, override.z],
		)
	else:
		OS.unset_environment("TAT2_SPAWN_OVERRIDE")

	print("S12_AB run=%s spawn_request=%s" % [_run_label, _spawn_request])
	_room_fingerprint("area6", AREA6_START)
	_room_fingerprint("area7", LINKED_START)
	# #95: per-map safe-room link census from the authored generated rows (no
	# live load). Only a two-way room<->start binding can split the player pose
	# from the contract anchor; every other map must have zero links.
	_anchor_link_census()

	var res: Dictionary = await _h.instantiate_mission(2, 1800, 1)
	var mission: Node = res["mission"] as Node
	var player: Node3D = res.get("player") as Node3D
	if mission == null or player == null or bool(res.get("timed_out", true)):
		printerr("S12_AB FAIL contract 02 mission did not load (timed_out=%s)" % str(res.get("timed_out", true)))
		_h.restore_state()
		quit(1)
		return

	# #46: exercise the override parser on the loaded mission (the matrix only
	# reads the env var; the already-spawned body is unaffected).
	var matrix_fails: int = _override_matrix(mission)
	if override != Vector3.INF:
		OS.set_environment(
			"TAT2_SPAWN_OVERRIDE",
			"%.4f,%.4f,%.4f" % [override.x, override.y, override.z],
		)
	else:
		OS.unset_environment("TAT2_SPAWN_OVERRIDE")

	# Let gravity settle the body on the authored floor (spawn is +1.0 m above
	# the start, the drop is < 3 m, ~60 physics frames; 150 is generous).
	await _h.step_physics(150)
	var player_pos: Vector3 = player.global_position
	var world: World3D = player.get_world_3d()
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var player_rid: Array[RID] = []
	if player is CollisionObject3D:
		player_rid = [(player as CollisionObject3D).get_rid()]

	var floor_under_player: float = _ray_floor(
		space,
		player_pos + Vector3(0, 0.5, 0),
		player_pos + Vector3(0, -6.0, 0),
		player_rid,
	)
	var player_floor_info: Dictionary = _ray_floor_info(
		space,
		player_pos + Vector3(0, 0.5, 0),
		player_pos + Vector3(0, -6.0, 0),
		player_rid,
	)
	print("S12_AB player_floor_mesh=%s body=%s" % [str(player_floor_info.get("mesh", "")), str(player_floor_info.get("body", ""))])
	if OS.get_cmdline_user_args().has("--floor-grid"):
		for gz: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
			for gx: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
				var gp: Vector3 = player_pos + Vector3(gx, 0.5, gz)
				var gi: Dictionary = _ray_floor_info(
					space,
					gp,
					gp + Vector3(0, -6.0, 0),
					player_rid,
				)
				print("S12_GRID dx=%.2f dz=%.2f y=%.4f mesh=%s %s" % [
					gx, gz, float(gi.get("y", -999.0)), str(gi.get("mesh", "")), str(gi.get("shape", ""))])
	var dressing: Node3D = mission.get("_saferoom_dressing") as Node3D
	var lantern: Node3D = null
	if dressing != null:
		lantern = dressing.get_node_or_null("SafeRoomLanternStation") as Node3D
	var dressing_pos: Vector3 = dressing.global_position if dressing != null else Vector3.INF
	var lantern_pos: Vector3 = lantern.global_position if lantern != null else Vector3.INF
	var lantern_floor: float = -999.0
	var lantern_height: float = -1.0
	var reach_min: float = -1.0
	var reach_offset: float = -1.0
	var reach_standable: bool = false
	var reach_any: float = -1.0
	if lantern != null:
		lantern_floor = _ray_floor(
			space,
			lantern_pos + Vector3(0, 1.0, 0),
			lantern_pos + Vector3(0, -8.0, 0),
			player_rid,
		)
		lantern_height = lantern_pos.y - lantern_floor
		# The room is out of the wall along the dressing's local -Z (the lantern
		# spot's own "out of the wall" axis). Walk out 0.30..0.60 m, land on the
		# floor, and take the closest point a standing capsule can occupy.
		var out: Vector3 = -dressing.global_transform.basis.z
		out.y = 0.0
		out = out.normalized()
		for step_i: int in range(7):
			var off: float = 0.30 + 0.05 * float(step_i)
			var probe: Vector3 = lantern_pos + out * off
			var fy: float = _ray_floor(
				space,
				probe + Vector3(0, 1.0, 0),
				probe + Vector3(0, -8.0, 0),
				player_rid,
			)
			if fy < -900.0:
				continue
			var feet: Vector3 = Vector3(probe.x, fy, probe.z)
			var d: float = feet.distance_to(lantern_pos)
			if reach_any < 0.0 or d < reach_any:
				reach_any = d
			if not _capsule_clear(space, feet, player_rid):
				continue
			if reach_min < 0.0 or d < reach_min:
				reach_min = d
				reach_offset = off
				reach_standable = true

	var kf15: float = _xz_dist(player_pos, KF15_ALLEY_CENTER)
	var kf16: float = _xz_dist(player_pos, KF16_CAR_POS)
	var guards: Array = get_nodes_in_group("guards")
	var civs: Array = get_nodes_in_group("civilians")
	var nearest_npc: float = -1.0
	for g: Node in guards:
		if g is Node3D:
			var d: float = (g as Node3D).global_position.distance_to(player_pos)
			if nearest_npc < 0.0 or d < nearest_npc:
				nearest_npc = d
	for c: Node in civs:
		if c is Node3D:
			var d: float = (c as Node3D).global_position.distance_to(player_pos)
			if nearest_npc < 0.0 or d < nearest_npc:
				nearest_npc = d

	print("S12_AB player_settle=%.4f,%.4f,%.4f floor_under_player=%.4f source=%s" % [
		player_pos.x, player_pos.y, player_pos.z, floor_under_player, str(mission.get("fallback_spawn_source"))])
	print("S12_AB dressing_pos=%.4f,%.4f,%.4f player_to_dressing_3d=%.4f" % [
		dressing_pos.x, dressing_pos.y, dressing_pos.z, player_pos.distance_to(dressing_pos)])
	print("S12_AB lantern_pos=%.4f,%.4f,%.4f player_to_lantern_3d=%.4f player_to_lantern_interact_3d=%.4f" % [
		lantern_pos.x, lantern_pos.y, lantern_pos.z, player_pos.distance_to(lantern_pos),
		player_pos.distance_to(lantern_pos + Vector3(0, 0.29, 0))])
	print("S12_AB lantern_floor=%.4f lantern_height_above_floor=%.4f lantern_reach_min_3d=%.4f reach_any=%.4f reach_offset=%.2f standable=%s" % [
		lantern_floor, lantern_height, reach_min, reach_any, reach_offset, str(reach_standable)])
	print("S12_AB kf15_alley_xz=%.4f kf16_car_xz=%.4f npc_count=%d civilian_count=%d nearest_npc_m=%.4f" % [
		kf15, kf16, guards.size(), civs.size(), nearest_npc])
	print("S12_AB JSON {\"run\":\"%s\",\"spawn\":[%.4f,%.4f,%.4f],\"floor\":%.4f,\"dressing\":[%.4f,%.4f,%.4f],\"lantern\":[%.4f,%.4f,%.4f],\"player_to_dressing\":%.4f,\"player_to_lantern\":%.4f,\"lantern_floor\":%.4f,\"lantern_height\":%.4f,\"reach_min\":%.4f,\"reach_offset\":%.2f,\"standable\":%s,\"kf15\":%.4f,\"kf16\":%.4f,\"npcs\":%d}" % [
		_run_label, player_pos.x, player_pos.y, player_pos.z, floor_under_player,
		dressing_pos.x, dressing_pos.y, dressing_pos.z,
		lantern_pos.x, lantern_pos.y, lantern_pos.z,
		player_pos.distance_to(dressing_pos), player_pos.distance_to(lantern_pos),
		lantern_floor, lantern_height, reach_min, reach_offset, str(reach_standable), kf15, kf16, guards.size() + civs.size()])

	# #95: player-vs-anchor divergence on this boot. The mission's contract
	# anchor (guard/loot/clue/escape eligibility) is the legacy
	# first-with-floor start when the authored SafeRoom link moves the player;
	# otherwise it IS the player pose. Either way the split is measured, not
	# assumed — and pinned per mode below.
	var anchor_valid: bool = bool(mission.get("spawn_anchor_valid"))
	var anchor_pos: Vector3 = mission.get("spawn_anchor")
	var eff_anchor: Vector3 = anchor_pos if anchor_valid else player_pos
	var divergence: float = player_pos.distance_to(eff_anchor)
	print("S12_ANCHOR run=%s valid=%s anchor=[%.4f,%.4f,%.4f] eff_anchor=[%.4f,%.4f,%.4f] player=[%.4f,%.4f,%.4f] divergence_m=%.4f" % [
		_run_label, str(anchor_valid),
		anchor_pos.x, anchor_pos.y, anchor_pos.z,
		eff_anchor.x, eff_anchor.y, eff_anchor.z,
		player_pos.x, player_pos.y, player_pos.z, divergence])
	if override != Vector3.INF:
		# Override path (incl. the gated --spawn=area7): the anchor is never
		# set, so the effective anchor is the player by construction — no
		# split is possible. The body must still land on the requested pose.
		_anchor_check(not anchor_valid,
			"override run keeps anchor unset (no split-brain), valid=%s" % str(anchor_valid))
		_anchor_check(divergence < 0.5,
			"override run divergence=%.4f m (want < 0.5)" % divergence)
		_anchor_check(player_pos.distance_to(override) < 5.0,
			"override run settled within 5 m of the requested pose (d=%.3f)" % player_pos.distance_to(override))
	else:
		# Default path: the authored SafeRoom link must win for the player
		# (Area7) while the anchor stays on the legacy first-with-floor
		# start (Area6) — the measured ~167 m split, pinned at both ends.
		_anchor_check(anchor_valid,
			"default run sets the legacy anchor, valid=%s" % str(anchor_valid))
		_anchor_check(anchor_pos.distance_to(AREA6_START) < 5.0,
			"default anchor sits on the Area6 start (d=%.3f)" % anchor_pos.distance_to(AREA6_START))
		_anchor_check(player_pos.distance_to(LINKED_START) < 5.0,
			"default player settles in the Area7 safe room (d=%.3f)" % player_pos.distance_to(LINKED_START))
		_anchor_check(divergence >= 150.0 and divergence <= 180.0,
			"default divergence=%.3f m (want the authored Area6->Area7 split, 150..180)" % divergence)
	print("S12_ANCHOR %s checks=%d fails=%d" % ["PASS" if _anchor_fails == 0 else "FAIL", _anchor_checks, _anchor_fails])

	# #136 spawn-box: pin the settled body standable (capsule clear, not
	# boxed in by opposing faces, drives in the clearest facing).
	var box_fails: int = await _spawn_box_checks(space, player, player_pos, player_rid)

	await _h.free_node(mission)
	_h.restore_state()
	OS.unset_environment("TAT2_SPAWN_OVERRIDE")
	print("S12_AB DONE run=%s" % _run_label)
	if matrix_fails > 0:
		printerr("S12_AB FAIL spawn-override matrix fails=%d" % matrix_fails)
		quit(1)
		return
	if box_fails > 0:
		printerr("S12_AB FAIL spawn-box checks fails=%d" % box_fails)
		quit(1)
		return
	if _anchor_fails > 0:
		printerr("S12_AB FAIL anchor/divergence checks fails=%d" % _anchor_fails)
		quit(1)
		return
	quit(0)


## #95: per-map safe-room link census from the authored generated rows (no live
## load). A map can only split the player pose from the contract anchor when a
## `BP_TATSafeRoom` actor names a start AND that start names the room back
## (the loader's two-way rule in level_loader.gd); a one-way record is refused
## there with a warning, so it is asserted absent here too. Only the Guildhall
## Contract-02 set may carry a link; every other mission map must have zero
## rooms and zero links (its anchor can never split by construction).
func _anchor_link_census() -> void:
	var mc_probe: Node = (load("res://src/missions/mission_controller.gd") as GDScript).new()
	var sets: Dictionary = {
		"guildhall": mc_probe.call("_map_id_to_sublevels", "guildhall", 2),
		"old_manor": mc_probe.call("_map_id_to_sublevels", "old_manor", 3),
		"ftue": mc_probe.call("_map_id_to_sublevels", "ftue", 1),
		"thieves_den": mc_probe.call("_map_id_to_sublevels", "thieves_den", 1),
	}
	mc_probe.free()
	for map_id: String in ["guildhall", "old_manor", "ftue", "thieves_den"]:
		var census: Dictionary = _census_links(map_id, sets[map_id] as Array)
		var rooms: Array = census.get("rooms", []) as Array
		var links: Array = census.get("links", []) as Array
		var one_way: Array = census.get("one_way", []) as Array
		print("S12_ANCHOR_CENSUS map=%s files=%d rooms=%d links=%d one_way=%d %s" % [
			map_id, (sets[map_id] as Array).size(), rooms.size(), links.size(), one_way.size(), str(links)])
		if map_id == "guildhall":
			_anchor_check(rooms.size() == 1 and links.size() == 1,
				"guildhall carries exactly one safe room and one two-way link (rooms=%d links=%d)" % [
					rooms.size(),
					links.size(),
				])
			if links.size() == 1:
				var link: Dictionary = links[0] as Dictionary
				_anchor_check(str(link.get("room", "")) == "BP_TATSafeRoom_C_0"
						and str(link.get("start", "")) == "TATSafeRoomPlayerStart_0"
						and int(link.get("index", -1)) == 6,
					"guildhall link is the authored Area7 pair (room=%s start=%s index=%s)" % [
						str(link.get("room", "")), str(link.get("start", "")), str(link.get("index", ""))])
				_anchor_check((link.get("pos", Vector3.INF) as Vector3).distance_to(LINKED_START) < 0.05,
					"guildhall linked start sits on the authored Area7 pose")
			_anchor_check(one_way.is_empty(),
				"guildhall has no one-way start->room records (loader would refuse them): %s" % str(one_way))
		else:
			_anchor_check(rooms.is_empty() and links.is_empty(),
				"%s has no safe rooms and no links (anchor can never split): rooms=%d links=%d" % [
					map_id,
					rooms.size(),
					links.size(),
				])
			_anchor_check(one_way.is_empty(),
				"%s has no one-way start->room records: %s" % [map_id, str(one_way)])


## Two-way safe-room bindings across one map's loaded sublevel set. Mirrors the
## loader rule: a room actor names its start (`safe_room_player_start`) and the
## start marker names the room back (`safe_room`); anything else is one-way.
## Returns {rooms, links:[{room, start, index, pos}], one_way:[start names]}.
func _census_links(map_id: String, sublevels: Array) -> Dictionary:
	var rooms: Array = []
	var room_by_start: Dictionary = {}
	var starts: Dictionary = {}
	for sub_v: Variant in sublevels:
		var sub: String = str(sub_v)
		if not FileAccess.file_exists(sub):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(sub))
		if not (parsed is Dictionary):
			continue
		var data: Dictionary = parsed as Dictionary
		for a_v: Variant in (data.get("actors", []) as Array):
			if not (a_v is Dictionary):
				continue
			var rec: Dictionary = a_v as Dictionary
			if str(rec.get("class", "")).find("TATSafeRoom") < 0:
				continue
			var owned: String = str(rec.get("safe_room_player_start", ""))
			if owned == "":
				continue
			rooms.append(rec.get("name", ""))
			room_by_start[owned] = { "actor": str(rec.get("name", "")), "index": int(rec.get("safe_room_index", -1)) }
		for m_v: Variant in (data.get("markers", []) as Array):
			if not (m_v is Dictionary):
				continue
			var mk: Dictionary = m_v as Dictionary
			if str(mk.get("class", "")).find("PlayerStart") < 0:
				continue
			var named: String = str(mk.get("safe_room", ""))
			if named == "":
				continue
			var pos_arr: Array = mk.get("pos", [0, 0, 0])
			starts[str(mk.get("name", ""))] = { "room": named, "pos": Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2])) }
	var links: Array = []
	var one_way: Array = []
	for start_name: String in starts.keys():
		var entry: Dictionary = starts[start_name] as Dictionary
		var link_v: Variant = room_by_start.get(start_name)
		if (link_v is Dictionary
				and str((link_v as Dictionary).get("actor", "")) == str(entry.get("room", ""))):
			links.append({"room": str(entry.get("room", "")), "start": start_name,
				"index": int((link_v as Dictionary).get("index", -1)), "pos": entry.get("pos", Vector3.ZERO)})
		else:
			one_way.append(start_name)
	return { "map": map_id, "rooms": rooms, "links": links, "one_way": one_way }


## #46: run OVERRIDE_CASES through the mission's own
## `_spawn_override_position()` and assert each malformed value returns null
## (default path) while the control parses. Returns the failure count.
func _override_matrix(mission: Node) -> int:
	var fails: int = 0
	var checks: int = 0
	for case_v: Variant in OVERRIDE_CASES:
		var c: Dictionary = case_v as Dictionary
		var raw: String = str(c["raw"])
		var expect: Variant = c["expect"]
		OS.set_environment("TAT2_SPAWN_OVERRIDE", raw)
		var got: Variant = mission.call("_spawn_override_position")
		checks += 1
		var ok: bool = false
		if expect == null:
			ok = got == null
		elif expect is Vector3 and got is Vector3:
			ok = (got as Vector3).is_equal_approx(expect as Vector3)
		var exp_desc: String = "null" if expect == null else str(expect)
		var got_desc: String = "null" if got == null else str(got)
		if ok:
			print("S12_OVERRIDE ok raw='%s' (%s) -> %s" % [raw, str(c["why"]), got_desc])
		else:
			fails += 1
			printerr("S12_OVERRIDE FAIL raw='%s' (%s) expected=%s got=%s" % [raw, str(c["why"]), exp_desc, got_desc])
	print("S12_OVERRIDE_MATRIX %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	return fails


func _xz_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))


func _ray_floor(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array[RID],
) -> float:
	return float(_ray_floor_info(space, from, to, exclude).get("y", -999.0))


## Floor hit plus the authored mesh the collider came from (shape meta).
func _ray_floor_info(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array[RID],
) -> Dictionary:
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, 1)
	q.hit_back_faces = true
	q.exclude = exclude
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return { "y": -999.0, "mesh": "", "body": "" }
	var mesh_name: String = ""
	var body_name: String = ""
	var shape_desc: String = ""
	var collider: Variant = hit.get("collider")
	if collider is StaticBody3D:
		var body: StaticBody3D = collider as StaticBody3D
		body_name = str(body.name)
		var shape_idx: int = int(hit.get("shape", -1))
		if shape_idx >= 0:
			var owner_id: int = body.shape_find_owner(shape_idx)
			var owner_node: Object = body.shape_owner_get_owner(owner_id)
			if owner_node != null and owner_node.has_meta("ue_mesh"):
				mesh_name = str(owner_node.get_meta("ue_mesh"))
			if owner_node is CollisionShape3D:
				var cs: CollisionShape3D = owner_node as CollisionShape3D
				if cs.shape is BoxShape3D:
					shape_desc = "box size=%s xf=%s" % [
						str((cs.shape as BoxShape3D).size),
						str(cs.global_transform),
					]
				elif cs.shape is ConcavePolygonShape3D:
					var faces: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
					if not faces.is_empty():
						var mn: Vector3 = cs.global_transform * faces[0]
						var mx: Vector3 = mn
						for fv: Vector3 in faces:
							var wv: Vector3 = cs.global_transform * fv
							mn = Vector3(minf(mn.x, wv.x), minf(mn.y, wv.y), minf(mn.z, wv.z))
							mx = Vector3(maxf(mx.x, wv.x), maxf(mx.y, wv.y), maxf(mx.z, wv.z))
						shape_desc = "concave aabb=%s..%s" % [str(mn), str(mx)]
					else:
						shape_desc = "concave empty"
				else:
					shape_desc = "shape=%s xf=%s" % [cs.shape.get_class(), str(cs.global_transform)]
	return {
		"y": float((hit["position"] as Vector3).y),
		"mesh": mesh_name,
		"body": body_name,
		"shape": shape_desc,
	}


## Standing capsule (0.35 m radius, 1.7 m tall) at `feet`; true when clear.
func _capsule_clear(space: PhysicsDirectSpaceState3D, feet: Vector3, exclude: Array[RID]) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.7
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), feet + Vector3(0, 0.86, 0))
	params.collision_mask = 1
	params.exclude = exclude
	var hits: Array[Dictionary] = space.intersect_shape(params, 4)
	return hits.is_empty()


## Knee-height wall distance in `dir` (12 m layer-1 ray); 12.0 when nothing hit.
func _ray_wall_dist(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	dir: Vector3,
	exclude: Array[RID],
) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * 12.0, 1)
	q.hit_back_faces = true
	q.exclude = exclude
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return 12.0
	var hp: Variant = hit.get("position", null)
	if hp is Vector3:
		return from.distance_to(hp as Vector3)
	return 12.0


## #136 spawn-box checks on the settled player body. Returns the failure
## count (0 = standable): the standing capsule is clear (not wedged between
## faces), no opposing knee-height wall faces box it in (< 0.5 m on both
## sides of either axis), and a 240-frame drive in the clearest facing moves
## the body (>= 0.5 m, or >= 70% of the measured clearance when a wall is
## legitimately close). Probe-only: moves the player body, claims no route.
func _spawn_box_checks(
	space: PhysicsDirectSpaceState3D,
	player: Node3D,
	settled: Vector3,
	exclude: Array[RID],
) -> int:
	var fails: int = 0
	var checks: int = 0
	checks += 1
	if _capsule_clear(space, settled, exclude):
		print("S12_SPAWN_BOX capsule clear at settle -> ok")
	else:
		fails += 1
		printerr("S12_SPAWN_BOX FAIL standing capsule overlaps at settle %s (wedged)" % str(settled))
	var dirs: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var names: Array[String] = ["+x", "-x", "+z", "-z"]
	var dists: Array[float] = []
	for d: Vector3 in dirs:
		dists.append(_ray_wall_dist(space, settled + Vector3(0, 0.5, 0), d, exclude))
	checks += 1
	if not (dists[0] < 0.5 and dists[1] < 0.5) and not (dists[2] < 0.5 and dists[3] < 0.5):
		print("S12_SPAWN_BOX enclosure %s=%.2f %s=%.2f %s=%.2f %s=%.2f m -> ok" % [
			names[0], dists[0], names[1], dists[1], names[2], dists[2], names[3], dists[3]])
	else:
		fails += 1
		printerr("S12_SPAWN_BOX FAIL enclosed by opposing faces %s=%.2f %s=%.2f %s=%.2f %s=%.2f m" % [
			names[0], dists[0], names[1], dists[1], names[2], dists[2], names[3], dists[3]])
	# Drive the clearest facing: body forward is -Z, so yaw maps
	# +X -> -PI/2, -X -> +PI/2, +Z -> PI, -Z -> 0.
	var best: int = 0
	for i: int in range(4):
		if dists[i] > dists[best]:
			best = i
	var yaws: Array[float] = [-PI * 0.5, PI * 0.5, PI, 0.0]
	checks += 1
	(player as Node3D).rotation.y = yaws[best]
	await _h.step_physics(5)
	var start: Vector3 = (player as Node3D).global_position
	_h.press_action("move_forward")
	await _h.step_physics(240)
	_h.release_action("move_forward")
	var moved: float = Vector2(
		(player as Node3D).global_position.x - start.x,
		(player as Node3D).global_position.z - start.z).length()
	if moved >= 0.5 or moved >= 0.7 * dists[best]:
		print("S12_SPAWN_BOX drive facing=%s clearance=%.2f moved=%.3f m -> ok" % [
			names[best], dists[best], moved])
	else:
		fails += 1
		printerr("S12_SPAWN_BOX FAIL drive facing=%s clearance=%.2f moved=%.3f m (need >=0.5 or >=70%% of clearance)" % [
			names[best], dists[best], moved])
	print("S12_SPAWN_BOX %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	return fails


## Authored-room fingerprint from the generated Guildhall rows (read-only).
## Counts the KF14 subjects near an anchor: brick wall panels, the oval sconce
## and the timber cross beams with their heights above the anchor.
func _room_fingerprint(label: String, anchor: Vector3) -> void:
	var wall: int = 0
	var sconce: int = 0
	var beams: Array[String] = []
	var beams_over: int = 0
	for f: String in ["Guildhall_P.tatlevel.json", "Guildhall_PeripheryA.tatlevel.json"]:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LEVELS_DIR + f))
		if not (parsed is Dictionary):
			continue
		for m_v: Variant in (parsed as Dictionary).get("meshes", []):
			if not (m_v is Dictionary):
				continue
			var m: Dictionary = m_v as Dictionary
			var pos: Array = m.get("pos", [])
			if pos.size() < 3:
				continue
			var p: Vector3 = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
			if p.distance_to(anchor) > 8.0:
				continue
			var mesh: String = str(m.get("mesh", ""))
			if mesh.ends_with("SM_Urban_Ext_Wall_4x6"):
				wall += 1
			if mesh.ends_with("SM_WallLightB"):
				sconce += 1
			if mesh.contains("SM_CrossBeam"):
				beams.append("%s@y%.2f" % [mesh.get_file(), p.y])
				if p.y > anchor.y + 3.0:
					beams_over += 1
	print("S12_ROOM area=%s anchor=%.3f,%.3f,%.3f wall_4x6_near8m=%d wall_light_near8m=%d crossbeam_near8m=%d crossbeam_above_floor_3m=%d beams=%s" % [
		label, anchor.x, anchor.y, anchor.z, wall, sconce, beams.size(), beams_over, str(beams)])
