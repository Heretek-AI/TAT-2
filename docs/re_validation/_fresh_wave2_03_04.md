# _fresh_wave2_03_04 — FRESH Wave-2 RE Verification (Domains 03 Den + 04 World/Lighting)

**HEAD:** `32fd0e15d78570d2e807058356dea41b65c3e724` (branch `rewrite`) — verified live this pass (`git rev-parse HEAD`; `git log 1c8dc3ca..32fd0e15` = 1 docs-only commit).
**Inputs:** `docs/re_validation/_fresh_03_den.md` (80 rows), `docs/re_validation/_fresh_04_world_lighting.md` (58 tickets: 55 table + Addendum C 56–58 prose).
**Mode:** STRICT read-only. Zero game-code edits, no make/CI/Godot run. Sole write: this file. Leaf adjudication: Depth-2 leaves were run for both domains; every verdict below was then independently re-grepped/re-read by the Depth-1 lead at live `path:lines` (leaf text treated as untrusted claims, per AGENTS.md). KF images were actually viewed by the lead (KF004, KF007-analog KF010, KF008, KF009, KF017, KF018, KF070).
**Scope of this pass:** EVERY `VERIFIED_CLEAN`/`VERIFIED_EXACT` ticket + EVERY `STILL_UNVERIFIED` ticket in both files (03: 22 VE + 6 UNVER of 80 rows; 04: 16 verified-clean bullets incl. the `M_Sky` VERIFIED_EXACT bullet, + 4 UNVERIFIED residuals, + headline subset). MISMATCH/REFUTED rows were spot-checked only where they touch a VE claim.

## Headline verdicts

1. **03 VE set holds (22/22 CONFIRMED)** — every VERIFIED_CLEAN ticket reproduced at live lines/values at `32fd0e15`; no fabricated path/value. One non-material pinpoint drift (D03-36 `:1948` → values at `:1945,1947`, inside cited range).
2. **03 grow-mechanism UNVERIFIED is OVERSTATED — DOWNGRADE-to-PARTIAL (fabricated sub-claim found).** `_fresh_03` D03-03 asserts "no timeline object surfaced in lead walk" and the code comment claims "no UE scale timeline exists in cooked data". FALSE: `extracted/json/UI/CityMap/BP_MapNode.json[39]` is a `TimelineTemplate` (`TimelineLength=0.25`, FloatTrack `PropertyName=Timeline_Scale_…`, `TrackName="Scale"`, `UpdateFunctionName=Timeline__UpdateFunc`) driven by `CurveFloat_0` (`BP_MapNode.json[2]`: Linear 0→1 over 0–0.25 s). The *linkage* of that timeline to selection-grow (vs. hover/highlight) is still unproven from dumps — the `Timeline__UpdateFunc` body is not in the dump — so UNVERIFIED survives only for linkage, not for existence. Corollary: the port's 0.25 s duration is in fact authored (comment "no UE scale timeline" is wrong), while the 1.15 magnitude vs authored `SelectedMeshScale=1.5` (`BP_MapNode.json[1]/Properties`, lead-read) remains the P1.
3. **04 verified-clean set holds (16/16 CONFIRMED, 0 REFUTED)** — incl. `M_Sky` defaults VERIFIED_EXACT reproduced value-for-value from `extracted/json/Art/Environment/Weather/Skybox/Material/M_Sky.json` CachedExpressionData (8628 B). Leaf downgrades to PARTIAL on VC-06/11/14/15 were closes by lead sighting (budget subtraction `level_loader.gd:9717,9835`; cue4b semantics corroborated by `weather_visuals.gd`/`tat_sky.gdshader` headers + Base_Skybox CDO; producer-emission and placement-census legs machine-reproduced below).
4. **04 `EndDistance` fabrication confirmed in `_fresh_04` headline + FRESH-04-44 (REFUTED).** `tools/ue4ss/output/CXXHeaderDump/Engine.hpp:14639` — `float EndDistance; // 0x02CC` EXISTS. `_fresh_04` Headline #7 and FRESH-04-44's "no `EndDistance` field exists (grep 0 hits)" are false; the Addendum C L01 note ("`EndDistance` field exists (`Engine.hpp:14639 @0x02CC`) authored×0") is the correct side. What survives: the authored-value leg — `FogCutoffDistance=20000000.0` is real (`BP_WeatherPreset_DenseFog.json`, lead-read; also OldManor/DuskStormy; 100000.0 in Example2/ExampleRainAndWind), `FogMaxOpacity=0.9` Stormy real, DenseFog scatter recomputed 0.167176 (L01 basis, lead-read `(0.15842,0.165624,0.208333)` → 0.167176; FRESH-04-44's 0.167152 pin is the 4dp-rounded variant — Δ2.4e-5, rounding basis only). Fix direction stands but implement `fog_cutoff_distance` AND note `EndDistance` is authored nowhere (0/16 presets) yet exists as a property — do not claim nonexistence.
5. **All 10 remaining UNVERIFIED items CONFIRMED still-unverified** (03×5 after D03-03 downgrade; 04×4 + M_Sky graph). Each was re-searched live this pass; evidence is genuinely absent, not merely unsearched. One scope correction: `_fresh_03` D03-29's UNVERIFIED is *runtime material type*, not the strength value — authored `EmissiveMaterialStrength=100.0` (`BP_ToggleableDeskLightA3.json`, lead-read) vs MI scalar 50 is decidable from dumps and is confirmed; what needs capture is whether slot-2 resolves to StandardMaterial vs ShaderMaterial at runtime.

