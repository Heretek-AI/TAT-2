# Agent 055 — Touch/mobile UI, performance scaling, input parity (2026-12-11)

Scope: shipped touch/mobile/performance-scaling behaviour vs the port's
`game/src/ui/mobile_touch_ui.gd`, `game/src/core/mobile_profile.gd`,
`game/src/core/perf_profile.gd`. Footage is desktop Steam 3840×2160
(`ROSTER.md:7`); every mobile-only judgement below is **inferred**, not observed.

## Shipped census (desktop Win64 build)

- **Touch is disabled in the shipped build.** `extracted/raw/TAT/Config/DefaultGame.ini:885`
  `bSupportsTouch=False` (Windows CommonInput platform settings, `:882-890`);
  `DefaultInput.ini:84` `bUseMouseForTouch=False`, `:93` `bAlwaysShowTouchInterface=False`.
  The only touch interface named is the engine default:
  `DefaultInput.ini:116` `DefaultTouchInterface=/Engine/MobileResources/HUD/DefaultVirtualJoysticks…`
  (engine content per `extracted/filelist.txt:3888-3890`, not authored TAT UI).
  All 13 `TouchInputTypeInfo` rows in `extracted/json/UI/Input/DT_UI_DefaultInputActions.json`
  (e.g. `:164-167`) have `KeyName="None"` — no authored touch bindings.
  Targeted exe string scan (no `aaa`/`-w`/Ghidra) returned only engine symbols
  (`NewTouchInterface`, `ActivateTouchInterface`, `CurrentTouchInterface`,
  `bAlwaysShowTouchInterface`, `DefaultTouchInterface`) — no TAT touch UI.
- **One mobile-scaled value exists:** `DefaultGame.ini:359` `RichTextIconMobileScale=1.100000`
  (rich-text icon scale only; the port does not consume it — its touch layout
  uses its own 720-baseline scaling, `mobile_touch_ui.gd:335`).
- **No mobile platform in the shipped build:** Android/iOS/media/location
  plugins are `Enabled:false` (`docs/PLUGIN_AUDIT.md:703`); `DefaultDeviceProfiles.ini:1-5`
  defines only `[Windows]` / `[WindowsEditor]` profiles
  (`r.SecondaryScreenPercentage.GameViewport=90`). `TAT.hpp` has no
  Touch/Android/Mobile class surface (hits are power-line/AI "touch" only).
- **Performance scaling (desktop):** 11 scalability groups × `NumLevels=4`
  (`DefaultEngine.ini:843-853`); `DefaultScalability.ini:4,15`
  `PerfIndexThresholds_ResolutionQuality="GPU 170 220 320"`,
  `PerfIndexValues_ResolutionQuality="50 67 71 75 100"` (5 values, 4 levels + Cine).
  Only `ShadowQuality@0-3/Cine`, `GlobalIlluminationQuality@0-3/Cine`,
  `ReflectionQuality@0`, `ViewDistanceQuality@0-3/Cine` sections are authored
  (`DefaultScalability.ini:17-146`); the rest resolve by engine precedence —
  **STILL_UNVERIFIED** which values the shipped build actually applied live.
- **r2wave:** `agent_055.md` is an unrelated StereoLayer/postproc slice;
  `LEDGER.md` grep for Mobile/Android/Touch/Scalability/DeviceProfile = 0 hits.
  No targeted r2 was needed beyond the exe string check above.

## Port census

- **`mobile_touch_ui.gd` (701 lines)** — floating left stick (zone 42%/28%,
  deadzone 0.15, auto-sprint ≥0.9 deflection for 0.35 s), right-side drag look,
  **14 buttons** (`primary, jump, interact, ability, tool_1..3, vision, crouch,
  map, sprint, lean_left/right, pause`), safe-area insets, charge badges.
  Every function is labelled `## Port-only: … no shipped counterpart`
  (`mobile_touch_ui.gd:49`, `:131` "wholly port-invention (T09-02)") — honest
  per AGENTS.md. Actions dispatch through the shipped input-action ids
  (`:520-524`), so action-level parity holds by construction.
- **`mobile_profile.gd` (357 lines)** — 3 invented tiers (Performance/Balanced/
  Quality): texture caps 512/1024/2048 (`:42`), mobile lights 12/24/32 (`:225-232`),
  hero shadows 1/2/4 (`:244-250`), render scale 0.7/0.85/1.0 (`:257-263`),
  LOD bias 2.5/2.0/1.5, FPS cap 30/60, rain scale 0.35/0.6/0.8, glow gating.
  All `## Port-only` (`:58` "shipped build has no mobile runtime profile function").
  Desktop path is inert (`is_mobile()` gates, `:59-60`). `tools/prepare_mobile_project.py`
  generates the Android project (Mobile renderer, ETC2/ASTC, landscape lock,
  `:166-206`) — a port expansion, not a shipped counterpart.
