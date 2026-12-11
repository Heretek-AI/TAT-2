extends SceneTree
## RELABEL wave W-1 (data-row closers) regression — Depth-1 lead 01_parsers.
## Pins the authored values that replaced PORT_DECISION placeholders under
## docs/loop/cycle4_correctness/relabel_wave_plan.md §1a (W-next-1 file set +
## the S-A5/S-A6 cross-file spot rows named in the dispatch).
##
## Rows (10 PORT_DECISION occurrences):
##   R1 game_data.gd:40   surface aliases (DA_LoudnessModifiers census)
##   R2 game_data.gd:396  curve extrap clamp (CT_WireCrank RCCE_Constant)
##   R3 game_data.gd:870  LootTheRoom suffix (DT_Missions_* rows)
##   R4 game_data.gd:1177 ST_Contract Title fallback (ST census)
##   R5 game_state.gd:660 ENDGAME_FALLBACK_SEC 480 (QG EndgameDuration census)
##   R6 game_state.gd:674 begin_endgame fallback (same census)
##   R7 game_state.gd:1307/1314/1316 Ghost/Shadow (NO authored row: BLOCKER,
##                        pinned only as a live STILL_UNVERIFIED value)
##   R8 animation_library.gd:284 montage header (anims manifests census)
##   R9 mission_controller.gd:7031 GA_RespawnRitual_SafeRoom.HoldDuration 2.0
##   R10 hud.gd:5125     ST_EscapeNames GH.secondfloor
##
## Run: tools/godot_locked.sh --headless --path game \
##   --script res://tests/test_cycle4_relabel_w1.gd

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
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed


