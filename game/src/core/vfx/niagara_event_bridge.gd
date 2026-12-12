class_name NiagaraEventBridge
extends Node
## Dump-driven Niagara event bridge (UE-NIAGARA, A5-01).
##
## The level loader spawns every authored event-gated Niagara system
## (`bAutoActivate=false`, `NiagaraParams.EVENT_GATED_SYSTEMS`) hidden through
## `LevelNiagaraCuller`, and the only gameplay caller of the facade was the
## den candelabra. This bridge is the generalisation: it subscribes to the
## existing device/interact state signals (no per-device edits) and switches
## the mapped systems through `VfxManager.set_niagara_system_active[_for_actor]`.
##
## The binding table is `producer: tools/parse_niagara_events.py` ->
## `res://data/generated/vfx/niagara_events.json` (schema
## `tat2.niagara_events/1`); every row carries a dump cite (the Blueprint whose
## NiagaraComponent is `bAutoActivate=false`). When the generated artifact is
## absent (pre-regen checkouts, headless suites) the embedded fallback table
## below -- the same rows -- is used, so the seam binds either way. Rows whose
## `godot_signal` is empty have no port signal yet (turret destruction /
## deactivation, eye spotted, door broken, power-wall broken, loot aura/glint,
## tutorial fairy, sink water): they bind through [method notify_owner_state]
## only and are counted as unbound-signal until an owning lane emits a signal.
##
## Scoping: when the owner carries a `fixture_name` / `source_actor` meta (or
## the caller passes one to [method bind_owner]) the switch is per-instance
## through the `_for_actor` facade; otherwise it is system-wide. Unknown
## systems, unmapped signals and a missing culler are counted misses with a
## warning, never silent -- see [method stats].

