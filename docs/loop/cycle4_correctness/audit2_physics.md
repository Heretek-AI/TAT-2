# B3 — physics/traversal audit (cycle4 audit2)

HEAD `4acab3c2`. Read-only static audit (3 leaves: capsule/controller, climb/mantle/vault,
collision/physmat+layers). No Godot runs, no producer re-runs — **runtime not verified**.
Both-sides cites are `godot file:line` vs UE dump/producer/proof_census `file:line` or
explicitly ABSENT with search terms. Dirty tree pre-existing and untouched.

## Summary

| ID | Sev | Finding |
|---|---|---|
| B3-01 | P0 | Gravity 9.8 m/s² vs authored −1500 cm/s² (≈15.0 m/s²); jump apex ~154 cm vs ~101 cm |
| B3-02 | P1 | Chameleon (and all thieves) use Spider capsule/eyes; Base authoritative for non-Spider |
| B3-03 | P1 | Sprint 5.4 = assumed 360+90+90 sum; forward-gating unproven, strafe/back sprint unverified |
| B3-04 | P1 | Speed/jump/gravity/capsule literals hardcoded, not bound to `character_movement.json` (drift) |
| B3-05 | P1 | Coyote + jump-buffer 0.10 s invented (PORT_DECISION), buffer armed effectively always airborne |
| B3-06 | P1 | Large-carry sprint cap (×0.6) still drains stamina — keys on `is_sprinting` only |
| B3-07 | P2 | Jump-hold / crouch-jump settings unconsumed; no variable-height jump |
| B3-08 | P2 | Steer 14.0 / air-control application invented (air-control value 0.5 proven) |
| B3-09 | P2 | Floor snap 0.30 m / step-up 0.45 m invented/unverified-from-dump |
| B3-10 | P2 | Multiplier clamp bounds (0–4, 0.05–1.0) invented; ward values themselves proven |
| B3-11 | — | PROVEN legs: walk 3.6, crouch 1.8, jump-velocity value 5.5, radius 0.32, crouched hh 1.0 m, Spider hh/eyes (Spider only), floor angle 60 |
| B3-12 | P1 | ST13 wall-climb override emitted but dead — `_wall_climb_speeds()` zero callers; climb runs on scramble path/duration |
| B3-13 | P1 | Scramble preconditions emitted (`min_ceiling_clearance` 225 cm, velocity windows, start boost, pitch −30°) all ignored |
| B3-14 | P1 | Wall-climb jump impulse + climbable/corner angle fields dropped by producer; consumer invents `\|ny\|>0.35`, press-dot, single 0.65 m ray; no corner traversal |
| B3-15 | P1 | Mantle: emitted limits (4.0 m/25°/crouch-allow/ledge 2.5 m) unread — hardcoded copies; full trace geometry invented; ledge-grab 2.5–4.0 m auto-mantles |
| B3-16 | P2 | Latch flags emitted, never read (`scramble_enabled`, `wall_climb_enabled`, auto-mantle-during-scramble, width check); climb accel emitted vs hardcoded 12.0 |
| B3-17 | P1 | Zipwire: authored `CT_WireLength` (10–16 m by rank) absent both sides; range/pull/charges hardcoded (20 m/23, 4 charges), `player_tools.json` never loaded |
| B3-18 | P1 | Zipwire anchor acceptance invented (camera ray, blocking reject, min 3.0 m, floor/below rejects); Travel/Stun enum replaced by inert `apply_stagger` seam; cable r 0.022 vs authored 5.0 cm |
| B3-19 | P2 | Zipwire motion shaping invented (winch 0.35 s, +1.4 UP bias, vault Y 6.5 uncited, 0.6 standoff, 0.25 grace) |
| B3-20 | — | Vault as authored mechanism ABSENT (census: Climb/ClimbDown/Crouch/Dodge/Jump/Lean/Mantle only) — naming collision only |
| B3-21 | — | Rope ABSENT both sides — correctly nothing invented (wire = Hotwire/Zipwire) |
| B3-22 | P1 | ClimbDown placed-point system authored (`GA_ClimbDown`, `BP_ClimbDownPoint_*` x8 manor ladders/pipe) — producer absent, consumer invents crouch descent −2.0 m/s |
| B3-23 | P1 | QueryOnly layer 32 dead consumer-side: sight/hearing/light see through authored HidingSpot bushes (blocks Visibility, ignores Pawn in UE) |
| B3-24 | P1 | Entire collision-profile/channel matrix collapsed to layer 1: `BlockAllExceptVision`/`SemiSolidWall` block sight in port; `BlockAllExceptAOE` (163) blocks hearing; WorldStatic/Dynamic erased |
| B3-25 | P2 | Three implicit all-bits ray sites (`audio_manager`, `hud` ping, `weather_visuals`) inconsistent with explicit-mask occlusion elsewhere |
| B3-26 | P1 | Mesh→physmat→SurfaceType join ABSENT both sides: 506 physmat records emitted, zero consumer reads; resolver is name-token substrings + silent Stone ×1.5 fallback (DA row values exact) |
| B3-27 | P2 | Bark (SurfaceType21) unrepresented; Grass/GroundWet SurfaceType sharing makes join ambiguous even if built |
| B3-28 | P2 | Pawn compromises: civilian excluded from player/slip masks (slip branch unreachable), walk-through civilians, no downed mask vs `CapsuleChannelsToIgnoreWhenDown` |
| B3-29 | P2 | Blocking volumes (layer 1) occlude sight/hearing/light — UE `InvisibleWall` = Visibility Ignore; only traversal probes filter the group |
| B3-30 | P2 | Interactable Area layers inconsistent: deliberate 0/0 vs engine-default 1/1 (assignment ABSENT) vs UE QueryOnly profiles (Pawn Ignore) |
| B3-31 | P2 | No `[layer_names]` in `project.godot`; all layer names code-inferred; tracked `.tscn` contain zero collision nodes |

