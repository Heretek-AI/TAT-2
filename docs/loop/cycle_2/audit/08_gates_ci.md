# 08_gates_ci — Cycle 2 Phase A audit (READ-ONLY)

- Repo: heretek-ai/tat-2 branch `rewrite`, HEAD `6ff4bff587ba61519e4582e865776170fb5f2328` (2026-12-10 14:01:21 -0500, `docs(loop): explicit Depth-0 coordinator…`)
- Domain: `build/qa/` runners, `tools/gate_ratchet.json`, `tools/audit_baseline.json`, `.github/workflows/`
- Method: Depth-1 lead + 5 Depth-2 leaves (parallel, disjoint files, read-only, NO Godot/gate launches). Gates run6 pid 364736 (started 13:49:16) in flight throughout — logs READ only.
- **P1#3 remote-lag REFUTED**: `git ls-remote origin rewrite` → `6ff4bff587ba61519e4582e865776170fb5f2328 refs/heads/rewrite` == local HEAD. No remote lag.
- Not verified: upstream currency of fleet/Sonar SHAs (no fetch), run6 final verdict (still in flight at snapshot).

| ID | P | tag | file:line | claim | evidence (verbatim) | action |
|---|---|---|---|---|---|---|
| 08-01 | P1 | BAD_TEST_OR_GATE | `tools/gate_ratchet.json:321` | `measured_on` ≠ HEAD; floors restamped from mixed-age logs cannot prove HEAD | `"measured_on": "21fba3a0bd99314ca6fb8a8301bb700f1bc79957",` vs HEAD `6ff4bff5…` (4 commits behind: `a5d87f6`+3 docs commits). Snapshot 14:04:02: `total_log=121 post=2 pre=119` vs HEAD time 14:01:21; postdate only `run_tests.log`+`runtime_smoke.log`; 114/121 STARTED ≥13:49:16 (run6), 7 stale pre-run6: `audit.log e2e.log e2e_a2.log e2e_errscan.log gate_ratchet.log gate_ratchet_poststamp.log producer_tests.log`. Only 1 STARTED post-HEAD: `run_tests.log:3 STARTED: 2026-12-10T14:01:34-05:00` | Phase C: restamp only from single-run HEAD logs; add wave note append (see 08-08). Do not cite run6 tail as HEAD evidence until errscan/ratchet shards rerun. |
| 08-02 | P2 | BAD_TEST_OR_GATE | `build/qa/e2e_errscan.sh:111`; `tools/gate_ratchet.json:102`; `build/qa/e2e_errscan_allowlist.txt:54-58` | P2#4 ceiling 8→16 (`41433ed1`): comment miscounts; ratchet note not updated (violates own rule `e2e_errscan.sh:79-80`) | `declare -A CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=16)`; `"run_tests_ceiling": 16,`; allowlist: `# maxima summing +6 (ceiling 8->14)` but added maxima sum +8 (1+1+1+1+2+1+1, lines 59-65 incl. `Pages in use…:64`, DummyShader `:65` omitted from enumeration). Stale headers: script `:9-11,:96` still `run_tests 8`, allowlist `:8 (33/2/10)`, script `:64` tamper `(e2e 31…)` | Fix comment/headers to +8/8→16; append ratchet note entry. Tamper suite add teardown-line case (`test_e2e_errscan_min_tamper.sh:60-65` only 5 save_system errors). |
| 08-03 | P2 | BAD_TEST_OR_GATE | `build/qa/e2e_errscan.sh:121` | P2#4 completion-regex loosened orphaned: any `fails=0` pair passes truncation check | `[e2e]='SUMMARY: fails=0 passed=[0-9]+ total=[0-9]+'` (was `passed=(310\|311) total=311` pre-`41433ed1`); comment `:118-119` cites `308/308` but live floor `gate_ratchet.json:86-90` is `311/311`. `a18907f3` restored floor but left regex. Passes `passed<total`/`passed=0` at errscan layer (ratchet floor mitigates downstream) | **Root-cause-fixable now**: revert `:121` to `passed=(310\|311) total=311` (310 arm already marker-gated `:389-393`); fix comment. Cheap Phase-C fix. |
| 08-04 | P2 | TECH_DEBT | `build/qa/e2e_errscan_allowlist.txt:59-65` | P2#4 teardown/RID allowlist: symptom pin at measured maxima, unattributed (which suite leaks what unknown); masks regressions within per-class maxima | Lines 59-65 verbatim in leaf report (resources-in-use×1, JoltShape×1, DummyMaterial×1, RendererSceneCull×1, DummyMesh×2, Pages-in-use×1, DummyShader×1); per-type exact regexes, maxima sum to 16 (enforced `e2e_errscan.sh:349-354`). Precedent: resources class pinned e2e/e2e_a2 (`:48,:50`) under `e2e_errscan.sh:48-54`. On-disk 2026-12-09 `final/run_tests.log` has 0 such lines — nondeterministic, “clean 243-suite” measurement **not verified** live | Phase B/RE: attribute leak per suite (which autoload/suite) then free at root or keep pin with expiry note. Not Phase-A fixable blind. |
| 08-05 | P2 | BAD_TEST_OR_GATE | `tools/gate_ratchet.json:279-283`; commit `a5d87f6` | P2#5 `string_audit.routed` floor lowered 373→347 with no justification recorded; contradicts ratchet note “must never lower a floor” (`:322`) | Diff: `-"routed": 373` `+"routed": 347`, `authored 271→273`, `invented 104→76`; ratchet `note` unchanged. Commit msg sole rationale: `Floors restamped at measured values: … string_audit routed 347/authored 273/invented 76`. `docs/` search: `373->347` 0 hits; sprint-wave3 `:128-134` justifies prior 397→373 only, numbers now contradict restamped table `:123`. `docs/loop/CYCLE_1_STATE.md:12` lists commit, no reason | Phase C: record owner-decision + cause of −26 routed rows (deleted call sites? counter change?) in ratchet note + wave report, or restore 373. Lowering without RE proof = BAD_TEST_OR_GATE. |
| 08-06 | P2 | BAD_TEST_OR_GATE | `.github/workflows/code-quality.yml:25`; `dead-code-and-deps.yml:34` | Advisory non-blocking gates: findings never fail CI | `blocking: false` ×2 (verified grep). `dead-code-and-deps.yml:8` self-documents ratchet-not-yet-armed (`DEAD_CODE_BLOCKING` var) | Owner decision: arm blocking when baseline clean, or accept as advisory with explicit waiver. Until armed: BAD_TEST_OR_GATE-class per “missing gating = FAILURE”. |
| 08-07 | P2 | BAD_TEST_OR_GATE | `.github/workflows/sonar.yml:59-69,73`; `sonar.yml:97`; `tools/check_gate_ratchet.py:1702` | Sonar silently skipped w/o token (SKIP-as-pass); hosted ratchet logless proves schema only | `present=false` when `SONAR_TOKEN` empty, scan gated `if: steps.token.outputs.present == 'true'`; `:97` bare `check_gate_ratchet.py` (no `--require-logs`) prints `SKIP: local gate logs absent…`. By design (no private extract hosted) but misconfigured secret = green w/ zero coverage | Fail-closed fork/non-fork distinction: require token on same-repo PRs; keep logless hosted check labelled schema-only. |
| 08-08 | P2 | TECH_DEBT | `tools/gate_ratchet.json:6`; `build/qa/run_gates_parallel.sh:67,221`; `Makefile:231` | `evidence.dir=final/` vs parallel `final-parallel/` trap: non-parallel `--require-logs` callers validate stale/missing dir after parallel-only run | `"dir": "docs/reports/logs/final",`; parallel runner binds via `TAT2_GATE_RATCHET_EVIDENCE_DIR=$OUT` env (`check_gate_ratchet.py:179-185`); `Makefile:231`+serial `run_final_gates.sh:1164` read `final/` only | Phase C: make `make gate-ratchet` accept/print evidence dir, or unify dir. Document trap in AGENTS gate section. |
| 08-09 | P3 | TECH_DEBT | `build/qa/run_final_gates.sh:5-6`; `build/qa/run_gates_parallel.sh:4,19` | Runner header drift: stale HEAD/count claims | Serial header cites merged HEAD `5135f53` (≠`6ff4bff5`), history stops 2026-11-28 59 gates vs live 72/73; parallel `:4` “72/73” vs `:19` “73-gate serial set” | Refresh headers at next runner touch. Cosmetic, gate bodies unaffected. |
| 08-10 | P2 | BAD_TEST_OR_GATE | `docs/audit_post_rewrite/CR457_MINOR_TRIAGE.md:6,27-32,58-60` | Triage doc is skeleton: counts prior/unverified, Live=TBD, 0 rows enumerated for FIX-NOW or DESIGN-CALL | `FIX-NOW 74 / ALREADY-FIXED 35 / INVALID 3 / DESIGN-CALL 15 / DUPLICATE-OF 39` (`:6`); summary Live all `TBD` (`:27-32`); per-item table 8×`FIXED` only (`:48-56`), 0×FIX-NOW enumerated; DESIGN-CALL section `:58-60` placeholder naming 3 topics, **no rows, no owners** (`grep owner` = 0 hits; only lead `:3 Lead: Depth-1 CR-M2.`) | Phase C owner must enumerate 74/15 or retract counts. Arithmetic 74−8=66 is inference, NOT stated in file. |

