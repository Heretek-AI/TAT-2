# REAP-WORLD — RE dossier (DynamicIvyGen / UltraDynamicSky / HairStrands /
# VirtualHeightfieldMesh / Volumetrics)

Branch `cycle6-reap-world` (sibling worktree `TAT-2-w2-reap-world`).
Read-only RE; no `.gd` edited. Evidence tree is the sibling
`../TAT-2/extracted/` (read-only) + this worktree's
`game/src/core/{weather_profile,weather_visuals,foyer_dressing,level_loader}.gd`.

Path convention in commands below: `../TAT-2/extracted/...` is relative to
this worktree cwd. `TAT.hpp` = `../TAT-2/tools/ue4ss/output/CXXHeaderDump/TAT.hpp`
(14,341 lines). CXX headers = `../TAT-2/tools/ue4ss/output/CXXHeaderDump/*.hpp`.

---

## (a) DynamicIvyGen — STATIC bake proven; runtime-procedural ABSENT in shipped levels

### Plugin manifest (Runtime module exists, no placed instance uses it)

Command:

```
python3 -c "import json; d=json.load(open('../TAT-2/extracted/raw/TAT/Plugins/TAT.upluginmanifest')); [print(e['File'], e['Descriptor'].get('Modules')) for e in d['Contents'] if 'DynamicIvyGen' in e['File']]"
```

Output (relevant line):

```
../../../TAT/Plugins/ThirdParty/DynamicIvyGen/DynamicIvyGen.uplugin
  Modules: [{'Name': 'DynamicIvyGen', 'Type': 'Runtime', 'LoadingPhase': 'Default'}]
```

So the shipped build *contains* the Runtime module (JeeDev Fab plugin), but
that proves availability, not placement. Placement is the census below.

### CXX API (what the generator would need — none of it appears in level data)

`../TAT-2/tools/ue4ss/output/CXXHeaderDump/DynamicIvyGen.hpp` (complete file):

```cpp
class AMainIvyGen : public AActor {
    UArrowComponent* ArrowDirection; USplineComponent* IvySpline;
    USplineComponent* Branch1 ... Branch10;
    UStaticMesh* IvyStemMesh; TArray<UStaticMesh*> IvyLeaves;
    float DirectionLength; int32 MaxPointCount; float HitNormal; float FakeBend;
    bool EnableDebug; bool EnableLeaves; int32 BranchCount;
    float LeafProbability; float LeafScaleMultiplier;
    void GenerateSpline(); void GenerateLeafOnly(); void GenerateIvy(); void ClearIvyMesh();
}; // Size: 0x3B0
```

### Placed-actor census (the decisive proof)

Command (raw grep over the whole extraction):

```
grep -r "MainIvyGen" ../TAT-2/extracted/json/ | wc -l        # -> 0
grep -r "GenerateIvy|GenerateSpline|IvySpline|BranchCount|LeafProbability" \
  ../TAT-2/extracted/json/ | head                           # -> (no output)
```

Command (structured census over every map dump, actor `Class` field):

```python
import json, glob, collections
root = "../TAT-2/extracted/json/Maps"
census = collections.Counter(); per_file = {}
for p in glob.glob(root + "/**/*.json", recursive=True):
    d = json.load(open(p))
    if not isinstance(d, list): continue
    n = 0
    for o in d:
        cls, nm, lb = str(o.get("Class","")), str(o.get("Name","")), str(o.get("ActorLabel",""))
        if "MainIvyGen" in cls+nm+lb: census["MainIvyGen"] += 1; n += 1
        elif "BP_IvyNanite" in cls:    census[cls] += 1; n += 1
        elif "SM_IvyNanite" in lb+nm:  census["SM_IvyNanite_actor"] += 1; n += 1
    if n: per_file[p] = n
```

Output:

```
25 BP_IvyNaniteA_C'   (Guildhall_PeripheryA 9 + FTUE 16)
22 BP_IvyNaniteB_C'   (Guildhall_PeripheryA 4 + FTUE 18 → see note)
13 BP_IvyNaniteC_C'   (Guildhall_PeripheryA 3 + FTUE 10)
23 BP_IvyNaniteD_C'   (Guildhall_PeripheryA 5 + FTUE 18)
19 SM_IvyNanite_actor (StaticMeshActor, BeautifulCorner_Startscreen_P)
TOTAL ivy-class actor objects: 102  (83 BP_IvyNanite* + 19 SM_IvyNanite*)
files with ivy: 3
  62  ../TAT-2/extracted/json/Maps/FTUE/FTUE_Geometry.json
  21  ../TAT-2/extracted/json/Maps/Guildhall/Guildhall_PeripheryA.json
  19  ../TAT-2/extracted/json/Maps/Menus/MainMenu/BeautifulCorner_Startscreen_P.json
MainIvyGen count: 0
```

(Note: per-class FTUE splits from the run: A16 B18 C10 D18 = 62; Guildhall
A9 B4 C3 D5 = 21.)

Additionally, Old Manor partition dumps carry ivy as **instanced static mesh
components** (not actors): `BPP_OldManor_AtriumAndTower_PLA.json` (5 ISM
components: SM_IvyNaniteA/B/C/D/E), `BPP_OldManor_GardenFront_PLA.json` (5),
`BPP_OldManor_GardenRear_PLA.json` (1), `BPP_OldManor_GarageAndGalleryExterior_PLA.json`
(1) — each `InstancedStaticMeshComponent` with `StaticMesh.ObjectPath` under
`/Game/Art/Environment/Nature/Ivy/ML/SM_IvyNanite*.2`, `InstancingRandomSeed`,
`WorldPositionOffsetDisableDistance` 1500/1750.

### What a shipped BP_IvyNanite actor actually is (static mesh, no generator params)

File `../TAT-2/extracted/json/Maps/FTUE/FTUE_Geometry.json`, actor
`BP_IvyNaniteA_C_1` (verbatim `Properties` keys):

```
Properties: { StaticMesh: StaticMeshComponent'...BP_IvyNaniteA_C_1.StaticMesh',
              RootComponent: <same>, BlueprintCreatedComponents: [<same>] }
```

The mesh binding lives in the BP asset itself.
`../TAT-2/extracted/json/Art/Environment/Nature/Ivy/BP_IvyNaniteA.json`,
object `StaticMesh_GEN_VARIABLE` (`StaticMeshComponent`):

```json
{ "StaticMesh": { "ObjectName": "StaticMesh'SM_IvyNaniteA'",
                  "ObjectPath": "/Game/Art/Environment/Nature/Ivy/ML/SM_IvyNaniteA.2" },
  "WorldPositionOffsetDisableDistance": 1750, "NanitePixelProgrammableDistance": 1.0,
  "BodyInstance": {"ObjectType": "ECC_WorldStatic", "CollisionProfileName": "BlockAll"},
  "Mobility": "EComponentMobility::Stationary" }
```

