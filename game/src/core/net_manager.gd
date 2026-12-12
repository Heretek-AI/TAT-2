extends Node
## Port-only: invented Godot ENet 2-peer transport for a SHIPPED co-op feature.
## Co-op itself ships (coop_provenance.json: expansion=false,
## transport_invented=true); only this transport is invented. There is NO
## shipped counterpart for the cadence, gates, vocabulary or payloads below:
## shipped replication is UE Iris (FTATClientProxyInfoArray, TAT.hpp:817;
## UTATIrisGroupSubsystem, TAT.hpp:10316) over UOSESteamNetDriver
## (OnlineSubsystemOSE.hpp:6), with OSS session proxies (TAT.hpp:9239,9738)
## and Pragma-backed social/matchmaking (TAT.hpp:12607,11144) — none ported.
## Every number in this file (7742, 20 Hz, 3.0 m, 250/1000 ms, 5000, 0.72,
## capsule dims/colours, escape/capture/timeout, 8 KiB) is a port invention
## with no anchor; kept only so the proven consumers below keep working
## (see docs/loop/cycle6/reap-net-re.md). Do not cite this file as shipped
## Iris/ReplicationGraph/Steam/Pragma behaviour.
##
## External-service dispositions (evidence: reap-net-re.md):
## - Iris replication: OPEN-RE-GAP (PLUGIN_AUDIT.md:330-335). Not ported.
## - ReplicationGraph: OPEN-RE-GAP beyond 2 peers (PLUGIN_AUDIT.md:530-535);
##   0 hits in TAT.hpp. Graph driver not ported.
## - OnlineFramework Party/Lobby/QoS/Hotfix: OPEN-RE-GAP
##   (PLUGIN_AUDIT.md:500-505). Only this ENet session subset exists.
## - OnlineSubsystemSteam friends/lobbies/achievements: no TAT-used API
##   exists (0 OnlineSubsystem/Achievement hits in TAT.hpp; only
##   UTATSteamEditableText/ShowSteamKeyboard, TAT.hpp:13013,13016).
##   Engine session machinery proven in binary only (r2wave agent_065
##   parsers 0x1448942c0/0x1448951f0). STILL_UNVERIFIED; do not claim.
## - PragmaSDK: ENGINE-INTERNAL-NO-PORT (PLUGIN_AUDIT.md:522-528), external
##   hosted backend; shipping build has it OFF (DefaultGame.ini:841
##   IsPragmaEnabled=False). Ranking data only is retained.
## - TATPragmaIntegration saga/matchmaking/login/Edgegap: OPEN-RE-GAP
##   blocked on external backend (PLUGIN_AUDIT.md:598-608; EdgegapLatencySocket
##   @0x144e4b5b0, r2wave agent_070:35). Settings-as-data only.
## - OSECore/UOSESteamNetDriver: PARTIAL (PLUGIN_AUDIT.md:394-402); ENet
##   substitutes for the Steam net driver. Cable/tentacle unported.
##
## What this transport does (all Port-only glue, no shipped semantics):
## - Player transforms are client-sent; the receiver only updates a cosmetic
##   remote visual. Loot, AI, inventory and mission progression are NOT
##   replicated here (shipped PlayerState inventories, TAT.hpp:5618-5622,
##   are deliberately not modelled).
## - World events: a peer asks the host, the host validates sender/kind/
##   target/distance/cooldown (all invented values) and broadcasts the result.
##   Gameplay listens to `world_event_applied`; the transport never dispatches
##   to arbitrary methods chosen by the network. Shipped door replication is
##   FTATSwingingDoorState + OnRep_State (TAT.hpp:3737-3743,6235), not this.
## - Run outcome (escape/capture/timeout): host validates sender/outcome/
##   cooldown and broadcasts a banked payout record; clients apply it
##   verbatim. Closest shipped shape is server->client match-data RPCs
##   (ClientStashMatchData/ClientNotifyLeaderboardData, TAT.hpp:5533,5535);
##   vocabulary and JSON payload are invented ("RE-N-11" is a port ticket).