Counts: 1×P0, 13×P1 (B3-02…06, 12…15, 17, 18, 22…24, 26 — see table), rest P2/info. Verified-correct legs are listed per section — do not regress.

---

## 1. Character controller / capsule (B3-01…11)

### Spider vs Base authority (settled)
- Base authoritative CDO: `_capsuleParams{32, 91, 50}`, `BaseEyeHeight 79.625`, `CrouchedEyeHeight 38.625`
  (`extracted/json/Character/Player/BP_Player_Base.json:1827-1830,1936,1938,1963-1964`).
- Spider overrides **only** `CapsuleHalfHeight=89.0` + eyes `77.875/38.875`
  (`BP_Player_Thief_Spider.json:146-147,234-235,256`); radius 32 / crouched-half 50 inherited;
  `CharMoveComp` export `{}` — no speed/jump overrides.
- Chameleon overrides **nothing** capsule/eye/CharMove (grep `CapsuleHalfHeight|BaseEyeHeight|MaxWalkSpeed|JumpZVelocity` = 0;
  `CollisionCylinder {}`, `CharMoveComp {}`) → inherits Base 91/79.625.
- Producer encodes Spider-preference (`tools/parse_gameplay.py:76-97`, emitted
  `game/data/generated/gameplay/character_movement.json:10-18`).
- Godot uses Spider values unconditionally (`game/src/player/thief_character.gd:58` const,
  `_build_body:1512-1520` has no thief branch).
- Live proof absent: `docs/reference/oracle_fixtures/oracle_live_dump.jsonl:6-7` — both
  `ABP_Player_Base_C` and `ABP_Player_Thief_Spider_C` `UNRESIDENT`, `reads: []`.
  CXX gives offsets only (`tools/ue4ss/output/CXXHeaderDump/Engine.hpp:13070-13071,13117-13148`;
  `TAT.hpp:11420` CapsuleHalfHeight is `UTATPickpocketableComponent`, not player).
  Searches ABSENT: `clip_20261203_steam_full/clean/` = KF*.jpg only;
  `tools/re/offline_dump/` grep `BP_Player_Base|CapsuleComponent|MaxWalkSpeed|JumpZVelocity` →
  only `dump2/live_actors.py:441,526,599` class-chain + `laneA/batch_export.sh:20` (no values).

### B3-01 [P0] Gravity 9.8 vs authored ≈15.0 m/s²
- Godot: `thief_character.gd:298 gravity=9.8`, applied `:2459,2475,2695`.
- Generated/producer claim "UE default 980 (no override)": `character_movement.json:9,223`,
  `tools/parse_gameplay.py:171,225`.
- UE: `extracted/raw/TAT/Config/DefaultEngine.ini:654` (section `:603 [/Script/Engine.PhysicsSettings]`)
  `DefaultGravityZ=-1500.000000`; `GravityScale` absent from 28-key CharMoveComp dump (`BP_Player_Base.json[133]`).
- With proven `JumpZVelocity 550`: UE apex ≈100.8 cm vs Godot ≈154 cm.
- Caveat: native OSE `PhysFalling` override unsearched (Ghidra-blocked, `relabel_wave_plan.md:258`) — but INI vs producer claim directly contradict.

### B3-02 [P1] Chameleon capsule/eyes use Spider
- Godot: `CAPSULE_HALF_HEIGHT_M=0.89` (`:58`), `STAND_HEAD_HEIGHT=1.66875` (`:50`), `BODY_HEIGHT_STANDING=1.78` (`:65`) for every thief.
- UE Chameleon inherits Base hh 91 (182 cm), eye 91+79.625=170.625 cm. Godot Chameleon 4 cm shorter, eye 3.75 cm lower. Spider legs proven (B3-11).

### B3-03 [P1] Sprint 5.4 m/s — semantics unverified
- Godot `sprint_speed=5.4` (`thief_character.gd:295`), applied any direction (`:2603,2630-2634`).
- UE fields proven: `SprintSpeedIncrementBase/Forward=90.0` (`BP_Player_Base.json:10686-10687`; CXX `OSECore.hpp:3076-3077`).
- Producer **assumes sum** 360+90+90 (`parse_gameplay.py:101-103,169`; `character_movement.json:5-7`);
  `runtime_oracle_plan.md:214` row 17 repeats assumption. No oracle row, no bytecode/live read proves sum vs forward-only.
  If Forward-only, Godot strafe/back sprint over-speeds.

