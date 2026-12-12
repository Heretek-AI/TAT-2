extends SceneTree
## R1 volumetric-beam test (#313/#239 sibling pair, shared root cause).
##
## The authored SM_LightBeam card material is additive/unlit with a 1.5 cm
## centre line + 6 % fake glow and a 25 m fade. The P4.5 profile (pinned by
## probe_p1_beams.gd) already kills the broad cream slab radially, but two
## defects survived at HEAD and produced the "opaque white bar / hard
## termination" captures:
##   1. the fade read the interpolated vertex with no world-units guarantee,
##      so the 25 m authored fade was not provably holding in metres on cards
##      scaled up to 236x — it is now an explicit world-space distance;
##   2. the profile held full energy to the last vertex, so a beam ending in
##      mid-air terminated in a hard quad edge — now an axial end-cap fade.
## The shader now fades on world-space camera distance and applies a
## PORT_DECISION axial end-cap fade (outer 8 % of each end of the authored
## 10.2 cm local-X span; no authored axial term exists).
##
## This test mirrors the shader math in GDScript (same smoothstep bands) and
## pins the shader source, so a regression of either fade fails here while
## probe_p1_beams keeps pinning the authored values.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_r1_beam_volumetric.gd

const SHADER_PATH := "res://src/core/tat_beam.gdshader"
const THICKNESS := 0.015
const LINE_OPACITY := 0.5
const FALLOFF := 0.25
const GLOW_OPACITY := 0.06
const GLOW_THICK := 0.02
const GLOW_WIDTH := 0.085
const GLOW_CP := 2.0
const GLOW_P := 1.1
const FADE := 25.0
const CARD_X_MIN := -0.001
const CARD_X_SPAN := 0.102

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("R1_BEAMS OK ", label)
	else:
		fails += 1
		printerr("R1_BEAMS FAIL ", label)


static func _glow(radius: float) -> float:
	var core_r: float = maxf(GLOW_THICK * 0.5, 0.0001)
	var center_r: float = maxf(GLOW_WIDTH, core_r + 0.0001)
	var body_t: float = clampf(1.0 - radius / center_r, 0.0, 1.0)
	var body: float = pow(body_t, maxf(GLOW_P, 0.001))
	var core_t: float = clampf(1.0 - radius / core_r, 0.0, 1.0)
	var core: float = pow(core_t, maxf(GLOW_CP, 0.001))
	return GLOW_OPACITY * minf(body + core, 1.0)


static func _axial(x: float) -> float:
	var t: float = clampf((x - CARD_X_MIN) / CARD_X_SPAN, 0.0, 1.0)
	return smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.0, t))


static func _dist(cam: float) -> float:
	var start: float = FADE * 0.75
	return 1.0 - smoothstep(start, maxf(FADE, start + 0.001), cam)


static func _alpha(radius: float, x: float, cam: float) -> float:
	var half_t: float = maxf(THICKNESS * 0.5, 0.0005)
	var inner: float = maxf(half_t * (1.0 - FALLOFF), 0.0)
	var outer: float = maxf(half_t * (1.0 + FALLOFF), inner + 0.0001)
	var line: float = 1.0 - smoothstep(inner, outer, radius)
	var a: float = clampf(LINE_OPACITY * line + _glow(radius), 0.0, 1.0)
	return clampf(a * _axial(x) * _dist(cam), 0.0, 1.0)


func _text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _run() -> void:
	await process_frame
	var txt: String = _text(SHADER_PATH)
	_check(txt != "", "beam shader source loads")
	_check(txt.find("render_mode unshaded") >= 0 and txt.find("blend_add") >= 0
		and txt.find("depth_draw_never") >= 0 and txt.find("cull_disabled") >= 0,
		"render_mode stays additive/unlit/two-sided/depth-write-off")
	_check(txt.find("varying vec3 v_world") >= 0
		and txt.find("MODEL_MATRIX * vec4(VERTEX, 1.0)") >= 0
		and txt.find("CAMERA_POSITION_WORLD") >= 0,
		"distance fade uses world-space camera distance")
	_check(txt.find("= length(VERTEX)") < 0,
		"local-space length(VERTEX) fade is gone (comment may cite it)")
	_check(txt.find("radial_axis == 0") >= 0 and txt.find("smoothstep(0.0, 0.08") >= 0
		and txt.find("smoothstep(0.92, 1.0") >= 0,
		"card-only axial end-cap fade with 8 % end bands")
	_check(txt.find("(v_local.x + 0.001) / 0.102") >= 0,
		"axial span is the authored 10.2 cm local-X bounds")
	_check(txt.find("center_line_thickness = 0.015") >= 0
		and txt.find("fake_glow_opacity = 0.06") >= 0
		and txt.find("fade_distance = 25.0") >= 0
		and txt.find("5.0, 4.3813, 3.5156, 0.5") >= 0,
		"authored defaults unchanged (no retune smuggled in)")
	_check(txt.find("fake_glow_side_width *") < 0
		and txt.find("sphere_mask_opacity *") < 0
		and txt.find("edge_fade_power *") < 0,
		"exposed-but-inert terms stay out of the math (probe_p1_beams contract)")

	var center: float = _alpha(0.0, 0.05, 8.0)
	_check(absf(center - clampf(LINE_OPACITY + GLOW_OPACITY, 0.0, 1.0)) < 0.0001,
		"mid-span core keeps full authored energy (%.4f)" % center)
	_check(_alpha(0.0, 0.101, 8.0) < 0.02 and _alpha(0.0, CARD_X_MIN, 8.0) < 0.0001,
		"end caps fade to zero (far=%.4f near=%.4f)" % [
			_alpha(0.0, 0.101, 8.0),
			_alpha(0.0, CARD_X_MIN, 8.0),
		])
	_check(absf(_axial(0.05) - 1.0) < 0.0001 and absf(_axial(0.04) - 1.0) < 0.0001,
		"inner 84 % of the span is untouched by the end fade")
	_check(_alpha(0.0, 0.0928, 8.0) > 0.95 * center,
		"beam still reads at 92 % span (%.4f vs core %.4f)" % [_alpha(0.0, 0.0928, 8.0), center])
	var shell: float = _alpha(0.50, 0.05, 8.0)
	_check(shell <= 0.0001, "1 m card silhouette stays invisible (shell=%.5f)" % shell)
	_check(absf(_alpha(0.0, 0.05, 8.0) - center) < 0.0001
		and _alpha(0.0, 0.05, 20.0) < center and _alpha(0.0, 0.05, 20.0) > 0.1
		and _alpha(0.0, 0.05, 25.0) <= 0.0001,
		"world-space distance fade: full at 8 m, partial at 20 m, gone at 25 m")
	for cam: float in [2.0, 6.0]:
		var core: float = _alpha(0.0, 0.05, cam)
		var edge: float = _alpha(0.50, 0.05, cam)
		_check(core > 0.5 and edge / maxf(core, 0.0001) < 0.01,
			"edge contrast below threshold at %d m (core=%.3f edge=%.5f)" % [int(cam), core, edge])

	print("R1_BEAMS %s checks=%d fails=%d" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(0 if fails == 0 else 1)
