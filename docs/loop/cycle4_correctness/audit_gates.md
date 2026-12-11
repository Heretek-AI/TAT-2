# A8 — tests/gates/hygiene audit (cycle4, Depth-1 lead)

- **HEAD:** brief `aee166a0`; live `4acab3c2` (parent `aee166a0`), dirty tree (16 modified incl. 3 probes + 4 tests + dump2). Committed-tree numbers identical at both (leaf-verified: no `game/tests`/`build/qa`/`gate_ratchet.json` diff `aee166a0..HEAD` except untracked below). Leaves were READ-ONLY; no Godot run in audit phase (lock contended). Fix-phase Godot run is recorded in §7.
- **dump2 preserved:** `tools/re/offline_dump/dump2/{drive.sh,live_actors.py}` dirty-modified by other lanes — untouched here.
- **Counts:** 250 tracked `.gd` tests (251 on disk, 1 untracked) · 209 manifest-reachable · 38 retired · **3 committed orphans (+1 untracked)** · 193 suites (anti-vacuity universe) · serial 73 gates · parallel **125 tasks live vs 124 pinned** · ratchet `()` bindings: serial 8/73, parallel-bound 57/124 of which **48 prove exit-0 only**.

## Top-5

1. **P0 — gate_manifest red at committed HEAD:** 3 orphans landed in `aee166a0` unregistered (`test_cycle4_scramble.gd:1`, `test_cycle4_data_freshness.gd:1`, `gdunit/test_hearing_port_tags.gd:1` vs absent from `run_tests.gd` table + both runners + `retired_tests.txt`). First gate of both runners (`run_final_gates.sh:326`, `run_gates_parallel.sh:161`) cannot pass; ratchet `orphans=0` floor (`gate_ratchet.json:118`) violated. Fix-lane: fixed for gdUnit pilot by §7 hook wiring; the 2 `test_cycle4_*` still need suite rows or retirement (Depth-0 adjudication, not this lane).
2. **P0 — `test_parse_producer_re` unbound + vacuous:** breaks 124 pin (`check_gate_ratchet.py:1010,1381-1394`: "125 tasks, expected 124", "no binding") AND proves nothing: file is pytest-style (`tmp_path`/`monkeypatch`, no `__main__`); direct `python3` run (leaf-verified) exits 0 executing zero tests. Same shape risk for all 48 marker-`none` glob tasks (`run_gates_parallel.sh:140-142`).
3. **P0 — 4 skip/unconditional-pass suites** (A8-01..04 below): broken impls pass green today.
4. **P1 — 48 parallel `()` tasks exit-only** + 7 serial marker gates with no numeric floor (`checks=[0-9]+` accepts 0).
5. **P1 — lefthook gdUnit4 + godot-dead-code dead-on-arrival** (repo-root path assumption) — **fixed §7**; AGENTS L93 false + moratorium self-contradiction (proposed wording §6, not edited here).

## 1. Vacuous/weak suites beyond anti-vacuity's 4 heavy + 6 mock-review

`python3 build/qa/test_anti_vacuity.py` (leaf-run): `files=251 suites=193 helpers=18 retired=38`; flags 3 vacuous — **all false positives** (see §1c); `FAIL suites=193 vacuous=3 EXIT:1`. Unconditional `_check(true,…)` sites: 9 in 7 suites (excl. intentional meta-test `test_tests_integrity_wave4.gd:118-119`).

### P0

