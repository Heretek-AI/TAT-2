# Wave Report — 2026-12-03: Repository Recovery, Logless Gates & PR #325/#326/#327 Consolidation

**Measured commit:** `87a4a28` on branch `chore/repo-recovery-logless-gates` (consolidation PR targeting `main`).
**Wave 0 re-measure (2026-12-04):** `5cdf216a` on `teamwork/audit-20261204-wave0-w0-integrate-and-gate` (integration of the four Wave 0 repair branches); the ratchet is re-stamped `measured_on=5cdf216a` against this report.
**Wave 1 re-measure (2026-12-04):** `ef2a9873` on `teamwork/audit-20261204-wave1-w1-integrate-and-gate` (integration of the four Wave 1 repair branches + suite registration); the ratchet is re-stamped `measured_on=ef2a9873` against this report.
**Wave 2 re-measure (2026-12-04):** `36e6548e` on `teamwork/audit-20261204-wave2-w2-integrate-and-gate` (integration of the three Wave 2 repair branches + suite registration `171`–`175`); the ratchet is re-stamped `measured_on=36e6548e` against this report.
**Wave 3 re-measure (2026-12-04):** `dfc35ac` on `teamwork/audit-20261204-wave3-w3-integrate-and-gate` (integration of the three Wave 3 repair branches + suite registration `176`–`178`); the ratchet is re-stamped `measured_on=dfc35ac` against this report.

## 0. Wave 0 Re-Measure (2026-12-04)

The finite audit loop (`docs/PROMPT_OPENCODE_TEAMWORK_AUDIT_LOOP.md`) Wave 0 reconciled and repaired
`feat/parity-batch-all`. One serialized gate run at `5cdf216a` measured:

| Gate | Wave 0 measured |
|---|---|
| compile | 295/0 |
| run_tests | 380 (382 `PASS` lines, `SUMMARY: fails=0`) |
| gate manifest | 160 tracked / 121 reachable / 39 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703, `unexpected 0` |

The `M2` and `E2E` floors below were **not re-run** in Wave 0 (out of scope) and still name the
2026-12-03 measurement.

## 0b. Wave 1 Re-Measure (2026-12-04)

Wave 1 closed `H-C01`–`H-C06` plus `H-M21`/`H-H19`/`H-H20`/`H-L05` and registered the five new
suites (`166`–`170`). One serialized gate run at `ef2a9873` measured:

| Gate | Wave 1 measured |
|---|---|
| compile | 302/0 |
| run_tests | 387 (`SUMMARY: fails=0`, five new child suites) |
| gate manifest | 164 tracked / 125 reachable / 39 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703, `unexpected 0` |
| M2 | 21 (suite `166`, `M2_SUMMARY: fails=0`) |

The `E2E` floor below was **not re-run** in Wave 1 (out of scope) and still names the 2026-12-03
measurement. `measured_on=ef2a9873`.

## 0c. Wave 2 Re-Measure (2026-12-04)

Wave 2 closed `H-H01`–`H-H09` plus `H-H21` (audit §3.2 core/rendering/shaders/audio) and registered
the five new suites (`171`–`175`). One serialized gate run at `36e6548e` measured:

| Gate | Wave 2 measured |
|---|---|
| compile | 307/0 |
| run_tests | 392 (`SUMMARY: fails=0`, five new child suites `171`–`175`) |
| gate manifest | 169 tracked / 131 reachable / 38 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703, `unexpected 0` |
| probe_niagara | 3695 active / 3695 authored / 107 files / 37 systems |

The retired count moved `39 -> 38` because `probe_npr.gd` became reachable through suite `173`
(no coverage loss: it is now executed by the gate). `M2` stays `21` (suite `166`); the `E2E` floor
was **not re-run** in Wave 2 (out of scope) and still names the 2026-12-03 measurement.
`measured_on=36e6548e`.

## 0d. Wave 3 Re-Measure (2026-12-04)

Wave 3 closed `H-H10` (dash/dodge horizontal velocity), `H-H11` (hearing portal ray continuation,
authored-extent broad phase, closed-door leaf AABB) and `H-H13` (spotlight cone + global-basis
directional occlusion), and re-pinned the already-fixed `H-H12`/`H-H19`/`H-H20` plus the mission
side of `H-H22`. It registered the three new suites (`176`–`178`). One serialized gate run
(`make check-fast && make test-producers && make gate-ratchet`) at `dfc35ac` measured:

| Gate | Wave 3 measured |
|---|---|
| compile | 310/0 |
| run_tests | 395 (`SUMMARY: fails=0`, three new child suites `176`–`178`) |
| gate manifest | 172 tracked / 134 reachable / 38 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703, `unexpected 0` |
| UI strings | 381 total / 381 routed / 279 authored / 102 invented (`UI_STRINGS GATE PASS`) |
| producer tests | all 35 `== tools/test_*.py` scripts exit `0` (the `&&` chain continued); no `PRODUCER_TESTS PASS` marker (that marker belongs to `run_final_gates.sh`) |
| probe_niagara | 3695 active / 3695 authored / 107 files / 37 systems (floor unchanged) |

