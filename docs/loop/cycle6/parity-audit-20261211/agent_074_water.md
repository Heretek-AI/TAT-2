# Agent 074 — Water / wet streets / reflections / SSR substitutes (2026-12-11)

Scope per `ROSTER.md:92`. Sources: r2wave `INDEX.md`/`LEDGER.md` (fleet 100/100,
509,492 `.pdata` begins) + shards 011/036/071/090, shipping-exe `strings.txt`
(`/tmp/opencode/r2wave/strings.txt`), CXX dumps, `extracted/json` landscape/
material/weather dumps, port consumers in `game/src`, footage frames in
`/tmp/opencode/parity-audit/agent_074/` (2255.75 s, 3840×2160 source).
No Ghidra; one targeted r2 attempt (agent_036 `RenderWaterInfo` pdf) was killed
by a server restart and is **not** counted as evidence.

## Census

| Surface | Evidence | Port consumer |
|---|---|---|
| Landscape layers | `Guildhall_Landscape.json`: `Landscape_0/1` on `MI_Landscape`; layers Visibility, CobbleA/B, GrassA, GroundA, **Puddle**, RockTileA (e.g. `23623–23749`) | `tat_landscape.gdshader` + `level_loader.gd:11672–11685` binds Puddle/GroundWet channels |
| Landscape master params | `M_Landscape.json:31,56,105`: `PuddleEdgeSharpness`, `Disable Rain Puddles on Surface`, `Reduce Cavity Wetness`, `Wetness Range - Low/High`, `PuddleSettings`, `RippleSettings`; per-layer calls to `MF_Landscape_RainPuddles`+`MF_FlipBook` (×6+), `MF_Puddle:1419`, `MF_GroundWet:1615` | Partial — see Findings F2 |
| MI_Landscape values | `MI_Landscape.json`: WetnessRange 0–1; GroundA Rough×0.7 Spec×0.32; CobbleA 1.2/0.32; CobbleB 1.1/1.5; GrassA 1.0/0.05; `RefractionDepthBias 0` | Not read per-layer by port shader |
| Weather wetness | `BP_WeatherPreset_*.json`: Gloomy/HeavyRain Rain/Ground/Camera = 1/1/1; BloodMoon Rain 10, Ground 1; DenseFog Ground 0.5; Stormy 1/0.5/0.5; MidnightClear Ground 0.5; Base 0/0/0. `MPC_WeatherParameters.json:13,18,43`; `FTATWeatherParameterNames` FNames `TAT.hpp:4233–4234` | `weather_profile.gd:1214–1233` accessors; lens-rain only for CameraWetness |
| Dynamic puddles (gameplay) | `ATATPuddleCluster` `TAT.hpp:5824` (Size 0x5A8): `PuddleMaxHealth@0x2B8`, weather-loss map by tag `@0x2D0`, angle loss `@0x320`, `PuddleDecalMaterial@0x368` + Health/WeatherDamage/AngleDamage/SpawnTime/Random param names, Niagara params; `FTATPuddleState` 0x98 (Box+MIDecal+Decal+Niagara); `FTATPuddleProjectionTraceParams:2239`. r2 shard 071: overlap-binding routine `0x144fe0e10` | `slip_puddle.gd` (MagicSlime cluster only) |
| Water materials | `materials.json` (1632 keys): Water 14, Puddle 5, Landscape 2, Reflection 0 — incl. `M_Decal_Puddle`, `M_Puddle/_Inst/_Inst2/_Wine`, `M_WaterStylized`, `MI_WaterTest_Inst` | `M_Decal_Puddle` special-cased `level_loader.gd:94–96,9380`; water planes no level consumer found |
| Reflection machinery (bin) | `strings.txt`: `ERelectionMethod::{None,Lumen,ScreenSpace}` @768eaa8…, `bOverride_ScreenSpaceReflection{Intensity,Quality,MaxRoughness,RoughnessScale}`, `bOverride_LumenReflectionsScreenTraces`, `MSM_SingleLayerWater`, `bMobileScreenSpaceReflections`, `VisualizeSSR`, `WaterInfoTexture`; r2 036: `FSingleLayerWaterCompositePS` appender `0x142830d10`, `RenderWaterInfo` giant `0x14293f980` (low conf.); r2 090: `FHoldoutCompositeSSRInputShader` `0x1464a23d0`; r2 011: `Dev-ReflectionCapture` category `0x140cef050`. CXX: `Engine.hpp:6118,6126–6128` PostProcess SSR fields; `:17465 bScreenSpaceReflections`; `Engine_enums.hpp:3371–3378` None=0/Lumen=1/ScreenSpace=2 | Godot `env.ssr_*` only (F3) |
| Reflection actors in levels | `grep ReflectionCapture\|PlanarReflection\|WaterBody` over `extracted/json/Maps/Guildhall` = **0 hits**; earlier whole-Maps text scan found only Landscape/SkyLight/PostProcessVolume mentions, no reflection actors | n/a — port has no planar/reflection-capture equivalent either |

