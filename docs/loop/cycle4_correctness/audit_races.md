# A4 — Races / Async / Lifecycle Audit (cycle 4)

- **Lead:** A4 (Depth-1 fleet lead, races/async/lifecycle). 25-agent fleet, leaf fan-out ≤5.
- **Tree audited:** `<repo>` at HEAD `4acab3c22161d2bd4781433b538641b4edb4e4a5` (2026-12-11 02:39), **dirty** (sibling lanes modifying `game_state.gd`, devices, interact, probes). Brief HEAD was `aee166a0` — superseded; all lines below were spot-verified against the working tree as read (2026-12-11). Line numbers in dirty files may drift.
- **Mode:** READ-ONLY. No edits, no Godot runs. Everything runtime is therefore **not verified live**; severities are static code-pattern classifications. `docs/` dump2 files preserved untouched.
- **Leaves:** L1 await-then-freed (31 executable awaits classified), L2 same-frame physics, L3 deferred/signals/timers, L4 teardown/ObjectDB logs, L5 save/load + pending payout. Lead verified the top findings in-file (cited ✅).

## Counts

| Severity | Count | IDs |
|---|---|---|
| P0 | 2 candidates (0 confirmed live) | A4-01, A4-02 |
| P1 | 11 | A4-03…A4-13 |
| P2 | 14 | A4-14…A4-27 |
| Verified-good patterns | 6 clusters | §Correct patterns |

No P0 money double-apply and no PhysicsServer3D direct body creation exist. The two P0s are resume-on-freed crashes in dev/gated paths; the strongest *player-facing* defects are P1 (escape gate, Contract-1 abandon, slip puddle).

## Reference standard (what "guarded" looks like here)

`game/src/core/level_loader.gd:9910-9915` `_async_parent_alive(parent, stage)` + post-await re-checks at `:9984-9985` (parse), `:10029-10030` (terrain), `:10065-10066` (draw), `:10126-10127` (lights), each before next `parent` use; failure returns `_async_abort_result` (`:9918-9923`). Guarded callers: `mission_controller.gd:1241` (`is_instance_valid(self)` + aborted check `:1260-1262`), `:1383`, `loading_screen.gd:167`, `hud.gd:3711-3712,:3735-3736`. Findings below are sites that deviate from this standard.

---

## P0 candidates