And `BP_IvyNaniteA_C` ChildProperties = only `StaticMesh` (a
`StaticMeshComponent`). No `DirectionLength`, `LeafProbability`, spline
points, or any `AMainIvyGen` field exists anywhere in the asset or the 83
placed instances. The 19 BeautifulCorner ivy are plain `StaticMeshActor`s
labelled `SM_IvyNanite{A,B,C,E}*` — again baked meshes.

Static mesh assets shipped: `SM_IvyNanite{A,B,C,D,E}.json` (each: BodySetup +
NavCollision + StaticMesh), materials `MI_IvyNanite_{Leaves,Root}{,_NoWPO}`,
textures `T_IvyNanite_{D,N,ORM,S}` — all under
`extracted/json/Art/Environment/Nature/Ivy/ML/`.

**Verdict (a): STATIC.** Shipped ivy = pre-baked `SM_IvyNaniteA–E` meshes
placed as `BP_IvyNaniteA–D_C` actors (83) / `StaticMeshActor`s (19) /
Old Manor ISM components (12 component records). `AMainIvyGen` /
`GenerateIvy` runtime-procedural generation has **zero placed instances and
zero parameter records** in the shipped extraction. `docs/PLUGIN_AUDIT.md:202-209`
("whether the level bake already contains generated ivy as static meshes is
unverified") is now resolved: it does, and the generator actor is unused.

### Port surface tokens (what exists today)

`grep -rn ivy game/src/core/*.gd` → only token-list membership, no ivy
generator/consumer:

- `game/src/core/level_loader.gd:481` — `FOLIAGE_TOKENS` includes `"ivy"`
  (used by `_is_authored_foliage`, see §3).
- `game/src/core/level_loader.gd:665` — `CLUTTER_TOKENS` includes `"ivy"`
  (used by `_apply_culling_policy` / `_culling_policy_signature` / collision
  skip, see §3).
- `game/src/core/level_loader.gd:2634` — `_heuristic_shape`: `"ivy" in low_u`
  makes the mesh non-blocking (box-shape heuristic fallback only).
- `game/src/core/audio_manager.gd:405` — footstep surface map `"earth": [..., "ivy"]`.

`grep -rl "SM_IvyNanite|BP_IvyNanite" game/data/` → **no hits**: the port's
generated level tables contain no ivy mesh placement record at all in this
worktree (generated weather/tables absent — see §b note). So today ivy
meshes are absent from the port not because a token fails, but because no
producer emits `SM_IvyNanite*` placements and the loader has no ivy-specific
branch. The tokens above only matter *if/when* a mesh path containing "ivy"
reaches the loader.

---

## (b) UltraDynamicSky — CONTENT-ONLY confirmed; 16 BP_WeatherPreset_*; field audit

### Content-only proof

Manifest command (same python as §a, all five plugins):

```
../../../Engine/Plugins/Experimental/VirtualHeightfieldMesh/... Modules: [VirtualHeightfieldMesh Runtime, VirtualHeightfieldMeshEditor Editor]
../../../Engine/Plugins/Experimental/Volumetrics/...              Modules: <ABSENT>
../../../Engine/Plugins/Runtime/HairStrands/...                   Modules: [HairStrandsCore, HairStrandsDeformer, HairStrandsRuntime, HairStrandsEditor, HairCardGeneratorFramework]
../../../TAT/Plugins/ThirdParty/DynamicIvyGen/...                 Modules: [{'Name':'DynamicIvyGen','Type':'Runtime'}]
../../../TAT/Plugins/UltraDynamicSky/...                          Modules: <ABSENT>   CanContainContent: True
```

UDS content in extraction is exactly two material instances:

```
../TAT-2/extracted/json/TAT/Plugins/UltraDynamicSky/Content/Materials/Weather/MI_FaerieGlow.json
../TAT-2/extracted/json/TAT/Plugins/UltraDynamicSky/Content/Materials/Weather/Lightning_Ball_ParticleMat.json
```

No `UltraDynamicSky.hpp` in the CXX dump (`ls | grep -i ultra` → only
`BP_Spline_UltraVolumetrics.hpp`, a different plugin). Verdict matches
`docs/PLUGIN_AUDIT.md:626-633`: **no UDS code to port**. Sky behaviour is
project `BP_WeatherPreset_*` + `M_Sky`.

### Preset census (16 extracted, 16 generated in sibling tree)

```
find ../TAT-2/extracted/json -iname "*WeatherPreset*" | sort   # 16 files
BP_WeatherPreset_Base, _Base_Skybox, _BloodMoon, _DenseFog,
_DenseFog_OldManor, _DuskStormy, _Example1, _Example2,
_ExampleRainAndWind, _Gloomy, _HeavyRain, _MidnightClear,
_MidnightClear_MissionLobby, _MidnightClear_ThievesDen,
_Stormy, _SunriseClear_Skybox
```

Port generated mirror (sibling tree, read-only evidence):
`../TAT-2/game/data/generated/weather/` → `base, base_skybox, blood_moon,
dense_fog, dense_fog_old_manor, dusk_stormy, example1, example2,
example_rain_and_wind, gloomy, heavy_rain, midnight_clear,
midnight_clear_mission_lobby, midnight_clear_thieves_den, stormy,
sunrise_clear_skybox` + `map_weather.json` (16 presets).

**Worktree caveat (programmer must know):** this worktree has **no**
`game/data/generated/weather/` (`ls game/data/generated/` → only `tables/`
+ `cloth_simulation.json`). `weather_profile.gd:93-94` loads
`res://data/generated/weather/*.json`; run `python3 tools/parse_weather.py`
(per `tools/manifest_audit.py:357-358`) before any weather validation.
`tools/parse_weather.py` merges the Super/CDO chain child-over-parent
(`tools/parse_weather.py:18,316-342`), so generated values are chain-merged
authored values, not per-asset literals — spot-checks below cite the
resolved generated value *and* its authored source where they differ.

`map_weather.json` (sibling): `guildhall→gloomy` is `preset_source:
evidence_inferred` (no manager PresetOverrides; reason cites wet_ground=5,
haze_volumes=27, cloud_masks=4, moon_actors=8 counted from map dumps) —
this is honestly labelled producer inference, not authored routing. The
other four maps are `authored_override` from their `TATWeatherManager`
`PresetOverrides` (`TAT.hpp:6897`).

Shipped preset actor shape (`TAT.hpp:6935-6947`):

```cpp
class ATATWeatherPreset : public AActor {
  UDirectionalLightComponent* PrimaryDirectionalLightComponent;   // 6937
  UExponentialHeightFogComponent* HeightFogComponent;             // 6938
  USkyLightComponent* SkyLightComponent;                          // 6939
  USkyAtmosphereComponent* SkyAtmosphereComponent;                // 6940
  UPostProcessComponent* PostProcessComponent;                    // 6941
  UNiagaraComponent* RainNiagaraComponent; WindNiagaraComponent;  // 6942-43
  bool EnableRain; float RainIntensity; float GroundWetness;      // 6944-46
  float CameraWetness; bool UpdateRainOnTick; bool EnableWind;    // 6947-49
  float windStrength; float WindDebrisAmount; ...                 // 6950-51
  TArray<UPhysicalMaterial*> TrackNearbyPhysicalSurfaceTypes;     // 6960
  float MaxDistanceToNearbyPhysicalSurface; ...                   // 6961-63
};
```

### Per-field spot-check table (≥15 fields)

Authored = extracted `BP_WeatherPreset_*` CDO/component value (chain-resolved
where noted). Port = `weather_profile.gd` / `weather_visuals.gd` file:line +
generated value. `MATCH` = port consumes authored value (scale/clamp is a
documented unit mapping, value itself authored). `INVENTED` = port applies a
value with no authored counterpart. `MISSING` = authored+generated field
with zero consumers in `weather_*.gd`.

| # | Field (authored path) | Authored default (Gloomy unless noted) | Port consumption | Verdict |
|---|---|---|---|---|
| 1 | `HeightFog.FogDensity` | 0.16 (`BP_WeatherPreset_Gloomy.json`, `HeightFogComponent`) | `fog_density()` wp:664-672 → `env.fog_density = v*0.03` wp:1358 (`FOG_DENSITY_SCALE` wp:98) | MATCH (value authored; 0.03 is KF calibration, honestly labelled wp:15-33, STILL_UNVERIFIED) |
| 2 | `HeightFog.FogHeightFalloff` | 1.070813 | `fog_height_density()` wp:758-766 (`*0.03`, wp:102) → `env.fog_height_density` wp:1393, outdoor only | MATCH (second independent calibration, labelled wp:61-63) |
| 3 | `HeightFog.FogInscatteringLuminance` | (0.00025,0.001,0.0008) | `fog_light_color()` wp:677-681 → `fog_haze_color()` wp:866-877 verbatim (floor deleted W2) | MATCH |
| 4 | `HeightFog.DirectionalInscatteringLuminance` | (0.4235,0.4235,0.4235) | `fog_sun_scatter()` wp:686-693: luminance→clamp[0,1]→`env.fog_sun_scatter` wp:1388 | MATCH |
| 5 | `HeightFog.SecondFogData` | `{FogDensity:0.12}` (Gloomy); Den `{0.05, falloff 1.0, offset 2.0}` | generated `fog.second_fog` exists; **zero reads** (`grep -c second_fog weather_*.gd` = 0/0) | **MISSING** |
| 6 | `HeightFog.VolumetricFog*` (Extinction/Distance/Albedo/Emissive/Scattering/Start/NearFade) | Ext 1.0, Dist 10000, Albedo (96,123,152)/255, Emissive 0, Scatter 0.05 | wp:1416-1477 consumes ext/dist/albedo/emissive/scatter; `volumetric_fog_length/density` formulas wp:1454-1459 are STILL_UNVERIFIED port formulas (labelled); `start_distance`/`near_fade` generated but **unread** (0/0) | MATCH core / MISSING start+near-fade; length+density INVENTED-formula (labelled) |
| 7 | `DirLight.Intensity` | 0.01 (Gloomy); 0.05 Stormy/HeavyRain (wp:40) | `moon_energy()` wp:882-890 `*10` clamp[0.05,2.5] wp:121-126 → `moon.light_energy` wp:1667 | MATCH (documented lux→Godot scale, ratios preserved) |
| 8 | `DirLight.LightColor` | FColor (146,161,154) | `moon_color()` wp:895-899 → `moon.light_color` wp:1669 | MATCH |
| 9 | `DirLight.RelativeRotation` | Pitch −125, Yaw −69 (Gloomy) | `moon_basis()` wp:910-941 → `moon.basis` wp:1673 | MATCH |
| 10 | `DirLight.LightSourceAngle` | 25.0 (Gloomy), 5.0 (Den) | `moon_source_angle()` wp:735-743 → `light_angular_distance` wp:1678 | MATCH |
| 11 | `DirLight.LightSourceSoftAngle / SpecularScale / IndirectLightingIntensity / VolumetricScatteringIntensity` | 50.0 / 0.25 / 2.0 / 6.0 (Gloomy) | generated `moon_light.*`; **zero reads** in wp/wv (0/0 each) | **MISSING** (4 fields) |
| 12 | `SkyLight.Intensity / LightColor / Cubemap` | 2.0 / white / `Cubemap_GroundFloor_01` (Gloomy) | `ambient_energy()` wp:958-966 (`*0.08` clamp[0,1]); `sky_intensity()` wp:977-985 (default 1.0); cubemap via `sky_cubemap_path()` wp:792 / `ibl_ambient_energy()` wp:996 | MATCH (0.08 labelled tuned substitute wp:134-140; IBL path opt-in) |
| 13 | BP `Sky material / Horizon color / Zenith Color / Overall Color` | `MI_Sky_HeavyRain`; horizon (0,0.0588,0.1216), zenith (0,0.0784,0.3059), overall (0.0002,0.0003,0.0005) | `weather_visuals`: `horizon_color_of` wv:364, `zenith_color_of` wv:390, overall branch logic wv:318-353; shader params wv:513-514 | MATCH (Overall-multiply honestly STILL_UNVERIFIED wv:15-22) |
| 14 | BP `Horizon Falloff` | 0.848437 (Gloomy); 3.0 Base_Skybox CDO | wv:535-545: authored value else Base CDO 3.0 + counted note (`_note_falloff_default` wv:231-241) | MATCH (fallback is authored CDO, not invented) |
| 15 | BP `Cloud color / Cloud opacity / Stars brightness` | (0.2549,0.2627,0.2784) / 3.0 / 0.0 (Gloomy); HeavyRain/Base stars 91.02 (Base_Skybox) | `sky_cloud_color()` wp:1274-1278, `sky_cloud_opacity()` wp:1283-1284, `sky_stars_brightness()` wp:1268-1269; consumed wv:667-712 (star_amount, cloud_haze/coverage) | MATCH (procedural FBM/hash rendering is labelled APPROXIMATE wv:60-72, values authored) |
| 16 | BP `Moon Size / Moon Brightness / Sun / Moon Color / Moon visibility / MoonlightEmissiveColor` | 14.141048 / 0.1744 / (0.6875,0.4777,0.1788) / true / (0.48,0.48,0.48) (Gloomy) | `moon_disc_size()` wp:1289-1290, `moon_disc_visible()` wp:1295-1301, `moon_disc_brightness()` wp:1306-1320, `moon_disc_color()` wp:1329-1337; disc wv:630-665 (diameter via SM_Moon radius wv:105-116, energy clamp wv:664) | MATCH (angular-diameter derivation authored-anchored wv:104-115; energy map INVENTED-formula labelled APPROXIMATE wv:57-58) |
| 17 | BP `Sun / Moon Position / Sun / Moon height / UseDirectionalLightAsSkyboxSun / Moon ?` | pos −0.584992, height 0.307198, flag false (Gloomy); height 0.25, flag true (Base_Skybox) | generated `moon.position`/`sky.sun_height` exist; visuals derives sun height from `moon_light.pitch` wv:546-557 instead of reading `sky.sun_height` (comment wv:548-551 calls it a producer gap — stale, field IS generated); `moon.position` zero reads (0/0) | **MISSING** (position unread; sun_height unread, pitch-derived substitute) |
| 18 | BP `VolumetricCloudVisibility / VolumetricCloudMaterial / LocalVolumetricFogDensity` | visible true / `MI_VolumetricCloud_Cloudy` / 1.25 (Gloomy); visible false (MidnightClear, Den) | `sky_clouds_visible()` wp:774-782 gates wv:708-712; material name gates coverage wv:697-704; `sky.local_volumetric_fog_density` **zero reads** (0/0) | MATCH visibility+material / **MISSING** local_volumetric_fog_density |
| 19 | BP/native `EnableRain / RainIntensity / GroundWetness / CameraWetness` | true / 1.0 / 1.0 / 1.0 (Gloomy); blood_moon intensity 10.0 out-of-domain | `enable_rain()` wp:1170-1171 (Steam TAT.hpp:6944), `rain_intensity_01()` wp:1206-1217 saturates+warns, `ground_wetness()` wp:1258-1259; rain volume wv:772-871, lens wv:958-994; `camera_wetness` zero reads (0/0), `rain.wet_surfaces_only`/`niagara_asset` unread | MATCH core / **MISSING** camera_wetness, wet_surfaces_only, niagara_asset; particle counts INVENTED-formula (labelled APPROXIMATE wv:83-85) |
| 20 | BP wind group `EnableWind / windStrength / windDirection / WindStrengthTurbulence / WindDebrisAmount` | true / 35.0 / Pitch −30 Yaw −30.91 / {Freq 0.2, MaxAmp 2.0} / 0.0 (Gloomy) | generated `wind.*` exists; TAT.hpp:6948-6955 natives exist; **zero consumers** in weather_*.gd (wind hits are comments only) | **MISSING** (whole group) |
| 21 | `PostProcess.Settings` (saturation, gains, bloom, AEM, film/white/vignette) | Gloomy own PP: WhiteTemp 5820, FilmToe 0.372, LocalExposure* 0.2/1.3, Vignette 0.5152; chain-merged (Base): Bloom 6.336, AEM −3.5→−10/+1.0/0.2/2.0/V3 curve, gain_midtones 1.06, gain_shadows 1.8 | consumed: `saturation()` wp:1011-1025, `brightness()` wp:1030-1037, `shadow_gain()` wp:1042-1049, `tonemap_exposure()` wp:1143-1153 (`pow(2,bias)`), `glow_intensity()` wp:1158-1166 (`*0.02`, wp:178); AEM fields consumed by `auto_exposure.gd` (not wp/wv); `white_temp`/`vignette`/`film_*`/`gamma_highlights`/`gain`/`gain_highlights` zero wp/wv reads (docs-only wp:58-60) | MATCH consumed set / **MISSING** white_temp, vignette, film_slope, film_toe, gamma_highlights, gain, gain_highlights (7) |
| 22 | `SkyAtmosphereComponent`, Lumen PP fields, lightning/effects/tracked-surfaces | SA: BottomRadius/GroundAlbedo/Rayleigh*/MultiScattering (Gloomy); PP: LumenDiffuseColorBoost, LumenSkylightLeaking, LocalExposure*; BP: Lightning*, ChimneySmokeColor, Aurora/Airships/Spotlights visibility, MPC_WeatherParameters, TrackNearbyPhysicalSurfaceTypes/MaxDistance | generated `lightning.*`, `effects.*`, `tracked_surfaces.*` exist; **zero reads** in wp/wv (0/0 each); SA component never read; Lumen boost doc-only (wp:211-212 "T01 does not emit yet" — stale, parse_weather emits PP block) | **MISSING** (all) |

Tally: 13 MATCH rows (1,2,3,4,7,8,9,10,12,13,14,15,16), 5 INVENTED scale/formula
constants applied to authored values (`FOG_DENSITY_SCALE` wp:98,
`FOG_HEIGHT_DENSITY_SCALE` wp:102, `MOON_ENERGY_SCALE` wp:121,
`AMBIENT_UE_TO_GODOT` wp:140, `BLOOM_TO_GLOW` wp:178 — each labelled in the
wp:15-83 header, none shipped-authored), plus formula inventions in rows
6/16/19. MISSING authored fields: second_fog, volumetric start/near-fade,
4× moon_light extras, moon.position, sun_height, local_volumetric_fog_density,
camera_wetness, wet_surfaces_only, niagara_asset, whole wind group (5),
7× postprocess, SkyAtmosphere (6), Lumen/LocalExposure extras, lightning (4),
effects (6), tracked_surfaces (2).

## (c) HairStrands — ABSENT shipped use (static hair cards only)

Commands + output:

```
find ../TAT-2/extracted/json \( -iname "*groom*" -o -iname "*strand*" \) | wc -l   # -> 3, ALL false positives:
  Art/Environment/OldManor/SM_OldManor_Window_LivingRoom{,_Glass}.json + Props/LivingRoom/  ("LivingRoom" contains "groom")
grep -rl "GroomAsset" ../TAT-2/extracted/json/ | wc -l                            # -> 0
grep -rho "UGroomAsset|GroomComponent|HairStrands" ../TAT-2/extracted/json/ | sort | uniq -c  # -> (no output)
grep -c "HairStrand|Groom" ../TAT-2/tools/ue4ss/output/CXXHeaderDump/TAT.hpp       # -> 0
ls ../TAT-2/tools/ue4ss/output/CXXHeaderDump/ | grep -i "^Hair"                   # -> HairStrandsCore{,_enums}.hpp, HairStrandsDeformer{,_enums}.hpp (ENGINE headers only)
find ../TAT-2/extracted/json -iname "*hair*" | wc -l                              # -> 114 (hair cards/textures/anim, no groom)
```

Skeletal-mesh check (python over `SK_ThiefNisha_Dyn__Head_Hair_*.json`,
`SK_ThiefCotter__Head_Hair*.json`): every `SkeletalMesh` object props =
`[Skeleton, LODInfo, bHasVertexColors, PhysicsAsset, PostProcessAnimBlueprint,
PostProcessAnimBPLODThreshold, SamplingInfo, AssetUserData]` (+ cloth fields
on body meshes); hair-related keys `{}` — no `HairRigData`, no groom binding,
no strand component. `Dyn` = dynamic skeletal body, not dynamic hair.
Hair look comes from textured mesh cards (`Art/Character/Shared/Hair/
MI_Hair_*.json`, `T_Hair_*.json`; CivFemale/CivMale Fur/Hair MIs/textures;
GuardEnforcer hair MIs).

r2wave (`grep -rn -i "groom|strand|dynhair" docs/loop/cycle5/r2wave/`):
5 files mention HairStrands, all engine-machinery registration stubs, zero
gameplay use — `agent_011.md:48` cvar stub `r.HairStrands.Visibility.
UseNaiveSWRaster`; `agent_084.md:18,40,68-71` HairStrandsCore UClass/shader
registrations, explicitly "(GeometryScriptingCore/HairStrandsCore/
OptimusCore are not in the TAT.hpp…)"; `agent_085.md:44,46,86-87,170`
OptimusGroomWriteDataInterface / FHairStrandsInstanceCommonParameters
registrar, "No TAT.hpp symbol names provable". Manifest enables the engine
plugin (HairStrandsCore/Deformer/Runtime modules) — availability only.

