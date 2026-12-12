# T08 — Animation (Wave 1 + depth-2 verified dossier)

HEAD `b5ee979cd2c032415acc325460e581850bba0496` · 2026-12-11 · read-only: no
Godot/Ghidra/game/`drive.sh` run (`not verified` where unrun). Wave-2
verification: 10 lane workers re-grepped/sampled every lane below; corrections
to Wave-1 are marked **[CORR]**.

Sources: `docs/loop/cycle5/CYCLE_5_PROGRAM.md`,
`docs/loop/dump2/unparsed86.md`, `docs/loop/dump2/SUMMARY.md`,
`/tmp/opencode/dump2/static_extract/{ai_graphs,class_assets}.json`,
`game/src/core/animation_library.gd` (1,308 lines, `GuardAnimationLibrary`),
`game/src/core/anim/blendspace_evaluator.gd` (364 lines),
`game/src/player/anim_notify.gd` (254 lines, `AnimNotifyClock`).

## Counts table

| Asset family | Shipped (census/producer) | On disk (`extracted/json`) | Producer wired to `game/data/generated/`? | Port runtime consumer (`game/src`) |
|---|---|---|---|---|
| AnimBlueprint (`ABP_*`/`AnimSet_*`/`BPI_*`/`ALI_*`) | 50/50 (`unparsed86.md:13`; `ai_graphs.json` counts `anim_blueprints=50`) | 50 rows in producer | **Yes, summary only**: `tools/parse_ai_graphs.py` → `game/data/generated/ai/ai_graphs.json` (50), `Makefile:150` | **None by stem, 0 code** (43 zero-hit + 7 comment/test-only **[CORR]**) |
| BlendSpace | 8 (82 samples) | 8 files | **No**: `anims_meta.json` 0 `BS_*` rows (verified) | **0 production**; 2 test files only |
| BlendSpace1D | 5 (15 samples) | 5 files | No (same) | 0 production |
| AimOffsetBlendSpace | 1 (15 samples) | 1 (`Lyra/AimOffset.json`) | No | 0 production (`consumer_hits` files=0) |
| DAM Interact (`InteractMontageMappingAsset`) | 4 | 4 | Standalone only (`extract_class_assets.py` → `/tmp/.../class_assets.json`); **not wired** | 0 (basename grep) |
| DAM LedgeGrab (`OSELedgeAnimSet`) | 4 | 4 | Standalone only | 0; hardcoded substitute (§03) |
| DAM Mantle (`OSEMantleAnimSet`) | 7 | 7 | Standalone only | 0; hardcoded substitute (§03) |
| DAM Synced (`SyncedAnimationCharacterMontagesAsset`) | 4 | 4 | Standalone only | 0; clip tables substitute (§05) |
| `OSESyncedAnimationDataAsset` | 10 | 10 | Standalone only **[CORR: files=0 too]** | 0; 3-entry clip table (§05) |
| DAM CharacterMapping (`TATCharacterAnimationMappingAsset`) | 4 (Civilian 10 / GuardBase 14 / Hauntsable 14 / PlayerBase 9 rows **[CORR]**) | 4 | Standalone only | 0 code; 2 comment-cited names |
| `DA_AnimSetMapping_*` (`TATAnimSetMapping`) | 6 | 6 | Standalone only | 0; hardcoded `setup()` (§04) |
| `DA_AnimSetTriggers_Player` | 1 | 1 | Standalone only | 0 |
| Skeleton | 32 total / 29 dumped (`extracted/census.json`; missing 3 = `SK_TarpA/B/C`) | 28 `SKEL_*.json` + 1 `SK_KnockoutBomb_Skeleton.json` = 29 **[CORR]** | Bones via `.glb` skins; Skeleton JSON unread | Retarget reads GLB rests (§06) |
| `.glb` files | 2,065 in `extracted/` (measured) | 995 in `game/` (all `game/assets/ue/Anims/`, measured) | `anims_manifest.json` 995 entries | `animation_library.gd` GLTF/ResourceLoader (§06) |
| Anim clips (`anims_meta.json`) | 995 | 995 `.glb` in `game/` | `tools/parse_anim_meta.py` | `GuardAnimationLibrary.load_meta()` (`animation_library.gd:404`) |

Producer-vs-consumer headline: **only `parse_ai_graphs` (ABP summaries) and
`parse_anim_meta` (clip lengths/notifies/sections) are wired**; the 33-class
`class_assets.json` producer (`tools/re/offline_dump/dump2/extract_class_assets.py`,
no `tools/parse_class_assets.py`, no `Makefile` entry — grep 0, re-verified)
is **not** wired into `make normalize`, and **no DAM/DA_AnimSet/Synced asset
basename has a runtime consumer** (§10).

Verdicts: 01 REWRITE · 02 REWRITE · 03 PORT-MISSING · 04 PORT-MISSING ·
05 PORT-MISSING · 06 KEEP (bones) · 07 REWRITE · 08 REWRITE-labels/steer KEEP ·
09 PORT-MISSING · 10 PORT-MISSING×40, DELETE=0.

