extends SceneTree
## #447: an expansion input binding must not occupy an authored action slot in a
## parity-only build.
##
## The port's per-thief signature ability is bound to `ability`, which derives
## from the authored `IA_Ability_OpenThiefsignRadial` (the shipped thiefsign
## radial, unimplemented in the port). Before this, `TAT2_PARITY_ONLY=1` still
## rebound that authored slot because the binding was never registered with
## ParityGovernance.
##
## Run: tools/godot --headless --path game --script res://tests/probe_expansion_binding_447.gd

const Governance := preload("res://src/core/parity_governance.gd")
const InputActions := preload("res://src/core/input_actions.gd")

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
	# Registered, with its authored source named.
	var rec: Dictionary = Governance.expansion_binding("ability")
	_check(not rec.is_empty(), "ability is a registered EXPANSION binding",
		"ability missing from EXPANSION_BINDINGS")
	_check(str(rec.get("authored_action", "")) == "IA_Ability_OpenThiefsignRadial",
		"binding names its authored action (IA_Ability_OpenThiefsignRadial)",
		"authored_action=%s" % str(rec.get("authored_action", "")))
	_check(str(rec.get("reason", "")) != "", "binding records why it is expansion content",
		"no reason recorded")

	# Gate polarity.
	_check(Governance.binding_allowed("ability", true) == false,
		"parity-only refuses the expansion binding")
	_check(Governance.binding_allowed("ability", false) == true,
		"normal build keeps the expansion binding")
	_check(Governance.binding_allowed("interact", true) == true,
		"parity-only still binds authored 1:1 actions (interact)")

	# The consumer consults the gate: with the flag on, the action must be
	# reported as expansion-unbound rather than bound.
	var prev: String = OS.get_environment("TAT2_PARITY_ONLY")
	OS.set_environment("TAT2_PARITY_ONLY", "1")
	var report: Dictionary = InputActions.apply_to_input_map()
	var exp_unbound: Array = report.get("expansion_unbound", []) as Array
	print("EXPANSION_BINDING_447 parity_only unbound=", str(exp_unbound))
	_check(exp_unbound.has("ability"),
		"apply_to_input_map reports 'ability' as expansion-unbound under parity-only",
		"expansion_unbound=%s" % str(exp_unbound))
	OS.set_environment("TAT2_PARITY_ONLY", prev)
	var report2: Dictionary = InputActions.apply_to_input_map()
	_check(not ((report2.get("expansion_unbound", []) as Array).has("ability")),
		"normal build binds it again (gate is not sticky)",
		"ability still unbound with the flag off")

	# Source pin: the guard must live in the binder, not in a test-only path.
	var src: String = FileAccess.get_file_as_string("res://src/core/input_actions.gd")
	_check(src.find("Governance.binding_allowed(id, parity_only)") >= 0,
		"input_actions consults binding_allowed per action",
		"binder does not consult the governance gate")

	await process_frame
	print("EXPANSION_BINDING_447_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
