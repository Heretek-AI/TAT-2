extends SceneTree
## A5 effects fixes (cycle4): Vistara authored gem values (A5-37/38), toast
## authored cues reaching the events join instead of the ui_click fallback
## (A5-15), closable VO director rows (A5-19), and the Niagara facade callers
## (A5-01/A5-10).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_a5_effects.gd

const VO_WWISE_PATH: String = "res://data/generated/audio_wwise.json"
const AUDIO_EVENTS_PATH: String = "res://data/generated/audio_events.json"

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _run() -> void:
	await process_frame
	_vistara_pins()
	_toast_pins()
	_vo_pins()
	_niagara_pins()
	print("A5_EFFECTS ", "PASS" if fails == 0 else "FAIL", " checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


## A5-37/38: the gem carries the authored GemShader MI values
## (EmissiveStrength 0.5, pink fresnel (1.0,0.216,0.371)/4.5) and BOTH SK
## surfaces bind it; the old 0.65 "UE-derived cap" (Godot bloom) is gone.
func _vistara_pins() -> void:
	var thief_script: GDScript = load("res://src/player/thief_character.gd") as GDScript
	_check(thief_script != null, "A5-37 thief script loads", "A5-37 thief script missing")
	if thief_script == null:
		return
	var src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	_check(
		src.find("0.65") == -1 or src.find("DIAMOND_ENERGY_CAP") == -1,
		"A5-38 no fake UE-derived 0.65 diamond cap remains",
		"A5-38 DIAMOND_ENERGY_CAP 0.65 still present"
	)
	_check(
		src.find("Color(1.0, 0.216, 0.371)") >= 0,
		"A5-37 authored pink fresnel colour present",
		"A5-37 authored fresnel colour missing"
	)
	_check(
		src.find("FresnelExponentIn") >= 0 or src.find('fresnel_power", 4.5') >= 0,
		"A5-37 authored fresnel exponent 4.5 present",
		"A5-37 authored fresnel exponent missing"
	)
	var gem_mat: StandardMaterial3D = _gem_material(thief_script)
	_check(gem_mat != null, "A5-37 gem material built", "A5-37 gem material null")
	if gem_mat != null:
		_check(
			absf(gem_mat.emission_energy_multiplier - 0.5) < 0.001,
			"A5-37 gem emission energy = authored 0.5",
			"A5-37 gem emission energy %s != 0.5" % gem_mat.emission_energy_multiplier
		)
		var fc: Color = gem_mat.get_meta("fresnel_color", Color.BLACK) as Color
		_check(
			absf(fc.r - 1.0) < 0.001 and absf(fc.g - 0.216) < 0.001 and absf(fc.b - 0.371) < 0.001,
			"A5-37 gem fresnel colour = authored pink",
			"A5-37 gem fresnel colour %s" % fc
		)
		_check(
			absf(float(gem_mat.get_meta("fresnel_power", -1.0)) - 4.5) < 0.001,
			"A5-37 gem fresnel power = authored 4.5",
			"A5-37 gem fresnel power %s" % gem_mat.get_meta("fresnel_power", -1.0)
		)


func _gem_material(_thief_script: GDScript) -> StandardMaterial3D:
	# Drive the real builder: instantiate the script node headlessly and read
	# the surface-0 override it installs on a two-surface probe mesh.
	var node: Node = _thief_script_new()
	if node == null:
		return null
	var host: Node3D = Node3D.new()
	root.add_child(host)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: ArrayMesh = ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts: PackedVector3Array = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
	arrays[Mesh.ARRAY_VERTEX] = verts
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = mesh
	host.add_child(mi)
	node.call("_apply_vistara_materials", host)
	var mat: Material = mi.get_surface_override_material(0)
	var m1: Material = mi.get_surface_override_material(1)
	# Authored SK_VistaraDiamond slots: [0]=GemShader gem MI, [1]=Art tongs MI
	# (extracted SK_VistaraDiamond.json SkeletalMaterials; thief_character.gd
	# _apply_vistara_materials binds slot 0 = authored gem always, slot 1 =
	# the loader's Art-MI material when its seam resolves a row —here it
	# does: materials.json carries /Game/Art/.../MI_VistaraDiamond— else the
	# gem fallback). Pin: slot 0 is the authored gem (0.5/pink/4.5, checked
	# by the caller) and slot 1 is bound (tongs via seam, or gem fallback),
	# never left null/stale.
	_check(
		mat != null and m1 != null,
		"A5-37 both surfaces bind authored materials (gem slot 0, tongs/gem slot 1)",
		"A5-37 surface binds %s / %s" % [mat, m1]
	)
	host.queue_free()
	node.queue_free()
	return mat as StandardMaterial3D


func _thief_script_new() -> Node:
	var scr: GDScript = load("res://src/player/thief_character.gd") as GDScript
	return scr.new() as Node if scr != null else null


## A5-15: ui_toast authored cues must reach the events join (fire_event), not
## collapse to the ui_click fallback inside play_ui.
func _toast_pins() -> void:
	var am: Node = root.get_node_or_null("AudioManager")
	_check(am != null, "A5-15 AudioManager autoload present", "A5-15 AudioManager missing")
	if am == null:
		return
	var picked: Array = []
	var capture: Callable = func(ev: String) -> void: picked.append(ev)
	if am.has_signal("wwise_event_fired"):
		am.connect("wwise_event_fired", capture)
	var has_real: bool = bool(am.call("has_authored_audio"))
	print("A5 boot has_authored_audio=", has_real)
	_check(
		has_real,
		"A5 boot audio_events.json join resolves (has_authored_audio)",
		"A5 boot has_authored_audio=false"
	)
	var ok: bool = bool(am.call("play_ui", "Play_ToastSystem_Generic_Message_FlyIn"))
	_check(
		ok,
		"A5-15 play_ui accepts the authored toast event name",
		"A5-15 play_ui(toast event) returned false"
	)
	_check(
		picked.size() == 1 and str(picked[0]) == "Play_ToastSystem_Generic_Message_FlyIn",
		"A5-15 the authored toast event fired, not ui_click",
		"A5-15 fired events=%s" % str(picked)
	)
	if am.has_signal("wwise_event_fired"):
		am.disconnect("wwise_event_fired", capture)
	# Unknown cues must not silently become ui_click.
	picked.clear()
	if am.has_signal("wwise_event_fired"):
		am.connect("wwise_event_fired", capture)
	var ok_unknown: bool = bool(am.call("play_ui", "Play_NoSuchAuthoredEvent_XYZ"))
	_check(
		not ok_unknown and picked.is_empty(),
		"A5-15 unknown UI cue refuses instead of firing ui_click",
		"A5-15 unknown cue ok=%s fired=%s" % [ok_unknown, str(picked)]
	)
	if am.has_signal("wwise_event_fired"):
		am.disconnect("wwise_event_fired", capture)


## A5-19: closable VO rows exist and resolve to real authored lines with media.
func _vo_pins() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(VO_WWISE_PATH))
	_check(doc is Dictionary, "A5-19 audio_wwise.json parses", "A5-19 parse failed")
	if not (doc is Dictionary):
		return
	var events_doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(AUDIO_EVENTS_PATH))
	var media_by_event: Dictionary = {}
	if events_doc is Dictionary:
		for e_v: Variant in (events_doc as Dictionary).get("events", []) as Array:
			if e_v is Dictionary:
				var ed: Dictionary = e_v as Dictionary
				media_by_event[str(ed.get("event", ""))] = (ed.get("media", []) as Array).size()
	var lines: Array = ((doc as Dictionary).get("vo", {}) as Dictionary).get("lines", []) as Array
	var director_script: GDScript = load("res://src/core/vo_director.gd") as GDScript
	_check(director_script != null, "A5-19 VoDirector loads", "A5-19 VoDirector missing")
	if director_script == null:
		return
	var director: RefCounted = director_script.new() as RefCounted
	var index: Dictionary = {}
	for l_v: Variant in lines:
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v as Dictionary
		var sp: String = str(l.get("speaker", ""))
		var vb: String = str(l.get("verb", ""))
		var st_raw: Variant = l.get("state")
		var st: String = "" if st_raw == null else str(st_raw)
		if not index.has(sp):
			index[sp] = {}
		if not (index[sp] as Dictionary).has(vb):
			(index[sp] as Dictionary)[vb] = {}
		if not ((index[sp] as Dictionary)[vb] as Dictionary).has(st):
			((index[sp] as Dictionary)[vb] as Dictionary)[st] = []
		(((index[sp] as Dictionary)[vb] as Dictionary)[st] as Array).append(l)
	_check(
		bool(director.call("load_index", index)),
		"A5-19 director index loads",
		"A5-19 load_index false"
	)
	var mapped: PackedStringArray = director.call("mapped_events") as PackedStringArray
	print("A5 VO mapped_lines=", mapped.size(), " authored_lines=", lines.size())
	var wanted: Array[String] = [
		"noise_heard_low",
		"noise_heard_high_searching",
		"noise_nothing_found",
		"broken_window",
		"broken_door",
		"broken_chest",
		"incorrect_state",
		"exertion_react",
		"smoke_cough",
		"slipping",
		"generic_stim_react",
		"sound_emitter_affected",
		"inside_private_zone",
		"near_other_guard",
		"chasing_flees",
		"lost_target_evaded",
		"about_to_wake",
		"revived_by_ally",
		"container_seen_open",
	]
	for cue: String in wanted:
		var pick: Dictionary = (
			director.callv("vo_pick_event", [cue, 1000.0 + float(wanted.find(cue)) * 100.0])
			as Dictionary
		)
		var ev: String = str(pick.get("event", ""))
		_check(
			bool(pick.get("ok", false)) and int(media_by_event.get(ev, 0)) >= 1,
			"A5-19 cue %s resolves to a real authored line with media (%s)" % [cue, ev],
			"A5-19 cue %s pick=%s" % [cue, str(pick)]
		)
	# Guard-beat rows for the wired detect/hear/slip beats.
	var beat_rows: Dictionary = {
		"noise_heard_quiet": "Play_VO_Enforcer1",
		"noise_heard_loud": "Play_VO_Enforcer1",
		"smoke_cough": "Play_VO_Enforcer1",
		"slipping": "Play_VO_Enforcer1",
		"exertion_react": "Play_VO_Enforcer1",
	}
	var beat_t: float = 5000.0
	for cue: String in beat_rows.keys():
		beat_t += 100.0
		var pick2: Dictionary = (
			director.callv("vo_pick_guard_beat", [cue, "Enforcer1", beat_t]) as Dictionary
		)
		_check(
			(
				bool(pick2.get("ok", false))
				and str(pick2.get("event", "")).begins_with(str(beat_rows[cue]))
			),
			"A5-19 guard beat %s resolves for Enforcer1" % cue,
			"A5-19 guard beat %s pick=%s" % [cue, str(pick2)]
		)