---

## T08-01 — AnimBlueprints ×50 vs `animation_library.gd` — **REWRITE** (verified, 1 correction)

Producer (`ai_graphs.json:1089` `anim_blueprints=50`; mirrored wired
`game/data/generated/ai/ai_graphs.json`, 50 rows) emits per-ABP **only**
`target_skeleton`, `graph_node_classes`, `graph_node_count`,
`saved_pose_groups` (`ai_graphs.json:285-290,315-329` sampled) — no
sequence/blend/slot/transition refs, so the summary cannot drive a consumer.
Breakdown: interface stubs 5 (0 nodes, `null` skeleton) · `AnimSet_*` stubs 9
(0 nodes) · layer templates 4 (`null` skeleton, 77–130 nodes) · Base graphs 8
(`SKEL_Base`; `ABP__CoreLyra` 186 nodes/16 classes, `ABP_Zipwire` 74,
`ABP_Climb` 61, `ABP_HitReact` 31, `ABP_Combat` 27, `ABP_Slide` 23,
`ABPL_FaceExpressions` 16, `ABP_CopyPose` 2) · guard melee layer 1 · thief
tool layers 11 (21–51 nodes) · `ABPL_ThiefNisha_Zipwire` 92 · Dyn copy-pose 2
· gear ABPs 9.

**[CORR]** Wave-1 "44/50 zero-hit" refuted off-by-one: independent re-grep =
**43 strict-zero stems, 7 hit-stems, 0 code consumers**. Hits all
comment/test-only: `ABP_Combat` — `animation_library.gd:258` comment;
`AnimSet_Guard_{Club,ClubLantern,Hauntsable}` — `:553,555,556` in comment
block `:552-559` + mirror `guard_ai.gd:813,815,816,863`; `ABP_Climb` —
`game/tests/test_parkour_anim_speed.gd:13`; `ABPL_AntiStealth` —
`e2e_tier3_pairwise.gd:663`; `ABPL_Disguise` — comment `:660` + clip-name
assertion string `:680`. Zero-hit groups: 5 interface stubs, 6 `AnimSet_*`
stubs (CivMale, ThiefCotter×3, ThiefNisha×2), 4 layer templates, 6 Base
(`__CoreLyra, Zipwire, HitReact, Slide, FaceExpressions, CopyPose`), guard
melee layer, 9 thief layers, `ABPL_ThiefNisha_Zipwire`, 2 Dyn, 9 gear.

`animation_library.gd` coverage is hand-coded clip tables, not ABP graphs:
`CLUB/HA/LANTERN_CLIPS` (`:27-89`), `FP_CLIPS` (`:113-117`) + `FP_TOOL_CLIPS`
(`:121-190`), `TP_CRANK_CLIPS` (`:214-216`), `GEAR_CLIPS` (`:229-238`),
`TP_TAKEDOWN_CLIPS` (`:247-257`), `TP_KNOCKDOWN_CLIPS` (`:261-270`),
`TP_COMBAT_CLIPS` (`:271-280`), `PLAYED_MONTAGE_LENGTHS` (`:285-301`). ABP
node classes with 0 `game/src`+tests hits (sampled): `TwoBoneIK`,
`OrientationWarping`, `StrideWarping`, `ModifyBone`, `LinkedAnimLayer`,
`ApplyMeshSpaceAdditive`, `Inertialization`.

EQS cite **verified stale**: `unparsed86.md:22` cites
`animation_library.gd:559,568`; today `:559` ends the weapon comment and
`:560-569` is `setup()`+skeleton reads. Only EQS hits: `:643,652` comments in
`clip_for_state` header (`:638-653`); SEARCH hand-mapped `:662-667`.

**Closer:** extend `parse_ai_graphs` to emit per-node sequence/blend/slot/
transition detail, or record each ABP inventory-only with reason.

## T08-02 — BlendSpace vs `blendspace_evaluator.gd` — **REWRITE** (verified test-only)

Census re-counted from `class_assets.json`: AimOffset 1×15 + BlendSpace 8
(Crawl 18, HitReactAdd 5, Lean 3, Ladder 3, Pipe 3, Zipwire_Cast 17,
WalkJog 6, Dangle 27 = 82) + BlendSpace1D 5×3 (Slide_In/Loop/Out,
Zipwire_Travel/Travel_Start) = **112 samples / 14 assets ✓**. Non-1.0
`RateScale` exactly 5 ✓: `BS_Ladder` Move_Down/Up **1.5**, `BS_Pipe`
Move_Down/Up **1.5**, `BS_HitReactAdd_R` **0.5**; evaluator
(`blendspace_evaluator.gd:9-16,40-53`) matches dump `SampleValue`/`RateScale`
verbatim. Ladder/Pipe correctly blend on Y (`DimensionIndices[1]`, `:36-38,
327-330`).

