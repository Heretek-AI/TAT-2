extends Control
## Clean-room stub (Milestone 0 quarantine seam) — real UI in M4
## (game/ui/main_menu/, PLAY must route to Thieves' Den hub).
## Port-only: placeholder so main_scene boots; no behaviour faked.

func _ready() -> void:
	var label := Label.new()
	label.text = "TAT-2 (clean-room stub — see docs/CLEAN_ROOM_FINAL_REPORT.md)"
	label.set_anchors_preset(Control.PRESET_CENTER)
	add_child(label)
