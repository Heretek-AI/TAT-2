# REAP-MOTION — RE dossier (cycle 6, 2026-12-12)

Scope (evidence only, no game code edited): `game/src/player/**`,
`game/src/core/anim/**`, `game/src/core/animation_library.gd`,
`game/src/core/gas/**` survey; deliverable is this dossier.

- Worktree/branch/HEAD: `TAT-2-w2-reap-motion` (sibling worktree),
  `cycle6-reap-motion`, HEAD `98523f91eb41fd4cd616f5a8e9902b7fc5831dea`
  (command `git rev-parse HEAD`).
- Mandatory rules read: `docs/loop/cycle6/REAP_PLAN.md:1-65`.
- Audit rows read: `docs/PLUGIN_AUDIT.md` — summary table :59
  (Locomotion), :60 (Warping), :68 (Contextual), :76 (GAS), :83 (Hair),
  :90 (MotionWarping); bodies :143-147, :150-153, :196-199, :258-263,
  :315-319, :359-364.
- **Evidence location caveat (verbatim):** `extracted/` is gitignored
  (`.gitignore`: `# Extracted game content - PRIVATE, never commit` +
  `extracted/`), so it does **not** exist in this worktree
  (`ls extracted` → `No such file or directory`). All `extracted/json/**`
  citations below were read in the main checkout at the same repo-relative
  paths; `TAT.hpp` is at `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
  (14,341 lines, `wc -l`). Total extracted JSONs scanned: **12,557**
  (`E.rglob("*.json")` count).

Every claim below cites `file:line`, a count, or a verbatim snippet.
Unknowns are marked `UNKNOWN` / `STILL_UNVERIFIED`. No semantics invented.

---

## (a) MotionWarping — component, AnimBP warp targets, r2wave

### (a1) `UMotionWarpingComponent` in TAT.hpp — the `:4696` anchor, corrected owner

`tools/ue4ss/output/CXXHeaderDump/TAT.hpp:4696` (verbatim):

```cpp
class UMotionWarpingComponent* _motionWarpingComponent; // 0x10A8 (size: 0x8)
```

Owner class is **`ATATCharacterAIBase`** (nearest preceding class decl
`TAT.hpp:4661` — `class ATATCharacterAIBase : public ATATCharacterBase`),
**not** the thief/player class. It sits beside
`UTATLivingWorldAgentComponent* _tatLivingWorldAgentComponent // 0x0FE0`
(:4690), `UTATAnimSetMapping* _animSetMapping // 0x0D60` and
`_interactMontageAsset` / `_staggerRootMotionMultiplier`
(`TAT.hpp:4758-4759` region — that second block at :4758 belongs to the
next class in the dump; do not merge the two). Accessor:
`void GetMotionWarpingComponent();` at `TAT.hpp:4729`. Neighbour fields
quoted from :4694-4696: `_idleMontages` / `_searchMontages` maps
(`0x1000`/`0x1050`), then `_motionWarpingComponent` (`0x10A8`).

TAT.hpp grep counts (whole file, `grep -c`): `MotionWarp` = **2** (the
field :4696 + accessor :4729), `WarpTarget` = **1** (`:12983`, see (b)),
`RootMotion` = **3** (`_staggerRootMotionMultiplier` :4759;
`UAbilityTask_ApplyRootMotionMoveToForceDisableCollision` :7491 +
`ApplyRootMotionMoveToForceDisableCollision(...)` signature :7495).

### (a2) MotionWarping plugin dump — full shape (CXXHeaderDump/MotionWarping.hpp, 185 lines)

`tools/ue4ss/output/CXXHeaderDump/MotionWarping.hpp`:

- `FMotionWarpingTarget` :25-36 — `FName Name; FVector Location; FRotator
  Rotation; TWeakObjectPtr<USceneComponent> Component; FName BoneName;
  bool bFollowComponent; FVector LocationOffset; FRotator
  RotationOffset;` (size 0x80).
- `UMotionWarpingComponent` :131-151 — `bool
  bSearchForWindowsInAnimsWithinMontages //0x00A8;
  FMotionWarpingComponentOnPreUpdate OnPreUpdate //0x00B0;
  UMotionWarpingBaseAdapter* OwnerAdapter //0x00C0;
  TArray<URootMotionModifier*> Modifiers //0x00C8;
  TArray<FMotionWarpingTarget> WarpTargets //0x00D8;` plus methods
  `AddOrUpdateWarpTarget{,FromTransform,FromComponent,FromLocation,
  FromLocationAndRotation}`, `RemoveWarpTarget(s)`, `RemoveAllWarpTargets`,
  `DisableAllRootMotionModifiers`, `MotionWarpingPreUpdate`.
- `UAnimNotifyState_MotionWarping` :82-96 — field `URootMotionModifier*
  RootMotionModifier //0x0030`; virtuals `OnWarpBegin/Update/End`,
  `OnRootMotionModifier{Activate,Deactivate,Update}`,
  `AddRootMotionModifier(comp, animation, StartTime, endTime)`.
- `URootMotionModifier_SkewWarp` :166-172 — **only** modifier field
  authored in any shipped montage (see (a3)); its `Add...` signature
  takes `(InWarpTargetName, InWarpPointAnimProvider,
  InWarpPointAnimTransform, InWarpPointAnimBoneName, bInWarpTranslation,
  bInIgnoreZAxis, bInWarpRotation, InRotationType, InRotationMethod,
  InWarpRotationTimeMultiplier, InWarpMaxRotationRate)`.
- `URootMotionModifier_Warp` :174-185 — `WarpTargetName //0x0158` …
  `bWarpTranslation //0x01D8, bIgnoreZAxis //0x01D9,
  AddTranslationEasingFunc //0x01DA, bWarpRotation //0x01E8,
  RotationType/Method, WarpRotationTimeMultiplier,
  WarpMaxRotationRate` (size 0x2D0).
- Enums (`MotionWarping_enums.hpp:1-35`):
  `EWarpPointAnimProvider {None=0, Static=1, Bone=2}`,
  `EMotionWarpRotationType {Default, Facing}`,
  `EMotionWarpRotationMethod {Slerp, SlerpWithClampedRate, ConstantRate}`,
  `ERootMotionModifierState {Waiting, Active, MarkedForRemoval, Disabled}`.

