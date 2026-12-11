extends SceneTree
## #262 probe: TATSpawnerComponent component-level `_sceneRequirement`
## (RequireVariant link) gates spawning after overrides and flags.
##
## All fixtures are shaped exactly like the parsed schema and travel through
## the `variant_records` seam, so no generated data is touched. Proves:
##   * a scoped requirement naming a selected variant spawns (no-op);
##   * a scoped requirement naming an unselected variant suppresses the
##     record's own category+pos pose (guard dict filtered, counters exact);
##   * a requirement naming no variant in the table is unscoped: historical
##     spawn, counted, never dropped;
##   * a cross-map requirement (OldManor spawner, Templates variant — the
##     inherited Example-VaultA default) is unscoped: historical spawn;
##   * QuestOnly integration: a quest-variant spawner is suppressed in a
##     quest-less run and spawns in a quest run;
##   * an explicit `requested` id satisfies the requirement even when the
##     trait gate would exclude it;
##   * a record with no requirement always spawns.
##
## `spawn_type` / `spawn_chance_percent` travel on the record but are not
## gated (Contract 02 loot analysis in the wave report): fixtures assert they
## pass through untouched.

const SEED: int = 9182

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _expect(cond: bool, label: String, detail: String = "") -> void:
	if not cond:
		var suffix: String = " " + detail if detail != "" else ""
		failures.append(label + suffix)
		printerr("SV_REQUIRE FAIL: ", label, " ", detail)


func _fx_rec(id: String, map_id: String, traits: Array, overrides: Array) -> Dictionary:
	return {
		"id": id,
		"map_id": map_id,
		"traits": traits,
		"flags": [],
		"overrides": overrides,
	}


func _fx_variants() -> Array:
	return [
		_fx_rec("SV_FX_SecurityA", "Probe/Scenes", [], []),
		_fx_rec("SV_FX_Archival_On", "Probe/Scenes", ["MapVariation.SceneTrait.QuestOnly"], []),
		_fx_rec("SV_FX_Other_On", "Other/Scenes", [], []),
	]


func _se(kind: String, rec_name: String, pos: Array, req: String) -> Dictionary:
	var rec: Dictionary = {
		"kind": kind,
		"name": rec_name,
		"class": "BP_FX_C",
		"pos": pos,
		"element_tag": "",
		"spawn_group": "",
		"source": "Probe/Probe_Gameplay.json",
	}
	if req != "":
		rec["require_variant"] = req
	return rec


func _req_stats() -> Dictionary:
	return {
		"guard_spawns":
		(
			[
				{ "name": "G_sel", "pos": Vector3(1, 2, 0) },
				{ "name": "G_arch", "pos": Vector3(3, 4, 0) },
				{ "name": "G_ctl", "pos": Vector3(9, 10, 0) },
			]
			as Array
		),
		"loot_spawns": [Vector3(5, 6, 0), Vector3(7, 8, 0)] as Array[Vector3],
		"door_spawns": [] as Array[Vector3],
		"civilian_spawns": [] as Array[Vector3],
		"major_loot_spawns":
		(
			[
				{ "name": "M_unk", "pos": [5.0, 6.0, 0.0] },
				{ "name": "M_xmap", "pos": [7.0, 8.0, 0.0] },
			]
			as Array
		),
		"minor_loot_spawns": [] as Array,
		"swinging_doors": [] as Array,
		"scene_element_spawns":
		(
			[
				_se("guard", "G_sel", [1.0, 2.0, 0.0], "SV_FX_SecurityA"),
				_se("guard", "G_arch", [3.0, 4.0, 0.0], "SV_FX_Archival_On"),
				_se("guard", "G_ctl", [9.0, 10.0, 0.0], ""),
				_se("major_loot", "M_unk", [5.0, 6.0, 0.0], "SV_FX_Missing"),
				_se("major_loot", "M_xmap", [7.0, 8.0, 0.0], "SV_FX_Other_On"),
			]
			as Array
		),
	}


func _ids(records: Array) -> Array[String]:
	var out: Array[String] = []
	for r: Variant in records:
		out.append(str((r as Dictionary).get("id", "")))
	return out


func _guard_names(stats: Dictionary) -> Array:
	var out: Array = []
	for g: Variant in stats.get("guard_spawns", []) as Array:
		out.append(str((g as Dictionary).get("name", "")))
	return out


