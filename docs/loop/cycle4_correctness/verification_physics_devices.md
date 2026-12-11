# V5 verification — physics B3-01…31 + C8 device breakables (cycle4)

Verifier V5 (fresh, authored NONE). HEAD `7497e52f` (audit2_physics was written at
`4acab3c2`; every file below re-read at current HEAD — `thief_character.gd`,
`parse_gameplay.py`, `parse_devices.py` are unmodified in the dirty tree, device
files modified only in guards/comments noted). Read-only: extracted-JSON greps,
CXX-header greps, `tat_dump` binary (`tools/re/tat_dump/bin/Debug/net10.0/TatDump`,
SDK 8 cannot build net10.0 — prebuilt binary used, timeout-guarded) for
`BP_BreakableComponent_Base`. No Godot launched, nothing re-run, dirty files preserved.
`audit3_devices.md` was **absent** at run time — C8 spot claims verified directly.

Verdict key: **CONFIRMED** = audit finding reproduces as stated at HEAD;
**REFUTED** = live evidence contradicts it; **UNPROVEN** = neither side provable
(within the audit's own stated strength noted).

## Counts

- B3-01…B3-31: **31 CONFIRMED, 0 REFUTED, 0 UNPROVEN-as-stated** (5 carry caveats
  inside the audit's own framing: B3-01 native caveat, B3-03 sum itself unproven,
  B3-18 cable-width unit nuance, B3-24 census footnote, B3-26/31 asset count = 26
  surfaces + 1 base template).
- C8 spots: producer-None CONFIRMED; turret CONFIRMED (authored effective **10.0**,
  not 15 — see curve); alarm CONFIRMED (effective **10.0**, not 5); PowerSwitch
  CONFIRMED (port comment contradicted; authored flat 5 **and** `_isBreakable=false`);
  Car 5000 CORRECT claim CONFIRMED; Power-wall 50 CORRECT claim CONFIRMED.

---

## B3-01 [P0] Gravity — CONFIRMED

- UE authored: `extracted/raw/TAT/Config/DefaultEngine.ini:603` `[/Script/Engine.PhysicsSettings]`,
  `:654 DefaultGravityZ=-1500.000000` (re-grepped verbatim). CharMoveComp dump
  (`BP_Player_Base.json[133]`, 28 keys enumerated) has **no** `GravityScale` field.
- Producer claim contradicted: `tools/parse_gameplay.py:171 "gravity_m_s2": 9.8`,
  `:225 "gravity": "UE default gravity 980 cm/s^2 (no override in CharMoveComp)"`;
  emitted `game/data/generated/gameplay/character_movement.json` `"gravity_m_s2": 9.8`.
- Port: `game/src/player/thief_character.gd:298 @export var gravity: float = 9.8`,
  applied `:2459,2475,2695 velocity.y -= gravity * delta`.
- Proven jump: `JumpZVelocity = 550.0` (`BP_Player_Base.json[133]`; gen `5.5`;
  port `:297 jump_velocity = 5.5`). Apex math: UE `550²/(2·1500) = 100.8 cm`;
  Godot `5.5²/(2·9.8) = 1.543 m = 154.3 cm` (×1.53). Exactly as audited.
- Caveat preserved: a native OSE `PhysFalling` override replacing the INI value was
  not searched (no r2/native claim needed for the INI-vs-producer contradiction,
  which is direct). The *contradiction* is CONFIRMED; the absence of a native
  override remains UNPROVEN — as the audit itself states.

## B3-02 [P1] Chameleon uses Spider capsule/eyes — CONFIRMED

- Base CDO (`BP_Player_Base.json[2]`): `_capsuleParams = {CapsuleRadius: 32.0,
  CapsuleHalfHeight: 91.0, CrouchedHalfHeight: 50.0}`, `BaseEyeHeight = 79.625`,
  `CrouchedEyeHeight = 38.625`; `CollisionCylinder[3] = {CapsuleHalfHeight: 91.0,
  CapsuleRadius: 32.0}`.
- Spider CDO (`BP_Player_Thief_Spider.json[1]`): `_capsuleParams = {CapsuleHalfHeight:
  89.0}` only, `BaseEyeHeight = 77.875`, `CrouchedEyeHeight = 38.875`;
  `CollisionCylinder[2] = {CapsuleHalfHeight: 89.0}`; `CharMoveComp[19] = {}`.
- Chameleon CDO (`BP_Player_Thief_Chameleon.json[1]`): **no** `_capsuleParams`, no eye
  fields; `CollisionCylinder[2] = {}`, `CharMoveComp[19] = {}` → inherits Base 91 /
  79.625. Producer encodes Spider-preference (`parse_gameplay.py:76-97`).
- Port unconditional Spider: `thief_character.gd:58 CAPSULE_HALF_HEIGHT_M = 0.89`,
  `:50 STAND_HEAD_HEIGHT = 1.66875`, `:65 BODY_HEIGHT_STANDING = 1.78`; `_build_body`
  (`:1512-1520`) has no thief branch. Chameleon port body is 4 cm shorter / eye
  3.75 cm lower than authored Base inheritance, as audited.
- Live-proof absence re-verified: `oracle_live_dump.jsonl:6-7` —
  `ABP_Player_Base_C … "oracle_result": "UNRESIDENT", "reads": []` and Spider likewise.

## B3-03 [P1] Sprint 5.4 semantics — CONFIRMED (as "unverified assumption")

- Fields proven: `SprintSpeedIncrementBase = 90.0`, `SprintSpeedIncrementForward =
  90.0` (`BP_Player_Base.json:10686-10687`; CXX `OSECore.hpp:3076-3077`).
- Producer assumes the sum: `parse_gameplay.py:103 sprint = walk + inc_base +
  inc_fwd`; `:169 sprint_speed_m_s = cm(sprint)` → gen `5.4`. `runtime_oracle_plan.md:214`
  row 17 repeats `540 = 360+90+90 ✅ MATCH` — an assumption restated as a match.
- Port applies 5.4 in any wish direction: `:295 sprint_speed = 5.4`, `:2633-2634`
  (no forward gating; `wish` normalized at `:2603`).
- No bytecode/live read in dumps proves sum vs forward-only. Verdict CONFIRMED in the
  audit's exact sense: the **sum is UNPROVEN**; strafe/back over-speed risk stands.

## B3-04 [P1] Literals not bound to generated JSON — CONFIRMED

`_load_traversal_tuning` (`thief_character.gd:956-957`) only assigns
`_traversal_data`. Grep `_traversal_data.get(` = exactly 4 sites (`:973,982,1062,1093`
— wall-climb gate / scramble / wall-climb-speeds). Nothing assigns
`walk_speed/sprint_speed/crouch_speed/jump_velocity/gravity` (`:294-298`) or capsule
consts (`:50-66`) from JSON. Values match today except gravity (B3-01).

## B3-05 [P1] Coyote + jump-buffer invented — CONFIRMED

`thief_character.gd:639-643`: comment admits "M2 (PORT_DECISION): coyote +
jump-buffer timers. No Coyote/JumpBuffer fields exist in the UE dumps";
`COYOTE_SEC/JUMP_BUFFER_SEC = 0.10`. Grep `Coyote|JumpBuffer` in `BP_Player_Base.json`
= 0; CharMoveComp[133] key list (enumerated above) contains neither. Aggravator
re-confirmed `:2690`: buffer arms when `velocity.y != 0.0` — effectively always airborne.

## B3-06 [P1] Large-carry sprint still drains — CONFIRMED

- UE: `GE_CarryingLargeCarryLoot.json` CDO `MovementMaxSpeedMultiplier` ScalableFloat
  `Value 0.6` + granted tag `Status.SprintingDisabled`;
  `GE_CarryingLargeCarryLoot_Climbing.json` `Value 0.3`.
- Port: `loot_inventory.gd:58-59` (0.6/0.3), clamps `:233,241`;
  `effective_speed` (`thief_character.gd:2925-2934`) caps sprint at walk before ×0.6
  (2.16, comment `:2922-2923`) — speed leg correct. But stamina drain `:2640-2658`
  keys on `is_sprinting` only, so the SprintingDisabled (capped) sprint still burns.
  Exactly as audited.

## B3-07 [P2] Jump-hold / crouch-jump unconsumed — CONFIRMED

CXX `OSECore.hpp:543-548 FOSEJumpSettings {InitialPhysics, HoldPhysics, MaxHoldTime}`,
`:351 FOSECrouchJumpSettings`, `:3057-3058 TArray<FOSEJumpSettings> _jumpSettings;
FOSECrouchJumpSettings _crouchJumpSettings` — offsets only. Neither field appears in
CharMoveComp[133]'s dumped keys. Port jump is instant (`:2697,2702
velocity.y = jump_velocity`, no hold/crouch gate `:2683-2705`). No variable-height jump.

## B3-08 [P2] Steer 14.0 invented application — CONFIRMED

`AirControl = 0.5` (`BP_Player_Base.json[133]`; gen `:20`-equivalent; port `:79`)
proven as a **value**. Port application `:2706 steer = 14.0 if is_on_floor() else
14.0 * AIR_CONTROL`, lerp `:2716-2717` — 14.0 has no dump source. Grep
`MaxAcceleration|GroundFriction` in Base dump = 0 (CXX offsets only).

## B3-09 [P2] Floor snap / step-up invented — CONFIRMED

`thief_character.gd:85 FLOOR_SNAP_LENGTH = 0.3 # stairs snap fix…` (comment admits
invention); `:89 STEP_UP_MAX_M = 0.45` (comment claims engine default). `MaxStepHeight`
ABSENT from dump (CXX `Engine.hpp:13118` offset only). Unverified-from-dump, as audited.

