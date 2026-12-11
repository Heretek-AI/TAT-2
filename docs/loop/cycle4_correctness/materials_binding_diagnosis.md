# Materials binding diagnosis — non-authored albedo flood + LANDSCAPE_MASK absent

**Lane:** 01_parsers (materials), cycle-4 correctness. **HEAD:** `08415d5b`.
**Method:** offline only — existing logs on disk + producer/DB/extracted-dump
inspection. No Godot run, no `make normalize`, no commit. Every claim below is
`file:line`-anchored on this checkout.

## 0. Where the warning comes from (consumer, exact)

`game/src/core/level_loader.gd`:

| Site | Evidence |
|---|---|
| `_note_non_authored_albedo` def + warning text | `level_loader.gd:2632-2644` |
| Glass early-bind gate (translucent glass/window) | `level_loader.gd:1992-1995` |
| Main bind gate (`albedo_source != "authored"`) | `level_loader.gd:2031-2040` |
| Binding order in `get_material_for_ue` | DB lookup `:1956` → unlit-black early-out `:1967-1974` → beam `:1986-1989` → glass `:1990-2001` → storefront decal `:2006-2024` → standard bind of `texs.albedo` `:2030,2053-2054`; the gate only *counts/warns*, it never discards the texture (`:2033-2035`) |
| Tier-3 flat fallback (no texture, no tint, no emissive) | `:2221-2228` (`_note_fallback_material`, def `:2647-2659`) |
| Flat-colour (tint, no map) accounting / white warning | `:2236-2244` |
| Cache: a material binds once per loader; repeat warnings are per *placement/call*, not per distinct material | `_std_mat_cache` `:1961-1963` |

So the flood is a **producer labelling** problem, not a consumer bind bug:
the loader faithfully binds `texs.albedo` and warns whenever
`materials.json` says the bind was not `authored`.

### Log census (on-disk, final-parallel suite)

| Log | non-authored lines | distinct materials |
|---|---|---|
| `docs/reports/logs/final-parallel/e2e.log` | 3,720 | 312 |
| `docs/reports/logs/final-parallel/run_tests.log` | 876 | 314 |
| all `final-parallel/*.log` summed | **8,550** (≈ the user's 8,494 census) | — |

By `albedo_source` (e2e / run_tests lines; distinct in e2e):

| Source | e2e lines | distinct | run_tests lines |
|---|---|---|---|
| `stream-ranked` | 2,814 | 234 | 676 |
| `none` | 344 | 27 | 80 |
| `stream-single` | 204 | 18 | 39 |
| `fallback-ranked` | 210 | 18 | 47 |
| `instance-diffuse` | 99 | 9 | 24 |
| `fallback-stem-direct` | 46 | 5 | 9 |
| `companion-diffuse` | 3 | 1 | 1 |

DB census (`game/data/generated/materials.json`, 1,629 entries, counted offline):
`authored 779, stream-ranked 289, none 252, fallback-ranked 241,
fallback-stem-direct 27, stream-single 26, instance-diffuse 10,
companion-diffuse 5`. Producer caps pin exactly these maxima
(`tools/parse_materials.py:2017-2026` pre-fix numbering).

## 1. Per-class verdicts for the top fallback classes

### 1a. `stream-ranked` (289 DB / 234 distinct in logs) — PRODUCER-GAP ✎ FIXED

**Why authored fails:** these are MaterialLayer instances (`ML/MI_*`,
parent `M_EnvBasic*`). Their Diffuse is **not** in
`TextureParameterValues` (e.g. `MI_Newspaper` TPV = only `Custom Noise`;
`MI_SidewalkStones` TPV = ∅). It lives in the layer instance
(`MLl_Newspaper` TPV `Diffuse → T_Newspaper_D`) and equivalently in the
instance's own `CachedExpressionData`: `RuntimeEntries[3]` names
`[Normal, Diffuse, ORM, Emissive, …]` and `TextureValues[1]` is
`T_Newspaper_D` (verified in
`extracted/json/Art/Environment/Props/Debris/DebrisNanite/ML/MI_Newspaper.json`
and `…/BeautifulCorner/Materials/ML/MI_SidewalkStones.json`).

The producer already parses that cache (`_extract_cached_defaults`,
`parse_materials.py:742-841`) but only applies `cached_textures` to
base `Material` exports (`:1453-1454`); for instances the cache is used
only by the narrow `instance-diffuse` recovery (`:1587-1627`), which
requires a painterly parent **and** a matching bound normal — and even
then the name-keyed dict keeps the **last** layer's `Diffuse`
(`:831-840`), which is wrong for multi-layer instances (234 of 289
stream-ranked *do* have a layer-0 Diffuse; the dict view matches the DB
bind in only 179, missing the rest).

Offline measurement (layer-0 `Diffuse/Index 0` → `ue_to_res_png`, same
guards the fix uses): of the 289 stream-ranked, the layer-0 Diffuse
**equals the DB-bound texture for 207**, and **rebinds correctly for 10**
more (family matches the bound normal — e.g. `MI_PlasterOldA*`: stream
picked generic `T_Plaster_D04`, layer authors `T_PlasterOldA_D` beside
`T_PlasterOldA_N`). So the textures were mostly *right*; the label was
wrong. This is hypothesis (a) with a twist: not "parent has albedo,
child emits none" (214/289 parents are the painterly-authored
`M_EnvBasic*` masters) — the *instance's own layer* authors it.

