# Phase 3 played-route attempt — first-class Cleanout, continuous driver

**Status (Phase 3C update, 2026-11-28):** **blocked_partial**, `route_claim=none`.
The continuous driver now captures **13 of 27 beats** (6 `driven` + 7
`driven_partial`) with **1 blocker** (S12), 0 `unreachable` and 13
`not_attempted`. **Row tokens emitted: 0.** Measured on the `route-instruments`
branch (base **2417b35**, s06-reach round 2 + cleanup-security + `1f3a50d`);
evidence `docs/reports/logs/p0b-route-driver/phase3c_route/`. Headless only (no
Xvfb, no Vulkan, no screenshot); one Godot at a time under the shared flock.

**What changed since the blocked baseline below.** The S06/S13 instrument
defects are fixed (capsule-centre reach + chair-aware approach; `moved_m`
separated from the `best_probe_m` budget; authored catwalk/stair waypoints to the
street; a real `[F]` door toggle). The NPC rows are per-beat anchored. **Only
S12 remains a content/spawn-selection blocker** (owned by `s12-spawn`), and it is
not faked here. The Phase 3 baseline sections are kept below with the measured
numbers of that run, marked *(baseline)*.

**Why this is not a played route.** `route_claim="played"` requires all 27 beats
fully driven; this run stops at 13 captured. The driver never teleports, never
`instantiate()`s a mission scene, and never calls a state hook to fake a
transition — the two scene changes are the game's own `change_scene_to_file`
(main-menu PLAY) and `reload_current_scene` (prep READY). A staged capture and a
short driver segment are not relabelled.

---

## 1. Acceptance evidence

### 1.1 First-class Cleanout (criterion 1) — PASS

