# Fresh Post-Rewrite Audit — INDEX (Wave 3 synthesis)

- **HEAD audited:** `1c8dc3ca` on `rewrite` (16 commits since `db3ee7f2`, 267 files, +44810/−9502; clean tree). Scope: `_fresh_scope.md`.
- **Mode:** read-only. No game code edited; no make/CI/Godot/Ghidra run. Writes only under `docs/audit_post_rewrite/` (`_fresh_*.md` 2800 lines incl. Wave-2 verifiers).
- **Wave-1 reports:** `_fresh_01` (259L, 76 findings), `_fresh_02` (275L, 69 rows), `_fresh_03` (118L, 64 rows + grow addendum), `_fresh_04` (164L, 47 findings), `_fresh_05` (137L, 63 graded + M-addendum), `_fresh_06` (294L), `_fresh_07` (136L, 55 findings FINAL v3), `_fresh_08` (291L, 60 corrected), `_fresh_09` (223L, 53 rows).
- **Wave-2 status:** COMPLETE — fresh verifiers `_fresh_wave2_01_08.md` (159L; P0×3 confirmed, totals corrected 76/60, fabricated 0 substantive), `_fresh_wave2_02_03.md` (99L; 03-36R headline refuted→P2 residual, row42/50 pixel-confirmed), `_fresh_wave2_04_05.md` (339L FINAL incl. lead-completed 05; F-04-33 sole fabricated value), `_fresh_wave2_06_07.md` (117L; all P1s confirmed, recounts exact), `_fresh_wave2_09.md` (115L FINAL incl. addendum; target substantially CONFIRMED, tally 53 not 50).

## Headline verdict

**NOT merge-ready.** The Waves 1–4 fix commits (`42e87f59`, `54f1e527`, `1c8dc3ca`) landed real fixes (verified: stamina economy, roster mods, turret consumer, combat prune, KF104 haul, port-copy census, parallel runner exists), but fresh line-by-line + adversarial verification finds **live P0s in the harness/docs layer** (CI `--require-logs` flip against zero tracked logs; parallel runner vacuous-PASS + missing tail steps; REWRITE/FINAL issue-map contradictions) and **surviving runtime P1s** across every domain. Prior audit docs (`docs/audit_post_rewrite/01–09`, `INDEX.md`, `docs/re_validation/`) are substantially stale at this HEAD — 18 Den verdicts alone were superseded by intervening commits.

## Confirmed P0 (Wave-2 adjudicated)

| # | Location | Tag | Evidence |
|---|---|---|---|
| P0-1 | `.github/workflows/sonar.yml:97` + `Makefile:231` (`--require-logs`) | BAD_TEST_OR_GATE | W2-09 + W2-01/08 CONFIRMED: flipped in `42e87f59`; `docs/reports/logs/final/` = 0 tracked files; checker fails missing-dir/log (`check_gate_ratchet.py:1465,1467-1475`). Fresh CI can never pass strict ratchet. |
| P0-2 | `build/qa/run_gates_parallel.sh` (`--only` typo → 0 rows → exit 0; tail missing `e2e_errscan`+`gate_ratchet`) | BAD_TEST_OR_GATE | D8 Leaf C + W2 CONFIRMED: vacuous PASS, no completeness assertion vs serial `EXPECTED_GATES`; AGENTS.md “same verdicts” false at HEAD. |
| P0-3 | `docs/REWRITE_SUMMARY.md` issue map (`#449–454/#456/#421 Fixed`) | BAD_TEST_OR_GATE | W2-09 CONFIRMED: all 18 tracked issues OPEN on GitHub; FINAL B1/B2 admits same areas red. |
| P0-4 | `game/src/core/level_niagara.gdshader:19,41,104` | BROKEN | D4 F-04-01 stands post-fix: additive-only billboards + invented `hdr_gain 2.0`; #279 unaddressed. |

## Surviving P1 (prioritized; full rows in domain files)

