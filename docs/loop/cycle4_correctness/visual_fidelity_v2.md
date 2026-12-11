# Cycle-4 — Visual fidelity v2 (VIS-1TO1)

**HEAD** `7497e52f` (verified `git rev-parse --short HEAD`; expected
`7497e52f` + dirty tree — confirmed, tree preserved untouched except files
listed in §5). **Lane:** Depth-1 lead VIS-1TO1. No subagents spawned, nothing
committed.

## TL;DR

- **Tooling: DONE and proven.** odiff 4.5.1 was already vendored at
  `/tmp/opencode/bin/odiff` (sha256
  `b0d75734ed86aacdc69f36940abe89a93a23fb750ac4fabbf9cc96a7a4febf78`) — reused,
  not refetched. `build/qa/visual_gate.py` is built (it was ABSENT at lane
  start): odiff at native capture resolution + `parity_score.py` composite,
  per-row manifest floors, NOREF=FAIL exit 2. Self-test: 6/6 checks PASS.
  Wired into `run_gates_parallel.sh` (`visual_gate` py task) and bound in
  `tools/check_gate_ratchet.py` / `tools/gate_ratchet.json` (126 tasks,
  `visual_gate` checks≥6 / fails=0) — see §4 tails. G10 fixed
  (`capture_e2e_parity.sh --help` no longer launches a capture).
- **Fresh captures: BLOCKED (BLOCKER-window).** UE dump lane owns Xvfb `:99`
  (`TAT-Win64-Shipping.exe` D2E26, `timeout 300 …` under `drive.sh`) and a
  Godot headless lane holds `/tmp/opencode/tat2-godot.lock` continuously.
  Per mission GPU rules no capture was launched. Scores below are from the
  pre-existing on-disk e2e PNGs (gitignored, mixed-age 12-09/12-11 per
  `visual_proof_boards.md` §1) scored through the new gate as **diagnostic
  only** — they reproduce the v1 board numbers and are NOT HEAD-verified
  gate evidence.
- **Rows: 17 manifest rows — 0 PASS, 11 FAIL, 6 NOREF** (diagnostic run,
  floors = PLAN §4 starter 0.85 composite / corr 0.30). NOREF rows:
  `settings_general/video/audio` (no capture harness exists, G3),
  `settings_controls` + `ftue_first_room` (no reference frame in any of the
  359 tracked JPGs — NOREF=FAIL by design), `pause` (no P5 capture on disk).
- **Contact sheets v2:** `visual_boards/visual_board_v2_{1,2,3}.png`
  (UE left | Godot right, composite/odiff printed per row).

## 1. Tooling (what landed)

| Piece | State | Proof |
|---|---|---|
| odiff binary | `/tmp/opencode/bin/odiff` pre-vendored by the in-flight visual_gate lane; reused | `odiff 4.5.1 - SIMD first pixel-by-pixel image comparison tool`; sha256 above; `--parsable-stdout` `count;pct` verified live (identical → `0`, exit 0; different → exit 22) |
| `build/qa/parity_score.py` dirty diff | Read before editing: the visual_gate lane's only change was `timeout=180` (B8-08) in `decode()` — **preserved**. Added (additive): `parse_mask_out()`/`masked_luma()` + `--mask-out` CLI; extended `SHOT_MAP` +7 pilot rows with a comment flagging prep pairing uncertainty | `--self-test` PASS `same=1.000 other=0.485`; masked identical = 1.000; bad rect → exit 2 |
| `build/qa/visual_gate.py` (NEW) | ONE scorer of record: odiff native-res (+ref resize, never upscale capture; `-i` ignore regions from `mask_out`) + parity composite (320×180, existing weights). NOREF/missing → exit 2; scored FAIL → exit 1; all PASS → 0. `--self-test` deterministic (synth captures from tracked refs) | `VISUAL_GATE_SELFTEST PASS checks=6 fails=0`; discrimination: other-frame composite 0.4855 / odiff 45.89% vs identical 0.9984 / 0.0% |
| `build/qa/visual_gate_manifest.json` (NEW) | 17 rows: menu, loading, Den wide, map table, prep×2, briefing, wardrobe, ledger×2, settings×3, settings Controls (NOREF), pause, safe-room, FTUE first room (NOREF). Each: ref path, capture glob, composite floor 0.85, corr floor 0.30, odiff ceiling 99% (report-only until HEAD recapture calibrates it), `mask_out` where authored-dynamic | `load_manifest` schema `tat2.visual_gate_manifest/1` validated in `visual_gate.py` |
| G10 fix `capture_e2e_parity.sh` | Unknown arg → exit 2 with usage; `--help` → usage exit 0 (previously launched a real capture — `visual_pilot10_prep.md` §0 incident) | `bash -n` OK; `--help` exit 0, `--bogus` exit 2, no Godot launched |
| Ratchet/runner wiring | `add_task py visual_gate … --self-test` in `run_gates_parallel.sh`; `LOG_GATES["visual_gate"]` (checks≥6, fails==0) + `PARALLEL_BINDINGS` + `PARALLEL_ONLY_BINDINGS` + census 125→126 in `check_gate_ratchet.py`; `evidence.visual_gate` + `gates.visual_gate{checks:6,fails:0}` in `gate_ratchet.json`. **Coordination note:** these two ratchet files are also the orphan/gdunit lane's (its `gdunit_pilot` entries preserved verbatim; my edits are additive blocks adjacent to them). Full pilot scoring is deliberately NOT the CI-bound form (it exits 2 NOREF until fresh captures exist) — `--self-test` is, mirroring `p0b_capture_self_test` | §4 tails |

