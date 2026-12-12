extends RefCounted
## Navigation steering for guards and civilians (RE-I-10), the AI-side consumer.
##
## What ships authored: a navmesh per map, `NavArea_Bushes/_Door/_PrivateArea`,
## four `GA_NavLink_*` behaviours, `EQS_FindNavigableLocationNearQuerier`,
## `TATPathFollowingComponent` on every `AIC_*`. What the port had: no
## `NavigationRegion3D`, no `NavigationAgent3D`, no `map_get_path` -- every
## patrol, chase and investigation was straight-line `move_and_slide`, and 113 of
## 173 multi-point patrol paths turn more than 30 degrees (RE-I-06/RE-I-10).
##
## Splitting the work: *baking* a NavigationRegion3D per loaded map is T09's
## (level_loader geometry/placement), so this module never bakes. It consumes a
## map if one exists and **degrades explicitly** when it does not:
##   * `state == STATE_READY`  - a map with a region is synced, paths are used;
##   * `state == STATE_NO_MAP` - no navigation map/region; straight-line
##     steering plus one loud warning per process (`degraded_reason`), and
##     `degraded_frames()` counts the frames spent without navigation so the
##     condition is measurable instead of silent.
## A map that appears later (T09's bake finishing after spawn) is picked up on
## the next `step_towards` call; the agent is created lazily so a map-less
## session never instantiates a NavigationAgent3D (which would warn per agent).
##
## Arrival radius is the port's existing 1.0 m waypoint gate
## (`guard_ai._patrol_service_waypoint`); this module only supplies direction.

const STATE_UNKNOWN := "unknown"
const STATE_READY := "ready"
const STATE_NO_MAP := "no_map"
## Repath throttle: a target that has not moved more than this is not re-pathed
## every frame (NavigationAgent3D already throttles internally; this keeps the
## target set cost off the hot path for a guard standing still).
const RETARGET_MIN_MOVE_M := 0.35
const AGENT_RADIUS_M := 0.45
const AGENT_HEIGHT_M := 2.0
const PATH_DESIRED_DISTANCE_M := 0.6
## Issue #89 fail-closed steering. When no navigation map is baked (the shipped
## `TAT2_NAV=off` opts out) the helper degrades to straight-line steering, which
## aimed through walls and closed doors. Those blockers are all world-statics
## on layer 1 (walls, closed `SwingingDoor` leaves, `blocking_volume` bodies),
## so a chest-height ray on the world mask is the authored-intent hold signal:
## a blocked straight line holds (ZERO) instead of pressing into the wall.
## NPC bodies (guard 4, civilian 8, player 2) are outside the mask, so another
## NPC never blocks; floors sit below the horizontal ray. Fail open whenever
## there is no physics space to ask (off-tree body, pre-sync map).
const WORLD_MASK_M := 1
const BLOCK_RAY_HEIGHT_M := 1.0
const BLOCK_MIN_DIST_M := 0.3

static var _degraded_warned: bool = false
static var _degraded_frames_total: int = 0
static var _ready_frames_total: int = 0
static var _blocked_frames_total: int = 0

var _body: Node3D
var _agent: NavigationAgent3D
var _target: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _state: String = STATE_UNKNOWN
var _degraded_frames: int = 0
var _ready_frames: int = 0
var _repaths: int = 0
var _empty_paths: int = 0
var _blocked_frames: int = 0


## Port-only: binds the steered body and resets port steering state.
func setup(body: Node3D) -> void:
	_body = body
	_state = STATE_UNKNOWN


## Port-only: accessor for port steering state (ready/no_map).
func state() -> String:
	return _state


## Port-only: port counter accessor for no-navigation frames.
func degraded_frames() -> int:
	return _degraded_frames


## Port-only: port counter accessor for navigated frames.
func ready_frames() -> int:
	return _ready_frames


## Port-only: port counter accessor for generated-path target sets.
func repath_count() -> int:
	return _repaths


## Port-only: port counter accessor for degenerate generated paths.
func empty_path_count() -> int:
	return _empty_paths


## Port-only: port counter accessor for blocked straight-line holds.
func blocked_frames() -> int:
	return _blocked_frames


## Port-only: process-wide port counter accessor for blocked holds.
static func blocked_frames_total() -> int:
	return _blocked_frames_total


## Port-only: process-wide port counter accessor for degraded frames.
static func degraded_frames_total() -> int:
	return _degraded_frames_total


## Port-only: process-wide port counter accessor for navigated frames.
static func ready_frames_total() -> int:
	return _ready_frames_total


## Port-only: resets port steering diagnostic counters.
static func reset_stats() -> void:
	_degraded_warned = false
	_degraded_frames_total = 0
	_ready_frames_total = 0
	_blocked_frames_total = 0


## Navigation map of this body's world, or an invalid RID.
## Port-only: Godot World3D navigation-map RID accessor for generated map.
func _nav_map() -> RID:
	if _body == null or not _body.is_inside_tree() or _body.get_world_3d() == null:
		return RID()
	var world: World3D = _body.get_world_3d()
	if not world.has_method("get_navigation_map"):
		return RID()
	return world.get_navigation_map()


