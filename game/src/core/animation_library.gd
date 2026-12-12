class_name GuardAnimationLibrary
extends RefCounted
## Real GuardEnforcer motion: resolves clips from
## res://data/generated/anims_manifest.json, parses the animation GLBs at
## runtime with GLTFDocument (the Anims folder ships without editor .import
## files, so ResourceLoader cannot open them directly), and retargets the
## Animation tracks onto the guard mesh Skeleton3D by bone name.
##
## The same retarget core is reused for the ThiefNisha first-person viewmodel
## (build_fp_player): explicit 1P clip names, root translation always
## stripped, all clips looped. See FP_CLIPS.
##
## Retarget rule: a source track `.../Skeleton3D:<bone>` is kept only when
## <bone> exists in the target skeleton; everything else (first-person `_1p`
## bones, cameras, SKEL helper nodes) is dropped and reported. Locomotion
## clips additionally drop `root` translation (in-place conversion: scripted
## velocity drives displacement, the clip must not). No motion is invented:
## if a skeleton shares no bones with a clip, the clip is skipped and the
## guard keeps its procedural fallback.

const MANIFEST_PATH := "res://data/generated/anims_manifest.json"
const META_PATH := "res://data/generated/anims_meta.json"
const META_SCHEMA := "tat2.anims_meta/1"
const ANIM_MAPS_PATH := "res://data/generated/anim_maps.json"
const ANIM_MAPS_SCHEMA := "tat2.anim_maps/1"
const ANIM_BASE := "res://assets/ue/Anims/"
# Explicit clip names per weapon set, in priority order. Regex patterns in
# ROLE_PATTERNS are the fallback when an explicit name is absent.
const CLUB_CLIPS := {
	"neutral_idle": ["AN_GuardEnforcer_NeutralFresh_Idle"],
	"neutral_walk": ["AN_GuardEnforcer_NeutralFresh_Walk_F"],
	"suspicious_idle": ["AN_GuardEnforcer_Suspicious_Idle"],
	"suspicious_walk": ["AN_GuardEnforcer_Suspicious_Walk_F"],
	"alert_idle": ["AN_GuardEnforcer_Club_Alert_Idle"],
	"alert_run": ["AN_GuardEnforcer_Club_Alert_Run_F"],
	"attack": ["AN_GuardEnforcer_Club_Attack_Light_A_Montage"],
	"search": ["AN_GuardEnforcer_Club_VigilantSuspicious_Search"],
	"knockdown": ["AN_GuardEnforcer_Club_Knockdown_Prone__Idle"],
	"slip": ["AN_GuardEnforcer_Slip_MagicSlime_Montage"],
	"takedown_vic": [
		"AN_StealthTakedown_GuardEnforcer__Vic_Montage",
		"AN_StealthTakedown_GuardEnforcer__Vic",
		"AN_TakedownOverhead_Behind_Montage",
		"AN_TakedownOverhead_Behind",
		"AN_TakedownOverhead_Front_Montage",
		"AN_TakedownOverhead_Front",
	],
}
const HA_CLIPS := {
	"neutral_idle": ["AN_GE_HA_NeutralFresh_Idle"],
	"neutral_walk": ["AN_GE_HA_NeutralFresh_Walk_F"],
	"suspicious_idle": ["AN_GE_HA_Suspicious_Idle"],
	"suspicious_walk": ["AN_GE_HA_Suspicious_Walk_F"],
	"alert_idle": ["AN_GE_HA_Alert_Idle"],
	"alert_run": ["AN_GE_HA_Alert_Run_F"],
	"attack": ["AN_GuardEnforcer_Club_Attack_Light_A_Montage"],
	"search": ["AN_Hauntstable_VigilantSuspicious_Search_Montage"],
	"knockdown": ["AN_GuardEnforcer_Club_Knockdown_Prone__Idle"],
	"slip": ["AN_GuardEnforcer_Slip_MagicSlime_Montage"],
	"takedown_vic": [
		"AN_StealthTakedown_GuardEnforcer__Vic_Montage",
		"AN_StealthTakedown_GuardEnforcer__Vic",
		"AN_TakedownOverhead_Behind_Montage",
		"AN_TakedownOverhead_Behind",
		"AN_TakedownOverhead_Front_Montage",
		"AN_TakedownOverhead_Front",
	],
}
const LANTERN_CLIPS := {
	"neutral_idle": ["AN_GuardEnforcer_Lantern_NeutralFresh_Idle"],
	"neutral_walk": ["AN_GuardEnforcer_Lantern_NeutralFresh_Walk_F"],
	"suspicious_idle": ["AN_GuardEnforcer_Lantern_Suspicious_Idle"],
	"suspicious_walk": ["AN_GuardEnforcer_Lantern_Suspicious_Walk_F"],
	"alert_idle": ["AN_GuardEnforcer_Lantern_Alert_Idle"],
	"alert_run": ["AN_GuardEnforcer_Lantern_Alert_Run__F", "AN_GuardEnforcer_Lantern_Alert_Run_F"],
	"attack": ["AN_GuardEnforcer_Club_Attack_Light_A_Montage"],
	"search": [
		"AN_GuardEnforcer_Lantern_VigilantAlert_Search",
		"AN_GuardEnforcer_Lantern_MindfulSuspicious_Search",
	],
	"knockdown": ["AN_GuardEnforcer_Club_Knockdown_Prone__Idle"],
	"slip": ["AN_GuardEnforcer_Slip_MagicSlime_Montage"],
	"takedown_vic": [
		"AN_StealthTakedown_GuardEnforcer__Vic_Montage",
		"AN_StealthTakedown_GuardEnforcer__Vic",
		"AN_TakedownOverhead_Behind_Montage",
		"AN_TakedownOverhead_Behind",
		"AN_TakedownOverhead_Front_Montage",
		"AN_TakedownOverhead_Front",
	],
}
const ROLE_ORDER: Array[String] = [
	"neutral_idle", "neutral_walk", "suspicious_idle", "suspicious_walk",
	"alert_idle", "alert_run", "attack", "search", "knockdown", "slip",
	"takedown_vic",
]
const ROLE_PATTERNS := {
	"neutral_idle": "(?i)neutral.*idle",
	"suspicious_idle": "(?i)suspicious.*idle",
	"alert_idle": "(?i)alert.*idle",
	"neutral_walk": "(?i)neutral.*walk[^_]*_F$",
	"suspicious_walk": "(?i)suspicious.*walk[^_]*_F$",
	"alert_run": "(?i)alert.*run[^_]*_F$",
	"attack": "(?i)attack.*light_a.*montage",
	"search": "(?i)(vIGILANT|mindful).*search$",
	"knockdown": "(?i)knockdown.*prone.*idle",
	"slip": "(?i)slip.*magicslime.*montage",
	"takedown_vic": "(?i)(stealthtakedown.*vic|takedownoverhead.*(behind|front|left|right)).*montage",
}
# Roles whose `root`-bone translation is stripped (in-place locomotion).
const STRIP_ROOT_TRANSLATION: Array[String] = ["neutral_walk", "suspicious_walk", "alert_run"]
## Authored MotionWarping notify rows, verbatim (REAP-MOTION, dossier §a3):
## exactly 5 montages in the whole extracted dump carry one
## AnimNotifyState_MotionWarping instance each on a
## RootMotionModifier_SkewWarp element. Only the LedgeTarget row authors
## provider/transform/easing/rotation fields; the other four author only
## WarpTargetName (absent fields are UE defaults, values UNKNOWN here —
## never invented). Displacement evaluation is the native
## URootMotionModifier_SkewWarp body (STILL_UNVERIFIED, see
## motion_warp_evaluation); no lerp/weight maths is ported.
## Steam: UMotionWarpingComponent field (TAT.hpp:4696, owner
##   ATATCharacterAIBase TAT.hpp:4661); UAnimNotifyState_MotionWarping +
##   URootMotionModifier_SkewWarp (tools/ue4ss/output/CXXHeaderDump/
##   MotionWarping.hpp:82-96,166-172)
## Steam: extracted/json/Art/Animation/CivMale/Anim/Locomotion/
##   AN_CivMale_Idle_03_Montage.json (RootMotionModifier_SkewWarp
##   Properties.WarpTargetName="Root")
## Steam: extracted/json/Art/Animation/CivMale/Anim/Locomotion/
##   AN_CivMale_Idle_04_Montage.json (WarpTargetName="Root")
## Steam: extracted/json/Art/Animation/GuardEnforcer/Anim/Hauntstable/
##   Interact/AN_Hauntstable_Alarm_Trigger_Montage.json ("StartPoint")
## Steam: extracted/json/Art/Animation/GuardEnforcer/Anim/Club/Interact/
##   AN_GuardEnforcer_Club_Alarm_Trigger_Montage.json ("StartPoint")
## Steam: extracted/json/Art/Animation/Base/Anim/Traversal/
##   AN_Climb_Ledge_Idle_Montage.json ("LedgeTarget", Static provider,
##   Translation (0,-40,185), bIgnoreZAxis=false,
##   AddTranslationEasingFunc=EAlphaBlendOption::CubicInOut,
##   bWarpRotation=false)
const MOTION_WARP_ROWS: Dictionary = {
	"AN_CivMale_Idle_03_Montage": [{
		"warp_target_name": "Root",
		"notify_class": "AnimNotifyState_MotionWarping",
		"modifier_class": "RootMotionModifier_SkewWarp",
	}],
	"AN_CivMale_Idle_04_Montage": [{
		"warp_target_name": "Root",
		"notify_class": "AnimNotifyState_MotionWarping",
		"modifier_class": "RootMotionModifier_SkewWarp",
	}],
	"AN_Hauntstable_Alarm_Trigger_Montage": [{
		"warp_target_name": "StartPoint",
		"notify_class": "AnimNotifyState_MotionWarping",
		"modifier_class": "RootMotionModifier_SkewWarp",
	}],
	"AN_GuardEnforcer_Club_Alarm_Trigger_Montage": [{
		"warp_target_name": "StartPoint",
		"notify_class": "AnimNotifyState_MotionWarping",
		"modifier_class": "RootMotionModifier_SkewWarp",
	}],
	"AN_Climb_Ledge_Idle_Montage": [{
		"warp_target_name": "LedgeTarget",
		"notify_class": "AnimNotifyState_MotionWarping",
		"modifier_class": "RootMotionModifier_SkewWarp",
		"warp_point_anim_provider": "EWarpPointAnimProvider::Static",
		"warp_point_anim_translation": Vector3(0.0, -40.0, 185.0),
		"b_ignore_z_axis": false,
		"add_translation_easing_func": "EAlphaBlendOption::CubicInOut",
		"b_warp_rotation": false,
	}],
}
## Authored AnimationWarping StrideWarping node params, verbatim (REAP-
## MOTION, dossier §c1): identical across all 4 stride nodes in all 4 layer
## templates. Graph inputs only — the per-frame evaluation algorithm is
## engine-internal (STILL_UNVERIFIED, see stride_warp_evaluation).
## Steam: AnimGraphNode_StrideWarping Properties @extracted/json/Art/
##   Animation/Base/ABP/Layers/ABP_LayersTemplate_Player.json
##   ([0].Properties.AnimGraphNode_StrideWarping; distinctStride=1 in all
##   4 templates; StrideWarpingBlendInDurationScaled=0.2 in all 4 files)
const STRIDE_WARP_PARAMS: Dictionary = {
	"mode": "EWarpingEvaluationMode::Graph",
	"stride_direction": Vector3(1.0, 0.0, 0.0),
	"stride_scale": 1.0,
	"locomotion_speed": 0.0,
	"min_root_motion_speed_threshold": 10.0,
	"pelvis_bone": "pelvis",
	"ik_foot_root_bone": "ik_foot_root",
	"foot_definitions": [
		{ "ik_foot_bone": "ik_foot_r", "fk_foot_bone": "foot_r", "thigh_bone": "thigh_r" },
		{ "ik_foot_bone": "ik_foot_l", "fk_foot_bone": "foot_l", "thigh_bone": "thigh_l" },
	],
	"stride_scale_modifier": {
		"b_clamp_result": true,
		"b_interp_result": true,
		"clamp_min": 0.0,
		"clamp_max": 1.5,
		"interp_speed_increasing": 10.0,
		"interp_speed_decreasing": 10.0,
	},
	"floor_normal_direction": Vector3(0.0, 0.0, 1.0),
	"gravity_direction": Vector3(0.0, 0.0, -1.0),
	"pelvis_ik_foot_solver": {
		"stiffness_constant": 1.0,
		"dampening_ratio": 1.0,
		"pelvis_adjustment_interp_alpha": 0.5,
		"pelvis_adjustment_max_distance": 10.0,
		"pelvis_adjustment_error_tolerance": 0.01,
		"pelvis_adjustment_max_iter": 3,
	},
	"b_orient_stride_direction_using_floor_normal": true,
	"b_compensate_ik_using_fk_thigh_rotation": true,
	"b_clamp_ik_using_fk_limits": true,
	"b_disable_if_missing_root_motion": true,
	"alpha": 1.0,
	"blend_in_duration_scaled": 0.2,
}
## Authored OrientationWarping spine-bone lists per layer template
## (REAP-MOTION, dossier §c1): Player/Guard/DBNO-main carry
## camera_position, Civilian does not, DBNO's second (1P) node uses the
## _1p spine bones. Shared node scalars are in ORIENTATION_WARP_PARAMS.
## Steam: AnimGraphNode_OrientationWarping[_2] Properties.SpineBones
##   @extracted/json/Art/Animation/Base/ABP/Layers/
##   ABP_LayersTemplate_{Player,Civilian,Guard,DBNO}.json
const ORIENTATION_SPINE_BONES: Dictionary = {
	"Player": ["spine_01", "spine_02", "spine_03", "ik_hand_root", "camera_position"],
	"Civilian": ["spine_01", "spine_02", "spine_03", "ik_hand_root"],
	"Guard": ["spine_01", "spine_02", "spine_03", "ik_hand_root", "camera_position"],
	"DBNO": ["spine_01", "spine_02", "spine_03", "ik_hand_root", "camera_position"],
	"DBNO_1P": ["spine_01_1p", "spine_02_1p", "spine_03_1p", "ik_hand_root"],
}
## Authored OrientationWarping node params shared by all 4 templates
## (verbatim; bCounterCompenstate* keeps the shipped spelling note).
## Steam: AnimGraphNode_OrientationWarping Properties @extracted/json/Art/
##   Animation/Base/ABP/Layers/ABP_LayersTemplate_Player.json
##   ([0].Properties.AnimGraphNode_OrientationWarping)
const ORIENTATION_WARP_PARAMS: Dictionary = {
	"mode": "EWarpingEvaluationMode::Graph",
	"target_time": 0.8,
	"orientation_angle": 0.0,
	"locomotion_angle": 0.0,
	"min_root_motion_speed_threshold": 10.0,
	"locomotion_angle_delta_threshold": 90.0,
	"ik_foot_root_bone": "ik_foot_root",
	"ik_foot_bones": ["ik_foot_l", "ik_foot_r"],
	"rotation_axis": "EAxis::Z",
	"distributed_bone_orientation_alpha": 0.5,
	"rotation_interp_speed": 10.0,
	"counter_compensate_interp_speed": 45.0,
	"max_correction_degrees": 180.0,
	"max_root_motion_delta_to_compensate_degrees": 45.0,
	"b_counter_compensate_interpolation_by_root_motion": true,
	"b_scale_by_global_blend_weight": false,
	"b_use_manual_root_motion_velocity": false,
	"warping_space": "EOrientationWarpingSpace::ComponentTransform",
	"alpha": 1.0,
}
# First-person (ThiefNisha 1P) clip set. Explicit manifest names only: a name
# absent from the manifest is skipped and the caller keeps its procedural
# fallback. No motion is invented, and no guard regex fallback applies here.
const FP_CLIPS := {
	"walk": "AN_Walk_F_1P",
	"sprint": "AN_Sprint_F_1P",
	"crouch": "AN_Crouch_F_1P",
}
const FP_ORDER: Array[String] = ["walk", "sprint", "crouch"]
# Verified 1P tool, idle, crank, action, and disguise clips (all 70/70 `_1p`
# bones in SK_ThiefNisha__BodyUpper.glb; loaded lazily via ensure_fp_clip).
const FP_TOOL_CLIPS := {
	"zipwire_idle": { "clip": "AN_ThiefNisha_Zipwire_StandIdle", "loop": true },
	"zipwire_crouch_idle": { "clip": "AN_ThiefNisha_Zipwire_Crouch_Idle", "loop": true },
	# Cast/aim/anchored pose (UE zipwire CastIdle); the relaxed idle above is
	# only for standing with the tool equipped and no cast/aim in flight.
	"zipwire_cast_idle": { "clip": "AN_ThiefNisha_Zipwire__CastIdle", "loop": true },
	"zipwire_walk": { "clip": "AN_Zipwire_Walk_F_1P", "loop": true },
	"zipwire_sprint": { "clip": "AN_Zipwire_Run_F_1P", "loop": true },
	"zipwire_crank": { "clip": "AN_ThiefNisha_Zipwire__Reload_Loop", "loop": true },
	"zipwire_cast": { "clip": "AN_ThiefNisha_Zipwire__Cast", "loop": false },
	"zipwire_travel": { "clip": "AN_Zipwire_Travel_1P", "loop": true },
	"blackjack_idle": { "clip": "AN_BlackJack__StandIdle", "loop": true },
	"blackjack_crouch_idle": { "clip": "AN_BlackJack_CrouchIdle", "loop": true },
	"blackjack_walk": { "clip": "AN_BlackJack_Walk_F", "loop": true },
	"blackjack_swing": { "clip": "AN_BlackJack_Attack_Light__Slash_R_01", "loop": false },
	"smoke_idle": { "clip": "AN_SmokeBomb__Idle", "loop": true },
	"smoke_crouch_idle": { "clip": "AN_SmokeBomb_Loco_CrouchIdle", "loop": true },
	"smoke_walk": { "clip": "AN_SmokeBomb_Loco_Walk_F", "loop": true },
	"smoke_throw": { "clip": "AN_SmokeBomb__Throw", "loop": false },
	"slithersap_idle": { "clip": "AN_Gear_Generic_InHand_R_Idle", "loop": true },
	"slithersap_crouch_idle": { "clip": "AN_Gear_Generic_InHand_R_CrouchIdle", "loop": true },
	"slithersap_throw": { "clip": "AN_Slime_Throw", "loop": false },
	"fairy_idle": { "clip": "AN_Pickpocket_StandIdle", "loop": true },
	"fairy_crouch_idle": { "clip": "AN_Pickpocket_CrouchIdle", "loop": true },
	"fairy_deploy": { "clip": "AN_Pickpocket_Deploy", "loop": false },
	"vistara_idle": { "clip": "AN_VistaraDiamond_StandIdle", "loop": true },
	"vistara_crouch_idle": { "clip": "AN_VistaraDiamond_CrouchIdle", "loop": true },
	"vistara_equip": { "clip": "AN_VistaraDiamond_Equip", "loop": false },
	"disguise_walk": { "clip": "AN_Disguise_Walk_F_1P", "loop": true },
	"disguise_sprint": { "clip": "AN_Disguise_Sprint_1P", "loop": true },
	"disguise_crouch": { "clip": "AN_Disguise_Crouch_F_1P", "loop": true },
	"disguise_crouch_idle": { "clip": "AN_Disguise_Crouch_Idle_1P", "loop": true },
	"disguise_idle": { "clip": "AN_ThiefCotter_Disguise_StandIdle", "loop": true },
	"disguise_apply": { "clip": "AN_Disguise_ApplySelf", "loop": false },
	"unarmed_idle": { "clip": "AN_ThiefNisha_Unarmed_StandIdle", "loop": true },
	# Traversal clips exist in the 995-clip manifest and retarget onto the same
	# 1P arm skeleton. They were never wired, so the arms stayed in zipwire_idle
	# through mantles/wall climbs (S15/S26 reference expects visible traversal).
	"mantle_050": { "clip": "AN_Mantle_050CM", "loop": false },
	"mantle_100": { "clip": "AN_Mantle_100CM", "loop": false },
	"mantle_150": { "clip": "AN_Mantle_150CM", "loop": false },
	"mantle_200": { "clip": "AN_Mantle_200CM", "loop": false },
	"mantle_250": { "clip": "AN_Mantle_250CM", "loop": false },
	"mantle_300": { "clip": "AN_Mantle_300CM", "loop": false },
	"climb_wall": { "clip": "AN_Climb_WallToMantle_200CM", "loop": true },
	"climb_idle": { "clip": "AN_Climb_Ledge_Idle", "loop": true },
	"climb_to_mantle": { "clip": "AN_Climb_Ledge_ToMantle", "loop": false },
	"jump_inair": { "clip": "AN_Jump_100CM__InAir", "loop": true },
	"jump_land": { "clip": "AN_Jump_100CM__Land", "loop": false },
	# M2 (#52a family): GA_Traversal_Dodge targets the BlackJack dodge
	# montages by direction; the FP caller passes a bare "dodge" role
	# (thief_character._do_dodge), so map it to the forward montage.
	# GA_Traversal_JumpDodge's CDO names no animation (native
	# OSEGameplayAbility_CharacterJumpDodge), so jump_dodge reuses the
	# forward montage — authored clip, no invented motion.
	"dodge": { "clip": "AN_BlackJack_Dodge_F_Montage", "loop": false },
	"jump_dodge": { "clip": "AN_BlackJack_Dodge_F_Montage", "loop": false },
	# A11 dash: the FP caller in _use_dash passes the bare "dash" role.
	# GA_Dash plays via PlayMontageAndWait the authored AN_Thief_Dash_F_
	# Montage (0.283333 s; section Dash; AnimPlayRate 1.0; slot DefaultSlot;
	# FOVBoost_C notify 15.0 over 0.22541317 s; linked sequence
	# AN_Thief_Dash_F__Move 0.35 s root-motion on) — same pattern as "dodge"
	# above (FP caller, mounted form already in the manifest), so bind the
	# mounted stand-in; authored clip, no invented motion. Rate 1.0 default.
	"dash": { "clip": "AN_Thief_Dash_F_Montage", "loop": false },
	"zipwire_travel_up": { "clip": "AN_Zipwire_Travel_Up", "loop": true },
	"zipwire_travel_up_start": { "clip": "AN_Zipwire_Travel_Up_Start", "loop": false },
	"zipwire_travel_start": { "clip": "AN_Zipwire_Travel_Start_1P", "loop": false },
	"vault": { "clip": "AN_CrouchMantle_100", "loop": false },
}
## Authored parkour playback rates (UE AnimMontage `RateScale`): the full-tree
## scan of extracted/json finds exactly one parkour montage with a non-1.0
## rate — AN_Mantle_300CM_Montage ("RateScale": 1.5,
## extracted/json/Art/Animation/Base/Anim/Traversal/AN_Mantle_300CM_Montage.json:535,
## segment AnimPlayRate 1.0 at :52). Every other parkour montage (Mantle
## 050-250, CrouchMantle_100, Climb_WallToMantle_200CM, Climb_Ledge_ToMantle,
## Dash_F, BlackJack dodge) authors no RateScale and segment rate 1.0.
## keyed by port role, applied as AnimationPlayer.speed_scale by the thief
## FP drivers. Absent role == authored 1.0.
const FP_ROLE_RATES := {
	"mantle_300": 1.5, # AN_Mantle_300CM_Montage RateScale 1.5 (dump :535)
}
# All three FP clips are in-place locomotion (scripted velocity drives
# displacement), so `root` translation is always stripped; all loop.
const LOOP_ROLES: Array[String] = [
	"neutral_idle", "neutral_walk", "suspicious_idle", "suspicious_walk",
	"alert_idle", "alert_run", "search", "knockdown",
]
## Third-person crank entry (F13 3P form): AN_Zipwire_Crank_Montage, the 4.65 s
## full-body montage (Slot UpperBody, linked sequence AN_Zipwire__Reload).
## Distinct from FP_TOOL_CLIPS["zipwire_crank"] (the 1P reload loop
## AN_ThiefNisha_Zipwire__Reload_Loop): that entry stays untouched, and this
## table is consumed only by the thief 3P rig, never by the 1P viewmodel.
const TP_CRANK_CLIPS := {
	"zipwire_crank_3p": { "clip": "AN_Zipwire_Crank_Montage", "loop": true },
}
## Zipwire gear (tool skeletal mesh) reload clips. The gear mesh is a separate
## skeleton from the thief character: SK_Zipwire.glb carries 18 joints
## (root/base/barrel/crank/crank_arm/crank_handle/gear/arrow/spring01-03/
## blade_*/hinge_*/battery/trigger), and the UE gear montage animates exactly
## those joints (AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage 4.35 s,
## 507 keys on crank_arm/gear; _Loop 1.32 s, 81 keys). The character 1P reload
## loop (FP_TOOL_CLIPS["zipwire_crank"]) and 3P body montage (TP_CRANK_CLIPS)
## stay separate; this table is consumed only by the tool's own AnimationPlayer
## so the crank/arrow/spring/blade mechanism moves with the hand.
## `start` is the full one-shot reload (4.35 s), `loop` the sustained crank
## cycle (1.32 s at ~1.5 rev/s). Both are authored for the same Zipwire rest
## skeleton as SK_Zipwire.glb, so local rotation tracks map 1:1.
const GEAR_CLIPS := {
	"zipwire_gear_reload_start": {
		"clip": "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage",
		"loop": false,
	},
	"zipwire_gear_reload_loop": {
		"clip": "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Loop",
		"loop": true,
	},
}
## Synced takedown attacker entries (thief 3P form). Primary is the thief-side
## BlackJack stealth pair vs GuardEnforcer (AN_BlackJack_StealthTakedown__
## GuardEnforcer_FromBehind_Montage); alternates are the base Synced stealth
## Atk and the overhead front. Consumed only by the thief 3P rig via
## ensure_tp_takedown_atk_clip, never by the 1P viewmodel or the guard
## tables above. Manifest + GLB cites in task-9 evidence; Attack/unused
## quarantine clips (AN_Takedown_Fall*_Vic, AN_Takedown_Guard_Heavy_Front_Atk,
## AN_BlackJack_Takedown_In/Loop) are NOT listed here.
const TP_TAKEDOWN_CLIPS := {
	"takedown_atk_3p": {
		"clip": "AN_BlackJack_StealthTakedown__GuardEnforcer_FromBehind_Montage",
		"loop": false,
	},
	"takedown_atk_stealth_3p": {
		"clip": "AN_StealthTakedown_GuardEnforcer__Atk_Montage",
		"loop": false,
	},
	"takedown_atk_overhead_3p": { "clip": "AN_TakedownOverhead_Front_Montage", "loop": false },
}
## Swarm #45: authored player knockdown fall (Base clips, ABP_Combat
## Prone or Supine). Consumed only by the thief 3P rig on _enter_downed via
## ensure_tp_knockdown_clip; never the 1P viewmodel or guard tables above.
const TP_KNOCKDOWN_CLIPS := {
	"knockdown_prone_3p": {
		"clip": "AN_Knockdown_Prone",
		"loop": false,
	},
	"crawl_idle_3p": {
		"clip": "AN_Crawl_Idle",
		"loop": true,
	},
}
const TP_COMBAT_CLIPS := {
	"blackjack_light_r01_3p": {
		"clip": "AN_BlackJack_Attack_Light__Slash_R_01_Montage",
		"loop": false,
	},
	"blackjack_light_l01_3p": {
		"clip": "AN_BlackJack_Attack_Light__Slash_L_01_Montage",
		"loop": false,
	},
}
## #277 played-montage census: every authored AnimMontage the port provably
## plays (code references verified in thief_character/guard_ai/tables above),
## with authored lengths from anims_meta.json. The probe asserts each resolves
## with length > 0 and fails when a bound montage disappears from the manifest.
const PLAYED_MONTAGE_LENGTHS := {
	"AN_BlackJack_Attack_Light__Slash_R_01_Montage": 0.66667,
	"AN_BlackJack_Attack_Light__Slash_L_01_Montage": 0.66667,
	"AN_BlackJack_StealthTakedown__GuardEnforcer_FromBehind_Montage": 4.233583,
	"AN_StealthTakedown_GuardEnforcer__Atk_Montage": 3.5,
	"AN_StealthTakedown_GuardEnforcer__Vic_Montage": 3.5,
	"AN_GuardEnforcer_Slip_MagicSlime_Montage": 5.833334,
	"AN_Damage_Electric_Montage": 1.2,
	"AN_Zipwire_Crank_Montage": 4.666666,
	"AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Montage": 4.353333,
	"AN_Zipwire__Gear_Zipwire_Reload_Montage": 4.666666,
	"AN_GuardEnforcer_Club_Attack_Light_A_Montage": 2.133333,
	"AN_GuardEnforcer_Club_Attack_Ranged_Montage": 2.0,
	"AN_ThiefNisha_Zipwire__Reload_Montage": 4.353333,
	"AN_TakedownOverhead_Front_Montage": 1.66667,
	"AN_Thief_Dash_F_Montage": 0.283333,
}
## #277 explicitly-unplayed montage families (reason recorded, not silent).
## DATA (Cycle-4 W-1 census): the authored *_Montage rows exist per family in
## the generated manifests (anims_meta.json / anims_manifest.json, 995 clips
## each) — AN_Disguise_ApplySelf_Montage (anims_meta.json:3436),
## AN_Pickpocket_Deploy_Montage (:19302), AN_Mantle_*_Montage (6 rows,
## :18403), AN_SmokeBomb__Throw_Montage (:20116) — so the sequence-play
## stand-ins below are a rig-fidelity gap (montages carry slots/sections/
## notifies the port rigs don't consume), NOT an absence of authored rows.
## The per-family sequence binds stay STILL_UNVERIFIED until a montage-slot
## consumer lands; closer: anims_meta rows + bytecode montage slots
## (GAP-animation_library-2).
const UNUSED_MONTAGE_FAMILIES := {
	"CivMale/CivFemale": "no civilian ambient-AI consumer (B2 dep)",
	"GuardEnforcer search/investigate/react": "guard AI uses sequences/patterns (B2 dep)",
	"Hauntstable": "astral enemy unimplemented",
	"Disguise equip/steal": "STILL_UNVERIFIED: AN_Disguise_ApplySelf sequence plays",
	"Pickpocket": "STILL_UNVERIFIED: AN_Pickpocket_Deploy sequence plays",
	"Mantle/Climb": "STILL_UNVERIFIED: AN_Mantle_*CM / climb sequences play",
	"SmokeBomb throw": "STILL_UNVERIFIED: AN_SmokeBomb__Throw sequence plays",
	"Gear_* (non-zipwire)": "tool VFX procedural; Dart/Daze/Bolas/Firecracker abilities unported",
	"Lean/Shove/Kick": "no port caller (lean unported)",
	"Sleep/Cower/Revive/Interact loops": "civilian/guard states unported",
	"TPOSE/PLACEHOLDER/Cotter_Shocked": "deprecated / do-not-use per code comments",
}
# Verified GLB-internal take names (the importer keeps the take name, which
# can differ from the manifest stem derived from the filename). Consulted by
# _pick_named_animation's exact pass only, so the firing crank path resolves
# exact with no warning while genuinely unknown clips keep the
# exact -> contains -> first chain with its warnings. Probe-verified:
# AN_ThiefNisha_Zipwire__Reload_Loop.glb carries exactly one take named
# AN_ThiefNisha_Zipwire__Reload (400 tracks, 162/162 BodyUpper bones shared).
# The 3P AN_Zipwire_Crank_Montage needs no entry: its internal name already
# matches the manifest stem exactly.
const CLIP_INTERNAL_EXACT := {
	"AN_ThiefNisha_Zipwire__Reload_Loop": "AN_ThiefNisha_Zipwire__Reload",
	"AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload_Loop": "AN_ThiefNisha_Zipwire__Gear_Zipwire_Reload",
}

