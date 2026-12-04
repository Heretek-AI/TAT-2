# LANE 5 — escape-truck ladder state + prompt (`truck-ladder`)

Branch: `feat/playtest-1203-parity-sweep`. Hunt AND fix, no commit/push/branch-switch.
Constraint compliance: NO Godot runs (all verification is frame inspection +
extracted-data/python + `gdparse`/`gdlint` + `python3 tools/test_*.py`); never
edited `extracted/`, `game/assets/ue/`, `game/data/generated/`,
`game/src/core/level_loader.gd` (shared), gate/tooling JSON, or
`docs/FIDELITY_GAPS.md`. Findings per claim carry frame timestamp + keyframe +
code `file:line` + extracted-data ref.

---

## 1. Hunt result: the ladder truck was static dressing — no prompt, no state machine anywhere

- Port `05:26` PCKF27 (`PCKF27_05m26s_truck_escape.jpg`, FULL): box van + tank
  truck, standing turret in spotlight pool, **diagonal wall-to-fence conduit, no
  prompt anywhere**. The diagonal bar is the statically-batched ladder leaning
  from wall to fence. `truck-ladder` verdict in BREAKDOWN.md: PARTIAL
  (trucks present; extended-ladder state and any ladder prompt NOT-VERIFIED).
- Steam `01:52` KF15 (`KF15_01m52s_truck_ladder.jpg`): vintage truck with the
  extension ladder **RAISED** (steep lean-to against the fence line).
- Steam `01:58` KF16 (`KF16_01m58s_ladder_pull_switch.jpg`): ladder closeup
  (rungs + rails + exhaust pipes beside), prompt verbatim **`F PULL SWITCH`**,
  state raised, never climbed.
- Root cause: the port batches all four `SM_Automobile_Truck_Ladder` placements
  as static MultiMesh and spawns **zero** interactables for the two authored
  `BP_LadderTruckA` toggle actors. `game/src/missions/mission_controller.gd`
  only knew the alarm car (`BP_Automobile_AlarmBase` → `street_car.gd`,
  `[F] INTERACT`); no file referenced `LadderTruckA` at all
  (`ladder_truck.gd` absent, `level_loader.gd` has no ladder/truck handling —
  left untouched per lane rules). `devices_runtime.json` has 0 truck/ladder
  refs: the truck is NOT a device-layer entity, it is a standalone
  `TATInteractableToggle` BP actor, so no device/switch-graph linkage was
  missing — the toggle's own on/off→timeline linkage (internal to the BP) was
  what the port dropped.

## 2. Authored contract (all values read live from the dumps)

- BP: `extracted/json/Art/Environment/Vehicles/Land/Interactable/BP_LadderTruckA.json`
  - SuperStruct `Class'TATInteractableToggle'` → a toggle; `StartInteract` +
    `OnStateChanged` + `SyncTimelines` present.
  - CDO `TurnOnPrompt` AND `TurnOffPrompt` = `{Key: PromptPullSwitch,
    SourceString: "Pull Switch"}` → the prompt is verbatim `PULL SWITCH` and
    stays available in **both** states (matches KF16 showing the prompt on the
    already-raised ladder).
  - `ST_Interactables` `PromptPullSwitch = "Pull Switch"` (same file family,
    `extracted/json/StringTables/ST_Interactables.json`).
  - CDO `LadderExtension = 500.0` cm; instances override: `BP_LadderTruckA_C_1`
    `580.0`, `BP_LadderTruckA_C_3` `400.0`
    (`extracted/json/Maps/Guildhall/Guildhall_PeripheryA.json`).
  - `LadderExtensionTimeline` 5.0 s: `CurveFloat_0` (Extension) keys
    `0@0.0 → 1@5.0`, RCIM_Cubic, zero tangents → **exact smoothstep**;
    `CurveFloat_1` (WheelRot, degrees) linear keys `0@0.0, 360@1.666, 0@1.667,
    360@3.32, 0@3.33, 363.93292@5.0`.
  - Audio: `Play_TruckLadder_ExtendLoop` (media incl.
    `Obj_MetalLadderCranking_OpeningClosing_Loop_Seq_01.wav`),
    `Play_TruckLadder_StopStart_OneOff`
    (`Prop_Metal_Gate_Movement_StartStop_Hit_Seq_01.wav` + ladder one-offs),
    `Stop_TruckLadder_ExtendLoop` (stop marker, **no media**). Both Play events
    resolve to decoded clips in `game/data/generated/audio_events.json`.
