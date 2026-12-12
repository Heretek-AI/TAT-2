extends SceneTree
## P1-W lane probe (S25/S26, V6-04 / G5-03 / G5-04 / V1-07, KF28/KF29).
##
## Proves, headlessly and without a GPU:
##   1. the flat violet ward pane is gone: the blocker ward builds a faceted
##      crystal-shard cluster and, on the loaded Guildhall, adopts the authored
##      `SM_BlockerWard_*` shards (one visual, hidden until active);
##   2. the beam's existing `beam_triggered` contract still fires and activates
##      the ward and the green door ward (BP_OneWayBarrier reproduction);
##   3. the green door ward uses the authored MI_DoorWard_OneSided_Green tint
##      and the authored 2.6 x 3.4 m curtain / BlockerBox, and shatters;
##      the curtain is a standing QuadMesh (TAT-2 #118), never a flat
##      PlaneMesh, and the box is thin on local X with a contact (not
##      proximity) trigger (TAT-2 #119);
##   4. the ward shatter clears the blocker layer, hides the shards and emits
##      `ward_shattered`;
##   5. the KF29 alarm eye spawns the crimson spotlight with the authored cone
##      and range (15 deg / 15.33 m) and the documented KF29 colour/energy;
##   6. the HUD exposes the jaw-trap status icon above the Light Gem;
##   7. the slow-ward veil tint is the authored MI_WardZone_Slow Color RGB
##      with the row's authored NotStealthyOpacity alpha (#146), never the
##      invented mauve; the veil is a standing QuadMesh curtain (#118);
##   8. the vine-lock shader reads the authored line mask luminance-direct
##      (TAT-2 #145): no `1.0 -` inversion vs the glyph, matching the UE
##      opacity slot (bright = present);
##   9. the vine contact trigger presses on overlap only: 0.5 m of proximity
##      never shatters, a pressed body shatters after the dwell (#119);
##   10. the QA arcane-ward veil is a standing QuadMesh curtain (#118).
##
## Run (one Godot at a time, shared lock):
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 900 tools/godot --headless --path game \
##       --script res://tests/probe_p1_ward.gd"
##
## Output: `P1_WARD PASS checks=<n>` / `P1_WARD FAIL fails=<n> checks=<n>`.

const WARD_SCRIPT := "res://src/devices/ward_zone.gd"
const VINE_SCRIPT := "res://src/devices/vine_lock.gd"
const BEAM_SCRIPT := "res://src/devices/security_beam.gd"
const ALARM_SCRIPT := "res://src/devices/alarm_eye.gd"
const LAYER_SCRIPT := "res://src/devices/device_layer.gd"
const HUD_SCRIPT := "res://src/ui/hud.gd"
const STATUS_ICON_SCRIPT := "res://src/ui/status_icon.gd"
const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const RUNTIME_PATH := "res://data/generated/gameplay/devices_runtime.json"
const MATERIALS_PATH := "res://data/generated/materials.json"
const LEVEL_PATH := "res://data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json"
const VINE_SHADER_PATH := "res://src/core/tat_vine_lock.gdshader"
const VINE_MI_PATH := "/Game/Art/Effects/DoorWard/MI_DoorWard_OneSided_Green"
const WARD_ID := "guildhall/Guildhall_Gameplay:BP_WardZone_Blocker_C_31"
const SLOW_WARD_ID := "guildhall/Guildhall_Gameplay:BP_WardZone_Slow_C_1"
const BEAM_ID := "guildhall/Guildhall_Gameplay:BP_Detector_LightBeam_C_117"
const ALARM_ID := "guildhall/Guildhall_Gameplay:BP_MagicAlarm_LongRange_Narrow_C_38"
## Authored values (from devices_runtime.json / materials.json).
const AUTHORED_WARD_POS := Vector3(31.1979, 28.0, -41.9796)
const AUTHORED_WARD_ZONE_M := Vector3(0.3, 3.93638, 1.6526434)
const AUTHORED_WARD_SHARDS := 7
const AUTHORED_BEAM_LENGTH_M := 9.71770508
const AUTHORED_ALARM_CONE_DEG := 15.0
const AUTHORED_ALARM_RANGE_M := 15.32772
## Authored perception.PointOfViewBackwardOffset (100 cm) on every alarm_eye
## variant -> metric.pov_backward_m (issue #123).
const AUTHORED_ALARM_POV_M := 1.0
const AUTHORED_BLOCKER_EMISSIVE := Color(1.0, 0.1307, 0.7967)
const AUTHORED_VINE_TINT := Color(0.1334, 1.0, 0.0, 1.0)
const AUTHORED_VINE_CURTAIN := Vector2(2.6, 3.4)
## KF29 documented approximation (vfx_manager.spawn_crimson_alarm).
const KF29_ALARM_COLOR := Color(1.0, 0.07, 0.05)
const KF29_ALARM_ENERGY := 4.5
## Authored slow-veil tint (#146): MI_WardZone_Slow Color RGB plus the same
## row's NotStealthyOpacity alpha (the 0.015 belongs to sibling Shards).
const AUTHORED_SLOW_VEIL := Color(1.0, 0.0746, 0.9817, 0.2)

var fails: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(cond: bool, ok: String, fail: String = "") -> bool:
	checks += 1
	if cond:
		print("PASS: [p1-ward] ", ok)
		return true
	fails += 1
	printerr("FAIL: [p1-ward] ", fail if fail != "" else ok)
	return false


