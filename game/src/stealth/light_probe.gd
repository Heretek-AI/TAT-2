extends Node
## Evaluates player light visibility (0.0 shadow .. 1.0 lit) against all active scene lights.
## Supports Slithersap light short-circuiting (temporarily disables lights in radius).
##
## Perf: sampling is throttled to ~12.5 Hz and lights farther than LIGHT_SAMPLE_RANGE
## are rejected with a squared-distance early-out so a 96-light map never raycasts
## every light every physics frame.

const LIGHT_SAMPLE_RANGE: float = 25.0
const SAMPLE_MIN_INTERVAL_SEC: float = 0.08
const SAMPLE_CACHE_DISTANCE: float = 0.75
# Authored AI light curves. Both CurveFloat assets use RCIM_Cubic with zero
# arrive/leave tangents on the first key (UE's smoothstep) and RCIM_Linear on
# the second, so each is a clamped two-key smoothstep between the rows below.
# - extracted/json/AI/Data/C_LightIntensityToRangeMultiplier.json rows 10-33:
#   light intensity 0..1 -> detection range multiplier. Consumed by
#   BP_NPC_Base._LightIntensityToRangeMultiplierCurve (BP_NPC_Base rows 785-787).
# - extracted/json/AI/Data/C_MovementSpeedToMinimumLightDetectionValue.json rows
#   10-33: movement speed (cm/s) -> the minimum light-detection value a moving
#   player contributes. Consumed by the player's TATLightDetectionCharacterComponent
#   _MovementSpeedToMinimumLightIntensity (BP_TATPlayerCharacter rows 978-981).
# The endpoint values below are read from the generated curve tables
# (GameData.eval_standalone_curve, curves.json index); the constants are the
# documented fallback for a boot without generated data. The shared evaluator
# lerps RCIM_Cubic segments, so the zero-tangent cubic shape stays expressed as
# smoothstep here instead of being flattened to the evaluator's lerp.
const LIGHT_INTENSITY_CURVE: String = "C_LightIntensityToRangeMultiplier"
const MOVEMENT_SPEED_LIGHT_CURVE: String = "C_MovementSpeedToMinimumLightDetectionValue"
const LIGHT_INTENSITY_RANGE_MIN: float = 0.15 # C_LightIntensityToRangeMultiplier Time 0.0 / Value 0.15, rows 15-16
const LIGHT_INTENSITY_RANGE_MAX: float = 1.0 # C_LightIntensityToRangeMultiplier Time 1.0 / Value 1.0, rows 26-27
const MOVEMENT_SPEED_LIGHT_MAX_CM_S: float = 600.0 # C_MovementSpeedToMinimumLightDetectionValue Time 600.0, row 26
const MOVEMENT_SPEED_LIGHT_MIN_VALUE: float = 0.0 # C_MovementSpeedToMinimumLightDetectionValue Value 0.0, row 16
const MOVEMENT_SPEED_LIGHT_MAX_VALUE: float = 0.1 # C_MovementSpeedToMinimumLightDetectionValue Value 0.1, row 27
# Energy -> per-light visibility weight. Loader lights map authored UE
# Intensity through level_loader.LIGHT_INTENSITY_SCALE (1/15), so a median
# authored light (Intensity 15) arrives as energy 1.0. Before the lighting-
# fidelity wave that median light saturated at the old 4.2 ceiling and
# contributed 0.9; scaling by 0.9 restores that response while preserving the
# authored ordering below the median (authored 5 -> energy 0.333 -> 0.30).
# Floor/ceiling match the previous clamps so dim fills stay > 0 and a single
# light cannot exceed the fully-lit weight.
const LIGHT_ENERGY_TO_VISIBILITY: float = 0.9
const LIGHT_VISIBILITY_MIN: float = 0.15
const LIGHT_VISIBILITY_MAX: float = 0.9
## H1/H3 seam: probe raycasts use the loader's physics layers (bodies are
## created with collision_layer = 1 in level_loader._add_collider, and
## QueryOnly/HidingSpot geometry on layer 32 -- level_loader.gd:561/6155)
## and an eye-height offset. Named consts so a layer or offset change is
## one edit with a comment, not a silent mismatch. C7-2: layer 32 hedges
## occlude light probes too (UE QueryOnly answers traces); H3 stays
## HARD_LIMIT on the 0.9 m offset only (stealth balance, see ledger).
const OCCLUSION_MASK: int = 1 | 32
const EYE_OFFSET_M: float = 0.9
## H1: directionals are occluded along their light axis, not free. The
## to-light direction is the moon basis +Z convention shared with
## weather_visuals (moon disc sits along the +Z axis the light shines from).
## Range 50 m covers interiors; the sky always wins beyond that.
const DIRECTIONAL_OCCLUSION_RANGE: float = 50.0

