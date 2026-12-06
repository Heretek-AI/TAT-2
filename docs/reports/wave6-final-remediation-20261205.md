# Wave 6 Final Remediation Sign-Off — 2026-12-06 (`84d35ccb`)

**Branch:** `docs/final-remediation-batch-d`
**Code commit (`measured_on`):** `84d35ccb` (`84d35ccb1b679a0dde3f8b4f184c1b585ad88212`)
**Scope:** Waves 0–6 final remediation sign-off covering Batch B (`#351`), Batch C (`#352`), and Batch D (`84d35ccb`), verified by a full serial `72 / 72` run of `build/qa/run_final_gates.sh`.

## 1. Batch D Fixes & Gate Alignments (`84d35ccb`)

- **Runner & probe alignment:**
  - `game/tests/probe_turret_tracking.gd`: aligned `SPOTTED_COLOR` expectation with the landed `security_turret.gd` orange/amber spotted beam colour (`#337`).
  - `build/qa/run_final_gates.sh`: `_gate_body` stages logs to `${log}.running` and atomically promotes after `_safe_output_file` verification; `probe_den_ui` updated from `DEN_UI PASS checks=10` to `DEN_UI PASS checks=11` (accounting for the 11th gramophone check added in Wave 5 `16caf838`), matching `tools/check_gate_ratchet.py` and `tools/gate_ratchet.json`.
- **Root-cause E2E parity fixes:**
  - `game/src/devices/goo_pipe.gd` & `game/src/devices/vault_door.gd`: bound authored `mesh_materials.json` PBR materials via `LevelLoader._get_mesh_and_shape` instead of leaving surfaces white/untextured, clearing `A2-WHITE`.
  - `game/tests/e2e/e2e_s2_cleanout.gd`: `S2-19` updated per `AGENTS.md` Rule 3 to accept blank cells on absent Matchmaking/Co-op rows matching UE 5.5 / Steam `KF105` ground truth.
- **Reviewed `e2e_errscan` & log-floor reduction:**
  - Wave 0 `INF-C01` (`ce6c7d50`) eliminated all `570` font `ERROR:` lines (`Parameter "fd" is null.` max `560`, `Parameter "_get_font_data(p_fonts[i])" is null.` max `10`) from `run_tests.log` (measured `0` occurrences of both classes on live complete `run_tests.log`, leaving `10` total: `3` `Parameter "material" is null.` + `5` intentional `[save_system]` corrupt-save negative-test errors + `1` `Condition "!is_inside_tree()"` + `1` `RPC 'request_run_resolved'`).
  - Lockstep reviewed reduction across `build/qa/e2e_errscan_allowlist.txt`, `build/qa/e2e_errscan.sh`, `build/qa/errscan_minima.json`, `build/qa/test_e2e_errscan_min_tamper.sh`, `build/qa/run_final_gates.sh`, `tools/gate_ratchet.json`, `tools/check_gate_ratchet.py`, and `game/tests/test_tests_integrity_wave4.gd`: `run_tests` ceiling lowered `580 -> 10`, tamper minimum lowered `482 -> 5` (preserving fail-closed rejection of gutted 0-error logs while leaving headroom for remaining `#385` error cleanup), and `LARGE_LOG_MIN_LINES["run_tests"]` adjusted `3000 -> 1800` (live `run_tests.log` shrank from ~3.6k to `2156` lines with backtraces gone).

## 2. Full 72-Gate Serial Run (`84d35ccb`)

Executed `bash build/qa/run_final_gates.sh` serially on `84d35ccb1b679a0dde3f8b4f184c1b585ad88212` (`pgrep -a -i godot` empty before and after):

```text
FINAL_GATES PASS head=84d35ccb1b679a0dde3f8b4f184c1b585ad88212 gates=72
```

All `72 / 72` gates exited `0`:

