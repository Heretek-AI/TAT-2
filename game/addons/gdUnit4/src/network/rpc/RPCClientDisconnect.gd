class_name RPCClientDisconnect
extends RPC

var _client_id: int


## Port-only: vendored gdUnit4 (upstream test framework, not shipped game code)
func with_id(id: int) -> RPCClientDisconnect:
	_client_id = id
	return self


func client_id() -> int:
	return _client_id
