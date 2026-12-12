# T08 — Animation (Wave 1 read-only dossier)

HEAD `970f1cccd9f3ceb5c230cd5d9426f17a896f9e02` · 2026-12-11 · read-only: no
Godot/Ghidra/game/`drive.sh` run; r2 not needed (`not verified` where unrun).
Sources: `docs/loop/cycle5/CYCLE_5_PROGRAM.md`,
`docs/loop/dump2/unparsed86.md`, `docs/loop/dump2/SUMMARY.md`,
`/tmp/opencode/dump2/static_extract/{ai_graphs,class_assets}.json`,
`game/src/core/animation_library.gd` (1,308 lines, `GuardAnimationLibrary`),
`game/src/core/anim/blendspace_evaluator.gd` (364 lines),
`game/src/player/anim_notify.gd` (254 lines, `AnimNotifyClock`).

## Counts table

| Asset family | Shipped (census/producer) | On disk (`extracted/json`) | Producer wired to `game/data/generated/`? | Port runtime consumer (`game/src`) |
|---|---|---|---|---|
| AnimBlueprint (`ABP_*`/`AnimSet_*`/`BPI_*`/`ALI_*`) | 50/50 (`unparsed86.md:13`; `ai_graphs.json` counts `anim_blueprints=50`) | 50 rows in producer output | **Yes, summary only**: `tools/parse_ai_graphs.py` → `game/data/generated/ai/ai_graphs.json` (50 rows), `Makefile:150` NORMALIZERS | **None by stem** (see T08-01; comment hits only) |
| BlendSpace | 8 | 8 files | **No**: `anims_meta.json` has 0 `BS_*` rows (verified) | **0 production**; 2 test files preload evaluator |
| BlendSpace1D | 5 | 5 files | No (same) | 0 production |
| AimOffsetBlendSpace | 1 | 1 (`Lyra/AimOffset.json`) | No | 0 production (`consumer_hits` files=0) |
| DAM Interact (`InteractMontageMappingAsset`) | 4 | 4 | Standalone only (`extract_class_assets.py` → `/tmp/.../class_assets.json`); **not wired** | 0 (basename grep) |
| DAM LedgeGrab (`OSELedgeAnimSet`) | 4 | 4 | Standalone only | 0 by basename; hardcoded substitute (§03) |
| DAM Mantle (`OSEMantleAnimSet`) | 7 | 7 | Standalone only | 0 by basename; hardcoded substitute (§03) |
| DAM Synced (`SyncedAnimationCharacterMontagesAsset`) | 4 | 4 | Standalone only | 0 by basename; clip tables substitute (§05) |
| DAM CharacterMapping (`TATCharacterAnimationMappingAsset`) | 4 | 4 | Standalone only | 0 code; 2 comment hits (§03) |
| `DA_AnimSetMapping_*` (`TATAnimSetMapping`) | 6 | 6 | Standalone only | 0 by basename; hardcoded `setup()` (§04) |
| `DA_AnimSetTriggers_Player` | 1 | 1 | Standalone only | 0 |
| `DA_SyncedAnimationData_*` (`OSESyncedAnimationDataAsset`) | 10 | 10 | Standalone only | 0 by basename; 3-entry clip table (§05) |
| Skeleton | 32 total / 29 dumped (`extracted/census.json` classes) | 28 `SKEL_*.json` files by glob (1-file delta **not verified**) | Bones via `.glb` skins; Skeleton JSON unread | Retarget reads GLB rests (§06) |
| `.glb` files | 2,065 in `extracted/` (measured `find extracted -name '*.glb'` = 2065) | 995 in `game/` (all under `game/assets/ue/Anims/`, measured) | `anims_manifest.json` 995 entries | `animation_library.gd` GLTF/ResourceLoader (§06) |
| Anim clips (`anims_meta.json`) | 995 | 995 `.glb` in `game/` | `tools/parse_anim_meta.py` | `GuardAnimationLibrary.load_meta()` (`animation_library.gd:404`) |

Producer-vs-consumer headline: **only `parse_ai_graphs` (ABP summaries) and
`parse_anim_meta` (clip lengths/notifies/sections) are wired**; the 33-class
`class_assets.json` producer (`tools/re/offline_dump/dump2/extract_class_assets.py`,
exists standalone, no `tools/parse_class_assets.py`, no `Makefile` entry found)
is **not** wired into `make normalize`, and **no DAM/DA_AnimSet/Synced asset
basename has a runtime consumer** (§10).

---

## T08-01 — AnimBlueprints ×50 vs `animation_library.gd` — **REWRITE**

