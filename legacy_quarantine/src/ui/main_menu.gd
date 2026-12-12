extends Control
## Main Menu: 3D BeautifulCorner Startscreen backdrop (MacNeish Jeweller) + Title overlay.
## Contract selection lives in the Den map table; there is no journal drawer here.

const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const SettingsUIScript := preload("res://src/ui/settings_ui.gd")
const MobileProfile: GDScript = preload("res://src/core/mobile_profile.gd")
const GuardAnimLibScript: GDScript = preload("res://src/core/animation_library.gd")
const WeatherProfile := preload("res://src/core/weather_profile.gd")
const WeatherVisuals := preload("res://src/core/weather_visuals.gd")
const PerfProfile := preload("res://src/core/perf_profile.gd")
const UIStringsScript := preload("res://src/ui/ui_strings.gd")
const FocusNavScript := preload("res://src/ui/focus_nav.gd")
const ProgressionScript := preload("res://src/core/progression.gd")
const TutorialUIScript := preload("res://src/ui/tutorial_ui.gd")
const LoadingScreenScript := preload("res://src/ui/loading_screen.gd")
const MenuClothScript := preload("res://src/ui/menu_cloth.gd")
const AutoExposureControllerScript := preload("res://src/core/auto_exposure_controller.gd")
const STARTSCREEN_GUARD_GLB: String = "res://assets/ue/Content/Art/Animation/GuardEnforcer/Skin/Base/SK_GuardEnforcer__Preview.glb"
const STARTSCREEN_GUARD_UE_MESH: String = "/Game/Art/Animation/GuardEnforcer/Skin/Base/SK_GuardEnforcer__Preview"
## The startscreen authors its own rain layer (NiagaraActor_8 / NS_Rain_BC in
## BeautifulCorner_Startscreen_P) independent of the lobby weather preset, so
## the shared mission rain builder runs at full intensity. The Niagara spawn
## scalar itself is not recoverable from the cooked actor; APPROXIMATE.
const MENU_RAIN_INTENSITY: float = 1.0
## Title wordmark crop inside T_TaT_Logo_Primary_White.png (2048x2048).
## The authored glyphs occupy x 19..2030, y 389..1657; the rest is transparent
## padding. Keep the crop here so a re-exported texture can be re-fitted
## without hunting for the bbox again.
const STARTSCREEN_LOGO_REGION: Rect2 = Rect2(19, 389, 2012, 1269)
## M3 #1 (KF001 @1920x1080, bright-ink measure): the authored wordmark spans
## x 1330..1789 (459px = 23.9% of width) rows y 304..586, and the menu button
## text column sits x 1331..1455. The ink width is 459/2012 = 22.8% of a
## viewport-filling Logo rect, so at 1920 the Logo rect must be ~2012px wide
## (brush 960x960 centred in the authored box upstream, then scaled) for the
## glyphs to read at reference size. The old fixed 317x200 minimum rendered
## the wordmark at ~1/6 reference width, squashing the two headline rows into
## the "THICKAS" overlap. Size the Logo off the viewport instead: the rect
## size is derived per-frame from the viewport fractions in
## apply_menu_responsive_for (there is no fixed minimum-size constant).
## KF001 menu column (16:9 reference): right edge inset 131px (6.8% of width),
## column left edge at the wordmark left 1330 (69.3%). At 4:3/720p the same
## fractions keep the column on-screen.
const STARTSCREEN_MENU_RIGHT_INSET_FRAC: float = 0.068
const STARTSCREEN_MENU_LEFT_FRAC: float = 0.693
## Wordmark ink height as a fraction of the Logo rect height (1269/2048 of the
## source sheet after the crop is removed = full rect), so logo_h below is the
## rect height that yields the KF001 ink band (283px @1080 = 26.2% of height).
const STARTSCREEN_LOGO_H_FRAC: float = 0.262
## Authored CineCameraActor_0 from MainMenu.json:
## RelativeLocation (-1271.964, 1460.8873, 45.659775) cm -> Godot metres
## RelativeRotation Pitch +13.8 deg, Yaw -46.335075 deg; FieldOfView 76.758446 (16:9) -> vFOV 48.03
## deg.
const STARTSCREEN_CAM_EYE: Vector3 = Vector3(-12.7196, 0.4566, 14.6089)
const STARTSCREEN_CAM_FWD: Vector3 = Vector3(0.67051, 0.238533, -0.702509)
const STARTSCREEN_CAM_FOCUS_M: float = 17.03233
const STARTSCREEN_CAM_VFOV: float = 48.03
const STARTSCREEN_CAM_PITCH_DEG: float = 13.8
## T05-10 cloth (main-menu ONLY): Chaos cloth for the backdrop tarp
## actors, consumed by src/ui/menu_cloth.gd (verlet core + authored
## pinning). Steam: BP_PhysicalCloth (TarpMesh SkeletalMeshComponent ->
## SKM_TarpA, TickInterval 0.04 @ TG_PostPhysics,
## extracted/json/ClothSimulation/BP_PhysicalCloth.json) +
## ChaosClothConfig (SKM_TarpA/B: CollisionThickness 0.0,
## SelfCollisionThickness 1.0, bUseGeodesicDistance false; SKM_TarpC adds
## Density 35.0, no SelfCollisionThickness) / ChaosClothSharedSimConfig
## (MaxIterationCount 1) / ClothingAssetCommon PhysicalMeshData
## (SKM_TarpA/B/C, skeleton_package SK_TarpA/B/C) -- normalised by
## tools/parse_cloth_simulation.py from extracted/json/ClothSimulation.
## Consumer decision: the 12 BP_PhysicalCloth_C placements in
## BeautifulCorner_Startscreen_P bind this config; the 3 coinciding with
## SM_Tarp* statics stay untouched, the other 9 spawn as SKM_TarpA.glb
## drapes. Missions keep SM_Tarp* statics (225 placements), no cloth sim.
## All authored InverseMasses are 0.0 (A 599 / B 542 / C 744 verts) and
## every SelfCollisionVertexSet is empty, so shipped meshes are static
## drapes by authored pinning while the solver honors the authored
## tick/iterations when data frees particles. No authored gravity/wind/
## density-default field exists in the ChaosClothConfig exports, so none
## is invented; missing physical_mesh yields an empty state and leaves
## placements untouched, and missing/unreadable JSON degrades to {}
## (no invented defaults).
const CLOTH_SIMULATION_PATH := "res://data/generated/cloth_simulation.json"
const CLOTH_LEVEL_PATH := (
	"res://data/generated/levels/Menus/MainMenu/"
	+ "BeautifulCorner_Startscreen_P.tatlevel.json"
)
const CLOTH_DRAPE_GLB := "res://assets/ue/Content/ClothSimulation/SKM_TarpA.glb"
const CLOTH_DRAPE_UE_MESH := "/Game/ClothSimulation/SKM_TarpA"
const CLOTH_BP_PACKAGE := "/Game/ClothSimulation/BP_PhysicalCloth"
const CLOTH_ACTOR_CLASS := "BP_PhysicalCloth_C"
## T1-03-E: Left-corner trim specular fix (KF01 shopfront scrollwork).
## The authored trim metals (SM_Trim_SmB_*/MI_Trim*) resolve through the shared
## PBR path with Godot's default specular reflectance (0.5), which blows out
## the pale-gold scrollwork in the left corner under the neon wash. This
## post-pass clamps trim-batch materials to specular <= 0.35 /
## roughness >= 0.45 with per-node overrides only: shared meshes and cached
## materials are never mutated, and no texture is invented (T2-03-E gate).
const STARTSCREEN_TRIM_SPECULAR_MAX := 0.30
const STARTSCREEN_TRIM_ROUGHNESS_MIN := 0.55

## C3-13: harness-only stage-skip flag (replaces the ship-code
## TAT2_UI_NO_STAGE env twin at the backdrop gate below). Test suites
## set this static on the script before building the menu; shipped
## paths always build the backdrop.
static var skip_stage_for_test: bool = false