### B3-04 [P1] Authored literals not bound to generated JSON (drift)
- `_load_traversal_tuning` (`thief_character.gd:955-957`) loads `character_movement.json` but only
  wall-climb/scramble consumers read it (`:973,982,1062,1093`); nothing assigns
  `walk_speed/sprint_speed/crouch_speed/jump_velocity/gravity` (`:294-298`) or capsule consts (`:50-66`) from JSON.
  Values match today except gravity (B3-01); producer edits silently don't propagate.

### B3-05 [P1] Coyote + jump-buffer 0.10 s invented
- `COYOTE_SEC/JUMP_BUFFER_SEC=0.10` (`thief_character.gd:642-643`), comment `:639-641` admits invented M2.
- ABSENT: grep `Coyote|JumpBuffer` in `BP_Player_Base.json` = 0; CharMoveComp[133] has neither field.
- Census: `proof_census.md:138` whole-file REPAIR; coyote leg RELABEL (`port_decision_reclassification.md`,
  `bug_census.md` BC-111; STILL_UNVERIFIED/Ghidra-blocked `relabel_wave_plan.md:137,258`).
- Aggravator: buffer arms on `velocity.y != 0.0` (`:2690`) — effectively always while airborne.

### B3-06 [P1] Large-carry sprint cap still drains stamina
- Proven: GE walk ×0.6 (`extracted/json/Gameplay/Tools/LargeCarryLoot/GE_CarryingLargeCarryLoot.json:74`, attr `:55`, `Status.SprintingDisabled` `:212`), climb ×0.3 (`..._Climbing.json:57`); Godot `loot_inventory.gd:58-59,247-248`; cap-before-multiply 3.6×0.6=2.16 (`thief_character.gd:2925-2934`).
- Drain at `:2640-2658` keys on `is_sprinting` only → capped (SprintingDisabled) sprint still burns stamina. BC-32 FIX (`census_triage.md:189`, `bug_census.md:76`).

### B3-07 [P2] Jump-hold / crouch-jump unconsumed
- UE native `_jumpSettings[]` (Initial/Hold, MaxHoldTime) + `_crouchJumpSettings` (`OSECore.hpp:543-550,3057,351-356`) ABSENT from CharMoveComp[133] dump.
- Godot jump is instant `velocity.y=jump_velocity` (`:2697,2702`), no hold/crouch gate (`:2683-2705`) — variable-height jump unmodelled.

### B3-08 [P2] Steer rate 14.0 invented application (value proven)
- `AIR_CONTROL=0.5` proven (`BP_Player_Base.json:10834`; `character_movement.json:20`; `thief_character.gd:79`) but used as `steer=14.0 / 14.0*AIR_CONTROL` lerp (`:2706,2716-2717`).
- `MaxAcceleration|GroundFriction` grep in Base dump = 0 (CXX offsets only, `Engine.hpp:13129,13135`). Ground/air feel is port-tuning.

### B3-09 [P2] Floor snap / step-up invented
- `FLOOR_SNAP_LENGTH=0.3` (`thief_character.gd:85`, comment admits stair-fix invention); `STEP_UP_MAX_M=0.45` (`:89`, comment `:86-88` claims engine default).
- `MaxStepHeight` ABSENT in dump (CXX field `Engine.hpp:13118` only). Plausible UE-default, not dump-proven.

### B3-10 [P2] Multiplier clamp bounds invented
- Ward slow proven: `BP_WardZone_Slow.json:248 Value 6.0` (Duration), `:254 Value 0.25` (Magnitude); `ward_zone.gd:67,150`; `thief_character.gd:2901`.
- Invented: `clampf(...,0.0,4.0)` at `thief_character.gd:2902` and `:2930-2934`; loot clamp `0.05-1.0` (`loot_inventory.gd:233,241`).

### B3-11 PROVEN legs (no action)
- Walk 3.6 (`MaxWalkSpeed 360` `BP_Player_Base.json:10831`; `character_movement.json:3`; `thief_character.gd:294`; `parse_gameplay.py:99,165`; oracle `ORA-P16` `oracle_claims.jsonl:237` UNRUN).
- Crouch speed 1.8 (`MaxWalkSpeedCrouched 180` `:10832`; gen `:4`; thief `:296`).
- Jump velocity **value** 5.5 (`JumpZVelocity 550` `:10828`; gen `:8`; thief `:297`) — arc invalid per B3-01.
- Radius 0.32 (`:1828,1964`; gen `:10`; thief `:59,:1517`). Crouched hh 50→1.0 m (`:1830,10835`; gen `:13-14`; thief `:66,:1702`).
- Spider hh/eyes for Spider only (`BP_Player_Thief_Spider.json:147,234-235,256`; gen `:11,15-18`; thief `:50-51,58,65`).
- Floor angle 60 (`:10829`; gen `:19`; thief `:84,:1522`).
- Proof census `proof_census.md:138` — LIVE grade, REPAIR verdict, TRI BC-32/33/42 FIX + BC-70/71 RE-GAP + BC-75 FIX; no proven speed/capsule value carries a census REVERT leg.
- Minor: fallback visual mesh `height=1.65` (`thief_character.gd:1548`) ≠ capsule 1.78 (visual-only, GLB-fail path).