## B3-10 [P2] Multiplier clamp bounds invented — CONFIRMED

Ward values proven: `BP_WardZone_Slow.json` SetByCaller `Duration 6.0 / Magnitude
0.25`; port `ward_zone.gd:67-68,150-151`; `apply_ward_slow` `:2901-2902`. Invented
bounds: `clampf(multiplier, 0.0, 4.0)` (`:2902` and `:2930-2934` in `effective_speed`)
and loot `clampf(m, 0.05, 1.0)` (`loot_inventory.gd:233,241`). No dump source for bounds.

## B3-11 Proven legs — CONFIRMED (no action)

All re-read from `[133]`/CDOs: `MaxWalkSpeed 360` → gen 3.6 → port `:294`;
`MaxWalkSpeedCrouched 180` → 1.8 → `:296`; `JumpZVelocity 550` → 5.5 → `:297`
(arc invalid per B3-01); radius 32 (`:1828`-equivalent `[2]/[3]`) → 0.32 → `:59/:1517`;
`CrouchedHalfHeight 50` → 1.0 m → `:66/:1702`; Spider hh 89 + eyes 77.875/38.875 →
gen `:11,15-18` → port `:50-51,58,65` (Spider only, per B3-02);
`WalkableFloorAngle 60` → gen 60 → port `:84/:1522`. Census row exists
(`proof_census.md:138` thief_character LIVE/REPAIR; oracle `ORA-P16` UNRUN as audited).

