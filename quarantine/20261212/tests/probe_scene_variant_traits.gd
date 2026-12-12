extends SceneTree
## #287 probe: TATSceneVariantConfig `_sceneTraits` gate selection and
## `_simpleFlags` apply as forced presence after every override.
##
## All fixtures are shaped exactly like the parsed schema and travel through
## the `variant_records` seam, so no generated data is touched. Proves:
##   * QuestOnly variants are eligible by default (historical behaviour) and
##     under quest_active=true, excluded under quest_active=false;
##   * Difficulty.MasterThief variants are excluded on a Novice run, eligible
##     on a Master Thief run and when no difficulty is given (unknown);
##   * an explicit `requested` id bypasses the trait gate;
##   * a MajorLoot flag lifts a Never suppression (suppression recorded, then
##     lifted; the loot pose survives filtering);
##   * a NoMajorLoot flag suppresses a matching major-loot pose;
##   * a flag with no category (Guildhall.*) is counted unmapped, never
##     retargeted;
##   * a Locks.Doors flag locks every unlocked door (uniform Always rule).

const SEED: int = 4242

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String, detail: String = "") -> void:
	if not cond:
		var suffix: String = " " + detail if detail != "" else ""
		failures.append(label + suffix)
		printerr("SV_TRAITS FAIL: ", label, " ", detail)


func _fx_rec(id: String, traits: Array, flags: Array, overrides: Array) -> Dictionary:
	return {
		"id": id,
		"map_id": "probe",
		"traits": traits,
		"flags": flags,
		"overrides": overrides,
	}


func _sel_variants() -> Array:
	return [
		_fx_rec("SV_FX_QuestOnly_On", ["MapVariation.SceneTrait.QuestOnly"], [], []),
		_fx_rec("SV_FX_MasterC", ["Difficulty.MasterThief"], [], []),
		_fx_rec("SV_FX_Open", ["MapVariation.SceneTrait.Open"], [], []),
	]


func _ids(records: Array) -> Array:
	var out: Array = []
	for r: Variant in records:
		out.append(str((r as Dictionary).get("id", "")))
	return out


func _major_stats() -> Dictionary:
	return {
		"guard_spawns": [] as Array[Vector3],
		"loot_spawns": [Vector3(1, 9, 0)] as Array[Vector3],
		"door_spawns": [] as Array[Vector3],
		"civilian_spawns": [] as Array[Vector3],
		"major_loot_spawns": [{ "pos": [1.0, 9.0, 0.0] }] as Array,
		"minor_loot_spawns": [] as Array,
		"swinging_doors": [] as Array,
		"scene_element_spawns":
		(
			[
				{
					"kind": "major_loot",
					"name": "Major_0",
					"pos": [1.0, 9.0, 0.0],
					"element_tag": "",
					"spawn_group": "",
				},
			]
			as Array
		),
	}


