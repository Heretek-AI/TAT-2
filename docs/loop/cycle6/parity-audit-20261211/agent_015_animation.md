# Agent 015 — Animation states, locomotion blends, root motion (2026-12-11)

Scope: shipped animation state machines / locomotion blending / root-motion
behaviour vs the Godot port. Owner-approved sources per `ROSTER.md:5-10`.
Targeted r2 was **not** re-run: the existing r2wave shards already cover the
native machinery in scope (see §5), and no new VA claim was needed.

## 1. Census (measured this audit)

| Surface | Count | Evidence |
|---|---:|---|
| Generated clips | 995 (782 sequences + 213 montages) | `game/data/generated/anims_meta.json` (`clips`), agrees with `anims_manifest.json` entries=995 |
| Clips with `root_motion=true` | 414, all sequences | anims_meta census; consumed nowhere except data (see F5) |
| Montages authoring `blend_in_s` / `blend_out_s` | 99 / 60 (38 author 0.0 in) | anims_meta census |
| Montages authoring non-1.0 `rate_scale` | 2 (`AN_Mantle_300CM_Montage` 1.5; placeholder 0.35) | anims_meta census; port tables at `animation_library.gd:337-348` |
| Blendspaces | 14, identical name sets in both producers | `anims_meta.json["blendspaces"]` + `anim_maps.json["blendspaces"]`: AimOffset + BS_Crawl, BS_HitReactAdd, BS_Ladder, BS_Lean, BS_Pipe, BS_Slide_In/Loop/Out, BS_Zipwire_Cast/Dangle/Travel/Travel_Start/WalkJog |
| Blendspace kinds | 1 AimOffsetBlendSpace, 8 BlendSpace, 5 BlendSpace1D | `anim_maps.json["counts"]` |
| Shipped AnimBlueprints | 27 ABP JSONs | `extracted/json/Art/Animation/**/ABP*.json` (Base 7 + Layers 5 + Guard 1 + Thief 11 + ThiefCotter 1 + ThiefNisha ABPL 1 + Dyn 2) |
| Notify census over 995 clips | 1,313 `Footstep_Previewable_C`, 8 `Footstep`, 205 `AkPlayerEvent`, 95 `CombatHitbox`, 45 `ForceControllerRotation`, 5 `MotionWarping`, 1 `FOVBoost`, 1,734 empty-class entries | anims_meta `notifies[]` class counter (18 distinct classes) |

Key clip lengths: guard neutral walk 3.3 s (root_motion), suspicious walk
2.2 s, club alert run 0.667 s, lantern alert run `__F` 1.467 s; 1P walk
0.967 s / sprint 0.633 s / crouch 0.9 s (all root_motion unauthored);
dash montage 0.283 s (blend_out 0.1); zombie… mantle-300 montage 2.583 s
(rate 1.5, blend_in 0.1 / out 0.5); blackjack dodge 1.0 s (blend_out 0.2).

## 2. Shipped structure (what the dumps actually contain)

- **State machines live in AnimBlueprints, not clips.** `ABP__CoreLyra.json`
  carries Idle/Move/Jump(Start/Air/Land/Apex)/Pivot/Start/Stop/Cycle states
  (20 unique named states) with `CrossfadeDuration` concentrated at 0.2 s
  (44×; also 0.25×4, 0.15×2, 0.1, 0.5, 0.75, 1.0). `ABP_LayersTemplate_Player`
  adds Idle/IdleBreak/StanceTransition/TurnInPlace/PivotA/B/Air/Land/Stop
  (Crossfade 0.2×12, 0.4×3, 0.15–0.5 spread). `ABP_Climb` (Scramble/Pipe/Ledge/
  JumpL/R/U/D), `ABP_Combat` (Down_F/B, Prone/Supine, Crawling, Unconscious),
  `ABP_Zipwire`, `ABP_Slide`, `ABP_HitReact` follow the same pattern.
- **Locomotion blending is BlendSpacePlayer-driven in CoreLyra** (17
  BlendSpacePlayer nodes there; Layers templates carry BlendListByBool ×16
  + ApplyAdditive ×28 instead). No guard/thief locomotion BlendSpace asset
  exists in the 14 blendspaces — speed variation in shipped ABPs is
  graph-side, and its exact node wiring is `STILL_UNVERIFIED` from dumps.
