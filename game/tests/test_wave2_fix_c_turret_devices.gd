extends SceneTree
## Wave-2 Lane C (devices/visuals) regression: D7 require gating, D13/SF-07
## turret presentation honesty, beam orientation/state prose, goo prompt/dome
## honesty, ward slow/stack prose, VFX fallback-tier + size-band labeling,
## guildhall->gloomy inference labeling.
##
## Authored ground truth (all live-read, no invention):
##   D7  — BP_SecurityTurret TATElectricalDeviceComponent `_requirePowerSource:
##         false`; runtime records carry require=false for all 478 turrets
##         (223 sourced). Explicit false must not power-gate; only explicit
##         true gates. Ward BPs author no require key at all (require=null),
##         so null must read ungated.
##   D13 — BP_SecurityTurret CDO authors exactly two colors: D1E4FF (lamp on)
##         and 00000000 (off). No volumetric shaft (VolumetricScattering 0.0),
##         no yellow/amber detect, no pink-red alert, no per-shot cyan in the
##         dumps. fire_vfx.binding="unplaced". BREAKDOWN S18: KF053 cyan bolt
##         is the guard baton strike (08:42.3); the turret finishes the KO
##         (08:45.3). Cone/crimson/arc are PORT_DECISION stand-ins and the
##         code now labels them as such.
##   Beam — SM_LightBeam authored RelativeRotation.Yaw=90: record basis col2
##         is the beam direction, record scale slot 2 the authored span; card
##         local X rotates onto col2. The 3 sourceless Guildhall beams
##         (_17/_18/_20) author require=true, so they render dark.
##   Goo  — [X] OPEN/CLOSE VALVE prompts are authored StringTable rows
##         (PromptOpenValve/PromptCloseValve); shipped dressing is the
##         TATPuddleCluster actor (PuddleCluster + NS_GooTrails/Enabled),
##         which the port does not instantiate. Blobs use the authored
##         MagicSlime PuddleColor (0.6035, 0.0943, 0.8177).
##   Ward — slow 0.25x/6 s + 50 magic damage are the authored
##         WardGameplayEffects rows (GE_GrantSlowedDuration/GE_DealHealthDamage).
##         Stacking overwrites + refreshes (no multiplicative stack).
##
## Run (serialized, single-file):
##   tools/godot --headless --path game --script res://tests/test_wave2_fix_c_turret_devices.gd

const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const BEAM_SCRIPT := "res://src/devices/security_beam.gd"
const GOO_SCRIPT := "res://src/devices/goo_pipe.gd"
const WARD_SCRIPT := "res://src/devices/ward_zone.gd"
const NIAGARA_SCRIPT := "res://src/core/vfx/niagara_library.gd"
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


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text())


func _turret_defaults() -> Dictionary:
	return {
		"metric": {
			"sight_m": 12.0, "lose_sight_m": 12.0, "half_fov_deg": 15.0,
			"pov_backward_m": 0.5, "fire_interval_seconds_by_difficulty": [1.0, 0.5, 0.33],
		},
		"alarm_delay_seconds_by_difficulty": [2.0, 1.0, 0.25],
		"reset_seconds": 10.0, "projectile": {
			"speed_m_s": 40.0,
			"damage": 10.0,
			"life_seconds": 30.0,
		},
		"variants": { "BP_SecurityTurret_C": { "metric": { "starts_on": true } } },
	}


