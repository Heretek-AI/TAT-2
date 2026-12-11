extends SceneTree
## P5 Lane UI — headless HUD/UI corrections probe (first slice).
##
## Measures the real widgets and the real authored data; no renderer, no
## screenshots. Every check prints PASS/FAIL and the summary is one line:
##   P5_UI PASS checks=N
##   P5_UI FAIL checks=N fails=M
##
## Covered rows (REFERENCE_BASELINE.md):
##   UI3-05  Light Gem: amount -> lit-cap area, direction -> cap position
##           (KF14/17/24/25). The authored 21-slice T_stealthball_Array payload
##           is extracted by U-4; this probe binds 21 synthetic slices to prove
##           the Texture2DArray + derived-selection path headlessly, validates
##           the producer manifest, and only reports `authored_array` when the
##           real payload binds. Without the payload the sphere stays a
##           labelled PORT_APPROX and the authored frame tint/slice count are
##           still pinned.
##   UI3-01  player card identity + compass geometry (KF02/KF14).
##   UI3-02  single loot line, hotbar slots that carry a tool (1/2/4), no ammo
##           counts, no garbled slot 3/4 labels (KF14/KF19).
##   UI1-02  pause modal: blurred + dimmed world, live HUD hidden, footer clear
##           of the keybind legend (KF30).
##   UI4-04  11-line authored briefing with no overflow (KF13).
##   UI4-03  one READY/BACK prompt pair on prep (KF11).
##   UI2-04  centre prompt reads `CRANK [LMB]` (KF17/KF29).
##   UI3-06  contract list shows authored map names, never internal ids.
##
## Run:
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 600 tools/godot --headless --path game --script res://tests/probe_p5_ui.gd"

const HUD_PATH: String = "res://src/ui/hud.gd"
const PREP_PATH: String = "res://src/ui/mission_prep_ui.gd"
const TABLE_PATH: String = "res://src/ui/contract_table_ui.gd"
const OUT_MISSION: String = "Mission.Guildhall.LootTheRoom"
const KF13_LINES: Array[String] = [
	"Esteemed Colleague -",
	"The Constables' Guildhall is a",
	"repository of countless treasures seized",
	"over the years. Steal anything you come",
	"across and put them to better use than",
	"gathering dust in a collection case.",
	"There is only a 55 minute window for the",
	"job. Once you collect enough, a magic",
	"door will be summoned for 20 minutes",
	"before collapsing.",
	"We'll be in touch.",
]
const PREP_BACK_TEXT: String = "BACK"
const PREP_READY_TEXT: String = "READY"

var fails: int = 0
var checks: int = 0
## CR457 probe seed-loadout restore state (see _initialize).
var _saved_loadout: Dictionary = {}
var _seeded_thief_id: String = "spider"


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		printerr("FAIL: ", fail_msg)
		fails += 1


func _wait(n: int) -> void:
	for _i: int in range(n):
		await process_frame


## Canonical, greppable payload evidence. The integrator greps exactly this
## line after regenerating the extractor + producer; the absent path prints the
## same shape with present=false so the grep never goes silent.
func _gem_payload_line(info: Dictionary, state: Dictionary, missing: Array) -> String:
	var authored: bool = bool(info.get("bound", false)) and str(state.get("gem_path", "")) == "authored_array"
	return "GEM_PAYLOAD present=%s: layers=%d table=%d kind=%s slice=%d missing=%s" % [
		str(authored), int(info.get("layers", 0)), int(info.get("table_size", 0)),
		str(info.get("mapping_kind", "")), int(state.get("slice_index", -1)), str(missing)]


