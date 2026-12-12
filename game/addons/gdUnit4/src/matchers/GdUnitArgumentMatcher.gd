class_name GdUnitArgumentMatcher
extends RefCounted
## The base class of all argument matchers


@warning_ignore("unused_parameter")
## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func is_match(_value: Variant) -> bool:
	return true


func _to_string() -> String:
	assert(false, "`_to_string()` Is not implemented!")
	return ""
