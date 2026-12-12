class_name UIStrings
extends RefCounted
## UI-side reader for the authored StringTables.
##
## 54 generated StringTables (1,687 rows) ship under
## `res://data/generated/tables/StringTables/`. Before T05 only `ST_Settings`
## was read, so almost every UI label was a hardcoded English literal (RE-L-14 /
## RE-L-15). This is the single UI-side accessor: it returns the authored English
## row and then routes it through the `Loc` autoload, so the existing locale
## pipeline (source string -> GUID -> translation, English fallback) applies.
##
## Ownership: table *production* belongs to T01-PIPELINE (`tools/parse_tables.py`);
## this file only reads what is already generated and never writes or regenerates
## anything. Callers pass the authored table name and key, plus the literal the
## port used to hardcode as the last-resort fallback.

const TABLE_DIR: String = "res://data/generated/tables/StringTables/"
## Locale translation of an authored source string (English when no locale is
## active or the locale lacks the row). Never returns a GUID (localization.gd).
## #445: PORT COPY routing. Every user-visible literal the shipped StringTables
## do not carry is listed in this tracked expansion table (key -> text +
## optional per-locale translations). `t()` consults it first, so those strings
## become translatable without touching game/src, and a translator can override
## any of them by editing one JSON file.
const PORT_TABLE_PATH: String = "res://data/expansion/st_port.json"

static var _cache: Dictionary = {}
static var _port_by_text: Dictionary = {}
static var _port_loaded: bool = false


## Rows of one table (empty when the table is missing or malformed).
## Steam: StringTables/** 54 files/1687 keys (extracted/json/StringTables/) via generated
## tables/StringTables/ (tools/parse_tables.py)
static func table(table_name: String) -> Dictionary:
	if _cache.has(table_name):
		return _cache[table_name] as Dictionary
	var out: Dictionary = {}
	var path: String = TABLE_DIR + table_name + ".json"
	if FileAccess.file_exists(path):
		var f: FileAccess = FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				var entries_v: Variant = (parsed as Dictionary).get("entries", {})
				if entries_v is Dictionary:
					out = entries_v as Dictionary
	_cache[table_name] = out
	return out


## The authored English row, or `fallback` when the table/key is missing.
## Steam: StringTables/** (extracted/json/StringTables/) via generated tables
static func raw(table_name: String, key: String, fallback: String = "") -> String:
	var rows: Dictionary = table(table_name)
	if rows.has(key):
		return str(rows[key])
	return fallback


## Port-only: EXPANSION st_port.json loader (literals shipped tables lack; legitimate expansion
## only)
static func _port_ensure() -> void:
	if _port_loaded:
		return
	_port_loaded = true
	if not FileAccess.file_exists(PORT_TABLE_PATH):
		return
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(PORT_TABLE_PATH))
	if not (doc is Dictionary):
		return
	var strings_v: Variant = (doc as Dictionary).get("strings", null)
	if not (strings_v is Dictionary):
		return
	for key_v: Variant in (strings_v as Dictionary).keys():
		var entry_v: Variant = (strings_v as Dictionary)[key_v]
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v as Dictionary
		var text: String = str(entry.get("text", ""))
		if text != "" and not _port_by_text.has(text):
			_port_by_text[text] = entry


## Locale-specific override for a routed PORT COPY literal, or "" when the table
## has no translation for the active language.
## Port-only: EXPANSION port-copy translation lookup
static func _port_translation(source: String) -> String:
	_port_ensure()
	var entry_v: Variant = _port_by_text.get(source, null)
	if not (entry_v is Dictionary):
		return ""
	var tr_v: Variant = (entry_v as Dictionary).get("translations", null)
	if not (tr_v is Dictionary):
		return ""
	var lang: String = ""
	var loop0: MainLoop = Engine.get_main_loop()
	if loop0 is SceneTree:
		var loc0: Node = (loop0 as SceneTree).root.get_node_or_null("Loc")
		if loc0 != null and loc0.has_method("current_locale"):
			lang = str(loc0.call("current_locale"))
	if lang == "":
		lang = OS.get_locale()
	return str((tr_v as Dictionary).get(lang, ""))


## True when this literal is tracked as PORT COPY (probe/audit surface).
## Port-only: EXPANSION port-copy predicate
static func is_port_copy(source: String) -> bool:
	_port_ensure()
	return _port_by_text.has(source)


## Steam: StringTables/** (extracted/json/StringTables/) — port-copy branch consults st_port.json
## first (EXPANSION)
static func t(source: String) -> String:
	if source.is_empty():
		return source
	# #445: routed PORT COPY strings resolve through the tracked table first.
	var override: String = _port_translation(source)
	if override != "":
		return override
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return source
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return source
	var loc: Node = tree.root.get_node_or_null("Loc")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", source))
	return source


## Authored row -> locale translation. The one call the UI should use.
## Steam: StringTables/** (extracted/json/StringTables/)
static func st_text(table_name: String, key: String, fallback: String = "") -> String:
	return t(raw(table_name, key, fallback))


## Locres-only source string (no StringTable row shipped, but the English source
## is in `sources.json`): `t("LEVEL UP!")`, `t("Level {CurrentLevel}")`. Use this
## only when a grep of `game/data/generated/tables/StringTables/**` proves the
## row has no table; `st_text` is preferred everywhere else.
## Steam: StringTables/** + Loc routing (extracted/json/StringTables/)
static func loc(source: String) -> String:
	return t(source)


## Authored template -> locale translation with `{name}` placeholder values.
## Extra placeholders left in the string are kept verbatim (never blanked).
## Steam: StringTables/** templates (extracted/json/StringTables/)
static func st_template(
	table_name: String,
	key: String,
	fallback: String,
	values: Dictionary,
) -> String:
	var out: String = st_text(table_name, key, fallback)
	for k: Variant in values.keys():
		out = out.replace("{" + str(k) + "}", str(values[k]))
	return out


## Locres template with `{name}` values (e.g. "Level {CurrentLevel}").
## Steam: StringTables/** templates + Loc (extracted/json/StringTables/)
static func loc_template(source: String, values: Dictionary) -> String:
	var out: String = t(source)
	for k: Variant in values.keys():
		out = out.replace("{" + str(k) + "}", str(values[k]))
	return out


## Runtime coverage counters from the `Loc` autoload (W9-P3 audit).
## Port-only: localisation telemetry glue
static func loc_stats() -> Dictionary:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return {}
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return {}
	var loc_node: Node = tree.root.get_node_or_null("Loc")
	if loc_node != null and loc_node.has_method("t_stats"):
		return loc_node.call("t_stats") as Dictionary
	return {}


## Port-only: localisation telemetry glue
static func reset_loc_stats() -> void:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return
	var loc_node: Node = tree.root.get_node_or_null("Loc")
	if loc_node != null and loc_node.has_method("reset_t_stats"):
		loc_node.call("reset_t_stats")


## Upper-case authored row (the port's menu-style labels).
## Steam: StringTables/** (extracted/json/StringTables/)
static func st_upper(table_name: String, key: String, fallback: String = "") -> String:
	return st_text(table_name, key, fallback).to_upper()


## Number of rows a table contributes (diagnostics / tests).
## Steam: StringTables/** (extracted/json/StringTables/)
static func row_count(table_name: String) -> int:
	return table(table_name).size()


## Drop the parsed-table cache (tests that switch data trees).
## Port-only: table-cache clear glue
static func clear_cache() -> void:
	_cache.clear()
