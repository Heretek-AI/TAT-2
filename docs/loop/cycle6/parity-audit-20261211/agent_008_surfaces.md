# Parity audit 008 — decals, ground/wetness, puddles, landscape surfaces

Scope read-only + this report. Sources: ROSTER.md:26; r2wave INDEX/LEDGER +
agent_071 (puddle cluster); extracted/json material/landscape/weather dumps;
`game/data/generated/` levels/materials/weather; port consumers
`level_loader.gd`, `tat_landscape.gdshader`, `weather_profile.gd`,
`surface_resolver.gd`, `vfx_manager.gd`, `slip_puddle.gd`; footage frames in
`/tmp/opencode/parity-audit/agent_008/` (t240–t2100). No new r2 run needed:
existing shard evidence + strings census sufficed (see §5).

## 1. Census (generated data, counted this audit)

- Levels: 107 `.tatlevel.json`; **675 decal actors, 210 landscape components**,
  only 19 files carry either.
- Decal materials (top): `M_Decal_Puddle` ×130; dirt decals
  (`MI_DirtDecalA/B*`) ≈330; `MI_DecalPaperA` ×37, `MI_DecalGrime` ×26,
  moss ×57, posters/paper scraps ≈45, dragmarks ×12, glyph ×8, rust ×8.
  Puddle decals concentrate in FTUE_Geometry (55/120), OldManor_Geo (44/292),
  Building_Guildhall_POI_3rdFloor (15/18), Guildhall_PeripheryA (5/90).
- Landscape layer allocations (210 components): GroundA ×170, GrassA ×136,
  CobbleA ×29, CobbleB ×6, RockTileA ×3, **Puddle ×19, GroundWet ×5**,
  LandscapeVisibilityLayerInfo ×21.
- Weather presets: 16 files carry `ground_wetness` — 1.0 ×5 (gloomy,
  heavy_rain, dusk_stormy, blood_moon, example_rain_and_wind), 0.5 ×5,
  0.333 ×1 (sunrise_clear_skybox), 0.0 ×4 (`game/data/generated/weather/*.json`).
- Materials with authored switch `Enable Rain Effect ?`: **150 of 1632** in
  `materials.json`; `MF_RainPuddles` is referenced by MI_Landscape and many
  environment/prop MIs (e.g. `MI_RoofSlateA.json:1555`, `MI_CivicMarbleA_MossLayer.json:2757`).

## 2. Three distinct "puddle" systems (do not conflate)

1. **Landscape Puddle layer** — weightmap layer → `MF_Puddle` +
   `MF_Landscape_RainPuddles` in `M_Landscape.json:607-608,1419-1420`;
   PhysMat `Puddle` = `SurfaceType5` (`extracted/.../Physics/Puddle.json:17`).
2. **Static decal actors** — `M_Decal_Puddle` (DeferredDecal,
   BLEND_TranslucentGreyTransmittance, PhysMat slot 6 = Puddle;
   `M_Decal_Puddle.json:9-14`) and `M_Puddle_Inst` (parent `M_Puddle`,
   PhysMat Puddle, PuddleColor alpha 0.6952, no albedo). `BP_Puddle_C` =
   DecalComponent + InteractionBoxTrigger (`BP_Puddle.json:20-40`).
3. **Gameplay `ATATPuddleCluster`** (TAT.hpp:5824-5881, size 0x5A8) — MagicSlime/
   goo damage/slip actor with health/weather/angle decay fields; r2 shard
   agent_071 row `0x144fe0e10` (3452 B, 12 ch) binds
   `_OnPuddleComponentBeginOverlap/EndOverlap`. Port = `slip_puddle.gd`.

`GroundWet` is a fourth concept: landscape layer (`GroundWet_LayerInfo.json:9-12`)
whose PhysMat is **also SurfaceType5** — identical to Puddle — so
`surface_resolver.gd:371-375` correctly collapses both to audio layer `Puddle`.

## 3. Findings

### F1 (high) — Preset `GroundWetness` never reaches landscape surfaces
`WeatherProfile.ground_wetness()` (`weather_profile.gd:1214-1216`, anchor
`ATATWeatherPreset::GroundWetness@0x2F0`, TAT.hpp:6946) feeds only the
non-landscape street pass `_apply_street_wet` (`level_loader.gd:1322-1327`:
roughness ×(1−0.3·wet) floor 0.04, albedo ×(1−0.18·wet)), token-scoped by
`WET_GROUND_TOKENS` (`level_loader.gd:90`) + the Enable-Rain switch.
`tat_landscape.gdshader` has **no wetness uniform**: its wet response is driven
solely by the authored GroundWet weightmap channel (*0.18 darken,
rough 0.9→0.42, lines 148-169), present in only 5/210 allocations. Guildhall
(map→gloomy, wetness 1.0) landscape streets therefore stay at authored dry
roughness in the port while adjacent street meshes soak — an inconsistent seam.
Native consumption of GroundWetness: `STILL_UNVERIFIED` (strings census shows
exactly 1 hit; no r2 consumer tabled).

### F2 (high) — Landscape puddle ripple is animated flipbook in shipped; port is static
`M_Landscape.json` references `MF_FlipBook` (×6, e.g. :559) and
`T_RippleNormal_FlipBook` (:1697-1699); MI_Landscape authors `Wetness Range
Low/High = 0.0/1.0` with no PuddleSettings vector (`MI_Landscape.json:93-108`),
so animating defaults live in the unread MF graph. Port binds static
`T_Decal_Puddle_1_Normal/Opacity` with `uv_scale=12.0` (`level_loader.gd:11672-11680,11713`;
no anchor cited for 12.0 — `STILL_UNVERIFIED` tiling). No time-based ripple.

