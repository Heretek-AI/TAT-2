extends SceneTree
## Headless probe for issue #255 (Den UI / playtest).
## Run: tools/godot --headless --path game --script res://tests/probe_den_ui.gd
## Prints DEN_UI and exits non-zero on failure.

const BOOT_FRAME_LIMIT: int = 7200
const SETTLE: int = 30

var _fails: int = 0
var _checks: int = 0


func _initialize() -> void:
	# Without this the SceneTree idles forever and the gate hits its timeout:
	# the probe defines `_run()` but nothing used to call it (fixed 2026-12-02).
	_run.call_deferred()


func _check(ok: bool, name: String, detail: String) -> void:
	_checks += 1
	if ok:
		print("  ok: ", name, " ", detail)
	else:
		_fails += 1
		printerr("  FAIL: ", name, " ", detail)


func _boot(order: int, map_id: String) -> Node:
	var gs: Node = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("active_contract_order", order)
		if order == 0:
			gs.set("active_map_id", map_id)
	var mission: Node = (load("res://scenes/mission.tscn") as PackedScene).instantiate()
	root.add_child(mission)
	var waited: int = 0
	while mission.get("player") == null and waited < BOOT_FRAME_LIMIT:
		await process_frame
		waited += 1
	for _i in range(SETTLE):
		await physics_frame
	return mission


func _find_by_script(group: String, suffix: String) -> Node:
	for n in get_nodes_in_group(group):
		if n.get_script() != null and str(n.get_script().resource_path).ends_with(suffix):
			return n
	return null


