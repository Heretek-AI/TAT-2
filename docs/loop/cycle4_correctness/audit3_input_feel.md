# Cycle-4 audit 3 — Input feel + camera numbers (C3, Depth-1 lead)

- HEAD `4acab3c22161d2bd4781433b538641b4edb4e4a5` (verified `git rev-parse HEAD`);
  dirty tree preserved; read-only audit except §6 fixes landed test-first.
- Scope: **feel/numbers** beyond B2's structural `audit2_input.md` (B2-22/B2-23/
  B2-31/B2-32 receipts re-verified live below, not re-litigated). Fleet: C3 lead
  + 3 leaves (look/camera — returned in full and lead-re-verified; action
  semantics — outstanding at write time, §5; device/rebind — outstanding, §5).
- Ground truth: `game/data/generated/{gameplay/input_actions.json,
  tables/UI/Settings/*, tables/Gameplay/Input/Character/*, gameplay/
  abilities_runtime.json}`, `extracted/json/**`,
  `extracted/raw/TAT/Config/DefaultGame.ini`, `docs/audit_line_by_line/05_*`,
  `docs/loop/dump2/missing107.md`, B3 receipts in `audit2_physics.md`.

## 1. Look feel (measured mismatches)

| Constant | Port (file:line) | Authored (file:line) | Verdict |
|---|---|---|---|
| Mouse base rad/px | `0.0025` `input_actions.gd:151` (comment `:146-150` admits "unit bridge, NOT authored"); stale export `0.0024` `thief_character.gd:299` | **NO RECEIPT** — no rad/px scalar in dumps/ini; uncited `0.07 deg/count × FOVScale/tan(halfFOV)` chain `input_actions.gd:148`. If 0.07° accepted: 0.001222 rad, port Normal `0.0028125` = 2.30× | **FINDING (invented base).** Closer: measured rad/px vs Steam at matched FOV (RE-H-08) |
| 5-step sensitivity ladders | `input_actions.gd:155-157` `[0.5,0.75,1,1.5,2]` / pad `[…1.25…]` | `DefaultGame.ini:484-486` identical | ✅ EXACT (fallback path) |
| Sensitivity curves applied | evenly-spaced sampling `input_actions.gd:378-394` → `0.2/0.6625/1.125/1.5625/2.0` | Curves `(0,0.2),(1,1.125),(2,2.0)` `tables/UI/Settings/{Mouse,Gamepad}LookSensitivityCurve.json`; ini wiring `DefaultGame.ini:896-897` | ⚠️ PARTIAL: no authored step→x mapping in dump; evenly-spaced vs curve-at-ini-x `[0.6625,0.8938,1.125,1.5625,2.0]` differ at steps 0–2, agree Normal/Fast/VeryFast. Closer: `TATEnhancedInputModifierMouseLookSensitivity` native dump |
| Mouse smoothing + FOVScaling | raw `event.relative × mouse_sens` `thief_character.gd:1659-1664` | Modifiers `OSEEnhancedInputMouseSmooth`, `FOVScaling` on `IA_LookMouseKeyboard` `input_actions.json:709` (properties `{}`) | 🔴 DROPPED modifiers; magnitudes NO RECEIPT. Closer: native dump of both modifier classes. Do not invent |
| Pad look speed / deadzone | `90/52` deg/s `input_actions.gd:42-43`; `0.12/0.98` axial `:39-40`, `_axi_deadzone` `thief_character.gd:1872-1881` | `OSEInputModifierGamepadLookSpeed(90,52)`, `DeadZone(0.12,0.98,Axial)` `input_actions.json:1318` | ✅ EXACT (B2 clean area re-verified) |
| Gamepad edge acceleration | Reader only `input_actions.gd:1017-1029`, **0 production callers** (test-only `test_input.gd:239-249`); `_tick_gamepad_look:1848-1867` never accumulates seconds-at-edge | `edge_threshold 0.95` + `Curve_GamepadLookEdgeBoost (0,1.0)→(0.4,1.5)` `input_actions.json:1318`, `tables/Gameplay/Input/Character/Curve_GamepadLookEdgeBoost.json` | 🔴 MISMATCH (data-ready, consumer absent). **Fix spec:** track continuous ≥0.95 seconds in `_tick_gamepad_look`, multiply stick by `gamepad_look_edge_boost(mag,secs)`; drive tick in test, not only reader |
| Move stick response curve | scalar `gamepad_move_scale` only `thief_character.gd:2596-2602`; adapter never carries curve modifier on row | `OSEInputModifierResponseCurveAbsolute → Curve_GamepadMoveThumbstickResponse (0,0),(0.25,0.1),(0.5,0.2),(1,1)` `input_actions.json:618` + curve table | 🔴 MISMATCH: at 50% deflection authored output **0.2** vs port ~0.44 post-deadzone. Fix spec: producer carries modifier → sample after deadzone rescale, before move scale |
| Invert axes | mouse `invert_y:412,1643,1661`; pad `gamepad_look_invert:423,1606,1863`, both settings-wired | `MouseInvertYAxis`/`GamepadInvertYAxis` widgets `BPUI_Settings_General.json:108,134`; modifiers `input_actions.json:709,1318` | ✅ EXACT existence/wiring; authored defaults NO RECEIPT (toggle state not serialised) |
| Dead settings keys | `gamepad_sensitivity=0.0025` `save_system.gd:500` (no reader); `touch_sensitivity=2.5` `:504` (touch look reuses `mouse_sens` `thief_character.gd:2369-2380`, never reads it); stored `mouse_sensitivity 0.0025` `:477` rewritten live to `0.0028125` | Live authored keys are step-name strings `save_system.gd:515-517` | ⚠️ Hygiene: dead keys + stale `0.0024` export mislead audits |

