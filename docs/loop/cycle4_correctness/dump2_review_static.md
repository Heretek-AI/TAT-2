# dump2 STATIC review — Depth-1 lead B (Cycle 4)

Branch/HEAD context: review of `$DUMP2DIR/` (`static_gaps.json`,
`missing107.md`, `unparsed86.md`, `gen.py`) against live repo
`<repo>`. Read-only: no edits to code, no Godot, no Steam
launch, no re-extraction, no `make normalize`. Gate PID 315851 live — light
reads + offline `python3 json` queries only. Steam pak not mounted/queried.

Ground-truth files cited: `extracted/census.json` (`schema tat2.census/1`),
`extracted/filelist.txt` (22,005 lines), `docs/loop/cycle_3/hunt/laneA_static_census.md`,
`tools/tat-extract/Exporter.cs`, `tools/parse_*.py` (30 files),
`game/data/generated/`, `game/src/`, probe dumps `$DUMP2DIR/probe/*.json` (38).

## 1. Headline reconciliation (machine-counted)

All counts below recomputed this run with `python3` on `extracted/census.json`
and `$DUMP2DIR/static_gaps.json` verbatim.

| Claim | dump2 / Lane A | Recomputed | Verdict |
|---|---|---|---|
| Packages total | 12,560 (`laneA_static_census.md:93`, `missing107.md:3`) | `extracted/census.json: total_packages=12560`, `sum(classes.total)=12560` | **CONFIRMED** |
| Dumped | 12,453 (`laneA…:93`) | `dumped_packages=12453`, `sum(classes.dumped)=12453` | **CONFIRMED** |
| Missing 107 | 107 (`laneA…:93-94`, `static_gaps.json:missing107`) | `len(census.missing)=107`, `len(sg.missing107)=107`, set-equal `(package,class,is_test)` diff=0/0 | **CONFIRMED** |
| Classes | 132 (`laneA…:59-60`) | `len(census.classes)=132` | **CONFIRMED** |
| missing_non_test | 45 (`missing107.md:3`, `laneA…:93-94`) | `sum(not is_test)=45`, `is_test=62`; gen.py TEST-ONLY=63 includes `BP_PerfTest_Camera` (is_test=false) → 62+1=63 | **CONFIRMED** (with that 1 reclass, see §2.7) |
| Unparsed 86 classes | 86 (`unparsed86.md:3`, `laneA…:227-228`) | Recomputed: class ∉ concat(30×`tools/parse_*.py`) AND `dumped>0` → 86; `sg.unparsed86` class set identical, diff=∅ | **CONFIRMED** |
| Unparsed pkgs | 3,439 dumped (`laneA…:228`, `unparsed86.md:3`) | `sum(dumped)=3439`, `sum(total)=3464` (25 undumped incl. MediaPlayer 2) | **CONFIRMED** |
| Parsed-but-unconsumed 17 / 1,694 | 17 / 1,694 (`laneA…:274-276`) | Recomputed: in concat ∧ dumped>0 ∧ ∉ concat(`game/src/**/*.gd`) → 17 / 1,694 (list in §1.1) | **CONFIRMED** (substring semantics UNVERIFIED, as Lane A states) |
| Per-class total/dumped in unparsed86 | — | 0 mismatches vs `census.classes[cls]` for all 86 | **CONFIRMED** |
| missing107 disposition split | TEST 63 / MEDIA 18 / EDITOR 15 / CONSUMED-VIA-OTHER 9 / REAL 2 (`missing107.md:5`) | Counter identical | **REFUTED as semantics, CONFIRMED as arithmetic** — see §2 failures (MEDIA “SIDECANNEL” typo is gen.py’s, propagated) |
| unparsed86 disposition split | NEEDS 37 / UNV 17 / GENERIC 8 / NOT 24 (`unparsed86.md:5`) | Counter identical; 8 GENERIC list matches gen.py:144-153 | **CONFIRMED arithmetic; 1 semantic REFUTED** (`TATStateTreeTargetingConsiderations`, §2.11), 1 borderline (`MediaPlayer`) |
| Probe coverage | “every probed item OK incl. all 18 media” (`missing107.md:3`) | 38 probe `.json`; 27/107 missing claimed `TatDump probe OK`, 69 `not run`, 11 hard-coded evidence strings (gen.py:107-125) bypass the flag | **UNVERIFIED→PARTIAL** — probe-exists ≠ probe-run-for-that-package in all cases (gen.py fallback `any(stem in p)`, gen.py:92) |

### 1.1 Parsed-but-unconsumed 17 (recomputed, matches Lane A §3.3)

