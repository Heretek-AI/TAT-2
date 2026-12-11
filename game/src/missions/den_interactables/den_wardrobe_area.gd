extends Area3D

## Thieves Den bureau/wardrobe -> WardrobeUI. Checked in (issue #4 / Phase 17
## task 17.1): was a per-load dynamic GDScript source string.
var mission_ctrl: Node = null


func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Customize Loadout").to_upper())


func interact(_actor: Node) -> void:
	if mission_ctrl != null and mission_ctrl.has_method("open_wardrobe_ui"):
		mission_ctrl.open_wardrobe_ui()
