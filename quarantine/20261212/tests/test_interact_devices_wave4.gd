extends SceneTree
## Wave 4 w4-interact-devices behavior suite (H-H14 / H-H16 / H-H17 / H-H18,
## H-H24 prompt caps, #348 dash/dodge overlap).
##
## Real nodes, real prompts, real physics/UI state. Every defect branch FAILS
## at the 8b8ab7d0 base (verified while writing: container key gate absent,
## hardcoded [E] caps, gray non-emissive bolt, coexistent dash/dodge flags)
## and PASSES with the lane fix. H-H18 (pressure plate) and the H-H10/H-H14
## door half are pins: they pass at base and guard the already-fixed shape.
##
## Run:
##   flock /tmp/opencode/tat2-godot.lock -c \
##     "timeout 300 tools/godot --headless --path game --script res://tests/test_interact_devices_wave4.gd"

const DOOR_SCRIPT := "res://src/interact/swinging_door.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"
const LOCKABLE_SCRIPT := "res://src/interact/lockpick_table.gd"
const PICKUP_SCRIPT := "res://src/interact/world_pickup.gd"
const THIEF_SCRIPT := "res://src/player/thief_character.gd"
const PROJECTILE_SCRIPT := "res://src/devices/turret_projectile.gd"
const TURRET_SCRIPT := "res://src/devices/security_turret.gd"
const PLATE_SCRIPT := "res://src/devices/pressure_plate.gd"
const VAULT_TAG := "Item.Key.Vault.VaultA"
const VAULT_CLASS := "BP_VaultDoor_Sliding_C"
const CHEST_CLASS := "BP_ChestTrunk_MajorLoot_C"
const DISPLAY_CLASS := "BP_Storefront_DisplayCaseB_MinorLoot_C"

var fails: int = 0
var checks: int = 0
var _spawned: Array[Node] = []
## Autoload access: standalone SceneTree suites resolve /root singletons via
## the tree (the M2 pattern), never bare identifiers.
var _gs: Node = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _track(n: Node) -> Node:
	_spawned.append(n)
	return n


func _initialize() -> void:
	call_deferred("_run")


func _door(entry: Dictionary) -> Node3D:
	var d: Node3D = (load(DOOR_SCRIPT) as GDScript).new() as Node3D
	var full: Dictionary = entry.duplicate()
	if not full.has("pos"):
		full["pos"] = [0.0, 0.0, 0.0]
	if not full.has("basis"):
		full["basis"] = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	d.call("configure", full, null)
	return _track(d) as Node3D


func _container(p_class: String, entry: Dictionary) -> Area3D:
	var c: Area3D = (load(CONTAINER_SCRIPT) as GDScript).new() as Area3D
	var full: Dictionary = entry.duplicate()
	if not full.has("pos"):
		full["pos"] = Vector3.ZERO
	c.call("configure", p_class, full, 0)
	return _track(c) as Area3D


func _run() -> void:
	await process_frame
	_gs = root.get_node_or_null("/root/GameState")
	if _gs != null:
		_gs.set("state", "playing")
		_gs.set("thief_id", "chameleon")
		_gs.set("difficulty", 2)

	# Clear any saved keybind overrides via the InputContext autoload
	# (persist_now=false: save untouched) so prompt assertions see authored
	# bindings. Resolved through the root like _gs: the bare autoload
	# identifier does not resolve in a standalone SceneTree script.
	var input_ctx: Node = root.get_node_or_null("/root/InputContext")
	if input_ctx != null:
		input_ctx.call("set_overrides", {}, false)
	await _run_key_locks()
	await _run_prompts()
	await _run_bottle_carry()
	await _run_dash_dodge()
	_run_bolt()
	await _run_plate()
	await _run_cone_alert()
	_run_w2_labels()
	_finish()


