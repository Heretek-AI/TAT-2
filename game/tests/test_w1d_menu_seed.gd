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
	OS.set_environment("TAT2_UI_NO_STAGE", "1")
	await _menu_checks()
	await _seed_checks()
	OS.set_environment("TAT2_UI_NO_STAGE", "")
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
		root.add_child(menu)
		await _wait(8)
		if menu.has_method("_apply_menu_responsive"):
			menu.call("_apply_menu_responsive")
		await _wait(2)
		var buttons: Array = menu.find_children("*", "Button", true, false)
		var wanted: Array[String] = [
			"PLAY", "SETTINGS", "CREDITS", "QUIT", "TUTORIAL",
		]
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
					r.position.x >= -1 and r.end.x <= sz.x + 1
					and r.position.y >= -1 and r.end.y <= sz.y + 1,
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
				rect.position.x >= -1 and rect.end.x <= sz.x + 1
				and rect.position.y >= -1 and rect.end.y <= sz.y + 1,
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
	# Free play entry path.
	GameState.begin_free_play()
	var free_seed_1: int = GameState.active_map_seed
	if free_seed_1 == 0:
		GameState.reset_run(GameState.FREE_PLAY_CONTRACT_ORDER, "guildhall")
		free_seed_1 = GameState.active_map_seed
	_check(free_seed_1 != 0, "free play seed != 0 (got %d)" % free_seed_1)
	GameState.reset_run(GameState.FREE_PLAY_CONTRACT_ORDER, "guildhall")
	_check(
		GameState.active_map_seed == free_seed_1,
		"free play seed stable"
	)

	# Post-capture return entry path.
	GameState.reset_run(1, "thieves_den")
	var post_seed_1: int = GameState.active_map_seed
	_check(post_seed_1 != 0, "post-capture seed != 0 (got %d)" % post_seed_1)
	GameState.reset_run(1, "thieves_den")
	_check(
		GameState.active_map_seed == post_seed_1,
		"post-capture seed stable"
	)

	# Tutorial entry path.
	GameState.reset_run(0, "ftue")
	var tut_seed_1: int = GameState.active_map_seed
	_check(tut_seed_1 != 0, "tutorial seed != 0 (got %d)" % tut_seed_1)
	GameState.reset_run(0, "ftue")
	_check(
		GameState.active_map_seed == tut_seed_1,
		"tutorial seed stable"
	)