| ID | Test site | Impl it fails to discriminate |
|---|---|---|
| A8-01 | `game/tests/probe_cubemap.gd:198` `_check(true,"converted cubemap index present")` | `CubemapLoader.ambient_for_preset:108` / `ambient_for_ue_path:116-131` (`game/src/core/cubemap_loader.gd`) discards `cm2`; wrong path/mode (`available=false`) passes. Discriminator: `cm2.available==true` + faces==6. |
| A8-02 | `game/tests/test_w5_systems_audio_input.gd:181` `_check(true,"null-horn … no-op")` | `game/src/core/audio_manager.gd:2875-2887`; removing `horn!=null` guard `:2886` (plays/crashes on null) passes; scene-change guard same line untested. Discriminator: spy count of `_play_stream_3d` calls ==0; swap `current_scene` mid-await. |
| A8-03 | `game/tests/probe_player_ai_wave5.gd:147` `_check(true,"dash builds no fallback mesh")` (else-branch, `fp_tool_root==null`) | `game/src/player/thief_character.gd:6374-6399`; wrong-branch `_build_fp_blackjack_fallback():6399` for `"dash"` never exercised. Discriminator: assert root non-null, then `get_child_count()==0` (as `:145`). |
| A8-04 | `game/tests/test_r1_niagara_status.gd:167` `_check(true,"artifact predates skipped table")` | `tools/parse_niagara_overrides.py:280-308` always emits `skipped_rows`; dropping it / stale artifact passes. Violates AGENTS rule 3 (missing data = FAILURE). Discriminator: fail-closed `_check(doc.has("skipped"),…)`. |

### P1

| ID | Test site | Gap |
|---|---|---|
| A8-05 | `probe_personal_quest_subset.gd:481` `_check(true,label+" has no authored yaw")` | never asserts `global_rotation.y≈0` (siblings `:477` do). Retired (`retired_tests.txt:27`) → P1. Discriminator: `absf(angle_difference(yaw,0))<=0.01`. |
| A8-06 | `test_focus_walk.gd:245` `_check(true,"freed settings panel owns no focus ring")` | `focus_nav.gd:248 ring_is_complete()` never called on freed path; leaked owner passes. Discriminator: `not ring_owns(settings)`. |
| A8-07 | `probe_player_ai_wave5.gd:228` `_check(true,"M14 live census skipped")` | absent `player_tools.json` passes vs impl constants (`:238+`). Same skip-as-pass as A8-04. Discriminator: `_check(false,…)` on missing data. |
| A8-08 | `test_wave2_fix_c_turret_devices.gd:158-172` (5/22, ratio 0.50 — linter ≤0.50 misses) | substring pins (`find("D1E4FF")`, `"PORT_DECISION"`, `VolumetricScatteringIntensity 0.0`) hit comments in `security_turret.gd:47-56`; comment-only edits pass, breaking `SPOT_COLOR:56`/`SPOT_ANGLE_DEG:58` use `:411-413` uncaught (only `:174-178` checks constants). F06-90 class. Discriminator: live turret spot color/angle behaviour. |
| A8-09 | `test_r1_beam_volumetric.gd:95-113` (7/15, 0.47) | text pins on `tat_beam.gdshader` (`smoothstep(0.0,0.08`, `center_line_thickness=0.015`); valid refactor fails, inverted `radial_axis` passes. Discriminator: loader material-param probe / compile+sample. |

Benign P2 lint noise: `probe_auto_exposure.gd:178,223` guarded markers after `_check(false,…);return` (`:175-177,:204-222`) — breakage still fails.

### 1c. Anti-vacuity linter false positives (fix linter, not suites)

- `gdunit/test_hearing_port_tags.gd:22-48` real `assert_str/assert_float` vs `HearingData.resolve_port_tag` — patterns missing in linter.
- `probe_npr.gd:31-44`, `probe_viewmodel_truth.gd:77-88` use `printerr("…FAIL…")+quit(1)` without `print` — linter `FAIL_PRINT_RE` requires `print(FAIL` (`test_anti_vacuity.py:61`, window `:214-220`).

Mock sweep beyond the 6 flagged: sampled `test_missions_wave3.gd:117,140,164`, `test_jam_damage.gd`, `test_t10_gameplay.gd` — all assert arg+count, discriminating (sample, not exhaustive).

## 2. Marker-only `()` ratchet bindings (live count)

Checker bare run (`tools/check_gate_ratchet.py`, no `--require-logs`): `FAIL (15 problem(s))` — incl. `measured_on` poststamp mismatch (`865c2cfe…` vs `c9442f18…`), stale-log errscan denominator `8`, `125 tasks expected 124`, `test_parse_producer_re` unbound. Verbatim FAIL lines in lane transcript.

