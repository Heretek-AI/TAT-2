extends SceneTree
## #276 ability-gap probe (Lane D, Sprint Wave-3). Enumeration + reconciliation
## of the 4 historically "invented" port tools; NO new implementations.
##
## Sources of truth, in order:
##   * extracted: extracted/json/Gameplay/Abilities/AbilitySet_Player_Tools.json
##     (GA_* classes bound to input) and
##     extracted/json/Gameplay/Tools/Metadata/DT_GearMetadata.json (gear rows);
##   * generated: game/data/generated/gameplay/player_tools.json (+ its
##     `sources` provenance cites into extracted/);
##   * runtime: thief_character.gd equip whitelist + get_tool_slots(), and
##     the disguise/glamour state surface (wardrobe_ui.gd signature mapping).
##
## Disposition of the 4 invented tools (issue #276 RE3 measured list):
##   * smoke_bomb  — authored: DT_GearMetadata SmokeBomb row(s) +
##     BP_SmokeBomb_Bomb_Tool (player_tools.sources.smoke). PORT_DECISION cite.
##   * slithersap  — authored: DT_GearMetadata Slithersap row(s) +
##     BP_MagicSlime_Tool MaxAmmo 4 (sources.slithersap). PORT_DECISION cite.
##   * insult_fairy (port id "fairy") — authored: DT_GearMetadata Fairy/
##     Insult rows. PORT_DECISION cite.
##   * glamour — authored: DT_GearMetadata Glamour row(s); runtime surface is
##     the disguise state (thief disguise_active) + wardrobe signature tools
##     (wardrobe_ui.gd chameleon list, tool_preview.gd glamour mesh).
##     PORT_DECISION cite. (H1-3 shared-state question stays PARTIAL, not
##     re-litigated here.)
## None of the four is forbidden by extracted truth, so none is removed.
## The 58-missing enumeration stays open on #276 (Refs, never Closes here).
##
## Run: tools/godot --headless --path game --script res://tests/probe_abilities_gap.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		printerr("ABILITIES_GAP TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _run() -> void:
	await process_frame
	var extracted_root: String = ProjectSettings.globalize_path("res://").path_join("../extracted/json")
	var set_path: String = extracted_root.path_join("Gameplay/Abilities/AbilitySet_Player_Tools.json")
	var gear_path: String = extracted_root.path_join("Gameplay/Tools/Metadata/DT_GearMetadata.json")
	_check(
		FileAccess.file_exists(set_path),
		"extracted AbilitySet_Player_Tools.json present",
		"missing " + set_path,
	)
	_check(
		FileAccess.file_exists(gear_path),
		"extracted DT_GearMetadata.json present",
		"missing " + gear_path,
	)

	# --- extracted GA enumeration ------------------------------------------
	var ga_classes: Array = []
	var set_doc: Variant = _read_json(set_path)
	if set_doc is Array and not (set_doc as Array).is_empty():
		var abilities: Array = (((set_doc as Array)[0] as Dictionary).get("Properties", {}) as Dictionary).get("Abilities", []) as Array
		for a_v: Variant in abilities:
			if a_v is Dictionary:
				var ac: Dictionary = (a_v as Dictionary).get("AbilityClass", {}) as Dictionary
				var oname: String = str(ac.get("ObjectName", ""))
				if oname != "":
					ga_classes.append(oname)
	print("ABILITIES_GAP extracted AbilitySet_Player_Tools GA entries=%d" % ga_classes.size())
	_check(ga_classes.size() > 0, "extracted Player_Tools set enumerates GA classes (%d)" % ga_classes.size(),
		"extracted Player_Tools GA enumeration empty")

	# --- extracted gear-row enumeration ------------------------------------
	var gear_text: String = FileAccess.get_file_as_string(gear_path) if FileAccess.file_exists(gear_path) else ""
	var gear_doc: Variant = _read_json(gear_path)
	var row_names: Array = []
	if gear_doc is Array and not (gear_doc as Array).is_empty():
		var rows_v: Variant = ((gear_doc as Array)[0] as Dictionary).get("Rows", null)
		if rows_v is Dictionary:
			for k: Variant in (rows_v as Dictionary).keys():
				row_names.append(str(k))
	print("ABILITIES_GAP DT_GearMetadata rows=%d raw_chars=%d" % [row_names.size(), gear_text.length()])
	_check(row_names.size() > 0 or gear_text.length() > 0, "DT_GearMetadata enumerates gear rows",
		"DT_GearMetadata enumeration empty")
	for needle: String in ["SmokeBomb", "Slithersap", "Glamour", "Fairy"]:
		var in_rows: bool = false
		for rn_v: Variant in row_names:
			if str(rn_v).to_lower().find(needle.to_lower()) >= 0:
				in_rows = true
		var in_text: bool = gear_text.to_lower().find(needle.to_lower()) >= 0
		_check(in_rows or in_text, "authored gear row for %s (rows=%s text=%s)" % [needle, str(in_rows), str(in_text)],
			"no authored gear row found for " + needle)

	# --- generated player_tools enumeration --------------------------------
	var pt: Variant = _read_json("res://data/generated/gameplay/player_tools.json")
	_check(pt is Dictionary, "generated player_tools.json parses", "player_tools.json missing")
	var gen_keys: Array = []
	var gen_sources: Dictionary = {}
	if pt is Dictionary:
		gen_sources = (pt as Dictionary).get("sources", {}) as Dictionary
		for k: Variant in (pt as Dictionary).keys():
			if str(k) != "sources":
				gen_keys.append(str(k))
	print("ABILITIES_GAP generated player_tools keys=%s" % str(gen_keys))
	_check(gen_keys.has("zipwire") and gen_keys.has("smoke_bomb") and gen_keys.has("slithersap_charges"),
		"generated subset carries zipwire/smoke_bomb/slithersap_charges",
		"generated keys=%s" % str(gen_keys))
	_check(str(gen_sources.get("smoke", "")).find("BP_SmokeBomb_Bomb_Tool") >= 0,
		"generated smoke provenance cites BP_SmokeBomb_Bomb_Tool",
		"smoke source cite=%s" % str(gen_sources.get("smoke", "")))
	_check(str(gen_sources.get("slithersap", "")).find("BP_MagicSlime_Tool") >= 0,
		"generated slithersap provenance cites BP_MagicSlime_Tool",
		"slithersap source cite=%s" % str(gen_sources.get("slithersap", "")))

	# --- runtime registry enumeration --------------------------------------
	var thief_src: String = FileAccess.get_file_as_string("res://src/player/thief_character.gd")
	var whitelist_ok: bool = thief_src.find('"smoke_bomb"') >= 0 and thief_src.find('"slithersap"') >= 0 \
		and thief_src.find('"fairy"') >= 0 and thief_src.find("disguise_active") >= 0
	_check(whitelist_ok, "runtime equip registry carries smoke_bomb/slithersap/fairy + disguise_active (glamour surface)",
		"runtime registry scan failed")
	var wardrobe_src: String = FileAccess.get_file_as_string("res://src/ui/wardrobe_ui.gd")
	_check(wardrobe_src.find('"glamour"') >= 0,
		"wardrobe signature mapping binds glamour (chameleon tools)",
		"wardrobe_ui.gd glamour binding missing")

	# --- reconciliation verdict --------------------------------------------
	print("ABILITIES_GAP invented4=smoke_bomb,slithersap,glamour,insult_fairy(fairy) all bound to authored DT_GearMetadata rows; none removed")
	print("ABILITIES_GAP missing authored abilities remain open on #276 (Refs; this wave implements none)")
	print("ABILITIES_GAP_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
