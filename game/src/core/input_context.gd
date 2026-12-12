extends Node
## Input service (autoload `InputContext`): authored bindings at boot, device
## tracking, chord gating, and modal input gating (RE-H-03/05/11/12).
##
## Why an autoload: Godot has no per-action disable switch, and three of the
## authored behaviours are frame-level —
##   * `Status.MovementDisabled` / `LookDisabled` / `InteractionDisabled` /
##     `ToolEquippingDisabled` from `GA_Lockpick` (extracted CDO),
##   * the LB chord (`InputTriggerChordAction(IA_ControllerLeftShoulder)`) that
##     turns the left stick into lean and the right stick into gear cycling,
##   * `IA_ChangeInputMapping` (Backslash) swapping the display device.
## The service releases disabled actions before the physics tick and re-applies
## the saved rebinds after a settings change.
##
## Modal sources are the HUD's own public getters (`is_lockpicking()`,
## `is_map_open()`, `is_ping_radial_open()`, `is_mission_letter_open()`), found by
## duck typing so this file does not depend on T05's HUD structure. T05 may call
## `InputContext.register_hud(self)` to skip the scan.

signal device_changed(device: String)
signal modal_changed(id: String, active: bool)
signal modal_cancel_requested(id: String)
signal bindings_reloaded(source: String)

## Authored `GA_Lockpick` tag set: Movement / Look / Interaction / ToolEquipping.
## H-M10 carry: the finding asks for primary_action / secondary_action /
## secondary_interact here, but the authored ability grants no such disabling
## tag (extracted GA_Lockpick.json carries exactly Status.MovementDisabled,
## Status.LookDisabled, Status.InteractionDisabled, Status.ToolEquippingDisabled
## + Status.Lockpicking), and test_input.gd pins that primary fire stays live.
## The list below is the authored four-tag mapping plus the port's pre-existing
## ping/ability/vision gates — no attack actions. Revisit only with shipped
## evidence that lockpick suppresses attacks.
const LOCKPICK_DISABLED: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right",
	"jump", "crouch", "sprint", "lean_left", "lean_right",
	"interact", "tool_1", "tool_2", "tool_3", "tool_4",
	"tool_select_next", "tool_select_prev", "crouch_hold",
	"ping_menu", "ability", "thief_vision", "look_gamepad",
]
## CommonUI focus modal in the shipped build; the port's map does not pause, so
## gameplay input is gated to match the observed shipped effect. `map_toggle`,
## `pause` and the HUD's own `_input` handlers stay live.
const MAP_DISABLED: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right",
	"jump", "crouch", "sprint", "lean_left", "lean_right",
	"interact", "secondary_interact", "tool_1", "tool_2", "tool_3", "tool_4",
	"tool_select_next", "tool_select_prev", "crouch_hold",
	"primary_action", "secondary_action", "ping_menu", "ability",
	"thief_vision", "look_gamepad",
]
const LETTER_DISABLED: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right",
	"jump", "crouch", "crouch_hold", "sprint", "lean_left", "lean_right",
	"interact", "secondary_interact", "tool_1", "tool_2", "tool_3", "tool_4",
	"tool_select_next", "tool_select_prev",
	"primary_action", "secondary_action", "ping_menu", "ability",
	"thief_vision", "look_gamepad", "map_toggle",
]
const PING_DISABLED: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right",
	"jump", "crouch", "crouch_hold", "sprint", "lean_left", "lean_right",
	"interact", "tool_1", "tool_2", "tool_3", "tool_4",
	"tool_select_next", "tool_select_prev", "look_gamepad",
]
## Authored `GA_Lockpick.DistanceBeforeCancel = 200.0` (cm).
const LOCKPICK_CANCEL_CM: float = 200.0
## B2-07: was 0.5 s — a modal could stay live (or dead) for half a second
## past its HUD transition. The dispatchers call _sync_hud_modals() directly
## on open/close; this poll is the safety net only.
const HUD_SCAN_INTERVAL: float = 0.1
## B2-07 (collision-safe subset): authored Enhanced Input context
## priorities, recorded (not simulated) — the port flattens the three
## shipping IMCs into one always-live InputMap, so there is no per-context
## enable/disable. What IS enforced today is the collision-safe subset:
## higher-priority surfaces suppress lower ones via the modal gates below
## (RADIAL/MAP/Lockpick release the conflicting gameplay ids every frame),
## and the authored intra-Character double-binds are merged explicitly in
## InputActions.PORT_DECISIONS. Priorities (OSECore_enums.hpp:164-173,
## BP_Player_Base.json:1588-1619,1843-1850, BP_TATHUD.json:615-620):
##   Default (IMC_Character) = 0, Items (IMC_Character_ClimbTest) = 1,
##   MapTool (via BP_Map_Tool ToolInput) = 1, Blueprint_0 (IMC_Radial) = 90.
## The full stack (add/remove context, priority-ordered dispatch) is NOT
## built — see InputActions.CONTEXT_PRIORITIES for the recorded table.
const CONTEXT_PRIORITY: Dictionary = {
	"IMC_Character": 0,
	"IMC_Character_ClimbTest": 1,
	"IMC_MapTool": 1,
	"IMC_Radial": 90,
	"IMC_Character_Testing": 0,
}
## B2-21: actions released on focus loss / pause suspend. Movement polls,
## holds and toggles freeze when a release edge is lost while unfocused, so
## every gameplay action is released (the player re-presses on refocus).
const FOCUS_RELEASE_ACTIONS: Array[String] = [
	"move_forward", "move_backward", "move_left", "move_right",
	"jump", "crouch", "crouch_hold", "sprint", "dodge",
	"lean_left", "lean_right", "interact", "secondary_interact",
	"primary_action", "secondary_action", "ability",
	"tool_1", "tool_2", "tool_3", "tool_4", "tool_5",
	"tool_select_next", "tool_select_prev",
	"ping_menu", "map_toggle", "look_gamepad", "input_chord_lb",
	"prevent_look_gamepad", "prevent_move_gamepad", "thief_vision",
]

