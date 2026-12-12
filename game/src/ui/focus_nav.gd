class_name FocusNav
extends RefCounted
## Activation-focus for every menu (cycle6 REAP-UI rewrite).
##
## Shipped model (CommonUI activatable widgets, not a neighbour table):
## `UTATActivatableWidget : UCommonActivatableWidget` (TAT.hpp:8301-8306)
## carries only `InputMode`/`GameMouseCaptureMode`; lifecycle is engine
## CommonUI — `ActivateWidget` (CommonUI.hpp:212), `bIsActive` (:193),
## `BP_OnActivated`/`BP_OnDeactivated` (:208/:207), optional
## `bAutoActivate` (:181). Layout push/pop by layer tag is
## `UTATLayoutSubsystem.PushWidget/PopWidget` (TAT.hpp:10554-10556).
## No port widget stack is invented here: this file only implements the
## activation-focus slice the existing screens consume.
##
## Desired focus target: authored `BP_GetDesiredFocusTarget` overrides
## exist on 13 widgets; three have recoverable logic in the extract —
## MainMenu returns `GetFirstVisibleChild` over its ButtonsBox slots
## (`UTATUIFunctionLibrary::GetFirstVisibleChild`, TAT.hpp:13839; JSON
## local `CallFunc_GetFirstVisibleChild_ReturnValue` in
## `extracted/json/UI/Frontend/BPUI_MainMenu.json`), Settings_Input takes
## the first list entry, MissionLobby gates on `IsVisible`. The other
## overrides are stubs (no locals): graph body UNKNOWN, so for those the
## fallback below is labelled `## Port-only:` and does not claim authored
## logic. Neighbour movement is Godot's default traversal; no authored
## neighbour table exists in the extract, so none is fabricated (the old
## invented wrap ring/grid were cut in this rewrite).
##
## Steam: BPUI_MainMenu BP_GetDesiredFocusTarget (extracted/json/UI/Frontend/BPUI_MainMenu.json)
## + UTATUIFunctionLibrary.GetFirstVisibleChild TAT.hpp:13839 — first visible
## focusable in authored (children/slot) order; stub-override screens UNKNOWN.

## Focus is drawn by the theme ("focus" stylebox). This constant is only the
## shared name so screens do not each invent one.
const FOCUS_STYLEBOX: String = "focus"

static var _remembered: Control = null
## HUD pause-poll conflict, re-proven live in the port: `hud.gd` `_process`
## polls the `pause` action every frame and reads this stamp on the exact
## frame a screen consumed Escape (`hud.gd:5273`); port screens close on
## Escape in `_unhandled_input`, which does not clear the `pause` action
## state. Shipped back-routing is per-widget `BP_OnHandleBackAction`
## (CommonUI.hpp:206; Ledger/SettingsMenu/MissionLobby overrides), so this
## global stamp is ## Port-only: glue kept only because the live HUD poll
## above consumes it (20 `mark_escape_consumed` call sites in game/src/ui).
## The process frame counter is monotonic, so a stale stamp never matches.
static var _escape_consumed_frame: int = -1