---

## 2. Climb / mantle / vault / zipwire / rope (B3-12…22)

### B3-12 [P1] ST13 wall-climb override is a dead datum
- Producer emits `surface_wall_climb[SurfaceType13]={1.25,1.25,1.25,0.1}` (`tools/parse_gameplay.py:301-343`, anchored `329-336`).
- Consumer reads it only in `_wall_climb_speeds()` (`thief_character.gd:1094`) — **zero callers** (grep `game/`: def `1092` + comment `3738` only; fn admits "never drives velocity" `1090-91`).
- Live velocity from `surface_scramble_by_name` via `_scramble_settings()` (`1070` → `_tick_wall_climb:3752-54`).
- Authored 0.1 s dash window never applied as dash; detach on scramble *duration* (120 s Ivy) instead. ST13 emits ✓, consumer reads ✗ (dead code).
- Gate itself OK (P2 caveat): producer `build_wall_climb_gate:271-343` (physmat map inverted `232-268`; pinned ST12/13/24 → Lattice/Ivy/ClimbablePipe); consumer `_wall_climb_allowed_norms:981-992` + `_wall_climb_surface_allowed:1037-1046`, enforced `_tick_wall_climb:3735`. Caveat: no shipped code sets `surface_type/ue_surface` metas (`surface_resolver.gd:209` keys; setters grep = 0 in `game/src`) — shipped-mesh evidence is mesh/material **name tokens** (`surface_resolver.gd:139,153,167`) with silent Stone fallback (`:102,442`). Authored physmat on untokened mesh fails closed. (Level-census check not run.)

### B3-13 [P1] Scramble preconditions emitted, ignored
- Producer (`parse_gameplay.py:398-464`): `min_start_speed_m_s`, `min_stop_speed_m_s`, `min_ceiling_clearance_m` (225 cm authored), `start_boost_height_m`, `expiration_delay_s`, `max_camera_pitch_deg` (−30°), `jump_physics_m_s`.
- Consumer `_scramble_settings:1061-1083` reads only speed/duration/max_angle; tick uses only speed+duration (`:3752-55`). No ceiling precondition, no velocity window, no start boost, no pitch clamp.

### B3-14 [P1] Wall-climb jump/angle/corner fields dropped, replaced by invented gates
- Authored (extracted `BP_Player_Base` CharMoveComp, verified): base `JumpPhysics.Impulse=(500,0,200)cm`, `bAllowHorizontalCornerTraversal=true`; ST13 override `MinClimbableWallAngle=45/Max=135`, `DeflectionWallAngleDegrees=25`, `MinAngleCornerTraversal=70`, corner flags false, camera-turn scalars.
- Producer emits jump impulse (`parse_gameplay.py:492-496`) but reads only speed/dash from overrides (`315-322`). Consumer never reads any jump/angle field (grep `game/src` `wall_climb_jump_*` = 0); jump press is attach trigger (`thief_character.gd:3727`).
- Consumer invents `|ny|>0.35` (`3724`), press-dot `>0.3` (`3727`), single 0.65 m ray at 1.1 m (`3714-15`) — no corner traversal (detach on ray miss).

### B3-15 [P1] Mantle limits unread; trace geometry invented; ledge-grab collapsed
- Producer emits `mantle_max_height_m=4.0`, `mantle_max_angle_deg=25.0`, `allow_mantle_from_crouch`, `ledge_climb_height_max_m=2.5` (`parse_gameplay.py:190-194,479-489`).
- Consumer reads **none** (grep `game/src` = 0); hardcoded `MANTLE_MAX_HEIGHT_M/ANGLE` (`thief_character.gd:191-192`, values equal today), always allows crouch-mantle (`3647-48`).
- Trace constants invented: probes `[0.3,0.5,1.1,1.7]×0.85 m` (`3507-09`), wall-dist ≤ radius+0.25 (`3535`), ledge probe radius×0.5 (`3543`), top ray `+4.25→0.45` (`3544-49`), band `0.45..4.0` (`3561`), jump-required ≤0.45+0.05 (`3567`), graze 0.35 (`3620`), crest grace 0.12 s (`258`).
- 2.5 m ledge-grab limit never read — ledges 2.5–4.0 m auto-mantle directly. Documented W5A/W6M engineering, corroborated unproven by `proof_census.md:233,303,393` (PORT/INFERRED).
- `_mantleAnimations` Move_Run/Jog/Walk sets also dropped by producer; consumer selects by height band only (`3630-41`).

### B3-16 [P2] Latch flags emitted, never read (latent)
- `scramble_enabled`, `wall_climb_enabled`, `try_auto_mantle_during_scramble=true`, `check_if_wall_wide_enough_to_climb=false` (`parse_gameplay.py:483-496`) — 0 consumer hits. Behaviorally coincident today (width-check false = UE also skips); any data flip silently no-ops.
- Same class: `wall_climb_accel_m_s2` emitted (`198-200`), consumer hardcoded `WALL_CLIMB_ACCEL=12.0` (`254,3779`).