### 1b. `stream-single` (26 DB / 18–19 distinct) — PRODUCER-GAP ✎ FIXED (same fix)

A sole streamed diffuse with no family signal (`:1647-1662`). 10 of 26
have a layer-0 Diffuse equal to the bound texture → promoted. The rest
stay counted guesses (see §3 closer).

### 1c. `instance-diffuse` (10 DB / 9 distinct) — PRODUCER-GAP ✎ FIXED (same fix)

Already a recovery bind from the cache (`:1619`); all 10 promote to
`authored` under TEXVAL0 (8 same-texture, 2 via the corrected fixture
path — measured: transitions `instance-diffuse → authored: 10`).
The class label was understating an already-guarded bind.

### 1d. `fallback-ranked` (241 DB / 18–20 distinct in logs) — DATA-ABSENT (spec-only)

No authored signal exists to recover: 0/241 have a layer-0 Diffuse, TPV
names are masks/noise (`Mask`, `InTexture`, `DensityMap`, …), 150/241
have empty `TextureStreamingData`. Examples: `MI_Xray*` (parent
`M_Xray` is `none`, emissive/tint-only), `M_GooPipe`, `MI_WallpaperFloralA`
(TPV `RGB Mask → T_Wallpaper_Floral` exists but is a mask slot, not a
Diffuse slot — promoting it would be a new guess, not a recovery).
Only 18–20 of the 241 ever bind in the captured suites; the rest are
latent. **Closer:** leave as counted guesses; per-material authored
evidence would require new dump fields (layer-instance TPV resolution
for non-ML masters) — out of scope for an offline additive fix. Do NOT
promote by name tokens (that is the deleted Wave-3 substring chain).

### 1e. `fallback-stem-direct` (27 DB / 5 distinct) — DATA-ABSENT (spec-only)

Exact-stem hits with no stream/TPV Diffuse (gems family dominates).
Same closer as 1d; distinct-in-logs is only 5.

### 1f. `companion-diffuse` (5 DB / 1 distinct) — PRODUCER-GAP, partial

Sibling-of-normal binds (`:1109-1134,1621-1627`). TEXVAL0 promotes 1 of
5 (the rest keep their label; 2 are rejected by the albedo-stem guard,
1 has no layer Diffuse). Residual 3 e2e lines. Keep counted.

### 1g. `none` (252 DB / 27 distinct in logs) — DATA-ABSENT by design (consumer note)

No albedo anywhere. In the e2e distinct set: 22 carry an authored tint
(flat PBR: `MI_Default_White` `[1,1,1]`, `BasicShapeMaterial`,
`MI_Neon` HDR tint — the loader's flat-colour path `level_loader.gd:2236-2244`,
43 `material flat white` lines in e2e), 3 are emissive-only
(`MI_PowerLight_On`, `M_DefaultEmissive_*`), 2 are the audit fixtures
(`/Game/Audit/NotMI_LightBeam_SM`). Only 1 tier-3 fallback line exists
in e2e (the audit fixture). `MI_Default_White` verified in extracted
dump: TPV ∅, TSD ∅, no cache — genuinely flat white by design.
**Verdict:** the warning for tinted `none` materials is honest labelling
of a legitimate flat bind; reducing it is a *consumer* labelling call
(e.g. exempt tinted flat PBR from the albedo gate), explicitly **not**
done here (would hide the `MI_Default_White` debug-geometry case the
flat-white warning exists to name). Flagged for the loader owner.

## 2. LANDSCAPE_MASK `mode=discard mask=absent` — DATA-ABSENT in source, honest log (consumer polish spec-only)

Consumer logic: `_landscape_weighted_material` sets `vis_idx` only when
a layer name contains `visibility` (`level_loader.gd:10826-10834`),
then prints `mask=present|absent` (`:10882-10886`) and returns the
material either way (`:10851-10894`); `discard` with no mask samples
nothing (shader `sample_mask=1, discard_holes=1` but no visibility
channel bound). The collision hole-grid mirrors this
(`landscape_visibility_layer` `:10943-10950`).

Producer: `tools/parse_tables.py:3760-3776` emits every
`WeightmapLayerAllocations` entry verbatim (`layer/tex/channel`);
weightmaps at `:3745-3758`. No path mismatch — paths resolve and
weightmaps load (the weighted material builds; only the visibility
*layer* is absent).

