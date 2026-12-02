# Wave Report — 2026-12-02: Wave 1 remediation, playtest fixes, and three audit waves

**Base:** `950b7b3` (Wave 1/2 merged) → **merged HEAD** `c69b698` (10 further PRs).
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
| R4 (UE 5.5 reference parity) | 6 | reference is the official UE 5.5 build; compares KF01–KF30, HUD semantics, VO cues, lighting, motion, UI screens against the port |

## 4. Corrections made during the campaign (honesty ledger)

- `SM_FacadeLrgA_Mid` was cited by the geometry audit as losing a surface; re-measure showed **3 authored = 3 GLB primitives**. The claim was withdrawn and the count corrected (118 drops / 81 genuine unique-material losses, not 3,365 placements).
- The `#236` guard-cap question was **closed as measured**: no authored per-difficulty guard count exists; 4/6/8 stays a labelled `PORT_DECISION`.
- The `A2-NAV` cutover verdict is **NEEDS_MORE_WORK**, not a fix: nav-on keeps agents on the mesh where nav-off walks through walls, but door links are never registered on mission boot (#274).

## 5. Operational incidents (all cleared)

The single-Godot lock was deadlocked three different ways: a probe hung at 0 % CPU; an orphaned `Xvfb` held the fd with no capture; and `nav_runtime_probe.sh` was wrapped in `flock` while the script locks itself. A watchdog now kills any Godot that stalls >240 s at <2 % CPU **or does not hold the lock fd**, matching the binary via `/proc/<pid>/exe` (a `pgrep -f` version killed innocent shells and was replaced).

## 6. Final gates

Filled from the final `build/qa/run_final_gates.sh` run at `c69b698` — see the committed logs in `docs/reports/logs/final/` and the ratchet `measured_on`.
