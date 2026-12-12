extends SceneTree
## #11 probe: SceneElement/SpawnGroup -> actor-category mapping and the seeded
## per-actor spawner-override roll.
##
## The applied fixture is shaped exactly like the parsed TATSceneVariantConfig
## schema and the `scene_element_spawns` records the loader emits (kind / pos /
## element_tag / spawn_group / source); it is passed through the
## `variant_records` seam so no generated data is touched. Proves:
##   * all six authored categories (doors, windows, lights, guards, major loot,
##     quest) resolve from their MapVariation.SceneElement root, and
##     MapVariation.SpawnGroup.MajorLoot / MinorLoot.* resolve to loot
##     categories while location/utility groups stay unmapped;
##   * Force/Always always applies, Never always suppresses, OverrideChance is
##     a per-actor seeded percentage;
##   * a fixed seed reproduces the same allowed set through
##     apply_scene_variant_overrides and another seed can differ;
##   * suppression is category-scoped (a suppressed major-loot marker cannot
##     delete a guard that shares the position);
##   * a payload with no light/window spawners reports those overrides as
##     unmapped instead of applying them to doors.

const SOURCE: String = "Buildings/Probe/Probe_L0.json"
const SEED_A: int = 4242
const SEED_B: int = 9999

var ll_scr: GDScript


func _init() -> void:
	call_deferred("_run")


func _make_stats(include_lights_windows: bool) -> Dictionary:
	var doors: Array = []
	for i: int in range(40):
		doors.append({
			"name": "Door_%d" % i,
			"actor": "Actor_%d" % i,
			"pos": [float(i), 0.0, 0.0],
			"source": SOURCE,
		})
	var guards: Array = []
	var scene: Array = []
	var major: Array = []
	var minor: Array = []
	var quest: Array = []
	for i: int in range(12):
		var gp: Array = [float(i), 5.0, 0.0]
		guards.append({
			"pos": Vector3(gp[0], gp[1], gp[2]),
			"name": "Guard_%d" % i,
			"class": "MissionSpawner_Character",
			"spawn_bucket": "",
			"spawn_layers": [] as Array,
			"source_file": SOURCE,
		})
		scene.append({
			"kind": "guard",
			"name": "GuardSpawn_%d" % i,
			"pos": gp,
			"element_tag": "MapVariation.SceneElement.Guards",
			"spawn_group": "",
			"source": SOURCE,
		})
	for i: int in range(8):
		var mp: Array = [float(i), 9.0, 0.0]
		major.append({ "pos": Vector3(mp[0], mp[1], mp[2]), "class": "MissionSpawner_MajorLoot", "source_file": SOURCE })
		# No ElementTag on the spawner: the category must come from SpawnGroup.
		scene.append({
			"kind": "",
			"name": "MajorSpawn_%d" % i,
			"pos": mp,
			"element_tag": "",
			"spawn_group": "MapVariation.SpawnGroup.MajorLoot",
			"source": SOURCE,
		})
	for i: int in range(6):
		var np: Array = [float(i), 13.0, 0.0]
		minor.append({ "pos": Vector3(np[0], np[1], np[2]), "class": "MissionSpawner_MinorLoot", "source_file": SOURCE })
		scene.append({
			"kind": "minor_loot",
			"name": "MinorSpawn_%d" % i,
			"pos": np,
			"element_tag": "",
			"spawn_group": "MapVariation.SpawnGroup.MinorLoot.Basement",
			"source": SOURCE,
		})
	for i: int in range(4):
		var qp: Array = [float(i), 17.0, 0.0]
		quest.append(Vector3(qp[0], qp[1], qp[2]))
		scene.append({
			"kind": "quest",
			"name": "QuestSpawn_%d" % i,
			"pos": qp,
			"element_tag": "MapVariation.SceneElement.Quest",
			"spawn_group": "",
			"source": SOURCE,
		})
	if include_lights_windows:
		for i: int in range(2):
			scene.append({
				"kind": "light",
				"name": "Light_%d" % i,
				"pos": [float(i), 21.0, 0.0],
				"element_tag": "MapVariation.SceneElement.Lights",
				"spawn_group": "",
				"source": SOURCE,
			})
			scene.append({
				"kind": "window",
				"name": "Window_%d" % i,
				"pos": [float(i), 25.0, 0.0],
				"element_tag": "MapVariation.SceneElement.Locks.Windows",
				"spawn_group": "",
				"source": SOURCE,
			})
	return {
		"guard_spawns": guards,
		"loot_spawns": quest,
		"door_spawns": [] as Array[Vector3],
		"civilian_spawns": [] as Array[Vector3],
		"major_loot_spawns": major,
		"minor_loot_spawns": minor,
		"swinging_doors": doors,
		"scene_element_spawns": scene,
	}


