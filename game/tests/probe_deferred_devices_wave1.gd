extends SceneTree
## Wave 1 H-C04 probe: every authored device family must spawn as an explicit
## runtime node — there must be no empty deferred `Node3D` marker left for any
## family in `devices_runtime.json`.
##
## Live census (2026-12-04, `ce6c7d50` data):
##   * goo_pipe 135, vault_door 12 — handled before this wave;
##   * junction 11 (all Guildhall, `params: {}`, no power edges) — data-only
##     node added this wave (`src/devices/junction.gd`);
##   * acoustic_portal 14 loaded (12 FTUE + 2 Thieves' Den; 285 whole-game) —
##     data-only node carrying `params.authored_scale` added this wave
##     (`src/devices/acoustic_portal.gd`); real hearing behaviour is Wave 2
##     `H-H11` and lives in `src/ai/hearing_occlusion.gd`, not here;
##   * magnetic_lock 0 runtime device records (`component_only: true`, 12
##     whole-game components on vault doors) — handler exists but nothing spawns;
##   * secret bookcase 0 device records (3 switch + 1 passage + 1 PLA passage
##     actors in OldManor_Geo) — actor-only, producer scope, no device invented.
##
## Run:
##   tools/godot --headless --path game --script res://tests/probe_deferred_devices_wave1.gd

const LAYER_SCRIPT := "res://src/devices/device_layer.gd"
const RUNTIME_DOC := "res://data/generated/gameplay/devices_runtime.json"
const MAP_EXPECTED: Dictionary = {
	"guildhall": 899,  # M10 #42: -1 exact-duplicate turret deduped
	"old_manor": 1160,  # M10 #42: -1 exact-duplicate turret deduped
	"ftue": 26,
	"thieves_den": 2,
}
const ACTION_FAMILIES: Array[String] = [
	"noise_alarm", "turret", "ward_slow", "ward_blocker", "vault_door",
	"goo_pipe", "magnetic_lock", "junction", "acoustic_portal",
]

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


func _map_records(doc: Dictionary, map_id: String) -> Array:
	var maps: Dictionary = doc.get("maps", {}) as Dictionary
	var map_data: Dictionary = maps.get(map_id, {}) as Dictionary
	return map_data.get("devices", []) as Array


func _record_for_family(doc: Dictionary, map_id: String, family: String) -> Dictionary:
	for rec_v: Variant in _map_records(doc, map_id):
		if rec_v is Dictionary and str((rec_v as Dictionary).get("family", "")) == family:
			return rec_v as Dictionary
	return {}


