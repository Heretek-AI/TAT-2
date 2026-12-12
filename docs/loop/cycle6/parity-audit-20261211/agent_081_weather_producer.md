# Agent 081 — parse_weather / extractor provenance vs dumps (2026-12-12)

Scope: `tools/parse_weather.py`, generated `game/data/generated/weather/*.json` (16), CDO dumps
`extracted/json/Art/Environment/Weather/BP_WeatherPreset_*.json` (16), TAT sky dumps under
`Skybox/`, EngineSky curve dumps in sibling `<TAT-Soruce checkout>` (read-only),
consumer gate in `game/src/core/weather_visuals.gd`/`tat_sky.gdshader`, r2wave `INDEX.md`/`LEDGER.md`/shards.
Read-only except this file. No r2 run: `RefreshMaterial` is Blueprint bytecode (dump `Function`
exports carry no bytecode field), and `INDEX.md`/`LEDGER.md` contain **zero** sky/weather/gradient
hits (grep-verified); the only r2wave weather evidence is the actor-ctor strings
(`agent_071.md`: preset ctor `0x145001b70`, manager ctor `0x144fc1ce0`) — no curve semantics there.

## Census

- 16 preset dumps → 16 generated files. Chains (child→root): `Base`×1, `Base_Skybox`×2,
  `Example1/2/ExampleRainAndWind`×2 (parent `Base`), 9 Skybox presets×3, `MidnightClear_*`×4.
- **Three curve slots** (`Horizon color curve` / `Zenith color curve` / `Cloud color curve`,
  `ObjectProperty`→`CurveLinearColor`, declared in `BP_WeatherPreset_Base_Skybox` ChildProperties
  alongside flat `LinearColor` Horizon/Zenith/Cloud/Overall and the bool
  `Sky Colors determined by sun position`). Merged-CDO slot census: **2 presets** (Gloomy,
  HeavyRain) repoint all three slots to `/Game/Art/Environment/Weather/Skybox/C_Sky_Gradient`;
  **10 presets** (Base_Skybox, BloodMoon, DenseFog, DenseFog_OldManor, DuskStormy, MidnightClear,
  MidnightClear_MissionLobby, MidnightClear_ThievesDen, Stormy, SunriseClear_Skybox) inherit the
  **distinct** EngineSky trio `C_Sky_Horizon_Color`/`C_Sky_Zenith_Color`/`C_Sky_Cloud_Color`;
  **4** (Base, Example1, Example2, ExampleRainAndWind) have **no slots at all**.
- EngineSky dumps exist only in Soruce: `TAT-Soruce/extracted/json/Engine/EngineSky/` —
  Zenith 7 keys/channel, Horizon 6, Cloud 6 (all `RCIM_Cubic`, `FloatCurves[3]` alpha empty).
  This repo's `extracted/json/Engine/Content/EngineSky/` lacks all three (only
  `M_SimpleSkyDome`, `M_Sky_Panning_Clouds2`, `VolumetricClouds/`).
- Key check: `C_Sky_Gradient` FloatCurves[0..2] are **identical, key-for-key**, to
  `C_Sky_Cloud_Color` FloatCurves[0..2]; they differ only in `AdjustSaturation/Brightness/Vibrance`
  (Gradient 0.0/0.03/1.0, Cloud absent). The producer's one hardcoded curve is the *cloud* curve.
- Generated nulls per preset (nested): base 46, example1/2 45, example_rain_and_wind 39,
  base_skybox 21, sunrise 16, dusk_stormy/midnight_clear/den 14, blood_moon/lobby/stormy 11,
  dense_fog/heavy_rain/gloomy 10, dense_fog_old_manor 7.

## Findings