### B3-17 [P1] Zipwire range: authored `CT_WireLength` absent both sides
- Producer emits `zipwire{range_m,pull_speed,arrival,cooldown,charges,crank_*}` (`parse_gameplay.py:947-955` from `DA_StandardToolSettings/BP_Hotwire_Tool/CT_Tool_Wire/CT_WireCrank/GA_Hotwire_Crank`, `832-853`).
- Consumer never loads `player_tools.json` (grep: comment only, `thief_character.gd:431,669`); hardcoded `WIRE_RANGE=20/WIRE_PULL_SPEED=23` (`160-161`), `GRAPPLE_MAX_CHARGES=4` (`190`) — values equal, contract broken. Cooldown/crank *are* data-driven (`4453`; `3033-38,3127-32`, rank-0 PORT_DECISION `171`).
- `CT_WireLength.WireLength` (1000→1600 cm by rank, extracted) emitted by **no** producer (grep `tools/parse_*.py` = 0) and read by no consumer — authored reach 10–16 m, port traces 20 m.

### B3-18 [P1] Zipwire anchor acceptance invented; Travel/Stun inert
- `validate_zipwire_target:4357-4401` invents: camera ray (`4366`), blocking-volume reject (`4378`), min-range 3.0 m (`4387`, const `:433` uncited), floor reject `normal.y>0.7 ∧ y<feet+2.0` (`4389`), below reject `y<feet−0.5` (`4391`).
- Authored (`GA_Hotwire_Child_Launch.AnchorClass=BP_Hotwire_Anchor`, `EHotwireTargetType{Travel,Stun,None}`) supports free-point anchors but no such constants in any dumped CDO; UE classification is graph/native, not in dumps.
- Consumer stun split is guard-group-only behind `has_method("apply_stagger")` (`4465-75`, admitted inert `4460-64`). Cable width off: port cylinder r=0.022 (`3261`) vs authored `BP_Hotwire_Cable.CableWidth=5.0`cm.

### B3-19 [P2] Zipwire motion shaping invented
- Winch ramp `GRAPPLE_WINCH_TIME=0.35` (`thief_character.gd:435,2566`), `+UP*1.4` pull bias (`2586`), arrival velocity factors (`2580`), `GRAPPLE_VAULT_Y=6.5` (`432,2581` — no citation anywhere), hang standoff 0.6 (`443,3043`), arrival grace 0.25 (`439`). Authored travel profile beyond DA speed scalar not in dumps.

### B3-20 Vault — ABSENT as authored mechanism (informational)
- Authored traversal census (`extracted/.../Gameplay/Traversal/`): `Climb, ClimbDown, Crouch, Dodge, Jump, Lean, Mantle` — no Vault; `AN_*Vault*` anim search = 0 files.
- Consumer "vault" is only a clip-role name for crouch-mantle `AN_CrouchMantle_100` (`3648`, band `:250`) plus B3-19 arrival hop. Nothing to port; naming collision only.

### B3-21 Rope — ABSENT both sides (informational)
- Searches: extracted `*Rope*` = `SM_RopeCoilA/B` props + `S_ToolAbility_Rope_Stagger` icon only; `parse_*.py` rope traversal = 0; `game/src` rope = "property" false positives; `game/data/expansion` = 0.
- Wire-traversal mechanic is Hotwire/Zipwire (B3-17…19). Correctly nothing invented.

### B3-22 [P1, scope-adjacent] ClimbDown placed-point system absent
- Authored: `Gameplay/Traversal/ClimbDown/{GA_ClimbDown, BP_ClimbDownPoint_Base/ManorLadder_x8/PipeDoubleTurnLadder}`.
- Producer: absent (grep `parse_*.py` ClimbDown = 0). Consumer: no ClimbDownPoint handling; invented crouch-on-wall descent −2.0 m/s (`thief_character.gd:1682-86,3769`, `_try_climb_down:4938-44`). Ladder/pipe descend points have no authored consumer path.

---

## 3. Collision layers/masks + physics materials (B3-23…31)

### Authoritative UE baseline
- `extracted/raw/TAT/Config/DefaultEngine.ini`: `+PhysicalSurfaces` `:626-650`, `+Profiles` `:676-733`
  (30+ profiles incl. `HidingSpot`, `BlockAllExceptVision`, `SemiSolidWall`, `BlockAllExceptAOE`,
  `PlayerPawn`, `InteractOnly`, `PickUpIgnorePawn`, `OverlapsOnlyPlayerPawn`, `Projectile`),
  `+DefaultChannelResponses` `:734-745` (`ECC_GameTraceChannel1..12` = Projectile/Interact/
  OnlyPlayerPawn/AOE/PermeatingProjectile/Melee/Ping/FluidTrace/Pawn_Spirit_DEPRECATED/
  ProjectionPawn/Wanderer_DEPRECATED/ToolWorldActor, plus engine builtins).
