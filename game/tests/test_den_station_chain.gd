extends SceneTree
## Issue #98: Thieves Den station-chain regression gate (headless, no mission load).
##
## The Den hub exposes two interactable stations: the rolltop-desk ledger
## ([F] READ LEDGER -> LedgerUI journal/black-market) and the map table
## ([F] ENTER MATCH -> ContractTableUI). The runtime reach of the ledger is
## pinned by probe_den_spawn.gd (S06 legal/negative poses against the authored
## 1.75 m capsule-centre range); this suite pins the rest of the chain without
## booting a mission, so a broken prompt, a missing group tag, or an unwired
## mission-controller handoff fails here instead of hiding behind the DEN_SPAWN
## spawn-position gate:
##
##   * both station scripts exist, extend Area3D, and resolve their exact
##     prompts through the live InputGlyphs/UIStrings path;
##   * both stations open the correct UI (ledger -> open_ledger_ui,
##     map table -> open_contract_table_ui);
##   * mission_controller.gd wires both stations (preloaded scripts,
##     DenMapTableArea/DenLedgerArea nodes, interactables group, interaction
##     points);
##   * contract_table_ui.gd still exposes the deploy flow the map table opens
##     (mission_selected/deploy_requested signals).
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_den_station_chain.gd

const LEDGER_SCRIPT := "res://src/missions/den_interactables/den_ledger_area.gd"
const MAP_TABLE_SCRIPT := "res://src/missions/den_interactables/den_map_table_area.gd"
const MISSION_CONTROLLER_SRC := "res://src/missions/mission_controller.gd"
const CONTRACT_TABLE_SRC := "res://src/ui/contract_table_ui.gd"

var _fails: int = 0
var _checks: int = 0


func _init() -> void:
	call_deferred("_run")


func _check(ok: bool, name: String, detail: String = "") -> void:
	_checks += 1
	if ok:
		print("  ok: ", name, (" " + detail) if detail != "" else "")
	else:
		_fails += 1
		printerr("  FAIL: ", name, (" " + detail) if detail != "" else "")


func _run() -> void:
	# Pin the keyboard glyphs this suite asserts (a connected gamepad can emit
	# a startup joypad event and flip the device, as in probe_den_spawn.gd).
	InputGlyphs.set_device("kb")

	# D1-D2: the station scripts resolve their exact prompts through the live
	# formatting path (InputGlyphs.prompt + UIStrings), not hardcoded strings.
	var ledger_scr: GDScript = load(LEDGER_SCRIPT) as GDScript
	var table_scr: GDScript = load(MAP_TABLE_SCRIPT) as GDScript
	_check(ledger_scr != null, "D1 ledger station script loads", LEDGER_SCRIPT)
	_check(table_scr != null, "D2 map-table station script loads", MAP_TABLE_SCRIPT)

	var ledger: Area3D = null
	var table: Area3D = null
	if ledger_scr != null:
		ledger = ledger_scr.new() as Area3D
	if table_scr != null:
		table = table_scr.new() as Area3D
	_check(ledger is Area3D, "D3 ledger station is an Area3D interactable",
		"node=%s" % str(ledger))
	_check(table is Area3D, "D4 map-table station is an Area3D interactable",
		"node=%s" % str(table))

	var ledger_prompt: String = str(ledger.call("get_interact_prompt")) if ledger != null else ""
	var table_prompt: String = str(table.call("get_interact_prompt")) if table != null else ""
	_check(ledger_prompt.find("READ LEDGER") >= 0, "D5 ledger prompt is READ LEDGER",
		"prompt='%s'" % ledger_prompt)
	_check(table_prompt.find("ENTER MATCH") >= 0, "D6 map-table prompt is ENTER MATCH",
		"prompt='%s'" % table_prompt)

	# D7-D8: each station script hands off to the correct mission-controller UI
	# entry point (source pin; the runtime call needs a live mission).
	var ledger_src: String = FileAccess.get_file_as_string(LEDGER_SCRIPT)
	var table_src: String = FileAccess.get_file_as_string(MAP_TABLE_SCRIPT)
	_check(ledger_src.find("open_ledger_ui") >= 0, "D7 ledger station calls open_ledger_ui",
		LEDGER_SCRIPT)
	_check(table_src.find("open_contract_table_ui") >= 0, "D8 map-table station calls open_contract_table_ui",
		MAP_TABLE_SCRIPT)

	# D9-D11: the mission controller builds both stations as interactables with
	# an explicit interaction point (source pin; placement/reach is runtime).
	var mc_src: String = FileAccess.get_file_as_string(MISSION_CONTROLLER_SRC)
	_check(mc_src.find("DenLedgerAreaScript") >= 0 and mc_src.find("DenMapTableAreaScript") >= 0,
		"D9 mission controller preloads both Den station scripts")
	_check(mc_src.find("DenLedgerArea") >= 0 and mc_src.find("DenMapTableArea") >= 0
		and mc_src.find("interactables") >= 0,
		"D10 mission controller spawns both stations into the interactables group")
	_check(mc_src.find("open_ledger_ui") >= 0 and mc_src.find("open_contract_table_ui") >= 0,
		"D11 mission controller exposes both station UI entry points")

	# D12: the map-table target UI still exposes the deploy flow the station
	# opens (source pin; full UI behaviour is covered by the ledger/contract
	# suites and the P5 capture).
	var ct_src: String = FileAccess.get_file_as_string(CONTRACT_TABLE_SRC)
	_check(ct_src.find("mission_selected") >= 0 and ct_src.find("deploy_requested") >= 0,
		"D12 contract table exposes the mission_selected/deploy_requested flow")

	if ledger != null:
		ledger.queue_free()
	if table != null:
		table.queue_free()

	print("DEN_STATION_CHAIN %s checks=%d fails=%d" % [
		"PASS" if _fails == 0 else "FAIL", _checks, _fails])
	quit(0 if _fails == 0 else 1)
