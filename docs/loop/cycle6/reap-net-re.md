# REAP-NET RE dossier — OSS/Pragma/Iris evidence + net_manager disposition

Worktree `cycle6-reap-net` from dump2 `a79c7332`. Scope: `game/src/core/net_manager.gd`
only (+ this dossier). Evidence sources: `TAT.hpp` (CXX header dump under
`tools/ue4ss/output/CXXHeaderDump/`, 14,341 lines — not present in this
worktree), r2wave shards, `DefaultGame.ini`, plugin headers.
Every line below was read directly; lead re-verified the load-bearing citations.

## (a) OSS/Pragma surface TAT classes actually use

Negative results (full-file grep of TAT.hpp): `OnlineSubsystem` 0 hits,
`Achievement` 0, `NetDriver`/`OSESteamNetDriver` 0, `ReplicationGraph` 0,
`Steam` 2 hits — `UTATSteamEditableText : UEditableText` (`TAT.hpp:13013`) and
`ShowSteamKeyboard()` (`13016`), a UI keyboard widget only. Corroborated by
r2wave agent_065: "`OnlineSubsystemSteam` ×0" in TAT.hpp (`agent_065.md:10`).

Evidenced TAT online surface (class/member level; bodies not in dump):

- Sessions: `UTATCreateSessionCallbackProxy : UOnlineBlueprintCallProxyBase?`
  — actually `: UOnlineBlueprintCallProxyBase` at `TAT.hpp:9239`,
  `CreateSession(...)` at `9246`; `UTATFindSessionsCallbackProxy` at `9738`,
  `FindSessions(...)` at `9751`, setting getters `9746-9749`;
  `FTATSessionSearchQuery` `2592-2605` (`SearchLANOnly:2596`,
  `SearchLobbies:2603`); `UTATOnlineSessionClient : UOSEOnlineSessionClient`
  `11295`; `UTATDedicatedServerManagerOnlineSession` `9306-9310`;
  `ATATGameSession : AGameSession` (empty) `5024-5026`;
  `ClientJoinOnlineSession(FString)` `5537`; game-instance `JoinPendingSession`
  `9871`, `GetMaxNumPlayersForSession` `9879`, `_partyMembers` `9859`.
- Social (friends/party via Pragma, not direct Steam OSS):
  `UTATSocialSubsystem : ULocalPlayerSubsystem` `12607` holding
  `UPragmaLocalPlayerSubsystem* PragmaSubsystem` `12655`; friend delegates
  `12609-12626`, party delegates `12627-12654`; `SendPartyInvite:12658`,
  `SendFriendInvite:12659`, `RemoveFriend:12660`, `KickPartyMember:12662`,
  `GetFriendList:12669`; structs `FTATSocialFriend:2707`, `FTATSocialParty:2722`;
  `UTATSocialFriendsList` `12600`; `CanInviteFriendsToLobby` `13841`.
- Lobby: `UTATLobbySource` `10631`; `UTATLobbySubsystem : UWorldSubsystem`
  `10637` (delegates `10639-10646`, `_source` `10647`);
  `UTATPragmaLobbySource:11707`; `UTATReplicatedLobbySource:12226`;
  `_localPlayerDummy/_remotePlayerDummies:4820-4821`; replicated match-lobby
  state `_matchLobbyState:5206`, `AuthoritySetMatchLobbyState:5209`,
  `_OnRep_MatchLobbyState:5210` — the closest shipped analogue to a lobby
  handshake. The port's `is_coop` flag is not this.
- Matchmaking: `UTATMatchmakingSubsystem : UGameInstanceSubsystem` `11144`;
  `StartMatchmaking:11152`, `StopMatchmaking:11151`,
  `RespondToMatchmakingTicket:11153`; Pragma handlers
  `_HandlePragmaMatchmakingFailed/Entered:10684-10685`; timeout fields `4806-4813`.
- Pragma data flow: `UTATPragmaPlayerDataSubsystem` `11711`
  (`_OnPragmaLoginComplete:11718`, `_OnPartyMembersChanged:11719`);
  `UTATPragmaConversionHelpers` `11699`; `ATATGameState` holds
  `UTATPragmaGameStateComponent*` `5042`; `ATATPlayerState` holds
  `UTATPragmaPlayerStateComponent*` `5620`; login queue `13220-13222`.
  Server→client match-data RPCs (closest shipped shape to a run-outcome
  broadcast): `ClientStashMatchData:5533`, `ClientNotifyLeaderboardData:5535`,
  `ClientNotifyAnotherPlayerEscaped:5536`.
