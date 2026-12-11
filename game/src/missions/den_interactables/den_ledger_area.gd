extends Area3D

## Thieves Den rolltop-desk ledger -> LedgerUI. Checked in (issue #4 /
## Phase 17 task 17.1): was a per-load dynamic GDScript source string.
var mission_ctrl: Node = null


func get_interact_prompt() -> String:
	return InputGlyphs.prompt(
		"interact",
		UIStrings.st_upper("ST_ThievesDen", "Ledger.Interact", "Read Ledger"),
	)


func interact(_actor: Node) -> void:
	if mission_ctrl != null and mission_ctrl.has_method("open_ledger_ui"):
		mission_ctrl.open_ledger_ui()
