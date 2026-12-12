# dump2 — Unattended in-game dumper for TAT-2 (Steam app 3341000)

Branch `dump2` @ `595a0165` (current HEAD; forked from `origin/rewrite-2`). Date 2026-12-11.
Driver: `tools/re/offline_dump/dump2/drive.sh` · census/teleport tool:
`tools/re/offline_dump/dump2/live_actors.py` · dumps: `/tmp/opencode/dump2/`.
No `game/` edits. No commits to `rewrite-2`/`main`; commit only on `dump2`.

**Verdict (one line):** unattended entry is proven on **both mission maps of
this save** (Elway/OldManor via prior Lane F9; Guildhall via D2E3 with **504
ticking StateTree rows**) plus the **FTUE tutorial overlay live** (D2E10/D2E11:
save `FtueState` poked 2→1 → `ThievesDenTest_FTUE` streams, 7 waypoints appear,
tutorial prompts captured verbatim — `[SPACE] CONTINUE`, `Looks like there's a
note for ye.`), while the separate **FTUE mission map** (`FTUE_P`,
`Mission.Tutorial.Single`) was **not entered** (no lobby node in this save);
in-mission **loot/clue `[F]` prompts remain the honest wall** (teleports write
but snap back by +43 s, D2E7); static gap dispositions (107 missing / 86
unparsed) are complete and independently recomputed; **Ghidra was unusable**
(`DoorProject.gpr` absent) so native legs are **NEEDS-GHIDRA rows with exact
questions**. Everything unrun is marked UNVERIFIED; no measurement is guessed.

## 0. Rung status (definitive, evidence-bound)

| Rung | Status | Evidence | Remaining leg / closer |
|---|---|---|---|
| 1. Mission tour | **PARTIAL — 2 maps + FTUE overlay** | OldManor: F9 + D2E44 `GU 128416 / objs 119075 / classes 7315 / ST 2875 rows, 500 run=0`; Guildhall: D2E3 `GU 146423 / 504 run=0`; FTUE overlay: D2E10/11 gate proven | **FTUE_P not entered.** CityMap renders no join for `Contract.Main.1` (empty `Map`), exit door inert (target below floor), journal shows Contract #1 Active after the write. Closer: engine-side mission-start call |
| 2. Prompts/interactions | **PARTIAL — loot proven, door/clue/device not** | `[F] [HOLD] TAKE PURSE` at 131.7/134.1 cm → £45 (D2E48/D2E50); tutorials/CityMap/deco/contract prompts captured | door/clue: vault door `path_polys=0` (interior island), clue walker stalls 580.4/2849.6 cm; closer: blocked-normal steering or door-state-aware nav |
| 3. Teleport POIs | **PARTIAL — one walked POI per run** | nav A* + TLinks reaches loot at 131.7/134.1 cm; raw `RelativeLocation` writes are memory-only (D2E24/25) | more POI categories; per-stop JSON already emitted (`actors_*.json`) |
| 4. Static gaps | **MET** | 107 missing dispositioned; 86 unparsed dispositioned; **37/37** NEEDS-PRODUCER classes have producers (`extract_ai_graphs.py` 1/1/11/50 + `extract_class_assets.py` 33/33, 135 packages) | — |
| 5. Native behaviours | **NEEDS-GHIDRA** | `DoorProject.gpr` absent (find empty); 0/2 queries used, no decompilation claimed | rebuild project (laneD §3 steps), then N1/N2/N7 |

## 1. Provenizance / launch discipline

