# Handoff — Thick As Thieves Godot 4.7.2 port (next session)

**Repo:** `<repo>` · **Current tip:** `38bb058` (`main`, PR #65 merge).
**W12 code/gate head:** `a0030f6` (`measured_on`); one serial **63-gate** run at
`1c13823`, `FINAL_GATES PASS gates=63`, logs in `docs/reports/logs/final/`.
**Previous baseline:** Phase 3C `3451b88` / `900f8eb` (superseded by W12).
**Godot:** `4.7.2.stable` via native `tools/godot` (`godot` is **not** on
`$PATH`). Forward+ · Jolt 60 Hz · 1280×720 base · Linux x86_64.
**Working tree:** tracked tree clean.
**Read first:** Phase 3C wave report
[`docs/reports/phase3c-route-unblock-20261128.md`](reports/phase3c-route-unblock-20261128.md);
triage [`docs/reports/phase3c-triage-20261128.md`](reports/phase3c-triage-20261128.md);
S12 A/B [`docs/reports/s12-spawn-ab.md`](reports/s12-spawn-ab.md); GPU
[`docs/reports/phase3-gpu-20261128.md`](reports/phase3-gpu-20261128.md); route
instruments [`docs/reports/phase3-played-route-instruments.md`](reports/phase3-played-route-instruments.md).
The Phase 3 handoff is superseded (its §3 root-cause claim is corrected by the
triage note).

**`main` is PR-gated.** The `keep summer safe` ruleset requires a pull request
plus the `hygiene / *` checks (Sonar and CodeQL also run). Never push `main`
directly — always land through a PR.

---

## 1. Where the project stands

| Item | State |
|---|---|
| Phase 3C wave | **Merged** (PR #22, 6 tasks strict-verified, 7th closed by merge) |
| Played route | **13/27 beats, 64/120 rows, `route_claim=none`** — partial, not relabelled |
| Gate set | **63 gates**, `make gate-ratchet` PASS at `measured_on=a0030f6` |
| Full serial re-run | **PASS 63/63** at `1c13823` (issue #24) |
| Security | Audits CLEAN, challenges PASS on every task; 4 Low follow-ups open (#29) |
| Sonar / hygiene | Green on the merge (new-reliability fixed, baseline path repo-relative) |
| WIP branches | All merged/deleted except `wip/phase3-played-route-20261128` (blocked, unmerged) |
| Issues | 28/30 closed; only **#13** (owner-only Cleanout live capture) remains open |

## 2. What landed in Phase 3C (PR #22)

- **S12 spawn link:** the mission follows the authored `BP_TATSafeRoom →`
  `SafeRoomPlayerStart` link to the Area7 P-level start `(-15.109, 26.12,
  82.775)`. A/B measured Area7 floor 26.0001, dressing 4.60 m, lantern
  4.10 m (1.63 m standable reach), KF15 13.39 m, KF16 38.03 m — vs Area6
  163.91/164.45 m and 154.50/129.84 m. The legacy Area6 pose stays the
  **contract anchor** (guards/loot/clues/escape unchanged). Never a 25.0
  floor: 25.0 is the top of `SM_Urban_Ext_Wall_4x6`, not a floor.
- **S06 reach:** capsule-centre origin, `INTERACT_RANGE` still 1.75; one
  shared predicate (`interaction_reach_origin`/`can_reach_interactable`)
  drives selection, hold, pickpocket and takedown (fixes the elevated-guard
  prompt/outcome mismatch). Den ledger probe 9→12 checks.
- **S13 driver:** net/probe split, 1.60 m labelled drop tolerance, authored
  catwalk/alley chain, real-`[F]` door, chair-aware S06 waypoints;
  `driven_partial`, 45.6 m to street.
- **NPC claims:** per-beat anchors; S22/S23 reachable via authored Lounge
  guard C_20 (~1.6 m); S19/S20 record the Novice 4-guard selection gap
  (54.0/49.4 m). **No NPC moved.**
- **SEC-01/02/03/05/07/08:** bash `case` + `..`/multi-line rejection,
  `_safe_tag`/`_contain_out`, `flock` by argv (no `-c`), canary-bound
  poststamp, `--require-usmap`, SEC-05 prose. 59 gates kept.
- **KF27 finding (no GPU):** three of four wide-pose failures are
  pose/projection (C_55 2.72 m from the eye at 15.4/38.7; C_107 end-on);
  only `core_neutral` is material/exposure. Recorded for the GPU lane.
- **Hygiene/docs:** root summaries deleted, `71417ad` assertions restored,
  S2-14 spawn expectation, baseline usmap path repo-relative, scorer
  float-tolerance.

## 3. Route state

`route_claim=none`; **13/27** captured (6 driven + 7 partial + 1 blocked +
13 not_attempted), **64/120 rows**, 0 tokens. S12 is the only `blocked` beat
(1.54 m Area7 corner-block drop vs the 1.60 m tolerance — untested end to
end, since the tolerance landed after the last cleanout run). S19/S20 stay
`not_attempted` (selection gap); S22/S23 `not_attempted` at C_20.

## 4. Next work

1. **#13 Cleanout live reference** — owner-only: the official Cleanout Heist
   capture (55-minute brick safe room), not the Staff-mission capture. Keep
   `route_claim=none` until 27/27 beats are driven.
2. **Performance matrix** — the sustained run, per-process VRAM and thermal
   pass remain pending. `perf_guard_contract` is a wrapper/thermal-contract test,
   not a performance measurement.
3. **KF27 `core_neutral` / `glow_falloff`** — authored-graph producer item
   (T_Noise2/T_Noise_01/HueShift); the side-on pose is landed and scores 8/9.
4. **Scene-variant live coverage** — the loader applies the seeded overrides,
   but the 70 override-bearing records live on Templates/Buildings that the
   loader does not spawn; Contract 02 remains `applied=0` until a data change.

## 5. Open issues

- **#13 only:** Cleanout live reference capture (owner/human-only).
- **Closed in W12:** #2 #3 #4 #11 #24–#29 #31–#49 (28 total). The 63-gate
  report is [`docs/reports/w12-issue-burndown-20261129.md`](reports/w12-issue-burndown-20261129.md).

## 6. Current gate set (63) — values to keep

Raised floors re-measured at the PR head: compile **235**/0, den_spawn
**12**/0, p1_safe **91**/0, route_npcs **8**/0, manifest **113**/73/40/0.
Everything else carried from the `5337828` logs: run_tests **329**/0, M2
**12**/0, E2E **310**/310 (T1=117 T2=110 T3=25 T4=14 S2=22 A2=22), p2
17/17, parity-only 60/60, cream GREEN 5, audio 135/0, VO 60/0, AEM 77/0,
cubemap 51/0, P5 UI 54 + `GEM_PAYLOAD layers=21`, P1 86/49/9/44/31,
landscape 7/0, nav 97/0, GC 55/0, collision
`min_coverage=0.869 coverage_ppm=868852 dropped=0 planar_skipped=2`,
locks 162, Den window 44, capture 9/23, KF27 9/9 reference-only, route
self-test 62/0, scorer 25/25, smoke exit=124 errors=0 `mission_ready=1`,
errscan `31/33 + 0-1/2 + 482-495/495 new=0`, audit 12664/12703 (floor
12660), texture 1567/796/1/0, strings 311/199/112, perf 78/78, ratchet
PASS (59 gates / 60 bindings, report =
`docs/reports/phase3c-route-unblock-20261128.md`).

```bash
build/qa/run_final_gates.sh          # 59 gates, serial; no outer flock
tools/godot --headless --path game --script "$PWD/tools/check_scripts_compile.gd"
make test                            # run_tests.gd, 329 checks
tools/godot --headless --path game --script res://tests/e2e/run_e2e_tests.gd
make audit                           # incl. string-audit + check-greps
make gate-ratchet                    # floors + committed logs agree
```

A fresh worktree needs `tools/godot --headless --path game --import` once
and read-only symlinks for `tools/ue4ss/output` + `tools/bin`; never copy
private data into git.

## 7. Machine, CI and data state

- **WIP on `origin`:** only `wip/phase3-played-route-20261128` (`ac7b3b2`,
  blocked, unmerged). All other Phase 3/3C branches deleted.
- **Extracted content** (`extracted/`, `game/assets/ue/`,
  `game/data/generated/`, `build/` artifacts, `game/.godot/`) is git-ignored
  and private. Regenerate with the producers, never hand-edit. The shared
  data tree is read-only for workers; only the integrator regenerates, into
  a private copy first.
- **Steam reference:** `~/.local/share/Steam/steamapps/common/Thick As Thieves/`
  (appid `3341000`).
- **GPU:** one Godot at a time under `/tmp/opencode/tat2-godot.lock`.
  Defaults: `TAT2_AEM=fixed`, `TAT2_IBL=off`, `TAT2_NAV=off`,
  `TAT2_STATETREE=off` (no cutover without the producer contract).

## 8. Traps to carry forward (top 10)

1. `godot` is not on `$PATH`; use `tools/godot` (native 4.7.2).
2. Never edit `game/` while a Godot process is running.
3. Do not weaken/skip/delete a test or a ratchet floor to go green; record
   the defect with evidence instead. Floors raise, never lower.
4. Do not invent a floor at 25.0 — it is a wall top; the only Area6 floor is
   the graybox top at 23.159.
5. Follow the `BP_TATSafeRoom → SafeRoomPlayerStart` **link**, never match
   `AreaIndex` to `SafeRoomIndex` (1-based Area6 vs 0-based SafeRoom7).
6. Capsule-centre reach keeps `INTERACT_RANGE = 1.75`; every consumer
   (selection, hold, pickpocket, takedown) must share the one predicate.
7. Move no NPC to pass a beat; record selection gaps honestly.
8. `MI_LightBeam_SM` stays the additive-beam exception (T2-04-C); keep its
   negative controls and the 15 authored params.
9. Shell wrappers must never interpolate caller text into `flock -c` — use
   argv; `--out`/evidence roots stay repo-contained.
10. `route_claim` stays `none` unless 27/27 beats are driven with tokens;
    a partial is reported as a partial.

## 9. Evidence map

- Phase 3C wave: `docs/reports/phase3c-route-unblock-20261128.md`; triage:
  `docs/reports/phase3c-triage-20261128.md`; S12 A/B:
  `docs/reports/s12-spawn-ab.md`; route evidence:
  `docs/reports/logs/p0b-route-driver/phase3c_route/`.
- GPU look: `docs/reports/phase3-gpu-20261128.md`; instruments:
  `docs/reports/phase3-played-route-instruments.md`.
- Fidelity tracker: `docs/FIDELITY_GAPS.md`; issues #2–#4, #11, #13, #24–#29.
- Operating rules and the full trap list: `AGENTS.md`.

## 10. Definition of done for the next wave

```bash
git status --short                       # clean
build/qa/run_final_gates.sh              # 59/59 (or more), no expected failure
make audit                               # exit 0
make gate-ratchet                        # PASS at the new measured_on
```

Then, in the same wave: update `docs/FIDELITY_GAPS.md`, a
`docs/reports/<wave>.md` with measured evidence, and this handoff (HEAD,
gates, open work); raise floors; land through a PR.

## 11. Wave-1 T4 toolchain pins (issue #72, branch `wave1/t4-toolchain-pins-72`)

Supply-chain pins, no gameplay impact. No Godot run was needed or used.

- **BETA-01 Oodle:** `tools/tat-extract/oodle_pins.json` (OodleUE
  2026-06-04-1357 / Oodle 2.9.16; zip sha `458c6694…`, lib sha
  `f21d7029…`, 1134304 bytes — zip hash measured from a fresh upstream
  download, which matched the machine-local lib byte-for-byte).
  `Program.cs` verifies zip-before-unpack, lib-before-rename, and re-hashes
  after the atomic rename; a wrong-byte file fails before any
  `NativeLibrary.Load` (proven live both ways in
  `tools/test_toolchain_pins.py`, 71 checks). `make audit` now requires
  `extracted/extract_report.json` to carry the pinned hash.
- **BETA-05 engine/SDK/NuGet:** `tools/godot` allowlists Godot
  `4.7.2.stable.official.ed1daf0bf` (native binary also hash-pinned);
  `GODOT_BIN=/bin/true` fails closed (exit 3, live-proven). `global.json`
  pins SDK `10.0.404` with `rollForward=disable`; `NuGet.Config`
  restricts restore to nuget.org and `packages.lock.json` hash-locks all
  44 transitive deps (NuGet records even exact versions as `[x, )`
  ranges, so the lock is the actual pin).
- **BETA-07/10 CVE watch (unresolved upstream, documented):** Godot 4.7.2
  (CVE-2026-110734/35/36) and FFmpeg 9.1 (CVE-2026-135733/76076) stay
  pinned; the repo's ffmpeg calls use fixed theora/vorbis + ffprobe
  (no zmq/azmq path exists) and inputs are trusted private assets, so
  exposure is config-dependent only. Upgrade path: bump pin + hash +
  baseline stamp together; never bump the version string alone.
  Residual: transitive SixLabors.ImageSharp 3.1.12 carries known-high
  NU1903 advisories via CUE4Parse-Conversion — needs an upstream release
  to clear; the lock file contains the exposure.
- **BETA-11 CI:** `sonar.yml` pins `ubuntu-24.04` (both jobs) and exact
  Python `3.11.18` (manifest-listed on 2026-11-30); all three action SHAs
  re-verified against upstream tags. Hosted runners offer no digests, so
  the fixed major image + exact tools + SHA-pinned actions are the
  control. `uvx zizmor@1.30.1` survives only in skill docs (name-only);
  no workflow uses setup-uv.
- **Post-merge unblock (integrator, main checkout):** `make build-extractor`
  (new SDK/lock state), then any extractor command — `make extract` —
  which verifies the pinned lib and writes `extract_report.json`, then
  `make audit-refresh-stamps REASON=... APPROVED_BY='reviewer:<name>'` to
  accept the re-stamped infra. APPROVED_BY is mandatory (the Makefile and
  the audit both fail closed without it) and must name the independent
  reviewer who approved the re-baseline — self-approval is recorded as such
  and still needs PR review. Until then `make audit` fails closed with
  exactly one failure (`oodle-report: MISSING`). `make test-producers` is
  green (17/17, incl. the new suite and the `test_manifest_audit` fixture
  now seeded with a pinned report).