## C3-02: the server went away under a client (MultiplayerAPI
## server_disconnected). Gameplay listeners settle the live run once as a
## capture (STILL_UNVERIFIED); the host's own disconnect stays despawn-only.
## (Reap cut: peer_connected/peer_disconnected/connection_failed/
## remote_state_updated/world_event_received signals — emitted but with zero
## listeners anywhere in game/src or tools; see reap-net-re.md.)
signal server_disconnected()
## Validated world event for local gameplay listeners. `target` is resolved in
## this peer's own scene tree; `from_peer` is the originating player.
signal world_event_applied(kind: String, target: Node, from_peer: int)
## 07-02 swing-side carriage: host-derived approach side of the most recent
## world_event_applied (true = sender on the target's front side, -basis.z).
## Read synchronously by listeners inside the signal handler (single-threaded
## dispatch makes the pairing exact); kept off the signal itself so existing
## 3-arg listeners/fixtures stay valid.
## RE-N-11: a validated client run-outcome request, emitted on the host only.
signal run_requested(outcome: String, from_peer: int)
## RE-N-11: the host's banked payout record, emitted on every client. Clients
## apply it verbatim; they never recompute the numbers.
signal run_resolved(outcome: String, payout: Dictionary)

## Port-only: invented ENet port; no shipped anchor (shipped sessions are OSS
## proxies, TAT.hpp:9239,9738). No caller in tree — kept as host()/join() default.
const DEFAULT_PORT: int = 7742
## RE-N-11: the Cotter (Chameleon) export has no Dyn/ folder — the authored body
## lives directly under Skin/Base/. The old "..._Dyn_..." candidate never
## existed on disk, so a Chameleon remote visual always fell back to the capsule.
## The canonical per-thief table is GameState.THIEF_BASE_MESHES; this list is the
## historical fallback and is consulted after it (see _find_remote_packed).
const REMOTE_GLB_CANDIDATES: Array[String] = [
	"res://assets/ue/Content/Art/Animation/ThiefNisha/Skin/Base/Dyn/SK_ThiefNisha_Dyn__Body_NoPostProcABP.glb",
	"res://assets/ue/Content/Art/Animation/ThiefCotter/Skin/Base/SK_ThiefCotter__Body.glb",
	"res://assets/models/SK_ThiefNisha_Dyn__Body_NoPostProcABP.glb",
	"res://assets/models/SK_ThiefCotter__Body.glb",
]
## Port-only: closed allowlist (invented kinds; shipped kinds unverified).
## The transport never resolves a gameplay method from an arbitrary string.
## Listeners decide what each validated kind means (only open/close consumed:
## swinging_door.gd:1164, mission_controller.gd:381).
const ALLOWED_WORLD_EVENT_KINDS: Array[String] = ["interact", "collect", "open", "close", "trigger"]
const MAX_TARGET_NAME_LEN: int = 64
## Port-only: invented 20 Hz player-state rate limit (no anchor; mirrored by
## thief_character.gd:177-178 caller cadence). Send gate + receive gate.
const PLAYER_STATE_MIN_INTERVAL_MSEC: int = 50
## Port-only: invented sync bound, no shipped anchor.
const MAX_SYNC_POS_ABS: float = 5000.0
const MAX_THIEF_ID_LEN: int = 32
## Port-only: invented host world-event gates (250 ms / 3.0 m), no anchor.
const WORLD_EVENT_COOLDOWN_MSEC: int = 250
const MAX_WORLD_EVENT_DISTANCE_M: float = 3.0
## Port-only: invented run-outcome gates/vocabulary (shipped analogues are
## ETATEndgameReason/AuthorityStartEndgame TAT.hpp:5077 and
## EMatchCompletionState TAT.hpp:5613 — not this closed list). Kept because
## mission_controller.gd:399,421 reads RUN_OUTCOMES directly. Bounded both
## directions so a peer cannot push an oversized record through the RPC.
const RUN_OUTCOMES: Array[String] = ["escape", "capture", "timeout"]
const RUN_OUTCOME_COOLDOWN_MSEC: int = 1000
const MAX_PAYOUT_JSON_LEN: int = 8192

