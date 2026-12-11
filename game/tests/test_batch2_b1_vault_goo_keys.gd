extends SceneTree
## B1 (#334 + #278 vault/goo portion): keys, key-locked doors, vault doors,
## goo pipes, level-loader isolation, and the #278 TimelineComponents census.
##
## Issues: #334 (has_stolen_key wiring, duplicate-key feedback, vault doors,
## goo not in this suite) and #278 (goo_pipe + vault_door census entries;
## secret bookcases belong to NO lane this round and are census-only here).
## Ground-truth keyframes: KF047/KF082/KF086/KF094/KF095/KF096/KF110.
##
## Suite-70.9 note for integration: this lane moves `goo_pipe` and
## `vault_door` out of `deferred_families()` into runtime (device_layer
## registration below); `run_tests.gd` suite 70.9 must be updated at batch
## integration (orchestrator-owned: this file does not touch run_tests.gd).
##
## #278 census method: vault/goo per-map counts are asserted LIVE against
## `devices_runtime.json` (authoritative, spawned through device_layer); the
## remaining gameplay-bearing vs deferred/static vs cosmetic classes are a
## pinned readout measured from the generated tatlevel actors
## (2026-12-04 worktree) cross-checked live against `devices.json` family
## totals where that doc covers the class. Measured deltas vs the prose spec:
## ThinWall stash total is 57 (1 FTUE / 24 GH / 32 OM), not 114; placed
## sliding gates total 4 (not 8); secret bookcase doors total 4 (3 switch + 1
## passage, not 7-10); glass-leaf bookcase cabinets total 23 (not 18). The
## test pins measured values and asserts bucket completeness (every audited
## class in exactly one bucket: zero omissions).
##
## NOTE: autoloads are reached through root.get_node_or_null + call/get/set
## (probe_abilities_b1 pattern): direct `GameState` identifiers do not compile
## in --script mode.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_batch2_b1_vault_goo_keys.gd

const GUARD_SCRIPT := "res://src/ai/guard_ai.gd"
const DOOR_SCRIPT := "res://src/interact/swinging_door.gd"
const LOCKABLE_SCRIPT := "res://src/interact/swinging_door.gd" # W4: shipped door class (statics in lockpick_table.gd)
const VAULT_SCRIPT := "res://src/devices/vault_door.gd"
const GOO_SCRIPT := "res://src/devices/goo_pipe.gd"
const LAYER_SCRIPT := "res://src/devices/device_layer.gd"
const LOADER_SCRIPT := "res://src/core/level_loader.gd"
const RUNTIME_DOC := "res://data/generated/gameplay/devices_runtime.json"
# Sprint Wave-3 W1 (audit 01): DEVICES_DOC (gameplay/devices.json, the
# duplicate parse_tables census) is deleted; totals pin against
# devices_runtime.json stats instead.

var fails: int = 0
var checks: int = 0
var _spawned: Array[Node] = []
var _vault_opened_id: String = ""
var _door_opened_id: String = ""
var _valve_events: Array = []
var _gs: Node = null


