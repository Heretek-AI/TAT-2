class_name CivilianNPC
extends CharacterBody3D
## Ambient civilian spawned from BP_MissionSpawner_Civilian_C markers. Real
## body/head skeletal meshes (see spawners.json civilian_meshes), generic
## MM_Unarmed_* locomotion retargeted by bone name through
## animation_library.gd, simple wander around the spawn point.
##
## W8 (RE-I-09): the shipped civilian is not a wander loop. `AIC_Civilian`
## authors its own sight config (`TATAISenseConfig_Sight_0`, 4 escalation rows:
## Fresh 1500/2000 cm 50 deg half-angle, Mindful 2000/2500, Vigilant 2500/3000),
## `DA_DetectionSettings_Civilian` its own detection ramps, `CT_AIStats`
## CivilianBaseHealth 40 / CivilianKnockoutDuration 60 s, and `ST_Civilian`
## (73 states) drives React to Intruder -> Flee -> Cower with
## `ST_TriggerFlee_Civilian` (17) and `ST_Subtree_Flee` (32). The port now runs:
##   WANDER -> (sees the thief OR hears a Heavy authored stimulus) -> FLEE
##          -> COWER -> WANDER (after a cooldown)
## with the authored `NPC.Yelp` (25 m) on sight and `NPC.CallForHelp` (30 m) once
## while fleeing, both real `DT_HearingStimProperties` rows, so a witness is what
## makes noise in the world instead of doing nothing.
##
## Still not implemented (honest list, not silence): clue giving
## (`ST_ClueGiving`), the EQS cower-point search (`EQS_FindCivilianCowerPoint`),
## the civ VO lines, and the `DA_DetectionSettings_Civilian` ramp values (the
## port uses one sight gate, not a staged detection meter). Those need a
## producer plus a civilian state machine; the label is in the team report.
##
## Physics: a capsule on Godot layer 4 (bit 8) means AI sight/hurt queries can hit
## them, while the player mask 1|4 never touches layer 8 and the world on layer 1
## still grounds the civilian.
##
## Authored civilian speeds (BP_NPC_Base CharMoveComp; BP_CivilianBase
## inherits the delta, so the cook omits MaxWalkSpeed on the civilian CDO):
##   WALK_SPEED_M_S  = 2.0 m/s (MaxWalkSpeed 200 cm/s).
##   FLEE_SPEED_M_S  = 4.25 m/s (MaxWalkSpeed 200 + SprintSpeedIncrementBase 225
##   + Forward 0, same increment rule as the player).
##   No CivFemale clips exist in the animation manifest, so female civilians
##   use the same generic MM_Unarmed_* clips; when a clip shares no bones
##   with the civilian skeleton it is skipped and the civilian holds rest
##   pose with a procedural position bob.
##
## W10-A2: the body/head GLBs face +Z while this actor's forward is -Z (see
## _build_meshes), and the two GLBs are dressed separately because they carry
## different authored slot lists (body 3, female head 6, male head 7). Sight uses
## the authored frustum from `SightModel.eye_position()` but the occlusion ray
## leaves `SightModel.head_position()`.

const AnimLib := preload("res://src/core/animation_library.gd")
const HearingData := preload("res://src/ai/hearing_data.gd")
const HearingOcclusion := preload("res://src/ai/hearing_occlusion.gd")
const WeatherProfile := preload("res://src/core/weather_profile.gd")
const SightModel := preload("res://src/ai/sight_model.gd")
const SurfaceResolver := preload("res://src/stealth/surface_resolver.gd")
const NavSteering := preload("res://src/ai/nav_steering.gd")
## Standalone prop material binding (W10-A2): the civilian GLBs ship no images,
## so an unbound body/head renders the glTF default white.
const LevelLoaderScript := preload("res://src/core/level_loader.gd")
## C7-2 sight-ray mask (mirrors guard_ai.SIGHT_MASK): layer 1 world +
## layers 2/4 bodies + layer 32 QueryOnly geometry (HidingSpot hedges,
## level_loader QUERY_ONLY_LAYER=32). Civilians must not see through
## authored hedges either.
const SIGHT_MASK: int = 1 | 2 | 4 | 32
## Authored: BP_NPC_Base CharMoveComp.MaxWalkSpeed = 200 cm/s = 2.0 m/s.
const WALK_SPEED_M_S: float = 2.0
## Authored: BP_NPC_Base CharMoveComp sprint = 200 + 225 + 0 = 425 cm/s = 4.25 m/s.
const FLEE_SPEED_M_S: float = 4.25
## HARD_LIMIT: no authored wander radius (grep WanderRadius in extracted/json = 0 hits); port
## decision.
const WANDER_RADIUS_M: float = 6.0
const IDLE_MIN_S: float = 2.0
const IDLE_MAX_S: float = 5.0
const ARRIVE_DIST_M: float = 0.4
const STUCK_TIMEOUT_S: float = 8.0
const MAX_TARGET_ATTEMPTS: int = 8
## Authored hearing sense (AIC_Civilian TATAISenseConfig_Hearing.HearingRange
## 2500 cm = 25.0 m, the same authored value as the guard HearingRange in
## guard_ai.json). The hear radius below is the authored stim MaxRange x the
## record surface multiplier, capped by this range x the listener-side weather
## x perception multiplier -- the same stack guard_ai._hear applies.
const CIVILIAN_HEARING_RANGE_M: float = 25.0
## Authored query-mask accept-all (guard hearing_query_mask default 127; every
## civilian-relevant authored row carries 127 and the footstep rows carry 30,
## which still shares a bit with 127). A test may pin a narrower mask to prove
## the gate; the default hears exactly what the authored rows allow.
const CIVILIAN_HEARING_QUERY_MASK: int = 127
## W7H indoor weather scope, same authored rule as the guard listener (a
## straight-up ceiling probe, throttled; see guard_ai WEATHER_SCOPE_*).
const CIVILIAN_WEATHER_SCOPE_PROBE_SEC: float = 1.0
const CIVILIAN_WEATHER_SCOPE_MOVE_M: float = 2.0
## Authored civilian stats (CT_AIStats CivilianBaseHealth / CivilianKnockoutDuration).
const CIVILIAN_MAX_HP: float = 40.0
const CIVILIAN_KNOCKOUT_S: float = 60.0
const CIVILIAN_REGEN_PER_S: float = 5.0
## Behaviour timings. The authored state tree owns the structure (React to
## Intruder -> Flee Behavior -> In Smoke/Unconscious); the durations are port
## tuning with no authored seconds, so they are named here, not scattered.
const SIGHT_INTERVAL_S: float = 0.25
const FLEE_SECONDS: float = 6.0
const COWER_SECONDS: float = 8.0
const CALM_COOLDOWN_S: float = 20.0
const CALL_HELP_DELAY_S: float = 1.5
const STATE_WANDER: String = "wander"
const STATE_FLEE: String = "flee"
const STATE_COWER: String = "cower"
const STATE_DOWNED: String = "downed"

