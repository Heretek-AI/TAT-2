# Agent 001 — Sky dome, weather presets, HorizonFalloff, sun/moon placement

Scope read-only except this file. Sources: `ROSTER.md`; r2wave `INDEX.md`
(coordinator dump: 848 `aa` seeds, `.pdata` census 509,492 begins — no
sky-specific shards exist: grep `M_Sky|HorizonFalloff|C_Sky_Gradient` over
`docs/loop/cycle5/r2wave/agent_*.md` = 0 hits; nearest are engine
SkyLight-visibility registration stubs `agent_035.md:38`, CVar block
`agent_038.md:51`, weather-actor ctor `agent_071.md:37` — none cover the
M_Sky graph or BP_WeatherPreset logic); extracted dumps
`extracted/json/Art/Environment/Weather/` (`BP_WeatherPreset_*.json` ×16,
`Skybox/C_Sky_Gradient.json`, `Skybox/Material/{M_Sky,M_Moon}.json`,
`Skybox/MI_Sky_{Base,HeavyRain}.json`, `Skybox/MI_Moon_Base.json`,
`SM_Moon.json` under `City/Architecture/BeautifulCorner/`);
generated `game/data/generated/weather/*.json` ×16 + `map_weather.json`;
port `game/src/core/{weather_profile,weather_visuals}.gd`,
`game/src/core/tat_sky.gdshader`, `tools/parse_weather.py`;
footage `STEAM Full Mission 2026-12-03 18-33-13.mp4` (3840×2160@60,
2255.75 s; frames under `/tmp/opencode/parity-audit/agent_001/`).
Targeted r2: **not run** — the BP_WeatherPreset graphs and M_Sky/M_Moon
expression graphs are absent from both dump routes (cooked graphs not in
extracted JSON; `CachedExpressionData` carries only parameter sets, see
census), and binary RE cannot recover cooked BP bytecode semantics without
the Ghidra lane (forbidden here). No values invented below.

## Census

