extends RefCounted
## Binary acoustic occlusion (RE-I-05): walls block, open portals pass.
##
## What ships authored: all 54 `DT_HearingStimProperties` rows declare
## `PropogateThroughOpenPortals`, `BP_TATAcousticPortal` places 285 portal boxes
## (7 sublevels, 100 cm cube at the component origin, per-instance scale on the
## root), and `HearingData.acoustic_portals()` already exposes every transform in
## Godot metres + basis + authored box scale. What the port had: `_hear` never
## raycast, so a guard heard a footstep through a wall (`docs/FIDELITY_GAPS.md`
## records "285 portals read-only" as a KNOWN gap).
##
## There is NO recoverable attenuation value: the dump carries no `AkAttenuation`
## asset and the DT has no wall-penalty field, so any dB/m number would be
## invented. The defensible model is therefore binary and it is the one the audit
## prescribes: a segment that crosses world geometry is heard only when the
## crossing lies inside an authored acoustic portal box, and a closed swinging
## door at that crossing blocks it (the portal says "sound may pass through this
## doorway", the door says "the doorway is shut").
##
## Shipped transparency exception (DefaultEngine.ini, verified live): the
## collision profiles that ignore the AOE channel need no portal — SemiSolidWall
## / SemiSolidWallDynamic (both AOE and Visibility, "sound/sight/AOE can travel
## through it", :728-729) and BlockAllExceptAOE (:701). BlockAllExceptVision
## ignores ONLY Visibility (:725) so sight passes it via
## SurfaceResolver.ray_blocked while hearing still blocks — the two systems are
## intentionally NOT shared (sight = visibility profiles, hearing = its own
## acoustic-transparent profiles). Unauthored theory: shipped INI profiles.
## INVENTED_IN_PORT: the binary transparent/opaque verdict (no per-profile
## attenuation exists to recover). TERMINAL: whether native AkAudio
## occlusion traces AOE or a dedicated acoustic trace.
##
## STILL_UNVERIFIED scaled-distance seam (T03-03, Cycle 5 Wave 2): shipped
## UTATAISettings carries `DistanceMultiplierWhenPropagatingThroughClosedPortal`
## @+0x134 (`TAT.hpp:8148`) — closed-portal propagation is multiplied-distance
## pass-through, NOT the binary block below. The multiplier value/formula is
## UNRECOVERED: absent from DefaultGame.ini + DefaultEngine.ini, no proven
## .data CDO slot; HearingLaw2 (tools/re/ghidra_scripts/HearingLaw2.java)
## targets the registrar + portal-subsystem callees. closed_portal_distance_
## multiplier() exposes the seam; consumers switch to it when the value lands.
## The binary verdict remains the shipped-until-proven behaviour meanwhile.
##
## Fail-open by construction: no physics space, a zero-length segment, or a
## listener/source outside the tree hears the stimulus as before. Every
## fail-open and every block is counted, so the condition is measurable.
##
## 06-54 closure split: portal-propagation direction VERIFIED_EXACT (all 54 DT
## rows `PropogateThroughOpenPortals`; `TAT.hpp:8512,8518` portal/room decls) ·
## fail-open/no-penalty INVENTED_IN_PORT (the binary clear/block model and the
## fail-open verdicts are port decisions; no AkAttenuation/wall-penalty field
## exists in `FTATHearingEventStimSettings` `TAT.hpp:1292-1304`, so any penalty
## number would be invented) · exact UE penalty TERMINAL (needs native dump).
## The fail-open verdicts are kept (flipping no_space to blocked would deafen
## guards in detached/unit contexts where no physics space exists) but are now
## counted AND warned once per reason (06-54), so the condition is also loud.
##
## An open portal only admits the segment past that one crossing: the ray keeps
## going toward the source, so a wall behind the doorway still blocks. The broad
## phase is extent-aware (the authored box's half-diagonal, never a fixed origin
## radius), and a closed door blocks by its pivot radius or its authored leaf
## AABB so a wide doorway is not mistaken for an opening.

