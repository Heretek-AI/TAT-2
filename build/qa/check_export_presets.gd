extends SceneTree
## Export-preset guard (#34).
##
## Godot's ConfigFile parser does **not** treat a leading `#` as a comment: it
## merges the comment and the next key into one malformed key, so
## `exclude_filter` silently disappears and the QA export ships
## `scenes/review/**` with no error (see AGENTS.md -> "export_presets.cfg must
## not contain `#` comments"). A grep for the literal line cannot see that
## failure, because the text is still present. This checker loads the preset
## the same way Godot does and asserts the *parsed* key exists.
##
## Default: assert game/export_presets.cfg (via res://, because `--path game`)
## parses with preset.0.exclude_filter containing scenes/review/**.
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd"
##
## Self-test (sabotage negative control): copies the real preset to a temp file,
## inserts a leading `#` comment above `exclude_filter`, and asserts the same
## check now FAILS. Exit 0 only when both the real file passes and the sabotage
## is detected.
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd" -- --selftest
##
## Explicit file (for a verifier-held temp copy; exits non-zero on failure):
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd" -- --preset=/tmp/x.cfg

const DEFAULT_PRESET := "res://export_presets.cfg"
const SECTION := "preset.0"
const KEY := "exclude_filter"
const REQUIRED_TOKEN := "scenes/review/**"


func _init() -> void:
	call_deferred("_run")


func _parse_args() -> Dictionary:
	var opts := {"preset": DEFAULT_PRESET, "selftest": false}
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var arg: String = args[i]
		if arg == "--selftest":
			opts["selftest"] = true
		elif arg == "--preset" and i + 1 < args.size():
			i += 1
			opts["preset"] = args[i]
		elif arg.begins_with("--preset="):
			opts["preset"] = arg.substr("--preset=".length())
		else:
			printerr("EXPORT_PRESET_GUARD unknown arg: %s" % arg)
		i += 1
	return opts


## Parse `path` with ConfigFile and return the measurement. `ok` is false when
## the file cannot be loaded, the section/key is missing, or the value does not
## contain the review-scene exclusion.
func _inspect(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	var err: int = cfg.load(path)
	if err != OK:
		return {
			"ok": false,
			"reason": "ConfigFile.load failed err=%d" % err,
			"has_section": false,
			"has_key": false,
			"value": "",
		}
	var has_section: bool = cfg.has_section(SECTION)
	var has_key: bool = cfg.has_section_key(SECTION, KEY)
	var value: String = ""
	if has_key:
		value = String(cfg.get_value(SECTION, KEY, ""))
	var reason := ""
	if not has_section:
		reason = "missing section %s" % SECTION
	elif not has_key:
		reason = "missing parsed key %s (a leading '#' comment merges it away)" % KEY
	elif not value.contains(REQUIRED_TOKEN):
		reason = "%s=%s does not contain %s" % [KEY, value, REQUIRED_TOKEN]
	return {
		"ok": has_section and has_key and value.contains(REQUIRED_TOKEN),
		"reason": reason,
		"has_section": has_section,
		"has_key": has_key,
		"value": value,
	}


func _run_check(preset: String) -> void:
	var result := _inspect(preset)
	if result["ok"]:
		print("EXPORT_PRESET_GUARD PASS preset=%s %s=%s" % [
			preset, KEY, result["value"],
		])
		quit(0)
	else:
		printerr("EXPORT_PRESET_GUARD FAIL preset=%s reason=%s" % [
			preset, result["reason"],
		])
		quit(1)


func _run_selftest(preset: String) -> void:
	var checks := 0
	var fails := 0

	# 1. The real preset must parse with the key present.
	checks += 1
	var real := _inspect(preset)
	if real["ok"]:
		print("EXPORT_PRESET_GUARD SELFTEST real preset PASS (%s)" % real["value"])
	else:
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST real preset FAIL: %s" % real["reason"])

	# 2. A leading '#' above the key must make the same check fail.
	var text := FileAccess.get_file_as_string(preset)
	var key_line := ""
	for line: String in text.split("\n"):
		if line.begins_with(KEY + "="):
			key_line = line
			break
	checks += 1
	if key_line.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot find a '%s=' line in %s" % [KEY, preset])
	else:
		var sabotaged := text.replace(
			key_line,
			"# sabotage: leading hash\n" + key_line
		)
		# Audit F4: an unpredictable name makes a pre-planted symlink useless.
		var tmp_path := OS.get_temp_dir().path_join(
			"tat2_export_presets_sabotage_%d_%d_%d.cfg" % [
				OS.get_process_id(),
				Time.get_ticks_usec(),
				randi(),
			]
		)
		var handle := FileAccess.open(tmp_path, FileAccess.WRITE)
		if handle == null:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST cannot write %s" % tmp_path)
		else:
			handle.store_string(sabotaged)
			handle.close()
			var bad := _inspect(tmp_path)
			# The proof is specifically that the *parsed* key is gone. Godot's
			# parser merges the leading '#' comment into the next key (in this
			# build the keys after it in the section are dropped too), so
			# `has_section_key` is false and this checker must fail.
			if not bad["has_key"]:
				print(
					"EXPORT_PRESET_GUARD SELFTEST sabotage detected: parsed key dropped "
					+ "(has_section=%s) reason=%s" % [bad["has_section"], bad["reason"]]
				)
			else:
				fails += 1
				printerr("EXPORT_PRESET_GUARD SELFTEST sabotage NOT detected (the guard would miss the trap)")
			DirAccess.remove_absolute(tmp_path)

	print("EXPORT_PRESET_GUARD SELFTEST %s checks=%d fails=%d" % [
		"PASS" if fails == 0 else "FAIL", checks, fails,
	])
	quit(0 if fails == 0 else 1)


func _run() -> void:
	var opts := _parse_args()
	if opts["selftest"]:
		_run_selftest(opts["preset"])
	else:
		_run_check(opts["preset"])
