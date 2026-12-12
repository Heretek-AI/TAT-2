# Parity audit 002 — fog, atmosphere, volumetric fog/clouds, inscattering (2026-12-11)

Read-only audit. Sources: ROSTER.md, r2wave INDEX/LEDGER + agent_002 shard (numeric
kernels only, zero fog anchors — honest negative), extracted dumps
`extracted/json/Art/Environment/Weather/BP_WeatherPreset_*.json` (16),
`.../LocalVolumetricFog/*`, `.../VolumetricCloud/*`, level dumps
`Maps/Guildhall/Guildhall_LocalVolumetric.json` / `Guildhall_Clouds.json` /
`OldManor_Clouds.json`, generated `game/data/generated/weather/*.json` (16+map),
`game/data/generated/levels/**/*.tatlevel.json`, port `game/src/core/weather_profile.gd`,
`weather_visuals.gd`, `level_loader.gd`, `missions/mission_controller.gd`,
producer `tools/parse_weather.py`. Targeted strings check on the shipping binary via
existing `/tmp/opencode/r2wave/strings.txt` (no new r2 run needed; no Ghidra, no `aaa`/`-w`).
Footage frames extracted only under `/tmp/opencode/parity-audit/agent_002/`
(`t240s.jpg`, `t300s.jpg`, etc. from `STEAM Full Mission 2026-12-03 18-33-13.mp4`).
Footage is a Guildhall mission (**gloomy** preset per `map_weather.json`
`guildhall→gloomy`, `evidence_inferred`); OldManor/Jaspering fog has **no footage
coverage** — those rows rest on dumps vs code only.

## Census

| Surface | Extracted (Steam) | Generated | Port consumer |
|---|---|---|---|
| Presets | 16 `BP_WeatherPreset_*`, each `ExponentialHeightFogComponent` + `SkyAtmosphereComponent`; `VolumetricCloudComponent` props in Base_Skybox/DenseFog/DenseFog_OldManor | 16 `weather/*.json` each with `fog{}` (density, height_falloff, inscattering, directional_inscattering, second_fog, 8 volumetric fields, sky_atmosphere_ambient_color_scale=null always) | `weather_profile.gd:apply_environment` |
| Primary fog density | authored per preset (gloomy 0.16, dense_fog 0.4, heavy_rain 0.15, midnight_clear 0.06, lobby 0.02, den 0.3, stormy 0.15); Base/example rows author none | mirrors; `null` where unauthored (base, base_skybox) | `fog_density ×0.03` → `env.fog_density` (1331-1334) |
| Height falloff | 0.02 (sunrise) … 1.070813 (gloomy) | mirrors | `×0.03`, clamp 0..1, outdoor only, `fog_height=0.0` assumed (712-720, 1357-1360) |
| Inscattering luminance | e.g. gloomy (0.00025,0.001,0.0008), dense (0.0032,0.0036,0.004) | mirrors | verbatim → `env.fog_light_color` (1335-1341) |
| Directional inscattering | gloomy/heavy_rain grey 0.4235, dense (0.158,0.166,0.208); absent others | mirrors | luminance scalar → `env.fog_sun_scatter` (639-646, 1348-1350) |
| Second fog layer | every preset (gloomy 0.12; dense 0.4/0.1/0.0; den 0.05/1.0/+2.0) | `second_fog{}` emitted | **none** (comment only, 1351-1354) |
| Volumetric fog | `bEnableVolumetricFog=true` authored in Base, inherited true in all generated; distance 2000–20000 cm, extinction 0.4–1.5, albedo/emissive/scattering-distribution/start/near-fade per preset | all 8 volumetric fields emitted | `volumetric_enabled` read → `env.volumetric_fog_enabled=false` (1400-1401) |
| SkyAtmosphere | all 16 presets: Rayleigh scale 0.0498–2.0, RayleighScattering colour, `HeightFogContribution 2.0` (BloodMoon/MidnightClear/Stormy), Mie (Sunrise), GroundAlbedo | **not emitted** (except broken ambient-scale key, F6) | **none** |
| Volumetric clouds | `MI_VolumetricCloud_{Clear,Cloudy,Overcast,Stormy}` + `M_VolumetricCloud` (Volume/Additive); `VolumetricCloudVisibility` authored false (DenseFog, HeavyRain, MidnightClear, Den) / true others | `sky.volumetric_cloud_visible` + material path | visibility gate √; coverage invented from material-name substring (weather_visuals 712-719) |
| Local fog volumes (level) | Guildhall: 27 `BP_LocalFog_Volume` actors (`Guildhall_LocalVolumetric.json`); MIs Outside_A / Outside_Preset_A / _Roofs | `Guildhall_LocalVolumetric.tatlevel.json` carries LocalVolumetricFog overrides | `_build_fog_volumes` FogVolume boxes (level_loader 6971-7020); renders only where volumetric pass re-enabled (guildhall only) |
| Level ExponentialHeightFog actors | 2 shipped in generated levels: dev `CluesSpawner_Gym` (density 0.0436), `BeautifulCorner_Startscreen_Lighting` (0.0/1.152) | `fog_volumes[]` | collected; `ctx.fog_volume` = first only (level_loader 9818-9819) |
| Cloud masks (level) | Guildhall + OldManor `BP_CloudMaskGenerator` + mask objects | tatlevel actors; generator mesh unresolved (`bp_mesh_unresolved=1`) | no cloud-composite consumer found in fog scope |
| Preset root var | `LocalVolumetricFogDensity` 0.5 (base) … 8.0 (dense/blood_moon) | `sky.local_volumetric_fog_density` | **none** (comment row 18, 1394-1395) |

