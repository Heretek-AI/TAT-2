class_name RPCGdUnitEvent
extends RPC


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
static func of(p_event: GdUnitEvent) -> RPCGdUnitEvent:
	return RPCGdUnitEvent.new(p_event)


func event() -> GdUnitEvent:
	return GdUnitEvent.new().deserialize(_data)


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _to_string() -> String:
	return "RPCGdUnitEvent: " + str(_data)