var _cloth_simulation: Dictionary = {}
var _cloth_state: Dictionary = {}
## No authored accel field exists in the ChaosClothConfig exports (see
## the T05-10 block above), so the bound verlet state advances with zero
## accel; shipped all-pinned data is motionless either way.
var _cloth_accel := Vector3.ZERO
var _menu_cam: Camera3D
var _menu_pp_settings: Dictionary
var _menu_fog_vol: Dictionary
var _menu_preset: Dictionary
var _menu_moon: DirectionalLight3D
var _shop_glow: OmniLight3D
var _menu_rain: Node3D = null
var _sway_t: float = 0.0
var selected_order: int = 1
## A4-08: re-entry latch for the launch chain. The PLAY button stays live
## across the preload-overlay awaits (3 process frames); without the latch
## a second press queued a second deferred scene change, reloading the
## freshly loading mission. Set on entry, cleared only by the deferred
## scene change itself (a failed/aborted launch must re-arm).
var _launching: bool = false
## W10-A INV-1b.4/1b.5/1b.8/1b.9: the menu column is the focus root a closing
## modal re-installs before `FocusNav.restore()`. It used to be a local in
## `_build_ui`, so the handlers had nothing to hand back to.
var _menu_v: VBoxContainer = null
var _menu_logo: Control = null
## M3 #1: the right-wide column anchor; offsets are re-derived from the
## viewport fractions in apply_menu_responsive_for on every resize.
var _menu_right_anchor: Control = null
var _menu_spacer: Control = null
var _quit_btn: Button = null
## Steam: BPUI_TitleScreen Quit -> BPUI_ConfirmationWindow
## (QuitConfirmationWindow, OnQuitGameConfirmed). Non-null while the authored
## quit confirmation window is up; see _open_quit_confirmation().
var _quit_layer: CanvasLayer = null
## C3-04: PLAY / PlayTutorial rows, stored so the decoded
## UpdatePlayButtonVisibility predicate can toggle them after build.
var _play_btn: Button = null
var _tutorial_btn: Button = null
var _settings_btn: Button = null
var _credits_btn: Button = null


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	# QA perf matrix: release export templates do not honour `--script`, so the
	# exported client enters the same runner through this flag. The menu
	# backdrop/UI is skipped entirely; the runner owns the mission and quits.
	if _has_cmdline_arg("--perf-matrix"):
		var perf_script: GDScript = load("res://tests/perf/perf_matrix_runner.gd") as GDScript
		if perf_script == null:
			push_error("[perf] cannot load res://tests/perf/perf_matrix_runner.gd")
			return
		var perf_runner: Node = perf_script.new()
		perf_runner.name = "PerfMatrixRunner"
		add_child(perf_runner)
		return
	# Sentinel: menu chrome routes through res://src/ui/art_nouveau_theme.gd —
	# log it, refuse silent drift. (T9: journal drawer deleted; contract
	# selection lives in the Den map table only — no second deploy path here.)
	print("TAT-2 UI main-menu: theme=res://src/ui/art_nouveau_theme.gd; journal drawer removed (T9)")
	# QA perf envelope: apply before the backdrop/mission builds so the very
	# first Environment sees the requested quality and the viewport the
	# requested scale. Invalid flags stay loud and measure nothing.
	var perf_cfg: Dictionary = PerfProfile.apply_cli(get_tree())
	if not bool(perf_cfg.get("ok", true)):
		for perf_err: Variant in perf_cfg.get("errors", []):
			push_error("[perf] " + str(perf_err))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# C3-13 (02-56 removal): the ship-code TAT2_UI_NO_STAGE env gate is
	# DELETED here too. Focus-walk style suites skip the ~2.7k-mesh
	# startscreen backdrop via the static harness flag
	# skip_stage_for_test (set on the script before building the menu);
	# shipped paths always build the authored backdrop.
	if not skip_stage_for_test:
		_build_3d_backdrop()
	_build_ui()
	_maybe_autostart_contract()


## Port-only: _exit_tree() Godot tree lifecycle glue; no shipped counterpart
func _exit_tree() -> void:
	# Defensive: scene changes free the whole menu, but stop the emitter first
	# so no particle system can outlive the Den transition.
	if _menu_rain != null and is_instance_valid(_menu_rain):
		for child: Node in _menu_rain.get_children():
			if child is GPUParticles3D:
				(child as GPUParticles3D).emitting = false
		_menu_rain.queue_free()
	_menu_rain = null


## Port-only: _process() Godot _process poll/tick glue; shipped ticks are UE actor ticks
func _process(delta: float) -> void:
	## Steam: BP_PhysicalCloth_C TarpMesh TickInterval 0.04 @ TG_PostPhysics
	## (extracted/json/ClothSimulation/BP_PhysicalCloth.json). Advances the
	## bound menu_cloth state on the authored tick cadence; shipped data is
	## all-pinned (InverseMasses 0.0), so motion is a no-op static drape.
	if not _cloth_state.is_empty():
		MenuClothScript.advance(_cloth_state, delta, _cloth_accel)
	_sway_t += delta
	if _menu_cam != null:
		var sway_eye: Vector3 = STARTSCREEN_CAM_EYE + Vector3(
			sin(_sway_t * 0.35) * 0.08,
			cos(_sway_t * 0.25) * 0.04,
			0.0,
		)
		_menu_cam.position = sway_eye
		_menu_cam.look_at(
			STARTSCREEN_CAM_EYE + STARTSCREEN_CAM_FWD * STARTSCREEN_CAM_FOCUS_M,
			Vector3.UP,
		)
	if _shop_glow != null:
		_shop_glow.light_energy = 1.55 + sin(_sway_t * 7.5) * 0.10 + cos(_sway_t * 17.0) * 0.05


## Steam: BPUI_ConfirmationWindow Cancel/GenericBack (inline cite below)
func _unhandled_input(event: InputEvent) -> void:
	# Steam: BPUI_ConfirmationWindow Cancel button carries GenericBack, so
	# ui_cancel dismisses the quit confirmation exactly like its Cancel button.
	if _quit_layer != null and is_instance_valid(_quit_layer) \
			and event.is_action_pressed("ui_cancel"):
		_close_quit_confirmation()
		get_viewport().set_input_as_handled()


## Steam: BP_PhysicalCloth_C TarpMesh (SkeletalMeshComponent -> SKM_TarpA,
## TickInterval 0.04 @ TG_PostPhysics) + SKM_TarpA/B/C ChaosClothConfig /
## ChaosClothSharedSimConfig / ClothingAssetCommon PhysicalMeshData
## (skeleton_package SK_TarpA/B/C) -- see the T05-10 const block above.
## Loads cloth_simulation.json (tools/parse_cloth_simulation.py), builds
## the menu_cloth verlet state for the BP-default drape mesh, binds the
## authored tick interval, and spawns SKM_TarpA.glb instances at the
## cloth-only placements (12 BP_PhysicalCloth_C minus 3 coinciding with
## SM_Tarp* statics). All authored InverseMasses are 0.0, so the bound
## state is a static drape; _process keeps the authored tick cadence.
## Unreadable/missing JSON leaves _cloth_simulation empty and placements
## untouched -- no invented defaults.
## Steam: generated JSON inputs for the cloth bind (cloth_simulation.json
## from SKM_TarpA/B/C ClothingAssetCommon; BeautifulCorner_Startscreen_P
## .tatlevel.json actors[] BP_PhysicalCloth_C). Absent/unreadable/non-object
## JSON binds {} -- no invented defaults, placements untouched.
## Steam: BP_PhysicalCloth cloth records (extracted/json/ClothSimulation/SKM_TarpA.json et al.)
static func _cloth_load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}


## Steam: BP_PhysicalCloth TarpMesh -> SKM_TarpA
## (extracted/json/ClothSimulation/BP_PhysicalCloth.json;
## extracted/json/ClothSimulation/SKM_TarpA.json)
func _bind_menu_cloth_config(scene_root: Node3D, loader: Node) -> void:
	var doc: Dictionary = _cloth_load_json(CLOTH_SIMULATION_PATH)
	_cloth_simulation = doc
	if doc.is_empty() or scene_root == null:
		return
	var level: Dictionary = _cloth_load_json(CLOTH_LEVEL_PATH)
	if level.is_empty():
		print("[main_menu] cloth: WARN level absent/unreadable; placements untouched")
		return
	var placements: Array = MenuClothScript.cloth_only_placements(level)
	var drape_path: String = MenuClothScript.drape_mesh_path(doc)
	var ue_mesh_path: String = drape_path if drape_path != "" else CLOTH_DRAPE_UE_MESH
	var mesh_rec: Dictionary = MenuClothScript.mesh_record(doc, drape_path)
	_cloth_state = MenuClothScript.make_state(mesh_rec)
	_cloth_state["tick_interval"] = MenuClothScript.tick_interval(doc)
	_cloth_accel = Vector3.ZERO
	var bound: int = _spawn_menu_cloth(scene_root, loader, placements, ue_mesh_path)
	var positions_arr: Array = _cloth_state.get("positions", [])
	var pinned: int = MenuClothScript.pinned_count(_cloth_state)
	print(
		"[main_menu] cloth: %d placement(s) bound %s (tick %.3f, iter %d, pinned %d/%d)"
		% [
			bound,
			ue_mesh_path,
			float(_cloth_state.get("tick_interval", 0.0)),
			int(_cloth_state.get("iterations", 0)),
			pinned,
			positions_arr.size(),
		]
	)


## Steam: BP_PhysicalCloth TarpMesh -> SKM_TarpA (SK_TarpA skeleton_package,
## extracted/json/ClothSimulation/SKM_TarpA.json) rendered from
## SKM_TarpA.glb. Instantiates the shared drape mesh at each cloth-only
## placement (transform mirroring LevelLoader._dict_to_transform's generic
## pos/basis/scale path) and binds loader materials by ue_mesh slots.
## Absent GLB skips all placements with a warning. Returns bound count.
## Steam: BP_PhysicalCloth (extracted/json/ClothSimulation/BP_PhysicalCloth.json)
func _spawn_menu_cloth(
	scene_root: Node3D, loader: Node, placements: Array, ue_mesh_path: String
) -> int:
	if placements.is_empty():
		return 0
	if not ResourceLoader.exists(CLOTH_DRAPE_GLB):
		push_warning("[main_menu] cloth: drape GLB absent, skipping placements: " + CLOTH_DRAPE_GLB)
		return 0
	var packed_v: Variant = ResourceLoader.load(CLOTH_DRAPE_GLB)
	if not (packed_v is PackedScene):
		push_warning("[main_menu] cloth: drape GLB not a PackedScene: " + CLOTH_DRAPE_GLB)
		return 0
	var packed: PackedScene = packed_v as PackedScene
	var slots: Array = _menu_cloth_material_slots(loader, ue_mesh_path)
	var bound: int = 0
	for idx: int in placements.size():
		var actor_v: Variant = placements[idx]
		if not (actor_v is Dictionary):
			continue
		var actor: Dictionary = actor_v as Dictionary
		var inst: Node = packed.instantiate()
		if not (inst is Node3D):
			inst.queue_free()
			continue
		var node3d: Node3D = inst as Node3D
		var actor_name: String = str(actor.get("name", "actor_%d" % idx))
		node3d.name = "MenuCloth_" + actor_name
		scene_root.add_child(node3d)
		node3d.transform = _cloth_actor_transform(actor)
		node3d.set_meta("ue_mesh", ue_mesh_path)
		_bind_menu_cloth_materials(node3d, loader, slots)
		bound += 1
	return bound


