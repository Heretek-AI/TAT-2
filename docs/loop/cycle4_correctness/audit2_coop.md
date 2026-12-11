# Audit2 Co-op / Networking — B4 (Depth-1 fleet lead)

Scope: `net_manager.gd` (641 lines), session/match lifecycle (`mission_controller`,
`hud`, `escape_gate`, `save_system`), replication/RPC paths. Read-only; no Godot
run. HEAD `4acab3c2`. Ground truth: `tools/ue4ss/output/CXXHeaderDump/TAT.hpp`,
`extracted/json/Core/BP_TATGameInstance.json`, `GOALS.md:116`,
`game/data/expansion/coop_provenance.json`.

Port RPC census (`game/src`, sole `@rpc` site is `net_manager.gd`): exactly
**5 @rpc functions** — `request_world_event` (:238), `apply_world_event`
(:265), `request_run_resolved` (:287), `apply_run_resolved` (:353),
`sync_player_state` (:370) — plus non-RPC broadcast/send wrappers. No other
file declares `@rpc`; `thief_character.gd:2392-2403` only calls
`broadcast_player_state`. Silent no-op returns are pervasive and counted below,
not logged beyond `run_resolved_reject_count` / `world_event_*_count`.

UE authored replication surface (declarations, TAT.hpp): **44** `void
Client*|Server*|Multicast*` methods found by grep (`Server*` ≈16, `Client*`
≈26, `Multicast*` 2), e.g. `ClientStashMatchData:5533`,
`ClientReturnToThievesDen:5534`, `ClientNotifyAnotherPlayerEscaped:5536`,
`ClientJoinOnlineSession:5537`, `ClientFinishEscaping:5538`,
`ServerBeginTempSpectating/ServerEndTempSpectating:5517-5518`,
`ServerUseItem/ServerDropItem*:10369-10373`, `ServerInitiateTravel*:13414-13415`;
60+ `_OnRep_*` handlers (`_OnRep_MatchPhase:5083`, `_OnRep_MatchSettings:5082`,
`_OnRep_MissionOwner:5081`, `_OnRep_ThiefVisionIndicators:5543`,
`_OnRep_RespawnPoint:5544`, `_OnRep_OpenState:4951`, toggle `_OnRep_State:5792`,
…); class `ATATGameState:5028-5088` phase/timer only. JSON CDO replication
counts are prop-only (`NumReplicatedProperties` 1–3); no per-property list for
`BP_TATPlayerCharacter/State/GameState` — see B4-05.

---

## B4-01 (P1) Client host-loss settle vs host despawn-only divergence — asymmetry stands, now pinned

- Client leg (settles): `net_manager.gd:111,158-162` wires
  `multiplayer.server_disconnected` → `_on_server_disconnected_reset` →
  `server_disconnected.emit()`; `mission_controller.gd:332-334` connects it to
  `_on_coop_connection_lost`, which settles once as `capture` via `_finish_run`
  (`:345-349`, guard `:346` `_payout_applied or state != "playing"`).
- Host leg (despawn-only): `net_manager.gd:554-561`
  `_on_peer_disconnected_despawn` only frees `remote_visuals[id]` and erases
  `_last_remote_state_msec/_last_known_pos/_last_world_event_msec` — it does
  **not** erase `_last_run_request_msec` (leak, bounded by 2-peer), does not
  settle, does not emit any gameplay signal. `mission_controller` connects no
  `peer_disconnected` consumer (grep: only comment at `:344`).
- Test pin (`test_cycle3_hud_cluster.gd:302-309`): host `_on_peer_disconnected_despawn(2)`
  asserts no local settle, state stays `playing` — the divergence is now an
  explicit port contract, not an accident.
