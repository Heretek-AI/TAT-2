extends Area3D

## Thieves Den map table -> ContractTableUI. Checked in (issue #4 / Phase 17
## task 17.1): this was a dynamic GDScript source string built on every Den
## load, invisible to static checks. Behaviour is unchanged.
## PORT COPY (no authored row): the port's Den map-table prompt. The glyph is
## live (interact), so the keycap follows a rebind/device swap.
var mission_ctrl: Node = null


## Steam: BP_CompleteContract_Interactable_C
## (extracted/json/Gameplay/ThievesDen/BP_CompleteContract_Interactable.json)
func get_interact_prompt() -> String:
	return InputGlyphs.prompt("interact", UIStrings.loc("Enter Match").to_upper())


## Steam: BP_CompleteContract_Interactable_C
## (extracted/json/Gameplay/ThievesDen/BP_CompleteContract_Interactable.json)
func interact(_actor: Node) -> void:
	if mission_ctrl != null and mission_ctrl.has_method("open_contract_table_ui"):
		mission_ctrl.open_contract_table_ui()