class FakePowerSource:
	extends Node
	signal powered(on: bool)
	var on_value: bool = false

	func is_powered() -> bool:
		return on_value


## A5-01/10: the facade callers exist on the closable systems.
func _niagara_pins() -> void:
	var turret_src: String = FileAccess.get_file_as_string("res://src/devices/security_turret.gd")
	_check(
		(
			turret_src.find("request_niagara_system") >= 0
			and turret_src.find("NS_SecurityTurret_Desactivated") >= 0
			and turret_src.find("NS_SecurityTurret_Destruction") >= 0
		),
		"A5-01 turret destructor/deactivation switches the authored systems",
		"A5-01 turret still only records the request"
	)
	var eye_src: String = FileAccess.get_file_as_string("res://src/devices/alarm_eye.gd")
	_check(
		eye_src.find("NS_SecurityEye_Spotted") >= 0 and eye_src.find("NS_SecurityEye_Alerted") >= 0,
		"A5-03 eye spotted/alerted states switch the authored systems",
		"A5-03 eye still procedural-only"
	)
	var goo_src: String = FileAccess.get_file_as_string("res://src/devices/goo_pipe.gd")
	_check(
		goo_src.find("NS_GooPipe_Enabled") >= 0 and goo_src.find("NS_GooTrails") >= 0,
		"A5-05 goo pipe valve switches Enabled/Trails",
		"A5-05 goo pipe still FX-less"
	)
	var chest_src: String = FileAccess.get_file_as_string("res://src/interact/loot_container.gd")
	_check(
		chest_src.find("NS_ChestBreakDust") >= 0,
		"A5-04 chest break switches ChestBreakDust",
		"A5-04 chest break has no dust consumer"
	)
	var smoke_src: String = FileAccess.get_file_as_string("res://src/player/smoke_projectile.gd")
	_check(
		smoke_src.find("NS_KnockoutGas") >= 0,
		"A5-10 smoke cloud requests the authored KnockoutGas system",
		"A5-10 smoke cloud has no KnockoutGas consumer"
	)
	# A5-01 remaining per-device consumers (cycle-4 A5 lane): every name below
	# is cited in its device comment from the dump BP that authors the gated
	# NiagaraComponent (see niagara_event_bridge.gd FALLBACK_TABLE).
	var noise_src: String = FileAccess.get_file_as_string("res://src/devices/noise_alarm.gd")
	_check(
		noise_src.find("NS_NoiseAlarm_TargetEffect") >= 0
		and noise_src.find("request_niagara_system") >= 0,
		"A5-01 noise alarm fire switches NS_NoiseAlarm_TargetEffect",
		"A5-01 noise alarm has no TargetEffect consumer"
	)
	var power_src: String = FileAccess.get_file_as_string("res://src/devices/power_source.gd")
	_check(
		power_src.find("NS_PowerSupplyWall_BrokenState") >= 0,
		"A5-01 power wall broken switches NS_PowerSupplyWall_BrokenState",
		"A5-01 power wall break has no BrokenState consumer"
	)
	var ward_src: String = FileAccess.get_file_as_string("res://src/devices/ward_zone.gd")
	_check(
		ward_src.find("NS_WardZone_Shards") >= 0
		and ward_src.find("request_niagara_system") >= 0,
		"A5-01 ward activate switches NS_WardZone_Shards",
		"A5-01 ward has no Shards consumer"
	)
	var escape_src: String = FileAccess.get_file_as_string("res://src/interact/escape_gate.gd")
	_check(
		escape_src.find("NS_EscapePoint") >= 0
		and escape_src.find("request_niagara_system") >= 0,
		"A5-01 escape gate activate switches NS_EscapePoint",
		"A5-01 escape gate has no EscapePoint consumer"
	)
	var junction_src: String = FileAccess.get_file_as_string("res://src/devices/junction.gd")
	_check(
		junction_src.find("NS_PowerSupply_Electrify") >= 0,
		"A5-01 junction powered switches NS_PowerSupply_Electrify",
		"A5-01 junction has no Electrify consumer"
	)
	_check(
		junction_src.find("\"NS_WireSpline_Electrify_Idle\", self") == -1,
		"A5-01 wire spline stays honestly unwired (no BP_PowerLine owner in port)",
		"A5-01 wire spline claimed without an owner"
	)
	var loot_item_src: String = FileAccess.get_file_as_string("res://src/interact/loot_item.gd")
	_check(
		loot_item_src.find("NS_LootAura") >= 0
		and loot_item_src.find("request_niagara_system") >= 0,
		"A5-01 loot spawn switches NS_LootAura",
		"A5-01 loot item has no LootAura consumer"
	)
	var clue_src: String = FileAccess.get_file_as_string("res://src/interact/clue_item.gd")
	_check(
		clue_src.find("NS_LootGlint") >= 0
		and clue_src.find("request_niagara_system") >= 0,
		"A5-01 clue spawn switches NS_LootGlint",
		"A5-01 clue item has no LootGlint consumer"
	)
	_niagara_behaviour_pins()
	var vm_src: String = FileAccess.get_file_as_string("res://src/core/vfx_manager.gd")
	_check(
		vm_src.find("func request_niagara_system") >= 0,
		"A5-10 VfxManager dynamic request seam exists",
		"A5-10 VfxManager has no dynamic Niagara request seam"
	)


