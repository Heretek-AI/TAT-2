extends Area3D

signal clue_collected(title: String, body: String)

## Interactive Clue / Note / Electrotype item.

const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const ClueReaderScript := preload("res://src/ui/clue_reader_ui.gd")
const _VfxManager := preload("res://src/core/vfx_manager.gd")
## Authored UE pickup sounds (BP_ReadableClueActor_Base CDO): first read plays
## _localInteractSound, re-read plays _localAlreadyReadInteractSound. Fired
## best-effort via the events join (AudioManager.play_ui, A5-15): pinning the
## cue name means even an audio-less headless run leaves the request visible.
const SFX_FIRST_READ: String = "Play_Clues_ReadCluePopUp"
const SFX_ALREADY_READ: String = "Play_Clues_ReadCluePopUp_PreviouslyRead"

## Last requested authored cue (lantern last_sfx_cue pattern): empty until the
## first interact, otherwise the SFX_* above.

@export var clue_title: String = "Contract Clue"
@export var clue_body: String = "Check the guard patrol schedule near the courtyard."
## Authored prompt verb. Authored clues pass "Read" so the prompt is [E] Read;
## the legacy fallback keeps its descriptive prompt when this is empty.
@export var prompt_verb: String = ""
## Authored visual actor class (BP_ReadableClueActor_*_C) and readable type.
@export var authored_class: String = ""
@export var visual_type: String = ""

## Authored fact ids granted on first read (GameData.get_fact).
var fact_ids: Array[String] = []
var fact_params: Dictionary = {}
var fact_source: String = "clue"
var fact_source_item_tag: String = ""
var fact_source_index: int = -1
var collected: bool = false
var last_sfx_cue: String = ""
var visual_root: Node3D
var mesh_inst: MeshInstance3D
var label: Label3D


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("interactables")
	# A5-01: BP_ReadableClueActor_Base authors LootGlint_GEN_VARIABLE =
	# NS_LootGlint (NiagaraComponent, bAutoActivate=false in niagara_params
	# EVENT_GATED); the glint switches on when this clue spawns in the world.
	_VfxManager.request_niagara_system("NS_LootGlint", self, global_position)
	add_to_group("thief_vision_highlight")
	add_to_group("xray_target")

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.6, 0.4, 0.6)
	col.shape = box
	add_child(col)

	visual_root = Node3D.new()
	add_child(visual_root)

	var glb_path: String = "res://assets/ue/Content/Art/Gameplay/Clues/Notes/SM_NoteOpenA.glb"
	match authored_class:
		"BP_ReadableClueActor_Note_C":
			glb_path = "res://assets/ue/Content/Art/Gameplay/Clues/Notes/SM_NoteOpenA.glb"
		"BP_ReadableClueActor_Newspaper_C":
			glb_path = "res://assets/ue/Content/Art/Gameplay/Loot/SM_ClueNewspaper.glb"
		"BP_ReadableClueActor_Journal_C":
			glb_path = "res://assets/ue/Content/Art/Gameplay/Loot/SM_ClueJournal.glb"
	if ResourceLoader.exists(glb_path):
		var packed: PackedScene = ResourceLoader.load(glb_path) as PackedScene
		if packed != null:
			var inst: Node3D = packed.instantiate() as Node3D
			visual_root.add_child(inst)
			# C2-01: rebind the authored slot materials (the GLB itself has no
			# textures and defaults to white).
			LevelLoaderScript.bind_prop_scene_materials(inst, glb_path)
		else:
			_build_parchment_fallback()
	else:
		_build_parchment_fallback()

	label = Label3D.new()
	label.position = Vector3(0.0, 0.6, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = UIStringsScript.loc(clue_title) if clue_title != "" else prompt_verb
	label.font_size = 28
	label.visible = false
	add_child(label)


## Port-only: _build_parchment_fallback() Godot node/visual construction glue; shipped
func _build_parchment_fallback() -> void:
	mesh_inst = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.5, 0.06, 0.35)
	mesh_inst.mesh = bm
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.87, 0.62)
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.9, 1.0)
	mat.emission_energy_multiplier = 0.6
	mesh_inst.material_override = mat
	visual_root.add_child(mesh_inst)


