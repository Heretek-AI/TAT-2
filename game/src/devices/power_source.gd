extends Node3D
## Authored wall power supply / light switch (BP_PowerSupply_Wall_C,
## BP_PowerSupply_LightSwitch_C).
##
## Initial state resolution (fail-closed, 06-63 flatten fix): per-instance
## `_state.bIsOn` bool wins; a null/non-bool starts_on falls through; then
## the family `metric` starts_on bool; then the authored family
## `_state_default.bIsOn` (wall true / switch false, emitted by the
## producer from the CDO states). Nothing authored => OFF + one fail-loud
## warning. Null is never flattened to false silently via bool(null), and
## no family==power_wall invention remains.
##
## 06-133: switched vs powered are distinct (TAT.hpp ATATPowerSource
## IsSwitchedOn()/IsPowered()). `switched_on` is the toggle state;
## `_is_on` remains the EFFECTIVE powered value (switched_on and not
## broken) so existing `powered`-signal listeners and is_powered()
## callers keep one semantics. Wall supplies are interactable while
## broken (`_interactableWhenBroken=true`): interact() toggles the
## switch even when broken; powered stays false while broken.
## _parentPowerSource chain: no parent setter exists and device_layer
## never wires a supply-to-supply parent (grep: no set_power_source call
## targets a power family), so parent-powered is UNVERIFIED and not
## invented; powered = switched_on and not broken.
##
## Authored breakable health (C8, dump-verified): wall 50.0 flat
## (BP_PowerSupply_Wall [2] {_maxHealth:{Value:50.0}}); the light SWITCH is
## authored NON-BREAKABLE (BP_PowerSupply_LightSwitch [4]
## {_isBreakable:false, _maxHealth:{Value:5.0}} on its
## BP_BreakableComponent_Electrical component) -- take_damage() is a no-op
## for the switch family and its 5.0 reads as flat health only
## (audit3_devices.md §2; the pre-C8 runtime 20 was the
## BP_BreakableComponent_Base initial _health, not a max). configure()
## reads the producer-emitted per-record `breakable` record
## (max_health/is_breakable) first, then the metric override, then the
## family authored defaults below.
##
## The authored _configTimeUntilAutoReset (10/30 s on wall supplies) arms
## the reset only while the supply is off. 06-134: native
## _shouldAutoReset default is TERMINAL-UNVERIFIED (CDO serializes
## neither field); the current arming logic is kept unchanged and labelled
## below. 06-136: no repair duration source is authored in the dumps, so
## no repair interact is invented; unbreak remains the auto-reset tick.

signal powered(on: bool)
signal power_state_changed(on: bool)

const _VfxManager := preload("res://src/core/vfx_manager.gd")
## Authored switch flat health reading (C8): BP_PowerSupply_LightSwitch
## [4] _maxHealth.Value=5.0 with _isBreakable=false -- health is retained
## for HUD/tests, take_damage() never breaks a switch. (The pre-C8 20.0 was
## BP_BreakableComponent_Base initial _health, not an authored max.)
const DEFAULT_HEALTH: float = 5.0
## Authored wall-supply breakable max (BP_PowerSupply_Wall _maxHealth=50).
const WALL_HEALTH: float = 50.0

var device_id: String = ""
var family: String = "power_wall"
var params: Dictionary = {}
## Fail-closed default; configure() raises it only from an authored bool.
var starts_on: bool = false
var auto_reset_seconds: float = 0.0
var health: float = DEFAULT_HEALTH
var max_health: float = DEFAULT_HEALTH
## 06-133: the switch position. `_is_on` below is the EFFECTIVE powered
## value (switched_on and not broken) and stays the field listeners read
## through is_powered() / the `powered` signal.
var switched_on: bool = false
var _is_on: bool = false
var _reset_timer: float = 0.0
var broken: bool = false
var toggles: int = 0
## C8: authored breakable flag from the emitted `breakable.is_breakable`
## (wall: null->native default breakable; switch: false). Read by
## take_damage() and echoed for tests/consumers.
var is_breakable: bool = true
var _built: bool = false


## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func configure(rec: Dictionary, family_defaults: Dictionary, difficulty_value: int = -1) -> void:
	device_id = str(rec.get("id", ""))
	family = str(rec.get("family", "power_wall"))
	var params_v: Variant = rec.get("params", {})
	params = params_v as Dictionary if params_v is Dictionary else {}
	var defaults: Dictionary = family_defaults.get(family, {}) as Dictionary
	var metric: Dictionary = defaults.get("metric", {}) as Dictionary
	# Fail-closed starts_on resolution (see header): _state.bIsOn bool wins;
	# a null/non-bool starts_on falls through (never bool(null)-flattened);
	# then metric bool; then authored family _state_default.bIsOn.
	var state_v: Variant = params.get("_state", null)
	var state_default_v: Variant = defaults.get("_state_default", null)
	var state_default_b: Variant = null
	if state_default_v is Dictionary:
		state_default_b = (state_default_v as Dictionary).get("bIsOn", null)
	if state_v is Dictionary and (state_v as Dictionary).get("bIsOn") is bool:
		starts_on = bool((state_v as Dictionary).get("bIsOn"))
	elif params.get("starts_on") is bool:
		starts_on = bool(params.get("starts_on"))
	elif metric.get("starts_on") is bool:
		starts_on = bool(metric.get("starts_on"))
	elif state_default_b is bool:
		starts_on = bool(state_default_b)
	else:
		starts_on = false
		push_warning(
			"[power_source] %s (%s): no authored starts_on (_state.bIsOn/starts_on/metric/_state_default all null or absent); fail-closed OFF"
			% [family, device_id])
	switched_on = starts_on
	_is_on = starts_on
	# C8 authored breakable precedence: (1) per-record emitted `breakable`
	# record (max_health + is_breakable), (2) metric override, (3) family
	# authored defaults (wall 50.0 breakable / switch 5.0 non-breakable).
	# `is_breakable=false` (switch) stores max_health for readability but
	# take_damage() ignores damage entirely; null reads the BP native
	# default (breakable).
	var brk_v: Variant = rec.get("breakable", {})
	var brk: Dictionary = brk_v as Dictionary if brk_v is Dictionary else {}
	var health_v: Variant = brk.get("max_health", null)
	if health_v is float or health_v is int:
		max_health = float(health_v)
	else:
		var metric_v: Variant = metric.get("max_health", metric.get("breakable", null))
		if metric_v is Dictionary:
			metric_v = (metric_v as Dictionary).get("max_health", null)
		if metric_v is float or metric_v is int:
			max_health = float(metric_v)
		elif family == "power_wall":
			max_health = WALL_HEALTH
		else:
			max_health = DEFAULT_HEALTH
	var isbrk_v: Variant = brk.get("is_breakable", null)
	is_breakable = (not isbrk_v is bool) or bool(isbrk_v)
	if family == "power_switch" and not brk.has("is_breakable"):
		# Pre-regen records carry no breakable row; the authored switch is
		# non-breakable (BP_PowerSupply_LightSwitch [4]), never invented 20 HP.
		is_breakable = false
	health = max_health
	auto_reset_seconds = _resolve_auto_reset(metric)
	_build()


## 06-134 (TERMINAL UNVERIFIED): _shouldAutoReset native default is not in
## the CDO dumps; `_configTimeUntilAutoReset` alone arms the reset today
## (wall _10 gets 10 s). Behaviour kept unchanged until the native default
## is dumped; `_shouldAutoReset=true` without a config time still picks
## the first positive producer option.
## Port-only: _resolve_auto_reset() port resolver glue; no shipped UFunction counterpart verified
func _resolve_auto_reset(metric: Dictionary) -> float:
	if params.has("_shouldAutoReset") and not bool(params.get("_shouldAutoReset")):
		return 0.0
	var time_v: Variant = params.get("_configTimeUntilAutoReset", null)
	if time_v is float or time_v is int:
		return maxf(float(time_v), 0.0)
	if bool(params.get("_shouldAutoReset", false)):
		var options_v: Variant = metric.get("auto_reset_seconds_options", [])
		if options_v is Array:
			for option_v: Variant in (options_v as Array):
				var option: float = float(option_v)
				if option > 0.0:
					return option
	return 0.0


## Port-only: _ready() Godot _ready lifecycle glue; no shipped UFunction counterpart
func _ready() -> void:
	add_to_group("devices")
	add_to_group("power_source")
	if family == "power_wall" or family == "power_switch":
		add_to_group("interactables")
	_build()


## Port-only: _build() Godot node construction glue; shipped actors are UE/BP built
func _build() -> void:
	if _built:
		return
	_built = true


## Effective powered state (06-133): switched on and not broken. The
## _parentPowerSource chain is UNVERIFIED (no parent wiring exists); the
## parent term is not invented.
## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func is_powered() -> bool:
	return _is_on