func _fixture() -> Array:
	return [
		{
			"id": "SV_Probe_AllCategories",
			"map_id": "Maps/ProbeFixture",
			"overrides": [
				{
					"tag": "MapVariation.SceneElement.Locks.Doors",
					"type": "ETATSceneSpawnerOverrideType::OverrideChance",
					"chance": 50.0,
				},
				{
					"tag": "MapVariation.SceneElement.Guards",
					"type": "ETATSceneSpawnerOverrideType::OverrideChance",
					"chance": 50.0,
				},
				{
					"tag": "MapVariation.SceneElement.MajorLoot",
					"type": "ETATSceneSpawnerOverrideType::OverrideChance",
					"chance": 50.0,
				},
				{
					"tag": "MapVariation.SceneElement.Quest",
					"type": "ETATSceneSpawnerOverrideType::Always",
					"chance": 100.0,
				},
				{
					"tag": "MapVariation.SceneElement.MinorLoot",
					"type": "ETATSceneSpawnerOverrideType::Never",
					"chance": 100.0,
				},
				{
					"tag": "MapVariation.SceneElement.Lights",
					"type": "ETATSceneSpawnerOverrideType::Never",
					"chance": 100.0,
				},
				{
					"tag": "MapVariation.SceneElement.Locks.Windows",
					"type": "ETATSceneSpawnerOverrideType::Force",
					"chance": 100.0,
				},
			],
		},
	]


func _snippet_signature(stats: Dictionary) -> String:
	var guard_names: Array = []
	for gv: Variant in stats.get("guard_spawns", []) as Array:
		if gv is Dictionary:
			guard_names.append(str((gv as Dictionary).get("name", "")))
	guard_names.sort()
	var locked: int = 0
	for dv: Variant in stats.get("swinging_doors", []) as Array:
		if dv is Dictionary and bool((dv as Dictionary).get("scene_locked", false)):
			locked += 1
	return "guards=%s|doors_locked=%d|major=%d|minor=%d|loot=%d" % [
		",".join(PackedStringArray(guard_names)),
		locked,
		(stats.get("major_loot_spawns", []) as Array).size(),
		(stats.get("minor_loot_spawns", []) as Array).size(),
		(stats.get("loot_spawns", []) as Array).size(),
	]


