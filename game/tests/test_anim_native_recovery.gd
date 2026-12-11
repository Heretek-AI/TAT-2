extends SceneTree
## Native recovery (animation lane): blend params/rates, montage
## lengths/RateScale/blend, notify dispatch (Ak), root-motion semantics.
##
## Data ground truth (live anims_meta.json on HEAD, 995 clips):
##   - AN_Mantle_300CM_Montage rate_scale 1.5, blend_in 0.1, blend_out 0.5,
##     length 2.58333; sequence sibling AN_Mantle_300CM root_motion true.
##     Every other consumed parkour montage authors no RateScale (== 1.0).
##   - 414 sequences author root_motion=true (bEnableRootMotion); montages
##     never author it (the linked sequence does). Root translation must be
##     stripped exactly for in-place locomotion (STRIP_ROOT_TRANSLATION) and
##     KEPT (extractable) for traversal/takedown; absent field == false.
##   - AN_Mantle_300CM_Montage carries 10 AnimNotify_AkPlayerEvent notifies
##     (Play_WallClimb_Hand_General @0.171089, Play_FS_Player_Walk @0.481354);
##     the sequence sibling carries none, so the montage is the Ak source.
##   - BlendSpace samples: BS_Ladder/BS_Pipe RateScale 1.5 at |166.5|,
##     BS_HitReactAdd_R RateScale 0.5; BS_Slide_Loop FloorPitch -45..45
##     rate 1.0; BS_Zipwire_WalkJog Move_Speed_H 150.4..472; BS_Crawl
##     Move_Speed_H 0..100. Unknown asset counted, never defaulted silently.
##
## Run: tools/godot_locked.sh --headless --path game --script res://tests/test_anim_native_recovery.gd

const AnimLib = preload("res://src/core/animation_library.gd")
const AnimNotifyScript = preload("res://src/player/anim_notify.gd")
const EvalScript = preload("res://src/core/anim/blendspace_evaluator.gd")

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