**Correction to PLUGIN_AUDIT :362** ("the only warp hit is an unrelated
texture"): the port has **zero** MotionWarping code, but the shipped game
has real authored warp notifies (next section). The audit's
"proven on thief character" wording is also imprecise: the TAT.hpp field
lives on `ATATCharacterAIBase` (:4661/:4696); the player BP carries its
own component instance (next section).

### (a3) Warp targets in extracted JSON — 5 montages, 3 target names

Whole-tree scan (`extracted/json`, 12,557 files):

- `"WarpTargetName"` occurrences: **5 files, 5 total** —
  `Root` ×2, `StartPoint` ×2, `LedgeTarget` ×1 (verbatim below).
- `AnimNotifyState_MotionWarping` occurrences: **40 in the same 5 files**
  (8 per file = class-field refs + object decls; exactly **1 notify
  instance per montage**).
- `MotionWarping` (substring): 25 files / 187 occ (character BPs, below).
- `AddWarpTarget`/`RemoveWarpTarget`/`GetWarpTarget`/`SetWarpTarget`:
  **0** in `BP_Player_Base.json` and `BP_NPC_Base.json` — no Blueprint
  call-site dump evidence for who registers `Root`/`StartPoint`/
  `LedgeTarget`; that registration path is `UNKNOWN` from JSON alone.

| Montage (extracted/json path) | WarpTargetName | Notify class | Modifier props (verbatim) |
|---|---|---|---|
| `Art/Animation/CivMale/Anim/Locomotion/AN_CivMale_Idle_03_Montage.json` | `Root` | `AnimNotifyState_MotionWarping_0` | `{"WarpTargetName": "Root"}` on `RootMotionModifier_SkewWarp` element |
| `Art/Animation/CivMale/Anim/Locomotion/AN_CivMale_Idle_04_Montage.json` | `Root` | same | same |
| `Art/Animation/GuardEnforcer/Anim/Hauntstable/Interact/AN_Hauntstable_Alarm_Trigger_Montage.json` | `StartPoint` | same | `{"WarpTargetName": "StartPoint"}` |
| `Art/Animation/GuardEnforcer/Anim/Club/Interact/AN_GuardEnforcer_Club_Alarm_Trigger_Montage.json` | `StartPoint` | same | `{"WarpTargetName": "StartPoint"}` |
| `Art/Animation/Base/Anim/Traversal/AN_Climb_Ledge_Idle_Montage.json` | `LedgeTarget` | same | `{"WarpTargetName": "LedgeTarget", "WarpPointAnimProvider": "EWarpPointAnimProvider::Static", "WarpPointAnimTransform": {"Translation": {"X": 0.0, "Y": -40.0, "Z": 185.0}}, "bIgnoreZAxis": false, "AddTranslationEasingFunc": "EAlphaBlendOption::CubicInOut", "bWarpRotation": false}` |

Structure per file (parsed): montage element → `AnimNotifyState_MotionWarping`
element whose `Properties.RootMotionModifier` refs
`RootMotionModifier_SkewWarp'...AnimNotifyState_MotionWarping_0.RootMotionModifier_SkewWarp'`
→ that modifier element carries the `WarpTargetName` (+ provider/transform
only for `LedgeTarget`). The other four author **only** `WarpTargetName`
(no transform/rotation/easing fields — defaults apply; values UNKNOWN).

Character BP component presence: `MotionWarping` substring —
`Character/Player/BP_Player_Base.json` **11** (component prop
`MotionWarping` of class `MotionWarpingComponent`, `/Script/MotionWarping`;
instance `MotionWarping_GEN_VARIABLE`); `Character/NPCs/BP_NPC_Base.json`
**5** (`MotionWarpingComponent'Default__BP_NPC_Base_C:MotionWarping'`,
path `/Game/Character/NPCs/BP_NPC_Base.52`); `BP_CivilianBase.json` **7**
(same template path). Whole-tree: 25 files / 187 occ.

### (a4) r2wave MotionWarping shard evidence — thin

`grep -r "MotionWarp" docs/loop/cycle5/r2wave/` = **1 hit**:
`agent_071.md:29` — function `0x144f8bcc0` (2911 B), actor-ctor creating
named default subobjects; lea-scan strings include `MotionWarping`
(alongside `AbilitySystemComponent`, `BaseAttributeSet`, `CameraParentXfm`,
`MotionWarping`, `TATLootInventoryComponent`, `TATAttributeSet`, …)
— *"actor ctor creating named default subobjects (repeated create
pattern; owning class unproven from head) | string: high / symbol: low"*.
`WarpTarget` in r2wave: **0 hits**. `ContextualAnim` in r2wave: 11 hits
(all `agent_070`, see (b)). Conclusion: r2wave proves only that *some*
actor ctor instantiates a `MotionWarping`-named subobject; warp-target
registration semantics are **not** in r2wave.

### (a5) AnimBP warp nodes (AnimationWarping, not MotionWarping) — where counts actually live

36 `ABP*.json` files under `extracted/json` (`find -iname "ABP*.json"`):
- `WarpTarget` = **0 files / 0 occ** in any `ABP*.json`.
- `MotionWarping` = **0 / 0** in any `ABP*.json`.
- The **4 layer templates** below carry the entire warp-node population.

---

## (b) ContextualAnimation — TAT task, scene-asset shape, extracted census

### (b1) TAT.hpp anchors

- `struct FTATStateTreeTask_PlayContextualAnim : public FStateTreeTaskCommonBase
  { }; // Size: 0x28` — `TAT.hpp:3686-3689`. **Empty struct in the dump**
  (fields live on the InstanceData, next bullet). No other player struct.
- `class UTATStateTreeTask_PlayContextualAnim_InstanceData : public UObject`
  — `TAT.hpp:12967-12990`, fields verbatim (offsets):
  `AActor* PrimaryActor //0x0028; AActor* SecondaryActor //0x0030;
  FName SecondaryRole //0x0038; AActor* TertiaryActor //0x0040;
  FName TertiaryRole //0x0048; UContextualAnimSceneAsset* SceneAsset
  //0x0050; FName SectionName //0x0058;
  ETATPlayContextualAnimExecutionMethod ExecutionMethod //0x0060;
  bool bWaitForNotifyEventToEnd //0x0061; FName NotifyEventNameToEnd
  //0x0064; int32 LoopsToRun //0x006C; bool bLoopForever //0x0070;
  float DelayBetweenLoops //0x0074; float RandomDeviationBetweenLoops
  //0x0078; TArray<FContextualAnimWarpTarget> WarpTargets //0x0080;
  bool bShouldExitOutOfContextualAnimOnCleanUp //0x0090` (size 0xA8);
  methods `OnNotifyBeginReceived(...)`, `OnLeftScene(UContextualAnimSceneActorComponent*)`.
- Enum (`TAT_enums.hpp:692-697`): `ETATPlayContextualAnimExecutionMethod
  { StartInteraction=0, JoinInteraction=1, TransitionAllActors=2,
  TransitionSingleActor=3 }`.
- `TAT.hpp` `Contextual` grep: 14 lines total — the task above, plus the
  **unrelated** AI-contextual-location system (`FTATAIContextualLocationSet`
  :258, `ATATAIContextualLocation` :4377, subsystem :8038,
  EQS generator :9584) and ability extra-contextual-input (:10251-10256).
  Those are navigation/search locations, **not** ContextualAnimation.

### (b2) Plugin dump shape (`ContextualAnimation.hpp`, 414 lines)