`AkAuxBus, CompositeDataTable, CurveLinearColor, InputMappingContext,
MaterialInstanceConstant (1245), NiagaraSystem (122), ResponseCurve,
SmartObjectDefinition, TATAIStatesSpeedMapping, TATClueSet (43),
TATCompoundClueSet, TATDetectionSettingsAsset (3),
TATHearingStimLoudnessModifiers, TATQuestGraphModule (9),
TATReadableClueVisuals (3), TATUnlockableContentDataAsset, WidgetBlueprint (225)`
= 17 classes / 1,694 dumped. CONFIRMED as substring count; Lane A’s own
caveat (`laneA…:296-298`: renamed outputs `materials.json`/`vfx/systems.json`/
`ui/layouts/**` defeat substring) stands — dump2 does not re-litigate these 17.

## 2. Spot-verification (≥10 named dispositions, file:line each way)

Method: for each, checked (a) dump2 claim in `static_gaps.json`/`missing107.md`/
`unparsed86.md`, (b) live `extracted/json` / `extracted/assets` / `extracted/filelist.txt`,
(c) live producer `tools/parse_*.py`, (d) live consumer `game/src/**` or
`game/data/generated/**`. PASS = all legs agree; FAIL = a leg contradicts.

### 2.1 `BP_CameraModifier_VelocityFOV` → CONSUMED-VIA-OTHER-PATH — **PASS**

- dump2 (`missing107.md:10`): hard-consumed `game/src/player/thief_character.gd:2617-2628`,
  `VelocityMin=350`, `boost=5*pow(clampf((vel-350)/350,0,1),1.5)`; Tables skip `Camera/`.
- Probe: `$DUMP2DIR/probe/TAT_Content_Camera_BP_CameraModifier_VelocityFOV.json`
  exports=2, `Default__…` `FOVBoostSettings.VelocityMin=350.0` (lines 34-35 of probe).
- Live gd: `game/src/player/thief_character.gd:2618` comment cites `UOSECameraModifier_VelocityFOV
  … VelocityMin=350`; `:2625` `5.0 * pow(_fov_t, 1.5)` with `_fov_t=clampf((_vel-350)/350)` at the
  preceding lines (2617-2628 window verified by read). Line drift ≤1 (2617 vs 2618) — cosmetic.
- Producer root cause: `tools/tat-extract/Exporter.cs:183-187` Tables deny-list comments
  (`skip Camera/`, `skip ClothSimulation/`, `skip Matchmaking/`…). `Camera/` not in keep-roots.
- Verdict: PASS. Values are transcribed, not swept — “CONSUMED-VIA-OTHER-PATH” is accurate,
  but note it is a transcription precedent, not a producer (relevant to §2.10).

### 2.2 `BP_PhysicalCloth` → REAL-CONTENT-UNEXTRACTED — **PASS**

- dump2 (`missing107.md:11`): TatDump exports=7, SCS `SKM_TarpA`, `TickInterval 0.04`;
  placements in `BeautifulCorner_Startscreen_P.tatlevel.json`; no gd consumer.
- Probe: `…_BP_PhysicalCloth.json` exports=7 (`BlueprintGeneratedClass`, `SCS_Node`,
  `TarpMesh_GEN_VARIABLE SkeletalMeshComponent`); grep `SKM_TarpA` lines 169-174,
  `TickInterval: 0.04` line 181. CONFIRMED.
- Generated: `BP_PhysicalCloth` occurs 12× in
  `game/data/generated/levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json`. CONFIRMED.
- gd: `grep -rn PhysicalCloth game/src` → 0 hits. CONFIRMED (no cloth-sim consumer).
- Exporter: `Exporter.cs:184` `skip ClothSimulation/ 7 packages`. CONFIRMED.

### 2.3 `SK_TarpA/B/C` + `SKM_TarpA/B/C` → CONSUMED-VIA-OTHER-PATH — **PASS (skeleton), PASS-WITH-CAVEAT (mesh)**

- dump2 (`missing107.md:12-17`): skeleton rides in `.glb` skin; `SKM_*` exported by meshes stage.
- Assets: `extracted/assets/TAT/Content/ClothSimulation/SKM_Tarp{A,B,C}.glb` exist (ls verified);
  `extracted/filelist.txt:17050` `SK_TarpA.uasset 631` bytes (stub), `:17053` `SKM_TarpA.uasset 196367`.
- Probe `SKM_TarpA`: exports=4 incl. `ChaosClothConfig`. CONFIRMED.
- Caveat (not a FAIL): runtime levels place `SM_Tarp*` statics (dump2 claim); `SKM_Tarp*` glb
  existing ≠ runtime-consumed. Disposition name “CONSUMED-VIA-OTHER-PATH” overstates for SKM:
  mesh is *exported*, not proven *placed*. Skeleton leg is genuinely consumed-via-skin.