**Verdict (c): ABSENT.** No groom/strand asset, component, or TAT.hpp symbol
ships in content. Hair is baked skeletal-mesh geometry + alpha cards, which
the port already renders as ordinary skeletal meshes. Nothing to port;
plugin is engine-default enablement.

## (d) VirtualHeightfieldMesh — ABSENT shipped use

Commands + output:

```
find ../TAT-2/extracted/json -iname "*Heightfield*" | wc -l                       # -> 0
grep -rl "VirtualHeightfield" ../TAT-2/extracted/json/ | wc -l                    # -> 0
grep -c "VirtualHeightfield|HeightfieldMesh" ../TAT-2/tools/ue4ss/output/CXXHeaderDump/TAT.hpp  # -> 0
grep -rn "VirtualHeightfield|Heightfield" docs/loop/cycle5/r2wave/                # -> 7 hits, all unrelated:
  agent_012.md:13-15 r.LumenScene.Heightfield.* cvar stubs (Lumen froxel culling)
  agent_024.md:44 Chaos "HeightField" shape ToString; agent_049.md:48,64 RWHeightFieldAtlas shader appender
```

CXX header exists (`VirtualHeightfieldMesh.hpp`: `AVirtualHeightfieldMesh`,
`UVirtualHeightfieldMeshComponent` with `VirtualTexture`, `MinMaxTexture`,
LOD fields) and the manifest enables Runtime+Editor modules — engine
defaults, exactly the PLUGIN_AUDIT caveat (`docs/PLUGIN_AUDIT.md:635-640`).
Zero placed actors, zero assets, zero TAT.hpp references.