enum Mode {
	WANDER,
	FLEE,
	COWER,
	DOWNED,
}

## Generic clips (manifest-verified names). IdleBreak_Fidget is the only
## non-pose generic idle in the MM_Unarmed set; the AO_CC entries are
## two-frame aim poses, not locomotion idles.
const IDLE_CLIP: String = "MM_Unarmed_IdleBreak_Fidget"
const WALK_CLIP: String = "MM_Unarmed_Walk_Fwd"
# UE-ANIM (Depth-1): authored CivMale state clips (dump-named, in
# anims_manifest 995 entries + anims_meta lengths: knockdown 1.666667 s,
# cower 6.0 s, flee 3.9 s, revive 4.133333 s). DOWNED/COWER previously
# played the upright generic idle (wrong pose, census §6).
const DOWNED_CLIP: String = "AN_CivMale_Knockdown_Prone__Situp_Idle"
const COWER_CLIP: String = "AN_CivMale_Cower_Standing_Idle"
const FLEE_CLIP: String = "AN_CivMale_Flee_F"

## Navmesh queries before the first map sync log an engine ERROR
## ("navigation map query failed ... before first map synchronization").
## The snap is deferred until NavigationServer3D has synced once
## (map iteration id > 0); targets fail open meanwhile. Exactly one loud
## warning is kept for the first pre-sync query that still lands; the rest
## are counted silently via nav_pre_sync_deferred().
static var _nav_pre_sync_warned: bool = false
static var _nav_pre_sync_deferred: int = 0

var body_res_path: String = ""
var head_res_path: String = ""
var wander_center: Vector3 = Vector3.ZERO
var _target: Vector3 = Vector3.ZERO
var _idle_ttl: float = 0.0
var _stuck_ttl: float = 8.0
var _anim_player: AnimationPlayer = null
var _has_anims: bool = false
var _bob_phase: float = 0.0
var _skel: Skeleton3D = null
## Surface census of the last _build_meshes() bind (see material_bind_stats()).
var _material_stats: Dictionary = { "total": 0, "bound": 0, "textured": 0, "default_white": 0 }
## W8 authored civilian behaviour state.
var mode: int = Mode.WANDER
var health: float = CIVILIAN_MAX_HP

## Authored AIC_Civilian escalation row for `sight_row()` (Wave2 Lane B):
## Fresh calm -> Vigilant after the witness/hearing reaction (`_start_flee`)
## -> Mindful stepping back down after cowering / waking knocked out ->
## Fresh once the calm cooldown expires; Drowsy while knocked out. Unknown
## values fall back to Fresh in `sight_row()` / `_set_escalation()`.
const ESCALATION_ROWS: Array[String] = ["Drowsy", "Fresh", "Mindful", "Vigilant"]