| Item | Count / value | Evidence |
|---|---|---|
| Extracted BP presets | 16 (`Base`, `Base_Skybox`, `BloodMoon`, `DenseFog`, `DenseFog_OldManor`, `DuskStormy`, `Example1/2`, `ExampleRainAndWind`, `Gloomy`, `HeavyRain`, `MidnightClear`, `MidnightClear_MissionLobby`, `MidnightClear_ThievesDen`, `Stormy`, `SunriseClear_Skybox`) | `extracted/json/Art/Environment/Weather/BP_WeatherPreset_*.json` |
| Generated presets | 16/16 + `map_weather.json` (5 maps) | `game/data/generated/weather/` |
| Map→preset | guildhall→`gloomy` (`evidence_inferred`, no manager overrides; wet_ground=5, haze=27, cloud_masks=4, moon_actors=8); old_manor→`dense_fog_old_manor`; thieves_den→`midnight_clear_thieves_den`; jaspering_hall→`heavy_rain`; main_menu→`midnight_clear_mission_lobby` (all `authored_override`) | `map_weather.json`; `tools/parse_weather.py:59-97,641-762` |
| Footage preset (mission “Steal Warburg Effigy”, Constables' Guildhall) | `gloomy` per map table (inference caveat: no `PresetOverrides` authored) | frames below; `map_weather.json:guildhall` |
| M_Sky parameter schema | 9 scalars (NoisePower2=4.0, NoisePower1=1.0, Cloud speed=0.1, Sun Radius=0.0003, Horizon Falloff=3.0, Sun brightness=50.0, Sun height=1.0, Cloud opacity=1.0, Stars brightness=0.1), 7 vectors (Overall=(1,1,1), Light direction=(-2,0,-1), Cloud color=(0.7169,0.7822,0.885), Sun color=(1,0.8,0.4), Zenith=(0.0852,0.1537,0.35), Horizon=(0.9406,1,1), Stars Color=(0,0,0)), 3 textures (T_Sky_Clouds_M ×2 slots, T_Sky_Blue) + T_Stars ref | `Skybox/Material/M_Sky.json` `CachedExpressionData` |
| MI overrides | `MI_Sky_Base`: Overall=(1,1,1) only; `MI_Sky_HeavyRain`: Cloud Texture=`T_Clouds` only; both MSM_Unlit, OpacityMaskClip 0.3333 | `Skybox/MI_Sky_*.json` |
| C_Sky_Gradient | 1 asset, 6 keys/channel × R/G/B (times −0.7888,−0.4836,−0.2040,0.1678,0.3648,0.8132; first 5 Cubic, last Linear); `FloatCurves[3]` empty; Adjust=(0, 0.03, 1.0) — brightness adjust 0.03 not emitted by producer | `Skybox/C_Sky_Gradient.json` |
| MI_Moon_Base | Fresnel Base 0.22, Exponent 2.9, Opacity 1.0, Light Brighness 1.5, Contrast −0.51, X 0.26, Y −0.476, Pitch −0.286, Sharp Transition 0.0; Emissive (0.122,0.292,1.0) | `Skybox/MI_Moon_Base.json` |
| SM_Moon / orbit | SphereRadius 10771.6056 cm; `Moon_GEN_VARIABLE` loc X=−1469413.0, scale (9.838636, 9.938635, 9.838636) [Y differs — port uses X only] | `SM_Moon.json`; `BP_WeatherPreset_Base_Skybox.json` |
| Footage sky frames sampled | 25 frames (11 coarse + 14 targeted + 3 full-res crops); sky-visible outdoor: 03:00, 04:00, 05:00, 09:00, 00:00 (menu); **no moon disc sighted in any sampled frame** | `/tmp/opencode/parity-audit/agent_001/{f,g,crop,sky}_*.{jpg,png}` |

Generator fidelity spot-check (generated vs extracted CDO, 4-dp rounding):
`gloomy` H=(0,0.0588,0.1216) Z=(0,0.0784,0.3059) O=(0.0002,0.0003,0.0005)
HF=0.848437 sunH=0.307198 stars=0 cop=3.0, moon vis=true size=14.141048
bright=0.1744 pos=−0.584992 `Sun/moon color`=(0.6875,0.4777,0.1788);
`heavy_rain` HF=0.848437 sunH=0.216001 moon vis=false pos=−0.337;
`midnight_clear` H=(1.9796,2.5866,3.0) Z=(0.003,0.0096,0.026) stars=10;
`base_skybox` HF=3.0 sunH=0.25 stars=91.024155 sunBright=50. **MATCH**
(`tools/parse_weather.py:106-148` `_norm_color/_num`, chain merge
`:316-342,351-385`). Moon diameters via port formula
(`weather_visuals.gd:300-304`): gloomy 11.90°, base/midnight 8.27°,
dense_fog 11.73° (offset 6000), mission_lobby 2.10°, sunrise 4.20°.

## Findings

| # | Sev | Timestamp | Steam evidence | Port file:line | Mismatch | Conf. | Fix lane |
|---|---|---|---|---|---|---|---|
| F1 | **P1** | 05:00 (`g_0540`, low-sky patch RGB (31,38,63); zenith (23,36,65)); 03:00 zenith (38,37,63) | Dark indigo dome, horizon ≈ zenith (no pale band) | `tat_sky.gdshader:239-261` (`curve_rgb` mixed unscaled, no Overall); `weather_visuals.gd:350-353` (`_tone_safe` only on curve path); samples: gloomy `sky_sun_height` 0.307198 → curve RGB ≈ (0.84,0.70,0.67) (Hermite over C_Sky_Gradient keys 0.1678→0.3648) | Port horizon renders near-white grey-brown (linear ≈0.7) vs Steam ≈(0.12,0.15,0.25) sRGB. Curve branch skips the ~0.0005 Overall scalar; whether M_Sky multiplies Overall internally is `TERMINAL STILL_UNVERIFIED` (`weather_visuals.gd:15-22`, `tat_sky.gdshader:48-59`) but shipped pixels prove the curve sample cannot ship unscaled | High (pixels); Med (root cause) | `weather_visuals.gd` curve-path upload + `tat_sky.gdshader:260-261` (needs DXIL graph RE or capture-calibrated Overall application; do not tune a bare constant) |
| F2 | **P1** | all sky frames | One gradient asset in dumps; BP allegedly SETs 3 absolute slots (Horizon/Zenith/Cloud) from per-slot curves (`tat_sky.gdshader:41-59` comments, citing prior audit 04-48 — not re-derivable from dumps here) | `tools/parse_weather.py:181-221` emits ONE `horizon_curve_gradient`; `weather_visuals.gd:568-631` uploads it once; `tat_sky.gdshader:261` blends that sample toward zenith uniform | Zenith endpoint is a blend of the single curve + flat zenith var, not an authored zenith curve; horizon/zenith/cloud slots cannot differ as BP's SETs would make them | High (code-admitted, `tat_sky.gdshader:258-259`) | Producer (`parse_weather.py` emit 3 curves if assets exist — only 1 found, so likely flat-branch fallback) + shader |
| F3 | P2 | 05:00, 09:00 (horizon stays dark/indigo to the rooftops) | No broad horizon wash | `tat_sky.gdshader:248-250` `w=(1-clamp(dot))^horizon_falloff`; `weather_visuals.gd:535-545` uploads authored HF (gloomy 0.848437) unconditionally | w(60° elev)≈0.86 with exponent 0.848 → horizon colour dominates most of the dome. Authored HF per shader comments is consumed only in the FLAT branch (`tat_sky.gdshader:51-54`); curve path funnel allegedly uses computed `Lerp(3,7,\|sunH\|)` (RefreshMaterial) vs `Lerp(3,8,…)` (UpdateSunDirection) — 7-vs-8 drift unresolved (`tat_sky.gdshader:48-51`). Port applies the flat-branch value in the curve branch | Med | `weather_visuals.gd:535-545` (branch-aware falloff upload; resolve 7-vs-8 via graph RE first) |
| F4 | P2 | n/a (no disc in 25 sampled frames, 00:00–37:36) | `moon.position`: gloomy −0.584992, heavy_rain −0.337, most −0.225 (generated); `UseDirectionalLightAsSkyboxSun / Moon ?`: true (Base_Skybox), false (Gloomy, HeavyRain) — extracted dumps | `weather_visuals.gd:633-643` disc direction = light basis +Z only; `moon.position` zero reads (confirmed grep); flag not emitted by `parse_weather.py` (no such key) | Port disc placement ignores authored position var and the light-as-sun/moon flag; position feeds an MPC term in shipped build (per `weather_visuals.gd:633-637` comment) with unknown mapping. Visual impact unobservable without a disc frame | High (code gap); Low (visual) | `weather_visuals.gd:638-643` + `parse_weather.py` (emit flag first) |
| F5 | P2 | 04:00 (`g_0240` + full-res `sky_0240.png`: sky mean (19,27,53), bright specks 1168/840000 px = 0.139%, pale cloud smudges with bright holes) | Shaped cloud texture breaks in dark dome; gloomy `stars_brightness`=0 so specks ≠ stars | `weather_visuals.gd:692-727` FBM stand-in (no texture); `tat_sky.gdshader:272-288` procedural wisps; MI texture binds (`T_Clouds` override in `MI_Sky_HeavyRain.json`; M_Sky TextureValues T_Sky_Clouds_M/T_Sky_Blue) never consumed | Port cloud pattern is generic FBM — cannot reproduce Steam's shaped holes/specks. Specks in Steam are most consistent with cloud-texture alp
...[truncated 6019 chars]