Booted from the real startscreen: `main_menu.tscn` → PLAY (real `ui_accept`) →
Den (contract 1) → map table `[F]` → `[C]` (the table's own Cleanout key) →
prep `[F] READY` (6 s countdown) → the game's deploy closure reloads
`mission.tscn` on contract 2 with the Cleanout staged.

| Field | Measured |
|---|---|
| `GameState.active_mission_id` | `Mission.Guildhall.LootTheRoom` |
| `free_play` / `cleanout_run` | `false` / `true` |
| `GameState.run_time_limit` | `3300.0` s |
| mission row | `_active_mission_row.id = Mission.Guildhall.LootTheRoom`, title **Cleanout Heist** |
| run-clock source | `main_source=mission_row` (`GameData.get_mission_duration` = 3300 s = the run limit) |
| engine line | `TAT-2 run clock: map=guildhall mission=Mission.Guildhall.LootTheRoom main_s=3300.0 main_source=mission_row endgame_s=1200.0 endgame_source=project_settings` |
| prep screen | `Cleanout Heist`; `Time Limit: 55 minutes`; `Contract Inactive` |
| HUD clock | `54:50` = the live MM:SS countdown of 3290.6 s remaining (55:00 at the first main frame; the deploy spent ~9 s loading) |
| spawn | authored `TATSafeRoomPlayerStart_0` at XZ `(127.2747, -5.3296)` *(baseline pose; superseded — the mission now follows the authored `BP_TATSafeRoom` link to the Area7 P-level start `(-15.109, 26.12, 82.775)`; see [`s12-spawn-ab.md`](s12-spawn-ab.md) and `HANDOFF_NEXT_AGENT.md` §2)* |

The wrapper fails closed on the engine line (`ROUTE_DRIVER_CLOCK PASS
main_source=mission_row main_s=3300`).

### 1.2 Beat status (27 rows, one process)

| Beat | Status | Evidence |
|---|---|---|
| S01 | `driven` | real `main_menu.tscn` startscreen built with 5 authored buttons + focus ring; marked at boot (the official beat is an idle startscreen — no input exists to give) |
| S02 | `driven` | the Den deploy's own loading overlay (`_bar` sampled at 50 %) |
| S03 | `driven_partial` | authored Den spawn `(5.6692, 40.1689, 270.6863)`; the official attic pan is not driven |
| S04 | `driven_partial` | walked 9.94 m to `DenWardrobeArea`, `[F]` opened the real `wardrobe_ui.gd`; KF03 cap / KF04 slot-3 states not cycled |
| S05 | `driven` | walked to the authored telescope `(-4.9202, 270.7337)`, `[F] PONDER` (ponder cam current), held forward drift `0.0093 m`, `[F] EXIT` restored the player camera |
| S06 | `driven_partial` | chair-aware flank + desk-front pose, capsule-centre reach; the journal opened with a real `[F]` and was verified live (`ui_visible=true`, `ui_node=res://src/ui/ledger_ui.gd`), then the Black Market tab with `[E]`; contract-card states not adjudicated |
| S07 | `driven_partial` | `[F]` at the decoration pedestal (`faberge_egg`→`owl_statue`) **and** the gramophone (`is_gramophone_playing false→true`); boot-trail decals and the trunk cycle not driven |
| S08 | `driven_partial` | `[F]` opened the map table, table's `[C]` selected the first-class Cleanout; 3D table-token framing not adjudicated |
| S09 | `driven` | prep `[F] READY` started the authored 6 s countdown and deployed |
| S10 | `driven` | Guildhall deploy loading overlay (progress 33 %) |
| S11 | `driven` | briefing letter opened over the safe room; closed with the real polled pause/ESC action; body carries the 55-minute copy |
| S12 | **blocked** | lantern out of reach — see §2.1 (s12-spawn owns the fix) |
| S13 | `driven_partial` | authored catwalk/stair chain to the street: **45.58 m** net, route door **opened** by real `[F]` (`open_after_deg` 10.7–13.2° settle-dependent), street y **18.50**; car interaction not completed (18.9 m to the saloon candidate, 84.7 m to the KF16 truck candidate) — see §2.2 |
| S14–S18, S21, S24–S26 | `not_attempted` | state dependencies (zipwire/courtyard/terrace/beams/stairs); reasons in the manifest |
| S19, S20 | `not_attempted` | **no spawned guard at the portico/terrace in the Novice 4-set** (per-beat anchors in `probe_route_npcs.gd`); 4/6/8 `PORT_DECISION` selection, no NPC moved |
| S22, S23 | `not_attempted` | subject present: the live Lounge constable spawns on the authored `C_20` marker (1.6 m); no crouch/pickpocket or takedown plan yet |
| S27 | `driven_partial` | real pause action paused the tree; **wrong context** — the safe room after S12, not the official upper-foyer S26 |

Counts: `beats=27 driven=6 driven_partial=7 blocked=1 unreachable=0
not_attempted=13 failed=0 captured=13 mark_calls=13 checks=18 fails=0`.
`teleport_jumps=0` with a measured per-process-frame `max_frame_step_m`
(the authored spawns reset the sample), `continuity.single_session=true`,
`scene_changes=2`.

### 1.3 Continuity

- One process, one driver, **one mission boot chain**: `PLAY` →
  `change_scene_to_file(main_menu → mission.tscn)` (contract 1, Den), then prep
  READY → `reload_current_scene()` (contract 2, Guildhall Cleanout). Both are the
  game's own closures (menu `_launch`, `contract_table_ui`'s `deploy_requested`
  handler); the driver never instantiates a mission scene.
- No teleport: the only placement is each scene's authored spawn; every leg is
  `Input.action_press("move_forward")` + the documented
  `player.add_look_pixel_delta` look hook; keys go through
  `Input.parse_input_event` (Input singleton state + viewport `_input` /
  `_unhandled_input` / GUI focus), and the polled pause key is
  `Input.action_press/release`.
- Deterministic: seed `1025051536`, `rng_state` recorded; repeated runs produced
  the same counts and positions to 0.0001 m.
- **Recorded incident (not a defect of this lane):** the wardrobe/ledger UIs
  close on ESC **without** stamping `FocusNav.mark_escape_consumed()`, so the
  HUD's polled pause also fires and pauses the tree on the same event (the
  documented AGENTS.md trap). The driver records `escape_woke_pause=true` and
  taps pause again to resume by input. Two occurrences: S04 and S06.

---

## 2. Measured blockers

### 2.1 S12 — safe-room spawn falls to a lower collision level; the lantern is 3.6 m away

The authored `TATSafeRoomPlayerStart_0` is at y **26.4694**, but the body has no
floor at the dressing level and settles on a lower collider:

