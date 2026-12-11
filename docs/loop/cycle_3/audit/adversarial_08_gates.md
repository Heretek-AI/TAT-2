# adversarial_08_gates_ci — Cycle 3 Phase A adversarial verification (READ-ONLY)

- Repo: `heretek-ai/tat-2`, branch `cycle3` @ `9e90991a7e6bb31a320c336d4454e4256c1445a3`
  ("Merge pull request #457 from Heretek-AI/rewrite", 2026-12-10 20:02:15 -0500).
- Targets REFUTED: `docs/loop/CYCLE_2_STATE.md` gate/CI claims, `docs/loop/cycle_2/audit/08_gates_ci.md`
  (08-01…08-10), gate parts of `09_merge_validate.md` (09-04/05/11/12/13),
  `docs/re_validation/cycle2_08_gates_ci.md` (C2-08-1…12), `docs/loop/MASTER_PROMPT.md` gate rules (:26).
- Method: Depth-1 lead + 4 Depth-2 leaves in parallel (A: log stamps/floors, B: errscan,
  C: env-bind/wwise, D: floor git-history + CR457/PR). Cheap read-only checks only:
  ratchet checker rerun against existing logs, errscan rerun `--logdir final-parallel`,
  `truncate`-free greps, `_digest_path` snapshot, `gh` PR/GraphQL reads. **No Godot, no heavy
  gates, no restamping, no code edits.** Sole write: this file.
- **Bottom line: no P0/P1 false-green claim survived attack.** Every substantive Cycle-2 gate
  claim (122/0/1750, ratchet bound to `c9442f18`, floor censuses, errscan 8→14, CR457=0,
  deterministic wwise stamp) reproduced from live logs/git/GitHub. Residual defects are all
  P2: stdout-only verdict line, a superseded in-run ratchet log, three stale comments,
  the still-live `evidence.dir` trap, one untested env branch, and standing advisory-CI
  dispositions (owner-skipped Sonar noted, not re-litigated).

## Checker rerun (verbatim anchors, lead-run this session)

```
$ python3 tools/check_gate_ratchet.py --require-logs --evidence-dir docs/reports/logs/final-parallel
...
PASS: gate_ratchet_poststamp.log carries real checker output bound to measured_on=c9442f18023537c9498c622bb56f04c743c33cc0 (433 lines, 422 PASS, exact bindings)
PASS: runner/binding self-check 73 gates, 67 ratchet bindings
GATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)
EXIT:0
```

```
$ python3 tools/check_gate_ratchet.py --require-logs        # default serial dir
...
FAIL: gate_ratchet_poststamp.log is not real checker output bound to measured_on=c9442f18023537c9498c622bb56f04c743c33cc0: measured_on lines ['865c2cfe96677bb949b89824ba392990e88b1f07'] != ['c9442f18023537c9498c622bb56f04c743c33cc0']; ...
GATE_RATCHET: FAIL (12 problem(s))
EXIT:1
```

```
$ bash build/qa/e2e_errscan.sh --logdir docs/reports/logs/final-parallel
E2E_ERRSCAN PASS e2e=24/26 e2e_a2=0/2 run_tests=11/14 new=0
EXIT:0
```

## Claims table