const HearingData = preload("res://src/ai/hearing_data.gd")
## World geometry layer the level loader builds (`level_loader._add_collider`).
const WORLD_MASK := 1
## Authored acoustic transparency (DefaultEngine.ini, verified live):
## SemiSolidWall/SemiSolidWallDynamic ignore BOTH Visibility and AOE
## ("sound/sight/AOE can travel through it", :728-729) and BlockAllExceptAOE
## drops the AOE response (:701) — a segment crosses those with no portal.
## BlockAllExceptVision ignores ONLY Visibility (:725) while keeping the AOE
## response, so sight passes it (SurfaceResolver VISIBILITY_TRANSPARENT_PROFILES)
## but hearing still blocks. Every other/unstamped profile blocks (fail-closed).
const ACOUSTIC_TRANSPARENT_PROFILES: Array[String] = [
	"SemiSolidWall",
	"SemiSolidWallDynamic",
	"BlockAllExceptAOE",
]
## A closed door counts as blocking when its origin is this close to the crossing
## (cheap first gate; the authored leaf extent below widens it for wide doors).
const DOOR_GATE_RADIUS_M := 1.6
## A door whose pivot is farther than DOOR_GATE_RADIUS_M still blocks when the
## crossing lies inside this margin of its authored world AABB.
const DOOR_EXTENT_MARGIN_M := 0.1
## Ray continuation past an open portal: advance just past the hit by this much
## so the same portal/collider is not re-hit, and stop after this many crossings
## (bounded: the loop can never spin or self-hit).
const PORTAL_ADVANCE_M := 0.05
const MAX_PORTAL_PASSES := 8
## Transparent-geometry skip bound: a segment that keeps hitting
## acoustically transparent bodies re-casts from just past each hit; this
## caps those skips so coplanar transparent bodies cannot spin the loop.
const MAX_TRANSPARENT_STEPS := 16
## STILL_UNVERIFIED: shipped `UTATAISettings.DistanceMultiplierWhenPropagatingThroughClosedPortal`
## @+0x134 (`TAT.hpp:8148`) scales distance through a closed portal. Value +
## formula (per-hop vs once, dist×k vs range×k) unrecovered (see file header /
## HearingLaw2). Sentinel 0.0 = unknown: scaled_distance_m() then degrades to
## the binary model exactly (closed crossing blocks), so nothing silently
## changes until the value is sourced. Set from the CDO/INI hunt, never guessed.
const CLOSED_PORTAL_DISTANCE_MULTIPLIER_STILL_UNVERIFIED := 0.0

static var _portals: Array = []
static var _portals_loaded: bool = false
static var _blocks: int = 0
static var _passes: int = 0
static var _fail_open: int = 0
static var _portal_passes: int = 0
static var _door_blocks: int = 0
## STILL_UNVERIFIED seam counter: closed-door crossings (the exact events the
## shipped +0x134 multiplier scales once sourced). Equal to _door_blocks while
## the binary model stands; kept separate so the scaled model counts hits, not blocks.
static var _closed_portal_crossings: int = 0
## #348: how many segments exhausted MAX_PORTAL_PASSES before the verdict.
## Counted on exhaustion regardless of the final verdict so the bound is
## measurable; the verdict itself still comes from inspecting the remainder.
static var _pass_exhaustions: int = 0
## Round-4 (option 1): per-segment exhaustion latch. Re-armed at each new
## segment start (`path()` entry, first statement); set when the segment
## counts its exhaustion. Each segment therefore counts its own exhaustion
## once while the cumulative `_pass_exhaustions` total is preserved across
## segments without `reset_stats()`.
static var _seg_exhaustion_counted: bool = false
static var _enabled: bool = true
## 06-54: warn once per fail-open reason (disabled / no_space / degenerate).
static var _fail_open_warned: Dictionary = {}


## 06-54: fail-open stays clear=true (STILL_UNVERIFIED) but warns once per reason.
## Port-only: once-per-reason fail-open warning (binary model); shipped
## propagation is UTATNoisePropagationSubsystem (TAT.hpp:11282)
static func _warn_fail_open_once(reason: String) -> void:
	if _fail_open_warned.has(reason):
		return
	_fail_open_warned[reason] = true
	push_warning("[hearing_occlusion] fail-open verdict '%s': segment test could not run, stimulus passes unoccluded (06-54 STILL_UNVERIFIED; counted in stats fail_open)" % reason)


