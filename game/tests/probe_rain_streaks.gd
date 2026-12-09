extends SceneTree
## Headless rain-streak rendering probe (issue #311).
##
## Street screenshots show rain as discrete vertical grey line segments hanging
## in air; UE S13 (NS_Rain_WeatherSystem) has hiss + splash with no such
## artifacts. Authored state (read-only, cited):
## - game/data/generated/vfx/systems.json: NS_Rain_WeatherSystem runs three
##   enabled emitters (MainRainDrops_CPU + MainRainDrops_GPU + RainSplashes)
##   with sprite renderers in ENiagaraSpriteFacingMode::FaceCamera and
##   velocity-driven scale/SubUV modules (ScaleSpriteSize, Scale Alpha).
## - extracted/json/Art/VFX/Environment/RainStorm/MI_RainDrops_Additive.json
##   BasePropertyOverrides: BlendMode BLEND_Additive, ShadingModel MSM_Unlit.
##
## The port's make_rain (game/src/core/weather_visuals.gd) built spherical
## BILLBOARD_ENABLED cards with MIX alpha blend, so every 0.035 x 0.7 m quad
## faced the camera and occluded the street as a discrete grey card. The fix
## pins: no material billboard (draw-side billboards discard the particle
## transform orientation, so streaks would stay screen-vertical under the
## Q/R-lean camera roll) + emitter TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
## (copy-shader velocity alignment) + the authored additive unlit blend.
##
## Run (lock queues behind the serial baseline; never bypass it):
##   flock /tmp/opencode/tat2-godot.lock tools/godot --headless --path game \
##     --script res://tests/probe_rain_streaks.gd

const WeatherVisuals := preload("res://src/core/weather_visuals.gd")

var fails: int = 0
var checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", msg)


func _run() -> void:
	var host := Node3D.new()
	root.add_child(host)
	var rain_preset: Dictionary = { "rain": { "enabled": true, "intensity": 1.0 } }
	var rain: Node3D = WeatherVisuals.make_rain(host, rain_preset) as Node3D
	_check(rain != null, "rain volume built for full-intensity preset")
	if rain == null:
		print("RAIN_STREAKS_PROBE PASS checks=", checks, " fails=", fails)
		quit(1)
		return
	var columns: int = rain.get_child_count()
	# #61: grid refined 4x4 -> 8x8 (7.5 m cells) with centre+corner probes.
	_check(columns == 64, "rain split into 8x8 occlusion columns (got %d)" % columns)

	var drops: GPUParticles3D = null
	for c: Node in rain.get_children():
		if c is GPUParticles3D:
			drops = c as GPUParticles3D
			break
	_check(drops != null, "at least one rain column present")
	if drops != null:
		var pm: ParticleProcessMaterial = drops.process_material as ParticleProcessMaterial
		_check(pm != null, "column uses ParticleProcessMaterial")
		if pm != null:
			var no_align_flag: bool = not pm.particle_flag_align_y
			_check(no_align_flag, "no process-side align flag (copy-shader owns it)")
			_check(
				pm.gravity.length() > 20.0,
				"gravity drives a falling streak (got %s)" % str(pm.gravity),
			)
			var want_align: int = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
			var aligned: bool = drops.transform_align == want_align
			_check(
				aligned,
				"emitter Z-billboard + Y-to-velocity (got %d)" % int(drops.transform_align),
			)
		var quad: QuadMesh = drops.draw_pass_1 as QuadMesh
		_check(quad != null, "draw pass is a streak quad")
		if quad != null:
			_check(
				quad.size.y > quad.size.x * 8.0,
				"quad is a streak, not a blob (%s)" % str(quad.size),
			)
		var qmat: StandardMaterial3D = null
		if quad != null:
			qmat = quad.material as StandardMaterial3D
		_check(qmat != null, "streak quad carries a StandardMaterial3D")
		if qmat != null:
			var unshaded: bool = qmat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
			_check(unshaded, "streak material unshaded (authored MSM_Unlit)")
			var no_bb: bool = qmat.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED
			_check(no_bb, "no material billboard (got %d)" % int(qmat.billboard_mode))
			var additive: bool = qmat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
			_check(
				additive,
				"additive blend (authored BLEND_Additive, got %d)" % int(qmat.blend_mode),
			)

	# Off presets still build nothing.
	var clear_preset: Dictionary = { "rain": { "enabled": false, "intensity": 0.0 } }
	var clear: Node3D = WeatherVisuals.make_rain(host, clear_preset) as Node3D
	_check(clear == null, "clear preset builds no rain volume")

	print("RAIN_STREAKS_PROBE PASS checks=", checks, " fails=", fails)
	quit(0 if fails == 0 else 1)
