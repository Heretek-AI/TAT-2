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
## REAP-MOTION: the cooldown GE instance is the sole dash-cooldown
## authority when gas.json data is loaded (thief _use_dash gates on the
## try_activate result; its dash_cooldown float is only a mirrored
## remaining-seconds readout + no-gas fallback). Stagger MMC stays
## evaluator-only: MMC_StaggerDuration value_without_tag is absent.
## Steam: GA_Dash_C @extracted/json/Gameplay/Defensive/Dash/GA_Dash.json
##   (AbilityTags [Ability.Dash, Ability.CanceledBy.Stagger],
##   blocked [Condition.Negative, Status.Carrying,
##   Status.AbilitiesDisabled], cooldown_tag Cooldown.Dash,
##   CooldownGameplayEffectClass GE_Dash_Cooldown_C, no cost GE class)
## Steam: GE_Dash_Cooldown_C @extracted/json/Gameplay/Defensive/Dash/
##   GE_Dash_Cooldown.json (HasDuration, ScalableFloatMagnitude 10.0,
##   granted tag Cooldown.Dash)

const TagsScript := preload("res://src/core/gas/gameplay_tags.gd")
const AttrScript := preload("res://src/core/gas/attribute_set.gd")
const EffectScript := preload("res://src/core/gas/gameplay_effect.gd")

var tags: RefCounted = null ## GameplayTags (owned tag set lives in `owned`)
var attributes: RefCounted = null ## AttributeSet
var owned: Array = [] ## owned gameplay tags (strings)
var _abilities: Dictionary = {} ## class -> ability def (gas.json shape)
var _effects: Dictionary = {} ## class -> effect def (gas.json shape)
var _active: Array = [] ## active GameplayEffect.Instance list
var _granted_abilities: Array = [] ## GE-granted ability classes (data recorded, no tag semantics invented)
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
	# REAP-MOTION cut: the attribute_bases branch was dead — parse_gas.py
	# never emits that key (dossier §d4/d5), and set_attribute_bases had
	# 0 callers. Attribute bases stay {} until an authored source exists.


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


## Non-counting presence probe (no warning): lets the thief pick its
## single cooldown authority (GAS data present vs float fallback)
## without spurious unknown counts.
## Port-only: port presence probe over gas.json data; no shipped ASC probe
func has_ability_def(cls: String) -> bool:
	return _abilities.has(cls)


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
		# Curve rows are carried verbatim (curve_table/curve_row are the
		# authored magnitude source, e.g. GE_ConsumeStamina_Dodge Additive
		# 1.0 @ CT_StaminaSystem/StaminaPerSecond.Dodge); AttributeSet
		# treats a curve row as STILL_UNVERIFIED, never as the raw float.
		# Steam: GE_ConsumeStamina_Dodge_C @extracted/json/Gameplay/
		#   Abilities/Effects/Stamina/GE_ConsumeStamina_Dodge.json
		mods.append({
			"attribute": str(row.get("attribute", "")),
			"attribute_owner": str(row.get("attribute_owner", "")),
			"op": op,
			"op_raw": str(row.get("op_raw", "")),
			"value": float(row.get("scalable_value", 0.0)),
			"scalable_value": row.get("scalable_value", null),
			"curve_table": str(row.get("curve_table", "")),
			"curve_row": str(row.get("curve_row", "")),
		})
	def["modifiers"] = mods
	var inst: RefCounted = EffectScript.make_instance(def)
	_active.append(inst)
	for t in inst.granted_tags:
		add_tag(str(t))
	for g in inst.granted_abilities:
		_grant_ability(str((g as Dictionary).get("ability_class", "")))
	return inst


## Records a GE-granted ability class as data only. The old tag-copying
## (def AbilityTags -> owned tags) was port-invented semantics with no
## shipped ASC anchor and is cut; no owned-tag effect is claimed here.
## Port-only: _grant_ability() port grant recording glue; shipped grant
##   semantics not dumped (dossier §d5)
func _grant_ability(cls: String) -> void:
	if cls != "" and not _granted_abilities.has(cls):
		_granted_abilities.append(cls)


## Port-only: port granted-ability accessor over recorded GE grants
func has_granted_ability(cls: String) -> bool:
	return _granted_abilities.has(cls)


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


## Remaining seconds of the ability's active cooldown GE instance, or
## -1.0 when the ability/def is unknown (sentinel, checked explicitly).
## 0.0 == no active cooldown instance.
## Steam: cooldown class/seconds per ability def header cites (GA_Dash ->
##   GE_Dash_Cooldown_C 10.0 s @extracted/json/Gameplay/Defensive/Dash/)
func cooldown_remaining(ability_cls: String) -> float:
	if not _abilities.has(ability_cls):
		return -1.0
	var def: Dictionary = _abilities[ability_cls] as Dictionary
	var cd_var: Variant = def.get("cooldown_effect", null)
	var cd_cls: String = str(cd_var) if cd_var is String else ""
	if cd_cls == "":
		return 0.0
	for inst in _active:
		if str(inst.def_name) == cd_cls and not bool(inst.expired):
			return maxf(0.0, float(inst.remaining))
	return 0.0


## Try-activate: blocked-tag gate (hierarchical), then cost GE, then
## cooldown GE application. Returns the cooldown instance or null
## (null == blocked/on-cooldown/unknown — callers must gate on it).
## The gate ORDER is port glue, STILL_UNVERIFIED against any shipped
## ASC body; the fields it reads (blocked tags, cooldown tag/effect,
## cost effect) are authored gas.json rows only.
## Port-only: ordering STILL_UNVERIFIED (dossier §d5); field data Steam
##   per header cites (GA_Dash_C blocked/cooldown rows)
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