- `extracted/raw/TAT/Config/DefaultGame.ini:289-293` `CapsuleChannelsToIgnoreWhenDown`,
  `:297-302` `AllowedCollisionProfilesForOpenableDoorsAndWindows`, `:627` `NoiseStimTraceChannel=ECC_GameTraceChannel4` (=AOE).
- Generated census peek (producer not re-run): `mesh_collision.json` 1992 meshes — BlockAll 1383,
  BlockAllDynamic 279, BlockAllExceptAOE 163, SemiSolidWall 37, NoCollision 30,
  BlockAllExceptVision 12, BlockAllExceptVisionDynamic 9, HidingSpot 4, others 3;
  object types WorldStatic 1635 / WorldDynamic 290 / Projectile-channel 1.
- Port: `game/project.godot` has **no `[layer_names]`** (only `[physics]` `:38-41`: 60 ticks, Jolt).
  Tracked `.tscn` (3 non-addon) contain **zero** collision nodes; `set_collision_layer_value` /
  `set_collision_mask_value` = **zero** hits in `game/src`.

### Layer matrix — every assignment in `game/src`

| Godot layer | Intended object | Assignments `file:line` | UE counterpart |
|---|---|---|---|
| 0 — none | Passive interact areas/sensors/projectile bodies | `loot_container.gd:114-117` (0/0, monitoring off), `world_pickup.gd:71-74`, `street_car.gd:67-70`, `ladder_truck.gd:110-113`, `safe_room_dressing.gd:150-153`; despawn zeroing `loot_inventory.gd:463-470` | `InteractOnly`/`Trigger`/`PickUpIgnorePawn` — B3-30 |
| 0, mask 2 | Player-only triggers | `security_beam.gd:131-134`, `pressure_plate.gd:104-107`, `ward_zone.gd:235-236` (+`:515`) | `OverlapsOnlyPlayerPawn` |
| 0, mask 1 | World-hit projectiles | `smoke_projectile.gd:33-34`, `slithersap_projectile.gd:45-46` | `Projectile` profile (port simulates rigid body vs WorldStatic only) |
| 0, mask 1\|4\|8 | Thrown bottle (world+guard+civilian, not player) | `thrown_bottle.gd:27-30` | — |
| 0, mask 1\|2\|4\|8 | Turret projectile sensor (manual ray) | `turret_projectile.gd:128-130`, ray `:94` | `Projectile` |
| 0, mask 1\|2\|4 | Slip puddle sensor | `slip_puddle.gd:91-94` | — (B3-28 civilian exclusion) |
| 1 (value 1) | **All static world** | `level_loader.gd:6143` else-branch, `:9065-9066` blocking volumes mask 0, `:10663` Guildhall slab, `:11199` landscape; `mission_controller.gd:2150-2151` Den window blocker, `:4396` safety floor; `vault_door.gd:207-208` (+`:301` deferred 0/1), `swinging_door.gd:549-550` (+`:594/:599` deferred) | **Every** QueryAndPhysics profile collapsed here — B3-24 |
| 1/1 engine default (ABSENT) | Interact Areas never setting layer/mask | `loot_item.gd:61-85`, `clue_item.gd:32-44`, 9× `den_interactables/*.gd:1`, `mission_controller.gd:1947,1964,2000,2020,2060`, `thieves_den_hub.gd:107,148,166,190`; `escape_gate.gd:196-197` mask=2 only, layer ABSENT | B3-30 |
| 2 (value 2) | Player capsule | `thief_character.gd:798` layer, `:799` mask `1\|4\|WARD_BLOCKER_LAYER` | `PlayerPawn` (object=Pawn) |
| 4 (value 4) | Guard capsule | `guard_ai.gd:511-512` layer 4, mask `1\|2` | `Pawn` |
| 8 (8, layer 4) | Civilian capsule | `civilian_npc.gd:184-185` layer 8, mask 1 (comment admits player walks through) | `Pawn` — B3-28 |
| 16 (16, layer 5) | Ward/vine blockers (player-only solid) | `ward_zone.gd:41,222-223,512`, `vine_lock.gd:65,138-139,215,230`; sole consumer player mask (`thief_character.gd:69,799`) | No UE counterpart cited — port-invented bit, deliberate isolation |
| 32 (32, layer 6) | Authored QueryOnly geometry (HidingSpot bushes etc.) | Sole assignment: `level_loader.gd:555` const, `:6143`, gated `:6851,6861` | `HidingSpot`: QueryOnly, **blocks Visibility, ignores Pawn** — B3-23 |
| transient | Carried prop zeroed/restored | `thief_character.gd:4599-4602,4644-4645,4717-4718` | — |

Query masks: `1` at hearing (`hearing_occlusion.gd:42,207,301,403`), light (`light_probe.gd:50,256,291`),
wall/surface (`surface_resolver.gd:451,460,495-499`), nav (`nav_steering.gd:45,218`), ~20 thief queries,
~18 mission queries, `goo_pipe.gd:364`, `loot_container.gd:948`, `personal_quest_spawner.gd:344`, `guard_ai.gd:3427`;
`1|2|4` guard/civilian sight (`guard_ai.gd:2124,2164,2368,3467`, `civilian_npc.gd:663`);
`1|2|4|8` (`alarm_eye.gd:570`, `security_turret.gd:1037`, `turret_projectile.gd:94`);
implicit all-bits at `audio_manager.gd:1312,2031`, `hud.gd:6307-6311`, `weather_visuals.gd:897` (B3-25);
**32 or `|32`: no consumer anywhere** (grep: only `level_loader.gd:555,6143`).

