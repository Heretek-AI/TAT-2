extends Node3D
## Authored runtime device layer.
##
## Loads game/data/generated/gameplay/devices_runtime.json once per process and
## spawns one node per authored device for the active map, in stable id order.
## The JSON is producer output (tools/parse_devices.py): 2,095 loaded-map
## devices, 6,005 detector->action edges and 1,475 device->power edges. Values
## come from each record's params merged over stats.family_defaults; only the
## documented runtime-only values (breakable health, cull radius, tick rate)
## are constants here.
##
## One _physics_process ticks every device at 10 Hz. Detectors, turrets and
## cameras are distance-culled at 60 m from the player and wake on proximity;
## supplies, wards and data-only markers stay resident but do no per-frame work.

signal layer_spawned(map_id: String, count: int)

## C8: noise_alarm.alarm_fired counted-drop deliveries (diagnostic-only
## signal; the NoiseBus reaction leg needs no listener -- see
## noise_alarm.gd header). Incremented once per fired alarm.
var alarm_fired_drops: int = 0

const RUNTIME_PATH := "res://data/generated/gameplay/devices_runtime.json"
const Geometry := preload("res://src/devices/device_geometry.gd")
const BeamScript := preload("res://src/devices/security_beam.gd")
const PlateScript := preload("res://src/devices/pressure_plate.gd")
const NoiseAlarmScript := preload("res://src/devices/noise_alarm.gd")
const PowerSourceScript := preload("res://src/devices/power_source.gd")
const TurretScript := preload("res://src/devices/security_turret.gd")
const AlarmEyeScript := preload("res://src/devices/alarm_eye.gd")
const WardZoneScript := preload("res://src/devices/ward_zone.gd")
const VaultDoorScript := preload("res://src/devices/vault_door.gd")
const GooPipeScript := preload("res://src/devices/goo_pipe.gd")
## H-C04: producer-declared data-only families. These are explicit authored
## nodes carrying the record's params (no behaviour), so they are not deferred.
const JunctionScript := preload("res://src/devices/junction.gd")
const AcousticPortalScript := preload("res://src/devices/acoustic_portal.gd")
const MagneticLockScript := preload("res://src/devices/magnetic_lock.gd")
const TICK_HZ: float = 10.0
const TICK_STEP: float = 1.0 / TICK_HZ
const CULL_DISTANCE_M: float = 60.0
const VAULT_SITE_DEDUP_RADIUS_M: float = 0.5
const VAULT_QUEST_VARIANTS: Array[String] = [
	"SV_Quest_Tower_On",
	"SV_Quest_CeremonialChambers_On",
	"SV_Quest_Archival_On",
	"SV_Quest_OldManor_GallaryVault",
	"SV_Quest_OldManor_BasementVault",
	"SV_Quest_OldManor_TowerVault",
]
## Every authored family gets a node so the spawn census stays complete. Every
## family in today's devices_runtime.json has an explicit script (H-C04); the
## generic `Node3D` fallback below is a fail-open census marker for a future
## family the producer might add, never the normal path.
const CULLED_FAMILIES: Array[String] = ["light_beam", "pressure_plate", "turret", "alarm_eye"]
const ACTION_FAMILIES: Array[String] = [
	"noise_alarm", "turret", "ward_slow", "ward_blocker", "vault_door",
	"goo_pipe", "magnetic_lock", "junction", "acoustic_portal",
]

static var _doc_cache: Dictionary = {}
static var _doc_loaded: bool = false

var map_id: String = ""
var player: Node3D = null
var difficulty: int = -1
var devices: Dictionary = {}
var device_order: Array[String] = []
var family_counts: Dictionary = {}
var unresolved_power: Array[String] = []
var unresolved_actions: Array[String] = []
var spawn_count: int = 0
## Authored SM_LightBeam cards paired to their detector (one visual per beam).
var beam_cards_adopted: int = 0
## Authored SM_TurretHead meshes paired to their turret (one visual per turret).
var turret_heads_adopted: int = 0

