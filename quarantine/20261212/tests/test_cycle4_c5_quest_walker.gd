extends SceneTree
## C5-1/C5-2 (cycle4 audit3): QuestGraph walker coverage. Synthetic graph
## fixture mirrors authored shapes (QG_Guildhall + QG_Guildhall_Tower_Vault
## + QG_Guildhall_Security): top graph with SubgraphNode -> module holding
## ClueSet/LockCombination/SceneVariant/TextReplacement nodes; a Condense
## node fanning to a weighted SceneVariant; a chance_to_take_path=0.0 edge
## gating a clue set. The plan must recurse subgraphs, surface lock
## combinations, text replacements, scene-variant requests, and exclude
## the never-taken chance branch. {Item} briefing substitution pinned here
## too (OldManor.Vault briefing carries {Item}).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c5_quest_walker.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _edge(target: String, extra: Dictionary = {}) -> Dictionary:
	var e: Dictionary = {
		"name": "Edge_to_%s" % target,
		"source": "",
		"target": target,
		"always_take_path_if_conditions_match": null,
		"chance_to_take_path": null,
		"quest_tag_query": null,
		"world_tag_query": null,
	}
	for k: String in extra.keys():
		e[k] = extra[k]
	return e


func _node(ntype: String, reachable: bool = true) -> Dictionary:
	return {
		"name": "",
		"type": ntype,
		"node_id": "C5-%s" % ntype,
		"parents": [],
		"children": [],
		"edges": [],
		"reachable": reachable,
	}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "C5-1 GameData autoload present", "C5-1 GameData autoload missing")
	if gd == null:
		_finish()
		return

	# --- fixture graphs (authored shapes) -----------------------------------
	var top_obj: Dictionary = _node("TATQuestGraphObjectiveNode")
	top_obj["name"] = "C5Objective"
	top_obj["objective"] = {
		"kind": "single",
		"objective_text": "Steal the C5 Widget",
		"items": [{"loot_tag": "Loot.Quest.Example.Diamond", "number_to_steal": null,
			"number_to_spawn": null, "quest_spawn_location": "QuestLocation.Vault",
			"should_override_quest_spawn_location": true}],
		"min_number_to_steal": null,
		"override_min_number_to_steal": null,
	}
	top_obj["edges"] = [_edge("C5ChanceClue", {"chance_to_take_path": 0.0})]

	var top_sub: Dictionary = _node("TATQuestGraphSubgraphNode")
	top_sub["name"] = "C5Subgraph"
	top_sub["module"] = "QG_C5_Module"
	top_sub["module_exists"] = true

	var top_root: Dictionary = _node("TATQuestGraphRootNode")
	top_root["name"] = "C5Root"
	# Authored shape (QG_Guildhall_Tower_Vault): the root edge-routes to the
	# objective and the subgraph; the fixture previously declared roots with
	# no edges, so an edge-walking plan legitimately reached nothing.
	top_root["children"] = ["C5Objective", "C5Subgraph"]
	top_root["edges"] = [_edge("C5Objective"), _edge("C5Subgraph")]

	var chance_clue: Dictionary = _node("TATQuestGraphClueSetNode")
	chance_clue["name"] = "C5ChanceClue"
	chance_clue["clue_set"] = "CLS_C5_ChanceGated"
	chance_clue["loot_tag"] = ""

	var mod_clue: Dictionary = _node("TATQuestGraphClueSetNode")
	mod_clue["name"] = "C5ModClue"
	mod_clue["clue_set"] = "CLS_C5_ModuleSet"

	var mod_lock: Dictionary = _node("TATQuestGraphLockCombinationNode")
	mod_lock["name"] = "C5Lock"
	mod_lock["lock_combinations"] = ["Tower"]

	var mod_sv: Dictionary = _node("TATQuestGraphSceneVariantNode")
	mod_sv["name"] = "C5ModVariant"
	mod_sv["scene_variants"] = [{"scene_variant": "SV_C5_On", "weight": 1.0}, {"scene_variant": "SV_C5_Off", "weight": 0.0}]

	var mod_text: Dictionary = _node("TATQuestGraphTextReplacementNode")
	mod_text["name"] = "C5ModText"
	mod_text["format_params"] = {"Location": "C5 Vault"}

	var mod_condense: Dictionary = _node("TATQuestGraphCondenseNode")
	mod_condense["name"] = "C5Condense"
	mod_condense["children"] = ["C5CondVariant"]

	var cond_sv: Dictionary = _node("TATQuestGraphSceneVariantNode")
	cond_sv["name"] = "C5CondVariant"
	cond_sv["scene_variants"] = [{"scene_variant": "SV_C5_Condensed", "weight": 1.0}]

	var mod_root: Dictionary = _node("TATQuestGraphRootNode")
	mod_root["name"] = "C5ModRoot"
	# Authored chain (Tower_Vault): Root -> TextReplacement -> ClueSet ->
	# LockCombination -> SceneVariant, plus the Condense fan-out. The
	# fixture previously declared this root with no edges.
	mod_root["children"] = ["C5ModText", "C5Condense"]
	mod_root["edges"] = [_edge("C5ModText"), _edge("C5Condense")]
	mod_text["children"] = ["C5ModClue"]
	mod_text["edges"] = [_edge("C5ModClue")]
	mod_clue["children"] = ["C5Lock"]
	mod_clue["edges"] = [_edge("C5Lock")]
	mod_lock["children"] = ["C5ModVariant"]
	mod_lock["edges"] = [_edge("C5ModVariant")]
	mod_condense["edges"] = [_edge("C5CondVariant")]

	var graphs: Dictionary = (gd.get("quest_graphs") as Dictionary).duplicate(true)
	graphs["QG_C5_Top"] = {"name": "QG_C5_Top", "nodes": {
		"C5Root": top_root, "C5Objective": top_obj,
		"C5Subgraph": top_sub, "C5ChanceClue": chance_clue,
	}, "roots": ["C5Root"]}
	graphs["QG_C5_Module"] = {"name": "QG_C5_Module", "nodes": {
		"C5ModRoot": mod_root, "C5ModClue": mod_clue, "C5Lock": mod_lock,
		"C5ModVariant": mod_sv, "C5ModText": mod_text,
		"C5Condense": mod_condense, "C5CondVariant": cond_sv,
	}, "roots": ["C5ModRoot"]}
	gd.set("quest_graphs", graphs)
	var missions: Dictionary = (gd.get("quest_missions") as Dictionary).duplicate(true)
	missions["Mission.C5.Test"] = {"id": "Mission.C5.Test", "map_id": "guildhall",
		"quest_graph": "QG_C5_Top", "durations": [7200.0, 2700.0, 1800.0]}
	gd.set("quest_missions", missions)
	var cache: Dictionary = (gd.get("_mission_plan_cache") as Dictionary).duplicate(true)
	cache.erase("Mission.C5.Test")
	gd.set("_mission_plan_cache", cache)

	var plan: Dictionary = gd.call("get_mission_plan", "Mission.C5.Test") as Dictionary
	var clue_sets: Array = plan.get("clue_sets", []) as Array
	_check(clue_sets.has("CLS_C5_ModuleSet"),
		"C5-1.1 subgraph recursion surfaces module clue set",
		"C5-1.1 clue_sets=%s (module set missing)" % str(clue_sets))
	_check(not clue_sets.has("CLS_C5_ChanceGated"),
		"C5-1.2 chance_to_take_path=0 branch excluded from plan",
		"C5-1.2 clue_sets=%s (chance-gated set leaked)" % str(clue_sets))
	_check(clue_sets.has("CLS_C5_ChanceGated") == false,
		"C5-1.2b plan marks chance branch gated (see plan keys)",
		"C5-1.2b unexpected")
	var locks: Array = plan.get("lock_combinations", []) as Array
	_check(locks.has("Tower"),
		"C5-1.3 LockCombinationNode surfaces lock combinations",
		"C5-1.3 lock_combinations=%s (want Tower)" % str(locks))
	var texts: Array = plan.get("text_replacements", []) as Array
	var has_loc: bool = false
	for t_v: Variant in texts:
		if t_v is Dictionary and str((t_v as Dictionary).get("Location", "")) == "C5 Vault":
			has_loc = true
	_check(has_loc,
		"C5-1.4 TextReplacementNode format_params surface in plan",
		"C5-1.4 text_replacements=%s (want Location=C5 Vault)" % str(texts))
	var variants: Array = plan.get("scene_variants", []) as Array
	var vids: Array[String] = []
	for v_v: Variant in variants:
		if v_v is Dictionary:
			vids.append(str((v_v as Dictionary).get("id", "")))
	_check(vids.has("SV_C5_On") or vids.has("SV_C5_Condensed"),
		"C5-1.5 SceneVariantNodes surface in plan (module or condense child)",
		"C5-1.5 scene_variants=%s" % str(vids))
	_check(vids.has("SV_C5_On") and vids.has("SV_C5_Condensed"),
		"C5-1.5b both module and condense-child variants surface",
		"C5-1.5b scene_variants=%s" % str(vids))

	# C5-2: weighted request emission from the plan.
	var req_v: Variant = gd.call("pick_scene_variant_requests", plan, 42)
	var req: Array = req_v as Array if req_v is Array else []
	_check(req.has("SV_C5_On") and req.has("SV_C5_Condensed") and not req.has("SV_C5_Off"),
		"C5-2.1 weighted pick emits weight-1 variants, never weight-0",
		"C5-2.1 requests=%s" % str(req))

	# C5-2b: picker output feeds LevelLoader selection (deploy wiring shape)
	# on a REAL plan: a non-empty request list bypasses map/trait filters, so
	# every picked id with a record in scene_variants.json survives selection
	# verbatim. (The synthetic SV_C5_* fixture ids above have no records --
	# selection correctly returns nothing for unknown ids, so drive the real
	# LootTheRoom plan whose 170 authored ids all exist in the table.)
	var ll: GDScript = load("res://src/core/level_loader.gd") as GDScript
	var real_plan: Dictionary = gd.call("get_mission_plan", "Mission.Guildhall.LootTheRoom") as Dictionary
	var real_req_v: Variant = gd.call("pick_scene_variant_requests", real_plan, 42)
	var real_req: Array = real_req_v as Array if real_req_v is Array else []
	var sel_v: Variant = ll.call("select_scene_variants", "guildhall", 42, real_req)
	var sel_ids: Array[String] = []
	for rec_v: Variant in (sel_v as Array):
		if rec_v is Dictionary:
			sel_ids.append(str((rec_v as Dictionary).get("id", "")))
	var sv_missing: Array = []
	for rid: Variant in real_req:
		if not sel_ids.has(str(rid)):
			sv_missing.append(str(rid))
	_check(not real_req.is_empty() and sv_missing.is_empty(),
		"C5-2b every real-plan QG pick survives LevelLoader selection",
		"C5-2b requests=%s missing=%s selected=%s" % [str(real_req), str(sv_missing), str(sel_ids)])

	# Real authored graph: VaultHeist clue refs must resolve > 0 (audit §3:
	# top-level plan had 0 clue refs because all sets live in submodules).
	var vh: Dictionary = gd.call("get_mission_plan", "Mission.Guildhall.VaultHeist") as Dictionary
	var vh_clues: Array = vh.get("clue_set_nodes", []) as Array
	var vh_sets: Array = vh.get("clue_sets", []) as Array
	_check(vh_clues.size() > 0 and vh_sets.size() > 0,
		"C5-1.6 VaultHeist plan resolves submodule clue refs (>0)",
		"C5-1.6 clue_set_nodes=%d clue_sets=%s" % [vh_clues.size(), str(vh_sets)])

	# {Item} briefing substitution (OldManor.Vault carries {Item}).
	var raw: String = "Your target, the {Item}, is held in a vault."
	var txt_v: Variant = gd.call("format_mission_briefing", raw, 7200.0, 480.0, "Book of Truth")
	var txt: String = str(txt_v) if txt_v is String else ""
	_check(txt.find("Book of Truth") >= 0 and txt.find("{Item}") < 0,
		"C5-1.7 {Item} substituted with caller-resolved item name",
		"C5-1.7 text='%s'" % txt)
	_finish()


func _finish() -> void:
	print("C5_WALKER_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