---

## B3-12 [P1] ST13 wall-climb override dead — CONFIRMED

Producer emits `surface_wall_climb[SurfaceType13] = {1.25, 1.25, 1.25, 0.1}`
(`parse_gameplay.py:315-336`, anchor `:329-336`; gen verified above). Consumer reads
it only in `_wall_climb_speeds()` (`thief_character.gd:1094`) — grep
`_wall_climb_speeds(` in file = def `:1092` + comment `:3738` only (zero callers; fn
doc `:1090-1091` "never drives velocity"). Live velocity from `_scramble_settings()`
(`:1061` → `_tick_wall_climb:3752-3754`); detach on scramble *duration*
(`:3755-3757`). Caveat re-verified: no shipped code sets `surface_type`/`ue_surface`
metas — grep `game/src` hits only the resolver's key list itself
(`surface_resolver.gd:209`); shipped evidence is name tokens.

## B3-13 [P1] Scramble preconditions ignored — CONFIRMED

Producer (`parse_gameplay.py:430-464`) emits `min_start_speed_m_s -8.0`,
`min_stop_speed_m_s 1.0`, `min_ceiling_clearance_m 2.25` (authored 225 cm, dump
`_surfaceScrambleSettingOverrides` ST12/ST13 `MinCeilingClearance 225.0`),
`start_boost_height_m`, `expiration_delay_s`, `max_camera_pitch_deg -30.0`,
`jump_physics_m_s`. Consumer `_scramble_settings` (`:1061-1083`) reads only
speed/duration/max_angle; `_tick_wall_climb` uses only speed+duration (`:3752-3755`).
No ceiling check, velocity window, boost, or pitch clamp anywhere (grep = those sites only).

## B3-14 [P1] Wall-climb jump/angle/corner dropped — CONFIRMED

Authored (dump `[133]`, re-read): base `_wallClimbSettings.JumpPhysics.Impulse =
(500,0,200)`, `bAllowHorizontalCornerTraversal = true`, `JumpEnabled = true`,
`WallClimbDashSpeed 250 / DashAcceleration 1200 / DashDuration 0.1`; ST13 override
`MinClimbableWallAngle 45 / Max 135`, `DeflectionWallAngleDegrees 25`,
`MinAngleCornerTraversal 70`, corner flags false, `JumpEnabled false`, camera scalars.
Producer emits base jump impulse (`parse_gameplay.py:493-496` → gen `[5.0,0.0,2.0]`)
but override loop reads only speed/dash (`:315-322`). Consumer never reads jump/angle
fields (grep `wall_climb_jump` in `game/src/player` = 0 for generated keys); invented
gates re-confirmed: `|ny| > 0.35` (`:3724`), press-dot `> 0.3` or jump (`:3727`),
single 0.65 m ray at 1.1 m (`:3714-3715`), detach on ray miss (`:3716-3718`). No corner traversal.

## B3-15 [P1] Mantle limits unread; trace invented — CONFIRMED

