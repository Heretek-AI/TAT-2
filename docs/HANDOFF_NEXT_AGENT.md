# Handoff — Thick As Thieves Godot 4.7.2 port (next session)

## 0. RESUME POINT — 2026-12-02 late — POST-MERGE BASELINE GREEN at `d70d368`

**Repo** `<repo>` · **`main`** `d70d368` (the #305 docs merge; code tree `d7dd994`). **The
post-merge 72-gate baseline is GREEN and landed**: one serial `run_final_gates.sh` at
`d70d368` — `FINAL_GATES PASS gates=72` — with `measured_on=d70d368`,
`compile.checked` 264→265, `run_tests.passes` 357→358,
`gate_manifest` {tracked 135→136, reachable 96→97}, `probe_den_ui` bound for
67 evidence entries, and the poststamp regenerated through the canary wrapper.
`make gate-ratchet` PASSes on the committed tree. The #298 tamper acceptance is
proven (missing/markerless/truncated/script-error log each fail closed; the
green log passes). Next: close #301 + #298 with this evidence, then dispatch
the Mission 3 remediation lanes from the scout maps (abilities batches 2–10,
#254, #248/#91, #277/#278/#279, #98, #81).

**Why this work exists.** `main`'s committed 72-gate evidence is `measured_on=39ac9a8` and predates
five later commits — `66966e5` (free play `clue_facts`), `3b30cca` (per-probe Wave 2 marker),
`59b973b` (docs + mktemp temp name), `13272ae` (`wave2_probes` ratchet binding) and #295's abilities
probe. #304 fixed the orphan (`probe_abilities_b1.gd` → `run_tests` **suite 141**), reconciled the
post-merge headline counts and merged, but **no green 72/72 run covers the merged tree yet**.

**Latest measurement.** The 72-gate run at `ea9a6ff` was **stopped at the operator's request**
before the late gates; the suite 141 + count fixes were then merged as #304 `d7dd994`. The last run
that passed those gates was at **`9674d92`**: compile **265/0**, `run_tests` **358 PASS** including
suite 141, gate manifest **136/97**, E2E **311/311**, then it stopped at `test_analyze_counts` on
the stale 264/357/135/96 pins (fixed before the #304 merge). Those numbers are **verified at
9674d92, not yet at `d7dd994`**. **The next session must run the full 72-gate set at `d7dd994`**,
re-stamp `measured_on=d7dd994`, raise `compile.checked` 264→265, `run_tests.passes` 357→358,
`gate_manifest {tracked 135→136, reachable 96→97}`, update the wave-report tokens, regenerate the
poststamp, commit the logs and open the logs/re-stamp PR. Do not move `measured_on` without the
green run.

### 0.1 Measured — do not redo

| Gate | Value | Where |
|---|---|---|
| compile | **265 checked, 0 broken** | `docs/reports/logs/final/compile.log` |
| `run_tests` | **358 PASS**, `SUMMARY: fails=0`, suites to **141** (141 = abilities batch 1) | `run_tests.log` |
| `test_m2_player` | `M2_SUMMARY: fails=0` — **only with `--fixed-fps 10`** (bare run fails M2.3; that is #81) | `m2.log` |
| E2E | **`SUMMARY: fails=0 passed=311 total=311`** | `e2e.log` |
| P1 probes | SAFE **99**, WARD **73**, DOORS 49, BEAMS 9, STREET 31 | `probe_p1_*.log` |
| gate manifest | `136 tracked / 97 reachable / 39 retired / 0 orphans` | `gate_manifest.log` |
| audit | **AUDIT PASS**, disk-backed coverage **12664/12703** | `audit.log` |
| errscan | `E2E_ERRSCAN PASS` with `new=0` (e2e 31/33, a2 0/2, run_tests 498/638 on the last run) | `e2e_errscan.log` |
| audio / VO / P5 filter | audio **167/0**, VO **64/0**, capture filter **11/11** | `test_audio_control.log`, `test_vo_director.log`, `test_capture_p5_filter.log` |
| locks / nav / GC | locks **162** = 152 containers + 10 doors; NAV 97/0; GC 55/0 | `probe_lock_inventory.log`, `nav_runtime_probe.log`, `probe_gc_destruction.log` |
| `probe_den_ui` | `DEN_UI PASS checks=10`, **0 SCRIPT ERROR** (the `66966e5` clue fix) | `probe_den_ui.log` |

### 0.2 What is left, in order

1. **Run the 72-gate set on `main` (`d7dd994`) and land the re-stamp.** The baseline code is already
   merged (#304); only the evidence is missing. Run `build/qa/run_final_gates.sh` at `d7dd994`,
   re-stamp the ratchet, regenerate the poststamp, commit the logs and open the logs/re-stamp PR;
   pass `hygiene / No machine-local paths`; resolve every review thread; merge. Then
   `make gate-ratchet` on `main` must PASS at the new `measured_on`.
2. **#301 — bind `probe_den_ui`, then close #298 only on full acceptance.** The `ea9a6ff`/`d7dd994`
   log is clean (0 SCRIPT ERROR). Add the `PROBE_GATES` entry, `gate_ratchet.json` evidence and
   `RUNNER_GATE_BINDINGS` binding for 67 bindings; regenerate the poststamp. **Do not close #298
   until every acceptance check passes:** both probes (`wave2_probes` and `probe_den_ui`) are bound;
   `make gate-ratchet` **fails** for a missing, markerless, truncated or script-error log, and
   **passes** on the committed green logs; the poststamp is regenerated, never hand-edited.
3. **Preserved lanes from the accidental session.** The Vistara (#283, 35-line patch) and Den station
   (#98, 13-line patch + probe scripts) work is under
   `/tmp/opencode/tat2-swarm-current/preserved-worktrees/`; re-apply in fresh worktrees if still
   wanted, or discard.
4. **Remaining defect backlog:** #276 (53 of 58 abilities remain; batch 1 merged via #295), #277,
   #278, #279, #282, #283, #284, #285, #258, #262, #264, #254, #248/#91, #98, #81 (pinned M2 clock
   policy), #13/#87/#88 (human/upstream).

### 0.3 Traps proven in this session

1. **A worker's probe holding the Godot lock blocks the runner's startup guard.** The runner refuses
   to start (`FINAL_GATES BLOCKED`) if any process holds `/tmp/opencode/tat2-godot.lock` at that
   instant, even though gates serialize. Start at a free-lock window or retry; do not wrap the runner.
2. **The runner's executed-count assertion was stale.** It declared 72 textual gates but asserted
   `EXPECTED_GATES=67`; the checker's `EXPECTED_RUNNER_GATE_COUNT` is the independent count. A full
   run would have failed at the very end.
3. **A self-referential assets symlink breaks the import cache.** `game/assets/ue/ue → game/assets/ue`
   produced duplicate UIDs and `.md5` files without `.ctex`, which surfaced as missing-texture
   `ERROR:` lines in e2e/run_tests. Remove the loop and run the documented `--import`; do not
   allowlist the assets.
4. **The Wave 2 wrapper greps a cumulative log.** A later probe could match an earlier probe's short
   marker; capture each probe's output and test that file (fixed in `3b30cca`).
5. **A committed poststamp can be a failed artifact.** Only
   `build/qa/poststamp_gate_ratchet.sh` regenerates a valid one; never hand-edit it.
6. **`test_analyze_counts` pins live docs.** Merging #295 moved compile 264→265, `run_tests`
   357→358 and manifest 135/96→136/97; every headline pin (AGENTS, handoff, FIDELITY, analyzer,
   mutation test) must follow in the same change.
7. **The shared checkout is not a sandbox.** A concurrent session can switch branches or reset files
   mid-run; use isolated worktrees for the runner, and review `git status`/`git log` before trusting a
   measurement.
8. **The 39ac9a8 evidence is honest for that commit only.** Do not move `measured_on` or raise a
   floor above the committed logs without a green run at the new head.

### 0.4 If the run is gone

The baseline is merged as `d7dd994`; recreate a worktree from `origin/main`, resolve the **source
checkout** first (the main worktree that owns `game/`, `extracted/` and `game/.godot`), and fail
fast if it is empty. Symlink `game/assets`, `game/data/generated`, `extracted`, `tools/bin` and
`game/.godot` (read-only data), `mkdir -p` the log directory, then start at a free-lock window:

```bash
REPO="$(git worktree list --porcelain | awk '/^worktree /{print $2; exit}')"
[ -n "$REPO" ] || { echo "cannot resolve the source checkout"; exit 1; }
git fetch origin
git worktree add /tmp/opencode/tat2-swarm-current/worktrees/postmerge-final origin/main
cd /tmp/opencode/tat2-swarm-current/worktrees/postmerge-final
ln -sfn "$REPO/game/assets" game/assets
ln -sfn "$REPO/game/data/generated" game/data/generated
ln -sfn "$REPO/extracted" extracted
ln -sfn "$REPO/tools/bin" tools/bin
ln -sfn "$REPO/game/.godot" game/.godot
mkdir -p /tmp/opencode/tat2-swarm-current/logs
nohup timeout 4200 build/qa/run_final_gates.sh > /tmp/opencode/tat2-swarm-current/logs/final_gates_worktree.log 2>&1 &
```

Never wrap the runner or `nav_runtime_probe.sh` / `runtime_smoke.sh` in an outer `flock` (they take it
themselves).

**Repo:** `<repo>` · **Current tip:** `d7dd994` (`main`, #304 merge).
**Wave-20261202 campaign:** 17 PRs merged in the main train (`5e1e642`…`099f559`) plus the post-merge
six (#296 `c74bf4a`, #233 `e4ad6e5`, #294 `df29086`, #295 `d7fb21b`, #302 `13272ae`, #303 `3e572c3`). Full ledger:
[`docs/reports/wave-20261202-playthrough-audit.md`](reports/wave-20261202-playthrough-audit.md).
**Gate set:** **72 gates**. New: `wave2_probes` (9 probes) and `probe_den_ui`; `run_tests` grew to
**358 PASS** (suites to **141**: 137 nav door links, 138 wire-crank curve, 139 mantle clips, 140 ESC focus
stamp, 141 abilities batch 1), compile **265/0**, `P1_SAFE` **checks=99**, `P1_WARD` **checks=73**. The run at
the final head is the run that stamps `measured_on`; do not move it without one.
**Previous baselines:** W12 `a0030f6`; Wave-1 `3424544` (63); Alpha T2/T3 `e4cb482` (64, superseded).
**Godot:** `4.7.2.stable` via native `tools/godot` (`godot` is **not** on
`$PATH`). Forward+ · Jolt 60 Hz · 1280×720 base · Linux x86_64.
**Working tree:** tracked tree clean.
**Read first:** this file §2 (Wave-1 record), then Phase 3C wave report
[`docs/reports/phase3c-route-unblock-20261128.md`](reports/phase3c-route-unblock-20261128.md);
triage [`docs/reports/phase3c-triage-20261128.md`](reports/phase3c-triage-20261128.md);
S12 A/B [`docs/reports/s12-spawn-ab.md`](reports/s12-spawn-ab.md); GPU
[`docs/reports/phase3-gpu-20261128.md`](reports/phase3-gpu-20261128.md); route
instruments [`docs/reports/phase3-played-route-instruments.md`](reports/phase3-played-route-instruments.md).
The Phase 3 handoff is superseded (its §3 root-cause claim is corrected by the
triage note).

**`main` is PR-gated.** The `keep summer safe` ruleset requires a pull request
plus the `hygiene / *` checks (Sonar and CodeQL also run). Never push `main`
directly — always land through a PR.

---

## 1. Where the project stands

| Item | State |
|---|---|
| Wave-20261201 | **Landed via PR (this wave)** — integrator serial 64/64 at `bb1fc88` (no code; evidence + docs + GPU adjud; gamma/docs lanes deliberately unmerged) |
| Alpha T2/T3 | **Merged** (PR #84; t2-beam + t3-runtime; 64/64 green; report `docs/reports/alpha-t2t3-20261130.md`) |
| Played route | **13/27 beats, 64/120 rows, `route_claim=none`** — partial, not relabelled |
| Gate set | **64 gates**, `make gate-ratchet` PASS (`measured_on` still `a0030f6`; docs/ratchet follow-up raises `p0b_capture.poses` 7→9 per #144 and manifest tracked 113→115 + reachable 76 pinned) |
| Full serial re-run | **PASS 64/64** at `bb1fc88` (this wave; logs in `docs/reports/logs/final/`, header `/tmp/opencode/final_gates_b1fc88.log`) |
| GPU adjud | Serial Xvfb at `bb1fc88`: KF27 pinned 5/9 / wide 8/9, exposure 23.28/39.74/39.01, landscape 0.0914/0.0623, P5 28/28 (`docs/reports/logs/gpu-adjud-20261201/ADJUDICATION.md`) |
| Security | Sonar quality gate green (S5445 temp-file fix); approvals externalized to PR review + branch ruleset (attestation is tamper-evident, not proof) |
| Sonar / hygiene | Sonar + CodeQL green; GDScript ratchet green; hygiene machine-paths green; workflow-security flags the org-template `ocr.yml` issue_comment trigger (org side, untouched) |
| WIP branches | `wave1/integration-69-72-73` merged — safe to delete. Still open: `wip/phase3-played-route-20261128` (blocked, unmerged) |
| Issues | Closed in Wave-1 (PR #78): **#69 #72 #73**. **#70 #71 merged** (Alpha T2/T3 via PR #84). **#76 + #85 + #144 land this wave** (docs/ratchet/template/probe); **#86** stays with open PR **#149** (same guard, no duplicate). Still open: **#13** (owner-only Cleanout live capture), **#74 #75** (gamma harness lanes), **#81** (M2.3 clock tracking), **#87 #88** (upstream watches), **#89–#143 + #145 #146** (57-issue defect remainder, all OPEN) |

## 2. What landed in Phase 3C (PR #22)

- **S12 spawn link:** the mission follows the authored `BP_TATSafeRoom →`
  `SafeRoomPlayerStart` link to the Area7 P-level start `(-15.109, 26.12,
  82.775)`. A/B measured Area7 floor 26.0001, dressing 4.60 m, lantern
  4.10 m (1.63 m standable reach), KF15 13.39 m, KF16 38.03 m — vs Area6
  163.91/164.45 m and 154.50/129.84 m. The legacy Area6 pose stays the
  **contract anchor** (guards/loot/clues/escape unchanged). Never a 25.0
  floor: 25.0 is the top of `SM_Urban_Ext_Wall_4x6`, not a floor.
- **S06 reach:** capsule-centre origin, `INTERACT_RANGE` still 1.75; one
  shared predicate (`interaction_reach_origin`/`can_reach_interactable`)
  drives selection, hold, pickpocket and takedown (fixes the elevated-guard
  prompt/outcome mismatch). Den ledger probe 9→12 checks.
- **S13 driver:** net/probe split, 1.60 m labelled drop tolerance, authored
  catwalk/alley chain, real-`[F]` door, chair-aware S06 waypoints;
  `driven_partial`, 45.6 m to street.
- **NPC claims:** per-beat anchors; S22/S23 reachable via authored Lounge
  guard C_20 (~1.6 m); S19/S20 record the Novice 4-guard selection gap
  (54.0/49.4 m). **No NPC moved.**
- **SEC-01/02/03/05/07/08:** bash `case` + `..`/multi-line rejection,
  `_safe_tag`/`_contain_out`, `flock` by argv (no `-c`), canary-bound
  poststamp, `--require-usmap`, SEC-05 prose. 59 gates kept.
- **KF27 finding (no GPU):** three of four wide-pose failures are
  pose/projection (C_55 2.72 m from the eye at 15.4/38.7; C_107 end-on);
  only `core_neutral` is material/exposure. Recorded for the GPU lane.
- **Hygiene/docs:** root summaries deleted, `71417ad` assertions restored,
  S2-14 spawn expectation, baseline usmap path repo-relative, scorer
  float-tolerance.

## 3. Route state

`route_claim=none`; **13/27** captured (6 driven + 7 partial + 1 blocked +
13 not_attempted), **64/120 rows**, 0 tokens. S12 is the only `blocked` beat
(1.54 m Area7 corner-block drop vs the 1.60 m tolerance — untested end to
end, since the tolerance landed after the last cleanout run). S19/S20 stay
`not_attempted` (selection gap); S22/S23 `not_attempted` at C_20.

## 4. Next work

1. **Deferred lanes (open issues, in rough priority):** T2 beam/material
   **#70** (exact-path beam predicate + axis metadata); T3 runtime **#71**
   (takedown contract, roof A/B citation, missing-DB probe, run-id — the
   run-id token part already landed in Wave-1); T6 harness **#74 + #75**
   (evidence containment, live-capture traversal/injection, hygiene);
   T7 docs/ratchet **#76** (headline/ratchet-floor reconciliation, V6-03
   template, VO rationale). None of these were touched by Wave-1 except
   the #71 token.
2. **#81 M2.3 clock adjudication** — the M2 gate pins `--fixed-fps 10` as
   a repeatability setting (uncapped idle host: z=-0.045 vs bound -0.05;
   fixed 10 fps: z=-0.094, green). Decide: test awaits settle, keep the
   pinned clock as policy, or accept the deviation. Game code needs no
   change; do not touch the test without this adjudication.
3. **Branch ruleset** — apply it: 1 approval, required checks (incl.
   Sonar/CodeQL/workflow-security). Proposal is in the PR #78 thread.
4. **Org-template hygiene** — `ocr.yml` `issue_comment` trigger fails the
   workflow-security job; the file is org-sync-managed, fix it org-side.
5. **#13 Cleanout live reference** — owner-only: the official Cleanout Heist
   capture (55-minute brick safe room), not the Staff-mission capture. Keep
   `route_claim=none` until 27/27 beats are driven.
6. **Performance matrix** — the sustained run, per-process VRAM and thermal
   pass remain pending. `perf_guard_contract` is a wrapper/thermal-contract test,
   not a performance measurement.
7. **KF27 `core_neutral` / `glow_falloff`** — authored-graph producer item
   (T_Noise2/T_Noise_01/HueShift); the side-on pose is landed and scores 8/9.
8. **Scene-variant live coverage** — the loader applies the seeded overrides,
   but the 70 override-bearing records live on Templates/Buildings that the
   loader does not spawn; Contract 02 remains `applied=0` until a data change.

## 5. Open issues

**Post-merge state (2026-12-02 late):** #296, #233, #294, #295, #302 and #303 are merged. **#301 OPEN**
(bind `probe_den_ui` after the clean `ea9a6ff` log), **#298 OPEN** (umbrella; `wave2_probes` landed via
#302). **#202, #246, #299 and #300 are closed.** #276 batch 1 is merged via #295 (53 of 58 remain).
`postmerge/baseline-13272ae` is the next baseline PR (suite 141 + the 265/358/136/97 count fix).

**Wave-20261202 (current) — what this campaign did *not* close:**

- **#276** 58 missing authored abilities + 4 invented port tools. **Batch 1 (`GA_Dash`,
  `GA_Traversal_Dodge`, `GA_Traversal_JumpDodge`, `GA_ClimbDown`, `GA_HeightenedSenses`) is merged via
  #295**; 53 remain. The 10-batch, ~700-LOC-per-PR plan (defensive mobility → carry/loot →
  locks/thrown → deployables → cloak) was posted on the issue.
- **#277** 205/213 authored montages never play; **#278** ~175 gameplay `TimelineComponent`s unported
  (135 goo pipes, 12 vault doors, 10 secret bookcases, 57 thin-wall stash pairs); **#279** 84/120 authored
  Niagara systems unplaced.
- **#280** wire-crank `CrankDuration` is evaluated at authored level 0 (6.0 s). Levels 1–2 (5.0 / 4.0 s)
  stay unreachable until upgrade-rank tracking exists — a labelled `PORT_DECISION`, not a fake wire-up.
  `GRAPPLE_ARRIVE_DIST` is now the authored 1.0 m.
- **#286** mantle: the role table, the 18 GLBs and `anims_manifest.json` are all correct and the clip plays
  in `probe_mantle_clips` (`MANTLE_PROBE checks=8 fails=0`). The original "no animation" symptom therefore
  needs a **fresh playtest** to confirm or re-open; do not assume the fix is visible in game.
- **#287** parser coverage instrument: `reviewed=10 unreviewed=1129` — the unreviewed baseline is measured
  and must not grow. Consumer-side unresolved-data counting stays with #286/#287's split.
- **#13** Cleanout live reference capture is still human-only (no GPU capture was taken this campaign).

Historical (superseded) list kept below for provenance:

- **#13:** Cleanout live reference capture (owner/human-only).
- **#70 #71:** alpha T2/T3 lanes — **merged in PR #84** (t2-beam `200821d`+`30d2005`, t3-runtime `d5c0d7b`). Report: `docs/reports/alpha-t2t3-20261130.md`.
- **#74 #75:** gamma harness lanes — **LEFT UNMERGED** (`lane/gamma74@1cc10f6`, `gamma-75@20d037d`); merging invalidates the 64/64 evidence, needs its own serial run. Review notes in `docs/reports/wave-20261201.md`.
- **#76:** delta docs/ratchet lane — **LANDS THIS WAVE** (headlines regenerated from committed logs, manifest tracked 113→115 + reachable 76 pinned, `p0b_capture.poses` 7→9 per #144, template V6-03/AU6-01 corrected, `analyze_counts.py` owning probe added).
- **#81:** M2.3 frame-pacing tracking (test untouched; gate pinned).
- **#85 #86:** docs follow-ups — **#85 LANDS THIS WAVE** (port-copy `:362→:381` reword with `hud.gd:4238` twin); **#86** stays with open PR **#149** (spawners `sources` Array[String] guard; this wave carries no duplicate).
- **#87 #88:** watches (Godot / SkiaSharp CVEs; act only on upstream releases).
- **#89–#146:** 58-issue defect burn-down filed from the 2026-12-01 census
  (`docs/reports/audit-census-20261201.md`); all OPEN except **#144** (floor
  7→9 lands this wave); per-issue acceptance in the wave PR body.
  Remaining ratchet-floor action: **#143** (minimum-size pin for non-e2e logs).
- **Closed in Wave-1 (PR #78):** #69 #72 #73. **Closed in PR #84:** #70 #71.
- **Closed this wave:** #76 #85 #144. (#86 closes via PR #149.)
- **#135:** wrapper misc hardening (session_stop PID kills, Steam fetch
  `--proto '=https'`, mirror TAG fleet case, nav test-owned missing dir) —
  branch `tat2-135`, report `docs/reports/tat2-135.md`; no gate counts change.
- **Closed in W12:** #2 #3 #4 #11 #24–#29 #31–#49 (29 total; the W12 cohort —
  distinct from the repo-wide 40 closed / 107 total measured at `dd1f193`).

## 6. Historical gate set (64) — superseded by §0 (72 gates); do not use these as the current counts

Historical (Wave-20261201, `bb1fc88`; the current 72-gate values are in §0.1): compile **244**/0,
den_spawn **12**/0, p1_safe **91**/0, route_npcs **8**/0, manifest
**115**/76/39/0, run_tests **fails=0** (336 PASS lines), M2 **12/0**,
E2E **311/311** (T1=117 T2=111 T3=25 T4=14 S2=22 A2=22; S2's 22 already include the S2C Cleanout checks S2-13…S2-22), p2 17/17, parity-only 60/60, cream GREEN 5, audio 135/0, VO
60/0, AEM 77/0, cubemap 51/0, P5 UI 54 + `GEM_PAYLOAD layers=21`, P1
91/49/9/44/31, landscape 7/0, nav 97/0, GC 55/0, collision
`min_coverage=0.869 coverage_ppm=868852 dropped=0 planar_skipped=2`,
locks 162, Den window 44, capture 9/23, KF27 9/9 reference-only, route
self-test 62/0, scorer 25/25, smoke exit=124 errors=0 `mission_ready=1`,
errscan ceilings `33 / 2 / 578 new=0`, audit PASS 12664/12703 (floor
12660), texture 1567/796/1/0, strings 311/199/112, perf 78/78,
toolchain pins 72/0, consumer schemas 28/28, schemas PASS, ratchet PASS
(`measured_on` still `a0030f6`; floors raised this wave: manifest tracked
113→115 with reachable 76 pinned, `p0b_capture.poses` 7→9).

Wave report: [`docs/reports/wave-20261201.md`](reports/wave-20261201.md).

```bash
build/qa/run_final_gates.sh          # 64 gates, serial; no outer flock
tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"
make test                            # run_tests.gd (336 PASS lines at Wave-20261201)
tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd
make audit                           # incl. string-audit + check-greps
make gate-ratchet                    # floors + committed logs agree
```

A fresh worktree needs `tools/godot --headless --path game --import` once
and read-only symlinks for `tools/ue4ss/output` + `tools/bin`; never copy
private data into git.

## 7. Machine, CI and data state

- **WIP on `origin`:** only `wip/phase3-played-route-20261128` (`ac7b3b2`,
  blocked, unmerged). `wave1/integration-69-72-73` merged via PR #78 —
  safe to delete.
- **Extracted content** (`extracted/`, `game/assets/ue/`,
  `game/data/generated/`, `build/` artifacts, `game/.godot/`) is git-ignored
  and private. Regenerate with the producers, never hand-edit. The shared
  data tree is read-only for workers; only the integrator regenerates, into
  a private copy first.
- **Steam reference:** `~/.local/share/Steam/steamapps/common/Thick As Thieves/`
  (appid `3341000`).
- **GPU:** one Godot at a time under `/tmp/opencode/tat2-godot.lock`.
  Defaults: `TAT2_AEM=fixed`, `TAT2_IBL=off`, `TAT2_NAV=off`,
  `TAT2_STATETREE=off` (no cutover without the producer contract).

## 8. Traps to carry forward (top 12)

1. `godot` is not on `$PATH`; use `tools/godot` (native 4.7.2).
2. Never edit `game/` while a Godot process is running.
3. Do not weaken/skip/delete a test or a ratchet floor to go green; record
   the defect with evidence instead. Floors raise, never lower.
4. Do not invent a floor at 25.0 — it is a wall top; the only Area6 floor is
   the graybox top at 23.159.
5. Follow the `BP_TATSafeRoom → SafeRoomPlayerStart` **link**, never match
   `AreaIndex` to `SafeRoomIndex` (1-based Area6 vs 0-based SafeRoom7).
6. Capsule-centre reach keeps `INTERACT_RANGE = 1.75`; every INTERACT
   consumer (selection, steal-hold, pickpocket) must share the one predicate.
   Takedown is the documented combat exception (F-ALPHA-04): a melee swing
   reaches past the targeter press, so prompt, swing gate and contact gate
   share `BLACKJACK_REACH_M = 2.4` and the same capsule-centre origin instead.
   Do not reunify to 1.75 without re-measuring the 2.2 m live hold (run_tests
   55c-live, `probe_blackjack_race.gd` Phase B); the boundary matrix
   (1.74/1.76/2.39/2.41, Phase C) pins the contract.
7. Move no NPC to pass a beat; record selection gaps honestly.
8. `MI_LightBeam_SM` stays the additive-beam exception (T2-04-C); keep its
   negative controls and the 15 authored params.
9. Shell wrappers must never interpolate caller text into `flock -c` — use
   argv; `--out`/evidence roots stay repo-contained.
10. `route_claim` stays `none` unless 27/27 beats are driven with tokens;
    a partial is reported as a partial.
11. Rebuild the import cache (`--headless --path game --import`, gitignored
    state only) after any re-extract/normalize before trusting
    `ResourceLoader.exists` probes — fresh dumps invalidate it silently
    (M2-adjacent cubemap `face files resolve` red herring, Wave-1).
12. A one-frame post-equip pose assert measures host frame pacing, not the
    game (0.2 s crossfade × unbounded delta); do not tune it to go green —
    adjudicate in #81 first.

## 9. Evidence map

- Wave-1: PR #78 (per-issue acceptance criteria + 62 resolved threads);
  final 63-gate logs in `docs/reports/logs/final/` (committed);
  M2.3 tracking issue #81; ledger bound noted in `docs/FIDELITY_GAPS.md`.
- Phase 3C wave: `docs/reports/phase3c-route-unblock-20261128.md`; triage:
  `docs/reports/phase3c-triage-20261128.md`; S12 A/B:
  `docs/reports/s12-spawn-ab.md`; route evidence:
  `docs/reports/logs/p0b-route-driver/phase3c_route/`.
- GPU look: `docs/reports/phase3-gpu-20261128.md`; instruments:
  `docs/reports/phase3-played-route-instruments.md`.
- Fidelity tracker: `docs/FIDELITY_GAPS.md`; issues #13, #70–#76, #81.
- Operating rules and the full trap list: `AGENTS.md`.

## 10. Definition of done for the next wave

```bash
git status --short                       # clean
build/qa/run_final_gates.sh              # 72/72, no expected failure
make audit                               # exit 0
make gate-ratchet                        # PASS at the new measured_on
```

Then, in the same wave: update `docs/FIDELITY_GAPS.md`, a
`docs/reports/<wave>.md` with measured evidence, and this handoff (HEAD,
gates, open work); raise floors; land through a PR.

## 11. What landed in Wave-1 (PR #78, merged as `a48f5ae`)

Three lanes + four review rounds; 62 review threads, 0 open at merge;
`FINAL_GATES PASS gates=63` at `3424544` (logs committed in `57638ef`).

- **T1 economy (#69, P1):** `SaveSystem.bank_payout()` is idempotent over a
  bounded applied-`match_id` ledger (cap 128, oldest evicted; corrupt ledgers
  rebuild from the trusted `last_match` anchor; blank ids never ledgered).
  Match ids canonicalize strip-cut-strip so padded and overlong-boundary
  replays are duplicates (suite 90: 90.48–90.83). Same-second restarts get a
  per-process token in `loot_run_id` (map-seconds-serial-token; #71 part —
  A11/A17 remainder stays in the T3 lane). Bounds: corrupt ledger anchors
  only the latest id; evicted ids can re-bank. Both documented, not regressions.
- **T4 toolchain (#72, no gameplay impact):** Oodle ZIP+lib SHA-256 pinned and
  verified pre-load (streamed hash, bounded+timed fetch, install-race falls
  through to re-verification; `GetTempFileName` replaced per Sonar S5445);
  `tools/godot` allowlists 4.7.2 by version+hash on the canonical path
  (version-only elsewhere — comment states the exact guarantee);
  `global.json` pins SDK `10.0.404` + locked restore (incl.
  `RestoreLockedMode`); CI pins (`ubuntu-24.04`, exact Python, SHA-pinned
  actions). `test_toolchain_pins` 72/72 with a live mount-stage positive
  control. CVE watch stays upstream (Godot/FFmpeg/ImageSharp — bump pin +
  hash + stamp together, never the version alone).
- **T5 gates (#73):** export-preset guard enforces the exact
  `scenes/review/**` token in every `preset.<N>` (runner pins checks=9,
  floor 2→9 on live 9-evidence); consumer allowlist schema +
  schema+rules dual failure; schema verifiers wired into `make audit`
  (audio/wwise/devices/anims + central manifest, incl. unparseable and
  foreign-schema fail-closed); baseline attestation with tip-derived
  `prev_sha`, structural bootstrap validation, and an `APPROVED_BY`
  allowlist (plus Makefile parse-time metachar guards for `APPROVED_BY`
  and `REASON`). Attestation entries are self-review-marked-pending-PR
  per in-repo precedent; authenticity still needs the branch ruleset +
  human review.
- **Review-driven extras:** niagara missing-dump omission (runtime counts
  them missing) + generated/total split in `cache_stats()`; linux-build
  fails closed on missing `niagara_overrides.json`; bootstrap runs
  `check-schemas` first; `run_final_gates` M2 gate pins `--fixed-fps 10`
  (repeatability setting for the #81 frame-pacing issue, not a fix);
  sidecar `path.s3tc=` dest parsing in suite 82; `DOTNET_ROOT`
  overridable; export-preset guard comment renumbered.
- **Refresh protocol (integrator, merged HEAD):** `make build-extractor`
  → `make extract` (writes pinned `extract_report.json`) → `make normalize`
  (+ `make anims`, 995/995) → `make audit-refresh-stamps
  REASON=... APPROVED_BY='reviewer:<name>'`. The last two refreshes used
  self-review-pending-PR approval; a normal `make audit` is green.
  After any re-extract, rebuild the import cache before trusting
  `ResourceLoader.exists` probes (trap 11).