| # | Sev | Finding | Evidence |
|---|---|---|---|
| F1 | **P0** | **Producer invents one curve for all 16 presets; never reads the three CDO slots.** `_sky_gradient_keys()` (`parse_weather.py:181-221`) hardcodes `Skybox/C_Sky_Gradient.json` and emits a single `sky.horizon_curve_gradient` {6,6,6 keys} into every preset (incl. the 4 slot-less Base/Example rows — a false-positive presence, not a null). It drops `FloatCurves[3]` (alpha) and all `Adjust*` fields (`:202` reads only channels 0-2). EngineSky dumps are never opened; `docs/loop/cycle5/team10.md:420-422` claim "CONSUMED-SHIPPED via parse_weather _cdo_color" is false — `_cdo_color` reads only flat `LinearColor`s. | parse_weather.py:181-221,457; merged-CDO slot census above; Soruce EngineSky dumps |
| F2 | **P0** | **The consumer curve gate is therefore always-on and applies to the wrong slot.** `_has_sky_gradient` (`weather_visuals.gd:329-337`) tests presence of the always-emitted `horizon_curve_gradient`; `_branch_sky_color` (`:350-353`) then returns flat CDO colours `_tone_safe`-only (no Overall multiply) for horizon, zenith **and** cloud on all 16 presets; `make_sky` (`:568-571`) sets `sky_gradient_enabled=1.0` whenever present. Shader (`tat_sky.gdshader:251-261`) blends `mix(z_scaled, curve_rgb, w)` where `curve_rgb` is the single gradient = **Cloud-curve keys used as the horizon endpoint**; `z_scaled` is the flat zenith; the Horizon and Zenith curves are used nowhere. The shader header itself admits this (`tat_sky.gdshader:57-59,258-259`, "producer emits ONE gradient for BP's three per-slot curves (04-48)"). | weather_visuals.gd:329-353,568; tat_sky.gdshader:57-59,251-261 |
| F3 | **P1** | **Flat colours are consumed as if they were curve evaluations.** Even for the 2 true curve-branch presets (Gloomy/HeavyRain), BP semantics cited in-code (stmts 31/34/37: curve evaluated at sun-height sets *absolute* Horizon/Zenith/Cloud) would require `eval(slot, sun_height)` per slot; the port instead ships flat CDO values (e.g. Gloomy horizon `[0,0.0588,0.1216]`, zenith `[0,0.0784,0.3059]`) with `_tone_safe`. For the 10 EngineSky presets the correct curve samples differ grossly from flat (e.g. Horizon curve at t≈0 is `[2.0,0.6,0.2]` vs flat `[1.9796,2.5866,3.0]`). | weather_visuals.gd:15-22,318-327; tat_sky.gdshader:41-46; Base_Skybox CDO vs Soruce Horizon dump |
| F4 | **P1** | **The real branch selector is not emitted.** `Sky Colors determined by sun position` is declared in Base_Skybox ChildProperties but appears in **no** dump's CDO `Properties` (verified all 16 + Soruce copies), so its per-preset value is absent from both trees. Producer emits no gate field; consumer substitutes gradient-presence (F2). No producer fix can invent the bool — it must ship `null`/STILL_UNVERIFIED until the BP bytecode/default is recovered. | Base_Skybox ChildProperties; CDO sweep (16/16 absent) |
| F5 | **P2** | **Overall: duplicated, and correct only by accident of F2.** `parse_weather.py:432,436` emit the same CDO `Overall Color` twice (`moon.overall_color` + `sky.overall_color`). In the curve branch BP never sets Overall (MID keeps the MI value: `MI_Sky_Base` Overall `(1,1,1,1)`; `MI_Sky_HeavyRain` has no Overall override) — producer nevertheless ships CDO Overall for Gloomy `0.000237,0.000328,0.0005` / HeavyRain inherit `0.001`. Today F2's always-on gate suppresses the multiply everywhere, which is right only for Gloomy/HeavyRain and wrong for flat-branch presets (stmts 72-75); fixing F2 per-slot without gating Overall reintroduces the bug. What M_Sky does with Overall internally stays TERMINAL STILL_UNVERIFIED (04-50, in-code). | parse_weather.py:432,436; MI_Sky_Base.json, MI_Sky_HeavyRain.json; weather_visuals.gd:318-327 |
| F6 | **P2** | **False null: `fog.sky_atmosphere_ambient_color_scale` is null in 16/16 generated but present in 6.** `parse_weather.py:508-510` runs `_num()` on a `LinearColor` dict → always `None`. Source present (merged fog): BloodMoon `[0,0.059896,0.078125]`, DenseFog (+OldManor child) `[0,0,0]`, MidnightClear (+Lobby/Den descendants) `[0,0.03538,0.078125]`. | parse_weather.py:142-147,508-510; merged fog exports |
| F7 | **P2** | **Dead null: `wind.direction` is null in 16/16 by construction.** `:546` `_norm_vec()` requires `{X,Y,Z}`; source `windDirection` is a Rotator `{Pitch,Yaw,Roll}`. The value is *not* lost — `direction_rotator` (`:537-545`) emits it for the 6 presets that author it (dusk_stormy, example_rain_and_wind, gloomy, heavy_rain, lobby, stormy) — but `direction` is a perpetually-null field any consumer reading it will misread as "absent". | parse_weather.py:537-546; generated wind blocks |
| F8 | **P3** | **Ambiguous null: sunrise `fog.volumetric_start_distance`.** Producer reads `VolumetricFogStartDistance` (`:501-503`); sunrise's merged fog carries `StartDistance=680.00006` instead (other presets author `VolumetricFogStartDistance`: BloodMoon 350, DenseFog 200, MidnightClear 250). Whether these are the same UE property under two names is not proven by the dumps — emit separately, do not alias silently. | parse_weather.py:501-503; merged fog exports |
| F9 | P3 | **Honest nulls (no action):** `moon.distance_offset` (authored only by DenseFog lineage), `fog.directional_inscattering`, `fog.volumetric_distance`, `rain.wet_surfaces_only`, most `wind.*`/`moon.*` on Base/Example rows, `postprocess.gain*` (absent settings) — source-absent in merged CDO/components, correctly `null`. The 4 slot-less presets' sky/moon null blocks are likewise honest *except* the fabricated `horizon_curve_gradient` (F1). | merged-CDO sweep vs generated null census |

