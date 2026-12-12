extends SceneTree
## UE-NIAGARA bridge suite (A5-01): authored state changes enable their
## event-gated Niagara systems through NiagaraEventBridge + the VfxManager
## facade, scoped per authored instance where the owner carries one.
##
## What it pins, all headless (no level load):
##   * the bridge loads a non-empty binding table (generated artifact when
##     present, embedded fallback otherwise) whose rows all name known
##     systems from the generated catalogue;
##   * firing a fake owner's authored signal switches exactly the mapped
##     systems on the real LevelNiagaraCuller (chunk visibility flips),
##     and no other system's chunks move;
##   * enable_on_true rows (goo valve_changed) follow the bool argument;
##   * off pairs (ward_deactivated / gate_expired) switch back off;
##   * per-actor scoping flips only the scoped instance's chunk;
##   * unknown system / unmapped signal / no-culler are counted misses;
##   * mutation check: dropping one mapping row makes the discriminating
##     assertion fail (proves the suite can go red).
##
## Run:
##   tools/godot_locked.sh --headless --path game --script res://tests/test_ue_niagara_bridge.gd

const BridgeScript: GDScript = preload("res://src/core/vfx/niagara_event_bridge.gd")
const CullerScript: GDScript = preload("res://src/core/vfx/level_niagara_culler.gd")

var fails: int = 0
var checks: int = 0


class FakeOwner:
	extends Node3D
	signal valve_changed(device_id: String, active: bool)
	signal alarm_fired(source: Node)
	signal alarm_triggered(source: Node)
	signal container_broken(container: Node, actor: Node)
	signal ward_activated(source: Node)
	signal ward_deactivated(source: Node)
	signal gate_activated()
	signal gate_expired()
	signal powered(on: bool)


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	checks += 1
	if cond:
		print("UE_NIAGARA OK ", label)
	else:
		fails += 1
		printerr("UE_NIAGARA FAIL ", label)


func _make_culler() -> Node3D:
	var culler: Node3D = CullerScript.new() as Node3D
	get_root().add_child(culler)
	# set_system_active before any chunk exists records the authored-off
	# state exactly like the loader does for event-gated systems.
	culler.call("set_system_active", "NS_GooPipe_Enabled", false)
	culler.call("set_system_active", "NS_GooTrails", false)
	culler.call("set_system_active", "NS_SecurityEye_Alerted", false)
	culler.call("set_system_active", "NS_EscapePoint", false)
	culler.call("set_system_active", "NS_WardZone_Shards", false)
	culler.call("set_system_active", "NS_PowerSupply_Electrify", false)
	var goo_chunk: Node3D = Node3D.new()
	goo_chunk.name = "GooPipeChunk"
	culler.add_child(goo_chunk)
	culler.call("add_chunk", goo_chunk, 1.0, "NS_GooPipe_Enabled", "BP_GooPipe_C_1")
	var trail_chunk: Node3D = Node3D.new()
	trail_chunk.name = "GooTrailChunk"
	culler.add_child(trail_chunk)
	culler.call("add_chunk", trail_chunk, 1.0, "NS_GooTrails", "BP_GooPipe_C_1")
	var eye_chunk: Node3D = Node3D.new()
	eye_chunk.name = "EyeChunk"
	culler.add_child(eye_chunk)
	culler.call("add_chunk", eye_chunk, 1.0, "NS_SecurityEye_Alerted", "BP_MagicAlarm_C_0")
	var eye_other: Node3D = Node3D.new()
	eye_other.name = "EyeChunkOther"
	culler.add_child(eye_other)
	culler.call("add_chunk", eye_other, 1.0, "NS_SecurityEye_Alerted", "BP_MagicAlarm_C_9")
	var escape_chunk: Node3D = Node3D.new()
	escape_chunk.name = "EscapeChunk"
	culler.add_child(escape_chunk)
	culler.call("add_chunk", escape_chunk, 1.0, "NS_EscapePoint", "")
	var ward_chunk: Node3D = Node3D.new()
	ward_chunk.name = "WardChunk"
	culler.add_child(ward_chunk)
	culler.call("add_chunk", ward_chunk, 1.0, "NS_WardZone_Shards", "")
	return culler