## Findings

| # | Sev | Timestamp | Steam evidence | Port file:line | Mismatch | Conf | Fix lane |
|---|---|---|---|---|---|---|---|
| F1 | **High** | n/a (code); cf. 05:00 street `t300s.jpg` | All presets `bEnableVolumetricFog=true` (Base explicit, `BP_WeatherPreset_Base.json:766`; generated true ×16). DenseFog: distance 8000 cm, extinction 1.1, near-fade 3000 cm. HeavyRain: 10000 cm. | `weather_profile.gd:1400-1401` sets `volumetric_fog_enabled=false` precisely when authored true; `mission_controller.gd:509-516` re-enables **guildhall only**, density 0.0 | Global volumetric fog (light shafts, ground-fog glow, directional scattering) absent on OldManor/Jaspering/Den/Lobby; on Guildhall only authored FogVolumes render, global pass density 0. Authored extinction/albedo/emissive/distribution/start/near-fade never reach the renderer on any map. | High | weather/volumetric: map authored volumetric fields to Godot slots with one labelled scale, OldManor (DenseFog) first; until then keep honest-off but stop claiming coverage |
| F2 | **High** | 05:00 `t300s.jpg` (ground-hugging street mist) | SecondFogData every preset: gloomy density 0.12 under primary 0.16; dense_fog second 0.4/falloff 0.1 (low layer); den 0.05/+2 cm | `weather_profile.gd:1351-1354` comment-only; zero consumers of `fog.second_fog` in `game/src` (grep) | Low-lying second fog layer missing everywhere; port single-layer height fog cannot reproduce the stacked street-level density visible at 05:00. | High | fog-shader lane: 2-layer height-fog shader or authored FogVolume slab; do not fake-blend into primary (port's own rule, kept) |
| F3 | Med-High | 04:00–05:00 outdoor (`t240s.jpg`, `t300s.jpg`) | UE `ExponentialHeightFogComponent` per preset (dumps above); binary strings `ExponentialHeightFogData`/`HeightFogExtinction`/`HeightFogFalloff` (strings.txt 0x784e230+) | `weather_profile.gd:16-33,111-115` — `FOG_DENSITY_SCALE=0.03`, `FOG_HEIGHT_DENSITY_SCALE=0.03` self-labelled KF calibrations, "TERMINAL STILL_UNVERIFIED" | Both scales unproven; gloomy 0.16→0.0048/m, dense 0.4→0.012/m (76%@120 m claimed). No OldManor footage exists to falsify the dense row. | High (that it is unproven) | RE lane: recover UE height-fog integral/units from engine shader/headers, then re-derive both scales |
| F4 | Med | — (code) | Base/Base_Skybox author no primary `FogDensity` (only SecondFog 0.05); UE inherits parent/CDO | `weather_profile.gd:1331-1334` (density), `1348-1350` (sun scatter), `1357-1360` (height density, outdoor-only) write **only when non-null** | Stale-state leak: applying a null-density or indoor preset onto a reused Environment keeps the previous preset's density/sun-scatter/height-fog. Den (indoor) inherits prior outdoor `fog_height_density`. | High | weather lane: reset every fog slot to authored-or-default at apply start |
| F5 | Med | 04:00 sky (`t240s.jpg`) | All 16 presets carry `SkyAtmosphereComponent`: RayleighScatteringScale 0.0498 (Base) / 2.0 (Gloomy, HeavyRain), `HeightFogContribution 2.0` (BloodMoon, MidnightClear, Stormy), MieScattering (SunriseClear), GroundAlbedo; binary string `bSupportSkyAtmosphereAffectsHeightFog` (0x7a14678) | `tools/parse_weather.py` emits no atmosphere section; no consumer of Rayleigh/Mie/HeightFogContribution in `game/src` | Atmosphere contribution to height fog + ambient colour scale dropped; port fog colour is inscattering-only. Sky-dome half owned by agent_001; fog-colour half is this lane. | High | producer (081) emit atmosphere block; weather lane map `HeightFogContribution` once semantics RE'd (see STILL_UNVERIFIED) |
| F6 | Med | — (data) | Extracted `SkyAtmosphereAmbientContributionColorScale` authored: BloodMoon (0, 0.0599, 0.0781), MidnightClear (0, 0.0354, 0.0781), Den (0, 0.0356, 0.0782), DenseFog (0,0,0) | `tools/parse_weather.py:508-510` passes the colour **dict** to `_num()` (142-147: non-number → `None`); all 16 generated files show `null` | Producer type bug silently nulls an authored ambient-fog term on every preset. | High | producer lane (081): use `_norm_color` like sibling fields |
| F7 | Med | 04:00 (`t240s.jpg`: patchy wisps + stars, indigo sky) | `MI_VolumetricCloud_{Clear,Cloudy,Overcast,Stormy}.json` carry authored params (Cloud Density, Phase A/B, …); `M_VolumetricCloud` is Volume/Additive | `weather_visuals.gd:712-719`: coverage 0.42/0.68/0.78 chosen by material-name substring × `cloud_opacity/3.3` clamp — no extracted MI param is read | Procedural FBM stand-in coverage is invented; per-preset cloud density/phase/layer-height divergence unrepresented. Visibility gate itself is correct (see false alarms). | High | sky lane (001 overlap): parse MI params, drive FBM coverage/density from them |
| F8 | Med | 05:00 street (`t300s.jpg`) | Guildhall 27 `BP_LocalFog_Volume` actors; `MI_LocalVolumetricFog_Outside_Preset_A`: EdgeFalloff 0.75, Global Multiplier 0.05, Shape 0.6, Noise Blend; `_Roofs` EdgeFalloff 1.0; `Outside_A` 0.5 | `level_loader.gd:6971-7020`: density=GlobalMultiplier clamped [0.05,1.5], `edge_fade=1-edge`, emissive **×0.08** (6998, no anchor), Shape/Noise/NearFade dropped; boxes inert unless F1's guildhall-only re-enable fires | Local mist boxes use invented emissive scale and lose noise/shape breakup; absent entirely on non-Guildhall maps (OldManor has no LocalVolumetric sublevel in dumps — unverified vs missing). | High | levels/volumetrics lane: anchor or drop ×0.08; gate on F1 fix |
| F9 | Low-Med | — (data) | Stormy `FogMaxOpacity 0.9`; DenseFog `FogCutoffDistance 20000000.0`; Base `DirectionalInscatteringExponent 5.0` | absent from `tools/parse_weather.py` fog emission and from all generated `fog{}`; no consumer | Port fog can saturate to 100% fog colour (Stormy reachable on OldManor via manager override HeavyRain→stormy, `map_weather.json`); no cutoff; directional phase exponent lost. | High | producer + weather lanes |
| F10 | Low | 05:00 (`t300s.jpg` blue-grey distance) | DenseFog `DirectionalInscatteringLuminance` (0.158,0.166,0.208) — coloured; gloomy grey 0.4235 | `weather_profile.gd:639-646`: luminance-only scalar → `env.fog_sun_scatter`, hue discarded, clamp 0..1 | Directional inscatter hue (blue-grey in dense fog) flattened to a scalar; partly forced by Godot's slot, but divergence is real. | Med | fog-shader lane (colour-capable directional term) |
| F11 | Low | — (code) | Presets always exist for shipped maps (`map_weather.json` ×5 maps) | `weather_profile.gd:325-340` fallback env: flat `fog_density=0.008`, no height/volumetric terms; self-labelled STILL_UNVERIFIED single-owner fallback | Fallback fog values unanchored; only reachable on empty-preset path. | High | weather lane: delegate or anchor; low priority |

Doc-drift note (Low): `mission_controller.gd:512` claims "the profile's authored-hue
volumetric block carries the look" — the block at `weather_profile.gd:1398-1403`
only sets `volumetric_fog_enabled=false`. Confidence high. Fix with F1.

## STILL_UNVERIFIED (honest unknowns, no invented values)

- UE height-fog formula and unit scale for both `FogDensity` and `FogHeightFalloff`
  (F3); primary `FogHeightOffset` base — port assumes `fog_height=0.0`
  (`weather_profile.gd:1360,707-709`); dumps author offsets only inside SecondFogData.
- Godot mapping for authored volumetric fields (extinction→density scale,
  distance/start/near-fade slots) — no labelled scale exists (F1).
- `LocalVolumetricFogDensity` preset var (0.5–8.0) shipped-build consumer (MPC per
  port comment row 18); semantics unrecovered.
- `SkyAtmosphereComponent.HeightFogContribution=2.0` semantics in fog-colour terms;
  Rayleigh/Mie → port sky shader is agent_001's lane.
- Base/Base_Skybox primary `FogDensity` inherited value (generated `null`; UE CDO
  default not present in dumps) — do not substitute a remembered engine default.
- Gloomy `SecondFogData` falloff/offset in generated output (0.5/-3000.0) come from
  parser merge with Base CDO; extracted gloomy lists density 0.12 only. Parent
  inheritance plausible, unproven.
- OldManor (DenseFog) and Jaspering (HeavyRain) fog appearance: **no footage**
  (video is Guildhall/gloomy only). All such claims above are dump-vs-code.
- CloudMaskGenerator render-target compositing (`Guildhall_Clouds.json`,
  `OldManor_Clouds.json`): extraction carries actors, generator mesh unresolved in
  port tatlevel; shipped composite semantics not recovered here.

## False alarms (checked, not findings)

- `fog_sky_affect=0.0` (`weather_profile.gd:1367`): consistent with unlit sky dome;
  footage 04:00 sky/clouds read un-veiled. Correct, not a mismatch.
- `fog_haze_color` ships authored inscattering verbatim, no luminance floor
  (`weather_profile.gd:823-834`): gloomy's near-black (0.00025,0.001,0.0008) matches
  the indigo, non-grey distance falloff at 05:00. Correct.
- DenseFog/HeavyRain/MidnightClear `volumetric_cloud_visible=false` despite an MI
  cloud material being assigned: the `false` is explicitly authored in the CDOs
  (`VolumetricCloudVisibility` in extracted DenseFog/HeavyRain/MidnightClear);
  port gate is faithful. Not a bug.
- r2wave agent_002 slice (0x14023c8a3–0x14035a4f5): numeric/SIMD kernels, zero
  fog-string anchors. No fog function addresses claimed from that shard; fog CVar /
  component evidence above comes from dumps + binary strings file, not invented VAs.
- Level `ExponentialHeightFog` actors in mission maps: none shipped (preset-driven);
  only dev-gym and main-menu lighting sublevels carry them. Port collecting just 2
  is faithful, not a producer drop.
