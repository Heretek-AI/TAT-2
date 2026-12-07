# Bughunt Final Sign-Off — 2026-12-07 (`2a626c2b`)

**Branch:** `docs/m12-final-gates`
**Code commit (`measured_on`):** `2a626c2b` (`2a626c2b9eb7f6cb8982c4fc0c4093a1e8d6bed7`)
**Scope:** Bughunt Wave 1 + Wave 2 milestones M04–M11 merged to main (PRs #399–#408), verified by a full serial run of `build/qa/run_final_gates.sh` on `2a626c2b` after one reviewed errscan re-pin (see below).

## 1. Milestone outcomes

- **Prep (#399 `76363e4c`)** — typos authored-token allowlist in `typos.toml`.
- **M06 (#400 `9cebdb2d`)** — #368–#372 vault/goo/turret/case; suite 194.
- **M05 (#401 `07552014`)** — #373,#374,#381,#382,#383 save schema/No-Contract XP/KO; suite 195; b2/audio No-Contract expectations updated to the #383 zeroing (131→110, 150→130).
- **M07 (#402 `c2fb88a5`)** — #375–#378,#386 pad UI/FTUE gating; suite 196. UI files are gdstyle-formatted in that diff, which is why the string-audit routed/authored counts re-baseline below.
- **M11 (#403 `9a6eaee4`)** — #391 `tat_tuning` payload for 25 INI sections; audit baseline re-stamped (attestation `reviewer:JohnSmith`); five zero-caller Progression getters documented inert.
- **M04 (#404 `45aced17`)** — #361–#365 guard KO/£0 keys/slot-5 dash/smoke LOS/noise/prop drop; suite 197; `test_m2_player` slots expectation 4→5 for #363; CodeRabbit threads fixed (light-sector probe points, #254 assert strengthened). #254 zipwire sub-item verified already-passing.
- **M08 (#405 `4b692aca`)** — #379,#380,#387,#388,#389,#390 postmatch spectate/XP, tactical map, Steam copy, HUD/den minors; suite 198; B2.52a updated to spectate-live (KF103); #254 map-table sub-item fixed (per-map pulse in `contract_table_ui.gd`).
- **M09 (#406 `92af0976`)** — #357,#384,#385,#98 VFX tween binding, offline RPC guard, tick/material error elimination, den wardrobe point; suite 199; suite 80.3 fixture parented in-tree; errscan run_tests ceiling re-pinned 10→8.
- **M10 (#408 `4ff8b3a9`)** — #355,#356,#239,#313 compositor leak, smoke alpha ceiling 0.95 + warm rim, volumetric `tat_beam` profile 1 for loader shafts and turret SearchCone; suite 200; four neighbor suites updated to the shader contract; GPU capture caught and fixed a fragment-`return` shader compile error (if/else restructure, recapture clean).

## 2. Full final-gates run (`2a626c2b`)

Executed `build/qa/run_final_gates.sh` serially on `2a626c2b9eb7f6cb8982c4fc0c4093a1e8d6bed7` (no outer flock; `pgrep -a -i godot` empty before the run). The first run stopped at `e2e_errscan` (see §3); after the reviewed re-pin the full suite was rerun and every gate exited 0 except the in-run `gate_ratchet` gate, which fails by design until this poststamp cycle completes (floors/report/measured_on updated below, then `poststamp_gate_ratchet.sh` + `check_gate_ratchet.py --require-logs`).

| Gate | Measured (verbatim) |
|---|---|
| compile | 332 / 0 (`scripts checked: 332, broken: 0`) |
| run_tests | 417 (`SUMMARY: fails=0`, `417` `^PASS:` lines, `2130` log lines) |
| M2 | 22 (`M2_SUMMARY: fails=0`, `22` `^PASS:` lines) |
| E2E | 311 / 311 (`SUMMARY: fails=0 passed=311 total=311`) |
| e2e_a2 | `SUMMARY: fails=0 passed=22 total=22` |
| e2e_p2 | `SUMMARY: fails=0 passed=17 total=17` |
| e2e_errscan | `E2E_ERRSCAN PASS e2e=25/26 e2e_a2=0/2 run_tests=5/8 new=0` |
| gate_manifest | `GATE_MANIFEST: tracked=194 reachable=156 retired=38 orphans=0` / `GATE_MANIFEST: PASS` |
| string_audit | `UI_STRINGS total=389 routed=389 authored=285 routed_authored=285 invented=104` / `UI_STRINGS GATE PASS routed=389 authored=285 invented=104` |
| literal_greps | `LITERAL_GREPS PASS code_hits=0 ui_rating_literals=0 flock_c_hits=0 files=130 sh_files=62` |
| audit | `12664/12703` (`AUDIT PASS`, `baseline: matches tools/audit_baseline.json`) |

All other gates in `docs/reports/logs/final/final-summary.txt` also exited 0 on the rerun (probes, nav, niagara, smoke, texture cap, perf guard, export presets, producer tests, tamper harness).

## 3. Reviewed errscan re-pins (no regex widened, no ceiling raised)

- **run_tests ceiling 10 → 8** (M09, #384/#385): post-fix log measured 0 RPC-on-yourself and 0 `!is_inside_tree()` occurrences; both allowlist lines deleted; minima unchanged (save_system class still pins 5). Mirrored in `e2e_errscan.sh`, `gate_ratchet.json`, and the H-H29b integrity pin.
- **e2e ceiling 33 → 26, tamper min 31 → 24** (M12): merged-HEAD e2e log measured 24 ERROR lines (lambda capture 13 + inside-tree 10 + RID leak 1) with material-null at 0 after the #385 guards; e2e material allowlist line deleted. Mirrored in `e2e_errscan.sh` (script floor + ceiling), `errscan_minima.json`, `gate_ratchet.json`, and the H-H29b pin.

## 4. Ratchet floors (`tools/gate_ratchet.json`)

Re-based on live `2a626c2b` evidence (`measured_on=2a626c2b`, `report=docs/reports/bughunt-final-20261207.md`):

- `compile.checked`: `323 -> 332` (`broken: 0`)
- `run_tests.passes`: `408 -> 417` (`fails: 0`)
- `gate_manifest` tracked/reachable: `185/147 -> 194/156` (retired 38, orphans 0 unchanged; suites 194–200 registered)
- `literal_greps.sh_files`: `60 -> 62`
- `string_audit.routed`: `387 -> 389`, `string_audit.authored`: `282 -> 285` (invented ceiling retained at `112`; live `104`). The M07 gdstyle formatting had split pre-existing prompt calls across lines so the single-line audit no longer counted them (351/247, invented unchanged); CodeRabbit review on #409 flagged lowering floors to accept the incomplete scan, so the split calls in the M07 UI files were rejoined to single source lines (whitespace-only; trailing commas dropped) and coverage was restored before re-measuring.
- `e2e_errscan` ceilings/minima as in §3 (e2e 26/24, e2e_a2 2/0, run_tests 8/5, new=0).
- All other floors unchanged (already ≤ live measured).

## 5. Open remainder

- **#254 stairs ceiling**: root cause measured and recorded (M10): only authored `SM_sf2_bush_03` QueryOnly boxes block the stair run; the loader keeps QueryOnly shapes on layer 1 (documented RE-A1 B5 risk) and the player mask collides. The dedicated-layer fix needs a mask-wide audit outside the bughunt owned sets; #254 stays open with the exact meshes/owners/clearances recorded in the M10 PR body. Zipwire (#254.1, M03/M04) and map-table (#254.3, M08) sub-items are fixed.
- No other bughunt issue (#353–#391, #98, #239, #313) remains open.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
