extends RefCounted
## Guard melee combo-step consumer for `DA_CombatCombos` (T02-04).
##
## Data: `res://data/generated/gameplay/guard_combat.json`
## (`tat2.guard_combat/1`, produced by `tools/parse_guard_combat.py` from
## `extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json`):
## 3 identical rows `{combo_name "L L", ability_tags
## [Ability.Melee.Attack.Light, Ability.Melee.Attack.Light]}`.
##
## Producer/consumer wiring (the pre-T02-04 state had neither: grep
## `CombatCombo|DA_CombatCombos|Ability.Melee` over `game/src` = 0, so a
## future distinct combo row would be silently ignored). This module is the
## minimal honest consumer with the bounded scope approved for Wave-2:
##   * load the producer JSON (fail-soft to the authored fallback below when
##     the file is missing -- the shipped rows are all identical, so the
##     fallback is field-equal, never an invention);
##   * `next_tag()` returns the authored ability tag for the current step,
##     then advances the step (wrapping at the row length).
##
## Honest limits (STILL_UNVERIFIED, not a port decision):
##   * row *selection* among the 3 identical rows is unproven in the shipped
##     binary -- row index is fixed at 0, `combo_row_for_step()` is kept for
##     the future closer. While every row/step is the same Light tag this is
##     behaviourally a no-op, which is exactly why it is safe to wire now.
##   * no Heavy/Finisher tag exists in the shipped asset (3x "L L" only), so
##     `is_light()` refuses every other tag instead of inventing a hit.
##   * step sequencing does not cancel the swing: the authored CombatHitbox
##     window (0.920-1.170 s of the 2.133 s club swing, RE-F-06/RE-F-12 in
##     guard_ai.gd) still owns contact; this only names the step's tag.
##
## ## Steam: TATAICombatCombosAsset DA_CombatCombos Combos[]
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json:9-43)

const DATA_PATH := "res://data/generated/gameplay/guard_combat.json"
const SCHEMA := "tat2.guard_combat/1"
const FALLBACK_TAG := "Ability.Melee.Attack.Light"
const FALLBACK_NAME := "L L"
const FALLBACK_ROW: Dictionary = {
	"combo_name": FALLBACK_NAME,
	"ability_tags": [FALLBACK_TAG, FALLBACK_TAG],
}

var _rows: Array = []
var _loaded: bool = false
var _step: int = 0
var _row_index: int = 0


## Steam: TATAICombatCombosAsset DA_CombatCombos Combos[0].AbilityTags[step]
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json:9-43)
static func fallback_tag() -> String:
	return FALLBACK_TAG


## Steam: TATAICombatCombosAsset DA_CombatCombos Combos
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json:9-43)
static func fallback_rows() -> Array:
	return [FALLBACK_ROW.duplicate(true), FALLBACK_ROW.duplicate(true), FALLBACK_ROW.duplicate(true)]


## Load the producer JSON once; a missing/corrupt file keeps the authored
## fallback (field-equal to the shipped rows) instead of breaking melee.
## Steam: DA_CombatCombos Combos rows via port producer JSON
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json)
func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_rows = fallback_rows()
	if not FileAccess.file_exists(DATA_PATH):
		return
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	var payload: Dictionary = parsed as Dictionary
	if str(payload.get("schema", "")) != SCHEMA:
		return
	var combos: Array = payload.get("combos", []) as Array
	if combos.is_empty():
		return
	var rows: Array = []
	for combo_v: Variant in combos:
		if not (combo_v is Dictionary):
			continue
		var combo: Dictionary = combo_v as Dictionary
		var tags: Array = combo.get("ability_tags", []) as Array
		if tags.is_empty():
			continue
		var clean: Array[String] = []
		for t: Variant in tags:
			clean.append(str(t))
		rows.append({ "combo_name": str(combo.get("combo_name", "")), "ability_tags": clean })
	if not rows.is_empty():
		_rows = rows


## Shipped rows (3), or the authored fallback when the producer file is absent.
## Steam: DA_CombatCombos Combos[]
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json)
func rows() -> Array:
	ensure_loaded()
	return _rows


## Current step index inside the active row (0-based).
## Port-only: accessor for port combo step index
func step() -> int:
	return _step


## Active combo row index. Selection among identical rows is STILL_UNVERIFIED;
## fixed at 0 until a shipped-binary closer proves the law (see header).
## Port-only: accessor; row selection STILL_UNVERIFIED, fixed at 0
func row_index() -> int:
	return _row_index


## Authored ability tag for `step_index` in `row` ("" when out of range).
## Steam: DA_CombatCombos Combos[].AbilityTags[step_index]
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json)
static func tag_at(row: Dictionary, step_index: int) -> String:
	var tags: Array = row.get("ability_tags", []) as Array
	if step_index < 0 or step_index >= tags.size():
		return ""
	return str(tags[step_index])


## Only the authored Light tag is a valid shipped melee step today.
## Port-only: port guard predicate accepting only the authored Light tag
static func is_light(tag: String) -> bool:
	return tag == FALLBACK_TAG


## Next authored tag in sequence, then advance (wrapping at the row length).
## Returns the fallback Light tag when no row is loaded.
## Steam: DA_CombatCombos Combos[row].AbilityTags[step] sequential
## (extracted/json/AI/Utility/Behaviors/Combat/DA_CombatCombos.json)
func next_tag() -> String:
	ensure_loaded()
	if _rows.is_empty():
		return FALLBACK_TAG
	var row: Dictionary = _rows[_row_index % _rows.size()] as Dictionary
	var tags: Array = row.get("ability_tags", []) as Array
	if tags.is_empty():
		return FALLBACK_TAG
	var tag: String = str(tags[_step % tags.size()])
	_step = (_step + 1) % tags.size()
	return tag


## Reset sequencing (leaving combat / KO). Row stays 0: selection unproven.
## Steam: UTATAICombatComponent::ResetCombo (TAT.hpp:8035)
func reset() -> void:
	_step = 0
	_row_index = 0