static var _manifest_loaded: bool = false
static var _manifest_ok: bool = false
static var _manifest_by_name: Dictionary = {}
static var _manifest_entries: Array = []
# Authored UE metadata: clip basename -> notify/section/slot record from
# res://data/generated/anims_meta.json (produced by tools/parse_anim_meta.py).
static var _meta_loaded: bool = false
static var _meta_ok: bool = false
static var _meta_clips: Dictionary = {}
# Authored blendspace rows from the same anims_meta.json root
# ({asset_name: row}); soft-captured in load_meta, {} when absent.
static var _meta_blendspaces: Dictionary = {}
# clip_name -> {"anim": Animation, "bones": PackedStringArray}
static var _source_cache: Dictionary = {}
# clip_name + "|" + skeleton node name -> Animation (retargeted)
static var _retarget_cache: Dictionary = {}
# Authored DAM/AnimSet mapping rows from anim_maps.json (producer
# tools/parse_class_assets.py): {section: {asset_name: row}}.
static var _maps_loaded: bool = false
static var _maps_ok: bool = false
static var _maps: Dictionary = {}

var weapon: String = "club"
var skeleton_name: String = "Skeleton3D"
var mesh_bones: PackedStringArray = []
var applied: Dictionary = {}
var anim_lengths: Dictionary = {}
var missing_roles: PackedStringArray = []
var _mesh_local: Dictionary = {}
var _mesh_parents: Dictionary = {}
var _mesh_global: Dictionary = {}


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func load_manifest() -> bool:
	if _manifest_loaded:
		return _manifest_ok
	_manifest_loaded = true
	_manifest_ok = false
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_warning("GuardAnimationLibrary: manifest missing: " + MANIFEST_PATH)
		return false
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if f == null:
		push_warning("GuardAnimationLibrary: cannot open manifest")
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_warning("GuardAnimationLibrary: manifest JSON is not a dictionary")
		return false
	var entries = (parsed as Dictionary).get("entries", [])
	if not (entries is Array):
		return false
	_manifest_entries = (entries as Array).duplicate()
	for e in _manifest_entries:
		if e is Dictionary:
			var nm := str((e as Dictionary).get("animation", ""))
			if nm != "" and not _manifest_by_name.has(nm):
				_manifest_by_name[nm] = e
	_manifest_ok = not _manifest_by_name.is_empty()
	return _manifest_ok


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func manifest_clip_count() -> int:
	return _manifest_by_name.size()