var peer: ENetMultiplayerPeer
var is_coop: bool = false
var remote_visuals: Dictionary = {} # peer_id -> Node3D
## Peer position from its last validated player-state packet. Used ONLY as the
## host's world-event range-check input; never authoritative gameplay state.
var _last_known_pos: Dictionary = {} # peer_id -> Vector3
var _last_broadcast_msec: int = -100_000
var _last_remote_state_msec: Dictionary = {} # peer_id -> int msec
var _last_world_event_msec: Dictionary = {} # peer_id -> int msec
## 07-02: approach side of the last applied world event (see signal note).
var last_world_event_front_side: bool = false
## RE-N-11: per-sender run-request gate (one request per second per peer).
var _last_run_request_msec: Dictionary = {} # peer_id -> int msec
## Port-only test/embedding seam: 0 uses the live MultiplayerAPI. A positive id
## lets a headless driver exercise host/client routing without opening a
## socket. Kept by reap: mission_controller.gd:398-401 reads RUN_OUTCOMES via
## is_host() (which honours this override through local_peer_id()).
## (Reap cut: broadcast/world-event/run counters — no readers in tree.)
var _peer_id_override: int = 0


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## UFunction counterpart verified (header authority split) -- signal wiring
func _ready() -> void:
	# N1: a failed join must never leave is_coop true (broadcasts would RPC
	# into the void). This local reset is the only connection_failed handler.
	multiplayer.connection_failed.connect(_on_connection_failed_reset)
	multiplayer.server_disconnected.connect(_on_server_disconnected_reset)
	multiplayer.peer_connected.connect(_on_peer_connected_spawn)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected_despawn)


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func host(port: int = DEFAULT_PORT) -> Error:
	if not ParityGovernance.coop_transport_allowed():
		push_warning("[net_manager] host refused: TAT2_PARITY_ONLY=1 excludes the TAT-2 co-op transport")
		return ERR_UNAVAILABLE
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_server(port, 2)
	if err == OK:
		multiplayer.multiplayer_peer = peer
		is_coop = true
	return err


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func join(address: String, port: int = DEFAULT_PORT) -> Error:
	if not ParityGovernance.coop_transport_allowed():
		push_warning("[net_manager] join refused: TAT2_PARITY_ONLY=1 excludes the TAT-2 co-op transport")
		return ERR_UNAVAILABLE
	peer = ENetMultiplayerPeer.new()
	var err: Error = peer.create_client(address, port)
	if err == OK:
		multiplayer.multiplayer_peer = peer
		# N1: no optimistic is_coop — the flag flips only on the real
		# connected_to_server handshake (one-shot; failed joins reset it).
		multiplayer.connected_to_server.connect(_on_connected_handshake, CONNECT_ONE_SHOT)
	return err


## N1: server handshake completed — co-op is real now, not hoped for.
## Port-only: server-handshake flag setter (N1 per doc above); transport is port glue
func _on_connected_handshake() -> void:
	is_coop = true
	print("NetCoop: connected_to_server handshake; is_coop=true")


## N1: connection_failed resets the flag so post-failure broadcasts stop.
## Port-only: connection_failed flag reset (N1 per doc above); transport is port glue
func _on_connection_failed_reset() -> void:
	if is_coop:
		push_warning("[net_manager] connection_failed; is_coop reset to false (N1: no optimistic coop)")
	is_coop = false


