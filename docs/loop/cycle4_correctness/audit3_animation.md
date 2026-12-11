# C2 — Animation / Motion Completeness Audit (cycle4)

- **HEAD:** `4acab3c22161d2bd4781433b538641b4edb4e4a5` (verified live).
- **Method:** READ-ONLY. Lead machine-counts + 3/3 leaves (Leaf 1 AnimBP/blend
  census, Leaf 2 montage/root-motion/parkour, Leaf 3 NPC/camera — all returned
  in-session; Leaf 2 landed during synthesis and is fully incorporated).
- **Dirty files preserved:** `game/src/core/animation_library.gd` is modified
  (` M`, +22/−3: cycle-4 montage-census comment + B8-11 manifest-path guard at
  `:1143-1154`). Read as-is; clip tables = HEAD.
- **Architecture:** port has **no AnimBP interpreter, no AnimationTree**.
  `GuardAnimationLibrary` (`animation_library.gd:1-2`) runtime-parses GLTFs,
  manually retargets tracks bone-by-bone onto per-rig `AnimationPlayer`s, and
  plays clips by discrete role/state switches with temporal crossfades only.
  Rate control is caller-side `AnimationPlayer.speed_scale` (guard only).

## 0. Claim adjudication (machine-counted)

| Claim | Verdict | Evidence (verbatim) |
|---|---|---|
| 995 clips | **CONFIRMED** | `anims_meta.json` stats: `clips: 995, sequences: 782, montages: 213`; `anims_manifest.json` `{ok:995, total:995}`; pinned `run_tests.gd:10165-10176` |
| 213 montages | **CONFIRMED** | 214 `*Montage*` files = 213 `AnimMontage` + 1 `GA_PlayCharacterMontage` (Leaf 2 class parse); manifest `kind` census agrees |
| 50 AnimBPs | **CONFIRMED by class census** | JSON `AnimBlueprintGeneratedClass` → **50**. Filename `*AnimBP*` = 0; `ABP_*` files = 36 — undercounts (AnimSet_/ALI_/BPI_ layers lack `ABP_` prefix) |
| 13 BlendSpaces+AimOffsets | **CORRECTED → 14** | 13 `BS_*` (`Type=BlendSpace`) + 1 `AimOffset` (`AimOffsetBlendSpace`); corroborated `e2e_tier2_boundaries.gd:623` |
| Root motion 0 refs | **CONFIRMED, stronger** | 0 code consumers in `game/src` (1 comment `guard_ai.gd:64`); data present in dump flags + GLB tracks, **actively stripped** at retarget (§4) |

Producers drop AnimBPs/BlendSpaces/AimOffsets entirely (0 entries in either
manifest); only flat sequences/montages survive into the 995.

## 1. Coverage matrix (dump census → port played)

| Class | Dump census | Port played | Rate evidence |
|---|---|---|---|
| AnimSequences | 782 | ~85 library role stems (≤11 live/guard) | guard loco matched (`guard_ai.gd:1147-1152`); thief/civilian raw 1.0 (thief `speed_scale` grep = 0 hits) |
| AnimMontages | 213 | **14 played as montages** (`PLAYED_MONTAGE_LENGTHS`, probe-asserted) + 3 literal-stem roles (Dodge_F played; Overhead_Behind, Hauntstable_Search table-only) + 6 comment-only/not-fired; **190 never played as montages**, 22 of those as sequence stand-ins | raw 1.0 everywhere |
| AnimBPs (graphs) | 50 | **0 / 50 executed**; clips inside played discretely | authored `PlayRateScaleBiasClampState` = `{}` empty (sampled); sequences carry no PlayRate (authored rate = 1.0) |
| BlendSpaces | 13 | **0 / 13 wired** (0 hits any stem); 3 zipwire BS degraded to discrete switches | authored sample RateScale ignored: HitReactAdd R 0.5, Ladder/Pipe move 1.5 |
| AimOffset | 1 | **0 / 1** | — |
| Guard dump clips | 285 files | **26 / 285 (~9%)** wired | loco `clampf(planar/clip_speed,0.35,1.8)`; one-shots 1.0 |
| Civilian authored | 43 (CivFemale 0) | **0 / 43**; 2 generic `MM_Unarmed_*` stand-ins | raw 1.0 incl. flee 4.25 m/s |
| Gear ABP rigs | 9 | **1 / 9** (Zipwire) | raw 1.0 |