**Verdict (d): ABSENT.** No shipped use provable. Disposition as
engine-default no-port (see action list wording).

## (e) Volumetrics fog — authored census vs port handling (VFX coordinate note, READ-ONLY)

Engine Volumetrics plugin: manifest Modules ABSENT (content/BP-only,
`docs/PLUGIN_AUDIT.md:642-646`). Shipped fog is three distinct systems —
do not conflate them:

1. **ExponentialHeightFog** (UE native, inside `ATATWeatherPreset`):
   fields per §b rows 1-6. Placed map actor: **1**
   (`Maps/Menus/MainMenu/BeautifulCorner_Startscreen_Lighting.json`:
   `ExponentialHeightFog_0` + `HeightFogComponent0`, props FogDensity 0.0,
   Falloff 1.152424, SecondFogData {0.0272, 2.0, offset 1.943019},
   Inscattering (0.00598,0.005612,0.010417), bEnableVolumetricFog true,
   Scatter −0.088, Albedo (199,145,255)/255, Emissive (0.002448,0.005913,0.01),
   Extinction 0.8). Census command: python `Class` contains
   `ExponentialHeightFog` over all `Maps/**/*.json` → 2 objects (actor +
   component), 1 actor. Gameplay maps get height fog from the weather
   preset component instead of a placed actor.