## #348: every admitted crossing charges the pass budget. The exhaustion event
## is recorded exactly once per segment — when the budget reaches MAX_PORTAL_PASSES —
## regardless of which exit path the segment then takes (wall block, door
## block, short-tail return, or clear remainder). The `== 0` guard keeps the
## count exact even if a future path admits past the bound, and the
## per-segment latch (`_seg_exhaustion_counted`, re-armed at each `path()`
## entry) lets every consecutive segment count its own exhaustion once
## without `reset_stats()`.
## Port-only: portal pass-budget charging, once-per-segment latch; no shipped counterpart
static func _charge_pass(passes_used: int) -> void:
	_portal_passes += 1
	if passes_used == MAX_PORTAL_PASSES and (_pass_exhaustions == 0 or not _seg_exhaustion_counted):
		_seg_exhaustion_counted = true
		_pass_exhaustions += 1


## Port-only: resets binary-occlusion counters and warn latches; no shipped counterpart
static func reset_stats() -> void:
	_blocks = 0
	_passes = 0
	_fail_open = 0
	# 06-54: re-arm fail-open warnings with the counters (per-reason latch).
	_fail_open_warned.clear()
	_portal_passes = 0
	_door_blocks = 0
	_closed_portal_crossings = 0
	_pass_exhaustions = 0
	_seg_exhaustion_counted = false


## Port-only: binary-occlusion counter snapshot; no shipped counterpart
static func stats() -> Dictionary:
	return {
		"blocks": _blocks,
		"passes": _passes,
		"portal_passes": _portal_passes,
		"door_blocks": _door_blocks,
		"closed_portal_crossings": _closed_portal_crossings,
		"fail_open": _fail_open,
		"pass_exhaustions": _pass_exhaustions,
		"portals": _portals.size(),
		"enabled": _enabled,
	}


## Diagnostic switch (`--hearing-occlusion=off`), same shape as the other
## documented diagnostics. Off = hear through everything (pre-W8 behaviour).
## Port-only: --hearing-occlusion diagnostic switch; no shipped counterpart
static func set_enabled(on: bool) -> void:
	_enabled = on


## Port-only: diagnostic switch accessor for set_enabled; no shipped counterpart
static func enabled() -> bool:
	return _enabled


## Steam: BP_TATAcousticPortal_C /Game/Audio/Audio_BPs/BP_TATAcousticPortal
## (extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json)
static func _ensure_portals() -> void:
	if _portals_loaded:
		return
	_portals_loaded = true
	_portals = HearingData.acoustic_portals()


## Steam: BP_TATAcousticPortal_C /Game/Audio/Audio_BPs/BP_TATAcousticPortal
## (extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json)
static func portal_count() -> int:
	_ensure_portals()
	return _portals.size()


