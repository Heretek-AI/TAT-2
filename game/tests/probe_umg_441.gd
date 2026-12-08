extends SceneTree
## #441: UMG layout consumer census + builder proof.
##
## Background: `tools/parse_umg.py` used to key its cycle guard on each export's
## top-level `ObjectPath`, which is null in every dump — so every node after the
## first looked like a cycle and all 225 layouts collapsed to a 2-node stub
## (602 widgets total, depth 1). Fixed to key on the export index: 1,982 widgets,
## depth 11, 147 widget types.
##
## This probe pins the regenerated payload, the per-layout disposition census
## (consumable vs reference_only with named unsupported types), and proves the
## builder reproduces each consumable layout's authored node count.
##
## Run: tools/godot --headless --path game --script res://tests/probe_umg_441.gd

const LAYOUTS_DIR := "res://data/generated/ui/layouts"
const DISPOSITIONS := "res://data/generated/ui/layouts/layout_dispositions.json"
const Builder := preload("res://src/ui/umg_layout_builder.gd")

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _count_nodes(n: Variant) -> int:
	if not (n is Dictionary):
		return 0
	var d: Dictionary = n as Dictionary
	var total: int = 1
	for c: Variant in (d.get("children", []) as Array):
		total += _count_nodes(c)
	return total


func _run() -> void:
	await process_frame
	_check(
		FileAccess.file_exists(DISPOSITIONS),
		"disposition census exists",
		"missing " + DISPOSITIONS,
	)
	var doc: Variant = null
	if FileAccess.file_exists(DISPOSITIONS):
		doc = JSON.parse_string(FileAccess.get_file_as_string(DISPOSITIONS))
	_check(doc is Dictionary, "disposition census parses", "unparseable dispositions")
	if not (doc is Dictionary):
		print("UMG_441_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var d: Dictionary = doc as Dictionary
	_check(str(d.get("schema", "")) == "tat2.umg_dispositions/1", "schema is tat2.umg_dispositions/1",
		"schema=%s" % str(d.get("schema", "")))
	var cen: Dictionary = d.get("census", {}) as Dictionary
	print("UMG_441 census ", JSON.stringify(cen))
	_check(int(cen.get("layouts", -1)) == 225, "all 225 layouts classified",
		"layouts=%d (want 225)" % int(cen.get("layouts", -1)))
	var consumable: int = int(cen.get("consumable", -1))
	var reference: int = int(cen.get("reference_only", -1))
	_check(consumable > 0 and reference > 0 and consumable + reference == 225,
		"disposition split adds up (%d consumable / %d reference_only)" % [consumable, reference],
		"split %d + %d != 225" % [consumable, reference])

	var by: Dictionary = d.get("by_widget", {}) as Dictionary
	_check(by.size() == 225, "by_widget covers every layout", "by_widget=%d" % by.size())

	# Every reference_only row must name why; every consumable row must have no
	# unsupported types. This is the "documented reason" half of the issue.
	var bad_reason: Array = []
	var bad_consumable: Array = []
	for w: Variant in by.keys():
		var row: Dictionary = by[w] as Dictionary
		var dispo: String = str(row.get("disposition", ""))
		if dispo == "reference_only":
			# A reference-only row must always name why. Unsupported widget
			# types are the usual reason; "no WidgetTree root in the cook" is a
			# documented authored absence and legitimately carries none.
			var reason: String = str(row.get("reason", ""))
			if reason == "":
				bad_reason.append(str(w) + ":no-reason")
			elif reason.begins_with("unsupported widget types:") \
					and (row.get("unsupported_types", []) as Array).is_empty():
				bad_reason.append(str(w) + ":no-types")
		elif dispo == "consumable":
			if not (row.get("unsupported_types", []) as Array).is_empty():
				bad_consumable.append(str(w))
		else:
			bad_reason.append(str(w) + ":unknown-disposition")
	_check(bad_reason.is_empty(), "every reference-only layout names its unsupported types (bad=%s)" % str(bad_reason.slice(0, 5)),
		"reference-only rows without a reason: %s" % str(bad_reason.slice(0, 8)))
	_check(bad_consumable.is_empty(), "no consumable layout carries an unsupported type",
		"consumable rows with unsupported types: %s" % str(bad_consumable.slice(0, 8)))

	# Builder proof: build every consumable layout and compare node counts with
	# the authored tree. Any shortfall means the builder dropped authored nodes.
	var built: int = 0
	var mismatched: Array = []
	var not_built: Array = []
	for w2: Variant in by.keys():
		var row2: Dictionary = by[w2] as Dictionary
		if str(row2.get("disposition", "")) != "consumable":
			continue
		var rel_file: String = str(row2.get("file", ""))
		var rel: String = LAYOUTS_DIR.path_join(rel_file) if rel_file != "" else ""
		if rel == "" or not FileAccess.file_exists(rel):
			not_built.append(str(w2))
			continue
		var ldoc: Variant = JSON.parse_string(FileAccess.get_file_as_string(rel))
		if not (ldoc is Dictionary):
			not_built.append(str(w2))
			continue
		var tree_v: Variant = (ldoc as Dictionary).get("tree", null)
		if not (tree_v is Dictionary):
			not_built.append(str(w2) + ":no-tree")
			continue
		var tree: Dictionary = tree_v as Dictionary
		var want: int = _count_nodes(tree)
		var root: Control = Builder.build(ldoc as Dictionary)
		var got: int = _count_control(root) if root != null else 0
		if root != null:
			root.queue_free()
		built += 1
		if got != want:
			mismatched.append("%s:%d/%d" % [str(w2), got, want])
	_check(not_built.is_empty(), "every consumable layout file is present in the payload (missing=%s)" % str(not_built.slice(0, 5)),
		"missing layout files for consumable rows: %s" % str(not_built.slice(0, 8)))
	_check(mismatched.is_empty(), "builder reproduces every consumable layout's authored node count (%d built)" % built,
		"node-count mismatch: %s" % str(mismatched.slice(0, 8)))

	# Sample pin: the confirmation dialog is consumable and builds its widgets.
	var sample_row: Dictionary = by.get("BPUI_ConfirmationDialog", {}) as Dictionary
	var sample_file: String = str(sample_row.get("file", ""))
	var sample_rel: String = LAYOUTS_DIR.path_join(sample_file) if sample_file != "" else ""
	_check(sample_rel != "" and FileAccess.file_exists(sample_rel),
		"sample layout present (BPUI_ConfirmationDialog)", "sample layout missing")
	if sample_rel != "" and FileAccess.file_exists(sample_rel):
		var sdoc: Variant = JSON.parse_string(FileAccess.get_file_as_string(sample_rel))
		if sdoc is Dictionary:
			var stree_v: Variant = (sdoc as Dictionary).get("tree", null)
			var stree: Dictionary = stree_v as Dictionary if stree_v is Dictionary else {}
			var swant: int = _count_nodes(stree)
			var sroot: Control = Builder.build(sdoc as Dictionary)
			var sgot: int = _count_control(sroot) if sroot != null else 0
			if sroot != null:
				sroot.queue_free()
			_check(swant >= 15 and sgot == swant,
				"sample dialog builds %d authored widgets (cycle-guard regression)" % swant,
				"sample dialog built %d of %d" % [sgot, swant])

	print("UMG_441_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


func _count_control(n: Node) -> int:
	if n == null:
		return 0
	var total: int = 1
	for c: Node in n.get_children():
		total += _count_control(c)
	return total


