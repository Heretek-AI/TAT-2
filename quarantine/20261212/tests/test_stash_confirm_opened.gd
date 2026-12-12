extends SceneTree
## Leaf 3-5 regression: stash confirm SHOW must not mark the trigger opened.
##
## Bug (audit buglet, docs/audit_line_by_line/07_interactables_loot.md:66):
## loot_container.gd:800-801 set opened=true+meta when the HUD confirm panel
## was SHOWN, before any deposit. Cancel/walk-away left the stash flagged
## opened with nothing deposited. Fix: opened is set only in
## _do_deposit_stash on confirmation (loot_container.gd:807-808).
##
## Run (serialized, window must be lock-free):
##   tools/godot_locked.sh --headless --path game \
##     --script res://tests/test_stash_confirm_opened.gd
## Exit 0 + "SUMMARY: fails=0" = pass; exit 1 = regression present.

const HUD_SCRIPT := "res://src/ui/hud.gd"
const CONTAINER_SCRIPT := "res://src/interact/loot_container.gd"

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
 call_deferred("_run")


func _wait(n: int) -> void:
 for _i: int in range(n):
  await process_frame


func _run() -> void:
 var hud_script: GDScript = load(HUD_SCRIPT) as GDScript
 var container_script: GDScript = load(CONTAINER_SCRIPT) as GDScript
 _check(hud_script != null, "hud.gd loads")
 _check(container_script != null, "loot_container.gd loads")

 var gs: Node = root.get_node_or_null("/root/GameState")
 _check(gs != null, "GameState present for stash-confirm check")
 if gs == null:
  print("SUMMARY: fails=%d checks=%d" % [fails, checks])
  quit(1)
  return

 var carried_snap: Array = (gs.get("carried_loot") as Array).duplicate(true)
 var stashed_snap: int = int(gs.get("stashed_loot_value"))
 var tracking_snap: bool = bool(gs.get("carried_tracking_active"))

 var hud: CanvasLayer = hud_script.new() as CanvasLayer
 hud.name = "Leaf35Hud"
 root.add_child(hud)
 hud.add_to_group("hud")
 await _wait(4)
 hud.set_process(false)

 var stash_box: Area3D = container_script.new() as Area3D
 stash_box.name = "Leaf35Stash"
 stash_box.set("is_stash", true)
 stash_box.set("stash_uses", 1)
 root.add_child(stash_box)
 await _wait(1)

 var carried_arr: Array = gs.get("carried_loot") as Array
 carried_arr.clear()
 carried_arr.append({"name": "CatStatue", "display_name": "Cat Statue",
  "value": 225, "tier": "major", "slot_cost": 1, "is_quest_item": false})
 gs.set("stashed_loot_value", 1000)
 gs.set("carried_tracking_active", true)

 _check(not bool(stash_box.get("opened")), "pre-interact stash not opened")
 stash_box.call("interact", null)
 _check(hud.has_method("is_stash_confirm_open") and bool(hud.call("is_stash_confirm_open")),
  "interact opens confirm panel (precondition)")
 _check(int(gs.get("stashed_loot_value")) == 1000 and (gs.get("carried_loot") as Array).size() == 1,
  "no deposit before confirmation")
 # THE regression assertions: showing the panel must not mark opened.
 _check(not bool(stash_box.get("opened")),
  "confirm SHOW does not set opened (regression)")
 _check(not bool(stash_box.get_meta("opened")) if stash_box.has_meta("opened") else true,
  "confirm SHOW does not set opened meta (regression)")
 _check(int(stash_box.get("stash_uses")) == 1, "confirm SHOW consumes no use")

 # Cancel via joypad B (KBM devices accept ESC the same way; B is always
 # registered by the confirm _input handler on pad).
 var ev := InputEventJoypadButton.new()
 ev.button_index = JOY_BUTTON_B
 ev.pressed = true
 hud.call("_input", ev)
 _check(not bool(hud.call("is_stash_confirm_open")), "cancel closes the confirm panel")
 _check(not bool(stash_box.get("opened")), "cancel leaves opened==false (regression)")
 _check(int(stash_box.get("stash_uses")) == 1, "cancel consumes no use")
 _check(int(gs.get("stashed_loot_value")) == 1000, "cancel deposits nothing")

 stash_box.queue_free()
 gs.set("carried_loot", carried_snap)
 gs.set("stashed_loot_value", stashed_snap)
 gs.set("carried_tracking_active", tracking_snap)

 print("SUMMARY: fails=%d checks=%d" % [fails, checks])
 quit(0 if fails == 0 else 1)
