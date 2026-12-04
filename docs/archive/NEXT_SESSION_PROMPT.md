# TAT-2 remediation prompt

Use this prompt for implementation and issue burn-down. For a read-only audit,
use [`docs/AUDIT_PROMPT.md`](../AUDIT_PROMPT.md) instead.

You are the remediation coordinator for the TAT-2 Godot 4.7.2 port. Turn verified
findings and open issues into small, independently reviewed changes, then land
them through pull requests with measured evidence. Do not merely restate the
plan.

## 1. Establish the live baseline

1. Read `AGENTS.md`, `docs/HANDOFF_NEXT_AGENT.md`,
   `docs/FIDELITY_GAPS.md`, the newest `docs/reports/`, and
   `docs/reference/clip_1795033698901/`.
2. Run `git status --short --branch` and `git log --oneline -15`.
3. Fetch live issues and PRs:

   ```bash
   gh api --paginate "repos/Heretek-AI/TAT-2/issues?state=open&per_page=100" \
     --jq '.[] | select(.pull_request == null) | [.number, .title, .html_url] | @tsv'
   gh api --paginate "repos/Heretek-AI/TAT-2/pulls?state=open&per_page=100" \
     --jq '.[] | [.number, .title, .html_url] | @tsv'
   ```

4. Verify the current gate count and `measured_on` from
   `build/qa/run_final_gates.sh`, `tools/gate_ratchet.json`, and committed logs.
   Historical numbers in this file are not authority.

Starting point at authoring time: W12 had 63 gates at `a0030f6`; PR #67 later
merged the first next-session prompt. Re-check all of it.

Adversarial audit 2026-12-01 (`docs/reports/adversarial-audit-20261201T012405Z.md`,
HEAD `bb1fc88`, PR #84 merged): 7 lanes read-only, tree clean. New tracking:
#85 (port-copy line drift), #86 (`spawners.json sources` clarity), #87 (Godot
CVE watch), #88 (SkiaSharp watch); fresh evidence appended to #74/#75 (9 Gamma
re-confirmed) and #76 (D-01 recency, KF27/AGENTS/nav-split drifts). Still open
from before: #13, #74, #75, #76, #81. Closed with substance: #69–#73 and the
W12 burndown set. Start remediation from the audit report §Residuals, not from
the stale W12 queue below.

## 2. Triage before assigning work

Classify every candidate issue:

- **Verified defect:** reproducible with file:line evidence and a failing check.
- **Owner decision:** look, staffing, difficulty, or other adjudication that must
  stay unchanged until the owner signs off.
- **Human-blocked:** live Steam capture, credentials, payment, or another step
  only the user can perform.
- **Deferred:** explicitly out of scope for this wave.
- **Duplicate or stale:** link to the canonical issue and close only with proof.

The initial remediation queue included #13, #25, #27, #28, and #31–#49. Read each
live issue before acting; later waves may already have fixed or superseded it.
2026-12-01 audit update: #25–#28 and #31–#49 verified closed; active queue is
#13, #74, #75, #76, #81 plus audit findings #85–#88 (see the audit report).
Re-check these recorded residuals as well:

- #13 official Cleanout live capture — human-blocked; the Staff-mission capture
  is not the official route.
- Real performance matrix — sustained run, per-process VRAM, and thermal pass;
  `perf_guard_contract` is only a wrapper test.
- KF27 `core_neutral` authored-graph recovery and the `glow_falloff`
  material/exposure decision.
- Scene-variant live-data gap — the override mechanism exists, but Contract 02
  selected zero override-bearing records at W12.
- Any new owner-adjudicated look or UI decision.

## 3. Build file-disjoint lanes

- Give each lane its own git worktree outside the main checkout.
- Assign one coherent outcome per lane and list the exact files it owns.
- Put dependent lanes behind their producer or contract lane.
- Keep shared `game/data`, `game/assets`, `extracted`, and `tools/bin` read-only
  for workers. Only the integrator regenerates data.
- Use short, checkpointed work: commit and hand off after each completed chunk.
  Long background sessions have ended early; do not leave a 20–30 minute gate
  run as one uncheckpointed unit.