- **Serial: 8 of 73** (`check_gate_ratchet.py:1011-1085`): `probe_safe_dressing, probe_render_t07, probe_turret_120_122, probe_turret_tracking` (`:1027-1030`), `test_check_nav_census, test_analyze_counts, test_e2e_errscan_min_tamper` (`:1072-1074`), `gate_ratchet` (`:1084`). Checker skips them (`:1479`); runner side not exit-only (`gate_marker_re` `run_final_gates.sh:421-442`, `gate_marker` `:1130-1140`, `gate_ratchet` static-bound `:1277-1282`). Residual hole: **no numeric floor** — `SAFE_DRESSING PASS checks=[0-9]+` accepts `checks=0`.
- **Parallel: 57 of 124 bound are `()`** (`:1149-1274`) = 8 serial + 49 parallel-only allowlist (`:1096-1148`, enforced `:1402-1414`). By runner assertion: **9 have markers** (4 probes, census, analyze, tamper, `gate_ratchet`, `probe_leak_env` — weakest: marker only `L:PROBE start`); **48 are `none` = exit-0 only** (`run_gates_parallel.sh:140-142` py glob, `:143 test_parse_nav`, `:262 test_fetch_vgmstream`). A gutted/no-op script passes both layers.
- **P2:** checker prints unconditional `PASS: parallel runner/binding self-check` (`:1437-1440`) even while recording FAILs. Stale comments: `:782` claims `run_tests_min=11` (JSON: 5, `gate_ratchet.json:105`); `:1005-1009` py 60 (live 61); `:1088-1095` partition no longer sums.

## 3. Errscan ceilings 26/2/14 — re-derived

Live lockstep **consistent**: `e2e_errscan.sh:134 CEILING=([e2e]=26 [e2e_a2]=2 [run_tests]=14)` + minima `:210-212` (24/0/5) = `errscan_minima.json` = `gate_ratchet.json:99-105` = allowlist sums (13+10+1+2=26, 2, 3+5+1+1+1+1+1+1=14) = H-H29b `test_tests_integrity_wave4.gd:458` (`==26 … ==2 … ==14`). e2e completion `(310|311)/311` consistent (errscan `:145`, both runners, ratchet floor 311).

Re-derived actuals (`grep -c 'ERROR:'`):

| Dir | e2e (26) | e2e_a2 (2) | run_tests (14) |
|---|---|---|---|
| `final/` 2026-12-09 complete EXIT 0 | 24 (13 Lambda-freed + 10 `!is_inside_tree()` + 1 SceneCull RID) | 1 (resources-in-use) | 5 (`[save_system]` only) |
| `final-parallel/` 2026-12-11 EXIT 1 | 24 raw, no completion SUMMARY | 0 | 11 (5 + 6 teardown ×1), no completion marker |

**P1:** ceiling 14 not derivable from any complete green log (complete measures 5; the 11-count parallel log fails errscan itself) — 6×1 teardown headroom. Exact-pin (`check_gate_ratchet.py:790-794`) fails on stale `final/` (`…/8` denominator) until fresh full run restamps. e2e resources max-2 slot exercised in neither dir for e2e.

Other stale pins: `GOALS.md:110,127,131` (`run_tests 8`, compile floor 332 vs live 391 `gate_ratchet.json:86`, manifest 194/156/38 vs live 250/209/38) — self-labelled `c653e0ea` but presented live. `docs/REWRITE_SUMMARY.md:29` `222/186/36` matches no tree. Compile floor 391 is `>=` from `c9442f18` (632 tracked `.gd` under `game/`) — toothless as count pin. Ratchet `tracked=247` (`gate_ratchet.json:120`) < live 250: floors-as-minima made the 3 orphans silently addable (P1). Stale copies are comment/history only elsewhere (`test_tests_integrity_wave4.gd:446-457`, `e2e_errscan.sh:25-62` narrate 8→16→8→14 correctly).

