extends Area3D
## Map pickup spawned from BP_MissionSpawner_* markers (throwable bottles,
## ammo/tool refills, health packs). Real mesh from spawners.json, Area3D
## trigger only — no StaticBody3D is created for pickups.
##
## Interaction effects (H-H25 authored values where the UE rows cite a source;
## approximations only where no authored amount exists):
##   throwable -> +1 bottle charge on the player ("bottle" charges key)
##   ammo      -> refill every tool charge key to its documented max, plus
##                +1 bottle (the authored per-pickup rate; #116)
##   health    -> restore 0.33 x max HP (authored GE_HealthPickup 0.33 x
##                HealthMax; 1.0 s hold via get_interact_hold_seconds(),
##                authored BP_Health_Pickup InteractDuration 1.0, 07-73)

enum Kind {
	THROWABLE,
	AMMO,
	HEALTH,
}

const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
## Distance at which pickup meshes are culled (matches TINY_PROP policy).
const VISIBILITY_RANGE_END_M: float = 45.0
## STILL_UNVERIFIED (07-74): cooked graphs carry no refill amounts
## (BP_AmmoRefill_Pickup amounts unserialized). Closer EXECUTED (W-2):
## TatDump BP_AmmoRefill_Pickup bytecode serializes no amounts (ubergraph
## is jump scaffolding only). Named closer: TatDump/native refill graph
## via the BP_AmmoRefill amount source. So ammo restores every tool
## charge key to its authored maximum (thief_character.gd SLITHERSAP_CHARGES
## :614 = 4, SMOKE_CHARGES :617 = 1, GRAPPLE_MAX_CHARGES :183 = 4).
## "pickpocket_fairy" is NOT a charge: thief PICKPOCKET_INFINITE_DISPLAY
## (:621) = 999 is a display sentinel that is never consumed, so the refill
## loop skips it (it was previously written as a real 999 charge).
## Bottles are excluded: bottles are map pickups granting +1 each
## (THROWABLE path), and the authored throwable slot carries MaxAmmo 1
## (BP_Tool_Throwable_Distraction_Base.json) while the cooked ammo-refill
## graph serializes no bottle amount — so the cache grants one bottle per
## interact (#116), never an invented stockpile. The bottle has no authored
## charge maximum in the thief (init 0), so no bottle cap is invented here.
const AMMO_REFILL_MAX: Dictionary = {
	"slithersap": 4,
	"smoke_bomb": 1,
	"grapple": 4,
}
## Authored tool maxima for the full-refusal check (thief consts above).
const AMMO_FULL_SLITHERSAP: int = 4
const AMMO_FULL_SMOKE: int = 1
const AMMO_FULL_GRAPPLE: int = 4
## Authored per-pickup bottle rate applied by the ammo cache (#116): one
## bottle per interact, matching the THROWABLE +1 grant.
const AMMO_BOTTLE_GRANT: int = 1

var kind: int = Kind.THROWABLE
var mesh_res_path: String = ""
var collected: bool = false
## Lane C3 (issue #338, KF091): physical carry flag. THROWABLE pickups are
## carried props by default (setup() sets this); AMMO/HEALTH caches never are.
## A carryable pickup attaches to an actor with pickup_prop(); every other
## case (not carryable, or an actor without the method, e.g. suite 48's
## P1MockActor) keeps the +1 bottle fallback below byte-identical.
var carryable: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("interactables")
	add_to_group("spawner_pickup")
	add_to_group("thief_vision_highlight")
	add_to_group("xray_target")
	set_meta("collected", false)
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = true
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	# Ammo trigger radius is the real extracted InteractionSphereTrigger
	# value (35 cm); bottles/health use the same reach for consistency.
	sph.radius = 0.35
	col.shape = sph
	add_child(col)
	var visual := Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_attach_mesh(visual)


## Port-only: kind_name() port glue - no shipped UFunction counterpart verified; behaviour anchor in
## file header
static func kind_name(k: int) -> String:
	match k:
		Kind.THROWABLE:
			return "throwable"
		Kind.AMMO:
			return "ammo"
		Kind.HEALTH:
			return "health"
	return "unknown"


## Must be called before add_child (visuals are built in _ready).
## Steam: BP_MissionSpawner_* markers
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Throwable.json) / BP_Health_Pickup_C
## (extracted/json/Gameplay/Interactables/Pickups/BP_Health_Pickup.json)
func setup(p_kind: int, p_mesh_path: String) -> void:
	kind = p_kind
	mesh_res_path = p_mesh_path
	carryable = (p_kind == Kind.THROWABLE)