Source truth (generated levels, counted offline): 210 landscape
components total, **189 have no visibility layer** — BeautifulCorner
Startscreen 64/64 absent, OldManor 117/128 absent, Guildhall 8/18
absent (21 present, all named `LandscapeVisibilityLayerInfo`).
Extracted BeautifulCorner dump contains **zero** `Visibility_LayerInfo`
references (allocations are `GroundA`/`CobbleA`/`Puddle` only) — the
startscreen terrain genuinely authors no visibility mask: there is no
hole to discard. Log census matches: e2e 751 absent / 136 present
(320 of the absent are BeautifulCorner, repeated per suite load).

**Verdict:** DATA-ABSENT (correct behaviour, noisy log). **Closer
(spec-only, loader owner):** downgrade the per-component `print` to
once-per-source summary when `mask=absent`, or gate behind
`TAT2_LANDSCAPE_MASK_STATS` (the env already exists at `:10887`).
No producer change; do not fabricate a mask.

## 3. The fix landed (TEXVAL0) — producer only, test-first

**Change** (`tools/parse_materials.py`, in the albedo-bind block after
`pick` selection): for non-`Material` exports, read the layer-0 cached
Diffuse directly — `RuntimeEntries[3]` entry with `Name == "Diffuse"`
and `Index == 0` → `TextureValues` at the same position →
`ue_to_res_png`. Promote to `authored` only if it is an albedo stem,
not painterly, and (equal to the pick with no conflicting normal
family) or (family-matches the bound normal/ORM, rebinding the
texture). Everything else keeps its counted guess label. Caps unchanged
(ceilings, not targets — regression note added at the cap site).

This is additive/labelling-safe: 218 of 229 promotions keep the exact
bound texture; 11 rebind to the layer's own Diffuse (8× `MI_PlasterOldA*`
`T_Plaster_D04 → T_PlasterOldA_D`, `MI_PlasterSmoothA_Grey →
T_CeilingPlaster_DA`, `MI_StoreFrontTrimB_Painted_Inst` and `MI_TarpA`
same-stem/different-folder). No cap change, no new guess pool.

**Test** (`tools/test_parse_materials.py`, +3 checks, 19 → 22 PASS):
synthetic ML parent + three children — same-texture promote, family
rebind promote, family-mismatch stays counted. Fixture copied from the
existing synthetic pattern; the earlier reference-ranked fixture is
unlinked before the TEXVAL0 run so it cannot poison later gens.

```
FAIL: texval0 same-texture promotes to authored (stream-ranked res://assets/ue/Raw/Test/T_TexvalChild_D.png)   [pre-fix]
PASS: texval0 same-texture promotes to authored
PASS: texval0 family-matched rebind promotes to authored
PASS: texval0 family-mismatch stays a counted guess
PASS total: 22
```

Run: `python3 tools/test_parse_materials.py` → exit 0. (`pytest` collects
no tests from this script-style suite — exit 5, pre-existing; the file's
own header documents script execution.) Neighbour suite
`tools/test_parse_materials_coverage.py` still passes.

**Offline regen measurement** (producer `_run` into `/tmp/opencode/matfix_gen`,
13.6 s, real `materials.json` untouched):

```
NEW: authored 1006, stream-ranked 82, stream-single 16, fallback-ranked 241,
     fallback-stem-direct 27, none 252, companion-diffuse 5 (instance-diffuse 0)
transitions: stream-ranked->authored 207, instance-diffuse->authored 10, stream-single->authored 10
albedo texture changed: 11
```

**Expected warning reduction** (replaying captured logs against the new DB):
e2e 3,720 → 1,297 (**−65.1%**); run_tests 876 → 291 (**−66.8%**). Residual
is dominated by genuinely-unbound classes (`none` tinted-flat, remaining
`stream-ranked` 588 e2e lines, `fallback-ranked` 210).

**BLOCKER / regen note:** the healed labels exist only after
`make normalize` regenerates `materials.json` at merged HEAD (this lane
must not run it, and `game/data/generated/` is gitignored — never commit
it by hand). The census pin in `test_parse_materials.py` now documents
both the stale 2026-12-09 census and the post-TEXVAL0 census; until regen
lands, the equality check compares stale JSON — the mismatch message
prints both censuses so the failure reads as the regen receipt, not a
regression. Caps stay at census maxima, so regen cannot fail the gate.

## 4. Spec-only items (no code change this lane)

1. **Consumer:** tinted-flat `none` exemption or summary-level
   aggregation for `none` warnings (loader owner; §1g). Landscape:
   absent-mask print → per-source summary (§2).
2. **Producer (next):** `fallback-ranked`/`fallback-stem-direct` need
   authored evidence that does not exist in current dumps (layer-instance
   TPV for non-ML masters; mask-slot semantics). Do not widen guesses.
3. **Remaining `stream-ranked` (82 DB):** no layer-0 Diffuse (71) or
   family guard rejects (11). Closer: resolve `MaterialLayers[].Layers`
   instances' TPV Diffuse (`MLl_*` dumps, verified present for the two
   samples) as a second authored source — larger change, needs its own
   test-first lane; expected additional −588 e2e lines if all resolve.