func _run_key_locks() -> void:
	# --- H-H14 container key gate (the live defect at base) -----------------
	var c := _container(
		CHEST_CLASS,
		{ "locked": true, "can_lockpick": false, "key_tag": VAULT_TAG },
	)
	_check(bool(c.get("key_locked")) and not bool(c.get("locked")) and int(c.get("lock_level")) == 0,
		"unpickable + key_tag container is key-locked, never pick-locked (locked=false level=0)",
		"container key shape wrong: key_locked=%s locked=%s level=%s" % [
			str(c.get("key_locked")),
			str(c.get("locked")),
			str(c.get("lock_level")),
		])
	var key_name: String = str(_gs.call("key_display_name_for_tag", VAULT_TAG))
	_check(key_name != "",
		"authored key tag resolves to a non-empty display name (%s)" % key_name,
		"key_display_name_for_tag returned blank for " + VAULT_TAG)
	var want_req: String = "Requires %s to Unlock" % key_name
	_check(str(c.call("get_interact_prompt")) == want_req,
		"key-locked container names its key via the authored KeyRequired row (%s)" % want_req,
		"key-locked container prompt wrong (got '%s', want '%s')" % [
			str(c.call("get_interact_prompt")),
			want_req,
		])
	c.call("interact", null)
	_check(bool(c.get("key_locked")) and not bool(c.get("opened")),
		"interact without the key refuses silently (still locked, still closed)",
		"key-less interact opened or unlocked the container")
	_gs.call("add_stolen_key", "key_vault")
	_check(bool(c.call("_actor_has_key")),
		"generic key_vault opens a specific Item.Key.Vault.* tag (verbatim has_matching_key rule)",
		"has_matching_key rejected the vault key")
	_check(str(c.call("get_interact_prompt")) == "[F] UNLOCK WITH KEY",
		"matching key offers the authored KeyUnlock row ([F] UNLOCK WITH KEY)",
		"key-held prompt wrong (got '%s')" % str(c.call("get_interact_prompt")))
	root.add_child(c)
	await process_frame
	var kids_before: Array = root.get_children()
	c.call("interact", null)
	_check(not bool(c.get("key_locked")) and bool(c.get("opened")),
		"matching key unlocks and opens the container",
		"key-held interact refused (key_locked=%s opened=%s)" % [
			str(c.get("key_locked")),
			str(c.get("opened")),
		])
	(_gs.get("stolen_keys") as Array).erase("key_vault")
	# The unlock spawns the authored loot into the host: park it outside the
	# tree so later reach scans stay hermetic (freed in _finish).
	for kid: Node in root.get_children():
		if not kids_before.has(kid) and kid != c:
			root.remove_child(kid)
			_track(kid)

	# --- Live-data shape: locked pickable chest (FTUE markers carry locked +
	# max_lock_level, NO key_tag, NO can_lockpick) still locks at its cap ----
	var live := _container(CHEST_CLASS, { "locked": true, "max_lock_level": 2 })
	# Sprint Wave-3 W2 (audit 07 P1 #5): cap is a CEILING, never the level
	# (KF109 chest LOCK LEVEL 1 vs cap 3). Level = 1.
	_check(bool(live.get("locked")) and int(live.get("lock_level")) == 1 and not bool(live.get("key_locked")),
		"live marker shape (locked + cap, no key_tag) locks pickable at 1 (cap ceiling, W2)",
		"live container shape regressed: locked=%s level=%s key_locked=%s" % [
			str(live.get("locked")),
			str(live.get("lock_level")),
			str(live.get("key_locked")),
		])

	# --- Sprint Wave-3 W2 (audit 07 P1 #5): unpickable with NO key_tag FAILS
	# CLOSED (shut + error naming the missing opener), still counted. The
	# old stays-open pin encoded the silent-open defect. ------------------
	var excl_before: Dictionary = (load(CONTAINER_SCRIPT) as GDScript).call("unpickable_exclusions")
	var nokey := _container(CHEST_CLASS, { "locked": true, "can_lockpick": false })
	var excl_after: Dictionary = (load(CONTAINER_SCRIPT) as GDScript).call("unpickable_exclusions")
	_check(bool(nokey.get("key_locked")) and bool(nokey.get("locked")) and int(nokey.get("lock_level")) == 1,
		"unpickable container with no KeyTag fails closed shut (no invented key, W2)",
		"key-less unpickable container shape wrong: key_locked=%s locked=%s level=%s" % [
			str(nokey.get("key_locked")),
			str(nokey.get("locked")),
			str(nokey.get("lock_level")),
		])
	_check(int(excl_after.get(CHEST_CLASS, 0)) == int(excl_before.get(CHEST_CLASS, 0)) + 1,
		"key-less unpickable container is still counted under `unpickable`",
		"exclusion counter did not increment")

	# --- H-H14 door half (pin: fixed before Wave 4) --------------------------
	var d := _door({ "class": VAULT_CLASS, "locked": true, "can_lockpick": false, "key_tag": VAULT_TAG })
	_check(bool(d.get("key_locked")) and not bool(d.get("locked")),
		"door key-only shape pinned (key_locked, locked=false)",
		"door key shape regressed")
	_check(str(d.call("get_interact_prompt")) == want_req,
		"door key prompt pinned to the authored KeyRequired row",
		"door key prompt regressed (got '%s')" % str(d.call("get_interact_prompt")))
	root.add_child(d)
	await process_frame
	d.call("interact", null)
	_check(bool(d.get("key_locked")) and not bool(d.get("is_open")),
		"key-less door interact refuses (still locked, still shut)",
		"key-less door interact swung the door")
	_gs.call("add_stolen_key", "Item.Key.Vault.VaultA")
	d.call("interact", null)
	_check(not bool(d.get("key_locked")) and bool(d.get("is_open")),
		"matching key unlocks and swings the door (prompt and outcome agree)",
		"key-held door interact refused")
	# #348 carried acoustic state (verify-only, owned by w4-tests-integrity):
	# is_open flips synchronously on toggle, before the leaf clears collision.
	_check(not bool(d.get("_leaf_disabled")),
		"opening-door acoustic state carried: is_open flips before leaf disable (tests-integrity lane owns the fix)",
		"door leaf state unexpected right after toggle")
	(_gs.get("stolen_keys") as Array).erase("key_vault")
	(_gs.get("stolen_keys") as Array).erase("Item.Key.Vault.VaultA")
	# Keep later prompt sections hermetic: the opened container and the open
	# door stay valid but leave the tree, so reach scans see a clean room.
	if c.is_inside_tree():
		root.remove_child(c)
	if d.is_inside_tree():
		root.remove_child(d)


