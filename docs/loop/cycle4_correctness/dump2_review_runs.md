# dump2 live-run review — Cycle 4 Depth-1 Lead A (read-only)

Scope: `$DUMP2DIR/` dirs `D2E1`..`D2E13`, `ftue/`, `probe/`, plus
prior-lane `$HUNTFDIR/F9/` where REPORT cites it. Pure file reads +
`python3` json counts; no Godot launched (gate PID 315851 live on host).
Worktree `<repo>`, HEAD `ff1f7399`.
Drivers: `git diff 16a2a860 HEAD -- tools/re/offline_dump/dump2/` = 2 files,
+89/−2 (commit `62325559` hardened driver post-`16a2a860`); working tree vs
HEAD clean (`git status --short` on driver/doc paths empty) — the brief's
"dirty-uncommitted edits" premise is stale; HEAD files are the live drivers.

**Tally: claims audited 47 — CONFIRMED 33 · REFUTED 8 · UNVERIFIED 6
(incl. 2 REFUTED-by-omission counted under REFUTED). Harvest rows 25
(18 live-read, 7 offline-TatDump).** See §3 for the per-claim ledger;
counts below are machine-counted (`grep -c` / `wc -l` / `python3` json), never estimated.

## 1. Inventory per run

Common to every run D2E1–D2E13: `uelog.txt` = **0 bytes** (lines=0) except
**D2E13: file absent**; `proton.log` 17 lines (D2E8/D2E9: 39/37 with XIO
fatals); `xvfb.log` benign xkbcomp warnings. `ERROR`/`Fatal` (case-sensitive)
in `uelog.txt`: **0 in all 12 present files**. Screenshots are `.png` only —
no OCR/text sidecar exists for any prompt string (grep for
`Welcome tae|CONTINUE|Looks like` over D2E10–D2E13 text files: **0 hits**).

| Run | Stage reached | GU (snapshot) | Actors json (count) | Shots | Cleanup proof |
|---|---|---|---|---|---|
| D2E1 | launch/pid-discovery fail; settle rc=1 ×12, never reached menu census | — (no GU found) | none (rc=1) | 17 | `leftover_game_procs: 0` ✓ owner-unchanged ✓ |
| D2E2 | menu (settle GU 64109) → **Den** | 72312 | `actors_s215.json` 2751 | 17 | ✓ / ✓ |
| D2E3 | menu → **Guildhall mission** | 146423 | `actors_s225.json` 8394 | 18 | ✓ / ✓ |
| D2E4 | **Den** + 3 teleports | 72247 | `actors_s225.json` 2751 | 18 | ✓ / ✓ |
| D2E5 | **Den** + 2 teleports, f/look sweep | 72248 | `actors_s230.json` 2751 | 22 | ✓ / ✓ |
| D2E6 | **mission** (identity mixed, §2) | 128121 | `actors_s242.json` 5207 | 21 | ✓ / ✓ |
| D2E7 | **mission** teleport-only (no census/actors/series) | — | none | 24 | ✓ / ✓ |
| D2E8 | **Den** + FTUE poke (template obj), died +134 s | — (no snapshot) | none | 7 | ✓ / ✓ |
| D2E9 | died +12 s in settle; 0 shots | — | none | 0 | ✓ / ✓ |
| D2E10 | **Den + FTUE overlay live** | 72708 | `actors_s190.json` 2763 | 10 | ✓ / ✓ |
| D2E11 | **Den + FTUE overlay**, SPACE advance; budget timeout, snaps 0/1 | — (no snapshot census) | none | 9 | ✓ / ✓ |
| D2E12 | **Den + FTUE overlay** (mission-entry attempt; never left Den) | 72705 | `actors_s235.json` 2763 | 19 | ✓ / ✓ |
| D2E13 | **Den + FTUE overlay** + fairy teleports; **TRUNCATED** (log ends `t=+190 shot-only stop s175`, no cleanup block, no `uelog.txt`, snaps 0/1) | — | none | 9 | **ABSENT** ✗ |
| ftue/ | offline TatDump only (2 files: `BP_ThievesDenFTUELoader` json+bytecode) | — | — | 0 | n/a |
| probe/ | offline TatDump **76 files = 38 assets × (json+bytecode)**, all `exports≥1` | — | — | 0 | n/a |

Actor class histograms (top-20, machine-counted from `by_class_top` / `actors` list):