## Port-only: _attach_mesh() port indexed-access helper; no shipped counterpart
func _attach_mesh(visual: Node3D) -> void:
	var added: bool = false
	if mesh_res_path != "" and ResourceLoader.exists(mesh_res_path):
		var packed := ResourceLoader.load(mesh_res_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				visual.add_child(inst)
				# C2-01: authored slots, not the white glTF default.
				LevelLoaderScript.bind_prop_scene_materials(inst, mesh_res_path)
				added = true
	if added:
		for mi in visual.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = VISIBILITY_RANGE_END_M
			m.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	else:
		# Fallback only when the extracted mesh file is missing; never a
		# substitute for a resolvable mesh.
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.3, 0.3, 0.3)
		var mat := StandardMaterial3D.new()
		match kind:
			Kind.HEALTH:
				mat.albedo_color = Color(0.9, 0.25, 0.25)
			Kind.AMMO:
				mat.albedo_color = Color(0.75, 0.6, 0.2)
			_:
				mat.albedo_color = Color(0.3, 0.7, 0.3)
		box.material = mat
		mi.mesh = box
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = VISIBILITY_RANGE_END_M
		visual.add_child(mi)


## Wave 4 H-H16: device-aware prompts. The keycap follows the bound
## `interact` action (KBM [F], pad [X]); the verbs are unchanged port copy
## (no authored Take-Bottle/Use-Health-Pack rows exist).
## Port-only: interact-protocol seam (get_interact_prompt) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_prompt() -> String:
	match kind:
		Kind.THROWABLE:
			return InputGlyphs.prompt("interact", "Take Bottle")
		Kind.AMMO:
			return InputGlyphs.prompt("interact", "Refill Tools")
		Kind.HEALTH:
			return InputGlyphs.prompt("interact", "Use Health Pack")
	return InputGlyphs.prompt("interact", "Take")


## 07-73: authored BP_Health_Pickup InteractDuration = 1.0 s hold. The
## thief's generic hold dispatch (thief_character.gd get_hold_interactable
## :3974-3981) qualifies any nearest interactable with this method returning
## > 0.05 s, and the press path (:1548-1556) then fires interact() on release
## after the held seconds (:1561-1573). 0.0 keeps AMMO/THROWABLE tap-instant:
## get_hold_interactable returns null and the press falls through to the
## instant _try_interact() (:1557-1559).
## Port-only: interact-protocol seam (get_interact_hold_seconds) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_hold_seconds() -> float:
	return 1.0 if kind == Kind.HEALTH else 0.0


## CR457 Minor: the thief's hold dispatch reads this duck-typed predicate so
## the authored 1.0 s health hold is enforced even when a takedown secondary
## prompt is also offered (the secondary deferral must not bypass it).
## Steam: BP_MissionSpawner_* markers
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Throwable.json) / BP_Health_Pickup_C
## (extracted/json/Gameplay/Interactables/Pickups/BP_Health_Pickup.json)
func is_health_pickup() -> bool:
	return kind == Kind.HEALTH


## Interaction LOS point (W2): grounded pickups can have their origin inside
## the prop; +0.4 m is the readable top of a bottle/toolbox/health pack.
## Port-only: interact-protocol seam (get_interact_point) - Godot port contract, no shipped
## UFunction counterpart
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 0.4


