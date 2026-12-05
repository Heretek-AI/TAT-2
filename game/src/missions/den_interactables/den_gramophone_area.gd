extends Area3D
## Thieves Den gramophone -> AudioManager toggle.
var playing: bool = false
var last_sfx_cue: String = ""


func get_interact_prompt() -> String:
	# H-M23 (#338): the authored prompt is the bare PromptTurnOn/PromptTurnOff
	# row ("TURN ON" / "TURN OFF", KF09). The port-invented " MUSIC" suffix is
	# dropped; Steam shows no object noun on the gramophone prompt.
	var verb: String = UIStrings.st_upper("ST_Interactables", "PromptTurnOn", "Turn On") if not playing else UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off")
	return InputGlyphs.prompt("interact", verb)


func interact(_actor: Node) -> void:
	if AudioManager == null:
		last_sfx_cue = "gramophone_on" if not playing else "gramophone_off"
		return
	if AudioManager.has_method("toggle_gramophone"):
		playing = bool(AudioManager.toggle_gramophone())
		last_sfx_cue = "gramophone_on" if playing else "gramophone_off"
	elif AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
		last_sfx_cue = "gramophone_on" if not playing else "gramophone_off"