## Steam: BeautifulCorner_Startscreen_P BP_PhysicalCloth_C actor rows
## (pos/basis/scale, metres) placed by LevelLoader._dict_to_transform
## (game/src/core/level_loader.gd) in the shipped level. Replicates only
## that generic path: Basis from basis-array columns, scaled_local(scale),
## origin from pos; malformed records fall back to identity like the loader.
## Steam: BeautifulCorner_Startscreen_P BP_PhysicalCloth_C actor rows
## (extracted/json/UI/Frontend/BPUI_MainMenu.json backdrop; cloth placements from generated
## tatlevel)
func _cloth_actor_transform(actor: Dictionary) -> Transform3D:
	var pv: Variant = actor.get("pos", [0.0, 0.0, 0.0])
	var bv: Variant = actor.get("basis", [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0])
	var sv: Variant = actor.get("scale", [1.0, 1.0, 1.0])
	var malformed: bool = (
		(actor.has("pos") and not (pv is Array and (pv as Array).size() >= 3))
		or (actor.has("basis") and not (bv is Array and (bv as Array).size() >= 9))
		or (actor.has("scale") and not (sv is Array and (sv as Array).size() >= 3))
	)
	if malformed:
		return Transform3D.IDENTITY
	var p: Array = pv as Array
	var b: Array = bv as Array
	var s: Array = sv as Array
	var basis := Basis(
		Vector3(float(b[0]), float(b[3]), float(b[6])),
		Vector3(float(b[1]), float(b[4]), float(b[7])),
		Vector3(float(b[2]), float(b[5]), float(b[8]))
	).scaled_local(Vector3(float(s[0]), float(s[1]), float(s[2])))
	return Transform3D(basis, Vector3(float(p[0]), float(p[1]), float(p[2])))


## Steam: /Game/ClothSimulation/SKM_TarpA material slots via the loader's
## mesh-material database (same lookup _spawn_startscreen_guard uses for
## SK_GuardEnforcer__Preview). Returns the authored slot paths for
## ue_mesh_path, or [] when the loader has no binding (GLB defaults kept).
## Port-only: material-slot binding for generated cloth GLBs; shipped BP_PhysicalCloth materials
## stay in UE (extracted/json/ClothSimulation/BP_PhysicalCloth.json)
func _menu_cloth_material_slots(loader: Node, ue_mesh_path: String) -> Array:
	if loader == null:
		return []
	var db_v: Variant = loader.get("_mesh_mats_db")
	var slots_v: Variant = null
	if db_v is Dictionary:
		slots_v = (db_v as Dictionary).get(ue_mesh_path, null)
	if not (slots_v is Array):
		var db_low_v: Variant = loader.get("_mesh_mats_db_lower")
		if db_low_v is Dictionary:
			slots_v = (db_low_v as Dictionary).get(ue_mesh_path.to_lower(), null)
	return slots_v as Array if slots_v is Array else []


## Steam: SKM_TarpA.glb surface slots bound to authored materials through
## LevelLoader.get_material_for_ue (see _spawn_startscreen_guard). Empty
## slots keep the GLB default material; cast_shadow stays on (default).
## Port-only: binds generated GLB slots to port materials (see _menu_cloth_material_slots)
func _bind_menu_cloth_materials(node3d: Node3D, loader: Node, slots: Array) -> void:
	var meshes: Array[Node] = []
	if node3d is MeshInstance3D:
		meshes.append(node3d)
	meshes.append_array(node3d.find_children("*", "MeshInstance3D", true, false))
	for m_node: Node in meshes:
		var mi: MeshInstance3D = m_node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if loader == null or slots.is_empty():
			continue
		var count: int = mini(mi.mesh.get_surface_count(), slots.size())
		for s: int in range(count):
			var mat_path: String = str(slots[s])
			if mat_path == "":
				continue
			var mat: Material = loader.call("get_material_for_ue", mat_path) as Material
			if mat != null:
				mi.set_surface_override_material(s, mat)


## True when `want` appears verbatim in user args (after `--`) or engine args.
## Shared by the QA perf matrix entry point; no gameplay path calls it.
## Port-only: CLI arg helper
func _has_cmdline_arg(want: String) -> bool:
	for args: PackedStringArray in [OS.get_cmdline_user_args(), OS.get_cmdline_args()]:
		for arg: String in args:
			if arg == want:
				return true
	return false


## QA hook: `tat2/debug_autostart_contract` is 0 in shipped builds. The mobile
## packaging tool can set it to a contract order to boot straight into a mission;
## `--qa-contract=N` overrides it for export-binary perf and capture runs.
## `--qa-free-play` boots the Contract Inactive Cleanout run on the Guildhall
## hosting order, and `--qa-mission=<id>` picks the mission row by id (a
## side-mission id such as Mission.Guildhall.LootTheRoom becomes a first-class
## Cleanout deploy: banked haul, no hosting-contract credit).
## Port-only: QA/autostart entry seam (no shipped counterpart)
func _maybe_autostart_contract() -> void:
	var order: int = int(ProjectSettings.get_setting("tat2/debug_autostart_contract", 0))
	var mission_id: String = ""
	var free_play: bool = false
	for args: PackedStringArray in [OS.get_cmdline_user_args(), OS.get_cmdline_args()]:
		for arg: String in args:
			if arg.begins_with("--qa-contract="):
				order = int(arg.substr(14))
			elif arg.begins_with("--qa-mission="):
				mission_id = arg.substr(13).strip_edges()
			elif arg == "--qa-free-play":
				free_play = true
	if free_play and order <= 0:
		order = GameState.FREE_PLAY_CONTRACT_ORDER
	if free_play and mission_id == "":
		mission_id = GameState.FREE_PLAY_MISSION_ID
	if order <= 0 and mission_id != "":
		# No explicit order: host the id's mission on the first contract that
		# ships its map (Guildhall LootTheRoom -> Contract 2).
		var mrow_v: Variant = GameData.missions_by_id.get(mission_id, null)
		var want_map: String = str((mrow_v as Dictionary).get("map_id", "")) if mrow_v is Dictionary else ""
		if want_map != "":
			var best: int = 0
			for c_v: Variant in GameData.contracts:
				if not (c_v is Dictionary):
					continue
				var co: int = int((c_v as Dictionary).get("order", 0))
				if co <= 0:
					continue
				if (str(GameData.get_contract_display(co).get("map_id", "")) == want_map
						and (best == 0 or co < best)):
					best = co
			order = best
	if order <= 0:
		return
	var info: Dictionary = GameData.get_contract_display(order)
	var map_id: String = str(info.get("map_id", "old_manor"))
	print(
		"TAT-2 QA autostart contract=",
		order,
		" map=",
		map_id,
		" mission=",
		mission_id,
		" free_play=",
		free_play,
	)
	GameState.active_contract_order = order
	GameState.active_map_id = map_id
	# reset_run() clears active_mission_id on a map change and clears the live
	# free_play flag, so stage both through the same stash the prep/deploy
	# handoff uses; the mission scene republishes them in start_contract().
	if free_play:
		GameState.begin_free_play(mission_id)
	elif mission_id != "" and GameData.is_side_mission(mission_id):
		# A side-mission id (Guildhall Cleanout) is a first-class Cleanout
		# deploy: bank the haul, never credit the hosting contract order.
		GameState.begin_cleanout(mission_id)
	else:
		GameState.end_free_play()
		GameState.end_cleanout()
		if mission_id != "":
			GameState.active_mission_id = mission_id
			GameState.pending_mission_id = mission_id
		else:
			GameState.active_mission_id = ""
			GameState.pending_mission_id = ""
	await _show_preload_overlay(
		str(info.get("title", "")),
		str(info.get("description", "")),
		map_id,
	)
	_change_to_mission_deferred()


