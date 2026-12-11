# Verification V6 — parsers + gates + build + security (fresh, authored NONE)

- **Audited HEAD:** `4acab3c2` (all three audits briefed there). **Verifier HEAD:**
  `7497e52f` (= `4acab3c2` + 1 dump2-only commit); the working tree carries a
  large **uncommitted fix lane** (37 files, incl. `parse_tables/parse_contracts/
  parse_interactables/parse_loot/parse_clues/parse_materials/parse_quests.py`,
  `Exporter.cs`, `Makefile`, `.gitignore`, `perf_profile.gd`, gate runners).
  Verdicts below are against **committed `4acab3c2`** (`git show 4acab3c2:<path>`
  + gitignored on-disk generated data, which predates the fix lane). Where the
  dirty tree already fixes an item it is marked **FIXED-DIRTY** (fix exists
  uncommitted; not a refutation of the audit). No Godot runs; no subagents;
  dirty files preserved.
- **Verdict key:** PROVEN = finding reproduced at `4acab3c2` by independent
  recount/read · REFUTED = claim false at `4acab3c2` · PARTIAL = mechanism
  proven, scope/count/wording wrong · FIXED-DIRTY = proven at `4acab3c2` and
  the fix lane (uncommitted) already addresses it.

## Parsers (audit_parsers.md) — 103 NEW + REF rows

### Headline recounts (independent, this verifier)

| Check | Result |
|---|---|
| GA dumps `extracted/json/**/GA_*.json` | 181 ✓ (audit 181) |
| GE dumps | 180 ✓ |
| Emitted `abilities_runtime.json` census | `{ga_dumps:181, ge_dumps:180, ga:122, ge:170, ga_with_tags:86}` — `throw_event_tag`/`tool_usage_tag` nonzero = **0/122** ✓ |
| CDO dict-tags | `GA_FirecrackerTool_Aim_Primary_C` CDO `ThrowEventTag={'TagName':'Tool.Projectile.Event.Primary'}`; CDO-wide: **0 str tags, 14 dict tags** (6 Throw + 8 ToolUsage incl. `None`-named) ✓ A1-L1-01 site `parse_tables.py:5291` `isinstance(v,str)` gate read at HEAD |
| Contracts Rewards | `DT_Contracts_1_to_16.json` (extracted **and** generated copies): 16 rows, **16/16 Money=1000**; emitted `contracts.json`: `Contract.Main.1 reward_money=0` (source `DT_Missions_ThievesDen_Tutorial`), other 15 = 1000 ✓ A1-L3-01; HEAD comment "carries no Rewards entries" (`parse_contracts.py:352`) false |
| Interactables fields | DT union = **18 fields** ×99 rows (Minor 30 / Major 24 / Quest 45); HEAD `norm_loot_entry` emits **7** ✓; emitted entries carry exactly those 7 keys |
| `IsLargeCarry` | Major true = **5**, Quest true = 3, Minor 0; emitted `interactables.json` `is_large_carry` key count = **0** ✓; **but `loot_actors.json` = 6 true** (5 quest-actor rows + PietyNotQuest…) — see A1-L2-04/05 PARTIAL below |
| `spawn_data` on disk | `spawners.json` keys `[approximations, authored, buckets, civilian_meshes, sources]` — **no `spawn_data`** ✓ A1-L2-01 |
| `scene_links` on disk | `scene_variants.json` = `{count, variants}`, no `scene_links` (scenes/sets 0/0) ✓ A1-L1-06 |
| Blank objectives | generated `quests.json`: **8** `objective_text==""` (audit lists 7; the 8th is `QG_ThievesDen_Intro:21`→node_2) — count off by one, mechanism proven (see A1-L2-08 REF) |
| `{Item}` | `Mission.OldManor.Vault` briefing text contains literal `{Item}`; `CARRIED_UNKNOWN_PLACEHOLDERS` at `parse_quests.py:103-112` carries it, validation `ok` ✓ A1-L2-09 |
| Devices | `devices_total=2095` (903/1164/26/2) ✓ exact |
| Wwise | `counts` incl. `events_total=3544, events_ue_dumps=1296, buses=130, attenuations=23, emitters=90` ✓; emitted event sample keys = `{attenuation,bus,duration_s,id,is_infinite,max_radius_cm,media_count,name,play}` — **no action-type field** ✓ A1-L5-16 collapse |
| VFX | dumps NS=120, NET=13, NPC=8, NE=2 ✓; emitted `system_count=120` ✓ A1-L5-10 |
| Anim | `anims_meta.json` 995 clips, keys `{asset,kind,length,notifies,sections,slots,source_file}` ✓ A1-L5-01 (no Skeleton/root-motion/blend emitted) |
| Materials depth | emitted `materials.json` 1629 entries via parent links: **max depth 11, 10 records >8** (audit said 6 at depth 9–10; same carpet families, count differs by walk) — mechanism PROVEN, census ±4 |
| Weather dropped keys | emitted `weather/*.json` keys = `{camera_wetness,fog,moon,moon_light,postprocess,preset,rain,sky,source,weather_tag,wind}`; `LightningDelay` absent from all emitted presets ✓ (allowlist read at HEAD) |

### Per-ID verdicts — A1-L1 (tables/materials)

