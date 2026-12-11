# Loader material audit — non-authored albedo flood + LANDSCAPE_MASK absent

Depth-1 lead 04_world_lighting · read-only audit at HEAD `08415d5be2cd026fb71a4283727881a4447922e6`.
No code was changed by this audit. Depth-0 lands fixes in consolidation.
Note: a concurrent lane's BC-72 edit (+5 lines at `level_loader.gd:5098` spawn records) is present in the working tree and was **not** touched; all citations below are working-tree line numbers. (No Godot runs, no commits.)
Dirty dump2 files (`build/qa/p0b_route.gd`, staged `game/addons/gdUnit4/**`) were preserved untouched.

## 0. Quantification (grep-counted, reproducible)

| Log | non-authored lines | distinct materials | per-source (distinct) |
|---|---|---|---|
| Godot user log `godot2026-12-11T02.20.21.log` (`make run` main-menu load, observed this session; file later rotated away by Godot) | 158 | 157 | stream-ranked 113, none 19, stream-single 11, fallback-ranked 6, fallback-stem-direct 4, instance-diffuse 3, companion-diffuse 1 |
| `docs/reports/logs/final-parallel/e2e.log` (tracked on disk) | 3,720 | 312 | stream-ranked 234, none 27, stream-single 18, fallback-ranked 18, fallback-stem-direct 5, instance-diffuse 9, companion-diffuse 1 |
| Producer census `game/data/generated/materials.json` (1,629 entries) | — | 850 non-authored / 779 authored | authored 779, stream-ranked 289, none 252, fallback-ranked 241, fallback-stem-direct 27, stream-single 26, instance-diffuse 10, companion-diffuse 5 |

Menu-load flood is therefore **mostly distinct materials** (157 distinct of 158 lines), not repeat spam. The e2e flood is the reverse: 3,720 lines / 312 distinct ≈ 12 warns per material across repeated map loads (cache is per-loader-instance, re-warned per load).

## 1. `get_material_for_ue` resolution chain (`game/src/core/level_loader.gd:1954-2262`)

Order of resolution, with warn/silent marking:

1. **DB lookup** (`:1956`): exact path in `_materials_db`, else case-insensitive `_materials_db_lower`. Miss → `info={}`.
2. **Std-mat cache hit** (`:1962-1963`): silent return. This is the only dedupe — per loader instance, per exact case-sensitive path string (+`|wet` variant at `:1961`). Different casing of the same path rebuilds and re-warns.
3. **Black-unlit early return** (`:1967-1974`): `*blackunlitmaterial` or unlit+no-texs → unshaded black. **SILENT** regardless of `albedo_source` (never reaches the gate). Acceptable: no albedo is bound.
4. **Beam MI early return** (`:1986-1989`): exact `MI_LightBeam_SM` only. **SILENT**, no albedo path involved.
5. **Glass/window translucent branch** (`:1990-2001`): gate at `:1993-1995` — `_note_non_authored_albedo` if source ≠ authored. Warned.
6. **Storefront-decal early return** (`:2006-2024`): **SILENT** — binds `texs.albedo` directly with no provenance check. This is the one albedo-binding path that bypasses the C2-01-002 gate entirely.
7. **Main StandardMaterial3D bind** (`:2025-2262`): gate at `:2038-2040` — warns for any source ≠ `authored`, **including `none`/DB-miss**, before the mapbuilding hard rule (`:2043-2045`) suppresses UI-map binds. Texture then binds identically either way (`:2031-2035` comment admits warn-only by design).
8. **No-albedo fallthroughs** (all after the gate, so double-counted with it):
   - authored emissive → near-black base (`:2218-2220`), deliberately uncounted as fallback;
   - otherwise tier-3 flat grey + `_note_fallback_material` (`:2221-2228`) — the old substring-guess chain was deleted (Wave-3 W1, `:2206-2212`), so no texture guess can occur here any more;
   - tint-but-no-map → `flat_colour_material_count` (`:2236-2244`), near-white named at `:2241-2244`.

**Silent-guess summary:** inside `get_material_for_ue`, the only silent albedo bind is the storefront-decal branch (`:2006-2024`). The black-unlit/beam branches bind no albedo. Every other path warns exactly once per distinct (path, wet-variant) build.

**Callers** (all funnel through the warned main/glass gate): `_bind_glb_materials` (`:2713`, stack in every menu-log line), `_get_overridden_mesh` (`:2952`, called `:6673/:7004/:10345`), `_bind_scene_overrides` (`:2824`, via `bind_prop_scene_materials` `:2819`), plus `vfx_manager.gd:1629-1631` and `foyer_dressing.gd:123,160,255`.