Producer output (`/tmp/opencode/dump2/static_extract/ai_graphs.json:284-1090`,
schema `tat2.dump2.ai_graphs/1`, `counts.anim_blueprints=50`), mirrored wired
in `game/data/generated/ai/ai_graphs.json` (schema `tat2.ai_graphs/1`, 50 rows).
Per-ABP fields are only `target_skeleton`, `graph_node_classes`,
`graph_node_count`, `saved_pose_groups` — **no sequence refs, blend
parameters, transitions, slots, or thread/**. Breakdown of the 50:

| Group | n | Examples (nodes) |
|---|---|---|
| Interface stubs (`target_skeleton=null`, 0 nodes) | 5 | `ALI_LayersTemplate_LyraMashup`, `BPI_AnimLayer_{Blocking,FaceExpressions,Jumping,Walking}` |
| `AnimSet_*` stubs (0 nodes, `SKEL_Base`) | 9 | `AnimSet_CivMale`, `AnimSet_Guard_{Club,ClubLantern,Hauntsable}`, `AnimSet_ThiefCotter_{2Hand,DBNO,Unarmed}`, `AnimSet_ThiefNisha_{Unarmed,Zipwire}` |
| Layer templates (`null` skeleton, nodes>0) | 4 | `ABP_LayersTemplate_{Civilian 128, DBNO 77, Guard 130, Player 129}` |
| Base graphs (`SKEL_Base`) | 8 | `ABP__CoreLyra` (186 nodes, 16 classes), `ABP_Zipwire` (74), `ABP_Climb` (61), `ABP_HitReact` (31), `ABP_Combat` (27), `ABP_Slide` (23), `ABPL_FaceExpressions` (16), `ABP_CopyPose` (2) |
| Guard melee layer | 1 | `ABP_Layer_Guard_Melee_Truncheon` (9) |
| Thief tool layers (`SKEL_Base`) | 11 | `ABPL_{AntiStealth,Blackjack,Dart,Disguise,Generic_InHand,Generic_OffScreen,InsultFairy,Map,Pickpocket,SmokeBomb,VistaraDiamond}` (21–51 nodes each) |
| ThiefNisha zipwire layer | 1 | `ABPL_ThiefNisha_Zipwire` (92) |
| Dyn copy-pose | 2 | `ABP_ThiefNisha_Dyn__Body_CopyPose`/`__Head1` (5 each; `SKEL_ThiefNisha_Dyn__Body/Head`) |
| Gear ABPs | 9 | `ABP_Gear_{BlackJack,InsultFairy,Lantern,Zipwire}`, `ABP_{PaperStack,PickpocketFairy,SlimeBomb,SmokeBomb,Gear_StunTruncheon}` (3–18 nodes) |

Stem grep over `game/src`+`game/tests` (measured): **44/50 stems have 0
hits**. The 6 with hits are comment-only or test-list mentions, none a graph
consumer:

- `ABP_Combat` — 1 hit: `animation_library.gd:258` comment ("Base clips,
  ABP_Combat Prone or Supine" for `TP_KNOCKDOWN_CLIPS`).
- `AnimSet_Guard_Club/ClubLantern/Hauntsable` — 2 files each
  (`animation_library.gd:553-556`, `guard_ai.gd:813-816,863`), all comments
  describing the weapon-set approximation in `setup()` (§04).
- `ABP_Climb` — 1 test file (`test_parkour_anim_speed.gd`); `ABPL_AntiStealth`,
  `ABPL_Disguise` — 1 e2e test file each (`e2e_tier3_pairwise.gd`).

`animation_library.gd` coverage is **hand-coded clip tables, not ABP graphs**:
`CLUB_CLIPS`/`HA_CLIPS`/`LANTERN_CLIPS` (`:27-89`, roles `neutral_idle` …
`takedown_vic`), `ROLE_PATTERNS` regex fallback (`:95-107`), `FP_CLIPS`
(`:113-117`) + `FP_TOOL_CLIPS` (~48 roles, `:121-190`), `TP_CRANK_CLIPS`
(`:214-216`), `GEAR_CLIPS` (`:229-238`), `TP_TAKEDOWN_CLIPS` (`:247-257`),
`TP_KNOCKDOWN_CLIPS` (`:261-270`), `TP_COMBAT_CLIPS` (`:271-280`),
`PLAYED_MONTAGE_LENGTHS` (15 montages, `:285-301`). Node classes that exist
in ABPs but have **no port counterpart**: `AnimGraphNode_TwoBoneIK`,
`AnimGraphNode_OrientationWarping`, `AnimGraphNode_StrideWarping`,
`AnimGraphNode_ModifyBone`, `AnimGraphNode_LinkedAnimLayer`,
`AnimGraphNode_ApplyMeshSpaceAdditive`, `AnimGraphNode_Inertialization`
(present in producer `graph_node_classes`, absent from `game/src` —
`not verified` by exhaustive search beyond stem grep; sampled hits 0).

EQS cite correction: `unparsed86.md:22` cites `animation_library.gd:559,568`
as the guard-SEARCH EQS consumer. Today `:559-568` is the `setup()` weapon
mapping comment/code; the only EQS mentions are `:643,652` (comments in
`clip_for_state`). The SEARCH state is hand-mapped (`:662-667`), no EQS
runtime is invoked from this file.

**Closer:** extend `parse_ai_graphs` to emit per-node sequence/blend/slot
detail (or accept summary-only as an inventory and port the 8 Base + 11 Thief
layer semantics as explicit state tables); wire a runtime consumer or record
each ABP as inventory-only with reason.

## T08-02 — BlendSpace `SampleData`/`BlendParameters` vs `blendspace_evaluator.gd` — **REWRITE**

Shipped truth (from `class_assets.json`, cross-checked against raw dumps):
14 assets, **112 samples**, 5 non-1.0 `RateScale` rows — exactly the census
in `blendspace_evaluator.gd:21-24` and commit `49bc1a8e` ("112 samples / 14
assets, non-1.0 = 5"):

| Asset | n | `BlendParameters` (quoted) | Non-1.0 |
|---|---|---|---|
| `BS_Crawl` | 18 | `Move_Angle_H -180..180`, `Move_Speed_H 0..100` | — |
| `BS_HitReactAdd` | 5 | `L/R -1..1` (+F/B) | `AN_HitReactAdd_R` (0.5,0) **0.5** |
| `BS_Lean` | 3 | `Lean -20..20` | — |
| `BS_Ladder` | 3 | `Left/Right -333..333`, dim `[1]` = Up/Down | Down (0,−166.5) **1.5**, Up (0,+166.5) **1.5** |
| `BS_Pipe` | 3 | same layout | Down/Up **1.5** |
| `BS_Zipwire_Cast` | 17 | `Horizontal -180..180` | — |
| `BS_Zipwire_WalkJog` | 6 | `Move_Angle_H -30..30`, speed `150.4..472` | — |
| `BS_Zipwire_Dangle` | 27 | `Angle -180..180`, Y `0..600` | — |
| `BS_Slide_In/Loop/Out` (1D) | 3 ea | `FloorPitch -45..45` | — |
| `BS_Zipwire_Travel/Travel_Start` (1D) | 3 ea | `MovementAngle -180..180` | — |
| `AimOffset` | 15 | `Yaw -180..180`, `Pitch -90..90`, `InterpolationTime=0.2`, `bContainsRotationOffsetMeshSpaceSamples=true` | — |

Evaluator fidelity (`blendspace_evaluator.gd`):

- **Faithful where implemented**: `LADDER_SAMPLES`/`PIPE_SAMPLES` (`:39-49`),
  `HITREACT_SAMPLES` (`:52-58`), AimOffset grid+limits (`:63-67,189-256`),
  `SLIDE_LOOP_SAMPLES`/`ZIPWIRE_TRAVEL_SAMPLES`/`ZIPWIRE_WALKJOG_SPEED_SAMPLES`
  (`:274-290`), and `BLEND_PARAM_LIMITS` for all 14 (`:294-309`) match the
  quoted dump values. `evaluate_1d` (`:81-121`) correctly dedupes repeated
  clips for rate (comment `:103-106` cites `BS_Slide_*`/`BS_Zipwire_WalkJog`
  repeats — verified in dump samples above).
- **Missing implementations (6/14)**: `evaluate_named` (`:325-364`) handles
  only Ladder, Pipe, HitReactAdd, AimOffset, Slide_Loop, Zipwire_Travel,
  Crawl, Zipwire_WalkJog. `BS_Lease` assets `BS_Lean`, `BS_Slide_In`,
  `BS_Slide_Out`, `BS_Zipwire_Cast`, `BS_Zipwire_Travel_Start`,
  `BS_Zipwire_Dangle` fall through to the counted-unknown branch (`:359-364`)
  despite having limits rows.
- **Semantic reductions (admitted in-code)**: `BS_Crawl` reduced to the speed
  axis with F/B band split (`:266-269,339-355`); `BS_Zipwire_WalkJog` angle
  ignored (`:272-273,357-358`); 2D uses inverse-distance weights (`:137-173`),
  not UE grid/barycentric interpolation (`bInterpolateUsingGrid`,
  `GridSamples`, `PreferredTriangulationDirection` fields exist in dumps but
  are unread). `TargetWeightInterpolationSpeedPerSec`/`InterpolationParam`
  smoothing is not modelled (AimOffset `InterpolationTime=0.2` is returned as
  a value at `:194`, never applied).
- **Zero production consumers**: `grep BlendspaceEvaluator game/src` hits only
  the evaluator's own file (5 lines). Consumers are tests only:
  `game/tests/test_ue_blendspace.gd:11,34-101`,
  `game/tests/test_anim_native_recovery.gd:25,170-198`. Header admits the gap
  (`:6-8` "anims_meta.json carries NO BlendSpace rows"; `:22-24`
  REGEN-AT-MERGE closer) but `:33-34` defers wiring to "the lane report" with
  no pointer. The ladder/pipe 1.5 rate is therefore **verified but unapplied**
  in production (same disposition as `49bc1a8e`).

**Closer:** extend `tools/parse_anim_meta.py` to emit blendspace rows
(`SampleData`/`BlendParameters`/`GridSamples`) into `anims_meta.json`, replace
the hand-copied tables, implement the 6 missing assets, and wire
`evaluate_named` into the ladder/pipe/zipwire drivers with `speed_scale`.

## T08-03 — DAM sets (Interact/Ledge/Mantle/Synced/CharacterMapping) — **PORT-MISSING**

Producer: **exists standalone, not wired**. All five classes are in
`/tmp/opencode/dump2/static_extract/class_assets.json` (`counts`:
`InteractMontageMappingAsset=4, OSELedgeAnimSet=4, OSEMantleAnimSet=7,
SyncedAnimationCharacterMontagesAsset=4, TATCharacterAnimationMappingAsset=4`;
`class_assets.json` schema `tat2.dump2.class_assets/1`, `missing=0`).
`consumer_hits` for all five = `{files: 0}` (verified). No
`tools/parse_class_assets.py` exists; `extract_class_assets.py` writes only
to `/tmp/opencode/dump2/static_extract/`. So the NEEDS-PRODUCER disposition
in `unparsed86.md:26,47-48,60,67` is **half-closed**: producer done, pipeline
+ consumer missing.

Field truth (quoted from producer output):

- **LedgeGrab ×4** — `RequiredMode` + `Animations[{HeightOffset, HeightRange{min,max},
  AutoEject, RootTargetOffset, Montage}]`: `_Mount` (`Ledge`, offset 100,
  125–200, `AN_Climb_Ledge_ToMantle_Montage`), `_OnGround` (`MovingOnGround`,
  3 rows 20–220 → Mantle_100/200/`Climb_Ledge_Idle`), `_Scramble`
  (`Scrambling`, 20–200 → `Climb_Ledge_Idle`), `_WallClimb` (`WallClimb`,
  150–200 → `AN_Climb_WallToMantle_200CM_Montage`).
- **Mantle ×7** — `RequiredMode` (+`RequiredSpeed` on Jog 350 / Run 550) +
  `Animations[{Height, Montage}]` ladders 50–300 cm → `AN_Mantle_*CM_Montage`
  (+ `AN_CrouchMantle_100_Montage` at crouch-100).
- **SyncedAnimation ×4** — `CharacterMontageSets[{AnimationTypeTag,
  SourceMontages, TargetMontages}]`; PlayerBase has 9 sets (4 Directional +
  4 Overhead + HelpUp), GuardBase/Hauntsable 2 (HelpUp, Directional.Behind),
  CivilianBase 1 (Directional.Behind). Deep montage lists were `<deep>` in
  producer output; raw-dump spot-check (§05) resolves Player/Guard pairs.
- **CharacterAnimationMapping ×4** — `AnimationTagToMontage[{Key.TagName,
  Value}]`: PlayerBase 9 rows (6 Stagger + Parried + Thiefsign Hand/Decal);
  GuardBase 14 rows (Stagger×6 + `Guard.Idle`, `Guard.Search`,
  `Guard.Attack.Ranged`, `Alert.WarnAllies.{Armed,Unarmed}`,
  `Alert.Transition`, `InSmoke`, `Stagger.Parried`); CivilianBase/GaurdHauntsable
  analogous with Civ/Hauntstable montages.

Port consumers: **none read these assets**. Functional substitutes exist for
two families only:

- Mantle height→clip: hardcoded bands in `thief_character.gd:4138-4155`
  (`<0.75→mantle_050 … ≥2.25→mantle_300`, crouch→`vault`, crest→
  `climb_to_mantle`) over `MANTLE_MOVE_SEC_BY_BAND` (`:274-284`, durations
  from `anims_meta.json` lengths, `mantle_300` corrected by authored
  `RateScale 1.5`). This **diverges** from DAM data: no `RequiredMode`/
  `RequiredSpeed` gating (Falling/Crouching/MovingOnGround/Walk vs Jog 350 vs
  Run 550 distinctions are collapsed), band edges are port-chosen metres,
  not authored `Height` rows.
- LedgeGrab: cited in comments only (`thief_character.gd:4167,4172`); hang
  behaviour gated on `_ledgeSettings.ClimbHeight.max 250cm` with an honest
  STILL_UNVERIFIED hang-offset gap (`:4172-4175` approx). `HeightRange`/
  `AutoEject`/`RootTargetOffset` semantics are not implemented.
- Tag→montage selection: `clip_for_state` (`animation_library.gd:654-670`)
  hand-maps 5 states (NEUTRAL/SUSPICIOUS/ALERTED+COMBAT/SEARCH/KNOCKED_OUT);
  the DAM `Guard.Idle`/`Guard.Search` shortened-montage rows are explicitly
  **not** used (comment `:644-653` admits the port loops AnimSet rows
  instead). PlayerBase stagger/thiefsign rows have no consumer path found.

**Closer:** wire `extract_class_assets` output into `make normalize` as a
generated `anim_maps.json`, then replace the hardcoded mantle bands and
add a tag→montage resolver; keep AnimationTagToMontage rows as data, not
transcription.

## T08-04 — `DA_AnimSetMapping_Thief*` ×6 + `DA_AnimSetTriggers_Player` — **PORT-MISSING**

Fields (quoted): `DefaultAnimSet{ObjectName,ObjectPath}` +
`AnimSetsByTag[{Key.TagName, Value}]`. All six:

| Mapping | Default | ByTag |
|---|---|---|
| CivMale | `AnimSet_CivMale_C` | `AnimSet.Disguise→CivMale` |
| GuardClub | `AnimSet_Guard_Club_C` | `Disguise→Club` |
| GuardClubLantern | `AnimSet_Guard_ClubLantern_C` | `Disguise→Guard_Club` (cross-set) |
| GuardHauntsable | `AnimSet_Guard_Hauntsable_C` | `Disguise→Hauntsable` |
| ThiefCotter | `AnimSet_ThiefCotter_Unarmed_C` | `TwoHanded→2Hand`, `Downed→DBNO`, `Disguise→Unarmed` |
| ThiefNisha | `AnimSet_ThiefNisha_Unarmed_C` | `TwoHanded→Zipwire`, `Downed→ThiefCotter_DBNO`, `Disguise→Unarmed` |

Trigger asset (single row, quoted verbatim):
`DA_AnimSetTriggers_Player.AnimSetTriggers[0] = {RequiredTag:
Condition.Negative.Downed, AnimSetTag: AnimSet.Downed, Priority: 5}`.

Port selection today: `GuardAnimationLibrary.setup(p_weapon)` accepts only
`"hauntstable"|"lantern"` else `"club"` (`animation_library.gd:560-563`) and
**ignores the skeleton's AnimSet entirely**; comments `:552-559` + mirror in
`guard_ai.gd:813-816` admit the retained approximation (ClubLantern reuses
Club table despite authored `AN_GuardEnforcer_Lantern_*` rows; Security has
none). Thief call sites always pass `"club"` (`thief_character.gd:1763,6129,
6534,6740,6860` — grep-verified), so ThiefNisha `TwoHanded→Zipwire` /
`Downed→DBNO` / `Disguise→Unarmed` switching does not exist as an AnimSet
mechanism; disguise/FP tool clips are selected by `FP_TOOL_CLIPS` role names
instead. The Downed trigger has no loader: downed presentation uses
`TP_KNOCKDOWN_CLIPS` (`knockdown_prone_3p`/`crawl_idle_3p`,
`animation_library.gd:261-270`) bound on `_enter_downed` (comment `:258-260`),
not `Condition.Negative.Downed→AnimSet.Downed` priority resolution.
`consumer_hits` = 0 files for both classes (verified).

**Closer:** generated `anim_sets.json` carrying Default+ByTag+Triggers;
`setup()` resolves by character+tags (weapon/disguise/TwoHanded/Downed) with
the GuardClubLantern cross-row preserved as data.

## T08-05 — Synced takedown `DA_SyncedAnimationData_*` ×10 — **PORT-MISSING**

Fields (quoted): `SyncedAnimationData{AnimationTypeTag, Alignment{Mode?,
AvatarScaleMode, SourceOrigin/TargetOrigin, RelativePosition,
RelativeRotation, duration, SweepWhenTeleportingToFinalPosition},
Constraints[], {bEnabled?}, {IsPlayerInvulnerableForDuration,
SnapControlRotation, SourceForceCrouchState, SetSourceMovementMode/
SourceMovementMode}, SourceActivateAbilityActions[], TargetTimelineTask,
TargetEndAbilityActions[], SourceAnimationCompleteActions[],
SourceTimelineTask}` (key sets vary per asset; all 10 sampled).

Timeline/effect actions (raw-dump `EventTimelineAction*` counts, measured):

- **Overhead ×4** (FromBehind/Front/Left/Right): `duration 0.3`,
  `ScaleWithTarget`, `MOVE_Flying`, `IsPlayerInvulnerableForDuration=true`,
  `EventTimelineActionApplyEffect` ×10 hits (2 sub-object refs incl.
  `_0`/`_1`), `EventTimelineActionRemoveEffect` on complete.
- **Directional_Behind**: `SnapControlRotation`, crouch-forced,
  `ApplyEffect` ×10; Front/Left/Right `duration 0.2`,
  `RelativePosition` 125/∓100 cm, `ApplyEffect` ×5 — **and `bEnabled=false`
  in all three shipped DAs** (Front/Left/Right only; Behind/Overhead/HelpUp/
  ShareTarget have no `bEnabled=false`). Porting them as enabled would
  fabricate shipped-disabled behaviour.
- **HelpUp**: `RelativePosition (185,-31,0)`, `Yaw 180`, `duration 0.1`,
  ends with `RaiseAlertnessLevelToAtLeast` + `TriggerVO` (no ApplyEffect in
  extracted keys; raw count 5 includes sub-object definitions — treat
  extracted-key list as authoritative: `TargetEndAbilityActions` quoted in
  producer output).
- **ShareProblematicTarget**: `Mode=SourceForward`, `(130,0,0)`, `duration
  0.1`, **zero `EventTimelineAction*` refs** (constraints/tags only).

Montage pairing (raw DAM_SyncedAnimation spot-check): PlayerBase
Directional.Behind → `AN_StealthTakedown_GuardEnforcer__Atk_Montage` /
`__Vic_Montage`; Overhead Front → `AN_TakedownOverhead_Front_Montage` /
`AN_Takedown_FallBackwards_Vic_Montage`; HelpUp → `AN_Interact_Instant_Montage`
/ `AN_Crawl_ToStand_Montage`; GuardBase HelpUp → `AN_GuardEnforcer_Revive_Montage`
/ `AN_Crawl_ToStand_Montage`.

Port: clips play, semantics don't. `TP_TAKEDOWN_CLIPS` binds 3 attacker
montages (`animation_library.gd:247-257`, primary
`AN_BlackJack_StealthTakedown__GuardEnforcer_FromBehind_Montage` which is
**not** the DAM-paired Atk clip) via `ensure_tp_takedown_atk_clip`
(`:909-934`); guard victim via `takedown_vic` rows (`:38-45` etc.) +
`guard_ai.gd:1061-1074`. Thief 3P path: `thief_character.gd:6129-6143`
(`lib.setup("club")` + `ensure_tp_takedown_atk_clip`, test
`test_m2_player.gd:668,698`). **No alignment/constraint/timeline interpreter
exists**: `grep SyncedAnimation|EventTimeline game/src` = 1 comment
(`guard_ai.gd:1061`), 1 doc (`hearing_data.gd:77`); no `Alignment.duration`
blend, no `SweepWhenTeleporting`, no invulnerability window from DA data, no
direction selection (Behind primary only), HelpUp/ShareTarget unported.
`UNUSED_MONTAGE_FAMILIES` (`animation_library.gd:246` comment) quarantines
`AN_Takedown_Fall*_Vic`/`AN_Takedown_Guard_Heavy_Front_Atk` as "NOT listed".

**Closer:** generated synced-data payload (tags/alignment/constraints/
timeline actions incl. `bEnabled`); directional selector honouring
disabled Front/Left/Right until proven enabled by shipped evidence;
ApplyEffect/RemoveEffect wired to GAS effect application, not clip choice.

## T08-06 — Skeleton ×32 / skinned `.glb` — **KEEP** (bones), curve gap noted

Census: `Skeleton total=32 dumped=29` (`extracted/census.json`). On-disk
glob finds **28** `SKEL_*.json` files (e.g. `SKEL_Base`, `SKEL_Zipwire`,
`SKEL_Default`, 25 gear/other). The 29th dumped/32nd total delta is
**not verified** (glob vs census counting; do not claim either number beyond
what's quoted here). `unparsed86.md:58` disposition `CONSUMED-GENERIC` cites
`Exporter.cs:621 MeshQueued SK_ prefix + :636 SkinnedAssetExporter; bones
ride in .glb skins (2065 .glb)` — measured today: **2,065 `.glb` under
`extracted/`**, **995 under `game/`** (Exporter source today at
`tools/tat-extract/Exporter.cs:660,691` — line numbers drifted from the
86-doc cite, class/behaviour same).

Proof bones suffice without Skeleton JSON (for retargeting):

- Sampled anim GLB `AN_Mantle_100CM.glb` (and `050CM`): JSON chunk parses to
  `nodes=169, skins=1, joints=[167], animations=1` (measured by header read).
  The skin carries the full joint list + bind poses.
- Port retarget reads rests/parents **from the GLB's Skeleton3D**, never from
  Skeleton JSON: `_read_local_rests`/`_read_parents` (`animation_library.gd:
  583-595`), `_load_source` GLTF path (`:1254-1272`), mesh side in `setup()`
  (`:564-569`). Tracks whose bone is absent from the target are dropped with
  the clip skipped if zero overlap (`:1143,1166-1168`).
- Skeleton JSON content that is **not** consumed (grep
  `loco_speed|cam_weight|AnimCurveMetaData|ReferenceSkeleton|BoneTree` over
  `game/src`+`tools/parse_*.py` = 0 hits): `SKEL_Base.json` (12 exports)
  carries `ReferenceSkeleton`/`BoneTree` (146 `BoneName` hits for mesh-space
  duplication) plus `AnimCurveMetaData` curves (`loco_speed`,
  `cam_weight_position/rotation`, `face_exp_*`, `RemainingTurnYaw`, …),
  `BlendProfile`, and sockets. `parse_collision.py:175` reads only
  `BODY_TYPES=(BodySetup, SkeletalBodySetup)`. So: **bone hierarchies are
  proven sufficient via GLB skins; anim-curve metadata (loco_speed-driven
  curve evaluation, face-exp curves, blend profiles) is a real, separate
  gap** — currently `not verified` as gameplay-relevant, not proven dead.

**Verdict KEEP** the GLB-bones path; record Skeleton-JSON curves as
STILL_UNVERIFIED (closer: curve-consumer grep in ABP dumps / `loco_speed`
curve evaluation proof) rather than deleting the JSON dumps.

## T08-07 — `anim_notify.gd` vs BP montage notifies — **REWRITE**

Port (`game/src/player/anim_notify.gd`, `AnimNotifyClock`): polls
`anims_meta.json` notify windows (via `GuardAnimationLibrary.get_notifies`,
`animation_library.gd:450-453`). Handled classes — exactly three families:

- `AnimNotifyState_CombatHitbox` (`:25`) → `windows_for`/`hit_time`/`hit_span`
  (`:62-112`), with `_Montage`→sequence fallback (`:67-68`; comment cites the
  club's 9 hitbox states on the sequence vs 0 on the `_Montage` wrapper).
- `AnimNotify_AkPlayerEvent` (`:28`) → `ak_events_for`/`arm_ak`/`poll_ak`
  (`:120-150,206-254`); BlueprintEvent-only payloads skipped, never guessed.
- `AnimNotify_Footstep_Previewable_C` / `AnimNotify_Footstep` (`:30-32`) →
  `footstep_times_for` (`:215-235`).

Production consumers (measured): `guard_ai.gd:88` preload,
`_attack_clock` armed/polled at `:938,943,945,1032` (hitbox + Ak);
`thief_character.gd:23` preload, single static use `AnimNotify.hit_time(
BLACKJACK_SWING_CLIP)` at `:7009`. Tests: `test_anim_gates.gd:23`,
`test_fxparse_effects_chain.gd:15,27`, `test_anim_native_recovery.gd:24`.
No other `arm(`/`poll(`/`poll_ak(` sites in `game/src` (grep-verified).

Unhandled shipped notify classes (counts from `anims_meta.json` clip entries,
measured; raw montage-JSON counts in parentheses where sampled):

| Class | anims_meta entries | Port handling |
|---|---|---|
| *(empty class)* | 1,734 | skipped (no class string) |
| `AnimNotify_Footstep_Previewable_C` | 1,313 | read (`footstep_times_for`) but **no production poller** found |
| `AnimNotify_AkPlayerEvent` | 205 (591+ raw hits) | guard attack only |
| `AnimNotifyState_CombatHitbox` | 95 | guard attack + thief hit_time |
| `AnimNotify_ForceControllerRotation` | 83 (177 raw) | **none** |
| `TransitionToLocomotion_C` | 45 | **none** |
| `AnimNotify_CombatAnimationEnd` | 18 | **none** |
| `AnimNotifyState_CombatMontage` | 17 (51 raw) | **none** (distinct from CombatHitbox) |
| `AnimNotifyState_WorldInteractCamera_C` | 16 | **none** |
| `AnimNotify_GameplayEvent_C` | 14 | **none** |
| `AnimNotify_CombatAnimationStart`, `CombatAutoAim`, `ToolAnimationEvent_C` | 12/11/11 | **none** |
| `AnimNotifyState_MotionWarping`, `AnimNotify_PlayMontageNotify`, `AnimNotifyState_FOVBoost_C` | 5/3/1 | **none** (FOVBoost is authored on Dash, cf. `animation_library.gd:181` comment — dropped) |

Note the raw-vs-meta divergence: raw montage JSONs carry suffixed export
names (`AnimNotify_AkPlayerEvent_0` … `_11`, 591 hits) that `parse_anim_meta`
normalises to the base class (205 entries). Any new consumer must key on the
normalised class, not raw export suffixes.

**Closer:** add clock seams for ForceControllerRotation / CombatMontage /
GameplayEvent / MotionWarping / FOVBoost with per-class consumers (guard
rotation lock, montage-section gating, dash FOV), and wire
`footstep_times_for` to a footstep audio poller or record it test-only.

## T08-08 — Ladder + steer-rate precedents — **REWRITE** (labels) / steer **KEEP**

Steer-rate downgrade — **landed and honest**. `GROUND_STEER_RATE = 14.0`
(`thief_character.gd:96-102`, read today) is labelled verbatim:
"STILL_UNVERIFIED RE gap (needs dump; was the old port-decision label —
downgraded 2026-12-11, not an expansion/never-implemented feature): no
native source yet — the BP serializes no ground-accel field and the binary
FProperty table (.rdata) confirms the fields exist but carries no defaults;
the shipped 14.0 is retained pending RE." This matches commit `18d7f9df`
("PORT_DECISION downgrade sweep … thief_character 15->0 … Verified: compile
687 broken 0"). The precedent pattern (old label struck, date, why-not-legit,
named closer) is correctly applied. **KEEP.**

Ladder precedent — **data honest, wiring absent, one label dishonest**:

- `49bc1a8e` disposition (quoted in commit body): "BlendSpace sample
  RateScale … Disposition: verified but unapplied — the port has no
  BlendSpace consumer (0/14 wired)… Closer: AnimationTree/BS1D blend consumer
  wired to BS_Ladder/BS_Pipe…" The evaluator header (`blendspace_evaluator.gd:
  9-16`) quotes the same authored rows. Honest as data provenance.
- But `grep BS_Ladder|evaluate_ladder|AN_Ladder game/src/player/thief_character.gd`
  = **0 hits**: ladder climb animation has no production blend consumer
  (evaluator is test-only, §02). "Verified but unapplied" is still the true
  state at HEAD — the precedent did not land a consumer.
- **Dishonest residue**: `UNUSED_MONTAGE_FAMILIES` (`animation_library.gd:
  317-320`) still stamps four shipped families `PORT_DECISION:` (Disguise
  `AN_Disguise_ApplySelf`, Pickpocket `AN_Pickpocket_Deploy`, Mantle/Climb
  `AN_Mantle_*CM`, SmokeBomb throw) while the adjacent prose (`:303-312`)
  admits the authored `*_Montage` rows **exist** in `anims_meta.json`
  (cited rows :3436/:18403/:19302/:20116) and reclassifies the binds as
  "STILL_UNVERIFIED until a montage-slot consumer lands
  (GAP-animation_library-2)". Under the owner rule (PORT_DECISION only for
  expansion/never-implemented), these four strings are **mislabelled shipped
  behaviour** and must be downgraded like steer-rate. The table/prose
  contradiction is the finding.

**Closer:** downgrade the four `UNUSED_MONTAGE_FAMILIES` strings to
STILL_UNVERIFIED with the GAP-animation_library-2 closer; wire BS_Ladder/
BS_Pipe into the climb driver (§02 closer) so "verified but unapplied"
actually closes.

## T08-09 — `InteractMontageMappingAsset` ×4 (field-level) — **PORT-MISSING**

Fields (quoted): `_instantInteractMontages[{Key.TagName, Value}]`,
`_fallbackInstantInteractMontage`, `_holdInteractMontages[{Key.TagName,
Value{AssetPathName, SubPathString}}]` (fallback present only on PlayerBase
and CivilianBase).

| Asset | Instant | Hold |
|---|---|---|
| `DAM_Interact_PlayerBase` | `Instant.TakeItem→AN_Interact_Grab_Montage` (fallback = same clip) | `Hold.Lockpick→AN_Interact_Loop_Montage`, `Hold.BreakDownDoor→AN_Kick_Front_L_Montage` (path contains `/Attack/unused/`), `Instant.TakeItem→Grab` (duplicate key in hold map), `Hold.Revive→Loop` |
| `DAM_Interact_CivilianBase` | `Instant.TakeItem→AN_CivMale_Interaction_Instant_Montage` (fallback = same) | `Hold.Revive→AN_CivMale_Rev projected_Montage`* (sic: `AN_CivMale_Revive_Montage`), `Hold.UseKey→AN_Interact_Loop_Montage` (Base clip on Civ asset) |
| `DAM_Interact_GuardBase` | `Instance.TriggerAlarm→AN_GuardEnforcer_Club_Alarm_Trigger_Montage` (note **`Instance.`** not `Instant.`) | `Hold.Revive→AN_GuardEnforcer_Club_Investigate_Low_Montage` (semantic mismatch: Revive tag → Investigate clip), `Hold.BreakDownDoor→…BreakDownDoor_Montage`, `Hold.UseKey→Loop` |
| `DAM_Interact_GuardHauntsable` | `Instance.TriggerAlarm→AN_Hauntstable_Alarm_Trigger_Montage` | `Hold.Revive→Investigate_Low`, `Hold.BreakDownDoor`, `Hold.UseKey` (Hauntstable/Base clips) |

(*`AN_CivMale_Revive_Montage` verbatim from producer output; line-break in
source table only.)

Notable field-level divergences a consumer must preserve, not normalise
away: `Instance.` vs `Instant.` tag spelling split (Player/Civ use
`Instant.TakeItem`; Guards use `Instance.TriggerAlarm`); PlayerBase reuses
`Instant.TakeItem` inside the **hold** map; Guard `Hold.Revive` maps to an
Investigate clip; Player `Hold.BreakDownDoor` points into an `unused/`
folder. Port consumer: **none** — `grep InteractAnimation|AN_Interact|
TakeItem game/src/player/thief_character.gd` = 0 hits; basename grep (§10)
= 0 files all four. Interact animation today is procedural/`FP_TOOL_CLIPS`
role-driven (e.g. `fairy_deploy`, `smoke_throw`), not tag-driven.

**Closer:** generated interact-map payload preserving tag spelling and
hold/instant split verbatim; resolver keyed by character class
(PlayerBase/Civilian/Guard/Hauntsable) at interact start.

## T08-10 — Montage referencer ledger — **PORT-MISSING ×40, DELETE = 0 proven**

Method (measured): for each of the 40 basenames below,
`grep -rl <basename> game/src game/tests` counted files. `tools/` producer
check: `grep DAM_|DA_AnimSetMapping|DA_SyncedAnimationData tools/parse_*.py
tools/re/offline_dump/dump2/*.py` = **0 hits** (producer keys on class names
in `extract_class_assets.py` targets, not basenames; no parse wiring).

| Family | Basenames | Files in `game/src`+`game/tests` |
|---|---|---|
| Interact ×4 | `DAM_Interact_{CivilianBase,GuardBase,GuardHauntsable,PlayerBase}` | 0,0,0,0 |
| LedgeGrab ×4 | `DAM_LedgeGrab_PlayerBase_{Mount,OnGround,Scramble,WallClimb}` | 0,0,0,0 |
| Mantle ×7 | `DAM_Mantle_PlayerBase_{Air,Climb,Move_Crouch,Move_Jog,Move_Run,Move_Walk,WallClimb}` | 0×7 |
| Synced ×4 | `DAM_SyncedAnimation_{CivilianBase,GuardBase,Hauntsable,PlayerBase}` | 0,0,0,0 |
| CharacterMapping ×4 | `DAM_CharacterAnimationMapping_{CivilianBase,GuardBase,GuardHauntsable,PlayerBase}` | 0,**2**,**2**,0 |
| AnimSetMapping ×6 | `DA_AnimSetMapping_{CivMale,GuardClub,GuardClubLantern,GuardHauntsable,ThiefCotter,ThiefNisha}` | 0×6 |
| AnimSetTriggers ×1 | `DA_AnimSetTriggers_Player` | 0 |
| SyncedData ×10 | `DA_SyncedAnimationData_{HelpUp,ShareProblematicTarget,TakedownDirectional_Behind,Front,Left,Right,TakedownOverhead_FromBehind,FromFront,FromLeft,FromRight}` (+ `_Back` probed, does not exist) | 0×10 (+0) |

The two non-zero rows are **comment-only** (verified by line):
`DAM_CharacterAnimationMapping_GuardBase`/`_GuardHauntsable` at
`animation_library.gd:553,555` and `guard_ai.gd:813,815,862` — prose citing
the DAM tags while describing the hardcoded tables. Zero code consumers
anywhere.

**Zero-consumer list (40 basenames):** all of the above except the two
comment-cited CharacterMapping names (38 strict-zero + 2 comment-only = 40
with no code consumer).

**DELETE verdict: none.** Program rule 4 requires zero-consumer grep over
`game/`+`tools/` **AND** shipped-absence proof (census/manifest) or
editor/test-only class. These assets are shipped gameplay data (all 40 in
census dumped counts; producer `missing=0`), so the absence leg **fails by
construction** — zero port consumers proves PORT-MISSING, not dead content.
Deleting the data would fail the shipped-fidelity audit. The deletable
candidates in this lane are instead *duplicate transcriptions* once the
generated payload lands: hand bands in `thief_character.gd:4138-4155` +
`MANTLE_MOVE_SEC_BY_BAND:274-284` (superseded by DAM_Mantle + anims_meta
lengths) and the `TP_TAKEDOWN_CLIPS` FromBehind-only shortcut
(`animation_library.gd:247-257`, superseded by DAM_Synced + DA alignment) —
each deletable only after its generated consumer is proven fail-pre/
pass-post.

**Closer (single lane):** wire `extract_class_assets` → generated
`anim_maps.json` (all 40 assets verbatim), add resolvers per §03–§05,§09,
then re-run this ledger expecting ≥1 code hit per basename; Swift-delete
only the two named transcriptions at that point.
