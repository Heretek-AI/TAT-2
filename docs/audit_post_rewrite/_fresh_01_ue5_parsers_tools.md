# 01 — UE5 Parsers & Tools (FRESH zero-trust audit, final compile)

- **Role:** Depth-1 Domain Lead 01 (ue5_parsers_tools), zero-trust read-only. No production edits; no make/CI/QA/Godot run. Sole write target is this file.
- **Repo state:** branch `rewrite`, HEAD `1c8dc3ca` (lead-verified `git rev-parse`), 16 commits since base `db3ee7f2`; tree clean except untracked Depth-0 `docs/audit_post_rewrite/_fresh_scope.md`. Prior-wave dirty-worktree fixes are now committed (`983c06c6` wave5, `42e87f59` waves1-4), so every prior WORKTREE claim was re-verified against live HEAD code.
- **Prior claims audited (all untrusted, re-grepped live):** `docs/re_validation/01_parsers.md` (PAR-01…39 at `18d721b8`), `docs/audit_post_rewrite/01_ue5_parsers_tools.md`, baseline `docs/audit_line_by_line/01_ue5_parsers_tools.md`. Plus `git diff db3ee7f2..HEAD` for owned files (16 files, 1642+/698− lead stat) and `git diff 18d721b8..HEAD -- tools/` (24 files, +1757/−263 per L5).
- **Leaf ledger:** all five lanes RETURNED — L1 tat-extract full (§C), L2 parse_tables main+supplement fragments (§A; volumes/loader remainder lead-closed below), L3 materials/weather/vfx full (§D), L4 devices/gameplay/rest full (§E, lead-corroborated by direct greps/reads this turn), L5 gates/contracts/port-copy/audio full (§B). Lead spot-checks are labelled LEAD-VERIFIED; remaining leaf cites are labelled LEAF-CITED.
- **Side-fact (lead-verified):** `docs/REWRITE_SUMMARY.md` is now committed (landed in `983c06c6`; it was staged-only at `18d721b8`) — the prior BROKEN P1 for that file is closed at HEAD. 9 `tools/test_*.py` files changed since base (+560/−15), including tracked `test_build_port_copy_table.py` (+209) and `test_extractor_cli.py` (+32).

## Findings

Format: `path:start-end` | TAG | Severity | Evidence (live HEAD code vs UE5 dump; UNVERIFIED where not extracted) | Fix.

### A. tools/parse_tables.py — L2 returned; recount supplement pending

`tools/parse_tables.py:5352-5367,2381-2387,1972,2014` | PARSER_DEFECT | P1 | PAR-01 PARTIALLY FIXED. Fixed: `--check` now defers the corrupt raise until after the drift compare (LEAD-VERIFIED `main():5409-5429`: `_run()` in try, `check_tree`, then corrupt error surfaces, return 1); `mesh_mats` routed through `_load_dump` (LEAF-CITED 2381-2385). Still live: `_run()` raises only at the end, after `extract_datatables/levels/write_*` already wrote via `os.replace` — the code itself admits the residual at `5352-5361` (LEAD-VERIFIED read): "output files were already written … a corrupt dump still leaves partially-written output on disk". Residual bypasses remain: direct `json.loads` at `:1972` (content overrides, no try) and `:2014` (`_validate`, exists-guard only), both LEAF-CITED; a *missing* `mesh_materials.json` silently yields `mesh_mats={}` with no `SKIPPED_CORRUPT` entry (LEAF-CITED 2381,2386-2387). | Pre-scan all dumps (or stage to temp sibling + atomic swap) before any write; route `:1972/:2014` through `_load_dump`; record missing `mesh_materials.json` as corrupt.

