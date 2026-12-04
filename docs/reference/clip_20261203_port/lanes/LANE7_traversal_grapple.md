# LANE 7 — traversal blockers + grappling feedback (guildhall-stairs-ceiling, grappling-hook)

Extends OPEN P1 #254 with root causes. Does NOT re-derive #254; does NOT touch
the map-table item (#254-3, `contract_table_ui.gd` — Lane 2's file, stopped at the boundary, reported below).

Branch: `feat/playtest-1203-parity-sweep`. No Godot runs in this lane (harness constraint);
all geometry claims are data-level (python over tracked producers + gitignored generated data,
read-only) and all code claims are file:line verified on HEAD. Probes were extended for the
integrator to run under the single-GPU lock.

## F1 — zipwire mid-air release stranding (user: "caught in the air, has to hold LMB and crank in")

### Root cause (extends #254 notes on #235/#247)
The release path only acted while a crank was running. Any release in the
**hang-without-crank** state did nothing, and the physics hang branch then zeroes
velocity every tick — a stable frozen-mid-air state whose only exit is pressing LMB again.
That is exactly the reported symptom (re-press resumes the crank, so the user reads it as
"has to hold LMB and manually crank in").

Evidence:
- `game/src/player/thief_character.gd:1245-1255` — `_unhandled_input` release branch
  (pre-fix: nested `if _is_cranking:`, so hang + not-cranking fell through silently).
- `game/src/player/thief_character.gd:1703-1705` — hang branch: `if not _is_cranking:
  velocity = Vector3.ZERO` every tick while attached.
- Entries into hang-without-crank, all verified in code:
  - `game/src/player/thief_character.gd:2186-2194` — `_tick_wire_crank` stagger/modal/tool
    gate calls `_end_wire_crank(is_wire_hanging)` with keep=true while LMB is still held;
    after the stagger/modal ends the player is attached with no crank and a later release
    was swallowed.
  - `game/src/player/thief_character.gd:2285-2300` — `_end_wire_crank(keep_hang)` keeps
    the hang by design for the pressed-but-blocked case.
  - Grace-press race: arrival grace (`_wire_arrival_grace`, `thief_character.gd:1633`
    decay) + mantle/crest timing can attach without starting a crank.
- Frames: stranding NOT-OBSERVED in port frames (route never hangs long enough on camera);
  user report is the 2026-12-01 playthrough behind #254.

### Fix (in this lane)
- `thief_character.gd:1245-1255` — any `primary_action` release while `is_wire_hanging`
  calls `_detach_wire_hang()` (fall, gravity next tick); the `_end_wire_crank(false)` path
  now only handles crank-without-hang. The keep-hang comment at `:2297-2300` was corrected
  to describe the stagger/modal keep (not release).
- `game/tests/probe_zip_release.gd` — added F1 case: hang + NOT cranking + real release
  event asserts detached, suppression cleared, and falling/grounded after one physics tick.
  Existing case (hang + cranking release) unchanged and still asserted.
- Behaviour delta is exactly the freeze case; travel release (winch vault / tap-fire guard
  `GRAPPLE_MIN_HOLD_SEC`, `thief_character.gd:1719-1741`) is untouched.

## F2 — grappling-hook failure with no indication ("hook breaking")

### Root cause
`_try_spider_grapple()` returned `false` silently on every rejection, and the sole caller
`_tick_wire_crank`-adjacent `_tick_wire_launch` (`thief_character.gd:1474-1486`) ignores the
return: the 0.2 s hold just cancels and the player sees nothing. Rejection paths, all
verified:
- `thief_character.gd:3324-3342` — cooldown-active, no-camera, no-charges, invalid-target
  (`no_hit/too_close/floor/below/blocking_volume` from `validate_zipwire_target`,
  `thief_character.gd:3277-3308`). Pre-fix: zero HUD/audio/probe-visible output on any of them.
- The reticle hint row (`get_active_reticle_state`, `thief_character.gd:1527-1576`) shows
  LAUNCH enabled/disabled but never flashes on the failed attempt itself.
- Frames: hook FUNCTIONAL in port frames — `PCKF11` chain + `CRANK [LMB]` ring 02:01,
  `PCKF22` cable anchor 04:31; breakage NOT-OBSERVED on camera, so the defect is the
  missing failure leg, not the fire leg. Steam KF12-16 confirms the zipwire launcher IS the
  grappling tool (same tool, crank handle, CRANK ring) — identity kept, no second tool added.

### Fix (in this lane)
- `thief_character.gd:493-498` — `_zipwire_deny_ttl` / `_zipwire_deny_reason` +
  `ZIPWIRE_DENY_FLASH_SEC` (0.6 s, lockpick jam-flash order).
- `thief_character.gd:3317-3322` — `_flag_zipwire_deny(reason)`: arms the TTL, records the
  reason (probe/debug only, no text surfaced — no authored string exists), plays the
  AUTHORed invalid-action cue `AudioManager.play_ui("error")` → `Play_UI_Invalid` /
  `UI_Invalid_V1_01.wav` (`game/src/core/audio_manager.gd:244` pin, `:2089-2090` alias;
  same family as the pickpocket-failure cue). Call is null/method-guarded like every other
  AudioManager call in this file.
- Deny flagged on the three gameplay rejections: cooldown / no-charges / invalid-target
  (`thief_character.gd:3328,3333,3337`). `can_act()`/no-camera early-outs stay silent
  (modal/stagger, not an aim failure).
- TTL decays in `_physics_process` (`thief_character.gd:1634-1636`); reason clears at zero.
- Reticle contract: `deny_flash` (0..1) + `deny_reason` added to `get_active_reticle_state`
  (`thief_character.gd:1573-1574`); HUD draws a red X over the zipwire ring while hot
  (`game/src/ui/hud.gd:554` field, `:584-591` draw, `:3928` reader). Abstract shape only.
- `probe_zip_release.gd` F2 case: cooldown-forced failure asserts `ok == false`,
  TTL armed, reason `"cooldown"`, reticle keys carry both, and both clear after ~0.77 s of
  physics ticks.

## F3 — Guildhall-stairs invisible ceiling

### Method (code + collision data, not pixels — route is exterior-only, no staircase in any keyframe)
Python sweep over `game/data/generated/mesh_collision.json` (schema `tat2.mesh_collision/1`,
producer `tools/parse_collision.py`) crossed with placements in
`game/data/generated/levels/Buildings/Guildhall/Building_Guildhall_POI.tatlevel.json`
(9899 instances, 490 paths), using the loader's own conventions
(`_dict_to_transform`, `game/src/core/level_loader.gd:8625-8695`: pos in metres, record basis
columns `(b0,b3,b6)/(b1,b4,b7)/(b2,b5,b8)`, scale as `scaled_local`) and the collision
encoding (`game/src/core/collision/authored_collision.gd`: box `half_extent` holds the FULL
extent, `P(v) = (x, z, y) * 0.01`, convex FTransform bake; verified against re-a1 §0/B1
comments in-file).

### Exonerations (evidence-backed)
1. **No stair flight in the Guildhall POI is coalesced.** Census over all 13 placed
   stair paths (167 instances): every path resolves per-element. The >16-convex cap never
   fires (max is the 5-element entrance assembly); the instance-cost cap never fires
   (max `(els-1)*n` is 27). The `stair` exemption
   (`authored_collision.gd:429`) holds, but is not even load-bearing here. #254 note
   hypothesis 2 (coalesced AABB) is DEAD for this map.
2. **No QueryOnly/NoCollision mishandling.** Producer emits `collision_enabled` only for
   non-default packages (posters); every suspect resolves `BlockAll`/`WorldStatic` from
   authored `body_setups[].default_instance_fields` — the port's physics treatment is the
   authored one. The 32 `TATBlockingVolume` instances are edge/railing guards beside flights
   (e.g. `BlockingVolume_11/12` at the (40.81, 25.96, -12.31) flight exit), never full-width
   overhead solids.
3. **GuildhallEntrance assembly verifies clean.**
   `SM_Stairs_Civic_GuildhallEntrance` at `(15.79, 26.51, -13.9)`, 5 convex elements:
   raw UE points give a 44° wedge toe (`atan(158.34/164.11)`, el0 face
   `(-1219.09, 0.01)→(-1054.98, 158.35)` cm), flat 1.58 m deck, 1.58 m end face —
   comfortably under the authored `FLOOR_MAX_ANGLE_DEG = 60.0`
   (`thief_character.gd:78,1030`). Surrounding landing slab (`SM_FloorConcreteB_4x2`,
   13 cm box, top ≈ deck top 28.09) sits UNDER the deck, not over it. Arch beams clear at
   y 34+; piers/posts flank a 3.6 m centre channel aligned with the doorway opening
   (x 8.7..11.3). Step-up/slide/headroom code paths (`_try_step_up`,
   `thief_character.gd:2390+`) check out on this profile.
4. **Centerline drill of the y≈35.5 interior 3x1m flights is clear** (0.34 m capsule
   corridor, tread..tread+1.82): no foreign solid on the walk line. Earlier AABB-band hits
   were all edge grazes (flanking walls/rails/adjacent flights).

### Named marginal spots (recorded, NOT fixed — all authored-visible geometry; a port-side
### "fix" would break UE parity, and the render-side check needs a GPU lane)
- `SM_Civic_Doorway_Frame` el2 centre fin (x 9.63..10.31, y 29.0..36.3) over the entrance
  threshold (28.53): 0.47 m clearance in the middle 26% of the doorway; sides clear.
  Centered approach silently refuses the final 0.44 m step (rise 0.44 ≤ `STEP_UP_MAX_M`
  0.45 leaves 1 cm of margin). Collision refs: mesh record els 0/1/2 in `mesh_collision.json`
  (`center [-203.1, 25.99, 415.5]`, `he [34.2, 52.0, 364.7]`), instance
  `(12.0, 28.5, -15.0)` identity in `Building_Guildhall_POI.tatlevel.json`.
- `SM_Civic_TrimWallWideB_Ext_6x1` across the top exit of flight `SM_Stairs_Civic_3x1m`
  at `(-6.5, 26.43, -70.15)` (y 26.25..28.23 vs top tread 27.51 → 0.72 m headroom).
- `SM_Civic_Ceiling_2/4` slab edges crossing the y≈35.5 3x1m flights' headroom band at
  plan edges (centre corridor clear — see drill above).
- `SM_TableWallUpperA` over flight `(30.4, 35.47, -21.8)` (table box y 35.52..36.48 on
  treads 35.47..36.55).

### Gate added (in this lane, unrunnable here — for the integrator)
- `game/tests/probe_collision_ceiling.gd` now also: resolves EVERY stair path placed in the
  Guildhall POI at its real placement count (parsed from the tatlevel JSON) and fails on any
  `reduced=true` (the #254 hypothesis as a permanent gate); asserts the entrance mesh keeps
  exactly its 5 authored convex elements. Data-only, headless-safe, mirrors the existing
  `AC.resolve` usage.

## Map-table item (#254-3) — Lane 2, stopped
`contract_table_ui.gd` per-map grow/shrink branch is Lane 2's file (map-table anim is
explicitly Lane 2's scope). Not inspected, not touched. Hand to Lane 2 with the #254
acceptance (both maps animate identically) unchanged.

## Files changed (this lane, no commit)
- `game/src/player/thief_character.gd` — release-detach fix; deny TTL/reason/flag/decay/
  reticle keys; 11 stale `RMB`→`LMB` comment corrections in the wire path (post-#247
  binding); keep-hang comment corrected. No numeric tuning touched (45 cm step, 60° gate,
  6 s crank, 0.2 s launch hold all unchanged).
- `game/src/ui/hud.gd` — `ReticleDraw.deny_flash` + red-X draw + reader (additive only).
- `game/tests/probe_zip_release.gd` — F1 (hang-without-crank release) + F2 (deny
  arm/carry/decay) cases appended; existing assertions untouched.
- `game/tests/probe_collision_ceiling.gd` — Guildhall stair census gate + entrance
  element-stability assertion; existing industrial-mesh assertions untouched.
- This file.

## Regen needed?
No. No producer (`tools/parse_*.py`) or generated-data change; no level transform touched
(`level_loader.gd` unedited per constraints). All collision claims read the existing
`mesh_collision.json` + tatlevel JSON as-is.

## Open questions
1. Which exact staircase the playtest climbed (route video needed to pick between the
   entrance deck, the (-6.5, -70.15) 3x1m top exit, and the y≈35.5 interior flights). The
   geometry verdict differs per flight (clean / 0.72 m trim / ceiling-slab edges), so a
   route-anchored re-sweep is the right follow-up.
2. Render-side check of the doorway centre fin, TrimWallWideB band, and ceiling-slab edges
   (do the visible meshes show openings where AggGeom is solid?). Needs a GPU lane; UE
   uses the same AggGeom, so a render/collision mismatch would still need a PORT_DECISION,
   not a silent physics change.
3. Godot verification deferred: `probe_zip_release.gd` (F1/F2), `probe_collision_ceiling.gd`
   (census), `test_w1a_zipwire_crank.gd` (regression), `make check-fast` at merged HEAD —
   for the integrator under the single-GPU lock.