func _run() -> void:
	await process_frame
	_suite_root_motion()
	_suite_rates_blends()
	_suite_ak_montage()
	_suite_blendspaces()
	_suite_lengths()
	AnimLib.cleanup_static_caches()
	print("NATIVE_RECOVERY checks=%d fails=%d" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Root-motion semantics (414 clips): authored flag read from meta;
## missing entry/field is false (never invented true).
func _suite_root_motion() -> void:
	_check(AnimLib.clip_root_motion("AN_Mantle_100CM") == true,
		"AN_Mantle_100CM root_motion true (authored)",
		"mantle100 rm=%s" % str(AnimLib.clip_root_motion("AN_Mantle_100CM")))
	_check(AnimLib.clip_root_motion("AN_Crawl_F") == true,
		"AN_Crawl_F root_motion true (authored)",
		"crawl_f rm=%s" % str(AnimLib.clip_root_motion("AN_Crawl_F")))
	_check(AnimLib.clip_root_motion("AN_Walk_F_1P") == false,
		"AN_Walk_F_1P no root_motion field -> false",
		"walk_1p rm=%s" % str(AnimLib.clip_root_motion("AN_Walk_F_1P")))
	_check(AnimLib.clip_root_motion("AN_BlackJack_Dodge_F_Montage") == false,
		"montage without root_motion field -> false (sequence owns it)",
		"dodge rm=%s" % str(AnimLib.clip_root_motion("AN_BlackJack_Dodge_F_Montage")))
	_check(AnimLib.clip_root_motion("AN_DoesNotExist_XYZ") == false,
		"unknown clip root_motion false",
		"unknown rm=%s" % str(AnimLib.clip_root_motion("AN_DoesNotExist_XYZ")))
	# Proven-consumer strip rule: guard locomotion strips, traversal keeps.
	_check(AnimLib.should_strip_root_translation("neutral_walk", "AN_GuardEnforcer_NeutralFresh_Walk_F") == true,
		"guard neutral_walk strips root (in-place locomotion)",
		"strip neutral_walk=%s" % str(AnimLib.should_strip_root_translation("neutral_walk", "AN_GuardEnforcer_NeutralFresh_Walk_F")))
	# FP viewmodel roles are always in-place: the body is driven by
	# _mantle_move_sec / climb kinematics, the 1P arms must not translate.
	_check(AnimLib.should_strip_root_translation("mantle_100", "AN_Mantle_100CM") == true,
		"mantle_100 (FP viewmodel) strips root in-place",
		"strip mantle100=%s" % str(AnimLib.should_strip_root_translation("mantle_100", "AN_Mantle_100CM")))
	# No strip rule (generic/3P traversal consumer): authored displacement
	# is kept so root-motion extraction can apply it.
	_check(AnimLib.should_strip_root_translation("", "AN_Climb_WallToMantle_200CM") == false,
		"generic traversal clip keeps root (no strip rule)",
		"strip climb=%s" % str(AnimLib.should_strip_root_translation("", "AN_Climb_WallToMantle_200CM")))
	_check(AnimLib.STRIP_ROOT_TRANSLATION.has("alert_run") and AnimLib.STRIP_ROOT_TRANSLATION.has("suspicious_walk"),
		"STRIP_ROOT_TRANSLATION keeps authored locomotion roles",
		"strip table=%s" % str(AnimLib.STRIP_ROOT_TRANSLATION))


## Montage RateScale + BlendIn/BlendOut from anims_meta; absent == 1.0 / 0.0.
## FP_ROLE_RATES stays the hand table; the meta accessor is the provenance.
func _suite_rates_blends() -> void:
	_check(is_equal_approx(AnimLib.clip_rate_scale("AN_Mantle_300CM_Montage"), 1.5),
		"AN_Mantle_300CM_Montage rate_scale 1.5 (authored)",
		"rate=%s" % str(AnimLib.clip_rate_scale("AN_Mantle_300CM_Montage")))
	_check(is_equal_approx(AnimLib.clip_rate_scale("AN_Mantle_100CM_Montage"), 1.0),
		"AN_Mantle_100CM_Montage no RateScale -> 1.0",
		"rate=%s" % str(AnimLib.clip_rate_scale("AN_Mantle_100CM_Montage")))
	_check(is_equal_approx(AnimLib.clip_rate_scale("AN_Mantle_100CM"), 1.0),
		"sequence without RateScale -> 1.0",
		"rate=%s" % str(AnimLib.clip_rate_scale("AN_Mantle_100CM")))
	var b300: Dictionary = AnimLib.clip_blend("AN_Mantle_300CM_Montage")
	_check(is_equal_approx(float(b300.get("blend_in_s", -1.0)), 0.1)
		and is_equal_approx(float(b300.get("blend_out_s", -1.0)), 0.5),
		"AN_Mantle_300CM_Montage blend 0.1/0.5",
		"blend=%s" % str(b300))
	var b100: Dictionary = AnimLib.clip_blend("AN_Mantle_100CM_Montage")
	_check(is_equal_approx(float(b100.get("blend_in_s", -1.0)), 0.15),
		"AN_Mantle_100CM_Montage blend_in 0.15",
		"blend=%s" % str(b100))
	var bseq: Dictionary = AnimLib.clip_blend("AN_Mantle_100CM")
	_check(is_equal_approx(float(bseq.get("blend_in_s", -1.0)), 0.0)
		and is_equal_approx(float(bseq.get("blend_out_s", -1.0)), 0.0),
		"sequence blend defaults 0.0/0.0",
		"blend=%s" % str(bseq))
	# Proven hand table still agrees with the authored dump (fp_role_rate
	# is an instance method: query through a table-only instance).
	var _rate_probe = AnimLib.new()
	_check(is_equal_approx(_rate_probe.fp_role_rate("mantle_300"), 1.5),
		"fp_role_rate mantle_300 == 1.5 (hand table == meta)",
		"fp_role_rate=%s" % str(_rate_probe.fp_role_rate("mantle_300")))
	_check(AnimLib.clip_kind("AN_Mantle_300CM_Montage") == "montage",
		"clip_kind montage", "kind=%s" % AnimLib.clip_kind("AN_Mantle_300CM_Montage"))
	_check(AnimLib.clip_kind("AN_Mantle_100CM") == "sequence",
		"clip_kind sequence", "kind=%s" % AnimLib.clip_kind("AN_Mantle_100CM"))


## Generic Ak dispatch: montage is the Ak source (sequence carries none);
## clock fires authored events in time order, nothing at arm (first
## Event-bearing notify at 0.171089 so poll(0.0) is silent). The 1.374296
## BlueprintEvent-only notify is skipped by ak_events_for (never guessed),
## so 10 authored Ak notifies resolve to 9 playable events.
func _suite_ak_montage() -> void:
	var evs: Array = AnimNotifyScript.ak_events_for("AN_Mantle_300CM_Montage")
	_check(evs.size() == 9, "mantle300 montage carries 9 playable Ak events (10 authored, 1 BlueprintEvent-only skipped)", "n=%d" % evs.size())
	var first: Dictionary = evs[0] as Dictionary if not evs.is_empty() else {}
	_check(str(first.get("event", "")) == "Play_WallClimb_Hand_General"
		and is_equal_approx(float(first.get("time", -1.0)), 0.171089),
		"first Ak event Play_WallClimb_Hand_General @0.171089",
		"first=%s" % str(first))
	# Montage fallback used by windows_for must NOT mask montage Ak events:
	# ak_events_for on the sequence name stays empty (no invented fallback).
	_check(AnimNotifyScript.ak_events_for("AN_Mantle_300CM").size() == 0,
		"sequence AN_Mantle_300CM carries no Ak events (montage owns them)",
		"seq ak=%s" % str(AnimNotifyScript.ak_events_for("AN_Mantle_300CM")))
	var clock = AnimNotifyScript.new()
	var n: int = clock.arm_ak("AN_Mantle_300CM_Montage")
	_check(n == 9, "arm_ak arms 9 events", "n=%d" % n)
	_check(clock.poll_ak(0.0).is_empty(), "poll_ak(0.0) silent (nothing fires on frame 0)",
		"poll0=%s" % str(clock.poll_ak(0.0)))
	var at_first: Array = clock.poll_ak(0.171089)
	_check(at_first.size() == 1 and str((at_first[0] as Dictionary).get("event", "")) == "Play_WallClimb_Hand_General",
		"poll_ak at 0.171089 fires WallClimb hand event", "at=%s" % str(at_first))
	_check(clock.poll_ak(0.171089).is_empty(), "poll_ak does not refire the same event",
		"refire=%s" % str(clock.poll_ak(0.171089)))
	# Footstep times come from the same meta source (previewable class):
	# guard locomotion clips author Footstep_Previewable_C times the
	# procedural cadence timer discards.
	var steps: Array = AnimNotifyScript.footstep_times_for("AN_GuardEnforcer_NeutralFresh_Walk_F")
	_check(steps.size() == 6, "guard neutral walk exposes 6 authored footstep times", "n=%d" % steps.size())


## BlendSpace: proven consumers ladder/pipe/hitreact + recovered
## slide/zipwire/crawl assets with authored limits; unknown counted.
func _suite_blendspaces() -> void:
	var ev = EvalScript.new()
	var slide: Dictionary = ev.evaluate_named("BS_Slide_Loop", 0.0)
	_check(str(slide.get("dominant", "")) == "AN_Slide_F__Loop",
		"BS_Slide_Loop centre dominant AN_Slide_F__Loop", "dom=%s" % str(slide.get("dominant")))
	_check(is_equal_approx(float(slide.get("rate_scale", -1.0)), 1.0),
		"BS_Slide_Loop centre rate 1.0", "rate=%s" % str(slide.get("rate_scale")))
	var slide_hi: Dictionary = ev.evaluate_named("BS_Slide_Loop", 45.0)
	_check(str(slide_hi.get("dominant", "")) == "AN_Slide_F__Loop",
		"BS_Slide_Loop +45 dominant loop", "dom=%s" % str(slide_hi.get("dominant")))
	var slide_lo: Dictionary = ev.evaluate_named("BS_Slide_Loop", -45.0)
	_check(str(slide_lo.get("dominant", "")) == "AN_Slide_D_045__Loop",
		"BS_Slide_Loop -45 dominant D_045", "dom=%s" % str(slide_lo.get("dominant")))
	var travel: Dictionary = ev.evaluate_named("BS_Zipwire_Travel", 90.0)
	_check(str(travel.get("dominant", "")) == "AN_Zipwire_Travel_Up",
		"BS_Zipwire_Travel 90 dominant Up", "dom=%s" % str(travel.get("dominant")))
	var crawl: Dictionary = ev.evaluate_named("BS_Crawl", 0.0, 100.0)
	_check(str(crawl.get("dominant", "")) == "AN_Crawl_F",
		"BS_Crawl moving dominant AN_Crawl_F", "dom=%s crawl=%s" % [str(crawl.get("dominant")), str(crawl)])
	var crawl_idle: Dictionary = ev.evaluate_named("BS_Crawl", 0.0, 0.0)
	_check(str(crawl_idle.get("dominant", "")) == "AN_Crawl_Idle",
		"BS_Crawl speed 0 dominant AN_Crawl_Idle (authored Y=0 row)", "dom=%s" % str(crawl_idle.get("dominant")))
	var jog: Dictionary = ev.evaluate_named("BS_Zipwire_WalkJog", 0.0, 472.0)
	_check(str(jog.get("dominant", "")) == "AN_Zipwire_Run_F_1P",
		"BS_Zipwire_WalkJog fast dominant Run", "dom=%s" % str(jog.get("dominant")))
	# Authored limits clamp the blend parameter (BS_Ladder -333..333).
	var lad: Dictionary = ev.blend_param_limits("BS_Ladder")
	_check(is_equal_approx(float(lad.get("y_max", 0.0)), 333.0),
		"BS_Ladder param y_max 333 (authored)", "lim=%s" % str(lad))
	EvalScript.reset_unknown_count()
	var unk: Dictionary = ev.evaluate_named("BS_RecoveredDoesNotExist", 0.0)
	_check(EvalScript.unknown_asset_count() == 1,
		"unknown BS asset counted", "count=%d" % EvalScript.unknown_asset_count())
	_check(is_equal_approx(float(unk.get("rate_scale", -1.0)), 1.0),
		"unknown BS fallback rate 1.0", "rate=%s" % str(unk.get("rate_scale")))


## Authored lengths agree with the hand PLAYED_MONTAGE_LENGTHS census and
## the meta accessor (no invented length).
func _suite_lengths() -> void:
	_check(is_equal_approx(AnimLib.clip_length_meta("AN_Mantle_300CM_Montage"), 2.58333),
		"mantle300 montage authored length 2.58333", "len=%s" % str(AnimLib.clip_length_meta("AN_Mantle_300CM_Montage")))
	_check(is_equal_approx(AnimLib.clip_length_meta("AN_Mantle_100CM"), 1.0),
		"mantle100 sequence authored length 1.0", "len=%s" % str(AnimLib.clip_length_meta("AN_Mantle_100CM")))
	_check(AnimLib.clip_length_meta("AN_DoesNotExist_XYZ") < 0.0,
		"unknown clip length -1 (refused, not invented)", "len=%s" % str(AnimLib.clip_length_meta("AN_DoesNotExist_XYZ")))
	_check(AnimNotifyScript.authored_length("AN_Mantle_300CM_Montage") > 2.5,
		"AnimNotify authored_length resolves montage", "len=%s" % str(AnimNotifyScript.authored_length("AN_Mantle_300CM_Montage")))