## Port-only: Godot SubViewport backdrop reconstruction; shipped startscreen is a UE level
## (BeautifulCorner_Startscreen_P) with no Godot counterpart
func _build_3d_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.scaling_3d_scale = 0.75
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	svc.add_child(vp)

	var scene_root := Node3D.new()
	vp.add_child(scene_root)

	var loader := LevelLoaderScript.new()
	scene_root.add_child(loader)
	var sublevels: Array[String] = [
		"res://data/generated/levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json",
		"res://data/generated/levels/Menus/MainMenu/BeautifulCorner_Startscreen_Lighting.tatlevel.json",
	]
	var load_res: Dictionary = loader.load_sublevels(sublevels, scene_root, null, 32, false)
	_apply_startscreen_trim_specular(scene_root)
	_bind_menu_cloth_config(scene_root, loader)
	# The masked-discard decal cuts its black background, revealing the
	# storefront interior. The port's interior glass/neon is much brighter than
	# the UE reference, so put a dim brown backing just behind the decals
	# (z -0.16, in front of the glass at -0.2) to keep the reference's dark
	# window with the lit display case.
	var backing := MeshInstance3D.new()
	backing.name = "StartscreenInteriorBacking"
	var bq := QuadMesh.new()
	bq.size = Vector2(11.0, 9.0)
	backing.mesh = bq
	backing.position = Vector3(0.5, 5.0, -0.16)
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = Color(0.02, 0.012, 0.010, 0.92)
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	backing.material_override = bmat
	backing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(backing)

	var fog_vol_v: Variant = load_res.get("fog_volume", {})
	_menu_fog_vol = fog_vol_v as Dictionary if fog_vol_v is Dictionary else {}
	var pp_v: Variant = load_res.get("post_process", {})
	var pp_doc: Dictionary = pp_v as Dictionary if pp_v is Dictionary else {}
	var pp_set_v: Variant = pp_doc.get("settings", {})
	_menu_pp_settings = pp_set_v as Dictionary if pp_set_v is Dictionary else {}
	_menu_preset = WeatherProfile.preset_for_map("main_menu")

	_menu_moon = DirectionalLight3D.new()
	_menu_moon.rotation_degrees = Vector3(-13.0, -3.0, 0.0)
	_menu_moon.light_color = Color(0.6039, 0.702, 1.0)
	_menu_moon.light_energy = 0.18
	_menu_moon.shadow_enabled = true
	scene_root.add_child(_menu_moon)
	# WeatherVisuals places the authored moon disc along the light's +Z axis.
	# The authored lobby rotation points +Z behind the camera, so the disc
	# never entered KF01's frame. Aim +Z toward the upper-right sky (the
	# authored light still shines from that direction); the disc, stars and
	# purple haze then share the reference's top-right composition.
	var moon_dir := Vector3(0.82, 0.30, -0.29).normalized()
	_menu_moon.look_at(_menu_moon.global_position - moon_dir, Vector3.UP)

	_menu_cam = Camera3D.new()
	_menu_cam.name = "StartscreenCineCamera"
	_menu_cam.fov = STARTSCREEN_CAM_VFOV
	_menu_cam.position = STARTSCREEN_CAM_EYE
	_menu_cam.current = true
	scene_root.add_child(_menu_cam)
	# Godot 4.7: an Environment assigned to a Camera3D before the camera enters
	# the tree is silently ignored, and a WorldEnvironment inside a SubViewport
	# with own_world_3d registers on the parent world (Viewport.find_world_3d
	# does not see the SubViewport's own world). Assign after add_child so the
	# authored sky/fog/exposure/ambient actually render.
	_menu_cam.look_at(
		STARTSCREEN_CAM_EYE + STARTSCREEN_CAM_FWD * STARTSCREEN_CAM_FOCUS_M,
		Vector3.UP,
	)

	# Tune extracted car headlights (#8/#9, BP_CarBC Temperature 3500K) for warm volumetric mist.
	for child: Node in scene_root.get_children():
		if child is SpotLight3D:
			var sl: SpotLight3D = child as SpotLight3D
			if sl.position.distance_to(Vector3(7.7192, 11.7935, 4.8289)) < 1.0:
				sl.light_color = Color(1.0, 0.82, 0.60)
				sl.light_energy = 8.0
				sl.spot_range = 22.0
				sl.light_volumetric_fog_energy = 2.4
				sl.shadow_enabled = true
			elif float(sl.get_meta("tat_ue_intensity", 0.0)) >= 2500.0 and sl.position.x < -10.0:
				sl.light_color = Color(1.0, 0.80, 0.55)
				sl.spot_angle = 32.0
				sl.spot_attenuation = 2.0
				sl.light_energy = 2.6
				sl.light_volumetric_fog_energy = 2.5

	# Restore missing SM_LightStreetA glowing cream-gold bulb aligned with BP_StreetlightA_C_2 &
	# Spot10.
	var bulb := MeshInstance3D.new()
	bulb.name = "StartscreenStreetlampBulb"
	var bulb_mesh := SphereMesh.new()
	bulb_mesh.radius = 0.24
	bulb_mesh.height = 0.48
	bulb_mesh.radial_segments = 16
	bulb_mesh.rings = 10
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bulb_mat.albedo_color = Color(1.0, 0.90, 0.72)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.84, 0.62)
	bulb_mat.emission_energy_multiplier = 9.0
	bulb_mesh.material = bulb_mat
	bulb.mesh = bulb_mesh
	bulb.position = Vector3(7.72, 12.25, 4.83)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene_root.add_child(bulb)

	# The declared _shop_glow was animated but never created, so the warm
	# shopfront pool in KF01 did not exist.
	_shop_glow = OmniLight3D.new()
	_shop_glow.name = "StartscreenShopGlow"
	_shop_glow.position = Vector3(0.2, 3.2, 1.8)
	_shop_glow.light_color = Color(1.0, 0.72, 0.42)
	_shop_glow.omni_range = 9.0
	_shop_glow.light_energy = 1.55
	_shop_glow.light_volumetric_fog_energy = 1.2
	_shop_glow.shadow_enabled = false
	scene_root.add_child(_shop_glow)

	# The storefront glass decal quads are nearly opaque at z -0.124, so the
	# authored warm shopfront pool cannot light the facade from behind them.
	# These short-range shadowless fills sit in front of the decal plane
	# (z +0.30): two lower fills, one fascia fill, plus a deep interior fill
	# that carries the warm shop through the glass.
	var gold_fill_specs: Array[Dictionary] = [
		{ "name": "StorefrontGoldFillL", "pos": Vector3(-3.5, 2.05, 0.30), "energy": 1.8 },
		{ "name": "StorefrontGoldFillR", "pos": Vector3(2.2, 2.05, 0.30), "energy": 1.8 },
		{ "name": "StorefrontGoldFillMid", "pos": Vector3(-0.7, 4.45, 0.30), "energy": 1.4 },
	]
	for spec: Dictionary in gold_fill_specs:
		var gold_fill := OmniLight3D.new()
		gold_fill.name = String(spec["name"])
		gold_fill.position = spec["pos"] as Vector3
		gold_fill.light_color = Color(1.0, 0.80, 0.48)
		gold_fill.light_energy = float(spec["energy"])
		gold_fill.omni_range = 2.4
		gold_fill.light_volumetric_fog_energy = 0.15
		gold_fill.shadow_enabled = false
		scene_root.add_child(gold_fill)
	var interior_fill := OmniLight3D.new()
	interior_fill.name = "StorefrontInteriorFill"
	interior_fill.position = Vector3(-0.5, 2.6, -1.3)
	interior_fill.light_color = Color(1.0, 0.68, 0.38)
	interior_fill.light_energy = 1.8
	interior_fill.omni_range = 3.5
	interior_fill.omni_attenuation = 1.5
	interior_fill.light_volumetric_fog_energy = 0.15
	interior_fill.shadow_enabled = false
	scene_root.add_child(interior_fill)

	# KF01's storefront is washed magenta by the jeweller neon, not just the
	# warm street lamps. One authored-hue fill (no shadows) puts that colour
	# on the facade while the low ambient keeps the scaffold/street dark.
	var shop_magenta := OmniLight3D.new()
	shop_magenta.name = "StartscreenShopMagenta"
	shop_magenta.position = Vector3(0.5, 4.0, 3.0)
	shop_magenta.light_color = Color(1.0, 0.25, 0.85)
	shop_magenta.light_energy = 1.8
	shop_magenta.omni_range = 12.0
	shop_magenta.omni_attenuation = 1.2
	shop_magenta.shadow_enabled = false
	scene_root.add_child(shop_magenta)

	call_deferred("_bind_menu_env")
	_spawn_startscreen_guard(scene_root, loader)
	_spawn_menu_rain(scene_root)


## Authored startscreen rain layer. The lobby weather preset is clear (rain
## disabled), but BeautifulCorner_Startscreen_P places NS_Rain_BC directly, so
## the rain section is enabled for the shared builder only; everything else in
## the preset (sky/fog/moon) is left untouched. The volume is a child of the
## menu SubViewport scene root, so it is freed with the menu and cannot follow
## the player into the Den.
## Port-only: startscreen rain-layer stand-in (shipped NS_Rain_BC Niagara not convertible; intensity
## scalar STILL_UNVERIFIED)
func _spawn_menu_rain(scene_root: Node3D) -> void:
	if scene_root == null or _menu_preset.is_empty():
		return
	var rain_preset: Dictionary = _menu_preset.duplicate(true)
	var rain_section: Variant = rain_preset.get("rain", {})
	var rain: Dictionary = rain_section as Dictionary if rain_section is Dictionary else {}
	rain["enabled"] = true
	rain["intensity"] = MENU_RAIN_INTENSITY
	rain_preset["rain"] = rain
	_menu_rain = WeatherVisuals.make_rain(scene_root, rain_preset)


