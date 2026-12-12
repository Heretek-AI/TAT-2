extends Area3D

## Thieves Den telescope -> ponder camera. Checked in (issue #4 / Phase 17
## task 17.1): was a per-load dynamic GDScript source string.
var mission_ctrl: Node = null


## Steam: BP_HidingSpot_Telescope_C
## (extracted/json/Art/Gameplay/HidingSpots/BP_HidingSpot_Telescope.json)
func get_interact_prompt() -> String:
	if mission_ctrl != null and mission_ctrl.get("_ponder_active") == true:
		return InputGlyphs.prompt(
			"interact",
			UIStrings.st_upper("ST_Interactables", "PromptHidingSpotExit", "Exit"),
		)
	return InputGlyphs.prompt(
		"interact",
		UIStrings.st_upper("ST_Interactables", "PromptLookAtHubSecret", "Ponder"),
	)


## Steam: BP_HidingSpot_Telescope_C
## (extracted/json/Art/Gameplay/HidingSpots/BP_HidingSpot_Telescope.json)
func interact(_actor: Node) -> void:
	if mission_ctrl != null and mission_ctrl.has_method("toggle_telescope_ponder"):
		mission_ctrl.toggle_telescope_ponder()
