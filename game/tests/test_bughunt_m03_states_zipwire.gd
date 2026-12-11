extends SceneTree
## Bug-hunt M03 verification suite (#354, #359, #360, #254 wire slice).
##
## Covers:
##   1. #354: XrayOverlay crimson guard highlight vs emerald safe-room
##      silhouette priority (both toggle orders restore the sentinel base),
##      mission_controller safe-room wiring (is_respawn_blocked applies/clears
##      emerald only while _respawn_pending, try_respawn clears), and
##      player-level regression: _sync_thief_vision never applies emerald.
##   2. #359: Chameleon KO-guard arbitration: carried loot yields inside
##      INTERACT_RANGE (1.75 m, thief_character.gd:136), disguise steal wins
##      in the 1.75-2.8 m band (DISGUISE_STEAL_RANGE 2.8, :374), stripped
##      guards and disguise_active block re-steal.
##   3. #360: ReactionRoles release_combat reopens the CHASER_MAX=1 slot,
##      guard knock_out + COMBAT->ALERTED release the claim, prune expires
##      combat/hearing events but never vision.guard_downed (H-M15), and
##      guard _physics_process prunes without any _hear call.
##   4. #254: zipwire strand-proofing: release detach, stagger detach,
##      modal hold-keep vs release-detach, hang-without-crank polled detach,
##      _test_keep_wire_hang seam hygiene (default false, M2.5b parity),
##      full-crank arrival hop.
##
## Run (serial Godot, alone):
##   tools/godot --headless --path game --script res://tests/test_bughunt_m03_states_zipwire.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const REACTION_SCRIPT := "res://src/ai/reaction_roles.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const MISSION_SCRIPT := "res://src/missions/mission_controller.gd"
const XRAY_SCRIPT := "res://src/core/xray_overlay.gd"
const SIL_GREEN := Color(0.18, 0.95, 0.45, 0.45)
const COMBAT_STATE := 3 # GuardAI.Alertness.COMBAT
const ALERTED_STATE := 2 # GuardAI.Alertness.ALERTED

var fails: int = 0
var checks: int = 0
var _root: Window = null
var _gs: Node = null
var _host: Node3D = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _is_emerald(mat: Material) -> bool:
	if mat == null:
		return false
	var sm: StandardMaterial3D = mat as StandardMaterial3D
	return sm != null and sm.albedo_color.is_equal_approx(SIL_GREEN)


