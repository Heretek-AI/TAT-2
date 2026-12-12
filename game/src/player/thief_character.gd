extends CharacterBody3D
## Playable Thief controller (Spider, Chameleon) with stamina, crouch, lean,
## grapple/disguise abilities, Slithersap, Smoke Bomb, Pickpocket Fairy, and Blackjack.
##
## Sprint Wave-3 W2 (audit 05): the invented "Moth" thief + astral form are
## deleted (DA_CharactersMetadata authors exactly two thieves; the
## AstralProjection dumps are the RespawnRitual ally-revive suite, not a
## flight ability). Loadout is the authored contract: 1x PrimaryTool +
## 2x SecondaryTool + 1x MovementAbility (DA_CharactersMetadata
## LoadoutSlotBlocks; DT_GearMetadata categories). Vistara is a PrimaryTool
## toggle overlay, Dash is a SecondaryTool fired by the primary action --
## neither occupies a hotbar slot.

const VfxManager = preload("res://src/core/vfx_manager.gd")
const MobileProfile := preload("res://src/core/mobile_profile.gd")
const ThiefAnimLib = preload("res://src/core/animation_library.gd")
const LevelLoaderScript := preload("res://src/core/level_loader.gd")
const OSERendererScript := preload("res://src/core/ose_renderer.gd")
const SmokeProjectileScript := preload("res://src/player/smoke_projectile.gd")
const SlithersapProjectileScript := preload("res://src/player/slithersap_projectile.gd")
const PickpocketFairyScript := preload("res://src/player/pickpocket_fairy.gd")
const SurfaceResolver := preload("res://src/stealth/surface_resolver.gd")
const AnimNotify = preload("res://src/player/anim_notify.gd")
const LootInventoryScript := preload("res://src/interact/loot_inventory.gd")
# UE-GAS slice (Depth-1): gate the cooldown on the GAS cooldown GE
# instance so Cooldown.Dash ownership, not a bare float, blocks re-dash.
# Falls back to the float path when gas.json is absent (REGEN-AT-MERGE).
const AbilitySystemScript := preload("res://src/core/gas/ability_system.gd")
# Real ThiefNisha meshes (BP_Player_Thief_Spider skeletal components -> GLB;
# sources in extracted/json/Character/Player/BP_Player_Thief_Spider.json).
const THIEF_3P_BODY_GLB: String = "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/Dyn/SK_ThiefNisha_Dyn__Body_NoPostProcABP.glb"
const THIEF_3P_HEAD_GLB: String = "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/Dyn/SK_ThiefNisha_Dyn__Head.glb"
const THIEF_1P_UPPER_GLB: String = "res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/SK_ThiefNisha__BodyUpper.glb"
# Right-hand candidates for the tool mount, in preference order.
const FP_TOOL_BONES: Array[String] = ["weapon_r_1p", "hand_r_1p", "hand_r"]
# Skeleton joints marking the UE first-person camera, in preference order.
const FP_CAM_BONES: Array[String] = ["camera_position", "game_camera"]
const FP_ANIM_BLEND: float = 0.2 # crossfade window 0.15-0.25 s per deliverable
# UE OSECameraComponent.FirstPersonFieldOfView = 85.0 is a HORIZONTAL angle;
# at 16:9 that is 54.54 deg vertical (2*atan(tan(85/2)*9/16) = 54.54). The
# world/default camera now uses that authored vertical angle so the 3D view
# matches the UE framing. The first-person viewmodel keeps its own 85 deg
# projection lock (FP_VM_FOV_DEG) and 0.5 view-space scale: those frame the
# tools/arms, not the world.
const UE_FP_FOV_HORIZONTAL_DEG: float = 85.0
const UE_FP_FOV_VERTICAL_16X9_DEG: float = 54.54
const FP_VM_FOV_DEG: float = 85.0 # OSECameraComponent.FirstPersonFieldOfView lock (unchanged) for the VM only
# UE first-person view-space scale applied in the VM shader; the mesh itself
# stays at scale 1.0 (tool roll and socket net transform unchanged).
const FP_VM_SCALE: float = 0.5
# UE OSECableComponent normal traversal cable: authored steel, no emission.
# MI_Zipwire is the launcher and M_Hotwire_Glow only the shock helper.
const ZIPWIRE_CABLE_MAT: String = "/Game/Art/Environment/Props/WiringKit/MI_WiredCableSmall"
const STAND_HEAD_HEIGHT: float = 1.66875
const CROUCH_HEAD_HEIGHT: float = 0.88875
## Authored Spider capsule: BP_Player_Thief_Spider CollisionCylinder
## CapsuleHalfHeight 89.0 cm (32 cm radius = 1.78 m total), corroborated by
## generated character_movement.json (capsule_half_height_m 0.89 / height
## 1.78). The Base BP 91 cm half-height is NOT superseded globally (B3-02):
## it stays authoritative for every thief with no capsule override
## (Chameleon inherits Base 91 — see _variant_capsule_params). The origin
## stays at the feet, so the authored eye height above the floor is
## unchanged.
const CAPSULE_HALF_HEIGHT_M: float = 0.89
const CAPSULE_RADIUS_M: float = 0.32
## Authored capsule heights used by crouch and by the device body-segment
## checks (security_beam.gd / ward_zone.gd). Standing is the built
## per-variant capsule (`_capsule_half_height_m * 2.0` via body_height_m():
## Spider 1.78 m, Chameleon/Base 1.82 m); crouch is the authored 1.0 m
## crouched capsule. This const stays the shipped Spider default for
## script-constant readers; live bodies report the variant value.
const BODY_HEIGHT_STANDING: float = 1.78
const BODY_HEIGHT_CROUCH: float = 1.0
## Ward blocker collision bit (bit 4, value 16). Only the thief's mask gains
## it; guards (4) and civilians (8) keep their authored masks and walk through.
const WARD_BLOCKER_LAYER: int = 16
# UE eye heights are relative to the capsule centre (Spider CDO BaseEyeHeight
# 77.875 cm over capsule half-height 89 cm; crouched 38.875 cm over 50 cm):
# stand = 0.89 + 0.77875, crouch = 0.50 + 0.38875.
const LEAN_OFFSET: float = 0.45
const LEAN_ROLL: float = 0.14
const LEAN_WALL_CHECK_DIST: float = 0.6
# Real UE gameplay values (tools/parse_gameplay.py; sources in
# game/data/generated/gameplay/*.json "sources"). Curve-table overrides via
# GameData.eval_curve are kept only for rows the real data defines.
const AIR_CONTROL: float = 0.5 # TATCharacterMovement CharMoveComp.AirControl
## Native UCharacterMovementComponent equation defaults (UE 5.5 engine ctor;
## tools/ue4ss/output/CXXHeaderDump/Engine.hpp:13135-13144: MaxAcceleration
## 0x027C, BrakingDecelerationWalking 0x0290, BrakingDecelerationFalling
## 0x0294). CharMoveComp[133] serializes none of them (BP_Player_Base.json,
## 28 keys), so no BP override exists; cited for the accel-model audit. The
## shipped port steers by lerp (GROUND_STEER_RATE), NOT by these rates.
const MAX_ACCELERATION_M_S2: float = 20.48 # 2048 cm/s^2
const BRAKING_DECELERATION_WALKING_M_S2: float = 20.48 # 2048 cm/s^2
const BRAKING_DECELERATION_FALLING_M_S2: float = 10.24 # 1024 cm/s^2
## Port steer rate (1/s) for the ground lerp; air = rate * AIR_CONTROL.
## STILL_UNVERIFIED RE gap (needs dump; was the old port-decision label —
## downgraded
## 2026-12-11, not an expansion/never-implemented feature): no native source
## yet — the BP serializes no ground-accel field and the binary FProperty
## table (TAT-Win64-Shipping.exe .rdata) confirms the fields exist but
## carries no defaults; the shipped 14.0 is retained pending RE.
const GROUND_STEER_RATE: float = 14.0
## CharMoveComp.WalkableFloorAngle is authored 60.0. The port had retuned it to
## 50.0 to hide the missing step-up on the 37 deg civic flight; with the real
## step-up in place the authored 60 is safe again (W5A: 55 deg rally slopes stay
## walkable, >60 deg faces still refuse).
const FLOOR_MAX_ANGLE_DEG: float = 60.0
const FLOOR_SNAP_LENGTH: float = 0.3 # stairs snap fix: 0.25-0.3 window keeps body grounded on 0.18-0.2 m risers
## UE CharMoveComp.MaxStepHeight is authored 45 cm (the engine default). The
## civic flight measures 0.25 m risers on 0.33 m treads, the industrial and city
## runs the same riser, so 0.45 covers the authored traversal with margin.
const STEP_UP_MAX_M: float = 0.45
## Forward reach of the step probe, measured past the capsule surface (see
## _try_step_up). 0.20 m lands inside the 0.33 m tread; the old 0.35 m probe
## measured from the capsule axis overshot the tread onto the next riser.
const STEP_UP_FORWARD_M: float = 0.20
const STEP_UP_DOWN_M: float = 0.55 # down-ray past the lift: catches the tread, not the room
const STEP_UP_SKIN_M: float = 0.02 # headroom probe skin above the lift
## W6M step-down: Godot's floor snap runs BEFORE move_and_slide, so walking off
## a tread leaves the body in free fall until it clears the capsule's rounded
## edge contact (a 0.28 m riser measured as a 14-frame fall). This grace +
## post-move re-seat restores UE's FindFloor behaviour. A 0.45 m ledge is
## outside FLOOR_SNAP_LENGTH, so ledges still produce one real airborne arc.
const STEP_DOWN_GRACE_SEC: float = 0.2
## W7H D1: the step-down ray must SEE the next tread, not just reach it. W6M
## cast 0.30 m and accepted whatever it found, so a 0.30 m riser sat on the
## limit and a 0.33 m shipped tread was missed whenever the capsule had started
## to fall. Cast 0.40 m and accept the re-seat only when the floor is <= 0.30 m
## below the origin: the extra 0.10 m is reach, not permission, so a 0.45 m
## ledge still produces one real airborne interval.
const STEP_DOWN_CAST_M: float = 0.40
const STEP_DOWN_ACCEPT_M: float = 0.30
## W7H D2 gate: only the first STEP_DOWN_SHRINK_WINDOW_SEC of a walked drop may
## use a shrunken destination query (see _try_step_down).
const STEP_DOWN_SHRINK_WINDOW_SEC: float = 0.06
## W7H D2 guard: no shrunken step-down query for this long after a step-up, so a
## descent re-seat can never undo the climb it just made.
const STEP_UP_GUARD_SEC: float = 0.25
## W7H D2 (default OFF — the shipped descent path is D1 + D5). Shrinking the
## destination query capsule lets a stepped-down body re-seat while its rear
## still grazes the riser behind: on a single walked riser it takes T3-T6 from
## 8-12 air frames down to 1-2 with a 0.000-0.001 m solver shove-back and no
## regression on the authored stair ascents (guarded by STEP_UP_GUARD_SEC).
## Measured and safe, but D1 + D5 already deliver the shipped contract (1
## interval, 0 landings, grounded), so the default stays off: see
## test_traversal_routes "D2 opt-in" for the measured experiment.
const STEP_DOWN_QUERY_SHRINK_M: float = 0.0
## QA value for that opt-in experiment (0.06 m clears the riser graze; larger
## values measure identically).
const STEP_DOWN_QUERY_SHRINK_EXPERIMENT_M: float = 0.06
## W7H D5: a drop at or below this is a walked descent, not a jump. The
## air->floor transition it produces must not play the jump_land pose or the
## airborne viewmodel state (one step-down frame used to read as a hop).
const LANDING_COALESCE_M: float = 0.30
## W7H surface resolver: down-ray length under the foot point. The capsule
## origin is the foot, so 0.45 m covers the contact skin plus a tread edge.
const SURFACE_PROBE_DOWN_M: float = 0.45
## W5A mantle gate: a ledge within step height is a walk, not a climb. Mantle
## needs the authored jump press unless the obstacle is above this band.
const MANTLE_STEP_GUARD_M: float = 0.05
## W5A camera smoothing for a committed step-up: the body snaps, the eye eases
## back up so a 0.25 m riser no longer reads as a hitch.
const STEP_CAMERA_SMOOTH_MAX_M: float = 0.20
const STEP_CAMERA_SMOOTH_RATE: float = 9.0
const INTERACT_RANGE: float = 1.75 # TATInteractionTargeterComponent.MaxInteractionRange 175cm
## LOS endpoints stop this far in front of the interaction point so the prop's
## own surface never reads as an occluder. A wall between still blocks.
## W5A: 0.25 left the Den wardrobe ray inside the cabinet — its authored
## interaction point sits 0.48 m behind the front face, so the endpoint has to
## clear ~0.5 m. The half-distance cap that used to shorten this again for a
## close player was the actual blocker and is gone (see get_nearest_interactable).
const INTERACT_LOS_STANDOFF_M: float = 0.6
## KF25/KF26: F taps the primary action (pick pocket / OPEN), holding F runs
## the stacked secondary ([HOLD] TAKEDOWN on a guard, [HOLD] LOCK on a door).
const HOLD_INTERACT_SEC: float = 0.45
## W6b: co-op transform cadence (20 Hz). NetManager also rate-limits the RPC,
## so this local accumulator only avoids touching the transport every tick.
const COOP_BROADCAST_INTERVAL_SEC: float = 0.05
## C3: authored asymmetric live-pitch limits, DefaultGame.ini:637
## _playerParams ViewPitchMin=-75.000000 / ViewPitchMax=85.000000.
## The separate downed-spectator -35/+65 clamp below is a different path.
const PITCH_MIN_RAD: float = deg_to_rad(-75)
const PITCH_MAX_RAD: float = deg_to_rad(85)
const CAMERA_FOV: float = UE_FP_FOV_VERTICAL_16X9_DEG # UE 85 horizontal -> 54.54 vertical at 16:9
const CAMERA_FOV_SPRINT: float = CAMERA_FOV + 4.0 # retained +4 velocity-feedback shape (58.54)
const CAMERA_FOV_MIN: float = 50.0 # settings slider/user floor; explicit values clamp consistently
const CAMERA_FOV_MAX: float = 105.0
const WIRE_RANGE: float = 20.0 # DA_StandardToolSettings "Hotwire Range" 2000cm
const WIRE_PULL_SPEED: float = 23.0 # DA_StandardToolSettings "Hotwire Speed" 2300cm/s
const WIRE_CRANK_MIN_TIME: float = 0.5 # GA_Hotwire_Crank.MinimumCrankTime
const WIRE_CRANK_DURATION_FALLBACK: float = 6.0 # CT_WireCrank.CrankDuration (lvl 0)
## STILL_UNVERIFIED RE gap (#280, needs dump; was the old port-decision
## label — downgraded 2026-12-11): CT_WireCrank.CrankDuration is keyed on the
## Upgrade.Wire.CrankTime upgrade rank (0..2 -> 6.0/5.0/4.0 s). The port has no
## upgrade-rank tracking, so the level is not derivable from authored port data;
## base rank 0 (6.0 s) is used. Authored levels 1/2 (5.0/4.0 s) are unreachable
## until upgrade tracking lands. Closer: Upgrade.Wire.CrankTime rank-
## source dump (upgrade tracking). Extracted row:
## extracted/json/Gameplay/Tools/PrimaryTools/Hotwire/CT_WireCrank.json
## CrankDuration Keys [{Time 0.0, Value 6.0}, {Time 2.0, Value 4.0}].
const WIRE_CRANK_LEVEL: float = 0.0
## 05-49 inversion: IA_Ability_Action_Primary_Tap = Launch (fires on press);
## IA_Ability_Action_Primary_Hold (0.2 s IMC hold threshold) = Crank. The old
## port armed a 0.2 s hold before launching and cancelled taps — exactly
## backwards. WIRE_LAUNCH_HOLD_SEC is retained only for crank text/tests.
const WIRE_LAUNCH_HOLD_SEC: float = 0.2
## GA_Pickpocket_AcquireTarget RequiredHoldDuration 0.5 s (05-40).
const FAIRY_ACQUIRE_HOLD_SEC: float = 0.5
## CT_Tool_Wire WireStunDuration (05-50): guard-anchor launch stun.
const WIRE_STUN_DURATION: float = 1.0
const GRAPPLE_MIN_HOLD_SEC: float = 0.12 # P1 tap-fire guard: releases shorter than this keep the winch engaged (no UE source; one physics-frame margin at 60 Hz physics + input jitter). Below this the tap becomes a hop, not a pull.
## GE_ConsumeStamina_Sprinting ScaleByPeriod Coefficient 0.65 applied to the
## CT_StaminaSystem StaminaPerSecond.Sprint row (-5.0/period -> authored
## -3.25/s). Sprint is drain-to-empty (05-09): no invented start/stop floors.
const SPRINT_STAMINA_COEF: float = 0.65
const SAP_ARM_DELAY_SEC: float = 0.3 # P1 sap instant-placement: fixed arm delay between throw anim and puddle setup (no UE InitialSpeed source; delay is Godot-side pacing, not an invented speed).
# 05-39: FAIRY_FAIL_RADIUS_M DELETED — invented 8 m radius with no source in
# any Pickpocket JSON (0 hits FailRadius/Noise/Radius). All emits removed.
const FAIRY_ACQUIRE_HINT_LABEL: String = "[Hold] ACQUIRE TARGET"
const GRAPPLE_MAX_CHARGES: int = 4 # BP_Hotwire_Tool.MaxAmmo
const MANTLE_MAX_HEIGHT_M: float = 4.0 # BP_Player_Base._mantleSettings.MaxHeight 400cm
const MANTLE_MAX_ANGLE_DEG: float = 25.0 # BP_Player_Base._mantleSettings.MaxAngleFacing
## Synced takedown pair (RE-F-11). Both halves are the same authored pair and
## both are 3.500 s: AN_StealthTakedown_GuardEnforcer__Atk_Montage is the
## thief half, __Vic_Montage the guard half (guard_ai.gd role "takedown_vic",
## which already prefers it). The old attacker clip was the BlackJack
## ..._GuardEnforcer_FromBehind_Montage (4.234 s), a different pair with no
## victim half, so the two rigs never shared a choreography.
const TAKEDOWN_ATK_CLIP: String = "AN_StealthTakedown_GuardEnforcer__Atk_Montage"
const TAKEDOWN_VIC_CLIP: String = "AN_StealthTakedown_GuardEnforcer__Vic_Montage"
const TAKEDOWN_ATK_ROLE: String = "takedown_atk_stealth_3p"
## Issue #90: authored electrocuted reaction (RE-I-11 shock path). The guard
## ranged attack's GE_Melee_RangedAttack_Shock (3.0 s, x1.1, S_HUD_Icon_shock)
## arrived as HP-only damage: ranged_attack.deliver() calls apply_shock() only
## `if victim.has_method(...)` and the player never implemented it, so
## shock_applied was false by construction. The reaction binds three authored
## assets, all verified in the Steam dumps (no invented values):
## * montage AN_Damage_Electric_Montage (anims_meta.json: kind montage,
##   length 1.2, UpperBody slot; linked AN_Damage_Electric 0.7 s + replay
##   0.7->0.5 s; AN_Damage_Electric_Montage.glb is extracted).
## * its AkPlayerEvent notify at 0.0001 s with BlueprintEvent payload
##   Play_Exertion_Brawling_Damage_Shocked (UE-side; Godot cannot fire GLB
##   notifies, so apply_shock honors it at reaction start by playing the
##   exact shipped event below).
## * VO event Play_Player_VO_Exertion_Brawling_Damage_Shocked
##   (audio_events.json: 21 media, all clip-resolved).
## The deprecated Cotter AN_Cotter_Shocked_Montage is NOT wired (do-not-use art).
const SHOCK_MONTAGE: String = "AN_Damage_Electric_Montage"
const SHOCK_VO_EVENT: String = "Play_Player_VO_Exertion_Brawling_Damage_Shocked"
## Montage notify payload (see above); kept as a named constant so the honored
## mapping stays greppable. There is no Wwise event under this exact name --
## the playable event is SHOCK_VO_EVENT.
const SHOCK_NOTIFY_EVENT: String = "Play_Exertion_Brawling_Damage_Shocked"
## Authored blackjack light swing: CombatHitbox states 0.280-0.500 s of a
## 0.667 s clip (anims_meta.json). The KO/knockdown is applied at the authored
## contact, not on frame 0.
const BLACKJACK_SWING_CLIP: String = "AN_BlackJack_Attack_Light__Slash_R_01"
const BLACKJACK_REACH_M: float = 2.4 # INTENTIONAL combat exception (F-ALPHA-04):
	# the takedown is a melee swing (arm + blackjack extension past the capsule
	# centre), not an interaction-targeter press, so it reaches past the authored
	# 1.75 m INTERACT_RANGE. The prompt (_find_nearest_guard below), the swing
	# gate (_try_blackjack) and the contact gate (_apply_blackjack_hit) all share
	# this one constant AND the capsule-centre origin, so the shown [F] [HOLD]
	# TAKEDOWN and the KO outcome can never disagree. Do not reunify to 1.75
	# without re-measuring the 2.2 m live hold (run_tests 55c-live, Phase B).
# Authored auto-mantle clip lengths, `anims_meta.json` `length` for
# AN_Mantle_050CM..AN_Mantle_300CM (plus the two traversal variants the FP layer
# selects). The movement curve must finish with the arms: the port used a flat
# 0.30 s (a mis-reading of the GE_Traversal_AutoMantle note) while the authored
# clips run 0.75-2.58 s, so the body arrived 2.5-8.6x early and the arms played
# the reach/plant after the player had already stood up (RE-F-16).
const MANTLE_MOVE_SEC_BY_BAND: Dictionary = {
	"mantle_050": 0.75,
	"mantle_100": 1.0,
	"mantle_150": 1.166667,
	"mantle_200": 1.75,
	"mantle_250": 2.25,
	# AN_Mantle_300CM sequence 2.583333 s at the authored montage RateScale 1.5
	# (AN_Mantle_300CM_Montage.json:535) = 1.722222 s wall-time; every other band
	# authors no RateScale (== 1.0) — see FP_ROLE_RATES in animation_library.gd.
	"mantle_300": 1.722222,
	"climb_to_mantle": 2.066667,
	"vault": 0.9,
}
const MANTLE_MOVE_SEC_LEGACY: float = 0.3
const WALL_CLIMB_SPEED: float = 2.5 # BP_Player_Base._wallClimbSettings.WallClimbDashSpeed 250cm/s
const WALL_CLIMB_ACCEL: float = 12.0 # BP_Player_Base._wallClimbSettings.WallClimbDashAcceleration 1200cm/s2
## Frames-after-crest window in which a finished wall climb may hand off to the
## authored ledge->mantle pose (AN_Climb_Ledge_ToMantle). One physics frame of
## margin at 60 Hz plus the vertical rise of a crest; not an authored constant.
const WALL_CLIMB_CREST_GRACE_SEC: float = 0.12
# Authored CT_StaminaSystem.StaminaPerSecond.Climb.Base stores 0.0 (generated
# table, Key Value 0.0 at Time 1.0), so wall-climb burns no stamina. The old
# 5.0/s fallback (borrowed from Sprint) invented a drain the authored curve
# does not have; keep the constant at the authored 0.0 so a missing/zero
# curve drains nothing. Detach stays sane via the existing gates: the
# authored dash-window expiry still detaches non-sustained climbs, and the
# burn site keeps a stamina<=0.0 safety detach (05-10: no invented 2.0 floor).
const CLIMB_STAMINA_BURN_FALLBACK: float = 0.0
const DISGUISE_COOLDOWN: float = 15.0 # GE_Disguise_Cooldown magnitude
const DISGUISE_ACTIVE_TIME: float = 60.0 # GE_Disguise_Active magnitude (max active time)
# Authored disguise integrity rows (DT_DisguiseV3IntegrityReduction, enabled rows).
const DISGUISE_DRAIN_TIMER: float = 1.0 # DisguiseTimer.IntegrityReduction.Value per s
const DISGUISE_DRAIN_SPRINTING: float = 40.0 # Sprinting.IntegrityReduction.Value per s
const DISGUISE_DRAIN_GUARD_PROXIMITY: float = 5.0 # GuardProximity.IntegrityReduction.Value per s
const DISGUISE_GUARD_PROXIMITY_M: float = 1.0 # GuardProximity.CharacterRadius 100cm
const DISGUISE_DAMAGE_INTEGRITY_LOSS: float = 40.0 # DamageTaken.IntegrityReduction.Value
const DISGUISE_DRAIN_LOCKPICKING: float = 5.0 # Lockpicking (Status.Lockpicking) per s
const DISGUISE_DRAIN_GUARD_VIEWCONE: float = 10.0 # GuardViewCone per s
const DISGUISE_GUARD_VIEWCONE_M: float = 10.0 # GuardViewCone.CharacterRadius 1000cm
const DISGUISE_GUARD_VIEWCONE_DEG: float = 65.0 # GuardViewCone.CharacterViewConeAngleDegrees
const BLACKJACK_LIGHT_DMG: float = 40.0 # CT_Tool_Blackjack.BlackjackDamageLight
const BLACKJACK_HEAVY_DMG: float = 75.0 # CT_Tool_Blackjack.BlackjackDamageHeavy

signal health_changed(hp: float, max_hp: float)
signal stamina_changed(stam: float, max_stam: float)
signal disguise_changed(integrity: float, active: bool)
signal thief_vision_toggled(enabled: bool)
signal tool_used(tool_id: String, charges_left: int)
signal tool_equipped(tool_id: String, slot_index: int)
signal interacted(target: Node)
signal downed_started(seconds: float)
signal downed()
signal revived() # P2 hygiene: revive previously emitted only health_changed; co-op help-up now has a downed-cleared counterpart.
signal speed_multiplier_changed(multiplier: float)

@export var walk_speed: float = 3.6
@export var sprint_speed: float = 5.4
@export var crouch_speed: float = 1.8
@export var jump_velocity: float = 5.5
## B3-01: authored DefaultGravityZ=-1500 cm/s^2 = 15.0 m/s^2
## (extracted/raw/TAT/Config/DefaultEngine.ini:654, [/Script/Engine.
## PhysicsSettings]). CharMoveComp[133] carries no GravityScale, so the
## INI value governs; the former 9.8 "UE default" claim was false.
## Caveat: a native OSE PhysFalling override is unsearched
## (Ghidra-blocked) — this binds the INI value, not full CMC parity.
@export var gravity: float = 15.0
## B2-32: was 0.0024 (a stale third default). The authored Normal step is
## `MOUSE_RAD_PER_PX_BASE * 1.125` (see InputActions); apply_saved_settings
## rewrites this from the saved step on every frame, so the export is only
## the pre-first-apply value.
@export var mouse_sens: float = 0.0028125

## B3-04: generated character_movement.json binding (see
## `_bind_character_movement`): sprint increments (SprintSpeedIncrementBase /
## SprintSpeedIncrementForward, BP_Player_Base.json:10686-10687), counted
## JSON fallbacks, and the live per-variant capsule members below. Fallbacks
## are the authored literals; a missing/unreadable row warns once per key.
var _sprint_inc_base_m_s: float = 0.9
var _sprint_inc_fwd_m_s: float = 0.9
var _movement_binding_fallbacks: int = 0
var _capsule_half_height_m: float = CAPSULE_HALF_HEIGHT_M
var _capsule_radius_m: float = CAPSULE_RADIUS_M
var _stand_head_m: float = STAND_HEAD_HEIGHT
var _crouch_head_h: float = CROUCH_HEAD_HEIGHT
var max_health: float = 300.0
var health: float = 300.0
var max_stamina: float = 260.0
var stamina: float = 260.0
var stamina_regen: float = 12.0
var _stamina_regen_delay_s: float = 0.0 # authored 1.0s regen delay after spend
## Ward slow hook: every locomotion speed assignment is multiplied by this
## value. 1.0 is the untouched authored behaviour; BP_WardZone_Slow sets 0.25
## for 6 s through apply_ward_slow().
var speed_multiplier: float = 1.0
var _ward_slow_seconds: float = 0.0
## Issue #90: live shock debuff from GE_Melee_RangedAttack_Shock. Seconds and
## multiplier arrive as apply_shock() args (authored 3.0 / 1.1, owned by
## ranged_attack.gd) and are stored verbatim; nothing here invents them.
var shock_seconds_remaining: float = 0.0
var shock_damage_mult: float = 1.0

# Real combat/health tuning (game/data/generated/gameplay/*.json; fallbacks are
# the extracted values and apply only when the JSON is unreadable).
const FALL_DAMAGE_PATH := "res://data/generated/gameplay/fall_damage.json"
const DOWNED_PATH := "res://data/generated/gameplay/downed.json"
const HEALTH_BLOCKS_PATH := "res://data/generated/gameplay/health_blocks.json"
const FALL_SAFE_M_FALLBACK: float = 6.5 # BP_TATPlayerCharacter._safeFallHeight 650cm
const FALL_DEATH_M_FALLBACK: float = 23.25 # BP_Player_Base._deathFallHeight 2325cm
const DOWNED_DURATION_FALLBACK: float = 10.0 # GE_GrantPlayerDowned_Duration
const POST_REVIVE_COOLDOWN_FALLBACK: float = 3.0 # GE_PostReviveCooldown
const HEALTH_BLOCKS_FALLBACK: Array = [25, 25, 25, 25] # Spider row
## Issue #92: authored wall-climb surface gate (CharMoveComp). The port climbed
## every Stone/MetalSheet/Glass wall because the flag + surface list never left
## the producer; the generated character_movement.json now carries them and
## these fallbacks (the extracted values) apply only when it is unreadable.
const CHARACTER_MOVEMENT_PATH := "res://data/generated/gameplay/character_movement.json"
const PLAYER_TOOLS_PATH := "res://data/generated/gameplay/player_tools.json" # tools/parse_gameplay.py zipwire row
const WALL_CLIMB_ONLY_ON_SURFACES_FALLBACK: bool = true # BP_Player_Base._allowWallClimbOnlyOnSomeSurfaces
const WALL_CLIMBABLE_SURFACES_FALLBACK: Array = [
	"SurfaceType12",
	"SurfaceType13",
	"SurfaceType24",
] # BP_Player_Base._wallClimbableSurfaces
const WALL_CLIMBABLE_NAMES_FALLBACK: Array = [
	"Lattice",
	"Ivy",
	"ClimbablePipe",
] # physmat SurfaceType12/13/24
const WALL_CLIMB_DASH_DURATION_FALLBACK: float = 0.1 # _wallClimbSettings.WallClimbDashDuration
const WALL_CLIMB_SURFACE_FALLBACK: Dictionary = { # _surfaceWallClimbSettingOverrides (only shipped entry)
	"Ivy": {
		"dash_speed_m_s": 1.25,
		"sustained_speed_m_s": 1.25,
		"dash_duration_s": 0.1,
	}, # WallClimbSpeed/Dash 125cm/s
}
## Authored scramble fallbacks (CharMoveComp, extracted values; the generated
## character_movement.json scramble/surface_scramble_by_name rows win when
## present -- producer `tools/parse_gameplay.py:build_scramble_ledge`).
const SCRAMBLE_SPEED_FALLBACK_M_S: float = 1.0 # _scrambleSettings.ScrambleSpeed 100cm/s
const SCRAMBLE_DURATION_FALLBACK_S: float = 0.25 # _scrambleSettings.duration
const SCRAMBLE_MAX_ANGLE_FACING_FALLBACK_DEG: float = 40.0 # _scrambleSettings.MaxAngleFacing
const SCRAMBLE_SURFACE_FALLBACK: Dictionary = { # _surfaceScrambleSettingOverrides (full authored rows)
	"Lattice": { # SurfaceType12
		"min_start_speed_m_s": -8.0,
		"min_stop_speed_m_s": 1.0,
		"min_ceiling_clearance_m": 2.25,
		"scramble_speed_m_s": 2.5, # ScrambleSpeed 250cm/s
		"scramble_speed_base_ratio": 0.0,
		"start_boost_height_m": 0.0,
		"duration_s": 120.0,
		"expiration_delay_s": 0.05,
		"max_angle_facing_deg": 40.0,
		"max_camera_pitch_deg": -30.0,
		"jump_enabled": false,
	},
	"Ivy": { # SurfaceType13
		"min_start_speed_m_s": -8.0,
		"min_stop_speed_m_s": 1.0,
		"min_ceiling_clearance_m": 2.25,
		"scramble_speed_m_s": 1.25, # ScrambleSpeed 125cm/s
		"scramble_speed_base_ratio": 0.0,
		"start_boost_height_m": 0.0,
		"duration_s": 120.0,
		"expiration_delay_s": 0.05,
		"max_angle_facing_deg": 40.0,
		"max_camera_pitch_deg": -30.0,
		"jump_enabled": false,
	},
}
## Issue #92: torso-core probe for the mantle path sweep (radius, metres). The
## straight lerp only ever grazes the ledge corner with the capsule bottom; the
## core must never cross solid. Limbs may graze the edge, the core may not.
const MANTLE_SWEEP_SPHERE_R: float = 0.1
## Issue #92: sweep hits within this distance of the validated ledge top are the
## ledge corner itself (4 m T1-10-J wall grazes 2 cm under the edge), not a
## second wall. Anything farther out on the path is solid the lerp must not
## cross. Proven by the E2E T1-10-J/T2-10-C seam geometry, not tuned.
const MANTLE_LEDGE_GRAZE_M: float = 0.35

var is_downed: bool = false
## Last `take_damage` source string (`"fall"`, `"melee"`, `"guard_ranged"`, …).
## The KO-gloat VO attribution reads this: only guard-caused damage lets a
## hunting guard voice the authored `ChasingThiefKnockOutThief` line. Empty
## means unknown (environmental/device damage passes none) and stays silent.
var last_damage_source: String = ""
var downed_timer: float = 0.0
var post_revive_cooldown_s: float = 3.0
var post_revive_ttl: float = 0.0
var _downed_duration: float = 10.0
var _downed_fired: bool = false
var _fall_safe_m: float = 6.5
var _fall_death_m: float = 23.25
var _fall_curve: Curve
var _was_on_floor: bool = true
var _fall_peak_y: float = 0.0
var _fall_data: Dictionary = {}
var _downed_data: Dictionary = {}
var _health_block_data: Dictionary = {}
## Issue #92: generated traversal tuning + wall-climb dash clock. _wall_climb_elapsed
## measures the current climb so the authored 0.1 s dash window applies; it resets
## on every fresh attach (was_climbing false -> 0).
var _traversal_data: Dictionary = {}
## C4 (B3-15/16/17): mantle/ledge/wire bindings resolved from generated rows
## in _load_traversal_tuning/_load_wire_tuning. Initializers are the authored
## extracted fallbacks (counted: _load_* push_warning when the JSON row is
## absent); the MANTLE_MAX_*/WIRE_* consts stay as the fallback source.
var _mantle_max_height_m: float = MANTLE_MAX_HEIGHT_M
var _mantle_max_angle_deg: float = MANTLE_MAX_ANGLE_DEG
var _allow_mantle_from_crouch: bool = true
var _ledge_climb_max_m: float = 2.5 # _ledgeSettings.ClimbHeight.max 250cm fallback
var _wall_climb_accel_m_s2: float = WALL_CLIMB_ACCEL
var _wire_range_m: float = WIRE_RANGE # DA datum; not read by GetHotwireRange
var _wire_pull_speed_m_s: float = WIRE_PULL_SPEED
var _wire_max_charges: float = float(GRAPPLE_MAX_CHARGES)
var _wire_length_m: float = 10.0 # CT_WireLength rank-0 datum (1000cm) fallback
## T01-04: CT_WireLength is keyed on the Upgrade.Wire.Length rank
## (0->1000 cm, 2->1600 cm). The port has no upgrade-rank tracking, so the
## rank is STILL_UNVERIFIED and pinned at authored rank 0; ranks 1-2
## (13.0/16.0 m on the linear curve) are unreachable until upgrade
## tracking lands. Closer: upgrade-rank source dump (Upgrade.Wire.Length).
var wire_length_rank: int = 0
## Authored HotwireArrivalThreshold binding (player_tools.json
## zipwire.arrival_threshold_m, 100 cm); fallback GRAPPLE_ARRIVE_DIST.
var _wire_arrival_threshold_m: float = 1.0
## T01-02 VelocityFOV: FOVBoostSettings.VelocityMin bound from the generated
## character_movement.json row (producer emits BP_CameraModifier_VelocityFOV
## CDO VelocityMin 350.0). The remaining FOVBoostSettings fields are native
## struct defaults, NOT serialized in the CDO dump — they stay as the
## consts below (amount 5.0 deg, VelocityMax 700, Ramp 1.5, InterpSpeed 10.0),
## proven by the port hardcode history + static_gaps formula, honestly
## labelled; only VelocityMin is data-bound.
var _velocity_fov_min_cm_s: float = 350.0

const VELOCITY_FOV_AMT_DEG: float = 5.0 # native FOVBoostSettings default (not in CDO dump)
const VELOCITY_FOV_MAX_CM_S: float = 700.0 # native default (not in CDO dump)
const VELOCITY_FOV_RAMP: float = 1.5 # native default (not in CDO dump)
const VELOCITY_FOV_INTERP_SPEED: float = 10.0 # native default (not in CDO dump)

var _wire_data: Dictionary = {}
## C4 ledge-grab hang (B3-15): authored _ledgeSettings.ClimbHeight.max band.
var is_ledge_grabbing: bool = false
var _ledge_grab_top: Vector3 = Vector3.ZERO
var _ledge_grab_wall: Vector3 = Vector3.ZERO
## C4 ClimbDownPoint descent state (B3-22): authored placed points carry
## IntermediatePoint/FinalPoint (BP_ClimbDownPoint_Base transforms).
var _cdp_intermediate_pos: Vector3 = Vector3.ZERO
var _cdp_final_pos: Vector3 = Vector3.ZERO
var _cdp_point_active: bool = false
var _wall_climb_elapsed: float = 0.0
## Cycle-4: the climb/scramble clock is per-surface -- switching the resolved
## climb surface re-arms the dash+scramble windows (scramble settings differ
## per surface, so elapsed time on Lattice must not age a pipe scramble).
var _wall_climb_surface: String = ""
var is_crouching: bool = false
var _coop_broadcast_accum: float = 0.0
var is_sprinting: bool = false
var _sprint_toggled: bool = false
var invert_y: bool = false
var _sprint_toggle_mode_storage: bool = false
## Set when a host/tests sets sprint_toggle_mode directly; the saved
## setting (authored default true) must not stomp an explicit choice on
## every physics tick (apply_saved_settings runs per-frame).
var _sprint_mode_explicit: bool = false

var sprint_toggle_mode: bool:
	get:
		return _sprint_toggle_mode_storage
	set(value):
		_sprint_toggle_mode_storage = value
		_sprint_mode_explicit = true

var reduced_camera_bounce: bool = false
var base_fov: float = CAMERA_FOV
## Authored gamepad look (IA_LookGamepad): 0.12 axial deadzone / 0.98 upper,
## OSEInputModifierGamepadLookSpeed 90 deg/s horizontal and 52 deg/s vertical,
## scaled by the authored 5-step GamepadLookSensitivity ladder. The stick is read
## raw because Godot's action API cannot return a 2D vector from one action; the
## `look_gamepad` InputMap action is the declaration of the binding (and the
## rebind/glyph source), the axis read is the consumer.
var gamepad_look_scale: float = 1.0
var gamepad_look_invert: bool = false
var gamepad_move_scale: float = 1.0
var _input_ctx: Node = null
## B2-23: seconds the pad look stick has spent past the authored edge
## threshold (0 = below threshold). Feeds InputActions.gamepad_look_edge_boost.
var _pad_look_edge_seconds: float = 0.0
## B2-26: true while the authored hold-to-crouch key (LeftAlt /
## IA_Movement_CrouchHold -> GA_Traversal_CrouchHold_C, bound in
## AbilitySet_Traversal) is held. `_crouch_toggled` is the toggle-key state;
## the two compose: crouched = toggled OR hold-active (stand is headroom-
## gated). `_crouch_toggled` is re-synced after every toggle press so a
## direct `is_crouching` fixture write cannot desync the next release.
var _crouch_hold_active: bool = false
var _crouch_toggled: bool = false
var lean_dir: float = 0.0
var thief_vision_on: bool = false
var thief_vision: bool = false

const DISGUISE_STEAL_RANGE: float = 2.8 # retained approximation: no UE source; interaction targeter range is 1.75
const GRAPPLE_ARRIVE_DIST: float = 1.0 # fallback for _wire_arrival_threshold_m (100cm)
const GRAPPLE_VAULT_Y: float = 6.5
const GRAPPLE_MIN_RANGE: float = 3.0
const GRAPPLE_MAX_RANGE: float = WIRE_RANGE
const GRAPPLE_WINCH_TIME: float = 0.35
## LMB-at-arrival attach window: pressing within this window still hangs
## instead of dropping the cable (LMB "at arrival"). Also keeps the cable
## visible for that instant.
const WIRE_ARRIVAL_GRACE_SEC: float = 0.25
## Hanging crank pulls the body along the cable toward the anchor, stopping
## this far short so the arrival vault has room (collision-safe, never a
## teleport). The full crank still takes CT_WireCrank.CrankDuration (6 s).
const WIRE_HANG_STANDOFF: float = 0.6
const PROP_SCAN_INTERVAL: float = 0.1

var _bj_punch_tween: Tween = null
var _prop_scan_accum: float = 0.0
var grapple_time: float = 0.0
# First-person viewmodel rig (Workstream 5). When _fp_use_real_arms is true
# the rig holds the real SK_ThiefNisha__BodyUpper mesh + retargeted 1P clips;
# otherwise the procedural box-glove fallback below is built instead.
var fp_rig: Node3D
var fp_hand_l_root: Node3D
var fp_hand_r_root: Node3D
var fp_tool_root: Node3D
var fp_anim_player: AnimationPlayer
var _fp_use_real_arms: bool = false
var _fp_anim_lib: RefCounted
var _fp_arm_skel: Skeleton3D
var _fp_arm_holder: Node3D
var _fp_current_clip: String = ""
var _fp_tool_on_bone: bool = false
## True once the physics tick has observed no floor contact. The 1P state
## machine must not read is_on_floor() directly: a rig with physics disabled
## (test/probe) never calls move_and_slide, so is_on_floor() is false at rest
## and a stationary zipwire idle was misclassified as jump_inair (M2.3).
var _fp_airborne: bool = false
## W9-P2 D1 — PORT STAND-IN, NOT AUTHORED CONTENT. The extraction ships no
## lockpick tool mesh and no lockpick animation (41 `lockpick` filelist entries =
## 36 `.uasset` + 5 `.ubulk`, 0 animation assets, 0 `.glb`; anims_manifest.json
## has 0 lockpick clips). So the "pick in hand" is a small procedural prop
## (thin shaft + bent tip + grip) at a fixed right-hand offset on the 1P rig,
## plus a modest static rig pose offset while picking. Replace it only if an
## authored mesh/animation ever lands.
var _lockpick_standin: Node3D = null
var _lockpick_rig_pos_saved: bool = false
var _lockpick_base_rig_pos: Vector3 = Vector3.ZERO

## Fixed stand-in pose (metres / degrees, 1P rig space; the right glove sits at
## (+0.28, -0.24, -0.55) in the procedural fallback).
const LOCKPICK_STANDIN_OFFSET := Vector3(0.24, -0.20, -0.48)
const LOCKPICK_STANDIN_ROT_DEG := Vector3(-16.0, -24.0, 8.0)
## Static lean while picking, added to the bob base: `_update_first_person`
## composes fp_base_rig_pos + bob, so the bob is never overwritten.
const LOCKPICK_POSE_RIG_OFFSET := Vector3(0.0, -0.012, 0.02)

## Separate AnimationPlayer for the SK_Zipwire tool skeleton: the gear montage
## animates gear/arrow/spring/blade/hinge/trigger, a different skeleton from the
## 1P arms and 3P body (UE AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_*).
var _gear_anim_player: AnimationPlayer = null
var _gear_anim_lib: RefCounted = null
var _gear_skel: Skeleton3D = null
var _gear_loop_clip: String = ""
var _gear_current_clip: String = ""
var mesh_3p_glb: String = ""
var fp_tool_id: String = "zipwire"
var equipped_tool: String = "zipwire"
# Sprint Wave-3 W2: legacy slot-3 pair var retired (authored roster above).
var _slot3_subtool: String = "slithersap"
var _vistara_vision_active: bool = false
var _manual_vision_active: bool = false
## Press timestamp for the KF25/KF26 hold-secondary interact; -1 = not armed.
var _interact_hold_ms: int = -1
## R10 hold-to-steal: the loot actor the press is charging and the authored
## DT_LootInfo TimeTakenToSteal it needs (0 = no primary hold armed).
var _hold_target: Node = null
var _hold_required_sec: float = 0.0
## 0..1 hold progress published to the HUD reticle's active takedown arc.
var interact_hold_progress: float = 0.0
var _fp_action_ttl: float = 0.0
var _fp_swing_suppressed: bool = false
var _fp_mat_loader: Node = null

static var _vm_opaque_shader: Shader = null
static var _vm_opaque_cull_disabled_shader: Shader = null
static var _vm_glass_shader: Shader = null

var fp_bob_phase: float = 0.0
var fp_breathe_time: float = 0.0
var fp_step_left: bool = false
var fp_swing_t: float = 0.0
var fp_base_rig_pos: Vector3 = Vector3.ZERO
var fp_highlight_target: Node = null
# Abilities & M2 traversal/tool states
## Sprint Wave-3 W2 (audit 05 P1): per-ability cooldowns (authored GEs:
## CT_Tool_Wire WireCooldownPrimary 10.0 / Secondary 5.0; GE_Disguise 15.0).
## 05-52: legacy shared ability_cooldown DELETED — GE_Hotwire_Cooldown
## (Ability.Hotwire.Cooldown) and the disguise GE are separate effects with
## no shared property in any Hotwire JSON. Suites migrate to wire_cooldown.
var wire_cooldown: float = 0.0
var disguise_cooldown: float = 0.0

## Authored loadout (DA_CharactersMetadata LoadoutSlotBlocks):
## 1x PrimaryTool + 2x SecondaryTool + 1x MovementAbility.
## Defaults: Spider Zipwire + Smoke; Chameleon Glamour(disguise) + Smoke.
## Available (DT_GearMetadata): Primary = Blackjack/Zipwire/Glamour/
## RecallingStone/VistaraDiamond; Secondary = KnockoutGas/SmokeBomb/JawTrap/
## CuckooClock/MotionSensor/PoisonDart/Daze/Dash/BasicDart/Pickpocket/
## AntiStealth/DoorWard/RespawnTotem/StaminaBomb/Bolas/Firefly/
## RetributionCloak/ShockDart/AVAlarm/Firecracker/MagicSlime.
## Port-behaved tools only (others remain unimplemented authored tools).
## 05-43: DA_CharactersMetadata AvailableLoadout per thief (translated to
## gameplay ids). Spider excludes Glamour(disguise); Chameleon excludes Zipwire.
## StartingGearMetadata adds Blackjack to both (caveat per 05-43: exact native
## composition unresolved, but cross-primary exclusion holds in every source).
const ROSTER_SPIDER_PRIMARY: Array[String] = ["zipwire", "blackjack"]
const ROSTER_CHAMELEON_PRIMARY: Array[String] = ["disguise", "blackjack"]
const ROSTER_SECONDARY: Array[String] = ["smoke_bomb", "fairy", "slithersap"]
## Starter/default-seat tools stay equippable even before a wardrobe pick.
const STARTER_TOOLS: Array[String] = ["smoke_bomb", "dash"]
const LOADOUT_PRIMARY_TOOLS: Array[String] = ["zipwire", "blackjack", "disguise", "vistara_diamond"]
const LOADOUT_SECONDARY_TOOLS: Array[String] = ["smoke_bomb", "slithersap", "fairy", "dash"]

var _loadout_primary: String = "zipwire"
var _loadout_secondary_a: String = "smoke_bomb"
var _loadout_secondary_b: String = "" # DA DefaultLoadout length 2: seat ships EMPTY (C6-L3-03)
var disguise_active: bool = false
var disguise_integrity: float = 100.0
var disguise_ttl: float = 0.0
var is_lockpicking: bool = false
var _viewcone_decay_handled: bool = false # retained: external viewcone decay is now queued (see _pending_viewcone_*); flag kept for save-compat, no longer gates the drain.
var _pending_viewcone_delta: float = 0.0 # P1 viewcone call-order: guard calls queue here; _physics_process consumes before its own drain section so external-before-tick order no longer matters.
var _pending_viewcone_in_cone: bool = false
## Launch/winch travel only (LMB launch -> arrival). Attaching to the cable
## with LMB switches to is_wire_hanging, which holds position and owns cranking.
var is_grappling: bool = false
## Attached to the fired cable. Position is held (no gravity/steering) while
## the cable stays live; LMB cranks along it. Cleared on every exit path.
var is_wire_hanging: bool = false
var _test_keep_wire_hang: bool = false
var grapple_target: Vector3 = Vector3.ZERO
var _is_cranking: bool = false
var _crank_elapsed: float = 0.0
var crank_progress: float = 0.0
## LMB-at-arrival attach window and the hanging crank's along-cable speed.
var _wire_arrival_grace: float = 0.0
var _wire_hang_travel_speed: float = 0.0
## LMB launch hold (IA_Ability_Action_Primary_Hold 0.2 s). Armed on press,
## accumulated in physics, cleared on release/cancel.
var _wire_launch_arming: bool = false
var _wire_launch_hold_sec: float = 0.0
## 05-40 fairy acquire hold-arm (press -> 0.5 s hold -> deploy).
var _fairy_hold_arming: bool = false
var _fairy_hold_sec: float = 0.0
## #254 F2 hook-failure UX: seconds remaining on the transient deny flash shown
## when a zipwire launch is attempted with no valid anchor (or no charges, or
## on cooldown). Surfaced to the HUD through get_active_reticle_state
## ("deny_flash") with the authored Play_UI_Invalid cue; no text invented.
var _zipwire_deny_ttl: float = 0.0
var _zipwire_deny_reason: String = ""

## Length of the deny flash in seconds (matches the lockpick jam-flash order).
const ZIPWIRE_DENY_FLASH_SEC: float = 0.6

var _zipwire_cable_mesh: MeshInstance3D = null
var _smoke_traj_mesh: MeshInstance3D = null
var is_mantling: bool = false
var _mantle_start: Vector3 = Vector3.ZERO
var _mantle_end: Vector3 = Vector3.ZERO
var _mantle_t: float = 0.0
var _mantle_clip_role: String = "mantle_100"
## Ledge->mantle handoff (RE-F-14): a wall climb that ends at the crest leaves
## this short grace so try_auto_mantle can select the authored
## AN_Climb_Ledge_ToMantle pose instead of the height-band mantle clip.
var _climb_crest_grace: float = 0.0
## Authored-hit-window state (RE-F-12). The blackjack KO waits for the swing's
## CombatHitbox contact instead of landing on frame 0.
var _bj_pending: Array[Dictionary] = []
## 3P takedown presentation (RE-F-11): the authored grapple plays on the real
## 3P body, which is otherwise hidden in first person, under a temporary
## third-person camera for the montage length.
var _tp_takedown_ttl: float = 0.0
var _tp_takedown_presenting: bool = false
var _tp_takedown_cam: Camera3D = null
var _mesh_root_prev_visible: bool = false
# Duration of the current auto-mantle, in seconds (RE-F-16). Resolved from the
# clip that is actually playing, so it can never drift from the animation.
var _mantle_move_sec: float = 1.0
## W5A step-up: rise committed this frame (0 when none) and the pending camera
## offset the eye still owes (eased out so a riser does not jolt the view).
var _step_rise_this_frame: float = 0.0
var _step_camera_offset: float = 0.0
## W6M step-down: grounded grace while a walked descent may re-seat.
var _step_down_grace: float = 0.0
## W7H surface resolver: authored surface under the feet (cache from the last
## downward ray) and its AudioManager pool token. A ray miss keeps the previous
## answer instead of flipping the surface under the player.
var _surface_name: String = ""
var _surface_audio: String = ""
## W7H D2 experiment knob: 0.0 ships. test_traversal_routes measures the
## shove-back of a shrunken destination query before this may ever be > 0.
var step_down_query_shrink_m: float = STEP_DOWN_QUERY_SHRINK_M
## W7H D2: a step-down must never undo a step-up. For STEP_UP_GUARD_SEC after a
## committed step-up the body can still sit a riser above the tread it came from
## (the slide has not settled), so a shrunken destination query would re-seat it
## back down and stall a climb after one step. Measured on the authored civic
## flight: without this guard the shrink stops the ascent at 0.32 m.
var _step_up_guard: float = 0.0

## M2 STILL_UNVERIFIED RE gap (needs dump): coyote + jump-buffer timers.
## No Coyote/JumpBuffer
## fields exist in the UE dumps (CharMoveComp[133] has neither); 0.10 s
## windows match the traversal feel of the authored jump. See _fresh_05 M2.
## B3-05 STILL_UNVERIFIED: re-checked live — grep Coyote in
## extracted/json/Character/Player + CXX headers = 0 hits, and the
## 28-key CharMoveComp[133] list carries neither field. Values stay
## 0.10 s as an honest unlabelled port stand-in, never authored. Closer:
## bytecode/Ghidra dump of the native jump path.
const COYOTE_SEC: float = 0.10
const JUMP_BUFFER_SEC: float = 0.10

var _coyote_t: float = 0.0
var _jump_buffer_t: float = 0.0


## C2-05-14: jump windows must not survive traversal/modal states. The
## decay/arm/fire block runs only on the main movement path, so a buffer
## armed while falling, a coyote window held at a ledge, or timers frozen
## by an early return used to fire a stale jump on landing after a
## mantle/grapple/wire/climb. Clear both on every such entry (bounded:
## one helper, called at each early-return head + climb tick).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _clear_jump_windows() -> void:
	_coyote_t = 0.0
	_jump_buffer_t = 0.0


## Horizontal steer step for the grounded/airborne lerp. Clamps the blend
## factor to [0,1] so a large delta (hitch, time-scale spike) can never
## overshoot the target velocity and reverse it; at 60 Hz physics the
## factor is 14/60 on the ground, so this is identity for shipped rates.
## Y is carried through untouched (gravity owns Y).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _steer_velocity(current: Vector3, desired: Vector3, delta: float, on_floor: bool) -> Vector3:
	var rate: float = GROUND_STEER_RATE if on_floor else GROUND_STEER_RATE * AIR_CONTROL
	var t: float = clampf(delta * rate, 0.0, 1.0)
	return Vector3(
		lerpf(current.x, desired.x, t),
		current.y,
		lerpf(current.z, desired.z, t),
	)


## W7H D5 telemetry: real landings (drop above LANDING_COALESCE_M) since spawn,
## with the drop that caused the last one. Step-down re-seats are silent and are
## never counted, so a debug overlay or a test can tell a hop from a walk.
var landing_events: int = 0
var last_landing_drop_m: float = 0.0
## Head-height lerp target without the step offset (crouch/stand base).
var _head_base_y: float = STAND_HEAD_HEIGHT
var _was_wall_climbing: bool = false
var is_wall_climbing: bool = false

# Gadgets (charges mirror BP MaxAmmo: Slithersap/MagicSlime 4, SmokeBomb 1;
# PickpocketFairy has no ammo field (infinite), Zipwire/Hotwire 4).
# See game/data/generated/gameplay/player_tools.json "sources" and
# docs/reports/tool-mechanics.md.
const SLITHERSAP_CHARGES: int = 4 # BP_MagicSlime_Tool MaxAmmo
const SLITHERSAP_AIM_DISTANCE: float = 30.0 # RETIRED (W2): invented 30 m aim teleport; projectile flies now.
const SLITHERSAP_THROW_SPEED_M_S: float = 18.0 # viewmodel throw arc; cooked dump authors NO InitialSpeed (no speed invented as authored)
const SMOKE_CHARGES: int = 1 # BP_SmokeBomb_Bomb_Tool
const PICKPOCKET_RANGE: float = 25.0 # BP_Pickpocket_Tool TargetMaxRange 2500 cm
const PICKPOCKET_CONE_DEG: float = 9.0 # TargetMaxViewAngleDeg
const PICKPOCKET_COOLDOWN: float = 0.5 # GE_Pickpocket_Cooldown
const PICKPOCKET_INFINITE_DISPLAY: int = 999 # no ammo field: never consumed; HUD has no infinity glyph
const FAIRY_SPEED: float = 4.5 # BP_PickpocketFairy_FollowActor FairySpeed 450 cm/s
const FAIRY_LIFE: float = 20.0 # FairyLifeDuration
const FAIRY_BLOCK_ANGLE_DEG: float = 30.0 # MaximumFacingAngleToBlock
const FAIRY_STEAL_RADIUS: float = 10.0 # retained: no UE source; loot the mark picks up nearby
const SlipPuddleScript := preload("res://src/interact/slip_puddle.gd")
const ThrownBottleScript := preload("res://src/interact/thrown_bottle.gd")

var charges: Dictionary = {
	"slithersap": 4,
	"smoke_bomb": 1,
	"pickpocket_fairy": 999,
	"grapple": 4,
	"bottle": 0,
	"dash": 999,
}
var pickpocket_cooldown: float = 0.0
## Authored Ability.Pickpocket.Deployed (Infinite GE): while a fairy is
## live, a second deploy is blocked even after the 0.5 s cooldown expires.
var _pickpocket_fairy_deployed: bool = false
## Lane C3 (issue #338, KF091): physically carried world prop (bottle). While
## set, secondary_action drops it ([LT] DROP / [RMB] DROP) instead of throwing
## a bottle charge, and _is_carrying() reports true (dash/dodge stay blocked).
var carried_prop: Node3D = null
var _carry_anchor: Node3D = null
var _carried_prev_parent: Node = null
var _carried_prev_layer: int = 0
var _carried_prev_mask: int = 0
## INF-H05 (#337): node-owned baton-hit flash so guard_ai's guarded call has a
## real implementation on the player (no gameplay state is touched).
var _damage_flash_light: OmniLight3D = null
var _damage_flash_tween: Tween = null
# B1 authored abilities (issue #276):
var dash_cooldown: float = 0.0
var dash_active: bool = false
var dash_timer: float = 0.0

## STILL_UNVERIFIED RE gap (05-02/03, needs dump; downgraded 2026-12-11):
## DASH_DURATION 0.2 s and DASH_SPEED_BOOST
## 8.0 m/s are INVENTED_IN_PORT / terminal-undecidable — no Duration,
## Speed or MaxEndSpeed value in the GA_Dash / BP_Dash_Tool /
## DT_GearMetadata dumps. Retained as labelled stand-in pending a GA
## ubergraph dump or Steam footage measurement (values unchanged).
const DASH_DURATION: float = 0.2
const DASH_SPEED_BOOST: float = 8.0
const DASH_COOLDOWN: float = 10.0

var dodge_cooldown: float = 0.0
var dodge_active: bool = false
var dodge_timer: float = 0.0

## Sprint Wave-3 W5 (live playthrough 2026-12-09): Shift is bound to BOTH
## `sprint` (IA_Movement_Run) and `dodge` (IA_Movement_Dodge) in the authored
## IMC_Character — and faithfully in project.godot. UE resolves the
## double-bind by Enhanced Input context; Godot fires both actions, so a
## Shift press dodged instantly before sprint could engage. Port decision
## (John 2026-12-09): tap the shared key = dodge (on release), hold past
## this window = sprint (physics already polls `sprint`). Mouse side-button
## dodge (authored ThumbMouseButton rows) has no sprint conflict and stays
## instant. Gamepad L3 shares the double-bind: L3 tap = dodge, L3 hold =
## sprint-toggle-run (RunToggle row), same rule via the sprint merge.
const DODGE_SPRINT_HOLD_SEC: float = 0.25

## -1 = no shared-key dodge press pending; otherwise seconds held so far.
var _dodge_tap_elapsed: float = -1.0
## True once a held shared-key press has crossed the window (sprint owns it).
var _dodge_tap_expired: bool = false

const DODGE_DURATION: float = 0.3
const DODGE_DISTANCE: float = 3.0
const DODGE_COOLDOWN: float = 1.0

var heightened_senses_active: bool = false
var climb_down_active: bool = false
# B2 authored stagger/combat abilities (issue #276):
var staggered: bool = false
var stagger_active: bool = false
var stagger_timer: float = 0.0
var stagger_duration: float = 0.0
var stagger_source: String = ""
var stagger_variant: String = "base"
var staggered_base_active: bool = false
var staggered_aoe_active: bool = false
var staggered_default_active: bool = false
var staggered_fall_damage_active: bool = false
var staggered_from_chain_active: bool = false

const STAGGER_DURATION_DEFAULT: float = 0.5
const STAGGER_DURATION_AOE: float = 0.4
const STAGGER_DURATION_FALL: float = 0.6
const STAGGER_DURATION_CHAIN: float = 0.3

var noise_timer: float = 0.0
var _fairy_seq: int = 0 # P1 fairy SceneTree-timer cancel: each cast bumps the seq; stale arrivals (level change, downed mid-flight, superseded cast) return silently.
var _sap_seq: int = 0 # P1 sap arm-delay guard: same stale-timer discipline as the fairy.
var _air_grapple_chains: int = 0 # P1 fall-immunity chains: consecutive airborne grapple engagements without a grounded reset.
var _fall_immunity_revoked: bool = false # set at the chain limit; cleared on grounded reset.
var _interact_hold_sec: float = -1.0 # P2 two-clock hold: physics-delta accumulation replaces wall-clock diffs (pause/slow-mo safe).
var _last_stamina_emitted: float = -1.0 # P2 per-tick signal spam: emit only on change.
var _last_disguise_emitted: float = -1.0
## W11-D authored RTPC push state (see _push_audio_rtpcs).
var _rtpc_push_accum: float = 0.0
var _last_crouch_rtpc: int = -1
var _last_disguise_active_emitted: bool = false
var _smoke_preview_accum: float = 0.0 # P2 smoke preview: 32-ray ballistic sweep throttled to PROP_SCAN_INTERVAL (was every rendered frame).
var head: Node3D
var cam: Camera3D
var ose_renderer: Node3D
var _npr_enabled: bool = false
var _snn_enabled: bool = false
var spring_arm: SpringArm3D
var col_shape: CollisionShape3D
var mesh_root: Node3D
var light_probe: Node
var level_ctrl: Node
## UI3 light-gem warm sector: world direction and 0..1 strength of the
## strongest nearby light, refreshed at ~4 Hz from the stealth probe's lights.
var light_sector_dir: Vector3 = Vector3.ZERO
var light_sector_strength: float = 0.0
var _light_sector_refresh: float = 0.0


## Port-only: Godot lifecycle glue (no UE equivalent)
func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4 | WARD_BLOCKER_LAYER
	_ensure_dash_binding()
	_input_ctx = get_node_or_null("/root/InputContext")
	_apply_tuning()
	_apply_variant_capsule()
	_build_body()
	# A fresh spawn is never downed. This also clears a stale Downed left on
	# the authored control plane by a previous run (fail-closed when the plane
	# is absent, like the per-tick RTPC pushes below).
	if AudioManager != null and AudioManager.has_method("set_state"):
		AudioManager.set_state("Player_Downed", "Normal")
		# PR #350: a fresh spawn never listens either. _toggle_heightened_senses
		# writes Listening to the global plane with no other reset, so without
		# this a respawn inherits the dead run's mix (first V press then only
		# flips the local flag; audio changes on the second press).
		AudioManager.set_state("Player_HeightenedSenses", "Normal")
	if (not OS.has_feature("headless")
			and DisplayServer.get_name() != "headless"
			and not MobileProfile.is_mobile()):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## H-M12: authored slot 5 is IA_Ability07 = key Five (keyboard-only; the dump
## carries no gamepad key for Five, so the port is keyboard-only too).
## tool_5 is now a real shared-table row (PORT_ID_FOR_IA maps IA_Ability07, whose
## shipping IMC_Character mapping carries Five with no gamepad key), so
## InputRebinder.rebind() — which validates via InputActions.row_for, not via
## InputMap.has_action — accepts it like slots 1-4. project.godot pins
## tool_1..4, so the port still registers tool_5 at runtime from the same
## table shape instead of editing the shipped input map.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _ensure_dash_binding() -> void:
	# B2-09: register the port-only manual-senses action so the touch button
	# and the toggle branch have a real action (no shipped key binds it — no
	# authored senses IA exists; HeightenedSenses is an ability and sight
	# comes from equipping Vistara, tool_4). Registered UNCONDITIONALLY w.r.t.
	# tool_5: the tool_5 guard below must not starve it (dead registration
	# made every _unhandled_input event error on the missing action).
	if not InputMap.has_action("thief_vision"):
		InputMap.add_action("thief_vision")
		InputMap.action_set_deadzone("thief_vision", 0.2)
	# B2-10(map): the generated table binds tool_5 (IA_Ability07 -> Five);
	# this fallback only fires when the generated table is missing, which is
	# exactly the fail-closed case — warn instead of silently inventing a key.
	if InputMap.has_action("tool_5"):
		return
	push_warning("[thief] tool_5 unbound: generated input table missing (no transcription fallback)")
	InputMap.add_action("tool_5")
	InputMap.action_set_deadzone("tool_5", 0.2)


## Port-only: Godot lifecycle glue (no UE equivalent)
func _exit_tree() -> void:
	# #385: clear fp surface overrides before teardown frees the instances
	# together with their fresh wrapper materials.
	if fp_tool_root != null and is_instance_valid(fp_tool_root):
		_clear_surface_overrides(fp_tool_root)
	if _fp_arm_holder != null and is_instance_valid(_fp_arm_holder):
		_clear_surface_overrides(_fp_arm_holder)
	if _fp_mat_loader != null and is_instance_valid(_fp_mat_loader):
		_fp_mat_loader.queue_free()
		_fp_mat_loader = null


## 05-43/45/46/47: gameplay-id seat table. Saved/catalog spellings bridge to
## the gameplay ids the loadout seats use (GLAMOUR<->DISGUISE per 05-47).
const _SAVE_TOOL_TO_GAMEPLAY: Dictionary = {
	"glamour": "disguise", "disguise": "disguise",
	"zipwire": "zipwire", "blackjack": "blackjack",
	"smoke_bomb": "smoke_bomb", "smoke": "smoke_bomb",
	"slithersap": "slithersap", "slither_sap": "slithersap",
	"fairy": "fairy", "pickpocket_fairy": "fairy", "pickpocket": "fairy",
	"dash": "dash",
}


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func _gameplay_tool_id(raw: String) -> String:
	return str(_SAVE_TOOL_TO_GAMEPLAY.get(raw.strip_edges().to_lower(), ""))


## Reverse bridge for ownership checks (C6-L3-03): gameplay id -> save id
## as stored in unlocked_tools (fairy -> pickpocket_fairy, disguise ->
## glamour, slithersap -> slither_sap). The old apply-path check compared
## the gameplay id against save ids, refusing legitimately owned fairy.
const _GAMEPLAY_TO_SAVE_TOOL: Dictionary = {
	"disguise": "glamour", "glamour": "glamour",
	"zipwire": "zipwire", "blackjack": "blackjack",
	"smoke_bomb": "smoke_bomb",
	"slithersap": "slither_sap", "slither_sap": "slither_sap",
	"fairy": "pickpocket_fairy", "pickpocket_fairy": "pickpocket_fairy",
	"dash": "dash", "vistara_diamond": "vistara_diamond",
}


## Ownership at the apply path (C6-L3-03): starters and free/built-in rows
## are always owned (smoke_bomb/dash thief STARTER_TOOLS; zipwire/glamour
## £0 no-gate catalog rows; blackjack unlocks.json built-in). Purchasables
## (slithersap, fairy) are owned iff their SAVE id is in the profile's
## unlocked_tools on SaveSystem.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tool_owned_at_apply(gameplay_id: String, ss: Node) -> bool:
	if gameplay_id in ["smoke_bomb", "dash", "zipwire", "blackjack", "disguise"]:
		return true
	var save_id: String = str(_GAMEPLAY_TO_SAVE_TOOL.get(gameplay_id, gameplay_id))
	var data_v: Variant = ss.get("data")
	if not (data_v is Dictionary):
		return false
	var unlocked: Variant = (data_v as Dictionary).get("unlocked_tools", [])
	return unlocked is Array and ((unlocked as Array).has(save_id) or (unlocked as Array).has(gameplay_id))


## 05-46: seats come from SaveSystem.get_loadout(thief_id).tools[0..2]
## (empty secondary allowed, per DA DefaultLoadout length 2) instead of the
## hardcoded trio; roster-validated so a stale save cannot seat an
## off-roster tool. Vistara (tools[3]) is NOT a seat — it stays an overlay.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_save_loadout_seats() -> void:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss == null or not ss.has_method("get_loadout"):
		return
	var lo: Dictionary = ss.call("get_loadout", str(GameState.thief_id)) as Dictionary
	var tools_v: Variant = lo.get("tools", [])
	if not (tools_v is Array) or (tools_v as Array).is_empty():
		return
	var tools: Array = tools_v as Array
	var primary: String = _gameplay_tool_id(str(tools[0])) if tools.size() > 0 else ""
	var seat_a: String = _gameplay_tool_id(str(tools[1])) if tools.size() > 1 else ""
	var seat_b: String = _gameplay_tool_id(str(tools[2])) if tools.size() > 2 else ""
	# C6-L3-03 (audit3_economy.md §3a): seat by CATEGORY + OWNERSHIP, not
	# roster alone. is_tool_available() accepts any rostered tool in any
	# seat, so a hand-edited/stale save could seat a Secondary as Primary
	# (smoke_bomb in tools[0]) or a Primary in a Secondary seat, and an
	# unowned purchasable (slithersap/fairy on a fresh profile) in either
	# Secondary seat. Primary is enforced by the per-thief DA
	# AvailableLoadout roster (Spider zipwire/blackjack; Chameleon
	# disguise/blackjack) — every rostered primary is a £0 no-gate row or
	# the blackjack built-in, so ownership never refuses one. Secondaries
	# must be LOADOUT_SECONDARY_TOOLS and owned (_tool_owned_at_apply).
	# A refused seat keeps the authored default preset by _apply_tuning
	# (signature Primary, smoke_bomb, empty). Vistara (tools[3]) stays an
	# overlay, never a seat.
	if primary != "":
		var roster: Array[String] = ROSTER_CHAMELEON_PRIMARY if str(GameState.thief_id) == "chameleon" else ROSTER_SPIDER_PRIMARY
		if roster.has(primary):
			_loadout_primary = primary
	if seat_a != "" and LOADOUT_SECONDARY_TOOLS.has(seat_a) and _tool_owned_at_apply(seat_a, ss):
		_loadout_secondary_a = seat_a
	if seat_b != "" and LOADOUT_SECONDARY_TOOLS.has(seat_b) and seat_b != _loadout_secondary_a \
			and _tool_owned_at_apply(seat_b, ss):
		_loadout_secondary_b = seat_b


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_tuning() -> void:
	# Sprint Wave-3 W2 (audit 05): authored per-character defaults
	# (Spider Zipwire+Smoke, Chameleon Glamour+Smoke). Moth has no authored
	# row and falls back to Spider (documented in health_block_percentages).
	if str(GameState.thief_id) == "chameleon":
		_loadout_primary = "disguise"
	else:
		_loadout_primary = "zipwire"
	_loadout_secondary_a = "smoke_bomb"
	# 05-15/46: DA DefaultLoadout is length 2 — second Secondary seat ships
	# EMPTY (authored). The forced "slithersap" here was invented; seats are
	# overridden from the saved loadout by _apply_save_loadout_seats() below.
	_loadout_secondary_b = ""
	_apply_save_loadout_seats()
	if equipped_tool == "":
		equipped_tool = _loadout_primary
	var diff_x: float = GameState.difficulty_curve_x()
	max_health = GameData.eval_curve("CT_PlayerStats", "BaseHealth", diff_x, 300.0)
	health = max_health
	# Per-thief GE stat mods (05-12/13/16): GE_Nisha_StatMods (Spider) adds
	# StaminaMax +20, Stamina +20, StaminaRegenRate +1.5; GE_Cotter_StatMods
	# (Chameleon) adds StaminaRegenRate +1.0 only. STILL_UNVERIFIED RE gap
	# (05-14, needs dump; downgraded 2026-12-11):
	# GE duration policy is terminal-unverified in the dumps, so permanence
	# is retained and no 30s expiry is invented.
	# GE_Stamina_Regen: 0.25 x StaminaRegenRate per 0.1s tick -> rate x 2.5/s.
	var _base_stamina: float = GameData.eval_curve("CT_PlayerStats", "BaseStamina", diff_x, 260.0)
	var _base_regen_rate: float = GameData.eval_curve(
		"CT_PlayerStats",
		"BaseStaminaRegenRate",
		diff_x,
		2.0,
	)
	if str(GameState.thief_id) == "spider":
		max_stamina = _base_stamina + 20.0
		stamina = max_stamina
		stamina_regen = (_base_regen_rate + 1.5) * 2.5
	elif str(GameState.thief_id) == "chameleon":
		max_stamina = _base_stamina
		stamina = max_stamina
		stamina_regen = (_base_regen_rate + 1.0) * 2.5
	else:
		max_stamina = _base_stamina
		stamina = max_stamina
		stamina_regen = _base_regen_rate * 2.5
	_load_combat_tuning()
	_load_traversal_tuning()


## Real fall/downed/health-block values from generated gameplay JSON.
## Member fallbacks are the extracted UE numbers; they apply only when the
## JSON files are missing or unreadable.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _load_combat_tuning() -> void:
	_fall_data = _read_generated_json(FALL_DAMAGE_PATH)
	_downed_data = _read_generated_json(DOWNED_PATH)
	_health_block_data = _read_generated_json(HEALTH_BLOCKS_PATH)
	_fall_safe_m = float(_fall_data.get("safe_fall_height_m", FALL_SAFE_M_FALLBACK))
	_fall_death_m = float(_fall_data.get("death_fall_height_m", FALL_DEATH_M_FALLBACK))
	_downed_duration = float(_downed_data.get("downed_duration_s", DOWNED_DURATION_FALLBACK))
	post_revive_cooldown_s = float(_downed_data.get("post_revive_cooldown_s", POST_REVIVE_COOLDOWN_FALLBACK))
	_fall_curve = _build_fall_curve()


## Issue #92: authored wall-climb gate + per-surface climb tuning from the
## generated character_movement.json (producer: tools/parse_gameplay.py).
## Member fallbacks are the extracted UE values; they apply only when the JSON
## is missing or unreadable.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _load_traversal_tuning() -> void:
	_traversal_data = _read_generated_json(CHARACTER_MOVEMENT_PATH)
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	if player.is_empty():
		push_warning("[thief] character_movement.json player row missing; mantle/ledge bindings use authored fallbacks (counted)")
	_mantle_max_height_m = float(player.get("mantle_max_height_m", MANTLE_MAX_HEIGHT_M))
	_mantle_max_angle_deg = float(player.get("mantle_max_angle_deg", MANTLE_MAX_ANGLE_DEG))
	_allow_mantle_from_crouch = bool(player.get("allow_mantle_from_crouch", true))
	_ledge_climb_max_m = float(player.get("ledge_climb_height_max_m", 2.5))
	_wall_climb_accel_m_s2 = float(player.get("wall_climb_accel_m_s2", WALL_CLIMB_ACCEL))
	_load_wire_tuning()


## C4 (B3-17): authored zipwire bindings from generated player_tools.json
## (DA_StandardToolSettings Hotwire Range 2000 / Speed 2300; BP_Hotwire_Tool
## MaxAmmo 4) plus the CT_WireLength rank datum (rank pinned 0, see
## wire_length_rank) and arrival_threshold_m (HotwireArrivalThreshold).
## Fallbacks are the same extracted constants; a missing row warns
## (counted fallback, never silent).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _load_wire_tuning() -> void:
	_wire_data = _read_generated_json(PLAYER_TOOLS_PATH)
	var zw: Dictionary = (_wire_data.get("zipwire", {}) as Dictionary) if _wire_data is Dictionary else {}
	if zw.is_empty():
		push_warning("[thief] player_tools.json zipwire row missing; wire bindings use authored fallbacks (counted)")
	_wire_range_m = float(zw.get("range_m", WIRE_RANGE))
	_wire_pull_speed_m_s = float(zw.get("pull_speed_m_s", WIRE_PULL_SPEED))
	_wire_max_charges = float(zw.get("charges", GRAPPLE_MAX_CHARGES))
	_wire_arrival_threshold_m = float(zw.get("arrival_threshold_m", GRAPPLE_ARRIVE_DIST))
	_wire_length_m = wire_length_for_rank(wire_length_rank)
	if charges.has("grapple"):
		charges["grapple"] = int(_wire_max_charges)


## CT_WireLength rank curve (extracted CT_WireLength.json: Keys
## (0.0->1000.0), (2.0->1600.0) cm, RCIM_Linear, RCCE_Constant clamp on both
## ends, so rank>=2 pins at 16.0 m). Rank is the authored curve time axis.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func wire_length_for_rank(rank: int) -> float:
	if GameData == null:
		return 10.0
	var cm: float = GameData.eval_curve("CT_WireLength", "WireLength", float(maxi(rank, 0)), 1000.0)
	return cm / 100.0
	_bind_character_movement(_traversal_data.get("player", {}) as Dictionary)


## B3-02/B3-04: authored movement exports bound from the generated
## character_movement.json `player` row where a row exists; missing rows
## keep the authored literal fallback and count once in
## `_movement_binding_fallbacks` with a warning (never silent drift).
## One stale-row guard: a `gravity_m_s2` of 9.8 is the pre-normalize
## producer value contradicted by DefaultEngine.ini:654 (-1500 cm/s^2),
## so it falls back to the authored 15.0 (counted) until `make normalize`
## regenerates the row at merge.
## Steam: UTATCharactersMetadata (TAT.hpp:8858); DA_CharactersMetadata LoadoutSlotBlocks
## (extracted/json/Character/Player/DA_CharactersMetadata.json)
func _bind_character_movement(row: Dictionary) -> void:
	_movement_binding_fallbacks = 0
	walk_speed = _bound_float(row, "max_walk_m_s", walk_speed)
	crouch_speed = _bound_float(row, "max_walk_crouched_m_s", crouch_speed)
	jump_velocity = _bound_float(row, "jump_z_velocity_m_s", jump_velocity)
	_sprint_inc_base_m_s = _bound_float(row, "sprint_increment_base_m_s", _sprint_inc_base_m_s)
	_sprint_inc_fwd_m_s = _bound_float(row, "sprint_increment_forward_m_s", _sprint_inc_fwd_m_s)
	# B3-03 STILL_UNVERIFIED semantics: SprintSpeedIncrementBase /
	# SprintSpeedIncrementForward values (90.0 each) are dump-proven
	# (BP_Player_Base.json:10686-10687), but whether sprint =
	# walk + base + forward in every direction vs forward-only is
	# unproven — no bytecode/live read in the dumps proves the sum
	# (V5). The applied sprint_speed (5.4) is UNCHANGED pending native
	# evidence; closer: bytecode/Ghidra or a live read of the sprint path.
	sprint_speed = _bound_float(row, "sprint_speed_m_s", sprint_speed)
	_velocity_fov_min_cm_s = _bound_float(
			row, "velocity_fov_min_cm_s", _velocity_fov_min_cm_s)
	var grav_v: Variant = row.get("gravity_m_s2")
	if grav_v is int or grav_v is float:
		if is_equal_approx(float(grav_v), 9.8):
			gravity = 15.0
			_movement_binding_fallbacks += 1
			push_warning("[thief] character_movement gravity_m_s2=9.8 is stale (DefaultEngine.ini:654 -1500); using authored 15.0 until normalize")
		else:
			gravity = float(grav_v)
	else:
		_movement_binding_fallbacks += 1
		push_warning("[thief] character_movement gravity_m_s2 missing; using authored fallback %.4f" % gravity)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _bound_float(row: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = row.get(key)
	if v is int or v is float:
		return float(v)
	_movement_binding_fallbacks += 1
	push_warning("[thief] character_movement %s missing; using authored fallback %.4f" % [key, fallback])
	return fallback


## B3-02: per-variant authored capsule/eye authority from the dumps.
## Spider (BP_Player_Thief_Spider.json[1]/[2]): CapsuleHalfHeight 89.0 cm,
## BaseEyeHeight 77.875, CrouchedEyeHeight 38.875 -> stand head
## 0.89+0.77875 = 1.66875, crouch head 0.50+0.38875 = 0.88875.
## Chameleon (BP_Player_Thief_Chameleon.json): NO capsule/eye override
## (empty CollisionCylinder/CharMoveComp) -> inherits Base
## (BP_Player_Base.json[2]/[3]): half-height 91.0 cm, eyes 79.625/38.625
## -> stand head 0.91+0.79625 = 1.70625, crouch head 0.50+0.38625 =
## 0.88625. Any other thief id has no authored row: Spider fallback +
## STILL_UNVERIFIED warning, never invented dims.
## Steam: BP_Player_Thief_Spider/Base capsule+eye authority (extracted/json/Character/Player/)
## — per-variant authored values port-side
func _variant_capsule_params() -> Dictionary:
	match str(GameState.thief_id):
		"spider":
			return {
				"half_height_m": 0.89,
				"radius_m": 0.32,
				"stand_head_m": 1.66875,
				"crouch_head_m": 0.88875,
			}
		"chameleon":
			return {
				"half_height_m": 0.91,
				"radius_m": 0.32,
				"stand_head_m": 1.70625,
				"crouch_head_m": 0.88625,
			}
	push_warning("[thief] STILL_UNVERIFIED capsule for thief_id=%s; using Spider authority" % str(GameState.thief_id))
	return {
		"half_height_m": 0.89,
		"radius_m": 0.32,
		"stand_head_m": 1.66875,
		"crouch_head_m": 0.88875,
	}


## Steam: BP_Player_Thief_Spider/Base capsule+eye authority (extracted/json/Character/Player/)
## — per-variant authored values port-side
func _apply_variant_capsule() -> void:
	var p: Dictionary = _variant_capsule_params()
	_capsule_half_height_m = float(p.get("half_height_m", CAPSULE_HALF_HEIGHT_M))
	_capsule_radius_m = float(p.get("radius_m", CAPSULE_RADIUS_M))
	_stand_head_m = float(p.get("stand_head_m", STAND_HEAD_HEIGHT))
	_crouch_head_h = float(p.get("crouch_head_m", CROUCH_HEAD_HEIGHT))
	_head_base_y = _stand_head_m


## Lower-case, punctuation-free form (mirrors SurfaceResolver._norm so gate
## evidence and the authored allow-list compare on the same terms).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func _norm_token(text: String) -> String:
	var out: String = ""
	for ch: String in text.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## True when the authored gate allows climbing at all (CharMoveComp
## _allowWallClimbOnlyOnSomeSurfaces; authored true, JSON wins when present).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _wall_climb_only_on_surfaces() -> bool:
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	return bool(player.get("wall_climb_only_on_some_surfaces", WALL_CLIMB_ONLY_ON_SURFACES_FALLBACK))


## Normalized allow-list: authored raw SurfaceTypeNN keys plus resolved surface
## names (JSON wall_climbable_surfaces + wall_climbable_surface_names, else the
## authored fallbacks). E2E tags climb walls with the raw key ("SurfaceType12")
## while shipped meshes resolve by name ("Lattice"); both must pass.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _wall_climb_allowed_norms() -> Array:
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	var raw_v: Variant = player.get("wall_climbable_surfaces", WALL_CLIMBABLE_SURFACES_FALLBACK)
	var names_v: Variant = player.get("wall_climbable_surface_names", WALL_CLIMBABLE_NAMES_FALLBACK)
	var raw: Array = raw_v if raw_v is Array else WALL_CLIMBABLE_SURFACES_FALLBACK
	var names: Array = names_v if names_v is Array else WALL_CLIMBABLE_NAMES_FALLBACK
	var out: Array = []
	for v: Variant in raw + names:
		var n: String = _norm_token(str(v))
		if n != "" and not out.has(n):
			out.append(n)
	return out


## Every surface evidence string for a wall ray hit: the resolved surface plus
## the raw override metas and mesh/material names behind it (raw "SurfaceType12"
## never resolves through SurfaceResolver, so the raw form must be evidence too).
## Steam: ATATCharacter climb-material hook (TAT.hpp:4658) — evidence gather port-side
## evidence gather port-side
func _wall_climb_evidence(hit: Dictionary) -> Array:
	var evidence: Array = []
	var detail: Dictionary = SurfaceResolver.surface_detail_for_hit(hit)
	var resolved: String = str(detail.get("surface", ""))
	if resolved != "":
		evidence.append(resolved)
	var collider_v: Variant = hit.get("collider")
	var nodes: Array = []
	if collider_v is Node:
		nodes.append(collider_v)
		var co: CollisionObject3D = collider_v as CollisionObject3D
		if co != null:
			var idx: int = int(hit.get("shape", -1))
			if idx >= 0:
				var owner_id: int = co.shape_find_owner(idx)
				if owner_id >= 0:
					var owner_obj: Object = co.shape_owner_get_owner(owner_id)
					if owner_obj is Node:
						nodes.append(owner_obj)
	for n_v: Variant in nodes:
		var n: Node = n_v as Node
		for key_v: Variant in SurfaceResolver.OVERRIDE_META_KEYS:
			var key: String = str(key_v)
			if n.has_meta(key):
				var mv: Variant = n.get_meta(key)
				if mv is String or mv is StringName:
					evidence.append(str(mv))
		for nm_v: Variant in SurfaceResolver.names_from_node(n):
			evidence.append(str(nm_v))
	for e_v: Variant in evidence.duplicate():
		var canon: String = SurfaceResolver.surface_from_name(str(e_v))
		if canon != "":
			evidence.append(canon)
	return evidence


## Issue #92 Defect1: the resolved wall-face surface (or a raw SurfaceTypeNN
## tag, or a climbable mesh name) must be in the authored climbable set.
## Stone/MetalSheet/Glass/Wood walls are not climbable, whatever the wish input.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _wall_climb_surface_allowed(hit: Dictionary) -> bool:
	if not _wall_climb_only_on_surfaces():
		return true
	var allowed: Array = _wall_climb_allowed_norms()
	if allowed.is_empty():
		return false
	for e_v: Variant in _wall_climb_evidence(hit):
		if allowed.has(_norm_token(str(e_v))):
			return true
	return false


## Resolved surface name for per-surface climb-speed lookup ("Ivy", "Lattice",
## "ClimbablePipe", ...). The authored allow-list pairs each raw
## physmat key with its resolved name via wall_climbable_surface_names
## (character_movement.json: SurfaceType12 -> Lattice, /13 -> Ivy,
## /24 -> ClimbablePipe); a raw-tagged hit (raw "SurfaceType12" evidence
## never resolves through SurfaceResolver, which answers Stone) must map
## back to its authored name so the scramble lookup finds the override row
## instead of silently taking the base 1.0 m/s / 0.25 s settings. Falls back
## to the stone default when unknown.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _wall_climb_surface_name(hit: Dictionary) -> String:
	var resolved: String = SurfaceResolver.surface_for_hit(hit)
	if resolved != "Stone":
		return resolved
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	var raw_v: Variant = player.get("wall_climbable_surfaces", WALL_CLIMBABLE_SURFACES_FALLBACK)
	var names_v: Variant = player.get("wall_climbable_surface_names", WALL_CLIMBABLE_NAMES_FALLBACK)
	var raw: Array = raw_v if raw_v is Array else WALL_CLIMBABLE_SURFACES_FALLBACK
	var names: Array = names_v if names_v is Array else WALL_CLIMBABLE_NAMES_FALLBACK
	for e_v: Variant in _wall_climb_evidence(hit):
		var norm: String = _norm_token(str(e_v))
		for i: int in range(raw.size()):
			if i < names.size() and _norm_token(str(raw[i])) == norm:
				return str(names[i])
	return resolved


## Authored scramble settings for a resolved surface name (Cycle-4 consumer
## for producer rows `scramble` / `surface_scramble_by_name` in
## character_movement.json): base `_scrambleSettings` (100 cm/s, 0.25 s,
## MaxAngleFacing 40), overridden by `_surfaceScrambleSettingOverrides`
## (Lattice/ST12 250 cm/s for 120 s; Ivy/ST13 125 cm/s for 120 s). Only
## surfaces the gate admits climb at all; this never widens the gate.
## Steam: UTATCharacterMovement (TAT.hpp:8803) — scramble settings port-side
func _scramble_settings(surface: String) -> Dictionary:
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	var base_v: Variant = player.get("scramble", {})
	var base: Dictionary = base_v if base_v is Dictionary else {}
	# C4 (B3-13): carry the FULL authored row (ceiling/pitch/expiry/velocity
	# windows/boost/jump), not just speed/duration/angle. Base row first,
	# surface override wins; fallback dict supplies the extracted rows when
	# the generated JSON is absent.
	var out: Dictionary = {}
	for k_v: Variant in base.keys():
		out[k_v] = base[k_v]
	var by_name_v: Variant = player.get("surface_scramble_by_name", {})
	var by_name: Dictionary = by_name_v if by_name_v is Dictionary else {}
	var rec_v: Variant = by_name.get(surface, {})
	var rec: Dictionary = rec_v if rec_v is Dictionary else {}
	if rec.is_empty():
		var fb_v: Variant = SCRAMBLE_SURFACE_FALLBACK.get(surface, {})
		var fb: Dictionary = fb_v if fb_v is Dictionary else {}
		if not fb.is_empty():
			rec = fb
	for k_v: Variant in rec.keys():
		out[k_v] = rec[k_v]
	if not out.has("scramble_speed_m_s"):
		out["scramble_speed_m_s"] = SCRAMBLE_SPEED_FALLBACK_M_S
	if not out.has("duration_s"):
		out["duration_s"] = SCRAMBLE_DURATION_FALLBACK_S
	if not out.has("max_angle_facing_deg"):
		out["max_angle_facing_deg"] = SCRAMBLE_MAX_ANGLE_FACING_FALLBACK_DEG
	return out


## Dash + sustained climb speeds datum for a resolved surface name. Base is
## the authored 250 cm/s dash for the authored 0.1 s window; only surfaces
## with an authored _surfaceWallClimbSettingOverrides entry (shipped: Ivy
## 125 cm/s) carry a sustained speed. C4 (B3-12): for override surfaces this
## datum DRIVES the climb velocity (dash speed in the dash window, sustained
## face after); other surfaces keep the `_scramble_settings()` path.
## Steam: ATATCharacter _defaultClimbStaminaBurnPerSecond (TAT.hpp:4601) — climb speeds port-side
func _wall_climb_speeds(surface: String) -> Dictionary:
	var player: Dictionary = (_traversal_data.get("player", {}) as Dictionary) if _traversal_data is Dictionary else {}
	var by_name_v: Variant = player.get("surface_wall_climb_by_name", {})
	var by_name: Dictionary = by_name_v if by_name_v is Dictionary else {}
	var rec_v: Variant = by_name.get(surface, {})
	var rec: Dictionary = rec_v if rec_v is Dictionary else {}
	if rec.is_empty():
		var fb_v: Variant = WALL_CLIMB_SURFACE_FALLBACK.get(surface, {})
		var fb: Dictionary = fb_v if fb_v is Dictionary else {}
		if not fb.is_empty():
			rec = fb
	var dash_speed: float = WALL_CLIMB_SPEED
	var dash_dur: float = WALL_CLIMB_DASH_DURATION_FALLBACK
	if player.has("wall_climb_speed_m_s"):
		dash_speed = float(player.get("wall_climb_speed_m_s", WALL_CLIMB_SPEED))
	if player.has("wall_climb_dash_duration_s"):
		dash_dur = float(player.get("wall_climb_dash_duration_s", WALL_CLIMB_DASH_DURATION_FALLBACK))
	var sustained: float = -1.0
	if not rec.is_empty():
		dash_speed = float(rec.get("dash_speed_m_s", dash_speed))
		dash_dur = float(rec.get("dash_duration_s", dash_dur))
		sustained = float(rec.get("sustained_speed_m_s", rec.get("wall_climb_speed_m_s", -1.0)))
	return {
		"dash_speed_m_s": dash_speed,
		"dash_duration_s": dash_dur,
		"sustained_speed_m_s": sustained,
	}


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func _read_generated_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		return data
	return {}


## Godot Curve (cubic interpolation) built from the three real
## Curve_FallingDamage keys, tangents included for the UE RCIM_Cubic shape.
## Steam: Curve_FallingDamage 3-key curve (generated fall data) — curve build port-side
func _build_fall_curve() -> Curve:
	var c := Curve.new()
	c.bake_resolution = 64
	var keys: Array = _fall_data.get("curve_keys", [])
	if keys.size() == 3:
		for k: Variant in keys:
			var kd: Dictionary = k
			var t: float = float(kd.get("time", 0.0))
			var v: float = float(kd.get("value", 0.0))
			var lt: float = float(kd.get("arrive_tangent", 0.0))
			var rt: float = float(kd.get("leave_tangent", 0.0))
			c.add_point(Vector2(t, v), lt, rt, Curve.TANGENT_FREE, Curve.TANGENT_FREE)
	else:
		c.add_point(Vector2(0.0, 0.0), 0.0, 0.0, Curve.TANGENT_FREE, Curve.TANGENT_FREE)
		c.add_point(Vector2(0.7, 0.4), 1.2960153, 1.2960153, Curve.TANGENT_FREE, Curve.TANGENT_FREE)
		c.add_point(
			Vector2(1.0, 1.0),
			0.05426467,
			0.05426467,
			Curve.TANGENT_FREE,
			Curve.TANGENT_FREE,
		)
	return c


## Damage for a vertical fall of drop_m meters: 0 at/below the safe height,
## max_health at/above the death height, and the real 3-key curve as a
## fraction of max_health in between.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func fall_damage_for_drop(drop_m: float) -> float:
	if _fall_curve == null:
		_load_combat_tuning()
	if drop_m <= _fall_safe_m:
		return 0.0
	if drop_m >= _fall_death_m:
		return max_health
	var t: float = clampf((drop_m - _fall_safe_m) / (_fall_death_m - _fall_safe_m), 0.0, 1.0)
	var frac: float = clampf(_fall_curve.sample(t), 0.0, 1.0)
	return frac * max_health


## Landing damage gate. Assumption (no UE source found for immunity): the
## zipwire winch controls descent while grappling, so it takes no fall
## damage; the peak tracker is refreshed instead so no drop accumulates
## across those states.
## P1 fall-immunity chains: the immunity above is per-engagement. Consecutive
## airborne re-engagements without a grounded reset (release-at-apex +
## re-grapple) revoke it at the chain limit (UE path: none authored; retained
## tuning AIR_GRAPPLE_CHAIN_LIMIT, fail-loud below).
const AIR_GRAPPLE_CHAIN_LIMIT: int = 2


## P1 fall-immunity chains: counts consecutive airborne immune-engagement
## starts (grapple fire) without a grounded reset. Starting
## link 3+ revokes the immunity so release-at-apex + re-grapple loops pay
## normal fall damage (UE path: none authored; retained tuning, fail-loud).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _note_air_link_start() -> void:
	if is_on_floor():
		_air_grapple_chains = 1
		_fall_immunity_revoked = false
		return
	_air_grapple_chains += 1
	if _air_grapple_chains > AIR_GRAPPLE_CHAIN_LIMIT:
		_fall_immunity_revoked = true
		push_warning(
			"[thief] fall immunity revoked: ",
			_air_grapple_chains,
			" consecutive air links (UE path: none; retained tuning AIR_GRAPPLE_CHAIN_LIMIT=",
			AIR_GRAPPLE_CHAIN_LIMIT,
			")",
		)


## Steam: Curve_FallingDamage via fall_damage_for_drop (generated fall data) — apply port-side
func _apply_fall_damage(drop_m: float) -> float:
	# H-M13: honor the climb-down immunity metadata. _try_climb_down sets
	# fall_immunity for the controlled descent; without this read the flag was
	# write-only and descents paid full fall damage.
	if ((is_grappling or is_wire_hanging or has_meta("fall_immunity"))
			and not _fall_immunity_revoked):
		return 0.0
	if _fall_immunity_revoked:
		push_warning(
			"[thief] fall immunity revoked after ",
			_air_grapple_chains,
			" chained air engagements (no UE immunity chain source; retained tuning AIR_GRAPPLE_CHAIN_LIMIT=",
			AIR_GRAPPLE_CHAIN_LIMIT,
			")",
		)
	var dmg: float = fall_damage_for_drop(drop_m)
	if dmg > 0.0:
		take_damage(dmg, "fall")
	return dmg


## Tracks the airborne peak and converts the air->floor transition into a
## fall-damage event. Call at the top of _physics_process (is_on_floor
## reflects the previous frame's move_and_slide).
## W7H D5: a drop at or below LANDING_COALESCE_M is a walked descent (a walked
## riser re-seats one frame late, because is_on_floor() still reflects the
## pre-seat move_and_slide). Those transitions stay silent — no jump_land pose,
## no airborne viewmodel — while a real fall still plays the landing and takes
## fall damage.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _track_fall_state() -> void:
	var on_floor_now: bool = is_on_floor()
	_fp_airborne = not on_floor_now
	if on_floor_now and not _was_on_floor:
		var drop_m: float = _fall_peak_y - global_position.y
		if drop_m > LANDING_COALESCE_M:
			landing_events += 1
			last_landing_drop_m = drop_m
			_apply_fall_damage(drop_m)
			_fp_play_action("jump_land")
		else:
			_fp_airborne = false
	if on_floor_now:
		_fall_peak_y = global_position.y
		if not is_grappling and not is_wire_hanging:
			_air_grapple_chains = 0
			_fall_immunity_revoked = false
		_end_climb_down() # H-M13: a landing ends the controlled descent.
	else:
		if is_grappling or is_wire_hanging:
			_fall_peak_y = global_position.y
		else:
			_fall_peak_y = maxf(_fall_peak_y, global_position.y)
	_was_on_floor = on_floor_now


## False while downed or while a modal owns input (lockpick, map, letter, ping,
## clue reader): movement, sprint, abilities, tools and interact are blocked,
## but camera look stays live unless the modal also disables look
## (ThiefCharacter._unhandled_input).
## The authored GA_Lockpick disables Movement/Look/Interaction/ToolEquipping via
## four Status.* tags; InputContext carries that set (RE-H-11). The parchment
## clue reader (INF-M05) is queried directly through the existing HUD method
## because InputContext has no clue-reader modal binding yet.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func can_act() -> bool:
	if is_downed:
		return false
	if staggered or stagger_active:
		return false
	if _is_gameplay_modal_open():
		return false
	return true


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _is_gameplay_modal_open() -> bool:
	var hud_node: Node = _find_hud()
	if (hud_node != null
			and hud_node.has_method("is_clue_reader_open")
			and bool(hud_node.call("is_clue_reader_open"))):
		return true
	if (_input_ctx != null
			and _input_ctx.has_method("blocks_gameplay")
			and bool(_input_ctx.call("blocks_gameplay"))):
		return true
	return false


## Resolve the live HUD (mission-owned first, then the "hud" group) without
## creating a hard dependency on the HUD script; null outside the tree.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _find_hud() -> Node:
	if not is_inside_tree():
		return null
	var tree: SceneTree = get_tree()
	var mission: Node = tree.get_first_node_in_group("mission")
	if mission != null:
		var h_v: Variant = mission.get("hud")
		if h_v is Node and is_instance_valid(h_v as Node):
			return h_v as Node
	var h_group: Node = tree.get_first_node_in_group("hud")
	if h_group != null and is_instance_valid(h_group):
		return h_group
	return null


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func downed_remaining() -> float:
	if not is_downed:
		return 0.0
	return downed_timer


## Health-block split for the current thief (Spider 4x25, Chameleon
## 30/30/20/20). Moth has no extracted row and falls back to Spider;
## documented assumption, not a UE value.
## Steam: ATATCharacter HealthBlockPercentages (TAT.hpp:4594); GetHealthBarBlocks (TAT.hpp:4634)
func health_block_percentages() -> Array:
	var picked: Array = []
	var blocks: Variant = _health_block_data.get("blocks", {})
	if blocks is Dictionary:
		if (blocks as Dictionary).has(str(GameState.thief_id)):
			picked = Array((blocks as Dictionary)[str(GameState.thief_id)])
		elif (blocks as Dictionary).has("spider"):
			picked = Array((blocks as Dictionary)["spider"])
	var out: Array = []
	for v: Variant in picked:
		out.append(int(v))
	if out.is_empty():
		return HEALTH_BLOCKS_FALLBACK.duplicate()
	return out


## Steam: ATATCharacter DownedTemporaryEffect (TAT.hpp:4580) — downed entry port-side
func _enter_downed() -> void:
	if is_downed:
		return
	is_downed = true
	# H-L05: a KO must not inherit a combat stagger or a partial interaction
	# hold. `can_act()` returns false while `staggered or stagger_active`, so a
	# revived player could stay locked out; `_interact_hold_sec` could complete
	# an interaction started before the KO. Clear the full stagger state (timer
	# + variant flags) and the hold clock.
	end_stagger()
	_interact_hold_ms = -1
	_interact_hold_sec = -1.0
	_hold_target = null
	_hold_required_sec = 0.0
	interact_hold_progress = 0.0
	# STILL_UNVERIFIED RE gap #338 (needs dump; downgraded 2026-12-11): a held
	# prop cannot ride the KO presentation; drop it. Closer: KO-presentation
	# held-prop carry dump/footage pin.
	if carried_prop != null:
		drop_carried_prop()
	downed_timer = _downed_duration
	_downed_fired = false
	is_sprinting = false
	is_grappling = false
	_exit_wire_states()
	_bj_pending.clear() # a queued KO must not land after the player is down/captured
	_tp_takedown_stop() # P2: the attacker montage kept playing over the KO loop; stop it on downed.
	_start_downed_presentation()
	downed_started.emit(_downed_duration)
	# The authored `Player_Downed` state tracks the real downed flag (fail-closed
	# when the control plane is absent, like the per-tick RTPC pushes).
	if AudioManager != null and AudioManager.has_method("set_state"):
		AudioManager.set_state("Player_Downed", "Downed")


## Steam: ATATCharacter DownedTemporaryEffect (TAT.hpp:4580) — downed tick port-side
func _tick_downed(delta: float) -> void:
	if not is_downed or _downed_fired:
		return
	downed_timer = maxf(0.0, downed_timer - delta)
	if downed_timer <= 0.0:
		_downed_fired = true
		downed.emit()


## Steam: ATATCharacter DownedTemporaryEffect (TAT.hpp:4580) — post-revive tick port-side
func _tick_post_revive(delta: float) -> void:
	if post_revive_ttl > 0.0:
		post_revive_ttl = maxf(0.0, post_revive_ttl - delta)


## Revive restores the authored post-revive attribute set
## `GE_SetPlayerAttributesAfterRecoverFromDowned`: Override Health to
## 0.3 x HealthMax and Override Stamina to 0.3 x StaminaMax (extracted
## GE_SetPlayerAttributesAfterRecoverFromDowned.json, ModifierOp Override,
## AttributeBased Coefficient 0.3 on both). This helper's only shipped
## caller is the safe-room respawn in mission_controller.try_respawn();
## the guard ally wake-up (guard_ai._update_ally_wakeup) revives KO'd
## guards via wake_up_from_ko() and never calls player revive(), so there
## is no ally-vs-respawn distinction on this path. Also starts the real
## post-revive cooldown value.
const REVIVE_MAX_FRACTION: float = 0.3 ## GE_SetPlayerAttributesAfterRecoverFromDowned coefficient.

## Swarm #45: authored downed presentation — 3P body visible under a temp
## elevated camera (KF054/KF055 detached framing), AN_Knockdown_Prone fall
## then crawl-idle hold. STILL_UNVERIFIED RE gap (needs dump; downgraded
## 2026-12-11): exact camera offset/orbit and the
## prone-vs-crawl hold are ambiguous in the dump (frames prove the result,
## not the driver); clip choice is the authored Base set. Closer:
## AN_Knockdown_Prone/KF054-KF055 camera-driver dump.
var _downed_presenting: bool = false
var _down_yaw_deg: float = 0.0
var _down_pitch_deg: float = 28.0
var _downed_portal: MeshInstance3D = null
var _downed_prev_visible: bool = false


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _start_downed_presentation() -> void:
	if _downed_presenting:
		return
	_downed_presenting = true
	var skel := _tp_crank_body_skel()
	if skel != null:
		var host := skel.get_parent() as Node
		if host != null:
			var player := host.get_node_or_null("TPDownedPlayer") as AnimationPlayer
			if player == null:
				player = AnimationPlayer.new()
				player.name = "TPDownedPlayer"
				host.add_child(player)
				player.root_node = player.get_path_to(host)
			var lib = ThiefAnimLib.new()
			if lib.setup("club", skel):
				var clip_name: String = str(lib.ensure_tp_knockdown_clip(player, "knockdown_prone_3p"))
				if clip_name != "" and player.has_animation(clip_name):
					player.play(clip_name, 0.15)
	if mesh_root != null and is_instance_valid(mesh_root):
		_downed_prev_visible = mesh_root.visible
		mesh_root.visible = true
	if fp_rig != null and is_instance_valid(fp_rig):
		fp_rig.visible = false
	# Temp elevated camera behind/above the body (KF054 framing), reusing the
	# takedown camera node shape.
	if _tp_takedown_cam == null or not is_instance_valid(_tp_takedown_cam):
		_tp_takedown_cam = Camera3D.new()
		_tp_takedown_cam.name = "DownedCam"
		_tp_takedown_cam.fov = 62.0
		_tp_takedown_cam.top_level = true
		add_child(_tp_takedown_cam)
	var back: Vector3 = global_transform.basis.z
	back.y = 0.0
	if back.length() < 0.05:
		back = Vector3.BACK
	back = back.normalized()
	_tp_takedown_cam.global_position = global_position + back * 3.2 + Vector3.UP * 1.9
	_tp_takedown_cam.look_at(global_position + Vector3.UP * 0.4)
	if cam != null and is_instance_valid(cam):
		cam.current = false
	_tp_takedown_cam.current = true
	# NOTE: deliberately NOT _tp_takedown_presenting — its TTL tick would
	# restore/free this camera on the first frame. _downed_presenting owns
	# the lifecycle; revive() stops it.


## DownedCam orbit placement (W2): elevated detached spectator over the
## prone body; yaw/pitch from live look input (KF054/KF055).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_downed_cam() -> void:
	if _tp_takedown_cam == null or not is_instance_valid(_tp_takedown_cam):
		return
	var yaw_r: float = deg_to_rad(_down_yaw_deg)
	var pitch_r: float = deg_to_rad(_down_pitch_deg)
	var dist: float = 3.8
	var off: Vector3 = Vector3(
		sin(yaw_r) * cos(pitch_r),
		sin(pitch_r),
		cos(yaw_r) * cos(pitch_r),
	) * dist
	_tp_takedown_cam.global_position = global_position + off + Vector3.UP * 0.4
	_tp_takedown_cam.look_at(global_position + Vector3.UP * 0.4)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _stop_downed_presentation() -> void:
	if not _downed_presenting:
		return
	_downed_presenting = false
	_tp_takedown_presenting = false
	if _downed_portal != null and is_instance_valid(_downed_portal):
		_downed_portal.queue_free()
		_downed_portal = null
	if _tp_takedown_cam != null and is_instance_valid(_tp_takedown_cam):
		_tp_takedown_cam.current = false
		_tp_takedown_cam.queue_free()
		_tp_takedown_cam = null
	if cam != null and is_instance_valid(cam):
		cam.current = true
	if mesh_root != null and is_instance_valid(mesh_root):
		mesh_root.visible = _downed_prev_visible
	if fp_rig != null and is_instance_valid(fp_rig):
		fp_rig.visible = true


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func revive() -> void:
	_stop_downed_presentation()
	# #45: a revive/respawn starts level. The camera pitch lives on the head
	# node and the KO teleport carried residual velocity; leaving either in
	# place spawned the player pitched at the floor (A3/A4 respawn frames).
	if head != null and is_instance_valid(head):
		head.rotation.x = 0.0
	velocity = Vector3.ZERO
	is_downed = false
	downed_timer = 0.0
	_downed_fired = false
	health = REVIVE_MAX_FRACTION * max_health
	stamina = REVIVE_MAX_FRACTION * max_stamina
	health_changed.emit(health, max_health)
	stamina_changed.emit(stamina, max_stamina)
	post_revive_ttl = post_revive_cooldown_s
	revived.emit() # P2 hygiene: downed-cleared counterpart to downed_started/downed.
	# Help-up clears the authored downed state (same fail-closed guard as above).
	if AudioManager != null and AudioManager.has_method("set_state"):
		AudioManager.set_state("Player_Downed", "Normal")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_body() -> void:
	col_shape = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	# Authored per-variant capsule (B3-02): Spider half-height 89 cm /
	# Chameleon-Base 91 cm, radius 32 cm (centre y = half-height, origin at
	# the feet) per `_apply_variant_capsule` above.
	cap.radius = _capsule_radius_m
	cap.height = _capsule_half_height_m * 2.0
	col_shape.shape = cap
	col_shape.position = Vector3(0, _capsule_half_height_m, 0)
	add_child(col_shape)
	floor_max_angle = deg_to_rad(FLOOR_MAX_ANGLE_DEG)
	floor_snap_length = FLOOR_SNAP_LENGTH
	floor_block_on_wall = true
	floor_constant_speed = true

	mesh_root = Node3D.new()
	add_child(mesh_root)
	# Real 3P body (BP_Player_Thief_Spider Mesh3P_Body/Mesh3P_Head):
	# SK_ThiefNisha_Dyn__Body_NoPostProcABP + SK_ThiefNisha_Dyn__Head.
	# Any load failure falls back to the procedural capsule below so there is
	# no regression on machines without the assets.
	var loaded_3p: bool = false
	for glb_path in [THIEF_3P_BODY_GLB, THIEF_3P_HEAD_GLB]:
		var packed_3p: PackedScene = ResourceLoader.load(glb_path) as PackedScene
		if packed_3p == null:
			continue
		var inst_3p: Node = packed_3p.instantiate()
		inst_3p.rotation_degrees.y = 180.0
		mesh_root.add_child(inst_3p)
		loaded_3p = true
	if loaded_3p:
		mesh_3p_glb = THIEF_3P_BODY_GLB
	else:
		var body_mi: MeshInstance3D = MeshInstance3D.new()
		var body_mesh: CapsuleMesh = CapsuleMesh.new()
		body_mesh.radius = 0.32
		body_mesh.height = 1.65
		body_mi.mesh = body_mesh
		body_mi.position = Vector3(0, 0.85, 0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		match GameState.thief_id:
			"spider": mat.albedo_color = Color(0.18, 0.22, 0.34)
			"chameleon": mat.albedo_color = Color(0.16, 0.32, 0.24)
			_: mat.albedo_color = Color(0.28, 0.2, 0.36)
		body_mi.material_override = mat
		mesh_root.add_child(body_mi)

	mesh_root.visible = false

	head = Node3D.new()
	head.position = Vector3(0, _stand_head_m, 0)
	add_child(head)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 0.0
	spring_arm.position = Vector3.ZERO
	head.add_child(spring_arm)

	cam = Camera3D.new()
	apply_saved_settings(true)
	cam.fov = base_fov
	cam.current = true
	spring_arm.add_child(cam)
	_build_first_person_rig()
	# C1 renderer: camera-child graph effect, off by default (authored
	# MPC_Painterly EffectIntensity 0). F6/F7 toggle NPR/SNN.
	ose_renderer = OSERendererScript.attach(cam)
	if ose_renderer != null:
		ose_renderer.name = "OSERenderer"


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_saved_settings(sync_cam: bool = false) -> void:
	var save_node: Node = get_node_or_null("/root/SaveSystem")
	if save_node == null:
		return
	var data_v: Variant = save_node.get("data")
	if not (data_v is Dictionary):
		return
	var settings_v: Variant = (data_v as Dictionary).get("settings", {})
	if not (settings_v is Dictionary):
		return
	var s: Dictionary = settings_v as Dictionary
	# Authored 5-step sensitivity ladder x 2 devices (RE-H-08 / InputActions).
	# `mouse_sensitivity` stays the *effective* rad/px value so every existing
	# reader keeps working; the step name is the persisted source of truth, and a
	# legacy free-slider value migrates to its nearest authored step.
	var mouse_step: String = str(s.get("mouse_look_sensitivity", ""))
	if mouse_step == "":
		mouse_step = InputActions.nearest_mouse_step(float(s.get("mouse_sensitivity", InputActions.MOUSE_RAD_PER_PX_BASE)))
	mouse_sens = InputActions.mouse_rad_per_px(mouse_step)
	gamepad_look_scale = InputActions.pad_look_scale(str(s.get("gamepad_look_sensitivity", "Normal")))
	gamepad_move_scale = InputActions.pad_move_scale(str(s.get("gamepad_move_sensitivity", "Normal")))
	# `gamepad_invert_y` was written by save_system.gd:339 and read by nothing
	# (RE-H-17). It is a live per-device setting now, not a dead key.
	gamepad_look_invert = bool(s.get("gamepad_invert_y", false))
	if s.has("invert_y"):
		invert_y = bool(s["invert_y"])
	if s.has("sprint_toggle") and not _sprint_mode_explicit:
		# Write storage directly: the property setter marks the mode
		# explicit, which would freeze this first adoption and ignore
		# every later Settings-UI change for the rest of the session.
		_sprint_toggle_mode_storage = bool(s["sprint_toggle"])
	if s.has("reduced_camera_bounce"):
		reduced_camera_bounce = bool(s["reduced_camera_bounce"])
	if s.has("fov"):
		base_fov = clampf(float(s["fov"]), CAMERA_FOV_MIN, CAMERA_FOV_MAX)
	if sync_cam and cam != null:
		cam.fov = base_fov


## Port-only: Godot lifecycle glue (no UE equivalent)
func _unhandled_input(event: InputEvent) -> void:
	_ensure_dash_binding() # H-M12: keep slot 5 registered across rebinder rebuilds.
	# B2-20: Enhanced Input has no echo concept — every authored toggle row
	# (IA_Movement_Crouch, IA_Movement_Run/RunToggle) is press-edge only, so an
	# OS key-repeat must never re-fire a toggle or reset the dodge tap window.
	# Godot 4.7's is_action_pressed already excludes echo (probe-verified), but
	# event.is_action() does not, and the dodge branch below reads the raw
	# event; the explicit guard keeps the contract local and engine-proof.
	if event is InputEventKey and (event as InputEventKey).echo:
		return
	# C1 debug toggles (F6 NPR ink, F7 SNN painterly). Defaults stay off;
	# the authored MPC_Painterly Effect Intensity is 0.0.
	if (event is InputEventKey
			and (event as InputEventKey).pressed
			and not (event as InputEventKey).echo):
		match (event as InputEventKey).keycode:
			KEY_F6:
				set_npr_effect(not _npr_enabled)
				return
			KEY_F7:
				set_snn_effect(not _snn_enabled)
				return
	if GameState.state != "playing":
		return
	if (event is InputEventMouseMotion
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			and not MobileProfile.is_mobile()):
		if (_input_ctx != null
				and _input_ctx.has_method("blocks_look")
				and bool(_input_ctx.call("blocks_look"))):
			return
		apply_saved_settings()
		var y_dir: float = 1.0 if invert_y else -1.0
		# Sprint Wave-3 W2 (audit 05 P1): downed spectator free-look orbits
		# the detached DownedCam (KF054/KF055 elevated 3P; look stays live).
		if is_downed and _downed_presenting:
			_down_yaw_deg = wrapf(
				_down_yaw_deg - rad_to_deg(event.relative.x * mouse_sens),
				-180.0,
				180.0,
			)
			_down_pitch_deg = clampf(
				_down_pitch_deg - event.relative.y * mouse_sens * y_dir * 57.2958,
				-35.0,
				65.0,
			)
			_apply_downed_cam()
			return
		rotate_y(-event.relative.x * mouse_sens)
		head.rotation.x = clampf(
			head.rotation.x + event.relative.y * mouse_sens * y_dir,
			PITCH_MIN_RAD,
			PITCH_MAX_RAD,
		)
		return
	# #254: releasing primary_action while staggered or in a modal must still
	# detach a connected wire hang / crank so the player is never stranded.
	if event.is_action_released("primary_action"):
		if is_wire_hanging:
			_detach_wire_hang()
		elif _is_cranking:
			_end_wire_crank(false)
	# Downed: camera look above stays live; everything else is blocked.
	if not can_act():
		return
	if sprint_toggle_mode and event.is_action_pressed("sprint"):
		# Drain-to-empty (05-09): no stamina floor on a fresh press (physics
		# gates engagement on stamina > 0.0); disengaging is free and
		# recovery never auto-sprints (emptying clears the toggle in physics).
		_sprint_toggled = not _sprint_toggled
	# B2-26: authored hold-to-crouch (IA_Movement_CrouchHold, GA_Traversal_
	# CrouchHold_C in AbilitySet_Traversal). While held the thief stays
	# crouched regardless of the toggle; the release handler below stands
	# back up only when the toggle itself is off.
	if event.is_action_pressed("crouch_hold"):
		_crouch_hold_active = true
		_set_crouching(true)
	elif event.is_action_released("crouch_hold"):
		_crouch_hold_active = false
		if not _crouch_toggled:
			_set_crouching(false)
	if event.is_action_pressed("crouch"):
		# H-M13: GA_ClimbDown. Crouch on a wall face starts a controlled
		# descent instead of toggling crouch (the climb tick refuses crouched
		# climbing, so a plain toggle would just detach and drop).
		if is_ledge_grabbing:
			_release_ledge_grab()
		elif is_wall_climbing and not climb_down_active:
			if not _try_climb_down_point():
				_try_climb_down()
		else:
			# M1 (05-32leg): standing up must fit the standing capsule (1.78 m
			# vs 1.0 m crouched); headroom-ray like the step-up destination
			# check. Blocked -> stay crouched. B2-26: the hold key owns the
			# pose while held, so the toggle cannot stand up under it.
			var _stand_blocked: bool = false
			if is_crouching and get_world_3d() != null:
				var _from: Vector3 = global_position + Vector3.UP * 0.02
				var _to: Vector3 = global_position + Vector3.UP * (_capsule_half_height_m * 2.0)
				var _hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(_from, _to, 1, [get_rid()]))
				_stand_blocked = not _hit.is_empty()
			if is_crouching and _crouch_hold_active:
				_stand_blocked = true
			if not _stand_blocked:
				_set_crouching(not is_crouching)
			else:
				_crouch_toggled = is_crouching
	elif event.is_action_pressed("interact"):
		# Defer when a genuine F-hold secondary is offered; otherwise interact on
		# press. INF-H10: the carried-prop DROP prompt is bound to secondary_action
		# (RMB/LT) and must not enter this hold branch, or it delays taps and
		# breaks hold-to-steal while carrying a prop.
		# CR457 Minor: a health pickup's authored 1.0 s hold must be enforced
		# even when a takedown secondary prompt is also available — otherwise
		# the secondary deferral below let a short tap interact instantly
		# (bypassing the hold) and a long hold always resolved as takedown.
		var health_hold_target: Node = _health_hold_interactable()
		if get_hold_secondary_prompt() != "" and health_hold_target == null:
			_interact_hold_ms = Time.get_ticks_msec()
			_interact_hold_sec = 0.0 # P2 two-clock hold: physics accumulates from here.
		else:
			# R10: a loot actor that authors TimeTakenToSteal (up to 4 s) charges
			# on the same two-clock hold; everything else interacts on press.
			var steal_target: Node = health_hold_target if health_hold_target != null else get_hold_interactable()
			if steal_target != null:
				_hold_target = steal_target
				_hold_required_sec = maxf(
					float(steal_target.call("get_interact_hold_seconds")),
					0.0,
				)
				_interact_hold_ms = Time.get_ticks_msec()
				_interact_hold_sec = 0.0
			else:
				_interact_hold_ms = -1
				_try_interact()
	elif event.is_action_released("interact"):
		if _hold_target != null:
			var target: Node = _hold_target
			var required: float = _hold_required_sec
			var held_steal: float = maxf(_interact_hold_sec, 0.0)
			_hold_target = null
			_hold_required_sec = 0.0
			_interact_hold_ms = -1
			_interact_hold_sec = -1.0
			interact_hold_progress = 0.0
			if can_act() and held_steal + 0.000001 >= required and is_instance_valid(target) \
					and _hold_target_reachable(target) and target.has_method("interact"):
				target.call("interact", self)
				interacted.emit(target)
		elif _interact_hold_ms >= 0:
			# P2 two-clock hold: release reads the physics-accumulated seconds
			# (pause/slow-mo safe), not a wall-clock diff.
			var held_sec: float = maxf(_interact_hold_sec, 0.0)
			_interact_hold_ms = -1
			_interact_hold_sec = -1.0
			if held_sec >= HOLD_INTERACT_SEC:
				_perform_hold_action()
			else:
				_try_interact()
	elif event.is_action_pressed("tool_select_next"):
		# B2-03: authored GA_CycleEquippedTool_Next (AbilitySet_Player_Tools).
		cycle_tool(1)
	elif event.is_action_pressed("tool_select_prev"):
		# B2-03: authored GA_CycleEquippedTool_Prev (AbilitySet_Player_Tools).
		cycle_tool(-1)
	elif event.is_action_pressed("ability"):
		_trigger_thief_ability()
	elif event.is_action_pressed("tool_1"):
		# Authored: ToolSelect index 1 = PrimaryTool (AbilitySet binds
		# SelectToolByIndex_01/02/03; IA_AbilityLoadout_01..03).
		equip_tool(_loadout_primary)
	elif event.is_action_pressed("tool_2"):
		# Authored: Secondary slot 1.
		equip_tool(_loadout_secondary_a)
	elif event.is_action_pressed("tool_3"):
		# Authored: Secondary slot 2. (Was: invented slithersap<->fairy
		# pair toggle; both are now SecondaryTools in the roster.)
		equip_tool(_loadout_secondary_b)
	elif event.is_action_pressed("tool_4"):
		# Vistara is a PrimaryTool toggle overlay (Ability_17), not a slot:
		# tool_4 toggles the vision overlay without changing equipped_tool.
		_toggle_vistara()
	elif event.is_action_pressed("tool_5"):
		# 05-44: slot 5 deleted. Dash is a SecondaryTool (DT_GearMetadata
		# Dash row) competing for seats 2/3, not a permanent extra slot;
		# the authored MovementAbility seat ships empty for both thieves
		# (DA AbilityLoadoutConfig Available/Default = []). tool_5 no longer
		# equips anything — it is kept registered so rebinder/tests that
		# reference the action name do not break, but it has no seat.
		pass
	elif event.is_action_pressed("primary_action"):
		if (equipped_tool == "zipwire"
				and (is_grappling or is_wire_hanging or _wire_arrival_grace > 0.0)):
			# LMB hold cranks the cable (GA_Hotwire_Crank = AbilityActionPrimaryHold).
			# A short tap instead launches (GA_Hotwire_Child_Launch = AbilityActionPrimary).
			if is_grappling:
				_begin_wire_hang()
			_begin_wire_crank()
		else:
			_use_equipped_primary()
	elif event.is_action_pressed("dodge"):
		# W5 tap/hold disambiguation (see DODGE_SPRINT_HOLD_SEC): a press
		# that also feeds `sprint` (Shift / L3) defers; the release handler
		# below fires the dodge only if released inside the window. Mouse
		# side-button presses never feed sprint, so they dodge instantly.
		if _dodge_press_also_sprints(event):
			_dodge_tap_elapsed = 0.0
			_dodge_tap_expired = false
		else:
			_do_dodge()
	elif event.is_action_released("dodge"):
		# Tap release inside the window -> dodge. Past the window the press
		# belonged to sprint; no late dodge.
		if _dodge_tap_elapsed >= 0.0 and not _dodge_tap_expired:
			_do_dodge()
		_dodge_tap_elapsed = -1.0
		_dodge_tap_expired = false
	elif event.is_action_pressed("secondary_action"):
		if carried_prop != null:
			# Sprint Wave-3 W2 (audit 07 P1 #19): a carried bottle prop is
			# THROWN by secondary_action (the authored throwable verb), not
			# merely dropped -- the old code dropped it, and _throw_bottle
			# required charges["bottle"] > 0, so the only bottle on the map
			# was unthrowable. Other carried props still drop.
			if _is_carried_bottle():
				_throw_carried_bottle()
			else:
				drop_carried_prop()
		elif int(charges.get("bottle", 0)) > 0:
			_throw_bottle()
	elif event.is_action_released("primary_action"):
		# #254 F1: any release while attached drops the cable. A connected hang
		# with no crank running (stagger/modal keep via _end_wire_crank(true),
		# grace-press race) used to freeze mid-air here: _is_cranking was false
		# so the release did nothing and the hang branch kept zeroing velocity
		# until the player held LMB to crank again. Detaching on every release
		# leaves the player falling (gravity applies next tick), never pinned.
		if is_wire_hanging:
			_detach_wire_hang()
		elif _is_cranking:
			_end_wire_crank(false)
	elif event.is_action_pressed("thief_vision"):
		# B2-09: `thief_vision` is a registered port action (mobile touch +
		# rebind API) with NO authored key — the shipped build has no manual
		# senses key (sight comes from equipping the Vistara Diamond, tool_4).
		# H-M13 wires GA_HeightenedSenses here so the ability has a gameplay
		# path: one press toggles both the manual vision hook and the authored
		# Listening audio state for accessibility/debug. InputMap.has_action
		# gates the dead branch when the action was never registered.
		_manual_vision_active = not _manual_vision_active
		_toggle_heightened_senses()
		_sync_thief_vision()


## Authored gamepad camera look (RE-H-03). IA_LookGamepad = Gamepad_Right2D with
## InputModifierDeadZone(Lower=0.12, Upper=0.98, Type=Axial),
## OSEInputModifierGamepadLookSpeed(90 / 52 deg per s) and the authored
## GamepadLookSensitivity step. Delta-based (not per-event) so a 60 Hz physics
## tick and a 144 Hz display turn at the same authored degrees-per-second.
## B2-22: pad move shaping — authored response curve (magnitude) then the
## GamepadMoveSensitivity ladder, magnitude-preserving. Keyboard input
## passes through untouched (the curve binds only the Gamepad_Left2D row).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func shaped_move_input(inp: Vector2, on_pad: bool) -> Vector2:
	if not on_pad:
		return inp
	var mag: float = clampf(inp.length(), 0.0, 1.0)
	if mag <= 0.0001:
		return Vector2.ZERO
	var shaped_mag: float = clampf(
		InputActions.gamepad_move_response(mag) * gamepad_move_scale, 0.0, 1.0)
	return inp * (shaped_mag / inp.length())


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_gamepad_look(delta: float) -> void:
	if head == null:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if (_input_ctx != null
			and _input_ctx.has_method("blocks_look")
			and bool(_input_ctx.call("blocks_look"))):
		return
	var raw := Vector2(
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_X),
		Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	var stick := Vector2(_axi_deadzone(raw.x), _axi_deadzone(raw.y))
	if is_zero_approx(stick.x) and is_zero_approx(stick.y):
		_pad_look_edge_seconds = 0.0
		return
	# B2-23: authored OSEEnhancedInputGamepadEdgeAcceleration — sustained
	# full-deflection look ramps 1.0x -> 1.5x over Curve_GamepadLookEdgeBoost
	# (0..0.4 s past the 0.95 threshold). The reader ships in InputActions.
	var boost: float = InputActions.gamepad_look_edge_boost(raw.length(), _pad_look_edge_seconds)
	if raw.length() > InputActions.gamepad_look_edge_threshold():
		_pad_look_edge_seconds += delta
	else:
		_pad_look_edge_seconds = 0.0
	var y_dir: float = 1.0 if gamepad_look_invert else -1.0
	rotate_y(-stick.x * deg_to_rad(InputActions.PAD_TURN_H_DEG_S) * gamepad_look_scale * boost * delta)
	head.rotation.x = clampf(
		head.rotation.x + stick.y * deg_to_rad(InputActions.PAD_TURN_V_DEG_S) * gamepad_look_scale * boost * y_dir * delta,
		PITCH_MIN_RAD, PITCH_MAX_RAD)


## Authored axial deadzone: rescale each axis independently from the 0.12 floor
## to the 0.98 ceiling (EDeadZoneType::Axial), so the centre is a square, not a disc.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func _axi_deadzone(value: float) -> float:
	var a: float = absf(value)
	if a <= InputActions.DEADZONE_LOOK:
		return 0.0
	var norm: float = clampf(
		(a - InputActions.DEADZONE_LOOK) / (InputActions.LOOK_UPPER - InputActions.DEADZONE_LOOK),
		0.0,
		1.0,
	)
	return signf(value) * norm


## B2-26: single crouch-pose writer (toggle key, hold key). Keeps
## `is_crouching`, the toggle flag, and the capsule in agreement; the M1
## headroom gate lives at the toggle call site.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _set_crouching(value: bool) -> void:
	is_crouching = value
	_crouch_toggled = value and not _crouch_hold_active
	var cap: CapsuleShape3D = col_shape.shape as CapsuleShape3D if col_shape != null else null
	if cap != null:
		cap.height = BODY_HEIGHT_CROUCH if is_crouching else _capsule_half_height_m * 2.0
		col_shape.position.y = cap.height * 0.5


## B2-03: authored tool cycling (IA_ToolSelect_EquipNextWeapon /
## _EquipPreviousWeapon -> GA_CycleEquippedTool_Next_C / _Prev_C, granted in
## AbilitySet_Player_Tools on every thief BP). Cycles the three authored
## seats (Primary, Secondary-A, Secondary-B) the same way keys 1/2/3 select
## them; empty secondary seats are skipped and Vistara is never a seat.
## Slug leg B2-03; tested via synthetic InputEventKey presses in
## test_cycle4_input_audit2.gd.
## Steam: UTATToolSetComponent ToggleEquippedTool (TAT.hpp:13309,13320)
func cycle_tool(direction: int) -> void:
	var seats: Array[String] = [_loadout_primary, _loadout_secondary_a, _loadout_secondary_b]
	var filled: Array[String] = []
	for s: String in seats:
		if s != "" and not filled.has(s):
			filled.append(s)
	if filled.is_empty():
		return
	var idx: int = filled.find(equipped_tool)
	if idx < 0:
		idx = 0
	else:
		idx = (idx + (1 if direction >= 0 else -1) + filled.size()) % filled.size()
	equip_tool(filled[idx])


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _slot_for_tool(tool_id: String) -> int:
	# 05-44/45: seat = index within the current 3-seat loadout (1 Primary,
	# 2/3 Secondary); 4 = Vistara toggle overlay. No slot 5 (Dash is a
	# SecondaryTool competing for seats 2/3, never a permanent extra), and
	# the slithersap/fairy seat-3 conflation is deleted — a tool equips to
	# whichever seat currently holds it.
	if tool_id == _loadout_primary:
		return 1
	if tool_id == _loadout_secondary_a:
		return 2
	if tool_id == _loadout_secondary_b and _loadout_secondary_b != "":
		return 3
	match tool_id:
		"zipwire", "blackjack", "disguise":
			return 1
		"smoke_bomb", "slithersap", "fairy", "dash":
			return 2
		"vistara_diamond":
			return 4
		_:
			return 0


## Steam: UTATThiefVisionSubsystem IsThiefVisionEnabled (TAT.hpp:13134) — public seam
## is_thief_vision_active; this is its port-side state writer
func _sync_thief_vision() -> void:
	var next_on: bool = _vistara_vision_active or _manual_vision_active
	if next_on != thief_vision_on:
		thief_vision_on = next_on
		thief_vision = next_on
		thief_vision_toggled.emit(thief_vision_on)
		_update_thief_vision()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func set_npr_effect(enabled: bool) -> void:
	_npr_enabled = enabled
	if ose_renderer != null and ose_renderer.has_method("set_npr"):
		ose_renderer.call("set_npr", enabled)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func set_snn_effect(enabled: bool, intensity: float = 0.65) -> void:
	_snn_enabled = enabled
	if ose_renderer != null and ose_renderer.has_method("set_snn"):
		ose_renderer.call("set_snn", enabled, intensity)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func is_npr_effect_active() -> bool:
	return _npr_enabled


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func is_snn_effect_active() -> bool:
	return _snn_enabled


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _audio_gait() -> String:
	if is_crouching:
		return "crouch"
	if is_sprinting:
		return "run"
	return "walk"


## W7H: authored physical surface under the feet (DA_LoudnessModifiers name) and
## the AudioManager pool token derived from it. One down-ray per footstep feed
## both the authored loudness multiplier (NoiseBus) and the audio variation
## pool, so they can never disagree. Replaces the old map rule (contract 1 =
## wood, everything else = stone) that left 20 of the 22 authored surfaces
## unreachable.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _refresh_audio_surface() -> void:
	var r: Dictionary = SurfaceResolver.surface_under(self, SURFACE_PROBE_DOWN_M, [get_rid()])
	if (r.get("hit", {}) as Dictionary).is_empty() and _surface_name != "":
		return # airborne/edge miss: keep the last authored surface
	_surface_name = str(r.get("surface", SurfaceResolver.SURFACE_FALLBACK))
	_surface_audio = str(r.get("audio_token", NoiseBus.SURFACE_STONE))


## AU3 footstep surface for AudioManager variation pools (PG-6): the authored
## surface resolved by the down-ray, mapped onto the seven pool tokens.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _audio_surface() -> String:
	if _surface_audio == "":
		_refresh_audio_surface()
	return _surface_audio if _surface_audio != "" else NoiseBus.SURFACE_STONE


## W7H: authored surface name for the hearing stimulus (exact row, not a token).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func footstep_surface() -> String:
	if _surface_name == "":
		_refresh_audio_surface()
	return _surface_name if _surface_name != "" else SurfaceResolver.SURFACE_FALLBACK


## UI3: strongest local light direction for the HUD light-gem warm sector.
## Reuses the stealth probe's registered light set and its falloff shape
## ((1 - d/range)^2 * energy); no extra raycast, since the HUD only needs
## direction and relative strength.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _refresh_light_sector() -> void:
	light_sector_dir = Vector3.ZERO
	light_sector_strength = 0.0
	if light_probe == null or not is_inside_tree():
		return
	var lights_v: Variant = light_probe.get("registered_lights")
	if not (lights_v is Array):
		return
	var lights: Array = lights_v
	var eye: Vector3 = global_position + Vector3.UP * 1.2
	var best: float = 0.0
	var best_dir: Vector3 = Vector3.ZERO
	for l_var: Variant in lights:
		if not (l_var is Light3D):
			continue
		var l: Light3D = l_var
		if not is_instance_valid(l) or not l.visible or l.light_energy <= 0.01:
			continue
		if l is DirectionalLight3D:
			# Directional light emits along local -Z; +Z points at the source.
			var d_weight: float = clampf(l.light_energy * 0.25, 0.0, 0.35)
			if d_weight > best:
				best = d_weight
				best_dir = l.global_transform.basis.z.normalized()
			continue
		var to_light: Vector3 = l.global_position - eye
		var dist: float = to_light.length()
		var max_range: float = 12.0
		if l is OmniLight3D:
			max_range = (l as OmniLight3D).omni_range
		elif l is SpotLight3D:
			max_range = (l as SpotLight3D).spot_range
		if dist <= 0.01 or dist > max_range:
			continue
		# #365: match LightProbe.sample_visibility so the HUD sector and the
		# stealth light level agree: a spot only lights inside its cone
		# (forward = -basis.z, half-angle spot_angle, cone test at the probe's
		# feet sample point), and world geometry occludes it at the probe's
		# eye-offset endpoint (mask 1).
		if l is SpotLight3D:
			var spot_fwd: Vector3 = -(l as SpotLight3D).global_transform.basis.z
			if spot_fwd.length_squared() > 0.000001:
				var cos_limit: float = cos(deg_to_rad((l as SpotLight3D).spot_angle))
				var to_feet: Vector3 = global_position - l.global_position
				if (to_feet.length_squared() > 0.000001
						and spot_fwd.normalized().dot(to_feet.normalized()) < cos_limit):
					continue
		# Occlusion endpoint matches LightProbe EYE_OFFSET_M (0.9 m).
		var oq: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			l.global_position, global_position + Vector3.UP * 0.9, 1, [get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(oq).is_empty():
			continue
		var falloff: float = 1.0 - clampf(dist / max_range, 0.0, 1.0)
		var weight: float = falloff * falloff * l.light_energy
		if weight > best:
			best = weight
			best_dir = to_light / dist
	if best > 0.0:
		light_sector_dir = best_dir
		light_sector_strength = clampf(best / 1.2, 0.2, 1.0)


## Steam: UTATToolSetComponent (TAT.hpp:13309); ATATCharacter _recentlyEquippedToolClass
## (TAT.hpp:4607) — gating logic port-side
func equip_tool(tool_id: String) -> void:
	# Sprint Wave-3 W2 (audit 05 P1): authored loadout contract. equip is
	# GATED on the per-character roster -- a tool outside the character's
	# Primary/Secondary slots (or outside the port-behaved set) is refused
	# loudly instead of silently accepted (the old code accepted any of 7
	# tools on any thief). Vistara equip is the toggle-overlay path.
	if tool_id == "vistara_diamond":
		_toggle_vistara()
		return
	if not is_tool_available(tool_id):
		push_warning("[thief] equip_tool refused: '%s' is not in this thief's authored loadout roster" % tool_id)
		return
	# 05-44: Dash is a seat-competing SecondaryTool (DT_GearMetadata
	# Dash.ToolLoadoutSlotCategory=Loadout.Slot.SecondaryTool) in neither
	# DA DefaultLoadout/AvailableLoadout. An unseated dash may take ONLY an
	# EMPTY secondary seat (prefer B, the authored-empty seat); a non-empty
	# authored seat is NEVER overwritten. Both occupied -> refused.
	# STILL_UNVERIFIED RE gap (C2-05-15, needs dump; downgraded 2026-12-11):
	# the prefer-B / refuse-when-both-occupied
	# seating ORDER below is invented in port. UE proof covers category
	# ONLY (DT_GearMetadata: Dash SlotCategory=Loadout.Slot.SecondaryTool;
	# DA Available/Default Loadout contain Dash in NEITHER, MovementAbility
	# seat ships empty). No dump proves seat-fill order: BPUI_LoadoutEditor
	# _Grid FindFreeSlotForCategory locals show a first-free-in-category
	# search exists but its direction (ascending vs descending) is absent,
	# and TAT.hpp carries signatures only. Behaviour kept as-is pending
	# RE (G2 candidate: UTATLoadoutWidget::AssignLoadoutEntryByLoadoutTag
	# / FindFreeSlotForCategory search direction + refusal branch).
	if (tool_id == "dash"
			and tool_id != _loadout_primary
			and tool_id != _loadout_secondary_a
			and tool_id != _loadout_secondary_b):
		if _loadout_secondary_b == "":
			_loadout_secondary_b = "dash"
		elif _loadout_secondary_a == "":
			_loadout_secondary_a = "dash"
		else:
			push_warning("[thief] equip_tool refused: 'dash' has no empty Secondary seat (A='%s' B='%s')" % [_loadout_secondary_a, _loadout_secondary_b])
			return
	# Equipping a real tool clears the Vistara overlay (authored equip
	# semantics: vision follows the equipped diamond only).
	_vistara_vision_active = false
	if tool_id != "zipwire":
		_exit_wire_states()
	equipped_tool = tool_id
	_fp_action_ttl = 0.0
	# Equip does NOT rewrite roster seats, with ONE exception: the
	# seat-competing unseated dash above, which takes an EMPTY secondary
	# (prefer B) or is refused. Every other rostered tool just selects
	# its existing seat; the hotbar highlights that seat. (Previous
	# 05-44 hack overwrote Secondary-A via the _slot_for_tool fallback
	# because the fallback always returns 2 for unseated dash.)
	if (tool_id == _loadout_primary
			or tool_id == _loadout_secondary_a
			or tool_id == _loadout_secondary_b):
		pass
	_sync_thief_vision()
	_fp_set_tool(tool_id)
	_update_fp_anim_state()
	tool_equipped.emit(equipped_tool, _slot_for_tool(equipped_tool))


## 05-43/15: per-thief DA AvailableLoadout roster gate (Spider: Zipwire +
## Smoke/Pickpocket/CuckooClock/MagicSlime; Chameleon: Glamour + same
## secondaries). The port-behaved subset is gated here; starter tools
## (smoke/dash) and the two signature primaries stay equippable so a fresh
## save can always equip its defaults. Returns false for off-roster tools
## (Spider+disguise and Chameleon+zipwire are refused).
## Steam: DA_UnlockableContentEntries gates via generated unlocks.json
## (extracted/json/UI/Progression/DA_UnlockableContentEntries.json)
func is_tool_available(tool_id: String) -> bool:
	var tid: String = _gameplay_tool_id(tool_id)
	if tid == "":
		# T2-09-A: an empty/unknown id must never match a seat. The
		# authored Secondary-B seat ships EMPTY (""), so an unbridged ""
		# would collide with that seat-default-empty value and wrongly
		# report available; reject before any seat/roster check.
		if tool_id.strip_edges() == "":
			return false
		tid = tool_id
	if STARTER_TOOLS.has(tid) or tid == "vistara_diamond":
		return true
	if tid == _loadout_primary or tid == _loadout_secondary_a or tid == _loadout_secondary_b:
		return true
	if str(GameState.thief_id) == "chameleon":
		if ROSTER_CHAMELEON_PRIMARY.has(tid):
			return true
	else:
		if ROSTER_SPIDER_PRIMARY.has(tid):
			return true
	return ROSTER_SECONDARY.has(tid)


## Vistara toggle overlay (Ability_17 HideInUI toggle; PrimaryTool):
## flips thief vision without changing equipped_tool.
## Steam: UTATThiefVisionSubsystem IsThiefVisionEnabled (TAT.hpp:13134) — public seam
## is_thief_vision_active; Vistara toggle overlay port-side
func _toggle_vistara() -> void:
	_vistara_vision_active = not _vistara_vision_active
	if _vistara_vision_active:
		# Authored equip shows the diamond in hand (GA_ToggleVistaraDiamondTool
		# equip path); toggling off restores the equipped tool's viewmodel.
		_fp_set_tool("vistara_diamond")
	else:
		_fp_set_tool(fp_tool_id if fp_tool_id != "vistara_diamond" else equipped_tool)
	_sync_thief_vision()
	tool_equipped.emit("vistara_diamond", 4)
	if _vistara_vision_active:
		_fp_play_action("vistara_equip")
		if AudioManager != null and AudioManager.has_method("play_cue"):
			AudioManager.call("play_cue", "vistara_equip", global_position)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _use_equipped_primary() -> void:
	match equipped_tool:
		"zipwire":
			# 05-49: tap = launch (IA_Ability_Action_Primary_Tap). The hold
			# verb is crank, handled while hanging (see primary_action press).
			_try_spider_grapple()
		"smoke_bomb":
			_use_smoke_bomb()
		"slithersap":
			_use_slithersap()
		"fairy":
			# 05-40: "[Hold] Acquire Target" — arm the 0.5 s hold; deploy
			# fires from _tick_fairy_hold on completion, never on tap.
			_arm_fairy_acquire()
		"vistara_diamond":
			_fp_play_action("vistara_equip")
		"dash":
			_use_dash()
		"disguise":
			_use_disguise()
		_:
			_try_blackjack()


## CR457 CXcrA: Chameleon Glamour(disguise) is a PrimaryTool, so the
## primary action must toggle disguise on the GE_Disguise cooldown --
## previously _use_equipped_primary had no "disguise" branch and fell
## through to _try_blackjack(). Extracted verbatim from
## _trigger_thief_ability's chameleon branch so the ability key and the
## primary-tool action share one activation path.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _use_disguise() -> void:
	if not can_act():
		return
	if disguise_cooldown > 0.0:
		return
	disguise_active = not disguise_active
	if disguise_active:
		disguise_ttl = DISGUISE_ACTIVE_TIME
		if disguise_integrity <= 1.0:
			disguise_integrity = 100.0
		_fp_play_action("disguise_apply")
	disguise_changed.emit(disguise_integrity, disguise_active)
	_last_disguise_emitted = disguise_integrity
	_last_disguise_active_emitted = disguise_active
	tool_used.emit("disguise", -1)
	disguise_cooldown = DISGUISE_COOLDOWN


## 05-49: launch no longer arms a hold — tap fires _try_spider_grapple()
## directly from _use_equipped_primary. These seams are retained as no-ops
## so existing callers/tests referencing _arm_wire_launch/_tick_wire_launch
## stay valid; the hold verb now belongs to crank while hanging. The 0.2 s
## was the IMC hold threshold for IA_Ability_Action_Primary_Hold (crank).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _arm_wire_launch() -> void:
	_wire_launch_arming = false
	_wire_launch_hold_sec = 0.0


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_wire_launch(_delta: float) -> void:
	_wire_launch_arming = false
	_wire_launch_hold_sec = 0.0


## 05-40: fairy acquire hold-arm. Press arms; _tick_fairy_hold completes the
## 0.5 s GA_Pickpocket_AcquireTarget RequiredHoldDuration, then deploys.
## Release/move/stagger before completion cancels (no deploy).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _arm_fairy_acquire() -> void:
	_fairy_hold_arming = true
	_fairy_hold_sec = 0.0


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_fairy_hold(delta: float) -> void:
	if not _fairy_hold_arming:
		return
	var move_in: Vector2 = Input.get_vector(
		"move_left", "move_right", "move_forward", "move_backward"
	)
	if (not can_act()
			or equipped_tool != "fairy"
			or not Input.is_action_pressed("primary_action")
			or move_in.length() > 0.1):
		_fairy_hold_arming = false
		_fairy_hold_sec = 0.0
		return
	_fairy_hold_sec += delta
	if _fairy_hold_sec < FAIRY_ACQUIRE_HOLD_SEC:
		return
	_fairy_hold_arming = false
	_fairy_hold_sec = 0.0
	_deploy_fairy_now()


## Steam: ATATCharacter GetRecentlyEquippedToolClass (TAT.hpp:4631); UTATToolFunctionLibrary
## GetEquippedToolComponentFromActor (TAT.hpp:13302)
func get_equipped_tool() -> String:
	return equipped_tool


## CR457 #32: charge count by tool ID (-1 = infinite/no-ammo), resolving
## saved spellings through the same gameplay-id table as the seats.
## Steam: UTATToolSetComponent GetAmmoCostByUsageType (TAT.hpp:13325) — charge count port-side
func _charge_count_for_tool(tool_id: String) -> int:
	var tid: String = _gameplay_tool_id(tool_id)
	if tid == "":
		tid = tool_id
	match tid:
		"slithersap":
			return int(charges.get("slithersap", 0))
		"smoke_bomb":
			return int(charges.get("smoke_bomb", 0))
	return -1


## Steam: DA_CharactersMetadata LoadoutSlotBlocks
## (extracted/json/Character/Player/DA_CharactersMetadata.json)
func get_tool_slots() -> Array[Dictionary]:
	# Sprint Wave-3 W2 (audit 05 P1): authored 1 Primary + 2 Secondary +
	# Vistara overlay + Dash seats. Slot ids follow the LIVE roster seats
	# (wardrobe swaps mid-run appear without HUD rebuild, same contract as
	# before). Counts: grapple charges for zipwire, smoke charges for smoke,
	# slithersap charges for a slithersap-rostered seat, -1 = infinite/no-ammo.
	var slots: Array[Dictionary] = [
		{
			"slot": 1,
			"id": _loadout_primary,
			"count": int(charges.get("grapple", 0)) if _loadout_primary == "zipwire" else -1,
			"active": equipped_tool == _loadout_primary,
		},
		{
			"slot": 2,
			"id": _loadout_secondary_a,
			# CR457 #32: counts derive from the tool ID in the seat, not
			# the seat position (wardrobe may swap sap/smoke between seats).
			"count": _charge_count_for_tool(_loadout_secondary_a),
			"active": equipped_tool == _loadout_secondary_a,
		},
		{
			"slot": 3,
			"id": _loadout_secondary_b,
			"count": _charge_count_for_tool(_loadout_secondary_b),
			"active": equipped_tool == _loadout_secondary_b,
		},
		{
			"slot": 4,
			"id": "vistara_diamond",
			"count": -1,
			"active": _vistara_vision_active,
		},
		# 05-44: no permanent Dash slot 5 — Dash occupies a Secondary seat
		# (2/3) when rostered there, so get_tool_slots() is 1P+2S+overlay.
	]
	return slots


## Steam: UTATReticleStateComponent (TAT.hpp:12234) — reticle state mapping port-side
func _reticle_hints() -> Array:
	return (get_active_reticle_state().get("hints", []) as Array)


## Steam: UTATReticleStateComponent (TAT.hpp:12234) — reticle state mapping port-side
func get_active_reticle_state() -> Dictionary:
	var target_valid: bool = false
	var hints: Array[Dictionary] = []
	# Sprint Wave-3 W2 (audit 05): Vistara is a toggle overlay (Ability_17),
	# not an equipped slot. While the overlay is on, the reticle reports the
	# vistara mode/hints without claiming equipped_tool changed.
	if _vistara_vision_active:
		hints.append({ "key": InputGlyphs.bracket("tool_4"), "label": "THIEF VISION", "enabled": true })
		return {
			"mode": "vistara_diamond",
			"target_valid": true,
			"hints": hints,
			"crank_progress": crank_progress,
			"crank_active": _is_cranking,
		}
	match equipped_tool:
		"zipwire":
			var zw: Dictionary = validate_zipwire_target()
			target_valid = zw.get("valid", false) == true
			var can_launch: bool = target_valid and wire_cooldown <= 0.0 and int(charges.get("grapple", 0)) > 0
			var can_crank: bool = is_wire_hanging or (not is_grappling and (wire_cooldown > 0.0 or int(charges.get("grapple", 0)) < GRAPPLE_MAX_CHARGES))
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "LAUNCH", "enabled": can_launch })
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "[HOLD] CRANK", "enabled": can_crank })
		"smoke_bomb":
			target_valid = int(charges.get("smoke_bomb", 0)) > 0
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "THROW", "enabled": target_valid })
		"slithersap":
			target_valid = int(charges.get("slithersap", 0)) > 0
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "SPLASH", "enabled": target_valid })
		"fairy":
			var fwd: Vector3 = -cam.global_transform.basis.z if cam != null else -global_transform.basis.z
			var guards: Array = get_tree().get_nodes_in_group("guards") if is_inside_tree() else []
			target_valid = pickpocket_select_target(guards, global_position, fwd) != null
			# 05-40: authored BP_Pickpocket_Tool text is "[Hold] Acquire Target".
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": FAIRY_ACQUIRE_HINT_LABEL, "enabled": pickpocket_cooldown <= 0.0 })
		"vistara_diamond":
			target_valid = true
			# STILL_UNVERIFIED RE gap (#283, needs dump; downgraded 2026-12-11):
			# authored input is IA_ToolSelect_EquipVistaraDiamond
			# (Ability_17 -> GA_ToggleVistaraDiamondTool) which equips the diamond and
			# grants Status.ThiefVision (GE_VistaraDiamond_Equipped, infinite duration);
			# the authored description/FTUE infographic both describe vision ("see traps
			# and treasures"), and no authored primary-action ability, throw string, or
			# projectile exists on the tool, so the port keeps "THIEF VISION [4]" and
			# does not adopt the observed UE "THROW [LMB]" legend. Citations:
			# extracted/json/Gameplay/Abilities/AbilitySet_Player_Tools.json,
			# extracted/json/Gameplay/Tools/Metadata/DT_GearMetadata.json
			# (VistaraDiamond.InputAction), GE_VistaraDiamond_Equipped.json.
			# Scan pulse: HARD_LIMIT — no authored Vistara VFX or green XrayGuard
			# colour keys (MI_XrayGuard is red-only 0.109/0/0.0044 + 5/0/0);
			# missing assets: Vistara scan VFX + green guard xray material/ramp.
			hints.append({ "key": InputGlyphs.bracket("tool_4"), "label": "THIEF VISION", "enabled": true })
		"dash":
			# 05-44: Dash is a SecondaryTool fired by primary_action when it
			# occupies seat 2/3 (no slot 5, no tool_5 equip). Hint names the
			# activation binding, never a slot-5 binding.
			target_valid = dash_cooldown <= 0.0 and not _is_carrying()
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "DASH", "enabled": target_valid })
		_:
			target_valid = is_inside_tree() and _find_nearest_guard(BLACKJACK_REACH_M) != null
			hints.append({ "key": InputGlyphs.bracket("primary_action"), "label": "TAKEDOWN", "enabled": true })
	return {
		"mode": equipped_tool,
		"target_valid": target_valid,
		"crank_progress": crank_progress,
		"crank_active": _is_cranking,
		"deny_flash": clampf(_zipwire_deny_ttl / maxf(ZIPWIRE_DENY_FLASH_SEC, 0.001), 0.0, 1.0),
		"deny_reason": _zipwire_deny_reason,
		"hints": hints,
	}


## Steam: UTATThiefVisionSubsystem IsThiefVisionEnabled (TAT.hpp:13121,13134)
func is_thief_vision_active() -> bool:
	# P2 dual vision vars: thief_vision_on is the single source of truth;
	# thief_vision mirrors it for legacy readers. New code must call this.
	return thief_vision_on


## Touch look hook used by src/ui/mobile_touch_ui.gd: mouse look is unavailable on Android.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func add_look_pixel_delta(delta_px: Vector2) -> void:
	if GameState.state != "playing":
		return
	if absf(delta_px.x) < 0.001 and absf(delta_px.y) < 0.001:
		return
	apply_saved_settings()
	var y_dir: float = 1.0 if invert_y else -1.0
	rotate_y(-delta_px.x * mouse_sens)
	if head != null:
		head.rotation.x = clampf(
			head.rotation.x + delta_px.y * mouse_sens * y_dir,
			PITCH_MIN_RAD,
			PITCH_MAX_RAD,
		)


## W6b co-op transport: publish this thief's pose so the other peer's cosmetic
## RemotePeer_* visual follows. Solo play is one bool check per physics tick.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_coop_broadcast(delta: float) -> void:
	# #385: never broadcast from outside the tree (global_position would
	# emit the `!is_inside_tree()` engine ERROR and return identity).
	if not is_inside_tree():
		return
	if NetManager == null or not NetManager.is_coop:
		return
	_coop_broadcast_accum += delta
	if _coop_broadcast_accum < COOP_BROADCAST_INTERVAL_SEC:
		return
	_coop_broadcast_accum = 0.0
	NetManager.broadcast_player_state(
		global_position,
		rotation.y,
		is_crouching,
		str(GameState.thief_id),
	)


## Port-only: Godot lifecycle glue (no UE equivalent)
func _physics_process(delta: float) -> void:
	# C10-2: authored hold-to-crouch poll (GA_Traversal_CrouchHold). The
	# _unhandled_input edge sets the pose; this poll keeps it true while
	# held and restores on release (UnCrouchWhenCancelled) unless the
	# toggle key owns the pose. Runs before the modal gate so a release
	# under a modal still stands the thief back up instead of stranding
	# the capsule crouched.
	if InputMap.has_action("crouch_hold"):
		if Input.is_action_pressed("crouch_hold"):
			if not _crouch_hold_active:
				_crouch_hold_active = true
				_set_crouching(true)
		elif _crouch_hold_active:
			_crouch_hold_active = false
			if not _crouch_toggled:
				_set_crouching(false)
	if GameState.state != "playing":
		_update_zipwire_cable()
		return
	_tick_dodge_tap(delta) # W5: shared Shift/L3 dodge-tap window expiry
	_tick_coop_broadcast(delta)
	_tick_ward_slow(delta)
	_tick_shock(delta)
	wire_cooldown = maxf(0.0, wire_cooldown - delta)
	_stamina_regen_delay_s = maxf(0.0, _stamina_regen_delay_s - delta)
	disguise_cooldown = maxf(0.0, disguise_cooldown - delta)
	pickpocket_cooldown = maxf(0.0, pickpocket_cooldown - delta)
	if _gas != null and bool(_gas.call("has_ability_def", "GA_Dash_C")):
		# Single clock: tick the GAS cooldown instance and mirror its
		# remaining seconds into dash_cooldown (hint readers only).
		_gas.call("tick", delta)
		var gas_rem: float = float(_gas.call("cooldown_remaining", "GA_Dash_C"))
		dash_cooldown = gas_rem if gas_rem >= 0.0 else 0.0
	else:
		dash_cooldown = maxf(0.0, dash_cooldown - delta)
		if _gas != null:
			_gas.call("tick", delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	if dash_active:
		dash_timer = maxf(0.0, dash_timer - delta)
		if dash_timer <= 0.0:
			dash_active = false
			# Dash fall immunity ends with the dash window (W2).
			if has_meta("fall_immunity"):
				remove_meta("fall_immunity")
	if dodge_active:
		dodge_timer = maxf(0.0, dodge_timer - delta)
		if dodge_timer <= 0.0:
			dodge_active = false
	if staggered or stagger_active:
		stagger_timer = maxf(0.0, stagger_timer - delta)
		if stagger_timer <= 0.0:
			end_stagger()
	_tick_fairy_hold(delta) # 05-40: 0.5 s acquire hold completes -> deploy
	_wire_arrival_grace = maxf(0.0, _wire_arrival_grace - delta)
	_zipwire_deny_ttl = maxf(0.0, _zipwire_deny_ttl - delta)
	if _zipwire_deny_ttl <= 0.0:
		_zipwire_deny_reason = ""
	_tick_downed(delta)
	_tick_post_revive(delta)
	_track_fall_state()
	_tick_gamepad_look(delta)

	# Modal gate (lockpick / map / mission letter / ping radial / clue reader):
	# the authored GA_Lockpick disables Movement, Look, Interaction and
	# ToolEquipping through four Status.* tags; MAP/LETTER/PING/CLUE_READER
	# mirror the shipped effect (nothing runs under the overlay). Look is
	# handled above so a modal that keeps look still turns the camera.
	if _is_gameplay_modal_open():
		_clear_jump_windows() # C2-05-14: no stale jump out of a modal
		if (is_wire_hanging
				and not Input.is_action_pressed("primary_action")
				and not _test_keep_wire_hang):
			_detach_wire_hang()
		velocity.x = move_toward(velocity.x, 0.0, 40.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 40.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_zipwire_cable()
		return

	# Downed: no input movement, sprint, abilities or tools; gravity still
	# settles the body and the downed timer (above) runs to mission failure.
	if is_downed:
		_clear_jump_windows() # C2-05-14: no stale jump after revive
		_exit_wire_states()
		is_mantling = false
		is_wall_climbing = false
		is_grappling = false # P2 single-entry invariant: _enter_downed clears this too; both sites clear so neither can strand the winch.
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_update_zipwire_cable()
		return

	# Smooth crouch camera height interpolation. W5A: the pending step-up rise is
	# eased out through the head height, so a committed riser lifts the body at
	# once but the eye follows over ~0.2 s instead of snapping. The lerp target
	# is tracked separately (_head_base_y) because feeding the offset back into
	# the same lerped value compounded it into a view sink; the camera itself
	# cannot carry it because SpringArm3D rewrites the child camera's position.
	_step_camera_offset = lerpf(
		_step_camera_offset,
		0.0,
		clampf(delta * STEP_CAMERA_SMOOTH_RATE, 0.0, 1.0),
	)
	var target_head_h: float = _crouch_head_h if is_crouching else _stand_head_m
	_head_base_y = lerpf(_head_base_y, target_head_h, delta * 10.0)
	head.position.y = _head_base_y - _step_camera_offset

	# Wall-raycast-clamped Q/R lean.
	var target_lean: float = 0.0
	if Input.is_action_pressed("lean_left"):
		target_lean -= 1.0
	if Input.is_action_pressed("lean_right"):
		target_lean += 1.0
	if target_lean != 0.0:
		target_lean *= _get_lean_wall_factor(signf(target_lean))
	lean_dir = lerpf(lean_dir, target_lean, delta * 10.0)
	head.position.x = lean_dir * LEAN_OFFSET
	head.rotation.z = -lean_dir * LEAN_ROLL

	# Active Zipwire [LMB] crank tick.
	_tick_wire_crank(delta, false)
	# LMB 0.2 s hold -> GA_Hotwire_Child_Launch travel.
	_tick_wire_launch(delta)
	if (is_wire_hanging
			and not _is_cranking
			and not _test_keep_wire_hang
			and not Input.is_action_pressed("primary_action")):
		_detach_wire_hang()

	# Cable hang: hold the attach point with no gravity or steering. The crank
	# tick above already performed any collision-safe along-cable movement and
	# completion may have dropped the hang, so re-check the live state.
	if is_wire_hanging:
		_clear_jump_windows() # C2-05-14: hang entry kills stale coyote/buffer
		if not _is_cranking:
			velocity = Vector3.ZERO
			_fall_peak_y = global_position.y
		_tick_sustained_systems(delta)
		_update_zipwire_cable()
		return

	# Auto-mantle interpolation (BP_Player_Base _mantleSettings + GE_Traversal_AutoMantle 0.3s).
	# P1 mantle-skips-systems: stamina regen, disguise drain, light probe and
	# hold progress tick here too (via _tick_sustained_systems) so the 0.3 s
	# traversal no longer freezes them (disguise-TTL pause exploit + hold freeze).
	if is_mantling:
		_clear_jump_windows() # C2-05-14: presses before a mantle must not jump on landing
		_mantle_t = minf(1.0, _mantle_t + delta / maxf(_mantle_move_sec, 0.05))
		var smooth_t: float = _mantle_t * _mantle_t * (3.0 - 2.0 * _mantle_t)
		global_position = _mantle_start.lerp(_mantle_end, smooth_t)
		velocity = Vector3.ZERO
		_fall_peak_y = global_position.y
		# 05-08: mantle regen obeys the same GE_Stamina_RegenCooldown gate as
		# the main path; the delay already ticks down at the top of physics
		# (single decrement site, never double-decremented here).
		if _stamina_regen_delay_s <= 0.0:
			stamina = minf(max_stamina, stamina + stamina_regen * delta)
		_emit_stamina_if_changed()
		_tick_sustained_systems(delta)
		if _mantle_t >= 1.0:
			is_mantling = false
			global_position = _mantle_end
		_update_zipwire_cable()
		return

	# C4 ledge-grab hang: held with no gravity/steering (AN_Climb_Ledge_Idle).
	# Jump hands off to the mantle probe from the hang; crouch drops.
	if is_ledge_grabbing:
		_clear_jump_windows() # C2-05-14: hang entry kills stale coyote/buffer
		if Input.is_action_just_pressed("jump"):
			_release_ledge_grab()
			try_auto_mantle()
		elif Input.is_action_just_pressed("crouch"):
			_release_ledge_grab()
		else:
			velocity = Vector3.ZERO
			_fall_peak_y = global_position.y
			_tick_sustained_systems(delta)
			_update_zipwire_cable()
			return
		_tick_sustained_systems(delta)
		_update_zipwire_cable()
		return

	# Spider grapple pull override (smooth winch ramp toward the anchor, then
	# preserve momentum and vault upward on arrival/release).
	if is_grappling:
		_clear_jump_windows() # C2-05-14: winch entry kills stale coyote/buffer
		var wire_speed: float = _wire_pull_speed_m_s
		grapple_time += delta
		var to_anchor: Vector3 = grapple_target - global_position
		var anchor_dist: float = to_anchor.length()
		var raw_released: bool = Input.is_action_just_released("ability") or Input.is_action_just_released("tool_4") or Input.is_action_just_released("primary_action")
		# P1 tap-fire hop: a tap-to-fire releases on the next physics frame with
		# winch starting at 0.3 (instant vault). Releases shorter than
		# GRAPPLE_MIN_HOLD_SEC keep the winch engaged so quick taps pull.
		var released: bool = raw_released and grapple_time >= GRAPPLE_MIN_HOLD_SEC
		var winch: float = clampf(grapple_time / GRAPPLE_WINCH_TIME, 0.3, 1.0)
		var pull_dir: Vector3 = to_anchor.normalized() if anchor_dist > 0.05 else Vector3.ZERO
		if anchor_dist < _wire_arrival_threshold_m or released:
			# LMB held/pressed at arrival attaches to the cable instead of
			# dropping it: the winch becomes a hang and cranking starts.
			if Input.is_action_pressed("primary_action"):
				_begin_wire_hang()
				_begin_wire_crank()
				_update_zipwire_cable()
				return
			is_grappling = false
			# Keep the just-fired cable attachable for a short window so a
			# near-simultaneous LMB press still hangs "at arrival".
			_wire_arrival_grace = WIRE_ARRIVAL_GRACE_SEC
			velocity = pull_dir * wire_speed * (0.45 + 0.15 * winch)
			velocity.y = maxf(velocity.y, GRAPPLE_VAULT_Y * (0.7 + 0.3 * winch))
			move_and_slide()
			_update_zipwire_cable()
			return
		else:
			var desired: Vector3 = pull_dir * wire_speed * winch + Vector3.UP * 1.4
			velocity = velocity.lerp(desired, clampf(delta * 7.0, 0.0, 1.0))
			move_and_slide()
			_update_zipwire_cable()
			return

	_update_zipwire_cable()

	# Movement & Stamina
	apply_saved_settings()
	var inp: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	# B2-22: authored Curve_GamepadMoveThumbstickResponse (keys
	# (0,0),(0.25,0.1),(0.5,0.2),(1,1)) shapes the pad stick before the
	# GamepadMoveSensitivity ladder; keyboard input is never curved.
	var on_pad: bool = (_input_ctx != null
		and _input_ctx.has_method("device")
		and str(_input_ctx.call("device")) == InputActions.DEVICE_PAD)
	inp = shaped_move_input(inp, on_pad)
	var wish: Vector3 = (transform.basis * Vector3(inp.x, 0.0, inp.y)).normalized()
	var was_sprinting: bool = is_sprinting
	if sprint_toggle_mode:
		# Drain-to-empty (05-09): no invented start/stop stamina floors.
		# Toggle-off keeps wish/crouch; stamina reaching 0 clears the toggle
		# in the drain block below, so recovery never auto-sprints (a fresh
		# press is required, gated at the input site).
		if wish.length() <= 0.1 or is_crouching:
			_sprint_toggled = false
		is_sprinting = _sprint_toggled and not is_crouching and wish.length() > 0.1 and stamina > 0.0
	else:
		var want_sprint: bool = Input.is_action_pressed("sprint") and not is_crouching and wish.length() > 0.1
		is_sprinting = want_sprint and stamina > 0.0
	if was_sprinting and not is_sprinting:
		# Sprint consume ended (05-07): arm the 1.0 s GE_Stamina_RegenCooldown
		# delay (it ticks down once per physics frame at the top of this func).
		_stamina_regen_delay_s = 1.0

	var climbing_now: bool = _tick_wall_climb(delta, wish)
	if climbing_now:
		_clear_jump_windows() # C2-05-14: wall-climb ticks freeze the decay block below
	# RE-F-14: remember that the climb ended airborne (a crest, not a landing)
	# so try_auto_mantle below can pick the authored ledge->mantle clip.
	if _was_wall_climbing and not climbing_now and not is_on_floor():
		_climb_crest_grace = WALL_CLIMB_CREST_GRACE_SEC
	_was_wall_climbing = climbing_now
	_climb_crest_grace = maxf(0.0, _climb_crest_grace - delta)
	var speed: float = walk_speed
	if is_crouching:
		speed = crouch_speed
	elif is_sprinting:
		speed = sprint_speed
	# R10 authored large-carry penalty: GE_CarryingLargeCarryLoot multiplies
	# MovementMaxSpeedMultiplier by 0.6 while any IsLargeCarry relic is carried.
	# 05-35: the same GE carries Status.SprintingDisabled, so a carrying
	# sprint caps at the walk cap first (3.6 x 0.6 = 2.16, not 5.4 x 0.6).
	speed = effective_speed(speed, is_sprinting)
	# B3-06: GE_CarryingLargeCarryLoot grants Status.SprintingDisabled, so a
	# carry-capped sprint is not a sprint for stamina either (speed leg above
	# already caps at walk x 0.6); only a free sprint drains.
	if _sprint_drain_allowed(is_sprinting, LootInventoryScript.carry_speed_multiplier()):
		# P2 absf sign check: CT_StaminaSystem.Sprint stores a drain (<= 0).
		# absf would silently turn a future positive regen row into a drain.
		var raw_drain: float = GameData.eval_curve(
			"CT_StaminaSystem",
			"StaminaPerSecond.Sprint",
			1.0,
			-5.0,
		)
		if raw_drain > 0.0:
			push_error(
				"[thief] CT_StaminaSystem.StaminaPerSecond.Sprint returned positive ",
				raw_drain,
				"; expected a drain (UE CT_StaminaSystem)",
			)
			assert(false, "sprint stamina curve sign flipped positive")
		# 05-06: GE_ConsumeStamina_Sprinting ScaleByPeriod Coefficient 0.65.
		var drain: float = absf(raw_drain) * SPRINT_STAMINA_COEF
		stamina = maxf(0.0, stamina - drain * delta)
		if stamina <= 0.0:
			# Sprint consume ended at empty (05-07/05-09): arm the 1.0 s
			# GE_Stamina_RegenCooldown delay, stop sprinting now (so the
			# transition arm above cannot re-arm next frame), and clear
			# toggle mode so recovery never auto-sprints.
			_stamina_regen_delay_s = 1.0
			is_sprinting = false
			_sprint_toggled = false
	elif not climbing_now and _stamina_regen_delay_s <= 0.0:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
	_emit_stamina_if_changed()

	# Sprint Wave-3 W2 (audit 05 + appendix FOVBoost settlement): authored
	# UOSECameraModifier_VelocityFOV -- amount 5.0 degrees, VelocityMin bound
	# from data (_velocity_fov_min_cm_s, CDO 350; native default 200),
	# VelocityMax/Ramp/InterpSpeed native defaults (see consts above).
	# boost = 5 * clamp01((vel-min)/(max-min)) ^ 1.5 degrees (~+2 deg at
	# 540 cm/s sprint). The old binary +4 sprint gate at lerp 8.0 overstates
	# steady sprint; replaced by the ramp.
	# Steam: UOSECameraModifier_VelocityFOV (BP_CameraModifier_VelocityFOV_C
	# CDO FOVBoostSettings.VelocityMin=350.0, extracted/json/Camera/
	# BP_CameraModifier_VelocityFOV.json; native body addr STILL_UNVERIFIED)
	var _vel_cm_s: float = Vector3(velocity.x, 0.0, velocity.z).length() * 100.0
	var _fov_span: float = VELOCITY_FOV_MAX_CM_S - _velocity_fov_min_cm_s
	var _fov_t: float = 0.0
	if _fov_span > 0.0:
		_fov_t = clampf((_vel_cm_s - _velocity_fov_min_cm_s) / _fov_span, 0.0, 1.0)
	var _fov_boost: float = VELOCITY_FOV_AMT_DEG * pow(_fov_t, VELOCITY_FOV_RAMP)
	var target_fov: float = base_fov + _fov_boost
	cam.fov = lerpf(cam.fov, target_fov, clampf(delta * VELOCITY_FOV_INTERP_SPEED, 0.0, 1.0))

	if not climbing_now:
		# M2: refill coyote while grounded, decay both windows per tick,
		# then fire the shared jump path for grounded/coyote+buffered input.
		if is_on_floor():
			_coyote_t = COYOTE_SEC
		else:
			_coyote_t = maxf(_coyote_t - delta, 0.0)
		if (Input.is_action_just_pressed("jump")
				and (is_on_floor() or _coyote_t > 0.0 or velocity.y != 0.0)):
			_jump_buffer_t = JUMP_BUFFER_SEC
		else:
			_jump_buffer_t = maxf(_jump_buffer_t - delta, 0.0)
		if not is_on_floor():
			velocity.y -= gravity * delta
			if _coyote_t > 0.0 and Input.is_action_just_pressed("jump"):
				velocity.y = jump_velocity
				_fp_play_action("jump_inair")
				_jump_buffer_t = 0.0
				_coyote_t = 0.0
		elif Input.is_action_just_pressed("jump") or _jump_buffer_t > 0.0:
			velocity.y = jump_velocity
			_fp_play_action("jump_inair")
			_jump_buffer_t = 0.0
			_coyote_t = 0.0
		if staggered or stagger_active:
			# A stagger is an authored movement lock: the body cannot steer or
			# slide while it is active.
			velocity.x = 0.0
			velocity.z = 0.0
		elif not dash_active and not dodge_active:
			# Dash/dodge set their horizontal impulse once in _use_dash() /
			# _do_dodge(); the steer step must not overwrite it on the next
			# physics frame. Every other state steers normally.
			velocity = _steer_velocity(
				velocity,
				Vector3(wish.x * speed, 0.0, wish.z * speed),
				delta,
				is_on_floor(),
			)
	# W5A UE-shaped step-up (CharMoveComp.MaxStepHeight 45 cm), evaluated before
	# the slide so the horizontal move runs from the raised pose. This is the
	# traversal the authored stair flights were built for; auto-mantle must not
	# be the thing that lifts the player over a 25 cm riser.
	_step_rise_this_frame = 0.0
	if is_on_floor() and not climbing_now and not is_mantling:
		_step_rise_this_frame = _try_step_up(Vector3(velocity.x, 0.0, velocity.z))
	if _step_rise_this_frame > 0.0:
		_step_up_guard = STEP_UP_GUARD_SEC
	else:
		_step_up_guard = maxf(0.0, _step_up_guard - delta)
	move_and_slide()
	# W6M post-move step-down (see STEP_DOWN_GRACE_SEC): a walked descent must
	# re-seat on the tread below instead of free-falling through a riser. Skipped
	# on the frame a step-up committed (that rise is intentional).
	if is_on_floor() or _step_rise_this_frame > 0.0:
		_step_down_grace = STEP_DOWN_GRACE_SEC
	elif _step_down_grace > 0.0:
		_step_down_grace = maxf(0.0, _step_down_grace - delta)
	if (not is_on_floor()
			and velocity.y <= 0.0
			and _step_rise_this_frame <= 0.0
			and _step_down_grace > 0.0):
		_try_step_down()

	# Grounded mantle: walking into a 0.5-1.2 m ledge used to do nothing until
	# the player jumped. is_on_wall() is populated by the move_and_slide above.
	# W5A: a committed step-up already answered this obstacle, so mantle is not
	# allowed to cancel it on the same frame.
	if (not _step_rise_this_frame
			and not is_mantling
			and not is_ledge_grabbing
			and (not is_on_floor() or is_on_wall())
			and (Input.is_action_pressed("jump") or wish.length() > 0.1)):
		# C4: airborne arrival above the ledge-climb max catches a hang
		# first; grounded/crest arrivals keep the direct mantle.
		var grabbed: bool = false
		if not is_on_floor() and _climb_crest_grace <= 0.0:
			grabbed = _try_ledge_grab()
		if not grabbed:
			try_auto_mantle()

	# Footstep cadence timer while moving on floor.
	var planar_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and planar_speed > 0.5:
		fp_bob_phase += delta * (9.0 if is_sprinting else 6.5)
		noise_timer -= delta
		if noise_timer <= 0.0:
			var loudness: float = 3.5
			if is_crouching:
				loudness = 1.5
			elif is_sprinting:
				loudness = 8.0
			_refresh_audio_surface()
			NoiseBus.emit_noise(global_position, loudness, self, "footstep", footstep_surface())
			if AudioManager != null and AudioManager.has_method("play_footstep"):
				# W11-C: pass the authored FS_Layers value from the same surface
				# name the loudness path uses (the "earth" token collapses
				# Grass/Foliage/Dirt, so the token alone cannot carry the layer).
				AudioManager.play_footstep(_audio_surface(), _audio_gait(), global_position,
					SurfaceResolver.layer_for(footstep_surface()))
			fp_step_left = not fp_step_left
			var fwd_flat: Vector3 = Vector3(
				-global_transform.basis.z.x,
				0.0,
				-global_transform.basis.z.z,
			)
			if fwd_flat.length() < 0.05:
				fwd_flat = Vector3(0.0, 0.0, -1.0)
			fwd_flat = fwd_flat.normalized()
			VfxManager.spawn_footprint_decal(global_position, fwd_flat, fp_step_left)
			if is_crouching:
				noise_timer = 0.5
			elif is_sprinting:
				noise_timer = 0.28
			else:
				noise_timer = 0.4
	# Interactive-prop highlight scanning is throttled to 10 Hz instead of every
	# physics tick (it walks the interactables/guards groups).
	_prop_scan_accum += delta
	if _prop_scan_accum >= PROP_SCAN_INTERVAL:
		_prop_scan_accum = 0.0
		_update_prop_highlight()

	# Chameleon Disguise Integrity drain + light probe + hold progress. Held in
	# one helper so the mid-mantle branch ticks the identical systems (P1).
	_tick_sustained_systems(delta)


## P1 mantle-skips-systems: sustained per-tick systems that must run even
## mid-mantle (called from the mantle branch and from the normal path).
## P1 viewcone call-order: queued external decay is consumed here, before the
## local scan, so guard-call-vs-tick ordering no longer matters.
## P2 two-clock hold: progress accumulates from physics delta (pause-safe).
## P2 signal spam: stamina/disguise emit only on change (see _emit_*).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_sustained_systems(delta: float) -> void:
	# Chameleon Disguise Integrity drain. Per-second rates are summed from all 6
	# enabled rows of DT_DisguiseV3IntegrityReduction (DisguiseTimer, Sprinting,
	# GuardProximity, Lockpicking, GuardViewCone; DamageTaken is in take_damage).
	if disguise_active:
		var guard_near: bool = _is_guard_within(DISGUISE_GUARD_PROXIMITY_M)
		var in_cone: bool = _consume_pending_viewcone() or _is_in_guard_viewcone()
		var drain_rate: float = disguise_drain_rate(
			is_sprinting,
			guard_near,
			is_lockpicking,
			in_cone,
		)
		disguise_integrity = maxf(0.0, disguise_integrity - drain_rate * delta)
		disguise_ttl = maxf(0.0, disguise_ttl - delta)
		if disguise_ttl <= 0.0:
			disguise_active = false
		if disguise_integrity <= 0.0:
			disguise_integrity = 0.0
			disguise_active = false
		_emit_disguise_if_changed()
	_viewcone_decay_handled = false
	# Light visibility probe
	if light_probe != null and light_probe.has_method("sample_visibility"):
		var excl: Array[RID] = [get_rid()]
		GameState.player_light_visibility = light_probe.sample_visibility(
			global_position,
			get_world_3d().direct_space_state,
			excl,
		)
		_light_sector_refresh -= delta
		if _light_sector_refresh <= 0.0:
			_light_sector_refresh = 0.25
			_refresh_light_sector()
	if _interact_hold_ms >= 0:
		_interact_hold_sec += delta
		# R10: a hold-to-steal charges over its authored TimeTakenToSteal; the
		# secondary takedown/lock hold keeps the fixed 0.45 s.
		var needed: float = _hold_required_sec if _hold_target != null else HOLD_INTERACT_SEC
		interact_hold_progress = clampf(_interact_hold_sec / maxf(needed, 0.001), 0.0, 1.0)
	else:
		_interact_hold_sec = -1.0
		interact_hold_progress = 0.0
	_push_audio_rtpcs(delta)


## W11-D authored mix parameters. `Character_Stamina_RTPC` and
## `Character_Fall_Velocity_Z` are continuous, so they are pushed at this
## interval rather than every physics tick; crouch is pushed on change only.
## The values are the authored game-parameter domains (stamina 0..100, fall
## velocity cm/s), never the port's internal units.
const RTPC_PUSH_INTERVAL_S: float = 0.1
const RTPC_STAMINA_MAX: float = 100.0
const RTPC_FALL_MIN_CM_S: float = -5000.0
const RTPC_FALL_MAX_CM_S: float = 500.0


## W11-D: pushes the authored mix parameters this controller owns:
##   * `Character_FS_isCrouching`  — 0/1, on change;
##   * `Character_Stamina_RTPC`    — the authored 0..100 parameter (the port's
##     authored `BaseStamina` is 260, so the value is normalised, not silently
##     clamped against the curve's domain);
##   * `Character_Fall_Velocity_Z` — the authored cm/s parameter (Godot `velocity`
##     is m/s, so it is scaled by 100 and clamped to the authored -5000..500).
## The disguise-integrity parameter is pushed by AudioManager's
## `disguise_changed` handler, which owns that signal's lifetime.
## Steam: ATATCharacter _staminaRtpc (TAT.hpp:4603) — authored RTPC pushes port-side
func _push_audio_rtpcs(delta: float) -> void:
	if AudioManager == null or not AudioManager.has_method("set_rtpc"):
		return
	var crouch: int = 1 if is_crouching else 0
	if crouch != _last_crouch_rtpc:
		_last_crouch_rtpc = crouch
		AudioManager.set_rtpc("Character_FS_isCrouching", float(crouch))
	_rtpc_push_accum += delta
	if _rtpc_push_accum < RTPC_PUSH_INTERVAL_S:
		return
	_rtpc_push_accum = 0.0
	var stamina_norm: float = clampf(stamina / maxf(max_stamina, 0.001) * RTPC_STAMINA_MAX,
		0.0, RTPC_STAMINA_MAX)
	AudioManager.set_rtpc("Character_Stamina_RTPC", stamina_norm)
	AudioManager.set_rtpc("Character_Fall_Velocity_Z",
		clampf(velocity.y * 100.0, RTPC_FALL_MIN_CM_S, RTPC_FALL_MAX_CM_S))


## P2 per-tick signal spam: stamina_changed fires only when the value moved.
## Steam: ATATCharacter _staminaRtpc (TAT.hpp:4603) — stamina signal port-side
func _emit_stamina_if_changed() -> void:
	if absf(stamina - _last_stamina_emitted) > 0.01:
		_last_stamina_emitted = stamina
		stamina_changed.emit(stamina, max_stamina)


## BP_WardZone_Slow: 0.25x locomotion for 6 s. The multiplier is applied once
## per tick where the controller picks walk/crouch/sprint speed, so the hook
## cannot be bypassed by a later speed assignment. 1.0 keeps the authored
## behaviour untouched.
## Steam: FTATWardZoneGameplayEffect WardGameplayEffect (TAT.hpp:4194,4196) — speed multiplier
## semantics PORT-ONLY (no shipped value)
func apply_ward_slow(multiplier: float, seconds: float) -> void:
	speed_multiplier = clampf(multiplier, 0.0, 4.0)
	_ward_slow_seconds = maxf(_ward_slow_seconds, seconds)
	speed_multiplier_changed.emit(speed_multiplier)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_ward_slow(delta: float) -> void:
	if _ward_slow_seconds <= 0.0:
		return
	_ward_slow_seconds = maxf(0.0, _ward_slow_seconds - delta)
	if _ward_slow_seconds <= 0.0 and not is_equal_approx(speed_multiplier, 1.0):
		speed_multiplier = 1.0
		speed_multiplier_changed.emit(speed_multiplier)


## Authored body height used by the device layer's detector/ward geometry.
## B3-02: the built per-variant capsule (Spider 1.78 / Chameleon-Base 1.82).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func body_height_m() -> float:
	return BODY_HEIGHT_CROUCH if is_crouching else _capsule_half_height_m * 2.0


## B3-06: GE_CarryingLargeCarryLoot (SprintingDisabled) blocks the sprint
## stamina drain while capped; a free sprint drains as authored.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _sprint_drain_allowed(sprinting: bool, carry_mult: float) -> bool:
	return sprinting and carry_mult >= 1.0


## Test/QA seam: effective locomotion speed after the ward and carry multipliers.
## 05-35: GE_CarryingLargeCarryLoot's Status.SprintingDisabled caps a carrying
## sprint at the authored walk cap BEFORE the 0.6 multiplier (2.16, not 3.24).
## Default (sprinting=false) preserves the generic multiplier contract.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func effective_speed(base_speed: float, sprinting: bool = false) -> float:
	var capped: float = base_speed
	var carry_mult: float = LootInventoryScript.carry_speed_multiplier()
	if sprinting and carry_mult < 1.0:
		capped = minf(base_speed, walk_speed)
	return capped * clampf(
		speed_multiplier,
		0.0,
		4.0,
	) * carry_mult


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func ward_slow_remaining() -> float:
	return _ward_slow_seconds


## Issue #90: player-side half of the RangedAttack shock contract
## (ranged_attack.gd PLAYER_SHOCK_METHOD). Stores the authored
## GE_Melee_RangedAttack_Shock debuff, plays the authored electric montage on
## the 3P rig when it carries the clip (same has_animation gate + loud warning
## as the takedown path; never an invented fallback clip), and honors the
## montage's AkPlayerEvent notify by playing the exact shipped Shocked VO
## event at reaction start. Guarded AudioManager call, same as guard_ai's
## _play_exertion_vo. take_damage stays HP-only for every other source: no
## other caller authors an electric reaction.
## Port-only: shock composite (no TAT.hpp shock class anchor verified)
func apply_shock(seconds: float, multiplier: float) -> void:
	shock_seconds_remaining = maxf(shock_seconds_remaining, seconds)
	shock_damage_mult = multiplier
	_play_shock_montage()
	if AudioManager != null and AudioManager.has_method("play_vo_line"):
		AudioManager.call("play_vo_line", SHOCK_VO_EVENT, global_position)


## Plays SHOCK_MONTAGE on the 3P body rig when the clip is present. No-op with
## a warning (never a crash, never a fallback clip) when the rig or clip is
## absent -- e.g. a headless fixture has no skeleton, and the FP arms have no
## authored electric clip, so there is nothing honest to play there.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _play_shock_montage() -> void:
	var skel := _tp_crank_body_skel()
	if skel == null:
		return
	var host := skel.get_parent() as Node
	if host == null:
		return
	var player := host.get_node_or_null("TPShockPlayer") as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		player.name = "TPShockPlayer"
		host.add_child(player)
		player.root_node = player.get_path_to(host)
	if not player.has_animation(SHOCK_MONTAGE):
		push_warning("[thief] shock montage no-op on 3P rig, clip absent (UE clip TAT/Content/Art/Animation/Base/Anim/Damage/AN_Damage_Electric_Montage)")
		return
	player.play(SHOCK_MONTAGE, FP_ANIM_BLEND)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_shock(delta: float) -> void:
	if shock_seconds_remaining <= 0.0:
		return
	shock_seconds_remaining = maxf(0.0, shock_seconds_remaining - delta)


## Test/QA seam: true while the authored shock debuff is live.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func is_shocked() -> bool:
	return shock_seconds_remaining > 0.0


## P2 per-tick signal spam: disguise_changed fires only when integrity or state moved.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _emit_disguise_if_changed() -> void:
	if (absf(disguise_integrity - _last_disguise_emitted) > 0.01
			or disguise_active != _last_disguise_active_emitted):
		_last_disguise_emitted = disguise_integrity
		_last_disguise_active_emitted = disguise_active
		disguise_changed.emit(disguise_integrity, disguise_active)


## P1 viewcone call-order: consume the queued external decay (one drain per
## tick no matter how many guards called, no ordering dependence).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _consume_pending_viewcone() -> bool:
	var pending: bool = _pending_viewcone_in_cone
	_pending_viewcone_in_cone = false
	_pending_viewcone_delta = 0.0
	return pending


## Single choke point for the FP tool-swing suppression flag so it can never be
## stranded by an early return (see #254 F1/F2).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _set_fp_tool_swing_suppressed(v: bool) -> void:
	_fp_swing_suppressed = v


## Attaches to the live fired cable (LMB during travel, or within the arrival
## grace window). Launch/travel remains is_grappling; the hang owns position
## and cranking until completion or an explicit exit.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _begin_wire_hang() -> void:
	if not can_act() or equipped_tool != "zipwire":
		return
	if is_wire_hanging:
		return
	if not is_grappling and _wire_arrival_grace <= 0.0:
		return
	# UE-AUDIO zipwire_attach pin (Play_Ability_Hotwire_Attach).
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "zipwire_attach", global_position)
	is_grappling = false
	is_wire_hanging = true
	_wire_arrival_grace = 0.0
	velocity = Vector3.ZERO
	_fall_peak_y = global_position.y
	_crank_elapsed = 0.0
	crank_progress = 0.0
	var dur: float = GameData.eval_curve(
		"CT_WireCrank",
		"CrankDuration",
		WIRE_CRANK_LEVEL,
		WIRE_CRANK_DURATION_FALLBACK,
	)
	if dur <= 0.0:
		dur = WIRE_CRANK_DURATION_FALLBACK
	var travel_room: float = maxf(
		0.0,
		global_position.distance_to(grapple_target) - WIRE_HANG_STANDOFF,
	)
	_wire_hang_travel_speed = travel_room / maxf(dur, WIRE_CRANK_MIN_TIME)
	_update_zipwire_cable()


## Starts/continues the [LMB] crank. While travelling (or inside the arrival
## grace) the first press attaches to the cable; a connected hang preserves
## crank progress across release/re-press. Grounded crank keeps the legacy
## channel that restores a charge after a full hold.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _begin_wire_crank() -> void:
	# P1 crank-on-wall-climb: GA_Hotwire_Crank never authorizes crank while
	# climbing (UE crank is a grounded/channelled action); wall-climb excluded
	# at both entry and tick so no charge accrues mid-climb.
	if not can_act() or equipped_tool != "zipwire" or is_mantling or is_wall_climbing:
		return
	if not is_wire_hanging and (is_grappling or _wire_arrival_grace > 0.0):
		_begin_wire_hang()
	if wire_cooldown > 0.0 and not is_wire_hanging:
		# 05-53: GA_Hotwire_Crank requires Ability.Hotwire.Cooldown active;
		# a grounded crank cannot start inside the post-launch cooldown.
		return
	if not is_wire_hanging:
		# Grounded crank channel: a fresh press restarts the 6 s reward.
		_crank_elapsed = 0.0
		crank_progress = 0.0
	_test_keep_wire_hang = false
	_is_cranking = true
	# UE-AUDIO zipwire_crank pin (Play_Ability_Hotwire_Crank_Loop sustained cue).
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "zipwire_crank", global_position)
	_set_fp_tool_swing_suppressed(true)
	fp_swing_t = 0.0
	_play_wire_crank_clip()
	_start_gear_crank()


## Starts the looping zipwire crank 1P clip (AN_ThiefNisha_Zipwire__Reload_Loop
## via ensure_fp_clip; looped excerpt of the 1P UE montage
## TAT/Content/Art/Animation/ThiefNisha/Anim/Zipwire/AN_ThiefNisha_Zipwire__Reload_Montage
## 4.35 s, UpperBody slot, CrankStart/CrankLoop/CrankFinish sections, whose
## ToolAnimationEvent drives AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage
## to Finish). Only the Loop excerpt plays, for the whole 6 s hold: the
## Start/Finish sections and the notify-driven section sync are not honored
## (see Lane 8 write-up). Not the 3P AN_Zipwire_Crank_Montage below, which is
## the Thief-path pair driving AN_Zipwire__Gear_Zipwire_Reload_Montage.
## Logged no-op when the manifest lacks the clip, the retarget shares zero
## bones, or the real-arms rig is off; never crashes. The per-frame state
## machine (_update_fp_anim_state) sustains the loop while _is_cranking holds.
## Also starts the 3P drive (_tp_crank_start): the AN_Zipwire_Crank_Montage
## player on the firing thief rig plus the crank-handle spin, so the handle
## moves when cranking after firing even where the 1P viewmodel is hidden.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _play_wire_crank_clip() -> void:
	if not _fp_use_real_arms or fp_anim_player == null or _fp_anim_lib == null:
		push_warning("ZipwireCrank: crank clip no-op without real arms (UE clip TAT/Content/Art/Animation/ThiefNisha/Anim/Zipwire/AN_ThiefNisha_Zipwire__Reload_Loop)")
		_tp_crank_start()
		return
	var clip_name: String = str(_fp_anim_lib.call("ensure_fp_clip", fp_anim_player, "zipwire_crank"))
	if clip_name == "":
		push_warning("ZipwireCrank: crank clip no-op, manifest lacks clip or zero shared bones (UE clip TAT/Content/Art/Animation/ThiefNisha/Anim/Zipwire/AN_ThiefNisha_Zipwire__Reload_Loop)")
		_tp_crank_start()
		return
	_fp_play_fp_clip(clip_name, true)
	_tp_crank_start()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_wire_crank(delta: float, force_holding: bool = false) -> void:
	if not _is_cranking:
		return
	var holding: bool = force_holding or Input.is_action_pressed("primary_action")
	if holding:
		_test_keep_wire_hang = false
	if (not holding
			or equipped_tool != "zipwire"
			or is_mantling
			or is_wall_climbing
			or not can_act()):
		# Releasing LMB while hanging detaches from the cable (no strand):
		# stop the crank presentation and let gravity apply.
		if is_wire_hanging and not Input.is_action_pressed("primary_action"):
			_detach_wire_hang()
			return
		# A connected hang pauses in place (progress/cable kept); anything
		# else is a real cancel and resets the charge channel.
		_end_wire_crank(is_wire_hanging)
		return
	_crank_elapsed += delta
	var dur: float = GameData.eval_curve(
		"CT_WireCrank",
		"CrankDuration",
		WIRE_CRANK_LEVEL,
		WIRE_CRANK_DURATION_FALLBACK,
	)
	if dur <= 0.0:
		dur = WIRE_CRANK_DURATION_FALLBACK
	crank_progress = clampf(_crank_elapsed / maxf(dur, WIRE_CRANK_MIN_TIME), 0.0, 1.0)
	if is_wire_hanging:
		_move_along_cable(delta)
	_tp_crank_tick()
	_tick_gear_crank()
	if _crank_elapsed >= dur:
		# H1-4: the authored reward is the hanging cable-travel crank only.
		# A grounded channel with no anchor must not mint a grapple charge or
		# clear the zipwire cooldown.
		if is_wire_hanging:
			# 05-53: crank clears the wire cooldown only — no shared
			# ability_cooldown, and never disguise_cooldown (separate GEs).
			wire_cooldown = 0.0
			charges["grapple"] = mini(int(_wire_max_charges), int(charges.get("grapple", 0)) + 1)
			tool_used.emit("zipwire_crank", int(charges["grapple"]))
		_tp_crank_stop()
		_is_cranking = false
		_set_fp_tool_swing_suppressed(false)
		_crank_elapsed = 0.0
		crank_progress = 0.0
		if is_wire_hanging:
			_finish_wire_hang_arrival()
		else:
			_update_zipwire_cable()


## Collision-safe along-cable pull during a hanging crank: move_and_collide
## stops at the first contact, so the body can never tunnel or teleport. The
## attach-time speed covers the remaining cable room over one full crank.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _move_along_cable(delta: float) -> void:
	if _wire_hang_travel_speed <= 0.0:
		return
	var to_target: Vector3 = grapple_target - global_position
	var dist: float = to_target.length()
	var room: float = dist - WIRE_HANG_STANDOFF
	if room <= 0.001:
		return
	var step: float = minf(_wire_hang_travel_speed * delta, room)
	if step <= 0.0:
		return
	var dir: Vector3 = to_target / maxf(dist, 0.0001)
	move_and_collide(dir * step)


## Full hanging crank: grant the charge, drop the cable, reset gear/handle and
## push a small collision-safe arrival hop toward the anchor.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _finish_wire_hang_arrival() -> void:
	var to_target: Vector3 = grapple_target - global_position
	var horiz: Vector3 = Vector3(to_target.x, 0.0, to_target.z)
	if horiz.length() > 0.001:
		horiz = horiz.normalized()
	else:
		horiz = -global_transform.basis.z
	is_wire_hanging = false
	_test_keep_wire_hang = false
	_wire_arrival_grace = 0.0
	_wire_hang_travel_speed = 0.0
	velocity = horiz * 1.5 + Vector3.UP * 2.0
	_fall_peak_y = global_position.y
	_update_zipwire_cable()


## Single detach operation for releasing LMB while hanging: stops the crank
## presentation, clears the suppression flag, drops the hang and lets gravity
## apply. Used by both the input-event path and the polled physics path so a
## real release can never strand the player.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _detach_wire_hang() -> void:
	# UE-AUDIO zipwire_detach pin (Play_Ability_Hotwire_Detach).
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "zipwire_detach", global_position)
	_tp_crank_stop()
	_set_fp_tool_swing_suppressed(false)
	_is_cranking = false
	is_wire_hanging = false
	_test_keep_wire_hang = false
	_wire_arrival_grace = 0.0
	_wire_hang_travel_speed = 0.0
	_crank_elapsed = 0.0
	crank_progress = 0.0
	velocity = Vector3.ZERO
	_update_zipwire_cable()


## Drops hang + crank + cable (tool switch, downed, astral, new grapple).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _exit_wire_states() -> void:
	if _is_cranking:
		_end_wire_crank()
	_set_fp_tool_swing_suppressed(false)
	is_wire_hanging = false
	_test_keep_wire_hang = false
	_wire_arrival_grace = 0.0
	_wire_hang_travel_speed = 0.0
	_crank_elapsed = 0.0
	crank_progress = 0.0
	_update_zipwire_cable()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _end_wire_crank(keep_hang: bool = false) -> void:
	_set_fp_tool_swing_suppressed(false)
	if not _is_cranking:
		return
	_tp_crank_stop()
	# P1 crank 0.5 s trickle refund removed: GA_Hotwire_Crank.MinimumCrankTime
	# gates the channel, but only a FULL crank (see _tick_wire_crank) clears
	# the cooldown and grants the charge. Partial cranks now grant nothing, so
	# repeated taps can no longer offset WireCooldownSecondary without
	# completing (UE GA_Hotwire_Crank full-crank reward).
	_is_cranking = false
	_fp_swing_suppressed = false
	if keep_hang and is_wire_hanging:
		# #254 F1: the crank channel stopped while the cable stayed attached
		# (stagger/modal/tool gate with LMB still held). The hang holds
		# position and keeps progress; the next press resumes this channel.
		# A real LMB release always detaches (see _unhandled_input), so this
		# keep path can never strand the player mid-air.
		return
	_crank_elapsed = 0.0
	crank_progress = 0.0


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_zipwire_cable() -> void:
	if not (is_grappling or is_wire_hanging or _wire_arrival_grace > 0.0):
		if _zipwire_cable_mesh != null and is_instance_valid(_zipwire_cable_mesh):
			_zipwire_cable_mesh.visible = false
		return
	if not is_inside_tree():
		return
	if _zipwire_cable_mesh == null or not is_instance_valid(_zipwire_cable_mesh):
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.022 # BP_Hotwire_Cable CableWidth 5cm (~0.044m diameter)
		cyl.bottom_radius = 0.022
		cyl.height = 1.0
		# 12 radial x 8 rings keeps the cable round and taut up close (KF17)
		# instead of the old 8-sided single-ring tube.
		cyl.radial_segments = 12
		cyl.rings = 8
		var cmat: Material = null
		var loader: Node = _get_fp_mat_loader()
		if loader != null:
			cmat = loader.call("get_material_for_ue", ZIPWIRE_CABLE_MAT) as Material
		if cmat == null:
			# Fallback only when the material DB is unavailable: authored steel,
			# never emissive (UE OSECableComponent has no glow on traversal).
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.06, 0.065, 0.07, 1.0)
			fallback.roughness = 0.45
			fallback.metallic = 0.35
			cmat = fallback
		cyl.material = cmat
		_zipwire_cable_mesh = MeshInstance3D.new()
		_zipwire_cable_mesh.name = "ZipwireCableMesh"
		_zipwire_cable_mesh.top_level = true
		_zipwire_cable_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_zipwire_cable_mesh.mesh = cyl
		add_child(_zipwire_cable_mesh)
	var from_pos: Vector3 = global_position + Vector3.UP * 1.2
	if fp_tool_root != null and is_instance_valid(fp_tool_root) and fp_tool_root.is_inside_tree():
		# SK_Zipwire muzzle (max x ~= 0.3377 m in tool space), not the hand.
		from_pos = fp_tool_root.global_transform * Vector3(0.34, 0.0, 0.0)
	var offset: Vector3 = grapple_target - from_pos
	var dist: float = offset.length()
	if dist < 0.05:
		_zipwire_cable_mesh.visible = false
		return
	_zipwire_cable_mesh.visible = true
	var y_axis: Vector3 = offset / dist
	var up_hint: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.UP)) > 0.99 else Vector3.UP
	var x_axis: Vector3 = up_hint.cross(y_axis).normalized()
	var z_axis: Vector3 = x_axis.cross(y_axis).normalized()
	_zipwire_cable_mesh.global_position = (from_pos + grapple_target) * 0.5
	# Stretch along the local Y column. Basis.scaled() scales rows, which
	# sheared the tube off the muzzle-to-anchor line for diagonal cables.
	_zipwire_cable_mesh.basis = Basis(x_axis, y_axis * dist, z_axis)


## W5A UE-shaped step-up, run before move_and_slide on the normal locomotion
## path. UCharacterMovementComponent::StepUp is: horizontal move blocked at body
## height, lift by MaxStepHeight, probe forward, drop onto the floor, commit.
## Here the blocked test and the floor probe are both frame-local (test_move +
## a ray) so nothing depends on the previous slide's is_on_wall() flag.
##
## The probe origin is measured from the capsule SURFACE, not the axis:
## UCharacterMovementComponent sweeps the capsule, so its 0.20 m of remaining
## travel starts at the shape. With a 0.32 m radius a ray cast from the axis
## lands on the tread the body already stands on (the W5A audit bug); from the
## surface it lands 0.20 m inside the authored 0.33 m tread.
##
## Returns the committed rise in metres (0.0 = no step committed).
## A blocked horizontal sweep whose normal is walkable is a slope, not a riser,
## so ramps are left to move_and_slide (a horizontal sweep reports a "blocked"
## collision on a 35 deg ramp too; without this filter the lift fired every
## frame and a ramp became an elevator).
##
## W6M contracts:
## - Invisible designer blockers (group "blocking_volume") are solid, never
##   steps: neither the blocked sweep nor the floor probe may target one. This
##   is the same contract as the mantle/wall-climb probes; a 0.40 m blocker used
##   to be a legal tread because its top is inside MaxStepHeight.
## - Headroom is measured at the LANDING (feet at the destination floor plus a
##   forward reach), not at the origin. The old origin test demanded a
##   MaxStepHeight lift in place, which both rejected legal landings under a
##   high soffit and accepted a soffit only the landing would hit.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _try_step_up(planar_velocity: Vector3) -> float:
	if planar_velocity.length() < 0.05:
		return 0.0
	var dir: Vector3 = Vector3(planar_velocity.x, 0.0, planar_velocity.z).normalized()
	# Walkable-normal threshold: a surface within the authored floor angle is a
	# slope that move_and_slide already climbs along, not a riser.
	var walkable_ny: float = cos(deg_to_rad(FLOOR_MAX_ANGLE_DEG))
	# "The move was blocked at body height" test. A slope reports a blocked
	# horizontal sweep too (its normal is walkable), so the normal must be
	# checked or every ramp would be teleported up once per frame.
	var col := KinematicCollision3D.new()
	if not test_move(global_transform, dir * STEP_UP_FORWARD_M, col):
		return 0.0
	# A designer blocking volume is solid but never a traversal surface. The
	# sweep reaches it before the floor probe would find its top.
	if _is_blocking_volume_collider(col.get_collider()):
		return 0.0
	if col.get_normal().y >= walkable_ny:
		# A walkable blocked normal is normally a ramp that move_and_slide
		# already climbs; only lift when the body is genuinely walled. The
		# rounded capsule bottom also catches the *top* of the next tread (a
		# near-up normal) once the flight is steeper than the W5A fixtures, and
		# without the live wall flag that catch read as a slope and stalled the
		# walk at ~2.4 m (tower) / ~5.7 m (3x850 POI).
		if not is_on_wall():
			return 0.0
	var w3d: World3D = get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return 0.0
	var reach: float = CAPSULE_RADIUS_M + STEP_UP_FORWARD_M
	var probe_xy: Vector3 = global_position + dir * reach
	var probe_top: Vector3 = probe_xy + Vector3.UP * STEP_UP_MAX_M
	var probe_bottom: Vector3 = probe_top - Vector3.UP * (STEP_UP_MAX_M + STEP_UP_DOWN_M)
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		probe_top,
		probe_bottom,
		1,
		[get_rid()],
	)
	var hit: Dictionary = w3d.direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	# A blocker top inside MaxStepHeight is still not a tread. Headroom is not
	# exempt: a blocker at head height is solid space.
	if _is_blocking_volume_hit(hit):
		return 0.0
	# UCharacterMovementComponent only commits a step onto a walkable floor.
	if (hit.get("normal", Vector3.UP) as Vector3).y < walkable_ny:
		return 0.0
	var floor_y: float = (hit["position"] as Vector3).y
	var rise: float = floor_y - global_position.y
	# (0.02, 0.45]: below the floor is not a step, above MaxStepHeight is a wall
	# (0.6 m walls still block, floor_block_on_wall stays true).
	if rise <= 0.02 or rise > STEP_UP_MAX_M:
		return 0.0
	# W6M destination headroom: the capsule will stand with its feet at
	# floor_y and its centre over the probe point, so clearance must exist for
	# the body the controller actually builds (1.78 m standing, 1.0 m crouched).
	var body_h: float = BODY_HEIGHT_CROUCH if is_crouching else _capsule_half_height_m * 2.0
	var head_from: Vector3 = Vector3(probe_xy.x, floor_y + STEP_UP_SKIN_M, probe_xy.z)
	var head_to: Vector3 = head_from + Vector3.UP * (body_h - STEP_UP_SKIN_M)
	var head_hit: Dictionary = w3d.direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(head_from, head_to, 1, [get_rid()]))
	if not head_hit.is_empty():
		return 0.0
	global_position.y = floor_y
	velocity.y = 0.0
	_step_camera_offset = clampf(_step_camera_offset + rise, 0.0, STEP_CAMERA_SMOOTH_MAX_M)
	return rise


## W6M UE-shaped step-down, the descent counterpart to _try_step_up. Godot's
## built-in snap runs before move_and_slide and follows the capsule's rounded
## nosing contact, so a walked descent leaves the floor and free-falls until the
## capsule clears the upper tread edge. Re-seat onto the tread under the axis
## when the fall has just started (small downward speed) and the destination
## capsule pose is free of geometry: snapping a frame too early would push the
## rear of the capsule into the solid step behind, and the solver would shove
## the body back up a whole riser (measured 0.248 m).
##
## W7H D1: the ray casts STEP_DOWN_CAST_M (0.40 m) but only commits a floor at
## or above origin - STEP_DOWN_ACCEPT_M (0.30 m), so the next tread is seen
## before the capsule has cleared the edge while a 0.45 m ledge still produces
## one genuine airborne interval.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _try_step_down() -> void:
	# Never cancel a jump: a positive vertical speed is a deliberate rise, and
	# a fall that has accelerated past -0.8 m/s is a real drop, not a step.
	if velocity.y > 0.0 or velocity.y < -0.8:
		return
	var w3d: World3D = get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var from: Vector3 = global_position + Vector3.UP * 0.05
	var to: Vector3 = global_position - Vector3.UP * (STEP_DOWN_CAST_M - 0.05)
	var hit: Dictionary = space.intersect_ray(
		PhysicsRayQueryParameters3D.create(from, to, 1, [get_rid()]))
	if hit.is_empty():
		return
	if (hit.get("normal", Vector3.UP) as Vector3).y < cos(deg_to_rad(FLOOR_MAX_ANGLE_DEG)):
		return
	var floor_y: float = (hit["position"] as Vector3).y
	# Reach is not permission: the accepted re-seat band stays 0.30 m.
	var drop_m: float = global_position.y - floor_y
	if drop_m > STEP_DOWN_ACCEPT_M or drop_m < -0.02:
		return
	# Only commit when the body fits there. Shape-cast the real capsule at the
	# destination; any overlap (typically the step behind) means wait a frame
	# and slide forward until the capsule has cleared it.
	if col_shape == null or not (col_shape.shape is CapsuleShape3D):
		return
	var dest := global_transform
	dest.origin.y = floor_y
	var q: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	var query_shape: Shape3D = col_shape.shape
	# W7H D2 gate: the shrink is only meaningful in the first frames of a walked
	# drop (the rear of the capsule still grazing the riser). Gating on a fresh
	# step-down grace keeps a long fall (and a mid-ascent airborne frame) on the
	# full capsule, which is what the authored stair flights need.
	if step_down_query_shrink_m > 0.0 and _step_up_guard <= 0.0 \
			and _step_down_grace > STEP_DOWN_GRACE_SEC - STEP_DOWN_SHRINK_WINDOW_SEC:
		# W7H D2 experiment: shrink the query capsule, not the body.
		var cap: CapsuleShape3D = (col_shape.shape as CapsuleShape3D).duplicate() as CapsuleShape3D
		cap.radius = maxf(cap.radius - step_down_query_shrink_m, 0.05)
		cap.height = maxf(cap.height - step_down_query_shrink_m * 2.0, 0.1)
		query_shape = cap
	q.shape = query_shape
	q.transform = dest * Transform3D(Basis(), col_shape.position)
	q.collision_mask = 1
	q.exclude = [get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return
	global_position.y = floor_y
	velocity.y = 0.0
	_step_down_grace = STEP_DOWN_GRACE_SEC


## Designer blocking volumes are invisible collision proxies: they stop the
## player walking through authored space, but they are not walls, ledges or
## grapple anchors. Every traversal probe (mantle, wall climb, zipwire, step-up)
## must treat a hit on one as no hit, while real walls, LevelCollision_* bodies
## and landscape collision stay climbable.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _is_blocking_volume_hit(hit: Dictionary) -> bool:
	if hit.is_empty():
		return false
	return _is_blocking_volume_collider(hit.get("collider"))


## Collider-only form of the blocking-volume contract, for KinematicCollision3D
## results (test_move) which hand back a collider rather than a ray dictionary.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _is_blocking_volume_collider(collider_v: Variant) -> bool:
	if not (collider_v is Node):
		return false
	var collider: Node = collider_v as Node
	return is_instance_valid(collider) and collider.is_in_group("blocking_volume")


## Steam: UTATCharacterMovement mantle selection (TAT.hpp:8803 TryToAutoMantleDuringScramble) —
## native body address STILL_UNVERIFIED, DAM data
## extracted/json/Art/Animation/AnimationDataAssetMaps/Mantle/DAM_*.json
## Per-DAM mantle gating (T01-03): the shipped OSEMantleAnimSet DAMs gate
## by RequiredMode (+ RequiredSpeed on the MovingOnGround sets) and authored
## Height points. Verified sets:
##   Falling (Air) {100,150,200}; Scrambling (Climb) {150,200,250,300};
##   Crouching (Move_Crouch) {50,100,150,200,250,300} (100 -> "vault",
##   AN_CrouchMantle_100); MovingOnGround Walk (no RequiredSpeed)
##   {50..300}, Jog RequiredSpeed 350 {50,100,150,200}, Run RequiredSpeed
##   550 {50,100,150,200}; WallClimb {100}.
## Height semantics: reject above the set max, else nearest authored Height
## point (ties to lower) — STILL_UNVERIFIED (an exact-match or floor/ceil
## read of Height is not proven by the dumps). RequiredSpeed semantics
## (exact vs minimum) is likewise STILL_UNVERIFIED; the ground branch below
## treats 350/550 as minimums (>=550 Run, >=350 Jog, else Walk), the only
## reading under which the three MovingOnGround sets tile the speed axis.
## Pure helper (no state): returns "" when no DAM entry covers the input.
## Port mode strings: "falling", "scrambling", "crouching",
## "moving_on_ground", "wall_climb" (the WallClimb DAM set is covered here
## for purity; current try_auto_mantle wiring maps the port's single
## wall-climb state to Scrambling, see there).
## Steam: DAM_Mantle_* band selection (extracted/json/Art/Animation/AnimationDataAssetMaps/Mantle/)
## — native body STILL_UNVERIFIED
static func mantle_role_for(mode: String, horiz_speed_cm_s: float, height_cm: float) -> String:
	if height_cm < 0.0:
		return ""
	var heights: Array[float] = []
	match mode:
		"falling":
			heights = [100.0, 150.0, 200.0]
		"scrambling":
			heights = [150.0, 200.0, 250.0, 300.0]
		"crouching":
			heights = [50.0, 100.0, 150.0, 200.0, 250.0, 300.0]
		"wall_climb":
			heights = [100.0]
		"moving_on_ground":
			if horiz_speed_cm_s >= 550.0:
				heights = [50.0, 100.0, 150.0, 200.0]
			elif horiz_speed_cm_s >= 350.0:
				heights = [50.0, 100.0, 150.0, 200.0]
			else:
				heights = [50.0, 100.0, 150.0, 200.0, 250.0, 300.0]
		_:
			return ""
	if heights.is_empty() or height_cm > heights[heights.size() - 1]:
		return ""
	var best: float = heights[0]
	var best_dist: float = absf(height_cm - best)
	for h: float in heights:
		var dist: float = absf(height_cm - h)
		if dist < best_dist:
			best = h
			best_dist = dist
	if mode == "crouching" and is_equal_approx(best, 100.0):
		return "vault"
	return "mantle_%03d" % int(best)


## Per-DAM ledge-grab gating (T01-03): shipped OSELedgeAnimSet DAMs
## (extracted/json/Art/Animation/AnimationDataAssetMaps/Ledge/DAM_LedgeGrab_*.json):
##   Mount (RequiredMode Ledge): HeightRange 125-200, HeightOffset 100,
##     AutoEject=true, RootTargetOffset Z 100 -> AN_Climb_Ledge_ToMantle
##     (port role "climb_to_mantle").
##   OnGround (MovingOnGround): 20-100 AE=true -> AN_Mantle_100CM
##     ("mantle_100"); 100-160 AE=true -> AN_Mantle_200CM ("mantle_200");
##     160-220 AE=false -> AN_Climb_Ledge_Idle ("climb_idle", hang).
##   Scramble (Scrambling): 20-200 AE=false -> climb_idle (hang).
##   WallClimb: 150-200 AE=true -> AN_Climb_WallToMantle_200CM
##     (port role "climb_wall").
## Band-boundary inclusivity (shared edges 100/160/200) is STILL_UNVERIFIED;
## bands below are min<=h<=max with the lower band owning each shared edge,
## first authored match wins. Pure helper: returns "" when no band covers
## mode+height. The native band-selection body address is
## STILL_UNVERIFIED (the DAM data above is the authored source).
## Steam: DAM_LedgeGrab_* band selection — native body address STILL_UNVERIFIED, data
## extracted/json/Art/Animation/AnimationDataAssetMaps/Ledge/DAM_LedgeGrab_*.json
## Steam: DAM_LedgeGrab_PlayerBase_* (extracted/json/Art/Animation/AnimationDataAssetMaps/Ledge/) —
## native body STILL_UNVERIFIED
static func ledge_role_for(mode: String, height_cm: float) -> String:
	var role: String = ""
	match mode:
		"ledge":
			if height_cm >= 125.0 and height_cm <= 200.0:
				role = "climb_to_mantle"
		"moving_on_ground":
			if height_cm >= 20.0 and height_cm <= 100.0:
				role = "mantle_100"
			elif height_cm > 100.0 and height_cm <= 160.0:
				role = "mantle_200"
			elif height_cm > 160.0 and height_cm <= 220.0:
				role = "climb_idle"
		"scrambling":
			if height_cm >= 20.0 and height_cm <= 200.0:
				role = "climb_idle"
		"wall_climb":
			if height_cm >= 150.0 and height_cm <= 200.0:
				role = "climb_wall"
	return role


## Steam: UTATCharacterMovement TryToAutoMantleDuringScramble (TAT.hpp:8799,8803)
func try_auto_mantle() -> bool:
	if (not can_act()
			or is_grappling
			or is_wire_hanging
			or is_mantling
			or is_ledge_grabbing
			or not is_inside_tree()):
		return false
	# C4 (B3-15): authored _allowMantleFromCrouch (generated row, fallback true).
	if is_crouching and not _allow_mantle_from_crouch:
		return false
	var w3d := get_world_3d()
	if w3d == null:
		return false
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var fwd: Vector3 = Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z)
	if fwd.length() < 0.05:
		return false
	fwd = fwd.normalized()
	var excl: Array[RID] = [get_rid()]
	var wall_hit: Dictionary = {}
	# W6M: find a 0.50 m ledge: the 0.5/1.1/1.7 wall probes sit at or above its
	# top, so the lowest sample starts below step height to catch the short band
	# that only the jump-mantle may cross.
	for h_off: float in [0.3, 0.5, 1.1, 1.7]:
		var from: Vector3 = global_position + Vector3.UP * h_off
		var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 0.85, 1, excl)
		var hit: Dictionary = space.intersect_ray(q)
		if not hit.is_empty():
			wall_hit = hit
			break
	if wall_hit.is_empty():
		return false
	# A blocking volume in front of a real wall hides it: do not mantle through
	# (or off) the invisible proxy.
	if _is_blocking_volume_hit(wall_hit):
		return false
	var wn: Vector3 = wall_hit.get("normal", Vector3.ZERO) as Vector3
	if absf(wn.y) > 0.35:
		return false
	var wall_in: Vector3 = Vector3(-wn.x, 0.0, -wn.z)
	if wall_in.length() < 0.05:
		return false
	if rad_to_deg(wall_in.normalized().angle_to(fwd)) > _mantle_max_angle_deg:
		return false
	var wp: Vector3 = wall_hit["position"] as Vector3
	# W5A: only mantle a wall the body is actually against. The 0.85 m wall probe
	# reaches the third riser of a stair run while the body stands on the first
	# tread, so an untouched riser 0.5 m ahead read as a mantleable wall and the
	# 0.3 s animation fired mid-climb. A quarter metre past the capsule surface
	# keeps the authored ledge seams (E2E seam at 0.18 m) and rejects stairs.
	var wall_dist_m: float = Vector2(wp.x - global_position.x, wp.z - global_position.z).length()
	if wall_dist_m > CAPSULE_RADIUS_M + 0.25:
		return false
	# W5A: probe the ledge just past the wall face (half the capsule radius)
	# instead of 0.45 m out. On a stair flight the wall hit is the next riser,
	# and 0.45 m forward overshoots the 0.33 m tread onto a tread two or three
	# steps up, which read as a 0.5-0.75 m "ledge" and started a mantle in the
	# middle of the climb. Half a radius stays on any ledge a 0.32 m capsule
	# can actually stand on, and a 0.25 m riser now fails the 0.45 m floor.
	var ledge_probe_m: float = CAPSULE_RADIUS_M * 0.5
	var top_from: Vector3 = Vector3(
		wp.x + fwd.x * ledge_probe_m,
		global_position.y + _mantle_max_height_m + 0.25,
		wp.z + fwd.z * ledge_probe_m,
	)
	var top_to: Vector3 = Vector3(top_from.x, global_position.y + 0.45, top_from.z)
	var top_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(top_from, top_to, 1, excl))
	if top_hit.is_empty():
		return false
	# A real wall whose top is capped by an invisible blocker must not mantle.
	if _is_blocking_volume_hit(top_hit):
		return false
	var ledge_n: Vector3 = top_hit.get("normal", Vector3.ZERO) as Vector3
	if ledge_n.dot(Vector3.UP) < 0.7:
		return false
	var ledge_pos: Vector3 = top_hit["position"] as Vector3
	var ledge_h: float = ledge_pos.y - global_position.y
	if ledge_h < 0.45 or ledge_h > _mantle_max_height_m:
		return false
	# W5A mantle gate: an obstacle inside step height is a walk. Without this a
	# 25 cm riser started the 0.3 s auto-mantle, which cancelled the step assist
	# and read as a hitch at every flight. Require the authored jump press in
	# that band (GE_Traversal_AutoMantle is a jump-triggered montage).
	if ledge_h <= STEP_UP_MAX_M + MANTLE_STEP_GUARD_M and not Input.is_action_pressed("jump"):
		return false
	var need_h: float = 1.05 if is_crouching else _capsule_half_height_m * 2.0
	var head_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(ledge_pos + Vector3.UP * 0.1, ledge_pos + Vector3.UP * need_h, 1, excl))
	if not head_hit.is_empty():
		return false
	# Issue #92 Defect2: the old code lerped global_position straight from start
	# to end with no collision test, teleporting through thin partitions onto
	# far floors. Two upfront validations close it (mirroring _try_step_down's
	# destination shape query; a per-frame test_move/move_and_slide sweep is
	# wrong here — the capsule bottom legitimately grazes the ledge corner on
	# the authored 4 m T1-10-J wall, so a full-shape per-frame sweep would abort
	# real mantles mid-travel).
	var m_start: Vector3 = global_position
	var m_end: Vector3 = ledge_pos + Vector3.UP * 0.05
	# 1) Destination capsule fit: pose the live body capsule (crouched or
	# standing, as built) with its feet at the destination. Any overlap —
	# typically the partition the headroom ray just looked over — means the
	# body cannot occupy the destination, so this is not a ledge.
	if col_shape == null or not (col_shape.shape is CapsuleShape3D):
		return false
	var dest := global_transform
	dest.origin = m_end
	var fq: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	fq.shape = col_shape.shape
	fq.transform = dest * Transform3D(Basis(), col_shape.position)
	fq.collision_mask = 1
	fq.exclude = [get_rid()]
	if not space.intersect_shape(fq, 1).is_empty():
		return false
	# 2) Core-path sweep: the torso core (feet + half-height, the capsule
	# centre) travels start -> end on a 0.1 m sphere probe. The core must never
	# cross solid; a clear forward ray accepts immediately. On a forward hit,
	# the mantle is still the ledge itself when the backward ray from the
	# destination first strikes the same ledge top (normal.y >= 0.7) — or when
	# the hit sits within one capsule radius of the validated ledge top (the
	# 4 m T1-10-J wall grazes 2 cm under the edge). A far face, a second wall,
	# or a blocking volume anywhere on the path rejects the mantle.
	var core_from: Vector3 = m_start + Vector3.UP * _capsule_half_height_m
	var core_to: Vector3 = m_end + Vector3.UP * _capsule_half_height_m
	var fwd_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(core_from, core_to, 1, excl))
	if not fwd_hit.is_empty():
		if _is_blocking_volume_hit(fwd_hit):
			return false
		var ledge_ok: bool = false
		var back_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(core_to, core_from, 1, excl))
		if not back_hit.is_empty() and not _is_blocking_volume_hit(back_hit):
			var back_n: Vector3 = back_hit.get("normal", Vector3.ZERO) as Vector3
			if back_n.y >= 0.7 and back_hit.get("collider") == top_hit.get("collider"):
				ledge_ok = true
		if not ledge_ok:
			var fwd_pos: Vector3 = fwd_hit.get("position", core_from) as Vector3
			if (fwd_hit.get("collider") == top_hit.get("collider")
					and fwd_pos.distance_to(ledge_pos) <= MANTLE_LEDGE_GRAZE_M):
				ledge_ok = true
		if not ledge_ok:
			return false
	# T01-03 per-DAM gating (mantle_role_for): no DAM entry covering this
	# mode/speed/height means no mantle — the old mode-blind height ladder
	# is deleted, with no fallback to it. The _mantleSettings MaxHeight /
	# MaxAngleFacing gates above still apply first. Port mode mapping (the
	# port has one wall-climb state): crest grace inside the Ledge Mount
	# 125-200 cm band keeps climb_to_mantle (DAM_LedgeGrab Mount,
	# AN_Climb_Ledge_ToMantle); any other crest / is_wall_climbing /
	# _was_wall_climbing state maps to Scrambling; crouching next;
	# airborne (not on floor) is Falling; grounded splits MovingOnGround
	# by horizontal velocity cm/s (velocity is the honest source;
	# is_sprinting is not consulted). Role selection runs before any
	# state mutation so a "" reject leaves the body untouched.
	var height_cm: float = ledge_h * 100.0
	var horiz_speed_cm_s: float = Vector2(velocity.x, velocity.z).length() * 100.0
	var mantle_role: String = ""
	if _climb_crest_grace > 0.0 and height_cm >= 125.0 and height_cm <= 200.0:
		mantle_role = "climb_to_mantle" # DAM_LedgeGrab Mount AN_Climb_Ledge_ToMantle
	else:
		var mantle_mode: String = "moving_on_ground"
		if _climb_crest_grace > 0.0 or is_wall_climbing or _was_wall_climbing:
			mantle_mode = "scrambling"
		elif is_crouching:
			mantle_mode = "crouching"
		elif not is_on_floor():
			mantle_mode = "falling"
		mantle_role = mantle_role_for(mantle_mode, horiz_speed_cm_s, height_cm)
	if mantle_role == "":
		return false
	is_mantling = true
	is_wall_climbing = false
	_mantle_t = 0.0
	_mantle_start = m_start
	_mantle_end = m_end
	_fall_peak_y = ledge_pos.y
	_mantle_clip_role = mantle_role
	_climb_crest_grace = 0.0
	# Order matters: _fp_play_action sets _fp_current_clip, and the duration is
	# read from the clip that is actually playing.
	_fp_play_action(_mantle_clip_role)
	_mantle_move_sec = _mantle_move_duration(_mantle_clip_role)
	return true


## C4 (B3-15) ledge-grab: a ledge above the authored ledge-climb maximum
## (_ledgeSettings.ClimbHeight.max 250 cm, generated ledge_climb_height_max_m)
## and at/below mantle MaxHeight catches a hang instead of an instant mantle
## when reached airborne (DAM_LedgeGrab_* hang sets; AN_Climb_Ledge_Idle).
## Grounded walk-in keeps the direct-mantle pin (probe_mantle_clips). Hang
## origin (feet at ledge_top - standing capsule height) is a
## STILL_UNVERIFIED RE gap (needs dump; downgraded 2026-12-11):
## no authored hang-offset constant exists in the dumps. Closer: authored
## hang-offset constant dump (DAM_LedgeGrab_*). Jump/crouch in the
## grab tick transitions to mantle/drop.
## T01-03: the per-DAM ledge bands (ledge_role_for) own the short bands —
## an AutoEject/mantle role returns false here so try_auto_mantle handles
## it; only AE=false climb_idle bands and heights no ledge set covers
## (the >2.5 m hang band gated below) actually hang.
## Steam: DAM_LedgeGrab_* (extracted/json/Art/Animation/AnimationDataAssetMaps/Ledge/) —
## native body STILL_UNVERIFIED; gating port-side (ledge_role_for seam)
func _try_ledge_grab() -> bool:
	if (not can_act()
			or is_grappling
			or is_wire_hanging
			or is_mantling
			or is_ledge_grabbing
			or is_wall_climbing
			or not is_inside_tree()):
		return false
	var w3d := get_world_3d()
	if w3d == null:
		return false
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var fwd: Vector3 = Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z)
	if fwd.length() < 0.05:
		return false
	fwd = fwd.normalized()
	var excl: Array[RID] = [get_rid()]
	var wall_hit: Dictionary = {}
	for h_off: float in [0.3, 0.5, 1.1, 1.7]:
		var from: Vector3 = global_position + Vector3.UP * h_off
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * 0.85, 1, excl))
		if not hit.is_empty():
			wall_hit = hit
			break
	if wall_hit.is_empty() or _is_blocking_volume_hit(wall_hit):
		return false
	var wn: Vector3 = wall_hit.get("normal", Vector3.ZERO) as Vector3
	if absf(wn.y) > 0.35:
		return false
	var wall_in: Vector3 = Vector3(-wn.x, 0.0, -wn.z)
	if wall_in.length() < 0.05:
		return false
	if rad_to_deg(wall_in.normalized().angle_to(fwd)) > _mantle_max_angle_deg:
		return false
	var wp: Vector3 = wall_hit["position"] as Vector3
	var wall_dist_m: float = Vector2(wp.x - global_position.x, wp.z - global_position.z).length()
	if wall_dist_m > CAPSULE_RADIUS_M + 0.25:
		return false
	var ledge_probe_m: float = CAPSULE_RADIUS_M * 0.5
	var top_from: Vector3 = Vector3(
		wp.x + fwd.x * ledge_probe_m,
		global_position.y + _mantle_max_height_m + 0.25,
		wp.z + fwd.z * ledge_probe_m,
	)
	var top_to: Vector3 = Vector3(top_from.x, global_position.y + 0.45, top_from.z)
	var top_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(top_from, top_to, 1, excl))
	if top_hit.is_empty() or _is_blocking_volume_hit(top_hit):
		return false
	var ledge_n: Vector3 = top_hit.get("normal", Vector3.ZERO) as Vector3
	if ledge_n.dot(Vector3.UP) < 0.7:
		return false
	var ledge_pos: Vector3 = top_hit["position"] as Vector3
	var ledge_h: float = ledge_pos.y - global_position.y
	if ledge_h <= _ledge_climb_max_m or ledge_h > _mantle_max_height_m:
		return false
	# T01-03 per-DAM ledge bands: AutoEject/mantle roles (Mount
	# climb_to_mantle, OnGround mantle_100/200, WallClimb climb_wall) must
	# not hang — return false so the caller falls through to
	# try_auto_mantle. AE=false climb_idle (incl. Scramble) and "" (no
	# ledge set covers this height, e.g. the >2.5 m hang band) hang.
	var ledge_role: String = ledge_role_for(
			"scrambling" if _was_wall_climbing else "ledge", ledge_h * 100.0)
	if ledge_role == "climb_to_mantle" or ledge_role == "climb_wall" \
			or ledge_role.begins_with("mantle_"):
		return false
	var hang_h: float = BODY_HEIGHT_CROUCH if is_crouching else BODY_HEIGHT_STANDING
	var hang_pos: Vector3 = Vector3(
		wp.x - fwd.x * (CAPSULE_RADIUS_M + 0.02),
		ledge_pos.y - hang_h,
		wp.z - fwd.z * (CAPSULE_RADIUS_M + 0.02),
	)
	global_position = hang_pos
	is_ledge_grabbing = true
	_ledge_grab_top = ledge_pos
	_ledge_grab_wall = wp
	velocity = Vector3.ZERO
	_fall_peak_y = global_position.y
	_fp_play_action("climb_idle")
	return true


## Steam: DAM_LedgeGrab_* (extracted/json/Art/Animation/AnimationDataAssetMaps/Ledge/) —
## native body STILL_UNVERIFIED; release port-side
func _release_ledge_grab() -> void:
	is_ledge_grabbing = false
	_ledge_grab_top = Vector3.ZERO
	_ledge_grab_wall = Vector3.ZERO


## Seconds one auto-mantle takes: the length of the clip the FP layer is about
## to play (so a re-timed GLB drives the movement automatically), else the
## authored anims_meta length for the band, else the legacy 0.3 s constant.
## The cached clip must belong to the requested role: _fp_play_action leaves
## _fp_current_clip untouched when a role fails to resolve, so a stale clip
## from the previous action would otherwise drive this mantle at the wrong
## speed (e.g. a 050 band gliding at the previous 250 length).
## Steam: DAM_Mantle_* (extracted/json/Art/Animation/AnimationDataAssetMaps/Mantle/) —
## native body STILL_UNVERIFIED; clip-length read port-side
func _mantle_move_duration(role: String) -> float:
	if _fp_use_real_arms and fp_anim_player != null and _fp_current_clip != "" \
			and fp_anim_player.has_animation(_fp_current_clip):
		var want: String = ""
		if _fp_anim_lib != null:
			want = str(_fp_anim_lib.fp_clip_for_role(role))
		if want != "" and _fp_current_clip == want:
			var clip_len: float = fp_anim_player.get_animation(_fp_current_clip).length
			if clip_len > 0.05:
				# Wall-time at the authored playback rate (mantle_300 plays at
				# RateScale 1.5, so 2.583333 s of clip is 1.722222 s of movement).
				var rate: float = 1.0
				if _fp_anim_lib != null and _fp_anim_lib.has_method("fp_role_rate"):
					rate = float(_fp_anim_lib.call("fp_role_rate", role))
				return clip_len / maxf(rate, 0.01)
	return float(MANTLE_MOVE_SEC_BY_BAND.get(role, MANTLE_MOVE_SEC_LEGACY))


## PR #350: every airborne detach in _tick_wall_climb routes through here so a
## controlled descent ends WITH its fall-immunity metadata. The floor landing
## keeps its own order (_track_fall_state applies damage first, then ends the
## descent), so the helper skips the clear when already on the floor.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _detach_wall_climb() -> void:
	is_wall_climbing = false
	_wall_climb_surface = ""
	if climb_down_active and not is_on_floor():
		_end_climb_down()


## Authored climb/scramble tick (Cycle-4, 05-17): the wall-climb dash
## (250 cm/s for the authored 0.1 s WallClimbDashDuration) hands off to the
## authored scramble settings (`_scrambleSettings` 100 cm/s / 0.25 s base;
## Lattice ST12 250 cm/s / 120 s, Ivy ST13 125 cm/s / 120 s) instead of
## detaching. Source: extracted/json/Character/Player/BP_Player_Base.json
## CharMoveComp:10608-10670, producer tools/parse_gameplay.py
## build_scramble_ledge -> character_movement.json scramble rows.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_wall_climb(delta: float, wish: Vector3) -> bool:
	var was_climbing: bool = is_wall_climbing
	if (is_on_floor()
			or is_crouching
			or is_grappling
			or is_wire_hanging
			or is_mantling
			or is_ledge_grabbing
			or not is_inside_tree()):
		_detach_wall_climb()
		return false
	var w3d := get_world_3d()
	if w3d == null:
		_detach_wall_climb()
		return false
	var fwd: Vector3 = Vector3(-global_transform.basis.z.x, 0.0, -global_transform.basis.z.z)
	if fwd.length() < 0.05:
		_detach_wall_climb()
		return false
	fwd = fwd.normalized()
	var from: Vector3 = global_position + Vector3.UP * 1.1
	var hit: Dictionary = w3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + fwd * 0.65, 1, [get_rid()]))
	if hit.is_empty():
		_detach_wall_climb()
		return false
	# Invisible designer blockers are not climbable surfaces (no handholds).
	if _is_blocking_volume_hit(hit):
		_detach_wall_climb()
		return false
	var wn: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
	if absf(wn.y) > 0.35:
		_detach_wall_climb()
		return false
	var pressing_into_wall: bool = (wish.length() > 0.1 and wish.dot(-wn) > 0.3) or Input.is_action_pressed("jump")
	if not pressing_into_wall:
		_detach_wall_climb()
		return false
	# Issue #92 Defect1: the authored gate. Only Lattice / Ivy / ClimbablePipe
	# (raw SurfaceType12/13/24 tags or climbable mesh names) are climbable;
	# Stone/MetalSheet/Glass/Wood walls reject here, whatever the input.
	var climb_surface: String = _wall_climb_surface_name(hit)
	if not _wall_climb_surface_allowed(hit):
		_detach_wall_climb()
		return false
	# Issue #92 + Cycle-4 authored timing: `_wall_climb_speeds()` still
	# records the authored wall-climb dash face (250 cm/s per
	# WallClimbDashDuration 0.1 s; Ivy override 125 cm/s -- datum only, see
	# _scramble_settings), but the VERTICAL climb velocity is the authored
	# scramble speed from attach (base 100 cm/s for 0.25 s; Lattice ST12
	# 250 cm/s / 120 s, Ivy ST13 125 cm/s / 120 s -- Cycle4-05 T1). Past the
	# authored scramble duration the climb detaches -- re-pressing into the
	# wall re-arms (was_climbing reset), so chained scrambles keep the
	# pinned E2E T1-10-E throughput while the 52 s / 130 m free climb
	# stays gone.
	if not was_climbing or climb_surface != _wall_climb_surface:
		_wall_climb_elapsed = 0.0
	_wall_climb_surface = climb_surface
	_wall_climb_elapsed += delta
	var scramble: Dictionary = _scramble_settings(climb_surface)
	var scramble_dur: float = float(scramble.get("duration_s", WALL_CLIMB_DASH_DURATION_FALLBACK))
	var climb_speed: float = float(scramble.get("scramble_speed_m_s", WALL_CLIMB_SPEED))
	if _wall_climb_elapsed > scramble_dur + 0.001 and not climb_down_active:
		_detach_wall_climb()
		return false
	is_wall_climbing = true
	if not was_climbing:
		_fp_play_action("climb_wall")
	if climb_down_active:
		# H-M13: GA_ClimbDown controlled descent. The wall is still validated
		# above, so losing the face ends the descent through the normal
		# detach path; jump cancels into the normal jump branch below.
		if Input.is_action_just_pressed("jump"):
			_end_climb_down()
			_detach_wall_climb()
			return false
		if _cdp_point_active:
			# C4 (B3-22): placed-point descent drives toward the authored
			# IntermediatePoint then FinalPoint. The 2.0 m/s rate is retained
			# STILL_UNVERIFIED RE gap (needs dump; downgraded 2026-12-11):
			# GA_ClimbDown/BP_ClimbDownPoint dumps author no
			# descent-speed constant (only GE_ImmuneToFallDamage). Closer:
			# GA_ClimbDown descent-speed dump.
			var cdp_tgt: Vector3 = _cdp_intermediate_pos
			if global_position.distance_to(_cdp_intermediate_pos) <= 0.05:
				cdp_tgt = _cdp_final_pos
			global_position = global_position.move_toward(cdp_tgt, 2.0 * delta)
			velocity.y = -2.0
			if global_position.distance_to(_cdp_final_pos) <= 0.05:
				_end_climb_down()
				_detach_wall_climb()
				return false
		else:
			velocity.y = -2.0
		velocity.x = -wn.x * 0.5
		velocity.z = -wn.z * 0.5
		_fall_peak_y = global_position.y
		return is_wall_climbing
	# R10: GE_CarryingLargeCarryLoot_Climbing multiplies the authored climb
	# speed by 0.3 while a large-carry relic is on the shoulder.
	# C4 (B3-12): ST13 override surfaces drive velocity from the wall-climb
	# datum (dash speed through the authored dash window, sustained face
	# after); other surfaces keep the scramble-speed accel ramp.
	var carry_mult: float = LootInventoryScript.carry_climb_multiplier()
	var wc_datum: Dictionary = _wall_climb_speeds(climb_surface)
	var wc_sustained: float = float(wc_datum.get("sustained_speed_m_s", -1.0))
	if wc_sustained >= 0.0:
		if _wall_climb_elapsed <= float(wc_datum.get("dash_duration_s", WALL_CLIMB_DASH_DURATION_FALLBACK)):
			velocity.y = float(wc_datum.get("dash_speed_m_s", climb_speed)) * carry_mult
		else:
			velocity.y = move_toward(
				velocity.y, wc_sustained * carry_mult, _wall_climb_accel_m_s2 * delta)
	else:
		velocity.y = move_toward(
			velocity.y,
			climb_speed * carry_mult,
			_wall_climb_accel_m_s2 * delta,
		)
	velocity.x = -wn.x * 0.5
	velocity.z = -wn.z * 0.5
	# Authored Climb.Base is 0.0, so climb_curve is 0 and CLIMB_STAMINA_BURN_FALLBACK
	# (also the authored 0.0) keeps the drain at zero - no invented fallback burn.
	var climb_curve: float = absf(GameData.eval_curve("CT_StaminaSystem", "StaminaPerSecond.Climb.Base", 1.0, 0.0))
	var climb_burn: float = climb_curve if climb_curve > 0.0 else CLIMB_STAMINA_BURN_FALLBACK
	stamina = maxf(0.0, stamina - climb_burn * delta)
	_fall_peak_y = global_position.y
	if stamina <= 0.0:
		_detach_wall_climb()
	return is_wall_climbing


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _get_lean_wall_factor(side_sign: float) -> float:
	if head == null:
		return 1.0
	if side_sign == 0.0:
		return 1.0
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var side: Vector3 = global_transform.basis.x.normalized() * side_sign
	var from: Vector3 = head.global_position
	var to: Vector3 = from + side * LEAN_WALL_CHECK_DIST
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from,
		to,
		1,
		[get_rid()],
	)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return 1.0
	var hit_pos: Vector3 = hit["position"] as Vector3
	var dist: float = from.distance_to(hit_pos)
	return clampf(dist / LEAN_WALL_CHECK_DIST, 0.0, 1.0)


## Steam: ATATCharacter BP_CanBeSneakAttackedByActor (TAT.hpp:4639) — guard-proximity port-side
func _is_guard_within(dist_max: float) -> bool:
	var guards: Array[Node] = get_tree().get_nodes_in_group("guards")
	for g: Node in guards:
		if g is Node3D:
			var guard_node: Node3D = g as Node3D
			if global_position.distance_to(guard_node.global_position) <= dist_max:
				return true
	return false


## Authored per-second disguise drain from the 6 enabled rows of
## DT_DisguiseV3IntegrityReduction: DisguiseTimer (1.0/s), Sprinting (40.0/s),
## GuardProximity (5.0/s <= 1.0 m), Lockpicking (5.0/s, Status.Lockpicking),
## GuardViewCone (10.0/s <= 10.0 m & <= 65 deg); DamageTaken (40.0) in take_damage.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func disguise_drain_rate(
	sprinting: bool,
	guard_near: bool,
	lockpicking: bool = false,
	in_viewcone: bool = false
) -> float:
	var rate: float = DISGUISE_DRAIN_TIMER
	if sprinting:
		rate += DISGUISE_DRAIN_SPRINTING
	if guard_near:
		rate += DISGUISE_DRAIN_GUARD_PROXIMITY
	if lockpicking:
		rate += DISGUISE_DRAIN_LOCKPICKING
	if in_viewcone:
		rate += DISGUISE_DRAIN_GUARD_VIEWCONE
	return rate


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func set_lockpicking_active(active: bool) -> void:
	is_lockpicking = active
	# W9-P2 D1: show/clear the labelled procedural stand-in (no authored
	# lockpick mesh or animation exists — see `_lockpick_standin`).
	_set_lockpick_standin(active)


## W9-P2 D1 — PORT STAND-IN. Builds the procedural pick prop on the 1P rig and
## applies the static pose offset while picking; frees it and restores the rig
## base when picking ends. Null-safe: with no 1P rig (third person, headless
## rig build failure) it is a no-op. This is presentation stand-in only, never
## authored TAT content.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _set_lockpick_standin(active: bool) -> void:
	if not active:
		if _lockpick_standin != null and is_instance_valid(_lockpick_standin):
			_lockpick_standin.queue_free()
		_lockpick_standin = null
		if _lockpick_rig_pos_saved:
			fp_base_rig_pos = _lockpick_base_rig_pos
			_lockpick_rig_pos_saved = false
		return
	if _lockpick_standin != null and is_instance_valid(_lockpick_standin):
		_lockpick_standin.visible = true
		return
	if fp_rig == null or not is_instance_valid(fp_rig):
		return
	var standin := Node3D.new()
	standin.name = "LockpickStandIn"
	standin.position = LOCKPICK_STANDIN_OFFSET
	standin.rotation_degrees = LOCKPICK_STANDIN_ROT_DEG
	standin.set_meta("authored", false)
	standin.set_meta("port_standin",
		"lockpick hands: no authored lockpick mesh/animation exists in the extraction")
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.62, 0.63, 0.66)
	steel.metallic = 0.85
	steel.roughness = 0.35
	var grip_mat := StandardMaterial3D.new()
	grip_mat.albedo_color = Color(0.17, 0.12, 0.08)
	grip_mat.roughness = 0.8
	# Pick shaft: a thin 11 cm rod pointing forward (-Z) from the hand.
	var shaft := MeshInstance3D.new()
	shaft.name = "PickShaft"
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.0022
	shaft_mesh.bottom_radius = 0.0022
	shaft_mesh.height = 0.11
	shaft_mesh.radial_segments = 6
	shaft_mesh.material = steel
	shaft.mesh = shaft_mesh
	shaft.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	shaft.position = Vector3(0.0, 0.0, -0.055)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	standin.add_child(shaft)
	# Bent tip (the pick's hook).
	var tip := MeshInstance3D.new()
	tip.name = "PickTip"
	var tip_mesh := BoxMesh.new()
	tip_mesh.size = Vector3(0.0024, 0.0024, 0.018)
	tip_mesh.material = steel
	tip.mesh = tip_mesh
	tip.position = Vector3(0.0, 0.007, -0.112)
	tip.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	standin.add_child(tip)
	# Handle: short brass-brown grip at the palm.
	var grip := MeshInstance3D.new()
	grip.name = "PickHandle"
	var grip_mesh := CylinderMesh.new()
	grip_mesh.top_radius = 0.008
	grip_mesh.bottom_radius = 0.0095
	grip_mesh.height = 0.045
	grip_mesh.radial_segments = 8
	grip_mesh.material = grip_mat
	grip.mesh = grip_mesh
	grip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	grip.position = Vector3(0.0, 0.0, 0.012)
	grip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	standin.add_child(grip)
	fp_rig.add_child(standin)
	_lockpick_standin = standin
	if not _lockpick_rig_pos_saved:
		_lockpick_base_rig_pos = fp_base_rig_pos
		_lockpick_rig_pos_saved = true
	fp_base_rig_pos = _lockpick_base_rig_pos + LOCKPICK_POSE_RIG_OFFSET


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_guard_viewcone_disguise_decay(delta: float, in_cone: bool) -> void:
	# P1 viewcone call-order: the old code drained immediately AND set the
	# handled flag, so correctness depended on the external call landing before
	# this tick's drain section (and two guards per tick double-drained).
	# Now the call only queues; _tick_sustained_systems consumes once per tick.
	if not disguise_active or not in_cone or delta <= 0.0:
		return
	_pending_viewcone_delta += delta
	_pending_viewcone_in_cone = true


## Steam: UTATDisguiseComponent (TAT.hpp:9354) — viewcone/disguise seam port-side
func _is_in_guard_viewcone() -> bool:
	if not is_inside_tree():
		return false
	var w3d := get_world_3d()
	if w3d == null:
		return false
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var player_eye: Vector3 = global_position + Vector3.UP * 1.3
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if not (g is Node3D):
			continue
		var st: Variant = g.get("state")
		if st is int and int(st) == 5:
			continue
		var gn: Node3D = g as Node3D
		var guard_eye: Vector3 = gn.global_position + Vector3.UP * 1.5
		var to_p: Vector3 = player_eye - guard_eye
		var dist: float = to_p.length()
		if dist > DISGUISE_GUARD_VIEWCONE_M or dist < 0.05:
			continue
		var g_fwd: Vector3 = -gn.global_transform.basis.z
		if g_fwd.length() < 0.05:
			continue
		var ang_deg: float = rad_to_deg(g_fwd.normalized().angle_to(to_p / dist))
		if ang_deg > DISGUISE_GUARD_VIEWCONE_DEG:
			continue
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(guard_eye, player_eye, 1, [get_rid()]))
		if hit.is_empty():
			return true
	return false


## Port-only: damage composite (GAS slice in core/gas; no direct TAT.hpp method anchor verified)
func take_damage(amount: float, source: String = "") -> void:
	if is_downed:
		return
	last_damage_source = source
	# Fall damage is exempt from DT_DisguiseV3IntegrityReduction.DamageTaken:
	# a bad jump must not silently strip the Chameleon's cover.
	if disguise_active and source != "fall":
		# DT_DisguiseV3IntegrityReduction.DamageTaken: EventType
		# AttributeDecrease on Health, IntegrityReduction.Value 40.0,
		# AttributeDeltaMultiplier 1.0 but MaxExtraReductionFromAttributeDelta
		# 0.0, so the health delta adds nothing. InstantCancel is false: damage
		# removes 40 integrity instead of zeroing the disguise outright.
		disguise_integrity = maxf(0.0, disguise_integrity - DISGUISE_DAMAGE_INTEGRITY_LOSS)
		if disguise_integrity <= 0.0:
			disguise_active = false
		disguise_changed.emit(disguise_integrity, disguise_active)
	health = maxf(0.0, health - amount)
	health_changed.emit(health, max_health)
	if source == "fall" and amount > 0.0:
		apply_stagger_fall_damage(STAGGER_DURATION_FALL, "fall")
	if health <= 0.0:
		_enter_downed()


## INF-H05 (#337): short visual baton-hit flash used by guard_ai. Purely
## cosmetic: health, stagger, disguise and downed state are untouched, and the
## method exists on the real player so the guarded caller is no longer dead.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func trigger_damage_flash(color: Color) -> void:
	if _damage_flash_light == null or not is_instance_valid(_damage_flash_light):
		var light: OmniLight3D = OmniLight3D.new()
		light.name = "DamageFlash"
		light.position = Vector3(0.0, 1.0, 0.0)
		light.omni_range = 2.5
		light.omni_attenuation = 1.4
		light.shadow_enabled = false
		add_child(light)
		_damage_flash_light = light
	_damage_flash_light.light_color = color
	_damage_flash_light.light_energy = 3.5
	if _damage_flash_tween != null and _damage_flash_tween.is_valid():
		_damage_flash_tween.kill()
	if not is_inside_tree():
		_damage_flash_light.light_energy = 0.0
		return
	_damage_flash_tween = create_tween()
	_damage_flash_tween.tween_property(_damage_flash_light, "light_energy", 0.0, 0.22) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291);
## MaxInteractionRange (TAT.hpp:10273) — scan algorithm port-side
func get_nearest_interactable() -> Node:
	var best: Node = null
	var best_ground_d: float = INF
	for node: Node in get_tree().get_nodes_in_group("interactables"):
		if not (node is Node3D):
			continue
		var node3d: Node3D = node as Node3D
		# Authored reach qualifies at the capsule centre, so a desk-height prop
		# is not charged the player's full height. Nearest ordering stays on the
		# ground (feet) distance: it is the shipped selection semantics, and an
		# elevated pickup must not outrank the floor-level container the player
		# is standing at (the GC chest still lockpicks under its spawned loot).
		# can_reach_interactable() is also the predicate every action gate uses,
		# so a shown prompt and the action outcome cannot disagree.
		if not can_reach_interactable(node3d):
			continue
		var d: float = global_position.distance_to(node3d.global_position)
		if d >= best_ground_d:
			continue
		# World-geometry LOS (layer 1), no facing cone: the reference lets the
		# player interact from the side. The interactable's own interaction
		# point is used when it exposes one (method or meta), else +0.5 m; the
		# ray stops short of that point so the prop itself cannot occlude.
		# W5A: the standoff used to be capped at half the eye-to-point distance,
		# which for a close player put the endpoint *inside* the prop again. The
		# Den wardrobe's authored point sits 0.48 m behind its front face, so the
		# cap (not the 0.25 constant alone) was what kept the prompt unresolved.
		# The cap is gone: the endpoint is always INTERACT_LOS_STANDOFF_M before
		# the point, or 0.05 m before it for a point closer than the standoff.
		if not _interactable_los_clear(node3d):
			continue
		best_ground_d = d
		best = node
	return best


## World-geometry LOS for one interactable target: eye to the interaction
## point, stopping INTERACT_LOS_STANDOFF_M short so the prop itself cannot
## occlude. The target vault's own VaultBlocker (RID) is excluded: the
## blocker is centred on the aperture point with half-depth 0.65 m (single) /
## 0.675 m (double), deeper than the 0.6 m standoff, so an unfiltered ray
## stops inside it and hides the vault's own prompt. Physical collision and
## LOS against intervening walls are unaffected. Shared by
## get_nearest_interactable() and the KO carried-loot arbitration (an
## occluded carried item must never suppress a disguise steal).
## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; world-LOS gate port-side
func _interactable_los_clear(node3d: Node3D) -> bool:
	var eye: Vector3 = _player_eye_position()
	var point: Vector3 = _interactable_point(node3d)
	var back: Vector3 = eye - point
	var standoff: float = minf(INTERACT_LOS_STANDOFF_M, maxf(0.0, back.length() - 0.05))
	var los_exclude: Array[RID] = [get_rid()]
	if node3d.has_method("get_blocker_rid"):
		var blocker_rid: Variant = node3d.call("get_blocker_rid")
		if blocker_rid is RID and (blocker_rid as RID).is_valid():
			los_exclude.append(blocker_rid as RID)
	return _los_clear(eye, point + back.normalized() * standoff, los_exclude)


## Interaction reach origin: the capsule centre, not the feet. The authored
## 1.75 m targeter range is a body-centre distance; measuring from the feet
## charged the full height of a tall prop, so the Den ledger (Area3D origin
## 0.88 m above the floor) measured 1.9348 m and refused the prompt. Every
## INTERACT reach consumer (prompt, steal-hold, pickpocket) measures from here,
## so the prompt and the action outcome can never disagree. Takedown is NOT an
## interact consumer: it is the documented BLACKJACK_REACH_M combat exception.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func interaction_reach_origin() -> Vector3:
	return global_position + Vector3.UP * (body_height_m() * 0.5)


## The one authored 1.75 m interaction predicate: the capsule centre against an
## interactable's node origin (or an explicit point). The prompt selection and
## guard_ai's pickpocket outcome both call this, so a visible [F] PICK POCKET
## always lands on a reachable guard.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func can_reach_interactable(target: Variant) -> bool:
	var point: Vector3
	if target is Node3D:
		point = (target as Node3D).global_position
	elif target is Vector3:
		point = target as Vector3
	else:
		return false
	return interaction_reach_origin().distance_to(point) < INTERACT_RANGE


## Eye used by interaction / pickpocket / takedown LOS. The live camera is the
## authored 1P eye when present; a headless or detached body falls back to the
## chest height so the checks stay meaningful.
## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; eye-position source port-side
func _player_eye_position() -> Vector3:
	if cam != null and is_instance_valid(cam) and cam.is_inside_tree():
		return cam.global_position
	return global_position + Vector3.UP * 1.2


## True when nothing on the given physics layers blocks the segment. A missing
## world (off-tree fixture) fails open so spawn/UI code never hard-locks.
## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; segment-clear probe port-side
func _los_clear(from: Vector3, to: Vector3, exclude: Array[RID], mask: int = 1) -> bool:
	if not is_inside_tree():
		return true
	var w3d: World3D = get_world_3d()
	if w3d == null or w3d.direct_space_state == null:
		return true
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	return w3d.direct_space_state.intersect_ray(q).is_empty()


## Interaction point a node exposes: get_interact_point()/interaction point
## method first, then the "interaction_point" meta (global position), else the
## node origin + 0.5 m (a readable torso/chest target for containers/doors).
## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; target point port-side
func _interactable_point(node3d: Node3D) -> Vector3:
	if node3d.has_method("get_interact_point"):
		var p: Variant = node3d.call("get_interact_point")
		if p is Vector3:
			return p as Vector3
	if node3d.has_meta("interaction_point"):
		var m: Variant = node3d.get_meta("interaction_point")
		if m is Vector3:
			return m as Vector3
	return node3d.global_position + Vector3.UP * 0.5


## Wave 4 H-H24: device-aware prompts. The keycap follows the bound
## `interact` action (KBM [F], pad [X]); the verbs are unchanged port copy.
## Steam: UTATInteractionTargeterComponent GetCurrentPrompt (TAT.hpp:10292) — prompt strings
## port-side
func get_look_interact_prompt() -> String:
	var ko_guard: Node = _get_nearest_ko_guard()
	if ko_guard != null:
		return InputGlyphs.prompt("interact", "Steal Guard Disguise")
	var n: Node = get_nearest_interactable()
	if n == null:
		return ""
	if n.has_method("get_interact_prompt"):
		return str(n.call("get_interact_prompt"))
	var item_nm: Variant = n.get("item_name")
	if item_nm != null:
		return InputGlyphs.prompt("interact", "Steal %s" % str(item_nm))
	return InputGlyphs.prompt("interact", "Interact")


## KF24/KF25 stacked secondary prompt, shown beneath the primary centre
## prompt: [F] [HOLD] TAKEDOWN over a guard, [F] [HOLD] LOCK on a closed
## unlocked door. Empty when no hold action is available. The carried-prop
## [RMB]/[LT] DROP hint is display-only: F owns the hold-secondary actions.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func get_look_secondary_prompt() -> String:
	if not can_act():
		return ""
	if carried_prop != null and is_instance_valid(carried_prop):
		return InputGlyphs.prompt("secondary_action", UIStrings.loc("Drop").to_upper())
	return get_hold_secondary_prompt()


## The prompts that actually consume the F hold (takedown / container smash /
## door lock). It deliberately does not include the carried-prop DROP hint: that
## is bound to secondary_action (RMB/LT), and returning it here used to defer
## every F press while carrying, delaying taps and breaking hold-to-steal
## (INF-H10). Empty when no genuine hold-secondary is offered.
## Wave 4 H-H24: device-aware hold prompt. The keycap follows the bound
## `interact` action (KBM [F], pad [X]); the verb is unchanged port copy.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func get_hold_secondary_prompt() -> String:
	if _find_nearest_guard(BLACKJACK_REACH_M) != null:
		return InputGlyphs.prompt("interact", "[HOLD] TAKEDOWN")
	var n: Node = get_nearest_interactable()
	if n != null and n.has_method("get_interact_secondary_prompt"):
		return str(n.call("get_interact_secondary_prompt"))
	return ""


## Runs the stacked secondary action on F release after HOLD_INTERACT_SEC.
## Steam: UTATInteractionTargeterComponent GetCurrentPrompt (TAT.hpp:10292) — prompt strings
## port-side; hold-secondary dispatch port-side
func _perform_hold_action() -> void:
	if not can_act():
		return
	var prompted_guard: Node3D = _find_nearest_guard(BLACKJACK_REACH_M)
	if prompted_guard != null:
		_try_blackjack(prompted_guard) # P1: strike the prompted guard, not group-order first.
		return
	var n: Node = get_nearest_interactable()
	if n != null and n.has_method("interact_hold"):
		n.call("interact_hold", self)
		interacted.emit(n)


## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; KO-guard arbitration port-side
func _get_nearest_ko_guard() -> Node:
	if GameState.thief_id != "chameleon" or disguise_active:
		return null
	# CR thread PRRT_kwDOVvr3_87Aags-: nearest-first arbitration across guards.
	# D = nearest eligible disguise candidate (stripped skipped, state 5,
	# <= DISGUISE_STEAL_RANGE, facing rule). L = nearest carried-loot guard
	# (owns the nearest carried-item interactable, else has_carried_item with
	# interaction LOS clear, so an occluded item never suppresses a steal)
	# within INTERACT_RANGE. Same guard: loot wins < INTERACT_RANGE, disguise
	# wins in the 1.75-2.8 m band. Different guards: nearer wins (dD <= dL).
	var origin: Vector3 = interaction_reach_origin()
	var fwd: Vector3 = Vector3.ZERO
	var has_fwd: bool = cam != null
	if has_fwd:
		fwd = -cam.global_transform.basis.z
	var best_d_node: Node = null
	var best_d: float = DISGUISE_STEAL_RANGE
	var loot_guard: Node = null
	var loot_d: float = INTERACT_RANGE
	var nearest_i: Node = get_nearest_interactable()
	if nearest_i != null:
		var owner_g: Variant = nearest_i.get("owner_guard")
		if owner_g is Node and is_instance_valid(owner_g as Node) and (owner_g as Node) is Node3D:
			var owner_d: float = origin.distance_to((owner_g as Node3D).global_position)
			if owner_d < INTERACT_RANGE:
				loot_guard = owner_g as Node
				loot_d = owner_d
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if not (g is Node3D):
			continue
		var guard_node: Node3D = g as Node3D
		var d: float = origin.distance_to(guard_node.global_position)
		if (d < INTERACT_RANGE
				and d < loot_d
				and g.has_method("has_carried_item")
				and bool(g.call("has_carried_item"))
				and _interactable_los_clear(guard_node)):
			loot_guard = g
			loot_d = d
		if bool(g.get_meta("_disguise_stripped", false)):
			continue
		if int(g.get("state")) != 5:
			continue
		if d > best_d:
			continue
		if has_fwd:
			var to_guard: Vector3 = (guard_node.global_position - global_position).normalized()
			var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
			var flat_to: Vector3 = Vector3(to_guard.x, 0.0, to_guard.z).normalized()
			if (flat_fwd.length() > 0.1
					and flat_to.length() > 0.1
					and flat_fwd.dot(flat_to) < -0.2
					and d > 1.2):
				continue
		if not _interactable_los_clear(guard_node):
			continue
		best_d = d
		best_d_node = g
	if loot_guard != null and loot_guard == best_d_node:
		return null if best_d < INTERACT_RANGE else best_d_node
	if loot_guard != null and best_d_node != null:
		return best_d_node if best_d <= loot_d else null
	if loot_guard != null:
		return null
	return best_d_node


## Steam: UTATInteractionTargeterComponent GetCurrentPrompt (TAT.hpp:10292) — prompt strings
## port-side; disguise-steal dispatch port-side
func _try_steal_disguise(guard: Node) -> bool:
	if guard == null or not is_instance_valid(guard):
		return false
	if disguise_active or bool(guard.get_meta("_disguise_stripped", false)):
		return false
	guard.set_meta("_disguise_stripped", true)
	disguise_active = true
	disguise_integrity = 100.0
	disguise_ttl = DISGUISE_ACTIVE_TIME
	disguise_changed.emit(disguise_integrity, disguise_active)
	tool_used.emit("disguise", -1) # P1 tool_used gap (disguise steal path).
	NoiseBus.emit_noise(global_position, 3.0, self, "disguise")
	interacted.emit(guard)
	return true


## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; interact dispatch port-side
func _try_interact() -> void:
	if not can_act():
		return
	var ko_guard: Node = _get_nearest_ko_guard()
	if ko_guard != null:
		_try_steal_disguise(ko_guard)
		return
	var best: Node = get_nearest_interactable()
	if best != null and best.has_method("interact"):
		best.interact(self)
		interacted.emit(best)


## R10: the aimed interactable when it authors a hold-to-steal beat
## (DT_LootInfo TimeTakenToSteal > one frame). null keeps the tap contract.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func get_hold_interactable() -> Node:
	var n: Node = get_nearest_interactable()
	if n == null or not n.has_method("get_interact_hold_seconds"):
		return null
	if bool(n.get_meta("collected", false)):
		return null
	var sec: float = float(n.call("get_interact_hold_seconds"))
	return n if sec > 0.05 else null


## Nearest interactable when it is a health pickup carrying an authored
## hold (world_pickup HEALTH, duck-typed via is_health_pickup). The press
## dispatch consults this before the hold-secondary deferral so the health
## hold cannot be bypassed by an incidental takedown prompt.
## Steam: UTATInteractionTargeterComponent GetCurrentPrompt (TAT.hpp:10292) — prompt strings
## port-side; health-hold route port-side
func _health_hold_interactable() -> Node:
	var n: Node = get_hold_interactable()
	if n == null or not n.has_method("is_health_pickup"):
		return null
	return n if bool(n.call("is_health_pickup")) else null


## The authored steal hold needs the player to stay on the prop: the same
## 1.75 m authored interaction reach decides whether the release lands. It uses
## the one shared predicate, so the hold prompt and release agree.
## Steam: UTATInteractionTargeterComponent GetCurrentTarget (TAT.hpp:10271,10291) — public seam
## get_nearest_interactable; reach predicate port-side
func _hold_target_reachable(target: Node) -> bool:
	return can_reach_interactable(target)


## Steam: UTATAimAssistComponent (TAT.hpp:8339) — ability-key dispatch port-side
func _trigger_thief_ability() -> void:
	if not can_act():
		return
	# Sprint Wave-3 W2 (audit 05 P1): per-ability cooldowns + equip gate.
	# The ability key no longer fires the spider grapple regardless of the
	# equipped tool (the old bypass), and one shared cooldown no longer
	# mutually gates zipwire/disguise.
	match GameState.thief_id:
		"spider":
			if equipped_tool != "zipwire":
				_flag_zipwire_deny("not_equipped")
				return
			_try_spider_grapple()
		"chameleon":
			_use_disguise()
		_:
			# Sprint Wave-3 W2 (audit 05 P1): "moth"/astral deleted. Only two
			# authored thieves exist (DA_CharactersMetadata Character0/1);
			# an unknown thief_id falls back to the spider zipwire path only
			# when zipwire is equipped (never an invented ghost form).
			if equipped_tool == "zipwire":
				_try_spider_grapple()


## Authored zipwire anchor trace (T01-04): the trace length is the authored
## CT_WireLength curve value alone (_wire_length_m) — the shipped
## GetHotwireRange never reads a DA range, so the old invented
## min(_wire_range_m, _wire_length_m) cap is deleted. _wire_range_m still
## binds the DA_StandardToolSettings Hotwire Range datum (2000 cm) for
## data fidelity but must NOT cap this trace.
## Steam: BP_Hotwire_Tool_C::GetHotwireRange (BP graph in
## extracted/json/Gameplay/Tools/PrimaryTools/Hotwire/BP_Hotwire_Tool.json
## GetUpgradeValue->ScalableFloat.GetValueAtLevel over CT_WireLength WireLength (0->1000),(2->1600)
## cm; no DA Hotwire Range read; native addr STILL_UNVERIFIED)
func _zipwire_trace_length_m() -> float:
	return _wire_length_m


## Steam: UTATAimAssistComponent Vrilwire fields MaxVrilwireDistance (TAT.hpp:8331,8339) — reject
## rules port-only
func validate_zipwire_target() -> Dictionary:
	if cam == null or not is_inside_tree():
		return { "valid": false, "pos": Vector3.ZERO, "reason": "no_camera" }
	var w3d := get_world_3d()
	if w3d == null:
		return { "valid": false, "pos": Vector3.ZERO, "reason": "no_world" }
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var from: Vector3 = cam.global_position
	var fwd: Vector3 = -cam.global_transform.basis.z
	var to: Vector3 = from + fwd * _zipwire_trace_length_m()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from,
		to,
		1,
		[get_rid()],
	)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return { "valid": false, "pos": Vector3.ZERO, "reason": "no_hit" }
	# Blocking volumes are not anchors: they are invisible, so hooking one would
	# hang the player on nothing (and on a real anchor hidden behind it).
	if _is_blocking_volume_hit(hit):
		return { "valid": false, "pos": Vector3.ZERO, "reason": "blocking_volume" }
	var hit_pos: Vector3 = hit["position"] as Vector3
	var hit_normal: Vector3 = Vector3.UP
	var normal_var: Variant = hit.get("normal", Vector3.UP)
	if normal_var is Vector3:
		hit_normal = normal_var
	# Anchor surface check: reject point-blank hooks, walkable floor below the
	# thief, and downward anchors (the zipwire only winches up/forward).
	if hit_pos.distance_to(global_position) < GRAPPLE_MIN_RANGE:
		return { "valid": false, "pos": hit_pos, "reason": "too_close" }
	if hit_normal.dot(Vector3.UP) > 0.7 and hit_pos.y < global_position.y + 2.0:
		return { "valid": false, "pos": hit_pos, "reason": "floor" }
	if hit_pos.y < global_position.y - 0.5:
		return { "valid": false, "pos": hit_pos, "reason": "below" }
	# 05-50: carry the collider so _try_spider_grapple can classify a
	# guard/body anchor for the wire-stun application.
	return {
		"valid": true,
		"pos": hit_pos,
		"normal": hit_normal,
		"reason": "ok",
		"collider": hit.get("collider"),
	}


## #254 F2: surface a failed zipwire launch. The fired-hook path used to fail
## silently (no anchor, no charges, cooldown): the hold just cancelled and the
## player saw nothing. Now the HUD gets a transient deny flash plus the
## authored invalid-action cue (Play_UI_Invalid, same family as the
## pickpocket-failure cue). The reason string is probe/debug only; no authored
## text exists for it, so none is surfaced.
## Steam: UTATAimAssistComponent (TAT.hpp:8339) — deny flash port-side
func _flag_zipwire_deny(reason: String) -> void:
	_zipwire_deny_ttl = ZIPWIRE_DENY_FLASH_SEC
	_zipwire_deny_reason = reason
	if AudioManager != null and AudioManager.has_method("play_ui"):
		AudioManager.call("play_ui", "error")


## Steam: UTATAimAssistComponent (TAT.hpp:8339) — grapple port-side
func _try_spider_grapple() -> bool:
	# 05-54: ability-self equip gate (GA_Hotwire_Child_Launch blocked tags) —
	# deny inside the ability, never auto-equip from a caller.
	if equipped_tool != "zipwire":
		_flag_zipwire_deny("not_equipped")
		return false
	if not can_act():
		return false
	if wire_cooldown > 0.0:
		_flag_zipwire_deny("cooldown")
		return is_grappling
	if cam == null:
		return false
	if int(charges.get("grapple", 0)) <= 0:
		_flag_zipwire_deny("no_charges")
		return false
	var check: Dictionary = validate_zipwire_target()
	if check.get("valid", false) != true:
		_flag_zipwire_deny(str(check.get("reason", "no_anchor")))
		return false
	# 05-50: guard/body anchor classification BEFORE the hang teardown.
	_apply_wire_stun_on_anchor(check.get("collider"))
	# A new launch supersedes any cable hang/crank and its cable.
	if is_wire_hanging or _is_cranking:
		_exit_wire_states()
	grapple_target = check["pos"] as Vector3
	# UE-AUDIO zipwire_launch pin (Play_Ability_Hotwire_Cast): fired only on
	# a validated launch, after the anchor checks above.
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "zipwire_launch", global_position)
	is_grappling = true
	_wire_arrival_grace = 0.0
	_note_air_link_start()
	_wire_launch_arming = false
	_wire_launch_hold_sec = 0.0
	grapple_time = 0.0
	charges["grapple"] = int(charges.get("grapple", 0)) - 1
	tool_used.emit("grapple", int(charges.get("grapple", 0)))
	_fp_play_action("zipwire_cast")
	_fp_play_swing()
	wire_cooldown = GameData.eval_curve("CT_Tool_Wire", "WireCooldownSecondary", 1.0, 5.0)
	# 05-57: launch emit removed — authored Hotwire stims attach to crank/
	# travel (Hotwire_Attached 500 cm / ActiveTravel 600 cm), never launch.
	_update_zipwire_cable()
	return true


## 05-50 + C4 (B3-18): wire-launch guard anchor applies CT_Tool_Wire
## WireStunDuration (1.0 s, GE_Stunned_Shocked) unless the target carries
## immunity (KnockedDown/Stunned/Condition.Negative). Dispatches to the
## target's apply_stagger/apply_stun when present and always returns an
## {applied, reason, duration_s} report — never a silent no-op.
## Steam: UTATAimAssistComponent (TAT.hpp:8339) — anchor stun port-side
func _apply_wire_stun_on_anchor(collider: Variant) -> Dictionary:
	var report: Dictionary = {
		"applied": false,
		"reason": "no_target",
		"duration_s": WIRE_STUN_DURATION,
	}
	if collider == null or not (collider is Node):
		return report
	var target: Node = collider as Node
	if not target.is_in_group("guards"):
		report["reason"] = "not_guard"
		return report
	for tag: String in ["knocked_down", "stunned", "condition_negative"]:
		if bool(target.get_meta(tag, false)):
			report["reason"] = "immune:" + tag
			return report
	if target.has_method("apply_stagger"):
		target.call("apply_stagger", WIRE_STUN_DURATION, "wire_stun", "shock")
		report["applied"] = true
		report["reason"] = "apply_stagger"
		return report
	if target.has_method("apply_stun"):
		target.call("apply_stun", WIRE_STUN_DURATION)
		report["applied"] = true
		report["reason"] = "apply_stun"
		return report
	# C4 (B3-18): no silent seam. Guards expose no stun consumer today
	# (knock_out is the full KO, not the authored 1.0 s GE_Stunned_Shocked);
	# report honestly instead of inventing a guard state here.
	push_warning("[thief] wire-stun seam: guard target has no apply_stagger/apply_stun consumer; stun not applied (B3-18 guard-lane closer)")
	report["reason"] = "no_stun_api"
	return report


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _use_slithersap() -> void:
	if not can_act():
		return
	if int(charges.get("slithersap", 0)) <= 0:
		return
	_fp_set_tool("slithersap")
	_fp_play_action("slithersap_throw")
	_fp_play_swing()
	# Sprint Wave-3 W2 (audit 05 P1): authored exploding projectile. The old
	# path raycast an invented 30 m aim point, waited 0.3 s, then teleported
	# the puddle -- no arc/bounce/impact. Now a ballistic projectile flies
	# and detonates on impact (ExplosionDelayTime 0, MinExplosionVelocity
	# 500 cm/s gate inside slithersap_projectile.gd). No InitialSpeed is
	# authored in the cooked dump, so the throw velocity comes from the
	# viewmodel throw arc (cam forward + up bias), never a teleport.
	var origin: Vector3 = global_position + Vector3.UP * 1.4
	var vel: Vector3 = Vector3.ZERO
	if cam != null:
		var fwd: Vector3 = -cam.global_transform.basis.z
		origin = cam.global_position + fwd * 0.5
		vel = (fwd + Vector3.UP * 0.35).normalized() * SLITHERSAP_THROW_SPEED_M_S
	else:
		vel = (-global_transform.basis.z + Vector3.UP * 0.35).normalized() * SLITHERSAP_THROW_SPEED_M_S
	var host: Node = get_parent()
	if host == null:
		push_error("[thief] slithersap throw has no host node; charge kept (UE MagicSlime throw path)")
		return
	charges["slithersap"] = int(charges.get("slithersap", 0)) - 1
	SlithersapProjectileScript.throw_from(host, origin, vel, self, light_probe)
	tool_used.emit("slithersap", int(charges.get("slithersap", 0)))


## Sprint Wave-3 W2: the arm-delay teleport path is retired (projectile
## owns detonation). Kept as a counted no-op seam for the M2 stale-timer
## contract: a stale seq still refunds at most MaxAmmo, never spawns.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _on_sap_armed(seq: int, aim: Vector3) -> void:
	if seq == _sap_seq:
		push_warning("[thief] sap arm callback is retired (W2 projectile path); no puddle spawned")
		return
	charges["slithersap"] = mini(int(charges.get("slithersap", 0)) + 1, SLITHERSAP_CHARGES)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _use_smoke_bomb() -> void:
	if not can_act():
		return
	if int(charges.get("smoke_bomb", 0)) <= 0:
		return
	_fp_set_tool("smoke_bomb")
	_fp_play_action("smoke_throw")
	_fp_play_swing()
	# P1 smoke charge-before-spawn: the charge used to decrement before the
	# spawn path was known, so a missing camera AND missing level spawner ate
	# the charge with no cloud (UE BP_SmokeBomb_Bomb_Tool throw path). Decrement
	# only after a spawn path commits; otherwise fail loudly and keep it.
	var smoke_spawned: bool = false
	var used_projectile: bool = false
	if cam != null and get_parent() != null:
		var fwd: Vector3 = -cam.global_transform.basis.z
		var right: Vector3 = cam.global_transform.basis.x
		var up: Vector3 = cam.global_transform.basis.y
		var origin: Vector3 = cam.global_position + fwd * 0.5 + right * 0.14 - up * 0.05
		SmokeProjectileScript.throw_from(get_parent(), origin, fwd, self, level_ctrl)
		smoke_spawned = true
		used_projectile = true
	elif level_ctrl != null and level_ctrl.has_method("spawn_smoke"):
		var ground: Vector3 = global_position + (-global_transform.basis.z) * 2.5
		level_ctrl.spawn_smoke(ground, 25.0)
		smoke_spawned = true
	if not smoke_spawned:
		push_error("[thief] smoke throw had no camera and no level smoke spawner; charge kept (UE BP_SmokeBomb_Bomb_Tool path)")
		assert(false, "smoke spawn has no valid path")
		return
	charges["smoke_bomb"] = int(charges.get("smoke_bomb", 0)) - 1
	# Sprint Wave-3 W2 (audit 06/appendix 6b): authored smoke is SILENT
	# (zero noise calls in BP_SmokeBomb_WorldActor / BP_Projectile_SmokeBomb).
	# The invented 7 m "smoke" detonation noise is deleted at both sites.
	tool_used.emit("smoke_bomb", int(charges.get("smoke_bomb", 0)))


## Throws a distraction bottle (secondary_action) when a bottle charge is
## held. Speed/noise are documented approximations (see thrown_bottle.gd);
## charges decrement and the HUD bottle count follows the charges dict.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _throw_bottle() -> void:
	if not can_act():
		return
	if int(charges.get("bottle", 0)) <= 0:
		return
	if cam == null:
		return
	_fp_play_swing()
	charges["bottle"] = int(charges.get("bottle", 0)) - 1
	var fwd: Vector3 = -cam.global_transform.basis.z
	var origin: Vector3 = cam.global_position + fwd * 0.6
	var host: Node = get_parent()
	if host == null:
		host = self
	ThrownBottleScript.throw_from(host, origin, fwd, self)
	tool_used.emit("bottle", int(charges.get("bottle", 0)))


## Lane C3 (issue #338, KF091): physical prop carry. Attaches the prop to a
## CarryAnchor in front-lower camera space (0, -0.35, -0.75), disables its
## collision while held, and reports it via _is_carrying() + the [LT]/[RMB]
## DROP secondary prompt. Returns false when already carrying (or when the
## prop cannot attach) so the caller falls back to its +1 bottle grant.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func pickup_prop(prop: Node) -> bool:
	if not (prop is Node3D):
		return false
	if carried_prop != null and is_instance_valid(carried_prop):
		return false
	if cam == null:
		return false
	if _carry_anchor == null or not is_instance_valid(_carry_anchor):
		_carry_anchor = Node3D.new()
		_carry_anchor.name = "CarryAnchor"
		_carry_anchor.position = Vector3(0.0, -0.35, -0.75)
		cam.add_child(_carry_anchor)
	var prop3d: Node3D = prop as Node3D
	_carried_prev_parent = prop3d.get_parent()
	if prop3d is CollisionObject3D:
		var co: CollisionObject3D = prop3d as CollisionObject3D
		_carried_prev_layer = co.collision_layer
		_carried_prev_mask = co.collision_mask
		co.collision_layer = 0
		co.collision_mask = 0
	if prop3d is RigidBody3D:
		(prop3d as RigidBody3D).freeze = true
	if prop3d.has_method("set_highlighted"):
		prop3d.call("set_highlighted", false)
	if prop3d.is_in_group("interactables"):
		prop3d.remove_from_group("interactables")
	if prop3d.get_parent() != null:
		prop3d.get_parent().remove_child(prop3d)
	_carry_anchor.add_child(prop3d)
	prop3d.position = Vector3.ZERO
	carried_prop = prop3d
	return true


## Lane C3 (issue #338, KF091): wall-raycast clearance + floor snap onto the
## previous parent (or the current host). The carry anchor is camera-lower
## space, so dropping the raw anchor position floats the prop mid-air
## (INF-L03); a downward world ray lands it on the first walkable surface.
## Bottle charges are untouched: throw resumes once nothing is carried.


## True when the carried prop is a throwable bottle pickup (world_pickup
## THROWABLE kind). Grants use the same authored +1 rate; carrying does
## not consume a bottle charge (the prop IS the charge).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _is_carried_bottle() -> bool:
	if carried_prop == null or not is_instance_valid(carried_prop):
		return false
	if carried_prop.has_meta("pickup_kind"):
		return str(carried_prop.get_meta("pickup_kind")) == "throwable"
	var kind_v: Variant = carried_prop.get("kind")
	return kind_v is int and int(kind_v) == 0 # Kind.THROWABLE == 0


## Throw the physically carried bottle prop (W2): detach, restore
## collision, launch via ThrownBottle, grant nothing extra.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _throw_carried_bottle() -> void:
	var prop3d: Node3D = carried_prop
	carried_prop = null
	if prop3d.get_parent() != null:
		prop3d.get_parent().remove_child(prop3d)
	if prop3d is CollisionObject3D:
		(prop3d as CollisionObject3D).collision_layer = _carried_prev_layer
		(prop3d as CollisionObject3D).collision_mask = _carried_prev_mask
	if _carried_prev_parent != null and is_instance_valid(_carried_prev_parent):
		_carried_prev_parent.add_child(prop3d)
	elif get_parent() != null:
		get_parent().add_child(prop3d)
	else:
		add_child(prop3d)
	var origin: Vector3 = global_position + Vector3.UP * 1.3
	var fwd: Vector3 = -global_transform.basis.z
	if cam != null:
		fwd = -cam.global_transform.basis.z
		origin = cam.global_position + fwd * 0.6
	ThrownBottleScript.throw_from(get_parent() if get_parent() != null else self, origin, fwd, self)
	if is_instance_valid(prop3d):
		prop3d.queue_free()
	tool_used.emit("bottle", int(charges.get("bottle", 0)))


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func drop_carried_prop() -> void:
	if carried_prop == null or not is_instance_valid(carried_prop):
		carried_prop = null
		return
	var prop3d: Node3D = carried_prop
	carried_prop = null
	var drop_pos: Vector3 = prop3d.global_position
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.05:
		fwd = Vector3(0, 0, -1)
	fwd = fwd.normalized()
	if is_inside_tree():
		var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
		# Horizontal wall clearance: stop short of the first world surface.
		# #365: cast from the player origin, not the prop: the carry anchor
		# sits 0.75 m ahead and can already be past a wall face, so a ray
		# starting at the prop only sees the far side and drops through it.
		var ray_origin: Vector3 = Vector3(global_position.x, drop_pos.y, global_position.z)
		var anchor_fwd: float = maxf(0.0, (drop_pos - ray_origin).dot(fwd))
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			ray_origin, ray_origin + fwd * (anchor_fwd + 1.2), 1)
		q.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(q)
		var clearance: float = anchor_fwd + 1.2
		if not hit.is_empty():
			clearance = maxf(0.05, ray_origin.distance_to(hit.get("position", ray_origin)) - 0.2)
		drop_pos = ray_origin + fwd * clearance
		# Floor snap: from above the toss point straight down onto walkable
		# world geometry (mask 1). A ceiling/ramp contact (normal below the
		# floor threshold) is ignored so the prop never snaps upward.
		var fq: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			drop_pos + Vector3.UP * 2.0,
			drop_pos + Vector3.DOWN * 6.0,
			1,
		)
		fq.exclude = [get_rid()]
		var floor_hit: Dictionary = space.intersect_ray(fq)
		if not floor_hit.is_empty():
			var normal_v: Variant = floor_hit.get("normal", Vector3.UP)
			if normal_v is Vector3 and (normal_v as Vector3).y >= 0.35:
				var surface: Vector3 = floor_hit.get("position", drop_pos) as Vector3
				drop_pos.y = surface.y + 0.02
	if prop3d.get_parent() != null:
		prop3d.get_parent().remove_child(prop3d)
	if _carried_prev_parent != null and is_instance_valid(_carried_prev_parent):
		_carried_prev_parent.add_child(prop3d)
	elif get_parent() != null:
		get_parent().add_child(prop3d)
	else:
		add_child(prop3d)
	prop3d.global_position = drop_pos
	if prop3d is CollisionObject3D:
		var co2: CollisionObject3D = prop3d as CollisionObject3D
		co2.collision_layer = _carried_prev_layer
		co2.collision_mask = _carried_prev_mask
	if prop3d is RigidBody3D:
		var rb: RigidBody3D = prop3d as RigidBody3D
		rb.freeze = false
		rb.apply_central_impulse(fwd * 2.0 + Vector3.UP * 1.0)
	if not prop3d.is_in_group("interactables"):
		prop3d.add_to_group("interactables")
	_carried_prev_parent = null


## Nearest guard inside the real 25 m / 9 deg cone. Returns null when empty.
## Steam: BP_Pickpocket_Tool TargetMaxRange/view-angle consts (see header :842-843) — selection
## algorithm port-side
func pickpocket_select_target(candidates: Array, from_pos: Vector3, fwd: Vector3) -> Node:
	var flat_fwd: Vector3 = Vector3(fwd.x, 0.0, fwd.z)
	if flat_fwd.length() < 0.1:
		return null
	flat_fwd = flat_fwd.normalized()
	var best: Node = null
	var best_d: float = PICKPOCKET_RANGE
	for c: Variant in candidates:
		if not (c is Node3D):
			continue
		var n3d: Node3D = c as Node3D
		var to: Vector3 = n3d.global_position - from_pos
		var d: float = to.length()
		if d > PICKPOCKET_RANGE or d < 0.1:
			continue
		var flat_to: Vector3 = Vector3(to.x, 0.0, to.z)
		if flat_to.length() < 0.05:
			continue
		if rad_to_deg(flat_fwd.angle_to(flat_to.normalized())) > PICKPOCKET_CONE_DEG:
			continue
		if d < best_d:
			best_d = d
			best = c
	return best


## True when the mark is facing the player within MaximumFacingAngleToBlock
## (30 deg): the attempt fails.
## Steam: BP_PickpocketFairy_FollowActor MaximumFacingAngleToBlock 30deg
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json)
func pickpocket_is_blocked(guard: Node3D, player_pos: Vector3) -> bool:
	if guard == null:
		return true
	var to_player: Vector3 = player_pos - guard.global_position
	to_player.y = 0.0
	if to_player.length() < 0.05:
		return false
	var gf: Vector3 = -guard.global_transform.basis.z
	gf.y = 0.0
	if gf.length() < 0.05:
		return false
	return rad_to_deg(gf.normalized().angle_to(to_player.normalized())) <= FAIRY_BLOCK_ANGLE_DEG


## Fairy flight time for a steal run (m/s, capped at FairyLifeDuration).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func fairy_travel_time(dist: float) -> float:
	return minf(maxf(dist, 0.0) / FAIRY_SPEED, FAIRY_LIFE)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _is_carrying() -> bool:
	# H1-1: only a physically carried world prop gates traversal, and that gate
	# is authored: GA_Dash_C authors blocked tags [Condition.Negative,
	# Status.Carrying, Status.AbilitiesDisabled] (gameplay/abilities_runtime.json,
	# from extracted GA_Dash.json), i.e. the UE game blocks Dash while a prop is
	# physically carried. Loot-bag inventory (GameState.carried_loot) is NOT that
	# state: the authored large-carry model is slow-not-blocked
	# (GE_CarryingLargeCarryLoot 0.6 walk / 0.3 climb, Primary = Drop), so bag
	# entries must not disable Dash/Dodge.
	return carried_prop != null and is_instance_valid(carried_prop)


# B1 authored abilities (issue #276).
## Wave 4 #348 overlap rule: a new dash/dodge CANCELS the older action, so at
## most one impulse is ever live and each lock still ends with its own timer.
## Rationale: the newer impulse overwrites velocity, so keeping the older flag
## would hold the steering lock past its impulse with no gameplay meaning.
## Authored constants/cooldowns below are untouched.
## #276: the authored Dash cooldown comes from GA_Dash_C's linked
## GE_Dash_Cooldown_C (HasDuration 10.0 s, owned tag Cooldown.Dash) via
## gameplay/abilities_runtime.json. The DASH_COOLDOWN constant is the documented
## fallback for a tree without the payload; on the shipped extract they agree.
var _gas: RefCounted = null


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _gas_asc() -> RefCounted:
	if _gas == null:
		_gas = AbilitySystemScript.new()
		var path := "res://data/generated/gameplay/gas.json"
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_gas.call("load_gas_data", parsed)
	return _gas


## Steam: GA_Dash_C cooldown GE (extracted/json) — authored cooldown read port-side
func _authored_dash_cooldown() -> float:
	var gd: Node = get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_ability_record") and gd.has_method("get_effect_record"):
		var ga: Dictionary = gd.call("get_ability_record", "GA_Dash_C") as Dictionary
		var ge_name: String = str(ga.get("cooldown_ge", ""))
		if ge_name != "":
			var ge: Dictionary = gd.call("get_effect_record", ge_name) as Dictionary
			var dur: Variant = ge.get("duration", null)
			if dur is Dictionary:
				var v: float = float((dur as Dictionary).get("value", 0.0))
				if v > 0.0:
					return v
	return DASH_COOLDOWN


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
## Steam: GA_Dash_C (extracted/json/Gameplay/Defensive/Dash/GA_Dash.json:
##   ActivationRequiresMoveInput, blocked [Condition.Negative,
##   Status.Carrying, Status.AbilitiesDisabled], no cost, cooldown
##   GE_Dash_Cooldown_C HasDuration 10.0 s granting Cooldown.Dash)
##   — single gate (REAP-MOTION): when gas.json authored GA_Dash data is
##   loaded, try_activate's result IS the gate (null blocks, instance
##   remaining mirrors into dash_cooldown for hint readers only, ticked
##   from the GAS instance in _physics_process). The float fallback runs
##   only when gas.json/GA_Dash data is absent. No dual clocks.
func _use_dash() -> void:
	if not can_act():
		return
	var gas = _gas_asc()
	var gas_authoritative: bool = gas != null \
		and bool(gas.call("has_ability_def", "GA_Dash_C"))
	if not gas_authoritative and dash_cooldown > 0.0:
		return
	if _is_carrying():
		return
	# Sprint Wave-3 W2 (audit 05 P1): GA_Dash ActivationRequiresMoveInput --
	# an idle dash must not boost forward. No move input (and not airborne
	# with velocity) refuses. ApplyFallImmunity is awarded for the dash
	# window (meta consumed by the fall gate).
	var _move_in: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward",
	)
	var _planar_now: float = Vector2(velocity.x, velocity.z).length()
	# Authored ActivationRequiresMoveInput: live move input OR existing
	# planar velocity above the idle epsilon (0.01 m/s -- the boost path's
	# own threshold; a real moving dash starts from walk speed ~3.6 m/s).
	if _move_in.length() < 0.1 and _planar_now < 0.01:
		return
	if gas_authoritative:
		# Authoritative gate, before any impulse: null == blocked or on
		# the authored 10.0 s GE_Dash_Cooldown. Result is used, not ignored.
		var cd_inst = gas.call("try_activate", "GA_Dash_C")
		if cd_inst == null:
			return
		var rem: float = float(gas.call("cooldown_remaining", "GA_Dash_C"))
		dash_cooldown = rem if rem >= 0.0 else _authored_dash_cooldown()
	set_meta("fall_immunity", true)
	_exit_wire_states()
	is_grappling = false
	is_wire_hanging = false
	# #348: starting a dash cancels an in-flight dodge (older impulse is gone).
	dodge_active = false
	dodge_timer = 0.0
	# #365: boost horizontal XZ only; a falling/rising player keeps velocity.y
	# instead of amplifying the full 3D velocity along its normalized axis.
	var fall_y: float = velocity.y
	var horiz_vel: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	if horiz_vel.length() < 0.01:
		var dash_fwd: Vector3 = -global_transform.basis.z
		dash_fwd.y = 0.0
		if dash_fwd.length() < 0.05:
			dash_fwd = Vector3(0.0, 0.0, -1.0)
		horiz_vel = dash_fwd.normalized() * DASH_SPEED_BOOST
	else:
		horiz_vel = horiz_vel.normalized() * (horiz_vel.length() + DASH_SPEED_BOOST)
	velocity = Vector3(horiz_vel.x, fall_y, horiz_vel.z)
	dash_active = true
	dash_timer = DASH_DURATION
	if not gas_authoritative:
		dash_cooldown = _authored_dash_cooldown()
	_fp_play_action("dash")
	tool_used.emit("dash", int(charges.get("dash", 0)))
	# STILL_UNVERIFIED RE gap (05-02/03, needs dump; downgraded 2026-12-11):
	# 3.0 m "dash" noise is invented (no Noise
	# property in GA_Dash/BP_Dash_Tool/DT_GearMetadata dumps); retained
	# pending GA ubergraph dump or Steam footage measurement.
	NoiseBus.emit_noise(global_position, 3.0, self, "dash")


## True when this dodge press event ALSO matches the `sprint` action (the
## authored Shift/L3 double-bind). Mouse side buttons are dodge-only and
## return false, so they keep the instant path.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _dodge_press_also_sprints(event: InputEvent) -> bool:
	if event.is_action_pressed("sprint"):
		return true
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		return k.physical_keycode == KEY_SHIFT or k.keycode == KEY_SHIFT
	return false


## Advance the deferred shared-key dodge (called every physics tick). Past
## DODGE_SPRINT_HOLD_SEC the press belongs to sprint; the release must not
## fire a late dodge.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_dodge_tap(delta: float) -> void:
	if _dodge_tap_elapsed < 0.0:
		return
	_dodge_tap_elapsed += delta
	if _dodge_tap_elapsed > DODGE_SPRINT_HOLD_SEC:
		_dodge_tap_expired = true


## B2-21: desktop focus loss / pause suspends every gesture the InputMap
## would otherwise freeze mid-hold (sprint poll, wire crank, dodge tap,
## crouch-hold). Called by InputContext.on_focus_lost() and the HUD pause
## path; InputContext releases the actions themselves.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func reset_input_gesture_state() -> void:
	_dodge_tap_elapsed = -1.0
	_dodge_tap_expired = false
	_crouch_hold_active = false
	_pad_look_edge_seconds = 0.0
	if is_wire_hanging:
		_detach_wire_hang()
	elif _is_cranking:
		_end_wire_crank(false)
	_interact_hold_ms = -1
	_hold_target = null
	_hold_required_sec = 0.0
	_interact_hold_sec = -1.0
	interact_hold_progress = 0.0


## Steam: UTATGameplayAbility_Dodge (TAT.hpp:9959) — dodge ability port-side
func _do_dodge() -> void:
	if not can_act():
		return
	if dodge_cooldown > 0.0:
		return
	if _is_carrying():
		return
	_exit_wire_states()
	# #348: starting a dodge cancels an in-flight dash (older impulse is gone).
	dash_active = false
	dash_timer = 0.0
	var dir: Vector3 = -global_transform.basis.z
	var input_vec: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward",
	)
	if input_vec.length() > 0.1:
		dir = (global_transform.basis.x * input_vec.x + -global_transform.basis.z * input_vec.y).normalized()
	if not is_on_floor():
		_do_jump_dodge(dir)
		return
	# Sprint Wave-3 W2 (audit 05 P1): authored stamina costs (CT_StaminaSystem):
	# Dodge -5/s (GE_ConsumeStamina_Dodge), Blackjack Light -10 (WeaponAttack
	# .Light; Heavy -20 row exists but is not wired in the port), regen 1.0 s
	# delay, Dash 0 (no CostGameplayEffectClass -- cooldown only).
	_spend_stamina("StaminaPerSecond.Dodge", 5.0)
	velocity = dir * (DODGE_DISTANCE / DODGE_DURATION)
	dodge_active = true
	dodge_timer = DODGE_DURATION
	dodge_cooldown = DODGE_COOLDOWN
	_fp_play_action("dodge")
	NoiseBus.emit_noise(global_position, 2.0, self, "dodge")


## Steam: UTATGameplayAbility_Dodge (TAT.hpp:9959) — air dodge port-side
func _do_jump_dodge(dir: Vector3) -> void:
	# #348: the air-dodge path cancels an in-flight dash like _do_dodge does.
	dash_active = false
	dash_timer = 0.0
	_spend_stamina("StaminaPerSecond.Dodge", 5.0)
	velocity = dir * (DODGE_DISTANCE / DODGE_DURATION) + Vector3.UP * 2.0
	dodge_active = true
	dodge_timer = DODGE_DURATION
	dodge_cooldown = DODGE_COOLDOWN
	_fp_play_action("jump_dodge")


## Steam: GA_ClimbDown (extracted/json) — controlled descent port-side
func _try_climb_down() -> bool:
	if not can_act():
		return false
	climb_down_active = true
	velocity.y = -2.0
	set_meta("fall_immunity", true)
	return true


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _end_climb_down() -> void:
	climb_down_active = false
	_cdp_point_active = false
	_cdp_intermediate_pos = Vector3.ZERO
	_cdp_final_pos = Vector3.ZERO
	if has_meta("climb_down_source"):
		remove_meta("climb_down_source")
	if has_meta("fall_immunity"):
		remove_meta("fall_immunity")


## C4 (B3-22): nearest authored ClimbDownPoint (meta-tagged node carrying
## cdp_intermediate_pos/cdp_final_pos, shaped from BP_ClimbDownPoint_Base
## IntermediatePoint/FinalPoint transforms) within interaction reach.
## Search radius 2.5 m is a STILL_UNVERIFIED RE gap stand-in (needs dump;
## downgraded 2026-12-11) for the authored
## InteractionBoxTrigger volume until level serialization stamps it.
## Steam: BP_ClimbDownPoint_Base Intermediate/FinalPoint (extracted/json) — point search port-side
func _find_climb_down_point() -> Node3D:
	if not is_inside_tree():
		return null
	var best: Node3D = null
	var best_d: float = 2.5
	var stack: Array = [get_tree().root]
	while not stack.is_empty():
		var n_v: Variant = stack.pop_back()
		if not (n_v is Node):
			continue
		var n: Node = n_v as Node
		for c_v: Variant in n.get_children():
			stack.append(c_v)
		if n is Node3D and n.has_meta("climb_down_point") and n.has_meta("cdp_final_pos"):
			var d: float = global_position.distance_to((n as Node3D).global_position)
			if d < best_d:
				best_d = d
				best = n as Node3D
	return best


## C4 (B3-22): start the placed-point descent (GA_ClimbDown owns
## GE_ImmuneToFallDamage; no point = refuse, no invented fall).
## Steam: BP_ClimbDownPoint_Base + GA_ClimbDown (extracted/json) — descent start port-side
func _try_climb_down_point() -> bool:
	if not can_act():
		return false
	var pt: Node3D = _find_climb_down_point()
	if pt == null:
		return false
	_cdp_intermediate_pos = pt.get_meta(
		"cdp_intermediate_pos",
		pt.get_meta("cdp_final_pos"),
	) as Vector3
	_cdp_final_pos = pt.get_meta("cdp_final_pos") as Vector3
	_cdp_point_active = true
	climb_down_active = true
	velocity.y = 0.0
	set_meta("fall_immunity", true)
	set_meta("climb_down_source", "point")
	return true


## Steam: UTATGameplayAbility_HeightenedSenses (TAT.hpp:10000) — ability class port-side
func _toggle_heightened_senses() -> void:
	heightened_senses_active = not heightened_senses_active
	_update_heightened_senses()


## Steam: UTATGameplayAbility_HeightenedSenses (TAT.hpp:10000) — ability class port-side
func _update_heightened_senses() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null:
		return
	var state: String = "Listening" if heightened_senses_active else "Normal"
	if am.has_method("set_state"):
		am.call("set_state", "Player_HeightenedSenses", state)


# B2 authored stagger/combat abilities (issue #276).
## H-M13 caller census (full repo, not just player/): the core apply_stagger /
## end_stagger HAVE gameplay callers (guard_ai.gd:888 guard melee, ranged_attack.gd:155
## guard ranged, thief line ~3060 fall damage, cause_stagger_from_body_check).
## The thin aliases below (start/begin/_apply/_start/_do/stagger, the five
## apply_stagger_* variant shims, _end/is/get/caused/apply_to) have no gameplay
## callers outside probes; they are kept as delegate shims (no divergent logic:
## every one forwards to apply_stagger) and pinned by probe_abilities_b2 +
## probe_player_ai_wave5. _apply_fall_damage honors the fall_immunity metadata
## set by _try_climb_down.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _set_stagger_variant(variant: String, active: bool) -> void:
	staggered_base_active = (variant == "base") and active
	staggered_aoe_active = (variant == "aoe") and active
	staggered_default_active = (variant == "default") and active
	staggered_fall_damage_active = (variant == "fall_damage") and active
	staggered_from_chain_active = (variant == "from_chain") and active


## Port-only: stagger composite (no TAT.hpp stagger class anchor verified)
func apply_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	if is_downed:
		return
	staggered = true
	stagger_active = true
	stagger_timer = maxf(stagger_timer, duration)
	stagger_duration = duration
	stagger_source = source
	stagger_variant = variant
	_set_stagger_variant(variant, true)
	velocity = Vector3.ZERO
	dash_active = false
	dash_timer = 0.0
	dodge_active = false
	dodge_timer = 0.0
	if is_wire_hanging or _is_cranking:
		_detach_wire_hang()
	_release_ledge_grab()
	# PR #350: a stagger ends the controlled descent through _end_climb_down
	# so the fall_immunity metadata clears with the flag. Clearing only the
	# flag left stale immunity: the next free-fall landing skipped damage.
	_end_climb_down()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func start_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func begin_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _start_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _do_stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func stagger(
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> void:
	apply_stagger(duration, source, variant)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_base(duration: float = STAGGER_DURATION_DEFAULT, source: String = "") -> void:
	apply_stagger(duration, source, "base")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_aoe(duration: float = STAGGER_DURATION_AOE, source: String = "") -> void:
	apply_stagger(duration, source, "aoe")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_default(duration: float = STAGGER_DURATION_DEFAULT, source: String = "") -> void:
	apply_stagger(duration, source, "default")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_fall_damage(
	duration: float = STAGGER_DURATION_FALL,
	source: String = "fall",
) -> void:
	apply_stagger(duration, source, "fall_damage")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_from_chain(
	duration: float = STAGGER_DURATION_CHAIN,
	source: String = "chain",
) -> void:
	apply_stagger(duration, source, "from_chain")


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func end_stagger() -> void:
	staggered = false
	stagger_active = false
	stagger_timer = 0.0
	stagger_duration = 0.0
	stagger_source = ""
	stagger_variant = ""
	_set_stagger_variant("", false)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _end_stagger() -> void:
	end_stagger()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func is_staggered() -> bool:
	return staggered or stagger_active


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func get_staggered() -> bool:
	return staggered or stagger_active


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func cause_stagger_from_body_check(target: Node) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("apply_stagger"):
		target.call("apply_stagger", STAGGER_DURATION_DEFAULT, "body_check", "from_body_check")
		return true
	if target.has_method("apply_stagger_default"):
		target.call("apply_stagger_default", STAGGER_DURATION_DEFAULT, "body_check")
		return true
	return false


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _cause_stagger_from_body_check(target: Node) -> bool:
	return cause_stagger_from_body_check(target)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func apply_stagger_to(
	target: Node,
	duration: float = STAGGER_DURATION_DEFAULT,
	source: String = "",
	variant: String = "base",
) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("apply_stagger"):
		target.call("apply_stagger", duration, source, variant)
		return true
	return false


## 05-40 seam: tap entry-point retained for direct-drive probes/tests.
## Normal play arms via _arm_fairy_acquire and reaches here only after the
## 0.5 s hold completes (_tick_fairy_hold -> _deploy_fairy_now).
## Steam: BP_PickpocketFairy_FollowActor CDO
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json);
## UTATPickpocketableComponent (TAT.hpp:11418)
func _use_pickpocket_fairy() -> void:
	_deploy_fairy_now()


## Steam: BP_PickpocketFairy_FollowActor CDO
## (extracted/json/Gameplay/Tools/PrimaryTools/Pickpocket/BP_PickpocketFairy_FollowActor.json) —
## deploy mechanics port-side
func _deploy_fairy_now() -> void:
	if not can_act():
		return
	if _pickpocket_fairy_deployed:
		return
	if pickpocket_cooldown > 0.0:
		return
	pickpocket_cooldown = PICKPOCKET_COOLDOWN
	_fp_set_tool("fairy")
	_fp_play_action("fairy_deploy")
	_fp_play_swing()
	charges["pickpocket_fairy"] = PICKPOCKET_INFINITE_DISPLAY
	var fwd: Vector3 = -global_transform.basis.z
	if cam != null:
		fwd = -cam.global_transform.basis.z
	var target: Node = pickpocket_select_target(
		get_tree().get_nodes_in_group("guards"),
		global_position,
		fwd,
	)
	if target == null or not (target is Node3D):
		tool_used.emit("pickpocket_fairy", PICKPOCKET_INFINITE_DISPLAY)
		return
	var mark: Node3D = target as Node3D
	if pickpocket_is_blocked(mark, global_position):
		# 05-39: invented 8 m FAIRY_FAIL_RADIUS_M emit deleted (no FailRadius/
		# Noise property in any Pickpocket CDO). Blocked = silent deny flash.
		tool_used.emit("pickpocket_fairy", PICKPOCKET_INFINITE_DISPLAY)
		return
	# Sprint Wave-3 W2 (audit 05 P1): persistent follow actor. The old tap-
	# cast orb flew to a snapshot point and stole the nearest WORLD loot in
	# an invented 10 m radius. The fairy now chases the mark and steals from
	# the mark's inventory (pickpocket_fairy.gd). _on_fairy_arrived seq
	# machinery is retired with the orb.
	_fairy_seq += 1
	# 05-39: invented 3.0 m "fairy" spawn emit deleted with the fail radius
	# (no Noise source in the Pickpocket CDOs); deploy is silent.
	var fairy: Node3D = PickpocketFairyScript.deploy(
		get_parent(),
		global_position,
		mark,
		self,
	) as Node3D
	if fairy != null:
		_pickpocket_fairy_deployed = true
		fairy.tree_exited.connect(_on_pickpocket_fairy_tree_exited, CONNECT_ONE_SHOT)
	tool_used.emit("pickpocket_fairy", PICKPOCKET_INFINITE_DISPLAY)


## Deployed gate release: the live fairy ended (arrived/failed/freed), so
## the Infinite GE lifts and a new deploy is allowed again.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _on_pickpocket_fairy_tree_exited() -> void:
	_pickpocket_fairy_deployed = false


## 05-39: _on_fairy_arrived retired (the follow-actor in pickpocket_fairy.gd
## owns chase/block/steal). Kept as a silent no-op seam for direct-drive
## probes: the invented FAIRY_FAIL_RADIUS_M emit is deleted at every site
## (no FailRadius/Noise property in any Pickpocket CDO), so a blocked mark
## here produces no noise and no steal.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _on_fairy_arrived(mark: Node, throw_pos: Vector3, seq: int) -> void:
	if seq != _fairy_seq:
		return
	if not is_instance_valid(mark) or not (mark is Node3D):
		return
	pickpocket_is_blocked(mark as Node3D, throw_pos) # evaluated; emit deleted (05-39)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _find_nearest_guard(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = max_dist
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if not (g is Node3D):
			continue
		var st: Variant = g.get("state")
		if st is int and int(st) == 5:
			continue
		var guard_node: Node3D = g as Node3D
		var d: float = interaction_reach_origin().distance_to(guard_node.global_position)
		if d < best_d and _takedown_geometry_ok(guard_node):
			best_d = d
			best = guard_node
	return best


## Takedown/blackjack geometry gate: clear world LOS from the player eye to the
## guard torso, and the player must not be in front of the guard. Guard forward
## is -Z (same convention as guard_ai._can_see_player); a forward dot above
## 0.35 means the player is in front -> refuse. Behind and side are allowed,
## and no facing cone is imposed on pickpocketing.
## Steam: UTATCombatFunctionLibrary CanPerformStealthTakedownAgainst (TAT.hpp:9078) —
## geometry gate port-side
func _takedown_geometry_ok(guard_node: Node3D) -> bool:
	if guard_node == null or not is_instance_valid(guard_node):
		return false
	var to_player: Vector3 = global_position - guard_node.global_position
	to_player.y = 0.0
	if to_player.length() < 0.05:
		# Point-blank overlap: no side to strike from.
		return false
	var fwd: Vector3 = -guard_node.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() > 0.05 and fwd.normalized().dot(to_player.normalized()) > 0.35:
		return false
	var exclude: Array[RID] = [get_rid()]
	var body: PhysicsBody3D = guard_node as PhysicsBody3D
	if body != null:
		exclude.append(body.get_rid())
	return _los_clear(
		_player_eye_position(),
		guard_node.global_position + Vector3.UP * 1.2,
		exclude,
	)


## Authored stamina spend (CT_StaminaSystem curve rows, generated
## game/data/generated/gameplay/character_movement stamina block is NOT
## the source -- the curve table is, via GameData.eval_curve like sprint).
## Dodge -5, WeaponAttack.Light -10 (Heavy -20 exists but unwired).
## Dash spends 0 (GA_Dash has no CostGameplayEffectClass; cooldown only).
## Regen delay 1.0 s after any spend (GE_Stamina_Regen gate).
## Steam: ATATCharacter _staminaRtpc (TAT.hpp:4603) — stamina spend port-side
func _spend_stamina(curve_key: String, fallback_cost: float) -> void:
	var cost: float = absf(GameData.eval_curve("CT_StaminaSystem", curve_key, 1.0, -fallback_cost))
	stamina = maxf(0.0, stamina - cost)
	_stamina_regen_delay_s = 1.0
	_emit_stamina_if_changed()


## Steam: UTATCombatFunctionLibrary PerformStealthTakedown (TAT.hpp:9065) — takedown port-side
func _try_blackjack(preferred: Node3D = null) -> void:
	# P1 prompt/target mismatch: the hold action prompts off _find_nearest_guard
	# but the old loop struck group-order first, so the struck guard could differ
	# from the prompted one. The prompted guard leads; the loop is the fallback.
	if not can_act():
		return
	_spend_stamina("StaminaPerSecond.WeaponAttack.Light", 10.0)
	_fp_set_tool("blackjack")
	_fp_play_action("blackjack_swing")
	_fp_play_swing()
	tool_used.emit("blackjack", -1) # P1 tool_used gap.
	if head != null and cam != null:
		var swing_dir: Vector3 = -cam.global_transform.basis.z
		var swing_pos: Vector3 = head.global_position + swing_dir * 0.7
		VfxManager.spawn_blackjack_swing(get_parent(), swing_pos, swing_dir)
	_play_blackjack_camera_punch()
	var base_dmg: float = GameData.eval_curve(
		"CT_Tool_Blackjack",
		"BlackjackDamageLight",
		1.0,
		BLACKJACK_LIGHT_DMG,
	)
	var heavy_dmg: float = GameData.eval_curve(
		"CT_Tool_Blackjack",
		"BlackjackDamageHeavy",
		1.0,
		BLACKJACK_HEAVY_DMG,
	)
	if heavy_dmg <= 0.0:
		heavy_dmg = base_dmg
	for g: Node in _blackjack_candidates(preferred):
		if not (g is Node3D):
			continue
		var guard_node: Node3D = g as Node3D
		if interaction_reach_origin().distance_to(guard_node.global_position) > BLACKJACK_REACH_M:
			continue
		if not g.has_method("take_knockout"):
			continue
		var guard_state: int = int(g.get("state"))
		if guard_state == 5: # Alertness.KNOCKED_OUT: already down, not a target
			continue
		if not _takedown_geometry_ok(guard_node):
			# Wall between player and guard, or the player is in front of the
			# guard: refuse without knocking the guard out.
			continue
		var final_dmg: float = base_dmg
		if guard_state == 0 or guard_state == 1:
			var to_player: Vector3 = (global_position - guard_node.global_position).normalized()
			var guard_back: Vector3 = guard_node.global_transform.basis.z.normalized()
			var behind_dot: float = guard_back.dot(to_player)
			if behind_dot > 0.25:
				final_dmg = heavy_dmg
		_queue_blackjack_hit(guard_node, final_dmg)
		return


## P1 prompt/target mismatch: prompted (nearest) guard first, group order after.
## Steam: UTATCombatFunctionLibrary FindStealthTakedownTarget (TAT.hpp:9077) — candidates port-side
func _blackjack_candidates(preferred: Node3D) -> Array[Node]:
	var candidates: Array[Node] = []
	if preferred != null and is_instance_valid(preferred):
		candidates.append(preferred)
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if g != (preferred as Node):
			candidates.append(g)
	return candidates


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _play_blackjack_camera_punch() -> void:
	if cam == null:
		return
	if _bj_punch_tween != null and _bj_punch_tween.is_valid():
		_bj_punch_tween.kill()
	var base_pitch: float = cam.rotation.x
	var base_roll: float = cam.rotation.z
	_bj_punch_tween = create_tween()
	_bj_punch_tween.tween_property(cam, "rotation:x", base_pitch + deg_to_rad(-4.0), 0.08)
	_bj_punch_tween.parallel().tween_property(cam, "rotation:z", base_roll + deg_to_rad(2.0), 0.08)
	_bj_punch_tween.tween_property(cam, "rotation:x", base_pitch, 0.14)
	_bj_punch_tween.parallel().tween_property(cam, "rotation:z", base_roll, 0.14)


## Takedown attacker handoff (thief 3P form): plays the stealth-takedown
## attacker montage on the firing thief rig (mesh_root 3P skeleton), synced
## with the guard victim montage (guard_ai play_takedown_vic, role
## "takedown_vic"). Both halves are AN_StealthTakedown_GuardEnforcer__Atk/_Vic
## (3.500 s each, same authored pair -- RE-F-11). Camera punch + takedown
## counter + noise are kept by the caller; this is the animation half only.
## The 3P body is made visible for the montage under a temporary third-person
## camera. No-op (loud UE-path warning, never a crash) when the 3P body failed
## to load, the manifest lacks the clip, or the skeletons share no bones -- the
## strike path still applies.
## Steam: UTATCombatFunctionLibrary (TAT.hpp:9065) — attacker montage port-side
func _tp_takedown_atk_start(target: Node3D = null) -> void:
	_tp_takedown_stop() # P2: kill a stale attacker montage before replaying so swings never layer.
	var skel := _tp_crank_body_skel()
	if skel == null:
		return
	var host := skel.get_parent() as Node
	if host == null:
		return
	var player := host.get_node_or_null("TPTakedownPlayer") as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		player.name = "TPTakedownPlayer"
		host.add_child(player)
		player.root_node = player.get_path_to(host)
	var clip_name := ""
	if player.has_animation(TAKEDOWN_ATK_CLIP):
		clip_name = TAKEDOWN_ATK_CLIP
	else:
		var lib = ThiefAnimLib.new()
		if not lib.setup("club", skel):
			push_warning("BlackjackTakedown3P: no 3P takedown player, skeleton bind failed (UE clip TAT/Content/Art/Animation/Base/Anim/Synced/AN_StealthTakedown_GuardEnforcer__Atk_Montage)")
			return
		clip_name = str(lib.ensure_tp_takedown_atk_clip(player, TAKEDOWN_ATK_ROLE))
	if clip_name == "" or not player.has_animation(clip_name):
		push_warning("BlackjackTakedown3P: takedown Atk clip no-op on 3P rig, manifest lacks clip or zero shared bones (UE clip TAT/Content/Art/Animation/Base/Anim/Synced/AN_StealthTakedown_GuardEnforcer__Atk_Montage)")
		return
	player.play(clip_name, FP_ANIM_BLEND)
	_tp_takedown_present(player.get_animation(clip_name).length, target)


## Port-only: Godot lifecycle glue (no UE equivalent)
func _process(delta: float) -> void:
	_update_first_person(delta)
	# Authored notify timing (RE-F-06/RE-F-12) and the takedown presentation
	# (RE-F-11) are wall-clock/player-position driven, not physics driven, so
	# they keep the authored seconds when the physics rate differs.
	_tick_pending_melee(delta)
	_tick_takedown_presentation(delta)
	# P2 smoke preview: 32-ray ballistic sweep throttled to 10 Hz (was every
	# rendered frame; same PROP_SCAN_INTERVAL discipline as prop highlight).
	_smoke_preview_accum += delta
	if _smoke_preview_accum >= PROP_SCAN_INTERVAL:
		_smoke_preview_accum = 0.0
		_update_smoke_trajectory()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_first_person_rig() -> void:
	if cam == null:
		return
	if fp_rig != null and is_instance_valid(fp_rig):
		return
	fp_tool_id = equipped_tool
	fp_rig = Node3D.new()
	fp_rig.name = "FirstPersonRig"
	cam.add_child(fp_rig)
	fp_rig.position = Vector3.ZERO
	fp_base_rig_pos = fp_rig.position
	if _try_build_real_fp_arms():
		_fp_use_real_arms = true
	else:
		_fp_use_real_arms = false
		_build_procedural_fp_hands()
	fp_tool_root = Node3D.new()
	fp_tool_root.name = "ToolRoot"
	fp_tool_root.position = Vector3(0.28, -0.18, -0.62)
	if _fp_use_real_arms:
		_attach_fp_tool_to_hand()
	if fp_tool_root.get_parent() == null:
		fp_rig.add_child(fp_tool_root)
	_fp_set_tool(fp_tool_id)
	if _fp_use_real_arms:
		_update_fp_anim_state()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _get_fp_mat_loader() -> Node:
	if _fp_mat_loader == null or not is_instance_valid(_fp_mat_loader):
		_fp_mat_loader = LevelLoaderScript.new()
		_fp_mat_loader.name = "FPMaterialLoader"
		add_child(_fp_mat_loader)
	return _fp_mat_loader


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _bind_ue_mesh_materials(root_node: Node, ue_mesh_path: String) -> void:
	if root_node == null or ue_mesh_path == "":
		return
	var loader: Node = _get_fp_mat_loader()
	if loader == null:
		return
	var db: Variant = loader.get("_mesh_mats_db")
	var slots_v: Variant = (db as Dictionary).get(ue_mesh_path, null) if db is Dictionary else null
	if not (slots_v is Array):
		var db_low: Variant = loader.get("_mesh_mats_db_lower")
		if db_low is Dictionary:
			slots_v = (db_low as Dictionary).get(ue_mesh_path.to_lower(), null)
	if not (slots_v is Array):
		return
	var slots: Array = slots_v as Array
	for child: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var count: int = mini(mi.mesh.get_surface_count(), slots.size())
		for s: int in range(count):
			var mat_path: String = str(slots[s])
			if mat_path == "":
				continue
			var mat: Material = loader.call("get_material_for_ue", mat_path) as Material
			if mat != null:
				mi.set_surface_override_material(s, mat)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _set_cast_shadow_recursive(
	root_node: Node,
	mode: GeometryInstance3D.ShadowCastingSetting,
) -> void:
	if root_node is GeometryInstance3D:
		(root_node as GeometryInstance3D).cast_shadow = mode
	for child: Node in root_node.get_children():
		_set_cast_shadow_recursive(child, mode)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
static func _ensure_vm_shaders() -> void:
	if _vm_opaque_shader == null:
		_vm_opaque_shader = Shader.new()
		_vm_opaque_shader.code = """shader_type spatial;
render_mode depth_draw_opaque, specular_schlick_ggx;

uniform float vm_fov_deg = 85.0;
uniform float vm_scale = 0.5;
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float roughness_val = 0.78;
uniform float metallic_val = 0.0;
uniform float specular_val = 0.5;
uniform float uv_scale = 1.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform bool use_albedo_tex = false;
uniform bool use_normal_tex = false;
uniform bool use_orm_tex = false;
uniform bool use_emission_tex = false;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// UE's first-person view-space scale: halving xyz leaves screen placement
	// unchanged while pulling the VM into the near half of the depth range.
	// The old z-only 0.996..0.78 remap is gone.
	view_pos.xyz *= vm_scale;
	float cur_fy = abs(PROJECTION_MATRIX[1][1]);
	float vm_fy = 1.0 / tan(radians(vm_fov_deg) * 0.5);
	float fov_scale = vm_fy / max(cur_fy, 0.0001);
	mat4 vm_proj = PROJECTION_MATRIX;
	vm_proj[0][0] *= fov_scale;
	vm_proj[1][1] *= fov_scale;
	POSITION = vm_proj * view_pos;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec4 alb = use_albedo_tex ? texture(albedo_tex, uv) : vec4(1.0);
	ALBEDO = alb.rgb * albedo_tint.rgb;
	if (use_orm_tex) {
		vec3 orm = texture(orm_tex, uv).rgb;
		AO = orm.r;
		ROUGHNESS = clamp(orm.g * roughness_val, 0.04, 1.0);
		METALLIC = clamp(orm.b * metallic_val, 0.0, 1.0);
	} else {
		ROUGHNESS = clamp(roughness_val, 0.04, 1.0);
		METALLIC = clamp(metallic_val, 0.0, 1.0);
	}
	SPECULAR = specular_val;
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
	if (use_emission_tex) {
		// max(emission_energy, 1.0) defeated the 0.65 VM cap and ignore
		// EmissiveTint; the authored energy and colour must both apply.
		EMISSION = texture(emission_tex, uv).rgb * emission_color * emission_energy;
	} else if (emission_energy > 0.001) {
		EMISSION = emission_color * emission_energy;
	}
}
"""
	if _vm_opaque_cull_disabled_shader == null:
		_vm_opaque_cull_disabled_shader = Shader.new()
		_vm_opaque_cull_disabled_shader.code = _vm_opaque_shader.code.replace(
			"render_mode depth_draw_opaque, specular_schlick_ggx;",
			"render_mode depth_draw_opaque, cull_disabled, specular_schlick_ggx;"
		)
	if _vm_glass_shader == null:
		_vm_glass_shader = Shader.new()
		_vm_glass_shader.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform float vm_fov_deg = 85.0;
uniform float vm_scale = 0.5;
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear, repeat_enable;
uniform sampler2D opacity_tex : hint_default_white, filter_linear, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear, repeat_enable;
uniform sampler2D orm_tex : hint_default_white, filter_linear, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0);
uniform float opacity_scale = 1.0;
uniform float roughness_val = 0.2;
uniform float metallic_val = 0.0;
uniform float specular_val = 0.5;
uniform float uv_scale = 1.0;
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform vec3 fresnel_color : source_color = vec3(0.0);
uniform float fresnel_power = 3.0;
uniform float fresnel_strength = 0.0;
uniform bool use_albedo_tex = false;
uniform bool use_opacity_tex = false;
uniform bool use_normal_tex = false;
uniform bool use_orm_tex = false;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Same UE view-space first-person scale as the opaque VM shader.
	view_pos.xyz *= vm_scale;
	float cur_fy = abs(PROJECTION_MATRIX[1][1]);
	float vm_fy = 1.0 / tan(radians(vm_fov_deg) * 0.5);
	float fov_scale = vm_fy / max(cur_fy, 0.0001);
	mat4 vm_proj = PROJECTION_MATRIX;
	vm_proj[0][0] *= fov_scale;
	vm_proj[1][1] *= fov_scale;
	POSITION = vm_proj * view_pos;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec4 alb = use_albedo_tex ? texture(albedo_tex, uv) : vec4(1.0);
	ALBEDO = alb.rgb * albedo_tint.rgb;
	float op_sample = use_opacity_tex ? texture(opacity_tex, uv).r : (use_albedo_tex ? alb.a : 1.0);
	ALPHA = clamp(op_sample * albedo_tint.a * opacity_scale, 0.0, 1.0);
	if (use_orm_tex) {
		vec3 orm = texture(orm_tex, uv).rgb;
		AO = orm.r;
		ROUGHNESS = clamp(orm.g * roughness_val, 0.04, 1.0);
		METALLIC = clamp(orm.b * metallic_val, 0.0, 1.0);
	} else {
		ROUGHNESS = clamp(roughness_val, 0.04, 1.0);
		METALLIC = clamp(metallic_val, 0.0, 1.0);
	}
	SPECULAR = specular_val;
	if (use_normal_tex) {
		NORMAL_MAP = texture(normal_tex, uv).rgb;
	}
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), fresnel_power);
	EMISSION = emission_color * emission_energy + fresnel_color * fresnel_strength * fres;
}
"""


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _wrap_material_for_vm(src_mat: Material) -> ShaderMaterial:
	const VM_EMISSION_CAP := 0.65
	_ensure_vm_shaders()
	var smat := ShaderMaterial.new()
	if src_mat is ShaderMaterial:
		var src_sh := src_mat as ShaderMaterial
		smat.shader = _vm_glass_shader
		smat.set_shader_parameter("vm_fov_deg", FP_VM_FOV_DEG)
		smat.set_shader_parameter("vm_scale", FP_VM_SCALE)
		for p_name: String in [
			"albedo_tex", "opacity_tex", "normal_tex", "orm_tex",
			"albedo_tint", "opacity_scale", "roughness_val", "metallic_val",
			"specular_val", "uv_scale", "emission_color", "emission_energy",
			"use_albedo_tex", "use_opacity_tex", "use_normal_tex", "use_orm_tex",
		]:
			var val: Variant = src_sh.get_shader_parameter(p_name)
			if val != null:
				smat.set_shader_parameter(p_name, val)
		return smat
	var std := src_mat as StandardMaterial3D
	if std == null:
		smat.shader = _vm_opaque_shader
		smat.set_shader_parameter("vm_fov_deg", FP_VM_FOV_DEG)
		smat.set_shader_parameter("vm_scale", FP_VM_SCALE)
		return smat
	var is_trans: bool = std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if is_trans:
		smat.shader = _vm_glass_shader
		smat.set_shader_parameter("opacity_scale", 1.0)
		smat.set_shader_parameter("use_opacity_tex", false)
	else:
		smat.shader = _vm_opaque_cull_disabled_shader if std.cull_mode == BaseMaterial3D.CULL_DISABLED else _vm_opaque_shader
	smat.set_shader_parameter("vm_fov_deg", FP_VM_FOV_DEG)
	smat.set_shader_parameter("vm_scale", FP_VM_SCALE)
	smat.set_shader_parameter("albedo_tint", std.albedo_color)
	smat.set_shader_parameter("roughness_val", std.roughness)
	var metal_v: float = 1.0 if (std.metallic_texture != null and std.metallic <= 0.001) else std.metallic
	smat.set_shader_parameter("metallic_val", metal_v)
	smat.set_shader_parameter("specular_val", std.metallic_specular)
	smat.set_shader_parameter("uv_scale", std.uv1_scale.x)
	smat.set_shader_parameter("use_albedo_tex", std.albedo_texture != null)
	if std.albedo_texture != null:
		smat.set_shader_parameter("albedo_tex", std.albedo_texture)
	smat.set_shader_parameter("use_normal_tex", std.normal_enabled and std.normal_texture != null)
	if std.normal_enabled and std.normal_texture != null:
		smat.set_shader_parameter("normal_tex", std.normal_texture)
	var has_orm: bool = std.roughness_texture != null
	smat.set_shader_parameter("use_orm_tex", has_orm)
	if has_orm:
		smat.set_shader_parameter("orm_tex", std.roughness_texture)
	if std.emission_enabled:
		var vm_e: float = minf(std.emission_energy_multiplier, VM_EMISSION_CAP)
		assert(vm_e <= VM_EMISSION_CAP + 0.001, "TongCap: viewmodel emission exceeds cap")
		print(
			"TongCap: viewmodel emission_energy=",
			vm_e,
			" cap=",
			VM_EMISSION_CAP,
			" (loader PBR tongs/3P clamped to mission glow 0.65)",
		)
		smat.set_shader_parameter(
			"emission_color",
			Vector3(std.emission.r, std.emission.g, std.emission.b),
		)
		smat.set_shader_parameter("emission_energy", vm_e)
		if not is_trans:
			smat.set_shader_parameter("use_emission_tex", std.emission_texture != null)
			if std.emission_texture != null:
				smat.set_shader_parameter("emission_tex", std.emission_texture)
	if std.has_meta("fresnel_strength"):
		var fc: Color = std.get_meta("fresnel_color", Color(0.75, 0.92, 1.0)) as Color
		smat.set_shader_parameter("fresnel_color", Vector3(fc.r, fc.g, fc.b))
		smat.set_shader_parameter("fresnel_power", float(std.get_meta("fresnel_power", 2.5)))
		smat.set_shader_parameter("fresnel_strength", float(std.get_meta("fresnel_strength", 0.0)))
	return smat


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_viewmodel_isolation(root_node: Node) -> void:
	if root_node == null:
		return
	for child: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s: int in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			var vm_mat: ShaderMaterial = _wrap_material_for_vm(mat)
			mi.set_surface_override_material(s, vm_mat)


## Real 1P viewmodel (BP_Player_Thief_Spider.Mesh1P_UpperBody):
## SK_ThiefNisha__BodyUpper attached under the camera with retargeted 1P clips.
## SK_ThiefNisha__BodyUpper faces +Z in glTF Y-up (like 3P meshes), so it is
## rotated 180 deg around Y and shifted down by the authored 1P eye height
## (instead of inverting camera_position's +90 deg X root basis, which pitched
## the torso onto its back). Identity scale is kept (mesh bounds already in
## meters).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _try_build_real_fp_arms() -> bool:
	_fp_arm_skel = null
	_fp_arm_holder = null
	fp_anim_player = null
	_fp_anim_lib = null
	_fp_tool_on_bone = false
	if not ResourceLoader.exists(THIEF_1P_UPPER_GLB):
		return false
	var packed: PackedScene = ResourceLoader.load(THIEF_1P_UPPER_GLB) as PackedScene
	if packed == null:
		return false
	var holder := Node3D.new()
	holder.name = "RealArms"
	fp_rig.add_child(holder)
	var inst: Node = packed.instantiate()
	inst.name = "BodyUpper1P"
	holder.add_child(inst)
	var skels := inst.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		holder.queue_free()
		return false
	var sk := skels[0] as Skeleton3D
	if sk == null or sk.get_bone_count() == 0:
		holder.queue_free()
		return false
	var cam_bone: int = -1
	for bone_name in FP_CAM_BONES:
		cam_bone = sk.find_bone(bone_name)
		if cam_bone >= 0:
			break
	if cam_bone < 0:
		holder.queue_free()
		return false
	var inst3d := inst as Node3D
	if inst3d == null:
		holder.queue_free()
		return false
	# 1P camera anchor: the authored UE eye height, not the GLB
	# camera_position rest (1.61 m). Spider BaseEyeHeight 77.875 cm over the
	# 89 cm capsule half-height = 1.66875 m, so arms/tool sit ~6 cm lower to
	# match the authored framing (KU/KF16/KF17/KF24). Mesh scale stays 1.0.
	var cam_origin := Vector3(0.0, _stand_head_m, 0.0)
	inst3d.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	inst3d.position = Vector3(cam_origin.x, -cam_origin.y, cam_origin.z)
	_bind_ue_mesh_materials(
		inst3d,
		"/Game/Art/Animation/ThiefNisha/Skin/Base/SK_ThiefNisha__BodyUpper",
	)
	_set_cast_shadow_recursive(inst3d, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_apply_viewmodel_isolation(inst3d)
	_fp_arm_holder = holder
	_fp_arm_skel = sk
	if not _setup_fp_anims():
		holder.queue_free()
		_fp_arm_skel = null
		_fp_arm_holder = null
		return false
	return true


## Retargets the 1P clips onto the 1P arm skeleton. Any failure
## (manifest, GLB, zero shared bones) returns false for the fallback path.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _setup_fp_anims() -> bool:
	fp_anim_player = null
	_fp_anim_lib = null
	if _fp_arm_skel == null or _fp_arm_holder == null:
		return false
	var lib = ThiefAnimLib.new()
	if not lib.setup("club", _fp_arm_skel):
		return false
	var skel_parent := _fp_arm_skel.get_parent() as Node
	if skel_parent == null:
		return false
	var player := lib.build_fp_player(_fp_arm_skel, skel_parent, _fp_arm_holder)
	if player == null or lib.applied_clip_count() < 3:
		return false
	_fp_anim_lib = lib
	fp_anim_player = player
	_fp_current_clip = ""
	return true


## Attaches fp_tool_root to the 1P right-hand bone via BoneAttachment3D
## (weapon_r_1p first, then hand fallbacks). Without a matching bone the
## tool root stays parentless and the caller keeps the camera-relative
## fallback.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _attach_fp_tool_to_hand() -> void:
	_fp_tool_on_bone = false
	if _fp_arm_skel == null or not is_instance_valid(_fp_arm_skel):
		return
	var bone_idx: int = -1
	for bone_name in FP_TOOL_BONES:
		bone_idx = _fp_arm_skel.find_bone(bone_name)
		if bone_idx >= 0:
			break
	if bone_idx < 0:
		return
	var attach := BoneAttachment3D.new()
	attach.name = "ToolBoneAttachment"
	_fp_arm_skel.add_child(attach)
	attach.bone_idx = bone_idx
	attach.add_child(fp_tool_root)
	fp_tool_root.position = Vector3.ZERO
	fp_tool_root.rotation = Vector3.ZERO
	_fp_tool_on_bone = true


## Authored playback rate for an FP role (AnimationPlayer.speed_scale): the
## UE montage RateScale from the dump (FP_ROLE_RATES in animation_library.gd;
## only mantle_300 deviates from 1.0 at 1.5). Role-driven rates keep the
## one-shot parkour clips (mantle/vault/climb/dash/scramble) at authored speed
## on every play site, including the state-machine path in _fp_play_fp_clip.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_role_speed_scale(role: String) -> float:
	if _fp_anim_lib != null and _fp_anim_lib.has_method("fp_role_rate"):
		return maxf(float(_fp_anim_lib.call("fp_role_rate", role)), 0.01)
	return 1.0


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_play_action(role: String) -> void:
	if not _fp_use_real_arms or fp_anim_player == null or _fp_anim_lib == null:
		return
	var clip_name: String = str(_fp_anim_lib.call("ensure_fp_clip", fp_anim_player, role))
	if clip_name == "" or not fp_anim_player.has_animation(clip_name):
		push_warning("FP anim: no clip for role '" + role + "' (UE clip absent from manifest or retarget yielded 0 shared bones)")
		return
	var rate: float = _fp_role_speed_scale(role)
	fp_anim_player.speed_scale = rate
	var dur: float = fp_anim_player.get_animation(clip_name).length
	_fp_action_ttl = maxf(dur / rate, 0.25)
	_fp_current_clip = clip_name
	fp_anim_player.play(clip_name, 0.08)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _select_fp_anim_role(moving: bool) -> String:
	if is_mantling:
		return _mantle_clip_role
	if is_wall_climbing:
		return "climb_wall"
	if is_grappling or is_wire_hanging:
		# KF17: keep the launcher/hands in frame through the winch and cable
		# hang. The AN_Zipwire_Travel_1P retarget dropped the 1P tool below the
		# camera (muzzle y ~= -0.34), so it is never selected here; CastIdle is
		# proven in-frame from the KF16/KF17 launch capture. Crank wins while
		# the hands are on the handle.
		return "zipwire_crank" if _is_cranking else "zipwire_cast_idle"
	if _is_cranking:
		return "zipwire_crank"
	if _fp_airborne:
		return "jump_inair"
	if disguise_active:
		if moving:
			if is_crouching:
				return "disguise_crouch"
			if is_sprinting:
				return "disguise_sprint"
			return "disguise_walk"
		if is_crouching:
			return "disguise_crouch_idle"
		return "disguise_idle"
	# Zipwire cast/aim/anchored pose: the 0.2 s LMB launch hold and a live
	# zipwire action clip keep the authored CastIdle. The is_grappling branch
	# above selects the same in-frame pose for the winch itself; a relaxed
	# standing idle falls through to StandIdle below.
	if fp_tool_id == "zipwire" and not is_crouching \
			and (_wire_launch_arming or _fp_action_ttl > 0.0):
		return "zipwire_cast_idle"
	match fp_tool_id:
		"zipwire":
			if moving:
				if is_crouching:
					return "crouch"
				if is_sprinting:
					return "zipwire_sprint"
				return "zipwire_walk"
			return "zipwire_crouch_idle" if is_crouching else "zipwire_idle"
		"blackjack":
			if moving:
				if is_crouching:
					return "crouch"
				if is_sprinting:
					return "sprint"
				return "blackjack_walk"
			return "blackjack_crouch_idle" if is_crouching else "blackjack_idle"
		"smoke_bomb":
			if moving:
				if is_crouching:
					return "crouch"
				if is_sprinting:
					return "sprint"
				return "smoke_walk"
			return "smoke_crouch_idle" if is_crouching else "smoke_idle"
		"slithersap":
			if moving:
				return "crouch" if is_crouching else ("sprint" if is_sprinting else "walk")
			return "slithersap_crouch_idle" if is_crouching else "slithersap_idle"
		"fairy":
			if moving:
				return "crouch" if is_crouching else ("sprint" if is_sprinting else "walk")
			return "fairy_crouch_idle" if is_crouching else "fairy_idle"
		"vistara_diamond":
			if moving:
				return "crouch" if is_crouching else ("sprint" if is_sprinting else "walk")
			return "vistara_crouch_idle" if is_crouching else "vistara_idle"
		_:
			if moving:
				return "crouch" if is_crouching else ("sprint" if is_sprinting else "walk")
			return "unarmed_idle"


## Drives the real 1P clip state machine using verified tool idle/loco/crank/
## disguise clips (respecting R3 L6: no fabricated unarmed 1P jump/idle clips).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_fp_anim_state() -> void:
	if not _fp_use_real_arms or fp_anim_player == null or _fp_anim_lib == null:
		return
	if _fp_action_ttl > 0.0 and fp_anim_player.is_playing():
		return
	var planar: float = Vector2(velocity.x, velocity.z).length()
	# STILL_UNVERIFIED (REAP-MOTION CUT-6): the 0.5 m/s moving threshold
	# has no shipped AnimBP anchor (authored speeds are 350/550 cm/s DAM
	# gates); cosmetic 1P clip choice only, kept explicitly unverified.
	var moving: bool = is_on_floor() and planar > 0.5
	var role: String = _select_fp_anim_role(moving)
	var clip_name: String = str(_fp_anim_lib.call("ensure_fp_clip", fp_anim_player, role))
	if clip_name == "" and moving:
		# P2 anim fallback asymmetry: the crank path warns loudly on missing
		# clips; the locomotion fallback was silent. Warn the same way.
		push_warning("[thief] FP role clip missing, falling back to locomotion clip (UE clip manifest path)")
		var fallback_role: String = "crouch" if is_crouching else ("sprint" if is_sprinting else "walk")
		clip_name = str(_fp_anim_lib.clip_for_role(fallback_role))
	if clip_name != "":
		_fp_play_fp_clip(
			clip_name,
			_is_cranking and role == "zipwire_crank",
			_fp_role_speed_scale(role),
		)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_play_fp_clip(clip_name: String, sustained: bool = false, rate: float = 1.0) -> void:
	if fp_anim_player == null or clip_name == "":
		return
	if _fp_current_clip == clip_name and fp_anim_player.is_playing() and not sustained:
		return
	if not fp_anim_player.has_animation(clip_name):
		return
	_fp_current_clip = clip_name
	# Authored montage RateScale (see _fp_role_speed_scale); reset on every
	# play so a 1.5x mantle_300 never leaks into the next locomotion clip.
	fp_anim_player.speed_scale = maxf(rate, 0.01)
	fp_anim_player.play(clip_name, FP_ANIM_BLEND)
	if sustained:
		var _dur: float = fp_anim_player.get_animation(clip_name).length
		_fp_action_ttl = maxf(_dur / maxf(rate, 0.01), 0.25)
		_fp_swing_suppressed = true
		fp_swing_t = 0.0
	else:
		_fp_swing_suppressed = false


## Builds the separate gear (SK_Zipwire tool) AnimationPlayer. The UE zipwire
## reload is a montage pair: the character clip drives the 1P/3P arm skeleton,
## and AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_* drives the tool skeleton's
## gear/arrow/spring/blade/hinge/trigger joints. Without this second player the
## crank hand moved but the mechanism stayed frozen.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _setup_gear_anim(loaded: Node) -> void:
	_gear_anim_player = null
	_gear_anim_lib = null
	_gear_skel = null
	_gear_loop_clip = ""
	_gear_current_clip = ""
	if loaded == null:
		return
	var skel: Skeleton3D = null
	for n: Node in loaded.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if sk != null and sk.get_bone_count() > 0 and sk.find_bone("crank_arm") >= 0:
			skel = sk
			break
	if skel == null:
		push_warning("ZipwireGear: SK_Zipwire skeleton has no crank_arm bone; gear montage skipped")
		return
	var lib = ThiefAnimLib.new()
	if not lib.setup("club", skel):
		push_warning("ZipwireGear: gear animation library bind failed; mechanism falls back to the manual crank spin")
		return
	var host := skel.get_parent() as Node
	if host == null:
		return
	var player := AnimationPlayer.new()
	player.name = "GearAnimPlayer"
	host.add_child(player)
	player.root_node = player.get_path_to(host)
	_gear_anim_player = player
	_gear_anim_lib = lib
	_gear_skel = skel


## Plays the 4.35 s authored reload montage once, then the 1.32 s crank loop
## for the remainder of the 6 s hold (CT_WireCrank.CrankDuration lvl 0).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _start_gear_crank() -> void:
	if (_gear_anim_player == null
			or not is_instance_valid(_gear_anim_player)
			or _gear_anim_lib == null):
		return
	var start_clip: String = str(_gear_anim_lib.call("ensure_gear_clip", _gear_anim_player, "zipwire_gear_reload_start"))
	var loop_clip: String = str(_gear_anim_lib.call("ensure_gear_clip", _gear_anim_player, "zipwire_gear_reload_loop"))
	_gear_loop_clip = loop_clip
	if start_clip != "" and _gear_anim_player.has_animation(start_clip):
		_gear_current_clip = start_clip
		_gear_anim_player.play(start_clip, 0.0)
	elif loop_clip != "" and _gear_anim_player.has_animation(loop_clip):
		_gear_current_clip = loop_clip
		_gear_anim_player.play(loop_clip, 0.0)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_gear_crank() -> void:
	if _gear_anim_player == null or not is_instance_valid(_gear_anim_player):
		return
	if _gear_loop_clip == "" or _gear_current_clip == _gear_loop_clip:
		return
	if not _gear_anim_player.is_playing():
		_gear_current_clip = _gear_loop_clip
		_gear_anim_player.play(_gear_loop_clip, 0.0)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _stop_gear_crank() -> void:
	if (_gear_anim_player != null
			and is_instance_valid(_gear_anim_player)
			and _gear_anim_player.is_playing()):
		_gear_anim_player.stop()
	# Stop() leaves the last evaluated pose on the tool skeleton, so the gear/
	# handle stayed frozen cranked after release (KF24 exit capture). Reset the
	# tool bind pose explicitly; the arm clip already returns to StandIdle.
	if _gear_skel != null and is_instance_valid(_gear_skel):
		_gear_skel.reset_bone_poses()
		_gear_skel.force_update_all_bone_transforms()
	_gear_current_clip = ""


## True when the gear player is actually driving crank_arm this frame. The
## manual _tp_crank_tick spin is then skipped so the authored UE rotation (and
## its arrow/gear phase) is not overwritten; the probe still gets the manual
## path because it calls _tp_crank_tick without starting a crank.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _gear_drives_crank_arm() -> bool:
	if (_gear_anim_player == null
			or not is_instance_valid(_gear_anim_player)
			or not _gear_anim_player.is_playing()):
		return false
	var an: String = _gear_anim_player.current_animation
	if an == "":
		return false
	var anim: Animation = _gear_anim_player.get_animation(an)
	if anim == null:
		return false
	for ti in range(anim.get_track_count()):
		var path: NodePath = anim.track_get_path(ti)
		if path.get_subname_count() > 0 and str(path.get_subname(0)) == "crank_arm" \
				and anim.track_get_type(ti) == Animation.TYPE_ROTATION_3D:
			return true
	return false


## Third-person crank drive (F13 3P form). Resolves the firing thief rig --
## the 3P body skeleton under mesh_root (SK_ThiefNisha_Dyn__Body) for the
## AN_Zipwire_Crank_Montage player, and the zipwire tool's crank handle
## (real SK_Zipwire crank_handle bone, else the ZipwireCrankHandle fallback
## sub-node) for the per-tick spin. Never touches fp_anim_player: the hidden
## 1P viewmodel keeps its own reload loop (animation_library.gd:84 untouched).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_crank_body_skel() -> Skeleton3D:
	if mesh_root == null or not is_instance_valid(mesh_root):
		return null
	for n in mesh_root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if sk != null and sk.get_bone_count() > 0:
			return sk
	return null


## Starts the 3P crank montage on the firing thief rig. No-op with a warning
## (never a crash) when the 3P body failed to load, the manifest lacks the
## clip, or the skeletons share no bones; the fallback handle still spins
## procedurally via _tp_crank_tick in that case.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_crank_start() -> void:
	_stop_gear_crank()
	_tp_crank_reset_handle()
	var skel := _tp_crank_body_skel()
	if skel == null:
		return
	var host := skel.get_parent() as Node
	if host == null:
		return
	var player := host.get_node_or_null("TPCrankPlayer") as AnimationPlayer
	if player == null:
		player = AnimationPlayer.new()
		player.name = "TPCrankPlayer"
		host.add_child(player)
		player.root_node = player.get_path_to(host)
	var clip_name := ""
	if player.has_animation("AN_Zipwire_Crank_Montage"):
		clip_name = "AN_Zipwire_Crank_Montage"
	else:
		var lib = ThiefAnimLib.new()
		if not lib.setup("club", skel):
			push_warning("ZipwireCrank3P: no 3P crank player, skeleton bind failed (UE clip TAT/Content/Art/Animation/Thief/Anim/Gear/Zipwire/AN_Zipwire_Crank_Montage)")
			return
		clip_name = str(lib.ensure_tp_crank_clip(player))
	if clip_name == "" or not player.has_animation(clip_name):
		push_warning("ZipwireCrank3P: crank clip no-op on 3P rig, manifest lacks clip or zero shared bones (UE clip TAT/Content/Art/Animation/Thief/Anim/Gear/Zipwire/AN_Zipwire_Crank_Montage)")
		return
	player.play(clip_name, FP_ANIM_BLEND)


## Spins the crank handle from crank_progress (absolute: 3 full turns over a
## full crank, so the handle rests exactly when cranking stops). The shipped
## SK_Zipwire.glb weights all 1,321 crank vertices to `crank_arm`; the
## `crank_handle` bone has ZERO weighted vertices. The old code rotated
## `crank_handle`, so the hand moved but the visible handle never did.
## Fallback order: crank_arm -> crank_handle -> crank -> procedural pivot.
const ZIPWIRE_CRANK_BONES: Array[String] = ["crank_arm", "crank_handle", "crank"]


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_crank_tick() -> void:
	if fp_tool_root == null or not is_instance_valid(fp_tool_root):
		return
	if _gear_drives_crank_arm():
		return
	var angle: float = TAU * 3.0 * clampf(crank_progress, 0.0, 1.0)
	for n in fp_tool_root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if sk == null:
			continue
		for bone_name: String in ZIPWIRE_CRANK_BONES:
			var bi: int = sk.find_bone(bone_name)
			if bi >= 0:
				sk.set_bone_pose_rotation(bi, Quaternion(Vector3.UP, angle))
				return
	var handle := fp_tool_root.get_node_or_null("ZipwireCrankHandle") as Node3D
	if handle != null:
		handle.rotation = Vector3(angle, 0.0, 0.0)


## Resets the handle to rest pose (identity bone pose / zero pivot rotation).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_crank_reset_handle() -> void:
	if fp_tool_root == null or not is_instance_valid(fp_tool_root):
		return
	for n in fp_tool_root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if sk == null:
			continue
		for bone_name: String in ZIPWIRE_CRANK_BONES:
			var bi: int = sk.find_bone(bone_name)
			if bi >= 0:
				sk.set_bone_pose_rotation(bi, Quaternion.IDENTITY)
				return
	var handle := fp_tool_root.get_node_or_null("ZipwireCrankHandle") as Node3D
	if handle != null:
		handle.rotation = Vector3.ZERO


## Stops the 3P crank montage player; the handle keeps its final pose until
## the next crank resets it.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_crank_stop() -> void:
	_stop_gear_crank()
	_tp_crank_reset_handle()
	if mesh_root == null or not is_instance_valid(mesh_root):
		return
	for n in mesh_root.find_children("TPCrankPlayer", "AnimationPlayer", true, false):
		var player := n as AnimationPlayer
		if player != null and player.is_playing():
			player.stop()


## P2 TPTakedownPlayer never stopped: overlapping crank+takedown montages
## fought on the same rig. Stops the attacker montage (never a crash when the
## rig failed to load) and restores the first-person presentation (RE-F-11).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_takedown_stop() -> void:
	_tp_takedown_restore()
	if mesh_root == null or not is_instance_valid(mesh_root):
		return
	for n in mesh_root.find_children("TPTakedownPlayer", "AnimationPlayer", true, false):
		var player := n as AnimationPlayer
		if player != null and player.is_playing():
			player.stop()


## Presents the authored grapple: the 3P body becomes visible for the montage
## and a temporary over-the-shoulder camera replaces the first-person view, so
## the synced attacker/victim choreography is actually on screen (RE-F-11).
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_takedown_present(duration: float, target: Node3D = null) -> void:
	_tp_takedown_ttl = maxf(duration, 0.5)
	_tp_takedown_presenting = true
	if mesh_root != null and is_instance_valid(mesh_root):
		_mesh_root_prev_visible = mesh_root.visible
		mesh_root.visible = true
	if fp_rig != null and is_instance_valid(fp_rig):
		fp_rig.visible = false
	if _tp_takedown_cam == null or not is_instance_valid(_tp_takedown_cam):
		_tp_takedown_cam = Camera3D.new()
		_tp_takedown_cam.name = "TakedownCam"
		_tp_takedown_cam.fov = 62.0
		_tp_takedown_cam.top_level = true
		add_child(_tp_takedown_cam)
	# Frame the pair, not just the thief: behind-right of the player, aimed at
	# the midpoint between attacker and victim. Both montage halves are
	# retargeted in place (the authored closing travel is stripped, RE-F-08),
	# so centring the shot is what keeps the grapple readable.
	var focus: Vector3 = global_position + Vector3.UP * 1.0
	if target != null and is_instance_valid(target):
		focus = (global_position + target.global_position) * 0.5 + Vector3.UP * 1.0
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.05:
		fwd = Vector3.FORWARD
	fwd = fwd.normalized()
	var side: Vector3 = global_transform.basis.x
	_tp_takedown_cam.global_position = focus - fwd * 2.8 + side * 0.9 + Vector3.UP * 0.9
	_tp_takedown_cam.look_at(focus)
	if cam != null and is_instance_valid(cam):
		cam.current = false
	_tp_takedown_cam.current = true


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tp_takedown_restore() -> void:
	if not _tp_takedown_presenting:
		_tp_takedown_ttl = 0.0
		return
	_tp_takedown_presenting = false
	_tp_takedown_ttl = 0.0
	if _tp_takedown_cam != null and is_instance_valid(_tp_takedown_cam):
		_tp_takedown_cam.current = false
		_tp_takedown_cam.queue_free()
		_tp_takedown_cam = null
	if cam != null and is_instance_valid(cam):
		cam.current = true
	if mesh_root != null and is_instance_valid(mesh_root):
		mesh_root.visible = _mesh_root_prev_visible
	if fp_rig != null and is_instance_valid(fp_rig):
		fp_rig.visible = true


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _tick_takedown_presentation(delta: float) -> void:
	if not _tp_takedown_presenting:
		return
	_tp_takedown_ttl = maxf(0.0, _tp_takedown_ttl - delta)
	if _tp_takedown_ttl <= 0.0:
		_tp_takedown_restore()


## Authored blackjack contact (RE-F-12). Queues the KO for the swing's authored
## CombatHitbox window instead of applying it the frame the key is pressed.
## Steam: UTATCombatFunctionLibrary (TAT.hpp:9065) — swing-window queue port-side
func _queue_blackjack_hit(target: Node3D, dmg: float) -> void:
	var at: float = AnimNotify.hit_time(BLACKJACK_SWING_CLIP)
	if at <= 0.0:
		# No authored window in the metadata: keep the legacy instant KO rather
		# than silently dropping the takedown (a manifest/meta drift bug).
		push_warning("Blackjack: no authored CombatHitbox for " + BLACKJACK_SWING_CLIP + "; applying damage on contact frame")
		_apply_blackjack_hit(target, dmg)
		return
	_bj_pending.append({ "guard": target, "dmg": dmg, "clip": BLACKJACK_SWING_CLIP, "at": at, "elapsed": 0.0 })


## Steam: UTATCombatFunctionLibrary (TAT.hpp:9065) — pending-hit tick port-side
func _tick_pending_melee(delta: float) -> void:
	if _bj_pending.is_empty():
		return
	var remaining: Array[Dictionary] = []
	for entry: Dictionary in _bj_pending:
		entry["elapsed"] = float(entry.get("elapsed", 0.0)) + delta
		var clip_pos: float = -1.0
		if fp_anim_player != null and fp_anim_player.is_inside_tree() \
				and fp_anim_player.current_animation == str(entry.get("clip", "")):
			clip_pos = fp_anim_player.current_animation_position
		var at: float = float(entry.get("at", 0.0))
		if clip_pos >= at or float(entry["elapsed"]) >= at:
			var target: Variant = entry.get("guard", null)
			if target is Node3D:
				_apply_blackjack_hit(target as Node3D, float(entry.get("dmg", 0.0)))
		else:
			remaining.append(entry)
	_bj_pending = remaining


## Steam: UTATCombatFunctionLibrary PerformStealthTakedown (TAT.hpp:9065) — takedown hit port-side
func _apply_blackjack_hit(target: Node3D, dmg: float) -> void:
	if not is_instance_valid(target) or not target.has_method("take_knockout"):
		return
	if interaction_reach_origin().distance_to(target.global_position) > BLACKJACK_REACH_M:
		return # the guard stepped out of reach during the wind-up: whiff
	target.call("take_knockout", dmg)
	if int(target.get("state")) == 5: # count/noise only on transitions into KO
		# Start the attacker half on the same frame the victim's montage starts
		# (take_knockout -> knock_out -> play_takedown_vic above), so both halves
		# of the synced pair run from t=0 together (RE-F-11).
		_tp_takedown_atk_start(target)
		GameState.takedowns += 1
		NoiseBus.emit_noise(global_position, 4.5, self, "takedown")


## Small procedural swing offset for the bone-attached tool when no real
## one-shot action animation is driving the wrist/socket.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_fp_tool_on_bone(swing_k: float) -> void:
	if not _fp_tool_on_bone or fp_tool_root == null:
		return
	if _fp_action_ttl > 0.0 or swing_k <= 0.001:
		fp_tool_root.position = Vector3.ZERO
		fp_tool_root.rotation = Vector3.ZERO
		return
	fp_tool_root.position = Vector3(0.0, swing_k * -0.05, swing_k * -0.08)
	fp_tool_root.rotation_degrees = Vector3(swing_k * -40.0, 0.0, 0.0)


## Procedural fallback rig (box gloves). Built only when the real ThiefNisha
## 1P mesh or clips fail to load, so machines without the assets see no
## regression.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_procedural_fp_hands() -> void:
	var glove_mat: StandardMaterial3D = StandardMaterial3D.new()
	glove_mat.albedo_color = Color(0.07, 0.075, 0.10)
	glove_mat.roughness = 0.9
	glove_mat.metallic = 0.05
	fp_hand_l_root = Node3D.new()
	fp_hand_l_root.name = "HandLeft"
	fp_hand_l_root.position = Vector3(-0.28, -0.24, -0.55)
	fp_hand_l_root.rotation_degrees = Vector3(-8.0, 18.0, 6.0)
	fp_rig.add_child(fp_hand_l_root)
	_make_glove_hand(fp_hand_l_root, glove_mat, false)
	fp_hand_r_root = Node3D.new()
	fp_hand_r_root.name = "HandRight"
	fp_hand_r_root.position = Vector3(0.28, -0.24, -0.55)
	fp_hand_r_root.rotation_degrees = Vector3(-8.0, -18.0, -6.0)
	fp_rig.add_child(fp_hand_r_root)
	_make_glove_hand(fp_hand_r_root, glove_mat, true)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _make_glove_hand(parent: Node3D, glove_mat: StandardMaterial3D, is_right: bool) -> void:
	var palm_mesh: BoxMesh = BoxMesh.new()
	palm_mesh.size = Vector3(0.09, 0.055, 0.15)
	palm_mesh.material = glove_mat
	var palm: MeshInstance3D = MeshInstance3D.new()
	palm.name = "PalmRight" if is_right else "PalmLeft"
	palm.mesh = palm_mesh
	palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(palm)
	var finger_mesh: BoxMesh = BoxMesh.new()
	finger_mesh.size = Vector3(0.08, 0.045, 0.09)
	finger_mesh.material = glove_mat
	var fingers: MeshInstance3D = MeshInstance3D.new()
	fingers.name = "FingersRight" if is_right else "FingersLeft"
	fingers.mesh = finger_mesh
	fingers.position = Vector3(0.0, -0.008, -0.105)
	fingers.rotation_degrees.x = 12.0
	fingers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(fingers)
	var cuff_mesh: CylinderMesh = CylinderMesh.new()
	cuff_mesh.top_radius = 0.045
	cuff_mesh.bottom_radius = 0.055
	cuff_mesh.height = 0.10
	cuff_mesh.radial_segments = 10
	cuff_mesh.material = glove_mat
	var cuff: MeshInstance3D = MeshInstance3D.new()
	cuff.name = "CuffRight" if is_right else "CuffLeft"
	cuff.mesh = cuff_mesh
	cuff.position = Vector3(0.0, 0.01, 0.11)
	cuff.rotation_degrees.x = 78.0
	cuff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(cuff)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_clear_tool() -> void:
	_stop_gear_crank()
	_gear_anim_player = null
	_gear_anim_lib = null
	_gear_skel = null
	_gear_loop_clip = ""
	if fp_tool_root == null:
		return
	for child: Node in fp_tool_root.get_children():
		# #385: clear surface overrides before the free (see helper).
		_clear_surface_overrides(child)
		fp_tool_root.remove_child(child)
		child.queue_free()


## #385: drop per-surface override materials before an instance frees.
## Fresh wrapper materials (viewmodel wraps built per equip) freed in the
## same teardown as their MeshInstance emit the dummy-RS
## `Parameter "material" is null.` ERROR; clearing first lets the mesh
## surface material carry the instance out.
## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _clear_surface_overrides(root_node: Node) -> void:
	if root_node is MeshInstance3D:
		var mi := root_node as MeshInstance3D
		mi.material_override = null
		if mi.mesh != null:
			for s: int in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, null)
	for child: Node in root_node.get_children():
		_clear_surface_overrides(child)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_set_tool(tool_id: String) -> void:
	fp_tool_id = tool_id
	if fp_tool_root == null:
		return
	_fp_clear_tool()
	var loaded: Node = _fp_try_load_tool_glb(tool_id)
	if loaded != null:
		fp_tool_root.add_child(loaded)
		if tool_id == "zipwire":
			_setup_gear_anim(loaded)
		return
	match tool_id:
		"zipwire":
			_build_fp_zipwire_fallback()
		"smoke_bomb":
			_build_fp_smoke_fallback()
		"slithersap":
			_build_fp_sap_fallback()
		"fairy":
			_build_fp_fairy_fallback()
		"dash":
			# H-M12: the dash is a body burst with no authored tool mesh; hands
			# stay clear rather than showing the wrong blackjack fallback.
			pass
		_:
			_build_fp_blackjack_fallback()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _load_raw_tex(path: String) -> Texture2D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	return ResourceLoader.load(path) as Texture2D


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_blackjack_materials(root_node: Node) -> void:
	# Mi_Blackjack is null in materials.json (lowercase Mi_ skipped by parser);
	# bind T_Blackjack_{D,N,ORM}.png directly per Mi_Blackjack.json.
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.6
	mat.albedo_texture = _load_raw_tex("res://assets/ue/Raw/Art/Gameplay/Gear/BlackJack/T_Blackjack_D.png")
	var norm: Texture2D = _load_raw_tex("res://assets/ue/Raw/Art/Gameplay/Gear/BlackJack/T_Blackjack_N.png")
	if norm != null:
		mat.normal_enabled = true
		mat.normal_texture = norm
	var orm: Texture2D = _load_raw_tex("res://assets/ue/Raw/Art/Gameplay/Gear/BlackJack/T_Blackjack_ORM.png")
	if orm != null:
		mat.ao_enabled = true
		mat.ao_texture = orm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = orm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic = 1.0
		mat.metallic_texture = orm
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	for child: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi != null and mi.mesh != null:
			for s: int in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s, mat)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_vistara_materials(root_node: Node) -> void:
	# SK_VistaraDiamond.json SkeletalMaterials (verified in dump): slot 0
	# M_VistaraDiamond1 -> /Game/ThirdParty/GemShader/Materials/MI_VistaraDiamond
	# (gem crystal); slot 1 M_VistaraDiamond2 ->
	# /Game/Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond (brass tongs,
	# Diffuse T_VistaraDiamond_D, "Emissive On?"=false). Both MIs share the
	# leaf name, so the GLB flattens both primitives to "MI_VistaraDiamond"
	# and mesh_materials.json's name key collapsed the list to [gem, gem];
	# the authored slot order above is the disambiguator (producer fix:
	# tools/parse_materials.py _resolve_glb_slot_materials). The old
	# "both gem" binding hid the authored tongs albedo (M2.2 vistara=false).
	# Authored GemShader values (extracted/json/ThirdParty/GemShader/Materials/
	# MI_VistaraDiamond.json): EmissiveStrength=0.5, Color (0.3177,0.6636,1.0),
	# FresnelColor (1.0,0.2159,0.3712) pink, FresnelExponentIn=4.5,
	# Roughness=0.2. emission alpha STILL_UNVERIFIED (no authored opacity
	# scalar on the GemShader MI), kept translucent for the gem read.
	const GEM_EMISSIVE_STRENGTH := 0.5
	var gem_mat := StandardMaterial3D.new()
	gem_mat.albedo_color = Color(0.3177, 0.6636, 1.0, 0.78)
	gem_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gem_mat.roughness = 0.2
	gem_mat.metallic = 0.05
	gem_mat.emission_enabled = true
	gem_mat.emission = Color(0.3177, 0.6636, 1.0)
	gem_mat.emission_energy_multiplier = GEM_EMISSIVE_STRENGTH
	assert(
		absf(gem_mat.emission_energy_multiplier - GEM_EMISSIVE_STRENGTH) < 0.001,
		"DiamondCap: gem energy != authored EmissiveStrength 0.5",
	)
	print(
		"DiamondCap: vistara gem emission_energy=",
		gem_mat.emission_energy_multiplier,
		" (authored ThirdParty GemShader MI_VistaraDiamond EmissiveStrength=0.5; alpha STILL_UNVERIFIED)",
	)
	# FresnelExponentIn=4.5 authored.
	gem_mat.set_meta("fresnel_color", Color(1.0, 0.216, 0.371))
	gem_mat.set_meta("fresnel_power", 4.5)
	gem_mat.set_meta("fresnel_strength", 1.8)
	# Tongs slot: the authored Art MI carries Diffuse T_VistaraDiamond_D with
	# "Emissive On?"=false; the loader's UE material is that albedo source.
	var tong_mat: Material = null
	var mat_loader: Node = _get_fp_mat_loader()
	if mat_loader != null:
		tong_mat = mat_loader.call(
			"get_material_for_ue",
			"/Game/Art/Gameplay/Gear/VistaraDiamond/MI_VistaraDiamond"
		) as Material
	for child: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.mesh.get_surface_count() >= 1:
			mi.set_surface_override_material(0, gem_mat)
		if mi.mesh.get_surface_count() >= 2:
			# Authored slot 1 is the tongs MI (SK_VistaraDiamond.json
			# SkeletalMaterials[1]): never leave the gem's surface-0
			# override bleeding onto it when the loader seam is absent.
			mi.set_surface_override_material(1, tong_mat if tong_mat != null else gem_mat)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _apply_fairy_materials(root_node: Node) -> void:
	const FAIRY_ORB_ENERGY_CAP := 0.65
	# SK_PickpocketFairy has 5 surfaces: [0] bubble orb & [2] jar had stem
	# collision onto T_InsultFairy_Teeth_D.png in materials.json; override
	# [0] & [2] cleanly and load [1, 3, 4] via LevelLoader.
	_bind_ue_mesh_materials(root_node, "/Game/Art/Gameplay/Gear/PickpocketFairy/SK_PickpocketFairy")
	var orb_mat := StandardMaterial3D.new()
	orb_mat.albedo_color = Color(0.48, 0.25, 1.0, 0.65)
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb_mat.roughness = 0.15
	orb_mat.emission_enabled = true
	orb_mat.emission = Color(0.45, 0.85, 1.0)
	orb_mat.emission_energy_multiplier = FAIRY_ORB_ENERGY_CAP
	assert(
		orb_mat.emission_energy_multiplier <= FAIRY_ORB_ENERGY_CAP + 0.001,
		"FairyCap: fairy orb energy exceeds cap",
	)
	print(
		"FairyCap: fairy orb emission_energy=",
		orb_mat.emission_energy_multiplier,
		" cap=",
		FAIRY_ORB_ENERGY_CAP,
		" (no UE orb authoring; mission glow 0.65)",
	)
	orb_mat.set_meta("fresnel_color", Color(0.55, 0.95, 1.0))
	orb_mat.set_meta("fresnel_power", 2.2)
	orb_mat.set_meta("fresnel_strength", 1.5)
	var jar_mat := StandardMaterial3D.new()
	jar_mat.albedo_color = Color(0.06, 0.042, 0.034)
	jar_mat.roughness = 0.72
	jar_mat.metallic = 0.15
	var wicker_n: Texture2D = _load_raw_tex("res://assets/ue/Raw/MaterialLibrary/Environment/WickerClay/T_WickerClayTrimTexture_N.png")
	if wicker_n != null:
		jar_mat.normal_enabled = true
		jar_mat.normal_texture = wicker_n
	var wicker_orm: Texture2D = _load_raw_tex("res://assets/ue/Raw/MaterialLibrary/Environment/WickerClay/T_WickerClayTrimTexture_ORM.png")
	if wicker_orm != null:
		jar_mat.roughness_texture = wicker_orm
		jar_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	for child: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.mesh.get_surface_count() >= 1:
			mi.set_surface_override_material(0, orb_mat)
		if mi.mesh.get_surface_count() >= 3:
			mi.set_surface_override_material(2, jar_mat)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_try_load_tool_glb(tool_id: String) -> Node:
	var specs: Dictionary = {
		"zipwire": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/Zipwire/SK_Zipwire.glb",
			"ue": "/Game/Art/Gameplay/Gear/Zipwire/SK_Zipwire",
		},
		"smoke_bomb": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/SmokeBomb/SK_SmokeBomb.glb",
			"ue": "/Game/Art/Gameplay/Gear/SmokeBomb/SK_SmokeBomb",
		},
		"slithersap": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/Slithersap/SK_SlimeBomb.glb",
			"ue": "/Game/Art/Gameplay/Gear/Slithersap/SK_SlimeBomb",
		},
		"blackjack": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/BlackJack/SK_BlackJack.glb",
			"ue": "/Game/Art/Gameplay/Gear/BlackJack/SK_BlackJack",
		},
		"fairy": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/PickpocketFairy/SK_PickpocketFairy.glb",
			"ue": "/Game/Art/Gameplay/Gear/PickpocketFairy/SK_PickpocketFairy",
		},
		"vistara_diamond": {
			"glb": "res://assets/ue/Content/Art/Gameplay/Gear/VistaraDiamond/SK_VistaraDiamond.glb",
			"ue": "/Game/Art/Gameplay/Gear/VistaraDiamond/SK_VistaraDiamond",
		},
	}
	if not specs.has(tool_id):
		return null
	var spec: Dictionary = specs[tool_id] as Dictionary
	var glb_path: String = str(spec["glb"])
	if not ResourceLoader.exists(glb_path):
		return null
	var res: Resource = ResourceLoader.load(glb_path)
	if not (res is PackedScene):
		return null
	var inst: Node = (res as PackedScene).instantiate()
	var inst3d := inst as Node3D
	if inst3d != null:
		inst3d.scale = Vector3.ONE
		# SKEL_Base.json weapon_r_1pSocket RelativeRotation Roll = -90 deg.
		inst3d.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	match tool_id:
		"blackjack":
			_apply_blackjack_materials(inst)
		"vistara_diamond":
			_apply_vistara_materials(inst)
		"fairy":
			_apply_fairy_materials(inst)
		_:
			_bind_ue_mesh_materials(inst, str(spec["ue"]))
	_set_cast_shadow_recursive(inst, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_apply_viewmodel_isolation(inst)
	return inst


const FP_FALLBACK_ENERGY_CAP := 0.65


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_fallback_mat(base: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = base
	mat.roughness = 0.55
	mat.metallic = 0.25
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = minf(energy, FP_FALLBACK_ENERGY_CAP)
		assert(
			mat.emission_energy_multiplier <= FP_FALLBACK_ENERGY_CAP + 0.001,
			"FallbackCap: fp fallback energy exceeds cap",
		)
		if energy > FP_FALLBACK_ENERGY_CAP + 0.001:
			print(
				"FallbackCap: fp fallback emission_energy=",
				mat.emission_energy_multiplier,
				" cap=",
				FP_FALLBACK_ENERGY_CAP,
				" (port-authored glow clamped to mission glow 0.65)",
			)
	return mat


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_fp_blackjack_fallback() -> void:
	var leather: StandardMaterial3D = _fp_fallback_mat(Color(0.12, 0.09, 0.07), Color(0, 0, 0), 0.0)
	var handle_mesh: CylinderMesh = CylinderMesh.new()
	handle_mesh.top_radius = 0.022
	handle_mesh.bottom_radius = 0.026
	handle_mesh.height = 0.16
	handle_mesh.radial_segments = 10
	handle_mesh.material = leather
	var handle: MeshInstance3D = MeshInstance3D.new()
	handle.name = "BlackjackHandle"
	handle.mesh = handle_mesh
	handle.rotation_degrees = Vector3(65.0, 0.0, 0.0)
	handle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(handle)
	var head_mesh: SphereMesh = SphereMesh.new()
	head_mesh.radius = 0.045
	head_mesh.height = 0.09
	head_mesh.radial_segments = 12
	head_mesh.rings = 8
	head_mesh.material = leather
	var club_head: MeshInstance3D = MeshInstance3D.new()
	club_head.name = "BlackjackHead"
	club_head.mesh = head_mesh
	club_head.position = Vector3(0.0, 0.055, -0.075)
	club_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(club_head)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_fp_zipwire_fallback() -> void:
	const ZIPWIRE_TIP_ENERGY_CAP := 0.65
	var frame_mat: StandardMaterial3D = _fp_fallback_mat(
		Color(0.16, 0.15, 0.14),
		Color(0, 0, 0),
		0.0,
	)
	var glow_mat: StandardMaterial3D = _fp_fallback_mat(
		Color(0.4, 0.85, 1.0),
		Color(0.35, 0.8, 1.0),
		2.0,
	)
	assert(
		glow_mat.emission_energy_multiplier <= ZIPWIRE_TIP_ENERGY_CAP + 0.001,
		"ZipwireTipCap: zipwire tip energy exceeds cap",
	)
	print(
		"ZipwireTipCap: zipwire tip emission_energy=",
		glow_mat.emission_energy_multiplier,
		" cap=",
		ZIPWIRE_TIP_ENERGY_CAP,
		" (port-authored glow clamped to mission glow 0.65)",
	)
	var body_mesh: BoxMesh = BoxMesh.new()
	body_mesh.size = Vector3(0.05, 0.07, 0.30)
	body_mesh.material = frame_mat
	var body: MeshInstance3D = MeshInstance3D.new()
	body.name = "ZipwireBody"
	body.mesh = body_mesh
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(body)
	var bow_mesh: BoxMesh = BoxMesh.new()
	bow_mesh.size = Vector3(0.22, 0.03, 0.04)
	bow_mesh.material = frame_mat
	var bow: MeshInstance3D = MeshInstance3D.new()
	bow.name = "ZipwireBow"
	bow.mesh = bow_mesh
	bow.position = Vector3(0.0, 0.02, -0.15)
	bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(bow)
	var tip_mesh: SphereMesh = SphereMesh.new()
	tip_mesh.radius = 0.02
	tip_mesh.height = 0.04
	tip_mesh.material = glow_mat
	for i: int in range(2):
		var tip: MeshInstance3D = MeshInstance3D.new()
		tip.name = "ZipwireTip"
		tip.mesh = tip_mesh
		tip.position = Vector3(-0.10 if i == 0 else 0.10, 0.02, -0.15)
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fp_tool_root.add_child(tip)
	# Crank-handle sub-node (F13 3P form). The driven pivot the 3P crank tick
	# spins while _is_cranking holds: Node3D pivot + arm + knob, mirroring the
	# SKEL_Zipwire crank_arm -> crank_handle chain on the real SK_Zipwire GLB
	# (UE /Game/Art/Gameplay/Gear/Zipwire/SKEL_Zipwire). Absolute rotation is
	# set from crank_progress, so the handle rests when cranking stops.
	var crank_pivot: Node3D = Node3D.new()
	crank_pivot.name = "ZipwireCrankHandle"
	crank_pivot.position = Vector3(0.035, -0.01, 0.06)
	fp_tool_root.add_child(crank_pivot)
	var crank_arm_mesh: BoxMesh = BoxMesh.new()
	crank_arm_mesh.size = Vector3(0.015, 0.09, 0.015)
	crank_arm_mesh.material = frame_mat
	var crank_arm: MeshInstance3D = MeshInstance3D.new()
	crank_arm.name = "CrankArm"
	crank_arm.mesh = crank_arm_mesh
	crank_arm.position = Vector3(0.0, 0.045, 0.0)
	crank_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crank_pivot.add_child(crank_arm)
	var knob_mesh: CylinderMesh = CylinderMesh.new()
	knob_mesh.top_radius = 0.012
	knob_mesh.bottom_radius = 0.012
	knob_mesh.height = 0.05
	knob_mesh.radial_segments = 8
	knob_mesh.material = frame_mat
	var knob: MeshInstance3D = MeshInstance3D.new()
	knob.name = "CrankKnob"
	knob.mesh = knob_mesh
	knob.position = Vector3(0.0, 0.09, -0.02)
	knob.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crank_pivot.add_child(knob)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_fp_smoke_fallback() -> void:
	var bomb_mat: StandardMaterial3D = _fp_fallback_mat(
		Color(0.10, 0.10, 0.12),
		Color(0, 0, 0),
		0.0,
	)
	var bomb_mesh: SphereMesh = SphereMesh.new()
	bomb_mesh.radius = 0.05
	bomb_mesh.height = 0.10
	bomb_mesh.radial_segments = 12
	bomb_mesh.rings = 8
	bomb_mesh.material = bomb_mat
	var bomb: MeshInstance3D = MeshInstance3D.new()
	bomb.name = "SmokeBomb"
	bomb.mesh = bomb_mesh
	bomb.position = Vector3(0.0, 0.03, 0.0)
	bomb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(bomb)
	var fuse_mesh: CylinderMesh = CylinderMesh.new()
	fuse_mesh.top_radius = 0.008
	fuse_mesh.bottom_radius = 0.008
	fuse_mesh.height = 0.05
	fuse_mesh.material = _fp_fallback_mat(Color(0.5, 0.35, 0.15), Color(0, 0, 0), 0.0)
	var fuse: MeshInstance3D = MeshInstance3D.new()
	fuse.name = "SmokeFuse"
	fuse.mesh = fuse_mesh
	fuse.position = Vector3(0.0, 0.09, 0.0)
	fuse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(fuse)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_fp_sap_fallback() -> void:
	const SAP_VIAL_ENERGY_CAP := 0.65
	var vial_mat: StandardMaterial3D = StandardMaterial3D.new()
	vial_mat.albedo_color = Color(0.3, 0.9, 0.65, 0.85)
	vial_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vial_mat.emission_enabled = true
	vial_mat.emission = Color(0.3, 1.0, 0.7)
	vial_mat.emission_energy_multiplier = SAP_VIAL_ENERGY_CAP
	assert(
		vial_mat.emission_energy_multiplier <= SAP_VIAL_ENERGY_CAP + 0.001,
		"SapCap: sap vial energy exceeds cap",
	)
	print(
		"SapCap: sap vial emission_energy=",
		vial_mat.emission_energy_multiplier,
		" cap=",
		SAP_VIAL_ENERGY_CAP,
		" (UE MI_SlimeBomb EmissiveStrength unrecovered; mission glow 0.65)",
	)
	var vial_mesh: CylinderMesh = CylinderMesh.new()
	vial_mesh.top_radius = 0.03
	vial_mesh.bottom_radius = 0.03
	vial_mesh.height = 0.11
	vial_mesh.radial_segments = 12
	vial_mesh.material = vial_mat
	var vial: MeshInstance3D = MeshInstance3D.new()
	vial.name = "SapVial"
	vial.mesh = vial_mesh
	vial.rotation_degrees = Vector3(55.0, 0.0, 0.0)
	vial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(vial)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _build_fp_fairy_fallback() -> void:
	const FAIRY_FALLBACK_ENERGY_CAP := 0.65
	var glow_mat: StandardMaterial3D = _fp_fallback_mat(
		Color(0.55, 0.95, 1.0),
		Color(0.4, 0.9, 1.0),
		2.5,
	)
	var orb_mesh: SphereMesh = SphereMesh.new()
	orb_mesh.radius = 0.035
	assert(
		glow_mat.emission_energy_multiplier <= FAIRY_FALLBACK_ENERGY_CAP + 0.001,
		"FairyFallbackCap: fairy fallback energy exceeds cap",
	)
	print(
		"FairyFallbackCap: fairy fallback emission_energy=",
		glow_mat.emission_energy_multiplier,
		" cap=",
		FAIRY_FALLBACK_ENERGY_CAP,
		" (port-authored glow clamped to mission glow 0.65)",
	)
	orb_mesh.height = 0.07
	orb_mesh.radial_segments = 12
	orb_mesh.rings = 8
	orb_mesh.material = glow_mat
	var orb: MeshInstance3D = MeshInstance3D.new()
	orb.name = "FairyOrb"
	orb.mesh = orb_mesh
	orb.position = Vector3(0.0, 0.05, -0.02)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp_tool_root.add_child(orb)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _fp_play_swing() -> void:
	fp_swing_t = 0.32


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_smoke_trajectory() -> void:
	const SMOKE_TRAJ_ENERGY_CAP := 0.65
	# Swarm #25: the arc is an aim/throw preview — visible only while the
	# throw input is held, never on equip alone.
	var show_traj: bool = (
		Input.is_action_pressed("primary_action")
		and equipped_tool == "smoke_bomb"
		and int(charges.get("smoke_bomb", 0)) > 0
		and GameState.state == "playing"
		and can_act()
		and cam != null
		and is_inside_tree()
	)
	if not show_traj:
		if _smoke_traj_mesh != null and is_instance_valid(_smoke_traj_mesh):
			_smoke_traj_mesh.visible = false
		return
	var w3d := get_world_3d()
	if w3d == null:
		return
	if _smoke_traj_mesh == null or not is_instance_valid(_smoke_traj_mesh):
		var im := ImmediateMesh.new()
		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		tmat.albedo_color = Color(0.98, 0.96, 0.84, 0.85)
		tmat.emission_enabled = true
		tmat.emission = Color(0.95, 0.92, 0.78)
		tmat.emission_energy_multiplier = SMOKE_TRAJ_ENERGY_CAP
		assert(
			tmat.emission_energy_multiplier <= SMOKE_TRAJ_ENERGY_CAP + 0.001,
			"SmokeTrajCap: smoke traj energy exceeds cap",
		)
		print(
			"SmokeTrajCap: smoke traj emission_energy=",
			tmat.emission_energy_multiplier,
			" cap=",
			SMOKE_TRAJ_ENERGY_CAP,
			" (no UE traj authoring; mission glow 0.65)",
		)
		_smoke_traj_mesh = MeshInstance3D.new()
		_smoke_traj_mesh.name = "SmokeTrajectoryMesh"
		_smoke_traj_mesh.top_level = true
		_smoke_traj_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_smoke_traj_mesh.mesh = im
		_smoke_traj_mesh.material_override = tmat
		add_child(_smoke_traj_mesh)
	var mesh_im := _smoke_traj_mesh.mesh as ImmediateMesh
	if mesh_im == null:
		return
	mesh_im.clear_surfaces()
	var fwd: Vector3 = -cam.global_transform.basis.z
	var right: Vector3 = cam.global_transform.basis.x
	var up: Vector3 = cam.global_transform.basis.y
	var p0: Vector3 = cam.global_position + fwd * 0.5 + right * 0.14 - up * 0.05
	var v0: Vector3 = fwd * SmokeProjectileScript.INITIAL_SPEED_M_S
	var g_vec := Vector3(0.0, -gravity, 0.0)
	var pts: PackedVector3Array = [p0]
	var space: PhysicsDirectSpaceState3D = w3d.direct_space_state
	var excl: Array[RID] = [get_rid()]
	var prev: Vector3 = p0
	for i: int in range(1, 33):
		var t: float = float(i) * 0.06
		var nxt: Vector3 = p0 + v0 * t + 0.5 * g_vec * (t * t)
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(prev, nxt, 1, excl))
		if not hit.is_empty():
			pts.append(hit["position"] as Vector3)
			break
		pts.append(nxt)
		prev = nxt
	if pts.size() < 2:
		_smoke_traj_mesh.visible = false
		return
	_smoke_traj_mesh.visible = true
	_smoke_traj_mesh.global_transform = Transform3D.IDENTITY
	mesh_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(pts.size()):
		var pt: Vector3 = pts[i]
		var frac: float = float(i) / float(pts.size() - 1)
		var half_w: float = lerpf(0.016, 0.008, frac)
		var tang: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = tang.cross(Vector3.UP)
		if side.length() < 0.05:
			side = right
		else:
			side = side.normalized()
		mesh_im.surface_add_vertex(pt - side * half_w)
		mesh_im.surface_add_vertex(pt + side * half_w)
	mesh_im.surface_end()


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_first_person(delta: float) -> void:
	if fp_rig == null or cam == null:
		return
	fp_breathe_time += delta
	if _fp_action_ttl > 0.0:
		_fp_action_ttl = maxf(0.0, _fp_action_ttl - delta)
	if fp_swing_t > 0.0:
		fp_swing_t = maxf(0.0, fp_swing_t - delta)
	var planar: float = Vector2(velocity.x, velocity.z).length()
	var moving: bool = is_on_floor() and planar > 0.5
	var bob_amp: float = 0.012
	if is_sprinting:
		bob_amp = 0.022
	elif is_crouching:
		bob_amp = 0.008
	elif not moving:
		bob_amp = 0.003
	# C10-1: ReducedCameraBounce (DefaultGameUserSettings.ini:3) scales
	# the FP bob through the shared seam — never a placebo row.
	bob_amp = InputActions.fp_bob_amplitude(bob_amp, reduced_camera_bounce)
	var bob_y: float = sin(fp_bob_phase * 2.0) * bob_amp + sin(fp_breathe_time * 1.6) * 0.004
	var bob_x: float = cos(fp_bob_phase) * bob_amp * 0.6
	fp_rig.position = fp_base_rig_pos + Vector3(bob_x, bob_y, 0.0)
	fp_rig.rotation.z = cos(fp_bob_phase * 0.5) * 0.008
	var swing_k: float = 0.0
	if not _fp_swing_suppressed and fp_swing_t > 0.0:
		swing_k = fp_swing_t / 0.32
	if _fp_swing_suppressed:
		fp_swing_t = 0.0
		_fp_action_ttl = maxf(_fp_action_ttl, delta * 2.0)
	if _fp_use_real_arms:
		_update_fp_anim_state()
		_update_fp_tool_on_bone(swing_k)
		return
	if fp_tool_root != null:
		fp_tool_root.position = Vector3(0.28, -0.18, -0.62 + swing_k * -0.22)
		fp_tool_root.rotation_degrees = Vector3(swing_k * -55.0, 0.0, swing_k * 12.0)
	if fp_hand_r_root != null:
		fp_hand_r_root.position = Vector3(0.28, -0.24 + swing_k * -0.06, -0.55 + swing_k * -0.12)
		fp_hand_r_root.rotation_degrees = Vector3(-8.0 + swing_k * -30.0, -18.0, -6.0)
	if fp_hand_l_root != null and moving:
		fp_hand_l_root.position.y = -0.24 + cos(fp_bob_phase * 2.0 + 1.2) * bob_amp * 0.7


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_prop_highlight() -> void:
	var best: Node = _get_nearest_ko_guard()
	if best == null:
		best = get_nearest_interactable()
	if best == fp_highlight_target:
		return
	if fp_highlight_target != null and is_instance_valid(fp_highlight_target):
		VfxManager.set_prop_highlight(fp_highlight_target, false)
	fp_highlight_target = best
	if fp_highlight_target != null:
		VfxManager.set_prop_highlight(fp_highlight_target, true)


## Port-only: port composite/presentation helper (anchored subsystems cited at public seams)
func _update_thief_vision() -> void:
	thief_vision = thief_vision_on
	if not is_inside_tree():
		return
	for n: Node in get_tree().get_nodes_in_group("thief_vision_highlight"):
		if n.has_method("set_xray_highlight"):
			n.call("set_xray_highlight", thief_vision_on, "")
		elif n.has_method("set_highlighted"):
			n.call("set_highlighted", thief_vision_on)
		elif n.has_method("set_highlight"):
			n.call("set_highlight", thief_vision_on)


# ---------------------------------------------------------------------------
# Public test API for the M2 suite (game/tests/test_m2_player.gd).
# Thin wrappers over private ticks/state so the suite makes zero
# `call("_...")` / `get("_...")` accesses. No production behavior change:
# every method below forwards to exactly one private tick/getter and adds no
# logic. Names are the migration contract for the w4r-m2-tests lane:
#   test_try_spider_grapple / test_begin_wire_crank / test_tick_wire_crank /
#   test_end_wire_crank / test_update_zipwire_cable / test_tick_wall_climb /
#   test_tick_sustained_systems / test_tick_shock / test_use_smoke_bomb /
#   test_on_sap_armed / test_tp_takedown_atk_start / test_tp_crank_body_skel /
#   test_tp_takedown_stop / test_update_smoke_trajectory /
#   get_test_fp_current_clip / get_test_gear_current_clip /
#   is_test_takedown_presenting / is_test_cranking /
#   is_test_fp_use_real_arms / get_test_fp_arm_holder /
#   get_test_zipwire_cable_mesh / get_test_smoke_traj_mesh.
# ---------------------------------------------------------------------------
## Test seam: drive one wall-climb tick. Returns the private tick's result.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tick_wall_climb(delta: float, wish: Vector3) -> bool:
	return _tick_wall_climb(delta, wish)


## Test seam (Cycle-4): authored scramble settings resolver for a surface.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_scramble_settings_for(surface: String) -> Dictionary:
	return _scramble_settings(surface)


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_try_climb_down_point() -> bool:
	return _try_climb_down_point()


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_end_climb_down() -> void:
	_end_climb_down()


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_apply_wire_stun(target: Variant) -> Dictionary:
	return _apply_wire_stun_on_anchor(target)


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_wire_length_for_rank(rank: int) -> float:
	return wire_length_for_rank(rank)


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_try_ledge_grab() -> bool:
	return _try_ledge_grab()


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_release_ledge_grab() -> void:
	_release_ledge_grab()


## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_wall_climb_speeds_for(surface: String) -> Dictionary:
	return _wall_climb_speeds(surface)


## Test seam (T1-10-E): resolved climb surface name for a hit dictionary.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_wall_climb_surface_name_for(hit: Dictionary) -> String:
	return _wall_climb_surface_name(hit)


## Test seam: enter the wire-crank channel.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_begin_wire_crank() -> void:
	_begin_wire_crank()


## Test seam: advance the wire-crank channel by delta.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tick_wire_crank(delta: float, force_holding: bool = false) -> void:
	_tick_wire_crank(delta, force_holding)


## Test seam: exit the wire-crank channel (keep_hang holds the cable).
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_end_wire_crank(keep_hang: bool = false) -> void:
	_end_wire_crank(keep_hang)
	_test_keep_wire_hang = keep_hang and is_wire_hanging


## Test seam: refresh zipwire cable visibility/transform.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_update_zipwire_cable() -> void:
	_update_zipwire_cable()


## Test seam: run one sustained-systems (disguise/viewcone) tick.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tick_sustained_systems(delta: float) -> void:
	_tick_sustained_systems(delta)


## Test seam: run one shock-debuff tick.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tick_shock(delta: float) -> void:
	_tick_shock(delta)


## Test seam: throw one smoke bomb through the production spawn path.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_use_smoke_bomb() -> void:
	_use_smoke_bomb()


## Test seam: attempt a spider-grapple launch. Returns the private result.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_try_spider_grapple() -> bool:
	return _try_spider_grapple()


## Test seam: deliver a (possibly stale) sap arm-timer callback.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_on_sap_armed(seq: int, aim: Vector3) -> void:
	_on_sap_armed(seq, aim)


## Test seam: start the 3P takedown attacker presentation.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tp_takedown_atk_start(target: Node3D = null) -> void:
	_tp_takedown_atk_start(target)


## Test seam: resolve the 3P crank/takedown body skeleton.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tp_crank_body_skel() -> Skeleton3D:
	return _tp_crank_body_skel()


## Test seam: stop the 3P takedown presentation and restore first person.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_tp_takedown_stop() -> void:
	_tp_takedown_stop()


## Test seam: refresh the smoke-trajectory preview arc.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func test_update_smoke_trajectory() -> void:
	_update_smoke_trajectory()


## Test seam: current 1P arm clip name.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func get_test_fp_current_clip() -> String:
	return _fp_current_clip


## Test seam: current gear crank clip name.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func get_test_gear_current_clip() -> String:
	return _gear_current_clip


## Test seam: true while the 3P takedown is presenting.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func is_test_takedown_presenting() -> bool:
	return _tp_takedown_presenting


## Test seam: true while the wire-crank channel is held.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func is_test_cranking() -> bool:
	return _is_cranking


## Test seam: true when the real BodyUpper1P rig is active.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func is_test_fp_use_real_arms() -> bool:
	return _fp_use_real_arms


## Test seam: 1P arm holder node.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func get_test_fp_arm_holder() -> Node3D:
	return _fp_arm_holder


## Test seam: persistent zipwire cable mesh.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func get_test_zipwire_cable_mesh() -> MeshInstance3D:
	return _zipwire_cable_mesh


## Test seam: smoke-trajectory preview mesh.
## Port-only: test seam wrapper (forwards to private impl; no shipped counterpart)
func get_test_smoke_traj_mesh() -> MeshInstance3D:
	return _smoke_traj_mesh
