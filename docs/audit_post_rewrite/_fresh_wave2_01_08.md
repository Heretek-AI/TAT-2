# Wave-2 Fresh Verification — Domains 01 + 08 (Depth-1, interim compile)

- **Role:** Fresh Wave-2 adversarial verifier (Depth-1) for `_fresh_01` + `_fresh_08`. Zero-trust: Wave-1 text treated as untrusted claims; every verdict below is from live reads/greps/recounts this session at HEAD `1c8dc3ca`, branch `rewrite`.
- **Constraints honored:** read-only (no edits besides this file; no make/CI/Godot/producer runs). Inline read-only JSON/hash recounts only.
- **Leaf ledger:** 2 Depth-2 leaves fanned out in parallel — 01-parsers leaf `ses_da1fa2a20ffe3pexT45ZBiXcj1`, 08-runners leaf `ses_da1fa2a21ffeNxyIHf47GCQBJr` — **both RETURNED** and adjudicated in Addendum A (§6). §1–§5 below are the Depth-1 interim compile (written under deadline pressure before leaf returns landed); §6 records where leaves confirmed, strengthened, or overruled Depth-1 grades. Two Depth-1 grades were overruled by leaves (PAR-33 census; infra-stamp attribution note) — marked inline in §6, §1–§5 retained verbatim for audit trail.
- **Verdicts:** `CONFIRMED` = Wave-1 claim true at live file:line. `REFUTED` = premise false at HEAD. `PARTIAL` = code shape true but severity/scope overstated or a sub-claim unverified.

---

## 1. Domain 01 — `_fresh_01` (claimed P1×14, P2×62, total 76)

### 1A. All 14 P1 rows, graded