**Test-only verified:** `game/src` grep `BlendspaceEvaluator|blendspace`
hits only `blendspace_evaluator.gd:1,3,7,23,84,140,318,362` — **0 production
consumers**. Consumers: `game/tests/test_ue_blendspace.gd:11,34-101`,
`game/tests/test_anim_native_recovery.gd:25,170-198` only. Header admits data
gap (`:6-8` anims_meta has NO BlendSpace rows — re-verified 0 `BS_*` keys;
`:22-24` REGEN-AT-MERGE closer).

Coverage: `evaluate_named` handles **8/14** (`:325-358`: Ladder, Pipe,
HitReactAdd, AimOffset, Slide_Loop, Zipwire_Travel, Crawl, Zipwire_WalkJog);
other 6 fall to counted-warning fallback (`:359-364`, empty weights, rate
1.0): `BS_Lean` (Lean −20..20), `BS_Slide_In`, `BS_Slide_Out` (FloorPitch
−45..45, distinct clips from Loop), `BS_Zipwire_Travel_Start` (−45/0/45 vs
Travel −15/0/90), `BS_Zipwire_Cast` (17), `BS_Zipwire_Dangle` (27).
`BLEND_PARAM_LIMITS` (`:294-309`) covers all 14 limits, evaluation does not.

Semantic flaws verified: (a) 2D `evaluate_2d:135-173` is inverse-square
`1/d2` over **all** samples (`:153-158`), used by HitReactAdd `:177-179`,
contradicting its own header bilinear claim (`:29-30`); dumps carry
`BlendSpaceData.Triangles`, `GridSamples`, `bInterpolateUsingGrid=True` —
unread. AimOffset exception uses regular-grid bilinear (`:201-232`, 15 names
`:235-256` match dump), still not UE triangle-barycentric. (b) BS_Crawl
"reduced to speed axis" (`:266-269`), impl single-dominant no Idle↔F/B
interpolation (`:343-355`); BS_Zipwire_WalkJog angle ignored (`:270-273,356-358`).
`TargetWeightInterpolationSpeedPerSec` smoothing unmodelled.

**Closer:** emit BS rows from `tools/parse_anim_meta.py` into
`anims_meta.json`, implement missing 6, replace inverse-distance with UE
grid/triangle interpolation, wire production consumer applying weights +
`rate_scale` to `speed_scale`.

## T08-03 — DAM sets (Interact/Ledge/Mantle/Synced/CharacterMapping) — **PORT-MISSING** (confirmed, 1 correction)

