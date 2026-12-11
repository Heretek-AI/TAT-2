# Verification — Coop + Races (V3, independent fresh verifier)

- **Verifier:** FRESH VERIFIER V3 (coop+races). Authored NONE of the audited files.
- **Tree:** `<repo>` at HEAD `7497e52f` (audits were written at
  `4acab3c2`; working tree dirty — sibling lanes' files preserved untouched, no
  Godot run made, so line numbers below are current-HEAD reads and may differ by
  a few lines from the audits' citations).
- **Method:** read every cited path myself; independent greps (RPC census, await
  census, teardown recount). Verdicts: **CONFIRMED** = static code/log evidence
  re-derived; **REFUTED** = claim contradicted; **UNPROVEN** = runtime semantics
  no static read can settle (no suite run — static proof preferred per brief).

## Independent recounts (raw grep evidence)

| Census | Audit claim | My recount | Verdict |
|---|---|---|---|
| Port `@rpc` in `game/src` | 5, all `net_manager.gd` | 5 (`net_manager.gd:238,265,287,353,370`), no other file | CONFIRMED |
| UE RPC decls `void Client*\|Server*\|Multicast*` in `TAT.hpp` | 44 total (Server≈16, Client≈26, Multicast 2) | **44 total = 20 Client + 22 Server + 2 Multicast** | Total CONFIRMED; **split REFUTED** (audit's ≈16/≈26 is wrong; exact list re-derived: e.g. 9 `ClientToastBroadcast_*`, 3 `ServerDropItem*`) |
| `_OnRep_` handlers | "60+" | 98 `void _OnRep_` lines, 88 unique names | CONFIRMED (as lower bound) |
| `await` textual in `game/src` | 40 textual = 31 executable, 8 files | `grep -rn await` = **41** lines; 31 non-comment executable sites (next table), 8 files | Executable 31/8 CONFIRMED; textual off-by-one (40 vs 41, pattern-dependent) — immaterial |
| Teardown `ERROR` lines `final-parallel/run_tests.log` | 11 = 5 intentional + 6 teardown | **11 exactly**: 5×`[save_system] … unusable` (:8708,11602,11626,11638,11650) + 6 teardown (:12015 resources, :12017 Pages, :12019 P11JoltShape3D, :12020 DummyMaterial, :12021 DummyShader, :12022 DummyMesh×2-RID-in-one-line); plus separate `WARNING: 7 ObjectDB instances leaked` (not an ERROR) after `SUMMARY: fails=1` (:12012) — log is red as audited | CONFIRMED |
| Prior green `final/run_tests.log` | exactly 5, zero teardown | 5 `ERROR` lines, all `[save_system]` (lines 1175,2182,2206,2218,2230) | CONFIRMED |

## Await census — my classification (31 executable sites, 8 files)

Guarded (post-await validity re-check before use): `level_loader.gd:9981,10027,10062,10123`
(`_async_parent_alive` re-checks, e.g. :9984ff "parent may be freed while this frame
is awaited"), `mission_controller.gd:1234` (`is_instance_valid(self)` + aborted check),
`loading_screen.gd:166` (`is_instance_valid(self)` re-check :167), `hud.gd:3710,3734`
(`is_inside_tree()` re-check), `audio_manager.gd:2362,2885` (token/scene-identity),
`mission_controller.gd:1382` (caller; `is_inside_tree()` after), `mission_controller.gd:6011`
(caller-side check :6012; callee itself unguarded → A4-02).
Unguarded: `nav_runtime.gd:229` (A4-02), `review_mode.gd:138,162` (A4-01; :214-403
capture-loop sites same dev-tool class), `hud.gd:4144` (A4-14), `main_menu.gd:1005,1008,1013`
(preload chain) + post-await `get_tree()` at :1030/1049→`_change_to_mission_deferred`,
`main_menu.gd:471` loop partially guarded (`is_inside_tree` per-iteration; post-loop only
`== null` → A4-13), `main_menu.gd:250` autostart await (same chain).

---

## B4 verdicts (audit2_coop.md)

### B4-01 — CONFIRMED (port legs + pin); UE leg CONFIRMED STILL_UNVERIFIED
- Client settle: `net_manager.gd:111` `server_disconnected.connect(_on_server_disconnected_reset)`
  → `:162 server_disconnected.emit()`; `mission_controller.gd:332-334` wiring →
  `_on_coop_connection_lost` :345-349 guard `_payout_applied or state != "playing"` → `_finish_run("capture")`.
- Host despawn-only: `net_manager.gd:554-561` frees visual, erases `_last_remote_state_msec/
  _last_known_pos/_last_world_event_msec`, does **not** erase `_last_run_request_msec`
  (erased only in `disconnect_net:174`), no settle/signal. `mission_controller` has no
  `peer_disconnected` consumer (grep: only comment :344).
- Pin live: `test_cycle3_hud_cluster.gd:302-309` host despawn asserts no settle, `state=="playing"`.
- **STILL_UNVERIFIED self-confirmation (grep):** `TAT.hpp` has only declarations —
  `AuthorityOnEarlyDisconnect():4642`, `_AuthorityOnPlayerControllerRemoved(...):5086`,
  `ReturnToThievesDen(...):9866`, `ClientReturnToThievesDen:5534` — no bodies anywhere in
  `CXXHeaderDump/TAT.hpp`. The unverified status itself is CONFIRMED.

### B4-02 — CONFIRMED (port-internal defect); native money leg UNPROVEN (correctly STILL_UNVERIFIED)
`hud.gd:6648-6663` `_settle_run_for_exit` builds capture payout with explicit
`match_id = GameState.loot_run_id` (:6658) and calls `SaveSystem.bank_payout` locally
(:6660) — sole `NetManager` reference in `hud.gd` is `disconnect_net` (:6687); zero
`request_run_resolved` routing. `_pause_return_to_den` :6666-6670 unconditional;
`_quit_to_desktop` :6685-6688 and WM-close :4901-4904 settle-then-quit locally.
Contrast legs verified: client escape/timeout/collapse route via
`NetManager.request_run_resolved` (`mission_controller.gd:6833,7017,7496` — current lines).
Per-process `match_id` mint verified `game_state.gd:399-404` (`map-unix-serial-token8hex`).
`_on_extracted` bypass verified: `mission_controller.gd` ~:7022 `func _on_extracted() ->
_finish_run("escape")` with no `is_client()` guard (audit cited :7002-7004; drifted).

### B4-03 — CONFIRMED (surface census); split corrected; per-prop scope UNPROVEN
Port: 5 `@rpc` (recount above); `sync_player_state` caller `thief_character.gd:2398`
confirmed; world-event allowlist `["interact","collect","open","close","trigger"]`
(`net_manager.gd:60`) but consumer `_on_world_event_applied` filters to open/close +
`swinging_doors` only — CONFIRMED. UE: 44 declarations (20/22/2 recount), named examples
re-grepped at audit's lines (`ClientStashMatchData:5533`, `ServerBegin/EndTempSpectating:5517-5518`,
`ServerUseItem:10369`, `MulticastOnQuestLootChanged:4625`). `FMatchPersistentData:85-113`
has `MoneyTaken/CompletionState` but no score/match_id field — CONFIRMED. Per-prop
replication scope: UNPROVEN (JSON carries counts only) — STILL_UNVERIFIED correctly kept.

### B4-04 — CONFIRMED
`net_manager.gd:74 MAX_PAYOUT_JSON_LEN = 8192`; `broadcast_run_resolved:342-343` silent
`return false` over-cap (no log/counter on send side); caller
`mission_controller.gd:6945` ignores the return (`NetManager.broadcast_run_resolved(outcome,
GameState.last_payout)` inside `_finish_run`, gated `is_host()` :6943-6944).

### B4-05 — CONFIRMED
`host():116-125` / `join():128-139` raw ENet behind `ParityGovernance.coop_transport_allowed()`;
grep `\.host\(|\.join\(` in `game/src` → only `String.join` noise, zero production callers.
`contract_table_ui.gd:255-261` Host/Join/IP row removed ("must not be re-added here as IP
chrome"). `coop_provenance.json` lists authored lobby/session assets + local-only/not-modelled
sets as audited. `_on_peer_connected_spawn:545-551` no-op stub — no late-join path CONFIRMED.
GOALS offline-SP non-goal present (`GOALS.md` Explicit Non-Goals, ~:116).

### B4-06 — CONFIRMED (all four siblings; C3-01 fix verified live)
Fixed leg: blank-`match_id` reject `save_system.gd:1800-1812` (counted
`_blank_match_id_rejects`), HUD fabrication gate `if str(payout.get("match_id","")) != ""`
(`hud.gd` ~:3614). Siblings: (1) per-process mint → cross-process second-record risk
(`game_state.gd:399-404`, client banks host record verbatim `_on_coop_run_resolved:389-396`);
(2) fallback `mission|map|elapsed|serial`, `static _match_id_fallback_serial = 0`
(`loot_inventory.gd:66,555-562`); (3) 128-entry ledger `APPLIED_MATCH_LEDGER_CAP:29` +
`pop_front` eviction (:767); (4) stale paint — `show_result` reads
`SaveSystem.get_last_match()` (`hud.gd:3597`, `save_system.gd:1966-1967`) not the just-banked
payout. UE struct has no match_id (B4-03) — mechanism port-invented, CONFIRMED.

### B4-07 — CONFIRMED
`escape_gate.gd:286-338`: `begin_spectate` gated on `allies_remain()` (:292-300),
`cycle_spectate` advances `spectate_index` modulo count (:320-324) with in-code
STILL_UNVERIFIED rider (:315-319). Consumers re-grepped: `mission_controller.gd:6972-6994`
(begin/query wrappers), `hud.gd:577,3677,3697,3748,3770,4625,4629,4784,4788` — index is
written/returned/cycled, **never read as a camera target**; no camera bind exists.
RemotePeer visuals pose-only (`net_manager.gd:383-388` position/yaw/Y-scale). Authored
spectate semantics UNPROVEN — correctly STILL_UNVERIFIED.

### B4-08 — CONFIRMED (port legs); migration semantics UNPROVEN (correctly STILL_UNVERIFIED)
`_on_connection_failed_reset:149-152` warn + `is_coop=false` only; grep `connection_failed`
in `mission_controller.gd` = 0 consumers (wires only world_event/run_requested/run_resolved/
server_disconnected :319-334). Test pin covers pre-run only
(`test_cycle3_hud_cluster.gd:296-301`, `state="menu"`). `is_client()` requires `is_coop`
(:199) → post-failure fall-through to local `_finish_run` CONFIRMED by reading. `migrat`
grep in net/hud/mission = 0 hits. Client-escape-to-dead-peer race window (:6833) present as audited.

### B4-09 — CONFIRMED
Every cited silent return re-read verbatim: `request_world_event:242-243,257-258`,
`apply_world_event:273-279`, `request_run_resolved:291-292,311-312`,
`broadcast_player_state:212-218`, `sync_player_state:373-381`, `broadcast_run_resolved:337-343`.
Only counters: `run_resolved_reject_count` (:321,325,358,362), `world_event_reject_count` (~:496).
Fire-and-forget client RPC :300-304 CONFIRMED.

### B4-10 — CONFIRMED as stated; authored semantics UNPROVEN
Port authority = ENet peer id (`is_host/is_client :194-199`); sole consumers
`_on_coop_run_request:370`, client routing :6833/7017/7496, broadcast gate :6940-6945.
Authored mission-owner surface re-grepped: `_missionOwnerPlayerState` delegate :5036,
`_tatPlayerStates:5041`, `IsMissionOwner:5058`, `GetMissionOwnerPlayerState:5069`,
`_OnRep_MissionOwner:5081`. No mission-owner concept in port (grep 0). UNPROVEN correctly kept.

---

## A4 verdicts (audit_races.md) — L1–L5 legs mapped

### A4-01 (P0-cand) — CONFIRMED pattern; crash severity UNPROVEN (no run)
`review_mode.gd:94 call_deferred("_load_world")` → `:138 await process_frame` →
`:162 await loader.call("load_sublevels_async",…)` → aborted branch `:173 _loading=false`
(self, no validity check), valid branch `:175 container.get_child_count()`, `:176
Tagger.apply_tags(container)`, `:180 collect_stats(_world_root)`, `:197→253-259
add_child(_camera)`. Esc quit `:323-324 get_tree().quit()`. Loader side correctly aborts
(`level_loader.gd:9984` re-checks) — caller never checks, unlike
`mission_controller.gd:1241`. Longest unguarded await CONFIRMED by census.

### A4-02 (P0-cand) — CONFIRMED pattern (lead's "P1 in practice" concurred)
`nav_runtime.gd:229-242 wait_ready` loop: per-iteration `_ready_frames` write (:230),
`NavigationServer3D` queries on captured `map_rid` (:231-236), `_ready_ms/_state` writes
(:238-242), `get_tree().physics_frame` re-eval (:229) — no self/token check (grep confirms
`is_instance_valid` exists elsewhere in file, absent in loop). Caller check
`mission_controller.gd:6012` protects caller only. Teardown path exists:
`_exit_tree:7505 → _clear_nav_runtime:6028 → queue_free`. Gated off by default
(`_start_nav_runtime:5997 is_enabled()`).

### A4-03 — CONFIRMED (pure static proof)
`escape_gate.gd:225-244 activate()` sets flags/visuals/`set_process(true)` only — no overlap
seed/re-check. `_on_body_entered:361-362` discards while `not is_available()`; `_process:341-346`
handles expiry only. Callers: `_start_endgame` path + spawn-time activation
`mission_controller.gd:6394-6395` (add_child :6388). Stationary-occupant stranding follows.

### A4-04 — CONFIRMED
`hud.gd:6651` `active_contract_order <= 1` → `{applied:false}` before `bank_payout` (:6660);
Contract 1 default verified `main_menu.gd:81 selected_order = 1` (+:774). Hub sentinel set only
after settle via `reset_run_modes_for_hub` (`hud.gd:6707`, called :6669). `_finish_run` has no
order guard (read :6853ff) — loss window as audited. (FTUE order-0 same path: `_start_tutorial_mission`
sets order 0, `main_menu.gd:1030` chain.)

### A4-05 — CONFIRMED pattern; live flush ordering UNPROVEN (audit agrees — probe owed)
`slip_puddle.gd:57 call_deferred("_seed_overlaps")` → `:65 get_overlapping_bodies()` —
sole such call in `game/src` (grep = 1 site). Triggers verified: slithersap
`host.add_child(puddle)` (`slithersap_projectile.gd:136`, from `_on_body_entered:107`,
mid-physics) + `setup()`; goo path `goo_pipe.gd:419`. `_tick_bands:285ff` iterates `_inside`
only (:286) — missed seed = permanent for stationary occupants, per premise :55-56.

### A4-06 — CONFIRMED pattern; freed-self access UNPROVEN live (inferred, as audited)
`hud.gd:4075-4089`: lambda first statement `if token != _clue_toast_token` reads captured
`self` before the `is_inside_tree()` re-check. Repo's own live note + WeakRef model at
`hud.gd:1736-1744` CONFIRMED present.

### A4-07 — CONFIRMED pattern; conversion-failure UNPROVEN live
Typed params `swinging_door.gd:996 func _on_lockpick_finished(success, actor: Node)`,
`loot_container.gd:654` same; body guards (`:998`, `:657`) unreachable if freed-arg
conversion rejects first. Timer captures `actor` (:1078-1081) + HUD minigame lambdas
(wider window). Model fix `hud.gd:1740-1744` verified.

### A4-08 — CONFIRMED pattern; double-landing UNPROVEN live
`main_menu.gd _launch:1037ff` no re-entry flag (grep `_launching` = 0); awaits
:1005/:1008/:1013 unguarded; `_change_to_mission_deferred:1016-1017`
`get_tree().call_deferred("change_scene_to_file",…)` onto SceneTree itself. Autostart/tutorial
funnels (:250, :1030) verified present.

### A4-09 — CONFIRMED (conditional both-writes-fail defect)
`save_system.gd:1846` captures `outbox_error`, never aborts; apply-in-memory :1849-1852;
Write#2 :1855. Mission path only `push_error` on `!persisted` then shows in-memory mirror
(`mission_controller.gd:6879-6889`); HUD path ignores result fields, sets
`_payout_applied=true` (`hud.gd:6661`), quits (`:6688`). Single-failure rescue leg verified
(staged record settles next load).

### A4-10 — CONFIRMED (static loss window)
`record_contract_complete` returns `void` (`save_system.gd:1469-1475`); contract row
:1506-1510 + XP :1553 in-memory until unchecked `write_save()` (:1582, result discarded);
pending already cleared in banked payload (:1852). Co-op client same shape
(`mission_controller.gd:389-396`).

### A4-11 — CONFIRMED
`load_failed` emitted `save_system.gd:1295`; production consumers re-grepped: only
`main_menu.gd:942` (`_load_failed` suppresses play-button updates) — no restore renderer.
`_load_failed=true:1279` blocks writes (`:1343-1345`); `load_save:1210` resets flag before
read → boot-2 fresh mint over quarantined profile as audited.

### A4-12 — CONFIRMED (recount above)
11 ERROR = 5 intentional + 6 teardown; post-`SUMMARY` teardown lines carry no stack →
unattributable CONFIRMED. Allowlist maxima re-read (`e2e_errscan_allowlist.txt` run_tests
rows: material-null 3, save 5, resources 1, Pages 1, P11 1, DummyMaterial/Shader/Mesh 1
each = 14). Ratchet-note `--verbose` breakdown + "clean standalone suites" claims:
UNPROVEN (no such logs on disk; audit correctly flags).

### A4-13 — CONFIRMED pattern; `==null`-on-freed UNPROVEN (as audited)
`main_menu.gd:464-519 _bind_menu_env`: loop guarded `is_inside_tree()` (:466,:472,
anticipates QA-autostart scene change :464-465); post-loop only `if _menu_cam == null`
(:474) before `_menu_cam.environment = e` (:519) and `WeatherProfile.apply_environment(e,
_menu_moon,…)` (:500-501). `is_instance_valid(_menu_cam)` grep = 0 hits (mine). Freed-Camera
`==null` semantics UNPROVEN — correctly flagged.

### A4-14..A4-27 (P2) — CONFIRMED pattern each (static); live severity UNPROVEN where noted
- **A4-14 CONFIRMED:** `hud.gd:4144 await create_timer(0.5)` → `:4145 if _lockpick_active` →
  `_finish_lockpick:6143` (null-guards `_lockpick_root:6146`, cb cleared/guarded :6151-6154;
  risk is self-resume, as audited).
- **A4-15 CONFIRMED:** `security_turret.gd:1087-1090` lambda checks `_spot` only; captured-self
  read precedes — same class as A4-06.
- **A4-16 CONFIRMED:** `vfx_manager.gd:1538ff tree.create_tween()` on captured `spot/cone_mat`;
  `root.queue_free` method Callable safe (:1548).
- **A4-17 CONFIRMED:** `security_beam.gd:270-274 set_power_source` connects new source, never
  disconnects previous (`is_connected` guard only blocks same-source dupes); same shape in
  turret/plate/alarm/eye/ward (grep: 8 `set_power_source` defs); sole caller
  `device_layer.gd:464-465` wires once.
- **A4-18 CONFIRMED:** `guard_ai.gd:3220-3229` fresh 0.25s `SceneTreeTimer` per swing,
  method Callable auto-drops (cosmetic overlap as audited).
- **A4-19 CONFIRMED dormant:** `net_manager.gd:138 CONNECT_ONE_SHOT`; parity gate refuses
  (:130ish); zero prod callers (B4-05).
- **A4-20 CONFIRMED:** `main_menu.gd:904 _on_settings_pressed` / `:971 _on_tutorial_pressed`
  fresh UI + connect per press, no single-instance guard seen.
- **A4-21 CONFIRMED-static / live UNPROVEN:** `level_loader.gd` awaits are `process_frame`
  only (4 sites, grep; zero `physics_frame`); sync-order/suite-171 claims not re-run.
- **A4-22 CONFIRMED:** `nav_steering.gd:145-152` agent create, `:175` target, `:177
  get_next_path_position()`; fallback `:185 return _straight(target)` lacks the
  `straight_blocked` guard of the no-map branch (:164-166).
- **A4-23 CONFIRMED-static:** `nav_runtime.gd:359-369 add_child(link)`; caller
  `mission_controller.gd:6016` proceeds same-stack into guard spawn — ≤1-cycle stale-door
  routing possible (live effect UNPROVEN).
- **A4-24 CONFIRMED:** `ward_zone.gd:512,515` immediate `collision_layer`/`monitoring=` sets
  in `_sync_state`; `vine_lock` same; deferred exemplars `vault_door.gd:301-303` verified.
- **A4-25 CONFIRMED-static:** `thrown_bottle.gd:68-69 add_child` then teleport+impulse
  same-stack (idle caller); guarded exemplars exist as cited. No same-stack query victim found.
- **A4-26 CONFIRMED:** HUD banks first (`hud.gd:6660-6661`), scene change deferred (:6670);
  `_finish_run` money-once via shared `loot_run_id` but `record_contract_complete` still runs
  on escape (:6908-6914) without checking `bank_result.applied` — XP/row credited for an
  abandoned run, money exactly-once. As audited.
- **A4-27 CONFIRMED-static cluster:** (a) `load_save:1210` resets `_load_failed` pre-read;
  (d) `money_taken` `maxi`-only :632-633 (uncapped hand-edited/host-crafted leg);
  (e) unchecked `write_save()` at `settings_ui.gd:507,760,833,1274`, `wardrobe_ui.gd:1919`
  (grep-verified). (b)/(c) ledger/no-lock legs consistent with reads (cap :29, pop_front :767).

### Correct-patterns section — spot-CONFIRMED
`level_loader` staged re-checks; `mission_controller.gd:1241` post-await guard +
`:1383 is_inside_tree`; `loading_screen.gd:167`; `hud.gd:3710/3734`; `audio_manager`
token/scene guards; WeakRef model `hud.gd:1740-1744`. Grep spots: zero
`PhysicsServer3D.body_create/shape_create` and zero `Timer.new`/`extends Timer` in
`game/src`. No P0 money double-apply path found in `_finish_run`/`bank_payout` reads —
exactly-once core (blank-reject :1800, ledger-before-stage :1819ff, stage→apply→clear
:1845-1855) CONFIRMED.

## Summary

| Family | CONFIRMED | REFUTED | UNPROVEN legs |
|---|---|---|---|
| B4-01…10 | B4-01*, 02*, 03*, 04, 05, 06, 07, 08*, 09, 10* (* = UE-semantics leg correctly STILL_UNVERIFIED; B4-01 unverified-status itself grep-confirmed) | B4-03 header split (≈16/≈26 → exact 22 Server / 20 Client / 2 Multicast; total 44 stands) | all native-body legs (Ghidra closer owed) |
| A4-01…27 | A4-01*…A4-27 pattern-level (* = runtime crash/flush severity UNPROVEN without a probe, as the audit itself states) | none | A4-01/02/05/06/07/08/12/13/21/23 live effects |
| L1 census | 31 executable / 8 files | textual 40 vs my 41 (immaterial) | — |
| L4 teardown | 11 = 5+6 recount exact; green-log comparison exact | — | `--verbose` breakdown claims |

No finding required a runtime leg to confirm or refute at pattern level; every
runtime-severity claim in both audits is honestly marked inferred/unverified there,
and stays UNPROVEN here (no Godot run made — static proof only). One numeric
correction owed to `audit2_coop.md` header (RPC split), one immaterial textual
count in `audit_races.md` (await 40→41 by `grep await`).