- Placement: 2 actors in PeripheryA — `BP_LadderTruckA_C_1` root
  `(68.5646, 18.583, -22.2639)` (the PCKF27 truck-yard truck) and
  `BP_LadderTruckA_C_3` root `(-1.0, 18.7, 69.2077)` (the KF15 alley truck).
  Generated `Guildhall_PeripheryA.tatlevel.json` `actors[]` keeps both
  (pos/basis/scale) and `meshes[]` keeps the four `SM_Automobile_Truck_Ladder`
  placements (2 per truck: Bottom static + Top riding the timeline).
- Initial state: neither map instance overrides any toggle/is-on field, so both
  use the CDO default = stowed/lowered. PCKF27 (no prompt, ladder flat as a
  conduit) is consistent with stowed-everywhere; KF15 raised = post-interact.

## 3. Fix shipped (in-lane, additive, no shared-file surgery)

**New `game/src/interact/ladder_truck.gd`** (Area3D, `interactables` +
`ladder_truck` groups; mirrors `street_car.gd` patterns):

- `get_interact_prompt() (:109-110)` → `InputGlyphs.prompt("interact",
  PROMPT_VERB)` with `PROMPT_VERB = "PULL SWITCH"` `(:43)` = `[F] PULL SWITCH`
  on desktop — the KF16 verbatim.
- Starts STOWED `extended=false (:68)`; `interact() (:182)` toggles both ways
  (authored toggle), drives the 5 s timeline `(:44, :201)`, fires the two
  resolved Wwise events via `AudioManager.fire_event (:193-194)`, records QA
  meta (`extended`, `toggle_count`, `timeline_alpha`, `stop_start_played`,
  `extend_loop_played`).
- Extension sampling is exact: cubic-zero-tangent keys = smoothstep
  `(:216-217)`, not a linearisation. `wheel_degrees_at() (:166)` samples the 6
  authored WheelRot keys piecewise-linear for QA meta (`WHEEL_KEYS (:50-57)`).
- Visual: `adopt_top_mmi/node (:120, :139)` + `_apply_alpha() (:224)` move the
  adopted Top instance along the authored Bottom→Top placement axis by
  `extension_m * alpha` (per-instance 5.8 m / 4.0 m, CDO default 5.0 m
  `(:64)`). No climb volume (KF16 never climbed — inventing one would violate
  the preserve-authored-contracts rule).

**`game/src/missions/mission_controller.gd`** (additive only, 83+/0-):
`LadderTruckScript` preload `(:22)`; `_add_guildhall_ladder_trucks() (:604)`
called in the guildhall post-load block `(:1073)` next to `_add_guildhall_street_car`;
`_adopt_ladder_truck_top() (:631)` adopts the two nearest ladder instances per
truck (anchor root+4.5 m, radius 4.0 m; higher = Top). Per-truck log line
`TAT-2 ladder truck: … adopted_tops=… prompt=PULL SWITCH`.

**`tools/test_ladder_truck.py`** — 50 checks pinning every authored value above
(CDO prompts, ST row, both curves, per-instance extensions, tatlevel actors +
4 mesh records + 2-in-radius per anchor, resolved audio clips, GDScript
verbatim constants, mission wiring, `level_loader.gd` untouched).

Verification (no Godot per lane constraints): `gdparse` exit 0 on both GDScript
files; `gdlint` clean on `ladder_truck.gd` (0 problems); mission-controller
delta adds 0 new `gdlint` hits (file has pre-existing violations elsewhere);
`python3 tools/test_ladder_truck.py` PASS 50/50; full `make test-producers`
loop (all 31 `tools/test_*.py`) PASS. **Not live-verified**: needs a Godot run
(§5).

Regen needed? **No.** No producer or generated file touched; spawn roots are
constants with extracted provenance (same pattern as the street-car `CAR_ROOT`),
instance adoption resolves live MMI nodes at load.

## 4. Claim-by-claim evidence