**Silent consumers outside `get_material_for_ue`:**
- `game/src/core/vfx/sprite_tokens.gd:125-154` `_decide()` reads `texs` directly from its own materials table and binds the first `SpriteMasks.acceptable()` candidate (`:141`) with **zero `albedo_source` reads in the file** (grep: no hits). Sprite/Niagara binds are indistinguishable from authored. (Pre-existing finding `docs/loop/cycle_3/audit/adversarial_01_02.md:20` still live at HEAD.)
- `_bind_glb_materials` brass substitute (`:2721-2724`): only fires if `get_material_for_ue` returns null, but that function never returns null on the main path — effectively dead; the substitute itself goes through the warned gate.
- `_slot_name_fallback` (`:2730-2751`): counted (`slot_name_fallback_count`, exported `:8598`) and its result still passes the albedo gate — not silent.

**Counter consumption — the core defect.** `non_authored_albedo_count`/`_materials` (`:169-170`) are incremented at `:2633` and the list capped/deduped at `:2634-2635`, but `_finalize` (`:8586-8599`) exports `fallback_material_count`, `invented_white_*`, `flat_colour_*`, `slot_name_fallback_*` and **neither `non_authored_albedo_*` nor `material_db_failure_*`**. Grep across `game/tests`, `build/qa`, `tools/`, `tools/gate_ratchet.json` returns zero readers. The number exists only inside the warning text (`:2641-2642`). No ratchet gate, no probe, no summary line can see it. (Also `docs/loop/cycle_3/audit/adversarial_01_02.md:20,75` — still unfixed at HEAD.)

## 2. Per-source verdicts: WRONG vs merely UNPROVEN

Producer chain is `tools/parse_materials.py`: authored TPV/G3 diffuse (`:1705-1706`) > instance-cache recovery (`:1600-1627`) > own-`TextureStreamingData` ranked/single (`:1637-1662,1697-1698`) > global stem fallback (`:1681,1699-1700` → `_stem_fallback_albedo` `:1137-1193`) > reference-ranked (`:1682,1701-1702`, census 0) > none. Parent inheritance re-tags at `:1837-1901`.

| Source | DB count | Verdict |
|---|---|---|
| `stream-ranked` | 289 | **UNPROVEN-strong.** Pick comes from the material's *own* `TextureStreamingData`, ranked by family/path/tokens (`parse_materials.py:1637-1646`). Risky tail only: 215/275 same-family as bound normal; 175/315 share a word-token with the material name — the remaining ~60 ranked picks have no family corroboration. |
| `stream-single` | 26 | **UNPROVEN-strong, correct by construction in sample.** Sole albedo-stem texture in own TSD (`:1648-1662`). |
| `instance-diffuse` | 10 | **UNPROVEN-strong.** Requires cached Diffuse param + same texture family as bound normal + non-painterly (`:1600-1620`); 9/10 same-family as normal in shipped DB. |
| `companion-diffuse` | 5 | **UNPROVEN-strong.** `_D` companion of the bound normal/ORM family (`:1621-1627,1853-1857`) — same-family by construction. |
| `fallback-stem-direct` | 27 | **LIKELY WRONG (sampled).** Global stem-pool hit (`_stem_fallback_albedo:1167-1172`); 0/5 same-family as normal. |
| `fallback-ranked` | 241 (= producer cap, `parse_materials.py:1966-1968`) | **UNPROVEN, high wrong-risk — the real guess class.** Global ranked pool (`:1175-1185`); only 11/241 share a token with the material name; 0/57 same-family as normal; 184/241 have no normal to cross-check against. |
| `none` | 252 | **No texture bound — not wrong.** 94 with tint → flat-colour path (`level_loader.gd:2236-2244`, counted); 158 without → tier-3 flat (`:2221-2228`) unless authored emissive (`:2218-2220`). |

### Sample cross-checks (extracted dump + texture on disk)