`M2` stays `21` (suite `166`) and `E2E` stays `311/311`; neither was re-run in Wave 3 (out of
scope) and still names its last measurement. `measured_on=dfc35ac`.

## 0e. Wave 4 Re-Measure (2026-12-05)

Wave 4 closed the interact/UI/producer/test-integrity findings (`H-H14`–`H-H18`,
`H-H22`–`H-H28`, `H-H29`/`H-H30`, plus `#346`/`#348` edges) across four verified
lanes (`w4-interact-devices` `45d0519d`, `w4-ui` `4e8ab0aa`, `w4-producers`
`10326d62`, `w4-tests-integrity` `6221bf8`) and registered the three new suites
(`179`–`181`). The Sentinel regenerated `game/data/generated` on the main
checkout at the integration head with the six changed producers
(`parse_spawners`, `parse_settings`, `parse_project_ini`, `parse_quests`,
`parse_contracts`, `parse_devices`); no `make normalize` ran in any worktree.
One serialized gate run
(`make check-fast && make test-producers && make gate-ratchet`) at `18d1af4`
measured:

| Gate | Wave 4 measured |
|---|---|
| compile | 313/0 |
| run_tests | 398 (`SUMMARY: fails=0`, three new child suites `179`–`181`) |
| gate manifest | 175 tracked / 137 reachable / 38 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703, `unexpected 0` |
| UI strings | 388 total / 388 routed / 283 authored / 105 invented (`UI_STRINGS GATE PASS`) |
| producer tests | all 36 `== tools/test_*.py` scripts exit `0` (the `&&` chain continued, incl. the new 63-check `test_wave4_producers.py`); no `PRODUCER_TESTS PASS` marker (that marker belongs to `run_final_gates.sh`) |
| parser coverage | `CHECK_PARSER_COVERAGE: PASS producers=4 unclassified=1281 reviewed=12 unreviewed=1269 ledger_only=['parse_project_ini', 'unparsed_ue_systems']` |
| key contracts | `KEY_CONTRACTS PASS files=38 keys=287` |
| e2e errscan | run_tests ceiling lowered 638 -> 580 (hud deferred-call class fixed at its root cause, 0 occurrences measured; no regex widened) |
| probe_niagara | live 3695 authored / 3695 retained / 37 systems (floor 107 files unchanged; no VFX producer changed) |

`M2` stays `21` (suite `166`) and `E2E` stays `311/311`; neither was re-run in Wave 4 (out of
scope) and still names its last measurement. `measured_on=18d1af4`.

**Wave 5 re-measure (2026-12-05):** `d7fdfda` on `teamwork/audit-20261205-wave5-w5-integrate-gate` (integration of the five Wave 5 repair branches + suite registration `182`–`185` + the gate-exposed stale gramophone-pin correction); the ratchet is re-stamped `measured_on=d7fdfda` against this report.

Wave 5 closed the HEAD MEDIUM findings (`H-M01`–`H-M28`) across five verified
lanes (`w5-shaders-core` `2f11c0f4`, `w5-systems-audio-input` `4ab89ca8`,
`w5-player-ai` `9d45590f`, `w5-interact-missions-ui` `e69b10ae`,
`w5-data-producers-qahy` `f8af1963`) and registered the four new suites
(`182`–`185`). No `make normalize` ran in any worktree (`game/data/generated`
is a private copy in the integrate worktree); both changed producers prove
`--check` identical (255 + 8 files), but the audit baseline stamps still name
the pre-Wave-5 producer hashes — `make audit` is green on every leg except
those two stamp lines, which await reviewer attestation (see
`docs/reports/wave5-20261205.md` §8). One serialized gate run
(`make check-fast && make test-producers && make gate-ratchet`) at `d7fdfda`
measured:

| Gate | Wave 5 measured |
|---|---|
| compile | 317/0 |
| run_tests | 402 (`SUMMARY: fails=0`, four new child suites `182`–`185`; suite `156` stale gramophone pin corrected to the authored bare verbs) |
| gate manifest | 179 tracked / 141 reachable / 38 retired / 0 orphans |
| audit | content legs all `OK`, coverage 12664/12703, `unexpected 0`; `AUDIT FAILED: 2 failure(s)` on the two producer-hash stamp lines only (outputs `--check` identical; refresh needs `reviewer:` attestation) |
| UI strings | 387 total / 387 routed / 282 authored / 105 invented (`UI_STRINGS GATE PASS`) |
| producer tests | all 37 `== tools/test_*.py` scripts exit `0` (incl. the new 262-check `test_wave5_data_qa.py`); no `PRODUCER_TESTS PASS` marker (that marker belongs to `run_final_gates.sh`) |
| parser coverage | `CHECK_PARSER_COVERAGE: PASS` (unchanged floors) |
| key contracts | `KEY_CONTRACTS PASS files=38 keys=287` (unchanged) |
| e2e errscan | ceilings/minima unchanged |
| probe_niagara | live 3695 authored / 3695 retained / 37 systems (no VFX producer changed) |