- **D2E2 (Den baseline, 2751):** StaticMeshActor 2311, TATWorldSettings 54,
  LevelInstance 48, BP_TestDecoArea_Interactable_MinorLootPlace_C 14,
  BP_MoonShape_C 10, BP_CardinalIndicator_C 9, DecalActor 8, BP_Light_Spot_C 6,
  BP_TestDecoArea_Interactable_C 5, TATPlayerStart 4, PointLight 3, BP_MapNode_C 3,
  BP_PoseableCharacter_C 3, BP_CandelabraTableA_C 3, BP_TATAcousticPortal_C 3,
  BP_StartGameInteractable_C 3, GameNetworkManager 2, DefaultPhysicsVolume 2,
  ParticleEventManager 2, PostProcessVolume 2. (No mission spawners, no guards.)
- **D2E4 / D2E5 (Den, 2751 each):** histogram **identical top-20 to D2E2**
  (same 20 classes/counts; GU differs by ≤65: 72247/72248 vs 72312).
- **D2E3 (Guildhall, 8394):** StaticMeshActor 3179,
  BP_SmartObject_GuardDefensiveLocation_C 801, BP_MissionSpawner_MinorLoot_C 251,
  BP_MoonShape_C 192, TATSpatialAudioVolume 175, BP_MissionSpawner_Throwable_C 134,
  BP_TATAcousticPortal_C 130, TATBlockingVolume 103, TATWorldSettings 99,
  BP_WallLightB_C 99, DecalActor 88, **BP_Readable_ClueSpawner_Guildhall_C 84**,
  BP_AIPatrolPath_C 82, LevelInstance 81, BP_LightSconceCandleA_C 56,
  BP_Light_Spot_C 55, BP_Hedge_MedA_2m_C 52, BP_ItemActor_Throwable_Distraction_Bottle1_C 50,
  BP_Detector_LightBeam_C 46, BP_MissionSpawner_AmmoRefill_C 46.
  Full-counter guard/turret census: AIC_Bouncer_C 24, BP_GuardEnforcer_Club_C 7,
  _ClubB_C 9, _ClubLanternB_C 9, _ClubLantern_C 2, BP_Hauntstable_C 2,
  BP_SecurityTurret_180_Triggered_C 41, _180_C 18, _360_C 5, _90_C 3,
  TATSecurityTurret 1, BP_EscapePoint_C 1 @ rel_loc `[3132.7,-1054.57,1261.69]`.
- **D2E6 (mission-mixed, 5207):** BP_SmartObject_GuardDefensiveLocation_C 908,
  StaticMeshActor 459, BP_MissionSpawner_Throwable_C 386, _MinorLoot_C 294,
  BP_MoonShape_C 285, DecalActor 251, BP_Hedge_MedA_2m_C 144,
  TATSpatialAudioVolume 129, BP_TATAcousticPortal_C 129, _AmmoRefill_C 98,
  **BP_Readable_ClueSpawner_Guildhall_C 86**, BP_Hedge_BushA_C 77,
  Bottle3_C 76, TATBlockingVolume 74, BP_Light_Spot_C 66, BP_AIPatrolPath_C 62,
  Bottle1_C 52, BP_Detector_PressurePlate_C 44, BP_Puddle_C 42, BP_WardZone_Slow_C 40.
  Full counter also: 24× `BPP_OldManor_*_PLA_C` @2 each, `BP_LineMesh_OldManor_Wall_4x650_C` 11,
  `BP_LootActor_Quest_MaryElwayPapers_C` 1 — both map marker families present.
- **D2E10 / D2E12 (Den+FTUE overlay, 2763 each):** D2E2 profile +12 actors:
  TATWorldSettings 55 (vs 54), TriggerBox 5, **BP_TutorialFairy_Waypoint_C 7 in
  `by_class_top` but 6 in the `actors` list** (file-internal contradiction, §3-A11),
  BP_TutorialFairy_C 1 (full counter), BP_ThievesDenFTUELoader_C 1 (also in D2E2).

Error lines (distinct, verbatim; `uelog.txt` empty everywhere):

1. `XIO:  fatal IO error 110 (Connection timed out) on X server ":99"` —
   proton.log D2E8 (≥3 lines) and D2E9 (≥3 lines); **0 in all other runs**.
2. `Fossilize WARN:  ... warning spam detected at fossilize_errors.hpp:163, silencing.`
   — every run's proton.log (benign).
3. `(wine:<pid>): GStreamer-WARNING **: Failed to load plugin '...libgstlibav.so': libbz2.so.1.0: cannot open shared object file` (+ libvpx/ELFCLASS32 variants)
   — every run (benign, 4 lines each).