## Cached GameData autoload for the static curve reads (never a hard preload, so
## the script still loads in a producer-less tree).
static var _game_data: Node = null

var registered_lights: Array[Light3D] = []
var disabled_until: Dictionary = {} # Light3D instance_id -> unix/run time
## (Single-slot _has_cache_* fields removed by H4: the two-slot ring above
## replaces them. short_circuit_lights/tick invalidate via _clear_slots().)
## H4: the single-slot cache thrashed with >1 sampler (player + guard
## queries alternate positions, so the 80 ms throttle never hit). Two slots —
## one per sampler in the 2-actor stealth loop — keyed by quantized position.
## More samplers than slots degrade to recompute, never to wrong values.
var _slot_pos: Array[Vector3] = []
var _slot_val: Array[float] = []
var _slot_ms: Array[int] = []
## #348: per-slot light-transform signature. The position+age key alone
## returned stale values after a spotlight or directional light moved/rotated
## inside the throttle window (or a light was added/removed/retuned). A slot
## only hits when its signature still matches the live registry.
var _slot_sig: Array = []
var _slot_next: int = 0
var _sample_calls: int = 0
var _sample_computes: int = 0


## Port-only: Godot Light3D registry add; shipped UE has no light-probe registry func
func register_light(light: Light3D) -> void:
	if not registered_lights.has(light):
		registered_lights.append(light)


## Port-only: Godot Light3D registry clear for the port probe; no shipped counterpart
func clear_lights() -> void:
	registered_lights.clear()
	disabled_until.clear()
	_clear_slots()


## Port-only: Slithersap short-circuit toggles Godot Light3D.visible; no shipped func
## (shipped game has no such light-toggle helper)
func short_circuit_lights(
	origin: Vector3,
	radius: float,
	duration_sec: float,
	now_sec: float,
) -> int:
	var count := 0
	for l in registered_lights:
		if not is_instance_valid(l):
			continue
		if l is DirectionalLight3D:
			continue
		if l.global_position.distance_to(origin) <= radius:
			l.visible = false
			disabled_until[l.get_instance_id()] = now_sec + duration_sec
			count += 1
	_clear_slots()
	return count


## Port-only: Godot _process-style re-enable of short-circuited lights; no shipped counterpart
func tick(now_sec: float) -> void:
	for l in registered_lights:
		if not is_instance_valid(l):
			continue
		var iid := l.get_instance_id()
		if disabled_until.has(iid) and now_sec >= float(disabled_until[iid]):
			l.visible = true
			disabled_until.erase(iid)
			_clear_slots()


## Returns how many times sampling actually recomputed (used by tests).
## Port-only: test telemetry counter for the port sampler cache; no shipped counterpart
func sample_compute_count() -> int:
	return _sample_computes


## P2-D6: _sample_calls was write-only telemetry. Total sample_visibility
## invocations (including 80 ms / 0.75 m cache hits); compare against
## sample_compute_count() to see the throttle/cache hit rate.
## Port-only: test telemetry for sampler invocations incl. cache hits; no shipped counterpart
func sample_call_count() -> int:
	return _sample_calls


## C_LightIntensityToRangeMultiplier: light intensity 0..1 -> detection range
## multiplier 0.15..1.0. Guards multiply their fresh sight range by this value.
## Endpoints are the authored keys; between them the authored zero-tangent cubic
## is smoothstep. Output stays inside the unchanged clamp range.
## Steam: CurveFloat /Game/AI/Data/C_LightIntensityToRangeMultiplier
## (extracted/json/AI/Data/C_LightIntensityToRangeMultiplier.json)
static func light_intensity_range_multiplier(intensity: float) -> float:
	var t: float = clampf(intensity, 0.0, 1.0)
	var v0: float = _curve_endpoint(LIGHT_INTENSITY_CURVE, 0.0, LIGHT_INTENSITY_RANGE_MIN)
	var v1: float = _curve_endpoint(LIGHT_INTENSITY_CURVE, 1.0, LIGHT_INTENSITY_RANGE_MAX)
	return clampf(
		lerpf(v0, v1, smoothstep(0.0, 1.0, t)),
		LIGHT_INTENSITY_RANGE_MIN,
		LIGHT_INTENSITY_RANGE_MAX,
	)