### 2.4 `C_Ranking_EscapeOrderBonus` → REAL-CONTENT-UNEXTRACTED — **PASS**

- dump2 (`missing107.md:31`): FloatCurve keys (0,100),(1,50),(2,25),(3,15); only path string
  in `project_settings.json:660`.
- Probe: `…_C_Ranking_EscapeOrderBonus.json` single `CurveFloat` export, `FloatCurve.Keys`
  exactly those four (Time/Value verified). CONFIRMED.
- Generated: `game/data/generated/project_settings.json:660` `"escape_order_bonus_curve":
  "/Game/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus…"` and `:665` raw ini. CONFIRMED.
- Producer: `tools/parse_project_ini.py:922` reads ini key only; `:101` is the schema-doc
  literal, not a curve parse. gd `grep EscapeOrder game/src` → 0. CONFIRMED: curve values
  never parsed. This is the cleanest REAL gap in missing107.

### 2.5 Editor icons (12× `/Game/Editor/**`) → EDITOR-ONLY — **PASS**

- Example `T_TATWeatherManagerIcon` (`missing107.md:18`): filelist YES
  (`extracted/filelist.txt:17153`), asset PNG on disk
  `extracted/assets/Editor/ClassIcons/T_TATWeatherManagerIcon.png`, gd+generated 0 hits (re-grepped).
- Pattern holds for sampled `T_TOW*` icons (PNGs present under `extracted/assets/Editor/ClassIcons/`).
- Note: UltraDynamicSky 3 brushes are bucketed EDITOR-ONLY by gen.py:102 prefix rule — see §2.7 note.

### 2.6 Movies (18×) → MEDIA-SIDECANNEL → **PASS with 1 UNVERIFIED sub-leg**

- dump2 (`missing107.md:32-49`): stub packages, payload loose `.mp4`, 15 mp4, `videos.json` 15 entries.
- Steam tree (read-only `find`, no launch): exactly 15 `.mp4` under
  `~/.steam/.../Thick As Thieves/TAT/Content/Movies/` (IntroCinematic 1 + SplashScreen 1 + Tutorial/FTUE 13),
  list byte-matches gen.py:49-65 `MOVIES`. CONFIRMED.
- `game/data/generated/videos.json` is a list of 15 `{id,source,path,duration_sec}`. CONFIRMED.
- Probe FilePaths: `IntroCutscene_animatic_v2` → `./Movies/IntroCinematic/IntroCutscene_animatic_v2.mp4`
  (verified); players/textures have no FilePath (stub) as claimed. CONFIRMED.
- UNVERIFIED sub-leg: dump2 asserts side-channel “covers” all 18 stubs, but FileMediaSource→mp4
  mapping for the 13 tutorial sources is only probe-asserted per-package in evidence strings;
  two of them (`advanced_change_match_difficulty*`) have consumer_grep 0/0 — mapping unverified
  against `videos.json` ids in this review (needs id-join, §4 R-03).

### 2.7 `BP_PerfTest_Camera` (is_test=false → TEST-ONLY) + TEST-ONLY bucket (63) — **PASS as reclass, FAIL as census fidelity**

- dump2 (`missing107.md:30`): placed only in `*_Perf` tatlevels; exports=7.
- Generated: `game/data/generated/levels/FTUE/FTUE_Perf.tatlevel.json:1` contains
  `BP_PerfTest_Camera_C_0`; sibling `Guildhall_Perf`/`OldManor_Perf` files exist. CONFIRMED.
- Probe exports=7. CONFIRMED.
- Issue: census `is_test` is defined Exporter.cs:1557-1558 (`/Game/Test/` prefix only);
  `BP_PerfTest_Camera` is `/Game/Graphics/Performance/…` → is_test=false correctly in census,
  but dump2 silently reclasses it TEST-ONLY (gen.py:105-107 hard-coded stem). Arithmetic in
  §1 accounts for it (62+1), but a reader comparing `counts.TEST-ONLY=63` to census 62 will
  mis-triangulate. Should have been `TEST-ONLY (reclass, census is_test=false)`. Minor.

### 2.8 `Blank_N` case variant — **PASS**

- dump2 (`missing107.md:54`): census lowercase `textures/` vs filelist `Textures/`.
- Live: `extracted/census.json:229` package `…/textures/Blank_N`;
  `extracted/filelist.txt:20970` `…/Textures/Blank_N.uasset 942`. CONFIRMED — sole filelist miss.

### 2.9 `GameplayAbilityBlueprint` → CONSUMED-GENERIC — **PASS**

- dump2 (`unparsed86.md:25`): `parse_tables.py:5182 rglob GA_*.json` → `abilities_runtime.json`,
  loaded `game_data.gd:21,176`.