var escalation: String = "Fresh"
var mode_timer: float = 0.0
var _sight_timer: float = 0.0
var _calm_cooldown: float = 0.0
var _called_help: bool = false
var _flee_from: Vector3 = Vector3.ZERO
var _nav: NavSteering = NavSteering.new()
var yelps: int = 0
var last_sight_distance_m: float = -1.0
## W6G authored hearing listener state (guard_ai._hear parity). The port
## authors no gameplay tag for Status.Nervous on civilians, so perception_tags
## stays empty (multiplier 1.0) until a system pushes one; the plumbing is
## asserted by the 91l-bis perception case.
var hearing_query_mask: int = CIVILIAN_HEARING_QUERY_MASK
var perception_tags: Array[String] = []
var _weather_sound_carry: float = 1.0
var _weather_indoors: bool = false
var _weather_scope_next_ms: int = 0
var _weather_scope_pos: Vector3 = Vector3.ZERO
## Hearing diagnostics: stimuli refused by acoustic occlusion.
var heard_blocked_by_wall: int = 0


## Must be called before add_child.
## Port-only: Godot pre-add_child assignment of spawner mesh paths and spawn point
func setup(p_body: String, p_head: String, p_spawn: Vector3) -> void:
	body_res_path = p_body
	head_res_path = p_head
	wander_center = p_spawn
	_target = p_spawn


## Port-only: Godot lifecycle wiring (capsule, meshes, nav, hearing)
func _ready() -> void:
	add_to_group("civilians")
	# Godot layer 4 (bit value 8): civilians occupy space for AI sight/hearing
	# ray masks that include layer 8, while the player mask (1|4) still walks
	# through them and their own mask (1) keeps the world grounding them. The
	# capsule was missing entirely, so civilians were ghosts for every physics
	# query. Authored art is ~1.7 m tall; radius 0.35 m, centred at 0.85 m puts
	# the capsule bottom exactly on the civilian origin (floor).
	collision_layer = 8
	collision_mask = 1
	var col := CollisionShape3D.new()
	col.name = "CivilianCollision"
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)
	_build_meshes()
	_pick_new_target()
	_idle_ttl = randf_range(0.5, 2.0)
	_nav.setup(self)
	refresh_weather_sound_carry()
	if NoiseBus != null:
		NoiseBus.noise_record_emitted.connect(_on_noise_record)


## Weather sound carry for this civilian's map (authored Weather.SoundCarry
## row). Same rule as the guard listener: the outdoor side is chosen by the
## civilian's own ceiling probe, not only by the map preset, and the probe is
## throttled (CIVILIAN_WEATHER_SCOPE_PROBE_SEC) and re-runs when the civilian
## has moved. `refresh_weather_sound_carry()` forces a fresh classification
## at spawn and for tests.
## Port-only: forces port weather-scope probe for SoundCarry multiplier
func refresh_weather_sound_carry() -> void:
	_update_weather_scope(true)


## Port-only: throttled ceiling-probe plumbing for port weather scope
func _update_weather_scope(force: bool = false) -> void:
	var now_ms: int = Time.get_ticks_msec()
	var moved: bool = global_position.distance_squared_to(_weather_scope_pos) >= CIVILIAN_WEATHER_SCOPE_MOVE_M * CIVILIAN_WEATHER_SCOPE_MOVE_M
	if not force and not moved and now_ms < _weather_scope_next_ms:
		return
	_weather_scope_next_ms = now_ms + int(CIVILIAN_WEATHER_SCOPE_PROBE_SEC * 1000.0)
	_weather_scope_pos = global_position
	var map_id: String = GameState.active_map_id
	var preset_indoor: bool = WeatherProfile.map_is_indoor(map_id)
	if preset_indoor or not is_inside_tree() or get_world_3d() == null:
		_weather_indoors = preset_indoor
	else:
		_weather_indoors = WeatherProfile.is_indoors_at(
			get_world_3d().direct_space_state,
			global_position + Vector3.UP * 1.2,
			[get_rid()])
	_weather_sound_carry = WeatherProfile.sound_carry_multiplier_for_map(map_id, _weather_indoors)


## The listener side actually used for the current sound-carry row.
## Port-only: accessor for port weather-scope indoor flag
func weather_indoors() -> bool:
	return _weather_indoors


## Port-only: accessor for port weather SoundCarry multiplier
func hearing_weather_multiplier() -> float:
	return _weather_sound_carry


## One listening-side range multiplier: weather sound carry x the shared-config
## perception modifiers for the tags currently on this civilian. Applied once,
## in _on_noise_record; the emitter never applies it.
## Port-only: listener-side weather x perception multiplier plumbing
func hearing_sense_multiplier() -> float:
	var perception: float = HearingData.perception_range_multiplier(
		HearingData.SENSE_HEARING,
		perception_tags,
	)
	return maxf(0.0, _weather_sound_carry * perception)


## Authored civilian sight row (AIC_Civilian): the row for this civilian's
## current escalation state. Falls back to the documented asset values via
## SightModel until T01 extracts them; an unknown escalation falls back to
## the Fresh row.
## Steam: AIC_Civilian TATAISenseConfig_Sight escalation rows
## (extracted/json/AI/Controllers/AIC_Civilian.json)
func sight_row() -> Dictionary:
	var row_name: String = escalation if escalation in ESCALATION_ROWS else "Fresh"
	return SightModel.row("civilian", row_name)