- **Root motion is per-sequence authored** (`bEnableRootMotion`, 414 rows)
  and replicated natively: CharacterMovement registration carries
  `AnimRootMotionTranslationScale` + `RepRootMotion`
  (r2wave agent_047, `0x1434f0700`). `ATATCharacterBase` also authors
  `_staggerRootMotionMultiplier` (`TAT.hpp:4759`); `ATATCharacterAIBase`
  owns `_motionWarpingComponent` (`TAT.hpp:4696`) plus `_idleMontages` /
  `_searchMontages` maps (`TAT.hpp:4694-4695`). `UTATAnimInstance`
  (`TAT.hpp:8424`) is the instance class; anim-set switching is data
  (`UTATAnimSetMapping` `TAT.hpp:8433`, `UTATCharacterAnimationMappingAsset`
  `TAT.hpp:8717`).
- **MotionWarping is rare and mostly empty:** exactly 5 montages carry an
  `AnimNotifyState_MotionWarping` on `RootMotionModifier_SkewWarp`; only
  `AN_Climb_Ledge_Idle_Montage` authors provider/transform/easing
  (Static, (0,-40,185), CubicInOut), the other four author only
  `WarpTargetName` (`animation_library.gd:112-138`, cites verified).
- **Stride/Orientation warping** node params are authored identically
  across all 4 layer templates (stride threshold 10 cm/s, blend-in 0.2;
  orientation target_time 0.8, thresholds 90°/45°) — carried verbatim at
  `animation_library.gd:179-255`.

## 3. Port structure (consumer-verified by grep)

- **Guard:** discrete role clips via `clip_for_state`
  (`animation_library.gd:1298-1312`) → `anim_player.play(key, 0.25)`
  (`guard_ai.gd:980`); attack 0.15 (`:1007`), slip/takedown-victim 0.2
  (`:1147`, `:1172`). Foot-slide is compensated by playback-rate scaling
  `clamp(planar/clip_speed, 0.35, 1.8)` lerped at `delta*8`
  (`guard_ai.gd:1275-1292`; authored clip speeds 1.24/2.5/7.6 m/s at
  `:73-86`). Authored CombatHitbox + AkPlayerEvent windows are polled and
  fired (`guard_ai.gd:1017-1029`, `:1099-1123`).
- **Thief FP:** hand-written role selector `_select_fp_anim_role`
  (`thief_character.gd:6977-7050`) over ~40 FP_TOOL_CLIPS roles; blends are
  a single fixed `FP_ANIM_BLEND = 0.2` (`:38`, `:7094`), action plays use
  0.08 (`:6973`). Only `mantle_300` deviates on rate (1.5,
  `animation_library.gd:346-348`), reset on every play (`thief:7093`).
- **Thief 3P:** crank / takedown-attacker / knockdown / combat clips are
  wired (`thief:1880`, `:6495`, `:7257`) but are sequence stand-ins — the
  library itself lists mantle/climb/dodge montage families as
  STILL_UNVERIFIED sequence plays (`animation_library.gd:448-471`).
- **Civilians:** 5 discrete roles, fixed 0.3 blend (`civilian_npc.gd:839`),
  walk/flee root-stripped (`:506-509`).
- **Root-motion rule:** strip `root` POSITION track only for guard
  walk/suspicious/run (`animation_library.gd:111`) and always for FP 1P;
  3P traversal/combat keep root tracks (`:1155-1166` comment, `:1675-1676`).
  The authored `root_motion` flag itself is never consulted at runtime.
- **Notify clock:** `AnimNotifyClock` (`anim_notify.gd`) resolves
  `_Montage`→sequence fallback (`:73-81`) — correct vs dumps (hitboxes live
  on sequences). Guard attack is the only live combat consumer found.

## 4. Findings