## STILL_UNVERIFIED

- Value of `Sky Colors determined by sun position` per preset (selector absent from all CDO dumps; needs BP bytecode recovery — not in r2wave shards, not a targeted-r2/native question since the graph is cooked BP, not native code).
- Per-slot evaluation point semantics beyond the in-code stmt citations (no shard backs stmts 31/34/37/72-75 in `INDEX.md`/`LEDGER.md`).
- M_Sky-internal use of Overall (04-50, terminal in-code) — producer must not claim a multiply beyond the BP-set level.
- `StartDistance` ≡ `VolumetricFogStartDistance` equivalence (F8).

## Exact producer fix spec (`tools/parse_weather.py` only; consumer follow-on noted)

1. **Delete** `_sky_gradient_keys()` (:181-221) and the `sky.horizon_curve_gradient` emit (:457).
2. **Per-slot emit** from the already-merged CDO dict in `parse_preset`: for each of
   `Horizon color curve`/`Zenith color curve`/`Cloud color curve`, resolve `ObjectPath` →
   dump JSON (`/Game/...` → `EX_ROOT/...json`; `/Engine/...` → `EX_ROOT/Engine/...json` after
   vendoring the 3 Soruce EngineSky dumps into `extracted/json/Engine/Content/EngineSky/`
   with provenance noted), and emit
   `sky.curves.{horizon,zenith,cloud} = {asset_path, source, channels_rgb[0..3]}` —
   **all four** FloatCurves (alpha `[]` when empty) plus `adjust_saturation/brightness/vibrance`
   when present — or `null` per slot when the preset authors none (Base/Examples: all three null).
   Refactor the channel reader into a parameterised helper reused by all three slots + the
   TAT `C_Sky_Gradient` (which becomes just the slot target for Gloomy/HeavyRain).
3. **Gate field:** emit `sky.sky_colors_determined_by_sun_position` = CDO value if key present
   else `null` (today: null ×16, STILL_UNVERIFIED — never default it).
4. **Overall:** keep the single canonical `sky.overall_color`; drop the `moon.overall_color`
   duplicate (:432) or mark it a deprecated mirror; do not pre-multiply anything in the producer.
5. **F6:** `sky_atmosphere_ambient_color_scale` via `_norm_color(fog.get("SkyAtmosphereAmbientContributionColorScale"))`.
6. **F7:** delete `wind.direction` (:546); `direction_rotator` is canonical (note breaking-field removal for consumers).
7. **F8:** emit `fog.start_distance` from `StartDistance` alongside `volumetric_start_distance`; no aliasing.
8. **Consumer follow-on (separate change, required for F2/F3):** replace `_has_sky_gradient`/
   `_branch_sky_color` with per-slot gates — horizon←Horizon curve, zenith←Zenith curve,
   cloud←Cloud curve, each evaluated at runtime `sky_sun_height`; Overall multiply only on the
   flat branch; unknown gate/slot → flat+Overall with a counted warning, never silent `_tone_safe`.
9. **Golden pins:** Base_Skybox trio = 6/7/6 keys, three distinct sources; Gloomy/HeavyRain =
   three slots, same `C_Sky_Gradient` source; Base/Examples = three nulls; `sky_atmosphere_*`
   non-null ×6 with the F6 values; regenerate via `producer_cli` check.

## Bottom line

The flat-colour/armature data in `parse_weather.py` is faithful (incl. honest nulls, F9), but the
curve path is fabricated at the producer: one hardcoded cloud-identical curve stamped on all 16
presets (F1), an always-on consumer gate keyed to that stamp (F2), flat colours standing in for
per-slot curve evaluations (F3), and the true branch selector unemitted (F4) — plus two
parser-caused false/dead nulls (F6/F7). Fix is producer-side per-slot curve emission from the
merged CDO slots (spec above); until the gate bool is recovered, curve-vs-flat per preset stays
STILL_UNVERIFIED and must fail visible, not default to the gradient.
