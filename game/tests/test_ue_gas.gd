extends SceneTree
## UE-GAS runtime contract (Depth-1 UE-GAS): tag hierarchy, authored
## modifier order, effect expiry restores base, cooldown blocks
## re-activation, unknown tag/attribute counted. Dash slice is
## dump-proven (GA_Dash + GE_Dash_Cooldown 10.0 s / Cooldown.Dash);
## stagger MMC base is STILL_UNVERIFIED (evaluator returns null).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_ue_gas.gd

const TagsScript := preload("res://src/core/gas/gameplay_tags.gd")
const AttrScript := preload("res://src/core/gas/attribute_set.gd")
const EffectScript := preload("res://src/core/gas/gameplay_effect.gd")
const ASCScript := preload("res://src/core/gas/ability_system.gd")

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	await process_frame
	# --- Tag hierarchy: child implies parent (authored fixture) ---
	TagsScript.reset_unknown_count()
	var owned: Array = ["Status.Carrying", "Ability.Dash.Active", "Cooldown.Dash"]
	_check(bool(TagsScript.has_tag(owned, "Status")),
		"child Status.Carrying implies Status", "Status parent miss")
	_check(bool(TagsScript.has_tag(owned, "Ability.Dash")),
		"Ability.Dash.Active implies Ability.Dash", "dash parent miss")
	_check(bool(TagsScript.has_tag(owned, "Cooldown")),
		"Cooldown.Dash implies Cooldown", "cooldown parent miss")
	_check(not bool(TagsScript.has_tag(owned, "Ability.Wire")),
		"unowned Ability.Wire is false", "spurious Ability.Wire true")
	var expanded: Array = TagsScript.expand("Ability.Dash.Active")
	_check(expanded == ["Ability.Dash.Active", "Ability.Dash", "Ability"],
		"expand chain ordered", "expand=%s" % str(expanded))
	# Unknown tag query counted (registry empty -> well-formed accepted;
	# register the fixture census so a bogus tag is unknown).
	TagsScript.register_tags({
		"Status": {}, "Status.Carrying": {}, "Ability": {},
		"Ability.Dash": {}, "Ability.Dash.Active": {},
		"Cooldown": {}, "Cooldown.Dash": {},
	})
	var before_unknown: int = TagsScript.unknown_count()
	var _bogus: bool = bool(TagsScript.has_tag(owned, "Bogus.Tag"))
	_check(TagsScript.unknown_count() == before_unknown + 1,
		"unknown tag query counted", "unknown=%d" % TagsScript.unknown_count())

	# --- AttributeSet: authored order arithmetic + mutation check ---
	var attrs = AttrScript.new()
	attrs.setup({ "Health": 100.0, "Stamina": 260.0 })
	# Authored order fixture: Additive +50, Multiply x1.5 (UE aggregation:
	# multiply bucket applies before additive sum in this runtime's
	# documented order — see attribute_set.gd). Expected: 100*1.5 + 50.
	var mods: Array = [
		{ "attribute": "Health", "op": "Additive", "value": 50.0 },
		{ "attribute": "Health", "op": "Multiply", "value": 1.5 },
	]
	var got: float = float(attrs.current_value("Health", mods))
	_check(is_equal_approx(got, 200.0),
		"modifier aggregation 100*1.5+50=200", "got=%f want 200" % got)
	# Mutation: flipping bucket order must CHANGE the result (discriminating).
	var flipped: float = (100.0 + 50.0) * 1.5
	_check(not is_equal_approx(flipped, got),
		"order-flip mutation discriminates (225 != 200)", "flipped=%f got=%f" % [flipped, got])
	# Override last-wins over base before other buckets.
	var with_override: Array = [
		{ "attribute": "Health", "op": "Override", "value": 300.0 },
		{ "attribute": "Health", "op": "Additive", "value": 10.0 },
	]
	_check(is_equal_approx(float(attrs.current_value("Health", with_override)), 310.0),
		"override 300 + additive 10 = 310", "override arithmetic wrong")
	# Unknown attribute counted.
	var unk_before: int = attrs.unknown_count()
	var _u: float = float(attrs.current_value("NoSuchAttr", []))
	_check(attrs.unknown_count() == unk_before + 1,
		"unknown attribute counted", "unknown=%d" % attrs.unknown_count())

	# --- AbilitySystem dash slice (dump-proven row) ---
	var payload: Dictionary = {
		"tags": {
			"Status": {}, "Status.Carrying": {}, "Status.AbilitiesDisabled": {},
			"Condition": {}, "Condition.Negative": {},
			"Ability": {}, "Ability.Dash": {}, "Ability.Dash.Active": {},
			"Ability.CanceledBy": {}, "Ability.CanceledBy.Stagger": {},
			"Cooldown": {}, "Cooldown.Dash": {},
		},
		"abilities": {
			"GA_Dash_C": {
				"ability_tags": ["Ability.Dash", "Ability.CanceledBy.Stagger"],
				"activation_blocked_tags": [
					"Condition.Negative", "Status.Carrying",
					"Status.AbilitiesDisabled"],
				"activation_owned_tags": ["Ability.Dash.Active"],
				"cooldown_effect": "GE_Dash_Cooldown_C",
				"cooldown_tag": "Cooldown.Dash",
				"cost_effect": null,
			},
		},
		"effects": {
			"GE_Dash_Cooldown_C": {
				"duration_policy": "has_duration",
				"duration_seconds": 10.0,
				"granted_tags": ["Cooldown.Dash"],
				"granted_abilities": [],
				"modifiers": [],
			},
			"GE_Test_HealthBuff": {
				"duration_policy": "has_duration",
				"duration_seconds": 2.0,
				"granted_tags": [],
				"granted_abilities": [],
				"modifiers": [
					{"attribute": "Health", "op": "Additive",
					"scalable_value": 40.0},
				],
			},
		},
		"attribute_bases": { "Health": 100.0 },
	}
	var asc = ASCScript.new()
	asc.load_gas_data(payload)
	# Blocked gate: carrying blocks dash (hierarchical Status.Carrying).
	asc.add_tag("Status.Carrying")
	_check(asc.try_activate("GA_Dash_C") == null,
		"Status.Carrying blocks GA_Dash", "dash activated while carrying")
	asc.remove_tag("Status.Carrying")
	var cd = asc.try_activate("GA_Dash_C")
	_check(cd != null, "GA_Dash activates when clear", "dash refused when clear")
	_check(bool(asc.has_tag("Cooldown.Dash")),
		"cooldown GE grants Cooldown.Dash", "cooldown tag missing")
	_check(bool(asc.has_tag("Cooldown")),
		"Cooldown.Dash implies Cooldown in ASC", "cooldown parent miss in ASC")
	# Cooldown blocks re-activation until expiry.
	_check(asc.try_activate("GA_Dash_C") == null,
		"cooldown blocks re-activation", "re-activated during cooldown")
	asc.tick(10.0)
	_check(not bool(asc.has_tag("Cooldown.Dash")),
		"cooldown tag removed at expiry", "cooldown tag lingered")
	_check(asc.try_activate("GA_Dash_C") != null,
		"dash usable again after expiry", "dash still blocked after expiry")
	asc.tick(10.0)
	# Effect expiry restores base attribute value.
	asc.apply_effect("GE_Test_HealthBuff")
	_check(is_equal_approx(float(asc.attribute_value("Health")), 140.0),
		"buffed Health 140", "got=%f" % float(asc.attribute_value("Health")))
	asc.tick(2.0)
	_check(is_equal_approx(float(asc.attribute_value("Health")), 100.0),
		"expiry restores base 100", "got=%f" % float(asc.attribute_value("Health")))
	# Unknown ability counted.
	var asc_unk_before: int = asc.unknown_count()
	var _none = asc.try_activate("GA_NoSuch_C")
	_check(asc.unknown_count() > asc_unk_before,
		"unknown ability counted", "unknown=%d" % asc.unknown_count())

	# --- Stagger MMC: tag branch resolves, base branch STILL_UNVERIFIED ---
	var stagger_def: Dictionary = {
		"duration_mmc": {"calculation_class": "MMC_StaggerDuration_C",
			"coefficient": 1.5},
	}
	var mmc: Dictionary = {"tag_to_check": "Status.Crouching",
		"value_with_tag": 0.7, "value_without_tag": null}
	var crouched: Variant = EffectScript.resolve_mmc_duration(
		stagger_def, mmc, true)
	_check(crouched is float and is_equal_approx(float(crouched), 0.7 * 1.5),
		"MMC crouched 0.7 x 1.5 resolves", "crouched=%s" % str(crouched))
	var standing: Variant = EffectScript.resolve_mmc_duration(
		stagger_def, mmc, false)
	_check(standing == null,
		"MMC standing base STILL_UNVERIFIED (null, no invention)",
		"standing=%s" % str(standing))

	_finish()


func _finish() -> void:
	print("UE_GAS_SUMMARY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)