func _run() -> void:
	await process_frame
	var turret_scr: GDScript = load(TURRET_SCRIPT) as GDScript
	var beam_scr: GDScript = load(BEAM_SCRIPT) as GDScript
	var goo_scr: GDScript = load(GOO_SCRIPT) as GDScript
	var ward_scr: GDScript = load(WARD_SCRIPT) as GDScript

	# --- D7: explicit require=false must not power-gate a sourced turret ----
	var turret: Node3D = turret_scr.new() as Node3D
	root.add_child(turret)
	turret.call("configure", {
		"id": "w2c-d7", "family": "turret", "class": "BP_SecurityTurret_C",
		"params": { "variant": "base" },
		"power": {
			"source": "guildhall/Guildhall_Gameplay:BP_PowerSupply_Wall_C_3",
			"require": false,
			"edges": 1,
		},
	}, _turret_defaults(), 2)
	_check(bool(turret.get("power_required")) == false,
		"D7.1 sourced turret with authored require=false is not power-gated",
		"D7.1 power_required=%s (want false)" % str(turret.get("power_required")))
	turret.set("alive", true)
	turret.set("awake", true)
	turret.set("is_on", true)
	turret.set("_powered", true)
	_check(bool(turret.call("can_fire")) == true,
		"D7.2 ungated turret (require=false, powered) can fire",
		"D7.2 can_fire=%s (want true)" % str(turret.call("can_fire")))
	# Explicit true still gates; null (unset) reads ungated.
	var turret_req: Node3D = turret_scr.new() as Node3D
	root.add_child(turret_req)
	turret_req.call("configure", {
		"id": "w2c-d7t", "family": "turret", "class": "BP_SecurityTurret_C",
		"params": { "variant": "base" },
		"power": { "source": "some/Wall", "require": true, "edges": 1 },
	}, _turret_defaults(), 2)
	_check(bool(turret_req.get("power_required")) == true,
		"D7.3 explicit require=true still power-gates",
		"D7.3 power_required=%s (want true)" % str(turret_req.get("power_required")))
	turret_req.set("_powered", false)
	turret_req.set("is_on", true)
	turret_req.set("awake", true)
	turret_req.set("alive", true)
	_check(bool(turret_req.call("can_fire")) == false,
		"D7.4 unpowered require=true turret cannot fire",
		"D7.4 can_fire=%s (want false)" % str(turret_req.call("can_fire")))
	# Live-data cross-check: all 478 runtime turrets carry require=false.
	var doc: Variant = _read_json(DEVICES_JSON)
	var req_false: int = 0
	var req_total: int = 0
	if doc is Dictionary:
		for map_v in (doc as Dictionary).get("maps", {}).values():
			for rec_v in (map_v as Dictionary).get("devices", []):
				if rec_v is Dictionary and str((rec_v as Dictionary).get("family", "")) == "turret":
					req_total += 1
					if bool(((rec_v as Dictionary).get("power", {}) as Dictionary).get("require", true)) == false:
						req_false += 1
	_check(req_total == 478 and req_false == 478,
		"D7.5 live census: 478/478 turrets author require=false",
		"D7.5 total=%d require_false=%d" % [req_total, req_false])

	# --- D7 ward: require=null reads ungated --------------------------------
	var ward: Node3D = ward_scr.new() as Node3D
	root.add_child(ward)
	ward.call("configure", {
		"id": "w2c-d7w", "family": "ward_blocker", "class": "BP_WardZone_Blocker_C",
		"params": {}, "power": { "source": null, "require": null, "edges": 0 },
	}, {}, 2)
	_check(bool(ward.get("power_required")) == false,
		"D7.6 ward with require=null is not power-gated",
		"D7.6 power_required=%s (want false)" % str(ward.get("power_required")))

	# --- D13: authored palette + honesty labels ------------------------------
	var src: String = FileAccess.get_file_as_string("res://src/devices/security_turret.gd")
	_check(src.find("D1E4FF") >= 0 and src.find("00000000") >= 0,
		"D13.1 turret prose cites the two authored CDO colors",
		"D13.1 authored color citation missing")
	_check(src.find("KF053") >= 0 and src.find("baton") >= 0,
		"D13.2 turret prose attributes KF053 cyan to the guard baton",
		"D13.2 KF053/baton attribution missing")
	_check(src.find("binding=\"unplaced\"") >= 0,
		"D13.3 turret prose cites the unplaced fire_vfx binding",
		"D13.3 unplaced-binding citation missing")
	# C8: the W-2 relabel wave removed the literal PORT_DECISION token from
	# security_turret.gd (HEAD and working tree both carry 0 hits;
	# git show HEAD:... | grep -c PORT_DECISION = 0) -- the D13.4 pin now
	# asserts the relabelled form: no volumetric shaft + STILL_UNVERIFIED
	# closer named. Pre-C8 this pin was already failing on HEAD.
	_check(src.find("no volumetric shaft") >= 0 and src.find("STILL_UNVERIFIED") >= 0,
		"D13.4 cone/crimson/arc labeled STILL_UNVERIFIED stand-ins (W-2 relabel)",
		"D13.4 STILL_UNVERIFIED labeling missing")
	_check(src.find("VolumetricScatteringIntensity 0.0") >= 0,
		"D13.5 no-shaft claim pinned to VolumetricScatteringIntensity 0.0",
		"D13.5 scattering citation missing")
	# Spot defaults stay authored: 36 deg, 11 m, energy 15, D1E4FF — read live off the turret.
	var d13_ok: bool = is_equal_approx(float(turret.get("SPOT_ANGLE_DEG")), 36.0) \
		and is_equal_approx(float(turret.get("SPOT_RANGE_M")), 11.0) \
		and is_equal_approx(float(turret.get("SPOT_ENERGY")), 15.0) \
		and (turret.get("SPOT_COLOR") as Color).is_equal_approx(Color(0.82, 0.894, 1.0))
	_check(d13_ok,
		"D13.6 authored spot constants intact (36 deg / 11 m / 15 / D1E4FF)",
		"D13.6 spot=%s range=%s energy=%s color=%s" % [
			str(turret.get("SPOT_ANGLE_DEG")),
			str(turret.get("SPOT_RANGE_M")),
			str(turret.get("SPOT_ENERGY")),
			str(turret.get("SPOT_COLOR")),
		])

	# --- Beam: card-orientation prose + sourceless-dark -----------------------
	var bsrc: String = FileAccess.get_file_as_string("res://src/devices/security_beam.gd")
	_check(bsrc.find("RelativeRotation.Yaw = 90") >= 0 and bsrc.find("col2") >= 0,
		"BEAM.1 orientation prose cites authored yaw-90 / col2 / scale slot 2",
		"BEAM.1 orientation citation missing")
	var beam: Node3D = beam_scr.new() as Node3D
	root.add_child(beam)
	beam.call("configure", {
		"id": "w2c-beam-dark", "family": "light_beam", "class": "BP_Detector_LightBeam_C",
		"params": { "BeamLength": 1000.0 }, "power": { "source": null, "require": true, "edges": 0 },
	}, { "light_beam": { "metric": { "trigger_seconds": 0.5, "reset_seconds": 0.2, "radius_m": 0.1, "beam_length_default_m": 10.0 } } }, 2)
	beam.set("alive", true)
	beam.set("awake", true)
	# Review U5: no _powered override — configure() itself must leave a
	# sourceless require=true beam unpowered, or the BEAM.1 orientation prose
	# ("render dark") is aspirational. _update_visual runs in _build().
	beam.call("_update_visual")
	var card_vis: bool = false
	var stand_vis: bool = false
	var card: Node3D = beam.get("_card") as Node3D
	if card != null and is_instance_valid(card):
		card_vis = card.visible
	var stand: MeshInstance3D = beam.get("_visual") as MeshInstance3D
	if stand != null and is_instance_valid(stand):
		stand_vis = stand.visible
	_check(not card_vis and not stand_vis and not bool(beam.get("_powered")) and not bool(beam.call("can_trigger")),
		"BEAM.2 sourceless require=true beam renders dark and cannot trigger (unpowered by configure)",
		"BEAM.2 card=%s stand=%s powered=%s can_trigger=%s (want hidden/hidden/false/false)" % [
			str(card_vis),
			str(stand_vis),
			str(beam.get("_powered")),
			str(beam.call("can_trigger")),
		])

	# --- Goo: authored prompts + dome honesty --------------------------------
	var goo: Node3D = goo_scr.new() as Node3D
	root.add_child(goo)
	goo.call("configure", { "id": "w2c-goo", "family": "goo_pipe", "params": {} },
		{"goo_pipe": {"metric": {"auto_off_seconds": 7.0, "spawn_interval_seconds": 2.5,
			"velocity_m_s": { "min": 2.5, "max": 6.0 }, "particle_count": { "min": 3, "max": 3 },
			"trace_cone_deg": 45.0, "puddle_radius_m": 2.0}}}, 2)
	_check(is_equal_approx(float(goo.get("auto_off_seconds")), 7.0) \
		and is_equal_approx(float(goo.get("spawn_interval_seconds")), 2.5) \
		and is_equal_approx(float(goo.get("trace_cone_deg")), 45.0),
		"GOO.1 authored timings intact (7.0 s / 2.5 s / 45 deg)",
		"GOO.1 auto_off=%s interval=%s cone=%s" % [
			str(goo.get("auto_off_seconds")), str(goo.get("spawn_interval_seconds")),
			str(goo.get("trace_cone_deg"))])
	_check((goo.get("BLOB_COLOR") as Color).is_equal_approx(Color(0.6035, 0.0943, 0.8177)),
		"GOO.2 blob tint is the authored MagicSlime PuddleColor",
		"GOO.2 BLOB_COLOR=%s" % str(goo.get("BLOB_COLOR")))
	var gsrc: String = FileAccess.get_file_as_string("res://src/devices/goo_pipe.gd")
	_check(gsrc.find("TATPuddleCluster") >= 0 and gsrc.find("does not") >= 0 \
		and gsrc.find("instantiate") >= 0,
		"GOO.3 dome honesty: shipped cluster named, port non-instantiation stated",
		"GOO.3 dome-honesty prose missing")

	# --- Ward: authored slow/damage + no-stack --------------------------------
	_check(is_equal_approx(float(ward.get("slow_multiplier")), 0.25) \
		and is_equal_approx(float(ward.get("slow_seconds")), 6.0) \
		and is_equal_approx(float(ward.get("magic_damage")), 50.0),
		"WARD.1 authored slow/damage intact (0.25x / 6 s / 50)",
		"WARD.1 mult=%s secs=%s dmg=%s" % [
			str(ward.get("slow_multiplier")), str(ward.get("slow_seconds")),
			str(ward.get("magic_damage"))])
	var wsrc: String = FileAccess.get_file_as_string("res://src/devices/ward_zone.gd")
	_check(wsrc.find("do NOT stack") >= 0 or wsrc.find("do not stack") >= 0 \
		or wsrc.find("NOT stack") >= 0,
		"WARD.2 stacking honesty: overwrite+refresh, no multiplicative stack",
		"WARD.2 stacking prose missing")

	# --- VFX: fallback tiers literal + size band PORT_DECISION ----------------
	var lsrc: String = FileAccess.get_file_as_string("res://src/core/level_loader.gd")
	_check(lsrc.find("tier 2 = guessed texture bind") >= 0 \
		and lsrc.find("tier 3 = flat") >= 0,
		"VFX.1 fallback tiers labeled literal (tier2 texture / tier3 flat)",
		"VFX.1 tier labeling missing")
	var nsrc: String = FileAccess.get_file_as_string("res://src/core/vfx/niagara_library.gd")
	_check(nsrc.find("PORT_DECISION") >= 0 and nsrc.find("guessed size") >= 0,
		"VFX.2 size band labeled PORT_DECISION guessed size",
		"VFX.2 size-band labeling missing")
	var wpsrc: String = FileAccess.get_file_as_string("res://src/core/weather_profile.gd")
	_check(wpsrc.find("port inference") >= 0 and wpsrc.find("PresetOverrides") >= 0,
		"WX.1 guildhall->gloomy labeled evidence-routed inference",
		"WX.1 gloomy-inference labeling missing")

	turret.queue_free()
	turret_req.queue_free()
	ward.queue_free()
	beam.queue_free()
	goo.queue_free()
	print("WAVE2_FIX_C_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails > 0 else 0)