## Findings

**F1 — Wet look in shipping is layered, not a water body.** Static wetness comes
from the Landscape **Puddle + GroundWet weight layers** inside `M_Landscape`
(driven by the global `GroundWetness` weather parameter, remapped by
WetnessRange 0–1), plus animated rain-puddle flipbook/ripple functions. A
separate runtime system, `ATATPuddleCluster`, spawns decal+Niagara puddles with
health decayed by weather tag and surface angle (`TAT.hpp:5824–5870`) — this is
trace-projected (`FTATPuddleProjectionTraceParams`), not the landscape layer.
No `AWaterBody*`/`APlanarReflection`/reflection-capture actor exists in the
Guildhall dumps, so open-water/planar-mirror parity is not a shipped feature
there (other maps: `STILL_UNVERIFIED`, whole-tree scan timed out twice).

**F2 — Port landscape shader approximates, dropping authored structure.**
`tat_landscape.gdshader:130–169`: puddle = weight × `T_Decal_Puddle_1_Opacity`,
tint `(0.035,0.045,0.060)` mix 0.85, `ROUGHNESS→0.04`, `SPECULAR→0.85`,
`NORMAL_MAP_DEPTH=puddle*0.25`; groundwet darkens albedo ×(1−0.18·gw) and
roughness 0.9→0.42. Missing vs dumps: WetnessRange remap, per-layer
Rough/Spec multipliers (CobbleB specular ×1.5 etc.), `PuddleEdgeSharpness`,
cavity-wetness reduction, ripple/flipbook animation, `Disable Rain Puddles`.
Texture provenance is also substituted: loader binds the *decal* puddle
normal/opacity (`level_loader.gd:11675–11676`) for the landscape Puddle layer.
Generated `Guildhall_Landscape.tatlevel.json` contains `Puddle` ×9 but
`GroundWet` ×0 — the generated level data drops the GroundWet allocation the
Steam dump carries, so in the port the wet-darkening channel is dead on
Guildhall unless the token pass (F3) compensates.

**F3 — Port wet-street pass is a token heuristic, partly mis-anchored.**
`level_loader.gd:83–96` (`WET_GROUND_TOKENS`), `:1282–1327`:
`_apply_street_wet` scales roughness ×(1−0.3·wet) floored 0.04 and albedo
×(1−0.18·wet) for any material whose path contains street tokens, gated by the
map-hint preset's `ground_wetness`. The 0.3 factor is borrowed from MI_Landscape
GroundA Rough×0.7 but applied **uniformly** to all token materials; the 0.18
darkening is the port shader's own constant. Wetness is resolved once per map
load (`_ground_wet_for_map`), so dynamic weather transitions cannot re-wet
surfaces — diverges from the shipped MPC-driven model. `level_loader.gd:72`
itself notes "Puddle/GroundWet have no recovered ground albedo yet."

**F4 — SSR in the port is an unanchored substitute; shipped method unknown.**
Port: `weather_profile.gd:1574–1580` enables Godot SSR on desktop
(`ssr_max_steps 48/24, fade_in 0.15, fade_out 2.0, depth_tolerance 0.2`) with
comment citing only the port shader's ~0.04 roughness; `main_menu.gd:773–777`
duplicates identical SSR values as a second writer. `weather_visuals.gd:779`
sets `REFLECTION_SOURCE_SKY`. None of these values trace to a Steam dump.
Shipping side: binary registers **both** Lumen and ScreenSpace reflection
paths plus a HoldoutComposite SSR input shader, but no extracted
PostProcessVolume/DefaultEngine setting in the searched dumps names the active
`ReflectionMethod` (`project_settings.json` hits for SSR/Lumen/ReflectionMethod
= 0; Guildhall dumps contain no reflection-method override). Which method ships
is therefore `STILL_UNVERIFIED` — claiming "UE SSR parity" for the Godot values
would be fabrication.

