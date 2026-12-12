extends Node3D

const _VfxManager := preload("res://src/core/vfx_manager.gd")

## Data-only power junction (BP_PowerJunction_C / BP_PowerJunction_Small_C).
##
## H-C04: 11 authored Guildhall junction records (10 BP_PowerJunction_C +
## 1 BP_PowerJunction_Small_C) carry no gameplay parameters (`params: {}`) and
## no power edges, and `tools/parse_devices.py` declares the family data-only.
## This script exists so `device_layer` spawns an explicit authored node that
## carries the record instead of an empty deferred `Node3D`; it does not invent
## behaviour. Wave 2+ power-graph work can read `params` / `metric` from here.

var device_id: String = ""
var family: String = "junction"
var params: Dictionary = {}
var metric: Dictionary = {}
var player: Node3D = null
var action_targets: Array = []
var power_source: Node = null
var awake: bool = true
var alive: bool = true
var _powered_on: bool = false


## Steam: BP_PowerJunction_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerJunction.json)
func configure(rec: Dictionary, family_defaults: Dictionary, _difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "junction"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var top: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric_v: Variant = top.get("metric", {})
	metric = metric_v as Dictionary if metric_v is Dictionary else {}


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_player(p: Node3D) -> void:
	player = p


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_action_targets(targets: Array) -> void:
	action_targets = targets


## A5-01: BP_PowerJunction binds PowerNetworkComponent.OnPoweredChanged(newPowered)
## to its authored NS_PowerSupply_Electrify NiagaraComponent. The port junction
## is data-only (no power edges in devices_runtime.json: source=null), so this
## only forwards a wired supply's `powered` signal when device_layer connects
## one via set_power_source; it never invents a powered state of its own.
## NS_WireSpline_Electrify_Idle belongs to BP_PowerLine (no junction owner in
## devices_runtime.json) and stays honestly unwired here.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_power_source(src: Node) -> void:
	if (power_source != null
			and is_instance_valid(power_source)
			and power_source.has_signal("powered")):
		if power_source.is_connected("powered", Callable(self, "_on_powered_changed")):
			power_source.disconnect("powered", Callable(self, "_on_powered_changed"))
	power_source = src
	if src != null and src.has_signal("powered"):
		if not src.is_connected("powered", Callable(self, "_on_powered_changed")):
			src.connect("powered", Callable(self, "_on_powered_changed"))
		_powered_on = bool(src.call("is_powered")) if src.has_method("is_powered") else false
		_apply_electrify()


## Port-only: _on_powered_changed() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_powered_changed(on: bool) -> void:
	_powered_on = on
	_apply_electrify()


## Port-only: _apply_electrify() Godot state-application glue; no shipped UFunction co
func _apply_electrify() -> void:
	if _powered_on:
		_VfxManager.request_niagara_system(
			"NS_PowerSupply_Electrify", self, global_position)
	else:
		_VfxManager.set_niagara_system_active("NS_PowerSupply_Electrify", false)


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Resident data-only node: the layer's tick loop must stay side-effect free.
## Steam: BP_PowerJunction_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerJunction.json)
func tick(_delta: float) -> void:
	pass
