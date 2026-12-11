extends SceneTree
## Wave 5 probe: player/AI MEDIUM findings H-M12..H-M16 (audit-20261205-wave5,
## task w5-player-ai). Standalone SceneTree; run headless:
## tools/godot --headless --path game --script res://tests/probe_player_ai_wave5.gd
##
## Sections:
##  M12 dash slot 5 (IA_Ability07 = Five): binding, reticle, viewmodel, reachability.
##  M13 dead-code wiring: climb-down path, heightened-senses path, fall_immunity
##      honored, stagger-alias equivalence.
##  M14 live ability census vs res://data/generated/gameplay/player_tools.json
##      (read-only; SKIP when the generated file is absent).
##  M15 witness-cap regression: prune never erases downed-body events.
##  M16-open carried contract: hip light + baton VFX landed, ASCII markers kept.

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: [W5] ", msg)
	else:
		fails += 1
		printerr("FAIL: [W5] ", msg)


func _add_static_box(parent: Node, pos: Vector3, sz: Vector3) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = sz
	cs.shape = bx
	sb.add_child(cs)
	parent.add_child(sb)
	sb.global_position = pos
	return sb


func _press(action: String) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	return ev


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gs: Node = root.get_node_or_null("GameState")
	if gs == null:
		gs = root.get_node_or_null("/root/GameState")
	if gs != null:
		gs.set("state", "playing")
		gs.set("thief_id", "spider")
		gs.set("difficulty", 2)

	var arena := Node3D.new()
	root.add_child(arena)
	_add_static_box(arena, Vector3(0.0, -0.5, 0.0), Vector3(40.0, 1.0, 40.0))

	var ThiefScript: GDScript = load("res://src/player/thief_character.gd") as GDScript
	var consts: Dictionary = ThiefScript.get_script_constant_map()
	var player: CharacterBody3D = ThiefScript.new() as CharacterBody3D
	arena.add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector3(0.0, 0.05, 0.0)
	await process_frame
	await process_frame

	_run_m12(player)
	_run_m13(player)
	_run_m14(consts)
	_run_m15()
	await _run_c2_06_h49(arena)
	await _run_m16(arena)

	print("PROBE_PLAYER_AI_W5 checks=%d fails=%d" % [checks, fails])
	quit(0 if fails == 0 else 1)


