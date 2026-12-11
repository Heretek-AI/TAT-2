# Cycle 2 Phase B — 08_gates_ci (RE & PROVE, read-only)

- Repo: `heretek-ai/tat-2` branch `rewrite`. Dispatch HEAD `2753348ebeddd9a2c579f6a5e11977f0dc0835f6`
  ("Cycle2 Phase A audit — 9 domain files + INDEX"); live HEAD moved during this
  session to `a70ac6e3` then `06bd3526` (01_parsers audit commits only).
  `git diff --stat 2753348e..HEAD -- tools/gate_ratchet.json build/qa/e2e_errscan.sh
  build/qa/run_gates_parallel.sh tools/check_gate_ratchet.py .github/workflows/sonar.yml
  tools/ue4ss/mod/TATRETracing/Scripts/main.lua` → empty: every gate file below is
  byte-identical at dispatch HEAD and at live HEAD. Remote `rewrite` == local HEAD
  at each check (`git ls-remote origin rewrite`).
- Sources: `docs/loop/MASTER_PROMPT.md`, `docs/loop/cycle_2/audit/INDEX.md`,
  `08_gates_ci.md` (08-01…08-10), `09_merge_validate.md` (09-04/05/07/11/12/13).
- Method: read-only. No code edits, no Godot, no gate launches. Sole write: this file.
  Live GitHub GraphQL `reviewThreads(first:100)` for PR #457 (1 query, below).
- Verdict key (gate tickets): `VERIFIED_EXACT` = the documented contract in the
  cited file/commit is violated exactly as Phase A claimed (= MISMATCH_CONFIRMED
  against that contract; UE ground truth is not the referent for gate-contract rows).
  `STILL_UNVERIFIED` = cannot be decided from in-repo evidence.

## Histogram

