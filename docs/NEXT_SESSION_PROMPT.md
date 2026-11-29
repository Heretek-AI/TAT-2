# TAT-2 next-session handoff prompt

> Authored after the W12 merge at `879f8be`. Re-check live `main`, open issues, and open PRs before acting.

You are taking over from here. Your job is to orchestrate the next TAT-2 work wave in the same format as the W12 issue burn-down: inspect the current tree and open issues, split the work into file-disjoint parallel lanes, run strict independent verification per lane, merge in dependency order, then produce one serial final gate run with committed evidence.

## Current state

- `main`: `879f8be`, clean, 0 open PRs.
- Issues: 29/30 closed. Only #13 remains open — the official Cleanout Heist live reference capture. It is owner/human-only; the Staff-mission capture is not the official route. Do not close or fabricate it.
- Gate set: 63 gates.
- Final W12 run: `FINAL_GATES PASS head=1c13823517a0cdf05f4f5916ca5d9709b36faffb gates=63`.
- Ratchet: `GATE_RATCHET: PASS`, `measured_on=a0030f6`.
- Evidence: `docs/reports/logs/final/`
- W12 report: `docs/reports/w12-issue-burndown-20261129.md`
- Handoff: `docs/HANDOFF_NEXT_AGENT.md`
- Previous run ledger (local/ignored): `.opencode/burndown-20261129/LEDGER.md`
- Previous run plan: session-local under the OpenCode plan directory (`tat2-issue-burndown-20261129.md`).

## Start by

1. Fetch the live open issues and PRs; compare them with the handoff. Do not assume the issue list is unchanged.
2. If new actionable issues exist, group them into parallel, file-disjoint lanes.
3. If no new issues exist, work the recorded residuals instead:
   - #13 official Cleanout live capture — blocked until the owner is available.
   - Real performance matrix: sustained run, per-process VRAM, thermal pass. `perf_guard_contract` is only a wrapper/thermal-contract test.
   - KF27 `core_neutral` authored-graph recovery (`T_Noise2` / `T_Noise_01` / HueShift) and `glow_falloff` material/exposure decision.
   - Scene-variant live-data gap: the seeded override mechanism is landed, but Contract 02 selects zero override-bearing records. No invented content.
   - Any new owner-adjudicated look/UI decisions.

## Orchestration format

- One git worktree per lane, outside the main checkout.
- Lane worker implements and commits one coherent change.
- Independent `team/verifier` returns PASS/FAIL with command evidence.
- `team/falsifier` attacks the candidate and records concrete counterexamples or an explicit PASS.
- `team/security-auditor` returns CLEAN/FAIL with severity and `file:line` evidence.
- Coordinator merges only after all three verdicts land.
- Record every verdict in a run ledger, including failed first rounds and their fixes.
- The formal teamwork planner is restricted to `team/sentinel` and cannot be spawned from a normal build session. In that case, use the same manual strict protocol with worktrees and the `team/*` verification agents rather than stalling on `teamwork_plan`.

## Non-negotiable repo rules

- Never kill, terminate, or otherwise interfere with the user’s processes. The final serial measurement requires an idle host; ask the user if it is not idle.
- `game/data`, `game/assets`, `extracted`, and `tools/bin` are shared/read-only for workers. Only the integrator regenerates data.
- GPU work is serial under `/tmp/opencode/tat2-godot.lock`. One Godot at a time for Vulkan/Xvfb work.
- Fresh worktrees need `tools/godot --headless --path game --import` once.
- `main` is PR-gated. Direct pushes are blocked; land through PRs and the hygiene check.
- Never weaken, skip, or delete a test to go green. Fix the defect or record it with evidence and an owner in `docs/FIDELITY_GAPS.md`.
- Never fabricate measurements. Logs must come from real runs.
- `p0b_capture.sh --self-test` takes the lock itself; do not wrap it in an outer flock.
- `make test-producers` and `make audit` cannot share a visible `.usmap` fixture. The runner already hides/restores `tools/ue4ss/output` around producer tests.
- The errscan pins are currently `e2e 33`, `e2e_a2 2`, `run_tests 578`; `fd` max 500, font max 10, and new classes must remain zero.
- The poststamp is self-referential: regenerate it before the final runner so `gate_ratchet` does not validate a stale `measured_on`.

## Definition of done

- Every lane is verified and merged.
- One serial `build/qa/run_final_gates.sh` run passes 63/63 (or the deliberately updated gate count).
- `docs/reports/logs/final/` contains the real logs.
- `python3 tools/check_gate_ratchet.py` prints `GATE_RATCHET: PASS`.
- `docs/reports/<wave>.md`, `docs/HANDOFF_NEXT_AGENT.md`, and `docs/FIDELITY_GAPS.md` are updated with measured evidence and residuals.
- `git status` is clean, open PRs are zero, and every remaining open issue is explicitly human-blocked with its reason.