- UE both-sides: `ATATGameState::_AuthorityOnPlayerControllerRemoved`
  (`TAT.hpp:5086`) and `ATATCharacter::AuthorityOnEarlyDisconnect`
  (`TAT.hpp:4642`; BP override `BP_Player_Base.hpp:163`) are **declarations
  only** — bodies absent from CXXHeaderDump. Port's client-settle/host-despawn
  split has no authored counterpart verifiable in dump. **STILL_UNVERIFIED.**
  Closer: Ghidra decompile of `UTATGameInstance::ReturnToThievesDen`
  (`TAT.hpp:9866`), `ATATCharacter::AuthorityOnEarlyDisconnect` (`:4642`),
  `ATATGameState::_AuthorityOnPlayerControllerRemoved` (`:5086`); exact
  question (cycle3_hud_payout.md C3-02): *does native early-disconnect call
  `UTATSaveGame::UpdateMoney` with +StashedLootValue (capture-like),
  +MoneyTaken, or nothing, under which `EMatchCompletionState`?* Until then
  neither leg may be relabelled `PORT_DECISION` as settled fact — the in-code
  labels (`net_manager.gd:22-26`, `mission_controller.gd:337-344`) already
  carry the STILL_UNVERIFIED rider; keep them.

## B4-02 (P1) HUD quit/abandon is client-unsafe: double-settle and silent cross-process divergence

- `_settle_run_for_exit` (`hud.gd:6644-6659`) builds a `capture` payout with
  explicit `match_id = GameState.loot_run_id` and calls `SaveSystem.bank_payout`
  **locally on every peer** — zero `NetManager` routing (`hud.gd` has no
  `request_run_resolved` caller; grep hits only `disconnect_net:6683`).
- `_pause_return_to_den` (`hud.gd:6662-6666`) calls it unconditionally, then
  changes scene. A co-op **client** pausing to Den banks "capture" on its own
  profile under its own `loot_run_id`; the host can still resolve the same run
  via `request_run_resolved`/`_finish_run` and bank again from the host's
  numbers. Cross-process dedupe is impossible: `match_id` is minted per-process
  (`game_state.gd:399-404` unix+serial+token8hex; `loot_inventory.gd:550-564`
  claims `claimed_payout_match_id` locally) and the applied ledger
  (`save_system.gd:29,713,1819`) is a local 128-entry ring.
- Contrast correct legs: client escape (`mission_controller.gd:6833-6836`),
  client timeout (`:7470-7473`), client door-collapse (`:6996-6999`) all route
  through `NetManager.request_run_resolved(...)`; the HUD abandon path does not.
- `_quit_to_desktop` (`hud.gd:6681-6684`) and WM-close (`hud.gd:4901-4904`,
  `NOTIFICATION_WM_CLOSE_REQUEST`) now settle-then-quit — strictly better than
  the old bare `get_tree().quit()` — but on a client they still settle locally
  instead of asking the host, compounding the divergence above.
- UE both-sides: BP quit leg is DestroySession-only (`hud.gd:6673-6678` cite;
  `BP_TATGameInstance.json` ubergraph census in `cycle3_hud_payout.md`
  C3-02: QuitToMainMenu entry `@2909` = `GetPlayerController` →
  `DestroySession` → `IsValid` → bind `OnSuccess/OnFailure` → `Activate`;
  zero `UpdateMoney/StashMatchData` in full census). Native money leg
  **STILL_UNVERIFIED** (see B4-01 closer). Fix owed (port-internal): route
  client abandonment through `request_run_resolved("capture")` or share
  controller payout state; add client-abandon-then-host-resolve pin. The
  `_on_extracted` bypass wrapper (`mission_controller.gd:7002-7004`, calls
  `_finish_run` directly, no `is_client()` guard) is the same class — test/E2E
  callers only today, but one production caller would re-bank locally.

## B4-03 (P1) Replication coverage: 5 port RPCs vs ~44 authored RPCs + 60+ _OnRep handlers

Authored (TAT.hpp declarations, bodies not in dump — surface only):
- CT→S: `ServerBegin/EndTempSpectating:5517-5518`,
  `ServerSetUISelectedTATCharacter:5635`, `ServerSetTATCharacterAndUpgradeState:5636`,
  `ServerSetIsReadyChecked/ServerSetIsReadyForCutsceneSkip:5638-5639`,
  `ServerSetMapIntroState:5637`, `ServerChangeOutfitLoadout:5641`,
  `ServerUseItem/ServerDropItem*/ServerMoveStackToBucket:10369-10373`,
  `ServerRequestDrop*Loot*:10812-10813`, `ServerUpdateMatchSettings*:5633-5634`,
  `ServerResetAllPlayerReadyChecks:5052`, `ServerInitiateTravel*:13414-13415`.
