# C9 — World Streaming / Load / Perf Budgets (Cycle 4, audit 3)

HEAD `4acab3c22161d2bd4781433b538641b4edb4e4a5` (verified at start;
session later advanced to `7497e52f` — that commit touches only
`docs/loop/dump2/*` + `tools/re/offline_dump/dump2/*`, zero overlap with
any file cited here, so all cites stand). READ-ONLY:
no Godot runs; counts are python/grep on the current tree plus lines in
pre-existing gate logs (`docs/reports/logs/final/` 2026-12-09 serial,
`final-parallel/` 2026-12-11). Log-derived runtime numbers are
**as-logged, NOT VERIFIED on HEAD**. Dirty tree preserved.
Extends `audit2_perf.md` B5-01/02/03/05 — not repeated where verified,
cited instead.

Verdict: authored level coverage is **complete and reconciled three
ways** (107 `.umap` = 107 Worlds dumped = 107 tatlevels, `graph_missing=0`
everywhere) — the streaming defects are structural, not missing content:
(1) synchronous whole-file JSON parse of 10–20 MiB per load with zero
intra-parse yields in *both* paths, plus double-parse of
level-instance files; (2) no UE-style sublevel streaming at all —
everything `always`+supplied is resident, `dynamic` only via explicit
supply; (3) per-load bake costs (roughness/mirror) paid synchronously
inside the draw loop; (4) one flat 1024 px texture cap and 3 mobile
tiers against authored 4-level scalability. Budgets that exist
(light 193, collider caps, texture-cap floor 810) all **hold in logs**.

---

## 1. Level loading — sublevel graph completeness [verified on tree]

### 1.1 Three-way authored census agrees exactly

| Source | Guildhall | OldManor | FTUE | Den(Test) | Lobby | Menus | Buildings | Rest | Total |
|---|---|---|---|---|---|---|---|---|---|
| `.umap` in `extracted/filelist.txt` (`…/Maps/…`) | 30 | 21 | 11 | 5+2 | 3 | 4 | 24 | 3 non-Maps + Launcher/Transition/Cinematics | **107** |
| `extracted/census.json` class `World` | — | — | — | — | — | — | — | — | dumped **107/107** |
| generated `.tatlevel.json` | 30 | 21 | 11 | 5+2 | 3 | 4 | 24 | Art 2, Developers 2, Launcher/Transition/Cinematics 1 ea | **107** |

No authored `.umap` lacks a `.tatlevel.json` and vice-versa (103 keys
identical; 4 diffs are path-prefix artefacts only). **`total_packages=12560
dumped=12453 missing=107`** in census is a *different* 107: the
missing107 JSON packages (StaticMesh 44 / Texture2D 20 / Blueprint 18 /
media …; dispositions TEST 63 / MEDIA 18 / EDITOR 15 / CONSUMED 9 /
REAL 2, `docs/loop/dump2/static_gaps.json`). **Level packages in
missing107: zero** — no `World`, no `/Maps/`. Level-adjacent items are
51 TEST-ONLY graybox meshes *placed inside* shipped tatlevels plus
`BP_PerfTest_Camera` in the three `_Perf` sublevels. The 2 REAL items:
`/Game/ClothSimulation/BP_PhysicalCloth` (actor placements in
`BeautifulCorner_Startscreen_P`, no cloth consumer in `game/src`) and
`C_Ranking_EscapeOrderBonus` (CurveFloat, non-level). Neither is a
missing sublevel. `_mid_unresolved.json` = materials sidecar,
`unresolved_count: 0` — not a graph artefact.

Generated corpus: **107 files, 48,048,540 B (45.8 MiB)**. Largest:
`FTUE_Geometry` 11,981,151 B; `Guildhall_SkyboxGeo` 9,137,753;
`OldManor_Geo` 5,770,182; `Guildhall_PeripheryA` 3,310,378;
`Building_Guildhall_POI` 3,256,038. Only 6 files carry non-empty
`streaming_levels` (the `_P`/menu roots); `level_instances` non-empty
in 9 files (`FTUE_Geometry` 109, `ThievesDenTest_Periphery` 46,
`Guildhall_SkyboxGeo` 16, …).

