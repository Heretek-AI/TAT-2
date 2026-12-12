# Agent 014 — Camera, lean/roll, FOV, shake, aim offsets

Scope read: ROSTER, r2wave INDEX/LEDGER + shards 064/086, `TAT.hpp`,
`extracted/json/Camera/`, `Character/Player/BP_Player_Base.json`,
`Character/Player/ProceduralCamera/*` (5 DA), `Core/BP_TATPlayerCameraMgr.json`,
`Gameplay/Combat/CameraShakes/*` (2), `Gameplay/Traversal/Lean/*`,
`Art/Animation/.../AimOffset.json`, `DefaultGame.ini`, `DefaultGameUserSettings.ini`,
`game/src/player/thief_character.gd`, `settings_ui/save_system/input_actions`,
`main_menu.gd`, `mission_controller.gd`, generated `character_movement/anim_maps/input_actions.json`.
Footage frames (3840×2160) in `/tmp/opencode/parity-audit/agent_014/`: t240,t300,t360,t480,t600,t720,t1020,t1200,t1500,t1800,t2100.
No targeted r2 run was needed: r2wave shard 064 already tables
`OSECameraParams` lazy-getter `0x144780d00` and `OSECameraSettings`
registration `0x144780e50` (string-evidenced, symbol low); native
VelocityFOV body remains `STILL_UNVERIFIED` (port states this at
`thief_character.gd:3316-3318`; strings.txt has `GetFOVBoostSettings`/
`SetFOVBoostSettings`/`FOVBoostSettings` only).

## Census (counted in tree)

- Camera assets: 1 BP modifier (`BP_CameraModifier_VelocityFOV`), 5 procedural
  DA configs (Bob/Dip/LocationLag/PitchOffset/RotationLag), 2 combat shake
  assets, 1 PlayerCameraMgr CDO, 1 3P camera actor BP.
- Shipped 1P chain on `BP_Player_Base`: `OSECameraComponent` (attached to
  `CameraParentXfm`) + 5 `UTATFirstPersonViewModifier_*` instances
  (CameraBob, Dip, LocationLag-as-MeshLag, PitchOffset, RotationLag), each
  pointing at its DA config; `TAT.hpp:9776-9813` confirms the class family
  (`BP_CalculateCameraModifier` on the BlueprintBase at :9780-9784).
- Port runtime consumers found: `thief_character.gd` (FP cam, lean, VM shader,
  takedown cam), `main_menu.gd` (menu cine cam), `mission_controller.gd`
  (telescope/world-interact cams), `ose_renderer.gd:31-32` (FOV poll),
  `perf_profile.gd:47` (`DEFAULT_FOV 54.54`). No `game/src/viewer/` exists.

## Findings

### FOV (base) — MATCH at 16:9, slider range WRONG
- Authored: `DefaultGame.ini:637` `_playerParams FieldOfView=85`;
  `DefaultGameUserSettings.ini:13` `FOV=85`; `BP_Player_Base`[112]
  `OSECameraComponent.FirstPersonFieldOfView=85.0, FirstPersonScale=0.5`.
- Port world cam: 85° horizontal → 54.54° vertical @16:9
  (`thief_character.gd:39-47,185`), VM lock stays 85 (`FP_VM_FOV_DEG`).
  Footage (t480 street, t600 interior) shows wide world framing with a
  large viewmodel, consistent in kind; no numeric angle can be read off stills.
- **Mismatch:** shipped settings slider is `ValueRange 80–100, step 1`
  (`extracted/json/UI/Settings/BPUI_Settings_Video.json` FOV widget), i.e.
  ≈50.6–67.7° vertical @16:9. Port slider is 50–105 **vertical**
  (`settings_ui.gd:23-24`; `thief_character.gd:187-188`), so its top end is
  far beyond authored max (105°v ≈ 133°h). One-time legacy migration
  75→54.54 exists (`save_system.gd:60-61,1279-1294`).

### Velocity FOV boost — PARTIAL, constants unproven
- Only `FOVBoostSettings.VelocityMin=350.0` is serialized
  (`extracted/json/Camera/BP_CameraModifier_VelocityFOV.json:34-36`;
  generated `character_movement.json: velocity_fov_min_cm_s 350.0`).
- Port binds VelocityMin from data but hardcodes amount 5°, max 700 cm/s,
  ramp 1.5, interp 10 ("native defaults, not in CDO dump",
  `thief_character.gd:498-510,3309-3326`). At sprint 540 cm/s that yields
  ≈+2.0°. Vs footage: **STILL_UNVERIFIED** (no sprint/walk pair in sampled
  stills to measure).

### Pitch limits — MATCH
- `PITCH_MIN/MAX = -75°/+85°` (`thief_character.gd:183-184`) =
  `DefaultGame.ini:637 ViewPitchMin/ViewPitchMax`. Applied in mouse
  (`:2137-2139`), downed (`:2124-2129`) and gamepad (`:2968-2970`) paths.

