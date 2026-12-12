class_name AbilitySystem
extends RefCounted
## UE AbilitySystemComponent equivalent subset (Depth-1 UE-GAS):
## grant/try-activate gates on ActivationBlockedTags (hierarchical),
## ActivationOwnedTags match, cost GE application, and cooldown GE
## granted-tag blocking. Definitions come from parse_gas.py output
## (gas.json); no authored value is invented here.
##
## Vertical slice (dump-proven): GA_Dash —
##   AbilityTags [Ability.Dash, Ability.CanceledBy.Stagger]
##   ActivationBlockedTags [Condition.Negative, Status.Carrying,
##                          Status.AbilitiesDisabled]
##   CooldownGameplayEffectClass GE_Dash_Cooldown_C
##     (HasDuration 10.0 s, granted tag Cooldown.Dash)
##   CostGameplayEffectClass: absent (dash spends 0 stamina, audit3_economy)
## The slice drives the thief's existing dash_cooldown float through the
## cooldown GE instance; see staged thief_character.gd diff (install at
## merge, thief file contended). Stagger MMC is evaluator-only:
## MMC_StaggerDuration value_without_tag is absent from the dump.

const TagsScript := preload("res://src/core/gas/gameplay_tags.gd")
const AttrScript := preload("res://src/core/gas/attribute_set.gd")
const EffectScript := preload("res://src/core/gas/gameplay_effect.gd")

var tags: RefCounted = null ## GameplayTags (owned tag set lives in `owned`)
var attributes: RefCounted = null ## AttributeSet
var owned: Array = [] ## owned gameplay tags (strings)
var _abilities: Dictionary = {} ## class -> ability def (gas.json shape)
var _effects: Dictionary = {} ## class -> effect def (gas.json shape)
var _active: Array = [] ## active GameplayEffect.Instance list
var _unknown_count: int = 0


## Port-only: _init() Godot _init lifecycle glue; shipped construction is UE CDO/ctor
func _init() -> void:
	tags = TagsScript.new()
	attributes = AttrScript.new()
	attributes.setup({})


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func unknown_count() -> int:
	return _unknown_count + int(tags.unknown_count()) + int(attributes.unknown_count())


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func load_gas_data(payload: Dictionary) -> void:
	_abilities = (payload.get("abilities", {}) as Dictionary).duplicate()
	_effects = (payload.get("effects", {}) as Dictionary).duplicate()
	TagsScript.register_tags(payload.get("tags", {}) as Dictionary)
	var bases: Dictionary = (payload.get("attribute_bases", {}) as Dictionary).duplicate()
	if not bases.is_empty():
		attributes.setup(bases)


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func set_attribute_bases(bases: Dictionary) -> void:
	attributes.setup(bases)


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func add_tag(tag: String) -> void:
	if not owned.has(tag):
		owned.append(tag)


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func remove_tag(tag: String) -> void:
	owned.erase(tag)


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func has_tag(query: String) -> bool:
	return bool(tags.has_tag(owned, query))


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func ability_def(cls: String) -> Dictionary:
	if not _abilities.has(cls):
		_unknown_count += 1
		push_warning("AbilitySystem: unknown ability '" + cls + "' (counted)")
		return {}
	return _abilities[cls] as Dictionary


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func effect_def(cls: String) -> Dictionary:
	if not _effects.has(cls):
		_unknown_count += 1
		push_warning("AbilitySystem: unknown effect '" + cls + "' (counted)")
		return {}
	return _effects[cls] as Dictionary


## Apply an effect definition (gas.json effect row) as an active instance.
## has_duration rows use their authored duration_seconds; MMC rows need
## resolve first (caller passes duration_seconds_override when proven).
## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func apply_effect(cls: String, duration_override: float = -1.0) -> RefCounted:
	var def: Dictionary = effect_def(cls).duplicate()
	if def.is_empty():
		return null
	def["name"] = cls
	if duration_override >= 0.0:
		def["duration_policy"] = "has_duration"
		def["duration_seconds"] = duration_override
	var mods: Array = []
	for m in def.get("modifiers", []) as Array:
		var row: Dictionary = m as Dictionary
		var op: String = str(row.get("op", ""))
		if op == "Multiply" or op == "Multiplicitive":
			op = "Multiply"
		mods.append({
			"attribute": str(row.get("attribute", "")),
			"op": op,
			"value": float(row.get("scalable_value", 0.0)),
		})
	def["modifiers"] = mods
	var inst: RefCounted = EffectScript.make_instance(def)
	_active.append(inst)
	for t in inst.granted_tags:
		add_tag(str(t))
	for g in inst.granted_abilities:
		_grant_ability(str((g as Dictionary).get("ability_class", "")))
	return inst


## Port-only: _grant_ability() port grant glue over save/journal records; no shipped c
func _grant_ability(cls: String) -> void:
	if cls == "":
		return
	# Granted abilities are recorded via AbilityTags of the def when known.
	var def: Dictionary = ability_def(cls)
	for t in def.get("ability_tags", []) as Array:
		add_tag(str(t))


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func active_modifiers() -> Array:
	var out: Array = []
	for inst in _active:
		if not inst.expired:
			out.append_array(inst.modifiers)
	return out


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func attribute_value(attr: String) -> float:
	return float(attributes.current_value(attr, active_modifiers()))


## Try-activate: blocked-tag gate (hierarchical), then cost GE, then
## cooldown GE application. Returns the cooldown instance or null.
## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func try_activate(cls: String) -> RefCounted:
	var def: Dictionary = ability_def(cls)
	if def.is_empty():
		return null
	for blocked in def.get("activation_blocked_tags", []) as Array:
		if has_tag(str(blocked)):
			return null
	var cooldown_tag: String = str(def.get("cooldown_tag", ""))
	if cooldown_tag != "" and has_tag(cooldown_tag):
		return null
	var cost_var: Variant = def.get("cost_effect", null)
	var cost_cls: String = str(cost_var) if cost_var is String else ""
	if cost_cls != "":
		apply_effect(cost_cls)
	var result: RefCounted = null
	var cd_var: Variant = def.get("cooldown_effect", null)
	var cd_cls: String = str(cd_var) if cd_var is String else ""
	if cd_cls != "":
		result = apply_effect(cd_cls)
	for t in def.get("activation_owned_tags", []) as Array:
		add_tag(str(t))
	return result


## Advance all active instances; expired ones drop their granted tags.
## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func tick(delta: float) -> Array:
	var expired_defs: Array = []
	var keep: Array = []
	for inst in _active:
		if bool(inst.tick(delta)):
			expired_defs.append(inst.def_name)
			for t in inst.granted_tags:
				remove_tag(str(t))
		else:
			keep.append(inst)
	_active = keep
	return expired_defs


## Port-only: port UE GAS subset over parse_gas output; engine UAbilitySystemComponent body not
## mirrored 1:1
func active_count() -> int:
	return _active.size()
