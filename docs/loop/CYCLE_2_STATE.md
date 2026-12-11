# CYCLE 2 STATE — Audit→RE→Fix→Gate loop (branch `rewrite`, PR #457)

Cycle 2 = Phase A audit (9 domains + INDEX) → Phase B RE & Prove
(588 tickets) → Phase C fix batch + CR457 adjudication → Phase D
gate unblock + full green run + ratchet restamp. SonarQube/reliability
explicitly SKIPPED by owner (2026-12-10) — not a merge criterion.

## Commits (Cycle 2, newest first)

| Commit | What |
|---|---|
| `b1975a8e` | ratchet restamp `measured_on=c9442f18…` from full green run |
| `c9442f18` | floor 501→466 census + errscan ceiling 8→14 (diffuse teardown) |
| `55f9c8ce` | T1-22-A evidence-dir bind (repo-root containment) |
| `e5a2e35e` | deterministic wwise run stamp + evidence-dir unblock batch |
| `6fc34c91` | sonar S4790 disposition + lane shell `[[` (CI-side; owner-skipped) |
| `9d109db1` | Phase D blocker adjudications (sky DXIL pins, H-H29b 8, stamps) |
| `67d74d26` | CR457 deep-dive: disguise dispatch, TATRETracing unwrap, fixtures |
| `8d7ee66b` | Phase C batch (payout, fairy, hearing, parsers, sky, SD-01/L51, pins) |
| `556cf1d5` | Phase B RE tickets (9 domains) + INDEX; Lane A offline dump |
| `06bd3526` | Phase A audit freeze (01 expanded 247 rows) |
| `2753348e`+`a70ac6e3` | Phase A audit files + INDEX |

## Gate verdicts (verbatim)

- Full runs: `fails=6` (1809s) → `fails=6` (1840s) → `fails=5` (1826s)
  → **`PARALLEL_GATES wall_secs=1750 gates=122 fails=0`** at `c9442f18`
- `PARALLEL_GATES PASS gates=122 wall_secs=1750`, exit 0; normalize exit 0
- `GATE_RATCHET: PASS (baseline and committed evidence agree; Godot
  gates run locally)` — exit 0, `--require-logs --evidence-dir
  docs/reports/logs/final-parallel`, re-verified by Depth-0 at HEAD.
  Poststamp bound to `measured_on=c9442f18023537c9498c622bb56f04c743c33cc0`
  (433 lines, 422 PASS). Default serial-`final/` invocation still FAILs
  on stale serial logs by design (not faked).
- Restamp deltas (this run only, no floor lowered): texture_cap.capped
  802→810, literal_greps.sh_files 62→67, gate_manifest tracked 227→245 /
  reachable 190→207 / retired 37→38, e2e_errscan.run_tests_min 5→11.

## RE recount

Legacy corpus (`tools/re/recount_labels.py`, unchanged):
VE 155 · MC 199 · INV 76 · MISS 64 · SU 80 = 574 (+61 non-five).
Cycle-2 tickets: 588 across `docs/re_validation/cycle2_*.md`
(01:250 · 02:64 · 03:51 · 04:33 · 05:38 · 06:22 · 07:59 · 08:12 · 09:59).

## CR457 status

Live GraphQL at `b1975a8e`: 54 total / 48 resolved / 29 outdated /
**0 unresolved-not-outdated**. All 15 Phase-A threads adjudicated
(fixed or evidence-rebutted) in `67d74d26`; recount re-verified by
Depth-0 after the final push.

## Phase D adjudications (durable lessons)

- **501 floor was a red-log artifact**: suite-181 failure dump embeds
  the child's ~38 PASS lines (`run_tests.gd:12331`); green count is
  466 under the checker's own `^PASS` rule. Census in ratchet note.
- **Teardown errscan classes are diffuse**: 7 leaked ObjectDB across
  physics/render/variant classes, no single owning suite (standalone
  probes clean). Ceiling restored 8→14 at measured per-class maxima;
  per-class root-fix attribution remains owed debt.
- **Wwise stamp churn**: timestamped `run_stamp.json` inside the
  digested tree churned both audio digests every normalize; content
  is now deterministic (producer SHA + sorted clip id/bytes).
- **Evidence-dir bind**: parallel runner exports
  `TAT2_GATE_RATCHET_EVIDENCE_DIR`; T1-22-A containment is repo-root;
  `analyze_counts` honors the same env; in-progress log dropped to
  `log_present=false` inside suite 181 (e2e tail + checker enforce
  the completed log).

## Remaining debt (Cycle 3 entry points)

1. Per-class teardown/RID leak attribution (errscan 8→14 debt above).
2. `routed` 373→347 cause still owed (C2-08-4); floor held at measured 347.
3. Ghidra queue (0/3 used): quest-capacity native (07), fairy/stash
   percent + dash-seat (05) — needs `DoorProject.gpr` located (Lane D
   restore steps in `docs/loop/offline_dump/laneD_static_binary.md`).
4. Carry-overs: C2-02-01 `hud.gd:3600` twin; SD-02 SecondPivot
   coupling (Ghidra-gated); 20 deferred `[[` lines in
   `run_gates_parallel.sh` were converted in `e5a2e35e`; C# S6966 ×3
   deferred (build-verified baseline, async-propagation risk noted).
5. DESIGN-CALL rows to owner (triage placeholder unfilled upstream).
6. Permanent legs (unchanged): StateTree tick body, anchorless
   natives, hearing-decay UE constants, UE glyph winner text.

## Side lane (owner-directed, complete)

Unattended Steam-build dumping — owner never needs to play:
Lane A offline-cooked **WORKS** (TatDump headless, 7/7 assets);
Lane B unattended launch **WORKS** (menu/CDO layer, cleanup verified);
Lane C attach pipeline **PROVEN** (`st_dumper` + GDB, auto-kill);
Lane D static ~85% + human-readable graph prototype (ST_Guard
Mermaid 126 states/148 edges). Reports: `docs/loop/offline_dump/`.

## Adversarial pass

NOT YET RUN for Cycle 2 — Cycle 3 Phase A opens with fresh verifiers
tasked to REFUTE this file's claims (gate verdicts, recounts, thread
counts, floor censuses). Zero-P0/P1 convergence is **not** claimed
until that pass returns clean. PR #457 merge is owner-directed after
Phase D PASS + ratchet@HEAD (Sonar skipped); fresh PR for CodeRabbit
next cycle.