4. `FAIL: game died at +134s` (D2E8 run log) / `FAIL: game died at +12s` + `FAIL: game died during settle` (D2E9).
5. D2E1: `no plausible GUObjectArray (best=(0, None, None))` ×12 settle tries (pid was `steam.exe` wrapper, run log line 9 verbatim).
   xvfb.log `Errors from xkbcomp are not fatal to the X server` ×2 per run is **not** an error (false-positive substring).

Cleanup proof: `leftover_game_procs: 0` + `owner state unchanged` present in
**12/13** run logs (D2E1–D2E12). D2E13 has neither (truncated mid-timeline).

## 2. Cross-run diffs

- **Beyond Den:** D2E3 Guildhall (GU 146423, ticking StateTree) and D2E6 mission
  (GU 128121, ticking) are the only snapshot-proven mission entries in dump2.
  D2E7 is mission-scale by teleport evidence (loot/clue `--teleport-nearest`
  resolved 147/4 candidates; origin `[3491.91,12346.93,980.56]` byte-identical
  to D2E6's pre-teleport loc) but has **no census/actors** to name its map.
  D2E6 identity stays genuinely mixed (Guildhall clue spawners ×86 **and**
  OldManor PLA/LineMesh families) — REPORT's UNVERIFIED stands; note D2E6≡D2E7
  origin link above is new connective evidence REPORT does not cite.
- **FTUE:** overlay proven in D2E10/D2E11/D2E12/D2E13 (poke `FtueState` 2→1 or
  already-1, fairy+waypoints appear). Separate FTUE mission map `FTUE_P`:
  **never entered in any run** (D2E12 "mission-entry-attempt" stayed Den+overlay,
  GU 72705). D2E8 template-poke failed to stream (died +134 s); D2E9 stale-prefix death.
- **Tick/state (`series_*.jsonl`, machine-counted):** run>0 = `run=0` (ticking)
  rows exist **only** in missions: D2E3 **504 rows / 24 objs** (all
  `StateTreeAIComponent`, frames≤2, changes≤103), D2E6 **550/22** (changes≤213),
  F9 **550/22**. Every Den run (D2E2/D2E4/D2E5/D2E10/D2E12): **0 run=0 rows**;
  ST rows 160–165/file all `run=4` (5 objs: 1×StateTreeComponent + 4×StateTreeAIComponent).
  REPORT's "288–297 rows" for Den are **total poll lines** (ST 160/165 +
  sight 64/66 + hearing 32/33 + turret 32/33 polls), not ST rows — see §3-A18.
- **Hearing senses:** `speed_of_sound_sq=0.0` in **every** hearing row
  (D2E2 33/33, D2E3 42/42 on 2 objs, D2E6 50/50 on 2 objs, D2E10 32/32);
  `queue_max` = 0 on CDO-range obj, **4** on mission objs (D2E3/D2E6 split 21/21, 25/25);
  `events` empty in all rows.

## 3. Claim audit vs `docs/loop/dump2/REPORT.md`

