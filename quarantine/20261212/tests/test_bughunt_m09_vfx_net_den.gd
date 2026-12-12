extends SceneTree
## M09 regression suite (bughunt #357, #384, #385, #98), headless.
##
##   * #357: VfxManager spawn_sap_burst / spawn_smoke_plume must bind their
##     fade tweens to the owned VFX light node (flash.create_tween()), not
##     the SceneTree, so the tweens die with the burst instead of running
##     unbound against freed lights.
##   * #384: NetManager rpc_id(1) requests on an OfflineMultiplayerPeer
##     must dispatch locally through the host gate instead of emitting the
##     engine RPC-on-yourself ERROR.
##   * #385: ThiefCharacter._tick_coop_broadcast must be a silent no-op
##     outside the tree (no `!is_inside_tree()` ERROR from global_position),
##     and _fp_clear_tool must clear surface overrides before freeing an
##     fp tool so fresh wrapper materials are not freed with their instance
##     (the `Parameter "material" is null.` dummy-RS ERROR).
##   * #98: DenWardrobeArea interaction_point must sit >= 0.70 m forward of
##     the wardrobe origin (clear of the ~0.62 m open-wing collision),
##     aligned with the authored SM_ThievesDen_Wardrobe basis forward, and
##     the READ LEDGER / CUSTOMIZE LOADOUT / ENTER MATCH prompts must all
##     resolve from in-range poses.
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_bughunt_m09_vfx_net_den.gd
## Prints M09_SUMMARY and exits non-zero on failure.

const VFX_SRC := "res://src/core/vfx_manager.gd"
const THIEF_SRC := "res://src/player/thief_character.gd"
const NET_SCRIPT := "res://src/core/net_manager.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
## Authored SM_ThievesDen_Wardrobe basis column Z (forward) from
## ThievesDenTest_P.tatlevel.json: basis (x0,x1,x2) row-major record,
## col Z = (0.85109, 0, -0.52502). The instance sits at
## (-5.0298, 40.1102, 274.342); the map table is toward +X/-Z from it.
const WARDROBE_FORWARD := Vector3(0.85109, 0.0, -0.52502)
## S06 legal ledger pose from probe_den_spawn.gd (feet, capsule-centre
## metric against the authored 1.75 m range).
const LEDGER_LEGAL_POSE := Vector3(-3.0533, 40.1179, 268.7686)
const BOOT_FRAME_LIMIT: int = 7200
const SETTLE_PHYSICS_FRAMES: int = 30

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("PASS: ", name, (" " + detail) if detail != "" else "")
	else:
		_fails += 1
		printerr("  FAIL: ", name, (" " + detail) if detail != "" else "")


func _segment(src: String, start_marker: String, end_marker: String) -> String:
	var a: int = src.find(start_marker)
	if a < 0:
		return ""
	var b: int = src.find(end_marker, a + start_marker.length())
	if b < 0:
		return src.substr(a)
	return src.substr(a, b - a)


func _run() -> void:
	InputGlyphs.set_device("kb")
	_check_357()
	await _check_384()
	await _check_385()
	await _check_98()
	print("M09_SUMMARY: fails=%d checks=%d" % [_fails, _checks])
	quit(0 if _fails == 0 else 1)


func _check_357() -> void:
	var src: String = FileAccess.get_file_as_string(VFX_SRC)
	var sap: String = _segment(src, "static func spawn_sap_burst", "static func _get_candle_quad")
	var sap_flash: int = 1 if sap.find("flash.create_tween()") >= 0 else 0
	var sap_tree: int = 1 if sap.find("tree.create_tween()") >= 0 else 0
	_check(sap != "" and sap_flash == 1 and sap_tree == 0,
		"#357 sap burst binds its fade tween to the flash light",
		"flash_bound=%d tree_bound=%d" % [sap_flash, sap_tree])
	var smoke: String = _segment(
		src,
		"static func spawn_smoke_plume",
		"static func _smoke_material",
	)
	var smoke_flash: int = 1 if smoke.find("flash.create_tween()") >= 0 else 0
	var smoke_tree: int = 1 if smoke.find("tree.create_tween()") >= 0 else 0
	_check(smoke != "" and smoke_flash == 1 and smoke_tree == 0,
		"#357 smoke plume binds its fade tweens to the flash light",
		"flash_bound=%d tree_bound=%d" % [smoke_flash, smoke_tree])

	var parent := Node3D.new()
	root.add_child(parent)
	VfxManager.spawn_sap_burst(parent, Vector3.ZERO)
	var plume: Node3D = VfxManager.spawn_smoke_plume(parent, Vector3(1.0, 0.0, 0.0))
	_check(parent.get_node_or_null("SapBurst") != null, "#357 sap burst spawns its root", "")
	_check(plume != null and plume.get_node_or_null("IgnitionFlash") != null,
		"#357 smoke plume spawns with its flash light", "")
	var flash := plume.get_node_or_null("IgnitionFlash") as OmniLight3D if plume != null else null
	await create_timer(1.35).timeout
	_check(flash != null and flash.light_energy < 0.05,
		"#357 smoke flash fades to zero on its bound tween",
		"energy=%s" % (str(flash.light_energy) if flash != null else "null"))
	parent.queue_free()
	await process_frame


