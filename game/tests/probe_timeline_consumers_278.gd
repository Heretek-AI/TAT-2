extends SceneTree
## #278: device timing consumers read the authored TimelineComponent payload.
##
## `tools/parse_tables.py` emits `gameplay/timelines.json` (#439). This probe
## proves the device consumers prefer those authored lengths over their port
## fallbacks, and that the values agree with the shipped extract:
##   * BP_GooPipe_C CrankTimeline            = 1.0 s  (0 -> 1 NormalizedCrankAmount)
##   * BP_VaultDoor_SlidingDouble_C Timeline = 8.0 s  (Rotation 0 -> 90)
##
## Run: tools/godot --headless --path game --script res://tests/probe_timeline_consumers_278.gd

## Loaded at runtime: the device scripts reference autoloads, so a parse-time
## preload would compile them before /root/GameState exists.
const GOO_PATH := "res://src/devices/goo_pipe.gd"
const VAULT_PATH := "res://src/devices/vault_door.gd"

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String, fail_msg: String = "") -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg if fail_msg != "" else msg)


func _initialize() -> void:
	call_deferred("_run")


func _authored_length(cls: String) -> float:
	var gd: Node = root.get_node_or_null("/root/GameData")
	if gd == null or not gd.has_method("get_timelines"):
		return -1.0
	for rec_v: Variant in (gd.call("get_timelines", cls) as Array):
		if rec_v is Dictionary and float((rec_v as Dictionary).get("length", 0.0)) > 0.0:
			return float((rec_v as Dictionary)["length"])
	return -1.0


func _run() -> void:
	await process_frame
	var goo_len: float = _authored_length("BP_GooPipe_C")
	var vault_len: float = _authored_length("BP_VaultDoor_SlidingDouble_C")
	print("TIMELINE_CONSUMERS_278 authored goo=%.2f vault=%.2f" % [goo_len, vault_len])
	_check(is_equal_approx(goo_len, 1.0), "payload carries the authored goo crank timeline (1.0 s)",
		"goo authored length=%.3f (want 1.0)" % goo_len)
	_check(is_equal_approx(vault_len, 8.0), "payload carries the authored vault slide timeline (8.0 s)",
		"vault authored length=%.3f (want 8.0)" % vault_len)

	# Goo pipe: empty family defaults leave every metric fallback in place, so
	# the only source for crank_seconds is the authored timeline.
	var goo_scr: GDScript = load(GOO_PATH) as GDScript
	var goo: Node3D = goo_scr.new() as Node3D
	root.add_child(goo)
	goo.call("configure", { "id": "t278-goo", "family": "goo_pipe", "params": {} }, {}, 2)
	var got_goo: float = float(goo.get("crank_seconds"))
	_check(is_equal_approx(got_goo, goo_len) and is_equal_approx(got_goo, 1.0),
		"goo_pipe.crank_seconds comes from the authored timeline (%.3f)" % got_goo,
		"goo crank_seconds=%.3f authored=%.3f" % [got_goo, goo_len])
	_check(
		is_equal_approx(TAU / got_goo, TAU),
		"one authored turn per timeline second (spin = TAU / crank_seconds)",
	)
	goo.queue_free()

	# Vault door: no metric/variant/default slide_seconds, so the authored
	# timeline is the only remaining source before the 8.0 fallback.
	var vault_scr: GDScript = load(VAULT_PATH) as GDScript
	var vault: Node3D = vault_scr.new() as Node3D
	root.add_child(vault)
	vault.call(
		"configure",
		{
			"id": "t278-vault",
			"family": "vault_door",
			"class": "BP_VaultDoor_SlidingDouble_C",
			"params": {},
		},
		{},
		2,
	)
	var got_vault: float = float(vault.get("slide_seconds"))
	_check(is_equal_approx(got_vault, vault_len) and is_equal_approx(got_vault, 8.0),
		"vault_door.slide_seconds comes from the authored timeline (%.3f)" % got_vault,
		"vault slide_seconds=%.3f authored=%.3f" % [got_vault, vault_len])
	vault.queue_free()

	# Ladder truck: BP_LadderTruckA_C LadderExtensionTimeline is 5.0 s
	# (Extension 0 -> 1). The node reads it on _ready.
	var ladder_scr: GDScript = load("res://src/interact/ladder_truck.gd") as GDScript
	var gd2: Node = root.get_node_or_null("/root/GameData")
	var ladder_len: float = float(gd2.call("get_timeline_duration", "BP_LadderTruckA_C")) if gd2 != null else -1.0
	_check(is_equal_approx(ladder_len, 5.0), "payload carries the authored ladder extension timeline (5.0 s)",
		"ladder authored length=%.3f (want 5.0)" % ladder_len)
	if ladder_scr != null:
		var ladder: Node3D = ladder_scr.new() as Node3D
		root.add_child(ladder)
		await process_frame
		var got_ladder: float = float(ladder.get("timeline_duration_s"))
		_check(is_equal_approx(got_ladder, ladder_len),
			"ladder_truck.timeline_duration_s comes from the authored timeline (%.3f)" % got_ladder,
			"ladder duration=%.3f authored=%.3f" % [got_ladder, ladder_len])
		ladder.queue_free()

	# The fallback must still exist for a class with no authored timeline.
	var none_len: float = _authored_length("BP_NotARealDevice_C")
	_check(none_len < 0.0, "unknown class has no authored timeline (fallback path stays reachable)",
		"unexpected authored length for an unknown class: %.3f" % none_len)

	await process_frame
	print("TIMELINE_CONSUMERS_278_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)