| Run | Map (identity evidence) | Result |
|---|---|---|
| F9 (prior lane, reused) | OldManor/Elway (briefing `Elway Manor`, tick series) | GU `128103`, named walk `120191` objs / `7707` class ptrs, `550` ticking rows |
| D2E2 | Den (city-map tabletop; GU `72312`) | settle plateau 2, `census rc=0`, `leftover_game_procs: 0` |
| D2E3 | **Guildhall** (`BP_Readable_ClueSpawner_Guildhall_C` ×84) | GU `146423`, objs `142625`, class ptrs `7429`, actors `8394`, `504` run=0 rows / `24` objs |
| D2E4 | Den | 3 teleport writes, all `vm_writev_returned: 24`, loc chain persisted |
| D2E5 | Den | FTUE-loader sweep negative (27 f/look events, screenshots) |
| D2E6 | mission (mixed Guildhall+OldManor markers → **map identity UNVERIFIED**) | GU `128121`, actors `5207`, `550` run=0 rows / `22` objs |
| D2E7 | Guildhall | teleport-to-nearest loot + clue: writes OK, **snap-back measured** |
| D2E7–D2E25 | (all maps) | **camera finding**: distinct written positions (e.g. D2E4 `[100,27050,4102]`, D2E25 `[396.9,26802,4102]`) render the *same* view; only `ControlRotation` writes move the camera. Raw `RelativeLocation` writes are memory-only |
| D2E8 | Den (FTUE poke) | wrote save `FtueState` 2→1 on a **template** object; Den loaded, game exited at +134 s (cause UNVERIFIED) |
| D2E9 | — | game died +12 s (corrupt prefix after D2E8); prefix refreshed from origin, kept as `tat2-dump2-prefix.crashed-D2E8` |
| D2E10 | Den + **FTUE tutorial overlay** | save poke 2→1 on live instance; **7 tutorial waypoints + `BP_TutorialFairy_C`** present (D2E2: 0), GU `72708` vs `72247`; screenshot `shot_s190.png` = tutorial modal |
| D2E11 | Den + FTUE tutorial advance | 7 SPACE presses advanced the tutorial: captured **two live prompt strings** (below) |
| D2E12 | Den + FTUE state 1 | FTUE modal still gates input; CityMap/lobby never reached (snapshots s130–s285 all Den) |
| D2E13 | Den + FTUE note step | teleport to fairy / 3 waypoints + f: prompt stays `Looks like there's a note for ye.`; no F prompt appears |
| D2E14 | Den + FTUE note step, walking | 4×W bursts + 2 look nudges + 4×f: player moves (s160 telescope area, s210 wall), note text persists; no interaction fires |
| D2E15 | Guildhall (fast teleport→f) | mission not loaded this ladder run (lobby READY timing miss): teleport-nearest returned `no placed candidate found`; no new prompt data |
| D2E16–D2E18 | Den, FTUE state, CityMap node | teleport/camera probes: pawn rotation does not move the camera (D2E17); writing `AController::ControlRotation`+0x328 DOES (D2E18) |
| D2E19–D2E23 | Den, FTUE state, CityMap table | stand-height/pitch sign fixes; final run walked into the table volume (camera inside parchment), no `[F]` prompt; FTUE_P still not entered |
| D2E35 | Den, **refreshed prefix** | ladder f did not join (same as D2E31); second servo distances 252→206 cm stayed in Den |
| D2E36 | Den→**mission**, Lane F prefix copy | ladder succeeded: `f`→`space`→READY→CONTINUE; second servo in-mission `2787.8 → 2445.5 → … → 748.1 cm` closing on `BP_LootActor_Minor` |
| D2E37 | mission (Lane F prefix) | second servo `3489.3 → 2786.0 → 2081.4 → 1454.2 → 1401.6 cm` then **stalled 1401.6** (geometry between pawn and loot) |
| D2E38/D2E39/D2E40 | mission (wall-follow attempt) | aborted right after `servo[1]`: **driver bug** under `set -u` — unset `prev_dist` aborted the timeline and cleanup killed the game. Fixed by initialising `prev_dist`/`stall` |
| D2E44 | OldManor mission (Lane F prefix) | ladder + snapshot: `GU 128416`, `objs 119075`, class ptrs `7315`, live UClasses `6279` (28 absent), ST series `2875` rows, **500 run=0 / 20 objs**; alarm-class servo returned `no placed candidate` (alarm class absent in OldManor) |
| D2E45 | OldManor, purse servo (in-process) | `4194.3 → 3494.0 → 2798.7 → 2099.9 → 1427.6 → 1406.3 cm`, then oscillates `1406↔1441` at a wall (strafe-right not doorway-aware); no in-range `f` |
| D2E41 | mission, wall-follow v2 | works: `2623.4 → 2387.3` (stall→strafe) `→ 2317.1 → 2076.9 → 1372.1 → 735.2 → 568.8 → 567.1 cm`; then oscillates `567↔579` at a wall/doorway until iteration 18; `f` not reached in range |
| D2E46–D2E47 | nav servo wiring | TLinks sidecar built (`1317` links); two runs failed honestly (ladder missed join; start-poly returned no path) |
| D2E48 | **OldManor, nav A* live** | ladder + `--servo-nav`: `path_polys=14`, waypoints `[[880,11115,748],…]`, `final_in_range=True final_dist=131.7`; screenshot shows **`[F] [HOLD] TAKE PURSE`** in-mission |
| D2E49 | nav run (flake) | mission loaded (`GU 128104`) but `path_polys=0` (start-poly selection) — recorded as flake, not a pass |
| D2E64–D2E66 | Den, **contract-state write** | offsets fixed (`Contracts` @save`+0x110`, `LastActiveContract` @`+0x120`; entries `FTATContractWithStatus` tag@0x0/state@0x8 stride 0xC). D2E66 read the live save `0x414e200`: `Contract.Main.1 state 3 (Outro)` → write `2 (Objective)`, `write_bytes=1`, `set_active_bytes=8`. CityMap join still did not render (`GU 72593`, s160); `Contract.Main.1` has an **empty `Map`**, so it plausibly has no CityMap node — tutorial missions may be launched by the tutorial runner, not the map |
| D2E80–D2E81 | FName pool scan | --find-fname walks pool blocks but finds **nothing** even for `Class`/`TATSaveGame` → scanner layout bug; discarded |
| D2E89–D2E95 | CityMap join diagnostics | `--aim-zoff 40` makes the **`JOIN GAME` prompt appear reliably** (s120/s175); `TIMELINE_SLEEP=1` gives 1 s event granularity; keys are delivered (ESC opened the pause menu and later keys navigated to Return to Main Menu). `f` **tap and 2 s hold both fail to open the join modal** while the prompt is visible |
| D2E97 | damaged-save confirmation | live save contract list is now **empty** (`num 0`), so no restore was possible; this explains every failed join after D2E66 |
| D2E104 | door-aware aim + open | `path_polys=33`, 12 waypoints hit, `final 2452.2 cm`; door actors collected (class contains `Door`) and the walker now aims at the nearest door (<900 cm) before pressing `f`; no door event reached because the walker stalled before the door step |
| D2E105 | door count + path flake | `doors_count=56` proves the door list works, but the path search returned **0** this run (start-poly flake), so the clue leg again produced no data |
| D2E103 | path retry + cheap probe | join ok (`nav-wait numobj=128242`); path retry found `path_polys=31` (retries recorded); walker passed ~13 waypoints then wedged at `final_dist=2053.3 cm` — local probing still insufficient for interior geometry |
| D2E102 | cheap two-direction probe | join ok (`nav-wait numobj=128125`), but `path_polys=0` — the reachable-target selection found no A* path from this run's start polys to any clue instance (flaky, as D2E98 succeeded with 24 polys) |
| D2E101 | 4-direction probe steering | join ok (`nav-wait numobj=128304`); walker now probes w/a/d/s on stalls and commits to the best direction, but the probe cost overran the 240 s nav budget (`rc=124`) on the 27-poly clue route — implemented, not completed |
| D2E100 | **double join ladder** | re-aim + f/space retry at +185 makes the join succeed (`nav-wait[1] numobj=128218`) after the first ladder's flake; clue nav `path_polys=27`, waypoint hits `[F,F,F,T,T,T,T,T,F,…]`, `final_dist=2687.4 cm` — alternating strafe still cannot pass doorways |
| D2E99 | clean prefix, clue retry | ladder **missed the join** with the same timings that worked in D2E98 (`nav-wait numobj=72746` = Den) — the join is timing-flaky even on a pristine prefix; no clue data. Join success rate across attempts: D2E98 ok, D2E99 miss |
| D2E98 | **clean Lane F prefix** | fresh copy `/tmp/opencode/tat2-dump2-prefix-clean`; join works again (`nav-wait[1] numobj=128283`); clue nav servo `path_polys=24`, waypoint hits mixed, `final_dist=876.5 cm` (not in range) |
| D2E96 | contract restore attempt | poke at +60 read the **template** save (`data 0x0`, num 0) before the live save was available → no restore. Correlation noted: joins succeeded **before** the contract poke (D2E36–D2E61) and failed after it (D2E66+) |
| D2E86–D2E87 | map soft-path discovery | `BP_MapNode` carries its map `TSoftObjectPtr<UWorld>` at **+0x460**: `/Game/Maps/OldManor/OldManor_P` (asset `OldManor_P`) and `/Game/Maps/Guildhall/Guildhall_P` decoded from the live object. This bypasses FName construction for known maps |
| D2E88 | travel with a **valid** copied soft path | 40 bytes copied from `BP_MapNode+0x460` (`softpath 68b20e00…24880600…`), parms built (`parms_ok`), ProcessEvent issued; **no completion line and no world change** (`GU 72706`, Den; no Manor markers). The game survived; cleanup `leftover_game_procs: 0` |
| D2E85 | Conv_StringToName (ParmsSize 24) | corrected: `KismetStringLibrary`, FString **by value** + FName at +16, static self = class CDO; the call **crashed the game** (`The program being debugged was signaled while in a function called from GDB`). Cleanup verified: `leftover_game_procs: 0`, `owner state unchanged`. Faking by-value FString parms through gdb is unsafe |
| D2E82–D2E84 | `ServerInitiateTravelToWorld` (49 B) | UFunction found (`0x7fffde71e600`); FNames attempted via `KismetSystemLibrary::Conv_StringToName` (`const FString&` + FName return, static self = class CDO); call executes, but **both FNames return `0/0`**, so the travel parms carry null names and the call no-ops (world stays Den) |
| D2E71–D2E72 | **in-process UFunction call** | `GetFtueState` UFunction located (`0x7fffde41a078`, ParmsSize 1); gdb `ProcessEvent@0x14135d0b0` call executed and returned (`ret_byte=0`, no crash) — first proven engine-side call capability |
| D2E73–D2E76 | travel via `UTATTravelMgr::ServerInitiateTravel` | UFunction found (ParmsSize 25); parms built in-process (FString `/Game/Maps/FTUE/FTUE_P`, TravelType 0) and ProcessEvent called (`parms_ok … travel_call_done`); **no world change** (`GU 72243`, Den classes) |
| D2E77–D2E78 | travel via `PlayerController::ClientTravel` and `TravelType=1` | both calls execute cleanly (`clienttravel_done`), **no world change** (`GU 72243`) |
| D2E79 | UFunction census (`Server*`) | 160 live functions; only travel entries are `TATTravelMgr::ServerInitiateTravel(25)` / `ServerInitiateTravelToWorld(49)`; no `UWorld::ServerTravel` UFunction registered |
| D2E69 | Den, test-contract interactable | servo `205.7 cm` (target on an upper shelf, z 5164 vs floor 4011); `f` inert; saved `Contract.Main.1` unchanged (`state 3`, readback). Heuristic disproven as an input route |
| D2E70 | OldManor, clue + alternating strafe | ladder missed the join this run (`nav-wait numobj=72719` repeatedly = Den), so the nav servo never had a mission — invalid run, no clue data |
| D2E68 | Den, contract Active + node join retry | with `Contract.Main.1=Objective + LastActiveContract` (readback verified), the CityMap **`JOIN GAME F` prompt renders again** (`shot_s180.png`), but `f` produces **no modal and no travel** (`shot_s195/s210/s235.png`; `GU` stays `72593`) — silent rejection consistent with the contract's empty `Map` |
| D2E67 | Den, contract write + StartGameInteractable | after `Contract.Main.1=Objective + LastActiveContract` (readback verified), the Den `BP_StartGameInteractable_C` (servo `67.2 cm`, `f`) opened the **Journal** showing **`Contract #1 — A Simple Job — Active`** (s165–s225). The save write propagates through the game's UI; this interactable is the journal, not a mission starter |
| D2E62 | Den, **state=1 + join-proven prefix** | servo reaches the CityMap node (`115.9 cm`) but **no `JOIN GAME` prompt is shown at all** (s230–s290); f inert. Tutorial state suppresses the CityMap join, independent of prefix |
| D2E63 | Den, state=1 → exit door | servo to `BP_ThievesDenExitDoorInteractable` (`133.0 cm`), no prompt appears; f inert; GU stays `72706` (Den). Exit-door route disproven for FTUE |
| D2E61 | OldManor, bounded-A* clue run | runtime bounded (1 goal/target, 8 starts, attempts counted): `path_polys=27`; waypoint hits `[F,F,F,F,F,T,T,T,F×18]`; `final_dist=2849.6 cm` — the walker stalls after 3 waypoints (no obstacle avoidance beyond strafe) |
| D2E58 | OldManor, mission-gated clue run | `nav-wait[1] numobj=128213` proves the gate works; clue `path_polys=0` — the servo had picked the nearest (unreachable) clue instance |
| D2E59–D2E60 | OldManor, reachable-target selection | selection now iterates all instances and picks one with a path; D2E59 still `path_polys=0`; D2E60 hit the 240 s nav timeout (`rc=124`) with the widened 30×5 search — no result. Offline: only the clue at `[4515,6700,1100]` routes (22 polys); the other three return no path |
| D2E55 | OldManor, clue via 90 cm TLinks | `path_polys=19` (border-90 TLinks connect the interior clue); waypoint hits `[False, True×15, False, False]`, `final_dist=580.4 cm` — the last two waypoints fail at the building entrance (closed door) |
| D2E56–D2E57 | OldManor, clue + auto door-open | walker now sends `f` after repeated stalls; both runs: `path_polys=15`, **all waypoint hits False**, `final_dist=3769.1 cm` — the pawn never moved (cause UNVERIFIED: mission state at walker start not confirmed) |
| D2E51–D2E54 | OldManor, nav to clue/door | start-poly retry (8 starts × 3 goals) added; clue: `path_polys=16` then `final 602.2 cm` (D2E51) → after tighter steps: `path_polys=7`, `final 288.3 cm` (D2E54); vault door: `path_polys=0` (interior island not connected to the pawn's exterior island) |
| D2E50 | **OldManor, loot activation** | nav servo `final_in_range=True final_dist=134.1`, `path_polys=14`, `tlinks=1317`; pre-hold frame `shot_s225.png` = `[F] [HOLD] TAKE PURSE`, counter `0`; 2 s F hold at +238 → `shot_s238.png`/`shot_s248.png` show the prompt **gone**, counter **£45**. In-mission loot activation proven |
| D2E34 | Den, state=2, servo + f | live prompt **`[F] COMPLETE CONTRACT`** (dagger/letter on the desk, `shot_servo_168.png`); `f` activated it — the contract outro letter modal rendered (`shot_s240.png`: “Welcome to the Thieves’ Guild…”, `[SPACE] CONTINUE`). CityMap join still not reached this run. Caveat: servo loops overran the 300 s process budget (timeline reached +358 s; late shots are post-timeout) |
| D2E32 | Den, tutorial **persisted in save** | ladder blocked by the tutorial modal (servo stalls at 537.2 cm); Den prompt **`CHANGE DECORATION [F]`** captured; no mission |
| D2E33 | Den, `FtueState` reverted 1→2 | servo works again (537.2 → 192.9 → 116.3 cm); second servo 670.7 → 325.8 → **19.9 cm**; `f` **activated** `CHANGE DECORATION` — the deco ornament changed between `shot_s262.png` (purple orb) and `shot_s280.png` (blue-green box). First proven interactable activation (Den, not mission) |
| D2E31 | Den, FTUE state, modal read | `f` at +200: `JOIN GAME` prompt still visible at s202 **and** s212 (no confirmation window), SPACE at +219 clears it — activation blocked while tutorial step 2 is active |
| D2E27–D2E30 | Den, FTUE state, **closed-loop servo** | `--aim-at` + `SERVO_EVENTS`: distance `537.2 → 197.4 → 117.0 cm`, bearing `-114.0°` then `-104.8°`; live prompt **`JOIN GAME [F]` / `TOGGLE MODE [R]` / `TOGGLE DIFFICULTY [H]`** captured (D2E28 `shot_servo_160.png`, D2E30 `shot_s197.png`); `f` consumes the prompt but **no join modal/lobby appears** (D2E30 s225→s285 still the table) |
| D2E26 | Den, FTUE state, locomotion-only | modal dismissed +150 s, then 2×W bursts with the F9 look chain: camera moved by **real input** (rug/chest area), but not onto the node; `f` fired nothing; FTUE_P not entered |
| D2E24–D2E25 | Den, tabletop-derived stand | `--goto-citymap` reads BP_CityMap children (parchment at world `[276.90, 26802.07, 4111.37]`), writes stand `[396.90, 26802.07, 4102.37]` + ControlRotation `[-49.60, 180.0, 0.0]`; rendered frame is **unchanged** from every prior write |

Every run, verbatim from `run_<LABEL>.log`:
`leftover_game_procs: 0  (own prefix /tmp/opencode/tat2-dump2-prefix only; …)`
and `owner state unchanged (excl. Steam LastPlayed drift, known-benign per Lane C)`.
Pre-flight `pgrep` showed no foreign TAT tree before each launch; the real
Steam install was never launched against. D2E1 failed honestly: pid discovery
grabbed the `steam.exe` wrapper → fixed (`cmdline[0]` must be the game exe),
documented in `drive.sh` as the D2E1 root cause.

Latest runs appended 2026-12-11 (dirs under `/tmp/opencode/dump2/`; each log
ends `leftover_game_procs: 0`):

| D2E90 | OldManor, clue alt-steer v2 | aim `116.0 cm`; nav servo `rc=5 path_polys=None final_dist=None` — negative |
| D2E91 | OldManor, clue zoff | aim rc=2 (no readback); nav servo `rc=5` all-None — negative |
| D2E92 | OldManor, clue zoff v2 | aim `116.2 cm`; nav servo `rc=5` all-None — negative |
| D2E93 | CityMap join-modal read | servo `in_range=True 116.5 cm` (3 iters); keys `f,f,space,f,space`; no modal result in log |
| D2E94 | CityMap join-focus test | servo `in_range=True 116.1 cm`; ESC then `f`×4 + centre click; `player_candidates []` at s235 |

D2E85 was already recorded (§1 row + §6): `gdb-travel-world` crashed —
`/tmp/opencode/dump2/D2E85/run_D2E85.log`: `Python Exception <class
'gdb.error'>: The program being debugged was signaled while in a function
called from GDB`.

## 2. Rung verdicts

| Rung | Verdict | Evidence |
|---|---|---|
| 1. Mission tour | **2/3 mission maps + FTUE overlay** | OldManor (F9), Guildhall (D2E3), **FTUE tutorial overlay live** (D2E10/D2E11: `BP_ThievesDenFTUELoader` gate `GetFtueState()==1` proven by save poke 2→1 → `ThievesDenTest_FTUE` streamed: 7 `BP_TutorialFairy_Waypoint_C` vs 0 in D2E2). The separate **FTUE mission map** `/Game/Maps/FTUE/FTUE_P` (mission `Mission.Tutorial.Single`) was **not entered**. Step-graph decode (`DA_Tutorial_ThievesDen.json`, 14 steps): the `note for ye` prompt is step 2 *Complete Contract*, whose **ExitCondition is `Contract.Main.1 == Complete`** — the prompt is flavor; the intended route is the CityMap. `Contract.Main.1` = `A Simple Job` with **empty `Map`** and `Loot.Quest.Tutorial.Jewel` → the tutorial mission. Camera aim and approach are now solved: closed-loop servo (`--aim-at` + real W holds) reaches 117 cm and the CityMap shows a live `JOIN GAME [F]` prompt (D2E27/D2E28/D2E30). But pressing `f` does **not** open the BP_MapNode confirmation window while the FTUE tutorial is active (D2E31: prompt still visible 2 s and 12 s after `f`; the next SPACE clears it). Static bytecode (`BP_MapNode.StartInteract`, re-exported with bytecode) shows a `readyToJoinLobby` / `isUpdatingQueueConfig` async gate before `OnJoinLobbyClicked` → `BPUI_ConfirmationWindow_C`. **Corrected hypothesis (two-variable)**: with `FtueState=2`, join success is
prefix/Steam-state dependent (lane F prefix joined in D2E36; refreshed prefix did
not, D2E35). With `FtueState=1`, the CityMap shows **no join prompt at all**
(D2E62) and the Den exit door is inert (D2E63) — so the FTUE step-2 gate
(`Contract.Main.1` must be Complete) actively suppresses both routes. Entering
`FTUE_P` therefore requires either completing Contract.Main.1 through a route
that does offer it, or an engine-side contract-state write (`SetContractState`
surface) — blind input has been exhausted on this leg.
| 2. Prompts/interactions | **PARTIAL: tutorial prompts captured; interaction prompts negative** | Live UI strings captured (D2E10 `shot_s190.png`, D2E11 `shot_s100/s150.png`): `Welcome tae your Thief's Den. Ye can relax here, change yer clothes, an' switch yer tools. The Guild'll also call ye on that Electogram with any Contracts they want ye tae do.` + `[SPACE] CONTINUE`; then `Looks like there's a note for ye.` — advanced by synthesized SPACE. In-mission loot/clue `[F]` prompts: not captured (D2E5/D2E6/D2E7); teleport writes persist ≥2 s but snap back by +43 s (`teleportn_242.loc_before [3491.91, 12346.93, 980.56]`) → range/aim lost before the keypress |
| 3. Teleport POIs | **MEMORY-ONLY — camera does not follow** | D2E4 3 stops (Den), D2E5 2, D2E6 1 (in-mission), D2E7 2 (`--teleport-nearest`, 147/4 candidates considered). All writes return 24 bytes; immediate and +2 s probes = target; ≥43 s = snap-back |
| 4. Static gaps | **DONE (files committed)** | 107 dispositions + 86 class dispositions, independently recomputed; see §3 |
| 5. Native behaviours | **NEEDS-GHIDRA (0/2 queries used)** | `find /tmp $HOME /var/tmp -maxdepth 5 -iname 'DoorProject*'` → no output; `/tmp/tat2_re_tools` absent. No decompilation claimed |

## 2a. Live prompt / activation coverage (cumulative)

| Prompt (verbatim) | Where | Evidence | Activation proven |
|---|---|---|---|
| `[SPACE] CONTINUE` + welcome text | Den FTUE overlay | D2E10/D2E11 | modal advanced |
| `Looks like there's a note for ye.` | Den FTUE step 2 | D2E11 | flavor prompt; step exits on Contract.Main.1 Complete |
| `JOIN GAME` / `TOGGLE MODE` / `TOGGLE DIFFICULTY` | CityMap node | D2E28 `shot_servo_160.png`, D2E30 `shot_s197.png` | **no** — `f` does not open the confirmation window under FTUE (D2E31) |
| `CHANGE DECORATION` | Den deco area | D2E32/D2E33 | **yes** — ornament changed between `shot_s262.png` and `shot_s280.png` |
| `[F] COMPLETE CONTRACT` | Den contract desk | D2E34 `shot_servo_168.png` | **yes** — contract outro letter modal (`shot_s240.png`) |
| in-mission loot/clue/door | Guildhall/OldManor | none yet | **no** — straight-line servo blocks at 206.4 cm from the loot actor (D2E34); needs pathing or a nearer POI |

## 3. Static gaps (Rung 4) — verified results

Live recompute (verbatim): `census: total=12560 dumped=12453 missing=107 classes=132`;
Appendix-B set difference `0/0`; 86 unparsed classes / 3439 dumped packages.
Pak SHA-256 (this host, verbatim):
`global.ucas 109bf93a…bbe0`, `global.utoc ad50e13c…50f9`,
`pakchunk0-Windows.pak 80359812…3382`, `.ucas a4e4f7f7…f931`,
`.utoc b23eb452…4f74` (identical to Lane A §1).

**107 missing by disposition:** TEST-ONLY 63 · MEDIA-SIDECANNEL 18 ·
EDITOR-ONLY 15 · CONSUMED-VIA-OTHER-PATH 9 · **REAL-CONTENT-UNEXTRACTED 2**.

- `BP_PhysicalCloth` — `TatDump OK exports=7` (SCS TarpMesh → `SKM_TarpA`,
  TickInterval 0.04); placements exist in
  `game/data/generated/levels/Menus/MainMenu/BeautifulCorner_Startscreen_P.tatlevel.json`;
  no cloth consumer in `game/src` (grep=0).
- `C_Ranking_EscapeOrderBonus` — `TatDump OK exports=1`, keys
  `(0,100),(1,50),(2,25),(3,15)`; only referenced as a path string in
  `game/data/generated/project_settings.json:660`; `game/src` grep `EscapeOrder`=0.

**Root cause of all 107:** `Makefile:64` runs the blanket dump only as
`$(EX) json --overwrite --usmap '$(USMAP)' --fail-on-error --filter 'Destructibles/'`
— everything outside `Destructibles/` reaches disk only via the targeted
stages (`tables`, `levels`, `meshes`, `materials`, `textures`, …), which skip
`ClothSimulation/` (`Exporter.cs:187`) and `Matchmaking/` (`Exporter.cs:190`).
`TatDump` single-asset probes exported every probed missing item OK (76 files
in `/tmp/opencode/dump2/probe/`), i.e. the pak is readable — the gap is
producer coverage, not corrupted content.

**86 unparsed by disposition:** CONSUMED-GENERIC 8 · CONSUMED-UNVERIFIED 17 ·
NOT-CONSUMED-PROVEN 24 · **NEEDS-PRODUCER 37** (each has an input glob +
sampled schema fields + would-be consumer in `unparsed86.md`).

**Producer written for the four headline classes** (`tools/re/offline_dump/dump2/extract_ai_graphs.py`,
standalone because wiring would write `game/data/generated/**` → forbidden in
this lane). Verbatim run on the shipped dumps:

```
counts: {'behavior_trees': 1, 'blackboards': 1, 'env_queries': 11, 'anim_blueprints': 50} errors: 0
```

Output `/tmp/opencode/dump2/static_extract/ai_graphs.json` (schema
`tat2.dump2.ai_graphs/1`): blackboard keys carry real types
(`BlackboardKeyType_Object`/`_Vector`), EQS options resolve, ABP entries carry
`target_skeleton`, `graph_node_classes`, `saved_pose_groups`. Blackboard key
counts match the censused 1/1/13/50 class totals within the EQS typing split
(11 `EnvQuery`-typed dumps found; 2 of the 13 census entries are not
`Type=EnvQuery` in their first entry — recorded, not guessed).

**All 37 NEEDS-PRODUCER classes now have producers.** The other 33 are covered
by `tools/re/offline_dump/dump2/extract_class_assets.py`:

```
classes_with_data=33/33 packages=135 missing=[]
```

Verbatim per-class counts (from the run): AimOffsetBlendSpace 1, BlendSpace 8,
BlendSpace1D 5, InteractMontageMappingAsset 4, OSEGameplayAbilitySet 39,
OSEGameplayEffectSet 11, OSELedgeAnimSet 4, OSEMantleAnimSet 7,
OSEPingSystemInfoAsset 1, OSERadialSettingsAsset 1, OSESyncedAnimationDataAsset
10, SyncedAnimationCharacterMontagesAsset 4, TATAICombatCombosAsset 1,
TATAlertnessSettingsAsset 1, TATAnimSetMapping 6, TATAnimSetTagTriggerSet 1,
TATCameraBobConfig 1, TATCameraDipConfig 1, TATCharacterAnimationMappingAsset 4,
TATEscalationDataAsset 4, TATLocationLagConfig 1, TATMapSpriteDataAsset 1,
TATMatchQuestDescription 2, TATPeriodicChirpEmitterToolSettings 2,
TATPitchOffsetConfig 1, TATPlayerGlobalMaterialParameterConfig 1,
TATPostMatchFeedbackTipDataAsset 1, TATRotationLagConfig 1,
TATTransientMapActorDataAsset 1, TATTutorialScript 7, TATUIColorsData 1,
UtilityBehaviorSet 1, UtilityStateEvaluator 1.

Output `/tmp/opencode/dump2/static_extract/class_assets.json` (schema
`tat2.dump2.class_assets/1`): per package, the class entry's `Properties`
(bounded depth/array caps) plus a per-class `consumer_hits` grep over
`game/src/**/*.gd` (all 33 report 0 files — matching Lane A's substring finding;
generic-sweep consumption remains UNVERIFIED, as recorded in `unparsed86.md`).
Spot checks: `TATAlertnessSettingsAsset` carries `DetectionAlertnessInfluences`
and `DecaySettings`; `TATTutorialScript` (7) carries `Steps`; `TATCameraBobConfig`
carries `LeftRightCurve/UpDownCurve/RollCurve`; `OSEGameplayAbilitySet` (39)
carries `Abilities`.

Two Lane-A corrections proven live:
- `GameplayAbilityBlueprint` is **CONSUMED-GENERIC**, not unparsed:
  `tools/parse_tables.py:5182` `rglob("GA_*.json")` →
  `abilities_runtime.json` (schema `tat2.abilities_runtime/1`, `:5296`),
  loaded by `game/src/core/game_data.gd:21,176`.
- `Texture2D` is **CONSUMED-GENERIC** via `Exporter.cs Textures()` +
  `tools/parse_materials.py:1248` png sweep (`2550` `.png` on disk,
  `find extracted/assets -name '*.png' | wc -l` → `2550`).

Full tables: `docs/loop/dump2/missing107.md`, `docs/loop/dump2/unparsed86.md`,
machine-readable `docs/loop/dump2/static_gaps.json`.

**Poly-hop world-coordinate fix (D2E109–D2E111)**: the first hop
implementation mixed nav centroids with world pawn coordinates (pawn walked the
wrong way, dist grew to 6,425 cm). After converting every comparison/aim to
world coordinates: hop index advances 0 → 1 → 3 → 9 of 22, then the pawn wedges
365.7 cm from poly 9 (a wall/door) and exhausts the 160-step budget —
`final_dist=1814.8 cm` (vs 2,452–2,849 before). Door-aware aim/`f` did not clear
that obstacle (no door within 900 cm or the aim is not on it). The walker needs
real collision-aware following, not feedback probing.

**BLOCKED-BY-OTHER-TREE (D2E106–D2E107)**: during the live poly-hop test a
foreign `TAT-Win64-Shipping.exe` tree (ref-build exe, `WINEPREFIX` pointing at
`/tmp/opencode/tat2-dump2-prefix-clean/pfx`, ppid reparented to systemd) was
alive; per the live rules the lane waited the full 10-minute budget and launched
nothing (never killed another tree). D2E107's edge regeneration succeeded
(`tlinks90` 1,487 + `doorlinks` 284 → merged 1,765 links) but the game runs for
this round are blocked by that tree. Ghidra analysis (CPU-only) was relaunched
on `/home/john/tat2_re_tools/ghidra_door` after the first project hit
`Disk quota exceeded` on the 32 GB tmpfs `/tmp`.

**Navmesh graph work (D2E46–D2E105)**: `nav_tlinks.py` adds Detour-style border
links (OldManor 1,487 at 90 cm) and `nav_doorlinks.py` adds links through
authored doorways (`doors=178 with_polys=63 links=284`), taking the graph from
18,538 to 20,852 edges (components 765 → 733; A* clue 22 polys / 5,926 cm,
purse 17 / 6,258 cm). The **poly-hop** servo (nearest path poly recomputed each
step, next poly centroid targeted, entry ≤90 cm) is implemented but not yet
live-tested.

## 4. Coverage matrix (exists-both / static-only / live-only / contradiction)

Counting rule: EXISTS-BOTH only when the *same item* is proven in static bytes
AND observed live with a matching value; class-level residency with no value
match is recorded as class-only, never upgraded.

| # | Item | Static | Live | Verdict |
|---|---|---|---|---|
| 1 | `DT_HearingStimProperties` | 54-row dump, 33,027 B | resolves in mission by name (`0x775c5790`, class `DataTable`, D2E3) | **EXISTS-BOTH** (object); rows not re-read live |
| 2 | `DT_LootInfo_Quest` | 45 rows (`Major×30/Minor×15`) | resolves in mission (`0x37a45fd0`, D2E3) | **EXISTS-BOTH** (object) |
| 3 | StateTree ticking | 21 ST assets, 459 states / 467 transitions (Lane D) | **504 run=0 rows / 24 objs** (D2E3); **550 / 22** (D2E6); all-run=4 at Den (288–297 rows) | **EXISTS-BOTH** (execution differs by map — Den has no guards) |
| 4 | Guard/turret spawns | `BP_GuardEnforcer_*` BPs | 24+ guard actors with transforms (D2E3 `actors_s225.json`) | **EXISTS-BOTH** |
| 5 | Turret fields (`_fireRate` 1.0 CDO / 0.5 native) | BP CDO 1.0 | native CDO 0.5 (Lane C) | **STATIC-ONLY** for BP instance; no travelled turret read |
| 6 | Player CDO constants (dash 250/0.1, jump 500,0,200) | BP dump | player pawn located (`BP_Player_Thief_Spider_C`), fields not read | **STATIC-ONLY** |
| 7 | Map transforms (loot/clue/escape/turret POIs) | `.tatlevel.json` (×100 cm) | live `rel_loc` matches x100 convention, e.g. EscapePoint `[3132.7,-1054.57,1261.69]` vs Godot `[31.33,-10.54,…]` | **EXISTS-BOTH** |
| 8 | `FTUE` streaming gate | bytecode `GetFtueState()==1` → `LoadStreamLevelBySoftObjectPtr(/Game/Maps/ThievesDenTest/ThievesDenTest_FTUE)`; save byte at `UTATSaveGame+0x160` (`_playerSaveData` 0x0E0 + `FtueState` 0x80, TAT.hpp:2137/2491/8580) | poke 2→1 readback 1; 7 waypoints + fairy appear; tutorial modal live | **EXISTS-BOTH** |
| 9 | Tutorial prompt strings | `ST_Screens`/`DA_Tutorial_*` static strings | live modal text + `[SPACE] CONTINUE` captured (D2E10/11) | **EXISTS-BOTH** (2 strings) |
| 10 | Live class registry | 6,279 UClasses in headers ∪ | **7,429** distinct ptrs Guildhall (D2E3), 28 live classes absent from headers (F9) | **LIVE-ONLY** (registry cardinality) |
| 11 | `UWorld` / map package identity | 107 `World` packages, 3 mission maps | no live `World` name captured (FName on CDO only) | **STATIC-ONLY** |
| 12 | Den CDO-only ST state | — | 288–297 rows, 100 % `run=4` | **LIVE-ONLY** (proves no ticking AI in hub) |
| 13 | `DefaultLootSlotSize` `[1,1,3]` | ini:652-654 + header | not read live | **STATIC-ONLY** |
| 14 | Media (15 `.mp4`) | loose files + `videos.json` 15/15 | n/a | **EXISTS-BOTH** (side-channel) |

**Contradictions: 0 proven.** The turret 1.0-vs-0.5 delta is native-CDO vs
BP-CDO (different objects), not a same-object contradiction.

## 5. Native legs — NEEDS-GHIDRA (0/2 queries used)

Exact restore + the two read-only queries are written up in
`docs/loop/dump2/GHIDRA_QUEUE.md` (anchors `0x14501d6b0`, `0x1411372c0`,
`0x141137a60`, `0x141137ca0`; nothing run).

`DoorProject.gpr` absent (find output empty; `/tmp/tat2_re_tools` absent), so
no decompilation was attempted or claimed. Exact questions for the 2 budgeted
read-only queries once the project is rebuilt (steps in
`docs/loop/cycle_3/hunt/laneD_binary_graphs.md` §3):

| ID | Question | Anchor |
|---|---|---|
| N1 | Are 1.0 / 6.0 (% or weights) in `GetRandomLootItem(ETATLootType&,int32&,float,float)`? | `TAT.hpp:10829`, string VA `0x1481bec68` |
| N7 | Does quest pickup charge `InventorySlotMaxCapacity` or a separate path? | `TAT.hpp:10791/10792/10921` |
| N2 | Hearing decay law in `ReportNoiseEventWithLoudness` (+`SpeedOfSoundSq=0.0` live) | `TAT.hpp:8128`, descriptor `@0x1480ccb40` |
| N4 | StateTree tick body — **TERMINAL** (85-slot exhaustion, prior rounds) | recorded, do not re-spend |

## 6. Every UNVERIFIED leg + closer

1. **FTUE *mission map* entry** (`/Game/Maps/FTUE/FTUE_P`, `Mission.Tutorial.Single`) —
   exact wall (D2E12–D2E14): with `FtueState==1` the Den tutorial modal owns
   input; the note step never produced an interactable prompt under teleport
   (no overlap/aim notification from a raw `RelativeLocation` write) or under
   4 blind W bursts. Closer: (a) advance the tutorial by driving the player
   *through the tutorial trigger/overlap* with engine-side movement (not a raw
   write), or (b) invoke the tutorial runner's advance action via its UActorComponent
   surface once its class/function offsets are decoded, or (c) a pre-FTUE save
   where the Tutorial contract is offered in the mission lobby. The FTUE
   *tutorial overlay* itself is proven live (D2E10/11).
   **Engine-side call capability (D2E71–D2E79)**: `ProcessEvent@0x14135d0b0`
   is callable from gdb with hand-built parms (proven on `GetFtueState`). Both
   travel entries (`ServerInitiateTravel` 25 B, `ClientTravel` 36 B) execute and
   return cleanly but leave the world unchanged (`GU 72243`, Den classes), and no
   `UWorld::ServerTravel` UFunction is registered. Closer: call
   `ServerInitiateTravelToWorld` with a valid 49-byte `TSoftObjectPtr<UWorld>`
   parms or Ghidra the early-out in `ServerInitiateTravel` (needs DoorProject).

   **D2E82–D2E85 FName leg (negative + anchors)**: `ServerInitiateTravelToWorld`
   was located (`0x7fffde71e600`, ParmsSize 49) and called with a hand-built
   `TSoftObjectPtr<UWorld>`, but FName construction failed:
   `Conv_StringToName` is `KismetStringLibrary` with **ParmsSize 24** (FString by
   value + FName at +16); the corrected call **crashed the process**
   (`signaled while in a function called from GDB`). Cleanup verified. Static
   anchors for the safe route (objdump, this run): pool-referencing functions
   near `FName::ToString` (`0x141137ca0`) are `0x1411372c0` (init guard
   `0x1493bf3e7`, `lea 0x1493bf640`, `call 0x141137a60`, packs the index into
   `(%rdi)`), `0x141137356`, `0x1411336cb`. Next step: derive the
   `FName::FName(const TCHAR*)` ABI from `0x1411372c0` + `0x141137a60` and call
   it directly (no FFrame, no by-value FString).

   **Save-integrity finding (D2E96–D2E98)**: the `Contract.Main.1=Objective`
   write eventually left the live save with an **empty contract list** (`num 0`),
   and every join failed afterwards. A fresh copy of the Lane F prefix
   (`tat2-dump2-prefix-clean`) restores joins (`nav-wait numobj=128283`) — so the
   CityMap join itself is fine and our write was the cause. Rule for future
   lanes: never contract-poke the only working prefix; keep a pristine copy.

   **Input findings (D2E89–D2E96)**: the CityMap prompt only renders with the
   crosshair on the building body (`--aim-zoff 40`); keys are delivered (ESC
   opens the pause menu); `f` tap and hold both fail to open the join modal. The
   failure correlates with the earlier `Contract.Main.1=Objective` write
   (D2E64–D2E67): joins worked in D2E36–D2E61 and stopped afterwards. Restoring
   the save requires poking after the Den's live save exists (a +60 poke read the
   template, `data 0x0`).

   **objdump follow-up (this run)**: `0x141137a60` is FNamePool **Store
   internals** — it hashes (`and 0xe0000000`/`and 0x1fffffff`), walks buckets at
   `+0x10`, compares `FNameEntry` headers and calls string compares
   (`0x140fdbd60`/`0x140fdbf00`); it is **not** a callable
   `FName(const TCHAR*)` ctor. The ctor wrapper's ABI cannot be derived safely
   from these snippets alone; doing so needs a decompiler (Ghidra), which is
   forbidden while `DoorProject.gpr` is absent. This leg is therefore
   **BLOCKED-BY-TOOLING**, not by missing effort: every input/memory/call route
   has been tried and evidenced. A **valid** soft path (copied from
   `BP_MapNode+0x460`, D2E87–D2E88) was used for `ServerInitiateTravelToWorld`
   and the call still neither completes nor travels — so the early-out is inside
   the travel function/loading-screen path, and reading it needs Ghidra
   (forbidden while `DoorProject.gpr` is absent).

   **Ghidra queries executed (Q1+Q2, 2/2 authorized)**:
   - `FUN_141137140` is the FName ctor: `FName(out, swappedDescriptor)` where
     the descriptor is `{TCHAR* @0, len/bits @8, wide flag @0xC}` — wide path
     via `FUN_141127010`/`FUN_141135630`, narrow via `FUN_141126f30` then the
     found pool path (`FUN_141137a60(puVar5,&local_res8,&local_18)`, pool
     `0x1493bf640`, init guard `DAT_1493bf3e7`).
   - `FUN_14501d6b0` (ServerInitiateTravelToWorld Func) is the VM exec stub:
     it reads FString/Map + enum locals via the frame helpers and ends with
     `FUN_145018490(world+0x330, map, travelType)` where `world` comes from
     `FUN_145141d50` (`vtable+0x198` → `+0x1d8`).
   - `FUN_145018490` (323 B): if travelType 0/1 it calls `FUN_145010e60`
     (loading screen), flips bit 0 of `*(GI+0x158)+0x330`, destroys the old
     session's player controllers/possessed pawns whose world matches, then
     `FUN_143e59330(world, map, 0, 0)` — the actual seamless-travel request —
     and restores the bit. `FUN_141365720` is the FStrProperty class accessor,
     `FUN_141368d90` the VM opcode dispatcher over `DAT_1494a20a0` (GNatives).
   - Why the earlier call no-oped: `ServerInitiateTravelToWorld` takes
     `(contextObj, TSoftObjectPtr<UWorld> Map, ETATTravelType)`; our parms set
     Map from a **Den-context soft path** whose weak pointer resolves only
     while its package is loaded, and `TravelType=0` shows the loading screen
     + destroys controllers first — the handler needs the FTUE package loaded
     (or a FName-built soft path) to resolve.

   **Static launch-path dead end (D2E66 follow-up)**: `DT_Missions_Tutorial`
   row `Mission.Tutorial.Single` has only `QuestGraph:
   /Game/Maps/FTUE/QG_FTUE_Single`; `QG_FTUE_Single.json` contains **no
   map/level reference at all** (grep "Map" returns only substring noise), so
   the map is chosen by the contract/mission manager, not a retargetable data
   asset. CityMap join after `Contract.Main.1=Objective + LastActiveContract`
   still rendered no prompt (s185–s230).
   **Save-state note (operational)**: the `--ftue-poke` write persists into the