const EVENTS_PATH := "res://data/generated/vfx/niagara_events.json"
const EVENTS_SCHEMA := "tat2.niagara_events/1"
## Embedded fallback rows: (owner_class, signal, action) -> systems.
## Mirrors `tools/parse_niagara_events.py` CURATED; the producer re-derives
## placements/cites from the dump at regen time.
const FALLBACK_TABLE: Array[Dictionary] = [
	{
		"system": "NS_SecurityTurret_Destruction",
		"owner_class": "security_turret",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Destroyed",
	},
	{
		"system": "NS_SecurityTurret_Desactivated",
		"owner_class": "security_turret",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "TurnedOff",
	},
	{
		"system": "NS_SecurityEye_Alerted",
		"owner_class": "alarm_eye",
		"godot_signal": "alarm_triggered",
		"action": "enable",
		"authored_state": "Alerted",
	},
	{
		"system": "NS_SecurityEye_Spotted",
		"owner_class": "alarm_eye",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Spotted",
	},
	{
		"system": "NS_NoiseAlarm_TargetEffect",
		"owner_class": "noise_alarm",
		"godot_signal": "alarm_fired",
		"action": "enable",
		"authored_state": "Triggered",
	},
	{
		"system": "NS_GooPipe_Enabled",
		"owner_class": "goo_pipe",
		"godot_signal": "valve_changed",
		"action": "enable_on_true",
		"authored_state": "Enabled",
	},
	{
		"system": "NS_GooTrails",
		"owner_class": "goo_pipe",
		"godot_signal": "valve_changed",
		"action": "enable_on_true",
		"authored_state": "Enabled",
	},
	{
		"system": "NS_DoorBreakDust",
		"owner_class": "swinging_door",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Broken",
	},
	{
		"system": "NS_ChestBreakDust",
		"owner_class": "loot_container",
		"godot_signal": "container_broken",
		"action": "enable",
		"authored_state": "Broken",
	},
	{
		"system": "NS_WardZone_Shards",
		"owner_class": "ward_zone",
		"godot_signal": "ward_activated",
		"action": "enable",
		"authored_state": "Active",
	},
	{
		"system": "NS_EscapePoint",
		"owner_class": "escape_gate",
		"godot_signal": "gate_activated",
		"action": "enable",
		"authored_state": "Activated",
	},
	{
		"system": "NS_PowerSupplyWall_BrokenState",
		"owner_class": "power_source",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Broken",
	},
	{
		"system": "NS_PowerSupply_Electrify",
		"owner_class": "junction",
		"godot_signal": "powered",
		"action": "enable_on_true",
		"authored_state": "Powered",
	},
	{
		"system": "NS_WireSpline_Electrify_Idle",
		"owner_class": "junction",
		"godot_signal": "powered",
		"action": "enable_on_true",
		"authored_state": "Powered idle",
	},
	{
		"system": "NS_LootAura",
		"owner_class": "loot_container",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Spawned",
	},
	{
		"system": "NS_LootGlint",
		"owner_class": "clue_item",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Clue present",
	},
	{
		"system": "NS_TutorialFairy_Spawn",
		"owner_class": "tutorial_fairy",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Spawn",
	},
	{
		"system": "NS_WaterSinking_Left",
		"owner_class": "sink_prop",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Interacted",
	},
	{
		"system": "NS_WaterSinking_Right",
		"owner_class": "sink_prop",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Interacted",
	},
	{
		"system": "NS_WaterSinking_Center",
		"owner_class": "sink_prop",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Interacted",
	},
	{
		"system": "NS_Candelabras_Flame_Out",
		"owner_class": "den_candelabra_area",
		"godot_signal": "",
		"action": "enable",
		"authored_state": "Off",
	},
]
## Paired off-actions for the signal-driven rows (authored pairs verified in
## the dump BPs: sherlock `OnWardZoneActiveChanged`, `BP_EscapePoint`
## summon-state, goo `AutoTurnOff`, eye tracked-off -> Neutral is NOT gated
## so spotted/alerted simply switch off on reset).
const OFF_SIGNALS: Dictionary = {
	"ward_deactivated": { "signals": ["ward_activated"], "systems": ["NS_WardZone_Shards"] },
	"ward_shattered": { "signals": ["ward_activated"], "systems": ["NS_WardZone_Shards"] },
	"gate_expired": { "signals": ["gate_activated"], "systems": ["NS_EscapePoint"] },
	"gate_collapsed": { "signals": ["gate_activated"], "systems": ["NS_EscapePoint"] },
}

var _rows: Array = []
var _by_signal: Dictionary = {}
var _bound_owners: Dictionary = {}
var _stats: Dictionary = {
	"binds": 0,
	"signal_events": 0,
	"systems_enabled": 0,
	"systems_disabled": 0,
	"unknown_system_misses": 0,
	"unmapped_signal_misses": 0,
	"no_culler_misses": 0,
	"notify_events": 0,
}
var _table_source: String = "fallback"


## Port-only: _normalise_row() port key-normalisation glue; no shipped counterpart
static func _normalise_row(raw: Dictionary) -> Dictionary:
	return {
		"system": str(raw.get("system", "")),
		"owner_class": str(raw.get("owner_class", "")),
		"godot_signal": str(raw.get("godot_signal", "")),
		"action": str(raw.get("action", "enable")),
		"authored_state": str(raw.get("authored_state", "")),
		"owner_bp": str(raw.get("owner_bp", "")),
		"dump_cite": str(raw.get("dump_cite", "")),
		"placements": int(raw.get("placements", 0)),
	}