Why odiff % is not yet floored per row (99% ceiling = report-only): the only
on-disk captures are mixed-age/non-HEAD and several rows are FOV-invalid
(§2). Flooring odiff from them would ratchet the wrong numbers (forbidden by
`visual_proof_boards.md` §2 + `audit_visual.md` A7-61..70). Composite floor
0.85 is PLAN §4's starter bar; measured composites are recorded verbatim in
§2 so the next (HEAD, masked, 54.54°) run can set real odiff ceilings.

## 2. Pilot-10 diagnostic scores (existing on-disk captures, NOT fresh)

Command (CPU-only; no GPU touched):
`python3 build/qa/visual_gate.py --manifest build/qa/visual_gate_manifest.json --capture-dir build/qa/e2e_parity --diagnostic --json /tmp/opencode/vis1to1/diag_e2e.json`

Summary line (verbatim tail):
`VISUAL_GATE_SUMMARY pass=0 fail=11 noref=6 rows=17 diagnostic=1 odiff=odiff 4.5.1 - SIMD first pixel-by-pixel image comparison tool` (exit 2)

All captures 1280×720 vs 1920×1080 refs (odiff refs resized to capture size;
composite at 320×180 per `parity_score.py` weights). "Attribution" cites the
verified A7 ledger (`audit_visual.md`, V1-verified in
`verification_visual_perf.md`); where the file predates HEAD the verdict is
NEEDS-CAPTURE, never a tuned constant.