- Iris: `FTATClientProxyInfoArray : FIrisFastArraySerializer` `817` (`Items:819`);
  `UTATIrisGroupSubsystem : UWorldSubsystem` `10316` (`_replicationSystem:10318`).
- Swinging door: `FTATSwingingDoorState { ChangedServerTime, position,
  bIsBroken }` `3737-3743`; `OnRep_State` `6235`; `_frontDirection:6218`,
  `_openFrontAngle:6213`, `_openBackAngle:6214`.

r2wave evidence:

- agent_065 (slice `0x1448900cc-0x1449add1e`): `:12` head-to-mid is
  OnlineSubsystemSteam machinery interleaved with TAT OSE modules, "No TAT
  gameplay logic beyond the OSE class registrations was provable"; `:19`
  config-read `0x144891770` (`bUseSteamNetworking` + `OnlineSubsystemSteam`);
  `:21` `0x1448942c0` (3883 B) Steam session-search result parser (keys
  `NUMPUBCONN, NUMPRIVCONN, SESSIONFLAGS, BUILDID, OWNINGID/NAME,
  NUMOPENPRIVCONN/PUBCONN, P2PPING, HOSTIP/HOSTPORT, CONMETHOD, P2PADDR,
  steam., P2PPORT`); `:22` `0x1448951f0` twin parser; `:73` honest negative —
  "Steam/RigVM identities are Engine-plugin string evidence, not proven symbols".
- agent_069: `:61` generated per-type Pragma machinery, "no TAT.hpp gameplay
  function body was provable here"; `:10` zero-hit list for
  `PragmaGameInstanceSubsystem/TATPragmaSettings/TATPragmaIntegration/...`
  with `FTATPragmaPlayerData` at `TAT.hpp:11719,12603` as exception; `:43-57`
  registration stubs (`PragmaGameInstanceSubsystem 0x144e1c8f0`,
  `TATPragmaSettings 0x144e24110`, named getters `:50-53`).
- agent_070: `:67` block map incl. cheat commands, saga errors,
  `BP_SetQueueConfig`, **EdgegapLatencySocket ping @0x144e4b5b0**,
  `no_pragma`/`force_pragma` gates (`0x144e4ab10`/`0x144e3a8d0`); `:25`
  `UTATPragmaSequentialSaga` stub `0x144e254e0`; `:27`
  `UTATPragmaLocalPlayerSubsystem` stub `0x144e27200`; `:30-33` cheat/XP/
  map-unlock handlers; `:34` queue-config `0x144e39800`; `:35` Edgegap
  `0x144e4b5b0`; `:36` `_BroadcastLoginComplete` binder `0x144e54f60`;
  `:91` tabled addresses are registration/binder stubs, no claimed bodies.
- agent_098 (CRT/MSVC tail `0x146d6675c-0x146e843ae`): `:70` PE entrypoint
  `0x146e76ac4`; `:55` `__security_check_cookie 0x146e75820`; `:138-143`
  honest negative — no CVar/registration/TAT names provable. No OSS/Pragma/net
  evidence in this slice; relevant only as a negative (entry/cookie seams).

Engine plugin declarations ≠ TAT usage (do not cite as behaviour):
`OnlineSubsystemSteam.hpp` 18 lines/3 classes (`USteamNetDriver:14`);
`OnlineSubsystemOSE.hpp:6` `UOSESteamNetDriver : USteamNetDriver`;
`OnlineSubsystem.hpp` 34 lines/2 classes, no session/friend interface;
`PragmaSDK.hpp` 54 classes (`UPragmaMatchmakingServiceRaw:5183` etc.) — SDK
surface; `TATPragmaIntegration.hpp` 18 classes (`UTATPragmaSaga:221`,
`SetCharacter:227`, `SetOutfitLoadout:231`, `UpdateGameZonePings:235` holding
`UEdgegapLatency* _edgegapLatency:237`, `UTATPragmaSettings:254`,
`IsPragmaEnabled:256`); `ReplicationGraph.hpp` 148 lines/15 classes;
`OSENet.hpp:22` `UNetJobMgr`.

