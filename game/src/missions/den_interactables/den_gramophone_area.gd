extends Area3D
## Thieves Den gramophone -> AudioManager toggle. Checked in (issue #4 /
## Phase 17 task 17.1): was a per-load dynamic GDScript source string.
## M9 (#104): `playing` tracks the AudioManager result, not the press, so the
## prompt (TURN ON when silent, TURN OFF when sounding) stays truthful when
## the authored clip is missing and start_gramophone() refuses.
var playing: bool = false


func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Turn Off").to_upper()) if playing else InputGlyphs.prompt("interact", UIStrings.loc("Turn On").to_upper())


func interact(_actor: Node) -> void:
	if AudioManager == null:
		return
	if AudioManager.has_method("toggle_gramophone"):
		playing = bool(AudioManager.toggle_gramophone())
	elif AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