| # | Wave-1 row (short) | Verdict | Live evidence (repo-relative) |
|---|---|---|---|
| 01-P1-1 | PAR-01 residual: writes before corrupt raise; `:1972/:2014` bypass `_load_dump`; missing `mesh_materials.json` → `{}` | **CONFIRMED (PARTIALLY-FIXED label accurate)** | `tools/parse_tables.py:5346-5367` `_run()` writes then raises, code admits residual at `:5352-5361`; `--check` defer at `:5409-5429` verified; direct `json.loads` in `load_content_overrides` (~`:1972`) and `_validate_content_overrides` (~`:2014`) bypass `_load_dump:35`; missing-file `{}` at `:2381-2387` (`loaded=_load_dump` only if exists :2382-2385) |
| 01-P1-2 | PAR-37: `_ambient_node_fields` dead args; `lockdown_binds` 478 records / 0 consumers; `ambient_sod` 0 | **CONFIRMED** | `tools/parse_tables.py:1719-1741` body reads only `cprops`, ignores `bp_class/stub_name`; sole call `:2624` `_ambient_node_fields(_acp)`; lead recount over 108 `game/data/generated/levels/**/*.json`: `lockdown_binds`=478 records, `ambient_sod`=0, `grep -rn lockdown_binds game/src game/tests` rc=1 (0 consumers) |
| 01-P1-3 | Stem-guess mesh fallback, no `mesh_source` | **CONFIRMED** | `tools/parse_tables.py:2781-2783` (`jname.rstrip("0123456789")` → `glb_by_name.get`) and `:2932-2939` (`base_c` + `"deskvariant"` → `sm_deskvariant_b/a`); emitted leaf records sampled have no `mesh_source`; guess indistinguishable from authored bind |
| 01-P1-4 | `check_uid_duplicates.py` + `check_cbmignore.sh` unwired | **CONFIRMED** | `grep check_uid_duplicates\|check_cbmignore Makefile build/qa/run_final_gates.sh .github/` rc=1 (no hits) |
| 01-P1-5 | `check_content_overrides` sole wired invocation is `--table-only`; full `check_applied` ungated | **REFUTED as stated → PARTIAL (downgrade P1→P2)** | `--table-only` is sole mode only in ratchet legs (`Makefile:230`, `build/qa/run_final_gates.sh:1163` inside `qa_gate_ratchet`, `sonar.yml`). But full mode **is** wired: `Makefile:214-215` target `content-overrides` runs bare `check_content_overrides.py` (= `check_applied`, `tools/check_content_overrides.py:433-434`), `:161` `audit:` depends on it, and `run_final_gates.sh` runs `gate audit … make audit`. Residual truth: the ratchet leg itself is table-only, so a `--require-logs` pass does not prove applied-override validity — P2 residue, not P1 |
| 01-P1-6 | PAR-21a Nav counts ok unconditionally despite `cache_decompress_fail` | **CONFIRMED** | `tools/tat-extract/Exporter.cs` (~`:1195`) `Count("nav", true)` unconditional after doc write; `decompressFail` emitted in doc (~`:1476`) but never feeds `FailCount` |
| 01-P1-7 | PAR-18c default exit 0 unless `--fail-on-error`; flag only on audio/cubemaps/filtered-json | **CONFIRMED** (audio-leg-FIXED sub-claim also confirmed) | `tools/tat-extract/Program.cs` return `opt.FailOnError && ex.FailCount > 0 ? 1 : 0` (~`:160`); `Makefile` grep `fail-on-error` = `:64` json-filtered, `:97` audio, `:116` cubemaps only; audio in usmap-gate list `Program.cs:~90-91` (incl. `"audio"`) confirmed |
| 01-P1-8 | `Report()` `filtered` census promise unwired in `check_census.py` | **CONFIRMED** | `Exporter.cs:~1663-1671` emits `filtered` dict with comment promising `check_census.py` assertion; `grep filtered tools/check_census.py` rc=1 |
| 01-P1-9 | PAR-08 DensityMap substring → opacity; both masters keep `fallback-ranked` pirate albedo in 241 cap | **CONFIRMED (producer + generated); luminance-vs-SubUV semantics UNVERIFIED** | `tools/parse_materials.py:1418-1424` `"density" in pname` → `texs.opacity`, `:1480-1481` cached-expr twin; lead recount of `game/data/generated/materials.json` (1629 entries): `M_AtlasPlayAdvanced_v2` and `MI_FlameCandleOrangeB` both `texs.opacity=*Density*.png` + `albedo=T_Atlas_B_01_BC.png`, `albedo_source=fallback-ranked`; Counter `fallback-ranked=241` exactly at cap |
| 01-P1-10 | PAR-09 sidecar late-raise after writes | **CONFIRMED** | `tools/parse_materials.py`: pre-write raise for material dumps (~`:1763-1768`) and corrupt-index `SystemExit` (~`:1269`) verified, but mesh-sidecar append (~`:1994`) raises only at `:2205-2212` backstop, after `materials.json` `write_text` (~`:1975`, caps loop `:1959-1973` precedes it) |
| 01-P1-11 | PAR-13 `_num(FLinearColor dict)` → null; ambient color scale null in 16 presets | **CONFIRMED** | `tools/parse_weather.py:~492-494` `fog.get("SkyAtmosphereAmbientContributionColorScale")` via `_num`; lead recount `game/data/generated/weather/*.json`: 16 preset files, `"sky_atmosphere_ambient_color_scale": null` in all 16 (`map_weather.json` has 0 occurrences) |
| 01-P1-12 | PAR-11 `count_exports`=0 on unreadable → guildhall silent flip | **PARTIAL (code CONFIRMED; on-disk outcome leaf-pending)** | `tools/parse_weather.py:616-622` `count_exports` returns 0 on `OSError/JSONDecodeError`; `:634-644` all-4 `>0` gate; `:698-710` fallback `parser_default/midnight_clear`. Wave-1 recount {wet=5/haze=27/cloud=4/moon=8} not re-derived this session — leaf pending |
| 01-P1-13 | PAR-38 `parse_umg --check` missing output → `return 0` | **CONFIRMED** | `tools/parse_umg.py:~479-481` prints "not generated yet" then `return 0` |
| 01-P1-14 | PAR-39 clue origin fallback `[0,0,0]` silent | **CONFIRMED (code path)** | `tools/parse_clues.py:248-250` `ue_point_cm_to_m(non-dict) → [0,0,0]`; spawner else-branch (~`:787-794`) emits origin+identity `fallback_root_component` with no count gate in sampled lines. On-disk fallback-instance census remains inconclusive (Wave-1 honest) |

### 1B. FIXED / PARTIALLY-FIXED claims (adjudication table spot-verified)

