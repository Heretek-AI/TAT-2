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
| 64 | game/src/core/net_manager.gd:505 | Use the door's lateral-side rule when broadcasting its angle. | FIXED | `swinging_door.front_side_for_position(p)` (0.001 m deadband → remembered `_open_sign`, else sender side, mirrors `_update_open_sign`); `_sender_front_side` delegates via `has_method` before legacy `dot>=0`. Evidence: `PASS: CR457 lateral sender resolves to remembered back side (dot==0 deadband)`; `WAVE2_LANE_E PASS checks=42 fails=0` |
| 70 | game/src/interact/swinging_door.gd:891 | Reconcile the swing angle when the open state already matches. | FIXED | `apply_remote_toggle`: idempotency key is now (state AND target) — settled door at opposite angle retargets via `_begin_swing()`; agreeing state+target stays no-op. Evidence: `PASS: CR457 side-change remote event retargets settled door to -90 (rot=-1.571)`; `PASS: CR457 agreeing remote event stays a no-op at -90 (rot=-1.571)` |
| 143 | game/src/interact/swinging_door.gd:923 | Retarget the tween when the authoritative side changes. | FIXED | Same `(state,target)` guard captures `prev_sign` before overwrite; mid-tween side disagreement falls through to kill+`_begin_swing()`. Evidence as #70; nearest suites: `P1_DOORS checks=49 fails=0`, `W10_LOCKS_SUMMARY: fails=0 checks=25`, `WAVE2_LANE_D_SUMMARY: fails=0 checks=38`, `W4_INTERACT_DEVICES_SUMMARY: fails=0 checks=43`. Pre-existing (identical on stashed baseline): standalone `test_t10_gameplay` `SCRIPT ERROR: Compile Error: Identifier not found: GameState`; `test_w7h_surface_hearing` `W7H_HEARING_SUMMARY: fails=2 checks=108` |

| CR-M6 | game/src/ui/settings_ui.gd:361 | Restore overrides from the snapshot, not from InputContext (duplicate title: "Restore bindings from the snapshot, not from the live InputContext") | FIXED | Verified live: `_current_overrides()` (settings_ui.gd:1258) returns live `InputContext.overrides()`, so revert re-applied the rebound state. Fix: `ctx.call("set_overrides", InputRebinder.overrides_from_settings(_open_snapshot), false)` (settings_ui.gd:~363). Evidence: `check_scripts_compile.gd` exit 0; nearest suite `test_input.gd` → `INPUT_SUMMARY: fails=0 checks=174` (no pre-existing revert pin found by grep). |
| CR-M6 | game/src/ui/settings_ui.gd:363 | Restore the effective mobile quality tier during Revert (duplicate title: "Restore the MobileProfile tier when reverting mobile quality") | FIXED | Verified live: `_cycle_quality` mutates MobileProfile tier + cache + runtime; `_revert_changes` only restored the dict, leaving effective tier/cache stale. Fix: on mobile, `MobileProfile.set_tier(tier_from_key(s.mobile_quality), SaveSystem)` + `apply_runtime(get_tree())` in `_revert_changes`. Evidence: same compile exit 0 + `INPUT_SUMMARY: fails=0 checks=174`; no pre-existing mobile-revert pin found by grep. |
| CR-M7a | game/src/core/tat_sky.gdshader:103 | Select interpolation from the segment's starting key | FIXED | UE stores InterpMode on the segment-starting key (`game_data.gd:419` `_eval_keys`; `tools/parse_curves.py:67`). Fix: `weather_visuals.gd:553-558` now packs start-key flags (`_lin[0..2]`/`_lin[3..4]`, was `_lin[1..5]` dropping key 0); shader param/comments renamed `end_linear`→`start_linear`, packing comment corrected (`tat_sky.gdshader:69-72,94-97,103`). Fail-before: `FAIL: CM7-3 uploader does not pack start-key linear0`, `FAIL: CM7-4 ... linear1`, `CR457_SKY_WEATHER_SUMMARY: fails=6` (exit 1). After: `CR457_SKY_WEATHER_SUMMARY: fails=0` (exit 0), new `game/tests/test_cr457_sky_weather_minors.gd`. |
| CR-M7b | game/src/core/tat_sky.gdshader:136 | The final sky-gradient segment uses the wrong interpolation flag | FIXED | Same root packing defect at the last segment. Shipped data (`game/data/generated/weather/*.json`): keys 0-4 `Cubic`, key 5 `Linear` (48 channels; per-key census `{0: Cubic×48, 4: Cubic×48, 5: Linear×48}`) — old end-key pack fed the terminal key's `Linear` into segment 4; start-key pack uses key 4's `Cubic`, terminal flag now never read. Evidence: `PASS: CM7-2 final segment uses lin1.y (starting key 4)...` (see CR-M7a). |
| CR-M7c | game/src/core/weather_profile.gd:715 (+ dup "Do not report authored false values as invalid") | Do not count valid false visibility values as invalid data | FIXED | `sky_clouds_visible` (`weather_profile.gd:711`) and identical `moon_disc_visible` (`:1172`) counted authored `false` via `_invalid_note`. Fix: `raw is bool` → `return bool(raw)` uncounted; absent/null + wrong-typed still fail closed + count (type-guard also fixes pre-existing `String == bool` abort that skipped the count). Fail-before: `FAIL: CM7-6 authored false counted invalid: 0 -> 1`, `FAIL: CM7-8 authored moon false counted invalid: total 2`. After: `PASS: CM7-5..CM7-12`, `fails=0`. Census `{'True': 7, 'False': 5, 'None': 4, 'ABSENT': 1}` — 5 presets previously logged spurious invalid warnings. Nearest suites: `SKY_FALLOFF_SUMMARY: fails=0`, `STREET_SKY_PROBE: fails=0 passed=28`, compile exit 0. |

## DESIGN-CALL (list only, no edits)

_(filled live; incl. alarm-eye tilted tracking, slip civilian knockdown interface, test-strengthening philosophy)_

## Blockers

_(verbatim blockers here)_