## Result of one segment test. `clear` is what callers act on.
## {"clear": bool, "crossed": bool, "blocked_at": Vector3,
##  "through_portal": bool, "door": String, "closed_doors": int}
##
## A crossing inside an open acoustic portal does not clear the whole segment by
## itself: the ray continues from just past the portal toward `to` (bounded by
## MAX_PORTAL_PASSES) so a wall behind the doorway still blocks. `through_portal`
## stays true once any open portal has been crossed, even when a wall behind it
## blocks. Disabled/no-space/degenerate segments keep the fail-open contract.
## Port-only: binary segment test (portal/door/transparent); shipped model is
## UTATNoisePropagationSubsystem + UseForNoiseStimPropagation (TAT.hpp:11282/8518)
static func path(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
) -> Dictionary:
	# Round-4 (option 1): re-arm the per-segment exhaustion latch at each new
	# segment start so the segment counts its own exhaustion once; the
	# cumulative `_pass_exhaustions` total is preserved across segments.
	_seg_exhaustion_counted = false
	if not _enabled:
		_passes += 1
		_warn_fail_open_once("disabled")
		return {
			"clear": true,
			"crossed": false,
			"blocked_at": Vector3.ZERO,
			"through_portal": false,
			"door": "disabled",
		}
	if space == null:
		_fail_open += 1
		_warn_fail_open_once("no_space")
		return {
			"clear": true,
			"crossed": false,
			"blocked_at": Vector3.ZERO,
			"through_portal": false,
			"door": "no_space",
		}
	if from.distance_squared_to(to) < 0.0001:
		_fail_open += 1
		_warn_fail_open_once("degenerate")
		return {
			"clear": true,
			"crossed": false,
			"blocked_at": Vector3.ZERO,
			"through_portal": false,
			"door": "degenerate",
		}
	var through_portal: bool = false
	var crossed: bool = false
	var closed_doors: int = 0
	var cursor: Vector3 = from
	var last_rid := RID()
	var passes_used: int = 0
	var transparent_steps: int = 0
	# #348: at most MAX_PORTAL_PASSES admitted crossings. Every admitted
	# crossing — main-ray or gap-interval — charges the budget, so paired
	# portal walls inside one advance cannot double-book a single pass.
	# Every exit inspects the evidence first: no `clear=true` without a ray
	# covering the unverified remainder.
	while passes_used < MAX_PORTAL_PASSES:
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			cursor,
			to,
			WORLD_MASK,
			exclude,
		)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			_passes += 1
			return {
				"clear": true,
				"crossed": crossed,
				"blocked_at": Vector3.ZERO,
				"through_portal": through_portal,
				"door": "",
			}
		var at: Vector3 = hit.get("position", cursor) as Vector3
		crossed = true
		if _hit_is_acoustically_transparent(hit):
			# Shipped acoustically transparent geometry (SemiSolidWall,
			# BlockAllExceptAOE): sound travels through, no portal needed.
			# A short remainder is swept directly (the verified tail path,
			# which itself skips transparent hits); otherwise step just
			# past the hit along the segment and re-cast. The step bound
			# below keeps coplanar transparent bodies from spinning the
			# loop, and `cursor` never advances past `to`.
			var t_dir: Vector3 = to - at
			if t_dir.length_squared() <= 0.000001:
				_passes += 1
				return {
					"clear": true,
					"crossed": true,
					"blocked_at": Vector3.ZERO,
					"through_portal": through_portal,
					"door": "",
				}
			var t_fwd: Vector3 = t_dir.normalized()
			if t_dir.length() <= PORTAL_ADVANCE_M:
				return _inspect_tail(
					space,
					at,
					to,
					t_fwd,
					through_portal,
					last_rid,
					exclude,
					passes_used,
				)
			cursor = at + t_fwd * PORTAL_ADVANCE_M
			transparent_steps += 1
			if transparent_steps > MAX_TRANSPARENT_STEPS:
				_blocks += 1
				return {
					"clear": false,
					"crossed": true,
					"blocked_at": at,
					"through_portal": through_portal,
					"door": "",
				}
			continue
		if not point_in_portal(at):
			_blocks += 1
			return {
				"clear": false,
				"crossed": true,
				"blocked_at": at,
				"through_portal": through_portal,
				"door": "",
			}
		var door: String = closed_door_at(at)
		if door != "":
			closed_doors += 1
			_closed_portal_crossings += 1
			_door_blocks += 1
			_blocks += 1
			return {
				"clear": false,
				"crossed": true,
				"blocked_at": at,
				"through_portal": true,
				"door": door,
				"closed_doors": closed_doors,
			}
		through_portal = true
		passes_used += 1
		_charge_pass(passes_used)
		last_rid = _collider_rid(hit)
		var dir: Vector3 = to - at
		if dir.length_squared() <= 0.000001:
			# The crossing is at the source itself: nothing remains to check.
			_passes += 1
			return {
				"clear": true,
				"crossed": true,
				"blocked_at": Vector3.ZERO,
				"through_portal": true,
				"door": "",
			}
		var forward: Vector3 = dir.normalized()
		# #348: never advance `cursor` beyond `to`. When the remaining
		# distance is at most the advance, sweep the short tail directly
		# (excluding the wall just crossed, which the tail starts inside
		# of): a further open-portal collider inside the tail is admitted
		# against the remaining budget, an ordinary wall still blocks, and
		# the interval endpoint is `to` itself — never past the source.
		if dir.length() <= PORTAL_ADVANCE_M:
			return _inspect_tail(
				space,
				at,
				to,
				forward,
				through_portal,
				last_rid,
				exclude,
				passes_used,
			)
		# #348: the jump must not skip geometry inside the advance interval.
		# Sweep the whole interval from the crossing with the crossed wall
		# excluded: a non-portal hit blocks; each further portal crossing is
		# door-checked, charged against the same budget, and the sweep
		# continues from it until the full interval is verified.
		var gap_end: Vector3 = at + forward * PORTAL_ADVANCE_M
		var gap_cursor: Vector3 = at
		var gap_rid: RID = last_rid
		var budget_spent: bool = false
		while gap_cursor.distance_to(gap_end) > 0.000001:
			var gap_exclude: Array[RID] = []
			gap_exclude.append_array(exclude)
			if gap_rid.is_valid():
				gap_exclude.append(gap_rid)
			# #348: never let the 1 mm self-hit offset push the cast start
			# past `gap_end` (a crossing <1 mm before the end would run
			# the query backward and admit a wall past `to`). Shrink the
			# offset to half the remaining length so the query stays
			# forward and non-degenerate.
			var gap_remain: float = (gap_end - gap_cursor).dot(forward)
			if gap_remain <= 0.000001:
				break
			var gap_off: float = minf(0.001, gap_remain * 0.5)
			var gap_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				gap_cursor + forward * gap_off,
				gap_end,
				WORLD_MASK,
				gap_exclude,
			)
			var gap_hit: Dictionary = space.intersect_ray(gap_q)
			if gap_hit.is_empty():
				break
			var gap_at: Vector3 = gap_hit.get("position", gap_end) as Vector3
			if _hit_is_acoustically_transparent(gap_hit):
				# Same shipped rule as the main ray: transparent
				# geometry does not occlude; the advance sweep already
				# verified the interval up to this hit, so resume from
				# it without charging the portal pass budget.
				gap_cursor = gap_at
				gap_rid = _collider_rid(gap_hit)
				last_rid = gap_rid
				continue
			if not point_in_portal(gap_at):
				_blocks += 1
				return {
					"clear": false,
					"crossed": true,
					"blocked_at": gap_at,
					"through_portal": through_portal,
					"door": "",
				}
			if passes_used >= MAX_PORTAL_PASSES:
				budget_spent = true
				break
			var gap_door: String = closed_door_at(gap_at)
			if gap_door != "":
				closed_doors += 1
				_closed_portal_crossings += 1
				_door_blocks += 1
				_blocks += 1
				return {
					"clear": false,
					"crossed": true,
					"blocked_at": gap_at,
					"through_portal": true,
					"door": gap_door,
					"closed_doors": closed_doors,
				}
			through_portal = true
			passes_used += 1
			_charge_pass(passes_used)
			gap_cursor = gap_at
			gap_rid = _collider_rid(gap_hit)
			last_rid = gap_rid
		if budget_spent:
			return _inspect_tail(space, gap_cursor, to, forward, through_portal, gap_rid, exclude)
		cursor = gap_end
	# #348: the pass budget is exhausted. Inspect the remaining segment
	# instead of failing open: a wall in the remainder blocks (a further
	# portal crossing can no longer be classified, so the tail fails
	# closed); only a fully ray-verified clear remainder stays clear. The
	# exhaustion event was already recorded once by `_charge_pass` when the
	# 8th crossing was admitted, so no exit adds it again.
	var tail_dir: Vector3 = to - cursor
	var tail_fwd: Vector3 = tail_dir.normalized() if tail_dir.length_squared() > 0.000001 else Vector3.ZERO
	return _inspect_tail(space, cursor, to, tail_fwd, through_portal, last_rid, exclude)


