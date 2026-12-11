# Sprint Wave-3 — adversarial remediation + bounded parity lanes (2026-12-08)

Base: `origin/main` `00c1e58b` (PR #411 merged). Integration branch `feat/sprint-wave-3`.
All measurements below are verbatim from runs on this branch head; anything not run is
marked **not verified**.

## Lanes (file-disjoint)

### Lane A — traversal (`feat/w3-traversal`, `7ae18e39`)

- **H1-1 (P1) — loot bag blocked dash/dodge.** Root cause: `_is_carrying()`
  (`game/src/player/thief_character.gd:3933-3939`) ORed `GameState.carried_loot` with the
  held prop, so the first pickup early-returned `_use_dash` (`:3952`) and `_do_dodge`
  (`:3985`) for the rest of the heist. Authored large-carry is slow-not-blocked
  (`GE_CarryingLargeCarryLoot` 0.6 walk / 0.3 climb, Primary = Drop). Fix: gate on
  `carried_prop` only; both multipliers untouched.
  - Fail-pre: `CARRY_GATING SUMMARY: fails=2` (bag-only dash + dodge blocked).
  - Pass-post: `CARRY_GATING SUMMARY: fails=0`; prop-carry still blocks both;
    `large-carry walk 0.600000 / climb 0.300000` preserved.
  - Suite 141 re-pinned both ways (`PROBE_ABILITIES_B1 checks=15 fails=0`, was 13).
- **H1-4 (P1) — grounded crank minted grapple charges.** Root cause:
  `_tick_wire_crank` refunded `+1` and cleared `ability_cooldown` on any completed hold,
  while `can_crank` (`:1694`) is true grounded. Fix: refund only while `is_wire_hanging`
  (cable travel); the channel still ends cleanly.
  - Fail-pre: `H1-4 grounded crank mints no charge (got 2, want 1)` → `fails=1`.
  - Pass-post: `W1A_ZIPWIRE_CRANK SUMMARY: fails=0`; `M2_SUMMARY: fails=0`
    (M2.5 grounded expectation corrected; M2.5b hanging reward unchanged).
- **#254 stairs headroom (Refs, not Closes).** New `game/tests/probe_stairs_headroom.gd`
  measures 1.82 m capsule clearance over stair runs and pins QueryOnly intrusions.
  Measured: `stair_placements=30 queryonly_placements=94` (PeripheryA),
  `violations=5 recorded=5`, `loader_dedicated_queryonly_layer=false`.
  The proper fix is a dedicated QueryOnly physics layer + sight-mask audit, which lives
  outside Lane A's owned files, so the 5 recorded intrusions are pinned and the issue
  stays open (Refs #254).

### Lane B — devices (`feat/w3-devices`, `5f39a4d6`)

- **H4-F1 (P1) — null power requirement invented as `true`.** Four consumers coerced
  `power.require == null` to `true` (`alarm_eye.gd:133`, `noise_alarm.gd:49`,
  `pressure_plate.gd:86`, `security_beam.gd:95`), while the alarm/noise CDOs author no
  require flag at all (census 181 alarm + 136 noise null-require). One policy now holds
  port-wide: **only explicit `require=true` gates; null is ungated.** Authored `true`
  untouched.
  - Fail-pre: `DEVICES_POWER_SUMMARY: fails=9 checks=24`.
  - Pass-post: `DEVICES_POWER_SUMMARY: fails=0 checks=24`.
  - `run_tests` 70.5 re-pinned: a C_3 cut darkens only its **204** explicit-true
    detectors; the 117 null-require consumers stay triggerable; auto-reset re-enables 321.
- **H2-1 (P1) — dead foyer beams `_17/_18/_20`.** Extracted
  `Maps/Guildhall/Guildhall_Gameplay.json` shows their `TATElectricalDeviceComponent`
  serializes **no** `_powerSource` (working beams do, e.g. `_C_0` →
  `BP_PowerSupply_Wall_C_3`). No source id is invented; authored `require=true` semantics
  keep them dark, and the gap is pinned in `test_devices_power_defaults.gd`
  (`H2-1 consumer: sourceless require=true foyer beam stays dark`). KF090 is the crypt
  tripwire set, not these foyer beams, so no fail-open was taken.
- **H2-2 (P1) — invented per-shot cyan arc.** `security_turret.gd:806` spawned an
  electric arc on every shot while the file itself records `fire_vfx.binding="unplaced"`
  and KF053 cyan is the guard baton. Arc call removed; the KF051 muzzle flash stays.
  - Fail-pre: `H2-2 turret shot emitted 1 ElectricArc nodes (invented arc still live)`.
  - Pass-post: `ElectricArc == 0`, `MuzzleFlash >= 1`; `BATCH3_C1 checks=41 fails=0`.

### Lane C — HUD (`feat/w3-hud-gem`, `ce951699`) — **not reproduced, no HUD change**

`game/tests/probe_crank_gem.gd` drives the exact pipeline headlessly. At visibility 0.002
the gem amount reads `0.0020` and selects authored slice 18 (darkest); amount and
`lit_area_fraction` track every target 0..1 exactly; slice selection is monotone and
score-optimal over the full ramp; the crank prompt text is `CRANK [LMB]` at 76 px inside
its 180x22 box with `clip_text=false`.
Verdict: `CRANK_GEM_VERDICT not-reproduced pipeline_faithful=true`. The P5 pixel reading
is consistent with pose darkness over a frame-sized ROI, not a HUD defect. Per spec, no
HUD code was changed; pixel adjudication needs the GPU P5 capture (**not verified**).

### Lane D — VFX/abilities (`feat/w3-vfx-abilities`, `e3c75b8`)

- **#279 slice (Refs).** `niagara_library.gd` now carries each mesh renderer's authored
  `mesh`+`scale`+override materials and each ribbon renderer's `material`+`uv_distribution`
  into `info()` (85 mesh / 35 ribbon renderers). Mesh-only and ribbon-only systems resolve
  authored textures through the same `SpriteMasks.acceptable` gate as sprites, so
  `NS_RainStorm_Debris`, `NS_RainStorm_Debris_BC` and `NS_PressurePlate_Activated` bind
  measured masks (catalogue binds 17 → 20).
  - Fail-pre: `all 85 authored mesh renderers carried … (got 0)` / `all 35 ribbon … (got 0)`.
  - Pass-post: `R1_NIAGARA PASS checks=33 fails=0`; `NIAGARA_PROBE PASS`
    with `authored=3695 active=3695 systems=37` (floor held) and `sprites=10`.
  - Shape/trail instancing stays a recorded billboard fallback (loader-owned); the
    `niagara_fallback_<kind>` census code is untouched. light/decal/component reasons
    unchanged.
- **#276 probe (Refs).** `probe_abilities_gap.gd` enumerates extracted
  `AbilitySet_Player_Tools` GA entries (8), `DT_GearMetadata` rows (26), generated
  `player_tools` keys/sources and the runtime equip registry. The four historically
  "invented" tools (`smoke_bomb`, `slithersap`, `glamour`, `insult_fairy`/`fairy`) all bind
  to authored gear rows plus authored BP tool sources, so none is removed; dispositions
  are cited in the probe header. No new ability implementations.

### Serial lane (`4e94b0ec`)

- **H3-2 (P1).** Both 480 s fallback sites now carry `PORT_DECISION` tags with the
  precedence cite (KF13 override 1200 > authored ladder [1200/600/300] > QG
  EndgameDuration 480/300 > fallback), and `_apply_run_clock` warns once when the
  fallback is chosen. Behaviour unchanged.
  `test_endgame_precedence.gd`: `ENDGAME_PRECEDENCE_SUMMARY: fails=0 checks=11`
  (KF13 wins at every index; ladder beats QG; QG 300 with no index; 480 backstop).
- **H3-8.** `settings_ui.gd` window-mode defaults aligned to the save-system factory
  default `windowed_fullscreen` (fill-defaults, factory defaults, option fallback,
  saved-mode fallback). Save-system apply-path sanitisation untouched.
- **Verify-close evidence:** `test_m2_player.gd` → `M2_SUMMARY: fails=0` (#81);
  `test_loader_hardening_258.gd` → `LOADER_HARDENING_258 checks=17 fails=0` (#258).
- **Suite registration:** 211 (carry gating), 212 (stairs headroom), 213 (device power),
  214 (crank-gem probe), 215 (abilities gap), 216 (endgame precedence).
- **Issue filing:** #413–#433 deduped from the bug-hunt NEW list; #434/#435/#436/#437 from
  the live-playthrough investigation.

## Final gate measurement (end-of-port pass)

Measured on `c9442f18023537c9498c622bb56f04c743c33cc0` with `build/qa/run_gates_parallel.sh`
(`PARALLEL_GATES wall_secs=1750 gates=122 fails=0`, exit 0; logs in
`docs/reports/logs/final-parallel/`).

| gate | value |
|---|---|
| compile | 391 / 0 |
| run_tests | 466 |
| M2 | 22 |
| E2E | 311 / 311 |
| audit coverage | 12664 / 12703 |
| string_audit | routed 347 / authored 273 / invented 76 |
| probe_niagara | 3695 / 3695 |

`measured_on` = `c9442f18023537c9498c622bb56f04c743c33cc0`.

**Floor sync (Cycle-2 Phase D unblock, 2026-12-10).** The `compile` and
`run_tests` rows above were re-synced by hand from `tools/gate_ratchet.json`
(no generator exists): `compile.checked` 386 → 391 (`broken` 0) and
`run_tests.passes` 461 → 501, the Phase-D floors re-based from final-parallel
evidence logs. `measured_on` is intentionally unchanged — it restamps only
from a full green rerun, not from this sync.

**Floor/ceiling adjudication (Cycle-2 Phase D, 2026-12-10, at 55f9c8ce).**
`run_tests.passes` 501 → **466**: census proved 501 was a red-log counting
artifact, never attainable green under the checker rule
(`grep -c '^PASS'` = `grep -c 'PASS:'` = 466 on the green final-parallel log
and on a live `--verbose` rerun; suite PASS-print sites unchanged since
21fba3a0). The inflator was suite 181's own PASS lines dumped into the parent
log by the `right(3000)` failure dump on the mid-flight `fails=3` log
(463 + ~38 = 501). Full census in the `tools/gate_ratchet.json` note.
`e2e_errscan` run_tests ceiling 8 → **14**: 6 teardown classes measured at
1 line each in the latest green log; `--verbose` attribution (7 leaked
ObjectDB instances, no single owning suite) filed as debt in the ratchet
note. `measured_on` untouched.

**Cycle-2 Phase D rerun restamp (2026-12-10, at c9442f18).** Full parallel
run green (`PARALLEL_GATES wall_secs=1750 gates=122 fails=0`, exit 0,
wall 1750s). Floors re-measured from this run's `final-parallel/` logs:
`texture_cap.capped` 802 → 810, `literal_greps.sh_files` 62 → 67,
`gate_manifest` tracked/reachable/retired 227/190/37 → 245/207/38,
`e2e_errscan.run_tests_min` 5 → 11 (measured 11 lines; ceiling 14 exact,
unchanged). All other checker floors captured == floor (compile 391/0,
run_tests 466, M2 22, E2E 311/311, e2e_a2 22/22, audit 12664/12703,
string_audit 347/273/76). No floor lowered. `measured_on` restamped to
`c9442f18023537c9498c622bb56f04c743c33cc0`.

**String floors re-baselined by owner decision.** The previous floors (routed 397, authored
292) were measured on `8c51c107` and no longer match the tree: the base commit `00c1e58b`
measures 376 / 271 on the same generated data, so the shortfall predates Wave-3. Wave-3's only
contribution is −3 routed from deleting three dead `JASPERING HALL` strings. Every
`st_text`/`st_upper` call resolves (zero `authored=0` rows in the per-literal TSV), so 271 is
the number of authored call sites that exist. Evidence:
`docs/reports/final-pass-blocker-20261208.md`. The invented ceiling was tightened 112 → 104.

## Gate state

`build/qa/run_final_gates.sh` at `4e94b0ec` reached `FINAL_GATES FAIL gate=e2e exit=1`:
`FAIL: [T4-14] normal ghost deploy banks 625 … recorded=false best=-1` and
`SUMMARY: fails=1 passed=310 total=311`.

**T4-14 is pre-existing, not Wave-3.** The same failure reproduces on unmodified
`00c1e58b` in a separate worktree
(a sibling worktree hydrated from `00c1e58b`, `fails=1 passed=310 total=311`).

Root cause: the positive control stages a **contract** deploy, and the deploy resolves the
canonical per-map contract row, whose objectives are `done=false` after reset. Extraction
with objectives incomplete correctly banks the getaway but writes no completion row
(`mission_controller.gd` `objectives_done` gate), so the control's `recorded` assertion
could never pass — the test described pre-#383/#401 semantics. A second defect surfaced
once the row was recorded: a successful contract escape banks
`score + authored contract reward` (`build_payout` `money_taken`, SF-04 +£1,000), so the
hardcoded `+625` currency delta was also wrong.

Fix (test-side, no production change, no assertion weakened): complete the live objective
ids before extraction, and assert the banked invariant — currency delta equals the banked
payout's own `money_taken`, `money_taken == score + reward`, and `best_score == 625`.

**FINAL_GATES PASS, poststamp ratchet and the PR are not verified yet** — the re-run is in
progress at the time of writing.