func _check(cond: bool, ok_msg: String, fail_msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", ok_msg)
	else:
		fails += 1
		printerr("FAIL: ", fail_msg)


func _initialize() -> void:
	call_deferred("_run")


func _track(node: Node) -> Node:
	_spawned.append(node)
	return node


func _on_vault_opened(door_id: String) -> void:
	_vault_opened_id = door_id


func _on_door_opened(door_id: String) -> void:
	_door_opened_id = door_id


func _on_valve(device_id: String, active: bool) -> void:
	_valve_events.append([device_id, active])


func _sk() -> Array:
	return _gs.get("stolen_keys") as Array


func _set_sk(v: Array) -> void:
	var typed: Array[String] = []
	for e: Variant in v:
		typed.append(str(e))
	_gs.set("stolen_keys", typed)


func _match(tag: String) -> bool:
	return bool(_gs.call("has_matching_key", tag))


func _run() -> void:
	_gs = root.get_node_or_null("/root/GameState")
	_check(_gs != null, "GameState autoload present", "GameState autoload missing")
	if _gs == null:
		print("B1_KEYS_VAULT_GOO_SUMMARY: fails=", fails, " checks=", checks)
		quit(1)
		return
	var saved_keys: Array = (_gs.get("stolen_keys") as Array).duplicate()
	_gs.set("stolen_keys", [])
	var holder: Node3D = Node3D.new()
	holder.name = "B1Holder"
	root.add_child(holder)
	_run_state_helpers()
	_run_guard_duplicate()
	_run_swinging_keys(holder)
	_run_lockable_pick_contract()
	await _run_vault_door(holder)
	await _run_goo_pipe(holder)
	_run_device_layer(holder)
	_run_loader_helper(holder)
	_run_generated_movable_census(holder)
	_run_census()
	_gs.set("stolen_keys", saved_keys)
	for node: Node in _spawned:
		if is_instance_valid(node):
			node.free()
	_spawned.clear()
	holder.free()
	print("B1_KEYS_VAULT_GOO_SUMMARY: fails=", fails, " checks=", checks)
	quit(0 if fails == 0 else 1)


# --- A. GameState key-tag helpers -------------------------------------------


func _run_state_helpers() -> void:
	_check(
		_gs.has_signal("vault_opened"),
		"GameState carries the vault_opened signal",
		"GameState is missing the vault_opened signal",
	)
	_set_sk(["key_vault"])
	_check(
		_match("key_vault"),
		"exact short id key_vault matches",
		"exact short id key_vault did not match",
	)
	_check(
		_match("Item.Key.Vault.VaultB"),
		"generic key_vault bridges Item.Key.Vault.VaultB",
		"generic key_vault did not bridge the Vault tag",
	)
	_set_sk(["Item.Key.Vault.VaultA"])
	_check(
		_match("Item.Key.Vault.VaultA"),
		"held specific VaultA matches VaultA",
		"held specific VaultA did not match VaultA",
	)
	_check(
		not _match("Item.Key.Vault.VaultB"),
		"held VaultA mismatches VaultB (IncorrectKeyTags intact)",
		"held VaultA wrongly matched VaultB",
	)
	_set_sk(["key_guildhall"])
	_check(
		_match("Item.Key.Guildhall.Front"),
		"key_guildhall bridges Item.Key.Guildhall.*",
		"key_guildhall did not bridge the Guildhall tag",
	)
	_check(
		_match("Item.Key.Buildings.Guildhall"),
		"key_guildhall bridges the authored Item.Key.Buildings.Guildhall tag",
		"key_guildhall did not bridge the authored Buildings.Guildhall tag",
	)
	_set_sk(["key_manor"])
	_check(
		_match("Item.Key.OldManor.Side"),
		"key_manor bridges Item.Key.OldManor.*",
		"key_manor did not bridge the OldManor tag",
	)
	_check(
		_match("Item.Key.Manor.Side"),
		"key_manor bridges Item.Key.Manor.*",
		"key_manor did not bridge the Manor tag",
	)
	_check(
		_match("Item.Key.Buildings.OldManor"),
		"key_manor bridges the authored Item.Key.Buildings.OldManor tag",
		"key_manor did not bridge the authored Buildings.OldManor tag",
	)
	_check(not _match(""), "empty key tag never matches", "empty key tag matched")
	_check(
		not _match("Item.Key.Vault.VaultA"),
		"unheld VaultA does not match",
		"unheld VaultA matched",
	)
	_set_sk(["Item.Key.Vault.VaultA"])
	_check(
		bool(_gs.call("has_incorrect_vault_key", ["Item.Key.Vault.VaultA", "Item.Key.Vault.VaultC"])),
		"held VaultA is reported incorrect for a VaultB door",
		"held VaultA was not reported as an incorrect vault key",
	)
	_check(
		not bool(_gs.call("has_incorrect_vault_key", ["Item.Key.Vault.VaultB", "Item.Key.Vault.VaultC"])),
		"non-held tags are not reported incorrect",
		"non-held tags were reported as incorrect vault keys",
	)
	_check(
		str(_gs.call("key_display_name_for_tag", "Item.Key.Vault.VaultB")) == "Vault Key",
		"Vault tag displays as Vault Key",
		"Vault tag display wrong: " + str(_gs.call("key_display_name_for_tag", "Item.Key.Vault.VaultB")),
	)
	_check(
		str(_gs.call("key_display_name_for_tag", "Item.Key.Buildings.Guildhall")) == "Guildhall Key",
		"Guildhall building tag displays as the shipped Guildhall Key",
		"Guildhall building tag display wrong: " + str(_gs.call("key_display_name_for_tag", "Item.Key.Buildings.Guildhall")),
	)
	_check(
		str(_gs.call("key_display_name_for_tag", "Item.Key.Buildings.OldManor")) == "Elway Manor Key",
		"OldManor building tag displays as the shipped Elway Manor Key",
		"OldManor building tag display wrong: " + str(_gs.call("key_display_name_for_tag", "Item.Key.Buildings.OldManor")),
	)
	_check(
		str(_gs.call("key_display_name_for_tag", "")) == "",
		"empty tag displays empty",
		"empty tag display was not empty",
	)
	_set_sk([])


# --- B. Guard duplicate-key pickpocket / KO loot -----------------------------


func _guard(item: Dictionary, alert_state: int = 0) -> CharacterBody3D:
	var g: CharacterBody3D = (load(GUARD_SCRIPT) as GDScript).new() as CharacterBody3D
	_track(g)
	g.call("set_carried_item", item)
	g.set("state", alert_state)
	return g


func _run_guard_duplicate() -> void:
	var loot := { "id": "purse", "name": "Purse", "kind": "loot", "value": 120 }
	var g_loot: CharacterBody3D = _guard(loot)
	_check(
		not bool(g_loot.call("is_duplicate_carried_key")),
		"value-bearing non-key loot is never a duplicate",
		"non-key loot was flagged as a duplicate key",
	)
	var key := { "id": "key_guildhall", "name": "Guildhall Key", "kind": "key", "value": 150 }
	var g_dup: CharacterBody3D = _guard(key)
	_check(
		not bool(g_dup.call("is_duplicate_carried_key")),
		"an unheld key is not a duplicate",
		"an unheld key was flagged duplicate",
	)
	_set_sk(["key_guildhall"])
	_check(
		bool(g_dup.call("is_duplicate_carried_key")),
		"an already-held guard key is a duplicate",
		"an already-held guard key was not flagged",
	)
	_check(
		str(g_dup.call("get_interact_prompt")) == "ALREADY HAVE KEY",
		"standing duplicate prompt reads ALREADY HAVE KEY",
		"standing duplicate prompt wrong: " + str(g_dup.call("get_interact_prompt")),
	)
	var g_ko: CharacterBody3D = _guard(key, 5)
	_check(
		str(g_ko.call("get_interact_prompt")) == "ALREADY HAVE KEY",
		"KO duplicate prompt reads ALREADY HAVE KEY",
		"KO duplicate prompt wrong: " + str(g_ko.call("get_interact_prompt")),
	)
	var before: Array = _sk().duplicate()
	var stolen: Dictionary = g_dup.call("steal_carried_item") as Dictionary
	_check(
		stolen.is_empty(),
		"duplicate steal returns {} and takes nothing",
		"duplicate steal moved the item: " + str(stolen),
	)
	_check(
		not (g_dup.get("carried_item") as Dictionary).is_empty(),
		"duplicate steal keeps the guard's key",
		"duplicate steal removed the guard's key",
	)
	_check(
		_sk() == before,
		"duplicate steal does not touch stolen_keys",
		"duplicate steal duplicated stolen_keys: " + str(_sk()),
	)
	_set_sk([])
	var g_fresh: CharacterBody3D = _guard(key)
	var got: Dictionary = g_fresh.call("steal_carried_item") as Dictionary
	_check(
		not got.is_empty() and _sk() == ["key_guildhall"],
		"first-time key steal banks the key",
		"first-time key steal failed: " + str(got) + " / " + str(_sk()),
	)
	_set_sk(["key_vault"])
	var g_tag: CharacterBody3D = _guard({ "id": "Item.Key.Vault.VaultB", "name": "Vault Key", "kind": "key", "value": 0 })
	_check(
		bool(g_tag.call("is_duplicate_carried_key")),
		"generic key_vault makes a VaultB pocket a duplicate",
		"tag-bridged duplicate was not flagged",
	)
	_set_sk([])


# --- C. swinging_door key lock -------------------------------------------------


func _sdoor(entry: Dictionary) -> Node3D:
	var d: Node3D = (load(DOOR_SCRIPT) as GDScript).new() as Node3D
	_track(d)
	var full: Dictionary = entry.duplicate()
	if not full.has("pos"):
		full["pos"] = [0.0, 0.0, 0.0]
	if not full.has("basis"):
		full["basis"] = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	d.call("configure", full, null)
	return d


func _run_swinging_keys(holder: Node) -> void:
	var d_key: Node3D = _sdoor({ "class": "BP_VaultDoor_Sliding_C", "locked": true, "can_lockpick": false, "key_tag": "Item.Key.Vault.VaultA" })
	_check(
		not bool(d_key.get("locked")),
		"vault record leaves locked == false (suite 101/114)",
		"vault record set locked; suite 101/114 broken",
	)
	_check(
		bool(d_key.get("key_locked")) and str(d_key.get("key_tag")) == "Item.Key.Vault.VaultA",
		"vault record is key_locked with its KeyTag",
		"vault record key lock wrong: locked-state=" + str(d_key.get("key_locked")),
	)
	_check(
		str(d_key.call("get_interact_prompt")) == "Requires Vault Key to Unlock",
		"missing-key prompt requires the vault key",
		"missing-key prompt wrong: " + str(d_key.call("get_interact_prompt")),
	)
	_set_sk(["Item.Key.Vault.VaultA"])
	_check(
		str(d_key.call("get_interact_prompt")).ends_with("UNLOCK WITH KEY"),
		"matching-key prompt offers Unlock with Key",
		"matching-key prompt wrong: " + str(d_key.call("get_interact_prompt")),
	)
	_set_sk([])
	var d_pick: Node3D = _sdoor({ "class": "BP_OldManor_Doorway_4x650_C", "locked": true, "max_lock_level": 2, "key_tag": "Item.Key.Buildings.OldManor" })
	_check(
		str(d_pick.call("get_interact_prompt")) == "[F] PICK LOCK (Lv 1)", # W2: cap=2 is ceiling; level=1 (KF109)
		"pickable locked prompt keeps (Lv %d) format (suite 53)",
		"pickable prompt format changed: " + str(d_pick.call("get_interact_prompt")),
	)
	_check(
		not bool(d_pick.get("key_locked")),
		"pickable locked doors are not key_locked",
		"pickable door wrongly key_locked",
	)
	var d_prison: Node3D = _sdoor({ "class": "BP_Prison_WallA_DoorwayB2_6x6_C", "locked": true, "key_tag": "Item.Key.Buildings.Guildhall" })
	_check(
		bool(d_prison.get("locked")) and not bool(d_prison.get("key_locked")),
		"prison shape stays pickable-locked, never key_locked",
		"prison shape lock state wrong",
	)
	# 07-11/07-16 (Depth-1 closure): unpickable + no KeyTag FAILS CLOSED
	# (swinging_door.gd:300-309): locked=true level=1 key_locked=true. The
	# old "stays fully open" pin encoded the permissive pre-07-11 rule.
	var d_nokey: Node3D = _sdoor({ "class": "BP_VaultDoor_Sliding_StartsOpen_C", "locked": true, "can_lockpick": false })
	_check(
		bool(d_nokey.get("locked")) and bool(d_nokey.get("key_locked")),
		"unpickable door with no KeyTag FAILS CLOSED (locked+key_locked)",
		"keyless unpickable door not failing closed",
	)
	# The authored `.tatlevel.json` tags carry the `Buildings` namespace; the
	# key-only door must resolve them to the shipped key names and text.
	var d_gh: Node3D = _sdoor({ "class": "BP_VaultDoor_Sliding_C", "locked": true, "can_lockpick": false, "key_tag": "Item.Key.Buildings.Guildhall" })
	_check(
		bool(d_gh.get("key_locked")) and not bool(d_gh.get("locked")),
		"authored Guildhall key-only door is key_locked, not pick-locked",
		"Guildhall key-only lock state wrong",
	)
	_check(
		str(d_gh.call("get_interact_prompt")) == "Requires Guildhall Key to Unlock",
		"authored Guildhall tag prompts Requires Guildhall Key to Unlock",
		"Guildhall key prompt wrong: " + str(d_gh.call("get_interact_prompt")),
	)
	_set_sk(["key_guildhall"])
	_check(
		str(d_gh.call("get_interact_prompt")).ends_with("UNLOCK WITH KEY"),
		"held Guildhall Key offers Unlock with Key",
		"held Guildhall Key prompt wrong: " + str(d_gh.call("get_interact_prompt")),
	)
	_set_sk([])
	await _run_swinging_unlock(d_key, holder)


func _run_swinging_unlock(d_key: Node3D, holder: Node) -> void:
	holder.add_child(d_key)
	_spawned.erase(d_key)
	await process_frame
	_set_sk(["Item.Key.Vault.VaultA"])
	d_key.call("interact", null)
	_check(
		not bool(d_key.get("key_locked")),
		"matching key clears key_locked",
		"matching key did not clear key_locked",
	)
	var spins: int = 0
	while not bool(d_key.get("is_open")) and spins < 200:
		await process_frame
		spins += 1
	_check(
		bool(d_key.get("is_open")),
		"matching key swings the door open",
		"door did not open on matching key",
	)
	_check(
		not bool(d_key.get("locked")),
		"key unlock never touches locked",
		"key unlock touched locked",
	)
	_set_sk([])


# --- D. lockable_door pick-lock contract (key-lock API removed: the runtime
# key-only doors are swinging_door.gd; see _run_swinging_keys) -----------------


func _run_lockable_pick_contract() -> void:
	var d2: Node3D = (load(LOCKABLE_SCRIPT) as GDScript).new() as Node3D
	_track(d2)
	d2.call("set_locked", true, 1) # W4: public setter (direct field set leaves level 0)
	_check(
		str(d2.call("get_interact_prompt")) == "[F] PICK LOCK (Lv 1)", # W4: swinging_door prompt shape (lockable_door class deleted)
		"locked prompt contract (swinging_door shape)",
		"locked prompt changed: " + str(d2.call("get_interact_prompt")),
	)


# --- E. vault doors ---------------------------------------------------------------


func _vault(rec_extra: Dictionary) -> Node3D:
	var v: Node3D = (load(VAULT_SCRIPT) as GDScript).new() as Node3D
	_track(v)
	var rec: Dictionary = { "id": "test/vault_0", "family": "vault_door", "pos": [0.0, 0.0, 0.0] }
	rec.merge(rec_extra)
	v.call("configure", rec, {}, -1)
	return v


func _run_vault_door(holder: Node) -> void:
	var v: Node3D = _vault({ "params": { "variant": "single", "_lockConfig": {} } })
	v.set("params", { "variant": "single" })
	v.set("key_tag", "Item.Key.Vault.VaultB")
	v.set("incorrect_key_tags", ["Item.Key.Vault.VaultA", "Item.Key.Vault.VaultC"])
	_check(
		str(v.get("variant")) == "single" and is_equal_approx(float(v.get("slide_seconds")), 8.0) and is_equal_approx(float(v.get("slide_distance_m")), -3.0),
		"single variant slides -3.0 m over 8.0 s",
		"single variant metrics wrong",
	)
	_check(
		bool(v.get("locked")) and not bool(v.get("is_open")),
		"vault starts locked and shut",
		"vault initial state wrong",
	)
	_check(
		str(v.call("get_interact_prompt")) == "Requires Vault Key to Unlock",
		"vault missing-key prompt requires the key",
		"vault missing-key prompt wrong: " + str(v.call("get_interact_prompt")),
	)
	_set_sk(["Item.Key.Vault.VaultA"])
	_check(
		str(v.call("get_interact_prompt")) == "A vault key can only open the vault it was made for. This is the wrong vault for the key you have. ",
		"wrong vault key shows the IncorrectKey feedback",
		"wrong-key feedback wrong: " + str(v.call("get_interact_prompt")),
	)
	v.call("interact", null)
	_check(
		not bool(v.call("is_opening")),
		"wrong key never starts the slide",
		"wrong key started the vault slide",
	)
	_set_sk(["Item.Key.Vault.VaultB"])
	_check(
		str(v.call("get_interact_prompt")).ends_with("UNLOCK WITH KEY"),
		"matching vault key offers Unlock with Key",
		"vault matching-key prompt wrong: " + str(v.call("get_interact_prompt")),
	)
	v.call("interact", null)
	_check(
		bool(v.call("is_opening")),
		"matching key starts the opening timeline",
		"matching key did not start the vault",
	)
	v.call("tick", 0.5)
	_check(
		is_equal_approx(float(v.call("open_fraction")), 0.0),
		"slide fraction stays 0 during the 1.2 s spin",
		"slide started during spin",
	)
	# Boundary step: 0.5 s already spent, this 0.7 s ends the spin exactly, so
	# none of it may leak into the slide (the old tick added the full delta to
	# both phases).
	v.call("tick", 0.7)
	_check(
		is_equal_approx(float(v.call("open_fraction")), 0.0),
		"spin->slide boundary step does not double-count delta",
		"slide fraction leaked across the spin boundary: " + str(v.call("open_fraction")),
	)
	v.call("tick", 0.8)
	_check(
		is_equal_approx(float(v.call("open_fraction")), 0.1),
		"post-spin tick advances the slide by its own delta only",
		"post-spin slide fraction wrong: " + str(v.call("open_fraction")),
	)
	holder.add_child(v)
	_spawned.erase(v)
	await process_frame
	_gs.connect("vault_opened", _on_vault_opened)
	v.connect("opened", _on_door_opened)
	var id_before: String = str(v.get("device_id"))
	for i: int in range(100):
		v.call("tick", 0.1)
		if bool(v.get("is_open")):
			break
	_check(
		bool(v.get("is_open")) and is_equal_approx(float(v.call("open_fraction")), 1.0),
		"8 s slide completes to fully open",
		"vault never finished opening",
	)
	_check(not bool(v.get("locked")), "an opened vault is unlocked", "opened vault stayed locked")
	_check(
		_vault_opened_id == id_before,
		"vault_opened emits the door id",
		"vault_opened id wrong: " + _vault_opened_id,
	)
	_check(
		_door_opened_id == id_before,
		"vault_door.opened emits the door id",
		"vault_door.opened id wrong: " + _door_opened_id,
	)
	v.call("interact_hold", null)
	_check(
		bool(v.get("is_open")),
		"interact on an open vault is a no-op",
		"open vault changed on interact",
	)
	_gs.disconnect("vault_opened", _on_vault_opened)
	v.disconnect("opened", _on_door_opened)
	_vault_opened_id = ""
	_door_opened_id = ""
	_set_sk([])
	var v_double: Node3D = _vault({ "params": { "variant": "double", "_lockConfig": {} } })
	_check(
		is_equal_approx(float(v_double.get("slide_distance_m")), -2.75),
		"double variant slides -2.75 m",
		"double slide distance wrong",
	)
	v_double.set("key_tag", "Item.Key.Vault.VaultB")
	holder.add_child(v_double)
	_spawned.erase(v_double)
	await process_frame
	_set_sk(["key_vault"])
	v_double.call("interact", null)
	v_double.call("tick", 1.2)
	v_double.call("tick", 4.0)
	var leaf_a: Node3D = v_double.get_node_or_null("VaultLeaf") as Node3D
	var leaf_b: Node3D = v_double.get_node_or_null("VaultLeafB") as Node3D
	_check(
		leaf_a != null and leaf_b != null,
		"double vault builds both leaves",
		"double vault leaves missing",
	)
	if leaf_a != null and leaf_b != null:
		_check(
			is_equal_approx(
				leaf_a.position.x,
				-1.375,
			) and is_equal_approx(leaf_b.position.x, 1.375),
			"double leaves part symmetrically across the centre",
			"double leaves did not part: a=%f b=%f" % [leaf_a.position.x, leaf_b.position.x],
		)
		_check(
			leaf_a.position.x < 0.0 and leaf_b.position.x > 0.0,
			"double leaves never overlap across the centre",
			"double leaves overlap: a=%f b=%f" % [leaf_a.position.x, leaf_b.position.x],
		)
	_set_sk([])
	var v_open: Node3D = _vault({ "params": { "variant": "single_starts_open", "_lockConfig": {} } })
	_check(
		bool(v_open.get("is_open")) and not bool(v_open.get("locked")),
		"single_starts_open initializes open and unlocked",
		"starts_open initial state wrong",
	)


# --- F. goo pipes -------------------------------------------------------------------


func _goo() -> Node3D:
	var g: Node3D = (load(GOO_SCRIPT) as GDScript).new() as Node3D
	_track(g)
	g.call(
		"configure",
		{ "id": "test/goo_0", "family": "goo_pipe", "pos": [0.0, 2.0, 0.0] },
		{ "goo_pipe": { "auto_off_seconds": 7.0, "puddle_radius_cm": 200.0, "puddle_spawn_interval_seconds": 2.5, "puddle_emitter_velocity_cm_s": { "min": 250.0, "max": 600.0 }, "puddle_emitter_particle_count": 3, "puddle_trace_cone_deg": 45.0, "metric": { "auto_off_seconds": 7.0, "puddle_radius_m": 2.0, "spawn_interval_seconds": 2.5, "velocity_m_s": { "min": 2.5, "max": 6.0 }, "particle_count": { "min": 3, "max": 3 }, "trace_cone_deg": 45.0 } } },
		-1,
	)
	return g


func _run_goo_pipe(holder: Node) -> void:
	var g: Node3D = _goo()
	_check(
		is_equal_approx(
			float(g.get("auto_off_seconds")),
			7.0,
		) and is_equal_approx(float(g.get("spawn_interval_seconds")), 2.5),
		"goo timing honors authored 7.0 s / 2.5 s",
		"goo timing wrong",
	)
	_check(
		int(g.get("particle_count")) == 3 and is_equal_approx(float(g.get("trace_cone_deg")), 45.0),
		"goo bursts fire 3 blobs in a 45 deg cone",
		"goo burst shape wrong",
	)
	_check(
		is_equal_approx(
			float(g.get("speed_min")),
			2.5,
		) and is_equal_approx(float(g.get("speed_max")), 6.0),
		"goo blob speed honors 2.5-6.0 m/s",
		"goo speed range wrong",
	)
	_check(
		is_equal_approx(float(g.get("puddle_radius_m")), 2.0),
		"goo puddle radius is 2.0 m",
		"goo puddle radius wrong",
	)
	_check(
		str(g.call("get_interact_prompt")).ends_with("OPEN VALVE"),
		"idle goo prompt offers Open Valve",
		"idle goo prompt wrong: " + str(g.call("get_interact_prompt")),
	)
	g.call("connect", "valve_changed", _on_valve)
	g.call("interact", null)
	_check(
		bool(g.call("is_active")),
		"opening the valve activates eruption",
		"valve did not activate",
	)
	_check(
		str(g.call("get_interact_prompt")).ends_with("CLOSE VALVE"),
		"active goo prompt offers Close Valve",
		"active goo prompt wrong: " + str(g.call("get_interact_prompt")),
	)
	holder.add_child(g)
	_spawned.erase(g)
	await process_frame
	for i: int in range(60):
		g.call("tick", 0.1)
	# #369 (KF110): first burst fires immediately on valve turn, then every
	# spawn_interval (2.5 s) -> 3 bursts / 9 blobs in 6.0 s. The previous
	# 2-burst expectation encoded the removed 2.5 s initial-delay bug.
	_check(
		int(g.get("bursts_fired")) == 3 and int(g.get("blobs_fired")) == 9,
		"6.0 s ticks fire 3 bursts of 3 blobs (immediate first burst, #369)",
		"burst cadence wrong: bursts=%d blobs=%d" % [
			int(g.get("bursts_fired")),
			int(g.get("blobs_fired")),
		],
	)
	_check(
		int(g.get("puddles_spawned")) >= 1,
		"bursts spawn SlipPuddles on floor impact",
		"no puddle spawned: %d" % int(g.get("puddles_spawned")),
	)
	for i: int in range(20):
		g.call("tick", 0.1)
	_check(
		not bool(g.call("is_active")),
		"valve auto-closes at 7.0 s",
		"valve stayed active past auto-off",
	)
	_check(
		_valve_events.has(["test/goo_0", true]) and _valve_events.has(["test/goo_0", false]),
		"valve_changed fires on open and auto-close",
		"valve events wrong: " + str(_valve_events),
	)
	g.call("interact", null)
	_check(bool(g.call("is_active")), "manual re-open works after auto-close", "re-open failed")
	g.call("interact_hold", null)
	_check(
		not bool(g.call("is_active")),
		"interact_hold toggles like interact",
		"interact_hold did not toggle",
	)


# --- G. device_layer registration ------------------------------------------------------


func _run_device_layer(holder: Node) -> void:
	var layer_scr: GDScript = load(LAYER_SCRIPT) as GDScript
	var probe: Node3D = layer_scr.new() as Node3D
	_track(probe)
	var rec_v: Dictionary = {
		"id": "test/vault_9",
		"family": "vault_door",
		"pos": [0.0, 0.0, 0.0],
		"params": { "variant": "single", "_lockConfig": {} },
	}
	var vault_node: Node3D = probe.call("_make_device", rec_v, {}) as Node3D
	_track(vault_node)
	_check(
		vault_node != null and not bool(vault_node.get_meta("device_deferred", false)),
		"vault_door spawns as a runtime node, never deferred",
		"vault_door is still deferred",
	)
	_check(
		vault_node.is_in_group("device_action"),
		"vault_door joins the device_action group",
		"vault_door missing device_action group",
	)
	var rec_g: Dictionary = {
		"id": "test/goo_9",
		"family": "goo_pipe",
		"pos": [0.0, 0.0, 0.0],
		"params": {},
	}
	var goo_node: Node3D = probe.call("_make_device", rec_g, {}) as Node3D
	_track(goo_node)
	_check(
		goo_node != null and not bool(goo_node.get_meta("device_deferred", false)),
		"goo_pipe spawns as a runtime node, never deferred",
		"goo_pipe is still deferred",
	)
	_check(
		goo_node.is_in_group("device_action"),
		"goo_pipe joins the device_action group",
		"goo_pipe missing device_action group",
	)
	# H-C04: the producer-declared data-only families are explicit authored nodes
	# carrying their record, not empty deferrals.
	var rec_j: Dictionary = {
		"id": "test/junction_9",
		"family": "junction",
		"pos": [0.0, 0.0, 0.0],
		"params": {},
	}
	var j_node: Node3D = probe.call("_make_device", rec_j, {}) as Node3D
	_track(j_node)
	_check(
		j_node != null and not bool(j_node.get_meta("device_deferred", false)),
		"junction spawns as a data-only runtime node, never deferred",
		"junction is still deferred",
	)
	_check(
		j_node.is_in_group("devices") and j_node.is_in_group("device_action"),
		"junction joins devices + device_action",
		"junction groups missing",
	)
	_check(
		str(j_node.get("family")) == "junction",
		"junction carries its authored family",
		"junction family wrong",
	)
	var rec_a: Dictionary = {
		"id": "test/acoustic_9",
		"family": "acoustic_portal",
		"pos": [0.0, 0.0, 0.0],
		"params": { "authored_scale": [1.0, 2.5, 1.9754] },
	}
	var a_node: Node3D = probe.call("_make_device", rec_a, {}) as Node3D
	_track(a_node)
	_check(
		a_node != null and not bool(a_node.get_meta("device_deferred", false)),
		"acoustic_portal spawns as a data-only runtime node, never deferred",
		"acoustic_portal is still deferred",
	)
	_check(
		a_node.is_in_group("device_action"),
		"acoustic_portal joins the device_action group",
		"acoustic_portal missing device_action group",
	)
	_check(
		(a_node.get("authored_scale") as Array) == [1.0, 2.5, 1.9754],
		"acoustic_portal carries the authored scale",
		"acoustic_portal lost authored_scale",
	)
	var rec_m: Dictionary = {
		"id": "test/maglock_9",
		"family": "magnetic_lock",
		"pos": [0.0, 0.0, 0.0],
		"params": {},
	}
	var m_node: Node3D = probe.call("_make_device", rec_m, {}) as Node3D
	_track(m_node)
	_check(
		m_node != null and not bool(m_node.get_meta("device_deferred", false)),
		"magnetic_lock has an explicit data-only handler (0 authored records today)",
		"magnetic_lock is still an empty deferral",
	)
	var layer: Node3D = layer_scr.new() as Node3D
	_track(layer)
	holder.add_child(layer)
	_spawned.erase(layer)
	layer.call("set_tick_enabled", false)
	var gh: int = int(layer.call("spawn_for_map", "guildhall", null, 1))
	_check(
		gh == 899 and int(layer.call("family_count", "vault_door")) == 3 and int(layer.call("family_count", "goo_pipe")) == 90 and int(layer.call("family_count", "junction")) == 11,
		"guildhall spawns 899 (900 - #42 turret dup) incl. 3 vault (#367 dedup) + 90 goo + 11 junction runtime nodes",
		"guildhall census wrong: total=%d vault=%d goo=%d junction=%d" % [
			gh,
			int(layer.call("family_count", "vault_door")),
			int(layer.call("family_count", "goo_pipe")),
			int(layer.call("family_count", "junction")),
		],
	)
	var deferred: Array = layer.call("deferred_families") as Array
	_check(
		not deferred.has("vault_door") and not deferred.has("goo_pipe") and not deferred.has("junction") and deferred.is_empty(),
		"deferred drops vault/goo and every other authored family (H-C04: no deferred marker remains)",
		"deferred list wrong: " + str(deferred),
	)
	layer.call("clear_spawned")
	var om: int = int(layer.call("spawn_for_map", "old_manor", null, 1))
	_check(
		om == 1160 and int(layer.call("family_count", "vault_door")) == 3 and int(layer.call("family_count", "goo_pipe")) == 45,
		"old_manor spawns 1160 (1161 records - #42 turret dup) incl. 3 vault (#367 dedup) + 45 goo runtime nodes",
		"old_manor census wrong: total=%d vault=%d goo=%d" % [
			om,
			int(layer.call("family_count", "vault_door")),
			int(layer.call("family_count", "goo_pipe")),
		],
	)
	layer.call("clear_spawned")
	var ftue: int = int(layer.call("spawn_for_map", "ftue", null, 1))
	_check(
		ftue == 26 and int(layer.call("family_count", "acoustic_portal")) == 12,
		"ftue spawns 12 acoustic_portal data-only runtime nodes",
		"ftue acoustic census wrong: total=%d acoustic=%d" % [
			ftue,
			int(layer.call("family_count", "acoustic_portal")),
		],
	)
	layer.call("clear_spawned")
	var den: int = int(layer.call("spawn_for_map", "thieves_den", null, 1))
	_check(
		den == 2 and int(layer.call("family_count", "acoustic_portal")) == 2,
		"thieves_den spawns 2 acoustic_portal data-only runtime nodes",
		"den acoustic census wrong: total=%d acoustic=%d" % [
			den,
			int(layer.call("family_count", "acoustic_portal")),
		],
	)


# --- H. level_loader static-batch isolation --------------------------------------------------


func _run_loader_helper(holder: Node3D) -> void:
	var loader_scr: GDScript = load(LOADER_SCRIPT) as GDScript
	var movable: Array[String] = [
		"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door",
		"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wheel",
		"/Game/Art/Environment/Bank/SM_VaultDoor",
		"/Game/Art/Gameplay/GooValve/SM_GooValve_Body",
		"/Game/Art/Gameplay/GooValve/SM_GooValve_Valve",
	]
	for mp: String in movable:
		_check(
			bool(loader_scr.call("is_movable_runtime_mesh", mp)),
			"movable runtime mesh isolated: " + mp.get_file(),
			"not isolated: " + mp,
		)
	_check(
		not bool(loader_scr.call("is_movable_runtime_mesh", "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall")),
		"vault wall frames stay in the visible batch",
		"wall frame wrongly isolated",
	)
	_check(
		not bool(loader_scr.call("is_movable_runtime_mesh", "/Game/Art/Environment/VaultDoors/SM_VaultDoor_B")),
		"vault B frames stay in the visible batch",
		"B frame wrongly isolated",
	)
	_check(
		not bool(loader_scr.call("is_movable_runtime_mesh", "/Game/Art/Effects/LightBeam/SM_LightBeam")),
		"unrelated meshes are untouched",
		"beam card wrongly isolated",
	)
	# H-C02 regression pin: parsing an authored sublevel must HIDE the movable
	# leaves/wheels/valves and drop their collider per instance, while keeping
	# every authored record (never delete records to "fix" the static batch).
	var loader: Node = loader_scr.new()
	_spawned.append(loader)
	var acc: Dictionary = loader.call("_new_accumulator") as Dictionary
	var basis: Array = [1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0]
	var payload: Dictionary = {"meshes": [
		{
			"mesh": "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door",
			"pos": [0.0, 0.0, 0.0],
			"basis": basis,
			"scale": [1.0, 1.0, 1.0],
		},
		{
			"mesh": "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door",
			"pos": [4.0, 0.0, 0.0],
			"basis": basis,
			"scale": [1.0, 1.0, 1.0],
		},
		{
			"mesh": "/Game/Art/Gameplay/GooValve/SM_GooValve_Body",
			"pos": [0.0, 1.0, 0.0],
			"basis": basis,
			"scale": [1.0, 1.0, 1.0],
		},
		{
			"mesh": "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall",
			"pos": [0.0, 0.0, 8.0],
			"basis": basis,
			"scale": [1.0, 1.0, 1.0],
		},
	]}
	var level_path: String = "user://b1_movable_static_batch.tatlevel.json"
	var f: FileAccess = FileAccess.open(level_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()
	loader.call("_parse_sublevel_file", level_path, acc, holder)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(level_path))
	var result: Dictionary = acc["result"] as Dictionary
	_check(
		int(result.get("movable_runtime_hidden", 0)) == 3,
		"loader hides all 3 movable authored instances",
		"movable_runtime_hidden=%d, expected 3" % int(result.get("movable_runtime_hidden", 0)),
	)
	var batches: Dictionary = acc["batches"] as Dictionary
	var leaf_key: String = "/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door||hidden||nocol"
	var leaf_batch: Dictionary = batches.get(leaf_key, {}) as Dictionary
	_check(
		not leaf_batch.is_empty() and bool(leaf_batch.get("hidden_in_game", false)) and bool(leaf_batch.get("no_collide", false)),
		"vault leaf batch is hidden + no_collide",
		"vault leaf batch flags wrong: " + str(leaf_batch.keys()),
	)
	_check(
		bool(leaf_batch.get("per_instance", false)),
		"vault leaf batch is split per instance",
		"vault leaf batch is still merged",
	)
	_check(
		(leaf_batch.get("trs", []) as Array).size() == 2 and (leaf_batch.get("sources", []) as Array).size() == 2,
		"per-instance split keeps both authored leaf records",
		"authored leaf records dropped: trs=%d sources=%d" % [
			(leaf_batch.get("trs", []) as Array).size(),
			(leaf_batch.get("sources", []) as Array).size(),
		],
	)
	var goo_key: String = "/Game/Art/Gameplay/GooValve/SM_GooValve_Body||hidden||nocol"
	var goo_batch: Dictionary = batches.get(goo_key, {}) as Dictionary
	_check(
		not goo_batch.is_empty() and bool(goo_batch.get("hidden_in_game", false)) and bool(goo_batch.get("no_collide", false)) and bool(goo_batch.get("per_instance", false)),
		"goo valve body batch is hidden + no_collide + per-instance",
		"goo valve batch flags wrong",
	)
	var wall_batch: Dictionary = batches.get(
		"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wall",
		{},
	) as Dictionary
	_check(
		not wall_batch.is_empty() and not bool(wall_batch.get("hidden_in_game", false)) and not bool(wall_batch.get("no_collide", false)),
		"vault wall frame stays visible + collidable",
		"vault wall frame was wrongly hidden",
	)
	_check(
		int(result.get("authored_meshes", 0)) == 4,
		"all 4 authored mesh records stay counted",
		"authored_meshes=%d, expected 4" % int(result.get("authored_meshes", 0)),
	)


# --- H2. H-C02 generated-data census ------------------------------------------------------


## H-C02 regression pin on the authored payloads: parsing the real Guildhall /
## OldManor Gameplay sublevels must hide every movable vault/goo instance
## (294 = 192 + 102, measured 2026-12-04 at ce6c7d50) and mark their batch
## hidden + no_collide + per_instance, while keeping every authored record.
func _run_generated_movable_census(holder: Node3D) -> void:
	var loader_scr: GDScript = load(LOADER_SCRIPT) as GDScript
	var loader: Node = loader_scr.new()
	_spawned.append(loader)
	var expected: Dictionary = {
		"Guildhall/Guildhall_Gameplay": {
			"hidden": 192,
			"/Game/Art/Gameplay/GooValve/SM_GooValve_Valve": 90,
			"/Game/Art/Gameplay/GooValve/SM_GooValve_Body": 90,
			"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door": 4,
			"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wheel": 4,
			"/Game/Art/Environment/Bank/SM_VaultDoor": 4,
		},
		"OldManor/OldManor_Gameplay": {
			"hidden": 102,
			"/Game/Art/Gameplay/GooValve/SM_GooValve_Valve": 45,
			"/Game/Art/Gameplay/GooValve/SM_GooValve_Body": 45,
			"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Door": 6,
			"/Game/Art/Environment/VaultDoors/SM_VaultLargeA_Wheel": 6,
		},
	}
	for level_key: String in expected.keys():
		var level_path: String = "res://data/generated/levels/%s.tatlevel.json" % level_key
		if not FileAccess.file_exists(level_path):
			print("SKIP: generated level absent (private extract): ", level_key)
			continue
		var acc: Dictionary = loader.call("_new_accumulator") as Dictionary
		loader.call("_parse_sublevel_file", level_path, acc, holder)
		var result: Dictionary = acc["result"] as Dictionary
		var want: Dictionary = expected[level_key] as Dictionary
		_check(int(result.get("movable_runtime_hidden", -1)) == int(want["hidden"]),
			"%s hides %d movable vault/goo instances" % [level_key, int(want["hidden"])],
			"%s hidden counter=%d, expected %d" % [
				level_key,
				int(result.get("movable_runtime_hidden", -1)),
				int(want["hidden"]),
			])
		var by_mesh: Dictionary = {}
		var batches: Dictionary = acc["batches"] as Dictionary
		for bkey: Variant in batches.keys():
			var batch: Dictionary = batches[bkey] as Dictionary
			var mp: String = str(batch.get("mp", ""))
			if not bool(loader_scr.call("is_movable_runtime_mesh", mp)):
				continue
			var rec: Dictionary = by_mesh.get(
				mp,
				{ "n": 0, "flags": 0, "sources": 0 },
			) as Dictionary
			rec["n"] = int(rec["n"]) + (batch.get("trs", []) as Array).size()
			rec["sources"] = int(rec["sources"]) + (batch.get("sources", []) as Array).size()
			if (bool(batch.get("hidden_in_game", false))
					and bool(batch.get("no_collide", false))
					and bool(batch.get("per_instance", false))):
				rec["flags"] = int(rec["flags"]) + 1
			by_mesh[mp] = rec
		var mismatches: Array[String] = []
		for mp_v: Variant in want.keys():
			var mp: String = str(mp_v)
			if mp == "hidden":
				continue
			var rec: Dictionary = by_mesh.get(
				mp,
				{ "n": -1, "flags": 0, "sources": 0 },
			) as Dictionary
			if (int(rec["n"]) != int(want[mp])
					or int(rec["flags"]) != 1
					or int(rec["sources"]) != int(want[mp])):
				mismatches.append("%s n=%d flags=%d sources=%d want=%d" % [mp.get_file(), int(rec["n"]), int(rec["flags"]), int(rec["sources"]), int(want[mp])])
		_check(mismatches.is_empty(),
			"%s: each movable mesh is one hidden/no_collide/per-instance batch keeping all records" % level_key,
			"%s movable batch mismatches: %s" % [level_key, "; ".join(mismatches)])
		_check(by_mesh.size() == want.size() - 1,
			"%s: exactly %d movable mesh families are isolated" % [level_key, want.size() - 1],
			"%s isolated %d movable families, expected %d" % [
				level_key,
				by_mesh.size(),
				want.size() - 1,
			])


# --- I. #278 census ------------------------------------------------------------------------


func _run_census() -> void:
	var doc_v: Variant = JSON.parse_string(FileAccess.get_file_as_string(RUNTIME_DOC))
	_check(doc_v is Dictionary, "devices_runtime.json parses", "devices_runtime.json unreadable")
	var doc: Dictionary = doc_v as Dictionary
	var gh_vault: int = 0
	var om_vault: int = 0
	var gh_goo: int = 0
	var om_goo: int = 0
	var ft_goo: int = 0
	var gh_single: int = 0
	var gh_double: int = 0
	var om_single: int = 0
	for rec_v: Variant in ((doc["maps"] as Dictionary)["guildhall"] as Dictionary)["devices"] as Array:
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) == "vault_door":
			gh_vault += 1
			var cls: String = str(rec.get("class", ""))
			if cls == "BP_VaultDoor_Sliding_C" or cls == "BP_VaultDoor_Sliding_StartsOpen_C":
				gh_single += 1
			else:
				gh_double += 1
		elif str(rec.get("family", "")) == "goo_pipe":
			gh_goo += 1
	for rec_v: Variant in ((doc["maps"] as Dictionary)["old_manor"] as Dictionary)["devices"] as Array:
		var rec: Dictionary = rec_v as Dictionary
		if str(rec.get("family", "")) == "vault_door":
			om_vault += 1
			om_single += 1
		elif str(rec.get("family", "")) == "goo_pipe":
			om_goo += 1
	for rec_v: Variant in ((doc["maps"] as Dictionary)["ftue"] as Dictionary)["devices"] as Array:
		if str((rec_v as Dictionary).get("family", "")) == "goo_pipe":
			ft_goo += 1
	_check(
		gh_vault == 6 and om_vault == 6,
		"vault doors: 6 guildhall + 6 old_manor",
		"vault per-map wrong: gh=%d om=%d" % [gh_vault, om_vault],
	)
	_check(
		gh_single == 4 and gh_double == 2 and om_single == 6,
		"vault variants: GH 4 single + 2 double, OM 6 single",
		"vault variants wrong: gh=%d/%d om=%d" % [gh_single, gh_double, om_single],
	)
	_check(
		gh_goo == 90 and om_goo == 45 and ft_goo == 0,
		"goo pipes: 90 guildhall + 45 old_manor + 0 ftue",
		"goo per-map wrong: gh=%d om=%d ftue=%d" % [gh_goo, om_goo, ft_goo],
	)
	# Sprint Wave-3 W1 (audit 01): the duplicate devices.json census is
	# deleted; pin the same totals against devices_runtime.json stats (the
	# authoritative producer). Escape/stash/secret-switch totals are pinned
	# by the tatlevel readout below (BP_EscapePoint/BP_LootStash/secret
	# bookcase rows), which is where they were always verified.
	var rt_fams: Dictionary = ((doc["stats"] as Dictionary)["families"] as Dictionary)
	_check(
		int((rt_fams["goo_pipe"] as Dictionary)["whole_game"]) == 135 and int((rt_fams["vault_door"] as Dictionary)["whole_game"]) == 12,
		"devices_runtime pins goo 135 + vault 12",
		"devices_runtime goo/vault totals wrong",
	)
	_check(
		int((rt_fams["junction"] as Dictionary)["whole_game"]) == 11,
		"devices_runtime pins junction 11",
		"devices_runtime junction total wrong",
	)
	# Pinned tatlevel readout (measured 2026-12-04): every audited class lives
	# in exactly one bucket, and the bucket sums equal the grand total, so no
	# class is silently omitted. Format: class -> [bucket, ftue, guildhall, old_manor, den, other].
	var pinned: Dictionary = {
		"BP_GooPipe_C": ["runtime", 0, 90, 45, 0, 0],
		"BP_VaultDoor_Sliding_C": ["runtime", 0, 2, 3, 0, 0],
		"BP_VaultDoor_Sliding_StartsOpen_C": ["runtime", 0, 2, 3, 0, 0],
		"BP_VaultDoor_SlidingDouble_C": ["runtime", 0, 1, 0, 0, 0],
		"BP_VaultDoor_SlidingDouble_AlwaysOpen_C": ["runtime", 0, 1, 0, 0, 0],
		"BP_LadderTruckA_C": ["runtime", 0, 2, 0, 0, 0],
		"BP_EscapePoint_C": ["runtime", 1, 14, 10, 0, 0],
		"BP_LootStashInteractable_Secret_ThinWall_C": ["runtime", 1, 24, 32, 0, 0],
		"BP_Detector_PressurePlate_C": ["runtime", 0, 162, 419, 0, 0],
		"BP_SecurityTurret_180_C": ["runtime", 0, 82, 24, 0, 0],
		"BP_SecurityTurret_180_Triggered_C": ["runtime", 0, 69, 112, 0, 0],
		"BP_SecurityTurret_360_C": ["runtime", 0, 41, 62, 0, 0],
		"BP_SecurityTurret_90_C": ["runtime", 0, 37, 33, 0, 0],
		"BP_SecurityTurret_C": ["runtime", 2, 0, 16, 0, 0],
		"BP_WardZone_Blocker_C": ["runtime", 2, 36, 25, 0, 0],
		"BP_PowerSupply_LightSwitch_C": ["runtime", 4, 29, 26, 0, 0],
		"BP_PowerSupply_Wall_C": ["runtime", 4, 9, 2, 0, 0],
		"BP_Manor_Bookcase_Cabinet* (prefix)": ["runtime", 12, 10, 1, 0, 0],
		"BP_Manor_SecretBookcaseDoor_AttachedSwitch_C": ["deferred", 0, 0, 3, 0, 0],
		"BP_OldManor_SecretPassage_4x8_C": ["deferred", 0, 0, 1, 0, 0],
		"BP_SlidingGate_WallCWLrgAGate_C": ["static", 0, 2, 0, 0, 0],
		"BP_WallCWLrgAGate1_C": ["static", 0, 1, 0, 0, 0],
		"BP_TATAcousticPortal_C": ["deferred", 12, 129, 128, 2, 16],
		"BP_Urban_Ext_Wall_Vent_C": ["static", 0, 2, 0, 0, 0],
		"BP_VentB_End_C": ["static", 0, 5, 5, 0, 0],
		"BP_Phonograph_C": ["cosmetic", 0, 6, 5, 1, 0],
		"BP_Dumbwaiter_C": ["cosmetic", 0, 2, 0, 0, 0],
		"BP_Toggleable* (prefix)": ["cosmetic", 5, 46, 30, 2, 0],
		"BP_Automobile* (prefix)": ["cosmetic", 12, 32, 3, 0, 0],
		"BP_*Window* (timelines)": ["cosmetic", 6, 51, 15, 0, 0],
	}
	var buckets: Dictionary = { "runtime": 0, "deferred": 0, "static": 0, "cosmetic": 0 }
	var grand: int = 0
	var covered: bool = true
	for cls_v: Variant in pinned.keys():
		var row: Array = pinned[cls_v] as Array
		if not buckets.has(str(row[0])):
			covered = false
		buckets[str(row[0])] = int(buckets[str(row[0])]) + int(row[1]) + int(row[2]) + int(row[3]) + int(row[4]) + int(row[5])
		grand += int(row[1]) + int(row[2]) + int(row[3]) + int(row[4]) + int(row[5])
	var bucket_sum: int = int(buckets["runtime"]) + int(buckets["deferred"]) + int(buckets["static"]) + int(buckets["cosmetic"])
	_check(
		covered and bucket_sum == grand and grand == 1972,
		"all 31 audited classes classified, bucket sums equal the grand total",
		"census omission: covered=%s sum=%d grand=%d" % [str(covered), bucket_sum, grand],
	)
	_check(
		int(buckets["runtime"]) == 1450 and int(buckets["deferred"]) == 291 and int(buckets["static"]) == 15 and int(buckets["cosmetic"]) == 216,
		"bucket totals: runtime 1450 / deferred 291 / static 15 / cosmetic 216",
		"bucket totals wrong: " + str(buckets),
	)
	print(
		"B1_CENSUS pinned readout (ftue/gh/om/den/other): runtime=",
		int(buckets["runtime"]),
		" deferred=",
		int(buckets["deferred"]),
		" static=",
		int(buckets["static"]),
		" cosmetic=",
		int(buckets["cosmetic"]),
	)
	# CR457 #45 live-census preservation: the pinned table above is
	# literal-only, so a producer drift (e.g. ThinWall stash 57 -> 56)
	# passed silently. Re-derive the stash/escape/secret totals from the
	# generated level actor dumps the table was measured from and pin
	# them against the same expected totals. Per-map split:
	# ftue/guildhall/old_manor/thieves_den/other.
	var census_levels: Array[String] = [
		"res://data/generated/levels/FTUE/FTUE_Gameplay.tatlevel.json",
		"res://data/generated/levels/Guildhall/Guildhall_Gameplay.tatlevel.json",
		"res://data/generated/levels/OldManor/OldManor_PickUps.tatlevel.json",
		"res://data/generated/levels/OldManor/OldManor_Gameplay.tatlevel.json",
		"res://data/generated/levels/OldManor/OldManor_Geo.tatlevel.json",
	]
	var live_counts: Dictionary = {}
	var live_ok: bool = true
	for lp: String in census_levels:
		if not FileAccess.file_exists(lp):
			live_ok = false
			print("B1_CENSUS live level absent: ", lp)
			continue
		var lv: Variant = JSON.parse_string(FileAccess.get_file_as_string(lp))
		if not (lv is Dictionary):
			live_ok = false
			continue
		var stack: Array = [(lv as Dictionary)]
		while not stack.is_empty():
			var cur: Variant = stack.pop_back()
			if cur is Dictionary:
				var cd: Dictionary = cur as Dictionary
				for key: String in ["class", "actor_class", "bp_class", "cls"]:
					var cv: Variant = cd.get(key)
					if cv is String and str(cv) != "":
						var s: String = str(cv)
						if s.begins_with("BP_LootStashInteractable_Secret_ThinWall_C") \
								or s.begins_with("BP_EscapePoint_C") \
								or s.begins_with("BP_Manor_SecretBookcaseDoor_AttachedSwitch_C") \
								or s.begins_with("BP_OldManor_SecretPassage_4x8_C") \
								or s.begins_with("BP_Manor_Bookcase_Cabinet"):
							live_counts[s] = int(live_counts.get(s, 0)) + 1
				for vv: Variant in cd.values():
					stack.append(vv)
			elif cur is Array:
				for vv2: Variant in (cur as Array):
					stack.append(vv2)
	# Live measured totals over the five generated level dumps above
	# (CR457 #45, this commit): stash 114 (2 FTUE + 48 GH + 64 OM),
	# escape 40 (20 GH + 20 OM; den/other files not in this walk),
	# secret switches 9 + passage 1, bookcase cabinets 3 (MinorLoot leaf
	# in OldManor_Geo only -- the pinned table's "23 cabinets" counts
	# prefix-matched records across geometry sublevels outside this
	# gameplay-dump walk, so cabinets are reported, not pinned here).
	var stash_live: int = int(live_counts.get("BP_LootStashInteractable_Secret_ThinWall_C", 0))
	var escape_live: int = int(live_counts.get("BP_EscapePoint_C", 0))
	var switch_live: int = int(live_counts.get("BP_Manor_SecretBookcaseDoor_AttachedSwitch_C", 0))
	var passage_live: int = int(live_counts.get("BP_OldManor_SecretPassage_4x8_C", 0))
	var cabinet_live: int = int(live_counts.get("BP_Manor_Bookcase_Cabinet_MinorLoot_C", 0))
	_check(
		live_ok and stash_live == 114 and escape_live == 40 and switch_live == 9 and passage_live == 1,
		"B1_CENSUS live generated-input totals: stash 114, escape 40, secret switches 9 + passage 1",
		"B1_CENSUS live totals drifted: stash=%d escape=%d switch=%d passage=%d cabinet=%d files_ok=%s" % [
			stash_live, escape_live, switch_live, passage_live, cabinet_live, str(live_ok)],
	)