2. **BP_LocalFog_Volume** (project BP, Cube + `MI_LocalVolumetricFog_*`):
   **27 actors**, all in `Maps/Guildhall/Guildhall_LocalVolumetric.json`
   (census: `"BP_LocalFog_Volume" in Class` → 27). Asset
   `Art/Environment/Weather/LocalVolumetricFog/BP_LocalFog_Volume.json`:
   `Fog_Volume` StaticMeshComponent = Engine Cube, `OverrideMaterials[0]` =
   `MI_LocalVolumetricFog_Outside_A`, NoCollision, RelativeLocation z50.
   Material instances carry the authored params the port should consume:
   `MI_LocalVolumetricFog_Outside_Preset_A`: Color (0.5,0.5,0.5),
   Emissive (0.427083,0.354167,0.5), EdgeFalloff 0.75, Shape 0.6,
   NearFadeDistance 0.0, **Global Multiplier 0.05**, Noise Blend 0.25,
   Multiply 1.0, Power −2.0, NoiseSize (−0.002,−0.001,−0.002),
   Speed 0.025; `MI_LocalVolumetricFog_Outside_A`: Color white,
   EdgeFalloff 0.5, Shape 0.624, Opacity 0.5, NearFadeDistance 8000,
   Global Multiplier 1.0, Multiply 15.42, Power −0.136567, Speed 0.005;
   `..._Preset_A_Roofs`: EdgeFalloff 1.0, rest as Preset_A.
3. **BP_Spline_UltraVolumetrics** (ThirdParty UltraVolumetrics BP):
   **15 actors** (`"BP_Spline_UltraVolumetrics" in Class` census):
   Guildhall_LightingNoGameplay 6, Guildhall_PeripheryA 3,
   BeautifulCorner_Startscreen_P 2, MissionLobby_Geo3 2,
   Guildhall_Geometry 1, OldManor_Geo 1. Sample actor props:
   `Use Distance Fields?` true, `Distance Field - Height` 40.0,
   `Distance Field - Contrast` 2.0, `Opacity` 0.5, `Color`
   (0.266217,0.302437,0.461805), `StaticMeshes` [4× StaticMeshComponent],
   `Material` MID. CDO defaults add SourceMat/QualityPreset/
   Shape Edge Falloff/Self Shadow/Noise Size/Panning Speed/Far+Near Fade.
   Raw string hits 763 are mostly component/outer refs — actor count is 15.

Port fog handling today (coordinate note for VFX scope — do not edit here):

- **Height fog**: `weather_profile.gd` consumes preset `fog.*` (§b rows
  1–6) into Godot Environment fog + volumetric fog (wp:1345-1477). This is
  the *global* preset fog. Correct owner; gaps are the MISSING fields in §b.
- **Local fog volumes**: `level_loader.gd` DOES build these —
  `_build_fog_volumes()` level_loader.gd:6983-7032, gated by
  `_is_fog_volume_override()` :6965-6969 (`LocalVolumetricFog` in override
  material path), dispatched at :7274-7275. It reads authored
  `Global Multiplier`→density (clamp [0.05,1.5], default 0.05), `EdgeFalloff`
  →`edge_fade=1−edge`, `Color`→albedo, `Emissive Color`→emission×0.08
  (:6996-7010, inventions: ×0.08 gain + clamp, labelled #314 comment
  :6972-6981). Producer side: `fog_volumes` accumulator (:3749, :5749-5751,
  `ctx["fog_volume"]` :9842-9843). **Gap**: loader consumes only 4 of ~14
  authored MI params (Shape, NearFadeDistance, Noise Blend, Multiply,
  Power, NoiseSize, Speed, Opacity unread); Godot FogMaterial has no slots
  for most — honest UNKNOWN, not invention, but the 4 consumed mappings
  (esp. ×0.08 emission) need capture proof or removal. Also note the env
  `volumetric_fog_*` block (wp:1416-1477) and these FogVolumes are separate
  systems in Godot; no double-count bug found, but VFX must not "unify" them.