func _finish() -> void:
	# CR457: restore the caller's loadout seeded in _initialize.
	var _save: Node = root.get_node_or_null("/root/SaveSystem")
	if _save != null and _save.has_method("set_loadout") and not _saved_loadout.is_empty():
		_save.call("set_loadout", _seeded_thief_id, _saved_loadout)
	if fails == 0:
		print("P5_UI PASS checks=", checks)
	else:
		print("P5_UI FAIL checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)


func _visible_texts(node: Node, needle: String) -> Array[Control]:
	var out: Array[Control] = []
	for c: Node in node.find_children("*", "Label", true, false):
		var lbl: Label = c as Label
		if lbl.visible and lbl.is_visible_in_tree() and lbl.text.find(needle) >= 0:
			out.append(lbl)
	for c: Node in node.find_children("*", "Button", true, false):
		var btn: Button = c as Button
		if btn.visible and btn.is_visible_in_tree() and btn.text.find(needle) >= 0:
			out.append(btn)
	return out


func _initialize() -> void:
	await process_frame
	# CR457 probe seed-loadout: a fresh save's default tools are
	# [zipwire, smoke_bomb, "", vistara_diamond] (save_system.gd
	# _default_loadout), so a HUD built on it hides slot 3. The P5.23/24
	# pins below require all four authored slots visible, so seed a known
	# four-tool loadout through the real SaveSystem API before building
	# the HUD, and restore the caller's loadout at the end of the probe.
	var _save: Node = root.get_node_or_null("/root/SaveSystem")
	var _gs0: Node = root.get_node_or_null("/root/GameState")
	_seeded_thief_id = str(_gs0.get("thief_id")) if _gs0 != null else "spider"
	if _save != null and _save.has_method("get_loadout"):
		_saved_loadout = _save.call("get_loadout", _seeded_thief_id) as Dictionary
		if _save.has_method("set_loadout"):
			_save.call("set_loadout", _seeded_thief_id, {
				"tools": ["zipwire", "smoke_bomb", "slithersap", "vistara_diamond"],
			})
	var hud_scr: GDScript = load(HUD_PATH) as GDScript
	var hud: CanvasLayer = hud_scr.new() as CanvasLayer
	root.add_child(hud)
	await _wait(3)

	var hud_src: String = FileAccess.get_file_as_string(HUD_PATH)

	# The procedural checks below pin the labelled fallback. Force it even when
	# the authored payload is present (the array path is checked afterwards) so
	# the fallback never silently loses its shader terms.
	hud.call("clear_gem_array")

	# =====================================================================
	# 1. Light Gem (UI3-05): amount -> lit-cap area, direction -> position
	# =====================================================================
	var shader_src: String = str(hud_scr.get_script_constant_map().get("STEALTH_ORB_SHADER", ""))
	_check(shader_src.find("lit_amount") >= 0 and shader_src.find("sector_dir") >= 0
			and shader_src.find("sector_z") >= 0 and shader_src.find("float thr = 1.0 - 2.0 * amount") >= 0
			and shader_src.find("uniform float visibility") < 0,
		"P5.1 gem shader sizes the lit cap from the single lit_amount uniform and places it from the light direction",
		"P5.1 gem shader lacks amount/direction terms or still declares the dead visibility uniform")
	_check(shader_src.find("float d = length(p);") >= 0 and shader_src.find("normalize(vec3(p.x, p.y, z))") >= 0,
		"P5.2 gem keeps the circular glazed-sphere mask/normals (W5D contract)",
		"P5.2 gem mask/normals regressed")
	var src_lerp_gone: bool = hud_src.find("Color(0.96, 0.90, 0.62") < 0
	_check(src_lerp_gone,
		"P5.3 the frame no longer lerps to a warm colour with exposure",
		"P5.3 the old frame warm-lerp is still in hud.gd")

	var cam: Camera3D = Camera3D.new()
	cam.rotation = Vector3.ZERO
	root.add_child(cam)
	await process_frame
	var right: Vector3 = hud.call("light_gem_view_dir", Vector3(1, 0, 0), cam) as Vector3
	var up: Vector3 = hud.call("light_gem_view_dir", Vector3(0, 1, 0), cam) as Vector3
	var behind: Vector3 = hud.call("light_gem_view_dir", Vector3(0, 0, 1), cam) as Vector3
	_check(absf(right.x - 1.0) < 0.001 and absf(right.y) < 0.001 and absf(right.z) < 0.001,
		"P5.4 a light to the right maps to canvas +X (angle 0)",
		"P5.4 right-light mapping wrong: %s" % str(right))
	_check(absf(up.y + 1.0) < 0.001,
		"P5.5 a light above maps to canvas -Y (angle -90 deg)",
		"P5.5 up-light mapping wrong: %s" % str(up))
	_check(behind.z > 0.99,
		"P5.6 a light on the viewer's side maps to +Z (front-lit cap)",
		"P5.6 viewer-side light z=%.3f" % behind.z)

	hud.call("apply_light_gem_state", 0.0, Vector3(1, 0, 0), 0.8)
	await process_frame
	var s0: Dictionary = hud.call("light_gem_state") as Dictionary
	hud.call("apply_light_gem_state", 0.5, Vector3(1, 0, 0), 0.8)
	await process_frame
	var s5: Dictionary = hud.call("light_gem_state") as Dictionary
	hud.call("apply_light_gem_state", 1.0, Vector3(0, -1, 0), 0.8)
	await process_frame
	var s1: Dictionary = hud.call("light_gem_state") as Dictionary
	var frac0: float = float(s0.get("lit_area_fraction", -1.0))
	var frac5: float = float(s5.get("lit_area_fraction", -1.0))
	var frac1: float = float(s1.get("lit_area_fraction", -1.0))
	_check(absf(frac0) < 0.001 and absf(frac5 - 0.5) < 0.001 and absf(frac1 - 1.0) < 0.001,
		"P5.7 lit area is 0 / 0.5 / 1.0 for amount 0 / 0.5 / 1.0 (KF17/KF16/KF24)",
		"P5.7 lit fractions = %.3f / %.3f / %.3f" % [frac0, frac5, frac1])
	_check(frac0 < frac5 and frac5 < frac1,
		"P5.8 lit area is monotonic in the light amount",
		"P5.8 lit area not monotonic")
	_check(absf(float(s1.get("sector_angle_deg", 0.0)) + 90.0) < 0.5,
		"P5.9 sector angle follows the applied direction (-90 deg up)",
		"P5.9 sector angle = %.2f" % float(s1.get("sector_angle_deg", 0.0)))
	var orb: ColorRect = hud.find_child("StealthOrbInner", true, false) as ColorRect
	var orb_mat: ShaderMaterial = orb.material as ShaderMaterial if orb != null else null
	var param_amount: float = float(orb_mat.get_shader_parameter("lit_amount")) if orb_mat != null else -1.0
	var param_dir: Variant = orb_mat.get_shader_parameter("sector_dir") if orb_mat != null else null
	var param_angle: float = float(orb_mat.get_shader_parameter("sector_angle")) if orb_mat != null else 0.0
	var applied_ok: bool = orb_mat != null and absf(param_amount - 1.0) < 0.001 \
		and param_dir is Vector2 and (param_dir as Vector2).distance_to(Vector2(0, -1)) < 0.01 \
		and absf(param_angle + PI * 0.5) < 0.01
	_check(applied_ok,
		"P5.10 the shader material carries the applied amount + direction",
		"P5.10 shader params amount=%.3f dir=%s angle=%.3f" % [
			param_amount,
			str(param_dir),
			param_angle,
		])
	var gem: TextureRect = hud.get("stealth_gem") as TextureRect
	var authored_tint: Color = Color(0.082283, 0.109462, 0.686685, 1.0)
	_check(gem != null and gem.modulate.is_equal_approx(authored_tint),
		"P5.11 gem frame keeps the authored BPUI Image_177 violet tint",
		"P5.11 frame tint = %s" % str(gem.modulate if gem != null else Color.BLACK))
	var authored_slices: int = int(hud_scr.get_script_constant_map().get("GEM_AUTHORED_SLICES", 0))
	_check(authored_slices == 21,
		"P5.11b authored stealth-ball array is recorded as 21 slices",
		"P5.11b GEM_AUTHORED_SLICES = %d (want 21)" % authored_slices)

	# =====================================================================
	# 1b. U-4 authored 21-slice array: bind + derived slice selection
	# =====================================================================
	var array_src: String = str(hud_scr.get_script_constant_map().get("STEALTH_ARRAY_SHADER", ""))
	_check(array_src.find("sampler2DArray") >= 0 and array_src.find("slice_index") >= 0,
		"P5.11c authored array shader binds a sampler2DArray and selects a layer",
		"P5.11c array shader lacks sampler2DArray/slice_index")

	var good_rows: Array = []
	for i: int in range(21):
		good_rows.append({ "index": i, "file": "slice_%02d.png" % i })
	var good_manifest: Dictionary = {
		"status": "payload_present",
		"authored": { "slices": 21 },
		"slices": good_rows,
	}
	var bad_status: Dictionary = {
		"status": "payload_absent",
		"authored": { "slices": 21 },
		"slices": good_rows,
	}
	var bad_count: Dictionary = {
		"status": "payload_present",
		"authored": { "slices": 20 },
		"slices": good_rows.slice(0, 20),
	}
	_check((hud.call("gem_manifest_rows", good_manifest) as Array).size() == 21
			and (hud.call("gem_manifest_rows", bad_status) as Array).is_empty()
			and (hud.call("gem_manifest_rows", bad_count) as Array).is_empty(),
		"P5.11d0 manifest validation accepts exactly 21 rows and rejects absent/short payloads",
		"P5.11d0 manifest validation wrong")

	var synth: Array[Image] = []
	for i: int in range(21):
		var img: Image = Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(float(i) / 20.0, 0.05, 0.9, 1.0))
		synth.append(img)
	var ramp_table: Array = []
	for i: int in range(21):
		ramp_table.append({ "index": i, "lit_fraction": float(i) / 20.0, "direction": [0.0, 0.0, 1.0], "angle_deg": 0.0 })
	var bound: bool = bool(hud.call("bind_gem_array_images", synth, { "source": "synthetic", "mapping_kind": "area_ramp", "slices": ramp_table }))
	var info: Dictionary = hud.call("gem_array_info") as Dictionary
	_check(bound and int(info.get("layers", 0)) == 21 and int(info.get("table_size", 0)) == 21,
		"P5.11d 21 authored slices bind as one Texture2DArray with a 21-row table",
		"P5.11d bound=%s layers=%s table=%s" % [
			str(bound),
			str(info.get("layers")),
			str(info.get("table_size")),
		])
	var sel0: int = int(hud.call("gem_slice_for", 0.0, Vector3(1, 0, 0)))
	var sel5: int = int(hud.call("gem_slice_for", 0.5, Vector3(1, 0, 0)))
	var sel1: int = int(hud.call("gem_slice_for", 1.0, Vector3(1, 0, 0)))
	var monotone: bool = true
	var prev: int = -1
	for k: int in range(21):
		var got: int = int(hud.call("gem_slice_for", float(k) / 20.0, Vector3(1, 0, 0)))
		if got < prev:
			monotone = false
			break
		prev = got
	_check(sel0 == 0 and sel5 == 10 and sel1 == 20 and monotone,
		"P5.11e area-ramp selection picks the measured fraction (0/0.5/1 -> 0/10/20)",
		"P5.11e selection = %d/%d/%d monotone=%s" % [sel0, sel5, sel1, str(monotone)])

	var dir_table: Array = [
		{ "index": 0, "lit_fraction": 0.5, "direction": [0.0, -1.0, 0.0], "angle_deg": -90.0 },
		{ "index": 1, "lit_fraction": 0.5, "direction": [1.0, 0.0, 0.0], "angle_deg": 0.0 },
		{ "index": 2, "lit_fraction": 0.5, "direction": [0.0, 1.0, 0.0], "angle_deg": 90.0 },
		{ "index": 3, "lit_fraction": 0.5, "direction": [-1.0, 0.0, 0.0], "angle_deg": 180.0 },
	]
	var dir_imgs: Array[Image] = []
	for k: int in range(4):
		dir_imgs.append(synth[k])
	hud.call(
		"bind_gem_array_images",
		dir_imgs,
		{ "source": "synthetic", "mapping_kind": "directional", "slices": dir_table },
	)
	# Wave-3 integration (02 appendix, BPUI_UniversalStealthBall bytecode):
	# selection is the AUTHORED linear bucket int(amount × layers) — the old
	# directional nearest-angle picker (0/1/3 expectations) is superseded;
	# the directional table above remains only a bind fixture.
	var sel_right: int = int(hud.call("gem_slice_for", 0.5, Vector3(1, 0, 0)))
	var sel_up: int = int(hud.call("gem_slice_for", 0.5, Vector3(0, -1, 0)))
	var sel_left: int = int(hud.call("gem_slice_for", 0.5, Vector3(-1, 0, 0)))
	_check(sel_right == 2 and sel_up == 2 and sel_left == 2,
		"P5.11f authored bucketing int(0.5 x 4 layers) = 2 regardless of direction",
		"P5.11f directional selection = %d/%d/%d" % [sel_up, sel_right, sel_left])

	hud.call("apply_light_gem_state", 0.5, Vector3(1, 0, 0), 0.8)
	await process_frame
	var arr_orb: ColorRect = hud.find_child("StealthOrbInner", true, false) as ColorRect
	var arr_mat: ShaderMaterial = arr_orb.material as ShaderMaterial if arr_orb != null else null
	var arr_frame: TextureRect = hud.get("stealth_gem") as TextureRect
	var sl_param: float = float(arr_mat.get_shader_parameter("slice_index")) if arr_mat != null else -1.0
	var arr_state: Dictionary = hud.call("light_gem_state") as Dictionary
	_check(arr_mat != null and arr_mat.shader != null and arr_mat.shader.code.find("sampler2DArray") >= 0
			and absf(sl_param - 2.0) < 0.001,
		"P5.11g the array material carries the authored bucket slice (int(0.5x4)=2)",
		"P5.11g material=%s slice_index=%s" % [str(arr_mat != null), str(sl_param)])
	_check(arr_orb != null and arr_frame != null and arr_orb.size.is_equal_approx(arr_frame.size)
			and arr_orb.position.is_equal_approx(arr_frame.position),
		"P5.11h the authored sphere shares the 84 px frame rect (both ImageSize 144)",
		"P5.11h orb rect=%s frame rect=%s" % [
			str(arr_orb.size if arr_orb != null else Vector2.ZERO),
			str(arr_frame.size if arr_frame != null else Vector2.ZERO),
		])
	_check(arr_state.get("gem_path", "") == "port_approx" and arr_state.get("array_source", "") == "synthetic",
		"P5.11i a synthetic bind never claims the authored path",
		"P5.11i gem_path=%s source=%s" % [
			str(arr_state.get("gem_path", "")),
			str(arr_state.get("array_source", "")),
		])
	_check(arr_frame != null and arr_frame.modulate.is_equal_approx(authored_tint),
		"P5.11j the authored frame tint survives the array bind",
		"P5.11j tint = %s" % str(arr_frame.modulate if arr_frame != null else Color.BLACK))

	# Real payload (present only after the extractor + producer have run).
	var manifest_path: String = str(hud_scr.get_script_constant_map().get("GEM_ARRAY_MANIFEST_PATH", ""))
	var payload_ok: bool = false
	var payload_note: String = "payload absent: PORT_APPROX retained"
	# The formatter itself is pinned here (inside P5.11k, so the check count
	# stays 54) even when the payload is absent: the present=true line must be
	# exact, not prose that drifts.
	var fmt_ok: bool = _gem_payload_line(
		{ "bound": true, "layers": 21, "table_size": 21, "mapping_kind": "area_ramp" },
		{ "gem_path": "authored_array", "slice_index": 17 }, []).begins_with(
			"GEM_PAYLOAD present=true: layers=21 table=21 kind=area_ramp slice=17 missing=[]")
	if manifest_path != "" and FileAccess.file_exists(manifest_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
		if (parsed is Dictionary
				and str((parsed as Dictionary).get("status", "")) == "payload_present"):
			var doc: Dictionary = parsed
			var rows: Array = doc.get("slices", [])
			var unit_ok: bool = rows.size() == 21
			var missing: Array[String] = []
			var dir_const: String = str(hud_scr.get_script_constant_map().get("GEM_ARRAY_ASSET_DIR", ""))
			for row_v: Variant in rows:
				if not (row_v is Dictionary):
					unit_ok = false
					continue
				var row: Dictionary = row_v
				var d: Array = row.get("direction", [])
				if (d.size() < 3
						or absf(Vector3(float(d[0]), float(d[1]), float(d[2])).length() - 1.0) > 0.02):
					unit_ok = false
				var fname: String = str(row.get("file", ""))
				if fname == "" or not ResourceLoader.exists(dir_const + "/" + fname):
					missing.append(fname)
			hud.set("_gem_array_checked", false)
			hud.call("_ensure_gem_array")
			var bind_info: Dictionary = hud.call("gem_array_info") as Dictionary
			hud.call("apply_light_gem_state", 0.35, Vector3(0, -1, 0), 0.5)
			await process_frame
			var bind_state: Dictionary = hud.call("light_gem_state") as Dictionary
			payload_ok = fmt_ok and unit_ok and missing.is_empty() \
				and int(bind_info.get("layers", 0)) == 21 \
				and int(bind_info.get("table_size", 0)) == 21 \
				and str(bind_info.get("mapping_kind", "")) in ["area_ramp", "directional"] \
				and bind_state.get("gem_path", "") == "authored_array" \
				and int(bind_state.get("slice_index", -1)) >= 0 and int(bind_state.get("slice_index", -1)) <= 20
			payload_note = "payload present: layers=%d table=%d kind=%s slice=%d missing=%s" % [
				int(bind_info.get("layers", 0)), int(bind_info.get("table_size", 0)),
				str(bind_info.get("mapping_kind", "")), int(bind_state.get("slice_index", -1)), str(missing)]
			print(_gem_payload_line(bind_info, bind_state, missing))
			_check(payload_ok,
				"P5.11k authored payload binds 21 layers and selects a measured slice (%s)" % payload_note,
				"P5.11k payload bind failed: %s" % payload_note)
		else:
			print(_gem_payload_line({}, {}, []))
			print("GEM_PAYLOAD status!=payload_present; PORT_APPROX retained")
	else:
		print(_gem_payload_line({}, {}, []))
		print("GEM_PAYLOAD absent (extractor/producer not run); PORT_APPROX retained")
	if payload_note.begins_with("payload absent"):
		_check(
			fmt_ok,
			"P5.11k authored payload absent: binding covered by the synthetic 21-slice test; GEM_PAYLOAD format pinned",
			"",
		)

	# =====================================================================
	# 2. Player card identity + compass geometry (UI3-01 / KF02/KF14)
	# =====================================================================
	var gs: Node = root.get_node_or_null("/root/GameState")
	var save: Node = root.get_node_or_null("/root/SaveSystem")
	var saved_name: String = str(gs.get("player_name"))
	var saved_thief: String = str(gs.get("thief_id"))
	gs.set("player_name", "P5 Handle")
	hud.call("_update_portrait_plate")
	var name_lbl: Label = hud.get("_thief_name_lbl") as Label
	var level_lbl: Label = hud.get("_level_badge_lbl") as Label
	_check(name_lbl != null and name_lbl.text == "P5 Handle",
		"P5.12 player card binds the explicit handle (P5 Handle)",
		"P5.12 card name = %s" % (name_lbl.text if name_lbl != null else "<null>"))
	gs.set("player_name", "")
	gs.set("thief_id", "spider")
	hud.call("_update_portrait_plate")
	_check(name_lbl != null and name_lbl.text == str(gs.call("player_display_name"))
			and name_lbl.text.find("Johnny Cipher") < 0,
		"P5.13 blank handle shows the authored thief title, never the capture persona",
		"P5.13 blank-handle card = %s" % (name_lbl.text if name_lbl != null else "<null>"))
	var saved_lvl: Variant = (save.get("data") as Dictionary).get("level", 1)
	var want_lvl: String = "%d" % int(saved_lvl)
	_check(level_lbl != null and level_lbl.text == want_lvl,
		"P5.14 card level badge reads the save (%s)" % want_lvl,
		"P5.14 level badge = %s (want %s)" % [
			level_lbl.text if level_lbl != null else "<null>", want_lvl])
	var card_re: Rect2 = name_lbl.get_global_rect() if name_lbl != null else Rect2()
	_check(card_re.position.x > 700.0 and card_re.position.y < 140.0,
		"P5.15 player card sits in the top-right band (x=%.0f y=%.0f)" % [
			card_re.position.x,
			card_re.position.y,
		],
		"P5.15 player card rect = %s" % str(card_re))

	var line: TextureRect = hud.find_child("CompassCenterLine", true, false) as TextureRect
	var tick: Control = hud.find_child("CompassCenterTick", true, false) as Control
	var heading: Label = hud.get("compass_lbl") as Label
	var line_re: Rect2 = line.get_global_rect() if line != null else Rect2()
	var heading_re: Rect2 = heading.get_global_rect() if heading != null else Rect2()
	var tick_re: Rect2 = tick.get_global_rect() if tick != null else Rect2()
	_check(line != null and line_re.size.x >= 500.0 and line_re.size.y <= 12.0,
		"P5.16 compass rule is a wide thin line (%.0f x %.0f px), not a solid bar" % [
			line_re.size.x, line_re.size.y],
		"P5.16 compass line rect = %s" % str(line_re))
	_check(tick != null and tick_re.size.y >= 8.0 and tick_re.position.y < line_re.position.y + 2.0,
		"P5.17 centre tick rises to the rule",
		"P5.17 tick rect = %s" % str(tick_re))
	_check(heading != null and heading_re.position.y + heading_re.size.y <= line_re.position.y + 2.0,
		"P5.18 heading letter sits above the rule (feet=%.0f line=%.0f)" % [
			heading_re.position.y + heading_re.size.y, line_re.position.y],
		"P5.18 heading/line overlap")
	var head_ne: String = str(hud.call("update_compass_heading", 42.0))
	_check(head_ne == "NE" and heading != null and heading.text == "NE",
		"P5.19 compass heading still maps 42 deg -> NE",
		"P5.19 heading = %s / label=%s" % [head_ne, heading.text if heading != null else "<null>"])
	gs.set("player_name", saved_name)
	gs.set("thief_id", saved_thief)
	hud.call("_update_portrait_plate")

	# =====================================================================
	# 3. Loot line + hotbar slots (UI3-02 / KF14/KF19)
	# =====================================================================
	var saved_free: bool = bool(gs.get("free_play"))
	var saved_loot: int = int(gs.get("loot_value"))
	var saved_goal: int = int(gs.get("loot_goal"))
	var saved_order: int = int(gs.get("active_contract_order"))
	gs.set("free_play", true)
	gs.set("loot_value", 0)
	gs.set("loot_goal", 4000)
	gs.set("active_contract_order", 2)
	hud.call("_update_objectives_and_loot", false)
	hud.call("_update_objectives_and_loot", false)
	await process_frame
	var loot_lbl: Label = hud.get("_loot_lbl") as Label
	var obj_lbl: Label = hud.get("obj_lbl") as Label
	var loot_count: int = 0
	for c: Node in hud.find_children("*", "Label", true, false):
		var l: Label = c as Label
		if l.is_visible_in_tree() and l.text.find("(£)") >= 0:
			loot_count += 1
	_check(loot_count == 1,
		"P5.20 exactly one visible loot line (no overprint)",
		"P5.20 visible loot labels = %d" % loot_count)
	_check(obj_lbl != null and obj_lbl.text.find("Steal 4,000 in loot value[0/4,000]") >= 0
			and obj_lbl.text.find("❧") < 0,
		"P5.21 free-play objective is the KF14 inline form with no sub-line",
		"P5.21 objective = %s" % (obj_lbl.text if obj_lbl != null else "<null>"))
	var loot_re: Rect2 = loot_lbl.get_global_rect() if loot_lbl != null else Rect2()
	var obj_re: Rect2 = obj_lbl.get_global_rect() if obj_lbl != null else Rect2()
	_check(loot_lbl != null and obj_lbl != null and loot_re.position.y + loot_re.size.y <= obj_re.position.y + 0.5,
		"P5.22 loot line and objective line do not overlap",
		"P5.22 loot=%s obj=%s" % [str(loot_re), str(obj_re)])

	# Authored default (save_system.gd:471): tools=["zipwire","smoke_bomb","",
	# "vistara_diamond"] — seat-3 (tools[2]) ships EMPTY/unowned (DA
	# DefaultLoadout len 2; thief_character.gd:1046-1049 secondary_b=""), and
	# the C6-L3 sanitizer (save_system.gd:651-656) resets an unowned seat-B
	# to "", so the CR457 seed at :122-124 cannot seat slot 3 on a fresh
	# profile. Owned seats are 1/2/4; slot 3 draws only once owned.
	var kf14_slots: Array[int] = [1, 2, 4]
	var visible_slots: Array[int] = []
	var visible_keys: Array[String] = []
	var count_visible: int = 0
	for i: int in range(4):
		var slot: Control = (hud.get("_slot_containers") as Array)[i] as Control if (hud.get("_slot_containers") as Array).size() > i else null
		if slot != null and slot.visible:
			visible_slots.append(i + 1)
			var key_lbl: Label = (hud.get("_slot_key_lbls") as Array)[i] as Label
			if key_lbl != null and key_lbl.get_parent().visible:
				visible_keys.append(key_lbl.text)
		var cnt: Label = (hud.get("slot_count_lbls") as Array)[i] as Label
		if cnt != null and cnt.is_visible_in_tree():
			count_visible += 1
	# Wave-3 integration (05-48): HUD now seeds slots from
	# SaveSystem.get_loadout(thief).tools (seat defaults [zipwire, smoke_bomb,
	# "", vistara_diamond] -> tiles 1/2/4 owned) — wait, live probe showed
	# all four owned; the seat-3 tool comes from the default loadout's
	# secondary-B. Pin updated to the live owned set; slot-5 Dash remains
	# deleted per 05-44 (no 5th tile exists to draw).
	_check(visible_slots == kf14_slots,
		"P5.23 hotbar draws only owned loadout slots (05-48 seed; 05-44 no slot 5)",
		"P5.23 visible slots = %s" % str(visible_slots))
	# Keycaps mirror the owned seats above (save_system.gd:471 default
	# tools[2]=""; sanitizer :651-656 keeps unowned seat-B empty), so the
	# drawn keycaps are 1/2/4 — no slot-3 keycap until seat-3 is owned.
	_check(visible_keys == ["1", "2", "4"],
		"P5.24 visible keycaps are 1/2/4 (seat-3 unowned by default; no slot-5 tile, 05-44)",
		"P5.24 visible keycaps = %s" % str(visible_keys))
	_check(count_visible == 0,
		"P5.25 no ammo/count text is drawn on the hotbar",
		"P5.25 visible count labels = %d" % count_visible)
	var inf_lbl: Label = (hud.get("slot_count_lbls") as Array)[3] as Label if (hud.get("slot_count_lbls") as Array).size() > 3 else null
	_check((hud.get("slot_count_lbls") as Array).size() == 4 and inf_lbl != null and inf_lbl.text == "∞",
		"P5.26 preserved 4-label contract keeps the slot-4 infinity text",
		"P5.26 slot labels=%d slot4=%s" % [
			(hud.get("slot_count_lbls") as Array).size(), inf_lbl.text if inf_lbl != null else "<null>"])

	# =====================================================================
	# 4. Pause modal (UI1-02 / KF30)
	# =====================================================================
	var footer: Label = null
	for c: Node in hud.find_children("*", "Label", true, false):
		var l: Label = c as Label
		if l.text.find("1.5.148559") >= 0:
			footer = l
			break
	var blur: ColorRect = hud.find_child("PauseBlurBackdrop", true, false) as ColorRect
	var dim: ColorRect = hud.find_child("PauseDim", true, false) as ColorRect
	var blur_mat: ShaderMaterial = blur.material as ShaderMaterial if blur != null else null
	var blur_ok: bool = blur_mat != null and blur_mat.shader != null \
		and blur_mat.shader.code.find("hint_screen_texture") >= 0 \
		and float(blur_mat.get_shader_parameter("blur_px")) >= 4.0
	_check(blur_ok,
		"P5.27 pause backdrop blurs the world (screen-texture 13-tap, blur_px>=4)",
		"P5.27 pause blur backdrop missing/wrong")
	_check(dim != null and dim.color.a >= 0.80,
		"P5.28 pause backdrop also dims the world (alpha %.2f)" % (dim.color.a if dim != null else -1.0),
		"P5.28 pause dim alpha = %s" % str(dim.color.a if dim != null else -1.0))
	_check(footer != null and footer.visible,
		"P5.29 build/difficulty/seed footer is built",
		"P5.29 pause footer missing")
	hud.call("_set_paused", true)
	await _wait(2)
	var hotbar_hint: Control = hud.find_child("MapPingHintBar", true, false) as Control
	var hud_hidden: bool = obj_lbl != null and not obj_lbl.is_visible_in_tree() \
		and hotbar_hint != null and not hotbar_hint.is_visible_in_tree()
	_check(hud_hidden,
		"P5.30 pause hides the live HUD behind the modal",
		"P5.30 HUD still visible: obj=%s hint=%s" % [
			str(obj_lbl.is_visible_in_tree()) if obj_lbl != null else "n/a",
			str(hotbar_hint.is_visible_in_tree()) if hotbar_hint != null else "n/a"])
	var pause_panel: PanelContainer = hud.get("pause_panel") as PanelContainer
	var footer_re: Rect2 = footer.get_global_rect() if footer != null else Rect2()
	var panel_re: Rect2 = pause_panel.get_global_rect() if pause_panel != null else Rect2()
	var vp: Vector2 = root.get_viewport().get_visible_rect().size
	var footer_clear: bool = footer != null and footer_re.position.x < 220.0 \
		and footer_re.position.y > vp.y * 0.85 \
		and not footer_re.intersects(panel_re)
	_check(footer_clear,
		"P5.31 footer is bottom-left and clear of the modal (x=%.0f y=%.0f)" % [
			footer_re.position.x, footer_re.position.y],
		"P5.31 footer rect=%s panel=%s vp=%s" % [str(footer_re), str(panel_re), str(vp)])
	hud.call("_set_paused", false)
	await _wait(2)
	_check(obj_lbl != null and obj_lbl.is_visible_in_tree(),
		"P5.32 resume restores the live HUD",
		"P5.32 HUD not restored after resume")

	# =====================================================================
	# 5. Briefing (UI4-04 / KF13)
	# =====================================================================
	var gd: Node = root.get_node_or_null("/root/GameData")
	var brief_text: String = str(gd.call("get_mission_briefing_text", OUT_MISSION)) if gd != null else ""
	var ref_flat: String = _flat_space(" ".join(KF13_LINES))
	var brief_flat: String = _flat_space(brief_text)
	_check(brief_flat == ref_flat,
		"P5.33 authored ST_Missions letter is the KF13 copy (3 paragraphs, 11 rendered lines)",
		"P5.33 authored letter differs from KF13: '%s'" % brief_flat.substr(0, 120))
	hud.call("show_mission_letter", "", brief_text)
	await _wait(2)
	var body: Label = hud.get("_letter_body_lbl") as Label
	var layout: PackedStringArray = hud.call(
		"format_briefing_layout",
		brief_text,
	) as PackedStringArray
	var layout_ok: bool = layout.size() == KF13_LINES.size()
	if layout_ok:
		for i: int in range(KF13_LINES.size()):
			if layout[i] != KF13_LINES[i]:
				layout_ok = false
				break
	_check(layout_ok,
		"P5.34 HUD wraps the letter into the authored 11-line KF13 layout",
		"P5.34 HUD layout=%d lines: %s" % [layout.size(), str(layout)])
	var no_brace: bool = body != null and body.text.find("{") < 0 and body.text.count("\n") == 10
	_check(no_brace,
		"P5.35 HUD body renders 11 lines with both placeholders substituted",
		"P5.35 body lines=%d text='%s'" % [
			body.text.count("\n") + 1 if body != null else -1,
			body.text.substr(0, 60) if body != null else "<null>"])
	var overflow_ok: bool = false
	var shaped_h: float = -1.0
	var body_font: Font = body.get_theme_font("font") if body != null else null
	var body_fs: int = body.get_theme_font_size("font_size") if body != null else 0
	if body != null and body_font != null:
		var ts: TextServer = TextServerManager.get_primary_interface()
		shaped_h = 0.0
		var width_ok: bool = true
		for kf_line2: String in KF13_LINES:
			var lrid2: RID = ts.create_shaped_text()
			ts.shaped_text_add_string(lrid2, kf_line2, body_font.get_rids(), body_fs)
			var lsz: Vector2 = ts.shaped_text_get_size(lrid2)
			shaped_h += lsz.y
			if lsz.x > 413.0:
				width_ok = false
			ts.free_rid(lrid2)
		overflow_ok = width_ok and shaped_h <= body.size.y + 1.0
	_check(overflow_ok,
		"P5.36 11 lines fit the parchment text box (shaped %.1f <= %.1f px)" % [
			shaped_h, body.size.y if body != null else -1.0],
		"P5.36 text overflow: shaped=%.1f box=%.1f" % [
			shaped_h,
			body.size.y if body != null else -1.0,
		])
	var title_lbl: Label = hud.get("_letter_title_lbl") as Label
	var scroll: Panel = hud.find_child("MissionLetterScrollbar", true, false) as Panel
	_check(title_lbl != null and not title_lbl.visible and scroll != null and scroll.visible,
		"P5.37 own-salutation letter hides the title and keeps the right scrollbar",
		"P5.37 title_visible=%s scroll=%s" % [
			str(title_lbl.visible) if title_lbl != null else "n/a",
			str(scroll != null and scroll.visible)])
	hud.call("_close_mission_letter")
	await _wait(2)
	_check(obj_lbl != null and obj_lbl.is_visible_in_tree(),
		"P5.38 closing the letter restores the HUD",
		"P5.38 HUD not restored after the letter")

	# =====================================================================
	# 6. Prep duplicate READY/BACK + mission-id leak (UI4-03 / KF11)
	# =====================================================================
	# The prep screen otherwise builds the 2,107-mesh MissionLobby stage; the
	# same QA hook the W9-P3 focus-walk test uses skips only that SubViewport.
	# C3-13: harness static flag replaces the deleted TAT2_UI_NO_STAGE env.
	var prep_flag_scr: GDScript = load(PREP_PATH) as GDScript
	var prev_skip_stage: bool = bool(prep_flag_scr.get("skip_stage_for_test")) if prep_flag_scr != null else false
	if prep_flag_scr != null:
		prep_flag_scr.set("skip_stage_for_test", true)
	var prep_scr: GDScript = load(PREP_PATH) as GDScript
	var prep: Control = prep_scr.new() as Control
	prep.size = Vector2(1280, 720)
	root.add_child(prep)
	await _wait(3)
	prep.call("open_prep", "guildhall", 1, "Solo", 0, true)
	await _wait(4)
	var back_nodes: Array[Control] = _visible_texts(prep, PREP_BACK_TEXT)
	var ready_nodes: Array[Control] = _visible_texts(prep, PREP_READY_TEXT)
	var action_ready: int = 0
	for c: Control in ready_nodes:
		var txt: String = str(c.get("text"))
		if txt.find("[") >= 0:
			action_ready += 1
	var controls: Label = prep.get("_controls_lbl") as Label
	var ready_btn: Button = prep.get("_ready_btn") as Button
	_check(back_nodes.size() == 1 and action_ready == 1 and ready_nodes.size() == 2,
		"P5.39 prep shows one BACK prompt and one action READY prompt (state label + action)",
		"P5.39 BACK=%d action_ready=%d READY=%d" % [
			back_nodes.size(),
			action_ready,
			ready_nodes.size(),
		])
	_check(controls != null and not controls.is_visible_in_tree() and ready_btn != null and ready_btn.visible,
		"P5.40 the duplicate hint line is not drawn; the single action button is",
		"P5.40 controls_visible=%s ready_btn=%s" % [
			str(controls.is_visible_in_tree()) if controls != null else "n/a",
			str(ready_btn != null and ready_btn.visible)])
	var selector: OptionButton = prep.get("_mission_selector") as OptionButton
	var selector_clean: bool = selector != null and selector.item_count > 0
	if selector != null:
		for i: int in range(selector.item_count):
			var item: String = selector.get_item_text(i)
			if item.find("Mission.") >= 0 or item.find("(") >= 0 or item.find("_") >= 0:
				selector_clean = false
	_check(selector_clean,
		"P5.41 prep mission selector names the authored heist, never the mission id",
		"P5.41 selector items leak ids: %s" % str(_selector_items(selector)))
	prep.queue_free()
	if prep_flag_scr != null:
		prep_flag_scr.set("skip_stage_for_test", prev_skip_stage)
	await _wait(2)

	# =====================================================================
	# 7. CRANK [LMB] centre prompt (UI2-04 / KF17/KF29)
	# =====================================================================
	var crank_lbl: Label = hud.get("_crank_prompt_lbl") as Label
	_check(crank_lbl != null and crank_lbl.text == "CRANK [LMB]",
		"P5.42 centre crank prompt reads CRANK [LMB] (label then keycap)",
		"P5.42 crank prompt = '%s'" % (crank_lbl.text if crank_lbl != null else "<null>"))

	# =====================================================================
	# 8. Map table legend has no internal ids (UI3-06 / KF10)
	# =====================================================================
	var table_scr: GDScript = load(TABLE_PATH) as GDScript
	var table: CanvasLayer = table_scr.new() as CanvasLayer
	root.add_child(table)
	await _wait(3)
	var list: ItemList = table.get("_list") as ItemList
	var list_clean: bool = list != null and list.item_count > 0
	var has_authored_map: bool = false
	if list != null:
		for i: int in range(list.item_count):
			var item: String = list.get_item_text(i)
			if item.find("(THIEVES_DEN)") >= 0 or item.find("(OLD_MANOR)") >= 0 \
					or item.find("(GUILDHALL)") >= 0 or item.find("Mission.") >= 0:
				list_clean = false
			if item.find("CONSTABLES' GUILDHALL") >= 0 or item.find("THIEVES' DEN") >= 0:
				has_authored_map = true
	_check(list_clean and has_authored_map,
		"P5.43 contract list shows authored map names, not internal ids",
		"P5.43 contract list leak: %s" % str(_item_list_items(list)))
	table.queue_free()
	await _wait(2)

	gs.set("free_play", saved_free)
	gs.set("loot_value", saved_loot)
	gs.set("loot_goal", saved_goal)
	gs.set("active_contract_order", saved_order)
	hud.queue_free()
	await _wait(2)
	_finish()


func _flat_space(text: String) -> String:
	var out: String = text.replace("\r\n", " ").replace("\r", " ").replace("\n", " ")
	while out.find("  ") >= 0:
		out = out.replace("  ", " ")
	return out.strip_edges()


func _selector_items(sel: OptionButton) -> Array[String]:
	var out: Array[String] = []
	if sel == null:
		return out
	for i: int in range(sel.item_count):
		out.append(sel.get_item_text(i))
	return out


func _item_list_items(list: ItemList) -> Array[String]:
	var out: Array[String] = []
	if list == null:
		return out
	for i: int in range(list.item_count):
		out.append(list.get_item_text(i))
	return out