### A4-01 (P0-cand) — Review-mode load: unguarded post-await deref of self/container/world ✅
- **Trigger:** `game/src/ui/review_mode.gd:94` `_ready → call_deferred("_load_world")` → `:138 await get_tree().process_frame` → `:162-169 await loader.call("load_sublevels_async", existing, container, …)` (whole-map load, seconds). Concurrent free via Esc `get_tree().quit()` (`:323-324`) or any scene reload during the load.
- **Victim:** `review_mode.gd:173` `_loading = false` (self, both aborted and valid branches — no `is_instance_valid(self)`); valid branch: `:175 container.get_child_count()`, `:176 Tagger.apply_tags(container)`, `:180 Tagger.collect_stats(_world_root)`, `:197/:259 add_child(_camera)`. `container` is a child of `_world_root` child of self (`:132-134,:157-159`), so freeing the scene invalidates all three. The loader correctly aborts (`level_loader.gd:9984` etc.) — the *caller* never checks. Contrast `mission_controller.gd:1241`.
- **Why P0-cand not P0:** review mode is a dev/QA tool scene, not shipped play; longest unguarded await in `game/src`. Runtime resume-on-freed = SCRIPT ERROR abort, not engine crash (inferred from L3's hud.gd:1736 live note; not re-run).

### A4-02 (P0-cand) — `nav_runtime.wait_ready` loop resumes on freed instance ✅
- **Trigger:** `mission_controller.gd:1382 await _start_nav_runtime` → `:6011 await nav_runtime.wait_ready()`; teardown `mission_controller.gd:7479 _exit_tree → :7489 _clear_nav_runtime → :6034 nav_runtime.queue_free()` (or mission subtree freed on scene change) during the wait. Gated by `NavRuntimeScript.is_enabled()` (`:5997`, comment `:5992` "off by default").
- **Victim:** `game/src/ai/nav_runtime.gd:229-242` — every iteration writes `_ready_frames` (`:230`), queries `NavigationServer3D` on captured `map_rid` (`:231-236`), writes `_ready_ms/_state` (`:238-242`), and re-evaluates `get_tree().physics_frame` (`:229`, crashes when `get_tree()==null`). No self/token check in the loop. Caller check at `mission_controller.gd:6012` protects only the caller.
- Also filed by L3 as its P2-8; L1 rates P0-cand (whole-loop unguarded). Lead: P1 in practice (feature off by default), P0-pattern. Counted once here.

---

## P1

### A4-03 (P1) — EscapeGate `activate()` never re-checks occupants: stationary player inside SummonBox is never extracted ✅
- **Trigger:** `mission_controller.gd:6775 _start_endgame()` → `activate()` on every gate (spawner `:6388 add_child(eg)`; same defect at spawn-time activation `:6394-6395`).
- **Victim:** `game/src/interact/escape_gate.gd:225-244` — `activate()` flips flags/visuals/`set_process(true)` (:243) only; no overlap seed, no deferred re-check. The player's `body_entered` edge was already consumed while dormant and discarded at `:361 if not is_available(): return` (handler `:349`). Activation under a stationary player emits no new edge → extraction never fires until exit+re-enter. `_process` (`:341-346`) handles expiry only. Pure code-path proof; no live probe needed.

### A4-04 (P1) — Contract 1 abandon/quit silently loses the stashed payout ✅
- **Trigger:** pause→Return-to-Den (`hud.gd:6662-6666`), Quit (`:6681-6684`), or WM-close (`:4900-4904`) during live Contract 1. Contract 1 is real and default (`main_menu.gd:81 selected_order = 1`, `:774`, `:1038`; cf. `mission_controller.gd:3557`).
- **Victim:** `game/src/ui/hud.gd:6647` — `int(GameState.active_contract_order) <= 1` returns `{applied:false}` before `bank_payout` (`:6656`), conflating the hub sentinel with real Contract 1. The intended hub case is already covered by the `state != "playing"` clause on the same line, and `reset_run_modes_for_hub` sets order=1 only *after* settling (`:6703`). Scene change/quit then frees the controller before `_finish_run` (`mission_controller.gd:6853-6878`, no order guard) can bank. Stashed haul (kept on capture) is lost; FTUE order 0 takes the same path.

### A4-05 (P1) — SlipPuddle overlap seed races physics pairing (deferred ≠ physics-frame) ✅
- **Trigger:** `slithersap_projectile.gd:136 host.add_child(puddle)` + `:139 setup()` from `_on_body_entered` (`:107`, mid physics flush); goo path `goo_pipe.gd:423-424` from DeviceLayer `_physics_process` (`device_layer.gd:620-638`).
- **Victim:** `game/src/interact/slip_puddle.gd:57 call_deferred("_seed_overlaps")` → `:65 get_overlapping_bodies()`. Deferred calls flush at end of the current *idle* iteration — for the slither path that is before the next physics step computes area↔body pairs. Per the authors' own premise (`:55-56`), a missed seed is permanent for stationary occupants: `_inside` (`:143-159`) stays empty, `_tick_bands` (`:285-334`) never applies knockdown/damage/slippery. Goo path likely escapes (spawned pre-flush). Fix direction: seed after `await physics_frame`. Sole `get_overlapping_bodies` site in `game/src`.

### A4-06 (P1) — Clue-toast hide lambda fires into freed HUD (token check is itself the freed access) ✅
- **Trigger:** clue pickup arms `show_clue_toast` → `_arm_clue_toast_hide` (`hud.gd:4075`, timer armed `:4081`), 5.5 s window; escape/den transition frees the mission scene incl. HUD inside the window.
- **Victim:** `hud.gd:4082` — lambda's *first* statement reads `_clue_toast_token` on captured `self`; the claimed-protective `is_inside_tree()` re-check runs only after that access (`:4084`). Lambda Callables are not auto-disconnected when captured `self` is freed (repo's own live-observed note `hud.gd:1736`); `SceneTreeTimer` outlives the mission scene.