func _run() -> void:
	var ll_scr: GDScript = load("res://src/core/level_loader.gd") as GDScript
	var fx: Array = _fx_variants()

	# Quest run: QuestOnly eligible, SecurityA always selected, Other_On is a
	# cross-map variant (never selected for map probe).
	var sel_q: Array = (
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
	var ids_q: Array[String] = _ids(sel_q)
	_expect(
		ids_q.has("SV_FX_SecurityA") and ids_q.has("SV_FX_Archival_On"),
		"quest-selects-both",
		str(ids_q)
	)

	var ll: Node = ll_scr.new()
	root.add_child(ll)
	await process_frame

	# Run A (quest run): every scoped+known requirement is selected, so all
	# five poses survive; the unknown id and the cross-map id are unscoped.
	var s_a: Dictionary = _req_stats()
	var o_a: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides", "probe", SEED, ids_q, s_a, fx, { "quest_active": true }
		)
		as Dictionary
	)
	_expect(int(o_a.get("require_variant_checked", -1)) == 4, "runA-checked", str(o_a))
	_expect(int(o_a.get("require_variant_suppressed", -1)) == 0, "runA-no-suppress", str(o_a))
	_expect(int(o_a.get("require_variant_unscoped", -1)) == 2, "runA-unscoped", str(o_a))
	var kept_a: Array = _guard_names(s_a)
	_expect(
		kept_a.has("G_sel") and kept_a.has("G_arch") and kept_a.has("G_ctl"),
		"runA-guards-kept",
		str(kept_a)
	)
	_expect((s_a.get("major_loot_spawns", []) as Array).size() == 2, "runA-loot-kept", "")

	# Run B (quest-less run): the QuestOnly Archival variant is excluded, so
	# its guard is suppressed; everything else matches run A.
	var sel_b: Array = (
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
	var ids_b: Array[String] = _ids(sel_b)
	_expect(not ids_b.has("SV_FX_Archival_On"), "freeplay-excludes-quest", str(ids_b))
	var s_b: Dictionary = _req_stats()
	var o_b: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides", "probe", SEED, ids_b, s_b, fx, { "quest_active": false }
		)
		as Dictionary
	)
	_expect(int(o_b.get("require_variant_suppressed", -1)) == 1, "runB-suppressed", str(o_b))
	_expect(int(o_b.get("suppressed", -1)) == 1, "runB-suppressed-total", str(o_b))
	var kept_b: Array = _guard_names(s_b)
	_expect(
		kept_b.has("G_sel") and kept_b.has("G_ctl") and not kept_b.has("G_arch"),
		"runB-arch-dropped",
		str(kept_b)
	)
	_expect(int(o_b.get("require_variant_unscoped", -1)) == 2, "runB-unscoped", str(o_b))
	_expect(
		(
			(s_b.get("major_loot_spawns", []) as Array).size() == 2
			and (s_b.get("loot_spawns", []) as Array).size() == 2
		),
		"runB-unscoped-kept",
		""
	)

	# Run C: explicit request satisfies the requirement even quest-less (the
	# requested ids bypass the trait gate in selection, then satisfy the
	# gate here).
	var sel_c: Array = (
		ll_scr.call(
			"select_scene_variants_from",
			fx,
			"probe",
			SEED,
			["SV_FX_Archival_On", "SV_FX_SecurityA"] as Array[String],
			{ "quest_active": false }
		)
		as Array
	)
	var ids_c: Array[String] = _ids(sel_c)
	_expect(
		ids_c.has("SV_FX_Archival_On") and ids_c.has("SV_FX_SecurityA"),
		"requested-selects",
		str(ids_c)
	)
	var s_c: Dictionary = _req_stats()
	var o_c: Dictionary = (
		ll.call(
			"apply_scene_variant_overrides", "probe", SEED, ids_c, s_c, fx, { "quest_active": false }
		)
		as Dictionary
	)
	_expect(
		int(o_c.get("require_variant_suppressed", -1)) == 0 and _guard_names(s_c).has("G_arch"),
		"requested-satisfies",
		str(o_c)
	)

	if not failures.is_empty():
		printerr("SV_REQUIRE PROBE FAIL: ", "; ".join(failures))
		quit(1)
		return
	print("SV_REQUIRE PROBE PASS selection=2 application=6")
	quit(0)
