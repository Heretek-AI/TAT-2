extends SceneTree
## Port-only: Spike S1 probe — proves TatCorePing native class loads/calls.

func _init() -> void:
	var cls: GDScript = load("res://addons/tatcore/tatcore.gdextension") as GDScript
	print("TATCORE_EXT_LOADED=", cls != null)
	var ping = ClassDB.instantiate("TatCorePing")
	print("TATCORE_PING=", ping.ping())
	print("TATCORE_CPP_STANDARD=", ping.cpp_standard())
	var check = Engine.get_singleton("PluginLoadCheck_tatcore")
	if check != null:
		print("TATCORE_LOADCHECK=", check.report())
	else:
		print("TATCORE_LOADCHECK=MISSING")
	quit(0)
