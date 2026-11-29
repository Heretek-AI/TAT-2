extends Area3D
## Thieves Den gramophone -> AudioManager toggle. Checked in (issue #4 /
## Phase 17 task 17.1): was a per-load dynamic GDScript source string.
var playing: bool = false


func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Turn Off").to_upper()) if playing else InputGlyphs.prompt("interact", UIStrings.loc("Turn On").to_upper())


func interact(_actor: Node) -> void:
	playing = not playing
	if AudioManager == null:
		return
	if AudioManager.has_method("toggle_gramophone"):
		AudioManager.toggle_gramophone()
	elif AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