### Harness / claims (08/09)
1. Parallel runner not verdict-equivalent (missing `make audit`, `p0b_route_self_test`, `test_w10a2_guard_placement`; 300s outer caps below inner budgets; no runner lock) — defects in `_fresh_08` §3C, confirmed W2.
2. Silent-skip suites 93/97 in `run_tests.gd` (filelist/extracted-absent PASS) + empty-binding count gates ×8.
3. `docs/FINAL_FIX_SUMMARY.md` / REWRITE gate numbers UNVERIFIED at last full run (`wall_secs=1620 fails=7`); target PASS not met.

### World (04)
4. Menu env second writer (1.8 lift, `fog_sky_affect=0.5`) — `main_menu.gd` (ui-owned).
5. `FOG_DENSITY_SCALE 0.03` = KF calibration, not derivation (TERMINAL derivation); volumetric-gate/exposure multi-writer stacks remain (Den stomp, level-PP) per F-04-29+.
6. Wrong-asset `C_Sky_Gradient` for Base-family presets (producer single-curve); RectLight omni substitution + shadow drops.

### Player (05) — incl. fresh REGRESSION
7. **05-44 dash-seat REGRESSION (live):** `_slot_for_tool("dash")` fallback always 2 → equipping dash overwrites authored smoke seat; both comments false. Fix: refuse unseated dash (W2 CONFIRMED trace).
8. Residues: wardrobe forces sap seat-B (`wardrobe_ui.gd:258`), save one-dict-for-both-thieves, fairy toggle inert seam (05-41), wire-stun inert (05-50), grounded-crank gate inverted (05-53), movement M1 headroom-blind crouch `thief_character.gd:1616-1620` + M2 no coyote/jump-buffer `:2535` (user-reported movement bugs — CONFIRMED, addendum in `_fresh_05`).

### AI/devices (06)
9. #415 foyer beams dark-by-data (no `_powerSource` anywhere in Guildhall data — consumer correct, census pin intact); hearing/producer fail-opens (P1×3); retired hearing suites; turret memory-aim + projectile pawn-branch (new, W2 PARTIAL); starts_on producer-null leg (consumer fixed).

### Den/UI (02/03) — incl. user-reported
10. **Mission-prep debrief panels invisible (user report CONFIRMED):** all three cards built (`mission_prep_ui.gd:604,640,675`) but `PrepLeftCardsScroll` height collapses to 0 via `_ensure_stage_size:770-773` negative offset under TOP_LEFT anchors → stack clipped vs KF030. Plus invented LOCATION header + OptionButton selector (row 69).
11. **Guildhall map-grow imperceptible (user report CONFIRMED):** symmetric tween exists but authored `SelectedMeshScale=1.5` (`BP_MapNode.json:612`) vs port `1.15` — grown GH 0.276 < base Manor 0.399.
12. SessionSelect browser unbuilt (02-21 producer-emits/consumer-missing), UMG dict-text labels empty, loc reverse-map GUID pick (34 dup values), KO/respawn toasts bypass typed helpers.

### Interactables/loot (07)
13. FTUE Apartment door unopenable (`BP_Key_Apartment_ItemInfo` never granted; dead `_actor_has_incorrect_key` 0 call sites) — `1c8dc3ca` fallback incomplete.
14. Co-op broadcast silent-drop (`net_manager.gd:320-331`), quest `authored_loot_type` never assigned, Original double-count (`game_state.gd:1195` unconditional), partner pivots unpaired, `set_broken` dead.