| Gate | Measured (verbatim) |
|---|---|
| compile | 323 / 0 (`scripts checked: 323, broken: 0`) |
| run_tests | 408 (`SUMMARY: fails=0`, `408` `^PASS:` lines, `2156` log lines) |
| M2 | 22 (`M2_SUMMARY: fails=0`, `22` `^PASS:` lines) |
| E2E | 311 / 311 (`SUMMARY: fails=0 passed=311 total=311`) |
| e2e_a2 | `SUMMARY: fails=0 passed=22 total=22` |
| e2e_p2 | `P2_SUMMARY: expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0` (`SUMMARY: fails=0 passed=17 total=17`) |
| e2e_errscan | `E2E_ERRSCAN PASS e2e=32/33 e2e_a2=1/2 run_tests=10/10 new=0` |
| gate_manifest | `GATE_MANIFEST: tracked=185 reachable=147 retired=38 orphans=0` / `GATE_MANIFEST: PASS` |
| probe_den_ui | `DEN_UI PASS checks=11 fails=0` |
| probe_turret_tracking | `TURRET_TRACKING_SUMMARY: fails=0 passed=14` |
| probe_geometry_placement | `GEOM_PROBE checks=9 fails=0 pending_regeneration=0` / `GEOM_PROBE PASS` |
| nav_runtime_probe | `NAV_RUNTIME_PROBE checks=97 fails=0` |
| probe_niagara | `NIAGARA_PROBE PASS` (`3695` active / `3695` authored / `107` files / `37` systems) |
| runtime_smoke | `RUNTIME_SMOKE_SCAN PASS exit=124 errors=0 raw=0 allowed=0 script_errors=0 shader_errors=0 mission_ready=1 reason=ok` / `RUNTIME_SMOKE PASS` |
| string_audit | `UI_STRINGS total=387 routed=387 authored=282 routed_authored=282 invented=105` / `UI_STRINGS GATE PASS routed=387 authored=282 invented=105` |
| literal_greps | `LITERAL_GREPS PASS code_hits=0 ui_rating_literals=0 flock_c_hits=0 files=130 sh_files=60` |
| audit | `12664/12703` (`AUDIT PASS`, `baseline: matches tools/audit_baseline.json`) |
| texture_cap | `capped: 803`, `alpha-critical (kept full-res): 1`, `within cap: 775`, `offenders: 0`, `texture cap check: OK` |
| perf_guard_contract | `PERF_GUARD_TEST PASS checks=87 fails=0` |
| export_preset_guard | `EXPORT_PRESET_GUARD SELFTEST PASS checks=9 fails=0` |
| gate_ratchet | `GATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)` (`72` gates / `67` ratchet bindings) |

All remaining gates (`probe_p1_*`, `probe_guard_positions_*`, `probe_collision_*`, `probe_lock_inventory`, `probe_safe_dressing`, `probe_turret_120_122`, `wave2_probes`, `probe_statetree_shadow`, `probe_door_walk`, `probe_viewmodel_truth`, `probe_mirror_split`, `probe_blackjack_race`, `probe_device_meshes`, `probe_gc_destruction`, `test_gc_break_trigger`, `test_w10a2_*`, `test_beam_geometry`, `test_roof_collision`, `probe_leak`, `parity_only`, `test_audio_control`, `test_vo_director`, `probe_auto_exposure`, `probe_cubemap`, `probe_p5_ui`, `test_capture_p5_filter`, `probe_den_spawn`, `probe_den_window`, `probe_route_npcs`, `probe_den_script_leak`, `probe_scene_variant_overrides`, `p0b_*`, `runtime_smoke_scan`, `producer_tests`, `test_e2e_errscan_min_tamper`, `test_check_nav_census`, `test_analyze_counts`, `probe_s12_spawn_ab`) also exited `0` (`docs/reports/logs/final/final-summary.txt`).

## 3. Ratchet Floors (`tools/gate_ratchet.json`)

Raised on live `84d35ccb` evidence (`measured_on=84d35ccb`, `report=docs/reports/wave6-final-remediation-20261205.md`):

- `compile.checked`: `317 -> 323` (`broken: 0`)
- `run_tests.passes`: `402 -> 408` (`fails: 0`)
- `m2.passes`: `21 -> 22` (`fails: 0`)
- `gate_manifest.tracked`: `179 -> 185`, `gate_manifest.reachable`: `141 -> 147` (`retired: 38`, `orphans: 0`)
- `literal_greps.sh_files`: `57 -> 60`
- `probe_geometry_placement.checks`: `7 -> 9` (`fails: 0`, `pending_regeneration: 0`)
- `string_audit.authored`: `199 -> 282`, `string_audit.routed`: `311 -> 387` (`string_audit.invented` ceiling retained at `112`; live `105`)
- `probe_den_ui.checks`: `10 -> 11` (aligned in Batch D)
- `e2e_errscan`: `run_tests_ceiling` `580 -> 10`, `run_tests_min` `482 -> 5` (reviewed `INF-C01` font-error disappearance)

## 4. Not Verified

- Interactive client launch (`make run`) was **not verified** (no human watcher present).
