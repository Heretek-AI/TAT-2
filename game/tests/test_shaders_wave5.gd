extends SceneTree
## Wave 5 shaders/core pin suite (HEAD MEDIUM H-M01..H-M05 + H-M20 source half).
##
## Headless, no GPU and no frame capture: every check is shader/GDScript
## source, PNG-header bytes, projection-free math mirrors, or scene-graph
## state built without a viewport. Run directly with
##   tools/godot --headless --path game --script res://tests/test_shaders_wave5.gd
## or through run_tests.gd once registered (integration owns that line).
##
## What it pins (verify-then-fix against live HEAD + extracted dumps):
##   * H-M01: NO `: source_color` on the linear/UE tuples of tat_escape_portal
##     (core/edge: #7EFF9B/#C651FF hex-decoded linear, proven in the header),
##     tat_vine_lock (Hex 66FF00 -> 0.1334 linear), tat_alarm (port-tuned
##     linear crimson, matches the runtime value vfx_manager already sets
##     unconverted), level_niagara `tint` (authored linear user colours) and
##     both ward shaders; `sprite_tex` KEEPS `source_color` (sRGB PNG decode).
##     The escape portal multiplies ALBEDO once (blend_add scales by ALPHA,
##     so the old `col * glow * a` was an a^2 fringe dimming).
##   * H-M02: the puddle mix target is wet*total so the /total normalization
##     below yields mix(base, wet, k) exactly on 0.001 < total < 1.0; the
##     zero-weight branch (flat authored wet tint) is untouched.
##   * H-M03: T_DoorWard_Mask.png measures 2048x2048 and is referenced by NO
##     .gd/.gdshader (fail-closed texture-cap decision stands); the
##     0.35 s PORT_DECISION dwell and the 5-strand 3D vine structure hold.
##   * H-M04: the shard shader carries the authored MID green (305/305
##     Guildhall BlockerWardDynMat MIDs: EmissiveColor Hex 7DFFB2 = linear
##     0.2051/1.0/0.4452) as `idle_tint` with an `activation` blend whose 1.0
##     default preserves the probe_p1_ward-pinned purple active look.
##   * H-M05: screen_tex is repeat_disable (no edge-wrap past [0,1]) while
##     drop_tex keeps repeat (tiling 2.0 needs the wrap).
##   * H-M20 (source half): security_beam pins the authored MI_LightBeam_SM
##     row (HDR 5.0/4.3813/3.5156, 1.5 cm line, 6 % glow, 25 m fade, 0.10 m
##     radius from the live family metric) and the recorded side-lobe
##     decision. The street-searchlight cone falloff is NOT pinned here: the
##     cone material lives in security_turret.gd, which this lane does not
##     own — it is carried with source evidence in the wave-5 handoff.
##
## Output: `SHADERS_WAVE5 PASS checks=<n> fails=0` (or FAIL). A FAIL names the
## sub-claim; see the label strings.

const ESCAPE_SHADER := "res://src/core/tat_escape_portal.gdshader"
const VINE_SHADER := "res://src/core/tat_vine_lock.gdshader"
const ALARM_SHADER := "res://src/core/tat_alarm.gdshader"
const NIAGARA_SHADER := "res://src/core/level_niagara.gdshader"
const LANDSCAPE_SHADER := "res://src/core/tat_landscape.gdshader"
const LENS_SHADER := "res://src/core/tat_lens_rain.gdshader"
const WARD_SHADER := "res://src/core/tat_ward.gdshader"
const SHARD_SHADER := "res://src/core/tat_ward_shard.gdshader"
const BEAM_SHADER := "res://src/core/tat_beam.gdshader"
const VINE_SCRIPT := "res://src/devices/vine_lock.gd"
const BEAM_SCRIPT := "res://src/devices/security_beam.gd"
const ESCAPE_GATE_SCRIPT := "res://src/interact/escape_gate.gd"
const VFX_SCRIPT := "res://src/core/vfx_manager.gd"
const MASK_PNG := "res://assets/ue/Raw/Art/Effects/DoorWard/T_DoorWard_Mask.png"
const DEVICES_RUNTIME := "res://data/generated/gameplay/devices_runtime.json"
## Authored wet tint the landscape shader mixes toward (tat_landscape).
const WET := Vector3(0.035, 0.045, 0.060)
## Authored MID green, linear decode of sRGB #7DFFB2 (H-M04 proof).
const MID_GREEN := Vector3(0.2051, 1.0, 0.4452)
## Pinned purple active default, raw bytes of #FF4DFD (probe_p1_ward contract).
const ACTIVE_PURPLE := Vector3(1.0, 0.302, 0.992)

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("SHADERS_WAVE5 OK ", label)
	else:
		fails += 1
		printerr("SHADERS_WAVE5 FAIL ", label)