## Port-only: backdrop environment/lighting for Godot viewport
func _bind_menu_env() -> void:
	# Godot 4.7: an Environment resource created before this own-world
	# SubViewport has rendered is never picked up by the camera, and a
	# WorldEnvironment inside the SubViewport registers on the parent world
	# (Viewport.find_world_3d misses the SubViewport's own world). Build the
	# environment after the first frames and assign it to the camera, which is
	# the only binding that renders here.
	for _i: int in range(12):
		# The QA autostart (`--qa-free-play`) can change the scene while these
		# frames run; a detached node must not call get_tree() (engine ERROR).
		if not is_inside_tree():
			return
		var tree: SceneTree = get_tree()
		if tree == null:
			return
		await tree.process_frame
	if not is_inside_tree() or get_tree() == null:
		return
	if _menu_cam == null:
		return
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.012, 0.016, 0.036)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.42, 0.72)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.95
	e.glow_enabled = true
	e.glow_intensity = 1.2
	e.glow_bloom = 0.18
	e.glow_hdr_threshold = 1.8
	e.glow_hdr_scale = 3.0
	e.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for gl_i: int in range(5):
		e.set_glow_level(gl_i, true)
	if _menu_moon != null and not _menu_preset.is_empty():
		# C2-04-2 (MISMATCH_CONFIRMED): single owner. WeatherProfile
		# .apply_environment applies the authored lobby preset fog/ambient/
		# exposure (FogDensity 0.02, fog_sky_affect floor 0.0, background
		# energy untouched at 1.0); apply_sky then swaps only the sky dome.
		# Engine.hpp:14622-14652 has no fog_sky_affect / background_energy
		# UE field, so the old menu stamps (1.8 energy, magenta fog, 0.5
		# sky affect, 0.4 aerial) were unauthored second-writer values.
		WeatherProfile.apply_environment(e, _menu_moon, _menu_preset)
		WeatherVisuals.apply_sky(e, _menu_preset, _menu_moon)
	if not MobileProfile.is_mobile():
		# C3-6 single-owner: volumetric fog density/albedo/anisotropy/
		# length/sky_affect come ONLY from WeatherProfile.apply_environment
		# above (authored lobby preset). The old second-writer stamps
		# (0.0012 / (0.55,0.32,0.62) / 0.45 / 45.0 / 0.0) matched neither
		# authored source and are deleted. Desktop still authors the
		# startscreen volumetric enable + SSR/SSIL (E2E T1-03-C/T1-04-C/
		# T2-03-D/T3-09/T4-01).
		# PR#459 #56: the enable must follow the SAME quality gate that
		# initializes the parameters (weather_profile.gd:1287, quality>=1).
		# At low quality apply_environment writes no volumetric params, so
		# an unconditional enable would keep engine defaults (density
		# 0.05, white albedo, sky_affect 1.0) and white out the backdrop.
		var menu_quality: int = WeatherProfile.quality_level()
		e.volumetric_fog_enabled = menu_quality >= 1
		e.ssr_enabled = true
		e.ssr_max_steps = 48
		e.ssr_fade_in = 0.15
		e.ssr_fade_out = 2.0
		e.ssr_depth_tolerance = 0.2
		# Same PR#459 #56 quality gate: low drops SSIL too
		# (weather_profile.gd:267 "0 = low (no volumetric/SSIL/SSR)";
		# apply_gi_and_ao gates SSIL at quality>=2, so medium keeps the
		# menu's authored startscreen SSIL and high is unchanged).
		e.ssil_enabled = menu_quality >= 1
		e.ssil_radius = 4.0
		e.ssil_intensity = 1.1
	_menu_cam.environment = e
	# P4.1b/c parity with mission_controller: `TAT2_AEM=meter` attaches the
	# live CompositorEffect meter here too, so the startscreen adapts to the
	# authored AEM_Basic chain like missions do (fixed is byte-identical:
	# wanted() false creates no node). The menu SubViewport's own-world
	# camera is found by the controller's _ensure_camera().
	if AutoExposureControllerScript.wanted():
		var aem_controller := AutoExposureControllerScript.new()
		if aem_controller.setup(e, _menu_preset, _menu_cam):
			aem_controller.name = "AutoExposureController"
			add_child(aem_controller)
		else:
			aem_controller.free()


## Port-only: backdrop specular trim for generated GLBs
func _apply_startscreen_trim_specular(scene_root: Node3D) -> void:
	if scene_root == null:
		return
	for n: Node in scene_root.find_children("*", "GeometryInstance3D", true, false):
		var gi: GeometryInstance3D = n as GeometryInstance3D
		if gi == null or not gi.has_meta("ue_mesh"):
			continue
		if str(gi.get_meta("ue_mesh")).to_lower().find("trim") < 0:
			continue
		_clamp_trim_node_materials(gi)


## Port-only: backdrop material clamp for generated GLBs
func _clamp_trim_node_materials(gi: GeometryInstance3D) -> void:
	if gi is MeshInstance3D:
		var mi: MeshInstance3D = gi as MeshInstance3D
		if mi.mesh == null:
			return
		for s: int in range(mi.mesh.get_surface_count()):
			var fixed: StandardMaterial3D = _clamped_trim_material(mi.get_active_material(s))
			if fixed != null:
				mi.set_surface_override_material(s, fixed)
	elif gi is MultiMeshInstance3D:
		var mmi: MultiMeshInstance3D = gi as MultiMeshInstance3D
		if mmi.multimesh == null or mmi.multimesh.mesh == null:
			return
		var src_mesh: Mesh = mmi.multimesh.mesh
		var need_dup: bool = false
		for s: int in range(src_mesh.get_surface_count()):
			if _trim_material_needs_clamp(src_mesh.surface_get_material(s)):
				need_dup = true
				break
		if not need_dup:
			return
		# The MultiMesh itself is per-node, but its mesh is a shared loader
		# cache entry: duplicate the (tiny) trim mesh so the clamp cannot
		# leak into other batches or maps.
		var dup_mesh: Mesh = src_mesh.duplicate() as Mesh
		for s: int in range(dup_mesh.get_surface_count()):
			var fixed: StandardMaterial3D = _clamped_trim_material(dup_mesh.surface_get_material(s))
			if fixed != null:
				dup_mesh.surface_set_material(s, fixed)
		mmi.multimesh.mesh = dup_mesh


## Port-only: backdrop trim-material predicate (generated-asset workaround)
static func _trim_material_needs_clamp(m: Material) -> bool:
	if not (m is StandardMaterial3D):
		return false
	var sm: StandardMaterial3D = m as StandardMaterial3D
	return sm.metallic_specular > 0.35 or sm.roughness < 0.45


## Port-only: backdrop trim-material clamp (generated-asset workaround)
static func _clamped_trim_material(m: Material) -> StandardMaterial3D:
	if not _trim_material_needs_clamp(m):
		return null
	var dup: StandardMaterial3D = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
	dup.metallic_specular = minf(dup.metallic_specular, STARTSCREEN_TRIM_SPECULAR_MAX)
	dup.roughness = maxf(dup.roughness, STARTSCREEN_TRIM_ROUGHNESS_MIN)
	return dup


## Spawns the extracted Startscreen idle Constable guard (SkeletalMeshActor_16 from
## BeautifulCorner_Startscreen_P.json) with authored PBR slots and neutral idle clip.
## Port-only: guard preview spawn for backdrop viewport (mesh path authored, staging port-only)
func _spawn_startscreen_guard(scene_root: Node3D, loader: Node) -> void:
	if not ResourceLoader.exists(STARTSCREEN_GUARD_GLB):
		return
	var guard_res: Resource = ResourceLoader.load(STARTSCREEN_GUARD_GLB) as Resource
	if not (guard_res is PackedScene):
		return
	var guard_node: Node = (guard_res as PackedScene).instantiate()
	if not (guard_node is Node3D):
		guard_node.queue_free()
		return
	var g3: Node3D = guard_node as Node3D
	g3.name = "StartscreenIdleConstable"
	g3.position = Vector3(-4.2615, -0.0148, 2.5352)
	g3.rotation_degrees = Vector3(0.0, -18.0, 0.0)
	g3.scale = Vector3(1.1, 1.1, 1.1)
	scene_root.add_child(g3)

	var db_v: Variant = loader.get("_mesh_mats_db")
	var slots_v: Variant = (db_v as Dictionary).get(STARTSCREEN_GUARD_UE_MESH, null) if db_v is Dictionary else null
	if not (slots_v is Array):
		var db_low_v: Variant = loader.get("_mesh_mats_db_lower")
		slots_v = (db_low_v as Dictionary).get(STARTSCREEN_GUARD_UE_MESH.to_lower(), null) if db_low_v is Dictionary else null
	if slots_v is Array:
		var slots: Array = slots_v as Array
		var meshes: Array[Node] = g3.find_children("*", "MeshInstance3D", true, false)
		for m_node: Node in meshes:
			var mi: MeshInstance3D = m_node as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var count: int = mini(mi.mesh.get_surface_count(), slots.size())
			for s: int in range(count):
				var mat_path: String = str(slots[s])
				if mat_path == "":
					# UE's Preview mesh keeps Cornea/Eyes/Overlay unbound; the
					# GLB default for the full-body Overlay slot is an opaque
					# green debug material that hides the real guard. Hide it.
					var hidden := StandardMaterial3D.new()
					hidden.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					hidden.albedo_color = Color(0, 0, 0, 0)
					hidden.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(s, hidden)
					continue
				var mat: Material = loader.call("get_material_for_ue", mat_path) as Material
				if mat != null:
					mi.set_surface_override_material(s, mat)


	var skels: Array[Node] = g3.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		var skel: Skeleton3D = skels[0] as Skeleton3D
		if skel != null and skel.get_parent() != null:
			var alib: GuardAnimationLibrary = GuardAnimLibScript.new()
			if alib.setup("club", skel):
				var anim: Animation = alib._retarget_general(
					"AN_GuardEnforcer_NeutralFresh_Idle",
					false,
					true,
					true,
				)
				if anim != null:
					var ap := AnimationPlayer.new()
					ap.name = "StartscreenGuardAnim"
					g3.add_child(ap)
					ap.root_node = ap.get_path_to(skel.get_parent())
					var lib := AnimationLibrary.new()
					lib.add_animation("neutral_idle", anim)
					ap.add_animation_library("", lib)
					ap.play("neutral_idle")


