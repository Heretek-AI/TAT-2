class_name RPCMessage
extends RPC

var _message: String


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
static func of(msg: String) -> RPCMessage:
	var rpc := RPCMessage.new()
	rpc._message = msg
	return rpc


func message() -> String:
	return _message


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func _to_string() -> String:
	return "RPCMessage: " + _message