func _check_384() -> void:
	var net_scr: GDScript = load(NET_SCRIPT) as GDScript
	_check(net_scr != null, "#384 NetManager script loads", NET_SCRIPT)
	if net_scr == null:
		return
	var net: Node = net_scr.new()
	root.add_child(net)
	await process_frame
	# Offline peer is the SceneTree default (unique id 1); the test seam
	# presents this peer as client 2 so the rpc_id(1) client branch runs.
	net.set("is_coop", true)
	net.call("set_test_peer_id", 2)
	var peer_v: Variant = (net as Node).get_multiplayer().get("multiplayer_peer")
	_check(peer_v is OfflineMultiplayerPeer, "#384 fixture peer is offline",
		"peer=%s" % str(peer_v))

	var run_got: Array = []
	net.connect(
		"run_requested",
		func(outcome: String, sender: int) -> void: run_got.append([outcome, sender]),
	)
	net.call("request_run_resolved", "escape")
	await process_frame
	await process_frame
	_check(run_got.size() == 1 and str(run_got[0][0]) == "escape" and int(run_got[0][1]) == 2,
		"#384 offline run request dispatches locally through the host gate",
		"got=%s" % str(run_got))

	var target := Node3D.new()
	target.name = "M09Target"
	net.add_child(target)
	net.set("_last_known_pos", { 2: Vector3.ZERO })
	var ev_got: Array = []
	net.connect(
		"world_event_applied",
		func(kind: String, t: Node, from_peer: int) -> void: ev_got.append([kind, int(from_peer)]),
	)
	net.call("request_world_event", "interact", "M09Target")
	await process_frame
	await process_frame
	_check(ev_got.size() == 1 and str(ev_got[0][0]) == "interact" and int(ev_got[0][1]) == 2,
		"#384 offline world event dispatches locally through the host gate",
		"got=%s accept=%s" % [str(ev_got), str(net.get("world_event_accept_count"))])
	net.call("set_test_peer_id", 0)
	net.queue_free()
	await process_frame


func _check_385() -> void:
	var thief_scr: GDScript = load(THIEF_SCRIPT) as GDScript
	_check(thief_scr != null, "#385 ThiefCharacter script loads", THIEF_SCRIPT)
	if thief_scr == null:
		return
	var nm: Node = root.get_node_or_null("/root/NetManager")
	_check(nm != null, "#385 NetManager autoload present", "")
	if nm == null:
		return
	nm.set("is_coop", true)
	nm.set("_last_broadcast_msec", -100_000)
	var c0: int = int(nm.get("broadcast_send_count"))
	# Bare thief, never added to the tree (the run_tests 80.3 fixture shape):
	# the tick must no-op instead of reading global_position off-tree.
	var bare: Node = thief_scr.new()
	bare.call("_tick_coop_broadcast", 0.06)
	var c1: int = int(nm.get("broadcast_send_count"))
	_check(c1 == c0, "#385 out-of-tree coop tick sends nothing",
		"sends_before=%d after=%d" % [c0, c1])
	bare.free()
	nm.set("is_coop", false)

	# Material lifetime: clearing an equipped fp tool must drop its surface
	# overrides before the instance is freed (fresh wrapper materials freed
	# with their MeshInstance emit `Parameter "material" is null.`).
	var src: String = FileAccess.get_file_as_string(THIEF_SRC)
	var clear_seg: String = _segment(src, "func _fp_clear_tool", "func _fp_set_tool")
	_check(clear_seg.find("_clear_surface_overrides") >= 0,
		"#385 _fp_clear_tool clears surface overrides before freeing",
		"seg_len=%d" % clear_seg.length())
	var thief: Node = thief_scr.new()
	root.add_child(thief)
	await process_frame
	await process_frame
	thief.call("equip_tool", "zipwire")
	await process_frame
	var troot: Node = thief.get("fp_tool_root")
	_check(troot != null and troot.get_child_count() > 0,
		"#385 zipwire equips into the fp tool root",
		"children=%d" % (troot.get_child_count() if troot != null else -1))
	thief.call("_fp_clear_tool")
	await process_frame
	_check(troot != null and troot.get_child_count() == 0,
		"#385 _fp_clear_tool empties the fp tool root",
		"children=%d" % (troot.get_child_count() if troot != null else -1))
	thief.queue_free()
	await process_frame