- `UContextualAnimSceneAsset : UDataAsset` :317-340 — fields:
  `UContextualAnimRolesAsset* RolesAsset //0x0030; FName PrimaryRole
  //0x0038; TArray<FContextualAnimSceneSection> Sections //0x0040;
  float Radius //0x0050; EContextualAnimCollisionBehavior
  CollisionBehavior //0x0054; TArray<...IgnoreChannelsParam>
  CollisionChannelsToIgnoreParams //0x0058; TArray<...AttachmentParams>
  AttachmentParams //0x0068; FContextualAnimIKTargetParams IKTargetParams
  //0x0078; bool bIgnoreClientMovementErrorChecksAndCorrection //0x0090;
  bool bPrecomputeAlignmentTracks //0x0091; int32 SampleRate //0x0094`
  (size 0x98); methods incl. `Query(...)`, `BP_GetStartAndEndTimeForWarpSection`,
  `BP_GetAlignmentTransformForRoleRelativeToWarpPoint`,
  `BP_FindAnimSetIndexByAnimation`, `BP_FindAnimationForRole`.
- `FContextualAnimSceneSection` :173-180 — `FName Name;
  TArray<FContextualAnimSet> AnimSets;
  TArray<FContextualAnimWarpPointDefinition> WarpPointDefinitions;
  bool bSyncAnimations`.
- `FContextualAnimSet` :182-188 — `TArray<FContextualAnimTrack> Tracks;
  TMap<FName,FTransform> WarpPoints; float RandomWeight`.
- `FContextualAnimTrack` :198-214 — `UAnimSequenceBase* Animation;
  float AnimMaxStartTime; EMovementMode MovementMode; uint8
  CustomMovementMode; bool bOptional; AlignmentData; IKTargetData;
  TArray<SelectionCriterion*> SelectionCriteria; FTransform MeshToScene;
  FName Role; int32 SectionIdx/AnimSetIdx/AnimTrackIdx` (size 0xF0).
- `FContextualAnimWarpPointDefinition` :231-238 — `FName WarpTargetName;
  EContextualAnimWarpPointDefinitionMode Mode; FName SocketName;
  FContextualAnimWarpPointCustomParams params` where params =
  `{FName Origin; bool bAlongClosestDistance; FName OtherRole; float
  Weight}` (:223-229). Mode enum (`ContextualAnimation_enums.hpp`):
  `{PrimaryActor=0, Socket=1, Custom=2}`.
- `FContextualAnimWarpTarget` :240-248 — `{FName Role; FName TargetName;
  FVector TargetLocation; FQuat TargetRotation}` (size 0x50) — this is
  the type of the TAT task's `WarpTargets` array (`TAT.hpp:12983`),
  i.e. **role → (target name, location, rotation quat)**; note
  `TargetRotation` is a quat here vs `FRotator` in `FMotionWarpingTarget`.
- `UContextualAnimSceneActorComponent` :275-315 — `SceneAsset //0x0520`,
  delegates `OnJoinedScene/OnLeftScene/OnPlayMontageNotifyBegin`,
  `StartContextualAnimScene` / `ServerStartContextualAnimScene` /
  `ServerEarlyOutContextualAnimScene` / `EarlyOutContextualAnimScene` /
  `TransitionContextualAnimScene{,ToSpecificSet}` / `TransitionSingleActor`
  / `LateJoinContextualAnimScene` / `GetIKTargetByGoalName` …
- `UContextualAnimUtilities` :379-413 — `BP_CreateContextualAnimSceneBindings`,
  `BP_CreateContextualAnimSceneBindingsForTwoActors`,
  `BP_SceneBindings_AddOrUpdateWarpTargetsForBindings`,
  `BP_SceneBindings_CalculateWarpPoints`, `BP_SceneBindingContext_MakeFromActor{,WithExternalTransform}`, …

### (b3) Extracted census — **zero authored scene assets in the dump**

Whole-tree (12,557 JSONs):

- `ContextualAnimSceneAsset`: **0 files**. `WarpPointDefinitions`: **0**.
  `WarpPoints` (as key): **0**. `DA_Contextual*` filename: **0**.
  `/Script/ContextualAnimation`: **1 file** (below).
