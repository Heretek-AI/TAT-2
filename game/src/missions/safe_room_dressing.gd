extends Node3D
## P1-SAFE: Contract-02 safe-room dressing (S12 / KF14). Builds the three
## subjects the reference frame shows and that the port was missing, from
## authored assets only:
##
##   1. `SafeRoomPortalOutline` - the escape-portal wall outline. Reuses
##      `escape_gate.gd::make_portal_visual()`, i.e. the exact visual the
##      endgame BP_EscapePoint gates use, with the authored BP_EscapePoint
##      size/OpenColor/ClosedColor, plus `SafeRoomPortalTrigger`: the authored
##      SummonBox volume as an inert Area3D (present in space, detects and
##      extracts nothing). It is still not a second extraction system: no
##      `escape_points` group, no change to the 14 authored endgame markers.
##   2. `SafeRoomLanternStation` - `toggleable_lantern.gd`, the ported
##      BP_ToggleableLanternA (`[F] TURN ON` / `[F] TURN OFF`).
##   3. `SafeRoomSpiderFlyer` - `SM_PosterWantedA` + `MI_PosterWanted`. That
##      mesh's authored UV window (U 0..0.324, V 0..0.451) is the top-left cell
##      of `T_PosterWanted_DA.png`, the `WANTED GBP10000 FOR THE CAPTURE
##      "SPIDER"` panel; the other four cells are SM_PosterWantedB..E.
##
## Dressing already authored in `Guildhall_PeripheryA` (not spawned here, but
## the probe pins it): the dark brick wall (`SM_Urban_Ext_Wall_4x6` +
## `MI_Urban_Ext_Stone`, `T_WallStoneBlockD`) and the oval sconce
## (`SM_WallLightB` + `MI_LightsSetB` at -13.3649, 28.3694, 78.842). The
## briefing backdrop (KF13) is the live safe-room view, not a separate asset.
##
## PLACEMENT: composition is STILL_UNVERIFIED, every number is authored-cited.
## Census EXECUTED (W-2): Guildhall authors 14 BP_EscapePoint markers and
## 0 in Guildhall_PeripheryA (tatlevel census, pinned in probe_p1_safe);
## named closer for the composition leg: frame-diff KF14.
## The extract authors no BP_EscapePoint and no BP_ToggleableLanternA instance
## in this room (the 14 Guildhall escape markers sit in the vault/basement,
## nearest (44.4686, 28.0349, -53.5376); the four PeripheryA lanterns sit at x
## 55.22 / 54.79 / -24.80 / -13.02, all z <= -39.85). The three props are
## therefore placed from authored rows on THIS wall, keeping the KF14
## arrangement (brick wall, portal centred east of the sconce, lamp and flyer
## to its west at eye height):
##
##   * Anchor: the sconce wall face (-13.3649, 28.3694, 78.842, MI_LightsSetB;
##     the authored SpotLightComponent at (-13.3649, 28.3694, 79.0366) is
##     15.0 lm) and the attached room's floor top 24.4509 (`GB_Floor_6x6` at y
##     23.9509 + 0.5). Both re-read by the dressing probe from the tatlevel.
##   * Portal: authored BP_EscapePoint size/colours/light (see below). Its west
##     edge stands 0.05 m east of authored SM_PosterGraham's tilt-aware east
##     edge (-12.4645 at (-12.75, 26.3, 78.8)): world centre -11.4939, i.e.
##     1.871 m east of the sconce axis. Base on the authored floor line; the
##     1 cm-proud plane (78.852) stands ~4 mm in front of the poster fronts
##     (Graham front 78.8477): clear in x and z, no interpenetration.
##   * Lamp: x keeps the KF14 west-of-sconce composition (0.6). Its cage base
##     sits 5 mm above authored SM_PosterWantedE's tilt-aware top (26.1651 at
##     (-13.6388, 25.7979, 78.8301)): world y 26.1701, i.e. 1.7192 above the
##     authored floor. The 10 deg-tilted Strike/E/D posters leave no
##     tilt-aware gap for the 0.26 m cage, so the y clearance (not x) is what
##     declips the cage from the poster row.
##   * Flyer: x is the midpoint of the poster-free run between the authored
##     `SM_Urban_Ext_Wall_4x6` panel origin (-16.1557, z 78.5417) and authored
##     SM_PosterGraham's tilt-aware west edge (-15.2034): world -15.6796, i.e.
##     2.3147 west of the sconce axis, 0.21 m clear each side. y is authored
##     SM_PosterWantedE's centre (25.7979, i.e. 1.347 above the floor); z is
##     authored SM_PosterWantedE's plane (78.8301), coplanar with the authored
##     posters by construction, so no z-fighting.
##
## The meshes, materials, colours, light values and prompts are authored 1:1.
##
## PRESENCE (issue #97): the outline is no longer visual-only. It carries the
## authored BP_EscapePoint SummonBox volume (`BoxExtent` 92.07361 x 12.25 x
## 119.341095 cm) as an inert Area3D (`SafeRoomPortalTrigger`, monitoring off,
## layer/mask 0: present in space, detects nothing, extracts nothing). It
## deliberately stays OUT of the `escape_points` group: there is no authored
## escape record in this room, extraction is wired through
## `GameState.escape_markers` records (which the dressing never touches), and
## `test_w7e_endgame.gd` S5.8c pins exactly 14 live Guildhall gates - a 15th
## group member would break that gate and fabricate an authored claim.
##
## S12 (Phase 3C): this wall is the room the authored `BP_TATSafeRoom_C_0`
## actually owns. It links (two-way) to `TATSafeRoomPlayerStart_0` in
## `Guildhall_P` at (-15.109, 26.1198, 82.7748), which the mission now spawns
## on; the old (126.29, 25.0, -2.28) anchor was Area6, whose `GB_Floor_6x6` top
## is 23.159 - the 25.0 was the top of the `SM_Urban_Ext_Wall_4x6` ring, not a
## floor. The room is +Z of the brick wall, so the node is turned 180 deg: the
## same local layout then faces the room (the lantern's local -Z is out of the
## wall) and the portal/flyer still face into it.