Verdict key: CONFIRMED = machine-counted in cited file; REFUTED = cited file
shows different number/absence; UNVERIFIED = evidence not in dump2 tree
(says what's missing). REPORT line refs are to the committed copy (`ff1f7399`).

| ID | Claim (REPORT §) | Verdict | Evidence (machine-counted) |
|---|---|---|---|
| A1 | F9 GU 128103, walked 120191, 7707 class ptrs, 550 ticking (§1) | **CONFIRMED** | `$HUNTFDIR/F9/fname_s205.json` census `total_objects=120191, distinct_class_ptrs=7707`, `gu.numobj=128103`; `series_s205.jsonl` run0=550 rows/22 objs. (Census pass reads 120104 — tool variance, fname number is the cited one.) |
| A2 | D2E2 Den, plateau 2, census rc=0, leftover 0, GU 72312 (§1) | **CONFIRMED** | `run_D2E2.log`: `settled=1 plateau=2`, `census_s215 rc=0`, `leftover_game_procs: 0`; `actors_s215.json gu_numobj=72312`. Settle-time GU was 64109 (menu); 72312 is snapshot-time. |
| A3 | D2E3 Guildhall ×84, GU 146423, objs 142625, ptrs 7429, actors 8394, 504/24 (§1,§4) | **CONFIRMED** | by_class Guildhall spawner=84; `census_s225.json gu_numobj=146423`; `fname_s225.json total=142625, distinct_class_ptrs=7429`; actors len=8394; series run0=504/24 objs. Variance note: census pass total=142465, gucensus read=142506, actors walked=142445 — REPORT quotes only the fname pass. |
| A4 | D2E4 3 writes vm=24, loc chain persisted (§1) | **CONFIRMED** | `teleport_75/115/150.json` each `vm_writev_returned=24`; chain 100,27050→336.64,26960.51→529.8,27410.59; each `*_after.json` player loc == write target. |
| A5 | D2E5 sweep negative, "27 f/look events" (§1) | **REFUTED (count)** | `run_D2E5.log` machine count: `xdotool key f`=10, `look dx`=10 → **20** (22 incl. 2 space). No counting yields 27. Negative result itself CONFIRMED (Den-identical actors, no overlay). |
| A6 | D2E6 GU 128121, actors 5207, 550/22, identity UNVERIFIED (§1) | **CONFIRMED** (+ identity honestly UNVERIFIED) | `actors_s242.json gu=128121`, len=5207; series run0=550/22. Both marker families present (see §1) — closer still needed: live World package name. |
| A7 | D2E7 writes OK, snap-back by +43 s, `loc_before [3491.91,12346.93,980.56]`, 147/4 candidates (§1–2) | **CONFIRMED** | `teleportn_208.json` (t=+212) `loc_before==origin`, `*_after` loc==target (persisted ≥immediate probe); `teleportn_242.json` (t=+255) `loc_before==origin` again → snap-back within ≤43 s. `candidates_considered` 147 (loot) / 4 (clue). |
| A8 | D2E8 poke on template, Den loaded, died +134 s, cause UNVERIFIED (§1,§6b) | **CONFIRMED** | `ftuepoke_45.json save=0x7fffde224000` (CDO-range template; no `save_candidates`), before=2 vm=1 after=1; run log `FAIL: game died at +134s`, snaps 0/1. Cause: no uelog (0 B) — UNVERIFIED agrees. |
| A9 | D2E9 died +12 s, prefix refreshed, crashed copy kept (§1) | **CONFIRMED** | run log `FAIL: game died at +12s`; crashed dir `$PREFIXDIR.crashed-D2E8` exists; D2E10 log shows fresh copy from `compatdata/3341000`. |
| A10 | D2E10 live poke 2→1, GU 72708 vs 72247, fairy present, `shot_s190` modal (§1,§6b) | **CONFIRMED (counts)** | `ftuepoke_45.json save=0x1503bb00` (heap/live), before=2 vm=1 after=1, off=0x160; `actors_s190.json gu=72708`; full counter fairy=1. Baseline 72247 is D2E4's GU (D2E2 Den baseline is 72312) — mislabelled baseline, delta +461 vs D2E4 / +396 vs D2E2. Screenshot pixels not OCR-verified here (see A13). |
| A11 | "7 tutorial waypoints" D2E10/D2E11 (§1,§6b) | **REFUTED** | D2E10 `actors` list full counter: `BP_TutorialFairy_Waypoint_C`=**6** (+ fairy=1). Same file's `by_class_top` says 7 — file-internal contradiction; D2E13 `teleportn_170 nearest.candidates_considered=6` (waypoint substr) corroborates 6. REPORT repeats the by_class_top figure without recounting the list. |
| A12 | D2E11 "7 SPACE presses advanced tutorial" (§1) | **REFUTED (executed count)** | Scheduled keys list has 7×space, but run log shows **5 executed** `xdotool key space` lines before `timeline budget reached at +247s` (snaps 0/1). Advance between the 5 presses is png-only (A13). |
| A13 | Two live prompt strings verbatim (§2,§4#9) | **UNVERIFIED** | Strings exist **only inside PNGs** (`shot_s190.png` D2E10, `shot_s100/s150.png` D2E11); grep over all D2E10–D2E13 text/json/logs for the substrings = 0 hits. Missing: OCR/text extraction artifact. Png presence CONFIRMED; wording UNVERIFIED in this review. |
| A14 | "Every run leftover 0 + owner unchanged" (§1) | **REFUTED** | True for D2E1–D2E12 (12/12 run logs contain both lines). **D2E13 run log ends mid-timeline (`t=+190`), no cleanup block, no `uelog.txt`** — cleanup unproven. REPORT §1 table + §8 index also omit D2E12/D2E13 entirely (runs exist on disk, REPORT silent; D2E13 truncation undisclosed). |
| A15 | Census `total=12560 dumped=12453 missing=107 classes=132` (§3) | **CONFIRMED** | `extracted/census.json`: total_packages=12560, dumped=12453, missing len=107, classes len=132; sums over classes = 12453/12560 exact. |
| A16 | Appendix-B set difference `0/0` (§3) | **UNVERIFIED** | No Appendix-B artifact/output in `$DUMP2DIR/` or `docs/loop/dump2/` to recount; generator script present but no recorded diff output. |
| A17 | 86 unparsed / 3439 dumped packages (§3) | **CONFIRMED** | `static_gaps.json unparsed86` len=86 (both copies); Σ`dumped` over those 86 classes in `extracted/census.json` = **3439** exact; 0 classes absent from census. |
| A18 | Den ST "288–297 rows, 100% run=4" (§4#3,#12) | **REFUTED (as ST rows)** | 288/297 are `poll … rows=` = **total series lines**. ST subset = 160 (D2E4) / 165 (D2E2) rows, all run=4 — the ticking-absence conclusion holds, the row count conflates sense/turret polls with StateTree rows. |
| A19 | Pak SHA-256 five values (§3) | **CONFIRMED (internal)** | All five match `static_gaps.json pak_sha256` verbatim (both copies). Independent re-hash **not run** (2.6 GB `.ucas` under live gate) — treat recompute as UNVERIFIED. |
| A20 | 107 dispositions 63/18/15/9/2 (§3) | **CONFIRMED** | Counter over `static_gaps.json missing107`: TEST-ONLY 63, MEDIA-SIDECANNEL 18, EDITOR-ONLY 15, CONSUMED-VIA-OTHER-PATH 9, REAL-CONTENT-UNEXTRACTED 2. Committed vs `/tmp` copies differ only by `<repo>` path-redaction (18 evidence lines). |
| A21 | 86 dispositions 8/17/24/37; top targets BT 1, BB 1, EnvQuery 13, AnimBP 50 (§3) | **CONFIRMED** | Counter: CONSUMED-GENERIC 8, CONSUMED-UNVERIFIED 17, NOT-CONSUMED-PROVEN 24, NEEDS-PRODUCER 37; census totals BehaviourTree… `BehaviorTree` total=1, `BlackboardData`=1, `EnvQuery`=13, `AnimBlueprint`=50. |
| A22 | `BP_PhysicalCloth` exports=7, TarpMesh→SKM_TarpA, TickInterval 0.04, placements exist, grep=0 (§3) | **CONFIRMED** | `probe/…BP_PhysicalCloth.bytecode.txt` line1 `exports=7`; json TarpMesh_GEN_VARIABLE `SkeletalMesh=SKM_TarpA`, `PrimaryComponentTick.TickInterval=0.04` (TG_PostPhysics); `grep -r PhysicalCloth game/src` = **0** (machine-counted). |
| A23 | `C_Ranking_EscapeOrderBonus` keys (0,100)(1,50)(2,25)(3,15), exports=1, grep=0 (§3) | **CONFIRMED** | `probe/…EscapeOrderBonus.json` FloatCurve Keys exact (Time 0/1/2/3 → Value 100/50/25/15); bytecode `exports=1`; `grep -r EscapeOrder game/src` = 0. (`project_settings.json:660` line cite not spot-checked.) |
| A24 | Root cause `Makefile:64` blanket json; `Exporter.cs:187/:190` skips (§3) | **CONFIRMED substance / REFUTED lines** | `Makefile:64` verbatim blanket `json … --filter 'Destructibles/'` ✓. Exporter skip comments are at **184** (ClothSimulation) / **187** (Matchmaking); REPORT cites 187/190 (off by 3; 190 is VFX). |
| A25 | Probe "76 files", every probed item OK (§3) | **CONFIRMED** | `probe/` = 38 `.json` + 38 `.bytecode.txt` = 76; every bytecode line1 shows `exports≥1` (38/38 assets). |
| A26 | `GameplayAbilityBlueprint` CONSUMED-GENERIC via `parse_tables.py:5182/:5296`, `game_data.gd:21,176` (§3) | **CONFIRMED** | Lines verified verbatim: `rglob("GA_*.json")`, schema `tat2.abilities_runtime/1`, `ABILITIES_RUNTIME_PATH`, `_load_abilities_runtime`. |
| A27 | `Texture2D` CONSUMED-GENERIC, 2550 png (§3) | **CONFIRMED** | `parse_materials.py:1248` `rglob("*.png")` ✓; `find extracted/assets -name '*.png' \| wc -l` = **2550**. |
| A28 | DT_Hearing 54 rows / 33,027 B; resolves `0x775c5790` (§4#1) | **CONFIRMED** | `DT_HearingStimProperties.json` Rows len=54, size=33027 B exact; `fname_s225.log` FIND addr `0x775c5790` class DataTable. Rows themselves not re-read live (object residency only) — REPORT states this correctly. |
| A29 | DT_LootInfo_Quest 45 rows Major×30/Minor×15; `0x37a45fd0` (§4#2) | **CONFIRMED** | Quest file Rows=45; lootType counter MajorLoot=30, MinorLoot=15 exact; `fname_s225.log` FIND `0x37a45fd0`. |
| A30 | ST static "21 assets, 459 states/467 transitions (Lane D)" (§4#3) | **UNVERIFIED (in dump2)** | Census `StateTree total=21` CONFIRMED; 459/467 appear nowhere in dump2 files. Missing: Lane D artifact. Live half (504/550) CONFIRMED (A3/A6). |
| A31 | "24+ guard actors with transforms (D2E3)" (§4#4) | **CONFIRMED** | Full counter: AIC_Bouncer_C 24 controllers + 27 Enforcer pawns + 2 Hauntstable, all with root/rel_loc in `actors_s225.json`. |
| A32 | Turret `_fireRate` 1.0 BP-CDO / 0.5 native; "no travelled turret read" (§4#5,§6.4) | **REFUTED (second clause)** | Values CONFIRMED in `gucensus_s225.json probes`: CDO-range obj `0x7fffde9c08e0` _fireRate=0.5 (leading 0.5, uncertainty 0.0); **7 travelled instances** _fireRate=1.0 (leading 0.33000001311302185, uncertainty 0.5). Travelled reads exist (also D2E6/F9, 7 each) — §6.4 closer is already half-satisfied by dump2's own probes. |
| A33 | Player pawn located, CDO fields not read (§4#6) | **CONFIRMED** | `playerpos_s225.json` candidates incl. `BP_Player_Thief_Spider_C`; no CDO field reads anywhere in dump2 jsons. |
| A34 | EscapePoint live `[3132.7,-1054.57,1261.69]` vs Godot `[31.33,-10.54,…]` (§4#7) | **REFUTED (Godot pair)** | Live value exact (`actors_s225.json`). Generated `Guildhall_P.tatlevel.json` marker pos is **`[31.327, 12.6169, -10.2132]`** — X=X/100 ✓, UE-Z→Godot-Y ✓ (12.6169), UE-Y→Godot-Z ✗ (−10.2132 vs ±10.5457). REPORT's `[31.33,-10.54,…]` is hand-divided UE, matches neither axis convention nor the generated file. Same-object existence CONFIRMED; numeric pair REFUTED. |
| A35 | FTUE gate offsets (`+0x160` = 0x0E0+0x80), TAT.hpp:2137/2491/8580 (§4#8,§6b) | **CONFIRMED (live) / UNVERIFIED (header lines)** | Live poke readback 2→1 @0x160 CONFIRMED (A10). Bytecode shows `ByteConst Value=1` gate ✓ but receiver/function names are **not decoded** in the txt dump (EX_CallMath operands unnamed) and the `LoadStreamLevel` soft-path string does not appear in `ftue/…bytecode.txt` — header offsets + target path need the json/HeaderDump read REPORT cites. |
| A36 | Live registry 7429 ptrs; 28 absent (F9) (§4#10) | **CONFIRMED** | `fname_s225.json census.distinct_class_ptrs=7429`, `live_classes_absent_count=28` (list identical in F9 `fname_s205.log`). Note REPORT attributes 28 to F9; D2E3 independently shows the same 28. |
| A37 | 107 World packages, 3 mission maps (§4#11) | **CONFIRMED / UNVERIFIED split** | Census `World total=107` ✓. "3 mission maps" enumeration absent from dump2 — UNVERIFIED. |
| A38 | `DefaultLootSlotSize [1,1,3]` ini:652-654 (§4#13) | **UNVERIFIED** | Ini/header lines not read in this review; oracle rows ORA-P25-0/1/2 carry ue=1/1/3 statically. No live read in dump2. |
| A39 | Media 15 `.mp4`, `videos.json` 15/15 (§4#14) | **CONFIRMED** | `game/data/generated/videos.json` len=15; missing107.md lists 15 loose paths. |
| A40 | "Contradictions: 0 proven" (§4) | **UNVERIFIED (as stated)** | Turret delta is cross-object (A32) ✓, but A11 (waypoint 6-vs-7 in one file), A34 (REPORT's own Godot pair vs generated file) and A18 are dump-internal contradictions REPORT does not record. Global zero cannot stand unqualified. |
| A41 | Ghidra unusable: find empty, `/tmp/tat2_re_tools` absent (§5) | **CONFIRMED (dir)** | `ls /tmp/tat2_re_tools` → No such file. Full `find DoorProject*` not re-run under live gate. |
| A42 | D2E1 root cause `steam.exe` wrapper pid (§1) | **CONFIRMED** | `run_D2E1.log` line: `184546 … c:\windows\system32\steam.exe …TAT-Win64-Shipping.exe`; all settle tries rc=1. |
| A43 | §7 one-command rerun (`LABEL=D2E8 … census_s242 … TELEPORT_NEAREST 212`) | **REFUTED (as written)** | D2E8 dir contains **no** `census_s242` (s242 is D2E6's snapshot; D2E8 snap was ftuepoke_45 only), `212::BP_LootActor_Minor` pattern is D2E7's (208), and paths point at nonexistent D2E8 files. Example command cannot reproduce anything; driver itself exists at HEAD. |
| A44 | Rung1 "2/3 mission maps" (§2) | **UNVERIFIED (arithmetic)** | Guildhall (D2E3) proven; F9-Elway rests on briefing/label (no `actors_s205.json` exists — identity by FIND/GU only); D2E6 unresolved (A6). Distinct-map count is 1 proven + 2 asserted. FTUE_P non-entry CONFIRMED (no run shows it). |

## 4. Value harvest for Lane O (oracle still lacks a live read)

Oracle state at review time: **252 rows, all `oracle_result=UNRUN`**
(`docs/loop/cycle4_correctness/oracle_claims.jsonl`). Every value below is a
**named numeric read already present in dump2 files** with no live result
attached in the oracle table. Live-read rows (H1–H18) feed the Lane O live
pilot directly; offline-TatDump rows (H19–H25) are **not live reads** — they
feed producer tickets, listed separately so they cannot be mistaken for pilot evidence.

| # | Object | Field | Value | Source file |
|---|---|---|---|---|
| H1 | `TATSecurityTurret` native CDO `0x7fffde9c08e0` | `_fireRate` | **0.5** (oracle ORA-L5N expects native≠BP-CDO) | `D2E3/gucensus_s225.json probes` (also D2E2/D2E6/F9 identical) |
| H2 | same native CDO | `_targetLeadingAmount` | **0.5** (≠ BP 0.33; no oracle row for native object) | same |
| H3 | same native CDO | `_targetDistanceUncertainty` | **0.0** (no oracle row) | same |
| H4 | BP turret travelled instances (×7, e.g. `0x68ddf020`) | `_fireRate` | **1.0** (oracle ORA-P10base is CDO-specific; instances ≠ CDO — flag) | `D2E3/gucensus_s225.json probes` |
| H5 | same BP instances | `_targetLeadingAmount` | **0.33000001311302185** (oracle ORA-P12-_targetLeadingAmount ue=0.33) | same |
| H6 | same BP instances | `_targetDistanceUncertainty` | **0.5** (no oracle row) | same |
| H7 | `TATAISense_Hearing` instances (CDO-range + mission) | `SpeedOfSoundSq` | **0.0** (oracle ORA-L6) — reconfirmed: D2E3 42/42 rows, D2E6 50/50, D2E2/D2E10 all rows | `series_*.jsonl` + `gucensus probes` |
| H8 | `UTATSaveGame` live instance `0x1503bb00` | `FtueState` @ `+0x160` | **2 → 1** (vm_writev=1) (no oracle FTUE row) | `D2E10/ftuepoke_45.json` |
| H9 | `StateTreeAIComponent` (Guildhall) | `run` state | **0 = ticking**, 504 rows / 24 objs (no oracle StateTree row) | `D2E3/series_s225.jsonl` |
| H10 | `StateTreeAIComponent` (D2E6 mission + F9) | `run` state | **0**, 550 rows / 22 objs each | `D2E6/series_s242.jsonl`, `huntF/F9/series_s205.jsonl` |
| H11 | `StateTreeComponent`+AI (Den) | `run` state | **4 only**, 0 ticking rows, 5 objs | `D2E2/D2E4/D2E5/D2E10/D2E12 series_*.jsonl` |
| H12 | `TATAISense_Hearing` mission instance | `queue_max` | **4** (CDO-range obj: 0) (no oracle row) | `D2E3/D2E6 series_*.jsonl` |
| H13 | `BP_EscapePoint_C` `0x57d1b270` (Guildhall) | `rel_loc` / yaw | **[3132.7, −1054.57, 1261.69] cm**, yaw −90° (no oracle row; cf. A34) | `D2E3/actors_s225.json` |
| H14 | player pawn `BP_Player_Thief_Spider_C` | spawn `loc` | Den **[555.16, 27301.22, 4102.83]** (×4 runs); mission origin **[3491.91, 12346.93, 980.56]** (D2E6/D2E7) (no oracle loc row) | `playerpos_*.json`, `teleport*.json loc_before` |
| H15 | player root (raw write) | `vm_writev_returned` / persistence | **24 bytes**; immediate+after == target; snap-back ≤43 s (no oracle row) | `D2E4/D2E7 teleport*.json` |
| H16 | Actor root probe | sane roots /300 | **`0x1C0`: 191** vs `0x1B8`: 0 (no oracle row) | every `actors_*.json root_off_probe` |
| H17 | live class registry (Guildhall) | cardinality vector | GU **146423**, distinct ptrs **7429**, UClasses **6279**, absent-from-headers **28** (no oracle row) | `D2E3/fname_s225.json census`, `census_s225.json` |
| H18 | FTUE overlay actors (Den) | fairy/waypoint counts | fairy **1**, waypoints **6** (by_class_top says 7 — A11) (no oracle row) | `D2E10/actors_s190.json` (+D2E12) |

Offline TatDump reads (producer feed, **not** live pilot evidence):

| # | Object | Field | Value | Source file |
|---|---|---|---|---|
| H19 | `BP_PhysicalCloth_C:TarpMesh` component | `PrimaryComponentTick.TickInterval` (+group) | **0.04** (TG_PostPhysics) (no oracle cloth row) | `probe/TAT_Content_ClothSimulation_BP_PhysicalCloth.json` |
| H20 | same TarpMesh component | `SkeletalMesh` / `bResetAfterTeleport` | **SKM_TarpA** / false | same |
| H21 | `SKM_TarpA:ChaosClothConfig` | `CollisionThickness` / `SelfCollisionThickness` / `bUseGeodesicDistance` | **0.0 / 1.0 / false** | `probe/TAT_Content_ClothSimulation_SKM_TarpA.json` |
| H22 | `SKM_TarpA:ChaosClothSharedSimConfig` | `MaxIterationCount` | **1** | same |
| H23 | `C_Ranking_EscapeOrderBonus` (CurveFloat) | `FloatCurve.Keys` | **(0,100) (1,50) (2,25) (3,15)** (no oracle row) | `probe/TAT_Content_Matchmaking_Ranking_C_Ranking_EscapeOrderBonus.json` |
| H24 | `Default__BP_CameraModifier_VelocityFOV_C` | `FOVBoostSettings.VelocityMin` | **350.0** (no oracle FOV-boost row; ORA-P23 is FP-FOV 85, different field) | `probe/TAT_Content_Camera_BP_CameraModifier_VelocityFOV.json` |
| H25 | `BP_ThievesDenFTUELoader_C` bytecode | gate constant | `ByteConst **1**` passed to equality vs `GetFtueState()` (function names undecoded in txt; soft-path target string absent from dump — needs json decode) | `ftue/TAT_Content_Gameplay_Tutorial_BP_ThievesDenFTUELoader.bytecode.txt` |

Explicitly **not** harvested (no live read in dump2, oracle rows stay UNRUN):
DT row values (Hearing/Loot — residency only, A28/A29), AIC guard CDO fields
(ORA-P06/C2-01-051/C2-06-8 — no AIC probe in any dump2 file), turret
`MaxAge/LoseSightRadius/_swivel*/_difficulty*Map` and projectile `MaxSpeed`
(only 3 turret fields were probed), player CDO movement fields
(ORA-P16/P19/P20/P21/P22 — pawn located, fields unread).

## 5. BLOCKERs / caveats

- **D2E13 truncated**: no cleanup proof, no `uelog.txt`, no census — any
  "every run" claim must exclude it until re-run or log recovery. REPORT §1/§8 silence on D2E12/D2E13 should be corrected at next REPORT touch.
- **Waypoint 6-vs-7** (A11) and **Den poll-row conflation** (A18) are in-file
  contradictions REPORT repeats uncritically; Lane O pilot should recount
  from `actors` lists, never `by_class_top`.
- Prompt strings (A13) and FTUE soft-path target (A35/H25) need an OCR/decode
  artifact before they can be cited as machine evidence.
- This review ran strictly read-only against a live gate host (PID 315851);
  pak re-hash (A19) and full `find DoorProject*` (A41) deliberately not re-run.
