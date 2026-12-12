extends Area3D
## Extraction gate: the magic door summoned when the objectives complete.
## W7E gates extraction on the endgame phase AND on this marker being
## activated: an authored BP_EscapePoint stands dormant during the main window,
## opens for the endgame window (BP_EscapePoint open lifetime 240 s) and can be
## used multiple times while it is open.
##
## R10 re-arm contract: `BP_EscapePoint._escapeOpenDuration` (240 s) is the
## portal's open cycle, not the endgame window. `expire()` closes one cycle and
## the summoner re-arms it while the endgame is still live, so a 1200 s endgame
## never runs out of exits after four minutes. `collapse()` is the terminal
## state (the endgame window closed / "MAGIC DOOR COLLAPSED") and no activation
## can revive a collapsed marker. Dormancy is unchanged: only `activate()`
## clears `activated`, and only the endgame phase may extract.

signal extracted()
signal gate_activated()
signal gate_expired()
signal gate_rearmed(rearm_count: int)
signal gate_collapsed()

const INTERACTABLES_PATH := "res://data/generated/gameplay/interactables.json"
const PORTAL_SHADER_PATH := "res://src/core/tat_escape_portal.gdshader"
## Authored UE intensity -> Godot energy, shared with the level loader so the
## portal's 30 lm light uses the same monotonic mapping as every authored light.
const LevelLoaderScript: GDScript = preload("res://src/core/level_loader.gd")
const _VfxManager := preload("res://src/core/vfx_manager.gd")
## Fallbacks mirror BP_EscapePoint (_escapeOpenDuration 240,
## _canBeUsedMultipleTimes true); the JSON above is authoritative.
const FALLBACK_OPEN_DURATION_SEC := 240.0
## Visual portal slot (wall outline). Kept as a named child so QA/tests can
## identify the marker without a floating Label3D.
const PORTAL_NODE_NAME := "EscapePortalVisual"
## P1-SAFE: authored geometry. The (92.07361, 12.25, 119.341095) cm tuple is
## the `NavCollision_GEN_VARIABLE` BoxExtent (the nav-blocking door slab,
## 1.841 x 0.245 x 2.387 m, NavArea_Null) — NOT the SummonBox trigger (07-46).
## The portal quad keeps this slab size as a doorway outline; it is NOT resized
## to the 7 x 3 x 7 m SummonBox below. X is the wall width, Z the height.
const PORTAL_SIZE: Vector2 = Vector2(1.8407362, 2.3868219)
## Authored BP_EscapePoint `SummonBox_GEN_VARIABLE` (07-45), UE centimetres:
## BoxExtent (350, 350, 150) HALF-extents, RelativeLocation (0, 350, 150),
## OverlapOnlyPawn (BP_EscapePoint.json). UE->Godot axis map (same as
## loot_container.gd ue_offset_to_godot): Godot = (UE.x, UE.z, UE.y), so the
## Godot box size is (7.0, 3.0, 7.0) m and the centre offset is (0, 1.5, 3.5) m
## in gate-local space — the offset rides the gate basis, so it is only as
## correct as the marker basis the spawner sets (07-48: loader/spawner drop
## basis today; see flags).
const SUMMON_BOX_EXTENT_CM: Vector3 = Vector3(350.0, 350.0, 150.0)
const SUMMON_BOX_OFFSET_CM: Vector3 = Vector3(0.0, 350.0, 150.0)
## P1-SAFE: authored colours. BP_EscapePoint.OpenColor #7EFF9B is the emerald
## core the reference outline glows with; ClosedColor #C651FF is the violet
## chromatic fringe riding just outside it (KF14 01:15.2-01:16.2).
const PORTAL_CORE_COLOR: Color = Color(0.207843, 1.0, 0.329412)
const PORTAL_EDGE_COLOR: Color = Color(0.561445, 0.083097, 1.0)
## P1-SAFE: authored door light. BP_EscapePoint `Door_Light` is a violet point
## light (LightColor #BF00FF, 30 lumens, AttenuationRadius 450 cm,
## VolumetricScatteringIntensity 0); `Door_Summonable_Light` authors 0 lumens
## (off until the door-open timeline), so only the 30 lm light is ported.
const PORTAL_LIGHT_COLOR: Color = Color(0.7490196, 0.0, 1.0)
const PORTAL_LIGHT_LUMENS: float = 30.0
const PORTAL_LIGHT_RADIUS_M: float = 4.5