- Producer (live lines drifted): `tools/parse_tables.py` GA rglob at ~5182
  (`for jf in (EX / "json").rglob("GA_*.json")`), GE rglob ~5245, schema
  `tat2.abilities_runtime/1` ~5296, write `…/gameplay/abilities_runtime.json` ~5310.
  Line numbers in dump2 are within a few lines of live — acceptable, but gen.py hard-codes them (§3).
- Consumer: `game/src/core/game_data.gd:21` `ABILITIES_RUNTIME_PATH`, `:148` call, `:176`
  `func _load_abilities_runtime`. CONFIRMED.
- Generated exists: `game/data/generated/gameplay/abilities_runtime.json`
  census `{ga_dumps:181, ge_dumps:180, ga:122, ge:170…}`; `rglob GA_*.json`=181 files. CONFIRMED.
  (105 census GA packages ≠ 122 GA records — records are per-CD0-class, not per-package;
  dump2 does not claim 1:1, correctly.)
- Why substring missed it: dump Types are `BlueprintGeneratedClass` (verified on
  `GA_AlertNearbyAllies.json` exports[0].Type). CONFIRMED — Lane A correction is valid.

### 2.10 `Texture2D` → CONSUMED-GENERIC; `OSEGameplayAbilitySet` → NEEDS-PRODUCER — **PASS / PASS**

- Texture2D (`unparsed86.md:87`): Exporter Textures() + `parse_materials.py:1248`
  `EX_ASSETS.rglob('*.png')`. Live: `tools/parse_materials.py:1248-1249` verified;
  `find extracted/assets -name '*.png' | wc -l` = 2550. CONFIRMED.
- AbilitySet (`unparsed86.md:44`): input `AbilitySet_*.json` field `Abilities`;
  consumer cite `thief_character.gd:2281`. Live: `game/src/player/thief_character.gd:2281`
  cites `AbilitySet_Player_Tools.json`; dump `AbilitySet_MapTool.json` single export
  `Type=OSEGameplayAbilitySet`, `Properties.Abilities[]` with `AbilityClass` refs. Verified.
  No producer emits it (`grep OSEGameplayAbilitySet tools/parse_*.py` → 0). PASS.

### 2.11 `TATStateTreeTargetingConsiderations` → NOT-CONSUMED-PROVEN — **FAIL (REFUTED)**

- dump2 (`unparsed86.md:83` + gen.py:290): claims `parse_state_tree.py:1317` sweeps
  `AI/StateTrees/**/*.json` but emits only trees/leaves; targeting inputs skipped;
  `gd grep TargetingConsideration=0`; therefore NOT-CONSUMED (PORT_DECISION shadow).
- Live producer contradicts “emits only trees/leaves”:
  `tools/parse_state_tree.py:945` `build_leaf` collects
  `TargetingConsiderationInput` exports into `{"kind":"targeting_consideration", … "inputs":[…]}`;
  `_run` (~1317) appends leaves; output `game/data/generated/gameplay/guard_behavior.json`
  contains `"targeting_considerations": 9` (`:169` stats, `:47268` array). Re-grepped live.
- Dump inputs verified: `DA_TargetingConsideration_UnconciousNPC.json` exports include
  `…Input_Distance {MaxDistance}`, `…Input_IsAttitude {TargetAttitude}`,
  `…Input_MatchesTagQuery {TagQuery}` — exactly the fields dump2 cites as “skipped”.
  They are NOT skipped by the producer; they are emitted.
- Consumer leg: `grep targeting_consideration game/src` → 0 in interpreter/tree_model;
  `guard_behavior.json` is loaded (`tree_model.gd:82 DEFAULT_PATH`), but no gd code
  reads the `targeting_considerations` array. So correct disposition is
  **CONSUMED-UNVERIFIED (parsed, not consumed by interpreter)** — i.e. it belongs with the
  Lane-A 17 parsed-but-unconsumed pattern, NOT in NOT-CONSUMED-PROVEN.
- dump2’s own gen.py:290 note admits “close NEEDS borderline” — review finds it is not
  even NEEDS; it is parsed. **Disposition REFUTED.** Counts impact: NOT 24→23, UNV 17→18
  if corrected (NEEDS stays 37).

### 2.12 `AkAcousticTexture` → CONSUMED-UNVERIFIED — **PASS**

- dump2 (`unparsed86.md:11`): Exporter audio-meta writes; `parse_wwise.py:1101` consumes refs;
  AT_* payloads not glob-read.