## Set the escalation row, normalised to a known authored row (else Fresh).
## Steam: ATATCharacterAIBase::OnEscalationStateChanged (TAT.hpp:4667)
func _set_escalation(row_name: String) -> void:
	escalation = row_name if row_name in ESCALATION_ROWS else "Fresh"


## Port-only: port Mode-to-string label; no shipped civilian name func
func state_name() -> String:
	match mode:
		Mode.FLEE:
			return STATE_FLEE
		Mode.COWER:
			return STATE_COWER
		Mode.DOWNED:
			return STATE_DOWNED
	return STATE_WANDER


## Port-only: predicate over port Mode enum (FLEE/COWER)
func is_alarmed() -> bool:
	return mode == Mode.FLEE or mode == Mode.COWER


## 40 HP / 60 s knockout (CT_AIStats CivilianBaseHealth, CivilianKnockoutDuration).
## The civilian has no combat role, so damage means "seen a fight" -> down.
## Steam: CT_AIStats CivilianBaseHealth
## (extracted/json/Gameplay/Tuning/CT_AIStats.json)
func take_damage(amount: float, _source: String = "") -> void:
	if mode == Mode.DOWNED:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_enter_downed()


## Port-only: wrapper over take_damage; no shipped knockout func
func take_knockout(dmg: float) -> void:
	take_damage(dmg)


## Steam: CT_AIStats CivilianKnockoutDuration
## (extracted/json/Gameplay/Tuning/CT_AIStats.json)
func _enter_downed() -> void:
	mode = Mode.DOWNED
	mode_timer = CIVILIAN_KNOCKOUT_S
	_set_escalation("Drowsy")
	velocity = Vector3.ZERO
	_play_role("downed" if _anim_player != null and _anim_player.has_animation("downed") else "idle")


## Port-only: port timer-expiry DOWNED->COWER transition; durations are port tuning
func _wake_from_downed() -> void:
	health = CIVILIAN_MAX_HP
	mode = Mode.COWER
	mode_timer = COWER_SECONDS
	_set_escalation("Mindful")


## Port-only: accessor returning stored body/head GLB paths
func civilian_mesh_paths() -> Array[String]:
	var out: Array[String] = []
	if body_res_path != "":
		out.append(body_res_path)
	if head_res_path != "":
		out.append(head_res_path)
	return out


## Port-only: Godot GLB assembly, +Z MeshRoot fix and head grafting sequencing
func _build_meshes() -> void:
	var root := Node3D.new()
	root.name = "MeshRoot"
	add_child(root)
	# W10-A2 measured: the civilian GLBs' front is +Z (the exported Blender/UE
	# rig), while this actor's forward convention is -Z (_face_and_move writes
	# atan2(-dir.x, -dir.z) and _can_see uses -global_transform.basis.z). Every
	# civilian therefore walked and looked backwards. Rotate the shared MeshRoot
	# -- not the CharacterBody3D (the sight cone and movement would turn with
	# it), not one MeshInstance3D (skinning follows the Skeleton3D), and not only
	# the body instance (the grafted head would stay backwards).
	root.rotation.y = PI
	var body_inst: Node = null
	if body_res_path != "" and ResourceLoader.exists(body_res_path):
		var packed := ResourceLoader.load(body_res_path) as PackedScene
		if packed != null:
			body_inst = packed.instantiate()
			root.add_child(body_inst)
	_skel = _find_skeleton(root)
	var head_inst: Node = null
	if head_res_path != "" and ResourceLoader.exists(head_res_path):
		var head_packed := ResourceLoader.load(head_res_path) as PackedScene
		if head_packed != null:
			head_inst = head_packed.instantiate() as Node
			if head_inst != null:
				root.add_child(head_inst)
	# Dress both GLBs after add_child (bind_prop_scene_materials looks up the live
	# level loader in the tree) and before _graft_head_meshes (the head container
	# is freed there). Two binds, one slot list each: the body carries 3 authored
	# slots, the female head 6 and the male head 7. Binding MeshRoot with one path
	# would apply the body list to the head and leave half its surfaces white.
	_material_stats = { "total": 0, "bound": 0, "textured": 0, "default_white": 0 }
	if body_inst != null:
		_bind_materials(body_inst, body_res_path)
	if head_inst != null:
		_bind_materials(head_inst, head_res_path)
	if head_inst != null:
		_graft_head_meshes(head_inst, root)
	if _skel != null:
		_setup_civilian_anims()


## Authored surface census for the last _build_meshes() bind. `total` counts
## every surface on both GLBs, `bound` those that got an authored override,
## `textured` those whose StandardMaterial3D carries an albedo texture, and
## `default_white` those still on the glTF default (no material, or no albedo
## texture with a white albedo colour). A dressed civilian reports
## total == bound == 9, textured == 8, default_white == 0 on the female rig.
## Port-only: diagnostic census of Godot material binds from _build_meshes
func material_bind_stats() -> Dictionary:
	return _material_stats.duplicate()