## 2. Camera feel

| Constant | Port | Authored | Verdict |
|---|---|---|---|
| Base FOV | `54.54°V` @16:9 `thief_character.gd:41-42,156`; VM lock `85.0` `:43` | `FirstPersonFieldOfView 85.0, Scale 0.5` `BP_Player_Base.json:9839-9840`; ini `FieldOfView=85` `DefaultGame.ini:637` | ✅ EXACT (85H→54.54V recomputed) |
| FOV slider range | V `50–105` `thief_character.gd:158-159` (= H79.3–133.3) | H `80–100 step 1` `BPUI_Settings_Video.json:250-254` (= V50.53–67.67) | 🔴 RANGE MISMATCH: port allows H133 vs authored max H100. Fix: clamp V `50.53–67.67` or store horizontal |
| Pitch clamp | symmetric `±80°` at **3 sites**: mouse `thief_character.gd:1660-1664`, pad `:1865-1867`, touch `:2378-2382` | `ViewPitchMin=-75, ViewPitchMax=85` `DefaultGame.ini:637` (`_playerParams`, both OSECameraSettings sections) | 🔴 **FIXED §6-A**: port allowed 5° extra down, 5° less up |
| Velocity FOV | `5·pow(clamp01((v−350)/350),1.5)`, lerp `δ·10` `thief_character.gd:2671-2681`; dead `CAMERA_FOV_SPRINT=+4` `:157` (0 production readers) | Native defaults amount 5, VMin 200→CDO 350, VMax 700, Ramp 1.5, Interp 10 (`docs/audit_line_by_line/appendix_re_extracts.md:163-236`, RE only); `docs/loop/dump2/missing107.md:10` CONSUMED-VIA-OTHER-PATH; units (deg vs fraction) NO RECEIPT (`_fresh_closure_08.md:39`) | ⚠️ PARTIAL: constants match native-RE, unit semantics unverified; ±4 sprint FOV is superseded shape — delete dead const. Closer: decompile `UOSECameraUtils` bodies |
| Head bob | invented sines: freq `6.5/9.0` rad/s `:2756`, amps `0.012/0.022/0.008/0.003` `:6943-6949`, breathe `sin(t·1.6)·0.004`, roll `cos(phase·0.5)·0.008` `:6953`; `reduced_camera_bounce` stored `:1611-1612` but **never applied** | `DA_CameraBob_Config.json`: `LeftRightCurve` (−1,0,1,0,−1 keys), `UpDownCurve`, `RollCurve`, `DisabledGameplayTags=[Status.Puddle.Slippery, Status.Sliding]`; lag configs `InterpolateSpeed 10` | 🔴 **MISMATCH — curves unconsumed, bob fully invented.** Grep `CameraBob\|LeftRightCurve\|UpDownCurve\|RollCurve` in `game/src` = 0; no producer (dump2 census NEEDS-PRODUCER). Curve→offset amplitude scale NO RECEIPT → **BLOCKER-BOB §6-C** (spec only, no invented wiring) |
| Dip / lag / pitch-offset layer | absent (0 hits) | `DA_CameraDip_Config` DipCurve `(0,0),(0.2,−0.95),(0.63,−0.12),(1,0)`; `DA_PitchOffset_Config`; `DA_RotationLag_Config LagScale 0.5` (`extracted/json/Character/Player/ProceduralCamera/`) | ⚠️ UNCONSUMED authored layer; driving gameplay events NO RECEIPT |
| Camera collision/shoulder | `SpringArm3D spring_length=0.0` `:1565-1568` | none found (FP `CameraParentXfm` attach); `ShouldSmoothWorldZPosition=True, MaxOffset 50, WorldZSpeed 20` `DefaultGame.ini:637` | ⚠️ Shoulder: NO RECEIPT either side (porter framing is PORT_DECISION-safe for FP). WorldZ smoothing unmodelled — minor mismatch, ini receipt exists |
| Spectate/downed cam | FOV `62.0`, back `3.2`+up `1.9`, orbit `3.8`, clamp `−35..65` `:1435,1443,1652-1655` | `BP_TATSpectatorPawn.json` bare pawn, no camera props | ⚠️ NO RECEIPT (KF-framed). Closer: native `TATSpectatorPawn` props or Steam capture |
| Takedown cam | FOV `62.0`, `−fwd·2.8+side·0.9+up·0.9` `:6177,6193` | no takedown-camera asset in dump | ⚠️ NO RECEIPT |
| Prep/ponder (telescope) | FOV `13.0` `mission_controller.gd:3241` (comment admits no cooked FOV) | no authored FOV on telescope component | ⚠️ NO RECEIPT, honestly labelled PORT_DECISION. Closer: KF05 measurement |

