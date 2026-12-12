extends SceneTree

## Issue #256 door-leaf probe.
##
## Lead-08: fail-closed. The old shape printed `orphan_doors=0 total=0` and
## quit(0) unconditionally — a mission that never spawned PASSed vacuously
## on the parent's substring marker. Now: no doors at all, or any orphan,
## is `DOOR_LEAVES FAIL` + `quit(1)`; `fails=` rides the summary line so the
## runner's strict band can require it.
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
	while ((mission.get("player") == null or get_nodes_in_group("swinging_doors").is_empty())
			and waited < 2000):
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
	if doors.is_empty():
		printerr("DOOR_LEAVES FAIL: swinging_doors group empty after mission spawn wait — nothing checked")
		print("DOOR_LEAVES_SUMMARY: fails=1 doors=0 orphans=", orphan)
		quit(1)
		return
	if orphan > 0:
		printerr("DOOR_LEAVES FAIL: ", orphan, " door(s) have no leaf")
		print("DOOR_LEAVES_SUMMARY: fails=1 doors=", doors.size(), " orphans=", orphan)
		quit(1)
		return
	print("DOOR_LEAVES_SUMMARY: fails=0 doors=", doors.size(), " orphans=0")
	quit(0)