Runtime groups vs layers: `blocking_volume` = group tag only, body layer 1 (`level_loader.gd:9094-9097,9065-9066`;
`mission_controller.gd:2161,2150-2151`) · `swinging_doors` = group (`swinging_door.gd:447`,
`mission_controller.gd:6091,6130`), leaf layer 1/mask 0 (`:549-550`), disabled past 70° (`:594,599`) ·
`loot`/`xray_target` = groups only (`loot_item.gd:63-70`, `world_pickup.gd:66-69`, `clue_item.gd:33-35`),
physics = default-1/1 Area (B3-30) · `prep_skyline` = **no physics** — group+meta only
(`mission_prep_ui.gd:133,1210`), expansion dressing by design · `escape_markers` = data records
(`game_state.gd:110,737-741`), gate Area group `escape_points` mask 2 (`escape_gate.gd:196-197`).

### B3-23 [P1] QueryOnly layer 32 dead consumer-side
- UE `HidingSpot` (4 meshes QueryOnly census) blocks Visibility, ignores Pawn (`DefaultEngine.ini:676-733`).
- Port routes to layer 32 (`level_loader.gd:555,6143,6851,6861`) — movement correct (player mask `1|4|16` excludes 32) — but **no sight/hearing/light/surface mask includes 32** (guard `1|2|4`, hearing `WORLD_MASK=1`, light `OCCLUSION_MASK=1`, wall/surface `1`). Guards/hearing/light see/hear *through* authored hiding bushes. Only implicit all-bits rays (B3-25) hit it.
- `game/tests/probe_stairs_headroom.gd:205-210` rationalises see-through via "Pawn = ECR_Ignore", conflating Pawn with Visibility channel. Stale trail: `level_loader.gd:6285-6290` comment still says QueryOnly "kept on the world layer"; `docs/FIDELITY_GAPS.md:37-38` still `loader_dedicated_queryonly_layer=false` (probe `:202-204` now asserts true).
- Owed: add 32 to Visibility-class masks only (guard/civilian sight, hearing occlusion, light probe), never movement masks.

### B3-24 [P1] Collision-profile/channel matrix discarded
- Producer emits profile/object-type/responses per mesh (`tools/parse_collision.py:520-555`); consumer reads only `collision_enabled` (`authored_collision.gd:515`), defaults absent→PHYSICS (`:463-471`); loader collapses every QueryAndPhysics mesh to layer 1 (`level_loader.gd:6143`).
- Lost (census counts): `BlockAllExceptVision`+`…Dynamic` (21) and `SemiSolidWall` (38) must ignore Visibility — port fences/railings/glass block sight/hearing/light; `BlockAllExceptAOE` (163) must ignore AOE/noise channel (`DefaultGame.ini:627`) — port hearing (`WORLD_MASK=1`) treats them as walls; `BlockAllExceptPermeatingProjectile`, `BlockAllDynamicExceptProjectionPawn`, WorldDynamic-vs-Static (290 vs 1635) likewise erased. `NoCollision` (30) handled correctly (`authored_collision.gd:334-339` → no shapes). Door leaves/vault blocker on layer 1 vs UE openable-door allowed profiles (`DefaultGame.ini:297-302`) fold into this collapse.

### B3-25 [P2] Implicit all-bits ray sites
- `audio_manager.gd:1312,2031`, `hud.gd:6307`, `weather_visuals.gd:897` call `create(from,to)` with no mask (engine default = all bits: includes ward-16, QueryOnly-32, guard/civilian bodies), while every other occlusion query uses explicit mask 1 / `1|2|4`. Footstep audio occlusion can be blocked by bodies/bushes hearing occlusion ignores. UE keeps Visibility vs AOE separate; port has one mask-1 approximation plus these outliers.

### B3-26 [P1] Mesh→physmat→SurfaceType join ABSENT both sides
- UE side exists: `materials.json` `phys_material` on 506 records (`tools/parse_materials.py:718-728`), DA keys are physmat packages (`tools/parse_hearing.py:246-283`).
- Port side ABSENT: zero `phys_material` reads in `game/src`; loader stamps only `ue_mesh` (`level_loader.gd:6152`); resolver falls back to name substrings (`surface_resolver.gd:25-33,138-207`) with order traps it documents (`:122-123` WindowStone→Stone; bare `wire`/`beam`/`glass` claim whole classes), merged-cell first-match wins (`:295-302` over `level_loader.gd:7355-7359`). Unknown names → Stone ×1.5 (`:414-442`) instead of authored neutral.
- DA row **values** exact: `CANONICAL` (`surface_resolver.gd:41-64`) matches all 22 `DA_LoudnessModifiers` rows; multipliers via `tools/parse_hearing.py:246-283` (Carpet 0.0/Stone 1.5/Lattice 1.0/Glass 1.5); consumed `game_data.gd:552` unknown→1.0. `KNOWN_NO_ROW` (`:103-119`) correctly neutralises Roofing/ShallowWater/Slime/ClimbablePipe. Caller: `thief_character.gd:1951` → `:2765-2771` NoiseBus + `play_footstep`.
- `game/tests/test_w7h_surface_hearing.gd` pins synthetic name samples only — no census can fail on a wrong physmat assignment because none is consumed. The *join* is the gap (documented in resolver header `:25-33`).