| Claim | Verdict | Live evidence |
|---|---|---|
| PAR-02 PARTIALLY FIXED; `basis_repaired:true`=35 whole-tree | **CONFIRMED (count + reset); threshold sub-claim PARTIAL** | Lead recount: 35 `basis_repaired:true` over 108 level files; reset `parse_tables.py:5342-5344` (`SKIPPED_CORRUPT.clear()`, `BASIS_REPAIRED_COUNT=0`). Gram-Schmidt sub-threshold detail leaf-pending |
| PAR-04 wick_lift=210; drops counted | **CONFIRMED (count); threshold provenance UNVERIFIED** | Lead recount: `wick_lift_y`=210 records. Clustering-constant provenance not re-derived — leaf pending |
| PAR-05 FIXED (caps before write) | **CONFIRMED** | `parse_materials.py:1959-1975` caps loop strictly before `write_text`; Counter at caps exactly (241/27/289/26/10/5, total 1629) |
| PAR-06 FIXED on-disk; `reference-ranked` latent uncapped | **CONFIRMED** | Caps dict `:1959-1967` has no `reference-ranked` key; on-disk Counter has 0 `reference-ranked` (authored 779/stream-ranked 289/none 252/…) |
| PAR-07 behaviour FIXED, dead dict/docstring live | **CONFIRMED** | `CATEGORY_FALLBACK_STEMS` retained at `parse_materials.py:557`; `fallback-category` cap 0 at `:1960`; need-existence beyond bounded scan UNVERIFIED (Wave-1 honest) |
| PAR-09 materials half FIXED | **CONFIRMED** | Corrupt-index `SystemExit`, `exp is None` counted (`skipped_no_exp`, ~`:1306`), pre-write raise — sed-verified. Non-list `continue` uncounted (~`:1294`) also confirmed as P2 residue |
| PAR-12 FIXED (second_fog/wind/wetness) | **PARTIAL (leaf pending)** | `gloomy.json` generated shows `second_fog {density 0.12, height_falloff 0.5, height_offset -3000}` consistent, but full dump-vs-generated diff leaf-pending |
| PAR-14 FIXED producer+consumer | **PARTIAL (producer CONFIRMED; consumer leaf-pending)** | `parse_devices.py:259-264` `_starts_on_from_state` returns `None`+counts when `bIsOn` absent; `power_switch` reads CDO `:1626-1632`. Consumer `security_turret.gd` fail-closed read leaf-pending. Base-CDO default UNVERIFIED (Wave-1 honest) |
| PAR-15 producer FIXED (14 families) | **CONFIRMED (tables); manifest residue CONFIRMED** | `EXPECTED_FAMILY_COUNTS_LOADED/_WHOLE` at `parse_devices.py:211,227` (14 keys, `power_wall:15` both); `tools/manifest_audit.py:~1078` asserts only `family_count==0` fails, total/Σloaded/Σwhole pinned 2095/2095/2376 at `:1073-1089` |
| PAR-16/17 alignment FIXED | **CONFIRMED** | `parse_vfx.py:68` `TEX_PREFERENCE=("opacity","albedo",…)` opacity-first; alphabetical second-loop fallback at `:202-207` confirmed as P2 residue |
| PAR-22 wording residue | **CONFIRMED** | `tools/convert_wwise.py` grep `synthesized fallback kept` at `:566,572,578,590,595(…)` — false since synth deletion. Exact Wave-1 census "8 sites" leaf-pending |
| PAR-23 FIXED (per-line bound) | **CONFIRMED** | `build_port_copy_table.py:147` `census_unrouted()` marker-independent; `:261` `range(2,5)` lookahead skip confirmed; per-line `splitlines`+`LOC_RE/ST_RE` at `:183-200` confirmed as P2 bound |
| PAR-26 pin weakness | **CONFIRMED** | `manifest_audit.py:185-211` `EXPECTED_FILE_DECREASES` floors are counts (23, 5019) not filenames; `:1774-1791` decrease branch accepts `digest >= floor`. `grep EXPECTED_FILE tools/test_manifest_audit.py`=0 confirmed |
| PAR-32 STILL LIVE | **CONFIRMED** | `tools/parse_project_ini.py:97,898` still `"unproven: index order only"`, docstring `:158-164` "no CXXHeaderDump source exists" — false: `tools/ue4ss/output/CXXHeaderDump/TAT_enums.hpp:312-317` `Easy=0, Normal=1, Hard=2` verified verbatim |
| PAR-33 STILL LIVE, census 20/33, bypass=10 | **CONFIRMED** | Lead recount: 20/33 `tools/parse_*.py` import `producer_cli`; bypass set = `parse_audio_control, parse_collision, parse_curves, parse_input, parse_locres, parse_nav, parse_project_ini, parse_stealthball_array, parse_umg, parse_wwise` (10) — exact match |
| PAR-03, PAR-10 consumer, PAR-25, PAR-28, PAR-29, PAR-30, PAR-34 (wiring half) | **PARTIAL (leaf pending)** | Spot-consistent where grepped (`--require-logs` at `Makefile:231`; `EXPECTED_RUNNER_GATE_COUNT=73` `check_gate_ratchet.py:952`), but attestation-chain / `state_speeds` fold / consumer-pad details leaf-pending; not graded CONFIRMED |