## Steam: BP_ReadableClueActor_Base_C
## (extracted/json/Gameplay/Clues/Readable/BP_ReadableClueActor_Base.json)
func interact(actor: Node) -> void:
	# H-H15: the first read collects (facts once, signal once, noise once);
	# later presses re-open the parchment reader + re-toast the title hint and
	# stay silent otherwise: no fact re-grant, no clue_collected re-emit, no
	# noise. `collected` keeps its loot/XP meaning.
	if collected:
		_play_read_cue(SFX_ALREADY_READ)
		var hud_r: Node = _find_hud()
		if hud_r != null and hud_r.has_method("show_clue_reader"):
			hud_r.call(
				"show_clue_reader",
				clue_title,
				ClueReaderScript.resolve_body(fact_ids, clue_body),
			)
		if hud_r != null and hud_r.has_method("show_clue_toast"):
			hud_r.call(
				"show_clue_toast",
				clue_title,
				ClueReaderScript.resolve_body(fact_ids, clue_body),
			)
		return
	collected = true
	_play_read_cue(SFX_FIRST_READ)
	for fact_id: String in fact_ids:
		GameState.grant_fact(
			fact_id,
			fact_params,
			fact_source,
			fact_source_item_tag,
			fact_source_index,
		)
	clue_collected.emit(clue_title, clue_body)
	# Lane C2 (#336): open the full parchment reader on the authored clues.json
	# text (fact journal_text, falling back to the placed note text).
	var hud_node: Node = _find_hud()
	if hud_node != null and hud_node.has_method("show_clue_reader"):
		hud_node.call(
			"show_clue_reader",
			clue_title,
			ClueReaderScript.resolve_body(fact_ids, clue_body),
		)
	NoiseBus.emit_noise(global_position, 1.5, actor, "clue")
	if label != null:
		label.visible = true
	if visual_root != null:
		var fade_tween: Tween = create_tween()
		fade_tween.tween_property(visual_root, "scale", Vector3(0.85, 0.85, 0.85), 0.25)


## Port-only: interact-protocol seam (get_interact_prompt) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_prompt() -> String:
	return InputGlyphs.prompt(
		"interact",
		UIStringsScript.st_upper("ST_Interactables", "PromptRead", "Read"),
	)


## Interaction LOS point (W2): the note lies flat on its surface; +0.35 m puts
## the LOS target just above the paper instead of inside it.
## Port-only: interact-protocol seam (get_interact_point) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 0.35


## Port-only: interact-protocol seam (set_highlighted) - Godot port contract, no shipped UFunction
## counterpart
func set_highlighted(on: bool) -> void:
	if label != null and not collected:
		label.visible = on
	# C2: authored MI_XrayClue green silhouette, including the mesh (the old
	# path only toggled the label).
	if visual_root != null and not collected:
		XrayOverlay.set_xray_highlight(visual_root, on, "clue")


## Port-only: interact-protocol seam (set_xray_highlight) - Godot port contract, no shipped
## UFunction counterpart
func set_xray_highlight(on: bool, _category: String = "") -> void:
	set_highlighted(on)


## Authored read sounds via the AudioManager events join (play_ui routes a
## "Play_*" name straight to fire_event, A5-15). Best-effort like the lantern
## hook: a missing AudioManager never breaks the read, and the request is
## still recorded in `last_sfx_cue`. The cue may fail headless (no real bank
## clip) without changing the assertion surface.
## Port-only: _play_read_cue() port audio-cue glue; authored cue names cited at call sites
func _play_read_cue(cue: String) -> void:
	last_sfx_cue = cue
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
	if am == null or not am.has_method("play_ui"):
		return
	am.call("play_ui", cue)


## Port-only: _find_hud() port scene/autoload lookup glue; no shipped counterpart
func _find_hud() -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	var mission: Node = tree.get_first_node_in_group("mission")
	if mission != null:
		var h_v: Variant = mission.get("hud")
		if h_v is Node and is_instance_valid(h_v as Node):
			return h_v as Node
	var h_group: Node = tree.get_first_node_in_group("hud")
	if h_group != null and is_instance_valid(h_group):
		return h_group
	return null