## Set the switch position. Effective powered = on and not broken; the
## `powered`/`power_state_changed` signals emit only when the EFFECTIVE
## value changes, so broken-supply toggles stay silent until unbroken.
## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func set_power_state(on: bool, notify: bool = true) -> void:
	switched_on = on
	var effective: bool = on and not broken
	if not on and auto_reset_seconds > 0.0:
		_reset_timer = auto_reset_seconds
	elif on and not broken:
		# CR457 #40: while broken the repair timer must survive -- lethal
		# damage arms it, then reapplies the switch position through here;
		# clearing on `on` would strand the supply broken forever. tick()
		# clears it by unbreaking before reapplying the switch.
		_reset_timer = 0.0
	if effective == _is_on:
		return
	_is_on = effective
	if notify:
		powered.emit(_is_on)
		power_state_changed.emit(_is_on)


## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func toggle() -> void:
	toggles += 1
	set_power_state(not switched_on)


## 06-133: wall supplies are interactable while broken
## (_interactableWhenBroken=true) — the toggle flips the switch even when
## broken; powered stays false until the auto-reset unbreaks the supply.
## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func interact(_actor: Node) -> void:
	toggle()
	if AudioManager != null and AudioManager.has_method("play_cue"):
		AudioManager.call("play_cue", "ui_click", global_position)


## Broken prompts keep the BROKEN suffix but reflect the switch position
## (06-133), so a broken-but-switched-on supply reads differently from a
## broken-and-off one.
## Port-only: device-runtime protocol seam (configure/set_*/tick) - Godot port contract, no shipped
## UFunction counterpart; data bound by file-header BP/CDO rows
func get_interact_prompt() -> String:
	if broken:
		return InputGlyphs.prompt(
			"interact",
			"POWER SUPPLY BROKEN (ON)" if switched_on else "POWER SUPPLY BROKEN (OFF)",
		)
	return InputGlyphs.prompt("interact", "POWER OFF" if _is_on else "POWER ON")


## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func take_damage(amount: float, _source: String = "") -> void:
	## C8: authored non-breakable (switch, _isBreakable=false) ignores ALL
	## damage -- the smash verb is absent in the dump; health stays at max.
	if not is_breakable:
		return
	if amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		# Sprint Wave-3 W2 (audit 06/07 P1 #10): arm the auto-reset BEFORE
		# marking broken. The old order set broken=true first, and
		# set_power_state's `if not broken` guard then never armed the
		# timer -- a broken supply stayed broken forever.
		if auto_reset_seconds > 0.0:
			_reset_timer = auto_reset_seconds
		broken = true
		# A5-01: BP_PowerSupply_Wall binds OnBrokenChanged -> the authored
		# NS_PowerSupplyWall_BrokenState NiagaraComponent (bAutoActivate=false;
		# niagara_params EVENT_GATED_SYSTEMS). Switch it on at the break.
		_VfxManager.request_niagara_system(
			"NS_PowerSupplyWall_BrokenState", self, global_position)
		# Effective powered drops while broken; switched_on is untouched
		# (06-133), so the auto-reset tick reapplies the switch position.
		set_power_state(switched_on)


## 06-136: no repair interact is invented (no duration source in the
## dumps); the auto-reset tick is the only unbreak path. Two reset meanings
## share the timer and must not be conflated (70.5 regression): a BROKEN
## supply unbreaks onto its switch position (06-133), while a merely
## switched-OFF supply auto-restores to its authored initial state
## (`starts_on`). HEAD forced `set_power_state(true)` here; the 06-133
## split made the off-restore reapply `switched_on=false`, so the
## effective value never changed and `powered` never re-emitted —
## explicit-require consumers stayed dark forever (reenabled=117, the
## null-require set only). The restore target (`starts_on`) follows the
## authored `_configTimeUntilAutoReset` placements (C_3: `_state.bIsOn=true`,
## 30 s); the native timer target is TERMINAL-UNVERIFIED per 06-134.
## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func tick(delta: float) -> void:
	if _is_on or _reset_timer <= 0.0:
		return
	_reset_timer = maxf(0.0, _reset_timer - delta)
	if _reset_timer <= 0.0:
		var was_broken: bool = broken
		broken = false
		health = max_health
		set_power_state(switched_on if was_broken else starts_on)


## Steam: ATATPowerSource::IsPowered/IsSwitchedOn (TAT.hpp:5786-5787) / BP_PowerSupply_Wall_C
## (extracted/json/Gameplay/Interactables/ElectricPower/BP_PowerSupply_Wall.json)
func auto_reset_remaining() -> float:
	return _reset_timer
