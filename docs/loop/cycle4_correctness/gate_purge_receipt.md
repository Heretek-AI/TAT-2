# GATE PURGE receipt — classification + mutation proof (Depth-1 GATE lane)

HEAD at lane start `7497e52f`+dirty; live re-derived throughout (lanes landing
concurrently shifted counts: orphans 5→11→17→8, tasks 138→141). Dirty tree
preserved incl. dump2 files. No commit. `game/` edits only in verified clean
Godot windows (pgrep/fuser empty + serialized `tools/godot_locked.sh`).

## Classification (per user directive: delete vacuous, rewrite salvable,
## retain proven-catching; never weaken an assertion to go green)

| Item | Class | Action | Proof |
|---|---|---|---|
| `tools/test_parse_producer_re.py` (pytest, no `__main__`, runner `python3 <file>` exit-only) | VACUOUS-as-invoked | REWRITTEN: `__main__` pytest bridge (`raise SystemExit(pytest.main([__file__,"-q"]))`) + numeric runner marker `R:[0-9]+ passed` + LOG_GATE floor 8 | Mutation (/tmp copy, full tools tree): forced `==9→==999` → `1 failed, 7 passed` exit 1 via bridge; as-script pre-fix exit 0 zero tests. Live: `8 passed` exit 0 |
| `tools/test_parse_ai_graphs.py`, `tools/test_parse_gas.py` (same pytest-no-main shape) | VACUOUS-as-invoked | REWRITTEN: same bridge + marker; floors 12 / 6 | Live: `12 passed` / `6 passed` exit 0 (were exit 0, no output) |
| `tools/test_parse_niagara_events.py` (script-style, `__main__`, prints `ALL PASS (72 checks)`) | PROVEN-CATCHING | RETAINED + numeric marker `R:ALL PASS \([0-9]+ checks\)`, floor 72 | Live: `ALL PASS (72 checks)` exit 0; pytest collects 0 (exit 5) so bridge rejected — script is the contract |
| 11 other `test_parse_*_a1` glob tasks | PROVEN-CATCHING (script + `__main__`, counted SUMMARY) | RETAINED `()` marker-only (exit-code contract); bindings added | Executed-count sweep: all print counted PASS/SUMMARY, exit 0 (or fail loudly — see reds below) |
| `game/tests/gdunit/test_hearing_port_tags.gd` | PROVEN-CATCHING, scanner-blind | RETAINED; scanner fixed (`assert_*` counted) | 12 `assert_str/assert_float` sites vs authored stim rows (gramophone→Phonograph 20m, break→BreakObject 25m); suite runs via `gdunit_pilot` (Statistics ≥4 / 0 err / 0 fail) |
| `game/tests/probe_npr.gd`, `probe_viewmodel_truth.gd` | PROVEN-CATCHING, scanner-blind | RETAINED; scanner fixed (multi-line FAIL-print window) | Bounded `printerr("…FAIL…")+quit(1)` + PASS marker; mutation-negative control: empty probe still `estimated=0` |
| `game/tests/probe_b2_ids.gd` | VACUOUS (print-only, `quit(0)` unconditional, zero assertions) | DELETED (file + `.uid`) | Read: prints ids/has_action, no check anywhere; anti-vacuity `zero_assertions` correct here |
| HEAVY substring suites (world_lighting 0.52, den_station 0.67, low_glyphs 0.72, shaders_wave5 0.67) | MISLEADING-adjacent (review list) | RETAINED-UNPROVEN (no mutation proof run; ratios <1.0, behavioural sites exist) | Scanner HEAVY is review-only by design (plan §3.1b); not deleted without proof |
| MOCK_REVIEW ×6 | RETAINED-UNPROVEN | RETAINED | Name-match heuristic only; sampled suites assert args+counts (audit_gates.md) |
| A8-01..04 `_check(true,…)` skip-pass sites (in live suites) | VACUOUS sites | NOT deleted (sites inside gated suites; fix = discriminate, out of lane scope) | audit_gates.md A8-01..04 with discriminators filed |

