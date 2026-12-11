extends SceneTree
## Probe: geometry/material slot-map identity (issue #260).
## Walks mesh_materials.json + provenance and asserts authored materials are
## bound or explicitly recorded as dropped-with-reason.

const MM_PATH := "res://data/generated/mesh_materials.json"
const PROV_PATH := "res://data/generated/mesh_materials_provenance.json"


func _init() -> void:
	print("GEOMAT_SLOTMAP starting")
	call_deferred("_run")


func _run() -> void:
	await process_frame
	var watchdog := create_timer(30.0)
	watchdog.timeout.connect(func():
		print("GEOMAT_SLOTMAP TIMEOUT")
		quit(1)
	)
	var mm: Variant = _json(MM_PATH)
	var prov: Variant = _json(PROV_PATH)
	if not (mm is Dictionary) or not (prov is Dictionary):
		push_error("GEOMAT_SLOTMAP FAIL: missing generated data")
		quit(1)
		return
	var fails: int = 0
	var checks: int = 0
	var n: int = prov.size()
	for key in prov.keys():
		var p: Dictionary = prov[key]
		checks += 1
		if not p.has("surface_to_authored") or not p.has("authored_to_surface"):
			fails += 1
			push_warning("[geomat] missing slot map: " + str(key))
			continue
		var surf: Array = p["surface_to_authored"]
		var auth: Array = p["authored_to_surface"]
		if surf.size() != int(p.get("surface_count", -1)):
			fails += 1
			push_warning("[geomat] surface_to_authored length mismatch: " + str(key))
		if auth.size() != int(p.get("authored_slot_count", -1)):
			fails += 1
			push_warning("[geomat] authored_to_surface length mismatch: " + str(key))
		var dropped: Array = p.get("dropped_authored", [])
		var dropped_slots: Dictionary = {}
		for d in dropped:
			dropped_slots[int(d.get("slot", -1))] = true
		for i in range(auth.size()):
			var v: int = int(auth[i])
			if v >= 0:
				continue
			if not dropped_slots.has(i):
				fails += 1
				push_warning("[geomat] authored slot not mapped or dropped: " + str(key) + " slot " + str(i))
	var td_key := "/Game/Developers/gjasp/SM_ThievesDen"
	if mm.has(td_key):
		var slots: Array = mm[td_key]
		checks += 1
		if slots.size() < 7 or not str(slots[6]).contains("MI_OldManorPanels"):
			fails += 1
			push_warning("[geomat] SM_ThievesDen slot6 != MI_OldManorPanels: " + str(slots[6] if slots.size() > 6 else "NA"))
	var total_dropped: int = 0
	var reason_counts: Dictionary = {}
	for key in prov.keys():
		for d in prov[key].get("dropped_authored", []):
			total_dropped += 1
			var r: String = str(d.get("reason", "unknown"))
			reason_counts[r] = int(reason_counts.get(r, 0)) + 1
	print("GEOMAT_SLOTMAP checks=%d meshes=%d fails=%d total_dropped_surfaces=%d reasons=%s" % [checks, n, fails, total_dropped, str(reason_counts)])
	if fails == 0:
		print("GEOMAT_SLOTMAP PASS")
		quit(0)
	else:
		print("GEOMAT_SLOTMAP FAIL fails=%d" % fails)
		quit(1)


func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())