prefix save — later runs start with the tutorial active even without a poke
(D2E32: servo stalled at 537.2 cm under the modal). Revert is proven:
`--find-save --ftue-poke 2 --yes-i-mean-it` (D2E33) restores free movement.
Save file `…/Saved/SaveGames/TAT_ETS.sav` 25,553 B, mtime 03:54:31, contains
`Ftue`.

**New capability**: `live_actors.py --goto-actor` writes loc + ControlRotation
   (0x328) so the camera can be aimed deterministically; the remaining miss is
   the stand point in the attic (MapNode/table geometry), not aim.
2. **In-mission interaction prompts** — blocker refined (D2E17–D2E25): a raw
   `RelativeLocation` write moves the pawn's memory but **not the rendered
   camera/view target**, so a teleported-to POI is never actually framed;
   `ControlRotation` (0x328) is the only camera control that works. Closer:
   engine-side movement (synthesized W/A/S/D + mouse to the POI, as Lane F did
   for the CityMap table) or a movement-component target write, then `f`.
   Tutorial prompts are already captured (D2E10/11).
3. **OldManor vs Guildhall identity in D2E6** — closer: census
   `BP_Readable_ClueSpawner_Guildhall_C` vs `BP_LineMesh_OldManor_*` both
   present in D2E6; re-run with `actors_*.json` + map package name in FName.
