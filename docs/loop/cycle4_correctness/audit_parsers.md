# A1 — parsers/producers audit (Cycle 4, Depth-1 lead A1)

READ-ONLY audit of `tools/parse_*.py` + `tools/tat-extract/` + `tools/re/`.
Briefed HEAD was `aee166a0`; live HEAD at audit time was `4acab3c2` (leaves
verified against live HEAD). No edits to producers, no `make normalize`,
no Godot runs. Dirty dump2/other-lane files preserved untouched
(`tools/re/oracle_diff.py` inventoried read-only as A1-L6-19).

Method per leaf: ledger cross-check first (`proof_census.md` producer rows,
`census_triage.md` FIX rows in `tools/`, `dump2_review_static.md` §4/§5),
then live read-only dump↔emitted censuses. Classification rule for counting:
**NEW** = numbered finding not previously ledgered (partial-new legs of a
REF item count as NEW and say so); **REF** = duplicate of a prior
BC/PAR/R/proof row, re-verified live but not re-filed. REF rows are listed
per lane and excluded from NEW totals.

## Machine-counted severity table (NEW findings)

| Lane | Domain | P0 | P1 | P2 | NEW total | REF rows |
|---|---|---|---|---|---|---|
| A1-L1 | tables/materials | 0 | 4 | 15 | 19 | prior-ID table (14 IDs) |
| A1-L2 | gameplay/quests/spawners (+loot/containers/clues/interactables) | 0 | 6 | 7 | 13 | 3 |
| A1-L3 | weather/state-tree/input (+settings/ini/umg/unlocks/hearing/locres/stealthball) | 0 | 3 | 14 | 17 | 5 |
| A1-L4 | devices/nav (+collision/curves/cubemap) | 0 | 1 | 16 | 17 | 1 |
| A1-L5 | anim/niagara/vfx/audio/wwise | 0 | 7 | 12 | 19 | 6 |
| A1-L6 | tat-extract C# + pins + tools/re | 0 | 6 | 12 | 18 | 3 |
| **Total** | | **0** | **27** | **76** | **103** | **18 finding-rows + L1 table** |

No P0 in any lane: every headline record count that could be censused
reconciles at HEAD except where a P1 below says otherwise; the damage is
silent field/record loss and fail-open paths, not wholesale breakage.

## Cross-cutting regen ordering (lead-verified)

`Makefile:132-140` NORMALIZERS order (fail-closed loop `:142-147`):
`parse_tables parse_curves parse_materials parse_gameplay parse_locres
parse_quests parse_contracts parse_settings parse_clues parse_devices
parse_containers parse_interactables parse_loot parse_spawners parse_vfx
parse_niagara_overrides parse_unlocks parse_hearing parse_state_tree
parse_weather parse_cubemap parse_project_ini parse_input parse_umg
parse_nav parse_collision parse_wwise extract_audio convert_wwise
parse_audio_control convert_videos parse_anim_meta parse_stealthball_array`.
Comment `:129-131`: parse_anim_meta last by design. Hazards against this
order: A1-L1-03 (tables consumes previous-run materials output),
A1-L2-16 (stale note + clues tatlevel precondition produced by no
NORMALIZERS entry), A1-L5-07 (niagara probe fixtures mask missing levels),
A1-L5-22 (`gen:vfx` directory stamp couples parse_vfx + parse_niagara_overrides),
A1-L5-23 (anim manifest comes from `make anims`, outside the loop).
Stale generated tree vs HEAD producers: A1-L1-06, A1-L2-01, A1-L3-10.

## Consolidated census (≥8 producers, verbatim live counts)

| Producer | Dump side | Emitted side | Drift |
|---|---|---|---|
| parse_tables | 12545 dumps, 0 corrupt → 144 table files / 1576 rows; GA 181, GE 180 | tables/ 160 files / 1596 rows (incl. 16 curves-owned); GA 122, GE 170; levels 107=107 | GA −59, GE −10 (A1-L1-02); scene_links 17/8 live vs 0/0 on disk (A1-L1-06) |
| parse_materials | index 2565 → 1637 material exports (1250 MIC + 387 Material) | 1629 emitted; sidecars 2065 files / 4194 slots | −8 empty-filter (A1-L1-07); skipped_no_exp=928 ungated (A1-L1-08) |
| parse_gameplay | DA_LoudnessModifiers 22 surfaces | 22 | none — fail-closed (`req()` :57-59) |
| parse_quests | contracts 16, missions 11, graphs 18 files / 218 nodes | 16/11/18; loot_quest 45=45 | blank typed objectives 7 (REF BC-06 recount) |
| parse_clues | 22 fact tables / 96 rows; CLS 44 files / 503 entries | 96 facts; 44 sets / 503 entries | counts exact; fail-open legs A1-L2-02/03 |
| parse_containers | 8 CLASSES | 8/8 | UtilityBox unemitted (A1-L2-11) |
| parse_spawners | 4 buckets; 3 spawn-data files / 178 SpawnGroups | 8 bucket entries; spawn_data absent on disk | A1-L2-01 |
| parse_weather | 16 presets, CDO union 62 keys | 16+map, ~30 keys covered | ~32 CDO keys dropped (A1-L3-05) |
| parse_state_tree | 21 trees / 459 states / 467 trans / 566 nodes; 43 leaves | identical | 0 count drift; Tag/prereq fields dropped (A1-L3-07) |
| parse_input | 75 files / 237 rows / 65 IA / 2 DA assets | 65 IA / 237 rows | DA bindings stale-generated (REF R-07) |
| parse_settings / parse_project_ini | 99 loot rows / 76 strings; ini 69 sections / 898 lines | aggregates + 7 prompts; 30 sections | 69 strings, ~15 fields/row; 39 sections unenumerated |
| parse_umg | 225 BPUI dumps | 225 layouts | 0 count drift; unknown_fields deleted (A1-L3-12) |
| parse_anim_meta | AnimSequence 782 + AnimMontage 213 = 995 clips | 995 clips, missing 0 extra 0 | 0 count drift; clip props dropped (A1-L5-01) |
| parse_niagara_overrides | 80 sources; 140 override rows; 149 components | 78 files; 135 params + 5 skipped; 58 components kept | −2 source files, −91 components uncounted |
| parse_vfx | 120 NS_* dumps; 287 params (269 decoded + 18 undecodable) | 120 systems | NET/NPC/NE never globbed (REF) |
| parse_wwise / parse_audio_control | events 3544 (named 1296), buses 130, fx 245, attenuations 23, emitters 90 | all 23 EXPECTED_COUNTS keys match verbatim; audio_control 20/20 match | action types collapsed (A1-L5-16) |
| parse_devices | total 2095 (guildhall 903, old_manor 1164, ftue 26, thieves_den 2) | 2095, crosscheck mismatches 0 | exact; coverage 133/133 reviewed |
| parse_nav | guildhall 2958 tiles / old_manor 1469 / ftue 1558 | manifest polys/verts/offmesh reconcile per map | offmesh `poly` ref unread (A1-L4-05) |
| parse_collision | 3511 bodies (3292 BodySetup + 219 Skeletal); elements 8601 | meshes 1992, body_setups 2935, elements 8601 | body props WalkableSlopeOverride/bNeverNeedsCookedCollisionData dropped (A1-L4-01) |
| parse_curves | 12545 files: 16 standalone / 108 nested / 23 CurveTables | 16 / 108 / 23 | exact; 320 nested keys indexed-not-emitted by design |
| parse_cubemap | 3 cube dirs | 3 cubes / 18 faces / rejected 0 | exact today; fail-open legs A1-L4-10/11 |
| tat-extract census | 12560/12453/107/45/132 classes | matches floors on disk | census stage itself fail-open (A1-L6-03) |

## Verified-clean legs (no finding at HEAD)

