extends SceneTree
## Leaf 7.7: lockpick jam NoiseBus tag must resolve to a player SFX cue.
## Emitters use "lockpick_jammed" (swinging_door.gd:1127, hud.gd:6216 ->
## HearingData LockPicking.Jammed). AudioManager._resolve_tag previously
## aliased only the retired spelling "lockpick_jam", so the tag resolved
## to "" and no jam SFX played. Run via tools/godot_locked.sh.

var fails: int = 0
var passed: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var am: Node = root.get_node_or_null("/root/AudioManager")
	_check(am != null, "AudioManager autoload present", "AudioManager autoload missing")
	if am == null:
		print("SFX_LOCKPICK_JAM_SUMMARY fails=%d passed=%d" % [fails, passed])
		quit(1)
		return
	am.set("_shutdown", false)
	am.call("_load_events")
	am.call("_load_real_clips")
	am.call("_load_extra_pins")
	await process_frame
	var jam_key: String = str(am.call("_resolve_tag", "lockpick_jammed"))
	_check(jam_key == "lockpick", "_resolve_tag(lockpick_jammed) -> lockpick (got '%s')" % jam_key,
		"_resolve_tag(lockpick_jammed) -> '%s' (want 'lockpick')" % jam_key)
	var ok_key: String = str(am.call("_resolve_tag", "lockpick"))
	_check(ok_key == "lockpick", "_resolve_tag(lockpick) -> lockpick (got '%s')" % ok_key,
		"_resolve_tag(lockpick) -> '%s' (want 'lockpick')" % ok_key)
	print("SFX_LOCKPICK_JAM_SUMMARY fails=%d passed=%d" % [fails, passed])
	quit(1 if fails > 0 else 0)