AnimBP owner groups (none played as graphs): base+interface 17, thief 19,
guard 4, civilian 1, gear 9. Unplayed montage families (Leaf 2, by token):
GuardEnforcer 44, Hauntstable 28, BlackJack 13, CivMale 13, Gear 8, Stagger 7,
InsultFairy 6, Mantle 6, PaperStack 6, Pickpocket 5, Takedown 5, Disguise 4,
SmokeBomb 4, Climb 3, Dart 3…

## 2. Blend wiring (0/14 computed anywhere)

`BS_Crawl` (angle/speed, 18 samples) → only `AN_Crawl_Idle` knockdown clip,
direction/speed never computed. `BS_HitReactAdd`, `BS_Slide_*` (FloorPitch),
`BS_Zipwire_Dangle`, Lyra `AimOffset` (Yaw±180/Pitch±90) → absent.
`BS_Lean` → procedural camera offset only (`thief_character.gd:2496-2505`;
library admits "lean unported" `:302`). `BS_Ladder/BS_Pipe` → single
`climb_wall` loop, vertical blend + 1.5 rate ignored. Zipwire BS family →
discrete state roles (`animation_library.gd:127-132,179-181`); aim angle and
Speed (150.4..472) never sampled. Verdict: (a) AnimationTree: none;
(b) temporal crossfade only; (c) blend params: **0/14**.

## 3. Parkour deep-dive (Leaf 2 — authored durations from `anims_meta.json`)

Authored rate = 1.0 everywhere (no PlayRate/RateScale on sequences/montages;
only BS sample rates ≠1.0, §2). **Rate mismatch = 0% wherever a clip plays.**

| Move | Authored clip + duration | Port trigger/timer | Mismatch |
|---|---|---|---|
| Mantle | `AN_Mantle_{050..300}CM` 0.75/1.0/1.167/1.75/2.25/2.583 s | `try_auto_mantle thief:3491`, angle ≤25° `:192`, ledge 0.45–4.0 m `:3562`; smoothstep over clip length (`:3664-3674`), fixed timer not anim signal | **duration 0%**; avg vert. 0.67–1.29 m/s; authored root curve replaced by smoothstep — mid-path profile UNVERIFIED |
| Vault | no vault-named clip in dump (0 hits); `AN_CrouchMantle_100` 0.9 s | crouch-mantle role `"vault"` (`thief:3646-3647` → `lib:182`) | 0% duration; sequence stand-in |
| Dash | `AN_Thief_Dash_F_Montage` 0.283 s; seq `__Move` 0.35 s (root-motion True) | `_use_dash thief:4813`; `_fp_play_action("dash") :4863` **no-ops — no dash role exists; `AN_Thief_Dash*` nowhere in game/src** | **clip never plays**; movement = invented `DASH_SPEED_BOOST 8.0 m/s × 0.2 s` (`:712-718` PORT_DECISION — `GA_Dash` dump has no Speed/Duration props; authored speed UNVERIFIED). 0.2 s timer ends 29% before clip end |
| Climb | `AN_Climb_WallToMantle_200CM` 0.983 s (≈2.03 m/s implied); Ledge_Idle 2.0 s; Ledge_ToMantle 2.0667 s | `_tick_wall_climb thief:3695`, looped `climb_wall` (`:3758`); body speed = scramble-governed 1.0 base / 1.25 Ivy / 2.5 Lattice m/s (`character_movement.json` scramble rows) | body vs clip-implied 2.03 m/s: **−51% / −38% / +23%**; clip loops every 0.983 s regardless |
| Scramble | `__In` 0.5 / `__Loop` 0.0833 / `__Out_Fall` 0.8167 s (sequences only) | no scramble clip/role in port (0 hits); scramble = climb speed window (`thief:1061`) | **clip never plays** |
| Zipwire | Crank montage 4.667 s (3 sections); Reload 4.353 s; travel seqs 0.833 s loops | crank plays TP montage looped + FP/gear loop excerpts (`thief:3092`); **travel clips never selected** — hang shows `cast_idle` (`:5830`); duration = `CT_WireCrank` 6.0 s (`:163`) | crank runs **+28.6%** vs authored; Start/Finish sections + notifies not honored (`:3079-3090`); travel anim absent |
| Fall | `MM_Unarmed_Jump_Fall_Loop` 3.0 s; `AN_Jump_100CM__InAir` 0.7 s loop | `jump_inair` loops whole airborne incl. descent (`:5836-5837`); no fall clip | §5: descent +53% (jump) / +23.7% (height drops) |
| Land | `AN_Jump_100CM__Land` 0.8 s; `MM_Unarmed_Jump_Fall_Land` 0.4 s | drop > 0.30 m (`LANDING_COALESCE_M :131`) → `jump_land` (`:1239-1245`); fire-and-forget, no impact scaling (`:5817`) | same 0.8 s recovery for 19%-slower height-drop impacts |
| Jump | `AN_Jump_100CM` 0.567 s total; InAir loop 0.7 s ≈ authored airtime 0.733 s | press/coyote/buffer → `jump_inair` (`:2695-2703`) | port airtime 1.122 s = **1.60 loops** (+53%) |