## Applies the kind effect to the interacting actor. Single-use: the node
## frees itself after a successful pickup.
## Steam: BP_MissionSpawner_* markers
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Throwable.json) / BP_Health_Pickup_C
## (extracted/json/Gameplay/Interactables/Pickups/BP_Health_Pickup.json)
func interact(actor: Node) -> void:
	if collected or actor == null:
		return
	match kind:
		Kind.THROWABLE:
			# Lane C3 carry path: hands that can carry take the prop; hands
			# that cannot (or a full carrier refusing) keep the +1 grant.
			if carryable and actor != null and actor.has_method("pickup_prop"):
				if bool(actor.call("pickup_prop", self)):
					return
			var ch: Variant = actor.get("charges")
			if ch is Dictionary:
				(ch as Dictionary)["bottle"] = int((ch as Dictionary).get("bottle", 0)) + 1
			else:
				return
		Kind.AMMO:
			var ch2: Variant = actor.get("charges")
			if not (ch2 is Dictionary):
				return
			# 07-74 full-refusal: every authored tool charge already at its
			# maximum -> refuse WITHOUT consuming/freeing the pickup and
			# toast the authored ST_Interactables.ErrorAmmoFull row
			# ("Ammo Full"; template sibling ErrorToolAmmoFull "{Tool} Ammo
			# Full" exists but the all-tools-full case is the generic row).
			var ch2d: Dictionary = ch2 as Dictionary
			if int(ch2d.get("slithersap", 0)) >= AMMO_FULL_SLITHERSAP \
					and int(ch2d.get("smoke_bomb", 0)) >= AMMO_FULL_SMOKE \
					and int(ch2d.get("grapple", 0)) >= AMMO_FULL_GRAPPLE:
				_show_ammo_full_toast(actor)
				return
			for key in AMMO_REFILL_MAX.keys():
				# Defense in depth: the fairy sentinel is never a refill.
				if str(key) == "pickpocket_fairy":
					continue
				(ch2 as Dictionary)[key] = int(AMMO_REFILL_MAX[key])
			# #116: bottles grant the authored +1 per-pickup rate (same as
			# the THROWABLE path), never an invented stockpile refill.
			(ch2 as Dictionary)["bottle"] = int((ch2 as Dictionary).get("bottle", 0)) + AMMO_BOTTLE_GRANT
			if actor.has_signal("tool_used"):
				actor.emit_signal("tool_used", "ammo_refill", -1)
		Kind.HEALTH:
			if actor.get("health") == null or actor.get("max_health") == null:
				return
			# H-H25 authored heal: GE_HealthPickup restores 0.33 x HealthMax,
			# clamped so a near-full pickup never exceeds max.
			var hp_max: float = float(actor.get("max_health"))
			actor.set("health", minf(hp_max, float(actor.get("health")) + 0.33 * hp_max))
			if actor.has_signal("health_changed"):
				actor.emit_signal("health_changed", actor.get("health"), actor.get("max_health"))
	collected = true
	set_meta("collected", true)
	queue_free()


## Minimal HUD finder copied from loot_inventory._find_hud: the mission
## node's `hud` var first, else the "hud" group.
## Port-only: _find_hud() port scene/autoload lookup glue; no shipped counterpart
func _find_hud(actor: Node) -> Node:
	var tree: SceneTree = null
	if actor != null and actor.is_inside_tree():
		tree = actor.get_tree()
	elif is_inside_tree():
		tree = get_tree()
	elif Engine.get_main_loop() is SceneTree:
		tree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var mission: Node = tree.get_first_node_in_group("mission")
	if mission != null:
		var h_v: Variant = mission.get("hud")
		if h_v is Node and is_instance_valid(h_v as Node):
			return h_v as Node
	return tree.get_first_node_in_group("hud")


## Port-only: _show_ammo_full_toast() port toast glue via HUD seam; no shipped counterpart
func _show_ammo_full_toast(actor: Node) -> void:
	var hud: Node = _find_hud(actor)
	if hud == null or not hud.has_method("show_toast"):
		return
	var text: String = UIStringsScript.st_template(
		"ST_Interactables", "ErrorAmmoFull", "Ammo Full", {})
	hud.call("show_toast", text)


## Port-only: interact-protocol seam (set_highlighted) - Godot port contract, no shipped UFunction
## counterpart
func set_highlighted(on: bool) -> void:
	var vis := get_node_or_null("Visual") as Node3D
	if vis == null:
		return
	XrayOverlay.set_xray_highlight(vis, on, "loot")


## Port-only: interact-protocol seam (set_xray_highlight) - Godot port contract, no shipped
## UFunction counterpart
func set_xray_highlight(on: bool, _category: String = "") -> void:
	set_highlighted(on)


func _apply_highlight_recursive(node: Node, on: bool) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if on:
			if mi.get_meta("had_overlay", false) == false:
				mi.set_meta("had_overlay", mi.material_overlay != null)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.3, 0.85, 1.0, 0.35)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.emission_enabled = true
			mat.emission = Color(0.3, 0.85, 1.0)
			mat.emission_energy_multiplier = 1.2
			mi.material_overlay = mat
		else:
			if not mi.get_meta("had_overlay", false):
				mi.material_overlay = null
	for c in node.get_children():
		_apply_highlight_recursive(c, on)
