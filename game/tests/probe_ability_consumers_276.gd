extends SceneTree
## #276: the ability path reads authored GA/GE rows instead of hand-copied
## constants, and the authored carry gate is pinned.
##
## Authored truth in `gameplay/abilities_runtime.json` (from extracted GA_/GE_
## CDO dumps, #440):
##   * GA_Dash_C.blocked = [Condition.Negative, Status.Carrying,
##     Status.AbilitiesDisabled]  -> UE blocks Dash while a prop is carried;
##     this is the citation for H1-1's carried_prop-only gate (#413).
##   * GA_Dash_C.cooldown_ge = GE_Dash_Cooldown_C, which is
##     HasDuration 10.0 s with owned tag Cooldown.Dash.
##
## Run: tools/godot --headless --path game --script res://tests/probe_ability_consumers_276.gd

const THIEF_PATH := "res://src/player/thief_character.gd"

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
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData missing")
	if gd == null:
		print("ABILITY_CONSUMERS_276_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return

	var ga: Dictionary = gd.call("get_ability_record", "GA_Dash_C") as Dictionary
	var tags: Dictionary = ga.get("tags", {}) as Dictionary
	var blocked: Array = tags.get("blocked", []) as Array
	print(
		"ABILITY_CONSUMERS_276 GA_Dash_C blocked=",
		str(blocked),
		" cooldown_ge=",
		str(ga.get("cooldown_ge", "")),
	)
	_check(blocked.has("Status.Carrying"),
		"GA_Dash_C authors the Status.Carrying block (H1-1 citation, #413)",
		"Status.Carrying missing from GA_Dash_C.blocked: %s" % str(blocked))
	var ge_name: String = str(ga.get("cooldown_ge", ""))
	_check(ge_name == "GE_Dash_Cooldown_C", "GA_Dash_C links its authored cooldown effect",
		"cooldown_ge=%s" % ge_name)
	var ge: Dictionary = gd.call("get_effect_record", ge_name) as Dictionary
	var dur: Dictionary = ge.get("duration", {}) as Dictionary
	var authored_cd: float = float(dur.get("value", 0.0))
	_check(str(ge.get("duration_policy", "")) == "HasDuration" and is_equal_approx(authored_cd, 10.0),
		"GE_Dash_Cooldown_C is HasDuration 10.0 s",
		"effect=%s" % JSON.stringify(ge).substr(0, 200))

	# The consumer must return the authored value, and the constant must still
	# exist as the documented fallback.
	var thief_scr: GDScript = load(THIEF_PATH) as GDScript
	_check(thief_scr != null, "thief_character loads", "cannot load " + THIEF_PATH)
	if thief_scr != null:
		var player: CharacterBody3D = thief_scr.new() as CharacterBody3D
		root.add_child(player)
		await process_frame
		var consumed: float = float(player.call("_authored_dash_cooldown"))
		_check(is_equal_approx(consumed, authored_cd) and is_equal_approx(consumed, 10.0),
			"thief consumes the authored Dash cooldown (%.2f s)" % consumed,
			"consumer returned %.3f, authored %.3f" % [consumed, authored_cd])
		_check(is_equal_approx(float(thief_scr.get("DASH_COOLDOWN")), 10.0),
			"DASH_COOLDOWN remains the documented 10.0 fallback")
		player.queue_free()

	# The source must cite the authored gate so the constant can never be
	# "simplified" back to a bare bool.
	var src: String = FileAccess.get_file_as_string(THIEF_PATH)
	_check(src.find("Status.Carrying") >= 0 and src.find("_authored_dash_cooldown()") >= 0,
		"source cites the authored Status.Carrying block and the GE cooldown path",
		"authored citation or cooldown consumer missing from thief_character")

	await process_frame
	print("ABILITY_CONSUMERS_276_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