P2 spot-checks (lead): `_WICK_TIP_CACHE` defined `:56`, used `:69-70,131`, never cleared in `_run:5342-5345` (only `SKIPPED_CORRUPT`/`BASIS_REPAIRED_COUNT`/`_GLB_SKIPPED_ACCESSORS` reset) — **CONFIRMED**. `write_timelines` snapshot `parse_tables.py:5065` `"skipped_corrupt": len(SKIPPED_CORRUPT)` mid-run — **CONFIRMED**. `check_census` absent-census skip (`tools/check_census.py` else-branch prints note, disk floor only) — **CONFIRMED**. `check_logic_data` portal asserts gated on `DEVICES.is_file()` else note (~`:501-515`) — **CONFIRMED**. `power_wall` hardcode `parse_devices.py:1620-1625` `starts_on: True` with all-15-placements comment — **CONFIRMED** as stated. `verify_wav` dead at `tools/extract_audio.py:296` (definition only in tools grep) — **CONFIRMED**.

### 1C. Domain 01 corrected counts

- Wave-1 internal arithmetic: backtick finding rows machine-count = P1×14 + P2×62 = 76 — **matches its stated totals** (naive `| P1 |` grep=15 includes the counts-prose line).
- After adjudication: 01-P1-5 premise refuted → row retained as P2 residue. **Corrected: P0×0, P1×13, P2×63, total 76 rows** (of which 1 P1 premise refuted-as-stated, 13 P1 code claims confirmed/partial-confirmed above; PAR-12/14-consumer/25/28/29/30 FIXED sub-claims adjudicated in §6).

---

## 2. Domain 08 — `_fresh_08` (claimed P0×3, P1×18, P2×44, total 65)

### 2A. All P0 + P1 rows, graded (runner semantics at live file:line)