func _run() -> void:
	await process_frame
	var ward_scr: GDScript = load(WARD_SCRIPT) as GDScript
	var vine_scr: GDScript = load(VINE_SCRIPT) as GDScript
	var beam_scr: GDScript = load(BEAM_SCRIPT) as GDScript
	var alarm_scr: GDScript = load(ALARM_SCRIPT) as GDScript
	var layer_scr: GDScript = load(LAYER_SCRIPT) as GDScript
	var status_scr: GDScript = load(STATUS_ICON_SCRIPT) as GDScript
	_check(ward_scr != null and vine_scr != null and beam_scr != null and alarm_scr != null and layer_scr != null and status_scr != null,
		"scripts load (ward, vine, beam, alarm, device layer, status icon)",
		"a P1-W script failed to load")

	var doc: Dictionary = _load_json(RUNTIME_PATH)
	var rec_by_id: Dictionary = {}
	var maps: Dictionary = doc.get("maps", {}) as Dictionary
	var guild: Dictionary = maps.get("guildhall", {}) as Dictionary
	for rec_v: Variant in (guild.get("devices", []) as Array):
		if rec_v is Dictionary:
			rec_by_id[str((rec_v as Dictionary).get("id", ""))] = rec_v
	var defaults: Dictionary = ((doc.get("stats", {}) as Dictionary).get("family_defaults", {})) as Dictionary
	var ward_rec: Dictionary = rec_by_id.get(WARD_ID, {}) as Dictionary
	var beam_rec: Dictionary = rec_by_id.get(BEAM_ID, {}) as Dictionary
	var alarm_rec: Dictionary = rec_by_id.get(ALARM_ID, {}) as Dictionary
	_check(not ward_rec.is_empty() and not beam_rec.is_empty() and not alarm_rec.is_empty(),
		"authored foyer ward / beam / alarm records present",
		"missing foyer records in devices_runtime.json")
	if ward_rec.is_empty() or beam_rec.is_empty() or alarm_rec.is_empty():
		_finish()
		return

	# ---- 1. Ward: flat pane replaced by a faceted shard cluster ------------
	var ward: Node3D = ward_scr.new() as Node3D
	get_root().add_child(ward)
	ward.call("configure", ward_rec, defaults, 1)
	await process_frame
	var zone: Vector3 = ward.get("zone_size_m") as Vector3
	var zone_ok: bool = absf(zone.x - AUTHORED_WARD_ZONE_M.x) < 0.001 \
		and absf(zone.y - AUTHORED_WARD_ZONE_M.y) < 0.001 \
		and absf(zone.z - AUTHORED_WARD_ZONE_M.z) < 0.001
	_check(
		zone_ok,
		"ward zone is the authored (X, Z, Y) box 0.30 x 3.936 x 1.653 m",
		"ward zone=%s" % zone,
	)
	_check(str(ward.get("mode")) == "blocker" and not bool(ward.get("active")),
		"ward is a blocker and starts inactive (WardInitiallyActive=false)",
		"ward mode/active wrong")
	var cluster: Node = ward.get("_fallback_cluster") as Node
	var shard_children: int = cluster.get_child_count() if cluster != null else 0
	_check(shard_children >= 5, "fallback ward visual is a %d-shard crystal cluster" % shard_children,
		"fallback cluster has %d children" % shard_children)
	var facet_ok: bool = true
	if cluster != null:
		for c: Node in cluster.get_children():
			var mi: MeshInstance3D = c as MeshInstance3D
			if mi == null or not (mi.mesh is BoxMesh):
				facet_ok = false
				break
			var box: BoxMesh = mi.mesh as BoxMesh
			if box.size.y < 2.0 * maxf(box.size.x, box.size.z):
				facet_ok = false
				break
			var mat: ShaderMaterial = mi.material_override as ShaderMaterial
			if (mat == null
					or mat.shader == null
					or mat.shader.resource_path != "res://src/core/tat_ward_shard.gdshader"):
				facet_ok = false
				break
	_check(facet_ok, "every fallback shard is a tall faceted crystal with the shard material (no flat pane)",
		"fallback shard shape/material failed")
	var shard_mat: ShaderMaterial = ward_scr.call("shard_material") as ShaderMaterial
	var ward_color: Color = shard_mat.get_shader_parameter("ward_color") as Color if shard_mat != null else Color.BLACK
	_check(shard_mat != null and absf(ward_color.g - (77.0 / 255.0)) < 0.01 and ward_color.b > 0.95 and ward_color.r > 0.99,
		"ward active tint is authored base WardColor #FF4DFD (purple), not the flat violet pane",
		"ward tint=%s" % ward_color)
	var shard_emissive: float = float(shard_mat.get_shader_parameter("emissive_energy")) if shard_mat != null else -1.0
	_check(absf(shard_emissive - 1.0) < 0.001, "ward emissive energy = authored MI_BlockerWard 1.0",
		"ward emissive=%s" % shard_emissive)
	var mats_doc: Dictionary = _load_json(MATERIALS_PATH)
	var blocker_mat: Dictionary = mats_doc.get(
		"/Game/Art/Gameplay/Wards/MI_BlockerWard",
		{},
	) as Dictionary
	var blocker_vecs: Dictionary = blocker_mat.get("vectors", {}) as Dictionary
	var blocker_emissive: Array = blocker_vecs.get("EmissiveColor", []) as Array
	var authored_emissive_ok: bool = blocker_emissive.size() >= 3 \
		and absf(float(blocker_emissive[0]) - AUTHORED_BLOCKER_EMISSIVE.r) < 0.001 \
		and absf(float(blocker_emissive[1]) - AUTHORED_BLOCKER_EMISSIVE.g) < 0.001 \
		and absf(float(blocker_emissive[2]) - AUTHORED_BLOCKER_EMISSIVE.b) < 0.001
	_check(authored_emissive_ok, "materials.json MI_BlockerWard EmissiveColor is the authored magenta (1.0, 0.1307, 0.7967)",
		"MI_BlockerWard EmissiveColor=%s" % str(blocker_emissive))

	# ---- 2. Ward activate / adopt / shatter state --------------------------
	var adopted_a: MeshInstance3D = _dummy_shard("AdoptedA")
	var adopted_b: MeshInstance3D = _dummy_shard("AdoptedB")
	get_root().add_child(adopted_a)
	get_root().add_child(adopted_b)
	ward.call("adopt_ward_shards", [adopted_a, adopted_b])
	_check(int(ward.get("authored_shards").size()) == 2, "ward adopts authored level shards (one visual)",
		"adopt count wrong")
	_check(not adopted_a.visible and not adopted_b.visible, "adopted shards start hidden while the ward is inactive",
		"adopted shards visible before activation")
	var shattered_count: Array = [0]
	ward.connect("ward_shattered", func(_s: Node) -> void: shattered_count[0] += 1)
	ward.call("activate")
	await process_frame
	var blocked_layer: int = 0
	var body: StaticBody3D = ward.get("blocker_body") as StaticBody3D
	if body != null:
		blocked_layer = body.collision_layer
	_check(bool(ward.get("active")) and blocked_layer == 16, "activate: ward active and blocker layer = bit4 (16)",
		"active=%s layer=%d" % [bool(ward.get("active")), blocked_layer])
	_check(adopted_a.visible and adopted_b.visible, "activate: authored shards become visible (the ward seals the archway)",
		"adopted shards stayed hidden after activation")
	ward.call("shatter", ward)
	await process_frame
	blocked_layer = body.collision_layer if body != null else -1
	_check(not bool(ward.get("active")) and bool(ward.get("shattered")) and blocked_layer == 0,
		"shatter: ward inactive, blocker layer cleared",
		"active=%s shattered=%s layer=%d" % [
			bool(ward.get("active")),
			bool(ward.get("shattered")),
			blocked_layer,
		])
	_check(not adopted_a.visible and not adopted_b.visible, "shatter: authored shards hidden",
		"adopted shards visible after shatter")
	_check(
		shattered_count[0] == 1,
		"shatter emits ward_shattered exactly once",
		"ward_shattered count=%d" % shattered_count[0],
	)

	# ---- 3. Beam trip -> ward + vine (existing beam_triggered contract) ----
	var vine: Node3D = vine_scr.new() as Node3D
	get_root().add_child(vine)
	vine.call("configure", Vector3(30.70, 28.0, -47.1), -PI * 0.5)
	await process_frame
	# Standing curtain (#118): QuadMesh (native XY, +Z normal) yawed 90 deg so
	# the width runs along Z and the normal sits on thin local X. A PlaneMesh
	# (native XZ, +Y normal) lies flat and can never stand this way.
	var vine_visual: MeshInstance3D = vine.get("_visual") as MeshInstance3D
	_check(vine_visual != null and vine_visual.mesh is QuadMesh,
		"green door ward veil is a QuadMesh, never a flat PlaneMesh (#118)",
		"vine veil mesh class wrong")
	var vine_quad: QuadMesh = null
	if vine_visual != null and vine_visual.mesh is QuadMesh:
		vine_quad = vine_visual.mesh as QuadMesh
	_check(vine_quad != null and absf(vine_quad.size.x - AUTHORED_VINE_CURTAIN.x) < 0.001 \
		and absf(vine_quad.size.y - AUTHORED_VINE_CURTAIN.y) < 0.001,
		"green door ward uses the authored 2.6 x 3.4 m standing curtain",
		"vine curtain size wrong")
	_check(vine_visual != null and absf(vine_visual.position.y - 1.68) < 0.001 \
		and absf(vine_visual.rotation.y - PI * 0.5) < 0.001,
		"vine curtain stands at the authored 1.68 m centre, yawed 90 deg (normal on thin X)",
		"vine curtain transform wrong")
	var vine_surf: Material = null
	if vine_quad != null:
		vine_surf = vine_quad.material
	_check(vine_surf is ShaderMaterial and (vine_surf as ShaderMaterial).shader != null,
		"vine curtain binds the ward shader on the mesh surface (no invented-white fallback)",
		"vine curtain surface material wrong")
	var vine_mat: ShaderMaterial = vine.get("_material") as ShaderMaterial
	var vine_tint: Color = vine_mat.get_shader_parameter("vine_color") as Color if vine_mat != null else Color.BLACK
	_check(vine_mat != null and absf(vine_tint.r - AUTHORED_VINE_TINT.r) < 0.001 \
		and absf(vine_tint.g - AUTHORED_VINE_TINT.g) < 0.001 and absf(vine_tint.b - AUTHORED_VINE_TINT.b) < 0.001,
		"vine tint is authored MI_DoorWard_OneSided_Green Color (0.1334, 1.0, 0.0)",
		"vine tint=%s" % vine_tint)
	var vine_blocker: StaticBody3D = vine.get("_blocker") as StaticBody3D
	var vine_box_ok: bool = false
	if vine_blocker != null:
		var cs: CollisionShape3D = vine_blocker.get_node_or_null("VineBox") as CollisionShape3D
		if cs != null and cs.shape is BoxShape3D:
			var b: BoxShape3D = cs.shape as BoxShape3D
			vine_box_ok = absf(b.size.x - 0.08) < 0.005 and absf(b.size.y - 3.36) < 0.01 and absf(b.size.z - 2.56) < 0.01
	_check(
		vine_box_ok,
		"vine BlockerBox is the authored (4, 128, 168) cm half-extents, thin on local X (Godot Y/Z swap)",
		"vine blocker box wrong",
	)
	_check(not bool(vine.get("active")) and vine_blocker != null and vine_blocker.collision_layer == 0,
		"vine starts hidden and non-solid", "vine initial state wrong")

	var beam: Area3D = beam_scr.new() as Area3D
	get_root().add_child(beam)
	beam.call("configure", beam_rec, defaults, 1)
	beam.transform = _record_transform(beam_rec)
	await process_frame
	# Fresh ward for the wire test: the first instance is already shattered.
	var ward2: Node3D = ward_scr.new() as Node3D
	get_root().add_child(ward2)
	ward2.call("configure", ward_rec, defaults, 1)
	ward2.transform = _record_transform(ward_rec)
	var vine2: Node3D = vine_scr.new() as Node3D
	get_root().add_child(vine2)
	vine2.call("configure", Vector3(30.70, 28.0, -47.1), -PI * 0.5)
	await process_frame
	var beam_len: float = float(beam.get("beam_length_m"))
	_check(absf(beam_len - AUTHORED_BEAM_LENGTH_M) < 0.001, "beam 117 keeps the authored 9.718 m length",
		"beam length=%.4f" % beam_len)
	var trip_count: Array = [0]
	beam.connect("beam_triggered", func(_s: Node) -> void: trip_count[0] += 1)
	beam.call("set_action_targets", [ward2, vine2])
	beam.call("_fire")
	await process_frame
	_check(
		trip_count[0] == 1,
		"beam_triggered contract still fires once per trip",
		"beam_triggered count=%d" % trip_count[0],
	)
	_check(bool(ward2.get("active")) and bool(vine2.get("active")),
		"beam trip activates the ward and seals the green door ward (G5-03)",
		"ward active=%s vine active=%s" % [bool(ward2.get("active")), bool(vine2.get("active"))])
	var vine_blocker2: StaticBody3D = vine2.get("_blocker") as StaticBody3D
	_check(vine_blocker2 != null and vine_blocker2.collision_layer == 16,
		"sealed vine blocks on bit4 (player-only ward layer)", "vine layer=%d" % (vine_blocker2.collision_layer if vine_blocker2 != null else -1))
	var vine_shattered: Array = [0]
	vine2.connect("shattered", func(_s: Node) -> void: vine_shattered[0] += 1)
	vine2.call("shatter", vine2)
	await process_frame
	_check(vine_shattered[0] == 1 and not bool(vine2.get("active")) and vine_blocker2.collision_layer == 0,
		"vine shatter opens the door ward and emits shattered once (G5-04)",
		"vine shattered count=%d active=%s" % [vine_shattered[0], bool(vine2.get("active"))])

	# ---- 4. KF29 crimson alarm spotlight ----------------------------------
	var alarm: Node3D = alarm_scr.new() as Node3D
	get_root().add_child(alarm)
	alarm.call("configure", alarm_rec, defaults, 1)
	alarm.transform = _record_transform(alarm_rec)
	await process_frame
	var cone: float = float(alarm.get("cone_deg"))
	var alarm_range: float = float(alarm.get("light_range_m"))
	_check(absf(cone - AUTHORED_ALARM_CONE_DEG) < 0.001 and absf(alarm_range - AUTHORED_ALARM_RANGE_M) < 0.01,
		"alarm eye keeps the authored OuterConeAngle 15 deg / AttenuationRadius 15.33 m",
		"cone=%.2f range=%.3f" % [cone, alarm_range])
	alarm.call("trigger_alarm")
	await process_frame
	# W-2 RELABEL: TatDump BP_MagicAlarm was EXECUTED -- authored rows are
	# SwivelResetTime 2.0/1.0/1.0 + AlarmStimRepeatDelay 10.0; no 6.0 s
	# lockdown-hold row exists. Hold stays STILL_UNVERIFIED (closer:
	# TatDump hold-timer graph / KF29 frame leg).
	var alarm_src: String = FileAccess.get_file_as_string("res://src/devices/alarm_eye.gd")
	_check(alarm_src.find("STILL_UNVERIFIED") >= 0 and alarm_src.find("PORT_DECISION") < 0,
		"W2 alarm_eye.gd lockdown hold labelled STILL_UNVERIFIED (no PORT_DECISION)",
		"alarm_eye STILL_UNVERIFIED label missing / PORT_DECISION present")
	var spot: SpotLight3D = alarm.get_node_or_null("CrimsonAlarmSpot") as SpotLight3D
	_check(spot != null, "alarm spawns the crimson spotlight node (V1-07)",
		"no CrimsonAlarmSpot under the authored stairwell alarm eye")
	if spot != null:
		var col: Color = spot.light_color
		var spot_dir: Vector3 = -spot.global_transform.basis.z
		# Probe (Wave-4 closure): pin the authored envelope + aim relative to
			# _forward() (the single detection vector), not a recomposed
			# Basis(UP, offset) — Godot Basis(Vector3.UP, a) rotates opposite
			# to the node's yaw composition, so the recomposed expectation
			# mirrored the offset sign (15 deg the wrong way).
		var alarm_xf: Transform3D = _record_transform(alarm_rec)
		var authored_fwd: Vector3 = alarm_xf.basis.x.normalized()
		var half_swivel: float = deg_to_rad(float(alarm.get("swivel_angle_deg")) * 0.5)
		var offset: float = float(alarm.call("_effective_offset_rad"))
		var expected_dir: Vector3 = alarm.call("_forward") as Vector3
		_check(absf(authored_fwd.y + 1.0) < 0.001,
			"authored alarm-eye forward is straight down (register record basis)",
			"authored forward=%s" % authored_fwd)
		_check(absf(half_swivel - deg_to_rad(15.0)) < 0.001,
			"authored swivel half-angle = 15 deg (_swivelAngle 30 at the variant root)",
			"half=%.2f deg" % rad_to_deg(half_swivel))
		_check(absf(offset) <= half_swivel + 0.0001,
			"crimson spot stays inside the authored 30 deg sweep envelope",
			"offset=%.2f deg envelope=%.2f deg" % [rad_to_deg(offset), rad_to_deg(half_swivel)])
		_check(spot_dir.distance_to(expected_dir) < 0.001,
			"spot aims along the authored alarm-eye forward rotated by the swivel offset",
			"spot dir=%s expected=%s offset=%.2f deg" % [
				spot_dir,
				expected_dir,
				rad_to_deg(offset),
			])
		_check(absf(col.r - KF29_ALARM_COLOR.r) < 0.001 and absf(col.g - KF29_ALARM_COLOR.g) < 0.001 and absf(col.b - KF29_ALARM_COLOR.b) < 0.001,
			"crimson colour = (1.0, 0.07, 0.05) [KF29 approximation]", "alarm colour=%s" % col)
		_check(absf(spot.light_energy - KF29_ALARM_ENERGY) < 0.001,
			"crimson energy = 4.5 [KF29 approximation, capped]", "alarm energy=%.2f" % spot.light_energy)
		_check(spot.spot_range >= AUTHORED_ALARM_RANGE_M - 0.01 and absf(spot.spot_angle - 32.0) < 0.001,
			"spot range uses the authored 15.33 m; angle is the documented KF29 32 deg wash",
			"spot range=%.2f angle=%.1f" % [spot.spot_range, spot.spot_angle])
	alarm.call("reset_alarm")
	await process_frame
	_check(alarm.get_node_or_null("CrimsonAlarmSpot") == null, "alarm reset frees the crimson spotlight",
		"spot survived reset_alarm")
	# Swivel at rest: the aim must be exactly the authored forward (no residual
	# tilt). Independent pin of the spot direction with the sweep disabled.
	alarm.set("swivel_seconds", 0.0)
	alarm.call("trigger_alarm")
	await process_frame
	var fixed_spot: SpotLight3D = alarm.get_node_or_null("CrimsonAlarmSpot") as SpotLight3D
	var fixed_fwd: Vector3 = _record_transform(alarm_rec).basis.x.normalized()
	var fixed_dir: Vector3 = -fixed_spot.global_transform.basis.z if fixed_spot != null else Vector3.ZERO
	_check(fixed_spot != null and fixed_dir.distance_to(fixed_fwd) < 0.001,
		"with the swivel at rest the spot is exactly the authored forward",
		"spot dir=%s authored=%s" % [fixed_dir, fixed_fwd])
	alarm.call("reset_alarm")
	await process_frame

	# ---- 5. HUD status icon (UI5-06) --------------------------------------
	var hud_scr: GDScript = load(HUD_SCRIPT) as GDScript
	var hud_has_api: bool = hud_scr != null \
		and hud_scr.can_instantiate() \
		and _has_method(hud_scr, "set_status_icon") \
		and _has_method(hud_scr, "clear_status_icon") \
		and _has_method(hud_scr, "status_icon_state")
	_check(hud_has_api, "HUD exposes set/clear/status_icon_state (UI5-06)",
		"HUD status icon API missing")
	var icon: Control = status_scr.new() as Control
	get_root().add_child(icon)
	await process_frame
	icon.call("show_icon", "jaw_trap", 8.0)
	var icon_state: Dictionary = icon.call("state") as Dictionary
	# KF28 second icon: the orange-arc unconscious head raises on the same ring
	# contract with a distinct kind colour and no mesh viewport (no authored
	# meshes exist for it: ring + glyph only, never a jaw render).
	icon.call("show_icon", "unconscious", 8.0)
	var un_state: Dictionary = icon.call("state") as Dictionary
	var un_ring: Color = icon.call("ring_color") as Color
	icon.call("show_icon", "jaw_trap", 8.0)
	var jaw_ring: Color = icon.call("ring_color") as Color
	_check(bool(icon_state.get("active", false)) and bool(icon_state.get("visible", false)) \
		and absf(float(icon_state.get("duration", 0.0)) - 8.0) < 0.001 \
		and str(icon_state.get("kind", "")) == "jaw_trap" \
		and bool(un_state.get("active", false)) and str(un_state.get("kind", "")) == "unconscious" \
		and not bool(un_state.get("mesh_viewport", true)) \
		and un_ring == Color(0.96, 0.55, 0.20, 1.0) \
		and jaw_ring == Color(0.92, 0.93, 0.98, 1.0),
		"status icon raises jaw-trap (8 s ring) and the orange unconscious KF28 kind with no mesh viewport",
		"status icon state=%s unconscious=%s rings=%s/%s" % [
			str(icon_state),
			str(un_state),
			str(jaw_ring),
			str(un_ring),
		])
	icon.call("clear_icon")
	_check(not bool((icon.call("state") as Dictionary).get("active", true)), "status icon clears",
		"status icon did not clear")

	# ---- 6. Mission wiring presence ---------------------------------------
	var mission_scr: GDScript = load(MISSION_SCRIPT) as GDScript
	var mission_ok: bool = mission_scr != null \
		and _has_method(mission_scr, "_spawn_foyer_lockdown") \
		and _has_method(mission_scr, "_tick_foyer_lockdown") \
		and _has_method(mission_scr, "_complete_foyer_lockdown_break") \
		and str(mission_scr.get_script_constant_map().get("FOYER_WARD_ID", "")) == WARD_ID \
		and str(mission_scr.get_script_constant_map().get("FOYER_BEAM_ID", "")) == BEAM_ID \
		and str(mission_scr.get_script_constant_map().get("FOYER_ALARM_ID", "")) == ALARM_ID
	_check(mission_ok, "mission controller wires the authored ward/beam/alarm ids and lockdown hooks",
		"mission lockdown wiring missing")

	# ---- 7. Alarm-eye sight origin: authored 1.0 m POV offset (#123) ------
	# Every alarm_eye variant authors perception.PointOfViewBackwardOffset =
	# 100 cm -> metric.pov_backward_m = 1.0; the eye used to test its FOV cone
	# from a hardcoded 0.6 m that matched no authored row. This pins the table
	# read plus a cone-edge target that sits inside the FOV from the authored
	# 1.0 m origin but outside it from the old 0.6 m origin.
	var eye_variants: Dictionary = (
		(defaults.get("alarm_eye", {}) as Dictionary).get("variants", {})) as Dictionary
	var eye_pov_all_ok: bool = not eye_variants.is_empty()
	var eye_pov_detail: String = "empty variants"
	for eye_cls_v: Variant in eye_variants.keys():
		var eye_vm: Dictionary = ((eye_variants[eye_cls_v] as Dictionary).get("metric", {})) as Dictionary
		if not is_equal_approx(float(eye_vm.get("pov_backward_m", -1.0)), AUTHORED_ALARM_POV_M):
			eye_pov_all_ok = false
			eye_pov_detail = "%s pov_backward_m=%s" % [
				str(eye_cls_v),
				str(eye_vm.get("pov_backward_m")),
			]
			break
	_check(eye_pov_all_ok,
		"all %d alarm_eye variants author pov_backward_m = 1.0 m (#123)" % eye_variants.size(),
		"alarm_eye POV row wrong: %s" % eye_pov_detail)
	var alarm_edge: Node3D = alarm_scr.new() as Node3D
	get_root().add_child(alarm_edge)
	alarm_edge.call("configure", alarm_rec, defaults, 1)
	alarm_edge.global_position = Vector3(0.0, 0.0, 900.0)
	alarm_edge.set("swivel_seconds", 0.0) # identity basis: forward is +X, no sweep
	await process_frame
	var eye_origin: float = float(alarm_edge.get("sight_origin_height_m"))
	_check(is_equal_approx(eye_origin, AUTHORED_ALARM_POV_M),
		"eye reads the authored 1.0 m POV offset (sight_origin_height_m), not 0.6",
		"sight_origin_height_m=%.3f" % eye_origin)
	# LongRange_Narrow: 10 deg half-FOV. At 12 m out, an aim point 9 deg above
	# the 1.0 m eye point is inside the cone, but the same point sits 10.85 deg
	# above the old 0.6 m origin — outside. body_aim_point aims at 0.7 x the
	# 1.78 m standing height over the target feet (device_geometry.gd).
	var geo_scr: GDScript = load("res://src/devices/device_geometry.gd") as GDScript
	var edge_aim_above_origin: float = 12.0 * tan(deg_to_rad(9.0))
	var edge_target: Node3D = Node3D.new()
	get_root().add_child(edge_target)
	edge_target.global_position = Vector3(12.0,
		AUTHORED_ALARM_POV_M + edge_aim_above_origin - 0.7 * 1.78, 900.0)
	await process_frame
	var edge_aim: Vector3 = geo_scr.call("body_aim_point", edge_target) as Vector3
	var edge_seen: bool = bool(alarm_edge.call("_sees", edge_target))
	var edge_msg: String = (
		"cone-edge 9 deg seen from 1.0 m (aim_y=%.3f; missed from 0.6 m)" % edge_aim.y)
	_check(edge_seen, edge_msg,
		"edge target not seen from the authored origin")
	# Negative control: 15 deg above the authored origin is outside either cone.
	var out_target: Node3D = Node3D.new()
	get_root().add_child(out_target)
	out_target.global_position = Vector3(12.0,
		AUTHORED_ALARM_POV_M + 12.0 * tan(deg_to_rad(15.0)) - 0.7 * 1.78, 900.0)
	await process_frame
	var out_seen: bool = bool(alarm_edge.call("_sees", out_target))
	_check(not out_seen, "15 deg control target is outside the cone (no always-see)",
		"control target wrongly seen")
	edge_target.queue_free()
	out_target.queue_free()
	alarm_edge.queue_free()
	await process_frame

	# ---- 8. Authored shards on the loaded Guildhall ------------------------
	var loader_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	var ll: Node = loader_scr.new()
	get_root().add_child(ll)
	var level_root: Node3D = Node3D.new()
	get_root().add_child(level_root)
	var expected_shards: int = _count_ward_shards_in_level(LEVEL_PATH)
	var load_res: Dictionary = await ll.call(
		"load_sublevels_async",
		[LEVEL_PATH],
		level_root,
		null,
		96,
		true,
	)
	var ward_shards: Array = get_nodes_in_group("ward_shards")
	var hidden_count: int = 0
	for s_v: Variant in ward_shards:
		if s_v is Node3D and not (s_v as Node3D).visible:
			hidden_count += 1
	_check(expected_shards > 0 and ward_shards.size() == expected_shards,
		"Guildhall_Gameplay loads all %d authored SM_BlockerWard shard instances" % expected_shards,
		"ward_shards group=%d expected=%d (load spawned=%d)" % [
			ward_shards.size(),
			expected_shards,
			int(load_res.get("ward_shard_spawned", -1)),
		])
	_check(hidden_count == ward_shards.size(),
		"every authored ward shard starts hidden (no always-on ward)",
		"hidden=%d/%d" % [hidden_count, ward_shards.size()])
	# Pair the loaded shards through the real device layer.
	var layer: Node3D = layer_scr.new() as Node3D
	get_root().add_child(layer)
	var spawned: int = int(layer.call("spawn_for_map", "guildhall", null, 1))
	var total_shards: int = int(layer.get("ward_shards_total"))
	var adopted_shards: int = int(layer.get("ward_shards_adopted"))
	# #42: one exact-duplicate turret record (BP_SecurityTurret_C_186, 0.05 m
	# from _184, identical basis/class) is now deduped in device_layer:
	# 900 authored records -> 899 spawned.
	_check(spawned == 899 and int(layer.call("family_count", "ward_blocker")) == 36,
		"device census: 899 devices (#367 vault + #42 turret dedup), 36 ward blockers",
		"spawned=%d ward_blocker=%d" % [spawned, int(layer.call("family_count", "ward_blocker"))])
	_check(total_shards == expected_shards and adopted_shards == total_shards,
		"device layer pairs every loaded shard: %d/%d" % [adopted_shards, expected_shards],
		"paired=%d/%d loaded=%d" % [adopted_shards, total_shards, expected_shards])
	var foyer_ward: Node = layer.call("get_device", WARD_ID) as Node
	var foyer_shards: int = (foyer_ward.get("authored_shards") as Array).size() if foyer_ward != null else -1
	_check(foyer_shards == AUTHORED_WARD_SHARDS,
		"foyer archway ward (C_31) owns its authored %d-shard cluster" % AUTHORED_WARD_SHARDS,
		"foyer ward shards=%d" % foyer_shards)
	if foyer_ward != null:
		var any_visible: bool = false
		for s_v: Variant in (foyer_ward.get("authored_shards") as Array):
			if s_v is Node3D and (s_v as Node3D).visible:
				any_visible = true
		_check(not any_visible, "foyer ward shards stay hidden before the beam trip (KF28 gate)",
			"foyer ward shards visible before activation")
		foyer_ward.call("activate")
		await process_frame
		var visible_after: int = 0
		for s_v: Variant in (foyer_ward.get("authored_shards") as Array):
			if s_v is Node3D and (s_v as Node3D).visible:
				visible_after += 1
		_check(visible_after == AUTHORED_WARD_SHARDS,
			"beam/activation shows the foyer ward's authored shard cluster",
			"visible=%d/%d" % [visible_after, AUTHORED_WARD_SHARDS])
		foyer_ward.call("shatter", foyer_ward)
		await process_frame
		var visible_shatter: int = 0
		for s_v: Variant in (foyer_ward.get("authored_shards") as Array):
			if s_v is Node3D and (s_v as Node3D).visible:
				visible_shatter += 1
		_check(visible_shatter == 0, "foyer ward shatter hides the authored cluster (G5-04)",
			"visible after shatter=%d" % visible_shatter)
	layer.call("clear_spawned")
	level_root.queue_free()
	ll.queue_free()

	# ---- 8. Slow-ward veil tint is authored (#146) ----------------------
	var slow_rec: Dictionary = rec_by_id.get(SLOW_WARD_ID, {}) as Dictionary
	_check(not slow_rec.is_empty(), "authored slow ward record present",
		"missing slow ward record in devices_runtime.json")
	if not slow_rec.is_empty():
		var slow_ward: Node3D = ward_scr.new() as Node3D
		# Configure before entering the tree (the device_layer order):
		# _ready() builds visuals from the default blocker mode, so an
		# add_child-first order would poison a slow ward and leave _veil null.
		slow_ward.call("configure", slow_rec, defaults, 1)
		get_root().add_child(slow_ward)
		await process_frame
		_check(str(slow_ward.get("mode")) == "slow", "slow record builds a slow-mode ward",
			"slow ward mode=%s" % str(slow_ward.get("mode")))
		var veil: MeshInstance3D = slow_ward.get("_veil") as MeshInstance3D
		var veil_mat: ShaderMaterial = veil.material_override as ShaderMaterial if veil != null else null
		var veil_color: Color = veil_mat.get_shader_parameter("ward_color") as Color if veil_mat != null else Color.BLACK
		_check(veil_mat != null and veil_mat.shader != null,
			"slow ward builds the WardVeil with the ward shader",
			"slow WardVeil/material missing")
		# Standing curtain (#118): same QuadMesh + 90 deg yaw convention as
		# the vine veil; the veil spans the zone depth (Z) by height (Y).
		_check(veil != null and veil.mesh is QuadMesh,
			"slow veil is a standing QuadMesh curtain, never a flat PlaneMesh (#118)",
			"slow veil mesh class wrong")
		var slow_quad: QuadMesh = null
		if veil != null and veil.mesh is QuadMesh:
			slow_quad = veil.mesh as QuadMesh
		var slow_zone: Vector3 = slow_ward.get("zone_size_m") as Vector3
		_check(slow_quad != null and absf(slow_quad.size.x - maxf(slow_zone.z, 0.2)) < 0.001 \
			and absf(slow_quad.size.y - maxf(slow_zone.y, 0.2)) < 0.001,
			"slow veil spans the authored zone depth by height",
			"slow veil size wrong")
		_check(veil != null and absf(veil.rotation.y - PI * 0.5) < 0.001 \
			and (veil.position - (slow_ward.get("zone_center_m") as Vector3)).length() < 0.001,
			"slow veil stands in the local ZY plane at the zone centre",
			"slow veil transform wrong")
		_check(absf(veil_color.r - AUTHORED_SLOW_VEIL.r) < 0.001 \
			and absf(veil_color.g - AUTHORED_SLOW_VEIL.g) < 0.001 \
			and absf(veil_color.b - AUTHORED_SLOW_VEIL.b) < 0.001 \
			and absf(veil_color.a - AUTHORED_SLOW_VEIL.a) < 0.001,
			"slow veil tint is authored MI_WardZone_Slow (1.0, 0.0746, 0.9817, 0.2), not the invented mauve",
			"slow veil tint=%s" % veil_color)
		var slow_mat: Dictionary = mats_doc.get(
			"/Game/Art/Effects/WardZones/MI_WardZone_Slow",
			{},
		) as Dictionary
		var slow_vecs: Dictionary = slow_mat.get("vectors", {}) as Dictionary
		var slow_authored: Array = slow_vecs.get("Color", []) as Array
		var slow_row_ok: bool = slow_authored.size() >= 4 \
			and absf(float(slow_authored[0]) - AUTHORED_SLOW_VEIL.r) < 0.001 \
			and absf(float(slow_authored[1]) - AUTHORED_SLOW_VEIL.g) < 0.001 \
			and absf(float(slow_authored[2]) - AUTHORED_SLOW_VEIL.b) < 0.001
		_check(slow_row_ok, "materials.json MI_WardZone_Slow Color RGB still governs the veil pin",
			"MI_WardZone_Slow Color=%s" % str(slow_authored))
		var slow_opacity: float = float((slow_mat.get("params", {}) as Dictionary).get("NotStealthyOpacity", -1.0))
		_check(absf(slow_opacity - AUTHORED_SLOW_VEIL.a) < 0.001,
			"materials.json MI_WardZone_Slow NotStealthyOpacity 0.2 still governs the veil alpha",
			"MI_WardZone_Slow NotStealthyOpacity=%s" % slow_opacity)

	# ---- 9. Vine line-mask orientation (TAT-2 #145) ----------------------
	# The authored T_DoorWard_Lines.png is sparse white on transparent black
	# (alpha mean ~0.05) and sits in the UE opacity slot of
	# MI_DoorWard_OneSided_Green, so bright = present: the shader must read
	# luminance directly, exactly like the glyph branch on the same veil.
	var vine_shader: Shader = load(VINE_SHADER_PATH) as Shader
	_check(vine_shader != null and vine_shader.get_code() != "",
		"vine-lock shader loads headless (parse-level compile pin)",
		"tat_vine_lock.gdshader failed to load")
	var vine_src: String = _read_text(VINE_SHADER_PATH)
	_check(not vine_src.is_empty() and vine_src.find("1.0 - dot") < 0,
		"vine-lock shader has no `1.0 -` luminance inversion",
		"vine-lock shader still inverts a mask branch")
	var lines_direct: bool = vine_src.find("float lines_a = dot(texture(lines_tex") >= 0 \
		and vine_src.find("float lines_b = dot(texture(lines_tex") >= 0
	var glyph_direct: bool = vine_src.find("float glyph_a = dot(texture(glyph_tex") >= 0 \
		and vine_src.find("float glyph_b = dot(texture(glyph_tex") >= 0
	_check(lines_direct and glyph_direct,
		"lines and glyph masks share one orientation: plain luminance (bright = present)",
		"lines_direct=%s glyph_direct=%s" % [lines_direct, glyph_direct])
	var vine_mi: Dictionary = (_load_json(MATERIALS_PATH).get(VINE_MI_PATH, {})) as Dictionary
	var vine_texs: Dictionary = vine_mi.get("texs", {}) as Dictionary
	_check(str(vine_texs.get("opacity", "")).ends_with("/T_DoorWard_Lines.png") \
		and str(vine_texs.get("albedo", "")).ends_with("/T_DoorWard_Glyph_Hand.png"),
		"authored MI_DoorWard_OneSided_Green: lines in opacity, glyph in albedo (bright = present)",
		"vine MI texs=%s" % str(vine_texs))

	# ---- 10. Vine contact trigger is overlap-only (TAT-2 #119) ------------
	# The authored BlockerBox is an 8 cm slab: the old 1.0 m plane-centre
	# radius shattered from across the doorway (or a floor above/below).
	# Contact is segment-vs-slab overlap in the vine's local frame, so only
	# pressing into the solid barrier accrues the shatter dwell.
	var vine3: Node3D = vine_scr.new() as Node3D
	get_root().add_child(vine3)
	vine3.call("configure", Vector3.ZERO, 0.0)
	var dummy: Node3D = Node3D.new()
	get_root().add_child(dummy)
	vine3.call("set_player", dummy)
	vine3.call("activate")
	await process_frame
	dummy.global_position = Vector3(0.5, 0.0, 0.0)
	for _i: int in range(5):
		vine3.call("tick", 0.1)
	_check(bool(vine3.get("active")),
		"0.5 m behind the plane never shatters (proximity is not contact)",
		"vine shattered from proximity")
	_check(absf(float(vine3.get("impact_seconds"))) < 0.000001,
		"proximity resets the press dwell instead of accumulating it",
		"proximity dwell=%s" % float(vine3.get("impact_seconds")))
	var pressed_shattered: Array = [0]
	vine3.connect("shattered", func(_s: Node) -> void: pressed_shattered[0] += 1)
	dummy.global_position = Vector3.ZERO
	for _j: int in range(5):
		vine3.call("tick", 0.1)
	_check(pressed_shattered[0] == 1 and not bool(vine3.get("active")),
		"a body pressed on the plane shatters after the 0.35 s dwell",
		"pressed shattered=%d active=%s" % [pressed_shattered[0], bool(vine3.get("active"))])

	# ---- 11. QA arcane-ward veil is a standing QuadMesh curtain (#118) ----
	var vfx_scr: GDScript = load("res://src/core/vfx_manager.gd") as GDScript
	var vfx: RefCounted = vfx_scr.new() as RefCounted
	var arcane_parent: Node3D = Node3D.new()
	get_root().add_child(arcane_parent)
	await process_frame
	var arcane: Node3D = vfx.call(
		"spawn_arcane_ward",
		arcane_parent,
		Vector3.ZERO,
		0.0,
		2.2,
		2.6,
		0.0,
	) as Node3D
	await process_frame
	var arcane_veil: MeshInstance3D = null
	if arcane != null:
		arcane_veil = arcane.get_node_or_null("WardVeil") as MeshInstance3D
	_check(arcane_veil != null and arcane_veil.mesh is QuadMesh,
		"arcane-ward veil is a QuadMesh, never a flat PlaneMesh (#118)",
		"arcane veil mesh class wrong")
	var arcane_quad: QuadMesh = null
	if arcane_veil != null and arcane_veil.mesh is QuadMesh:
		arcane_quad = arcane_veil.mesh as QuadMesh
	_check(arcane_quad != null and arcane_veil != null \
		and absf(arcane_quad.size.x - 2.2) < 0.001 \
		and absf(arcane_quad.size.y - 2.6) < 0.001 \
		and absf(arcane_veil.position.y - 1.3) < 0.001,
		"arcane-ward veil is the standing 2.2 x 2.6 m curtain at half height",
		"arcane veil size/position wrong")
	arcane_parent.queue_free()

	_finish()


