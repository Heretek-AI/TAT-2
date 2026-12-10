# CR457 Minor sweep triage — PR #457

Lead: Depth-1 CR-M2. Source: `/tmp/cr_nested.tsv` (PR #457 review comments,
166 reported by prior pass; file currently 165 newline-terminated rows —
re-count on regeneration). Prior-pass counts (unverified, re-derive live):
FIX-NOW 74 / ALREADY-FIXED 35 / INVALID 3 / DESIGN-CALL 15 / DUPLICATE-OF 39
of 166.

Rules: verify each item against live `file:line` on current HEAD before
editing; FIX-NOW = minimal fix + targeted verification; DESIGN-CALL =
list only; ALREADY-FIXED/INVALID/DUPLICATE = proof line. Never resolve
GitHub threads. Game edits only after `pgrep -f run_gates_parallel` clears
(full gates pid 1290523 held lock at start).

## Status snapshot (live, at skeleton write)

- Branch/commit: see git log in session log; working tree had pre-existing
  `M game/tests/run_tests.gd`, `M game/tests/test_wave2_ai_p1.gd`,
  `?? temp.md` — not owned by this sweep, do not stage them.
- Gates: `1290523 bash -c ... build/qa/run_gates_parallel.sh` RUNNING
  (elapsed 14:10 at first poll). Docs/build-qa edits allowed now; game/** queued.

## Summary counts (prior pass, to be replaced by live recount)

| Verdict | Prior | Live executed |
|---|---:|---:|
| FIX-NOW | 74 | TBD |
| ALREADY-FIXED | 35 | TBD |
| INVALID | 3 | TBD |
| DESIGN-CALL | 15 | TBD |
| DUPLICATE-OF | 39 | TBD |
| Total | 166 | TBD |

## Batch order

1. interaction-selection exclusions
2. settings revert snapshot + MobileProfile
3. sky/weather interp
4. door/net swing
5. gates runner robustness (`build/qa/run_gates_parallel.sh`: unknown `--only`, dead `TAT2_GATE_TIMEOUT`, `.gitignore` evidence dir, route self-test registration, descendant termination)
6. docs mechanical (pipe escapes/recounts/stale refs)
7. probe vacuity guards

## Per-item table

| # | file:line | title | verdict | proof / fix / verification |
|---|---|---|---|---|
_(filled live as items are verified; numbered in `/tmp/cr_nested.tsv` order)_

| CR-M6 | game/src/ui/settings_ui.gd:361 | Restore overrides from the snapshot, not from InputContext (duplicate title: "Restore bindings from the snapshot, not from the live InputContext") | FIXED | Verified live: `_current_overrides()` (settings_ui.gd:1258) returns live `InputContext.overrides()`, so revert re-applied the rebound state. Fix: `ctx.call("set_overrides", InputRebinder.overrides_from_settings(_open_snapshot), false)` (settings_ui.gd:~363). Evidence: `check_scripts_compile.gd` exit 0; nearest suite `test_input.gd` → `INPUT_SUMMARY: fails=0 checks=174` (no pre-existing revert pin found by grep). |
| CR-M6 | game/src/ui/settings_ui.gd:363 | Restore the effective mobile quality tier during Revert (duplicate title: "Restore the MobileProfile tier when reverting mobile quality") | FIXED | Verified live: `_cycle_quality` mutates MobileProfile tier + cache + runtime; `_revert_changes` only restored the dict, leaving effective tier/cache stale. Fix: on mobile, `MobileProfile.set_tier(tier_from_key(s.mobile_quality), SaveSystem)` + `apply_runtime(get_tree())` in `_revert_changes`. Evidence: same compile exit 0 + `INPUT_SUMMARY: fails=0 checks=174`; no pre-existing mobile-revert pin found by grep. |

## DESIGN-CALL (list only, no edits)

_(filled live; incl. alarm-eye tilted tracking, slip civilian knockdown interface, test-strengthening philosophy)_

## Blockers

_(verbatim blockers here)_