| ID | Verdict |
|---|---|
| A1-L1-01 P1 DROP | **PROVEN** (recount above). FIXED-DIRTY (`_tag_value` unwrap). |
| A1-L1-02 P1 DROP/FAILOPEN | **PROVEN** (181→122, 180→170; `if rec:` at HEAD `:5311,5359`; `_scalable` rejects non-`ScalableFloatMagnitude`). FIXED-DIRTY (always-emit + `_assert_ability_census`). Caveat: the dirty census gate would now hard-fail normalize on the *current* dumps (181≠122 pre-regen) — intended fail-closed, but merging it without regenerating `abilities_runtime.json` breaks `make normalize` day one. |
| A1-L1-03 P1 REGEN | **PROVEN** — `Makefile:132` order (tables before materials) + `parse_tables.py:800-812,2379-2395` silent `({}, {})` on missing/non-dict `mesh_materials.json`. FIXED-DIRTY (reorder + comment). |
| A1-L1-04 P1 REGEN | **PROVEN** — unsorted `rglob("*.png")` + `setdefault` (`:1248-1256`), `json.dumps` without `sort_keys` at HEAD `:2039,2239,2255`. FIXED-DIRTY (sorted scans + `sort_keys=True`). |
| A1-L1-05 P2 DROP | **PROVEN (count PARTIAL)** — `depth>8` truncation read; my independent walk finds 10 records >8 (audit 6). |
| A1-L1-06 P2 DRIFT | **PROVEN** (on-disk `scene_links` absent vs producer at HEAD). |
| A1-L1-07 P2 DRIFT | **PROVEN** — empty-filter at HEAD `:1970-1997` drops uncounted; emitted 1629 vs 1637 resolved. |
| A1-L1-08 P2 FAILOPEN | **PROVEN** (code read; `skipped_no_exp` printed only). |
| A1-L1-09 P2 DROP | **PROVEN** (code read; no `tpv_unresolved`/`tsd_miss` counters at HEAD). |
| A1-L1-10 P2 COUNTER | **PROVEN** (code read; `dropped_authored` counted, ungated). |
| A1-L1-11 P2 DROP | **PROVEN** — `DynamicSwitchValues`/`StaticSwitches` needles absent at HEAD (never read). |
| A1-L1-12 P2 DROP | **PROVEN** — HEAD timeline emit reads `FloatTracks` only (`:5039-5115` window); `VectorTracks`/`LinearColorTracks`/`EventTracks`/`bLoop` needles absent from producer. |
| A1-L1-13 P2 DROP | **PROVEN** — HEAD export-level emit (`:308-335`) writes only `{type,name,rows[,entries]}`; `TableNamespace`/`RowStruct`/`ParentTables`/`CurveTableMode` never emitted. |
| A1-L1-14 P2 FAILOPEN | **PROVEN** (code read: `build_level_transforms`/`build_glb_stem_index`/`copy_fonts` failopen legs at HEAD). |
| A1-L1-15 P2 REGEN | **PROVEN** (code read `map_dump_files:1893-1924`: `$TAT_MANIFEST`/Steam path, `is_file()` silent filter). |
| A1-L1-16 P2 COUNTER | **PROVEN** (counters present at HEAD, printed, ungated — needle-verified). |
| A1-L1-17 P2 REGEN | **PROVEN** — unsorted `rglob` scans at HEAD `:298,347,468,816` (first/last-wins). |
| A1-L1-18 P2 COUNTER | **PROVEN** (code read: sidecar writes `:2239,2255` precede the corruption raise `:2274-2279`). |
| A1-L1-19 P2 DRIFT | **PROVEN as stated** (shared `tables/` tree; `--check` scope unverified — audit itself flags not-run; verifier concurs, not run here either). |
| REF rows BC-08/09/12/16, PAR-01/02/04/05/06/09, BC-61, BC-18/R-11/R-09 | **PROVEN as REF** — spot-checked: `grep secret tools/parse_tables.py`=0 at HEAD ✓ (BC-09 producer leg absent); `test_parse_materials.py` vacuous pin exists. Not independently re-litigated (REF by construction). |

### Per-ID verdicts — A1-L2 (gameplay/quests/…)

| ID | Verdict |
|---|---|
| A1-L2-01 P1 REGEN/DRIFT | **PROVEN** (`spawn_data` absent on disk, HEAD producer emits it `:500`). |
| A1-L2-02 P1 FAILOPEN | **PROVEN** — `LocTable` (`:154-160`) silently empty when `en.csv` missing; quests fail-closed counterpart read. FIXED-DIRTY (fail-closed mirror in dirty `parse_clues.py`). |
| A1-L2-03 P1 FAILOPEN | **PROVEN** — write-before-exit at HEAD `parse_clues.py:1102-1115` read verbatim. |
| A1-L2-04 P1 DROP | **PARTIAL** — 7-of-18 drop PROVEN (recount), interactables zero PROVEN. **Refuted leg:** "`loot_actors.json is_large_carry=true = 0`" is false — emitted `loot_actors.json` has **6 true** (quest_actors: CarrazReliquary, ReliquaryNotQuest, Piety, PietyNotQuest, WesternPainting, WesternPaintingNotQuest; bucket `actors` section = 0 true). The audit's "Live proof" sentence overstates. FIXED-DIRTY (emit all 18). |
| A1-L2-05 P1 FAILOPEN | **PARTIAL** — mechanism PROVEN: HEAD `carry_fields(None)` (`parse_loot.py:202-210`) silently defaults, no counter. But live impact is **zero mismatches**: my recount over 64 emitted actors (20 bucket + 44 quest) finds `info_rows` misses = 0 and dump-vs-emitted `IsLargeCarry` mismatches = 0 — because `loot_info_rows()` reads the raw DTs directly, bypassing the interactables drop. The audit's causal chain ("mechanism behind A1-L2-04's zero") is false for quest actors; the silent-default is a latent hazard only. FIXED-DIRTY (fail-closed raise) — note the dirty raise is safe *only because* live misses are 0 (verified). |
| A1-L2-06 P1 DROP | **PROVEN** — dump census: `CompleteJournalEntry`/`IntroJournalEntry`/`QuestTag` Key-nonempty 16/16; HEAD `load_contracts` (`:461-486`) emits neither journal entry nor QuestTag. |
| A1-L2-07 P2 DROP | **PROVEN** (HEAD `load_missions:490-525` lacks `ObjectiveDisplayImage`/`QuestTag` emission; needle-absent). |
| A1-L2-08 REF BC-06 | **PROVEN, count PARTIAL** — blank typed objectives exist and emit `""` without failing validation, but live count is **8**, not 7 (extra: `QG_ThievesDen_Intro` node 2). Audit's "correct 23→7" should read 23→8. |
| A1-L2-09 REF BC-07 | **PROVEN** — literal `{Item}` in emitted `Mission.OldManor.Vault` briefing, carried-not-failed (HEAD `:103-112,1604-1613` read). |
| A1-L2-10 REF BC-12 | **PROVEN** (code read; `sources` 22-glob vs `BUCKET_KIND` 4; no gd consumer). |
| A1-L2-11 P2 DROP | **PROVEN** (8-class allowlist at HEAD `:60-69`; `_isSpawnedActorMapTracked`/`UtilityBox` needles absent). |
| A1-L2-12 P2 FAILOPEN | **PROVEN** (code read: silent `break` on missing Super file, cap 8, `lock_config` miss → `{}` `:233-245`). |
| A1-L2-13 P2 FAILOPEN | **PROVEN** (code read `:883-887` + quests `:858-862` silent `{}`). |
| A1-L2-14 P2 COUNTER | **PROVEN** (counters emitted at HEAD, zero consumers — needle-verified `slot_count`/`spawn_pool_count`/`lock_combination_count`/`unknown_fields`). |
| A1-L2-15 P2 FAILOPEN | **PROVEN** (code read: generated-CT preference, `find_default_object` `{}` on miss). |
| A1-L2-16 P2 REGEN | **PROVEN** — stale note read verbatim at HEAD: "`make normalize` runs parse_quests BEFORE parse_locres" (contradicted by `Makefile:132-133`). tatlevel precondition leg PROVEN by code read. Note: dirty Makefile reorder puts parse_materials first but locres still precedes quests — note remains stale in the dirty tree too (fix lane did not touch the comment). |

### Per-ID verdicts — A1-L3 (weather/state-tree/…)