### A4-07 (P1) — Lockpick completion passes freed `actor` into typed parameter (guard unreachable) ✅
- **Trigger:** timer lambdas capture `actor` (`swinging_door.gd:1078-1081`, `loot_container.gd:734-737`); minigame lambdas stored by HUD with a wider window (`swinging_door.gd:1064-1065`, `loot_container.gd:719-720` → `hud.gd:4120`, invoked `:6151`). Actor freed inside the 0.35–1.2 s timer window or during the minigame (e.g. co-op peer despawn `net_manager.gd:169/557`) while door/container + HUD survive.
- **Victim:** `swinging_door.gd:996` / `loot_container.gd:654` — parameter typed `actor: Node`; a freed captured `actor` fails argument conversion at the call site (`swinging_door.gd:1080`), so the body's own `is_instance_valid(actor)` guards (`:998`, `loot_container.gd:657`) never execute. Exact class documented live at `hud.gd:1736`; model fix exists in-tree (WeakRef-bound deferred, `hud.gd:1740-1744`).

### A4-08 (P1) — Unguarded double-launch queues two deferred scene changes
- **Trigger:** PLAY lambda `main_menu.gd:773-778` → `_launch()` (`:1037`, no re-entry flag — grep `_launching` empty); button stays live across the 3-frame `_show_preload_overlay` await (`:1005,:1008,:1013`). Also races autostart (`:250-255`) / tutorial (`:1030-1031`) funnelling into the same helper.
- **Victim:** `main_menu.gd:1016-1017` `get_tree().call_deferred("change_scene_to_file", …)` — deferred calls onto the `SceneTree` itself are never dropped on free. Two presses queue two scene changes; the second executes after the first replaced the scene, reloading/freeing the freshly loading mission. Also spawns duplicate root-level loading overlays (`:1004`) and post-change `start_loading` calls (`:1010`) from the stale coroutine. (L1's D4 covers the resume-on-freed side of the same chain: unguarded `loading.call` `:1006-1012`, `get_tree()` re-eval `:1008,:1013`.)

### A4-09 (P1) — bank proceeds when staging write fails; callers ignore `outbox_error` ✅
- **Trigger:** Write#1 (stage) fails (`save_system.gd:1905`) *and* Write#2 fails (`:1855`) — disk-full / `_load_failed` boot.
- **Victim:** `save_system.gd:1845-1846` captures `outbox_error` but never aborts; `:1849-1852` apply in memory only. Mission path only `push_error`s then shows the in-memory mirror (`mission_controller.gd:6879-6889`, `:6935-6936`); HUD path ignores both error fields, sets `_payout_applied=true` (`hud.gd:6656-6657`) and quits unconditionally (`:6683-6684`). Crash then = no pending on disk, no ledger on disk, payout gone, UI showed "banked". Single-failure variant is correct (Write#1 landed → next load settles, `:1841-1842,:1956`); the defect needs both writes failing. HUD-abandon→Den path (`hud.gd:6662-6666`) has no following write to rescue it.

### A4-10 (P1) — XP / contract row have no outbox: crash or write-failure after the money bank loses them permanently
- **Trigger:** process killed (or `write_save` fails) between bank Write#2 (`save_system.gd:1855`) and the XP write (`record_contract_complete` called `mission_controller.gd:6908-6914` → write `save_system.gd:1582`).
- **Victim:** `save_system.gd:1506-1510` (row) + `:1553` (XP) exist only in memory until `:1582`; `record_contract_complete` returns `void` (`:1469`), so the `:1582` result is unchecked. Pending was already cleared in the banked payload (`:1852`), so next load settles `"none"` (`:1919-1920`) — money kept, XP/row gone forever. Same shape on co-op client (`mission_controller.gd:396 → :422-428`).

### A4-11 (P1) — Corrupt-save flow preserves bytes but no restore path exists; second boot silently mints a fresh profile
- **Trigger:** unparseable/non-object `tat2_save.json` → `load_save` (`save_system.gd:1238-1247`) → `_report_load_failure` (`:1277-1295`) → `_quarantine_bad_save` (`:1302-1329`, rename `:1316`, copy-verify-remove fallback `:1320-1326`). Preserve side is correct: `_load_failed=true` (`:1279`) blocks all writes this boot (`:1343-1345`).
- **Victim/gap:** no production consumer restores the backup — `load_failed` is connected only in tests (`test_t02_save_integrity.gd:119`); `main_menu.gd:940-943` merely suppresses play-button updates. The `:181` comment promises "T05 renders it and offers the backup" — no such renderer exists in `game/src`. Boot 2: file quarantined away → fresh-profile branch (`:1213-1219`), flag false → first write mints a new profile at `save_path()`; the `.corrupt-*` progression is orphaned forever. Quarantine-failure variant (`:1322-1323 → ""`) leaves the original in place → every boot re-fails closed until manual intervention.

### A4-12 (P1) — Teardown RID/resource leaks pinned at maxima, no per-suite owner (errscan debt) ✅(via L4 log evidence)
- **Evidence:** `docs/reports/logs/final-parallel/run_tests.log:12013-12022` (2026-12-11 01:43, red run `fails=1`): post-SUMMARY `7 ObjectDB instances leaked`, `3 resources still in use`, `P11JoltShape3D` RID, `PagedAllocator` pages, 3 Dummy-renderer classes. Config: `build/qa/e2e_errscan_allowlist.txt:71-78` (maxima: material-null 3, save_system 5, resources 1, Pages 1, P11JoltShape3D 1, DummyMaterial/Shader/Mesh 1 each; sum 14 = ceiling `e2e_errscan.sh:134`). Companion: `final-parallel/e2e.log:44459-44461` (3× SceneCull RIDs, also in green `final/e2e.log:5071-5072`), `final/e2e_a2.log:272-274` (8 ObjectDB / 4 resources).
- **Attribution verdict:** the 5 save_system lines (log `:8708`, `:11602,:11626,:11638,:11650` — suite 49 + suite 92 negative tests) are provably intentional. The 6 teardown lines sit after `SUMMARY` with **no stack → no owning suite/scene attributable from logs**. The prior green log (`final/run_tests.log:2243`, 2026-12-09) has exactly the 5 intentional lines and zero teardown → the 6 classes are intermittent, pinned at observed max 1 each. Ratchet note's `--verbose` type breakdown (1 orphan Node, 2 ArrayMesh, 1 StandardMaterial3D, 1 BoxShape3D, 1 GDScript, 1 GDScriptNativeClass) and "clean standalone suites 177/181/182/248" claims are **not reproducible from on-disk logs** (no such logs; probe census contradicts "clean" generally — `probe_blackjack_race.log:82,84` 12 ObjectDB/4 resources, `probe_turret_tracking.log:70,72` 12/6, `test_vo_director.log:98,100` 20/10; only `probe_leak.log` clean). Existing census IDs BC-130/A09-04 (S2), BC-134 (S3).

### A4-13 (P1) — Main-menu `_bind_menu_env` + preload-overlay resume-on-freed chain (L1 D4/D6)
- **Trigger:** QA autostart can change scene while the 12-frame env-bind loop runs (anticipated in-code, `main_menu.gd:464-465`); second launch/autostart frees the menu `Control` during preload-overlay frames.
- **Victim:** `_menu_cam.environment = e` (`main_menu.gd:519`), `WeatherProfile.apply_environment(e, _menu_moon, …)` (`:500-501`) — guarded only by `==null` (`:474,:492`), never `is_instance_valid` (`_menu_cam` decl `:73`, created `:323-328`, no `is_instance_valid(_menu_cam)` anywhere). Tree side is correctly guarded (`:466,:472`). Whether a freed `Camera3D` compares `==null` in GDScript: **not verified** (no Godot run).

---

## P2

| ID | Finding | Trigger → Victim (file:line) |
|---|---|---|
| A4-14 | Headless lockpick auto-resolve: no post-await validity check | `hud.gd:4141-4146` `await create_timer(0.5)` → `:4145 if _lockpick_active` → `_finish_lockpick :6143` → `:6146 _lockpick_root.visible`, `:6153-6154 cb.call` (`cb` itself guarded/cleared `:6151-6154`). L1 D3 / L3 P1-7. |
| A4-15 | Turret muzzle-flash restore lambda touches freed turret via captured self | `security_turret.gd:1087-1090` (0.12 s window; checks `_spot` only). |
| A4-16 | Tree-bound VFX tweens outlive freed roots (error/kill spam, crash-safe) | `vfx_manager.gd:1535-1548` (`tree.create_tween()`), cf. `:156,:435,:1612`; node-bound correct exemplars `:858,:1837` (rationale `:769`). Adjacent timer `queue_free` `:1548` is a method Callable — safe. |
| A4-17 | Device power-source swap leaks old connection (dormant) | `security_beam.gd:270-274` (+ identical `security_turret.gd:528-529`, `pressure_plate.gd:197-198`, `noise_alarm.gd:70-71`, `alarm_eye.gd:344-345`, `ward_zone.gd:402-403`). `is_connected` guard blocks same-source dupes; previous source never disconnected on reassign. Sole caller wires once (`device_layer.gd:464-465`). |
| A4-18 | Baton VFX timers stack and cut each other short (cosmetic) | `guard_ai.gd:3220-3229` fresh 0.25 s timer per swing (`:899,:963`); first expiry hides VFX mid-second-swing. Method Callable auto-drops on free. |
| A4-19 | NetManager one-shot handshake has no retry guard (dormant, unreachable) | `net_manager.gd:138` second `join()` double-connects `CONNECT_ONE_SHOT`; no callers in `game/src`, parity gate refuses at `:130`. |
| A4-20 | Menu modals stack on rapid re-press | `main_menu.gd:910-913` (Settings), `:976-981` (Tutorial): fresh UI + connect per press, no single-instance guard. |
| A4-21 | Level-loader H-H05 relies on immediate registration; async path waits `process_frame` not `physics_frame` (fragile, no live caller) | Spawner `level_loader.gd:6141-6163`, `:9064-9098` → ray `:7788` via `:7807-7808`, spill `:8033`. Sync order `:9872→9880→9884` zero awaits (proven from idle by suite 171, `test_loader_wave2.gd:360,372,375`); async `:10013/:10052→:10094` with only `process_frame` awaits (`:10027,:10062`). GC glass built after plan (`:9896`) — visual spill only. |
| A4-22 | NavAgent: create + target + path query in one call; fallback lacks blocked-guard | `nav_steering.gd:145-152` create, `:175` target, `:177 get_next_path_position()`; fallback `:180-185` returns `_straight(target)` without the `straight_blocked` guard of the no-map branch (`:164-166`). One-frame wall-press after spawn (`guard_ai.gd:1936`); self-heals. |
| A4-23 | Door nav-links added with no post-add sync await | `nav_runtime.gd:359-369 add_child(link)`; caller `mission_controller.gd:6016` returns into guard spawn `:1387` same stack. First paths (nav on) may route through closed door ≤1 sync cycle; `move_and_slide` prevents tunneling. |
| A4-24 | Ward/vine immediate collision toggles (inconsistent with deferred in-tree pattern; safe from current callers) | `ward_zone.gd:512` layer set, `:515 monitoring=` (callers `:425,:494,:414`); `vine_lock.gd:215,:230`. Correct pattern: `vault_door.gd:301-303`, `swinging_door.gd:594-602` (latch-guarded `set_deferred`). |
| A4-25 | RigidBody teleport-after-add_child bundle (safe today, fragile pattern) | `thrown_bottle.gd:68-69` (idle input caller `thief_character.gd:1820`); `security_turret.gd:1064-1065` (physics tick); `thief_character.gd:4714+4722` drop teleport+impulse same stack. Guarded exemplars: `smoke_projectile.gd:89-95`, `slithersap_projectile.gd:97-103`. No same-stack query victim. |
| A4-26 | HUD-abandon vs `_finish_run` same-frame interleave: money once, but contract/XP credited for abandoned run | Trigger `hud.gd:6649-6659` banks capture (HUD `_payout_applied :6657`), scene change deferred (`:6666`); queued escape fires `_finish_run` same frame — controller `_payout_applied` false (`mission_controller.gd:6874`), `bank_payout` returns `duplicate` via ledger (`save_system.gd:1819`) but `applied` unchecked (`:6878-6889`), `record_contract_complete` still runs (`:6908-6914`). Money exactly-once holds (shared `loot_run_id` `hud.gd:6654`, `mission_controller.gd:6872`). |
| A4-27 | Save/load latent cluster: (a) public `load_save()` re-entry resets `_load_failed` before read (`save_system.gd:1210`) → fresh mint over quarantined profile; healthy re-load merges into live data w/o defaults reset (`:548-549,:560-602`) — sole production call `_ready:256`, latent. (b) No multi-instance lock: fixed paths (`:8-9`), shared tmp (`:238-239`), last-writer-wins whole-profile rename (`:1409-1411`, no CAS) — tmp clobber itself fail-safe (`:1393-1404`). (c) Ledger eviction replay after 128 banks (`:29,:763-771,:712-713`) — documented accepted risk (`:22-28`). (d) Hand-edited/host-crafted `pending_payout.money_taken` uncapped (`:632-633` maxi-only → `:1849`; net shape-only validation `net_manager.gd:354-365`). (e) Unchecked `write_save()` at mutation sites (`purchase_item` region `:2038ff`, `settings_ui.gd:507,760,833,1274`, `wardrobe_ui.gd:1919`, `den_decoration_pedestal.gd:73`, `input_rebinder.gd:100-101`, `mobile_profile.gd:137-138`) — session-only changes reported as saved on `_load_failed` boots. |

Also noted (P2, mantle): `thief_character.gd:2537,:2549` per-tick teleports without slide, stale `is_on_floor()` throughout; mitigated by upfront validation (`:3595,:3607-3623`). Safety-floor slab/snap same-stack (`mission_controller.gd:4394-4402` called `:1346` before `_spawn_player :1350`; snap `:4934` may land on slab or miss pre-registration) — gravity+slide recovers. Civilian pre-sync nav snap fail-open documented/bounded (`civilian_npc.gd:195,:807-816`).

---

## Correct patterns (verified negatives — do not regress)

- **Await guards:** `level_loader.gd:9981/10027/10062/10123` staged re-checks; `mission_controller.gd:1241,1260-1262` + `:1383`; `loading_screen.gd:140,167`; `hud.gd:3709-3712,:3733-3736`; `audio_manager.gd:2362` (token+scene, autoload), `:2885` (captured-tree+scene identity; partial re shutdown).
- **Deferred benign-or-intended:** all self `call_deferred` callees re-guard or are idempotent (`tool_preview.gd:124`→`:145-148`, `wardrobe_ui.gd:1331/1489`→`:1491+`, `main_menu.gd:433`→`:463-473`); `set_deferred` physics-flush latches (`vault_door.gd:301-303`, `swinging_door.gd:588-602`, `slip_puddle.gd:94`). Sole ordering hazard = A4-08.
- **Connections:** `is_connected` guards + `_exit_tree` disconnects (`hud.gd:1855-1888`, devices ×6, `mission_controller.gd:309-334,1247,1258-1259`, `audio_manager.gd:902,914-919,2266-2267`, `loading_screen.gd:161-162`, `npc_clue_actor.gd:160`, `slip_puddle.gd:122,158`); token/scene-cancellable timer lambdas on autoloads (`audio_manager.gd:2354-2364,2881-2887,3121-3130`); WeakRef-bound deferred model (`hud.gd:1740-1744`).
- **Physics:** no `PhysicsServer3D` body/shape creation in `game/src`; body registration synchronous on tree-enter from unlocked contexts (suite-171 sync leg `test_loader_wave2.gd:360,372,375`); configure-before-`add_child` everywhere (player `mission_controller.gd:4479-4681`, guards `:5286-5329`, civilians `:6518-6522`, gates `:6354-6388`); spawn-grounding rays mask-1 bodies-only, layer-disjoint from spawns (`mission_controller.gd:5030`); NavRuntime baked path awaits physics frames + `map_force_update` (`nav_runtime.gd:229-236`); analytic device triggers have no Area-pairing dependency (`security_beam.gd:349-361`, `pressure_plate.gd:285-289`, `ward_zone.gd:598-606`); **no `Timer` nodes exist** — all timers are `SceneTreeTimer`s, method-Callable ones auto-drop on free.
- **Save/load core (sound):** atomic tmp→flush→readback→parse→rename (`save_system.gd:1348-1416`), scratch removed on every failure; kill mid-write leaves old save + orphan tmp, never half save. **No thread/deferred/async in the save path**; no `_exit_tree` save needed (WM-close settles synchronously `hud.gd:4900-4904→6681-6684`). Load snapshot coherent (autoload order `project.godot:15-20`, `SaveSystem._ready:254-258` synchronous before any mission/async load). Exactly-once money: blank-id reject (`:1800-1812`), ledger-before-staging (`:1817-1829`), stage→apply→clear one payload (`:1845-1855`), settle clears dup/blank (`:1914-1955`), ledger anchor only from applied `last_match` (`:747-751`). Free-play banks haul+reward (KF104, `save_system.gd:1830-1840`); Original = gross-ever-collected (`loot_inventory.gd:501-507`). Co-op exactly-once (host banks+broadcasts `mission_controller.gd:6940-6943`, client once `:389-396`). All defects are *loss* windows or ignored write failures — no double-pay path found.

## Method / coverage notes

- L1: 40 textual `await` matches = 31 executable sites (9 comment mentions) across 8 files; full per-site table in leaf return. L3 swept 13 `call_deferred`, 7 `set_deferred`, 173 `.connect(`, all timer/tween sites.
- L4: brief's "11 ERROR = 5 intentional + 6 teardown" **numerically verified** on `final-parallel/run_tests.log` but that log is a **red** run (`fails=1`, errscan FAIL on missing `SUMMARY: fails=0` — `final-parallel/e2e_errscan.log:5-8`); the ratchet basis `measured_on=c9442f18` green log has been overwritten. 5 intentional lines attributable (suite 49 `run_tests.gd:6582` via `save_system.gd:1289←1246`; suite 92 `test_t02_save_integrity.gd:123,164`); 6 teardown lines unattributable (post-SUMMARY, no stack).
- L2: A4-03 is a pure code-path proof (no seed exists to race). A4-05 depends on Godot deferred-flush vs physics-step ordering — needs a stationary-occupant probe to confirm live.
- **Not verified live (no Godot run per task constraints):** all runtime resume/flush semantics; L4 `--verbose` ObjectDB breakdown and "clean standalone suites" claims (absent logs); `==null` on freed `Camera3D` (A4-13); lambda-on-freed toast behavior (A4-06, inferred from `hud.gd:1736` live note + engine semantics).
- **BLOCKER:** audited tree is dirty/moving (HEAD `4acab3c22` ≠ brief `aee166a0`; sibling lanes editing `game_state.gd`, devices, interact, probes) — line numbers for those files may drift before merge; re-verify at integration.