func _run_prompts() -> void:
	# --- H-H24: every owned prompt is action-keyed on one source line --------
	var door_script: GDScript = load(DOOR_SCRIPT) as GDScript
	# CR457: LOCKABLE_SCRIPT (lockpick_table.gd, RefCounted statics) is not
	# loaded here any more -- its statics are exercised by T1-19-E/T2-15-C,
	# and the deleted door class it replaces offered no prompt instance.
	var _lockable_script_unused: GDScript = load(LOCKABLE_SCRIPT) as GDScript
	var unlocked := _door({ "class": "BP_OldManor_Doorway_4x650_C" })
	_check(str(unlocked.call("get_interact_prompt")) == "[F] OPEN",
		"swinging closed prompt is device-aware ([F] OPEN)",
		"swinging closed prompt wrong (got '%s')" % str(unlocked.call("get_interact_prompt")))
	unlocked.set("is_open", true)
	_check(str(unlocked.call("get_interact_prompt")) == "[F] CLOSE",
		"swinging open prompt is device-aware ([F] CLOSE)",
		"swinging open prompt wrong (got '%s')" % str(unlocked.call("get_interact_prompt")))
	unlocked.call("set_locked", true, 3)
	_check(str(unlocked.call("get_interact_prompt")) == "[F] PICK LOCK (Lv 3)",
		"swinging lock prompt keeps its exact shape ([F] PICK LOCK (Lv 3))",
		"swinging lock prompt wrong (got '%s')" % str(unlocked.call("get_interact_prompt")))
	unlocked.call("set_locked", false, 0)
	unlocked.set("is_open", false)
	_check(str(unlocked.call("get_interact_secondary_prompt")) == "[F] [HOLD] LOCK",
		"swinging secondary prompt is device-aware ([F] [HOLD] LOCK)",
		"swinging secondary prompt wrong (got '%s')" % str(unlocked.call("get_interact_secondary_prompt")))
	# The verb source is the authored row, not a literal: DROP the literal and
	# the Upper-case authored value must agree.
	_check(door_script != null, "door script loads", "door script failed to load")

	# CR457 door-instance fixture: lockpick_table.gd is a RefCounted static
	# helper (no door state/prompts); the prompt shapes live on
	# SwingingDoor. Its prompts are the authored UPPER-case forms
	# (ST_Interactables PromptOpen/Close, device-aware PICK LOCK (Lv N),
	# secondary [HOLD] LOCK) -- the deleted frame-door's sentence-case
	# variants ("Pick Lock (Lv 2) 0%", "Open Door") were never authored.
	var frame_door := _door({ "class": "BP_OldManor_Doorway_4x650_C" })
	frame_door.call("set_locked", true, 2)
	_check(str(frame_door.call("get_interact_prompt")) == "[F] PICK LOCK (Lv 2)",
		"frame-door lock prompt follows the bound interact action ([F] PICK LOCK (Lv 2))",
		"frame-door lock prompt wrong (got '%s')" % str(frame_door.call("get_interact_prompt")))
	frame_door.call("set_locked", false, 0)
	frame_door.set("is_open", false)
	_check(str(frame_door.call("get_interact_prompt")) == "[F] OPEN",
		"frame-door closed prompt follows the bound action ([F] OPEN)",
		"frame-door closed prompt wrong (got '%s')" % str(frame_door.call("get_interact_prompt")))
	frame_door.set("is_open", true)
	_check(str(frame_door.call("get_interact_prompt")) == "[F] CLOSE",
		"frame-door open prompt follows the bound action ([F] CLOSE)",
		"frame-door open prompt wrong (got '%s')" % str(frame_door.call("get_interact_prompt")))
	frame_door.call("set_locked", false, 0)
	frame_door.set("is_open", false)
	_check(str(frame_door.call("get_interact_secondary_prompt")) == "[F] [HOLD] LOCK",
		"frame-door secondary uses the authored NoKeyLock row ([F] [HOLD] LOCK)",
		"frame-door secondary wrong (got '%s')" % str(frame_door.call("get_interact_secondary_prompt")))

	var pickup_script: GDScript = load(PICKUP_SCRIPT) as GDScript
	var kinds: Array = [0, 1, 2, 99]
	var wants: Array = ["[F] Take Bottle", "[F] Refill Tools", "[F] Use Health Pack", "[F] Take"]
	for i: int in range(kinds.size()):
		var pk: Node = (pickup_script.new() as Node)
		_track(pk)
		pk.call("setup", int(kinds[i]), "")
		_check(str(pk.call("get_interact_prompt")) == str(wants[i]),
			"pickup prompt %d is device-aware (%s)" % [int(kinds[i]), str(wants[i])],
			"pickup prompt %d wrong (got '%s')" % [
				int(kinds[i]),
				str(pk.call("get_interact_prompt")),
			])
	InputGlyphs.set_device("pad")
	var pk_pad: Node = (pickup_script.new() as Node)
	_track(pk_pad)
	pk_pad.call("setup", 0, "")
	_check(str(pk_pad.call("get_interact_prompt")) == "[X] Take Bottle",
		"pickup prompt follows the live device ([X] Take Bottle on pad)",
		"pad pickup prompt wrong (got '%s')" % str(pk_pad.call("get_interact_prompt")))
	InputGlyphs.set_device("kb")

	# Thief fallbacks (KO-disguise needs a KO guard; plain fallback needs a
	# prompt-less interactable in reach).
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	var thief: CharacterBody3D = (thief_script.new() as CharacterBody3D)
	root.add_child(thief)
	_track(thief)
	thief.global_position = Vector3(0.0, 0.1, 0.0)
	var dumb := Node3D.new()
	dumb.add_to_group("interactables")
	root.add_child(dumb)
	_track(dumb)
	dumb.global_position = Vector3(0.0, 0.1, -1.0)
	await physics_frame
	await physics_frame
	var found: Node = thief.call("get_nearest_interactable")
	_check(str(thief.call("get_look_interact_prompt")) == "[F] Interact",
		"thief empty-hand fallback follows the bound action ([F] Interact)",
		"thief fallback prompt wrong (got '%s' via '%s')" % [
			str(thief.call("get_look_interact_prompt")),
			str(found),
		])
	root.remove_child(dumb)
	var ko := KOMock.new()
	ko.add_to_group("guards")
	root.add_child(ko)
	_track(ko)
	ko.global_position = Vector3(0.0, 0.1, -1.5)
	await physics_frame
	_check(str(thief.call("get_look_interact_prompt")) == "[F] Steal Guard Disguise",
		"KO-guard prompt follows the bound action ([F] Steal Guard Disguise)",
		"KO-guard prompt wrong (got '%s')" % str(thief.call("get_look_interact_prompt")))
	# Carried-prop DROP hint: the authored DROP string on the secondary action.
	var prop := Node3D.new()
	root.add_child(prop)
	_track(prop)
	thief.set("carried_prop", prop)
	_check(str(thief.call("get_look_secondary_prompt")) == "[RMB] DROP",
		"carried-prop DROP hint is device-aware ([RMB] DROP)",
		"DROP hint wrong (got '%s')" % str(thief.call("get_look_secondary_prompt")))
	thief.set("carried_prop", null)


