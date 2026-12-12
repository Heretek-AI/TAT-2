# 063 — Networking / replication / authority / client prediction

Owner-approved sources (per `ROSTER.md:3-15`): shipping exe
`<Steam library>/steamapps/common/Thick As Thieves/TAT/Binaries/Win64/TAT-Win64-Shipping.exe`,
r2wave shards (INDEX + LEDGER + agents 065/070 cited), CXX header dump
`tools/ue4ss/output/CXXHeaderDump/TAT.hpp`, extracted ini, port `game/src/**`.
No new r2 run: the two net-relevant shards (065 Steam region, 070 Pragma/Edgegap)
already cover the binary side; nothing below needed a fresh `r2` (rule: targeted
r2 only if needed — it was not). No Ghidra, no `aaa`, no `-w`.

## Observability limits (read this first)

* **Footage is single-player local Steam capture** (`STEAM Full Mission
  2026-12-03 18-33-13.mp4`, per ROSTER). It can show *local* presentation only:
  smooth local movement, no visible rubber-banding. It **cannot** observe
  replication, authority, prediction, latency, host migration, or peer sync —
  there is no second peer, no net stats, no packet view. Every netcode claim
  below therefore rests on the shipped header dump + ini + r2 shards + port
  code, **not** on footage. Any "looks smooth ⇒ prediction present" inference
  would be fabrication; none is made.
* `TAT.hpp` is a declaration dump: it proves *surface* (classes, replicated
  properties, RPC names, server-time fields) but not bodies, cadences,
  relevancy, or `bReplicates`/update-frequency defaults (those live in BP/CDO
  data, absent from the dump — 0 hits for `bReplicates|ReplicatedUsing|
  NetUpdateFrequency|HasAuthority|GetLocalRole|RemoteRole` in TAT.hpp).
* Pragma staging in the shipped build is **OFF** (`IsPragmaEnabled=False`,
  `extracted/raw/TAT/Config/DefaultGame.ini:841`), so Pragma-backed flows were
  dormant in the shipped build; the binary still contains the machinery
  (agent_070). Overlay selection (`Config/Environment/*`, 12 dirs) is
  `STILL_UNVERIFIED` per PLUGIN_AUDIT TATEnvironmentConfig row — per-env
  values are not claimed here.

## Census — shipped net surface (TAT.hpp, owner-tracked counts)

Counts below were re-derived by script over `TAT.hpp` this session (void
declarations only, owner-resolved by tracking the enclosing class):

| Surface | Count | Classes | Evidence |
|---|---:|---:|---|
| `_OnRep_*` | 98 | 58 | lines 4546…; ATATPlayerState 11, ATATGameState 5, loot/inventory comps |
| `OnRep_*` (non-underscore) | 16 | 9 | incl. ATATSwingingDoor 6235, UTATAttributeSet 6 |
| Server RPCs (`Server*`/`_Server*`) | 27 | 10 | ATATPlayerState 10, item inv 5, travel 2 |
| Client RPCs (`Client*`/`_Client*`) | 24 | 8 | toast broadcaster 11, player controller 7 |
| Multicast (`Multicast*`/`_Multicast*`) | 6 | 6 | quest-loot, power surge/tick, ward, emission-break |
| `Authority*` decls | 177 | 65 | loot inv 16, spawners, character, puddles, PlayerState |
| `Iris` mentions | 2 | — | `FTATClientProxyInfoArray:817`, `UTATIrisGroupSubsystem:10316` |
| `ChangedServerTime` fields | 6 | — | structs at 25/1177/1334/3739/3995/4325 |

Shipped transport/config (ini, direct read):

* `net.Iris.UseIrisReplication=1`, `net.Iris.PushModelMode=1`
  (`DefaultEngine.ini:435-436`) — Iris replication **on**, push-model.
* GameNetDriver = `OnlineSubsystemOSE.OSESteamNetDriver` (fallback
  `IpNetDriver`) (`Windows/WindowsEngine.ini:3`); engine demo driver separate.
* `[/Script/OnlineSubsystemSteam.SteamNetDriver]` with
  `NetConnectionClassName=OnlineSubsystemSteam.SteamNetConnection`,
  `AllowDownloads=false` (`DefaultEngine.ini:443-445`); fallback
  `IpNetDriver` `InitialConnectTimeout=120.0`, `NetServerMaxTickRate=30`
  (`:447-449`).