## Authored SM_BlockerWard shard clusters paired to their ward (one visual per
## ward); shards stay at their authored transforms and follow ward state.
## `AddMeshesAlongVolume` spreads a cluster along the authored zone depth, so a
## component's origin can sit up to ~5.2 m from the actor origin (measured on
## Guildhall_Gameplay). Nearest-ward assignment with a 6 m cap covers every
## loaded shard; a shard is never shared by two wards.
const WARD_SHARD_PAIR_RADIUS_M: float = 6.0

var ward_shards_total: int = 0
var ward_shards_adopted: int = 0
var _accum: float = 0.0
var _tick_enabled: bool = true
var _record_by_id: Dictionary = {}


## Port-only: devices_runtime.json loader seam - producer output has no shipped UFunction
## counterpart
static func runtime_document() -> Dictionary:
	if _doc_loaded:
		return _doc_cache
	_doc_loaded = true
	if not FileAccess.file_exists(RUNTIME_PATH):
		push_error("[device_layer] missing ", RUNTIME_PATH)
		return {}
	var f: FileAccess = FileAccess.open(RUNTIME_PATH, FileAccess.READ)
	if f == null:
		push_error("[device_layer] could not open ", RUNTIME_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("[device_layer] ", RUNTIME_PATH, " is not a JSON object")
		return {}
	_doc_cache = parsed as Dictionary
	return _doc_cache


## Port-only: Godot _ready tick-start gate (layer ticks centrally per body cite); no shipped
## layer-ready UFunction verified
func _ready() -> void:
	# The layer ticks in one place; individual device scripts have no process
	# callbacks. Mission spawns it after the swinging doors and before the
	# loading screen closes.
	set_physics_process(true)


## Spawn the active map's authored devices. Returns the number of active
## devices spawned after vault deduplication (#367: co-located closed/open
## vault pairs collapse to one active door per site, so this is NOT the
## authored record count when vault pairs are present). Safe to call on a
## layer that is already inside the tree; tests also call it on a
## free-standing layer for deterministic census checks.
## Port-only: device spawner seam - Godot port contract over devices_runtime.json, no shipped
## UFunction counterpart
func spawn_for_map(
	map_id_value: String,
	player_value: Node3D = null,
	difficulty_value: int = -1,
) -> int:
	if not device_order.is_empty():
		clear_spawned()
	_accum = 0.0
	map_id = map_id_value
	player = player_value
	difficulty = difficulty_value if difficulty_value >= 0 else int(GameState.difficulty)
	var doc: Dictionary = runtime_document()
	if doc.is_empty():
		return 0
	var maps_v: Variant = doc.get("maps", {})
	if not (maps_v is Dictionary):
		return 0
	var maps: Dictionary = maps_v as Dictionary
	var map_v: Variant = maps.get(map_id, null)
	if not (map_v is Dictionary):
		push_warning("[device_layer] no authored devices for map '", map_id, "'")
		return 0
	var map_data: Dictionary = map_v as Dictionary
	var records_v: Variant = map_data.get("devices", [])
	if not (records_v is Array):
		return 0
	var records: Array = (records_v as Array).duplicate()
	records.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ai: String = str((a as Dictionary).get("id", "")) if a is Dictionary else ""
		var bi: String = str((b as Dictionary).get("id", "")) if b is Dictionary else ""
		return ai < bi
	)
	records = _deduplicate_vault_doors(records)
	records = _deduplicate_turrets(records)
	var defaults_v: Variant = (doc.get("stats", {}) as Dictionary).get("family_defaults", {})
	var family_defaults: Dictionary = defaults_v as Dictionary if defaults_v is Dictionary else {}
	var index: int = 0
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		var id: String = str(rec.get("id", ""))
		if id.is_empty() or devices.has(id):
			push_warning("[device_layer] duplicate/empty device id '", id, "'")
			continue
		var node: Node3D = _make_device(rec, family_defaults)
		node.name = "Dev_%04d" % index
		node.set_meta("device_id", id)
		node.set_meta("device_family", str(rec.get("family", "")))
		node.transform = Geometry.transform_from_record(rec)
		add_child(node)
		# C8 counted-drop: noise_alarm.alarm_fired is diagnostic-only (the
		# NoiseBus reaction leg needs no listener); count every delivery
		# instead of inventing a lockdown consumer (audit3_devices.md §9).
		if str(rec.get("family", "")) == "noise_alarm" and node.has_signal("alarm_fired"):
			var on_alarm: Callable = Callable(self, "_on_noise_alarm_fired")
			if not node.is_connected("alarm_fired", on_alarm):
				node.connect("alarm_fired", on_alarm)
		devices[id] = node
		device_order.append(id)
		_record_by_id[id] = rec
		var family: String = str(rec.get("family", ""))
		family_counts[family] = int(family_counts.get(family, 0)) + 1
		index += 1
	spawn_count = device_order.size()
	_resolve_graph()
	_adopt_beam_cards()
	_adopt_ward_shards()
	_adopt_turret_heads()
	_apply_player()
	_update_awake(false)
	layer_spawned.emit(map_id, spawn_count)
	return spawn_count