var portal_visual: MeshInstance3D = null
var portal_light: OmniLight3D = null
## Seconds the escape stays usable once opened (BP_EscapePoint).
var open_duration_sec: float = FALLBACK_OPEN_DURATION_SEC
## Resolved SummonBox (UE cm; cfg may override the authored consts above).
var summon_box_extent_cm: Vector3 = SUMMON_BOX_EXTENT_CM
var summon_box_offset_cm: Vector3 = SUMMON_BOX_OFFSET_CM
var _summon_shape: CollisionShape3D = null
## BP_EscapePoint._canBeUsedMultipleTimes: the gate keeps working after a use.
var can_be_used_multiple_times: bool = true
var use_count: int = 0
## W7E phase activation. `activated` is the one-way "summoned" latch; `active`
## is false again after `expired` (one 240 s open cycle closed) and is cleared
## for good by `collapsed` (the endgame window closed).
var activated: bool = false
var active: bool = false
var expired: bool = false
## Terminal state: the endgame window closed. `activate()` refuses forever.
var collapsed: bool = false
## QA/provenance: how many authored 240 s cycles ran in this endgame.
var rearm_count: int = 0
var open_elapsed: float = 0.0
## Index into the map's authored BP_EscapePoint array (QA provenance).
var marker_index: int = -1


## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
static func escape_config() -> Dictionary:
	if FileAccess.file_exists(INTERACTABLES_PATH):
		var f: FileAccess = FileAccess.open(INTERACTABLES_PATH, FileAccess.READ)
		if f != null:
			var data: Variant = JSON.parse_string(f.get_as_text())
			if data is Dictionary and (data as Dictionary).has("escape"):
				var esc: Variant = (data as Dictionary)["escape"]
				if esc is Dictionary:
					return (esc as Dictionary).duplicate()
	return {}


## P1-SAFE: the one portal visual both the endgame escape gates and the
## Contract-02 safe-room wall outline use (S12/KF14 #1). A QuadMesh in the
## local XY plane with the authored emerald/violet contour shader; the caller's
## transform decides the wall and facing, so nothing billboards. Named
## PORTAL_NODE_NAME so QA/tests identify it without a floating Label3D.
## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
static func make_portal_visual() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = PORTAL_NODE_NAME
	var quad := QuadMesh.new()
	quad.size = PORTAL_SIZE
	mi.mesh = quad
	var mat := ShaderMaterial.new()
	if ResourceLoader.exists(PORTAL_SHADER_PATH):
		mat.shader = ResourceLoader.load(PORTAL_SHADER_PATH) as Shader
	# Authored BP_EscapePoint colours, not the old ring approximations.
	mat.set_shader_parameter("core_color", PORTAL_CORE_COLOR)
	mat.set_shader_parameter("edge_color", PORTAL_EDGE_COLOR)
	mi.material_override = mat
	# A2-WHITE samples the *surface* materials and treats a material_override-only
	# mesh as glTF-default white. Bind the same shader on the QuadMesh surface so
	# the acceptance audit sees a ShaderMaterial instead of an unexplained
	# near-white node; the override stays for the probes/render path.
	quad.surface_set_material(0, mat)
	# Bottom of the doorway sits on the gate origin (the old ring was centred
	# at 1.5 m with a 3.0 m height, which also put its base at 0).
	mi.position = Vector3(0.0, PORTAL_SIZE.y * 0.5, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## P1-SAFE: authored `Door_Light` point light, hidden until the door is active.
## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
static func make_portal_light() -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = "EscapePortalLight"
	lamp.light_color = PORTAL_LIGHT_COLOR
	lamp.light_energy = LevelLoaderScript.light_energy_for_intensity(PORTAL_LIGHT_LUMENS)
	lamp.omni_range = PORTAL_LIGHT_RADIUS_M
	lamp.omni_attenuation = 1.0
	lamp.light_volumetric_fog_energy = 0.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0.0, PORTAL_SIZE.y * 0.5, 0.0)
	lamp.visible = false
	return lamp


## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
func apply_escape_config(cfg: Dictionary) -> void:
	if cfg.is_empty():
		return
	open_duration_sec = float(cfg.get("open_duration_s", open_duration_sec))
	can_be_used_multiple_times = bool(cfg.get("can_be_used_multiple_times", can_be_used_multiple_times))
	# 07-45 producer keys (tools/parse_interactables.py parse_escape owns emit):
	# arrays [x, y, z] in UE cm overriding the authored consts.
	summon_box_extent_cm = _cfg_vec3_cm(cfg, "summon_box_extent_cm", summon_box_extent_cm)
	summon_box_offset_cm = _cfg_vec3_cm(cfg, "summon_box_offset_cm", summon_box_offset_cm)
	if _summon_shape != null and is_instance_valid(_summon_shape):
		_apply_summon_box()