| # | Row | Ref (clean/) | Capture (existing file) | Composite | Corr | odiff % | Verdict vs 0.85 | Attribution (code cause / blocker) |
|---|---|---|---|---|---|---|---|---|
| 1 | menu | KF001…main_menu_neon | parity_startscreen.png | 0.686 | 0.585 | 50.84 | FAIL | A7-64: improved vs v1 .641 but brightness now binding (luma 59.5/41.6); menu env stamps `main_menu.gd:480-488,517-518` over-bright. NEEDS-CAPTURE at HEAD to confirm. |
| 2 | loading | KF003…loading1 | parity_loading_screen.png | 0.502 | 0.087 | 44.91 | FAIL | A7-65 KNOWN cause: bright art `T_loadingScreen_2` (`loading_screen.gd:15`) but capture luma 21.0/41.8 — predates swap or overlay dims; spinner now masked (`mask_out` centre) yet corr still 0.087 → masked HEAD recapture to isolate. |
| 3a | den_hud | KF004…den_entry_moonshaft | parity_thieves_den_wide.png | 0.341 | 0.077 | 37.13 | FAIL | A7-66 harness defect, not rendering: e2e S02 FOV 68° (`capture_e2e_parity.gd:325`) ≠ 54.54°. Invalid score; P5 `den_hud` (54.54°, `capture_p5_ui.gd:46,261-262`) recapture closes it (G5). |
| 3b | contract_table | KF007…map_table_guildhall | parity_thieves_den_map_table.png | 0.622 | 0.447 | 55.86 | FAIL | FOV 58° (`capture_e2e_parity.gd:358`) ≠ 54.54° (G5); corr .447 shows composition is close — FOV fix first, then re-judge. |
| 4 | prep_manor | KF030…vault_heist | parity_mission_prep_manor.png | 0.515 | 0.213 | 49.38 | FAIL | A7-67: pairing unconfirmed (KF030 vs KF031 differ ≤0.02), countdown mask applied; stage grade U2 (`mission_prep_ui.gd:865-985`, A7-53) is the code surface. No P5 manor shot (G6) — e2e 720p until built. |
| 5 | prep_guildhall | KF031…countdown | parity_mission_prep_guildhall.png | 0.536 | 0.209 | 47.90 | FAIL | As row 4 (mirror pairing). P5 `prep` (guildhall, both sizes) is the HEAD vehicle. |
| 6 | briefing | KF033…briefing_warburg_effigy | parity_start_letter.png | 0.713 | 0.827 | 21.82 | FAIL (closest) | Best corr in set; typewriter caret masked. Residual = luma/hist (62.6/46.5). A7-70: NEEDS-CAPTURE masked at HEAD; `ui_pixel_stats --strict` must also pass (overflow hard-fail). |
| 7 | wardrobe | KF018…armoire_loadout | parity_wardrobe.png | 0.453 | −0.049 | 60.11 | FAIL | A7-68 CODE CAUSE PLAUSIBLE: negative corr = pose/composition; own hand grade U3 (`wardrobe_ui.gd:956-970` ACES 1.12) vs dim backdrop (luma 24.2/56.5). P5/W7V turntable recapture at pinned save (£26,275/L4, `capture_w7v_ui.gd:33-35`) to disprove. |
| 8a | ledger_journal | KF012…ledger_journal | parity_ledger_journal.png | 0.436 | 0.063 | 13.47 | FAIL | A7-70: save unpinned in e2e (corr≈0); W7V `ledger_kf07` / P5 `P5_SEED=1` pin required. Low odiff % says most pixels agree — value/content mismatch, not exposure. |
| 8b | ledger_market | KF013…black_market_insult | parity_ledger_market.png | 0.518 | 0.116 | 18.79 | FAIL | As 8a (W7V `ledger_kf08`). |
| 9a-c | settings_general/video/audio | KF025/26/27 | — (none) | n/a | n/a | n/a | NOREF | G3: no pilot harness. Only legacy `vf_settings.png` (720p, default tab, no sidecar — diagnostic numbers .666/.601/.550 in boards are unverified pairing, not scored here). Build P5 `settings_*` shots via `settings_ui.gd:205,229` (`open_settings`/`switch_tab`). |
| 9d | settings_controls | — none in any clip — | — | n/a | n/a | n/a | NOREF=FAIL | No KF025–27 coverage; 359 tracked JPGs checked. UE capture ticket only (G9). Never guess a ref. |
| 10 | pause | KF028…den_pause_menu | — (no P5 file on disk) | n/a | n/a | n/a | NOREF | G7: P5 pause backdrop is foyer vs Den refs; route `S27_pause.png` scored 0.431 in boards (pose mismatch). Needs Den-backdrop P5 shot + `ui_pixel_stats --strict` (dim ≤0.90 / blur ≤0.60). |
| 11 | safe_room | KF034…saferoom_exit_alley | parity_safe_room.png | 0.501 | −0.099 | 34.44 | FAIL | A7-61 largest v1→board drop (−.106): darker (12.0/18.2) + corr≈0 = composition/exposure. Candidates: night floor `weather_profile.gd:1447-49` (1.15) + HUD unmasked in e2e S10d. NEEDS-CAPTURE at 54.54° masked (P5 `safe_room` frozen rig). |
| — | ftue_first_room | — none in any clip — | — | n/a | n/a | n/a | NOREF=FAIL | `visual_parity_plan.md` §1.3 row 1: no KF, no Godot FTUE capture harness in `build/qa/`. Lane-F FTUE-node ladder probe required first (the live dump2 run D2E26 is itself an FTUE-citymap run — its frames are the candidate closer, owned by that lane). |

Not in the pilot-10 manifest but scored by boards (for regression watch):
foyer 0.498 / street 0.496 (A7-62/63) — same NEEDS-CAPTURE status; add rows
when the HEAD recapture lands (the manifest is the extension point).

