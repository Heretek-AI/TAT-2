extends SceneTree
## W5 offline pivot A/B capture: Den candelabra fixture A + flame system,
## fixed camera, pivot OFF then ON, save both PNGs + bright-centroid stats.
## Run under Xvfb/Vulkan via tools/godot_locked.sh (serialized).

const OUT_DIR := "/tmp/opencode/candle_ab"
const FIXTURE := Vector3(6.0089, 40.7135, 275.3125)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for i: int in range(n):
		await process_frame


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var host := Node3D.new()
	root.add_child(host)
	var ll: Node = (load("res://src/core/level_loader.gd") as GDScript).new()
	root.add_child(ll)
	await process_frame
	# Environment: dark room so flames read; camera 1.2 m in front (+Z side
	# looking -Z... fixture faces +Z? camera at fixture + (0,0.5,1.4) look_at).
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.25, 0.25, 0.3)
	env.ambient_light_energy = 0.6
	we.environment = env
	host.add_child(we)
	# Candelabra mesh at fixture (authored record incl. scale 1.2546).
	var doc: Dictionary = (
		JSON.parse_string(
			FileAccess.get_file_as_string(
				"res://data/generated/levels/ThievesDen/ThievesDen_Geo.tatlevel.json"
			)
		)
		as Dictionary
	)
	var placed_mesh: String = ""
	var placed_basis: Array = []
	var placed_scale := Vector3.ONE
	for m_v: Variant in doc.get("meshes", []) as Array:
		var m: Dictionary = m_v as Dictionary
		var pp: Array = m.get("pos", []) as Array
		if (
			pp.size() >= 3
			and Vector3(float(pp[0]), float(pp[1]), float(pp[2])).distance_to(FIXTURE) < 0.01
		):
			placed_mesh = str(m.get("mesh", ""))
			placed_basis = m.get("basis", []) as Array
			var sc: Array = m.get("scale", [1.0, 1.0, 1.0]) as Array
			placed_scale = Vector3(float(sc[0]), float(sc[1]), float(sc[2]))
			break
	print("CANDLE_AB mesh=", placed_mesh)
	var info: Dictionary = ll.call("_get_mesh_and_shape", placed_mesh) as Dictionary
	var mesh: Mesh = info.get("mesh") as Mesh
	if mesh != null:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = FIXTURE
		mi.scale = placed_scale
		if placed_basis.size() == 9:
			mi.basis = (
				(
					Basis(
						Vector3(
							float(placed_basis[0]), float(placed_basis[3]), float(placed_basis[6])
						),
						Vector3(
							float(placed_basis[1]), float(placed_basis[4]), float(placed_basis[7])
						),
						Vector3(
							float(placed_basis[2]), float(placed_basis[5]), float(placed_basis[8])
						),
					)
					.orthonormalized()
				)
				* Basis.from_scale(placed_scale)
			)
		host.add_child(mi)
	# Flame instances for fixture A only.
	var records: Array = []
	for r_v: Variant in doc.get("niagara", []) as Array:
		var r: Dictionary = r_v as Dictionary
		var asset: String = str(r.get("asset", ""))
		if asset.find("Candelabras_Flame") >= 0 and asset.find("_Out") < 0:
			var pp2: Array = r.get("pos", []) as Array
			if pp2.size() >= 3:
				var pv := Vector3(float(pp2[0]), float(pp2[1]), float(pp2[2]))
				if pv.distance_to(FIXTURE) < 1.0:
					records.append(r)
	print("CANDLE_AB records=", records.size())
	var ctx: Dictionary = { "parent": host, "niagara_log": true }
	ll.call("_spawn_level_niagara", { "niagara": records }, ctx)
	# Camera.
	var cam := Camera3D.new()
	cam.position = FIXTURE + Vector3(0.0, 0.45, 1.35)
	host.add_child(cam)
	cam.look_at(FIXTURE + Vector3(0.0, 0.35, 0.0), Vector3.UP)
	cam.fov = 50.0
	cam.current = true
	var omni := OmniLight3D.new()
	omni.position = FIXTURE + Vector3(0.0, 0.8, 0.8)
	omni.light_energy = 1.2
	host.add_child(omni)
	await _wait(30)
	await RenderingServer.frame_post_draw
	_capture("pivot_off")
	# Toggle pivot on the spawned candle materials.
	for child: Node in host.get_children():
		if child.name.begins_with("LevelNiagara_NS_Candelabras_Flame"):
			var mmi: MultiMeshInstance3D = child as MultiMeshInstance3D
			var sm: ShaderMaterial = mmi.material_override as ShaderMaterial
			if sm != null:
				sm.set_shader_parameter("subuv_pivot_bottom", true)
	await _wait(20)
	await RenderingServer.frame_post_draw
	_capture("pivot_on")
	# W5 size A/B: shrink instances by authored placement scale (1/1.2546)
	# via instance basis rescale — tests double-apply hypothesis offline.
	for child2: Node in host.get_children():
		if child2.name.begins_with("LevelNiagara_NS_Candelabras_Flame"):
			var mmi2: MultiMeshInstance3D = child2 as MultiMeshInstance3D
			var mm: MultiMesh = mmi2.multimesh
			for i: int in range(mm.instance_count):
				var lt: Transform3D = mm.get_instance_transform(i)
				lt.basis = lt.basis.scaled_local(Vector3.ONE / 1.2546)
				mm.set_instance_transform(i, lt)
	await _wait(20)
	await RenderingServer.frame_post_draw
	_capture("size_no_placement_scale")
	# W5 180-degree hypothesis (user live observation): rotate flame instance
	# origins 180 deg about fixture Y axis; if flames land on wicks, the
	# placement basis conversion mirrors XZ for these records.
	for child3: Node in host.get_children():
		if child3.name.begins_with("LevelNiagara_NS_Candelabras_Flame"):
			var mmi3: MultiMeshInstance3D = child3 as MultiMeshInstance3D
			var mm3: MultiMesh = mmi3.multimesh
			for i3: int in range(mm3.instance_count):
				var lt3: Transform3D = mm3.get_instance_transform(i3)
				var world: Vector3 = mmi3.global_transform * lt3.origin
				var refl := Vector3(2.0 * FIXTURE.x - world.x, world.y, 2.0 * FIXTURE.z - world.z)
				var local: Vector3 = mmi3.global_transform.affine_inverse() * refl
				lt3.origin = local
				mm3.set_instance_transform(i3, lt3)
	await _wait(20)
	await RenderingServer.frame_post_draw
	_capture("rot180")
	print("CANDLE_AB done")
	quit(0)


func _capture(tag: String) -> void:
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		print("CANDLE_AB ", tag, " EMPTY")
		return
	var path: String = OUT_DIR + "/" + tag + ".png"
	var err: int = img.save_png(path)
	print("CANDLE_AB ", tag, " err=", err, " size=", str(img.get_size()), " path=", path)