var _modals: Array[Dictionary] = []
var _hud: Node = null
var _scan_accum: float = 0.0
var _device: String = "kb"
var _table: Dictionary = {}
var _overrides: Dictionary = {}
var _ready_done: bool = false
## B2-28: authored Hold(0.2) on IA_ControllerLeftShoulder (`Hold` trigger,
## IMC_Character.18). The chord engages only after LB has been held for this
## long; `_lb_chord_held_s` accumulates per _process tick.
var _lb_chord_held_s: float = 0.0
var _lb_chord_engaged: bool = false


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_table = InputActions.load_table()
	for w: Variant in (_table.get("warnings", []) as Array):
		push_warning("[input] " + str(w))
	_overrides = InputRebinder.overrides_from_settings(_save_settings())
	reload_bindings()
	_ready_done = true


## Port-only: _input() Godot _input event glue; shipped input is UE Enhanced Input
func _input(event: InputEvent) -> void:
	InputGlyphs.note_event(event)
	if InputGlyphs.current_device() != _device:
		_device = InputGlyphs.current_device()
		device_changed.emit(_device)
	if event.is_action_pressed("change_input_mapping"):
		var next: String = InputGlyphs.toggle_device()
		_device = next
		device_changed.emit(_device)
		get_viewport().set_input_as_handled()
		return
	# A press that arrives while its action is gated must not survive into the
	# physics tick (Godot polls action state, it does not respect handled events).
	if (event is InputEventKey
			or event is InputEventMouseButton
			or event is InputEventJoypadButton
			or event is InputEventJoypadMotion):
		for action: String in _disabled_actions():
			if InputMap.has_action(action) and event.is_action(action):
				Input.action_release(action)


# ---------------------------------------------------------------------------
# Per-frame enforcement
# ---------------------------------------------------------------------------


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(delta: float) -> void:
	if not _ready_done:
		return
	_scan_accum += delta
	if _scan_accum >= HUD_SCAN_INTERVAL:
		_scan_accum = 0.0
		_sync_hud_modals()
	_tick_gates()
	_tick_chords(delta)
	_tick_cancel_distance()


