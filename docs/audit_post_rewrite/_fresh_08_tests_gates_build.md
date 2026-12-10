# TAT-2 Domain 08 — Fresh Zero-Trust Audit: Tests, Gates, Build

- **Role:** Depth-1 Domain Lead 08 (tests_gates_build), fresh zero-trust audit
- **HEAD:** `1c8dc3ca`
- **Constraints:** STRICT read-only (no edits besides this file; no make/CI gates/Godot run)
- **Ground truth:** live files at HEAD + `git diff db3ee7f2..HEAD`
- **Status:** FINAL compile. All six leaves (A–F) returned and incorporated. Leaf C's return superseded the lead's earlier self-completed §3C; Leaf F's return supersedes the lead's self-completed §2/§3F (same families, Leaf F adds 92-probe census + 24-claim verdict table).
- **Finding format:** `path:start-end | TAG | P0/P1/P2 | Evidence | Fix`

---

## 1. Coverage

| Leaf | Scope | Status |
|---|---|---|
| A (`ses_da201db1affegGH394Sf9ynLOj`) | `game/tests/run_tests.gd` registration/markers, suite counts (181-suite / suite-96 claims) | **RETURNED — §3A + §4A** |
| B (`ses_da201db2fffeel2RGE8QjctNLd`) | `build/qa/run_final_gates.sh` — `EXPECTED_GATES`, `gate_marker`/`gate_marker_re` semantics, flock, vacuous passes | **RETURNED — §3B + §4B** |
| C (`ses_da201db32ffepaU5kNrGQYeXz0`) | `build/qa/run_gates_parallel.sh` (new) — timeouts, sharding, verdict aggregation, serial tail | **RETURNED (late, post-finalize) — §3C/§4C folded in full; supersedes lead self-check** |
| D (session returned as Leaf D) | `Makefile`, `tools/gate_ratchet.json`, `tools/audit_baseline.json`, `build/qa/retired_tests.txt`, `sh_files` floor | **RETURNED — §3D + §4D** |
| E (`ses_da201dafbffev2t5nkEMGgN1Dt`) | `.github/workflows/*.yml` (all 5, full read) | **RETURNED — §3E + §4E** |
| F (`ses_da201db18ffexgNOgoW9oOnDKA`) | Prior-claims re-verification + vacuous-probe sampling | **RETURNED (late) — §2 verdict table + §3F + §4F folded in full; supersedes lead self-check** |

---

## 2. Prior-claims verdict table (Leaf F, 24 claims: FIXED-SINCE 11, PARTIAL 4, CONFIRMED 4, STILL-BROKEN 2, WRONG 1, NOT VERIFIED 2)

| Claim (source) | Verdict | Live evidence (HEAD `1c8dc3ca`) |
|---|---|---|
| Suite-96/#455 fail-open (D-P0, A-P1) | **FIXED-SINCE** | `run_tests.gd:10991` appends fail-closed problem; `t08_material_checks.gd:81` stale-data problem |
| 9 bare `OS.execute` unbounded (D-P0, A-P1) | **FIXED-SINCE** | `:10,17-20` CHILD_SUITE_TIMEOUT_S=180 `_exec_bounded`; 3 OS.execute hits total (:4 comment, :20, :12187 timeout-bounded) |
| Nested unbounded (4 suites) | **FIXED-SINCE** | `_exec_bounded` copies: test_review_baker.gd:19, test_review_core_bake.gd:21, test_shaders_wave2.gd:58, test_tests_integrity_wave4.gd:51 |
| Broken `lockable_door.gd` preloads (D-P0) | **FIXED-SINCE** | No preload of deleted file; comment/string refs only |
| Staged regex markers via `grep -Fq` (D-P0) | **FIXED-SINCE** | `gate_marker_re` uses `grep -Eq` (run_final_gates.sh:305); 73 decls, 38 literals all literal-shaped (Leaf B) |
| 73-vs-72 `EXPECTED_GATES` self-break (B-P1 staged) | **FIXED-SINCE** | `EXPECTED_GATES=73` (:198) = 73 decls = checker 73 (`check_gate_ratchet.py:952`) |
| `probe_render_t07` missing ratchet floor (D-P1) | **PARTIAL** | Gate present (serial :428, parallel :171); no distinct t07 floor entry in ratchet gates list |
| `sh_files=62` unsatisfiable (C-P1) | **FIXED-SINCE** | Live `git ls-files '*.sh'` = 62 = floor (`gate_ratchet.json:124`) |
| `retired=38` floor > 37 live (C-P2) | **FIXED-SINCE** | 37 entries; floor lowered 38→37 in 18d721b8..HEAD; all files exist |
| CI ratchet without `--require-logs` (C/B/E-P1) | **PARTIAL** | Both entry points now `--require-logs` (Makefile:231, sonar.yml:97) — but that makes CI fail-closed on missing gitignored logs (Leaf E P0); Godot gates still absent from CI (sonar.yml:98-119 echoes only) |
| Devices baseline drop unattested, `sum≠total` (C-P1) | **PARTIAL** | Values hold (2095/2376/14); `_check_devices` now pins Σloaded==2095 ∧ Σwhole==2376 separately (manifest_audit.py:1081-1090), invariant restored in split form |
| Exact-count markers `checks=15/6` (A-P2) | **FIXED-SINCE** | No `checks=\d+ fails=0` literals in run_tests.gd; runner uses `checks=[0-9]+` regexes |
| Id-banded strictness (A-P2) | **FIXED-SINCE (shape changed)** | Explicit `w2_non_strict_ids` allowlist (run_tests.gd:12201), strict by default; bands gone (residual gaps = Leaf A P2×2) |
| Suite 135 stub (A-P1) | **FIXED-SINCE** | probe_w1c_void.gd:71-90 real `_check` asserts + conditional quit |
| `probe_door_leaves` vacuous (A-P2) | **FIXED-SINCE** | probe_door_leaves.gd:48-59 FAIL + quit(1) on empty/orphan |
| `probe_lock_inventory` SKIP-pass (A-P2) | **FIXED-SINCE** | `quit(0 if ok else 1)` (:302); serial marker now `"state=APPLIED"` (weaker than fails=0 — Leaf B P2 note) |
| `probe_p1_safe` `_skip` pass (A-P2) | **STILL-BROKEN** | §3F row: skips never affect exit |
| `probe_auto_exposure` PENDING-pass (A-P2) | **FIXED-SINCE** | :81,137,439 missing-data FAILS; conditional quit (:518) |
| `probe_statetree_shadow` print-only (A-P2) | **PARTIAL** | Header documents gate+hard failures (:2-8); trace tables print-only by design (:141-149) |
| FINAL_FIX: parallel runner exists, godot jobs=1, timeouts | CONFIRMED-STILL-TRUE (existence only) | Header :10-48 + execution :344; verdict-equivalence STILL-BROKEN per Leaf C P0×2/P1×7 (§3C) |
| FINAL_FIX: `gates=111→113` counts | NOT VERIFIED (static) | Dynamic py glob; 113 plausible, not statically provable (Leaf C static count: 113) |
| FINAL_FIX: no floor raised/lowered | WRONG (vs 18d721b8) | gate_ratchet diff: tracked 205→227, reachable 167→190, retired 38→37 (upward re-baseline) |
| FINAL_FIX: `sh_files=62` satisfied | CONFIRMED-STILL-TRUE | 62 tracked `*.sh` live |
| FINAL_FIX: `measured_on`/ratchet PASS claims | STILL-BROKEN (provenance) | `measured_on` non-ancestor of HEAD (Leaf D P2); PASS runtime-observed then, not re-run (read-only) |
| 310/311 marker exception (C/B) | CONFIRMED-STILL-TRUE | `skip_marker_verdict` (check_gate_ratchet.py:805-813, :1164-1169); serial mirrors (run_final_gates.sh:588,592); parallel lane does NOT (Leaf C P1) |
| Suite-181 integrity (brief) | CONFIRMED-STILL-TRUE (as ID) | Row `"181"` (run_tests.gd:11864) → test_tests_integrity_wave4.gd bounded scanner; "(181 checks)" is producer count (Leaf A P2) |
| `EXPECTED_GATES` matches executed gates | CONFIRMED-STILL-TRUE | 73 = executed 73 = checker 73 (Leaves B/D/F concur) |
| 17 `gate_marker` regex-mismatch sites | FIXED-SINCE | 0 regex in fixed-string; 21 converted; 7→29 / 59→38 (Leaf B) |