## #348 tail inspection shared by the short-tail (< PORTAL_ADVANCE_M remains)
## and pass-exhaustion exits. The remainder is swept directly — never past
## `to` — so no wall between the last crossing and `to`, and no wall just
## past `to`'s side of a short tail, is skipped. The wall just crossed
## (`ignore`) is excluded: the tail starts inside it. An ordinary wall in the
## remainder blocks. An open-portal collider inside the tail is admitted
## against the remaining budget (`passes_used` < MAX charges one pass and the
## sweep continues from it, door-checked like the gap sweep); with no budget
## left a further portal crossing cannot be classified, so the bounded sweep
## fails closed. Only a fully ray-verified empty remainder stays clear.
## Geometry strictly beyond `to` is never queried, so a wall past the source
## cannot flip the verdict.
## Port-only: remainder sweep for path() (decomposition helper); no shipped counterpart
static func _inspect_tail(
	space: PhysicsDirectSpaceState3D,
	origin: Vector3,
	to: Vector3,
	forward: Vector3,
	through: bool,
	ignore: RID,
	exclude: Array[RID],
	passes_used: int = MAX_PORTAL_PASSES,
) -> Dictionary:
	if origin.distance_squared_to(to) <= 0.000001:
		_passes += 1
		return {
			"clear": true,
			"crossed": true,
			"blocked_at": Vector3.ZERO,
			"through_portal": through,
			"door": "",
		}
	var fwd: Vector3 = forward
	if fwd.length_squared() <= 0.000001:
		fwd = (to - origin).normalized()
	var tail_cursor: Vector3 = origin
	var tail_rid: RID = ignore
	var tail_passes: int = passes_used
	var closed_doors: int = 0
	while tail_cursor.distance_squared_to(to) > 0.000001:
		var tail_exclude: Array[RID] = []
		tail_exclude.append_array(exclude)
		if tail_rid.is_valid():
			tail_exclude.append(tail_rid)
		# #348: never start the cast past `to` on a sub-mm tail: shrink the
		# 1 mm self-hit offset to half the remaining length so the query
		# stays forward and non-degenerate.
		var tail_remain: float = (to - tail_cursor).dot(fwd)
		if tail_remain <= 0.000001:
			break
		var tail_off: float = minf(0.001, tail_remain * 0.5)
		var tail_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			tail_cursor + fwd * tail_off,
			to,
			WORLD_MASK,
			tail_exclude,
		)
		var tail_hit: Dictionary = space.intersect_ray(tail_q)
		if tail_hit.is_empty():
			break
		var tail_at: Vector3 = tail_hit.get("position", to) as Vector3
		if _hit_is_acoustically_transparent(tail_hit):
			# Same shipped rule: transparent geometry does not occlude;
			# resume the remainder sweep past it.
			tail_cursor = tail_at
			tail_rid = _collider_rid(tail_hit)
			continue
		if not point_in_portal(tail_at):
			_blocks += 1
			return {
				"clear": false,
				"crossed": true,
				"blocked_at": tail_at,
				"through_portal": through,
				"door": "",
			}
		if tail_passes >= MAX_PORTAL_PASSES:
			_blocks += 1
			return {
				"clear": false,
				"crossed": true,
				"blocked_at": tail_at,
				"through_portal": through,
				"door": "",
			}
		var tail_door: String = closed_door_at(tail_at)
		if tail_door != "":
			closed_doors += 1
			_closed_portal_crossings += 1
			_door_blocks += 1
			_blocks += 1
			return {
				"clear": false,
				"crossed": true,
				"blocked_at": tail_at,
				"through_portal": through,
				"door": tail_door,
				"closed_doors": closed_doors,
			}
		tail_passes += 1
		_charge_pass(tail_passes)
		through = true
		tail_cursor = tail_at
		tail_rid = _collider_rid(tail_hit)
	_passes += 1
	return {
		"clear": true,
		"crossed": true,
		"blocked_at": Vector3.ZERO,
		"through_portal": through,
		"door": "",
	}


