# Agent 069 — performance, draw calls, shader compile, hitches (2026-12-11)

Scope authority: `ROSTER.md:87`. Read-only; targeted r2 only (one `af`+`pd` batch,
`timeout 120 r2 -q -e scr.color=0`, no `aaa`/`-w`/Ghidra). Binary
`TAT-Win64-Shipping.exe` (157 MiB, base `0x140000000`) and the 3840×2160/60 fps
footage (2255.75 s, 135,345 frames per ffprobe) inspected; frames extracted only
under `/tmp/opencode/parity-audit/agent_069/`.

## Shipped census (authoritative sources first)

- **Scalability groups, 11 × 4 levels:** `extracted/raw/TAT/Config/DefaultEngine.ini:843-853`
  sets `sg.{ViewDistance,AntiAliasing,Shadow,GlobalIllumination,Reflection,PostProcess,Texture,Effects,Foliage,Shading,Landscape}Quality.NumLevels=4`.
  `DefaultScalability.ini` (146 lines) overrides only `[ShadowQuality@N]`,
  `[GlobalIlluminationQuality@N]`, `[ReflectionQuality@0]`, `[ViewDistanceQuality@N]`
  (`r.ViewDistanceScale` 0.6/0.7/0.8/1.0); all other groups fall back to engine
  defaults. Auto-benchmark thresholds authored:
  `PerfIndexThresholds_*="GPU 170 220 320"` (ViewDistance/Effects use `Min`),
  `PerfIndexValues_ResolutionQuality="50 67 71 75 100"`.
- **Renderer base:** `DefaultEngine.ini` RendererSettings — `r.Lumen.HardwareRayTracing=True`,
  `r.Shadow.Virtual.Enable=1`, `r.VirtualTextures=True`, `r.ReflectionMethod=1`
  (Lumen), `r.DynamicGlobalIlluminationMethod=1`, `r.SkinCache.CompileShaders=True`,
  `r.GenerateMeshDistanceFields=True`. Windows DeviceProfile:
  `r.SecondaryScreenPercentage.GameViewport=90` (`DefaultDeviceProfiles.ini`).
- **r2 anchors (re-verified this session unless credited):**
  `0x144f6ff80` sg.* CVar registration block — `pd` shows paired
  `sg.ResolutionQuality`/`resolutionQuality`, `sg.ViewDistanceQuality`, `sg.ShadowQuality`,
  `sg.PostProcessQuality`, `sg.TextureQuality` … via CVar singleton `[0x14937e3d0]`
  (corroborates agent_071).
  Draw/dispatch stats formatter `0x142adb880` ("%u %s %u prims %u verts", agent_038).
  FPS-chart + hitch-bucket + hitch-statistics dumps `0x1435421c0` / `0x143542b50` /
  `0x143542c40` (agent_047) — shipped hitch *instrumentation* exists (cheat/Stat dump lane).
  `r.ForceAllCoresForShaderCompiling` CVar ctor `0x140e84590` (agent_013) — async
  multi-worker shader compile is engine-supported. CVar-name census (agent_012):
  `r.Lumen` ×264, `r.Shadow` ×137, `r.Nanite` ×122, `r.ShaderPipelineCache` ×34
  (PSO precache machinery present). This agent's own r2 slice `0x144d07214–0x144e24e66`
  (`docs/loop/cycle5/r2wave/agent_069.md`) is Pragma SDK glue — **no perf body there**;
  an honest negative, not a gap.
- **PerfTest maps ship:** `*_Perf` levels carry named `BP_PerfTest_Camera` actors
  (superclass `OSEPerformanceTestCameraActor`): FTUE ×12, Guildhall ×27, OldManor ×31
  named viewpoints (`extracted/json/Maps/*/*_Perf.json`). The port loads none of
  them — `grep PerfTest game/src tools/` returns nothing; no `_Perf` `.tatlevel`
  is generated or loaded.

## Port findings

1. **Desktop quality ladder ≠ shipped scalability (structural gap, not a bug).**
   Shipped = 11 independent `sg.*` groups × 4 levels + GPU-benchmark auto-pick
   (`PerfIndex*`). Port = one 3-step `graphics_quality` (`weather_profile.gd:351-366`,
   `settings_ui.gd:16-17,47`) driving only: SSIL/SDFGI gate at level ≥2
   (`weather_profile.gd:510-521,1485`), SSR steps 48 vs 24 (`:1576-1577`), and the
   (disabled) volumetric-fog gate (`:1382-1401`). It does **not** drive shadow
   resolution/distance, texture cap (desktop fixed 1024 px,
   `mobile_profile.gd:75-78`), LOD bias (1.0 desktop, `:267-276`), view-distance
   scale, or effects quality. `render_scale` (0.6–1.0, `settings_ui.gd:28-30`)
   is a separate slider, force-reset to 1.0 on any preset pick (`:498-504`);
   `save_system.gd:472` clamps it to [0.6, 1.0]. No auto-benchmark and no
   `r.SecondaryScreenPercentage=90` equivalent. Shipped `sg.ResolutionQuality`
   50–100% has no port counterpart beyond the manual slider.
2. **QA-only perf harness is correctly labeled Port-only, but is not parity.**
   `perf_profile.gd` (664 lines, every function `## Port-only:`) parses
   `--perf-{quality,scale,scaling,lights,shadows,vsync,fov,far,occlusion,mesh-lod,dir-shadow,shadow-splits,shadow-max-distance}`,
   fail-closed, logs effective values (`PERF_CONFIG`/`PERF_SHADOW`).
   Defaults anchored to shipped lens: FOV 54.54 (UE 85 hFOV→vFOV), far 4000
   (`:43-48`); shipped shadow defaults 4-split PSSM / 80 m (`:57-63`, matches
   `project.godot:49`). `config_mismatches()` (`:422-485`) verifies requested ==
   live before measurement — good QA hygiene, zero shipped-behaviour claim.
   `docs/PLUGIN_AUDIT.md:107,519` correctly dispositions `PerformanceMonitor`
   as ENGINE-INTERNAL-NO-PORT and `perf_profile` as a different harness.
