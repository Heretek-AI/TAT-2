extends Node
## Sprint Wave-3 W2 (audit 03 cluster 5): the Den prop spawns extracted
## from mission_controller.gd so build ORDER has one owner.
##
## Owns: the four authored major deco pedestals
## (BP_TestDecoArea_Interactable_C_0..3 actor anchors exported by
## level_loader), the gramophone Area (anchored to the authored
## phonograph root, independent of the deco anchor), and the two
## candelabra toggle Areas + wall-light toggle Area (authored
## BP_ToggleableLight fixtures that were spawned-but-never-interactable).
##
## The rest of the Den hub (fills, vista, ponder, map tokens, wardrobe,
## ledger, telescope, desk lamp) stays in mission_controller.gd for now;
## this extraction is the seam audit 03 asked for, not a full hub move.
## Deco display content: the authored manager (BP_ThievesDenLootDecoMgr)
## picks from saved inventory; the port pedestals keep the saved
## active_decoration cycle as a labelled EXPANSION stand-in (see
## den_decoration_pedestal.gd) -- the anchor/placement is authored.

const DenDecorationPedestalScript := preload(
	"res://src/missions/den_interactables/den_decoration_pedestal.gd"
)
const DenGramophoneAreaScript := preload(
	"res://src/missions/den_interactables/den_gramophone_area.gd"
)
const DenCandelabraAreaScript := preload(
	"res://src/missions/den_interactables/den_candelabra_area.gd"
)
const DenWallLightAreaScript := preload(
	"res://src/missions/den_interactables/den_wall_light_area.gd"
)
## Authored candelabra fixtures (ThievesDen_Geo actors, verified):
## BP_CandelabraTableA_C_0 (-1.4223, 40.8873, 267.4396) and _C_1
## (6.0089, 40.7135, 275.3125). Authored spot at the fixture top; the
## toggle swaps NS_Candelabras_Flame / _Flame_Out via the level culler.
const CANDELABRA_FIXTURES: Array = [
	{ "name": "BP_CandelabraTableA_C_0", "pos": Vector3(-1.4223, 40.8873, 267.4396) },
	{ "name": "BP_CandelabraTableA_C_1", "pos": Vector3(6.0089, 40.7135, 275.3125) },
]
## Authored wall light (ThievesDen_Geo BP_ToggleableWallLightA3_C_0 at
## (-4.6979, 42.665, 274.1127); spot (-4.4817, 42.533, 273.9814), intensity
## 2.0 / radius 3.62 / cone 71.17 per audit 03 dump read).
const WALL_LIGHT_POS := Vector3(-4.6979, 42.665, 274.1127)
const WALL_LIGHT_SPOT_POS := Vector3(-4.4817, 42.533, 273.9814)

var stats: Dictionary = {
	"deco_pedestals": 0,
	"gramophone": 0,
	"candelabras": 0,
	"wall_light": 0,
}


## Steam: BP_TestDecoArea_Interactable_C + BP_ThievesDenLootDecoMgr
## (extracted/json/Gameplay/ThievesDen/BP_TestDecoArea_Interactable.json;
## extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json)
static func spawn_den_props(host: Node3D, anchor: Vector3, ue_level_data: Dictionary = {}) -> Node:
	var script := load("res://src/missions/thieves_den_hub.gd") as GDScript
	if script == null:
		return null
	var hub: Node = script.new()
	hub.name = "ThievesDenHub"
	host.add_child(hub)
	hub.call("_spawn_deco_pedestals", host, anchor, ue_level_data)
	hub.call("_spawn_gramophone", host, anchor, ue_level_data)
	hub.call("_spawn_candelabras", host)
	hub.call("_spawn_wall_light", host)
	return hub


## Port-only: _spawn_deco_pedestals() port node construction glue; shipped spawn is UE/BP data
func _spawn_deco_pedestals(host: Node3D, anchor: Vector3, ue_level_data: Dictionary) -> void:
	var floor_y: float = anchor.y
	var deco_arr: Array = ue_level_data.get("deco_positions", []) as Array
	if deco_arr.is_empty():
		# Fail-closed behind a loud count (audit 03 row 1): the authored
		# actors export must yield 4 major areas. The invented anchor
		# offset stays ONLY as this counted fallback.
		push_error(
			(
				"[thieves_den_hub] deco_positions EMPTY (expected 4 authored "
				+ "BP_TestDecoArea_Interactable_C anchors); using counted "
				+ "anchor-offset fallback"
			),
		)
		_spawn_pedestal(host, Vector3(anchor.x - 1.8, floor_y, anchor.z + 1.4), 0)
		stats["deco_pedestals"] = 1
		return
	if deco_arr.size() != 4:
		# C3-5: fail-closed refusal (mirror the empty case above). A
		# count other than the 4 authored major areas spawns ZERO
		# pedestals; a 5th would be unsavable (save defaults cover only
		# active_decoration_0..3) and a short export is a producer bug.
		push_error(
			"[thieves_den_hub] deco_positions count=%d REFUSED (authored major areas = 4); spawning 0 pedestals" % deco_arr.size()
		)
		set_meta("deco_refused_count", int(get_meta("deco_refused_count", 0)) + 1)
		stats["deco_pedestals"] = 0
		return
	for i: int in range(deco_arr.size()):
		var authored_deco: Vector3 = deco_arr[i] as Vector3
		# Authored actor root AND DecoPosition arrow share the CDO relative
		# transform (empty in the dump), so the actor root IS the authored
		# placement -- no floor snap, no inventive offset. The visual sits
		# at the authored root (trunk top), not snapped to floor_y.
		_spawn_pedestal(host, authored_deco, i)
	stats["deco_pedestals"] = deco_arr.size()


