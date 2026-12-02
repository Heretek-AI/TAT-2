# Wave Report — 2026-12-02: Wave 1 remediation, playtest fixes, and three audit waves

**Base:** `950b7b3` (Wave 1/2 merged) → **merged HEAD** `099f559` (17 further PRs).
**Teams:** all subagents on `magpie/opencode-go/beam-contributor`; Depth 0 ran the merge train, verification and integration.

## 1. Merged PR ledger

| PR | Scope | Issues | Merge SHA | Verification (Depth 0) |
|---|---|---|---|---|
| #266 | turret fire no longer uses the smoke-bomb plume; one head per turret | #253 | `ca5f4d3` | compile 253/0; `PT_TURRETS` 8/8; 229 authored heads = 229 adopted |
| #275 | `parse_umg` audit producer stamp + Wave 2 audit report | — | `0ce417d` | `make audit` PASS; texture cap 0 offenders |
| #267 | Den: labelled toggle, gramophone, candle emissive, telescope spin | #255 | `931446f` | compile 253/0; suite 119 `CREAM_PROOF: GREEN passes=5` |
| #268 | safe-house HUD marker with authored icon | #257 | `f883f24` | `SAFEHOUSE_MARKER PASS checks=7`; icon 11.2 KB |
| #269 | case-insensitive door mesh resolution + void diagnosis | #256 | `a800733` | `orphan_doors=0 total=155`; void measured, not patched |
| #271 | 9 dropped device params + `MRO` ORM alias | #261 | `3c67492` | producer tests 21 + 14; `NewBoxExtents` 143, `Seed` 126, `LargeMeshes` 37 |
| #265 | zipwire release detach via one helper; swing-suppression clear | Refs #254 | `c9b16c5` | compile 254/0; `ZIP_RELEASE_PROBE fails=0` |
| #270 | plugin-media `NOT_EXTRACTED`, 2 dead RTPCs removed, video triggers | #263 | `18c14c4` | compile 252/0; `AUDIO_CONTROL_SUMMARY fails=0 checks=167` |
| #273 | authored-slot→GLB-surface map for material binding | #260 | `e443221` | compile 253/0; provenance re-check 2066 checks / 0 fails / 154 reasoned drops |
| #272 | one `reset_run` per deploy + entry-path coherence | #259 | `c69b698` | compile 253/0; `PT_MISSION_ENTRY_SUMMARY fails=0 checks=6` |
| #288 | parser coverage accounting + fail-closed ratchet (two-tier ignore) | #287 (Refs #286) | `2ca4401` | `check_parser_coverage` PASS `reviewed=10 unreviewed=1129`; producer tests |
| #289 | ESC focus stamp on six ESC-closing screens | #281 | `1f18e4e` | `ESC_FOCUS_STAMP_PROBE: PASS checked=8 bad=0`; suite 112 `fails=0 checks=39` |
| #290 | wire-crank `CrankDuration` level + authored 1.0 m arrival | #280 | `d5e93c1` | `WIRE_CRANK_CURVE SUMMARY: fails=0` (levels 1–2 still unreachable: `PORT_DECISION`) |
| #291 | mantle clip resolution probe | #286 | `527478b` | `MANTLE_PROBE checks=8 fails=0`; role table/GLB/manifest all fine |
| #292 | nav door links registered on mission boot, follow door state | #274 | `099f559` | `NAV_DOORS_SUMMARY: fails=0 checks=11`; `NAV_RUNTIME_PROBE checks=97 fails=0` |

Wave 1 itself had merged earlier as `5e1e642`, `ccf9826`, `760c9e5`, `9b1621f`, `ffb8207`; RE Wave 2 as `f7129d3`, `950b7b3`.

## 2. Review-gate discipline

- Every PR carried `Closes`/`Refs` with the correct scope; **#265 was corrected from `Closes #254` to `Refs #254`** because only the zipwire half was fixed.
- **Zero unresolved threads** at merge on every PR. Threads fixed on merit include:
  - #244 emissive inheritance (parent colour without texture);
  - #243 nine gate-tooling findings;
  - #245 seven parser/UMG findings;
  - #265 three player-state findings — one of which proved the first detach fix could never run on a real release;
  - #271 `_companion_diffuse` missing the new `_rma`/`_mro` suffixes.