## 4. Root-motion disposition (per class — Leaf 2, definitive)

**Present in dump flags, carried in GLB, stripped by port, never consumed.**
- Dump: **414/782 sequences `bEnableRootMotion=True`** (incl. Mantle_100CM
  AnimFirstFrame-locked, Dash_F__Move, Climb_WallToMantle_200CM); per-frame
  curves not in CUE4Parse JSON.
- Extraction: GLBs verified live with 501 channels incl. root translation/
  rotation (`AN_Mantle_100CM.glb`, `AN_Thief_Dash_F__Move.glb`); `Exporter.cs`
  0 hits but tracks survive.
- Port: **stripped at retarget** (`animation_library.gd:1063` skip root
  position; `strip=true` at `:694,729,806,841,869,897` incl. all FP paths;
  `STRIP_ROOT_TRANSLATION :110`). 0 code consumers.
- Consequence: mantle trajectory = smoothstep timer (duration-exact, path
  unverified); dash/climb/scramble/zipwire travel all scripted; **dash and
  scramble clips never play at all**, so their root curves are doubly moot.

## 5. B3-01 cross-reference (NOTED — owner audit2_physics; re-verified by Leaf 2)

Authored: `JumpZVelocity 550` (`BP_Player_Base.json`), `DefaultGravityZ=-1500`
(`DefaultEngine.ini:654`) → g=15.0 m/s²: apex 5.5²/(2·15)=**1.008 m** (matches
`AN_Jump_100CM*` names), `t_apex` 0.367 s, airtime 0.733 s.
Port (`thief_character.gd:297-298`): 5.5 m/s, 9.8 m/s² → apex **1.543 m (+53.1%)**,
airtime 1.122 s (ratio 15/9.8=1.5306). Height drops: fall time ×1.237 (+23.7%),
impact velocity ×0.808 (−19.2%; 10 m: 14.0 vs 17.3 m/s). Note producer
`character_movement.json:9` itself claims `gravity_m_s2: 9.8`, contradicting
the INI — B3-01's root. Anim plays at raw 1.0; mismatch is arc-vs-clip, fix at
gravity in B3-01, not rates.

## 6. NPC legs (Leaf 3)

Dump: pawns use `ABP__CoreLyra` + AnimSets; alert tiers are escalation folder
rows, not ABP states; `ABP_Combat` authored KO states `[Down_F, Unconscious_F,
Crawling, Down_B, Unconscious_B, Prone/Supine]`. DAMs: GuardBase 14 tags
(6 directional `Stagger_*`, `WarnAllies.{Unarmed,Armed}`, `Idle/Search` shorts,
Gas, Parry, Surprised, Ranged); CivilianBase 10; Synced HelpUp `Revive→
Crawl_ToStand`, Takedown Behind.
Port: NEUTRAL/SUSPICIOUS/ALERT loco + stationary SEARCH played (real seqs);
moving SEARCH forced to `suspicious_walk` (`lib:586-591`). **MISSING:** all DAM
montages (admitted `:568-573`, grep 0), ranged anim, Light_B/C/Heavy/Stomp/
Block (only Light_A `guard_ai.gd:896-909`), HelpUp/Revive (wake = `search`
clip `:2740`), Alarm_Trigger, directional KO (fallback 90° tween). Civilian:
**0/43 authored clips**; DOWNED = upright generic idle (`civilian_npc.gd:300`,
wrong pose vs authored prone situp), COWER = generic idle, flee = generic walk
unscaled. Disguise NPC-side: no anim swap (viewcone integrity only).
Zero-consumer guard groups: directional loco 134, search 43, idle 17,
react/callout 16, combat 12, interact 11, damage/KO/revive 9, drowsy 8.

## 7. Camera legs (Leaf 3)

- **Head-bob:** dump = `DA_CameraBob_Config.json` curves only (LR/UD/Roll unit
  curves; **no amplitude scalars recoverable**, consumer undumped,
  `unparsed86.md:65`). Port: camera never bobs; FP-rig sine substitute
  (`thief:2756` phase 9.0/6.5; `:6943-6953` amp 0.012/0.022/0.008/0.003, roll
  0.008 rad invented); Puddle/Sliding suppression absent. Siblings
  Dip/Lag/PitchOffset: 0 consumers.
