extends SceneTree
## Issue #256 door-leaf probe.
const MISSION_SCENE := "res://scenes/mission.tscn"

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var gs: Node = root.get_node_or_null("GameState")
	if gs != null:
		gs.active_map_id = "guildhall"
		gs.set("active_contract_order", 4)
	var mission: Node = (load(MISSION_SCENE) as PackedScene).instantiate()
	root.add_child(mission)
	var waited: int = 0
	while (mission.get("player") == null or get_nodes_in_group("swinging_doors").is_empty()) and waited < 2000:
		await process_frame
		waited += 1
	for _i in range(30):
		await process_frame
	var doors: Array = get_nodes_in_group("swinging_doors")
	print("DOOR_LEAVES: swinging_doors count=", doors.size())
	var orphan: int = 0
	for d in doors:
		var leaves: int = 0
		for c in d.get_children():
			if c is MeshInstance3D:
				leaves += 1
			for cc in c.get_children():
				if cc is MeshInstance3D:
					leaves += 1
		if leaves == 0:
			orphan += 1
			print("DOOR_LEAVES: ORPHAN door=", d.name, " pos=", d.global_position)
		else:
			print("DOOR_LEAVES: door=", d.name, " leaves=", leaves, " pos=", d.global_position)
	print("DOOR_LEAVES: orphan_doors=", orphan, " total=", doors.size())
	quit(0)