## Port-only: _save_settings() port save/state seam (autoload); no shipped counterpart
func _save_settings() -> Dictionary:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null:
		return {}
	var data_v: Variant = ss.get("data")
	if not (data_v is Dictionary):
		return {}
	var settings_v: Variant = (data_v as Dictionary).get("settings", {})
	return settings_v as Dictionary if settings_v is Dictionary else {}


## Re-applies the table plus the saved overrides. Safe to call after a rebind.
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func reload_bindings() -> Dictionary:
	var report: Dictionary = InputActions.apply_to_input_map(_table.get("rows", []), _overrides)
	report["source"] = str(_table.get("source", ""))
	bindings_reloaded.emit(str(report["source"]))
	return report


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func bindings_source() -> String:
	return str(_table.get("source", ""))


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func overrides() -> Dictionary:
	return _overrides.duplicate(true)


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func set_overrides(next: Dictionary, persist_now: bool = true) -> void:
	var before: Dictionary = _overrides.duplicate(true)
	_overrides = next.duplicate(true)
	reload_bindings()
	if persist_now:
		if not InputRebinder.persist(_overrides):
			_overrides = before
			reload_bindings()
			push_warning("[input_context] set_overrides persist failed; previous bindings restored")


## Rebinds through the service so the InputMap and the save agree.
## B2-29/C10: a refused persist rolls the in-memory overrides back so
## the failed bind never presents as standing; the caller sees ok=false.
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func rebind(action: String, device: String, event: InputEvent) -> Dictionary:
	var before: Dictionary = _overrides.duplicate(true)
	var result: Dictionary = InputRebinder.rebind(action, device, event, _overrides)
	if bool(result.get("ok", false)):
		reload_bindings()
		if not InputRebinder.persist(_overrides):
			_overrides = before
			reload_bindings()
			result["ok"] = false
			result["message"] = "Could not save this binding (save write refused); the previous binding stands."
	return result


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func reset_bindings() -> void:
	var before: Dictionary = _overrides.duplicate(true)
	_overrides.clear()
	reload_bindings()
	if not InputRebinder.persist(_overrides):
		_overrides = before
		reload_bindings()
		push_warning("[input_context] reset_bindings persist failed; previous bindings restored")


# ---------------------------------------------------------------------------
# Device tracking (authored EOSEInputHardwareType; IA_ChangeInputMapping)
# ---------------------------------------------------------------------------


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func device() -> String:
	return _device


# ---------------------------------------------------------------------------
# Modal gating
# ---------------------------------------------------------------------------


## Push (or replace) a modal gate. `disabled` is the action id list; `cancel_cm`
## is the authored walk-away distance (0 = no cancel).
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func push_modal(id: String, disabled: Array, cancel_cm: float = 0.0) -> void:
	if id == "":
		return
	for m: Dictionary in _modals:
		if str(m.get("id", "")) == id:
			m["disabled"] = _to_string_array(disabled)
			m["cancel_cm"] = cancel_cm
			return
	_modals.append({
		"id": id,
		"disabled": _to_string_array(disabled),
		"cancel_cm": cancel_cm,
		"anchor": null,
	})
	modal_changed.emit(id, true)


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func pop_modal(id: String) -> void:
	for i: int in range(_modals.size()):
		if str((_modals[i] as Dictionary).get("id", "")) == id:
			_modals.remove_at(i)
			modal_changed.emit(id, false)
			return


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func is_modal(id: String) -> bool:
	for m: Dictionary in _modals:
		if str(m.get("id", "")) == id:
			return true
	return false


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func has_modal() -> bool:
	return not _modals.is_empty()


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func active_modals() -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in _modals:
		out.append(str(m.get("id", "")))
	return out


## The 200 cm walk-away cancel needs the world position the minigame started at.
## T05 passes the lock's global_position when it opens the minigame.
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func set_cancel_anchor(id: String, world_position: Vector3) -> void:
	for m: Dictionary in _modals:
		if str(m.get("id", "")) == id:
			m["anchor"] = world_position
			return


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func blocks(action: String) -> bool:
	if _modals.is_empty():
		return false
	for m: Dictionary in _modals:
		if (m.get("disabled", []) as Array).has(action):
			return true
	return false