Shipped-build Pragma posture (ini data, not code claims):
`extracted/raw/TAT/Config/DefaultGame.ini:840-845` section
`[/Script/TATPragmaIntegration.TATPragmaSettings]` with
**`IsPragmaEnabled=False` (`:841`)**, `IsPragmaEnabledInEditor=False`,
`SyncPlayerDataWithPragma=False`,
`MinNumPlayersToEnableExclusiveMatchmaking=2`. No `IsPragmaEnabled` hits in
any of the 12 `Config/Environment/` dirs; per `PLUGIN_AUDIT.md:589-596`
overlay selection is unverified and `parse_project_ini.py` reads only
`DefaultGame.ini`, so per-env values must not be claimed. Producer:
`tools/parse_project_ini.py:226` (`TATPragmaSettings` in
`TAT_TUNING_SECTIONS` `:200-202`, emitted under `payload["tat_tuning"]`;
source `:190-191`). Test: `tools/test_bughunt_m11_ini_progression.py:220-225`
asserts `is_pragma_enabled is False` and `min_... == 2`. No generated
`project_settings.json` in this worktree — posture is data, not implemented;
agent_070 `no_pragma` strings corroborate gated-off paths in the binary.

## (b) net_manager.gd inventory vs evidence (pre-reap, 722 lines)

Classification: [SHIP] evidenced shipped counterpart (shape only) · [PORT]
honestly labelled `## Port-only:` glue · [FAB] invented value/behaviour, no
anchor anywhere.

Header `:2-17` claimed a host-authoritative design (W6b/RE-N-11 are port
ticket ids, not evidence) with no `## Port-only:` label — contradicts
`PLUGIN_AUDIT.md:330-335` (Iris not ported) and `:530-535` (ReplicationGraph
driver not ported). Closest shipped shapes: `ClientStashMatchData:5533` /
`ClientNotifyLeaderboardData:5535` (server→client match-data RPCs) and door
replication `FTATSwingingDoorState:3737-3743` + `OnRep_State:6235`. The
header protocol itself is [FAB]; the functions were already [PORT]-labelled.

Constants `:46-74` — all values [FAB] (none had per-constant labels):
`DEFAULT_PORT 7742:46`; `ALLOWED_WORLD_EVENT_KINDS interact/collect/open/
close/trigger:60`; `MAX_TARGET_NAME_LEN 64:61`; 20 Hz interval `50:63`
(mirrored by caller `thief_character.gd:177-178`); `MAX_SYNC_POS_ABS 5000:64`;
`MAX_THIEF_ID_LEN 32:65`; cooldowns `250:67` / `1000:73`; distance `3.0:68`;
outcomes `escape/capture/timeout:72` (shipped: `AuthorityStartEndgame(
ETATEndgameReason):5077`, `EMatchCompletionState:5613`); `MAX_PAYOUT_JSON_LEN
8192:74`. `REMOTE_GLB_CANDIDATES:52-57` paths resolve via
`game_state.gd:226-237` `THIEF_BASE_MESHES` (port table over extracted assets).

