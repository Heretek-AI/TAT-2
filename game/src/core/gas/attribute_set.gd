class_name AttributeSet
extends RefCounted
## UE AttributeSet (Depth-1 UE-GAS): authored base values plus effect
## modifiers applied in the order AS AUTHORED in the GE modifier list.
## Modifier ops are the dump ops verbatim: Override / Additive /
## Multiplicitive (dump spelling) / MultiplyCompound / Division.
## Unknown attribute -> counted warning, value untouched.
## Aggregation order inside one attribute: Override last-wins in authored
## order over the base, then Additive sum, then Multiply product, then
## MultiplyCompound, then Division — UE's GameplayEffect aggregation.
## The dash slice has no modifiers (cooldown GE only), so order is only
## exercised by the fixture test with authored-shaped rows.

const OP_OVERRIDE: String = "Override"
const OP_ADDITIVE: String = "Additive"
const OP_MULTIPLY: String = "Multiply"
const OP_MULTIPLY_COMPOUND: String = "MultiplyCompound"
const OP_DIVISION: String = "Division"

var _base: Dictionary = {}
var _unknown_count: int = 0


## Port-only: port UE GAS AttributeSet subset over parse_gas output; engine body not mirrored 1:1
func unknown_count() -> int:
	return _unknown_count


## bases: {attribute_name: float} authored values only (e.g. CT_PlayerStats
## BaseHealth level-1 key = 300.0; never invented here).
## Port-only: port UE GAS AttributeSet subset over parse_gas output; engine body not mirrored 1:1
func setup(bases: Dictionary) -> void:
	_base = bases.duplicate()


## Port-only: port UE GAS AttributeSet subset over parse_gas output; engine body not mirrored 1:1
func has_attribute(attr: String) -> bool:
	return _base.has(attr)


## Port-only: port UE GAS AttributeSet subset over parse_gas output; engine body not mirrored 1:1
func base_value(attr: String) -> float:
	if not _base.has(attr):
		_unknown_count += 1
		push_warning("AttributeSet: unknown attribute base '" + attr + "' (counted)")
		return 0.0
	return float(_base[attr])


## modifiers: authored rows {attribute, op, value} in GE list order.
## active instances are re-evaluated from base each call (expiry restores).
## Port-only: port UE GAS AttributeSet subset over parse_gas output; engine body not mirrored 1:1
func current_value(attr: String, modifiers: Array) -> float:
	if not _base.has(attr) and not _has_modifier(modifiers, attr):
		_unknown_count += 1
		push_warning("AttributeSet: unknown attribute '" + attr + "' (counted)")
		return 0.0
	var result: float = float(_base.get(attr, 0.0))
	# UE aggregation buckets; within a bucket authored order is preserved.
	var override_val: Variant = null
	var additive_sum: float = 0.0
	var multiply_prod: float = 1.0
	var compound_prod: float = 1.0
	var division_prod: float = 1.0
	var seen: bool = false
	for m in modifiers:
		var row: Dictionary = m as Dictionary
		if str(row.get("attribute", "")) != attr:
			continue
		# Curve magnitudes are STILL_UNVERIFIED in the port (the curve
		# table/row is carried verbatim by apply_effect, e.g.
		# CT_StaminaSystem/StaminaPerSecond.Dodge): never fold the raw
		# scalable_value in as if it were the curve result.
		# Steam: GE_ConsumeStamina_Dodge_C curve row @extracted/json/
		#   Gameplay/Abilities/Effects/Stamina/GE_ConsumeStamina_Dodge.json
		if str(row.get("curve_row", "")) != "" or str(row.get("curve_table", "")) != "":
			_unknown_count += 1
			push_warning(
				"AttributeSet: curve modifier '" + str(row.get("curve_table", ""))
				+ "/" + str(row.get("curve_row", "")) + "' STILL_UNVERIFIED (counted, skipped)")
			continue
		seen = true
		var v: float = float(row.get("value", 0.0))
		match str(row.get("op", "")):
			OP_OVERRIDE:
				override_val = v # last authored Override wins over bucket below
			OP_ADDITIVE:
				additive_sum += v
			OP_MULTIPLY:
				multiply_prod *= v
			OP_MULTIPLY_COMPOUND:
				compound_prod *= v
			OP_DIVISION:
				division_prod *= v
			_:
				_unknown_count += 1
				push_warning(
					"AttributeSet: unknown modifier op '" + str(row.get("op", ""))
					+ "' for '" + attr + "' (counted)")
	if not seen:
		return result
	if override_val != null:
		result = float(override_val)
	result *= multiply_prod
	result += additive_sum
	result *= compound_prod
	if not is_zero_approx(division_prod):
		result /= division_prod
	return result


## Port-only: _has_modifier() port accessor/predicate glue; no shipped counterpart
func _has_modifier(modifiers: Array, attr: String) -> bool:
	for m in modifiers:
		if str((m as Dictionary).get("attribute", "")) == attr:
			return true
	return false