## Verified-clean (do not regress)
- Stamina economy 0.65/regen-delay/mantle/hysteresis/climb-floor FIXED at HEAD (W2-confirmed); GE mods +20/+20/+1.5/+1.0 exact; capsule 0.89.
- Turret consumer fail-closed OFF; SearchCone deleted (#424); combat prune dead; guard_alert cap; eye 1.0s rotate consumer; ward fallback removed.
- 650× lift + veil deletions hold (gameplay/env); volumetric floor 0.0; colliders creation-capped.
- Port-copy census 0 unrouted (100 keys/116 sites strict ruler); PAR-18/22/24/25/26/27/28/29/34 fixed.
- KF104 haul banking; container multi-slot primary (extra-spawner slots
  still truncated — #451 only partially closed, `07_interactables_loot.md:110-117`);
  payout single-finisher.

## STILL_UNVERIFIED / terminal residue
Cooked BP/UMG/StateTree graphs (M_Sky terminal dual-route), native tick/trace bodies (anchorless), runtime/GPU behaviour (no execution by brief), KF frames not viewed per-ticket in closure files. Precise per-ticket records in `_fresh_wave2_*.md` + domain files.

## Prioritized fix order
1. CI `--require-logs` flip: bundle-or-revert with REWRITE/FINAL wording correction (P0-1/P0-3).
2. Parallel runner equivalence: `--only` completeness assertion, restore tail steps (`e2e_errscan`+`gate_ratchet`), lock, outer-cap fixes (P0-2).
3. Dash-seat regression (05-44) + wardrobe sap seat-B.
4. Prep scroll height fix (row 68) + authored titles (row 69); Guildhall grow 1.5 bind.
5. Apartment door grant path + incorrect-key wiring; co-op broadcast cap; Original gross subtraction.
6. #415 census-pin honesty (keep fail-closed; producer emit or accept dead-by-data), hearing fail-opens.
7. Menu env single-owner; Base-preset curve binding; RectLight shadows.
8. Full parallel rerun to PASS (serial tail dominates honestly) + FINAL_FIX_SUMMARY correction.

## Domain file map (fresh, final counts)
| File | Lines | Findings | P0 | P1 | State |
|---|---|---|---|---|---|
| `_fresh_01_ue5_parsers_tools.md` | 259 | 76 (W2-corrected) | 0 | 13 | FINAL |
| `_fresh_02_ui_menus_hud.md` | 275 | 69 rows | 0 | 6 | FINAL incl. prep addendum |
| `_fresh_03_den_hub.md` | 118 | 65 rows | 0 | 7 open (+7 refuted closures) | FINAL |
| `_fresh_04_levels_lighting_weather.md` | 164 | 47 | 1 | 20 | FINAL″ (F-04-40 blend census, F-04-41 light units, F-04-42 AEM calibration P1s) |
| `_fresh_05_player_gadgets.md` | 137 | 63 graded + M1–M8 | 0 | 17 FIXED confirmed + 1 REGRESSION (05-44) | FINAL (W2 buckets FIXED17/CLEAN4/REG1/PARTIAL20/INVENTED7/MISMATCH6/MISSING5/UNVER3=63) |
| `_fresh_06_turrets_evileyes_npcs.md` | 294 | lane sums in-file | 0 | 5 of prior 8 closed + new | FINAL |
| `_fresh_07_interactables_loot.md` | 136 | 55 (P1×12/P2×43, L4/L5 folded; census STILL-FIXED 34/OPEN 48/UNVER 1) | 0 | 12 | FINAL v3 |
| `_fresh_08_tests_gates_build.md` | 291 | 76 final (P0×3/P1×18/P2×55; W2 corrected 60-row interim superseded by Leaf-F fold) | 3 | 18 | FINAL |
| `_fresh_09_rewrite_diffs_tech_debt.md` | 223 | 53 rows (W2 recount) | 2 live (+1 at-commit) | ~21 field | FINAL |

*Wave-2 verifier files `_fresh_wave2_*.md` (687L total) adjudicate every P0/P1 above. Prior `01–09.md` in this directory describe HEAD 18d721b8 (superseded for current-HEAD claims); this INDEX supersedes the previous INDEX.md synthesis. Fresh domain files are `_fresh_01..09.md`, verifiers `_fresh_wave2_*.md`.*
