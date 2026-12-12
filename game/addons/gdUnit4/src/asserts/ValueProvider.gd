# base interface for assert value provider
class_name ValueProvider
extends RefCounted


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func get_value() -> Variant:
	return null


func dispose() -> void:
	pass