## Port-only: locale-uppercase helper
func _loc_upper(source: String) -> String:
	var loc: Node = get_node_or_null("/root/Loc")
	if loc != null and loc.has_method("t"):
		return str(loc.call("t", source)).to_upper()
	return source.to_upper()


## Port-only: Godot button factory (labels authored via ST_Screens; widget chrome port-only)
func _make_menu_btn(text: String, font: Font) -> Button:
	# P1 chrome route (audit-ui P1-4): flat left-aligned KF01 menu text keeps its
	# look but reads tokens — IVORY idle / GOLD hover / GOLD_DIM pressed — from
	# res://src/ui/art_nouveau_theme.gd. No inline hex at call sites.
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Authored MenuButton role (CF_Balthazar 48) on the 1280x720 canvas -> 32.
	b.add_theme_font_size_override("font_size", ArtNouveauTheme.PX_MENU_BUTTON)
	b.add_theme_color_override("font_color", ArtNouveauTheme.IVORY)
	b.add_theme_color_override("font_hover_color", ArtNouveauTheme.GOLD)
	b.add_theme_color_override("font_pressed_color", ArtNouveauTheme.GOLD_DIM)
	# KF002 (00:03s): PLAY focused yet white with no box — focused row keeps
	# the idle ivory text colour; authored BPUI_Button_Menu has no focused
	# brush animation (BP_ButtonStyle_Base SingleMaterialBrush=NoDrawType).
	b.add_theme_color_override("font_focus_color", ArtNouveauTheme.IVORY)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if font != null:
		b.add_theme_font_override("font", font)
	return b


## Steam: BPUI_MainMenu (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _build_ui() -> void:
	var menu_font := ResourceLoader.load("res://assets/ue/fonts/Raleway-Regular.ttf") as Font
	var serif := ResourceLoader.load("res://assets/ue/fonts/SourceSerifPro-Bold.ttf") as Font
	# RE-L-18: the authored MenuButton face is CF_Balthazar, not Raleway.
	var display := ArtNouveauTheme.font_display()
	if display != null:
		menu_font = display

	# Right-aligned title & clean vertical menu matching shipped startscreen
	var right_anchor := Control.new()
	_menu_right_anchor = right_anchor
	right_anchor.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	right_anchor.offset_left = -406
	right_anchor.offset_right = -64
	right_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(right_anchor)

	var menu_v := VBoxContainer.new()
	# W10-A INV-1b: member, not a local, so `_on_modal_closed()` can re-ring it.
	_menu_v = menu_v
	menu_v.anchor_left = 0.0
	menu_v.anchor_right = 1.0
	menu_v.anchor_top = 0.26806
	menu_v.anchor_bottom = 0.92
	menu_v.offset_bottom = -24
	menu_v.add_theme_constant_override("separation", 5)
	right_anchor.add_child(menu_v)

	var logo_tex := ResourceLoader.load("res://assets/ue/Raw/Art/UI/Branding/T_TaT_Logo_Primary_White.png") as Texture2D
	if logo_tex != null:
		# Crop the 2048^2 sheet to the wordmark bbox before fitting, otherwise
		# the transparent padding would shrink the glyphs (see
		# STARTSCREEN_LOGO_REGION). EXPAND_IGNORE_SIZE + shrink-begin keeps
		# the rect at its minimum size instead of stretching to the column.
		# M3 #1: the authored region is in 2048-space, but the tracked import
		# sidecars cap this texture at 1024 on load (same class as the spinner
		# #5), so scale the region by loaded/authored or the crop reads the
		# wrong half of the sheet at half size.
		var logo_atlas := AtlasTexture.new()
		logo_atlas.atlas = logo_tex
		var tex_w: float = float(logo_tex.get_width())
		var region_scale: float = tex_w / 2048.0 if tex_w > 0.0 else 1.0
		logo_atlas.region = Rect2(
			STARTSCREEN_LOGO_REGION.position * region_scale,
			STARTSCREEN_LOGO_REGION.size * region_scale,
		)
		var logo := TextureRect.new()
		logo.texture = logo_atlas
		# No fixed minimum size here: apply_menu_responsive_for derives the
		# Logo rect from the viewport on build and every resize (02-32).
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_menu_logo = logo
		menu_v.add_child(logo)
	else:
		var title := Label.new()
		title.text = UIStringsScript.st_upper(
			"ST_Credits", "Game.Title", "Thick As Thieves"
		)
		title.add_theme_font_size_override("font_size", 44)
		if serif != null:
			title.add_theme_font_override("font", serif)
		_menu_logo = title
		menu_v.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 53)
	_menu_spacer = spacer
	menu_v.add_child(spacer)

	# RE-L-02/RE-L-27 + C3-04: the authored PlayTutorial entry
	# (ST_Screens.Screen.MainMenu.PlayTutorial) occupies the FIRST slot of
	# the menu column, before Play (BPUI_MainMenu ButtonsBox slot order).
	# It opens the authored FTUE browser; START TUTORIAL boots the FTUE map
	# set. Visibility is decided by the decoded predicate below
	# (_update_play_button_visibility), applied after the rows are built.
	var tutorial_btn := _make_menu_btn(
		UIStringsScript.st_upper(
			"ST_Screens",
			"Screen.MainMenu.PlayTutorial",
			"Play Tutorial",
		), menu_font)
	_tutorial_btn = tutorial_btn
	tutorial_btn.pressed.connect(_on_tutorial_pressed)
	menu_v.add_child(tutorial_btn)

	var play_btn := _make_menu_btn(
		UIStringsScript.st_upper("ST_Screens", "Screen.MainMenu.Play", "PLAY"),
		menu_font,
	)
	_play_btn = play_btn
	play_btn.pressed.connect(func():
		selected_order = 1
		if AudioManager != null and AudioManager.has_method("play_ui"):
			AudioManager.play_ui("click")
		_launch()
	)
	menu_v.add_child(play_btn)

	var settings_btn := _make_menu_btn(
		UIStringsScript.st_upper("ST_Screens", "Screen.MainMenu.Settings", "SETTINGS"),
		menu_font,
	)
	_settings_btn = settings_btn
	settings_btn.pressed.connect(_on_settings_pressed)
	menu_v.add_child(settings_btn)

	var credits_btn := _make_menu_btn(
		UIStringsScript.st_upper("ST_Screens", "Screen.MainMenu.Credits", "CREDITS"),
		menu_font,
	)
	_credits_btn = credits_btn
	credits_btn.pressed.connect(_on_credits_pressed)
	menu_v.add_child(credits_btn)

	var quit_btn := _make_menu_btn(
		UIStringsScript.st_upper("ST_Screens", "Screen.MainMenu.Quit", "QUIT"),
		menu_font,
	)
	_quit_btn = quit_btn
	quit_btn.pressed.connect(_on_quit_pressed)
	menu_v.add_child(quit_btn)

	# C3-04 (docs/re_validation/cycle3_hud_payout.md): the decoded
	# BPUI_MainMenu UpdatePlayButtonVisibility predicate replaces the old
	# unconditional tutorial hard-hide — tutorial visible iff
	# ftue_state==Unstarted(0) OR Settings.ShowTutorialMapAfterComplete;
	# play visible iff ftue_state!=0 OR
	# Settings.ShowNormalPlayIfTutorialUnstarted (shipped flags both
	# False in generated project_settings.json project.raw). Applied by
	# _update_play_button_visibility() below, before FocusNav install so
	# focus sees the final visibility (FocusNav skips hidden subtrees).

	_apply_menu_responsive()
	if not resized.is_connected(_on_menu_resized):
		resized.connect(_on_menu_resized)

	# C3-04: apply the decoded play/tutorial visibility predicate now that
	# both rows exist (invalid save leaves them untouched).
	_update_play_button_visibility()

	# W9-P3-C3: the authored CommonUI focus model (BP_GetDesiredFocusTarget) has
	# no extractable neighbour table; the port reconstructs it as a tree-order
	# ring and focuses the first row so a pad can enter the menu at all.
	FocusNavScript.install_and_focus(menu_v)

	# NUI1 (native recovery): authored entry point — on activation CommonUI
	# asks BP_GetDesiredFocusTarget, which BPUI_MainMenu implements as
	# GetFirstVisibleChild over ButtonsBox (dump ChildProperties carry
	# CallFunc_GetFirstVisibleChild_ReturnValue). FocusNav grabs the first
	# tree-order control; re-grab the authored first VISIBLE row so a hidden
	# PlayTutorial (ftue != 0 ships) never eats the initial focus.
	var desired: Control = desired_focus_target()
	if desired != null and desired != get_viewport().gui_get_focus_owner():
		desired.grab_focus()

	# T9: no journal drawer. Contract selection, difficulty, and co-op deploy live
	# only in the Den map table (contract_table_ui -> mission_prep_ui -> the T7
	# deploy closure); a menu drawer would be a second deploy path around it.


## Port-only: viewport-resize relayout glue
func _on_menu_resized() -> void:
	_apply_menu_responsive()