func _run() -> void:
	await process_frame
	ll_scr = load("res://src/core/level_loader.gd") as GDScript
	if ll_scr == null:
		printerr("SV_OVERRIDES PROBE FAIL: level_loader.gd did not load")
		quit(1)
		return
	var ll: Node = ll_scr.new()
	root.add_child(ll)
	await process_frame

	# 1. Mapping: all six authored categories, plus the SpawnGroup vocabulary.
	var categories: Dictionary = {
		"MapVariation.SceneElement.Locks.Doors": "door",
		"MapVariation.SceneElement.Locks.Windows": "window",
		"MapVariation.SceneElement.Lights": "light",
		"MapVariation.SceneElement.Lights.Sconces": "light",
		"MapVariation.SceneElement.Guards": "guard",
		"MapVariation.SceneElement.MajorLoot": "major_loot",
		"MapVariation.SceneElement.NoMajorLoot": "major_loot",
		"MapVariation.SceneElement.Quest": "quest",
	}
	var missing: Array = []
	for tag: Variant in categories.keys():
		if str(ll_scr.call("scene_override_category", str(tag))) != str(categories[tag]):
			missing.append(str(tag))
	var unmapped_tags_ok: bool = (
		str(ll_scr.call("scene_override_category", "MapVariation.SceneElement.Vault")) == ""
		and str(ll_scr.call("scene_override_category", "MapVariation.SceneElement.Guildhall.LootTheRoom")) == ""
		and str(ll_scr.call("scene_override_category", "")) == ""
	)
	var groups: Dictionary = {
		"MapVariation.SpawnGroup.MajorLoot": "major_loot",
		"MapVariation.SpawnGroup.MinorLoot.SecondFloor.VaultArchive": "minor_loot",
		"MapVariation.SpawnGroup.Guildhall.FirstFloor.BanquetHall": "",
		"MapVariation.SpawnGroup.OldManor.Loot.Tower": "",
		"MapVariation.SpawnGroup.Traps": "",
	}
	var groups_bad: Array = []
	for gtag: Variant in groups.keys():
		if str(ll_scr.call("scene_spawn_group_category", str(gtag))) != str(groups[gtag]):
			groups_bad.append(str(gtag))
	var mapping_ok: bool = missing.is_empty() and groups_bad.is_empty() and unmapped_tags_ok

	# 2. Roll semantics: Force/Always true, Never false, chance is a percentage.
	var force_ok: bool = bool(ll_scr.call("_sv_override_applies", "ETATSceneSpawnerOverrideType::Force", 0.0, 7, "a", "t")) \
		and bool(ll_scr.call("_sv_override_applies", "ETATSceneSpawnerOverrideType::Always", 0.0, 7, "a", "t")) \
		and not bool(ll_scr.call("_sv_override_applies", "ETATSceneSpawnerOverrideType::Never", 100.0, 7, "a", "t"))
	var zero_hits: int = 0
	var hundred_hits: int = 0
	for i: int in range(200):
		if bool(ll_scr.call("_sv_override_applies", "ETATSceneSpawnerOverrideType::OverrideChance", 0.0, 11, "Actor_%d" % i, "t")):
			zero_hits += 1
		if bool(ll_scr.call("_sv_override_applies", "ETATSceneSpawnerOverrideType::OverrideChance", 100.0, 11, "Actor_%d" % i, "t")):
			hundred_hits += 1
	var percent_ok: bool = zero_hits == 0 and hundred_hits == 200

	# 3. Fixed seed reproduces the allowed set; another seed can differ.
	var s_a1: Dictionary = _make_stats(true)
	var o_a1: Dictionary = ll.call("apply_scene_variant_overrides", "probe", SEED_A,
		["SV_Probe_AllCategories"] as Array[String], s_a1, _fixture()) as Dictionary
	var s_a2: Dictionary = _make_stats(true)
	var o_a2: Dictionary = ll.call("apply_scene_variant_overrides", "probe", SEED_A,
		["SV_Probe_AllCategories"] as Array[String], s_a2, _fixture()) as Dictionary
	var s_b: Dictionary = _make_stats(true)
	var o_b: Dictionary = ll.call("apply_scene_variant_overrides", "probe", SEED_B,
		["SV_Probe_AllCategories"] as Array[String], s_b, _fixture()) as Dictionary
	var sig_a1: String = _snippet_signature(s_a1)
	var sig_a2: String = _snippet_signature(s_a2)
	var sig_b: String = _snippet_signature(s_b)
	var reproducible: bool = sig_a1 == sig_a2
	var varies_by_seed: bool = sig_a1 != sig_b

	# 4. Category effects on the same runs.
	var guards_a: int = (s_a1.get("guard_spawns", []) as Array).size()
	var doors_locked_a: int = int(o_a1.get("locked", 0))
	var quest_a: int = (s_a1.get("loot_spawns", []) as Array).size()
	var minor_a: int = (s_a1.get("minor_loot_spawns", []) as Array).size()
	var cats_a: Dictionary = o_a1.get("categories", {}) as Dictionary
	var light_stat: Dictionary = cats_a.get("light", {}) as Dictionary
	var window_stat: Dictionary = cats_a.get("window", {}) as Dictionary
	var effect_ok: bool = guards_a > 0 and guards_a < 12 \
		and doors_locked_a > 0 and doors_locked_a < 40 \
		and int(o_a1.get("suppressed", 0)) > 0 \
		and quest_a == 4 \
		and minor_a == 0 \
		and int(light_stat.get("matched", 0)) == 2 and int(light_stat.get("suppressed", 0)) == 2 \
		and int(window_stat.get("matched", 0)) == 2 and int(window_stat.get("suppressed", 0)) == 0

	# 5. Payload shape without light/window spawners: those overrides are
	# reported unmapped, never retargeted at the door set.
	var s_payload: Dictionary = _make_stats(false)
	var o_payload: Dictionary = ll.call("apply_scene_variant_overrides", "probe", SEED_A,
		["SV_Probe_AllCategories"] as Array[String], s_payload, _fixture()) as Dictionary
	var payload_cats: Dictionary = o_payload.get("categories", {}) as Dictionary
	var payload_unmapped_ok: bool = not payload_cats.has("light") and not payload_cats.has("window") \
		and int(o_payload.get("unmapped", 0)) >= 2 \
		and (s_payload.get("swinging_doors", []) as Array).size() == 40

	# 6. Suppression is category-scoped: a suppressed major-loot marker at a
	# guard's exact position must delete the loot entry and keep the guard.
	var shared: Dictionary = _make_stats(false)
	(shared["scene_element_spawns"] as Array).append({
		"kind": "major_loot",
		"name": "SharedMarker",
		"pos": [0.0, 5.0, 0.0],
		"element_tag": "MapVariation.SceneElement.MajorLoot",
		"spawn_group": "",
		"source": SOURCE,
	})
	(shared["major_loot_spawns"] as Array).append({
		"pos": Vector3(0.0, 5.0, 0.0),
		"class": "MissionSpawner_MajorLoot",
		"source_file": SOURCE,
	})
	var shared_before: int = (shared["guard_spawns"] as Array).size()
	var major_before: int = (shared["major_loot_spawns"] as Array).size()
	var never_major: Array = [{
		"id": "SV_Probe_MajorNever",
		"map_id": "Maps/ProbeFixture",
		"overrides": [
			{
				"tag": "MapVariation.SceneElement.MajorLoot",
				"type": "ETATSceneSpawnerOverrideType::Never",
				"chance": 100.0,
			},
		],
	}]
	var o_shared: Dictionary = ll.call("apply_scene_variant_overrides", "probe", SEED_A,
		["SV_Probe_MajorNever"] as Array[String], shared, never_major) as Dictionary
	var shared_after: int = (shared["guard_spawns"] as Array).size()
	var major_after: int = (shared["major_loot_spawns"] as Array).size()
	# Never suppresses every major-loot record (9 = 8 corpus + the shared one),
	# and none of the 12 guards that share those positions.
	var scoped_ok: bool = int(o_shared.get("active", 0)) == 1 \
		and int(o_shared.get("suppressed", 0)) == major_before \
		and shared_after == shared_before and major_after == 0

	var ok: bool = mapping_ok and force_ok and percent_ok and reproducible \
		and varies_by_seed and effect_ok and payload_unmapped_ok and scoped_ok
	print("SV_OVERRIDES PROBE mapping=", mapping_ok, " force=", force_ok, " percent=", percent_ok,
		" reproducible=", reproducible, " varies_by_seed=", varies_by_seed,
		" effect=", effect_ok, " payload_unmapped=", payload_unmapped_ok,
		" category_scoped=", scoped_ok)
	print("SV_OVERRIDES PROBE seed_a=", SEED_A, " guards=", guards_a, "/12 doors_locked=", doors_locked_a,
		"/40 major=", (s_a1.get("major_loot_spawns", []) as Array).size(), "/8 quest=", quest_a,
		"/4 minor=", minor_a, "/6 seed_b_differs=", varies_by_seed)
	if not ok:
		printerr("SV_OVERRIDES PROBE FAIL missing=", missing, " groups_bad=", groups_bad,
			" unmapped_tags_ok=", unmapped_tags_ok, " sig_a1=", sig_a1, " sig_a2=", sig_a2, " sig_b=", sig_b,
			" categories=", cats_a, " payload_unmapped=", o_payload.get("unmapped", 0),
			" shared_before=", shared_before, " shared_after=", shared_after,
			" major_before=", major_before, " major_after=", major_after,
			" shared_suppressed=", o_shared.get(
				"suppressed",
				0,
			), " shared_active=", o_shared.get("active", 0))
		quit(1)
		return
	print("SV_OVERRIDES PROBE PASS")
	quit(0)
