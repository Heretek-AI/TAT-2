extends Node3D
## Authored one-way door ward / green arcane lock (BP_OneWayBarrier_C).
##
## The shipped `BP_OneWayBarrier` (extracted/json/Gameplay/Interactables/Doors/
## BP_OneWayBarrier.json) is a `Plane` mesh with `MI_DoorWard_OneSided_Green`
## on its inside face, a second (purple) plane on the outside face, and a
## BlockerBox. It is *not* a level actor: Kismet spawns it when the foyer
## beam trip fires, which is why no `BP_OneWayBarrier` placement exists in
## `game/data/generated/levels/**`.
##
## Authored values carried here:
##   * plane  — /Engine/BasicShapes/Plane, relative scale (2.6, 3.4, 1.0),
##              relative location Z = 168 cm, yaw 90 / roll 90.
##   * colour — MI_DoorWard_OneSided_Green tint, dump Hex 66FF00 = (0.1334,
##              1.0, 0.0, 1.0): 0x66 = 102/255 = 0.40 sRGB decodes to ~0.133
##              linear, so the tuple is UE-linear (H-M01), not sRGB 0-1.
##   * mask   — T_DoorWard_Mask.png (arch) is NOT bound: the shipped PNG is
##              2048 x 2048 (measured from the file header) and a new
##              reference trips the fail-closed texture-cap gate, so no .gd or
##              .gdshader in the repo may reference it; the shader uses a soft
##              rectangular frame. The glyph (T_DoorWard_Glyph_Hand.png) and
##              lines (T_DoorWard_Lines.png; opaque black/white so luminance is
##              the mask) are bound.
##   * blocker — BoxExtent (4, 128, 168) cm half-extents = full UE
##     (0.08, 2.56, 3.36) m; Godot keeps X and swaps Y/Z, so the runtime box
##     is (0.08, 3.36, 2.56) m, thin on local X.
## Placement on the `Basement Stairs` doorway is APPROX_PLACEMENT: the Kismet
## spawn transform is not in the dump. The port anchors it on the measured
## east-wall door cluster (the authored `SM_InteriorSign_WealthyA` plaque at
## x 30.72 / z -45.79, `SM_FixtureWallC` sconce and `SM_LightSwitch_Main`), just
## south of the 4 m ward archway, facing west. The exact authored spawn point is
## HARD_LIMIT (HL-3, Kismet).
##
## Behaviour contract:
##   * starts hidden and non-solid; `activate_from()` seals it (the beam's
##     existing action-target call),
##   * `shatter()` opens it, emits `shattered`, plays the authored
##     `Play_Obj_WardZone_Ended` cue (`ward_end`),
##   * contact shatter: the player pressing into the active barrier for
##     IMPACT_DWELL_SECONDS breaks it. The shipped trigger is Kismet and not
##     recoverable, so the dwell is a STILL_UNVERIFIED, labelled HL-3.

signal sealed(source: Node)
signal shattered(source: Node)

const VINE_SHADER: Shader = preload("res://src/core/tat_vine_lock.gdshader")
const GLYPH_TEX: String = "res://assets/ue/Raw/Art/Effects/DoorWard/T_DoorWard_Glyph_Hand.png"
const LINES_TEX: String = "res://assets/ue/Raw/Art/Effects/DoorWard/T_DoorWard_Lines.png"
## Authored BP_OneWayBarrier values (UE cm -> m).
const PLANE_WIDTH_M: float = 2.6
const PLANE_HEIGHT_M: float = 3.4
const PLANE_CENTRE_Y_M: float = 1.68
## Authored BlockerBox BoxExtent (4, 128, 168) cm half-extents -> full UE
## (0.08, 2.56, 3.36) m. Godot keeps X and swaps Y/Z (ward_zone.gd ZoneSize
## convention), so the runtime box is (0.08, 3.36, 2.56) m, thin on local X.
## The veil lies in the local ZY plane (a 90 deg yaw from QuadMesh's native
## XY): width along Z, height along Y, normal = local X (thin axis).
const BLOCKER_SIZE_M: Vector3 = Vector3(0.08, 3.36, 2.56)
const BLOCKER_CENTRE_Y_M: float = 1.68
## Authored MI_DoorWard_OneSided_Green Color vector, dump Hex 66FF00: the
## (0.1334, 1.0, 0.0) tuple is UE-linear (0.40 sRGB -> ~0.133 linear, H-M01).
const VINE_COLOR: Color = Color(0.1334, 1.0, 0.0, 1.0)
## STILL_UNVERIFIED (HL-3): contact dwell for the unrecoverable Kismet shatter.
const IMPACT_DWELL_SECONDS: float = 0.35
const WARD_BLOCKER_LAYER: int = 16
const PLAYER_LAYER: int = 2
## Lane C1 (#337, KF085): 3D thorny emerald vine meshes riding alongside
## _visual (sibling _vine_3d_root, never inside it — the QuadMesh pins above
## stay byte-exact for probe_p1_ward). Visibility toggles with active.
const VINE_3D_COLOR := Color(0.18, 0.72, 0.26)
const VINE_3D_EMISSION := Color(0.15, 0.85, 0.30)

