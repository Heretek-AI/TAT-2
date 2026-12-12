extends SceneTree
## Phase C (C3-1..13, docs/re_validation/cycle3_guards_sky.md) regressions.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_cycle3_guards_sky_regressions.gd
##
## Pins:
##  C3-1 empty plan -> 0 invented spawns + counted error (not 4 hardcoded).
##  C3-2 skipped markers never back-filled (1 grounded stays exactly 1).
##  C4 caps 4/6/8 removed: 9 grounded Always markers spawn 9 guards (exceeds
##     every former cap); LOSE_SIGHT_RANGE default is GuardBase 25.0 m.
##  C3-3/4 lamp twins bind lazily after a late spot/mission_ctrl appears.
##  C3-5 deco dedupe-by-name at loader append sites; hub refuses at !=4.
##  C3-6 menu volumetric env equals WeatherProfile owner output (no stamps).
##  C3-9 dead volume gate classes unadmitted.
##  C3-11 generate_collision=false -> 0 bodies, 0 budget; counters accumulate.
##  C3-13 prep stage env hooks gone: exported TAT2_PREP_STAGE=legacy still
##       applies the authored radius rule; harness flag replaces the env.

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _guard_child_count(host: Node) -> int:
	var n: int = 0
	for c: Node in host.get_children():
		if str(c.name).begins_with("Guard"):
			n += 1
	return n