## Loads the authored notify/section metadata lazily. This is a separate file
## from the GLB manifest: the manifest carries sampled clip lengths and takes,
## while anims_meta.json carries UE's AnimNotify events, montage sections and
## slots. A missing or stale-schema file is a soft failure (accessors return
## empty) so gameplay keeps its clip retargeting and procedural fallbacks.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func load_meta() -> bool:
	if _meta_loaded:
		return _meta_ok
	_meta_loaded = true
	_meta_ok = false
	if not FileAccess.file_exists(META_PATH):
		push_warning("GuardAnimationLibrary: animation metadata missing: " + META_PATH)
		return false
	var f := FileAccess.open(META_PATH, FileAccess.READ)
	if f == null:
		push_warning("GuardAnimationLibrary: cannot open animation metadata")
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_warning("GuardAnimationLibrary: animation metadata JSON is not a dictionary")
		return false
	var root := parsed as Dictionary
	if str(root.get("schema", "")) != META_SCHEMA:
		push_warning("GuardAnimationLibrary: animation metadata schema mismatch: " + str(root.get("schema", "")))
		return false
	var clips = root.get("clips", null)
	if not (clips is Dictionary):
		push_warning("GuardAnimationLibrary: animation metadata has no clips dictionary")
		return false
	_meta_clips = clips as Dictionary
	# Soft capture (REAP2-BLEND): blendspaces is additive in the same root;
	# absent or non-dictionary leaves {} and never changes clips behavior
	# above (load success still keys on the clips dictionary only).
	var blendspaces = root.get("blendspaces", null)
	_meta_blendspaces = blendspaces as Dictionary if blendspaces is Dictionary else {}
	_meta_ok = not _meta_clips.is_empty()
	return _meta_ok


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func meta_clip_count() -> int:
	return _meta_clips.size() if load_meta() else 0