- Live: `tools/parse_wwise.py:1101` `texture_ref = …AcousticTexture…AssetPathName` verified;
  `extracted/audio-meta/Audio/Textures/AT_*.json` 8 files present; dump
  `AT_Wood_Wall.json` Type=`AkAcousticTexture`. `grep Textures tools/parse_wwise.py
  tools/parse_audio_control.py` → no AT glob. PASS. (Exporter.cs:717 claim: live
  `Audio()` Ak-filter is at ~717-725 — verified substring, line ±few.)

### 2.13 `OSEVoiceOverLine` (88) → NOT-CONSUMED-PROVEN — **PASS**

- dump2 (`unparsed86.md:54`): dumps unread; reach port as `Play_VO_*` via
  `audio_wwise.gd:765 vo_index, :1195 _build_vo_index`.
- Live: `tools/parse_wwise.py:157` `VO_PREFIX = "Play_VO_"` (verified at :157);
  `game/src/core/audio_wwise.gd:765 func vo_index()`, `:1195 func _build_vo_index()` verified.
  (dump2 path `game/src/audio/audio_wwise.gd` in gen.py:287 is wrong — live path is
  `game/src/core/audio_wwise.gd`; cosmetic, noted in §3.)
- `grep OSEVoiceOverLine tools/parse_*.py game/src` → 0. PASS.

### 2.14spot summary

Spot-checked 12 disposition groups (2.1–2.13 minus merges): **11 PASS, 1 FAIL**
(`TATStateTreeTargetingConsiderations`), plus 2 caveats (SKM “consumed” overstatement §2.3;
Perf reclass labelling §2.7) and 1 UNVERIFIED sub-leg (tutorial mp4 id-join §2.6).
`MediaPlayer` (unparsed86 NOT-CONSUMED, 1 dumped `MP_MissionBriefing {PlayerGuid}` verified)
is PASS as NOT-CONSUMED for the *dumped* stub, but note the same class name carries 2
MEDIA-SIDECANNEL missing stubs — dump2 splits correctly by dumped>0 vs missing; no action.

## 3. `gen.py` audit (`$DUMP2DIR/gen.py`, 449 lines)

What it generates, from what:
- Inputs: `extracted/census.json` (gen.py:8), `extracted/filelist.txt` (:9),
  `$DUMP2DIR/probe/*.json` (:10, :41), `tools/parse_*.py` concat (:140-143),
  live `rg` sweeps over `game/data/generated` + `game/src` (:13-18, :78-79),
  `asset_glob` over `extracted/assets/**` (:31-36), `extracted/json` Type-file counts (:354).
- Outputs: `static_gaps.json` (:398-407), `missing107.md` (:422), `unparsed86.md` (:440).
  Asserts on 86 / disposition counters (:335, :366-382) — good fail-closed behaviour.
- Disposition logic is **not derived** for most classes: three hand-built sets
  `GEN` (:144), `UNV` (:154), `NOT` (:173), `NEED` (:199) + hard-coded evidence dicts
  `EV` (:241) / `NEEDNOTE` (:292) + stem special-cases (:105-125). The machine part is
  only: census membership, substring-absence, rg consumer counts, asset existence,
  probe-file presence, Type-file counts. Everything semantic is a literal in the file.

Reproducibility verdict: **NOT reproducible as a future-proof generator; reproducible
only as a frozen snapshot on this exact tree.** Rot risks, in severity order:

1. **Hard-coded absolute paths** `ROOT="<repo>"`, `OUT="$TMPD/dump2"`
   (gen.py:6-7). Any other checkout/user breaks it; evidence strings embed the absolute
   ROOT (e.g. SKM glb paths in missing107) — machine-local leak in output.
2. **Hard-coded line numbers** throughout EV/NEEDNOTE (e.g. `parse_tables.py:5182`,
   `game_data.gd:21,176`, `level_loader.gd:70,10753` — live is :10820, drift already).
   Any producer edit silently falsifies evidence; assert does not check them.
3. **Hard-coded counts in prose**: “2550 png” (:242), “2065 glb” (:249), “22005 lines”,
   “15 mp4” (:410), pak sha256 dict (:383-389, correct today vs Lane A §1 but frozen).
   Verified true today (2550/2065/22005/15 re-counted); will rot on next extract.
4. **Hand sets with typos patched by discard**: `NEED` contains `"TATPITCHOffsetConfig"`,
   `"TATLocATIONLAG".upper()`, then `NEED.discard("TATLocATIONLAG")` (:220-221, :240) and
   disp falls back to `cls == "TATPitchOffsetConfig"` (:346). Works today; proves the sets
   were edited-by-error. A new unparsed class hits `assert disp != "?"` (:349) — fail-closed, good.
5. **Probe-presence heuristic** `any(stem in p for p in probe)` (:92): substring match on
   file stems → false “probe OK” for stem-prefix collisions (e.g. `SM_Shape_Cube` ⊂
   `SM_Shape_Cube_1M` probe name). Today the two claimed-OK test items do have exact probes,
   but the heuristic is unsound. 27 claimed-OK vs 38 probe files: 11 hard-coded evidence
   strings (:107-125) claim probe results without consulting `probe` at all.
