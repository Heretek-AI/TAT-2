extends SceneTree
## C7 (audit3_ai_perception): perception routing pins.
##  - pawn routing: Security/Enforcer pawns declare AIC_Bouncer (25/30 m);
##    roster buckets for those classes must resolve PROFILE_BOUNCER.
##  - Layer-32 hedge occlusion: QueryOnly/HidingSpot bodies live on layer 32;
##    guard/civilian sight + light probe masks must include bit 32.
##  - ShareKnowledge: authored Alert.ShareKnowledge row (15 m) must have a
##    consumer OR the invented 14/12 m shout radii must be deleted/labelled.
##  - hearing census: 54 authored rows; bottle resolves ProjectileImpact(.Heavy)
##    15 m (regression pin -- already correct in tree).
##  - ladder 15/45/100: invented thresholds must be labelled PORT_DECISION
##    in code (no UE source) or deleted.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_cycle4_c7_perception.gd

var fails: int = 0
var checks: int = 0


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
	await process_frame
	# --- Leg 1: pawn routing Bouncer 25 m ------------------------------------
	var roster_script: GDScript = load("res://src/ai/guard_roster.gd") as GDScript
	_check(roster_script != null, "C7-1 GuardRoster loads", "C7-1 GuardRoster load failed")
	if roster_script != null:
		for cls: String in ["/Game/Character/Guards/BP_GuardSecurity_Club.BP_GuardSecurity_Club_C",
				"/Game/Character/Guards/BP_GuardEnforcer_Club.BP_GuardEnforcer_Club_C",
				"/Game/Character/Guards/BP_GuardSecurity_KeyHolder.BP_GuardSecurity_KeyHolder_C"]:
			var row: Dictionary = roster_script.call("roster_for", cls) as Dictionary
			var prof: String = str(row.get("profile", ""))
			_check(prof == "bouncer",
				"C7-1 %s routes to Bouncer profile (25/30 m)" % cls.get_basename(),
				"C7-1 %s profile='%s' (want bouncer; pawn declares AIC_Bouncer)" % [cls, prof])
	# Sight row itself: bouncer fresh = 25/30.
	var sight_src: String = FileAccess.get_file_as_string("res://src/ai/sight_model.gd")
	_check(sight_src.contains("\"sight_radius_m\": 25.0") and sight_src.contains("\"lose_sight_radius_m\": 30.0"),
		"C7-1b Bouncer sight row is 25/30 m in sight_model",
		"C7-1b Bouncer 25/30 row missing in sight_model.gd")
	# --- Leg 2: Layer-32 hedge occlusion --------------------------------------
	var guard_src: String = FileAccess.get_file_as_string("res://src/ai/guard_ai.gd")
	_check(guard_src.contains("32") and (guard_src.contains("1 | 2 | 4 | 32") or guard_src.contains("QUERY_ONLY")),
		"C7-2 guard sight mask includes layer 32 (HidingSpot hedges occlude)",
		"C7-2 guard sight masks exclude layer 32 (hedges see-through)")
	var civ_src: String = FileAccess.get_file_as_string("res://src/ai/civilian_npc.gd")
	_check(civ_src.contains("32") and (civ_src.contains("| 32") or civ_src.contains("QUERY_ONLY")),
		"C7-2b civilian sight mask includes layer 32",
		"C7-2b civilian sight mask excludes layer 32")
	var light_src: String = FileAccess.get_file_as_string("res://src/stealth/light_probe.gd")
	_check(light_src.contains("32") and (light_src.contains("| 32") or light_src.contains("QUERY_ONLY")),
		"C7-2c light probe mask includes layer 32",
		"C7-2c light probe mask excludes layer 32")
	# --- Leg 3: ShareKnowledge -------------------------------------------------
	# Authored row exists in generated hearing.json (15 m Heavy).
	var hd: Dictionary = _load_json("res://data/generated/gameplay/hearing.json")
	var share_row: Dictionary = _stim_row(hd, "AI.Stim.Hearing.Alert.ShareKnowledge")
	_check(not share_row.is_empty() and is_equal_approx(float(share_row.get("max_range_cm", 0.0)) / 100.0, 15.0),
		"C7-3 authored ShareKnowledge row is 15 m (generated)",
		"C7-3 ShareKnowledge row missing/wrong: %s" % str(share_row))
	# Consumer side: either a knowledge-share emitter exists, or the invented
	# radii are gone/labelled. A bare _emit_shout(14.0/12.0) with no
	# PORT_DECISION label next to it fails.
	var shout_lines: Array[String] = []
	for ln: String in guard_src.split("\n"):
		if ln.contains("_emit_shout(") and not ln.contains("func "):
			shout_lines.append(ln.strip_edges())
	var has_knowledge: bool = guard_src.contains("ShareKnowledge") and guard_src.contains("share_knowledge")
	var radii_labelled: bool = guard_src.contains("PORT_DECISION") and guard_src.contains("14.0")
	_check(has_knowledge or radii_labelled or shout_lines.is_empty(),
		"C7-3 ShareKnowledge bound or invented shout radii labelled/deleted (shouts=%s)" % str(shout_lines),
		"C7-3 invented 14/12 m shout radii present unlabelled, no ShareKnowledge consumer: %s" % str(shout_lines))
	# --- Leg 4: hearing census + bottle regression pin -------------------------
	var stims: Array = hd.get("stimuli", []) as Array
	_check(stims.size() == 54, "C7-4 hearing census is 54 authored rows (got %d)" % stims.size(),
		"C7-4 census=%d (want 54)" % stims.size())
	var pi: Dictionary = _stim_row(hd, "AI.Stim.Hearing.ProjectileImpact")
	var pih: Dictionary = _stim_row(hd, "AI.Stim.Hearing.ProjectileImpact.Heavy")
	_check(is_equal_approx(float(pi.get("max_range_cm", 0.0)) / 100.0, 15.0)
			and is_equal_approx(float(pih.get("max_range_cm", 0.0)) / 100.0, 15.0),
		"C7-4b ProjectileImpact(.Heavy) authored 15 m (generated)",
		"C7-4b ProjectileImpact rows wrong: %s / %s" % [str(pi), str(pih)])
	var hear_src: String = FileAccess.get_file_as_string("res://src/ai/hearing_data.gd")
	_check(hear_src.contains("\"bottle\"") and hear_src.contains("ProjectileImpact"),
		"C7-4c bottle tag resolves ProjectileImpact (15 m regression pin)",
		"C7-4c bottle->ProjectileImpact mapping missing in hearing_data.gd")
	_check(hear_src.find("\"bottle\"") >= 0 and hear_src.substr(hear_src.find("\"bottle\"")).contains("ProjectileImpact"),
		"C7-4d bottle mapping names ProjectileImpact after the bottle key",
		"C7-4d bottle mapping still points elsewhere (ImpactGeo 10 m mis-map)")
	# --- Leg 5: ladder 15/45/100 labelled or deleted ---------------------------
	var ladder_ok: bool = guard_src.contains("DETECTION_SUSPICIOUS_AT")
	var ladder_labelled: bool = guard_src.contains("PORT_DECISION") and guard_src.contains("15/45/100")
	_check((not ladder_ok) or ladder_labelled,
		"C7-5 detection ladder deleted or labelled PORT_DECISION (no UE source)",
		"C7-5 15/45/100 ladder present without PORT_DECISION label")
	_finish()


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed as Dictionary if parsed is Dictionary else {}


func _stim_row(doc: Dictionary, tag: String) -> Dictionary:
	var stims_v: Variant = doc.get("stimuli", [])
	if stims_v is Array:
		for row_v: Variant in (stims_v as Array):
			if row_v is Dictionary and str((row_v as Dictionary).get("tag", "")) == tag:
				return row_v as Dictionary
	if stims_v is Dictionary:
		var by_tag: Dictionary = stims_v as Dictionary
		if by_tag.get(tag) is Dictionary:
			return by_tag[tag] as Dictionary
	return {}


func _finish() -> void:
	print("C7_PERCEPTION_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
