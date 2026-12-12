# CYCLE 5 — Soruce fresh-dump monitor vs `extracted/` (2026-12-12)

Source: `<soruce>/extracted/` (fresh dump).
Target: `<repo>/extracted/`. Read-only comparison;
nothing copied yet.

## Census

| Tree | Soruce | TAT-2 | Delta |
|---|---|---|---|
| `json/` files | 12,669 | 12,545 | **124 missing** (0 extra) |
| `raw/` files | 141 | 141 | identical counts; byte totals identical (293,988,924) |
| `assets/` (excl. `.import`) | 6,688 | 6,703 | 6 missing, 21 extra (cubemap HDR/JSON — local generation) |
| `assets/*.png` | 2,556 | 2,550 | 6 missing (see below) |

## The 124 missing JSONs — by category

- **Test/** 62 — graybox/level-kit test assets. No port consumer class.
- **Movies/** 18 — media-player stubs (Intro + FTUE tutorial videos). Port consumes
  videos side-channel (`.ogv`); stub metadata only.
- **Engine/** 17 — engine sky/template assets (EngineSky curves/textures, sphere,
  template floor). Engine content, not game content.
- **Editor/** 12 — editor class icons. Tooling-only.
- **ClothSimulation/** 7 — **REAL CONTENT**: `BP_PhysicalCloth.json` (6.7K),
  `SKM_TarpA/B/C.json` (~1MB skeletal-mesh dumps), `SK_TarpA/B/C.json`.
  This is the long-standing real gap #1 (Cycle-4: `BP_PhysicalCloth` never
  JSON-dumped; root cause Exporter `Tables()` roots skip `ClothSimulation/`).
  Fresh dump proves the packages dump cleanly with the fuller root set.
- **Camera/** 1 — **REAL**: `BP_CameraModifier_VelocityFOV.json` — CDO
  `FOVBoostSettings.VelocityMin = 350.0`. Port hardcode at
  `thief_character.gd:3154-3164` matches this value (faithful transcription of a
  missing107 CONSUMED-VIA-OTHER-PATH row). Now has a dump source.
- **Matchmaking/** 1 — **REAL**: `C_Ranking_EscapeOrderBonus.json` — CurveFloat
  keys (0,100)(1,50)(2,25)(3,15), `RCIM_Linear`, all tangents 0.000 (resolves the
  "tangents unknown" caveat in T04-06; T04 producer already synthesizes this curve).
- **Graphics/** 1 — `BP_PerfTest_Camera` perf-test camera BP.
- **VFX/** 2 — `SM_thick`/`SM_thin` meshes (19K/24K dumps).
- **TAT/Plugins/UltraDynamicSky** 3 — weather brush textures.

## 71 size-differing shared JSONs — all animation compression variants

Every differing file is under `Art/Animation/**`. Root cause identified on
`AN_Crawl_Turn90_L`: Soruce dump **lacks `CompressedCurveData`**, TAT-2 dump has
it (and is 10–50× larger). TAT-2 side: 91 anim JSONs carry `CompressedCurveData`,
1,118 do not. So the fresh dump used a *different compression profile* for a
subset (curve data stripped) — **not** missing content; TAT-2's dumps are the
richer ones for these 71. No action; do not overwrite TAT-2 anims from Soruce.

## 6 missing PNGs (`assets/`)

`T_CivMale_Base_{ArmsLegs,Head,Torso}_T.png`, `T_CivMale_Base_Head_T.png`,
`T_ThiefNisha_{Body,Head}_T.png` — character base/albedo textures present in
Soruce, absent in TAT-2 `assets/`. Copy candidates (content, not stubs).

## Recommended actions (not yet executed)

1. Copy the 9 real-content JSONs (Cloth×7, Camera×1, Ranking×1) +
   `Graphics/Performance/BP_PerfTest_Camera` + `VFX/Meshes/SM_{thick,thin}` +
   6 PNGs into `extracted/` (gitignored private extract — verify before use).
2. Re-run census: missing 107 → expect ~95 (real-content closure on
   `BP_PhysicalCloth` + `C_Ranking_EscapeOrderBonus` + VelocityFOV dump source).
3. Fix Exporter `Tables()` roots (`Makefile:85-108`) so future dumps stop
   regenerating this gap (T10-03 closer).
4. Do NOT copy Test/Editor/Engine/Movies stubs wholesale.