## Steam: BPUI_TitleScreen Quit -> BPUI_ConfirmationWindow. The shipped
## TitleScreen owns a `QuitConfirmationWindow` (BPUI_ConfirmationWindow_C)
## pushed on Quit and an `OnQuitGameConfirmed` callback; the window widget
## (`extracted/json/UI/Modal/BPUI_ConfirmationWindow.json`) carries a
## ConfirmationText body plus Confirm/Cancel action buttons set through
## SetConfirmationText / SetConfirmButtonText / SetCancelButtonText, with
## OnConfirmButtonClicked / OnCancelButtonClicked delegates and
## bAutoRestoreFocus=true on its CDO. Body copy is the authored ST_Screens row
## Screen.MainMenu.Quit.Confirmation ("Quit and close the game?"). The
## TitleScreen setter arguments are Blueprint graph bytecode absent from the
## extracted property dumps, so the confirm label is the authored ST_GeneralUI
## "Yes" row (BPUI_ConfirmationDialog's ConfirmButtonText default) and cancel
## is the window's own authored "Cancel" default (its CDO CancelButtonText /
## BPUI_Cancel_Button_Action ButtonText, routed via loc() like hud.gd) — no
## other dialog copy is invented. The window has no title widget, so the modal
## is built title-less, matching the shipped tree.
## Steam: BPUI_TitleScreen Quit -> BPUI_ConfirmationWindow
## (extracted/json/UI/Frontend/BPUI_TitleScreen.json;
## extracted/json/UI/Modal/BPUI_ConfirmationWindow.json)
func _on_quit_pressed() -> void:
	_open_quit_confirmation()


## Steam: BPUI_ConfirmationWindow (SetConfirmationText / SetConfirmButtonText /
## SetCancelButtonText; GenericAccept=Confirm slot 0, GenericBack=Cancel
## slot 1 in HorizontalBox_0). Opens the authored quit confirmation window:
## ST_Screens Screen.MainMenu.Quit.Confirmation body, ST_GeneralUI "Yes"
## confirm, authored "Cancel" cancel.
## Steam: BPUI_ConfirmationWindow (extracted/json/UI/Modal/BPUI_ConfirmationWindow.json)
func _open_quit_confirmation() -> void:
	if _quit_layer != null and is_instance_valid(_quit_layer):
		return
	FocusNavScript.remember()
	var layer := CanvasLayer.new()
	layer.name = "QuitConfirmationLayer"
	layer.layer = 30
	add_child(layer)
	_quit_layer = layer
	var modal: Dictionary = ArtNouveauTheme.make_modal(layer, Vector2(560, 0), "", "")
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer
	var body := Label.new()
	body.name = "QuitConfirmationText"
	body.text = UIStringsScript.st_text(
		"ST_Screens", "Screen.MainMenu.Quit.Confirmation", "Quit and close the game?"
	)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", ArtNouveauTheme.PX_SESSION)
	body.add_theme_color_override("font_color", ArtNouveauTheme.TEAL_TEXT)
	var body_font: Font = ArtNouveauTheme.font_sans()
	if body_font != null:
		body.add_theme_font_override("font", body_font)
	vb.add_child(body)
	var btn_row := HBoxContainer.new()
	btn_row.name = "QuitConfirmationButtons"
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)
	var confirm_btn := Button.new()
	confirm_btn.name = "QuitConfirmButton"
	confirm_btn.text = UIStringsScript.st_text("ST_GeneralUI", "Yes", "Yes")
	confirm_btn.custom_minimum_size = Vector2(180, 42)
	ArtNouveauTheme.style_teal_button(confirm_btn, true, ArtNouveauTheme.PX_BODY)
	confirm_btn.pressed.connect(_on_quit_confirmed)
	btn_row.add_child(confirm_btn)
	var cancel_btn := Button.new()
	cancel_btn.name = "QuitCancelButton"
	cancel_btn.text = UIStringsScript.loc("Cancel")
	cancel_btn.custom_minimum_size = Vector2(180, 42)
	ArtNouveauTheme.style_teal_button(cancel_btn, false, ArtNouveauTheme.PX_BODY)
	cancel_btn.pressed.connect(_close_quit_confirmation)
	btn_row.add_child(cancel_btn)
	FocusNavScript.install_and_focus(vb)


## Steam: BPUI_ConfirmationWindow OnCancelButtonClicked (GenericBack). Dismisses
## the window and hands pad focus back to the menu column.
## Steam: BPUI_ConfirmationWindow OnCancelButtonClicked
## (extracted/json/UI/Modal/BPUI_ConfirmationWindow.json)
func _close_quit_confirmation() -> void:
	if _quit_layer != null and is_instance_valid(_quit_layer):
		_quit_layer.queue_free()
	_quit_layer = null
	_on_modal_closed()


## Steam: BPUI_TitleScreen OnQuitGameConfirmed (confirmation accepted).
func _on_quit_confirmed() -> void:
	_quit_layer = null
	get_tree().quit()


## Port-only: responsive relayout glue (see apply_menu_responsive_for)
func _apply_menu_responsive() -> void:
	var s: Vector2 = Vector2(1920, 1080)
	if get_viewport() != null:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if vp.x > 0 and vp.y > 0:
			s = vp
	apply_menu_responsive_for(s)


## Port-only: responsive fraction layout for Godot viewport sizes (no authored UMG anchor curve
## found)
func apply_menu_responsive_for(size: Vector2) -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 0:
		w = 1920.0
	if h <= 0:
		h = 1080.0
	# M3 #1: KF001 column fractions. The old fixed -406/-64 offsets squeezed a
	# 317px logo at every resolution; derive the column and the wordmark rect
	# from the viewport so 1920x1080 reads reference-sized and 1280x720 keeps
	# the same proportions on-screen. Logo rect width = ink width / ink-share
	# of the crop (459px ink @1920 from a 2012px crop => rect is ~full column
	# width), height from the KF001 ink band fraction.
	var right_inset: float = w * STARTSCREEN_MENU_RIGHT_INSET_FRAC
	var col_left_frac: float = STARTSCREEN_MENU_LEFT_FRAC
	if _menu_right_anchor != null:
		_menu_right_anchor.offset_left = -w * (1.0 - col_left_frac)
		_menu_right_anchor.offset_right = -right_inset
	var logo_h: float = clampf(h * STARTSCREEN_LOGO_H_FRAC, 100.0, 340.0)
	var logo_w: float = logo_h * (STARTSCREEN_LOGO_REGION.size.x / STARTSCREEN_LOGO_REGION.size.y)
	var spacer_h: float = clampf(h * 0.03, 6.0, 53.0)
	if _menu_logo != null:
		_menu_logo.custom_minimum_size = Vector2(logo_w, logo_h)
	if _menu_spacer != null:
		_menu_spacer.custom_minimum_size = Vector2(0, spacer_h)
	if _menu_v != null:
		_menu_v.offset_bottom = -maxf(16.0, h * 0.02)


## Steam: BPUI_MainMenu Settings button (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _on_settings_pressed() -> void:
	# W10-A INV-1b.4/1b.5: remember the opener AND connect the modal's `closed`
	# to the restore step (the HUD pause menu's Settings handler is the pattern).
	# The old code called `remember()` and never connected anything, so closing
	# Settings released focus and left it nowhere: `restore()` was never called.
	FocusNavScript.remember()
	var ui := SettingsUIScript.new()
	add_child(ui)
	if ui.has_signal("closed"):
		ui.connect("closed", _on_modal_closed)
	ui.open_settings()


## Pad focus hand-back for both menu modals: re-ring the menu column and put
## focus on the remembered opener. Pad-only — no mouse events, and no specific
## button is grabbed, so the opener is whatever the player focused.
## Port-only: modal-close focus-return glue
func _on_modal_closed() -> void:
	FocusNavScript.install(_menu_v)
	FocusNavScript.restore()


## C3-04 decoded predicate (BPUI_MainMenu UpdatePlayButtonVisibility,
## docs/re_validation/cycle3_hud_payout.md ticket C3-04): invalid save
## leaves both rows untouched (bytecode jump before any SetVisibility);
## otherwise tutorial visible iff ftue_state==Unstarted(0) OR
## Settings.ShowTutorialMapAfterComplete, play visible iff
## ftue_state!=0 OR Settings.ShowNormalPlayIfTutorialUnstarted (shipped
## flags both False). SaveSystem access is defensive (autoload lookup +
## has_method guards) so a missing/older save layer falls back to
## Unstarted with both rows untouched only when the save is invalid.
## Steam: BPUI_MainMenu UpdatePlayButtonVisibility (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _update_play_button_visibility() -> void:
	if _play_btn == null or _tutorial_btn == null:
		return
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null:
		return
	if ss.has_method("has_load_failure") and bool(ss.call("has_load_failure")):
		return
	if "_load_failed" in ss and bool(ss.get("_load_failed")):
		return
	var state: int = 0
	if ss.has_method("get_ftue_state"):
		state = int(ss.call("get_ftue_state"))
	var prog: RefCounted = ProgressionScript.new()
	var tut_after: bool = bool(prog.call("show_tutorial_map_after_complete")) \
		if prog.has_method("show_tutorial_map_after_complete") else false
	var normal_unstarted: bool = bool(prog.call("show_normal_play_if_tutorial_unstarted")) \
		if prog.has_method("show_normal_play_if_tutorial_unstarted") else false
	_apply_play_button_visibility(state, tut_after, normal_unstarted)


## Pure half of the C3-04 predicate: row visibility from (state, flags)
## only, so the shipped-flags truth table can be pinned without a save.
## Steam: BPUI_MainMenu UpdatePlayButtonVisibility (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _apply_play_button_visibility(
	state: int,
	show_tut_after: bool,
	show_normal_unstarted: bool,
) -> void:
	if _tutorial_btn != null:
		_tutorial_btn.visible = (state == 0) or show_tut_after
	if _play_btn != null:
		_play_btn.visible = (state != 0) or show_normal_unstarted