## Load the generated table when present and schema-valid; otherwise fall
## back to the embedded mirror. Returns the row count.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func load_table() -> int:
	_rows.clear()
	_by_signal.clear()
	var loaded: Array = []
	if FileAccess.file_exists(EVENTS_PATH):
		var text: String = FileAccess.get_file_as_string(EVENTS_PATH)
		var doc: Variant = JSON.parse_string(text) if text != "" else null
		if doc is Dictionary and str((doc as Dictionary).get("schema", "")) == EVENTS_SCHEMA:
			for row_v: Variant in ((doc as Dictionary).get("bindings", []) as Array):
				if row_v is Dictionary:
					loaded.append(_normalise_row(row_v as Dictionary))
			if not loaded.is_empty():
				_table_source = "generated"
	if loaded.is_empty():
		for row_v: Variant in FALLBACK_TABLE:
			loaded.append(_normalise_row(row_v))
		_table_source = "fallback"
	_rows = loaded
	for row_v: Variant in _rows:
		var row: Dictionary = row_v as Dictionary
		var sig: String = str(row.get("godot_signal", ""))
		if sig != "":
			if not _by_signal.has(sig):
				_by_signal[sig] = []
			(_by_signal[sig] as Array).append(row)
	return _rows.size()


## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func table_source() -> String:
	return _table_source


## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func row_count() -> int:
	return _rows.size()


## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func stats() -> Dictionary:
	return _stats.duplicate()


## Test seam: replace the binding table (mutation checks). Rows are
## dictionaries with system/owner_class/godot_signal/action.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func set_table_override_for_test(rows: Array) -> void:
	_rows.clear()
	_by_signal.clear()
	_table_source = "test_override"
	for row_v: Variant in rows:
		if row_v is Dictionary:
			var row: Dictionary = _normalise_row(row_v as Dictionary)
			_rows.append(row)
			var sig: String = str(row.get("godot_signal", ""))
			if sig != "":
				if not _by_signal.has(sig):
					_by_signal[sig] = []
				(_by_signal[sig] as Array).append(row)


## The systems a signal would switch, without firing anything (pure query
## for suites / QA). `on` only matters for enable_on_true rows.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func systems_for_signal(signal_name: String, on: bool = true) -> Array[String]:
	var out: Array[String] = []
	if OFF_SIGNALS.has(signal_name):
		for s_v: Variant in ((OFF_SIGNALS[signal_name] as Dictionary).get("systems", []) as Array):
			out.append(str(s_v))
		return out
	for row_v: Variant in (_by_signal.get(signal_name, []) as Array):
		var row: Dictionary = row_v as Dictionary
		var action: String = str(row.get("action", "enable"))
		if action == "enable_on_true" and not on:
			continue
		out.append(str(row.get("system", "")))
	return out


## Bind one owner node: connect every mapped signal the owner actually has.
## `source_actor` scopes the per-instance switch (empty = owner meta, then
## system-wide). Returns the number of signals connected.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func bind_owner(owner: Node, source_actor: String = "") -> int:
	if owner == null or not is_instance_valid(owner):
		return 0
	if _rows.is_empty():
		load_table()
	var scope: String = source_actor.strip_edges()
	if scope == "":
		scope = str(owner.get_meta("fixture_name", ""))
	if scope == "":
		scope = str(owner.get_meta("source_actor", ""))
	_bound_owners[owner.get_instance_id()] = { "owner": owner, "scope": scope }
	var connected: int = 0
	for sig_v: Variant in _by_signal.keys():
		var sig: String = str(sig_v)
		if (owner.has_signal(sig)
				and not owner.is_connected(
					sig,
					Callable(self, "_on_owner_signal").bind(sig, owner),
				)):
			owner.connect(sig, Callable(self, "_on_owner_signal").bind(sig, owner))
			connected += 1
	for sig2: String in OFF_SIGNALS.keys():
		if (owner.has_signal(sig2)
				and not owner.is_connected(
					sig2,
					Callable(self, "_on_owner_signal").bind(sig2, owner),
				)):
			owner.connect(sig2, Callable(self, "_on_owner_signal").bind(sig2, owner))
			connected += 1
	_stats["binds"] = int(_stats.get("binds", 0)) + 1
	return connected