---

## 3. Findings

### 3E. Leaf E — `.github/workflows/*.yml` (P0×1, P1×2, P2×8 = 11)

`.github/workflows/sonar.yml:79-97 | BAD_TEST_OR_GATE | P0 | python3 tools/check_gate_ratchet.py --require-logs (L97, sole .github change db3ee7f2..HEAD, commit 42e87f59) forces log verification against evidence.dir=docs/reports/logs/final (tools/gate_ratchet.json); that dir is gitignored (.gitignore:47 docs/reports/logs/final/, :64 docs/reports/logs/*; git ls-files docs/reports/logs/final = empty), so a fresh CI checkout has zero of the 67 evidence logs and the checker fails every gate (verify_logs = require_logs or … or has_logs, tools/check_gate_ratchet.py) — the pre-diff bare invocation was the designed logless-CI mode | Revert CI step to python3 tools/check_gate_ratchet.py (keep --require-logs only in local Makefile:228-231); or generate/upload the final logs as a CI artifact before the check`

`.github/workflows/sonar.yml:93-119 | BAD_TEST_OR_GATE | P1 | Job named GDScript ratchet (non-Sonar) (L80) runs only python3 -m py_compile tools/*.py, python3 tools/check_content_overrides.py --table-only, python3 tools/check_gate_ratchet.py --require-logs (L95-97) then echo-prints floors from JSON (L109-117); zero workflows invoke Godot/make check-fast/gates-parallel/run_final_gates.sh/make test (grep: only echo strings L103-107,119) — GDScript-only regressions cannot fail CI | Rename job to state python-only scope in-repo, or add a Godot job with provisioned assets; do not present JSON floor echo (L114-116) as a GDScript gate`

`.github/workflows/ocr.yml:28-42 | INJECTION_GATE_MISSING_IN_CALLER | P1 | issue_comment: types [created] (L31-32) with comment claiming gating by "(job if below, re-checked in ocr-review.yml @ ce19ee8de37ab2a4dbb8324223c701710b76274a)" (L31), but the caller job L39-42 review: has NO if: and pins a different SHA uses: Heretek-AI/.github/.github/workflows/ocr-review.yml@8cce3bf9b4a776e1473817d7077c82ec805face8 # main (L40) — every issue comment (bots/non-members included) is dispatched to the external reusable workflow; the concurrency expression (L3-26) only groups, it does not skip | Add the author-association + /open-code-review prefix if: on the caller job in this repo; correct or remove the stale ce19ee8d… reference at L31`

`.github/workflows/code-quality.yml:21-25 | BAD_TEST_OR_GATE | P2 | blocking: false (L25) — findings can never fail the check; vacuous if branch protection requires "Code Quality" | Set blocking: true once baseline is clean, or document the check as non-required advisory in branch protection`

`.github/workflows/dead-code-and-deps.yml:28-34 | BAD_TEST_OR_GATE | P2 | blocking: false (L34) with L8-10 admitting "this caller stays advisory (blocking: false)" despite header "Blocking ratchet" (L8) | Flip via DEAD_CODE_BLOCKING repo variable (L9-10) / blocking: true when baseline clean`

`.github/workflows/sonar.yml:59-77 | BAD_TEST_OR_GATE | P2 | if: steps.token.outputs.present == 'true' (L73) on the scan step; L36 "Without the secret (e.g. fork PRs) the scan step is skipped, not failed" — fork PRs go green with no SonarCloud scan at all | Fail or explicitly neutral-check token-absent non-fork runs; keep skip only for true forks and label the check accordingly`

`.github/workflows/sonar.yml:38-53 | MISSING_CONCURRENCY | P2 | on: push [main] + pull_request (L38-43) and jobs at L49/L79 have no concurrency: block (grep: concurrency present only in code-quality/dead-code/ocr) — push+PR double-runs burn Sonar quota on every PR | Add concurrency: group: sonar-${{ github.event.pull_request.number || github.ref }} + cancel-in-progress: true (note: push-to-main cancel semantics — prefer cancel-in-progress: ${{ github.event_name == 'pull_request' }})`

`.github/workflows/hygiene.yml:3-17 | MISSING_CONCURRENCY | P2 | Triggers push[main]/pull_request/workflow_dispatch (L3-10), job at L16-17 with no concurrency: block anywhere in file | Add concurrency group keyed on PR number/ref with cancel-in-progress, matching sibling callers`

`.github/workflows/sonar.yml:49-53 | MISSING_TIMEOUT_MINUTES | P2 | runs-on: ubuntu-24.04 (L52, L82) with zero timeout-minutes in any workflow (grep .github/workflows/ = 0 hits) — direct-step jobs default to GitHub's 360 min | Set timeout-minutes: 20 (sonarcloud) / 10 (gdscript-ratchet); add timeouts in called workflows for the 4 reusable callers`

`.github/workflows/hygiene.yml:18-27 | EXCLUDED_SCAN_PATHS | P2 | exclude: | lists .omo, docs/reports/logs, build/qa/w9, build/qa/w10, build/qa/review_20261124 (L22-27; all dirs verified present) — tracked content under these trees is invisible to the hygiene/leak scan | Narrow excludes to named evidence files, or record per-path justification; re-audit w9/w10 bundles for machine-local paths`

`.github/workflows/sonar.yml:3-6 | BAD_TEST_OR_GATE | P2 | Header claims the ratchet "pins the GDScript gate numbers" (L4-6) and L118 claims CI validates "runner bindings, and the wave report", but no workflow references run_gates_parallel.sh, gates-parallel, or retired_tests.txt (grep = 0), and the binding self-check parses only the serial runner (RUNNER_PATH = ROOT / "build/qa" / "run_final_gates.sh", tools/check_gate_ratchet.py:953) — the Wave-3 parallel runner (build/qa/run_gates_parallel.sh, Makefile:322-323) and build/qa/gate_manifest.py retired/orphan check have no CI binding | Add python3 build/qa/gate_manifest.py step (tracked files only, no Godot/assets needed) and bind run_gates_parallel.sh task table into check_gate_ratchet.py runner-bindings self-check`

### 3D. Leaf D — Makefile / ratchet / baseline / retired (P1×5, P2×6 = 11)

`tools/audit_baseline.json:44-102 | STALE_BASELINE BAD_TEST_OR_GATE | P1 | Infrastructure stamps drift vs live SHA-256: root:Makefile stamped=9e4888dc… live=f49d6bfcfe6a, root:tools/tat-extract/Program.cs stamped=df254bd2… live=3171a8bd07a4; other 12/14 infra stamps match. Both files changed in 42e87f59 after baseline written_utc=2026-12-09T21:37:49Z, so make audit/make check-fast fail closed at HEAD 1c8dc3ca until refreshed. | Run make normalize then make audit-refresh-stamps REASON=… APPROVED_BY=… at HEAD and commit refreshed tools/audit_baseline.json stamps for Makefile/Program.cs.`

`tools/audit_baseline.json:298-598 | STALE_BASELINE BAD_TEST_OR_GATE | P1 | 5/34 producer SHA stamps drift (stamped→live): parse_devices.py 1dfea34f→fd6bf3f9, parse_gameplay.py d4ec5e57→5558c556, parse_interactables.py 0863387b→1b5e9c4d, parse_materials.py 93757693→03ee18d2, parse_tables.py 218feadb→f696a98a; all changed in 42e87f59, baseline last refresh 983c06c6. | Regenerate via producers + audit-refresh-stamps with reason/approver; do not hand-edit stamps.`

`Makefile:196-197 | BAD_TEST_OR_GATE WEAK_FLOOR | P1 | string-audit target: --min-routed 306 --min-authored 195 --max-invented 112, but tools/gate_ratchet.json:279-283 pins routed=373 authored=271 invented=104(max) and live string_audit.log reads routed=380 authored=289 invented=93. make audit/check-fast therefore pass regressions that the ratchet would reject. | Raise Makefile string-audit args to ratchet floors (373/271/104) or derive them from gate_ratchet.json in one place.`

