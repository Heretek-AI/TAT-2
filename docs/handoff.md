# Handoff — 2026-12-08, port-decision/visual pass

Branch `feat/sprint-wave-3`, HEAD `0617950`. PR #448 is open. Stopped mid-final-pass.

## State in one line

The todo list is 9/10 complete; the last item is owner-blocked (`make run` +
`make linux-build` templates). The full gate suite is **not yet green at this head**:
one small uncommitted fix is needed before re-running it.

## Uncommitted work (must be finished first)

`tools/test_wave5_data_qa.py` — one added triage entry:
`build/qa/ablate_foyer.sh` -> "B one-lever foyer ablation (#284)".

Why: `run_final_gates.sh` failed at `test-producers` with
`every unreferenced script is triaged (['build/qa/ablate_foyer.sh'])`.
The entry is added but `make test-producers` was **interrupted**, so it is unverified.
Commit it, run `make test-producers`, then re-run the full gate suite.

## Final-pass status

1. `build/qa/run_final_gates.sh` run 1 at `562983e`: failed only on a stale marker —
   `test_capture_p5_filter` now prints `checks=12` (new #225 self-test), runner pinned
   `checks=11`. Fixed and committed in `0617950`.
2. Run 2 at `0617950`: failed at `test-producers` on the untriaged
   `build/qa/ablate_foyer.sh` (fix above, uncommitted).
3. Poststamp and `check_gate_ratchet --require-logs` have **not** run successfully at
   this head.

Stray untracked logs `error.log`, `make.log`, `playest.log` appeared during the runs;
delete them (they are not repo files).

## Landed this session (verified)

- `1f6ec5d` **#91** desktop light cap 160 -> 193 (owner decision). T07:
  `fair covered=187/189`, `true_dark=0`, `any_point_dark=0`; A/B perf flat
  (12.4 FPS at both budgets). Owner note recorded: old perf numbers were taken
  under thermal throttling (clogged fan, 23 W cap).
- `95cbe9b` **#279** Niagara `mesh` renderer honoured as real geometry:
  `mesh(inst/sys/miss)=748/11/3`, floor `3695/3695`, 37 systems.
- `0046a89` ribbon/decal/component recorded as data-limited (no trajectory,
  0 placed, no child asset).
- `5ccbd7c` **#284** clean foyer/street/safe-room capture poses (24 shots, exit 0);
  scores: foyer +22 %, street −17.4 %, safe room −5.5 %, den map table +9.1 %.
- `7a673d2f` foyer one-lever ablation: GI/AO/model have no effect; `AEM=meter`
  drops 32.0 -> 28.1 vs ref 25.0, so the fixed exposure anchor 1.15 causes ~56 % of
  the delta. Flipping that default is the #26 owner decision — not done.
- `028d6049` parlor red glow traced to authored `FlameColor` (`M_FireMesh`,
  `MI_FireBarrelCenter`); parlor scene luma unmeasured (no placed pose anchor).
- `7c534de` **#282** audio suite 61 checks; countdown 6 x 1.00 s pinned as constants;
  loading buses muted/restored asserted. Open: menu BGM conflict (authored
  `Play_Mus_MainTitleScreen` vs footage silence) recorded as adjudication.
- `562983e` **#225** gem dark = dark pose (0.002 vs 0.075 safe room); prompt clipping
  was an ROI artifact, fixed; `UI_PIXEL_SELFTEST PASS`, filter test 12 checks.
- `9b4cbcb` + earlier: all **34 PORT_DECISIONs** have extracted-data verdicts in
  `docs/reports/port-decision-re-20261208.md`.
- `f44ea03`, `6411f57a`, `9ce58273`, `24af4ea`, `6a66d66`, `0046a89` RE batches.

## Owner-blocked (only you can do these)

1. `make run` with a human watching.
2. `make linux-build` + `make linux-stamp-verify` — no Godot 4.7.2 export templates at
   `~/.local/share/godot/export_templates/4.7.2.stable/`; install them first.

## Next steps, in order

```bash
git add tools/test_wave5_data_qa.py
git commit --signoff -m "chore(qa): triage the #284 foyer ablation script"
make test-producers                      # expect WAVE5_DATA_QA PASS
build/qa/run_final_gates.sh              # no outer flock
build/qa/poststamp_gate_ratchet.sh
python3 tools/check_gate_ratchet.py --require-logs
```

Then hand the two blocked items to the owner. Do not lower a floor, do not weaken a
test; the gate-ratchet floors and `measured_on` currently point at the pre-`95cbe9b`
state and must be advanced only from a clean full-gate run.
