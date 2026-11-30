extends SceneTree
## Export-preset guard (BETA-04 + BETA-12 hardened).
##
## Godot's ConfigFile parser does **not** treat a leading `#` as a comment: it
## merges the comment and the next key into one malformed key, so
## `exclude_filter` silently disappears and the QA export ships
## `scenes/review/**` with no error (see AGENTS.md -> "export_presets.cfg must
## not contain `#` comments"). A grep for the literal line cannot see that
## failure, because the text is still present. This checker loads the preset
## the same way Godot does and asserts the *parsed* key exists.
##
## BETA-04: the old `value.contains(REQUIRED_TOKEN)` accepted narrower globs
## such as `scenes/review/**/*.gd` (which leaves review .tscn files and
## top-level .gd files exported). The guard now parses Godot's
## comma-separated filter syntax and requires an exact `scenes/review/**`
## token. `!` is an ordinary literal in Godot 4.7.2's exclude-only pass, so a
## value of `scenes/review/**,!scenes/review/keep.tscn` still excludes the
## whole review tree and passes (the exact token is present).
##
## BETA-12: the old guard hard-coded `preset.0` and passed
## safe-`preset.0`/empty-`preset.1` while failing the reverse control. The guard
## now enumerates every `preset.<N>` section and fails when any configured
## preset lacks the exact token.
##
## Default: assert game/export_presets.cfg (via res://, because `--path game`)
## parses with every preset.N.exclude_filter carrying the exact token.
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd"
##
## Self-test (sabotage + multi-preset negative controls). Exit 0 only when the
## real file passes and every sabotage is detected.
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd" -- --selftest
##
## Explicit file (for a verifier-held temp copy; exits non-zero on failure):
##
##   tools/godot --headless --path game \
##     --script "$PWD/build/qa/check_export_presets.gd" -- --preset=/tmp/x.cfg

const DEFAULT_PRESET := "res://export_presets.cfg"
const KEY := "exclude_filter"
const REQUIRED_TOKEN := "scenes/review/**"
const PRESET_PREFIX := "preset."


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


func _is_preset_section(name: String) -> bool:
	if not name.begins_with(PRESET_PREFIX):
		return false
	var tail: String = name.substr(PRESET_PREFIX.length())
	if tail.is_empty():
		return false
	for c: String in tail.split(""):
		if c < "0" or c > "9":
			return false
	return true


func _preset_index(name: String) -> int:
	return int(name.substr(PRESET_PREFIX.length()))


func _preset_sections(cfg: ConfigFile) -> Array:
	var out: Array = []
	for section: String in cfg.get_sections():
		if _is_preset_section(section):
			out.append(section)
	out.sort_custom(func(a: String, b: String) -> bool: return _preset_index(a) < _preset_index(b))
	return out


## True only when the comma-separated filter list contains the exact token.
## Godot splits exclude_filter on "," and wildcard-matches each pattern with
## only `*` and `?` special; `!` is literal. A narrower glob such as
## `scenes/review/**/*.gd` never equals the required token and is rejected.
func _has_exact_token(value: String) -> bool:
	for part: String in value.split(","):
		if part.strip_edges() == REQUIRED_TOKEN:
			return true
	return false