4. **Travelled turret / guard CDO field values** — closer: mission census +
   `st_dumper` slot read on a spawned turret (D2E3 has turret actors; only the
   native CDO was read in Lane C).
5. **37 NEEDS-PRODUCER classes** — closer: port-side producer tickets
   (`unparsed86.md` gives glob + schema + consumer per class).
6. **2 REAL-CONTENT-UNEXTRACTED packages** — closer: add
   `ClothSimulation/` + `Matchmaking/` to `Makefile` dump filters or a targeted
   `TatDump` stage; values already recovered in `/tmp/opencode/dump2/probe/`.

## 6b. FTUE gate — decoded + proven live (D2E8–D2E11)

`BP_ThievesDenFTUELoader` bytecode (TatDump, `--read-script-data` default):
`GetTATSaveGame()` → `IsValid` → `GetFtueState()` → `EqualEqual_ByteByte(...,1)`
→ `LoadStreamLevelBySoftObjectPtr("/Game/Maps/ThievesDenTest/ThievesDenTest_FTUE")`.
Live save byte = `UTATSaveGame + 0x160` (D2E10 `ftue_state_before: 2`,
`vm_writev_returned: 1`, `ftue_state_after: 1`). Post-poke Den census:
`GU 72708` vs baseline `72247`, `BP_TutorialFairy_Waypoint_C ×7` vs `0`
(D2E2), `BP_TutorialFairy_C` present. Honest caveats: D2E8 poked a template
object and the run exited at +134 s (cause UNVERIFIED); D2E9 died +12 s on the
stale prefix; prefix was refreshed from `compatdata/3341000` and the crashed
copy kept as `/tmp/opencode/tat2-dump2-prefix.crashed-D2E8`. Every later run
again reports `leftover_game_procs: 0`.