### 1.2 Authored graph vs supplied vs loaded (per playable map)

Authored graph = `streaming_levels[]` in each `_P` (`type: always|dynamic`).
Supplied = `mission_controller.gd:1704-1758` `_map_id_to_sublevels`
(+ contract rows `game_data.gd:893-906` per order; FTUE list
`game_data.gd:747-760`). Loaded = supplied − merged-skipped + graph
`always` extras, reconciled against `MESH_RECON authored=` in logs
(mesh sums match to the record):

| Map | authored graph (always+dyn) | supplied base | graph extras at runtime | parsed files | JSON parsed | authored meshes (log) |
|---|---|---|---|---|---|---|
| Guildhall (`Guildhall_P`) | 16+12=28 | 15 (`:1725-1739`, incl. dyn `SkyboxGeo`) | **3** (Audio/Clouds/POI_Audio) | 18 | 20,760,443 B | 64,953 (`final/e2e.log:217`) |
| OldManor (`OldManor_P`) | 11+9=20 | 9 (`:1713-1721`, incl. dyn `SkyboxGeo`) | **4** | 13 | 10,461,115 B | 24,819 (`final/probe_guard_positions_old_manor.log:265`) |
| FTUE (`FTUE_P`) | 8+1=9 | 10 (all but `FTUE_Perf`) | 0 (`skipped_merged=1`: JewelryStore via `FTUE_Geometry` instances) | 9–10 | 13,142,579 B | 35,742 (`final/probe_collision_authored.log:566`) |
| ThievesDen (`ThievesDenTest_P`) | 5+1=6 | 3 (`:1743-1745`) | **3** | 6 | 748,812 B | 2,440 (`final/probe_den_ui.log:61`) |
| MissionLobby | 2+0 | 3 files | 0 | 3 | — | 2,109 (`final/e2e.log:719`) |
| Menu (sync, `main_menu.gd:279`) | — | `BeautifulCorner_Startscreen_P` | 0 | 1 | 836,965 B | 3,116 (`final/runtime_smoke_godot.log:180`) |

Resolver contract (`level_loader.gd`): `_parse_sublevel_file` accumulates
graph keys `:4563-4570`; `_resolve_authored_streaming` `:9754-9781` adds
**only `type=="always"`** not-supplied/not-merged entries (missing file →
`sublevels_graph_missing++` `:9777`; added → `sublevels_from_graph++`
`:9779`); `_prescan_merged_sublevels` `:9733-9747` +
`_parse_sublevels_with_graph` `:9787-9809` skip standalone parse of
level-instance-merged targets in both paths. Dynamic levels
(`Contract_NN`, `Sequencer`, `_Perf`, `SkyboxGeo`) are **deliberately
never graph-added** (`:9750-9753` — "the contract row owns those"); they
load only if explicitly supplied. `SkyboxGeo` *is* in both base lists,
so the biggest mesh payloads (GH 33,547 records) do load; whether every
`Contract_NN` dynamic is supplied for every order is contract-data
dependent — **NOT VERIFIED** end-to-end (no `levels_loaded` counter
exists; counts above are reconstruction).

`graph_missing=[1-9]` occurs **0 times** in either gate dir — the graph
is complete at runtime as logged. Callers: async-preferred in
`mission_controller.gd:1229-1240` (sync fallback `:1273`), sync-only in
menu/prep (`main_menu.gd:279`, `mission_prep_ui.gd:912`). **No unload /
stream-out exists in the loader** (grep: no `unload`/`free_level`) —
teardown is scene-tree free by the caller.

### 1.3 Async stages, yields, hitch structure

Sync `load_sublevels :9812-9901`: materials DB → parse-with-graph →
safe-room links → rect/decals/volumes/extras → landscapes → curbs →
draw items → lights → GC layers → finalize/census. **Zero `await`s.**

