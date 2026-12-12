class_name GdUnitPatch
extends RefCounted

const PATCH_VERSION = "patch_version"

var _version: GdUnit4Version


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _init(p_version: GdUnit4Version) -> void:
	_version = p_version


func version() -> GdUnit4Version:
	return _version


# this function needs to be implement
## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func execute() -> bool:
	push_error("The function 'execute()' is not implemented at %s" % self)
	return false
