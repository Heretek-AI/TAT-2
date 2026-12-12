extends RefCounted
## Drowsy Sleep utility evaluator (T02-05) -- `UBS_Drowsy_Neutral` /
## `UBE_Drowsy_Sleep` / `UB_Drowsy_Sleep`.
##
## Shipped chain (all field-verbatim from extracted JSON):
##   * Consumer LIVE: `DA_Escalation_Drowsy` injects `UBS_Drowsy_Neutral` on
##     `AI.UtilitySystem.InjectionTags.Neutral` via its
##     `TATEscalationModifier_Behaviors` (BehaviorInjectionTag /
##     BehaviorsToAdd), mapped `Drowsy -> DA_Escalation_Drowsy` in
##     `AIC_GuardBase.json` (EscalationModifierDataAssets, index of
##     `DA_Escalation_Drowsy` ~51617) and `AIC_Civilian.json` (~26617).
##     DELETE of the UBS chain is therefore refused; this evaluator is the
##     missing consumer half.
##   * `UBS_Drowsy_Neutral` Behavior "Sleep": Weight 20.0, MomentumBonus 0.2,
##     Behavior `UB_Drowsy_Sleep_C` (Ability Class `GA_Drowsy_Asleep_C`),
##     Evaluator `UBE_Drowsy_Sleep`.
##   * `UBE_Drowsy_Sleep` TargetingFlags 1, two enabled considerations, both
##     `EConsiderationEvaluationCondition::EvaluateBoth` with
##     `RC_BoolIsFalse` (linear 0->0.99999994, 1->2.6e-08, i.e. bool->score):
##       1. "Am I not Dead/Unconcious?" --
##          ConsiderationInput_HasGameplayTag `Condition.Negative`, so the
##          score is ~1 while NOT dead/unconscious and ~0 when tagged.
##       2. "Is ability on cooldown?" --
##          ConsiderationInput_IsOnCooldown `AI.Escalation.Drowsy.Asleep.Cooldown`,
##          score ~1 while the cooldown tag is absent.
##   * `GA_Drowsy_Asleep_C` CooldownGameplayEffectClass =
##     `GE_State_Drowsy_Asleep_Cooldown_C`: HasDuration 15.0 s granting
##     `AI.Escalation.Drowsy.Asleep.Cooldown`. The operative 15 s is this
##     cooldown GE; `GE_State_Drowsy_Asleep` is Infinite with magnitude 15.0
##     inert (duration policy Infinite), granting
##     `AI.Status.Escalation.Drowsy.Asleep`.
##
## Scoring: UE utility product form (considerations multiply; the shipped
## TITLE order is HasTag then IsOnCooldown and both curves are the same
## RC_BoolIsFalse). `score = RC_BoolIsFalse(has_negative_tag) *
## RC_BoolIsFalse(on_cooldown)`. `weighted_score = WEIGHT * score +
## MOMENTUM_BONUS` when the behavior is the incumbent (momentum is additive
## under both common utility forms here; with a single authored behavior the
## distinction is unobservable -- STILL_UNVERIFIED for multi-behavior sets).
## Hard gates in the port: KNOCKED_OUT carries `Condition.Negative`
## (Unconscious) in the shipped tag law, and a KO guard never re-sleeps.
##
## Blockers (exact, not invented around):
##   * No shipped transition data enters a *conscious* Drowsy escalation
##     state: only the KO path maps to the Drowsy row. Who grants
##     `GE_State_Drowsy` to a conscious guard is STILL_UNVERIFIED (needs the
##     escalation grantor trace). Until then this evaluator gates re-sleep
##     after KO recovery and reports `should_sleep` only for a conscious
##     (non-KO) guard whose cooldown has expired -- it never puts a guard
##     to sleep by itself.
##   * The native utility combine law (product vs min vs weighted sum) has no
##     decompiled body in the dumps; product is used and flagged above.

## Steam: UtilityBehaviorSet UBS_Drowsy_Neutral Behaviors[0] Sleep Weight/MomentumBonus
## (extracted/json/AI/Escalation/Drowsy/UBS_Drowsy_Neutral.json:9-22)
const WEIGHT: float = 20.0
## Steam: UtilityBehaviorSet UBS_Drowsy_Neutral Behaviors[0].MomentumBonus
## (extracted/json/AI/Escalation/Drowsy/UBS_Drowsy_Neutral.json:9-22)
const MOMENTUM_BONUS: float = 0.2
## Steam: GE_State_Drowsy_Asleep_Cooldown DurationMagnitude HasDuration 15.0
## (extracted/json/AI/Escalation/Drowsy/GE_State_Drowsy_Asleep_Cooldown.json)
const COOLDOWN_S: float = 15.0
## Steam: UBE_Drowsy_Sleep ConsiderationInput_IsOnCooldown cooldownTags[0]
## (extracted/json/AI/Escalation/Drowsy/UBE_Drowsy_Sleep.json)
const COOLDOWN_TAG: String = "AI.Escalation.Drowsy.Asleep.Cooldown"
## Steam: UBE_Drowsy_Sleep ConsiderationInput_HasGameplayTag GameplayTag
## (extracted/json/AI/Escalation/Drowsy/UBE_Drowsy_Sleep.json)
const NEGATIVE_TAG: String = "Condition.Negative"
## Steam: DA_Escalation_Drowsy TATEscalationModifier_Behaviors BehaviorInjectionTag
## (extracted/json/AI/Escalation/Drowsy/DA_Escalation_Drowsy.json)
const INJECTION_TAG: String = "AI.UtilitySystem.InjectionTags.Neutral"
const DEFAULT_INCUMBENT := "Sleep"

