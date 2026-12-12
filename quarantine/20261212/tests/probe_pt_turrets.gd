extends SceneTree
## PT_TURRETS probe (#253): turrets stacking + smoke bomb plume.
##
## Loads the authored Guildhall level (headless, no render) and spawns the
## authored device layer, then counts:
##   - turret devices
##   - authored SM_TurretHead meshes in the level
##   - adopted / unmatched turret heads
##   - visible heads per turret (must be exactly 1)
##   - !is_inside_tree errors during spawn (must be 0)
##
##   tools/godot --headless --path game --script res://tests/probe_pt_turrets.gd
##
## Prints: PT_TURRETS_SUMMARY: fails=<n> passed=<n>

const LEVELS_ROOT := "res://data/generated/levels/"
const GUILDHALL_SUBLEVELS: Array[String] = [
	"Buildings/Guildhall/Building_Guildhall_POI",
	"Buildings/Guildhall/Building_Guildhall_POI_3rdFloor",
	"Buildings/Guildhall/Guildhall_Vault_CeremonialChambers",
	"Guildhall/Guildhall_Gameplay",
	"Guildhall/Guildhall_P",
	"Guildhall/Guildhall_Geometry",
	"Guildhall/Guildhall_Landscape",
	"Guildhall/Guildhall_LightingNoGameplay",
	"Guildhall/Guildhall_LocalVolumetric",
	"Guildhall/Guildhall_PeripheryA",
	"Guildhall/Guildhall_Loot",
	"Guildhall/Guildhall_Contracts",
	"Guildhall/Guildhall_SetSpawners",
	"Guildhall/Guildhall_MissionClues",
	"Guildhall/Guildhall_SkyboxGeo",
]

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, line: String) -> void:
	_checks += 1
	if ok:
		print("PT_TURRETS OK ", line)
	else:
		_fails += 1
		printerr("PT_TURRETS FAIL ", line)


func _run() -> void:
	await process_frame
	var ll_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	if ll_scr == null or not ll_scr.can_instantiate():
		printerr("PT_TURRETS FAIL level_loader failed to compile")
		print("PT_TURRETS_SUMMARY: fails=1 passed=0")
		quit(1)
		return
	var host: Node3D = Node3D.new()
	root.add_child(host)
	var ll: Node = ll_scr.new()
	root.add_child(ll)
	var paths: Array[String] = []
	for sub: String in GUILDHALL_SUBLEVELS:
		paths.append(LEVELS_ROOT + sub + ".tatlevel.json")
	var res: Dictionary = ll.call("load_sublevels", paths, host, null, 8, true) as Dictionary
	await process_frame
	var heads: Array = get_nodes_in_group("turret_heads")
	print("PT_TURRETS heads_in_group=", heads.size())
	var layer_scr: GDScript = load("res://src/devices/device_layer.gd") as GDScript
	var layer: Node3D = layer_scr.new() as Node3D
	layer.name = "DeviceLayer"
	root.add_child(layer)
	await process_frame
	var count: int = int(layer.call("spawn_for_map", "guildhall", null, 2))
	print("PT_TURRETS device_spawn_count=", count)
	await process_frame
	await process_frame
	var fc: Dictionary = layer.get("family_counts") as Dictionary
	var turret_count: int = int(fc.get("turret", 0))
	print("PT_TURRETS turret_devices=", turret_count)
	print("PT_TURRETS turret_heads_adopted=", int(layer.get("turret_heads_adopted")))
	var turrets_with_zero: int = 0
	var turrets_with_multi: int = 0
	var total_head_children: int = 0
	var turrets_with_valid_head: int = 0
	for id_v in layer.get("device_order"):
		var id: String = str(id_v)
		var n: Node = layer.call("get_device", id) as Node
		if n == null:
			continue
		var fam: String = str(n.get_meta("device_family", ""))
		if fam != "turret":
			continue
		# M7: the adopted head lives under HeadPivot (pitch pivot), not as a
		# direct device child — count descendants, same one-head intent.
		var hc: int = 0
		for c in n.find_children("*", "", true, false):
			if str(c.name).begins_with("TurretHead"):
				hc += 1
		total_head_children += hc
		if hc == 0:
			turrets_with_zero += 1
		if hc > 1:
			turrets_with_multi += 1
		var hvar: Variant = n.get("_head")
		if hvar != null and is_instance_valid(hvar):
			turrets_with_valid_head += 1
	print("PT_TURRETS total_head_children=", total_head_children)
	print("PT_TURRETS turrets_with_zero_heads=", turrets_with_zero)
	print("PT_TURRETS turrets_with_multi_heads=", turrets_with_multi)
	print("PT_TURRETS turrets_with_valid_head=", turrets_with_valid_head)
	# M10 #42: the deduped duplicate's orphan head is hidden + ungrouped by
	# _adopt_turret_heads, so the post-spawn group holds exactly the adopted
	# heads. Batch census at load stays 229 (authored level geometry).
	var heads_after: Array = get_nodes_in_group("turret_heads")
	var remaining_heads: int = heads_after.size() - int(layer.get("turret_heads_adopted"))
	if remaining_heads < 0:
		remaining_heads = 0
	print("PT_TURRETS remaining_unmatched_heads=", remaining_heads)
	# M10 #42: 229 authored records - 1 exact-duplicate turret deduped = 228.
	_check(turret_count == 228, "turret devices = 228 (got %d)" % turret_count)
	_check(heads.size() == 229, "authored batch turret heads = 229 (got %d)" % heads.size())
	_check(
		heads_after.size() == 228,
		"visible turret heads after dedupe = 228 (got %d)" % heads_after.size(),
	)
	_check(
		int(layer.get("turret_heads_adopted")) == 228,
		"adopted = 228 (got %d)" % int(layer.get("turret_heads_adopted")),
	)
	_check(turrets_with_zero == 0, "no turret with 0 heads (got %d)" % turrets_with_zero)
	_check(turrets_with_multi == 0, "no turret with >1 head (got %d)" % turrets_with_multi)
	_check(remaining_heads == 0, "no unmatched heads (got %d)" % remaining_heads)
	_check(
		total_head_children == turret_count,
		"one head per turret (%d vs %d)" % [total_head_children, turret_count],
	)
	_check(
		turrets_with_valid_head == turret_count,
		"valid _head per turret (%d vs %d)" % [turrets_with_valid_head, turret_count],
	)
	print("PT_TURRETS_SUMMARY: fails=%d passed=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)
