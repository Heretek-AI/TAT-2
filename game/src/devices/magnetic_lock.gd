extends Node3D
## Data-only magnetic lock (BP_MagneticLockComponent_C).
##
## H-C04 census: the producer reports `magnetic_lock` as `component_only: true`
## with 12 whole-game components attached to vault doors and **0** stand-alone
## device records, so no instance of this node spawns from today's
## `devices_runtime.json`. The handler exists so the family is an explicit
## data-only runtime node (if a producer later emits records) instead of the
## generic empty deferred marker; it carries the authored params and adds no
## invented gameplay. The secret bookcase actors (3 switch + 1 passage + 1
## passage variant) likewise have no device records and stay actor-only.

var device_id: String = ""
var family: String = "magnetic_lock"
var params: Dictionary = {}
var metric: Dictionary = {}
var player: Node3D = null
var action_targets: Array = []
var power_source: Node = null
var awake: bool = true
var alive: bool = true


## Steam: BP_MagneticLockComponent_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_MagneticLockComponent.json)
func configure(rec: Dictionary, family_defaults: Dictionary, _difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "magnetic_lock"))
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


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_power_source(src: Node) -> void:
	power_source = src


## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func set_awake(value: bool) -> void:
	awake = value


## Steam: BP_MagneticLockComponent_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_MagneticLockComponent.json)
func tick(_delta: float) -> void:
	pass