## NUI1: authored `BP_GetDesiredFocusTarget` (BPUI_MainMenu). The dump's
## function carries `CallFunc_GetFirstVisibleChild_ReturnValue`: return the
## first VISIBLE row of ButtonsBox in authored slot order
## (VerticalBoxSlot_7 PlayTutorial, _8 Play, _10 Settings, _0 Credits,
## _12 Quit — ButtonsBox Slots list order in BPUI_MainMenu.json). Hidden
## rows (the C3-04 ftue predicate above) are skipped exactly as UMG's
## GetFirstVisibleChild skips collapsed widgets. Null when no row shows.
## Steam: BPUI_MainMenu BP_GetDesiredFocusTarget (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func desired_focus_target() -> Control:
	for row: Button in [_tutorial_btn, _play_btn, _settings_btn, _credits_btn, _quit_btn]:
		if row != null and is_instance_valid(row) and row.visible and row.is_visible_in_tree() \
				and not row.disabled:
			return row
	return null


## Authored FTUE entry: the browser lists every ST_Tutorial row; its
## START TUTORIAL button boots the authored FTUE map set (GameData.get_ftue_sublevels,
## which mission_controller loads as active_map_id "ftue").
## Steam: BPUI_MainMenu PlayTutorial button (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _on_tutorial_pressed() -> void:
	# W10-A INV-1b.8/1b.9: same restore connection as Settings. TutorialUI
	# releases focus and emits `closed` (tutorial_ui.gd:115-121) but does not
	# free itself, so the handler owns the focus hand-back only.
	FocusNavScript.remember()
	var ui: CanvasLayer = TutorialUIScript.new() as CanvasLayer
	add_child(ui)
	if ui.has_signal("closed"):
		ui.connect("closed", _on_modal_closed)
	if ui.has_signal("start_tutorial_requested"):
		ui.connect("start_tutorial_requested", _start_tutorial_mission)
	ui.call("open_tutorial")


## Swarm #4: show the authored loading overlay BEFORE the scene switch so
## the click frame never sits on a frozen menu while mission_controller
## _ready/start_contract runs its synchronous pre-overlay setup. The overlay
## is root-level PROCESS_MODE_ALWAYS; mission_controller creates a second one
## for the real load and frees it. This menu instance is a tree-root child,
## so `change_scene_to_file` does NOT free it with the menu scene (W5 live
## playthrough: it sat as a permanent full-screen Loading... over the
## running mission). It finishes itself instead: `_watch_for_mission_ready`
## (deferred, in the overlay's own process mode) polls each frame for the
## incoming mission scene and connects its `mission_ready` to the overlay's
## finish — the same signal boundary mission_controller uses for its own
## instance. The poll self-terminates on mission_ready or when the overlay
## is freed; a mission that never becomes current_scene leaves the overlay
## visible (correct: nothing to reveal yet).
## Port-only: boot preload overlay glue (shipped flow is BPUI_TitleScreen login/queue, not
## reproduced)
func _show_preload_overlay(title: String, clue: String, map_id: String) -> void:
	var loading: Node = LoadingScreenScript.new()
	# Deferred add: the autostart path calls this from _ready while the root
	# is still setting up children (add_child would fail busy-parent; the
	# runtime-smoke scan rejects that engine error).
	get_tree().root.add_child.call_deferred(loading)
	await get_tree().process_frame
	# A4-08/A4-13: this coroutine can outlive the menu (autostart/second
	# launch frees it): re-check self and the root-level overlay before
	# every deref; a freed overlay is never touched again.
	if not is_instance_valid(self) or not is_instance_valid(loading):
		return
	if loading.has_method("_watch_for_mission_ready"):
		loading.call("_watch_for_mission_ready")
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_instance_valid(loading):
		return
	if loading.has_method("start_loading"):
		loading.call("start_loading", title, clue, map_id)
	if loading.has_method("set_progress"):
		loading.call("set_progress", 0.05, "")
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_instance_valid(loading):
		return


## Port-only: Godot scene-change deferral glue
func _change_to_mission_deferred() -> void:
	# A4-08: deferred calls onto the SceneTree itself are never dropped on
	# free; the _launching latch (not the free) is what guarantees exactly
	# one queued scene change per launch entry.
	get_tree().call_deferred("change_scene_to_file", "res://scenes/mission.tscn")


## Port-only: FTUE launch seam (DA_Tutorial step engine absent; see tutorial_ui.gd)
func _start_tutorial_mission() -> void:
	if _launching:
		return
	_launching = true
	GameState.active_contract_order = 0
	GameState.end_free_play()
	GameState.end_cleanout()
	GameState.active_map_id = "ftue"
	GameState.active_mission_id = "Mission.Tutorial.Single"
	GameState.pending_mission_id = "Mission.Tutorial.Single"
	GameState.free_play_pending = false
	GameState.cleanout_pending = false
	GameState.pending_cleanout_mission_id = ""
	await _show_preload_overlay("", "", "ftue")
	if not is_instance_valid(self):
		return
	_change_to_mission_deferred()


## T9: PLAY is a quick boot into the default contract. Full contract selection,
## difficulty, thief, and co-op deploy live only in the Den map table, which
## threads active_mission_id + active_mission_mode across reset_run (T7).
## Port-only: contract launch seam (shipped PLAY -> ThievesDen; delta STILL_UNVERIFIED per team09
## T09-02)
func _launch() -> void:
	if _launching:
		return
	_launching = true
	GameState.active_contract_order = selected_order
	GameState.end_free_play()
	GameState.end_cleanout()
	var info: Dictionary = GameData.get_contract_display(selected_order)
	var map_id: String = str(info.get("map_id", "old_manor"))
	GameState.active_map_id = map_id
	GameState.active_mission_id = ""
	GameState.pending_mission_id = ""
	GameState.free_play_pending = false
	GameState.cleanout_pending = false
	GameState.pending_cleanout_mission_id = ""
	await _show_preload_overlay(
		str(info.get("title", "")),
		str(info.get("description", "")),
		map_id,
	)
	if not is_instance_valid(self):
		return
	_change_to_mission_deferred()


## Steam: BPUI_MainMenu Credits button (extracted/json/UI/Frontend/BPUI_MainMenu.json)
func _on_credits_pressed() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var modal: Dictionary = ArtNouveauTheme.make_modal(layer, Vector2(640, 480),
		UIStringsScript.st_upper("ST_Credits", "Section.Credits", "Credits"),
		UIStringsScript.st_text(
			"ST_Credits",
			"Game.Title",
			"Thick As Thieves",
		) + UIStringsScript.loc(" — OtherSide Entertainment / Megabit")) ## PORT COPY tail
	var vb: VBoxContainer = modal["vbox"] as VBoxContainer
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	var list_vb: VBoxContainer = VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vb)
	var entries: Array[String] = []
	if FileAccess.file_exists("res://data/generated/tables/UI/Credits/DT_Credits.json"):
		var f: FileAccess = FileAccess.open(
			"res://data/generated/tables/UI/Credits/DT_Credits.json",
			FileAccess.READ,
		)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var rows: Variant = (parsed as Dictionary).get("rows", {})
				if rows is Dictionary:
					for k: Variant in (rows as Dictionary).keys():
						var r: Variant = (rows as Dictionary)[k]
						if r is Dictionary:
							var rd: Dictionary = r as Dictionary
							# M3 #2: DT_Credits stores the display strings in
							# PrimaryText/SecondaryText (46/78 non-empty rows);
							# Name is populated on exactly one row and Role on
							# 132, so reading Name/Role rendered one person.
							# Fall back to Name/Role when the primary/second
							# fields are empty so no authored text is lost.
							var n_dict: Variant = rd.get("PrimaryText", {})
							var r_dict: Variant = rd.get("SecondaryText", {})
							var nm: String = str((n_dict as Dictionary).get("SourceString", "")) if n_dict is Dictionary else ""
							var rl: String = str((r_dict as Dictionary).get("SourceString", "")) if r_dict is Dictionary else ""
							if nm == "" or nm == "None":
								var nm_alt: Variant = rd.get("Name", {})
								nm = str((nm_alt as Dictionary).get("SourceString", "")) if nm_alt is Dictionary else ""
							if rl == "" or rl == "None":
								var rl_alt: Variant = rd.get("Role", {})
								rl = str((rl_alt as Dictionary).get("SourceString", "")) if rl_alt is Dictionary else ""
							if nm != "" and nm != "None":
								entries.append("%s  —  %s" % [nm, rl] if rl != "" and rl != "None" else nm)
							if entries.size() >= 80:
								break
	if entries.is_empty():
		# Authored company row + the port's own credit lines (only shown when the
		# authored DT_Credits table is unreadable).
		entries = [
			UIStringsScript.st_text("ST_Credits", "Company.Otherside", "Otherside Entertainment"),
			UIStringsScript.loc("Warren Spector — Studio Director"), ## PORT COPY (no authored row)
			UIStringsScript.loc("Paul Neurath — Executive Producer"), ## PORT COPY (no authored row)
			UIStringsScript.loc("Godot 4.7 Port — TAT-2")] ## PORT COPY (no authored row)
	for line: String in entries:
		var lbl: Label = Label.new()
		lbl.text = line
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		# P1 chrome route: credits body reads TEAL_TEXT (was inline 0.86/0.90/0.92).
		lbl.add_theme_color_override("font_color", ArtNouveauTheme.TEAL_TEXT)
		list_vb.add_child(lbl)
	var close_btn: Button = Button.new()
	close_btn.text = UIStringsScript.st_upper("ST_Interactables", "PromptClose", "Close")
	ArtNouveauTheme.style_button(close_btn, true)
	close_btn.pressed.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
	)
	vb.add_child(close_btn)