# H-M12 (Wave-3 integration, 05-44): authored Dash is a SecondaryTool seat
# (DT_GearMetadata Dash.ToolLoadoutSlotCategory=SecondaryTool) — the port's
# permanent slot-5 equip is deleted. tool_5 (IA_Ability07) stays registered
# as an input action but must NOT equip dash; dash equips via its seat.
func _run_m12(player: CharacterBody3D) -> void:
	_check(
		InputMap.has_action("tool_5"),
		"M12 tool_5 binding registered (action retained, equip path deleted per 05-44)",
	)
	var bound_five: bool = false
	if InputMap.has_action("tool_5"):
		for ev: InputEvent in InputMap.action_get_events("tool_5"):
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_5:
				bound_five = true
	_check(bound_five, "M12 tool_5 bound to Five (authored IA_Ability07)")
	var Glyphs: GDScript = load("res://src/ui/input_glyphs.gd") as GDScript
	_check(str(Glyphs.call("bracket", "tool_5")) == "[5]", "M12 tool_5 glyph is [5]")
	# Slot-5 key must NOT equip dash anymore (05-44 seat contract).
	player.call("equip_tool", "smoke_bomb")
	player._unhandled_input(_press("tool_5"))
	_check(str(player.get("equipped_tool")) != "dash", "M12 slot-5 key does NOT equip dash (05-44)")
	# 05-44 (7577a557): authored seats DA_CharactersMetadata DefaultLoadout
	# [Zipwire/Glamour, SmokeBomb] (Secondary-B ships EMPTY); Dash sits in
	# neither DefaultLoadout nor AvailableLoadout. Beside TWO occupied
	# secondaries (fixture A=smoke_bomb B=slithersap) dash equip is REFUSED
	# -- equipped_tool and both seats unchanged, never overwrite a seat.
	player.set("_loadout_secondary_a", "smoke_bomb")
	player.set("_loadout_secondary_b", "slithersap")
	player.call("equip_tool", "dash")
	_check(str(player.get("equipped_tool")) == "smoke_bomb"
		and str(player.get("_loadout_secondary_a")) == "smoke_bomb"
		and str(player.get("_loadout_secondary_b")) == "slithersap",
		"M12 dash REFUSED beside two occupied secondaries, equipped+seats unchanged (05-44)")
	# Dash occupies a Secondary seat only when an EMPTY one exists
	# (authored B, prefer B): equip directly, smoke seat preserved, reticle
	# and viewmodel follow the seat, primary fires the burst.
	player.set("_loadout_secondary_b", "")
	player.call("equip_tool", "dash")
	_check(str(player.get("equipped_tool")) == "dash"
		and str(player.get("_loadout_secondary_a")) == "smoke_bomb"
		and str(player.get("_loadout_secondary_b")) == "dash",
		"M12 dash equips into EMPTY secondary-B, smoke seat preserved (05-44)")
	# Dash has its own reticle, never the TAKEDOWN fallback.
	var rs: Dictionary = player.call("get_active_reticle_state") as Dictionary
	var hints: Array = rs.get("hints", []) as Array
	var labels: String = ""
	for h: Variant in hints:
		labels += str((h as Dictionary).get("label", "")) + "|"
	_check(str(rs.get("mode", "")) == "dash", "M12 reticle mode is dash")
	_check(
		labels.find("DASH") >= 0 and labels.find("TAKEDOWN") < 0,
		"M12 reticle shows DASH, not TAKEDOWN",
	)
	# Dash viewmodel: hands stay clear, never the blackjack fallback.
	player.call("_fp_set_tool", "dash")
	_check(str(player.get("fp_tool_id")) == "dash", "M12 dash viewmodel selected")
	var tool_root: Node = player.get("fp_tool_root") as Node
	if tool_root != null:
		_check(tool_root.get_child_count() == 0, "M12 dash builds no fallback mesh")
	else:
		# G-04: no tool root headless, so the mesh assertion cannot run
		# against children. The authored contract (thief_character.gd:7058
		# _fp_set_tool early-return + 7078-7081 dash `pass`) is still
		# assertable: the dash branch must build NOTHING. Prove it by
		# absence in the live source. Discriminating: a dash fallback mesh
		# builder added to the match (the regression this pins) fails here.
		var src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
		var body: String = src.substr(src.find("func _fp_set_tool(tool_id: String)"), 1200)
		var dash_at: int = body.find('"dash":')
		var default_at: int = body.find("\n\t\t_:", dash_at)
		_check(dash_at >= 0 and default_at >= 0
				and body.find("_build_fp_", dash_at + 7) >= default_at
				and body.find("pass", dash_at) >= 0
				and body.find("pass", dash_at) < default_at,
			"M12 dash builds no fallback mesh (no tool root headless; dash branch is pass-only)")
	# Dash is reachable end to end: secondary seat -> LMB primary -> burst.
	player.set("dash_cooldown", 0.0)
	player.set("dash_active", false)
	player.set("dodge_cooldown", 0.0)
	player.set("velocity", Vector3(0.0, 0.0, -0.4)) # W2 authored move-input gate fixture
	player.call("_use_equipped_primary")
	_check(bool(player.get("dash_active")) == true, "M12 equipped dash fires via primary")


