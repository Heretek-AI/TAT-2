extends Node3D
## Data-only authored acoustic portal (BP_TATAcousticPortal_C).
##
## H-C04: 14 loaded runtime records (12 FTUE + 2 Thieves' Den; 285 whole-game
## actors) carry only `params.authored_scale`, and `tools/parse_devices.py`
## declares the family data-only. The real hearing/occlusion behaviour is Wave 2
## `H-H11` (`hearing_occlusion.gd` reads its own generated portal table), so this
## script adds no behaviour: it keeps the authored record and its scale on an
## explicit node instead of an empty deferred `Node3D`.

var device_id: String = ""
var family: String = "acoustic_portal"
var params: Dictionary = {}
var metric: Dictionary = {}
## Authored `params.authored_scale` ([x, y, z]); empty when the record has none.
var authored_scale: Array = []
var player: Node3D = null
var action_targets: Array = []
var power_source: Node = null
var awake: bool = true
var alive: bool = true


## Steam: BP_TATAcousticPortal_C (extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json)
func configure(rec: Dictionary, family_defaults: Dictionary, _difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "acoustic_portal"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var scale_v: Variant = params.get("authored_scale", [])
	authored_scale = (scale_v as Array).duplicate() if scale_v is Array else []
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


## Steam: BP_TATAcousticPortal_C (extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json)
func tick(_delta: float) -> void:
	pass