| # | Wave-1 row (short) | Verdict | Live evidence |
|---|---|---|---|
| 08-P0-1 | `sonar.yml --require-logs` vs gitignored evidence dir → CI always fails | **CONFIRMED** | `.github/workflows/sonar.yml:97` `--require-logs` (sole grep hit); `tools/gate_ratchet.json` `evidence.dir=docs/reports/logs/final`; `.gitignore:47` `docs/reports/logs/final/` + `:64` `docs/reports/logs/*`; `git ls-files docs/reports/logs/final`=0; `tools/check_gate_ratchet.py:1464-1465` `verify_logs = require_logs or … or has_logs` — fresh checkout fails closed. Local `Makefile:228-231` `--require-logs` has same clean-checkout trap (Leaf D P1 row also **CONFIRMED**) |
| 08-P0-2 | Parallel vacuous PASS on typo `--only` (0 rows → exit 0) | **CONFIRMED** | `build/qa/run_gates_parallel.sh:222-225` `selected()` no name validation; `:239` truncates `RESULTS`; `:349` awk counts fails, `:357-358` `PARALLEL_GATES PASS` + `exit 0` whenever fails=0 — 0 selected rows ⇒ PASS. Serial contrast: `run_final_gates.sh:198 EXPECTED_GATES=73`, `:1168-1171` exit 6 on count mismatch (sed-verified) |
| 08-P0-3 | Parallel tail missing `e2e_errscan`+`gate_ratchet` vs header `:24-27` | **CONFIRMED** | Header `:24-27` promises both in TAIL; actual tail `:205-207` = `run_tests/e2e/e2e_a2` only (grep `add_task tail`); serial has them (`run_final_gates.sh:612` errscan, `:1160-1166` ratchet `--require-logs`); checker binds serial only (`check_gate_ratchet.py:952-953` `EXPECTED_RUNNER_GATE_COUNT=73`, `RUNNER_PATH=…/run_final_gates.sh`) so `final-parallel` logs can never satisfy it |
| 08-P1-1 | Sonar job named "GDScript ratchet" runs zero Godot gates | **CONFIRMED** | `sonar.yml:79-97` job runs only `py_compile` + `--table-only` + `--require-logs`, then echo-prints floors; grep Godot/make-test across `.github/workflows/` = echo strings only (`sonar.yml:103-107,119`) |
| 08-P1-2 | `ocr.yml` caller has no `if:` gate; SHA comment mismatch | **CONFIRMED** | `.github/workflows/ocr.yml:39-42` `review:` job has no `if:`, `uses: …ocr-review.yml@8cce3bf9… # main` (L40); comment L31 cites `@ce19ee8d…` + "(job if below…)" — false. Nuance: concurrency block (L3-26) does evaluate author-association/prefix for grouping (`noop-…` run_id for non-members) but does not skip dispatch — Wave-1 premise stands |
| 08-P1-3 | Baseline infra stamps drift ×2 | **CONFIRMED** | Lead hashlib recount: `Makefile` stamped `9e4888dc…` → live `f49d6bfc…`; `tools/tat-extract/Program.cs` stamped `df254bd2…` → live `3171a8bd…`; other 12/14 match `tools/audit_baseline.json:44-102` (`written_utc 2026-12-09T21:37:49Z`) |
| 08-P1-4 | Baseline producer stamps drift ×5 | **CONFIRMED** | Lead recount 34 producers, 5 drift, exact Wave-1 list: `parse_devices fd6bf3f9`, `parse_gameplay 5558c556`, `parse_interactables 1b5e9c4d`, `parse_materials 03ee18d2`, `parse_tables f696a98a` (live prefixes) |
| 08-P1-5 | Makefile string-audit floors below ratchet/live | **CONFIRMED** | `Makefile:197` `--min-routed 306 --min-authored 195 --max-invented 112` vs `gate_ratchet.json` `string_audit {373/271/104}` vs live `docs/reports/logs/final/string_audit.log` `routed=380 authored=289 invented=93` |
| 08-P1-6 | Parallel missing-gate family (`make audit`, `p0b_route_self_test`, `guard_placement`) | **CONFIRMED** | Grep `p0b_route_self_test\|test_w10a2_guard_placement\|make audit` in parallel runner = only comment hits (`:25-26`) + `test_e2e_errscan_min_tamper:213`; serial has all (`run_final_gates.sh:1153` audit, `:520-523` guard, `:1062-1064` p0b_route). Py shard `:216-218` runs only string/greps/texture-cap by name vs `Makefile:161-162` 9-step audit |
| 08-P1-7 | Parallel e2e-310 regex accepts unmarked skip | **CONFIRMED** | Parallel `:206` `R:SUMMARY: fails=0 passed=(310\|311) total=311` regex-only; serial `:588-593` adds `e2e_310_unproven` marker check → `_fail_gate … 4` |
| 08-P1-8 | Parallel roof-collision self-echoed marker | **CONFIRMED** | Parallel `:194` command echoes its own `ROOF_COLLISION_MODES PASS authored=0 aabb=0` (the `L:` marker, per-mode exit-code only); serial `:548,560` greps `ROOF_COLLISION_SUMMARY: fails=0` per mode before echo `:565` |
| 08-P1-9 | Parallel wave2/nav outer 300s < inner budgets | **CONFIRMED** | Parallel `:190-191` caps 300/300; `run_wave2_probes.sh:50-58` 9 probes sum 240+180×4+240+180+240+180 = 1800s inner budgets; `nav_runtime_probe.sh:45` inner `timeout 600`. Serial imposes no outer cap on either |
| 08-P1-10 | Parallel no runner lock / no held-lock refusal | **CONFIRMED** | Parallel startup `:101-104` is only `cd`+`mkdir`; no `${LOCK}.runner` flock, no `flock -n "$LOCK"` refusal. Serial `:112-121` + `:179-183` verified by Wave-1 B and consistent with lockfile `:66` |
| 08-P1-11 | `run_tests.gd` suite-93 SKIP-pass on absent filelist | **CONFIRMED** | `game/tests/run_tests.gd:~10928-10931` else-branch prints `SKIP: 93 … absent` and never sets `t02_prov_ok=false`; `_w3_check(… t02_prov_ok …)` can still PASS. Directly contradicts comment `:10906-10907` "a missing dump is a loud SKIP, never a silent pass" (sed-verified) |
| 08-P1-12 | `run_tests.gd` suite-97 three SKIP branches (91a/91c/91e-bis) | **CONFIRMED** | Inside `_run_suite97` (`:12919`): `elif sight_skipped>0` prints `[91a] SKIP` bypassing `sight_checked!=14` guard (`:13015-13017`); `else` prints `[91c] SKIP: detection.json absent` (`:13056-13057`); `else` prints `[91e-bis] SKIP` (`:13144-13145`) — none append `problems` (sed-verified) |
| 08-P1-13 | Migrated count gates empty ratchet bindings (B P1 ⊂ D P2) | **CONFIRMED** | `run_final_gates.sh:410-428` four `[0-9]+`/fails-only markers; `check_gate_ratchet.py` `RUNNER_GATE_BINDINGS` (`:954+`): `probe_safe_dressing/probe_render_t07/probe_turret_120_122/probe_turret_tracking` all `()`; `gate_ratchet.json` has none of these 4 keys (lead JSON check = `[]`). Full empty set = 8 incl. `test_check_nav_census, test_analyze_counts, test_e2e_errscan_min_tamper, gate_ratchet` — matches Leaf D |
| 08-P1-14 | EXPECTED_GATES=73 = executed = checker (prior-claim table) | **CONFIRMED** | `run_final_gates.sh:198 EXPECTED_GATES=73`; lead count `^gate`=6 + `^gate_marker`=38 + `^gate_marker_re`=29 = 73; `check_gate_ratchet.py:952 EXPECTED_RUNNER_GATE_COUNT=73`. Timeout wrappers executable = 1 (`:453 timeout 300 … probe_den_ui`), rest comments (`:437,449,1067`) — Leaf B timeout P2 **CONFIRMED** |
| 08-P1-15 | Suite-96 fail-closed FIXED (prior-claim table) | **CONFIRMED** | `run_tests.gd:~10984-10991` non-Array/error → appends problem `"suite 96 returned no problem list … fail closed"` → `FAIL: 96`, `fails+=1` (sed-verified) |

