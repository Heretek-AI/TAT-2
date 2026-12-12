extends Area3D

## Thieves Den trunk decoration pedestal (Sprint Wave-3 W2, audit 03).
##
## Authored contract (BP_TestDecoArea_Interactable + BP_ThievesDenLootDecoMgr):
##   * 4 MajorLoot areas + 13 MinorLootPlace areas feed a saved-loot
##     display wall (KF005/KF006 show hippo + crystal + gem + egg
##     simultaneously on trunk tops); the manager picks via
##     Get Next Available Loot Index / Request Next Major Loot Actor Class.
##   * The authored DecoPosition ArrowComponent shares the actor-root
##     relative transform (empty in the dump), so the visual sits at the
##     authored actor root -- trunk top, NOT snapped to floor_y.
##
## EXPANSION stand-in (labelled, audit 03 P1 row 3): the port cycles a
## fixed 3-item saved tableau (faberge_egg / owl_statue / emerald, all
## authored meshes) instead of driving displays from the saved loot
## inventory via the manager contract. That inventory-driven path needs
## the full Major/MinorLootPlace spawn wiring; until then the cycle is
## the documented stand-in, persisted per-pedestal as
## active_decoration_<deco_index> (03-04/L1-F08: KF005/KF006 show
## independent displays simultaneously; legacy active_decoration kept
## as migration source + route_driver mirror). The visual
## resolves ONLY through the loader (DB miss = counted miss + no visual,
## never a silent GLB fallback bypassing the material join).
const DECORATIONS: Array[String] = ["faberge_egg", "owl_statue", "emerald"]
const DECO_UE_MESHES: Dictionary = {
	"faberge_egg": "/Game/Art/Gameplay/Loot/LootMajor/FabergeEgg/SM_FabergeEggA",
	"owl_statue": "/Game/Art/Gameplay/Loot/LootMajor/FigurineOwl/SM_StatueOwlA",
	"emerald": "/Game/Art/Gameplay/Loot/LootMajor/HugeJewel/SM_HugeJewel",
}

var level_loader: Node = null
var active_idx: int = 0
var deco_index: int = 0
var loader_miss_count: int = 0


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	# 03-04/L1-F08: independent per-pedestal key; hub stamps deco_index
	# meta before add_child, so _ready can resolve it.
	deco_index = int(get_meta("deco_index", 0))
	var saved: String = str(SaveSystem.data.get(_save_key(), ""))
	if saved == "":
		# One-time migration: seed from legacy shared key (preserves the
		# player's current display identically on all pedestals).
		saved = str(SaveSystem.data.get("active_decoration", "faberge_egg"))
		SaveSystem.data[_save_key()] = saved
	var found: int = DECORATIONS.find(saved)
	if found >= 0:
		active_idx = found
	else:
		loader_miss_count += 1
		push_warning(
			"[den_decoration_pedestal] unknown saved decoration %s idx=%d (miss count=%d); defaulting"
			% [saved, deco_index, loader_miss_count]
		)
	_rebuild_visual()


## Port-only: _save_key() port save/state seam (autoload); no shipped counterpart
func _save_key() -> String:
	return "active_decoration_%d" % deco_index


## Steam: BP_TestDecoArea_Interactable_C + BP_ThievesDenLootDecoMgr
## (extracted/json/Gameplay/ThievesDen/BP_TestDecoArea_Interactable.json;
## extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json)
func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Change Decoration").to_upper())


## Steam: BP_TestDecoArea_Interactable_C + BP_ThievesDenLootDecoMgr
## (extracted/json/Gameplay/ThievesDen/BP_TestDecoArea_Interactable.json;
## extracted/json/Gameplay/ThievesDen/BP_ThievesDenLootDecoMgr.json)
func interact(_actor: Node) -> void:
	active_idx = (active_idx + 1) % DECORATIONS.size()
	SaveSystem.data[_save_key()] = DECORATIONS[active_idx]
	# Legacy mirror: migration source + build/qa/route_driver.gd reader.
	SaveSystem.data["active_decoration"] = DECORATIONS[active_idx]
	SaveSystem.write_save()
	# No sibling rebuild: siblings are keyed independently (03-04).
	_rebuild_visual()


## Port-only: _rebuild_visual() Godot node construction glue; shipped actors are UE/BP built
func _rebuild_visual() -> void:
	var vis: Node3D = get_node_or_null("DecorationVisual") as Node3D
	if vis == null:
		return
	for c in vis.get_children():
		c.queue_free()
	var key: String = DECORATIONS[active_idx]
	var ue_mesh: String = str(DECO_UE_MESHES.get(key, ""))
	if ue_mesh == "" or level_loader == null or not level_loader.has_method("_get_mesh_and_shape"):
		loader_miss_count += 1
		push_warning("[den_decoration_pedestal] no loader for %s (miss count=%d); visual skipped" % [key, loader_miss_count])
		return
	var info: Dictionary = level_loader.call("_get_mesh_and_shape", ue_mesh)
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh == null:
		# Sprint Wave-3 W2 (audit 03 P3): DB miss is counted + loud, never a
		# silent GLB fallback that loses authored materials.
		loader_miss_count += 1
		push_warning("[den_decoration_pedestal] loader DB miss for %s (miss count=%d); visual skipped" % [ue_mesh, loader_miss_count])
		return
	var mi := MeshInstance3D.new()
	mi.name = "DecoMesh"
	mi.mesh = mesh
	mi.scale = Vector3(0.35, 0.35, 0.35)
	# Sprint Wave-3 W5 (live playthrough, measured AABBs): the three display
	# meshes have MIXED pivot conventions — faberge_egg is origin-centered
	# (AABB min.y=-0.155), owl_statue/emerald are base-pivot (min.y~0).
	# Sitting the bare mesh at the root floats the egg ~0.05 m at pedestal
	# scale. Compensate generically: lift by -min.y*scale so the AABB base
	# rests on the authored root (no-op for base-pivot meshes).
	var aabb: AABB = mesh.get_aabb()
	mi.position.y = -aabb.position.y * mi.scale.y
	# Authored placement: at the authored actor root (DecorationVisual sits
	# at the Area origin = authored root; the old floor-Y snap in the hub
	# put the visual inside the trunk geometry -- fixed in the hub).
	vis.add_child(mi)