## Behavioural pins: driving each owner's authored lifecycle point records
## the authored system through the VfxManager seam (counted, never silent).
func _niagara_behaviour_pins() -> void:
	var noise_script: GDScript = load("res://src/devices/noise_alarm.gd") as GDScript
	var noise: Node3D = noise_script.new() as Node3D
	root.add_child(noise)
	var before: int = VfxManager.niagara_dynamic_requests
	noise.call("_emit_alarm")
	_check(
		(
			VfxManager.niagara_dynamic_requests == before + 1
			and VfxManager.last_vfx_request == "NS_NoiseAlarm_TargetEffect"
		),
		"A5-01 noise _emit_alarm requests NS_NoiseAlarm_TargetEffect",
		"A5-01 noise requests=%d last=%s" % [VfxManager.niagara_dynamic_requests, VfxManager.last_vfx_request]
	)
	noise.queue_free()

	var power_script: GDScript = load("res://src/devices/power_source.gd") as GDScript
	var power: Node3D = power_script.new() as Node3D
	root.add_child(power)
	power.set("is_breakable", true)
	power.set("health", 1.0)
	before = VfxManager.niagara_dynamic_requests
	power.call("take_damage", 5.0, "")
	_check(
		(
			bool(power.get("broken"))
			and VfxManager.niagara_dynamic_requests == before + 1
			and VfxManager.last_vfx_request == "NS_PowerSupplyWall_BrokenState"
		),
		"A5-01 power wall lethal damage requests NS_PowerSupplyWall_BrokenState",
		"A5-01 power broken=%s last=%s" % [str(power.get("broken")), VfxManager.last_vfx_request]
	)
	power.queue_free()

	var ward_script: GDScript = load("res://src/devices/ward_zone.gd") as GDScript
	var ward: Node3D = ward_script.new() as Node3D
	root.add_child(ward)
	before = VfxManager.niagara_dynamic_requests
	ward.call("activate")
	_check(
		(
			VfxManager.niagara_dynamic_requests == before + 1
			and VfxManager.last_vfx_request == "NS_WardZone_Shards"
		),
		"A5-01 ward activate requests NS_WardZone_Shards",
		"A5-01 ward requests=%d last=%s" % [VfxManager.niagara_dynamic_requests, VfxManager.last_vfx_request]
	)
	ward.queue_free()

	var escape_script: GDScript = load("res://src/interact/escape_gate.gd") as GDScript
	var gate: Node3D = escape_script.new() as Node3D
	root.add_child(gate)
	before = VfxManager.niagara_dynamic_requests
	gate.call("activate")
	_check(
		(
			VfxManager.niagara_dynamic_requests == before + 1
			and VfxManager.last_vfx_request == "NS_EscapePoint"
		),
		"A5-01 escape activate requests NS_EscapePoint",
		"A5-01 escape requests=%d last=%s" % [VfxManager.niagara_dynamic_requests, VfxManager.last_vfx_request]
	)
	gate.queue_free()

	var junction_script: GDScript = load("res://src/devices/junction.gd") as GDScript
	var junction: Node3D = junction_script.new() as Node3D
	root.add_child(junction)
	var fake_power: FakePowerSource = FakePowerSource.new()
	root.add_child(fake_power)
	junction.call("set_power_source", fake_power)
	before = VfxManager.niagara_dynamic_requests
	fake_power.powered.emit(true)
	_check(
		(
			VfxManager.niagara_dynamic_requests == before + 1
			and VfxManager.last_vfx_request == "NS_PowerSupply_Electrify"
		),
		"A5-01 junction powered(true) requests NS_PowerSupply_Electrify",
		"A5-01 junction requests=%d last=%s" % [VfxManager.niagara_dynamic_requests, VfxManager.last_vfx_request]
	)
	junction.queue_free()
	fake_power.queue_free()
