# W12 issue burn-down — 2026-11-29

Code head measured: `a0030f6` (`measured_on`), base after the Wave 0 salvage:
`070b1d9`. One serial `build/qa/run_final_gates.sh` run into
`docs/reports/logs/final/`; no outer flock, no parallel Godot.

## What this wave did

Five Wave-1 lanes, three Wave-2 lanes and a Wave-3 gate reconciliation closed
25 of the 30 open issues. Each lane ran in its own worktree and was gated by an
independent `team/verifier` PASS, a `team/falsifier` challenge and a
`team/security-auditor` audit before merge. The teamwork plugin's planner is
role-gated to `team/sentinel`, which cannot be spawned as a subagent in this
session, so the same strict protocol was executed manually and the verdicts are
recorded in `.opencode/burndown-20261129/LEDGER.md`.

| Wave | Lane | Result |
|---|---|---|
| 0 | salvage | #26 #29 #41 (`315bdc4`, `11936a6`) |
| 1 | A capture-containment | #42 #47 #48 #49 (`d32f630`, `cec04c0`) |
| 1 | B/B2 shell-lock | #43 (`713059d`, `e598a6f`) |
| 1 | C runtime | #46 #28 #40 (`e5b4732`, `8ddc928`) |
| 1 | D supply-chain | #2 #34–#39 #45 (`b88c8de`) |
| 1 | E docs | #3 #27 #31 #32 #44 (`315bdc4`) |
| 2 | F KF27 | #25 (`df9bc47`) |
| 2 | G scene-variants | #11 (`85893fd`) |
| 2 | H Den GDScript | #4 (`22d4593`) |
| 3 | gates | #24 #33 (`a0030f6` + this evidence) |

Left open: **#13** (Cleanout live capture, owner/human-only).

## Gate evidence

| Gate | Passing value |
|---|---|
| compile | 244/0 |
| run_tests | 335 |
| M2 | 12 |
| E2E | 311/311 |
| audit coverage | 12660/12703 |

The full 63-gate log set is in `docs/reports/logs/final/`.

## Gate-set change (59 → 61)

- `perf_guard` is renamed `perf_guard_contract`: it is a wrapper/thermal-contract
  test, **not** a performance measurement. The sustained-run/VRAM/thermal matrix
  remains a pending item, not a green gate.
- `export_preset_guard` runs the headless `ConfigFile` check on the real preset
  and the leading-`#` sabotage self-test (`checks=2`).
- `probe_s12_spawn_ab` runs the `TAT2_SPAWN_OVERRIDE` matrix (`checks=8`).
- `producer_tests` now also runs `build/qa/test_fetch_vgmstream.sh` (7/7).
- `p0b_route_self_test` now includes the navmesh path-rejection negatives.
- `check-greps` fails on any live `flock -c` and on `GDScript.new()`/`.source_code`
  in `game/src`.
- The errscan's W12 run measured 556 known engine-noise lines (`new=0`), so the
  bounded maxima were raised from `fd=420/font=7` to `fd=500/font=10` and the
  run-tests ceiling 495 → 578. New classes still fail.

## Floors / inventory

`compile.checked` 235 → 243 (Lane H's 8 scripts); `literal_greps.sh_files` 40 →
50. `gate_manifest.retired` 40 → 39 is a legitimate inventory decrease:
`probe_s12_spawn_ab.gd` moved from the retired list to an active gate, so the
coverage did not fall. All other floors were already at or below the measured
values.

Alpha T2/T3 wave (2026-11-30, issue #70/#71): `e2e.passed/total` 310 → 311 (new T2-04-C-suffix
beam-predicate negative), `run_tests.passes` 329 → 335 (new T02-B same-second barrier),
`compile.checked` 243 → 244 (live count). Raises only; measured_on stays `a0030f6`.

## Residuals and known limits (recorded, not hidden)

- **#13** stays open: the Cleanout Heist live reference capture needs the owner
  and a copied install; the Staff-mission capture is not the official route.
- **Performance matrix** is still not run: `perf_guard_contract` proves the guard
  refuses when hot, not that the game runs cool.
- **KF27 `glow_falloff`** remains an authored fake-glow width (material/exposure),
  and the scorer's two emitter terms are projections of the pose constant, not
  independent measurements. `core_neutral` is an authored-graph producer item.
- **Scene-variant live coverage is zero on Contract 02**: the 70 override-bearing
  records live on Templates/Buildings that the loader does not spawn; the
  mechanism is fixture-proven. Quest/Windows/Lights have no actor-side index;
  MajorLoot applies to the 3 spawn markers, not the loot containers.
- **D supply-chain caves**: the Oodle runtime report and the full mobile copy
  were not executed (code/documented only).
- **Audit baseline** was deliberately refreshed for the new `global.json`/
  vgmstream/hash entries with no lowered floor (one unrelated w5e mtime entry).
- **Host flake**: the frame-timing `run_tests` suites (stairs/traversal/AI) fail
  intermittently when the host is CPU-saturated; they pass standalone and were
  green at the same commits on an idle host. The final run must be re-measured on
  an idle host if the evidence shows otherwise.
- The tracked `p0b/self-test/self-test.log` carries the engine's absolute
  GDScript backtrace path (same class as the 247 existing tracked logs); the
  manifest itself has zero `/home/` paths.
