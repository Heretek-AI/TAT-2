extends SceneTree
## Bug-hunt M04 verification suite (#361, #362, #363, #364, #365, #254 slice).
##
## Covers:
##   1. #361: guard knock_out hides AlertFill, resets alert text tint to
##      white, and hides EyeGlow spheres (restored on KO wake).
##   2. #362: stealing a guard-carried key (Guildhall/Vault, KF043/KF047)
##      adds the key but awards GBP 0 cash and no loot count, even when the
##      pocket dict carries a synthetic value.
##   3. #363: get_tool_slots has no slot 5 (05-44); dash is REFUSED beside
##      two occupied secondaries and seats only into an EMPTY secondary
##      (prefer B), active only in that seat.
##   4. #364 (W2 corrected): authored smoke is SILENT (appendix 6b: zero
##      noise calls); the invented 7 m detonation noise is deleted, and
##      active smoke occludes
##      SecurityTurret.can_see and CivilianNPC._can_see.
##   5. #365: drop_carried_prop never lands past a wall between the player
##      and the carry anchor; _use_dash boosts horizontal XZ only (velocity.y
##      unchanged while falling); _refresh_light_sector applies the same
##      SpotLight3D cone gate and world occlusion as LightProbe.
##   6. #254: releasing primary_action mid-air during a hanging zipwire
##      crank detaches the cable and gravity applies (never frozen).
##
## Run (serial Godot, alone):
##   tools/godot_locked.sh --headless --path game \
##       --script res://tests/test_bughunt_m04_ai_smoke_slots.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const CIVILIAN_SCRIPT := "res://src/ai/civilian_npc.gd"
const SMOKE_PROJECTILE_SCRIPT := "res://src/player/smoke_projectile.gd"
const COMBAT_STATE := 3 # GuardAI.Alertness.COMBAT

var fails: int = 0
var checks: int = 0
var _root: Window = null
var _gs: Node = null
var _smoke_noise_count: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_root = get_root()
	_gs = _root.get_node_or_null("GameState")
	if _gs == null:
		_check(false, "GameState autoload present", "GameState autoload missing")
		_finish()
		return
	_gs.set("state", "playing")
	await _test_361_guard_ko_cleanup()
	await _test_362_key_steal_zero()
	await _test_363_tool_slot5()
	await _test_364_smoke()
	await _test_365_prop_dash_light()
	await _test_254_zipwire_release()
	_finish()


