# Lane G — Gate Hardening + Release Criteria (READ-ONLY design)

- Repo: `heretek-ai/tat-2`, branch `cycle3` (Phase D full run in flight — no gates/Godot run by this lane; `--list` + reads only).
- Inputs (all verified live this session):
  `build/qa/run_gates_parallel.sh --list` = **122 tasks** (py58/godot55/gpu**0**/smoke1/tail8), markers L×39/R×31/none×52;
  `build/qa/run_final_gates.sh` = 73 gates, first-failure-abort, errscan ceilings 26/2/14 minima 24/0/11;
  `tools/gate_ratchet.json` schema `tat2.gate_ratchet/1`: 58 numeric gates, 68 evidence keys, `measured_on=c9442f18…`
  (`:321`), **no `blocking` concept anywhere in the file** (checker rejects bools);
  `tools/check_gate_ratchet.py` (2095 lines): `PARALLEL_BINDINGS` 122 = 60 exact + 5 aliases + 57 marker-only `()`
  (49 allowlisted + 8 serial), count pin `EXPECTED_PARALLEL_TASK_COUNT=122` (`:978`), `parse_parallel_tasks` discards
  timeout/command/marker text (`:1258-1284`);
  `docs/loop/cycle_3/audit/adversarial_08_gates.md` (0 P0/P1, 7 P2) + `docs/loop/cycle_2/audit/08_gates_ci.md`
  (08-06/08-07) + capture-leaf / vacuity exemplars below. **`docs/loop/cycle4_correctness/` did not exist at run
  time → Lane C anti-vacuity output absent; §3 designs the detector de novo** (coordination point: rebase its
  thresholds onto Lane C's census when it lands).

## 0. Diagnosis — why green gates miss owner-visible bugs

Adversarial_08 proved **self-consistency only**: logs ↔ floors ↔ git ↔ GitHub agree (`adversarial_08_gates.md:13-18,49-65`).
It explicitly did **not** cover: oracle-correctness vs authored UE contract (inflator mechanism note-only, `:58,140-142`),
vacuous tests (`vacuous-but-green` F06-37/F06-90 live in `adversarial_05_06.md:53,56,116,119`, outside 08-domain),
any visual/GPU capture (`:11-12`), any Steam/KF ground truth (`:63,127-134`). Three structural holes make that permanent:

| Hole | Evidence |
|---|---|
| **57/122 tasks are marker-only** — contract = exit code + one regex; their logs are never ratchet-checked (allowlist membership only) | `check_gate_ratchet.py:1064-1240,1303-1387` |
| **52 tasks have marker `none`** (exit-code only) — includes `runtime_smoke` whose ratchet floor `{errors:0, mission_ready:1}` is checked only in the serial binding, never in the parallel tail | `--list` output; `gate_ratchet.json:58-69` evidence exists, no parallel `LOG_GATES` floor for smoke |
| **Checker does not validate command/timeout/shard/marker text, floor monotonicity, or log freshness** (except 600 s poststamp canary) — a lowered floor + regenerated logs/report/poststamp passes; a swapped command under a kept name passes | leaf §4 (`check_gate_ratchet.py:1278,1328-1347,2033-2091`) |
| **GPU shard declares zero tasks** — the only real-capture infra is ungated; gated P0b entries are dry-run/self-test/KF27-ref only | `run_gates_parallel.sh:17-20,219-221`; `--list` rows `p0b_*` |
| **Hosted CI is advisory + logless**: `blocking:false` ×2 (`.github/workflows/code-quality.yml:25`, `dead-code-and-deps.yml:34`), Sonar token-skip (`sonar.yml:59-73`), hosted ratchet schema-only exit-0 `SKIP` (`sonar.yml:97` → `check_gate_ratchet.py:2033-2036,2085-2091` still prints `GATE_RATCHET: PASS`) | 08-06/08-07, ADV08-06 — standing owner-waived P2s |
| **No per-pixel parity gate exists**: `parity_score.py` reports only (live pairs 0.504–0.641, 2–6/21–24 shots mapped); P0b ROI floors are report-only numbers (`p0b_roi_stats.py:15-17`); `pixel_stats*.sh` always exit 0 | capture leaf §3 |

Verdict persistence **is fixed** (verify, don't re-fix): `parallel_gates.log` tee at `run_gates_parallel.sh:428-430,458,462-466`,
row-count cross-check `:454-457`. Caveat carried forward: verdict log truncates each run and tee failures are swallowed
(`|| true`) — `.results` + exit code remain the authority.

## 1. Gate stack a fix must pass (from now on)

Five gates, in order. **G1–G3 are per-fix; G4 is the release/convergence gate (§4); G5 is standing hygiene (§5).**
All new gates are **blocking** (see §5.5 — there is no `blocking:false` mechanism locally by design; the runner
already treats every selected task as blocking, `:59-63,459-465`).

### G1 — Change-impact captures (visual/UI fixes)

Reuse, don't rebuild: `p0b_capture.sh` (9 fixed poses, `p0b_capture.gd:59`), `p0b_route.sh` (S01–S27 beats),
`capture_p5_ui.gd` (14 UI screens), `capture_e2e_parity.sh` (21→24 shots), `w9_capture.sh` modes.
Rule: **every fix touching rendering/materials/lighting/UI shaders ships before/after captures of the affected
screens** — "affected" = poses/shots whose ROI/scene graph intersects the diff (author names them in the PR body;
reviewer rejects "none affected" without a scene-graph argument).

- **Capture set (starter, GPU-serial shard):** the 9 P0b poses + 14 P5 UI screens + route beats S01/S10/S17/S27
  (4 anchor beats) = **27 frames/run**. Declared in the currently-empty `gpu` shard (`run_gates_parallel.sh:219-221`
  already mandates: "any future capture gate MUST be declared there").
- **Storage:** raw PNGs gitignored (`build/qa/p0b/captures/<run>/…` per `p0b_capture.sh:14`; P5 default
  `/tmp/opencode/p5-ui-captures/<run>` — move under `build/qa/` for uniformity); **tracked summary only**:
  `docs/reports/<fix-slug>-captures.md` with per-frame ROI mean/p50/p95 deltas (reuse `p0b_roi_stats.py` +
  `parity_score.py` composite), run id `<UTC>_<short12HEAD>_b<on/off>` (`p0b_capture.sh:173-176`), code commit
  `GIT_SHA`, and a 320-px-wide thumbnail-strip PNG per affected screen (tracked exception like
  `kf27_beam_reference.json`, `.gitignore:21-31` pattern). Naming: `<pose>.png`, before = run on parent commit,
  after = run on fix commit, same `--seed`, same settle.
- **Review ritual:** PR body carries the deltas table; a visual fix with **no capture row for a touched screen =
  REQUEST-CHANGES** (same force as a missing test). Pre-existing ungated one-off drivers (`capture_*.gd` zoo)
  are frozen: new fixes use the starter set above; one-offs must migrate or state why not.

### G2 — Oracle gates (UE-ground-truth assertions, tail-feasible)

UE-side oracle source: Lane F `fname_resolver.py` (named-object census) + dump2 `live_actors.py`
(`{name,class,outer,root,rel_loc,rel_rot,rel_scale,vel}` per AActor, `/tmp/opencode/dump2/<LABEL>/actors.json`),
fixtures captured **offline once** and committed as tracked JSON under `docs/reference/oracle_fixtures/`
(never re-run Steam in CI — owner-driven, `p0b_live_capture.sh` preflight pattern). Port-side probe runs
**headless inside the parallel tail** (tail is dependency-ordered serial; probes are flock-serialized anyway).
Each oracle gate = one new tail task + one `evidence.<key>` + one `gates.<key>` floor of shape
`{checks: N, contradictions: 0}` (compatible with `check_gate_ratchet.py` int-floor validation `:1672-1681`;
add a `PROBE_GATES` regex binding — never a `()` marker-only entry).

| # | Gate (task name) | Marker (regex) | Floor shape | Oracle source |
|---|---|---|---|---|
| O1 | `oracle_guard_census` | `ORACLE_GUARD_CENSUS: checks=N contradictions=0` | `{checks: 12, contradictions: 0}` | dump2 `actors.json` guard placements (guildhall+old_manor) vs `probe_guard_positions` expectations |
| O2 | `oracle_door_lock` | `ORACLE_DOOR_LOCK: checks=N contradictions=0` | `{checks: 8, contradictions: 0}` | Lane F named doors/locks vs `probe_p1_doors`/`probe_lock_inventory` (`state=APPLIED`) |
| O3 | `oracle_beam_cards` | `ORACLE_BEAM_CARDS: checks=N contradictions=0` | `{checks: 6, contradictions: 0}` | KF27 C_57/C_55 beam-card census vs p0b `foyer_beam` pose + `probe_p1_beams` |
| O4 | `oracle_payout_contract` | `ORACLE_PAYOUT: checks=N contradictions=0` | `{checks: 5, contradictions: 0}` | Authored payout pins (KF104 free-play bank; Original=gross-ever) vs `run_tests` ledger legs |
| O5 | `oracle_ui_pixel` | `ORACLE_UI_PIXEL: checks=N contradictions=0` | `{checks: 14, contradictions: 0}` | P5 14-screen luma/percentile bounds (`test_ui_pixel_stats.py`, currently report-only) promoted to floors |

Feasibility split: O1–O3 feasible in tail **after** fixture JSON lands (probe replays fixture vs live port
scene — deterministic, no GPU needed for O1/O2/O4; O3/O5 reuse §1 captures, GPU-shard serial). Offline-only
(never in CI): re-capturing fixtures from Steam, `p0b_live_capture.sh capture-cmd`. A contradiction = port
behavior disagrees with fixture → FAIL, never a restamp (§5.2). Until fixtures exist, these tasks are
**absent, not skipped** — AGENTS.md rule 3: missing gating data is a FAILURE, never SKIP/PENDING.

### G3 — Anti-vacuity gate (§3 detector) + existing 122 (unchanged)

The current 122 stay as the self-consistency layer. G3 adds the missing "can this test fail?" layer: a new
py-shard task `test_anti_vacuity` (marker `ANTI_VACUITY PASS suites=N vacuous=0`) + ratchet floors
`{suites: ≥S, vacuous: 0, mutations_killed: ≥M}`. Design in §3.

### G4 — Convergence / release gate (§4) — blocking, tail-last

New tail task after `gate_ratchet`: `ORACLE_CONVERGENCE: p0=0 p1=0)` — must be the **last** tail task so it
reads final logs; `gate_ratchet`'s own binding must be re-pinned in the same commit
(`check_gate_ratchet.py:974-977` discipline). Criteria in §4.

### G5 — Standing hygiene (§5)

Floor-change discipline, hosted-CI honesty labels, `evidence.dir` trap fix. No new task; enforced by
`check_gate_ratchet.py` extensions proposed in §5 (monotonicity + freshness + command-hash binding).

## 2. Oracle assertions — detail

**Naming:** all port-side oracle markers use prefix `ORACLE_` (zero exist today — grep-verified). Contradiction
counts are ratcheted at **exact 0** (structural-zero invariant class, `check_gate_ratchet.py:1699-1713` pattern);
`checks` is a `>=` floor = fixture row count at capture time, matching the existing probe-floor idiom
(e.g. `probe_p1_safe{checks:99}`, `gate_ratchet.json`).

**Where each runs:**
- **Tail (headless, flock-serialized):** O1, O2, O4 — pure scene/state assertions replaying fixture JSON.
- **GPU shard (serial, Xvfb+Vulkan):** O3, O5 — need rendered frames; join G1 captures.
- **Offline-only:** Steam fixture capture (Lane F/dump2 drivers, owner-run); fixture *regeneration* requires
  the same provenance discipline as ratchet restamps (commit + note entry, §5.2).

**Fixture provenance:** each fixture JSON carries `{ue_build, captured_at, driver, git_sha_of_extractor,
actor_count}` header (dump2 `live_actors.py:40-43` snap stops already emit the shape). Fixtures are
**inputs**, never regenerated by the gate itself — a gate that rewrites its own oracle is vacuous by §3's rules.

## 3. Anti-vacuity detector (Lane C coordination point)

Lane C output absent at run time → detector designed here from the two proven exemplars:

- **F06-37 pattern** (`test_wave2_ai_p1.gd:114-137`): substring pins + present-file-only leg; behaviour passes
  pre-fix. → detect: substring-only assertions, no negative/removal leg.
- **F06-90 pattern** (`probe_turret_tracking`): degenerate geometry — assert holds under **both** branches
  (stale dir == default forward). → detect: fixture inputs where the discriminating variable is at its
  default/zero ⇒ assertion cannot distinguish correct from broken.

**Detector (three layers, cheapest first):**

1. **Static lint** (`tools/test_anti_vacuity.py`, py-shard): per suite —
   (a) assertion density: `checks` floor in ratchet vs actual assert count in source (flag suites whose
   ratchet `checks` > 2× executed asserts, catching placeholder inflation);
   (b) substring-pin ratio: fraction of assertions that are `find`/`contains` on source text vs behavioural
   calls (flag >50% without a paired behavioural leg);
   (c) mock-vs-production-path: suites that stub the unit under test's own entry point (name-match heuristic)
   flagged for human review list.
2. **Mutation spot-checks** (offline/nightly, not per-PR): seeded mutations (flip a threshold, swap a sign,
   delete a branch) run against a rotating sample of suites; a suite that passes under its targeted mutation
   is vacuous-by-construction → filed as P2 BAD_TEST_OR_GATE. Budget: 5 mutations/PR-cycle on the
   highest-`checks` suites.
3. **Discriminating-input lint:** for probe suites, flag asserts whose key input equals the production default
   (the F06-90 signature: turret never `configure()`d). Mechanical check: probe source must call the
   production `configure`/setup path before asserting on behaviour.

**Floors:** `anti_vacuity{suites: S0, vacuous: 0}` in layer 1 from day one; layer 2 reports
`mutations_killed` as a tracked (non-ratcheted) metric in the PR template until two cycles of data exist,
then ratchets at `killed/attempted ≥ 0.8`. Layer 3 failures count into `vacuous`.

## 4. Release / convergence criteria (measurable)

A change **converges** (mergeable beyond the per-fix stack) iff **all** hold on one HEAD with one
`final-parallel` evidence dir:

| Criterion | Threshold | Source |
|---|---|---|
| P0/P1 adversarial findings open | **= 0** (P2s allowed only with ratchet-note waiver + owner tag) | adversarial audit ledger |
| Oracle contradictions (O1–O5) | **= 0** | G2 floors, exact-zero |
| Anti-vacuity | `vacuous=0`, mutation kill-rate **≥ 80%** (after 2 measurement cycles) | G3 |
| Full parallel gates | **PASS** — `PARALLEL_GATES PASS gates=122+ wall_secs=…` in `parallel_gates.log` (`run_gates_parallel.sh:466`), `fails=0`, row-count == selected | existing tail |
| Errscan | within ceilings **26/2/14**, minima respected, `new=0` | `e2e_errscan`, unchanged pins |
| Ratchet | `GATE_RATCHET: PASS` **with `--require-logs --evidence-dir final-parallel`** bound to `measured_on == HEAD` + poststamp ≥300 lines | existing, ADV08-04 invocation discipline |
| Frame-diff pass-rate (G1 starter set) | **≥ 85% of 27 frames within ROI tolerance**, rising to **≥ 95%** after two clean cycles | `parity_score.py` composite ≥ 0.60/frame (today's live pairs: loading 0.504 ✗, startscreen 0.641 ✓, foyer 0.534 ✗ → ~50% baseline) |

**X derivation (honest):** no gated frame-diff pass-rate exists today (§0). Starter evidence: parity suite
21→24 shots, fails 7→3 (`visual-parity-loop-20261208.md:43-45,118-120`); P0b `foyer_beam` ROI-pinned 5/9,
C_55-clear wide 8/9 (`FIDELITY_GAPS.md:757-759`). Setting X=85% now would fail on known-bad frames
(loading 0.504, foyer 0.534) — so: **measurement-first phase** (one full G1 run, publish the 27-frame table,
no threshold), then ratchet X at measured-minus-margin, then raise per cycle. Claiming 95% today would be
fabrication (AGENTS.md rule 9).

**Release additional:** `normalize exit 0` evidenced in-run (closes ADV08 UNVERIFIED #17 — capture the log);
`evidence.dir` trap closed or `EVIDENCE_DIR=` override documented in Makefile (§5.4); hosted jobs labelled
schema-only (§5.3).

## 5. STOP doing

1. **Self-referential pins without UE cites.** Floors restamped at measured values with no KF/dump citation
   (the `routed 373→347` cause still owed, ADV08-07 / C2-08-5) → every floor change cites a
   KF id, dump2 fixture row, or Steam-build anchor in the ratchet `note`, or it does not land.
2. **Floor restamps without census.** The 501→466 census (ratchet note) is the minimum bar: quoted log lines +
   predecessor values + mechanism. "Floors restamped at measured values" commit messages are banned.
   Lowering a floor requires the census; checker extension: monotonicity check on `>=` floors across
   `measured_on` history (today: not validated — leaf §4).
3. **Hosted PASS presented as gate evidence.** Hosted ratchet is schema-only (`sonar.yml:97` → SKIP path);
   label the job "schema-only — no logs" in workflow + PR template; never cite it for log floors. Arm
   `blocking:true` on `code-quality`/`dead-code` when baselines are clean (08-06), or record an explicit
   dated waiver — silent advisory is the bug, not advisory itself.
4. **Bare `make gate-ratchet` against stale `final/`.** ADV08-04 trap: `evidence.dir=final` (`gate_ratchet.json:6`)
   vs parallel `final-parallel/`; bare invocation validated Dec-9 serial logs and FAILed (fail-closed, good)
   but wastes cycles and invites wrong-dir citations. Fix: `EVIDENCE_DIR=` Makefile var + print, or unify dir.
   Until then, cite PASS only with explicit `--evidence-dir docs/reports/logs/final-parallel`.
5. **`blocking:false` on correctness gates.** Locally there is no such knob (good — keep it that way: every
   selected task blocks). In hosted CI, correctness gates (ratchet-on-logs once logs exist hosted, oracle
   fixtures once committed) must be `blocking:true`; advisory stays only for style/dead-code signals with
   waivers. Sonar token-skip on same-repo PRs → fail-closed (08-07) or explicit owner waiver on record.
6. **Marker-only (`()`) bindings for new correctness gates.** The 57 marker-only tasks are legacy debt;
   every new gate gets a `LOG_GATES`/`PROBE_GATES` regex + numeric floor (G2 pattern). Checker extension:
   freshness (STARTED within run window) + command-hash binding so a renamed/swapped task cannot keep a floor.

## 6. Sequencing (no Phase-D interference)

1. **Now (read-only done):** this plan; Lane C census when it lands → set `anti_vacuity` layer-1 thresholds.
2. **Next PR:** G5.4 (`EVIDENCE_DIR=`) + G5.3 labels (docs/workflow-only, zero gate risk).
3. **Then:** oracle fixtures capture session (owner-run Lane F/dump2) → O1/O2/O4 tail tasks + floors.
4. **Then:** G1 starter-set measurement run (GPU serial, empty shard) → publish 27-frame table → set X.
5. **Then:** G3 layers 1+3, mutation layer 2 after two cycles; G4 convergence task last.

## 7. Open questions for owner

- X start value: accept measurement-first (recommended) or fix 85% now knowing loading/foyer fail?
- Fixture capture cadence: per-release or per-beat-change?
- Mutation budget owner: Lane C vs CI nightly?