## Authored metadata for one clip basename, or {} when the clip has no dump
## entry. The dictionary mirrors anims_meta.json's clip object:
## {asset, kind, length, notifies, sections, slots, source_file}.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func get_clip_meta(clip_name: String) -> Dictionary:
	if not load_meta():
		return {}
	var clip = _meta_clips.get(clip_name, null)
	return clip as Dictionary if clip is Dictionary else {}


## Authored blendspace row for one asset name from anims_meta.json, or {}
## when the asset (or the whole blendspaces section) is absent. Row shape
## (tools/parse_anim_meta.py:_blendspace_row): {name, type, skeleton,
## blend_parameters:[{name,min,max,grid}], samples:[{clip,x,y,rate_scale}],
## interpolation:{interpolation_time}?} — NO triangles/grid here.
## Steam: tools/parse_anim_meta.py:324 (_blendspace_row), :375-392 (row +
## interpolation), :603-609 (top-level "blendspaces" key)
static func get_meta_blendspace(asset_name: String) -> Dictionary:
	if not load_meta():
		return {}
	var row = _meta_blendspaces.get(asset_name, null)
	return row as Dictionary if row is Dictionary else {}


## Sorted authored blendspace asset names in anims_meta.json ([] on soft
## failure, mirroring meta_clip_count's lazy-load contract).
## Steam: tools/parse_anim_meta.py:603-609 ("blendspaces" top-level key)
static func meta_blendspace_names() -> Array:
	if not load_meta():
		return []
	var names: Array = _meta_blendspaces.keys()
	names.sort()
	return names


## Authored blendspace count in anims_meta.json (0 on soft failure).
## Steam: tools/parse_anim_meta.py:603-609 ("blendspaces" top-level key)
static func meta_blendspace_count() -> int:
	return _meta_blendspaces.size() if load_meta() else 0


## Loads the authored DAM/AnimSet mapping rows lazily (mantle/ledge gates,
## interact montages, character tag bindings, anim-set triggers, synced
## sets/data, blendspace samples). Soft failure like load_meta: a missing
## or stale-schema file leaves the accessors empty so hand tables and
## procedural fallbacks keep working. Producer:
## tools/parse_class_assets.py -> res://data/generated/anim_maps.json.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func load_anim_maps() -> bool:
	if _maps_loaded:
		return _maps_ok
	_maps_loaded = true
	_maps_ok = false
	if not FileAccess.file_exists(ANIM_MAPS_PATH):
		push_warning("GuardAnimationLibrary: animation maps missing: " + ANIM_MAPS_PATH)
		return false
	var f := FileAccess.open(ANIM_MAPS_PATH, FileAccess.READ)
	if f == null:
		push_warning("GuardAnimationLibrary: cannot open animation maps")
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_warning("GuardAnimationLibrary: animation maps JSON is not a dictionary")
		return false
	var root := parsed as Dictionary
	if str(root.get("schema", "")) != ANIM_MAPS_SCHEMA:
		push_warning(
			"GuardAnimationLibrary: animation maps schema mismatch: "
			+ str(root.get("schema", "")))
		return false
	_maps = root
	_maps_ok = true
	return _maps_ok


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func anim_maps_loaded() -> bool:
	return load_anim_maps()


## Whole payload section ({asset: row}) for `section`, or {} when absent.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func anim_map_section(section: String) -> Dictionary:
	if not load_anim_maps():
		return {}
	var sec: Variant = _maps.get(section, null)
	return sec as Dictionary if sec is Dictionary else {}


## One authored mapping row by asset name (e.g. "DAM_Mantle_PlayerBase_Move_Jog").
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func anim_map(name: String, section: String) -> Dictionary:
	var row: Variant = anim_map_section(section).get(name, null)
	return row as Dictionary if row is Dictionary else {}


## Authored blendspace row for one asset name from anim_maps.json (the
## "blendspaces" section, same lookup idiom as anim_map above), or {} when
## absent. Row shape (tools/parse_class_assets.py:extract_blendspace):
## blend_parameters[{display_name,min,max,grid_num,snap_to_grid}],
## dimension_indices, interpolate_using_grid,
## target_weight_interpolation_speed_per_sec, samples[{animation,
## sample_value{x,y,z},rate_scale}], triangles[{sample_indices,vertices}],
## segments[{sample_indices,vertices_uv}], grid_samples[{indices,weights}],
## skeleton. It DROPS InterpolationTime — that comes only from anims_meta.
## Steam: tools/parse_class_assets.py:459 (extract_blendspace), :476-534
## (triangles/segments/grid_samples/row), :579-584,618-619 (section emit)
static func anim_map_blendspace(asset_name: String) -> Dictionary:
	return anim_map(asset_name, "blendspaces")


## ONE merged blendspace row for `asset_name`, or {} when the asset is
## absent from both generated files (counted by the caller, never
## defaulted silently here). Merge policy (Port-only derivation over the
## two generated rows; neither parser alone carries the full row):
## the anim_maps row wins for triangles / segments / grid_samples /
## dimension_indices / interpolate_using_grid /
## target_weight_interpolation_speed_per_sec (and its samples and
## blend_parameters); the anims_meta row fills `interpolation`
## (interpolation_time, e.g. AimOffset 0.2, dropped by the anim_maps
## parser) and fills `samples` only when the anim_maps row is absent.
## A "name" key carrying `asset_name` is added to a maps-sourced row so a
## bare row can report its asset (port glue, not an authored field).
## Steam: row shapes tools/parse_anim_meta.py:324-392 and
## tools/parse_class_assets.py:459-534 (see accessors above)
static func blendspace_row(asset_name: String) -> Dictionary:
	var maps_row: Dictionary = anim_map_blendspace(asset_name)
	var meta_row: Dictionary = get_meta_blendspace(asset_name)
	if maps_row.is_empty():
		return meta_row.duplicate(true) if not meta_row.is_empty() else {}
	var merged: Dictionary = maps_row.duplicate(true)
	var interp = meta_row.get("interpolation", null)
	if interp is Dictionary:
		merged["interpolation"] = (interp as Dictionary).duplicate(true)
	if not merged.has("name"):
		merged["name"] = asset_name
	return merged


## Authored FAnimNotifyEvent entries for a clip (name, class, time, duration,
## payload), in the order the dumps list them. Empty when no metadata.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func get_notifies(clip_name: String) -> Array:
	var clip := get_clip_meta(clip_name)
	var notifies = clip.get("notifies", [])
	return notifies as Array if notifies is Array else []


## Authored montage sections (name, start, end); empty for sequences and for
## clips without metadata.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func get_sections(clip_name: String) -> Array:
	var clip := get_clip_meta(clip_name)
	var sections = clip.get("sections", [])
	return sections as Array if sections is Array else []


## Nearest authored notify to `time` (seconds from clip start) within
## `tolerance`, or null when none is close enough. This is the query point for
## gameplay wiring; these accessors stay data-only because there is no single
## playback clock in the port: AnimationPlayers are created per rig by
## build_player / build_fp_player / ensure_*_clip and advanced by their owning
## AI or UI node. A future notifier should poll from that owner:
##   var n = GuardAnimationLibrary.notify_at(player.current_animation,
##       player.current_animation_position)
## and fire once when `n` changes across a frame boundary.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func notify_at(clip_name: String, time: float, tolerance: float = 0.05) -> Variant:
	var best = null
	var best_delta: float = 0.0
	for n in get_notifies(clip_name):
		if not (n is Dictionary):
			continue
		var notify := n as Dictionary
		var notify_time: float = float(notify.get("time", 0.0))
		var delta: float = absf(notify_time - time)
		if delta <= tolerance and (best == null or delta < best_delta):
			best = notify
			best_delta = delta
	return best


## Authored MotionWarping notify rows for one clip basename (verbatim
## MOTION_WARP_ROWS copy), or [] when the clip authors none. Data only.
## Steam: MOTION_WARP_ROWS header cites (TAT.hpp:4696; extracted montages)
static func motion_warp_rows(clip_name: String) -> Array:
	var rows: Variant = MOTION_WARP_ROWS.get(clip_name, null)
	if rows is Array:
		return (rows as Array).duplicate(true)
	return []


## One authored MotionWarping row by warp target name (first row when
## `warp_target_name` is ""), or {} when unauthored. {} == UNKNOWN:
## callers must handle it explicitly, never treat it as an applied warp.
## Steam: MOTION_WARP_ROWS header cites (TAT.hpp:4696; extracted montages)
static func motion_warp_row(clip_name: String, warp_target_name: String = "") -> Dictionary:
	for r in motion_warp_rows(clip_name):
		var row: Dictionary = r as Dictionary
		if warp_target_name == "" or str(row.get("warp_target_name", "")) == warp_target_name:
			return row
	return {}


## MotionWarping evaluation seam: returns the authored row plus an explicit
## STILL_UNVERIFIED status. The SkewWarp displacement (translation easing,
## rotation) is the native URootMotionModifier_SkewWarp body, not dumped;
## no lerp/weight maths is invented here and no warp is applied. Callers
## must check `status` and keep their non-warped path on STILL_UNVERIFIED.
## Port-only: STILL_UNVERIFIED evaluation stub over authored rows (native
##   modifier body not in dumps; dossier §a3/a4)
## Steam: row data per MOTION_WARP_ROWS header cites (TAT.hpp:4696;
##   extracted montages; MotionWarping.hpp:166-172 modifier shape)
static func motion_warp_evaluation(clip_name: String, warp_target_name: String = "") -> Dictionary:
	var row: Dictionary = motion_warp_row(clip_name, warp_target_name)
	if row.is_empty():
		return { "status": "UNKNOWN", "row": {}, "clip": clip_name }
	return {
		"status": "STILL_UNVERIFIED",
		"row": row,
		"clip": clip_name,
		"reason": "native SkewWarp displacement not dumped; warp not applied",
	}


## Authored StrideWarping node params (verbatim copy). Data only.
## Steam: STRIDE_WARP_PARAMS header cite (ABP_LayersTemplate_Player.json)
static func stride_warp_params() -> Dictionary:
	return STRIDE_WARP_PARAMS.duplicate(true)