```
TAT-2 player spawn: source=authored pos=(127.2747, 26.4694, -5.3296)
SAFE_FLOOR_DIAG player=(127.2747, 23.1588, -5.3296)
SAFE_FLOOR_DIAG floor_under_player=(127.2747, 23.1585, -5.3296) collider=LevelCollision_3_-1_0
SAFE_FLOOR_DIAG lantern=(126.89, 26.6, -2.285) interact_point=(126.89, 26.89, -2.285)
SAFE_FLOOR_DIAG player_to_lantern_3d=3.6375 to_point=3.91
SAFE_FLOOR_DIAG floor_under_lantern=(126.89, 25.0, -2.285)
SAFE_FLOOR_DIAG dressing_anchor=(126.29, 25.0, -2.28)
```

- The safe-room dressing (`safe_room_dressing.gd`) is built at `WALL_ANCHOR.y =
  25.0`, the authored floor of the room; the lantern is **1.6 m above it**
  (y 26.6), correct for the blueprint.
- The player instead stands at y **23.1588** — **1.84 m below** the dressing
  floor, **3.64 m** (3D) from the lantern and **3.91 m** from its interact
  point (committed manifest). The authored reach is **1.75 m**, so no walking
  approach can toggle it. The straight-line approach stops after 1.72 m of
  travel at the ledge; the driver aborts the wall-climb
  (`vertical_climb_abort`) rather than let the body mantle out of the room.
- A floor-height grid (10×10 rays) shows the room floor at 23.11–23.16, 1.1–1.5 m
  ledges at 24.1–24.6, and the dressing floor at 25.0 for `z ≥ 0` — i.e. the
  spawn hole is in the room floor, not a path up to the dressing ledge.
- This also explains why the staged route2-clean S12 frame could show the lantern
  lit: the staged runner called `SafeRoomLanternStation.set_lit(true)` with the
  camera at the authored eye, not a walking body.

**This is a content/collision defect, not a driver gap.** The fix is a floor
collision at the authored spawn (or a corrected spawn/landscape mask); the
driver must not teleport the body upward.

### 2.2 S13 — the probe budget is not an area; the authored chain reaches the street

*(Baseline)* Eight compass probes (150 physics frames each, climb-abort on) and a
60 m follow leg:

```
moved_m (net after returning to the start) = 0.42
best single probe = 5.81 m (deg 270)
max probe displacement = 5.81 m
distance_to_kf16_car_m  = 128.669
distance_to_kf15_alley_m = 153.373
```

That 5.81 m was the best of eight 6 m probes — a probe **budget**, not a room or
an area — and the follow leg was then cancelled by a blanket `|dy| > 0.9 m`
climb rule on the route's own 0.9147 m catwalk drop.

*(Phase 3C)* `moved_m` (net) and `best_probe_m` (probe budget) are now separate
fields, the climb abort is a positive-climb rule (`0.9 m`) plus a labelled drop
tolerance (`1.30 m`, below the 1.84 m S12 floor mismatch), and the driver walks
the authored catwalk + industrial stair (one waypoint per 0.87 m riser, measured
by a floor grid) to the street, then a route door by real `[F]`. The
eight-direction probe budget runs **after** the chain from the final pose, so it
is a diagnostic and cannot strand the follow on clutter:

```
chain = safe_room_area6_catwalk_street   (the P-level safe_room_plevel_alley_car
                                          chain is defined for the s12-spawn start)
moved_m = 45.58 m net          best_probe_m = 5.79 m (probe budget, final pose)
chain_complete = true          door_ok = true          street y = 18.50
door SwingingDoor_149 [F] opened (manifest open_after_deg; 10.7-13.2 settle-dependent)
distance_to_kf16_car_m  = 84.7 (truck candidate)
distance_to_kf15_alley_m = 108.7
distance_to_saloon_car_m = 18.9 (second candidate; KF16 identity still open)
status = driven_partial
```

The car `[F] INTERACT` was not completed: the only authored `street_car` node is
the (19, 66.3) truck candidate, 84.7 m from where the 900-frame street walk
stopped. That is the measured gap, not a staged substitute.

### 2.3 S06 — ledger on the desk; capsule-centre reach + a chair-aware approach

