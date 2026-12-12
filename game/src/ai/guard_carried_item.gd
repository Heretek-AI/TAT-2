extends Node3D

## Carried-item (pickpocket) proxy on a guard's belt. Checked in (issue #4 /
## Phase 17 task 17.1): guard_ai used to compile this per process through a
## static dynamic-GDScript cache; it is now a preloaded script resource, so the
## carry mechanic is unchanged but no runtime source is compiled.
var owner_guard: Node = null


## Port-only: Godot interact-proxy prompt forwarding to owner guard
func get_interact_prompt() -> String:
	if owner_guard != null and owner_guard.has_method("get_interact_prompt"):
		return str(owner_guard.call("get_interact_prompt"))
	return InputGlyphs.prompt("interact", "PICK POCKET")


## Port-only: port proxy LOS point at guard torso (+1.1 m offset)
func get_interact_point() -> Vector3:
	# W2: LOS targets the guard torso (not the belt prop), matching the
	# direct interact() gate in guard_ai.
	if owner_guard is Node3D:
		return (owner_guard as Node3D).global_position + Vector3.UP * 1.1
	return global_position + Vector3.UP * 0.5


## Port-only: proxy forwards to owner guard interact() alert gate
func interact(actor: Node) -> void:
	# P1 pickpocket gate bypass: this proxy used to call steal_carried_item
	# directly, skipping the owner's alert-state gate. Route through
	# interact(actor) so alert victims notice the attempt.
	if owner_guard != null and owner_guard.has_method("interact"):
		owner_guard.call("interact", actor)
