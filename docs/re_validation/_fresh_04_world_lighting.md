# _fresh_04 — World / Lighting / Weather (FRESH RE validation, FINAL)

- **Branch / HEAD / base:** `rewrite` @ `32fd0e15` (validation target); audit base
  `db3ee7f2`, audited code snapshot `1c8dc3ca` (no Domain-04 code change expected
  between them; every severity-bearing line below re-grepped live at `32fd0e15`).
- **Mode:** STRICT read-only. No make/CI/QA/Godot/Ghidra run, no new extraction.
  Sole write target: this file. **Status: FINAL** — all leaf legs folded or
  lead-self-completed live this turn; no unresolved lane markers remain.
- **Leaf ledger:** L01 fog-scale/producer — lead-self-completed (producer census
  + `Engine.hpp` fog block re-grepped; emission gaps corroborated by L09 census).
  L02 sky/F8/M_Sky — RETURNED complete. L03 fog/volumetric consumer — RETURNED
  complete (1573/1573 lines of `weather_profile.gd`). L04 weather visuals —
  lead-self-completed (veil/coverage/moon/star/cloud drivers re-grepped live).
  L05 colliders — RETURNED substantive (predicate fix; sub-legs folded below).
  L06 light units/AEM — RETURNED complete. L07 Niagara — RETURNED complete
  (censuses recomputed). L08 env writers — lead-self-completed (full writer
  census re-grepped). L09 generated-vs-extracted census — RETURNED complete.
  L10 doc drift — lead-self-completed (REWRITE_SUMMARY + prior-ticket verdicts).
- **Inputs:** `docs/audit_post_rewrite/_fresh_04_levels_lighting_weather.md`
  (47 rows F-04-01…47), `docs/audit_post_rewrite/_fresh_wave2_04_05.md`
  Domain-04 section (27 CONFIRMED / 7 PARTIAL / 0 REFUTED; 1 misnamed field),
  `docs/re_validation/04_world_lighting.md` (79 tickets 04-1…79) +
  `docs/re_validation/_closure_04_05.md` 04-section.
- **Ground truth read this validation:** cue4/cue4b `C_Sky_Gradient` +
  `BP_WeatherPreset_Base_Skybox` bytecode/JSON; `msky_legacy` `M_Sky.uasset/.uexp`
  (presence/sizes only); `tools/ue4ss/output/CXXHeaderDump/Engine.hpp` fog
  (14622–14652), RectLight (22517–22531), SkyAtmosphere (23594–23621),
  PostProcess AEM fields, `Engine_enums.hpp` blend aliases; extracted
  `BP_WeatherPreset_*` CDOs (16 files) + `C_Sky_Gradient.json` +
  `M_Sky.json` CachedExpressionData; generated `weather/*.json` (16 presets +
  `map_weather.json`), `vfx/materials.json` (1629 rows), `vfx/systems.json`
  (120 systems), generated level rect-light records (31 records, 3 active).
- **Format (prescribed-5):**
  `path:start-end` | TAG | P0/P1/P2 | Evidence vs UE5 exact asset/property
  (or `UNVERIFIED - NEEDS UE5 DUMP`) | Fix. Repo-relative paths only.
  Tickets `FRESH-04-NN` renumbered FINAL (cross-ref to F-04/04-NN in evidence).

## Headline verdicts

1. **Niagara blend P0 STANDS** — `blend_add` unconditional
   (`level_niagara.gdshader:19`); only 11/41 placed renderer materials are
   Additive (L07 placed-material census) — translucent/masked majorities render
   additive. Loader's authored blend decode is correct and unused by the shader.
2. **HorizonFalloff (F8): dead-uniform FIXED, semantics invented + mid-dome
   inverted.** Pre-mix curve/denom ×2.88@zenith is **not** final-pixel
   brightening (zenith converges to dark `z_scaled`); defect is mid-dome
   curvature inversion (up=0.5 ≈87.5% bright pre-mix vs disabled branch dark).
   `M_Sky` graph semantics TERMINAL `UNVERIFIED - NEEDS UE5 DUMP`.
3. **0.15 volumetric floor DELETED** (`weather_profile.gd:114` = 0.0, applied
   `:1316`); **0.03 density scale STILL PRESENT** (`:98,:102`) — KF calibration,
   `FogDensity` unitless @0x0230, `0.03` in no UE preset.
4. **Collider predicate FIXED at HEAD** (`level_loader.gd:6170-6180` now tests
   building+curb+total+dropped); residual P1 is consumer enforcement only
   (`mission_controller.gd:1287-1297` log-and-continue, fail-open default).
5. **Menu lift STANDS** (`background_energy_multiplier=1.8` `main_menu.gd:486`,
   `fog_sky_affect=0.5` `:494`) on a preset prep grades 1.0. **Review-env
   invented volumetric lines STAND** (`review_environment.gd:67-71` area).
6. **Single-owner claim FALSE as stated** — `BLOOM_TO_GLOW 0.02` is a single
   *scale*, but exposure/ambient/glow/LUT keep multi-site writers (census in
   FRESH-04-12/13/16). `apply_sky` itself clean; 650× deletion leg holds.
7. **Correction to Wave-2:** DenseFog `EndDistance 20000000` does not exist as a
   field (grep 0 hits); the value is real as `FogCutoffDistance`
   (`BP_WeatherPreset_DenseFog.json:226`). No fabricated property/offset/path
   anywhere else in Domain 04.

## FINAL ledger (58 tickets: P0:1, P1:24, P2:33 — incl. Addendum C FRESH-04-56…58)

