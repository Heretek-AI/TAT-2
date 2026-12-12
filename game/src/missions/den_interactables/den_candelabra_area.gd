extends Area3D

const FLAME_ON_SYSTEM := "NS_Candelabras_Flame"
const FLAME_OUT_SYSTEM := "NS_Candelabras_Flame_Out"
## 03-11 authored fade: BP_CandelabraTableA UseLightFade=true with
## LightFadeTimelinePlayrate=0.25 over the parent BP_ToggleableLight_Spot
## timeline (TimelineLength=1.0) -- ~4.0 s in / ~2.0 s out (L02 curve keys
## in _fresh_03_den). The child UpdateLightLitRuntime graph pins the flame
## swap shape (5x Activate/Deactivate + "Sub Surface amount" 0.8 scalar,
## _fresh_final_evidence12 Task 2); the scalar is a material parameter with
## no consumer here, so only the energy fade is ported.
const FADE_IN_S: float = 4.0
const FADE_OUT_S: float = 2.0

## Thieves Den candelabra toggle (Sprint Wave-3 W2, audit 03 cluster 1).
##
## Authored fixture: BP_CandelabraTableA (BP_ToggleableLight_Spot_Advanced),
## CDO LightIntensity 5.0, LightColor #FF944A, LightFadeTimelinePlayrate
## 0.25, prompts inherited PromptTurnOn/PromptTurnOff, on/off cues
## Play_Prop_Interact_Candleabra_On/Off. The level spawns the fixture mesh,
## its spot and 5x NS_Candelabras_Flame + 5x NS_Candelabras_Flame_Out
## placements per fixture (ThievesDen_Geo niagara records, verified); this
## Area owns the toggle state, the authored energy fade, and swaps the
## flame systems through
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
## Live energy fade tween (killed on re-toggle so the ends never fight).
var _fade_tween: Tween = null


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	_bind_authored_spot()
	# Initial state is instant (the fixture boots lit); only player toggles
	# fade. _initial suppresses the tween + cue on the boot apply.
	_apply_lit_state(true)


## Steam: BP_CandelabraTableA_C
## (extracted/json/Art/Environment/Lights/Table/BP_CandelabraTableA.json)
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


## Steam: BP_CandelabraTableA_C
## (extracted/json/Art/Environment/Lights/Table/BP_CandelabraTableA.json)
func interact(_actor: Node) -> void:
	lit = not lit
	_apply_lit_state()
	_play_toggle_cue()


## 03-12: authored BP_CandelabraTableA CDO OnSound/OffSound
## (Play_Prop_Interact_Candleabra_On/_Off, "Candleabra" spelling
## authoritative). Mirrors toggleable_lantern.gd _play_toggle_cue: record
## the cue key, best-effort play_cue at the fixture position; a missing
## AudioManager never breaks the toggle.
## Port-only: _play_toggle_cue() port audio-cue glue; authored cue names cited at call sites
func _play_toggle_cue() -> void:
	last_sfx_cue = "candelabra_on" if lit else "candelabra_off"
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var am: Node = (loop as SceneTree).root.get_node_or_null("AudioManager")
	if am == null or not am.has_method("play_cue"):
		return
	var pos: Variant = null
	if is_inside_tree():
		pos = global_position
	am.call("play_cue", last_sfx_cue, pos)


## Port-only: _bind_authored_spot() port authored-node binding glue; no shipped counterpart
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


## Port-only: _apply_lit_state() Godot state-application glue; no shipped UFunction co
func _apply_lit_state(initial: bool = false) -> void:
	# 03-09: lazy retry instead of silent _spot==null split-brain.
	if _spot == null or not is_instance_valid(_spot):
		_bind_authored_spot()
	if _spot != null and is_instance_valid(_spot):
		if _fade_tween != null and _fade_tween.is_valid():
			_fade_tween.kill()
		_fade_tween = null
		if initial:
			# Boot state applies instantly (fixture boots lit at captured
			# energy); the authored timeline governs player toggles only.
			_spot.visible = lit
			_spot.light_energy = _spot_energy if lit else 0.0
		elif lit:
			# Fade in over the authored timeline (playrate 0.25 x length 1.0
			# ~= 4 s) from the current energy to the bind-captured energy.
			_spot.visible = true
			_fade_tween = create_tween()
			_fade_tween.tween_property(_spot, "light_energy", _spot_energy, FADE_IN_S)
		else:
			# Fade out over the authored timeline (2 s); hide only at the end
			# (03-11: the old instant visible flip is the defect).
			var spot_ref: SpotLight3D = _spot
			_fade_tween = create_tween()
			_fade_tween.tween_property(spot_ref, "light_energy", 0.0, FADE_OUT_S)
			_fade_tween.tween_callback(func() -> void:
				if is_instance_valid(spot_ref):
					spot_ref.visible = false
			)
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