- Two PRs were **rejected outright** before rework: a `ceiling` collision exemption (blanket, unfalsifiable) and a whole-file `gdformat` reformat (3,093 lines for a ~300-line change).

## 3. Audit waves (findings → issues)

| Wave | Squads | Result |
|---|---|---|
| A2 (extraction/parsing) | 10 | extraction clean (0 type mismatches / 184k objects); binding defective → #258, #260, #261, #262, #263, #264 |
| R3 (gameplay RE) | 6 | 43 findings, 34 verified, 0 refuted → #276–#281 |
| R4 (UE 5.5 reference parity) | 6 | reference is the official UE 5.5 build; KF01–KF30, HUD semantics, VO cues, lighting, motion, UI screens → #282–#285 |

### R3 headline (gameplay reverse-engineering)
- **205 of 213 authored montages never play**; 317 montage notifies unused (#277).
- **~175 gameplay-bearing `TimelineComponent` records unported** (#278): 135 goo-pipe hazards, 12 vault
  sliding doors, 10 secret bookcases, 57 secret thin-wall stash pairs, 4 gates, 2 ladders, 4 portals, 14 vents.
- **58 authored abilities have no port implementation**; 4 port tools have no authored ability (#276).
- **Niagara**: 84/120 systems never placed; renderers collapsed to additive billboards; 46/49 override keys ignored (#279).
- **`CT_WireCrank.CrankDuration` is always evaluated at t = 0** (#280).

### R4 headline (UE 5.5 reference parity)
The newest playtest predates the merges and runs a **different mission** (Into the Lion's Den) than the reference
clip (Cleanout Heist), so **18 of 30 keyframes are UNVERIFIABLE for coverage reasons, not code**. Scored deltas:
audio (menu BGM where UE is silent, loading not muted, mistimed countdown/VO, unmapped scripted VO — #282),
Vistara prompt/feedback (#283), per-scene lighting (foyer +28.4 %, parlor +28.4 %, street +25.4 %, safe room
+87.3 %, cooler and desaturated — #284), and capture coverage (#285). Five findings were withdrawn after
cross-examination (three reclassified UNVERIFIABLE, two recovered as MATCH once the correct port windows were used).

Every REF4 comparison is anchored to a timestamped port frame (`PORT_INDEX.md` 295 frames; `PORT2_INDEX.md`
268 frames of the newest run) — squads are not allowed to pick a frame by eye.


## 4. Corrections made during the campaign (honesty ledger)

- `SM_FacadeLrgA_Mid` was cited by the geometry audit as losing a surface; re-measure showed **3 authored = 3 GLB primitives**. The claim was withdrawn and the count corrected (118 drops / 81 genuine unique-material losses, not 3,365 placements).
- `#286` (mantle) was first classified `NOT_EXTRACTED` because `find extracted/assets -iname '*Mantle*'` found no GLB. That was the **wrong tree**: the 18 mantle clips live under `game/assets/ue/Anims/…` and are present in `anims_manifest.json`, with `animation_library.gd:136-144` mapping every mantle role. The issue now tracks **runtime resolution** (`_fp_use_real_arms` / role lookup), not export.
- The `#236` guard-cap question was **closed as measured**: no authored per-difficulty guard count exists; 4/6/8 stays a labelled `PORT_DECISION`.
- The `A2-NAV` cutover verdict is **NEEDS_MORE_WORK**, not a fix: nav-on keeps agents on the mesh where nav-off walks through walls, but door links are never registered on mission boot (#274).
- **`probe_p1_ward` was red on its own assertion, not on the game.** It demanded the KF29 crimson spot point exactly straight down; the authored alarm swivels (`_swivelAngle = 30` at the variant root, #120) and the trapezoid opens with a `+amp` dwell, so the measured `(0, -0.965926, 0.258819)` is straight down rotated the authored 15° about the register `basis.y`. The assertion predated the swivel; it now pins the authored register forward, the 15° half-angle, the 30° envelope, and the spot direction relative to the live offset, plus an exact-forward check with the swivel disabled (`P1_WARD PASS checks=73`). This was a **stale gate**, not a game defect — the suite had not reached gate 9 since the probe grew from 58 checks.
- The **PR #288 review** rejected the branch's first ignore file, which seeded all 1,129 material names with one boilerplate reason. A gate that cannot distinguish "reviewed and irrelevant" from "never looked at" is a rubber stamp; it is now two-tier (`reviewed` needs a specific reason, `unreviewed_baseline` is counted and fails if it grows).

## 5. Operational incidents (all cleared)

The single-Godot lock was deadlocked three different ways: a probe hung at 0 % CPU; an orphaned `Xvfb` held the fd with no capture; and `nav_runtime_probe.sh` was wrapped in `flock` while the script locks itself. A watchdog now kills any Godot that stalls >240 s at <2 % CPU **or does not hold the lock fd**, matching the binary via `/proc/<pid>/exe` (a `pgrep -f` version killed innocent shells and was replaced).

## 6. Final gates

One serial `build/qa/run_final_gates.sh` run at `fe36e87` (logs committed under
`docs/reports/logs/final/`). **72/72 gates, exit 0**, no expected failure; the ratchet is
re-stamped `measured_on=fe36e87` against this report.

| Gate | Measured |
|---|---|
| compile | 264/0 |
| run_tests | 357 |
| M2 | 12 |
| E2E | 311/311 |
| P1 probes | SAFE 99 / DOORS 49 / BEAMS 9 / WARD 73 / STREET 31 |
| gate manifest | 135 tracked / 96 reachable / 39 retired / 0 orphans |
| audit | AUDIT PASS, coverage 12664/12703 |
| e2e errscan | `new=0` (e2e 31/33, a2 0/2, run_tests 511/638 after the cache repair) |
| P5 UI | 54 checks + `GEM_PAYLOAD layers=21` |
| nav / GC / locks | NAV 97/0, GC 55/0, locks 162 = 152 containers + 10 door nodes |
| audio / VO / cream | audio 167/0, VO 64/0, `CREAM_PROOF: GREEN passes=5` |
| perf / strings / capture | perf contract 78/78, string audit 311/199/112, P5 capture filter 11/11 |

Gate findings fixed at the source, not allowlisted:

- the runner textually declared 72 gates (the checker's `EXPECTED_RUNNER_GATE_COUNT` is 72)
  but still asserted `EXPECTED_GATES=67`; `main` had already grown to 70 with the three W2-A
  marker gates and this branch adds `wave2_probes` + `probe_den_ui` (`5028bc4`);
- `_play_knockout_gloat` called `get_tree()` before checking membership, so the T02
  failure-banking test logged `Parameter "data.tree" is null` twice on a detached
  controller; the guard is `5028bc4`;
- `p0b_live_capture.sh` used `${P0B_PREFIX:-default}`, which masked an explicitly empty
  value and let the SEC-08 self-test proceed (exit 1, not 2); `${P0B_PREFIX-default}`
  refuses it (`91f8683`);
- the audio-control marker still said 135 checks (measured 167) and the VO marker 60
  (measured 64); both counts were raised with the measured logs, as were the
  `test_capture_p5_filter` 5→11 and the stale delta-fidelity headline pins (`2f3ceea`,
  `4ee676c`, `1600a5d`);
- `test_extractor_config` pinned a one-line Program.cs route that now carries a `--help`
  branch; the assertion is behavioural and still requires the route before
  `provider.Mount()` (`5c17a1d`);
- the ratchet's guard/capture evidence regexes predated the `roster=4/4` probe field and
  the 11-check filter, and the committed poststamp was a failed artifact; both are fixed
  and the poststamp is regenerated through the canary wrapper (`fe36e87`).

The 63 missing-texture ERROR lines from v9 (45 e2e + 18 run_tests) were **not** an
extraction gap: the three source PNGs exist, but `game/assets/ue/ue` was a self-referential
symlink that produced duplicate UIDs and an incomplete import cache (`.md5` present, `.ctex`
absent). Removing the loop and running the documented
`tools/godot --headless --path game --import` regenerated all three `.ctex` files; no
allowlist entry, ceiling or floor changed for them. The one reviewed ceiling change is
`fd`'s pinned maximum 500 → 560 (`run_tests` ceiling 578 → 638) for the measured 552 font
noise; every other class kept its old maximum.