## Port-only: delegates to level_loader bind and tallies material census
func _bind_materials(scene: Node, glb_path: String) -> void:
	LevelLoaderScript.bind_prop_scene_materials(scene, glb_path)
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s: int in range(mi.mesh.get_surface_count()):
			_material_stats.total += 1
			var override_mat: Material = mi.get_surface_override_material(s)
			if override_mat != null:
				_material_stats.bound += 1
			var effective: Material = override_mat if override_mat != null else mi.get_active_material(s)
			var sm := effective as StandardMaterial3D
			if sm != null:
				if sm.albedo_texture != null:
					_material_stats.textured += 1
				elif _is_white(sm.albedo_color):
					_material_stats.default_white += 1
			elif effective == null:
				_material_stats.default_white += 1


## Port-only: static white-albedo predicate for material census
static func _is_white(c: Color) -> bool:
	return c.r >= 0.99 and c.g >= 0.99 and c.b >= 0.99


## Moves skinned head meshes onto the body skeleton so one AnimationPlayer
## drives both. When no body skeleton exists the head instance is left as
## a static child (rest pose).
## Port-only: Godot graft of head GLB meshes onto body Skeleton3D
func _graft_head_meshes(head_inst: Node, root: Node3D) -> void:
	if _skel == null:
		return
	var meshes: Array[Node] = head_inst.find_children("*", "MeshInstance3D", true, false)
	for m in meshes:
		var mi := m as MeshInstance3D
		var prev_parent := mi.get_parent()
		if prev_parent != null:
			prev_parent.remove_child(mi)
		root.add_child(mi)
		mi.skeleton = mi.get_path_to(_skel)
		_remap_head_skin(mi)
	# Drop the now-empty head container (its own skeleton + player, if any).
	head_inst.queue_free()


## The head GLBs ship a short skeleton whose bone names differ in case from
## the full body skeleton ("Head" vs "head"); grafting the skinned head mesh
## onto the body skeleton would leave those binds unresolvable (engine
## error, collapsed vertices). Remap bind names case-insensitively onto the
## body bones; exact-name binds (e.g. the female heads) are untouched.
## Port-only: case-insensitive skin bind-name remap for exported GLBs
func _remap_head_skin(mi: MeshInstance3D) -> void:
	if mi.skin == null or _skel == null:
		return
	var body_names := {}
	for i in range(_skel.get_bone_count()):
		body_names[_skel.get_bone_name(i).to_lower()] = _skel.get_bone_name(i)
	var skin := mi.skin as Skin
	var needed := false
	for b in range(skin.get_bind_count()):
		var bn := str(skin.get_bind_name(b))
		if _skel.find_bone(bn) < 0 and body_names.has(bn.to_lower()):
			needed = true
			break
	if not needed:
		return
	var dup := skin.duplicate() as Skin
	for b2 in range(dup.get_bind_count()):
		var bn2 := str(dup.get_bind_name(b2))
		if _skel.find_bone(bn2) < 0 and body_names.has(bn2.to_lower()):
			dup.set_bind_name(b2, body_names[bn2.to_lower()])
	mi.skin = dup


## Port-only: recursive Skeleton3D lookup in the port scene tree
func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n as Skeleton3D
	for c in n.get_children():
		var r := _find_skeleton(c)
		if r != null:
			return r
	return null


## Retargets the generic MM_Unarmed idle/walk clips onto the civilian body
## skeleton by bone name. Clips sharing no bones are skipped (the library
## returns null and logs); the civilian then uses rest pose + bob.
## Port-only: Godot retarget of generic/CivMale clips onto civilian rig
func _setup_civilian_anims() -> void:
	# P2 civilian guard-table coupling: the old call passed the guard weapon
	# token ("club"). Civilian locomotion only uses the generic MM_Unarmed
	# retarget below, so pass the civilian token; the core library (read-only)
	# still coerces unknown weapons to its club table, behavior identical.
	var lib = AnimLib.new()
	if not lib.setup("civilian", _skel):
		return
	var idle_anim: Animation = lib._retarget_general(IDLE_CLIP, false, true)
	var walk_anim: Animation = lib._retarget_general(WALK_CLIP, true, true)
	var downed_anim: Animation = lib._retarget_general(DOWNED_CLIP, false, true)
	var cower_anim: Animation = lib._retarget_general(COWER_CLIP, false, true)
	var flee_anim: Animation = lib._retarget_general(FLEE_CLIP, true, true)
	if idle_anim == null and walk_anim == null and downed_anim == null:
		return
	var skel_parent := _skel.get_parent() as Node
	if skel_parent == null:
		return
	_anim_player = AnimationPlayer.new()
	_anim_player.name = "CivilianAnimPlayer"
	skel_parent.add_child(_anim_player)
	_anim_player.root_node = _anim_player.get_path_to(skel_parent)
	var lib_anim := AnimationLibrary.new()
	if idle_anim != null:
		lib_anim.add_animation("idle", idle_anim)
	if walk_anim != null:
		lib_anim.add_animation("walk", walk_anim)
	if downed_anim != null:
		lib_anim.add_animation("downed", downed_anim)
	if cower_anim != null:
		lib_anim.add_animation("cower", cower_anim)
	if flee_anim != null:
		lib_anim.add_animation("flee", flee_anim)
	_anim_player.add_animation_library("", lib_anim)
	_has_anims = true
	_anim_player.play("idle" if lib_anim.has_animation("idle") else "walk")