| # | Claim (source) | Verdict | Key evidence |
|---|---|---|---|
| 1 | Full green `PARALLEL_GATES wall_secs=1750 gates=122 fails=0` at `c9442f18` exit 0 (`CYCLE_2_STATE.md:27-28`) | **CONFIRMED** (arithmetic) | `.results` = 122 rows, `fails=0`, py58/godot55/smoke1/tail8; 122 `.time` files; stamps 19:29:53→19:59:03 = exactly 1750s; `PHASE_START` at `run_gates_parallel.sh:291`, summary `:455/:461` |
| 2 | The `PARALLEL_GATES …` line is recorded in the run logs | **REFUTED** (as logged evidence) | `grep -rn PARALLEL_GATES docs/reports/logs/final-parallel/` = no hits; line exists only as runner stdout printf (`:455`) and doc quotes (`docs/reports/sprint-wave3-20261208.md:114`). Corroborated indirectly by #1 |
| 3 | No stale-log mixing: all `final-parallel` STARTEDs postdate `c9442f18` | **CONFIRMED** | 123 top-level `.log`, all with `STARTED:` in 2026-12-10T19:29:53–19:59:53 −0500; `c9442f18` = 19:17:17 −0500 (earliest log +12m36s); every log `EXIT: 0`; `git diff c9442f18..HEAD` touches only docs + `gate_ratchet.json` (no code) |
| 4 | Gate count 122 (was 121); `test_analyze_counts` moved to tail, still counted once | **CONFIRMED** | `.results` contains exactly one `test_analyze_counts` row; script: py-glob `tools/test_*.py` (`:140`, no `tools/test_analyze_counts.py` exists), tail-only `add_task tail test_analyze_counts …` (`:242`), rationale `:144-148`; its log `STARTED 19:59:02`, `ANALYZE_COUNTS_TEST PASS checks=8 fails=0` |
| 5 | `TAT2_GATE_RATCHET_EVIDENCE_DIR` export reaches Godot children; T1-22-A + `analyze_counts` bind `final-parallel` | **CONFIRMED** (native) | `export` at `run_gates_parallel.sh:80`; `setsid bash -c` inheritance (`:324`); no env scrub in `tools/godot`; consumers `check_gate_ratchet.py:1404`, `analyze_counts.py:89`, `e2e_tier1_features.gd:2611`; in-run proof `run_tests.log:11931 SUMMARY: fails=0` with 466 PASS. Flatpak fallback **UNVERIFIED** (untested) |
| 6 | Ratchet PASS bound to `measured_on=c9442f18…`; poststamp binds it | **CONFIRMED** | Rerun above EXIT:0; `gate_ratchet_poststamp.log:6 PASS: measured_on=c9442f18023537c9498c622bb56f04c743c33cc0`; 433 lines / 422 `^PASS`; `tools/gate_ratchet.json:321` same SHA |
| 7 | Default serial invocation still FAILs on stale `final/` (not faked) | **CONFIRMED** | EXIT:1, 12 problems (see rerun block; e.g. `run_tests.log records 449 PASS, below the run_tests floor 466`, serial `final/run_tests.log STARTED 2026-12-09T17:00:32-05:00`); `evidence.dir` still `docs/reports/logs/final` (`gate_ratchet.json:6`); bare `Makefile:233-236 gate-ratchet:` passes no override |
| 8 | `run_tests`=466, `e2e`=311/311 in this run's logs | **CONFIRMED** | `run_tests.log:11931 SUMMARY: fails=0`, `grep -c '^PASS'`=466; `e2e.log:44353 SUMMARY: fails=0 passed=311 total=311`; `e2e_a2.log:2137 … passed=22 total=22` |
| 9 | Restamps trace to this run's logs: texture 810, literal 67, manifest 245/207/38, `run_tests_min` 11 | **CONFIRMED** | `texture_cap.log:9 capped: 810`; `literal_greps.log:6 … sh_files=67`; `gate_manifest.log:5 GATE_MANIFEST: tracked=245 reachable=207 retired=38 orphans=0`; `e2e_errscan.log E2E_ERRSCAN PASS … run_tests=11/14`; JSON `:317/:124/:117-119/:103` identical; diff `b1975a8e` shows only raises (802→810, 62→67, 227/190/37→245/207/38, 5→11) |
| 10 | No floor lowered without census (501→466; errscan 8→14 + H-H29b) | **CONFIRMED** (census) / mechanism **UNVERIFIED** | `gate_ratchet.json:322` note carries full (A) census (`grep -c '^PASS'`=466; `463 parent PASS + ~38 dumped = 501`; `run_tests.gd:12331 w2_text.right(3000)` inflator) and (B) 8→14 attribution; predecessors verified `461@67d74d26`, `501@9d109db1`; `c9442f18` diff = exactly `passes 501→466`, `run_tests_ceiling 8→14` + note. Red-log inflator itself not re-runnable (log gone, Godot barred) → **UNVERIFIED — RE-CHECK NEEDED** only for the mechanism, not the 466 count |
| 11 | Errscan: 11 ERROR = 5 save_system + 6 teardown; ceiling 14, per-class maxima sum to ceiling in all runners/pins | **CONFIRMED** | `run_tests.log` ERROR lines 8656,11559,11583,11595,11607 (save_system ×5) + 11934,11936,11938,11939,11940,11941 (teardown ×6, DummyMesh = 1 line/2 RIDs); sums e2e 13+10+1+2=26, e2e_a2 2, run_tests 3+5+1×6=14 (`e2e_errscan_allowlist.txt:64-78`); `CEILING` (`e2e_errscan.sh:134`), ratchet (`:96-104`), H-H29b (`test_tests_integrity_wave4.gd:15,454-460` `want e2e=26 e2e_a2=2 run_tests=14`); runtime sum-check `e2e_errscan.sh:373-377`; errscan rerun PASS above |
| 12 | Completion regex `(310|311)` marker-gated, parity serial/parallel/scanner/ratchet | **CONFIRMED** | Scanner `e2e_errscan.sh:146-148` + `e2e_310_unproven` (`:410-417`, shared `e2e_310_marker.sh:27,30`); serial `run_final_gates.sh:599-608` same pin + marker gate (header `:15-17`); parallel `run_gates_parallel.sh:237-239` same pin, gating delegated to tail errscan (self-documented `:233-236`); ratchet floor stays 311/311 (`gate_ratchet.json:86-90`), exception spec `check_gate_ratchet.py:251-262` |
| 13 | `blocking:false`×2 / Sonar token-skip / hosted logless ratchet dispositions | **CONFIRMED as documented advisory** (standing P2) | `code-quality.yml:25`, `dead-code-and-deps.yml:34` (+ self-doc `:8`); `sonar.yml:64-66,73` token gate (**owner-skipped for merge — noted, not a blocker**); hosted bare checker `sonar.yml:97` → `verify_logs` false (`check_gate_ratchet.py:1513`) → `SKIP: local gate logs absent…` (`:1702`) schema-only. Locally never silent-passes: stale `final/` present ⇒ full FAIL (#7) |
| 14 | CR457 = 0/54 live; PR #457 merged at `9e90991a` | **CONFIRMED** | Lead GraphQL (this session): `totalCount=54 fetched=54 hasNextPage=False`, `resolved=54 outdated=29 unresolved_not_outdated=0 unresolved_total=0 resolved_and_outdated=29`; `gh pr view 457`: `{"state":"MERGED","mergedAt":"2026-12-11T01:02:16Z","mergeCommit":{"oid":"9e90991a…"},"headRefOid":"b3241fac…"}` == HEAD |
| 15 | Wwise stamp deterministic (no timestamp); digest stable (files 5019, bytes 581594321) | **CONFIRMED** | `tools/convert_wwise.py:144-165` payload = producer SHA + sorted (clip id, bytes) + counts, `"no timestamps"`; on-disk `run_stamp.json` keys `['clips','counts','producer','producer_sha256']`, sha `4940cda7…` == current producer sha; lead `_digest_path` rerun (0.5s/tree): `wwise {files:5019, bytes:581594321, sha256:13fa5114…}`, `audio {…, sha256:25c29c0d…}` — both **byte-identical to `tools/audit_baseline.json`** despite newer mtime (mtime recorded, not hashed, `manifest_audit.py:632-663`) |
| 16 | `NORMALIZERS` locres-before-quests order | **CONFIRMED** | `Makefile:132-133`: `… parse_locres parse_quests …`; `convert_wwise` near end (`:138`), consumed `:143-147` |
| 17 | `normalize exit 0` (`CYCLE_2_STATE.md:28`) | **UNVERIFIED — RE-CHECK NEEDED** | No normalize log in `final-parallel/` (123 `.log` = 122 gates + poststamp); `make audit` passing is in-logs (`audit.log`), normalize itself is not evidenced here |

**Counts: CONFIRMED 13 · REFUTED 1 (#2, as-logged) · STALE 2 (finding ADV08-02 in-run binding; serial `final/` dir in #7) · UNVERIFIED 2 (#10 mechanism sub-leg, #17; plus flatpak sub-leg of #5). P0: 0 · P1: 0 · P2: 7.**

## Findings

| ID | P | tag | file:line | claim | evidence (verbatim) | action |
|---|---|---|---|---|---|---|
| ADV08-01 | P2 | BAD_TEST_OR_GATE | `build/qa/run_gates_parallel.sh:455,461` | `PARALLEL_GATES wall_secs=… gates=… fails=…` is stdout-only, never persisted; the run's headline verdict cannot be audited from logs alone | `printf 'PARALLEL_GATES wall_secs=%s gates=%s fails=%s\n' …` (`:455`); `grep -rn PARALLEL_GATES docs/reports/logs/final-parallel/` → no hits. Verdict recoverable only indirectly (`.results` 122 rows/fails=0 + stamps = 1750s) | Next run: tee runner stdout into `$OUT/parallel_gates.log` (or append summary line to `.results`) so the verdict artifact exists beside the logs it summarizes |
| ADV08-02 | P2 | TECH_DEBT | `docs/reports/logs/final-parallel/gate_ratchet.log:20,437` | In-run `gate_ratchet.log` binding is stale (superseded): it proves the *pre-restamp* floors/`measured_on`, not HEAD's. Reading it alone mis-proves HEAD | `PASS: measured_on=21fba3a0bd99314ca6fb8a8301bb700f1bc79957` (`:20`); `PASS: texture_cap.log records texture_cap.capped=810 >= 802` (`:246`); superseded by poststamp regen 19:59:53 (`gate_ratchet_poststamp.log:6 …c9442f18…`, `:232 …810 >= 810`), 5s before commit `b1975a8e` 19:59:58. Lead checker rerun binds HEAD json to the poststamp artifact, so the *claim* holds — the in-run log is the misleading copy | Acceptable as-is? The checker's binding artifact is the poststamp by design; note in runner docs that `gate_ratchet.log` may lag `measured_on` after restamp. Optional: have tail task regenerate `gate_ratchet.log` after poststamp |
| ADV08-03 | P2 | TECH_DEBT | `e2e_errscan_allowlist.txt:8`; `run_final_gates.sh:620`; `tools/check_gate_ratchet.py:742-746` | Three stale ceiling comments contradict live 26/2/14 (documentation only; executed behavior verified correct) | `e2e_errscan_allowlist.txt:8 (26 / 2 / 8)`; `run_final_gates.sh:620 (e2e 33 / e2e_a2 2 / run_tests 10; minima 31 / 0 / 5)`; `check_gate_ratchet.py:742-746 … 26/2/8 … run_tests 5` | Fix comments to 26/2/14 + minima 24/0/11 at next touch of each file. Root cause of drift class: ceiling lives in 3 places (script/ratchet/test) + comments in 3 more |
| ADV08-04 | P2 | TECH_DEBT | `tools/gate_ratchet.json:6`; `Makefile:233-236`; `run_gates_parallel.sh:64-69` | `evidence.dir` trap still live: bare `make gate-ratchet` validates stale serial `final/` after a parallel-only run. Documented in runner header + ratchet note, but the Makefile target gained no override/print | `"dir": "docs/reports/logs/final"` (`gate_ratchet.json:6`); `gate-ratchet:` runs bare `check_gate_ratchet.py --require-logs` (`Makefile:236`); lead rerun: `GATE_RATCHET: FAIL (12 problem(s)) EXIT:1` against Dec-9 serial logs (`final/run_tests.log STARTED: 2026-12-09T17:00:32-05:00`, 449 PASS). Fails closed (never silent-pass) — hence P2, not P1 | Make `make gate-ratchet` accept/print evidence dir (e.g. `EVIDENCE_DIR=` var) or unify dir; until then cite PASS only with explicit `--evidence-dir docs/reports/logs/final-parallel` |
| ADV08-05 | P2 | BAD_TEST_OR_GATE | `build/qa/test_analyze_counts.py:101-171`; `audit/delta-fidelity/analyze_counts.py:89-92`; `run_gates_parallel.sh:76-77` | `analyze_counts` env branch is code-present but untested by its own suite (every case passes explicit `--logdir`); runner comment overstates coverage ("analyze_counts happy_path"). Also `analyze_counts` env override lacks the repo-root containment the ratchet enforces (`check_gate_ratchet.py:1409-1416`) | Leaf C: test invocations all explicit `--logdir` to temp dirs, file ends `:187`, no default/env case; `analyze_counts.py:91-92` accepts absolute env path as-is. In practice `$OUT` is repo-internal (absolute under ROOT), so no live escape; flatpak `tools/godot` fallback env propagation **UNVERIFIED** | Add one env-branch case to `test_analyze_counts.py` (env set, no `--logdir`, temp tree) + mirror containment; test flatpak path once if that fallback is ever used |
| ADV08-06 | P2 | BAD_TEST_OR_GATE | `.github/workflows/code-quality.yml:25`; `dead-code-and-deps.yml:34`; `sonar.yml:59-73,97` | Advisory CI standings unchanged (owner-skipped Sonar noted per dispatch — not re-litigated as blocker): two `blocking: false` callers, token-gated Sonar skip, hosted ratchet schema-only with exit-0 SKIP | `blocking: false` ×2 (grep-verified); `sonar.yml:64-66` `present=false` when `SONAR_TOKEN` empty, scan gated `:73`; hosted `:97` bare checker → `SKIP: local gate logs absent…` (`check_gate_ratchet.py:1702`) under `verify_logs=False` (`:1513`). Risk retained: on a same-repo PR a missing secret still greens with zero Sonar coverage; hosted PASS proves schema/bindings/report only, never logs | Owner decision stands (08-06/08-07): arm `DEAD_CODE_BLOCKING` + `blocking: true` when clean; fail-closed token on same-repo PRs; label hosted ratchet job "schema-only" |
| ADV08-07 | P2 | TECH_DEBT | `tools/gate_ratchet.json:322` (note); commits `55f9c8ce`→`c9442f18` | Provenance fuzz: note attributes the 501→466 + 8→14 adjudication "at `55f9c8ce`", but `55f9c8ce` contains no ceiling/pin change (ratchet there still `passes=501, run_tests_ceiling=8`); the diff lands in child `c9442f18`. Also standing admitted debt: `string_audit.routed` 373→347 cause still owed (C2-08-4; floor held at measured 347, untouched in all four Phase-D commits) | `git show 55f9c8ce --stat` = 2 files (`e2e_tier1_features.gd`, `test_tests_integrity_wave4.gd` T1-22-A bind only); `git show c9442f18` = the 3 numeric lines + note. Routed: `"cause of 373->347 still owed, C2-08-4"` (`gate_ratchet.json:322`); `string_audit.log:6 UI_STRINGS total=349 routed=347 authored=273 … invented=76` matches floor | Correct the citation to `c9442f18` when next restamping; keep routed −26 cause on Cycle-3 debt list (`CYCLE_2_STATE.md:74` already carries it) |

## Attack notes per dispatch item

**1. Full green run / gate count / env.** 122 = `.results` rows (py58/godot55/smoke1/tail8),
also 122 `.time` files; the 123rd `.log` is `gate_ratchet_poststamp.log` (aux output of the
`gate_ratchet` tail task, `run_gates_parallel.sh:243`, the sole log without `.time`) — not a
123rd gate, not double-counting. No duplicate task names. `producer_tests` (tail) re-executes
py tests via `make test-producers` — duplicate *execution* (09-12), not duplicate counting.
Template change 121→122 is the tail move of `test_analyze_counts` (counted once, after
producer/audit, before `gate_ratchet`) plus shard growth (46 `tools/test_*.py` globbed).
Env proof chain: `export` (`:80`) → `setsid bash -c "$cmd"` (`:324`) → `flock` → `tools/godot`
(`exec`, no scrub) → Godot `OS.get_environment` (`e2e_tier1_features.gd:2611`); consumer
precedence flag > env > JSON (`check_gate_ratchet.py:1404`). In-progress-log drop
(`e2e_tier1_features.gd:2636-2638`, `log_present=false` until SUMMARY exists) prevents
suite-181-bare-call reading its own half-written log; checker + errscan tails enforce the
completed log. The `test_analyze_counts` env gap is ADV08-05.

**2. Ratchet / floors.** Rerun bound to `measured_on=c9442f18…` PASS EXIT:0 (block above);
poststamp is genuine checker output (433 lines, 422 PASS, exact bindings to HEAD json).
Default serial invocation FAILs EXIT:1 with 12 stale-`final/` problems — understood
(ADV08-04), documented in-runner, never hidden: `CYCLE_2_STATE.md:33-34` states it plainly.
All four restamped floors trace to log lines quoted in #9; `b1975a8e` contains **only raises**
(verified diff). The single lowering in window is `c9442f18` 501→466, census-quoted in the
ratchet note and corroborated by live counts (466 `^PASS`, `SUMMARY: fails=0`) and predecessor
values (461@`67d74d26`, 501@`9d109db1`). `run_tests_min` 5→11 in `b1975a8e` matches the
measured 11 ERROR lines exactly (tight pin: `_min` is a tamper floor, `max(loaded,5)`,
`e2e_errscan.sh:264-266` — a class reaching 0 breaks the min until re-pinned, by design).

**3. Errscan adjudication.** Census reproduces line-for-line (#11). Allowlist sums = ceilings
in script, ratchet JSON, and H-H29b test pin; runtime-enforced (`e2e_errscan.sh:373-377`
`allowlist maxima for $log sum to … but the pinned ceiling is …`). Serial parity: serial
runner delegates to the same scanner (`run_final_gates.sh:623-624`) and pins completion
identically (`:599-608`); its stale comment is ADV08-03 only. `blocking:false`×2, Sonar
token-skip, and the `evidence.dir` trap are ADV08-06/04 — all flagged, none silent. Hosted
logless path cannot silently pass *locally* (stale logs present ⇒ FAIL); hosted exit-0 SKIP
is labelled in checker output but not in the workflow (08-07 stands, Sonar owner-skipped).

**4. CR457 / merge state.** Independently re-derived by lead (GraphQL `reviewThreads(first:100)`,
`totalCount=54, hasNextPage=false`): `resolved=54 outdated=29 unresolved_not_outdated=0` —
**stricter** than `CYCLE_2_STATE.md:48` quoted at `b1975a8e` (`48 resolved / 29 outdated / 0
unresolved-not-outdated`), because 6 unresolved-outdated threads were resolved before merge
without changing the `54 total / 0 unresolved-not-outdated` headline. PR state `MERGED`,
`mergeCommit 9e90991a…` == HEAD, `mergedAt 2026-12-11T01:02:16Z`. No unresolved conversation
remains. Claim **CONFIRMED** (counts updated, verdict unchanged).

**5. Wwise deterministic stamp.** Code (`convert_wwise.py:144-165`, `sort_keys` serialization,
`:1088-1095`), on-disk stamp (no timestamp key; producer SHA matches current producer file),
and full `_digest_path` snapshot (files 5019 / bytes 581594321 / sha `13fa5114…` (wwise) and
`25c29c0d…` (audio)) all agree with `tools/audit_baseline.json` exactly — despite newer
`newest_mtime`, proving mtime is recorded-not-hashed and a timestamp-only rewrite cannot churn
either digest. `_payload_files` includes `run_stamp.json` (`manifest_audit.py:598-603`), so
determinism is load-bearing and holds. `NORMALIZERS` locres-before-quests confirmed
(`Makefile:132-133`). Test-suite execution (`tools/test_convert_wwise_stamp.py` assertions)
code-verified by Leaf C, execution **UNVERIFIED** this wave (read-only) — its PASS is in the
run logs (`test_convert_wwise_stamp.log` in `final-parallel`, STARTED 19:29:53 batch).

## UNVERIFIED — RE-CHECK NEEDED

- **#17 `normalize exit 0`** (`CYCLE_2_STATE.md:28`): no normalize artifact in `final-parallel/`.
  Re-check: capture `make normalize` output next regen, or retract the clause.
- **#10 inflator mechanism**: `run_tests.gd:12331 right(3000)` 501-repro requires the red
  mid-flight log (gone) + a Godot run. The 466 count itself is proven; mechanism is
  note-quoted only. Re-check only if the 501 provenance is ever disputed again.
- **Flatpak env propagation** (`tools/godot` fallback): native path proven; flatpak untested.
  Re-check only if the flatpak fallback is used for a gate run.
- **`PARALLEL_GATES` stdout line** (ADV08-01): inherently unverifiable from stored logs;
  fixed by persisting runner stdout, not by re-running.

## Leaves

4 Depth-2 leaves (parallel, disjoint, read-only, spawned nothing, no Godot/heavy gates):
A (stamps/floors/counts), B (errscan/ceilings/CI), C (env-bind/wwise), D (floor git-history +
CR457/PR). Lead independently re-ran: ratchet checker (both evidence dirs), errscan scanner,
`_digest_path` on both audio trees, stamp payload/SHA compare, GraphQL recount, `gh pr view`,
`.results` census, STARTED-stamp census. Discrepancies found & recorded: CR457 resolved count
54 (not 48) post-merge (#4); `gate_ratchet.log` in-run binding stale vs poststamp (ADV08-02);
`test_analyze_counts` env branch untested (ADV08-05); three stale ceiling comments (ADV08-03).

**Verdict (08 domain):** Cycle-2 gate/CI claims survive adversarial attack — **0 P0, 0 P1**;
7 P2 documentation/provenance/advisory items above. The Phase-D verdicts (floors from THIS
run only, ceiling 8→14 at measured maxima, ratchet bound to `c9442f18`, CR457=0) are
**CONFIRMED** against live logs, git history, and GitHub. Fresh full-run re-checks owed only
for the four UNVERIFIED items listed.