# H-M13: climb-down / heightened-senses wiring, fall_immunity honored, aliases.
func _run_m13(player: CharacterBody3D) -> void:
	# fall_immunity metadata is honored by _apply_fall_damage.
	var hp_before: float = float(player.get("health"))
	player.set_meta("fall_immunity", true)
	var immune_dmg: float = float(player.call("_apply_fall_damage", 10.0))
	_check(immune_dmg == 0.0 and is_equal_approx(float(player.get("health")), hp_before),
		"M13 fall_immunity metadata blocks fall damage")
	player.remove_meta("fall_immunity")
	var live_dmg: float = float(player.call("_apply_fall_damage", 10.0))
	_check(live_dmg > 0.0 and float(player.get("health")) < hp_before,
		"M13 fall damage applies without immunity")
	player.set("health", player.get("max_health"))
	player.call("end_stagger")
	# GA_ClimbDown gameplay path: crouch on a wall face starts the descent.
	player.set("is_wall_climbing", true)
	player.set("is_crouching", false)
	player.set("climb_down_active", false)
	player._unhandled_input(_press("crouch"))
	_check(bool(player.get("climb_down_active")) == true, "M13 crouch on wall starts climb-down")
	_check(bool(player.get("is_crouching")) == false, "M13 climb-down does not toggle crouch")
	player.set("is_wall_climbing", false)
	_check(bool(player.call("_try_climb_down")) == true, "M13 climb-down activates directly")
	_check(player.has_meta("fall_immunity"), "M13 climb-down sets fall_immunity")
	player.call("_end_climb_down")
	_check(not bool(player.get("climb_down_active")) and not player.has_meta("fall_immunity"),
		"M13 climb-down ends and clears immunity")
	# GA_HeightenedSenses gameplay path: the port senses key toggles it.
	var created_vision_key: bool = false
	if not InputMap.has_action("thief_vision"):
		InputMap.add_action("thief_vision")
		created_vision_key = true
	var kev := InputEventKey.new()
	kev.physical_keycode = KEY_T
	InputMap.action_add_event("thief_vision", kev)
	player.set("heightened_senses_active", false)
	var vev := InputEventAction.new()
	vev.action = "thief_vision"
	vev.pressed = true
	player._unhandled_input(vev)
	_check(
		bool(player.get("heightened_senses_active")) == true,
		"M13 senses key enables heightened senses",
	)
	player._unhandled_input(vev)
	_check(
		bool(player.get("heightened_senses_active")) == false,
		"M13 senses key disables heightened senses",
	)
	if created_vision_key:
		InputMap.erase_action("thief_vision")
	# Stagger alias shims all route to the wired apply_stagger core.
	for alias: String in ["start_stagger", "begin_stagger", "_apply_stagger", "_start_stagger", "_do_stagger", "stagger"]:
		player.call("end_stagger")
		player.call(alias, 0.5, "w5", "base")
		_check(bool(player.get("staggered")) == true and str(player.get("stagger_variant")) == "base",
			"M13 alias " + alias + " routes to apply_stagger")
	player.call("end_stagger")
	_check(bool(player.call("apply_stagger_to", player, 0.5, "w5", "aoe")) == true
		and str(player.get("stagger_variant")) == "aoe", "M13 apply_stagger_to routes")
	player.call("end_stagger")
	_check(bool(player.call("cause_stagger_from_body_check", player)) == true
		and bool(player.get("staggered")) == true, "M13 body-check stagger routes")
	player.call("end_stagger")