Async `load_sublevels_async :9926-10155`: parse (`:9977`) → yield
(`:9981`) → rect/decals/volumes/extras (`:10004-10015`) → terrain yield
**per landscape piece** (`:10018-10030`) → curbs → collect+merge-plan
(sync, `:10037-10039`) → draw loop yield **every 64 draw items**
(`PROGRESS_YIELD_EVERY=64`, `:379`, used `:10054-10066`) → light-plan +
lights yield **every 20** (`:10118-10127`) → GC → finalize (**no yield**).
Parent-freed abort re-checked after every await (`:9910-9923`).

**The parse stage never yields in either path.**
`_parse_sublevel_file :4547-4555` = whole-file `get_as_text()` +
`JSON.parse_string` per sublevel; the parse loop emits progress signals
only. Worse, `_prescan_merged_sublevels :9739-9742` first does
`get_file_as_string` + full `JSON.parse_string` on every supplied file
with non-empty `level_instances` — incl. `FTUE_Geometry` 11.98 MB,
`Guildhall_SkyboxGeo` 9.14 MB, `Guildhall_PeripheryA` 3.31 MB — **before
the real parse re-reads them: those files are parsed twice,
synchronously.** Worst-case single-hitch payload: Guildhall 19.8 MiB,
FTUE 12.5 MiB, OldManor 10.0 MiB of JSON parsed in one uninterrupted
block before the first frame yield. Draw-loop yields are per *draw
item/batch*, not per mesh record (`FTUE_Geometry` alone = 34,472 mesh
records in one file). No measured parse-ms exists in gate logs
(`LoadTiming` env-gated `:9819/:9933`, set 0 times in `final*/`) —
hitch *duration* **NOT VERIFIED**; the synchronous structure and byte
counts are proven. Fix shape: yield inside the parse loop (per file),
and prescan via a streaming/key-only read instead of full parse.

### 1.4 Pop-in / chunking / merge-cell policy

There is **no UE-style streaming**: all `always`+supplied sublevels are
parsed and built up-front; no radius streaming, no HLOD. Runtime
"streaming" is Godot culling only:

- **Spatial chunking:** `CHUNK_SIZE=32.0` m XZ cells (`:330-333`) partition
  repeats into MultiMesh batches with tight AABBs. Guildhall: 6,987 chunk
  nodes (3,335 plain + 3,933 MultiMesh).
- **Pop-in by design:** `CLUTTER_VIS_RANGE=22`, `TINY_PROP_VIS_RANGE=45`,
  `SMALL_PROP_VIS_RANGE=95` (+16 m pad) via `visibility_range_end` +
  `VISIBILITY_RANGE_FADE_SELF` (`:337-339`, `:5640-5649`) — small/tiny
  props fade/pop at 22–95 m; big geometry has no range.
- **Occluders:** BoxOccluder3D for structural pieces ≥6 m/≥0.25 m
  (`:342-351`, `:5781-5810`), cap 768 — **Guildhall sits exactly at cap**.
  Skybox/periphery never spawn physics/occluders (`_is_decorative_sublevel`).
- **PeripheryA uncullled:** `TAT2_PERIPH_RANGE` {0,100,120,150} default 0
  (`:383-390`, `:750-761`); `periph_range=0` in every gate log. PeripheryA
  = 12,378 of 64,660 Guildhall instances (19%), 6,524 surface draws (~51%).
- **Merge-cells (B5-03 root cause class): config-off AND measured
  regression.** `_resolve_merge_mode :766-773` — env unset/off/unknown →
  `"off"`; only literal `plain` enables; `_prepare_merge_plan :7287-7288`
  returns `[]` unless plain. `merge_mode=off` in **58/58** `PERF_CENSUS`
  lines; `PERF_MERGE` only prints in plain mode. Sole measured A/B
  (`docs/reports/perf-structural-wave.md`): surface draws −6.1%
  (10,642→9,994) but runtime draws **+~300**, p50 55.40→48.81 FPS,
  `door_approach` 20.28→30.91 ms — merged AABBs overdraw; report: "Do
  not enable it". Root-cause class: **correctness-off** (default gate),
  not a bug — the lever lost on measurement and stays off; the async
  failure contract is now symmetric (`_record_merge_failure`, H-H03).
  Named next step (occlusion/HLOD preserving per-item culling) unattempted.

---

## 2. Budgets vs authored — per-map table [logs, both gate dirs]