### Positive verifications (no finding)
- **Workflows pinning/permissions exemplary**: all real `uses:` 40-hex SHA-pinned (fleet callers `@8cce3bf9… # main`, sonar `checkout@11d5960…`, `sonarqube-scan-action@70bad23…`, `setup-python@a26af69…`); no `@main/@vN/ubuntu-latest`; least-privilege (`contents:read` default, OCR `pull-requests:write` only writer, dead-code `security-events:write` for SARIF); `runs-on: ubuntu-24.04`, `persist-credentials:false`. Currency of SHAs **not verified** (no fetch).
- **Errscan minima tamper-proof**: `errscan_minima.json:2-4 = 24/0/5`, script floors `:186-188`, `max(loaded,floor)` `:240-242`; tamper suite `:22-35` rejects min→0. Gutted log still fails.
- **Parallel runner verdict preserved**: first failure doesn’t abort siblings but summary exits nonzero (`run_gates_parallel.sh:60-62`); `SKIP` markers required evidence (`run_final_gates.sh:592`).
- **`audit_baseline.json`**: last refresh 2026-12-10T16:13:27Z (Cycle1 Wave1/2 producers) — fresh vs HEAD-day; no drift finding in this lane (producer/output hashes are 01_parsers domain).

## CR457 thread ledger (PR #457, live GraphQL `reviewThreads(first:100)`, single page)