### F3 (high) — `M_Decal_Puddle` decals use the wrong authored maps and no specular response
Authored: map=`Puddlemap3`, normal=`T_ChunkyMudA_N`, fade-out=`T_NoiseCloudA`,
scalars Strength 3.0 / Falloff 1.0 / Flow Speed 0.01, PuddleColor
(0.0275,0.0275,0.0157) (`M_Decal_Puddle.json:28-42,104-141`; all three textures
exist under `game/assets/ue/Raw/.../Nature/Decals/`). Port `_puddle_decal_verdict`
(`level_loader.gd:9456-9506`) instead bakes `T_Decal_Puddle_1_Opacity` alpha ×
PuddleColor and normal=`T_Decal_Puddle_1_Normal` — neither is this material's
map. `_build_decals` (`:9552-9568`) sets only albedo/normal/modulate +
distance fade: no roughness/metallic, so the 130 authored puddle decals render
as matte dark decals, not grey-transmittance specular pools. Flow-speed
animation and noise fade-out absent.

### F4 (medium) — `M_Puddle_Inst(2)` puddles silently dropped
Guildhall POI authors 2; verdict path rejects them (no albedo, PuddleColor only
in `vectors`, which `_is_decal_material_usable` never reads except the exact
`M_Decal_Puddle` path, `:9375-9441`). Counted as unresolved, never substituted —
honest, but those authored wet spots are missing. Same token-strictness rejects
any decal whose cooked albedo stem shares no ≥4-char token (by design, :9360-9372).

### F5 (medium) — Decal caps/fades are port-only numbers
`MAX_DECALS_PER_MAP=256` (`level_loader.gd:578`) drops authored decals on
OldManor_Geo-class maps (292 authored); distance fade 45→60 m (:579-580,9561-9563)
has no cited anchor. UE decal fade/sort behaviour `STILL_UNVERIFIED`.

### F6 (medium) — Footprint decals: always-on, wrong mask source, surface-blind
`thief_character.gd:3437` spawns on every footstep; `vfx_manager.gd:29,654-692`
uses crate-decal luminance (`T_Crate_Decal_D`) as the alpha mask for authored
`NS_MagicMarker_Footstep`/`MI_FootSteps_ThievesTrail`, cap 24, flat quad at
+0.012 m with no slope/surface conformance and no wet/puddle variant (same quad
in puddles). The header itself flags the open question (`vfx_manager.gd:25-28`):
authored carrier is a *thief-vision* trail — gating `STILL_UNVERIFIED`.
Lifetime 20.0 s / fade 0.0 are authored parameter defaults but units are
labelled unverified (:659-660,720-723). Footage at 07:00 (t420, prone close-up)
shows no visible footprint decals in normal view.

### F7 (medium) — Procedural rain puddles on non-landscape materials mostly absent
150 materials carry `Enable Rain Effect ?` + `MF_RainPuddles` params
(PuddleEdgeSharpness, Reduce Cavity Wetness, Wetness Range, Edge Wetness
Multiplier — e.g. `MI_RoofSlateA.json:37,273-308`). Port reproduces only the
street-token subset as a uniform roughness/albedo tweak (F1); roofs, walls,
props keep dry ORM roughness. Cavity/edge-driven puddle masks `STILL_UNVERIFIED`
(graph unread). Overlaps agents 006/074.

### F8 (low, honest) — Gameplay puddle visuals/decay
`slip_puddle.gd:132-152` renders a flat emissive disc in authored PuddleColor
(0.6035,0.0943,0.8177) — cooked `M_MagicSlime_Decal` texture unrecoverable,
documented. Health decay from weather/angle and player friction/braking ×0 legs
are documented skips (:186,391-393), matching TAT.hpp:5829-5830 fields existing
but native body untabled beyond agent_071's binding routine.

## 4. Footage comparison (timestamps = video time)

Exterior approach 05:30–08:30 (t330/t360/t390/t420/t450/t480/t510 frames):
cobble/dirt streets read **matte-dark with diffuse lamp pools; no mirror-like
puddle reflections** at any sampled second; light precipitation specks at
07:30 (t450). Interiors (t720+) show dry floors. This is consistent with
darkening + roughness drop, **not** with roughness→0.04 mirror — so the port's
landscape `ROUGHNESS=mix(...,0.04,puddle)` (`tat_landscape.gdshader:168`) and
street floor 0.04 likely **overshoot** where Puddle weight is high, even though
F3's decals undershoot (matte). Whether the footage preset is gloomy (wetness
1.0) is `STILL_UNVERIFIED` — no HUD/weather readout sampled.

## 5. Unknowns / evidence limits

- `MF_RainPuddles.json`, `MF_Landscape_RainPuddles.json`, `MF_Puddle.json`,
  `MF_GroundWet.json` are StateId-only stubs (13 lines each): graph semantics
  (cavity mask, flow, flipbook timing) unread — all such behaviour above is
  inferred from parameter names + ReferencedTextures only.
- Native `GroundWetness` consumer not tabled in any r2 shard (grep of
  `docs/loop/cycle5/r2wave/agent_*.md`: only agent_071 puddle-cluster binding,
  agent_048 `DecalComponent` census byte-scan, agent_086 `NumberOfLandscapes`
  stat). No targeted r2 run this audit; strings.txt: 1× `GroundWetness`.
- Decal fade range, landscape `uv_scale=12`, footprint gating: `STILL_UNVERIFIED`.
