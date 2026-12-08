# Wave Review-Fixes + Wave-2 Integration — 2026-12-07 (`HEAD` on commit)

**Branch:** `audit/wave2-integration-20261207`
**Code commit (`measured_on`):** `8c51c107d371cd1fc58bb234a6acbc7383a046a6`
**Scope:** CodeRabbit review-thread fixes + 4 file-disjoint Wave-2 reverse-engineer/port lanes (A Den/Prep, B AI/stealth/gear, C loader/visuals, D keys/vault/postmatch), verified by a full serial run of `build/qa/run_final_gates.sh` after three reviewed e2e assertion updates (see §3).

## 1. What changed

- **Review threads (verified-against-live, minimal):** civilian post-cower cooldown/scan separation (`civilian_npc.gd`, new `test_review_c1_civilian_cooldown.gd` 3 checks); progression loot-multiplier NaN guard (`progression.gd`, `is_finite` matching `_number()`); `parse_settings` slot_cost minor/major derived from `authored_by_tier` (output byte-identical, baseline re-stamped); stash confirm device-aware prompts + result-screen cancel (`hud.gd`); escape-name active-gate seam (`mission_controller.active_escape_gate_name` + HUD fallback). Verified-no-change: S2-07 bypass-by-design, stash-reach scope, lock-0 clamp already correct, co-op credit gate already correct.
- **Lane A — Den BACK glyphs (KF012/KF019/KF021/KF030):** `pause` action renders `[MENU]` on pad; BACK now uses `_back_key()` (`B` on pad via `key_label("Gamepad_FaceButton_Right")`, `[ESC]`/rebind-aware via `ui_cancel` on KBM) in `wardrobe_ui.gd`, `mission_prep_ui.gd`, `ledger_ui.gd`. Suite 207, 26 checks. Re-applied as single-line edits after shared-checkout reflow broke string attribution (395→377 routed); post-fix attribution intact.
- **Lane B — AI smoke/sap/KO/astral:** guard `_smoke_blocks` mission-group failover (`guard_ai.gd`); sap radii split per authored CDO field (`slip_puddle.gd` 200 cm puddle vs 150 cm inhibitor); KO durations evidenced (300/180/90 + civilian 60/Drowsy); astral labeled PORT_DECISION on all four gates. Body-carry investigated MISSING in both port and shipped data — GOALS G2 claim needs a producer/contract decision, recorded not fixed. Suites 208 (+smoke helper), 22 checks.
- **Lane C — devices/visuals honesty:** D7 power-gating (`security_turret.gd:253` + `ward_zone.gd:132`, `require:false`/`null` no longer coerced to gated; live census 478/478 turrets `require:false` with 223 sourced, 143 wards `require:null`); D13/SF-07 turret honesty, beam orientation, goo dome, ward stacking, weather gloomy-inference, VFX tier/size labels. `level_loader.gd` reverted outright (1,072+/239-, zero functional lines — pure reflow). Suite 209, 22 checks.
- **Lane D — clue modal + strings:** clue-reader `InputContext` modal (`CLUE_READER_MODAL_ID` + LETTER-shaped disabled set, push on open/pop on close+exit); map/vault/container/door/stash/toast/postmatch strings verified already-routed at HEAD, no map change. Suite 210, 36 checks.
- **E2E assertion updates (reviewed, §3):** T2-13-C to authored 0.3xMax revive; S2-07 through the live HUD confirm panel; S2-20 to the shipped `escaped` axis on incomplete objectives.

## 2. Full final-gates run

Executed `build/qa/run_final_gates.sh` serially (no outer flock; `pgrep -a -i godot` empty before the run; `FINAL_GATES PASS ... gates=72`).

| Gate | Measured (verbatim) |
|---|---|
| compile | 343 / 0 (`scripts checked: 343, broken: 0`) |
| run_tests | 427 (`SUMMARY: fails=0`, `427` `^PASS:` lines) |
| M2 | 22 (`M2_SUMMARY: fails=0`, `22` `^PASS:` lines) |
| E2E | 311 / 311 (`SUMMARY: fails=0 passed=311 total=311`) |
| e2e_a2 | `SUMMARY: fails=0 passed=22 total=22` |
| e2e_p2 | `SUMMARY: fails=0 passed=17 total=17` |
| e2e_errscan | `E2E_ERRSCAN PASS e2e=24/26 e2e_a2=0/2 run_tests=5/8 new=0` |
| gate_manifest | `GATE_MANIFEST: tracked=205 reachable=167 retired=38 orphans=0` / `GATE_MANIFEST: PASS` |
| string_audit | `UI_STRINGS total=399 routed=397 authored=292 routed_authored=292 invented=107` / `UI_STRINGS GATE PASS routed=397 authored=292 invented=107` |
| new suites | `PASS: 206` (C1, 3) / `207` (Lane A, 26) / `208` (Lane B, 22) / `209` (Lane C, 22) / `210` (Lane D, 36) |
| audit | `12664/12703` (`AUDIT PASS`, baseline re-stamped for `parse_settings.py`) |

All other gates in `docs/reports/logs/final/final-summary.txt` also exited 0 (probes, nav, niagara, smoke, texture cap, perf guard, export presets, producer tests, tamper harness).

## 3. Reviewed e2e assertion updates (no prod behavior change)

- **T2-13-C** expected full-Max revive (300); authored contract is `REVIVE_MAX_FRACTION 0.3 x HealthMax` (`thief_character.gd:1116,1121`, `GE_SetPlayerAttributesAfterRecoverFromDowned`). Updated to `0.3 x max_health` (90 on the 300-Max rig; Wave-2 Lane A suite D1 pins the same).
- **S2-07** drove `stash.interact(null)` on the live mission where the HUD opens `show_stash_confirm` and waits; the e2e now confirms via `mission_hud._resolve_stash_confirm(true)` before asserting (the headless no-HUD direct path is by design; unit D3 covers the panel).
- **S2-20** expected `victory` on a cleanout co-op resolve with no objectives; the shipped D2 getaway/mission-success axis is `escaped` for incomplete objectives. Banking (600), idempotency, no-contract-credit, and `award=cleanout` verified unchanged (debug probe: currency 6300/6300, xp 480/480, contracts `{}`, only the state clause was wrong).

## 4. Ratchet floors (`tools/gate_ratchet.json`)

Re-based on live final-log evidence (`measured_on=HEAD`, `report=docs/reports/wave-review-fixes-20261207.md`):

- `compile.checked`: `332 -> 343` (`broken: 0`)
- `run_tests.passes`: `417 -> 427` (`fails: 0`)
- `gate_manifest` tracked/reachable: `194/156 -> 205/167` (retired 38, orphans 0 unchanged; suites 206–210 registered)
- `string_audit` routed/authored: `389/285 -> 397/292` (invented ceiling kept 112, live 107)

## 5. Not verified

`make run` (no human watcher). Touch hardware. GPU capture proof for visual claims (Xvfb captures remain orchestrator-gated; meter/GI/IBL defaults untouched).
