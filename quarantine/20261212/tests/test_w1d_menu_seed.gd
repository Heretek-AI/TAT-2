extends SceneTree

var fails: int = 0
var checks: int = 0


func _init() -> void:
	create_timer(30.0).timeout.connect(func() -> void:
		printerr("W1D TIMEOUT")
		quit(2)
	)
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


func _check(ok: bool, what: String, detail: String = "") -> void:
	checks += 1
	if ok:
		print("PASS: ", what)
	else:
		fails += 1
		printerr("FAIL: ", what, (" | " + detail) if detail != "" else "")


func _run() -> void:
	# C3-13: harness static flag replaces the deleted TAT2_UI_NO_STAGE env.
	var _menu0: GDScript = load("res://src/ui/main_menu.gd") as GDScript
	if _menu0 != null:
		_menu0.set("skip_stage_for_test", true)
	await _menu_checks()
	await _seed_checks()
	if _menu0 != null:
		_menu0.set("skip_stage_for_test", false)
	print("W1D_MENU_SEED_SUMMARY: fails=%d checks=%d" % [fails, checks])
	print("W1D_SUMMARY: fails=%d checks=%d" % [fails, checks])
	print("SUMMARY: fails=%d" % fails)
	quit(1 if fails > 0 else 0)


func _menu_checks() -> void:
	var sizes: Array[Vector2i] = [
		Vector2i(1280, 720),
		Vector2i(1920, 1080),
		Vector2i(3840, 2160),
	]
	for sz: Vector2i in sizes:
		root.size = sz
		var menu: Control = (
			load("res://src/ui/main_menu.gd") as GDScript
		).new() as Control
		menu.size = Vector2(sz)
		root.add_child(menu)
		await _wait(8)
		if menu.has_method("apply_menu_responsive_for"):
			menu.call("apply_menu_responsive_for", Vector2(sz))
		await _wait(2)
		var buttons: Array = menu.find_children("*", "Button", true, false)
		var wanted: Array[String] = [
			"PLAY", "SETTINGS", "CREDITS", "QUIT", "TUTORIAL",
		]
		var viewport_rect: Rect2 = Rect2(Vector2.ZERO, Vector2(sz))
		for w: String in wanted:
			var found_btn: Button = null
			for b: Variant in buttons:
				if b is Button:
					var t: String = str((b as Button).text).to_upper()
					if t.find(w) >= 0:
						found_btn = b as Button
						break
			_check(found_btn != null, "menu %dx%d has %s row" % [sz.x, sz.y, w])
			if found_btn != null:
				var r: Rect2 = found_btn.get_global_rect()
				_check(
					viewport_rect.encloses(r),
					"menu %dx%d %s inside viewport" % [sz.x, sz.y, w]
				)
		_check(
			buttons.size() >= 5,
			"menu %dx%d has >=5 buttons (got %d)" % [sz.x, sz.y, buttons.size()]
		)
		var tut: Button = null
		for b: Variant in buttons:
			if b is Button:
				var t: String = str((b as Button).text).to_upper()
				if t.find("TUTORIAL") >= 0:
					tut = b as Button
					break
		if tut != null:
			var rect: Rect2 = tut.get_global_rect()
			_check(
				viewport_rect.encloses(rect),
				"menu %dx%d tutorial inside viewport" % [sz.x, sz.y]
			)
			var min_h: float = tut.get_combined_minimum_size().y
			_check(
				absf(tut.size.y - min_h) < 1.5,
				"menu %dx%d tutorial height %.1f == min %.1f"
				% [sz.x, sz.y, tut.size.y, min_h]
			)
		root.remove_child(menu)
		menu.queue_free()
		await _wait(4)


func _seed_checks() -> void:
	# `--script` main-loop scripts are compiled before autoload singletons are
	# registered, so resolve GameState through the tree instead of the global name.
	var gs: Variant = root.get_node_or_null("GameState")
	if gs == null:
		_check(false, "GameState autoload present")
		return

	# Free play entry path: self-contained, no dependence on prior state.
	gs.reset_run(gs.FREE_PLAY_CONTRACT_ORDER, "guildhall")
	var free_a: int = gs.active_map_seed
	gs.reset_run(gs.FREE_PLAY_CONTRACT_ORDER, "guildhall")
	var free_b: int = gs.active_map_seed
	_check(free_a != 0, "free play seed != 0 (got %d)" % free_a)
	_check(free_b != 0, "free play seed2 != 0 (got %d)" % free_b)
	_check(free_a == free_b, "free play seed stable (%d vs %d)" % [free_a, free_b])

	# Post-capture return entry path.
	gs.reset_run(1, "thieves_den")
	var post_a: int = gs.active_map_seed
	gs.reset_run(1, "thieves_den")
	var post_b: int = gs.active_map_seed
	_check(post_a != 0, "post-capture seed != 0 (got %d)" % post_a)
	_check(post_b != 0, "post-capture seed2 != 0 (got %d)" % post_b)
	_check(post_a == post_b, "post-capture seed stable (%d vs %d)" % [post_a, post_b])

	# Tutorial entry path.
	gs.reset_run(0, "ftue")
	var tut_a: int = gs.active_map_seed
	gs.reset_run(0, "ftue")
	var tut_b: int = gs.active_map_seed
	_check(tut_a != 0, "tutorial seed != 0 (got %d)" % tut_a)
	_check(tut_b != 0, "tutorial seed2 != 0 (got %d)" % tut_b)
	_check(tut_a == tut_b, "tutorial seed stable (%d vs %d)" % [tut_a, tut_b])