## Python shard reds (PROVEN-CATCHING, failing for the right reason — NOT weakened)

`test_extract_recipe`, `test_manifest_audit` (parse_gas baseline stamp),
`test_parse_gameplay` (`KeyError min_climbable_wall_angle_deg`),
`test_parse_input` (fail-closed fixture), `test_parse_locres`
(`ImportError build_sources`), `test_producer_cli`, `test_toolchain_pins`
(CUE4Parse 202611 lock — B7-12) — each exits 1 by design on a real mismatch;
their fixes belong to their producer lanes. `test_wave5_data_qa` red was the
stale `==122` pin → decoupled to `EXPECTED_PARALLEL_TASK_COUNT` (same assertion,
true source); its tamper legs now derive from the pin.

## Pins (measured, never lowered; `measured_on` untouched)

- `EXPECTED_PARALLEL_TASK_COUNT 126→141` (py 76 / godot 56 / smoke 1 / tail 8,
  live `--list`). Partition: **68 exact + 5 alias + 8 serial marker-only +
  60 parallel-only = 141** (alias: probe_collision_authored,
  probe_collision_authored_aabb, probe_lock_inventory, test_beam_geometry,
  p0b_manifest_validate; parallel-only `()` = 57 marker-none glob + parse_nav
  + fetch_vgmstream + probe_leak_env).
- `gate_ratchet.json`: `test_anti_vacuity.suites 189→208` (live
  `ANTI_VACUITY PASS suites=208 vacuous=0`); `gate_manifest.tracked/reachable
  247/209→266/217` (then 271/225 after wiring+deletion — floors are minima,
  restamp at merge); four new LOG_GATE floors (8/12/6/72) + evidence entries.

## Orphans: mutation-check (standalone run) → wire survivors, block broken

Standalone runs (serialized lock): PASS — a3_nav, b3_physics, c8_breakable
(after C6 lazy-load fix), c8_360_plate, traversal_c4, parkour, ue_blendspace,
ue_gas. **WIRED as suites 259–266** in `run_tests.gd` with each file's OWN
marker (C8 `failed=` vocabulary → ids 261/262 added to the explicit
non-strict list with reason; all others strict PASS+fails=0).
FAIL-for-cause (discriminating, NOT vacuous; wiring would redden run_tests —
left unwired, BLOCKER for owner lanes): c6_economy (10 fails: slither_sap
seated, GameData.contract_reward_for_order missing, ×1.1 bonus absent),
c5_set_precedence (5 fails), a5_effects (3 fails: 'slipping' unknown_triple ×2,
turret request-only), c5_gross/c5_walker (hang: const preloads of
autoload-dependent scripts → compile fail; fix = C6 lazy-load, owner lane).
PARSE-BROKEN (compile.fail): c10_settings (`InputActions.has_method` non-static
call), fxparse (`get_node_or_null` not in SceneTree self), ue_niagara_bridge
(preloads nonexistent `niagara_event_bridge.gd`). probe_b2_ids DELETED (above).

## Scanner fix (build/qa/test_anti_vacuity.py) — blindness, not thresholds

`GDUNIT_ASSERT_RE` counts gdUnit4 `assert_*` calls as sites;
FAIL-print window widened 3→25 lines with FAIL token required (multi-line
`printerr(` continuation). Thresholds untouched; negative control: assertion-
free probe still `estimated=0`. Result: `ANTI_VACUITY PASS suites=208 vacuous=0`
(214/vacuous=1 at peak drift — the 1 was probe_b2_ids, since deleted).

## Verification (quoted)

- `gate_manifest`: orphans 17→8 after wiring+deletion (remaining 8 = c6,
  c5×3, a5, c10, fxparse, niagara_bridge — owner-lane BLOCKERs above);
  `tracked=271 reachable=225 retired=38 orphans=8`.
- `check_scripts_compile`: `scripts checked: 658, broken: 3` — broken are
  exactly c10/fxparse/niagara_bridge; run_tests.gd + all wired suites parse.