func _run() -> void:
	await process_frame
	var gd: Node = root.get_node_or_null("/root/GameData")
	_check(gd != null, "GameData autoload present", "GameData autoload missing")
	if gd == null:
		_finish()
		return

	# --- R1: DA_LoudnessModifiers 22-row census + alias values --------------
	# Dump: extracted/json/AI/Data/DA_LoudnessModifiers.json
	# _PhysicalMaterialToLoudnessModifier (22 rows; WoodFloor 1.5 @:89,
	# MetalThick 1.5 @:71, Puddle 1.5 @:83, Dirt 0.0 @:125, GroundWet 1.5 @:131).
	# The alias tokens wood/metal/wet/earth have NO authored row (census-close:
	# S-A1); their resolved multipliers equal the authored rows they map to.
	var wood: float = float(gd.call("get_surface_loudness", "wood"))
	_check(is_equal_approx(wood, 1.5), "R1 wood alias -> WoodFloor 1.5 (got %.2f)" % wood,
		"R1 wood alias = %.2f, want 1.5 (DA WoodFloor)" % wood)
	var metal: float = float(gd.call("get_surface_loudness", "metal"))
	_check(is_equal_approx(metal, 1.5), "R1 metal alias -> MetalThick 1.5 (got %.2f)" % metal,
		"R1 metal alias = %.2f, want 1.5 (DA MetalThick)" % metal)
	var wet: float = float(gd.call("get_surface_loudness", "wet"))
	_check(is_equal_approx(wet, 1.5), "R1 wet alias -> Puddle 1.5 (got %.2f)" % wet,
		"R1 wet alias = %.2f, want 1.5 (DA Puddle)" % wet)
	var earth: float = float(gd.call("get_surface_loudness", "earth"))
	_check(is_equal_approx(earth, 0.0), "R1 earth alias -> Dirt 0.0 (got %.2f)" % earth,
		"R1 earth alias = %.2f, want 0.0 (DA Dirt)" % earth)

	# --- R2: curve extrap (CT_WireCrank RCCE_Constant) ----------------------
	# Dump: extracted/json/Gameplay/Tools/PrimaryTools/Hotwire/CT_WireCrank.json
	# :23-24 Pre/PostInfinityExtrap = RCCE_Constant, keys {0.0->6.0, 2.0->4.0}.
	# Generated mirror carries the fields (parse_tables.py 1:1);
	# GameData.eval_curve must clamp to the edge key values outside [0,2].
	var lo: float = float(gd.call("eval_curve", "CT_WireCrank", "CrankDuration", -1.0, -99.0))
	_check(is_equal_approx(lo, 6.0), "R2 eval_curve CT_WireCrank @-1 clamps to 6.0 (got %.2f)" % lo,
		"R2 @-1 = %.2f, want 6.0 (RCCE_Constant pre-extrap)" % lo)
	var hi: float = float(gd.call("eval_curve", "CT_WireCrank", "CrankDuration", 5.0, -99.0))
	_check(is_equal_approx(hi, 4.0), "R2 eval_curve CT_WireCrank @5 clamps to 4.0 (got %.2f)" % hi,
		"R2 @5 = %.2f, want 4.0 (RCCE_Constant post-extrap)" % hi)
	# The evaluator signature must accept the authored extrap modes (bind
	# leg): _eval_keys with explicit Pre/PostInfinityExtrap clamps the same
	# way, and a Linear extrap would CONTRADICT the dump (must not be used).
	var keys: Array = [
		{"Time": 0.0, "Value": 6.0},
		{"Time": 2.0, "Value": 4.0},
	]
	var clamped: float = float(gd.call("_eval_keys", keys, -3.0, -99.0, "RCIM_Linear", "RCCE_Constant", "RCCE_Constant"))
	_check(is_equal_approx(clamped, 6.0), "R2 _eval_keys extrap bind @-3 = 6.0 (got %.2f)" % clamped,
		"R2 _eval_keys extrap = %.2f, want 6.0" % clamped)
	var lin_clamped: float = float(gd.call("_eval_keys", keys, 5.0, -99.0, "RCIM_Linear", "RCCE_Constant", "RCCE_Constant"))
	_check(is_equal_approx(lin_clamped, 4.0), "R2 _eval_keys extrap bind @5 = 4.0 (got %.2f)" % lin_clamped,
		"R2 _eval_keys post-extrap = %.2f, want 4.0" % lin_clamped)

	# --- R3: LootTheRoom suffix (DT_Missions_* rows) -------------------------
	# Dump: extracted/json/Gameplay/Quests/DT_Missions_Guildhall.json:115 +
	# DT_Missions_OldManor.json:115 rows Mission.*.LootTheRoom (authored ids).
	var gh: bool = bool(gd.call("is_side_mission", "Mission.Guildhall.LootTheRoom"))
	_check(gh, "R3 is_side_mission Guildhall.LootTheRoom true", "R3 Guildhall.LootTheRoom side=false")
	var om: bool = bool(gd.call("is_side_mission", "Mission.OldManor.LootTheRoom"))
	_check(om, "R3 is_side_mission OldManor.LootTheRoom true", "R3 OldManor.LootTheRoom side=false")

	# --- R4: ST_Contract Title census ---------------------------------------
	# Dump: extracted/json/StringTables/Missions/Contracts/ST_Contract2_*.json:11
	# Contract2.Title; ST_Contract3_*.json:11 Contract3.TItle (transposed key).
	var t2: Dictionary = gd.call("get_contract_display", 2)
	_check(str(t2.get("title", "")) == "Into the Lion's Den",
		"R4 contract 2 title authored (got '%s')" % str(t2.get("title", "")),
		"R4 contract 2 title = '%s', want Into the Lion's Den" % str(t2.get("title", "")))
	var t3: Dictionary = gd.call("get_contract_display", 3)
	_check(str(t3.get("title", "")) == "In the Eye of the Beholder",
		"R4 contract 3 title via TItle key (got '%s')" % str(t3.get("title", "")),
		"R4 contract 3 title = '%s', want In the Eye of the Beholder" % str(t3.get("title", "")))

	# --- R5/R6: EndgameDuration census --------------------------------------
	# Dump: QG_Guildhall_LootTheRoom.json:941 = 480.0, QG_OldManor.json:856 =
	# 480.0, QG_Guildhall.json:335 = 300.0 (8 authored nodes census).
	var gs: Node = root.get_node_or_null("/root/GameState")
	_check(gs != null, "GameState autoload present", "GameState autoload missing")
	if gs != null:
		var fb: float = float(gs.get("ENDGAME_FALLBACK_SEC"))
		_check(is_equal_approx(fb, 480.0), "R5 ENDGAME_FALLBACK_SEC 480 census value (got %.1f)" % fb,
			"R5 fallback = %.1f, want 480.0" % fb)

	# --- R7: Ghost/Shadow (BLOCKER: no authored row; pin live values only) --
	# S-X1 REFUTED-as-(a): ST_PostMatch.json authors XP categories only; no
	# Ghost/Shadow multiplier row exists in extracted/json. The values stay
	# STILL_UNVERIFIED; this check pins the current behaviour so a silent
	# drift is caught, and must be replaced when the TatDump payout graph lands.
	if gs != null:
		gs.set("ever_spotted", false)
		gs.set("ever_chased", false)
		var ghost: float = float(gs.call("compute_stealth_bonus_multiplier"))
		_check(is_equal_approx(ghost, 1.25), "R7 Ghost mult live value 1.25 (got %.2f)" % ghost,
			"R7 Ghost = %.2f, want 1.25" % ghost)
		gs.set("ever_spotted", true)
		var shadow: float = float(gs.call("compute_stealth_bonus_multiplier"))
		_check(is_equal_approx(shadow, 1.10), "R7 Shadow mult live value 1.10 (got %.2f)" % shadow,
			"R7 Shadow = %.2f, want 1.10" % shadow)
		gs.set("ever_chased", true)
		var loud: float = float(gs.call("compute_stealth_bonus_multiplier"))
		_check(is_equal_approx(loud, 1.0), "R7 spotted+chased mult 1.0 (got %.2f)" % loud,
			"R7 loud = %.2f, want 1.0" % loud)

	# --- R8: montage families census (anims manifests) -----------------------
	# Dump/generated: anims_meta.json carries the *_Montage rows per family
	# (AN_Disguise_ApplySelf_Montage @:3436, AN_Mantle_050CM_Montage @:18403,
	# AN_Pickpocket_Deploy_Montage @:19302); anims_manifest.json likewise.
	var meta: Variant = _read_json("res://data/generated/anims_meta.json")
	var clips: Dictionary = {}
	if meta is Dictionary:
		clips = (meta as Dictionary).get("clips", {})
	_check(clips.has("AN_Disguise_ApplySelf_Montage"),
		"R8 anims_meta has AN_Disguise_ApplySelf_Montage", "R8 meta missing Disguise montage")
	_check(clips.has("AN_Pickpocket_Deploy_Montage"),
		"R8 anims_meta has AN_Pickpocket_Deploy_Montage", "R8 meta missing Pickpocket montage")
	_check(clips.has("AN_Mantle_050CM_Montage"),
		"R8 anims_meta has AN_Mantle_050CM_Montage", "R8 meta missing Mantle montage")
	_check(clips.has("AN_SmokeBomb__Throw_Montage"),
		"R8 anims_meta has AN_SmokeBomb__Throw_Montage", "R8 meta missing SmokeBomb montage")

	# --- R9: GA_RespawnRitual_SafeRoom.HoldDuration 2.0 ----------------------
	# Dump: extracted/json/Gameplay/Tools/PrimaryTools/AstralProjection/
	# Abilities/RespawnRitual/GA_RespawnRitual_SafeRoom.json:477 = 2.0
	# (base GA: 5.0 @ GA_RespawnRitual_SingleCharacter_Base.json:963).
	var mc_script: GDScript = load("res://src/missions/mission_controller.gd")
	_check(mc_script != null, "R9 mission_controller script loads", "R9 script load failed")
	if mc_script != null:
		var hold: float = float(mc_script.get("RESPAWN_HOLD_S"))
		_check(is_equal_approx(hold, 2.0), "R9 RESPAWN_HOLD_S 2.0 authored (got %.1f)" % hold,
			"R9 hold = %.1f, want 2.0" % hold)

	# --- R10: ST_EscapeNames GH.secondfloor ----------------------------------
	# Dump: extracted/json/StringTables/ST_EscapeNames.json:24
	# GH.secondfloor = "2nd Floor Exit" (+ OM rows :11-20).
	var esc: Variant = _read_json("res://data/generated/tables/StringTables/ST_EscapeNames.json")
	var entries: Dictionary = {}
	if esc is Dictionary:
		entries = (esc as Dictionary).get("entries", {})
	_check(str(entries.get("GH.secondfloor", "")) == "2nd Floor Exit",
		"R10 ST_EscapeNames GH.secondfloor (got '%s')" % str(entries.get("GH.secondfloor", "")),
		"R10 GH.secondfloor = '%s', want 2nd Floor Exit" % str(entries.get("GH.secondfloor", "")))

	_finish()


func _finish() -> void:
	print("CYCLE4_RELABEL_W1_SUMMARY: fails=%d checks=%d" % [fails, checks])
	quit(1 if fails != 0 else 0)