### B3-27 [P2] Bark unrepresented; SurfaceType sharing
- UE: Bark = SurfaceType21 (`DefaultEngine.ini:646`); Foliage `ImpactMaterialSwitch` → Bark. Port: no Bark in `CANONICAL`/`RULES` (`surface_resolver.gd:41-64,138-207`) — bark-named surface resolves Stone ×1.5, not Foliage 0.0.
- Grass+Foliage share SurfaceType11, GroundWet+Puddle share SurfaceType5 (census of extracted physmat assets; `parse_gameplay.py:259-260`). Loudness impact nil (pairs share 0.0/0.0 and 1.5/1.5) and `layer_for` (`:337-348`) happens to agree — but Grass vs Foliage FS_Layers/audio identity unrecoverable from SurfaceType alone; name tokens currently sole discriminator.

### B3-28 [P2] Pawn-channel compromises
- (a) Civilian layer 8 excluded from player mask and slip-puddle mask `1|2|4` (`slip_puddle.gd:91-92`), yet puddle classifies "civilians group" (`:132-135`): civilian slip branch unreachable via `body_entered`.
- (b) Player walks through civilians by admitted design (`civilian_npc.gd:184-185`; its "(1|4)" comment stale vs actual `1|4|16`).
- (c) No downed-specific mask change in assignment census, vs UE `CapsuleChannelsToIgnoreWhenDown` = Pawn/Spirit9/Interact2/Permeating5/Projectile1 (`DefaultGame.ini:289-293`) — port counterpart ABSENT.

### B3-29 [P2] Blocking volumes block vision/hearing/light
- UE `BlockingVolume`→`InvisibleWall` redirect; `InvisibleWall` sets Visibility=Ignore (`DefaultEngine.ini:676-733`).
- Port volumes are layer-1 solids (`level_loader.gd:9065-9066`, `mission_controller.gd:2150-2151`); only traversal probes filter `blocking_volume` group (`level_loader.gd:9094-9097`; `thief_character.gd:3607,3612`). Guard sight, hearing, light, surface-under (mask 1) don't filter — invisible blockers occlude in port.

### B3-30 [P2] Interactable Area layers inconsistent
- Deliberate 0/0+monitoring-off: `loot_container.gd:114-117`, `world_pickup.gd:71-74`, `street_car.gd:67-70`, `ladder_truck.gd:110-113`.
- Engine-default 1/1 (assignment ABSENT): `loot_item.gd:61-85`, `clue_item.gd:32-44`, 9× `den_interactables/*.gd:1`, `mission_controller.gd:1947,1964,2000,2020,2060`, `thieves_den_hub.gd:107,148,166,190`, `escape_gate.gd` layer (mask-only `:197`).
- UE counterparts are QueryOnly profiles with Pawn=Ignore (`PickUpIgnorePawn`/`InteractOnly`/`OverlapsOnlyPlayerPawn`, `DefaultEngine.ini:676-733`). Runtime impact code-read only (most rays don't enable areas) — latent/hygiene, not proven-live.

### B3-31 [P2] No layer names; physics materials (verified legs + gaps)
- `game/project.godot` no `[layer_names]` — all names code-inferred.
- UE physmat assets (26, census-verified) carry **only** `SurfaceType` + `ImpactMaterialSwitch` — no Friction/Restitution to port. `tools/parse_materials.py:718-728` extracts `PhysMaterial`; `tools/parse_collision.py:258,541` emits per BodySetup. Port consumers: zero `phys_material` reads (B3-26). Only two `PhysicsMaterial` overrides: smoke (`smoke_projectile.gd:39-41` bounce 0.064/friction 1.0, cites dump `:1-6`) and bottle (`thrown_bottle.gd:35-41` bounce 0/friction 100) — both verified-correct. Slithersap: no override (`:45-46` mask only). World/characters: no `physics_material_override` anywhere (grep ABSENT) — true no-source gap, not mismatch.

Verified-correct legs (no finding): NoCollision meshes emit no colliders; QueryOnly movement exclusion;
22/22 DA rows and multipliers exact; beam/plate/escape/ward-slow player-only masks;
smoke/bottle physics-material values; sprint/carry/climb GE values (except B3-06 drain).

## Not verified
Any runtime overlap/ray behaviour, producer re-runs, GPU captures, census counts beyond peeked
`mesh_collision.json`, per-profile UE developer-default responses beyond shipped INI lines,
native OSE `PhysFalling`/sprint-sum/jump-hold bytecode (Ghidra-blocked).
