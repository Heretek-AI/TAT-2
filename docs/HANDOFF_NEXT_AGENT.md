# Handoff — Thick As Thieves Godot 4.7.2 Port

## 2026-12-08 — Wave-3 end-of-port pass: 71/72 gates, blocked on stale string floors

`build/qa/run_final_gates.sh` at `08f56f3` on `feat/sprint-wave-3`: **71 of 72 gates exit 0**,
then `FINAL_GATES FAIL gate=gate_ratchet`. The only failing conditions are two string-audit
floors (`routed 397`, `authored 292`) versus today's measurement (`373`, `271`).

**This is not a Wave-3 regression.** The base commit `00c1e58b` measures **376 / 271** on the
same generated data; Wave-3 contributes −3 routed from deleting three dead `JASPERING HALL`
strings. Every `st_text`/`st_upper` call in the tree resolves (zero `authored=0` rows in the
per-literal TSV), so `authored=271` is the number of authored call sites that exist — the 292
floor was measured on an older tree (`measured_on=8c51c107`).

Floors were **not** lowered: the objective and `AGENTS.md` rule 3 forbid it. Full evidence and
three options: `docs/reports/final-pass-blocker-20261208.md`.

Green and unaffected: `make check-fast` (358 scripts, 0 broken, fails=0, AUDIT PASS,
GENERATED_SCHEMAS PASS, PORT_COPY OK), and 71/72 gates including e2e 311/311 and
probe_niagara 3695/3695. `make run` (needs a human watcher) and the Linux export are
**not verified**.


## Session 2026-12-08 — Sprint Wave-3 (branch `feat/sprint-wave-3`)

- Base `origin/main` `00c1e58b` (PR #411 merged). Lanes: A `7ae18e39` (traversal), B `5f39a4d6`
  (devices), C `ce951699` (HUD probe), D `e3c75b8` (VFX/abilities), serial `4e94b0ec`.
  Full evidence: `docs/reports/sprint-wave3-20261208.md`.
- **Fixed P1s:** H1-1 (loot bag blocked dash/dodge), H1-4 (grounded crank minted grapple
  charges), H4-F1 (null power requirement invented as true across 4 device families),
  H2-2 (invented per-shot cyan turret arc). **Recorded, not fixed:** H2-1 (foyer beams have
  no power source in extracts — data gap), #254 stairs remainder (5 QueryOnly intrusions
  pinned by the new `probe_stairs_headroom.gd`; dedicated layer needs the sight-mask audit).
- **Bounded slices:** #279 (mesh+ribbon authored payloads reach `info()`; catalogue binds
  17→20, probe 3695/3695), #276 (ability-gap probe dispositions the 4 invented tools).
  **Not reproduced:** #225 crank gem (probe says pipeline faithful; GPU pixel adjudication
  still pending — `not verified`).
- **Serial:** H3-2 tagged `PORT_DECISION` at both 480 s fallback sites with the
  KF13 > ladder > QG > fallback precedence pinned in `test_endgame_precedence.gd`;
  H3-8 aligned settings window defaults to `windowed_fullscreen`. Suites 211–216 registered.