- `ContextualAnim`: **2 files / 12 occ** —
  `Character/NPCs/BP_NPC_Base.json` (11) and
  `Art/Animation/Base/Skin/SKEL_Base.json` (1).
  - `BP_NPC_Base.json`: component var `ContextualAnimSceneActor`
    (class `ContextualAnimSceneActorComponent`, `/Script/ContextualAnimation`);
    instance `ContextualAnimSceneActor_GEN_VARIABLE` with **only**
    `BodyInstance.CollisionResponses` authored (Visibility/Camera →
    `ECR_Ignore`); **no `SceneAsset` value assigned in the dump**.
    Same file also binds `_motionWarpingComponent` → `MotionWarping`
    (`BP_NPC_Base.52`). No `EnterScene`/`ExitScene` strings.
  - `SKEL_Base.json`: skeleton slot group verbatim —
    `{"GroupName": "ContextualAnimGroup", "SlotNames": ["FullBody"]}`
    alongside `DefaultSlot`/`UpperBody`/`UpperBodyOnlyWhenMoving`.
    **This is the only authored ContextualAnimation data point in
    extracted/**: a `FullBody` slot group named `ContextualAnimGroup`.
- `PlayContextualAnim`: **0 files** in extracted (no StateTree JSON in
  `AI/StateTrees/**` — 64 files — references the task; the 3
  "Contextual" hits there are `STT_TryClaimContextualLocation` /
  `STT_SetContextualLocationInUse` navigation tasks, unrelated).
  Therefore: **which scene assets the shipped game actually plays,
  their sections/warp points/roles, is `UNKNOWN` from extracted JSON.**
  The task's existence + InstanceData shape is proven (TAT.hpp);
  every concrete `UContextualAnimSceneAsset` instance is
  `STILL_UNVERIFIED` (needs `.uasset` dump beyond this JSON export).

### (b4) r2wave ContextualAnimation — registration/binder stubs only

`agent_070.md` (slice `0x144e9a…–0x144eb…` ContextualAnimation block):
`/Script/ContextualAnimation` lea census **×12** (`agent_070.md:10`);
`UAnimNotifyState_IKWindow` UClass stub `0x144e9ab20` (174 B, :42);
`UContextualAnimSceneActorComponent::OnMontageBlendingOut` /
`::OnPlayMontageNotifyBegin` delegate binder `0x144ea8e60` (:43);
`ServerEarlyOutContextualAnimScene_Validate` RPC thunk `0x144ebf5a0`
(:44); `UTATStateTreeTask_PlayContextualAnim_InstanceData` 167 B stub
`0x144f1b190` (:60, module `/Script/TAT`); `EContextualAnimCollisionBehavior`
55 B getter family note (:71). Agent's own honesty note (:91):
*"the tabled addresses are registration/binder stubs — no row claims to
be the TAT.hpp type's own method body"*. So r2wave proves the plugin is
**linked and bound**, not the scene-play semantics.

---

## (c) AnimationWarping / LocomotionLibrary / HairStrands hunts

### (c1) AnimationWarpingRuntime nodes — proven, 4 templates × (4 Stride + 4 Orientation)

Whole-tree node-class census (`AnimGraphNode_<Name>` substring):

| Node (AnimationWarpingRuntime.hpp line) | Files | Occ total | Per-file |
|---|---|---|---|
| `AnimGraphNode_StrideWarping` (`FAnimNode_StrideWarping` :103) | **4** | 128 | 32 |
| `AnimGraphNode_OrientationWarping` (`FAnimNode_OrientationWarping` :26) | **4** | 96 | 24 |
| `AnimGraphNode_SlopeWarping` (:61) | 0 | 0 | — |
| `AnimGraphNode_FootPlacement` (:6) | 0 | 0 | — |
| `AnimGraphNode_Steering` (:87) | 0 | 0 | — |
| `AnimGraphNode_OffsetRootBone` (:20) | 0 | 0 | — |
| `AnimGraphNode_OverrideRootMotion` (:55) | 0 | 0 | — |
| `AnimationWarpingLibrary` (`UAnimationWarpingLibrary` :230) | 0 | 0 | — |
| `RootMotionDelta` (substring) | 13 | 29 | 5 in each template (field-name refs) + 1 in each AnimSet |

The 4 files (identical warp-node population):
`Art/Animation/Base/ABP/Layers/ABP_LayersTemplate_{Player,Civilian,Guard,DBNO}.json`.
Each contains **4 distinct stride nodes** (`AnimGraphNode_StrideWarping{,_1,_2,_3}`)
and **4 orientation nodes** (`AnimGraphNode_OrientationWarping{,_1,_2,_3}`),
plus scalar `StrideWarpingBlendInDurationScaled = 0.2` (verbatim, all 4 files).

**Stride node authored values** (identical across all 4 stride nodes and
all 4 templates — verified: `distinctStride=1` per file after stripping
`ComponentPose.LinkID`):
`Mode: EWarpingEvaluationMode::Graph; StrideDirection {1,0,0};
StrideScale 1.0; LocomotionSpeed 0.0; MinRootMotionSpeedThreshold 10.0;
PelvisBone pelvis; IKFootRootBone ik_foot_root; FootDefinitions
[{ik_foot_r/foot_r/thigh_r},{ik_foot_l/foot_l/thigh_l}];
StrideScaleModifier {bClampResult:true, bInterpResult:true, ClampMin 0.0,
ClampMax 1.5, InterpSpeedIncreasing 10.0, InterpSpeedDecreasing 10.0};
FloorNormalDirection WorldSpaceVector {0,0,1}; GravityDirection
{0,0,-1}; PelvisIKFootSolver {Stiffness 1.0, Dampening 1.0,
PelvisAdjustmentInterpAlpha 0.5, PelvisAdjustmentMaxDistance 10.0,
PelvisAdjustmentErrorTolerance 0.01, PelvisAdjustmentMaxIter 3};
bOrientStrideDirectionUsingFloorNormal true;
bCompensateIKUsingFKThighRotation true; bClampIKUsingFKLimits true;
bDisableIfMissingRootMotion true; Alpha 1.0` (verbatim from
`ABP_LayersTemplate_Player.json` `[0].Properties.AnimGraphNode_StrideWarping`).

**Orientation node authored values** (identical across all 4 nodes;
`distinctOrient=1` for Player/Civilian/Guard, `=2` for DBNO):
`Mode Graph; TargetTime 0.8; OrientationAngle 0.0; LocomotionAngle 0.0;
MinRootMotionSpeedThreshold 10.0; LocomotionAngleDeltaThreshold 90.0;
IKFootRootBone ik_foot_root; RotationAxis Z;
DistributedBoneOrientationAlpha 0.5; RotationInterpSpeed 10.0;
CounterCompensateInterpSpeed 45.0; MaxCorrectionDegrees 180.0;
MaxRootMotionDeltaToCompensateDegrees 45.0;
bCounterCompenstateInterpolationByRootMotion true (sic — shipped
spelling); bScaleByGlobalBlendWeight false;
bUseManualRootMotionVelocity false; WarpingSpace
EOrientationWarpingSpace::ComponentTransform; Alpha 1.0`.
Spine bone lists differ by template only:
Player/Guard/DBNO(main) `[spine_01, spine_02, spine_03, ik_hand_root,
camera_position]`; Civilian `[spine_01, spine_02, spine_03, ik_hand_root]`
(no `camera_position`); DBNO `_2` (1P) `[spine_01_1p, spine_02_1p,
spine_03_1p, ik_hand_root]`. `IKFootBones [ik_foot_l, ik_foot_r]` everywhere.

**AnimSet inheritance (how the other 9 files get warp nodes):**
`AnimNode_StrideWarping`/`AnimNode_OrientationWarping` substring hits in
9 `AnimSet_*.json` files are **only** the reflected-class table
(`Class'/Script/AnimationWarpingRuntime.AnimNode_*'` in
`AnimBlueprintGeneratedConstantData`) — 0 graph nodes. Each AnimSet's
Super is the layer template, verbatim example:
`AnimSet_CivMale_C` Super =
`AnimBlueprintGeneratedClass'ABP_LayersTemplate_Civilian_C'`
(`/Game/Art/Animation/Base/ABP/Layers/ABP_LayersTemplate_Civilian.1`).
So warp nodes are authored **once** in the 4 templates and inherited.

**`FootPlacement` false positive:** 4 occ / 1 file
(`ABP__CoreLyra.json`) are the Blueprint *function* `FootPlacement`
(`Function'ABP__CoreLyra_C:FootPlacement'`, ABP__CoreLyra.23) + its
`CallFunc`/property refs — **not** `FAnimNode_FootPlacement`
(`AnimationWarpingRuntime.hpp:6`). No `AnimGraphNode_FootPlacement`
anywhere. `AnimNode_LegIK` (3 occ) and `AnimNode_TwoBoneIK` (5 occ) in
the same file are Lyra-core IK, outside this hunt's terms.

### (c2) AnimationLocomotionLibrary — used in the 4 templates, zero elsewhere

Plugin dump is tiny (`AnimationLocomotionLibraryRuntime.hpp`, **19 lines**,
whole file):
`UAnimCharacterMovementLibrary { PredictGroundMovementStopLocation(.....
); PredictGroundMovementPivotLocation(.....); }` and
`UAnimDistanceMatchingLibrary { SetPlayrateToMatchSpeed(...);
DistanceMatchToTarget(...); AdvanceTimeByDistanceMatching(...); }`.

Extracted census (substring, whole tree):
- `LocomotionLibrary` / `AnimationLocomotion` (class path): **0 / 0**.
- `PredictGroundMovement*`: **4 files / 8 occ** (2 per template) — both
  are `CallFunc_PredictGroundMovement{Stop,Pivot}Location_ReturnValue`
  struct-property temps in the 4 templates (verbatim:
  `"Name": "CallFunc_PredictGroundMovementStopLocation_ReturnValue"`,
  Struct `Vector`).
- `DistanceMatch`: **4 files / 59 occ** (15/14/15/15 per template) —
  includes template-local functions `ShouldDistanceMatchStop` (6 occ,
  `Function'ABP_LayersTemplate_Player_C:ShouldDistanceMatchStop'`) and
  `SetUpStopAnim` (5 occ; `"FunctionName": "SetUpStopAnim"`).
- `SetPlayrateToMatchSpeed`: 4 files / 5 occ (1/2/1/1) —
  `CallFunc_SetPlayrateToMatchSpeed_ReturnValue` (`SequencePlayerReference`).
- `AdvanceTimeByDistanceMatching`: 4 files / 8 occ (2 each) —
  `CallFunc_AdvanceTimeByDistanceMatching_ReturnValue`
  (`SequenceEvaluatorReference`).

Verdict: the library **is used** — but only inside the 4 layer-template
AnimBPs (stop/pivot prediction + distance-matching stop logic). The
exact call arguments (BrakingFriction etc.) are **not in the JSON**
(graph pin defaults are editor-side) → `STILL_UNVERIFIED` beyond
"called". PLUGIN_AUDIT :59/:143 "unproven" is therefore **superseded**:
use is proven by the `CallFunc_*` temps; semantics/args are not.

### (c3) HairStrands — usage hunt (brief): no strand system in shipped data

- `TAT.hpp`: `HairStrand` = **0**, `Groom` = **0** (confirms audit :315).
- Extracted (12,557 files): `HairStrand` **0**, `HairGroup` **0**,
  `HairCards` **0**, `Strand` **0**. `Groom`: **1 file / 1 occ** —
  `MaterialLibrary/Character/M_ShellFur_Tintable.json` material
  parameter verbatim: `{"Name": "Groom Strenght", ...}` (sic) — a shell-fur
  material scalar, **not** a groom asset.
- What ships instead: 120 files matching `_Hair` — texture/material
  sets (`T_Hair_{D,F,Ma,N,ORM}.json`, `MI_Hair_{CurlyA,ShortA,ShortB,
  SlickA,FadeA}*.json`, `Art/Character/Shared/Hair/Bob|Chignon/…`,
  per-character `MI_*_Hair.json` + textures) and **dynamic skeletal-mesh
  hair pieces**: `SK_ThiefCotter__Head_Hair_Bob.json`,
  `SK_ThiefCotter__Head_HairB.json`,
  `SK_ThiefNisha_Dyn__Head_Hair_{Bob_EyePatchA,Bob,Chignon_ThiefMaskA,
  Chignon}.json` (4 `Dyn` meshes). No `*Dyn__Hair*` filename, no groom
  binding/cache asset.
- Plugin dumps exist (`HairStrandsCore.hpp` 703 lines,
  `HairStrandsDeformer.hpp` 53) but with **zero shipped-data or TAT.hpp
  consumers found**. Disposition stands: hair renders as baked/static
  skeletal meshes in shipped data; any strand sim is `STILL_UNVERIFIED`.

---

## (d) GAS — census, agent_060, parse_gas.py behaviour

### (d1) Census: 181 GA_* + 180 GE_* authored assets (full list in appendix counts)

`find extracted/json -name "GA_*.json"` = **181**;
`-name "GE_*.json"` = **180**. Beyond `GA_Dash`
(`Gameplay/Defensive/Dash/GA_Dash.json`), authored GAs include
(traversal/motion-relevant + representative):
`GA_Traversal_{Climb,ClimbDown,Crouch,CrouchHold,Uncrouch,Dodge,Jump,
JumpDodge,Mantle,MantleAuto}`, `GA_Traversal_AI_JumpHold`,
`GA_Lean_{Base,Left,Right}`, `GA_Play_Knockback_RootMotion`,
`GA_PowerSurge_Knockback_RootMotion`, `GA_SyncedAnimationPlayer`,
`GA_SyncedAbility_{Revive_Base,Revive_Guard,Revive_Player,TakedownBehind,
ShareProblematicTarget}`, `GA_Takedown{Overhead,_Targeting}`,
`GA_Melee_Attack_Base{,_EventActivate}`, `GA_Melee_DealDamage`,
`GA_CauseStaggerFromBodyCheck`, `GA_Staggered_{AOE,Base,Default,
FallDamage,FromChain}`, `GA_Stamina_Regen`, `GA_HeightenedSenses`,
`GA_AlertNearbyAllies`, `GA_NPC_InSmoke`, `GA_OnDowned`,
`GA_PlayCharacterMontage`, `GA_HidingSpot_{Exit,Hiding}`,
`GA_CarryTargetThrow`, plus tool/interact/lockpick/throwable families
(full 181-file list reproduced by the `find` above; directory census:
`AI/Abilities` 3, `AI/Abilities/Hauntstable` 2, `AI/ActionNodes/Loiter` 5,
`AI/Escalation/*` 5, `AI/NavLinks/Behaviors` 4, `Gameplay/Abilities` 6+,
`Gameplay/Combat/**` 22, `Gameplay/Interactables/**` 31,
`Gameplay/Tools/**` 77, `Gameplay/Traversal/**` 15, misc 11).

GE census (180): `GE_Dash_Cooldown`, stamina family
(`GE_ConsumeStamina_{Base,Blackjack_Attack,Climbing,Dodge,Instant_Base,
Sprinting}`, `GE_DisableStaminaConsumption`), regen
(`GE_Health_Regen{Cooldown}`, `GE_Stamina_Regen{Cooldown,_Upgrade}`,
`GE_Stamina_RegenCooldown`), damage instant
(`GE_DealHealthDamage_{Base,Burn,Magic,Physical,Poison,Shock}`,
`GE_DealFallDamage`, `GE_Takedown_DealLethalDamage`,
`GE_Play_Knockback_RootMotion`, `GE_ShockKnockback_Cooldown`,
`GE_StealthTakedown_Foreshadow`), DoT (`GE_DamageOverTime_{Base,
BaseBurn,BasePhysical,Burn_Heavy,Burn_Light,Caltrops,KnockoutGas,
SmokeBomb,BasePoison,PoisonHeavy,PoisonLight}`), movement
(`GE_MovementSlowed_{Base,InHedges}`, `GE_Sprint_Increase_Upgrade`,
`GE_FallDamage_Decrease_Upgrade`, `GE_ImmuneToFallDamage{_Duration}`),
NPC/state (`GE_State_{Drowsy,Fresh,Mindful,Vigilant}`, `GE_Stunned`,
`GE_Bamboozled_Base`, trait/starting-stat sets), plus cooldown GEs
(`GE_AlertNearbyAllies_Cooldown`, `GE_Wand_Cast_Cooldown`, …) — full
list by the same `find`.

### (d2) Authored fields (verbatim samples)

**`GA_Dash_C`** (CDO `Properties`, `Gameplay/Defensive/Dash/GA_Dash.json`):
`"ActivationRequiresPlayerController": true,
"ActivationRequiresMoveInput": true`,
`"AbilityInfo": {"ToolCategory": {"TagName": "Ability.Dash"},
"cooldownTag": {"TagName": "Cooldown.Dash"}, ...}`,
`"AbilityTags": ["Ability.Dash", "Ability.CanceledBy.Stagger"]`,
`"CooldownGameplayEffectClass": ...GE_Dash_Cooldown_C...`,
`"CancelAbilitiesWithTag": ["Ability.Wire.Launch"]`,
`"ActivationOwnedTags": ["Ability.Dash.Active"]`,
`"ActivationBlockedTags": ["Condition.Negative", "Status.Carrying",
"Status.AbilitiesDisabled"]`. No cost GE class authored (dash cost = none).

**`GE_Dash_Cooldown_C`** (`Gameplay/Defensive/Dash/GE_Dash_Cooldown.json`,
via parse_gas output): `duration_policy_raw:
"EGameplayEffectDurationType::HasDuration", duration_seconds: 10.0,
granted_tags: ["Cooldown.Dash"], modifiers: []`.

**`GE_ConsumeStamina_Dodge_C`**: template
`GE_ConsumeStamina_Instant_Base_C`; modifier verbatim:
`{"attribute": "Stamina", "attribute_owner": "TATStaminaAttributeSet",
"op": "Additive", "op_raw": "EGameplayModOp::Additive",
"scalable_value": 1.0, "curve_table": "CT_StaminaSystem",
"curve_row": "StaminaPerSecond.Dodge"}`.

**`GE_Stamina_Regen_C`**: `duration_policy: infinite`,
`granted_tags: ["Status.Stamina.Regenerating"]`,
`granted_abilities: [{ability_class: GA_Stamina_Regen_C,
removal_policy_raw: "EGameplayEffectGrantedAbilityRemovePolicy::CancelAbilityImmediately"}]`;
modifier `Stamina Additive 0.0` (authored 0.0 — regen rate lives in the
ability/curve, not this modifier; do not "fix" to a guess).

**`GE_State_Vigilant_C`** (`AI/Escalation/Vigilant/`):
`duration_policy: infinite, granted_tags: ["AI.Status.Escalation.Vigilant"],
modifiers: []`.

Aggregate authored coverage (from a fresh parse, (d4)): abilities with
triggers **41/181**; effects with modifiers **45/180**; effects with
granted tags **94/180**; effects with non-null `duration_seconds`
**52/180**; `duration_policies`: HasDuration **50**, Infinite **75**,
None **55** (55 = instant/no-policy rows whose class is instant by
convention — parse_gas leaves `duration_policy: null`, honestly).

### (d3) r2 agent_060 GAS registration (Engine machinery only)

`docs/loop/cycle5/r2wave/agent_060.md` (slice `0x1442fb333–0x144418f85`):
- `:20` `0x144308cc0` — 174 B UClass stub `UAbilityTask_WaitAttributeChange`
  (`"/Script/GameplayAbilities"`, size `0xf8`, unwind `0x148c4d758`).
- `:22` `0x14430bfd0` — stub `UAbilityTask_WaitConfirm` (size `0xa0`).
- `:23` `0x144310210` — stub `UAbilityTask_WaitGameplayEffectStackChange`
  (size `0xb8`); `:21` (`0x144309020`) 55 B getter `EWaitAttributeChangeComparison`.
- `:54-55` slice identity: dense GAS registration block
  (`0x144303…–0x14436…` AbilityTask_* stubs; `0x14437…–0x1443b…` GAS
  struct giants `ActiveGameplayCue`/`ActiveGameplayEffect`/
  `ReplicatedPredictionKeyItem`; `0x144327660` GAS debug/log dump
  builder printing `ABILITIES / ATTRIBUTES / GAMEPLAYEFFECTS`).
- `:67` honest negative: *"No nameable TAT gameplay function found in
  this slice… TAT.hpp exact-string grep = 0 for 10 checked names"* —
  agent_060 proves the **Engine GAS reflection surface is linked**,
  nothing about TAT ability bodies. `TAT.hpp` corroborates from the
  other side: root-motion ability task exists natively
  (`UAbilityTask_ApplyRootMotionMoveToForceDisableCollision`,
  `TAT.hpp:7491-7495`, parent `UAbilityTask_ApplyRootMotionOSEMoveToForce`,
  `_rootComponent` + `ApplyRootMotionMoveToForceDisableCollision(.....
  TargetLocation, duration, ...)`).

### (d4) `tools/parse_gas.py` — current behaviour (run, not just read)

Run in this worktree:
`python3 tools/parse_gas.py --extracted <main-checkout>/extracted/json --out /tmp/opencode/gas-reap-check.json`
→ verbatim stdout:
`parse_gas: ga=181 ge=180 ability_sets=39 effect_sets=11 tags=425 attribute_rows=65 mmc=1 -> /tmp/opencode/gas-reap-check.json`.
(630 lines; docstring :2-18; defaults `extracted/json` →
`game/data/generated/gameplay/gas.json`, schema `tat2.gas/1` :29-31;
**that output file does not exist in this worktree** —
`ls game/data/generated/gameplay/gas.json` → No such file;
`game/data/generated/` is gitignored, so the port consumer's
`FileAccess.file_exists` gate is currently **false** on a fresh tree.)

What it extracts (`build_payload` :234-554):
- GA rows (:307-350): `ability_tags, activation_owned/blocked_tags,
  cancel_abilities_with_tag, triggers[{tag, source_raw}],
  cooldown_effect/class, cooldown_tag, tool_category_tag, cost_effect`.
- GE rows (:352-415): Template-chain resolution (`_resolve_ge_properties`
  :201-220, global CDO index :359-368), `duration_policy{,_raw},
  duration_seconds, duration_mmc, duration_scalable, granted_tags,
  granted_abilities, modifiers[{attribute, attribute_owner, op, op_raw,
  scalable_value, curve_table, curve_row}]`.
- Sets: AbilitySet (:417-445, 39 sets) + EffectSet (:455-491, 11 sets);
  curve tables `CT_*` (:263-277, 18 tables); MMC census (:279-305);
  tag hierarchy (:493-510, 425 distinct tags — harvested from
  `TagName` fields + dotted strings, parents synthesized).
- Census + fail-closed (:512-554): `ga_without_cdo=0, ge_without_cdo=0,
  ga_with_cooldown_effect=9, ga_with_cost_effect=4, unresolved_templates=41,
  attribute_rows=65, mmc_rows=1`; `fail_closed` has exactly **1** entry:
  `MMC_StaggerDuration_C: no-tag base magnitude absent from dump
  (only TagToCheck/ValueWithTag authored); closer:
  TATMMC_SwitchOnTargetTagPresence native body` (`mmc` row:
  `tag_to_check Status.Crouching, value_with_tag 0.7,
  value_without_tag null, status STILL_UNVERIFIED`).

Gaps vs census (all honest, none silent):
1. 41 GE template chains unresolved in-file (resolved via global index
   where possible; counter stays — values may still be null).
2. 55 effects have `duration_policy: null` (no authored policy in dump).
3. Only 4 GAs author a cost GE class and 9 a cooldown GE class —
   **cost/cooldown semantics for the other ~168 GAs are not in their
   CDOs** (they live in ubergraphs/curves/native bodies:
   `STILL_UNVERIFIED`, never invent).
4. No execution/MMC/prediction semantics (by design — data only).
5. `attribute_bases` is **not** emitted by parse_gas (consumer reads
   `payload.get("attribute_bases", {})` — always `{}`; see (d5)).

### (d5) Port GAS consumer (scope files) — Depth-1 slice, one live user

`game/src/core/gas/`: `ability_system.gd` (211 lines, 16 funcs, **0
Steam / 16 Port-only**), `attribute_set.gd` (105), `gameplay_effect.gd`
(65), `gameplay_tags.gd` (86). Self-labels are explicit
(`ability_system.gd:3-19`: *"Depth-1 UE-GAS… Vertical slice (dump-proven):
GA_Dash"*). Live consumer trace (`grep -rn AbilitySystemScript game/src`):
exactly **one** — `game/src/player/thief_character.gd:28` (preload) →
`:5857` `_gas_asc()` loads `res://data/generated/gameplay/gas.json` if
present → `_use_dash()` (`:5894-5941`) calls
`gas.call("try_activate", "GA_Dash_C")` **after** already gating on the
local float (`dash_cooldown`, comment :5898-5902 admits the dual-clock
desync: *"Gate on the float"*). Everything else in the 4 gas files
(`apply_effect` modifier folding, `attribute_value`, `_grant_ability`
tag-copying at :138-144, MMC resolve) has **no caller outside the gas
folder itself** (grep: `apply_effect`/`load_gas_data` hits are only
inside `ability_system.gd`). `try_activate` (:167-188) implements
blocked-tag → cooldown-tag → cost → cooldown-effect ordering — that
ordering is **port-invented glue** (no shipped ASC body cited), marked
Port-only at :165. Keep-or-cut per REAP_PLAN rule 1: the *data* path
(parse_gas → gas.json) is authored; the *activation-order* semantics
are not — programmer action in §Cut list.

---

## (e) Port survey — fabricated approximations & CUT candidates

Scope files (measured): `thief_character.gd` 8,486 lines / 293 funcs
(74 Steam / 221 Port-only comment lines, 0 PORT_DECISION);
`anim_notify.gd` 274 / 15 (7 Steam / 8 Port-only);
`blendspace_evaluator.gd` 574 / 22 (6 Steam / 17 Port-only);
`animation_library.gd` 1,705 / 60 (19 Steam / 48 Port-only);
`core/gas/*.gd` 467 total (0 Steam in ability_system).

### CUT-1 — `BlendspaceEvaluator` has **zero consumers** (dead code with authored data tables)

`grep -rn "BlendspaceEvaluator" game/src --include="*.gd"` outside its
own file: **0 hits**. No test file references it either
(`grep -rln` over `tools/`+`game/` finds only its own definition).
The authored tables themselves are real (verified live against dumps:
`BS_Ladder.json` samples `AN_Ladder_Move_Down Y=-166.5 RateScale 1.5 /
Idle 0.0 1.0 / Move_Up Y=+166.5 1.5`, BlendParameters `-333..333` —
matches `blendspace_evaluator.gd:46-50,127`; `BS_Crawl.json`
(`Art/Animation/Base/Anim/Damage/BS_Crawl.json`) samples
`AN_Crawl_Idle` ×9 at Y=0, `AN_Crawl_F` Y=100 X∈{-90,0,45,90},
`AN_Crawl_B` Y=100 X∈{-180,-135,135,180}` — matches the file's
:94-101 summary). But `evaluate_named`'s `BS_Crawl` arm (:545-562)
**reduces the 2D angle×speed space to a hard `absf(x) <= 90.0` band**
with weight 1.0 — that band edge is invented (shipped space blends
F↔B across X=90..135 samples); and `BS_Zipwire_WalkJog` arm drops the
angle axis entirely (:563-565, comment admits it). **Action:** delete
the whole file (574 lines) *or* wire `evaluate_1d`/`evaluate_ladder/
pipe` only where a consumer exists and delete the reduction arms.
Unwired ≠ keep (REAP_PLAN rule 2). If kept, `BS_Crawl` band must go
STILL_UNVERIFIED, not 90.0-hardcoded.

### CUT-2 — `AnimNotifyClock` (anim_notify.gd) has **zero consumers**; its MotionWarping blind spot is the tell

`grep -rn "AnimNotifyClock" game/src` outside its own file: **0 hits**
(only the doc-example at `anim_notify.gd:19`). The class polls
`AnimNotifyState_CombatHitbox` windows (:25,66-95) from
`anims_meta.json` — but parse payload has no MotionWarping notify
windows, so the 5 authored `AnimNotifyState_MotionWarping` windows
((a3)) can never fire through it. File is honestly labelled
(7 Steam anchors for hitbox/Ak/footstep windows; `poll`/`arm` marked
Port-only :167,186). **Action:** either wire a real consumer
(guard/thief attack ticks) accepting hitbox windows only, with
MotionWarping windows explicitly `STILL_UNVERIFIED` (no warp applied),
or delete. Do **not** extend it with invented warp-following.

### CUT-3 — dead meta accessors in animation_library.gd

- `clip_root_motion` (:587-589, 3 lines + 2 comment lines) — **0 callers**
  in `game/src` (grep). Reads authored `root_motion` (414 sequences,
  :573) but nothing consumes it; the actual strip decision ignores it
  (see CUT-4). `clip_kind` (:581), `clip_rate_scale` (:594),
  `clip_blend` (:603) likewise **0 external callers** (grep-verified;
  `clip_rate_scale` is superseded by `FP_ROLE_RATES`/`fp_role_rate`
  :205-207,1211-1216 which *is* consumed via
  `thief_character._fp_role_speed_scale` :7043-7047 ← `_fp_play_action`
  :7057 and `_update_fp_anim_state` :7164). **Action:** delete the four
  dead accessors or wire `clip_rate_scale` into the single rate seam
  and delete `FP_ROLE_RATES` duplication.

### CUT-4 — root-translation strip rule contradicts authored root motion for traversal clips

`should_strip_root_translation` (:881-888) is **itself dead** (0 callers;
the live path is `_retarget_general(..., strip_root=true, ...)` hard-coded
`true` at every call site: :1142, :1179, :1272, :1309, :1339, :1369,
and `_retargeted` :1385-1390 passes `STRIP_ROOT_TRANSLATION.has(role)`
— the one role-gated site). Every `ensure_*` path strips `root`
position tracks **unconditionally**, including mantle/climb/takedown
one-shots whose authored displacement *is* the movement — directly
contradicting the file's own header (:873-878: *"traversal/mantle/
climb/takedown clips KEEP it"*). Shipped evidence: 414 sequences author
`bEnableRootMotion` (:573), `AN_Cimb_Ledge_Idle_Montage` warps to a
`LedgeTarget` at `(0,-40,185)` ((a3)) — stripping root makes that warp
inert. **Action:** make `strip_root` follow the authored flag +
role allowlist (locomotion/FP roles only:
`STRIP_ROOT_TRANSLATION` :111 = `[neutral_walk, suspicious_walk,
alert_run]` + FP roles), delete the dead `should_strip_root_translation`
wrapper, and mark traversal-root behaviour `STILL_UNVERIFIED` until a
warp consumer exists. This is the dossier's headline contradiction.

### CUT-5 — GAS activation semantics beyond the data path (see (d5))

`try_activate` ordering + `_grant_ability` tag-copying + modifier
folding (`apply_effect` :116-127 coerces ops, drops curve rows) are
port glue with no shipped ASC anchor and **no caller except the dash
float-gate bypass** (`thief_character.gd:5926` calls `try_activate`
*after* the float already decided; result unused, comment :5898-5902
documents the desync). Also `load_gas_data` reads `attribute_bases`
(:53) which parse_gas never emits — dead branch. **Action:** either
(a) make the GE instance the *sole* dash cooldown authority (delete
`dash_cooldown` float + `_authored_dash_cooldown` fallback :5870-5883
or keep fallback only when gas.json absent, as its comment already
intends) and label try_activate ordering STILL_UNVERIFIED, or
(b) reduce core/gas to tags+data lookup and delete the activation
machine. Do not keep dual clocks.

### CUT-6 (minor) — hand locomotion role thresholds without AnimBP anchor

`_select_fp_anim_role` (`thief_character.gd:7066-7135`, ~70 lines) picks
FP walk/sprint/crouch by `is_sprinting/is_crouching/moving` booleans;
`moving` = `planar > 0.5` m/s (`:7151`, also `:8230`). No shipped
threshold anchors `0.5` (authored speeds are 350/550 cm/s DAM gates,
(§mantle_role_for :4189-4195, honestly STILL_UNVERIFIED there)).
`mantle_role_for` itself (:4203-4243) is honestly labelled
(STILL_UNVERIFIED boundary semantics) — **keep**. The FP selector is
presentation glue; the only invented constant is `0.5` m/s.
**Action:** anchor to authored walk/sprint speeds from character
movement data or mark the `0.5` threshold `STILL_UNVERIFIED` inline.
Low priority; not a correctness lie since clip choice is cosmetic 1P.

### What is **not** fabricated (do not cut)

- `BlendspaceEvaluator.evaluate_1d` ladder/pipe math + RateScale tables
  (authored, verified (CUT-1)); `_fp_role_speed_scale`/`FP_ROLE_RATES`
  (authored `RateScale 1.5` on `AN_Mantle_300CM_Montage`, :194-199);
  `AnimNotifyClock` hitbox/Ak/footstep window reads (authored
  `anims_meta.json`); `mantle_role_for`/`ledge_animation` DAM lookups
  (`animation_library.gd:649-769`, data-only, STILL_UNVERIFIED boundary
  labelled); GAS data path (`parse_gas.py` → `gas.json`).

### Implementable-to-evidence programmer actions (only these)

1. **Warp notify data (no behaviour invention):** if anims_meta gains a
   `MotionWarping` notify row, carry `{WarpTargetName, provider,
   transform, bIgnoreZAxis, easing, bWarpRotation}` verbatim (schema
   from (a3) table). Applying skew-warp displacement needs the native
   modifier body — `STILL_UNVERIFIED`; do not approximate with lerp.
2. **Stride/Orientation warp:** authored node params are fully in (c1)
   JSON (thresholds 10.0, clamp 0..1.5, spine lists). A Godot port of
   the *graph inputs* (MinRootMotionSpeedThreshold etc.) may cite
   `ABP_LayersTemplate_Player.json [0].Properties` per-node; the
   per-frame evaluation algorithm itself is engine-internal —
   `STILL_UNVERIFIED` beyond param fidelity.
3. **ContextualAnimation:** implement **nothing** until a
   `UContextualAnimSceneAsset` dump exists (0 in extracted). The §(b)
   shapes are the contract for when one appears; `SKEL_Base`
   `ContextualAnimGroup/FullBody` slot is the only client-side hook
   proven today.
4. **GAS beyond dash:** data for 181/180 assets is ready in gas.json
   shape; wiring any new ability needs its authored cost/cooldown GE
   (only 4+9 GAs author them) + curve values — everything else stays
   UNKNOWN, never a guessed duration.

---

## Appendix — reproduction commands

```bash
# TAT.hpp anchors (tools/ue4ss/output/CXXHeaderDump/TAT.hpp, 14341 lines)
grep -n "MotionWarp\|WarpTarget\|RootMotion\|ContextualAnim" TAT.hpp   # :4696 field, :4729 accessor, :3686 task, :12967 InstanceData, :12983 WarpTargets
grep -n "^class ATATCharacterAIBase" TAT.hpp                            # :4661 owner of :4696

# Extracted census (main checkout; extracted/ is gitignored, absent in worktrees)
python3 -c "import pathlib; print(len(list(pathlib.Path('extracted/json').rglob('*.json'))))"  # 12557
grep -rl "WarpTargetName" extracted/json/*.json extracted/json/**/*.json  # use rglob count = 5 files
find extracted/json -name "GA_*.json" | wc -l   # 181
find extracted/json -name "GE_*.json" | wc -l   # 180
find extracted/json -iname "ABP*.json" | wc -l  # 36 (37 incl. SK_..._NoPostProcABP)

# parse_gas (d4)
python3 tools/parse_gas.py --extracted extracted/json --out /tmp/opencode/gas-reap-check.json
# -> parse_gas: ga=181 ge=180 ability_sets=39 effect_sets=11 tags=425 attribute_rows=65 mmc=1

# Port consumers (e)
grep -rn "BlendspaceEvaluator\|AnimNotifyClock" game/src --include="*.gd"   # definitions only, 0 consumers
grep -rn "clip_root_motion\|should_strip_root_translation" game/src --include="*.gd"  # definitions only
grep -rn "try_activate" game/src --include="*.gd"   # thief dash only, result unused
```
