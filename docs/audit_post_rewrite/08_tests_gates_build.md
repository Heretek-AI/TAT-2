# Domain 08 (tests, gates, build) — post-rewrite audit

- Branch `rewrite`, HEAD `18d721b8980323ad43e1b08b1787477c43adef46`, base `db3ee7f2`.
- Method: read-only. `git diff db3ee7f2..HEAD`, live file reads, grep. No make/Godot/gate execution.
- Ground truth: `docs/audit_line_by_line/08*.md`, `docs/REWRITE_SUMMARY.md`, `AGENTS.md`.
- **Deadline compile:** Depth-2 leaves A–E were fanned out in parallel but had returned
  nothing at compile time (Wave-1 deadline). Everything below is Depth-1 live-verified;
  pending lane scope is listed at the end, not silently assumed clean.

Live counts re-derived this session: `git ls-files game/tests` = 337 tracked files;
`game/tests/*.gd` = 222 (matches `docs/REWRITE_SUMMARY.md:29`
`tracked=222 reachable=186 retired=36 orphans=0 PASS`);
`build/qa/retired_tests.txt` non-comment entries = 36 (matches).

## Findings

| Location | Tag | Sev | Evidence (code/diff vs claim) | Fix |
|---|---|---|---|---|
| `tools/audit_baseline.json:17-19,300-304,559-563` | `BAD_TEST_OR_GATE` | P2 | Devices baseline lowered in rewrite: `devices_families 21→14`, `devices_family_sum 4118→2376`, `devices_total 4118→2095`. The move is attributed in the same hunk (metrics moved from `tools/parse_tables.py` to `tools/parse_devices.py`, which previously had `"metrics": {}`), and `docs/REWRITE_SUMMARY.md:50` cites the deleted `devices.json` producer with totals "pin against `devices_runtime.json` stats 2095/14/2376"; `tools/check_devices_runtime.py:36` independently pins `EXPECTED_TOTAL = 2095`. Value corroborated — but the baseline change landed inside `eb4d2b0f` "Add interactive light fixtures and pickpocket fairy mechanics", a 100+-file feature commit, so the ~49% drop cannot be reviewed as a ratchet change in isolation. | Split future baseline refreshes into their own signoff commit naming the producer change; add a one-line `note` field beside lowered totals. |
| `game/tests/test_review_baker.gd:150`, `game/tests/test_review_core_bake.gd:57`, `game/tests/test_shaders_wave2.gd:167` | `BAD_TEST_OR_GATE` | P2 | Bare `OS.execute(OS.get_executable_path(), args, output, true)` with no `timeout` wrapper — the exact unbounded-child shape Wave-3 W4 fixed in `game/tests/run_tests.gd:4-20` (`CHILD_SUITE_TIMEOUT_S = 180`, `_exec_bounded`). Mitigation: when run via `run_tests.gd` the parent suite process itself is under `timeout 180`, so a hung bake/probe child burns the full 180s and surfaces as TIMEOUT rather than hanging forever. Standalone invocation of these three suites (their headers invite `timeout 900 … --script …`) has no bound at all. | Route all three child launches through the same `timeout`-bounded helper (or `timeout 180` prefix) as `_exec_bounded`. |
| `game/tests/run_tests.gd:10911-10914`, `game/tests/t08_material_checks.gd:25-27` | `STALE_DOC` | P2 | Both comments still describe the OLD fail-open behaviour ("The producer-dependent half SKIPs loudly when materials.json predates the T08 producer"; "the checks are SKIPped loudly"). Code contradicts them (see verified-clean #455 below). A reader auditing from comments would file a false P0; stale comments on a fail-closed fix are how the fix gets "reverted" later. | Update both comments to state missing/stale producer data is a FAILURE (lines 10927-10931 / 80-84 already say this in-line); delete the stale sentences. |
| `build/qa/retired_tests.txt` (`test_w7e_endgame.gd` entry) | `COVERAGE_GAP` | P2 | Honestly disclosed retirement: "its all-25-authored-escape-markers assertion is NOT covered — tracked in OPEN_ISSUES.md item 13". The escape-marker contract therefore has no live gate until item 13 lands. This is the correct handling (explicit, tracked), recorded here so the gap is not lost in post-rewrite sign-off. | Land OPEN_ISSUES item 13 (re-register the 25-marker assertion or fold into run_tests endgame suites), then drop the caveat from the retired entry. |
| `build/qa/run_p0a_gates.sh`, `build/qa/run_p0b_gates.sh` (deleted, 233 + 507 lines) | `GATE_CONSOLIDATION_UNVERIFIED` | P2 | Both gate runners deleted in rewrite. `docs/REWRITE_SUMMARY.md:228-230` discloses this ("superseded; stale exact pins"); `build/qa/run_final_gates.sh:6,10` claims to replace them as "the current full set". Depth-1 did not line-diff the old 28 + 35 gate lists against `run_final_gates.sh` (1174 lines), so migration completeness is **unverified**, not clean. | Produce a gate-by-gate migration table (old name → new name or dropped-with-reason) in the Wave-5 evidence; any dropped gate needs its own justification line. |

## Named checks from the brief

### Suite-96 fail-open (#455) — FIXED, verified at HEAD
- `game/tests/run_tests.gd:10927-10931`: non-Array/error return from suite 96 now
  appends `"suite 96 returned no problem list (script error; fail closed)"` into
  `t08_problems` → `FAIL: 96` + `fails += 1` (10933-10937). Comment at 10927-10930
  names it "sole fail-open consumer; siblings 87-92/94 all fail closed".
- `game/tests/t08_material_checks.gd:80-84`: `producer_data_current(db)` false now
  appends `"T08 producer data stale/missing: … (make normalize required)"` instead
  of the old print-and-return-empty SKIP-pass.
- Verdict: #455 closed by code. Residual issue is only the stale comments row above.

### CI ratchet log-evidence skip — by-design divergence, documented in code
- `tools/check_gate_ratchet.py:1113-1116` (comment): the missing-entry/binding check
  "runs on every invocation so logless CI still fails when the entry is deleted";
  log-evidence verification only runs when logs are present or `--require-logs`.
- Invocation sites (all without `--require-logs`): `.github/workflows/sonar.yml:97`
  `python3 tools/check_gate_ratchet.py`; `Makefile:226` (`gate-ratchet` target).
  `AGENTS.md` reserves `--require-logs` for strict local verification.
- Docstring `tools/check_gate_ratchet.py:32-35` states the split openly: "The hosted
  CI job runs this plus the Python/tooling checks. The Godot gates themselves need
  the private extract … and run locally."
- Severity P2 (process risk, not a code defect): CI-green proves binding integrity,
  not floor evidence. If branch protection ever treats the CI ratchet as the gate,
  floors become unenforced. The one sanctioned skip is narrow and guarded:
  `skip_marker_verdict` (lines 800-814) + `verify_gate_summary` (1148+) accept the
  e2e `passed=310 total=311` summary **only** when the exact `SKIP: [T1-22-E]`
  marker is in the same log (spec at lines 238-247); unmarked 310 is rejected.
  No action beyond keeping branch protection pointed at the local final-gate run.

### Unbounded child launches in probes
`run_tests.gd` children are bounded (`timeout 180`, exit 124 = TIMEOUT). Probe
headers uniformly document `timeout 600/900 …` invocations (e.g.
`probe_p5_ui.gd:30`, `probe_lock_inventory.gd:31`) — documentation only; the bound
exists only if the operator types it. The three bare `OS.execute` sites are filed
above. `test_tests_integrity_wave4.gd:183` also launches `/bin/bash` unbounded, but
on a local scanner script (low hang risk).

## Verified-clean (live evidence at HEAD)

owner link | Claim | Evidence
---|---|---
Suite-96/#455 fail-closed | fixed | `run_tests.gd:10927-10937`; `t08_material_checks.gd:80-84`
`tools/gate_ratchet.json` floors | **no diff base..HEAD** (file absent from `git diff --stat db3ee7f2..HEAD`) — no floor lowered, raised, or re-pinned | diff stat this session
Assertion flips in `run_tests.gd` diff (78 changed lines) track settled contracts, not stealth weakening: "Moth astral TTL PASS" → "Moth astral deleted (no authored ghost form)"; horizon-haze floor → "deleted … expected 0.0"; fog sky-affect floors → "authored 0.0"; `state_speeds.json` → `guard_ai.json state_speeds` (producer folded, per `REWRITE_SUMMARY.md:50-53`) | `git diff db3ee7f2..HEAD -- game/tests/run_tests.gd`
Retired-test discipline | 36 entries, each with reason code; manifest fails on unlisted orphan or stale entry; `run_final_gates.sh:311-315` runs `gate_manifest` first; header warns "do not add an entry to silence a new test" | `build/qa/retired_tests.txt`, `build/qa/gate_manifest.py`, `run_final_gates.sh:47-51,311-315`
`export_presets.cfg` | no `#` comments (Godot ConfigFile drops keys after `#`); `exclude_filter="scenes/review/**"` present; `include_filter` localization CSV | `game/export_presets.cfg:8-10`
CI action pinning (spot-check) | all `uses:` pinned to commit SHAs, none floating `@main` | `.github/workflows/sonar.yml:55,74,85,89`; reusable workflows `@8cce3bf…` (`code-quality.yml:23`, `dead-code-and-deps.yml:30`, `hygiene.yml:17`, `ocr.yml:40`)
REWRITE_SUMMARY headline numbers | `tracked=222` ✓ (live `ls-files` = 222), `retired=36` ✓; "Final full-gate numbers … not verified" honestly deferred to Wave-5 `run_final_gates.sh` (`REWRITE_SUMMARY.md:33-34`) | this session's counts
`|| true` in `build/qa/*.sh` | sampled sites are `grep -c` counters, `pkill Xvfb` cleanup, and guarded config lookups (e.g. `runtime_smoke_scan.sh:59-63` documents the idiom); no gate-verdict `|| true` found in the sample | grep this session

## Counts

- Findings: 0×P0, 0×P1, 5×P2 (1 corroborated-value baseline drop, 1 unbounded-child ×3 sites, 1 stale comment pair, 1 disclosed coverage gap, 1 unverified gate consolidation).
- Verified-clean: 9 claim-groups above.
- Runtime verification (make/Godot/gates): **not run** — read-only audit per brief.

## NOT INSPECTED / pending Depth-2 lanes (deadline compile)

Leaves A–E had not returned when this file was written under Wave-1 deadline
pressure. Their scope is **not** covered by the verdicts above beyond the
Depth-1 checks enumerated here:

- **A** — full `run_tests.gd` registration audit (89–211 suite-by-suite), all
  `probe_*.gd` headers, e2e tier consumption, orphan-suite enumeration vs the
  141 `res://tests/` references. (Depth-1 confirmed counts + suite-96 only.)
- **B** — every `build/qa/*.sh` full-read (`set -euo pipefail` presence, flock
  correctness, timeout bounds per script), `gate_manifest.py` internals,
  run_p0a/p0b → run_final_gates migration diff — RESOLVED in FINAL closure (migration CONFIRMED complete; hygiene P2 retained).
- **C** — floor-by-floor attribution (`git log -p` per hunk) across
  `gate_ratchet.json`/`audit_baseline.json`; Depth-1 confirmed ratchet JSON
  unchanged and the single baseline hunk, nothing deeper.
- **D** — every REWRITE_SUMMARY test/gate claim vs live files (Depth-1 checked
  headline counts + the devices line + deferral honesty only).
- **E** — workflow-vs-Makefile gate parity, `tools/godot_locked.sh` internals,
  `linux-stamp-verify` fail-closed check (Depth-1 spot-checked pinning + the
  ratchet invocation line only).

When leaves return, append their findings as a closure section; do not rewrite
rows above — supersede them explicitly if contradicted.

## Leaf D closure — REWRITE_SUMMARY claims (returned post-deadline; SUPERSEDES headline verdicts above)

Leaf D distinguished three tree states: **HEAD `18d721b8`** (3 commits over
`db3ee7f2`) / **STAGED** (index) / **WORKING** (incl. unstaged gdstyle;
`run_tests.gd` 9681→13613 lines in working tree). Depth-1's reads above were
working-tree reads. **Superseded at committed HEAD:** the "verified-clean"
suite-96/#455 row, the bounded-launch row, and the `222/186/36` retired-count
row describe the *staged* tree. At HEAD: `git show HEAD:game/tests/run_tests.gd`
has `_exec_bounded` count 0, bare `OS.execute` at
:7302,:7969,:7997,:8024,:8051,:8094,:8132,:8149,:8183, and suite-96 has no
else-branch; HEAD `t08_material_checks.gd:80` still `print("SKIP:…")`.
`docs/REWRITE_SUMMARY.md` itself exists only staged (`git show
HEAD:docs/REWRITE_SUMMARY.md` → fatal). The P2 rows above (bare `OS.execute`
sites, stale suite-96 comments) stand but are **upgraded in effect at HEAD**:
the fixes they cite are not committed.

| Location | Tag | Sev | Evidence (code/diff vs claim) | Fix |
|---|---|---|---|---|
| `docs/REWRITE_SUMMARY.md:3,246-256,283` | `CLAIM_FALSE_AT_HEAD` | P0 | Summary presents "Suite 96 fail-closed… 9 bounded launches… SKIP-as-PASS flipped… Exact-count markers→regexes" as landed. Vs HEAD: branch is `rewrite` (summary says `feat/sprint-wave-3`); HEAD `run_tests.gd` `_exec_bounded`=0 with 9 bare `OS.execute` (lines above); suite-96 no else-branch; HEAD `t08_material_checks.gd:80` SKIP-print, `probe_p1_safe.gd:72-74` `_skip` no fail, `probe_lock_inventory.gd:112-114` `quit(0)`, `probe_auto_exposure.gd:81,136,437` PENDING-pass, `test_parity_only.gd:384` SKIP-pass. All flips exist only staged. | Commit the staged Wave-4 test/gate diff (or label summary "staged, not HEAD") and re-verify HEAD compiles/passes after commit. |
| `game/src/interact/loot_container.gd:26; swinging_door.gd:25; mission_controller.gd:24` | `BROKEN_AT_HEAD` | P0 | HEAD preloads deleted `res://src/interact/lockable_door.gd` (deleted in `18d721b8`) in 3 production files + 6 test files (`run_tests.gd:207,4044`, `test_batch2…:36`, `test_interact_devices_wave4.gd:17`, `test_w9p2_locks.gd:24`, `test_w10_locks.gd:34`, e2e tier1/2/3). Summary L235-240 claims extraction complete. Pure HEAD cannot compile; fixes staged-only. | Land staged preload repoints (`lockpick_table.gd`/`swinging_door.gd`) before any HEAD PASS claim. |
| `build/qa/run_final_gates.sh:344,353,361,410,451,628,639,661,683,705,1144,1148` (STAGED) vs `:280-292` | `BROKEN_GATE` | P0 | Summary L253: "Exact-count gate markers → regexes". Staged converts ~15 `gate_marker` calls to regex patterns, but `gate_marker()` uses `grep -Fq` (:289) — literal `[0-9]+` never matches `checks=99`; only 5 sites correctly use `gate_marker_re`. Staged final-gate run would fail every converted fixed-marker gate. | Convert all regex markers to `gate_marker_re` (or keep literals); run full serial suite staged. |
| `docs/REWRITE_SUMMARY.md:13` | `STALE_COUNT` | P1 | "scripts checked: 369, broken: 0 (later 370)". Live `docs/reports/logs/final/compile.log:8`: "scripts checked: 368, broken: 0" at `18d721b8`; HEAD tracked `.gd`=368 (222 tests + 146 src/tools); `lockpick_table.gd` already in HEAD. 369/370 is a dirty-tree count (`final-run.log` admits `uncommitted_entries_at_start: 62`). | Replace with 368/broken:0 citing compile.log, or re-run compile on committed tree. |
| `docs/REWRITE_SUMMARY.md:26-28` | `UNVERIFIED_PASS` | P1 | `DEN_UI PASS checks=20`, `DEN_SPAWN 12`, `DEN_WINDOW 45`, `T07_SUMMARY: fails=0` — only log present is `probe_den_ui.log` (pre-`eb4d2b0f`) `checks=15`; no `probe_render_t07.log` exists; final run stopped after 2 gates. `probe_den_ui.gd` has 19 `_check(` sites — neither 15 nor 20 proven. | Re-run Den probes + T07 on final tree; quote log lines or mark counts not verified. |
| `docs/REWRITE_SUMMARY.md:29,253-254` | `STALE_RATCHET` | P1 | "222/186/36 PASS" + "ratchet floors remain the numeric pin". `tools/gate_ratchet.json` unchanged db3ee7f2..HEAD and unstaged: floors tracked=205/reachable=167/retired=38 (:115-120), compile.checked=361 (:84), run_tests.passes=444 (:269). 222/186/36 is the dirty-tree log (`gate_manifest.log`, head=`18d721b8` but 62 uncommitted) = staged tree, not floors. New `probe_render_t07` gate (staged `run_final_gates.sh:427`) has no ratchet evidence entry/floor. | Poststamp/re-raise floors from a committed-tree serial run; add t07 evidence+floor or drop the "ratchet pin" claim. |
| `docs/REWRITE_SUMMARY.md:30-35` | `UNVERIFIED_PASS` | P1 | 15 suites claimed "verified suite-by-suite"; ids exist in HEAD registration (128 w2 rows + inline, max 228) but no per-suite logs in repo; `run_tests.log` absent. Honest half — "Final full-gate numbers… not verified here" — is accurate. | Attach/quote per-suite logs or downgrade to "edited, not re-run". |
| `docs/REWRITE_SUMMARY.md:258-264` vs HEAD pins | `MISSING_EVIDENCE_AT_PIN` | P1 | "Bug-encoding pins flipped with evidence cited at each pin". At HEAD: cap-as-level flips (`test_w9p2_locks.gd:81,90,117,120`, `test_w10_locks.gd:186`, `test_t10_gameplay.gd:279`) cite only "# W2 cap is ceiling" — no KF109/dump cite at pin. `test_interact_devices_wave4.gd` HEAD still pins Lv2 (:155) + stays-open (:164); `test_batch2…` HEAD still `Lv 2` (:349) — flips staged-only. Veil flips cite "audit 04", dropping prior KF057 cite. £0: `e2e_s2_loot.gd:228` label still "banks 0… keeps currency" at HEAD; `test_t02_state_lifecycle.gd:15` header still "banks 0". `test_w7s_loot_inventory` flip is quest slot-cost 1→3, not £0 — summary grouping misattributes. | Add KF109/KF104 cite (file+value) at each flipped pin per AGENTS rule 3; fix stale labels and the `test_w7s` grouping; commit staged interact/batch2 flips. |
| `game/tests/run_tests.gd` (HEAD diff :750) | `STEALTH_WEAKENING` | P1 | `exp_haze_lum >= FOG_HAZE_LUMA_FLOOR` → `>= 0.0` (always true for a Color luminance), no comment at hunk, not named in summary flip list L257-264. Near-field haze floor assertion silently deleted. | Restore a meaningful authored-luminance pin or document deletion + authored value at pin. |
| `game/tests/probe_den_spawn.gd`; `probe_den_ui.gd`; `probe_p1_beams.gd` (HEAD diffs) | `STEALTH_FLIP` | P2 | HEAD loosens S06 (`near==ledger∧prompt==LEDGER_PROMPT` → `can_reach∧(near==ledger∨deco)`), expands bare-verb exemptions to candelabra/wall-light, replaces bulb pin with `bulb_db_bound==1`. Commented in-code (audit 03/04) but absent from summary flip inventory L257-264. | List these three flips in REWRITE_SUMMARY with authored-anchor evidence. |
| `docs/REWRITE_SUMMARY.md:24-25,244-246` | `UNVERIFIED_PASS` | P2 | Suite135 (6 assertions), suite163 live-corpus claimed PASS; at HEAD `probe_w1c_void.gd` has no fails var/bare quit and `probe_abilities_census_276.gd` is vacuous literals (`ported.size()==11`, `58-11==47`) — rewrites staged-only (staged logic verified correct). No PASS log for either. | Commit staged probes; quote run output or mark PASS not verified. |
| `docs/REWRITE_SUMMARY.md:285` | `UNVERIFIED_COUNT` | P2 | "#445… 33 literals registered; st_port.json 59→92; census now 0 unrouted". Staged `st_port.json` diff is +361/−3 lines; no census log quoted. | Quote exact key counts (HEAD vs staged) + string-audit log line, or correct numbers. |
| `docs/FIDELITY_GAPS.md:924,1450` (STAGED) | `DANGLING_REF` | P2 | Staged repoint `HANDOFF_NEXT_AGENT.md §2/§3.3 → REWRITE_SUMMARY.md §2/§3.3`; REWRITE_SUMMARY has no numbered §2/§3.3. | Repoint to named headings or add anchors. |
| `docs/FIDELITY_GAPS.md:9-91,287-299` | `STALE_LEDGER` | P2 | Top section still pre-rewrite Wave-3 (base `00c1e58b`) with 72-gate sign-offs and ratchet 332/417/194; no rewrite section, no suite-96/t07/222-186 update. Summary L268 "README/FIDELITY_GAPS refs repointed" = only the 2 dangling lines above. | Add rewrite ledger entry with measured floors/suite-96 status, or state FIDELITY intentionally not updated. |
| `docs/REWRITE_SUMMARY.md:283` (#455) | `CLAIM_SCOPE` | P2 | "#455 Fixed locally (96 fail-closed, 9 bounded); CI --require-logs gap remains" — CI-gap half verified; "fixed locally" true only staged (see P0). Repo grep: #455 appears only in summary + `docs/audit_post_rewrite/_scope.md:176`; `INDEX.md:202` + `08_tests_gates_build.md:439` document the original fail-open. No other closure record. | Downgrade to "fixed in staged tree, pending commit" until HEAD contains `_exec_bounded` + suite-96 else-branch. |

**#285:** repo-wide grep — `FIDELITY_GAPS.md:672,714` (still open, 18/30 keyframes
unverifiable for capture-coverage, not code), sprint-wave3 plan (owner-only
non-goal), bughunt-evidence (untouched). REWRITE_SUMMARY never mentions #285;
KF104/KF109 JPEGs exist in `clean/` and are cited as flip evidence — consistent
with a coverage-scoped issue, but the summary Issue map (L275-289) omits it.
Fix: add #285 row "Open — coverage gap, KF104/109 subset now cited".

**#442:** summary "Open — blocks StateTree cutover" is honest and code-consistent
(`guard_ai.gd:5-8` PORT_DECISION header; `coverage.gd:256-260` no longer counts
`bound-port-fallback` as authored). No contradiction.

**Leaf D verified-clean claims:** £0 flips at HEAD with KF104 cite
(`test_w7s_loot_save.gd:182-189`, `e2e_s2_cleanout.gd:169-176`,
`test_t02_state_lifecycle.gd:544`, `e2e_tier4_scenarios.gd:429`);
`test_steam_parity_333.gd` `gross_ever_collected==2600` citing KF100→101;
veil numeric pin (`probe_render_t07` HEAD `horizon_falloff≈0.848437,
sky_radiance_scale=1.0, haze==0.0`); crimson binary-energy pin citing bytecode
refutation; dash fixture fix (no assertion weakened); suite-96/bounded/SKIP-flip
**logic staged** (reads correct — pending commit + run); #442 open; final-gate
disclaimer L33-35 accurate.

**Leaf D counts:** 26 test/gate claims checked; 11 verified-clean; 13
contradicted/stale/unverified at HEAD (5 of them staged-true-only). Rows above
as printed: 3×P0, 6×P1, 6×P2 (leaf's own tally line says 2×P0 — discrepancy
noted, rows govern).

**Leaf D NOT INSPECTED:** producer numeric claims beyond test legs; KF image
contents (existence only); unstaged gdstyle `run_tests.gd` semantics beyond
contamination note; FIDELITY historical sections pre-2026-12-08.

**RESOLVED (was "still pending" at deadline compile):** Leaves A–E all returned and are incorporated in closures below; FINAL closure supersedes this line.

## Leaf A closure — run_tests/probes/registration/E2E (HEAD-archive; SUPERSEDES counts + manifest row above)

Leaf A read committed HEAD via `git show HEAD:` / `git archive` extract, not the
dirty disk tree. **Exact HEAD counts:** 222 tracked `.gd` under `game/tests/`
(210 top-level + 10 `e2e/` + 2 `perf/`); 87 `probe_*.gd` (+ `game/probe_leak.gd`);
suite-table rows **128 unique paths, 0 dupes** (identical at base); `OS.execute`
sites 10 in `run_tests.gd` launching **134 children — 33 unbounded early + 101
bounded w2**; E2E `.gd` = 10. **Gate manifest at HEAD: `tracked=222
reachable=185 retired=38 orphans=0` but FAIL** (stale entry, row F10 below) —
superseding the deadline section's "reachable=186 retired=36" recount, which
described the staged tree. Every child site in `run_tests.gd` checks exit code
AND marker (verified :7305,7972,8005,8032,8059,8102,8140,8154,8185,8323) — the
weakness is marker *content*, not exit handling. No `.skip(` / `assert(true`
anywhere in tracked tests at HEAD; registration rows unchanged base→HEAD (the
76-line `run_tests.gd` diff touches no row — no suite silently dropped).

| Location (HEAD) | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `game/tests/t08_material_checks.gd:61-81` + `run_tests.gd:7832-7856,8652` | `BAD_TEST_OR_GATE` | P1 | #455 core at HEAD: `producer_data_current()` false → SKIP print + return; consumer passes `_repo_json(...)` null → `{}` → SKIP path → empty problems → `PASS: 96`. Missing/stale data passes. Unchanged base→HEAD. (Independently confirms Leaf D P0.) | Append problems entry on missing/stale `materials.json`; PASS 96 only when `producer_data_current(db)` true. |
| `game/tests/run_tests.gd:7302,7969,7997,8024,8051,8094,8132,8149,8183` vs `:8304-8324` | `BAD_TEST_OR_GATE` | P1 | Only w2 table (101 rows) wraps `timeout 180`; 9 bare sites launch 33 early children unbounded — a child that never `quit()`s hangs `make test` forever, the exact failure the `:4-9` header comment describes while claiming a bound for "every registered child suite". Also `:8186` mislabels a failure `FAIL: 127`, colliding with suite 127. | Route every site through the bounded argv; treat 124 as TIMEOUT uniformly; fix the 127 label. |
| `game/tests/run_tests.gd:8204` + `probe_w1c_void.gd:43-62` | `STUB_OR_NOOP` | P1 | Suite 135 is a stub: probe has no `fails` var/assertion, prints sample lines (marker prints even when `e == null`), ends bare `quit()` exit 0. Broken atmosphere path still PASSes and counts toward PASS floors; sits in the non-strict band so no `fails=0` ever required. | Real assertions with `fails=` in marker, or remove suite 135 from counted table (explicit diagnostic). |
| `game/tests/probe_door_leaves.gd:16-38` + `run_tests.gd:8203` | `BAD_TEST_OR_GATE` | P2 | Waits <2000 frames then proceeds **regardless**; if mission failed to spawn, `doors` empty → `orphan=0` → `DOOR_LEAVES: orphan_doors=0 total=0` + unconditional `quit(0)`. Suite 134 marker passes vacuously on a dead mission. | Fail (`fails=1`, `quit(1)`) when `doors.is_empty()` or `orphan > 0`. |
| `game/tests/run_tests.gd:8317-8322` | `BAD_TEST_OR_GATE` | P2 | Id-banded strictness: strict only for `(154..160) or (162..181) or >=186`; 31/101 w2 rows marker-only (incl. 133/134/135, `…checks=` without `fails=` at 139/143/184). Hole = marker-then-exit-0-with-internal-failures. Early tables same shape (119 `GREEN`, 120, 101–105). | Require PASS + `fails=0` + exit 0 for all child suites; delete id bands. |
| `game/tests/run_tests.gd:8209-8210` | `BAD_TEST_OR_GATE` | P2 | Exact-count markers pin counts as literals: `checks=15 fails=0` (141), `checks=6 fails=0` (142) — one legitimate added check turns the suite red. | Prefix/regex markers (`checks=[0-9]+ fails=0`); floors pin counts. |
| `game/tests/e2e/e2e_helpers.gd:625-676` + `e2e_tier1_features.gd:1971-1994` | `BAD_TEST_OR_GATE` | P2 | `suite_ratchet_stats()` reads "committed evidence log" at `docs/reports/logs/final/run_tests.log` — **gitignored** (`.gitignore:47`; `ls-tree HEAD` empty there). Fresh clone: `log_present=false`, log half guarded away, T1-22-A passes on markers+floor alone. Present log = stale disk file, no HEAD binding. Frozen trivia floors: `markers < 38` (:658), `max_marker < 120` (:660) vs live 128 rows / max id 228. | Bind log to HEAD (`head=` equality) or drop log half for `check_gate_ratchet.py --require-logs`; raise 38/120 floors. |
| `game/tests/probe_lock_inventory.gd:112-113` | `BAD_TEST_OR_GATE` | P2 | Extract absent → `SKIP` print + `quit(0)` with zero checks run. Final-gate probe; missing gating data as pass. Unchanged at HEAD despite staged summary flip claim. | `quit(1)` / failure entry when dump absent. |
| `game/tests/probe_p1_safe.gd:71-72,287-289,313-514` | `BAD_TEST_OR_GATE` | P2 | `_skip()` only counts/prints; verdict `quit(0 if fails==0)` — `skips` never affects exit. Missing BP extracts / sublevel JSONs PASS unenforced; runner marker doesn't include `skips=`. | Fail when `skips > 0` for gating inputs; pin `skips=0`. |
| `game/tests/probe_auto_exposure.gd:81,136,437,509-515` | `BAD_TEST_OR_GATE` | P2 | Three `PENDING:` early-returns skip whole blocks without `_check`; `_finish()` quits 0 on `fails==0`. Suite 123 marker `AEM_PROBE: fails=0` passes with up to 3 blocks unenforced. Header honestly discloses; disclosure ≠ fail-closed. | Count PENDING as failure in gated runs; `--allow-pending` only as diagnostic flag. |
| `build/qa/retired_tests.txt:32` | `TECH_DEBT` | P2 | Entry for `probe_t08_red.gd` remains but HEAD `18d721b8` deleted that file (+`.uid`). `gate_manifest.py` on HEAD archive: **FAIL** `stale entry … does not exist` (222/185/38/0). Manifest gate red at HEAD until entry removed. (Trap file deletion itself is good.) | Delete the retire line in the deletion commit (process fix). |
| `game/tests/probe_statetree_shadow.gd:2,106-129` | `BAD_TEST_OR_GATE` | P2 | Header "(not a gate)" but it is final gate `probe_statetree_shadow` (`run_final_gates.sh:464-467`). Only assertion: `fails+=1` when no shadow runner; all trace/coverage lines printed, never asserted — `PROBE PASS fails=0` fires for any trace garbage. | Assert visited/transitions/coverage floors (suite 110 pattern); fix header. |
| `game/tests/test_review_baker.gd:150` + `test_shaders_wave2.gd:167` (+ retired `test_review_core_bake.gd:57`) | `BAD_TEST_OR_GATE` | P2 | Nested unbounded children one level down (baker launches nested Godot; shaders suite launches `probe_npr.gd` — checks real, launch unbounded). `probe_npr.gd` reachable only transitively. Supersedes deadline section's same rows: at HEAD the baker is *itself* launched unbounded (suite 83), so no parent bound exists either. | Wrap nested launches in `timeout`; register `probe_npr.gd` directly or document transitive link. |
| `game/tests/probe_safe_dressing.gd:2,7` | `TECH_DEBT` | P3 | Header claims "deliberately unregistered / nothing registered" but it is final gate `probe_safe_dressing` (`run_final_gates.sh:409-412`). Assertions real (26 checks); header lies — maintainer could gut a live gate. | Update header to name the gate. |
| `game/tests/e2e/e2e_tier4_scenarios.gd:429,443` | `BAD_TEST_OR_GATE` | P3 | KF104 flip: `no_currency = currency > before_currency`, still reported as `no_currency_bank=`. Any positive bank passes (stash-only partial bank would too); exactness only in `e2e_s2_*`. | Rename `banked_haul`; pin exact `before + score + stashed`. |
| `game/tests/e2e/run_e2e_tests.gd:27-154` | `BAD_TEST_OR_GATE` | P3 | No runner watchdog; tiers awaited sequentially; invoked via `flock … godot` in `run_final_gates.sh:581,588,596` — flock has no timeout, an idling tier hangs the gate. Per-file timers exist in some probes, not runner-guaranteed. | Runner watchdog (timer → `SUMMARY fails=1 TIMEOUT` + `quit(1)`) or wrap invocations in `timeout`. |
| `game/tests/run_tests.gd:750,726` | `BAD_TEST_OR_GATE` | P3 | Vacuous conjunct `exp_haze_lum >= 0.0` (floor is `0.0` at `weather_profile.gd:107`) — dead weight, block still bites via other pins. Moon expectation reads production constants (drift-together risk) vs authored literals. (Corroborates Leaf D's P1 haze row; Leaf A downgrades to P3 as dead-weight-not-fail-open — both recorded.) | Delete `>= 0.0` conjunct; pin moon bounds as literals with citation. |
| `game/tests/run_tests.gd:30-57` | `BAD_TEST_OR_GATE` | P3 | `--spider-only` shortcut has its own `SUMMARY:` + `PASS:` lines, documented thermal shortcut, not in `make test` — easily mistaken for a gate pass in handoff prose. | Rename to `SPIDER-ONLY SUMMARY:`. |
| `game/tests/e2e/e2e_p2_parity.gd:77-112` | `BAD_TEST_OR_GATE` | P3 | `expected_fail`/`expected_delta`/`fixed` machinery retained, all pinned exact-zero; dead recording paths invite future weakening. Tier sound (`unexpected_fail=0`). | Delete expected-fail recording paths. |

**Leaf A verified-clean:** registration integrity base→HEAD (128 rows, no dupes,
no dropped suites); exit-code+marker checked at every launch site; flipped pins
carry evidence in-diff (£0→KF104 exact pins `banked==1500`/`currency==1623`,
cap→level-1 "cap is ceiling, W2", turret colours to bytecode values with
refutation comment, Moth `astral_gone` absence pin) — not silent weakening;
E2E boot/tier-load fail-closed (helpers/bootProblems/tier-null → `quit(1)`,
missing data = FAIL — unlike F2/F9 above); T1-22-E single sanctioned skip
honestly accounted and machine-verified by suite 181; `probe_t08_red.gd`
inverted-verdict trap deleted at HEAD; `gate_manifest.py` logic fail-closed
(HEAD failure is stale *data*, F10).

**Leaf A counts:** findings 4×P1, 9×P2, 6×P3 (rows as printed). Runtime
pass/fail of any suite at HEAD: **not verified** (no execution).

**Leaf A NOT INSPECTED:** bodies of ~120 `test_*.gd` beyond registration/verdict
shapes + diff hunks; probe bodies beyond headers/verdict/skip lines (full reads:
w1c_void, door_leaves, statetree_shadow verdict, fairy_fail_radius verdict,
skip sections of lock_inventory/p1_safe/auto_exposure); staged/dirty tree
entirely (fixes there **not credited**); `run_final_gates.sh` `gate_marker`
internals; E2E tiers 2/3 bodies beyond diffs.

**RESOLVED (was "still pending"): Leaves B/C/E — see FINAL closure.**

## Leaf C closure — ratchet/baseline floors (committed HEAD; UPGRADES deadline devices row)

Leaf C audited committed HEAD only (3 commits: `eb4d2b0f`, `8dffef08`,
`18d721b8`), WT-only state flagged separately. **Supersedes/enriches two
deadline rows:** (1) the devices P2 "corroborated value" row in the findings
table is **upgraded to P1** below — the value is corroborated but the change is
unattested and drops an invariant; (2) "gate_ratchet.json no diff → no floor
lowered" is true but incomplete: unchanged floors are now **unsatisfiable at
HEAD** (`sh_files` 62 > 61 tracked `.sh`; `retired` 38 > 37 live). "Not
lowered" ≠ "satisfiable".

| Location (HEAD) | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `tools/audit_baseline.json:17-19` + `eb4d2b0f`; `tools/manifest_audit.py:987-988,1005-1014` | `BAD_TEST_OR_GATE` | P1 | Devices census 4118→2095 / 21→14 / 4118→2376 in one commit, justified only by code comments. Generated `devices_runtime.json` is gitignored → halved census unverifiable from git. Invariant weakened: base family-sum == total (4118==4118); HEAD sum **2376 ≠ total 2095** (excess 281) and `_check_devices` now asserts only `total==2095 ∧ family_count>0` — the `sum==total` check is gone. | Re-derive census from producer (regenerate + refresh with attestation); restore sum-vs-total invariant or document 281-overlap semantics in `stats`. |
| `tools/audit_baseline.json` (HEAD `written_utc=2026-12-08T11:21:57Z`); `tools/audit_baseline.attestation.jsonl` | `BAD_TEST_OR_GATE` | P1 | `eb4d2b0f` changed 8 baseline leaves, appended **no `refresh_log` entry**, did not advance `written_utc`, left attestation byte-identical (diff empty; 21 lines both revs). Every prior change in the file's own `refresh_log` (20 entries) records reason+timestamp. WT file has entries through 2026-12-09 but uncommitted — at HEAD the change is unattested. | Regenerate via refresh path so `written_utc`/`refresh_log`/attestation move in the same commit; checker rule fails when content leaves change without a refresh entry. |
| `tools/gate_ratchet.json:124` (`literal_greps.sh_files=62`) vs HEAD tree | `BAD_TEST_OR_GATE` | P1 | Floor unchanged but HEAD fell **below** it: tracked `*.sh` = **61 at HEAD** (base 63; measurement commit 62). Cause committed: `18d721b8` deleted `run_p0a_gates.sh`+`run_p0b_gates.sh` (−2), `eb4d2b0f` added `ablate_foyer.sh` (+1). `check_literal_greps.py:377` counts `git ls-files "*.sh"` (=61 clean HEAD); ratchet pins `sh_files` as minimum 62 (`check_gate_ratchet.py:541-555`) → any `--require-logs` run at HEAD fails. Invisible in CI due to log-skip below. | Restore one tracked `.sh` or lower floor 62→61 in a dedicated re-baseline commit citing the orphan deletions; reflog the measurement. |
| `tools/check_gate_ratchet.py:1463-1464,1648-1655,1703-1706` + `Makefile:226` + `.github/workflows/sonar.yml:93-97,118` | `BAD_TEST_OR_GATE` | P1 | Corroborates deadline CI row with exact mechanism (pre-existing, unchanged in window): `has_logs = log_dir.is_dir() and any(glob("*.log"))`; `verify_logs = require_logs or generating_poststamp or has_logs`. Fresh clone → `verify_logs=False`, log loops skipped (`:1485,1537`), prints `SKIP: local gate logs absent…` yet exits 0 `GATE_RATCHET: PASS`. Both CI entries omit `--require-logs`; local runner requires it (`run_final_gates.sh:1155`). Nuance: if *any* `*.log` exists, `verify_logs` flips true and missing bound logs fail (`:1495-1499`) — hole is specifically the clean-clone case CI always hits. | Committed content-addressed evidence bundle verified in CI, or self-hosted `workflow_dispatch` job; at minimum print `SKIP` ≠ `PASS` in job summary. |
| `build/qa/retired_tests.txt:32` vs `18d721b8` | `BAD_TEST_OR_GATE` | P2 | Corroborates Leaf A row + ratchet consequence: deleted `probe_t08_red.gd` (89 lines), retire entry remains; live retired-existing = **37 < ratchet `gate_manifest.retired=38` floor** (`gate_ratchet.json:118`, minimums pin). Hidden by log-skip. | Remove the retired line (or restore file); re-baseline `retired` only with measured evidence. |
| `tools/gate_ratchet.json:321` (`measured_on=865c2cfe…`) | `TECH_DEBT` | P2 | Floors pinned to commit **not in HEAD's history** (`865c2cfe` on `origin/feat/sprint-wave-3`; merge-base with HEAD = `00c1e58b`, ancestor of neither). At measurement commit floors matched exactly (`.gd`=361/tests=222/`.sh`=62); at HEAD `.gd`=**368** (+7) while `compile.checked` still 361 — passes by `>=` but 7 new scripts could vanish silently. `run_tests.passes=444` less stale (128 rows / 145 PASS prints identical base vs HEAD) but never re-measured on this branch. | Re-run serial suite on HEAD; re-baseline upward; set `measured_on` to an ancestor of HEAD. |
| `tools/check_gate_ratchet.py:970-972,1014-1016,1026` | `TECH_DEBT` | P3 | Seven runner gates bind to empty tuples (`probe_safe_dressing`, `probe_turret_120_122`, `probe_turret_tracking`, `test_check_nav_census`, `test_analyze_counts`, `test_e2e_errscan_min_tamper`, `gate_ratchet` static) — counts never ratchet-pinned, exit-marker only when logs exist. Unchanged base→HEAD; "72/72 bound" overstates numeric coverage. | Numeric patterns for the six marker gates, or document exit-code-only by design. |

**Leaf C verified-clean:** `tools/gate_ratchet.json` **0 of 204 flattened
leaves changed** base→HEAD (58 gates / 131 numeric floors / 68 evidence; 0
lowered, 0 raised); runner bindings intact — **72 gates at both revs**,
`EXPECTED_RUNNER_GATE_COUNT=72` matches, deleted p0a/p0b were never
final-runner gates; all 58 ratchet gates have evidence entries;
`check_gate_ratchet.py` + `poststamp_gate_ratchet.sh` unchanged and WT==HEAD,
with anti-forgery depth (canary-gated poststamp, stamp coherence, unconditional
binding-name + exact-zero enforcement even logless — CI fails on deleted
evidence *names*, never on log *content*); `audit_baseline.json` outside the
devices hunk unchanged (30 content + 8 coverage numeric identical); #285 has
no ratchet dependency.

**Leaf C counts:** `gate_ratchet.json` 204 leaves / 0 changed; `audit_baseline.json`
403 leaves / 8 changed (3 content lowered — the devices relocation);
checker+poststamp 0 changed. Findings as printed: **4×P1, 2×P2, 1×P3**
(CI-skip row is pre-existing `#455` corroboration, not a rewrite regression).

**Leaf C NOT INSPECTED:** gitignored generated outputs (`devices_runtime.json`
stats — halving not re-derivable from git; no producer/gate run per brief);
`LOG_GATES`/`PROBE_GATES` patterns beyond literal_greps/gate_manifest/e2e_errscan
specs; attestation contents beyond line counts + empty diff; WT-staged
`run_final_gates.sh` changes.

**Leaves B/E: resolved in FINAL closure below; pending marker removed.**

## FINAL closure — Leaf B (build/qa) + Depth-1 Leaf-E reads (export/CI/lock/stamp); migration RECONCILED

Basis: HEAD `18d721b8`, base `db3ee7f2`. `git diff db3ee7f2..HEAD -- build/qa/
Makefile` = only the 2 deletions (740 lines); **Makefile byte-identical to
base**; `.github/`, `tools/godot_locked.sh`, `game/export_presets.cfg` also
unchanged base→HEAD. 47 tracked `build/qa/*.sh` at HEAD (8,148 lines);
`run_final_gates.sh` HEAD 1,166 lines, 72 gate declarations =
`EXPECTED_GATES=72` (`:197`, assert `:1159-1160`). Leaf B full-read
`gate_manifest.py` (281 lines) + Makefile (407 lines); Depth-1 independently
read runner lock block, `e2e_310_marker.sh`, `export_stamp.sh` verify,
`godot_locked.sh`, all 5 workflows, Makefile gate targets this turn.

**Migration reconciliation (candidate GATE_CONSOLIDATION row):** Wave-2
`_wave2_parsers_gates.md §6` (Leaf B enumeration, lead spot-confirmed) proves:
p0a 28 names — 27 exact in final-72 + `perf_guard→perf_guard_contract` rename;
p0b 40 names — 39 exact + same rename; sole intentional change
`cream_red_proof` (expected-fail) → GREEN `test_w10a2_cream`. **Migration
CONFIRMED complete, no coverage loss.** The deadline P2 row above is therefore
**REFUTED as "unverified loss" and retained only as hygiene**: deletion rode
`18d721b8`'s unrelated 20-file commit, and HEAD header
`run_final_gates.sh:10-12` still falsely claims both runners "stay committed";
stale refs at `docs/FIDELITY_GAPS.md:508,1378`. (Depth-1's own `db3ee7f2:`
name-grep this turn was cruder — 33/50 raw hits incl. non-gate tokens — and is
superseded by Leaf B's enumeration.)

| Location (HEAD) | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `build/qa/retired_tests.txt:32` | `BAD_TEST_OR_GATE` | P1 | Stale `probe_t08_red.gd` entry; file deleted in `18d721b8`; `gate_manifest.py:249-253` fails stale entries → gate 0 (`run_final_gates.sh:314`) cannot PASS at HEAD. Elevates Leaf A/C rows: manifest FAIL is also a **ratchet-floor** failure (`retired` 37 live < floor 38). | Remove entry; re-verify counts. |
| `.github/workflows/sonar.yml:97` vs `run_final_gates.sh` qa_gate_ratchet `--require-logs` | `BAD_TEST_OR_GATE` | P1 | CI runs ratchet without `--require-logs` on logless clone → all log-content checks skipped; workflow documents local-only Godot gates itself. A PR breaking every Godot gate is CI-green. Pre-existing, unchanged; #455 records it open. (Corroborates Leaf C P1 mechanism.) | Decision record + CI-visible evidence bundle or self-hosted dispatch job. |
| `build/qa/run_final_gates.sh` staged `:427-430,197` | `BAD_TEST_OR_GATE` | P1 (staged) | Staged tree adds `probe_render_t07` → 73 gates vs `EXPECTED_GATES=72` + ratchet `EXPECTED_RUNNER_GATE_COUNT=72` → runner `exit 6` at staged `:1167-1168` even if all pass; plus 17 literal-regex marker sites (Leaf D P0, Wave-2 §2e lead-verified). Do not commit staged tree as-is. | Fix markers + bump counts to 73 together with ratchet re-baseline; run serial suite staged. |
| `build/qa/run_final_gates.sh:321-328,343…` (49× `flock tools/godot`) | `BAD_TEST_OR_GATE` | P2 | Only `probe_den_ui` launch is time-bounded (`timeout 300 :444`); 49 `flock "$LOCK" tools/godot` invocations have no `timeout` — one hung child hangs the serial runner forever; lock itself unbounded. Bounded shape exists in-tree (`run_wave2_probes.sh:75`, `nav_runtime_probe.sh:45`). Depth-1 grep confirms. | Wrap every launch `timeout <n> flock …`; 124 = fail. |
| `Makefile:191-192` vs `tools/gate_ratchet.json` `string_audit` (routed=373/authored=271/invented=104) | `BAD_TEST_OR_GATE` | P2 | `string-audit` enforces `--min-routed 306 --min-authored 195 --max-invented 112`; `make audit`/`check-fast` pass 67/76-row regressions the ratchet would catch. Makefile unchanged vs base — floors never raised in step. Leaf B; Depth-1 confirms Makefile side `:191-192` verbatim. | Raise Makefile args to 373/271/104 or generate from ratchet JSON. (Ratchet-floor provenance caveat: Wave-2 §6 notes an earlier 397→373 pick-up predating this window — floor values as of HEAD are what count here.) |
| `build/qa/capture_landscape.sh:105,110`; `capture_lighting.sh:105,110`; `walk_step.sh:70-75` | `BAD_TEST_OR_GATE` | P2 | `import -window root "$OUT"` unchecked; script ends `grep … \|\| true` / `echo` → exit 0 even if capture failed / no PNG. Manual orphans, not wired gates. | Check `$OUT` non-empty + import status; exit non-zero on missing capture. |
| `build/qa/capture_e2e_parity.sh:36-38,41-42,79-94` | `BAD_TEST_OR_GATE` | P2 | Xvfb/display `:99` shared by 7 scripts, no `timeout`, no shared flock; `grep -c \|\| true` counts degrade to empty on missing log → `[ -ne 0 ]` errors-false; default run prints `PARITY_FAIL` but exits 0 unless `--strict`. | Fail closed on missing/empty `$LOG`; gate `PARITY_FAILS` unconditionally. (`\|\| true` on `grep -c` itself is the benign counter idiom — flagged only for the missing-log degradation.) |
| `build/qa/capture_mp_only.sh:14-16`; `capture_track_c.sh:23-25`; `capture_vf.sh:25-27`; `capture_zipwire_hang.sh:56-59`; `run_vulkan_tests.sh:26-28`; `run_vulkan_vf_test.sh:26-28`; `session_start.sh:22-24` | `BAD_TEST_OR_GATE` | P2 | Same family: Xvfb/Vulkan launches, no `timeout`, no shared flock, fixed displays, `pkill -f "Xvfb :NN"` + `sleep 1` — hung capture hangs forever; concurrent helpers kill each other's Xvfb. Hardened shape exists in-tree (`w9_capture.sh:77`, `p0b_capture.sh:390`). | Adopt `flock "$LOCK" timeout … xvfb-run` argv form. |
| `build/qa/session_start.sh:14-15,37,44`; `session_stop.sh:53-54` | `BAD_TEST_OR_GATE` | P2 | `session_start` patches tracked `game/project.godot` autostart with **no EXIT trap** — failure exits leave tree edited + game running, backup never restored. `session_stop:53` `cp` unchecked yet echoes "restored". | EXIT trap restoring backup; check `cp` rc. |
| `build/qa/nav_runtime_probe.sh:37-42` | `BAD_TEST_OR_GATE` | P2 | Legacy `census_version=1` → `NAV_CENSUS: PENDING`, gate passes on Godot probe alone. SKIP-with-PASS family. Lock+timeout correct (`:45`). | FAIL or explicit ratchet-counted waiver when v2 recompute expected but absent. |
| `build/qa/run_wave2_probes.sh:56-57` | `BAD_TEST_OR_GATE` | P2 | Rows `probe_door_leaves.gd\|orphan_doors=0`, `probe_w1c_void.gd\|W1C_VOID_SAMPLE` — marker-only verdicts, both probes exit-unconditional at HEAD (wrapper exit+marker check `:79` is exemplary). Corroborates Leaf A F4/F6. | Real asserts + `fails=0` markers (staged w1c work not at HEAD). |
| `build/qa/test_gamma74_evidence_failclosed.sh:17-18` | `BAD_TEST_OR_GATE` | P2 | Header admits wiring "intentionally left to the integrator"; 0 refs in runner/Makefile/workflows at HEAD — sound fail-closed test that **never runs in any gate**. | Wire as final gate (count+ratchet together) or delete/merge. |
| `build/qa/run_final_gates.sh:564-566` | `BAD_TEST_OR_GATE` | P2 | `probe_leak` gate greps only `"PROBE start"` — runner PASSes on start+exit 0; teeth live only in ratchet checker. | Terminal `PROBE_LEAK PASS/FAIL` printed by probe; grep that. |
| `build/qa/run_final_gates.sh:344,353,…` (~24 sites) | `BAD_TEST_OR_GATE` | P2 | ~24 exact-count literal markers at HEAD (e.g. `P1_SAFE checks=99`, `DEN_UI checks=15` — body already drifted per Leaf D) while compile/nav use regexes. Adding one check churns runner+ratchet. Note tension: exact markers were deliberate anti-shrink pins; conversion must land *with* ratchet re-floor (Leaf D staged conversion did neither correctly). | Convert to `gate_marker_re` `checks=[0-9]+` **and** re-pin floors — together. |
| `build/qa/measure_fps.sh:11`; `measure_fps_focus.sh:10,12-20` | `TECH_DEBT` | P2/P3 | Hardcoded `/run/user/1000/xauth_…`, `WAYLAND_DISPLAY=wayland-1` (one machine/login); focus subshell shares `$LOG`; neither verifies export stamp before measuring. | Derive runtime/xauth from env; verify stamp or label unverified. |
| `build/qa/run_final_gates.sh:10-12` | `TECH_DEBT` | P3 | Header claims p0a/p0b "stay committed" — deleted at HEAD. | Past-tense reword. |
| `build/qa/run_final_gates.sh:600`; `e2e_errscan.sh:64-65` | `TECH_DEBT` | P3 | Stale ceiling comments (`e2e 33… minima 31/0/5`) vs live pins `CEILING e2e=26/e2e_a2=2/run_tests=8` (`e2e_errscan.sh:111`), floors 24/0/5 (`:185-187`). | Update comments to 26/2/8, 24/0/5. |
| `Makefile:310-314` | `TECH_DEBT` | P3 | `check-fast` = compile+test+audit+port-copy-check only; omits `gate-ratchet` (`:223-226`) and `test-producers` (`:294-295`) that AGENTS daily DoD names — name overclaims. | Add both targets or rename sub-gate. Depth-1 confirms `:310-314` verbatim. |
| `build/qa/run_perf_matrix.sh:78,390-405` | `TECH_DEBT` | P3 | Own `.perf_matrix.lock` fd-9 is a second lock domain not excluding shared `tat2-godot.lock` (mitigated by `pgrep` checks `:399-405`); `set -u` at line 78 behind 77 comment lines. Guards fail-closed (`:873-887,962-977`). | `set -uo pipefail` at line 2; take shared lock or document split. |
| `build/qa/p0b_live_capture.sh:567-576,676`; `pixel_stats*.sh`; `ablate_foyer.sh:10,34-38`; `run_vulkan_tests.sh:35-41` | `BAD_TEST_OR_GATE` | P3 | `verify` only *warns* on non-gbrp/60fps/1440p then prints `P0B_LIVE_VERIFY PASS`; pixel tables: no PNG existence checks, exit = last printf (0); ablate: 6×900 s, no flock, `pkill Xvfb :97`; vulkan error greps display-only (verdict = suite exit, sound). All manual/orphan. | Fail on the three deviations or print `RECORDED`; existence-check inputs; dedupe vulkan scripts. |

**Leaf B / Depth-1 verified-clean:**
- `gate_manifest.py` logic fail-closed (comment-stripping, `..`/absolute
  rejection `:111-142`, stale/reachable-retired/orphan fails `:249-265`) —
  HEAD breakage is stale *data*, not code.
- `run_final_gates.sh` lock discipline (Depth-1 full read `:85-200`):
  separate `${LOCK}.runner` fd-9 non-blocking (`:112-121`), refuse-if-held
  (`:179-183`), symlink/non-regular refusals for OUT/lock/outputs, no
  outer-flock deadlock; self-locking scripts invoked bare. **No `set -e`**
  — but per-gate verdict accumulation + explicit exits make this the
  deliberate runner pattern, not an oversight (Leaf B concurs).
- `e2e_errscan.sh` core (ceilings/floors, symlink refusal, truncation
  footer checks, `grep-exit≠1` fails); `e2e_310_marker.sh` (guarded
  re-source, missing-log return 2 → caller fails closed, Depth-1 read);
  `export_stamp.sh` verify **fail-closed** (missing stamp/binary exit 5,
  stale 3, mismatch 4, `:164-208` — Depth-1 read) — `linux-stamp-verify`
  cannot PASS on a missing stamp. `linux-build` fails closed on missing
  `niagara_overrides.json` (`Makefile:374`) and writes stamp after export
  (`:376`).
- `tools/godot_locked.sh` (Depth-1 full read): `set -euo pipefail`,
  symlink/non-regular lock refusal, `WAIT_SECS` validated numeric,
  `flock -w` bounded wait (300s default) — **no deadlock, no bypass**.
- Workflows (Depth-1 read all 5): every `uses:` pinned to a full commit SHA
  (reusables `@8cce3bf…`, actions `@11d5960…/70bad23…/a26af69…`, python
  pinned `3.11.18`); `sonar.yml:94-107` hosted checks = py_compile +
  content-overrides + ratchet, plus an honest "local-only gates" explainer
  step. Divergence is the **documented** #455 gap (P1 row), not hidden:
  no `continue-on-error`, no `|| true` verdict suppression in any workflow.
- `export_presets.cfg` unchanged base→HEAD, no `#` comments, `exclude_filter`
  present (deadline row stands).
- `runtime_smoke.sh`/`runtime_smoke_scan.sh`: integer allowlist before lock,
  `timeout` argv, exit-124-only handling, over-subtraction fails closed.
- `p0b_capture.sh`/`p0b_route.sh`/`route_driver.sh`: whole-string validation,
  fd-9/argv flock only around Godot, scaled timeouts, fail-closed publish.
- Makefile gate chain fail-closed (`audit:157-158 --require-usmap`,
  Alphabet `test-producers` loop `:294-295` exits on first failure, no
  `|| true` anywhere). `set -u`-only manual capture scripts are the
  documented manual-orphan pattern (no `set -e` needed where every verdict
  path exits explicitly — Leaf B spot-verified per script).

**Leaf B NOT INSPECTED:** `build/qa/*.gd` bodies, `*.py` helpers beyond
`gate_manifest.py`; `check_gate_ratchet.py` body beyond count bindings;
workflows beyond `sonar.yml` ratchet binding (Depth-1 now covers all 5
`uses:`/steps at grep level); untracked WT files excluded; staged changes
outside `build/qa/` not audited by Leaf B. **Nothing executed** — all
"passes today" claims remain **not verified**.

## Final counts (this file, all closures; rows govern over tallies)

- Deadline Depth-1: **0×P0, 0×P1, 5×P2** (working-tree basis — **superseded**).
- Leaf D (HEAD/staged-aware): 3×P0, 6×P1, 6×P2 rows.
- Leaf A (HEAD): 4×P1, 9×P2, 6×P3 rows (overlaps Leaf D on suite-96/launches/
  skips — same defects, split differently; union, not sum).
- Leaf C (HEAD floors): 4×P1, 2×P2, 1×P3 rows (CI-skip + devices + sh_files
  floors; overlaps D's STALE_RATCHET).
- FINAL/Leaf B: P1 ×3 rows (stale retire entry — also A/C; CI ratchet — also
  C; staged 73-gate count break — extension of D's P0), P2 ×9 distinct new
  rows (runner unbounded launches, Makefile string-audit floors, capture
  family ×4, nav PENDING, wave2 marker-only, gamma74 unwired, probe_leak
  marker, exact-count markers), P3 ×5.
- **Union verdict (counted once per distinct defect at committed HEAD,
  staged tagged): P0 = 3 · P1 = 8 · P2 = 14 · P3 = 9.** Wave-2 lead's corrected
  tally for 01+08 (`_wave2_parsers_gates.md §4`: 08 = 3/7/8/0) predates Leaf
  A's splits and this FINAL P2 batch; reconcile there if totals are re-issued.
- **Domain-08 sign-off BLOCKED at HEAD** on: broken preloads (D-P0),
  false-at-HEAD summary claims (D-P0), staged runner self-break (D-P0/B-P1),
  manifest+ratchet floors unsatisfiable (A/C/B), unattested devices baseline
  (C-P1). All five leaves returned; **no pending markers remain**.

## Leaf E closure — export presets / CI parity / lock / stamp (HEAD; diff base→HEAD empty over scope)

Leaf E confirms the FINAL-closure Depth-1 reads (`export_presets.cfg` clean,
all 8 real workflow `uses:` SHA-pinned, `godot_locked.sh` sound, stamp verify
fail-closed) and adds 4 new rows + extends the CI-divergence P1. Guard path
correction: export-preset guard lives at `build/qa/check_export_presets.gd`,
not `tools/`.

| Location (HEAD) | Tag | Sev | Evidence | Fix |
|---|---|---|---|---|
| `.github/workflows/sonar.yml:79-119` vs `Makefile:310-314,223-226,157-158` | `BAD_TEST_OR_GATE` | P1 | **No workflow runs `check-fast`/`test`/`audit`/`port-copy-check`/`test-producers`/export guard.** CI `gdscript-ratchet` = `py_compile` + `check_content_overrides --table-only` + logless ratchet only; the "local-only gates" step merely `echo`s the commands. Extends the FINAL CI P1 from "log evidence skipped" to "Godot/audit coverage absent from CI entirely" (same structural decision, documented in-workflow — not hidden divergence). | Required self-hosted job running compile+test+audit+port-copy (+export guard), or explicit structural-only decision record. |
| `Makefile:310-314,372-376` | `BAD_TEST_OR_GATE` | P2 | Export-preset guard runs only inside `run_final_gates.sh:1131-1144` — never in `check-fast`, never before `linux-build`'s export. A `#`-comment regression (the documented ConfigFile trap) passes both daily targets undetected. Guard itself is strong (`build/qa/check_export_presets.gd`: exact-token parse, 9 sabotage self-tests incl. leading-`#`, ratchet+runner bound — Leaf E read). | `check-export-presets` Make target called from `check-fast` and pre-export in `linux-build`. |
| `build/qa/export_stamp.sh:73-94` + `game/export_presets.cfg:24` (`embed_pck=false`) | `BAD_TEST_OR_GATE` | P2 | `write` infers `EMBEDDED=1` whenever `${BINARY}.pck` is absent instead of reading the preset — contradicting its own `:73-75` comment ("a missing PCK is never silently treated as fine"); `verify` then checks binary only. A non-embedded export missing its PCK stamps as embedded. (Depth-1 read `:74-82` noted the comment/code tension; Leaf E pins the mechanism.) | Derive `EMBEDDED` from preset; `die`/verify-fail when `embed_pck=false` and PCK missing. |
| `Makefile:379-380` + `build/qa/export_stamp.sh:29,205-208` | `BAD_TEST_OR_GATE` | P2 | `linux-stamp-verify` never passes `--require-clean` → exit 0 on a stamp recorded `git_dirty=true`. (Perf matrix re-checks dirty separately, `run_perf_matrix.sh:338-343`.) | Pass `--require-clean` in target, or document plain verify as match-only. |
| `.github/workflows/code-quality.yml:23-25`; `dead-code-and-deps.yml:30-34` | `BAD_TEST_OR_GATE` | P2 | Both reusable calls pass `blocking: false` — findings cannot fail CI (dead-code header admits "caller stays advisory"). | `blocking: true` once baselines clean. |
| `.github/workflows/sonar.yml:36,59-77` | `BAD_TEST_OR_GATE` | P2 | Absent `SONAR_TOKEN` → scan skipped with `::notice::`, job still succeeds — fork PRs all-green with zero analysis. | `::warning::` + step-summary "analysis not run"; optionally fail on non-fork. |

**Leaf E corroborations (counted in rows above, not double-counted):** CI
ratchet-without-`--require-logs` P1 (same row as Leaf B/C); `check-fast`
omits gate-ratchet/test-producers (same P3→P2-tagged row as Leaf B — Leaf E
rates P2 against AGENTS daily-DoD wording; row retained once); staged
73-vs-72 count break (same row as Leaf B P1-staged). **Verified-clean
confirmed live:** `export_presets.cfg` zero `#`, `exclude_filter`/`include_filter`
present, single preset; 5 workflows, 8 real `uses:` all 40-hex pinned, 0
unpinned, no `continue-on-error`/`|| true`/`make` in CI, no Godot in CI;
`godot_locked.sh:11-39` sound (residual cosmetic: final-component-only symlink
check, check→flock TOCTOU — not a gate bug); `export_stamp.sh` verify 3/4/5/6.

**Leaf E NOT INSPECTED:** internals of the 4 pinned external reusable
workflows; SHA↔tag match (no fetch); fork-PR token repo setting; `.github/actionlint.yaml`.

**Updated union counts (FINAL + Leaf E deltas only):** P1 +1 (CI-coverage-absent
extension — counted inside existing CI P1 row, **no new row**); new rows:
P2 +4 (export-guard wiring, stamp EMBEDDED inference, stamp-verify require-clean,
blocking:false/Sonar-skip grouped as 2 rows → P2 +5 with Sonar-token row).
**Union: P0=3 · P1=8 · P2=18 · P3=9.** (P1 unchanged: Leaf E's CI rows merge into
the existing ratchet/CI-divergence P1; its 73-gate delta merges into the staged P1.)
Sign-off verdict unchanged: **BLOCKED**.
