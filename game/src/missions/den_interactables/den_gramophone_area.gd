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
	# #390: no AudioManager node in the tree (unit tests/isolated scenes)
	# still toggles the local playing state so the prompt flips ON/OFF
	# honestly. The autoload identifier alone is not proof of presence --
	# a removed/freed singleton still resolves -- so probe the tree node.
	var am: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am == null or AudioManager == null:
		playing = not playing
		last_sfx_cue = "gramophone_on" if playing else "gramophone_off"
		return
	if AudioManager.has_method("toggle_gramophone"):
		playing = bool(AudioManager.toggle_gramophone())
		last_sfx_cue = "gramophone_on" if playing else "gramophone_off"
	elif AudioManager.has_method("play_ui"):
		AudioManager.play_ui("click")
		last_sfx_cue = "gramophone_on" if not playing else "gramophone_off"
