Run the master loop in `docs/loop/MASTER_PROMPT.md` for `heretek-ai/tat-2` (branch `rewrite`). That file is the full directive — read it first, it overrides anything below. This goal prompt resumes Cycle 2 from durable state, not from chat history.

### Resume state (verify, don't trust)
- Read `docs/loop/CYCLE_1_STATE.md` (Cycle 1 verdicts, commits, debt), then `docs/loop/cycle_2/audit/adversarial_cycle1.md` (3×P1/3×P2/3×P3 — P1 remote-lag already refuted by ls-remote; stale-evidence + thread counts valid).
- `docs/audit_post_rewrite/INDEX.md` + `docs/re_validation/INDEX.md` are the ledgers. Recount: `python3 tools/re/recount_labels.py .` (expect 155/199/76/64/80=574). HEAD will have moved — `git log --oneline -5` + `git status` first; trust them over this text.

### Loop (per master prompt)
Audit (read-only) → RE & Prove (atomic tickets, 5 verdicts, exact UE citations) → Fix & Merge (moratorium, fail-before/pass-after, explicit staging) → Parallel Gate (`build/qa/run_gates_parallel.sh` full, wall time recorded) → `check_gate_ratchet.py --require-logs` → write `docs/loop/CYCLE_<N>_STATE.md` → launch N+1 with FRESH adversarial verifiers tasked to REFUTE the cycle's claims. Phase discipline: never mix audit/RE/fix/gate in one wave.

### Swarm & guardrails
`subagent_depth: 2`; Depth-0 reads only INDEX/state/≤10-line handoffs; Depth-1 disjoint files (`01_parsers 02_ui_hud 03_den 04_world_lighting 05_player_gadgets 06_ai_devices 07_interactables_loot 08_gates_ci 09_merge_validate`); Depth-2 no subagents/heavy gates. Ghidra: shared `DoorProject.gpr`, ≤3 readOnly queries. Runtime evidence: GDB descriptor-walks + `tools/re/st_dumper.py` (UE4SS stalls under Proton). Never weaken/skip/delete tests — pin changes need RE proof cited in-place. Never edit `game/` while Godot runs; never commit extracted/generated/. Enforce floors from LIVE logs only (restamps from subset measures caused the analyze_counts/tamper churn — re-derive, don't guess).

### Cycle-2 entry debt (from adversarial report)
1. Full parallel gates at HEAD to PASS (tail chain proven subset-green: run_tests/e2e/errscan/audit/ratchet), floors restamped from THAT run's logs only.
2. CR457: 21 unresolved non-outdated threads (54 total) — resolve verified-closed (gates/infra after `ec492eb`), fix-or-rebut the new #48–54 batch (runner results-file, guard hearing, quest Major slot, fairy roll, disguise dispatch, TATRETracing lua×2); sweep remaining Minor FIX-NOW rows per `docs/audit_post_rewrite/CR457_MINOR_TRIAGE.md`; DESIGN-CALL rows (15) to owner.
3. Remaining PROVEN-FIXABLE/QUESTIONABLE from `docs/audit_post_rewrite/PORT_DECISION_INVENTORY.md`.
4. Write `docs/loop/CYCLE_2_STATE.md`; `FINAL_CONVERGENCE.md` ONLY on a clean adversarial pass (0 P0/P1, 0 regressions, full-gate PASS). Permanent legs (StateTree tick body, anchorless natives, hearing decay, glyph winner) stay recorded — don't re-litigate.

Start: read master prompt + state files, seed to-dos, launch adversarial Cycle 2.