## Authored acoustic transparency of a segment hit. True when the hit
## collider's UE collision profile lets shipped sound travel through it:
## SemiSolidWall/Dynamic and BlockAllExceptAOE ignore the AOE channel
## (DefaultEngine.ini:728-729, :701), the same channel the shipped acoustic
## occlusion gates on (the occlusion check traces the AOE trace type, see
## the RE-I-05 note at the file header). A transparent hit is treated like
## open air: the ray continues from just past it with no portal needed, no
## door check, and no pass-budget charge (it is not a portal crossing).
##
## The profile is read from the hit's CollisionShape3D `ue_profile` meta,
## stamped by the level loader from the generated `collision_profile` field
## (same stamp SurfaceResolver.profile_for_hit reads for sight). A hit with
## no stamped profile is opaque (fail-closed: the pre-fix behaviour).
## Port-only: ue_profile pass-through read (SemiSolidWall/BlockAllExceptAOE);
## shipped profiles are authored collision data
static func _hit_is_acoustically_transparent(hit: Dictionary) -> bool:
	var collider_v: Variant = hit.get("collider")
	if not (collider_v is Node):
		return false
	var collider: Node = collider_v as Node
	if not is_instance_valid(collider):
		return false
	var profile: String = ""
	var co: CollisionObject3D = collider as CollisionObject3D
	if co != null:
		var idx: int = int(hit.get("shape", -1))
		if idx >= 0:
			var owner_id: int = co.shape_find_owner(idx)
			if owner_id >= 0:
				var owner_obj: Object = co.shape_owner_get_owner(owner_id)
				if owner_obj != null and owner_obj.has_meta("ue_profile"):
					profile = str(owner_obj.get_meta("ue_profile", ""))
	if profile == "" and collider.has_meta("ue_profile"):
		profile = str(collider.get_meta("ue_profile", ""))
	return ACOUSTIC_TRANSPARENT_PROFILES.has(profile)


