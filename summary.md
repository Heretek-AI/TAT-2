# summary.md — w4-tests-integrity (audit-20261204-wave4)

## What was done

Made the test/error-scan harness honest (H-H29/H-H30) and fixed the #348
hearing/spotlight/missions-test edges, all in owned files only.

- H-H29a `build/qa/runtime_smoke_scan.sh`: `$ALLOW` is now read (sibling
  `runtime_smoke_allowlist.txt` patterns appended when present; comments and
  blank lines ignored). Removed the unconditional `^ERROR: Parameter "fd" is
  null` allowance — fd-null is counted, not blanket-allowed. Fail-closed on a
  new error class and on allowlist over-subtraction is preserved (both guards
  were already in the script and are now pinned by fixtures).
- H-H29b `build/qa/e2e_errscan_allowlist.txt`: NO delta this lane. The 58
  `hud.gd::_hide_loot_label_if_grouped` deferred-call errors are a `hud.gd`
  root cause owned by `w4-ui`; per spec the line is removed only after that
  fix is merged and verified. Exact line for integration:
  `run_tests\t58\tError calling deferred method: 'CanvasLayer(hud.gd)::_hide_loot_label_if_grouped': Cannot convert argument 1 from Object to Object.`
  Ceilings untouched (33/2/638); no regex widened. The new suite pins that a
  novel error class matches no entry.
- H-H30: removed `h.passed += 1` before `SKIP` in `e2e_tier1_features.gd`
  T1-22-E (skip counts as considered via `total`, earns no pass);
  `probe_geometry_placement.gd` without `--load-map` now prints
  `GEOM_PROBE SKIP …` + `skipped=1` and quits 1 — NO `GEOM_PROBE PASS`.
  `test_m2_player.gd`: header pins no `--fixed-fps` (H-C06 verified live);
  `_update_fp_anim_state` → one real process frame, `_physics_process(0.1)` →
  two real physics frames; all M2 assertions byte-identical.
- #348 hearing (`hearing_occlusion.gd`, hearing only): off-by-one fixed
  (`steps < MAX_PORTAL_PASSES`, exactly 8 passes); exhaustion counts
  `stats().pass_exhaustions` and inspects the remainder (wall blocks, only a
  ray-verified empty remainder stays clear); the 5 cm advance interval is
  cast with the crossed wall excluded (a wall inside it that is not a portal
  blocks; a second portal crossing is adopted and door-checked); the cursor
  never advances past `to` (short tail inspected directly); `_inspect_tail`
  excludes the just-crossed wall; walls beyond `to` are never queried.
- #348 spotlight (`light_probe.gd`): each cache slot stores a light-transform
  signature (registry size, ids, origins, energies, spot/directional bases);
  a moved/rotated spot or directional misses the cache and recomputes.
  Visibility toggles intentionally do NOT invalidate (run_tests §14 depends
  on the 80 ms cache surviving `visible=false`).
- #348 missions test: linked and unlinked spawn assertions now require
  y within [-0.5, 0.5] of the floor top (y=0); H-H22 flag assertions intact.
- New `game/tests/test_tests_integrity_wave4.gd` (behavior-only, synthetic
  fixtures; marker `TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0 checks=30`):
  helper SKIP accounting, the REAL T1-22-E branch with refs absent
  (total+=5 passed+=4 fails+=0), 5 scanner fixtures via OS.execute on the
  real script, allowlist ceiling/novel-class/hud-58 pins, 7 hearing behavior
  checks (exhaustion, 8-pass complement, gap wall, beyond-`to`, pass count),
  rotating-spot + rotating-directional cache recomputation with value change.
- Carried (untouched, per spec): the #348 opening-door acoustic state
  (`swinging_door._start_swing_toggle` sets `is_open` before the leaf clears
  collision) — needs `swinging_door.gd`/interact-lane ownership; NOT edited.
  M2's remaining 20+ private calls need public API on another lane's files —
  see questions.md; nothing weakened.

## What was NOT done

- No `run_tests.gd` registration (integration-owned). Suggested row:
  `["179", "Wave 4 test integrity: scanner/SKIP/hearing/spotlight honesty", "res://tests/test_tests_integrity_wave4.gd", "TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0"]`
  plus extending the strict range to 179 and the compile floor 310→311.
- No `make check-fast` / `make audit` / `make normalize` / `make gate-ratchet`
  / full `runtime_smoke.sh` / full E2E tier (integration owns the one gate).
- No allowlist shrinkage (nothing this lane fixes is an allowlisted class).
- The probe gate binding (`run_final_gates.sh` + `tools/check_gate_ratchet.py`
  expect `GEOM_PROBE PASS` without `--load-map`) now honestly fails: the
  probe emits SKIP + exit 1. Integration must run it with `--load-map` (571
  GLBs) or accept the SKIP marker — do NOT restore the PASS-on-skip.

## Checks run (verbatim, serial Godot, pgrep empty before each)

- `tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd` → `scripts checked: 311, broken: 0` (base 310 + 1 new file).
- `test_tests_integrity_wave4.gd` → `TESTS_INTEGRITY_WAVE4_SUMMARY: fails=0 checks=30` (spot 0.080→0.318, directional 0.080→0.330, computes=2/2; exhaustion blocked_at z=8984.02 = 9th wall; gap blocked_at z=9199.975 = wall B).
- `test_missions_wave3.gd` → `MISSIONS_WAVE3_SUMMARY: fails=0 checks=7` (linked y=0.03, unlinked y=0.03, both inside [-0.5, 0.5]).
- `test_hearing_wave3.gd` → `HEARING_WAVE3 PASS checks=16 fails=0` (Wave 3 green under the rewritten loop).
- `test_hearing_ranges.gd` → `HEARING_RANGES_SUMMARY: fails=0`.
- `test_light_once.gd` → `LIGHT_ONCE_SUMMARY: fails=0` (throttle §14 semantics preserved).
- `test_m2_player.gd` → `M2_SUMMARY: fails=0` (all 21 PASS lines, incl. M2.3/M2.5b touched sections).
- `probe_geometry_placement.gd` (no --load-map) → `GEOM_PROBE SKIP …`, `checks=7 fails=0 pending_regeneration=0 skipped=1`, exit 1 (no PASS emitted).
- `bash -n build/qa/runtime_smoke_scan.sh` → OK; fixtures: clean→exit 0 reason=ok; fd-null→exit 1; novel→exit 1; teardown-only→exit 0; exit-code-0→exit 1 unexpected_exit; with local `$ALLOW` containing fd-null→exit 0 (file removed after; `git status` clean of it).

## Verifier should check independently

- Re-run the six suites + compile on the branch head; confirm 311/0 and all summaries `fails=0`.
- Confirm `git diff` touches only the 8 owned files + new test (no `run_tests.gd`, no `hud.gd`, no `swinging_door.gd`, no `thief_character.gd`, no allowlist change).
- Confirm the probe no-map path emits SKIP (not PASS) and decide the gate invocation update.
- Confirm the hud-58 allowlist line is still present and handed to integration pending the UI fix.
- Review questions.md Q1 (M2 private-call remainder) for follow-up scoping.