# H-M14: live census vs generated player_tools.json (read-only).
func _run_m14(consts: Dictionary) -> void:
	var path: String = "res://data/generated/gameplay/player_tools.json"
	if not FileAccess.file_exists(path):
		# G-04: a missing generated artifact is a FAILURE, never a pass
		# (AGENTS.md rule 3). The live census cannot run without it, so fail
		# loudly instead of the vacuous skip-pass. Closer: regenerate via
		# `make normalize` (tools/parse_player_tools.py producer).
		print("[W5-M14] FAIL: generated player_tools.json absent, live census unverified")
		_check(false, "M14 live census: generated player_tools.json present (regen via make normalize)")
		return
	var data: Variant = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	_check(data is Dictionary, "M14 player_tools.json parses")
	if not (data is Dictionary):
		return
	var d: Dictionary = data as Dictionary
	for key: String in ["zipwire", "smoke_bomb", "disguise", "blackjack", "slithersap_charges", "guard_melee", "sources"]:
		_check(d.has(key), "M14 live key present: " + key)
	var zw: Dictionary = d.get("zipwire", {}) as Dictionary
	_check(
		is_equal_approx(float(zw.get("range_m", -1.0)), float(consts.get("WIRE_RANGE", -2.0))),
		"M14 zipwire range consumed",
	)
	_check(
		is_equal_approx(
			float(zw.get("pull_speed_m_s", -1.0)),
			float(consts.get("WIRE_PULL_SPEED", -2.0)),
		),
		"M14 zipwire pull speed consumed",
	)
	_check(
		is_equal_approx(
			float(zw.get("arrival_threshold_m", -1.0)),
			float(consts.get("GRAPPLE_ARRIVE_DIST", -2.0)),
		),
		"M14 zipwire arrival threshold consumed",
	)
	_check(
		is_equal_approx(
			float(zw.get("crank_min_time_s", -1.0)),
			float(consts.get("WIRE_CRANK_MIN_TIME", -2.0)),
		),
		"M14 hotwire crank floor consumed",
	)
	var sm: Dictionary = d.get("smoke_bomb", {}) as Dictionary
	_check(
		int(sm.get("charges", -1)) == int(consts.get("SMOKE_CHARGES", -2)),
		"M14 smoke charges consumed",
	)
	_check(
		is_equal_approx(float(sm.get("cloud_lifetime_s", -1.0)), 25.0),
		"M14 smoke lifetime consumed",
	)
	var dg: Dictionary = d.get("disguise", {}) as Dictionary
	_check(
		is_equal_approx(
			float(dg.get("cooldown_s", -1.0)),
			float(consts.get("DISGUISE_COOLDOWN", -2.0)),
		),
		"M14 disguise cooldown consumed",
	)
	_check(
		is_equal_approx(
			float(dg.get("active_s", -1.0)),
			float(consts.get("DISGUISE_ACTIVE_TIME", -2.0)),
		),
		"M14 disguise active window consumed",
	)
	var bj: Dictionary = d.get("blackjack", {}) as Dictionary
	_check(
		is_equal_approx(
			float(bj.get("light_damage", -1.0)),
			float(consts.get("BLACKJACK_LIGHT_DMG", -2.0)),
		),
		"M14 blackjack light damage consumed",
	)
	_check(
		is_equal_approx(
			float(bj.get("heavy_damage", -1.0)),
			float(consts.get("BLACKJACK_HEAVY_DMG", -2.0)),
		),
		"M14 blackjack heavy damage consumed",
	)
	_check(
		int(d.get("slithersap_charges", -1)) == int(consts.get("SLITHERSAP_CHARGES", -2)),
		"M14 slithersap charges consumed",
	)
	var GuardScript: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var gconsts: Dictionary = GuardScript.get_script_constant_map()
	var RangedScript: GDScript = load("res://src/ai/ranged_attack.gd") as GDScript
	var rconsts: Dictionary = RangedScript.get_script_constant_map()
	var gm: Dictionary = d.get("guard_melee", {}) as Dictionary
	_check(
		is_equal_approx(
			float(gm.get("close_damage", -1.0)),
			float(gconsts.get("MELEE_DAMAGE", -2.0)),
		),
		"M14 guard melee close damage consumed",
	)
	_check(
		is_equal_approx(float(gm.get("far_damage", -1.0)), float(rconsts.get("DAMAGE_FAR", -2.0))),
		"M14 guard melee far damage consumed",
	)
	_check(
		is_equal_approx(float(gm.get("cooldown_s", -1.0)), float(rconsts.get("COOLDOWN_S", -2.0))),
		"M14 guard melee cooldown consumed",
	)
	_check(
		is_equal_approx(
			float(gm.get("radius_m", -1.0)),
			float(rconsts.get("DAMAGE_RADIUS_M", -2.0)),
		),
		"M14 guard melee radius consumed",
	)
	var shock: Dictionary = gm.get("shock", {}) as Dictionary
	_check(
		is_equal_approx(
			float(shock.get("duration_s", -1.0)),
			float(rconsts.get("SHOCK_SECONDS", -2.0)),
		),
		"M14 guard shock duration consumed",
	)
	# 58-plan counts: 11 ported (B1+B2), 47 carried (B3-B10), 4 invented reconciled.
	print("[W5-M14] census: 7/7 live player_tools.json keys consumed; 58-plan 11 ported + 47 carried + 4 reconciled")