func _run() -> void:
	InputGlyphs.set_device("kb")

	# --- Den boot: prompts + gramophone + telescope ---
	var den: Node = await _boot(1, "thieves_den")

	# (1) no bare ON/OFF Den prompt — EXCEPT the gramophone. Steam KF09 shows
	# the bare `[F] TURN OFF` on the gramophone and ST_Interactables carries
	# no object noun (PromptTurnOn/PromptTurnOff only); H-M23 (#338) removed
	# the port-invented " MUSIC" suffix, so the bare verb is authored here.
	var bare: Array[String] = []
	for n in get_nodes_in_group("interactables"):
		var p: String = ""
		if n.has_method("get_interact_prompt"):
			p = str(n.call("get_interact_prompt"))
		var up: String = p.to_upper()
		var script_path: String = "" if n.get_script() == null else str(n.get_script().resource_path)
		var is_gramophone: bool = script_path.ends_with("den_gramophone_area.gd")
		# Swarm #16: the authored BP_ToggleableDeskLightA3 (TATInteractableToggle)
		# uses the same bare PromptTurnOn/PromptTurnOff rows — exempt like the
		# gramophone; its toggle is asserted below.
		var is_desk_lamp: bool = script_path.ends_with("den_desk_lamp_area.gd")
		# Sprint Wave-3 W2 (audit 03): the candelabra + wall-light toggles use
		# the same authored bare PromptTurnOn/PromptTurnOff rows -- exempt
		# like the gramophone/desk lamp; their toggles are asserted below.
		var is_candelabra: bool = script_path.ends_with("den_candelabra_area.gd")
		var is_wall_light: bool = script_path.ends_with("den_wall_light_area.gd")
		var is_bare_verb: bool = up == "[F] TURN ON" or up == "[F] TURN OFF" or up == "TURN ON" or up == "TURN OFF"
		if (is_bare_verb
				and not is_gramophone
				and not is_desk_lamp
				and not is_candelabra
				and not is_wall_light):
			bare.append(str(n.name) + ":" + p)
	_check(bare.is_empty(),
		"no Den prompt is a bare ON/OFF (gramophone + authored desk lamp exempt: bare verbs)",
		"bare=%s" % str(bare))

	# Swarm #16: authored desk-lamp toggle exists, flips prompt + lit state.
	var lamp: Node = _find_by_script("interactables", "den_desk_lamp_area.gd")
	_check(lamp != null, "authored desk-lamp interactable exists", "")
	if lamp != null:
		var was_lit: bool = bool(lamp.get("lit"))
		var prompt0: String = str(lamp.call("get_interact_prompt"))
		lamp.call("interact", null)
		var flipped: bool = bool(lamp.get("lit")) != was_lit
		var prompt1: String = str(lamp.call("get_interact_prompt"))
		_check(flipped and prompt1 != prompt0,
			"desk lamp toggles lit state and prompt",
			"lit0=%s prompt0=%s prompt1=%s" % [str(was_lit), prompt0, prompt1])
		lamp.call("interact", null)

	# Sprint Wave-3 W2 (audit 03 cluster 1): candelabra + wall-light toggles
	# exist and flip authored light state (spot visible) + prompt.
	for script_suffix: String in ["den_candelabra_area.gd", "den_wall_light_area.gd"]:
		var styled: Node = _find_by_script("interactables", script_suffix)
		_check(styled != null, "authored toggle interactable exists: " + script_suffix, "")
		if styled != null:
			var s_was: bool = bool(styled.get("lit"))
			var s_p0: String = str(styled.call("get_interact_prompt"))
			styled.call("interact", null)
			var s_flipped: bool = bool(styled.get("lit")) != s_was
			var s_p1: String = str(styled.call("get_interact_prompt"))
			_check(s_flipped and s_p1 != s_p0,
				script_suffix + " toggles lit state and prompt",
				"lit0=%s prompt0=%s prompt1=%s" % [str(s_was), s_p0, s_p1])
			styled.call("interact", null)
	# Sprint Wave-3 W2 (audit 03 P1): deco pedestals at authored anchors
	# (4 major areas), gramophone at the authored phonograph root.
	var deco_count: int = 0
	for dn: Node in get_nodes_in_group("interactables"):
		var dn_path: String = "" if dn.get_script() == null else str(dn.get_script().resource_path)
		if dn_path.ends_with("den_decoration_pedestal.gd"):
			deco_count += 1
	_check(
		deco_count == 4,
		"four authored deco pedestals spawned (actors export)",
		"count=%d" % deco_count,
	)

	# gramophone subject + cue request
	var gram: Node = _find_by_script("interactables", "den_gramophone_area.gd")
	_check(gram != null, "gramophone interactable exists", "")
	if gram != null:
		var gp: String = str(gram.call("get_interact_prompt"))
		# H-M23 (#338): the authored gramophone prompt is the bare verb
		# (KF09 `[F] TURN OFF`); the port-invented " MUSIC" noun is gone.
		_check(gp.to_upper().find("TURN ON") >= 0 or gp.to_upper().find("TURN OFF") >= 0,
			"gramophone prompt is the authored bare verb", "prompt=%s" % gp)
		_check(gp.to_upper().find("MUSIC") < 0,
			"gramophone prompt carries no invented MUSIC noun", "prompt=%s" % gp)
		gram.call("interact", null)
		var cue: String = str(gram.get("last_sfx_cue"))
		_check(cue != "", "gramophone records a cue request on interact", "cue=%s" % cue)

	# telescope ponder vista branch (M4 #10): the Den hub always stages the
	# world-space DenWindowVista, so ponder shows the authored world (full
	# cull mask, no camera-space diorama). The diorama — and its spinning
	# cheese — is a fallback only, exercised below with the world vista
	# removed. Same spin intent, honest branch (NOTES M4).
	var mc: Node = den
	_check(mc.has_method("toggle_telescope_ponder"), "telescope ponder method exists", "")
	var world_vista: Node = mc.get_node_or_null("DenWindowVista")
	_check(world_vista != null, "world DenWindowVista staged in hub", "")
	# enter ponder (world branch)
	mc.call("toggle_telescope_ponder")
	await process_frame
	await physics_frame
	var pcam_w: Camera3D = mc.get("_ponder_cam") as Camera3D
	var cheese_w: Node = mc.get("_ponder_cheese")
	_check(pcam_w != null and pcam_w.cull_mask == 0xfffff and cheese_w == null,
		"ponder shows authored world (full cull, no diorama)",
		"cull=%s cheese=%s" % [str(pcam_w.cull_mask) if pcam_w != null else "null", str(cheese_w)])
	# exit ponder, remove the world vista, re-enter: fallback diorama + spin
	mc.call("toggle_telescope_ponder")
	await process_frame
	await physics_frame
	if world_vista != null:
		world_vista.queue_free()
		await process_frame
	mc.call("toggle_telescope_ponder")
	await process_frame
	await physics_frame
	var cheese: Node = mc.get("_ponder_cheese")
	_check(cheese != null and is_instance_valid(cheese), "ponder cheese node exists (fallback)", "")
	var before: float = 0.0
	if cheese != null and is_instance_valid(cheese):
		before = (cheese as Node3D).rotation.y
	# spin over N ticks
	for _i in range(10):
		await process_frame
	var after: float = 0.0
	if cheese != null and is_instance_valid(cheese):
		after = (cheese as Node3D).rotation.y
	_check(
		cheese != null and is_instance_valid(cheese) and absf(after - before) > 0.0001,
		"cheese rotates while pondering",
		"before=%.5f after=%.5f" % [before, after],
	)
	# exit ponder
	mc.call("toggle_telescope_ponder")
	await process_frame
	await physics_frame
	var cheese2: Variant = mc.get("_ponder_cheese")
	_check(
		cheese2 == null or not is_instance_valid(cheese2),
		"cheese spin stops on exit (node freed)",
		"",
	)

	# --- Guildhall boot: candle invented_white ---
	den.queue_free()
	await process_frame
	var gh: Node = await _boot(0, "guildhall")
	var ll: Node = gh.get("level_loader")
	var iw: int = 0
	var mats: Array = []
	if ll != null:
		iw = int(ll.call("invented_white_count"))
		var m_v: Variant = ll.get("invented_white_materials")
		if m_v is Array:
			mats = (m_v as Array)
	_check(
		iw == 0,
		"candle flame does not increment invented_white",
		"count=%d mats=%s" % [iw, str(mats)],
	)
	_check(
		not mats.has("/Game/Art/Environment/Lights/Candles/MI_FlameCandleOrangeB"),
		"candle flame material not in invented_white list",
		str(mats),
	)

	print("DEN_UI %s checks=%d fails=%d" % ["PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)