## C_MovementSpeedToMinimumLightDetectionValue: movement speed in cm/s -> the
## minimum light-detection value (0..0.1) a moving player contributes even when
## the sampled light is darker. Callers take max(sampled_light, this value).
## Steam: CurveFloat /Game/AI/Data/C_MovementSpeedToMinimumLightDetectionValue
## (extracted/json/AI/Data/C_MovementSpeedToMinimumLightDetectionValue.json)
static func minimum_light_detection_for_speed(speed_cm_s: float) -> float:
	var clamped: float = clampf(speed_cm_s, 0.0, MOVEMENT_SPEED_LIGHT_MAX_CM_S)
	var v0: float = _curve_endpoint(MOVEMENT_SPEED_LIGHT_CURVE, 0.0, MOVEMENT_SPEED_LIGHT_MIN_VALUE)
	var v1: float = _curve_endpoint(
		MOVEMENT_SPEED_LIGHT_CURVE,
		MOVEMENT_SPEED_LIGHT_MAX_CM_S,
		MOVEMENT_SPEED_LIGHT_MAX_VALUE,
	)
	return clampf(
		lerpf(v0, v1, smoothstep(0.0, MOVEMENT_SPEED_LIGHT_MAX_CM_S, clamped)),
		MOVEMENT_SPEED_LIGHT_MIN_VALUE,
		MOVEMENT_SPEED_LIGHT_MAX_VALUE,
	)


## One authored key value of a light curve. `documented` is returned when the
## generated index/table is unreadable, so a producer-less boot keeps the exact
## constants this file shipped with.
## Port-only: generated curves.json endpoint read with documented fallback
## (no shipped func; CurveFloat assets are CURVE_LIGHT/CURVE_SPEED above)
static func _curve_endpoint(curve_name: String, x: float, documented: float) -> float:
	var gd: Node = _game_data_node()
	if gd == null or not gd.has_method("eval_standalone_curve"):
		return documented
	var got: float = float(gd.call("eval_standalone_curve", curve_name, x, "Value", NAN))
	return documented if is_nan(got) else got


## Port-only: Godot GameData autoload lookup so the static curve read tolerates
## a producer-less tree; no shipped counterpart
static func _game_data_node() -> Node:
	if _game_data != null and is_instance_valid(_game_data):
		return _game_data
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_game_data = tree.root.get_node_or_null("GameData")
	return _game_data


## Per-light stealth weight for a local (omni/spot) light energy. 1.0 is the
## authored median (UE Intensity 15 -> energy 1.0 via the loader's 1/15 scale)
## and must read as the pre-lighting-wave 0.9 so fixing the render scale did not
## silently halve detection. Hand-placed Godot lights use the same energy space.
## Directional lights bypass this helper (0.25 factor in sample_visibility).
## Port-only: energy-to-weight clamp restoring the pre-lighting-wave response
## (no shipped UE helper with this clamp)
static func light_visibility_weight(energy: float) -> float:
	return clampf(energy * LIGHT_ENERGY_TO_VISIBILITY, LIGHT_VISIBILITY_MIN, LIGHT_VISIBILITY_MAX)


## Port-only: Godot raycast light sampler (occlusion, spot cone, cache slots);
## shipped detection is a BP/component flow, not this func
func sample_visibility(
	world_pos: Vector3,
	space_state: PhysicsDirectSpaceState3D,
	exclude: Array[RID] = [],
) -> float:
	_sample_calls += 1
	var now_ms: int = Time.get_ticks_msec()
	var sig: Array = _lights_signature()
	for slot_i: int in range(_slot_pos.size()):
		var age_ms: int = now_ms - _slot_ms[slot_i]
		if age_ms >= 0 and float(age_ms) < SAMPLE_MIN_INTERVAL_SEC * 1000.0:
			if _slot_pos[slot_i].distance_squared_to(world_pos) <= SAMPLE_CACHE_DISTANCE * SAMPLE_CACHE_DISTANCE:
				# #348: a moved/rotated spotlight or directional (or any
				# registry/energy change) misses the cache even when the
				# position and age still match.
				if slot_i < _slot_sig.size() and _slot_sig[slot_i] == sig:
					return _slot_val[slot_i]
	var total := 0.08 # ambient Kilcairn night floor
	var max_dist_sq: float = LIGHT_SAMPLE_RANGE * LIGHT_SAMPLE_RANGE
	for l in registered_lights:
		if not is_instance_valid(l) or not l.visible:
			continue
		if l is DirectionalLight3D:
			# H1: directionals no longer bypass occlusion. A moon/sky light
				# hidden behind level geometry must not leak up to 0.35
				# indoors. Off lights (energy <= 0.01) skip like locals.
				if l.light_energy <= 0.01:
					continue
				if _directional_occluded(l, world_pos, space_state, exclude):
					continue
				total += clampf(l.light_energy * 0.25, 0.0, 0.35)
				continue
		if l.light_energy <= 0.01:
			continue
		var dist_sq: float = l.global_position.distance_squared_to(world_pos)
		if dist_sq > max_dist_sq:
			continue
		var max_range: float = 12.0
		if l is OmniLight3D:
			max_range = l.omni_range
		elif l is SpotLight3D:
			max_range = l.spot_range
			# H-H13: a spot only lights inside its cone. Godot's `spot_angle`
			# is the half-angle; the cone axis is the light's global forward
			# (-basis.z). A point behind/beside the light gets no local light
			# (only the ambient floor). `spot_angle_attenuation` shapes the
			# edge but is not the cone gate.
			var to_sample: Vector3 = world_pos - l.global_position
			if to_sample.length_squared() > 0.000001:
				var forward: Vector3 = -l.global_transform.basis.z
				if forward.length_squared() > 0.000001:
					var cos_limit: float = cos(deg_to_rad(l.spot_angle))
					if forward.normalized().dot(to_sample.normalized()) < cos_limit:
						continue
		if max_range <= 0.01 or dist_sq > max_range * max_range:
			continue
		var q := PhysicsRayQueryParameters3D.create(
			l.global_position,
			world_pos + Vector3.UP * EYE_OFFSET_M,
			OCCLUSION_MASK,
			exclude,
		)
		var hit := space_state.intersect_ray(q)
		if not hit.is_empty():
			continue
		var dist: float = sqrt(dist_sq)
		var falloff := 1.0 - clampf(dist / max_range, 0.0, 1.0)
		total += falloff * falloff * light_visibility_weight(l.light_energy)
	var result: float = clampf(total, 0.0, 1.0)
	_store_slot(world_pos, result, now_ms, sig)
	_sample_computes += 1
	return result