## C3-02: server_disconnected (client-side host loss) resets the flag like
## connection_failed, then notifies gameplay so a live client run settles
## once as a capture instead of stranding in "playing" behind a dead peer.
## Port-only: server_disconnected flag reset + gameplay notify (C3-02 per doc above); transport is
## port glue
func _on_server_disconnected_reset() -> void:
	if is_coop:
		push_warning("[net_manager] server_disconnected; is_coop reset to false (C3-02 client host loss)")
	is_coop = false
	server_disconnected.emit()


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func disconnect_net() -> void:
	for key: Variant in remote_visuals.keys():
		var n: Variant = remote_visuals.get(key)
		if n is Node and is_instance_valid(n as Node):
			(n as Node).queue_free()
	remote_visuals.clear()
	_last_remote_state_msec.clear()
	_last_known_pos.clear()
	_last_world_event_msec.clear()
	_last_run_request_msec.clear()
	_last_broadcast_msec = -100_000
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	is_coop = false


## Local peer id: 1 is the ENet server. 0 means "no readable peer".
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func local_peer_id() -> int:
	if _peer_id_override > 0:
		return _peer_id_override
	if multiplayer.multiplayer_peer == null:
		return 0
	return multiplayer.get_unique_id()


## True only in a real co-op session where this peer is the ENet server (id 1).
## Solo/offline is neither host nor client, so gameplay never treats it as one.
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func is_host() -> bool:
	return is_coop and local_peer_id() == 1


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func is_client() -> bool:
	return is_coop and local_peer_id() > 1


## Headless-test seam: force the local peer id without a live MultiplayerPeer.
## Passing 0 restores live MultiplayerAPI behaviour.
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func set_test_peer_id(id: int) -> void:
	_peer_id_override = maxi(id, 0)


## Send this peer's transform/pose. Returns true only when a packet was
## attempted (call rate-limited at the invented 20 Hz above, state validated
## first). The receiver side is cosmetic: it updates the RemotePeer_* visual
## only. Sole caller: thief_character.gd:2981.
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func broadcast_player_state(pos: Vector3, yaw: float, crouching: bool, thief_id: String) -> bool:
	if not is_coop or multiplayer.multiplayer_peer == null:
		return false
	if not _valid_player_state(pos, yaw):
		return false
	var now: int = Time.get_ticks_msec()
	if now - _last_broadcast_msec < PLAYER_STATE_MIN_INTERVAL_MSEC:
		return false
	_last_broadcast_msec = now
	var safe_id: String = _sanitize_thief_id(thief_id)
	# The host's own player is never an RPC sender, so cache its position here
	# for the host-side world-event range check.
	if is_host():
		_last_known_pos[local_peer_id()] = pos
	sync_player_state.rpc(pos, yaw, crouching, safe_id)
	return true


## Compatibility API. Host applies directly; client asks the server; solo and
## malformed requests are silent no-ops.
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func send_world_event(kind: String, target_name: String) -> void:
	request_world_event(kind, target_name)


## Public request entry point AND the client→server RPC. A local client call is
## forwarded to peer 1; a local host call is validated exactly like a remote one.


