class_name GameplayEffect
extends RefCounted
## One authored GE definition -> active instance (Depth-1 UE-GAS).
## Duration policies present in the dump only: has_duration (50 rows),
## infinite (75), instant/null elsewhere. Rows with no authored policy
## are NEVER given an invented duration: they stay policy="" and tick()
## never expires them (fail-closed, counted by the producer).
##
## Instance lifecycle: apply -> tick(delta) decrements remaining;
## expiry removes granted tags + modifiers and restores the base value
## (AttributeSet re-evaluates from base, so restore is structural).


## Port-only: port UE GAS GE-instance subset over parse_gas output; engine body not mirrored 1:1
static func make_instance(def: Dictionary) -> Instance:
	var inst := Instance.new()
	inst.def_name = str(def.get("name", ""))
	var policy_var: Variant = def.get("duration_policy", null)
	inst.policy = str(policy_var) if policy_var is String else ""
	var secs: Variant = def.get("duration_seconds", null)
	if inst.policy == "has_duration" and (secs is float or secs is int):
		inst.remaining = float(secs)
	inst.granted_tags = (def.get("granted_tags", []) as Array).duplicate()
	inst.modifiers = (def.get("modifiers", []) as Array).duplicate()
	inst.granted_abilities = (def.get("granted_abilities", []) as Array).duplicate()
	return inst


## MMC duration resolution for GE_CauseStagger_Base-shaped defs.
## Returns null (STILL_UNVERIFIED) when the MMC base magnitude is absent
## from the dump — the tag-present branch still resolves (0.7 x coefficient).
## Port-only: port UE GAS GE-instance subset over parse_gas output; engine body not mirrored 1:1
static func resolve_mmc_duration(
		def: Dictionary, mmc: Dictionary, target_has_tag: bool) -> Variant:
	var block: Dictionary = def.get("duration_mmc", {}) as Dictionary
	if block.is_empty():
		return null
	var coeff: float = float(block.get("coefficient", 1.0))
	var base: Variant = mmc.get(
		"value_with_tag" if target_has_tag else "value_without_tag", null)
	if base == null:
		return null
	return float(base) * coeff


class Instance:
	extends RefCounted
	var def_name: String = ""
	var policy: String = "" ## "" = unauthored (never expires, counted)
	var remaining: float = -1.0 ## seconds; -1 = infinite/unauthored
	var granted_tags: Array = []
	var modifiers: Array = []
	var granted_abilities: Array = []
	var expired: bool = false

	## Port-only: tick port glue helper; no shipped UFunction counterpart verified
	func tick(delta: float) -> bool:
		## Returns true exactly on the tick that expires the instance.
		if expired or policy != "has_duration":
			return false
		remaining -= delta
		if remaining <= 0.0:
			expired = true
			return true
		return false