- S→C: `ClientStashMatchData:5533`, `ClientReturnToThievesDen:5534`,
  `ClientNotifyLeaderboardData:5535`,
  `ClientNotifyAnotherPlayerEscaped:5536`, `ClientJoinOnlineSession:5537`,
  `ClientFinishEscaping:5538`, `ClientAboutToChangeMaps:5539`,
  `ClientToastBroadcast_*:6479-6487` (respawn/pickpocket/KO/disconnect/safe-room),
  `ClientHearingStimTriggered:13010`.
- Multicast: `MulticastOnQuestLootChanged:4625`,
  `MulticastTriggerAudibleTickFromResetTimer:5785`.
- Replicated props (_OnRep): match phase/settings/owner/frozen
  (`5080-5084`), thief vision indicators + respawn point/areas (`5543-5546`),
  escape open/summon state (`4950-4951`), toggle state (`5792`), player-state
  character/level/color/loadout/ready (`5697-5707`), mission-owner, lobby
  state (`5210`), alarm (`6178`), puddles (`5876`)…

Port (net_manager.gd only): `sync_player_state` (pos/yaw/crouch/thief,
20 Hz, cosmetic RemotePeer visual, `thief_character.gd:2398-2403`),
`request/apply_world_event` (allowlist `interact/collect/open/close/trigger`
`:60`, consumed **only** for swinging doors — `mission_controller.gd:352-364`
filters to `open/close` + group `swinging_doors`; `interact/collect/trigger`
are accepted, broadcast, then dropped with no consumer),
`request/apply_run_resolved` (host-banked payout record).