## Port-only: _spawn_pedestal() port node construction glue; shipped spawn is UE/BP data
func _spawn_pedestal(host: Node3D, pos: Vector3, idx: int) -> void:
	var deco_area := Area3D.new()
	deco_area.name = "DenDecorationPedestal" if idx == 0 else "DenDecorationPedestal_%d" % idx
	deco_area.position = pos
	deco_area.add_to_group("interactables")
	deco_area.set_meta("interaction_point", pos + Vector3.UP * 1.0)
	deco_area.set_meta("deco_index", idx)
	var dcol := CollisionShape3D.new()
	var dsph := SphereShape3D.new()
	dsph.radius = 1.4
	dcol.shape = dsph
	deco_area.add_child(dcol)
	var deco_visual: Node3D = Node3D.new()
	deco_visual.name = "DecorationVisual"
	deco_area.add_child(deco_visual)
	deco_area.set_script(DenDecorationPedestalScript)
	var ll_v: Variant = host.get("level_loader")
	if ll_v != null:
		deco_area.set("level_loader", ll_v)
	host.add_child(deco_area)


## Port-only: _spawn_gramophone() port node construction glue; shipped spawn is UE/BP data
func _spawn_gramophone(host: Node3D, anchor: Vector3, ue_level_data: Dictionary) -> void:
	# Sprint Wave-3 W2 (audit 03 P3): anchor the gramophone Area directly
	# to the authored phonograph root (phonograph_positions[0]), independent
	# of the deco anchor (the old gram_offset = ph - deco coupling absorbed
	# the deco error and moved when row 1 was fixed).
	var gram_pos := Vector3(anchor.x - 2.35, anchor.y, anchor.z + 1.4)
	var ph_arr: Array = ue_level_data.get("phonograph_positions", []) as Array
	# 03-14/L1-F12: empty export must fail loudly (deco pattern), counted,
	# never stats=1 on the invented fallback.
	var authored: bool = not ph_arr.is_empty()
	if authored:
		gram_pos = ph_arr[0] as Vector3
	else:
		push_error(
			(
				"[thieves_den_hub] phonograph_positions EMPTY (expected authored "
				+ "BP_Phonograph_C anchor); using counted anchor-offset fallback"
			),
		)
		stats["gramophone_fallbacks"] = int(stats.get("gramophone_fallbacks", 0)) + 1
	var gram_area := Area3D.new()
	gram_area.name = "DenGramophoneArea"
	gram_area.position = gram_pos
	gram_area.add_to_group("interactables")
	gram_area.set_meta("interaction_point", gram_pos + Vector3(0.0, 0.8, 0.0))
	var gcol := CollisionShape3D.new()
	var gsph := SphereShape3D.new()
	gsph.radius = 1.3
	gcol.shape = gsph
	gram_area.add_child(gcol)
	gram_area.set_script(DenGramophoneAreaScript)
	host.add_child(gram_area)
	stats["gramophone"] = 1 if authored else 0


## Port-only: _spawn_candelabras() port node construction glue; shipped spawn is UE/BP data
func _spawn_candelabras(host: Node3D) -> void:
	for i: int in range(CANDELABRA_FIXTURES.size()):
		var rec: Dictionary = CANDELABRA_FIXTURES[i] as Dictionary
		var area := Area3D.new()
		area.name = "DenCandelabraArea_%d" % i
		area.position = rec.get("pos", Vector3.ZERO) as Vector3
		area.add_to_group("interactables")
		(
			area
			.set_meta(
				"interaction_point",
				(rec.get("pos", Vector3.ZERO) as Vector3) + Vector3(0.0, 0.6, 0.0),
			)
		)
		area.set_meta("fixture_name", str(rec.get("name", "")))
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 1.2
		col.shape = sph
		area.add_child(col)
		area.set_script(DenCandelabraAreaScript)
		area.set("mission_ctrl", host)
		host.add_child(area)
	stats["candelabras"] = CANDELABRA_FIXTURES.size()


## Port-only: _spawn_wall_light() port node construction glue; shipped spawn is UE/BP data
func _spawn_wall_light(host: Node3D) -> void:
	var area := Area3D.new()
	area.name = "DenWallLightArea"
	area.position = WALL_LIGHT_SPOT_POS
	area.add_to_group("interactables")
	area.set_meta("interaction_point", WALL_LIGHT_POS + Vector3(0.0, 0.3, 0.0))
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.2
	col.shape = sph
	area.add_child(col)
	area.set_script(DenWallLightAreaScript)
	area.set("mission_ctrl", host)
	host.add_child(area)
	stats["wall_light"] = 1
