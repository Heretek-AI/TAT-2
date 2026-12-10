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
## VfxManager.set_niagara_system_active_for_actor scoped by the authored
## source_actor (hub `fixture_name` meta == generated BP_CandelabraTableA_C_0/
## _C_1, verified live in generated records) — 03-08 per-instance, not the
## old shared system-name flip. Falls back to system-wide only if the VM
## lacks the scoped facade.
var mission_ctrl: Node = null
var lit: bool = true
var last_sfx_cue: String = ""
var _spot: SpotLight3D = null
var _spot_energy: float = 0.0
var _bound: bool = false
var _spot_bind_miss: int = 0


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
	if _spot != null and is_instance_valid(_spot):
		return
	if mission_ctrl == null:
		return
	# 03-10: XZ-only nearest (authored spot shares fixture XZ; lift differs
	# per fixture and the hard-coded +1.313 was C_0-only). _bound only on hit.
	var spot_pos: Vector3 = global_position
	var best_d: float = 0.6
	for node: Node in mission_ctrl.find_children("*", "SpotLight3D", true, false):
		var cand: SpotLight3D = node as SpotLight3D
		if cand == null:
			continue
		var dxz: Vector2 = Vector2(
			cand.global_position.x - spot_pos.x, cand.global_position.z - spot_pos.z
		)
		var d: float = dxz.length()
		if d <= best_d:
			best_d = d
			_spot = cand
	if _spot != null and is_instance_valid(_spot):
		_bound = true
		_spot_energy = _spot.light_energy
	else:
		_spot_bind_miss += 1
		push_warning(
			"den_candelabra: authored spot not found near fixture (miss=%d); retry on interact"
			% _spot_bind_miss
		)


func _apply_lit_state() -> void:
	# 03-09: lazy retry instead of silent _spot==null split-brain.
	if _spot == null or not is_instance_valid(_spot):
		_bind_authored_spot()
	if _spot != null and is_instance_valid(_spot):
		_spot.visible = lit
		if lit:
			_spot.light_energy = _spot_energy
	# Flame swap scoped per authored instance (03-08). VfxManager is an
	# autoload by class_name; in isolated tests it may be absent -- then
	# the swap is a no-op and the spot still toggles (counted, never error).
	var vm: Node = get_node_or_null("/root/VfxManager")
	var fixture_name: String = str(get_meta("fixture_name", ""))
	if vm != null and vm.has_method("set_niagara_system_active_for_actor") and fixture_name != "":
		vm.call("set_niagara_system_active_for_actor", FLAME_ON_SYSTEM, fixture_name, lit)
		vm.call("set_niagara_system_active_for_actor", FLAME_OUT_SYSTEM, fixture_name, not lit)
	elif vm != null and vm.has_method("set_niagara_system_active"):
		vm.call("set_niagara_system_active", FLAME_ON_SYSTEM, lit)
		vm.call("set_niagara_system_active", FLAME_OUT_SYSTEM, not lit)