@rpc("any_peer", "reliable")
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func request_world_event(kind: String, target_name: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		if not is_coop or multiplayer.multiplayer_peer == null:
			return
		if is_client():
			# #384: an offline peer has no server to rpc_id(1) to (the call
			# lands on ourselves and emits an engine RPC ERROR); dispatch
			# through the local host gate instead.
			if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
				_host_accept_world_event(kind, target_name, local_peer_id())
				return
			request_world_event.rpc_id(1, kind, target_name)
			return
		_host_accept_world_event(kind, target_name, local_peer_id())
		return
	# Only the server accepts peer requests. A stray client-to-client copy of
	# this RPC is ignored (2-player sessions still allow Godot's broadcast form).
	if not is_host():
		return
	_host_accept_world_event(kind, target_name, sender)


## Server→all validated broadcast. Clients resolve the same target locally and
## emit world_event_applied exactly once; the RPC carries strings + the
## host-derived approach side (07-02: front_side, swung doors only).


@rpc("authority", "reliable")
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func apply_world_event(
	kind: String,
	target_name: String,
	from_peer: int,
	front_side: bool = false,
) -> void:
	# A local direct call has no remote sender; only peer 1's RPC is authority.
	if multiplayer.get_remote_sender_id() <= 0:
		return
	if not ALLOWED_WORLD_EVENT_KINDS.has(kind):
		return
	var target: Node = _resolve_world_event_target(target_name)
	if target == null:
		return
	_emit_world_event_applied(kind, target, from_peer, front_side)


## RE-N-11: client→server run-outcome request. Mirrors request_world_event: a
## local client call is forwarded to peer 1; the host validates the remote
## sender, the closed outcome allowlist and a per-sender cooldown, then emits
## run_requested. The transport never resolves a run by itself.


@rpc("any_peer", "reliable")
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func request_run_resolved(outcome: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender == 0:
		if not is_coop:
			return
		if is_client():
			# #384: offline peers cannot rpc_id(1) (it lands on ourselves
			# and emits an engine RPC ERROR); dispatch through the local
			# host gate instead, exactly like a host-local call.
			if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
				_host_accept_run_request(outcome, local_peer_id())
				return
			if multiplayer.multiplayer_peer != null:
				request_run_resolved.rpc_id(1, outcome)
			else:
				print("NetCoop: run request outcome=", outcome, " (test seam, no socket)")
			return
		# A local host call is validated exactly like a remote one.
		_host_accept_run_request(outcome, local_peer_id())
		return
	# Only the server accepts peer requests; a stray client-to-client copy is
	# ignored (same rule as the world-event RPC above).
	if not is_host():
		return
	_host_accept_run_request(outcome, sender)


## RE-N-11: host gate for a run-outcome request. Bounded outcome vocabulary, a
## positive sender and a one-second per-peer cooldown. Returns true only when
## run_requested was emitted; nothing is banked here.
## Port-only: RE-N-11 host run-outcome gate (bounded vocab + cooldown per doc above); validation
## glue is port
func _host_accept_run_request(outcome: String, sender: int) -> bool:
	if sender <= 0 or not RUN_OUTCOMES.has(outcome):
		return false
	var now: int = Time.get_ticks_msec()
	if now - int(_last_run_request_msec.get(sender, -100_000)) < RUN_OUTCOME_COOLDOWN_MSEC:
		return false
	_last_run_request_msec[sender] = now
	run_requested.emit(outcome, sender)
	return true


## RE-N-11: host→all validated run outcome. The RPC carries a bounded JSON
## string, never a network-chosen method; clients parse it and emit
## run_resolved. A client caller gets false (the host is the only authority).
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func broadcast_run_resolved(outcome: String, payout: Dictionary) -> bool:
	if not is_host():
		return false
	if not RUN_OUTCOMES.has(outcome):
		return false
	var payout_json: String = JSON.stringify(payout)
	if payout_json.length() > MAX_PAYOUT_JSON_LEN:
		return false
	if multiplayer.multiplayer_peer != null:
		apply_run_resolved.rpc(outcome, payout_json)
	return true


## RE-N-11: server→all validated run outcome. A local direct call has no remote
## sender, so only peer 1's RPC is authority. The payload is re-validated here
## (closed allowlist, 8 KiB cap, a JSON object) before any listener sees it.


@rpc("authority", "reliable")
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func apply_run_resolved(outcome: String, payout_json: String) -> void:
	if multiplayer.get_remote_sender_id() <= 0:
		return
	if not RUN_OUTCOMES.has(outcome) or payout_json.length() > MAX_PAYOUT_JSON_LEN:
		return
	var parsed: Variant = JSON.parse_string(payout_json)
	if not (parsed is Dictionary):
		return
	run_resolved.emit(outcome, parsed as Dictionary)


## Client-owned movement, server-observed. Validation drops non-finite or
## far-away transforms; the handler never mutates health, loot or mission state.


@rpc("any_peer", "unreliable_ordered")
## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func sync_player_state(pos: Vector3, yaw: float, crouching: bool, thief_id: String) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	var now: int = Time.get_ticks_msec()
	var last: int = int(_last_remote_state_msec.get(sender, -100_000))
	if now - last < PLAYER_STATE_MIN_INTERVAL_MSEC:
		return
	_last_remote_state_msec[sender] = now
	if not _valid_player_state(pos, yaw):
		return
	_last_known_pos[sender] = pos
	var visual: Node3D = _ensure_remote_visual(sender, _sanitize_thief_id(thief_id))
	visual.position = pos
	visual.rotation = Vector3(0.0, yaw, 0.0)
	# Port-only invented cosmetic crouch scale (0.72), no shipped anchor.
	var target_scale: float = 0.72 if crouching else 1.0
	visual.scale = Vector3(1.0, target_scale, 1.0)


## Port-only: port ENet co-op transport; shipped replication is UE/Pragma networking, no Script
## transport of this shape
func get_remote_visual(peer_id: int) -> Node3D:
	var n: Variant = remote_visuals.get(peer_id)
	if n is Node3D:
		return n as Node3D
	return null


## Port-only: mission Node3D root resolver for world-event targets; no shipped UFunction
## counterpart verified
func _get_mission_root() -> Node:
	var scene: Node = get_tree().current_scene
	if scene is Node3D:
		return scene
	return self


## Port-only: finite-value player-state validator (host gate leg); no shipped UFunction counterpart
## verified
func _valid_player_state(pos: Vector3, yaw: float) -> bool:
	if not pos.is_finite() or not is_finite(yaw):
		return false
	if (absf(pos.x) > MAX_SYNC_POS_ABS
			or absf(pos.y) > MAX_SYNC_POS_ABS
			or absf(pos.z) > MAX_SYNC_POS_ABS):
		return false
	return true


## Port-only: bounded token validator for network-carried names; no shipped UFunction counterpart
## verified
func _is_safe_token(token: String, max_len: int, allow_at: bool) -> bool:
	if token.is_empty() or token.length() > max_len:
		return false
	for i: int in range(token.length()):
		var c: int = token.unicode_at(i)
		var ok: bool = (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95 or c == 45
		if not ok and allow_at and c == 64: # '@': Godot auto-generated node names
			ok = true
		if not ok:
			return false
	return true


## Port-only: thief-id truncator/validator over _is_safe_token; no shipped UFunction counterpart
## verified
func _sanitize_thief_id(thief_id: String) -> String:
	var t: String = thief_id.left(MAX_THIEF_ID_LEN)
	if not _is_safe_token(t, MAX_THIEF_ID_LEN, false):
		return ""
	return t


## Port-only: scene-tree world-event target resolver (sanitized name); shipped dispatch is UE
## RPC/replication, resolver is port glue
func _resolve_world_event_target(target_name: String) -> Node:
	if not _is_safe_token(target_name, MAX_TARGET_NAME_LEN, true):
		return null
	var root: Node = _get_mission_root()
	if root == null:
		return null
	var target: Node = root.find_child(target_name, true, false)
	if target == null or target == root:
		return null
	# The target must belong to this peer's mission subtree and must never be
	# one of the transport's own RemotePeer_* visuals.
	if not root.is_ancestor_of(target):
		return null
	if remote_visuals.values().has(target):
		return null
	return target


## Position the sender is allowed to act from. The host's own player is read
## live; remote peers use their last validated player-state position.
## Port-only: host-trusted sender position reader (live local / last validated remote per doc
## above); no shipped UFunction counterpart verified
func _sender_position(sender: int) -> Variant:
	if sender == local_peer_id() and is_inside_tree():
		var p: Node = get_tree().get_first_node_in_group("player")
		if p is Node3D and is_instance_valid(p):
			var live: Vector3 = (p as Node3D).global_position
			if live.is_finite():
				return live
	var cached: Variant = _last_known_pos.get(sender)
	if cached is Vector3 and (cached as Vector3).is_finite():
		return cached as Vector3
	return null


## Full host-side gate. Returns the resolved target on acceptance, null when
## any check fails. This is intentionally callable from the gate suite.
## Port-only: full host-side world-event gate (sender/kind/target/distance/cooldown per doc above);
## gate is port glue
func _validate_world_event(kind: String, target_name: String, sender: int) -> Node:
	if sender <= 0:
		return null
	if not ALLOWED_WORLD_EVENT_KINDS.has(kind):
		return null
	if not _is_safe_token(target_name, MAX_TARGET_NAME_LEN, true):
		return null
	var now: int = Time.get_ticks_msec()
	if now - int(_last_world_event_msec.get(sender, -100_000)) < WORLD_EVENT_COOLDOWN_MSEC:
		return null
	var sender_pos_v: Variant = _sender_position(sender)
	if not (sender_pos_v is Vector3):
		return null
	var target: Node = _resolve_world_event_target(target_name)
	if not (target is Node3D):
		return null
	var target_pos: Vector3 = (target as Node3D).global_position
	var sender_pos: Vector3 = sender_pos_v as Vector3
	if sender_pos.distance_to(target_pos) > MAX_WORLD_EVENT_DISTANCE_M:
		return null
	return target


## Port-only: host accept leg (validate -> apply -> broadcast per doc above); broker glue is port
func _host_accept_world_event(kind: String, target_name: String, sender: int) -> bool:
	var target: Node = _validate_world_event(kind, target_name, sender)
	if target == null:
		return false
	_last_world_event_msec[sender] = Time.get_ticks_msec()
	# 07-02: the host derives the approach side from the validated sender
	# position (front = -basis.z, TAT.hpp _frontDirection) — the one place
	# with both positions; clients never compute it from stale local state.
	var front_side: bool = _sender_front_side(target, sender)
	_emit_world_event_applied(kind, target, sender, front_side)
	apply_world_event.rpc(kind, target_name, sender, front_side)
	return true


## 07-02: true when the sender stands on the target's front side. Unknown
## sender position / degenerate basis -> false (legacy +90 back pin).
## CR457 Minor (net_manager.gd:505): a swinging door resolves its own
## side with a 0.001 m deadband — a lateral sender (dot == 0) keeps the
## door's remembered sign, so broadcasting a raw `dot >= 0.0` here made
## peers open to -90 deg while the host door swung to +90 deg. Delegate
## to the door's rule when the target has one; the door's fallback
## (non-door target / unknown position) stays the legacy back pin.
## Steam: ATATSwingingDoor::_frontDirection (TAT.hpp:6218); swing-side derivation delegates to the
## door rule, carriage is port glue
func _sender_front_side(target: Node, sender: int) -> bool:
	if not (target is Node3D):
		return false
	var sender_pos_v: Variant = _sender_position(sender)
	if not (sender_pos_v is Vector3):
		return false
	if target.has_method("front_side_for_position"):
		return bool(target.call("front_side_for_position", sender_pos_v as Vector3))
	var front: Vector3 = -(target as Node3D).global_transform.basis.z
	if front.length_squared() < 1e-8:
		return false
	var offset: Vector3 = (sender_pos_v as Vector3) - (target as Node3D).global_position
	return offset.dot(front) >= 0.0


## Port-only: world_event_applied signal emitter after host validation/broadcast; signal seam is
## port
func _emit_world_event_applied(
	kind: String,
	target: Node,
	from_peer: int,
	front_side: bool = false,
) -> void:
	if target == null or not is_instance_valid(target):
		return
	last_world_event_front_side = front_side
	world_event_applied.emit(kind, target, from_peer)


## Port-only: peer-connect hook is a deliberate no-spawn (N2 lazy visual per body cite); spawn leg
## is port glue
func _on_peer_connected_spawn(id: int) -> void:
	# N2: no spawn-before-handshake. The visual is created lazily on the
	# first authenticated sync_player_state for that peer (see
	# _ensure_remote_visual), so stray connects never accumulate
	# RemotePeer_* nodes and disconnects leave nothing behind.
	if not is_coop:
		return


## Port-only: remote-visual despawn on peer disconnect; visual lifecycle is port glue
func _on_peer_disconnected_despawn(id: int) -> void:
	var n: Variant = remote_visuals.get(id)
	if n is Node and is_instance_valid(n as Node):
		(n as Node).queue_free()
	remote_visuals.erase(id)
	_last_remote_state_msec.erase(id)
	_last_known_pos.erase(id)
	_last_world_event_msec.erase(id)


## Port-only: lazy remote-thief visual builder (first authenticated sync per doc above);
## packed-scene leg is port glue
func _ensure_remote_visual(peer_id: int, thief_id: String) -> Node3D:
	var existing: Variant = remote_visuals.get(peer_id)
	if existing is Node3D and is_instance_valid(existing as Node):
		return existing as Node3D
	# N2 companion: a 2-player session holds at most a handful of visuals.
	# More than two live entries means unexpected third peers — loud, not
	# silent, but still served so gameplay never nulls on a stray connect.
	if remote_visuals.size() >= 2:
		push_warning(
			"[net_manager] unexpected remote visual count=",
			remote_visuals.size() + 1,
			" for peer ",
			peer_id,
			" (2-player session; check for stray connects)",
		)
	var root: Node = _get_mission_root()
	var visual: Node3D = Node3D.new()
	visual.name = "RemotePeer_%d" % peer_id
	visual.set_meta("thief_id", thief_id)
	root.add_child(visual)
	var packed: PackedScene = _find_remote_packed(thief_id)
	if packed != null:
		var inst: Node = packed.instantiate()
		visual.add_child(inst)
	else:
		# Port-only invented capsule fallback (dims/colours below, no anchor);
		# used only when no authored body mesh resolves for the remote thief.
		var mi: MeshInstance3D = MeshInstance3D.new()
		var cap: CapsuleMesh = CapsuleMesh.new()
		cap.radius = 0.32
		cap.height = 1.65
		mi.mesh = cap
		mi.position = Vector3(0.0, 0.85, 0.0)
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		if thief_id == "chameleon" or thief_id == "moth":
			mat.albedo_color = Color(0.16, 0.32, 0.24)
		else:
			mat.albedo_color = Color(0.18, 0.22, 0.34)
		mi.material_override = mat
		visual.add_child(mi)
	remote_visuals[peer_id] = visual
	return visual


## RE-N-11: resolve the peer's body mesh. GameState.THIEF_BASE_MESHES is the
## canonical per-thief path table (lead-owned), so a remote Chameleon resolves
## the real `Skin/Base/SK_ThiefCotter__Body.glb` instead of the candidate list's
## historical (non-existent) `Dyn/` path. `thief_base_mesh()` itself resolves the
## *local* thief, so it cannot answer for a remote peer id; the table it reads is
## the same source of truth. Falls back to the candidate list, skipping any path
## that does not exist or is not an imported PackedScene.
## Port-only: remote-thief packed-scene candidate selector over port tables (local thief cannot
## answer for remote per doc above); no shipped UFunction verified
func _find_remote_packed(thief_id: String = "") -> PackedScene:
	var key: String = thief_id.strip_edges().to_lower()
	if key == "moth":
		# TAT-2's Moth has no authored outfit row; it renders on the Spider rig.
		key = "spider"
	if key != "":
		var entry_v: Variant = GameState.THIEF_BASE_MESHES.get(key, null)
		if entry_v is Dictionary:
			var canonical: String = str((entry_v as Dictionary).get("body", ""))
			if canonical != "":
				var canonical_scene: PackedScene = _load_packed_if_present(canonical)
				if canonical_scene != null:
					return canonical_scene
	for path: String in REMOTE_GLB_CANDIDATES:
		var scene: PackedScene = _load_packed_if_present(path)
		if scene != null:
			return scene
	return null


## One candidate: only an existing, imported scene is returned; a missing or
## unimported path is skipped (never a half-loaded visual).
## Port-only: exists+imported PackedScene loader (half-loaded visuals refused per doc above); no
## shipped counterpart
func _load_packed_if_present(path: String) -> PackedScene:
	if not ResourceLoader.exists(path):
		return null
	var loaded: Resource = ResourceLoader.load(path)
	if loaded is PackedScene:
		return loaded as PackedScene
	return null
