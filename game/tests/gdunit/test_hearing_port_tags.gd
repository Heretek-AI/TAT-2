extends GdUnitTestSuite
## gdUnit4 pilot (cycle4): HearingData.PORT_TAG_TO_STIM authored mappings.
##
## Pins two C3-2 authored rows against the producer output in
## game/data/generated/gameplay/hearing.json (requires `make normalize`
## data present; pure static data, no world/physics):
##   gramophone -> AI.Stim.Hearing.Device.Phonograph (Light, 2000 cm,
##                 Investigate.Short) emitted by the gramophone player
##   break      -> AI.Stim.Hearing.BreakObject.Default (Heavy, 2500 cm,
##                 Investigate.Long) emitted by loot_container
## Also pins that legacy tags (guard_alert) stay unmapped.
##
## Run:
##   tools/godot_locked.sh --headless --path game \
##     --script res://addons/gdUnit4/bin/GdUnitCmdTool.gd \
##     -a res://tests/gdunit/test_hearing_port_tags.gd

const HearingData := preload("res://src/ai/hearing_data.gd")


func test_gramophone_resolves_to_phonograph_stim() -> void:
	assert_str(HearingData.resolve_port_tag("gramophone")) \
		.is_equal("AI.Stim.Hearing.Device.Phonograph")
	assert_str(HearingData.severity("gramophone")).is_equal("Light")
	assert_str(HearingData.behaviour("gramophone")).is_equal("short")
	assert_float(HearingData.max_range_m("gramophone")) \
		.is_equal_approx(20.0, 0.01)


func test_break_resolves_to_hear_broken_object_stim() -> void:
	assert_str(HearingData.resolve_port_tag("break")) \
		.is_equal("AI.Stim.Hearing.BreakObject.Default")
	assert_str(HearingData.severity("break")).is_equal("Heavy")
	assert_str(HearingData.behaviour("break")).is_equal("long")
	assert_float(HearingData.max_range_m("break")) \
		.is_equal_approx(25.0, 0.01)


func test_port_tags_are_case_insensitive() -> void:
	assert_str(HearingData.resolve_port_tag("Gramophone")) \
		.is_equal("AI.Stim.Hearing.Device.Phonograph")
	assert_str(HearingData.resolve_port_tag("BREAK")) \
		.is_equal("AI.Stim.Hearing.BreakObject.Default")


func test_legacy_tags_stay_unmapped() -> void:
	assert_str(HearingData.resolve_port_tag("guard_alert")).is_equal("")
	assert_str(HearingData.resolve_port_tag("smoke")).is_equal("")
