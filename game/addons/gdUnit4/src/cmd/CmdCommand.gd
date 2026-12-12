class_name CmdCommand
extends RefCounted

var _name: String
var _arguments: PackedStringArray


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init(p_name: String, p_arguments := []) -> void:
	_name = p_name
	_arguments = PackedStringArray(p_arguments)


func name() -> String:
	return _name


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func arguments() -> PackedStringArray:
	return _arguments


func add_argument(arg: String) -> void:
	@warning_ignore("return_value_discarded")
	_arguments.append(arg)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _to_string() -> String:
	return "%s:%s" % [_name, ", ".join(_arguments)]
