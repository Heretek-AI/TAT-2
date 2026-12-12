extends SceneTree
## Sprint Wave-3 Lane B device suite: one power policy (H4-F1), foyer beam
## data gap (H2-1), turret cyan arc removal (H2-2).
##
## Power policy (port-wide, Wave-3): ONLY an explicit `require=true` gates a
## device; `require=null` is ungated. Authored truth: LightBeam/Plate CDOs
## author `_requirePowerToTrigger=true`; turret/vault author
## `_requirePowerSource=false`; alarm_eye/noise_alarm CDOs author NO flag.
## Live census on devices_runtime.json: alarm_eye null-require 181,
## noise_alarm null-require 136 (all ungated under this policy); every
## pressure_plate and live light_beam record authors explicit true.
##
## H2-1: guildhall BP_Detector_LightBeam_C_17/_18/_20 are
## {require:true, source:null, edges:0} with 8 actions each. Extracted
## truth (extracted/json/Maps/Guildhall/Guildhall_Gameplay.json): their
## TATElectricalDeviceComponent serializes NO `_powerSource` (working
## guildhall beams serialize `_powerSource` -> BP_PowerSupply_Wall_C_*).
## No source id is invented; authored require=true semantics are kept and
## the gap is pinned here for the tracking issue. KF090 (crypt tripwires,
## 28:00) does not prove these foyer beams live, so no fail-open.
##
## H2-2: the per-shot cyan electric arc is invented (fire_vfx.binding=
## "unplaced"; KF053 cyan = guard baton). The KF051 muzzle flash stays.
##
## Run: tools/godot --headless --path game --script res://tests/test_devices_power_defaults.gd

const DEVICES_JSON := "res://data/generated/gameplay/devices_runtime.json"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _turret_defaults() -> Dictionary:
	return {
		"metric": {
			"sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0,
			"pov_backward_m": 0.5, "fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
		},
		"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.25],
		"reset_seconds": 10.0, "projectile": {
			"speed_m_s": 40.0, "damage": 10.0, "life_seconds": 30.0,
		},
		"variants": { "BP_SecurityTurret_C": { "metric": { "starts_on": true } } },
	}


func _count_named(node: Node, what: String) -> int:
	var n: int = 0
	for c: Node in node.find_children(what, "", true, false):
		n += 1
	return n


