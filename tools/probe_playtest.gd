extends SceneTree
## Port-only: Spike probe — loads PlaytestServer directly (plugin.gd's
## autoload path has an upstream typo; M2 harness fixes/enables properly).

func _init() -> void:
	var server = load("res://addons/godot_ai_playtest/playtest_server.gd").new()
	server.set("enabled", true)
	root.add_child(server)
	print("PLAYTEST_SERVER_LOADED=", server != null)
	quit(0)
