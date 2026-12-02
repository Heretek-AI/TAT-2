extends Area3D
## Thieves Den gramophone -> AudioManager toggle.
var playing: bool = false
var last_sfx_cue: String = ""


func get_interact_prompt() -> String:
	var subject: String = UIStrings.loc("Music").to_upper()
	var verb: String = UIStrings.loc("Turn Off").to_upper() if playing else UIStrings.loc("Turn On").to_upper()
	return InputGlyphs.prompt("interact", verb + " " + subject)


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