var active: bool = false
var impact_seconds: float = 0.0
var player: Node3D = null
var device_id: String = ""
var trigger_source: Node = null
var _visual: MeshInstance3D = null
var _blocker: StaticBody3D = null
var _material: ShaderMaterial = null
var _built: bool = false
var _vine_3d_root: Node3D = null


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("vine_lock")
	_build()


## The vine lock is mission-owned (not a device-layer record), so it runs its
## own contact tick while sealed. No per-frame work when hidden/inactive.
## Port-only: _physics_process() Godot _physics_process glue; shipped tick is a UE actor tick
func _physics_process(delta: float) -> void:
	if active:
		tick(delta)


## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func configure(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation.y = yaw
	_build()


func _build() -> void:
	if _built:
		return
	_built = true
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(PLANE_WIDTH_M, PLANE_HEIGHT_M)
	_material = ShaderMaterial.new()
	_material.shader = VINE_SHADER
	_material.set_shader_parameter("vine_color", VINE_COLOR)
	var glyph: Texture2D = load(GLYPH_TEX) as Texture2D
	var lines: Texture2D = load(LINES_TEX) as Texture2D
	if glyph != null:
		_material.set_shader_parameter("glyph_tex", glyph)
	if lines != null:
		_material.set_shader_parameter("lines_tex", lines)
	quad.material = _material
	_visual = MeshInstance3D.new()
	_visual.name = "VinePlane"
	_visual.mesh = quad
	_visual.material_override = _material
	_visual.position = Vector3(0.0, PLANE_CENTRE_Y_M, 0.0)
	# Standing curtain (#118): QuadMesh's native XY is already vertical, so a
	# 90 deg yaw puts the width along Z and the normal on thin local X,
	# matching the BlockerBox. A PlaneMesh (native XZ, +Y normal) can never
	# stand this way: a yaw keeps it horizontal.
	_visual.rotation.y = PI * 0.5
	_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.visible = false
	add_child(_visual)

	# Authored BlockerBox (4 x 128 x 168 cm half-extents -> 0.08 x 3.36 x 2.56
	# m Godot). The barrier's thin axis is local X (the veil normal), height
	# local Y, depth local Z.
	_blocker = StaticBody3D.new()
	_blocker.name = "VineBlocker"
	_blocker.collision_layer = 0
	_blocker.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.name = "VineBox"
	var box: BoxShape3D = BoxShape3D.new()
	box.size = BLOCKER_SIZE_M
	shape.shape = box
	shape.position = Vector3(0.0, BLOCKER_CENTRE_Y_M, 0.0)
	_blocker.add_child(shape)
	add_child(_blocker)
	_build_vine_3d()