func _run_bottle_carry() -> void:
	# --- H-H16: physical carry first, +1 fallback preserved ------------------
	var pickup_script: GDScript = load(PICKUP_SCRIPT) as GDScript
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	var thief: CharacterBody3D = (thief_script.new() as CharacterBody3D)
	root.add_child(thief)
	_track(thief)
	thief.global_position = Vector3(50.0, 0.1, 50.0)
	await process_frame
	var bottle: Node = (pickup_script.new() as Node)
	root.add_child(bottle)
	_track(bottle)
	bottle.call("setup", 0, "")
	bottle.set("carryable", true)
	var before: int = int((thief.get("charges") as Dictionary).get("bottle", 0))
	bottle.call("interact", thief)
	_check((thief.get("carried_prop") as Node) == bottle,
		"THROWABLE pickup is carried as a physical prop (not a charge)",
		"carry path refused the prop")
	_check(int((thief.get("charges") as Dictionary).get("bottle", 0)) == before,
		"carried bottles grant no abstract charge (charges untouched)",
		"carry path also granted a charge")
	thief.call("drop_carried_prop")
	_check(thief.get("carried_prop") == null and is_instance_valid(bottle) and bottle.is_inside_tree(),
		"DROP returns the prop to the world (carried cleared, prop live)",
		"DROP lost the prop")
	_check(bottle.is_in_group("interactables"),
		"dropped prop rejoins the interactables group",
		"dropped prop left the interactables group")
	# Fallback: hands that cannot carry keep the authored +1 bottle grant.
	var mock := CarrylessMock.new()
	root.add_child(mock)
	_track(mock)
	var bottle2: Node = (pickup_script.new() as Node)
	root.add_child(bottle2)
	_track(bottle2)
	bottle2.call("setup", 0, "")
	bottle2.call("interact", mock)
	_check(int((mock.get("charges") as Dictionary).get("bottle", -1)) == 1,
		"carry-less hands keep the +1 bottle fallback",
		"fallback grant wrong (bottle=%s)" % str((mock.get("charges") as Dictionary).get("bottle", -1)))


