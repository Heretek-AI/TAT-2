extends Area3D
## Thieves Den trunk decoration pedestal -> cycles the saved tableau and
## persists it through SaveSystem. Checked in (issue #4 / Phase 17 task 17.1):
## was a per-load dynamic GDScript source string.
const DECORATIONS: Array[String] = ["faberge_egg", "owl_statue", "emerald"]
const DECO_UE_MESHES: Dictionary = {
	"faberge_egg": "/Game/Art/Gameplay/Loot/LootMajor/FabergeEgg/SM_FabergeEggA",
	"owl_statue": "/Game/Art/Gameplay/Loot/LootMajor/FigurineOwl/SM_StatueOwlA",
	"emerald": "/Game/Art/Gameplay/Loot/LootMajor/HugeJewel/SM_HugeJewel",
}
var level_loader: Node = null
var active_idx: int = 0


func _ready() -> void:
	var saved: String = str(SaveSystem.data.get("active_decoration", "faberge_egg"))
	var found: int = DECORATIONS.find(saved)
	if found >= 0:
		active_idx = found
	_rebuild_visual()


func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Change Decoration").to_upper())


func interact(_actor: Node) -> void:
	active_idx = (active_idx + 1) % DECORATIONS.size()
	SaveSystem.data["active_decoration"] = DECORATIONS[active_idx]
	SaveSystem.write_save()
	_rebuild_visual()


func _rebuild_visual() -> void:
	var vis: Node3D = get_node_or_null("DecorationVisual") as Node3D
	if vis == null:
		return
	for c in vis.get_children():
		c.queue_free()
	var key: String = DECORATIONS[active_idx]
	var ue_mesh: String = str(DECO_UE_MESHES.get(key, ""))
	if ue_mesh != "" and level_loader != null and level_loader.has_method("_get_mesh_and_shape"):
		var info: Dictionary = level_loader.call("_get_mesh_and_shape", ue_mesh)
		var mesh: Mesh = info.get("mesh") as Mesh
		if mesh != null:
			var mi := MeshInstance3D.new()
			mi.name = "DecoMesh"
			mi.mesh = mesh
			mi.scale = Vector3(0.35, 0.35, 0.35)
			vis.add_child(mi)
			return
	var glb_path: String = "res://assets/ue/Content/" + ue_mesh.trim_prefix("/Game/") + ".glb"
	if ue_mesh != "" and ResourceLoader.exists(glb_path):
		var p: PackedScene = load(glb_path) as PackedScene
		if p != null:
			var inst: Node3D = p.instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3(0.35, 0.35, 0.35)
				vis.add_child(inst)