## Lane C1: five curved thorny strands spanning the 2.56 m doorway width,
## glowing emerald. Sibling of _visual; hidden until activate().
## Port-only: _build_vine_3d() Godot node/visual construction glue; shipped build is UE actor data
func _build_vine_3d() -> void:
	if _vine_3d_root != null:
		return
	_vine_3d_root = Node3D.new()
	_vine_3d_root.name = "Vine3D"
	add_child(_vine_3d_root)
	var vine_mat := StandardMaterial3D.new()
	vine_mat.albedo_color = VINE_3D_COLOR
	vine_mat.emission_enabled = true
	vine_mat.emission = VINE_3D_EMISSION
	vine_mat.emission_energy_multiplier = 1.6
	for i: int in range(5):
		var t: float = float(i) / 4.0
		var strand := MeshInstance3D.new()
		strand.name = "ThornVine"
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.03
		cyl.bottom_radius = 0.06
		cyl.height = 3.0 + 0.2 * float(i % 2)
		cyl.radial_segments = 7
		cyl.material = vine_mat
		strand.mesh = cyl
		strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vine_3d_root.add_child(strand)
		strand.position = Vector3(0.0, BLOCKER_CENTRE_Y_M, lerpf(-1.15, 1.15, t))
		strand.rotation.x = lerpf(-0.18, 0.18, t)
		for k: int in range(3):
			var thorn := MeshInstance3D.new()
			thorn.name = "Thorn"
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.035
			cone.height = 0.16
			cone.radial_segments = 6
			cone.material = vine_mat
			thorn.mesh = cone
			thorn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			strand.add_child(thorn)
			thorn.position = Vector3(0.05, -0.9 + 0.9 * float(k), 0.0)
			thorn.rotation.z = -1.2
	_vine_3d_root.visible = false


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_player(p: Node3D) -> void:
	player = p


## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func activate_from(source: Node = null) -> void:
	trigger_source = source
	activate()


## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func activate() -> void:
	if active:
		return
	active = true
	impact_seconds = 0.0
	if _visual != null:
		_visual.visible = true
	if _vine_3d_root != null:
		_vine_3d_root.visible = true
	if _blocker != null:
		_blocker.collision_layer = WARD_BLOCKER_LAYER
	sealed.emit(self)


## Public shatter seam (mission lockdown / probe). Idempotent.
## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func shatter(source: Node = null) -> void:
	if not active:
		return
	active = false
	impact_seconds = 0.0
	if _visual != null:
		_visual.visible = false
	if _vine_3d_root != null:
		_vine_3d_root.visible = false
	if _blocker != null:
		_blocker.collision_layer = 0
	if AudioManager != null and AudioManager.has_method("play_cue"):
		# Authored Play_Obj_WardZone_Ended: the ward-zone barrier's own end cue.
		AudioManager.call("play_cue", "ward_end", global_position)
	shattered.emit(self if source == null else source)


## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func tick(delta: float) -> void:
	if not active:
		return
	var target: Node3D = _resolve_player()
	if target == null:
		impact_seconds = 0.0
		return
	if not _player_touching(target):
		impact_seconds = 0.0
		return
	impact_seconds += delta
	if impact_seconds + 0.000001 >= IMPACT_DWELL_SECONDS:
		shatter(self)


## Steam: BP_OneWayBarrier_C (extracted/json/Gameplay/Interactables/Doors/BP_OneWayBarrier.json)
func is_sealed() -> bool:
	return active


func _player_touching(target: Node3D) -> bool:
	if not is_inside_tree():
		return false
	# Contact, not proximity (#119): the body segment must overlap the sealed
	# slab itself. The 8 cm box stops the capsule, so overlap means pressing
	# into the barrier; standing 0.5 m off (or a floor above/below) never
	# intersects and resets the dwell in tick(). No velocity coupling is
	# invented: sustained overlap IS the press.
	var geo: GDScript = load("res://src/devices/device_geometry.gd") as GDScript
	if geo == null:
		return false
	var body: PackedVector3Array = geo.call("body_segment", target) as PackedVector3Array
	if body.size() < 2:
		return false
	var p0: Vector3 = to_local(body[0])
	var p1: Vector3 = to_local(body[1])
	var half: Vector3 = BLOCKER_SIZE_M * 0.5
	var box := AABB(Vector3(0.0, BLOCKER_CENTRE_Y_M, 0.0) - half, BLOCKER_SIZE_M)
	return bool(geo.call("segment_intersects_aabb", p0, p1, box))


## Port-only: _resolve_player() port resolver glue; no shipped UFunction counterpart verified
func _resolve_player() -> Node3D:
	if player != null and is_instance_valid(player):
		return player
	if not is_inside_tree():
		return null
	var found: Node = get_tree().get_first_node_in_group("player")
	if found is Node3D:
		player = found as Node3D
		return player
	return null