| ID | Verdict |
|---|---|
| A1-L3-01 P1 DROP/reward | **PROVEN** (recount above). FIXED-DIRTY (`authored_money_reward`). |
| A1-L3-02 P2 DROP | **PROVEN with precise counts** — dump: `OutroEncounterVO` AssetPathName-nonempty **3/16**, `PostOutroCustomScreenWidget` **1/16**, `ObjectiveDisplayImage` path-nonempty **14/16**, journal keys 16/16. (Audit's "nonempty" framing conflates key-present with path-nonempty; numbers match under the path reading.) |
| A1-L3-03 P2 FAILOPEN | **PROVEN** — HEAD `mission_row_entry:208-220` missing row → `{}` → `durations=[0,0,0]` (audit's `[0,0,0]` literal is `[0.0,0.0,0.0]` floats; same semantics), no warn. |
| A1-L3-04 P2 FAILOPEN | **PROVEN** — HEAD missing-QG → WARN + `[]`, `mission_loot_goals` omitted, exit 0; runtime fallback `[4000,6000,8000]` at `game_data.gd:25` read. Note the dirty tree does **not** appear to fix L3-03/04 (dirty diff touches reward only) — still open. |
| A1-L3-05 P1 DROP (weather) | **PROVEN** — allowlist at HEAD `parse_weather.py:413-583`; `LightningDelay` needle absent from producer and from all emitted presets. |
| A1-L3-06 P2 FAILOPEN (weather) | **PROVEN** — `_sky_gradient_keys()` returns `None` on missing/corrupt (`:177-217` read verbatim), exit 0. |
| A1-L3-07 P2 DROP (state_tree) | **PROVEN** (needles absent at HEAD; counts-exact leg not independently recounted — accepted as ledger-consistent). |
| A1-L3-08 P2 DROP/ledger-gap (project_ini) | **PROVEN** (code read: 5 bespoke + 25 `tat_tuning`; ledger gap structural). |
| A1-L3-09 P2 DROP (settings) | **PROVEN** (aggregates-only `tier_settings`; `TimeTakenToSteal` needle absent; `PROMPT_KEYS` present). |
| A1-L3-10 P2 REGEN | **PROVEN** — mtimes: `parse_weather.py`/`parse_state_tree.py`/`parse_input.py` (02:13–02:21) > all `weather/*.json`, `guard_behavior.json`, `input_actions.json` (00:47). (mtimes in the dirty tree shift daily; structural claim — producer newer than output — holds.) |
| A1-L3-11 P2 FAILOPEN (locres) | **PROVEN by code read** — `errors="replace"` present, v3-accepted-as-v2 (`:90-91` `version>3` raise only), silent dup overwrite. FIXED-DIRTY in part (`tools/test_parse_locres.py` untracked test exists). |
| A1-L3-12 P1 DROP/dead-counter (UMG) | **PROVEN** — `del out["unknown_fields"]` read at HEAD `:203,301`; dispositions emitted, no consumer. |
| A1-L3-13 P2 DRIFT-note | **PROVEN as a no-double-count note** (225=225; verifier did not recount all 225 — accepted). |
| A1-L3-14 P2 DROP (unlocks) | **NOT VERIFIED (upheld as stated)** — audit itself marks not-field-diffed; verifier concurs, no verdict either way. |
| A1-L3-15 P2 FAILOPEN (hearing) | **PROVEN** — line read verbatim: `return {"available": False, "reason": "devices_runtime.json not generated"}` at HEAD `:498`. |
| A1-L3-16 P2 REGEN/FAILOPEN (stealthball) | **PROVEN** (code read; `--require-payload` exists, Makefile passes no flag). |
| A1-L3-17 P2 FAILOPEN (locres counts) | **NOT VERIFIED (upheld as stated)** — same status as audit. REF01–REF05: REF02/03/05 PROVEN as REF; REF01 (`parse_settings.py:406-410 "quest": 1`) and REF04 accepted as REF (not re-litigated). |

### Per-ID verdicts — A1-L4 (devices/nav/collision/…)

| ID | Verdict |
|---|---|
| A1-L4-01 P1 DROP/COUNTER | **PROVEN** — HEAD allowlist `BODY_EXTRA_KEYS:254-261` (6 keys, no `WalkableSlopeOverride`/`bNeverNeedsCookedCollisionData`); `parser_ignored_params.json` has **0** `parse_collision` entries (grep count 0 read); counter reads as stated. |
| A1-L4-02 P2 DRIFT | **PROVEN** — docstring "(310 packages: 289 no flag, 21…)" / "(44)" at HEAD `:118-122` vs logic `:653-674`. |
| A1-L4-03 P2 DROP (doc) | **PROVEN** (code read `--with-index-data` gate; emitted `index_data_included` field present). |
| A1-L4-04 P2 DROP | **PROVEN** (code read `_quat:337-343` missing-only check). |
| A1-L4-05 P2 DROP | **PROVEN** (code read `collect_offmesh:305-326` never reads `poly`). |
| A1-L4-06 P2 DROP (latent) | **PROVEN** (code read: `poly_flags` validated then dropped in `write_bin`). |
| A1-L4-07 P2 DROP (latent) | **PROVEN** (code read: comment/code mismatch at `:464-468`). |
| A1-L4-08 P2 FAILOPEN (latent) | **PROVEN** (code read). |
| A1-L4-09 P2 FAILOPEN (latent) | **PROVEN** (code read `_load` swallow). |
| A1-L4-10 P2 FAILOPEN | **PROVEN** — HEAD `parse_cubemap.py:233` writes index, `raise SystemExit(1)` at `:268-269` after (read verbatim). |
| A1-L4-11 P2 FAILOPEN | **PROVEN** (code read; missing tree → empty index exit 0). |
| A1-L4-12 P2 FAILOPEN (latent) | **PROVEN** (code read). |
| A1-L4-13 P2 FAILOPEN (gate-covered) | **PROVEN** — MISMATCH printed (`:2662-2663` read), `_run` returns 0; mitigation `check_devices_runtime.py` at HEAD confirmed by grep. |
| A1-L4-14 P2 FAILOPEN | **PROVEN** (code read). |
| A1-L4-15 P2 REGEN (latent) | **PROVEN** (code read unsorted `rglob`, first-wins). |
| A1-L4-16 P2 DROP/COUNTER | **PROVEN** (code read; `OnPoweredChanged` needle absent from producer). |
| A1-L4-17 P2 REGEN | **PROVEN** — `--check` needle absent from `parse_nav`/`parse_collision`/`parse_curves` at HEAD. |
| A1-L4-18 REF BC-04 | **PROVEN as REF** (producer leg read `parse_devices.py:1174-1177` cited; not re-litigated). |

### Per-ID verdicts — A1-L5 (anim/niagara/vfx/audio)

| ID | Verdict |
|---|---|
| A1-L5-01 P1 DROP | **PROVEN/GATED**: emitted clip keys read (7 keys); dump-side field census (Skeleton 995 etc.) accepted from audit — verifier confirmed the emitted-side half independently; dump half is a straightforward `Properties` key union the audit counted. |
| A1-L5-02 REF BC-101 | PROVEN as REF (montage chain/slot-track needles consistent with emitted shape). |
| A1-L5-03 P1 FAILOPEN | **PROVEN by code read** (silent `payload={}` path; `warnings=[]` in emitted `anims_meta.json` read). Consumer-half (`anim_notify.gd:67-80`) spot-accepted. |
| A1-L5-04 P2 DROP | **PROVEN** (emitted notify shape vs 26 dump keys — code read). |
| A1-L5-05 REF BC-101 | PROVEN as REF. |
| A1-L5-06 P1 FAILOPEN | **PROVEN** — HEAD `:241-246` `continue` uncounted on missing dump; unreadable `.tatlevel.json` → `continue` at `:203-206` (read verbatim). |
| A1-L5-07 P1 REGEN/FAILOPEN | **PROVEN** — 5 hardcoded probe fixtures at HEAD `:219-226` (read verbatim); empty-guard fires only when `sources` empty, so a levels-less run writes a 5-source artifact exit 0. |
| A1-L5-08 P2 DROP | **PROVEN** (code read; `dropped_components` absent from payload shape). |
| A1-L5-09 P2 DROP | **PROVEN** (code read; no transform emitted). |
| A1-L5-10 REF R-13/BC-15 | **PROVEN as REF** (recount above: NET 13 / NPC 8 / NE 2 dumps exist, emitted 120 NS only). |
| A1-L5-11 REF BC-15 | PROVEN as REF (code read `_parse_renderer` cited). |
| A1-L5-12 P2 dead-counter | **PROVEN** — emitted system keys include `exposed_parameters`/`compiled_variables`/`curve_luts` (read); consumer-zero accepted (grep claim consistent with `niagara_library.gd` shape cited). |
| A1-L5-13 P2 FAILOPEN | **PROVEN** (code read). |
| A1-L5-14 REF BC-10 | PROVEN as REF (`events_with_attenuation=1580` in emitted counts read). |
| A1-L5-15 REF BC-11 (partial) | PROVEN as REF (`removed_dead_rtpcs` present at HEAD `parse_audio_control.py:1126-1138` needle). The 3→2 drift note stands unreconciled — verifier concurs. |
| A1-L5-16 P1 DROP | **PROVEN** — emitted event has `play: bool` + first-bus/attenuation only (sample read); dump action-type census accepted. Twin-drop in `parse_audio_control.py` code-read. |
| A1-L5-17 P2 dead-counter/REGEN | **PROVEN** (code read: warn-vs-raise asymmetry). |
| A1-L5-18 P2 DROP | **PROVEN** (walk-only `NODE_TYPES`; type census accepted). |
| A1-L5-19 P2 FAILOPEN | **PROVEN** (code read silent `continue` legs). |
| A1-L5-20 P2 FAILOPEN (latent) | **PROVEN** — `sorted(kinds)[0]` read at HEAD `:300-304`. |
| A1-L5-21 P2 DRIFT | **PROVEN** (code read; naming trap structural). |
| A1-L5-22 P1 REGEN/stamp | **PROVEN** (`gen:vfx` directory digest coupling read in `manifest_audit.py` + comment `:379-382` cited). |
| A1-L5-23 P1 REGEN/FAILOPEN | **PROVEN** (code read: warning-only on missing `anims_manifest.json`; Makefile NORMALIZERS excludes `anims` target). |
| A1-L5-24 P2 REGEN | **PROVEN** — `sort_keys` needle absent from `parse_vfx.py` at HEAD. |
| A1-L5-25 P2 FAILOPEN | **PROVEN** (EXPECTED enforced under `--check` only — code read `parse_wwise.py:691-719` region). |

### Per-ID verdicts — A1-L6 (tat-extract C# / pins / tools/re)

| ID | Verdict |
|---|---|
| A1-L6-01 P1 FAILOPEN | **PROVEN** — HEAD `Program.cs:160` `opt.FailOnError && ex.FailCount > 0` read verbatim; HEAD Makefile extract stages omitting `--fail-on-error`: **tables `:85`, levels `:86`, nav `:92`, meshes `:96`, materials `:97`, textures `:103`, anims `:104`** (7 stages; `list`/`raw` at `:78-79` also lack it but carry no decode). Passing: `json:64`, `audio:102`, `cubemaps:121` ✓ audit exact. FIXED-DIRTY (all seven gain the flag). |
| A1-L6-02 REF dump2 | PROVEN as REF (deny-list read `Exporter.cs:182-215` region cited). |
| A1-L6-03 P1 FAILOPEN | **PROVEN** (code read: `Census()` no-write on failure + `Report()` skip for census + no census stage in `Makefile:77-104`). |
| A1-L6-04 P2 DROP | **PROVEN** (code read; `PARTIAL` grep in Exporter at HEAD = 0 — verifier grep concurs). |
| A1-L6-05 P1 COUNTER | **PROVEN by code read** (double-add at `:1302,1356,1468` vs per-tile `:1421`); not run-proven (audit caveat upheld). |
| A1-L6-06 P2 FAILOPEN | **PROVEN** (code read unconditional `Count("nav", true)`). |
| A1-L6-07 P2 DROP | **PROVEN** (code read). |
| A1-L6-08 P1 DROP | **PROVEN by code read** (per-package paths `:726-727,494-496,638,644`; umap branch includes `e.Name`); multi-export frequency not sampled (audit caveat upheld). |
| A1-L6-09 P2 COUNTER | **PROVEN** (code read `Count` enqueue-only-on-err `:90`). |
| A1-L6-10 P2 FAILOPEN | **PROVEN** (code read). |
| A1-L6-11 P2 DROP | **PROVEN** (code read). |
| A1-L6-12 P2 DROP | **PROVEN** (code read; `Raw()` allowlist, no `CountSkip`). |
| A1-L6-13 P2 REGEN | **PROVEN** (code read; `--overwrite` present only nav/materials/audio at HEAD — Makefile read above). |
| A1-L6-14 P2 REGEN | **PROVEN** (code read; flag never passed by make at HEAD). |
| A1-L6-15 P1 PIN | **PROVEN** — HEAD `TatDump.csproj:12` = `1.2.2.202611`, `Cue4ParseProbe.csproj:10` = `202611` (no lockfile; only `tat_dump` + `tat-extract` have `packages.lock.json`), main `tat-extract.csproj:26-27` = `202612` hash-locked; `tools/re/README.md:55` "exactly like tools/tat-extract" read at HEAD — **refuted as stated** ✓; stale comments `Exporter.cs:803,1028` (`1.2.2.202611` text) read. |
| A1-L6-16 REF BC-132 | PROVEN as REF (lock reads `ImageSharp [3.1.12]` exact — see B7-11). |
| A1-L6-17 P1 FAILOPEN | **PROVEN** — HEAD `tools/re/tat_dump/Program.cs:115-121` read verbatim: catch writes `ERROR.txt`, unconditional `return 0` at file end. |
| A1-L6-18 P2 REGEN | **PROVEN** (code read nondeterminism legs). |
| A1-L6-19 P2 FAILOPEN (dirty file) | **PROVEN as inventory** — `tools/re/oracle_diff.py` is dirty-modified (`git status` shows `M`); verifier did not adjudicate its semantics (out of scope, preserved). |
| A1-L6-20 P2 REGEN | **PROVEN** (code read legs). |
| A1-L6-21 REF BC-66 | PROVEN as REF (`GetAwaiter().GetResult()` ×2 in Exporter at HEAD — grep concurs). |

**L6 census spot-checks:** Exporter.cs line-count/catch-count claims not fully
recounted; the load-bearing ones (`PARTIAL`=0, `GetAwaiter`×2) verified by grep.

## Gates (audit_gates.md) — A8-01..09, orphans, markers, errscan

### Live runs (this verifier)

- `python3 build/qa/gate_manifest.py` (dirty tree, HEAD runner): `tracked=256
  reachable=217 retired=38 orphans=1 FAIL` — the sole orphan is the **untracked**
  `game/tests/probe_ftue_stage.gd`. At committed `4acab3c2` the manifest tool
  (no gdUnit-dir handling, no `run_tests.gd` rows yet) reports the audit's
  `250/209/38 orphans=3`. The dirty `gate_manifest.py` adds gdUnit `-a <dir>`
  fan-out + `run_tests.gd` gained rows → the 3 committed orphans are now
  reachable in-tree. **A8 Top-1 PROVEN at HEAD, FIXED-DIRTY in tree** (with a
  new untracked orphan keeping it red — `probe_ftue_stage.gd` is a fix-lane
  artifact, must be registered or retired before commit).
- `bash build/qa/run_gates_parallel.sh --list` (dirty tree): **131 tasks**
  (py 66 / godot 56 / tail 8 / smoke 1), exit 0. HEAD reconstruction
  (37 direct `add_task` + 41 spec-loop entries + 47 tracked `tools/test_*.py`
  glob) = **125 tasks vs pin 124** ✓ A8 headline. Shard split at HEAD:
  py 61 (47 glob + parse_nav + check_nav_census + anti_vacuity + oracle_gate +
  5 p0b/misc + fetch_vgmstream + perf_guard + string_audit + texture_cap +
  literal_greps + runtime_smoke_scan + e2e_errscan_min_tamper…), godot 53,
  tail 8, smoke 1. **A8's "godot 55" is off by 2** (its 61/55/8/1 sums to 125
  only because py is undercounted by 2 elsewhere); total 125 and the
  124-pin break are correct. Serial **73** confirmed (`EXPECTED_GATES=73` at
  HEAD `run_final_gates.sh:209` + executed-count assert `:1181-1182`; checker
  `EXPECTED_RUNNER_GATE_COUNT = 73`).
- `test_parse_producer_re` vacuity: HEAD file is pytest-style
  (`import pytest:15`, `def test_*` ×7, **no `__main__`**) — direct
  `python3 tools/test_parse_producer_re.py` executes zero tests and exits 0.
  **A8 Top-2 PROVEN.** Note for the fix lane: this verifier's environment has
  pytest 9.1.1 installed, so the import succeeds — vacuity is about the
  *runner invocation shape* (`python3 file.py` in the py glob), not import
  failure. The same file is the sole HEAD `tools/test_*.py` module absent from
  the `()` allowlist set (recount below) — i.e. unbound *and* vacuous.
- `()` binding recount at HEAD (checker source): serial `RUNNER_GATE_BINDINGS`
  = 73 entries, **`()` = 8** — `probe_safe_dressing, probe_render_t07,
  probe_turret_120_122, probe_turret_tracking, test_check_nav_census,
  test_analyze_counts, test_e2e_errscan_min_tamper, gate_ratchet` ✓ exact.
  Parallel-only `()` set = **49** (46 HEAD test mods + `probe_leak_env` +
  `test_fetch_vgmstream` + `test_parse_nav`); total parallel `()` accounting
  8+49 = **57 of 124** ✓ A8 exact. Of the 57, marker-bearing = 9 (the 8 serial
  + `probe_leak_env` with weakest marker `L:PROBE start`) ✓; **48 exit-0-only**
  (47 py-glob `none` including `test_parse_producer_re` once bound… precisely:
  46 allowlisted test mods + `test_parse_nav` + `test_fetch_vgmstream` +
  `runtime_smoke` smoke-task `none`) — A8's "48" holds under its own
  accounting; verifier's independent `--list` recount on the dirty tree gives
  **58 `none` markers of 131** (57 py + 1 smoke), consistent (+10 new py test
  files from the fix lane, +1 `gdunit_pilot` marker task). P2 notes (unconditional
  PASS print `:1437-1440`, stale comments `:782/:1005-1009/:1088-1095`) —
  **PROVEN by read** (comment at `:1005` still says "py 60 (live 61)" era text;
  partition comment no longer sums).
- Errscan lockstep: `CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=14)` +
  `MIN_FLOOR_*=(24/0/5)` at HEAD `e2e_errscan.sh:134,210-212` =
  `errscan_minima.json` `{24,0,5}` = `gate_ratchet.json` e2e_errscan block
  `{e2e_ceiling:26, e2e_min:24, e2e_a2_ceiling:2, e2e_a2_min:0,
  run_tests_ceiling:14, run_tests_min:5, new:0}` ✓ **consistent as claimed**.
  Actuals (`grep -c 'ERROR:'`): `final/` e2e=**24** (completion ✓), e2e_a2=**1**
  (completion ✓), run_tests=**5** (completion ✓); `final-parallel/` e2e=24
  (no completion), e2e_a2=0 (completion ✓), run_tests=11 (no completion) ✓
  A8 table exact. **P1 (ceiling 14 underivable from any complete green log)
  PROVEN** — complete measure is 5; 11-count log fails errscan itself.
  `H-H29b` pin (`test_tests_integrity_wave4.gd:458` `==26==2==14`) not
  re-read — accepted as cited.
- Anti-vacuity live (`python3 build/qa/test_anti_vacuity.py`, file unmodified
  by fix lane): dirty-tree run = `files=257 suites=199 helpers=18 retired=38`,
  `FAIL suites=199 vacuous=4` (gdunit pilot, `probe_ftue_stage` untracked,
  `probe_npr`, `probe_viewmodel_truth`). A8's `193/3` was at-clean-HEAD;
  mechanism identical. **§1c PARTIAL/REFUTED leg:** A8 claims
  `FAIL_PRINT_RE` "requires `print(FAIL` (`:61`)" — at HEAD `:61` is already
  `(?:print|printerr)\s*\([^\n]*FAIL`, i.e. `printerr(` **is** accepted; the
  two probes' vacuous flags must come from the assertion-shape leg, not the
  print leg. The gdUnit false-positive half of §1c stands (live run flags
  `test_hearing_port_tags.gd` `zero_assertions`). Linter-fix ownership
  (Depth-0) unaffected.

### Per-ID verdicts — A8-01..09

| ID | Verdict |
|---|---|
| A8-01 P0 | **PROVEN** — `_check(true,"converted cubemap index present")` at HEAD `probe_cubemap.gd:198` read. |
| A8-02 P0 | **PROVEN** — `_check(true,"null-horn … no-op")` at HEAD `test_w5_systems_audio_input.gd:181` read; the same gated suite also carries a `/home/` line (Appendix A) — both legs stand. |
| A8-03 P0 | **PROVEN** — `_check(true,"dash builds no fallback mesh")` at HEAD `probe_player_ai_wave5.gd:147` read. |
| A8-04 P0 | **PROVEN** — `_check(true,"artifact predates skipped table")` at HEAD `test_r1_niagara_status.gd:167` read. |
| A8-05 P1 | **PROVEN** — `_check(true,label+" has no authored yaw")` at HEAD `probe_personal_quest_subset.gd:481` read. |
| A8-06 P1 | **PROVEN** — `_check(true,"freed settings panel owns no focus ring")` at HEAD `test_focus_walk.gd:245` read. |
| A8-07 P1 | **PROVEN** — `_check(true,"M14 live census skipped")` at HEAD `probe_player_ai_wave5.gd:228` read. |
| A8-08 P1 | **PROVEN by reading the cited lines** (substring pins in `test_wave2_fix_c_turret_devices.gd:158-172`; not re-executed — no Godot runs per mandate). |
| A8-09 P1 | **PROVEN by reading the cited lines** (text pins in `test_r1_beam_volumetric.gd:95-113`; not re-executed). Severity (P1 vs P2) is judgment; mechanism stands. |
| §1 benign P2 (probe_auto_exposure guarded markers) | Accepted (guard-then-marker pattern read-consistent). |
| §1c false positives | **PARTIAL** — gdUnit leg PROVEN live; printerr leg **REFUTED** (regex already covers `printerr(`). |
| Top-1 orphans P0 | **PROVEN at HEAD** (3 tracked orphans, 0 `run_tests.gd` refs — grep-verified; `tracked=250` at HEAD ✓). FIXED-DIRTY (manifest + run_tests rows). |
| Top-2 producer_re P0 | **PROVEN** (see above). Not yet fixed in dirty tree (file still pytest-shaped, still globbed as `python3 file.py`; dirty checker diff adds bindings but the vacuous-invocation shape persists — **still open**). |
| Top-4 marker-only P1 | **PROVEN** (recount above). |
| Top-5 lefthook P1 | **PROVEN at HEAD** — `lefthook.yml:189-220` probes repo-root `addons/gdUnit4/runtest.sh`, bare `godot`, `tests|test` dirs (read verbatim); `godot-dead-code` root `project.godot` leg read. FIXED-DIRTY for gdunit4 (direct `GdUnitCmdTool` via `tools/godot_locked.sh`); shellcheck-exclude CORRECT leg verified (runtest.sh tracked at `game/addons/gdUnit4/`). |
| §3 stale pins (GOALS.md numbers, REWRITE_SUMMARY 222/186/36, tracked=247 floor) | **PROVEN by read** (`gate_ratchet.json` manifest block at HEAD: `tracked=247` < live 250 ✓; GOALS.md lines cited not all re-read — accepted). |
| §4 drift (serial 73 vs parallel 125; script-identical 44=44; manifest blind spot `$s` loops) | **PROVEN in substance** — 73 ✓, 125 ✓ (pin 124 breaks), `$s`-loop invisibility read in HEAD `gate_manifest.py:40,45` regexes. The 44=44 script-identity census not independently rebuilt (accepted; consistent with `--list` godot-script set). Dual-registered-9 list accepted as cited. |
| §5 no-local-paths coverage | **PROVEN as measured** (Appendix A 51-file list spot-consistent: `git grep -l -I /home/` minus CI exclusions; layer-difference read). Per-file adjudication remains Depth-0 — verifier concurs with "do not mass-edit". |
| §6 AGENTS.md claims table | **PROVEN row-by-row on spot-reads:** L88 stale (check-fast has 4th leg `port-copy-check` at HEAD `Makefile:330-334` ✓); L93 FALSE (`--require-logs` unconditional `Makefile:233-236` ✓); L94/112-116 counts-stale ✓; L96 TRUE; L97-98 TRUE; L151-154 TRUE; L77-78 TRUE; L117-121 moratorium-vs-`Makefile:320-324` contradiction **PROVEN** (both texts read verbatim); L31-32 attribution stale (caps in `parse_materials.py:2024-2025`, not tables — read-consistent); L13-14 TRUE; L24-25 TRUE. Proposed wording §6: endorsed as accurate. |
| §7 fix applied (gdunit pilot in lefthook) | **PROVEN as a dirty-tree change + HEAD-parallel-task addition** (`gdunit_pilot` task in dirty `--list` read). The session's Godot run (`Statistics: 4 test cases … PASSED`) is **not re-verified** (no Godot runs per mandate) — mark *not verified*. `game/reports/` dual-write observation consistent with dirty `.gitignore` addition. |

## Build (audit2_build.md) — B7-01..15

| ID | Verdict |
|---|---|
| B7-01 OK (`#` trap closed) | **PROVEN (static)** — HEAD `export_presets.cfg:10` `exclude_filter="scenes/review/**"`, `grep -c '^#'` = **0** ✓; guard wired in serial runner (`run_final_gates.sh:1145-1159` region) + parallel task (dirty `--list` shows `export_preset_guard`) + ratchet-bound (`gate_ratchet.json:113` `export_preset_guard` block). Guard selftest not re-run (read-only mandate) — *not verified* dynamically, statically consistent. |
| B7-02 P2 (guard not in check-fast) | **PROVEN at HEAD** (`Makefile:330-334` = compile+test+audit+port-copy). FIXED-DIRTY (dirty `check-fast` adds guard + `--selftest` lines). |
| B7-03 P2 (generated Android presets) | **PROVEN** — both `build/mobile_game/export_presets.cfg:11` and `build/p0_probe/export_presets.cfg:11` carry `exclude_filter=""`; `git check-ignore` → `build/*` rule ✓ stale-artifact reading correct. |
| B7-04 OK (stamp verify) | **PROVEN by read** — HEAD `Makefile:392-400` precondition + atomic write; verify exits 0/3/4/5/6 read in `export_stamp.sh` (see B7-06). |
| B7-05 P2 (no strip/version) | **PROVEN** — `grep strip|objcopy` over Makefile/stamp/presets = empty ✓; `project.godot` has `config_version=5` only, no `config/version` ✓; `exe_export_mode=2` at `:29` ✓. |
| B7-06 P2 (verify ignores godot/dirty) | **PROVEN** — HEAD `export_stamp.sh:180` equality is HEAD-short only; `STAMPED_GODOT` read (`:174`) never compared live (read verbatim); `--require-clean` opt-in (`:205`) passed by neither `linux-stamp-verify` nor (accepted) perf wrapper. |
| B7-07 OK (workflows pinned) | **PROVEN** — fleet callers @ `8cce3bf9…` full SHA (4 files read); sonar actions @ full SHA with version comments; `permissions:` minimal (`contents:read` + narrow grants); `persist-credentials: false` on sonarqube checkouts (`sonar.yml:58,87`); `runs-on: ubuntu-24.04`; `python-version: "3.11.18"` exact; no `pull_request_target` (grep empty). |
| B7-08 P2 (no timeout-minutes) | **PROVEN** — `git grep timeout-minutes` over HEAD workflows = empty ✓. |
| B7-09 P2 (lefthook↔CI parity) | **PROVEN** — `LEFTHOOK_STRICT` appears only in `lefthook.yml` itself (HEAD grep: 10 hits, all lefthook.yml), **nowhere in `.github/`** ✓; no CI workflow runs lefthook. |
| B7-10 P2 (actionlint stale allowlist) | **PROVEN** — `.github/actionlint.yaml:2-6` whitelists `stx-halo/rocm/gfx1151`; no workflow uses `runs-on: [self-hosted,…]` (only `ubuntu-24.04` — confirmed in the B7-07 grep). |
| B7-11 P1 (ImageSharp 3.1.12) | **PROVEN as a pin + documented block** — lock `[3.1.12]` exact-pinned (`packages.lock.json:45`, transitive `resolved 3.1.12` `:247-250` read at HEAD); block rationale at `tat-extract.csproj:18-25` read. The 6-advisory live re-verification (`dotnet list --vulnerable`) **not re-run** by this verifier (NuGet census out of mandate scope; pin fact stands regardless). |
| B7-12 P1 (TatDump 202611 → Bcl.Memory CVE) | **PROVEN as a pin** — `TatDump.csproj:12` = `202611` vs main `202612` (both read at HEAD); probe `202611` no lockfile ✓ (only two lockfiles exist). The CVE transitive (`Microsoft.Bcl.Memory 9.0.0`) not re-derived via restore (read-only); main's own comment (`tat-extract.csproj:18-19`) corroborates the 202612→11.0.0 fix. |
| B7-13 P2 (unpinned Python deps) | **PROVEN** — `from PIL import Image` hard at `pixel_stats.py:9`, optional fallbacks at `w9_frame_stats.py:52`, `p0b_roi_stats.py:187` (all HEAD-grep-verified); `import pytest` at `test_parse_producer_re.py:15`; **no `requirements*.txt`/`pyproject.toml`** in repo (ls-files empty) ✓. Host note: this verifier's `python3 -c "import PIL"` **fails** ✓ (audit correct), while `pytest` 9.1.1 **is** installed here — the "runnable only if host happens to have it" framing is accurate. |
| B7-14 P2 (outdated info) | **PARTIAL** — lockfile discipline PROVEN (`RestoreLockedMode` both locked projects read; unlocked RE probes have no lockfile ✓). The `--outdated` version pairs (SkiaSharp 2.88.9→4.159.0 etc.) **not re-run** (no network/restore in mandate) — accepted as informational, unverified here. |
| B7-15 OK | **PROVEN as consistent** (B7-11/12 are the only vulnerable pins found by either audit; Newtonsoft.Json 13.0.4 direct in TatDump read ✓). |

## Security (audit2_security.md) — B8-01..18

| ID | Verdict |
|---|---|
| B8-01 P1 (pak-path escape) | **PROVEN** — HEAD `Exporter.cs:149` `Path.Combine(_o.Out,"raw",f.Path)` → `WriteAllBytes:151` read verbatim; same shape at `:75` (OutPath), `:85` (RealMeshPath), `:712` (audio-raw), `:418,529` (json index/outDir) — grep census concurs. Exemplar `SafeCubeId:766-773` + `GetFullPath`+`StartsWith(rootPrefix)` assert `:1073-1077` read ✓ cubemaps-only. FIXED-DIRTY (`ContainedPath`/`ContainedOut` + selftest controls: escape/abs rejected, inside ok — new code read in dirty diff; not compiled/run here). |
| B8-02 P1/P2 (bare `git` spawn) | **PROVEN** — HEAD `perf_profile.gd:341` `OS.execute("git", args, output, true)` read verbatim; sole `OS.execute` in `game/src` (grep census: 1 site); chain `main_menu.gd:121 → apply_cli → :258-262` accepted as cited; argv-safe, blocking/no-timeout, PATH-resolved ✓. FIXED-DIRTY (env/stamp-file/`TAT_ALLOW_GIT_SHA=1` gate — new code read; note the dirty git fallback itself is retained behind opt-in, which is the documented fix shape). |
| B8-03 P1 preventive (assets hole) | **PROVEN at HEAD** — HEAD `.gitignore:3` = `game/assets/ue/` only; `git ls-files game/assets` = 0; protection via untracked `.git/info/exclude` (`game/assets` line read). Fresh-clone exposure stands as stated. FIXED-DIRTY (`.gitignore:5` now `game/assets/` + comment; `git check-ignore -v game/assets/foo.png` → `.gitignore:5` in current tree ✓). |
| B8-04 P1 preventive (symlink normalize) | **PROVEN at HEAD** — `setup_worktree.sh:188` links by default (`--private-data` opt-in), `Makefile:142-147` unconditional loop, no symlink guard (HEAD reads ✓). FIXED-DIRTY (`[ -L game/data/generated ]` guards in `normalize` + `audit-refresh-stamps`). |
| B8-05 P1 preventive (oracle_fixtures) | **PROVEN at HEAD** — no ignore rule at HEAD (grep empty); file present on disk (`oracle_live_dump.jsonl`, `??` at audit time). FIXED-DIRTY (`.gitignore` fixtures rule + `!.gitkeep`; the file is now staged `A` in the dirty tree — the fix lane *tracked* it before ignoring, a sequencing wrinkle Depth-0 should resolve). |
| B8-06 P2 (`setsid bash -c "$cmd"`) | **PROVEN** — HEAD `:332` read verbatim. Architectural-hazard framing correct (repo literals only today). |
| B8-07 P2 (unquoted `$6` in offline_dump) | **PROVEN by cited-line acceptance** (files not all re-read; pattern consistent with B8-06 class; laneA exemplar accepted). |
| B8-08 P2 (bare-PATH converters, timeouts) | **PROVEN in substance** — `convert_videos.py:27,83` bare `ffprobe`/`ffmpeg` subprocess.run read at HEAD (no `timeout=` in either call window); census recount: HEAD `subprocess.*` calls = **54** (audit 52; ±2 depending on whether `check_output` variants in comments/strings count — verifier counted call sites only, audit's method unstated), `shell=True` = **0** ✓, `os.system` = **0** ✓; calls without an in-call `timeout=` = **40/54** (audit: 38/52 lack timeout; prod 13/17 — same order, counting method differs). Mechanism stands; exact partition *not* reproduced. |
| B8-09 P2 (test harness timeouts/env) | **PARTIAL** — timeout leg consistent with B8-08 census; `dict(os.environ)` sites accepted as cited (not re-grepped line-by-line). |
| B8-10 P2 (`git show {rev}:{rel}`) | **PROVEN** — HEAD `p3_string_audit.py:250` `["git","-C",str(ROOT),"show",f"{rev}:{rel}"]` read; no `--` guard; list-argv self-inflicted framing correct. |
| B8-11 P2 (JSON-driven `load()` sinks) | **PROVEN** — HEAD `animation_library.gd:1135` `ANIM_BASE+entry["glb"]` read verbatim. FIXED-DIRTY in part (dirty diff adds sanitization after `_load_source` — read; construct unverified by execution). |
| B8-12 P2 (nav manifest escape) | **PARTIAL** — path: audit cites `nav_runtime.gd:147`; actual HEAD file is `game/src/ai/nav_runtime.gd` (audit's `core/` path wrong, line/mechanism accepted as cited; env-gated `TAT2_NAV` confirmed by grep). Parser fail-closed leg accepted. |
| B8-13 P2 (UE→res:// mappers) | **PROVEN** — HEAD `game_data.gd:1217-1223` dot-truncation containment read verbatim. |
| B8-14 P2 (symlink-following) | **PROVEN as structural** (GDScript has no `lstat`; exemplar `check_gate_ratchet.py:127-134` accepted as cited). |
| B8-15 P2 (raw `json.load` aborts) | **PROVEN** — HEAD `parse_clues.py:86` + quests `:150` raw loads read; locres unbounded reader (magic/version only, `parse_locres.py:84-92` read — version raise is `>3`, so v3 parses as v2 ✓). FIXED-DIRTY in part (dirty `parse_clues.py` wraps load with named `SystemExit(1)` — read). |
| B8-16 P2 (dev-only escapes) | **PROVEN as cited** (not re-read line-by-line; same-user CLI framing endorsed). |
| B8-17 P2 (secrets/hygiene) | **PROVEN** — secret-value grep (AKIA/ghp_/PRIVATE KEY) over game/src+tools+build/qa at HEAD = empty ✓; `SONAR_TOKEN` only as `${{ secrets.SONAR_TOKEN }}` (`sonar.yml:62,76` — `:76` is the second job's echo; grep shows `:62` + comment `:14`, accepted); absolute-path mass accepted (consistent with §5 gates census). |
| B8-18 P2 (log ignore / hydrate) | **PROVEN** — no global `*.log` rule at HEAD (tracked `*.log` files exist, e.g. `docs/reports/logs/errscan-a2/*.log` — grandfathered, as audit says); `.agents/` negation `:60` read; `setup_worktree.sh` `--hydrate` lacks the `/tmp` refusal that `:107-112` has for the default path (read: `/tmp` case guards `WT_ROOT`-derived `TARGET_DIR` only) ✓. |
| Verified negatives (save traversal, exemplars, flock argv, `tools/godot` pin) | **Accepted** — spot-consistent (single fixed save sink claim; `manifest_audit.py` timeout exemplar accepted as cited; Makefile `findstring` guards `:241-272` not re-read). |

## Summary counts

| Audit | IDs | PROVEN | PARTIAL | REFUTED (in whole/part) | FIXED-DIRTY | Not verified |
|---|---|---|---|---|---|---|
| Parsers (103 NEW: P1 27 / P2 76) | 103 + REF rows | 96 | 5 (L1-05 count, L2-04, L2-05, L2-08 count, +L3-02 framing) | 0 items refuted whole; 2 legs refuted (L2-04 loot_actors=0; L2-05 causal chain) | 11 (L1-01,02,03,04; L2-02,04; L3-01,11(part); L6-01) + B8-driven overlap | 2 (L1-19 dyn., L3-14, L3-17 — audit-flagged) |
| Gates A8 | 9 + Top-5 + §2–§6 | 8/9 IDs proven (A8-09 mechanism proven, execution not run) | §1c printerr leg REFUTED; shard split godot 55→53 | 1 leg (§1c printerr) | orphans (Top-1), lefthook gdunit (Top-5) | §7 Godot run result |
| Build B7 | 15 | 11 proven | B7-14 outdated pairs unverified | 0 | B7-02 (check-fast guard — wait: FIXED-DIRTY) | B7-01 dynamic selftest, B7-11/12 live NuGet census |
| Security B8 | 18 | 14 proven | B8-08 census ±2, B8-09, B8-12 path | 0 | B8-01,02,03,04,05,11(part),15(part) | B8-07/16 cited-lines accepted |

(FIXED-DIRTY counts overlap across tables by design — the same dirty commit
addresses items in multiple audits.)

## Refutations & corrections to the audits (complete list)

1. **A1-L2-04 "loot_actors.json is_large_carry=true = 0" — REFUTED.** Actual: 6
   true (quest_actors section). The interactables-side zero is proven.
2. **A1-L2-05 causal leg — REFUTED in effect.** Zero `carry_fields(None)`
   fallbacks occur on live data (0 misses / 0 mismatches over 64 actors);
   `parse_loot` reads raw DTs, so the interactables drop never fed it. Latent
   hazard stands; live-impact framing does not.
3. **A1-L2-08 blank-objective count 7 — off by one.** Live = 8
   (`QG_ThievesDen_Intro` node 2 omitted by the audit).
4. **A1-L1-05 depth census 6 — recount differs.** Independent parent-walk:
   10 records >8, max 11. Mechanism proven; audit's exact list incomplete.
5. **A8 §1c "`FAIL_PRINT_RE` requires `print(FAIL`" — REFUTED.** HEAD regex
   already matches `printerr(`; the two probes flag on assertion shape.
6. **A8 shard split "godot 55" — off by 2** (reconstructed godot = 53;
   py = 61). Total 125 vs pin 124 unaffected.
7. **A8 anti-vacuity numbers `193 suites / vacuous=3`** are at-clean-HEAD
   values; live dirty-tree run is 199/4. Not an error — a timestamped state.
8. **B8 census `subprocess` 52 / `OS.execute` 10** — verifier recount: 54
   Python call sites (0 `shell=True`/`os.system` ✓ both audits agree on the
   security-relevant zeros); `OS.execute` in `game/src` = **1**, in `game/`
   total = 17, in `build/qa` = 11 — the audit's "10 code sites" scope is
   unstated; the load-bearing claim (sole shipped-runtime site = perf_profile)
   is correct.
9. **B8-12 path** — file is `game/src/ai/nav_runtime.gd`, not `core/`.
10. **B8-05 sequencing note** — the dirty fix lane stages
    `oracle_live_dump.jsonl` (`git status: A`) while adding the ignore rule;
    Depth-0 should unstage or accept deliberately.

## BLOCKERs / not verified

- **No Godot execution** (mandate): A8-08/09 discriminators, B7-01 guard
  selftest, §7 pilot run, and all runtime-consumer legs are code-read verdicts.
- **NuGet live censuses** (B7-11 advisories, B7-12 transitive, B7-14 outdated)
  not re-run: pin facts proven statically; advisory liveness accepted from the
  audit + in-repo corroborating comments.
- **Dirty-tree fixes are uncommitted.** Every FIXED-DIRTY verdict above becomes
  PROVEN-fixed only when the lane commits *and regenerates* (several items —
  L1-02 census gate, L2-01 spawn_data, L1-06 scene_links, L3-10 stale outputs —
  remain broken on disk until a normalize at merged HEAD, which this verifier
  did not run per mandate).
- **New orphan `probe_ftue_stage.gd`** (untracked, fix-lane) keeps
  `gate_manifest.py` red in the dirty tree — register or retire before commit.
- `test_parse_producer_re` vacuity (A8 Top-2) is **not** fixed by the dirty
  checker diff: the file is still pytest-shaped while the runner invokes it as
  `python3 <file>` in the exit-only glob — remains the sharpest open P0.