| Priority | Tickets |
|---|---|
| P1 | C2-08-1 |
| P2 | C2-08-2, C2-08-3, C2-08-4, C2-08-5, C2-08-6, C2-08-7, C2-08-8, C2-08-9 (ledger), C2-08-10 |
| P3 | C2-08-11, C2-08-12 |
| **Total** | **12** (VERIFIED_EXACT 10 · STILL_UNVERIFIED 2: C2-08-4 cause-leg, C2-08-9 #45 anchor) |

## Tickets

Format: `ID | ref | verdict | evidence file:line | action`.

| ID | ref | verdict | evidence (file:line, verbatim where quoted) | action (Phase C/D) |
|---|---|---|---|---|
| C2-08-1 | 08-01 P1 (09 cross-ref) | VERIFIED_EXACT | `tools/gate_ratchet.json:321` `"measured_on": "21fba3a0bd99314ca6fb8a8301bb700f1bc79957"` vs HEAD `2753348e` (dispatch) / `06bd3526` (live): `git rev-list --count 21fba3a0..2753348e` = 5, `…..HEAD` = 7 (`a5d87f6` restamp + 3 docs + INDEX census + 01 freeze). Restamp commit `a5d87f6` set `measured_on=21fba3a0` from "live Cycle-1 logs" of a parallel run (`final-parallel`), so floors prove `21fba3a0` at best, never Cycle-2 HEAD. Phase-A snapshot (08-01) showed mixed-age logs (114/121 from run6, 7 stale) — not re-run here (read-only). | Phase D: full parallel-gate run at Cycle-2 HEAD, then restamp `measured_on` + floors **from that run only** via `poststamp_gate_ratchet.sh`; append wave note. Do not cite `21fba3a0` logs as HEAD evidence. |
| C2-08-2 | 08-02/08-04, 09-04 P1→P2 here | VERIFIED_EXACT | Ceiling raise live: `build/qa/e2e_errscan.sh:111` `declare -A CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=16)`; `tools/gate_ratchet.json:102` `"run_tests_ceiling": 16`; allowlist maxima `build/qa/e2e_errscan_allowlist.txt:52-53,59-65` sum 3+5+1+1+1+1+2+1+1 = 16 (enforced equal at `e2e_errscan.sh:349-354`). Commit `41433ed1` raised 8→16 "teardown classes pinned at measured maxima (-commented, no regex widened)"; `21fba3a0` re-pinned integrity suite H-H29b to follow. Arithmetic defect: allowlist `:54-58` claims "summing +6 (ceiling 8->14)" but the 7 added rows sum **+8** (1+1+1+1+2+1+1); enumeration omits `Pages in use…` (`:64`) and DummyShader (`:65`). Stale headers contradicting live 16: `e2e_errscan.sh:9-11` (`run_tests 8`), `:96`, `:64` tamper `(e2e 31…)` vs live floor 24 (`:186`); allowlist `:8` `(33 / 2 / 10)`. Self-rule violated: `e2e_errscan.sh:79-80` "Lowering a ceiling (or raising a maximum) needs a comment here plus a note in the wave report" — ratchet `note` (gate_ratchet.json:322) has no 8→16 entry. Leak classes unattributed per suite; 2026-12-09 on-disk log had 0 such lines (Phase A, not re-verified — no Godot this wave). | See exact revert plan below (C2-08-2R). Preferred: root-cause the 7 teardown/RID classes, then Option A. Minimum Phase-C hygiene: Option B comment/header fixes + ratchet note entry, win or lose. |
| C2-08-3 | 08-03, 09-05/09-13 | VERIFIED_EXACT | `build/qa/e2e_errscan.sh:121` `[e2e]='SUMMARY: fails=0 passed=[0-9]+ total=[0-9]+'` (any `fails=0` pair passes the truncation check, incl. `passed<total`, `passed=0`); comment `:117-120` cites "e2e 308/308 floor … cbcc05ba" but live floor is `tools/gate_ratchet.json:88-89` `"passed": 311, "total": 311`. History: pre-`41433ed1` pin was `passed=(310\|311) total=311`; `995bdebf` made the **parallel tail** generic ("suite now reports 308"); `41433ed1` made errscan generic **and** lowered the ratchet floor 311→310; `a18907f3` restored floor 311 + skip exception 310/311 but left both generic regexes. Three-way divergence live: serial `run_final_gates.sh:588` still pins `passed=(310\|311) total=311` (310 arm marker-gated `:589-593` via shared `e2e_310_marker.sh:389-393` in errscan), serial `:595` e2e_a2 generic `[0-9]+`; errscan `:122` e2e_a2 pinned `passed=22 total=22`; parallel `run_gates_parallel.sh:216-217` both generic. Ratchet floor (311/311, 22/22) is the only exact-count owner today. | See exact revert rows below (C2-08-3R): pin errscan + parallel (+ serial a2) to the historical exact shapes; fix the 308 comment. One completion contract, three call sites. |
| C2-08-4 | 08-05 P2 | VERIFIED_EXACT (lowering + missing justification); cause STILL_UNVERIFIED | `git show a5d87f64 -- tools/gate_ratchet.json`: `-"routed": 373` `+"routed": 347`, `authored 271→273`, `invented 104→76`, `measured_on 865c2cfe→21fba3a0`; ratchet `note` unchanged — contra its own `:322` "must never lower a floor". Commit body sole rationale: "Floors restamped at measured values: … string_audit routed 347/authored 273/invented 76". Hunt results: (i) prior 397→373 **was** owner-justified — `179cfc6c` "re-baseline … by explicit owner decision (base 00c1e58b measures 376/271)" + `docs/reports/final-pass-blocker-20261208.md` (373 = 376 − 3 dead JASPERING strings) + sprint-wave3 `:128-134`; that text now contradicts its own restamped table `:123` (`routed 347`). (ii) No `373→347` justification anywhere: `grep -rn 347` over sprint-wave3/CYCLE_1_STATE/ratchet hits only the restamped values. (iii) Cause hunt, lead-run: `st_text/st_upper/st_template(` occurrences in `game/src` **rose** 289 (`865c2cfe`) → 301 (`21fba3a0`, = HEAD) — no call-site deletion explains −26 routed. The only counter change in window is `97304499` (in `db3ee7f2`) adding `_logical_lines` to `p3_string_audit.py` (physical→paren-joined lines; its commit claims routed=378/auth=287/invented=93, floors unchanged) — net direction across window is still unexplained without rerunning the audit (barred this wave). (`invented` 104→76 is a ceiling tightening, not a lowering; harmless direction, same missing note.) Makefile still weaker: `Makefile:197` `--min-routed 306 --min-authored 195 --max-invented 112` vs ratchet 347/273/76. | Phase C: either (a) reproduce 347 with `p3_string_audit.py` on a single-run HEAD log set and record owner-decision + cause-of-−26 in ratchet `note` + wave report, or (b) restore 373. Raise Makefile args to ratchet values in the same commit. Do not restamp again in Phase D without the note. |
| C2-08-5 | 09-11 P1, 09-12/09-13 | VERIFIED_EXACT | `tools/check_gate_ratchet.py:966` `EXPECTED_RUNNER_GATE_COUNT = 73`, `:967` `RUNNER_PATH = ROOT / "build/qa" / "run_final_gates.sh"`; bindings `:968-1042`, parsed `:1052-1117` (`check_runner_bindings`) — the parallel runner is never parsed (only mentions: `:33,:181` doc/env). Parallel census re-derived lead-side (static parse, no execution): 44 `tools/test_*.py` (`run_gates_parallel.sh:127` loop) + 3 named py + 41 godot-loop entries (`:138-160,:169-190`, 21+20) + 14 explicit godot + 1 smoke + 7 tail = **120 tasks** (py 57 / godot 55 / smoke 1 / tail 7), 120 unique names; 66 crudely bound by name/log-stem to the 67 evidence keys (`gate_ratchet.json:3-70` excl. `dir`; 58 gates floors `:72-320`). So **54/120 tasks ratchet-unbound** (44 dynamic py tests + named extras), matching 09-11 leaf. 9 evidence keys floor-less (lead python count, agrees 09-11): `gate_ratchet, probe_blackjack_race, probe_collision_aabb, probe_collision_maps, probe_door_walk, probe_leak, probe_statetree_shadow, probe_viewmodel_truth, wave2_probes` form the fallback set. Only enforcement on the parallel path is the tail `gate_ratchet` task (`run_gates_parallel.sh:221`: poststamp + `check_gate_ratchet.py --require-logs --evidence-dir $OUT`). Weaker parallel markers (examples verified): tail e2e generic (`:216`, C2-08-3); `compile` any-count regex (`:137`); `probe_den_ui`/`test_capture_p5_filter` any-count (`:179,:194`); `string_audit`/`runtime_smoke`/`test_fetch_vgmstream`/`perf_guard_contract`/`texture_cap` marker `none` (exit-code only, `:207,233-237`); bare-PASS `probe_p1_doors`/`probe_p1_street` (`:140-141`). Alias mismatches (task≠key, log matches): `beam_geometry↔test_beam_geometry`, `lock_inventory↔probe_lock_inventory`, `probe_collision*↔probe_collision_authored*`, `p0b_capture↔p0b_manifest_validate` (`gate_ratchet.json:4,15,27,18`). Duplicated tail work (09-12): tail `producer_tests` `:219` reruns the py shard (`:126-131`); `p0b_capture` dry-run at `:224` and `:237`. | Phase C (08 domain): teach `check_gate_ratchet.py` to parse `run_gates_parallel.sh` `add_task` rows (or generate bindings from it); bind or explicitly exempt the 54 unbound tasks; align per-task markers with JSON floors. Until then per-task PASS ⇏ ratchet PASS. Corroborates open #455/#458 (09-09). |
| C2-08-6 | 08-06 P2 | VERIFIED_EXACT | `.github/workflows/code-quality.yml:25` `blocking: false`; `.github/workflows/dead-code-and-deps.yml:34` `blocking: false` (grep-verified, exactly 2×). Dead-code header `:8-10` self-documents the ratchet: "this caller stays advisory … set `DEAD_CODE_BLOCKING` … to 'true'". Both callers fleet-pinned `Heretek-AI/.github/…@8cce3bf9…`; findings never fail CI. | Owner decision in Phase C: when baseline clean, set `DEAD_CODE_BLOCKING=true` + flip both to `blocking: true`, or record explicit advisory waiver in the workflow header. Until armed this is BAD_TEST_OR_GATE-class ("missing gating data is a FAILURE"). |
| C2-08-7 | 08-07 P2 | VERIFIED_EXACT | `.github/workflows/sonar.yml:59-69` token probe sets `present=false` when `SONAR_TOKEN` empty; scan gated `:73` `if: steps.token.outputs.present == 'true'` — misconfigured secret = green with zero coverage (fork-PR skip is by design, header `:33`). Hosted ratchet job `:97` runs bare `python3 tools/check_gate_ratchet.py` (no `--require-logs`) → `tools/check_gate_ratchet.py:1702` prints `SKIP: local gate logs absent…`; schema/bindings/report only. Self-aware labelling exists (`:99-116` "Explain the local-only gates"). | Phase C: fail closed on same-repo PRs when token absent (keep fork skip); label hosted ratchet job "schema-only" in its name/step output. Never present hosted PASS as gate evidence. |
| C2-08-8 | 08-08 P2 | VERIFIED_EXACT | `tools/gate_ratchet.json:6` `"dir": "docs/reports/logs/final"`; parallel runner writes `final-parallel/` (`run_gates_parallel.sh:67` `OUT=…/final-parallel`) and binds via env+flag (`:221`, `check_gate_ratchet.py:181-185` `TAT2_GATE_RATCHET_EVIDENCE_DIR` / `--evidence-dir` wins, else JSON dir). Serial path reads `final/` only: `Makefile:231` (`check_gate_ratchet.py --require-logs`, no override), `run_final_gates.sh`. Trap demonstrated by `a5d87f6` itself: commit body admits "two gate_ratchet FAIL lines are the serial final/ dir's stale logs — the parallel-dir evidence is the live one". After a parallel-only run, `make gate-ratchet` validates stale/missing `final/`. | Phase C: make `make gate-ratchet` accept/print an evidence-dir (or unify on one dir); document the trap in AGENTS.md gate section. Phase-D restamp (C2-08-1) must name which dir the single run used. |
| C2-08-9 | 08-10 + CR457 ledger (Phase-A §CR457) | VERIFIED_EXACT (counts/IDs); #45 STILL_UNVERIFIED | Live recount this wave (GraphQL `reviewThreads(first:100)`, PR #457, head `06bd3526`): `totalCount=54 fetched=54 hasNextPage=False` · `resolved=32 outdated=23 unresolved_not_outdated=16 unresolved_total=22 resolved_and_outdated=17` — **identical to Phase A** (08_gates_ci ledger) despite 7 intervening commits. Full ID table below. #49 anchor = `game/src/ai/guard_ai.gd:2426` `PRRT_kwDOVvr3_87CXcqh`; #51 anchors = `game/src/player/pickpocket_fairy.gd:143` `PRRT_kwDOVvr3_87CXcq5` + partial `loot_inventory.gd:262` `PRRT_kwDOVvr3_87CXcqv`. **#45: NEEDS-THREAD-ID** — `docs/loop/CYCLE_1_STATE.md:64` claims "#31/#32/#45 handled in gameplay batch", but `6c4805dd` body lists VALID-FIXED #31/#32 and INVALID #02/#03/#06/#07/#42 — #45 in neither list; no #45-labelled thread exists among the 16 live unresolved-not-outdated IDs. Candidate pool = the 16 IDs in the table (nested-Minor numbering in `CR457_MINOR_TRIAGE.md` does not map 1:1 to thread ordinals). Triage doc itself still skeleton (08-10 stands): `CR457_MINOR_TRIAGE.md:6` claims 74 FIX-NOW/15 DESIGN-CALL, Live=TBD `:27-32`, 0 rows enumerated, 0 owners. | Phase C: (1) pull PR #457 nested comments, match triage row "#45" → thread ID, then fix-or-rebut + `resolveReviewThread` with evidence; (2) enumerate or retract the 74/15 triage counts; (3) resolve-or-rebut all 16 per table. Until `unresolved_not_outdated=0`, Tier-1 merge block stands. |
| C2-08-10 | CR457 lua×2 (`87CXcrK`, `87CXcrT`) | VERIFIED_EXACT (thread claims vs live file) | `tools/ue4ss/mod/TATRETracing/Scripts/main.lua` live: `:13-17` `s(v)` = `pcall(tostring)` only — no `RemoteUnrealParam:get()` unwrap, no object-name/value-type formatting (thread `87CXcrK` claim vs UE4SS v4.0.0 `LuaUObject.cpp:2361-2367`, cited in thread body, not in-repo-verifiable). `:25-27,30-32,35-37` callbacks bind `(ctx, tag, loc, inst, suppress)` / `(ctx, action, hw, longdisp)` with **no WorldContext slot** — thread `87CXcrT` shift-by-one claim is textually exact against the UFunction signatures in the file's own comments (`:24,29,34`). Impact bound: RE-only tracing mod (header `:1-7`, single commit `baf4816f`); logs mislabel hearing/glyph args, so any Phase-B/C hearing-law or glyph-winner conclusion drawn from `[TATRETracing]` logs must be re-derived. No production consumer. | Phase C (RE tooling, low priority): apply thread `87CXcrT` suggested diff verbatim (add `worldCtx` slot ×3) + `87CXcrK` unwrap in `s()`; or rebut with UE4SS-version evidence. Do not cite existing tracing logs for 06-28/02-14 legs until fixed or rebutted. |
| C2-08-11 | 08-09 P3 | VERIFIED_EXACT | `build/qa/run_final_gates.sh:5-6` header cites merged HEAD `5135f53`, history stops 2026-11-28/59 gates (live: 73 expected, `check_gate_ratchet.py:966`); `run_gates_parallel.sh:4` "72/73" vs `:19` "73-gate serial set". Bodies unaffected (C2-08-5 census). | Refresh headers at next runner touch (Phase C, same commit as C2-08-5). |
| C2-08-12 | 09-01/02/03 (positive) | VERIFIED_EXACT | Merge hygiene re-verified by 09 lead, accepted: forbidden-path grep over `32fd0e15..6ff4bff5` empty; 9 breakpoint `.uid` sidecars gitignored (`.gitignore:63`), `temp.md` absent. No gate-contract violation. | None. Keep checks in merge gate. (Recorded so Phase B does not re-ticket.) |

### C2-08-2R — errscan ceiling exact replacement rows (for Phase C)

Current live rows (`build/qa/e2e_errscan_allowlist.txt`):

```
52: run_tests	3	Parameter "material" is null\.
53: run_tests	5	\[save_system\] save at user://[^ ]+ is unusable …
59: run_tests	1	[0-9]+ resources still in use at exit …
60: run_tests	1	[0-9]+ RID allocations of type 'P11JoltShape3D' were leaked at exit\.
61: run_tests	1	… 'N13RendererDummy15MaterialStorage13DummyMaterialE' …
62: run_tests	1	… 'N17RendererSceneCull8InstanceE' …
63: run_tests	2	… 'N13RendererDummy9DummyMeshE' …
64: run_tests	1	Pages in use exist at exit in PagedAllocator: N12VariantPools12BucketMediumE
65: run_tests	1	… 'N13RendererDummy15MaterialStorage11DummyShaderE' …
```
Sum check: 3+5 + (1+1+1+1+2+1+1) = 8 + 8 = 16 = ceiling (`e2e_errscan.sh:111`, `gate_ratchet.json:102`). The `:58` comment "summing +6 (ceiling 8->14)" is arithmetically wrong (should read +8/8→16, enumerating all 7 classes incl. `:64` Pages and `:65` DummyShader).

**Option A (full revert to 8 — only after root-cause leak fix):**
- Delete allowlist rows `:59-65` (7 rows, sum 8) and their `:54-58` comment block;
  rewrite comment: `# Cycle-2: teardown classes fixed at root (<commit>); rows deleted, ceiling 16->8. No regex widened.`
- `e2e_errscan.sh:111`: `[run_tests]=16` → `[run_tests]=8` (+ header `:9-11,:96` becomes true again).
- `tools/gate_ratchet.json:102`: `"run_tests_ceiling": 16` → `8` (+ note entry per `e2e_errscan.sh:79-80`).
- `game/tests/test_tests_integrity_wave4.gd` H-H29b (pinned by `21fba3a0`): sums `26/2/16` → `26/2/8`.
- Add tamper case: synthetic log with 1 teardown line must FAIL as NEW (today `test_e2e_errscan_min_tamper.sh` covers minima only, `:22-35` lineage).

**Option B (accept 16, fix the record — minimum Phase-C hygiene):**
- Allowlist `:54-58` → `# … Pinned at measured maxima summing +8 (ceiling 8->16): resources-in-use 1, JoltShape 1, DummyMaterial 1, SceneCull 1, DummyMesh 2, Pages-in-use 1, DummyShader 1. Attribution owed: per-suite leak owner (C2-08-2).`
- `e2e_errscan.sh:9-11` `run_tests 8` → `run_tests 16`; `:96` comment `run_tests 8` → `16`; `:64` `(e2e 31, …)` → `(e2e 24, e2e_a2 0, run_tests 5)`.
- Allowlist `:8` `(33 / 2 / 10)` → `(26 / 2 / 16)`.
- Append ratchet `note` entry recording the `41433ed1` raise + `21fba3a0` re-pin.
Do not ship Option A without the leak fix: reverting alone reclassifies live teardown noise as NEW errors and reds the gate for the wrong reason.

### C2-08-3R — completion-regex exact replacement rows (for Phase C)

| Site | Live (generic) | Replacement (pinned, historical shape) |
|---|---|---|
| `build/qa/e2e_errscan.sh:121` | `[e2e]='SUMMARY: fails=0 passed=[0-9]+ total=[0-9]+'` | `[e2e]='SUMMARY: fails=0 passed=(310\|311) total=311'` (310 arm stays marker-gated by `:389-393`) |
| `build/qa/e2e_errscan.sh:117-120` comment | "any fails=0 summary … e2e 308/308 floor … cbcc05ba" | "# 311/311 full pass, or marker-gated 310/311 (T1-22-E). Floor: gate_ratchet.json e2e 311/311 (a18907f3)." |
| `build/qa/run_gates_parallel.sh:216` | `"R:SUMMARY: fails=0 passed=[0-9]+ total=[0-9]+"` (e2e) | `"R:SUMMARY: fails=0 passed=(310\|311) total=311"` (tail must also run the 310-marker check or delegate to errscan — note in comment) |
| `build/qa/run_gates_parallel.sh:217` | same generic (e2e_a2) | `"R:SUMMARY: fails=0 passed=22 total=22"` |
| `build/qa/run_final_gates.sh:595` | e2e_a2 generic `[0-9]+` | `passed=22 total=22` (serial e2e `:588` already pinned — no change) |

## CR457 live ledger (PR #457, this wave's GraphQL recount)

```
totalCount=54 fetched=54 hasNextPage=False
resolved=32 outdated=23 unresolved_not_outdated=16 unresolved_total=22 resolved_and_outdated=17
Unresolved-outdated (6, non-blocking): GOAL_SPRINT_WAVE3 (87B4AAl), st_port.json (87CDQ6C),
e2e_tier2 (87CDQ6Z), audit_baseline.json (87CDQ6m), manifest_audit.py (87CDQ6t), sonar.yml (87CIBvL)
```

| # | Thread ID | Anchor (live) | Phase-C action |
|---:|---|---|---|
| 1 | `PRRT_kwDOVvr3_87CDQ5M` | `docs/re_validation/_wave2_exhaustive_01_04.md:256` | Fetch body; verify claim vs live doc; fix-or-rebut (01/04 owner) |
| 2 | `PRRT_kwDOVvr3_87CDQ6P` | `game/tests/e2e/e2e_tier1_features.gd:2358` | Fetch body (jam-static migration site per `41433ed1`); verify vs `lockpick_table.jam_damage_for_level`; fix-or-rebut |
| 3 | `PRRT_kwDOVvr3_87CDQ6V` | `game/tests/e2e/e2e_tier2_boundaries.gd:1245` | Fetch body; fix-or-rebut (05 owner) |
| 4 | `PRRT_kwDOVvr3_87CDQ6f` | `game/tests/test_interact_devices_wave4.gd:17` | Fetch body; fix-or-rebut (06 owner) |
| 5 | `PRRT_kwDOVvr3_87CIBvi` | `docs/re_validation/_unmapped_disposition.md:39` (start 36) | Fetch body; fix-or-rebut (docs owner) |
| 6 | `PRRT_kwDOVvr3_87CIBv-` | `game/tests/probe_p5_ui.gd:470` | Fetch body; fix-or-rebut (02 owner) |
| 7 | `PRRT_kwDOVvr3_87CIBwA` | `game/tests/test_batch2_b1_vault_goo_keys.gd:1125` | Fetch body; fix-or-rebut (07 owner) |
| 8 | `PRRT_kwDOVvr3_87CIBwC` | `game/tests/test_w7h_surface_hearing.gd:599` (start 592) | Fetch body; fix-or-rebut (06 owner) |
| 9 | `PRRT_kwDOVvr3_87CIBwD` | `tools/tat-extract/Program.cs:90` | Fetch body; fix-or-rebut (01 owner) |
| 10 | `PRRT_kwDOVvr3_87CXcqb` | `build/qa/run_gates_parallel.sh:257` | **08-owned.** Body verified live this wave: `.results` init/write/read failure ⇒ failed task counts as pass (summary `:320-323` `>>"$RESULTS"` unchecked; `:257` `: >"$RESULTS"` unchecked). Phase C: check init + writes, retain failed statuses independently of log writes; reproduce exit-1-vs-exit-0 before/after. |
| 11 | `PRRT_kwDOVvr3_87CXcqh` | `game/src/ai/guard_ai.gd:2426` (start 2425) — **#49** | Body verified: `break`/`dash`/`dodge` tags in neither `PORT_TAG_TO_STIM` nor `LEGACY_TAGS` ⇒ guards deaf. Phase C (06 owner): map each to authored stim or LEGACY_TAGS; unknown stays rejected; per-tag hearing pin. UE rows NEEDS UE5 DUMP (06-01). |
| 12 | `PRRT_kwDOVvr3_87CXcqv` | `game/src/interact/loot_inventory.gd:262` (start 259) — **#51 (partial)** | Body verified: quest spawner never passes authored type ⇒ MinorLoot quest items cost Major 3. Phase C (07 owner): wire `authored_loot_type` at spawn + KO restore (`mission_controller.gd:5722-5743,7330-7345`); normalize `"MajorLoot"` case (L51-2). |
| 13 | `PRRT_kwDOVvr3_87CXcq5` | `game/src/player/pickpocket_fairy.gd:143` — **#51** | Body verified: award-before-roll (`steal_carried_item` grants key, then roll-fail restores only pocket dict). Phase C (05 owner): roll first / non-awarding `DropOnGroundBySource`. |
| 14 | `PRRT_kwDOVvr3_87CXcrA` | `game/src/player/thief_character.gd:1696` | Body verified: no `"disguise"` branch in `_use_equipped_primary()` ⇒ Blackjack swing. Phase C (05 owner): explicit disguise dispatch with its cooldown. |
| 15 | `PRRT_kwDOVvr3_87CXcrK` | `tools/ue4ss/mod/TATRETracing/Scripts/main.lua:14` | See C2-08-10 (`s()` unwrap). Phase C: fix-or-rebut. |
| 16 | `PRRT_kwDOVvr3_87CXcrT` | `tools/ue4ss/mod/TATRETracing/Scripts/main.lua:25` | See C2-08-10 (WorldContext slot). Phase C: apply suggested diff or rebut. |
| — | **NEEDS-THREAD-ID** | **CR457 #45** (anchor unknown) | Pull nested PR comments; match `CR457_MINOR_TRIAGE.md` row #45 → candidate ID from rows 1–16 above; then fix-or-rebut. Do not resolve blind. |

All 16 authors `coderabbitai` (Phase-A ledger; bodies re-fetched this wave for rows
10–16). Counts unchanged from Phase A — no thread was resolved/rebutted between
`6ff4bff5` and live HEAD.

## Ghidra router appendix

**Queries used this wave: 0 / 3.** Project unavailable: canonical path
`/tmp/tat2_re_tools/ghidra_door/project/DoorProject.gpr` — `/tmp/tat2_re_tools/`
does not exist (`ls: No such file or directory`); `find /tmp -maxdepth 2 -name '*.gpr'`
empty. `analyzeHeadless` exists (`~/.local/ghidra/support/analyzeHeadless`), and
21 prior scripts are in-tree at `tools/re/ghidra_scripts/` (incl. `HearingLaw.java`,
`DecompileAddrs.java`, `DoorRefs.java`), but with no `.gpr` no `-noanalysis -readOnly`
query can run. **No decompilation is claimed; nothing below is faked.**

Queued candidates (budget ≤3 project-wide; run in this order once the project is restored):

| # | Domain | Exact question | Anchor hints | Status |
|---:|---|---|---|---|
| G1 | 07 (L51) | Quest-capacity native consumption: leaf B proved from UE data `DefaultLootSlotSize[MinorLoot=1]=1`, `[MajorLoot=2]=3`, enum MinorLoot=1/MajorLoot=2, `DT_LootInfo_Quest` Major×30/Minor×15. Remaining: in `TAT-Win64-Shipping.exe`, which native function reads slot size and enforces capacity for quest items (reject vs permit when summed cost exceeds capacity)? Cite function address + decompile lines showing the capacity compare. | String/xref `DefaultLootSlotSize`, `DT_LootInfo_Quest`; loot inventory class ctor | NEEDS-GHIDRA |
| G2 | 05 | Native percent semantics for fairy/stash rolls: is the roll threshold authored as percent 0–100 or fraction 0.0–1.0, and where is it compared? Cite address + decompile lines of the roll/compare. | `pickpocket_fairy` roll site; stash roll | NEEDS-GHIDRA |
| G3 | 05 | Dash-seat behaviour: native rule seating dash into secondary slot (empty-only refusal?) — which function/event enforces it? Cite address + decompile. | dash seat 05-44 leg | NEEDS-GHIDRA |
| G4 | 06 (backup) | Hearing law: `UTATAISense_Hearing::ReportNoiseEventWithLoudness` loudness→stim mapping/decay body (script ready: `tools/re/ghidra_scripts/HearingLaw.java`, ≤6 decompilations). Permanent-leg caution: decay constants recorded-only per INDEX — query only if G1–G3 leave budget. | `HearingLaw.java` string-xref route | NEEDS-GHIDRA |

Prior-round decompilations already on record (not re-run, not counted): `docs/re_validation/_closure_08.md`
(18 calls/17 functions, door ctor `0x14502e060` etc.), `_fresh_closure_08*.md`.
Restore step: recreate `/tmp/tat2_re_tools/ghidra_door/project/DoorProject.gpr`
from the Steam `TAT-Win64-Shipping.exe` (one full analysis, `MAXMEM=16G`, per
MASTER_PROMPT) or restore the scratch dir, then run G1 first
(`-process TAT-Win64-Shipping.exe -noanalysis -readOnly`, scripts in
`tools/re/ghidra_scripts/`), batching ≤50 decompilations per invocation.

## Counts

Tickets: **12** (P1×1 · P2×9 · P3×2) — VERIFIED_EXACT 10, STILL_UNVERIFIED 2
(C2-08-4 cause-leg, C2-08-9 #45 anchor). CR457 live: 54 total / 32 resolved /
23 outdated / **16 unresolved-not-outdated** (22 unresolved total). Ghidra: **0/3
queries used** (project unavailable; G1–G4 NEEDS-GHIDRA above). Not verified:
any gate/Godot outcome (no launches this wave, per Phase-B rules).
