class_name GdClassDescriptor
extends RefCounted

var _name: String
var _is_inner_class: bool
var _functions: Array[GdFunctionDescriptor]


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init(
	p_name: String,
	p_is_inner_class: bool,
	p_functions: Array[GdFunctionDescriptor],
) -> void:
	_name = p_name
	_is_inner_class = p_is_inner_class
	_functions = p_functions


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func name() -> String:
	return _name


func is_inner_class() -> bool:
	return _is_inner_class


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func functions() -> Array[GdFunctionDescriptor]:
	return _functions