- **Spline UltraVolumetrics**: **zero port consumption**
  (`grep -rn UltraVolumetric game/src tools/*.py` → no hits). Loader spline
  code (`normalize_spline` level_loader.gd:3458+, spline mesh deform) handles
  spline *meshes*, not fog spline actors; producer `splines` bucket (:3752)
  does not carry fog fields. 15 authored actors with Opacity/Color/DF params
  are currently dropped. This is VFX-scope REAP work, not world-scope edits.

**Verdict (e):** Volumetrics plugin = DATA-ONLY confirmed. Shipped fog =
1 placed ExponentialHeightFog actor + preset HeightFogComponents + 27
LocalFog volumes (port builds them, partially) + 15 UltraVolumetrics spline
actors (port drops them entirely).

## Foyer Text3D boundary (REAP-UI owned — do not edit from REAP-WORLD)

`game/src/core/foyer_dressing.gd` (339 lines). Text3D sign-plate code owned
by REAP-UI (`docs/loop/cycle6/REAP_PLAN.md:50` "signs only"):

- Constants: `PLAQUE_TEXT` :60-63, `PLAQUES` :66-77 (authored strings
  "Basement\nStairs"→WealthyA, "WC"→CommonC, doc :57-59; placements :64-65).
- Dispatch: `build()` calls `_add_plaque_text` at :110-111.
- Function: `_add_plaque_text(root)` :211-243 (Label3D construction :227-243,
  authored-% offset :223-226).
- Header provenance doc: :14-15, :57-59.

REAP-WORLD boundary: foyer_dressing non-sign code (`_repair_emitter_bulbs`
:118-144, `_repair_cyan_node` :148-207, `_add_floor_plate` :247-278) is
survey-only in this dossier; no edits proposed to any of it from world scope.

## Level_loader ivy-token survey (READ-ONLY handoff for programmer)

No `MainIvyGen`/`DynamicIvyGen`/`GenerateIvy` code exists in `game/src`
(`grep MainIvyGen|DynamicIvyGen|IvyGen game/src` → 0 hits). Ivy handling is
purely token-based classification of *mesh/material paths*:

| Site | Lines | Function/const | Effect |
|---|---|---|---|
| `FOLIAGE_TOKENS` | level_loader.gd:480-483 | const (used by `_is_authored_foliage` :1518-1529) | `"ivy"` in material path/albedo → authored-foliage → MSM_TwoSidedFoliage backlight stand-in |
| `CLUTTER_TOKENS` | level_loader.gd:663-666 | const | `"ivy"` mesh token → clutter: no shadow + distance fade (`_apply_culling_policy` :6198-6206, `_culling_policy_signature` :6222-6232), no collision (:7446-7452 `is_clutter` gate), culled-item branch (:8046) |
| `_heuristic_shape` | level_loader.gd:2632-2634 | `"ivy" in low_u` → `is_nonblocking` | pre-W9 AABB heuristic fallback only; authored-collision path unaffected |
| `audio_manager.gd:405` | footstep surface map | `"earth": [..., "ivy"]` | Wwise surface tag only; authored physmat is `SurfaceType13` (`MaterialLibrary/Surface/Physics/Ivy.json`) — consistent, keep |

Tokens are heuristics over UE paths, correctly labelled Port-only in loader
comments. They are NOT a generator and must not grow one (see action list).

## Programmer action list

### weather_profile.gd — CUT (fabricated / unanchored, with why)

No function is wholesale-fabricated: every getter reads a generated authored
field. Cuts are constants/formulas, not functions:

- `FOG_DENSITY_SCALE` (wp:98) + `FOG_HEIGHT_DENSITY_SCALE` (wp:102): KF
  capture calibrations, honestly STILL_UNVERIFIED (wp:15-63). Keep ONLY as
  labelled calibration; do not present as unit conversion. If cut: fog reads
  authored density verbatim — expect unreadable streets (documented wp:21-23
  plain-0.01 failure). Recommendation: keep, labelled; needs UE height-fog
  shader RE to replace (Ghidra lane, not world scope).
- `MOON_ENERGY_SCALE` ×10 + clamps (wp:121-126, applied wp:890): same class.
  Keep labelled.
- `AMBIENT_UE_TO_GODOT` 0.08 (wp:140, applied wp:966): tuned substitute for
  IBL (wp:134-153). Keep labelled; IBL path already exists (`sky_ibl_state`
  wp:828, `ibl_ambient_energy` wp:996).
- `BLOOM_TO_GLOW` 0.02 (wp:178, applied wp:1166): calibration, keep labelled.
- `NIGHT_EXPOSURE` 1.15 max-floor (wp:165, applied wp:1578): INVENTED floor —
  overrides authored `auto_exposure_bias` whenever bias < log2(1.15).
  Candidate: delete max-floor, ship authored `pow(2,bias)` (wp:1153) only.
- Den fog-compensation block (`DEN_FOG_ENERGY_*` wp:185-190, applied
  wp:1371-1385, `_clamped_fog_compensation` wp:287-320): INVENTED formula
  (targets 0.06/0.025 labelled "STILL_UNVERIFIED pinned tuning" wp:186-188).
  Candidate: delete compensation, ship authored inscattering verbatim like
  outdoor path (wp:1361-1365).
- Volumetric length/density formulas (wp:1454-1459: `maxf(vol_dist*2.5,120)`,
  `0.0035*ext+(0.002 if low)`): INVENTED, labelled STILL_UNVERIFIED wp:1453.
  Candidate: set length = authored `volumetric_distance`×0.01 verbatim
  (already computed wp:1433-1437) and density from extinction verbatim, or
  disable volumetric fog until shader RE lands.
- `apply_fallback_environment` (wp:372-387): invented fallback colours
  (0.02,0.028,0.055) etc., honestly Port-only (wp:370-371) and byte-identical
  to mission_controller duplicate. Cut only with integrator swap (doc says so).
- Inert named constants kept for pins (`FOG_SKY_AFFECT_FLOOR` wp:110,
  `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR` wp:114, `FOG_HAZE_LUMA_FLOOR` wp:119):
  neutral 0.0, documented deletions. Harmless; delete only with pin updates.

### weather_profile.gd / weather_visuals.gd — ALIGN (authored vs port)

1. `sky.sun_height` (authored, e.g. Gloomy 0.307198): read it in
   `make_sky` (wv:546-557) instead of pitch-derived `_sun_h`; delete stale
   "producer-emit gap" comment (field IS generated by parse_weather).
2. `moon.position` (authored, Gloomy −0.584992): consume in moon disc
   placement (wv:623-628 uses light basis only) or document as unused-MPC.
3. `fog.second_fog` (authored {density, height_falloff, height_offset}):
   Godot has no second-fog slot — document UNKNOWN, do not fake-blend.
4. `fog.volumetric_start_distance` / `volumetric_near_fade_in_distance`:
   map to Godot volumetric near-fade if slot exists, else UNKNOWN-note.
