class_name GdUnitTestCaseSingleTestStage
extends IGdUnitExecutionStage
## The single test case execution stage.[br]


## Executes a single test case 'test_<name>()'.[br]
## It executes synchronized following stages[br]
##  -> test_case() [br]
## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _execute(context: GdUnitExecutionContext) -> void:
	await context.test_case.execute()
