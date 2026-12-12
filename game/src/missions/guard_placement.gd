class_name GuardPlacement
extends RefCounted
## Pure guard placement rules (P0a). Kept engine-free so the standalone unit
## checks can exercise the same code the mission uses, with no world, no
## physics and no scene tree.
##
## A prepared row is one eligible authored marker that passed the 2 m grounding
## skip:
##   {
##     "marker":        Vector3,  # authored MissionSpawner_Character position
##     "grounded":      Vector3,  # _ground_position() result (floor + clearance)
##     "hit_y":         float,    # raw floor hit from the same cast
##     "order":         int,      # authored marker index (deterministic tie-break)
##     "name":          String,   # authored marker actor name (C_20 report)
##     "spawn_bucket":  String,   # authored SpawnBucket asset name
##     "spawn_layers":  Array,    # authored Layers entries
##     "spawn_type":    String,   # authored SpawnType ("" when absent)
##     "spawn_group":   String,   # authored SpawnGroup tag ("" / "None" = none)
##   }
##
## Authored selection (Cycle-4 strip, BC-72): guards spawn from SpawnGroup
## membership, not a concurrency cap. Verified census: Guildhall authors 116
## BP_MissionSpawner_Character spawners, every one SpawnType=Always with
## SpawnGroup=None (extracted/json/Maps/Guildhall/Guildhall_Gameplay.json),
## and DA_Guildhall_SpawnData's 90 SpawnGroups (OldManor 83, FTUE 5) govern
## ITEM groups only -- `FTATSpawnGroup{SpawnGroupTag, SpawnCount,
## Modifiers}` (`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:2754-2760`).
## No guard-tagged SpawnGroup exists, so the former 4/6/8 difficulty cap and
## one-per-layer pick are deleted: every Always/ungrouped member spawns, in
## authored order. A row with missing authored spawn data is NOT a member
## (fail-closed; the caller counts the error -- never invented spawns).

## Authored guard buckets. The producer emits the asset name
## (`DA_SpawnBucket_` prefix included); `normalize_bucket()` strips both that
## prefix and any object-name/path wrapper. `PrivateSecurity` / `StandardGuards`
## without a suffix are authored buckets too (Old Manor uses the former).
const GUARD_BUCKET_PREFIXES: Array[String] = ["StandardGuards_", "PrivateSecurity_"]
const GUARD_BUCKET_EXACT: Array[String] = ["KeyHolder", "PrivateSecurity", "StandardGuards"]
const SPAWN_MIN_M: float = 10.0
const SPAWN_MAX_M: float = 120.0
## A marker is only usable when its own downward cast lands within this many
## metres of it. The old +8 m first-hit cast made a ceiling one storey up
## "ground" a guard 7.7 m above its marker.
const GROUND_SKIP_M: float = 2.0


## Accept the producer's bare asset name and the authored object name/path.
## `DA_SpawnBucket_StandardGuards_Bouncers` -> `StandardGuards_Bouncers`.
## Steam: BP_MissionSpawner_Character_C
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Character.json) /
## UTATSpawnDataAsset::SpawnGroups (TAT.hpp:12678)
static func normalize_bucket(bucket: String) -> String:
	var b: String = bucket.strip_edges()
	if b == "":
		return ""
	var quote: int = b.find("'")
	if quote >= 0:
		var rest: String = b.substr(quote + 1)
		var close: int = rest.find("'")
		b = rest.substr(0, close) if close >= 0 else rest
	b = b.get_file().split(".")[0]
	if b.begins_with("DA_SpawnBucket_"):
		b = b.substr("DA_SpawnBucket_".length())
	return b


## True only for an authored guard bucket. Hauntstable, civilians and
## SmartObject defensive posts are deliberately excluded.
## Steam: BP_MissionSpawner_Character_C
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Character.json) /
## UTATSpawnDataAsset::SpawnGroups (TAT.hpp:12678)
static func is_guard_bucket(bucket: String) -> bool:
	var b: String = normalize_bucket(bucket)
	if b == "":
		return false
	if GUARD_BUCKET_EXACT.has(b):
		return true
	for prefix: String in GUARD_BUCKET_PREFIXES:
		if b.begins_with(prefix):
			return true
	return false


## True when `grounded_y` is a real floor close enough to the authored marker.
## Non-finite values (no hit) are never acceptable.
## Port-only: ground_delta_ok() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func ground_delta_ok(
	marker_y: float,
	grounded_y: float,
	skip_m: float = GROUND_SKIP_M,
) -> bool:
	return is_finite(grounded_y) and absf(grounded_y - marker_y) <= skip_m


## Eligibility is the authored 10-120 m annulus AND a guard SpawnBucket.
## Steam: BP_MissionSpawner_Character_C
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Character.json) /
## UTATSpawnDataAsset::SpawnGroups (TAT.hpp:12678)
static func eligible_spawn(marker: Vector3, bucket: String, anchor: Vector3) -> bool:
	if not is_guard_bucket(bucket):
		return false
	var d: float = marker.distance_to(anchor)
	return d > SPAWN_MIN_M and d < SPAWN_MAX_M


## True only for an authored Always spawner with no SpawnGroup (the guard
## census shape: `SpawnType=Always`, `SpawnGroup=None`). Percent-chance and
## grouped spawners belong to the item-group machinery
## (`FTATSpawnGroup`, TAT.hpp:2754-2760), never to guard membership.
## Port-only: is_always_ungrouped() port glue - no shipped UFunction counterpart verified; behaviour
## anchor in file header
static func is_always_ungrouped(row: Dictionary) -> bool:
	var spawn_type: String = str(row.get("spawn_type", "")).strip_edges().to_lower()
	var spawn_group: String = str(row.get("spawn_group", "")).strip_edges()
	return spawn_type == "always" and spawn_group in ["", "None"]


## Authored spawn-group membership selection: every `is_always_ungrouped`
## row, in authored order. No cap, no layer dedupe (Cycle-4 BC-72 strip).
## Rows missing authored spawn data are refused, never spawned.
## Steam: BP_MissionSpawner_Character_C
## (extracted/json/Missions/Spawners/BP_MissionSpawner_Character.json) /
## UTATSpawnDataAsset::SpawnGroups (TAT.hpp:12678)
static func pick(rows: Array) -> Array[Dictionary]:
	var chosen: Array[Dictionary] = []
	var ordered: Array = rows.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("order", 0)) < int(b.get("order", 0))
	)
	for row_v: Variant in ordered:
		if row_v is Dictionary and is_always_ungrouped(row_v as Dictionary):
			chosen.append(row_v as Dictionary)
	return chosen