## 4. Dead/orphan tests + serial-vs-parallel drift

`python3 build/qa/gate_manifest.py` → `tracked=251 reachable=209 retired=38 orphans=4 FAIL` (exit 1); at `aee166a0`: `250/209/38 orphans=3`. Reachable channels (disjoint): run_tests suite rows 151, bare `--script` children 4 (`test_review_baker`, `test_w1a_zipwire_crank`, `test_w1d_menu_seed`, `test_w9_progression`), in-process `load()` 8, serial explicit `--script` 44 (incl. e2e runner), e2e `load()` tiers 9, transitive fixtures 2 (`probe_npr.gd` via `test_shaders_wave2.gd:190`; `test_wave2_fix_b_smoke.gd` via `test_wave2_fix_b.gd:33`) = 209 ✓. Retired 38/38 exist, 0 reachable/stale/dup. Dual-registered (suite + serial gate, double-run) 9: `probe_auto_exposure, probe_cubemap, test_audio_control, test_gc_break_trigger, test_m2_player, test_vo_director, test_w10a2_civilian, test_w10a2_cream, test_w10a2_guard_placement` (P2 waste).

Orphans: `test_cycle4_scramble.gd:1`, `test_cycle4_data_freshness.gd:1`, `gdunit/test_hearing_port_tags.gd:1` (all @`aee166a0`, only self-refs), + untracked `test_cycle4_relabel_w1.gd:1` (P1: stays red if committed as-is).

Drift: serial **73** (`run_final_gates.sh:209,1181-1182`) vs parallel **125 live** (py 61/godot 55/tail 8/smoke 1; pin 124). By name parallel ⊇ serial (serial-only ∅; +52 = 47 py-glob folded serially into `producer_tests` `run_final_gates.sh:1125` + `test_anti_vacuity`/`oracle_gate`/`probe_leak_env` + named `test_parse_nav`/`test_fetch_vgmstream`). By invoked script **identical** (44 = 44, symdiff ∅). Drift = exactly `test_parse_producer_re` (§2). Manifest blind spot (P2): `gate_manifest.py:190-194` credits only serial entry; parallel passes scripts via `$s` loop vars (`run_gates_parallel.sh:163-218`) invisible to literal regex (`:40,45`) → 181 by replication. Comment drift: `run_gates_parallel.sh:126` "godot parallel" vs `:444 run_shard_parallel godot 1`. Checker binds both runners (`check_gate_ratchet.py:990,1003-1004,1086`) — prior serial-only gap closed.

## 5. Lefthook inert pilots + hygiene

**gdUnit4 job dead-on-arrival (P1) — fixed in §7:** `lefthook.yml:189-220` probed repo-root `addons/gdUnit4/runtest.sh` (`:200`), bare `godot` (`:204-205`), `tests|test` dirs (`:211`) — none exist at root (real: `game/addons/gdUnit4/`, `game/tests/gdunit/`, `tools/godot`); all skip branches `exit 0` even under strict. Vendored runner needs cwd=`game/` (`runtest.sh:58 --path .`). Collateral: `godot-dead-code` requires repo-root `project.godot` (`:183-184`) — also always skips (report-only here; fix = `game/project.godot` + advisory stdin path, Depth-0).
**Shellcheck exclude CORRECT:** `lefthook.yml:119-124` excludes exactly `game/addons/gdUnit4/runtest.sh` (tracked, sole `.sh` under `game/addons/`); exclusion is load-bearing (`shellcheck -S warning` exits 1: SC2086 ×2 `:58,:63`, SC2034 `:64`).

**no-local-paths coverage (P1 gaps):** 3 layers differ — lefthook staged-only canonical (`lefthook.yml:27-44`), CI whole-tree minus excludes (`hygiene.yml:22-27`), `tools/test_hygiene.py:22-26,32,39` tracked `*.sh/*.py/*.gd` under `build/qa`+`tools` only (broader pattern). Measured: broad `/home/` 850 hits; canonical 357 all inside CI-excluded dirs (grandfathered, still tracked); **53 broad lines → 51 distinct files outside exclusions pass both gates** (appendix A). Miss classes: unlisted subdirs (`.steam/.cargo/.local/Videos/Pictures/tat2-ref-build`), `~/`, `$HOME`, `/tmp/…`, `../other-repo`, binaries, pre-existing/unstaged.