* Packet handlers: `OodleNetworkHandlerComponent` + `SteamAuthComponent`
  (`:451-453`); Oodle always-enabled both ends with shipped dictionaries
  `Content/Oodle/TATOutput.udic` / `TATInput.udic` (`:455-460`).

Shipped session/social/matchmaking surface (TAT.hpp, declaration-level):

* Session proxies `UTATCreateSessionCallbackProxy:9239` (`CreateSession:9246`),
  `UTATFindSessionsCallbackProxy:9738`; `UTATOnlineSessionClient:11295`;
  `UTATDedicatedServerManagerOnlineSession:9306`; `ATATGameSession:5024`
  (empty); `ClientJoinOnlineSession:5537`; game-instance
  `JoinPendingSession:9871`, `_partyMembers:9859`, `GetMaxNumPlayersForSession:9879`.
* Social (Pragma-backed, not direct Steam OSS): `UTATSocialSubsystem:12607`
  (`PragmaSubsystem:12655`, party/friend delegates 12609-12654,
  `SendPartyInvite:12658`, `KickPartyMember:12662`).
* Lobby: `UTATLobbySubsystem:10637`, sources `UTATPragmaLobbySource:11707` /
  `UTATReplicatedLobbySource:12226`; replicated lobby state
  `_matchLobbyState:5206`, `_OnRep_MatchLobbyState:5210`.
* Matchmaking: `UTATMatchmakingSubsystem:11144` (`StartMatchmaking:11152`).
* Iris: `FTATClientProxyInfoArray : FIrisFastArraySerializer:817`
  (`Items:819`, size 0x140), held as `_thiefVisionIndicators` on
  `ATATPlayerController:5506` with `_OnRep_ThiefVisionIndicators:5543`;
  `UTATIrisGroupSubsystem : UWorldSubsystem:10316` holding
  `_replicationSystem:10318`.

## Census — shipped replication/authority (what replicates, who owns it)

* **PlayerState is the replication hub.** `ATATPlayerState : AOSEPlayerState:5568`
  carries `_tatItemInventory:5618`, `_tatLootInventory:5619`,
  `_tokenInventory:5621`, `_questComponent:5622`, `_knownCluesComponent:5623`,
  `_tatPragmaPlayerStateComponent:5620`, plus replicated scalars with
  `_OnRep_*` handlers (character/outfit/level/color/team/ready/map-intro/
  match-completion/totem-respawns: 5697-5707) and **10 server RPCs**
  (`ServerSetTATCharacterAndUpgradeState:5636`, `ServerUpdateMatchSettings:5634`,
  `ServerSetIsReadyChecked:5639`, …). Authority helpers:
  `AuthorityOnRespawned:5688`, `AuthorityGrantXPWhenMatchEnds:5690`.
* **GameState owns match flow.** `ATATGameState:5028` holds `_matchPhase`
  (`FTATReplicatedMatchPhase:5047`), `_missionOwnerPlayerState:5043`,
  `_matchSettingsData:5044`, `_mapSeed:5048`; `_OnRep_MatchPhase:5083`,
  `_OnRep_MatchSettings:5082`, `_OnRep_IsGameFrozen:5084`,
  `AuthorityStartEndgame(ETATEndgameReason):5077`,
  `AuthoritySetGameFrozen:5078`, `ServerResetAllPlayerReadyChecks:5052`.
* **Inventory/loot are server-validated.** `UTATItemInventoryComponent`
  (5 server RPCs: `ServerUseItem/DropItem/DropItemStack/DropItemMultiple/
  MoveStackToBucket:10369-10373`), `UTATLootInventoryComponent`
  (`ServerRequestDropAllLootVoluntary:10813`,
  `ServerRequestDropSingleLootItemVoluntarily:10812`); 14+ `Authority*` on
  the loot component family.
* **Character authority hooks:** `ATATCharacter` —
  `AuthorityOnSneakAttack/FlankAttack/EarlyDisconnect/CounterAttack:4640-4643`,
  `MulticastOnQuestLootChanged:4625`, `_OnRep_ViewingActors:4649`.