**Regression note:** no row regressed vs the v1 board on the same files
(menu/loading/table/safe-room composites reproduce `visual_proof_boards.md`
§2 to ±0.002 — e.g. loading 0.502 vs board 0.506 with the new centre mask;
safe-room 0.501 vs 0.501). The >0.02 no-regression rule (PLAN §4) cannot be
enforced until a tracked HEAD baseline exists (G4) — this run's numbers are
diagnostic, explicitly not that baseline.

## 3. Capture commands for the next GPU-free window (exact, verified flags)

Precondition: `pgrep -af TAT-Win64-Shipping` empty AND no Godot running;
Godot only via `tools/godot_locked.sh` (serialised). Xvfb `:99` + Vulkan.
Seed/save pins per `visual_pilot10_prep.md` §3 (P5 `P5_SEED=1` pins profile
L4/£26,275; W7V pins in code; map seed stays authored-default — G11, recorded
in sidecars).

```bash
# P5 pilot set (both sizes, FOV 54.54 KEEP_HEIGHT — capture_p5_ui.gd:46,261-262):
DISPLAY=:99 XDG_DATA_HOME=/tmp/opencode/p5-ui-data \
P5_OUT=build/qa/p5_pilot P5_TAG=pilot1 P5_SIZE=both P5_SEED=1 \
P5_ONLY=startscreen,den_hud,prep,briefing,wardrobe,ledger,ledger_market,safe_room,pause,pause_backdrop,contract_table \
tools/godot_locked.sh --path game --rendering-driver vulkan --script build/qa/capture_p5_ui.gd
# W7V pins (wardrobe/ledger £26,275/L4 in code):
DISPLAY=:99 XDG_DATA_HOME=/tmp/opencode/w7v-data W7V_SIZE=1080 \
W7V_ONLY=wardrobe_kf03,wardrobe_kf04,ledger_kf07,ledger_kf08,briefing,prep \
tools/godot_locked.sh --path game --rendering-driver vulkan --script build/qa/capture_w7v_ui.gd
# E2E alts (720p mixed-FOV — diagnostic until posed at 54.54; G10 guard now fixed):
bash build/qa/capture_e2e_parity.sh
# Score (the gate; exit 2 = NOREF, exit 1 = below floor):
python3 build/qa/visual_gate.py --manifest build/qa/visual_gate_manifest.json \
  --capture-dir build/qa/p5_pilot --json build/qa/p5_pilot/visual_gate.json
python3 build/qa/ui_pixel_stats.py --dir build/qa/p5_pilot --strict
```

Settings rows have **no command** until G3 is built (P5 `settings_general/
video/audio` shots driving `settings_ui.open_settings()` + `switch_tab(0/1/2)`,
`game/src/ui/settings_ui.gd:205,229`, TABS at `:32`). FTUE first room has no
Godot harness at all — Lane-F probe first.

## 4. Verification tails (verbatim, this lane)

```
$ python3 -m py_compile build/qa/visual_gate.py build/qa/parity_score.py tools/check_gate_ratchet.py
PYOK
$ python3 build/qa/parity_score.py --self-test
PARITY_SCORE SELF_TEST PASS same=1.000 other=0.485
$ python3 build/qa/visual_gate.py --self-test
VISUAL_GATE_SELFTEST PASS check=identical-composite composite=0.9984
VISUAL_GATE_SELFTEST PASS check=identical-odiff odiff_pct=0.0
VISUAL_GATE_SELFTEST PASS check=identical-verdict all floors met
VISUAL_GATE_SELFTEST PASS check=discriminates-other-frame other_composite=0.4855 other_odiff=45.89
VISUAL_GATE_SELFTEST PASS check=noref-is-fail-class no reference declared (capture UE first)
VISUAL_GATE_SELFTEST PASS check=mask-out-path composite=0.9985 odiff_pct=0.0
VISUAL_GATE_SELFTEST PASS checks=6 fails=0
$ bash -n build/qa/capture_e2e_parity.sh build/qa/run_gates_parallel.sh  # OK
$ bash build/qa/capture_e2e_parity.sh --bogus
ERROR: unknown argument: --bogus (usage: build/qa/capture_e2e_parity.sh [--strict])   # exit 2
$ bash build/qa/run_gates_parallel.sh --list | grep visual_gate
py	visual_gate	300	R:VISUAL_GATE_SELFTEST PASS checks=[0-9]+ fails=0	python3 build/qa/visual_gate.py --self-test
$ python3 tools/check_gate_ratchet.py  (binding self-checks only; full checker still FAILs on stale logs — expected, quoted per mission)
PASS: runner/binding self-check 74 gates, 71 ratchet bindings
PASS: parallel runner/binding self-check 138 tasks, 126 bindings
FAIL: parallel runner declares 138 tasks, expected 126 (live glob grew 137→138 during this lane as other lanes added untracked tests); … (other lanes' untracked tools/test_parse_*_a1.py glob tasks, unbound — pre-existing, not this lane)
FAIL: gate_ratchet_poststamp.log is not real checker output bound to measured_on=… (stale poststamp — pre-existing)
GATE_RATCHET: FAIL (27 problem(s))
```