## Authored OrientationWarping node params for one layer template
## (shared scalars + that template's spine-bone list), or {} for an
## unknown template (UNKNOWN handled explicitly by the caller).
## Steam: ORIENTATION_WARP_PARAMS / ORIENTATION_SPINE_BONES header cites
##   (ABP_LayersTemplate_*.json)
static func orientation_warp_params(template: String = "Player") -> Dictionary:
	var spines: Variant = ORIENTATION_SPINE_BONES.get(template, null)
	if not (spines is Array):
		return {}
	var out: Dictionary = ORIENTATION_WARP_PARAMS.duplicate(true)
	out["spine_bones"] = (spines as Array).duplicate()
	return out


## AnimationWarping evaluation seam: returns authored params plus an
## explicit STILL_UNVERIFIED status. The per-frame stride/orientation
## graph evaluation is engine-internal; thresholds/clamps above are
## carried verbatim but no evaluation algorithm is invented here.
## Port-only: STILL_UNVERIFIED evaluation stub over authored node params
##   (engine-internal graph body; dossier §c1)
## Steam: params per STRIDE_WARP_PARAMS / ORIENTATION_WARP_PARAMS cites
static func animation_warping_evaluation(kind: String, template: String = "Player") -> Dictionary:
	if kind == "stride":
		return {
			"status": "STILL_UNVERIFIED",
			"params": stride_warp_params(),
			"reason": "AnimGraphNode_StrideWarping evaluation is engine-internal",
		}
	if kind == "orientation":
		var params: Dictionary = orientation_warp_params(template)
		if params.is_empty():
			return { "status": "UNKNOWN", "params": {}, "template": template }
		return {
			"status": "STILL_UNVERIFIED",
			"params": params,
			"reason": "AnimGraphNode_OrientationWarping evaluation is engine-internal",
		}
	return { "status": "UNKNOWN", "params": {}, "kind": kind }


## --- Native recovery: authored clip-level fields from anims_meta.json ---
## Producer (tools/parse_anim_meta.py:_clip_props) emits these only when the
## dump authors them: root_motion (414 sequences, bEnableRootMotion),
## rate_scale (2 montages), blend_in_s/blend_out_s (99/60 montages).
## Absent field == UE default (false / 1.0 / 0.0); unknown clip is refused
## (-1.0 length, "" kind) so callers keep their procedural fallback.
## REAP-MOTION cut: clip_kind/clip_root_motion/clip_rate_scale/clip_blend
## accessors deleted (0 callers in game/src+tools, grep-verified);
## clip_rate_scale was superseded by FP_ROLE_RATES/fp_role_rate.


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func clip_length_meta(clip_name: String) -> float:
	var meta: Dictionary = get_clip_meta(clip_name)
	if meta.is_empty():
		return -1.0
	return float(meta.get("length", -1.0))


## --- DAM mapping resolvers over anim_maps.json ---
## Steam: UOSEMantleAnimSet @extracted Mantle/DAM_Mantle_*.json
##   (RequiredMode/RequiredSpeed/Animations[Height,Montage]; OSE module,
##    absent from TAT.hpp)
## Steam: UOSELedgeAnimSet @extracted Ledge/DAM_LedgeGrab_*.json
##   (RequiredMode/Animations[HeightOffset,HeightRange,AutoEject,...])
## Steam: UInteractMontageMappingAsset @extracted Interact/DAM_*.json
##   (_instantInteractMontages/_fallbackInstantInteractMontage/_hold...)
## Steam: UTATCharacterAnimationMappingAsset @0x0 (TAT.hpp:8717;
##   extracted CharacterAnimations/DAM_CharacterAnimationMapping_*.json)
## Steam: UTATAnimSetMapping @0x0 (TAT.hpp:8433;
##   extracted AnimSets/DA_AnimSetMapping_*.json)
## Steam: UTATAnimSetTagTriggerSet @0x0 (TAT.hpp:8447;
##   extracted AnimSets/Triggers/DA_AnimSetTriggers_Player.json)
## Steam: USyncedAnimationCharacterMontagesAsset + UOSESynced...DataAsset
##   @extracted SyncedAnimation/DAM_SyncedAnimation_*.json +
##   SyncedAnimationData/DA_SyncedAnimationData_*.json
## All resolvers are pure lookups over the generated rows: no montage is
## invented, widths (heights/ranges) compare in centimetres exactly as
## authored, and an empty result means "no authored row" (caller keeps
## its fallback). Mode strings are the enum tails the producer emits
## (Falling/Scrambling/Crouching/MovingOnGround/WallClimb; Ledge/
## MovingOnGround/Scrambling/WallClimb).


## Every authored mantle set whose RequiredMode matches, in asset order.
## Steam: UOSEMantleAnimSet::RequiredMode (see header above)
static func mantle_sets_for_mode(mode: String) -> Array:
	var out: Array = []
	for name in anim_map_section("mantle").keys():
		var row: Dictionary = anim_map(str(name), "mantle")
		if str(row.get("required_mode", "")) == mode:
			out.append(row)
	return out


## Authored mantle montage for (mode, speed, height), or {} when no set
## matches. RequiredSpeed gates MovingOnGround: Jog authors 350 cm/s,
## Run authors 550 cm/s, Walk authors none. Speed resolution (STILL_
## UNVERIFIED boundary, needs native dump): an exact RequiredSpeed
## match wins; otherwise the greatest authored RequiredSpeed <= the
## query speed wins, else the no-speed set. The height pick is the
## authored row with the greatest Height <= the query height, else the
## smallest authored height (the shipped rows are discrete bands; the
## <= rule is the resolver's documented convention, not a native fact).
## Returns the CAMERA-agnostic row dict {asset, required_mode,
## required_speed_cm_s, height_cm, montage} so thief_character maps
## montage -> its FP role itself (HANDOFF below).
## Steam: UOSEMantleAnimSet::RequiredSpeed (Jog 350.0 / Run 550.0 census)
static func _mantle_speed_pick(
	candidates: Array, speed_cm_s: float
) -> Dictionary:
	var best: Dictionary = {}
	var best_speed: float = -1.0
	var no_speed: Dictionary = {}
	for c in candidates:
		var cd := c as Dictionary
		var rs2: Variant = cd.get("speed", null)
		if rs2 == null:
			no_speed = cd
			continue
		var sp: float = float(rs2)
		var exact: bool = is_equal_approx(sp, speed_cm_s)
		if (exact or sp < speed_cm_s) and sp > best_speed:
			best = cd
			best_speed = sp
	return no_speed if best.is_empty() else best


## Port-only: _mantle_height_pick() port retarget/clip-load glue over imported GLBs; s
static func _mantle_height_pick(anims: Array, height_cm: float) -> Dictionary:
	var picked: Dictionary = {}
	var smallest: Dictionary = {}
	for a in anims:
		if not (a is Dictionary):
			continue
		var ad := a as Dictionary
		var h: float = float(ad.get("height_cm", 0.0))
		if smallest.is_empty() or h < float(smallest.get("height_cm", 0.0)):
			smallest = ad
		if h <= height_cm and (
			picked.is_empty() or h > float(picked.get("height_cm", 0.0))
		):
			picked = ad
	return picked if not picked.is_empty() else smallest


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func mantle_montage(
	mode: String,
	speed_cm_s: float,
	height_cm: float,
) -> Dictionary:
	var candidates: Array = []
	for name in anim_map_section("mantle").keys():
		var row: Dictionary = anim_map(str(name), "mantle")
		if str(row.get("required_mode", "")) != mode:
			continue
		var rs: Variant = row.get("required_speed_cm_s", null)
		candidates.append({ "asset": str(name), "row": row, "speed": rs })
	if candidates.is_empty():
		return {}
	var best: Dictionary = _mantle_speed_pick(candidates, speed_cm_s)
	if best.is_empty():
		return {}
	var brow: Dictionary = best.get("row", {}) as Dictionary
	var picked: Dictionary = _mantle_height_pick(
		brow.get("animations", []) as Array, height_cm)
	if picked.is_empty():
		return {}
	return {
		"asset": str(best.get("asset", "")),
		"required_mode": mode,
		"required_speed_cm_s": brow.get("required_speed_cm_s", null),
		"height_cm": float(picked.get("height_cm", 0.0)),
		"montage": str(picked.get("montage", "")),
	}


## Authored ledge row whose HeightRange contains `height_cm` for `mode`,
## or {} when no authored band covers it. Range inclusion is authored
## [min, max] on both ends (the OnGround 100 cm seam belongs to both the
## 20-100 and 100-160 rows; first match in authored order wins).
## Steam: UOSELedgeAnimSet::Animations.HeightRange (Mount 125-200 auto-eject)
static func ledge_animation(mode: String, height_cm: float) -> Dictionary:
	for name in anim_map_section("ledge").keys():
		var row: Dictionary = anim_map(str(name), "ledge")
		if str(row.get("required_mode", "")) != mode:
			continue
		for a in row.get("animations", []) as Array:
			if not (a is Dictionary):
				continue
			var ad := a as Dictionary
			var hr: Dictionary = ad.get("height_range_cm", {}) as Dictionary
			var lo: float = float(hr.get("min", 0.0))
			var hi: float = float(hr.get("max", 0.0))
			if height_cm >= lo and height_cm <= hi:
				return {
					"asset": str(name),
					"required_mode": mode,
					"height_offset_cm": float(ad.get("height_offset_cm", 0.0)),
					"height_range_cm": hr,
					"auto_eject": bool(ad.get("auto_eject", false)),
					"root_target_offset_cm": ad.get("root_target_offset_cm", {}),
					"montage": str(ad.get("montage", "")),
				}
	return {}


## Authored instant-interact montage for a tag on one character asset,
## falling back to the authored _fallbackInstantInteractMontage (Player/
## Civilian only; Guards author none). "" when neither exists. The
## shipped Instance./Instant. spelling split is data, not normalized.
## Steam: UInteractMontageMappingAsset::_instantInteractMontages
static func interact_instant_montage(asset: String, tag: String) -> String:
	var row: Dictionary = anim_map(asset, "interact")
	var instant: Dictionary = row.get("instant", {}) as Dictionary
	var hit: Variant = instant.get(tag, null)
	if hit is String and str(hit) != "":
		return str(hit)
	var fb: Variant = row.get("fallback_instant", null)
	return str(fb) if fb is String else ""


## Authored hold-interact montage record {montage, asset_path, sub_path}
## for a tag on one character asset, or {} when unauthored.
## Steam: UInteractMontageMappingAsset::_holdInteractMontages
static func interact_hold_montage(asset: String, tag: String) -> Dictionary:
	var row: Dictionary = anim_map(asset, "interact")
	var hold: Dictionary = row.get("hold", {}) as Dictionary
	var hit: Variant = hold.get(tag, null)
	return hit as Dictionary if hit is Dictionary else {}


## Authored character tag -> montage binding, or "" when unauthored.
## Steam: UTATCharacterAnimationMappingAsset::AnimationTagToMontage (TAT.hpp:8717)
static func character_montage(asset: String, tag: String) -> String:
	var row: Dictionary = anim_map(asset, "character_bindings")
	var hit: Variant = row.get(tag, null)
	return str(hit) if hit is String else ""


## Authored AnimSet for a character mapping asset: the by-tag anim set
## when `tag` is authored, else DefaultAnimSet. "" when unknown asset.
## The GuardClubLantern Disguise -> Club cross-row is preserved data.
## Steam: UTATAnimSetMapping::AnimSetsByTag (TAT.hpp:8433)
static func anim_set_for(asset: String, tag: String = "") -> String:
	var row: Dictionary = anim_map(asset, "anim_sets")
	if row.is_empty():
		return ""
	if tag != "":
		var by_tag: Dictionary = row.get("by_tag", {}) as Dictionary
		var hit: Variant = by_tag.get(tag, null)
		if hit is String and str(hit) != "":
			return str(hit)
	var dflt: Variant = row.get("default_anim_set", null)
	return str(dflt) if dflt is String else ""