const EscapeScript: GDScript = preload("res://src/interact/escape_gate.gd")
const ToggleableLanternScript: GDScript = preload("res://src/interact/toggleable_lantern.gd")
const POSTER_UE_MESH: String = "/Game/Art/Environment/Props/Posters/SM_PosterWantedA"
const POSTER_UE_MATERIAL: String = "/Game/Art/Environment/Props/Posters/MI_PosterWanted"
## Authored landmark: the oval sconce mount on the Area7 brick wall, at floor
## level. `SM_WallLightB` is authored at (-13.3649, 28.3694, 78.842) with the
## room's floor top at 24.4509 (`GB_Floor_6x6` at y 23.9509 + 0.5).
const WALL_ANCHOR: Vector3 = Vector3(-13.3649, 24.4509, 78.842)
## Local offsets from WALL_ANCHOR (identity basis; +Z is into the wall, -Z is
## the room). Lateral (x) placement keeps the KF14 composition (portal east of
## the sconce, lamp and flyer west); heights, depths and the poster clearances
## derive from authored rows on this wall (see the header). The only bare
## engineering numbers are the 1 cm / 5 mm proud epsilons against the poster
## plane and the 0.05 m poster clearance.
## World placement (dressing is rotated PI, so local +x faces world -x):
## portal centre -11.4939 (1.871 east of sconce), lamp -13.9649 at 26.1701,
## flyer -15.6796 at 25.7979 on plane 78.8301.
const PORTAL_OFFSET: Vector3 = Vector3(-1.871, 0.0, -0.01)
const LANTERN_OFFSET: Vector3 = Vector3(0.6, 1.7192, -0.005)
const FLYER_OFFSET: Vector3 = Vector3(2.3147, 1.347, 0.0119)
## Authored BP_EscapePoint SummonBox `BoxExtent` (92.07361, 12.25, 119.341095)
## cm, in metres as Godot (x = wall width, y = height, z = depth). The portal
## QuadMesh (PORTAL_SIZE 1.8407362 wide) sits 0.7 mm inside this volume; the
## trigger below uses the authored volume exactly.
const TRIGGER_HALF_EXTENTS_M: Vector3 = Vector3(0.9207361, 1.19341095, 0.1225)