- C8 battery: RED `C8_BREAKABLE_TEST passed=2 failed=9` → GREEN
  `passed=11 failed=0`; `TURRET_TRACKING_SUMMARY: fails=0 passed=21`;
  `TURRET_120_122_SUMMARY: fails=0 passed=21`; `TURRET_PROBE PASS checks=11`;
  `DEVICES_POWER_SUMMARY: fails=0 checks=24` (details in C8 lane report).
- Overall `check_gate_ratchet.py` FAIL expected until fresh serial logs restamp
  (measured_on untouched); binding lines PASS (see lane transcript).

## Addendum (second dispatch): a5 wired; +1 task bound; 7 BLOCKERs remain

- `test_a5_vo_rows_pytest.py` (new glob task): pytest-no-main VACUOUS-as-invoked
  (exit 0, zero tests as script) → REWRITTEN with `__main__` bridge + missing
  `import pytest`; mutation proof (/tmp tree, INVENTED triple) `2 failed, 1
  passed` exit 1 vs live `3 passed`. Bound: LOG_GATE floor passed=3, runner
  marker `R:[0-9]+ passed`. Pin 141→142 (py 77/godot 56/smoke 1/tail 8;
  partition 69 exact + 5 alias + 8 serial + 60 parallel-only = 142).
- `test_cycle4_a5_effects.gd`: standalone re-verified
  `A5_EFFECTS PASS checks=47 fails=0` exit 0 → **WIRED suite 267** (own
  marker, strict). Compile tail after wiring: `scripts checked: 658, broken: 3`
  (broken = c10/fxparse/niagara_bridge only; run_tests.gd parses).
- Remaining 7 orphans — standalone re-runs this dispatch, all discriminating,
  none wired (would redden run_tests or cannot compile):
  - `test_cycle4_c6_economy.gd` — `C6_SUMMARY: checks=16 fails=10`
    (slither_sap seated; contract_reward_for_order missing; ×1.1 absent) — C6 lane.
  - `test_cycle4_c5_set_precedence.gd` — `C5_SET_SUMMARY checks=6 fails=5` — C5 lane.
  - `test_cycle4_c5_gross_original.gd` — hang/compile-fail (autoload preloads) — C5 lane.
  - `test_cycle4_c5_quest_walker.gd` — runs, `C5-1.2 clue_sets=["CLS_C5_ChanceGated"]` — C5 lane.
  - `test_cycle4_c10_settings.gd` — parse-broken (`InputActions.has_method` non-static) — C10 lane.
  - `test_fxparse_effects_chain.gd` — parse-broken (`get_node_or_null` in SceneTree) — FX lane.
  - `test_ue_niagara_bridge.gd` — preloads missing `niagara_event_bridge.gd` — INSTALL lane.
- Manifest after wiring: `tracked=271 reachable=226 retired=38 orphans=7`;
  anti-vacuity `PASS suites=213 vacuous=0`; checker binding lines PASS
  (overall FAIL = stale-poststamp only, expected; measured_on untouched).

## Addendum 2 (third dispatch): c5_gross + c5_set wired; 5 BLOCKERs remain

Standalone re-runs (serialized, clean windows) this dispatch:
- `test_cycle4_c5_gross_original.gd`: `C5_GROSS_SUMMARY checks=12 fails=0`
  exit 0 (C5 lazy-load landed) → **WIRED suite 268**.
- `test_cycle4_c5_set_precedence.gd`: `C5_SET_SUMMARY checks=6 fails=0`
  exit 0 → **WIRED suite 269**.
- `test_cycle4_c5_quest_walker.gd`: `C5_WALKER_SUMMARY checks=11 fails=6`
  (clue_sets empty, lock_combinations empty; module-set walk) — C5 lane.
- `test_cycle4_c6_economy.gd`: `C6_SUMMARY: checks=16 fails=10` (slither_sap
  seated; no contract_reward_for_order; ×1.1 bonus absent) — C5/C6 lane.