## Highest-priority authored trigger whose RequiredTag is held.
## Returns {anim_set_tag, priority, required_tag} or {}.
## Steam: UTATAnimSetTagTriggerSet::AnimSetTriggers (Priority 5, TAT.hpp:8447)
static func anim_set_trigger(held_tags: Array) -> Dictionary:
	var best: Dictionary = {}
	var best_pri: float = -1.0
	for name in anim_map_section("anim_set_triggers").keys():
		var sec_row: Variant = anim_map_section("anim_set_triggers").get(name, null)
		var rows: Array = sec_row as Array if sec_row is Array else []
		for t in rows:
			if not (t is Dictionary):
				continue
			var td := t as Dictionary
			var req: String = str(td.get("required_tag", ""))
			if req == "" or not held_tags.has(req):
				continue
			var pri: float = float(td.get("priority", 0.0))
			if pri > best_pri:
				best_pri = pri
				best = {
					"anim_set_tag": str(td.get("anim_set_tag", "")),
					"priority": pri,
					"required_tag": req,
				}
	return best


## Authored synced montage sets for one character asset: list of
## {animation_type_tag, source_montages, target_montages}. [] when the
## asset authors none.
## Steam: USyncedAnimationCharacterMontagesAsset::CharacterMontageSets
static func synced_sets(asset: String) -> Array:
	var row: Variant = anim_map_section("synced").get(asset, null)
	return row as Array if row is Array else []


## Authored synced alignment/constraint row by animation-type tag
## (e.g. "Ability.Synced.AnimationType.HelpUp"), or {} when unauthored.
## bEnabled is emitted only where the dump authors it (Directional
## Front/Left/Right false); absent means the shipped default.
## Steam: UOSESyncedAnimationDataAsset::SyncedAnimationData.Alignment
static func synced_data_for_tag(tag: String) -> Dictionary:
	for name in anim_map_section("synced_data").keys():
		var row: Dictionary = anim_map(str(name), "synced_data")
		if str(row.get("animation_type_tag", "")) == tag:
			var out := row.duplicate()
			out["asset"] = str(name)
			return out
	return {}


## Root-translation strip rule (REAP-MOTION, inlined at the ensure_*
## call sites; the dead should_strip_root_translation wrapper was cut):
## strip `root` translation ONLY for guard in-place locomotion
## (STRIP_ROOT_TRANSLATION) and FP 1P roles (FP_CLIPS/FP_TOOL_CLIPS —
## scripted velocity/camera drives displacement, the 1P arms must not
## translate the camera rig). 3P traversal/mantle/climb/takedown/combat/
## knockdown/crank clips KEEP it (authored displacement is the movement);
## traversal-root warp behaviour itself stays STILL_UNVERIFIED until a
## MotionWarping consumer exists (see motion_warp_evaluation). The
## clip's authored root_motion flag alone never forces a strip.
## Port-only: port retarget rule over authored clip tables (dossier §e CUT-4)


## Steam: UTATAnimSetMapping (TAT.hpp:8433); clip role lookup for authored anim sets
func _role_table() -> Dictionary:
	if weapon == "hauntstable":
		return HA_CLIPS
	if weapon == "lantern":
		return LANTERN_CLIPS
	return CLUB_CLIPS


## UE weapon-set mapping (F12 ground truth): "hauntstable" -> HA_CLIPS
## (AnimSet_Guard_Hauntsable + DAM_CharacterAnimationMapping_GuardHauntsable);
## every other guard (club / ClubLantern / Security bodies) -> CLUB_CLIPS
## (AnimSet_Guard_Club + DAM_CharacterAnimationMapping_GuardBase). Retained
## approximation, not silence: AnimSet_Guard_ClubLantern authors its own
## Lantern locomotion rows (AN_GuardEnforcer_Lantern_* in anims_manifest.json)
## and the Security SK has no Security-specific anims, so both reuse the Club
## table until a lantern/security clip table is authored.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func setup(p_weapon: String, skeleton: Skeleton3D) -> bool:
	if not load_manifest():
		return false
	weapon = p_weapon if p_weapon in ["hauntstable", "lantern"] else "club"
	if skeleton != null:
		skeleton_name = str(skeleton.name)
		mesh_bones = _read_bone_names(skeleton)
		_mesh_local = _read_local_rests(skeleton)
		_mesh_parents = _read_parents(skeleton)
		_mesh_global = _global_rests(_mesh_local, _mesh_parents)
	return true


## Port-only: _read_bone_names() port reader glue over Godot data; no shipped counterpart
static func _read_bone_names(skeleton: Skeleton3D) -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(skeleton.get_bone_count()):
		out.append(skeleton.get_bone_name(i))
	return out


## Rest-space helpers. Source and mesh skeletons share bone names but were
## exported with different rest poses and units (cm vs m), so every animated
## value is converted as a deviation from its own rest pose.
## Port-only: _read_local_rests() port reader glue over Godot data; no shipped counterpart
static func _read_local_rests(skeleton: Skeleton3D) -> Dictionary:
	var local := {}
	for i in range(skeleton.get_bone_count()):
		local[str(skeleton.get_bone_name(i))] = skeleton.get_bone_rest(i)
	return local


## Port-only: _read_parents() port reader glue over Godot data; no shipped counterpart
static func _read_parents(skeleton: Skeleton3D) -> Dictionary:
	var parents := {}
	for i in range(skeleton.get_bone_count()):
		var p: int = skeleton.get_bone_parent(i)
		parents[str(skeleton.get_bone_name(i))] = "" if p < 0 else str(skeleton.get_bone_name(p))
	return parents


## Port-only: _global_rest_fk() port glue helper; no shipped UFunction counterpart verified
static func _global_rest_fk(
	bone: String,
	local: Dictionary,
	parents: Dictionary,
	memo: Dictionary,
) -> Transform3D:
	if memo.has(bone):
		return memo[bone] as Transform3D
	var g: Transform3D = local.get(bone, Transform3D.IDENTITY) as Transform3D
	var p := str(parents.get(bone, ""))
	if p != "" and local.has(p):
		g = _global_rest_fk(p, local, parents, memo) * g
	memo[bone] = g
	return g


## Port-only: _global_rests() port glue helper; no shipped UFunction counterpart verified
static func _global_rests(local: Dictionary, parents: Dictionary) -> Dictionary:
	var memo := {}
	for b in local:
		_global_rest_fk(str(b), local, parents, memo)
	return memo


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func has_clips() -> bool:
	return load_manifest() and not applied.is_empty()


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func applied_clip_count() -> int:
	return applied.size()


## Role lookup against the retargeted table. ROLE_ORDER roles derive from the
## UE AnimSet rows (FreshNeutral / MindfulNeutral / MindfulSuspicious /
## MindfulAlert / VigilantAlert / Combat + VigilantSuspicious search) and the
## DAM GuardBase tags (Guard.Idle, Guard.Search, Guard.Attack.Ranged, Alert.*).
## Returns "" when the role did not retarget; callers keep their fallback.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func clip_for_role(role: String, _weapon: String = "") -> String:
	return str(applied.get(role, ""))


## State-machine transitions, single-sourced against the UE clip roles above.
## ST_Guard states mapped: Patrolling -> NEUTRAL, Greet/React/Intruder stims ->
## SUSPICIOUS, Raise-Alertness/Combat -> ALERTED/COMBAT (AnimSet Combat_* rows
## reuse the Club Alert locomotion: Combat_Idle = Club_Alert_Idle,
## Combat_Run = Club_Alert_Run_F), Search Defensive Locations + Move to nearby
## location / EQS (states 9-17) -> SEARCH, Unconscious -> KNOCKED_OUT.
## DAM tags: Guard.Idle (AN_GuardEnforcer_Suspicious_Idle_Montage_Shortened) is
## the tag-driven idle one-shot; the locomotion loops below are the AnimSet
## rows. DAM Guard.Search (AN_GuardEnforcer_MindfulSuspicious_Search_Montage_
## Shortened) is the stationary tag montage; the port loops the AnimSet
## VigilantSuspicious search row for the SEARCH state instead. Footage:
## KF16 (01:40.20 patrol/alert) for locomotion, KF25 (03:16.80 idle stance,
## hands behind back) for stationary search/idle, KF26 (03:20.20 grapple).
## SEARCH while moving plays suspicious_walk: ST_Guard searches fan out
## (Move to nearby location / EQS), and the search clip is stationary, so
## sliding it under scripted velocity would be wrong motion.
## (T03-09 cite fix: the stale :559/:568 cites pointed at the weapon-set
## table comment and setup() — the EQS cites are :643/:652, here.)
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func clip_for_state(state_name: String, _weapon: String = "", moving: bool = false) -> String:
	match String(state_name).to_upper():
		"NEUTRAL":
			return clip_for_role("neutral_walk" if moving else "neutral_idle")
		"SUSPICIOUS":
			return clip_for_role("suspicious_walk" if moving else "suspicious_idle")
		"ALERTED", "COMBAT":
			return clip_for_role("alert_run" if moving else "alert_idle")
		"SEARCH":
			if moving:
				var walk := clip_for_role("suspicious_walk")
				if walk != "":
					return walk
			return clip_for_role("search")
		"KNOCKED_OUT":
			return clip_for_role("knockdown")
	return ""


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func clip_length(key: String) -> float:
	return float(anim_lengths.get(key, 0.0))


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func build_player(
	skeleton: Skeleton3D,
	skeleton_parent: Node,
	player_host: Node,
) -> AnimationPlayer:
	applied.clear()
	anim_lengths.clear()
	missing_roles.clear()
	if skeleton == null or skeleton_parent == null or player_host == null:
		return null
	if mesh_bones.is_empty():
		mesh_bones = _read_bone_names(skeleton)
	skeleton_name = str(skeleton.name)
	var player := AnimationPlayer.new()
	player.name = "GuardAnimPlayer"
	player_host.add_child(player)
	player.root_node = player.get_path_to(skeleton_parent)
	var lib := AnimationLibrary.new()
	var table := _role_table()
	for role in ROLE_ORDER:
		var clip_name := _resolve_clip(role, table)
		if clip_name == "":
			missing_roles.append(role)
			continue
		var anim := _retargeted(clip_name, role)
		if anim == null:
			missing_roles.append(role)
			continue
		lib.add_animation(role, anim)
		applied[role] = role
		anim_lengths[role] = anim.get_length()
	if lib.get_animation_list().is_empty():
		player.queue_free()
		return null
	player.add_animation_library("", lib)
	return player


## Steam: UTATCharacterAnimationMappingAsset (TAT.hpp:8717); clip name resolution
func _resolve_clip(role: String, table: Dictionary) -> String:
	var explicit = table.get(role, [])
	if explicit is Array:
		for nm in (explicit as Array):
			if _manifest_by_name.has(str(nm)):
				return str(nm)
	var pattern := str(ROLE_PATTERNS.get(role, ""))
	if pattern == "":
		return ""
	var rx := RegEx.new()
	if rx.compile(pattern) != OK:
		return ""
	for e in _manifest_entries:
		if not (e is Dictionary):
			continue
		var nm := str((e as Dictionary).get("animation", ""))
		var glb := str((e as Dictionary).get("glb", ""))
		var guard_related: bool = glb.contains("GuardEnforcer") or nm.contains("GuardEnforcer") or nm.contains("GE_HA") or nm.contains("Hauntstable")
		if not guard_related:
			continue
		if rx.search(nm) != null:
			return nm
	return ""