## True while any modal owns gameplay input (movement / look / interaction).
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func blocks_gameplay() -> bool:
	if _modals.is_empty():
		return false
	for m: Dictionary in _modals:
		for action: String in ["move_forward", "interact", "primary_action"]:
			if (m.get("disabled", []) as Array).has(action):
				return true
	return false


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func blocks_look() -> bool:
	return blocks("look_gamepad") or blocks("move_forward")


func _disabled_actions() -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in _modals:
		for action: Variant in (m.get("disabled", []) as Array):
			var s: String = str(action)
			if not out.has(s):
				out.append(s)
	return out


## Port-only: _to_string_array() port glue helper; no shipped UFunction counterpart verified
func _to_string_array(values: Array) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in values:
		var s: String = str(v)
		if s != "" and not out.has(s):
			out.append(s)
	return out


## Port-only: _tick_gates() port tick glue; shipped cadence is a UE actor tick
func _tick_gates() -> void:
	if _modals.is_empty():
		return
	for action: String in _disabled_actions():
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			Input.action_release(action)


## Authored LB chord: SIX pad rows carry
## `InputTriggerChordAction(IA_ControllerLeftShoulder)` (PreventLook/Move
## sticks, tool-cycle stick dirs, lean stick dirs — all pad rows in
## IMC_Character). The chord constrains ONLY those pad mappings: the merged
## kb rows (Q/E lean, wheel tool-cycle) must never be released because LB
## is up (B2-06). While the chord is engaged, pad look/move are prevented
## by releasing the PAD-SOURCED actions only (move_* poll kb+pad merged;
## the release below is authorised by the Prevent* rows existing, but a
## merged kb move press is also released — authored UE gets this for free
## because IA_Move's pad mapping is a separate row from its kb rows; the
## port cannot distinguish sources inside one action, so the release is
## applied only while the pad device is active).
## Steam: InputTriggerChordAction IA_ControllerLeftShoulder chord (header)
func _tick_chords(delta: float) -> void:
	if not InputMap.has_action("input_chord_lb"):
		return
	# B2-28: honour the authored Hold(0.2) on IA_ControllerLeftShoulder.
	if Input.is_action_pressed("input_chord_lb"):
		_lb_chord_held_s += delta
	else:
		_lb_chord_held_s = 0.0
	_lb_chord_engaged = _lb_chord_held_s >= InputActions.HOLD_SECONDS
	if not _lb_chord_engaged:
		# Pad-sourced chorded rows stay dead while the chord is not engaged.
		# Identifying them per-source needs the pad column of each owner row:
		# a chorded row with a pad key is gated; its kb keys are untouched.
		for action: String in InputActions.ids():
			var row: Dictionary = InputActions.row_for(action)
			if str(row.get("chord", "")) == "":
				continue
			if not (row.get("pad", []) as Array).is_empty() \
					and Input.is_action_pressed(action) \
					and _pad_sourced(action):
				Input.action_release(action)
		return
	# Chord engaged: prevent pad look/move (authored IA_Prevent* rows). Only
	# while the pad is the active device — releasing merged kb move actions
	# for a keyboard player holding... LB is pad-only, so a kb player can
	# never engage this; the device gate keeps the intent exact anyway.
	if _device == InputActions.DEVICE_PAD:
		for action: String in ["look_gamepad", "move_forward", "move_backward", "move_left", "move_right"]:
			if InputMap.has_action(action) and Input.is_action_pressed(action):
				Input.action_release(action)


## True when a press of `action` must be treated as pad-sourced for chord
## gating: the row carries a pad key AND the pad is the active input
## device. InputMap coalesces kb+pad sources into one action state and a
## bound template event carries no live pressed state, so the active
## device (tracked from the last physical event in _input) is the source
## attribution. A kb press flips the device to kb before the next
## _process tick runs, so kb rows stay live exactly as authored; a pad
## press while the chord is down is gated.
## Steam: authored IA_Move pad/kb rows (header); chord source attribution
func _pad_sourced(action: String) -> bool:
	if not InputMap.has_action(action):
		return false
	if _device != InputActions.DEVICE_PAD:
		return false
	var row: Dictionary = InputActions.row_for(action)
	return not (row.get("pad", []) as Array).is_empty()