## #367: Every physical vault doorway site in Guildhall and Old Manor emits
## both a closed key-locked record and a StartsOpen/AlwaysOpen record at the
## same coordinates. Deduplicate co-located `vault_door` records (< 0.5 m) so
## at most one active VaultDoor spawns per physical site.
##
## Variant selection policy (live-verified against the current producer
## output, `devices_runtime.json`): gate actors gated by per-site
## `require_variant`/`scene_requirement` in UE reach this consumer WITHOUT
## those keys — the vault records carry no `require_variant` field (census:
## 0/12 records, `tools/parse_tables._spawner_component_fields` emits it only
## for spawner-component-authored records) and `GameState.active_scene_variants`
## is a flat mission-wide list with no site mapping, so a per-site required
## state cannot be resolved from generated data today. Selection therefore
## is: (1) an explicit record `require_variant` matching an active variant
## wins when present (future producer output); else (2) policy fallback —
## closed key-locked variant in quests, StartsOpen/AlwaysOpen variant in
## free play without an active vault-quest variant. Regenerating per-site
## requirements is a producer change (`parse_tables`/`parse_devices`), out of
## scope for this partition-stable dedup; until then the fallback above is
## the documented site-state policy, not an accident of iteration order.
## Port-only: device_layer producer-data seam over devices_runtime.json; shipped devices are UE
## actors/BPs, layer glue has no shipped UFunction counterpart verified -- vault-door
## cluster dedup (site-state policy per doc above)
func _deduplicate_vault_doors(records: Array) -> Array:
	var vault_clusters: Array = []  # Array[Array[Dictionary]]
	var cluster_pos: Array[Vector3] = []
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) != "vault_door":
			continue
		var pos: Vector3 = _record_pos(rec)
		var matched_idx: int = -1
		for i: int in range(cluster_pos.size()):
			if cluster_pos[i].distance_to(pos) < VAULT_SITE_DEDUP_RADIUS_M:
				matched_idx = i
				break
		if matched_idx < 0:
			cluster_pos.append(pos)
			vault_clusters.append([rec])
		else:
			(vault_clusters[matched_idx] as Array).append(rec)
	if vault_clusters.is_empty():
		return records
	var prefer_open: bool = _prefer_open_vault_variant()
	var active_variants: Array[String] = GameState.active_scene_variants if GameState != null else ([] as Array[String])
	var keep_vault_ids: Dictionary = {}
	for cluster_v: Variant in vault_clusters:
		var cluster: Array = cluster_v as Array
		var chosen: Dictionary = _pick_vault_site_record(cluster, prefer_open, active_variants)
		var cid: String = str(chosen.get("id", ""))
		if cid != "":
			keep_vault_ids[cid] = true
	var out: Array = []
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) == "vault_door":
			if keep_vault_ids.has(str(rec.get("id", ""))):
				out.append(rec)
		else:
			out.append(rec)
	return out


## #42: authored Guildhall turret records include exact duplicates (same
## class, <0.3 m apart, identical basis — census: _184/_186 at 0.05 m,
## _104/_78 at 0.24 m). Two coincident turrets z-fight and double-fire.
## Keep the first record per exact-duplicate cluster (records arrive
## id-sorted, so the survivor is deterministic); genuinely distinct tight
## pairs (>=0.3 m or different basis/class) are untouched.
const TURRET_DUP_RADIUS_M: float = 0.3