| # | Location | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|---|
| FRESH-04-01 | `game/src/core/level_niagara.gdshader:19` + `game/src/core/level_loader.gd:1344-1351,9242-9276` | NIAGARA-BLEND | **P0** | `render_mode unshaded, blend_add` unconditional on the one shared shader; loader sets only tint/base_size/sprite/subuv (never a blend variant). Census recomputed: `materials.json` n=1629 — TranslucentGreyTransmittance 376 / Masked 100 / Additive 92 / AlphaComposite 5 / empty 1056; sprite-material distinct (96): GT 60 / Additive 30 / AC 1 / Masked 1 / missing 4; **placed distinct renderer materials (41): GT 27 / Additive 11 / Masked 1 / AC 1 / missing 1** → ~73% of placed materials render in the wrong blend family. Aliases: `Engine_enums.hpp:501,503,505,509` (Masked=1, Additive=3, AC=5, GT=2). Loader StandardMaterial decode (`:1344-1351`) correct but unused by this shader path. Blocks #279. (F-04-01/40, 04-67) | Split shader/material per authored `render.blend_mode` from `materials.json`; wire loader selection (FRESH-04-55); census the missing-record materials. |
| FRESH-04-02 | `game/src/core/level_niagara.gdshader:38-41,52,69-72,96,103-106` + `game/src/core/level_loader.gd:9128,9401` | INVENTED-SCALE | **P1** | Shader defaults live on every placement: `pulse_speed=2.4` (`:38`), `pulse_amount=0.35`, `hdr_gain=2.0` (`:41`) — setter grep `set_shader_parameter("(hdr_gain\|pulse_speed\|pulse_amount)")` over `game/` = **0 hits**; pulse (`:52`) + shimmer `0.82+0.18sin` (`:103`) × `hdr_gain` (`:104`) invent motion/lift with no UE counterpart (UE colour/motion from bindings/materials). SubUV luminance×2.2 (`:96`) + emissive×2 (`:106`) multipliers invented (grid params themselves authored, uploaded `:9259-9276`). Loader `NIAGARA_ADDITIVE_ALPHA=0.85` (`level_loader.gd:9401`, applied `:9128`) global fiat. (F-04-40 hdr leg, 04-71/76) | Upload authored per-system scalars or delete uniforms; gate any lift behind named `PORT_DECISION`; zero the ×2.2/×2 multipliers or evidence-pin them. |
| FRESH-04-03 | `game/src/core/vfx/niagara_library.gd:28-32,51,74-81,154-190,282-297,352-366` + `tools/parse_vfx.py:211-255` | DROPPED-FIELDS / INVENTED-SCALE | **P1** | Runtime drops authored fields the producer faithfully emits: `alignment`/`facing_mode`/`subimage_blend` never carried into `info()` (shader always camera billboard; placed catalogue sprite rows n=79: VelocityAligned 24 / CustomAlignment 4 / FaceCameraPosition 2 / CustomFacingVector 1 → **28 rows draw wrong**, basis excludes uncatalogued placed asset vs prior 82-row census); `color_add` dropped at light rows (`:189-190` continue; 19 light rows, 7 non-null incl. 40000³×3 — latent, all 4 placed light systems null); mesh path honours `meshes[0]`/first renderer only (`:154-156`), override materials folded to tint only (`:51` labelled); producer emits no `PivotInUVSpace`/mesh pivot (key census negative). Inventions: `FALLBACK_TINTS` substring families (`:74-81`, counted `:9126-9127`) falsify header "no value is invented" (`:386-388`); `BASE_SIZE_BY_CLASS` 0.12/0.18/0.25 (`:28-32`, labelled `PORT_DECISION`). (F-04-40/46 legs, 04-69/70/74/75/78) | Carry alignment/facing/pivot/color_add into `info()`; iterate all mesh renderers or count drops; replace fallback families with authored vectors where resolvable. |
| FRESH-04-04 | `game/src/core/weather_profile.gd:16-27,98,102,688-705,1231` | INVENTED-SCALE | **P1** | `FOG_DENSITY_SCALE := 0.03` (`:98`) + `FOG_HEIGHT_DENSITY_SCALE := 0.03` (`:102`, documented as separate second calibration `:688-689`, applied `:705,:1231`); header admits KF capture calibration "NOT a cm->m derivation" (`:16`). `Engine.hpp:14622` `FogDensity // 0x0230` unitless float, `:14623` `FogHeightFalloff // 0x0234` — no unit/formula/default in dump; `0.03` appears in no extracted preset (densities 0.01–3.0) and no preset authors a 0.03 scale. Prior `04-14[derive]` TERMINAL-STILL_UNVERIFIED as geometry re-confirmed by lead census (no derivation exists in header+dump+presets). (F-04-02, 04-14/52) | Derive from `ExponentialHeightFog.cpp` transmittance or pin `PORT_DECISION` with KF test per axis; keep literals split with separate evidence. |
| FRESH-04-05 | `game/src/core/tat_sky.gdshader:237-254` + `game/src/core/weather_visuals.gd:315-318,485-495` | HORIZONFALLOFF | **P1** | Enabled branch consumes falloff (`zw=pow(clamp(up,0,1),max(horizon_falloff,0.001))` `:253`; upload `weather_visuals.gd:485-495`) — dead-uniform FIXED. Semantics invented: view-up remap `ct=mix(-0.788811,0.813163,(up+1)/2)` (`:238`), horizon-normalisation divide (`:245-247`, comment admits "no BP counterpart" `:240-244`), then `pow(up,f)` zenith mix (`:253-254`) — double-shape. UE BP `RefreshMaterial` (cue4b bytecode `:117-122,:254-317`) `MapRangeUnclamped(Pitch,0,-90,0,1)` → per-slot `GetClampedLinearColorValue` → **absolute** `SetVectorParameterValue` colours at sun-height t; no view-dir mapping/multiply/divide in BP; computed falloff `Lerp(3.0,7.0,\|h\|)`. Direction recomputed from generated `midnight_clear` (horizon `[1.9796,2.5866,3.0]×0.001`; zenith `[0.003,0.0096,0.026]×0.001`): pre-mix ×2.29@up0.5 / ×2.88@zenith, **final zenith = dark `z_scaled` (zw=1)**; mid-dome up=0.5 (f=3.0, zw=0.125) ≈87.5% bright pre-mix vs disabled-branch dark — curvature inverted mid-dome. Graph-internal use `UNVERIFIED - NEEDS UE5 DUMP` (TERMINAL, FRESH-04-05 note in Verified clean). (F-04-03, 04-2/45/46) | Drop divide+`pow` double-shape; sample sun-height absolute semantics or curve-only; KF-probe mid-dome; keep labelled approximation until graph recovery. |
| FRESH-04-06 | `game/src/core/weather_visuals.gd:496-500,315-318` | UNVERIFIED (curve-path liveness) | **P1** | Gradient enabled whenever producer field has ≥3 channels (all 16 presets) — assumes a live UE curve path. UE gate `Sky Colors determined by sun position` **absent from all 16 CDOs** (sole hit = property definition `BP_WeatherPreset_Base_Skybox.json:150` + Refresh read) ⇒ absent=false ⇒ RefreshMaterial takes the **flat branch** by default (bytecode `:554-595`: Horizon/Zenith/Overall/Cloud + authored falloff from instance vars). Curve branch sets only Horizon/Zenith/Cloud, never Overall (`:269,:293,:317`) — Godot's unconditional Overall multiply (`:315-318`) has no curve-branch counterpart. `UpdateSunDirection` ungated (`:601+`) but no BP caller found; native liveness `UNVERIFIED - NEEDS UE5 DUMP`. Drift re-confirmed: Refresh `Lerp(3,7,\|h\|)` (`:329-332`) vs UpdateSunDirection `Lerp(3,8,\|h\|)` (`:767-769`). (04-47/48/49 legs) | Enable curve path only when bound-curve + gate proven live, else flat branch; make Overall follow flat-vs-curve branch; label assumption `PORT_DECISION`. |
| FRESH-04-07 | `tools/parse_weather.py:177-217,441` | UNIFORM (wrong asset) | **P1** | `_sky_gradient_keys()` takes no preset argument, loads single `Skybox/C_Sky_Gradient.json`, assigned identically at `:441` to every preset → generated distinct=1, 16/16 identical `horizon_curve_gradient` (`{source,channels_rgb}`). UE CDO census (two independent scans agree): `C_Sky_Gradient`×3 slots only **2/16** (Gloomy `BP_WeatherPreset_Gloomy.json:96-106`, HeavyRain `:89-99`); 3 distinct Engine curves (`C_Sky_Horizon/Zenith/Cloud_Color`) own **1/16** (`BP_WeatherPreset_Base_Skybox.json:498-508`) + inherited effective **10/16**; none (Base-root chain) **4/16**. **Wrong-asset scope 14/16** incl. all `midnight_clear*` (menu/prep/Den). "`Base CDO`" in prior audits = precisely Base_Skybox CDO. (F-04-14, 04-5/48) | Emit per-preset 3 curve refs from merged CDO chain; fail-closed gradient-off when bound curve JSON missing; add distinct-count census assert. |
| FRESH-04-08 | `game/src/ui/main_menu.gd:468,470,481-495,508,511` | MENU-LIFT / DUAL-WRITER | **P1** | Menu env bypasses `WeatherProfile.apply_environment` (hand `Environment` + `apply_sky` only): ambient 0.45 (`:468`), exposure 0.95 (`:470`), `background_energy_multiplier=1.8` (`:486`), sky_contribution 0.35, hand fog block density 0.0015 / sky_affect 0.5 (`:490-495`), volumetric sky-affect 0.0 (`:508`), `ssr_fade_in=0.15` (`:511`) — on preset `midnight_clear_mission_lobby` whose generated authored fog density is **0.02** (verified) and which prep grades at 1.0 (`mission_prep_ui.gd:963,969`). This is the sole surviving lift after the #450 deletion (gameplay/prep identity 1.0). Wave-2 P1-over-P2 adjudication upheld. Blocks #449/#450 wording. (F-04-05, 04-30/31) | Route `_bind_menu_env` through `WeatherProfile.apply_environment` (as prep `:884-885`); delete hardcoded fog block + 1.8 or KF01-pin as `PORT_DECISION`. |
| FRESH-04-09 | `game/src/missions/mission_controller.gd:1283-1297` + `game/src/core/level_loader.gd:6170-6196` | COLLIDER-ENFORCEMENT (predicate fixed) | **P1** | Predicate FIXED at HEAD: `check_collider_budget` requires `dropped<=0 ∧ building_ok ∧ curb_ok ∧ total_ok` (`:6176-6180`), caps from stats with const defaults, error string names all partitions — prior 04-42 hole (building 31,500 + curb 100 passing) closed predicate-side. Creation side counted+warned (`:5956-5978`); L05 reports volumes/landscape/slab now pre-check caps (prior 04-40/41 bypasses repaired). Residual P1: shipped consumer only `push_error`s and **continues** (`mission_controller.gd:1287-1297`, comment admits run continues), `get("collider_budget_ok", true)` fail-open default — overflow never fails a shipped load. (F-04-06 residual, 04-42/43) | Fail/quarantine the load on `collider_budget_ok==false`; default missing key false; drop-count telemetry, not logs only. |
| FRESH-04-10 | `game/src/core/level_loader.gd:6028-6083,7400-7513,8851-8930,8997-9018,9115-9149,9337,9440-9514,9746-9751` | COLLIDER+LIFETIME cluster | **P1** | Code-proven silent-drop cluster (lead-adjudicated, unchanged unless noted): (1) `_add_collider_shapes` silent `continue` on degenerate determinant (`:6048`) + null shape (`:6068`) — no counters; (2) `_dict_to_transform` clamps scale [0.05,40] counted (`:10265-10276`) but negative-axis worst-ratio skipped; (3) landscape `step<0.05→reset 1.0` (`:10889-10894`) unasserted; (4) curb collision gated on material/mesh (`arr_mesh==null`/`cmat_path==""` return `:7444,7451`) — physics vanishes without visual material; (6) `niagara_instance_size` float-`Scale` missing ×0.01 vs Vector2/3 (`:9009` vs `:9003-9012`); (7) tint alpha floor 0.02×0.85 (`:9128`) + authored transparent→opaque (`:9419-9420`); (8) `wick_lift_y` invented whole-system lift clamp [0,1], no finite check (`:9146-9148`); (9) MultiMesh `custom_aabb` from origins only (`:9337`, no scale/extent/rotation); (10) async abort returns partial `valid=false` leaving created children (`:9746-9751`); GI fills: first-`WorldEnvironment`-child scan, unregistered fills, duplicate names on reload (`:9440-9514`). Leg (5) `_build_volumes` own-cap bypass repaired per L05 (folded into FRESH-04-09). Oracle-dependent suspicions (basis⊙scale order, `ms_v` type) → Residuals UNVERIFIED. (F-04-36) | Counter per silent continue; material-independent curb collision; ×0.01 all Scale forms; preserve authored alpha; conservative AABB; rollback-on-abort. |
| FRESH-04-11 | `game/src/core/level_loader.gd:124,2322-2324,2409` | LIFETIME (cache key) | **P1** | `_mesh_res_cache` keyed by `ue_path` only, but authored shape resolution depends on placement count `n` (cost-cap `col_reduced`) — first count wins for process lifetime; `_exit_tree` clears (`:873`) but per-load reuse persists. (F-04-37) | Key by `ue_path + placement_count` or resolve per-count; golden `n=1` vs `n=251` test. |
| FRESH-04-12 | `game/src/core/auto_exposure_controller.gd:66,87` + `game/src/core/weather_profile.gd:1443,1451,1471` + `game/src/ui/main_menu.gd:470` + `game/src/missions/mission_controller.gd:486-487,1547` + `game/src/ui/mission_prep_ui.gd:956` + `game/src/ui/wardrobe_ui.gd:964` | DUAL-WRITER (exposure) | **P1** | Lead census re-grepped: mission path `apply_environment` (`mission_controller.gd:442`) writes preset exposure (incl. `:1451 maxf(NIGHT_EXPOSURE)` floor, stacks over authored `pow(2,bias)` `:1054`, then Den-stomped anyway), THEN AEM controller created only when `wanted()` meter mode (`:486-487`; `auto_exposure_controller.gd:49`) overwrites per-frame (`:66,:87`) — startup transient + floor dead in meter mode; default path keeps preset value forever (adaptation silently off, undocumented in one place). Den block (`:1528-1575`, called last) overwrites profile Den writes — honestly `PORT_DECISION` (`:1529-1535`) but falsifies "single owner" for Den. Separate envs: menu 0.95 (`main_menu.gd:470`), Den 1.9 (`:1547`), prep grade (`:956`), wardrobe 1.12 (`wardrobe_ui.gd:964`). (F-04-08, 04-25/33/55 legs) | Single exposure owner; document meter-mode transfer in profile header; scope `:1451` floor to measured presets or KF-pin; fold Den values into Den preset. |
| FRESH-04-13 | `game/src/core/weather_profile.gd:369,784,1384,1403` + `game/src/ui/main_menu.gd:468` + `game/src/missions/mission_controller.gd:1537` + `game/src/ui/mission_prep_ui.gd:871,964` + `game/src/ui/tool_preview.gd:53` + `game/src/ui/wardrobe_ui.gd:963` + `game/addons/tat2_review/review_environment.gd:143` | DUAL-WRITER (ambient) | **P1** | Lead census: owner writes (`:784/:1384/:1403`) + fallback literal 0.38 (`:369`) + hardcoded separate-env literals — menu 0.45/prep-stage 0.45, Den 0.12 (`:1537`), tool 0.95 (`tool_preview.gd:53`), wardrobe 0.98 (`:963`), review 0.38/prep-grade defaults. `AMBIENT_UE_TO_GODOT := 0.08` (`:140`) compressive invention, correctly never stacked on IBL identity path. No provenance per env. Owner-only mission path clean. (F-04-09, 04-34) | Per-env `PORT_DECISION` pins w/ KF refs (#284); document non-mission envs. |
| FRESH-04-14 | `game/src/core/weather_profile.gd:181-190,291-319,1244-1258` | FOG-COMPENSATION | **P1** | Den fog-energy compensation live + invented: targets 0.06/0.025, caps 8.0/2.0, aerial 0.65/0.25; live Den (`midnight_clear_thieves_den` density 0.3 → high branch): inscattering lum 0.001862, raw comp 13.43 → clamped 2.0, aerial 0.25; low branch dead on shipped Den. Den-**indoor only** (`:1244`); outdoor `fog_light_energy` never written → fresh-`Environment` Godot default × authored inscattering (~0.0008 gloomy) — asymmetric, unmeasured. Header admits "no capture ref exists in repo" (`:186-188`). No UE compensation scalar (`Engine.hpp:14622-14652`). Outdoor clamp branch (`:295-319`) unreachable (sole callers Den-only) — framing corrected, substance stands. (F-04-10, 04-58) | Pin against Den capture or fold targets into Den preset JSON; delete dead low/outdoor branches; write outdoor energy explicitly or document default `PORT_DECISION`. |
| FRESH-04-15 | `tools/parse_weather.py:106-147,177-217,327,451-495,589-594,616-623,717,735` | FAIL-OPEN / PRODUCER | **P1** | Lead census: `_norm_color` (`:106-129`, rounds **4dp**), `_norm_vec` (`:132-139`, 4dp), `_num` (`:142-147`, 6dp, dict→None) all return None **silently** (no counter/warning); `manager_overrides` swallows OSError/JSON → `{}` (`:589-594`); `count_exports` returns 0 unreadable (`:616-621`); fail-closed exits exist (`SystemExit :717` no presets, `:735` partial-curve check) + one parent-resolution warning (`:327`). Consequences: `sky_atmosphere_ambient_color_scale` via `_num()` on LinearColor dict → null **16/16** despite 5 authored (`BloodMoon:215`, `MidnightClear:175`, `MidnightClear_ThievesDen:185` non-zero dropped); fog block (`:451-495`) emits 14 keys, **0** opacity/cutoff/start keys (see FRESH-04-44); `second_fog` emitted 16/16 (comment `:460-461` admits consumer drop). (F-04-11, 04-21/22) | Warn+count every swallow/None; emit colour triples via `_norm_color`; align rounding to 6dp. |
| FRESH-04-16 | `game/src/core/weather_profile.gd:374-376,1057-1065,1508-1513` + `game/src/missions/mission_controller.gd:1646-1658` + `game/src/core/mobile_profile.gd:265-271` + menu/prep/wardrobe/tool/review glow sites | DUAL-WRITER (glow) | **P1** | Scale single: `BLOOM_TO_GLOW := 0.02` (`:178`), getter clamps [0,0.8] (`:1065`) — owner + level-PP share it (divergent 0.08 gone, Wave-2 CONFIRMED). Ownership multi: owner writes `glow_*` (`:1508-1513`, Den 0.6× cut) then level-PP overwrites same env (`:1646-1658`, Den cap 0.32 vs outdoor 0.8); `MobileProfile` caps again (`mobile_profile.gd:270`); call order weather→sky→mobile→PP→Den. Separate envs hardcode (menu 1.2/0.18/1.8/3.0 `main_menu.gd:471-475`; prep-stage 0.65/0.20 + grade; Den 0.45/0.15/0.85/1.25; wardrobe; tool; review). UE `BloomIntensity` unitless authored (6.336×13, 8.0×2, 0.005×1 — L09 census); ×0.02 remains `UNVERIFIED_PORT_DECISION` (no in-repo UE Bloom header). (F-04-24, 04-24…27/29) | One glow writer per env (owner); PP reads owner values; pin separate-env literals `PORT_DECISION`. |
| FRESH-04-17 | `game/src/core/weather_profile.gd:1499-1522` + `game/src/missions/mission_controller.gd:1567-1575,1646-1667` | DUAL-WRITER (glow dead branches) | **P1** | Final Den glow = hand 0.45/0.15 (`mission_controller.gd:1569` [lead]) — WP-Den branch (6.336×0.02×0.6=0.076) and level-PP-Den branch both dead on shipped Den boots; level-PP glow is latent generally (`BloomIntensity` in exactly 1 generated level file, the menu). Winner tables: exposure fixed+Den 1.9, fixed+gloomy 1.15. (F-04-47, 04-26) | Single glow owner; delete WP-Den/level-PP-Den dead branches; fold Den grade into preset. |
| FRESH-04-18 | `game/src/core/level_loader.gd:463-469,8753-8822,9163-9170` + `tools/parse_tables.py:3900-3937` | LIGHT-UNITS (RectLight) | **P1** | RectLight→`OmniLight3D` substitution: energy via generic `light_energy_for_intensity(raw)` (`:8764`); producer emits intensity/color/width/height/radius/cast_shadows only — `IntensityUnits`, `BarnDoorAngle/Length`, `SourceTexture` dropped uncounted (UE `Engine.hpp:22519-22524`; authored `BarnDoorLength=45.50148` on `BP_SignKelvin`); lumens→nits area conversion absent (SignKelvin authored **5.0 Lumens** over 900×10.189 cm = 0.917 m² fed to median-15 lumen curve as unitless → 0.59 by live formula; RectLight_5 2.0 → 0.37). Quad: width/height cm→m clamped [0.1,30] (`:8797-8798`), zero-height counted; emission = single-var omni energy (`:8809`); authored `cast_shadows` honoured (`:8776`). Quad basis = raw orthonormalized, **no emission-axis compensation** (spots rotate −90° `:10421-10423`) — facing axis `UNVERIFIED - NEEDS UE5 DUMP`/GPU capture #284. Budget: rect-vs-generic subtraction fixed both paths, but Niagara admission (`:9163`) still ignores `rect_light_count` (corpus ≤1/map). Corpus: 31 records, 3 active (L06 recount). (F-04-25, 04-59…62/65) | Emit `intensity_units`; nits×π·W·H conversion; GPU-capture #284 facing+energy; add rect count to admission; document omni-substitution `PORT_DECISION`. |
| FRESH-04-19 | `game/src/core/level_loader.gd:400-419,463-469,9992,10354,10359` | INVENTED-SCALE (lumen curve) | **P1** | `light_energy_for_intensity`: `3.5·tanh(√(raw/15)/3.5)/(3.5·tanh(1/3.5))`, floor 0.01 — in-code comment (`:400-413`) admits no faithful conversion exists; anchors (median 15→1.0, ceiling 3.5) have no UE source. UE `ELightUnits` (`Engine.hpp:17377`) never read on any level-light path; candela/lumen/nits/lux authored records all pass through one curve. Den spots bypass (raw×0.75 `:10359`). Applied rect `:8764`, planner ranking `:9992`, generic build `:10354`. (F-04-41a, 04-64) | Emit `IntensityUnits` for generic lights; unit-aware conversion gated on captured reference frames per unit class. |
| FRESH-04-20 | `game/src/core/level_loader.gd:8763,10381,10388-10404,9482-9487` | LIGHT-UNITS (attenuation split) | **P1** | Attenuation census: rect omni **2.0** (`:8763`), Den spot **2.0** (`:10381`), generic omni **1.0** (`:10404`), generic spot **1.0** (`:10393`), Den GI fill 1.5 (`:9482`), non-Den fill 0.4 (`:9487`), Niagara unset→Godot default. UE `ULocalLightComponent` (`Engine.hpp:17375-17385`) has no per-light exponent — inverse-square is renderer behaviour, so 2.0 paths match UE and 1.0 paths (every point/spot in every non-Den map) diverge. Split labelled `PORT_DECISION` in comments — labelled, still divergent. (F-04-41b, 04-60 leg) | Raise generic paths to 2.0, or record split as measured `PORT_DECISION` with capture evidence. |
| FRESH-04-21 | `game/src/core/level_loader.gd:444-447,1504-1513,1548-1555,1615-1625,2056-2074` + `game/src/core/tat_hdr_emissive.gdshader:29-34` | INVENTED-SCALE (emissive stack) | **P1** | Caps by path-substring (`_emissive_energy_cap :1504-1513`): GLASS 3.0 (`:444`), GUARD 1.6, LARGE 2.5, CEIL 4.0 (`:447`); double clamp 16→cap / 8→cap (`:1615-1625`); exact-stem gold-glass 2.2 bypasses cap function (`:1548-1555`); authored `EmissiveStrength` (50×/110×) discarded. Co-compensation bug: `hdr_scale=clamp(4/peak,0.02,1)` × `hdr_boost=clamp(peak/10,2.4,5.0)` (`:2065-2069`) → MI_Neon peak 50 nets channel **20** (×tube ≤25), contradicting `:2056-2060` comment "scale brightest to 4.0". No UE emissive ceiling in extracted JSON (admitted inventions); ×0.02 glow scale co-compensates (prior 04-28). (F-04-41c/d, 04-28/64) | Derive caps from measured frames per family; match exact stems not substrings; fold boost into scale (single normalisation to 4.0) or delete boost; fix comment. |
| FRESH-04-22 | `game/src/core/auto_exposure.gd:32-40,58-63,166-179` + `game/src/core/weather_profile.gd:1044-1054,1444-1479` + `tools/parse_weather.py:555-560` | EXPOSURE / INVENTED-SCALE (AEM + BiasCurve) | **P1** | `AEM_CALIBRATION := 0.008984375` (=1.15·2⁻⁷, `:58`) pinned circularly to reproduce `NIGHT_EXPOSURE=1.15` at anchor EV100=−3.0; UE `AutoExposureCalibrationConstant` (`Engine.hpp:6152 @0x04C0`) never emitted (`parse_weather.py:555-560` emits method/min/max/speed/bias_curve only) nor read — **no authored override exists in shipped presets** (grep), so nothing lost today; would drop silently if authored. `AEM_FIXED_NIGHT_EXPOSURE :63` declared, never referenced. Default `fixed` mode never applies `AutoExposureBiasCurve` (`tonemap_exposure()` = `pow(2,bias)` clamp [0.05,16] `:1054`; curve only printed `:1454`); model/meter apply it solely at the fixed anchor (resolves to 1.15 by construction) — two independent exposure conversions coexist. (F-04-42a/b, 04-55 leg) | Emit+read authored calibration (fail-visible when authored); apply curve in fixed mode at anchor EV or delete "recorded" print and state bias-only; unify the two conversions; delete dead twin const. |
| FRESH-04-23 | `game/src/core/weather_profile.gd:1289-1332` | FOG-SEMANTICS (volumetric block) | **P1** | Three live defects in one block: (a) density formula invented — `clampf(0.0035*ext+(0.002 if dens<=0.1),0.001,0.012)`, length `60.0 Den / maxf(dist_m*2.5,120.0)` (`:1326-1332`; live gloomy 0.0035, den 0.0014, stormy/blood_moon 0.00525); UE fields exist (`Engine.hpp:14641-14647`: `bEnableVolumetricFog @0x02D4`, scattering, extinction `@0x02F0`) but no mapping/default in dump → `UNVERIFIED - NEEDS UE5 DUMP` (shader/CDO commons). Labelled `PORT_DECISION :1326`, still invented on every outdoor preset. (b) Absent `volumetric_distance` silently defaults 4000.0 → 40 m → 120 m floor, **uncounted** (`:1302-1310`; live on 4 presets: example1/2, example_rain_and_wind, sunrise_clear_skybox; Base CDO authors no `VolumetricFogDistance`). (c) Gate density-coupled: outer condition requires `fog_d != null` before `volumetric_enabled` read (`:1289-1296`) → `base`/`base_skybox` (enabled=true, density null) skip whole block with no note; counted skip (`:1349-1350`) unreachable for them. Latent at map level (no map routes to base pair), live at preset level. Authored flag/aniso/albedo/emission consumed 1:1 when present (16/16 — Verified clean). (F-04-26, 04-16/52 residuals) | Gate on `volumetric_enabled` first; count absent-distance like anisotropy (`:1322-1323`); density from UE formula or capture-fit pins; use dumped CDO default or fail closed. |
| FRESH-04-24 | `game/src/missions/mission_controller.gd:454-461` | DUAL-WRITER (volumetric) | **P1** | Guildhall branch after `WeatherProfile.apply_environment` (`:442`, gloomy volumetric density 0.0035 / scatter 0.05 / ext 1.0 / dist 10000): forces `volumetric_fog_enabled=true; volumetric_fog_density=0.0` — authored global volumetric zeroed, only loader `FogVolume`s survive (`level_loader.gd:6258`). Comment now honestly admits invented albedo/emission deleted (mission side clean). Block is also **unconditional**: bypasses desktop-quality gate (`weather_profile.gd:1289`) and mobile entirely (mobile caps glow only) — forces pass-on at quality 0. Density-0 is correct for authored FogVolumes; ownership claim false there. (F-04-29, 04-35 mission leg) | Fold density-0 into profile (map-keyed) or log/count stomp; respect `quality_level()`/mobile gate; captures must not cite profile block as live on guildhall. |
| FRESH-04-25 | `game/addons/tat2_review/review_environment.gd:67-71` (+ fallback `:143,149`) | DUAL-WRITER (review env) | **P1** | Review env (QA captures) writes invented `volumetric_fog_albedo Color(0.5,0.5,0.5)` + `emission Color(0.02,0.018,0.026)` under guildhall gate — exact constants the mission side deleted citing authored `MI_LocalVolumetricFog_Outside_Preset_A`; fallback copy also diverges (ambient 0.38 `:143`, glow 0.65 `:149` hand literals). Distinct file from mission Guildhall block (clean). Prior 04-35 TRUE at HEAD; review captures must not claim shipped parity. (F-04-35) | Delete invented lines (registry-owned values only); sync or note divergences; label review env non-parity. |
| FRESH-04-26 | `game/src/core/weather_visuals.gd:143,427,655-674` + `game/src/core/tat_sky.gdshader:179,290-299` | VEIL (inert plumbing) | **P2** | `SKY_VEIL_AMOUNT := 0.0` (`:143`), `horizon_haze_strength()` ≡0.0 (`:427`), `haze_amount := 0.0` (`:655`, uploaded `:661`) — veil inert on every shipped preset; colour/falloff/haze uploads still run into live shader veil term (`tat_sky.gdshader:295-299`, gated `>0.001`). Any future `haze_amount>0` revives full veil instantly (no other writer found; lead+leaf caller sweep). ~15 inert constants; header (`:48-70` prior numbering) still documents live veil — partially rewritten (honest `:81` note present), constant cluster remains. (F-04-07, 04-10) | Delete dead uploads/terms or gate on `amount>0`; inertness pin test; label every retained constant inert. |
| FRESH-04-27 | `game/src/core/weather_profile.gd:110,114,1274,1316` + `game/tests/run_tests.gd:1907-1930,1956` | CLAIM-DRIFT (fixed value, stale test) | **P2** | Values FIXED: `FOG_SKY_AFFECT_FLOOR := 0.0` (`:110`), `VOLUMETRIC_FOG_SKY_AFFECT_FLOOR := 0.0` (`:114`), applied `:1274/:1316` — prior 04-12 `0.15` SUPERSEDED-AT-HEAD (grep `"0.15"` hits only unrelated moon comment + `ssr_fade_in :1527`). No UE sky-affect field exists (`Engine.hpp:14622-14652` exhaustive; `HeightFogContribution @0x02C4` is SkyAtmosphere-class, different semantics — never map onto it). Residuals: stale "keeps a small term" comment (`:111-114` area); sky-affect test pins **tautological** (assert env == const under test at 3 sites — old 0.15 would pass; only Den hard-pinned `==0.0` `:1956`). (F-04-04, 04-12/13) | Fix comment; pin `==0.0` literal for outdoor in tests. |
| FRESH-04-28 | `game/src/core/weather_profile.gd:1527` + `game/src/ui/main_menu.gd:511` | INVENTED-SCALE (minor) | **P2** | `ssr_fade_in = 0.15` duplicated owner+menu, identical lines. No UE SSR scalar cited. (F-04-13) | Single const. |
| FRESH-04-29 | `game/src/core/level_loader.gd:144-145,1194,1973-1982,1344-1349` | CLAIM-DRIFT / SUBSTRING-BIND | **P2** | `oldmanorpanels` hard-bind → `T_ManorWood_D.png` + uncounted albedo override (`:1977-1982`); `:1194` name-table substring match (wet-ground gating); header `:144-145` claims guess chain deleted. Blend decode `:1344-1349` correct (not a bind). (F-04-12) | Count+warn substring binds or delete; fix header. |
| FRESH-04-30 | `game/src/core/tat_sky.gdshader:238,245` | UNIFORM | **P2** | Remap stops `-0.788811/0.813163` hardcoded at 2 sites; uploaded `sky_grad_t0.x/t1.y` read only for segment lookup (`:119-121`), never as remap anchors (`sky_grad_t0` absent from `sky()` body) → producer curve-time change silently breaks mapping. Stops match dump times today (−0.7888109…0.8131627). (F-04-15) | Derive stops from `sky_grad_t0.x`/`sky_grad_t1.y` uniforms. |
| FRESH-04-31 | `game/src/core/weather_visuals.gd:485-495` | TECH_DEBT | **P2** | Finite authored `horizon_falloff ≤ 0` conflated with missing → 3.0 fiat + counted note (`_fv > 0.0` else default); shader zero-guards (`max(·,0.001)` `:253`, `pow(·,0)`) unreachable via driver. UE `M_Sky`/Base_Skybox default 3.0; authored instance 0 unproven impossible. (F-04-16, 04-4 residual) | Pass finite authored (incl. 0) through, or fail-closed; count authored-zero separately. |
| FRESH-04-32 | `game/src/core/weather_visuals.gd:635-642` | UNIFORM (invented) | **P2** | Coverage heuristic: default 0.42, `stormy→0.78`, `overcast/cloudy→0.68` by material-name substring (`:636-640`), ×`cloud_op/3.3` clamp [0.3,1.2] → [0.12,0.90] (`:642`). `M_Sky` has no coverage param. (Zeroing when `not sky_clouds_visible` is correct — `:644-647`.) (F-04-17) | Derive from authored `cloud_opacity` only, or upload 0; delete heuristic. |
| FRESH-04-33 | `game/src/core/tat_sky.gdshader:274` | UNIFORM | **P2** | Cloud drift `+ vec2(TIME*0.003, TIME*0.0015)` hardcoded; `M_Sky` `Cloud speed` (CachedExpressionData default **0.1**, Verified clean) + NoisePower1/2 (1.0/4.0) never emitted/uploaded. (F-04-18) | Upload `cloud_speed` or freeze as labelled approximation. |
| FRESH-04-34 | `game/src/core/tat_sky.gdshader:348` + `game/src/core/weather_visuals.gd:607-611` | UNIFORM | **P2** | Star tint hardcoded `vec3(0.9,0.93,1.0)` (`:348`); driver scales by `STAR_NORMALIZER 8.0` (`weather_visuals.gd:119,607`) × night `0.10` (`:138,611`) — header `:63` now honest (0.10). UE path `T_Stars` × `M_Sky` `Stars Color` (default `(0,0,0,1)`) × `Stars brightness` (0.1). No star-colour uniform → authored black silently overridden. (F-04-19) | Upload authored stars colour; black = off. |
| FRESH-04-35 | `game/src/core/weather_visuals.gd:585-602` + `game/src/core/tat_sky.gdshader:311` area | UNIFORM | **P2** | Moon inventions: halo `clampf(brightness*0.45,0,0.45)` (`:589-593`, honestly labelled "no authored halo exists in the dumps" `:585-588`), disc energy `clampf(0.3+0.5*bright,…)` (`:598-602`); `M_Sky` Sun brightness (50.0) / radius (0.0003) / color `(1,0.8,0.4,1)` never read. Disc *size* from SM_Moon geometry is clean (Verified clean). (F-04-20) | Keep labelled APPROXIMATE or cut halo (no UE counterpart). |
| FRESH-04-36 | `game/src/core/weather_visuals.gd:614-633,668-678` | UNIFORM | **P2** | Missing authored cloud colour → `cloud_color` never uploaded, shader default retained (masked only by `haze=0` on those presets — upload conditioned on both colour+opacity non-null `:617`); `Sky` created with engine defaults (`sky.sky_material = mat` only, `:676-678` — sky_mode/radiance/process unset) while reflections sample the sky. (F-04-21) | Always upload (fail-closed black); set Sky props explicitly w/ UE citation. |
| FRESH-04-37 | `game/src/ui/main_menu.gd:482-485` + `game/src/missions/mission_prep_ui.gd:104-109` | CLAIM-DRIFT (comments) | **P2** | Both false at HEAD (lead-read verbatim): menu "shader's 25x night lift still leaves near-black" (`main_menu.gd:482-485`) — `sky_radiance_scale` hardwired 1.0 (`weather_visuals.gd:479-480`); prep "`apply_sky` escalates night presets to 2.0" (`mission_prep_ui.gd:104-109`) — `apply_sky` writes no energy and `STAGE_SKY_ENERGY=1.0` (`:109`, comment itself later corrects to authored 1.0). (F-04-22, 04-31 leg) | Correct both comments to live numbers. |
| FRESH-04-38 | `tools/parse_weather.py:198-217` + `game/src/core/tat_sky.gdshader:141-158` | UNIFORM | **P2** | `C_Sky_Gradient.json:220-222` authors `AdjustSaturation=0.0`, `AdjustBrightness=0.03`, `AdjustVibrance=1.0` (values exact); producer reads only FloatCurves keys → generated Adjust* **0/16**, alpha channel [3] dropped; shader has no Adjust uniforms (grep 0 hits in `game/src/core`); runtime application `UNVERIFIED - NEEDS UE5 DUMP` (C++ `UCurveLinearColor` consumption not in dumps). (F-04-23, 04-51 leg) | Emit Adjust* with curve keys; apply in shader or prove no-op from UE source. |
| FRESH-04-39 | `game/src/core/weather_profile.gd:362-377,1224,1557-1561` + `game/src/missions/mission_controller.gd:430,442` | FAIL-OPEN (fallback env) | **P2** | Fallback env (`weather_profile.gd:369-376`: ambient 0.38, glow 0.65/0.22, fog 0.008) applied before weather — correct order, survives fully only on empty preset (now counted + warned `:1224-1225`, getter `:354-355` — improved). Residuals: null-density presets indistinguishable from authored (FRESH-04-43); `apply_for_map` (`:1557-1561`) returns false *before* `apply_environment`, bypassing the counter, and has **no caller** in `game/src` (dead API). Prep path warns by contrast. (F-04-27, 04-32 residual) | Route `apply_for_map` through counted path or delete it; log/count null-density survival; prefer fail-closed warning. |
| FRESH-04-40 | `docs/REWRITE_SUMMARY.md:66-71,313-314` + `docs/re_validation/04_world_lighting.md` (04-1,3,4,10,12,16,52,54,55,56,59,60,63,65,76) | CLAIM-DRIFT (docs) | **P2** | Lead-enumerated: SUMMARY `:71` "`fog_sky_affect = 0.0` everywhere" **FALSE** (menu 0.5 `main_menu.gd:494`); `:313` "#449 Fixed — single owner" **FALSE as stated** (FRESH-04-12/13/16 censuses); `:314` "#450 Fixed — authored gradient sampled" **PARTIAL** (650× deletion holds; wrong-asset 14/16 FRESH-04-07 + invented semantics FRESH-04-05); `:66-68` deletion list TRUE. Prior-reval verdicts SUPERSEDED-AT-HEAD: 04-1 (consumed `:253`), 04-3 (Bézier `:95-139`), 04-4 (null→3.0 counted), 04-10 (veil deleted), 04-12 (0.15→0.0), 04-16-legs (authored gate/aniso/albedo 1:1), 04-52-legs (own consts `:178`, fail-closed getters), 04-54-legs (`_color_of` null `:598-605`), 04-55-leg (`pow(2,bias)` `:1054` — floor `:1451` residual in FRESH-04-12), 04-56 (`is_indoor_preset` exact-id `:648-650`), 04-59-leg (cast_shadows `:8776`), 04-60 (shadows honoured), 04-63 (directional curve-mapped `:10371-10375`), 04-65-generic-leg (rect in generic subtraction `:9717/:9835` — **Niagara-admission leg still open, FRESH-04-18**), 04-76-leg (authored tint chain; white = identity multiplier FRESH-04-01 note). **04-59 is CONFIRMED-STILL-TRUE, not superseded** (RectLight energy still generic point curve, no W×H area factor — live `level_loader.gd:8764`, folded in FRESH-04-18; `_fresh_04` F-04-28 shorthand refuted by L10 live read). Wave-2 collider residuals: outside-loader `CollisionShape3D.new()` 35≠34; `valid` defaults true. Closure TERMINAL stand (04-14/28/50-graph/61). (F-04-28, 04-53) | Flip reval verdicts superseded-at-HEAD w/ live cites; scope SUMMARY claims (mission env only; deletion leg only); keep TERMINAL open. |
| FRESH-04-41 | `game/src/core/weather_profile.gd:793-804,1232-1236` | FOG-SEMANTICS (dead fallback) | **P2** | `fog_haze_color` cloud fallback (`:800-801`) unreachable by construction: sole caller (`:1232-1236`) guarded on `fog_c != null`; repo-wide no other caller. Live outdoor path correct (floor 0.0 `:119`, verbatim authored colour `:793-798`). (F-04-30, 04-17 leg) | Delete fallback or call unguarded w/ counted note; pin colour == authored inscattering. |
| FRESH-04-42 | `game/src/core/level_loader.gd:9499-9514` + `game/src/missions/mission_controller.gd:1560-1562,3349-3352` + `game/src/core/weather_profile.gd:1438-1440` | DUAL-WRITER (LUT) | **P2** | `adjustment_color_correction` triple-writer (lead census): profile preset LUT (`:1440`, gain>1.02), loader LUT (`level_loader.gd:9510`, gain 1.2 counted), Den P1 swap reading loader as baseline (`mission_controller.gd:1562`, legacy `:3349/:3352`). Order-dependent winner; single-owner claim silent on adjustment. (F-04-31, 04-66 leg) | Single LUT owner; name winner in one place. |
| FRESH-04-43 | `game/src/core/weather_profile.gd:617-625,1228-1231` | FAIL-OPEN (null density) | **P2** | `fog_density()` distinguishes absent (silent null) from invalid (counted null `:621-624`) — improved; but `apply_environment` then leaves env fog untouched → in mission flow pre-applied fallback (0.008, `mission_controller.gd:430` before `:442`) fully survives null-density presets (`base`/`base_skybox`), indistinguishable from authored, no log. Absent conflated with authored-zero in emission. Latent live (2/16 null). (F-04-32 residual) | Log/count null-density survival; distinguish absent/invalid/zero at getters + emission. |
| FRESH-04-44 | `game/src/core/weather_profile.gd:635-642,1259-1261` + `tools/parse_weather.py:451-495` | FOG-SEMANTICS (dropped fields) | **P2** | `fog_sun_scatter` = Rec.709 luminance of `DirectionalInscatteringLuminance` (`Engine.hpp:14636` FLinearColor; dense_fog `(0.1584,0.1656,0.2083)` → recomputed **≈0.1672** (L01 0.167176 / L03 0.167152, rounding basis), hue discarded; gloomy/heavy_rain grey survives by coincidence). Dropped silently (0/16 generated): `FogMaxOpacity` (Stormy authored **0.9**, `BP_WeatherPreset_Stormy.json:245`), `FogCutoffDistance` (**20000000.0** DenseFog `:226` / OldManor `:226` / DuskStormy `:213`; 100000.0 Example2/ExampleRainAndWind), `DirectionalInscatteringExponent` (Base authored 5.0), `StartDistance` (SunriseClear 680.00006), `VolumetricFogStaticLightingScatteringIntensity` (8/16, all 0.0). **Field-name correction:** no `EndDistance` field exists (grep 0 hits) — implement `fog_cutoff_distance`, never `EndDistance`. `fog_height=0.0` assumes y=0 base (`PORT_DECISION` cite); `second_fog` emitted 16/16, zero consumer reads in `game/src` (Godot single-layer fog drops UE second layer, `Engine.hpp:14624 SecondFogData`). (F-04-33 corrected, 04-15/17/18) | Emit five fields null-when-unauthored; fold or log-count `second_fog`; pin scatter values per preset (dense_fog 0.167152). |
| FRESH-04-45 | `game/src/core/weather_profile.gd:358-362,1235,1239-1243,1314-1315` + `game/src/missions/mission_controller.gd:437-440,1098-1099` | CLAIM-DRIFT (comments) | **P2** | Five stale sites (lead+leaf verified): "floored luminance (see header)" (`:1235`) + "outdoor haze floor replaces the divide-up path" (`:1243`) describe deleted `FOG_HAZE_LUMA_FLOOR` (now 0.0 `:119`); "outdoor presets keep a small volumetric term" (`:1314-1315`) contradicts 0.0 applied `:1316`; "integrator swap" (`:358-361`) while `mission_controller.gd:1098-1099` already delegates to profile; "MobileProfile's glow override still runs last" (`mission_controller.gd:440`) while PerfProfile (`:449`) + Guildhall (`:460-461`) run after it, mobile twice (profile-internal + explicit `:444`). (F-04-34) | Rewrite all five sites to live behaviour. |
| FRESH-04-46 | `game/src/devices/security_turret.gd:52,382,932,1020-1026` + `game/src/missions/mission_controller.gd:3300-3312` | DUAL-WRITER (light) | **P2** | Turret spot triple-writer (creation 15.0 `:382`, state `:932`, shot-flash read-restore `:1020-1026` — restore can re-energise an off spot in a narrow edge window; `SPOT_ENERGY 15.0 :52` no UE source). `_aim_den_desk_spot` stomps nearest spot to 2.0 by position search (`:3312`), destroying authored baseline. Scope: devices (06) cross-cut. (F-04-43) | Single light writer (additive flash offset); snapshot authored energy; find by identity not position. |
| FRESH-04-47 | `game/src/core/vfx/sprite_tokens.gd:19-21` + `game/src/core/vfx/niagara_library.gd:386-388` + `game/src/core/weather_profile.gd:770-773` + `game/src/missions/mission_controller.gd:1539-1545` | CLAIM-DRIFT (comments) | **P2** | Four stale comments (lead-read verbatim): (a) SubUV "cannot slice an atlas page" (`sprite_tokens.gd:19-21`) stale — loader slices, shader `:76-101` (L07 verified SubUV upload `:9259-9276`); (b) "Values are authored material vectors; no value is invented" (`niagara_library.gd:386-388`) overbroad vs `FALLBACK_TINTS/BASE_SIZE_BY_CLASS` same file; (c) stage header "still hard-codes ACES 2.6 / ambient 1.8 / glow 1.0 / sky 0.18" (`weather_profile.gd:770-773`) stale — prep consumes `stage_grade_values` (`mission_prep_ui.gd:956-969`); (d) Den "graded with AGX and a 1.9 exposure bias" (`mission_controller.gd:1539-1545`) false — UE/generated bias **0.5 EV** (`midnight_clear_thieves_den.json:277` per prior census), 1.9 is the Godot AGX exposure value. (F-04-44) | Rewrite four comments to live values. |
| FRESH-04-48 | `game/src/core/vfx/level_niagara_culler.gd:21-23` | INVENTED-SCALE | **P2** | `CULL_DISTANCE_M=60 / HYSTERESIS_M=10 / TICK_S=0.5` invented; authored `bCullByDistance`/`MaxDistanceFadeRange`/per-renderer MinCameraDistance unread (grep `MaxDistanceFadeRange` in `systems.json` + `parse_vfx.py` = 0 hits). Honestly labelled, shipped anyway. UE offsets `UNVERIFIED` this validation (no `Niagara.hpp` re-read). (F-04-45, 04-77) | Emit distance fields in `parse_vfx.py`; key culler off them; keep 60 m labelled fallback only. |
| FRESH-04-49 | `game/src/core/level_loader.gd:189-190(library),9171-9179,9402-9412` | LIGHT-UNITS | **P2** | Niagara light renderer substitutes `NIAGARA_LIGHT_ENERGY=1.6 / RANGE=6.0` for authored HDR `ColorAdd` (`:9406-9407`, comment `:9402-9405` admits stand-in); `{40000,40000,40000}` vs `{0,50,50}` both get 1.6, hue-only carry — conversion `UNVERIFIED - NEEDS UE5 DUMP`. Latent today: all 4 placed light systems carry `color_add=null` (L07 census). (F-04-46, 04-75) | Carry `color_add` into `info()` (FRESH-04-03); single pinned conversion or scale by authored value. |
| FRESH-04-50 | `game/src/core/level_loader.gd:7400-7430,7477-7479` | COLLIDER (segment split) | **P2** | Collision skips `seg_len<0.001: continue` (`:7477`); visual `_curb_tri` loop has no short-segment skip (only `seg_l<1e-6` profile guard) — degenerate visual faces possible, uncounted. (F-04-38) | Unify segment filtering visual+collision; count skips. |
| FRESH-04-51 | `game/src/core/level_loader.gd` (`_build_one_draw_item` clutter gate vs `_add_collider` query_only, `:5998,6141-6143`) | COLLIDER (query-only) | **P2** | Authored `QueryOnly` shapes (hiding-spot bushes) subject to name-clutter filter outside `_add_collider`; stale comment (`:6141-6143`) contradicts `QUERY_ONLY_LAYER=32` (`:5998`) routing. Shipped QueryOnly census unproven (`UNVERIFIED` count). (F-04-39) | Exempt authored QueryOnly from clutter filter; fix comment; census count. |
| FRESH-04-52 | `game/src/core/level_loader.gd:8730-8731,8792-8798` + `tools/parse_tables.py:3901,3922-3937` | STALE-HEADER / PRODUCER-GAP (RectLight hygiene) | **P2** | Header `:8730` still says "Shadows stay off" while `:8776` honours authored `cast_shadows` (producer `:3932` default True; all 3 corpus records true) — Wave-2 catch confirmed live. `IntensityNits` fallback (`parse_tables.py:3901`) key exists nowhere else in repo; payload without `Intensity` spawns silently-skipped 0 record. Barn-door/source-texture drops uncounted (counted in FRESH-04-18 evidence; hygiene leg here). (04-60 leg, F-04-25c/d/e) | Rewrite header; replace dead fallback with real property chain or count-miss explicitly. |
| FRESH-04-53 | `game/src/core/weather_profile.gd:1297-1301,1318-1325,1333-1348` + `game/src/core/weather_profile.gd:291-292,711-719` | INVENTED-SCALE (absent-case silences) | **P2** | Inconsistent absent-case handling in volumetric/fog getters: extinction absent → fiat 0.6 silent (`:1297-1301`, latent 16/16 present; only present-invalid counted) vs anisotropy 0.35 fiat counted (`:1318-1325`, latent); emission absent/invalid → counted note **and** forced `Color(0,0,0)` overwrite (`:1339-1348`) contradicting albedo leave-untouched philosophy (`:1333-1338`); Den clamp silent (`:291-292` indoor `clampf` no counter/log — live 13.43→2.0 invisible; outdoor counting branch unreachable); `sky_clouds_visible` counts authored-absent (null 4/16) as invalid (`:711-719`, same in `moon_disc_visible`) — absence conflated with corruption (fail-closed `false` itself correct). True CDO defaults `UNVERIFIED - NEEDS UE5 DUMP`. (F-04-26 residuals, 04-54 leg) | Count/log every absent case uniformly; emission absent → note + leave untouched; absent ≠ invalid in notes. |
| FRESH-04-54 | `game/src/core/auto_exposure_meter.gd:11-16,33,104-182` + `game/src/core/auto_exposure_meter.glsl:12-13,44-66` + `game/src/core/auto_exposure_controller.gd:49-59,94-100` | EXPOSURE (meter fidelity) | **P2** | Mean-of-tile-means `log2(lum·100)` (Rec.709 weights, equal-weight edge tiles — <=6% bias self-documented `:11-16`, "absorbed by calibration" that is a never-re-measured pin) substitutes for UE histogram (`Engine.hpp:6146-6151` LogMin/Max, Low/HighPercent) + meter mask (`:6143`) — all unread. `SHADER_CALIBRATION=1.0` (`:33`) declared, never used. Path dormant (`TAT2_AEM=meter` only) and GPU-unverified (headless "no measurement yet"); meter-vs-UE fidelity at capture poses `UNVERIFIED`. Tile math itself self-consistent GLSL↔CPU mirror (Verified clean). (F-04-42c) | Needs GPU capture to pin calibration + verify tile math; wire or delete `SHADER_CALIBRATION`; percentile histogram or relabel approximation. |
| FRESH-04-55 | `game/src/core/vfx/sprite_tokens.gd:95-113` | DEAD API | **P2** | `material_tokens()` returns authored `render.blend_mode` + additive flag; sole caller in `game/src`+`game/tests` = probe (`game/tests/probe_niagara.gd:595`). No runtime consumer — the correct authored blend data exists and is unused (enabler leg for FRESH-04-01 fix). (04-67 leg) | Wire `material_tokens().blend` into loader material selection with FRESH-04-01; or rename probe-only. |

## Verified clean (re-grepped live at `32fd0e15`)

- **650×/700 lift deleted** on gameplay+prep sky paths — `sky_radiance_scale=1.0`
  (`weather_visuals.gd:479-480`); owner `background_energy_multiplier=1.0`
  (`weather_profile.gd:786`); prep `STAGE_SKY_ENERGY=1.0`. Menu 1.8 sole survivor.
- **`apply_sky` not a fog/energy writer** (`weather_visuals.gd:691-701`); profile
  solely owns fog/ambient on gameplay+prep paths (menu exception FRESH-04-08).
- **Veil inert** on every shipped preset (`SKY_VEIL_AMOUNT 0.0 :143`,
  `horizon_haze_strength()≡0 :427`, `haze_amount≡0 :655`) — plumbing debt only.
- **Falloff consumption + upload**: enabled branch reads it (`:253`), null→Base
  CDO 3.0 counted (`weather_visuals.gd:485-495`); census 3.0×10 / 0.848437×2 /
  null×4 reproduced exactly (L09); curve eval true cubic Bézier w/ tangents +
  end-linear (`tat_sky.gdshader:95-139`, upload `:521-558`) — prior 04-3 stale.
- **`M_Sky` defaults VERIFIED_EXACT**: `M_Sky.json` (8628B) CachedExpressionData —
  scalars NoisePower2=4.0, NoisePower1=1.0, Cloud speed=0.1, Sun Radius=0.0003,
  Horizon Falloff=3.0, Sun brightness=50.0, Sun height=1.0, Cloud opacity=1.0,
  Stars brightness=0.1; vectors Overall (1,1,1,1), Light direction (−2,0,−1,1),
  Cloud color (0.71685,0.782221,0.885,0), Sun color (1,0.8,0.4,1), Zenith
  (0.085177,0.153746,0.35,1), Horizon (0.940601,1,1,1), Stars Color (0,0,0,1).
  Graph TERMINAL (both dump routes stripped; legacy 1473B/8074B, expression
  greps 0) — see Residuals. Header `tat_sky.gdshader:34-56` honest on all of it.
- **UE BP semantics re-confirmed firsthand** (cue4b): sun-height absolute SETs,
  flat-branch Overall, authored falloff flat-only, `Lerp(3,7)` vs `Lerp(3,8)` drift.
- **0.0 sky-affect floors** both (mission env): `:110→1274`, `:114→1316`;
  outdoor fog colour verbatim (floor 0.0 `:119`); fail-closed getters
  (`_finite_number :329-334`, `_color_of` null never white `:598-605`);
  `is_indoor_preset` exact-id single-owner (`:648-650`); moon [0.05,2.5] /
  skylight ×0.08 [0,1] headers match consts (prior 04-53 fixed).
- **Authored volumetric consumed 1:1 when present**: flag gate (`:1295-1296` +
  counted skip `:1349-1350`), aniso clamp [−1,1], albedo/emission verbatim —
  16/16 present, values match extracted Base/Gloomy (L03/L09 census:
  extinction 0.4–1.5, scattering 0.05×5/0.4×10/0.5×1).
- **Single BLOOM scale** `0.02` (`:178`) owner+PP (divergent 0.08 gone);
  stormy epsilon glow-off verified (0.005×0.02=0.0001 < 0.001 gate).
- **Collider predicate complete** (`:6170-6180`) + creation caps counted/warned
  w/ named drops (`:5956-5978`); budget consts sum exactly (31,400+600=32,000).
- **RectLight legs**: `cast_shadows` honoured (`:8776`, counted `:8777-8778`);
  rect attenuation 2.0 (`:8763`); quad emission single-var (`:8809`, fade synced
  `:8815-8818`); size clamp [0.1,30] + zero-height counted (`:8792-8798`);
  rect-vs-generic budget subtracted both paths (sync `:9717`, async `:9835+:9921`).
- **Directional hard-0.45 FIXED**: curve-mapped (`:10371-10375`, meta kept `:10412`).
- **AEM V3 keys** present in generated `curves.json` (8 RCIM_Linear keys);
  meter GLSL↔CPU tile math self-consistent; model-mode curve structurally correct.
- **Niagara clean legs**: StandardMaterial blend decode correct (`:1344-1351`);
  authored tint chain live+counted (`:9115-9128,:9209,:9334`, shader `:71`) —
  white `:9242` is identity multiplier, cosmetic only; SubUV grid params authored
  (`:9259-9276`); H-H01 basis fix live (`:9091-9097`); masks fail-closed 6/29
  (`sprite_masks.gd:12-16`); producer emits alignment/facing/color_add faithfully.
- **Census anchors reproduced**: falloff/gradient/volumetric/second_fog/
  sky-atm-null/bloom counts 8/8 MATCH prior census (L09; gradient hash
  `1c3579cd8664` = default-separator dumps — method note only); placements
  3,695 / 37 distinct / 29 files (basis: catalogue-unplaced 84 = 120−36,
  placed-distinct-unplaced 83 = 120−37 — state basis in prose).
- Fallback delegation single copy (`mission_controller.gd:1098-1099` → profile);
  empty-preset fallback counted (`weather_profile.gd:1224-1225`); menu own-world
  isolation (`main_menu.gd:252`); moon disc size from SM_Moon geometry.

## Counts (FINAL)

- **55 tickets (FRESH-04-01…55, renumbered): P0:1, P1:24, P2:30.** Arithmetic:
  rows 02–25 are P1 (24), rows 26–55 are P2 (30), row 01 is the sole P0.
- Plus **16 verified-clean items** above (not tickets).
- **Fabricated sweep:** 0 fabricated UE properties/offsets/paths/values in the
  validated chain. One *misnamed field* corrected (FRESH-04-44: `EndDistance`
  → `FogCutoffDistance`, value real). Five stale-line/drift items corrected
  vs `_fresh_04` (tint-white downgrade, `pow2` exposure present, header `:8730`,
  manager_overrides `:591-594`, DenseFog scatter 0.167152).
- **Disputes settled:** F8 (consumption fixed; semantics invented, mid-dome
  inversion, pre-mix≠final-pixel); collider predicate hole CLOSED, enforcement
  residual open; `FogInscatteringColor` data-gap REFUTED (prior 04-23 stands);
  0.15 authored-default REFUTED + deleted; 84-vs-83 basis resolved; rect
  double-spend magnitude bounded (≤rect count; generic subtraction fixed,
  Niagara admission residual FRESH-04-18); `M_Sky` graph TERMINAL.
- **Runtime behaviour not verified** (no Godot/make/CI/GPU run this validation).

## NOT INSPECTED / UNVERIFIED residuals (explicit, not implied pass)

- `M_Sky` expression graph — `UNVERIFIED - NEEDS UE5 DUMP`, TERMINAL: TatDump/
  CUE4Parse JSON (Properties + CachedExpressionData only, `MaterialExpression`
  0) and retoc-legacy `.uasset/.uexp` (1473B/8074B, no shader bytecode) both
  exhausted; cooked graphs stripped at cook time. Do not re-run extractors.
  HorizonFalloff pow-shape / Overall multiplies inside the material undecidable.
- `C_Sky_Gradient` Adjust* runtime application (FRESH-04-38); native C++ callers
  of `RefreshMaterial`/`UpdateSunDirection` (FRESH-04-06); `RichCurve.cs`
  eval formula (carried from prior 04-51, curve data re-read; formula not re-read).
- RectLight quad facing axis (FRESH-04-18 — needs GPU capture #284); emissive
  ceilings (FRESH-04-21 — capture-measured, no dump can settle); BLOOM ×0.02
  vs UE semantics (no in-repo Bloom header); 0.03 geometry (FRESH-04-04,
  TERMINAL-STILL_UNVERIFIED); volumetric CDO defaults (extinction/distance/
  anisotropy — need `Default__` export, FRESH-04-23/53); UE `Niagara.hpp`
  offsets for pivot/camera-distance (FRESH-04-03/48, not re-read this round).
- EngineSky `C_Sky_Horizon/Zenith/Cloud_Color` JSONs absent from `extracted/` —
  midnight-family curves unverifiable beyond CDO refs (FRESH-04-07).
- Oracle-dependent collider suspicions: basis⊙scale offset order; `ms_v`
  Vector3-vs-dict; `_gc_owner_index` reset; float-`Scale` shipped census impact;
  fog-volume dropped params (Shape/Noise/Power/Speed) vs `M_LocalVolumetricFog`
  graph. SkyAtmosphere component consequences unmeasured. Playable-only placed
  Niagara count (needs playable-set join); 04-72 gating census (existence only).
- No Godot execution / KF pixel verification this validation (source-level).

## Remaining caveats

- #449/#450/#279/#284/#437 remain OPEN in tracker; FRESH-04-01/02/03 block #279;
  FRESH-04-08/12/13/16/17 block #449 closure on summary wording; FRESH-04-05/06/07
  block #450 honest closure (deletion leg holds, authored-semantics substitution
  does not). FRESH-04-40 doc flips must land before "single owner / 0.0
  everywhere / authored gradient sampled" wording is reused.
- All "fixed" verdicts are static reads at `32fd0e15`; no tests run (read-only).

## Addendum C — Late leaf folds L01 / L08 / L10 (FINAL confirmation)

All three late returns arrived after the FINAL write above and were folded
live (no unresolved lane markers remain at fold time). Ledger grows
55 → **58 tickets (P0:1, P1:24, P2:33)** with three new P2 rows
(FRESH-04-56…58); all other folds refine existing rows.

### L01 — fog scale + producer (16 rows: P1×5, P2×11; 8 clean)

- FRESH-04-04 value leg CONFIRMED; per-axis split leg DONE (`:98` vs `:102`
  separate consts). Distinct authored `FogDensity` across 16 presets =
  0.01/0.02/0.04/0.05/0.06/0.075/0.1/0.12/0.15/0.16/0.25/0.3/0.4/0.75/3.0 —
  `0.03` absent (grep 0 hits). TERMINAL stands.
- FRESH-04-15 swallow census completed: silent `return None/{}/0` at
  `:115,:117,:121,:135,:139,:144,:147,:156,:163,:174` (+ `_sky_gradient_keys`
  `:189,:193,:195,:213` partial-channel emission `:211-212`); ~85 call sites;
  sole warn `:327-330`; sole fatal exits `:717,:735`. Stale `_fresh_04` cites
  corrected (`591-621` → `589-594`/`616-622` — already in FRESH-04-15).
- DenseFog scatter recomputed **0.167176** (L01) vs 0.167152 (L03) — Δ2.4e-5
  rounding basis (authored 4dp vs float32); FRESH-04-44 pin updated to
  ≈0.1672. `EndDistance` field exists (`Engine.hpp:14639 @0x02CC`) authored×0;
  value pairing fabricated in `_fresh_04` F-04-33 only (FRESH-04-44 stands).
- NEW FRESH-04-56: `tools/parse_weather.py:530` | BROKEN | P2 |
  `wind.direction = _norm_vec(windDirection)` always null — input is Rotator
  {Pitch,Yaw,Roll}, `_norm_vec` needs {X,Y,Z}; correct `direction_rotator`
  sibling at `:521-529`. Fix: drop dead key or alias rotator dict.
- NEW FRESH-04-57: `game/src/ui/main_menu.gd:500-508` | INVENTED-SCALE | P2 |
  Desktop volumetric block density 0.0012 / albedo `(0.55,0.32,0.62)` / aniso
  0.45 / length 45.0 vs authored lobby volumetric (profile formula → 0.0041,
  aniso 0.05, length 120, albedo `[0.7725,0.9333,1.0]`); menu level fog volume
  authors density 0.0 (L08 live grep). Fix: derive from profile block or
  label `PORT_DECISION` w/ startscreen capture.
- NEW FRESH-04-58: `game/addons/tat2_review/review_baker.gd:515-530` |
  DUAL-WRITER | P2 | Second divergent review env builder (procedural sky +
  ambient-SKY 0.45 + ACES + glow 0.35); calls neither `apply_environment` nor
  `apply_sky`, contradicting `review_environment.gd` mirror claim (`:9-19`).
  Fix: route through `review_environment.build()` or label divergence; never
  cite baker captures as parity.

### L08 — env writers census (14 rows: P1×10, P2×4; 10 clean)

Writer census (live, `game/src` + `game/addons/tat2_review`):
`tonemap_exposure` 9 sites/6 files; `ambient_light_energy` 11/8;
`background_energy_multiplier` 2/2 (**no mission-path writer** — apply never
sets it, Godot default 1.0 stands; prep diet `STAGE_SKY_ENERGY×grade :969`
is the only 1.0 writer besides menu 1.8); `glow_*` 12 `glow_enabled` sites/9
files; LUT 5 sites/3 owners; `volumetric_fog_density` 4 sites (profile
`:1328-1332`, menu `:504` → FRESH-04-57, guildhall mission `:461`, review `:69`).

- FRESH-04-08 refined: audit order is fallback `:430` → apply `:442` (mobile
  re-applied inside `:1535-1536`) → sky `:443` → mobile `:444` → guildhall
  stomp `:454-461` → AEM-only-if-meter `:486-492` → level atmosphere
  record-only `:1592-1613` (+PP glow `:1634-1667`) → Den last `:1520-1575`.
  Meter attach (`auto_exposure_controller.gd:66`) duplicates the `:1471` seed
  at the same EV100=−3.0 anchor, then per-frame writes (`:85-87`) **inversely
  stomp Den 1.9** after first measured frame (headless leaves Den standing);
  `:1451` floor dead in model/meter whenever bias≠0 (Den +0.5: AEM 0.813 vs
  floor 1.414; lobby −0.5: AEM 1.626 vs floor 1.15). Three sequential writers
  in one apply (`:1443/:1451/:1471`) — fixed by single-owner pick-per-mode.
- FRESH-04-13 refined: prep lobby live ambient = 5.0×0.08 = **0.40** (header
  `:78` "0.35" stale pre-raise ceiling — comment drift, fold into FRESH-04-45
  class); review literals `review_environment.gd:143` 0.38 + `review_baker.gd:527`
  0.45 added to census.
- FRESH-04-16/17 refined: mobile caps run inside profile (`:1535-1536`) +
  explicit (`mission_controller.gd:444`) but PP/Den only re-check
  `glow_enabled()` — Den bloom 0.15 reintroduces >0.12 mobile cap on
  non-PERFORMANCE tiers. Den dead-branch quantification exact: profile-Den
  0.076032 (all five props overwritten by hand 0.45/0.15/0.85/1.25 levels 0-3);
  PP-Den latent-dead (sole `BloomIntensity` = menu level file, L08 grep).
- VERIFIED-CLEAN additions (L08): meter node hygiene (freed on failed setup
  `:491-492`, compositor removed on exit `auto_exposure_controller.gd:141-157`);
  prep `_apply_stage_grade` warn-invents-nothing (`mission_prep_ui.gd:951-952`);
  baker divergence → FRESH-04-58 (not clean).

### L10 — doc drift (31 rows; A:14 B:10 C:2 D:4 E:1)

- Section A (prior tickets): SUPERSEDED 7 (04-1/3/4/12/54/55/56), PARTIAL 6
  (04-10: header superseded `:76-82,:158-162`, plumbing open = FRESH-04-26;
  04-16: gate/aniso/albedo superseded, density open = FRESH-04-23;
  04-52: structural superseded, 0.03/0.08 values labelled-tuning open;
  04-60: shadow/attenuation superseded `:8763,:8776`, barn-door open =
  FRESH-04-18/52; 04-65: generic leg superseded, **admission leg
  CONFIRMED-STILL-TRUE** `:9163`; 04-76: tint superseded, pulse/hdr open =
  FRESH-04-02), CONFIRMED-STILL-TRUE 1 (**04-59** — FRESH-04-40 corrected
  in-place this fold).
- Section B (REWRITE_SUMMARY): CONFIRMED 3 (`:61` scale leg,
  `:66-70` deletions scoped to gameplay+prep, `:21` census line), PARTIAL 7
  (`:59-63` unscoped single-owner, `:64-66` "(fallback pow shape)" stale —
  consumption now enabled-branch stronger than written, `:71-75` "0.0
  everywhere" false unscoped (menu 0.5 `:494` vs volumetric 0.0 `:508`),
  `:76-81` "`collider_budget_ok` now gates" **FALSE as gating** (log-only,
  consumer comment `:1282-1286` admits continue — FRESH-04-09),
  `:313`/`314` duplicates, `:48` "All emitted" overbroad), SUPERSEDED 0;
  foyer sub-leg `:76-78` UNVERIFIED (no grep this lane — carried, not counted).
- Sections C/D/E: F-04-22 (2/2 CONFIRMED-STILL-TRUE false comments =
  FRESH-04-37), F-04-44 (4/4 stale = FRESH-04-47, incl. Den bias **+0.5**
  `midnight_clear_thieves_den.json:277` → pow2 1.414, not 1.9),
  F-04-12 (PARTIAL: header overbroad — bulk chain deleted true,
  `oldmanorpanels` bind `:1978-1982` survives uncounted = FRESH-04-29;
  `:1194` wet-ground scoping excluded).

### FINAL counts (supersede Counts section above)

**58 tickets (FRESH-04-01…58): P0:1, P1:24, P2:33.** +19 verified-clean
items. Leaf ledger: L01/L02/L03/L05/L06/L07/L09 RETURNED; L04/L08/L10
lead-self-completed + late-return corroborated. Zero unresolved markers.
Runtime behaviour **not verified** (no Godot/make/CI run at any point).

## Terminal records (residue closure)

Terminal records: M_Sky graph TERMINAL dual-route (TatDump JSON + retoc legacy, MaterialExpression=0); 0.03 derivation TERMINAL-REFUTED (KF calibration); RectLight axis TERMINAL (needs GPU capture). See _closure_04_05.md + _terminal_annex.md.


**Final-evidence addendum (04-50 payload leg RESOLVED):** cooked ShaderArchive cracked (CUE4Parse FSerializedShaderArchive v2); M_Sky map = entry 423 hash `81842fd7…`, archive slot k=173, 8 shaders (VS×3/PS×3/CS×2-Nanite), blobs extracted to /tmp/msky_extract/; param names hashed (0 plaintext hits archive-wide); graph semantics TERMINAL pending DXIL disassembly. See `_fresh_final_evidence.md` Task 1.

**Final-evidence2 addendum (04-50 DXIL leg TERMINAL):** DXIL disassembly attempted — llvm-dis rejects DXIL slices (`Invalid bitcode signature`); CUE4Parse has 0 DXIL utilities; no dxc-class tool available. Structural facts: DXBC@65, DXIL@315/355/336, no raw float immediates (3.0/0.848437 = 0 hits — cbuffer-fed). HorizonFalloff pow-target undecidable without DXC-class tooling. See `docs/re_validation/_fresh_final_evidence2.md` Task 1.

**Final-evidence3 addendum (04-50 DXIL TERMINAL-tooling):** 9/9 llvm-dis-23 trials reject DXIL slices (`Invalid bitcode signature`, control clang bitcode rc=0 disassembles fine); no DXC-class reader on host (pip `directxshadercompiler` no distribution). Payload facts (DXBC@65, DXIL@315/355/336, BC magic @332/375/356) re-verified live. Graph semantics remain TERMINAL pending DXC-class tooling; do not re-run extractor/llvm-dis. See `_fresh_final_evidence3.md` Task 1.

**Final-evidence5 addendum:** CUE4Parse-native signed extraction byte-identical (sha256) + dxv/dxc still rc=1 — 04-50 TERMINAL-DXIL-tooling stands strengthened. See `_fresh_final_evidence5.md` Task 1.

**Final-evidence7 addendum (04-50 DXIL TERMINAL-exhausted):** oracle-controlled reconstruction search (39 dxv/llvm runs, controls rc=0) — all candidates rejected (`0x80070016` container-shape / `0x80004005` bitcode size); UE5.5 reshaping at three layers (bit-packed header, bit-packed BC wrapper, non-aligned subheaders). No HorizonFalloff ops obtained. See `_fresh_final_evidence7.md` Task 1.

**Final-evidence8 addendum (04-50 TERMINAL-exhausted):** bounded dxv-oracle reconstruction (53 runs, controls rc=0) — UE chunk records carry no u32 size field; BC streams end mid-record (declared DXIL span exceeds entry bytes by 530/430/683 B systematically; truncated-control discriminator reproduces `0x80004005`). Reconstruction from blob bytes alone impossible; DXC present but container-shape rejected. See `_fresh_final_evidence8.md` Task 1.

**Final-evidence9 addendum (04-50 TERMINAL-final):** UE-aware reader built (65B prefix fields documented); 36 dxv-oracle candidates (controls rc=0; dxv ignores container hash) — all rejected; BC tails truncated in-entry (+530/+430/+683 B) is the root cause, no header layout restores missing records. HorizonFalloff ops: 0 obtained. See `_fresh_final_evidence9.md` Task 1.

**Final-evidence10 addendum (04-50 TERMINAL-final):** IoStore decode resolved — v2 17B records at base 288448 are sane (brief's 288444 was the count word; IoStore-packed refuted); authoritative field = `Size` (ΣSize tiles region exactly; UncompressedSize reads neighbor heads). Declared DXIL payload exceeds present span by 538/438/691 B — truncation is inside the stored entry itself. Span-rebuilt containers still fail dxv; `dxc -dumpbin` segfaults. No longer read exists. See `_fresh_final_evidence10.md` Task 1.

**Final-evidence11 addendum (04-50 decode proof):** entry-table base 288448 decodes sane (PS Freq=3; Size=5825/5961/6233 = blob lengths; ΣSize tiles region). Seek-corrected extraction sha256-identical to prior slices. No alternate copies in Global archive (shader hashes 8d75f41c/c94ac446/e07da7b4 absent). Truncation is inside stored entries (declared DXIL span exceeds entry bytes); DXIL semantics TERMINAL stands. See `_fresh_final_evidence10.md` Task 1 + Depth-0 decode check this round.

**Final-evidence11 RESOLUTION (04-50 pow-target):** entries are Oodle-compressed spans (tile exactly; decompressed 7539/7663/8211 B, DXBC walks tile, dxv `Validation succeeded` ×8 with rc=0 controls, `dxc -dumpbin` rc=0). Semantics from PS disassembly (entry 3297): `t=1−Saturate(Dot(dir,(0,0,−1)))`; `w=Exp(Log(t)·CB1[1].x)` guarded/saturated; `out=base+(Zenith−base)·w` — **HorizonFalloff is the exponent on t; pow result is the saturated lerp weight toward Zenith; no colour multiply; no exponent max-guard (guard is on t)**. Port's horizon-normalisation divide + `pow(up)` + exponent guard have no UE counterpart (FRESH-04-05 stands). See `_fresh_final_evidence11.md`.

**DXIL disassembly verbatim (entry3297 PS, dxc -dumpbin):** `%159=cbufferLoad…; %160=Dot3(dir,(0,0,-1)); Saturate; %161=1-that; %163=CB1.x; %164=(%161<=2^-25); %166=Log(%161)*%163; %167=Exp(%166); %168=select(%164,0,%167); %169=Saturate(%168); out=base+(CB1.yzw-base)*%169` — HorizonFalloff is CB1.x exponent on t; pow result is saturated lerp weight; no colour multiply; guard on t not exponent. Full text: /tmp/msky_out2/dxbc/entry3297_disasm.txt (600 lines, dxv Validation succeeded on decompressed container).

## Terminal annex — remaining STILL_UNVERIFIED (per-ticket proof, final)
- `04-04`: header row census stands; no new primary route since. TERMINAL-basis recorded. `STILL_UNVERIFIED`.
- `04-50` RESOLVED: DXIL disassembly (evidence11 + verbatim funnel appended above) — HorizonFalloff = exponent on t=1-Saturate(Dot(dir,(0,0,-1))); pow = saturated lerp weight to Zenith; no colour multiply; guard on t. Port divide/pow(up)/exponent-guard = MISMATCH_CONFIRMED direction pinned by FRESH-04-05.
- Density-scale (0.03) leg: KF calibration only in shipped dump; no positive UE5 source. TERMINAL-basis stands.

**FRESH-04-38 Adjust* runtime-leg record (DXIL route):** all 8 decompressed M_Sky disassemblies (/tmp/msky_out2/dxbc/, evidence11) searched for saturation-grading constants 0.299/0.587/0.114 (luma weights): 0 hits in every file. The M_Sky PS trio (3297/3299/3300) contains no AdjustSaturation-style grading ops; its CB consumption is the zenith/horizon funnel only. Producer gap (generated Adjust* 0/16, FloatCurves keys only) unchanged; runtime-consumption leg narrowed to: no UE consumer in the sky PS path. UNVERIFIED leg stands for any other consumer (fog/native), recorded not extrapolated.