`build/qa/run_gates_parallel.sh:24-27,202-207 | BAD_TEST_OR_GATE MISSING_GATE | P1 | Header claims tail runs e2e_errscan after run_tests and gate_ratchet --require-logs after run_tests/e2e, but actual tail is only run_tests/e2e/e2e_a2 (:205-207). Static name diff vs serial 73: parallel tasks lack audit, e2e_errscan, gate_ratchet, p0b_route_self_test, producer_tests (as aggregate gate), test_w10a2_guard_placement; extras are probe_leak_env, test_fetch_vgmstream, test_parse_nav. Contradicts AGENTS.md gates-parallel … same verdicts. | Add missing gates to the tail/py shards (incl. e2e_errscan after run_tests, final gate_ratchet --require-logs, audit) or correct header/AGENTS claim and keep serial runner as the only full-verdict path.`

`Makefile:228-231 | BAD_TEST_OR_GATE UNPASSABLE_CLEAN | P1 | gate-ratchet now runs check_gate_ratchet.py --require-logs (added in db3ee7f2..HEAD diff); evidence dir docs/reports/logs/final is gitignored (.gitignore:64 docs/reports/logs/*, git ls-files docs/reports/logs/final | wc -l = 0). Checker tools/check_gate_ratchet.py:1468-1477 fails missing gate log directory when verify_logs and dir absent — clean checkout/CI cannot pass make gate-ratchet (AGENTS.md Definition of Done) without a prior full run_final_gates.sh. | Split logless structural ratchet (CI-safe) from --require-logs local target, or document/encode the prerequisite serial run in the target.`

`tools/gate_ratchet.json:321,323 | STALE_PROVENANCE | P2 | "measured_on": "865c2cfe96677bb949b89824ba392990e88b1f07"; git merge-base --is-ancestor 865c2cfe HEAD → exit 1 (only on remotes/origin/feat/sprint-wave-3), HEAD is 1c8dc3cat. Report docs/reports/sprint-wave3-20261208.md:113,126 still quotes that SHA with 71/72 gates, while runner/checker now pin 73. db3ee7f2..HEAD diff updated only gate_manifest floors 205/167/38→227/190/37 without advancing measured_on/report table. | Re-measure on HEAD with one coherent serial run, advance measured_on, and update report table to 73 gates/floors.`

`tools/gate_ratchet.json:82-85,267-270,279-283 | STALE_FLOOR | P2 | Floors below live reality (checker uses >=, so passes vacuously): compile.checked=361 vs live GDScript count 382 (game/**/*.gd excluding hidden = 382; compile.log: scripts checked: 382, broken: 0, Δ+21); run_tests.passes=444 vs 449 PASS lines in docs/reports/logs/final/run_tests.log (Δ+5); string_audit.routed=373/authored=271 vs log 380/289 (Δ+7/+18). | Re-raise floors from a single coherent HEAD run (never lower): compile ≥382, run_tests ≥449, string routed ≥380/authored ≥289.`

`tools/check_gate_ratchet.py:565-567,970-973,1015-1027 | BAD_TEST_OR_GATE UNBOUND_GATE | P2 | Comment claims every runner gate has a bound floor or PROBE_GATES marker, but 8 bindings are empty (): probe_safe_dressing, probe_render_t07 (new in diff), probe_turret_120_122, probe_turret_tracking, test_check_nav_census, test_analyze_counts, test_e2e_errscan_min_tamper, gate_ratchet (static). These gates are exit-code-only in the ratchet; e.g. new probe_render_t07 has no ratchet key/floor bound to its T07_SUMMARY marker. | Bind each empty gate to a LOG_GATES/PROBE_GATES key with evidence log + floor/marker, or explicitly document exit-code-only exceptions and fix the :565 claim.`

`Makefile:39,166,182,208,222,225 | PHONY_GAP | P2 | .PHONY (line 39) omits defined targets port-copy-check (:166), check-schemas (:182), runtime-smoke (:208), check-census (:222), check-parser-coverage (:225) — all are audit prerequisites or check-fast legs; a same-named file would make make skip them. No .PHONY entry lacks a definition. | Add the five targets to .PHONY.`

`Makefile:315-329 | MORATORIUM_MISMATCH | P2 | Makefile comment says legacy check-fast/gate-ratchet/run_final_gates.sh "stay canonical for the milestone; this is the fast iteration loop" and still wires check-fast (:325-329 compile+test+audit+port-copy) + gate-ratchet --require-logs (:228-231), while AGENTS.md:117-121 says legacy serial gates "remain under moratorium for Wave-3 integration" with parallel subsets as the sanctioned path until Wave 4. | Reconcile Makefile comment/targets with AGENTS moratorium (either lift moratorium in AGENTS or mark legacy targets deprecated in Makefile).`

`tools/gate_ratchet.json:2-71 | STALE_EVIDENCE | P2 | Evidence dir docs/reports/logs/final is a patchwork, not one run: e2e.log STARTED 2026-12-09T07:59:33-05:00, texture_cap.log 08:11:16 (targets: materials.json 1529 vs baseline texture_refs=1533), compile.log 17:00:26 (checked: 382), probe_p1_ward.log 19:32:39 (P1_WARD PASS checks=73 EXIT:0) vs final-summary.txt (9 lines, probe_p1_ward exit=1). Checker only verifies per-log STARTED<=FINISHED<=mtime, no cross-log run coherence. | Regenerate final/ from one uninterrupted run_final_gates.sh at measured HEAD; consider a run-id/stamp coherence check across logs.`

### 3A. Leaf A — `game/tests/run_tests.gd` registration / markers (P1×2, P2×8 = 10)

`game/tests/run_tests.gd:10928-10931 | BAD_TEST_OR_GATE | P1 | print("SKIP: 93 extracted/filelist.txt absent; shipped-asset names not re-verified") then fails += _w3_check(t02_tags_ok and t02_legacy_ok and t02_meshes_ok and t02_per_thief_ok and t02_prov_ok, ...) — else-branch never sets t02_prov_ok=false, so suite 93 PASSes via _w3_check (12618-12623) when extracted/filelist.txt is absent (the fresh-clone/CI case), contradicting comment 10906-10907 a missing dump is a loud SKIP, never a silent pass | Append a problem (or return 1) in the else-branch; missing gating data must FAIL, not SKIP-pass`

`game/tests/run_tests.gd:13015-13016,13056-13057,13144-13145 | BAD_TEST_OR_GATE | P1 | Inside _run_suite97 (12919): elif sight_skipped > 0: print("[91a] SKIP: extracted/ absent...") (no problem appended, sight_checked != 14 guard at 13017 bypassed); else: print("[91c] SKIP: detection.json absent"); else: print("[91e-bis] SKIP: extracted/ absent...") — all three extracted/generated-data halves pass silently when absent | Append problems on absent extracted/detection data, or gate the SKIP behind an explicit documented data-absent mode that still fails the suite`

`game/tests/run_tests.gd:11147,11153,11159,11165,11171,11367,11373 | BAD_TEST_OR_GATE | P2 | Non-w2 tables check only exit==0 + literal marker (11184: w9p2_text.find(str(w9p2_suite[3])) < 0, 11404 w10 same): markers LOCKS PASS checks=, LOCKPICK_CANCEL PASS checks=, LOCKPICK_HANDS PASS checks=, JAM_DAMAGE PASS checks=, ENDGAME_CONTINUITY PASS checks= (101-105), CREAM_PROOF: GREEN (119), GC_TRIGGER PASS (120) embed no fails=0; a child printing the marker then recording internal failures but exiting 0 passes | Require fails=0 (or child non-zero exit on any internal fail) for every table; drop checks=-only markers`

`game/tests/run_tests.gd:12201-12205 | BAD_TEST_OR_GATE | P2 | w2 strict test is global substring search anywhere in child output: w2_text.find("PASS") >= 0 and w2_text.find("fails=0") >= 0, gated by inline allowlist w2_non_strict_ids = [101..153, 161, 182, 183, 184, 185] (58 ids, rebuilt every iteration); 101-127 entries are dead in w2 (those suites live in w9p2/w9p3/w9p4/w10/p4 tables where no strict check runs at all), and w2 non-strict markers carry no fails=0: SAFEHOUSE_MARKER PASS 11587-11588, MANTLE_PROBE checks= (139), PROBE_ABILITIES_B1 checks= 11632 / B2 (141/142), bare FAIRY_FAIL_RADIUS_PROBE 11669 (148), SHADERS_WAVE5 PASS (182), PROBE_PLAYER_AI_W5 checks= (184) | Require PASS + fails=0 on the marker line itself for all suites; hoist allowlist to a const containing only w2 ids, or delete it and fix the seven legacy probes to print fails=0`