`M2` stays `21` (suite `166`) and `E2E` stays `311/311`; neither was re-run in Wave 5 (out of
scope) and still names its last measurement. `measured_on=d7fdfda`.

## 1. Recovery Scope

- Reclaimed 59 secondary worktrees and stale local/remote branches, returning the repository to a clean single checkout.
- Retired committed `docs/reports/logs/final/` artifacts from git tracking (`docs/reports/logs/final/` added to `.gitignore`); `build/qa/run_final_gates.sh` continues writing full logs locally while CI (`tools/check_gate_ratchet.py` default mode) validates `tools/gate_ratchet.json`, runner/ratchet bindings, and this report without committed logs.
- Decoupled `audit/delta-fidelity/analyze_counts.py` and `build/qa/test_analyze_counts.py` from prose scraping (`AGENTS.md`, `docs/HANDOFF_NEXT_AGENT.md`, `docs/FIDELITY_GAPS.md`); hardened `T1-22-A` (`suite_ratchet_stats`) and `build/qa/test_e2e_errscan_min_tamper.sh` for logless CI while keeping truncated-log checks fail-closed.
- Added `make check-fast` (`check_scripts_compile.gd` + `make test` + `make audit`), refreshed `AGENTS.md` and `docs/HANDOFF_NEXT_AGENT.md`, and added the reusable `PROMPT_MASTER_TAT2_PORT_ORCHESTRATOR.md`.
- Consolidated PR #326 (`RequireVariant` probe suite `150`), PR #325 (audio menu/loading mute + countdown/VO fixes), and PR #327 code fixes (`game/tests/run_tests.gd` suites `148`–`149`, `probe_scene_variant_traits.gd` `_initialize()` shim), regenerated `tools/parse_tables.py` outputs, and refreshed `tools/audit_baseline.json` / `tools/audit_baseline.attestation.jsonl`.
- Updated `game/tests/probe_guard_positions.gd` `EXPECTED_GUARD_POOL["guildhall"]` from `116` to `113` on Novice (`difficulty = 1`) to match UE 5.5 ground truth: `Guildhall_Gameplay.json` gates `BP_MissionSpawner_Character_C_1`, `BP_MissionSpawner_Character_C_12`, and `BP_MissionSpawner_Character_C_29` on `SV_Security_SecondFloorC` (`Difficulty.MasterThief` in `SV_Security_SecondFloorC.json`), which PR #326's `RequireVariant` gate legitimately suppresses on Novice (`116 - 3 = 113`).

## 2. Final Gates (`87a4a28`)

One clean serial run of `build/qa/run_final_gates.sh` at `87a4a28` (`FINAL_GATES PASS head=87a4a289c666921edff22eebf69e0e2de9519480 gates=72`), writing local logs under gitignored `docs/reports/logs/final/`. The 2026-12-03 ratchet was stamped `measured_on=87a4a28`; Wave 0 re-stamps `measured_on=5cdf216a` (see §0).

| Gate | Measured |
|---|---|
| compile | 274/0 |
| run_tests | 367 |
| M2 | 21 |
| E2E | 311/311 |
| E2E A2 | 22/22 |
| P1 probes | SAFE 99 / DOORS 49 / BEAMS 9 / WARD 73 / STREET 31 |
| gate manifest | 145 tracked / 106 reachable / 39 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703 |
| texture cap | 802 capped / 1 alpha-critical kept / 0 offenders |
| e2e errscan | `new=0` (`e2e=31/33`, `e2e_a2=0/2`, `run_tests=511/638`) |
| P5 UI | 54 checks |
| nav / GC / locks | NAV 97/0, GC 55/0, locks 162 = 152 containers + 10 door nodes |
| audio / VO / cream | audio 167/0, VO 64/0, `CREAM_PROOF: GREEN passes=5` |
| perf / strings / capture | perf contract 87/87, string audit 311/199/112, P5 capture filter 11/11 |
| literal greps | `code_hits=0`, `ui_rating_literals=0`, `flock_c_hits=0`, `sh_files=57` |

## 3. Floor Raises (`tools/gate_ratchet.json`)

- `compile.checked`: `265` -> `274` (`broken=0`)
- `run_tests.passes`: `358` -> `367` (`fails=0`, including suites `148`–`150`)
- `m2.passes`: `12` -> `21` (`fails=0`)
- `gate_manifest`: `tracked 136 -> 145`, `reachable 97 -> 106` (`retired=39`, `orphans=0`)
- `literal_greps.sh_files`: `50` -> `57`
- `perf_guard_contract.checks`: `78` -> `87` (`fails=0`)
- `texture_cap.capped`: `796` -> `802` (`alpha_kept=1`, `offenders=0`)
- Wave 4 (`measured_on=18d1af4`, see §0e): `compile.checked` `310` -> `313`,
  `run_tests.passes` `395` -> `398` (suites `179`–`181`), `gate_manifest`
  `tracked 172 -> 175`, `reachable 134 -> 137` (`retired=38`, `orphans=0`);
  `e2e_errscan.run_tests_ceiling` `638` -> `580` (hud deferred-call class
  fixed at its root cause, 0 occurrences measured; minima unchanged).