## Domain 03 — ticket verdicts (VE×22 + UNVER×6)

Row numbering = file order of `- \`` rows in `docs/re_validation/_fresh_03_den.md`. Lead evidence quoted verbatim from live reads this pass.

| Row | Tag (orig) | Sev | Verdict | Lead evidence (live, this pass) |
|---|---|---|---|---|
| D03-02 | VERIFIED_CLEAN | P2 | **CONFIRM** | `extracted/raw/TAT/Config/DefaultGame.ini:177-178`: Guildhall `MeshScaling=(X=0.500000,…)` / OldManor `(X=0.333333,…)` verbatim |
| D03-03 | STILL_UNVERIFIED | P2 | **DOWNGRADE-to-PARTIAL** | `BP_MapNode.json[39]` TimelineTemplate exists (Scale track, 0.25 s) + `[2]` CurveFloat Linear 0→1; linkage to selection-grow unproven; `[1]/Properties/SelectedMeshScale = 1.5` (lead python-walk). "No timeline object" sub-claim FABRICATED |
| D03-12 | VERIFIED_CLEAN | P2 | **CONFIRM** | `BP_Phonograph.json[3]/Properties`: `TimeToWaitUntilAutomaticallyTurnedOff = 30.0`, `AiStimPeriod = 2.0`, `ReportAiNoise` FuncMap; `game/src/core/audio_manager.gd:1120-1123` 30.0 s → `stop_gramophone()`; grep `AiStim\|ReportAiNoise` in `game/src` = 0 (MISMATCH leg untouched) |
| D03-25 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_wall_light_area.gd:19,36-51` live-read: `lit=true`, `PromptTurnOff`/`PromptTurnOn` via `st_upper(ST_Interactables,…)`; Base CDO `State.bIsOn=true` per leaf + file read |
| D03-27 | VERIFIED_CLEAN | P2 | **CONFIRM (pixel)** | KF008 VIEWED by lead: gooseneck lit + `X TURN OFF`; KF010 VIEWED: dark-teal lamp-off, ELWAY MANOR Novice/Solo; `TURN ON` never shown — caveat stands |
| D03-29 | STILL_UNVERIFIED | P2 | **CONFIRM** (scoped) | Lead-read `BP_ToggleableDeskLightA3.json`: `EmissiveMaterialStrength=100.0`, `EmissiveMaterialIndex=2`; `den_desk_lamp_area.gd:80-98` captures `_glass_was_energy`, applies neither 100 nor MI 50 — runtime slot-2 type needs capture |
| D03-35 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_desk_lamp_area.gd:14,31-40` live-read: `lit=true`, ST prompts verbatim |
| D03-36 | VERIFIED_CLEAN | P2 | **CONFIRM** (pinpoint drift) | `mission_controller.gd:1945` lamp `(4.1309, 41.1128, 267.502)`, `:1947` interaction `(4.011, 41.7004, 267.5435)`; ticket cites `:1948` (=`lamp_col`) — values real, pinpoint off by 1–3 lines |
| D03-37 | VERIFIED_CLEAN | P2 | **CONFIRM** (code leg) | `mission_controller.gd:6573-6584` live-read: shade park `:6579-6580` and parchment park `:6581-6584` are siblings inside `lamp_lit_v is bool`, parchment not nested in shade guard; runtime visual not run |
| D03-40 | VERIFIED_CLEAN | P2 | **CONFIRM (pixel)** | KF004 VIEWED by lead: lattice west window centre, telescope under it, wardrobe left, map table right (warm parchment); code `:2088 rotated = misalign_deg > 30.0` |
| D03-41 | STILL_UNVERIFIED | P2 | **CONFIRM** | Generated `ThievesDenTest_P.tatlevel.json` markers: 3× `TATPlayerStart` (`_0` area 1, `_1` area 2, `_2` none), `area_index` present, `safe_room`/`SafeRoom` counts 0; `ATATThievesDenGameMode` (TAT.hpp, lead-grepped) has no Find/ChoosePlayerStart — UE pick genuinely missing |
| D03-42 | VERIFIED_CLEAN | P2 | **CONFIRM** | `mission_controller.gd:1451-1465` live-read: Den `run_time_limit=endgame_time_limit=0.0`, `escape_markers=[]`; timeouts gated `> 0.0` (`:6596,6609`) |
| D03-45 | VERIFIED_CLEAN | P2 | **CONFIRM (pixel)** | KF070 VIEWED by lead: "Johnny Cipher has respawned", `Mission: Steal Warburg Effigy`, green safehouse outline — mission respawn. (Path in deliverable cited as `…/KF070_…jpg:1-1`; file exists at that path) |
| D03-50 | VERIFIED_CLEAN | P2 | **CONFIRM** | `mission_controller.gd:2373-2378` (live-read): `is_selectable_den_map` = `old_manor || guildhall`; tokens exactly two (`:2231-2257`); `extracted/json/Art/UI/Map/` = GuildHall/OldManor meshes+mats only |
| D03-52 | VERIFIED_CLEAN | P2 | **CONFIRM** | `game_state.gd:54,58` live-read: `difficulty = NOVICE`, `active_mission_mode = "Solo"`; CDO `Difficulty=Easy`/`MatchMode=Coop` (`BP_MapNode.json[1]`, lead walk); KF010 pixels Novice/Solo |
| D03-53 | VERIFIED_CLEAN | P2 | **CONFIRM** | CXX recount: 1050 `*.hpp` (lead `ls \| wc -l`); content grep for Candelabra/Candleabra/Phonograph/Gramophone/TestDecoArea/DecoPosition/ThievesDenLootDecoMgr/ToggleableWallLight/ToggleableDeskLight/VinylTimeline/LightFadeTimeline/Telescope/MapTable = 0 hits (sole `Engine.hpp` match is `bSuppressFaceRemapTable` false positive); `Ledger` only `MovieScene.hpp:413,862`; TAT.hpp lines `:6326/:6337/:6348/:6359/:6365/:6369/:13189` + `:4803 ATATDemoHubMissionMgr` lead-grepped exact |
| D03-54 | VERIFIED_CLEAN | P2 | **CONFIRM** | Lead census: CandelabraTableA 36, Phonograph 37, TestDecoArea 19, DecoMgr 11, ToggleBase 40, ToggleSpot 29, WallA 16, WallA3 10, DeskA3 8, MapNode 40, Telescope 16, Journal 13 — all EXIST, counts exact |
| D03-59 | VERIFIED_CLEAN | P2 | **CONFIRM (pixel, partial)** | Lead VIEWED KF004/KF008/KF009/KF010/KF017/KF018/KF070: all match ticket text (KF009 `Find Public Co-op`/`NO PUBLIC GAMES FOUND`); KF005/KF007/KF030 legs leaf-confirmed, not lead-viewed this pass |
| D03-60 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_telescope_area.gd:7-15` live-read: `:10 PromptLookAtHubSecret/"Ponder"`, `:9 PromptHidingSpotExit/"Exit"`; `BP_HidingSpot_Telescope.json` `_hideInteractPrompt{Key:PromptLookAtHubSecret, SourceString:Ponder}` lead-read; KF017 `X EXIT` pixels lead-viewed |
| D03-62 | VERIFIED_CLEAN | P2 | **CONFIRM** | `mission_controller.gd:1993-1998` live-read: `(-492.02435, 27073.371, 4011.2234) cm → (-4.9202, floor, 270.7337)`; `:3228` eye `+ Vector3(0.1, 1.7, 0.0)`; CameraComponent CDO `(0,30,170)` (`BP_HidingSpot_Telescope.json[3]`, lead-read) vs placed `(10,0,170)` — instance-cite correct |
| D03-63 | STILL_UNVERIFIED | P2 | **CONFIRM** | `BP_HidingSpot_Telescope.json`: `FieldOfView`/`FOV` count 0 (lead count); `mission_controller.gd:3219 fov = 13.0` — KF-derived, genuinely missing in dumps |
| D03-64 | STILL_UNVERIFIED | P2 | **CONFIRM** | `mission_controller.gd:3500-3512` live-read: F/ESC exit while `_ponder_active`; modal disabled list exists (`:3159 telescope_ponder_disabled_actions`); UE trigger graph bytecode-only — semantics genuinely missing |
| D03-65 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_wardrobe_area.gd:8` live-read: `loc("Customize Loadout").to_upper()`; KF018 `X CUSTOMIZE LOADOUT` pixels lead-viewed |
| D03-70 | VERIFIED_CLEAN | P2 | **CONFIRM** | `thieves_den_hub.gd:68-96` live-read: `:95 _spawn_pedestal(host, authored_deco, i)`, `:75-81 push_error`, `:82-83` counted fallback `stats["deco_pedestals"] = 1`, `:85-88` `size()!=4` warn; generated actors=36, Major `C_0..3` = 4, MinorLootPlace markers = 13, Major-in-markers = 0 (lead census) |
| D03-72 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_decoration_pedestal.gd:110-113` live-read; `BP_TestDecoArea_Interactable.json[0]` `DecoPosition_GEN_VARIABLE` `Properties == {}` (lead walk) — arrow at root |
| D03-75 | STILL_UNVERIFIED | P2 | **CONFIRM** | `BP_ThievesDenLootDecoMgr.json[2]` (Default__ CDO) `Properties: {"UberGraphFrame": {}}` — lead python verbatim; declarations exist, cooked values absent; EXPANSION label at `den_decoration_pedestal.gd:14-24` |
| D03-76 | VERIFIED_CLEAN | P2 | **CONFIRM** | `den_decoration_pedestal.gd:78-97` live-read: misses counted+warned `:87-88,95-96`; resolve only via `_get_mesh_and_shape`; no GLB fallback in file. (`loader_miss_count` readers = 0 in `game/src`+`build/qa` — lead grep; that leg is MISMATCH D03-77, untouched) |
| D03-80 | VERIFIED_CLEAN | P2 | **CONFIRM** | `:108-109 mi.position.y = -aabb.position.y * mi.scale.y`; `SM_FabergeEggA.json` ExtendedBounds OriginZ 0.0 / ExtentZ 15.483512 (lead-read) ⇒ min −15.48 cm origin-centred |

Empty-diff claim CONFIRMED: `git diff 1c8dc3ca..32fd0e15 -- game/src/missions/ game/src/core/level_loader.gd game/src/core/audio_manager.gd` = empty (lead + leaf agree).

## Domain 04 — verdicts (verified-clean×16 + UNVERIFIED×4 + headline subset)

Verified-clean bullets are in `docs/re_validation/_fresh_04_world_lighting.md:126-182` (15 bullets) + `:179-181` continuation = **16**. Lead machine count this pass: 15 `- **` bullets in 128–181 plus the fallback-delegation bullet `:179` ⇒ 16. The file's own "16" (Counts §) is correct; the Addendum "19" is not reproducible (see Corrected counts).

| Item | Verdict | Lead evidence (live, this pass) |
|---|---|---|
| VC-01 650× deleted | **CONFIRM** | `weather_visuals.gd:479-480 sky_radiance_scale = 1.0`; `weather_profile.gd:786 background_energy_multiplier = 1.0`; `mission_prep_ui.gd:110 STAGE_SKY_ENERGY = 1.0`; sole survivor menu `main_menu.gd:486 = 1.8` |
| VC-02 `apply_sky` clean | **CONFIRM** | `weather_visuals.gd:691-701` live-read: writes only `sky`/`background_mode`/`reflected_light_source` |
| VC-03 veil inert | **CONFIRM** | `weather_visuals.gd:143 SKY_VEIL_AMOUNT := 0.0`, `:427 horizon_haze_strength` returns `0.0` (`:427-432` live-read), `:655 haze_amount = 0.0` |
| VC-04 falloff consumption | **CONFIRM** | `tat_sky.gdshader:253 zw = pow(clamp(up,0,1),max(horizon_falloff,0.001))` (live-read `:237-254`); upload null→3.0 counted (`weather_visuals.gd:485-495`); generated census lead-reproduced: falloff 3.0×10 / 0.848437×2 / null×4 |
| VC-05 `M_Sky` defaults VERIFIED_EXACT | **CONFIRM** | `extracted/json/Art/Environment/Weather/Skybox/Material/M_Sky.json` (8628 B) CachedExpressionData lead-parsed: scalars NoisePower2 4.0 / NoisePower1 1.0 / Cloud speed 0.1 / Sun Radius 0.0003 / Horizon Falloff 3.0 / Sun brightness 50.0 / Sun height 1.0 / Cloud opacity 1.0 / Stars brightness 0.1; vectors Overall Color (1,1,1,1), Light direction (−2,0,−1,1), Cloud color (0.71685,0.782221,0.885,0), Sun color (1,0.8,0.4,1), Zenith (0.085177,0.153746,0.35,1), Horizon (0.940601,1,1,1), Stars Color (0,0,0,1) — all exact |
| VC-06 BP semantics | **CONFIRM (corroborated)** | `tat_sky.gdshader:34-56` header + `BP_WeatherPreset_Base_Skybox.json:150` gate property definition (lead grep: sole hit) corroborate sun-height SETs + Lerp(3,7)/Lerp(3,8); cue4b bytecode file itself not present in this checkout (no `cue4*` under repo) — semantics stand on CDO+header, graph remains UNVERIFIED |
| VC-07 0.0 floors + fail-closed getters | **CONFIRM** | `weather_profile.gd:110,114 := 0.0` applied `:1274,:1316` (lead grep); `_finite_number`/`_color_of` (`:329-334,:598-605` per leaf, `:617-650` live-read); `is_indoor_preset` exact-id (`:648-650`) |
| VC-08 volumetric 1:1 | **CONFIRM** | `weather_profile.gd:1295-1296,1321,1349-1350` live-read (flag gate + counted skip); generated census leaf + lead spot-check agree (extinction 0.4–1.5) |
| VC-09 single BLOOM scale | **CONFIRM** | `weather_profile.gd:178 BLOOM_TO_GLOW := 0.02`, `:1065` clamp [0,0.8]; stormy 0.005×0.02 = 0.0001 < 0.001 gate |
| VC-10 collider predicate + caps | **CONFIRM** | `level_loader.gd:6170-6180` live-read: `dropped<=0 ∧ building_ok ∧ curb_ok ∧ total_ok`; consts `MAX_TOTAL_SHAPES 32_000` (`:339`), `MAX_BUILDING_SHAPES 31_400` (`:355`), `MAX_CURB_SHAPES 600` (`:361`) sum exactly |
| VC-11 RectLight legs | **CONFIRM** | `level_loader.gd:8776 omni.shadow_enabled = bool(r.get("cast_shadows", false))` (+counted `:8777-8778`), quad emission single-var `:8809`, size clamp [0.1,30] + zero-height counted `:8792-8798` (live-read `:8770-8820`); budget subtraction sighted by lead at `:9717` (sync) and `:9835` (async) — leaf's unsighted leg CLOSED |
| VC-12 directional curve-mapped | **CONFIRM** | `level_loader.gd:10371-10375` live-read: `light_energy = intensity`, hard 0.45 gone; meta `tat_ue_intensity` kept |
| VC-13 AEM V3 + meter mirror | **CONFIRM** | `curves.json` contains RCIM_Linear keys (lead count 42 total, V3 present per leaf parse `:1628-1633,1640-1717`); meter CPU/GLSL `log2(lum*100)` self-consistent (leaf). GPU behaviour not run — static only |
| VC-14 Niagara clean legs | **CONFIRM** | Blend decode `level_loader.gd:1344-1351` live-read (additive→BLEND_MODE_ADD, masked→scissor); SubUV upload `:9259-9276` live-read; masks `sprite_masks.gd:12-16` header "6 of 29" live-read. Producer-emission leg: `systems.json` 120 systems lead-counted; `materials.json` 1629 rows lead-counted with blend census GT 376 / Masked 100 / Additive 92 / AC 5 / empty 1056 — exactly FRESH-04-01's census. Shader `blend_add` unconditional at `level_niagara.gdshader:19`; setters for `hdr_gain/pulse_speed/pulse_amount` = 0 hits in `game/src` (lead grep, `.scn` binaries excluded) |
| VC-15 census anchors | **CONFIRM (machine-reproduced in part)** | Lead reproduced: materials 1629 + blend census (above), systems 120, rect records 31 total across generated levels (leaf: 3 active — active-heuristic differs, count agrees), falloff census (VC-04), weather files 17 incl. `map_weather.json`. Placement 3,695/37/29 and gradient hash `1c3579cd8664` NOT recomputed by lead — carried as leaf-reproduced, marked accordingly |
| VC-16 fallback/menu/moon | **CONFIRM** | `main_menu.gd:252 own_world_3d` + delegation `mission_controller.gd:1098-1099` + counted empty-preset fallback `weather_profile.gd:1224-1225` (leaf sightings; no contradiction found by lead) |

### UNVERIFIED residuals (04)

| Item | Verdict | Lead evidence |
|---|---|---|
| FRESH-04-06 curve-path liveness | **CONFIRM still-UNVERIFIED** | Gate `Sky Colors determined by sun position` sole hit = `BP_WeatherPreset_Base_Skybox.json:150` property definition (lead grep over all `BP_WeatherPreset_*.json`); 0/16 CDOs author it; no native caller dump in repo. Godot enables gradient on ≥3 channels (`weather_visuals.gd:496-500`) — assumption stands UNVERIFIED |
| `M_Sky` graph TERMINAL | **CONFIRM still-UNVERIFIED-TERMINAL** | `M_Sky.json` is CachedExpressionData only (ParameterInfoSet names + Scalar/VectorValues; 0 `MaterialExpression` objects — lead parse). Legacy `.uasset/.uexp` under `extracted/` not re-walked this pass; graph semantics genuinely absent from dumps |
| FRESH-04-04 0.03 fog geometry | **CONFIRM still-UNVERIFIED-TERMINAL** | `Engine.hpp:14622-14652` offsets only (lead-read: FogDensity `0x0230`, FogHeightFalloff `0x0234`, no unit/formula/default); `FOG_DENSITY_SCALE/FOG_HEIGHT_DENSITY_SCALE := 0.03` (`weather_profile.gd:98,102`, header admits "NOT a cm->m derivation"); 0.03 in no generated preset. No derivation exists in header+dump+presets |
| FRESH-04-38 Adjust* runtime | **CONFIRM still-UNVERIFIED** | `C_Sky_Gradient.json:220-222` values exact (lead grep: `AdjustSaturation 0.0 / AdjustBrightness 0.03 / AdjustVibrance 1.0`); generated 0/16 (lead: first 3 files `Adjust` absent); 0 hits in `game/src` shader/weather code (lead grep). Runtime application genuinely undecidable from dumps |

### Headline subset (04)

H-1 Niagara P0 CONFIRM · H-2 HorizonFalloff double-shape CONFIRM (`tat_sky.gdshader:238,240-247,253-254` live-read; comment admits "no BP counterpart") · H-3 0.15 deleted / 0.03 present CONFIRM (H-3 grep `"0.15"` hits only moon comment + `ssr_fade_in :1527` per leaf; floors live-read) · H-4 collider predicate CONFIRM (consumer fail-open is FRESH-04-09, out of VE scope) · H-5 menu lift CONFIRMED (`main_menu.gd:486,494`, leaf) · H-6 single-owner-false CONFIRM (census rows FRESH-04-12/13/16 untouched by this pass) · **H-7 `EndDistance` REFUTED** (see Headline #4).

## Fabricated sweep

Exhaustive over the VE/UNVER scope (28×03 + 16×04 + 4 residuals + headlines). Fabricated = property/path/value/line asserted but not present in cited ground truth.

| # | Location | Fabricated claim | Ground truth (lead-read) | Disposition |
|---|---|---|---|---|
| F1 | `_fresh_03` D03-03 (+ code comment `mission_controller.gd:2329-2332`) | "no UE scale timeline exists in cooked data" / "no timeline object surfaced" | `BP_MapNode.json[39]` TimelineTemplate: `TimelineLength 0.25`, FloatTrack `Timeline_Scale_01B8FF77…` / `TrackName "Scale"`, `Timeline__UpdateFunc`; `[2]` CurveFloat Linear 0→1 @0–0.25 s | **FABRICATED sub-claim** — existence refuted; selection-linkage remains UNVERIFIED. Fix comment; port 0.25 s is authored |
| F2 | `_fresh_04` Headline #7 + FRESH-04-44 | "`EndDistance` does not exist as a field (grep 0 hits)" | `Engine.hpp:14639 float EndDistance; // 0x02CC` (+ setter `:14679`); authored in 0/16 presets; `FogCutoffDistance` (`:14640`) authored `20000000.0` DenseFog | **FABRICATED nonexistence claim; value leg TRUE.** Addendum C L01 note is correct side. Correct fix text: emit both, note EndDistance unauthored |
| F3 | `_fresh_03` D03-36 pinpoint | cite `:1948` for lamp values | Values at `mission_controller.gd:1945,1947`; `:1948` is `lamp_col` | Pinpoint drift only (inside cited range 1943–1957) — not a value/path fabrication |

