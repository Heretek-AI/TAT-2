class_name LockpickTable
extends RefCounted
## Sprint Wave-4 W4: lockpick table statics extracted from the dormant
## lockable_door.gd door class (never spawned -- mission_controller spawns
## only SwingingDoorScript). The door INSTANCE behaviour (88deg/0.35s swing)
## is REFUTED by native RE (appendix_native_door: 90deg/0.4s) and deleted
## with the class; these statics are LIVE (loot_container / swinging_door
## lockpick minigame + jam damage consume them).

const INTERACTABLES_PATH := "res://data/generated/gameplay/interactables.json"
## Steam: CurveTable CT_LockpickDamage DamageByLockLevel
## (extracted/json/Gameplay/Tuning/CT_LockpickDamage.json): keys
## 1..4 = 5/10/20/40 with Pre/PostInfinityExtrap = RCCE_Constant, so curve
## eval clamps outside the authored range: eval(0) = 5, eval(5) = eval(6) =
## 40. The old Lv5/6 = 80/160 doubling was invented and is deleted; the
## generated jam_damage_by_lock_level (keys 1..4) wins whenever present.
const FALLBACK_JAM_DAMAGE := { 1: 5.0, 2: 10.0, 3: 20.0, 4: 40.0, 5: 40.0, 6: 40.0 }
## Authored door cap: BP_SwingingDoor._lockConfig.MaxLockLevel (produced into
## interactables.json doors.max_lock_level). W9-P2 B2 port decision: the dump
## has no per-instance `LockLevel`, so a record's level is its authored
## `_lockConfig.MaxLockLevel` cap clamped by this table (cap-as-level). The
## key-only door class is excluded from authored locks entirely
## (`CanBeLockpicked == false`: BP_VaultDoor_Sliding_C and the Res/FTUE
## apartment doorway) because the port ships no key inventory; see
## `swinging_door.configure` and build/qa/w9/b2-impl.md.
const FALLBACK_MAX_LOCK_LEVEL := 4
## GA_Lockpick.distance_before_cancel fallback (200 cm).
const FALLBACK_CANCEL_DISTANCE_CM := 200.0
## Steam: UTATLockpickMinigameVariationDataAsset::
## GetLockpickMinigameVariationForComplexityLevel (TAT.hpp:10713; exec stub
## @0x145093fb0, string VA 0x1481bd0b0; Ghidra batch t05): native scan
## returns the FIRST Variations entry with DifficultyLevel ==
## complexityLevel (identity level->difficulty, no offset, no rotation).
## The facade below mirrors that; variant_index is retained for call-site
## compat and ignored.
## Past this pivot yaw the open leaf must not block the doorway.
const OPEN_DISABLE_DEG: float = 70.0

static var _interactables: Dictionary = {}


## Steam: UTATLockpickMinigameVariationDataAsset::GetLockpickMinigameVariationForComplexityLevel
## (TAT.hpp:10709)
static func lockpick_table() -> Dictionary:
	if _interactables.is_empty():
		var data: Variant = null
		if FileAccess.file_exists(INTERACTABLES_PATH):
			var f: FileAccess = FileAccess.open(INTERACTABLES_PATH, FileAccess.READ)
			if f != null:
				data = JSON.parse_string(f.get_as_text())
		if data is Dictionary and (data as Dictionary).has("lockpick"):
			_interactables = (data as Dictionary)["lockpick"]
	return _interactables


## Steam: UTATLockpickMinigameVariationDataAsset::GetLockpickMinigameVariationForComplexityLevel
## (TAT.hpp:10709)
static func table_max_lock_level() -> int:
	var doors: Variant = _doors_section()
	return int(doors.get("max_lock_level", FALLBACK_MAX_LOCK_LEVEL))