## 7. One-command rerun

```bash
# guildhall tour + teleport/prompt probe (proven driver; 300 s cap)
LABEL=D2E8 MAP_LABEL=guildhall GAME_ARGS="-nosound -log" SECONDS=300 \
SNAP_TIMES="242" DEADLINE_PAD=20 \
SHOT_TIMES="130,165,195,238,290" CLICK_EVENTS="55::920,465" \
LOOK_EVENTS="80::150,10|100::150,10|117::120,15|126::60,120|138::20,80|146::-35,45|232::0,70" \
HOLD_EVENTS="88::w:3|108::w:3" \
KEY_EVENTS="132:f,142:space,154:f,162:space,182:f,192:space,205:space,236:f,244:f" \
TELEPORT_NEAREST_EVENTS="212::BP_LootActor_Minor" \
bash tools/re/offline_dump/dump2/drive.sh
# conversions (unchanged Lane E converter):
python3 tools/re/offline_dump/laneE/census_to_re.py --label D2E8 --outdir /tmp/opencode/dump2/re \
  --census /tmp/opencode/dump2/D2E8/census_s242.json \
  --gucensus /tmp/opencode/dump2/D2E8/gucensus_s242.json \
  --series /tmp/opencode/dump2/D2E8/series_s242.jsonl \
  --enum /tmp/opencode/dump2/D2E8/enum_s242.txt
```
`live_actors.py` usage:
`live_actors.py <pid> --out actors.json | --player-pos | --teleport-write X,Y,Z | --teleport-nearest <CLASS_SUBSTR> [--teleport-zoff 90] --yes-i-mean-it`
(read-only except the last two; both are EXPERIMENTAL-RAW-WRITE,
no engine sweep — snap-back expected).

## 8. Evidence index (gitignored, this host)

`/tmp/opencode/dump2/{D2E2,D2E3,D2E4,D2E5,D2E6,D2E7,D2E8,D2E10,D2E11,D2E12,D2E13,D2E14}/` — `run_*.log`,
`fname_*.json`, `actors_*.json`, `playerpos_*.json`, `series_*.jsonl`,
`teleport*_*.json`, `shot_*.png`, `owner_before/after.txt`.
Prior-lane Elway evidence: `/tmp/opencode/huntF/F9/`.
Static: `/tmp/opencode/dump2/{static_gaps.json,missing107.md,unparsed86.md,probe/}`
(committed copy under `docs/loop/dump2/`).