*(Baseline)* `DenLedgerArea` sits at `(-2.0558, 41.0028, 267.3667)`; the player's
feet are at `40.1179`, so a **3D** feet→origin test read 1.9348 m against 1.75 m
and the straight line also passed through the authored `SM_OfficeChair`
(footprint x -3.248..-1.989, z 267.580..268.803; near edge at ~59 % of the leg).

*(Phase 3C)* `get_nearest_interactable()` now measures from the capsule centre
(`s06-reach`), the predicate is shared with the pickpocket/takedown gates
(`s06-reach` round 2), and the driver's gate is the game's own
`get_nearest_interactable()` answer, not a duplicated distance. The waypoint
chain goes west of the chair (`-3.60, 268.35`) then to the measured legal
walk-up pose (`-3.0533, 268.7686`), and a real `[F]` opens the journal; the
driver checks the live UI (`ui_visible=true`,
`ui_node=res://src/ui/ledger_ui.gd`), not a hard-coded `true`. The S06 beat is
`driven_partial` (the contract-card states are not adjudicated).

### 2.4 NPC beats — per-beat anchors, no NPC moved

*(Baseline)* the probe measured only the **spawn** distance: 4 guards + 3
civilians, nearest 85.4 m.

*(Phase 3C)* `probe_route_npcs.gd` keeps that spawn distance as a diagnostic and
adds the authored beat anchors:
`S22/S23` → Lounge constable `C_20` (probe-settled **1.6 m**, covered; the
driver manifest also records the live driver-time nearest);
`S19` → portico `C_80` (probe **54.0 m**, gap);
`S20` → terrace `C_90` (probe **49.4 m**, gap). The Novice 4-set is unchanged
(4 guards, 4/4 buckets) and no NPC was moved. S22/S23 are reachable; S19/S20 are
the documented 4/6/8 `PORT_DECISION` + 10–120 m annulus selection gap.

---

## 3. 120-row coverage (no tokens)

`python3 build/qa/p0b_route_stats.py --manifest
docs/reports/logs/p0b-route-driver/phase3c_route/manifest.json`:

```
P0B_ROUTE_STATS rows=120 beats=27 rows_with_beats=120 tokens_emitted=0 route_claim=none
P0B_ROUTE_STATS npc_measurement guards=4 civilians=3 spawn_distance_m=85.4 reachable=S22,S23 selection_gap=S19,S20 derived_from=manifest
P0B_ROUTE_STATS coverage driven=26 partial=38 blocked=4 unreachable=0 not_attempted=52 absent=0 rows_covered=64
P0B_ROUTE_STATS coverage_by_pillar visual=24/37 audio=15/31 hud_ui=16/27 gameplay=9/25
P0B_ROUTE_STATS token_policy route_claim is not 'played' ... no row token may be emitted
```

- **64/120** rows have at least one bound beat captured (26 fully, 38 partially);
  **49** excluding audio. 4 rows inherit the S12 blocker, 52 are not attempted,
  and 0 inherit an NPC "unreachable".
- **0 tokens emitted.** The scorer's gate requires `route_claim=played`, and even
  then refuses to invent tokens without per-row machine scores. No `PASS` /
  `DELTA` / `MISSING` / `HARD_LIMIT` / `N/A-route` token changed.
- **NPC partition is data-driven:** the scorer reads the driver manifest's
  S19/S20/S22/S23 `anchor` evidence (`derived_from=manifest`), with the probe
  numbers as the documented no-manifest fallback (self-test 25/25).
- **Audio:** headless uses the Dummy driver, so `audio.enabled=false`; every AU
  row's coverage is frame-coverage only (`capture_note` per row) and is never an
  audio measurement.
- Coverage is *beat presence*, not a row verdict: e.g. `V7-02` is "covered" by
  S05's presence, but its cut timing is not measurable from a still run.

---

## 4. What changed (files)