Producer emits `mantle_max_height_m 4.0`, `mantle_max_angle_deg 25.0`,
`allow_mantle_from_crouch true` (`parse_gameplay.py:190-194`; dump
`_mantleSettings {MaxAngleFacing 25.0, MaxHeight 400.0}`, `_allowMantleFromCrouch true`,
`_ledgeSettings.ClimbHeight.max 250.0` → `ledge_climb_height_max_m 2.5`). Consumer grep
for generated keys in `thief_character.gd` = 0; hardcoded equal copies `:191-192`
(`MANTLE_MAX_HEIGHT_M 4.0 / MANTLE_MAX_ANGLE_DEG 25.0`), crouch always allowed
(`:3647-3648`). Trace constants re-read in `try_auto_mantle` (`:3491-3654`): probes
`[0.3,0.5,1.1,1.7] × 0.85 m` (`:3507-3509`), wall-dist ≤ `CAPSULE_RADIUS_M + 0.25`
(`:3535`), ledge probe `radius × 0.5` (`:3543`), top ray `+4.25 → 0.45` (`:3544-3549`),
band `0.45..4.0` (`:3561`), graze `0.35` (`:3620` via `MANTLE_LEDGE_GRAZE_M`).
Ledge-grab 2.5 m never read — 2.5–4.0 m ledges auto-mantle. `_mantleAnimations`
(Move_Run/Jog/Walk sets in dump) dropped by producer; consumer selects by height band only (`:3630-3641`).

## B3-16 [P2] Latch flags emitted, never read — CONFIRMED