## 6. Docs rot — AGENTS.md ≥6 claims spot-checked

| Claim | Live | Verdict |
|---|---|---|
| L88 `check-fast` = compile+tests+audit | `Makefile:330-334` adds 4th leg `port-copy-check` | STALE P2 |
| L93 `gate-ratchet` "logs if present" | `Makefile:233-236` passes `--require-logs` unconditionally; `run_final_gates.sh:9-14` warns fails-absent; `check_gate_ratchet.py:1902` | **FALSE P1** |
| L94,112-116 parallel "same verdicts", tail preserved | `run_gates_parallel.sh:240-251` tail + pins `:241-244` identical; counts 73 vs 125 | TRUE pins, STALE count wording P2 |
| L96 serial writes `final/`, no outer flock | `run_final_gates.sh:98,101-130,190-192`; `.gitignore:64` | TRUE |
| L97-98 `--list` exit 0, `--only=…`, `JOBS=` | `run_gates_parallel.sh:55-56,82,90-93,162,164,194,275-283` | TRUE |
| L151-154 texture caps exist | `Makefile:371-379` both `--cap 1024`, in `audit` `:166`; ratchet `capped=810` no AGENTS number to contradict | TRUE |
| L77-78 `tools/godot` native-first | `tools/godot:18-19` pin+hash, Flatpak last; `godot` absent from PATH | TRUE |
| L117-121 moratorium: serial not sanctioned, parallel subsets sanctioned | contradicted by `Makefile:320-324` ("stay canonical for the milestone") + AGENTS DoD L188-192 requiring `check-fast`+`gate-ratchet` | **STALE/contradictory P1** |
| L31-32 "Tier-2 caps 241/27" | numbers in `tools/parse_materials.py:2024-2025` (census `:2000-2002`), not `parse_tables.py` (`:1631` unrelated) | STALE attribution P2 |
| L13-14 floors in ratchet+baseline JSONs | both exist; `gates`=60, `evidence`=70 keys, `measured_on=c9442f18` lagging (noted in JSON) | TRUE P2 |
| L24-25 audit ledger @`db3ee7f2` | dir INDEX+01–08+appendices; commit exists | TRUE |

**Proposed corrected wording (Depth-0 to land; NOT edited here):**
- L93 → "`make gate-ratchet` validates `tools/gate_ratchet.json`, runner bindings, report **and the local `final/` logs, which are required** (`--require-logs` unconditional, `Makefile:233-236`); absent/stale `final/` fails — run `build/qa/run_final_gates.sh` first."
- L117-121 → either delete moratorium paragraph, or: "Legacy serial gates remain canonical for milestones (`Makefile:320-324`); `make gates-parallel` subsets are the sanctioned **fast-iteration** path, with verdict parity enforced by `tools/check_gate_ratchet.py` bindings on both runners." Pick one; current text contradicts the repo's own DoD.

## 7. Fix applied (same session): lefthook gdUnit4 pilot

`lefthook.yml` gdunit4 job only: direct `GdUnitCmdTool.gd` invocation per pilot spec (`--path game --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/gdunit -rd /tmp/opencode/a8-gdunit-reports`) via `tools/godot_locked.sh` (fallback bare `godot`); vendored `runtest.sh` not used (its `--path .` requires cwd=`game/`). Verified: `lefthook run pre-push --job gdunit4 --all-files` → `Statistics: 4 test cases | 0 errors | 0 failures | 0 flaky | 0 skipped | 0 orphans | PASSED`, `Exit code: 0`. Observed: GdUnit dual-writes default `game/reports/report_1/` despite `-rd` (cleaned after run) — Depth-0: gitignore `game/reports/` or accept churn. Hook wiring does **not** register the pilot in `run_tests.gd`/manifest — orphan #3 remains a Depth-0 registration decision (Top-1).