Producer: `/tmp/opencode/dump2/static_extract/class_assets.json`
(`schema=tat2.dump2.class_assets/1`, `missing=[]`); counts
`InteractMontageMappingAsset=4, OSELedgeAnimSet=4, OSEMantleAnimSet=7,
SyncedAnimationCharacterMontagesAsset=4, TATCharacterAnimationMappingAsset=4`,
all `consumer_hits={files:0}`. **[CORR]** `OSESyncedAnimationDataAsset=10`
also `files=0` (beyond Wave-1's Synced×4 scope). No
`tools/parse_class_assets.py`; grep `class_assets|parse_class` in
`Makefile,tools/*.py`=0. NEEDS-PRODUCER half-closed: producer done, pipeline
+ consumer missing.

Field truth (verified): LedgeGrab — `RequiredMode`
(`EOSELedgeAnimMovement::Ledge/MovingOnGround/Scrambling/WallClimb`) +
`Animations[{HeightOffset, HeightRange{min,max}, AutoEject,
RootTargetOffset, Montage}]` (`_Mount` offset 100, 125–200,
`AN_Climb_Ledge_ToMantle_Montage`; `_OnGround` 3 rows 20–220). Mantle —
`RequiredMode` (`Falling/Scrambling/Crouching/MovingOnGround/WallClimb`),
`RequiredSpeed` only Jog=`350.0`/Run=`550.0`, `Animations[{Height:50–300,
Montage:AN_Mantle_*CM_Montage}]` (+`AN_CrouchMantle_100`). Synced —
`CharacterMontageSets` counts Civilian=1, GuardBase=2, Hauntsable=2,
PlayerBase=9. CharacterMapping — `AnimationTagToMontage` **[CORR]** rows
Civilian=10, GuardBase=14, GuardHauntsable=14, PlayerBase=9 (Player: 6 Stagger
+ Parried + Thiefsign Hand/Decal; Guard adds `Guard.Idle/Search`,
`Guard.Attack.Ranged`, `Alert.*`, `InSmoke`).

Consumers: none read these assets (basename grep: only 7 comment lines, 0
executable refs). Substitutes: mantle bands `thief_character.gd:4137-4148`
(`<0.75→mantle_050 … ≥2.75→mantle_300`; crest→`climb_to_mantle`/crouch→`vault`
`:4152-4155`) + durations `MANTLE_MOVE_SEC_BY_BAND:273-285` — `RequiredMode/
RequiredSpeed` grep in `game/src`=0, gating collapsed. Ledge: comment-only
cites `:4164-4173` (`_ledgeSettings.ClimbHeight.max 250cm`, honest
STILL_UNVERIFIED hang-offset); `HeightRange/AutoEject/RootTargetOffset`
unused. Tag→montage: `clip_for_state` (`animation_library.gd:654-670`)
hand-maps 5 states; DAM `Guard.Idle/Search` shortened rows explicitly unused
(`:644-653`).

**Closer:** wire `extract_class_assets` → generated `anim_maps.json`; replace
hardcoded bands with `RequiredMode/RequiredSpeed+Height` resolver; implement
ledge `HeightRange/AutoEject/RootTargetOffset`; add `AnimationTagToMontage`
resolver.

## T08-04 — `DA_AnimSetMapping_*` ×6 + `DA_AnimSetTriggers_Player` — **PORT-MISSING** (verified)

Raw DA files sampled (`extracted/json/.../AnimSets/DA_AnimSetMapping_*.json`,
`Type:TATAnimSetMapping`, fields `DefaultAnimSet{ObjectName,ObjectPath}` +
`AnimSetsByTag[{Key.TagName,Value}]`):

| Mapping | Default | ByTag |
|---|---|---|
| CivMale | `AnimSet_CivMale_C` | `AnimSet.Disguise→AnimSet_CivMale_C` |
| GuardClub | `AnimSet_Guard_Club_C` | `Disguise→AnimSet_Guard_Club_C` |
| GuardClubLantern | `AnimSet_Guard_ClubLantern_C` | `Disguise→AnimSet_Guard_Club_C` (cross-set ✓) |
| GuardHauntsable | `AnimSet_Guard_Hauntsable_C` | `Disguise→AnimSet_Guard_Hauntsable_C` |
| ThiefCotter | `AnimSet_ThiefCotter_Unarmed_C` | `TwoHanded→ThiefCotter_2Hand`, `Downed→ThiefCotter_DBNO`, `Disguise→ThiefCotter_Unarmed` |
| ThiefNisha | `AnimSet_ThiefNisha_Unarmed_C` | `TwoHanded→ThiefNisha_Zipwire`, `Downed→ThiefCotter_DBNO`, `Disguise→ThiefNisha_Unarmed` |

Trigger verbatim: `AnimSetTriggers[0]={RequiredTag:'Condition.Negative.Downed',
AnimSetTag:'AnimSet.Downed', Priority:5}` (`TATAnimSetTagTriggerSet`).

Port: `animation_library.gd:563` `weapon = p_weapon if p_weapon in
["hauntstable","lantern"] else "club"`; approximation `:552-559`; mirror
`guard_ai.gd:812-819` + `_guard_weapon_set():821-831` (Wave-1 `:813-816` drift
only). Thief call sites all `lib.setup("club",…)` verbatim
(`thief_character.gd:1763,6129,6534,6740,6860`) — no TwoHanded/Downed/Disguise
AnimSet switching. Downed via `TP_KNOCKDOWN_CLIPS` (`animation_library.gd:
261-270`, bound `thief_character.gd:1764` `ensure_tp_knockdown_clip`), not the
trigger asset. Consumer grep `DA_AnimSetMapping|DA_AnimSetTriggers|
AnimSetsByTag|AnimSetTriggers` in `game/src`=**0**.

**Closer:** generated `anim_sets.json` (Default+ByTag+Triggers); `setup()`
resolves by character+tags, GuardClubLantern cross-row preserved as data.

## T08-05 — Synced takedown `DA_SyncedAnimationData_*` ×10 — **PORT-MISSING** (confirmed, 1 hedge refuted)

Raw dumps ×10 verified (`Gameplay/Combat/SyncedAbilities/SyncedAnimationData/`
+ `DirectionalTakedown/`). `AnimationTypeTag.TagName` verbatim:
`TakedownDirectional.{Behind,Front,Left,Right}`,
`TakedownOverhead.From{Behind,Front,Left,Right}`, `HelpUp`, `ShareTarget`.
`bEnabled` present ONLY as `false` in Directional Front/Left/Right (absent in
Behind, Overhead×4, HelpUp, ShareTarget; `class_assets.json` raw count=3 ✓).
`EventTimelineAction*` raw counts: Overhead×4 Apply=10/Rem=5 structural
(Apply×2, Remove×1 objects/file); Directional_Behind Apply=10/Rem=5;
Front/Left/Right Apply=5/Rem=0; **ShareTarget Apply=Rem=AnyETA=0 ✓**.
Durations (`Alignment.duration`): Overhead 0.3, Directional Front/Left/Right
0.2, Behind 0.1, HelpUp 0.1, ShareTarget 0.1; Overhead `MOVE_Flying` +
`IsPlayerInvulnerableForDuration` confirmed.

**[CORR]** HelpUp "no ApplyEffect" sub-claim refuted: structural
`EventTimelineActionApplyEffect` object exists (raw count 5 incl. `_1` refs);
end-actions `RaiseAlertnessLevelToAtLeast`+`TriggerVO`+
`TriggerVOByTag_C` verified. Owning task (SourceActivate vs timeline)
unresolved — treat presence as unresolved, not absent.

DAM pairing verified (`DAM_SyncedAnimation_PlayerBase`, 9 sets):
Directional.Behind → `AN_StealthTakedown_GuardEnforcer__Atk_Montage`/`__Vic_Montage`
(×2 each); Overhead.Front → `AN_TakedownOverhead_Front_Montage` /
`AN_Takedown_FallBackwards_Vic_Montage`; HelpUp → `AN_Interact_Instant_Montage`/
`AN_Crawl_ToStand_Montage`. `AN_BlackJack_StealthTakedown__...FromBehind_Montage`
count in DAM = **0** — port primary is NOT the DAM-paired Atk.

Port: `TP_TAKEDOWN_CLIPS` (`animation_library.gd:247-257`, primary line 249)
+ `ensure_tp_takedown_atk_clip:909-934`; guard victim rows `:38,58,81,106` +
`guard_ai.gd:1068`; thief `thief_character.gd:6129-6132`. No interpreter:
case-sensitive `grep SyncedAnimation|EventTimeline game/src`=0; insensitive
hits comments only (`guard_ai.gd:1061`, `hearing_data.gd:77`). No
alignment/constraint/duration-blend/invulnerability/directional selection;
HelpUp/ShareTarget unported.

**Closer:** generated synced payload incl. `bEnabled=false` as
shipped-disabled; resolve HelpUp ApplyEffect ownership; wire
Apply/RemoveEffect to GAS.

## T08-06 — Skeleton ×32 / skinned `.glb` — **KEEP** (bones verified, curve gap recorded)

Census (`extracted/census.json`): `Skeleton={total:32,dumped:29}`; missing 3 =
`SK_TarpA/B/C` (`/Game/ClothSimulation/*`). **[CORR]** Dumped-29 delta
resolved: 28 `SKEL_*.json` + 1 `SK_KnockoutBomb_Skeleton.json` = 29 files
(Wave-1 "not verified" closed). GLBs re-measured: `extracted/` **2065**,
`game/` **995** (0 outside `game/assets/ue/Anims/` ✓).

Proof (header parse, python struct+JSON chunk, glTF v2):
`AN_Mantle_100CM.glb` → `nodes=169 skins=1 joints=[167] animations=1
meshes=0 channels=501`; `AN_Mantle_050CM.glb` identical joints;
`AN_Default_Sleep_Montage.glb` → `nodes=440 skins=1 joints=[438]
animations=1 channels=1314`. Skin carries joints+bind poses.

Retarget reads GLB `Skeleton3D`, never Skeleton JSON:
`animation_library.gd:560` `setup()`, `:567-568` rests/parents,
`:583-587` `_read_local_rests`, `:590-595` `_read_parents`, packed `:1248-1252`,
GLTF fallback `:1254-1271` (`:1259-1263` doc, `:1270-1271` rests) — Wave-1
`:1254-1272` current ✓. Zero-overlap skip `:1143-1144`, warn+null `:1166-1168`.

Skeleton JSON curve content present but unread (grep
`loco_speed|cam_weight_|face_exp_|ReferenceSkeleton|BoneTree|BlendProfile|
AnimCurveMetaData` over `game/src`+`tools/parse_*.py` = **0**, exit 1):
`SKEL_Base.json` hits loco_speed 1, cam_weight_ 2, face_exp_ 2,
ReferenceSkeleton 1, BoneTree 1 (`BoneName` 146), BlendProfile 5,
AnimCurveMetaData 5. `tools/parse_collision.py:175`
`BODY_TYPES=(BodySetup,SkeletalBodySetup)` gated `:775` ✓. Exporter drift
confirmed `tools/tat-extract/Exporter.cs:660` MeshQueued `SK_`, `:691`
`new SkinnedAssetExporter(sk)` (vs unparsed86 621/636).

**KEEP** GLB-bones path. Remaining: `AnimCurveMetaData` curves/`BlendProfile`/
sockets have no consumer; gameplay relevance **not verified**.
**Closer:** curve-consumer proof in ABP dumps (`loco_speed` evaluation) or
STILL_UNVERIFIED record; implement curve eval only if proven live.

## T08-07 — `anim_notify.gd` vs montage notifies — **REWRITE** (confirmed with corrections)

Handled verified: `AnimNotifyState_CombatHitbox` (`anim_notify.gd:25`),
`AnimNotify_AkPlayerEvent` (`:28`), `AnimNotify_Footstep_Previewable_C`+
`AnimNotify_Footstep` (`:30-32`); `_Montage`→sequence fallback (`:67-68,125-126,
220-221`). Production verified: `guard_ai.gd:88` preload, `:938 new()`, `:943
ak_events_for`, `:945 arm`, `:1032 poll`; `thief_character.gd:23` preload,
`:7009 hit_time` only. **[CORR]** Dead seams: `arm_ak:206`/`poll_ak:241`/
`footstep_times_for:215`/`hit_span:105` have **zero external `game/src`
callers** — footstep/hit_span/arm_ak seams dead in production.

Recount (`anims_meta.json` clips[].notifies, n=3594):
`""` 1734, Footstep_Previewable_C 1313, AkPlayerEvent 205, CombatHitbox 95,
ForceControllerRotation 83, TransitionToLocomotion_C 45, CombatAnimationEnd 18,
`AnimNotifyState_CombatMontage` 17, `AnimNotifyState_WorldInteractCamera_C` 16,
GameplayEvent_C 14, CombatAnimationStart 12, CombatAutoAim 11,
`AnimNotify_ToolAnimationEvent_C` 11, **[CORR]** `AnimNotify_Footstep` 8,
MotionWarping(State) 5, PlayMontageNotify 3, `AnimNotifyState_ToolAnimationEvent_C` 3,
FOVBoost_C(State) 1. (Wave-1 omitted Footstep:8, State_ToolAnimationEvent_C:3.)
**[CORR]** Raw suffix extent refuted: distinct `AnimNotify_AkPlayerEvent_N`
suffixes `_0.._17` (18, e.g. `AN_Disguise_Equip_Montage.json:61,113`), not
`_0.._11`; normalisation verified `tools/parse_anim_meta.py:55-63`
(`_ref_class` splits at `'`, meta class clean 205, 0 suffixed) ✓.

Unhandled (no handler/no caller): `""`1734, ForceControllerRotation 83,
TransitionToLocomotion 45, CombatAnimationEnd 18, CombatMontage(State) 17,
WorldInteractCamera_C(State) 16, GameplayEvent_C 14, CombatAnimationStart 12,
CombatAutoAim 11, ToolAnimationEvent_C 11+3, MotionWarping(State) 5,
PlayMontageNotify 3, FOVBoost_C(State) 1. Handled-but-unconsumed:
Footstep_Previewable_C 1313 + Footstep 8 (no poller).

**Closer:** wire `footstep_times_for`/`arm_ak`/`poll_ak` to locomotion/Ak
dispatch or delete dead seams; add handlers/skips for 14 unhandled classes;
correct suffix range `_0.._17`.

## T08-08 — Ladder + steer-rate precedents — **REWRITE labels / steer KEEP** (verified)

Steer **honest**: `thief_character.gd:96-103` verbatim “STILL_UNVERIFIED RE
gap (needs dump; was the old port-decision label — downgraded 2026-12-11, not
an expansion/never-implemented feature)… the shipped 14.0 is retained pending
RE” + `GROUND_STEER_RATE=14.0` (`:103`). **[CORR nuance]** `18d7f9df` diff:
steer was already STILL_UNVERIFIED-primary; sweep removed the literal
`PORT_DECISION` token only. Commit verified: `docs(labels): PORT_DECISION
downgrade sweep mission_controller+thief (RE-6)`, msg “thief_character 15->0…
Verified: compile 687 broken 0”, 3 files. Compile claim = commit assertion —
**not verified** (no Godot run). `grep -c PORT_DECISION thief_character.gd`=0.

Ladder data **honest, wiring absent**: `49bc1a8e`
`docs/loop/cycle4_correctness/anim_proof_census.md:242` “**Disposition:
verified but unapplied** — port has no BlendSpace consumer (0/14 wired)…
Closer: AnimationTree/BS1D blend consumer…” (doc path absent at HEAD —
**not verified** current location; verified in 49bc snapshot). Rates quoted
`blendspace_evaluator.gd:9-13`, samples `:36-42`, `evaluate_ladder:124-126`.
Unwired verified: `grep -c BS_Ladder|evaluate_ladder|AN_Ladder
thief_character.gd`=0/0/0; no production callers; only
`test_ue_blendspace.gd:34-53,101`.

Montage table **verified mislabelled**: `animation_library.gd:317-320` stamps
Disguise/Pickpocket/Mantle/SmokeBomb stand-ins `PORT_DECISION:` directly under
honest prose `:303-312` admitting authored `*_Montage` rows exist (“rig-fidelity
gap… NOT an absence of authored rows”, “binds stay STILL_UNVERIFIED until a
montage-slot consumer lands (GAP-animation_library-2)”). **[CORR]** Prose-cited
meta lines (`:3436/:18403/:19302/:20116`) stale vs regenerated file; rows exist
at `anims_meta.json:4107` Disguise, `:19820/19878/19953/20037/20139/20278`
Mantle×6, `:20771` Pickpocket, `:21656` SmokeBomb — existence direction correct.

**Honesty judgement:** steer+ladder honest; montage table dishonest under
owner rule (shipped behaviour labelled expansion-only), missed by `18d7f9df`
(thief+mission_controller scope only).
**Closer:** relabel `:317-320` → STILL_UNVERIFIED (GAP-animation_library-2);
native accel dump for steer; AnimationTree/BS1D consumer for ladder.

## T08-09 — `InteractMontageMappingAsset` ×4 — **PORT-MISSING** (verified accurate)

Sources agree verbatim: `class_assets.json`
`classes.InteractMontageMappingAsset[0..3]` ≡ repo
`extracted/json/Art/Animation/AnimationDataAssetMaps/Interact/DAM_Interact_*.json`.
Fields on all 4: `_instantInteractMontages[{Key.TagName,Value}]`,
`_fallbackInstantInteractMontage`, `_holdInteractMontages[{Key.TagName,
Value{AssetPathName,SubPathString}}]`.

| Asset | Instant (fallback) | Hold |
|---|---|---|
| `DAM_Interact_PlayerBase` | `InteractAnimation.Instant.TakeItem→AN_Interact_Grab_Montage` (fallback=same) | `Hold.Lockpick→AN_Interact_Loop_Montage`; `Hold.BreakDownDoor→AN_Kick_Front_L_Montage` (`/Base/Anim/Attack/unused/...`); `Instant.TakeItem→Grab` (duplicate key in hold map); `Hold.Revive→Loop` |
| `DAM_Interact_CivilianBase` | `Instant.TakeItem→AN_CivMale_Interaction_Instant_Montage` (fallback=same) | `Hold.Revive→AN_CivMale_Revive_Montage`; `Hold.UseKey→AN_Interact_Loop_Montage` (Base clip on Civ asset) |
| `DAM_Interact_GuardBase` | `InteractAnimation.Instance.TriggerAlarm→AN_GuardEnforcer_Club_Alarm_Trigger_Montage` (no fallback) | `Hold.Revive→AN_GuardEnforcer_Club_Investigate_Low_Montage`; `Hold.BreakDownDoor→...BreakDownDoor_Montage`; `Hold.UseKey→AN_Interact_Loop_Montage` (Base) |
| `DAM_Interact_GuardHauntsable` | `Instance.TriggerAlarm→AN_Hauntstable_Alarm_Trigger_Montage` [sic] (no fallback) | `Hold.Revive→AN_Hauntstable_Investigate_Low_Montage`; `Hold.BreakDownDoor`; `Hold.UseKey→AN_Hauntstable_Interact_Loop_Montage` **[CORR]** (not Base loop as Wave-1 generalised) |

Divergences verified: `Instance.` (Guards) vs `Instant.` (Player/Civ)
spelling split verbatim; Guard `Hold.Revive→Investigate_Low` mismatch ×2;
Player `/Attack/unused/` path; Player duplicate `Instant.TakeItem` across
maps; fallback only Player+Civilian (absent Guards, both sources ✓).

Consumer: **none**. `thief_character.gd` grep `InteractAnimation|AN_Interact|
TakeItem`=0 (exit 1); full `game/src` sole hit `loot_item.gd:336` UI string
`PromptTakeItemSingle`/`"Take {Item}"` (not a consumer) **[CORR detail]**;
basenames in `game/`=0 files ×4; `consumer_hits InteractMontageMappingAsset=
{files:0}` ✓. Interact today procedural (`_fp_play_action("smoke_throw"/
"fairy_deploy")`, `thief_character.gd:5184,5907`).

**Closer:** generated interact payload preserving spelling + split + duplicate
key + `unused/` path verbatim; resolver by character class at interact start.

## T08-10 — Montage referencer ledger — **PORT-MISSING ×40, DELETE=0 proven** (confirmed)

Independent recount (`grep -rl <basename> game/src game/tests`, 41 probed
incl. nonexistent `_Back` probe): Interact×4=0,0,0,0 · Ledge×4=0×4 ·
Mantle×7=0×7 · DAM_Synced×4=0×4 · CharMap×4=0,**2**,**2**,0 · AnimSetMap×6=0×6 ·
Triggers×1=0 · SyncedData×10=0×10. **38 strict-zero + 2 comment-only = 40
no-code-consumer.**

Comment-only proof (current lines, all `##`): `animation_library.gd:553`
`...DAM_CharacterAnimationMapping_GuardHauntsable);`, `:555`
`...DAM_CharacterAnimationMapping_GuardBase). Retained`;
`guard_ai.gd:813,815,862` same pattern. No executable reference.

Shipped presence: `extracted/json/.../AnimationDataAssetMaps/{Interact,Ledge,
Mantle,SyncedAnimation,CharacterAnimations,AnimSets}/` +
`.../SyncedAnimationData/` = **40/40 basenames present** (1 exact-stem file
each). Producer `class_assets.json` `missing=[]`, counts sum 40, all 8
`consumer_hits={files:0}`; `grep DAM_|DA_AnimSetMapping|DA_SyncedAnimationData
tools/parse_*.py tools/re/offline_dump/dump2/*.py`=**0 hits** ✓.

**DELETE judgement:** rule 4 (a) zero consumers ✓ **AND** (b)
shipped-absence/editor-only ✗ — (b) fails by construction (all shipped,
census-dumped, `missing=0`, JSON on disk) ⇒ PORT-MISSING, not dead.
**DELETE candidates = 0 proven.** Deletable-after-consumer (duplicate
transcriptions only): mantle hand bands `thief_character.gd:4138-4155`
(+`MANTLE_MOVE_SEC_BY_BAND:273` **[CORR −1 drift]**) and `TP_TAKEDOWN_CLIPS`
`animation_library.gd:247-257` — each only after generated consumer proven
fail-pre/pass-post.

**Closer (single lane):** wire `extract_class_assets` → generated
`anim_maps.json` (all 40 verbatim) + resolvers per §03–§05,§09; re-run ledger
expecting ≥1 code hit/basename; swift-delete only the 2 named transcriptions.

---

## W2 landed (branch `cycle5-w2-t08`, producer + consumer API; T01 handoff)

Producer wired: `tools/parse_class_assets.py` (inlines the dump2
`extract_class_assets.py` TARGETS/scan; reads `extracted/json` DIRECTLY,
no `/tmp` intermediate; fail-closed EXPECTED_COUNTS pinned to the dump2
census) → `game/data/generated/anim_maps.json`
(`tat2.anim_maps/1`). Added to `Makefile` NORMALIZERS (after
`parse_gas`) + `tools/generated_schemas.json` (required+allowed).
Regenerated by the producer only (`python3 tools/parse_class_assets.py`);
emitted counts match the extracted census exactly (135 packages:
Interact 4, Ledge 4, Mantle 7, Synced 4, SyncedData 10, CharMap 4
[10/14/14/9 rows], AnimSetMapping 6, Triggers 1, BlendSpace 8+5+1 =
14 assets / 112 samples) with zero `<deep>` sentinels (raw scan, unlike
the bounded `/tmp` snapshot whose Synced montages truncated).
Sections: `interact`, `mantle`, `ledge`, `character_bindings`,
`anim_sets`, `anim_set_triggers`, `synced`, `synced_data`,
`blendspaces` (+`blendspace_kind`), `counts`, `validation`.
`generated/` is gitignored (private extract) — the JSON is regenerated
by `make normalize`, never committed; tracked change = producer +
Makefile + schema registry.

Consumer API (`game/src/core/animation_library.gd`, all with `## Steam:`
proof comments, lazy `load_anim_maps()` soft-fail like `load_meta`):
`mantle_montage(mode, speed_cm_s, height_cm)` — RequiredMode filter +
RequiredSpeed tier (Walk none / Jog 350 / Run 550; exact match wins,
else greatest authored speed ≤ query, else no-speed set) + greatest
authored Height ≤ query (else smallest); `ledge_animation(mode,
height_cm)` — authored HeightRange/AutoEject/HeightOffset verbatim;
`interact_instant_montage`/`interact_hold_montage` (Instance./Instant.
split preserved as data, fallback Player/Civ only);
`character_montage`; `anim_set_for` (GuardClubLantern→Club cross-row
preserved); `anim_set_trigger` (Downed P5); `synced_sets`;
`synced_data_for_tag` (bEnabled only where authored — Directional
Front/Left/Right `false`).

**HANDOFF (T01 owns `thief_character.gd` — NOT edited here):** in
`try_auto_mantle` replace the mode-blind ladder
(`thief_character.gd:4137-4155`) + crest/crouch overrides with:
`GuardAnimationLibrary.mantle_montage(mode, speed_cm_s, ledge_h*100.0)`
where mode derives from state (Falling when airborne-falling,
Scrambling at crest `_climb_crest_grace>0`, Crouching when crouched,
WallClimb in wall-climb, else MovingOnGround) and speed is the current
planar speed ×100 (cm/s). Map returned `montage` (e.g.
`AN_Mantle_200CM_Montage`) → existing FP role by stripping
`AN_…CM_Montage` → `mantle_200` etc. (CrouchMantle_100 → `vault`;
crest keeps `climb_to_mantle`). STILL_UNVERIFIED (closer: native dump):
the RequiredSpeed boundary rule (authored tiers are Jog 350/Run 550
with no Walk speed; ≤-tier-fill is the resolver convention) and the
Height band ≤ rule (rows are discrete 50-step bands). Ledge grab
(`_try_ledge_grab`) can consume `ledge_animation` HeightRange/AutoEject
instead of the 250 cm comment band once T01 lands the mantle gate.

Blendspace fix (T08-02 in scope): `BlendspaceEvaluator.evaluate_2d`
inverse-distance 1/d2 over ALL samples DELETED; replaced with
triangle-barycentric interpolation over the authored
`BlendSpaceData.Triangles` (new optional `triangles` param; empty →
diamond hull fan). `evaluate_hit_react` passes the authored BS_HitReactAdd
triangles (1,4,2)(1,0,4)(4,3,2)(0,3,4) over R0/B1/L2/F3/Neutral4.
Exterior points clamp to the nearest edge (UE perimeter). AimOffset
regular-grid bilinear KEPT (documented divergence from UE triangle
path). Remaining T08-02 gaps (exact closers): 6/14 assets still on
counted-warning fallback in `evaluate_named` (BS_Lean, BS_Slide_In/Out,
BS_Zipwire_Travel_Start, BS_Zipwire_Cast, BS_Zipwire_Dangle — data now
in `anim_maps.json:blendspaces`, evaluator tables still hand-quoted);
BS_Crawl/Zipwire_WalkJog axis reductions; `TargetWeightInterpolation...`
smoothing. Counts/probe numbers: see commit body (fresh probe
fail-pre/pass-post quoted there; tests/gates untrusted).