Functions: every function already carried `## Port-only:` except the header
prose, signal docs and constants. Cosmetics with no anchor: crouch scale
`0.72` (`sync_player_state:437-438` pre-reap numbering), capsule radius/height
`0.32/1.65` + y `0.85` + colours `Color(0.16,0.32,0.24)`/`Color(0.18,0.22,0.34)`
(`_ensure_remote_visual:666-678`). One [SHIP] field: `_sender_front_side`
delegates to `ATATSwingingDoor::_frontDirection` (`TAT.hpp:6218`, labelled
`## Steam:` at `:585-586` pre-reap) — but shipped replication carries a state
enum (`OnRep_State:6235`), never a broadcast side bool; the carriage is
invented. `ParityGovernance.coop_transport_allowed()` (`parity_governance.gd:
181-182`) is honestly Port-only ("The TAT-2 ENet transport is invented
content", `:178-180`) but classifies co-op under `tat2_expansion`
(`parity_governance.gd:8-11`) while `coop_provenance.json:5-7` says
`expansion:false, transport_invented:true` — contradiction flagged, NOT fixed
here (outside exclusive scope; governor/provenance are other teams' files).

## (c) Consumers (deletion breakage)

Grep `game/`, `tools/`: no `game/tests/` in this worktree; `tools/*.py` has
zero NetManager hits. Gameplay consumers that must survive:

| Consumer | Lines | Usage |
|---|---|---|
| `mission_controller.gd` | connect `:334-348` (has_signal-guarded); `_on_world_event_applied:379` reads `last_world_event_front_side:389-390`; host gate `:399-401` reads `RUN_OUTCOMES`; `_on_coop_run_resolved:418-423`; `request_run_resolved` at `:7259,:7468,:7976`; `broadcast_run_resolved:7386-7388` (has_method-guarded) |
| `swinging_door.gd` | `send_world_event("open"/"close"):1164` (is_coop-guarded); `front_side_for_position:980` called via net_manager duck-type |
| `thief_character.gd` | `broadcast_player_state:2981-2987` (is_coop-guarded, 20 Hz `:177-178`) |
| `interact/escape_gate.gd` | `NetManager.get("is_coop"):339` duck-typed in `allies_remain()` |
| `save_system.gd` | `get_node_or_null("/root/NetManager")` + `get("is_coop")` at `:1963-1964,:1987-1988` |
| `hud.gd` | `NetManager.disconnect_net():7169` unguarded autoload call in quit path |
| `project.godot:19` | autoload `NetManager="*res://src/core/net_manager.gd"` — file removal without autoload removal breaks startup |

Dead surface in-tree: `host()`/`join()` (zero call sites; `disconnect_net`
is the only called transport entry), signals
`peer_connected/peer_disconnected/connection_failed/world_event_received/
remote_state_updated` (emitted, zero listeners), `get_remote_visual()`,
`set_test_peer_id()` (zero callers; comments in mission_controller claim
headless drivability — unverified), all counters `:93-101` pre-reap (zero
readers; comments claimed "gate suite"/"lifecycle suite" readers that do not
exist in this worktree).

## (d) Reap disposition applied in code

CUT (zero consumers, verified §c): 5 dead signals + their emits/wiring;
9 counters + all increments.

KEPT as honestly-labelled Port-only transport (proven consumers §c):
host/join/disconnect + ParityGovernance gate; handshake/failure resets
(N1/C3-02); `broadcast_player_state`/`sync_player_state` cosmetic remote
visuals; world-event request/apply with invented gates; run-outcome
request/broadcast with invented vocabulary; `_sender_front_side` carriage
(SSH anchor `TAT.hpp:6218` kept); `get_remote_visual`, `set_test_peer_id`
(dormant but referenced by mission_controller comments; kept, labelled).
Invented constants/cosmetics (7742, 20 Hz, 3.0 m, 250/1000 ms, 5000, 0.72,
capsule dims/colours, 8 KiB) now carry per-constant `## Port-only:` labels.

Header disposition table now in net_manager.gd (must match this dossier):
Iris OPEN-RE-GAP · ReplicationGraph OPEN-RE-GAP beyond 2 peers ·
OnlineFramework OPEN-RE-GAP · OnlineSubsystemSteam STILL_UNVERIFIED (no
TAT-used friends/achievements API exists) · PragmaSDK
ENGINE-INTERNAL-NO-PORT (shipped OFF, `DefaultGame.ini:841`) ·
TATPragmaIntegration saga/matchmaking/login/Edgegap OPEN-RE-GAP ·
OSECore/UOSESteamNetDriver PARTIAL with ENet substitution. No PORT_DECISION
markers (co-op is shipped content; only transport invented — `AGENTS.md:24-26`,
`coop_provenance.json:5-7,40-47`).

NOT claimable from evidence: 20 Hz cadence, 3 m/250 ms gates, 5000-unit
bound, 0.72 crouch scale, capsule dims/colours, escape/capture/timeout
payout-JSON protocol, front-side broadcast, Steam friends/achievements/
lobbies behaviour, live Pragma saga/matchmaking/Edgegap behaviour, any
Iris/ReplicationGraph semantics beyond "2-peer ENet substitute".