## 3. Action feel numbers (lead-verified; leaf pending §5)

| Constant | Port | Authored | Verdict |
|---|---|---|---|
| Dash duration/speed | `0.2 s / 8.0 m/s` `thief_character.gd:717-718` labelled PORT_DECISION | NO RECEIPT in `GA_Dash.json`/`BP_Dash_Tool`/`DT_GearMetadata` (graph internals not dumped) — `05_player_gadgets.md:37` | ⚠️ Invented, honestly labelled. Closer: GA ubergraph dump or footage measurement |
| Dash cooldown | single `10.0` via `_authored_dash_cooldown():4798-4810` → `GE_Dash_Cooldown_C` | **Split exists in dump:** base `10.0` (`GE_Dash_Cooldown.json` DurationMagnitude), `GE_Dash_Cooldown_Short 5.0` (`…_Short.json`), `GE_Dash_Cooldown_Long` inherits base (no own duration); `GA_Dash_C` has `ApplyShortCooldown`/`ApplyLongCooldown` functions; runtime table carries both GEs (`abilities_runtime.json`: `GE_Dash_Cooldown_C 10.0`, `GE_Dash_Cooldown_Short_C 5.0`). **Trigger condition (when short vs long applies) is NOT in the JSON** (function bodies/graph undumped; `05:37` "Recover … short-cooldown trigger from graph/footage") | ⚠️ Constants dump-proven, **selection rule NO RECEIPT → BLOCKER-DASH §6-B**: landing a guessed trigger would invent semantics. Port always-long is the conservative half of authored behaviour |
| Dash fall immunity | awarded (`set_meta fall_immunity` `:4836`) | `ApplyFallImmunity` function in `GA_Dash` | ✅ (post-Wave-3; `05:37` pre-fix note stale) |
| Dodge duration | `0.3` `thief_character.gd:742` | `GA_Traversal_Dodge.json DodgeDuration 0.3`; `BackstepDuration 0.2` also authored | ✅ duration exact; backstep variant **?** — port has no backstep branch located (UNVERIFIED-pending leaf) |
| Dodge cooldown/distance | `1.0 s / 3.0 m` (flat 10 m/s `:4918`) `:743-744` | NO RECEIPT (leaf-verified): GA CDO authors only Duration/BackstepDuration/Tolerance (`GA_Traversal_Dodge.json:1026-1028`); no `*Dodge*Cooldown*` GE exists; `Curve_Dodge` (0→0.75 s linear) generated but **unconsumed** | 🔴 INVENTED (P1): distance/cooldown + flat velocity ignores authored curve shape. Closer: dodge ubergraph/native code |
| Backstep variant | always 0.3 s/3.0 m `:4901-4921` | `BackstepDuration 0.2` (`:1027`), `IsBackstep` local | 🔴 WRONG for backstep (33% shorter authored); also no-move-input dodge allowed `:4908` vs authored `ActivationRequiresMoveInput=true` (dash gates it `:4834`, dodge doesn't) |
| Shift/L3 tap-vs-hold | `DODGE_SPRINT_HOLD_SEC 0.25` `:735` (≠ authored Hold 0.2); dodge deferred to release, sprint polls during window | all dodge/run triggers `null` (B2-24 lead-verified) | ⚠️ Invented disambiguation stands (B2-24); echo aggravator B2-20 (`:1791-1807` resets tap on OS repeat) |
| Coyote / jump buffer | `0.10 / 0.10` `:642-643`; buffer arms on `velocity.y != 0.0` `:2690` (effectively always airborne) | NO RECEIPT — `audit2_physics.md` B3-05 P1: invented PORT_DECISION | 🔴 stands; fix needs authored traversal-buffer receipt (CharMoveComp jump buffering is engine-side, none in dumps) |
| Sprint FOV | velocity ramp (§2) | "+4 sprint" brief claim: superseded — authored is VelocityFOV ramp; port dead `CAMERA_FOV_SPRINT` remains | ⚠️ cleanup only |
| Sprint speed/drain | `5.4` any-direction `:295,2633`; drain `absf×0.65` `:2657` | `SprintSpeedIncrementBase/Forward 90` (`BP_Player_Base.json:10686-7`); generated sum assumes addition (`character_movement.json`); `CT_Stamina Sprint −5.0` ✓, 0.65 coeff rests on port comment | ⚠️ PARTIAL (B3-03): forward-only semantics unproven — strafe/back sprint may over-speed. Closer: native CharMoveComp |
| Jump | `5.5 :297` instant set; gravity `9.8 :298` | `JumpZVelocity 550` ✓ value; `DefaultGravityZ=-1500` INI (B3-01) | ⚠️ VALUE OK, ARC WRONG (B3-01/B3-07, physics lead owns) |
| Lean | offset `0.45`, roll `0.14`, rate `delta*10 :73-75,2503` | NO RECEIPT (GA_Lean CDOs tags/montages only); authored In clip 0.667 s vs port ~0.1 s τ (~6× faster); pad lean authored LB-chord, port raw axis | 🔴 INVENTED feel (P2) |
| Crouch | toggle press `:1699`, rates `delta*10` | speeds/capsule ✓ (`MaxWalkSpeedCrouched 180`); `CrouchHold` toggle-vs-hold NO RECEIPT | ⚠️ semantics invented (B2-26 stands) |
| Mantle/vault windows | trigger `(jump held OR wish>0.1)` tick `:2750`; trace probes/bands `:3507-3567`; durations by band `:242-251` | limits `_mantleSettings 400cm/25°`, ledge max 250 (`BP_Player_Base.json:10689,10712`) — values match but **hardcoded copies, generated JSON unread** (B3-15); clip lengths ✓ vs `anims_meta.json`; auto-trigger GE-tag authored (`GE_Traversal_AutoMantle 0.3 s` tag) vs port walk-in invention; "Vault" mechanism absent (crouch-mantle role only) | ⚠️ contract broken + trigger invented (P2); crest grace `0.12 :258` unauthored (admitted) |
| Interact hold | `HOLD_INTERACT_SEC 0.45` `:152` gates every [HOLD] verb | NO RECEIPT (IA_Interact trigger None; DT styles glyph-only) | 🔴 INVENTED (P1 feel). Closer: GA_Interact threshold dump / Steam measure |
| Steal holds | authored times via `loot_item.gd:341-352`, `maxf(base,0.5)` floor | DT_LootInfo 0.3/1.0/3.0/4.0 s ✓ | ⚠️ base verified; 0.5 floor invented (stretches minor 0.3) |
| Health hold | `1.0 s` `world_pickup.gd:165` | `BP_Health_Pickup InteractDuration 1.0` ✓ | ✅ EXACT |
| Lockpick rhythm | HUD sweep/sections data-driven `hud.gd:6057-6145`; cancel 200 cm; jam delay/damage data | `GA_Lockpick` (cancel 200, early-unlock 0.1, jam delay 0.5, CT damage 5/10/20/40); `DA_LockpickMinigameVariations` tracks 1.2–3.0 s | ✅ rhythm verified. ⚠️ strike window widened **symmetrically** ±0.1 vs authored *Early*-only threshold (port interpretation); Lv5/6 jam 80/160 doubling inferred (labelled); no-HUD fallback `swinging_door.gd:1070-1088` rhythm-less (test-only path, flag) |
| Zipwire/crank | min `0.5 :162`, duration CT curve `:171`, range `20 m :160`, winch `0.35`, grace `0.25`, standoff `0.6` | `GA_Hotwire_Crank MinimumCrankTime 0.5` ✓; `CT_WireCrank 6→4 s` by rank (port rank-0 only, upgrades unreachable); `CT_WireLength` 10–16 m **unread** vs port 20 m trace (B3-17); shaping cluster NO RECEIPT | ⚠️ core verified; reach + shaping invented (P1 reach) |
| Fairy/sap holds | fairy `0.5 :178`; sap delay `0.3 :186` | `GA_Pickpocket_AcquireTarget RequiredHoldDuration 0.5` ✓; sap admitted pacing invention | ✅ fairy exact; sap labelled |
| Steer in air | `14.0×AIR_CONTROL(0.5)` `:2706` | `AirControl 0.5` ✓ value | ⚠️ value proven, application invented (B3-08) |

## 4. Device / rebind feel (lead spot-checks; leaf pending §5)

- **Haptics/rumble: ZERO implementation.** `grep rumble|vibrat|haptic|force_feedback` over `game/src` = 0 hits (lead-run). Authored side UNVERIFIED-pending leaf (no `FForceFeedbackEffect`/`PlayForceFeedback` receipt located yet — may genuinely not exist in authored game; absence either side = clean, presence authored-only = finding).
- Device switch: any joypad motion flips glyphs pad-ward with no strength deadzone (B2-15g); boot KB unconditional.
- Chord feel: LB `Hold(0.2)` dropped, pad lean engages ~0.2 s early (B2-06/B2-28 — stands).
- Rebind persistence/schema: stands per B2-29/B2-30 (written-not-read schema; load-time conflicts unsanitised).

## 5. UNVERIFIED-pending (outstanding leaves at write time)

- **Action-semantics leaf**: RETURNED in full (static only, no Godot run);
  folded into §3. Lead spot-re-verified: dodge 0.3/backstep 0.2 in
  `GA_Traversal_Dodge.json`, dash GE durations, fairy 0.5. Remaining
  leaf claims (lean anim lengths, CT_WireLength unread) trusted as
  file:line-cited static reads, runtime feel NOT VERIFIED.
- **Device/rebind leaf** (authored haptics receipt search, capture/LB feel,
  latency path): NOT RETURNED. Haptics authored-side verdict stays OPEN.

## 6. Fixes landed this cycle (test-first, RED→GREEN quoted in final report)

### 6-A. Pitch clamp −75/+85 (INI-receipted)
Authored `ViewPitchMin=-75, ViewPitchMax=85` (`DefaultGame.ini:637`).
Port clamped symmetric `±80°` at mouse/pad/touch sites. Fix: shared
`PITCH_MIN_RAD/PITCH_MAX_RAD` constants citing INI:637, all three sites.
Regression test in `game/tests/test_input.gd` player-gate section drives the
real look paths (mouse-motion event via `add_look_pixel_delta`-equivalent
public hook + pad tick clamp) asserting asymmetric limits.

### 6-B. Dash cooldown split — BLOCKER-DASH (not landed)
Dump proves constants (base 10.0 / short 5.0 / long inherits base) and that
`GA_Dash_C` selects via `ApplyShortCooldown`/`ApplyLongCooldown`, but the
**selection condition lives in undumped ubergraph bytecode**. Landing either
branch unconditionally would invent authored semantics. Closer: GA_Dash
ubergraph dump (dump2 goto/bytecode) or Steam footage of short-vs-long
trigger (e.g. successful-hit vs whiff). Until then single-long (10.0) is the
documented conservative behaviour; `05_player_gadgets.md:37` tracks it.

### 6-C. Bob curves — BLOCKER-BOB (spec only, no invented wiring)
Authored `DA_CameraBob_Config` curves exist in `extracted/json` but (a) no
generated-table producer row exists, (b) the curve→metres/degrees amplitude
scale is not serialised anywhere located, (c) `DisabledGameplayTags`
(slippery/sliding) need a status-tag consumer. Wiring sines→curves with a
guessed amplitude would replace one invention with another. Spec to close:
producer `tools/parse_camera_bob.py` → `camera_bob.json` (3 curves + tags);
consumer samples curves by stride phase, applies `reduced_camera_bounce`
gate; amplitude receipt still required from a native/BP dump of the bob
component's scale properties before numbers can be authored.

## 7. Constants-without-receipt census (input-adjacent, portable-ready)

Invented & labelled PORT_DECISION in code (acceptable, tracked): dash
duration/speed/noise, coyote/buffer 0.10, bob sines, spectate/takedown/
telescope framing, mouse rad/px base (labelled, but value unmeasured).
Invented & **unlabelled** (findings): pitch ±80 (fixed §6-A), FOV slider
`50–105` range, dead `CAMERA_FOV_SPRINT`, stale `mouse_sens 0.0024` export,
dead `gamepad_sensitivity`/`touch_sensitivity` keys, held-Shift micro-sprint
during dodge-tap window (B2-24 consequence).