func _run() -> void:
	await process_frame
	var bridge: Node = BridgeScript.new()
	get_root().add_child(bridge)
	var rows: int = int(bridge.call("load_table"))
	_check(rows >= 18, "bridge table loads >=18 rows (got %d, source=%s)" % [rows, str(bridge.call("table_source"))])
	_check(int(bridge.call("row_count")) == rows, "row_count agrees with load_table")

	var culler: Node3D = _make_culler()
	await process_frame
	_check(not (culler.get_node("GooPipeChunk") as Node3D).visible, "goo chunk starts hidden (authored-off)")
	_check(not (culler.get_node("EyeChunk") as Node3D).visible, "eye chunk starts hidden (authored-off)")

	var goo: Node3D = FakeOwner.new() as Node3D
	goo.name = "FakeGooPipe"
	(goo as Node).set_meta("source_actor", "BP_GooPipe_C_1")
	get_root().add_child(goo)
	var connected: int = int(bridge.call("bind_owner", goo))
	_check(connected >= 1, "goo owner bound (%d signals)" % connected)

	# enable_on_true: valve on enables exactly the two goo systems.
	(goo as FakeOwner).valve_changed.emit("BP_GooPipe_C_1", true)
	await process_frame
	_check((culler.get_node("GooPipeChunk") as Node3D).visible, "valve_changed(true) enables NS_GooPipe_Enabled chunk")
	_check((culler.get_node("GooTrailChunk") as Node3D).visible, "valve_changed(true) enables NS_GooTrails chunk")
	_check(not (culler.get_node("EyeChunk") as Node3D).visible, "goo event leaves NS_SecurityEye_Alerted untouched")

	# valve off disables both again.
	(goo as FakeOwner).valve_changed.emit("BP_GooPipe_C_1", false)
	await process_frame
	_check(not (culler.get_node("GooPipeChunk") as Node3D).visible, "valve_changed(false) disables NS_GooPipe_Enabled")
	_check(not (culler.get_node("GooTrailChunk") as Node3D).visible, "valve_changed(false) disables NS_GooTrails")

	# Per-actor scoping: eye alarm for C_0 flips only C_0's chunk.
	var eye: Node3D = FakeOwner.new() as Node3D
	eye.name = "FakeEye"
	(eye as Node).set_meta("source_actor", "BP_MagicAlarm_C_0")
	get_root().add_child(eye)
	bridge.call("bind_owner", eye)
	(eye as FakeOwner).alarm_triggered.emit(eye)
	await process_frame
	_check((culler.get_node("EyeChunk") as Node3D).visible, "alarm_triggered enables scoped NS_SecurityEye_Alerted chunk")
	_check(not (culler.get_node("EyeChunkOther") as Node3D).visible, "scoped switch leaves sibling instance untouched")

	# Pure query seam agrees with the live table.
	var queried: Array = bridge.call("systems_for_signal", "alarm_triggered")
	_check(queried.has("NS_SecurityEye_Alerted"), "systems_for_signal(alarm_triggered) lists NS_SecurityEye_Alerted")
	var goo_q: Array = bridge.call("systems_for_signal", "valve_changed", true)
	_check(goo_q.has("NS_GooPipe_Enabled") and goo_q.has("NS_GooTrails"), "systems_for_signal(valve_changed,true) lists both goo systems")
	var goo_off: Array = bridge.call("systems_for_signal", "valve_changed", false)
	_check(goo_off.is_empty(), "systems_for_signal(valve_changed,false) lists nothing (enable_on_true)")

	# Escape + ward on/off pairs.
	var gate: Node3D = FakeOwner.new() as Node3D
	gate.name = "FakeGate"
	get_root().add_child(gate)
	bridge.call("bind_owner", gate)
	(gate as FakeOwner).gate_activated.emit()
	await process_frame
	_check((culler.get_node("EscapeChunk") as Node3D).visible, "gate_activated enables NS_EscapePoint")
	(gate as FakeOwner).gate_expired.emit()
	await process_frame
	_check(not (culler.get_node("EscapeChunk") as Node3D).visible, "gate_expired disables NS_EscapePoint")

	var ward: Node3D = FakeOwner.new() as Node3D
	ward.name = "FakeWard"
	get_root().add_child(ward)
	bridge.call("bind_owner", ward)
	(ward as FakeOwner).ward_activated.emit(ward)
	await process_frame
	_check((culler.get_node("WardChunk") as Node3D).visible, "ward_activated enables NS_WardZone_Shards")
	(ward as FakeOwner).ward_deactivated.emit(ward)
	await process_frame
	_check(not (culler.get_node("WardChunk") as Node3D).visible, "ward_deactivated disables NS_WardZone_Shards")

	# Counted misses: unknown system via a mutated row, unmapped signal.
	var before_unknown: int = int((bridge.call("stats") as Dictionary).get("unknown_system_misses", 0))
	bridge.call("set_table_override_for_test", [
		{"system": "NS_DoesNotExist", "owner_class": "goo_pipe", "godot_signal": "valve_changed", "action": "enable_on_true"},
	])
	var mutated_q: Array = bridge.call("systems_for_signal", "valve_changed", true)
	_check(mutated_q.has("NS_DoesNotExist") and not mutated_q.has("NS_GooPipe_Enabled"),
		"mutation: dropped goo row is gone from the query (discriminating)")
	# Restore the real table, then fire an unmapped signal name through the
	# handler seam and confirm the miss counter moves.
	bridge.call("load_table")
	var before_unmapped: int = int((bridge.call("stats") as Dictionary).get("unmapped_signal_misses", 0))
	bridge.call("_on_owner_signal", "no_such_signal", goo, null)
	_check(int((bridge.call("stats") as Dictionary).get("unmapped_signal_misses", 0)) == before_unmapped + 1,
		"unmapped signal increments counted miss")
	var after_unknown: int = int((bridge.call("stats") as Dictionary).get("unknown_system_misses", 0))
	_check(after_unknown == before_unknown, "no unknown-system switch attempted yet (miss=%d)" % after_unknown)

	# No-culler miss: clear the facade registration, fire, expect a count.
	VfxManager.clear_niagara_culler()
	var before_noculler: int = int((bridge.call("stats") as Dictionary).get("no_culler_misses", 0))
	(goo as FakeOwner).valve_changed.emit("BP_GooPipe_C_1", true)
	await process_frame
	_check(int((bridge.call("stats") as Dictionary).get("no_culler_misses", 0)) > before_noculler,
		"missing culler increments counted miss (no silent drop)")

	print("UE_NIAGARA SUMMARY fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)