**F5 — Dynamic weather puddles have no port consumer.** Nothing in `game/src`
calls an `AuthorityAddPuddle`-equivalent from rain/weather; only
`slip_puddle.gd` (MagicSlime, decal texture admittedly unrecoverable,
`:11,133`) implements the cluster shape. Weather-spawned puddle growth/decay,
angle/weather health loss, and character-landed events (`EnableCharacterLandedOnPuddleEvents`,
`PreventCharacterFallDamageWhenLandingOnPuddle`, `TAT.hpp:5850s`) are missing.

**F6 — Footage comparison (frames in `/tmp/opencode/parity-audit/agent_074/`).**
- `f_300.jpg` / `street_310.jpg` (**05:00–05:10**, Guildhall street/gate):
  irregular near-black puddle patches on cobble holding **pale, blurred sky
  sheen** (bright blobs lower-right/center); gate lanterns pool warm spec on
  wet slabs/steps. No sharp mirrored geometry (no readable gate/building
  reflection) — consistent with rough SSR/Lumen/cubemap specular, not planar.
- `street_420.jpg` (**07:00**, close cobble + downed guard): one large smooth
  dark puddle fills frame center, cobble discs visible at edges, only faint
  specular specks — again diffuse wet albedo + soft highlight, no mirror image.
- Negative controls `f_120.jpg` (wardrobe interior), `f_600.jpg` (vault),
  `f_900.jpg` (library): no water/reflection content; interiors read dry-matte,
  matching per-layer low specular multipliers (GrassA ×0.05) rather than any
  global wet pass — supports F2/F3 divergence risk indoors if token pass leaks.
- Footage preset identity (Gloomy vs Stormy) cannot be proven from stills:
  `STILL_UNVERIFIED`. Wet-but-not-raining look matches GroundWetness 0.5–1.0
  with RainIntensity low/off.

## Unknowns (`STILL_UNVERIFIED`)

1. Shipped `ReflectionMethod` (None/Lumen/ScreenSpace) per level/preset, and
   SSR intensity/quality/max-roughness values — no dump evidence found.
2. `M_Landscape` graph semantics: `MF_Puddle`/`MF_GroundWet`/`MF_Landscape_RainPuddles`
   dumps are ~335 B stubs (names only); wetness remap curve, ripple timing,
   `PuddleEdgeSharpness`/`Reduce Cavity Wetness` formulas unrecovered.
3. Who/what spawns `ATATPuddleCluster` puddles from weather in shipping
   (trace params exist in header; no consumer traced in dumps; r2 `RenderWaterInfo`
   `0x14293f980` identity is low-confidence, re-verification interrupted).
4. Water-plane usage (`MI_WaterTest_Inst`, `M_WaterStylized`): materials exist,
   no Guildhall level consumer found; other maps unverified.
5. Whether generated-level GroundWet loss (F2) is a producer bug or the
   generator folding GroundWet into another channel — producer trace needed
   (agent 082 territory).
6. Port IBL cubemaps (`game/data/generated/ibl/cubemaps.json`, HDR faces)
   wiring into `REFLECTION_SOURCE_*`: loader exists, effective reflection
   contribution at runtime `not verified` (no port run performed).

## Bottom line

Shipping wet streets = weight-layer puddles + MPC `GroundWetness` inside
`M_Landscape`, soft specular only (footage 05:00–07:00), plus a separate
health-based dynamic puddle actor system. Port covers the static look
approximately (`tat_landscape.gdshader` + token wet pass + Godot SSR) but with
unanchored SSR constants, lost GroundWet channel in generated Guildhall data,
uniform instead of per-layer wet response, and no dynamic weather puddles.
Active shipping reflection method: `STILL_UNVERIFIED`.