func _run_dash_dodge() -> void:
	await process_frame
	# --- #348: a new dash/dodge cancels the older action ----------------------
	var thief_script: GDScript = load(THIEF_SCRIPT) as GDScript
	var consts: Dictionary = thief_script.get_script_constant_map()
	_check(is_equal_approx(float(consts.get("DASH_SPEED_BOOST", -1.0)), 8.0)
			and is_equal_approx(float(consts.get("DASH_DURATION", -1.0)), 0.2)
			and is_equal_approx(float(consts.get("DASH_COOLDOWN", -1.0)), 10.0)
			and is_equal_approx(float(consts.get("DODGE_DISTANCE", -1.0)), 3.0)
			and is_equal_approx(float(consts.get("DODGE_DURATION", -1.0)), 0.3)
			and is_equal_approx(float(consts.get("DODGE_COOLDOWN", -1.0)), 1.0),
		"authored dash/dodge constants untouched (8 m/s, 0.2 s, 10 s / 10 m/s, 0.3 s, 1 s)",
		"dash/dodge constants drifted: %s" % str(consts))
	var thief: CharacterBody3D = (thief_script.new() as CharacterBody3D)
	root.add_child(thief)
	_track(thief)
	# Floor slab (M2 pattern) so the dodge takes the deterministic ground
	# branch; two physics frames settle the body onto it.
	var slab := StaticBody3D.new()
	slab.collision_layer = 1
	slab.collision_mask = 0
	var slab_cs := CollisionShape3D.new()
	var slab_box := BoxShape3D.new()
	slab_box.size = Vector3(40.0, 1.0, 40.0)
	slab_cs.shape = slab_box
	slab.add_child(slab_cs)
	root.add_child(slab)
	_track(slab)
	slab.global_position = Vector3(100.0, -0.5, 100.0)
	thief.global_position = Vector3(100.0, 0.1, 100.0)
	thief.set("_fp_use_real_arms", false)
	thief.set("dash_cooldown", 0.0)
	thief.set("dodge_cooldown", 0.0)
	# Settle onto the slab: a falling body feeds the dash impulse vertical
	# speed, so the 8/10 m/s pins need real ground contact first.
	for i: int in range(40):
		await physics_frame
		if thief.is_on_floor():
			break
	thief.set(
		"velocity",
		Vector3(0.0, 0.0, -0.4),
	) # W2 gate fixture: >0.5cm threshold via planar 0.4, boost-dominated (~8.4)
	thief.call("_use_dash")
	var v_dash: Vector3 = thief.get("velocity") as Vector3
	_check(bool(thief.get("dash_active")) and not bool(thief.get("dodge_active"))
			and absf(Vector2(v_dash.x, v_dash.z).length() - 8.4) < 0.05, # W2: 0.4 fixture velocity + 8.0 authored boost
		"dash fires the authored 8 m/s boost over fixture velocity (W2 gate)",
		"dash misfired: active=%s dodge=%s speed=%.2f" % [
			str(thief.get("dash_active")),
			str(thief.get("dodge_active")),
			Vector2(v_dash.x, v_dash.z).length(),
		])
	thief.call("_do_dodge")
	var v_dodge: Vector3 = thief.get("velocity") as Vector3
	_check(bool(thief.get("dodge_active")) and not bool(thief.get("dash_active"))
			and absf(Vector2(v_dodge.x, v_dodge.z).length() - 10.0) < 0.05,
		"a dodge during a dash cancels the dash (new action wins, 10 m/s dodge impulse)",
		"overlap rule broken: dash=%s dodge=%s speed=%.2f" % [
			str(thief.get("dash_active")),
			str(thief.get("dodge_active")),
			Vector2(v_dodge.x, v_dodge.z).length(),
		])
	# Reverse: a dash during a dodge cancels the dodge; the impulse stacks.
	thief.set("dash_cooldown", 0.0)
	thief.set("dodge_cooldown", 0.0)
	thief.call("_do_dodge")
	thief.call("_use_dash")
	var v_both: Vector3 = thief.get("velocity") as Vector3
	_check(bool(thief.get("dash_active")) and not bool(thief.get("dodge_active"))
			and absf(Vector2(v_both.x, v_both.z).length() - 18.0) < 0.05,
		"a dash during a dodge cancels the dodge (dash wins, 10 + 8 = 18 m/s)",
		"reverse overlap broken: dash=%s dodge=%s speed=%.2f" % [
			str(thief.get("dash_active")),
			str(thief.get("dodge_active")),
			Vector2(v_both.x, v_both.z).length(),
		])
	# Each lock still ends with its own timer: the surviving dash expires.
	await create_timer(0.5).timeout
	_check(not bool(thief.get("dash_active")) and not bool(thief.get("dodge_active")),
		"each lock ends with its own timer (both flags clear after expiry)",
		"timers stuck: dash=%s dodge=%s" % [
			str(thief.get("dash_active")),
			str(thief.get("dodge_active")),
		])


