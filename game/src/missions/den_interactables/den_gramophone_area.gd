extends Area3D
## Thieves Den gramophone -> AudioManager toggle.
##
## Sprint Wave-3 W2 (audit 03 P2 rewrite): the old fallback branches were
## dishonest -- with no toggle_gramophone, the play_ui("click") branch
## never flipped `playing`, so the prompt stuck on TURN ON and
## last_sfx_cue always inverted. Now: no AudioManager (or no toggle) =>
## interact is a no-op and the prompt stays truthful. The recorded cue is
## the real AudioManager state (toggle_gramophone result).
var playing: bool = false
var last_sfx_cue: String = ""


func get_interact_prompt() -> String:
	var verb: String = UIStrings.st_upper("ST_Interactables", "PromptTurnOn", "Turn On") if not playing else UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off")
	return InputGlyphs.prompt("interact", verb)


func interact(_actor: Node) -> void:
	# Probe the tree node: the autoload identifier alone is not proof of
	# presence (a removed/freed singleton still resolves).
	var am: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am == null or not is_instance_valid(am) or not am.has_method("toggle_gramophone"):
		# Truthful no-op: prompt never lies about a state we did not reach.
		return
	playing = bool(am.call("toggle_gramophone"))
	last_sfx_cue = "gramophone_on" if playing else "gramophone_off"
