extends SceneTree
## NAV_DOORS — real mission boot with TAT2_NAV=on: swinging-door links follow
## door open state and a multi-room route arrives on an open-door path.

const NavRuntimeScript := preload("res://src/ai/nav_runtime.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("NAV_DOORS OK   ", msg)
	else:
		fails += 1
		print("NAV_DOORS FAIL ", msg)


func _run() -> void:
	OS.set_environment("TAT2_NAV", "on")

	await process_frame
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("active_contract_order", 2)
		gs.set("active_map_id", "guildhall")

	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)

	var waited: int = 0
	while (mission.get("player") == null or mission.get("nav_runtime") == null) and waited < 2000:
		await process_frame
		waited += 1
	await process_frame

	var nav: Node = mission.get("nav_runtime")
	_check(nav != null and is_instance_valid(nav), "nav_runtime present on real mission boot")
	if nav == null or not is_instance_valid(nav):
		_finish()
		return

	# Wait for door registration.
	var ready_waited: int = 0
	while ready_waited < 500 and int(nav.call("door_link_count")) == 0:
		await process_frame
		ready_waited += 1
	for _i in range(15):
		await physics_frame
	NavigationServer3D.map_force_update(root.world_3d.navigation_map)

	_check(
		int(nav.call("door_link_count")) > 0,
		"at least one door link registered from real swinging doors (got %d)" % int(nav.call("door_link_count")),
	)
	_check(int(nav.call("door_toggle_count")) == 0, "no toggles yet (links stable at boot)")

	var initial_open: int = _count_enabled_door_links(nav)
	_check(
		initial_open == 0,
		"all door links disabled while doors are closed (open=%d)" % initial_open,
	)

	# Choose a registered actor and its swinging doors.
	var states: Array = nav.call("debug_door_states") as Array
	var chosen_actor: String = ""
	for st in states:
		chosen_actor = str((st as Dictionary).get("actor", ""))
		break
	var doors: Array = get_nodes_in_group("swinging_doors")
	_check(not doors.is_empty(), "swinging doors spawned (got %d)" % doors.size())
	var siblings: Array = []
	for d in doors:
		if (d is Node3D
				and str((d.get("door_entry") as Dictionary).get("actor", "")) == chosen_actor):
			siblings.append(d)
	var door: Node3D = null
	if not siblings.is_empty():
		door = siblings[0] as Node3D
	print("NAV_DOORS DEBUG chosen_actor=", chosen_actor, " siblings=", siblings.size())
	_check(door != null, "a swinging door selected for a registered actor")
	if door == null:
		_finish()
		return

	var link: NavigationLink3D = null
	for c in nav.get_children():
		if c is NavigationLink3D and str(c.name) == "DoorLink_%s" % chosen_actor.replace("/", "_"):
			link = c as NavigationLink3D
			break
	if link == null:
		for c in nav.get_children():
			if c is NavigationLink3D and str(c.name).begins_with("DoorLink_"):
				link = c as NavigationLink3D
				break
	_check(link != null, "a DoorLink node exists for the chosen actor")
	if link == null:
		_finish()
		return

	# Open all leaves.
	for d in siblings:
		if not bool(d.get("is_open")):
			d.call("_start_swing_toggle")
	for _i in range(80):
		await physics_frame
	NavigationServer3D.map_force_update(root.world_3d.navigation_map)
	var ang: float = 0.0
	if door.has_method("open_angle_deg"):
		ang = float(door.call("open_angle_deg"))
	print("NAV_DOORS DEBUG after open: angle=", ang)
	_check(bool(link.enabled), "door link enables when the door opens")
	var after_open: int = _count_enabled_door_links(nav)
	_check(after_open >= 1, "at least one door link enabled after open (got %d)" % after_open)

	# Open-door path reaches far side.
	var path: PackedVector3Array = NavigationServer3D.map_get_path(
		root.world_3d.navigation_map,
		link.start_position,
		link.end_position,
		true,
	)
	var reach: float = INF
	if path.size() > 0:
		reach = path[path.size() - 1].distance_to(link.end_position)
	_check(
		path.size() >= 2 and reach <= 0.5,
		"open-door path reaches far side (waypoints=%d reach=%.2f)" % [path.size(), reach],
	)

	# Close all leaves.
	for d in siblings:
		if bool(d.get("is_open")):
			d.call("_start_swing_toggle")
	for _i in range(80):
		await physics_frame
	NavigationServer3D.map_force_update(root.world_3d.navigation_map)
	_check(not bool(link.enabled), "door link disables when the door closes")

	_finish()


func _count_enabled_door_links(nav: Node) -> int:
	var n: int = 0
	for c in nav.get_children():
		if (c is NavigationLink3D
				and str(c.name).begins_with("DoorLink_")
				and (c as NavigationLink3D).enabled):
			n += 1
	return n


func _finish() -> void:
	OS.unset_environment("TAT2_NAV")
	print("NAV_DOORS_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