- **F1 (high) Blendspace evaluator is dead code.** `BlendspaceEvaluator`
  (`game/src/core/anim/blendspace_evaluator.gd`) has **zero callers** in
  `game/src` or `tools` (grep-verified this audit). All 14 authored
  blendspaces — AimOffset (Yaw −180..180/Pitch −90..90, interpolation_time
  0.2, the only meta-authored temporal value), BS_Zipwire_*,
  BS_Crawl, BS_Lean, slides, ladder/pipe — are never evaluated live.
  Locomotion everywhere is discrete clip switching. The evaluator's own
  grid/outside-hull laws are labelled derivations (`:45-52`), so even
  wiring it as-is would not be 1:1 without native bodies.
- **F2 (high) No shipped ABP state machine is ported.** The 27 ABPs'
  states/transitions (CoreLyra Idle/Move/Jump/Pivot…, Layers Stance/
  TurnInPlace…, Climb/Combat/Zipwire/Slide/HitReact) are approximated by
  three hand-written selectors (guard alertness→role, thief FP role match,
  civilian mode). Pivot/turn-in-place, stance transitions, jump-start/
  air/land sequencing, and additive hit-react layers have no port
  counterpart; transitions are `AnimationPlayer.play(name, fixed_blend)`.
- **F3 (medium) Fixed crossfades replace authored ones.** Port blends are
  constants (FP 0.2, guard 0.25/0.15/0.2, civ 0.3, FP action 0.08) while
  shipped transitions vary 0.1–1.0 s (dominant 0.2) and 99 montages author
  `blend_in_s` (38 of them 0.0 = hard cut — e.g. blackjack slashes/dodges).
  The port cut its `clip_blend` accessor as dead (`animation_library.gd:892-894`),
  so authored montage blend windows are silently dropped.
- **F4 (medium) Guard rate-scaling substitutes for speed blending.**
  `guard_ai.gd:1287-1292` scales playback by scripted/clip speed clamped
  [0.35, 1.8]. This is a port derivation with no shipped counterpart
  (shipped speed response is graph-side BlendSpace/rate logic,
  STILL_UNVERIFIED which). It prevents foot-slide but changes stride
  frequency vs shipped footage at off-nominal speeds.
- **F5 (medium) Root motion handling is a strip rule, not the shipped
  system.** `AnimRootMotionTranslationScale`/`RepRootMotion` replication
  (agent_047) and `_staggerRootMotionMultiplier` (`TAT.hpp:4759`) have no
  port model. 3P traversal clips keep authored root tracks while thief
  displacement is scripted — possible double displacement is
  `STILL_UNVERIFIED` (needs a runtime probe; no evidence in scope either
  way). FP/guard stripping itself matches scripted-velocity design.
- **F6 (medium) Warping is data-only.** `motion_warp_evaluation` always
  returns STILL_UNVERIFIED (`animation_library.gd:828-837`),
  `animation_warping_evaluation` likewise (`:867-883`), `poll_warp`
  (`anim_notify.gd:283-284`) never applies displacement. Zero consumers
  outside the library (grep-verified). Ledge-grab/alarm/idle warp rows are
  carried verbatim but inert — correct honesty, zero parity.
- **F7 (low) FP moving threshold is invented.** 0.5 m/s idle↔loco switch
  (`thief:7062-7065`) is self-flagged STILL_UNVERIFIED; shipped DAM gates
  are 350/550 cm/s. Crouch transitions (`AN_Stand_ToCrouch` 1.0 s,
  `AN_Crouch_ToStand` 0.967 s, both in meta) are never selected — FP snaps
  idle→crouch clips under the 0.2 crossfade.
- **F8 (low) Footstep notifies have no live consumer.** 1,321 authored
  footstep notifies exist; `footstep_times_for` (`anim_notify.gd:240-261`)
  has no caller in thief/guard/civilian (grep-verified). Footstep audio
  timing therefore does not derive from clip contacts in the port.
  Thief preloads `AnimNotify` (`thief:23`) but no `windows_for`/`ak_events_for`
  call site exists in `thief_character.gd` (grep-verified); guard attack is
  the sole live notify consumer.
- **F9 (info) What matches:** producer agreement (995/995 clips, 14/14
  blendspaces name-identical across both parsers); montage→sequence notify
  fallback; FP rate hygiene (mantle_300 1.5 applied/reset,
  `animation_library.gd:346-348` + `thief:7093`); guard attack/slip/KO
  speed_scale reset to 1.0 (`guard_ai.gd:1006`, `:1146`, `:1171`, `:1250`);
  explicit STILL_UNVERIFIED labelling on every warp stub.

