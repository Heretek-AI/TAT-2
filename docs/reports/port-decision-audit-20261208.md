# PORT_DECISION debt review (2026-12-08)

Full catalogue of `PORT_DECISION` (66), `PORT_COPY` (94), `PORT_APPROX` (11),
`PARITY_APPROX` (2) and `EXPANSION` (22) sites in `game/src/**/*.gd` and `tools/*.py`,
plus `APPROX_PLACEMENT` / `APPROX_SHADER` variants.

Audit branch: `feat/sprint-wave-3`. Read-only: no file was modified, no Godot or Make
target was run. Claims marked *verified live* were re-read by the orchestrator; the rest
are the audit agent's reading and are marked as such.

## Headline verdict

**The labelling discipline is good.** The large majority of decisions cite extracted JSON,
a KF frame, an S1–S26 breakdown entry, or a GOALS clause. The audit found **no case** where
a bare assertion was dressed up as authored truth.

The debt is therefore not "invented values". It has four shapes:

1. **Duplication** — one decision implemented twice, with two owners and two numbers.
2. **Doc drift** — a comment says a thing was removed or unified, and the code still shows
   the old thing.
3. **Ungoverned `EXPANSION`** — port content in a slot the governance layer does not watch.
4. **`PORT COPY` accumulation** — 94 user-visible literals with no table row, invisible to
   localization and to string counting.

## P1 — needs an owner decision

### 1. The authored endgame ladder always outranks the mission's QG EndgameDuration

*Verified live.*

`GameState.reset_run()` publishes the difficulty index unconditionally
(`game/src/core/game_state.gd:355`), so `GameData.get_mission_endgame_seconds()`
(`game_data.gd:824-826`) always takes the ladder branch on any normal deploy.

| Source | Value | Reachable? |
|---|---|---|
| KF13 briefing override (LootTheRoom) | 1200 s | yes (checked first) |
| Authored ladder Novice/Normal/Hard | 1200 / 600 / 300 s | **yes, always** |
| QG `EndgameDuration` (LootTheRoom/OldManor, VaultHeist) | 480 / 300 s | **no** |
| `PORT_DECISION` fallback | 480 s | **no** |

Consequence: Novice VaultHeist runs a 1200 s door window where the extracted quest graph
authors 300 s — a 4x divergence at the default difficulty. `mission_controller.gd:1210`
still documents the QG node as the second precedence level.

This is not a coding error: it is the W9-P1 decision, and GOALS G6 records the native
precedence as UNPROVEN. It is filed as **#444** to force the review, with three options
(keep the ladder and fix the docs; honour QG where it exists; resolve from Steam frames).

## P2 — cleanup that should not wait for a feature wave

| Item | Evidence | Filed |
|---|---|---|
| 94 `PORT COPY` strings bypass localization | no title rows for the sampled keys in `ST_Lockpicking` / `ST_MapTool` / `ST_ThievesDen`, so the claim holds; but they can never be translated | #445 |
| HL-3 dwell 0.35 s implemented twice (`mission_controller.gd:74`, `vine_lock.gd:65`; `:5264` ticks its own copy) | *verified live* | #446 |
| Two "authored" alarm crimsons, different numbers (`security_turret.gd:56,66` = 0.95/0.14/0.14 vs `vfx_manager.gd:1280` + `alarm_eye.gd:369` = 1.0/0.07/0.05) while the turret comment claims they share one constant | *verified live* | #446 |
| `jaspering_hall` described as "removed" yet still present in 4 places (`mission_controller.gd:1945` comment, `:2008`, `:2953`, `mission_prep_ui.gd:34,1531`) — all dead because `is_selectable_den_map()` excludes it | *verified live* | #446 |
| 480 s fallback duplicated as two literals with a prose-only "must not drift" invariant (`game_state.gd:638`, `mission_controller.gd:170`) | *verified live* | #446 |
| Gem `PORT_APPROX` comments read as if authored stealth-ball data were missing, but `ui/stealthball_array.json` (21 directional slices) is bound | *verified live* | #446 |
| Two Niagara size authorities (`niagara_library.gd:25-31` guessed bands vs `level_loader.gd:8181-8184` authored `SpriteSize`), with no test that `SpriteSize` never falls through | agent reading | #446 |
| `EXPANSION` signature-ability binding on the authored thiefsign slot is not referenced by `ParityGovernance` (`input_actions.gd:272,301`) | agent reading | #447 |

## P3 — recorded, no action this wave

- `animation_library.gd:691-700` asserts four montage families are covered by a wrapped
  sequence but cites no montage/sequence pair. Either cite the pair or move to
  `FIDELITY_GAPS.md` as unverified.
- `foyer_dressing.gd:21,49,224` approximates a floor plate because `SM_FloorPlate` has no
  placement in the Guildhall extracts — honest, but add a producer assertion so a future
  extract that *does* place it forces the branch out.
- `game_data.gd:970` special-cases a typo'd authored key (`Contract3.TItle`) in runtime
  code; the workaround should be noted in the producer so it can be retired.
- `niagara_params.gd:73` infers `SpriteSize` units (cm) from one observed system; verify
  against a second before treating it as a rule.

## Claims examined and rejected

- **"FTUE map token shows the wrong title."** Checked live: `_den_selected_map_id == "ftue"`
  falls through to `ST_MapTool` `Guildhall.MapName` → "Constables' Guildhall". The FTUE
  tutorial *is* the Constables' Guildhall, so the displayed title is correct. Not a defect.
- **"Guard cap 4/6/8 is an invented gameplay parameter with no tracking."** It is tracked
  (#434) and honestly labelled `PARITY_APPROX`; this audit adds no new issue, only the
  recommendation that its capture dependency be visible in `FIDELITY_GAPS.md`.

## Recommended sequencing

1. #446 first — it is pure cleanup with no behaviour change and removes the duplicate
   owners that make every later audit harder.
2. #447 next — governance gaps get more expensive the longer `EXPANSION` content ships.
3. #444 after an owner decision; do not change precedence without one.
4. #445 when a localization pass is scheduled, since it is the largest single block and
   needs a table plus a gate rather than a one-off edit.

## Not verified in this review

- KF frames were not opened to adjudicate the alarm crimson, the montage-sequence claims,
  or the HL-3 dwell.
- The 94 `PORT COPY` strings were not individually checked against all 10 locale CSVs; only
  the sampled title keys were proven absent from the authored tables.
- `contracts.json` overlay behaviour on a fresh checkout was not tested.
- No parser bodies beyond the two headers noted were read.