func _finish() -> void:
	await process_frame
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		# Audio playbacks are released by the audio thread after the player is
		# freed; 2 frames left Ogg playback refs alive at exit.
		for _i: int in range(8):
			await process_frame
	if fails == 0:
		print("P1_WARD PASS checks=", checks)
		quit(0)
	else:
		printerr("P1_WARD FAIL fails=", fails, " checks=", checks)
		quit(1)


func _has_method(scr: GDScript, name: String) -> bool:
	for m: Dictionary in scr.get_script_method_list():
		if str(m.get("name", "")) == name:
			return true
	return false


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("[p1-ward] missing ", path)
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		push_error("[p1-ward] missing ", path)
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _record_transform(rec: Dictionary) -> Transform3D:
	var geo: GDScript = load("res://src/devices/device_geometry.gd") as GDScript
	if geo == null:
		return Transform3D.IDENTITY
	return geo.call("transform_from_record", rec) as Transform3D


## Count the authored SM_BlockerWard instances in the generated level payload
## (the loader's own input), not a hardcoded number.
func _count_ward_shards_in_level(path: String) -> int:
	var level: Dictionary = _load_json(path)
	var n: int = 0
	for m_v: Variant in (level.get("meshes", []) as Array):
		if m_v is Dictionary:
			var mp: String = str((m_v as Dictionary).get("mesh", "")).to_lower()
			if mp.contains("/sm_blockerward_"):
				n += 1
	return n


func _dummy_shard(name: String) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = name
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.2, 3.0, 0.2)
	mi.mesh = mesh
	mi.visible = false
	return mi