6. **Typo propagated to output**: `MEDIA-SIDECANNEL` (gen.py:99) misspells SIDEC…/CHANNEL;
   appears in both .md and .json counts. Cosmetic but now load-bearing (consumers grep it).
7. **`rg` dependency + truncated lists**: `rg_files(limit=3)` (:13) silently caps examples;
   consumer counts are full (`len(fs)`) but file lists truncate — evidence “3 file(s) […]”
   with count 31 (e.g. GB_Floor_6x6) is misleading in .md rendering.
8. **No idempotence guard on OUT**: overwrites the three outputs unconditionally; no
   `--check` mode to detect drift vs committed copy (there is no committed copy — outputs
   live only in /tmp; this review is the first durable record).

Net: gen.py is an honest *snapshot script* with fail-closed count asserts, but its
evidence layer is prose literals. Treat dispositions as reviewed claims (this file),
not as generated truth. Do not re-run gen.py to “refresh” without re-auditing §2.

## 4. RE queue — still-open static questions (do NOT run now)

Each item: question → closer (exact Steam-build asset/query) → why static-only cannot close it.
“Closer” paths are in the shipped build at
`$HOME/.steam/steam/steamapps/common/Thick As Thieves/` (pak `TAT/Content/Paks/pakchunk0-Windows.*`,
sha256 in `static_gaps.json:pak_sha256` / Lane A §1) unless noted extracted-side.
Offline-capable (TatDump on existing `extracted/` data) vs live-required (needs running game /
Ghidra native body) marked. **None run in this review.**

### 4.1 Missing107 residuals (2 REAL + caveats)

| ID | Question | Closer (exact) | Mode |
|---|---|---|---|
| R-01 | `C_Ranking_EscapeOrderBonus` curve (0,100)(1,50)(2,25)(3,15): is it consumed at runtime, and interpolated how (step vs linear)? Static shows path-only in `project_settings.json:660`, no gd/producer parse. | TatDump (offline) `TAT/Content/Matchmaking/Ranking/C_Ranking_EscapeOrderBonus.uasset` → FloatCurve (already in probe, keys verified §2.4); then Ghidra/native scoring consumer in `ThickAsThieves-Win64-Shipping.exe` referencing `UCurveFloat` + ini `EscapeOrderBonus` (`TAT/Config/*.ini` in pak VFS, filelist `TAT/Config/`). | offline dump done; interp law = live/Ghidra |
| R-02 | `BP_PhysicalCloth` Chaos cloth: does shipped runtime simulate tarps, or are placements cosmetic with `Ticks`? No gd cloth consumer. | TatDump (offline) `TAT/Content/ClothSimulation/BP_PhysicalCloth.uasset` (probe exports=7, §2.2) + `SKM_TarpA.uasset` ChaosClothConfig (probe exports=4); closer for runtime truth = live Steam run on `Menus/MainMenu/BeautifulCorner_Startscreen_P` observing tarp motion (later step, GPU-serialised). | offline partial; live for behaviour |
| R-03 | Media id-join: do all 13 tutorial FileMediaSources map 1:1 to `videos.json` ids / 15 mp4? Two sources have 0 consumers (§2.6). | Offline join: probe FilePaths (`$DUMP2DIR/probe/TAT_Content_Movies_*.json`) × `game/data/generated/videos.json` × `find …/Movies -name '*.mp4'` (15 verified). No Steam launch needed. | offline |
| R-04 | SKM_Tarp “consumed” caveat (§2.3): are `SKM_*` ever placed, or only `SM_Tarp*` statics? | Offline: `rg SKM_Tarp game/data/generated/levels` (dump2 claims 0 files) + TatDump `BP_PhysicalCloth` SCS (done). Live only if placement exists. | offline |

### 4.2 Unparsed86 — NEEDS-PRODUCER (37): each needs a producer, not an RE dump

These are **not** RE questions — dumps exist on disk (`extracted/json/…`, Type-files counted
in unparsed86.md). Closer for each is “write producer `tools/parse_*.py` reading the named
dump field → generated JSON → gd consumer”, per the Evidence column. Listed compactly;
full input-field/consumer sketch is in `unparsed86.md` Evidence + gen.py NEEDNOTE (audited §3,
line numbers may have drifted — re-grep before use):