```
totalCount=54 fetched=54 hasNextPage=False
resolved=32 outdated=23 unresolved_not_outdated=16 unresolved_total=22 resolved_and_outdated=17
```

| Category | Count |
|---|---:|
| Total | 54 |
| Resolved | 32 (15 not-outdated + 17 outdated) |
| Outdated | 23 (17 resolved + 6 unresolved) |
| **Unresolved, not outdated (block merge)** | **16** |
| Unresolved total | 22 |

### Unresolved-not-outdated anchors — resolve-or-rebut in Phase C (all author `coderabbitai`)

| # | anchor | thread ID |
|---|---|---|
| 1 | `docs/re_validation/_wave2_exhaustive_01_04.md:256` | `PRRT_kwDOVvr3_87CDQ5M` |
| 2 | `game/tests/e2e/e2e_tier1_features.gd:2358` | `PRRT_kwDOVvr3_87CDQ6P` |
| 3 | `game/tests/e2e/e2e_tier2_boundaries.gd:1245` | `PRRT_kwDOVvr3_87CDQ6V` |
| 4 | `game/tests/test_interact_devices_wave4.gd:17` | `PRRT_kwDOVvr3_87CDQ6f` |
| 5 | `docs/re_validation/_unmapped_disposition.md:39` (start 36) | `PRRT_kwDOVvr3_87CIBvi` |
| 6 | `game/tests/probe_p5_ui.gd:470` | `PRRT_kwDOVvr3_87CIBv-` |
| 7 | `game/tests/test_batch2_b1_vault_goo_keys.gd:1125` | `PRRT_kwDOVvr3_87CIBwA` |
| 8 | `game/tests/test_w7h_surface_hearing.gd:599` (start 592) | `PRRT_kwDOVvr3_87CIBwC` |
| 9 | `tools/tat-extract/Program.cs:90` | `PRRT_kwDOVvr3_87CIBwD` |
| 10 | `build/qa/run_gates_parallel.sh:257` | `PRRT_kwDOVvr3_87CXcqb` |
| 11 | `game/src/ai/guard_ai.gd:2426` (start 2425) | `PRRT_kwDOVvr3_87CXcqh` |
| 12 | `game/src/interact/loot_inventory.gd:262` (start 259) | `PRRT_kwDOVvr3_87CXcqv` |
| 13 | `game/src/player/pickpocket_fairy.gd:143` | `PRRT_kwDOVvr3_87CXcq5` |
| 14 | `game/src/player/thief_character.gd:1696` | `PRRT_kwDOVvr3_87CXcrA` |
| 15 | `tools/ue4ss/mod/TATRETracing/Scripts/main.lua:14` | `PRRT_kwDOVvr3_87CXcrK` |
| 16 | `tools/ue4ss/mod/TATRETracing/Scripts/main.lua:25` | `PRRT_kwDOVvr3_87CXcrT` |

In-domain anchor for this lead: #10 `run_gates_parallel.sh:257`. Others route to owning leads in Phase C. Remote head == local HEAD (see header) — P1#3 remote-lag REFUTED.

### Minor triage sweep (`CR457_MINOR_TRIAGE.md`, 64 lines)
- FIX-NOW: file states prior **74** (`:6,:27`, Live=`TBD`); **0 enumerated** in per-item table; 8 rows marked `FIXED` (`:48-56`) unmapped to the 74 pool.
- DESIGN-CALL: **15 claimed, 0 enumerated, 0 owners** (`:30,:58-60` placeholder; 3 prose topics only: alarm-eye tilted tracking, slip civilian knockdown interface, test-strengthening philosophy). Sole owner named: `Lead: Depth-1 CR-M2` (`:3`).

Leaves: ses_d9ea8c49affeevUYf35e3Xh6Nl (P1 timestamps), ses_d9ea8c499ffe8qgYJOfUsQ2WTb (P2#4 errscan), ses_d9ea8c498ffeumYLevJ8LUXFaI (P2#5 a5d87f6), ses_d9ea8c496ffebwVT30NLiMDkcl (CR457+triage), ses_d9ea8c495ffeJ2W65jKtTuoPtS (workflows/runners). Lead spot-verified: `e2e_errscan.sh:111,121`, `gate_ratchet.json:102,282,321`, allowlist `:54-65`, `blocking:false` ×2, triage `:6,27,30`.