- parse_gameplay: loudness 22/22 asserted (`parse_gameplay.py:680`), fail-closed throughout.
- parse_state_tree counts exact (21/459/467/566, leaves 43=6+28+9+0 pinned `:81-104,1397-1440`); consumed-unverified leg is settled PORT_DECISION shadow-only (REF05, not re-reported).
- parse_devices totals exact (2095; coverage 133/133 reviewed, unreviewed 0; `_BIS_ON_ABSENT` surfaced + test-covered `tools/test_turret_base_startson.py:41-77`).
- parse_nav deterministic (sorted keys/links `:485`, chained sha256 `:626/:657`); census gate pins 78/60/4 (`build/qa/check_nav_census.py:362-363`).
- parse_collision element key inventories exactly equal closed `ALLOWED_KEYS`; 8601 elements reconcile.
- parse_curves counts exact; the only dropped fields (`Adjust*`×1 on `C_Sky_Gradient`, `bIsEventCurve`×3) ledgered with reasons (`tools/parser_ignored_params.json:4-7`).
- parse_clues field parity: dump `Clue` keys (12) all mapped (`parse_clues.py:408-436`); `Effects` nonempty 0/503 (benign drop).
- anim/wwise/audio_control pinned counts match live verbatim (see census); wwise+audio canonical `sort_keys` + atomic write.
- Interactables/loot tables: Minor 30→30, Major 24→24, Quest 45→45, zero missing/extra keys (field-level drop is A1-L2-04).

---

## A1-L1 — parse_tables / parse_materials

REF table (prior IDs, verified live, not re-claimed): **BC-08** landed legs
(corrupt-index raise `parse_materials.py:1272`; caps pre-write `:2032-2039`)
with open latent leg (missing index → legacy filter, no exit `:1262-1277`);
**BC-09** producer leg absent (`grep secret tools/parse_tables.py`=0; triage-named
`tools/test_parse_tables.py` does not exist); **BC-12** producer leg present
(`_lockdown_binding_fields` `parse_tables.py:1675-1688`); **BC-16** producer
leg open (`grep generate_collision`=0); **PAR-01** corrupt fail-closed
(`:35-46,5430-5435`, residual → A1-L1-18); **PAR-02** landed (`:267-272`);
**PAR-04** landed (`:57-59,93-105`); **PAR-05/06** landed (`parse_materials.py:1998-2037`);
**PAR-09** landed pre-write (`:1811-1819`, residual → A1-L1-18); **BC-61**
vacuous pin REF (`test_parse_materials.py:103-110`); **BC-18/dump2 R-11/R-09**
adjacent RE-GAPs.

- **A1-L1-01 · P1 · DROP** — `tools/parse_tables.py:5284-5295` (gate `:5291`) accepts `ToolUsageTag`/`ThrowEventTag` only as `str`, but dumps carry `{"TagName": …}` dicts (`extracted/json/Gameplay/Abilities/…/GA_FirecrackerTool_Aim_Primary_C.json` `ThrowEventTag={'TagName':'Tool.Projectile.Event.Primary'}`) → emitted `game/data/generated/gameplay/abilities_runtime.json` has `throw_event_tag`=0, `tool_usage_tag`=0 of 122 GA. Closer: `python3 -c` assert `GA_FirecrackerTool_Aim_Primary_C.throw_event_tag=='Tool.Projectile.Event.Primary'` (fails now).
- **A1-L1-02 · P1 · DROP/FAILOPEN** — `tools/parse_tables.py:5311,5359` (`if rec:`), `_scalable:5187-5208`: GA 181 scanned → 122 emitted (59 dropped; dict-tag-only records, `AdditionalCosts` 35/181 unread, `ActivateAbilityWhenGranted` 19/181 unread), GE 180 → 170 (10 dropped; `_scalable` rejects `CustomMagnitude`, `GEComponents` 157 recs → `grant_components` for 7); census recorded, never gated; consumer `game/src/core/game_data.gd:176-203` loads without asserting. Closer: census assert `ga_dumps==ga and ge_dumps==ge` (now 181≠122, 180≠170).
- **A1-L1-03 · P1 · REGEN** — `Makefile:132` + `tools/parse_tables.py:800-812,2379-2395`: tables runs BEFORE materials but reads `mesh_materials.json`/`materials.json` (previous run) for GLB slot remaps; missing/non-dict input → `({}, {})` silently. First fresh-tree normalize ships stale/absent slot maps; second run differs. Closer: two consecutive normalize runs in scratch tree + sha256 stability of `levels/*.tatlevel.json`.
- **A1-L1-04 · P1 · REGEN** — `tools/parse_materials.py:1248-1256,1282,1161-1170,2039,2239,2255`: `tex_by_stem` `setdefault` over unsorted `rglob("*.png")` (2550 PNGs, 80 colliding stems e.g. `t_white`×3), dumps scanned unsorted, outputs `json.dumps` without `sort_keys` → texture picks/bytes vary by fs order, `--check` flakes. Closer: sorted scans + `sort_keys=True`; `python3 tools/parse_materials.py --check` in fresh clone passes.
- **A1-L1-05 · P2 · DROP** — `tools/parse_materials.py:1824-1838`: parent inheritance truncates at `depth>8` with no counter; 6 live records at depth 9–10 (MI_BodyCarpetOvalA/B, MI_PatternCarpetOvalA/B + Violet variants) lose root ancestors. Closer: depth-census assert max ≤ cap or counted truncation list in output.
- **A1-L1-06 · P2 · DRIFT** — `tools/parse_tables.py:4920-4970` vs `game/data/generated/scene_variants.json`: live producer returns 17 scenes / 8 sets, on-disk `scene_links` scenes=0 sets=0 (generated predates R-15 producer; no gd consumer — bounded). Closer: regen + `python3 tools/parse_tables.py --check` exit 0.
- **A1-L1-07 · P2 · DRIFT** — `tools/parse_materials.py:1970-1997`: empty-filter drops 8 of 1637 material packages uncounted (named in leaf census, e.g. `M_Cloud_Lightfunction`, `M_FTUE_Infographic_Mediaplayer_Video_Mat`). Closer: assert emitted == indexed − explicit allowlist in `test_parse_materials.py`.
- **A1-L1-08 · P2 · FAILOPEN** — `tools/parse_materials.py:1306-1308,2043-2046`: `skipped_no_exp=928` printed only, zero gate/audit consumers (grep tools/audit*, check_*, Makefile, build/qa = 0); a material dump losing its `Type` export lands here indistinguishably. Closer: split expected/unexpected counter + gate unexpected > 0.
- **A1-L1-09 · P2 · DROP** — `tools/parse_materials.py:339-352` (guards `:1396-1441,:1496-1499`): unresolved texture refs skipped silently (TPV 51/2375, TSD stem-miss 50/3682, no counter). Closer: print `tpv_unresolved`/`tsd_miss` counters matching sidecar census.
- **A1-L1-10 · P2 · COUNTER** — `tools/parse_materials.py:2079-2088,2154-2170,2247-2254`: mesh-slot loss counted but ungated (`dropped_authored`=150 slots, 18 sidecar-fallback meshes; consumer `level_loader.gd:949-966` reads provenance for existence only). Closer: cap/gate on both counts in `test_parse_materials.py`.
- **A1-L1-11 · P2 · DROP** — `tools/parse_materials.py:681-687,825-829`: unread CED arrays with no coverage record (`DynamicSwitchValues` non-None 507/1637; groups 5/6/2/4/7 never read; only static switches emitted). Closer: census assert every CED array key is read or coverage-recorded.
- **A1-L1-12 · P2 · DROP** — `tools/parse_tables.py:5039-5115`: timelines emit `FloatTracks` only; `VectorTracks` (6), `LinearColorTracks` (3), `EventTracks` (3), `bLoop` (10) dropped (emitted census 66 classes / 85 timelines / 96 tracks / 261 keys). Adjacent BC-13 runtime RE-GAP; producer leg new. Closer: track-kind count assert dump vs emitted.
- **A1-L1-13 · P2 · DROP** — `tools/parse_tables.py:308-335`: export-level fields never emitted (`StringTable.TableNamespace` 57 ST, `Properties.RowStruct` 64 DT, `ParentTables` 4 CDT, `CurveTableMode` 23). Closer: per-field emitted-key census assert in `test_parse_tables_*`.
- **A1-L1-14 · P2 · FAILOPEN** — `tools/parse_tables.py:413-414,428-434,4894-4907`: aux builders fail open silently (`build_level_transforms` uncounted skips; `build_glb_stem_index` missing dir → `{}`; `copy_fonts` missing Fonts dir → silent return); FontFace metadata unread (REF dump2 R-09). Live 64 ufont = 64 ttf (latent). Closer: missing-input fixture asserting non-zero exit or explicit zero-count gate.
- **A1-L1-15 · P2 · REGEN/FAILOPEN** — `tools/parse_tables.py:1893-1924`: `map_dump_files()` depends on `$TAT_MANIFEST`/Steam path; manifest present → 107=107=107 (live ✓), absent → heuristic 103 (Δ4 levels unlogged); manifest-listed-undumped filtered by `is_file()` silently. Closer: count `manifest_umaps vs dumps_found`, refuse/warn on Δ≠0.
- **A1-L1-16 · P2 · COUNTER** — `tools/parse_tables.py:4727` area: printed-but-ungated counters (`bp_mesh_unresolved`, `total_level_instances_unresolved`, `total_streaming_unresolved`, `mid_unresolved` sidecar `:4875-4889` exit 0, `BASIS_REPAIRED_COUNT` print-only) vs gated neighbours that raise. Closer: per-counter gate pin in producer test.
- **A1-L1-17 · P2 · REGEN** — `tools/parse_tables.py:468-472,346-392,5041-5042`: BP index/templates/timelines scans unsorted first-wins/last-wins (81 duplicate stems, e.g. `M_Sparks`×4); level emission itself sorted. Closer: duplicate-stem census 0 or explicit resolution; `--check` in second checkout.
- **A1-L1-18 · P2 · COUNTER** — `tools/parse_materials.py:2239,2255` vs raise `:2274-2279`: PAR-09 residual — mesh-sidecar corruption raises only AFTER `mesh_materials.json`+provenance written (material-dump corruption correctly raises pre-write `:1814-1819`). Closer: corrupt-sidecar fixture asserting outputs unchanged.
- **A1-L1-19 · P2 · DRIFT** — `tools/parse_curves.py:3-14` vs `tools/parse_tables.py:335`: shared `tables/` tree (160 files = tables 144 + curves-owned 16); tables `--check` scope over curves-owned files unverified (not run). Closer: clean-tree `--check` must define/exclude curves-owned paths explicitly.