## 5. r2 evidence relied on (existing shards; no new r2 run)

- agent_041: AnimGraphRuntime describe family + `UKismetAnimationLibrary`
  ctor `0x142e26d60` (`"%s<W:%.1f%%> %s"` recipe, 50 functions).
- agent_046: Engine Animation slice — `AnimNode_StateMachine` describe
  `0x1433d8c10`, SequencePlayer property accessors (`bLoopAnimation`
  `0x1433da710`), compression-format enum `0x143386d40`.
- agent_047: CharacterMovement replicated-property registration
  `0x1434f0700` incl. `AnimRootMotionTranslationScale`, `RepRootMotion`.
- agent_070: IKRig/ContextualAnimation + `UTATGameplayAbility_DispatchMeleeAttack`
  delegate binders (`0x144ea8e60`, `0x144efa250`) — native montage-interrupt
  binding exists in shipping but has no port counterpart (see F2/F3).

None of these shards dump an ABP transition-rule body or a BlendSpace
evaluation body; those remain the native unknowns below.

## 6. Footage review (3840×2160@60, 2255.75 s; frames in
`/tmp/opencode/parity-audit/agent_015/`)

Method note: full-file decode was CPU-starved (parallel audit agents);
evidence is `sheet30.jpg` (30 s tiles), sparse seeks `s*.jpg`, and 2 fps
bursts `burst470/1070/1430.jpg` (6 s each). Timestamps below are seek
offsets in the source MP4.

- **07:50–07:56 (burst470):** FP zipwire raised in cast-idle hold for
  ~4.5 s with no visible pose pop at 2 fps sampling; weapon lowers at
  ~07:55.5–07:56. Consistent with the port's sustained CastIdle logic
  (`thief:6988`, `:7007-7009`); sub-0.5 s blend timing is **not resolvable**
  at this sampling — STILL_UNVERIFIED vs port's fixed 0.2 crossfade.
- **17:50–17:56 (burst1070):** unarmed FP hands (idle pose) while walking
  and unlocking a gate; no dedicated interact arm animation visible, gate
  swings open under idle hands. Port FP selector (unarmed_idle/walk,
  `thief:7047-7050`) behaves the same way at this fidelity.
- **08:00 (s480):** a guard is visible distant/center-street against a wall;
  gait cycle and any walk→alert blend are below resolution at 640 px —
  guard transition timing **cannot be confirmed or denied** from footage.
- **18:00 (s1080):** guard silhouette backlit in a doorway (stance/alert
  pose only; legs occluded by contrast).
- **12:00 / 30:00 (s720, s1800):** map overlay fills the frame — no
  character animation visible. **23:50 (burst1430):** vault interior +
  turret prop; player body off-frame.

Net: footage corroborates FP idle/cast-idle stability and the absence of
blend pops at coarse sampling, but provides **no usable evidence** on guard
locomotion blends, stride/root-motion magnitudes, or transition durations.
Those stay dump-derived (ABP CrossfadeDuration census in §2) — which is
itself an argument that F2/F3 cannot be closed from footage alone.

## 7. Unknowns (STILL_UNVERIFIED)

1. Native ABP transition-rule bodies (when CoreLyra/Layers states fire) —
   not in dumps, not in r2wave shards; port selectors are approximations.
2. Shipped BlendSpacePlayer evaluation law for grid rows
   (`interpolate_using_grid` assets: BS_Crawl, BS_Zipwire_WalkJog,
   slides, travel) — port evaluator's bilinear law is a labelled
   derivation and currently dead code (F1).
3. `URootMotionModifier_SkewWarp` displacement maths and
   Stride/OrientationWarping per-frame evaluation (engine-internal).
4. `AnimRootMotionTranslationScale` shipped value and whether 3P port
   root tracks double-apply against scripted velocity (F5).
5. Which shipped graph node drives guard speed response (BlendSpacePlayer
   vs rate) — determines whether F4's rate-scaling is even directionally
   right.
6. Footage-resolvable transition timing for any guard state change
   (sampling/resolution limits, §6).
