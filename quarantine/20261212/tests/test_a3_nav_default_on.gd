extends SceneTree
## A3 navmesh default-on (audit_navmesh.md §7, Cycle 4): env matrix for
## nav_runtime.is_enabled().
##
## Spec (audit_navmesh.md §7, line 114): default nav ON when a generated
## `.nav.bin` exists for the map; explicit `TAT2_NAV=off|0|false|no` forces
## off (escape hatch); unknown values fail closed to off; thieves_den skip
## preserved; missing/failed asset stays fail-closed + logged, never blocks.
##
## This suite pins only the resolver half that is decidable without a build:
## absent/empty `TAT2_NAV` -> ON; explicit off spellings -> OFF; garbage ->
## OFF. The ".nav.bin exists" half is pinned by probe_contracts_runtime
## (setup state) + probe_nav_delta (real build).
##
## Run: tools/godot_locked.sh --headless --path game \
##   --script res://tests/test_a3_nav_default_on.gd

const NAV_SCRIPT := "res://src/ai/nav_runtime.gd"

var checks: int = 0
var fails: int = 0
var _nav_env_present: bool = false
var _nav_env: String = ""


func _initialize() -> void:
	await process_frame
	_nav_env_present = OS.has_environment("TAT2_NAV")
	if _nav_env_present:
		_nav_env = OS.get_environment("TAT2_NAV")
	print("--- TAT2_NAV env matrix (audit_navmesh §7) ---")
	var nav_scr: GDScript = load(NAV_SCRIPT) as GDScript
	_check(nav_scr != null, "nav_runtime.gd loads")
	if nav_scr == null:
		_finish()
		return
	var nav: Node = nav_scr.new() as Node
	_check(nav != null, "nav_runtime.gd instantiates")
	if nav == null:
		_finish()
		return

	# Absent => default ON (the spec'd shipped default).
	OS.unset_environment("TAT2_NAV")
	_check(bool(nav.call("is_enabled")), "absent TAT2_NAV resolves ON (default-on)")
	# Empty is the absent-equivalent (no `=` value exported): also ON.
	OS.set_environment("TAT2_NAV", "")
	_check(bool(nav.call("is_enabled")), "empty TAT2_NAV resolves ON (absent-equivalent)")

	# Explicit off spellings => OFF (escape hatch), case/space-insensitive.
	for off_spelling: String in ["off", "0", "false", "no", " OFF ", "False"]:
		OS.set_environment("TAT2_NAV", off_spelling)
		_check(not bool(nav.call("is_enabled")), "TAT2_NAV=%s resolves OFF" % off_spelling.strip_edges())

	# Explicit on spellings => ON.
	for on_spelling: String in ["on", "1", "true", "yes", " ON "]:
		OS.set_environment("TAT2_NAV", on_spelling)
		_check(bool(nav.call("is_enabled")), "TAT2_NAV=%s resolves ON" % on_spelling.strip_edges())

	# Unknown/garbage => fail closed to OFF (spec §7).
	for unknown: String in ["banana", "onn", "2", "patrol", "offf"]:
		OS.set_environment("TAT2_NAV", unknown)
		_check(not bool(nav.call("is_enabled")), "unknown TAT2_NAV=%s fails closed to OFF" % unknown)

	# setup() under the escape hatch still refuses (state disabled).
	OS.set_environment("TAT2_NAV", "off")
	var setup_off: bool = bool(nav.call("setup", "guildhall"))
	_check(not setup_off and str(nav.get("_state")) == "disabled",
		"TAT2_NAV=off: setup() refuses and state=disabled",
		"setup=%s state=%s" % [str(setup_off), str(nav.get("_state"))])

	nav.free()
	_finish()


func _check(cond: bool, msg: String, detail: String = "") -> void:
	checks += 1
	if cond:
		print("  ok: ", msg)
	else:
		fails += 1
		if detail == "":
			print("  FAIL: ", msg)
		else:
			print("  FAIL: ", msg, " :: ", detail)


func _finish() -> void:
	if _nav_env_present:
		OS.set_environment("TAT2_NAV", _nav_env)
	else:
		OS.unset_environment("TAT2_NAV")
	print("A3_NAV_DEFAULT_ON checks=%d fails=%d" % [checks, fails])
	if fails == 0:
		print("A3_NAV_DEFAULT_ON: fails=0")
		quit(0)
	else:
		printerr("A3_NAV_DEFAULT_ON: fails=%d" % fails)
		quit(1)
