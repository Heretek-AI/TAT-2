class_name LockpickTable
extends RefCounted
## Sprint Wave-4 W4: lockpick table statics extracted from the dormant
## lockable_door.gd door class (never spawned -- mission_controller spawns
## only SwingingDoorScript). The door INSTANCE behaviour (88deg/0.35s swing)
## is REFUTED by native RE (appendix_native_door: 90deg/0.4s) and deleted
## with the class; these statics are LIVE (loot_container / swinging_door
## lockpick minigame + jam damage consume them).

const INTERACTABLES_PATH := "res://data/generated/gameplay/interactables.json"
## Fallbacks mirror the extracted table (CT_LockpickDamage DamageByLockLevel
## 5/10/20/40, doors MaxLockLevel 4); Lv5-6 continue the authored doubling
## (80/160, retained inference — containers accept 1-6 while the jam rows stop
## at 4). The table above wins whenever it provides the row; the JSON is
## authoritative.
const FALLBACK_JAM_DAMAGE := { 1: 5.0, 2: 10.0, 3: 20.0, 4: 40.0, 5: 80.0, 6: 160.0 }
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
## T05-04: variation selection (posmod index vs HUD time-random) and the
## level->difficulty offset (facade lvl-1 vs HUD lvl clamp 0-5) are
## STILL_UNVERIFIED vs the shipped selector
## GetLockpickMinigameVariationForComplexityLevel (GA_Lockpick); closer =
## native dump of that selector. tracks[0] in minigame_track_for_level is a
## facade-only truncation -- the live HUD path sequences ALL tracks, so no
## gameplay caller is affected (documented divergence, not behaviour).
## Past this pivot yaw the open leaf must not block the doorway.
const OPEN_DISABLE_DEG: float = 70.0

static var _interactables: Dictionary = {}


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


static func table_max_lock_level() -> int:
	var doors: Variant = _doors_section()
	return int(doors.get("max_lock_level", FALLBACK_MAX_LOCK_LEVEL))


## Authored lockpick cancel radius in metres (GA_Lockpick
## `distance_before_cancel` = 200 cm). Walking further than this from the lock
## cancels the minigame; the shipped rule is absent from the HUD, so the lock
## owner enforces it (swinging_door / loot_container `_process`).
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


static func jam_damage_for_level(lock_level: int) -> float:
	var per_level: Variant = lockpick_table().get("jam_damage_by_lock_level", {})
	if per_level is Dictionary and (per_level as Dictionary).has(str(lock_level)):
		return float((per_level as Dictionary)[str(lock_level)])
	return float(FALLBACK_JAM_DAMAGE.get(clampi(lock_level, 1, 6), 5.0))


static func minigame_variation_for_level(p_lock_level: int, variant_index: int = 0) -> Dictionary:
	var lvl: int = clampi(p_lock_level, 1, 6)
	var variations: Variant = lockpick_table().get("variations_by_difficulty", {})
	if variations is Dictionary:
		var diff_variants: Variant = (variations as Dictionary).get(str(lvl - 1), [])
		if diff_variants is Array and not (diff_variants as Array).is_empty():
			var arr: Array = diff_variants as Array
			var chosen: Variant = arr[posmod(variant_index, arr.size())]
			if chosen is Dictionary:
				return (chosen as Dictionary).duplicate(true)
	return {}


static func minigame_track_for_level(p_lock_level: int, variant_index: int = 0) -> Dictionary:
	var variation: Dictionary = minigame_variation_for_level(p_lock_level, variant_index)
	var tracks: Variant = variation.get("tracks", [])
	if tracks is Array and not (tracks as Array).is_empty():
		var first: Variant = (tracks as Array)[0]
		if first is Dictionary:
			return (first as Dictionary).duplicate(true)
	return {}
