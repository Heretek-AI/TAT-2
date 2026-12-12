class_name AnyArgumentMatcher
extends GdUnitArgumentMatcher


@warning_ignore("unused_parameter")
## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func is_match(_value: Variant) -> bool:
	return true


func _to_string() -> String:
	return "any()"
