# Agent 083 — Material producers vs CachedExpressionData parity audit (2026-12-11)

Scope: `tools/parse_materials.py` (2,382 lines) + `game/data/generated/materials.json` +
`game/data/generated/parser_coverage/parse_materials.json` vs the extracted
`CachedExpressionData` truth in `extracted/json/`; evaluator support in
`game/src/core/material_graph_evaluator.gd`; M_Sky end-to-end. Read-only; only this file
written. No r2 run: cooked dumps carry **zero** `MaterialExpression*` topology (evaluator
header, `material_graph_evaluator.gd:6-9`: "0 tokens in 12,545 files"), and the shipped
binary's MaterialExpression machinery is already shard-censused (r2wave agent_051:
354 B ctors ×33 + 389 B ctors ×20 @`0x143921080`/`0x143921d70`; agent_045:
`MaterialExpressionSparseVolumeTextureObjectParameter` registration @`0x1432d62e0`) —
ctrs contain no per-material graph data, so a targeted r2 pass could add no authored
function semantics. All graph truth available to the port lives in the dumps below.

## Census (quantified from evidence)

- **Producer output:** `materials.json` = 1,632 materials; `albedo_source` =
  authored 1,006 / none 255 / fallback-ranked 241 / stream-ranked 81 /
  fallback-stem-direct 27 / stream-single 17 / companion-diffuse 5.
  Producer input scan (legacy name/path filter — `extracted/json/materials_index.json`
  absent, verified): 2,381 candidate files → 356 `Material` + 1,236 MI/MIC exports;
  753 carry `CachedExpressionData`; 631 carry `FunctionInfos` (57,922 entries authored).
- **CachedExpressionData group population** (of 753): group 0 scalars 679,
  group 1 vectors 638, group 3 textures 598, group 8 switches 499, group 5 (Font) 1,
  group 6 (RVT) 2, groups 2/4/7 **never populated**. Other populated fields:
  `MaterialLayers` 753, `ParameterCollectionInfos` 415, `DynamicParameterNames` 42,
  `RuntimeVirtualTextureValues` 2.
- **Producer reads** (`_extract_cached_defaults`, `parse_materials.py:790-905`): groups
  0/1/3/8 + `ScalarValues`/`VectorValues`/`StaticSwitchValues`/`TextureValues` +
  `FunctionInfos[].Function.ObjectPath` (deduped). Everything else is dropped silently:
  `DoubleVectorValues`, `DynamicParameterNames`/`DynamicSwitchValues`,
  `ParameterCollectionInfos`, `RuntimeVirtualTextureValues`, `SparseVolumeTextureValues`,
  `TextureCollectionValues`, `MaterialLayers` tree, `PropertyConnectedMask`,
  `QualityLevelsUsed`, all `bHas*` flags, `FunctionInfos[].StateId`, groups 5/6.
- **Coverage (drop ledger):** `parser_coverage/parse_materials.json` = 1,131 distinct
  dropped param names / 40,321 occurrences: cached_scalar 910 names/36,452 occ
  (top: `UV Tiling` ×1,078, `RotateUv` ×995, `U/V Offset/Tiling` ×994 ea),
  cached_vector 108/3,102 (`Multiply` ×633, `Overlay` ×631, `PuddleSettings` ×378),
  texture_param 62/636 (`Custom Noise` ×102, `Mask` ×73), cached_texture 51/131
  (`Distortion_Texture` ×21, `InTexture` ×16).
- **Graph functions:** generated `graph_functions` = 543 distinct full paths over
  1,342/1,632 materials (82.2%). Evaluator `_apply_function_ops`
  (`material_graph_evaluator.gd:233-246`) implements exactly **10**:
  `RemapValueRange`, `MF_AdjustRoughness`, `MF_AdjustMetallic`, `MF_AdjustEmissive`,
  `Blend_Overlay`, `MF_BlendOverlay`, `LinearGradient`, `CheapContrast`, `HueShift`,
  `FlattenNormal` — **533 unsupported (98.2%)**: /Game 416, /Engine 104, /OSECore 6,
  /SpeedTreeImporter 5, /InterchangeAssets 1, /Niagara 1. 1,297/1,632 materials (79.5%)
  hit the unknown fallback; per-material unknown count mean 16.8, median 12, max 61
  (`MI_PlasterD_Oldmanor{,1}`, `MI_Automobile_*`). Top unsupported by materials:
  `WorldAlignedTexture` 670, `BreakOutFloat2Components` 661, `MF_DiffuseAdjust` 648,
  `CustomRotator` 620, `Pi` 606, `MF_BrushWorldAlign` 581, `MF_AdjustAO` 585,
  `HeightLerp` 501, `MF_RainPuddles` 468, `MF_GrungeMask` 449, `ML_EnvBasic` 365.
  Pure component-plumbing (`Pi` 606, `MakeFloat2` 584, `BreakOutFloat3` 382,
  `SplitComponents` 412, `AppendMany` 224, `VectorLength` 222, `SafeNormalize` 199,
  `CreateThirdOrthogonalVector` 191, `Transform3x3Matrix` 183) inflates the count but
  carries no independent surface semantics.