## Appendix A — `/home/` live misses outside CI exclusions (machine-counted, distinct files)

`git grep -l -I '/home/'` minus CI-excluded prefixes (`.omo/`, `docs/reports/logs/`, `build/qa/w9|w10|review_20261124/`): **51 files**. Per-file adjudication needed — do NOT mass-edit (lefthook gates new staged canonical-pattern hits).

```
.agents/skills/spoonfeeder/SKILL.md
build/qa/p0b_route.gd
docs/audit_line_by_line/08_tests_gates_build.md
docs/audit_line_by_line/appendix_file_inventory.md
docs/audit_post_rewrite/09_rewrite_diffs_tech_debt.md
docs/audit_post_rewrite/CR457_BREAKPOINT_DECISION.md
docs/audit_post_rewrite/_fresh_09_rewrite_diffs_tech_debt.md
docs/FIDELITY_GAPS.md
docs/loop/cycle_3/hunt/laneD_binary_graphs.md
docs/loop/cycle4_correctness/gdstyle_report.md
docs/loop/cycle4_correctness/r2_receipts.md
docs/loop/cycle4_correctness/r2_receipt_targeting.md
docs/loop/MASTER_PROMPT.md
docs/loop/offline_dump/laneA_offline_cooked.md
docs/loop/offline_dump/laneD_static_binary.md
docs/reports/capture-containment-20261129.md
docs/reports/fidelity-mechanics-wave.md
docs/reports/gc-bookcases-verification.md
docs/reports/gpu-phase12-20261127.md
docs/reports/handoff-archive-20261127.md
docs/reports/handoff-archive-20261128.md
docs/reports/integration-verification-20261127.md
docs/reports/kf27-pose-20261129.md
docs/reports/navmesh-p0-p2-20261127.md
docs/reports/navmesh-p0-p2-verification.md
docs/reports/navmesh-spike.md
docs/reports/p0b-live-capture.md
docs/reports/p1-doors.md
docs/reports/p4-exposure-verification.md
docs/reports/p4-landscape-beam-20261127.md
docs/reports/p4-landscape-beam-verification.md
docs/reports/p4-mirrors-20261127.md
docs/reports/p4-mirrors-verification.md
docs/reports/phase0a-20261127.md
docs/reports/phase2-ui-20261127.md
docs/reports/phase2-ui-verification.md
docs/reports/phase3-baseline-20261127.md
docs/reports/r8-live-run-review-20261124.md
docs/reports/sec-lows-20261128.md
docs/reports/sprint-wave3-plan-20261208.md
docs/reports/visual-fidelity.md
docs/reports/w11-audio-20261127.md
docs/reports/w11-audio-verification.md
docs/reports/w12-issue-burndown-20261129.md
docs/reports/w5f-sonar-p0.md
docs/reports/wave5-20261205.md
docs/re_validation/_cache_inventory_fresh.md
game/tests/test_w5_systems_audio_input.gd
tools/parse_audio_control.py
tools/parse_wwise.py
tools/test_hygiene.py
```

Leaf counted 53 lines / "distinct files" incl. `tools/test_hygiene.py` itself (pattern self-definition) — machine recount here: **51 files**. Note `game/tests/test_w5_systems_audio_input.gd` is a live gated suite (A8-02) with a `/home/` line; `tools/parse_*.py` are producers (AGENTS rule 5: fix producer, regenerate).

## Appendix B — BLOCKERs / not verified

- Godot suite execution not re-run in audit phase (brief: forbidden, lock contended) — runtime verdicts rely on logs/ratchet, except §7 pilot run.
- Dirty tree (16 modified, other lanes incl. dump2) may shift counts; committed numbers quoted at `aee166a0` where they differ.
- `test_cycle4_scramble`/`test_cycle4_data_freshness` registration + `godot-dead-code` path fix + AGENTS.md edits: Depth-0, not this lane.