- **`MI_Newspaper`** (`stream-ranked`): dump `extracted/json/Art/Environment/Props/Debris/DebrisNanite/ML/MI_Newspaper.json` — `Properties.TextureStreamingData` = exactly `[T_Newspaper_D, T_Newspaper_N, T_Newspaper_ORM]`; own TPVs carry only `Custom Noise→T_PaintStrokesB` (diffuse lives in parent `M_EnvBasic` layer params, hence no TPV authored bind). DB binds `T_Newspaper_D.png` with matching `_N/_ORM` trio; file present (1,971,313 B). **Correct pick, unproven label.**
- **`MI_SidewalkStones`** (`stream-ranked`): dump TSD = `[T_RainDropsPacked, T_RippleNormal_FlipBook, T_SidewalkStones_D/_N/_ORM]`; TPVs empty; layer instance `MLl_SidewalkStones`. DB binds `T_SidewalkStones_D.png` (1,040,094 B on disk) + matching `_N/_ORM`. Ranker correctly skipped rain/noise candidates. **Correct pick, unproven label.** (Menu street reads road-bricks via the landscape override at `level_loader.gd:10840-10841`, a separate path.)
- **`MI_Default_White`** (`none`, flat-white): dump `extracted/json/MaterialLibrary/Debug/MI_Default_White.json` parent `M_Default`, TPV `BaseColor=[1,1,1,1]`; `M_Default.json` has no textures. DB record: tint `[1,1,1,1]`, `texs={}`. Flat white **is** the authored truth for this debug primitive; the loader's near-white warning (`level_loader.gd:2241-2244`) is informational and the bind is already pinned by `game/tests/t08_material_checks.gd:210-218`. **Correct, not a defect.**
- **`M_sf2_birch_bark`** (`stream-single`, menu log #7): dump TSD = exactly `[T_sf2_birch_bark_base_color2]`; DB binds it (1,560,520 B on disk). Independently pinned as authored truth by `game/tests/t08_material_checks.gd:222-226` ("its own authored …"). **Correct.**
- **`MI_Diamond`** (`fallback-stem-direct`): dumps show `M_Gem` TSD empty, `MI_GreenGem`/`MI_Diamond` TSD = noise/painterly only (`Crystal_normal`, `T_PaintStrokesD`) — no gem diffuse streams anywhere. DB binds third-party `T_Gems_01_BC.png` by stem token over a procedural crystal shader. **Likely wrong art.**
- **`MI_SafeBlackFaction_Base`** (`companion-diffuse`): dump TSD = `[…_D, …_N, …_ORM]`; DB binds the `_D` with full trio. **Correct pick, conservative label.**
- **`MI_RoofBitumenA_Z`** (`instance-diffuse`): own TSD empty; DB binds `T_RoofBitumenA_DA/_N/_ORM` same-family trio. **Unproven-strong.**

Bottom line: **~125 of the 157 distinct menu warnings are stream/instance/companion picks whose bound texture is corroborated by the material's own stream list or family trio — unproven, not wrong.** The genuinely guessed classes (`fallback-ranked` 241 + `fallback-stem-direct` 27 in DB) contribute only 10 distinct materials to the menu load but 23 distinct in e2e. No consumer-side change can prove a stream pick; only the counter export (F1) makes the population governable.

## 3. LANDSCAPE_MASK `tex=-1 mask=absent` on BeautifulCorner_Startscreen_P

**Verdict: DATA-ABSENT closer — the authored mask genuinely does not exist for this map. Producer, consumer, and shader all behave correctly; the log line is merely alarming.**

- Producer (`tools/parse_tables.py:3745-3776`) emits only `WeightmapLayerAllocations` channels. Generated `game/data/generated/levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json`: 64 components, layers = `GroundA`×64 + `CobbleA`×3 + `Puddle`×2, **zero visibility allocations**.
- Dump census (`extracted/json/Maps/Menus/MainMenu/BeautifulCorner_Startscreen_P.json`): 64 allocation blocks containing only `GroundA_LayerInfo`×64, `CobbleA_LayerInfo`×3, `Puddle_LayerInfo`×2. `__LANDSCAPE_VISIBILITY__` appears **once**, in the actor-level `TargetLayers` declaration (`LandscapeVisibilityLayerInfo`), but no component ever allocates it a weightmap channel → weight is identically 0 → no holes. Contrast Guildhall dump: `LandscapeVisibilityLayerInfo` allocated in 10/18 components; OldManor 11/128.
- Consumer (`game/src/core/level_loader.gd:10826-10834`): only a `*visibility*` layer sets `vis_idx/vis_ch` (init `-1` at `:10797-10798`); printed verbatim at `:10882-10884` → `mask=absent tex=-1 ch=-1`. `mode=discard sample=1 discard=1` is the shipped default params (`:10686-10692`) and is a no-op without a mask.
- Shader (`game/src/core/tat_landscape.gdshader:94-97,127-129`): `vis` stays 0.0 when `visibility_tex_idx < 0`; discard requires `vis > 0.5`. Fail-safe by design.
- Counts (e2e.log): Startscreen 320/320 lines absent (64 comps × 5 loads); Guildhall 103 present / 80 absent; OldManor 33 present / 351 absent. Startscreen is the **only** map with zero present — consistent with a menu diorama that was never hole-cut.

No path-construction mismatch: weightmap paths resolve (`…/BeautifulCorner_Startscreen_P/Weightmap_18.png` etc. exist via `parse_tables.py:3753-3754` construction and load, else `_landscape_weighted_material` would return null at `level_loader.gd:10767-10768` and never print).

## 4. Consumer-side fix spec (for Depth-0 consolidation)

**F1 — Export the counters (the actual defect).** In `_finalize`, immediately after the existing exports at `level_loader.gd:8586-8599`, add:
```gdscript
result["non_authored_albedo_count"] = non_authored_albedo_count
result["non_authored_albedo_materials"] = non_authored_albedo_materials.duplicate()
result["material_db_failure_count"] = material_db_failure_count
result["material_db_failures"] = material_db_failures.duplicate()
```
Plus one summary `print("MATERIAL_ALBEDO non_authored=%d distinct=%d db_failures=%d …")` beside the `MATERIAL_EMISSIVE` line (`:8590-8592`). Test: extend `game/tests/t08_material_checks.gd` (pattern at `:210-218`) — after `get_material_for_ue(MI_Newspaper)` assert `non_authored_albedo_count >= 1` and MI_Newspaper ∈ list; after `get_material_for_ue` on an authored sample assert count unchanged. Gate: add `non_authored_albedo` entry to `tools/gate_ratchet.json` pinned at the measured menu distinct count (157, headroom for data regrowth) once a probe exposes it; census half already pinned producer-side at `tools/test_parse_materials.py:68-91`.

**F2 — Collapse repeat warnings (e2e flood only; menu flood is distinct materials).** In `_note_non_authored_albedo` (`level_loader.gd:2632-2644`), move the `push_warning` inside the dedupe branch (`:2634`) so each distinct path warns once per loader, and rely on F1's summary line per load. Expected: e2e 3,720 → ~312 lines; menu load unchanged (157 distinct). Test: call `get_material_for_ue` twice on a stream-ranked MI in `t08_material_checks.gd`, assert count increments once (second call is cache-hit at `:1962` today, so pin the *list* size and count together).

**F3 — Gate the silent storefront-decal bind.** At `level_loader.gd:2006-2024`, apply the same `:1993-1995` provenance check before returning `dmat`. One-line fix; test with `MI_StoreFront_Decal` in `t08_material_checks.gd` asserting the counter moves iff its DB `albedo_source != authored`.

**F4 — Warn in `sprite_tokens._decide`.** `game/src/core/vfx/sprite_tokens.gd:125-154`: read `rec.get("albedo_source","none")`, attach to the returned decision dict, and count+warn once per distinct material (mirror `_note_non_authored_albedo` pattern). Test: extend the sprite-tokens probe with a non-authored-source fixture record asserting the decision carries the source and the counter increments; authored fixture stays silent.

**F5 — Authored-but-unloaded downgrade is currently silent.** The gate at `:2038-2040` proves provenance, not load success: if `_load_tex` (`:2030`, `:1029-1050+`) returns null for an authored path (missing import), the material silently degrades to tint/flat at `:2221-2244` with no failure recorded. Add, after the mapbuilding suppression (`:2043-2045`): if `alb == null and str(texs.get("albedo","")) != "" and albedo_source == "authored"` → `_note_material_db_failure(ue_mat_path, "authored albedo failed to load")`. Test: fixture path with bogus authored albedo in `t08_material_checks.gd` asserting `material_db_failure_count` increments (requires F1 export to observe).

**F6 — LANDSCAPE_MASK log noise (optional, cosmetic).** `level_loader.gd:10894` prints unconditionally per component (320 absent lines per e2e run for Startscreen). Gate the absent case behind `TAT2_LANDSCAPE_MASK_STATS=1` (already the convention at `:10887`) or print one aggregated line per source map. No behaviour change. **Closer for the mask itself: DATA-ABSENT — no producer or consumer fix; `probe_landscape_mask` gate (7 checks, `tools/gate_ratchet.json`) already covers the present/absent/shader contract.**

Producer-side items explicitly **out of consumer scope** (note for Depth-0 routing): `fallback-ranked`/`fallback-stem-direct` wrongness (§2) can only be fixed in `tools/parse_materials.py` (`_stem_fallback_albedo:1137-1193`, caps `:1966-1968`) or closed DATA-ABSENT per material; the consumer already warns on every such bind.