## Port-only: predicate over port AnimationPlayer/clip setup state
func has_civilian_anims() -> bool:
	return _has_anims and _anim_player != null


## Exact pre-sync deferral count this session (first deferral warns loudly).
## Port-only: diagnostic counter for Godot navmesh pre-sync deferrals
static func nav_pre_sync_deferred() -> int:
	return _nav_pre_sync_deferred


## Steam: ST_Civilian React/Flee/Cower state tree
## (extracted/json/AI/StateTrees/ST_Civilian.json)
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 9.8 * delta
	else:
		velocity.y = 0.0
	# CT_AIStats CivilianBaseHealthRegenRate 5: an unhurt-again civilian recovers.
	if health < CIVILIAN_MAX_HP and mode != Mode.DOWNED:
		health = minf(CIVILIAN_MAX_HP, health + CIVILIAN_REGEN_PER_S * delta)
	var was_calm_cooling: bool = _calm_cooldown > 0.0
	_calm_cooldown = maxf(0.0, _calm_cooldown - delta)
	if was_calm_cooling and _calm_cooldown <= 0.0 and mode == Mode.WANDER:
		# Calm again after the post-cower cooldown: back to the Fresh row. WANDER-only so a stale
		# cooldown cannot replace a newer FLEE/DOWNED escalation (FLEE/COWER/DOWNED never arm the
		# cooldown); calm that remains uninterrupted still resets to Fresh.
		_set_escalation("Fresh")
	_sight_timer -= delta
	if _sight_timer <= 0.0:
		_sight_timer = SIGHT_INTERVAL_S
		_scan_for_thief()
	match mode:
		Mode.DOWNED:
			mode_timer -= delta
			velocity.x = 0.0
			velocity.z = 0.0
			if mode_timer <= 0.0:
				_wake_from_downed()
		Mode.FLEE:
			mode_timer -= delta
			_do_flee(delta)
			if mode_timer <= CALL_HELP_DELAY_S and not _called_help:
				# ST_Subtree_Flee: the civilian calls for help once while running.
				_called_help = true
				NoiseBus.emit_noise(global_position, 30.0, self, "npc_call_help")
			if mode_timer <= 0.0:
				mode = Mode.COWER
				mode_timer = COWER_SECONDS
				_play_role("cower" if _anim_player.has_animation("cower") else "idle")
		Mode.COWER:
			mode_timer -= delta
			velocity.x = 0.0
			velocity.z = 0.0
			_play_role("cower" if _anim_player.has_animation("cower") else "idle")
			_rest_bob(delta)
			if mode_timer <= 0.0:
				mode = Mode.WANDER
				_calm_cooldown = CALM_COOLDOWN_S
				if escalation == "Vigilant":
					_set_escalation("Mindful")
				_pick_new_target()
		_:
			_do_wander(delta)
	move_and_slide()


## Calm wander loop (the pre-W8 behaviour, unchanged except for the nav helper).
## Port-only: port wander loop; no authored wander radius recovered
func _do_wander(delta: float) -> void:
	if _idle_ttl > 0.0:
		_idle_ttl -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_play_role("idle")
		_rest_bob(delta)
		if _idle_ttl <= 0.0:
			_pick_new_target()
		return
	var to: Vector3 = _target - global_position
	to.y = 0.0
	if to.length() < ARRIVE_DIST_M:
		_idle_ttl = randf_range(IDLE_MIN_S, IDLE_MAX_S)
		_pick_new_target()
		_play_role("idle")
		return
	_stuck_ttl -= delta
	if _stuck_ttl <= 0.0:
		_idle_ttl = randf_range(0.5, 1.5)
		_pick_new_target()
		_play_role("idle")
		return
	_face_and_move(_nav.step_towards(_target), WALK_SPEED_M_S, delta)
	_play_role("walk")
	_rest_bob(delta)


## FLEE: run directly away from the threat, with the same navigation helper.
## Steam: ST_Subtree_Flee flee behaviour
## (extracted/json/AI/StateTrees/SubTrees/ST_Subtree_Flee.json)
func _do_flee(delta: float) -> void:
	var away: Vector3 = global_position - _flee_from
	away.y = 0.0
	if away.length() < 0.1:
		away = global_transform.basis.z
	var target: Vector3 = global_position + away.normalized() * 4.0
	_face_and_move(_nav.step_towards(target), FLEE_SPEED_M_S, delta)
	_play_role("flee" if _anim_player.has_animation("flee") else "walk")


## Port-only: Godot velocity/facing helper over nav_steering output
func _face_and_move(dir: Vector3, speed: float, delta: float) -> void:
	# Issue #89 fail closed: a ZERO steer from `nav_steering` means the
	# degraded straight line is blocked by a wall / closed door / blocking
	# volume, so hold position (the wander stuck timer picks a fresh target;
	# flee still times out into cower) instead of aiming through it.
	if dir.length() < 0.0001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 6.0, 0.0, 1.0))


