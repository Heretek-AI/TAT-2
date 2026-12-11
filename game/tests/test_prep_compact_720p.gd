extends SceneTree
## 720p compactness pin for the prep left card stack (Wave-2 02, extends 02-01):
## at 1280x720 all three cards (Location/Mission/Contract) must be FULLY inside
## the viewport with NO scrolling — stack content height <= scroll viewport
## height. Authored BriefingPanel shows all three at once at any resolution.
##
## Run:  tools/godot_locked.sh --headless --path game --script res://tests/test_prep_compact_720p.gd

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
	# C3-13: harness static flag replaces the deleted TAT2_UI_NO_STAGE env.
	var _prep0: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	if _prep0 != null:
		_prep0.set("skip_stage_for_test", true)
	root.size = Vector2i(1280, 720)
	var prep_script: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	_check(prep_script != null, "compact720 mission_prep_ui.gd loads")
	if prep_script == null:
		print("PREP_COMPACT_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	var mp: Control = prep_script.new() as Control
	mp.size = Vector2(1280, 720)
	root.add_child(mp)
	await process_frame
	await process_frame
	await process_frame
	await process_frame

	var scroll: ScrollContainer = mp.get_node_or_null("PrepLeftCardsScroll") as ScrollContainer
	_check(scroll != null, "compact720 PrepLeftCardsScroll exists")
	if scroll == null:
		mp.queue_free()
		print("PREP_COMPACT_SUMMARY: fails=%d checks=%d" % [fails, checks])
		quit(1)
		return
	_check(scroll.size.y > 0.0, "compact720 scroll height positive (size=%s)" % str(scroll.size),
		"size=%s offset_bottom=%.1f" % [str(scroll.size), scroll.offset_bottom])

	var stack: Control = scroll.get_child(0) as Control if scroll.get_child_count() > 0 else null
	_check(stack != null and stack.get_child_count() == 3,
		"compact720 card stack holds three cards (%d)" % (stack.get_child_count() if stack != null else -1))
	if stack != null:
		var vp_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
		var measured: String = ""
		for card: Node in stack.get_children():
			var cc: Control = card as Control
			if cc == null:
				continue
			var r: Rect2 = cc.get_global_rect()
			measured += " %s[top=%.1f h=%.1f bottom=%.1f]" % [
				cc.name,
				r.position.y,
				r.size.y,
				r.end.y,
			]
			_check(r.position.x >= -0.5 and r.position.y >= -0.5 and r.end.x <= 1280.5 and r.end.y <= 720.5,
				"compact720 card %s fully inside 1280x720 viewport (rect=%s)" % [cc.name, str(r)],
				"rect=%s viewport=%s" % [str(r), str(vp_rect)])
		print("MEASURE720 cards:%s stack_h=%.1f scroll_h=%.1f stack_rect=%s scroll_rect=%s" % [
			measured, stack.size.y, scroll.size.y, str(stack.get_global_rect()), str(scroll.get_global_rect())])
		_check(stack.size.y <= scroll.size.y + 0.5,
			"compact720 content height <= scroll viewport height (content=%.1f viewport=%.1f)" % [
				stack.size.y,
				scroll.size.y,
			],
			"content=%.1f viewport=%.1f" % [stack.size.y, scroll.size.y])

	mp.queue_free()
	await process_frame
	await process_frame
	print("PREP_COMPACT_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