## Findings

| # | Sev | Finding | Evidence |
|---|---|---|---|
| F1 | **P1** | **Evaluator covers 10/543 authored graph functions (1.8%).** Every other function is counted unknown and falls back to plain parameter binding (`_note_unknown`, `material_graph_evaluator.gd:245-258`); the top-10 unsupported are core surface path (world-aligned texturing, diffuse adjust, rain/puddle/grunge layer functions), so 79.5% of materials render without their master graph's defining ops. The 4 texture-space "supported" arms (`LinearGradient` etc.) are also no-ops beyond a `:needs_gpu` uniform (`:241-244`). | `material_graph_evaluator.gd:225-258`; generated census above |
| F2 | **P1** | **Producer name-substring filter silently drops most authored master defaults.** `_scalar_kept` keeps only names containing metal/rough/specular/emissive/flat (`parse_materials.py:828-830`); `_vector_kept` only basecolor/albedo/diffuse/color/colour/param/emissive/tint (`:832-846`). Measured loss: 910 scalar names/36,452 occ + 108 vector names/3,102 occ. M_EnvBasic: **33/35 scalars dropped** (only `Grunge Roughness`, `Vertex Color Roughness` survive; RainPuddles, Wetness Range, U/V Tiling, RotateUv defaults gone) and `PuddleSettings`/`RippleSettings` vectors dropped. M_Sky: **all 9 scalars dropped** (incl. `Horizon Falloff`=3.0, `Sun brightness`=50.0) and the `Light direction` vector (−2,0,−1) dropped. The sky lane survives only because `parse_weather.py:504-507` re-reads `Horizon Falloff` from the CDO — a second, bypassing producer; materials.json is not the sky truth. | `parse_materials.py:790-905`; extracted M_EnvBasic/M_Sky `CachedExpressionData`; coverage census |
| F3 | **P1** | **M_Sky authored textures dropped; invented albedo bound instead.** M_Sky group-3 defaults are `Cloud Texture`→T_Sky_Clouds_M, `Cloud horizon`→T_Sky_Blue, `Cloud Mask`→T_Sky_Clouds_M, but the producer maps only `MainTexture`/`RunesTexture`/`GlyphTexture`→albedo, `EmiTexture`→emissive, `MaskTexture`→opacity (`parse_materials.py:1264-1266,1519-1526`). Generated M_Sky + MI_Sky_Base + MI_Sky_HeavyRain therefore carry `fallback-stem-direct` albedo = `T_SkyboxSmokestacks_D.png` (stem `sky` prefix match) — smokestack diffuse on the unlit sky dome, inside the capped 27-material stem-direct pool. | extracted M_Sky.json `TextureValues`; generated M_Sky/MI_Sky_Base entries |
| F4 | P2 | **Group-3 texture defaults generally under-mapped:** 51 distinct names/131 occ dropped as `cached_texture` (`Distortion_Texture` ×21, `InTexture` ×16, `Height A`, `Puddle Map`, `CausticTexture`…) plus 62 `texture_param` names/636 occ on instances (`Custom Noise` ×102, `Mask` ×73). Fix is classification, not guessing: emit name→path generically and let consumers opt in. | `parse_materials.py:1260-1295,1502,1544`; coverage census |
| F5 | P2 | **Material Parameter Collections dropped entirely** (415/753 masters carry `ParameterCollectionInfos`; e.g. M_AntiStealth_Tripwire → MPC_Wind + MPC_PlayerStealth; M_EnvBasic → MPC_WeatherParameters). No generated field references any MPC, so any MPC-driven runtime value (wind/stealth/weather) is absent from materials.json; whether port visuals depend on it is STILL_UNVERIFIED (lane below). | extracted M_AntiStealth_Tripwire/M_EnvBasic `ParameterCollectionInfos`; zero hits in `parse_materials.py`/evaluator |
| F6 | P2 | **`FunctionInfos` multiplicity and StateId discarded.** Producer dedupes to distinct ObjectPaths (`parse_materials.py:895-904`): M_EnvBasic authored 64 instances → 27 paths generated, StateIds (27 distinct) and per-instance repeat counts lost. Combined with parent inheritance in `resolve()` (`:2029-2034`), the runtime `unknown_class_count` counts inherited duplicates (mean 16.8/mat) — QA must gate on the 533 distinct unsupported, not ref counts. | extracted M_EnvBasic `FunctionInfos[64]`; generated M_EnvBasic (27) |
| F7 | P3 | **Evaluator vector-op support is half-dead.** `Multiply`/`Overlay`/`DiffuseMultiply*` master defaults are dropped by F2's filter (×633/×631 in coverage), so `_apply_vector_ops` (`material_graph_evaluator.gd:144-152`) is reachable only via instance `VectorParameterValues` (present in 209/198 generated materials by that route). Fixing F2 revives it without evaluator changes. | coverage cached_vector top rows; generated vectors census |
| F8 | P3 | **Groups 5/6 + Dynamic params dropped:** Font group (1 material: DefaultTextMaterialOpaque_AlignedToCamera), RVT group (2: M_EnvRVT `RVT Height`/`RVT Color` + `RuntimeVirtualTextureValues` ×2), `DynamicParameterNames` (42 masters, e.g. M_ArcaneWatcher_Tendrils `ErodeRadius/Param2-4`). Census-negligible; honest cut candidates, not blockers. | extracted group census above |

