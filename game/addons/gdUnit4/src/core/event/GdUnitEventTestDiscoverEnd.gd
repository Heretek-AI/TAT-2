class_name GdUnitEventTestDiscoverEnd
extends GdUnitEvent

var _total_testsuites: int


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init(testsuite_count: int, test_count: int) -> void:
	_event_type = DISCOVER_END
	_total_testsuites = testsuite_count
	_total_count = test_count


func total_test_suites() -> int:
	return _total_testsuites


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func total_tests() -> int:
	return _total_count