`game/tests/run_tests.gd:11387-11392,11533-11546 | BAD_TEST_OR_GATE | P2 | Duplicate suite id 127: w10 table row "127", ..., "res://tests/test_w1c_atmosphere.gd", "W1C_ATMOSPHERE_SUMMARY: fails=0" and standalone W1-A print("PASS: 127 W1-A zipwire crank ...") for test_w1a_zipwire_crank.gd — log grep PASS: 127 is ambiguous, ratchet ^PASS count credits both | Renumber W1-A standalone to a fresh id (e.g. next free >232) or drop the number from its PASS line`

`game/tests/run_tests.gd:11010,11101,11137 | STALE_COUNT | P2 | ID sequence jumps # 98. → # 99. (11101) → # 101-105. (11137); no suite 100 exists anywhere in the file (grep "100" / PASS: 100 empty), undocumented | Document 100 as reserved/retired at 11101, or renumber 101+ down`

`game/tests/run_tests.gd:11500-11515 | BAD_TEST_OR_GATE | P2 | W1-D singleton has no numeric id: print("PASS: W1-D menu/seed (", w1d_ms, " ms)") — breaks id-based log accounting used by every other suite | Assign the next free numeric id`

`game/tests/run_tests.gd:41-57,12225-12226 | BAD_TEST_OR_GATE | P2 | --spider-only shortcut prints the identical terminal marker as the full run (55: print("SUMMARY: fails=", only_fails) vs 12225: print("SUMMARY: fails=", fails)), distinguished only by argv; a gate grepping SUMMARY: fails=0 cannot tell a 2-suite thermal run from the full gate (exit code itself is correct: 56: quit(0 if only_fails == 0 else 1)) | Print a distinct marker e.g. SUMMARY_SPIDER_ONLY: fails=``

`docs/audit_post_rewrite/08_tests_gates_build.md:11-13 | STALE_COUNT | P2 | Claims tracked=222 reachable=186 retired=36 (at 18d721b8); live HEAD gate_manifest.py prints tracked=227 reachable=190 retired=37 orphans=0 and tools/gate_ratchet.json floors already read {'tracked': 227, 'reachable': 190, 'retired': 37, 'orphans': 0} — doc superseded, ratchet correct | Update audit_post counts to 227/190/37 or annotate as 18d721b8-era`

`docs/FINAL_FIX_SUMMARY.md:320 | CLAIM_SCOPE | P2 | test_wave4_producers PASS (181 checks) is a Python producer-test check count, not a run_tests suite count; no "181-suite" integrity check exists in run_tests.gd — suite 181 is a single child row (11863-11868: "181", ..., "res://tests/test_tests_integrity_wave4.gd", "TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0"), and total table rows = 132 with max id 232 | Keep "(181 checks)" scoped to test_wave4_producers; refer to the integrity suite only as "suite 181 (TESTS_INTEGRITY_WAVE4)"`

### 3B. Leaf B — `build/qa/run_final_gates.sh` (P1×1, P2×7 = 8)

`build/qa/run_final_gates.sh:410-431 | BAD_TEST_OR_GATE | P1 | Migrated count gates have empty ratchet bindings, so their new [0-9]+ markers accept checks=0/passed=0 with no floor anywhere: :410-413 gate_marker_re probe_safe_dressing ... "SAFE_DRESSING PASS checks=[0-9]+ fails=0", :415-418 probe_turret_120_122 ... passed=[0-9]+, :420-423 probe_turret_tracking ... passed=[0-9]+, :428-429 probe_render_t07 "T07_SUMMARY: fails=0" (no count at all); tools/check_gate_ratchet.py RUNNER_GATE_BINDINGS has "probe_safe_dressing": (), "probe_render_t07": (), "probe_turret_120_122": (), "probe_turret_tracking": () and tools/gate_ratchet.json has no such gate keys (old exact pins were checks=25, passed=21, passed=16 at db3ee7f2). All other migrated gates do have floors (e.g. probe_p1_safe 99, parity_only 60, e2e_a2 22/22). | Add ratchet keys/floors for these four gates in gate_ratchet.json + non-empty bindings, or restore exact-count markers.`

`build/qa/run_final_gates.sh:571-575 | BAD_TEST_OR_GATE | P2 | Weakest marker in the runner: :573 gate_marker probe_leak "$OUT/probe_leak.log" "PROBE start" — game/probe_leak.gd:12 prints PROBE start as its first line before any exercised work and the probe ends in unconditional quit(0) with no assertion/fail path, so this gate proves boot only, not leak-freedom (exit code is always 0 by construction). | Assert the leftover lines (players=0, leftover valid=false) in the marker or make the probe exit non-zero on a leak.`

`build/qa/run_final_gates.sh:404-407 | BAD_TEST_OR_GATE | P2 | Marker is a diagnostic printed on both paths: :405 "state=APPLIED" matches probe_lock_inventory.gd:287 diagnostic (runtime_state at :276 is "APPLIED" if applied > 0 else "EMPTY", printed regardless of the :297 PASS / :300 FAIL verdict). Mitigated today only because gate_marker first requires exit 0 (:287-289) and the probe quits 1 on fail. | Use the verdict line LOCK_INVENTORY PASS as the marker.`

`build/qa/run_final_gates.sh:448-454 | TIMEOUT_MISSING | P2 | Only 1 of 73 gates has a timeout in this file: :453 timeout 300 flock "$LOCK" tools/godot ... probe_den_ui.gd; every other direct flock "$LOCK" tools/godot --headless invocation (e.g. :323,327,331,346,...) has none, and plain blocking flock also waits unboundedly. The file itself records the hang history at :448-450 ("It used to idle forever ... so the wrapper's 600 s timeout was the only thing that ended it"). Wrapper gates (wave2/nav/smoke) rely on timeouts inside those scripts, not visible here. | Wrap each direct Godot invocation in timeout <n> (or flock -w <n>), at least for the long probes.`

`build/qa/run_final_gates.sh:425-431 | MARKER_MISMATCH | P2 | Vice-versa mismatch (harmless today): :428 gate_marker_re probe_render_t07 ... "T07_SUMMARY: fails=0" passes a pure literal (no regex metacharacters) to grep -Eq at :305. It is the only literal-in--E site; the other 28 gate_marker_re markers are genuine regexes (including single-quoted anchored '^PROBE PASS fails=0$' :474, '^MIRROR_DATA_SUMMARY: ... checks=[0-9]+ ...$' :495, '^DEN_WINDOW PASS checks=[0-9]+$' :674). | Change probe_render_t07 to gate_marker (fixed-string) for symmetry with the other 38 literal sites.`

`build/qa/run_final_gates.sh:156-159 | LOCKING | P2 | Provenance runs Godot outside the Godot lock: :158 GODOT_VERSION="$(tools/godot --version 2>&1)" executes before the $LOCK-free check at :179 if ! flock -n "$LOCK" true (the runner-level lock at :117-121 is held, but not $LOCK), so a concurrent GPU/lock holder is not excluded for this spawn and it has no timeout. | Move --version after the :179 check or wrap it as flock -n "$LOCK" tools/godot --version.`

`build/qa/run_final_gates.sh:633-642 | DOC_DRIFT | P2 | Comment contradicts code after the Wave-3 migration: :635-638 "gate_marker greps the exact literal summary, so these counts are exact markers, not floors: a suite that adds a check must update this line" but :639 gate_marker_re test_vo_director ... "VO_DIRECTOR_SUMMARY: fails=0 checks=[0-9]+" (same pattern :341-343 "measured check counts are pinned on purpose" above now-regex markers). | Rewrite both comments to state counts are ratchet floors (>=) enforced by gate_ratchet at :1166, with exactness only where a literal gate_marker remains.`

`build/qa/run_final_gates.sh:1156-1166 | DOC_DRIFT | P2 | Stale count comment: :1159 "This stays inside the one gate_ratchet gate, so the gate count remains 59" — actual count is 73 (:198 EXPECTED_GATES=73, :1168-1171 executed-count assertion). (Header history at :18-61 recounting 45/49/52/58/59 is dated narrative, not current state.) | Update :1159 to 73 or drop the number.`

### 3C. Leaf C — `build/qa/run_gates_parallel.sh` (P0×2, P1×7, P2×11 = 20; returned late, supersedes lead self-check)

`build/qa/run_gates_parallel.sh:349-358 | BAD_TEST_OR_GATE | P0 | Evidence: selected() (222-224) has no validation of --only names against TASKS, and aggregation is 349: fails=$(awk -F'\t' '$3 != 0 {c++} END {print c+0}' "$RESULTS") then 357-358: printf 'PARALLEL_GATES PASS gates=%s…' ; exit 0 whenever fails=0 — an unknown/typo/glob --only=probe_* selects 0 tasks, writes 0 RESULTS rows, and exits 0 PASS; a run_one subshell killed before its append at 275 is likewise indistinguishable from a pass. Serial contrast: run_final_gates.sh:198 EXPECTED_GATES=73 enforced at 1168-1171 exit 6. | Fix: exit 2 on any --only name not in TASKS; assert total == selected count (full run == 113) before PASS.`

`build/qa/run_gates_parallel.sh:204-207 | BAD_TEST_OR_GATE | P0 | Evidence: tail is only 205: add_task tail run_tests 900 …, 206: … e2e 900 …, 207: … e2e_a2 900 … — e2e_errscan and gate_ratchet are absent, contradicting the header at 24-27 ("run_tests must finish before e2e_errscan … and gate_ratchet --require-logs. These form the TAIL phase"). Serial: run_final_gates.sh:612-613 gate_marker e2e_errscan … bash build/qa/e2e_errscan.sh --logdir "$OUT" and 1160-1166 qa_gate_ratchet ending 1164: python3 "$ROOT/tools/check_gate_ratchet.py" --require-logs. The checker binds only the serial set (tools/check_gate_ratchet.py:952-953 EXPECTED_RUNNER_GATE_COUNT = 73; RUNNER_PATH = …/run_final_gates.sh), so final-parallel logs cannot satisfy it. | Fix: append e2e_errscan --logdir $OUT after e2e_a2 and port the ratchet gate (poststamp + py_compile + content-overrides + --require-logs against final-parallel), or declare this runner not a replacement.`

`build/qa/run_gates_parallel.sh:216-218 | MISSING_GATE | P1 | Evidence: py shard has 216: string_audit "make string-audit", 217: literal_greps "make check-greps", 218: texture_cap "make texture-cap-check" but no make audit task; serial run_final_gates.sh:1153 gate audit "$OUT/audit.log" make audit, and Makefile:161-162 audit = content-overrides + texture-cap-check + check-logic + check-consumers + check-schemas + string-audit + check-greps + check-census + check-parser-coverage + manifest_audit.py --require-usmap — only 3 of 9 steps run by name here. | Fix: add py task audit 180 none "make audit".`

`build/qa/run_gates_parallel.sh:106-220 | MISSING_GATE | P1 | Evidence: no p0b_route_self_test task anywhere in the table; serial run_final_gates.sh:1062-1064 gate_marker_re p0b_route_self_test … qa_route_self_test (body 726-1061: bash -n wrappers, malicious --tag/--out/CAPDIR/P0B_PREFIX refusals, positive controls, 1060: …p0b_route.sh --self-test). | Fix: add the gate (godot shard; measure its wall time first, serial imposes no cap).`

`build/qa/run_gates_parallel.sh:134-183 | MISSING_GATE | P1 | Evidence: both godot loop tables omit test_w10a2_guard_placement (present neighbours: 149: test_w10a2_civilian, 150: test_beam_geometry); serial run_final_gates.sh:520-523 gate_marker test_w10a2_guard_placement … "GUARD_PLACEMENT_SUMMARY: fails=0". | Fix: add godot task test_w10a2_guard_placement 180 "L:GUARD_PLACEMENT_SUMMARY: fails=0".`

`build/qa/run_gates_parallel.sh:206 | BAD_TEST_OR_GATE | P1 | Evidence: 206: add_task tail e2e 900 "R:SUMMARY: fails=0 passed=(310|311) total=311" … accepts the 310 skip by regex alone; serial 588-593 adds if e2e_310_unproven "$OUT/e2e.log"; then _fail_gate e2e … "passed=310 total=311 without the $E2E_SKIP_MARKER marker…" 4 — an unmarked 310 passes here, fails serially. | Fix: port the marker check (extra tail step grepping e2e.log for SKIP: [T1-22-E] when passed=310).`

`build/qa/run_gates_parallel.sh:194 | BAD_TEST_OR_GATE | P1 | Evidence: 194: …bash -c 'for m in authored aabb; do env TAT2_COLLISION=$m flock $LOCK …test_roof_collision.gd || exit 1; done; echo ROOF_COLLISION_MODES PASS authored=0 aabb=0' — the task's own echo emits the exact L: marker (266-267 grep), and per-mode success is exit-code only. Serial run_final_gates.sh:548,560 grep -q 'ROOF_COLLISION_SUMMARY: fails=0' "$tmp" per mode before echoing at 565; a Godot run exiting 0 with fails>0 passes here. | Fix: capture each mode's output and grep its ROOF_COLLISION_SUMMARY: fails=0 before echoing the marker (don't let the command print the marker unchecked).`

`build/qa/run_gates_parallel.sh:190-191 | TIMEOUT | P1 | Evidence: 190: add_task godot wave2_probes 300 … wraps a wrapper whose 9 probes carry individual budgets run_wave2_probes.sh:50-58 …|240 /180/180/180/240/180/240/180/180 (serial 441-443 has no outer cap); 191: add_task godot nav_runtime_probe 300 … wraps nav_runtime_probe.sh:45 flock "$LOCK" timeout 600 … (serial 462-464 no outer cap). A healthy slow group/probe is killed at 300 (exit 124) here but passes serially. | Fix: raise outer caps to ≥ internal budgets (wave2 ≥1740s+overhead or drop outer cap; nav ≥600s+).`

`build/qa/run_gates_parallel.sh:101-104 | LOCKING | P1 | Evidence: startup is only 101: cd "$ROOT", 104: mkdir -p … "$OUT" … then 239: : >"$RESULTS" — no runner lock and no held-lock refusal. Serial: 112-121 non-blocking ${LOCK}.runner flock (exit 2 if held) and 179-183 if ! flock -n "$LOCK" true; then … BLOCKED … exit 2. Two parallel runners (or a rival Godot holder) share OUT/RESULTS/log names and truncate each other's evidence; foreign lock-wait is charged to task timeouts (admitted 48-50). | Fix: port the runner-lock + flock -n "$LOCK" true startup refusal.`

`build/qa/run_gates_parallel.sh:72-99 | TIMEOUT | P2 | Evidence: 72: TIMEOUT="${TAT2_GATE_TIMEOUT:-180}" is validated (95-99) and printed (337: … timeout=%s … "$TIMEOUT") but never used — 263: timeout "$to" bash -c "$cmd" uses only the per-task column; header 10-12 claims the 180 is "overridable". Setting TAT2_GATE_TIMEOUT changes nothing. | Fix: wire TIMEOUT as the default column value or delete the variable/print.`

`build/qa/run_gates_parallel.sh:263 | TIMEOUT | P2 | Evidence: 263: timeout "$to" bash -c "$cmd" >>"$log" 2>&1 || rc=$? has no -k/--kill-after; compound commands (192 export_preset_guard bash -c 'flock… && flock…', 194 roof loop) put two bash layers between timeout and Godot, so SIGTERM hits only the outer bash. Header 46-47 "a task that genuinely overruns … still dies on time" is false for a TERM-ignoring descendant — the one hang path left. | Fix: timeout -k 10s "$to" … and process-group kill for compound launches.`

`build/qa/run_gates_parallel.sh:251-275 | PARSING | P2 | Evidence: dry-run sets no rc (251-252: printf 'DRY-RUN (not executed)', rc stays 0 from 245), appends a PASS row at 275, and the run ends 357: PARALLEL_GATES PASS gates=%s — stdout evidence reads as a pass, and usage 57: --dry-run # print commands, run nothing is false (commands go only into per-gate logs at 248-250). --list (227-234) also still performs the mkdir side effect at 104. | Fix: mark dry-run rows rc≠0/special and never print PASS; print the table to stdout for --dry-run.`

`build/qa/run_gates_parallel.sh:108-109 | SHARDING | P2 | Evidence: table comment 108-109: godot (parallel, flock per launch) contradicts execution 344: run_shard_parallel godot 1; --jobs (286 jobs="${2:-$JOBS}", applied at 338 to py only) never parallelizes godot despite usage 53-55, and 132: add_task godot gate_manifest … "python3 build/qa/gate_manifest.py" (a lock-free python check) runs only after the whole py phase instead of first as serial 315. | Fix: correct the comment/usage (jobs affects py only, godot forced serial) and move gate_manifest into the py shard.`

`build/qa/run_gates_parallel.sh:151 | EXTRA_GATE | P2 | Evidence: loop spec 151: "probe_leak|PROBE start|res://probe_leak.gd" runs probe_leak WITHOUT the env, plus 162: add_task godot probe_leak_env 180 "L:PROBE start" "env TAT2_NO_DEN_PROBE=1 …"; serial has one gate 573-575: gate_marker probe_leak … env TAT2_NO_DEN_PROBE=1 flock … res://probe_leak.gd. The un-env'd duplicate runs the Den-probe path serial deliberately suppresses ("the 7 teardown texture-RID warnings are silenced by TAT2_NO_DEN_PROBE=1", serial 571-572). | Fix: delete the 151 spec; keep the env'd run named probe_leak.`

`build/qa/run_gates_parallel.sh:210 | DEPENDENCY_ORDER | P2 | Evidence: 210: add_task py p0b_manifest_validate … "…p0b_capture.sh --dry-run && python3 …p0b_roi_stats.py --validate-manifest $OUT/dry-run/manifest.json" re-runs dry-run inside the validate task, and 219: add_task godot p0b_capture_dry_run … "…p0b_capture.sh --dry-run" runs it again against the same $OUT/dry-run — serial runs dry-run once (701-703) then validate-only (709-712). Duplicate work and double evidence overwrite. | Fix: drop the embedded dry-run and order validate after dry_run, or drop the standalone task.`

`build/qa/run_gates_parallel.sh:202 | VERDICT | P2 | Evidence: 202: add_task smoke runtime_smoke 240 "none" "env TAT2_TELEMETRY_LOG=$OUT/runtime_smoke_telemetry.jsonl …/runtime_smoke.sh 90" drops serial's post-gate checks 1071-1082 (extract log: path, copy to runtime_smoke_godot.log, require RUNTIME_SMOKE_SCAN PASS exit=124 else exit 3) and adds a telemetry env serial never sets (1068-1069). Impact bounded because the wrapper exit encodes the scan (runtime_smoke.sh:61-69), but the godot-log evidence copy and grep pin are lost and a new code path is exercised only here. | Fix: port the copy+grep as a tail step; keep or remove telemetry deliberately.`

`build/qa/run_gates_parallel.sh:104-250 | OUTPUT_SAFETY | P2 | Evidence: 104: mkdir -p … "$OUT" … and 250: } >"$log" truncate through any planted symlink; no equivalent of serial's _safe_output_file (133-141, enforced 206-209/235-252, exit 5) for $OUT, per-task logs, or .results (239). | Fix: port the symlink/hardlink/non-regular refusal for OUT and each log before truncating.`

`build/qa/run_gates_parallel.sh:131-133 | LOCK_DIVERGENCE | P2 | Evidence: Godot launches are inline 133: "flock $LOCK $GODOT --script …" string-interpolated into bash -c (263) — never tools/godot_locked.sh, which uses godot_locked.sh:39 exec flock -w "$WAIT_SECRETS" "$LOCK" … (bounded 300s wait, distinct failure) and refuses unsafe lock paths at 34-37. Here the wait is unbounded flock charged against the task timeout, and a $LOCK/$ROOT containing spaces breaks every command string. Serial also uses inline flock (90/323) so the lockfile matches (66: LOCK="${TAT2_GODOT_LOCK:-/tmp/opencode/tat2-godot.lock}") — divergence is from godot_locked.sh semantics/doc only. | Fix: use flock -w bounded wait outside the execution timeout, or document why inline flock replaces godot_locked.sh.`

`build/qa/run_gates_parallel.sh:122-124 | CONTRACT | P2 | Evidence: header 34-36 claims "python shard runs its usmap-sensitive files inside the same hide/restore subshell"; code 122-124: for f in tools/test_*.py; do add_task py … "python3 $f"; done has no hide. Serial 1099-1107 hides $ROOT/tools/ue4ss/output (trap-restore) around make test-producers (Makefile:300 same glob loop). Impact currently conditional: the one sensitive test self-isolates via TAT2_USMAP_ROOT empty fixture (tools/test_manifest_audit.py:866-878), but the documented mechanism does not exist. | Fix: implement the hide around the py phase or correct the header to cite test self-isolation.`

`build/qa/run_gates_parallel.sh:289-322 | ORPHAN | P2 | Evidence: comment 291-293 promises "TERM every tracked pid's process group"; code 299: [ -n "$_pids" ] && kill -TERM $_pids kills only the run_one subshell PIDs (no negative PGID, no setsid anywhere), timeout/Godot grandchildren survive holding the flock (bounded only by their own timeout), and 322: trap - INT TERM leaves gpu/smoke/tail serial phases unprotected entirely. | Fix: launch tasks under setsid and kill -PGID; extend the trap across serial shards.`

### 3F. Leaf F — prior claims + vacuous probes (11×P2; supersedes lead self-check)

Method (Leaf F): 92 `probe_*.gd` chk/fails/quit/SKIP/PENDING census + head/tail reads of 8 + verdict greps on 17 more; 121 `test_*.gd` pattern-scanned (0 `assert(true`, 0 literal-const `_check(1==1)`, 0 `.skip(`/`xit(`); 45 `print("PASS` sites all inside conditional `_check` helpers. Clean pattern prevalent: `_fails` + conditional quit (probe_mirror_split.gd:49,93; probe_gc_destruction.gd:79,650; etc.). Vacuity now confined to the 5 items below + probe_leak (Leaf B).

`build/qa/run_wave2_probes.sh:56-57 | BAD_TEST_OR_GATE | P2 | Markers orphan_doors=0 / W1C_VOID_SAMPLE — substring-only; probes now real-checked + quit(1 if fails>0 else 0) (probe_door_leaves.gd:48-59, probe_w1c_void.gd:87-90) but wrapper doesn't require fails=0 | Add fails=0 to both markers`

`build/qa/nav_runtime_probe.sh:41 | BAD_TEST_OR_GATE | P2 | echo "NAV_CENSUS: PENDING legacy census_version=$CENSUS_VERSION…" — gate passes on probe alone at v1 (Leaf B carries) | FAIL or counted waiver`

`game/tests/probe_p1_safe.gd:54,70-73,337-339 | BAD_TEST_OR_GATE | P2 | var skips counted, _skip() only increments; verdict quit(0 if fails == 0 else 1) — skips never affects exit; 8 _skip( sites (:363,422,468,479,565,567,597,629). Runner marker P1_SAFE PASS checks=[0-9]+ fails=0 (run_final_gates.sh:344-347) has no skips= | Fail when skips>0 for gating inputs`

`game/tests/probe_collision_authored.gd:331-333 | BAD_TEST_OR_GATE | P2 | Non-authored mode prints COL_MAPS SKIP and quit(0 if _fails == 0 else 1) (:350); serial gate probe_collision_authored_aabb greps "COL_MAPS SKIP" (run_final_gates.sh:399-402) — AABB control PASSes on the SKIP line; authored-elements check (:318-319) is the only teeth | Require authored_elements==0 in marker`

`game/tests/e2e/e2e_helpers.gd:705-715 + e2e_tier1_features.gd:2601-2603 | BAD_TEST_OR_GATE | P2 | if markers.size() < 38 / if max_marker < 120 frozen trivia floors (live 132 rows / max 232); log half guarded if log_present (gitignored log) — fresh clone passes T1-22-A on markers+floor alone (Leaf A carries) | Bind log to HEAD or drop log half; raise 38/120`

`tools/gate_ratchet.json (compile.checked=361) | claim | P2 | FINAL_FIX_SUMMARY:41-43 claims compile.checked 382 ≥ 361 live; live tracked *.gd=430 — number is floor, not evidence of 382 (382 was a dirty-tree count) | Quote live count or mark unverified`

`docs/audit_post_rewrite/08_tests_gates_build.md:391-393 | stale doc | P2 | Sign-off blockers list (broken preloads, staged runner self-break, manifest FAIL) — all resolved at HEAD (see §2 table); doc not superseded | Append closure note`

Carried-by-reference in Leaf F (counted under owning leaf, not double-counted here): measured_on provenance (Leaf D P2), stale floors (Leaf D P2), Makefile string-audit args (Leaf D P1), serial timeout absence (Leaf B P2 — Leaf F counts 50 flock launches, 4 timeout hits, only :453 bounded), probe_leak boot-only (Leaf B P2; probe ends bare quit(0) at game/probe_leak.gd:49, teeth only in ratchet checker check_gate_ratchet.py:1529-1536).

Lead self-check superseded note: lead's grep-level suspects probe_door_aperture.gd:29-32 / probe_spawner_require_variant.gd:250-251 (unconditional PASS + quit(0)) were NOT confirmed by Leaf F's fuller census (its 45 PASS-print sites all conditional; the two files not in its vacuity-confined list) — retained here as UNVERIFIED pattern hits, not findings; full-read required before any fix.

---

## 4. Verified-Clean

### 4A. Leaf A — run_tests.gd
- Suite-96 fail-closed at HEAD 1c8dc3ca (`:10984-10991` → FAIL: 96, fails+=1 :10994-10996); committed, supersedes audit_post staged-only verdict at 18d721b8.
- Bounded launches: `CHILD_SUITE_TIMEOUT_S=180` (:10), `_exec_bounded` (:17-20), 9 call sites + w2 inline duplicate (:12183-12187); textual OS.execute = 3 (comment :4, helper :20, w2 :12187) — no bare launches.
- Quit codes fail-closed: autoloads missing quit(1) (:32-35); spider-only quit (:56); final SUMMARY + quit(0/1) (:12225-12226).
- In-process helpers fail closed on load/no-run/non-Array (`_run_suite91` :12306-12318, `_run_suite92` :12327-12339; _run_suite87/88 same in both paths).
- Registration integrity: 145 `res://tests/*.gd` refs, 145 unique, 0 dup files, 0 missing on disk; 132 table rows (ids 101-232 unique; w2 103 rows 128-232 minus 137/146 p4 rows); singletons 83/99/W1-D/W1-A outside tables.
- No exact-count pins in w2 markers (0 `checks=\d` matches); marker semantics literal `String.find()` everywhere (:10410…:12203-12205) — no regex, consistent with `checks=` prefix matching.
- Retired accounting clean: 0 textual `retired` refs in run_tests.gd; `retired_tests.txt`=37 ∩ refs = ∅; gate_manifest prints `tracked=227 reachable=190 retired=37 orphans=0`; 45 disk files not in run_tests.gd reachable transitively (e2e tiers, final-gate probes, preload `test_wave2_fix_b.gd:33`, suite-173 child `test_shaders_wave2.gd:190`).
- Suite-181 ID claim true as an ID (row :11863-11868 + integrity header sections exist); FINAL_FIX_SUMMARY:59 red summary honestly reported (not re-run, read-only brief).

### 4B. Leaf B — run_final_gates.sh
- `EXPECTED_GATES=73` (:198) = executed 73 = checker 73 (`check_gate_ratchet.py:952`); self-check `:1168` exit 6 (:1168-1173).
- Marker defs correct: `gate_marker` fixed-string `grep -Fq` (:290), `gate_marker_re` `grep -Eq` (:305); both require exit 0 first, marker failure exit 4.
- **PRIOR-17 FIXED:** 0 regex sites in fixed-string gate_marker (38 literals plain); diff converted 21 sites to gate_marker_re; gate_marker_re 7→29, gate_marker 59→38, plain gate 6→6 (+probe_render_t07 = 73).
- Fail-closed shell: `set -uo pipefail` (:84), no `|| true` in file, staged logs `${log}.running.$$` atomic publish + symlink refusal (:206-262), first failure exits via `_fail_gate`.
- Locking: runner lock non-blocking exit 2 (:117-121), `$OUT` refusal (:100-116), refuses start if `$LOCK` held (:179-183), self-locking wrappers without outer flock documented (:65-69).
- Serial tail ordered correctly: run_tests/e2e/e2e_a2 → e2e_errscan (:612-613) → … → gate_ratchet last `qa_gate_ratchet --require-logs` (:1164-1166); e2e 310-acceptance marker+post-check (`:588`, `:591-593`).
- runtime_smoke post-verified (exit 3 on missing log/scan, :1068-1086); roof collision requires marker in BOTH modes (:537-569); no GPU gates (all headless under flock, captures dry-run only :699-707).
- retired_tests.txt diff consistent: probe_render_t07 removed (now gated :428), probe_t08_red entry+file gone, probe_candle_capture added (perf/manual-GPU); 37 entries.

### 4C. Leaf C — run_gates_parallel.sh
- Producer expansion set-equal: serial producer_tests (hide + make test-producers + test_parse_nav + test_fetch_vgmstream) == parallel 43×tools/test_*.py glob + test_parse_nav (:125) + test_fetch_vgmstream (:214); only usmap-hide/aggregate marker differ (§3C CONTRACT P2).
- Marker texts match serial for all 67 carried gates, anchored escapes preserved (:161, :173, :182); marker-miss ⇒ rc=4 (:267-268) mirrors serial exit 4; probe_den_ui 300s kept (:186).
- Self-locking wrappers without outer flock (wave2 :190, nav :191, smoke :202, p0b :219-220); converse flock-outer correct (test_capture_p5_filter :189, export_preset_guard :192, probe_s12_spawn_ab :193).
- Lockfile canonical `/tmp/opencode/tat2-godot.lock` (:66 = serial :90 = godot_locked.sh:20); godot jobs=1 (:344) so no runner-side queue-wait charged.
- GPU shard empty correct (serial 73 all headless; :345 no-op).
- All 113 tasks carry a run_one-enforced timeout (:263) — no unbounded task (TERM-ignore caveat §3C).
- Arg parsing: unknown arg exit 2 (:80-83); --jobs digits-only ≥1 (:86-94); selected() exact comma-bounded (:222-224).
- Verdict plumbing sound where rows exist: rc in RESULTS (:275), awk exits 1 listing failures (:352-355).
- Tail internal order run_tests→e2e→e2e_a2 preserved (:205-207); runtime_smoke_scan fixture-only, safe in py shard (:212); e2e_p2 (:174) dependency-free.
- Env parity: XDG_DATA_HOME (:102-103 = serial :94-95); distinct final-parallel dir (:67); --list exits before RESULTS truncation (:227-235 before :239).
- Counts (static, runner not executed): py=55 godot=54 gpu=0 smoke=1 tail=3 → 113 tasks; reconciliation 67 carried 1:1 + producer 1→45 + probe_leak_env extra = 113; serial absent: audit, e2e_errscan, gate_ratchet, p0b_route_self_test, test_w10a2_guard_placement. Timeouts: 180×104, 300×5, 240×1, 900×3. Git: added sole commit 42e87f59 (+358 lines), untouched since.

### 4F. Leaf F — prior claims + probes
- Suite-96 fail-closed both layers; all run_tests.gd child launches bounded incl. nested suites (`_exec_bounded` copies in 4 nested files).
- Marker semantics literal/regex split correct 73/73; `EXPECTED_GATES=73` = decls = checker; `sh_files` 62=62 satisfiable; retired floor = live 37=37, all 37 files exist, none registered (sole ref comment run_tests.gd:10786).
- CI ratchet `--require-logs` at both sites (soundness caveat = Leaf E P0); 310-skip exception marker-gated serial+checker.
- probe_w1c_void, probe_door_leaves, probe_auto_exposure, probe_abilities_census_276 rewritten non-vacuous; 0 vacuous literal asserts / 0 skipped tests across 121 test suites; 92-probe census clean except §3F confined set.
- Counts reconcile: tracked tests 227, retired 37, reachable 227−37=190 ✓.
- `check-fast` omits gate-ratchet/test-producers — documented at Makefile:318-319 (carried P3, unchanged).

### 4D. Leaf D — Makefile / ratchet / baseline
- Targets exist and wire correctly: check-fast, gate-ratchet, gates-parallel→run_gates_parallel.sh, audit deps, test→run_tests.gd, runtime-smoke, texture caps consistently 1024; all 33 NORMALIZERS exist + in baseline.
- `EXPECTED_RUNNER_GATE_COUNT=73` matches runner; 73 parsed unique gates, 73 RUNNER_GATE_BINDINGS keys exact match, no evidence log-name mismatches.
- gate_manifest floors exact: tracked=227 reachable=190 retired=37 orphans=0; retired 38→37 accounted (un-retire probe_render_t07 via :428 gate_marker_re, delete probe_t08_red, add probe_candle_capture).
- retired_tests.txt: 37 entries, all files exist, none reachable (probe_personal_quest mention at run_tests.gd:10786 comment-only).
- Ratchet structure: 68 evidence keys, 58 gate keys, none lacking evidence; duplicate probe_collision log binding intentional.
- Baseline: 34 producers exist; usd_to_gltf.py anims-only correct; covered=12703 agrees ratchet + audit.log 12664/12703 unexpected 0.

### 4E. Leaf E — workflows
- All `uses:` full 40-hex SHA pins, zero tag pins; least-privilege permissions in all 5 files; no write-all/pull_request_target; no continue-on-error; no path filters; concurrency+cancel present in code-quality/dead-code/ocr; no untrusted `${{ }}` in run: shells (tokens via env/secrets); fixed ubuntu-24.04, python 3.11.18 exact, persist-credentials false; referenced commands/keys valid at HEAD (58 ratchet gates).

---

## 5. Counts

### 5A. Leaf D live-vs-floor table
| Metric | Ratchet/stamped | Live | Δ |
|---|---|---|---|
| Tracked tests | 227 | 227 | 0 |
| Reachable | 190 | 190 | 0 |
| Retired | 37 | 37 files exist | 0 |
| Compile checked | 361 | 382 | +21 |
| run_tests PASS | 444 | 449 | +5 |
| M2 passes | 22 | 22 | 0 |
| E2E | 311/311 | 311/311 | 0 |
| Audit coverage | 12664/12703 | 12664/12703 | 0 |
| `*.sh` sh_files | 62 | 62 git (log 63) | 0/+1 |
| String routed/authored/invented | 373/271/104 | 380/289/93 | +7/+18/−11 |
| Texture capped | 802 | 803 (stale log) | +1 |
| Runner gates | 73/73 | 73 unique | 0 |
| Bindings | 73 keys | 73 matched; 8 empty | 0 unmatched |
| NORMALIZERS | 33 | 33/33 (+usd anims =34) | 0 |
| Infra stamps | 14 | 12 match | −2 |
| Producer stamps | 34 | 29 match | −5 |

### 5B. Leaf A registration counts (commands in leaf return)
HEAD `1c8dc3ca…`; run_tests.gd 13,714 lines (db3ee7f2: 9,679; diff +4989/−954); test .gd on disk 227 (215+10 e2e+2 perf), tracked .gd 227; refs 145 unique/0 dup/0 missing; table rows 132 (101-232), w2 103, 29 w2 markers lack fails=0; `"PASS:` literals 145, `"FAIL:` 262, `fails += 1` 158, `_check(true` 0, SKIP prints 5, PENDING 0; `_exec_bounded` 0→10 textual, OS.execute 11→3; gate_manifest `227/190/37/0` exit 0. Runtime not executed (read-only brief).

### 5C. Leaf B runner counts
EXPECTED_GATES=73; executed 73 = gate 6 + gate_marker 38 + gate_marker_re 29 (28 regex + 1 literal); regex-in-fixed-string sites = 0 (prior 17 FIXED); executable timeout wrappers = 1 of 73.

### 5D. Leaf E workflow inventory
5 files, 247 lines; .github diff db3ee7f2..HEAD = 1 file/1 line (sonar.yml:97, 42e87f59); timeout-minutes 0/5; gates run in CI: none of check-fast/gates-parallel/run_final_gates/Godot.

### 5E. Lead-self parallel/probe counts
Parallel runner (Leaf C static extraction): 358 lines, sole commit 42e87f59; py=55 godot=54 gpu=0 smoke=1 tail=3 → 113 tasks (67 carried + producer 1→45 + probe_leak_env extra); serial absent 5 named gates; timeouts 180×104 / 300×5 / 240×1 / 900×3. Probe census (Leaf F): 92 `probe_*.gd` scanned + 8 head/tail + 17 verdict greps; 121 `test_*.gd` pattern-scanned (0 vacuous asserts/skips); vacuity confined to 5 sites (§3F) + probe_leak (Leaf B). Prior claims checked: 24 → FIXED-SINCE 11, PARTIAL 4, CONFIRMED 4, STILL-BROKEN 2, WRONG 1, NOT VERIFIED 2. Lead's 2 door_aperture/spawner pattern hits: UNVERIFIED, superseded by Leaf F census.

---

## 6. Cross-leaf synthesis

- **One root cause, three surfaces:** commit `42e87f59` added `--require-logs` to CI (Leaf E **P0**, sonar.yml:97) and to `make gate-ratchet` (Leaf D P1 UNPASSABLE_CLEAN, Makefile:228-231) against gitignored `docs/reports/logs/final` (0 tracked files, 67 expected logs). Clean checkout/CI cannot pass either path; pre-diff bare invocation was the designed logless mode.
- **Marker migration half-done:** Wave-3 converted 21 count markers to `[0-9]+` regex (Leaf B: prior-17 fixed), but 4 migrated gates lost their floors entirely (Leaf B P1 ⊂ Leaf D P2's 8 empty bindings — same family, B severity-escalates the 4 count gates; counted in both leaf totals, dedup noted §7), and run_tests.gd non-w2 tables + 7 w2 legacy markers still accept marker-without-`fails=0` (Leaf A P2×2). counterexample-proofing is uneven across the harness.
- **Parallel runner is not verdict-equivalent — worst harness defect in scope** (Leaf C P0×2 + P1×7; Leaf D P1 corroborates missing set): vacuous PASS on typo'd `--only` (0 rows → exit 0, no completeness assertion vs serial's EXPECTED_GATES exit 6), tail missing `e2e_errscan`+`gate_ratchet` (header :24-27 false; checker binds serial-only so final-parallel logs can never satisfy it), `make audit` absent (3/9 steps by name), `p0b_route_self_test`+`test_w10a2_guard_placement` absent, unmarked e2e-310 acceptance, self-echoed roof marker, wave2/nav outer 300s caps below inner budgets, no runner lock. AGENTS.md "same verdicts" claim is false at HEAD. CI binds neither runner's GDScript gates at all (Leaf E P1/P2).
- **Evidence integrity:** baseline stamps stale at HEAD (Leaf D P1×2, `make audit`/`check-fast` fail closed until refresh), ratchet `measured_on=865c2cfe` not an ancestor of HEAD, `final/` logs are a same-day patchwork across ≥4 timestamps with contradictory probe_p1_ward states (Leaf D P2×2). Floors exact where checked: gate_manifest 227/190/37/0, EXPECTED_GATES 73, sh_files 62 (Leaves A/B/D).
- **Silent-skip passes in run_tests.gd** (Leaf A P1×2: suite 93 filelist-absent, suite 97 extracted-absent ×3) mean the fresh-clone case the P0 above also breaks is doubly invisible: data-absent halves PASS while the ratchet that would catch missing floors cannot run logless in CI.

## 7. Severity totals (final)

| Leaf | P0 | P1 | P2 | Total |
|---|---|---|---|---|
| E workflows | 1 | 2 | 8 | 11 |
| D Makefile/ratchet/baseline | 0 | 5 | 6 | 11 |
| A run_tests.gd | 0 | 2 | 8 | 10 |
| B run_final_gates.sh | 0 | 1 | 7 | 8 |
| C parallel runner (Leaf C, returned late) | 2 | 7 | 11 | 20 |
| F prior claims + probes | 0 | 0 | 11 | 11 |
| **Total** | **3** | **18** | **55** | **76** |

Dedup notes (rows retained for traceability, families overlap): Leaf B P1 (4 empty-binding count gates) is a severity escalation of a subset of Leaf D P2 (8 empty bindings) — one fix family. Leaf D P1 parallel-missing-gates is the same family as Leaf C P0 tail + P1×2 missing-gate rows (audit/p0b_route/guard_placement) — one fix family, counted in both leaf totals. Leaf F rows carried-by-reference (measured_on, stale floors, Makefile args, serial timeouts, probe_leak) counted under owning leaves only; Leaf F's 7 new rows (wave2 markers, nav census, p1_safe skips, aabb SKIP, e2e trivia floors, FINAL_FIX quote, doc supersession) are the net-new P2s. Lead's superseded self-§3C/§3F subsumed by Leaves C/F, not double-counted. Prior-17 marker claim: FIXED (§2).

## 8. Closure

- All six leaves A–F returned and incorporated in substance (C and F returned late, after interim compiles; each supersedes the lead's same-scope self-check). No findings fabricated; supersessions labeled in §2/§3C/§3F/§7.
- No gates, make targets, CI, or Godot executed this run (read-only brief honored; Leaf A's read-only `gate_manifest.py` run and Leaf D's static counts are leaf-reported, not lead-reproduced).
- Sole write: this file. Nothing claimed passed.