Codes: collider caps `level_loader.gd:352-376` (`MAX_OCCLUDERS=768`,
`MAX_TOTAL_SHAPES=32000`, buildings `31400`, FTUE `40000/44000`, curb `600`,
per-body `384`; split rationale `:362-369`); light cap
`mobile_profile.gd:18-27` (160→193 owner raise, arithmetic recorded;
`DESKTOP_HERO_SHADOWS=6` `:28`); texture cap `TEX_BUDGET_MAX_DIM=1024`
`level_loader.gd:310` + import prebake (B5-01: **1588 targets / 810
over-cap / 1 alpha / 0 offenders**, `final-parallel/texture_cap.log:7-9`;
serial twin 803/1579 at `:8-10`). FTUE raise is path-scoped + logged
(`_apply_collider_budget :4332-4353`); over-cap enforcement is hard-drop
+ counted + `push_error` (`:6101-6112`, `:8446-8452`) — never silent.
Stale comments: FTUE rationale (`:371-373`, "34,201 meshes…dropping
6,201" — mesh count, not shape demand; measured 37,630, Δ29) and
`mobile_profile.gd:158-159` ("asks for 160" — HEAD asks
`MobileProfile.max_lights()` at `mission_controller.gd:1227`).

| Map | Collider shapes vs cap (dropped=0) | Lights authored→kept vs 193 | Texture peak | Surface draws (census) | Mirrored bake bytes | Occluders |
|---|---|---|---|---|---|---|
| Guildhall | **30,857** / 31,400 bldg (543 headroom), 266 bodies (`probe_collision_authored.log:174`) | 914→191 generic +1 rect = 192 (`e2e.log:210-212` ×21) | comment-only: 631 unique, 5.95 GB@2048→2.04 GB@1024 (`level_loader.gd:305-307`); runtime `downscaled=0` (`run_tests.log:754`) | **12,889** (7,268 meshes, 66,477 inst, 6,987 chunks) (`e2e.log:217-219`) | 31,097,388 (103) | **768 = cap** ×36 |
| OldManor | 22,576 / 31,400 (8,824), 502 bodies (`:425`) | 838→**193 at cap** (`e2e.log:1482`) | **not logged** | **not logged** (only `TAT-2 Perf:` chunks=5,017, `e2e.log:1492`) | 1,501,416 (11) | **768 = cap** ×10 (`probe_guard_positions_old_manor.log:269`) |
| FTUE | **37,630** / 40,000 raised (2,370), 183 bodies (`:568`; warning parallel `:4409`) | 101 authored ≪193 (cap cannot bind; only budget=8 probe load logged, `:562-563`) | **not logged** | **not logged** | 19,596,048 (39) | **not logged** |
| ThievesDen | 3,017 (`probe_den_ui.log:65`) | T07: 8→8 of 193 (`final-parallel/probe_render_t07.log:74-75,88`); mission load `lights=13` (`probe_den_ui.log:63`) — **Δ5 unreconciled** | not logged | not logged (chunks=795) | 36,000 (1) | 0 |
| MissionLobby/Menu (inferred †) | — | Menu T1-03: 31 lights (`e2e.log:453`) | not logged | not logged | Lobby 17,881,908 (19) — worst bytes/mesh; Menu 697,560 (8) | — |

† `MESH_RECON` lines carry no map label; Menu/Lobby attribution is by
caller stack + file lists (`main_menu.gd:275-279`, `mission_prep_ui.gd:909-912`).

Findings beyond audit2:

- **Draw census is Guildhall-only.** Full `PERF_CENSUS` (meshes/instances/
  chunk/plain/multimesh/surface_draws/periph) exists for no other map in
  any log; the dedicated `probe_perf_census.gd` is dark (no gate log,
  unreferenced by both runners). Any per-map draw table beyond Guildhall
  would be fabrication. `shadow_lights=7` serial vs `8` parallel on
  identical geometry — census shadow count is ±1 nondeterministic.
- **Occluder cap saturation is unobservable demand:** GH + OldManor both
  sit exactly at 768 (`:352`, gate `:6911`) — true demand ≥768 unknown.
- **Light gate line is Guildhall-only** (`level_loader.gd:8172` guard):
  OldManor peaks *at* the 193 cap (838 authored) yet can never print a
  verifiable `gate lights:` line. All 29 gate lines/dir satisfy
  generic ≤ budget exactly. Two unreconciled deltas: Den 8 (T07) vs 13
  (mission); GH census `lights=203` vs gate total 192 (+11, likely
  non-selection scene lights — no line reconciles). The "914" figure
  sources from the loader comment (`:499-500`, 976→914 dedupe) + T07
  (21% instanced: 192/914, 184/187 bubbles covered, 2 protected bubbles
  uncovered at cap 193) — **not** "A7" (A7 is audio/BP in FIDELITY_GAPS).
- **Collider partition split unlogged:** logs print total shapes, caps
  are building/curb splits; ratchet pins only coverage/dropped
  (`coverage_ppm=868852`), no shapes-≤-cap pin (audit2 P2 still open).
  AABB-heuristic variant GH = 24,551 shapes vs authored-mode 30,857.
- **Per-map texture peaks do not exist in logs** (the B5-01 extension
  finding): global 810-cap verified, but OldManor/FTUE/Den unique-texture
  counts/GB appear nowhere; GH 631/5.95 GB is comment-only. Runtime
  `_cap_image` downscales **0** on the pre-baked path
  (`run_tests.log:754` both dirs).

Every authored mesh record reconciles (shortfall = dup+name_skipped+
wardbox+moonshape on every row; `mirrored_unbaked=0`, `graph_missing=0`
everywhere). No silent loss anywhere in §2.

---

## 3. Runtime costs — quantified from logs on disk

| Cost | Measured (existing logs) | Costing code | Verified? |
|---|---|---|---|
| Roughness bake / load | **20.97–99.96 MB, 668–4,677 ms** (GH 99,964,212 B / 3,234–4,555 ms ×20; OM 96.3 MB / 3.1–4.4 s; FTUE 75.7 MB / 2,451–3,486 ms; Den 35.7 MB / 1.3–1.7 s) — wide cache-hit variance (hits 5–49) | `_roughness_remap_texture :1280-1338` (per-texel LUT loop `:1321-1324`, full-res deliberate `:1271-1279`); emit `:8393-8397`; gate `:1205-1220` | byte/ms fields logged; bytes = estimate `(w·h·4)/3`, not RSS |
| Mirrored-mesh bake | 103/39/19/11/8/1 bakes per §2 table; **no ms logged** | `_bake_mirrored_mesh :3110-3176`, dispatch `:3053-3060` | bytes only |
| Footprint mask bake | ≤128×128 (16k px) by construction; repeats per loader in e2e (`e2e.log:50-51,97-98,…` ×48) — "one-time" is per-boot in play, per-loader in suites | `vfx_manager.gd:605-659`, prewarm `:664-665`; callers `level_loader.gd:9823-9825,:9944` | bound only; **no ms** |
| Landscape mask | shader-sampled authored weightmaps, no CPU bake, no ms/bytes anywhere (`probe_landscape_mask.log:50` PASS) | `level_loader.gd:10678-10897` | **NOT VERIFIED cost** |
| Nav build | **No engine bake**: offline `.nav.bin` parsed. GH probe only: build 21–30 ms, ready 712–863 ms / 52–61 frames, links=80 (`nav_runtime_probe.log:77` / parallel `:76`). OM/FTUE live cost **absent** (suites run nav off; env `TAT2_NAV` default off, Den always skipped `mission_controller.gd:5999-6001`) | `nav_runtime.gd:111-216` (`add_polygon` `:166-173`, `_build_ms :214`), producer `tools/parse_nav.py`; bins: GH 518,220 B/14,709 polys, OM 302,902/9,059, FTUE 195,358/5,576 (`manifest.json`) | GH probe only |
| Save write | atomic tmp-write + readback + replace; **no size/timing ever logged** (on-disk `tat2_save.json` ≈8.2 KB are stale local artifacts, not measurements) | `save_system.gd:8-9,1342-1363,1377ff` | **NOT VERIFIED** |
| Collision deadline guard | **never armed/fired** in any gate log (0 hits); authored-collision DB load `load_ms=266` constant (`e2e.log:69,…`) | guard `:129-135,:4415-4417,:6186-6191` | absence verified |
| Texture runtime cap | `downscaled=0` (pre-baked path); no cap ms logged | `_cap_image :810-835`, const `:310`, env `:738-744` | count only |
| Load stage timings | **zero `LoadTiming` lines in all gate logs** (env `TAT_LOAD_TIMING` never set) — parse/draw/lights stage ms **NOT VERIFIED**; proxies: roughness ms (above), `COL_MAP load_ms=` 9,977–19,179 on probe loads (stage split unknown) | sync `:9819,9855-9856`; async `:9988,:10034,:10067-10087,:10140` | instrumentation exists, dark |

**Correction to brief:** "roughness 31–66 MB / 1.5–3.8 s" is refuted as
an envelope — actual gate-log spread is **21–100 MB / 0.67–4.68 s**;
Guildhall-class loads bake ~100 MB scratch and up to ~4.7 s (parallel
runs ~0.9 s slower than serial for identical work, e.g.
`final/e2e.log:214` 3,505 ms vs `final-parallel/e2e.log:2618` 4,430 ms).
The bake is full-authored-resolution by design with a process-global
cache (`:188-210`) — repeat loads in one process still re-bake misses;
counters reset per load (`:9827-9831` / `:9956-9960`) but the cache
itself clears only at live-loader-zero (`:893-895`). This cost is paid
inside the load's material-build path with no stage timing around it.

---

## 4. Scalability — authored tiers → port tiers

Authored: `extracted/raw/TAT/Config/DefaultScalability.ini` (146 lines,
single source — `docs/reference/.../clean/` holds only KF stills, no
second copy exists to diff; **NOT VERIFIED** against Steam install).
`DefaultEngine.ini:843-853` declares **11** groups × NumLevels=4
(audit2 said 10 — correction: LandscapeQuality is the 11th; all
section-less groups below). Only **4 of 11** groups have `@` sections:

| Authored axis | @0 → @3 (+Cine) authored values | Port shipped equivalent | Gap |
|---|---|---|---|
| ResolutionQuality | **50 / 67 / 71 / 75 / 100** (`:15`) | mobile scale 0.7/0.85/1.0 bilinear (`mobile_profile.gd:205-214`); desktop fixed 1.0; QA-only 0.75/0.85/1.0 (`perf_profile.gd`) | No 0.5 tier; desktop has no shipped scale tier |
| ViewDistance | scale 0.6/0.7/0.8/1.0 (`:132-146`) | **none** (far fixed 4000, `perf_profile.gd:48`) | entire axis missing |
| Shadow | @0 full table: 1 cascade, 1024 res, dist 0.7, fog grid 24/32, VSM 512 (`:17-41`); @1–3 fog deltas | shadow **count** 1/2/4 mobile, 6 desktop (`:188-202`); dir 2048/80 m fixed (`project.godot:48-50`) | count substitutes for resolution/cascades |
| GlobalIllumination | Lumen tables, DirectLighting off@0 → update 64@1–2 → 32@3/Cine (`:69-125`) | desktop quality GI on/off (`weather_profile.gd:521-522,1278`); mobile none | no Lumen analogue/tier |
| Reflection | SSR.Quality=1 @0 only (`:127-128`) | SSR steps 24/48 by desktop quality (`weather_profile.gd:1523-1524`) | inverted granularity |
| Texture / AA / Post / Effects / Foliage / Shading / Landscape | NumLevels=4, **no sections** (engine-default full pool + streaming; engine values **NOT VERIFIED**) | flat **1024** runtime+import cap (3 applications, B5-02); mobile build cap 256–2048 once (`prepare_mobile_project.py:354`); MSAA=0 mobile build only (`:191`); glow on/off mobile | **core gap:** Perf-tier phone gets Quality's textures; no streaming tier |

Port ladders are three uncoordinated systems: desktop shipped
(`project.godot:43-50` Forward+, no importer defaults/scaling keys;
`graphics_quality` low/med/high toggles only GI/AO/fog/SSR), mobile
runtime (`mobile_profile.gd:178-253`: lights 12/24/32, heroes 1/2/4,
scale .7/.85/1.0, lod_bias 2.5/2.0/1.5, glow, fps 30/60, rain .35/.6/.8 —
**no texture/view-distance/AA/shadow-res/GI knob**), QA-only envelope
(`perf_profile.gd:11-63`, explicitly not persisted), plus build-time
mobile cap unkeyed to runtime tier.

Visual impact per screen (**inferred from values, NOT VERIFIED by
capture**): every screen at every tier renders 810 capped targets at
≤1024 long-edge (half authored linear res for the 2048² class) — no
screen ever gets the authored full-pool default; mobile Performance
compounds this with 0.7 bilinear upscale. Desktop shipped = authored
level-3/Cine on scale+view-distance+shadow-count simultaneously, with
no shipped low-end preset between "high" and QA flags. Mobile
Performance's savings come entirely from shading/resolution — it still
pays full 1024 texture memory and full view distance. Authored Cine
(res-qual 100, fog supersample 16) has no port counterpart.

---

## Top 5

1. **[P1] Synchronous whole-file JSON parse, no intra-parse yield —
   both paths.** 10.0–19.8 MiB parsed in one block before the first
   frame yield; level-instance files parsed **twice** (prescan `:9739-9742`
   + real parse `:4553`), incl. 11.98 MB `FTUE_Geometry`. Async yields
   only between stages / per 64 draw items. Hitch duration NOT VERIFIED
   (LoadTiming dark in all gates).
2. **[P1] Roughness bake: full-res per-texel, synchronous, per load.**
   21–100 MB / 0.67–4.68 s (GH ~100 MB, up to 4.68 s parallel). Brief's
   31–66 MB / 1.5–3.8 s understates both ends. No stage timing splits it
   out; cache-hit variance (5–49) makes repeat loads unpredictable.
3. **[P1] No sublevel streaming/stream-out; dynamic = explicit-supply
   only.** All `always`+supplied resident; `dynamic` (`Contract_NN`,
   `Sequencer`, `_Perf`) never graph-added — completeness per contract
   order is contract-data-dependent and NOT VERIFIED end-to-end.
   Compounded by PeripheryA uncullled (6,524 draws, ~51% of GH) and
   merge-cells correctly-off-but-dead (measured regression, B5-03).
4. **[P1] One flat 1024 texture cap, no tiers, no per-map peaks.**
   B5-02 confirmed at log level: 810-cap gate is global-only; per-map
   unique-texture/GB figures exist nowhere except a GH code comment;
   mobile Performance pays Quality's texture memory.
5. **[P2] Budget observability holes.** Full draw census Guildhall-only
   (`probe_perf_census` dark); collider building/curb split unlogged +
   no shapes-≤-cap ratchet pin; occluder cap saturated on GH+OldManor
   (demand unobservable); light `gate lights:` line Guildhall-only
   while OldManor sits at the 193 cap; Den lights 8-vs-13 and GH
   census-203-vs-gate-192 unreconciled.

## BLOCKERs

- **No Godot run permitted (read-only brief)** — BLOCKER for: parse
  hitch duration + all `LoadTiming` stage times, `_cap_image`/mirrored/
  footprint-mask wall times, save write latency + typical/max save
  size, nav build/ready for OldManor/FTUE live, per-map texture GB
  peaks, tier visual impact (inferred only), UE engine-default values
  for the 7 section-less scalability groups, and Steam-install diff of
  `DefaultScalability.ini` (no second copy on disk).
- **No code BLOCKER:** authored coverage complete (107=107=107,
  `graph_missing=0`, every mesh record bucketed); all enforced budgets
  hold in every logged load (light ≤193, collider dropped=0, texture
  offenders=0, `mirrored_unbaked=0`). Defects above are structural
  (sync parse/bake), policy (flat cap, no streaming), and observability
  — none is missing content.

Not verified (no Godot run permitted): current-HEAD anything beyond
tree counts; log-derived runtime numbers are as-logged in the
2026-12-09/11 gate dirs.