## B2-21: release every held gameplay action. Called on desktop focus loss
## (Hud._notification -> here) and on pause suspend. The player re-presses
## on refocus; no gesture survives the suspend. Also resets the player's
## transient gesture state (dodge tap window, crouch-hold, wire crank).
## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func on_focus_lost() -> void:
	for action: String in FOCUS_RELEASE_ACTIONS:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			Input.action_release(action)
	_lb_chord_held_s = 0.0
	_lb_chord_engaged = false
	var player: Node3D = _find_player()
	if player != null and player.has_method("reset_input_gesture_state"):
		player.call("reset_input_gesture_state")


## Port-only: _tick_cancel_distance() port tick glue; shipped cadence is a UE actor tick
func _tick_cancel_distance() -> void:
	# H-M10: the cancel is decided during the walk but applied after it.
	# pop_modal() mutates _modals, which must never happen mid-iteration
	# (the for-loop iterator would skip the entry shifted into the removed
	# slot). One cancel per tick, same as before the deferral.
	var cancel_id: String = ""
	for m: Dictionary in _modals:
		var cancel_cm: float = float(m.get("cancel_cm", 0.0))
		if cancel_cm <= 0.0 or not (m.get("anchor") is Vector3):
			continue
		var player: Node3D = _find_player()
		if player == null:
			continue
		var d_m: float = player.global_position.distance_to(m["anchor"] as Vector3)
		if d_m * 100.0 > cancel_cm:
			cancel_id = str(m.get("id", ""))
			break
	if cancel_id != "":
		pop_modal(cancel_id)
		modal_cancel_requested.emit(cancel_id)


# ---------------------------------------------------------------------------
# HUD modal discovery
# ---------------------------------------------------------------------------


## Port-only: port input gating service; shipped behaviours are IMC/trigger assets + GA_Lockpick
## CDO, no Script service
func register_hud(node: Node) -> void:
	_hud = node


func _find_player() -> Node3D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var nodes: Array[Node] = tree.get_nodes_in_group("player")
	for n: Node in nodes:
		if n is Node3D and is_instance_valid(n):
			return n as Node3D
	return null


## Port-only: _sync_hud_modals() port state-sync glue; no shipped UFunction counterpart verified
func _sync_hud_modals() -> void:
	if not is_instance_valid(_hud):
		_hud = _discover_hud()
	if not is_instance_valid(_hud):
		return
	_sync_auto(
		"lockpick",
		_hud.has_method("is_lockpicking") and bool(_hud.call("is_lockpicking")),
		LOCKPICK_DISABLED,
		LOCKPICK_CANCEL_CM,
	)
	_sync_auto(
		"map",
		_hud.has_method("is_map_open") and bool(_hud.call("is_map_open")),
		MAP_DISABLED,
		0.0,
	)
	# The mission letter is deliberately NOT auto-polled. `is_mission_letter_open()`
	# flips on a signal whose timing depends on sublevel streaming, and polling it
	# made the E2E full run flake (the letter could open after the harness had
	# already dismissed it). T05 owns the explicit push/pop inside
	# `show_mission_letter()` / `_close_mission_letter()`; LETTER_DISABLED is ready
	# for that call. See the T06 report call-site list.
	_sync_auto(
		"ping_radial",
		_hud.has_method("is_ping_radial_open") and bool(_hud.call("is_ping_radial_open")),
		PING_DISABLED,
		0.0,
	)


## Port-only: _sync_auto() port state-sync glue; no shipped UFunction counterpart verified
func _sync_auto(id: String, active: bool, disabled: Array[String], cancel_cm: float) -> void:
	if active and not is_modal(id):
		push_modal(id, disabled, cancel_cm)
	elif not active and is_modal(id):
		pop_modal(id)


## Port-only: _discover_hud() port scene/autoload lookup glue; no shipped counterpart
func _discover_hud() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	for n: Node in tree.get_root().find_children("*", "CanvasLayer", true, false):
		if n.has_method("is_lockpicking") and n.has_method("is_map_open"):
			return n
	return null