func _make_floor(host: Node, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = at
	host.add_child(body)
	return body


func _make_sil_guard(parent: Node, pos: Vector3, sentinel: Material) -> MockSafeGuard:
	var g := MockSafeGuard.new()
	parent.add_child(g)
	g.position = pos
	g.add_to_group("guards")
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_overlay = sentinel
	g.add_child(mi)
	g.mesh = mi
	return g


func _run() -> void:
	await process_frame
	_root = get_root()
	_gs = _root.get_node_or_null("GameState")
	if _gs == null:
		_check(false, "GameState autoload present", "GameState autoload missing")
		_finish()
		return
	_host = Node3D.new()
	_host.name = "M03Host"
	_root.add_child(_host)

	await _test_354_overlay_priority()
	await _test_354_mission_silhouette()
	await _test_359_ko_arbitration()
	await _test_360_chaser_release_prune()
	await _test_254_zipwire_strand(_root)

	_finish()


func _finish() -> void:
	if _gs != null:
		_gs.set("thief_id", "spider")
		_gs.set("state", "playing")
	print("M03_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


# ---------------------------------------------------------------------------
# #354 part 1: XrayOverlay meta juggling, both toggle orders.
# ---------------------------------------------------------------------------
func _test_354_overlay_priority() -> void:
	var xray: GDScript = load(XRAY_SCRIPT) as GDScript
	_check(xray != null, "#354 xray_overlay.gd loads", "#354 xray_overlay.gd failed to load")
	if xray == null:
		return
	xray.call("clear_static_caches")
	var crimson: Material = xray.call("material_for", "guard") as Material
	_check(
		crimson != null,
		"#354 guard category material resolves",
		"#354 material_for('guard') returned null",
	)
	var sentinel := StandardMaterial3D.new()
	sentinel.albedo_color = Color(0.11, 0.22, 0.33)

	# Order A: silhouette ON -> highlight ON -> silhouette OFF -> highlight OFF.
	var ga := MockSafeGuard.new()
	_host.add_child(ga)
	ga.mesh = MeshInstance3D.new()
	ga.mesh.mesh = BoxMesh.new()
	ga.mesh.material_overlay = sentinel
	ga.add_child(ga.mesh)
	xray.call("set_guard_silhouette", ga, true)
	_check(_is_emerald(ga.mesh.material_overlay) and ga.mesh.has_meta("_xray_sil_on"),
		"#354 A1 silhouette ON applies emerald + _xray_sil_on",
		"#354 A1 overlay=%s sil_on=%s" % [
			str(ga.mesh.material_overlay),
			str(ga.mesh.has_meta("_xray_sil_on")),
		])
	xray.call("set_xray_highlight", ga, true, "guard")
	var prev_a: Material = ga.mesh.get_meta("_xray_prev_overlay", null) as Material
	_check(ga.mesh.material_overlay == crimson and prev_a == sentinel,
		"#354 A2 highlight ON wins crimson, saved base is sentinel (not emerald)",
		"#354 A2 overlay is crimson=%s prev is sentinel=%s" % [
			str(ga.mesh.material_overlay == crimson), str(prev_a == sentinel)])
	xray.call("set_guard_silhouette", ga, false)
	_check(ga.mesh.material_overlay == crimson and not ga.mesh.has_meta("_xray_sil_on"),
		"#354 A3 silhouette OFF leaves crimson (Vistara priority)",
		"#354 A3 overlay=%s sil_on=%s" % [
			str(ga.mesh.material_overlay),
			str(ga.mesh.has_meta("_xray_sil_on")),
		])
	xray.call("set_xray_highlight", ga, false, "guard")
	_check(ga.mesh.material_overlay == sentinel and not ga.mesh.has_meta("_xray_on") and not ga.mesh.has_meta("_xray_sil_on"),
		"#354 A4 highlight OFF restores sentinel, metas cleared",
		"#354 A4 overlay=%s on=%s sil_on=%s" % [
			str(ga.mesh.material_overlay), str(ga.mesh.has_meta("_xray_on")), str(ga.mesh.has_meta("_xray_sil_on"))])
	ga.free()

	# Order B: highlight ON -> silhouette ON -> highlight OFF -> silhouette OFF.
	var gb := MockSafeGuard.new()
	_host.add_child(gb)
	gb.mesh = MeshInstance3D.new()
	gb.mesh.mesh = BoxMesh.new()
	gb.mesh.material_overlay = sentinel
	gb.add_child(gb.mesh)
	xray.call("set_xray_highlight", gb, true, "guard")
	_check(gb.mesh.material_overlay == crimson,
		"#354 B1 highlight ON applies crimson",
		"#354 B1 overlay=%s" % str(gb.mesh.material_overlay))
	xray.call("set_guard_silhouette", gb, true)
	_check(gb.mesh.material_overlay == crimson and gb.mesh.has_meta("_xray_sil_on"),
		"#354 B2 silhouette ON does not overwrite crimson",
		"#354 B2 overlay=%s sil_on=%s" % [
			str(gb.mesh.material_overlay),
			str(gb.mesh.has_meta("_xray_sil_on")),
		])
	xray.call("set_xray_highlight", gb, false, "guard")
	_check(_is_emerald(gb.mesh.material_overlay),
		"#354 B3 highlight OFF re-applies emerald silhouette",
		"#354 B3 overlay=%s" % str(gb.mesh.material_overlay))
	xray.call("set_guard_silhouette", gb, false)
	_check(gb.mesh.material_overlay == sentinel and not gb.mesh.has_meta("_xray_sil_on"),
		"#354 B4 silhouette OFF restores sentinel",
		"#354 B4 overlay=%s sil_on=%s" % [
			str(gb.mesh.material_overlay),
			str(gb.mesh.has_meta("_xray_sil_on")),
		])
	gb.free()


# ---------------------------------------------------------------------------
# #354 part 2: mission_controller safe-room wiring + player vision regression.
# ---------------------------------------------------------------------------
func _test_354_mission_silhouette() -> void:
	var mission_script: GDScript = load(MISSION_SCRIPT) as GDScript
	_check(
		mission_script != null,
		"#354 mission_controller.gd loads",
		"#354 mission_controller.gd failed to load",
	)
	if mission_script == null:
		return
	var xray: GDScript = load(XRAY_SCRIPT) as GDScript
	xray.call("clear_static_caches")
	var sv_state: String = str(_gs.get("state"))
	_gs.set("state", "playing")
	# Floor so the guard->spawn sight ray hits nothing (open room).
	_make_floor(_root, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))
	var sentinel := StandardMaterial3D.new()
	sentinel.albedo_color = Color(0.44, 0.33, 0.22)
	# CR thread PRRT_kwDOVvr3_87AagtB: add_child -> _ready -> start_contract ->
	# PersonalQuest.on_deploy() can advance+write the developer Spider quest
	# save. Point SaveSystem at a disposable file BEFORE add_child (path_override
	# seam, save_system.gd:199/:235) and snapshot the in-memory record (public
	# `data` var, save_system.gd:182) so both disk and memory are restored.
	var save_sys: Node = _root.get_node_or_null("SaveSystem")
	var sv_path_override: String = ""
	var sv_data_snapshot: Dictionary = {}
	var sv_save_path: String = ""
	var disposal_used: bool = false
	if save_sys != null:
		sv_path_override = str(save_sys.get("path_override"))
		sv_data_snapshot = (save_sys.get("data") as Dictionary).duplicate(true)
		var disposable: String = "user://m03_cr_fix_disposable/save_game.json"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://m03_cr_fix_disposable"))
		save_sys.set("path_override", disposable)
		sv_save_path = str(save_sys.call("save_path"))
		disposal_used = sv_save_path == disposable
	_check(save_sys != null and disposal_used,
		"#354 CR-isolation disposable save_path armed before mission add_child",
		"#354 CR-isolation save_sys=%s save_path=%s" % [str(save_sys != null), sv_save_path])
	var mission: Node3D = mission_script.new() as Node3D
	_root.add_child(mission)
	await process_frame
	await physics_frame
	mission.set("respawn_block_override", -1)
	mission.call("set_test_spawn_pos", Vector3.ZERO)
	var guard: MockSafeGuard = _make_sil_guard(_root, Vector3(0.0, 0.0, 7.0), sentinel)
	# Open the respawn window directly (debug_knockout_for_test would record a
	# real knockout through GameState; the pending flag is the seam under test).
	mission.set("_respawn_pending", true)
	var blocked: bool = bool(mission.call("is_respawn_blocked"))
	_check(blocked and _is_emerald(guard.mesh.material_overlay),
		"#354 M1 pending window + guard in radius blocks and applies emerald",
		"#354 M1 blocked=%s overlay=%s" % [str(blocked), str(guard.mesh.material_overlay)])
	guard.position = Vector3(0.0, 0.0, 20.0)
	blocked = bool(mission.call("is_respawn_blocked"))
	_check(not blocked and guard.mesh.material_overlay == sentinel,
		"#354 M2 guard leaves radius: unblocked and emerald restored to sentinel",
		"#354 M2 blocked=%s overlay=%s" % [str(blocked), str(guard.mesh.material_overlay)])
	# try_respawn success path clears emerald even with the guard back inside.
	guard.position = Vector3(0.0, 0.0, 7.0)
	blocked = bool(mission.call("is_respawn_blocked"))
	_check(blocked and _is_emerald(guard.mesh.material_overlay),
		"#354 M3 guard back inside: blocked + emerald re-applied",
		"#354 M3 blocked=%s overlay=%s" % [str(blocked), str(guard.mesh.material_overlay)])
	guard.position = Vector3(0.0, 0.0, 20.0)
	var ok: bool = bool(mission.call("try_respawn"))
	_check(ok and guard.mesh.material_overlay == sentinel,
		"#354 M4 try_respawn clears emerald on success",
		"#354 M4 ok=%s overlay=%s" % [str(ok), str(guard.mesh.material_overlay)])
	# CR thread PRRT_kwDOVvr3_87Aags7: co-op resolved path must drop the
	# respawn window (same cleanup as _finish_run) before show_result.
	# Real seam: emerald applied via is_respawn_blocked, then real
	# _on_coop_run_resolved (bank_payout writes only to the disposable path).
	guard.position = Vector3(0.0, 0.0, 7.0)
	mission.set("_respawn_pending", true)
	mission.set("_respawn_hold_t", 0.5)
	mission.set("_respawn_delay_t", 2.0)
	blocked = bool(mission.call("is_respawn_blocked"))
	var coop_pre_ok: bool = blocked and _is_emerald(guard.mesh.material_overlay) and bool(mission.get("_respawn_pending"))
	var coop_payout: Dictionary = {
		"match_id": "m03-cr-coop-1", "mission_id": "Mission.M03CR", "contract_order": 0,
		"map_id": "old_manor", "outcome": "escape", "original": 100, "kept": 100,
		"stashed": 0, "reward": 100, "score": 100, "money_taken": 10,
		"stealth_mult": 1.0, "capture": false, "free_play": true, "applied": false,
		"banked": 0, "carried": [],
	}
	mission.call("_on_coop_run_resolved", "escape", coop_payout)
	_check(coop_pre_ok and guard.mesh.material_overlay == sentinel and not bool(mission.get("_respawn_pending")) \
		and is_equal_approx(float(mission.get("_respawn_hold_t")), 0.0) \
		and is_equal_approx(float(mission.get("_respawn_delay_t")), -1.0),
		"#354 CR-coop resolved clears respawn pending + emerald sentinel",
		"#354 CR-coop pre=%s overlay=%s pending=%s hold=%s delay=%s state=%s" % [
			str(coop_pre_ok), str(guard.mesh.material_overlay), str(mission.get("_respawn_pending")),
			str(mission.get("_respawn_hold_t")), str(mission.get("_respawn_delay_t")), str(_gs.get("state"))])
	_gs.set("state", "playing")
	_root.remove_child(guard)
	guard.free()
	# CR-isolation teardown: restore in-memory record + prior path_override,
	# then prove the real save path is back and untouched by this fixture.
	if save_sys != null:
		save_sys.set("data", sv_data_snapshot.duplicate(true))
		save_sys.set("path_override", sv_path_override)
	_check(save_sys != null and str(save_sys.get("path_override")) == sv_path_override \
		and str(save_sys.call("save_path")) != sv_save_path \
		and (save_sys.get("data") as Dictionary) == sv_data_snapshot,
		"#354 CR-isolation path_override + in-memory save restored after fixture",
		"#354 CR-isolation restored_override=%s path=%s" % [
			str(save_sys.get("path_override")) if save_sys != null else "null-save",
			str(save_sys.call("save_path")) if save_sys != null else "null-save"])
	_root.remove_child(mission)
	mission.free()
	await process_frame

	# Player-level regression: thief vision must apply crimson, never emerald.
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(
		thief_script != null,
		"#354 thief_character.gd loads",
		"#354 thief_character.gd failed to load",
	)
	if thief_script == null:
		_gs.set("state", sv_state)
		return
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	_root.add_child(player)
	player.global_position = Vector3(0.0, 0.0, 0.0)
	await process_frame
	var vguard := MockVisionGuard.new()
	_root.add_child(vguard)
	vguard.global_position = Vector3(3.0, 0.0, 0.0)
	player.set("_manual_vision_active", true)
	player.call("_sync_thief_vision")
	var on_mat: Material = vguard.body_mesh.material_overlay
	var crimson2: Material = xray.call("material_for", "guard") as Material
	_check(on_mat == crimson2 and not _is_emerald(on_mat),
		"#354 M5 thief vision applies crimson, never emerald (root cause)",
		"#354 M5 on overlay=%s crimson=%s" % [str(on_mat), str(on_mat == crimson2)])
	player.set("_manual_vision_active", false)
	player.call("_sync_thief_vision")
	_check(vguard.body_mesh.material_overlay == null and not vguard.body_mesh.has_meta("_xray_on"),
		"#354 M6 thief vision OFF leaves no stale overlay",
		"#354 M6 off overlay=%s" % str(vguard.body_mesh.material_overlay))
	_root.remove_child(vguard)
	vguard.free()
	_root.remove_child(player)
	player.free()
	await process_frame
	_gs.set("state", sv_state)


# ---------------------------------------------------------------------------
# #359: KO carried-loot yield + stripped marking + 1.75-2.8 m arbitration pin.
# Distances are measured from interaction_reach_origin (capsule centre,
# global + UP*body_height/2) to the guard origin. Player at origin, guards
# on +X at the same Y so reach distance == X offset (guard Y == origin Y
# only if body_height/2 == 0; instead place guards at reach-origin height).
# ---------------------------------------------------------------------------
func _make_ko_guard(parent: Node, pos: Vector3, carried: bool) -> CharacterBody3D:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	parent.add_child(guard)
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.set("state", 5) # Alertness.KNOCKED_OUT
	guard.global_position = pos
	if carried:
		guard.call(
			"set_carried_item",
			{ "id": "m03_key", "name": "M03 Key", "kind": "key", "value": 0 },
		)
	return guard


func _test_359_ko_arbitration() -> void:
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(
		thief_script != null,
		"#359 thief_character.gd loads",
		"#359 thief_character.gd failed to load",
	)
	if thief_script == null:
		return
	var sv_id: String = str(_gs.get("thief_id"))
	_gs.set("thief_id", "chameleon")
	_gs.set("state", "playing")
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	_host.add_child(player)
	player.global_position = Vector3.ZERO
	player.set_physics_process(false)
	await process_frame
	await process_frame
	# Reach origin height for this body (capsule centre).
	var reach: Vector3 = player.call("interaction_reach_origin") as Vector3
	# Case 1: KO guard at 1.2 m carrying an item -> loot wins, no steal offer.
	var g1: CharacterBody3D = _make_ko_guard(_host, Vector3(1.2, reach.y, 0.0), true)
	var nearest1: Node = player.call("_get_nearest_ko_guard") as Node
	var prompt1: String = str(player.call("get_look_interact_prompt"))
	_check(nearest1 == null and prompt1.find("Steal Guard Disguise") < 0,
		"#359 1.2 m KO guard with loot yields (no disguise offer)",
		"#359 case1 nearest=%s prompt=%s" % [str(nearest1), prompt1])
	# Case 2: same guard, pocket emptied -> steal offered and marks stripped.
	g1.call("set_carried_item", {})
	var nearest2: Node = player.call("_get_nearest_ko_guard") as Node
	_check(nearest2 == g1,
		"#359 1.2 m KO guard without loot is offered for disguise steal",
		"#359 case2 nearest=%s want g1" % str(nearest2))
	var stolen: bool = bool(player.call("_try_steal_disguise", g1))
	_check(stolen and bool(g1.get_meta("_disguise_stripped", false)) and bool(player.get("disguise_active")),
		"#359 steal succeeds, marks _disguise_stripped, activates disguise",
		"#359 steal=%s stripped=%s active=%s" % [
			str(stolen), str(g1.get_meta("_disguise_stripped", false)), str(player.get("disguise_active"))])
	# Case 3: second steal refused; disguise_active blocks further offers.
	var again: bool = bool(player.call("_try_steal_disguise", g1))
	_check(not again and player.call("_get_nearest_ko_guard") == null,
		"#359 second steal refused while stripped + disguise_active",
		"#359 again=%s nearest=%s" % [str(again), str(player.call("_get_nearest_ko_guard"))])
	player.set("disguise_active", false)
	_check(player.call("_get_nearest_ko_guard") == null,
		"#359 stripped guard skipped even with disguise_active cleared",
		"#359 stripped guard re-offered: nearest=%s" % str(player.call("_get_nearest_ko_guard")))
	_host.remove_child(g1)
	g1.free()
	# Case 4 (arbitration pin): KO guard WITH loot at 2.2 m (inside 2.8 steal
	# range, outside 1.75 interact range) -> disguise steal is offered.
	# Live constants: INTERACT_RANGE=1.75 (thief_character.gd:136),
	# DISGUISE_STEAL_RANGE=2.8 (:374); same-guard yield fires only <1.75.
	var g2: CharacterBody3D = _make_ko_guard(_host, Vector3(2.2, reach.y, 0.0), true)
	var nearest4: Node = player.call("_get_nearest_ko_guard") as Node
	var prompt4: String = str(player.call("get_look_interact_prompt"))
	_check(nearest4 == g2 and prompt4.find("Steal Guard Disguise") >= 0,
		"#359 arbitration pin: 2.2 m (1.75-2.8 band) loot guard still offers disguise",
		"#359 case4 nearest=%s prompt=%s" % [str(nearest4), prompt4])
	# Case 4b (CR thread PRRT_kwDOVvr3_87Aags-): two different KO guards -
	# nearest-first arbitration across guards (was: nearest interactable /
	# group-order early-return, so empty@1.0m lost to key@1.5m).
	_host.remove_child(g2)
	g2.free()
	var g_empty_far: CharacterBody3D = _make_ko_guard(_host, Vector3(1.5, reach.y, 0.0), false)
	var g_key_near: CharacterBody3D = _make_ko_guard(_host, Vector3(1.0, reach.y, 0.0), true)
	var nearest_4b: Node = player.call("_get_nearest_ko_guard") as Node
	_check(nearest_4b == null,
		"#359 CR nearest-first: key@1.0m beats empty@1.5m (loot wins, no offer)",
		"#359 CR case4b key-near nearest=%s want null" % str(nearest_4b))
	_host.remove_child(g_empty_far)
	g_empty_far.free()
	_host.remove_child(g_key_near)
	g_key_near.free()
	var g_empty_near: CharacterBody3D = _make_ko_guard(_host, Vector3(1.0, reach.y, 0.0), false)
	var g_key_far: CharacterBody3D = _make_ko_guard(_host, Vector3(1.5, reach.y, 0.0), true)
	var nearest_4c: Node = player.call("_get_nearest_ko_guard") as Node
	_check(nearest_4c == g_empty_near,
		"#359 CR nearest-first: empty@1.0m beats key@1.5m (nearest disguise offered)",
		"#359 CR case4c empty-near nearest=%s want empty-near guard" % str(nearest_4c))
	_host.remove_child(g_empty_near)
	g_empty_near.free()
	_host.remove_child(g_key_far)
	g_key_far.free()
	# Case 4d (CR thread PRRT_kwDOVvr3_87AcBZ2): an OCCLUDED carried-item KO
	# guard must not suppress a disguise steal. A wall (layer 1) between the
	# player eye and the key guard blocks interaction LOS, so the key guard
	# is not a loot candidate and the empty KO guard is offered. Pre-fix the
	# fallback loot loop used has_carried_item() alone and returned null.
	var g_key_occ: CharacterBody3D = _make_ko_guard(_host, Vector3(1.0, reach.y, 0.0), true)
	var g_empty_vis: CharacterBody3D = _make_ko_guard(_host, Vector3(0.6, reach.y, -2.2), false)
	var wall: StaticBody3D = _make_floor(_host, Vector3(0.25, reach.y, 0.0), Vector3(0.2, 3.0, 0.6))
	await physics_frame
	await physics_frame
	var nearest_4d: Node = player.call("_get_nearest_ko_guard") as Node
	_check(nearest_4d == g_empty_vis,
		"#359 CR occluded: key behind wall does not suppress disguise steal",
		"#359 CR case4d occluded nearest=%s want empty-vis guard" % str(nearest_4d))
	# Case 4e (control): same arrangement with the wall removed -- the now
	# visible nearer key guard wins the arbitration (loot priority kept).
	# Empty guard sits off-axis at (0.6, -2.2) (camera-forward side,
	# so the facing rule passes) so the wall (z +/-0.3 m at
	# x=0.25 m) occludes only the key guard's eye ray, not the empty ray.
	_host.remove_child(wall)
	wall.free()
	await physics_frame
	await physics_frame
	var nearest_4e: Node = player.call("_get_nearest_ko_guard") as Node
	_check(nearest_4e == null,
		"#359 CR visible control: key@1.0m visible beats empty@2.3m (loot wins)",
		"#359 CR case4e visible nearest=%s want null" % str(nearest_4e))
	_host.remove_child(g_key_occ)
	g_key_occ.free()
	_host.remove_child(g_empty_vis)
	g_empty_vis.free()
	# Case 5: disguise_active pre-set blocks offers on a fresh empty guard and
	# leaves integrity untouched.
	player.set("disguise_active", true)
	player.set("disguise_integrity", 42.0)
	var g3: CharacterBody3D = _make_ko_guard(_host, Vector3(1.2, reach.y, 0.0), false)
	_check(player.call("_get_nearest_ko_guard") == null and is_equal_approx(float(player.get("disguise_integrity")), 42.0),
		"#359 disguise_active blocks re-steal, integrity unchanged",
		"#359 case5 nearest=%s integrity=%s" % [
			str(player.call("_get_nearest_ko_guard")), str(player.get("disguise_integrity"))])
	player.set("disguise_active", false)
	_host.remove_child(g3)
	g3.free()
	# Case 6: non-chameleon never offered a disguise steal.
	var g4: CharacterBody3D = _make_ko_guard(_host, Vector3(1.2, reach.y, 0.0), false)
	_gs.set("thief_id", "spider")
	_check(player.call("_get_nearest_ko_guard") == null,
		"#359 non-chameleon thief_id never offered disguise steal",
		"#359 case6 spider nearest=%s" % str(player.call("_get_nearest_ko_guard")))
	_gs.set("thief_id", "chameleon")
	_host.remove_child(g4)
	g4.free()
	_host.remove_child(player)
	player.free()
	await process_frame
	_gs.set("thief_id", sv_id)


# ---------------------------------------------------------------------------
# #360: chaser release + prune.
# ---------------------------------------------------------------------------
func _make_combat_guard() -> CharacterBody3D:
	var guard: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	_host.add_child(guard)
	guard.set_physics_process(false)
	guard.set_process(false)
	guard.set("state", COMBAT_STATE)
	guard.set("attack_cooldown", 5.0)
	return guard


func _test_360_chaser_release_prune() -> void:
	var reaction: GDScript = load(REACTION_SCRIPT) as GDScript
	_check(
		reaction != null,
		"#360 reaction_roles.gd loads",
		"#360 reaction_roles.gd failed to load",
	)
	if reaction == null:
		return
	_gs.set("state", "playing")
	# Registry level: release reopens the single chaser slot.
	reaction.call("reset")
	var r1: String = str(reaction.call("claim_combat", "k", 1, 1000, true))
	var c1: int = int(reaction.call("combat_claim_count", "k"))
	reaction.call("release_combat", 1)
	var c0: int = int(reaction.call("combat_claim_count", "k"))
	var r2: String = str(reaction.call("claim_combat", "k", 2, 1100, true))
	var c2: int = int(reaction.call("combat_claim_count", "k"))
	_check(r1 == "chaser" and c1 == 1 and c0 == 0 and r2 == "chaser" and c2 == 1,
		"#360 release_combat frees CHASER_MAX slot for the next guard (1->0->1)",
		"#360 r1=%s c=%d/%d/%d r2=%s" % [r1, c1, c0, c2, r2])
	# Guard level: knock_out releases a live claim; next guard reclaims.
	reaction.call("reset")
	var player_stub := CharacterBody3D.new()
	_host.add_child(player_stub)
	player_stub.global_position = Vector3(1.8, 0.0, 0.0)
	var ga: CharacterBody3D = _make_combat_guard()
	ga.global_position = Vector3.ZERO
	ga.call("_service_combat", player_stub, 0.0)
	var key_a: String = "combat:%d" % player_stub.get_instance_id()
	_check(str(ga.get("combat_role")) == "chaser" and int(reaction.call("combat_claim_count", key_a)) == 1,
		"#360 guard A claims chaser at 1.8 m via _service_combat",
		"#360 A role=%s count=%d" % [
			str(ga.get("combat_role")),
			int(reaction.call("combat_claim_count", key_a)),
		])
	ga.call("knock_out", 30.0)
	_check(str(ga.get("combat_role")) == "" and int(reaction.call("combat_claim_count", key_a)) == 0,
		"#360 knock_out releases chaser claim and clears cached role",
		"#360 after KO role=%s count=%d" % [
			str(ga.get("combat_role")),
			int(reaction.call("combat_claim_count", key_a)),
		])
	var gb: CharacterBody3D = _make_combat_guard()
	gb.global_position = Vector3(0.5, 0.0, 0.0)
	gb.call("_service_combat", player_stub, 0.0)
	_check(str(gb.get("combat_role")) == "chaser",
		"#360 guard B reclaims chaser after A KO (issue G4 scenario)",
		"#360 B role=%s" % str(gb.get("combat_role")))
	# COMBAT -> ALERTED exit releases (issue G4B scenario).
	gb.call("_set_state", ALERTED_STATE)
	_check(str(gb.get("combat_role")) == "" and int(reaction.call("combat_claim_count", key_a)) == 0,
		"#360 COMBAT->ALERTED exit releases chaser claim",
		"#360 after exit role=%s count=%d" % [
			str(gb.get("combat_role")),
			int(reaction.call("combat_claim_count", key_a)),
		])
	var gc: CharacterBody3D = _make_combat_guard()
	gc.global_position = Vector3(0.5, 0.0, 0.0)
	gc.call("_service_combat", player_stub, 0.0)
	_check(str(gc.get("combat_role")) == "chaser",
		"#360 guard D reclaims chaser after C exits COMBAT",
		"#360 D role=%s" % str(gc.get("combat_role")))
	ga.free()
	gb.free()
	gc.free()
	_host.remove_child(player_stub)
	player_stub.free()
	# Prune level (synthetic clock). 06-06 (Depth-1 closure): a live-claim
	# combat event never prunes; release first, then the empty event expires
	# past the 5.0 s grace + 1.0 s slack.
	reaction.call("reset")
	reaction.call("claim_combat", "pk", 7, 0, true)
	var before: int = int((reaction.call("stats") as Dictionary).get("combat_events", -1))
	reaction.call("release_combat_at", 7, 0)
	reaction.call("prune", 7000)
	var after: int = int((reaction.call("stats") as Dictionary).get("combat_events", -1))
	_check(before == 1 and after == 0 and int(reaction.call("combat_claim_count", "pk")) == 0,
		"#360 release+prune(7000) expires emptied combat event past 5 s grace + 1 s slack",
		"#360 prune combat before=%d after=%d count=%d" % [
			before,
			after,
			int(reaction.call("combat_claim_count", "pk")),
		])
	# Hearing: heavy grace 0.5 s + 1.0 s slack -> prune(2000) expires.
	# 06-08 (Depth-1 closure): the downed-body prune exemption was invented;
	# both events expire by claims (seen-set keeps the body closed, 06-07).
	reaction.call("reset")
	reaction.call("claim_hearing", 42, "vision.guard_downed", "heavy", 5, 0)
	reaction.call("claim_hearing", 43, "AI.Stim.Hearing.Footstep", "heavy", 5, 0)
	var ev_before: int = int((reaction.call("stats") as Dictionary).get("events", -1))
	reaction.call("prune", 2000)
	var ev_after: int = int((reaction.call("stats") as Dictionary).get("events", -1))
	# PORT_DECISION (CR457#39 adjudication, C2-06-4): the downed event is
	# RETAINED by prune (2->1: footstep expires, downed retained until
	# release); release_body_event then frees it (1->0). No UE lifecycle
	# dump found (owner decision, not authored expiry). Supersedes 06-08.
	reaction.call("release_body_event", 42)
	var ev_released: int = int((reaction.call("stats") as Dictionary).get("events", -1))
	_check(ev_before == 2 and ev_after == 1 and int(reaction.call("claim_count", 42)) == 0 and int(reaction.call("claim_count", 43)) == 0 and ev_released == 0,
		"#360 prune expires footstep, retains downed until release (CR457#39)",
		"#360 hearing prune events=%d->%d released=%d downed=%d footstep=%d" % [
			ev_before, ev_after, ev_released, int(reaction.call("claim_count", 42)), int(reaction.call("claim_count", 43))])
	# _physics_process prune wiring: release the claim with an old stamp,
	# tick one live guard frame, the empty event must vanish without any
	# _hear call (06-06: live-claim events never prune, so release first).
	# release clears the claim itself, so pre-tick evidence is the EVENT
	# (combat_events==1), post-tick it is gone.
	reaction.call("reset")
	var now_ms: int = Time.get_ticks_msec()
	reaction.call("claim_combat", "expiredk", 9, now_ms - 7000, true)
	reaction.call("release_combat_at", 9, now_ms - 7000)
	_check(int((reaction.call("stats") as Dictionary).get("combat_events", -1)) == 1,
		"#360 released-stamp fixture holds one (emptied) event before tick",
		"#360 fixture events=%d" % int((reaction.call("stats") as Dictionary).get("combat_events", -1)))
	var ticker: CharacterBody3D = _make_combat_guard()
	ticker.set_physics_process(true)
	ticker.set("_role_prune_timer", 0.0)
	ticker.call("_physics_process", 0.016)
	ticker.set_physics_process(false)
	_check(int(reaction.call("combat_claim_count", "expiredk")) == 0,
		"#360 guard _physics_process prunes released+expired claim (no _hear call)",
		"#360 after tick count=%d" % int(reaction.call("combat_claim_count", "expiredk")))
	ticker.free()
	reaction.call("reset")


# ---------------------------------------------------------------------------
# #254 wire slice: strand-proofing on stagger / modal / release / no-hold.
# Fixture mirrors probe_zip_release.gd (arena + floor, hang vars set direct).
# ---------------------------------------------------------------------------
func _test_254_zipwire_strand(root_node: Window) -> void:
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(
		thief_script != null,
		"#254 thief_character.gd loads",
		"#254 thief_character.gd failed to load",
	)
	if thief_script == null:
		return
	var sv_id: String = str(_gs.get("thief_id"))
	_gs.set("state", "playing")
	_gs.set("thief_id", "spider")
	_gs.set("difficulty", 2)
	var arena := Node3D.new()
	root_node.add_child(arena)
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(40.0, 1.0, 40.0)
	fcol.shape = fshape
	floor_body.add_child(fcol)
	arena.add_child(floor_body)
	floor_body.global_position = Vector3(0.0, -0.5, 0.0)
	var player: CharacterBody3D = thief_script.new() as CharacterBody3D
	arena.add_child(player)
	player.global_position = Vector3(0.0, 5.0, 0.0)
	await process_frame
	await process_frame
	player.call("equip_tool", "zipwire")
	_check(bool(player.get("_test_keep_wire_hang")) == false,
		"#254 seam hygiene: fresh player _test_keep_wire_hang defaults false",
		"#254 default seam=%s" % str(player.get("_test_keep_wire_hang")))
	# Baseline: hang + running crank, button held -> still hanging, progress > 0.
	player.set("grapple_target", Vector3(0.0, 5.0, -12.0))
	player.set("is_wire_hanging", true)
	player.call("_begin_wire_crank")
	Input.action_press("primary_action")
	player.call("_tick_wire_crank", 0.1, true)
	_check(bool(player.get("is_wire_hanging")) and float(player.get("crank_progress")) > 0.0,
		"#254 baseline hang+crank held keeps hanging with progress",
		"#254 baseline hang=%s progress=%s" % [
			str(player.get("is_wire_hanging")),
			str(player.get("crank_progress")),
		])
	# Release via the real input path detaches (hang, crank, suppression).
	var ev := InputEventAction.new()
	ev.action = "primary_action"
	ev.pressed = false
	player.call("_unhandled_input", ev)
	Input.action_release("primary_action")
	_check(not bool(player.get("is_wire_hanging")) and not bool(player.get("_is_cranking")) \
		and not bool(player.get("_fp_swing_suppressed")) and str(player.get("_gear_current_clip")) == "",
		"#254 release event detaches hang+crank and clears presentation",
		"#254 after release hang=%s crank=%s supp=%s gear=%s" % [
			str(player.get("is_wire_hanging")), str(player.get("_is_cranking")),
			str(player.get("_fp_swing_suppressed")), str(player.get("_gear_current_clip"))])
	player.call("_physics_process", 0.016)
	await process_frame
	var vel1: Vector3 = player.get("velocity") as Vector3
	_check(vel1.y != 0.0 or bool(player.call("is_on_floor")),
		"#254 after release gravity applies (vel.y=%s)" % str(vel1.y),
		"#254 vel.y=0 and not on floor after release")
	# Stagger detaches immediately even with the button still held.
	player.set("is_wire_hanging", true)
	player.set("_is_cranking", false)
	player.set("_fp_swing_suppressed", false)
	player.set("grapple_target", Vector3(0.0, 5.0, -12.0))
	Input.action_press("primary_action")
	player.call("apply_stagger", 0.5)
	_check(not bool(player.get("is_wire_hanging")) and not bool(player.get("_is_cranking")),
		"#254 stagger detaches wire hang immediately (button held)",
		"#254 stagger hang=%s crank=%s" % [
			str(player.get("is_wire_hanging")),
			str(player.get("_is_cranking")),
		])
	player.call("_physics_process", 0.016)
	await process_frame
	var vel2: Vector3 = player.get("velocity") as Vector3
	_check(vel2.y < 0.0 or bool(player.call("is_on_floor")),
		"#254 post-stagger tick falls or grounds (never pinned)",
		"#254 post-stagger vel.y=%s on_floor=%s" % [str(vel2.y), str(player.call("is_on_floor"))])
	player.call("end_stagger")
	Input.action_release("primary_action")
	# Modal: button held keeps the F1 pause hang; release detaches.
	var hud := MockHud.new()
	arena.add_child(hud)
	player.set("is_wire_hanging", true)
	player.set("_is_cranking", false)
	player.set("_fp_swing_suppressed", false)
	Input.action_press("primary_action")
	hud.clue_open = true
	player.call("_physics_process", 0.016)
	_check(bool(player.get("is_wire_hanging")),
		"#254 modal + button held keeps hang pause (F1)",
		"#254 modal-held hang=%s" % str(player.get("is_wire_hanging")))
	player.call("_unhandled_input", ev)
	Input.action_release("primary_action")
	_check(not bool(player.get("is_wire_hanging")),
		"#254 modal release event detaches hang",
		"#254 modal-release hang=%s" % str(player.get("is_wire_hanging")))
	hud.clue_open = false
	arena.remove_child(hud)
	hud.free()
	# Hang without crank, button up: one physics tick detaches (polled path).
	player.set("is_wire_hanging", true)
	player.set("_is_cranking", false)
	player.set("_fp_swing_suppressed", false)
	Input.action_release("primary_action")
	player.call("_physics_process", 0.016)
	_check(not bool(player.get("is_wire_hanging")),
		"#254 hang-without-crank + button up detaches on physics tick",
		"#254 polled hang=%s" % str(player.get("is_wire_hanging")))
	# Seam hygiene (M2.5b parity): end-crank(true) holds across real frames.
	player.set("is_wire_hanging", true)
	player.set("_is_cranking", true)
	player.call("test_end_wire_crank", true)
	_check(bool(player.get("_test_keep_wire_hang")) == true,
		"#254 seam: test_end_wire_crank(true) arms _test_keep_wire_hang",
		"#254 seam armed=%s" % str(player.get("_test_keep_wire_hang")))
	Input.action_release("primary_action")
	player.set_physics_process(true)
	await physics_frame
	await physics_frame
	_check(bool(player.get("is_wire_hanging")),
		"#254 seam holds hang across two real physics frames (M2.5b parity)",
		"#254 seam-frame hang=%s" % str(player.get("is_wire_hanging")))
	player.set_physics_process(false)
	player.call("test_begin_wire_crank")
	_check(bool(player.get("_test_keep_wire_hang")) == false,
		"#254 seam cleared by test_begin_wire_crank",
		"#254 after begin seam=%s" % str(player.get("_test_keep_wire_hang")))
	# Arrival: full crank clears hang + seam and hops (non-zero velocity).
	player.set("grapple_target", Vector3(0.0, 5.0, -12.0))
	player.call("test_tick_wire_crank", 6.1, true)
	var vel3: Vector3 = player.get("velocity") as Vector3
	_check(not bool(player.get("is_wire_hanging")) and not bool(player.get("_test_keep_wire_hang")) and vel3.length() > 0.0,
		"#254 full crank arrival clears hang+seam with hop velocity",
		"#254 arrival hang=%s seam=%s vel=%s" % [
			str(player.get("is_wire_hanging")), str(player.get("_test_keep_wire_hang")), str(vel3)])
	Input.action_release("primary_action")
	arena.queue_free()
	await process_frame
	_gs.set("thief_id", sv_id)


class MockSafeGuard extends Node3D:
	var alert_state: String = "COMBAT"
	var mesh: MeshInstance3D = null

	func get_alert_state() -> Dictionary:
		return { "state": alert_state }


class MockHud extends Node:
	var clue_open: bool = false

	func _init() -> void:
		add_to_group("hud")

	func is_clue_reader_open() -> bool:
		return clue_open


class MockVisionGuard extends Node3D:
	var body_mesh: MeshInstance3D = null

	func _init() -> void:
		add_to_group("guards")
		add_to_group("thief_vision_highlight")
		body_mesh = MeshInstance3D.new()
		body_mesh.mesh = BoxMesh.new()
		add_child(body_mesh)

	func set_xray_highlight(on: bool, _category: String = "") -> void:
		XrayOverlay.set_xray_highlight(self, on, "guard")