func _run_bolt() -> void:
	# --- H-H17: the in-flight bolt glows with the authored cyan electric ----
	var proj_script: GDScript = load(PROJECTILE_SCRIPT) as GDScript
	# Loader-less branch (pre-tree: _build only): the fallback material must
	# already carry the cyan emission, never plain gray.
	var pre: Node = (proj_script.new() as Node)
	_track(pre)
	pre.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var pre_visual: Node = pre.get_node_or_null("ProjectileVisual")
	var pre_mat: Material = (pre_visual as MeshInstance3D).get_surface_override_material(0) if pre_visual is MeshInstance3D else null
	_check(pre_mat is StandardMaterial3D and (pre_mat as StandardMaterial3D).emission_enabled
			and (pre_mat as StandardMaterial3D).emission.is_equal_approx(Color(0.28, 0.90, 1.0))
			and str(pre.get("material_source")) == "fallback:electric-tint",
		"loader-less bolt keeps the cyan electric fallback (provenance fallback:electric-tint)",
		"fallback bolt wrong (material=%s source=%s)" % [
			str(pre_mat),
			str(pre.get("material_source")),
		])
	var proj: Node = (proj_script.new() as Node)
	root.add_child(proj)
	_track(proj)
	proj.call("configure", Vector3.ZERO, Vector3.RIGHT, 40.0, 10.0, 30.0, null)
	var visual: Node = proj.get_node_or_null("ProjectileVisual")
	_check(visual is MeshInstance3D and (visual as MeshInstance3D).mesh != null,
		"bolt carries a visual mesh",
		"bolt visual missing")
	var mat0: Material = null
	if visual is MeshInstance3D and (visual as MeshInstance3D).mesh != null:
		mat0 = (visual as MeshInstance3D).get_surface_override_material(0)
	var emission_ok: bool = mat0 is StandardMaterial3D \
		and (mat0 as StandardMaterial3D).emission_enabled \
		and (mat0 as StandardMaterial3D).emission.is_equal_approx(Color(0.28, 0.90, 1.0))
	_check(emission_ok,
		"bolt material carries the authored cyan electric emission (0.28/0.90/1.0)",
		"bolt has no cyan emission (material=%s)" % str(mat0))
	_check(str(proj.get("mesh_source")) != "" and str(proj.get("material_source")) != "",
		"bolt keeps mesh/material provenance (mesh=%s material=%s)" % [
			str(proj.get("mesh_source")),
			str(proj.get("material_source")),
		],
		"bolt provenance blank")
	# The loader-live upgrade path (duplicated authored base + cyan emission)
	# is exercised without a loader: overrides stay per-surface and electric.
	proj.call("_apply_electric_upgrade")
	var mat1: Material = (visual as MeshInstance3D).get_surface_override_material(0) if visual is MeshInstance3D else null
	_check(mat1 is StandardMaterial3D and (mat1 as StandardMaterial3D).emission_enabled,
		"electric upgrade keeps a per-surface electric override",
		"electric upgrade lost the override")


