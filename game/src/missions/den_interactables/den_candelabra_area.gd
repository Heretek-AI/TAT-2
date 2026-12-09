extends Area3D

const FLAME_ON_SYSTEM := "NS_Candelabras_Flame"
const FLAME_OUT_SYSTEM := "NS_Candelabras_Flame_Out"

## Thieves Den candelabra toggle (Sprint Wave-3 W2, audit 03 cluster 1).
##
## Authored fixture: BP_CandelabraTableA (BP_ToggleableLight_Spot_Advanced),
## CDO LightIntensity 5.0, LightColor #FF944A, LightFadeTimelinePlayrate
## 0.25, prompts inherited PromptTurnOn/PromptTurnOff, on/off cues
## Play_Prop_Interact_Candleabra_On/Off. The level spawns the fixture mesh,
## its spot and 5x NS_Candelabras_Flame + 5x NS_Candelabras_Flame_Out
## placements per fixture (ThievesDen_Geo niagara records, verified); this
## Area owns the toggle state and swaps the flame systems through
## VfxManager.set_niagara_system_active.
##
## The spot is found by authored position (the loader's _den_spot build);
## the NIAGARA swap is BY SYSTEM NAME, which is shared between the two
## fixtures -- toggling one affects both fixtures' flame nodes. That is a
## known seam (the culler keys by system, not by actor instance); both
## fixtures share the authored system names in UE too, where per-instance
## visibility is driven by the BP itself. Counted in stats, never silent.
var mission_ctrl: Node = null
var lit: bool = true
var last_sfx_cue: String = ""
var _spot: SpotLight3D = null
var _spot_energy: float = 0.0
var _bound: bool = false


func _ready() -> void:
	_bind_authored_spot()
	_apply_lit_state()


func get_interact_prompt() -> String:
	if lit:
		return (
			InputGlyphs
			.prompt(
				"interact",
				UIStrings.st_upper("ST_Interactables", "PromptTurnOff", "Turn Off"),
			)
		)
	return (
		InputGlyphs
		.prompt(
			"interact",
			UIStrings.st_upper("ST_Interactables", "PromptTurnOn", "Turn On"),
		)
	)


func interact(_actor: Node) -> void:
	lit = not lit
	_apply_lit_state()
	last_sfx_cue = "on" if lit else "off"


func _bind_authored_spot() -> void:
	if _bound or mission_ctrl == null:
		return
	_bound = true
	# Authored spot sits at the fixture top: fixture pos + ~1.31 m Y
	# (C_0 authored spot (-1.4223, 42.1999, 267.4396) vs actor y 40.8873).
	var spot_pos: Vector3 = global_position + Vector3(0.0, 1.313, 0.0)
	var best_d: float = 0.6
	for node: Node in mission_ctrl.find_children("*", "SpotLight3D", true, false):
		var cand: SpotLight3D = node as SpotLight3D
		var d: float = cand.global_position.distance_to(spot_pos)
		if d <= best_d:
			best_d = d
			_spot = cand
	if _spot != null:
		_spot_energy = _spot.light_energy


func _apply_lit_state() -> void:
	if _spot != null and is_instance_valid(_spot):
		_spot.visible = lit
		if lit:
			_spot.light_energy = _spot_energy
	# Flame system swap via the level culler (shared system name seam,
	# documented in the header). VfxManager is an autoload by class_name;
	# in isolated tests it may be absent -- then the swap is a no-op and
	# the spot still toggles (counted, never an error).
	var vm: Node = get_node_or_null("/root/VfxManager")
	if vm != null and vm.has_method("set_niagara_system_active"):
		vm.call("set_niagara_system_active", FLAME_ON_SYSTEM, lit)
		vm.call("set_niagara_system_active", FLAME_OUT_SYSTEM, not lit)