Remaining Leaf D/E P1 rows (`Makefile` gate-ratchet unpassable = 08-P0-1 twin, **CONFIRMED** above) are graded; Leaf E sonar P1 (08-P1-1) confirmed. No other P1 in `_fresh_08` remains ungraded.

### 2B. P2 samples + refutation

| Row | Verdict | Live evidence |
|---|---|---|
| `probe_leak` boot-only marker (B P2) | **CONFIRMED** | `run_final_gates.sh:573` marker `"PROBE start"`; `game/probe_leak.gd:12` prints it first, unconditional `quit(0)` at `:49`, no assert/fail path in full read |
| Parallel dead `TAT2_GATE_TIMEOUT` knob (C P2) | **CONFIRMED** | `:72` defined, `:95-99` validated, `:337` printed, never consumed; `run_one:263` `timeout "$to"` uses per-task column only |
| Parallel timeout missing `-k` (C P2) | **CONFIRMED** | `:263` `timeout "$to" bash -c "$cmd"` no `-k/--kill-after`; compound tasks (`:192,194`) put bash layers between timeout and Godot |
| Parallel dry-run PASS (C P2) | **CONFIRMED** | `:251-252` dry-run sets no rc, appends PASS row `:275`, ends `PARALLEL_GATES PASS :357`; usage `:57` claim false. `--list` mkdir side-effect at `:104` also present |
| Parallel godot comment vs jobs=1 (C P2) | **CONFIRMED** | `:108-109` comment "godot (parallel…)" contradicts execution `:344 run_shard_parallel godot 1` + comment `:339-343`; header `:10-12` "overridable" timeout claim also false (dead knob above) |
| Prior-17 regex-in-fixed-string FIXED | **PARTIAL (leaf pending)** | Counts 38 literal / 29 regex verified; per-site metacharacter audit of all 38 literal markers leaf-pending. `probe_render_t07` literal-in-`-E` at `:428→:305 grep -Eq` confirmed by read |
| Suite-181 claim scope (A P2) | **CONFIRMED in part** | Wave-1 scope correction stands as *claim hygiene*; full table-row census (132 rows / max id 232) leaf-pending |
| `measured_on=865c2cfe` stale provenance (D P2) | **PARTIAL** | Value confirmed in `gate_ratchet.json`; `git merge-base --is-ancestor` check leaf-pending (not run by Depth-1 this session) |
| Floors below live (compile 361→382, passes 444→449) (D P2) | **CONFIRMED** | `gate_ratchet.json` floors 361/444; live `compile.log: scripts checked: 382`, `run_tests.log ^PASS` count = 449 (lead grep) |
| **§3F vacuous-probe P2 (`probe_door_aperture`, `probe_spawner_require_variant` unconditional PASS+quit(0))** | **REFUTED** | Full-file reads this session: `game/tests/probe_door_aperture.gd:24-28` sets `ok=false` on non-trimesh → `printerr FAIL; quit(1)` conditional, PASS at `:29-32` only after; `game/tests/probe_spawner_require_variant.gd` accumulates `failures[]` via `_expect`, `:246-249` `if not failures.is_empty(): quit(1)` before PASS `:250-251`. Both probes *can* fail. Only cosmetic residue: spawner PASS print uses literal counts `selection=2 application=6` instead of measured values — P2 wording at most, premise false. Wave-1 itself flagged "full-file recheck required" — recheck refutes it |

### 2C. Domain 08 corrected counts