## Port-only: _cfg_vec3_cm() port config-vector reader; authored values, reader is port glue
static func _cfg_vec3_cm(cfg: Dictionary, key: String, fallback: Vector3) -> Vector3:
	var v: Variant = cfg.get(key, null)
	if v is Array and (v as Array).size() >= 3:
		var a: Array = v as Array
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	if v is Vector3:
		return v as Vector3
	return fallback


## UE box (half-extents ex, ey, ez; offset ox, oy, oz) -> Godot metres under
## the (UE.x, UE.z, UE.y) map: size (2ex, 2ez, 2ey) * 0.01, centre mapped the
## same way. Gate-local space; rotates with the gate basis.
## Port-only: _summon_box_size_m() port summon-box mapping glue (doc above); no shipped counterpart
func _summon_box_size_m() -> Vector3:
	var e: Vector3 = summon_box_extent_cm
	return Vector3(2.0 * e.x * 0.01, 2.0 * e.z * 0.01, 2.0 * e.y * 0.01)


## Port-only: _summon_box_position_m() port summon-box mapping glue (doc above); no sh
func _summon_box_position_m() -> Vector3:
	var o: Vector3 = summon_box_offset_cm
	return Vector3(o.x * 0.01, o.z * 0.01, o.y * 0.01)


## Port-only: _apply_summon_box() Godot state-application glue; no shipped UFunction c
func _apply_summon_box() -> void:
	if _summon_shape == null or not is_instance_valid(_summon_shape):
		var col := CollisionShape3D.new()
		col.name = "SummonBox"
		add_child(col)
		_summon_shape = col
	var box := _summon_shape.shape as BoxShape3D
	if box == null:
		box = BoxShape3D.new()
		_summon_shape.shape = box
	box.size = _summon_box_size_m()
	_summon_shape.position = _summon_box_position_m()


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("escape_points")
	collision_mask = 2
	apply_escape_config(escape_config())
	body_entered.connect(_on_body_entered)

	# 07-45: authored SummonBox trigger (replaces the old hardcoded 3x3x3 cube
	# at the marker origin, which extracted behind/beside the door). Built
	# from the resolved consts/cfg above; gate-local, rides the gate basis.
	_apply_summon_box()

	# Wall-outline portal: a thin vertical doorway outline on a QuadMesh in the
	# gate's local XY plane (emerald core + violet rim shader), so the marker
	# reads as a doorway on the wall instead of the flat green floor cylinder +
	# floating "ESCAPE GATE" label the first port shipped.
	var mi: MeshInstance3D = make_portal_visual()
	mi.visible = active
	add_child(mi)
	portal_visual = mi
	var lamp: OmniLight3D = make_portal_light()
	lamp.visible = active
	add_child(lamp)
	portal_light = lamp
	set_process(active)


## Summon this door for the endgame window. `duration_sec` <= 0 keeps the
## authored BP_EscapePoint lifetime (240 s). A marker whose 240 s cycle closed
## re-arms (the door re-forms while the endgame is still live); a collapsed
## marker (the endgame window closed) refuses forever.
## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
func activate(duration_sec: float = -1.0) -> bool:
	if collapsed:
		return false
	if duration_sec > 0.0:
		open_duration_sec = duration_sec
	if expired:
		expired = false
		rearm_count += 1
		gate_rearmed.emit(rearm_count)
	if not activated:
		activated = true
		# A5-01: BP_EscapePoint BP_OnSummonStateChanged / BP_OnStateChanged
		# drives the authored NS_EscapePoint NiagaraComponent
		# (bAutoActivate=false) when the gate is summoned.
		_VfxManager.request_niagara_system("NS_EscapePoint", self, global_position)
		gate_activated.emit()
	active = true
	open_elapsed = 0.0
	if portal_visual != null:
		portal_visual.visible = true
	if portal_light != null:
		portal_light.visible = true
	set_process(true)
	# A4-03: a player already parked inside the SummonBox fired body_entered
	# while the gate was dormant and the edge was discarded; activation alone
	# emits no new edge, so a stationary occupant would never extract.
	# Re-seed the occupants now that the gate is available (deferred so a
	# physics-flush caller sees settled pairs; get_overlapping_bodies is
	# correct by then).
	if is_inside_tree():
		call_deferred("_seed_occupants")
	return true


## A4-03: re-check bodies already inside the SummonBox at activation time.
## Runs through the normal _on_body_entered gate (player group, playing
## state, available, endgame phase, objectives complete) so a dormant
## occupant extracts exactly like a fresh entry.
## Port-only: _seed_occupants() port spawn-seed glue; shipped overlaps are UE physics
func _seed_occupants() -> void:
	if not is_instance_valid(self) or not is_available():
		return
	for b_v: Variant in get_overlapping_bodies():
		var b: Node = b_v as Node
		if b != null and is_instance_valid(b):
			_on_body_entered(b)