var level_loader: Node = null
var portal: MeshInstance3D = null
var trigger: Area3D = null
var lantern: Node3D = null
var flyer: MeshInstance3D = null
var missing_meshes: int = 0
var missing_materials: int = 0


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	if portal != null:
		return
	_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	position = WALL_ANCHOR
	# The Area7 room is +Z of the brick wall; turn the station so the identical
	# local layout (portal east of the sconce, lamp/flyer west, room at local
	# -Z) faces it.
	rotation.y = PI
	name = "SafeRoomDressing"

	# 1. Portal wall outline (same visual the endgame gates use).
	portal = EscapeScript.make_portal_visual()
	portal.name = "SafeRoomPortalOutline"
	# make_portal_visual() centres the quad so its bottom sits on the gate
	# origin; keep that offset and put the origin on the authored floor line.
	portal.position = PORTAL_OFFSET + Vector3(0.0, EscapeScript.PORTAL_SIZE.y * 0.5, 0.0)
	# QuadMesh faces +Z; the room is at -Z, so turn the outline to face it.
	portal.rotation.y = PI
	add_child(portal)

	# 1b. Authored doorway volume (issue #97: the outline is no longer
	# visual-only). An inert Area3D sized exactly to the authored SummonBox
	# half-extents, centred on the portal. monitoring is off and layer/mask
	# are 0: the volume is present in space but detects nothing and extracts
	# nothing. It stays out of `escape_points` on purpose (see header).
	trigger = Area3D.new()
	trigger.name = "SafeRoomPortalTrigger"
	trigger.position = PORTAL_OFFSET + Vector3(0.0, TRIGGER_HALF_EXTENTS_M.y, 0.0)
	trigger.monitoring = false
	trigger.monitorable = true
	trigger.collision_layer = 0
	trigger.collision_mask = 0
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = TRIGGER_HALF_EXTENTS_M * 2.0
	trigger_shape.shape = trigger_box
	trigger.add_child(trigger_shape)
	add_child(trigger)

	# 2. Caged lantern station (authored BP_ToggleableLanternA port).
	lantern = ToggleableLanternScript.new() as Node3D
	lantern.name = "SafeRoomLanternStation"
	lantern.position = LANTERN_OFFSET
	lantern.set("level_loader", level_loader)
	add_child(lantern)

	# 3. "SPIDER" flyer, pinned flat on the brick beside the lamp.
	flyer = _poster_mesh()
	if flyer != null:
		flyer.name = "SafeRoomSpiderFlyer"
		flyer.position = FLYER_OFFSET
		flyer.rotation.y = PI
		add_child(flyer)


## Port-only: _poster_mesh() port dressing mesh glue; visual placement is port-built
func _poster_mesh() -> MeshInstance3D:
	if level_loader == null or not level_loader.has_method("_get_mesh_and_shape"):
		missing_meshes += 1
		return null
	var info: Dictionary = level_loader.call("_get_mesh_and_shape", POSTER_UE_MESH) as Dictionary
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh == null:
		missing_meshes += 1
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.set_meta("ue_mesh", POSTER_UE_MESH)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: Material = null
	if level_loader.has_method("get_material_for_ue"):
		mat = level_loader.call("get_material_for_ue", POSTER_UE_MATERIAL) as Material
	if mat == null:
		missing_materials += 1
	else:
		for s: int in range(mesh.get_surface_count()):
			mi.set_surface_override_material(s, mat)
	return mi


## QA helper: the authored fan-out of this dressing, printed once per load.
## Steam: BP_EscapePoint_C + BP_ToggleableLanternA_C
## (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json;
## extracted/json/Art/Environment/Lights/Mobile/BP_ToggleableLanternA.json)
func report() -> String:
	return "P1-SAFE dressing: anchor=%s portal=%s trigger=%s lantern=%s flyer=%s missing_meshes=%d missing_materials=%d" % [
		str(WALL_ANCHOR),
		"portal" if portal != null else "MISSING",
		"trigger" if trigger != null else "MISSING",
		"lantern" if lantern != null else "MISSING",
		"spider_flyer" if flyer != null else "MISSING",
		missing_meshes,
		missing_materials,
	]