- **VelocityFOV:** **FAITHFUL** (`thief:2677-2681`: `clampf((v−350)/350)`,
  `5·pow(t,1.5)`, lerp `delta·10`) vs native+CDO settlement (5.0/350/700/1.5/10.0;
  `appendix_re_extracts.md:163-236`, `missing107.md` CONSUMED-VIA-OTHER-PATH ✓).
- **Dead const:** `CAMERA_FOV_SPRINT:157` (+4.0°) unread at runtime but pinned
  by `test_m2_player.gd:98,104` — stale expectation vs live ramp (~+2.0° @ sprint).
- Unmodeled: SimpleFOV path, `CS_CombatHit`/`CS_HeavyStrike` shakes (0 hits).

## 8. Findings (C2-NN)

| ID | Sev | Finding |
|---|---|---|
| C2-01 | P1 | 0/50 AnimBPs executed; producers drop AnimBP/BS/AO entirely. Graph logic silently absent; only hand-mapped clips survive. (§0-1) |
| C2-02 | P1 | 0/14 blend assets wired; authored BS rates 1.5/0.5 ignored; slide/hit-react/dangle/lean-additive/aim-offset absent as anim. (§2) |
| C2-03 | P1 | Montages **14/213 played** (3 more table-only, 6 explicitly not fired); 190 never played, 22 as seq stand-ins. Slots/sections/notifies (3594) unconsumed. (§1) |
| C2-04 | P1 | **Dash clip never plays** (`_fp_play_action("dash")` no-ops, no role); invented 8.0 m/s × 0.2 s; authored speed UNVERIFIED from dump (GA_Dash exposes none). Scramble clips likewise never play. (§3) |
| C2-05 | P2 | Root motion: 414/782 seqs flagged, GLB-carried, **stripped at retarget**, 0 consumers. Mantle path = smoothstep (mid-path UNVERIFIED). (§4) |
| C2-06 | P2 | Rate split: guard loco matched; thief/civilian raw 1.0. Seq authored rate is 1.0 so mismatch=0% where played; climb desync is body-vs-clip (−51%/−38%/+23%), crank +28.6% duration. (§3) |
| C2-07 | P1 | Guard DAM montage layer + directional KO + Revive/HelpUp missing; coverage 26/285 (~9%). (§6) |
| C2-08 | P1 | Civilian authored 0/43; DOWNED pose wrong (upright idle `:300`). (§6) |
| C2-09 | P2 | Gear rigs 1/9 bound; zipwire travel/dangle anims never selected. (§1-3) |
| C2-10 | P2 | CameraBob curves unused; invented FP-rig amplitudes; suppression tags absent. Don't fabricate authored amplitude. (§7) |
| C2-11 | P2 | Stale pin: `test_m2_player.gd:98,104` asserts dead `CAMERA_FOV_SPRINT` +4.0 vs live ramp. Delete const, repin. (§7) |
| C2-12 | P2 | B3-01 interaction: arcs +53%/impacts −19% vs clip-authored 15.0 m/s² arc; producer meta itself wrong (`character_movement.json:9`). Fix at gravity. (§5) |
| C2-13 | P3 | Silent NPC fallbacks (`guard_ai.gd:885-887`, `civilian_npc.gd:760-762`) vs loud thief warnings — missing NPC anims invisible. |
| C2-14 | P3 | SimpleFOV + camera shakes unmodeled. |
| C2-15 | info | Corrections: blend assets = 14 not 13; 50 AnimBPs true only by class census; "0 root-motion refs" verified but understates (stripped, not absent). |

## 9. UNVERIFIED (explicit, with closers)

1. Authored dash speed/duration — absent from GA_Dash/BP_Dash_Tool dumps;
   closer: GA_Dash bytecode/native RE (cf. `05_player_gadgets.md:6`).
2. Mantle mid-trajectory vs authored root curve — closer: extract GLB root
   channels for `AN_Mantle_*` and compare to smoothstep profile.
3. CameraBob authored amplitude/frequency — unit curves only in dump; closer:
   dump the BP_CameraBob consumer asset (NEEDS-PRODUCER, `unparsed86.md:65`).
4. Per-clip played-count beyond role tables (runtime vs table presence) —
   closer: `probe_montages.gd` / `test_anim_gates.gd` census runs (not run here; read-only audit).

No UNVERIFIED-pending sections remain: all three leaves returned and are
incorporated above.
