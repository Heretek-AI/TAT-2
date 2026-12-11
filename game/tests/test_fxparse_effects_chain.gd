extends SceneTree
## FX-PARSE regression: dump -> producer -> generated data -> runtime assignment
## -> visible/audible event, for the three closable silent breaks in
## docs/loop/cycle4_correctness/effects_parse_assign.md.
##
## 1. Toast cues (A5-15): ui_toast passes authored Wwise event names
##    (Play_ToastSystem_*) to AudioManager.play_ui, which lowercased them,
##    missed every alias, and fell back to ui_click -- the authored toast
##    sound never played. Fix: play_ui resolves a real event name through
##    the events join (fire_event leg) before the alias fallback.
## 2. Guard attack AkPlayerEvent notify (AnimNotify_AkPlayerEvent on the
##    played club-access montage): the montage's authored weapon swing
##    event (Play_Weapon_Scourge_Swing, payload Event at 0.839447 s in
##    AN_GuardEnforcer_Club_Attack_Light_A_Montage) was never fired --
##    AnimNotifyClock only ever armed CombatHitbox windows. Fix: the
##    clock exposes the authored AkPlayerEvent payloads, and the guard
##    attack tick fires the resolved Event payload at its authored time.
## 3. Pickpocket fairy death (BP_PickpocketFairy_FollowActor CDO:
##    FairyDeathSystem = NS_Pickpocket_Destroyed,
##    PlayFairyDeath = Play_PickpocketingTool_Fairy_Death): _fail() only
##    warned. Fix: _fail records the authored death system request and
##    fires the authored death event through the guarded AudioManager seam.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_fxparse_effects_chain.gd

const AnimNotifyScript: GDScript = preload("res://src/player/anim_notify.gd")
const UIToastScript: GDScript = preload("res://src/ui/ui_toast.gd")
const PickpocketFairyScript: GDScript = preload("res://src/player/pickpocket_fairy.gd")

var fails: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	await _suite_toast_cues()
	_suite_guard_ak_notify()
	_suite_fairy_death()
	print("FXPARSE_SUMMARY: fails=", fails)
	quit(1 if fails > 0 else 0)


var _toast_fired_event: String = ""


## The authored toast cue constants must resolve through play_ui to their
## own event clip, not to the ui_click substitute. Observable seam: the
## A5-15 play_ui branch emits `wwise_event_fired` with the authored event
## name it resolved through the join; the legacy ui_click fallback never
## emits it. (SceneTree scripts reach autoloads via `root`, not self.)
func _suite_toast_cues() -> void:
	var am: Node = root.get_node_or_null("AudioManager")
	if am == null:
		_check(false, "toast suite: AudioManager autoload present", "AudioManager missing")
		return
	await process_frame
	var cue: String = str(UIToastScript.CUE_GENERIC)
	_check(cue == "Play_ToastSystem_Generic_Message_FlyIn", "toast cue constant is the authored event", cue)
	_toast_fired_event = ""
	if am.has_signal("wwise_event_fired"):
		am.connect("wwise_event_fired", func(ev: String) -> void: _toast_fired_event = ev)
	var fired: bool = bool(am.call("play_ui", cue))
	_check(fired, "play_ui accepts the authored toast event name", "play_ui returned false for " + cue)
	_check(
		_toast_fired_event == cue,
		"play_ui plays the authored toast event (not ui_click)",
		"wwise_event_fired=%s want %s" % [_toast_fired_event, cue],
	)


## The played guard club montage authors AnimNotify_AkPlayerEvent with
## payload {"Event": "Play_Weapon_Scourge_Swing"} at 0.839447 s
## (anims_meta.json, AN_GuardEnforcer_Club_Attack_Light_A_Montage).
## The clock must surface that payload with its authored time.
func _suite_guard_ak_notify() -> void:
	var events: Array = []
	if AnimNotifyScript.has_method("ak_events_for"):
		events = AnimNotifyScript.call("ak_events_for", "AN_GuardEnforcer_Club_Attack_Light_A_Montage") as Array
	_check(not events.is_empty(), "guard attack montage carries AkPlayerEvent payloads", "empty")
	var found := false
	var found_time := -1.0
	for e: Variant in events:
		if e is Dictionary and str((e as Dictionary).get("event", "")) == "Play_Weapon_Scourge_Swing":
			found = true
			found_time = float((e as Dictionary).get("time", -1.0))
	_check(found, "ak_events_for surfaces Play_Weapon_Scourge_Swing", str(events))
	_check(
		absf(found_time - 0.839447) < 0.001,
		"AkPlayerEvent time is the authored 0.839447 s",
		"time=%f" % found_time,
	)


## Pickpocket fairy death: _fail() must record the authored death system
## (NS_Pickpocket_Destroyed, BP CDO FairyDeathSystem) instead of only
## warning. Observable seam: the fairy records `last_death_system`.
func _suite_fairy_death() -> void:
	var fairy: Node3D = PickpocketFairyScript.new() as Node3D
	get_root().add_child(fairy)
	fairy.call("_fail", "lifetime")
	var death_system: String = str(fairy.get("last_death_system"))
	_check(
		death_system == "NS_Pickpocket_Destroyed",
		"fairy _fail records authored NS_Pickpocket_Destroyed",
		"last_death_system=%s" % death_system,
	)
	fairy.queue_free()