`tools/parse_tables.py:232-272` | INVENTED_LOGIC | P2 | PAR-02 PARTIALLY FIXED (LEAF-CITED lines; LEAD recount this turn). Fixed: `dot12` now raw-vs-raw (267-269), counter reset in `_run()` (LEAD-VERIFIED `5343-5344`: `SKIPPED_CORRUPT.clear()`, `BASIS_REPAIRED_COUNT = 0`), flag emitted only on `repaired`. LEAD recount (python walk over 108 `game/data/generated/levels/**/*.json`): `basis_repaired:true` = **35** whole-tree (the summary's number survives only with that denominator stated). Residual: the 1e-3 dot threshold still undercounts — Gram-Schmidt always rewrites columns (232-264) including degenerate fallbacks (invented axes 237-247, 254-263) that never trip the threshold; sub-threshold rewrites are unflagged and unmeasured. Whether any repair is authored shear vs float noise: UNVERIFIED — NEEDS UE5 DUMP. | Emit rewrite magnitude per record (or count any fallback-branch rewrite); pin the whole-tree 35 in a checker with the denominator stated.

`tools/parse_tables.py:5363` | TECH_DEBT | P2 | Corrupt listing in the `_run()` raise truncated to 20 (`"; ".join(SKIPPED_CORRUPT[:20])`, LEAD-VERIFIED grep). The per-level `fatal_skips` listing is untruncated (LEAF-CITED 4715), so the truncation only hides the tail in the final message. | Print count + first 20 + pointer to full list, or drop the truncation.

`tools/parse_tables.py:76-130,4359-4443` | UNVERIFIED_PORT_DECISION | P2 | PAR-04 LARGELY FIXED, thresholds still invented (LEAF-CITED). Fixed since the wick pass hurt: bare `except` now logs WARN (126-130), GLB header sanity (76-83), `componentType`/type check counted (93-95), BIN bounds counted (103-105), and all five wick silent-drops are now counted and printed per level (4359-4443) with `_GLB_SKIPPED_ACCESSORS` reset (4443). Residual: clustering constants (vertex floor `y<0.25` :114, XZ radius 0.08 :118, 1.0 m / 0.35 m gates) have no UE emitter provenance — UNVERIFIED — NEEDS UE5 DUMP (Niagara emitter graph). Second GLB chunk header (BIN type/length at `20+clen+8`) still assumed, not validated (81,83). LEAD recount: `wick_lift_y` records=210 on disk (consumer clamp `level_loader.gd:9146` verified); flame-record denominator NOT re-derived this pass — the 590-unlifted share remains LEAF-CITED from the prior audit, not re-verified. | Cite dump/graph evidence for the three thresholds or label them `PORT_DECISION` in payload; validate second chunk magic/length before reading BIN.

`tools/parse_tables.py:56,69,131` | TECH_DEBT | P2 | `_WICK_TIP_CACHE` module-global keyed by path, never cleared — `_run()` clears `SKIPPED_CORRUPT`/`BASIS_REPAIRED_COUNT`/`_GLB_SKIPPED_ACCESSORS` (LEAD-VERIFIED 5342-5345) but not the wick cache (LEAF-CITED 56,69,131; LEAD grep confirms definition/use lines). Stale-GLB tips can persist across in-process `--check`+normal runs. | Clear `_WICK_TIP_CACHE` in `_run()` beside the other resets; pin tip count (6) in a unit test vs the shipped GLB.

`tools/parse_tables.py:1719-1741,2624,3605-3613` | STUB_OR_NOOP | P1 | PAR-37 STILL LIVE (LEAF-CITED; signature/emit lines LEAD-grep-verified). `_ambient_node_fields(cprops, bp_class, stub_name)` body ignores `bp_class`/`stub_name` and reads only the level stub's own Properties; sole call site (2624) passes only that stub dict — the BP-template `DefinitionRef` resolution the docstring describes is never invoked, so `ambient_sod` silently never emits. `lockdown_binds` is emitted (3605-3613) with **zero** consumers — LEAD-verified this turn: 478 non-empty records on disk, `grep -rn lockdown_binds game/src game/tests` exit 1. | Resolve the template ref at the call site (as `_door_template_props` does) or delete the dead helper/merge; consume `lockdown_binds` or stop emitting it.

`tools/parse_tables.py:2781-2783,2932-2939` | INVENTED_LOGIC | P1 | Stem-guess mesh fallback still live (LEAF-CITED): `glb_by_name.get(cname) or .get(base_c)` with `base_c = cname.rstrip("0123456789")`, plus `"deskvariant" in cname.lower()` → `sm_deskvariant_b/a` guess; a successful guess is indistinguishable from an authored bind — no `mesh_source` field in the emitted record (2802-2814 sampled, LEAF-CITED). | Emit `mesh_source: authored|template|stem_guess` + per-level guess count; gate the guess count in a checker like `bp_mesh_unresolved`.

`tools/parse_tables.py:5065` | TECH_DEBT | P2 | `write_timelines` embeds `"skipped_corrupt": len(SKIPPED_CORRUPT)` mid-run (LEAD-grep-verified), before `write_ability_payload` runs in `_run()` — the census is a snapshot, not the run total. | Write the census after all scans, or emit per-scan named snapshots.

`tools/parse_tables.py:355-362,5002` | PARSER_DEFECT | P2 | Asymmetric class-name proof (LEAD-grep-verified): mesh templates now read the dump's BGC `Name` (358 `bp_name = jf.stem + "_C"` only as fallback after the read at 355) while `build_bp_timelines` still assumes `bp_class = jf.stem + "_C"` at :5002. A stem≠name package orphans its timelines silently. | Apply the same BGC-read to timelines, or assert stem==name with mismatch recording.

`tools/parse_tables.py:5320-5337,2381` | PARSER_DEFECT | P2 | `_set_roots` rebinds only `OUT_DATA`/`OUT_FONTS`/`CONTENT_OVERRIDES_REPORT` (LEAD-VERIFIED read); `MESH_MATERIALS_FILE`/`MATERIALS_FILE` stay on the live tree by documented design — so `--check` reads live `mesh_materials.json` while writing the temp tree, and a missing input silently degrades to `{}` (see PAR-01 row). Concurrent `parse_materials` runs can mask drift. | Snapshot inputs at check start; record missing input files as corrupt rather than `{}`.

`tools/test_*.py` (grep) | BAD_TEST_OR_GATE | P2 | Zero coverage of the new fail-closed surface (LEAD grep, exit 1): `grep -rln "_load_dump|SKIPPED_CORRUPT|basis_repaired|BASIS_REPAIRED" tools/test_*.py` = no files; `wick_lift` likewise untested (L2 supplement fragment agrees). Only `tools/test_parse_tables_lockdown_ambient_262.py:94,98` touches `ambient_sod`/`lockdown_binds` — helper-level shape asserts that never exercise the :2624 call site where PAR-37 is dead. | Add corrupt→SystemExit (no output replaced), basis count/reset, wick-count, and end-to-end `ambient_sod` tests, fail-before proven.

**L2 supplement status (closed by lead this turn):** test greps (above), `write_device_manifest` absent at HEAD (LEAD grep exit 1; `git log -S` dates removal to `eb4d2b0f`); recounts — `basis_repaired:true`=35 whole-tree, `wick_lift_y`=210, `lockdown_binds`=478 records / 0 consumers, `ambient_sod`=0 across 108 files; loader clamp `level_loader.gd:9146` `clampf(...,0.0,1.0)`. Volumes-region residual from the prior audit (rotation always `[0,0,0]`, extent except→continue uncounted) NOT re-read this pass — carried as UNVERIFIED, not asserted.

### B. Gates, contracts, port-copy, audio — L5 returned full

`tools/check_uid_duplicates.py:1411-1479` | STUB_OR_NOOP | P1 | PAR-36 STILL LIVE (L5-verified): checker is sound (exit 2 missing root, 1 on errors/strict-warnings, 0 clean) but zero wiring — `grep Makefile build/qa/run_final_gates.sh .github/` = no invocation; `tools/check_cbmignore.sh` likewise unwired. Duplicate-`.uid` collisions and `.cbmignore` drift ship ungated. | Wire both into `make check-fast` + `run_final_gates.sh` (bump 73→74 in both pins consistently) or delete as orphans.

`tools/check_content_overrides.py:414,433-436` + `Makefile:230` + `build/qa/run_final_gates.sh:1163` | BAD_TEST_OR_GATE | P1 | The sole wired invocation everywhere is `--table-only`, which skips all generated-payload (`check_applied`) validation; full mode never runs in gate-ratchet or final gates, so applied-override drift is ungated despite the checker existing. | Run full mode in the `run_final_gates.sh` ratchet leg (generated data present there); keep `--table-only` only for the no-data CI leg with an explicit comment.

`tools/convert_wwise.py:19,81,566,572,578,590,595,862-864` | TECH_DEBT | P2 | PAR-22 residue: 8 sites still say "synthesized fallback kept" — false since synth deletion; fallback is now silence/`clip:None` (`extract_audio.py:2-14` per L5). Misleading provenance for future editors. | Reword all 8 sites to "no verified clip; plays silence".

`tools/build_port_copy_table.py:261-272` | BROKEN | P2 | `scan()` marker lookback is `range(2,5)`, skipping i−1, and drops marker-only rows (`if literal=="" and not m: continue`); a marked call whose literal sits on the immediately preceding line is missed by the *build* (the new census still catches routing, so `--check` byte-diff is the only symptom). | Lookback `range(1,5)` or join logical lines before `CALL_RE`; pin with a test case.

`tools/build_port_copy_table.py:183-200,204-213` | PARSER_DEFECT | P2 | PAR-23 census is per-line (`splitlines` + per-line `LOC_RE`/`ST_RE`): multi-line `loc(\n"X")` calls and split `st_text(...)` evade enumeration. L5's clean recount (0 unrouted; 109 loc distinct vs 100 port strings, 1555 authored values) is therefore per-line-method-bound. | Parse joined logical lines or whole-file regex with line-number recovery; add a multiline synthetic test case.

`tools/build_port_copy_table.py:226-247,282-287` | BAD_TEST_OR_GATE | P2 | PAR-24 residue: unreadable `.gd` in non-check `scan()` only warns to stderr and continues; the write path can then overwrite the tracked `st_port.json` missing that file's marked rows. The census path fails closed (`:214-217`) but the build path does not enforce it. | `SystemExit` on unreadable in write mode (mirror `load_existing:401-404`), or refuse the write when unreadable > 0.

`tools/check_gate_ratchet.py:971-974,1000-1022` | BAD_TEST_OR_GATE | P2 | 4 runner gates bind `()` (probe_safe_dressing, probe_render_t07, probe_turret_120_122, probe_turret_tracking, plus 3 test_*): marker-only enforcement, no ratchet floor on their counts — a PASS marker with wrong counts still binds. | Bind each to its log key once floors exist, or document marker-only as an explicit `PORT_DECISION`.

`tools/manifest_audit.py:185-211,1777-1778` | BAD_TEST_OR_GATE | P2 | PAR-26 pin weakness stands at HEAD (now committed): `EXPECTED_FILE_DECREASES` floors are file *counts* (`gen:gameplay>=23`, `assets:ue/audio>=5019`), not filenames — swapping a dropped file for junk at the same count passes; no test exercises the decrease branch (`grep EXPECTED_FILE` in `test_manifest_audit.py` = 0, L5). | Pin expected filename sets for the 3 tokens; unit-test both accept/reject branches.

`tools/manifest_audit.py:1078-1081` | BAD_TEST_OR_GATE | P2 | PAR-27 residue: `_check_devices` now pins total 2095, Σloaded 2095, Σwhole 2376 (L5-verified 1073-1089) but still asserts no `family_count==14` (only `==0` fails at :1078); merging/splitting families at equal sums passes. | Add `family_count != 14` failure mirroring the total pin.

`tools/check_census.py:35-40,73,98-99` | BAD_TEST_OR_GATE | P2 | PAR-35 STILL LIVE (mitigated on disk): absent `extracted/census.json` → note + skip + return 0; only the `FLOOR_DUMPS=12451` disk count gates. On disk the census exists today (total 12560, dumped 12453, missing_non_test 45 — L5 read), so this is absence-fragility, not a current red. | Fail closed on absent census in audit/CI context (`--require-census`); keep disk-count as backstop.

`tools/check_logic_data.py:501-515` | BAD_TEST_OR_GATE | P2 | Absent `devices_runtime.json` → the 5 portal cross-check asserts are skipped with a note (`:515`); the file exists on disk today so asserts run, but the gate is presence-optional. | Make `devices_runtime.json` a required input (fail if absent), mirroring other `GEN` payloads.

`tools/check_consumers.py:179-185` | PARSER_DEFECT | P2 | `_gd_text()` swallows `OSError` per-file (`continue`), silently under-reporting runtime reads; `errors="replace"` also masks decode faults. | Collect unreadable paths and fail/report them explicitly.

`Makefile:176` | BAD_TEST_OR_GATE | P2 | `check_consumers.py` invoked without `--strict-optional` (flag exists at `check_consumers.py:481,494`); optional generated files can vanish ungated in the daily gate. Runner does not call it at all (L5 grep). | Add `--strict-optional` at `Makefile:176` (and runner) or document as `PORT_DECISION`.

`tools/check_consumers.py:413-425` | BAD_TEST_OR_GATE | P2 | Empty-root check is note-only unless `curves.json` exists; before curves regeneration, dead directory literals pass vacuously. | Fail on empty roots unconditionally once `game_data.gd` declares them.

`tools/check_anim_meta.py:54-55,73-76` | PARSER_DEFECT | P2 | `_scan_dumps()` silently `continue`s on unreadable/unparseable dumps and on non-numeric `SequenceLength`, shrinking the clip census denominators instead of failing. | Record skipped paths/count; fail when skipped > 0 or surface in ratchet metrics.

`tools/test_census.py:19-40` | BAD_TEST_OR_GATE | P2 | Test runs the checker on the live tree + greps 3 constants verbatim — tautological; no temp-tree absent-census case, so the PAR-35 absence path is untested either way. | Add a temp-root absent-census case asserting exit behaviour; assert dumped ≥ floor via a fixture census.

`tools/extract_audio.py:296-303` | TECH_DEBT | P2 | PAR-22 residue: `verify_wav()` defined with zero callers repo-wide (grep tools/+game/ = definition only, L5). Dead since Wave-3. | Delete it or wire into `extract_riff_chunks` validation.

`tools/godot:21-23,68-107` | TECH_DEBT | P2 | Zero diff `db3ee7f2..HEAD` (L5 + lead stat). Native path hash-pinned; every fallback (GODOT_BIN, shims, Flatpak) is version-string-only (`check_version:39-52`) — a version-forging substitute passes off the canonical path, and gate evidence produced via a fallback shim is only as trustworthy as the shim (self-documented BETA-05). | Hash-pin Flatpak/shim paths too, or record the resolved binary path+hash in gate-log headers.

### C. tools/tat-extract/ — L1 returned full (both .cs read in full)

`tools/tat-extract/Exporter.cs:1195,1378-1380,1476` | PARSER_DEFECT | P1 | PAR-21a STILL LIVE: `Nav()` counts ok unconditionally even when `cache_decompress_fail>0` — the failure is logged (:1197) and emitted in the doc (:1476) but never feeds `FailCount`; a map with every tile failing reports success. | Count fail (or both) when `decompressFail>0`; include in `FailCount`.

`tools/tat-extract/Program.cs:160` + `Makefile:77-99` | BROKEN | P1 | PAR-18c STILL LIVE: default exit 0 unless `--fail-on-error`; `make extract` passes the flag only to `audio` (:97), `cubemaps` (:116) and filtered `json` (:64) — `tables`/`levels`/`nav`/`meshes`/`materials`/`textures`/`anims` decode failures are silent successes. (The audio leg itself is FIXED: `Program.cs:90` includes `"audio"`, gate before Oodle at :90-101, LEAD-verified.) | Pass `--fail-on-error` on every decode stage in the extract recipe.

`tools/tat-extract/Exporter.cs:1663-1671` | BAD_TEST_OR_GATE | P1 | `Report()` emits a `filtered` census promising a `check_census.py` assertion (comment :1659-1662); `grep filtered|extract_report tools/check_census.py` = no hits (L1). Filtered classes are never asserted consumer-free, and `levels-filtered`/`cubemaps-filtered` skip counters are not even emitted. | Make `check_census.py` read `extract_report.json:filtered` and assert, or drop the promise and emit all filtered counters.

`tools/tat-extract/Exporter.cs:275-278,407-410` | PARSER_DEFECT | P2 | PAR-19d STILL LIVE (latent): `SidecarMaterialPackages`/`AddObjectPath` map only `/Game/`+`/Engine/`; plugin-mount refs dropped uncounted (cf. Census mounts :1544-1549). L1 live survey of `extracted/assets/**/*.materials.json`: Game=4144, Engine=140, empty=36, plugin=0 — no current dropped refs, defect is structural. | Map the three plugin mounts; CountSkip unmapped refs with prefix tallies.

`tools/tat-extract/Exporter.cs:796-799,1106-1109` | PARSER_DEFECT | P2 | PAR-21b STILL LIVE: `FaceMean` bare `catch { return null; }`; the face is silently absent from the `face_mean_8bit` manifest (:1106-1109), no marker distinguishing no-data from decode-failed. | Record `face_mean_8bit_error` per face in the cubemap manifest.

`tools/tat-extract/Exporter.cs:654,703` | PARSER_DEFECT | P2 | PAR-21c STILL LIVE: meshes/anims count a fail with `r.Error==null` but enqueue no error line (`Count` logs only when `err!=null`); `errors.log` under-reports. | Supply a fallback error string whenever `ok==false`.

`tools/tat-extract/Exporter.cs:132` | BROKEN | P2 | `Probe()` catch prints to stdout, never increments `FailCount`; an all-failed probe exits 0. | Count probe failures; honor `--fail-on-error`.

`tools/tat-extract/Program.cs:133` | BROKEN | P2 | PAR-20 residue: `all` = `{list,raw,tables,levels,textures,meshes,audio}` — additionally omits `json`/`anims`/`materials`/`cubemaps`/`nav`/`census` (L1 recount). The name promises completeness it does not deliver; no tracked consumer uses it. | Expand `all` to the full stage list or delete the alias.

`tools/tat-extract/Program.cs:384,105` | STUB_OR_NOOP | P2 | PAR-20 STILL LIVE: `--read-script-data` parsed (:384) and set before Initialize/Mount (:105-107, wiring correct) but zero tracked callers (repo grep); the tracked pipeline never reads ScriptBytecode. | Pass the flag in stages needing graph constants + name a consumer, or document as manual-only.

`tools/tat-extract/Program.cs:165-187` | TECH_DEBT | P2 | `PrintUsage` omits the `materials` command (dispatch :147) and `--read-script-data`; usage has drifted from dispatch. | Generate usage from the dispatch table.

`tools/tat-extract/Exporter.cs:51-54` | TECH_DEBT | P2 | Plugin disjuncts :52-54 are dead under the `TAT/` blanket at :51 (the comment at :40-48 admits they are documentation). Harmless but inert; `REWRITE_SUMMARY` overstates "Packages() extended". Plugin packs are admitted via the blanket regardless (filelist: OSECore=7, UltraDynamicSky=6, Wwise=7 — L1). | Drop the disjuncts or narrow :51 to make them load-bearing.

`tools/tat-extract/Exporter.cs:1519-1520` | INVENTED_LOGIC | P2 | Census primary-class fallback `classes[0]` when only `BlueprintGeneratedClass` is present — encounter-order-dependent arbitrary label in `census.json`. | Emit full distinct set or an explicit `ambiguous` marker with counts.

`tools/tat-extract/Exporter.cs:1447-1448` | INVENTED_LOGIC | P2 | `agent_height_cm`/`agent_radius_cm`: NavDataConfig preferred, Detour fallback (documented :1445-1446); if both absent/zero, emits plausible `0` indistinguishable from authored zero. UNVERIFIED — NEEDS UE5 DUMP. | Emit `null` + provenance when neither source produced a value.

`tools/tat-extract/Program.cs:399` | TECH_DEBT | P2 | `FindUsmap()` = `Directory.GetFiles(...).FirstOrDefault()` — filesystem order over 3 cwd-relative dirs; with several `*.usmap` files the wrong mappings bind silently (one on disk today). | Sort deterministically (prefer exact `TAT-*.usmap`) or fail closed when >1 candidate; log the chosen path.

`tools/tat-extract/Program.cs:94-108,153` | TECH_DEBT | P2 | Unknown commands pass the usmap gate, mount the pak dir (and may fetch Oodle at :101) before dispatch rejects them at :153. | Validate command name before Oodle/mount.

`tools/tat-extract/Exporter.cs:634-645,695,493` | TECH_DEBT | P2 | Packages queued for meshes/anims/textures containing no matching export type are silently skipped with no count (cf. cubemaps :1156 which counts `cubes==0`). | Count no-export packages per command.

`tools/tat-extract/Exporter.cs:1018-1026` | PARSER_DEFECT | P2 | `UePath()` maps only `TAT/Content` and `Engine/Content`; plugin paths fall through to `/TAT/Plugins/...` (wrong mount) in cubemap manifests. Currently latent (authored cubes are Game/Engine). | Map plugin mounts in `UePath()`.

`tools/tat-extract/Exporter.cs:658-671` | BROKEN | P2 | `FixBackslashPaths` builds `"/"+trimmed` — for a relative DiskFilePath this targets the filesystem root. UNVERIFIED whether CUE4Parse returns absolute paths here. | Anchor to `_o.Out` instead of `/`.

`tools/tat-extract/Exporter.cs:156` (via `Program.cs:156`) | BROKEN | P2 | Census failures (:1490,1501,1508) are counted but `Report()` is skipped for census; exit 0 unless `--fail-on-error` — a missing AssetRegistry is a silent pass. | Always emit the report, or return 1 directly from Census failures.

### D. Materials / weather / vfx — L3 returned full

`tools/parse_materials.py:1415-1424,1480-1481` | INVENTED_LOGIC | P1 | PAR-08 producer LANDED but form invented: `"density" in pname` substring routes ANY density-named param to `texs.opacity`. Generated `M_AtlasPlayAdvanced_v2.texs.opacity=T_PlayerTest_density_private.png` and `MI_FlameCandleOrangeB.texs.opacity=Fire_CandleFlame_01_Density_0.png` (L3) — **both still carry invented `fallback-ranked` pirate albedo `T_Atlas_B_01_BC.png` inside the 241 cap**. UE proof for the param exists (`MI_FlameCandleOrangeB.json` DensityMap→`Fire_CandleFlame_01_Density_0.0`); whether luminance is the opacity channel vs SubUV density consumed by the AtlasPlayer graph: UNVERIFIED — NEEDS UE5 DUMP (no `M_AtlasPlayAdvanced_v2` bytecode in `/tmp/tat2_re_tools/extracted/cue4*`, L3 searched). | Restrict to exact `DensityMap` param name (or FluidNinja family allowlist); drop fallback-ranked albedo when an opacity-density bind exists, or label the source `subuv-density`.

`tools/parse_materials.py:1994,2205-2212` | BROKEN | P1 | PAR-09 residue: mesh-sidecar corruption appends at :1994 and raises only at :2205-2212, after `materials.json` (:1975) and mesh-material writes persist — fail-open on disk, same shape as PAR-01. (The materials half is fixed: corrupt index→SystemExit :1269-1272, per-dump `skipped_corrupt` pre-write raise :1763-1768, `exp is None` now counted :1306-1307, index verified 2565 entries — L3.) | Collect sidecars before any write; raise before writing, or write to a temp dir and rename on success.

`tools/parse_materials.py:1702` | INVENTED_LOGIC | P2 | PAR-06 latent residue: `reference-ranked` albedo source emitted but absent from the caps dict (:1959-1967); 0 on disk today, uncapped if it fires. (PAR-06 itself FIXED: caps now include stream/instance/companion; L3 recount 779/241/27/252/289/26/10/5 = 1629, guessed total 598 all inside caps.) | Add `"reference-ranked": 0` (or census value) to the caps dict before the next re-extract.

`tools/parse_materials.py:1140-1144,557,1186-1194` | STUB_OR_NOOP | P2 | PAR-07 residue: Tier-3 returns `""` (generated `fallback-category`=0 by construction), but dead `CATEGORY_FALLBACK_STEMS` (:557) retained and the docstring (:1140-1144) still advertises `"category"`. L3 bounded scan (n=365 indexed `M_*` of 2565; 9 category-named, all resolving via ranked/stream/authored) found no category-needing bind in generated output — existence claim beyond that remains UNVERIFIED (CachedExpressionData not simulated). | Delete the dead dict; fix the docstring to two tiers.

`tools/parse_materials.py:1959-1973` | TECH_DEBT | P2 | PAR-05 FIXED (caps loop now precedes `write_text` :1975, L3) but caps are bare literals 241/27/289/26/10/5 with no independent test pin (`grep 241` in tests/QA = producer + noise, L3) — silent drift between re-extracts is ungated. | Pin the census in a test or `audit_baseline.json` read independently of the producer constants.

`tools/parse_materials.py:1294-1295` | BROKEN | P2 | Non-list/empty dumps `continue` uncounted (unlike the now-counted `skipped_no_exp`) — a silent shrink path remains in the same scan. | Count as `skipped_malformed`; include in the fail-closed check.

`tools/parse_weather.py:492-494` | PARSER_DEFECT | P1 | PAR-13 residue: `_num(FLinearColor dict)` → null, so DenseFog's authored black `SkyAtmosphereAmbientContributionColorScale` is dropped in all 16 generated presets (null everywhere). Header proof lives: `Engine.hpp:14620` `UExponentialHeightFogComponent`, `:14627` owns the field; `USkyAtmosphereComponent:23594` does not (L3). | Emit via `_norm_color()` as `[r,g,b]`; assert non-null where authored in `check_logic_data`.

`tools/parse_weather.py:634-644,616-622,698-710` | BROKEN | P1 | PAR-11 fragility STILL LIVE: `count_exports` returns 0 on unreadable dump (:616-622) and the all-4 evidence gate (:634-644) then silently flips guildhall gloomy→`parser_default/midnight_clear` (:698-710). Outcome correct today (L3 recount wet=5/haze=27/cloud=4/moon=8; `Guildhall_P` authors no `PresetOverrides`), but one corrupt evidence dump flips a whole map's weather with only `preset_source` differing. | Fail closed (`SystemExit`) on an unreadable evidence dump for a mapped guildhall; keep `parser_default` only for genuinely absent dressing.

`tools/parse_weather.py:391-399` | INVENTED_LOGIC | P2 | PAR-13 main row STILL LIVE: `enable_rain = rain_intensity>=0.5` when `EnableRain` absent (gloomy 1.0/no-flag reads enabled). DenseFog authors `EnableRain=True, RainIntensity=1e-06` (L3 dump-verified) proving flag and intensity are independent authored quantities. | Emit `enabled=None` when the flag is absent; let the consumer decide visibly.

`tools/parse_weather.py:177-213,441` | TECH_DEBT | P2 | PAR-10 residue: global `C_Sky_Gradient` duplicated verbatim into every preset (all 16 generated carry the dict; `horizon_falloff` null in base/example*); corrupt/missing curve dump → silent null, consumer pads/defaults (now counted, default 3.0 not gloomy 0.848437 — prior cite stale, L3). Structure dump-verified (`[1]/[2]` 6 keys RCIM_Cubic×5+Linear, `[3]` empty). | Emit the gradient once in a shared skybox file, or `SystemExit` on a corrupt curve dump.

`tools/parse_vfx.py:202-207` | INVENTED_LOGIC | P2 | `_resolve_sprite_texture` alphabetical second-loop fallback picks an arbitrary remaining slot after `TEX_PREFERENCE`; generated currently unaffected (L3: 117 None slots are texture-less, inferred from Counter). PAR-16/17 alignment FIXED (tuple landed `parse_vfx.py:68`; L3 recount systems=120, opacity-slot renderers=23; census 269/18/287 matches). | Remove the fallback or restrict to the known slot set; count fallback hits in `material_resolution`.

`game/src/core/vfx/sprite_tokens.gd:4-10` | TECH_DEBT | P2 | Header still claims the producer "never prefers opacity" / is frozen — contradicted by `parse_vfx.py:68` at HEAD (L3). Runtime logic itself aligns (`STRONG_SLOTS` opacity-first :29). | Update the docstring to producer-preferred opacity.

`game/src/core/weather_profile.gd:1321-1327` | INVENTED_LOGIC | P2 | Domain-04 seam (one row): anisotropy fallback 0.35 and `volumetric_fog_length=maxf(dist*2.5,120.0)` remain, now labelled `PORT_DECISION` and gated on authored `volumetric_enabled` with a counted note (L3); the prior albedo lerp toward `(0.65,0.78,1.0)` is gone (albedo consumed 1:1 :1333-1337). | Keep labels; replace floors with measured calibration or authored defaults when available.

### E. Devices / gameplay / interactables / remaining-producer sweep — L4 returned full (lead-corroborated)

`tools/parse_devices.py:259-264,1191,1218,1355,1628-1630` | TECH_DEBT | P2 | PAR-14 **FIXED** (LEAD-verified helper read): `_starts_on_from_state` returns `None` (counted in `_BIS_ON_ABSENT`) when `bIsOn` absent — no `bool(...get("bIsOn", False))` remains; variant null preserved + counted warning. On-disk: `BP_SecurityTurret_C=None` + warning; power_switch `False` is authored (`BP_PowerSupply_LightSwitch` CDO), not invented. Consumer `security_turret.gd:283-295` (LEAD-read) is now fail-closed OFF + `push_warning` — the old null→ON coalesce is gone. Base-CDO default STILL UNVERIFIED (CDO serializes no `State`; no bytecode in `/tmp/tat2_re_tools` — L4 searched). | Keep fail-closed OFF + warning; pin the base default from a bytecode/CDO fixture when available — do not re-coalesce.

`tools/parse_devices.py:211-249` | BAD_TEST_OR_GATE | P2 | PAR-15 producer **FIXED** (LEAD-grep + L4 recount): `EXPECTED_FAMILY_COUNTS_LOADED`/`_WHOLE`, 14 keys each incl. power_switch 59/57; on-disk Σloaded=2107, excl. magnetic_lock=2095, Σwhole=2376, families=14, by_map {903/1164/26/2} (LEAD recount agrees). Manifest side partial — same residue as §B (`family_count==14` unasserted, `manifest_audit.py:1077-1080`). | Pin the 14-family table (or name-set equality) in `_check_devices`.

`tools/parse_devices.py:1620-1625` | TECH_DEBT | P2 | `power_wall` default hardcoded `starts_on: True` rather than derived from CDO/instances (contrast power_switch :1626-1632 which reads the CDO). Correct today (all 15 placements serialize true, L4) but an authored flip would go unnoticed. | Derive from `merged_cdo_props` like power_switch, or assert against the placement census at generation time.

`tools/parse_wwise.py:441-476,1341-1344` | PARSER_DEFECT | P2 | PAR-31 PARTIAL (LEAD recount agrees: 3544 events, 1964 null / 1580 non-null, 23 attenuations): producer nulls unresolvable prop-75 refs fail-safe + counts them — but 46 events lose their curve (extraction-coverage gap, not a dangling-id bug). Consumer `int(event["attenuation"])` null→0 sentinel is benign (curve skipped, radius applied). | Locate source banks for the 46 ids during extraction, or list them as known-unresolvable in the header ledger.

`tools/parse_project_ini.py:158-164,898` | PARSER_DEFECT | P2 | PAR-32 STILL LIVE (LEAD-verified): payload + docstring still claim `difficulty_index_source="unproven: index order only"` and "no CXXHeaderDump source exists" — false at HEAD: `tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:312-317` = `Easy=0, Normal=1, Hard=2, MAX=3` (LEAD-read verbatim). Runtime impact nil (sole consumer `progression.gd:276-288` reads `TATLootSettings.difficulty_to_loot_multiplier`; other 24/25 `tat_tuning` sections have no consumer — L4 grep). | Emit `difficulty_index_source: ue4ss_cxx_header_dump` citing `:312-317`; label the other 24 sections `runtime_consumption: none` or wire them.

`tools/producer_cli.py` (census) | TECH_DEBT | P2 | PAR-33 STILL LIVE, prior "13 bypass" stale (LEAD recount: 20/33 files import `producer_cli`; bypass = 10: parse_audio_control, parse_collision, parse_curves, parse_input, parse_locres, parse_nav, parse_project_ini, parse_stealthball_array, parse_umg, parse_wwise). Registries: Makefile NORMALIZERS 33 = disk 33; manifest PRODUCERS 34 (33 + `usd_to_gltf`). | Migrate the 10 bespoke-CLI producers onto `producer_cli.parse_args/check_build`; assert NORMALIZERS == PRODUCERS−usd in `manifest_audit`.

`tools/parse_umg.py:479-481` | BAD_TEST_OR_GATE | P1 | PAR-38/row-63 STILL LIVE (LEAD-read verbatim): `--check` on missing output prints "not generated yet" and `return 0` — vacuous pass, exactly what `producer_cli.check_build` refuses. (parse_wwise/parse_audio_control `--check` also validate-only but return 2 on missing output — fail-closed, downgraded per L4.) | Return 1/2 on missing output under `--check`, or route through `producer_cli.check_build`.

`tools/parse_audio_control.py:318-328` | PARSER_DEFECT | P2 | `_scan_assets` silently `continue`s on `OSError`/`ValueError` (LEAD-read :320-328 verbatim) with no counter — corrupt dumps vanish from the control-plane census. | Count + warn (or fail) on unreadable/unparseable candidates.

`tools/parse_hearing.py:442-444` | PARSER_DEFECT | P2 | `portal_actors()` silently `continue`s on decode errors (LEAD-read verbatim) — a corrupt map drops all its acoustic portals unlogged. | Collect + report skipped files (stderr count or warnings list).

`tools/parse_curves.py:139-143` | PARSER_DEFECT | P2 | `_load()` reads with `errors="replace"` and returns `None` on `OSError`/`JSONDecodeError` with no log (LEAD-read verbatim) — decode damage flows into curve channels silently. | Strict UTF-8 decode + counted failure naming the path.

`tools/parse_clues.py:248-250,787-794` | PARSER_DEFECT | P1 | PAR-39 STILL LIVE: `ue_point_cm_to_m(non-dict)` → `[0,0,0]`; spawner else-branch emits origin+identity tagged `fallback_root_component` with no warning and no zero-count gate — a mis-transformed spawner lands at world origin silently. UE `BP_ReadableClueSpawner_Base` CDO authors `RootComponent` (L4), so a missing location is a parse failure, not a default. Code path live; on-disk census inconclusive (buckets don't expose `transform_source` counts). | Fail/warn-count when the fallback yields origin; gate the producer on zero fallback instances.

`tools/parse_gameplay.py:88-92` | INVENTED_LOGIC | P2 | `cap_radius_cm = 32.0` invented default before the capsule scan (PAR-39). Latent: UE `BP_Player_Base` CollisionCylinder authors `CapsuleRadius=32.0` (L4) and the loop overrides when present — but absence would ship an invented 32 cm silently, unlike the file's own `req()`-style half-height at :84-87. | `req()`/Fail when no capsule supplies `CapsuleRadius`.

`tools/parse_gameplay.py:562,571,905` | PARSER_DEFECT | P2 | `.get("Value", 0.0)` on ScalableFloat magnitudes in `build_downed`/`build_player_tools` bypasses the `is None` Fail guards — a GE export missing `Magnitude.Value` emits a silent 0.0 duration. Latent (on-disk 10.0/3.0/15.0/60.0 match UE today, L4). | `req()`-style fail on missing `Value` key.

`tools/parse_interactables.py:52-67,90,111-124,155-187` | PARSER_DEFECT | P2 | New fail-open gate (:360-389: loot tiers, jam, escape+door fields; SummonBox values verbatim vs `BP_EscapePoint.json` — L4 verified-clean) but silent classes remain in the same file: `unwrap_rows`/`find_default_object` return `{}` on miss, GA-lockpick null-chains can ship null fields, `parse_variations` empty ungated, `IsQuestRelated=False` invented default, `spawn_pool` skips non-numeric values silently. | Extend the gate to GA fields + non-empty variations; warn-count non-numeric loot rows.

`tools/test_parse_interactables.py:14-17,53-92` | BAD_TEST_OR_GATE | P2 | Docstring claims the `_run` fail_open gate is "exercised here" but the body never calls `_run`/`main` — asserts emitted keys + helpers only; the gate branch (empty tier / null escape → exit 1) is untested. | Add a `_run` invocation with a tampered/missing-field fixture asserting exit 1.

**PAR-30 verdict (no row — FIXED):** dual-emit explicit at `parse_gameplay.py:315-319`, anchored `:328-336` (LEAD-grep + L4); on-disk SurfaceType13/Ivy 1.25/1.25/dash 1.25/0.1 = UE 125 cm/s; `state_speeds` folded into `guard_ai.json` (:712-715), standalone absent. PAR-38 devices sites FIXED (warned :570,618,719,949,2002,2169,2200 per L4; residual silents :945-946/:954-955 → covered by the `power_wall`/hearing rows above as P2 debt, not re-rowed).

## Prior-claim adjudication (PAR tickets vs live HEAD)

| Ticket | Verdict at HEAD `1c8dc3ca` | Basis |
|---|---|---|
| PAR-01 | PARTIALLY FIXED (P1 residual) | `--check` defer + mesh_mats routing fixed; end-of-run raise after writes + `:1972/:2014` bypasses + missing-input `{}` remain (§A row 1) |
| PAR-02 | PARTIALLY FIXED (P2 residual) | dot12 raw-vs-raw + counter reset fixed; LEAD recount 35 whole-tree; sub-threshold/degenerate rewrites still unflagged |
| PAR-03 | FIXED | scan-by-type + post-parse counting (L2); only the 20-truncation residue (§A row 3) |
| PAR-04 | LARGELY FIXED (P2 residual) | drops counted, GLB validated (L2); LEAD recount wick_lift=210; thresholds UNVERIFIED_PORT_DECISION |
| PAR-05 | FIXED | caps loop precedes `write_text` (`parse_materials.py:1959-1975`, L3); recount 241/27 exactly at caps (1629 entries) |
| PAR-06 | FIXED on-disk / latent gap | caps now include stream/instance/companion (:1961-1967); 330-uncapped claim no longer reproduces; `reference-ranked` uncapped residue (§D) |
| PAR-07 | BEHAVIOUR FIXED / doc+dead-code STILL LIVE | Tier-3 returns `""`, Counter 0; dead dict + docstring residue (§D); need-existence UNVERIFIED beyond bounded scan |
| PAR-08 | LANDED (producer) / flame albedo STILL LIVE | DensityMap→opacity at :1415-1424/:1480-1481; both masters keep pirate ranked albedo in cap; luminance semantics UNVERIFIED — NEEDS UE5 DUMP |
| PAR-09 | MOSTLY FIXED / sidecar late-raise STILL LIVE | index/material fail-closed pre-write; mesh-sidecar late raise + uncounted non-list continues (§D) |
| PAR-10 | PRODUCER STILL LIVE / CONSUMER FIXED | gradient emitted every preset; consumer pads + defaults null falloff to counted 3.0, not gloomy (L3; prior cite stale) |
| PAR-11 | OUTCOME FIXED / fragility STILL LIVE | recount {5,27,4,8} reproduced; unreadable-dump→silent flip remains (§D row) |
| PAR-12 | FIXED | second_fog merge (Gloomy 0.12 own / Base 0.5,−3000 inherited), wind, camera_wetness dump-verified (L3) |
| PAR-13 | STILL LIVE | `enable_rain` intensity fallback + ambient-color null-dropping (§D rows); header proof `Engine.hpp:14627` |
| PAR-14 | FIXED (producer+consumer) | `_starts_on_from_state` null+counted; consumer fail-closed OFF (LEAD-read); base-CDO default UNVERIFIED sub-claim |
| PAR-15 | FIXED (producer) / manifest partial | 14-key loaded/whole split; Σloaded-excl-magnetic=2095, Σwhole=2376; `family_count==14` residue §E |
| PAR-30 | FIXED | dual-emit + anchor; folded `state_speeds`; standalone absent |
| PAR-31 | PARTIAL | fail-safe nulls + counted warn fixed; 46-event extraction gap (§E) |
| PAR-32 | STILL LIVE | `ETATDifficulty` header proves order; payload still "unproven"; 24/25 sections unconsumed |
| PAR-33 | STILL LIVE (census corrected) | 20/33 import producer_cli; bypass=10 (not 13); registries 33/34 |
| PAR-38 | MIXED | devices sites FIXED; sweep silents (umg/audio_control/hearing/curves) STILL LIVE (§E) |
| PAR-39 | STILL LIVE | clue origin fallback (§E P1), capsule 32.0 + Value 0.0 latent (§E P2s) |
| PAR-16, PAR-17 | FIXED (alignment) / doc residues | tuple landed `parse_vfx.py:68` (LEAD+L3); systems=120, opacity renderers=23; `sprite_tokens.gd` header + alphabetical fallback residues (§D) |
| PAR-18 | AUDIO LEGS FIXED / default-exit STILL LIVE | `Program.cs:90` incl. `"audio"` + gate before Oodle; `Makefile:97` audio `--fail-on-error`; other stages still exit-0 (§C row 2) |
| PAR-19 | MIXED | Tables plugin roots + UDS queue FIXED (`Exporter.cs:212-214,460`); disjuncts dead (§C); sidecar/AddObjectPath mount hole STILL LIVE (latent, 0 current refs) |
| PAR-20 | STILL LIVE (all three) | `--read-script-data` zero callers; PrintUsage omissions; `all` subset (§C rows) |
| PAR-21 | MOSTLY STILL LIVE | nav Count, FaceMean, meshes-null-error, Census classes[0], FindUsmap order, filtered wiring (§C); counts-fixed catches + Oodle-order sub-claims FIXED |
| PAR-22 | FIXED (wording residue → §B row 1) | synth deleted, 9/9 tags verified recount (L5) |
| PAR-23 | FIXED (per-line bound → §B row) | fail-closed census; L5 recount 0 unrouted (109 loc / 100 port / 1555 authored); LEAD recount `st_port.json` count=100, sites=116 |
| PAR-24 | FIXED (P2 residues → §B rows) | norm-dup guard, decoded storage, corrupt→SystemExit no-write (L5) |
| PAR-25 | FIXED | test tracked + wired `Makefile:167`, cases incl. scan/corrupt/escape (L5) |
| PAR-26 | FIXED (committed; pin weakness → §B row) | `manifest_audit.py:185-211,1774-1791` (L5) |
| PAR-27 | FIXED (family_count residue → §B row) | `_check_devices` pins 2095/2095/2376 (L5) |
| PAR-28 | FIXED | baseline sha256 == attestation tip `26d4d5a2…948`, 24-line chain continuous (L5 python) |
| PAR-29 | FIXED (stale-risk) | floors 361 / 227-190-37 / 444; contracts 36/15; pins corrected — but `gate_manifest.log` predates HEAD (L5) |
| PAR-34 | FIXED | `--require-logs` wired in Makefile/sonar/runner; count 73=73=73; `gate_marker`/`gate_marker_re` split (L5; LEAD-grep `EXPECTED_RUNNER_GATE_COUNT=73`, `EXPECTED_GATES=73`) |
| PAR-35 | STILL LIVE (mitigated on disk) | §B rows (census/logic_data absence paths) |
| PAR-36 | STILL LIVE | §B row 1 (uid/cbmignore unwired) |
| PAR-37 | STILL LIVE (P1) | §A row 6; LEAD recounts verify both halves (478 lockdown records / 0 consumers; `ambient_sod` 0/108 files) |

## Verified-clean (live at HEAD)

- `tools/parse_tables.py` `--check` corrupt-defer (`main():5409-5429`, LEAD-read), `_run()` counter resets (`5342-5345`, LEAD-read), scan-by-type datatable selection (L2), Wick drop counting + GLB componentType/bounds validation (L2, LEAF-CITED), `write_device_manifest` deleted (absence LEAD-verified; removal dated `eb4d2b0f`).
- `tools/tat-extract/` pins unchanged and verified (csproj/lockfile `1.2.2.202611`, `global.json` SDK 10.0.404 `rollForward:disable`, Oodle constants = `oodle_pins.json` — L1 parsed live); counted sidecar catches (`Exporter.cs:281,415,422`); Tables plugin roots + UDS queue (`:212-214,460`); usmap exit-2 gate before Oodle (`Program.cs:90-101`).
- `tools/extract_audio.py` synth deletion + prune loop + 9/9 verified tags, `tags_fallback=0` (L5 recount, n=9).
- `tools/build_port_copy_table.py` fail-closed `census_unrouted()` (marker-independent), decoded text storage, corrupt-table `SystemExit` with no write, tracked+wired test suite (L5).
- `tools/manifest_audit.py` `EXPECTED_FILE_DECREASES` committed with fail-closed gate (`:185-211,1774-1791`); `_check_devices` strengthened pins (L5).
- Attestation chain: tip == baseline sha256, every `prev_sha` chains (L5).
- `tools/check_gate_ratchet.py` `--require-logs` in all three invokers; runner count agreement 73 (L5 + LEAD-grep); `gate_marker` literal vs `gate_marker_re` regex split correct (L5).
- `tools/generated_key_contracts.json` 36 files / 15 gameplay, no stale `devices.json`/`state_speeds.json` entries; `test_key_contracts.py` pins corrected to 36/15 (L5).
- `tools/tat-extract/Program.cs:90` usmap list incl. `"audio"` + `Makefile:97` audio `--fail-on-error` (LEAD-grep).
- `docs/REWRITE_SUMMARY.md` committed (was the prior-wave BROKEN P1) (LEAD `git cat-file` + log).

## Counts by severity (final — all five lanes returned)

- P0: 0
- P1: 14 (parse_tables 3: PAR-01-residual, PAR-37, stem-guess; gates 2: uid/cbmignore unwired, content_overrides --table-only; tat-extract 3: nav-Count, fail-on-error default, filtered unwired; materials/weather 4: DensityMap-form, sidecar late-raise, ambient-color null-drop, guildhall silent-flip; sweep 2: umg vacuous --check, clue origin fallback)
- P2: 62
- Total finding rows: 76 (machine-counted `| P1 |`/`| P2 |` rows; PAR-30 FIXED contributes no row). Residual UNVERIFIED: parse_tables volumes region (not re-read), base-turret CDO `bIsOn`, flame-record denominator, PAR-07 need-existence beyond bounded scan.

## Coverage honesty

- **L2 (parse_tables):** read fully 1-340, tail `_run`/`main` (4894-5438 sampled ranges), wick/basis/ambient/modern-fix regions by grep+read; middle `extract_levels` (2535-2759, 2960-4339, 4500-4689) sampled, not line-by-line. Supplement landed fragments (test greps, `write_device_manifest` deletion dating); volumes-region read not re-done this pass (carried UNVERIFIED). LEAD recounts this turn closed the basis (35), wick-lift (210), lockdown (478/0 consumers), and ambient (0) numbers.
- **L1 (tat-extract):** both .cs files read in full (402 + 1680 lines); Makefile extract recipe + `check_census.py`/`test_extractor_cli.py` grep-surveyed only; live sidecar-prefix survey (Game=4144/Engine=140/plugin=0) + filelist plugin counts. Test *execution* UNVERIFIED (read-only brief).
- **L3 (materials/weather/vfx):** all 3 producers + cited consumer lines, generated Censuses (materials 1629, systems 120, 16 weather presets), UE dumps for DensityMap/gradient/presets/Guildhall evidence + `Engine.hpp` lines. NOT run: no producer re-execution; PAR-07 scan bounded (n=365 name+TPV, CachedExpressionData not simulated) — need-existence UNVERIFIED; luminance-vs-alpha NEEDS UE5 DUMP.
- **L5 (gates/contracts):** PAR-22..29,34,35,36 fully re-verified with inline python recounts (methods + n in its report); full bodies of `check_clue_quests/check_devices_runtime/check_literal_greps/check_parser_coverage/check_generated_schemas/check_cubemap_export` and mid-`manifest_audit` NOT re-read — UNVERIFIED beyond cited greps; `consumer_allowlist` 19→17 arithmetic UNVERIFIED this pass. No gate/make/Godot executed — all verdicts static + recount evidence.
- **Lead:** HEAD/branch/clean-tree, committed-summary fact, diff stats, `Program.cs:90`/`Makefile:97`/`parse_vfx.py:68`/`parse_materials.py:1418,1481` greps, `_run`/`main`/`_set_roots` reads, `st_port.json` count/sites read. Ground-truth trees present read-only (`tools/ue4ss/output/*.usmap`, `/tmp/tat2_re_tools/{retoc,CUE4Parse,TatDump}`) — spot values not re-extracted this compile; UE5-value claims for L3/L4 rows remain UNVERIFIED until those lanes land.
- **NOT INSPECTED:** parse_tables volumes region (prior-audit residual carried UNVERIFIED), any runtime behaviour (no Godot/make run by brief), generated-tree equivalence to a HEAD-only regen (on-disk census = current checkout state).

## Leaf return ledger (interim)

| Leaf | Session | Scope | Status |
|---|---|---|---|
| L1 | `ses_da2016f1bffetIJF7tAYFPjMWN` | tat-extract C# | RETURNED full (incorporated §C) |
| L2 | `ses_da2016f1dffeNoWZmMS6ZzXPvr` | parse_tables.py | RETURNED (main + supplement fragments §A; remainder lead-closed, volumes UNVERIFIED) |
| L3 | `ses_da2016f2bffetr5P1EI8MlU0VJ` | materials/weather/vfx | RETURNED full (incorporated §D) |
| L4 | `ses_da2016f08ffeJ8GpldFgMUvWDO` | devices/gameplay/rest | RETURNED full (§E; lead-corroborated) |
| L5 | `ses_da2016f09ffeQ3ZOmyz7Uq3OFv` | gates/contracts/port-copy/audio | RETURNED full (incorporated §B) |