| File | Change |
|---|---|
| `build/qa/route_driver.gd` | `cleanout_route` segment: menu PLAY → Den (S02/S03) → wardrobe (S04) → telescope (S05) → ledger (S06) → props (S07) → map table + `[C]` Cleanout (S08) → prep READY (S09) → Guildhall loading (S10) → letter (S11) → lantern attempt (S12) → street chain (S13) → pause (S27). Phase 3C adds: the `get_nearest_interactable()` reach gate, S06 chair-aware waypoints + live-UI verification, `moved_m` vs `best_probe_m` (the probe budget runs after the chain), the positive-climb + labelled-drop abort, the authored catwalk/stair chain and the real-`[F]` door toggle, per-beat NPC anchor evidence with the probe distances, the `street_car` honk-count state delta, and a measured `teleport_jumps`/`max_frame_step_m` motion monitor. |
| `build/qa/route_driver.sh` | `--segment=`, `--out=` (repo-contained realpath + path-character allowlist; lets a self-test control avoid tracked evidence), `--tag`/`--seed` validation; invokes `flock` **by argv** (no `-c`) so no input is re-parsed by a shell, with the lock held for the whole child and the exit code preserved; tees `driver.log`; fails closed (`exit 3`) when the Cleanout log lacks `TAT-2 run clock: map=guildhall ... main_source=mission_row`. |
| `build/qa/run_final_gates.sh` | the `p0b_route_self_test` positive control writes through `--out` to an ignored `build/qa/route_selftest.*` root and asserts the tracked `den_telescope/driver.log` sha256 is unchanged before/after (round-2 evidence-destruction fix); four injected `--out` forms (`"`, `$()`, backtick, newline) must exit 2 before flock/Godot and create no `PWNED` marker (round-3 shell-injection fix); 59 gates kept. |
| `build/qa/p0b_route_stats.py` | schema `tat2.route_row_map/2`: per-row `capture_status` from the driver's 27 beats, `row_coverage` tally, `rows_covered`, non-audio count, `audio_capture`; the NPC partition is derived from the manifest anchor evidence (fallback documented), split into `reachable` (S22/S23 via `C_20`) and `selection_gap` (S19/S20); 25 self-test checks. Tokens still gated on a played run + machine scores. |
| `game/tests/probe_route_npcs.gd` | per-beat anchors (Lounge `C_20`, portico `C_80`, terrace `C_90`); spawn distance kept as a diagnostic; S22/S23 removed from the unreachable class; 8 checks. |
| `docs/reports/logs/p0b-route-driver/phase3c_route/{manifest.json,driver.log}` | this run's evidence (tracked). |

The only `game/` source change is `game/tests/probe_route_npcs.gd`; the reach
fix itself (`thief_character.gd`) comes from the merged `s06-reach` lane.

---

## 5. Reproduce

```bash
# one Godot at a time; the wrapper owns /tmp/opencode/tat2-godot.lock
build/qa/route_driver.sh --segment=cleanout_route --tag=phase3c_route
# -> ROUTE_DRIVER_DONE status=blocked_partial ... driven=6 partial=7 blocked=1
#    unreachable=0 not_attempted=13 captured=13 fails=0 route_claim=none
# -> ROUTE_DRIVER_CLOCK PASS main_source=mission_row main_s=3300

build/qa/route_driver.sh --segment=den_telescope --tag=den_telescope   # regression
tools/godot --headless --path game --script res://tests/probe_route_npcs.gd  # 8/8

python3 build/qa/p0b_route_stats.py --self-test                        # 25/25
python3 build/qa/p0b_route_stats.py \
  --manifest docs/reports/logs/p0b-route-driver/phase3c_route/manifest.json
```

---

## 6. What the next lane owes

1. **S12 only**: land the `s12-spawn` safe-room selection fix (Area6 → the
   `BP_TATSafeRoom`-linked P-level start) or record an accepted port decision.
   The driver's `safe_room_plevel_alley_car` chain is already defined for that
   start (KF15 13.3 m / KF16 37.9 m). No floor may be invented at 25.0.
2. Drive S14–S26: the zipwire/crank chain, the roofline/courtyard, the foyer
   beams and the blue doors. S22/S23 now have their subject (Lounge `C_20`) and
   need a crouch/pickpocket and takedown plan; S19/S20 need the owner's decision
   on the 4/6/8 count or a guard selected at the portico/terrace.
3. The KF16 car identity is open (truck at 19,66.3 vs saloon at 81,-6.2); the
   driver records both distances and the saloon is 18.9 m from the street end.
4. Only when a run is 27/27 `driven` may `route_claim=played` be set; then supply
   explicit per-row machine scores to the scorer so it can emit tokens.
5. The wardrobe/ledger ESC-does-not-stamp trap (S04/S06) is still open in
   `game/`; the driver works around it by input.
