extends SceneTree
## RE runtime-legs probe (post-constraint-lift): measures PORT runtime
## behaviour for tickets whose static legs are exhausted — prep scroll
## collapse (02-01), Den start-pick (03-28), desk-lamp glass energy
## (03 desk), telescope camera (03 telescope), map-token grow (03 grow).
## Prints PROBE-RE lines only; asserts nothing about UE. Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/probe_re_runtime_legs.gd


func _init() -> void:
	call_deferred("_run")


func _vars_like(node: Node, needle: String) -> void:
	for p: Dictionary in node.get_property_list():
		var pname: String = str(p.get("name", ""))
		if needle in pname.to_lower():
			print("PROBE-RE var ", node.name, ".", pname, " = ", str(node.get(pname)))


func _find_by_script(root_node: Node, suffix: String) -> Array:
	var out: Array = []
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back() as Node
		if n == null:
			continue
		var s: Script = n.get_script() as Script
		if s != null and s.resource_path.ends_with(suffix):
			out.append(n)
		for c: Node in n.get_children():
			stack.append(c)
	return out


func _prep_measure(tag: String) -> void:
	await process_frame
	await process_frame
	var prep: Node = root.find_child("PrepLeftCardsScroll", true, false)
	if prep == null:
		print("PROBE-RE prep[", tag, "] PrepLeftCardsScroll NOT FOUND")
		return
	var sc: ScrollContainer = prep as ScrollContainer
	print("PROBE-RE prep[", tag, "] scroll size=", sc.size,
		" offset_bottom=", sc.offset_bottom, " offset_top=", sc.offset_top,
		" custom_min=", sc.custom_minimum_size)
	if sc.get_child_count() > 0:
		var left: Control = sc.get_child(0) as Control
		var vis: int = 0
		for card: Node in left.get_children():
			var cc: Control = card as Control
			if cc == null:
				continue
			var r: Rect2 = cc.get_global_rect()
			if r.intersects(Rect2(Vector2.ZERO, root.size)):
				vis += 1
			print("PROBE-RE prep[", tag, "] card=", cc.name, " rect=", r)
		print("PROBE-RE prep[", tag, "] visible_cards=", vis, "/", left.get_child_count())


func _run() -> void:
	root.size = Vector2i(1280, 720)
	# --- 02-01 prep scroll at 720p then 1080p ---
	var prep_scr: GDScript = load("res://src/ui/mission_prep_ui.gd") as GDScript
	var prep_node: Node = prep_scr.new()
	root.add_child(prep_node)
	await _prep_measure("720p")
	root.size = Vector2i(1920, 1080)
	await _prep_measure("1080p")
	prep_node.queue_free()
	await process_frame
	await process_frame

	# --- Den boot: start-pick, desk lamp, telescope, map tokens ---
	var helpers_scr: GDScript = load("res://tests/e2e/e2e_helpers.gd") as GDScript
	var h: RefCounted = helpers_scr.new(self)
	var den_res: Dictionary = await h.instantiate_mission(1, 240, 1)
	var mission: Node = den_res.get("mission", null) as Node
	print("PROBE-RE den mission=", mission)
	if mission != null:
		await process_frame
		await physics_frame
		await process_frame
		for pl: Node in h.tree.get_nodes_in_group("player"):
			var p3: Node3D = pl as Node3D
			if p3 != null:
				print("PROBE-RE den player path=", str(pl.get_path()),
					" pos=", p3.global_position,
					" yaw_deg=", rad_to_deg(p3.rotation.y))
		var starts: Array = mission.find_children("*Start*", "Node3D", true)
		for st: Node in starts:
			var s3: Node3D = st as Node3D
			print("PROBE-RE den start node=", st.name, " pos=", s3.global_position,
				" yaw_deg=", rad_to_deg(s3.rotation.y))
		for lamp: Node in _find_by_script(mission, "den_desk_lamp_area.gd"):
			print("PROBE-RE desk node=", lamp.name)
			_vars_like(lamp, "glass")
			_vars_like(lamp, "energy")
			_vars_like(lamp, "bound")
		for tel: Node in _find_by_script(mission, "den_telescope_area.gd"):
			print("PROBE-RE telescope node=", tel.name)
			_vars_like(tel, "cam")
			_vars_like(tel, "fov")
			var cams: Array = tel.find_children("*", "Camera3D", true)
			for cn: Node in cams:
				print("PROBE-RE telescope camera=", cn.name, " fov=", (cn as Camera3D).fov)
		for mc: Node in _find_by_script(mission, "mission_controller.gd"):
			var tokens: Dictionary = mc.get("_den_tokens") as Dictionary
			print("PROBE-RE tokens count=", tokens.size(), " keys=", tokens.keys())
			if tokens.size() > 0:
				var chosen: String = ""
				for k: Variant in tokens.keys():
					if "guild" in str(k).to_lower():
						chosen = str(k)
						break
				if chosen == "":
					chosen = str(tokens.keys()[0])
				mc.set("_den_selected_map_id", chosen)
				mc.call("_update_map_token_highlights")
				await create_timer(0.6).timeout
				for k2: Variant in tokens.keys():
					var mi: Node3D = tokens[k2] as Node3D
					if mi != null and is_instance_valid(mi):
						var base_sc: float = float(mi.get_meta("minis_base", mi.scale.x))
						print("PROBE-RE token id=", str(k2), " scale_x=", mi.scale.x,
							" base=", base_sc, " ratio=", (mi.scale.x / base_sc if base_sc != 0.0 else -1.0),
							" selected=", str(k2) == chosen)
		await h.free_node(mission)
	await process_frame
	await process_frame
	var am_node: Node = root.get_node_or_null("/root/AudioManager")
	if am_node != null and am_node.has_method("cleanup_on_exit"):
		am_node.call("cleanup_on_exit")
		await process_frame
		await process_frame
	VfxManager.cleanup_static_caches()
	GuardAnimationLibrary.cleanup_static_caches()
	ArtNouveauTheme.cleanup_static_caches()
	print("PROBE-RE DONE")
	quit(0)