### Lean / roll — WRONG MODEL (camera-only vs montage+GAS)
- Shipped: `GA_Lean_Left/Right` play `AN_Lean{L,R}_Montage`
  (In→Loop→Out, plus crouch variants and ToStand/ToCrouch sections;
  `GA_Lean_Base` CDO: `ActivationOwnedTags=Status.Leaning +
  AbilitiesDisabled/InteractionDisabled/ToolEquippingDisabled`,
  blocked by `Condition.Negative`, `MovementMode.Custom.Mantle`).
- Port: head `x=lean*0.45 m`, roll `-lean*0.14 rad` (≈8°), lerp `delta*10`,
  wall-ray factor over 0.6 m (`thief_character.gd:80-82,3110-3120,4775-4795`).
  The 0.45/0.14 constants carry no `## Steam:` anchor; helper is labelled
  "Port-only". No tags, no montage, no crouch variant, no mantle block.
  `animation_library.gd:468` itself notes "lean unported".
  Footage: no unambiguous Q/E lean frame in sampled stills →
 lean magnitude **STILL_UNVERIFIED** visually.

### Procedural camera (bob/dip/lag/pitch-offset) — MISSING as world-camera system
- Shipped DA curves exist (Bob LeftRight/UpDown/Roll 5/5/6 keys; Dip curve
  −0.95 @0.20 s; RotationLag LagScale 0.5, InterpSpeed 10, curves;
  LocationLag InterpSpeed 10 only; PitchOffset curves with knee at
  −12.03°). Scalar fields in `TAT.hpp` (Bob scales/play-rate/sprint
  threshold, Dip Z/Pitch scales, PitchOffset scales, LocationLag
  LagScale/MaxLagDelta/Tilt*) are **absent from the DA dumps** (exporter
  omission or engine-default) → shipped numeric values STILL_UNVERIFIED.
- Port implements none of the 5 modifiers (grep: only anim_maps counts and
  `parse_class_assets.py` name list). Instead a sine "FP bob" moves only
  `fp_rig` (viewmodel arms/tool), amp 0.003–0.022 by gait, roll
  `cos(phase*0.5)*0.008 rad` (`thief_character.gd:8145-8158`). World camera
  gets no bob/dip/lag. `ReducedCameraBounce=False` authored
  (`DefaultGameUserSettings.ini:3`); port scales only that FP-rig bob ×0.5
  (`input_actions.gd` `fp_bob_amplitude`) — factor unanchored.
- Footage: t240 (04:00) shows heavy roll while on a wall/lattice looking up;
  t300 (05:00) horizon level on rooftop; t2100 (35:00) near-full red wall in
  climb pose. Consistent with shipped wall-climb camera behaviour
  (`character_movement.json` surface_wall_climb look-towards scalars,
  enable_camera_auto_turn=false for Ivy), which the port does not reproduce.
  Exact roll angle: **STILL_UNVERIFIED**.

### Shake — MISSING authored assets; substitute punch only
- `BP_TATPlayerCameraMgr` CDO `DefaultModifiers=[CameraShake,
  OSECameraModifier_SimpleFOV]`. Assets: `CS_CombatHit` (0.2 s, blend
  0.05/0.05, Loc Y/Z amp 12, freq 5) and `CS_HeavyStrike` (0.3 s, blend-out
  0.1, single-instance, Loc Y/Z amp 40, freq 10, Y=Perlin).
- Port consumes neither: only a blackjack punch tween (pitch −4°, roll +2°,
  0.08 s in / 0.14 s out, `thief_character.gd:6448-6459`) and a takedown cam
  at fov 62 (`:1893,7356`). Dip entry point exists shipped
  (`BP_Player_Base` `Dip(Speed,Strength)` + `PlayDip` call) but neither
  caller values nor port equivalent were found → dip trigger STILL_UNVERIFIED.

### Aim offsets — DATA PRESENT, NOT EVALUATED
- `AimOffsetBlendSpace`: 15 samples, yaw −180…180 / pitch −90…90,
  `InterpolationTime 0.2`, mesh-space rotation offsets. Generated
  `anim_maps.json` carries samples/params faithfully (and
  `blendspace_evaluator.gd:18,26` documents laws).
- But `BlendspaceEvaluator` has **zero callers** in `game/src` (grep: only
  its own file) → no runtime aim-offset evaluation for 1P/3P body.
  `thief_character.gd` "aim" hits are aim-assist/wire targeting, not AO.

### Other camera consumers
- Menu cine cam: authored 76.758°h → 48.03°v @16:9 correctly converted
  (`main_menu.gd:52-57`), but sway `sin*0.08 m` added port-side with no anchor.
- Telescope/world-interact cams exist port-side (`mission_controller.gd:202,
  1945,3407` notes no cooked UE FOV); shipped values not re-verified here.

## Unknowns (STILL_UNVERIFIED)

1. Native `FOVBoostSettings` fields beyond VelocityMin; SimpleFOV modifier values.
2. Bob/Dip/LocationLag/PitchOffset scalar scales (absent from DA dumps).
3. Dip caller Speed/Strength values; lean montage root-motion/magnitude; lean tutorial video content.
4. Footage-measured FOV/lean/bob angles (stills only; no sprint/lean A-B pair sampled).
5. `CameraParentXfm` authored offset vs port `head` rig (not compared numerically).