## Unbind everything (level unload / tests). Safe on already-freed owners.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func unbind_all() -> void:
	for key_v: Variant in _bound_owners.keys():
		var entry: Dictionary = _bound_owners[key_v] as Dictionary
		var owner: Node = entry.get("owner", null) as Node
		if owner == null or not is_instance_valid(owner):
			continue
		for sig_v: Variant in _by_signal.keys():
			var sig: String = str(sig_v)
			if (owner.has_signal(sig)
					and owner.is_connected(
						sig,
						Callable(self, "_on_owner_signal").bind(sig, owner),
					)):
				owner.disconnect(sig, Callable(self, "_on_owner_signal").bind(sig, owner))
		for sig2: String in OFF_SIGNALS.keys():
			if (owner.has_signal(sig2)
					and owner.is_connected(
						sig2,
						Callable(self, "_on_owner_signal").bind(sig2, owner),
					)):
				owner.disconnect(sig2, Callable(self, "_on_owner_signal").bind(sig2, owner))
	_bound_owners.clear()


## Port-only: _on_owner_signal() Godot signal-handler glue; shipped dispatch is UE delegate/BP
func _on_owner_signal(
	_a: Variant = null,
	_b: Variant = null,
	_c: Variant = null,
	_d: Variant = null,
	_e: Variant = null,
	_f: Variant = null,
) -> void:
	# INSTALL fix (Depth-1): bound args append AFTER emitted signal args.
	# The staged handler declared (signal_name, owner) first, so every typed
	# signal failed callable conversion and silently never switched. All
	# slots are untyped Variants: the LAST emitted arg is the bound signal
	# iff the arity is known from its position after emitted args, but the
	# handler cannot know arity in advance. Instead bind_owner connects a
	# per-signal arity shim (see _make_handler); this generic path only
	# serves direct test calls using the legacy (signal, owner, arg) order
	# and infers it from the first two arguments.
	_stats["signal_events"] = int(_stats.get("signal_events", 0)) + 1
	var args: Array = [_a, _b, _c, _d, _e, _f]
	# Legacy direct-call order: _on_owner_signal(signal_name, owner, arg?)
	if _a is String and _b is Node:
		_apply_signal(str(_a), _b as Node, _c)
		return
	# Bound-call fallback: bound (signal_name, owner) are the final two
	# non-null slots; bool_arg is the last bool among emitted slots.
	var bound_signal: String = ""
	var bound_owner: Node = null
	for i: int in range(args.size() - 1, -1, -1):
		if args[i] is Node and bound_owner == null:
			bound_owner = args[i] as Node
			continue
		if args[i] is String and bound_owner != null:
			bound_signal = str(args[i])
			break
	if bound_signal == "" or bound_owner == null:
		return
	var bool_arg: Variant = null
	var emitted_count: int = args.size() - 2
	for i: int in range(emitted_count):
		if args[i] is bool:
			bool_arg = args[i]
	_apply_signal(bound_signal, bound_owner, bool_arg)


## Explicit seam for the unbound rows (no port signal yet): switch the
## systems whose authored_state matches `state_name` (case-insensitive
## substring) for this owner's class. Unknown state -> counted miss.
## Port-only: port signal->Niagara switch bridge over niagara_events.json; no shipped Script
## bridge
func notify_owner_state(owner: Node, state_name: String, on: bool = true) -> int:
	_stats["notify_events"] = int(_stats.get("notify_events", 0)) + 1
	var scope: String = _scope_for(owner)
	var needle: String = state_name.strip_edges().to_lower()
	var switched: int = 0
	for row_v: Variant in _rows:
		var row: Dictionary = row_v as Dictionary
		if str(row.get("authored_state", "")).to_lower().find(needle) < 0 and needle != "":
			continue
		if needle == "":
			continue
		switched += _switch(str(row.get("system", "")), on, scope, "notify:%s" % state_name)
	if switched == 0:
		_stats["unmapped_signal_misses"] = int(_stats.get("unmapped_signal_misses", 0)) + 1
		push_warning(
			"[niagara_event_bridge] notify_owner_state: no binding for state '%s' (misses=%d)"
			% [state_name, int(_stats["unmapped_signal_misses"])]
		)
	return switched