## RID of the wall just crossed, so interval/tail casts starting inside it can
## exclude it and only see genuinely new geometry.
## Port-only: RID extraction to exclude the just-crossed wall; no shipped counterpart
static func _collider_rid(hit: Dictionary) -> RID:
	var c: Object = hit.get("collider") as Object
	if c is CollisionObject3D:
		return (c as CollisionObject3D).get_rid()
	return RID()


## STILL_UNVERIFIED multiplier for a closed-portal crossing (`TAT.hpp:8148`
## +0x134). 0.0 = unrecovered (see constant). Exposed so consumers can probe
## the seam; the binary verdict below is authoritative until sourced.
## Steam: UTATAISettings::DistanceMultiplierWhenPropagatingThroughClosedPortal
## (TAT.hpp:8148)
static func closed_portal_distance_multiplier() -> float:
	return CLOSED_PORTAL_DISTANCE_MULTIPLIER_STILL_UNVERIFIED


## Effective (scaled) distance a listener hears a stimulus at, once the
## closed-portal multiplier is sourced. Until then: a path that crosses a
## closed door is unheard (binary model, +INF), an open/unblocked path keeps
## its geometric length. `closed_doors` is the field path() already records
## for closed-door crossings; door crossings are summed into the length via
## the multiplier when it becomes known (per-hop vs once STILL_UNVERIFIED).
## Steam: UTATAISettings::DistanceMultiplierWhenPropagatingThroughClosedPortal
## (TAT.hpp:8148)
static func scaled_distance_m(path_result: Dictionary, geometric_m: float) -> float:
	if bool(path_result.get("clear", true)):
		return geometric_m
	if int(path_result.get("closed_doors", 0)) > 0:
		var mult: float = closed_portal_distance_multiplier()
		if mult > 0.0:
			return geometric_m * mult
		return INF
	return INF


## Convenience boolean for listeners that only need the verdict.
## Port-only: boolean convenience wrapper over path(); no shipped counterpart
static func clear(
	space: PhysicsDirectSpaceState3D,
	from: Vector3,
	to: Vector3,
	exclude: Array[RID] = [],
) -> bool:
	return bool(path(space, from, to, exclude).get("clear", true))


## True when `point` lies inside any authored portal box (100 cm cube x the
## authored per-instance scale).
## Steam: BP_TATAcousticPortal_C /Game/Audio/Audio_BPs/BP_TATAcousticPortal
## (extracted/json/Audio/Audio_BPs/BP_TATAcousticPortal.json)
static func point_in_portal(point: Vector3) -> bool:
	_ensure_portals()
	for row_v: Variant in _portals:
		if not (row_v is Dictionary):
			continue
		if _point_in_row(row_v as Dictionary, point):
			return true
	return false


## Port-only: broad-phase + basis box test for one portal row;
## shipped portal is a BP_TATAcousticPortal actor
static func _point_in_row(row: Dictionary, point: Vector3) -> bool:
	var pos_v: Variant = row.get("pos", null)
	var basis_v: Variant = row.get("basis", null)
	if not (pos_v is Array) or (pos_v as Array).size() < 3:
		return false
	var origin := Vector3(float(pos_v[0]), float(pos_v[1]), float(pos_v[2]))
	var scale_v: Variant = row.get("scale", [1.0, 1.0, 1.0])
	var ext := Vector3(0.5, 0.5, 0.5)  # authored box extent 100 cm cube
	if scale_v is Array and (scale_v as Array).size() >= 3:
		ext *= Vector3(
			absf(float((scale_v as Array)[0])),
			absf(float((scale_v as Array)[1])),
			absf(float((scale_v as Array)[2])),
		)
	# Broad phase: one distance against the authored half-diagonal sphere. The
	# authored box is contained in that sphere, so an interior point can never be
	# rejected (the pre-fix fixed 3.0 m origin test dropped points inside the
	# large authored doorways, up to an ~8.47 m half-diagonal). The 9-component
	# basis parse stays after this cheap reject.
	if origin.distance_squared_to(point) > ext.length_squared():
		return false
	var b: Basis = Basis.IDENTITY
	if basis_v is Array and (basis_v as Array).size() >= 9:
		var a: Array = basis_v as Array
		# parse_tables flattens the basis row-major [r0x,r0y,r0z, r1x,r1y,r1z, r2x,r2y,r2z];
		# Godot's Basis(v0, v1, v2) takes column vectors, so transpose after
		# construction (matching level_loader.gd:8008-8012).
		b = Basis(
			Vector3(float(a[0]), float(a[1]), float(a[2])),
			Vector3(float(a[3]), float(a[4]), float(a[5])),
			Vector3(float(a[6]), float(a[7]), float(a[8])),
		).transposed()
	var local: Vector3 = b.transposed() * (point - origin)
	return absf(local.x) <= ext.x and absf(local.y) <= ext.y and absf(local.z) <= ext.z