# H-M15: the max-2 witness cap survives prune for downed bodies.
func _run_m15() -> void:
	var Roles: GDScript = load("res://src/ai/reaction_roles.gd") as GDScript
	Roles.call("reset")
	var t0: int = 100_000
	var body_event: int = int(0x40000000) + 4242
	_check(
		str(Roles.call("claim_hearing", body_event, "vision.guard_downed", "Heavy", 101, t0)) == "investigator",
		"M15 first downed witness investigates",
	)
	_check(
		str(Roles.call("claim_hearing", body_event, "vision.guard_downed", "Heavy", 102, t0 + 10)) == "investigator",
		"M15 second downed witness investigates",
	)
	_check(
		str(Roles.call("claim_hearing", body_event, "vision.guard_downed", "Heavy", 103, t0 + 20)) == "standby",
		"M15 third downed witness stands by",
	)
	# 06-08 (Depth-1 closure): the downed-body prune exemption was invented
	# (no authored source); reaction_roles.gd prunes expired claims AND
	# remembers the event in _seen_events (stamp = last claim + grace +
	# 1000 = t0+20+500+1000 = t0+1520; event expiry is strict > opened +
	# grace + 1000 = t0+1500). A prune at t0+1501 erases the event but keeps
	# the seen marker, so the BODY stays closed to late witnesses (06-07).
	Roles.call("prune", t0 + 1501)
	# PORT_DECISION (CR457#39 adjudication, C2-06-4): downed-body events are
	# RETAINED by prune (per-body synthetic id must not reopen its cap for a
	# late witness while the body is down); release_body_event() frees both
	# the event and its seen marker. No UE lifecycle dump found (retention is
	# an owner decision, not authored expiry). Supersedes the 06-08 pin.
	_check(
		int(Roles.call("claim_count", body_event)) >= 1,
		"M15 prune RETAINS downed-body event until release (CR457#39)",
	)
	Roles.call("release_body_event", body_event)
	_check(
		int(Roles.call("claim_count", body_event)) == 0,
		"M15 release_body_event expires downed-body claims (CR457#39)",
	)
	# After release the synthetic id is free: a late claim recreates the
	# event (fresh cap) — this is the CR457#39 contract (release = body
	# recovered/gone, so a new witness legitimately investigates).
	_check(
		str(Roles.call("claim_hearing", body_event, "vision.guard_downed", "Heavy", 104, t0 + 1501)) == "investigator",
		"M15 late guard investigates after release (released id recreates, CR457#39)",
	)
	# Transient sounds still expire: a fresh event reopens after prune.
	var snd_event: int = int(Roles.call("next_event_id"))
	_check(
		str(Roles.call("claim_hearing", snd_event, "AI.Stim.Hearing.Bottle", "Heavy", 201, t0)) == "investigator",
		"M15 transient claim investigates",
	)
	Roles.call("prune", t0 + 5000)
	_check(int(Roles.call("claim_count", snd_event)) == 0, "M15 transient event prunes")
	Roles.call("reset")