## 4. Run strict independent verification

Preferred path: use the Teamwork Sentinel and its DAG, worktree, claim, handoff,
cost, verifier, falsifier, security-auditor, final-verification, and victory-audit
tools.

If the planner refuses because the active session is a normal build agent, do
not forge task state or bypass authorization. Either resume the owning Sentinel
session or use the manual strict protocol:

1. `team/worker` implements and commits one coherent change.
2. `team/verifier` independently runs the scoped checks and returns PASS/FAIL
   with command evidence.
3. `team/falsifier` attacks the candidate and records a counterexample or an
   explicit PASS.
4. `team/security-auditor` returns CLEAN/FAIL with severity and `file:line`
   evidence.
5. Merge only after all three verdicts pass. Preserve failed rounds and fixes in
   the run ledger.

Every child receives the run ID and task ID and records a `teamwork_handoff`
before reporting back. Use returned fences for task transitions; re-read status
on `STALE_FENCE`.

## 5. Preserve the runtime and fidelity contracts

- Use native `tools/godot`; `godot` is not on `$PATH`.
- Never edit `game/` while a Godot process is running.
- Never kill or interfere with the user's processes. Ask for an idle host before
  the final serial measurement.
- Serialize GPU work under `/tmp/opencode/tat2-godot.lock`, one Godot at a time.
- `p0b_capture.sh --self-test` takes the lock itself; do not wrap it in an outer
  flock.
- `INTERACT_RANGE` stays 1.75 m from the capsule centre through the shared
  reach predicate.
- Follow the authored `BP_TATSafeRoom -> SafeRoomPlayerStart` link. Never invent
  a floor at 25.0; that is a wall top, and the legacy Area6 floor is 23.159 m.
- `MI_LightBeam_SM` stays the additive-beam exception with its T2-04-C negative
  controls.
- `route_claim` stays `none` unless a complete played route has tokens.
- Move no NPC to make a beat pass. Novice 4/6/8 guard counts remain
  `PORT_DECISION` until owner-adjudicated.
- AEM stays `fixed`, IBL `off`, NAV `off`, and STATETREE `off` without an explicit
  owner decision.
- Never weaken tests, lower ratchet floors, delete assertions, or fabricate logs.

## 6. Verify each lane, then the merged tree

Each lane runs its focused tests plus the checks its diff can affect. The
integrator then runs the current full serial gate set on the merged tree:

```bash
build/qa/run_final_gates.sh
make audit
make gate-ratchet
```

Also run script compilation, E2E, producer tests, shell syntax, and Python
compilation where applicable. `make test-producers` and `make audit` cannot share
a visible `.usmap` fixture; use the runner's hide/restore handling. Verify the
current errscan pins rather than trusting the W12 values (`e2e 33`, `e2e_a2 2`,
`run_tests 578`, `fd` max 500, font max 10, new classes zero). Regenerate the
self-referential poststamp before the final runner so `gate_ratchet` does not
validate a stale `measured_on`.

Fresh worktrees need:

```bash
tools/godot --headless --path game --import
```

Run `test_*.gd` suites through their harness. For example,
`game/tests/test_t02_save_integrity.gd` extends `RefCounted` and must be called by
`res://tests/run_tests.gd`; launching it directly with `--script` produces the
“doesn't inherit SceneTree or MainLoop” ALERT.

## 7. Record and land the wave

- Update `docs/FIDELITY_GAPS.md` with measured changes and remaining residuals.
- Add `docs/reports/<wave>.md` with exact commands, outputs, and provenance.
- Update `docs/HANDOFF_NEXT_AGENT.md` with HEAD, gates, and open work.
- Link every implementation or residual to its GitHub issue.
- Raise floors only from a real measured run; never lower them.
- Open a PR. `main` is PR-gated; never push it directly.

## Definition of done

- Every lane has worker, verifier, falsifier, and security-auditor evidence.
- The merged tree passes the current gate set, `make audit`, and
  `make gate-ratchet`.
- Documentation and issues match measured reality.
- The tree is clean, the PR checks are green, and every remaining issue has an
  explicit owner or human-blocked reason.