* **World objects replicate state, incl. the door the port miniaturizes:**
  `FTATSwingingDoorState {ChangedServerTime, position, bIsBroken}:3737-3743`
  + `OnRep_State:6235` + `_frontDirection:6218`, `_openFrontAngle:6213`,
  `_openBackAngle:6214`. Many toggle/lock/puddle/alarm/electrotype actors
  follow the same `ChangedServerTime` + `_OnRep_State` pattern (6 structs).
* **Server→client match data:** `ClientStashMatchData:5533`,
  `ClientNotifyLeaderboardData:5535`, `ClientNotifyAnotherPlayerEscaped:5536`,
  `ClientFinishEscaping:5538`, `ClientAboutToChangeMaps:5539` (all
  `ATATPlayerController`); 9 `ClientToastBroadcast_*` on the toast broadcaster.
* **Travel:** `UTATTravelMgr` `ServerInitiateTravel:13415`,
  `ServerInitiateTravelToWorld:13414`; `_OnRep_ServerTravelWorldTime` (×2).

## Census — prediction (shipped)

Prediction in the shipped build is **UE-default GAS + character movement**,
not a TAT-invented scheme:

* Full GAS prediction surface in `GameplayAbilities.hpp`:
  `FPredictionKey:903`, `FReplicatedPredictionKeyMap:921`,
  `ServerTryActivateAbility*:1354-1355`, `ServerEndAbility:1364`,
  `NetMulticast_InvokeGameplayCue*:1387-1396`,
  `ClientActivateAbilitySucceed*:1424-1425`,
  `EAbilityPredictionType::LocalPredicted` (`GameplayAbilities_enums.hpp:78`).
  Whether shipped TAT abilities set `LocalPredicted` per-ability is
  `STILL_UNVERIFIED` (needs per-ability BP data).
* TAT's only prediction-named members (4 hits in TAT.hpp):
  `PredictedProjectileRadius:4449` + `UpdateVisualsForPredictedThrow:4455`
  on `ATATAbilityTargetActor_ThrowVis` (aim-assist throw-arc visualisation —
  local only, not net prediction), and
  `_predictionCheckRollbackWindow:4965` on `ATATExclusiveSwitch`
  (a rollback-window float; consumers unproven — `STILL_UNVERIFIED`).
* NetworkPrediction plugin is **disabled** in the uproject
  (PLUGIN_AUDIT excluded-58 row: `NetworkPrediction, NetworkPredictionExtras`)
  — so no UE5 NetworkPrediction (rollback) model ships; prediction, where it
  exists, is GAS `PredictionKey` + default CharacterMovement smoothing
  (`PredictiveInterpolation`, `Engine_enums.hpp:3062`).
* `UTATNetJobSettings:11276` holds only `AnalyticsURL` — no netcode tuning
  surface there. `UTATWaitForLocalPlayerState:14132` is a readiness async
  action, not a prediction/reconciliation primitive.

## r2 shard evidence (binary side, already in-tree — no new run needed)

* `agent_065.md:12` — slice `0x14489…-0x1448c…` is OnlineSubsystemSteam
  machinery (`SteamInternal_ContextInit` import slot `[0x14936dcc8]`, ~176
  RIP-rel sites), interleaved with OSE registrations; no TAT gameplay bodies
  provable beyond registrations.
* `agent_065.md:19` — config-read `0x144891770` reads `bUseSteamNetworking` +
  `OnlineSubsystemSteam`; `:21` session-search parser `0x1448942c0` (3883 B,
  keys `NUMPUBCONN…P2PPORT`, `CONMETHOD Direct/P2P/PartnerHosted`,
  `HOSTIP/HOSTPORT`); `:22` twin parser `0x1448951f0`.
* `agent_065.md:39` — NetDriver/session stat exporter `0x14490a530` (9358 B,
  ~30 stat keys incl. `AvgLag`, `InPacketsLossPercentage`,
  `TotalDelayedRPCs`, `NetDriver.ClientConnections`) — the shipped build
  *has* a session-metrics exporter; the port has none (PLUGIN_AUDIT
  OSEMetrics = OPEN-RE-GAP).
* `agent_065.md:28` — session-presence filter mapper `0x1448bbe90`
  (`default/onlinePlayers/inGamePlayers/inGameAndSessionPlayers`).
* `agent_070.md:35` — `EdgegapLatencySocket` ping @`0x144e4b5b0` (1877 B);
  saga/login binders `0x144e254e0`/`0x144e27200`/`0x144e54f60`; `no_pragma` /
  `force_pragma` gates. Pragma machinery is in-binary but gated off in the
  shipped build (ini above).