## Port-only: device_layer producer-data seam over devices_runtime.json; shipped devices are UE
## actors/BPs, layer glue has no shipped UFunction counterpart verified -- duplicate
## turret-record filter; no shipped UFunction counterpart verified
func _deduplicate_turrets(records: Array) -> Array:
	var kept: Array[Dictionary] = []
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) != "turret":
			continue
		var dup: bool = false
		for prev: Dictionary in kept:
			if str(prev.get("class", "")) != str(rec.get("class", "")):
				continue
			if _record_pos(prev).distance_to(_record_pos(rec)) >= TURRET_DUP_RADIUS_M:
				continue
			if _record_basis_equal(prev, rec):
				dup = true
				break
		if dup:
			push_warning(
				"[device_layer] #42 duplicate turret record dropped: ",
				str(rec.get("id", "")),
			)
			continue
		kept.append(rec)
	if kept.size() == records.size():
		return records
	var kept_ids: Dictionary = {}
	for rec: Dictionary in kept:
		kept_ids[str(rec.get("id", ""))] = true
	var out: Array = []
	for rec_v: Variant in records:
		if not (rec_v is Dictionary):
			continue
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) == "turret":
			if kept_ids.has(str(rec.get("id", ""))):
				out.append(rec)
		else:
			out.append(rec)
	return out


## Port-only: record basis-array equality predicate for dedup; no shipped counterpart
static func _record_basis_equal(a: Dictionary, b: Dictionary) -> bool:
	var av: Variant = a.get("basis", null)
	var bv: Variant = b.get("basis", null)
	if not (av is Array) or not (bv is Array):
		return true
	var aa: Array = av as Array
	var bb: Array = bv as Array
	if aa.size() != bb.size():
		return false
	for i: int in range(aa.size()):
		if absf(float(aa[i]) - float(bb[i])) > 0.001:
			return false
	return true


## Port-only: record pos-array reader (fallback origin); no shipped counterpart
static func _record_pos(rec: Dictionary) -> Vector3:
	var p_v: Variant = rec.get("pos", null)
	if p_v is Array and (p_v as Array).size() >= 3:
		var p: Array = p_v as Array
		return Vector3(float(p[0]), float(p[1]), float(p[2]))
	return Vector3.ZERO


## Port-only: open-vault record predicate (variant/state per body); no shipped UFunction
## counterpart verified
static func _is_open_vault_record(rec: Dictionary) -> bool:
	var params_v: Variant = rec.get("params", {})
	var params: Dictionary = params_v as Dictionary if params_v is Dictionary else {}
	var variant_name: String = str(params.get("variant", ""))
	if variant_name == "single_starts_open" or variant_name == "double_always_open":
		return true
	var cls: String = str(rec.get("class", ""))
	return cls.find("StartsOpen") >= 0 or cls.find("AlwaysOpen") >= 0


## Port-only: free-play open-variant preference over GameState scene variants; producer
## regeneration is out of scope per dedup doc above
func _prefer_open_vault_variant() -> bool:
	if GameState == null or not bool(GameState.free_play):
		return false
	for sv: String in GameState.active_scene_variants:
		if VAULT_QUEST_VARIANTS.has(sv):
			return false
	return true


## Port-only: cluster site-record picker (prefer_open/active_variants legs); no shipped UFunction
## counterpart verified
static func _pick_vault_site_record(
	cluster: Array,
	prefer_open: bool,
	active_variants: Array[String],
) -> Dictionary:
	## (1) Per-site explicit requirement: a record whose authored
	## `require_variant` is active wins. Today's runtime records omit the key
	## entirely, so this branch is inert until the producer emits it per site.
	if not active_variants.is_empty():
		for rec_v: Variant in cluster:
			var rec: Dictionary = rec_v as Dictionary
			var req_v: String = str(rec.get("require_variant", "")).strip_edges()
			if req_v != "" and active_variants.has(req_v):
				return rec
	## (2) Documented policy fallback: closed key-locked in quests, open
	## variant in free play (`_prefer_open_vault_variant`). Per-site quest
	## state is unavailable from current generated data (see
	## `_deduplicate_vault_doors`), so no stricter selection is honest here.
	for rec_v: Variant in cluster:
		var rec: Dictionary = rec_v as Dictionary
		if _is_open_vault_record(rec) == prefer_open:
			return rec
	return cluster[0] as Dictionary