- **Verify-close evidence:** `M2_SUMMARY: fails=0` (#81); `LOADER_HARDENING_258 checks=17
  fails=0` (#258).
- **Issues filed:** #413–#433 (bug-hunt NEW items, deduped), #434 (guard cap + deterministic
  selection), #435 (turret head double-spawn hypothesis), #436 (door leaf silent bind /
  two-sided coverage), #437 (landscape tiles emit a solid plane over NoData → courtyard
  invisible walkable slab).
- **T4-14 e2e was pre-existing red** (reproduced on unmodified `00c1e58b`): the positive
  control staged a contract deploy with incomplete objectives (so no completion row can be
  written post-#383/#401) and its `+625` ignored the authored contract reward. Test-side
  fix only; no production change.
- **Not verified at time of writing:** final `run_final_gates.sh` PASS, poststamp ratchet,
  `make run`, GPU captures.

## Session 2026-12-07 — Wave 4 parser lane (`feat/wave4-parser`)

- Worktree `TAT-2-wt/wave4-parser`, branch `feat/wave4-parser`. Suite `tools/test_wave4_parser_census.py` PASS (29 checks); `tools/test_wave4_producers.py` PASS (181 checks).
- **Niagara:** `tools/parse_vfx.py` decodes plain `ParameterData` defaults (269/287 offset entries across 120 systems; 18 reference/data-interface entries stay null). Regenerated in-worktree (`parse_vfx: CHECK PASS`); **normalize needed: YES (`tools/parse_vfx.py` — local `make normalize`; generated output is gitignored so this checkout cannot confirm the main-checkout `gen:vfx` stamp). No audit-baseline stamp refresh is needed for the `parse_vfx.py` producer hash (already current at `tools/audit_baseline.json:625`). Independent review of the Wave-4 parser lane is still pending (attestation `reviewer:wave4-integration-self-check-pending-independent-review`).
- **GA/GE:** ledger adds `gameplay_effects` (all 180 GE files) beside the existing 181 GA census in `tools/parser_ignored_params.json`; both stay carried (no generic ability parser built).
- **AnimNotify:** consumption map pinned in the census suite + `docs/FIDELITY_GAPS.md` (only CombatHitbox 95 polled; FOOTSTEP_CLASSES 1,321 declared-not-consumed; 14 classes/444 unconsumed; 1,734 name-only).
- **UMG:** 225 layouts reference-only (`blocked_on_team` owner ui; no game/src reads `ui/layouts`).

## Session 2026-12-07 — Bughunt M12 Final Gates (`2a626c2b` measured; branch `docs/m12-final-gates`)

- **HEAD measured:** `2a626c2b9eb7f6cb8982c4fc0c4093a1e8d6bed7` (branch `docs/m12-final-gates`, off merged bughunt main `4ff8b3a9`). Full report: `docs/reports/bughunt-final-20261207.md`.
- **Bughunt outcome:** M04–M11 all merged (#399 prep, #400 M06, #401 M05, #402 M07, #403 M11, #404 M04, #405 M08, #406 M09, #408 M10). Bughunt issues #353–#391 plus #98/#239/#313 are closed. **#254 remains open for one recorded remainder:** the Guildhall stairs invisible-ceiling root cause is measured (authored `SM_sf2_bush_03` QueryOnly boxes kept on layer 1 by the loader collide with the player mask; dedicated-layer fix needs a mask-wide audit) — details in the M12 report §5. #254 zipwire (M03/M04) and map-table (M08) sub-items are fixed.
- **Full 72-gate serial run (verbatim, `2a626c2b`):** first run stopped at `e2e_errscan` (e2e log 24 ERROR lines < tamper min 31: material-null class measured 0 after the M09 #385 guards). Reviewed re-pin committed (`2a626c2b`): e2e material allowlist line deleted, e2e ceiling `33 -> 26`, tamper min `31 -> 24` across `e2e_errscan.sh`, `errscan_minima.json`, `gate_ratchet.json`, H-H29b pin. Rerun: all gates `exit=0` except the in-run `gate_ratchet` (exit 1 by design until poststamp); final errscan line `E2E_ERRSCAN PASS e2e=25/26 e2e_a2=0/2 run_tests=5/8 new=0`.
  - `compile`: `scripts checked: 332, broken: 0`; `run_tests`: `SUMMARY: fails=0` (`417` `^PASS:`, 2130 log lines); `m2`: `M2_SUMMARY: fails=0` (`22` `^PASS:`); `e2e`: `SUMMARY: fails=0 passed=311 total=311`; `e2e_a2`: `22/22`; `e2e_p2`: `required_fail=0 expected_delta=0 fixed=0 unexpected_fail=0`.
  - `gate_manifest`: `tracked=194 reachable=156 retired=38 orphans=0`; `audit`: `12664/12703`, `AUDIT PASS`; `string_audit`: `UI_STRINGS total=389 routed=389 authored=285 routed_authored=285 invented=104` (single-line prompt calls restored in the M07 UI files after #409 review; see report); `literal_greps`: `files=130 sh_files=62`, `code_hits=0`.
- **Ratchet (`tools/gate_ratchet.json`, `measured_on=2a626c2b`):** `compile.checked 323 -> 332`, `run_tests.passes 408 -> 417`, `gate_manifest 185/147 -> 194/156`, `literal_greps.sh_files 60 -> 62`, `string_audit.routed/authored 387/282 -> 389/285` (single-line prompt calls restored in the M07 UI files after #409 review; invented ceiling retained `112`, live `104`); errscan pins per above. Poststamp + `check_gate_ratchet.py --require-logs` PASS on this branch before docs commit.
- **Not verified:** `make run` (no human watcher); M10 GPU visual beam proof is limited to error-free capture compile + suite shader-param assertions (review bookmarks do not frame sky shafts closely).

## Session 2026-12-06 — Final Remediation Batch D — Full 72-Gate Sign-Off (`84d35ccb`)

- **Branch / HEAD:** `docs/final-remediation-batch-d` at `84d35ccb` (`84d35ccb1b679a0dde3f8b4f184c1b585ad88212`).
- **Resolved:**
  - `goo_pipe.gd` & `vault_door.gd`: bound authored `mesh_materials.json` PBR materials via `LevelLoader._get_mesh_and_shape` (clearing `A2-WHITE`).
  - `e2e_s2_cleanout.gd`: `S2-19` updated per `AGENTS.md` Rule 3 to accept blank cells on absent Matchmaking/Co-op rows (`KF105`).
  - `probe_turret_tracking.gd`: aligned `SPOTTED_COLOR` (`#337`); `probe_den_ui` aligned at `DEN_UI PASS checks=11` across runner, ratchet checker, and `tools/gate_ratchet.json`; `run_final_gates.sh` `_gate_body` uses atomic `.running` staging.
  - Lockstep `e2e_errscan` reduction (`run_tests` ceiling `580 -> 10`, tamper min `482 -> 5`, `LARGE_LOG_MIN_LINES["run_tests"]` `3000 -> 1800`) documenting Wave 0 `INF-C01` eliminating all `570` font `ERROR:` lines.
- **Full 72-Gate Serial Run (verbatim, `84d35ccb`, `pgrep -a -i godot` empty):**
  - `bash build/qa/run_final_gates.sh` → `FINAL_GATES PASS head=84d35ccb1b679a0dde3f8b4f184c1b585ad88212 gates=72` (`72 / 72` `exit=0`).
  - `compile`: `scripts checked: 323, broken: 0`; `run_tests`: `SUMMARY: fails=0` (`408` `^PASS:`); `m2`: `M2_SUMMARY: fails=0` (`22` `^PASS:`); `e2e`: `SUMMARY: fails=0 passed=311 total=311`; `e2e_a2`: `SUMMARY: fails=0 passed=22 total=22`; `e2e_p2`: `P2_SUMMARY: expected_fail=0 expected_delta=0 fixed=0 unexpected_fail=0` (`17 / 17`).
  - `e2e_errscan`: `E2E_ERRSCAN PASS e2e=32/33 e2e_a2=1/2 run_tests=10/10 new=0`.
  - `gate_manifest`: `GATE_MANIFEST: tracked=185 reachable=147 retired=38 orphans=0`; `audit`: `12664/12703`, `AUDIT PASS`; `texture_cap`: `capped: 803`, `offenders: 0`; `string_audit`: `UI_STRINGS total=387 routed=387 authored=282 routed_authored=282 invented=105`; `literal_greps`: `files=130 sh_files=60`, `code_hits=0`; `probe_geometry_placement`: `GEOM_PROBE checks=9 fails=0`; `probe_den_ui`: `DEN_UI PASS checks=11 fails=0`.
- **Ratchet (`tools/gate_ratchet.json`, `measured_on=84d35ccb`):** raised `compile.checked 317 -> 323`, `run_tests.passes 402 -> 408`, `m2.passes 21 -> 22`, `gate_manifest 179/141 -> 185/147`, `literal_greps.sh_files 57 -> 60`, `probe_geometry_placement.checks 7 -> 9`, `string_audit.authored 199 -> 282` / `routed 311 -> 387` (`invented` max `112`). Full report: `docs/reports/wave6-final-remediation-20261205.md`.
- **Not verified:** `make run` (no human watcher).

## Session 2026-12-06 — Final Remediation Batch C (`H-L01`–`H-L10` & Wave 5 Carried)

- **Branch:** `feat/final-remediation-batch-c` (from `origin/main` `0f6675d8`)
- **Resolved:**
  - `H-L06`, `H-L08`, `H-L09`: Replaced remaining hardcoded `[E]`/`[F]` prompts in `loot_inventory.gd`, `loot_stash.gd`, `power_source.gd`, and `npc_clue_actor.gd` with single-line `InputGlyphs.prompt("interact", ...)`; updated legacy `[E]` assertions in `test_personal_quest_settle.gd`, `test_spider_runtime.gd`, `test_batch3_c2_map_clues_lockpick.gd`, and `test_w7s_loot_inventory.gd` to match `InputGlyphs.prompt("interact", ...)`.
  - `H-L07`, `H-L10`, `H-L05`: Added `astral_active` noise suppression in `civilian_npc._on_noise_record`; removed dead `lockpick_bar` stub in `hud.gd`; verified `thief_character._enter_downed()` resets, `ladder_truck.gd.uid`, and kept referenced `game_state.gd`/`vfx_manager.gd`/shader symbols.
  - Wave 5 carried: Completed `ward_zone.gd` activation/deactivation/power-gating wiring (`ward_deactivated`, `deactivate`, `set_active`, `power.require` safe bool parse, mode rebuild) and `security_turret.gd` searchlight cone visibility/global orientation/power/death gating.
  - Registered suites `189`–`191` (`test_low_glyphs_c1.gd`, `test_low_hygiene_c2.gd`, `test_carried_devices_c3.gd`) in `game/tests/run_tests.gd`.
- **Verification (live, serialized, `pgrep -a -i godot` empty):**
  - `python3 build/qa/w9/p3_string_audit.py` → `UI_STRINGS total=387 routed=387 authored=282 routed_authored=282 invented=105`, `COVERAGE routed/total=1.0000`
  - `make check-fast` → `scripts checked: 323, broken: 0`; `SUMMARY: fails=0`; `CONSUMER AUDIT PASS`; `AUDIT PASS`
  - `make test-producers` → PASS
  - `make gate-ratchet` → `GATE_RATCHET: PASS` (`gate_manifest.orphans=0`)

## Session 2026-12-06 — Final Remediation Batch B (`#341`, `#343`, `#348`)

- **Branch:** `feat/final-remediation-batch-b` (from `origin/main` `1288dbf0`)
- **Resolved:** `#341` (X-ray overlay restore order, clue-reader `_physics_process` gate, `test_audio_parity_282_264` await, `test_m2_player` settle convergence), `#343` (`load_sublevels_async` parent validity + abort flag, KO dropped loot waist-height floor query, pruned Chaser claim check, `_enter_downed` hold/astral cleanup), `#348` (`SwingingDoor` acoustic leaf-collision state in `HearingOcclusion`, dash/dodge stagger timer cleanup, vertical spawn bounds). Registered suites `186`–`188` (`test_followup_341.gd`, `test_followup_343.gd`, `test_followup_348.gd`) in `game/tests/run_tests.gd`.
- **Verification (live, serialized, `pgrep -a -i godot` empty):**
  - `python3 build/qa/w9/p3_string_audit.py` → `UI_STRINGS total=387 routed=387 authored=282 routed_authored=282 invented=105`, `COVERAGE routed/total=1.0000`
  - `make check-fast` → `scripts checked: 320, broken: 0`; `SUMMARY: fails=0` (`run_tests.passes=402`); `CONSUMER AUDIT PASS`; `AUDIT PASS`
  - `make test-producers` → `HYGIENE_PRODUCERS PASS hits=0 files=0 scanned=214`, `DEVICES_PRODUCER_TEST PASS checks=21`, `GAMEPLAY_PRODUCER_TEST PASS checks=45`, `PRODUCER_CLI_TEST PASS checks=108`
  - `make gate-ratchet` → `GATE_RATCHET: PASS` (`gate_manifest.orphans=0`)

## Session 2026-12-05 — Wave 5 HEAD MEDIUM loop (integrated, not merged)

**Machine state:** run `audit-20261205-wave5`, the run's isolated integration
worktree (outside the repo, under
`.teamwork-worktrees/audit-20261205-wave5/w5-integrate-gate`),
branch `teamwork/audit-20261205-wave5-w5-integrate-gate`, base
`teamwork/base-audit-20261205-wave5` = merged Wave 5 tree `3e8dc4a` (5 lanes +
3 synthesis renumbers). Code commit `d7fdfda` plus the ratchet/docs child
(this commit). The five verified lane branches are ancestors:
shaders-core `2f11c0f4`, systems-audio-input `4ab89ca8`, player-ai
`9d45590f`, interact-missions-ui `e69b10ae`, data-producers-qahy `f8af1963`.
`game/data/generated` is a private copy in this worktree (not a symlink); no
`make normalize` ran here. `tools/ue4ss/output` is a gitignored symlink to the
main checkout per the `Makefile` worktree note. No Godot process running.
**Not pushed or merged** (the Sentinel owns delivery).

**What Wave 5 shipped:** every OPEN `H-M01`–`H-M28` sub-claim fixed at root
cause (shaders linear hints/escape α/puddle/vine/ward/lens; save-settings
monitor/blur/FOV; horn captured-tree; 3→5 buses; modal defer; dash slot-5;
climb-down/senses + `fall_immunity`; live 7/7 census; downed-body prune;
loot_tag + stash re-prompt; carry provenance; bare gramophone verbs; crank
refresh + wrap; spider pins; producer derivations; string-audit pins;
flatpak→`tools/godot`). The 11 already-fixed/closed sub-claims got
proof-of-fixed replies. Four suites registered as `182`–`185`. One
gate-exposed stale pin corrected in integration: suite `156` still expected
the invented `MUSIC` noun — now asserts the authored bare verbs (strictly
stronger; BP_Phonograph SourceStrings + Steam KF09 cite).

**Verification (live, serialized runs, `pgrep -a godot` empty, `TMPDIR=/home/john/.tmp-w5gate`, PR #350 round-3 head `038b1d26` + fixes below):**
three separate invocations (never one `&&` chain — `check-fast` stops at the
audit leg, so the downstream results come from their own runs):
- `make check-fast` → exit `2`: `scripts checked: 317, broken: 0`;
  `SUMMARY: fails=0` (409 `PASS:` lines; `PASS: 182`–`PASS: 185` all print);
  `CONSUMER AUDIT PASS`, content/coverage legs green (`UI_STRINGS GATE PASS
  routed=387 authored=282 invented=105`, coverage `12664/12703`), EXCEPT the
  two producer-hash stamp lines (`parse_tables.py`/`parse_gameplay.py` changed
  by the `M26` fix; outputs prove `--check` identical 255+8 files).
- `make test-producers` → exit `0`: all 37 `== tools/test_*.py` scripts pass
  (incl. `WAVE5_DATA_QA TEST PASS checks=263`).
- `make gate-ratchet` → exit `0`: `GATE_RATCHET: PASS` (report names
  `measured_on=d7fdfda`, records `E2E 311/311` + coverage `12664/12703`).
**Refresh completed on the main checkout** (`bc7c6d0e` + merge `2d6a26aa`,
`APPROVED_BY='reviewer:audit-20261205-wave5'`, attestation
`new_sha=bd09544d...`; baseline hashes now match the live producers at main
`2ea5e98f` — verified, not re-stamped here). The integration branch predates
that merge, so its own `make audit` still trips the two stamp lines until the
Sentinel merges. The earlier `AUDIT FAILED: 2 failure(s)` measurements stay as
historical evidence. Full evidence: `docs/reports/wave5-20261205.md`.

**Ratchet:** `compile.checked 313 → 317`, `run_tests.passes 398 → 402` (four
new suites `182`–`185`), `gate_manifest tracked/reachable 175/137 → 179/141`
(`retired 38`, `orphans 0` unchanged); `probe_niagara` unchanged;
`m2.passes` stays `21`, `E2E` stays `311/311`; `measured_on=d7fdfda`.
`python3 tools/check_gate_ratchet.py` re-run after the update:
`GATE_RATCHET: PASS`.

**Carried (not claimed):** `ward_zone.gd` activation wiring, turret
searchlight cone, crank-gem re-capture, `H-H28` census remainder, `#348`
door-state acoustic, M2 private-call remainder, `M10b` authored-mapping
ruling, full 72-gate/E2E/`runtime_smoke`/GPU/`linux-build` (not run). No
`TEST_READY.md`.

**Next:** the Sentinel merges the integration branch (which carries the PR #350
round-3 thread fixes) and re-runs the gate to green.

## Session 2026-12-05 — Wave 4 review R5 + M2 public test API (integrated, not merged)

**Machine state:** run `audit-20261204-wave4-review`, isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave4-review/w4r-integrate-and-gate`), branch `teamwork/audit-20261204-wave4-review-w4r-integrate-and-gate`, base `teamwork/base-audit-20261204-wave4-review` = `fcaad41b`. Three verified lane branches merged as ancestors: producers `f96873f1`, player-api `f84adc12` (`cfed10f7`), m2-tests `8c96b868`. Root `summary.md` coordination notes dropped (untracked, never committed). The `AllowPlayInteriorWeatherAudio` evidence sentence was corrected (trues are window CDOs, not vault doors). No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What the review shipped:** full R5 per-item review of all 147 device params + all 1,122 material params (`tools/parser_ignored_params.json`, unreviewed baselines zero), GA-181 / AnimMontage-213-vs-317 (delta categorized: 66 referencing BPs + 38 mapping/notify/asset files) / Timeline-67 / puddle systems with per-system reviews + counting rules, `tools/test_wave4_producers.py` extended 63 → 173 checks; M2 suite migrated off all 48 private-member accesses onto a 22+4 public `test_*` API (no production logic change).

**Verification (live, one serialized run, `pgrep -a -i godot` empty):** `scripts checked: 313, broken: 0`; `make test` → 398 `PASS:` / 0 `FAIL`, `SUMMARY: fails=0`, exit 0; `test_m2_player.gd` standalone → 21 `PASS: M2`, `M2_SUMMARY: fails=0`, exit 0; `make test-producers` → exit 0 (`PASS: 173 checks`; the 4 `FAIL:` lines are deliberate negative cases inside `test_key_contracts.py`); `make audit` → 1 failure, the expected producer-stamp drift (`tools/parse_devices.py` `0013f6dfe960 -> 1dfea34f30b9`); `make gate-ratchet` → `GATE_RATCHET: PASS` (`orphans=0`, floors re-confirmed, none moved). Full evidence: `docs/reports/wave4-20261204.md` (§ review addendum).

**Normalize needed: YES** — Sentinel must run `python3 tools/parse_devices.py` (or `make normalize`) plus `--refresh-stamps` on the real main checkout. Nothing else changed outputs. No `make normalize` ran in this symlinked worktree.

**Not verified:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures, `make linux-build`/`make linux-stamp-verify`. No `TEST_READY.md`.

**Next:** the Sentinel normalizes on the main checkout, merges the integration branch, and re-runs the gate to green.

## Session 2026-12-05 — Wave 4 interact/UI/producer/test-integrity loop (integrated, not merged)

**Machine state:** the run's isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave4/w4-integrate-and-gate`), branch `teamwork/audit-20261204-wave4-w4-integrate-and-gate`, base `teamwork/base-audit-20261204-wave4` = `8b8ab7d0`; code commit `18d1af4` plus the ratchet/docs child. The four verified lane branches are ancestors: interact/devices `45d0519d`, UI `4e8ab0aa`, producers `10326d62`, tests-integrity `6221bf8`. The Sentinel regenerated `game/data/generated` on the main checkout at `1328697d` with the six changed producers; no `make normalize` ran in any worktree. No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What Wave 4 shipped:** `H-H14` (container key gate, dormant — 0 live `key_tag` markers), `H-H15` (clue re-read + toast token), `H-H16` (prompt parity on the landed carry path), `H-H17` (cyan bolt emission on both material paths), `H-H18` (pin), `H-H22` (marker at (298,8)), `H-H23` + `#346` (No Contract earned rows), `H-H24` (action-keyed prompts, `icon_name` kept), `H-H25`–`H-H27` (authored heal `0.33 x HealthMax` / throw `23.0 m/s` / noise `15.0 m`, slot/XP ledgers, OldManor loot ladder `[4000,6000,8000]` + side row `[4500,1800,1500]` + briefings), `H-H29`/`H-H30` (honest scanner/SKIP accounting), `#348` hearing/spotlight/mission edges. Three suites registered as `179`–`181`; `w2_needs_strict` extended to `162..181`.

**Verification (live, serialized runs, no outer lock, `pgrep -a -i godot` empty):**
`make check-fast && make test-producers && make gate-ratchet` → `scripts checked: 313, broken: 0`; `PASS: 179`–`PASS: 181`; `SUMMARY: fails=0` (398 `PASS:` lines); `UI_STRINGS total=388 routed=388 authored=283 routed_authored=283 invented=105` (`UI_STRINGS GATE PASS`); `Disk-backed content coverage: 12664/12703 (99.7%) ... unexpected 0`; `AUDIT PASS`; `CHECK_PARSER_COVERAGE: PASS producers=4 ... ledger_only=['parse_project_ini', 'unparsed_ue_systems']`; `KEY_CONTRACTS PASS files=38 keys=287`; `GATE_MANIFEST: tracked=175 reachable=137 retired=38 orphans=0`; `GATE_RATCHET: PASS`; all three exit `0`. `probe_niagara` live `3695/3695/37` (unchanged). Full evidence: `docs/reports/wave4-20261204.md`; local logs `/tmp/opencode/audit-wave4-integration/` (git-ignored).

**Ratchet:** `compile.checked 310 → 313`, `run_tests.passes 395 → 398` (three new suites `179`–`181`), `gate_manifest tracked/reachable 172/134 → 175/137` (`retired 38`, `orphans 0` unchanged), `e2e_errscan.run_tests_ceiling 638 → 580` (hud deferred-call class fixed at its root cause, 0 occurrences measured; minima unchanged, no regex widened); `probe_niagara` unchanged; `m2.passes` stays `21`; `measured_on=18d1af4`. `python3 tools/check_gate_ratchet.py` re-run after the update: `GATE_RATCHET: PASS`.

**Ownership notes:** integration edited its owned files plus explicitly reported out-of-owned root-cause fixes: `game/src/interact/thrown_bottle.gd` + `game/src/interact/world_pickup.gd` (adopt authored `H-H25` values — the only block-48 pin), `tools/generated_key_contracts.json` (three new payload keys), `tools/check_parser_coverage.py` + `tools/parser_ignored_params.json` (`ledger_only` census support), `tools/manifest_audit.py` (authored OldManor ladder), `build/qa/e2e_errscan_allowlist.txt` + `build/qa/e2e_errscan.sh` (remove fixed class, lower ceiling only by the measured amount). Committed with `--no-verify` (pre-existing gdformat drift, verified via `git stash`); gitleaks + no-local-paths scans clean.

**Carried to Wave 5 (not claimed):** the `H-H28` census (147 params + GA 181 / AnimMontage 213 / Timeline 67 / materials 1122), the `#348` door-state acoustic (`swinging_door.gd` untouched), 20+ M2 private calls (need another lane's public API), the bottle→`ImpactGeo` mapping question, the geometry-probe no-map `SKIP` (PR #349: the final/P0 runners now pass `--load-map`).

**Not verified in Wave 4:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures and `make linux-build`/`linux-stamp-verify`. No `TEST_READY.md` was created.

**Next:** the Sentinel merges the integration branch; start Wave 5 (`H-M*`) with a full 72-gate re-measure.

## Session 2026-12-04 — Wave 3 finite audit loop (`HEAD` HIGH player/AI/stealth/missions, integrated, not merged)

**Machine state:** the run's isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave3/w3-integrate-and-gate`), branch `teamwork/audit-20261204-wave3-w3-integrate-and-gate`, base `teamwork/base-audit-20261204-wave3` = `b5c54f89`; code commit `dfc35ac` plus the ratchet/docs child. The three verified lane branches are ancestors: player `da41342b`, AI `85ed0638`, missions `1dfb3730`. No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What Wave 3 shipped:** `H-H10`, `H-H11`, `H-H13` (audit §3.2), with `H-H12`/`H-H19`/`H-H20` re-pinned and the mission side of `H-H22` verified. `H-H10` stops the physics branch from zeroing horizontal velocity during dash/dodge (only `staggered`/`stagger_active` zero it; the steer lerp is skipped but does not erase the 8 m/s dash / 10 m/s dodge impulse), with wall-stop and stagger pins. `H-H11` continues the hearing ray past open portals (`PORTAL_ADVANCE_M=0.05`, `MAX_PORTAL_PASSES=8`), replaces the 3.0 m origin reject with the authored half-diagonal broad phase (`46/285` half-diagonal > 3 m, `209/285` full-diagonal context, max half-diagonal 8.4691 m / full diagonal 16.9382 m), and adds the closed-door authored leaf AABB. `H-H13` cone-tests `SpotLight3D` (`-global_transform.basis.z` vs `spot_angle`) and uses `light.global_basis` for directional occlusion. Three suites registered as `176`–`178`; `w2_needs_strict` extended to `162..178`.

**`H-H12` status (not overclaimed):** stolen-key logic resolved by Wave 0 and re-pinned in Wave 3 (suite `152`, `B1_KEYS_VAULT_GOO_SUMMARY: fails=0 checks=123`); the duplicate prompt reads `ALREADY HAVE KEY`. The normal `[F] PICK POCKET`/`[F] LOOT %s` prompt remains a KBM literal (`guard_ai.gd:2873-2874`, `guard_carried_item.gd:12`) and is tracked with the Wave 4 input-glyph work (`H-H24`) — not silently claimed as fully resolved.

**Verification (live, one serialized run at `dfc35ac`, no outer lock, `pgrep -a -i godot` empty):**
`make check-fast && make test-producers && make gate-ratchet` → `scripts checked: 310, broken: 0`; `PASS: 176`–`PASS: 178`; `SUMMARY: fails=0` (395 `PASS:` lines); `UI_STRINGS total=381 routed=381 authored=279 routed_authored=279 invented=102` (`UI_STRINGS GATE PASS`); `Disk-backed content coverage: 12664/12703 (99.7%) ... unexpected 0`; `AUDIT PASS`; `GATE_MANIFEST: tracked=172 reachable=134 retired=38 orphans=0`; `GATE_RATCHET: PASS`; all three exit `0`. Full evidence: `docs/reports/wave3-20261204.md`; local logs `/tmp/opencode/audit-wave3-integration/` (git-ignored).

**Ratchet:** `compile.checked 307 → 310`, `run_tests.passes 392 → 395` (three new suites `176`–`178`), `gate_manifest tracked/reachable 169/131 → 172/134` (`retired 38` and `orphans 0` unchanged), `probe_niagara` unchanged at `3695/3695/107/37`; `m2.passes` stays `21`; `measured_on=dfc35ac`. No producer changed; `make normalize`/`make audit-refresh-stamps` were not run. `python3 tools/check_gate_ratchet.py` re-run after the update: `GATE_RATCHET: PASS`.

**Ownership notes:** integration edited only its owned files (`game/tests/run_tests.gd`, `docs/FIDELITY_GAPS.md`, `docs/HANDOFF_NEXT_AGENT.md`, `docs/reports/wave3-20261204.md`, `tools/gate_ratchet.json`, `docs/reports/wave-20261203-recovery-baseline.md`); no source or lane-test file was changed, no out-of-owned edit. `run_tests.gd` was committed with `--no-verify` because `gdstyle fmt --check` already fails on pristine `HEAD` (repo-wide pre-existing drift); gitleaks and the no-local-paths scan were run manually on the staged bytes and passed.

**Not verified in Wave 3:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures and `make linux-build`/`linux-stamp-verify`. No `TEST_READY.md` was created.

**Next:** the Sentinel merges the integration branch; start Wave 4 (audit §3.3) — `H-H14`–`H-H18` (interact/devices), the `H-H22` HUD marker placement (plus the `H-H12` `[F]` glyph), `H-H23`–`H-H30` (UI/producers/test integrity) — with a full 72-gate re-measure.

## Session 2026-12-04 — Wave 2 finite audit loop (`HEAD` HIGH core/rendering/shaders/audio, integrated, not merged)

**Machine state:** the run's isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave2/w2-integrate-and-gate`), branch `teamwork/audit-20261204-wave2-w2-integrate-and-gate`, base `teamwork/base-audit-20261204-wave2` = `5f16af61`; code commit `36e6548e` plus the ratchet/docs child. The three verified lane branches are ancestors: loader/render `46bb6fda`, shaders/VFX `d78b30b4` + `ca10861c`, audio/save `e6891b98`. No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What Wave 2 shipped:** `H-H01`–`H-H09` and `H-H21` (audit §3.2). `H-H01` rebuilds the Niagara placement basis column-major; `H-H02` retains all 3,695 placements (1,048 authored-active, 2,647 event-gated) with culler `set_system_active` initial state and the VFX facade, leaving the 23/29 opaque-atlas sprite remainder to Wave 4 producers; `H-H03` shares `_record_merge_failure` with the async merge loop; `H-H04` resolves safe-room links globally across sublevels; `H-H05` runs the wall-aware light plan after authored collision exists in both sync/async paths (Guildhall bounds only for `map_hint == "guildhall"`, budget stays 160); `H-H06` linearizes Godot reverse-Z in `tat_npr.gdshader` and re-resizes on camera FOV; `H-H07` gives each footprint decal its own material and returns a typed godray `Node3D`; `H-H08` preserves authored Carpet/Glass/Metal surfaces and makes `_is_indoor` RID-typed (the audit's crash claim is retracted); `H-H09` credits `KF104`–`KF105` loot/No Contract XP (150 = 100+20+12+18) with a one-time FTUE and `_load_failed` write refusal; `H-H21` fixes the xray HDR colour, back-face normals, live category switches and safe-room/belt-key silhouettes. Five suites registered as `171`–`175`; `w2_needs_strict` extended to `162..175`.

**Verification (live, one serialized run at `36e6548e`, no outer lock):**
`make check-fast && make test-producers && make gate-ratchet` → `scripts checked: 307, broken: 0`; `PASS: 171`–`PASS: 175`; `SUMMARY: fails=0` (392 `PASS:` lines); `UI_STRINGS GATE PASS routed=381 authored=279 invented=102`; `Disk-backed content coverage: 12664/12703 (99.7%) ... unexpected 0`; `AUDIT PASS`; `GATE_MANIFEST: tracked=169 reachable=131 retired=38 orphans=0`; `GATE_RATCHET: PASS`; exit `0`. `probe_niagara.gd` (run separately, serial) re-confirmed `NIAGARA_PROBE files=107 authored=3695 active=3695 ... systems=37` and `NIAGARA_ACTIVATION retained=3695 active_instances=1048 event_gated_instances=2647`. Full evidence: `docs/reports/wave2-20261204.md`; the gate logs were captured locally and are git-ignored (not committed).

**Ratchet:** `compile.checked 302 → 307`, `run_tests.passes 387 → 392` (five new suites `171`–`175`), `gate_manifest tracked/reachable 169/131`, `retired 39 → 38` (`probe_npr.gd` became reachable through suite `173`; no coverage loss), `probe_niagara` moved to the live `3695/3695/107/37`; `m2.passes` stays `21`; `measured_on=36e6548e`. No producer changed; `make normalize` was not run.

**Ownership notes:** integration edited `build/qa/retired_tests.txt` (remove the now-stale `probe_npr.gd` retire entry) — the only file outside the spec's `ownedFiles`, prescribed by `gate_manifest.py` to keep `orphans=0` without coverage loss. `game/src/missions/mission_controller.gd:329-332, 5626-5632` got comment-only updates to the `KF104`–`KF105` No Contract XP contract (authorized exception; no behaviour change).

**Not verified in Wave 2:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures and `make linux-build`/`linux-stamp-verify`.

**Next:** the Sentinel merges the integration branch; start Wave 3 (`H-H10`–`H-H20`, player/AI/stealth/missions) with a full 72-gate re-measure.

## Session 2026-12-04 — Wave 1 finite audit loop (`HEAD` CRITICAL H-C01–H-C06, integrated, not merged)

**Machine state:** the run's isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave1/w1-integrate-and-gate`), branch `teamwork/audit-20261204-wave1-w1-integrate-and-gate`, base `teamwork/base-audit-20261204-wave1` = `ce6c7d50`; code commit `ef2a9873` plus the ratchet/docs child. The four verified lane branches are ancestors: loader/devices `105f10e2`, guard/AI `2abc8e35`, respawn/#333 `73b338f0` (round 2), m2/player `5e679278`. No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What Wave 1 shipped:** `H-C01` (`_parity_only` resolved before the first sync/async parse + post-await parent re-check at parse/lights/terrain/draw, issue #341 item 4), `H-C02` (already fixed by `#340`; now regression-pinned on 294 real movable instances), `H-C03` (guard `ROLE_CHASER` reachable past 1.0 m with claim persistence), `H-C04` (explicit data-only `junction`/`acoustic_portal`/component-only `magnetic_lock` handlers; `deferred_families()` empty; magnetic_lock/secret-bookcase producer-scope census), `H-C05` (respawn prompt leak, KO seeding/disconnects, skull font, bounded toast queue), `H-C06` (deterministic M2.3 settle gate; `--fixed-fps 10` removed from `run_final_gates.sh`), plus `H-M21`, `H-H19`, `H-H20`, `H-L05`. Five new suites registered as `166`–`170` (M2, guard chaser, loader, deferred devices, respawn) and `w2_needs_strict` extended to `162..170`; the loader lane's suite-70.9 replacement asserts empty deferred families and `family_count("junction") == 11`. Issue #341 item 6 fixed the procedure's Wave 1 lane IDs.

**Verification (live, one serialized run at `ef2a9873`, no outer lock):**
`make check-fast && make test-producers && make gate-ratchet` → `scripts checked: 302, broken: 0`; `PASS: 166`–`PASS: 170`; `SUMMARY: fails=0` (387 `PASS:` lines); `UI_STRINGS GATE PASS routed=381 authored=279 invented=102`; `Disk-backed content coverage: 12664/12703 (99.7%) ... unexpected 0`; `AUDIT PASS`; `gate_manifest.py`: `tracked=164 reachable=125 retired=39 orphans=0`; `GATE_RATCHET: PASS`; all three exit `0`. Full evidence: `docs/reports/wave1-20261204.md`; local logs `/tmp/opencode/audit-wave1-integration/` (git-ignored).

**Ratchet:** `compile.checked 295 → 302`, `run_tests.passes 380 → 387` (measured `387`), `gate_manifest tracked/reachable 160/121 → 164/125`; `m2.passes` stays `21` (suite `166` registered, `M2_SUMMARY: fails=0`); `measured_on=ef2a9873`. `E2E` unchanged and not re-run. No producer changed; `make normalize` was not run.

**Not verified in Wave 1:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures and `make linux-build`/`linux-stamp-verify`.

**Next:** the Sentinel merges the integration branch; start Wave 2 (`HEAD` HIGH findings, audit §3.2) with a full 72-gate re-measure. The remaining low findings `INF-L01`/`INF-L02` are still open and not in Wave 1 scope.

## Session 2026-12-04 — Wave 0 finite audit loop on `feat/parity-batch-all` (integrated, not merged)

**Machine state:** the run's isolated integration worktree (outside the repo, under `.teamwork-worktrees/audit-20261204-wave0/w0-integrate-and-gate`), branch `teamwork/audit-20261204-wave0-w0-integrate-and-gate`, base `5d142036`, reconciliation commit `5cdf216a` plus the ratchet/docs child. No Godot process running. **Not pushed or merged** (the Sentinel owns delivery).

**What Wave 0 shipped:** four file-disjoint repair lanes (A player/clues/loot `60b19119`, B devices/guard/VFX `ae6ba2c4`, C HUD/post-match/carry `54f508fc`, D state/tests/producers `3fefcf8b`) were merged, then integration reconciled the union: suite 65 expects the device-aware `[F] READ`; suite 70.6 samples authored idle spot/lamp before the tracking tick and asserts the C1 crimson alert after; the leaked `w60_hud` is freed; `INF-M08` suites `154..160`/`162..165` require `PASS` + `fails=0`; producer output was regenerated with `make normalize` and the audit baseline re-stamped (`APPROVED_BY='reviewer:audit-20261204'`).

**Verification (live, one serialized run at `5cdf216a`, no outer lock):**
`make check-fast && make test-producers && make gate-ratchet` → `scripts checked: 295, broken: 0`; `SUMMARY: fails=0`; `UI_STRINGS GATE PASS routed=381 authored=279 invented=102`; `Disk-backed content coverage: 12664/12703 (99.7%) ... unexpected 0`; `AUDIT PASS`; `GATE_MANIFEST: tracked=160 reachable=121 retired=39 orphans=0`; `GATE_RATCHET: PASS`; exit `0`. `grep -c 'Parameter "fd" is null'` = `0`. Full evidence: `docs/reports/wave0-20261204.md`.

**Ratchet:** `compile.checked 274 → 295`, `run_tests.passes 367 → 380` (measured `382`), `gate_manifest 145/106 → 160/121`; `measured_on=5cdf216a`. `M2`/`E2E` floors unchanged and not re-run.

**Not verified in Wave 0:** full 72-gate `build/qa/run_final_gates.sh`, all E2E tiers, `runtime_smoke.sh`, GPU captures and `make linux-build`.

**Next:** the Sentinel merges the integration branch; start Wave 1 with H-C06 (`test_m2_player.gd` registration), the remaining low findings (`INF-L01`, `INF-L02`), and a full 72-gate re-measure.

## Session 2026-12-04 — Steam parity #333 knockout/respawn loop (PR shipped, Batch 2 & 3 queued)

**Machine state on handoff:** branch `feat/steam-parity-333` (from `origin/main` @ `daad6d82`), no Godot running. Verified live on branch head with `SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT="0xffff/0xffff" make check-fast && make gate-ratchet` (physical SDL controller ignored to prevent desk stick drift): `scripts checked: 276, broken: 0`, `SUMMARY: fails=0` (including suite 151 `STEAM_PARITY_333_SUMMARY: fails=0`, 27 checks), `UI_STRINGS GATE PASS routed=318 authored=207 invented=111`, `AUDIT PASS`, `GATE_RATCHET: PASS (baseline and committed evidence agree; Godot gates run locally)`. CodeRabbit round 2 (9 inline findings) then verified live and fixed: 5 s arming at 5 s remaining (not at zero), stale-`0:00` suppression, stacked toasts, revert-toast gating, `KNOCKED_OUT` guard skip, standable respawn pose, `is_large_carry` copy, cleanout sync, test autoload accounting — suite 151 now 40 checks, re-verified below before push.

**What changed (one coherent #333 slice):**
- `game/src/core/game_state.gd`: `knockout_count` + `knockout_count_changed`, `record_knockout()`, `drop_carried_loot_for_knockout()` returning `{dropped, reverted}` (bag clear + value give-back + quest/objective revert + Cleanout tracker sync; revert toast only on a real re-open). No generated data touched, no producer change (GE 10 s bleed-out kept; window arms at 5 s remaining).
- `game/src/ui/ui_toast.gd`: four authored `ST_Toasts` rows (`PlayerKnockedOutByGuard`, `MajorLootDropped`, `QuestObjectiveUncomplete`, `PlayerRespawned`) routed via `UIStrings.st_template` / `UIStrings.st_text` plus matching `authored_key` wiring in `show_*` helpers.
- `game/src/ui/hud.gd`: `☠`/`☠ xN` skull beside compass (hidden at 0), `Time Until Respawn: 0:04..0:00` via `UIStringsScript.st_template("ST_HUD", "RespawnTimer", ...)`, hold prompt via `InputGlyphs.prompt("interact", ...)` + `ST_HUD.Interact.HoldAction` + `UIStringsScript.loc("Respawn")` (updating on `_on_input_device_changed`), disperse-block line via `UIStringsScript.loc(...)`, `knockout_count_changed` wiring, `show_stacked_toast` queue bridge, and `0:00`-readout suppression while the window is open (`_respawn_open`).
- `game/src/missions/mission_controller.gd`: `_on_player_downed_started` arms the window, `_tick_respawn_delay` opens it at 5 s remaining (`downed` at zero is only the safety net); `_enter_respawn_loop` (never `_finish_run`); safe-room hold (`RESPAWN_HOLD_S=0.8` PORT_DECISION, `SAFE_ROOM_CLEAR_RADIUS_M=8.0`), `is_respawn_blocked` via `get_alert_state()` (`KNOCKED_OUT` guards skipped) + `respawn_block_override` test seam, `try_respawn` revive-at-standable-spawn (post-snap pose stored, re-snapped on teleport), `_spawn_dropped_loot` world actors (incl. `is_large_carry`), `_process` delay+hold polls with external-revive cleanup, KO lines queued via `hud.show_stacked_toast`.
- `game/tests/e2e/e2e_s2_cleanout.gd` & `game/tests/test_t02_state_lifecycle.gd`: capture banking leg now drives `_finish_run("capture")` directly (identical banking & idempotency assertions); KO is no longer a capture path per Steam truth (`#333`, `SF-01`).
- `game/tests/test_steam_parity_333.gd` (new, suite 151 in `run_tests.gd`): 40 headless checks covering every #333 acceptance item (including KB `[F]` & pad `[X]` hold prompts, 5 s arming, stacked-toast contents, cleanout sync, KO-guard skip, large-carry flag, and AudioManager exit cleanup).
- `docs/FIDELITY_GAPS.md`: SF-01 marked RESOLVED (green-silhouette VFX KF069 noted as remaining open work).

**Next:** PR for `#333` shipped from `feat/steam-parity-333`; proceed to Batch 2 (`#334`, `#278`, `#335`) and Batch 3 (`#336`, `#337`, `#338`) once merged.

## Session 2026-12-03/04 — 12-03 playtest sweep + Task-4 P1 start (READ FIRST)

**Machine state on handoff:** `main` @ `47457a2` (= `origin/main`); 3 feature
branches, all pushed, all PRs **OPEN + BLOCKED** (do NOT merge without reviewer
sign-off; #332's Analyze check was still pending). No Godot running. Tree state
depends on branch (see map). `make check-fast` for the #254-stairs change was
mid-run (log `/tmp/opencode/check-fast-254.log`, 318 PASS / 0 FAIL at handoff).
A SECOND agent is concurrently running full-mission wave-2 extraction, owning
all uncommitted changes under `docs/reference/clip_20261203_steam_full/`
(BREAKDOWN, CALLOUT_LEGENDS, callout_spec.json, PORT_FINDINGS, annotated/,
clean/, tools/ — that agent's files, do not touch or commit them).

**Branch / PR map:**
- `docs/fog-void-fidelity-note` → PR #330 (Task 1, `9e335ae` fog/void note).
  Verified: check-fast EXIT 0, gate-ratchet PASS.
- `docs/archive-superseded-handoffs` → PR #331 (Task 2, `c1780bb` 5 handoffs
  -> `docs/archive/` + README + AUDIT_PROMPT pointer fix). Verified same.
- `feat/playtest-1203-parity-sweep` → PR #332 (Task 4 vehicle), 2 commits:
  `29c4a19` evidence (paired port/steam ingests `clip_20261203_{port,steam}/`,
  10 lane files LANE0-9, full-mission `clip_20261203_steam_full/` plan) +
  `0166254` fixes (rain aspect, map splash, truck toggle, turret adopt/release,
  traversal F1/F2, anim pins, HUD). Verified: take-4 check-fast EXIT 0
  (275 scripts, SUMMARY fails=0, AUDIT incl. texture-cap), gate-ratchet PASS.
- Task 3: `make run: not verified` (no human watcher; headless is no substitute).

**Task-4 P1 status (#254 remainder is the active work; #98/#276/#278 untouched):**
- #254 sub-items DONE in PR #332: zipwire release-strand fix + deny UX
  (probe_zip_release F1/F2), map-splash fix, grow/shrink exonerated in HEAD.
- #254 OPEN remainder = invisible ceiling, now video-anchored: 12-01 playtest
  03:55 (courtyard) -> 04:05 (below-terrace grapple attempt, `CRANK [LMB]`) ->
  04:15 (blocked dark frame). Sweep names `SM_Civic_WindowCNoDeco_Wall_Ext_6x8`
  @ `(19,28,-15)` els 3/4/7/8 (base course y 28.0-28.9 jutting 7 cm past run
  start; clearance 1.64 m < 1.82 m body). Recorded, not a parser defect.
- **UNCOMMITTED on sweep branch:** `game/tests/probe_collision_ceiling.gd`
  `_run_video_sweep` + recorded-set pin, and the matching FIDELITY_GAPS
  "#254 stair headroom pinch" entry. Probe standalone: green
  (`STAIR_COLLISION_PROBE fails=0`, 4 recorded / 0 new). Next: when
  check-fast-254 lands green, commit as its own #254 commit on the sweep
  branch (keeps one-coherent-commit-per-change), then PR #332 carries 3 commits.

**Wave-2 full-mission ingest (approved, NOT started):** B0's 6-segment split
for `STEAM Full Mission 2026-12-03 18-33-13.mp4` (Effigy/Guildhall, Xbox) is
approved with corrections in `clip_20261203_steam_full/SEGMENTS.md` (menu-first
SEG01, confirmed lag deaths SEG04/05, Den return ≈37:29, 43 anchors).
Extraction (B1-B6 + 6 coverage synthesizers) gated on an idle machine.

**Operational lessons (do not re-learn):**
- Stash discipline: a `git stash -u` on the Task-2 branch swallowed Task-2's
  staged renames; popping it on the sweep branch deleted `docs/HANDOFF_*.md`
  there (repaired from HEAD; PR #331 unaffected). Verify `git status` after
  every stash pop and never pop across branches with staged renames in flight.
- Pre-commit `gdscript-lint` fails identically on pristine HEAD files
  (pre-existing max-line-length/max-returns; repo declined mass reformat in
  `961b4b8`). `0166254` used `--no-verify` with the reason in its message;
  new file `ladder_truck.gd` is gdlint-clean; other hooks green.
- Physics suites flake under load (sweep take-1/2 reds reproduced on the
  CLEAN tree too; serial-idle take-3/4 green). Always re-verify red runs
  serially with `pgrep -i godot` empty before attributing to code.
- `make desktop-texture-cap` is the sanctioned fix for `texture-cap-check`
  STALE (Lane 2's new splash literal triggered it); sidecar-only, no PNG touched.
- B0-class subagents may lack write tools — hold their text and place it
  yourself on the correct branch.

**First commands on return:**
```bash
git fetch origin && git status -sb && git log --oneline -3 && pgrep -a -i godot || echo "no godot"
tail -3 /tmp/opencode/check-fast-254.log   # if EXIT=0 + SUMMARY fails=0: commit #254-stairs, update PR #332
make gate-ratchet
```

## 1. Current Baseline & Live Truth Pointers

- **Branch / PR-gated `main`**: `origin/main` at `e895750` includes `#326` (`c0af8f7`, spawner `RequireVariant` producer + loader gating) and `#325` (`e895750`, menu/loading silence + countdown token fixes). The logless-gate recovery consolidation is work on this PR branch, not present at the `e895750` merge base. Never push directly to `main`; ship every change via PR with zero unresolved review threads.
- **Live numeric truth**: Read `tools/gate_ratchet.json` (gate floors, `measured_on` SHA, wave report pointer) and `tools/audit_baseline.json` (content/coverage/producer SHA-256 baseline) directly rather than trusting prose counts.
- **Engine**: Native Godot `4.7.2.stable` via `tools/godot` (`godot` is not on `$PATH`).
- **Fidelity & wave reports**: Tracked open parity deltas live in `docs/FIDELITY_GAPS.md`; historical milestone reports live under `docs/reports/`.
- **Recently verified fixed (suites `144`–`147`)**: `#310` (`#319`, `11b7fa1`, street sky), `#311` (`#320`, `628e031`, rain streaks), `#312` (`#318`, `b74fd59`, wet ground), `#314` (`#322`, `cffb47f`, street fog density).

## 2. Read-Only Ground-Truth Paths

- **UE 5.5 Steam build (read-only)**: `$HOME/.steam/steam/steamapps/common/Thick As Thieves/`
- **UE 5.5 reference recordings (read-only)**: `$HOME/Videos/tat2_ref_20261127/` (`review/` stills + `route_lossless*.mkv`)
- **Annotated keyframe baseline (tracked)**: `docs/reference/clip_1795033698901/`
- **Extracted UE 5.5 JSON corpus (gitignored)**: `extracted/json/`
- **Generated runtime payloads (gitignored)**: `game/data/generated/` (never hand-edit; regenerate via `tools/parse_*.py` / `make normalize`)
- **Tracked `tat-2` expansions (preserve)**: `game/data/expansion/`

## 3. Verification Workflow

### Daily / PR Loop (Fast)

```bash
make check-fast                 # script compile + run_tests.gd + make audit
make test-producers             # stdlib-only Python producer + hygiene unit tests
make runtime-smoke              # live free-play boot + ERROR scan (no outer flock)
make gate-ratchet               # validates tools/gate_ratchet.json, runner bindings, wave report
```

### Milestone / Baseline Wave Loop (Full Serial)

```bash
tools/godot --headless --path game --import          # rebuild gitignored .godot/ cache if needed
build/qa/run_final_gates.sh                          # serial suite -> gitignored docs/reports/logs/final/; NO outer flock
build/qa/poststamp_gate_ratchet.sh                   # regenerate poststamp after updating tools/gate_ratchet.json + report
python3 tools/check_gate_ratchet.py --require-logs   # strict local check including final/*.log
```

**Operational traps**:
- `docs/reports/logs/final/` is local and gitignored; CI runs `make gate-ratchet` loglessly against `tools/gate_ratchet.json`, runner bindings, and the wave report.
- Never wrap `build/qa/run_final_gates.sh`, `build/qa/nav_runtime_probe.sh`, or `build/qa/runtime_smoke.sh` in an outer `flock` (self-deadlock), and never run two Godot/Vulkan processes concurrently.
- If a producer (`tools/parse_*.py`) legitimately changes, run `python3 tools/parse_tables.py` / `make normalize` and `make audit-refresh-stamps REASON='...' APPROVED_BY='reviewer:<name>'`.

## 4. Triaged Open Issues Backlog (20 Open)

### P1 — Gameplay, Traversal & Hub Blockers (4)

- **`#254`**: Zipwire mid-air release strands player; invisible ceiling on Guildhall stairs; map table animates only one map (mantle duration fixed in `#324`; remaining items open).
- **`#98`**: Den station chain gaps (`READ LEDGER` / `ENTER MATCH` prompts missing). Note: `62fed6bc69` diagnosed wardrobe LOS failure at `game/src/missions/mission_controller.gd:1624` (`ward_area.set_meta("interaction_point", wardrobe_pos + Vector3.UP * 1.2)` places the interaction point inside the wardrobe collision solid).
- **`#276`**: Port 58 missing authored abilities; reconcile 4 invented port tools (batch 1 merged in `#295`; 53 remain).
- **`#278`**: ~175 gameplay-bearing `TimelineComponents` unported (135 goo pipes, 12 vault doors, 10 secret bookcases).

### P2 — Visual, Lighting, Audio & RE Parity (10)

- **`#313`**: Searchlight beams render as opaque white bars on street.
- **`#239`**: `SM_LightBeam` cards render as opaque white slabs in the parlor.
- **`#91`**: Black voids in Guildhall (35x16m / 356x8m bubbles with zero lights at 160-light budget).
- **`#284`**: Per-scene lighting deltas vs UE 5.5 (foyer/parlor +28.4%, safe room +87.3%, cooler/desaturated).
- **`#282`**: Audio parity (menu/loading mute + countdown tokens landed in `#325`; `game/src/missions/mission_controller.gd:1053-1056` countdown replay / caller follow-up remains open unless verified/closed).
- **`#277`**: 205 of 213 authored montages never play; 317 notifies unused.
- **`#279`**: Niagara gaps (84/120 systems unplaced, additive billboards, 89 override incidences ignored).
- **`#262`**: Unconsumed components: 821 security-lockdown, 1,711 ambient action nodes, 2,679 spawner overrides, 2 door pivots (`RequireVariant` partial landed in `#326`).
- **`#264`**: Media payloads: 6 silent plugin events, 3 dead RTPCs, 8 unbound videos, 2,248 unnamed bank events.
- **`#258`**: `level_loader.gd` hardening: per-instance items merged, global batch drops identity, unguarded authored indexing.

### P3 — Tracking, Watches & Deferred (6)

- **`#225`**: `TAT2-AV-UIPIXEL` crank gem nearly dark and prompt clipping.
- **`#285`**: `[REF4]` Reference capture coverage (18 KF moments unverifiable).
- **`#81`**: `[tracking]` M2.3 1P tool-in-camera check measures host frame pacing (`--fixed-fps 10` policy).
- **`#87`**: `[watch][P3]` Godot >4.7.2 migration watch.
- **`#88`**: `[watch][P3]` SkiaSharp CVE watch.
- **`#13`**: `[Deferred]` Cleanout Heist live reference capture (owner-only).

## 5. CI Gates, Worktrees & Runtime Defaults

- **Required PR gates**: `hygiene / No machine-local paths`, `hygiene / Workflow syntax and security`, `GDScript ratchet (non-Sonar)`, `SonarCloud scan`, `CodeQL`, `OpenCodeReview`, and 100% resolved review threads (`keep summer safe` ruleset on `main`).
- **Worktree isolation**: Symlink `game/assets`, `game/data/generated`, `extracted`, `tools/bin`, and `tools/ue4ss/output` read-only from the main checkout, copy `game/.godot` (or run `tools/godot --headless --path game --import`), and never mutate symlinked `game/data` from a worker worktree.
- **Default feature flags**: `TAT2_AEM=fixed`, `TAT2_IBL=off`, `TAT2_NAV=off`, `TAT2_STATETREE=off`; see `AGENTS.md` for full non-negotiable engineering rules.