func _finish() -> void:
	if _gs != null:
		_gs.set("state", "playing")
	print("M04_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _make_arena() -> Node3D:
	var arena := Node3D.new()
	_root.add_child(arena)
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
	return arena


func _make_wall(parent: Node, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	body.global_position = center
	return body


func _make_player(arena: Node, pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(THIEF_SCRIPT) as GDScript
	var player: CharacterBody3D = script.new() as CharacterBody3D
	arena.add_child(player)
	player.global_position = pos
	await process_frame
	await process_frame
	return player


func _make_guard(arena: Node, pos: Vector3) -> CharacterBody3D:
	var script: GDScript = load(GUARD_SCRIPT) as GDScript
	var guard: CharacterBody3D = script.new() as CharacterBody3D
	arena.add_child(guard)
	guard.global_position = pos
	await process_frame
	await process_frame
	guard.set_physics_process(false)
	guard.set_process(false)
	return guard


func _on_noise_record(record: Dictionary) -> void:
	if (str(record.get("tag", "")) == "smoke"
			and absf(float(record.get("loudness_m", 0.0)) - 7.0) < 0.01):
		_smoke_noise_count += 1


func _test_361_guard_ko_cleanup() -> void:
	var arena := _make_arena()
	var guard := await _make_guard(arena, Vector3.ZERO)
	var indicator: Label3D = guard.get("alert_indicator") as Label3D
	var fill: MeshInstance3D = guard.get("_alert_fill") as MeshInstance3D
	var eyes: Array = guard.get("_eye_glow_nodes") as Array
	_check(indicator != null and fill != null and eyes.size() == 2,
		"#361 guard indicator/fill/eyes built",
		"#361 indicator=%s fill=%s eyes=%d" % [
			str(indicator != null),
			str(fill != null),
			eyes.size(),
		])
	if indicator == null or fill == null:
		arena.free()
		return
	guard.set("state", COMBAT_STATE)
	guard.set("detection", 100.0)
	guard.call("_update_indicator")
	var eyes_visible_before: bool = true
	for eye: Variant in eyes:
		if not (eye as Node3D).visible:
			eyes_visible_before = false
	_check(fill.visible and indicator.text == "!!" and eyes_visible_before,
		"#361 pre-KO baseline: fill visible, text=!!, eyes visible",
		"#361 baseline fill=%s text=%s eyes_vis=%s" % [
			str(fill.visible),
			indicator.text,
			str(eyes_visible_before),
		])
	guard.call("knock_out", 30.0)
	var eyes_hidden: bool = eyes.size() > 0
	for eye: Variant in eyes:
		if (eye as Node3D).visible:
			eyes_hidden = false
	_check(not fill.visible,
		"#361 KO hides AlertFill",
		"#361 KO fill still visible")
	_check(indicator.modulate.is_equal_approx(Color(1.0, 1.0, 1.0, 1.0)),
		"#361 KO resets alert text tint to white",
		"#361 KO modulate=%s" % str(indicator.modulate))
	_check(eyes_hidden,
		"#361 KO hides EyeGlow spheres",
		"#361 KO an EyeGlow sphere is still visible")
	guard.call("wake_up_from_ko")
	var eyes_back: bool = eyes.size() > 0
	for eye: Variant in eyes:
		if not (eye as Node3D).visible:
			eyes_back = false
	_check(eyes_back,
		"#361 wake restores EyeGlow visibility",
		"#361 wake leaves an EyeGlow sphere hidden")
	arena.free()


func _test_362_key_steal_zero() -> void:
	var arena := _make_arena()
	var guard := await _make_guard(arena, Vector3.ZERO)
	guard.call("set_carried_item", {
		"id": "key_guildhall",
		"name": "Guildhall Key",
		"kind": "key",
		"value": 150,
		"mesh_path": "",
	})
	var loot_before: int = int(_gs.get("loot_value"))
	var count_before: int = int(_gs.get("loot_collected"))
	var stolen: Dictionary = guard.call("steal_carried_item") as Dictionary
	var loot_after: int = int(_gs.get("loot_value"))
	var count_after: int = int(_gs.get("loot_collected"))
	var has_key: bool = bool(_gs.call("has_stolen_key", "key_guildhall"))
	_check(str(stolen.get("kind", "")) == "key" and has_key,
		"#362 key steal grants the key (KF043/KF047)",
		"#362 stolen=%s has_key=%s" % [str(stolen), str(has_key)])
	_check(loot_after == loot_before and count_after == count_before,
		"#362 key steal awards GBP 0 cash and no loot count",
		"#362 loot %d->%d count %d->%d for a GBP 0 key" % [
			loot_before,
			loot_after,
			count_before,
			count_after,
		])
	arena.free()


func _test_363_tool_slot5() -> void:
	var arena := _make_arena()
	var player := await _make_player(arena, Vector3(0.0, 0.1, 0.0))
	# 05-44 (7577a557): authored seats DA_CharactersMetadata DefaultLoadout
	# [Zipwire/Glamour, SmokeBomb] (Secondary-B ships EMPTY); Dash sits in
	# neither DefaultLoadout nor AvailableLoadout (DT_GearMetadata:
	# SecondaryTool, seat-competing). With BOTH secondaries filled (fixture
	# A=smoke_bomb B=slithersap) dash equip is REFUSED -- equipped_tool and
	# seats unchanged; the old overwrite behaviour is deleted.
	player.set("_loadout_secondary_a", "smoke_bomb")
	player.set("_loadout_secondary_b", "slithersap")
	player.call("equip_tool", "zipwire")
	player.call("equip_tool", "dash")
	_check(str(player.get("equipped_tool")) == "zipwire"
		and str(player.get("_loadout_secondary_a")) == "smoke_bomb"
		and str(player.get("_loadout_secondary_b")) == "slithersap",
		"#363 dash REFUSED beside two occupied secondaries, equipped+seats unchanged (05-44)",
		"#363 refused-leg equipped=%s A=%s B=%s" % [
			str(player.get("equipped_tool")),
			str(player.get("_loadout_secondary_a")),
			str(player.get("_loadout_secondary_b")),
		])
	# With the authored EMPTY Secondary-B restored, dash seats into B
	# (prefer B) and equips; the smoke seat is preserved.
	player.set("_loadout_secondary_b", "")
	player.call("equip_tool", "dash")
	# Wave-3 integration (05-44): slot 5 deleted — get_tool_slots() is
	# 1P+2S+overlay (4 entries); dash active only in its Secondary seat slot.
	var slots: Array = player.call("get_tool_slots") as Array
	var has_dash_slot: bool = false
	var dash_active: bool = false
	var has_slot5: bool = false
	for entry: Variant in slots:
		var slot: Dictionary = entry as Dictionary
		if int(slot.get("slot", 0)) == 5:
			has_slot5 = true
		if str(slot.get("id", "")) == "dash":
			has_dash_slot = true
			dash_active = slot.get("active", false) == true
	_check(has_dash_slot and dash_active and not has_slot5,
		"#363 dash active in secondary seat, no slot 5 (05-44)",
		"#363 slots=%s" % str(slots))
	player.call("equip_tool", "zipwire")
	var slots2: Array = player.call("get_tool_slots") as Array
	var dash_inactive_seat: bool = false
	var slot5_absent2: bool = true
	for entry: Variant in slots2:
		var slot: Dictionary = entry as Dictionary
		if int(slot.get("slot", 0)) == 5:
			slot5_absent2 = false
		if str(slot.get("id", "")) == "dash" and slot.get("active", true) == false:
			dash_inactive_seat = true
	_check(dash_inactive_seat and slot5_absent2,
		"#363 dash seat inactive when another tool equipped, no slot 5 (05-44)",
		"#363 slots2=%s" % str(slots2))
	arena.free()


func _test_364_smoke() -> void:
	var arena := _make_arena()
	var player := await _make_player(arena, Vector3(0.0, 0.1, 0.0))
	var charges: Dictionary = player.get("charges") as Dictionary
	charges["smoke_bomb"] = 3
	player.set("charges", charges)
	var noise_bus: Node = _root.get_node_or_null("NoiseBus")
	_smoke_noise_count = 0
	var listening: bool = false
	if noise_bus != null:
		noise_bus.connect("noise_record_emitted", _on_noise_record)
		listening = true
	player.call("test_use_smoke_bomb")
	var throw_count: int = _smoke_noise_count
	var projectile: Node = null
	for child: Node in arena.get_children():
		var scr: Script = child.get_script() as Script
		if scr != null and scr.resource_path == SMOKE_PROJECTILE_SCRIPT:
			projectile = child
	_check(projectile != null,
		"#364 smoke throw spawns a projectile",
		"#364 no smoke projectile under arena")
	if projectile != null:
		projectile.call("_detonate")
	# Sprint Wave-3 W2 (audit 06/appendix 6b): authored smoke is SILENT
	# (zero noise calls in the authored BPs). The invented 7 m detonation
	# noise is deleted; pin silence across throw+detonation.
	_check(_smoke_noise_count == 0,
		"#364 authored smoke is silent (no detonation noise)",
		"#364 smoke noises throw=%d total=%d (want total=0)" % [throw_count, _smoke_noise_count])
	if listening:
		noise_bus.disconnect("noise_record_emitted", _on_noise_record)
	arena.free()

	# Sight occlusion against a fake mission smoke bookkeeper (the real
	# mission_controller.is_blocked_by_smoke is the guard-proven contract).
	var arena2 := _make_arena()
	var mission := FakeMission.new()
	arena2.add_child(mission)
	await process_frame
	var turret_script: GDScript = load(TURRET_SCRIPT) as GDScript
	var turret: Node3D = turret_script.new() as Node3D
	arena2.add_child(turret)
	turret.call(
		"configure",
		{ "id": "m04/turret", "family": "turret", "class": "", "params": {} },
		{},
	)
	turret.global_position = Vector3.ZERO
	turret.set_physics_process(false)
	var turret_target := CharacterBody3D.new()
	arena2.add_child(turret_target)
	turret_target.global_position = Vector3(4.0, 0.0, 0.0)
	await physics_frame
	var turret_before: bool = bool(turret.call("can_see", turret_target))
	mission.call("spawn_smoke", Vector3(2.0, 0.8, 0.0))
	var turret_blocked: bool = bool(
		mission.call("is_blocked_by_smoke", Vector3(0.0, 0.6, 0.0), Vector3(4.0, 1.0, 0.0)))
	var turret_after: bool = bool(turret.call("can_see", turret_target))
	_check(turret_before and turret_blocked and not turret_after,
		"#364 smoke occludes SecurityTurret.can_see",
		"#364 turret before=%s mc_blocked=%s after=%s" % [
			str(turret_before),
			str(turret_blocked),
			str(turret_after),
		])

	var civ_script: GDScript = load(CIVILIAN_SCRIPT) as GDScript
	var civ: Node3D = civ_script.new() as Node3D
	civ.call("setup", "", "", Vector3(0.0, 0.0, 8.0))
	arena2.add_child(civ)
	civ.global_position = Vector3(0.0, 0.0, 8.0)
	civ.set_physics_process(false)
	var civ_target := CharacterBody3D.new()
	arena2.add_child(civ_target)
	civ_target.global_position = Vector3(0.0, 0.0, 4.0)
	await physics_frame
	mission.call("spawn_smoke", Vector3(0.0, 1.0, 6.0))
	var civ_blocked: bool = bool(
		mission.call("is_blocked_by_smoke", Vector3(0.0, 1.6, 8.0), Vector3(0.0, 1.0, 4.0)))
	var civ_after: bool = bool(civ.call("_can_see", civ_target))
	_check(civ_blocked and not civ_after,
		"#364 smoke occludes CivilianNPC sight",
		"#364 civ mc_blocked=%s sees_through=%s" % [str(civ_blocked), str(civ_after)])
	arena2.free()


func _test_365_prop_dash_light() -> void:
	# Prop drop: wall front face at z=-0.25, carry anchor already past it.
	var arena := _make_arena()
	var player := await _make_player(arena, Vector3(0.0, 0.1, 0.0))
	_make_wall(arena, Vector3(0.0, 1.5, -0.35), Vector3(4.0, 3.0, 0.2))
	var prop := Node3D.new()
	arena.add_child(prop)
	prop.global_position = Vector3(0.0, 1.0, -0.75)
	player.set("carried_prop", prop)
	player.set("_carried_prev_parent", arena)
	await physics_frame
	player.call("drop_carried_prop")
	_check(prop.global_position.z > -0.25,
		"#365 prop drop stops in front of the wall (z=%.3f)" % prop.global_position.z,
		"#365 prop clipped past wall: z=%.3f (wall front -0.25)" % prop.global_position.z)
	arena.free()

	# Dash: falling velocity keeps its Y, horizontal gains the boost.
	var arena2 := _make_arena()
	var dasher := await _make_player(arena2, Vector3(0.0, 0.1, 0.0))
	dasher.set("dash_cooldown", 0.0)
	dasher.set("velocity", Vector3(2.0, -6.0, 0.0))
	dasher.call("_use_dash")
	var vel: Vector3 = dasher.get("velocity") as Vector3
	var horiz: Vector3 = Vector3(vel.x, 0.0, vel.z)
	_check(absf(vel.y + 6.0) < 0.001 and absf(horiz.length() - 10.0) < 0.01,
		"#365 dash boosts horizontal XZ only (y preserved)",
		"#365 dash vel=%s (want y=-6, |xz|=10)" % str(vel))
	arena2.free()

	# Light sector: cone gate + occlusion, matching LightProbe sampling.
	var arena3 := _make_arena()
	var lit_player := await _make_player(arena3, Vector3(0.0, 0.1, 0.0))
	var probe := StubProbe.new()
	arena3.add_child(probe)
	lit_player.set("light_probe", probe)
	var eye: Vector3 = lit_player.global_position + Vector3.UP * 1.2
	var behind := SpotLight3D.new()
	behind.light_energy = 2.0
	behind.spot_range = 10.0
	behind.spot_angle = 35.0
	arena3.add_child(behind)
	behind.look_at_from_position(Vector3(0.0, 2.0, 3.0), Vector3(0.0, 2.0, 10.0), Vector3.UP)
	var front := SpotLight3D.new()
	front.light_energy = 2.0
	front.spot_range = 10.0
	front.spot_angle = 35.0
	arena3.add_child(front)
	front.look_at_from_position(Vector3(0.0, 2.0, -3.0), eye, Vector3.UP)
	await process_frame
	probe.set("registered_lights", [behind])
	lit_player.call("_refresh_light_sector")
	var behind_strength: float = float(lit_player.get("light_sector_strength"))
	_check(behind_strength < 0.001,
		"#365 light sector ignores a spot cone pointing away (strength=%.3f)" % behind_strength,
		"#365 light sector counted an away-pointing spot (strength=%.3f)" % behind_strength)
	probe.set("registered_lights", [front])
	lit_player.call("_refresh_light_sector")
	var front_strength: float = float(lit_player.get("light_sector_strength"))
	_check(front_strength > 0.0,
		"#365 light sector counts a clear front spot (strength=%.3f)" % front_strength,
		"#365 light sector missed a clear front spot (strength=%.3f)" % front_strength)
	probe.set("registered_lights", [front])
	_make_wall(arena3, Vector3(0.0, 1.5, -1.5), Vector3(4.0, 3.0, 0.2))
	await physics_frame
	lit_player.call("_refresh_light_sector")
	var occluded_strength: float = float(lit_player.get("light_sector_strength"))
	_check(occluded_strength < 0.001,
		"#365 light sector ignores an occluded spot (strength=%.3f)" % occluded_strength,
		"#365 light sector counted an occluded spot (strength=%.3f)" % occluded_strength)
	arena3.free()


func _test_254_zipwire_release() -> void:
	var arena := _make_arena()
	var player := await _make_player(arena, Vector3(0.0, 5.0, 0.0))
	player.call("equip_tool", "zipwire")
	player.set("grapple_target", Vector3(0.0, 5.0, -12.0))
	player.set("is_wire_hanging", true)
	player.call("_begin_wire_crank")
	Input.action_press("primary_action")
	player.call("_tick_wire_crank", 0.1, true)
	var ev := InputEventAction.new()
	ev.action = "primary_action"
	ev.pressed = false
	player.call("_unhandled_input", ev)
	Input.action_release("primary_action")
	var held_after_release: bool = bool(player.get("is_wire_hanging"))
	player.set_physics_process(false)
	player.call("_physics_process", 0.016)
	await process_frame
	var vel: Vector3 = player.get("velocity") as Vector3
	var held: bool = bool(player.get("is_wire_hanging"))
	_check(not held_after_release,
		"#254 release detaches the wire hang immediately",
		"#254 wire hang persists after release (held=%s)" % str(held_after_release))
	_check(vel.y < 0.0 or bool(player.call("is_on_floor")),
		"#254 LMB release mid-hang: falling after detach, never frozen (vel.y=%.3f held=%s)" % [
			vel.y,
			str(held),
		],
		"#254 stranded mid-air after release: vel=%s held=%s" % [str(vel), str(held)])
	arena.free()


class FakeMission:
	extends Node3D

	var _smoke_boxes: Array = []

	func _ready() -> void:
		add_to_group("mission")

	func spawn_smoke(pos: Vector3, _ttl: float = 25.0) -> void:
		var half := Vector3(2.5, 2.0, 2.5)
		_smoke_boxes.append({ "min": pos - half, "max": pos + half })

	func is_blocked_by_smoke(a: Vector3, b: Vector3) -> bool:
		for box: Dictionary in _smoke_boxes:
			if _segment_hits_aabb(a, b, box["min"], box["max"]):
				return true
		return false

	func _segment_hits_aabb(a: Vector3, b: Vector3, mn: Vector3, mx: Vector3) -> bool:
		var t_min: float = 0.0
		var t_max: float = 1.0
		var origins: Array[float] = [a.x, a.y, a.z]
		var ends: Array[float] = [b.x, b.y, b.z]
		var mins: Array[float] = [mn.x, mn.y, mn.z]
		var maxs: Array[float] = [mx.x, mx.y, mx.z]
		for i in range(3):
			var d: float = ends[i] - origins[i]
			if absf(d) < 0.000001:
				if origins[i] < mins[i] or origins[i] > maxs[i]:
					return false
			else:
				var t0: float = (mins[i] - origins[i]) / d
				var t1: float = (maxs[i] - origins[i]) / d
				if t0 > t1:
					var tmp: float = t0
					t0 = t1
					t1 = tmp
				t_min = maxf(t_min, t0)
				t_max = minf(t_max, t1)
				if t_min > t_max:
					return false
		return true


class StubProbe:
	extends Node3D

	var registered_lights: Array = []