## Drop a previous pass (the layer is safe to re-spawn on the same instance).
## Port-only: device teardown seam - Godot port contract, no shipped UFunction counterpart
func clear_spawned() -> void:
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node != null and is_instance_valid(node):
			if node.has_method("release_beam_card"):
				node.call("release_beam_card")
			if node.has_method("release_turret_head"):
				node.call("release_turret_head")
			if node.has_method("release_ward_shards"):
				node.call("release_ward_shards")
			node.free()
	devices.clear()
	device_order.clear()
	family_counts.clear()
	_record_by_id.clear()
	beam_cards_adopted = 0
	turret_heads_adopted = 0
	ward_shards_total = 0
	ward_shards_adopted = 0
	spawn_count = 0


## Port-only: family -> script/node factory over producer records; shipped spawn is UE placing,
## factory is port glue
func _make_device(rec: Dictionary, family_defaults: Dictionary) -> Node3D:
	var family: String = str(rec.get("family", ""))
	var script: GDScript = null
	var node: Node3D = null
	match family:
		"light_beam":
			script = BeamScript
		"pressure_plate":
			script = PlateScript
		"noise_alarm":
			script = NoiseAlarmScript
		"power_wall", "power_switch":
			script = PowerSourceScript
		"turret":
			script = TurretScript
		"alarm_eye":
			script = AlarmEyeScript
		"ward_slow", "ward_blocker":
			script = WardZoneScript
		"vault_door":
			script = VaultDoorScript
		"goo_pipe":
			script = GooPipeScript
		"junction":
			script = JunctionScript
		"acoustic_portal":
			script = AcousticPortalScript
		"magnetic_lock":
			script = MagneticLockScript
		_:
			script = null
	if script != null:
		node = script.new() as Node3D
		node.call("configure", rec, family_defaults, difficulty)
	else:
		# Deferred family: keep the authored record visible in the census
		# without inventing behaviour. The producer data stays authoritative.
		node = Node3D.new()
		node.set_meta("device_deferred", true)
	if node != null:
		if not node.is_in_group("devices"):
			node.add_to_group("devices")
		if ACTION_FAMILIES.has(family) and not node.is_in_group("device_action"):
			node.add_to_group("device_action")
	return node


## Port-only: counted-drop diagnostic counter (NoiseBus leg already consumed per body cite); no
## shipped UFunction counterpart
func _on_noise_alarm_fired(_source: Node) -> void:
	# Counted drop: the authored reaction leg already consumed the NoiseBus
	# emission in this same tick (guard_ai._hear); nothing else is wired.
	alarm_fired_drops += 1


## Port-only: detector->action + device->power edge resolver over producer graph; no shipped graph
## UFunction verified
func _resolve_graph() -> void:
	unresolved_power.clear()
	unresolved_actions.clear()
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		var rec: Dictionary = _record_by_id.get(id, {}) as Dictionary
		var actions_v: Variant = rec.get("actions", [])
		var actions: Array = actions_v as Array if actions_v is Array else []
		var targets: Array = []
		for action_v: Variant in actions:
			var action_id: String = str(action_v)
			if devices.has(action_id):
				targets.append(devices[action_id])
			else:
				unresolved_actions.append(action_id)
				push_warning("[device_layer] ", id, ": unresolved action target '", action_id, "'")
		if node.has_method("set_action_targets"):
			node.call("set_action_targets", targets)
		var power_v: Variant = rec.get("power", {})
		var power: Dictionary = power_v as Dictionary if power_v is Dictionary else {}
		var source_id: String = str(power.get("source", "")) if power.get("source", null) != null else ""
		if not source_id.is_empty():
			if devices.has(source_id):
				var source: Node = devices[source_id] as Node
				if node.has_method("set_power_source"):
					node.call("set_power_source", source)
				if source != null:
					node.set_meta("power_source_id", source_id)
					if not source.has_meta("device_consumers"):
						source.set_meta("device_consumers", [])
					var consumers: Array = source.get_meta("device_consumers") as Array
					consumers.append(node)
					source.set_meta("device_consumers", consumers)
			else:
				unresolved_power.append(source_id)
				push_warning("[device_layer] ", id, ": unresolved power source '", source_id, "'")