## A1-L2 — gameplay/quests/spawners/loot/containers/clues/interactables

Ledger: proof_census producer rows UNPROVEN (quests/spawners REPAIR) — this
audit supplies the owed data-row re-cite. **REF BC-06** (A1-L2-08), **REF BC-07**
(A1-L2-09), **REF-partial BC-12** (A1-L2-10), **REF R-16** producer leg closed,
regen leg = A1-L2-01.

- **A1-L2-01 · P1 · REGEN/DRIFT** — `tools/parse_spawners.py:500` emits `"spawn_data": collect_spawn_data(EX)` (`:534-570`; dump 3 files / 178 SpawnGroups reproduced read-only), but on-disk `game/data/generated/gameplay/spawners.json` keys lack `spawn_data`; `tools/test_parse_producer_re.py:273-307` tests the function only. Closer: regen at merged HEAD + assert `spawn_data` in generated output.
- **A1-L2-02 · P1 · FAILOPEN** — `tools/parse_clues.py:154-160` `LocTable` silently yields empty rows when `en.csv` missing (quests fails closed `parse_quests.py:230-243`); empty lookup → `facts_without_text` (live 2) under `validation.ok=true`, consumed as blank `journal_text` (`game_state.gd:1096-1118`). Closer: mirror quests fail-closed guard + missing-CSV test.
- **A1-L2-03 · P1 · FAILOPEN** — `tools/parse_clues.py:1102-1105` writes `clues.json` BEFORE failure exit `:1112-1115` (the defect quests fixed at `parse_quests.py:1731-1736`). Closer: validate-before-write, quests pattern.
- **A1-L2-04 · P1 · DROP** — `tools/parse_interactables.py:85-94` `norm_loot_entry` emits 7 of 18 dump row fields for all 99 DT rows (`DisplaySprite`, `LootStaticMesh`, `PickupGameplayCueOverride`, `CarriedGameplayEffect` dropped, no gd consumer; `ActorClass`/`AutoConvertToMoney`/`ClueSet`/`QuestLocationTag` rescued for Quest tier only at `parse_quests.py:552-562`). Live proof: Major `IsLargeCarry=true` rows = 5, yet `loot_actors.json` `is_large_carry=true` = 0 and interactables entries carrying the key = 0. Closer: emit full row field-set (or drop-counter) + field-parity test.
- **A1-L2-05 · P1 · FAILOPEN** — `tools/parse_loot.py:202-210` `carry_fields(None)` silently defaults `is_large_carry=False, slot_size_override=1` on tier/row mismatch (`:304/:342`), no counter in `fallback` (`:439-442`); mechanism behind A1-L2-04's zero. Closer: count carry-misses; fail closed for bucket actors.
- **A1-L2-06 · P1 · DROP** — `tools/parse_quests.py:461-486` `load_contracts` drops `CompleteJournalEntry`/`IntroJournalEntry` (nonempty 16/16, `CDT_Contracts.json` `Contract.Main.1`), `PostMatchSuccessText` (missions emit it `:505-506`, contracts don't), `QuestTag` (16/16), `ObjectiveFailedEncounterText`; consumer `game_state.gd:1096` reads clues facts only. Closer: emit fields or drop manifest; extend `tools/test_parse_quests.py`.
- **A1-L2-07 · P2 · DROP** — `tools/parse_quests.py:490-525` `load_missions` drops `ObjectiveDisplayImage` + `QuestTag` (dump `CDT_Missions.json`, e.g. `Mission.Example.Vault`). Closer: same emission/counter treatment as A1-L2-06.
- **A1-L2-08 · REF BC-06 · P1 · DRIFT** — live blank typed objectives = **7** (not triage's 23): `QG_Guildhall:ObjectiveNode_2`, `QG_Guildhall_LootTheRoom:21/22/23`, `QG_OldManor_LootTheRoom:15/16/17`; producer emits `objective_text=""` (`parse_quests.py:367-391`), validation never fails on it (`:1590-1617`). Closer: per BC-06 emit display strings / fail closed; correct 23→7.
- **A1-L2-09 · REF BC-07 · P1 · FAILOPEN** — generated `quests.json` `Mission.OldManor.Vault` still contains literal `{Item}` with `runtime_substitution_gap=["Item"]`, ok=true (`parse_quests.py:103-112,1604-1613`); consumer `game_data.gd:1003-1013` substitutes only duration tokens → `{Item}` paints verbatim. Closer: per BC-07 substitute at producer or fail-closed count.
- **A1-L2-10 · REF BC-12 · P2 · COUNTER** — `spawn_data` has no gd consumer (grep `game/src/`=0; admitted `parse_spawners.py:498-499`), prescribed `test_cycle4_dead_rows.gd` does not exist, `sources` (`:493-496`) lists 22 `DA_SpawnBucket_*` globs while `BUCKET_KIND` (`:186-191`) processes 4 (8 entries). Closer: scope `sources` to `BUCKET_KIND`/annotate; wire-or-counter `spawn_data`.
- **A1-L2-11 · P2 · DROP** — `tools/parse_containers.py:60-69` closed 8-class allowlist; `BP_UtilityBoxA_MinorLoot_C` (live dump under `extracted/json/Art/Environment/Urban/Industrial/`) excluded by token design (`:280-282`), recorded only in a lane report; `_isSpawnedActorMapTracked=true` dropped by `spawner_entries` (`:115-127`). Closer: emit or output-counter both.
- **A1-L2-12 · P2 · FAILOPEN** — `tools/parse_containers.py:195-196` missing Super-chain file silently breaks to `disabled_component` (`:208-212`), chain cap 8 (`:190`) truncates silently, `lock_config` miss → `{}` (`:233-245`) unwarned (live 3/8 `lock_config={}`). Closer: warn+counter on break/cap/miss; truncated-chain test.
- **A1-L2-13 · P2 · FAILOPEN** — `tools/parse_clues.py:883-887` + `tools/parse_quests.py:858-862` return `{}` silently when `St_Clues_TextReplacement.json` absent (live 9 keys both sides); clues tutorial-missing (`:553-557`) warning-only yet inflates `dead_facts` under ok=true. Closer: fail closed on absent shipped source.
- **A1-L2-14 · P2 · COUNTER** — emitted-but-unconsumed counters (grep `game/src/`, tests, check_*, build/qa = 0): containers `slot_count` (`parse_containers.py:319`), interactables `count`/`spawn_pool_count` (`:406-423`), quests `lock_combination_count`/`select_count` (`:760-764`), loot `fallback.skipped_blueprints` (`parse_loot.py:441`), quests objective `unknown_fields` (`:395`, live all-empty). Consumed correctly: `dead_fact_ids`/`suppressed_fact_ids` (`game_data.gd:1395-1396`). Closer: wire-or-remove via `generated_key_contracts.json`.
- **A1-L2-15 · P2 · FAILOPEN** — `tools/parse_interactables.py:136-152` silently prefers generated CT_LockpickDamage over raw dump (source only at `:396`); `find_default_object` (`:155-164`) returns `{}` on miss and GA-lockpick fields (`:167-187`) are outside the `_run` fail-open gate (`:360-389`). Closer: warn on fallback; gate GA fields.
- **A1-L2-16 · P2 · REGEN** — stale order NOTE `tools/parse_quests.py:223-232` claims normalize runs parse_quests BEFORE parse_locres — contradicted by `Makefile:132-133` (locres precedes quests). Real hazard: `parse_clues.py` depends on `game/data/generated/levels/*.tatlevel.json` (`:267,725,876`) which no NORMALIZERS entry produces → fresh-checkout normalize degrades to warnings-only exit 0. Closer: fix comment; document/assert tatlevel precondition or fail closed.

## A1-L3 — weather/state_tree/input/settings/ini/umg/unlocks/hearing/locres/stealthball/contracts

REF rows: **A1-L3-REF01** BC-53 P2 (`parse_settings.py:406-410` `"quest": 1`);
**REF02** BC-102 P2 UMG parsed-not-consumed (225 layouts, `parse_umg.py:483,512`);
**REF03** R-07 P2 DA bindings fixed in producer (`parse_input.py:390-501,887`),
generated `input_actions.json` stale (0 hits) — regen owed, see A1-L3-10;
**REF04** P1 `C_Ranking_EscapeOrderBonus` FloatCurve never parsed (path only,
dump2 §2.4/proof REPAIR); **REF05** P1* StateTree targeting shadow-only settled
PORT_DECISION — not a bug, do not regress-report.

- **A1-L3-01 · P1 · DROP/reward-substitution** — `tools/parse_contracts.py:352-358` discards each contract row's own `Rewards` (16/16 Money=1000 in `DT_Contracts_1_to_16.json`), substitutes map mission reward → `Contract.Main.1` emitted **0** vs authored **1000** (other 15 coincide); comment `:352` "carries no Rewards entries" is false on live data. Closer: emit `money_reward(row)` per contract (fn exists `:135-144`, unused for contracts) + fail-before test vs DT row.
- **A1-L3-02 · P2 · DROP** — `tools/parse_contracts.py:297-314` drops `OutroEncounterVO` 3/16, `PostOutroCustomScreenWidget` 1/16, `IntroJournalEntry`+`CompleteJournalEntry` 16/16, `ObjectiveDisplayImage` 14/16 (partially mitigated by `parse_quests.py:337,374,481,505-519` + `game_data.gd:1325`). Closer: emit or ledger each in `parser_ignored_params.json` with consumer grep.
- **A1-L3-03 · P2 · FAILOPEN** — `tools/parse_contracts.py:208-220`: missing mission row → `{}` → `durations=[0,0,0]` (unlimited) + empty texts, no warn/counter, exit 0 (consumer `game_data.gd:1093-1098` falls back to ftue). Closer: Fail on missing row (cf `parse_settings.py:274-279`).
- **A1-L3-04 · P2 · FAILOPEN/dead-counter** — `tools/parse_contracts.py:157-172,344-349`: missing QG → WARN+`[]`, `mission_loot_goals` omitted, exit 0; runtime invents `[4000,6000,8000]` (`game_data.gd:25`); `defaulted_maps` (`:239,380-384`) WARN-only, grep consumers=0. Closer: emit counters in payload + gate, or Fail when extracted present.
- **A1-L3-05 · P1 · DROP (weather)** — `tools/parse_weather.py:413-583` allowlist drops CDO fields present in 16/16 presets (`LightningDelay/Color/Intensity`, `DelayNextLightning`, `ChimneySmokeColor`, `AuroraBorealisVisibility`, `GuardAirshipsVisibility`, `SkysearchSpotlightsVisibility`, `WindIntensityRTPC`, `RainIntensityRTPC`, `MPC_WeatherParameters`, `WeatherAkEvent`, `TrackNearbyPhysicalSurfaceTypes`+`MaxDistance=2500`; 12/12: `Cloud speed`, `LayerHeight`, `Sun / Moon Position`, curve refs); consumer grep in `weather_profile.gd`/`weather_visuals.gd` = 0. Settled sky contract untouched — missing-data, not veil/lift. Closer: emit fields (or ledger) + consumer.
- **A1-L3-06 · P2 · FAILOPEN/REGEN (weather)** — `tools/parse_weather.py:177-217` `_sky_gradient_keys()` returns `None` on missing/corrupt `C_Sky_Gradient.json` (catch `:190-195`) → `horizon_curve_gradient: null`, exit 0; `manager_overrides` (`:596-601`) + `count_exports` (`:623-629`) swallow errors → `{}`/`0` → invented `evidence_inferred`/`parser_default` presets (`:652-717`). Closer: Fail (or counted payload field) when gradient dump absent/corrupt; gate `parser_default`.
- **A1-L3-07 · P2 · DROP (state_tree)** — `tools/parse_state_tree.py:793-831` drops per-state `Tag` (ST_Guard 3 non-None of 126), `bCheckPrerequisitesWhenActivatingChildDirectly` (True×18 Guard, ×3 Civilian), `ParameterTemplateIndex` (126 distinct), `ParameterBindingsBatch` (9 non-65535); asset schema/IDs dropped (acceptable). Counts otherwise exact. Closer: emit `tag`+`check_prerequisites` per state; asset-schema ledger entry.
- **A1-L3-08 · P2 · DROP/ledger-gap (project_ini)** — `tools/parse_project_ini.py` covers 30/69 sections (5 bespoke + 25 `tat_tuning` `:203-229`); 39 uncovered incl. `/Script/OSEAI.*`, `/Script/OSECore.*`, `OSELightDetection`, `CheatScript.HardMode/MediumMode`, `EnvironmentConfig`, `Staging`; ledger `parser_ignored_params.json:parse_project_ini` does not enumerate them (grep=0 each). Closer: enumerate all 39 with reasons, or emit `tat_tuning` for TAT-adjacent OSE sections.
- **A1-L3-09 · P2 · DROP (settings)** — `tools/parse_settings.py:157-196` `tier_settings()` emits aggregates only; per-row fields dropped (~15 of 18 union ×99 rows: `TimeTakenToSteal`, `AutoConvertToMoney`, `IsQuestRelated`, `QuestLocationTag`, `ClueSet`, `CarriedGameplayEffect`, `PickupGameplayCueOverride`, `DisplayName/Sprite`, `LootStaticMesh/ActorClass`); `ST_Interactables` 76 entries → 7 `PROMPT_KEYS` (`:102-110`) emitted, 69 dropped uncounted; XP `DisplayName` + `CT_XPToLevel` curve keys dropped (`:322,:331-335`). Fail-closed otherwise (`:117-130`). Closer: ledger each dropped field w/ consumer grep.
- **A1-L3-10 · P2 · REGEN (stale generated)** — producers newer than outputs: `parse_weather.py` 02:13 > weather/*.json 00:47; `parse_state_tree.py` 02:20 > `guard_behavior.json` 00:47; `parse_input.py` 02:21 > `input_actions.json` 00:47 (generated predates HEAD edits `aee166a0`); verified consequence = REF03 `ability_bindings` absent. Closer: `make normalize` at merged HEAD (never in symlinked worker), then `producer_cli --check` per parser (exists `tools/producer_cli.py:88`).
- **A1-L3-11 · P2 · FAILOPEN (locres)** — `tools/parse_locres.py:124` out-of-range LUT → `""` uncounted; `:71,75` `errors="replace"` silent; `:127` duplicate `namespace.key` overwrites silent; `:90-91` accepts v3, parses as v2 (CityHash64 differs). Missing locale correctly fails (`:176-181`). Closer: count empty/dup/replace; Fail on v3 or implement CityHash64.
- **A1-L3-12 · P1 · DROP/dead-counter (UMG)** — `tools/parse_umg.py:203,301` `del out["unknown_fields"]` after counting; `:411-417,553-562` emits `unsupported_types` + `coverage.by_widget` → `game/data/generated/ui/layout_dispositions.json`; consumer grep in `game/src` = 0. Every unrecognised widget field vanishes; counter itself ungated. Closer: emit `unknown_fields` per widget (or Fail on new field) + wire consumer/gate to dispositions.
- **A1-L3-13 · P2 · DRIFT-note (UMG)** — dumps 225 `BPUI_*.json` = emitted 225 layouts: no count drift; field drop is A1-L3-12, consumed-unverified is REF02 — do not double-count. Closer: UMG graph dump (BC-102).
- **A1-L3-14 · P2 · DROP (unlocks, NOT VERIFIED)** — `tools/parse_unlocks.py:456` expected-columns pin fails closed (good), category counters emitted (`:644-647`), consumer ZERO-PROV per proof_census; per-row non-shop authored fields **not field-diffed this pass**. Closer: field-union diff dump rows vs `unlocks.json` rows + per-field consumer grep.
- **A1-L3-15 · P2 · FAILOPEN (hearing)** — `tools/parse_hearing.py:498` returns `{"available": False, "reason": "devices_runtime.json not generated"}` instead of Fail when runtime file absent (normalize order guarantees presence, `Makefile:133-140`); `runtime_unmatched` (`:540`) + stats (`:676-685`) emitted sorted (good). Closer: Fail when absent at normalize, or counted payload field + gate.
- **A1-L3-16 · P2 · REGEN/FAILOPEN (stealthball)** — `tools/parse_stealthball_array.py:283,286,313,403`: missing-slice handled via `status` by design (`:31`); `--require-payload` exists (`:40`) but plain normalize doesn't pass it → payload-absent runs stay green. Closer: require flag in Makefile/gate or Fail on missing manifest in normalize.
- **A1-L3-17 · P2 · FAILOPEN (locres, NOT VERIFIED counts)** — A1-L3-11 stands as code-read; entry/empty/dup counts not measured (import not run). Closer: read-only import-count empties/dups per locale at fix lane.

## A1-L4 — devices/nav/collision/curves/cubemap

Ledger: `proof_census.md:516,519,520,521,529` all five UNPROVEN with census
closer — supplied below. Only FIX row in domain is BC-04 (**A1-L4-18 REF**,
producer leg complete: `BeamLength=540.364014` in generated
`devices_runtime.json` via `parse_devices.py:1174-1177`; residual consumer-side
`security_beam.gd:88-91,77,111-112`).

- **A1-L4-01 · P1 · DROP/COUNTER** — `tools/parse_collision.py:254-261,446-450`: body-level props allowlist-copied, unknowns ignored (vs closed element validation `:351-356`); dump bodies carry `WalkableSlopeOverride`×2 + `bNeverNeedsCookedCollisionData`×26 never emitted (`_body_json:564-582`), zero consumers; `parse_collision` absent from `parser_ignored_params.json` so `check_parser_coverage.py:63-81` never gates it — future extractor BodySetup fields vanish silently. Closer: Fail/census unknown body props + coverage leg, ledger both fields.
- **A1-L4-02 · P2 · DRIFT** — `tools/parse_collision.py:118-122` docstring split (310/44) stale vs generated counts `packages=334, complex_as_simple=293, no_collision=41` (logic `:653-674`). Closer: recount + correct docstring.
- **A1-L4-03 · P2 · DROP (documented)** — `tools/parse_collision.py:394-396`: convex `IndexData` (5922/5922, 5919 nonempty) emitted only under `--with-index-data`; generated `index_data_included=false`. Closer: none unless hull-index fidelity opens.
- **A1-L4-04 · P2 · DROP** — `tools/parse_collision.py:337-343` `_quat` checks missing-only (vs strict `_vec3:292`); `IsNormalized/Size/SizeSquared` extras ×5922 dropped. Closer: close key set or ledger the three derived keys.
- **A1-L4-05 · P2 · DROP** — `tools/parse_nav.py:305-326` `collect_offmesh` never reads dump `poly` host-poly ref (×448: 221+216+11); consumer `nav_runtime.gd:120-162` builds links from endpoints. Closer: emit or ledger host-poly ref in `<map>.pairs.json`.
- **A1-L4-06 · P2 · DROP (latent)** — `tools/parse_nav.py:267-277` validates `poly_flags` then `write_bin:558-589` drops them; lossless today (all 24344 polys flag=1). Closer: emit flags array or census-assert all==1.
- **A1-L4-07 · P2 · DROP (latent)** — `tools/parse_nav.py:464-468`: comment says "highest count, then smallest", code sorts ascending and takes `[0]` (smallest only); measured `clusters_with_disagreeing_rep=0` all maps → zero impact today. Closer: implement majority-then-smallest or fix comment.
- **A1-L4-08 · P2 · FAILOPEN (latent)** — `tools/parse_nav.py:281-289,300,642-647`: missing-field defaults skip poly-total/verts/manifest checks (vs fail-closed `area_table:146-152`); all fields present at HEAD. Closer: require keys like `area_table`/`require_nav_config`.
- **A1-L4-09 · P2 · FAILOPEN (latent)** — `tools/parse_curves.py:139-143,302-304,366-372`: `_load` swallows corrupt dumps silently (measured loadfail=0 over 12545 files). Closer: counted prints like `parse_devices.py:578-580`.
- **A1-L4-10 · P2 · FAILOPEN** — `tools/parse_cubemap.py:233,268-269`: index written BEFORE `SystemExit(1)` on rejected cubes → rejected cubes omitted from persisted file consumer `cubemap_loader.gd:38` reads as valid (rejected=0, 3/3 today). Closer: exit before write / temp-write+rename.
- **A1-L4-11 · P2 · FAILOPEN** — `tools/parse_cubemap.py:213-217,270`: missing extractor tree → empty index exit 0 (documented `:31-34`); guard exists only at extract time (`Makefile:116-122`), not normalize; consumer falls back `available=false` (`cubemap_loader.gd:105-148`). Closer: fail/gate-count when `SRC_DIR` absent during normalize.
- **A1-L4-12 · P2 · FAILOPEN (latent)** — `tools/parse_cubemap.py:93-176,112,74-77`: `srgb/slices/face_order/ue_face_order/schema` never read (lossless today, drift silently overridden); `transfer` defaults `"linear"`; `_face_means` silently skips malformed faces uncounted (partial sets=0 today). Closer: validate against constants; count skipped faces.
- **A1-L4-13 · P2 · FAILOPEN (gate-covered)** — `tools/parse_devices.py:2662-2663,2718-2720,2633,578-580,626-635`: census MISMATCH prints but `_run` returns 0; corrupt dumps stdout-warned only. Mitigated by `check_devices_runtime.py:260-272` (`Makefile:190`); HEAD exact (2095, mismatches 0). Closer: return nonzero on MISMATCH.
- **A1-L4-14 · P2 · FAILOPEN** — `tools/parse_devices.py:953-954,431-432`: missing `hearing_stim_table` → `{}` silent (corrupt path prints `:959`); `contract_sublevels_for_map` absent contracts → `[]` silent (mitigated by normalize order `Makefile:133-134`). Closer: print+count on missing stim file.
- **A1-L4-15 · P2 · REGEN (latent)** — `tools/parse_devices.py:621,651-652`: unsorted `rglob("BP_*.json")`, duplicate class first-wins silently (742 files → 740 classes, 2 dups neither device-family, impact 0 today). Closer: `sorted(rglob)` + warn/fail on duplicate device classes.
- **A1-L4-16 · P2 · DROP/COUNTER** — `tools/parse_devices.py:2154-2228`: coverage censuses actor+CDO props only; component exports read solely for `TrapActionsToTrigger` (`:1905-1936`), `_powerSource` (`:1858-1868`), vault `_mode` (`:1266-1275`); component inventory electrical ×2480 / trap ×1087 lists — `OnPoweredChanged` (delegate binding) dropped uncensused. Closer: extend census to component props or ledger `OnPoweredChanged` in `IGNORED_DEVICE_PARAMS` (`:87-170`).
- **A1-L4-17 · P2 · REGEN** — `parse_nav` (`:674-689`), `parse_collision` (`:852-874`), `parse_curves` (`:454-459`) lack `--check` byte-compare mode (devices/cubemap funnel via `producer_cli.check_build`, `tools/producer_cli.py:88-94`); mitigated by audit-baseline sha256 pins (`audit_baseline.json:221,268,282,303,446`). Note: `gen:tables` pinned under both parse_curves `:293` and parse_tables `:594`. Closer: funnel remaining three through `producer_cli` (#134 pattern).
- **A1-L4-18 · REF BC-04** — producer leg complete (see lane header); closer is existing consumer test `test_cycle4_foyer_beams.gd`, not producer work.

## A1-L5 — anim/niagara/vfx/audio/wwise

(`parse_anim*` glob = only `parse_anim_meta.py`.) REF rows: **A1-L5-02/05**
BC-101/dump2 §4.2, **A1-L5-10** R-13/BC-15, **A1-L5-11** BC-15, **A1-L5-14**
BC-10, **A1-L5-15** BC-11 (partial; live dead RTPCs = 2, triage said 3).

- **A1-L5-01 · P1 · DROP** — `tools/parse_anim_meta.py:326-336` emits only `{asset,kind,length,notifies,sections,slots,source_file}`; dump census over 995 clips: `Skeleton` 995, `bEnableRootMotion` 414, `AuthoredSyncMarkers` 316, `BlendIn` 99, `BlendOut` 62, `AdditiveAnimType` 60, `bLoop` 6, `RateScale` 2 — none emitted; consumer `animation_library.gd:411-412` mirrors emitted keys only. Closer: emit root-motion/blend/loop/rate (or census in `check_anim_meta.py`) + test.
- **A1-L5-02 · REF BC-101 · P1 · DROP** — `tools/parse_anim_meta.py:201-238,241-254`: `NextSectionName` (235/235), `LinkedMontage/Sequence`, `slotIndex`, slot `AnimTrack` (214/214) dropped; consumer `animation_library.gd:438-441` name/start/end only, clip `slots` zero runtime readers. Closer: BC-101 AnimBP dump + emit chain/slot-track map.
- **A1-L5-03 · P1 · FAILOPEN/dead-counter** — `tools/parse_anim_meta.py:166-184`: classed notifies with non-dict `Properties` silently `payload={}` (live 1495 empty-payload classed of 1860; total empty 3229/3594; `warnings=[]`); consumer `anim_notify.gd:67-80` reads class/time/duration only — payload (365 nonempty, e.g. `AkPlayerEvent.Event` 138) never read. Closer: count `properties_missing` + warn; consumer reads `Event` or producer drops claim.
- **A1-L5-04 · P2 · DROP** — `tools/parse_anim_meta.py:189-197`: notifies emit 5 keys; dump has 26 keys ×3594 (`TriggerWeightThreshold`, `NotifyTriggerChance`, `TrackIndex`, `slotIndex`, …). Closer: emit gating fields or document out-of-contract in schema.
- **A1-L5-05 · REF BC-101 · P1** — `tools/parse_anim_meta.py:49` `ANIM_TYPES` sequence/montage only; live dump `AnimBlueprintGeneratedClass` 50 + `BlendSpace` 8 + `BlendSpace1D` 5 + `AimOffsetBlendSpace` 1 never parsed (proof_census UNPROVEN `:513`). Closer: AnimBP/blend-graph dump (`census_triage.md:258`).
- **A1-L5-06 · P1 · FAILOPEN/count-drift** — `tools/parse_niagara_overrides.py:241-246,203-206`: missing BP dumps omitted from `files` uncounted (80 sources → 78 files; runtime counts at `niagara_params.gd:456-475` but payload not self-auditing); unreadable `.tatlevel.json` → `continue` uncounted. Closer: emit `missing_sources[]` in payload.
- **A1-L5-07 · P1 · REGEN/FAILOPEN** — `tools/parse_niagara_overrides.py:219-226,232-234`: 5 hardcoded probe fixtures always added; empty-guard fires only if `sources` empty → standalone/pre-tables run writes 5-source artifact exit 0 (masked only by `Makefile:135` order). Closer: fail when `LEVELS` missing or level-sourced count = 0.
- **A1-L5-08 · P2 · DROP** — `tools/parse_niagara_overrides.py:256-267,124-132`: 91/149 components dropped uncounted (86 empty params, 4 DataInterfaces-only, 1 ParameterData-only); `decode_override` `{}` untallied (row accounting exact 140=135+5). Closer: emit `dropped_components` by reason.
- **A1-L5-09 · P2 · DROP** — `tools/parse_niagara_overrides.py:271-278`: component transform (`RelativeLocation` 57, `RelativeRotation` 16, `bVisible` 3, …) never emitted; consumer shape `niagara_params.gd:445` has no transform. Closer: emit or document loader-owned.
- **A1-L5-10 · REF R-13/BC-15 · P1 · DRIFT** — `tools/parse_vfx.py:511` globs `NS_*.json` only; live `NET_*` 13, `NPC_*` 8, `NE_*` 2 (`NE_Lightning_Projectile`, `NE_RespawnRitual`) never globbed; consumer doc `niagara_library.gd:316`. Closer: glob NET/NPC/NE or fail-closed census (dump2 R-13 `:329`).
- **A1-L5-11 · REF BC-15 · P1 · DROP** — `tools/parse_vfx.py:211-255` `_parse_renderer`: sprite `ColorBinding` 311 / `SpriteSizeBinding` 311 / `PositionBinding` 303… and mesh `PositionBinding` 85 / `ScaleBinding` 84… none emitted; consumer `niagara_library.gd:137-307` material/meshes/overrides only. Closer: BC-15 Niagara graph dump (`census_triage.md:172`).
- **A1-L5-12 · P2 · dead-counter** — `tools/parse_vfx.py:462-504,579-585`: `exposed_parameters`/`compiled_variables`/`curve_luts`/`material_resolution` emitted (120 systems) with zero `game/src` readers (grep=0); consumer record `niagara_library.gd:282-297` keeps name/class/sprite/folder/materials/renderer_kinds/mesh/ribbon. Closer: wire defaults into `niagara_params.gd` or mark catalogue-only.
- **A1-L5-13 · P2 · FAILOPEN** — `tools/parse_vfx.py:509,518-521`: `MATERIALS_JSON.read_text()` unhandled (standalone → traceback); `_parse_system is None` → WARN+`continue`, system absent from count. Closer: clean SourceError + skipped-file census.
- **A1-L5-14 · REF BC-10 · P1** — `tools/parse_wwise.py:691-719,526-527`: 23 curves emitted, 46 prop-75 ids nulled (live `events_with_attenuation` 1580, null 1964/3544); dump `RTPCs` 23/23, `ConeParams` 4, curve `Size` 112 dropped; consumers `audio_wwise.gd:500-548,1042-1048` (dB-only), `audio_manager.gd:1240-1264` legacy 60m fallback. Closer: per BC-10 (`census_triage.md:167`).
- **A1-L5-15 · REF BC-11 (partial) · P1** — producer counts dead legs (2248 unnamed events, fx IR unresolved 11/38, 48 looping emitters unemitted, `removed_dead_rtpcs`=2 at `parse_audio_control.py:1126-1138` — BC-11 said 3, drift unreconciled) but consumer count accessors (`audio_wwise.gd:271-272`, `audio_control.gd:282-311`) have zero callers; `removed_dead_rtpcs` zero readers. Closer: reconcile 3→2, surface dead counters at load, bind-or-count (`census_triage.md:168`).
- **A1-L5-16 · P1 · DROP** — `tools/parse_wwise.py:498-560`: EventActions collapsed to Play bool + first-Play bus/attenuation; dump actions 4313 = Play 3386, Stop 877, SetGameParameter 27, ResetBypassEffectSlot 7, PlayEvent 5, Seek 3, others 2 ea. Twin `parse_audio_control.py:746-789` drops action type+values (`:781-789`). Live `missing_actions=0/4313` (latent). Closer: emit per-event `{type, referenced_id, param}`.
- **A1-L5-17 · P2 · dead-counter/REGEN** — `tools/parse_wwise.py:285-292,1403-1410,565-569` bank conflicts warn-only vs twin `parse_audio_control.py:221-236,264-269` hard-raises `ControlConflict`; `event_stats.missing_actions` never emitted (live 0). Closer: align wwise to raise or emit conflict counts.
- **A1-L5-18 · P2 · DROP** — `tools/parse_wwise.py:134-146` `NODE_TYPES` walk-only; live `SoundSfxVoice` 7408, `RandomSequenceContainer` 1450, `ActorMixer` 272, `LayerContainer` 193, `MusicRandomSequenceContainer` 41, `TimeMod` 96, `LFO` 13, `Envelope` 12, `AudioDevice` 4 produce no records. Closer: emit unemitted-type census in counts/warnings.
- **A1-L5-19 · P2 · FAILOPEN** — `tools/parse_audio_control.py:318-328,365-366,1044-1054`: corrupt dumps + `_group_and_value is None` → silent `continue`; RTPC `Modulator` 112/359 dropped uncounted; consumer `audio_control.gd:132-134` trusts counts block. Closer: count skips by reason in `counts`.
- **A1-L5-20 · P2 · FAILOPEN (latent)** — `tools/parse_audio_control.py:275-277,300-304`: ambiguous node-type silently resolved `sorted(kinds)[0]` (live 0; text admits `:1436-1440`). Closer: fail-closed like duplicate-name conflicts (`:375-378`).
- **A1-L5-21 · P2 · DRIFT** — `tools/parse_audio_control.py:146-167,1504-1508,1537`: emitted counts carry keys outside `EXPECTED_COUNTS` (20 pinned all match; extras unpinned: `events_without_name` 57, `rtpcs_total` 48, `*_mirrors` 84/10…); naming trap `counts.switch_groups=14` named vs list 23. Closer: pin extra keys in `EXPECTED`.
- **A1-L5-22 · P1 · REGEN/stamp** — `tools/manifest_audit.py` (parse_vfx outputs `("gen:vfx",)` directory vs parse_niagara_overrides `("gen:vfx/niagara_overrides.json",)`): directory digest includes overrides file; comment `:379-382` admits coupled refresh → one rerun moves other's stamp. Closer: per-file digests (`gen:vfx/systems.json`, `catalogue.md`, `niagara_overrides.json`).
- **A1-L5-23 · P1 · REGEN/FAILOPEN** — `Makefile:126-139` + `tools/parse_anim_meta.py:340-351,416-419,395-405`: `anims_manifest.json` from `make anims` (outside NORMALIZERS) but parse_anim_meta runs last in loop; missing manifest → warning-only exit 0 + conditional `stats.manifest_*` keys (schema churn); only `check_anim_meta.py:347-349` catches. Closer: producer exit≠0 when manifest missing (like `EX_JSON` guard `:410-414`).
- **A1-L5-24 · P2 · REGEN** — `tools/parse_vfx.py:609,285-290`: `json.dumps` without `sort_keys`, renderer order = dump export insertion order → extractor reorder churns `systems.json` (wwise/audio/niagara-overrides canonical; anim safe `:425-426`). Closer: `sort_keys=True` + sorted renderer iteration.
- **A1-L5-25 · P2 · FAILOPEN** — `tools/parse_wwise.py:1460-1463,1700`, `tools/parse_audio_control.py:1505-1508,1752`, `tools/parse_anim_meta.py:455`: EXPECTED counts enforced only under `--check`; build/write paths emit drifted output exit 0. Closer: assert EXPECTED inside `build()`.

## A1-L6 — tat-extract C# / pins / tools/re

Counts (grep, live): Exporter.cs 1680 lines — `catch`=12 (bare ×2 `:796,:1380`),
`continue;`=33, `Dictionary<`=34, `HashSet<`=8, `GetAwaiter().GetResult()`=2
(`:650,:699`), `PARTIAL`=0, `DateTime.UtcNow`=2 (`:1624,:1652`); Program.cs 402
lines — `catch`=9 (empty ×3 temp-cleanup `:295,:300,:306`), `PARTIAL`=0;
tools/re 84 tracked / 235 on-disk, tracked `/home/` = 0; lock 44 deps
(CUE4Parse `[1.2.2.202612, )`→`1.2.2.202612`, ImageSharp `[3.1.12]`, SkiaSharp `[2.88.9]`).

- **A1-L6-01 · P1 · FAILOPEN** — `tools/tat-extract/Program.cs:160` + `Exporter.cs:38`: exit gate opt-in only (`opt.FailOnError && ex.FailCount > 0`); `Makefile:85,86,92,96,97,103,104` (tables/levels/nav/meshes/materials/textures/anims) omit `--fail-on-error` (only audio `:102`, cubemaps `:121`, json `:64` pass it) → decode failures counted (`Exporter.cs:108`) then swallowed by make. Closer: add flag to all seven stages; break-one-package regression asserts exit ≠0.
- **A1-L6-02 · REF dump2 §2.1/2.2/2.4 · P1 · DROP** — `Exporter.cs:182-215,218,221-222`: tables deny-list roots drop `BP_CameraModifier_VelocityFOV` (hand-transcribed `thief_character.gd:2618`), `BP_PhysicalCloth` (0 gd refs), `C_Ranking_EscapeOrderBonus` keys (path-only `project_settings.json:660`, ini-only `parse_project_ini.py:922`); `make extract` (`Makefile:77-104`) never runs blanket `json`/`census`. Closer: dump Camera/Cloth/Matchmaking via TatDump + `parse_curvefloat.py`.
- **A1-L6-03 · P1 · FAILOPEN** — `Exporter.cs:1487-1510,1553` + `Program.cs:156,160`: `Census()` failures count but return without writing; census skips `Report()`; no census stage in `Makefile:77-104`; consumer optional (`check_census.py:47`, `Makefile:227-228`); stale `extracted/census.json` passes floors (live values match); REF dump2 §2.7 `is_test` prefix (`Exporter.cs:1557-1558`). Closer: census stage in extract with `--fail-on-error`; fail when census older than `filelist.txt`.
- **A1-L6-04 · P2 · DROP** — `Exporter.cs:232,1163-1166,1172-1201`: `DumpJson` serializes verbatim; `[JsonIgnore]` fields (`DetourMeshTile.Tile`, `FCompressedTileCacheData.CompressedData`) dropped with no marker (`PARTIAL` grep=0); only `Nav()` re-emits. Closer: per-package dropped-field list / PARTIAL marker from serializer metadata.
- **A1-L6-05 · P1 · COUNTER** — `Exporter.cs:1302,1356,1468` vs per-tile `:1421`: nav `offmesh_segment_total` double-counts (`OffMeshSegConCount` + `OffMeshSegments.Length`); zero consumers (`parse_nav.py` + `game/src/core/*.gd` grep=0). Closer: delete one add; fixture assert total == Σ per-tile.
- **A1-L6-06 · P2 · FAILOPEN** — `Exporter.cs:1380,1476,1195`: nav decompress failures counted `ok` (`Count("nav", true)` unconditional); consumer `parse_nav.py:193-194` has 0 refs to `decompress_fail`. Closer: `Count("nav", decompressFail==0, …)`.
- **A1-L6-07 · P2 · DROP** — `Exporter.cs:1272,1284-1290,1295,1330,1464` vs `:1197,1199`: null-tile/degenerate-poly/malformed-area skips + NavDataConfig 3-field keep, totals self-consistent but wrong; consumer cannot see skips (`parse_nav.py:193`). Closer: emit `skipped_tiles`/`skipped_polys`/`dropped_navconfig_fields`.
- **A1-L6-08 · P1 · DROP** — `Exporter.cs:726-727,494-496,638,644`: Audio/texture/mesh-sidecar writes are per-package path (umap texture branch `:495` correctly includes `e.Name`) → multi-export packages overwrite one file, `ok` count > files on disk; consumers glob per-package (`parse_wwise.py:95-96,119-123`). Mitigated by mostly-single-export packages. Closer: export name in dst or array-serialize; multi-export fixture asserts files == ok.
- **A1-L6-09 · P2 · COUNTER** — `Exporter.cs:90,654,703,1626-1627`: `Count` enqueues only when `err != null`; `:654/:703` pass `err=null` on failed-but-errorless results → `fail++` with no `errors.log` line. Closer: synthesize err string whenever counted failed.
- **A1-L6-10 · P2 · FAILOPEN** — `Exporter.cs:132,796-799,1107` + `Program.cs:131,102-103,127`: `Probe()` catch stdout-only uncounted; sibling-pak scan warn-only over single-dir mount; `FaceMean` catch-all → null face omitted → consumer silently `(None, space)` (`parse_cubemap.py:59-73`). Closer: counters in `Report()`; HDR no-linear-mean = counted fail.
- **A1-L6-11 · P2 · DROP** — `Exporter.cs:49-69,1663-1671` vs skip kinds `:218,249,315,469,484,624,725,1059,1199`: `Packages()` prefix exclusion invisible; `filtered` report map hard-coded subset omits existing skip kinds. Closer: excluded-by-prefix counter + build `filtered` from all skip keys.
- **A1-L6-12 · P2 · DROP** — `Exporter.cs:145-146`: `Raw()` extension allowlist drops uncounted (no `CountSkip`, unlike every other command; e.g. loose `.mp4` ×15 Steam tree). Closer: `CountSkip("raw-filtered", …)`.
- **A1-L6-13 · P2 · REGEN** — `Exporter.cs:229,498,628,1080,1553` + `Makefile:85,86,96,103,104`: DumpJson/textures/meshes/cubemaps skip existing dst; extract omits `--overwrite` for tables/levels/meshes/textures/anims (present nav/materials/audio); census counts existence as dumped (mirrors `check_census.py:32`). Closer: always `--overwrite` json-family stages or stamp filelist-hash into dumps.
- **A1-L6-14 · P2 · REGEN** — `Program.cs:343,105,384,16` + `Makefile:85,64`: `--read-script-data` never enabled by make (TatDump always sets it, `tools/re/tat_dump/Program.cs:29`) → BP graph constants reach `extracted/json` only via side channel. Closer: pass flag in extract json/tables stages or declare TatDump required.
- **A1-L6-15 · P1 · PIN** — `tools/re/tat_dump/TatDump.csproj:12` + lock `1.2.2.202611`, `tools/re/shader_archive/cue4parse_probe/Cue4ParseProbe.csproj:10` same with no lockfile (also `oodle_decompress` OodleSharp `0.0.1` unlocked) vs `tools/tat-extract/tat-extract.csproj:26-27` `1.2.2.202612` hash-locked (44 deps); `tools/re/README.md:55` "exactly like tools/tat-extract" REFUTED; stale comments `Exporter.cs:803,1028`. Probe dumps underpin dump2 → serializer diffs unattributable. Closer: bump both RE projects to `202612` + lockfiles; fix README:55 + Exporter comments.
- **A1-L6-16 · REF BC-132 · P2 · PIN** — `packages.lock.json` ImageSharp `3.1.12` exact (6 NU1902/NU1903 admitted blocked, `tat-extract.csproj:18-25`), SkiaSharp `2.88.9`; own ImageSharp surface zero (`Exporter.cs:17-20`). Still open per `census_triage.md:289` + gap_solutions_re_dep §1.3. Closer: direct-override spike to 3.2.0 + Community key, else vendor-fork TGA branch.
- **A1-L6-17 · P1 · FAILOPEN** — `tools/re/tat_dump/Program.cs:115-121`: per-asset catch writes `ERROR.txt` then unconditional `return 0` → `&&` chains see success (same probe set dump2 counts "27 probe OK", dump2 §1/§3.5). Closer: accumulate failures, `return fails>0 ? 1 : 0`.
- **A1-L6-18 · P2 · REGEN** — `Exporter.cs:105,1624-1627,1635,1645-1647,1652-1653,1568-1583` + `Program.cs:398-399`: `errors.log`/report utc lines, ConcurrentQueue drain order, absolute `game`/`oodle.path`, raw ConcurrentDictionary key order, unsorted census `classes`, fs-order `FindUsmap` first-match → local-hash churn (`extracted/` gitignored; cubemap/nav dicts insertion-ordered, mitigated). Closer: sort count keys, drop utc/abs paths from report JSON, sort usmap candidates.
- **A1-L6-19 · P2 · FAILOPEN (dirty file inventory)** — `tools/re/oracle_diff.py` (+287/−12, 629 lines vs HEAD, preserved untouched): new `DOC_EXPECT_RE` (`:46`) + `:144-149` manufactures oracle expectation from claim prose `"live read X @+0x…"` (self-referential MATCH risk); `load_enums` fail-soft (`:65-87`) → `{}` on missing CXX headers leaves enum strings unnormalized (`:174-180`) surfacing as CONTRADICTION with wrong cause; sorted globs (`:73,75`) correct. REF `proof_census.md:24` (rows UNRUN pre-dirty). Closer: mark prose-derived expectations `provenance=claim-prose`; land/revert diff before citing any oracle result.
- **A1-L6-20 · P2 · REGEN** — `tools/re/.../Closure08.java:18` et al. `/tmp/tat-re-logs` defaults (env-overridable), `laneE/census_to_re.py:147` hardcoded `/tmp/opencode/huntE` default, `st_dumper.py:444,457` wall-clock `t` fields churn JSON, one unsorted glob `laneF/fname_resolver.py:258` (benign, set sorted `:422`); tracked `/home/` = 0 verified. Closer: env-override census_to_re default; strip/bucket `t` in st_dumper.
- **A1-L6-21 · REF BC-66 · P2** — `Exporter.cs:650,699` + `Program.cs:266` `GetAwaiter().GetResult()` ×3; duplicate of `census_triage.md:223` FIX (sonar S6966), lines verified unchanged — not re-filed.

## Not verified / caveats

- A1-L3-14 (unlocks field-diff) and A1-L3-17 (locres counts): code-read only, explicitly not verified — do not treat as clean or proven-broken beyond cited lines.
- A1-L6-08 overwrite collisions and A1-L6-05 double-count: code-evident, not run-proven (extractor execution out of mandate); multi-export package frequency in shipped paks not sampled.
- A1-L1-06/A1-L2-01/A1-L3-10 stale-generated legs and REF03: `--check` not run (read-only); regen owed at merged HEAD before citing on-disk generated counts for tables-scene-links, spawners `spawn_data`, weather/state-tree/input outputs.
- A1-L1-19 curves-owned `tables/` files scope in `--check`: unverified (not run).
- No producer/Godot/normalize run anywhere in this audit; all counts are read-only recomputations over `extracted/` vs `game/data/generated/` at HEAD `4acab3c2`.
- Settled contracts respected, not regress-reported: weather single-owner sky sampling (A1-L3-05/06 are missing-field/fail-open, not veil/lift); StateTree shadow-only PORT_DECISION (REF05); authored loadout/payout contracts untouched (no producer leg found contradicting them beyond A1-L3-01 reward substitution, which is a producer bug vs DT ground truth).