Absent entirely: loadout/character selection, ready checks, cutscene-skip
votes, map-intro state, inventory use/drop/loot replication, respawn/toast
broadcasts, hearing stim, quest-loot multicast, escape summon/open native
state, lobby/match-settings replication, temp-spectate server calls
(`ServerBeginTempSpectating` vs port's local-only gate index — B4-07),
travel/seamless (`OnPreClientTravel:9867`, `ClientAboutToChangeMaps`).
`coop_provenance.json:48-53` honestly lists loot/AI/mission/objectives/clues/
keys/ratings as local-only and `:55-60` lists PvP/PvE rules, matchmaking,
lobby/ready/seamless travel as not-modelled — but that record is the port's
own claim, not a parity verdict. Per-prop scope verification is **blocked**:
extracted JSON carries only class-flag/`NumReplicatedProperties` for prop
bases. **STILL_UNVERIFIED** per prop. Closer: reflection dump
(`GetLifetimeReplicatedProps` / UE5 Dumper replication metadata) for
`BP_TATPlayerCharacter/PlayerState/GameState`; until then B4-03 stays a
coverage census, not a sized gap.

## B4-04 (P1) Broadcast payout cap silent-drop — unchanged since prior audit, still reachable

- `net_manager.gd:74` `MAX_PAYOUT_JSON_LEN = 8192`; `:336-343`
  `broadcast_run_resolved` returns `false` silently when
  `JSON.stringify(payout).length() > 8192` (no log, no counter beyond
  `run_resolved_reject_count` on the *receive* side `:358,362`).
- Caller ignores the return: `mission_controller.gd:6943`
  `NetManager.broadcast_run_resolved(outcome, GameState.last_payout)` inside
  `_finish_run`. Entries are unbounded (carried + stashed both appended,
  `loot_inventory.gd:530-537`), so a long run breaches the cap: host banks and
  renders; clients receive nothing, stay `playing`, currency/XP silently
  diverge. No chunking, no minimal-record fallback, no retry.
- UE both-sides: authored leg is `ClientStashMatchData(FMatchPersistentData)`
  (`TAT.hpp:5533`) — struct-carried (`TAT.hpp:85-113`), not JSON-capped;
  struct fields have no score/match_id (C3-01). Port's 8 KiB JSON cap is
  invented. Fix owed: log+assert the false return; chunk or send
  money-fields+match_id under cap.

## B4-05 (P2) Session/match lifecycle: no session browser, no lobby, host/join have zero production callers

- `net_manager.gd:116-139` `host()`/`join()` are raw ENet
  (`create_server(port, 2)` / `create_client(address, port)`), gated by
  `ParityGovernance.coop_transport_allowed()`. **Zero production callers**
  (grep `\.host\(|\.join\(` in `game/src`: only defs + string-join noise).
  The Den contract table Host/Join/IP row was removed
  (`contract_table_ui.gd:255-261`: "must not be re-added here as IP chrome").
- Authored: `UTATCreateSessionCallbackProxy::CreateSession(publicSession,
  PublicConnections, useLAN, Map, Difficulty)` (`TAT.hpp:9239-9246`),
  `UTATFindSessionsCallbackProxy::FindSessions` (`:9738-9751`),
  `CreateJoinableSessionInThievesDen:11775`, `JoinPendingSession:9871`,
  `ClientJoinOnlineSession:5537`, SessionSelect stack
  (`BPUI_SessionSearch/BPUI_ServerListPanel/BPUI_ServerRow` in
  `coop_provenance.json:25-31`), MissionLobby + `BP_LobbyGameMode/State`
  (`:19-23`), PvE/PvP/ServerStart game modes (`:14-18`). GOALS.md:116:
  port is "private-use offline single-player; NetManager stays cleanly
  offline-guarded" (`[X] FIND PUBLIC CO-OP` / `NO PUBLIC GAMES FOUND`, KF009).
  KF009 screenshot exists on disk (`KF009_00m35s_map_table_no_public_games.jpg`).
- Verdict: this is declared scope (offline SP port), not a hidden defect —
  but `host()`/`join()` are dead code reachable only via tests/seams, and
  every co-op behaviour below (B4-01/02/06/07) is therefore exercised only
  through `set_test_peer_id` (`net_manager.gd:204-205`) and signal emission.
  Late-join/rejoin: **no code path exists** — no `join` caller, no session
  rejoin, no state resync on connect (`_on_peer_connected_spawn:545-551` is a
  no-op stub: lazy visual on first `sync_player_state` only). Authored
  rejoin shape (LobbyGameState/dummy player/`JoinPendingSession`) is
  unmodelled. **STILL_UNVERIFIED** for authored rejoin semantics; closer:
  `BP_LobbyGameState`/`BP_MatchLobbyDummyPlayer` dump + `JoinPendingSession`
  body (Ghidra).

## B4-06 (P2) match_id lifecycle — C3-01 fixed, siblings remain

Fixed (verified live): HUD no longer fabricates haul on blank `match_id`
(`hud.gd:3598-3617`: comment + `if str(payout.get("match_id","")) != ""`
gate; mirror `post_match_ui.gd:893`); `save_system.gd:1800-1806` rejects
blank `match_id` with counted `blank_match_id` reason
(`_blank_match_id_rejects:228,791-792`).

Siblings still live:
1. **Cross-process namespace collision (P1, with B4-02):** host and client
   mint different `loot_run_id`s for the *same* run (`game_state.gd:399-404`
   per-process mint on `reset_run`). Host-banked record carries host id;
   client `_on_coop_run_resolved` banks it verbatim (`mission_controller.gd:396`)
   onto the client profile — fine — but a client-local settle (B4-02 HUD path,
   or server-loss settle via `_on_coop_connection_lost` → `_finish_run` on the
   client's *own* id) creates a second, valid, ledger-accepted record for the
   same run. No shared run id is ever agreed over the wire (protocol carries
   only outcome string + payout JSON).
2. **Fallback id collision class:** `loot_inventory.gd:555-562` fallback
   `mission|map|elapsed|serial` — serial is `static=0` per process (`:66`),
   no unix/uuid component. Collision → duplicate-reject (zero bank), not
   double-bank. Normal path safe (`game_state.gd:399-404`), but the fallback
   fires whenever `loot_run_id == ""` (menu/authority-less builds).
3. **Ledger eviction replay:** 128-entry ring (`save_system.gd:29,713,767`
   `pop_front`); evicted id re-banks after 128 other runs; corrupt-ledger heal
   appends anchor only (`:749-750`) → A→B→A replay of older ids possible.
   Counted/warned (`:721`), bounded risk.
4. **Stale-record HUD paint:** `hud.gd:3597` reads `SaveSystem.get_last_match()`
   (`save_system.gd:1966-1967` = normalised `data["last_match"]`) rather than
   the payout just banked. If a settle was rejected (over-cap B4-04, blank id,
   duplicate), `show_result` paints the *previous* run's haul rows under this
   run's header. C3-01 removed fabrication but not staleness.
- UE both-sides: `FMatchPersistentData` (`TAT.hpp:85-113`) has **no**
  `match_id` field; `FGuid _analyticsId` (`TAT.hpp:5628`) is not a payout key;
  no ledger exists in `UTATSaveGame` (searched-impossibility, cycle2_03_den).
  The whole match_id/ledger mechanism is port-invented for idempotency —
  legitimate, but its cross-process behaviour (1) is a port-internal defect,
  not an authored divergence.

## B4-07 (P2) Spectate: HUD/gate index cycles, no camera target is ever bound

- Port: `escape_gate.gd:286-332` — `begin_spectate()` (gated on
  `allies_remain()`: `is_coop` + player-group size > 1 or `multiplayer.get_peers() > 0`),
  `cycle_spectate()` advances an integer index modulo
  `_spectate_count()` (live player-node count / peers+1). **Nothing consumes
  `spectate_index`** — no camera attach, no follow target, no roster lookup
  (grep: index written at `escape_gate.gd:307,310,323,338`, `hud.gd:577,3677,3697,3748,3770`;
  never read as a target). The gate's own comment admits it (`:315-319`:
  "STILL_UNVERIFIED: no authored spectator roster ships").
- Remote peers are cosmetic `RemotePeer_*` visuals with pose only
  (`net_manager.gd:383-388`: position/yaw/Y-scale crouch; no pitch/velocity/
  tool/downed/animation), in no gameplay group — there is nothing for a
  spectate camera to follow even if wired.
- UE both-sides: `ServerBeginTempSpectating/ServerEndTempSpectating`
  (`TAT.hpp:5517-5518`) are server RPCs; `EndTempSpectating:5532`;
  `BPUI_SpectatorFollowedPlayerInfo` is display-only (per `escape_gate.gd:317-319`
  TatDump closer already executed). KF103 spectate transition screenshot
  exists. Port spectate is UI chrome over an inert index. **STILL_UNVERIFIED**
  for authored spectate target semantics. Closer: TatDump spectate graph /
  live co-op spectate read.

## B4-08 (P2) Error paths: connection_failed mid-mission strands the run; host migration absent and uninvented-but-unused

- `net_manager.gd:149-152` `_on_connection_failed_reset`: warn + `is_coop=false`.
  No gameplay listener (grep `connection_failed` in missions/ = 0 consumers;
  `mission_controller` wires only `world_event_applied/run_requested/
  run_resolved/server_disconnected` at `:319-334`). A client whose *initial*
  join fails mid-`playing` (should be impossible with N1 handshake gating
  `:136-145`, but a re-join/host-change mid-run hits it) keeps `state=="playing"`
  with `is_coop=false`: escape/timeout/collapse routes check `is_client()`
  (now false, `:199` requires `is_coop`) and fall through to local
  `_finish_run` — silent authority flip with no warning beyond the flag reset.
- Test pin covers only the pre-run case (`test_cycle3_hud_cluster.gd:296-301`:
  `state="menu"` → banks nothing). Mid-run leg unpinned.
- Host migration: grep `migrat` in net/hud/mission = 0 payout-relevant hits.
  UE dump: no `HostMigration`/`SwitchRole` symbol found in `TAT.hpp` grep;
  `OnPreClientTravel:9867` + `ShouldShowNetworkFailure:9863` exist but bodies
  absent. Absence is therefore **neither authored-proven nor invented** —
  it is simply unmodelled. Do not invent migration; do not claim authored
  absence. **STILL_UNVERIFIED.** Closer: Ghidra `UTATGameInstance` network
  failure/travel bodies (`HandleNetworkError`/`HandleTravelError` BP entries
  `BP_TATGameInstance.json:920,961` → `_SetNetworkFailure`/`_SetTravelFailure`
  native), plus `ShouldShowNetworkFailure` body.
- Client escape after host loss: `_on_escape_gate_extracted:6833-6836` RPCs
  dead peer 1 (no timeout/retry) if `server_disconnected` hasn't fired yet —
  race window between peer death and signal delivery. Unpinned.

## B4-09 (P2) Silent no-op RPC surface — failures are indistinguishable from success

Counted silent returns in `net_manager.gd` with no log/counter:
`request_world_event:242-243,257-258` (solo/non-host), `apply_world_event:273-279`
(local call / bad kind / unresolvable target), `request_run_resolved:291-292,311-312`
(solo/non-host), `broadcast_player_state:212-218` (not coop / invalid / rate-limited),
`sync_player_state:373-381` (local / rate-limited / invalid),
`broadcast_run_resolved:337-343` (non-host / bad outcome / over-cap, returns
false — see B4-04). Only run-outcome rejects counter
(`run_resolved_reject_count`); world-event rejects counter
(`world_event_reject_count:496`). A client `request_run_resolved` to a dead or
non-host peer is fire-and-forget (`:300-304`): increments counter, RPCs, never
confirms. `send_world_event:232-233` compat wrapper inherits all of it.
UE both-sides: authored RPC failure semantics live in un-dumped bodies;
port's silence is an observability defect regardless. Remediation is
port-internal (count + warn), no dump needed.

## B4-10 (P2) Ownership/authority model vs authored mission-owner

- Port authority = ENet peer id (host = 1, `net_manager.gd:184-199`); sole
  authority consumer sites: `_on_coop_run_request:371` (host-only resolve),
  escape/timeout/collapse client routing (`:6833,6996,7470`), broadcast gate
  (`:6940-6943`).
- Authored: `ATATGameState` carries `_missionOwnerPlayerState` (`TAT.hpp:5043`),
  `IsMissionOwner:5058`, `OnMissionOwnerPlayerStateChanged:5036`,
  `_OnRep_MissionOwner:5081`, `_tatPlayerStates:5041` — a *logical* mission
  owner distinct from transport host (relevant on listen-server/pass-edge
  topologies and `ClientReturnToThievesDen:5534` targeting). Port has no
  mission-owner concept; if the listen host is not the mission owner, port
  authority and authored authority diverge. Unverifiable without bodies —
  **STILL_UNVERIFIED**. Closer: Ghidra `IsMissionOwner` /
  `_AuthorityOnPlayerController{Added,Removed}` (`:5086-5087`) bodies.

---

## Summary table

| ID | Sev | Title | UE leg |
|----|-----|-------|--------|
| B4-01 | P1 | Client settle vs host despawn-only (pinned divergence) | STILL_UNVERIFIED (Ghidra `:4642/:5086/:9866`) |
| B4-02 | P1 | HUD quit/abandon client double-settle, no host routing | MISMATCH_CONFIRMED (port-internal); money leg STILL_UNVERIFIED |
| B4-03 | P1 | 5 port RPCs vs ~44 authored RPCs + 60+ _OnRep | Surface CONFIRMED; per-prop scope STILL_UNVERIFIED (reflection dump) |
| B4-04 | P1 | 8 KiB payout cap silent-drop, caller ignores false | INVENTED cap vs struct carriage (`:5533`) |
| B4-05 | P2 | No session browser/lobby; host/join zero prod callers; no late-join/rejoin | Declared offline scope (GOALS:116); rejoin STILL_UNVERIFIED |
| B4-06 | P2 | match_id siblings: cross-process collision, fallback, ledger eviction, stale HUD paint | INVENTED mechanism (no UE match_id) |
| B4-07 | P2 | Spectate index never binds a camera/target | STILL_UNVERIFIED (TatDump spectate graph) |
| B4-08 | P2 | connection_failed mid-run strands/flips authority; no host migration | STILL_UNVERIFIED (Ghidra network-failure bodies) |
| B4-09 | P2 | Silent no-op RPC returns throughout | Observability defect (port-internal fix) |
| B4-10 | P2 | ENet-host authority vs authored mission-owner | STILL_UNVERIFIED (Ghidra `:5058/:5086`) |

No leg above is labelled `PORT_DECISION` as a settled claim. The three
in-code PORT_DECISION riders (`net_manager.gd:22-26`,
`mission_controller.gd:337-344`, `hud.gd:6669-6680`) correctly defer to the
Ghidra closer and must stay until it lands.

Not verified this pass: live two-process ENet session (host/join have no
production caller — any runtime claim would need a harness driving
`set_test_peer_id` seams, which the existing suites already do for routing).