* `agent_070.md:67` slice map corroborates: `/Script/TATPragmaIntegration`
  ×14, `/Script/OSENet` ×1 in-slice. No Iris replication bodies were tabled
  by any r2wave shard for TAT classes (Iris is engine-internal) —
  `STILL_UNVERIFIED` at body level; declaration + config evidence only.

## Port census — `game/src/core/net_manager.gd` (735 lines) + consumers

The port's transport is **self-declared invented** (`net_manager.gd:2-14`):
"Port-only: invented Godot ENet 2-peer transport for a SHIPPED co-op
feature… There is NO shipped counterpart for the cadence, gates, vocabulary
or payloads below". `game/data/expansion/coop_provenance.json:5-7`:
`expansion=false, transport_invented=true` (co-op ships; only this transport
is invented). Shipped replication is UE Iris over `UOSESteamNetDriver` +
OSS session proxies + Pragma social/matchmaking — none ported
(`net_manager.gd:6-9`).

What the port actually does (all `## Port-only:`-labelled in file):

* ENet 2-peer only: `create_server(port, 2)` (`:150`), `create_client` (`:164`).
  **Zero call sites** for `host()`/`join()` anywhere in `game/src` (grep:
  only the defs and `String.join` noise) — the session entry is dead code
  kept as default; `disconnect_net()` is the only called transport entry
  (`hud.gd:7169`).
* Player pose: client-sent, receiver applies cosmetically to a `RemotePeer_*`
  visual only (`sync_player_state:436-453`); **no authority, no prediction,
  no reconciliation, no interpolation smoothing** — position/yaw/crouch-scale
  (invented 0.72) snapped from each packet. Loot/AI/inventory/mission
  progression are explicitly **not** replicated (`:37-40`).
* World events: peer asks host; host validates sender/kind/target/distance
  (invented 250 ms / 3.0 m) and broadcasts; gameplay listens to
  `world_event_applied` (`:41-45`). Only `open`/`close` are consumed, by
  `swinging_door.gd:1164` (announce) + `mission_controller.gd:379` (apply).
* Run outcome: host validates + broadcasts a banked payout JSON record
  (invented `escape/capture/timeout`, 1000 ms cooldown, 8 KiB cap);
  clients apply verbatim (`mission_controller.gd:398-444`). Closest shipped
  shape: `ClientStashMatchData:5533` / `ClientNotifyLeaderboardData:5535`.
* Host-loss: `server_disconnected` settles a live client run once as capture
  (`mission_controller.gd:362-375`, labelled `STILL_UNVERIFIED` C3-02 RE gap
  vs `AuthorityOnEarlyDisconnect` `TAT.hpp:4642` — declaration only).
* `ParityGovernance.coop_transport_allowed()` gates host/join under
  `TAT2_PARITY_ONLY=1` (`parity_governance.gd:8-11` classifies co-op
  transport as `tat2_expansion`) — **contradicts**
  `coop_provenance.json:5` (`expansion=false`). Flagged in
  `docs/loop/cycle6/reap-net-re.md:150-155`, not fixed here (other teams'
  file); the reap dossier already records it. This audit concurs it's a
  real classification bug, not a netcode-behaviour gap.

Consumers (complete, grep-verified this session): `thief_character.gd:2977-2993`
(pose broadcast, 20 Hz invented cadence `:177-179`),
`swinging_door.gd:1161-1164` + `:980-984` (front-side rule),
`mission_controller.gd:333-348` (listener wiring) / `:379-444` (apply) /
`:7264-7265,7478-7479,7984-7985` (client run requests) / `:7393-7396` (host
broadcast), `escape_gate.gd:338-346` (`is_coop` duck-type),
`save_system.gd:1971-2000` (coop XP-bonus detection),
`hud.gd:7169` (quit → `disconnect_net()`), `project.godot` autoload.
Dead surface (reap-cut or dormant): `host()/join()` (0 callers),
`get_remote_visual()`, `set_test_peer_id()` (test seam, 0 callers).