5. `moon_light.source_soft_angle/specular_scale/indirect_lighting_intensity/
   volumetric_scattering_intensity` (authored 50.0/0.25/2.0/6.0 Gloomy):
   no Godot DirectionalLight3D slots for soft-angle/specular/indirect —
   UNKNOWN-note; volumetric_scattering could scale volumetric fog emission
   but needs capture proof first.
6. `sky.local_volumetric_fog_density` (authored 1.25 Gloomy): feeds MPC in
   shipped build; port has no MPC consumer — UNKNOWN-note.
7. `rain.camera_wetness` (1.0), `rain.wet_surfaces_only`, `rain.niagara_asset`:
   lens-rain intensity (wv:961-994) should read camera_wetness; others UNKNOWN.
8. Postprocess `white_temp/vignette_intensity/film_slope/film_toe/
   gamma_highlights/gain/gain_highlights` (authored, e.g. WhiteTemp 5820,
   Vignette 0.5152): Godot adjustment slots absent for most — keep getter-only
   (already wp:58-60 stance), add explicit getters or delete generated keys.
9. Wind group + lightning + effects + tracked_surfaces (all authored +
   generated, zero consumers): either RE the MPC/Niagara consumers
   (TAT.hpp:6952-6997 MPC setters, OnTickWind/Rain) or stop generating keys
   in parse_weather and document as STILL_UNVERIFIED. Do not invent wind.
10. `DynamicShadowDistanceMovableLight` (MidnightClear/BloodMoon DL):
    shadow-distance slot exists in Godot (`directional_shadow_max_distance`)
    — authored value available chain-merged; wire or UNKNOWN-note.

### Ivy consumption design (what placed-param data exists to consume)

There is **no generator-parameter data to consume** — do NOT build a
procedural ivy generator. Consume the static bake:

- Producer: emit placements for `BP_IvyNanite{A,B,C,D}_C` actors + Old Manor
  ISM instances. Exact JSON keys in source dumps: actor `Class`
  (`BlueprintGeneratedClass'/Game/Art/Environment/Nature/Ivy/BP_IvyNaniteX.BP_IvyNaniteX_C'`),
  `Name`, `ActorLabel`, component `Properties.StaticMesh.ObjectPath`
  (`/Game/Art/Environment/Nature/Ivy/ML/SM_IvyNaniteX.2`), transform from the
  StaticMeshComponent `RelativeLocation/Rotation/Scale3D` (producer's merged
  props path, same as other SM actors). ISM: `Properties.StaticMesh`,
  `InstancingRandomSeed`, `PerInstanceSMData` transforms.
- Loader: treat as ordinary static meshes. Existing `CLUTTER_TOKENS` "ivy"
  membership (level_loader.gd:665) already gives no-shadow/cull/no-collide —
  verify against authored `BodyInstance CollisionProfileName BlockAll` +
  `Mobility Stationary` (BP asset): authored says BlockAll, port clutter says
  never-collide. REAP must pick authored BlockAll OR rebut with evidence;
  silent mismatch is the one real ivy bug to fix.
- Materials: `MI_IvyNanite_{Leaves,Root}` via existing material DB.
- Audio: physmat `SurfaceType13` already mapped (`audio_manager.gd:405`).

### Hair / VHM disposition wording (paste-ready, cited)

HairStrands — ENGINE-ENABLED-NO-PORT:
"Engine HairStrands plugin is enabled in the shipped manifest
(HairStrandsCore/Deformer/Runtime modules) but has no shipped content use:
0 GroomAsset files and 0 HairStrand/Groom symbols in TAT.hpp
(`grep -c` = 0); hair ships as static skeletal-mesh cards
(SK_Thief*_Dyn__Head_Hair_* with no groom properties). Port renders authored
skeletal hair meshes directly; no strand system to port."
(reap-world-re.md §c)

VirtualHeightfieldMesh — ENGINE-ENABLED-NO-PORT:
"Engine VirtualHeightfieldMesh plugin is enabled (Runtime module) but unused:
0 extracted heightfield assets, 0 TAT.hpp references, 0 placed actors;
r2wave heightfield hits are Lumen froxel cvars only. Terrain/VT rendering
follows the port level/world path; no VHM consumer exists to port."
(reap-world-re.md §d)

---

## Implementation notes (programmer, REAP-WORLD — appended post-implementation)

Scope edited: `game/src/core/weather_profile.gd`, `weather_visuals.gd`,
`foyer_dressing.gd` (non-sign only), this dossier. `level_loader.gd`
read-only, untouched. No commit (lead commits after validator).
Orig line refs below are pre-edit `HEAD` lines (dossier cites verified
against live files before editing).

### CUTS (fabricated behaviour deleted)

- **NIGHT_EXPOSURE max-floor** — const wp:165 + rationale comment
  wp:155-164 deleted (tombstone wp:168); application wp:1578
  `maxf(env.tonemap_exposure, NIGHT_EXPOSURE)` deleted. Night AGX keeps
  authored `tonemap_exposure()` `pow(2,bias)` (wp:1153) only.
  `stage_grade_values` (wp:853) likewise ships authored
  `tonemap_exposure(preset)` (null → 1.0), so the prep-stage consumer
  (`mission_prep_ui.gd:991`) follows automatically.
- **Den fog-energy compensation** — `FOG_ENERGY_COMP_MAX` wp:181,
  `DEN_FOG_ENERGY_COMP_MAX` wp:185, `DEN_FOG_ENERGY_TARGET_LOW/HIGH`
  wp:189-190 (+docs wp:179-188) deleted; `_clamped_fog_compensation`
  wp:287-320, `fog_clamp_total()` wp:326-327 and clamp-count vars
  wp:262-263 deleted (dead with their only writer); application
  wp:1371-1385 deleted. Indoor branch now ships
  `env.fog_light_color = fog_c` verbatim (orig wp:1364-1365) exactly
  like the outdoor `fog_haze_color` path; `fog_light_energy` /
  `fog_aerial_perspective` stay at engine defaults (cut note wp:1342).
- **Volumetric length/density formulas** — wp:1454
  (`60.0 if Den else maxf(vol_dist_m*2.5,120.0)`) and wp:1455-1459
  (`clamp(0.0035*ext+(0.002 if low),0.001,0.012)`) deleted. No honest
  verbatim mapping exists for density: length could map from authored
  `volumetric_distance` ×0.01 (orig wp:1433-1437 `vol_dist_m`), but
  authored extinction has no labelled Godot density scale (0.0035 was
  the invented coefficient itself, not a named calibration). Per
  brief, the whole volumetric application is DISABLED with explicit
  STILL_UNVERIFIED comment (`env.volumetric_fog_enabled = false`);
  anisotropy/albedo/emission assignments removed with it as
  dead-with-disable (62-line block). Re-enable needs UE shader RE.

CUT totals (`git diff --numstat`): weather_profile +97/−160,
weather_visuals +41/−11, foyer_dressing +15/−0; total 171 deletions.
Fabricated-code lines within that: night floor 2 (const+application),
Den consts 4 + helper ~34 + `fog_clamp_total` 2 + application ~15,
volumetric formulas 6 (length 1 + density 5).

