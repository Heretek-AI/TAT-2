extends SceneTree
## Leaf 3-7 regression: authored clue-read sounds.
## BP_ReadableClueActor_Base CDO (extracted/json/Gameplay/Clues/Readable/BP_ReadableClueActor_Base.json):
##   _localInteractSound = AkAudioEvent'Play_Clues_ReadCluePopUp' (first read, :225-228)
##   _localAlreadyReadInteractSound = AkAudioEvent'Play_Clues_ReadCluePopUp_PreviouslyRead' (re-read, :229-233)
## Both events exist in game/data/generated/audio_events.json.
## Hook: real AudioManager autoload `wwise_event_fired` signal (A5-15 pattern).
## Test-first: fails pre-fix (clue_item never fires either event), passes post-fix.
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_clue_read_sounds.gd

const CLUE_ITEM_SCRIPT := "res://src/interact/clue_item.gd"
const KNOWN_FACT := "DT_ClueFacts_Contracts_02:Clue01"
const FIRST_CUE := "Play_Clues_ReadCluePopUp"
const REREAD_CUE := "Play_Clues_ReadCluePopUp_PreviouslyRead"

var fails: int = 0
var checks: int = 0
var _picked: Array = []


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _on_wwise_event(ev: String) -> void:
	_picked.append(str(ev))


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var clue_script: GDScript = load(CLUE_ITEM_SCRIPT) as GDScript
	_check(clue_script != null, "clue_item.gd loads")
	var src: String = FileAccess.get_file_as_string(CLUE_ITEM_SCRIPT)
	_check(src.contains(FIRST_CUE), "clue_item.gd references authored first-read cue %s" % FIRST_CUE)
	_check(src.contains(REREAD_CUE), "clue_item.gd references authored re-read cue %s" % REREAD_CUE)

	var am: Node = root.get_node_or_null("AudioManager")
	_check(am != null, "AudioManager autoload present")
	if am != null and am.has_signal("wwise_event_fired"):
		am.connect("wwise_event_fired", _on_wwise_event)

	var clue: Area3D = clue_script.new() as Area3D
	clue.name = "ClueSoundItem"
	clue.set("clue_title", "Contract Clue")
	clue.set("fact_ids", [KNOWN_FACT] as Array[String])
	root.add_child(clue)
	await process_frame

	var stub := Node3D.new()
	stub.name = "ClueSoundPlayer"
	root.add_child(stub)

	clue.call("interact", stub)
	_check(bool(clue.get("collected")), "first read collects the clue")
	_check(_picked.has(FIRST_CUE),
		"first read fires authored %s (got %s)" % [FIRST_CUE, str(_picked)])

	var n_before: int = _picked.size()
	clue.call("interact", stub)
	_check(_picked.size() == n_before + 1 and _picked[n_before] == REREAD_CUE,
		"re-read fires authored %s exactly once (got %s)" % [REREAD_CUE, str(_picked)])

	if am != null and am.has_signal("wwise_event_fired") and am.is_connected("wwise_event_fired", _on_wwise_event):
		am.disconnect("wwise_event_fired", _on_wwise_event)

	print("CLUE_SOUNDS_SUMMARY: fails=%d checks=%d" % [fails, checks])
	if fails > 0:
		printerr("CLUE_SOUNDS_RESULT: FAIL")
	else:
		print("CLUE_SOUNDS_RESULT: PASS")
	quit(fails)
