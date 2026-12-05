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
##                HealthMax; InteractDuration 1.0 s is the real extracted
##                BP_Health_Pickup value; the hold-to-use timing itself is
##                instant here like the other pickups)

enum Kind { THROWABLE, AMMO, HEALTH }

const LevelLoaderScript := preload("res://src/core/level_loader.gd")

## Distance at which pickup meshes are culled (matches TINY_PROP policy).
const VISIBILITY_RANGE_END_M: float = 45.0

## Documented approximation: cooked graphs carry no refill amounts, so ammo
## restores every tool charge key to its extracted/initial max (see
## thief_character.gd SLITHERSAP_CHARGES/SMOKE_CHARGES and the infinite
## fairy display value). Bottles are excluded: bottles are map pickups
## granting +1 each (THROWABLE path), and the authored throwable slot
## carries MaxAmmo 1 (BP_Tool_Throwable_Distraction_Base.json) while the
## cooked ammo-refill graph serializes no bottle amount — so the cache
## grants one bottle per interact (#116), never an invented stockpile.
const AMMO_REFILL_MAX: Dictionary = {
	"slithersap": 4,
	"smoke_bomb": 1,
	"pickpocket_fairy": 999,
	"grapple": 4,
}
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
func setup(p_kind: int, p_mesh_path: String) -> void:
	kind = p_kind
	mesh_res_path = p_mesh_path
	carryable = (p_kind == Kind.THROWABLE)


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
func get_interact_prompt() -> String:
	match kind:
		Kind.THROWABLE:
			return InputGlyphs.prompt("interact", "Take Bottle")
		Kind.AMMO:
			return InputGlyphs.prompt("interact", "Refill Tools")
		Kind.HEALTH:
			return InputGlyphs.prompt("interact", "Use Health Pack")
	return InputGlyphs.prompt("interact", "Take")


## Interaction LOS point (W2): grounded pickups can have their origin inside
## the prop; +0.4 m is the readable top of a bottle/toolbox/health pack.
func get_interact_point() -> Vector3:
	return global_position + Vector3.UP * 0.4


## Applies the kind effect to the interacting actor. Single-use: the node
## frees itself after a successful pickup.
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
			for key in AMMO_REFILL_MAX.keys():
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


func set_highlighted(on: bool) -> void:
	var vis := get_node_or_null("Visual") as Node3D
	if vis == null:
		return
	XrayOverlay.set_xray_highlight(vis, on, "loot")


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