## Authored civilian sight (AIC_Civilian Fresh: 15 m, 50 deg half-angle, POV
## 1.2 m, near clip 1.5 m, aspect 2.0, pitch -20 deg). Wave-2 Lane B: astral invisibility is a
## STILL_UNVERIFIED (no BP/GE/StateTree astral-perception source in the dumps; only
## GC_Ability_AstralProjection cue VFX reference Astral). Disguise non-recognition matches the
## port's lack of a civilian disguise-detection row. Astral and disguised
## thieves are not recognised: the civilian has no disguise detection row.
## Steam: AIC_Civilian TATAISenseConfig_Sight scan gate
## (extracted/json/AI/Controllers/AIC_Civilian.json)
func _scan_for_thief() -> void:
	if mode == Mode.DOWNED:
		return
	if mode != Mode.WANDER:
		return
	# Cooldown decay and scan eligibility are separate: a calm civilian still scans on the elevated
	# row while the cooldown ticks; only the escalation reset waits for expiry (above).
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group("player"):
		var player: CharacterBody3D = node as CharacterBody3D
		if player == null or not is_instance_valid(player):
			continue
		if _is_hidden_from_civilians(player):
			continue
		if not _can_see(player):
			continue
		_start_flee(player.global_position)
		return


## Port-only: astral/disguise gate is STILL_UNVERIFIED; no shipped source
func _is_hidden_from_civilians(player: CharacterBody3D) -> bool:
	if _bool_property(player, "astral_active"):
		return true
	if _bool_property(player, "disguise_active"):
		return true
	return false


## Steam: AIC_Civilian TATAISenseConfig_Sight frustum/occlusion
## (extracted/json/AI/Controllers/AIC_Civilian.json)
func _can_see(player: CharacterBody3D) -> bool:
	var row: Dictionary = sight_row()
	var eye: Vector3 = SightModel.eye_position(self, row)
	var to_target: Vector3 = SightModel.target_point(player) - eye
	if to_target.length() > float(row.get("sight_radius_m", 15.0)):
		return false
	if not SightModel.frustum_admits(row, to_target, -global_transform.basis.z):
		return false
	# #364 (KF041-KF042): an active smoke volume breaks the sightline,
	# mirroring the GuardAI is_blocked_by_smoke gate (mission group).
	if is_inside_tree():
		var mission: Node = get_tree().get_first_node_in_group("mission")
		if mission != null and mission.has_method("is_blocked_by_smoke"):
			var smoke_from: Vector3 = SightModel.head_position(self)
			var smoke_to: Vector3 = SightModel.target_point(player)
			if bool(mission.call("is_blocked_by_smoke", smoke_from, smoke_to)):
				return false
	var world: World3D = get_world_3d()
	if world == null:
		return true
	# W10-A2 measured: the authored POV backward offset (1.2 m) orients the
	# frustum; it must not move the occlusion ray. Casting from eye_position()
	# started the ray behind the head, so a wall 0.6 m behind the civilian
	# blocked a player 4 m in front. The ray leaves the model head, same
	# contract as guard_ai.
	# B3-24 parity with guard_ai sight: profile-filtered occlusion, same
	# SIGHT_MASK/exclusions (SemiSolid walls transparent, layer-32 hedges
	# block, fail-closed). The ray still leaves the model head (see above).
	if SurfaceResolver.ray_blocked(
		world.direct_space_state,
		SightModel.head_position(self),
		SightModel.target_point(player),
		[get_rid(), player.get_rid()],
		SIGHT_MASK,
	):
		return false
	last_sight_distance_m = global_position.distance_to(player.global_position)
	return true


## Witness reaction: yelp (authored NPC.Yelp, 25 m Heavy Long) then run.
## Steam: ST_TriggerFlee_Civilian witness trigger
## (extracted/json/AI/StateTrees/SubTrees/ST_TriggerFlee_Civilian.json)
func _start_flee(threat: Vector3) -> void:
	if mode == Mode.FLEE or mode == Mode.DOWNED:
		return
	mode = Mode.FLEE
	mode_timer = FLEE_SECONDS
	_set_escalation("Vigilant")
	_flee_from = threat
	_called_help = false
	yelps += 1
	NoiseBus.emit_noise(global_position, 25.0, self, "npc_yelp")


