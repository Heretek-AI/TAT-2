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

## Copy executed (2026-12-12, coordinator)

Copied 12 JSONs + 6 PNGs from Soruce into `extracted/` (md5-verified,
`cp -n` no-overwrite). `extracted/` is gitignored — files are local-extract
only; census.json (12560/12453/107) not regenerated here.
Verified contents on disk:
- `BP_PhysicalCloth.json` 7 exports (SCS nodes, `TarpMesh` SkeletalMeshComponent).
- `C_Ranking_EscapeOrderBonus.json` keys (0,100)(1,50)(2,25)(3,15),
  `RCIM_Linear`, tangents all 0.0 — resolves T04-06 caveat.
- `BP_CameraModifier_VelocityFOV.json` CDO `VelocityMin=350.0` — matches port hardcode.

Leads alerted for integration: T05 (cloth producer/consumer),
T01 (VelocityFOV producer bind), T04 (ranking curve verify vs producer),
T10 (Exporter roots + census regen), T07/T08 (VFX thick/thin meshes).

## Re-sweep (2026-12-12 21:00, post-copy)

Soruce tree unchanged since 20:57 EST sweep (0 files newer than 20:30;
latest mtime = its own census/extract_report). Post-copy state:

- `json/`: 12,557 in TAT-2 (12,545 + 12 copied); missing 112 = Test 62 +
  Movies 18 + Engine 17 + Editor 12 + UltraDynamicSky textures 3. **Zero
  real-content gaps remain** (Cloth/Camera/Ranking closed by the copy).
- `raw/`: 141 = 141, identical. `assets/`: 6,709 = 6,709 (6 PNGs copied),
  missing 0. Remaining extra-side delta is local cubemap generation only.
- Soruce census: total 12,560, dumped 12,560, missing 0 — the fresh dump
  is *complete*; TAT-2's census.json (12453/107) is stale by exactly the
  dispositioned sets above. Regen via T10-03 roots fix remains the closer.

## New data landed 2026-12-12 21:26–21:35 EST

- `07_reports/status_snapshot.txt` (21:34): sizes/counts; pipeline ALL DONE
  20:57; extracted 21,612 files / 6.0G; pak_raw_files 22,005.
- `06_native_radare2/TAT_launcher_r2.txt` (169K, 3305 lines): launcher PE
  inventory (BootstrapPackagedGame, baddr 0x140000000) — strings/sections, no
  function-level target data beyond analysis banners.
- `06_native_radare2/TAT-Win64-Shipping_r2_inventory.txt` (1.4K, 23 lines):
  analysis banners + jump-table warnings only — truncated/no inventory body.
- `05_native_ghidra/` smoke (DumpAll `nodecompile`): still RUNNING at sweep
  (pid elapsed 9:42, log ends at "Updating language version... Version 4.9");
  `smoke_out/` empty — functions.tsv/strings.txt/imports.txt not yet written.
  Monitor consumes them read-only when they land; process left untouched.

## New data landed 2026-12-12 21:42 EST (Soruce native pipeline)

- `05_native_ghidra/dump_test_launcher/`: COMPLETE — `functions.tsv` (471
  functions), `strings.txt` (2633), `imports.txt` (93), `decompiled.c`
  (20,388 lines / 549.7K) via `DumpAll.java` with decompile.
- `05_native_ghidra/dump_shipping/` + `dump_launcher/`: EMPTY at sweep;
  `[shipping] import+analyze+DumpAll start 21:42:19` per
  `ghidra_fresh_pipeline.log` — analysis in progress (FreshProject
  `TATFresh`), not stalled. DoorProject 12.1.2→12.2 upgrade path was
  terminated by owner decision (see Soruce README); fresh 12.2 analysis
  is the live one.
- `README.md` at Soruce root documents full provenance (SHA-verified
  bit-copy, census 12,560/12,560, REA timeout/OOM notes, Ghidra fix).
- `extracted/` unchanged since 20:57 sweep (counts identical).

## Census regenerated (2026-12-12, coordinator)

`tat-extract census --game <Soruce 00_raw_install> --out extracted`
(exit 0): total=12560 dumped=12465 **missing=95** (was 12453/107).
Non-test missing 45 → **33**, all dispositioned classes:
Editor icons (12 Texture2D), Movies media (18: FileMediaSource/MediaPlayer/
MediaTexture — videos consumed via side-channel), UltraDynamicSky brushes (3).
Classes of the 95: StaticMesh 42, Texture2D 20, Blueprint 15,
FileMediaSource 14, MediaPlayer 2, MediaTexture 2 (62 test-flagged).
`extracted/census.json` is gitignored (local extract); backup of the prior
census at `/tmp/opencode/census_before.json`.

## Recommended actions (remaining)

1. Copy the 9 real-content JSONs (Cloth×7, Camera×1, Ranking×1) +
   `Graphics/Performance/BP_PerfTest_Camera` + `VFX/Meshes/SM_{thick,thin}` +
   6 PNGs into `extracted/` (gitignored private extract — verify before use).
2. Re-run census: missing 107 → expect ~95 (real-content closure on
   `BP_PhysicalCloth` + `C_Ranking_EscapeOrderBonus` + VelocityFOV dump source).
3. Fix Exporter `Tables()` roots (`Makefile:85-108`) so future dumps stop
   regenerating this gap (T10-03 closer).
4. Do NOT copy Test/Editor/Engine/Movies stubs wholesale.