## Every focusable descendant of `root` in tree order (port-built screens
## add authored slot order as children order), skipping hidden subtrees
## and disabled buttons.
## Steam: BPUI_MainMenu GetFirstVisibleChild semantics TAT.hpp:13839 (first
## *visible* child); collection order is port children order
static func focusable_controls(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	if root == null:
		return out
	_collect(root, out)
	return out


## Port-only: collection walk for focusable_controls (no shipped equivalent)
static func _collect(node: Node, out: Array[Control]) -> void:
	if node is Control:
		var c: Control = node as Control
		# is_visible_in_tree() is false for a control behind a hidden modal, so
		# a closed panel can never take part in navigation.
		if not c.is_visible_in_tree():
			return
		if c.focus_mode != Control.FOCUS_NONE:
			var disabled: bool = c is BaseButton and (c as BaseButton).disabled
			if not disabled:
				out.append(c)
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	for child: Node in node.get_children():
		_collect(child, out)


## Desired activation-focus target: first visible, enabled focusable in
## authored (children/slot) order — mirrors MainMenu's
## `BP_GetDesiredFocusTarget` -> `GetFirstVisibleChild`. List screens get
## their first entry by the same rule (Settings_Input pattern).
## Steam: extracted/json/UI/Frontend/BPUI_MainMenu.json (ButtonsBox slot order)
## + TAT.hpp:13839 GetFirstVisibleChild; stub-override graphs UNKNOWN
static func desired_focus_target(root: Node) -> Control:
	var controls: Array[Control] = focusable_controls(root)
	if controls.is_empty():
		return null
	return controls[0]


## Prepare `root` for activation focus: promote collected controls to
## FOCUS_ALL and clear explicit neighbours so Godot's default traversal
## applies (no fabricated neighbour table). Returns the focusable list
## (adapts to rows added after a refresh because callers invoke it after
## the rebuild).
## Port-only: activation-focus glue over Godot default traversal (shipped
## neighbour semantics beyond engine default UNKNOWN)
static func install(root: Node) -> Array[Control]:
	var controls: Array[Control] = focusable_controls(root)
	for c: Control in controls:
		if c == null or not is_instance_valid(c):
			continue
		c.focus_mode = Control.FOCUS_ALL
		c.focus_neighbor_top = NodePath()
		c.focus_neighbor_bottom = NodePath()
		c.focus_neighbor_left = NodePath()
		c.focus_neighbor_right = NodePath()
	return controls


## Prepare and grab the desired focus target (first visible focusable).
## Returns the focusable list (empty when the root has none).
## Steam: BP_GetDesiredFocusTarget (BPUI_MainMenu.json) via desired_focus_target
static func install_and_focus(root: Node) -> Array[Control]:
	var controls: Array[Control] = install(root)
	if not controls.is_empty():
		controls[0].grab_focus()
	return controls


## Grab the desired focus target without reinstalling. Returns true when
## the target now holds focus.
## Steam: BP_GetDesiredFocusTarget (BPUI_MainMenu.json) via desired_focus_target
static func focus_first(root: Node) -> bool:
	var target: Control = desired_focus_target(root)
	if target == null:
		return false
	target.grab_focus()
	return target.has_focus()


## W10-A INV-1c.2/INV-1c.6: mark the current process frame as having consumed
## Escape, so the HUD's `pause` poll does not also open the pause menu behind a
## screen that just closed (see `_escape_consumed_frame` above).
## Port-only: HUD pause-poll glue (shipped back-routing is per-widget
## BP_OnHandleBackAction, CommonUI.hpp:206)
static func mark_escape_consumed() -> void:
	_escape_consumed_frame = Engine.get_process_frames()


## True only on the frame a screen called `mark_escape_consumed()`.
## Port-only: HUD pause-poll glue (shipped back-routing is per-widget
## BP_OnHandleBackAction, CommonUI.hpp:206)
static func escape_consumed_this_frame() -> bool:
	return _escape_consumed_frame == Engine.get_process_frames()


## Remember the current focus owner before opening a modal. Opt-in is
## per-screen: shipped `bAutoRestoreFocus` (CommonUI.hpp:184) is CDO-true
## only on CharacterCustomization, MainMenu, ConfirmationWindow and
## BlackMarket; every other shipped widget defaults to no-restore. In the
## port, a screen opts in by calling this (screens that never call it get
## no restore — `restore()` below no-ops), which preserves the existing
## call-site behaviour of main_menu/hud/ledger/contract_table.
## Steam: bAutoRestoreFocus CommonUI.hpp:184 (CDO set on the four widgets
## above in extracted/json/UI/**) — mechanism (remembered var) is port glue
static func remember() -> void:
	_remembered = null
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return
	var owner_ctl: Control = tree.root.gui_get_focus_owner()
	if owner_ctl != null and is_instance_valid(owner_ctl):
		_remembered = owner_ctl


## Restore the remembered control if it is still inside the tree and visible.
## Returns true when focus was restored (false means the caller should focus its
## own first control). No-op false when the screen never opted in via
## `remember()` (the bAutoRestoreFocus=false default).
## Steam: bAutoRestoreFocus CommonUI.hpp:184 — mechanism is port glue
static func restore() -> bool:
	if _remembered == null or not is_instance_valid(_remembered):
		return false
	if not _remembered.is_inside_tree() or not _remembered.is_visible_in_tree():
		return false
	_remembered.grab_focus()
	return _remembered.has_focus()


## Port-only: remembered-owner accessor for callers/tests that inspect the
## opt-in state (no shipped equivalent)
static func remembered() -> Control:
	return _remembered


## Release focus if the current owner is inside `closing`, so focus is
## never trapped behind a hidden panel on close.
## Port-only: close glue paralleling DeactivateWidget +
## ClearFocusRestorationTarget (CommonUI.hpp:204-205)
static func release_if_inside(node: Node) -> void:
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var tree: SceneTree = loop as SceneTree
	if tree == null or tree.root == null:
		return
	var owner_ctl: Control = tree.root.gui_get_focus_owner()
	if owner_ctl == null or not is_instance_valid(owner_ctl):
		return
	if node != null and (node == owner_ctl or node.is_ancestor_of(owner_ctl)):
		owner_ctl.release_focus()