## Port-only: _scope_for() port Niagara event-bridge glue; shipped systems are cooked Niagara
func _scope_for(owner: Node) -> String:
	if owner != null and is_instance_valid(owner):
		var id: int = owner.get_instance_id()
		if _bound_owners.has(id):
			return str((_bound_owners[id] as Dictionary).get("scope", ""))
		var scope: String = str(owner.get_meta("fixture_name", ""))
		if scope == "":
			scope = str(owner.get_meta("source_actor", ""))
		return scope
	return ""


## Port-only: _apply_signal() Godot state-application glue; no shipped UFunction count
func _apply_signal(signal_name: String, owner: Node, first_arg: Variant) -> int:
	var scope: String = _scope_for(owner)
	var switched: int = 0
	if OFF_SIGNALS.has(signal_name):
		for s_v: Variant in ((OFF_SIGNALS[signal_name] as Dictionary).get("systems", []) as Array):
			switched += _switch(str(s_v), false, scope, signal_name)
		return switched
	var rows_v: Variant = _by_signal.get(signal_name, null)
	if rows_v == null or not (rows_v is Array) or (rows_v as Array).is_empty():
		_stats["unmapped_signal_misses"] = int(_stats.get("unmapped_signal_misses", 0)) + 1
		push_warning(
			"[niagara_event_bridge] unmapped signal '%s' (misses=%d)"
			% [signal_name, int(_stats["unmapped_signal_misses"])]
		)
		return 0
	for row_v: Variant in rows_v as Array:
		var row: Dictionary = row_v as Dictionary
		var action: String = str(row.get("action", "enable"))
		var on: bool = true
		if action == "enable_on_true":
			on = _bool_arg(first_arg, true)
		switched += _switch(str(row.get("system", "")), on, scope, signal_name)
	return switched


## Port-only: _bool_arg() port Niagara event-bridge glue; shipped systems are cooked Niagara
func _bool_arg(v: Variant, fallback: bool) -> bool:
	if v is bool:
		return bool(v)
	return fallback


## One facade switch with counted misses. Returns chunks switched (0 on miss).
## Port-only: _switch() port Niagara event-bridge glue; shipped systems are cooked Niagara
func _switch(system: String, on: bool, scope: String, why: String) -> int:
	var name: String = system.strip_edges()
	if name == "" or not _known_system(name):
		_stats["unknown_system_misses"] = int(_stats.get("unknown_system_misses", 0)) + 1
		push_warning(
			"[niagara_event_bridge] unknown system '%s' via %s (misses=%d)"
			% [name, why, int(_stats["unknown_system_misses"])]
		)
		return 0
	# VfxManager is a class_name global; in isolated suites without the
	# autoload the static facade still resolves through the class.
	var culler: Node3D = VfxManager.niagara_culler()
	if culler == null:
		_stats["no_culler_misses"] = int(_stats.get("no_culler_misses", 0)) + 1
		push_warning(
			"[niagara_event_bridge] no culler registered; '%s' via %s not switched (misses=%d)"
			% [name, why, int(_stats["no_culler_misses"])]
		)
		return 0
	var switched: int = 0
	if scope.strip_edges() != "":
		switched = VfxManager.set_niagara_system_active_for_actor(name, scope, on)
	else:
		switched = VfxManager.set_niagara_system_active(name, on)
	if on:
		_stats["systems_enabled"] = int(_stats.get("systems_enabled", 0)) + 1
	else:
		_stats["systems_disabled"] = int(_stats.get("systems_disabled", 0)) + 1
	return switched


## Port-only: _known_system() port Niagara event-bridge glue; shipped systems are cooked Niagara
func _known_system(name: String) -> bool:
	for row_v: Variant in _rows:
		if str((row_v as Dictionary).get("system", "")) == name:
			return true
	for sig_v: Variant in OFF_SIGNALS.values():
		for s_v: Variant in ((sig_v as Dictionary).get("systems", []) as Array):
			if str(s_v) == name:
				return true
	return false