func _run_plate() -> void:
	# --- H-H18 pin: crimson pad + frame + press animation (already fixed) ----
	var plate_script: GDScript = load(PLATE_SCRIPT) as GDScript
	var consts: Dictionary = plate_script.get_script_constant_map()
	var plate: Node = (plate_script.new() as Node)
	root.add_child(plate)
	_track(plate)
	plate.call("configure", {}, {}, 2)
	await process_frame
	_check(plate.get_node_or_null("PlateFrame") is MeshInstance3D
			and plate.get_node_or_null("PlatePad") is MeshInstance3D,
		"plate builds its authored frame + pad meshes",
		"plate meshes missing")
	var pad_mat: StandardMaterial3D = plate.get("_pad_mat") as StandardMaterial3D
	_check(pad_mat != null and pad_mat.albedo_color.is_equal_approx(consts.get("PAD_COLOR", Color.MAGENTA)),
		"pad rests at the authored crimson (KF090)",
		"pad idle color wrong")
	var shape: Node = plate.get("_shape_node") as Node
	_check(shape != null and shape.get("shape") is SphereShape3D
			and is_equal_approx((shape.get("shape") as SphereShape3D).radius, 0.45),
		"plate trigger keeps its authored 0.45 m overlap sphere",
		"plate trigger wrong")
	var base_y: float = float(plate.get("_pad_base_y"))
	plate.call("_press_pad")
	var pad: Node3D = plate.get("_pad") as Node3D
	_check(pad != null and is_equal_approx(pad.position.y, base_y - 0.025)
			and pad_mat.albedo_color.is_equal_approx(consts.get("PAD_HOT_COLOR", Color.MAGENTA)),
		"press depresses 0.025 m and heats to the hot crimson",
		"press animation wrong (y=%.4f)" % (pad.position.y if pad != null else -999.0))
	await create_timer(1.0).timeout
	_check(pad != null and is_equal_approx(pad.position.y, base_y)
			and pad_mat.albedo_color.is_equal_approx(consts.get("PAD_COLOR", Color.MAGENTA)),
		"press animation restores (position + crimson)",
		"press did not restore (y=%.4f)" % (pad.position.y if pad != null else -999.0))