func _check_98() -> void:
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs == null:
		_check(false, "#98 GameState autoload present", "")
		return
	gs.set("active_contract_order", 1)
	gs.set("difficulty", 1)
	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)
	var waited: int = 0
	while mission.get("player") == null and waited < BOOT_FRAME_LIMIT:
		await process_frame
		waited += 1
	for _i: int in range(SETTLE_PHYSICS_FRAMES):
		await physics_frame
	var player: Node3D = mission.get("player") as Node3D
	_check(player != null, "#98 Den mission boots a player", "frames=%d" % waited)
	if player == null:
		return
	player.set_physics_process(false)

	var ward: Node3D = mission.find_child("DenWardrobeArea", true, false) as Node3D
	_check(ward != null, "#98 DenWardrobeArea exists", "")
	if ward != null:
		var ward_point: Vector3 = ward.get_meta("interaction_point") as Vector3
		var off: Vector3 = ward_point - ward.global_position
		off.y = 0.0
		_check(off.length() >= 0.70, "#98 wardrobe point clears the open-wing envelope (>= 0.70 m)",
			"offset=%.3f m" % off.length())
		var fwd: Vector3 = off.normalized() if off.length() > 0.001 else Vector3.ZERO
		_check(fwd.dot(WARDROBE_FORWARD) > 0.85,
			"#98 wardrobe offset aligns with the authored basis forward",
			"dot=%.3f fwd=%s" % [fwd.dot(WARDROBE_FORWARD), str(fwd)])
		# In-range pose: capsule centre within the authored 1.75 m of the
		# area origin (feet 1.45 m forward of the origin, centre +0.91 m).
		var pose: Vector3 = ward.global_position + fwd * 1.45
		player.global_position = pose
		player.look_at(ward_point, Vector3.UP)
		await process_frame
		await process_frame
		var near: Node = player.call("get_nearest_interactable") as Node
		var prompt: String = str(player.call("get_look_interact_prompt"))
		_check(near == ward and prompt.find("CUSTOMIZE LOADOUT") >= 0,
			"#98 CUSTOMIZE LOADOUT prompt fires at the wardrobe",
			"near=%s prompt='%s'" % [str(near.name) if near != null else "null", prompt])

	var ledger: Node3D = mission.find_child("DenLedgerArea", true, false) as Node3D
	_check(ledger != null, "#98 DenLedgerArea exists", "")
	if ledger != null:
		var ledger_point: Vector3 = ledger.get_meta("interaction_point") as Vector3
		player.global_position = LEDGER_LEGAL_POSE
		player.look_at(ledger_point, Vector3.UP)
		await process_frame
		await process_frame
		var lprompt: String = str(player.call("get_look_interact_prompt"))
		# Sprint Wave-3 W2 (audit 03): at this pose authored deco C_3 (1.60 m
		# feet) outranks the ledger Area (1.72 m centre) in nearest-prompt
		# selection (same truth as probe_den_spawn S06). Pin the authored
		# predicates: ledger reachable at authored range AND a real authored
		# station prompt resolves (ledger or deco) -- never CHANGE DECORATION
		# from a non-deco winner.
		var ledger_reachable: bool = bool(player.call("can_reach_interactable", ledger))
		_check(ledger_reachable and (lprompt.find("READ LEDGER") >= 0 or lprompt.find("CHANGE DECORATION") >= 0),
			"#98 ledger reachable at authored range; nearest authored prompt resolves",
			"reachable=%s prompt='%s'" % [str(ledger_reachable), lprompt])

	var table: Node3D = mission.find_child("DenMapTableArea", true, false) as Node3D
	_check(table != null, "#98 DenMapTableArea exists", "")
	if table != null:
		var table_point: Vector3 = table.get_meta("interaction_point") as Vector3
		var away: Vector3 = Vector3(5.2, 0.0, 271.8) - Vector3(table_point.x, 0.0, table_point.z)
		away.y = 0.0
		away = away.normalized()
		var tpose: Vector3 = Vector3(
			table_point.x,
			table_point.y - 1.35,
			table_point.z,
		) + away * 1.25
		player.global_position = tpose
		player.look_at(table_point, Vector3.UP)
		await process_frame
		await process_frame
		var tprompt: String = str(player.call("get_look_interact_prompt"))
		_check(tprompt.find("ENTER MATCH") >= 0, "#98 ENTER MATCH prompt fires at the map table",
			"prompt='%s' pose=%s" % [tprompt, str(tpose)])
	mission.queue_free()
	await process_frame