func _run() -> void:
	await process_frame
	var doc_v: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUNTIME_DOC))
	_check(doc_v is Dictionary, "devices_runtime.json parses", "devices_runtime.json unreadable")
	if not (doc_v is Dictionary):
		print("DEFERRED_DEVICES_WAVE1_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var doc: Dictionary = doc_v as Dictionary
	var stats: Dictionary = doc.get("stats", {}) as Dictionary
	var families: Dictionary = stats.get("families", {}) as Dictionary
	_check_census(doc, families)
	var layer_scr: GDScript = load(LAYER_SCRIPT) as GDScript
	_check(layer_scr != null, "device_layer.gd loads", "device_layer.gd failed to load")
	if layer_scr == null:
		print("DEFERRED_DEVICES_WAVE1_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var layer: Node3D = layer_scr.new() as Node3D
	root.add_child(layer)
	layer.call("set_tick_enabled", false)
	for map_id: String in MAP_EXPECTED.keys():
		_check_map(doc, layer, map_id, int(MAP_EXPECTED[map_id]))
	_check_magnetic_lock_handler(layer_scr)
	layer.free()
	print("DEFERRED_DEVICES_WAVE1_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


## Verified-absent census: magnetic_lock is component-only with 0 device records;
## the secret bookcase actors have no device records at all. No device is
## invented and the producer is not changed.
func _check_census(doc: Dictionary, families: Dictionary) -> void:
	var junction: Dictionary = families.get("junction", {}) as Dictionary
	var acoustic: Dictionary = families.get("acoustic_portal", {}) as Dictionary
	var magnetic: Dictionary = families.get("magnetic_lock", {}) as Dictionary
	_check(int(junction.get("loaded", -1)) == 11 and int(junction.get("whole_game", -1)) == 11,
		"census: junction 11 loaded / 11 whole-game",
		"junction census wrong: %s" % str(junction))
	_check(int(acoustic.get("loaded", -1)) == 14 and int(acoustic.get("whole_game", -1)) == 285,
		"census: acoustic_portal 14 loaded / 285 whole-game",
		"acoustic_portal census wrong: %s" % str(acoustic))
	_check(int(magnetic.get("devices", -1)) == 0 and bool(magnetic.get("component_only", false)) and int(magnetic.get("loaded", -1)) == 12,
		"census: magnetic_lock is component-only (12 components, 0 device records)",
		"magnetic_lock census wrong: %s" % str(magnetic))
	var secret_records: int = 0
	for map_id: String in MAP_EXPECTED.keys():
		for rec_v: Variant in _map_records(doc, map_id):
			if not (rec_v is Dictionary):
				continue
			var cls: String = str((rec_v as Dictionary).get("class", ""))
			if cls.find("SecretBookcase") >= 0 or cls.find("SecretPassage") >= 0:
				secret_records += 1
	_check(secret_records == 0,
		"census: secret bookcase has 0 runtime device records (actor-only)",
		"secret bookcase unexpectedly has %d device record(s)" % secret_records)


func _check_map(doc: Dictionary, layer: Node3D, map_id: String, expected: int) -> void:
	layer.call("clear_spawned")
	var spawned: int = int(layer.call("spawn_for_map", map_id, null, 1))
	_check(spawned == expected,
		"%s: spawns its %d authored device records" % [map_id, expected],
		"%s: spawned %d records, expected %d" % [map_id, spawned, expected])
	var deferred: Array = layer.call("deferred_families") as Array
	_check(deferred.is_empty(),
		"%s: no deferred family marker remains (H-C04)" % map_id,
		"%s: deferred families = %s" % [map_id, str(deferred)])
	var devices: Dictionary = layer.get("devices") as Dictionary
	var order: Array = layer.get("device_order") as Array
	var unscripted: Array[String] = []
	var missing_groups: Array[String] = []
	var wrong_id: Array[String] = []
	for id_v: Variant in order:
		var id: String = str(id_v)
		var node: Node = devices.get(id) as Node
		if node == null:
			unscripted.append(id + " (missing)")
			continue
		if node.get_script() == null:
			unscripted.append(id)
		if not node.is_in_group("devices"):
			missing_groups.append(id + " (devices)")
		var family: String = str(node.get_meta("device_family", ""))
		if ACTION_FAMILIES.has(family) and not node.is_in_group("device_action"):
			missing_groups.append(id + " (device_action)")
		if str(node.get("device_id")) != id:
			wrong_id.append(id)
	_check(unscripted.is_empty(),
		"%s: every spawned node has an explicit device script" % map_id,
		"%s: unscripted nodes: %s" % [map_id, str(unscripted.slice(0, 8))])
	_check(missing_groups.is_empty(),
		"%s: every spawned node is in devices/device_action as required" % map_id,
		"%s: group gaps: %s" % [map_id, str(missing_groups.slice(0, 8))])
	_check(wrong_id.is_empty(),
		"%s: every spawned node carries its authored device id" % map_id,
		"%s: id mismatches: %s" % [map_id, str(wrong_id.slice(0, 8))])
	if map_id == "guildhall":
		_check_data_only_example(doc, layer, "guildhall", "junction", 11)
	elif map_id == "ftue":
		_check_data_only_example(doc, layer, "ftue", "acoustic_portal", 12)


func _check_data_only_example(
	doc: Dictionary,
	layer: Node3D,
	map_id: String,
	family: String,
	expected: int,
) -> void:
	_check(int(layer.call("family_count", family)) == expected,
		"%s: %d %s data-only runtime nodes" % [map_id, expected, family],
		"%s: %s count %d, expected %d" % [
			map_id,
			family,
			int(layer.call("family_count", family)),
			expected,
		])
	var rec: Dictionary = _record_for_family(doc, map_id, family)
	_check(not rec.is_empty(), "%s: authored %s record found" % [map_id, family],
		"%s: no authored %s record" % [map_id, family])
	if rec.is_empty():
		return
	var id: String = str(rec.get("id", ""))
	var node: Node = layer.call("get_device", id) as Node
	_check(node != null, "%s: %s record spawns a node" % [map_id, family],
		"%s: %s record %s did not spawn" % [map_id, family, id])
	if node == null:
		return
	_check(not bool(node.get_meta("device_deferred", false)) and node.get_script() != null,
		"%s: %s is an explicit data-only node, not an empty Node3D deferral" % [map_id, family],
		"%s: %s node is still a deferred/empty stub" % [map_id, family])
	var params: Dictionary = node.get("params") as Dictionary
	_check(params == (rec.get("params", {}) as Dictionary),
		"%s: %s carries the authored params verbatim" % [map_id, family],
		"%s: %s params changed: %s != %s" % [
			map_id,
			family,
			str(params),
			str(rec.get("params", {})),
		])
	if family == "acoustic_portal":
		var authored_scale: Array = node.get("authored_scale") as Array
		var expected_scale: Array = (rec.get("params", {}) as Dictionary).get("authored_scale", []) as Array
		_check(authored_scale == expected_scale and not authored_scale.is_empty(),
			"%s: acoustic_portal keeps params.authored_scale %s" % [map_id, str(authored_scale)],
			"%s: acoustic_portal authored_scale %s != %s" % [
				map_id,
				str(authored_scale),
				str(expected_scale),
			])


## magnetic_lock has no authored runtime records today, but the family must not
## fall through to the generic deferred marker if one ever appears.
func _check_magnetic_lock_handler(layer_scr: GDScript) -> void:
	var probe: Node3D = layer_scr.new() as Node3D
	var rec: Dictionary = {
		"id": "probe/magnetic_lock_0",
		"family": "magnetic_lock",
		"pos": [0.0, 0.0, 0.0],
		"params": { "authored": true },
	}
	var node_v: Variant = probe.call("_make_device", rec, {})
	var node: Node3D = node_v as Node3D
	_check(node != null and not bool(node.get_meta("device_deferred", false)) and node.get_script() != null,
		"magnetic_lock maps to an explicit data-only handler (0 authored records today)",
		"magnetic_lock still falls through to the deferred Node3D marker")
	if node != null:
		_check(node.is_in_group("device_action") and (node.get("params") as Dictionary) == { "authored": true },
			"magnetic_lock handler is registered in device_action and carries params",
			"magnetic_lock handler registration/params wrong")
		node.free()
	probe.free()