## H1 helper: ray from the sample point toward the directional source.
## Returns true (occluded) on any blocking hit; fail-open (false) when the
## physics space is unusable so a bad query never reports full darkness.
## Port-only: directional-light occlusion ray helper for sample_visibility
## (no shipped counterpart)
func _directional_occluded(
	light: DirectionalLight3D,
	world_pos: Vector3,
	space_state: PhysicsDirectSpaceState3D,
	exclude: Array[RID],
) -> bool:
	if light == null or space_state == null:
		return false
	# H-H13: occlude along the light's real (global) axis. A directional light
	# parented under a rotated node has a local basis that still points +Z, so
	# the local basis ray misses the geometry the global light actually hits.
	var to_light: Vector3 = light.global_basis * Vector3(0.0, 0.0, 1.0)
	if to_light.length() < 0.001:
		return false
	var q := PhysicsRayQueryParameters3D.create(
		world_pos + Vector3.UP * EYE_OFFSET_M,
		world_pos + Vector3.UP * EYE_OFFSET_M + to_light.normalized() * DIRECTIONAL_OCCLUSION_RANGE,
		OCCLUSION_MASK,
		exclude,
	)
	var hit: Dictionary = space_state.intersect_ray(q)
	return not hit.is_empty()


## H4: ring-store one computed value; two slots cover the player + guard
## sampler pair without thrash.
## Port-only: two-slot sampler cache invalidation helper; no shipped counterpart
func _clear_slots() -> void:
	_slot_pos.clear()
	_slot_val.clear()
	_slot_ms.clear()
	_slot_sig.clear()
	_slot_next = 0


## #348: transform signature of the live light registry. Origins matter for
## every light; basis vectors matter for spots and directionals (a rotated
## omni is symmetric, so its basis is excluded to avoid false misses).
## Energy is included so a retuned light recomputes too.
## Port-only: light-transform/energy signature keying the H4 cache slots
## (no shipped counterpart)
func _lights_signature() -> Array:
	var sig: Array = []
	sig.append(registered_lights.size())
	for l: Light3D in registered_lights:
		if not is_instance_valid(l):
			sig.append(0)
			continue
		var t: Transform3D = (l as Node3D).global_transform
		sig.append(l.get_instance_id())
		sig.append(t.origin)
		sig.append(l.light_energy)
		if l is SpotLight3D or l is DirectionalLight3D:
			sig.append(t.basis.x)
			sig.append(t.basis.y)
			sig.append(t.basis.z)
	return sig


## Port-only: ring-store for one sampler cache slot; no shipped counterpart
func _store_slot(world_pos: Vector3, value: float, now_ms: int, sig: Array) -> void:
	if _slot_pos.size() < 2:
		_slot_pos.append(world_pos)
		_slot_val.append(value)
		_slot_ms.append(now_ms)
		_slot_sig.append(sig.duplicate())
		return
	_slot_pos[_slot_next] = world_pos
	_slot_val[_slot_next] = value
	_slot_ms[_slot_next] = now_ms
	_slot_sig[_slot_next] = sig.duplicate()
	_slot_next = (_slot_next + 1) % 2