## Parse `path` with ConfigFile and validate every preset.<N> section.
## `ok` is false when the file cannot be loaded, when no preset section
## exists, or when any preset's parsed key is missing or lacks the exact token.
func _inspect_all(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	var err: int = cfg.load(path)
	if err != OK:
		return {
			"ok": false,
			"reason": "ConfigFile.load failed err=%d" % err,
			"presets": [],
			"values": {},
		}
	var sections: Array = _preset_sections(cfg)
	if sections.is_empty():
		return {
			"ok": false,
			"reason": "no preset.<N> section found",
			"presets": [],
			"values": {},
		}
	var values := {}
	for section: String in sections:
		if not cfg.has_section_key(section, KEY):
			return {
				"ok": false,
				"reason":
				"%s: missing parsed key %s (a leading '#' comment merges it away)" % [section, KEY],
				"presets": sections,
				"values": values,
			}
		var value: String = String(cfg.get_value(section, KEY, ""))
		values[section] = value
		if not _has_exact_token(value):
			return {
				"ok": false,
				"reason": "%s: %s=%s lacks exact token %s" % [section, KEY, value, REQUIRED_TOKEN],
				"presets": sections,
				"values": values,
			}
	return {
		"ok": true,
		"reason": "",
		"presets": sections,
		"values": values,
	}


func _run_check(preset: String) -> void:
	if OS.get_environment("TAT2_NIAGARA_DEV") == "1":
		printerr("EXPORT_PRESET_GUARD FAIL preset=%s reason=TAT2_NIAGARA_DEV=1" % preset)
		quit(1)
		return
	var result := _inspect_all(preset)
	if result["ok"]:
		var parts: Array = []
		for section: String in result["presets"]:
			parts.append(
				"%s=%s" % [section, String((result["values"] as Dictionary).get(section, ""))]
			)
		print(
			"EXPORT_PRESET_GUARD PASS preset=%s %s" % [preset, " ".join(PackedStringArray(parts))]
		)
		quit(0)
	else:
		printerr("EXPORT_PRESET_GUARD FAIL preset=%s reason=%s" % [preset, result["reason"]])
		quit(1)


func _write_temp(content: String) -> String:
	var tmp_path: String = (
		OS
		. get_temp_dir()
		. path_join(
			(
				"tat2_export_presets_%d_%d_%d.cfg"
				% [
					OS.get_process_id(),
					Time.get_ticks_usec(),
					randi(),
				]
			)
		)
	)
	var handle := FileAccess.open(tmp_path, FileAccess.WRITE)
	if handle == null:
		return ""
	handle.store_string(content)
	handle.close()
	return tmp_path


func _run_selftest(preset: String) -> void:
	var checks := 0
	var fails := 0

	# 1. The real preset must parse with the exact token in every preset.
	checks += 1
	var real := _inspect_all(preset)
	if real["ok"]:
		print(
			(
				"EXPORT_PRESET_GUARD SELFTEST real preset PASS (%s)"
				% str((real["values"] as Dictionary).values())
			)
		)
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
		var sabotaged := text.replace(key_line, "# sabotage: leading hash\n" + key_line)
		var tmp_path := _write_temp(sabotaged)
		if tmp_path.is_empty():
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST cannot write sabotage temp file")
		else:
			var bad := _inspect_all(tmp_path)
			if not bool(bad["ok"]):
				print("EXPORT_PRESET_GUARD SELFTEST sabotage detected: %s" % bad["reason"])
			else:
				fails += 1
				printerr(
					"EXPORT_PRESET_GUARD SELFTEST sabotage NOT detected (the guard would miss the trap)"
				)
			DirAccess.remove_absolute(tmp_path)

	# 3. Narrower glob in preset.0 must fail (BETA-04).
	checks += 1
	var narrow_cfg := '[preset.0]\nexclude_filter="scenes/review/**/*.gd"\n'
	var narrow_path := _write_temp(narrow_cfg)
	if narrow_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write narrow fixture")
	else:
		var narrow := _inspect_all(narrow_path)
		if not bool(narrow["ok"]):
			print("EXPORT_PRESET_GUARD SELFTEST narrow-glob rejected: %s" % narrow["reason"])
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST narrow-glob wrongly PASS")
		DirAccess.remove_absolute(narrow_path)

	# 4. Empty filter in preset.0 must fail.
	checks += 1
	var empty_path := _write_temp('[preset.0]\nexclude_filter=""\n')
	if empty_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write empty fixture")
	else:
		var empty := _inspect_all(empty_path)
		if not bool(empty["ok"]):
			print("EXPORT_PRESET_GUARD SELFTEST empty rejected: %s" % empty["reason"])
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST empty wrongly PASS")
		DirAccess.remove_absolute(empty_path)

	# 5. Safe preset.0 + empty preset.1 must fail (BETA-12).
	checks += 1
	var s0e1 := '[preset.0]\nexclude_filter="scenes/review/**"\n[preset.1]\nexclude_filter=""\n'
	var s0e1_path := _write_temp(s0e1)
	if s0e1_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write safe-0/empty-1 fixture")
	else:
		var r := _inspect_all(s0e1_path)
		if not bool(r["ok"]):
			print("EXPORT_PRESET_GUARD SELFTEST safe-0/empty-1 rejected: %s" % r["reason"])
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST safe-0/empty-1 wrongly PASS (BETA-12)")
		DirAccess.remove_absolute(s0e1_path)

	# 6. Empty preset.0 + safe preset.1 must fail (scope is every preset).
	checks += 1
	var e0s1 := '[preset.0]\nexclude_filter=""\n[preset.1]\nexclude_filter="scenes/review/**"\n'
	var e0s1_path := _write_temp(e0s1)
	if e0s1_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write empty-0/safe-1 fixture")
	else:
		var r2 := _inspect_all(e0s1_path)
		if not bool(r2["ok"]):
			print("EXPORT_PRESET_GUARD SELFTEST empty-0/safe-1 rejected: %s" % r2["reason"])
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST empty-0/safe-1 wrongly PASS")
		DirAccess.remove_absolute(e0s1_path)

	# 7. Narrow glob in an additional preset must fail regardless of index.
	checks += 1
	var n0 := '[preset.0]\nexclude_filter="scenes/review/**"\n'
	var n1 := '[preset.1]\nexclude_filter="scenes/review/**/*.gd"\n'
	var s0n1 := n0 + n1
	var s0n1_path := _write_temp(s0n1)
	if s0n1_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write safe-0/narrow-1 fixture")
	else:
		var r3 := _inspect_all(s0n1_path)
		if not bool(r3["ok"]):
			print("EXPORT_PRESET_GUARD SELFTEST safe-0/narrow-1 rejected: %s" % r3["reason"])
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST safe-0/narrow-1 wrongly PASS")
		DirAccess.remove_absolute(s0n1_path)

	# 8. Missing key in an additional preset must fail; out-of-order and
	# noncontiguous preset indices are still enumerated (preset.2 + preset.0).
	checks += 1
	var miss_cfg := '[preset.2]\nexclude_filter="scenes/review/**"\n[preset.0]\nname="Linux"\n'
	var miss_path := _write_temp(miss_cfg)
	if miss_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write missing-key fixture")
	else:
		var r4 := _inspect_all(miss_path)
		if not bool(r4["ok"]):
			print(
				"EXPORT_PRESET_GUARD SELFTEST missing-key/out-of-order rejected: %s" % r4["reason"]
			)
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST missing-key wrongly PASS")
		DirAccess.remove_absolute(miss_path)

	# 9. All-safe multi-preset with exact token plus literal '!' still passes:
	# Godot 4.7.2 has no '!' re-inclusion (exclude-only pass), so the exact
	# token remains effective and the guard must not reject the literal.
	checks += 1
	var s0 := '[preset.0]\nexclude_filter="scenes/review/**,!scenes/review/keep.tscn"\n'
	var s1 := '[preset.1]\nexclude_filter="scenes/review/**"\n'
	var bang_cfg := s0 + s1
	var bang_path := _write_temp(bang_cfg)
	if bang_path.is_empty():
		fails += 1
		printerr("EXPORT_PRESET_GUARD SELFTEST cannot write literal-bang fixture")
	else:
		var r5 := _inspect_all(bang_path)
		if bool(r5["ok"]):
			print(
				"EXPORT_PRESET_GUARD SELFTEST literal-bang PASS (exclude-only, exact token present)"
			)
		else:
			fails += 1
			printerr("EXPORT_PRESET_GUARD SELFTEST literal-bang wrongly FAIL: %s" % r5["reason"])
		DirAccess.remove_absolute(bang_path)

	print(
		(
			"EXPORT_PRESET_GUARD SELFTEST %s checks=%d fails=%d"
			% [
				"PASS" if fails == 0 else "FAIL",
				checks,
				fails,
			]
		)
	)
	quit(0 if fails == 0 else 1)


func _run() -> void:
	var opts := _parse_args()
	if opts["selftest"]:
		_run_selftest(opts["preset"])
	else:
		_run_check(opts["preset"])