- `test_cycle4_c10_settings.gd`: still parse-broken (`InputActions.has_method`
  non-static; MobileProfile) — C10 lane. Marker: `C10_SETTINGS_SUMMARY`.
- `test_fxparse_effects_chain.gd`: still parse-broken (`get_node_or_null` in
  SceneTree) — FX F3/F4 lane (FINISH). Marker: `FXPARSE_SUMMARY`.
- `test_ue_niagara_bridge.gd`: bridge installed; now compiles/runs but
  `UE_NIAGARA SUMMARY fails=4 checks=23` (goo/eye chunk authored-off ×2;
  goo event touches SecurityEye_Alerted ×2) — INSTALL lane (handler sig).
Compile after wiring: `scripts checked: 659, broken: 2` (c10 + fxparse only;
game_data.gd broke mid-C5-edit and healed by re-run). Manifest:
`tracked=271 reachable=228 retired=38 orphans=5`. Pin still 142=live.

## Addendum 3 (fourth dispatch): niagara/walker/ai/mat wired; 4 BLOCKERs remain

Standalone re-runs (serialized, clean windows) this dispatch:
- `test_ue_niagara_bridge.gd`: `UE_NIAGARA SUMMARY fails=0 checks=23` exit 0
  (handler convention-proof landed) → **WIRED suite 270**. Compile clears:
  broken list no longer names it.
- `test_cycle4_c5_quest_walker.gd`: `C5_WALKER_SUMMARY checks=11 fails=0`
  exit 0 (was fails=6) → **WIRED suite 271**.
- `test_ue_ai_graphs.gd` (new orphan): `UE_AI_GRAPHS checks=209 fails=0` +
  `UE_AI_GRAPHS: PASS` exit 0 → **WIRED suite 272**.
- `test_ue_material_graph.gd` (new orphan): `UE_MAT_GRAPH passed=25 failed=0`
  exit 0 → **WIRED suite 273** (non-strict id 273: `failed=` vocabulary,
  C8 precedent 261/262).
- `test_cycle4_c6_economy.gd`: `C6_SUMMARY: checks=19 fails=4` (guildhall
  fallback mismatch; ghost kept/score/money_taken ×1.1 legs) — C5/C6 lane.
- `test_cycle4_c10_settings.gd`: parse-broken (InputActions non-static) — C10 lane.
- `test_fxparse_effects_chain.gd`: parse-broken (get_node_or_null) — FX/FINISH lane.
- `test_ue_audio_dispatch.gd` (new orphan): hangs — crash
  `get on previously freed instance` at :247, timeout 124 — owner lane.
Compile: `scripts checked: 666, broken: 2` (c10 + fxparse only). Manifest:
`tracked=274 reachable=232 retired=38 orphans=4`. Pin 142 (re-derived live).

## Addendum 4 (fifth dispatch): audio wired; 3 BLOCKERs remain

Standalone re-runs (serialized, clean windows) this dispatch:
- `test_ue_audio_dispatch.gd`: `UE_AUDIO_DISPATCH_SUMMARY: fails=0 checks=42`
  exit 0 (Depth-0 log verified live; earlier hang fixed) → **WIRED suite 274**.
- `test_cycle4_c6_economy.gd`: `C6_SUMMARY: checks=19 fails=4` — guildhall
  fallback mismatch; ghost kept=0 (want 1100), ghost score=0, ghost
  money_taken=1275 (×1.1 bonus legs still red) — C5/C6 (FINISH) lane.
- `test_cycle4_c10_settings.gd`: parse-broken (InputActions.has_method
  non-static + MobileProfile) — C10 lane.
- `test_fxparse_effects_chain.gd`: parse-broken (get_node_or_null in
  SceneTree) — FX/FINISH lane.
Compile: `scripts checked: 666, broken: 2` (c10 + fxparse only). Manifest:
`tracked=274 reachable=233 retired=38 orphans=3`. Pin 142=live (ue_* suites
are run_tests-internal; no runner tasks added).