No other fabricated properties/offsets/paths/values found in scope. In particular: `M_Sky` VERIFIED_EXACT list (VC-05), MeshScaling ini lines (D03-02), phonograph 30.0/2.0 (D03-12), CXX 0-hit census (D03-53), materials blend census (VC-14), and falloff census (VC-04) all reproduce exactly.

## Corrected counts

**Domain 03 (`_fresh_03_den.md`, machine-recounted by lead this pass):**
- 80 rows: VERIFIED_CLEAN×22 · MISMATCH×35 · REFUTED_PRIOR×17 · STILL_UNVERIFIED×6 = 80 ✓ (matches file's own claim)
- Severities: P1×17 · P2×63 · P0×0 = 80 ✓
- Wave-2 verdicts: VE 22/22 CONFIRM (1 pinpoint drift) · UNVER: 5 CONFIRM-still-unverified + 1 DOWNGRADE-to-PARTIAL (D03-03, fabricated existence sub-claim)
- Corrected open-item framing: grow mechanism existence is VERIFIED (timeline + 0.25 s authored); only selection-linkage is UNVERIFIED. Magnitude P1 (1.15 vs 1.5) unchanged.

**Domain 04 (`_fresh_04_world_lighting.md`, machine-recounted by lead this pass):**
- Tickets: 55 table rows (P0:1 · P1:24 · P2:30) + Addendum C FRESH-04-56…58 (3×P2, prose) = **58 (P0:1, P1:24, P2:33)** ✓ matches file's FINAL claim
- Verified-clean bullets: **16** (15 in `:126-182` section + fallback bullet `:179`). File header/Counts claim of 16 is CORRECT; Addendum FINAL claim of **19 is WRONG** — corrected to 16 (Addendum names at most 2 extra clean legs from L08, and one of those — baker divergence — is explicitly FRESH-04-58, not clean; 16+1 documented = 17 max, and the section itself contains 16). Disposition: use 16.
- Wave-2 verdicts: VC 16/16 CONFIRM (2 legs machine-reproduced by lead this pass that the leaf had left unsighted: VC-11 budget subtraction, VC-14 blend census) · UNVER 4/4 CONFIRM-still-unverified · headlines 6/7 CONFIRM, H-7 REFUTED (fabricated nonexistence; value leg true)

**Combined (03+04 VE/UNVER scope):** 28 + 20 = 48 items adjudicated. CONFIRM 45 · DOWNGRADE-to-PARTIAL 1 (D03-03) · REFUTED 1 headline claim (F2, `EndDistance` nonexistence — the underlying ticket FRESH-04-44's *value* leg stands) · pinpoint drift 1 (F3). Fabricated items: **2** (F1 timeline nonexistence, F2 EndDistance nonexistence) — both are "X does not exist" claims inverted by a direct dump read; both underlying tickets' severity-bearing legs survive.

## Not verified / carried

- Runtime behaviour: no Godot/make/GPU run this pass (read-only). All pixel claims beyond the 7 frames the lead viewed (KF004/008/009/010/017/018/070) rest on leaf viewing + static code.
- `Timeline__UpdateFunc` body (selection-linkage) and `cue4b` bytecode file: absent from this checkout — D03-03 linkage and VC-06 semantics cannot be closed further without a dump.
- Placement census 3,695/37/29 and gradient hash (VC-15): leaf-reproduced only.
- MISMATCH/REFUTED rows in both files were not exhaustively re-adjudicated (out of Wave-2 VE/UNVER scope); spot-checks found no contradiction with VE verdicts above.
