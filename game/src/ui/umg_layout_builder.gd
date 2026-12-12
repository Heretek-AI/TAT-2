extends RefCounted
## #441: UMG layout consumer. Builds Godot Control trees from the authored
## `tat2.umg/1` payloads emitted by tools/parse_umg.py.
##
## The payload is a faithful copy of the cooked widget tree (parent -> Slot ->
## Content), so this builder only maps widget classes to their nearest Godot
## control and carries authored slot geometry. It never invents layout: if a
## slot has no anchors/offsets the node keeps Godot's defaults.
##
## `tools/parse_umg.py` classifies every layout: `consumable` when every widget
## type is in UMG_BUILDABLE_TYPES, otherwise `reference_only` with the exact
## unsupported types named. This builder must never be asked to build a
## reference-only layout expecting full parity — `unsupported_types()` reports
## what it had to approximate.

const TYPE_MAP: Dictionary = {
	"CanvasPanel": "Control",
	"Overlay": "Control",
	"VerticalBox": "VBoxContainer",
	"HorizontalBox": "HBoxContainer",
	"GridPanel": "GridContainer",
	"UniformGridPanel": "GridContainer",
	"WidgetSwitcher": "Control",
	"SizeBox": "Control",
	"ScaleBox": "Control",
	"Spacer": "Control",
	"Border": "Panel",
	"Image": "TextureRect",
	"TextBlock": "Label",
	"CommonTextBlock": "Label",
	"RichTextBlock": "RichTextLabel",
}


## Port-only: UMG builder library over generated layouts (225 payloads <-
## extracted/json/UI/**/BPUI_*.json via tools/parse_umg.py) — no runtime consumer in game/src (probe
## only)
static func supports(widget_type: String) -> bool:
	return TYPE_MAP.has(widget_type)


## Unsupported widget types anywhere in [param tree], sorted ([] when the whole
## tree is buildable).
## Port-only: UMG builder library over generated layouts (225 payloads <-
## extracted/json/UI/**/BPUI_*.json via tools/parse_umg.py) — no runtime consumer in game/src (probe
## only)
static func unsupported_types(tree: Dictionary) -> Array:
	var out: Array = []
	var stack: Array = [tree]
	while not stack.is_empty():
		var n: Variant = stack.pop_back()
		if not (n is Dictionary):
			continue
		var d: Dictionary = n as Dictionary
		var t: String = str(d.get("type", ""))
		if t != "" and not supports(t) and not out.has(t):
			out.append(t)
		for c: Variant in (d.get("children", []) as Array):
			stack.append(c)
	out.sort()
	return out


## Build one layout document ({tree: {...}}) into a Control subtree.
## Returns the root Control, or null when the tree is empty.
## Port-only: UMG builder library over generated layouts (225 payloads <-
## extracted/json/UI/**/BPUI_*.json via tools/parse_umg.py) — no runtime consumer in game/src (probe
## only)
static func build(doc: Dictionary) -> Control:
	var tree_v: Variant = doc.get("tree", null)
	if not (tree_v is Dictionary):
		return null
	var root: Control = _build_node(tree_v as Dictionary)
	if root != null:
		root.name = str(doc.get("widget", "UMGLayout"))
	return root


## Port-only: UMG builder library over generated layouts (225 payloads <-
## extracted/json/UI/**/BPUI_*.json via tools/parse_umg.py) — no runtime consumer in game/src (probe
## only)
static func _build_node(node: Dictionary) -> Control:
	var t: String = str(node.get("type", ""))
	var ctrl: Control = null
	match TYPE_MAP.get(t, ""):
		"VBoxContainer":
			ctrl = VBoxContainer.new()
		"HBoxContainer":
			ctrl = HBoxContainer.new()
		"GridContainer":
			ctrl = GridContainer.new()
		"Panel":
			ctrl = Panel.new()
		"TextureRect":
			ctrl = TextureRect.new()
			(ctrl as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			(ctrl as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		"Label":
			ctrl = Label.new()
		"RichTextLabel":
			ctrl = RichTextLabel.new()
			(ctrl as RichTextLabel).bbcode_enabled = true
		_:
			ctrl = Control.new()
	var nm: String = str(node.get("name", ""))
	if nm != "":
		ctrl.name = nm.validate_node_name()
	_apply_slot(ctrl, node.get("slot", null))
	# Authored text survives verbatim; an empty string is left empty.
	var text: Variant = node.get("text", null)
	if text is String and ctrl is Label:
		(ctrl as Label).text = text as String
	elif text is String and ctrl is RichTextLabel:
		(ctrl as RichTextLabel).text = text as String
	# SizeBox: authored minimum size when the payload carries one.
	var min_size: Variant = node.get("min_desired_size", null)
	if min_size is Dictionary:
		var w: float = float((min_size as Dictionary).get("x", 0.0))
		var h: float = float((min_size as Dictionary).get("y", 0.0))
		if w > 0.0 or h > 0.0:
			ctrl.custom_minimum_size = Vector2(w, h)
	for child_v: Variant in (node.get("children", []) as Array):
		if not (child_v is Dictionary):
			continue
		var child: Control = _build_node(child_v as Dictionary)
		if child != null:
			ctrl.add_child(child)
	return ctrl


## Authored slot geometry only: anchors when present, offsets as position/size.
## No slot data leaves the node at Godot defaults.
## Port-only: UMG builder library over generated layouts (225 payloads <-
## extracted/json/UI/**/BPUI_*.json via tools/parse_umg.py) — no runtime consumer in game/src (probe
## only)
static func _apply_slot(ctrl: Control, slot_v: Variant) -> void:
	if not (slot_v is Dictionary):
		return
	var slot: Dictionary = slot_v as Dictionary
	var anchors: Variant = slot.get("anchors", null)
	var offsets: Variant = slot.get("offsets", null)
	if anchors is Dictionary:
		var a: Dictionary = anchors as Dictionary
		var min_a: Variant = a.get("minimum", null)
		var max_a: Variant = a.get("maximum", null)
		if min_a is Dictionary and max_a is Dictionary:
			ctrl.anchor_left = float((min_a as Dictionary).get("x", 0.0))
			ctrl.anchor_top = float((min_a as Dictionary).get("y", 0.0))
			ctrl.anchor_right = float((max_a as Dictionary).get("x", 0.0))
			ctrl.anchor_bottom = float((max_a as Dictionary).get("y", 0.0))
	if offsets is Dictionary:
		var o: Dictionary = offsets as Dictionary
		if o.has("left"):
			ctrl.offset_left = float(o.get("left", 0.0))
		if o.has("top"):
			ctrl.offset_top = float(o.get("top", 0.0))
		if o.has("right"):
			ctrl.offset_right = float(o.get("right", 0.0))
		if o.has("bottom"):
			ctrl.offset_bottom = float(o.get("bottom", 0.0))