Prediction in port: **none**. Grep for `predict/reconcil/rollback/
lag-compensation` over `game/src` returns only unrelated hits
(`statetree/interpreter.gd:309` rollback mechanics for tree entry,
`level_loader.gd:9185` mesh reconciliation). No client-side prediction, no
server reconciliation, no input replay anywhere — local movement is purely
local; remote peers are cosmetic puppets.

## Findings

1. **Shipped netcode ≠ port netcode, structurally.** Shipped: Iris push-model
   replication over Steam net driver + Oodle + SteamAuth, server-authoritative
   PlayerState/GameState/inventory, GAS PredictionKey prediction, Pragma
   session/social (dormant in shipped build). Port: invented 2-peer ENet,
   cosmetic pose sync, host-validated door/run events. The port file says so
   honestly (`net_manager.gd:2-14`); PLUGIN_AUDIT concurs (Iris PARTIAL,
   OSECore PARTIAL, OnlineSubsystemSteam OPEN-RE-GAP, PragmaSDK
   ENGINE-INTERNAL-NO-PORT). No parity claim is possible beyond "co-op
   exists in both".
2. **Port transport is mostly dead code.** `host()`/`join()` have zero
   callers; the live surface is pose broadcast + door announce + run-outcome
   signals, all opt-in via `is_coop` which nothing in-tree ever sets to true
   except a real (never-invoked) handshake. In default solo play the entire
   netcode path is inert — which also means footage (solo) exercises none of it.
3. **Port↔shipped semantic mismatches worth naming** (all documented in-code,
   none silent): door replication (shipped `FTATSwingingDoorState`+
   `OnRep_State` vs port string event + broadcast front-side bool —
   carriage invented, `swinging_door.gd:1159-1160`); run outcome (shipped
   `AuthorityStartEndgame(ETATEndgameReason)` + `ClientStashMatchData` RPCs
   vs port invented `escape/capture/timeout` JSON); host-loss (shipped
   `AuthorityOnEarlyDisconnect` body unknown vs port settle-as-capture).
4. **Governance contradiction** (not netcode behaviour): `parity_governance.gd`
   classes the co-op transport `tat2_expansion` while
   `coop_provenance.json` says `expansion=false` (shipped feature). Under
   `TAT2_PARITY_ONLY=1` the port therefore refuses a shipped feature's only
   transport. Already flagged (`reap-net-re.md:150-155`); belongs to the
   governance owner, scope `core/parity_governance.gd` + `net_manager.gd` gate.
5. **Shipped metrics exporter exists in binary** (`0x14490a530`, agent_065)
   and config enables Iris push-model + Oodle — neither has any port
   counterpart or extraction. If a future wave wants netcode parity data,
   that's the anchor, not the port's invented counters (reap-cut, zero readers).

## Unknowns (`STILL_UNVERIFIED`)

* Iris relevancy groups / update frequencies / `bReplicates` defaults:
  BP/CDO data, not in CXX dump. Which actors replicate movement, at what
  rate, and with what smoothing — unproven either way.
* Whether shipped TAT abilities use `LocalPredicted` GAS prediction
  per-ability; body-level behaviour of `AuthorityOnEarlyDisconnect:4642`,
  `AuthorityStartEndgame:5077`, `_predictionCheckRollbackWindow:4965`
  consumers; `UTATIrisGroupSubsystem` body (declaration only).
* Which `Config/Environment/*` overlay the shipped build used → whether
  Pragma was off in every shipped configuration or only the default
  (PLUGIN_AUDIT TATEnvironmentConfig row; `parse_project_ini.py` reads only
  `DefaultGame.ini`).
* Session/lobby/matchmaking flow end-to-end (proxies declared, bodies not
  dumped); dedicated-server path (`UTATDedicatedServerManagerOnlineSession:9306`)
  vs listen-server — unproven.
* Footage proves nothing about any of the above (single-player capture;
  see Observability limits).

## Verdict

Port netcode is an honestly-labelled invented 2-peer ENet stand-in for a
shipped Iris/Steam/Pragma co-op stack; it replicates almost nothing
(cosmetic pose + door toggle + run outcome), predicts nothing, and its
session entry points are never called. Shipped surface is fully inventoried
above at declaration/config level; body-level replication/prediction
semantics remain `STILL_UNVERIFIED` and need BP/CDO dumps or targeted r2 on
named bodies — not footage. No code changed (report-only scope); the one
concrete defect found (governance misclassification) is already on record
and owned outside this lane.