## Wave-2 Lane B: astral silence is a STILL_UNVERIFIED (same dump finding as sight above). Authored
## hearing: a Heavy stimulus inside its authored radius is enough to
## run. Light stimuli are ignored: the civilian has no investigation branch in
## this port. The radius is the authored stim MaxRange x the record surface
## multiplier, capped by the civilian HearingRange x the listener-side weather
## x perception multiplier (the same stack guard_ai._hear applies), and a
## segment that crosses world geometry is heard only through an authored
## acoustic portal box with no closed swinging door in it (binary acoustic
## occlusion, RE-I-05). Legacy tags with no authored stim stay unheard: the
## civilian has no legacy-loudness branch to feed them to.
## Steam: DT_HearingStimProperties NPC.Yelp/NPC.CallForHelp
## (extracted/json/AI/Data/DT_HearingStimProperties.json)
func _on_noise_record(record: Dictionary) -> void:
	if mode == Mode.DOWNED or mode == Mode.FLEE:
		return
	var source: Node = record.get("source") as Node
	if source == self:
		return
	# The Moth's astral form makes no noise (matches guard_ai._hear).
	if source != null and source.is_in_group("player") and _bool_property(source, "astral_active"):
		return
	var stim: Dictionary = record.get("stim", {}) as Dictionary
	if stim.is_empty():
		return
	if str(stim.get("severity", "")).to_lower() != "heavy":
		return
	if not HearingData.heard_by(stim, HearingData.FACTION_NEUTRALS):
		return
	if not HearingData.accepts_query(stim, hearing_query_mask):
		return
	# The listener-side weather scope (indoor/outdoor) can change as the
	# civilian walks, so refresh it before the multiplier is read.
	_update_weather_scope()
	var sense_mult: float = hearing_sense_multiplier()
	var origin: Vector3 = record.get("origin", global_position)
	var dist: float = global_position.distance_to(origin)
	var sense_range: float = maxf(CIVILIAN_HEARING_RANGE_M, 0.0) * sense_mult
	var radius: float = minf(
		float(stim.get("max_range_m", 0.0)) * float(record.get("surface_multiplier", 1.0)),
		sense_range,
	)
	if dist > radius:
		return
	var space: PhysicsDirectSpaceState3D = null
	if is_inside_tree() and get_world_3d() != null:
		space = get_world_3d().direct_space_state
	if not HearingOcclusion.clear(
		space,
		HearingOcclusion.listener_eye(self),
		HearingOcclusion.source_point(origin),
		[get_rid()],
	):
		heard_blocked_by_wall += 1
		return
	_start_flee(origin)


## Port-only: static duck-typed bool property helper for player probes
static func _bool_property(obj: Object, prop: String) -> bool:
	if obj == null:
		return false
	var value: Variant = obj.get(prop)
	return value is bool and value == true


## Rest-pose bob so unanimated civilians still read as alive. Runs always;
## the retargeted clips drive the bones on top when present.
## Port-only: procedural rest-pose bob when no civilian clips are bound
func _rest_bob(delta: float) -> void:
	if _has_anims:
		return
	_bob_phase += delta * 2.2
	var root := get_node_or_null("MeshRoot") as Node3D
	if root != null:
		root.position.y = 0.02 * sin(_bob_phase)


## Port-only: Godot AnimationPlayer role-switch helper
func _play_role(role: String) -> void:
	if not _has_anims or _anim_player == null:
		return
	if not _anim_player.has_animation(role):
		return
	if _anim_player.current_animation != role or not _anim_player.is_playing():
		_anim_player.play(role, 0.3)


## Port-only: port wander target picker within port WANDER_RADIUS_M
func _pick_new_target() -> void:
	for i in range(MAX_TARGET_ATTEMPTS):
		var candidate := Vector3(
			wander_center.x + randf_range(-WANDER_RADIUS_M, WANDER_RADIUS_M),
			wander_center.y,
			wander_center.z + randf_range(-WANDER_RADIUS_M, WANDER_RADIUS_M)
		)
		if _is_target_valid(candidate):
			_target = candidate
			_stuck_ttl = STUCK_TIMEOUT_S
			return
	_target = wander_center
	_stuck_ttl = STUCK_TIMEOUT_S


## Rejects targets inside/through geometry (horizontal world ray) and targets
## with no floor below (vertical drop ray), then snaps to the navmesh when a
## navigation map exists. Fail-open before the civilian is inside the tree
## (e.g. setup/_ready before physics) so spawn never blocks.
## Port-only: Godot ray/navmesh wander-target validation (fail-open pre-sync)
func _is_target_valid(candidate: Vector3) -> bool:
	if not is_inside_tree():
		return true
	var world := get_world_3d()
	if world == null:
		return true
	var space := world.direct_space_state
	if space == null:
		return true
	var h_from := wander_center + Vector3.UP * 1.0
	var h_to := candidate + Vector3.UP * 1.0
	var h_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(h_from, h_to, 1))
	if not h_hit.is_empty():
		return false
	var d_from := candidate + Vector3.UP * 1.5
	var d_to := candidate + Vector3.UP * -1.0
	var d_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(d_from, d_to, 1))
	if d_hit.is_empty():
		return false
	if world.has_method("get_navigation_map"):
		var nav_map: RID = world.get_navigation_map()
		if nav_map.is_valid():
			if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
				_nav_pre_sync_deferred += 1
				if not _nav_pre_sync_warned:
					_nav_pre_sync_warned = true
					push_warning(
						"[civilian_npc] navmesh snap deferred: query landed before first map sync (deferred=",
						_nav_pre_sync_deferred,
						"); target fails open until sync",
					)
				return true
			var snapped: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, candidate)
			var flat := Vector2(snapped.x - candidate.x, snapped.z - candidate.z)
			if flat.length() > 1.0:
				return false
	return true