## True when a navigation map exists, has been synchronised at least once AND
## carries at least one navigation region (i.e. a navmesh has actually been
## baked). Godot's default map syncs with zero regions, so iteration id alone is
## not evidence of a usable map. Queries before the first sync log an engine
## error, so those are skipped too.
## Port-only: Godot NavigationServer3D sync/region probe over generated map.
func map_ready() -> bool:
	var map: RID = _nav_map()
	if not map.is_valid():
		return false
	if NavigationServer3D.map_get_iteration_id(map) == 0:
		return false
	return NavigationServer3D.map_get_regions(map).size() > 0


## Port-only: lazy Godot NavigationAgent3D creation for generated paths.
func _ensure_agent() -> bool:
	if _agent != null and is_instance_valid(_agent):
		return true
	if _body == null or not _body.is_inside_tree():
		return false
	if not map_ready():
		return false
	_agent = NavigationAgent3D.new()
	_agent.name = "NavAgent"
	_agent.radius = AGENT_RADIUS_M
	_agent.height = AGENT_HEIGHT_M
	_agent.path_desired_distance = PATH_DESIRED_DISTANCE_M
	_agent.target_desired_distance = 0.5
	_agent.avoidance_enabled = false
	_body.add_child(_agent)
	return true


## Unit direction (XZ) the body should move this frame to make progress toward
## `target`, plus the distance left. Falls back to straight-line when there is no
## navigation data; callers keep their own speed and their own `move_and_slide`.
## Port-only: Godot NavigationAgent3D path consumer over generated region
## with straight-line degradation; shipped UTATPathFollowingComponent
## (TAT.hpp:11365) is not consumed.
func step_towards(target: Vector3) -> Vector3:
	if _body == null:
		return Vector3.ZERO
	if not map_ready():
		_note_degraded()
		if straight_blocked(target):
			_note_blocked()
			return Vector3.ZERO
		return _straight(target)
	if _ensure_agent():
		_state = STATE_READY
		_ready_frames += 1
		_ready_frames_total += 1
		if not _has_target or _target.distance_to(target) > RETARGET_MIN_MOVE_M:
			_target = target
			_has_target = true
			_agent.target_position = target
			_repaths += 1
		var next: Vector3 = _agent.get_next_path_position()
		var dir: Vector3 = next - _body.global_position
		dir.y = 0.0
		if dir.length() < 0.001:
			# A path that lands on the body (already there, or a degenerate map
			# point) must not freeze the caller: aim straight and let its own
			# arrival test decide.
			_empty_paths += 1
			return _straight(target)
		return dir.normalized()
	_note_degraded()
	return _straight(target)


## Port-only: XZ straight-line direction helper for degraded steering.
func _straight(target: Vector3) -> Vector3:
	var dir: Vector3 = target - _body.global_position
	dir.y = 0.0
	if dir.length() < 0.0001:
		return Vector3.ZERO
	return dir.normalized()


## Issue #89: is the degraded straight line to `target` blocked by authored
## world geometry (wall, closed door leaf, blocking volume)? Chest-height ray
## on the world mask; fails open (false) when there is no physics space, when
## the body is off-tree, or for nearer-than-reach targets. Never invents a
## path: callers hold when this is true.
## Port-only: Issue #89 chest-height world-mask ray hold for degraded
## straight-line steering; no shipped counterpart.
func straight_blocked(target: Vector3) -> bool:
	if _body == null or not _body.is_inside_tree():
		return false
	var base: Vector3 = _body.global_position
	var from: Vector3 = base + Vector3.UP * BLOCK_RAY_HEIGHT_M
	var to: Vector3 = Vector3(target.x, base.y + BLOCK_RAY_HEIGHT_M, target.z)
	if from.distance_to(to) < BLOCK_MIN_DIST_M:
		return false
	var world: World3D = _body.get_world_3d()
	if world == null:
		return false
	var space := world.direct_space_state
	if space == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK_M)
	if _body is PhysicsBody3D:
		query.exclude = [(_body as PhysicsBody3D).get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	return not hit.is_empty()


## Port-only: port degraded-state counter and once-per-process warning.
func _note_degraded() -> void:
	_state = STATE_NO_MAP
	_degraded_frames += 1
	_degraded_frames_total += 1
	if _degraded_warned:
		return
	_degraded_warned = true
	push_warning("[nav_steering] no synchronised navigation map (no NavigationRegion3D baked for this map); AI uses straight-line steering and will press into corners. Navmesh baking is T09's; this is the documented degradation (RE-I-10).")


## Issue #89: count a degraded frame that held on a blocked straight line
## (wall / closed door / blocking volume) instead of aiming through it. The
## state stays `no_map`: the map is still absent, the intent just stopped
## pressing into the wall.
## Port-only: port counter for degraded frames held on a blocked line.
func _note_blocked() -> void:
	_blocked_frames += 1
	_blocked_frames_total += 1


## Planar distance left to the current target, straight-line. Used by arrival
## gates that must not depend on path completion.
## Port-only: planar XZ distance helper for arrival gates.
func distance_to(target: Vector3) -> float:
	var flat: Vector3 = target - _body.global_position
	flat.y = 0.0
	return flat.length()