func _run() -> void:
	await process_frame
	var alarm_scr: GDScript = load("res://src/devices/alarm_eye.gd") as GDScript
	var noise_scr: GDScript = load("res://src/devices/noise_alarm.gd") as GDScript
	var plate_scr: GDScript = load("res://src/devices/pressure_plate.gd") as GDScript
	var beam_scr: GDScript = load("res://src/devices/security_beam.gd") as GDScript
	var turret_scr: GDScript = load("res://src/devices/security_turret.gd") as GDScript
	_check(alarm_scr != null and noise_scr != null and plate_scr != null and beam_scr != null and turret_scr != null,
		"all five device scripts load", "a device script failed to load")

	var families: Array = [
		["alarm_eye", alarm_scr, "BP_MagicAlarm_C"],
		["noise_alarm", noise_scr, "BP_Trap_Action_NoiseAlarm_C"],
		["pressure_plate", plate_scr, "BP_Detector_PressurePlate_C"],
		["light_beam", beam_scr, "BP_Detector_LightBeam_C"],
	]

	# H4-F1: null require is ungated for every consumer family; an unpowered
	# device with null require must still be able to trigger.
	for fam_v: Array in families:
		var fam: String = str(fam_v[0])
		var scr: GDScript = fam_v[1] as GDScript
		var cls: String = str(fam_v[2])
		var dev: Node3D = scr.new() as Node3D
		root.add_child(dev)
		dev.call("configure", {
			"id": "w3b-null-" + fam, "family": fam, "class": cls, "params": {},
			"power": { "source": "w3b/Wall", "require": null, "edges": 1 },
		}, {}, 2)
		_check(bool(dev.get("power_required")) == false,
			"H4-F1 %s null require -> ungated (power_required=false)" % fam,
			"H4-F1 %s null require coerced to %s (want false)" % [
				fam,
				str(dev.get("power_required")),
			])
		dev.set("alive", true)
		dev.set("awake", true)
		dev.set("_powered", false)
		_check(bool(dev.call("can_trigger")) == true,
			"H4-F1 %s unpowered null-require device still triggers" % fam,
			"H4-F1 %s can_trigger=false while unpowered with null require" % fam)
		dev.queue_free()

	# H4-F1: explicit require=true still gates (authored detector truth).
	for fam_v: Array in families:
		var fam: String = str(fam_v[0])
		var scr: GDScript = fam_v[1] as GDScript
		var cls: String = str(fam_v[2])
		var dev: Node3D = scr.new() as Node3D
		root.add_child(dev)
		dev.call("configure", {
			"id": "w3b-true-" + fam, "family": fam, "class": cls, "params": {},
			"power": { "source": "w3b/Wall", "require": true, "edges": 1 },
		}, {}, 2)
		dev.set("alive", true)
		dev.set("awake", true)
		dev.set("_powered", false)
		_check(bool(dev.get("power_required")) == true and bool(dev.call("can_trigger")) == false,
			"H4-F1 %s explicit require=true gates while unpowered" % fam,
			"H4-F1 %s explicit true: required=%s can_trigger=%s" % [
				fam,
				str(dev.get("power_required")),
				str(dev.call("can_trigger")),
			])
		dev.queue_free()

	# Census + H2-1 foyer gap pin against shipped generated data.
	var doc: Variant = null
	if FileAccess.file_exists(DEVICES_JSON):
		doc = JSON.parse_string(FileAccess.get_file_as_string(DEVICES_JSON))
	_check(
		doc is Dictionary,
		"devices_runtime.json parses",
		"devices_runtime.json missing/unparseable",
	)
	var alarm_null: int = 0
	var noise_null: int = 0
	var foyer: Array = []
	if doc is Dictionary:
		for map_v: Variant in (doc as Dictionary).get("maps", {}).values():
			for rec_v: Variant in (map_v as Dictionary).get("devices", []):
				if not (rec_v is Dictionary):
					continue
				var rec: Dictionary = rec_v as Dictionary
				var fam: String = str(rec.get("family", ""))
				var pw: Dictionary = rec.get("power", {}) as Dictionary
				if fam == "alarm_eye" and pw.get("require", null) == null:
					alarm_null += 1
				elif fam == "noise_alarm" and pw.get("require", null) == null:
					noise_null += 1
				elif fam == "light_beam" and pw.get("source", null) == null:
					foyer.append(rec)
	_check(
		alarm_null == 181,
		"census: 181 alarm_eye null-require records (now ungated)",
		"census alarm_null=%d want 181" % alarm_null,
	)
	_check(
		noise_null == 136,
		"census: 136 noise_alarm null-require records (now ungated)",
		"census noise_null=%d want 136" % noise_null,
	)
	_check(
		foyer.size() == 3,
		"H2-1 census: exactly 3 sourceless light_beams",
		"H2-1 sourceless beams=%d want 3" % foyer.size(),
	)
	var foyer_ids: Array = []
	for rec_v: Variant in foyer:
		var rec: Dictionary = rec_v as Variant
		foyer_ids.append(str(rec.get("actor", "")))
		var pw: Dictionary = rec.get("power", {}) as Dictionary
		_check(bool(pw.get("require", false)) == true and pw.get("source", null) == null \
			and int(pw.get("edges", -1)) == 0 and (rec.get("actions", []) as Array).size() == 8,
			"H2-1 %s is {require:true, source:null, edges:0, 8 actions}" % str(rec.get("actor", "")),
			"H2-1 %s power=%s actions=%d" % [
				str(rec.get("actor", "")),
				str(pw),
				(rec.get("actions", []) as Array).size(),
			])
	_check(foyer_ids.has("BP_Detector_LightBeam_C_17") and foyer_ids.has("BP_Detector_LightBeam_C_18") and foyer_ids.has("BP_Detector_LightBeam_C_20"),
		"H2-1 sourceless set is exactly _17/_18/_20", "H2-1 ids=%s" % str(foyer_ids))

	# H2-1 consumer semantics: authored require=true + no source keeps the
	# beam dark/untriggerable. No source id is invented to rescue it.
	var beam: Node3D = beam_scr.new() as Node3D
	root.add_child(beam)
	beam.call("configure", {
		"id": "w3b-foyer", "family": "light_beam", "class": "BP_Detector_LightBeam_C",
		"params": { "BeamLength": 540.364014 },
		"power": { "source": null, "require": true, "edges": 0 },
	}, { "light_beam": { "metric": { "trigger_seconds": 0.5, "reset_seconds": 0.2, "radius_m": 0.1, "beam_length_default_m": 10.0 } } }, 2)
	beam.set("alive", true)
	beam.set("awake", true)
	_check(bool(beam.get("power_required")) == true and bool(beam.get("_powered")) == false and bool(beam.call("can_trigger")) == false,
		"H2-1 consumer: sourceless require=true foyer beam stays dark (authored semantics, no invented source)",
		"H2-1 consumer required=%s powered=%s can_trigger=%s" % [
			str(beam.get("power_required")),
			str(beam.get("_powered")),
			str(beam.call("can_trigger")),
		])
	beam.queue_free()

	# H2-2: a turret shot emits the KF051 muzzle flash and NO cyan arc.
	var host := Node3D.new()
	root.add_child(host)
	var turret: Node3D = turret_scr.new() as Node3D
	host.add_child(turret)
	turret.call("configure", {
		"id": "w3b-turret", "family": "turret", "class": "BP_SecurityTurret_C",
		"params": { "variant": "base" },
		"power": { "source": "w3b/Wall", "require": false, "edges": 1 },
	}, _turret_defaults(), 2)
	await process_frame
	turret.call("_fire")
	await process_frame
	var arcs: int = _count_named(host, "ElectricArc")
	var flashes: int = _count_named(host, "MuzzleFlash")
	_check(arcs == 0, "H2-2 turret shot emits no cyan electric arc (got %d)" % arcs,
		"H2-2 turret shot emitted %d ElectricArc nodes (invented arc still live)" % arcs)
	_check(flashes >= 1, "H2-2 KF051 muzzle flash still fires (got %d)" % flashes,
		"H2-2 muzzle flash missing (got %d)" % flashes)
	host.queue_free()

	await process_frame
	print("DEVICES_POWER_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