func _run() -> void:
	# C3-13 note: the harness flag must be set BEFORE any prep/menu instance
	# is built in this process (static var on the script classes).
	var prep_script: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	if prep_script != null and prep_script.get("skip_stage_for_test") != null:
		prep_script.set("skip_stage_for_test", true)
	OS.set_environment("TAT2_PREP_STAGE", "legacy")
	await _c3_1_2_guards()
	await _c3_3_4_lamps()
	await _c3_5_deco_and_hub()
	await _c3_6_menu_volumetric()
	await _c3_9_11_volumes()
	await _c3_13_prep_stage()
	print("CYCLE3_GUARDS_SKY_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)


## C3-1/C3-2: empty prepared pool -> zero Guard children + counted error.
## One grounded marker beside ungrounded ones stays exactly one guard.
func _c3_1_2_guards() -> void:
	var mc_script: GDScript = load("res://src/missions/mission_controller.gd") as GDScript
	_check(mc_script != null, "C3-1 mission_controller.gd loads")
	if mc_script == null:
		return
	var floor_body := StaticBody3D.new()
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(400.0, 1.0, 400.0)
	fshape.shape = fbox
	fshape.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(fshape)
	root.add_child(floor_body)
	await physics_frame
	await physics_frame
	var anchor := Vector3(20.0, 0.0, 20.0)
	var rec := func(pos: Vector3, nm: String) -> Dictionary:
		return {
			"pos": pos,
			"spawn_bucket": "StandardGuards_Bouncers",
			"spawn_layers": ["Security_Test"],
			"name": nm,
		}
	# Empty pool (all-ineligible buckets): fail-before spawned 4 invented rows.
	# Delta-count Guard_* children (the controller _ready builds hub props).
	var mc_empty: Node = mc_script.new()
	root.add_child(mc_empty)
	await process_frame
	var guards_before_empty: int = _guard_child_count(mc_empty)
	mc_empty.call("_spawn_guards", [
		{"pos": Vector3(0.0, 0.0, 0.0), "spawn_bucket": "Hauntstable", "spawn_layers": [], "spawn_type": "always", "spawn_group": "", "name": "M_bad"},
	], anchor, [])
	var empty_count: int = _guard_child_count(mc_empty) - guards_before_empty
	var err_count: int = int(mc_empty.get_meta("guard_spawn_error_count", 0))
	_check(empty_count == 0 and err_count >= 1,
		"C3-1 empty plan spawns 0 guards + counted error",
		"guard_delta=%d guard_errors=%d" % [empty_count, err_count])
	mc_empty.queue_free()
	await process_frame
	# Back-fill leg: 1 grounded + 2 ungrounded (floating high, own floor absent).
	# Fail-before: back-filled to the former Novice cap of 4.
	var good := Vector3(0.0, 0.0, 0.0)
	var high_a := Vector3(10.0, 30.0, 0.0)
	var high_b := Vector3(20.0, 30.0, 20.0)
	var mc_mix: Node = mc_script.new()
	root.add_child(mc_mix)
	await process_frame
	var guards_before_mix: int = _guard_child_count(mc_mix)
	# The plan must contain only prepared rows, so guards == prepared (1).
	mc_mix.call("_spawn_guards", [
		{"pos": good, "spawn_bucket": "StandardGuards_Bouncers", "spawn_layers": ["L_a"], "spawn_type": "always", "spawn_group": "", "name": "M_good"},
		{"pos": high_a, "spawn_bucket": "StandardGuards_Bouncers", "spawn_layers": ["L_b"], "spawn_type": "always", "spawn_group": "", "name": "M_high_a"},
		{"pos": high_b, "spawn_bucket": "StandardGuards_Bouncers", "spawn_layers": ["L_c"], "spawn_type": "always", "spawn_group": "", "name": "M_high_b"},
	], anchor, [])
	var mix_children: int = _guard_child_count(mc_mix) - guards_before_mix
	_check(mix_children == 1,
		"C3-2 skipped markers are not back-filled (exactly the 1 grounded guard)",
		"guard_delta=%d (fail-before back-fill/invented > 1)" % mix_children)
	mc_mix.queue_free()
	await process_frame
	# C4 cap-strip leg: 9 grounded Always/None markers on ONE shared layer
	# spawn 9 guards -- exceeding every former 4/6/8 cap and proving layers
	# no longer dedupe. Authored census: Guildhall 116x SpawnType=Always,
	# SpawnGroup=None (extracted Guildhall_Gameplay.json; DA_Guildhall_
	# SpawnData 90 item-only SpawnGroups, TAT.hpp:2754-2760).
	var mc_many: Node = mc_script.new()
	root.add_child(mc_many)
	await process_frame
	var guards_before_many: int = _guard_child_count(mc_many)
	var many: Array = []
	for k: int in range(9):
		many.append({
			"pos": Vector3(float(k) * 2.0, 0.0, 0.0),
			"spawn_bucket": "StandardGuards_Bouncers",
			"spawn_layers": ["Security_Test"],
			"spawn_type": "always",
			"spawn_group": "",
			"name": "M_many_%d" % k,
		})
	mc_many.call("_spawn_guards", many, anchor, [])
	var many_children: int = _guard_child_count(mc_many) - guards_before_many
	_check(many_children == 9,
		"C4 guard caps removed: 9 Always markers spawn 9 guards (former caps 4/6/8)",
		"guard_delta=%d (fail-before capped pick <= 8)" % many_children)
	mc_many.queue_free()
	await process_frame
	# C4 missing-group leg: a bucket-bearing record with NO authored spawn
	# data spawns nothing and counts an error (never invented spawns).
	var mc_nogroup: Node = mc_script.new()
	root.add_child(mc_nogroup)
	await process_frame
	var guards_before_ng: int = _guard_child_count(mc_nogroup)
	mc_nogroup.call("_spawn_guards", [
		{"pos": good, "spawn_bucket": "StandardGuards_Bouncers", "spawn_layers": ["L_a"], "name": "M_nogroup"},
	], anchor, [])
	var ng_children: int = _guard_child_count(mc_nogroup) - guards_before_ng
	var ng_errors: int = int(mc_nogroup.get_meta("guard_spawn_error_count", 0))
	_check(ng_children == 0 and ng_errors >= 1,
		"C4 missing authored spawn-group data fails closed (0 spawns + counted error)",
		"guard_delta=%d guard_errors=%d" % [ng_children, ng_errors])
	mc_nogroup.queue_free()
	await process_frame
	# C4 lose-sight pin: the unpinned default object is GuardBase Fresh
	# LoseSightRadius 2500 cm = 25.0 m (extracted AIC_GuardBase.json:1449;
	# Bouncer 3000 cm at AIC_Bouncer.json:365 is the escalation-row value,
	# not the default). Fail-before: 30.0 (the Bouncer value).
	var guard_script: GDScript = load("res://src/ai/guard_ai.gd") as GDScript
	var lose_v: Variant = null
	if guard_script != null:
		lose_v = guard_script.get_script_constant_map().get("LOSE_SIGHT_RANGE", null)
	_check(lose_v is float and is_equal_approx(float(lose_v), 25.0),
		"C4 LOSE_SIGHT_RANGE default is GuardBase 25.0 m (AIC_GuardBase.json:1449)",
		"LOSE_SIGHT_RANGE=%s (fail-before Bouncer 30.0)" % str(lose_v))
	floor_body.queue_free()
	await process_frame


## C3-3/C3-4: first bind attempt misses (no spot / mission_ctrl null), then
## the authored spot appears; interact() must lazy-retry and toggle it.
func _c3_3_4_lamps() -> void:
	var spots: Dictionary = {
		"wall": Vector3(-4.4817, 42.533, 273.9814),
		"desk": Vector3(3.6446, 41.803, 267.8289),
	}
	for twin: String in ["wall", "desk"]:
		var path: String = (
			"res://src/missions/den_interactables/den_wall_light_area.gd"
			if twin == "wall"
			else "res://src/missions/den_interactables/den_desk_lamp_area.gd"
		)
		var scr: GDScript = load(path) as GDScript
		_check(scr != null, "C3-3/4 %s lamp script loads" % twin)
		if scr == null:
			continue
		var host := Node3D.new()
		root.add_child(host)
		var lamp: Node = scr.new()
		host.add_child(lamp)
		await process_frame
		# Late attach: mission_ctrl set + authored spot spawned AFTER _ready.
		var ctrl := Node3D.new()
		ctrl.name = "MissionCtrl"
		host.add_child(ctrl)
		var spot := SpotLight3D.new()
		spot.position = spots[twin]
		spot.light_energy = 2.0
		ctrl.add_child(spot)
		lamp.set("mission_ctrl", ctrl)
		var was_lit: bool = bool(lamp.get("lit"))
		lamp.call("interact", null)
		var bound: bool = bool(lamp.get("_bound")) if "_bound" in lamp else false
		_check(bound and spot.visible == (not was_lit),
			"C3-3/4 %s lamp binds on lazy retry and toggles late spot" % twin,
			"_bound=%s spot_visible=%s lit=%s" % [str(bound), str(spot.visible), str(lamp.get("lit"))])
		host.queue_free()
		await process_frame


## C3-5: loader fixture with the same 4 deco actors in actors+markers counts
## once; hub with 5 positions spawns 0 pedestals + counted refusal.
func _c3_5_deco_and_hub() -> void:
	var ll_script: GDScript = load("res://src/core/level_loader.gd") as GDScript
	_check(ll_script != null, "C3-5 level_loader.gd loads")
	if ll_script != null:
		var ll: Node = ll_script.new()
		root.add_child(ll)
		var acc: Dictionary = ll.call("_new_accumulator")
		var actors: Array = []
		var markers: Array = []
		var mesh_row := func(pos: Array) -> Dictionary:
			return {"mesh": "/Game/Test/SM_TestDecoArea", "pos": pos, "basis": [1, 0, 0, 0, 1, 0, 0, 0, 1], "scale": [1, 1, 1]}
		for i: int in range(4):
			var p: Array = [float(i) + 0.5, 40.0, 270.0 + float(i)]
			actors.append({"class": "BP_TestDecoArea_Interactable_C", "name": "BP_TestDecoArea_Interactable_C_%d" % i, "pos": p})
			markers.append({"class": "BP_TestDecoArea_Interactable_C", "name": "BP_TestDecoArea_Interactable_C_%d" % i, "pos": p})
		var doc: Dictionary = {
			"meshes": [mesh_row.call([9.5, 40.0, 279.0])],
			"actors": actors,
			"markers": markers,
		}
		var tmp_path: String = "user://cycle3_deco_fixture.json"
		var wf: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(JSON.stringify(doc))
			wf.close()
		var parent := Node3D.new()
		root.add_child(parent)
		ll.call("_parse_sublevel_file", tmp_path, acc, parent)
		var result: Dictionary = acc.get("result", {})
		var deco: Array = result.get("deco_positions", []) as Array
		# CORRECTION (was mis-specified): I asserted size==4 with xs omitting
		# actor _3 — internally inconsistent. Spec C3-5 fix sketch: dedupe by
		# actor name; mesh-scan append kept ONLY for mesh records never seen
		# as actors. Authored census = 0 mesh hits, so the fixture's mesh-only
		# row legitimately survives: 4 deduped actors + 1 mesh-only = 5
		# (fail-before triple-append = 9). The hub ==4 refusal leg below is
		# what guards a real ≠4 export.
		_check(deco.size() == 5,
			"C3-5 deco dedupe: actors+markers duplicates count once per name (mesh-only row kept)",
			"deco_positions=%d (fail-before triple-append = 9)" % deco.size())
		if deco.size() == 5:
			var xs: Array = []
			for v: Variant in deco:
				xs.append(snappedf((v as Vector3).x, 0.001))
			xs.sort()
			_check(xs == [0.5, 1.5, 2.5, 3.5, 9.5],
				"C3-5 dedupe keeps exactly one row per authored actor name",
				"xs=%s" % str(xs))
		parent.queue_free()
		ll.queue_free()
		await process_frame
	# Hub refusal leg.
	var hub_script: GDScript = load("res://src/missions/thieves_den_hub.gd") as GDScript
	_check(hub_script != null, "C3-5 thieves_den_hub.gd loads")
	if hub_script != null:
		var hub: Node = hub_script.new()
		var host2 := Node3D.new()
		root.add_child(host2)
		host2.add_child(hub)
		await process_frame
		var five: Array = []
		for i: int in range(5):
			five.append(Vector3(float(i), 40.0, 270.0))
		hub.call("_spawn_deco_pedestals", host2, Vector3.ZERO, {"deco_positions": five})
		var pedestals: int = 0
		for c: Node in host2.get_children():
			if str(c.name).begins_with("DenDecorationPedestal"):
				pedestals += 1
		var refused: int = int(hub.get_meta("deco_refused_count", 0))
		_check(pedestals == 0 and refused >= 1,
			"C3-5 hub refuses at count != 4 (0 pedestals + counted error)",
			"pedestals=%d deco_refused=%d (fail-before: 5 pedestals, warn only)" % [pedestals, refused])
		hub.queue_free()
		host2.queue_free()
		await process_frame


## C3-6: after _bind_menu_env the volumetric fields equal a fresh owner
## application (WeatherProfile.apply_environment) on the same preset.
func _c3_6_menu_volumetric() -> void:
	var menu_script: GDScript = load("res://src/ui/main_menu.gd") as GDScript
	_check(menu_script != null, "C3-6 main_menu.gd loads")
	if menu_script == null:
		return
	var wp: GDScript = load("res://src/core/weather_profile.gd") as GDScript
	wp.call("set_quality_level", 2)
	var menu: Control = menu_script.new() as Control
	root.add_child(menu)
	await _wait(20)
	var cam: Camera3D = menu.get("_menu_cam") as Camera3D
	_check(cam != null and cam.environment != null,
		"C3-6 menu camera env bound",
		"cam=%s" % str(cam))
	if cam == null or cam.environment == null:
		menu.queue_free()
		await process_frame
		return
	var got: Environment = cam.environment
	var preset: Dictionary = wp.call("preset_for_map", "main_menu")
	var moon := DirectionalLight3D.new()
	root.add_child(moon)
	var want := Environment.new()
	wp.call("apply_environment", want, moon, preset)
	var density_ok: bool = is_equal_approx(got.volumetric_fog_density, want.volumetric_fog_density)
	var aniso_ok: bool = is_equal_approx(got.volumetric_fog_anisotropy, want.volumetric_fog_anisotropy)
	var len_ok: bool = is_equal_approx(got.volumetric_fog_length, want.volumetric_fog_length)
	var albedo_ok: bool = got.volumetric_fog_albedo.is_equal_approx(want.volumetric_fog_albedo)
	_check(density_ok and aniso_ok and len_ok and albedo_ok,
		"C3-6 menu volumetric equals owner output (no second-writer stamps)",
		"got(d=%.5f a=%.3f l=%.1f alb=%s) want(d=%.5f a=%.3f l=%.1f alb=%s); fail-before stamps 0.0012/0.45/45.0" % [
			got.volumetric_fog_density, got.volumetric_fog_anisotropy, got.volumetric_fog_length, str(got.volumetric_fog_albedo),
			want.volumetric_fog_density, want.volumetric_fog_anisotropy, want.volumetric_fog_length, str(want.volumetric_fog_albedo),
		])
	moon.queue_free()
	menu.queue_free()
	await process_frame


## C3-9 + C3-11: dead gate classes rejected; generate_collision=false gates
## the whole builder; counters accumulate across calls.
func _c3_9_11_volumes() -> void:
	var ll_script: GDScript = load("res://src/core/level_loader.gd") as GDScript
	_check(ll_script != null, "C3-9/11 level_loader loads for volumes")
	if ll_script == null:
		return
	var ll: Node = ll_script.new()
	root.add_child(ll)
	var parent := Node3D.new()
	root.add_child(parent)
	await process_frame
	var rec := func(cls: String) -> Dictionary:
		return {"class": cls, "extent": [1.0, 1.0, 1.0], "pos": [0.0, 0.0, 0.0], "basis": [1, 0, 0, 0, 1, 0, 0, 0, 1]}
	# C3-9 leg: the three dead BP classes must not be admitted.
	var ctx9: Dictionary = {"generate_collision": true}
	ll.call("_build_volumes", [
		rec.call("BP_PathBlocker_Spike_C"),
		rec.call("BP_BlockingSpike_Wall_C"),
		rec.call("BP_WardZone_Blocker_C"),
		rec.call("TATBlockingVolume"),
	], parent, ctx9)
	_check(parent.get_child_count() == 1 and int(ctx9.get("blocking_volume_count", -1)) == 1,
		"C3-9 only authored TATBlockingVolume admitted (dead BP gates removed)",
		"bodies=%d count=%d (fail-before: 4)" % [parent.get_child_count(), int(ctx9.get("blocking_volume_count", -1))])
	# C3-11 accumulate leg: second call adds, never assigns over.
	ll.call("_build_volumes", [rec.call("TATBlockingVolume")], parent, ctx9)
	_check(int(ctx9.get("blocking_volume_count", -1)) == 2,
		"C3-11 blocking_volume_count accumulates across calls",
		"count=%d (fail-before assign = 1)" % int(ctx9.get("blocking_volume_count", -1)))
	# C3-11 gate leg: fresh parent + ctx, generate_collision=false.
	var parent2 := Node3D.new()
	root.add_child(parent2)
	var ctx_off: Dictionary = {"generate_collision": false}
	ll.call("_build_volumes", [rec.call("TATBlockingVolume"), rec.call("TATBlockingVolume")], parent2, ctx_off)
	_check(parent2.get_child_count() == 0
		and int(ctx_off.get("collision_bodies", -1)) == 0
		and int(ctx_off.get("building_shapes", -1)) == 0,
		"C3-11 generate_collision=false spawns 0 bodies and spends 0 budget",
		"bodies=%d collision_bodies=%s building=%s (fail-before: 2 bodies)" % [
			parent2.get_child_count(), str(ctx_off.get("collision_bodies")), str(ctx_off.get("building_shapes"))])
	parent.queue_free()
	parent2.queue_free()
	ll.queue_free()
	await process_frame


## C3-13: with TAT2_PREP_STAGE=legacy exported, the authored radius rule
## still runs (far node hidden). Fail-before: legacy branch kept everything.
func _c3_13_prep_stage() -> void:
	var prep_script: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	_check(prep_script != null, "C3-13 mission_prep_ui.gd loads")
	if prep_script == null:
		return
	var prep: Control = prep_script.new() as Control
	var stage_root := Node3D.new()
	prep.add_child(stage_root)
	var near_mi := MeshInstance3D.new()
	near_mi.mesh = BoxMesh.new()
	near_mi.position = Vector3(0.0, 0.0, 0.0)
	stage_root.add_child(near_mi)
	var far_mi := MeshInstance3D.new()
	far_mi.mesh = BoxMesh.new()
	far_mi.position = Vector3(500.0, 0.0, 0.0)
	stage_root.add_child(far_mi)
	root.add_child(prep)
	await process_frame
	prep.call("_apply_stage_composition", stage_root)
	_check(not far_mi.visible,
		"C3-13 TAT2_PREP_STAGE=legacy no longer bypasses authored stage rule",
		"far_visible=%s (fail-before legacy: true)" % str(far_mi.visible))
	prep.queue_free()
	await process_frame
	OS.unset_environment("TAT2_PREP_STAGE")