- **`perf_profile.gd` (664 lines)** — QA-only `--perf-*` CLI harness
  (quality/scale/scaling/lights/shadows/vsync/fov/far/occlusion/mesh-lod/dir-shadow),
  explicitly "no shipped counterpart" (`:78`); distinct from the shipped
  `PerformanceMonitor` plugin, correctly `ENGINE-INTERNAL-NO-PORT`
  (`PLUGIN_AUDIT.md:516-520`). Not a scalability port.
- **Desktop quality ladder:** settings `graphics_quality` low/medium/high
  (`settings_ui.gd:775-809`) → `WeatherProfile.quality_level()` 0/1/2
  (`weather_profile.gd:351-367`) gating volumetric/SSIL/SSR only (`:1368-1382`),
  plus a resolution-scale slider (`settings_ui.gd:686`). No producer parses
  `DefaultScalability.ini`/`DefaultEngine.ini` sg.* (`tools/parse_project_ini.py`
  grep = 0) — the shipped 4-level/Cine groups and ResolutionQuality values
  (50/67/71/75/100) are **not** reproduced 1:1; the 3-level ladder is port policy.

## Findings

1. **Mobile touch UI: no shipped counterpart to diverge from.** Shipped =
   touch unsupported + engine-default joysticks + `None` touch bindings.
   The port's cluster is wholly invented but honestly labelled Port-only;
   legitimacy rests on it being port expansion (future Android build), not
   on parity. Any behaviour claim vs "the shipped mobile game" is
   **inferred/STILL_UNVERIFIED** — no mobile build exists in evidence.
2. **Mobile performance tiers: invented values, correctly labelled.** None of
   the tier numbers anchors to shipped data (they cannot — no mobile shipped).
   Risk is only if presented as parity; in-code labels prevent that.
3. **Desktop scalability parity gap (overlaps 054/069):** shipped 11 groups ×
   4 levels + PerformanceIndex auto-thresholds vs port's 3-level
   graphics_quality + render_scale. The shipped authored sections (shadow/GI/
   view-distance CVars) have no port consumer. This is the one place where
   "performance scaling" shipped behaviour exists and is unported.
4. **Input parity: sound at the action layer.** EnhancedInput is IMPLEMENTED
   (`PLUGIN_AUDIT.md:232-242`; 91 shipping mappings / 52 `IA_*` over
   IMC_Character/Radial/MapTool, `input_actions.gd:7-9`). Touch buttons reuse
   those port ids, so no new action semantics were invented; only captions
   are `## PORT COPY` (no authored touch glyphs exist to match, since
   `bSupportsTouch=False`).
5. **PerfProfile ≠ shipped scaling.** `--perf-*` is a measurement harness;
   do not cite it as scalability parity. Its `DEFAULT_FOV=54.54` / far 4000
   (`perf_profile.gd:47-48`) is the one shipped-anchored value.

## Unknowns (STILL_UNVERIFIED)

- Whether any shipped-build code path ever displayed `DefaultVirtualJoysticks`
  (config says interface named, `bAlwaysShowTouchInterface=False`,
  `bSupportsTouch=False` — display conditions unproven). **Inferred: never.**
- Live scalability levels/CVars the shipped build resolved at runtime
  (engine precedence for unauthored groups; auto PerformanceIndex behaviour).
- `RichTextIconMobileScale=1.1` consumer behaviour on the (non-shipped) mobile path.
- All touch ergonomics (stick geometry, button radii/placement, sensitivity
  default 2.5, auto-sprint) — port-invented; no footage or dump can judge them.
- Whether the shipped exe contains dead mobile code beyond engine symbols
  (string scan only; no function-level r2 was run for this — not needed given
  `bSupportsTouch=False`).

## Method note

Read-only audit; no code changed. Sources: `ROSTER.md`, `PLUGIN_AUDIT.md`,
r2wave `INDEX.md`/`LEDGER.md`/`agent_055.md`, shipped `Config/*.ini`,
`extracted/json/UI/Input/DT_UI_DefaultInputActions.json`, `TAT.hpp` grep,
port `mobile_touch_ui.gd`/`mobile_profile.gd`/`perf_profile.gd`/
`weather_profile.gd`/`settings_ui.gd`/`input_actions.gd`,
`tools/prepare_mobile_project.py`, one targeted exe `strings` scan.
No Ghidra, no `aaa`, no `-w`; no video frames extracted (desktop footage
cannot evidence mobile behaviour).