## Conservative world AABB of a swinging door's authored leaf meshes. The real
## door builds one MeshInstance3D per authored GLB leaf under its pivot
## (`swinging_door._build_leaf`), so the union of the current global mesh AABBs
## is the authored doorway extent in the door's closed pose. Returns a zero-size
## AABB when no leaf mesh can be measured (then only the pivot gate applies).
## Port-only: leaf-AABB union for the door extent gate; no shipped counterpart
static func _door_world_aabb(door: Node3D) -> AABB:
	var out := AABB()
	var found: bool = false
	var stack: Array[Node] = [door]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		for child: Node in node.get_children():
			stack.append(child)
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.get_aabb()
		out = box if not found else out.merge(box)
		found = true
	return out if found else AABB()


## True when a swinging door's leaf has actually cleared its collision-disable
## angle (rather than merely having `is_open` toggled at swing start).
## Synthetic test doors without `_leaf_disabled` fall back to `is_open`.
## Port-only: leaf-collision open test for swinging doors;
## shipped door state is a BP/actor flow, not this reader
static func _door_is_acoustically_open(door: Node3D) -> bool:
	var leaf_disabled_v: Variant = door.get("_leaf_disabled")
	if leaf_disabled_v is bool:
		if not (leaf_disabled_v as bool):
			return false
		if door.has_method("should_disable_leaf") and door.has_method("open_angle_deg"):
			if not bool(door.call("should_disable_leaf", float(door.call("open_angle_deg")))):
				return false
		var bodies_v: Variant = door.get("_leaf_bodies")
		if bodies_v is Array and not (bodies_v as Array).is_empty():
			for b_var: Variant in bodies_v as Array:
				if (b_var is CollisionObject3D
						and is_instance_valid(b_var)
						and (b_var as CollisionObject3D).collision_layer != 0):
					return false
		return true
	var open_v: Variant = door.get("is_open")
	return open_v is bool and (open_v as bool)


## Name of a closed swinging door at `point`, or "" when the doorway is open (or
## the door class is not loaded). `swinging_doors` is the runtime group name the
## loader and audio layer already publish (AGENTS rule 7).
##
## The door gate is the pivot radius OR the authored leaf extent: a wide doorway
## can put the crossing >1.6 m from the hinge while still inside the shut leaf,
## so the fixed radius alone treated it as open.
## Port-only: swinging_doors group scan with pivot-radius-or-AABB gate; no shipped counterpart
static func closed_door_at(point: Vector3) -> String:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return ""
	for node: Node in tree.get_nodes_in_group("swinging_doors"):
		var door: Node3D = node as Node3D
		if door == null or not is_instance_valid(door):
			continue
		if _door_is_acoustically_open(door):
			continue
		if door.global_position.distance_to(point) > DOOR_GATE_RADIUS_M:
			var extent: AABB = _door_world_aabb(door)
			if extent.size == Vector3.ZERO:
				continue
			if not extent.grow(DOOR_EXTENT_MARGIN_M).has_point(point):
				continue
		return str(door.name)
	return ""


## World point a listener hears from: the source origin plus the port's chest
## height, so the segment runs listener-eye to source-body.
## Port-only: listener chest-height point (+1.5 m) for the segment test; no shipped counterpart
static func listener_eye(body: Node3D) -> Vector3:
	if body == null:
		return Vector3.ZERO
	return body.global_position + Vector3.UP * 1.5


## Port-only: source point (+1.0 m) for the segment test; no shipped counterpart
static func source_point(origin: Vector3) -> Vector3:
	return origin + Vector3.UP * 1.0