Consumer greps (game/src + tools/, run before cutting): deleted symbols
had NO code reader outside weather_profile.gd. `NIGHT_EXPOSURE`:
remaining hits are tombstone comments (wp), doc-only mentions in
`mission_prep_ui.gd:78,107` (out of scope, now stale docs — flagged,
not edited; its code reads `stage_grade_values`), and
`auto_exposure.gd`'s own separate `AEM_FIXED_NIGHT_EXPOSURE` const
(untouched, out of scope; model/meter anchor unchanged).
`DEN_FOG_ENERGY_*` / `FOG_ENERGY_COMP_MAX` /
`_clamped_fog_compensation` / `fog_clamp_total` / `_fog_clamp_*`:
zero external readers. No cut was stopped for an external consumer.

Kept labelled calibrations (untouched): `FOG_DENSITY_SCALE` wp:98,
`FOG_HEIGHT_DENSITY_SCALE` wp:102, `MOON_ENERGY_SCALE` ×10 + clamps
wp:121-126, `AMBIENT_UE_TO_GODOT` 0.08 wp:140, `BLOOM_TO_GLOW` 0.02
wp:178. Header heading reworded "Unit conversions" →
"Calibrations/conversions" (wp:15). `apply_fallback_environment`
(integrator-owned duplicate) and inert pin constants
(`FOG_SKY_AFFECT_FLOOR`, `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR`,
`FOG_HAZE_LUMA_FLOOR`) untouched.

### ALIGNS

- `sky.sun_height` → wv `make_sky` (orig wv:546-557): authored field
  now primary (wv:546); pitch-derived `-pitch/90` kept only as
  labelled fallback when authored absent/non-finite (base/example
  rows generate null). Stale "producer-emit gap" comment deleted.
- `moon.position` → wv:633 UNKNOWN note: generated (−0.584992 gloomy)
  but no recovered authored→placement mapping (MPC-fed in shipped
  build); disc stays basis-derived. No invented mapping.
- `fog.second_fog` → wp:1351 UNKNOWN note (row 5): no Godot slot,
  not fake-blended.
- `fog.volumetric_start_distance` / `volumetric_near_fade_in_distance`
  → UNKNOWN note inside the volumetric-disable comment (row 6).
- `moon_light.source_soft_angle/specular_scale/
  indirect_lighting_intensity/volumetric_scattering_intensity` →
  wp:1603 UNKNOWN note (row 11): no DirectionalLight3D slots.
- `sky.local_volumetric_fog_density` → UNKNOWN note in the
  volumetric-disable comment (row 18): MPC-fed, no port consumer.
- `rain.camera_wetness` → NEW getter `camera_wetness()` wp:1227 +
  wv `make_lens_rain` (wv:979): authored value IS the lens intensity
  when present (authored 0.0 → no layer); absent/invalid returns the
  null sentinel and keeps former rain-intensity behaviour (no
  invented default). Correction to dossier §b row 19 shorthand: the
  generated key is TOP-LEVEL `preset.camera_wetness`
  (`tools/parse_weather.py:559`), not inside `rain{}` (verified in
  sibling generated JSON). `wet_surfaces_only`/`niagara_asset`
  UNKNOWN note at the same site (generated null, no consumer).
- `DynamicShadowDistanceMovableLight` → NOT wired (UNKNOWN note
  wp:1609, row 10): verified absent from generated `moon_light` keys
  in sibling `game/data/generated/weather/*.json`; authored 20000.0
  exists only in extracted CDOs (`BP_WeatherPreset_BloodMoon/
  MidnightClear/Stormy.json`) which `parse_weather.py` does not emit
  (out of scope to edit). `tracked_surfaces.max_distance_cm` (2500)
  is a different field and was not substituted.
- Wind/lightning/effects/tracked_surfaces groups → STILL_UNVERIFIED
  header block wp:91 (rows 20/22). `tools/parse_weather.py` untouched.

### Ivy / Hair / VHM dispositions

- **Ivy**: foyer_dressing.gd surveyed in full — no data-driven
  placement path consuming extracted placements exists (repairs key
  on hardcoded authored POI records or scene suffix scans for
  specific foyer items; no `SM_IvyNanite*` placements in generated
  data). No generator/helper invented; disposition comment at
  foyer_dressing.gd:29-43 (static bake SM_IvyNaniteA-E, AMainIvyGen
  0 placed, producer/loader consumption = core-mass lane).
  Fabricated ivy behaviour cut count = **0**.
  **HANDOFF (core-mass lane, read-only file)**: authored
  `BP_IvyNaniteA` BodyInstance is `CollisionProfileName: BlockAll`
  (extracted `Art/Environment/Nature/Ivy/BP_IvyNaniteA.json`) but
  `level_loader.gd:665` `CLUTTER_TOKENS` includes `"ivy"` →
  never-collide/no-shadow. REAP must pick authored BlockAll or rebut
  with evidence; mismatch flagged here only, not edited.
- **HairStrands / VirtualHeightfieldMesh**: engine-enabled-no-port
  disposition comments with §c/§d citations in the same foyer block
  (foyer_dressing.gd:29-43). No implementation (proven absent).
- Sign-plate boundary respected: single foyer hunk (+15/−0 at
  lines 28-42); `PLAQUE_TEXT` :60-63, `PLAQUES` :66-77, dispatch
  :110-111, `_add_plaque_text` :211-243 and header docs :14-15,:57-59
  byte-identical (verified via `git diff`).

### Validation (verbatim)

- `gdstyle` present (`~/.cargo/bin/gdstyle`). `gdstyle fmt` on the
  three touched files: reformatted weather_profile.gd only;
  `gdstyle fmt --check` clean, exit 0.
- Fresh-tree compile: import first via
  `tools/godot_locked.sh --headless --path game --import` (exit 0),
  then `tools/godot_locked.sh --headless --path game --script
  tools/check_scripts_compile.gd`
  → `scripts checked: 395, broken: 0` (exit 0). Generated weather
  JSON absent in this worktree did NOT break compile (lazy loads);
  `python3 tools/parse_weather.py` was NOT run (not needed).
- Anchor spot-checks (live, ≥10): TAT.hpp:6935-6963 preset shape
  (EnableRain 6944, CameraWetness 6947 @0x2F4, wind group 6949+);
  parse_weather.py:559 camera_wetness emit; sibling generated
  gloomy `sky.sun_height`=0.307198, `moon.position`=−0.584992,
  `camera_wetness`=1.0, `fog.second_fog`={0.12,0.5,−3000},
  `moon_light` soft/spec/indirect/volscat = 50/0.25/2/6;
  extracted `DynamicShadowDistanceMovableLight`=20000.0 (3 presets)
  with no generated key; extracted Gloomy `CameraWetness`=1.0;
  `grep MainIvyGen extracted/json` = 0; level_loader.gd:665
  CLUTTER_TOKENS `"ivy"`; orig wp:1153 `pow(2,bias)`, wp:1578
  floor application, wv:546-557 pitch block (all pre-edit reads).