## Port-only: set_player fan-out to spawned devices; protocol seam is port
func _apply_player() -> void:
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node != null and node.has_method("set_player"):
			node.call("set_player", player)


## Pair each light-beam detector with the loader's authored SM_LightBeam card
## at the same authored position (both records carry the same pos). The card
## becomes the detector's only visual; a detector without one keeps the cheap
## stand-in cylinder. Positions are exact (same record), so 0.02 m is a safe
## pairing radius and a card is never shared by two detectors.
## Port-only: beam-card adoption by authored position (0.02 m pairing per doc above); adoption glue
## is port
func _adopt_beam_cards() -> void:
	beam_cards_adopted = 0
	if not is_inside_tree():
		return
	var cards: Array = get_tree().get_nodes_in_group("lightbeam_cards")
	if cards.is_empty():
		return
	var used: Dictionary = {}
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node == null or not node.has_method("adopt_beam_card"):
			continue
		var best: Node3D = null
		var best_d: float = 0.02
		for c_var: Variant in cards:
			if not (c_var is Node3D):
				continue
			var card: Node3D = c_var as Node3D
			if used.has(card) or not card.is_inside_tree():
				continue
			var d: float = card.global_position.distance_to(node.global_position)
			if d <= best_d:
				best_d = d
				best = card
		if best != null:
			node.call("adopt_beam_card", best)
			used[best] = true
			beam_cards_adopted += 1


## Pair each security turret with the loader's authored SM_TurretHead mesh at the
## same authored position. The head becomes the turret's visible rotating visual.
## Port-only: SM_TurretHead adoption by authored position (doc above); adoption glue is port
func _adopt_turret_heads() -> void:
	turret_heads_adopted = 0
	if not is_inside_tree():
		return
	var heads: Array = get_tree().get_nodes_in_group("turret_heads")
	if heads.is_empty():
		return
	var used: Dictionary = {}
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node == null or not node.has_method("adopt_turret_head"):
			continue
		var best: Node3D = null
		var best_d: float = 0.01
		for h_var: Variant in heads:
			if not (h_var is Node3D):
				continue
			var head: Node3D = h_var as Node3D
			if used.has(head) or not head.is_inside_tree():
				continue
			var d: float = head.global_position.distance_to(node.global_position)
			if d <= best_d:
				best_d = d
				best = head
		if best != null:
			node.call("adopt_turret_head", best)
			used[best] = true
			turret_heads_adopted += 1
	# M10 #42: hide orphan heads left by deduped duplicate turret records
	# (unused head within TURRET_DUP_RADIUS_M of a device that adopted one).
	# Without this the duplicate's head mesh z-fights the survivor's.
	for h_var2: Variant in heads:
		if not (h_var2 is Node3D):
			continue
		var orphan: Node3D = h_var2 as Node3D
		if used.has(orphan):
			continue
		for id2: String in device_order:
			var dev2: Node = devices.get(id2) as Node
			if dev2 == null or not (dev2 is Node3D):
				continue
			if (dev2 as Node3D).global_position.distance_to(orphan.global_position) <= TURRET_DUP_RADIUS_M:
				orphan.visible = false
				orphan.remove_from_group("turret_heads")
				break


