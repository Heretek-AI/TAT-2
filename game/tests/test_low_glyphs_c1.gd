extends SceneTree
## Worker C1 (H-L06 / H-L08 / H-L09): verify all 9 owned interactable/device/quest
## scripts route prompts through InputGlyphs (no hardcoded "[E]" / "[F]") and
## resolve cleanly on both KBM and Gamepad.
##
## Run:
##   tools/godot --headless --path game --script res://tests/test_low_glyphs_c1.gd

var fails: int = 0
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if cond:
		print("PASS: ", msg)
	else:
		fails += 1
		print("FAIL: ", msg)


func _initialize() -> void:
	await process_frame
	_run()


func _run() -> void:
	var prev_device: String = InputGlyphs.current_device()
	var kbm_prefix: String = InputGlyphs.bracket("interact", InputGlyphs.DEVICE_KB) + " "
	var pad_prefix: String = InputGlyphs.bracket("interact", InputGlyphs.DEVICE_PAD) + " "

	_check(kbm_prefix == "[F] ", "InputGlyphs KBM interact bracket is [F] (got '%s')" % kbm_prefix)
	_check(pad_prefix == "[X] ", "InputGlyphs Pad interact bracket is [X] (got '%s')" % pad_prefix)

	# 1. lockable_door.gd
	var lockable_script: GDScript = load("res://src/interact/swinging_door.gd") as GDScript
	var lockable: Node = lockable_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var ld_kbm: String = str(lockable.call("get_interact_prompt"))
	var ld_sec_kbm: String = str(lockable.call("get_interact_secondary_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var ld_pad: String = str(lockable.call("get_interact_prompt"))
	var ld_sec_pad: String = str(lockable.call("get_interact_secondary_prompt"))
	_check(
		ld_kbm.begins_with(kbm_prefix) and not ld_kbm.begins_with("[E]"),
		"lockable_door primary KBM uses InputGlyphs (got '%s')" % ld_kbm,
	)
	_check(
		ld_pad.begins_with(pad_prefix),
		"lockable_door primary Pad uses InputGlyphs (got '%s')" % ld_pad,
	)
	_check(
		ld_sec_kbm.begins_with(kbm_prefix),
		"lockable_door secondary KBM uses InputGlyphs (got '%s')" % ld_sec_kbm,
	)
	_check(
		ld_sec_pad.begins_with(pad_prefix),
		"lockable_door secondary Pad uses InputGlyphs (got '%s')" % ld_sec_pad,
	)
	lockable.free()

	# 2. swinging_door.gd
	var swing_script: GDScript = load("res://src/interact/swinging_door.gd") as GDScript
	var swing: Node = swing_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var sd_kbm: String = str(swing.call("get_interact_prompt"))
	var sd_sec_kbm: String = str(swing.call("get_interact_secondary_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var sd_pad: String = str(swing.call("get_interact_prompt"))
	var sd_sec_pad: String = str(swing.call("get_interact_secondary_prompt"))
	_check(
		sd_kbm.begins_with(kbm_prefix) and not sd_kbm.begins_with("[E]"),
		"swinging_door primary KBM uses InputGlyphs (got '%s')" % sd_kbm,
	)
	_check(
		sd_pad.begins_with(pad_prefix),
		"swinging_door primary Pad uses InputGlyphs (got '%s')" % sd_pad,
	)
	_check(
		sd_sec_kbm.begins_with(kbm_prefix),
		"swinging_door secondary KBM uses InputGlyphs (got '%s')" % sd_sec_kbm,
	)
	_check(
		sd_sec_pad.begins_with(pad_prefix),
		"swinging_door secondary Pad uses InputGlyphs (got '%s')" % sd_sec_pad,
	)
	swing.free()

	# 3. loot_container.gd
	var container_script: GDScript = load("res://src/interact/loot_container.gd") as GDScript
	var container: Node = container_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var lc_kbm: String = str(container.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var lc_pad: String = str(container.call("get_interact_prompt"))
	_check(
		lc_kbm.begins_with(kbm_prefix) and not lc_kbm.begins_with("[E]"),
		"loot_container KBM uses InputGlyphs (got '%s')" % lc_kbm,
	)
	_check(
		lc_pad.begins_with(pad_prefix),
		"loot_container Pad uses InputGlyphs (got '%s')" % lc_pad,
	)
	container.free()

	# 4. loot_inventory.gd
	var inv_script: GDScript = load("res://src/interact/loot_inventory.gd") as GDScript
	var item := DummyLootItem.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var li_kbm: String = str(inv_script.call("prompt_for", item))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var li_pad: String = str(inv_script.call("prompt_for", item))
	_check(
		li_kbm == "[F] Steal Purse" and not li_kbm.begins_with("[E]"),
		"loot_inventory KBM uses InputGlyphs (got '%s')" % li_kbm,
	)
	_check(li_pad == "[X] Steal Purse", "loot_inventory Pad uses InputGlyphs (got '%s')" % li_pad)
	item.is_quest_item = true
	item.display_name = "Theban Owl"
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var li_q_kbm: String = str(inv_script.call("prompt_for", item))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var li_q_pad: String = str(inv_script.call("prompt_for", item))
	_check(
		li_q_kbm == "[F] Take Theban Owl" and not li_q_kbm.begins_with("[E]"),
		"loot_inventory quest KBM uses InputGlyphs (got '%s')" % li_q_kbm,
	)
	_check(
		li_q_pad == "[X] Take Theban Owl",
		"loot_inventory quest Pad uses InputGlyphs (got '%s')" % li_q_pad,
	)
	item.free()

	# 5. loot_stash.gd
	var stash_script: GDScript = load("res://src/interact/loot_stash.gd") as GDScript
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var ls_dep_kbm: String = str(stash_script.call("prompt_for", 1, true))
	var ls_empty_kbm: String = str(stash_script.call("prompt_for", 1, false))
	var ls_spent_kbm: String = str(stash_script.call("prompt_for", 0, false))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var ls_dep_pad: String = str(stash_script.call("prompt_for", 1, true))
	var ls_empty_pad: String = str(stash_script.call("prompt_for", 1, false))
	var ls_spent_pad: String = str(stash_script.call("prompt_for", 0, false))
	_check(
		ls_dep_kbm.begins_with(kbm_prefix),
		"loot_stash deposit KBM uses InputGlyphs (got '%s')" % ls_dep_kbm,
	)
	_check(
		ls_dep_pad.begins_with(pad_prefix),
		"loot_stash deposit Pad uses InputGlyphs (got '%s')" % ls_dep_pad,
	)
	_check(
		ls_empty_kbm.begins_with(kbm_prefix),
		"loot_stash empty KBM uses InputGlyphs (got '%s')" % ls_empty_kbm,
	)
	_check(
		ls_empty_pad.begins_with(pad_prefix),
		"loot_stash empty Pad uses InputGlyphs (got '%s')" % ls_empty_pad,
	)
	_check(
		ls_spent_kbm.begins_with(kbm_prefix),
		"loot_stash spent KBM uses InputGlyphs (got '%s')" % ls_spent_kbm,
	)
	_check(
		ls_spent_pad.begins_with(pad_prefix),
		"loot_stash spent Pad uses InputGlyphs (got '%s')" % ls_spent_pad,
	)

	# 6. clue_item.gd
	var clue_script: GDScript = load("res://src/interact/clue_item.gd") as GDScript
	var clue: Node = clue_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var cl_kbm: String = str(clue.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var cl_pad: String = str(clue.call("get_interact_prompt"))
	_check(
		cl_kbm.begins_with(kbm_prefix) and not cl_kbm.begins_with("[E]"),
		"clue_item KBM uses InputGlyphs (got '%s')" % cl_kbm,
	)
	_check(cl_pad.begins_with(pad_prefix), "clue_item Pad uses InputGlyphs (got '%s')" % cl_pad)
	clue.free()

	# 7. world_pickup.gd
	var pickup_script: GDScript = load("res://src/interact/world_pickup.gd") as GDScript
	var pickup: Node = pickup_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var wp_kbm: String = str(pickup.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var wp_pad: String = str(pickup.call("get_interact_prompt"))
	_check(
		wp_kbm.begins_with(kbm_prefix) and not wp_kbm.begins_with("[E]"),
		"world_pickup KBM uses InputGlyphs (got '%s')" % wp_kbm,
	)
	_check(wp_pad.begins_with(pad_prefix), "world_pickup Pad uses InputGlyphs (got '%s')" % wp_pad)
	pickup.free()

	# 8. power_source.gd
	# 06-133/06-63 (Depth-1 closure): the prompt reflects switched-vs-powered:
	# initial state is OFF (06-63 base no starts_on) so the prompt reads
	# "POWER ON" (the action offered); broken reads "BROKEN (ON/OFF)" by
	# switched_on. The old pins expected the bare OFF/BROKEN forms.
	var power_script: GDScript = load("res://src/devices/power_source.gd") as GDScript
	var power: Node = power_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var ps_on_kbm: String = str(power.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var ps_on_pad: String = str(power.call("get_interact_prompt"))
	power.set("broken", true)
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var ps_brk_kbm: String = str(power.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var ps_brk_pad: String = str(power.call("get_interact_prompt"))
	_check(ps_on_kbm == "[F] POWER ON", "power_source KBM uses InputGlyphs (got '%s')" % ps_on_kbm)
	_check(ps_on_pad == "[X] POWER ON", "power_source Pad uses InputGlyphs (got '%s')" % ps_on_pad)
	_check(
		ps_brk_kbm == "[F] POWER SUPPLY BROKEN (OFF)",
		"power_source broken KBM uses InputGlyphs (got '%s')" % ps_brk_kbm,
	)
	_check(
		ps_brk_pad == "[X] POWER SUPPLY BROKEN (OFF)",
		"power_source broken Pad uses InputGlyphs (got '%s')" % ps_brk_pad,
	)
	power.free()

	# 9. npc_clue_actor.gd
	var npc_script: GDScript = load("res://src/quests/npc_clue_actor.gd") as GDScript
	var npc: Node = npc_script.new()
	InputGlyphs.set_device(InputGlyphs.DEVICE_KB)
	var npc_kbm: String = str(npc.call("get_interact_prompt"))
	InputGlyphs.set_device(InputGlyphs.DEVICE_PAD)
	var npc_pad: String = str(npc.call("get_interact_prompt"))
	_check(
		npc_kbm == "[F] Talk" and not npc_kbm.begins_with("[E]"),
		"npc_clue_actor KBM uses InputGlyphs (got '%s')" % npc_kbm,
	)
	_check(npc_pad == "[X] Talk", "npc_clue_actor Pad uses InputGlyphs (got '%s')" % npc_pad)
	npc.free()

	InputGlyphs.set_device(prev_device)
	print("LOW_GLYPHS_C1_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(0 if fails == 0 else 1)


class DummyLootItem extends Node:
	var display_name: String = "Purse"
	var item_name: String = "Purse"
	var loot_tier: String = "minor"
	var is_quest_item: bool = false
	var personal_quest_id: String = ""