## Addendum 5 (sixth dispatch): c6 wired; b4/c7 land red; 4 BLOCKERs remain

Standalone re-runs (serialized, clean windows) this dispatch:
- `test_cycle4_c6_economy.gd`: `C6_SUMMARY: checks=20 fails=0` exit 0
  (FINISH landed contract_reward_for_order + ×1.1 bonus + slither seating;
  was fails=4) → **WIRED suite 275**. Mutation-discrimination: was observed
  FAILING (fails=10→4→0 across dispatches) — marker proven to fail.
- `test_cycle4_c10_settings.gd`: still parse-broken (InputActions.has_method
  non-static) — C10 lane. Marker: `C10_SETTINGS_SUMMARY: fails=%d checks=%d`.
- `test_fxparse_effects_chain.gd`: still parse-broken (get_node_or_null) —
  FINISH/FX lane. Marker: `FXPARSE_SUMMARY: fails=`.
- `test_cycle4_b4_coop.gd` (new, 05:38): `B4_COOP_SUMMARY checks=10 fails=2`
  (over-cap refusal silent; client broadcast rejects) — coop lane.
- `test_cycle4_c7_perception.gd` (new, 05:38): `C7_PERCEPTION_SUMMARY
  checks=15 fails=7` (bouncer profile, layer-32 masks, bottle mapping) —
  perception lane.
Compile: `scripts checked: 668, broken: 2` (c10 + fxparse only). Manifest:
`tracked=276 reachable=234 retired=38 orphans=4`. Pin 142=live (re-derived).

## Addendum 6 (seventh dispatch): fxparse compiles; 4 BLOCKERs remain, no wiring

Standalone re-runs (serialized, clean windows; mtime-triggered polls):
- `test_fxparse_effects_chain.gd`: NOW COMPILES (root-access fix landed);
  `FXPARSE_SUMMARY: fails=4` (empty ak_events; time=-1.0;
  last_death_system=<null>) — FINISH/FX lane (F3/F4 legs).
- `test_cycle4_b4_coop.gd`: `B4_COOP_SUMMARY checks=10 fails=2` — coop lane.
- `test_cycle4_c7_perception.gd`: `C7_PERCEPTION_SUMMARY checks=15 fails=7`
  — perception lane.
- `test_cycle4_c10_settings.gd`: parse-broken (InputActions.has_method
  non-static) — C10 lane.
Compile: `scripts checked: 668+, broken: 1` (c10 only; fxparse cleared).
Manifest unchanged: `tracked=276 reachable=234 retired=38 orphans=4`.
Pin 142=live (re-derived). Nothing wired this dispatch (all red — wiring a
red suite would redden run_tests; markers proven discriminating by FAILs).

## Addendum 7 (eighth dispatch, closeout): B4 + C7 wired — orphans=0

Standalone re-runs (serialized, clean windows; GATE lane's own tails):
- `test_cycle4_b4_coop.gd`: `B4_COOP_SUMMARY checks=10 fails=0` exit 0
  (RED was `checks=10 fails=2` — marker proven discriminating) → **WIRED suite 278**.
- `test_cycle4_c7_perception.gd`: `C7_PERCEPTION_SUMMARY checks=15 fails=0`
  exit 0 (RED was `checks=15 fails=7` — proven discriminating) → **WIRED suite 279**.
Compile after wiring: `scripts checked: 668, broken: 0` (exit 0, maintained).
Manifest: `GATE_MANIFEST: tracked=276 reachable=238 retired=38 orphans=0` +
`GATE_MANIFEST: PASS` (exit 0) — **orphan purge complete** (17→0 across
dispatches: 14 wired, 1 deleted vacuous, 2 grew-in and wired same-dispatch).
Pin: `EXPECTED_PARALLEL_TASK_COUNT=142` re-derived live via `--list`
(69 exact + 5 alias + 8 serial marker-only + 60 parallel-only = 142; ue_*
suites are run_tests-internal and add no runner tasks). Floors measured-only;
`measured_on` untouched (c9442f18…).
