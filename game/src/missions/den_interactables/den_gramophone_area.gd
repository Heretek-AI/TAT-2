extends Area3D

## Thieves Den gramophone -> AudioManager toggle.
##
## Sprint Wave-3 W2 (audit 03 P2 rewrite): the old fallback branches were
## dishonest -- with no toggle_gramophone, the play_ui("click") branch
## never flipped `playing`, so the prompt stuck on TURN ON and
## last_sfx_cue always inverted. Now: no AudioManager (or no toggle) =>
## interact is a no-op and the prompt stays truthful. The recorded cue is
## the real AudioManager state (toggle_gramophone result).
## 03-13/F-01: AudioManager auto-offs at authored 30.0 s with no callback,
## so `playing` is re-synced from is_gramophone_playing() on every prompt
## poll (HUD polls per frame while targeted) and in _process belt.
var playing: bool = false
var last_sfx_cue: String = ""


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(_delta: float) -> void:
	_sync_playing_from_audio()


## Port-only: _sync_playing_from_audio() port state-sync glue; no shipped UFunction co
func _sync_playing_from_audio() -> void:
	if not is_inside_tree():
		return
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null or not is_instance_valid(am) or not am.has_method("is_gramophone_playing"):
		return
	var actual: bool = bool(am.call("is_gramophone_playing"))
	if actual != playing:
		playing = actual
		last_sfx_cue = "gramophone_on" if playing else "gramophone_off"


## Port-only: Den gramophone toggle - AudioManager port seam, no shipped BP/UFunction counterpart
## verified in extracted/json
func get_interact_prompt() -> String:
	_sync_playing_from_audio()
	var verb: String = UIStrings.st_upper(
		"ST_Interactables",
		"PromptTurnOn",
		"Turn On",
	) if not playing else UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off")
	return InputGlyphs.prompt("interact", verb)


## Port-only: Den gramophone toggle - AudioManager port seam, no shipped BP/UFunction counterpart
## verified in extracted/json
func interact(_actor: Node) -> void:
	# Probe the tree node: the autoload identifier alone is not proof of
	# presence (a removed/freed singleton still resolves).
	var am: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am == null or not is_instance_valid(am) or not am.has_method("toggle_gramophone"):
		# Truthful no-op: prompt never lies about a state we did not reach.
		return
	playing = bool(am.call("toggle_gramophone"))
	last_sfx_cue = "gramophone_on" if playing else "gramophone_off"