var _cooldown_left_s: float = 0.0
var _incumbent: String = ""


## Steam: ResponseCurve RC_BoolIsFalse FloatCurve keys
## (extracted/json/AI/Utility/ResponseCurves/RC_BoolIsFalse.json)
static func rc_bool_is_false(value: bool) -> float:
	# Authored keys: t=0 -> 0.99999994, t=1 -> 2.625325E-08 (linear).
	return 2.625325e-08 if value else 0.99999994


## Steam: UtilityStateEvaluator UBE_Drowsy_Sleep Considerations[0..1]
## (extracted/json/AI/Escalation/Drowsy/UBE_Drowsy_Sleep.json)
static func sleep_score(has_negative_tag: bool, on_cooldown: bool) -> float:
	return rc_bool_is_false(has_negative_tag) * rc_bool_is_false(on_cooldown)


## Steam: UtilityBehaviorSet UBS_Drowsy_Neutral Behaviors[0]
## (extracted/json/AI/Escalation/Drowsy/UBS_Drowsy_Neutral.json:9-22) -- weighted = Weight * score
## (+ MomentumBonus when incumbent)
static func weighted_score(score: float, is_incumbent: bool = false) -> float:
	var out: float = WEIGHT * score
	if is_incumbent:
		out += MOMENTUM_BONUS
	return out


## Port-only: port-local cooldown timer getter; authored 15 s duration is
## marked at COOLDOWN_S (GE_State_Drowsy_Asleep_Cooldown).
func cooldown_left_s() -> float:
	return _cooldown_left_s


## Port-only: port-local cooldown-state predicate feeding the UBE_Drowsy_Sleep
## IsOnCooldown consideration.
func on_cooldown() -> bool:
	return _cooldown_left_s > 0.0


## Start the authored cooldown (GE_State_Drowsy_Asleep_Cooldown, 15 s).
## Called when the Sleep ability ends (here: KO recovery).
## Steam: GE_State_Drowsy_Asleep_Cooldown HasDuration 15.0
## (extracted/json/AI/Escalation/Drowsy/GE_State_Drowsy_Asleep_Cooldown.json)
func start_cooldown() -> void:
	_cooldown_left_s = COOLDOWN_S


## Port-only: port-local cooldown timer reset.
func clear_cooldown() -> void:
	_cooldown_left_s = 0.0


## Port-only: port-local cooldown timer decrement.
func tick(delta_s: float) -> void:
	if delta_s > 0.0:
		_cooldown_left_s = maxf(0.0, _cooldown_left_s - delta_s)


## Port-only: port-local incumbent-behavior state setter (Sleep momentum).
func set_incumbent(name: String) -> void:
	_incumbent = name


## Port-only: port-local incumbent-behavior state getter.
func incumbent() -> String:
	return _incumbent


## Full decision for the Sleep behavior. `is_conscious` is the port's
## Condition.Negative/Unconscious input: a KNOCKED_OUT guard carries the
## negative tag and must score ~0; a conscious guard scores ~1 off cooldown.
## Returns {score, weighted, should_sleep, on_cooldown, behavior}.
## Steam: UB_Drowsy_Sleep_C Ability Class GA_Drowsy_Asleep_C
## (extracted/json/AI/Escalation/Drowsy/UB_Drowsy_Sleep.json CDO)
func evaluate(is_conscious: bool) -> Dictionary:
	var has_negative: bool = not is_conscious
	var score: float = sleep_score(has_negative, on_cooldown())
	var is_inc: bool = _incumbent == DEFAULT_INCUMBENT
	return {
		"score": score,
		"weighted": weighted_score(score, is_inc),
		"should_sleep": is_conscious and not on_cooldown() and score > 0.5,
		"on_cooldown": on_cooldown(),
		"behavior": DEFAULT_INCUMBENT,
		"weight": WEIGHT,
		"momentum_bonus": MOMENTUM_BONUS,
		"cooldown_s": COOLDOWN_S,
	}