`AimOffsetBlendSpace, AnimBlueprint (50), BehaviorTree (BT_WaitInfinite), BlackboardData,
BlendSpace (8), BlendSpace1D (5), EnvQuery (13), InteractMontageMappingAsset (4),
OSEGameplayAbilitySet (39), OSEGameplayEffectSet (11), OSELedgeAnimSet (4), OSEMantleAnimSet (7),
OSEPingSystemInfoAsset, OSERadialSettingsAsset, OSESyncedAnimationDataAsset (10),
SyncedAnimationCharacterMontagesAsset (4), TATAICombatCombosAsset, TATAlertnessSettingsAsset,
TATAnimSetMapping (6), TATAnimSetTagTriggerSet, TATCameraBobConfig, TATCameraDipConfig,
TATCharacterAnimationMappingAsset (4), TATEscalationDataAsset (4), TATLocationLagConfig,
TATMapSpriteDataAsset, TATMatchQuestDescription (2), TATPeriodicChirpEmitterToolSettings (2),
TATPitchOffsetConfig, TATPlayerGlobalMaterialParameterConfig, TATPostMatchFeedbackTipDataAsset,
TATRotationLagConfig, TATTransientMapActorDataAsset, TATTutorialScript (7),
TATUIColorsData, UtilityBehaviorSet, UtilityStateEvaluator` = 37.

RE-relevant sub-question for the anim subset (AnimBlueprint/BlendSpace*/AimOffset,
148 pkgs): blend-graph semantics (SampleData/BlendParameters) cannot be validated statically
beyond field presence — closer = live Steam anim capture or Ghidra `UBlendSpace` evaluation
in `ThickAsThieves-Win64-Shipping.exe`. Producer can still be written from dumps; fidelity
of blending is the open RE leg.

### 4.3 Unparsed86 — CONSUMED-UNVERIFIED (17) + 1 reclass

Each needs a *semantic* closer: does the generic/baked path actually deliver the values?
Closer asset/query per class (dump path in `extracted/json/…` unless prefixed):

| ID | Class | Question | Closer |
|---|---|---|---|
| R-05 | `AkAcousticTexture` (8) | AT_* curve payloads (transmission loss curves) — glob-read anywhere? (§2.12: no) | Offline: TatDump `Audio/Textures/AT_*.uasset` (8) vs `extracted/audio-meta/Audio/Textures/AT_*.json`; live/Ghidra: Wwise acoustic-texture evaluation in exe if curves are runtime-applied. |
| R-06 | `BP_ToolAbilitySettings_C` | Fields emitted by parse_tables BP sweeps? (grep=0) | Offline: dump `Gameplay/Tools/PrimaryTools/DA_StandardToolSettings.json` (example in unparsed86) — read fields statically; no RE needed. |
| R-07 | `EnhancedAbilityInputActionsAsset`, `OSECharacterInputActionsAsset` | Bindings swept by `parse_input.py:309` rglob but not emitted? | Offline: `Gameplay/Input/DA_EnhancedAbilityInputActions.json`, `DA_CharacterInputActions.json` vs `game/data/generated/input_actions.json` (DA_ hits=0 per dump2 — re-grep). |
| R-08 | `FoliageType_InstancedStaticMesh` (40) | FoliageType JSON unread; meshes exported via SM_ — placement density lost? | Offline: `extracted/json/ThirdParty/Stylized_forest_2/Mesh/Trees/SM_sf2_*_FoliageType.json`. |
| R-09 | `FontFace` (64) | JSON metadata unread; `.ufont`→`.ttf` path (`parse_tables.py:4900`) — glyph coverage loss? | Offline: `Art/UI/Fonts/*.json` (e.g. `Vision-Regular.json` Type=FontFace verified) vs `extracted/raw/*.ufont`. |
| R-10 | `LandscapeLayerInfoObject` (11) | Hardcoded `LANDSCAPE_LAYER_TEX` (`level_loader.gd:70`, use live :10820) vs JSON values — transcription exact? | Offline: `MaterialLibrary/Environment/MasterMaterials/Landscape/*_LayerInfo.json` (11) vs gd dict. No RE. |
| R-11 | `MaterialFunctionInstance` (40), `MFMLayerBlendInstance` (8), `MFLayerInstance` (249) | Params only via MIC CachedExpressionData bake (`parse_materials.py:357,746`) — bake complete? | Offline: dumps under `MaterialLibrary/…/ML*.json` vs `game/data/generated/materials.json` CachedExpressionData. |
| R-12 | `MaterialParameterCollection` (8) | MPC runtime values set by BPs in UE; no gd consumer — stealth-visibility loss? | `MaterialLibrary/Utility/MPC_PlayerStealth.json` (example); closer = Ghidra/native MPC consumer in exe or live dump of BP setting MPC values. **RE/native.** |
| R-13 | `NiagaraEffectType` (13), `NiagaraParameterCollection` (8) | NET_/NPC_ fields not emitted by NS_-only sweep (`parse_vfx.py:511`) | Offline: `Gameplay/Loot/Actors/NET_*.json`, `ThirdParty/SignalFlaresFX/FX/NPC_*.json` vs `vfx/systems.json`. |
| R-14 | `TATCharactersMetadata` | Transcribed values exact vs DA? (§2: gd cites at thief_character.gd:6,9,511,520,4290 — verified) | Offline: `Character/Player/DA_CharactersMetadata.json` vs gd literals. No RE. |
| R-15 | `TATSceneAsset` (51), `TATSceneSetAsset` (8) | SC_/SS_ `Variants` field unread by `write_scene_variants` (SV_-only)? | Offline: `Maps/Templates/Scenes/SC_*.json`/`SS_*.json` vs `scene_variants.json`. |
| R-16 | `TATSpawnDataAsset` (4) | `DA_*_SpawnData` under Maps unread (parse_spawners globs DA_SpawnBucket_* only)? | Offline: `Maps/*/DA_*_SpawnData.json`. |
| R-17 | **`TATStateTreeTargetingConsiderations` (9) — RECLASS from NOT-CONSUMED** | Parsed (`guard_behavior.json:47268`, 9 consideratons) but interpreter never reads them (§2.11). True question: should interpreter score MaxDistance/TargetAttitude/TagQuery? | Offline Ghidra-free: `guard_behavior.json` targeting array (live) + guard_ai FSM. Behavioural closer = Ghidra StateTree targeting evaluation in exe (native body) — **RE item**. |