- Wave-1 stated totals (3/18/44 = 65) **do not match its own finding rows**: backtick-row machine count = **P0×3, P1×17, P2×41 = 61** (its §7 table sums P1 to 17, P2 to 41 — the 18/44/65 totals are arithmetic fabrications, phantom +1 P1 / +3 P2).
- After adjudication: §3F probe P2 refuted (−1 P2). **Corrected: P0×3, P1×17, P2×40, total 60 rows.** Fix-family dedup (Wave-1 §7 notes, retained here): B-P1 ⊂ D-P2 empty-binding family (1 fix); D-P1 parallel-missing ⊂ C-P0/P1 missing-gate family (1 fix) — unique fix families ≈ 57 behind 60 rows. All 3 P0s confirmed at stated severity.

---

## 3. Cross-cutting fabrication / citation check

- **No absolute home paths** in either Wave-1 file (lead grep for absolute-home prefix returned no lines) — repo-relative-path contract honored.
- **No fabricated file:line** found in checked rows: every P0/P1 citation resolved to the claimed code (within ±3 lines where noted). The two premise failures are reasoning failures, not invented citations: `_fresh_01` content-overrides P1 ignored `Makefile:214-215,161` full-mode wiring; `_fresh_08` §3F extrapolated unconditional PASS from grep hits without the full reads its own text demanded.
- **One arithmetic fabrication:** `_fresh_08` §7 totals 18/44/65 exceed its 61 rows (§2C). `_fresh_01` totals are internally consistent.
- UE5-primary spot-checks: `TAT_enums.hpp:312-317` (ETATDifficulty) loads — refutes PAR-32's "no source" premise; generated-tree recounts (materials 1629/Counter, weather 16 nulls, basis 35/wick 210/lockdown 478/ambient 0, producer_cli 20/10) all reproduce Wave-1 leaf numbers exactly, indicating leaf recounts were real. Luminance-vs-SubUV (PAR-08), base-turret CDO `bIsOn`, PAR-07 need-existence, volume-region (parse_tables middle) remain **UNVERIFIED — NEEDS UE5 DUMP**, as Wave-1 honestly marked.

## 4. Pending leaves — RESOLVED by Addendum A (§6)

At interim compile both leaves were pending; both have since returned and are adjudicated in §6. Residual UNVERIFIED items that neither Depth-1 nor leaves could settle remain marked UNVERIFIED in §6 (PAR-16/17 counts 120/23, PAR-21 `FindUsmap` order, PAR-12 dump-equality, flame denominator, PAR-08 luminance semantics) — these need a producer re-run or UE5 dump, not another read pass.

## 5. Closure

- Sole write this session: this file. No production code, scene, or config edited; no make/CI/Godot run.
- Headline adjudications for synthesis: **01 is substantially accurate** (13/14 P1s stand; 1 overstated premise downgraded). **08 runner-semantics core is accurate** (all P0×3 + all P1 substance confirmed live) but its totals are inflated (65 claimed → 60 corrected rows) and its one self-completed probe row is refuted.
- **PENDING-LEAF markers are now zero** — both Depth-2 leaves returned and were adjudicated (§6). Wave-2 01+08 is closed subject only to the UNVERIFIED items listed in §6, which require producer re-runs/UE5 dumps rather than further read verification.

---

## 6. Addendum A — Depth-2 leaf adjudication (both leaves returned)

Leaves independently re-verified with fresh greps/recounts/full reads. **Agreement is near-total; two Depth-1 grades are overruled or amended below.** Leaf verdicts were spot-checked by Depth-1 where they conflicted (PAR-33 denominator re-derived from `Makefile:127-136` this turn).

### 6A. Domain 01 leaf (`ses_da1fa2a20ffe3pexT45ZBiXcj1`) — P1s

- **13/14 P1s CONFIRMED**, matching §1A exactly (incl. audio-leg-FIXED `Program.cs:90` before Oodle `:101`; PAR-29 staleness correctly local-only). Strengthening note accepted: generated `clues.json` census is possible (`fallback_root_component=0`, `tatlevel=210`) — PAR-39 path live, count 0 today; Wave-1 "inconclusive" understated its own evidence. No severity change.
- **01-P1-5**: leaf agrees **PARTIAL** (ratchet legs table-only true; full mode wired `Makefile:215` via `:161`) — §1A REFUTED-as-stated/downgrade-to-P2 stands.
- Cite nuance accepted: P1-3 header `:2781-2783` is the `jname` door-leaf analog; evidence text matches `:2932-2939` branch. Minor defects in Wave-1 citations (substance unaffected): `family_count` check `manifest_audit.py:1077` not 1078; `()`-bindings enumeration omits `gate_ratchet` itself (`check_gate_ratchet.py:1027`, total 8 — Depth-1 also recounted 8 in §2A/08-P1-13); `sprite_tokens.gd` second "never prefers" at `:28` outside cited 4–10.

