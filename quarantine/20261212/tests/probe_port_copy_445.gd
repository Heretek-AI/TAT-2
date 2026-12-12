extends SceneTree
## #445: PORT COPY strings are routed through a tracked translation table.
##
## `tools/build_port_copy_table.py` extracts every `## PORT COPY (no authored
## row)` call site into game/data/expansion/st_port.json (tracked expansion data
## with stable keys, text and a per-locale `translations` slot).
## `UIStrings.t()` consults that table first, so those strings are translatable
## without editing game/src.
##
## Run: tools/godot --headless --path game --script res://tests/probe_port_copy_445.gd

const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const TABLE := "res://data/expansion/st_port.json"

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
	call_deferred("_run")


func _run() -> void:
	await process_frame
	_check(FileAccess.file_exists(TABLE), "tracked PORT COPY table exists", "missing " + TABLE)
	var doc: Variant = null
	if FileAccess.file_exists(TABLE):
		doc = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	_check(doc is Dictionary, "table parses", "unparseable table")
	if not (doc is Dictionary):
		print("PORT_COPY_445_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var d: Dictionary = doc as Dictionary
	_check(str(d.get("schema", "")) == "tat2.st_port/1", "schema is tat2.st_port/1",
		"schema=%s" % str(d.get("schema", "")))
	var strings: Dictionary = d.get("strings", {}) as Dictionary
	print("PORT_COPY_445 keys=%d sites=%d" % [int(d.get("count", -1)), int(d.get("sites", -1))])
	_check(strings.size() == int(d.get("count", -2)) and strings.size() > 0,
		"table key count matches its census", "strings=%d count=%d" % [
			strings.size(),
			int(d.get("count", -2)),
		])

	# Every row must carry text, a translation slot and at least one site.
	var bad: Array = []
	var with_site: int = 0
	for key: Variant in strings.keys():
		var entry: Dictionary = strings[key] as Dictionary
		if str(entry.get("text", "")) == "":
			bad.append(str(key) + ":no-text")
		if not (entry.get("translations", null) is Dictionary):
			bad.append(str(key) + ":no-translations")
		if (entry.get("sites", []) as Array).size() > 0:
			with_site += 1
	_check(bad.is_empty(), "every row has text + a translations slot (bad=%s)" % str(bad.slice(0, 5)),
		"incomplete rows: %s" % str(bad.slice(0, 8)))
	_check(with_site == strings.size(), "every row names at least one call site",
		"rows with sites=%d of %d" % [with_site, strings.size()])

	# Routing: a known PORT COPY literal is tracked, an authored string is not.
	var known: String = ""
	for key2: Variant in strings.keys():
		known = str((strings[key2] as Dictionary).get("text", ""))
		if known != "":
			break
	_check(known != "" and UIStringsScript.is_port_copy(known),
		"UIStrings recognises a tracked PORT COPY literal (%s)" % known,
		"is_port_copy('%s') false" % known)
	_check(not UIStringsScript.is_port_copy("Constables' Guildhall"),
		"authored strings are NOT treated as PORT COPY")
	# t() must still return readable English while no translation exists.
	var rendered: String = UIStringsScript.t(known)
	_check(rendered == known, "untranslated PORT COPY renders its authored table text",
		"t('%s') = '%s'" % [known, rendered])

	await process_frame
	print("PORT_COPY_445_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