## STILL_UNVERIFIED (no evidence either way; do not invent)

- True per-function graph topology/semantics for the 533 unsupported functions: absent
  from cooked dumps by construction; needs UE-editor function dumps (not in `extracted/`)
  or shader reconstruction evidence before any `MF_*` arm is implemented.
- Whether any shipped material's visible surface actually depends on MPC values at
  runtime in the port (vs the weather lane's CDO reads); requires a per-MPC consumer trace.
- Visual impact of F2's dropped scalars beyond the sky lane (rain/wetness/tiling) —
  needs footage-diff per param family; out of scope here.
- Group 2/4/7 semantics: never populated in 753 sampled masters; no claim made.

## Fix lanes (in priority order)

1. **Producer — stop filtering authored defaults (F2/F7).** Emit all cached scalar/vector
   defaults into `materials.json` (keep the coverage file as classification only); the
   loader/evaluator already ignore what they don't consume. Re-measure M_EnvBasic (35/35)
   and M_Sky (9/9 + `Light direction`) after.
2. **Producer — generic group-3 texture carry (F3/F4).** Emit every group-3 name→path;
   bind M_Sky's `Cloud Texture`/`Cloud horizon`/`Cloud Mask`; drop the stem-direct
   smokestack albedo from M_Sky/MI_Sky_Base/MI_Sky_HeavyRain (frees 3 of the 27-pool).
3. **Evaluator/shader — function arms by material-count, honestly split:** (a) whitelist
   pure plumbing (`Pi`, `Make/BreakOut*`, `AppendMany`, `VectorLength`, `SafeNormalize`,
   `SplitComponents`, `Transform3x3Matrix`, `CreateThirdOrthogonalVector`) as known
   no-op component ops to cut unknown noise; (b) GPU-lane arms for the texture/world
   functions (`WorldAlignedTexture` 670, `MF_DiffuseAdjust` 648, `CustomRotator` 620,
   `MF_BrushWorldAlign` 581, `MF_RainPuddles`, `MF_GrungeMask`, `ML_EnvBasic` layer stack)
   — these need shader translation, not CPU evaluator arms; topology evidence first.
4. **Producer — MPC reference carry (F5):** emit `parameter_collections` paths per
   material (no value invention); consumer trace decides runtime wiring.
5. **QA honesty (F6):** gate on distinct unsupported functions (533) and affected
   materials (1,297), never on inherited ref counts; keep dropped `StateId` list in the
   coverage sidecar if lane 3 needs instance identity.

## Bottom line

The producer faithfully forwards *instanced* parameters and 10 graph functions, but
treats the master `CachedExpressionData` — the only place authored defaults and function
instances survive cooking — as a name-filtered subset: 40,321 dropped param occurrences,
33/35 M_EnvBasic scalars, all 9 M_Sky scalars, M_Sky's real cloud textures replaced by a
guessed smokestack albedo, and 533/543 graph functions (416 of them game-authored)
unevaluated. The sky/weather lane already routes around this via a second producer
reading CDOs directly, which proves the data is recoverable — lanes 1–2 are producer-only
fixes with no new evidence needed.