Generated keys `scramble_enabled`, `wall_climb_enabled`,
`try_auto_mantle_during_scramble`, `check_if_wall_wide_enough_to_climb` (producer
`parse_gameplay.py:483-496`; dump values `true/true/true/false`) — zero consumer reads
(grep hits are the port's own `try_auto_mantle()` function name, not JSON keys).
`wall_climb_accel_m_s2` emitted (`:198-200`, 12.0) vs hardcoded `WALL_CLIMB_ACCEL =
12.0` (`:254`, used `:3779`). Behaviorally coincident today, as audited.

## B3-17 [P1] Zipwire range / CT_WireLength absent — CONFIRMED

Producer (`parse_gameplay.py:832-955`) emits `zipwire{range_m, pull_speed_m_s 2300cm,
arrival, cooldown, charges 4, crank_*}` from DA_StandardToolSettings / BP_Hotwire_Tool /
CT_Tool_Wire / CT_WireCrank / GA_Hotwire_Crank — and never loads `CT_WireLength`.
Authored curve (`extracted/json/.../Hotwire/CT_WireLength.json`, re-read):
`WireLength` keys `[{0.0 → 1000.0}, {2.0 → 1600.0}]` = 10–16 m by rank.
Consumer never loads `player_tools.json` (grep: comment/citation only `:431,669`);
hardcoded `WIRE_RANGE 20.0` (`:160`), `WIRE_PULL_SPEED 23.0` (`:161`),
`GRAPPLE_MAX_CHARGES 4` (`:190`) — values equal today, contract broken. Cooldown/crank
*are* data-driven as audited (`:4453 eval_curve CT_Tool_Wire`, `:3034/3128 CT_WireCrank`).

## B3-18 [P1] Zipwire anchor acceptance invented — CONFIRMED (unit nuance)

`validate_zipwire_target` (`:4357-4401`, re-read): camera ray (`:4364-4366`),
blocking-volume reject (`:4378`), min-range 3.0 m (`:4387`, const `:433`),
floor reject `normal.y > 0.7 ∧ y < feet+2.0` (`:4389`), below reject `y < feet−0.5`
(`:4391`). No such constants in dumped CDOs (counted ABSENT in audit; consumer side
re-confirmed verbatim). Stun seam inert: `_apply_wire_stun_on_anchor` (`:4460-4475`)
"inert seam" comment + `has_method("apply_stagger")` guard, guards-group only.
Cable: authored `BP_Hotwire_Cable.CableWidth = 5.0` (cm, re-grepped) vs port cylinder
radius 0.022 (`:3261-3262`, comment "~0.044 m diameter") — i.e. 4.4 cm diameter vs
authored 5.0 cm width. Off by 0.6 cm, not the order-of-magnitude the bare numbers
suggest; audit's "authored 5.0 cm" statement is correct, verdict CONFIRMED with this nuance.

## B3-19 [P2] Zipwire motion shaping invented — CONFIRMED

Re-read `:2555-2590`: winch `clampf(grapple_time / 0.35, 0.3, 1.0)` (`:435,2566`),
`+UP * 1.4` bias (`:2586`), arrival factors `(0.45 + 0.15·winch)` (`:2580`),
`GRAPPLE_VAULT_Y 6.5` (`:432,2581`, no citation in file — grep shows definition+use only),
hang standoff 0.6 (`:443`), arrival grace 0.25 (`:439,2579`). As audited.

## B3-20 Vault absent as authored mechanism — CONFIRMED

`extracted/json/Gameplay/Traversal/` re-listed: `Climb, ClimbDown, Crouch, Dodge,
Jump, Lean, Mantle` only. `*Vault*` hits are VaultDoors/room assets, no traversal
ability/animation. Consumer "vault" = clip-role name for crouch-mantle
`AN_CrouchMantle_100` (`:3648`). Naming collision only.

## B3-21 Rope absent both sides — CONFIRMED

Extracted `*Rope*`: `SM_RopeCoilA/B` props + `S_ToolAbility_Rope_Stagger` icon only
(re-globbed). Nothing invented; wire mechanic is Hotwire/Zipwire (B3-17…19).

## B3-22 [P1] ClimbDown placed-point system absent — CONFIRMED

Authored (`extracted/json/Gameplay/Traversal/ClimbDown/`, re-listed):
`GA_ClimbDown`, `BP_ClimbDownPoint_Base`, `BP_ClimbDownPoint_ManorLadder_x8`,
`BP_ClimbDownPoint_PipeDoubleTurnLadder`, `BPI_ClimbDownPoint`. Producer grep
`ClimbDown` in `tools/parse_*.py` = 0. Consumer invents descent: `_try_climb_down`
(`:4938-4944`) sets `velocity.y = -2.0`, tick branch `:3769 velocity.y = -2.0` —
no ClimbDownPoint handling. As audited.

---

## UE collision baseline (for B3-23…25,29,30)

`DefaultEngine.ini:626-650` PhysicalSurfaces SurfaceType1…25 (`:646 SurfaceType21 =
"Bark"`); `:676-733` `+Profiles` incl. `HidingSpot` (`:708` QueryOnly, Pawn/WorldStatic/
WorldDynamic = Ignore, HelpMessage "Blocks visibility, but not movement"),
`BlockAllExceptVision` (`:725`, Visibility Ignore), `SemiSolidWall` (`:728`,
Visibility+AOE Ignore), `BlockAllExceptAOE` (`:701`), `InvisibleWall` (`:689`,
Visibility+AOE Ignore), `InteractOnly` (`:709`, Pawn+Visibility Ignore),
`PickUpIgnorePawn` (`:710`, Pawn Ignore), `OverlapsOnlyPlayerPawn` (`:698`);
`:734-745` DefaultChannelResponses GameTraceChannel1…12. `DefaultGame.ini:289-293`
CapsuleChannelsToIgnoreWhenDown, `:297-302` openable-door profiles, `:627
NoiseStimTraceChannel=ECC_GameTraceChannel4` (=AOE). All re-grepped verbatim.

Generated census recount (`game/data/generated/mesh_collision.json`, 1992 meshes):
BlockAll 1383, BlockAllDynamic 279, BlockAllExceptAOE 163, SemiSolidWall 37,
NoCollision 30, BlockAllExceptVision 12, BlockAllExceptVisionDynamic 9, HidingSpot 4,
BlockAllExceptPermeatingProjectile 1, BlockAllDynamicExceptProjectionPawn 1,
SemiSolidWallDynamic 1, Projectile 1, **profile None 71**; object types WorldStatic
1635 / WorldDynamic 290 / GameTraceChannel1 1 / None 66. (Audit's table matches except
it folds the None-71 and SemiSolidWallDynamic into "others 3" — footnote only.)

## B3-23 [P1] QueryOnly layer 32 dead consumer-side — CONFIRMED

Port routes QueryOnly to layer 32 (`level_loader.gd:555 QUERY_ONLY_LAYER = 32`,
`:6143 body.collision_layer = QUERY_ONLY_LAYER if query_only else 1`; gated `:6851,6861`).
Movement exclusion correct (player mask `1|4|16` at `thief_character.gd:799` excludes 32).
But **no** sight/hearing/light/surface mask includes 32: guard sight `1|2|4`
(`guard_ai.gd:2127,2167,2371,3470`), civilian `1|2|4` (`civilian_npc.gd:664`),
hearing `WORLD_MASK 1`, light `OCCLUSION_MASK = 1` (`light_probe.gd:50`), wall/surface 1.
Grep for mask-32 consumers in `game/src` = only the two loader lines. Stale trail
re-confirmed: stale comment `level_loader.gd:6285-6290` ("kept on the world layer"),
`docs/FIDELITY_GAPS.md:37 loader_dedicated_queryonly_layer=false`, and the
rationalisation in `game/tests/probe_stairs_headroom.gd:205-210` (Pawn=Ignore conflated
with Visibility). Guards see/hear through authored HidingSpot bushes. As audited.

## B3-24 [P1] Profile/channel matrix collapsed — CONFIRMED

Producer emits per-mesh profile/object/responses (`parse_collision.py:520-555`
equivalent emit at `:554-557,650-656`); consumer reads only `collision_enabled`
(`authored_collision.gd:515` → `_enabled_flag:463-471`, absent→PHYSICS); loader
collapses every QueryAndPhysics mesh to layer 1 (`level_loader.gd:6143` else-branch).
Lost semantics per INI above: BlockAllExceptVision(+Dynamic) 21 meshes and
SemiSolidWall(+Dynamic) 38 must ignore Visibility; BlockAllExceptAOE 163 must ignore
the AOE/noise channel; WorldStatic/Dynamic (1635/290) erased. NoCollision (30)
correctly emits no shapes (`authored_collision.gd:334-339` ENABLED_NONE). As audited
(census footnote per baseline section).

## B3-25 [P2] Implicit all-bits ray sites — CONFIRMED

Re-read: `audio_manager.gd` two `PhysicsRayQueryParameters3D.create(from, pos)` /
`create(from, from + UP*10.0)` with no mask argument; `hud.gd:6307-6311`
`create(from, from + dir*60.0)` no mask; `weather_visuals.gd` 2-arg `create(...)` +
`intersect_ray`. Engine default = all bits (includes ward-16, QueryOnly-32, bodies),
while explicit-mask occlusion elsewhere uses 1 / `1|2|4`. As audited.

## B3-26 [P1] Mesh→physmat→SurfaceType join absent — CONFIRMED

UE side exists: `materials.json` carries `phys_material` on **506** of 1629 records
(recounted; e.g. `MI_OldBricksA → Stone`), producer `parse_materials.py:737,1815`
(`PhysMaterial`), `parse_collision.py:258`. Port side ABSENT: grep `phys_material`
in `game/src` = **0**; loader stamps only `ue_mesh` (`level_loader.gd:6152`
`cs.set_meta("ue_mesh", label)`); resolver is name-token rules
(`surface_resolver.gd:25-33` header admits the missing join, `:138-207` RULES) with
silent Stone fallback (`:102 SURFACE_FALLBACK`, `:414-442` unknown→Stone ×1.5 path).
DA row **values** exact leg holds: `CANONICAL` (`:41-64`) = 22 authored names;
`parse_hearing.py:246-283` anchors multipliers; `game_data.gd:596-611`
unknown→1.0. Join is the gap, as audited.

## B3-27 [P2] Bark unrepresented; SurfaceType sharing — CONFIRMED

Bark = SurfaceType21 (`DefaultEngine.ini:646`). No `Bark.json` physmat asset exists
(glob of `MaterialLibrary/Surface/Physics/` = 26 surface assets + base template);
`Foliage.json` carries `SurfaceType11` + `ImpactMaterialSwitch → PhysmatImpact_Material-Bark`
(re-read verbatim). Port: grep `bark` in `surface_resolver.gd`/`game_data.gd`/
`parse_hearing.py` = 0 — bark resolves Stone ×1.5, not Foliage 0.0. Sharing re-verified
from physmat dumps: Grass ST11 = Foliage ST11; GroundWet ST5 = Puddle ST5.

## B3-28 [P2] Pawn compromises — CONFIRMED

(a) Civilian layer 8 (`civilian_npc.gd:184-185` layer 8, mask 1) excluded from player
mask (`1|4|16`) and slip mask `1|2|4` (`slip_puddle.gd:91-92`), yet puddle classifies
"civilians group" as slippable (`:150`) — civilian `body_entered` slip branch unreachable.
(b) Player walks through civilians by admitted design (mask 1 comment at `:184-185`).
(c) No downed-mask change anywhere in assignment census vs UE
`CapsuleChannelsToIgnoreWhenDown` (`DefaultGame.ini:289-293`: Pawn, GTChannel9 Spirit,
GTChannel2 Interact, GTChannel5 Permeating, GTChannel1 Projectile). As audited.

## B3-29 [P2] Blocking volumes block vision/hearing/light — CONFIRMED

UE `InvisibleWall` (`:689`) Visibility=Ignore (+AOE Ignore). Port volumes are layer-1
solids (`level_loader.gd:9065-9066 collision_layer = 1 / mask 0`, group tag only
`:9094-9097`); only traversal probes filter `blocking_volume`. Guard sight / hearing /
light / surface-under (mask 1) do not filter. As audited.

## B3-30 [P2] Interactable Area layers inconsistent — CONFIRMED

Deliberate 0/0: `loot_container.gd:114-115`, `world_pickup.gd:71-72`,
`street_car.gd:67-68`, `ladder_truck.gd:110-111`. Assignment ABSENT (engine-default
1/1): `loot_item.gd`, `clue_item.gd` (grep collision_layer/mask = 0 hits),
`escape_gate.gd:197` sets mask=2 only (layer absent). UE counterparts are QueryOnly
profiles with Pawn=Ignore (`InteractOnly :709`, `PickUpIgnorePawn :710`,
`OverlapsOnlyPlayerPawn :698`). Latent/hygiene, as audited (no runtime claim made).

## B3-31 [P2] No layer names; physics materials — CONFIRMED

`game/project.godot`: grep `[layer_names]` = ABSENT; `[physics]` only `:38-41`
(60 ticks, Jolt). Tracked non-addon `.tscn` (main_menu, mission, review_mode,
review/guildhall, review_core): grep `CollisionShape3D|collision_layer|collision_mask`
= 0 hits. UE physmat assets carry only `SurfaceType` + `ImpactMaterialSwitch`
(Foliage dump verbatim; 26 surface assets + `BP_TATPhysicalMaterial` base);
`parse_materials.py:718-728`-equivalent emit verified (`:737`). Only two
`PhysicsMaterial` overrides in port (grep census): smoke (`smoke_projectile.gd:39-41`
bounce 0.064 / friction 1.0, cites dump) and bottle (`thrown_bottle.gd:35-41` bounce 0 /
friction 100) — both verified-correct legs. Slithersap none; world/characters none. As audited.

---

## C8 spot-verifications (no audit3_devices.md present — verified directly)

### C8-a Producer emits `breakable: None` for ALL families — CONFIRMED

Sole emit site: `tools/parse_devices.py:2293 "breakable": None,` inside the
unconditional per-device record literal (`:2275-2295`; grep `breakable` in the file =
that one line). Generated census (`game/data/generated/gameplay/devices_runtime.json`),
recounted over all maps: **2095 / 2095 records `breakable = None`**, across all 13
families — pressure_plate 581, turret 478, light_beam 330, alarm_eye 181,
noise_alarm 136, goo_pipe 135, ward_slow 80, ward_blocker 63, power_switch 59,
power_wall 15, acoustic_portal 14, vault_door 12, junction 11. No family escapes.

### C8-b Turret `_maxHealth {Value:15, Defense_Small}` vs port 150 — CONFIRMED (effective 10.0)

- Dump: `BP_SecurityTurret.json[3]` `BreakableComponent`
  (`BP_BreakableComponent_Base_C`): `_maxHealth = {Value: 15.0, Curve: {CurveTable:
  CT_Prop_Breakables, RowName: "Defense_Small"}}`. Variants
  (90/180/360/180_Triggered) carry **no** `_maxHealth` override → inherit this component.
- Curve evaluated: `CT_Prop_Breakables.json` row `Defense_Small` = single key
  `{Time: 1.0, Value: 10.0}`, `RCIM_Linear`, Pre/Post extrapolated `RCCE_Constant` —
  i.e. a **constant 10.0 at every input** (level 0, 1, or anything else; generated
  table `game/data/generated/tables/Gameplay/Tuning/CT_Prop_Breakables.json` identical).
  `_maxHealth` is `FScalableFloat` (CXX `TAT.hpp:8618`; struct `GameplayAbilities.hpp:927-932
  {Value; Curve; RegistryType}`): with a valid Curve handle the evaluated value is the
  curve's, `Value` being the no-curve fallback. (Native `GetMaxHealth()` body at
  `TAT.hpp:8636` is native — its call site was not dumped; `tat_dump` of the BP base
  returns no bytecode, `ScriptBytecode: <null>`, confirming the logic is native. The
  constant-curve evaluation itself is input-independent, so the level argument cannot
  change the result: **authored effective max health = 10.0**, neither 15 nor 150.)
