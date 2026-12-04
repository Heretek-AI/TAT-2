extends Node3D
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


func configure(rec: Dictionary, family_defaults: Dictionary, _difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "junction"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var top: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric_v: Variant = top.get("metric", {})
	metric = metric_v as Dictionary if metric_v is Dictionary else {}


func set_player(p: Node3D) -> void:
	player = p


func set_action_targets(targets: Array) -> void:
	action_targets = targets


func set_power_source(src: Node) -> void:
	power_source = src


func set_awake(value: bool) -> void:
	awake = value


## Resident data-only node: the layer's tick loop must stay side-effect free.
func tick(_delta: float) -> void:
	pass