## Close one authored 240 s open cycle. Not terminal: the endgame summoner
## re-arms it while the endgame window is live (see the R10 contract above).
## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
func expire() -> void:
	if expired or collapsed:
		return
	active = false
	expired = true
	if portal_visual != null:
		portal_visual.visible = false
	if portal_light != null:
		portal_light.visible = false
	set_process(false)
	# A5-01 paired off: the summon ended with this open cycle.
	_VfxManager.set_niagara_system_active("NS_EscapePoint", false)
	gate_expired.emit()


## Terminal close: the endgame window closed and the magic door is gone for
## the rest of the run. Only this state can never be re-armed.
## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
func collapse() -> void:
	if collapsed:
		return
	collapsed = true
	active = false
	expired = true
	activated = false
	if portal_visual != null:
		portal_visual.visible = false
	if portal_light != null:
		portal_light.visible = false
	set_process(false)
	# A5-01 paired off: terminal collapse ends the summon.
	_VfxManager.set_niagara_system_active("NS_EscapePoint", false)
	gate_collapsed.emit()


## Steam: BP_EscapePoint_C (extracted/json/Gameplay/Interactables/EscapePoints/BP_EscapePoint.json)
func is_available() -> bool:
	return activated and active and not expired and not collapsed


## Lane B2 (#335) spectate transition: after a live escape, co-op allies still
## in the mission watch through this gate's spectate state while the run fades
## through LOADING into PostMatch. Solo runs never spectate.
var spectate_active: bool = false
var spectate_index: int = -1


## True when co-op allies remain in the mission to spectate. Solo sessions and
## headless/standalone gates (no tree) never spectate.
## Port-only: allies_remain() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func allies_remain() -> bool:
	if NetManager == null or not bool(NetManager.get("is_coop")):
		return false
	var tree: SceneTree = get_tree() if is_inside_tree() else null
	if tree == null:
		return false
	if tree.get_nodes_in_group("player").size() > 1:
		return true
	return multiplayer.get_peers().size() > 0


## Enter the spectate state. Returns false (and stays inactive) for solo runs.
## Port-only: begin_spectate() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func begin_spectate() -> bool:
	if not allies_remain():
		spectate_active = false
		spectate_index = -1
		return false
	spectate_active = true
	spectate_index = 0
	return true


## Cycle the spectate target over the live player roster. Returns the new
## index, or -1 when not spectating. STILL_UNVERIFIED: the roster is the
## live player-node count (plus connected peers); no authored spectator
## roster ships. Closer EXECUTED (W-2): TatDump BPUI_SpectatorFollowed-
## PlayerInfo is only the followed-player display widget (no roster/cycle
## graph). Named closer: TatDump spectate graph / live-read co-op spectate.
## Port-only: cycle_spectate() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
func cycle_spectate(dir: int) -> int:
	if not spectate_active:
		return -1
	spectate_index = posmod(spectate_index + (1 if dir >= 0 else -1), maxi(_spectate_count(), 1))
	return spectate_index


## Port-only: _spectate_count() port spectate-count helper; no shipped counterpart
func _spectate_count() -> int:
	var n: int = 1
	if is_inside_tree():
		n = maxi(get_tree().get_nodes_in_group("player").size(), 1)
		n = maxi(n, multiplayer.get_peers().size() + 1)
	return n


## Leave the spectate state (PostMatch takes over).
## Port-only: end_spectate() port glue - no shipped UFunction counterpart verified; behaviour anchor
## in file header
func end_spectate() -> void:
	spectate_active = false
	spectate_index = -1


func _process(delta: float) -> void:
	if not active or expired:
		return
	open_elapsed += delta
	if open_duration_sec > 0.0 and open_elapsed >= open_duration_sec:
		expire()


## Port-only: _on_body_entered() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_body_entered(body: Node) -> void:
	# 07-47 (TERMINAL): UE has a distinct summon state machine
	# (_summonDuration/_summonState, native trigger body not in dumps), but
	# no dwell value is recoverable — extraction stays instant on first
	# qualifying entry. No dwell is invented here.
	if not body.is_in_group("player"):
		return
	if GameState.state != "playing":
		return
	# W7E: dormant during the main window; only a summoned, still-open door in
	# the endgame phase extracts. Objectives are complete by definition once
	# the endgame starts, but the check keeps the legacy safety contract.
	if not is_available():
		return
	if GameState.phase != GameState.PHASE_ENDGAME:
		return
	if GameState.are_all_objectives_complete():
		if can_be_used_multiple_times or use_count == 0:
			use_count += 1
			extracted.emit()