### 4.4 NOT-CONSUMED-PROVEN (24) — no RE queue, confirm-only

`AnimCurveCompressionSettings, CurveLinearColorAtlas, LandscapeGrassType, LevelSequence (3),
MapBuildDataRegistry, MaterialFunction (115), MaterialFunctionMaterialLayer (11),
MaterialFunctionMaterialLayerBlend (7), MediaPlayer (dumped MP_MissionBriefing),
OSEConditionalVoiceLineDataAsset, OSEGameplayTagVOLineDataAsset, OSEVoiceOverBucket,
OSEVoiceOverConversation, OSEVoiceOverLine (88), OSEVoiceOverTriggers, ParticleSystem,
RuntimeVirtualTexture, SubsurfaceProfile, TATSignificanceBasedTickConfig,
TextureRenderTarget2D/Cube, UserDefinedEnum/Struct, TATStateTreeTargetingConsiderations*`
(*reclassed R-17). Spot-verified NOT legs: MaterialFunction excluded
`parse_materials.py:357 MATERIAL_TYPES` (live verified, sample dump Type=MaterialFunction);
OSEVoiceOverLine via Play_VO_ path (§2.13). No closer sought unless a consumer appears;
MaterialFunction graph reconstruction would be a producer project, not RE.

### 4.5 Queue size

Open RE/offline tickets: **R-01…R-17 above, of which true RE/native/live = R-01 (interp law),
R-02 (behaviour), R-05 (Wwise runtime, if curves applied), R-12 (MPC native), R-17 (ST scoring),
+ anim-blend fidelity (§4.2 note) = 6 RE-grade items**; remainder are offline static joins/producer
work. NEEDS-PRODUCER 37 are producer tickets, not RE. Total tracked open questions = 37 + 18
(17 UNV + R-17) + 2 REAL + R-03/R-04 caveats = **59**, RE-grade subset **6**.

## 5. Blockers / hygiene

- No BLOCKER for this review. Gate PID 315851 untouched (no Godot/Steam launched).
- `static_gaps.json` pak sha256 values match Lane A §1 table (verified by eye vs
  `laneA_static_census.md:29-33`); not re-hashed this run (would touch Steam paks read-only —
  allowed but unnecessary; marked UNVERIFIED-live, CONFIRMED-vs-LaneA).
- Line-number drift in dump2 evidence is ±few lines on all sampled items except
  `level_loader.gd:10753`→live `:10820` and `audio_wwise.gd` path prefix (gen.py:287).
  Recommend any future gen.py outputs cite symbol names, not lines.
- `MEDIA-SIDECANNEL` typo and `BP_PerfTest_Camera` silent reclass should be corrected
  in any superseding artefact; counts in §1 already account for both.

## Verdict

dump2’s **inventory arithmetic is fully CONFIRMED** (107/86/3439/17 all recompute exact).
**Dispositions: 11/12 spot-groups PASS, 1 REFUTED** (`TATStateTreeTargetingConsiderations`:
parsed-but-unconsumed, not NOT-CONSUMED). gen.py is a frozen snapshot, not a durable
generator (§3). RE queue = 17 tickets (6 RE-grade); NEEDS-PRODUCER 37 remain producer work.
