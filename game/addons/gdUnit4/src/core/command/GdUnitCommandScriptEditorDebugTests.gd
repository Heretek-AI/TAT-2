class_name GdUnitCommandScriptEditorDebugTests
extends GdUnitCommandScriptEditor

const ID := "Debug ScriptEditor Tests"


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init() -> void:
	super(ID, GdUnitShortcut.ShortCut.RUN_TESTCASE_DEBUG)
	icon = GdUnitUiTools.get_icon("PlayStart")


func execute(..._parameters: Array) -> void:
	execute_tests(true)