## Builds the real-clip AnimationPlayer for the ThiefNisha 1P viewmodel,
## mirroring build_player but with the explicit FP_CLIPS table (no guard
## regex fallback, root translation always stripped, all clips looped).
## Uses similarity retargeting (use_similarity=true) so +90 deg X rest-frame
## differences between mesh and anim GLBs are properly rotated.
## Returns null when nothing retargeted so the caller keeps its procedural
## fallback.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func build_fp_player(
	skeleton: Skeleton3D,
	skeleton_parent: Node,
	player_host: Node,
) -> AnimationPlayer:
	applied.clear()
	anim_lengths.clear()
	missing_roles.clear()
	if skeleton == null or skeleton_parent == null or player_host == null:
		return null
	if mesh_bones.is_empty():
		mesh_bones = _read_bone_names(skeleton)
	skeleton_name = str(skeleton.name)
	var player := AnimationPlayer.new()
	player.name = "FPAnimPlayer"
	player_host.add_child(player)
	player.root_node = player.get_path_to(skeleton_parent)
	var lib := AnimationLibrary.new()
	for role in FP_ORDER:
		var clip_name := str(FP_CLIPS.get(role, ""))
		if clip_name == "" or not _manifest_by_name.has(clip_name):
			missing_roles.append(role)
			continue
		# FP_CLIPS roles strip per the strip rule above (in-place 1P loco).
		var anim := _retarget_general(clip_name, FP_CLIPS.has(role), true, true)
		if anim == null:
			missing_roles.append(role)
			continue
		lib.add_animation(clip_name, anim)
		applied[role] = clip_name
		anim_lengths[role] = anim.get_length()
	if lib.get_animation_list().is_empty():
		player.queue_free()
		return null
	player.add_animation_library("", lib)
	ensure_fp_clip(player, "zipwire_idle")
	return player


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_fp_clip(player: AnimationPlayer, role: String) -> String:
	if applied.has(role):
		return str(applied[role])
	if player == null or not load_manifest():
		return ""
	# D2: has_fp_role() is the single table-membership check (the applied hit
	# returned above, so reaching here with no table entry means unknown role).
	if not has_fp_role(role):
		return ""
	var clip_name := ""
	var loop := true
	if FP_TOOL_CLIPS.has(role):
		var spec: Dictionary = FP_TOOL_CLIPS[role] as Dictionary
		clip_name = str(spec.get("clip", ""))
		loop = spec.get("loop", true) == true
	else:
		clip_name = str(FP_CLIPS[role])
		loop = true
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	# FP 1P roles always strip (camera rig); FP traversal root behaviour
	# stays STILL_UNVERIFIED (mantle/climb clips author root motion, but
	# the 1P arms play under scripted displacement — see strip rule).
	var anim := _retarget_general(
		clip_name, FP_CLIPS.has(role) or FP_TOOL_CLIPS.has(role), loop, true)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied[role] = clip_name
	anim_lengths[role] = anim.get_length()
	return clip_name


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func has_fp_role(role: String) -> bool:
	return applied.has(role) or FP_TOOL_CLIPS.has(role) or FP_CLIPS.has(role)


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func fp_clip_for_role(role: String) -> String:
	if applied.has(role):
		return str(applied[role])
	if FP_TOOL_CLIPS.has(role):
		return str((FP_TOOL_CLIPS[role] as Dictionary).get("clip", ""))
	if FP_CLIPS.has(role):
		return str(FP_CLIPS[role])
	return ""


## Authored playback rate for an FP role (AnimationPlayer.speed_scale). Only
## roles in FP_ROLE_RATES deviate from the UE default 1.0; see that table.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func fp_role_rate(role: String) -> float:
	return float(FP_ROLE_RATES.get(role, 1.0))


## Lazily retargets a zipwire gear clip onto the tool skeleton this instance
## was setup() with (mirrors ensure_fp_clip / ensure_tp_crank_clip). Source and
## target are the same SKEL_Zipwire skeleton exported at different unit/root
## frames, so this uses the same-skeleton rotation retarget below (not the
## cross-rig similarity path). Returns the animation name, or "" when the
## manifest lacks the clip or the skeletons share no bones. Dedicated library
## instance bound to the tool skeleton only (never the 1P/3P character instances).
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_gear_clip(player: AnimationPlayer, role: String) -> String:
	if applied.has(role):
		return str(applied[role])
	if player == null or not load_manifest():
		return ""
	if not GEAR_CLIPS.has(role):
		return ""
	var spec: Dictionary = GEAR_CLIPS[role] as Dictionary
	var clip_name := str(spec.get("clip", ""))
	var loop: bool = spec.get("loop", true) == true
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	var anim := _retarget_gear_clip(clip_name, loop)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied[role] = clip_name
	anim_lengths[role] = anim.get_length()
	return clip_name


## Lazily retargets the 3P crank montage onto the 3P skeleton this instance
## was setup() with (mirrors ensure_fp_clip for the single 3P crank role;
## similarity retarget matches the thief-skeleton precedent in
## build_fp_player/ensure_fp_clip). Returns the animation name, or "" when
## the manifest lacks the clip or the skeletons share no bones. The caller
## must use a dedicated library instance bound to the 3P skeleton: sharing
## the 1P instance would pollute its applied map with 3P bones.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_tp_crank_clip(player: AnimationPlayer) -> String:
	if applied.has("zipwire_crank_3p"):
		return str(applied["zipwire_crank_3p"])
	if player == null or not load_manifest():
		return ""
	var spec: Dictionary = TP_CRANK_CLIPS["zipwire_crank_3p"] as Dictionary
	var clip_name := str(spec.get("clip", ""))
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	# 3P crank keeps root per the strip rule (not locomotion/FP).
	var anim := _retarget_general(clip_name, false, true, true)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied["zipwire_crank_3p"] = clip_name
	anim_lengths["zipwire_crank_3p"] = anim.get_length()
	return clip_name


## Lazily retargets the 3P takedown attacker montage onto the 3P skeleton
## this instance was setup() with (mirrors ensure_tp_crank_clip; one-shot,
## root KEPT per strip rule, similarity retarget for the thief skeleton).
## role defaults to the BlackJack GuardEnforcer FromBehind pair; alternates
## are TP_TAKEDOWN_CLIPS keys. Returns the animation name, or "" when the
## manifest lacks the clip or the skeletons share no bones. Dedicated library
## instance bound to the 3P skeleton only (never the 1P instance).
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_tp_takedown_atk_clip(
	player: AnimationPlayer,
	role: String = "takedown_atk_3p",
) -> String:
	if applied.has(role):
		return str(applied[role])
	if player == null or not load_manifest():
		return ""
	if not TP_TAKEDOWN_CLIPS.has(role):
		return ""
	var spec: Dictionary = TP_TAKEDOWN_CLIPS[role] as Dictionary
	var clip_name := str(spec.get("clip", ""))
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	# Takedown keeps root per strip rule; warp displacement STILL_UNVERIFIED.
	var anim := _retarget_general(clip_name, false, false, true)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied[role] = clip_name
	anim_lengths[role] = anim.get_length()
	return clip_name


## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_tp_combat_clip(
	player: AnimationPlayer,
	role: String = "blackjack_light_r01_3p",
) -> String:
	if applied.has(role):
		return str(applied[role])
	if player == null or not load_manifest():
		return ""
	if not TP_COMBAT_CLIPS.has(role):
		return ""
	var spec: Dictionary = TP_COMBAT_CLIPS[role] as Dictionary
	var clip_name := str(spec.get("clip", ""))
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	# Combat one-shot keeps root per strip rule.
	var anim := _retarget_general(clip_name, false, false, true)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied[role] = clip_name
	anim_lengths[role] = anim.get_length()
	return clip_name


## Swarm #45: bind the authored Base knockdown/crawl clip onto a 3P
## AnimationPlayer (same retarget contract as ensure_tp_takedown_atk_clip).
## Returns the animation name or "" when the manifest lacks the clip.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
func ensure_tp_knockdown_clip(player: AnimationPlayer, role: String) -> String:
	if applied.has(role):
		return str(applied[role])
	if player == null or not load_manifest():
		return ""
	if not TP_KNOCKDOWN_CLIPS.has(role):
		return ""
	var spec: Dictionary = TP_KNOCKDOWN_CLIPS[role] as Dictionary
	var clip_name := str(spec.get("clip", ""))
	if clip_name == "" or not _manifest_by_name.has(clip_name):
		return ""
	# Knockdown/crawl keeps root per strip rule (fall is the movement).
	var anim := _retarget_general(clip_name, false, bool(spec.get("loop", false)), true)
	if anim == null:
		return ""
	var lib: AnimationLibrary = player.get_animation_library("") if player.has_animation_library("") else null
	if lib == null:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)
	if not lib.has_animation(clip_name):
		lib.add_animation(clip_name, anim)
	applied[role] = clip_name
	anim_lengths[role] = anim.get_length()
	return clip_name


## Port-only: _retargeted() port retarget/clip-load glue over imported GLBs; shipped r
func _retargeted(clip_name: String, role: String) -> Animation:
	return _retarget_general(
		clip_name,
		STRIP_ROOT_TRANSLATION.has(role),
		LOOP_ROLES.has(role),
		true,
	)


## Same-skeleton retarget for the zipwire gear (SK_Zipwire -> SK_Zipwire).
## The Anims GLB and the mesh GLB share every local bone rest except the root
## (+90 deg X in the imported mesh skeleton, -90 deg X instance rotation) and
## crank (-19.5 deg X static roll), so the identity that must be preserved is
## the *bind-relative* local pose:
##   pose_delta = anim_local * source_rest_local^-1
## Only rotation tracks are mapped: the exporter's translation/scale channels
## are written in an absolute node space whose rest differs from the skin bind
## rest (e.g. crank_arm track 5.25 cm vs bind 6.0 cm), so replaying them would
## translate the mechanism off its pivots. The UE reload's visible motion is
## rotational (crank/gear/arrow/blades); one-key rotation tracks are skipped so
## the crank bind roll is not double-applied.
## The generic similarity retarget rotates the crank axis from local +Y into
## local +Z because it compensates the root export difference; that is correct
## for cross-rig character retargets but wrong for this same-skeleton pair.
## Port-only: _retarget_gear_clip() port retarget/clip-load glue over imported GLBs; s
func _retarget_gear_clip(clip_name: String, loop: bool) -> Animation:
	var key := clip_name + "|gear|" + skeleton_name
	if _retarget_cache.has(key):
		return _retarget_cache[key] as Animation
	var info := _load_source(clip_name)
	if info.is_empty():
		return null
	var src := info["anim"] as Animation
	if src == null:
		return null
	var src_local := info["src_local"] as Dictionary
	if src_local.is_empty() or _mesh_local.is_empty():
		return null
	var mesh_set := {}
	for b in mesh_bones:
		mesh_set[str(b)] = true
	var out := Animation.new()
	out.set_length(src.get_length())
	out.set_step(src.get_step())
	for ti in range(src.get_track_count()):
		var path: NodePath = src.track_get_path(ti)
		if path.get_subname_count() == 0:
			continue
		if src.track_get_type(ti) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := str(path.get_subname(0))
		if not mesh_set.has(bone) or not src_local.has(bone):
			continue
		if src.track_get_key_count(ti) <= 1:
			continue
		var nti: int = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(nti, NodePath(skeleton_name + ":" + bone))
		out.track_set_interpolation_type(nti, src.track_get_interpolation_type(ti))
		var src_rest: Transform3D = src_local[bone] as Transform3D
		var inv_rest_q: Quaternion = src_rest.basis.get_rotation_quaternion().inverse().normalized()
		for ki in range(src.track_get_key_count(ti)):
			var kt: float = src.track_get_key_time(ti, ki)
			var kv = src.track_get_key_value(ti, ki)
			var nv = kv
			if kv is Quaternion:
				nv = ((kv as Quaternion) * inv_rest_q).normalized()
			var nki: int = out.track_insert_key(nti, kt, nv)
			out.track_set_key_transition(nti, nki, src.track_get_key_transition(ti, ki))
	if out.get_track_count() == 0:
		push_warning("GuardAnimationLibrary: gear clip '" + clip_name + "' shares no rotation tracks with the tool skeleton; skipped")
		return null
	out.set_loop_mode(Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE)
	_retarget_cache[key] = out
	return out