func _run_cone_alert() -> void:
	# --- H-H17 pin: authored spot-only turret (06-17/06-21, #424) ----------
	# Depth-1 closure: the old pin expected a volumetric SearchCone +
	# warm-white idle. The authored BP_SecurityTurret CameraViewLight
	# serializes VolumetricScatteringIntensity=0.0 with NO cone mesh; the
	# staged suite-154 precedent pins cone ABSENT (security_turret.gd
	# builds no cone; _cone/_cone_mat stay null). Pin that, plus the
	# spot/lamp contract: spot keeps D1E4FF, lamp shifts only on
	# alarm_raised (06-66 Triggered) — tracking alone is Warning.
	var turret_script: GDScript = load(TURRET_SCRIPT) as GDScript
	var consts: Dictionary = turret_script.get_script_constant_map()
	var tur: Node3D = (turret_script.new() as Node3D)
	root.add_child(tur)
	_track(tur)
	tur.call("configure", {}, {}, 2)
	await process_frame
	var cone: Node = tur.get_node_or_null("SearchCone")
	var cone_mat: Material = tur.get("_cone_mat") as Material
	_check(cone == null and cone_mat == null,
		"authored turret builds no SearchCone (06-17/#424)",
		"phantom cone present (cone=%s mat=%s)" % [str(cone), str(cone_mat)])
	var spot: Node = tur.get_node_or_null("CameraViewLight")
	_check(spot is SpotLight3D,
		"authored CameraViewLight spot present",
		"spot missing")
	tur.set("_tracking", true)
	tur.call("_update_light_state")
	# Swarm #37: authored alert is bulb-localized (KF051); spot keeps D1E4FF.
	_check((spot as SpotLight3D).light_color.is_equal_approx(consts.get("SPOT_COLOR", Color.MAGENTA)),
		"tracking keeps spot D1E4FF (alert is bulb-localized)",
		"alert shift wrong (spot=%s)" % str((spot as SpotLight3D).light_color))


func _run_w2_labels() -> void:
	# W-2 RELABEL pins. TatDump was EXECUTED this wave: BP_AmmoRefill_Pickup
	# bytecode serializes no refill amounts (ubergraph is jump scaffolding
	# only), and BP_SwingingDoor's authored Min/MaxLockLevel band (TAT.hpp:
	# 1524-25) authors no single relock level. Both legs stay
	# STILL_UNVERIFIED with named closers; no PORT_DECISION may remain.
	var pickup_src: String = FileAccess.get_file_as_string(PICKUP_SCRIPT)
	_check(pickup_src.find("STILL_UNVERIFIED") >= 0 and pickup_src.find("PORT_DECISION") < 0,
		"W2 world_pickup.gd refill labelled STILL_UNVERIFIED (no PORT_DECISION)",
		"world_pickup STILL_UNVERIFIED label missing / PORT_DECISION present")
	var door_src: String = FileAccess.get_file_as_string(DOOR_SCRIPT)
	_check(door_src.find("STILL_UNVERIFIED") >= 0 and door_src.find("PORT_DECISION") < 0,
		"W2 swinging_door.gd relock labelled STILL_UNVERIFIED (no PORT_DECISION)",
		"swinging_door STILL_UNVERIFIED label missing / PORT_DECISION present")


func _finish() -> void:
	for node: Node in _spawned:
		if is_instance_valid(node):
			if node.is_inside_tree():
				node.get_parent().remove_child(node)
			node.free()
	_spawned.clear()
	if _gs != null:
		_gs.set("state", "playing")
		_gs.set("thief_id", "spider")
	InputGlyphs.set_device("kb")
	if fails == 0:
		print("W4_INTERACT_DEVICES_SUMMARY: fails=0 checks=%d" % checks)
	else:
		print("W4_INTERACT_DEVICES_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


class CarrylessMock extends Node:
	## Actor hands that cannot carry (suite-48 P1MockActor shape): no
	## pickup_prop, so the THROWABLE path keeps its authored +1 bottle grant.
	var charges: Dictionary = { "bottle": 0 }


class KOMock extends Node3D:
	## Knocked-out guard stand-in for the disguise-steal prompt: the prompt
	## only reads group membership, Node3D-ness and `state == 5`.
	var state: int = 5