## Pair each authored `SM_BlockerWard_*` shard cluster with its nearest ward
## blocker. The cluster is the BP's seven StaticMeshComponents, but
## `AddMeshesAlongVolume` spreads them along the authored zone depth, so a
## component can be up to ~5.2 m from the actor origin (measured on the loaded
## Guildhall_Gameplay). Nearest-device assignment with a 6 m cap therefore
## covers every loaded shard and keeps a shard from being adopted twice when
## two wards sit close together. Slow wards keep the authored translucent glyph
## quad and take no shards.
## Port-only: ward-shard nearest-device adoption (6 m cap per doc above); adoption glue is port
func _adopt_ward_shards() -> void:
	ward_shards_total = 0
	ward_shards_adopted = 0
	if not is_inside_tree():
		return
	var shards: Array = get_tree().get_nodes_in_group("ward_shards")
	if shards.is_empty():
		return
	var ward_nodes: Array[Node3D] = []
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node == null or not (node is Node3D) or not node.has_method("adopt_ward_shards"):
			continue
		if str(node.get("mode")) != "blocker":
			continue
		ward_nodes.append(node as Node3D)
	if ward_nodes.is_empty():
		return
	var per_ward: Dictionary = {}
	for s_var: Variant in shards:
		if not (s_var is Node3D):
			continue
		var shard: Node3D = s_var as Node3D
		if not shard.is_inside_tree():
			continue
		var best: Node3D = null
		var best_d: float = WARD_SHARD_PAIR_RADIUS_M
		for ward: Node3D in ward_nodes:
			var d: float = shard.global_position.distance_to(ward.global_position)
			if d <= best_d:
				best_d = d
				best = ward
		if best != null:
			if not per_ward.has(best):
				per_ward[best] = []
			(per_ward[best] as Array).append(shard)
			ward_shards_total += 1
	for ward_v: Variant in per_ward.keys():
		var ward: Node = ward_v as Node
		ward.call("adopt_ward_shards", per_ward[ward_v] as Array)
		ward_shards_adopted += (per_ward[ward_v] as Array).size()


## Port-only: 10 Hz central device tick (header); shipped device ticks are UE actor ticks, central
## driver is port
func _physics_process(delta: float) -> void:
	if not _tick_enabled:
		return
	_accum += delta
	if _accum + 0.000001 < TICK_STEP:
		return
	var step: float = _accum
	_accum = 0.0
	tick_devices(step)


## One deterministic 10 Hz pass. Public so the suite can step the layer without
## waiting on real physics time.
## Port-only: 10 Hz device tick seam - Godot port contract, no shipped UFunction counterpart
func tick_devices(delta: float) -> void:
	_update_awake(false)
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node != null and node.has_method("tick"):
			node.call("tick", delta)


## Port-only: tick toggle seam - Godot port contract, no shipped UFunction counterpart
func set_tick_enabled(enabled: bool) -> void:
	_tick_enabled = enabled
	set_physics_process(enabled)


## Port-only: proximity wake/cull updater (60 m per header); distance policy is port glue
func _update_awake(force: bool) -> void:
	var target: Node3D = player
	if target == null or not is_instance_valid(target):
		if is_inside_tree():
			var found: Node = get_tree().get_first_node_in_group("player")
			if found is Node3D:
				target = found as Node3D
				player = target
	var player_pos: Vector3 = target.global_position if target != null and is_instance_valid(target) else Vector3.ZERO
	var have_player: bool = target != null and is_instance_valid(target)
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node == null or not node.has_method("set_awake"):
			continue
		var family: String = str(node.get_meta("device_family", ""))
		var awake: bool = true
		if have_player and CULLED_FAMILIES.has(family):
			awake = (node as Node3D).global_position.distance_to(player_pos) <= CULL_DISTANCE_M
		elif force:
			awake = true
		node.call("set_awake", awake)


## Port-only: device lookup seam - Godot port contract, no shipped UFunction counterpart
func get_device(id: String) -> Node:
	return devices.get(id) as Node


## Port-only: device census accessor - Godot port contract, no shipped UFunction counterpart
func family_count(family: String) -> int:
	return int(family_counts.get(family, 0))


## Port-only: deferred-family accessor - Godot port contract, no shipped UFunction counterpart
func deferred_families() -> Array[String]:
	var out: Array[String] = []
	for id: String in device_order:
		var node: Node = devices.get(id) as Node
		if node != null and node.get_meta("device_deferred", false) == true:
			var family: String = str(node.get_meta("device_family", ""))
			if not out.has(family):
				out.append(family)
	return out