- Port: `security_turret.gd:15-18` comment "Runtime-only breakable health is 150",
  `:39 const FALLBACK_HEALTH: float = 150.0` (used `:159-160,331-332`).
  **150 is 15× the authored curve value (10× the fallback Value). Mismatch CONFIRMED.**

### C8-c Alarm `{Value:5, Defense_Small}` vs port 50 — CONFIRMED (effective 10.0)

- Dump: `BP_MagicAlarm.json[65]` `TATBreakableComponent`: `_maxHealth = {Value: 5.0,
  Curve: Defense_Small}` → same constant-curve evaluation = **10.0**. All five
  MagicAlarm variants carry no override → inherit.
- Port: `alarm_eye.gd:36 const FALLBACK_HEALTH: float = 50.0` ("Runtime-only breakable
  health is 50", header `:24`). **50 is 5× authored (10× fallback Value). CONFIRMED.**
  Note the two families share one curve row, so their authored maxima are equal (10)
  despite different fallback Values (15 vs 5) — a further sign the port's 150/50 pair
  was derived from the Value fields, not the curve.

### C8-d PowerSwitch flat `{Value:5}` vs port runtime-only 20 — CONFIRMED (comment contradicted; plus `_isBreakable=false`)

- Dump: `BP_PowerSupply_LightSwitch.json[4]` (`BP_BreakableComponent_Electrical_C`):
  `_maxHealth = {Value: 5.0}` (flat, no Curve), alongside `_isBreakable = false`,
  `_interactableWhenBroken = true`, `_isRepairable = false`,
  `OnBrokenChanged → _OnBrokenChanged`.
- Port comment contradicted: `power_source.gd:24-28` claims "switch keeps the
  runtime-only 20.0 (no switch _maxHealth in the producer output; base _health=20.0
  is initial, not max — BP_BreakableComponent_Base)". The dump **does** author a switch
  `_maxHealth` (5.0); the producer-output clause is the only true part (producer emits
  `breakable: None`, C8-a). Base `_health = 20.0` verified (`BP_BreakableComponent_Base`
  CDO `[1]`, also via tat_dump JSON `_health: 20.0`) — but it is not the authored max.
- Stronger nuance the spot claim missed: authored `_isBreakable = false` on the switch
  component (native field `TAT.hpp:8614`). So the authored switch is not merely
  "max 5" — it is authored **non-breakable** (while remaining interactable when broken).
  Port `DEFAULT_HEALTH = 20.0` (`power_source.gd:29-31,53,106`) with breakable behavior
  is wrong on both readings: correct authored behavior is unbreakable, or max 5.0 if
  breakability is forced — never 20. **CONFIRMED, strengthened.**

### C8-e Car 5000 CORRECT claim — CONFIRMED CORRECT

`BP_Automobile_AlarmBase.json[50]` (`TATBreakableComponent`): `_isBreakable = true`,
`_maxHealth = {Value: 5000.0}` flat (no Curve). Port `street_car.gd:222` cites
"BP_Automobile_AlarmBase is breakable (5000 HP)" — matches the dump exactly. (Port
seam is damage-hook only, `on_damage_taken → trigger_alarm`, no health pool — the
*value claim* is correct; no HP-pool behavior was claimed by C8.)

### C8-f Power-wall 50 flat CORRECT claim — CONFIRMED CORRECT

`BP_PowerSupply_Wall.json[2]` (`BP_BreakableComponent_Electrical_C`):
`_maxHealth = {Value: 50.0}` flat (no Curve), `_interactableWhenBroken = true`.
Port `power_source.gd:31-32 WALL_HEALTH = 50.0`, applied `:104` for `power_wall`
family — exact match. (Wall component serializes no `_isBreakable` field; breakability
default is native-side, but the *value* claim is CORRECT as stated.)

### Breakable summary table

| Family | Dump `_maxHealth` | Curve eval | Authored effective | Port | Verdict |
|---|---|---|---|---|---|
| Turret (all variants inherit) | `{15, Defense_Small}` | const 10.0 | **10.0** | 150 (`security_turret.gd:39`) | REFUTED port value; C8 mismatch CONFIRMED |
| Alarm eye (all variants inherit) | `{5, Defense_Small}` | const 10.0 | **10.0** | 50 (`alarm_eye.gd:36`) | REFUTED port value; C8 mismatch CONFIRMED |
| PowerSwitch (light switch) | `{5}` flat, `_isBreakable=false` | — | **5.0 / non-breakable** | 20 breakable (`power_source.gd:29`) | Port comment REFUTED; C8 CONFIRMED+strengthened |
| Power wall | `{50}` flat | — | **50.0** | 50 (`power_source.gd:32`) | CORRECT |
| Car (AlarmBase) | `{5000}` flat, `_isBreakable=true` | — | **5000.0** | cites 5000 (`street_car.gd:222`) | CORRECT |

Producer leg for every row: `breakable: None` (2095/2095) — none of these authored
values reach the port through generated data; all port values are literals.

---

## Not verified

Runtime overlap/ray behavior, producer re-runs, any Godot run (barred by brief).
Native `PhysFalling` gravity override (B3-01 caveat), native sprint-sum semantics
(B3-03), native `UTATBreakableComponent::GetMaxHealth` call site/level argument
(C8-b/c — mitigated: single-key constant curve makes the level argument immaterial;
`tat_dump` confirms BP base has no bytecode, logic is native `TAT.hpp:8602-8643`).
Per-profile UE developer-default responses beyond shipped INI lines. B3-23…31 runtime
consequences are code-read only, exactly as audited.