func _text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


static func _srgb_to_linear(c: float) -> float:
	if c <= 0.04045:
		return c / 12.92
	return pow((c + 0.055) / 1.055, 2.4)


## True when any line both names the authored arch mask and binds it
## (load/preload/shader-parameter/uniform-texture). Prose mentions are fine.
static func _line_binds_mask(txt: String) -> bool:
	for line: String in txt.split("\n"):
		if line.find("T_DoorWard_Mask") < 0:
			continue
		var low: String = line.to_lower()
		if low.find("load(") >= 0 or low.find("preload") >= 0 \
				or low.find("set_shader_parameter") >= 0 or low.find("uniform") >= 0 \
				or low.find("texture2d") >= 0:
			return true
	return false


func _run() -> void:
	await process_frame
	_m01_source_color()
	_m01_escape_alpha()
	_m02_puddle_branch()
	await _m03_vine_mask_dwell()
	_m04_shard_mid()
	_m05_lens_repeat()
	_m20_beam_pins()
	print("SHADERS_WAVE5 %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)


# H-M01: linear tuples must not ask for a second sRGB decode. -----------------
func _m01_source_color() -> void:
	var escape: String = _text(ESCAPE_SHADER)
	_check(escape != "" and escape.find("uniform vec4 core_color = vec4(0.207843, 1.0, 0.329412, 1.0);") >= 0,
		"escape core_color is the authored linear tuple with no source_color")
	_check(escape.find("uniform vec4 edge_color = vec4(0.561445, 0.083097, 1.0, 1.0);") >= 0,
		"escape edge_color is the authored linear tuple with no source_color")
	_check(escape.find(": source_color") < 0,
		"escape shader declares no source_color at all")
	# Hex proof, mirrored in GDScript: 0x7E/0xC6 decode to the shader tuples
	# (0.005 tolerance for dump rounding), while the raw sRGB bytes are far
	# off — proving the tuples are linear decodes, not raw bytes.
	_check(absf(_srgb_to_linear(126.0 / 255.0) - 0.207843) < 0.005
		and absf(_srgb_to_linear(198.0 / 255.0) - 0.561445) < 0.005
		and absf(126.0 / 255.0 - 0.207843) > 0.15
		and absf(198.0 / 255.0 - 0.561445) > 0.15,
		"escape tuples are the linear decode of #7EFF9B/#C651FF (H-M01 proof)")
	# Runtime/default consistency: escape_gate sets the same linear tuples at
	# runtime (unconverted), so the default now matches the live value.
	var gate: String = _text(ESCAPE_GATE_SCRIPT)
	_check(gate.find("Color(0.207843, 1.0, 0.329412)") >= 0
		and gate.find("Color(0.561445, 0.083097, 1.0)") >= 0,
		"escape_gate runtime colours equal the shader defaults (linear, unconverted)")

	var vine: String = _text(VINE_SHADER)
	_check(vine.find("uniform vec4 vine_color = vec4(0.1334, 1.0, 0.0, 1.0);") >= 0,
		"vine_color is the authored linear tuple with no source_color")
	_check(absf(_srgb_to_linear(102.0 / 255.0) - 0.1334) < 0.002,
		"vine tuple is the linear decode of dump Hex 66FF00 (H-M01 proof)")
	var vine_gd: String = _text(VINE_SCRIPT)
	_check(vine_gd.find("Color(0.1334, 1.0, 0.0, 1.0)") >= 0,
		"vine_lock runtime VINE_COLOR equals the shader default (linear, unconverted)")

	var alarm: String = _text(ALARM_SHADER)
	_check(alarm.find("uniform vec4 alarm_color = vec4(1.0, 0.07, 0.05, 0.12);") >= 0,
		"alarm_color is linear with no source_color")
	var vfx: String = _text(VFX_SCRIPT)
	_check(vfx.find("set_shader_parameter(\"alarm_color\", Color(1.0, 0.07, 0.05, 0.12))") >= 0,
		"vfx_manager runtime alarm value equals the shader default (linear, unconverted)")

	var niagara: String = _text(NIAGARA_SHADER)
	_check(niagara.find("uniform vec4 tint = vec4(1.0, 1.0, 1.0, 1.0);") >= 0,
		"niagara tint is decode-invariant white with no source_color")
	_check(niagara.find("uniform sampler2D sprite_tex : source_color") >= 0,
		"sprite_tex keeps source_color (authored sRGB PNG decode, documented)")

	var ward: String = _text(WARD_SHADER)
	_check(ward.find("uniform vec4 ward_color = vec4(0.62, 0.28, 1.0, 0.86);") >= 0,
		"ward veil default is linear with no source_color")
	var shard: String = _text(SHARD_SHADER)
	# PR #350: the shard default carries the base's source_color hint (the
	# declared (1.0, 0.302, 0.992) sRGB triple decodes to the authored linear
	# purple at render; without the hint the green channel renders 0.302 raw).
	_check(shard.find("uniform vec4 ward_color : source_color = vec4(1.0, 0.302, 0.992, 1.0);") >= 0,
		"shard default is the authored base purple with source_color (base e6410f47)")

	# Every touched shader still parses as a Shader resource.
	for path: String in [ESCAPE_SHADER, VINE_SHADER, ALARM_SHADER, NIAGARA_SHADER,
			LANDSCAPE_SHADER, LENS_SHADER, WARD_SHADER, SHARD_SHADER, BEAM_SHADER]:
		_check(load(path) is Shader, "shader loads: %s" % path.get_file())


# H-M01 (alpha): blend_add scales ALBEDO by ALPHA — multiply once. ------------
func _m01_escape_alpha() -> void:
	var escape: String = _text(ESCAPE_SHADER)
	_check(escape.find("ALBEDO = col * glow;") >= 0,
		"escape ALBEDO carries the unmultiplied colour (single multiply)")
	_check(escape.find("ALBEDO = col * glow * a;") < 0,
		"double-multiplying a^2 form is gone")
	_check(escape.find("ALPHA = a;") >= 0,
		"escape ALPHA still carries the contour coverage")


# H-M02: normalize-then-mix must equal mix-then-normalize with wet*total. -----
func _m02_puddle_branch() -> void:
	var land: String = _text(LANDSCAPE_SHADER)
	_check(land.find("vec3(0.035, 0.045, 0.060) * total, puddle * 0.85") >= 0,
		"puddle mix target is wet*total (not wet*max(total, 1.0))")
	_check(land.find("* max(total, 1.0), puddle * 0.85") < 0,
		"max(total, 1.0) rescale is gone from the mix target")
	_check(land.find("else if (puddle > 0.001)") >= 0,
		"zero-weight branch still keeps the flat authored wet tint")
	# Math mirror: for 0.001 < total < 1 the new form yields mix(base, wet, k)
	# exactly; the old form divided the puddle tint by total.
	var wet := WET
	for total: float in [0.25, 0.5, 0.9]:
		var col := Vector3(0.4, 0.3, 0.2) * total
		var k := 0.7
		var fixed: Vector3 = (col.lerp(wet * total, k)) / total
		var base: Vector3 = col / total
		var want: Vector3 = base.lerp(wet, k)
		_check((fixed - want).length() < 0.0001,
			"total=%.2f normalizes to mix(base, wet, k) exactly" % total)
	# 0.25/0.5 show the old form's overbright puddle outright (0.9 converges
	# to zero error at total 1, covered by the exactness loop).
	for total: float in [0.25, 0.5]:
		var col := Vector3(0.4, 0.3, 0.2) * total
		var k := 0.7
		var base: Vector3 = col / total
		var want: Vector3 = base.lerp(wet, k)
		var old: Vector3 = (col.lerp(wet * maxf(total, 1.0), k)) / total
		_check((old - want).length() > 0.01,
			"total=%.2f old form demonstrably overbright (%.3f vs %.3f)" % [total, old.x, want.x])
	# total >= 1 is byte-identical to the old form (no retune smuggled in).
	for total: float in [1.0, 2.5]:
		var col := Vector3(0.4, 0.3, 0.2) * total
		var k := 0.7
		var fixed: Vector3 = (col.lerp(wet * total, k)) / total
		var old: Vector3 = (col.lerp(wet * maxf(total, 1.0), k)) / total
		_check((fixed - old).length() < 0.00001,
			"total=%.1f unchanged from the old form" % total)


# H-M03: mask fail-closed, dwell, vine structure. ------------------------------
func _m03_vine_mask_dwell() -> void:
	_check(FileAccess.file_exists(MASK_PNG), "authored T_DoorWard_Mask.png is present")
	var f: FileAccess = FileAccess.open(MASK_PNG, FileAccess.READ)
	var w := 0
	var h := 0
	if f != null:
		f.seek(16)
		var b: PackedByteArray = f.get_buffer(8)
		f.close()
		if b.size() == 8:
			w = int(b[0]) * 16_777_216 + int(b[1]) * 65_536 + int(b[2]) * 256 + int(b[3])
			h = int(b[4]) * 16_777_216 + int(b[5]) * 65_536 + int(b[6]) * 256 + int(b[7])
	_check(w == 2048 and h == 2048, "mask measures 2048x2048 (%dx%d)" % [w, h])
	var vine: String = _text(VINE_SHADER)
	var vine_gd: String = _text(VINE_SCRIPT)
	_check(vine.find("is NOT bound") >= 0 and vine_gd.find("is NOT bound") >= 0,
		"both files document the mask as NOT bound (fail-closed decision)")
	_check(not _line_binds_mask(vine) and not _line_binds_mask(vine_gd),
		"no load/preload/parameter/uniform line binds T_DoorWard_Mask")
	_check(vine_gd.find("T_DoorWard_Glyph_Hand.png") >= 0 and vine_gd.find("T_DoorWard_Lines.png") >= 0,
		"glyph + lines textures stay bound")
	_check(vine_gd.find("IMPACT_DWELL_SECONDS: float = 0.35") >= 0
		and vine_gd.find("PORT_DECISION") >= 0,
		"0.35 s contact dwell stays labelled PORT_DECISION (HL-3)")
	# Live structure: five thorny strands riding alongside the QuadMesh.
	var scr: GDScript = load(VINE_SCRIPT) as GDScript
	_check(scr != null and scr.can_instantiate(), "vine_lock script instantiates")
	if scr == null or not scr.can_instantiate():
		return
	var node: Node3D = scr.new() as Node3D
	root.add_child(node)
	await process_frame
	var visual: MeshInstance3D = node.get_node_or_null("VinePlane") as MeshInstance3D
	var root3d: Node3D = node.get_node_or_null("Vine3D") as Node3D
	var strands_ok := true
	var thorns_ok := true
	if root3d != null:
		var strands: Array[Node] = root3d.get_children()
		strands_ok = strands.size() == 5
		for s_var: Node in strands:
			# Sibling name clashes are engine-mangled (@MeshInstance3D@N),
			# so pin the structure (MeshInstance3D x3 thorns), not the name.
			thorns_ok = thorns_ok and (s_var is MeshInstance3D) and s_var.get_child_count() == 3
	_check(visual != null and visual.mesh is QuadMesh
		and (visual.mesh as QuadMesh).size == Vector2(2.6, 3.4),
		"veil stays the authored 2.6x3.4 m QuadMesh")
	_check(root3d != null and strands_ok and thorns_ok,
		"five ThornVine strands with three thorns each ride alongside")
	node.call("activate")
	_check(bool(node.call("is_sealed")) and visual.visible and root3d.visible,
		"activate() seals: veil + strands visible")
	node.call("shatter")
	_check(not bool(node.call("is_sealed")) and not visual.visible and not root3d.visible,
		"shatter() opens: veil + strands hidden")
	node.queue_free()


# H-M04: MID green seam with purple-active default. ----------------------------
func _m04_shard_mid() -> void:
	var shard: String = _text(SHARD_SHADER)
	_check(shard.find("uniform vec3 idle_tint = vec3(0.2051, 1.0, 0.4452);") >= 0,
		"idle_tint carries the authored MID green (linear, no source_color)")
	_check(shard.find("uniform float activation : hint_range(0.0, 1.0) = 1.0;") >= 0,
		"activation defaults to 1.0 (pinned purple-active look preserved)")
	_check(shard.find("mix(idle_tint, ward_color.rgb, clamp(activation, 0.0, 1.0))") >= 0,
		"MID green blends toward the active purple through activation")
	# Hex proof, mirrored in GDScript: 0x7D/0xB2 decode to the MID tuple.
	_check(absf(_srgb_to_linear(125.0 / 255.0) - 0.2051) < 0.002
		and absf(_srgb_to_linear(178.0 / 255.0) - 0.4452) < 0.003,
		"idle_tint is the linear decode of MID Hex 7DFFB2 (H-M04 proof)")
	# Blend endpoints: 1.0 keeps the pinned purple, 0.0 yields the MID green.
	var active: Vector3 = MID_GREEN.lerp(ACTIVE_PURPLE, 1.0)
	var idle: Vector3 = MID_GREEN.lerp(ACTIVE_PURPLE, 0.0)
	_check((active - ACTIVE_PURPLE).length() < 0.0001
		and (idle - MID_GREEN).length() < 0.0001,
		"activation endpoints are exact (1.0=purple 0.0=MID green)")


# H-M05: screen sampler must not wrap. -----------------------------------------
func _m05_lens_repeat() -> void:
	var lens: String = _text(LENS_SHADER)
	_check(lens.find("uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;") >= 0,
		"screen_tex is repeat_disable (no edge-wrap past [0, 1])")
	# PR #350: the check requires the repeat declaration it documents (the old
	# first alternative accepted the repeat-less declaration, so a regression
	# dropping repeat_enable passed silently).
	_check(lens.find("uniform sampler2D drop_tex : filter_linear_mipmap, repeat_enable;") >= 0,
		"drop_tex declares repeat_enable (tiling 2.0 needs the wrap)")


# H-M20 (source half): authored beam row + radius + recorded side lobe. --------
func _m20_beam_pins() -> void:
	var beam: String = _text(BEAM_SHADER)
	_check(beam.find("render_mode unshaded, blend_add,") >= 0,
		"beam stays additive/unlit (no solid-bar reintroduction)")
	_check(beam.find("uniform vec4 beam_color = vec4(5.0, 4.3813, 3.5156, 0.5);") >= 0,
		"beam HDR triple is authored (5.0/4.3813/3.5156, never sRGB-decoded)")
	_check(beam.find("beam_color : source_color") < 0,
		"beam HDR value carries no source_color (5.0 must not decode to ~34)")
	_check(beam.find("fake_glow_side_width") >= 0 and beam.find("side lobe") >= 0,
		"1 m side-lobe decision stays recorded in-shader")
	var gd: String = _text(BEAM_SCRIPT)
	_check(gd.find("VISUAL_RADIUS_M: float = 0.0075") >= 0,
		"fallback cylinder radius is half the authored 1.5 cm centre line")
	_check(gd.find("set_shader_parameter(\"radial_axis\", 1)") >= 0,
		"Y-cylinder fallback keeps the line on its shaft (radial_axis 1)")
	_check(gd.find("set_shader_parameter(\"fade_distance\", 25.0)") >= 0,
		"fallback carries the authored 25 m fade")
	_check(gd.find("beam_radius_m: float = 0.1") >= 0,
		"trigger radius defaults to the authored 0.10 m")
	# Live family metric agrees with the 0.10 m default.
	var parsed: Variant = JSON.parse_string(_text(DEVICES_RUNTIME))
	var metric_ok := false
	if parsed is Dictionary:
		var stats: Variant = (parsed as Dictionary).get("stats", {})
		if stats is Dictionary:
			var fams: Variant = (stats as Dictionary).get("family_defaults", {})
			if fams is Dictionary:
				var lb: Variant = (fams as Dictionary).get("light_beam", {})
				if lb is Dictionary:
					var metric: Variant = (lb as Dictionary).get("metric", {})
					if metric is Dictionary:
						metric_ok = absf(float((metric as Dictionary).get("radius_m", -1.0)) - 0.1) < 0.0001
	_check(metric_ok, "live light_beam metric radius_m is 0.10 m")
