extends SceneTree
## Regression test for ticket 02-01: the prep left-card stack scroll
## (PrepLeftCardsScroll) collapsed to size=(500, 0) with offset_bottom=-674
## because _ensure_stage_size negated the scroll height under a zero bottom
## anchor. At 1280x720 the scroll must have positive height and every card
## must at least intersect the viewport rect.
##
## Run:  tools/godot_locked.sh --headless --path game --script res://tests/test_prep_scroll_visibility.gd

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var prep_script: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	_check(prep_script != null, "02-01 mission_prep_ui.gd loads")
	if prep_script == null:
		print("PREP_SCROLL_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	var mp: Control = prep_script.new() as Control
	mp.size = Vector2(1280, 720)
	root.add_child(mp)
	await process_frame
	await process_frame

	var scroll: ScrollContainer = mp.get_node_or_null("PrepLeftCardsScroll") as ScrollContainer
	_check(scroll != null, "02-01 PrepLeftCardsScroll exists")
	if scroll == null:
		mp.queue_free()
		print("PREP_SCROLL_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	_check(scroll.size.y > 0.0, "02-01 PrepLeftCardsScroll height is positive (size=%s offset_bottom=%.1f)" % [
		str(scroll.size), scroll.offset_bottom,
	], "size=%s offset_bottom=%.1f offset_top=%.1f" % [
		str(scroll.size), scroll.offset_bottom, scroll.offset_top,
	])
	var scroll_rect: Rect2 = scroll.get_global_rect()
	_check(scroll_rect.end.y <= 720.5 and scroll_rect.position.y >= 0.0,
		"02-01 PrepLeftCardsScroll stays inside the 720p viewport (rect=%s)" % str(scroll_rect))

	var viewport_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(root.size))
	var stack: Control = scroll.get_child(0) as Control if scroll.get_child_count() > 0 else null
	_check(stack != null and stack.get_child_count() == 3,
		"02-01 card stack holds three cards (%d)" % (stack.get_child_count() if stack != null else -1))
	if stack != null:
		for card: Node in stack.get_children():
			var cc: Control = card as Control
			if cc == null:
				continue
			var r: Rect2 = cc.get_global_rect()
			_check(r.intersects(viewport_rect),
				"02-01 card %s intersects the viewport (rect=%s)" % [cc.name, str(r)],
				"rect=%s viewport=%s" % [str(r), str(viewport_rect)])

	mp.queue_free()
	await process_frame
	await process_frame
	print("PREP_SCROLL_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