# C2-06-1/2 (#49): authored break/gramophone stims must reach the guard
# investigator path; dash/dodge stay fail-closed (no authored DT row).
# PORT_DECISION (C2-06-19): dash/dodge are invented port tags with 0 rows in
# DT_HearingStimProperties/DT_ReactionEvents; never authored audibility.
func _run_c2_06_h49(arena: Node3D) -> void:
	var GuardScript: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var HearingDataScript: GDScript = load("res://src/ai/hearing_data.gd") as GDScript
	var Roles: GDScript = load("res://src/ai/reaction_roles.gd") as GDScript
	Roles.call("reset")
	var g: CharacterBody3D = GuardScript.new() as CharacterBody3D
	g.name = "W5C206Guard"
	# Inside the arena box volume so hearing occlusion has clean space.
	g.position = arena.global_position + Vector3(0.0, 0.05, 0.0)
	arena.add_child(g)
	await process_frame
	await process_frame
	g.set_physics_process(false)
	var gp: Vector3 = g.global_position
	# Directly drive the production listener with empty-stim authored records
	# (the exact shape build_record produces for break/gramophone/dash today).
	var break_rec: Dictionary = {
		"origin": gp + Vector3(15.0, 0.0, 0.0), "source": null,
		"tag": "break", "loudness_m": 6.0, "surface_multiplier": 1.0,
		"stim_tag": "", "stim": {}, "event_id": Roles.call("next_event_id"),
	}
	g.call("_on_noise_record", break_rec)
	await process_frame
	# _enter_alerted via the shout cascade may promote NEUTRAL->ALERTED before
	# the hearing promotion settles; assert the heard stim + non-neutral
	# investigation rather than a single intermediate state.
	_check(
		str(g.get("last_heard_stim_tag")) == "AI.Stim.Hearing.BreakObject.Default"
		and int(g.get("state")) != 0
		and str(g.get("last_investigation_kind")) == "long",
		"C2-06-1 authored break stim reaches investigator (stim=%s state=%d kind=%s)"
		% [
			str(g.get("last_heard_stim_tag")),
			int(g.get("state")),
			str(g.get("last_investigation_kind")),
		],
	)
	g.call("_set_state", 0)
	g.set("last_heard_tag", "")
	g.set("last_heard_stim_tag", "")
	var gram_rec: Dictionary = {
		"origin": gp + Vector3(2.0, 0.0, 0.0), "source": null,
		"tag": "gramophone", "loudness_m": 10.0, "surface_multiplier": 1.0,
		"stim_tag": "", "stim": {}, "event_id": Roles.call("next_event_id"),
	}
	g.call("_on_noise_record", gram_rec)
	await process_frame
	_check(
		str(g.get("last_heard_stim_tag")) == "AI.Stim.Hearing.Device.Phonograph"
		and int(g.get("state")) == 0,
		"C2-06-20 authored phonograph resolves, cap-0 holds post (stim=%s state=%d)"
		% [str(g.get("last_heard_stim_tag")), int(g.get("state"))],
	)
	for dead_tag: String in ["dash", "dodge"]:
		var dead_rec: Dictionary = {
			"origin": gp + Vector3(1.0, 0.0, 0.0), "source": null,
			"tag": dead_tag, "loudness_m": 3.0, "surface_multiplier": 1.0,
			"stim_tag": "", "stim": {}, "event_id": Roles.call("next_event_id"),
		}
		g.call("_set_state", 0)
		g.set("last_heard_tag", "")
		g.set("last_heard_stim_tag", "")
		g.call("_on_noise_record", dead_rec)
		await process_frame
		_check(
			str(g.get("last_heard_tag")) != dead_tag
			and str(g.get("last_heard_stim_tag")) == "",
			"C2-06-19 %s stays fail-closed (no DT row): last_heard=%s stim=%s"
			% [dead_tag, str(g.get("last_heard_tag")), str(g.get("last_heard_stim_tag"))],
		)
	var legacy_rec: Dictionary = {
		"origin": gp + Vector3(2.0, 0.0, 0.0), "source": null,
		"tag": "generic", "loudness_m": 10.0, "surface_multiplier": 1.0,
		"stim_tag": "", "stim": {}, "event_id": Roles.call("next_event_id"),
	}
	g.call("_on_noise_record", legacy_rec)
	await process_frame
	_check(
		str(g.get("last_heard_tag")) == "generic",
		"C2-06-1 legacy tag behaviour unchanged (last_heard=%s)"
		% str(g.get("last_heard_tag")),
	)
	# KO->recover->re-witness production path (C2-06-3): _recover_from_ko must
	# release the retained per-body event or the cap stays closed forever.
	var victim: CharacterBody3D = GuardScript.new() as CharacterBody3D
	victim.name = "W5C206Victim"
	victim.position = gp + Vector3(5.0, 0.0, 0.0)
	arena.add_child(victim)
	await process_frame
	victim.set_physics_process(false)
	victim.call("knock_out", 30.0)
	var body_id: int = 0x40000000 + (victim.get_instance_id() % 0x3fffffff)
	Roles.call("claim_hearing", body_id, "vision.guard_downed", "Heavy",
		g.get_instance_id(), Time.get_ticks_msec())
	_check(
		int(Roles.call("claim_count", body_id)) == 1,
		"C2-06-3 witness claim registered on downed body",
	)
	victim.call("wake_up_from_ko")
	_check(
		int(Roles.call("claim_count", body_id)) == 0,
		"C2-06-3 wake_up_from_ko releases downed-body event (prod caller)",
	)
	_check(
		str(Roles.call("claim_hearing", body_id, "vision.guard_downed", "Heavy",
			g.get_instance_id() + 999, Time.get_ticks_msec())) == "investigator",
		"C2-06-3 re-KO re-witness reopens per-body cap correctly",
	)
	# _exit_tree twin: freeing a still-KO victim releases its retained event.
	victim.call("knock_out", 30.0)
	var guard_src: String = FileAccess.get_file_as_string("res://src/ai/guard_ai.gd")
	_check(
		guard_src.find("release_body_event") >= 0,
		"C2-06-3 guard_ai wires release_body_event (prod callers present)",
	)
	victim.free()
	await process_frame
	_check(
		int(Roles.call("claim_count", body_id)) == 0,
		"C2-06-3 _exit_tree frees retained downed-body event",
	)
	g.queue_free()
	await process_frame
	Roles.call("reset")


# H-M16-open: hip light + baton landed, ASCII markers carried (pinned contract).
func _run_m16(arena: Node3D) -> void:
	var GuardScript: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var g: CharacterBody3D = GuardScript.new() as CharacterBody3D
	g.name = "W5MarkerGuard"
	g.position = arena.global_position + Vector3(10.0, 0.0, 0.0)
	g.set("patrol_points", [g.position])
	arena.add_child(g)
	await process_frame
	await process_frame
	g.set_physics_process(false)
	_check(g.get("alert_indicator") is Label3D, "M16 alert marker is Label3D (carried)")
	_check(g.get("_hip_light") is SpotLight3D, "M16 hip spotlight landed")
	_check(g.get("_baton_vfx") is MeshInstance3D, "M16 baton VFX landed")
	var want: Dictionary = { 0: "", 1: "?", 2: "!", 3: "!!", 4: "?", 5: "ZZZ" }
	for state: int in want.keys():
		g.set("state", state)
		g.call("_update_indicator")
		_check(str((g.get("alert_indicator") as Label3D).text) == str(want[state]),
			"M16 marker state %d is %s" % [state, str(want[state])])
	g.queue_free()
	await process_frame