### 6B. PAR-33 — Depth-1 grade OVERRULED by leaf (Depth-1 now agrees with leaf)

§1B graded PAR-33 burst-count `20/33, bypass=10` CONFIRMED from the `parse_*.py` denominator. Leaf recount + Depth-1 re-derivation from `Makefile:127-136` NORMALIZERS (33 entries incl. `extract_audio`, `convert_wwise`, `convert_videos` — the latter three do **not** import `producer_cli`): `parse_*.py` disk = 30 files, 20 import / 10 bypass; **NORMALIZERS basis = 20/33 import, bypass = 13**. Wave-1's "prior 13 stale → 10" correction is therefore **REFUTED (denominator conflation)**; the underlying defect (bespoke CLI migration debt) stands, count is 13 on the registry that matters. PAR-33 remains STILL LIVE; only Wave-1's corrected number is wrong. §1B line retained for trail; this paragraph supersedes it.

### 6C. Domain 08 leaf (`ses_da1fa2a21ffeNxyIHf47GCQBJr`) — P0/P1/P2

- **All 3 P0s CONFIRMED** at stated severity (citations exact). **16/17 P1 rows confirmed; infra-drift row PARTIAL on attribution only** (see below).
- **Amendment to §2A 08-P1-3/D-families:** drift itself CONFIRMED (2 infra + 5 producer stamps, exact SHAs), but Wave-1's "both changed in `42e87f59`" is **REFUTED for `Program.cs`** (`git show 42e87f59` touched Makefile + 5 parsers; Program.cs last touched `983c06c6`). Fix unchanged (refresh stamps); cause narrative corrected.
- All sampled P2s CONFIRMED incl. new leaf reproductions: parallel task total **113** (py 55/godot 54/smoke 1/tail 3/gpu 0; timeouts 180×104/300×5/240×1/900×3) exact; gate_manifest live `227/190/37/0 PASS`; sh_files git=62 vs log=63; prior-17 FIXED confirmed for HEAD half (0 regex-metachar markers in fixed-string `gate_marker`; historical "17" set not reproduced by `[0-9]`-in-fixed detection — leaf flags as PARTIAL on the historical label only).
- Leaf doc-internal flags all accepted: §7 totals wrong (61 rows vs claimed 65 — same as §2C); wave2 fix arithmetic "≥1740s" should be **1800s** (inner sum); §5B "SKIP prints 5" → grep = 4 sites. None affect findings.
- §3F vacuous-probe row: **REFUTED by both Depth-1 full reads and leaf full reads independently** — the strongest cross-validated refutation in this report.

### 6D. Final corrected counts (post-leaf)

| Domain | Wave-1 claimed | Actual rows (machine) | After adjudication |
|---|---|---|---|
| 01 | P0×0 P1×14 P2×62 = 76 | 0/14/62 = 76 ✓ | **P0×0, P1×13, P2×63, total 76** (content-overrides P1→P2) |
| 08 | P0×3 P1×18 P2×44 = 65 | 3/17/41 = 61 (totals fabricated) | **P0×3, P1×17, P2×40, total 60** (§3F refuted) |

- **Residual UNVERIFIED (neither tier could settle by reading):** PAR-16/17 systems/opacity-renderer counts (120/23 — no standalone systems file reproduced); PAR-21 `FindUsmap` fs-order claim; PAR-12 dump-equality beyond generated values; flame-record denominator (590 share); PAR-08 luminance-vs-SubUV; base-turret CDO `bIsOn` default; parse_tables volumes/middle region. All require producer re-execution + UE5 dump comparison, explicitly not run under this brief.
- **Fabricated-wrong items (final list):** (1) `_fresh_01` P1-5 exclusivity premise; (2) `_fresh_01` PAR-33 "13→10" correction; (3) `_fresh_08` §7 totals 18/44/65; (4) `_fresh_08` §3F probe premise; (5) `_fresh_08` infra-attribution sentence (2 files, 1 wrong). No fabricated `file:line` citations of substance anywhere; no absolute home paths in either Wave-1 file (leaf confirms; 3× `/tmp/tat2_re_tools/…` ground-truth mentions in `_fresh_01` are machine-local paths but not home-path leaks — flag for hygiene ticket, not a fabrication).