3. **Mobile profile is Port-only with no shipped counterpart** (shipped Win64
   desktop only; `DefaultDeviceProfiles.ini` has Windows profiles, no mobile).
   `mobile_profile.gd` tiers (lights 12/24/32, hero shadows 1/2/4, scale
   0.7/0.85/1.0, texture caps 512/1024/2048) are invented port policy and are
   labeled as such (`:58` ff.). Desktop defaults: 193-light budget (owner raise,
   `:18-27`), 6 hero shadows. `apply_runtime()`/`apply_environment()` early-out
   on desktop (`:313-339`) — no shipped-play cost.
4. **Draw-call structure (measured, gate log):** Guildhall `PERF_CENSUS`
   (`build/gate-profile/.../godot.log`): 66,477 instances, **12,889 surface
   draws**, 6,987 chunk nodes (32 m cells, `level_loader.gd:336-343`), 3,933
   MultiMesh + 3,335 plain instances, 203 lights vs budget 193, 8 shadow lights
   vs hero budget 6, occluders 768 = `MAX_OCCLUDERS` cap exactly
   (`level_loader.gd:355`), 30,857 collision shapes, periphery 13,446 instances /
   6,524 draws. Cell-merge prototype is **off by default**
   (`MERGE_OPAQUE_SHADERS=[]`, `:414-417`; env-gated `TAT2_MERGE_CELLS`), so the
   12.9k surface-draw count is the shipped-play number for this harness.
   Census-vs-budget deltas (203>193, 8>6) are STILL_UNVERIFIED — the census
   counts placed lights, the budget caps loader-created ones; needs a targeted
   read of `_perf_census` before claiming an overrun.
5. **Shader compile / first-use hitches:** shipped build compiles shaders on
   worker threads (`r.ForceAllCoresForShaderCompiling`, PSO-cache CVar family
   ×34, `r.SkinCache.CompileShaders=True`). Port: 16 `.gdshader` files
   (1,537 lines total; largest `tat_sky` 355, `tat_landscape` 185, `tat_beam` 168),
   12 `preload` sites — Godot compiles at first material use; **no warmup/precompile
   path exists** (`grep warmup/precompile` over `game/src` = no hits; only
   `auto_exposure_meter.gd:219` *reports* a compute-shader compile error, it does
   not warm gameplay shaders). `ShaderMaterial.new()` per effect site
   (`vfx_manager.gd`, `weather_visuals.gd`, `xray_overlay.gd`) multiplies
   first-use stalls. This is a port-only hitch source with no shipped analogue
   to match — disposition as port QA/perf work, not a parity defect.
6. **VFX cost:** `vfx_manager.gd` mixes `CPUParticles3D` (sparks ×3 sites,
   `:137,271,1336`) with `GPUParticles3D` smoke layers (`:980`); level Niagara is
   MultiMesh + distance culler with authored per-system cull distances
   (`level_niagara_culler.gd`, producer `cull_distance_m` from
   `SystemScalabilitySettings` — the one place shipped EffectsQuality scaling
   survives into the port). `niagara_event_bridge.gd` counts `no_culler_misses`
   instead of silently dropping — honest.
7. **Hitch instrumentation:** port `flight_recorder.gd` (opt-in, env/arg-gated,
   true no-op when disabled) samples fps+draws+prims at 10 Hz — the functional
   analogue of shipped `0x143542c40`, correctly Port-only. No committed
   `PERF_CENSUS`/`PERF_CONFIG` run logs beyond the gate-profile log above.

## Footage (qualitative only)

`ffprobe`: 3840×2160, 60/1 fps, 2255.75 s. Frame at 00:30
(`/tmp/opencode/parity-audit/agent_069/f_30.jpg`) is the mission-prep map table —
interior practical-lit scene, no stall evidence in a still. **Frame pacing is
STILL_UNVERIFIED quantitatively:** a 60 fps compositor capture cannot prove or
refute in-engine hitches without per-frame timing analysis, which was not
measured here; do not cite this footage for FPS claims in either direction.

## Unknowns (STILL_UNVERIFIED)

- Shipped live draw-call/prim counts and hitch rates at each `sg.*` level —
  no capture with `stat` overlay in evidence; only the formatter/dump code exists.
- Whether the shipped game enables PSO precache at boot/level-load
  (`r.ShaderPipelineCache` family registered; invocation sites not RE'd here).
- Port light/shadow census overruns (203 vs 193, 8 vs 6) — definition mismatch
  suspected, unproven.
- True per-level shipped resolution-scale values for groups other than
  ResolutionQuality (engine defaults not in the extracted INIs).
- Footage frame-pacing numbers (see above) — requires frame-time extraction,
  out of qualitative scope.

## Verdict

No faked parity found: every port perf surface (`perf_profile`, `mobile_profile`,
`flight_recorder`, chunk/merge/cull constants) is labeled Port-only or carries
an explicit anchor to a shipped value (FOV/far/shadow defaults). The real gaps
are (a) the 11-group × 4-level shipped scalability system collapses to a
3-step ladder driving 3 effects, with no auto-benchmark; (b) `*_Perf` test
viewpoints ship but are never loaded by the port; (c) first-use shader-compile
hitches have no warmup path. Items (a)–(c) are port-expansion/perf work, not
mislabelled shipped behaviour.