| # | Claim | Frame | Keyframe | Code | Extracted-data ref |
|---|---|---|---|---|---|
| 1 | Port showed trucks, no prompt anywhere, ladder state NOT-VERIFIED | 05:26 | PCKF27 `PCKF27_05m26s_truck_escape.jpg` | (pre-fix) no `LadderTruck` refs in `game/src` | tag `truck-ladder` PARTIAL, BREAKDOWN.md §EVENT_TAG |
| 2 | Official: ladder starts lowered/stowed | — (default) | — | `ladder_truck.gd:68` `extended=false` | CDO has no per-instance toggle override; both map records carry only `LadderExtension`/`LadderRotation` (`Guildhall_PeripheryA.json`, `BP_LadderTruckA_C_1/_C_3`) |
| 3 | Official verbatim prompt `F PULL SWITCH`, available raised too | 01:58 | KF16 `KF16_01m58s_ladder_pull_switch.jpg` | `ladder_truck.gd:43,109-110` | CDO `TurnOnPrompt`+`TurnOffPrompt` = `PromptPullSwitch`/`"Pull Switch"`; `ST_Interactables.json` `PromptPullSwitch` |
| 4 | Official raised state exists | 01:52 | KF15 `KF15_01m52s_truck_ladder.jpg` | `ladder_truck.gd:182-198` toggle + `mission_controller.gd:604` spawn | `LadderExtension` 580.0/400.0 cm per instance, CDO 500.0 |
| 5 | 5 s extension timeline, smoothstep | — | — | `ladder_truck.gd:44,201-217` | `CurveFloat_0` `0@0.0→1@5.0` RCIM_Cubic zero-tangent |
| 6 | Crank-wheel track sampled | — | — | `ladder_truck.gd:50-57,166` | `CurveFloat_1` 6 linear keys exact |
| 7 | Crank + clunk audio wired | — | — | `ladder_truck.gd:60-62,193-194` | `audio_events.json`: both Play events ≥1 resolved clip; Stop marker media-less by authoring |
| 8 | Two trucks spawned at authored roots | — | KF15 alley ≈ `(-1.7,22.9,69.2)` probe anchor; PCKF27 yard | `mission_controller.gd:607-609,1073` | tatlevel `actors[]` pos match <0.01; `meshes[]` 4× `SM_Automobile_Truck_Ladder`, 2 within 4 m of each anchor |
| 9 | No shared/producer/data edits | — | — | `level_loader.gd` 0 ladder refs (test asserts) | `git diff --stat`: only `ladder_truck.gd` (new), `mission_controller.gd` (+83/−0), `test_ladder_truck.py` (new), this file |

## 5. Open questions (need a Godot-run lane)

1. In-game prompt check: stand at each truck root, confirm `[F] PULL SWITCH`
   shows, `TAT-2 ladder truck: … adopted_tops=1` in the log for both, and the
   Top visibly rides (if `adopted_tops=0`, instances are chunked MMIs without
   the `ue_mesh` meta path assumed — inspect live).
2. Top vs Bottom assignment is by height (higher = moving). If the raised
   ladder dives instead of rising, swap to label-by-generated-record-order and
   re-verify live. The Bottom→Top axis itself is authored placements, not a
   guess; only the which-moves label is heuristic.
3. Crank-wheel spin is sampled to meta only; batched `SM_Automobile_Wheels_TruckA`
   instances are not re-based (spin axis not recoverable from the static dump).
   Wire it if the wheel pivot is recovered from a fuller export.
4. Loop audio is single-fired (`fire_event` has no loop/stop wiring in scope;
   the authored Stop marker carries no media). If the port gains loop-stop
   support, hold `Play_TruckLadder_ExtendLoop` for the 5 s window and stop it
   on finish.
5. Climb: KF16 proves the ladder is never climbed in the reference. Do NOT add
   a climb volume without new authored evidence (would be EXPANSION, not port).
6. Producer follow-up (not lane-blocking): `parse_tables.py` could emit
   `LadderExtension`/actor-class into tatlevel `actors[]` so the runtime reads
   per-instance distances instead of constants; until then the constants above
   are pinned by `test_ladder_truck.py` against the extracted JSON.
