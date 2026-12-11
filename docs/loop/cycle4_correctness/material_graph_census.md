# UE-MATERIALS material-graph census (install lane, Depth-1)

Source: `/tmp/opencode/uemat/census.txt` (Depth-0 lane census run, raw counts
reproduced verbatim below). Producer: `tools/parse_materials.py` ->
`game/data/generated/materials.json`. Runtime: `game/src/core/material_graph_evaluator.gd`
(`MaterialGraphEvaluator`, staged from `/tmp/opencode/uemat/staged/`).

## Headline verdict

Cooked dumps carry **no MaterialExpression\* node topology** (0 expression
tokens in 12,545 extracted JSON files; `prop expr keys Counter()` empty).
A Material reduces to CachedExpressionData parallel arrays (plain parameter
names + values); instances reduce to parameter overrides. The UE "graph"
therefore survives only as **authored parameter composition** against the
parent master: vector ops named Multiply / Overlay / DiffuseMultiplyA /
DiffuseOverlayA / BaseColorAdd / EmissiveTintA+B / Fresnel Highlight, scalar
ranges (Roughness Low/High), and switches. `MaterialGraphEvaluator`
evaluates exactly those proven compositions; an unknown graph class is
counted (`unknown_class_count`), never silently dropped.

## Op verdicts (lane-fixed semantics)

- **DiffuseOverlayA = true blend** (not multiply): ×37 records, every value
  ≤0.5, mean 0.469 — a blend weight, implemented as a true overlay blend in
  the evaluator, not a multiply factor.
- **BaseColorAdd = additive** (×28): added to the base colour composite.
- **Multiply ×209 / Overlay ×198**: legacy loader block (~line 2179 in the
  staged-era loader) re-applies the same multiply on the evaluator-tinted
  colour — kept numerically equal, guarded so it never double-applies
  (`ue_albedo_composite` meta gate; see loader_hook note below).
- EmissiveTintA+B pair (×16 each) composes the two-tone emissive tint.

## Generated materials.json census (verbatim counts)

- Entries 1629; keys: path/texs/tint/parent/params/vectors/switches all
  1629, render 1531, phys_material 506. No `graph` key.
- `albedo_source`: authored 779, stream-ranked 289, none 252,
  fallback-ranked 241, fallback-stem-direct 27, stream-single 26,
  instance-diffuse 10, companion-diffuse 5.
- Top params: RefractionDepthBias 1237, Roughness Low 744, Roughness High
  744, Roughness Contrast 736, FlatRoughness 736, EmissiveStrength 670,
  FlatMetallic 623, FlatAO 585, EmissiveHueAdjust 540.
- Top vectors: EmissiveTint 639, Vertex Dirt Color 497, Grunge Color 449,
  Overlay Color A 400, Overlay Color B 400, FlatDiffuse 398,
  Color - Animated Light 325, Color - Light 325, Multiply 209, Overlay 198,
  Color 183, BaseColor 75, DiffuseOverlayA 37, DiffuseMultiplyA 35,
  BaseColorAdd 28.
- Parents distinct 378; top: M_EnvBasic layer 294, M_BasicChar_Tintable 47,
  M_EnvBasic 35.

## Extracted dump census

- Material files scanned 3770 of 12,545 JSON files. Types:
  MaterialInstanceDynamic 1353, MaterialInstanceConstant 1252, Material
  392, MaterialFunctionMaterialLayerInstance 249,
  LandscapeMaterialInstanceConstant 242, MaterialFunction 115.
- Top RuntimeEntry params: UV Tiling 1078, RotateUv 995, U/V Tiling 994,
  Enable Intensity Variation ? 895, Grunge Mask 744, Roughness Low 655,
  Roughness High 655, EmissiveTint 646, Multiply 633, Overlay 631.
- Top material functions: LinearGradient 8615, CheapContrast 8596,
  RemapValueRange 4001, CustomRotator 2318, HueShift 1891, FlattenNormal
  1694, WorldAlignedTexture 1580, Blend_Overlay 1292, MF_BlendOverlay 814,
  MF_DiffuseAdjust 642, MF_AdjustRoughness 653, MF_AdjustMetallic 636 —
  543 distinct FunctionInfo paths.

## Loader integration

`MaterialGraphEvaluator.apply_to_standard(mat, info)` is called in
`get_material_for_ue` immediately after `mat.roughness = 0.78` and before
`_apply_ue_pbr_params`; `_apply_ue_pbr_params` still owns
roughness/metallic/specular scalars, the evaluator owns the albedo
composite + `ue_*` range/fresnel metas. The test
(`game/tests/test_ue_material_graph.gd`) pins the fairy splice class
(MI_PocketFairy_Bubble_InHand constants, MI_PickpocketFairy_Jar Multiply +
roughness range), unknown-class counting, Overlay blend math, and that the
loader routes graph materials through the evaluator (`ue_albedo_composite`
meta) while parameter-only materials stay untouched.

## REGEN-AT-MERGE close-out

Regenerate via `make normalize` at merged HEAD only (workers never
regenerate against the shared checkout). Closer for full node topology:
UE cooked-dump node-graph extraction (none exists in the current dump
format — 0 expression tokens above), so parameter composition is the
proven ceiling until a node-topology producer lands.