## Authored lockpick cancel radius in metres (GA_Lockpick
## `distance_before_cancel` = 200 cm). Walking further than this from the lock
## cancels the minigame; the shipped rule is absent from the HUD, so the lock
## owner enforces it (swinging_door / loot_container `_process`).
## Port-only: lockpick_cancel_distance_m() port glue - no shipped UFunction counterpart verified;
## behaviour anchor in file header
static func lockpick_cancel_distance_m() -> float:
	var cm_v: Variant = lockpick_table().get("distance_before_cancel", FALLBACK_CANCEL_DISTANCE_CM)
	var cm: float = float(cm_v) if cm_v is int or cm_v is float else FALLBACK_CANCEL_DISTANCE_CM
	return maxf(cm, 1.0) / 100.0


static func _doors_section() -> Dictionary:
	var data: Variant = null
	if FileAccess.file_exists(INTERACTABLES_PATH):
		var f: FileAccess = FileAccess.open(INTERACTABLES_PATH, FileAccess.READ)
		if f != null:
			data = JSON.parse_string(f.get_as_text())
	if data is Dictionary and (data as Dictionary).has("doors"):
		var doors: Variant = (data as Dictionary)["doors"]
		if doors is Dictionary:
			return doors
	return {}


## Steam: GA_Lockpick JamDamage curve CT_LockpickDamage/DamageByLockLevel
## (extracted/json/Gameplay/Interactables/Locks/GA_Lockpick.json CDO;
## CT_LockpickDamage.json keys 1..4 = 5/10/20/40, RCCE_Constant extrap):
## outside 1..4 the curve holds the nearest key value (0 -> 5, 5/6 -> 40).
static func jam_damage_for_level(lock_level: int) -> float:
	var per_level: Variant = lockpick_table().get("jam_damage_by_lock_level", {})
	if per_level is Dictionary and (per_level as Dictionary).has(str(lock_level)):
		return float((per_level as Dictionary)[str(lock_level)])
	return float(FALLBACK_JAM_DAMAGE.get(clampi(lock_level, 1, 6), 5.0))


## Steam: UTATLockpickMinigameVariationDataAsset::
## GetLockpickMinigameVariationForComplexityLevel @0x145093fb0
## (TAT.hpp:10713; DA_LockpickMinigameVariations DifficultyLevel 0..5 x4,
## extracted/json/Gameplay/Interactables/Locks/DA_LockpickMinigameVariations.json).
## Native semantics (Ghidra batch t05, FUN_145093fb0): linear scan of
## Variations at DA+0x30, first entry with DifficultyLevel ==
## complexityLevel is copied out and the function returns; no match ->
## false. Identity offset (complexityLevel == lock level, clamped to the
## authored 0..5 band); the old facade lvl-1 split vs HUD lvl was wrong.
## Steam: UTATLockpickMinigameVariationDataAsset::GetLockpickMinigameVariationForComplexityLevel
## (TAT.hpp:10709)
static func minigame_variation_for_level(p_lock_level: int, _variant_index: int = 0) -> Dictionary:
	var lvl: int = clampi(p_lock_level, 0, 5)
	var variations: Variant = lockpick_table().get("variations_by_difficulty", {})
	if variations is Dictionary:
		var diff_variants: Variant = (variations as Dictionary).get(str(lvl), [])
		if diff_variants is Array and not (diff_variants as Array).is_empty():
			var chosen: Variant = (diff_variants as Array)[0]
			if chosen is Dictionary:
				return (chosen as Dictionary).duplicate(true)
	return {}


## All tracks of the first-match variation, in authored order. Shipped
## sequencing is multi-track (GA_Lockpick OnNewTrackStarted ->
## OnTrackReachedEnd -> OnAllTracksReachedEnd over Tracks[]; DA counts
## 1/1/2/2/3/3 by difficulty), so the facade exposes the whole array --
## the old singular accessor truncated to the first track and is deleted.
## Steam: UTATLockpickMinigameVariationDataAsset::GetLockpickMinigameVariationForComplexityLevel
## (TAT.hpp:10709)
static func minigame_tracks_for_level(p_lock_level: int, variant_index: int = 0) -> Array:
	var tracks_v: Variant = minigame_variation_for_level(
		p_lock_level,
		variant_index,
	).get("tracks", [])
	if tracks_v is Array:
		return (tracks_v as Array).duplicate(true)
	return []