## Port-only: _retarget_general() port retarget/clip-load glue over imported GLBs; shi
func _retarget_general(
	clip_name: String,
	strip_root: bool,
	loop: bool,
	use_similarity: bool = true,
) -> Animation:
	var key := clip_name + "|" + skeleton_name + ("|sim" if use_similarity else "") \
		+ ("|strip" if strip_root else "|keep")
	if _retarget_cache.has(key):
		return _retarget_cache[key] as Animation
	var info := _load_source(clip_name)
	if info.is_empty():
		return null
	var src := info["anim"] as Animation
	if src == null:
		return null
	var src_local := info["src_local"] as Dictionary
	var src_global := info["src_global"] as Dictionary
	var src_parents := info["src_parents"] as Dictionary
	if src_local.is_empty() or src_global.is_empty():
		return null
	if _mesh_local.is_empty() or _mesh_global.is_empty():
		return null
	var mesh_set := {}
	for b in mesh_bones:
		mesh_set[str(b)] = true
	# Unit factor from the pelvis rest-length ratio (cm -> m).
	var k: float = 0.01
	var mrest_p = _mesh_local.get("pelvis", null)
	var arest_p = src_local.get("pelvis", null)
	if mrest_p is Transform3D and arest_p is Transform3D:
		var ml: float = (mrest_p as Transform3D).origin.length()
		var al: float = (arest_p as Transform3D).origin.length()
		if al > 0.0001 and ml > 0.0001:
			k = ml / al
	# Per-bone constants: rotation pre-rotation and parent-frame correction.
	var pre: Dictionary = {}
	for b in mesh_set:
		var bs := str(b)
		if not src_local.has(bs):
			continue
		var qm: Quaternion = ((_mesh_local[bs] as Transform3D).basis.get_rotation_quaternion()).normalized()
		var qa: Quaternion = ((src_local[bs] as Transform3D).basis.get_rotation_quaternion()).normalized()
		var mp := str(_mesh_parents.get(bs, ""))
		var sp := str(src_parents.get(bs, ""))
		var rm := Quaternion.IDENTITY
		var ra := Quaternion.IDENTITY
		if mp != "" and _mesh_global.has(mp):
			rm = ((_mesh_global[mp] as Transform3D).basis.get_rotation_quaternion()).normalized()
		if sp != "" and src_global.has(sp):
			ra = ((src_global[sp] as Transform3D).basis.get_rotation_quaternion()).normalized()
		if use_similarity:
			var gm_b: Quaternion = ((_mesh_global[bs] as Transform3D).basis.get_rotation_quaternion()).normalized() if _mesh_global.has(bs) else Quaternion.IDENTITY
			var ga_b: Quaternion = ((src_global[bs] as Transform3D).basis.get_rotation_quaternion()).normalized() if src_global.has(bs) else Quaternion.IDENTITY
			pre[bs] = {
				"q_left": (rm.inverse() * ra).normalized(),
				"q_right": (ga_b.inverse() * gm_b).normalized(),
				"corr": (rm.inverse() * ra).normalized(),
				"pa": (src_local[bs] as Transform3D).origin,
				"pm": (_mesh_local[bs] as Transform3D).origin,
			}
		else:
			pre[bs] = {
				"q": (qm * qa.inverse()).normalized(),
				"corr": (rm * ra.inverse()).normalized(),
				"pa": (src_local[bs] as Transform3D).origin,
				"pm": (_mesh_local[bs] as Transform3D).origin,
			}
	var out := Animation.new()
	out.set_length(src.get_length())
	out.set_step(src.get_step())
	for ti in range(src.get_track_count()):
		var path: NodePath = src.track_get_path(ti)
		if path.get_subname_count() == 0:
			continue
		var bone := str(path.get_subname(0))
		if not mesh_set.has(bone) or not pre.has(bone):
			continue
		if strip_root and bone == "root" and src.track_get_type(ti) == Animation.TYPE_POSITION_3D:
			continue
		var ttype: int = src.track_get_type(ti)
		var nti: int = out.add_track(ttype)
		out.track_set_path(nti, NodePath(skeleton_name + ":" + bone))
		out.track_set_interpolation_type(nti, src.track_get_interpolation_type(ti))
		var c: Dictionary = pre[bone] as Dictionary
		for ki in range(src.track_get_key_count(ti)):
			var kt: float = src.track_get_key_time(ti, ki)
			var kv = src.track_get_key_value(ti, ki)
			var nv = kv
			if ttype == Animation.TYPE_POSITION_3D and kv is Vector3:
				var off: Vector3 = ((kv as Vector3) - (c["pa"] as Vector3)) * k
				nv = (c["pm"] as Vector3) + ((c["corr"] as Quaternion) * off)
			elif ttype == Animation.TYPE_ROTATION_3D and kv is Quaternion:
				if use_similarity:
					nv = ((c["q_left"] as Quaternion) * (kv as Quaternion) * (c["q_right"] as Quaternion)).normalized()
				else:
					nv = ((c["q"] as Quaternion) * (kv as Quaternion)).normalized()
			var nki: int = out.track_insert_key(nti, kt, nv)
			out.track_set_key_transition(nti, nki, src.track_get_key_transition(ti, ki))
	if out.get_track_count() == 0:
		push_warning("GuardAnimationLibrary: clip '" + clip_name + "' shares no bones with skeleton; skipped (procedural fallback kept)")
		return null
	if loop:
		out.set_loop_mode(Animation.LOOP_LINEAR)
	else:
		out.set_loop_mode(Animation.LOOP_NONE)
	_retarget_cache[key] = out
	return out


## Name-matched clip pick (P0-2 fix). Manifest clip names equal the GLB stem
## (e.g. AN_StealthTakedown_GuardEnforcer__Vic_Montage); a takedown GLB packing
## Atk+Vic takes must resolve the requested side, never the first animation.
## Pass 1: exact match. Pass 2: contains-match (importer renames). Else first
## with a loud warning naming the mismatch. Returns null when no player carries
## any animation.
## Port-only: _pick_named_animation() port lookup/index helper; no shipped counterpart verified
static func _pick_named_animation(players: Array, clip_name: String) -> Animation:
	var fallback: Animation = null
	var fallback_name := ""
	var loose: Animation = null
	var loose_name := ""
	var exact_alias := str(CLIP_INTERNAL_EXACT.get(clip_name, ""))
	for p in players:
		var pl := p as AnimationPlayer
		if pl == null:
			continue
		for lib_name in pl.get_animation_library_list():
			var lib := pl.get_animation_library(lib_name)
			if lib == null:
				continue
			for an in lib.get_animation_list():
				var cand := lib.get_animation(an) as Animation
				if cand == null:
					continue
				if fallback == null:
					fallback = cand
					fallback_name = str(an)
				var an_name := str(an)
				if an_name == clip_name or (exact_alias != "" and an_name == exact_alias):
					return cand
				if loose == null and (an_name.contains(clip_name) or clip_name.contains(an_name)):
					loose = cand
					loose_name = an_name
	if loose != null:
		push_warning("GuardAnimationLibrary: clip '" + clip_name + "' has no exact animation; using contains-match '" + loose_name + "' (verify Atk vs Vic side)")
		return loose
	if fallback != null:
		push_warning("GuardAnimationLibrary: clip '" + clip_name + "' not found in GLB; using first animation '" + fallback_name + "' (wrong-side risk)")
	return fallback


## Port-only: _load_source() port data-load glue; authored data read via Godot resources/JSON
static func _load_source(clip_name: String) -> Dictionary:
	if _source_cache.has(clip_name):
		return _source_cache[clip_name] as Dictionary
	var result := {}
	if not _manifest_by_name.has(clip_name):
		return result
	var entry = _manifest_by_name[clip_name]
	# B8-11: the manifest is generated data, not trusted code — a crafted
	# `glb` value must not escape ANIM_BASE into arbitrary res:// scenes
	# (ResourceLoader.load would instantiate them, scripts included).
	var rel_glb := str((entry as Dictionary).get("glb", "")).replace("\\", "/")
	if rel_glb.is_empty() or rel_glb.begins_with("/") or rel_glb.contains("://") \
			or rel_glb.split("/").has(".."):
		push_warning("GuardAnimationLibrary: manifest glb for '" + clip_name + "' escapes anims root; refusing load: " + rel_glb)
		return result
	var res_path := (ANIM_BASE + rel_glb).simplify_path()
	if not res_path.begins_with(ANIM_BASE):
		push_warning("GuardAnimationLibrary: manifest glb for '" + clip_name + "' escapes anims root; refusing load: " + rel_glb)
		return result
	var anim: Animation = null
	var src_local := {}
	var src_parents := {}
	var packed: PackedScene = null
	if ResourceLoader.exists(res_path):
		packed = ResourceLoader.load(res_path) as PackedScene
	if packed != null:
		var inst: Node = packed.instantiate()
		if inst != null:
			var anim_players := inst.find_children("*", "AnimationPlayer", true, false)
			anim = _pick_named_animation(anim_players, clip_name)
			for s in inst.find_children("*", "Skeleton3D", true, false):
				if src_local.is_empty():
					var ssk := s as Skeleton3D
					src_local = _read_local_rests(ssk)
					src_parents = _read_parents(ssk)
			inst.queue_free()
	if packed == null and FileAccess.file_exists(res_path):
		var f := FileAccess.open(res_path, FileAccess.READ)
		if f != null:
			var data := f.get_buffer(f.get_length())
			f.close()
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			var err: Error = doc.append_from_buffer(data, ANIM_BASE + "TAT/", state, 0)
			if err == OK:
				var gen: Node = doc.generate_scene(state, 30.0, false, true)
				if gen != null:
					var gen_players := gen.find_children("*", "AnimationPlayer", true, false)
					anim = _pick_named_animation(gen_players, clip_name)
					for s in gen.find_children("*", "Skeleton3D", true, false):
						if src_local.is_empty():
							var ssk := s as Skeleton3D
							src_local = _read_local_rests(ssk)
							src_parents = _read_parents(ssk)
					gen.queue_free()
	if anim == null or src_local.is_empty():
		push_warning("GuardAnimationLibrary: could not load clip '" + clip_name + "'")
		return result
	var src_global := _global_rests(src_local, src_parents)
	var bones := PackedStringArray()
	var seen := {}
	for ti in range(anim.get_track_count()):
		var tpath: NodePath = anim.track_get_path(ti)
		if tpath.get_subname_count() == 0:
			continue
		var bone := str(tpath.get_subname(0))
		if not seen.has(bone):
			seen[bone] = true
			bones.append(bone)
	result = {
		"anim": anim,
		"bones": bones,
		"src_local": src_local,
		"src_parents": src_parents,
		"src_global": src_global,
	}
	_source_cache[clip_name] = result
	return result


## Drops manifest and retarget caches so animations do not survive shutdown.
## Port-only: port retarget/manifest consumer; shipped mapping assets are data-only (see
## per-function Steam rows where 1:1)
static func cleanup_static_caches() -> void:
	_manifest_loaded = false
	_manifest_ok = false
	_manifest_by_name.clear()
	_manifest_entries.clear()
	_meta_loaded = false
	_meta_ok = false
	_meta_clips.clear()
	_source_cache.clear()
	_retarget_cache.clear()