func _run() -> void:
	var ll_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	var fx: Array = _sel_variants()

	# Selection: default keeps every trait eligible (historical behaviour).
	var dflt: Array = (
		ll_scr.call("select_scene_variants_from", fx, "probe", SEED, [] as Array[String], {})
		as Array
	)
	_expect(
		_ids(dflt).has("SV_FX_QuestOnly_On") and _ids(dflt).has("SV_FX_MasterC"),
		"default-keeps-gated",
		str(_ids(dflt))
	)
	# Quest gate.
	var noq: Array = (
		ll_scr.call(
			"select_scene_variants_from",
			fx,
			"probe",
			SEED,
			[] as Array[String],
			{ "quest_active": false }
		)
		as Array
	)
	_expect(
		not _ids(noq).has("SV_FX_QuestOnly_On") and _ids(noq).has("SV_FX_Open"),
		"quest-gate",
		str(_ids(noq))
	)
	var yesq: Array = (
		ll_scr.call(
			"select_scene_variants_from",
			fx,
			"probe",
			SEED,
			[] as Array[String],
			{ "quest_active": true }
		)
		as Array
	)
	_expect(_ids(yesq).has("SV_FX_QuestOnly_On"), "quest-open", str(_ids(yesq)))
	# Difficulty gate.
	var nov_ctx: Dictionary = { "difficulty": "Novice" }
	var nov: Array = (
		ll_scr.call("select_scene_variants_from", fx, "probe", SEED, [] as Array[String], nov_ctx)
		as Array
	)
	_expect(
		not _ids(nov).has("SV_FX_MasterC") and _ids(nov).has("SV_FX_Open"),
		"difficulty-novice",
		str(_ids(nov))
	)
	var mst: Array = (
		ll_scr.call(
			"select_scene_variants_from",
			fx,
			"probe",
			SEED,
			[] as Array[String],
			{ "difficulty": "Master Thief" }
		)
		as Array
	)
	_expect(_ids(mst).has("SV_FX_MasterC"), "difficulty-master", str(_ids(mst)))
	# Explicit request bypasses the trait gate.
	var req_ids: Array[String] = ["SV_FX_QuestOnly_On"]
	var req: Array = (
		ll_scr.call(
			"select_scene_variants_from", fx, "probe", SEED, req_ids, { "quest_active": false }
		)
		as Array
	)
	_expect(_ids(req) == ["SV_FX_QuestOnly_On"], "requested-bypass", str(_ids(req)))

	# Application through the fixture seam.
	var ll: Node = ll_scr.new()
	root.add_child(ll)
	await process_frame

	# MajorLoot flag lifts a Never suppression; the pose survives filtering.
	var lift_ov: Array = [
		{
			"tag": "MapVariation.SceneElement.MajorLoot",
			"type": "ETATSceneSpawnerOverrideType::Never",
			"chance": 100.0,
		},
	]
	var lift_fx: Array = [
		_fx_rec("SV_FX_Lift", [], ["MapVariation.SceneElement.MajorLoot"], lift_ov),
	]
	var s_lift: Dictionary = _major_stats()
	var o_lift: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides",
			"probe",
			SEED,
			["SV_FX_Lift"] as Array[String],
			s_lift,
			lift_fx
		)
		as Dictionary
	)
	_expect(
		int(o_lift.get("suppressed", -1)) == 1,
		"lift-suppressed-count",
		str(o_lift.get("suppressed"))
	)
	_expect(int(o_lift.get("flags_lifted", -1)) == 1, "lift-flag", str(o_lift))
	var lift_kept: int = (s_lift.get("loot_spawns", []) as Array).size()
	_expect(lift_kept == 1, "lift-pose-kept", str(lift_kept))
	var lift_rec: int = (s_lift.get("major_loot_spawns", []) as Array).size()
	_expect(lift_rec == 1, "lift-record-kept", "")

	# NoMajorLoot flag suppresses the same pose.
	var never_fx: Array = [
		_fx_rec("SV_FX_Off", [], ["MapVariation.SceneElement.NoMajorLoot"], []),
	]
	var s_nev: Dictionary = _major_stats()
	var o_nev: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides",
			"probe",
			SEED,
			["SV_FX_Off"] as Array[String],
			s_nev,
			never_fx
		)
		as Dictionary
	)
	_expect(int(o_nev.get("suppressed", -1)) == 1, "never-suppressed", str(o_nev))
	var nev_kept: bool = (s_nev.get("loot_spawns", []) as Array).is_empty()
	_expect(nev_kept, "never-pose-dropped", "")
	var nev_rec: bool = (s_nev.get("major_loot_spawns", []) as Array).is_empty()
	_expect(nev_rec, "never-record-dropped", "")

	# A flag with no category is counted unmapped, never retargeted.
	var set_fx: Array = [
		_fx_rec("SV_FX_Set", [], ["MapVariation.SceneElement.Guildhall.LootTheRoom"], []),
	]
	var s_set: Dictionary = _major_stats()
	var o_set: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides",
			"probe",
			SEED,
			["SV_FX_Set"] as Array[String],
			s_set,
			set_fx
		)
		as Dictionary
	)
	_expect(
		int(o_set.get("unmapped", -1)) == 1 and int(o_set.get("applied", -1)) == 0,
		"flag-unmapped",
		str(o_set)
	)
	var set_kept: int = (s_set.get("loot_spawns", []) as Array).size()
	_expect(set_kept == 1, "flag-unmapped-no-retarget", "")

	# A Locks.Doors flag locks every unlocked door (uniform Always rule).
	var door_fx: Array = [
		_fx_rec("SV_FX_Doors", [], ["MapVariation.SceneElement.Locks.Doors"], []),
	]
	var doors: Array = []
	for i: int in range(4):
		doors.append({ "name": "Door_%d" % i, "actor": "Actor_%d" % i, "pos": [float(i), 0.0, 0.0] })
	var s_door: Dictionary = _major_stats()
	s_door["swinging_doors"] = doors
	var o_door: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides",
			"probe",
			SEED,
			["SV_FX_Doors"] as Array[String],
			s_door,
			door_fx
		)
		as Dictionary
	)
	var all_locked: bool = true
	for d: Variant in doors:
		if not bool((d as Dictionary).get("scene_locked", false)):
			all_locked = false
	_expect(
		all_locked and int(o_door.get("locked", -1)) == 4,
		"door-flag-locks",
		str(o_door.get("locked"))
	)

	if not failures.is_empty():
		printerr("SV_TRAITS PROBE FAIL: ", "; ".join(failures))
		quit(1)
		return
	print("SV_TRAITS PROBE PASS selection=6 application=4")
	quit(0)