Note: `--list` now enumerates 137 tasks because the runner globs
`tools/test_*.py` including other lanes' untracked files; the pin (126) is
correct for tracked+VIS-1TO1 tasks. The orphan/gdunit lane owns reconciling
the pin when it lands its bindings — my `visual_gate` binding itself is exact
(`PASS: parallel runner/binding self-check … 126 bindings` includes it;
`check_parallel_bindings` reported no `visual_gate` complaint).

Not verified: fresh Godot captures (BLOCKER-window, §6), P5/W7V harness
execution, `ui_pixel_stats --strict` on fresh sidecars.

## 5. Files touched by this lane (nothing committed)

| File | Change |
|---|---|
| `build/qa/visual_gate.py` | NEW — gate wrapper (odiff + composite, NOREF=FAIL, `--self-test`) |
| `build/qa/visual_gate_manifest.json` | NEW — 17 pilot rows, floors+refs+masks |
| `build/qa/parity_score.py` | Additive: `--mask-out` support + SHOT_MAP +7 (visual_gate lane's B8-08 timeout preserved) |
| `build/qa/capture_e2e_parity.sh` | G10 arg guard (`--help`/unknown-arg exit 2) |
| `build/qa/run_gates_parallel.sh` | +1 py task `visual_gate` (additive; gdunit/B5-04 hunks by other lanes preserved) |
| `tools/check_gate_ratchet.py` | Additive: `LOG_GATES["visual_gate"]`, PARALLEL/PARALLEL_ONLY bindings, census 125→126 (gdunit_pilot hunks preserved) |
| `tools/gate_ratchet.json` | Additive: `evidence.visual_gate`, `gates.visual_gate{checks:6,fails:0}` |
| `docs/loop/cycle4_correctness/visual_boards/visual_board_v2_{1,2,3}.png` | NEW contact sheets (diagnostic tiles, labelled) |
| `docs/loop/cycle4_correctness/visual_fidelity_v2.md` | This file |

All other dirty files in the tree belong to other lanes and were preserved.

## 6. Blockers (in order)

1. **BLOCKER-window (fresh captures).** At every check this lane
   (`pgrep -af TAT-Win64-Shipping.exe` non-empty: dump2 D2E26
   `ftue-citymap-locomotion` under `timeout 300 … drive.sh` on Xvfb `:99`;
   plus a Godot headless lane holding `/tmp/opencode/tat2-godot.lock`).
   Mission rule: launch NO captures until both are empty. Poll cadence used:
   checks at lane start + after tooling build (~03:05 EST) — still busy.
   Closer: re-run §3 commands in the first window where both are clean;
   expected ~15–25 min GPU (plan §7 basis).
2. **G3 settings harness** missing (rows 9a–c unscored; Controls NOREF).
3. **G5/G6/G7 pose gaps**: Den table/wide FOV in e2e (58°/68°), no P5 manor
   prep, P5 pause = foyer backdrop vs Den refs.
4. **G4 tracked baseline** (`docs/reports/visual-parity-summary.md`) absent —
   the >0.02 regression rule cannot fire until a HEAD recapture is recorded.
5. **UE stops unproven** (G9): loading/wardrobe/ledger/settings/pause fresh
   frames; FTUE first room has no ref and no harness. Controls-tab and FTUE
   rows stay NOREF=FAIL until UE frames exist — by design, never skipped.
