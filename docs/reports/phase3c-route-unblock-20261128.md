# TAT-2 Phase 3C route unblock — PR wave (2026-11-28)

**Branch:** `wip/phase3c-route-unblock-20261128` → `main` (PR #22).
**Base:** `8c34d36`; wave code from the six verified Phase 3C task branches.
**`measured_on=900f8eb`** (Phase 3 final baseline; raised gates re-measured at
the PR head, all other gates carried from the committed `5337828` logs).

This report exists so the gate ratchet can verify the raised floors without
rewriting the historical Phase 3 baseline report. Nothing here is fabricated:
every number below is either a fresh measurement at the PR head (marked
**re-measured**) or a carried value from the committed final logs (marked
**carried**).

## Gate table

| Gate | Value | Provenance |
|---|---|---|
| compile | 235 / 0 | **re-measured** (`compile.log`, `scripts checked: 235, broken: 0`) |
| run_tests | 329 / 0 | **carried** (`run_tests.log`); PR-head re-run `SUMMARY: fails=0` |
| M2 | 12 / 0 | **carried** (`m2.log`) |
| E2E | 310 / 310 (T1=117 T2=110 T3=25 T4=14 S2=22 A2=22) | **carried** (`e2e.log`); S2-14 fix re-measured: tier s2 22/22 green at PR head after updating the spawn expectation to the linked Area7 start |
| parity-only | 60 / 60 | **carried** |
| cream 119 | GREEN passes=5 | **carried** |
| audio 121 | 135 / 0 | **carried** |
| VO 122 | 60 / 0 | **carried** |
| AEM 123 | 77 / 0 | **carried** |
| cubemap 124 | 51 / 0 | **carried** |
| P5 UI | 54 / 0; `GEM_PAYLOAD layers=21` | **carried** |
| P1 safe / doors / beams / ward / street | 86 / 49 / 9 / 44 / 31 | **carried**, except safe re-measured below |
| landscape mask | 7 / 0 | **carried** |
| nav runtime | 97 / 0 | **carried** |
| GC destruction | 55 / 0 | **carried** |
| collision | `min_coverage=0.869 coverage_ppm=868852 dropped=0 planar_skipped=2` | **carried** |
| locks | 162 (152 containers + 10 doors) | **carried** |
| gate manifest | 112 tracked / 73 reachable / 39 retired / 0 orphans | **carried** |
| gate manifest (new) | 113 / 73 / 40 / 0 | **re-measured** (`gate_manifest.log` — the S12 A/B probe registration) |
| Den spawn / window / route NPC | 9 / 44 / 4 | **carried**, except den_spawn and route_npcs re-measured below |
| Den spawn (new) | 12 / 0 | **re-measured** (`probe_den_spawn.log`, ledger legal/negative probe) |
| route NPC (new) | 8 / 0 | **re-measured** (`probe_route_npcs.log`, per-beat anchors) |
| p1_safe (new) | 91 / 0 | **re-measured** (`probe_p1_safe.log`) |
| capture dry-run / self-test | 9 poses / 23 | **carried** |
| KF27 reference | 9/9 reference-only (port 5/9) | **carried** |
| route self-test | 62 / 0 | **carried** (PR-head re-run 62/62 with the tracked-log hash guard) |
| runtime smoke | exit=124 errors=0 `mission_ready=1` | **carried** |
| e2e_errscan | `31/33 + 0-1/2 + 482-495/495 new=0` | **carried** |
| audit | 12664 measured / 12703 (floor 12660 / 12703), 0 unexpected | **carried**; PR-head `make audit` PASS with the usmap path recorded repo-relative |
| texture cap | 1567 / 796 / 1 / 0 | **carried** |
| string audit | 311 routed / 199 authored / 112 invented | **carried**; PR-head `make string-audit` PASS |
| perf guard | 78 / 78 | **carried** |
| gate ratchet | PASS (59 gates / 60 bindings) | **re-measured** at push time |

Coverage: 12660 / 12703.

## What changed vs the Phase 3 baseline

- S12 spawns on the authored `BP_TATSafeRoom → SafeRoomPlayerStart` link
  (Area7 P-level start); the legacy Area6 pose stays the contract anchor.
- S06 reach measures from the capsule centre (`INTERACT_RANGE` still 1.75);
  one shared predicate drives selection, hold, pickpocket and takedown.
- S13 driver: net/probe split, 1.30 → 1.60 m drop tolerance, authored
  catwalk/alley chain, real-`[F]` door; S06 driver gate + chair waypoints.
- NPC probe reports per-beat anchors; S22/S23 reachable via C_20, S19/S20
  record the Novice 4-guard selection gap. No NPC moved.
- SEC-01/02/03 tag/seed/run-id validation (flock by argv), canary-bound
  poststamp, `--require-usmap`, SEC-05 prose.
- Route evidence: `blocked_partial`, `route_claim=none`, 13/27 beats,
  64/120 rows, 0 tokens.

## Open (not this wave)

Full 59-gate serial re-run and E2E all-tier re-run at the merged head;
KF27 pose/material; AEM/IBL/UI decisions; S19/S20 guard selection/count;
`PROTECTED_LIGHT` still pins the Area6 sconce; `TAT2_SPAWN_OVERRIDE`
hardening; `probe_s12_spawn_ab` is manual.
